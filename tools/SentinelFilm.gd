extends Node

# SENTINEL 싸움의 한 장면씩을 게임의 카메라 그대로 찍는다. 그림을 고친 앞뒤를 같은 자리에서 견줄 때와, 새 규칙이 화면에서 읽히는지 볼 때 쓴다.
#   python tools/hidden_desktop.py --timeout 300 --env FILM_OUT=<폴더> --env FILM_JOB=charge,lunge -- \
#       --path . --audio-driver Dummy --windowed --resolution 1280x720 --fixed-fps 60 --disable-vsync res://tools/sentinel_film.tscn
# <폴더>/<장면>/00000.jpg 부터 남는다. FILM_STEP(몇 프레임마다)과 FILM_LEN(프레임 수)을 줄 수 있다.
# UI_CLEAN=1 이면 디버그 표시와 연습장 단추를 감추고 png 로 남긴다(소개용 사진).
#   charge  붉은 선 돌진      lunge  급습      debris  낙석      last  자폭      bomb  폭탄과 불      missile  미사일
#   yard    철거 구역의 낙석(땅과 발판)
#   steam   증기에 맞아 떨어지기      beside  요원이 구멍 앞에 멈춰 서서 망치만 기둥에 닿기      pass  돌진하다가 기둥에 걸리기      burn  VEIL 이 증기를 맡지 않는 판에서 때를 맞추기

const STAGE: String = "res://scenes/stage.tscn"
const LEN: Dictionary = {"charge": 260, "lunge": 200, "debris": 170, "last": 330, "bomb": 170, "missile": 110, "yard": 190, "steam": 420, "beside": 330, "pass": 330, "burn": 330}
# 낙석이 나오는 다른 방: 방의 이름, 몇째 방, 요원이 선 자리, 떨어뜨릴 x
const YARD: Dictionary = {"yard": ["route_demolition_zone", 1, Vector2(900.0, 600.0), [760.0, 1000.0]]}
# 장면마다 요원이 선 자리와 보스가 뜬 자리
const SET: Dictionary = {
	"charge": [Vector2(820.0, 928.0), Vector2(1240.0, 700.0)], "lunge": [Vector2(900.0, 1220.0), Vector2(1180.0, 860.0)],
	"debris": [Vector2(820.0, 1220.0), Vector2(1500.0, 860.0)], "last": [Vector2(700.0, 1220.0), Vector2(1000.0, 860.0)],
	"bomb": [Vector2(900.0, 1220.0), Vector2(960.0, 860.0)], "missile": [Vector2(1290.0, 948.0), Vector2(1100.0, 860.0)],
	"steam": [Vector2(420.0, 1220.0), Vector2(1010.0, 860.0)], "beside": [Vector2(420.0, 1220.0), Vector2(250.0, 860.0)], "pass": [Vector2(820.0, 1220.0), Vector2(1240.0, 860.0)], "burn": [Vector2(420.0, 1220.0), Vector2(700.0, 860.0)],
}

var _out: String = ""
var CLEAN: bool = OS.get_environment("UI_CLEAN") == "1"

func _ready() -> void:
	GameState.persist_blocked = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_out = OS.get_environment("FILM_OUT")
	_run.call_deferred()

func _run() -> void:
	for job in OS.get_environment("FILM_JOB").split(",", false):
		await _film(str(job))
	print("[FILM] DONE")
	get_tree().quit()

