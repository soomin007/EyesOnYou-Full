extends Node

# 최종 보스의 자세를 하나씩 세워 두고 찍는다(tools/final_pose.py 가 부른다). 싸움의 지휘는 멈춰 두고, 일감에 적힌 대로
# 두 손과 머리의 함수를 부른다. 그래서 싸움에서 드물게 나오는 자세도 바로 볼 수 있다.
#
# 환경 변수
#   POSE_JOB   일감이 적힌 json 파일. {"chapter": 0, "hud": true, "touch": false, "takes": [...]}
#   POSE_OUT   그림을 둘 폴더
# takes 의 한 줄
#   {"tag": "slam", "put": [640, 596], "do": [["L", "slam", [1.0]], ["R", "=back", 0]], "shots": [10, 20, 30]}
#   put 은 요원을 세울 자리, do 는 부를 것이다(L 왼손, R 오른손, H 머리, V 머리의 그림, B 맨몸, C 끝 장면, S 무대, K 단단한 요원). "=" 으로 시작하면 값을 넣는다.
#   shots 는 그 뒤로 몇 번째 물리 걸음에서 찍을지다. 다음 줄은 앞줄의 상태를 이어받는다. "home" 이 참이면 두 손을 쉬는 자리로 돌려놓고 시작한다

var _stage: Stage = null
var _out: String = OS.get_environment("POSE_OUT")

func _ready() -> void:
	GameState.persist_blocked = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	_go.call_deferred()

func _s() -> FinalStage:
	return _stage.decoy as FinalStage

func _go() -> void:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("POSE_JOB")))
	if bool(job.get("touch", false)):
		OrientationGuard.set("_touch_cached", 1)
	seed(7)
	GameState.bot_headless = true
	FinalRun.start(int(job.get("chapter", 0)))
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
		_stage.hud.visible = false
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
	return _s()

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
	var shots: Array = d.get("shots", [30])
	var n: int = 0
	for s: Variant in shots:
		while n < int(s):
			await get_tree().physics_frame
			n += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [_out, str(d["tag"]), n])
