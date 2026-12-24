extends Node

# 이펙트 연속 촬영 하니스(2026-12-22 신설).
#  - 실제 스테이지를 부팅하고, 게임이 쓰는 바로 그 경로(요원의 사격, 수류탄의 폭발, 적의 피격)로 이펙트를 일으킨 뒤
#    정해진 프레임마다 화면을 잘라 한 줄로 이어 붙인다. 이펙트는 멈춘 그림 한 장으로는 판단할 수 없다.
#  - 폭발 10개와 탄 60발을 한꺼번에 띄우고 그리기 호출 수를 센다(예전 방식 그림과 나란히).
#
# 실행: python tools/map_shots.py run <출력 폴더> --scene fx --only route_back_alley,route_lab --shards 2
#   창이 필요하므로 반드시 위 명령으로 띄운다(보이지 않는 데스크톱). 직접 띄우면 사용자 화면을 가린다.
# 환경 변수(SHOT_OUT, SHOT_ONLY, SHOT_SHARD, SHOT_ACT는 MapShots와 같다):
#   FX_ACTS=explosion,shoot   찍을 장면만 고른다(기본 전부)
#   FX_DIM=1                  "화면 효과 끄기" 상태로 찍는다(접근성 확인용)
#   FX_AT=1200                무대로 쓸 x 자리(기본은 시작점 오른쪽에서 처음 나오는 평평한 바닥)

const STAGE_SCENE: String = "res://scenes/stage.tscn"
const SEED: int = 20261222
const DEFAULT_ROUTES: Array = ["route_back_alley", "route_lab"]

