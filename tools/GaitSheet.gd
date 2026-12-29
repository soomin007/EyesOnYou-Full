extends Node

# 걸음 표. 인물의 걸음 한 바퀴를 여덟 칸으로 늘어놓고, 출발과 멈춤과 도약처럼 이어지는 동작은 시간 순서로 늘어놓는다.
#   python tools/hidden_desktop.py --timeout 60 --env GAIT_OUT=<폴더> --env GAIT_JOB=agent,patrol -- \
#       --path . --audio-driver Dummy --windowed --resolution 640x360 --fixed-fps 60 --disable-vsync res://tools/gait_sheet.tscn
# 이름마다 <폴더>/<이름>.png(네 배)와 <이름>_1x.png(실제 크기)를 남긴다. GAIT_JOB 을 비우면 전부 찍는다.
# GAIT_LEGS=0 이면 허리 아래를 가린다. 윗몸만 보고 걸음의 어느 순간인지 알 수 있어야 한다.
# 걸음마다 딛은 발이 땅에서 밀린 거리의 최댓값(게임 픽셀)도 함께 찍는다. 1 을 넘으면 발이 미끄러져 보인다.

const Sheet = preload("res://tools/ActorSheet.gd")
const DT: float = 1.0 / 60.0
const CELL := Vector2(72.0, 70.0)          # 한 칸(게임 픽셀)
const FLOOR: float = 62.0
const COLS: int = 8

