extends Node

# 전 맵 결정적 촬영 하니스(2026-12-22 신설).
#  - 리팩토링 검증: 같은 커밋을 두 번 찍으면 픽셀까지 같다. 코드를 옮긴 뒤 다시 찍어 map_shots.py diff로 비교한다.
#  - 그래픽 작업 검증: 바꾸기 전과 후를 같은 자리에서 찍어 나란히 본다.
# 결정성의 근거: --fixed-fps 60(델타 고정) + 부팅 직전 seed() + 고정 프레임 뒤 트리 정지 + 자체 카메라.
#
# 실행: python tools/map_shots.py run <출력 폴더>
#   헤드리스는 그림이 안 나와 창이 필요하다. 직접 띄우면 사용자 화면 위에 창이 뜨므로 반드시 위 명령으로 실행한다.
# 환경 변수:
#   SHOT_OUT=<절대 경로>          저장 폴더(기본 user://map_shots)
#   SHOT_ONLY=route_a,route_b:1   라우트 id 필터(":방번호"로 방 하나만)
#   SHOT_SHARD=0/4                나눠 찍기(인스턴스마다 APPDATA를 달리 줄 것 · user:// 공유 금지)
#   SHOT_FRAMES=40                정지 전 진행 프레임 수
#   SHOT_HUD=0                    HUD와 자막 레이어를 숨기고 배경만 찍는다(기본 1)
#   SHOT_ACTORS=0                 적과 요원을 숨기고 배경만 찍는다(기본 1)
#   SHOT_WORDS=0                  벽에 적힌 글씨와 떨어진 물건을 숨긴다(기본 1)
#   SHOT_ONLY=route_a:1@1800+2400:300   정해진 세 곳 대신 이 x(또는 x:y, x:y:배율)를 화면 가운데에 두고 찍는다
#   SHOT_ONLY=route_a:1!1800+2400:308   요원을 그 x(또는 x:발이 놓일 y)에 세우고 게임의 카메라가 보는 대로 찍는다. 발이 바닥과 발판과 벽에 어떻게 놓이는지 볼 때 쓴다
#                                       y 뒤에 ^ 를 붙이면 떨어뜨리지 않고 그 높이에 띄워 둔다. 발판을 뚫고 올라가는 순간을 볼 때 쓴다
#                                       자리 뒤에 ~20 을 붙이면 걸어 다니는 적 하나를 요원의 20px 오른쪽에 함께 세운다. 두 몸이 엇갈리는 모습을 볼 때 쓴다
#   SHOT_ACT=4                    그 막의 스테이지 번호로 부팅한다(라이벌 색조 확인용 · 1부터)
#   SHOT_RUN=0~6                통신 두절 구역에서 불이 나간 뒤를 찍는다. 숫자는 왼쪽부터 다시 켜진 등의 수다. 적지 않으면 환한 모습이다
#   SHOT_CUT=1                    방의 배전함을 모두 끊고 VEIL 이 장치를 이어받은 다음에 찍는다
#   SHOT_SEAMS=1                  구운 방에서 가까운 것만 남기고 그 뒤에 자홍색 판을 깐다. 벽과 벽 사이가 벌어지면 자홍색 줄이 비친다(bake.py seams)

const STAGE_SCENE: String = "res://scenes/stage.tscn"
const LESSON: String = "route_training"                       # 훈련장. 라우트가 아니라 튜토리얼 화면이 스스로 짓는 방이므로, 이름을 적었을 때만 찍는다
const LESSON_SCENE: String = "res://scenes/tutorial.tscn"
const OLD: String = "route_subway_old"                         # 예전의 지하철. 갈림길에 나오지 않으므로 이것도 이름을 적었을 때만 찍는다
const SEED: int = 20261222

var _out: String = "user://map_shots"
var _frames: int = 40
var _hud: bool = true
var _actors: bool = true
var _act: int = 0
var _saved: int = 0
var _watch: Node = null           # FLASH_WATCH=1 이면 방이 열린 뒤 한두 장만 다르게 나오는 장면을 찾는다(tools/FlashWatch.gd)

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var o: String = OS.get_environment("SHOT_OUT")
	if o != "":
		_out = o
	if OS.get_environment("SHOT_FRAMES") != "":
		_frames = int(OS.get_environment("SHOT_FRAMES"))
	if OS.get_environment("SHOT_TOUCH") == "1":
		OrientationGuard.set("_touch_cached", 1)   # 폰에서 보이는 대로: 터치 단추가 뜨고, 멈춘 방은 바닥이 올라온다
	_hud = OS.get_environment("SHOT_HUD") != "0"
	_actors = OS.get_environment("SHOT_ACTORS") != "0"
	if OS.get_environment("SHOT_ACT") != "":
		_act = int(OS.get_environment("SHOT_ACT"))
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()