# 장면마다 찍을 프레임, 칸 크기, 발밑 기준으로 화면 중심을 얼마나 옮길지.
const ACTS: Array = [
	{"id": "explosion", "ages": [0, 2, 4, 8, 14, 22, 32], "cell": Vector2i(270, 260), "off": Vector2(0.0, -56.0)},
	{"id": "explosion_air", "ages": [0, 2, 4, 8, 14, 22, 32], "cell": Vector2i(270, 260), "off": Vector2(0.0, -150.0)},
	{"id": "bomb", "ages": [0, 2, 4, 8, 14, 22, 32], "cell": Vector2i(250, 230), "off": Vector2(0.0, -50.0)},
	{"id": "grenade", "ages": [2, 8, 14, 20, 26, 32], "cell": Vector2i(270, 200), "off": Vector2(40.0, -60.0)},
	{"id": "shoot", "ages": [0, 1, 2, 4, 6, 8, 11, 15], "cell": Vector2i(250, 130), "off": Vector2(30.0, -34.0)},
	{"id": "shoot_t2", "ages": [0, 1, 2, 4, 6, 8, 11, 15], "cell": Vector2i(250, 130), "off": Vector2(30.0, -34.0)},
	{"id": "shoot_t3", "ages": [0, 1, 2, 4, 6, 8, 11, 15], "cell": Vector2i(250, 130), "off": Vector2(30.0, -34.0)},
	{"id": "hit", "ages": [2, 4, 5, 6, 8, 11, 16], "cell": Vector2i(230, 130), "off": Vector2(30.0, -34.0)},
	{"id": "kill", "ages": [4, 5, 7, 10, 15, 22, 30], "cell": Vector2i(230, 170), "off": Vector2(40.0, -44.0)},
	{"id": "kill_elite", "ages": [4, 5, 7, 10, 15, 22, 30], "cell": Vector2i(230, 190), "off": Vector2(40.0, -50.0)},
	{"id": "shield", "ages": [2, 4, 5, 6, 8, 11, 16], "cell": Vector2i(230, 130), "off": Vector2(30.0, -34.0)},
	{"id": "enemy_fire", "ages": [0, 2, 4, 8, 16, 26, 30, 34], "cell": Vector2i(230, 120), "off": Vector2(0.0, -36.0)},
	{"id": "guard_fire", "ages": [0, 1, 2, 3, 5, 8, 12, 20], "cell": Vector2i(230, 120), "off": Vector2(50.0, -36.0)},
	{"id": "sniper_fire", "ages": [0, 1, 2, 4, 7, 12, 20], "cell": Vector2i(330, 120), "off": Vector2(0.0, -36.0)},
	{"id": "bomber_blast", "ages": [0, 2, 4, 8, 14, 22, 32], "cell": Vector2i(300, 230), "off": Vector2(0.0, -60.0)},
	{"id": "immune", "ages": [0, 3, 6, 12, 20, 34], "cell": Vector2i(230, 200), "off": Vector2(0.0, -50.0)},
	{"id": "crossfire", "ages": [3, 6, 9], "cell": Vector2i(640, 230), "off": Vector2(0.0, -70.0)},
	{"id": "dash", "ages": [1, 3, 5, 8, 11, 15, 20], "cell": Vector2i(250, 120), "off": Vector2(20.0, -34.0)},
	{"id": "dash_boost", "ages": [1, 3, 5, 8, 11, 15, 20], "cell": Vector2i(250, 120), "off": Vector2(20.0, -34.0)},
	{"id": "land", "ages": [0, 2, 5, 9, 14, 20], "cell": Vector2i(190, 120), "off": Vector2(0.0, -34.0)},
	{"id": "air_jump", "ages": [0, 2, 5, 9, 14, 20], "cell": Vector2i(170, 200), "off": Vector2(0.0, -110.0)},
	{"id": "glide", "ages": [4, 14, 24, 34, 44], "cell": Vector2i(170, 170), "off": Vector2(0.0, -110.0)},
	{"id": "barrier", "ages": [6, 24, 42, 60], "cell": Vector2i(150, 130), "off": Vector2(0.0, -32.0)},
	{"id": "barrier_pop", "ages": [0, 2, 5, 9, 14, 20], "cell": Vector2i(230, 200), "off": Vector2(0.0, -32.0)},
	{"id": "hurt", "ages": [2, 5, 12, 20], "cell": Vector2i(1276, 716), "off": Vector2(0.0, -200.0)},
	{"id": "level_up", "ages": [0, 4, 10, 18, 28, 42], "cell": Vector2i(190, 190), "off": Vector2(0.0, -56.0)},
	{"id": "xp", "ages": [2, 30, 34, 37, 40, 44, 50], "cell": Vector2i(190, 130), "off": Vector2(20.0, -34.0)},
	{"id": "hp", "ages": [2, 6, 8, 10, 13, 18, 26], "cell": Vector2i(190, 130), "off": Vector2(20.0, -34.0)},
	{"id": "steam", "ages": [14, 38, 46, 54, 68, 84, 96], "cell": Vector2i(170, 320), "off": Vector2(0.0, -140.0)},
	{"id": "arc", "ages": [12, 40, 50, 56, 64, 76, 100], "cell": Vector2i(330, 100), "off": Vector2(0.0, -34.0)},
	{"id": "fire", "ages": [2, 20, 44, 80, 110, 126], "cell": Vector2i(220, 90), "off": Vector2(0.0, -28.0)},
	{"id": "debris", "ages": [16, 48, 84, 88, 92, 98, 108, 118], "cell": Vector2i(170, 230), "off": Vector2(0.0, -84.0)},
	{"id": "drip", "ages": [18, 50, 60, 66, 70, 74, 82], "cell": Vector2i(120, 240), "off": Vector2(0.0, -96.0)},
	{"id": "jet", "ages": [14, 48, 58, 64, 80, 104, 126], "cell": Vector2i(430, 130), "off": Vector2(20.0, -46.0)},
	{"id": "beam", "ages": [6, 26, 52, 58, 74, 98], "cell": Vector2i(400, 330), "off": Vector2(6.0, -132.0)},
	{"id": "boss_purge", "ages": [8, 30, 60, 90], "cell": Vector2i(600, 330), "off": Vector2(0.0, -120.0)},
	{"id": "boss_trail", "ages": [4, 20, 60, 100, 112], "cell": Vector2i(420, 150), "off": Vector2(0.0, -60.0)},
	{"id": "boss_mark", "ages": [4, 22, 40], "cell": Vector2i(420, 260), "off": Vector2(40.0, -90.0)},
	{"id": "boss_slam", "ages": [1, 4, 8, 14, 22, 32], "cell": Vector2i(320, 180), "off": Vector2(0.0, -50.0)},
	{"id": "boss_blast", "ages": [1, 4, 8, 13, 19, 27, 36], "cell": Vector2i(640, 420), "off": Vector2(0.0, -150.0)},
	{"id": "deck", "ages": [5, 24, 40, 46, 70, 104], "cell": Vector2i(360, 350), "off": Vector2(0.0, -140.0)},
	{"id": "gaze", "ages": [6, 20, 32, 38, 41, 44, 48], "cell": Vector2i(460, 280), "off": Vector2(0.0, -110.0)},
	{"id": "mortar", "ages": [4, 20, 40, 44, 50, 70], "cell": Vector2i(520, 330), "off": Vector2(20.0, -120.0)},
	{"id": "rsweep", "ages": [10, 60, 94, 140, 160], "cell": Vector2i(700, 330), "off": Vector2(60.0, -130.0)},
	{"id": "chase", "ages": [20, 60, 100, 140], "cell": Vector2i(640, 420), "off": Vector2(0.0, -150.0)},
	{"id": "chase_up", "ages": [20, 60, 110, 150], "cell": Vector2i(640, 420), "off": Vector2(0.0, -150.0)},
	{"id": "train", "ages": [2, 18, 21, 24, 27, 30, 36], "cell": Vector2i(760, 300), "off": Vector2(0.0, -100.0)},
	{"id": "core", "ages": [4, 40, 60, 66, 74], "cell": Vector2i(760, 330), "off": Vector2(0.0, -110.0)},
	{"id": "eye", "ages": [4, 30, 44, 50, 58, 66, 92, 120, 134, 150], "cell": Vector2i(380, 330), "off": Vector2(0.0, -130.0)},
	{"id": "antenna", "ages": [4, 40, 62, 70, 80, 100], "cell": Vector2i(300, 380), "off": Vector2(0.0, -150.0)},
	{"id": "socket", "ages": [4, 40, 62, 70, 80, 100], "cell": Vector2i(300, 220), "off": Vector2(0.0, -70.0)},
	{"id": "sdband", "ages": [2, 60], "cell": Vector2i(900, 360), "off": Vector2(0.0, -120.0)},
	{"id": "hatch", "ages": [1, 5, 12, 30, 55], "cell": Vector2i(320, 180), "off": Vector2(0.0, -50.0)},
	{"id": "intro", "ages": [2, 30, 50, 80], "cell": Vector2i(900, 460), "off": Vector2(0.0, -150.0)},
	{"id": "water", "ages": [2, 40, 70, 100, 140], "cell": Vector2i(560, 300), "off": Vector2(0.0, -80.0)},
	{"id": "light", "ages": [2, 60, 120], "cell": Vector2i(860, 420), "off": Vector2(0.0, -150.0)},
	{"id": "trap", "ages": [4, 30, 44, 48, 50, 52, 60], "cell": Vector2i(400, 160), "off": Vector2(60.0, -60.0)},
	{"id": "trip", "ages": [4, 30, 44, 50, 64, 90], "cell": Vector2i(260, 260), "off": Vector2(0.0, -110.0)},
	{"id": "wind", "ages": [20, 80, 120, 160], "cell": Vector2i(640, 360), "off": Vector2(0.0, -130.0)},
	{"id": "cover", "ages": [0, 3, 10, 21, 24, 30, 40], "cell": Vector2i(220, 150), "off": Vector2(0.0, -46.0)},
	{"id": "missile", "ages": [2, 8, 14, 20, 24, 26, 30, 38], "cell": Vector2i(230, 140), "off": Vector2(0.0, -40.0)},
]

