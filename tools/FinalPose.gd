extends Node

# 최종 보스의 자세를 하나씩 세워 두고 찍는다(tools/final_pose.py 가 부른다). 싸움의 지휘는 멈춰 두고, 일감에 적힌 대로
# 두 손과 머리의 함수를 부른다. 그래서 싸움에서 드물게 나오는 자세도 바로 볼 수 있다.
#
# 환경 변수
#   POSE_JOB   일감이 적힌 json 파일. {"chapter": 0, "hud": true, "touch": false, "takes": [...]}
#   POSE_OUT   그림을 둘 폴더
# takes 의 한 줄
#   {"tag": "slam", "put": [640, 596], "do": [["L", "slam", [1.0]], ["R", "=back", 0]], "shots": [10, 20, 30]}
#   put 은 요원을 세울 자리, do 는 부를 것이다(L 왼손, R 오른손, H 머리, V 머리의 그림, B 맨몸, C 끝 장면, S 무대, K 단단한 요원, "@steam" 처럼 적으면 장치). "=" 으로 시작하면 값을 넣는다.
#   shots 는 그 뒤로 몇 번째 물리 걸음에서 찍을지다. 다음 줄은 앞줄의 상태를 이어받는다. "home" 이 참이면 두 손을 쉬는 자리로 돌려놓고 시작한다
#   "alone": true 를 더하면 두 팔과 머리의 그림만 남기고 모두 감춘다. 뒤가 비어 있는 그림이라 윤곽을 따낼 수 있다(tools/bake/title.py 의 shade)
#   "meter": true 를 더하면 그 자리에서 그리는 값을 재어 적는다. 보스를 켠 줄과 끈 줄(["H", "hide", []] 처럼)을 견주면 보스의 몫이 나온다

var _stage: Stage = null
var _out: String = OS.get_environment("POSE_OUT")

func _ready() -> void:
	GameState.persist_blocked = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	_go.call_deferred()

func _s() -> FinalStage:
	return _stage.hall as FinalStage

func _go() -> void:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("POSE_JOB")))
	if bool(job.get("touch", false)):
		OrientationGuard.set("_touch_cached", 1)
	seed(7)
	GameState.bot_headless = true
	FinalRun.arm(int(job.get("chapter", 0)), FinalTrial.BUILD, int(job.get("held", 0)))
	FinalRun.tries = 1
	_stage = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
	add_child(_stage)
	for i in 900:
		await get_tree().physics_frame
		if FinalRun.chapter >= 2 or not _s().boss.calm:
			break
	_s().boss.calm = true
	GameState.player_hp = 99
	if not bool(job.get("hud", true)):
		_stage.hud.canvas.visible = false
	await _run(40)
	for take: Dictionary in job["takes"]:
		await _take(take)
	print("[POSE] DONE")
	get_tree().quit(0)

func _run(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _who(s: String) -> Object:
	match s:
		"L":
			return _s().boss.hands[0]
		"R":
			return _s().boss.hands[1]
		"H":
			return _s().boss.head
		"V":
			return _s().boss.head.hood
		"B":
			return _s().bare
		"C":
			return _s().close
		"K":
			return _s().agent()
	return _s().work_of(s.substr(1)) if s.begins_with("@") else _s()

static func _read(v: Variant) -> Variant:
	if v is Array:
		var a: Array = v
		if a.size() == 3 and str(a[0]) == "v2":
			return Vector2(float(a[1]), float(a[2]))
		if a.size() == 4 and str(a[0]) == "v3":
			return Vector3(float(a[1]), float(a[2]), float(a[3]))
	if v is float and is_equal_approx(v, roundf(v)):
		return int(v)
	return v

func _take(d: Dictionary) -> void:
	if bool(d.get("home", false)):
		for h in _s().boss.hands:
			h.away()
			h.back_to_work()
			h.back = FinalHand.DEEP
			h.global_position = h.home()
			h.reset_physics_interpolation()
		await _run(int(d.get("rest", 60)))
	if d.has("put"):
		var at: Array = d["put"]
		var p: Player = _s().agent()
		p.global_position = Vector2(float(at[0]), float(at[1]))
		p.velocity = Vector2.ZERO
		p.reset_physics_interpolation()
	for e: Array in d.get("do", []):
		var who: Object = _who(str(e[0]))
		var what: String = str(e[1])
		if what.begins_with("="):
			who.set(what.substr(1), _read(e[2]))
		else:
			var args: Array = []
			for v: Variant in (e[2] if e.size() > 2 else []):
				args.append(_s().work_of(str(v).substr(1)) if v is String and str(v).begins_with("@") else _read(v))
			who.callv(what, args)
	if bool(d.get("alone", false)):
		_alone()
	var shots: Array = d.get("shots", [30])
	var n: int = 0
	for s: Variant in shots:
		while n < int(s):
			await get_tree().physics_frame
			n += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [_out, str(d["tag"]), n])
	if bool(d.get("meter", false)):
		await _meter(str(d["tag"]))

func _alone() -> void:
	var b: FinalBoss = _s().boss      # 그림은 집게와 머리가 보일 때만 보인다
	var keep: Array[Node] = [b.hands[0], b.hands[1], b.head, b.hands[0].arm, b.hands[1].arm, b.head.hood]
	for n: Node in get_tree().root.find_children("*", "", true, false):
		if keep.any(func(k: Node) -> bool: return k == n or k.is_ancestor_of(n) or n.is_ancestor_of(k)):
			continue
		if n is CanvasItem or n is CanvasLayer:
			n.set("visible", false)
	get_viewport().transparent_bg = true
	RenderingServer.set_default_clear_color(Color(0.0, 0.0, 0.0, 0.0))

# 한 장면을 그리는 값. 그리기 호출과 삼각형의 수, 화면 하나를 그리는 데 든 시간의 가운데값, 보스의 그림들이 한 번 움직이는 데 든 시간이다
func _meter(tag: String) -> void:
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var cpu: Array[float] = []
	var gpu: Array[float] = []
	var draw: int = 0
	var prim: int = 0
	for i in 60:
		await RenderingServer.frame_post_draw
		if i < 10:
			continue
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		draw = maxi(draw, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		prim = maxi(prim, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	cpu.sort()
	gpu.sort()
	var moves: String = ""
	for n: Node in get_tree().root.find_children("*", "Node2D", true, false):
		if n is BigHood or n is BareHood or n is CraneArm or n is RingArt:
			var t0: int = Time.get_ticks_usec()
			for i in 200:
				n._process(1.0 / 60.0)
			moves += " %s %.3f" % [n.name, float(Time.get_ticks_usec() - t0) / 200000.0]
	print("[METER] %s 호출 %d 삼각형 %d cpu %.2f gpu %.2f 움직임(ms)%s" % [tag, draw, prim, cpu[cpu.size() / 2], gpu[gpu.size() / 2], moves])