func _run() -> void:
	var jobs: Array = _collect_jobs()
	var shard: PackedStringArray = OS.get_environment("SHOT_SHARD").split("/")
	var si: int = 0
	var sn: int = 1
	if shard.size() == 2:
		si = int(shard[0])
		sn = maxi(1, int(shard[1]))
	if OS.get_environment("FLASH_WATCH") == "1":
		_watch = (load("res://tools/FlashWatch.gd") as GDScript).call("attach", self, _out)
	for i in jobs.size():
		if i % sn != si:
			continue
		var j: Dictionary = jobs[i]
		await _shoot(j)
	print("[SHOTS] DONE saved=", _saved)
	get_tree().quit()

func _collect_jobs() -> Array:
	# "라우트[:방][@x[:y[:배율]]+x[:y[:배율]]]" 를 쉼표로 나열한다. @ 뒤는 그 방에서 찍을 자리다.
	var only: Dictionary = {}
	if OS.get_environment("SHOT_ONLY") != "":
		for item in OS.get_environment("SHOT_ONLY").split(","):
			var mark: String = "!" if item.contains("!") else "@"
			var cut: PackedStringArray = item.split(mark)
			only[cut[0]] = (mark if mark == "!" else "") + cut[1] if cut.size() > 1 else ""
	var jobs: Array = []
	for r in RouteData.every_place():
		var route: Dictionary = r
		var rid: String = str(route.get("id", ""))
		for seg in MapData.segment_count(rid):
			var room: String = "%s:%d" % [rid, seg]
			if only.size() > 0 and not only.has(rid) and not only.has(room):
				continue
			jobs.append({"route": route, "rid": rid, "seg": seg, "at": str(only.get(room, only.get(rid, "")))})
	if only.has(LESSON + ":0"):
		jobs.append({"route": {}, "rid": LESSON, "seg": 0, "at": str(only[LESSON + ":0"])})
	for dark in [NightRules.ROUTE, NightRules.ALLEY]:      # 어두운 방 시험판. 본편의 목록에 없으므로 이름을 적었을 때만 찍는다
		if only.has(dark + ":0"):
			jobs.append({"route": {}, "rid": dark, "seg": 0, "at": str(only[dark + ":0"])})
	for seg in MapData.segment_count(OLD):
		if only.has("%s:%d" % [OLD, seg]):
			jobs.append({"route": {"id": OLD, "tags": [], "risk": 1, "available_stages": [1]}, "rid": OLD, "seg": seg, "at": str(only["%s:%d" % [OLD, seg]])})
	return jobs

func _stage_index_for(route: Dictionary) -> int:
	if _act > 0:
		return GameState.act_start_stage(_act - 1)
	for s in 15:
		if RouteData._stage_in_range(route, s):
			return s
	return 1