var _out: String = "user://fx_shots"
var _act_no: int = 0
var _acts: PackedStringArray = PackedStringArray()
var _saved: int = 0
var _stage: Node = null
var _player: CharacterBody2D = null
var _cam: Camera2D = null
var _temp: Array = []        # 장면마다 만들고 치우는 노드
var _zoom: float = 1.0

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("SHOT_OUT") != "":
		_out = OS.get_environment("SHOT_OUT")
	if OS.get_environment("SHOT_ACT") != "":
		_act_no = int(OS.get_environment("SHOT_ACT"))
	if OS.get_environment("FX_ACTS") != "":
		_acts = OS.get_environment("FX_ACTS").split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()

func _run() -> void:
	var only: Array = DEFAULT_ROUTES
	if OS.get_environment("SHOT_ONLY") != "":
		only = Array(OS.get_environment("SHOT_ONLY").split(","))
	var shard: PackedStringArray = OS.get_environment("SHOT_SHARD").split("/")
	var si: int = 0
	var sn: int = 1
	if shard.size() == 2:
		si = int(shard[0])
		sn = maxi(1, int(shard[1]))
	for i in only.size():
		if i % sn != si:
			continue
		var parts: PackedStringArray = str(only[i]).split(":")
		await _film_route(parts[0], int(parts[1]) if parts.size() > 1 else 0)
	print("[SHOTS] DONE saved=", _saved)
	get_tree().quit()

func _film_route(rid: String, seg: int) -> void:
	var route: Dictionary = {}
	for r in RouteData.ALL_ROUTES:
		var d: Dictionary = r
		if str(d.get("id", "")) == rid:
			route = d
	if route.is_empty():
		print("[SHOTS] FAIL 없는 맵 ", rid)
		return
	GameState.start_main_game()
	GameState.player_level = 99   # 레벨업 오버레이 pause 차단(하니스 표준 가드)
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = _stage_index_for(route)
	GameState.record_route_choice(route, "")
	GameState.current_segment = seg
	GameState.screen_fx_enabled = OS.get_environment("FX_DIM") != "1"
	seed(SEED)
	_stage = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child(_stage)
	for i in 40:
		await get_tree().physics_frame
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
		if _player != null:
			_player.set("clear_protect", true)
	for c in _stage.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	for n in get_tree().get_nodes_in_group("enemy"):
		(n as Node).queue_free()
	var at: Vector2 = _find_spot()
	_cam = Camera2D.new()
	var src: Camera2D = _stage.get("camera") as Camera2D
	_zoom = src.zoom.x if src != null else 1.0
	_cam.zoom = Vector2(_zoom, _zoom)
	add_child(_cam)
	print("[FX] ", rid, ":", seg, " 자리=", at, " 배율=", _zoom)
	for a in ACTS:
		var act: Dictionary = a
		if _acts.is_empty() or _acts.has(str(act["id"])):
			await _film(act, rid, seg, at)
	if _acts.is_empty() or _acts.has("stress"):
		await _stress(rid, at)
	_cam.queue_free()
	_stage.queue_free()
	GameState.skills = {}
	Engine.time_scale = 1.0
	await get_tree().process_frame
	await get_tree().process_frame

func _stage_index_for(route: Dictionary) -> int:
	if _act_no > 0:
		return GameState.act_start_stage(_act_no - 1)
	for s in 15:
		if RouteData._stage_in_range(route, s):
			return s
	return 1

# 좌우 170px가 평평하고 위로 230px가 빈 첫 자리.
func _find_spot() -> Vector2:
	var start: Vector2 = _player.global_position
	if OS.get_environment("FX_AT") != "":
		return _floor_at(float(OS.get_environment("FX_AT")), start.y - 160.0)
	var x: float = start.x + 200.0
	while x < start.x + 4200.0:
		var c: Vector2 = _floor_at(x, start.y - 160.0)
		var ok: bool = c.is_finite()
		for dx in [-170.0, -90.0, 90.0, 170.0]:
			if not ok:
				break
			var s: Vector2 = _floor_at(x + float(dx), c.y - 60.0)
			ok = s.is_finite() and absf(s.y - c.y) < 1.0
		if ok:
			var up := PhysicsRayQueryParameters2D.create(c + Vector2(0.0, -4.0), c + Vector2(0.0, -230.0), 1)
			ok = _player.get_world_2d().direct_space_state.intersect_ray(up).is_empty()
		if ok:
			return c
		x += 30.0
	return start

func _floor_at(x: float, from_y: float) -> Vector2:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, from_y), Vector2(x, from_y + 700.0), 1)
	var hit: Dictionary = _player.get_world_2d().direct_space_state.intersect_ray(q)
	return hit["position"] if not hit.is_empty() else Vector2.INF

# ── 촬영 ─────────────────────────────────────────────────────