# 이름 -> [만드는 함수, 종류, 처음에 넣는 값, 하는 일]. 하는 일이 비어 있으면 걸음 한 바퀴다.
# 하는 일은 [프레임, 값] 의 목록이고, 끝의 목록이 찍을 프레임이다.
const RUN: float = 240.0
const JOBS: Dictionary = {
	"agent": ["build_player", 0, {"velocity": Vector2(RUN, 0.0)}],
	"agent_aim": ["build_player", 0, {"velocity": Vector2(RUN, 0.0), "fire": true}],
	"agent_slow": ["build_player", 0, {"velocity": Vector2(168.0, 0.0), "fire": true}],
	"agent_go": ["build_player", 0, {}, [[0, {"velocity": Vector2(RUN, 0.0)}]], [0, 2, 4, 6, 9, 12, 16, 22]],
	"agent_walk": ["build_player", 0, {"velocity": Vector2(72.0, 0.0)}],
	"agent_tap": ["build_player", 0, {}, [[0, {"velocity": Vector2(RUN, 0.0)}], [5, {"velocity": Vector2.ZERO}], [18, {"velocity": Vector2(RUN, 0.0)}], [23, {"velocity": Vector2.ZERO}]], [2, 5, 8, 16, 20, 23, 26, 34]],
	"agent_stop": ["build_player", 0, {"velocity": Vector2(RUN, 0.0)}, [[0, {"velocity": Vector2.ZERO}]], [0, 2, 4, 6, 9, 13, 18, 30]],
	"agent_turn": ["build_player", 0, {"velocity": Vector2(RUN, 0.0)}, [[0, {"velocity": Vector2(-RUN, 0.0), "side": -1.0}]], [0, 1, 2, 4, 6, 8, 11, 15]],
	"agent_jump": ["build_player", 0, {"velocity": Vector2(RUN, 0.0)}, [[0, {"velocity": Vector2(RUN, -540.0), "ground": false, "jumps_used": 1}], [47, {"ground": true, "velocity": Vector2(RUN, 0.0), "jumps_used": 0}]], [1, 5, 11, 18, 25, 33, 42, 47]],
	"agent_double": ["build_player", 0, {"velocity": Vector2(RUN, 0.0)}, [[0, {"velocity": Vector2(RUN, -540.0), "ground": false, "jumps_used": 1}], [20, {"velocity": Vector2(RUN, -497.0), "jumps_used": 2}]], [18, 21, 24, 27, 30, 34, 40, 50]],
	"agent_leap": ["build_player", 0, {}, [[0, {"velocity": Vector2(0.0, -540.0), "ground": false, "jumps_used": 1}], [47, {"ground": true, "velocity": Vector2.ZERO, "jumps_used": 0}]], [1, 4, 12, 23, 34, 46, 49, 60]],
	"agent_land": ["build_player", 0, {"velocity": Vector2(0.0, 640.0), "ground": false}, [[0, {"ground": true, "velocity": Vector2.ZERO}]], [0, 2, 4, 6, 9, 13, 18, 26]],
	"agent_dash": ["build_player", 0, {"velocity": Vector2(RUN, 0.0)}, [[0, {"velocity": Vector2(720.0, 0.0), "dash_timer": 0.18}], [11, {"velocity": Vector2(RUN, 0.0)}]], [0, 1, 2, 4, 7, 10, 13, 17]],
	"track_run": ["build_player", 0, {"velocity": Vector2(RUN, 0.0), "aim_up": true, "aim_tilt": 0.0}],
	"track_up": ["build_player", 0, {"velocity": Vector2(RUN, 0.0), "aim_up": true, "aim_tilt": -0.75}],
	"track_down": ["build_player", 0, {"velocity": Vector2(RUN, 0.0), "aim_up": true, "aim_tilt": 0.55}],
	"track_jump": ["build_player", 0, {"velocity": Vector2(RUN, 0.0), "aim_up": true, "aim_tilt": 0.4}, [[0, {"velocity": Vector2(RUN, -540.0), "ground": false, "jumps_used": 1}], [47, {"ground": true, "velocity": Vector2(RUN, 0.0), "jumps_used": 0}]], [1, 5, 11, 18, 25, 33, 42, 47]],
	"aim_stand": ["build_player", 0, {}, [[2, {"fire": true}]], [1, 2, 3, 5, 9, 16, 26, 28]],
	"aim_walk": ["build_player", 0, {"velocity": Vector2(168.0, 0.0), "fire": true}],
	"aim_start": ["build_player", 0, {"velocity": Vector2(RUN, 0.0)}, [[1, {"velocity": Vector2(168.0, 0.0), "fire": true}]], [1, 2, 3, 4, 6, 10, 18, 26]],     # 쏘기 직전, 쏜 뒤 0, 1, 2, 4, 8, 16, 24
	"aim_end": ["build_player", 0, {"velocity": Vector2(168.0, 0.0), "fire": true}, [[1, {"cease": true}], [27, {"velocity": Vector2(RUN, 0.0)}]], [0, 20, 27, 31, 35, 40, 46, 60]],
	"aim_jump": ["build_player", 0, {"velocity": Vector2(RUN, 0.0)}, [[0, {"velocity": Vector2(RUN, -540.0), "ground": false, "jumps_used": 1}], [8, {"velocity": Vector2(168.0, -353.0), "fire": true}], [47, {"ground": true, "velocity": Vector2(168.0, 0.0), "jumps_used": 0}]], [5, 8, 10, 16, 24, 34, 44, 50]],
	"aim_glide": ["build_player", 0, {"velocity": Vector2(RUN, 90.0), "ground": false, "gliding": true, "fall": 0.0}, [[2, {"fire": true}]], [1, 2, 3, 5, 9, 16, 26, 28]],
	"patrol_fire": ["build_patrol", 0, {"velocity": Vector2(115.0, 0.0), "alert": true}, [[0, {"velocity": Vector2.ZERO, "state": 1}], [42, {"shots": 1}], [57, {"state": 0}], [60, {"velocity": Vector2(115.0, 0.0)}]], [0, 4, 8, 14, 30, 42, 46, 72]],
	"patrol": ["build_patrol", 0, {"velocity": Vector2(70.0, 0.0)}],
	"patrol_go": ["build_patrol", 0, {}, [[0, {"velocity": Vector2(70.0, 0.0)}]], [0, 4, 9, 14, 20, 26, 33, 42]],
	"patrol_stop": ["build_patrol", 0, {"velocity": Vector2(70.0, 0.0)}, [[0, {"velocity": Vector2.ZERO}]], [0, 2, 5, 9, 14, 20, 28, 40]],
	"patrol_turn": ["build_patrol", 0, {}, [[0, {"side": -1.0}], [1, {"velocity": Vector2(-70.0, 0.0)}]], [0, 4, 9, 14, 20, 26, 33, 42]],
	"patrol_alert": ["build_patrol", 0, {"velocity": Vector2(115.0, 0.0), "alert": true}],
	"patrol_back": ["build_patrol", 0, {"velocity": Vector2(-115.0, 0.0), "alert": true}],
	"patrol_rush": ["build_patrol", 0, {"velocity": Vector2(280.0, 0.0), "alert": true, "state": 3}],
	"patrol_hop": ["build_patrol", 0, {"velocity": Vector2(115.0, 0.0), "alert": true}, [[0, {"velocity": Vector2(115.0, -520.0), "ground": false}], [45, {"ground": true, "velocity": Vector2(115.0, 0.0)}]], [1, 7, 15, 24, 34, 44, 48, 54]],
	"shield": ["build_shield", 4, {"velocity": Vector2(55.0, 0.0)}],
	"shield_hop": ["build_shield", 4, {"velocity": Vector2(78.0, 0.0)}, [[0, {"velocity": Vector2(78.0, -520.0), "ground": false}], [45, {"ground": true, "velocity": Vector2(78.0, 0.0)}]], [1, 7, 15, 24, 34, 44, 48, 54]],
	"shield_shove": ["build_shield", 4, {"velocity": Vector2(430.0, 0.0), "state": 2}],
	"sniper": ["build_sniper", 1, {"velocity": Vector2(42.0, 0.0)}],
	"sniper_aim": ["build_sniper", 1, {}, [[1, {"aim": -0.05}], [40, {"shots": 1, "aim": null}]], [0, 3, 6, 12, 39, 40, 44, 60]],
	"sniper_drop": ["build_sniper", 1, {}, [[0, {"velocity": Vector2(0.0, 60.0), "ground": false}], [30, {"ground": true, "velocity": Vector2.ZERO}]], [1, 7, 15, 24, 30, 34, 40, 54]],
	"bomber_hop": ["build_bomber", 3, {"velocity": Vector2(135.0, 0.0), "state": 1}, [[0, {"velocity": Vector2(135.0, -520.0), "ground": false}], [45, {"ground": true, "velocity": Vector2(135.0, 0.0)}]], [1, 7, 15, 24, 34, 44, 48, 54]],
	"grenadier_hop": ["build_grenadier", 7, {"velocity": Vector2(84.0, 0.0), "alert": true}, [[0, {"velocity": Vector2(84.0, -520.0), "ground": false}], [45, {"ground": true, "velocity": Vector2(84.0, 0.0)}]], [1, 7, 15, 24, 34, 44, 48, 54]],
	"caller_hop": ["build_caller", 6, {"velocity": Vector2(-95.0, 0.0)}, [[0, {"velocity": Vector2(-95.0, -520.0), "ground": false}], [45, {"ground": true, "velocity": Vector2(-95.0, 0.0)}]], [1, 7, 15, 24, 34, 44, 48, 54]],
	"bomber": ["build_bomber", 3, {"velocity": Vector2(58.0, 0.0)}],
	"bomber_stalk": ["build_bomber", 3, {"velocity": Vector2(135.0, 0.0), "state": 1}],
	"bomber_rush": ["build_bomber", 3, {"velocity": Vector2(210.0, 0.0), "state": 1, "sprinting": true}],
	"grenadier": ["build_grenadier", 7, {"velocity": Vector2(52.0, 0.0)}],
	"grenadier_alert": ["build_grenadier", 7, {"velocity": Vector2(80.0, 0.0), "alert": true}],
	"caller": ["build_caller", 6, {"velocity": Vector2(60.0, 0.0)}],
	"caller_flee": ["build_caller", 6, {"velocity": Vector2(-95.0, 0.0)}],
}