func _shoot(j: Dictionary) -> void:
	var route: Dictionary = j["route"]
	var rid: String = str(j["rid"])
	var seg: int = int(j["seg"])
	GameState.start_main_game()
	HeldPlan.from_env(_stage_index_for(route))
	if OS.get_environment("SHOT_LEVEL") != "":       # 난이도마다 다른 하트와 요원의 옷을 찍는다
		GameState.level = int(OS.get_environment("SHOT_LEVEL"))
	GameState.gear = OS.get_environment("SHOT_GEAR")      # 스킨(sky, gold). 비우면 난이도를 따른다
	GameState.player_level = 99   # 레벨업 오버레이 pause 차단(하니스 표준 가드)
	GameState.seen_enemies = BestiaryData.all_ids()
	if rid == NightRules.ROUTE or rid == NightRules.ALLEY:
		Trial.to = rid
		Trial.arm()
	elif rid != LESSON:
		GameState.current_stage = _stage_index_for(route)
		GameState.rival_locks_broken = 2 if rid.begins_with("route_escape") else 0      # 탈출하는 길은 마지막 싸움에서 잠긴 하트를 모두 되찾은 다음이다
		GameState.record_route_choice(route, "")
	GameState.current_segment = seg
	if OS.get_environment("SHOT_SEAMS") == "1":
		_keep_near(RoomPages.id_of(rid, seg))
	seed(SEED)
	var stage: Node = (load(LESSON_SCENE if rid == LESSON else STAGE_SCENE) as PackedScene).instantiate()
	add_child(stage)
	if _watch != null:
		_watch.call("cut", "%s_s%d" % [rid, seg])
		_watch.call("hold", stage)
	var stand: String = OS.get_environment("SHOT_STAND")      # 요원을 세워 둘 x
	for i in _frames:
		await get_tree().physics_frame
		var p0: Node = get_tree().get_first_node_in_group("player")
		if p0 != null:
			p0.set("clear_protect", true)
			if i == 2 and stand != "":
				(p0 as Node2D).global_position = Vector2(float(stand), float(stage.get("GROUND_Y")) - 2.0)
				(p0 as Node2D).reset_physics_interpolation()
	if _watch != null:
		_watch.set("on", false)
	if OS.get_environment("SHOT_CUT") == "torn":             # 배전함을 모두 쏘아서 부순다. 케이블이 빠져 늘어진 다음에 찍는다
		for i in 3:
			get_tree().call_group("cut_box", "take_damage", 1, 1)
			for k in 50:
				await get_tree().physics_frame
		for i in int(maxf(6.0, float(OS.get_environment("SHOT_WAIT") if OS.get_environment("SHOT_WAIT") != "" else "150"))):
			await get_tree().physics_frame
	if OS.get_environment("SHOT_CUT") == "1":
		for i in 3:
			get_tree().call_group("cut_box", "touch")
			for k in 4:
				await get_tree().physics_frame
		for i in 220:
			await get_tree().physics_frame
	if str(j["at"]).begins_with("!"):
		await _shoot_stands(stage, "%s_s%d" % [rid, seg], str(j["at"]).substr(1))
		return
	var trial: StageOutage = stage.get("outage") as StageOutage      # 훈련장에는 없다
	var run: String = OS.get_environment("SHOT_RUN")                 # 통신 두절 구역에서 불이 나간 모습을 찍는다. 숫자는 켜진 등의 수다
	if trial != null and GameState.current_route_id == StageOutage.ROOM and run != "":
		await _black_out(trial, int(run))
	else:
		run = ""
	if OS.get_environment("SHOT_NIGHT") == "1" and stage.get("dark") != null:      # 불이 꺼지고 VEIL 이 다 훑은 뒤의 모습
		(stage.get("dark") as StageDark).cut()
		for i in 260:
			await get_tree().physics_frame
	get_tree().paused = true
	if NightRules.on and OS.get_environment("SHOT_NIGHT") != "1":      # 어두운 방은 불을 켜고 구운 그림만 본다. --night 를 주면 게임에서 보이는 대로 찍는다
		LightsOut.show(0.0)
		var night: StageNight = NightRules.stage
		(stage.get("camera") as Camera2D).limit_bottom = roundi(float(stage.get("GROUND_Y")) + 200.0)      # 폰에서는 바닥이 더 올라온다. 그보다 조금 아래까지 구웠으므로 거기까지 찍는다
		for n in [night.marks, night.torch, night.aim, night._lines] + night.lamps + night._torches.values():
			if is_instance_valid(n):
				(n as CanvasItem).visible = false
	if OS.get_environment("UI_CLEAN") == "1":   # 소개용 사진과 지도의 그림. 디버그 표시를 감춘다
		(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	if not _hud:
		if stage.get("subtitles") != null:      # 훈련장에는 없다
			stage.get("subtitles").call("_ensure_talk")      # 말풍선은 처음 말할 때 생긴다. 미리 지어 두어야 함께 감춰진다
		for c in stage.get_children():
			if c is CanvasLayer:
				(c as CanvasLayer).visible = c.name == "OutageDark"      # 통신 두절 구역의 어둠은 남긴다
	if not _actors:
		for g in ["enemy", "player"]:
			for n in get_tree().get_nodes_in_group(g):
				if n is CanvasItem:
					(n as CanvasItem).visible = false
	if OS.get_environment("SHOT_WORDS") == "0":
		_hush(stage)
	var src: Camera2D = stage.get("camera") as Camera2D
	# 단을 따라가는 화면은 출발점의 단에 맞춰져 있다. 아래 단도 제 높이에서 찍게 방의 가장 낮은 자리로 되돌린다.
	if src != null and rid != LESSON and (stage.get("_map_data") as Dictionary).get("camera_steps", false):
		src.limit_bottom = roundi(float(stage.get("GROUND_Y")) + 200.0)
	var spots: Array[Vector3] = _with_zoom(_camera_spots(stage, str(j["at"])), src)
	var cam := Camera2D.new()
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	if src != null:
		cam.zoom = src.zoom
		cam.limit_left = src.limit_left
		cam.limit_right = src.limit_right
		cam.limit_top = src.limit_top
		cam.limit_bottom = src.limit_bottom
	add_child(cam)
	for k in spots.size():
		var at: Vector3 = spots[k]      # x, y, 배율
		print("[SPOT] %s_s%d_%d %.0f %.0f %.3f" % [rid, seg, k, at.x, at.y, at.z])
		cam.zoom = Vector2(at.z, at.z)
		cam.global_position = Vector2(at.x, at.y)
		cam.make_current()
		cam.reset_smoothing()
		cam.reset_physics_interpolation()
		for i in 3:
			await get_tree().process_frame
		if run != "":
			(stage.get("player") as Node2D).global_position = Vector2(at.x, float(stage.get("GROUND_Y")))
			(stage.get("player") as Node2D).reset_physics_interpolation()
			await get_tree().process_frame
			trial._aim()
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		var path: String = "%s/%s_s%d_%d.png" % [_out, rid, seg, k]
		if img != null and img.save_png(path) == OK:
			_saved += 1
		else:
			print("[SHOTS] FAIL ", path)
	cam.queue_free()
	await _clean(stage)

# 벽의 글씨, 글이 적힌 표지, 주울 수 있는 물건을 숨긴다.
func _hush(n: Node) -> void:
	if n is CanvasItem and (n is TextPlate or n is Label or n is CutMark or n.is_in_group("hp_orb") or n.is_in_group("exp_orb")):
		(n as CanvasItem).visible = false
	for c in n.get_children():
		_hush(c)

# 요원을 자리마다 옮겨 세우고, 게임의 카메라가 따라와 멎은 다음 찍는다. 적은 쏘지 못하게 한다.
func _shoot_stands(stage: Node, head: String, want: String) -> void:
	var body: Node2D = stage.get("player") as Node2D
	var cam: Camera2D = stage.get("camera") as Camera2D
	for c in stage.get_children():
		if c is CanvasLayer and not _hud:
			(c as CanvasLayer).visible = false
	for e in get_tree().get_nodes_in_group("enemy"):
		e.set("harmless", OS.get_environment("SHOT_CUT") != "1")      # 이어받은 장치가 하는 일을 볼 때는 적도 하던 대로 둔다
		if not _actors:
			(e as CanvasItem).visible = false
	var spots: PackedStringArray = want.split("+")
	for k in spots.size():
		var pair: PackedStringArray = spots[k].split("~")
		var xy: PackedStringArray = pair[0].split(":")
		var hang: bool = pair[0].ends_with("^")
		var foot: float = float(xy[1].trim_suffix("^")) if xy.size() > 1 else MapData.floor_top(stage.get("_map_data"), float(xy[0]))
		body.global_position = Vector2(float(xy[0]), foot - (0.0 if hang else 30.0))
		body.set_physics_process(not hang)
		body.set("velocity", Vector2.ZERO)
		body.reset_physics_interpolation()
		cam.reset_smoothing()
		for i in 34:
			body.set("clear_protect", true)
			await get_tree().physics_frame
		if pair.size() > 1:
			for e in get_tree().get_nodes_in_group("enemy"):
				var acts: Object = e.get("behavior") as Object
				if acts == null or bool(acts.get("flies")):
					continue
				(e as Node2D).global_position = body.global_position + Vector2(float(pair[1]), 0.0)
				(e as Node2D).set_physics_process(false)
				(e as Node2D).reset_physics_interpolation()
				break
			for i in 6:
				await get_tree().physics_frame
		get_tree().paused = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var path: String = "%s/%s_%d.png" % [_out, head, k]
		if get_viewport().get_texture().get_image().save_png(path) == OK:
			_saved += 1
		else:
			print("[SHOTS] FAIL ", path)
		get_tree().paused = false
	await _clean(stage)

# 다음 맵이 이 맵의 정지, 시간 배율, 입력 잠금에 끌려가지 않게 청소한다.
func _clean(stage: Node) -> void:
	stage.queue_free()
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.restrict_combat_input = false
	await get_tree().process_frame
	await get_tree().process_frame

# 불을 끄고 왼쪽 등부터 lamps 개를 다시 켠다.
func _black_out(run: StageOutage, lamps: int) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		e.set("harmless", true)
	run.cut()
	run.relight(range(lamps), false)
	for i in 150:
		await get_tree().physics_frame

# 구운 방의 자리표에서 먼 홀과 더하는 빛을 빼고, 그 뒤에 자홍색 판을 깐다.
func _keep_near(id: String) -> void:
	var room: RoomPages.Room = RoomPages.now(id)
	if room == null:
		return
	var quads: PackedFloat64Array = BakedRoom.quads(room.plan)
	var draw: Array = []
	for v in room.plan["draw"]:
		var e: Dictionary = v
		var parts: Array = []
		for w in e["parts"]:
			var p: Dictionary = w
			var near: float = 1.0
			for i in int(p["n"]):
				var q: int = (int(p["at"]) + i) * 8
				near = minf(near, minf(quads[q + 6], quads[q + 7]))
			if near < 0.2 and (int(p["f"]) & 16) == 0:                 # 시차 0.2 는 z -325 쯤이다
				parts.append(p)
		if not parts.is_empty():
			e["parts"] = parts
			draw.append(e)
	room.plan["draw"] = draw
	var sheet := ColorRect.new()
	sheet.color = Color(1.0, 0.0, 1.0)
	sheet.position = Vector2(-20000.0, -20000.0)
	sheet.size = Vector2(40000.0, 40000.0)
	sheet.z_index = -31
	add_child(sheet)

# 맵 모양에 따라 카메라 자리를 고른다. 가로 맵은 세 곳, 세로 맵은 위·가운데·아래, 고정 아레나는 한 곳.
func _camera_spots(stage: Node, want: String) -> Array:
	var ws: Vector2 = Vector2(2000.0, 720.0)
	var raw: Variant = stage.get("_world_size")
	if raw is Vector2:
		ws = raw
	var mode: String = str(stage.get("_camera_mode"))
	var src: Camera2D = stage.get("camera") as Camera2D
	if src == null:
		return [Vector2(640.0, 360.0)]   # ??? 방처럼 카메라가 없는 맵은 기본 화면
	var half: Vector2 = Vector2(640.0, 360.0) / src.zoom
	var lo := Vector2(float(src.limit_left) + half.x, float(src.limit_top) + half.y)
	var hi := Vector2(float(src.limit_right) - half.x, float(src.limit_bottom) - half.y)
	hi.x = maxf(lo.x, hi.x)
	hi.y = maxf(lo.y, hi.y)
	if want != "":
		var at: Array = []
		for item in want.split("+"):
			var xy: PackedStringArray = item.split(":")
			if xy.size() > 2:      # 싸움 중에 카메라가 물러나는 방을 그 배율로 찍는다. 방의 끝을 넘지 않게 하는 일은 카메라의 limit 이 맡는다
				at.append(Vector3(float(xy[0]), float(xy[1]), float(xy[2])))
				continue
			var x: float = clampf(float(xy[0]), lo.x, hi.x)
			at.append(Vector2(x, clampf(float(xy[1]) if xy.size() > 1 else _floor_view(stage, x, hi.y), lo.y, hi.y)))
		return at
	match mode:
		"FIXED":
			return [ws * 0.5]
		"VERTICAL":
			var cx: float = (lo.x + hi.x) * 0.5
			return [Vector2(cx, lo.y), Vector2(cx, (lo.y + hi.y) * 0.5), Vector2(cx, hi.y)]
		"ARENA_FOLLOW":
			return [Vector2(lo.x, hi.y), Vector2((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5), Vector2(hi.x, lo.y)]
	var mid: float = lerpf(lo.x, hi.x, 0.5)
	return [Vector2(lo.x, _floor_view(stage, 140.0, hi.y)), Vector2(mid, _floor_view(stage, mid, hi.y)), Vector2(hi.x, _floor_view(stage, ws.x - 120.0, hi.y))]

# 배율을 따로 적지 않은 자리에는 게임 카메라의 배율을 붙인다.
func _with_zoom(spots: Array, src: Camera2D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for e in spots:
		if e is Vector3:
			out.append(e)
		else:
			var at: Vector2 = e
			out.append(Vector3(at.x, at.y, src.zoom.x if src != null else 1.0))
	return out

# 가로 맵에서 요원이 그 x 의 바닥에 서 있을 때 화면 가운데의 높이. 단이 있는 방은 자리마다 다르다(Stage._build_camera 와 _follow_floor).
func _floor_view(stage: Node, x: float, lowest: float) -> float:
	if not (stage.get("_map_data") is Dictionary):
		return lowest      # 훈련장에는 배치 자료가 없다. 바닥이 한 높이다
	var room: Dictionary = stage.get("_map_data")
	var top: float = MapData.floor_top(room, x)
	return minf(lowest, top - 160.0 if room.get("camera_steps", false) else top)