func _film(act: Dictionary, rid: String, seg: int, at: Vector2) -> void:
	var id: String = str(act["id"])
	var ages: Array = act["ages"]
	var cell: Vector2i = act["cell"]
	var off: Vector2 = act["off"]
	_cam.global_position = at + off
	_cam.make_current()
	_cam.reset_physics_interpolation()
	await _prepare(id, at)
	await _action(id, at)
	# 창이 1280x720 보다 크면(--size 2560x1440) 화면 한 점이 그만큼 잘다. 자르는 칸도 같은 배율로 키운다.
	var dense: float = get_viewport().get_final_transform().x.x
	cell = Vector2i(Vector2(cell) * dense)
	var strip := Image.create_empty((cell.x + 4) * ages.size() - 4, cell.y, false, Image.FORMAT_RGB8)
	var last: int = int(ages[ages.size() - 1])
	for f in last + 1:
		await RenderingServer.frame_post_draw
		var k: int = ages.find(f)
		if k < 0:
			continue
		var img: Image = get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var vs: Vector2i = img.get_size()
		var screen_c: Vector2 = get_viewport().get_canvas_transform() * (at + off) * dense
		var tl := Vector2i(clampi(int(screen_c.x) - cell.x / 2, 0, vs.x - cell.x), clampi(int(screen_c.y) - cell.y / 2, 0, vs.y - cell.y))
		strip.blit_rect(img, Rect2i(tl, cell), Vector2i(k * (cell.x + 4), 0))
	var path: String = "%s/%s__%s_s%d.png" % [_out, id, rid, seg]
	if strip.save_png(path) == OK:
		_saved += 1
	else:
		print("[SHOTS] FAIL ", path)
	await _tidy(at)

func _tidy(at: Vector2) -> void:
	for n in _temp:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_temp.clear()
	for g in ["enemy", "player_bullet", "enemy_bullet", "exp_orb", "boss_missile"]:
		for n in get_tree().get_nodes_in_group(g):
			(n as Node).queue_free()
	Input.action_release("jump")
	Engine.time_scale = 1.0
	GameState.skills = {}
	_player.set("barrier_ready", false)
	_put_player(at, 1)
	for i in 50:
		await get_tree().process_frame

func _put_player(at: Vector2, face: int) -> void:
	_player.global_position = at
	_player.velocity = Vector2.ZERO
	_player.set("facing", face)
	_player.set("attack_cd", 0.0)
	_player.set("dash_cd", 0.0)
	_player.reset_physics_interpolation()

func _wall(at: Vector2, size: Vector2) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = 1
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = size
	cs.shape = rs
	b.add_child(cs)
	var p := Polygon2D.new()
	var h: Vector2 = size * 0.5
	p.polygon = PackedVector2Array([-h, Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)])
	p.color = Color(0.17, 0.18, 0.21)
	b.add_child(p)
	_stage.add_child(b)
	b.global_position = at
	_temp.append(b)

# 적을 세워 둔다. AI는 멈춰 두고 피격 처리만 진짜 코드로 돌린다.
func _dummy(kind: int, at: Vector2, face: int, elite: bool = false, hp: int = 0) -> Node2D:
	var e: Node2D = _stage.call("_spawn_enemy", kind, at)
	e.set("dir", face)
	if elite:
		e.set("elite", true)
	if hp > 0:
		e.set("hp", hp)
	e.set_physics_process(false)
	e.set_process(false)
	e.call("flip_visual", face < 0)
	# 얼려 두면 바닥에 닿았다는 판정이 없어 몸 그림이 공중 자세를 잡는다. 한 번 눌러 세워 둔다.
	(e as CharacterBody2D).velocity = Vector2(0.0, 60.0)
	(e as CharacterBody2D).move_and_slide()
	(e as CharacterBody2D).velocity = Vector2.ZERO
	return e

# 진짜 행동 코드로 움직이는 적을 놓고, done 이 참이 되는 순간까지 기다린다(길어야 6초).
func _until(done: Callable) -> void:
	for i in 360:
		await get_tree().physics_frame
		if bool(done.call()):
			return
	print("[SHOTS] FAIL 기다린 일이 일어나지 않음")

# 라이벌의 눈은 스스로 자리와 공격을 고르므로, 상태만 손으로 옮겨 가며 찍는다.
func _drive_eye(fv: Node2D, at: Vector2) -> void:
	var home: Vector2 = at + Vector2(0.0, -130.0)
	for f in 160:
		await get_tree().physics_frame
		if not is_instance_valid(fv):
			return
		var t: float = float(f) / 60.0
		fv.set("_t", t)
		fv.set("_lid", 0.0)
		fv.set("_warp_t", maxf(0.0, 0.4 - maxf(0.0, t - 1.9)) if t >= 1.9 else 0.0)
		fv.set("_hit_flash_t", maxf(0.0, 0.25 - (t - 1.5)) if t >= 1.5 else 0.0)
		if t < 0.7:
			fv.set("state", 0 if t < 0.3 else 1)
			fv.set("_state_t", t)
		else:
			fv.set("state", 2)
			fv.set("_state_t", t - 0.7)
			fv.set("_gaze_on", t < 1.0)
			fv.set("_gaze_t", t - 0.7)
			if f == 60:
				fv.call("_fire_near_ring")
			elif f > 60:
				fv.set("_ring_t", t - 1.0)
		if f == 114:
			fv.set("_warp_from", home)
			fv.global_position = home + Vector2(120.0, -20.0)
			fv.reset_physics_interpolation()
		fv.queue_redraw()
		(fv.get("_glow") as Node2D).queue_redraw()
		(fv.get("_light") as Node2D).queue_redraw()