var _out: String = ""

func _ready() -> void:
	GameState.persist_blocked = true
	_out = OS.get_environment("GAIT_OUT")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()

func _run() -> void:
	var ask: String = OS.get_environment("GAIT_JOB")
	for id in (JOBS.keys() if ask == "" else Array(ask.split(","))):
		if JOBS.has(id):
			await _job(str(id))
	print("[GAIT] DONE")
	get_tree().quit()

func _job(id: String) -> void:
	for zoom in [4.0, 1.0]:
		var vp := SubViewport.new()
		vp.size = Vector2i(CELL * float(zoom) * Vector2(float(COLS), 1.0))
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.disable_3d = true
		add_child(vp)
		var back := ColorRect.new()
		back.color = Color(0.105, 0.125, 0.155)
		back.size = Vector2(vp.size)
		vp.add_child(back)
		var slip: float = 0.0
		for i in COLS:
			var hold := Node2D.new()
			hold.position = Vector2((float(i) + 0.5) * CELL.x, FLOOR) * float(zoom)
			hold.scale = Vector2(float(zoom), float(zoom))
			vp.add_child(hold)
			var line := ColorRect.new()
			line.color = Color(0.30, 0.34, 0.40)
			line.position = Vector2(-CELL.x * 0.5, 0.0)
			line.size = Vector2(CELL.x, 0.5)
			hold.add_child(line)
			slip = maxf(slip, _actor(hold, JOBS[id], i))
			if OS.get_environment("GAIT_LEGS") == "0":
				var veil := ColorRect.new()
				veil.color = back.color
				veil.position = Vector2(-CELL.x * 0.5, -23.0)
				veil.size = Vector2(CELL.x, 40.0)
				veil.z_index = 5
				hold.add_child(veil)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s%s.png" % [_out, id, "" if zoom > 1.0 else "_1x"])
		if zoom > 1.0:
			print("[GAIT] %s 발이 밀린 거리 %.2f" % [id, slip])
		vp.queue_free()
		await get_tree().process_frame