func _boot(phase: int, job: String) -> Node:
	seed(20261227)
	GameState.start_main_game()
	GameState.skills = GameState.STARTING_SKILLS.duplicate()
	GameState.player_level = 99
	GameState.debug_invincible = true
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = 8
	for r: Dictionary in RouteData.ALL_ROUTES:
		if str(r.get("id", "")) == "route_lab":
			GameState.record_route_choice(r, "")
	GameState.current_segment = 0
	GameState.boss_intro_seen_run = true
	GameState.boss_phase_reached = phase
	GameState.playground_active = true
	GameState.held["steam"] = 2 if job == "burn" else 1
	if OS.get_environment("FILM_TALK") == "":
		for t in ["sentinel_lure", "sentinel_burn", "sentinel_charge", "sentinel_down", "sentinel_other", "sentinel_tell"]:
			GameState.learn(t)
	if CLEAN:
		GameState.player_level = 10
	var stage: Node = (load(STAGE) as PackedScene).instantiate()
	add_child(stage)
	get_tree().paused = false
	for i in 60:
		await get_tree().process_frame
	if CLEAN:
		(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
		for n in stage.get_children():
			if n is PlaygroundOverlay:
				(n.toggle_button as Control).visible = false
	return stage

# 보스가 없는 방에서 돌만 떨어뜨린다.
func _yard(job: String) -> void:
	var row: Array = YARD[job]
	seed(20261227)
	GameState.start_main_game()
	GameState.debug_invincible = true
	GameState.current_stage = 1
	for r: Dictionary in RouteData.ALL_ROUTES:
		if str(r.get("id", "")) == str(row[0]):
			GameState.record_route_choice(r, "")
	GameState.current_segment = int(row[1])
	GameState.playground_active = true
	var stage: Node = (load(STAGE) as PackedScene).instantiate()
	add_child(stage)
	get_tree().paused = false
	for i in 30:
		await get_tree().process_frame
	for n in get_tree().get_nodes_in_group("falling_debris") + get_tree().get_nodes_in_group("enemy"):
		n.queue_free()
	_put(stage.get("player"), row[2])
	for i in 50:
		await get_tree().physics_frame
	for x: float in row[3]:
		var fd := FallingDebris.new()
		if "belts" in fd:
			fd.set("belts", (stage.get("_map_data")["debris_zones"][0] as Dictionary).get("belts", []))
		stage.add_child(fd)
		fd.trigger_once(x, float(stage.get("GROUND_Y")), stage.get("gimmicks").call("_debris_mark_platforms"))
	await _shots(job, null)
	stage.queue_free()
	for i in 3:
		await get_tree().process_frame

func _film(job: String) -> void:
	if YARD.has(job):
		await _yard(job)
		return
	if not SET.has(job):
		print("[FILM] FAIL 없는 장면 " + job)
		return
	var stage: Node = await _boot(3 if job in ["lunge", "debris"] else 2, job)
	var sd: Node = stage.get("sentinel_director")
	var b: Node2D = sd.get("boss")
	var p: CharacterBody2D = stage.get("player")
	for n in get_tree().get_nodes_in_group("enemy"):
		if n != b:
			n.queue_free()
	b.set("_sweep_cd", 99.0)
	b.set("_lunge_cd", 99.0)
	b.set("bomb_cd", 99.0)
	b.call("_cancel_sweep")
	_put(p, SET[job][0])
	_put(b, SET[job][1])
	for i in 50:
		await get_tree().physics_frame
		_put(b, SET[job][1])
	match job:
		"charge", "missile": b.call("_begin_sweep")
		"lunge": b.call("_begin_lunge")
		"last": b.call("_arm_self_destruct")
		"bomb": b.set("bomb_cd", 0.0)
		"debris":
			for x in [900.0, 1100.0]:
				var fd := FallingDebris.new()
				stage.add_child(fd)
				fd.call("trigger_once", x, 1220.0, b.call("_debris_platforms"))
		"steam", "beside":
			_shoot()
		"pass":
			_shoot()
			for i in 90:
				await get_tree().physics_frame
				_put(b, SET[job][1])
			b.call("_begin_sweep")
	await _shots(job, b)
	GameState.debug_invincible = false
	stage.queue_free()
	for i in 3:
		await get_tree().process_frame

func _shots(job: String, b: Node2D) -> void:
	var step: int = maxi(1, int(OS.get_environment("FILM_STEP"))) if OS.get_environment("FILM_STEP") != "" else 4
	var long: int = int(OS.get_environment("FILM_LEN")) if OS.get_environment("FILM_LEN") != "" else int(LEN[job])
	var dir: String = _out.path_join(job)
	DirAccess.make_dir_recursive_absolute(dir)
	var n: int = 0
	var shot: bool = false
	for i in long:
		await RenderingServer.frame_post_draw
		if i % step == 0:
			var im: Image = get_viewport().get_texture().get_image()
			if CLEAN:
				im.save_png(dir.path_join("%05d.png" % n))
			else:
				im.save_jpg(dir.path_join("%05d.jpg" % n), 0.92)
			n += 1
		if job == "burn" and not shot and absf(b.global_position.x - _hole().x) < 60.0:
			shot = true
			_shoot()
		await get_tree().process_frame
	print("[FILM] %s %d장" % [job, n])

# 왼쪽 구멍
func _hole() -> SentinelSteam:
	for d in (get_child(get_child_count() - 1).get("hall") as CutRoom).devices:
		if d is SentinelSteam and (d as SentinelSteam).x < 1100.0:
			return d
	return null

func _shoot() -> void:
	for i in CutBox.NEED:
		_hole().box.take_damage(1, -1)

func _put(n: Node2D, at: Vector2) -> void:
	n.global_position = at
	n.set("velocity", Vector2.ZERO)
	n.reset_physics_interpolation()