func _prepare(id: String, at: Vector2) -> void:
	match id:
		"shoot", "shoot_t2", "shoot_t3":
			_put_player(at + Vector2(-54.0, 0.0), 1)
			_wall(at + Vector2(116.0, -70.0), Vector2(20.0, 140.0))
			if id == "shoot_t2":
				GameState.skills = {"fire_boost": 2}
			elif id == "shoot_t3":
				GameState.skills = {"fire_boost": 3}
		"hit":
			_put_player(at + Vector2(-54.0, 0.0), 1)
			_dummy(0, at + Vector2(66.0, 0.0), -1, false, 9)
		"kill":
			_put_player(at + Vector2(-54.0, 0.0), 1)
			_dummy(0, at + Vector2(66.0, 0.0), -1, false, 1)
		"kill_elite":
			_put_player(at + Vector2(-54.0, 0.0), 1)
			# 엘리트 여부는 태어날 때 처치 신호에 묶이므로 연습장의 강제 승격 스위치를 잠깐 켠다.
			GameState.playground_active = true
			GameState.debug_force_elite = true
			_dummy(0, at + Vector2(66.0, 0.0), -1, true, 1)
			GameState.debug_force_elite = false
			GameState.playground_active = false
		"shield":
			_put_player(at + Vector2(-54.0, 0.0), 1)
			_dummy(4, at + Vector2(66.0, 0.0), -1, false, 9)
		"guard_fire", "sniper_fire":
			# 정찰병은 240에서 260 사이로 떨어져 있을 때만 쏘고, 더 가까우면 돌진한다.
			_put_player(at + Vector2(-168.0 if id == "guard_fire" else -140.0, 0.0), 1)
		"bomber_blast":
			_put_player(at + Vector2(-90.0, 0.0), 1)
		"immune":
			_put_player(at + Vector2(-300.0, 0.0), 1)
			_dummy(4, at, -1, true, 9)
		"crossfire":
			_put_player(at + Vector2(-260.0, 0.0), 1)
		"dash", "dash_boost":
			_put_player(at + Vector2(-70.0, 0.0), 1)
			GameState.skills = {"dash": 1} if id == "dash" else {"dash": 1, "dash_boost": 2}
		"xp", "hp", "land", "air_jump", "glide", "barrier", "barrier_pop", "level_up":
			_put_player(at, 1)
			if id == "air_jump":
				GameState.skills = {"double_jump": 1}
			elif id == "glide":
				GameState.skills = {"glide": 1}
			elif id == "barrier" or id == "barrier_pop":
				GameState.skills = {"barrier": 1}
				_player.set("barrier_ready", true)
		_:
			_put_player(at + Vector2(-600.0, 0.0), 1)
	for i in 4:
		await get_tree().physics_frame