# 인형 하나를 세우고 col 번째 칸의 순간까지 움직인다. 딛은 발이 밀린 거리를 돌려준다.
func _actor(hold: Node2D, job: Array, col: int) -> float:
	var who := Sheet.Puppet.new()
	hold.add_child(who)
	who.enemy_type = int(job[1])
	who.id = str(job[0]).trim_prefix("build_")
	who.behavior = who
	var rig: HumanRig = (load("res://scripts/CharacterArt.gd") as GDScript).call(str(job[0]), who) as HumanRig
	rig.set_process(false)
	var fire: bool = _set_all(who, rig, job[2])
	var slip: float = 0.0
	if job.size() <= 3:
		# 자세가 자리 잡을 때까지 걸리고, 다음 바퀴의 col/8 에서 멈춘다.
		var stride: float = 0.0
		var last: float = rig.phase
		for i in 150:
			_step(who, rig, DT, fire)
			stride += fposmod((rig.phase - last) * signf(who.velocity.x * rig.face()), 1.0)
			last = rig.phase
		var per: float = stride / 150.0                       # 한 프레임에 나아가는 걸음
		var sg: float = signf(who.velocity.x * rig.face())
		slip = _slip(who, rig, fire)
		var goal: float = float(col) / float(COLS)
		for i in 400:
			var left: float = fposmod((goal - rig.phase) * sg, 1.0)
			if left < 0.0005 or left > 0.9995:
				break
			_step(who, rig, DT * minf(1.0, left / per), fire)
	else:
		for i in 90:
			_step(who, rig, DT, fire)
		var acts: Array = job[3]
		var last_f: int = (job[4] as Array)[col]
		var soles := Soles.new()
		var at_x: float = 0.0
		for i in last_f + 1:
			for a in acts:
				if int((a as Array)[0]) == i:
					fire = (_set_all(who, rig, (a as Array)[1]) or fire) and not ((a as Array)[1] as Dictionary).has("cease")
			_step(who, rig, DT, fire)
			at_x += who.velocity.x * DT
			if who.ground:
				soles.feed(rig, at_x)
			else:
				soles.seat = [{}, {}]
				who.velocity.y += float((job[2] as Dictionary).get("fall", 1400.0)) * DT
		slip = soles.worst
	return slip

func _set_all(who: Node2D, rig: HumanRig, to: Dictionary) -> bool:
	var fire: bool = false
	for key in to:
		match str(key):
			"fire": fire = true
			"cease", "fall": pass
			"aim":
				# 저격수의 조준선. 값은 겨누는 각도이고, 비우면 거둔다.
				var ln: Line2D = null
				if to[key] != null:
					ln = Line2D.new()
					ln.visible = false
					ln.width = 4.0
					ln.add_point(who.global_position)
					ln.add_point(who.global_position + Vector2.from_angle(float(to[key])) * 4000.0)
					who.add_child(ln)
				who.set("aim_line", ln)
			"side": rig.scale.x = float(to[key])
			_: who.set(str(key), to[key])
	return fire

func _step(who: Node2D, rig: HumanRig, dt: float, fire: bool) -> void:
	rig.advance(dt)
	who.set("dash_timer", maxf(0.0, float(who.get("dash_timer")) - dt))
	var cd: float = maxf(0.0, float(who.get("attack_cd")) - dt)
	who.set("attack_cd", 0.42 if fire and cd <= 0.0 else cd)

# 두 바퀴를 걸으며 딛은 발이 땅에서 얼마나 밀리는지 잰다.
func _slip(who: Node2D, rig: HumanRig, fire: bool) -> float:
	var soles := Soles.new()
	var at_x: float = 0.0
	for i in 120:
		_step(who, rig, DT, fire)
		at_x += who.velocity.x * DT
		soles.feed(rig, at_x)
	return soles.worst

# 딛은 발의 축이 땅에서 밀린 거리. 발은 뒤꿈치, 발바닥, 발볼의 차례로 구르므로 축마다 따로 잰다. MotionFilm 도 쓴다.
class Soles:
	var worst: float = 0.0
	var now: float = 0.0                 # 이번 프레임에 가장 많이 밀린 거리
	var seat: Array = [{}, {}]
	var side: float = 0.0

	func feed(rig: HumanRig, at_x: float) -> void:
		now = 0.0
		if rig.face() != side:
			# 돌아서면 발도 제자리에서 돌아 뒤꿈치와 발볼이 자리를 바꾼다. 거기서부터 다시 잰다.
			side = rig.face()
			seat = [{}, {}]
		for k in 2:
			var b: int = ActorRig.FOOT_F if k == 0 else ActorRig.FOOT_B
			var ends: Dictionary = {"heel": rig.tip(b, Vector2(-rig.heel, rig.ankle)), "ball": rig.tip(b, Vector2(rig.ball, rig.ankle))}
			for e in ends:
				var at: Vector2 = ends[e]
				var held: Dictionary = seat[k]
				var x: float = at_x + at.x * rig.face()
				if at.y > -0.35:
					if not held.has(e):
						held[e] = x
					now = maxf(now, absf(x - float(held[e])))
				else:
					held.erase(e)
		worst = maxf(worst, now)