func _action(id: String, at: Vector2) -> void:
	await get_tree().process_frame
	match id:
		"explosion", "explosion_air":
			var g := Grenade.new()
			g.radius = 90.0
			_stage.add_child(g)
			g.global_position = at + (Vector2(0.0, -6.0) if id == "explosion" else Vector2(0.0, -150.0))
			g.explode()
		"bomb":
			var b: Node2D = load("res://scripts/Bomb.gd").new()
			_stage.add_child(b)
			b.global_position = at + Vector2(0.0, -6.0)
			b.call("_explode")
		"grenade":
			var g2 := Grenade.new()
			g2.velocity = Vector2(260.0, -330.0)
			_stage.add_child(g2)
			g2.global_position = at + Vector2(-70.0, -34.0)
			g2.reset_physics_interpolation()
			_temp.append(g2)
		"shoot", "shoot_t2", "shoot_t3", "hit", "kill", "kill_elite", "shield":
			_player.call("_try_attack")
		"enemy_fire":
			_wall(at + Vector2(-104.0, -60.0), Vector2(20.0, 120.0))
			_enemy_shot(at + Vector2(30.0, -30.0), Vector2(-240.0, 0.0))
		"guard_fire":
			_stage.call("_spawn_enemy", 0, at + Vector2(82.0, 0.0))
			await _until(func() -> bool: return not get_tree().get_nodes_in_group("enemy_bullet").is_empty())
		"sniper_fire":
			var sn: Node2D = _stage.call("_spawn_enemy", 1, at + Vector2(110.0, 0.0))
			var mind: Object = sn.get("behavior")
			await _until(func() -> bool: return mind.get("aim_line") != null)
			await _until(func() -> bool: return mind.get("aim_line") == null)
		"bomber_blast":
			var bo: Node2D = _stage.call("_spawn_enemy", 3, at + Vector2(10.0, 0.0))
			await _until(func() -> bool: return not is_instance_valid(bo) or bool(bo.get("dead")))
		"immune":
			for n in get_tree().get_nodes_in_group("enemy"):
				(n as Node).call("take_damage", 2, 0)
			Fx.explosion(_stage, at + Vector2(-34.0, -6.0), 90.0)
		"crossfire":
			for i in 3:
				_player_shot(at + Vector2(-240.0 + 34.0 * i, -31.0 - 24.0 * i), 0.0, 0)
				_enemy_shot(at + Vector2(250.0 - 60.0 * i, -36.0 - 30.0 * i), Vector2(-240.0, 0.0))
				_enemy_shot(at + Vector2(200.0 - 70.0 * i, -120.0), Vector2(-240.0, 120.0 * (float(i) - 1.0)))
			_player_shot(at + Vector2(-120.0, -100.0), 0.0, 1)
			_player_shot(at + Vector2(-60.0, -120.0), 0.0, 3)
		"dash", "dash_boost":
			_player.call("_try_dash")
		"land":
			Fx.land_dust(_stage, at, 0.8)
		"air_jump":
			# 땅에서 떨어진 것을 몸이 알아챌 때까지 두 틱 기다렸다가 두 번째 점프를 시킨다.
			_player.global_position = at + Vector2(0.0, -104.0)
			_player.velocity.y = 0.0
			_player.reset_physics_interpolation()
			for i in 2:
				await get_tree().physics_frame
			_player.set("_coyote_t", 0.0)
			_player.set("jumps_used", 1)
			_player.call("_try_jump")
		"glide":
			# 점프 누름이 먼저 소비된 뒤에 공중으로 옮겨야 활강만 남는다.
			Input.action_press("jump")
			for i in 4:
				await get_tree().physics_frame
			_player.global_position = at + Vector2(0.0, -168.0)
			_player.velocity = Vector2(0.0, 80.0)
			_player.set("jumps_used", 9)
			_player.reset_physics_interpolation()
		"barrier_pop":
			_player.call("_show_shield_flash")
		"hurt":
			_stage.call("_on_player_damaged")
		"level_up":
			_player.call("_play_skill_acquire_flash")
		"xp":
			for i in 3:
				var orb: Node2D = _orb_maker().call("_spawn_orb", at + Vector2(60.0 + 16.0 * i, -40.0))
				orb.set("attract_range", 400.0)
		"hp":
			var h: Node2D = _orb_maker().call("_spawn_hp_orb", at + Vector2(52.0, -26.0))
			_temp.append(h)
			var tw: Tween = h.create_tween()
			tw.tween_property(h, "global_position", at + Vector2(0.0, -20.0), 0.12)
		"steam":
			var v: Node2D = SteamVent.new()
			_stage.add_child(v)
			v.global_position = at
			_temp.append(v)
		"arc":
			var ea := ElectricArc.new()
			ea.setup(at.x - 140.0, at.x + 140.0, at.y, 1.9 / 3.6)
			_stage.add_child(ea)
			_temp.append(ea)
		"fire":
			var fp := FirePatch.new()
			_stage.add_child(fp)
			fp.setup(at)
			_temp.append(fp)
		"debris":
			var fd := FallingDebris.new()
			fd.top_y = at.y - 640.0
			_stage.add_child(fd)
			fd.trigger_once(at.x, at.y)
			_temp.append(fd)
		"drip":
			var cd := CondensateDrip.new()
			cd.setup({"x": at.x, "src_y": at.y - 196.0, "interval": 0.02}, at.y)
			_stage.add_child(cd)
			_temp.append(cd)
		"jet":
			var dj := DischargeJet.new()
			dj.setup({"x": at.x - 170.0, "dir": 1, "len": 340.0, "phase": 2.6 / 4.8}, at.y)
			_stage.add_child(dj)
			_temp.append(dj)
		"beam":
			var sb := SweepBeam.new()
			sb.setup({"x_start": at.x - 150.0, "x_end": at.x + 170.0, "y_top": at.y - 270.0, "y_bot": at.y + 24.0, "speed": 380.0,
				"rest": 0.2, "telegraph": 0.7, "beam_half": 24.0}, [], 90.0)
			_stage.add_child(sb)
			_temp.append(sb)
		"deck":
			var rd := RivalDeckDischarge.new()
			rd.setup(at.x, at.y)
			rd.rest_dur = 0.0
			_stage.add_child(rd)
			_temp.append(rd)
		"gaze":
			var ga := Node2D.new()
			var gb := Node2D.new()
			for g in [ga, gb]:
				_stage.add_child(g)
				_temp.append(g)
			ga.global_position = at + Vector2(-190.0, -200.0)
			gb.global_position = at + Vector2(170.0, 0.0)
			var gz := RivalGazeBeam.new()
			_stage.add_child(gz)
			_temp.append(gz)
			gz.aim(ga, gb)
			get_tree().create_timer(0.5, true).timeout.connect(gz.lock)
		"mortar":
			var mo := RivalMortar.new()
			mo.setup(Vector2.RIGHT, at.x - 60.0, at.x + 260.0, at.y)
			_stage.add_child(mo)
			mo.global_position = at + Vector2(-190.0, -170.0)
			_temp.append(mo)
		"rsweep":
			var rs := RivalSweep.new()
			_stage.add_child(rs)
			rs.position = Vector2(at.x - 260.0, at.y - RivalSweep.H + 60.0)
			rs.ground_known = true
			rs.from_left = false        # 경고가 시작될 때 뒤집혀 왼쪽에서 들어온다
			rs.t = 99.0
			_temp.append(rs)
		"chase", "chase_up":
			var ch := ChaseHazard.new()
			_stage.add_child(ch)
			if id == "chase":
				ch.setup(at.x - 330.0, 120.0, 6000.0)
			else:
				ch.setup(at.y + 60.0, 60.0, 6000.0, INF, "y_up", 100.0)
			_temp.append(ch)
		"train":
			var th := TrainHazard.new()
			_stage.add_child(th)
			th.setup({"interval": 0.0, "telegraph": 0.05, "speed": 2400.0, "dmg": 0, "lights": [at.x + 200.0]}, at.y, at.x + 900.0, [], 90.0)
			th.x_min = at.x - 1000.0
			_temp.append(th)
		"core":
			var dc := DefenseCore.new()
			_stage.add_child(dc)
			dc.position = at
			dc.setup(14.0, 330.0, 1.0)
			_temp.append(dc)
			_dummy(0, at + Vector2(150.0, 0.0), -1, false, 99)
		"eye":
			var fv := FalseVeil.new()
			_stage.add_child(fv)
			_temp.append(fv)
			fv.global_position = at + Vector2(0.0, -130.0)
			fv.reset_physics_interpolation()
			fv.set_physics_process(false)
			_drive_eye(fv, at)
		"antenna", "socket":
			var dev: Node2D = RivalAntenna.new() if id == "antenna" else RivalCoreSocket.new()
			_stage.add_child(dev)
			_temp.append(dev)
			dev.position = at
			get_tree().create_timer(1.0, true).timeout.connect(func() -> void: dev.call("collapse"))
		"water":
			var wl := WaterLevel.new()
			_stage.add_child(wl)
			wl.setup({"low_y": at.y - 10.0, "high_y": at.y - 130.0, "rise": 1.2, "hold_high": 9.0, "hold_low": 0.0, "start_delay": 0.0, "dmg": 0}, 6000.0, at.y + 20.0, at.y)
			_temp.append(wl)
		"light":
			var sl := Searchlight.new()
			_stage.add_child(sl)
			sl.setup({"x": at.x - 330.0, "y": at.y - 280.0, "from_deg": 12.0, "to_deg": 44.0, "period": 4.0, "len": 900.0, "pole_h": 272.0})
			_temp.append(sl)
		"trap":
			var bt := BulletTrap.new()
			bt.setup(Vector2.RIGHT, 0.8, 0.0, 0.5)
			_stage.add_child(bt)
			bt.position = at + Vector2(-90.0, -60.0)
			_temp.append(bt)
		"trip":
			var tw2 := LaserTripwire.new()
			tw2.setup(Vector2.DOWN, 210.0, "none", 1.0)
			_stage.add_child(tw2)
			tw2.position = at + Vector2(0.0, -214.0)
			_temp.append(tw2)
			get_tree().create_timer(0.7, true).timeout.connect(func() -> void: tw2.call("_trip"))
		"wind":
			var wg := WindGust.new()
			_stage.add_child(wg)
			wg.setup({"calm": 2.4, "telegraph": 0.8, "gust": 4.0, "speed": 0.0001}, 2600.0, at.y + 200.0)
			wg.speed = 170.0
			wg.set("_t", 2.2)
			_temp.append(wg)
		"boss_purge":
			var hub := Node2D.new()
			_stage.add_child(hub)
			hub.global_position = at + Vector2(0.0, -200.0)
			_temp.append(hub)
			var glow := BossSentinel._HeatGlow.new()
			glow.heat = 1.0
			hub.add_child(glow)
			var parts: Array = []
			for side in [-1, 1]:
				var pc := BossSentinel._PurgeCloud.new()
				pc.side = side
				hub.add_child(pc)
				parts.append(pc)
			var pl := BossSentinel._PurgeColumn.new()
			pl.length = 200.0
			hub.add_child(pl)
			var tw: Tween = hub.create_tween()
			tw.tween_method(func(k: float) -> void:
				pl.k = k
				pl.queue_redraw()
				for c in parts:
					c.reach = 260.0 * k
					c.queue_redraw(), 0.0, 1.0, 1.6)
		"sdband":
			var sd := ColorRect.new()
			sd.color = Color(0.95, 0.18, 0.18, 0.16)
			sd.position = Vector2(at.x - 1100.0, at.y - 230.0)
			sd.size = Vector2(2200.0, 230.0)
			sd.z_index = 1
			_stage.add_child(sd)
			var sdl := BossSentinel._SdBand.new()
			sdl.h = 230.0
			sdl.z_index = 4
			sd.add_child(sdl)
			_temp.append(sd)
		"hatch":
			var sdir := SentinelDirector.new()
			_temp.append(sdir)
			var hn := Fx.canvas(_stage, sdir._draw_hatch, 2)
			hn.position = at
			_temp.append(hn)
			hn.create_tween().tween_property(hn, "modulate:a", 0.0, 1.2)
			Fx.spark_shower(_stage, at + Vector2(0.0, -6.0), 1.1, Color(1.0, 0.76, 0.36))
			Fx.smoke_pop(_stage, at + Vector2(0.0, -8.0), 1.2, Color(0.30, 0.29, 0.31), at.y)
		"intro":
			var dim := ColorRect.new()
			dim.color = Color(0.01, 0.01, 0.03, 0.74)
			dim.position = at + Vector2(-700.0, -600.0)
			dim.size = Vector2(1400.0, 900.0)
			dim.z_index = 20
			_stage.add_child(dim)
			_temp.append(dim)
			for s in [-1, 1]:
				var pn := SentinelDirector.shutter_panel(int(s))
				pn.position = at + Vector2(0.0, -370.0)
				pn.z_index = 21
				_stage.add_child(pn)
				_temp.append(pn)
				pn.create_tween().tween_property(pn, "position:x", pn.position.x + 280.0 * float(s), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
				pn.create_tween().tween_property(pn, "modulate:a", 0.4, 1.0)
			for i in 3:
				var sc := SentinelDirector.spot_cone(at.x + float(i - 1) * 130.0)
				sc.position.y = at.y - 440.0
				sc.z_index = 22
				sc.modulate.a = 0.0
				_stage.add_child(sc)
				_temp.append(sc)
				var sct := sc.create_tween()
				sct.tween_interval(0.35 + 0.3 * float(i))
				sct.tween_property(sc, "modulate:a", 1.0, 0.25)
		"boss_trail":
			for i in 6:
				var seg := BossSentinel._SweepTrail.new()
				seg.band_y = at.y - 70.0
				seg.life_t = 2.0
				seg.life_max = 2.0
				seg.x0 = at.x - 192.0 + 64.0 * float(i)
				seg.x1 = seg.x0 + 64.0
				seg.z_index = 3
				_stage.add_child(seg)
				_temp.append(seg)
		"boss_mark":
			var bh := Node2D.new()
			_stage.add_child(bh)
			bh.global_position = at + Vector2(170.0, -210.0)
			_temp.append(bh)
			var mk := BossSentinel._LungeMarker.new()
			mk.boss_ref = bh
			mk.z_index = 4
			_stage.add_child(mk)
			mk.global_position = at
			_temp.append(mk)
			mk.create_tween().tween_property(mk, "k", 1.0, 0.7)
		"boss_slam":
			Fx.shockwave(_stage, at, 130.0, Color(1.0, 0.40, 0.26))
			Fx.rubble(_stage, at, 1.25)
			Fx.impact(_stage, at + Vector2(0.0, -8.0), Vector2.UP, Fx.Mat.METAL, Color.WHITE, 2.0)
		"boss_blast":
			Fx.chain_blast(_stage, at + Vector2(0.0, -120.0), 320.0)
			for i in 10:
				var sh := BossSentinel._Shard.new()
				_stage.add_child(sh)
				sh.global_position = at + Vector2(0.0, -140.0)
				sh.vel = Vector2(lerpf(-520.0, 520.0, float(i) / 9.0), -420.0 - 480.0 * absf(sin(float(i) * 2.4)))
				sh.col = Color(1.0, 0.6, 0.3) if i % 2 == 0 else Color(1.0, 0.85, 0.45)
				sh.z_index = 8
				_temp.append(sh)
		"cover":
			var dc := DestructibleCover.new()
			dc.setup(96.0, 72.0, 3)
			_stage.add_child(dc)
			dc.global_position = at
			_temp.append(dc)
			for i in 3:
				get_tree().create_timer(0.17 * i, true).timeout.connect(dc.hit_by_bullet)
		"missile":
			_wall(at + Vector2(110.0, -60.0), Vector2(20.0, 120.0))
			var m: Node2D = load("res://scripts/BossMissile.gd").new()
			m.set("velocity", Vector2(420.0, 0.0))
			m.set("homing", false)
			_stage.add_child(m)
			m.global_position = at + Vector2(-90.0, -44.0)

# 경험치와 회복 오브를 만드는 함수가 있는 곳. Stage.gd를 나눈 뒤로는 Stage의 rewards(StageRewards)가 만든다.
func _orb_maker() -> Object:
	return _stage if _stage.has_method("_spawn_orb") else _stage.get("rewards") as Object

func _enemy_shot(at: Vector2, vel: Vector2) -> Node2D:
	var b := EnemyBullet.new()
	b.velocity = vel
	_stage.add_child(b)
	b.global_position = at
	return b

func _player_shot(at: Vector2, ang: float, tier: int) -> Node2D:
	var b := Bullet.new()
	b.angle = ang
	b.style_tier = tier
	b.pierce = tier >= 3
	b.global_position = at
	_stage.add_child(b)
	return b

# ── 부하 ─────────────────────────────────────────────────────

func _draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func _peak(frames: int) -> int:
	var best: int = 0
	for i in frames:
		await RenderingServer.frame_post_draw
		best = maxi(best, _draws())
	return best

# 폭발 10개와 탄 60발(요원 40, 적 20)을 한 화면에 띄운다. 예전 그림(원판 다각형과 색칠한 사각형 둘)도 같은 수로 재서 견준다.
func _stress(rid: String, at: Vector2) -> void:
	_cam.global_position = at + Vector2(0.0, -120.0)
	_cam.reset_physics_interpolation()
	for i in 30:
		await get_tree().process_frame
	var idle: int = await _peak(10)
	_volley(at, false)
	for i in 3:
		await RenderingServer.frame_post_draw
	var fresh: int = _draws()
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("%s/stress__%s.png" % [_out, rid])
	_saved += 1
	fresh = maxi(fresh, await _peak(6))
	await _tidy(at)
	_volley(at, true)
	for i in 3:
		await RenderingServer.frame_post_draw
	var old: int = maxi(_draws(), await _peak(4))
	print("[FX] stress ", rid, " 평소=", idle, " 새 그림=", fresh, " (+", fresh - idle, ") 예전 그림=", old, " (+", old - idle, ")")
	await _tidy(at)

func _volley(at: Vector2, old_style: bool) -> void:
	for i in 10:
		var p: Vector2 = at + Vector2(-450.0 + 100.0 * i, -20.0 - 60.0 * (i % 4))
		if old_style:
			var poly := Polygon2D.new()
			var pts := PackedVector2Array()
			for k in 24:
				pts.append(Vector2.RIGHT.rotated(TAU * float(k) / 24.0) * 90.0)
			poly.polygon = pts
			poly.color = Color(1.0, 0.6, 0.2, 0.7)
			_stage.add_child(poly)
			poly.global_position = p
			_temp.append(poly)
		else:
			Fx.explosion(_stage, p, 90.0)
	for i in 60:
		var q: Vector2 = at + Vector2(-540.0 + 90.0 * (i % 12), -40.0 - 46.0 * (i / 12))
		if old_style:
			var n := Node2D.new()
			n.z_index = 2
			for w in [14.0, 6.0]:
				var c := ColorRect.new()
				c.size = Vector2(float(w), 6.0)
				c.color = Color(1.0, 0.9, 0.4)
				n.add_child(c)
			_stage.add_child(n)
			n.global_position = q
			_temp.append(n)
		elif i % 3 == 2:
			_enemy_shot(q, Vector2(-60.0, 0.0))
		else:
			var b: Node2D = _player_shot(q, 0.0, i % 4)
			b.set("speed_mult", 0.1)
