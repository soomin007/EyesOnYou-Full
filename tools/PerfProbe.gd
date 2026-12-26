extends Node

# 맵별 그리기 비용 계측 하니스(2026-12-22 신설).
# 그래픽을 고치면 폰 브라우저에서 느려지기 쉽다. 눈으로는 모르니 전과 후를 숫자로 비교한다.
#  - draw: 한 프레임의 그리기 호출 수(카메라 세 자리 중 최댓값). GL Compatibility는 Polygon2D를 묶지 못해
#          다각형 하나가 호출 하나가 된다. 사각형과 같은 텍스처의 스프라이트는 묶인다.
#  - over: 화면 면적의 몇 배를 칠하는가(겹쳐 칠하기 추정). 폰 GPU의 병목은 대부분 이쪽이다.
#          크기를 아는 노드(ColorRect, Polygon2D, Sprite2D, TextureRect)만 더하고, 자체 _draw 노드는 custom으로 센다.
#  - nodes, cpu_ms, gpu_ms: 노드 수와 RenderingServer가 잰 화면 하나의 그리기 시간(이 컴퓨터 기준, 상대 비교용).
#
# 실행: python tools/map_shots.py perf <저장.json>
# 환경 변수: PERF_OUT=<절대 경로>, SHOT_ONLY, SHOT_SHARD, SHOT_ACT는 MapShots와 같다.

const STAGE_SCENE: String = "res://scenes/stage.tscn"
const LESSON: String = "route_training"                       # 훈련장. 튜토리얼 화면이 스스로 짓는 방이므로, 이름을 적었을 때만 잰다(MapShots 와 같다)
const LESSON_SCENE: String = "res://scenes/tutorial.tscn"
const WIRING: String = "route_wiring"                          # 최종 보스전 시험판의 무대. 본편의 목록에 없으므로 이름을 적었을 때만 잰다(MapShots 와 같다)
const SEED: int = 20261222
const WARM_FRAMES: int = 40
const MEASURE_FRAMES: int = 12

var _out: String = "user://perf.json"
var _act: int = 0
var _rows: Dictionary = {}

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var o: String = OS.get_environment("PERF_OUT")
	if o != "":
		_out = o
	if OS.get_environment("SHOT_ACT") != "":
		_act = int(OS.get_environment("SHOT_ACT"))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_run.call_deferred()

func _run() -> void:
	var only: PackedStringArray = PackedStringArray()
	if OS.get_environment("SHOT_ONLY") != "":
		only = OS.get_environment("SHOT_ONLY").split(",")
	var jobs: Array = []
	for r in RouteData.every_place():
		var route: Dictionary = r
		var rid: String = str(route.get("id", ""))
		for seg in MapData.segment_count(rid):
			if only.size() > 0 and not only.has(rid) and not only.has("%s:%d" % [rid, seg]):
				continue
			jobs.append({"route": route, "rid": rid, "seg": seg})
	if only.has(LESSON):
		jobs.append({"route": {}, "rid": LESSON, "seg": 0})
	for dark in [NightRules.ROUTE, NightRules.ALLEY]:      # 어두운 방 시험판도 이름을 적었을 때만 잰다
		if only.has(dark):
			jobs.append({"route": {}, "rid": dark, "seg": 0})
	if only.has(WIRING):
		jobs.append({"route": {"id": WIRING, "tags": [], "risk": 1, "available_stages": [3]}, "rid": WIRING, "seg": 0})
	var shard: PackedStringArray = OS.get_environment("SHOT_SHARD").split("/")
	var si: int = 0
	var sn: int = 1
	if shard.size() == 2:
		si = int(shard[0])
		sn = maxi(1, int(shard[1]))
	for i in jobs.size():
		if i % sn == si:
			var j: Dictionary = jobs[i]
			await _probe(j)
	var f: FileAccess = FileAccess.open(_out, FileAccess.WRITE)
	if f == null:
		print("[PERF] FAIL ", _out)
	else:
		f.store_string(JSON.stringify(_rows, "\t", true))
		f.close()
		print("[PERF] DONE rooms=", _rows.size())
	get_tree().quit()

func _stage_index_for(route: Dictionary) -> int:
	if _act > 0:
		return GameState.act_start_stage(_act - 1)
	for s in 15:
		if RouteData._stage_in_range(route, s):
			return s
	return 1

func _probe(j: Dictionary) -> void:
	var route: Dictionary = j["route"]
	var rid: String = str(j["rid"])
	var seg: int = int(j["seg"])
	GameState.start_main_game()
	GameState.player_level = 99
	GameState.seen_enemies = BestiaryData.all_ids()
	if rid == NightRules.ROUTE or rid == NightRules.ALLEY:
		Trial.to = rid
		Trial.arm()
	elif rid != LESSON:
		GameState.current_stage = _stage_index_for(route)
		GameState.record_route_choice(route, "")
	GameState.current_segment = seg
	seed(SEED)
	var t0: int = Time.get_ticks_usec()
	var stage: Node = (load(LESSON_SCENE if rid == LESSON else STAGE_SCENE) as PackedScene).instantiate()
	add_child(stage)
	var boot_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	for i in WARM_FRAMES:
		await get_tree().physics_frame
		var p0: Node = get_tree().get_first_node_in_group("player")
		if p0 != null:
			p0.set("clear_protect", true)
	get_tree().paused = true
	var src: Camera2D = stage.get("camera") as Camera2D
	if src != null and rid != LESSON and (stage.get("_map_data") as Dictionary).get("camera_steps", false):
		src.limit_bottom = roundi(float(stage.get("GROUND_Y")) + 200.0)   # 출발점의 단이 아니라 방의 가장 낮은 자리까지
	var cam := Camera2D.new()
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	if src != null:
		cam.zoom = src.zoom
		cam.limit_left = src.limit_left
		cam.limit_right = src.limit_right
		cam.limit_top = src.limit_top
		cam.limit_bottom = src.limit_bottom
	add_child(cam)
	var vp: RID = get_viewport().get_viewport_rid()
	var worst: Dictionary = {"draw": 0, "prim": 0, "cpu_ms": 0.0, "gpu_ms": 0.0, "over": 0.0, "custom": 0}
	for at in _camera_spots(stage):
		var pos: Vector2 = at
		cam.global_position = pos
		cam.make_current()
		cam.reset_smoothing()
		cam.reset_physics_interpolation()
		for i in 3:
			await get_tree().process_frame
		var cpu: Array = []
		var gpu: Array = []
		var draw: int = 0
		var prim: int = 0
		for i in MEASURE_FRAMES:
			await RenderingServer.frame_post_draw
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			draw = maxi(draw, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			prim = maxi(prim, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		cpu.sort()
		gpu.sort()
		var ov: Dictionary = _overdraw(get_tree().root)
		worst["draw"] = maxi(int(worst["draw"]), draw)
		worst["prim"] = maxi(int(worst["prim"]), prim)
		worst["cpu_ms"] = maxf(float(worst["cpu_ms"]), float(cpu[cpu.size() / 2]))
		worst["gpu_ms"] = maxf(float(worst["gpu_ms"]), float(gpu[gpu.size() / 2]))
		worst["over"] = maxf(float(worst["over"]), float(ov["over"]))
		worst["custom"] = maxi(int(worst["custom"]), int(ov["custom"]))
	worst["nodes"] = _count(stage)
	worst["boot_ms"] = snappedf(boot_ms, 0.1)
	worst["cpu_ms"] = snappedf(float(worst["cpu_ms"]), 0.001)
	worst["gpu_ms"] = snappedf(float(worst["gpu_ms"]), 0.001)
	worst["over"] = snappedf(float(worst["over"]), 0.01)
	_rows["%s_s%d" % [rid, seg]] = worst
	cam.queue_free()
	stage.queue_free()
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.restrict_combat_input = false
	await get_tree().process_frame
	await get_tree().process_frame

func _count(n: Node) -> int:
	var c: int = 1
	for ch in n.get_children():
		c += _count(ch)
	return c

# 화면에 보이는 노드의 면적을 더해 화면 면적으로 나눈다. 회전은 축에 나란한 상자로 근사한다.
func _overdraw(root: Node) -> Dictionary:
	var view: Rect2 = Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	var st: Dictionary = {"area": 0.0, "custom": 0}
	_overdraw_walk(root, view, st)
	return {"over": float(st["area"]) / maxf(1.0, view.get_area()), "custom": int(st["custom"])}

func _overdraw_walk(n: Node, view: Rect2, st: Dictionary) -> void:
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	if n is CanvasItem:
		var ci: CanvasItem = n
		if not ci.visible:
			return
		var local: Rect2 = Rect2()
		var fill: float = 1.0
		if ci is ColorRect or ci is TextureRect or ci is Panel or ci is PanelContainer:
			local = Rect2(Vector2.ZERO, (ci as Control).size)
			if ci is ColorRect and (ci as ColorRect).color.a <= 0.0 and ci.material == null:
				local = Rect2()
		elif ci is Polygon2D:
			var pg: PackedVector2Array = (ci as Polygon2D).polygon
			if pg.size() >= 3:
				local = Rect2(pg[0], Vector2.ZERO)
				for p in pg:
					local = local.expand(p)
				fill = clampf(_poly_area(pg) / maxf(1.0, local.get_area()), 0.0, 1.0)
		elif ci is Sprite2D:
			local = (ci as Sprite2D).get_rect()
		elif ci is MeshInstance2D and (ci as MeshInstance2D).mesh != null:
			st["area"] = float(st["area"]) + _mesh_area(ci as MeshInstance2D, view)
		elif ci.get_script() != null and ci.has_method("_draw"):
			st["custom"] = int(st["custom"]) + 1
		if local.has_area():
			var t: Transform2D = ci.get_global_transform_with_canvas()
			var on: Rect2 = (t * local).intersection(view)
			if on.has_area():
				st["area"] = float(st["area"]) + on.get_area() * fill
	for ch in n.get_children():
		_overdraw_walk(ch, view, st)

# 배경 메시(MeshPainter)가 화면에서 칠하는 면적. 시차 이동을 셰이더와 같은 식으로 더해 화면에 걸린 삼각형만 센다.
func _mesh_area(mi: MeshInstance2D, view: Rect2) -> float:
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var vs: Variant = arr[Mesh.ARRAY_VERTEX]
	if not (vs is PackedVector2Array):
		return 0.0
	var pts: PackedVector2Array = vs
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var t: Transform2D = mi.get_global_transform_with_canvas()
	var shift: Vector2 = Vector2.ZERO
	var mat: ShaderMaterial = mi.material as ShaderMaterial
	if mat != null and mat.get_shader_parameter("anchor") != null:
		var cam: Vector2 = mi.get_canvas_transform().affine_inverse() * view.get_center()
		shift = cam - (mat.get_shader_parameter("anchor") as Vector2)
	var sum: float = 0.0
	for k in range(0, idx.size(), 3):
		var a: Vector2 = t * (pts[idx[k]] + shift * (uv[idx[k]].x if not uv.is_empty() else 0.0))
		var b: Vector2 = t * (pts[idx[k + 1]] + shift * (uv[idx[k + 1]].x if not uv.is_empty() else 0.0))
		var c: Vector2 = t * (pts[idx[k + 2]] + shift * (uv[idx[k + 2]].x if not uv.is_empty() else 0.0))
		var box: Rect2 = Rect2(a, Vector2.ZERO).expand(b).expand(c)
		var on: Rect2 = box.intersection(view)
		if on.has_area():
			sum += absf((b - a).cross(c - a)) * 0.5 * on.get_area() / maxf(1.0, box.get_area())
	return sum

func _poly_area(pg: PackedVector2Array) -> float:
	var a: float = 0.0
	for i in pg.size():
		var p: Vector2 = pg[i]
		var q: Vector2 = pg[(i + 1) % pg.size()]
		a += p.x * q.y - q.x * p.y
	return absf(a) * 0.5

# MapShots._camera_spots와 같은 자리(가로 맵 세 곳, 세로 맵 위·가운데·아래, 고정 아레나 한 곳).
func _camera_spots(stage: Node) -> Array:
	var ws: Vector2 = Vector2(2000.0, 720.0)
	var raw: Variant = stage.get("_world_size")
	if raw is Vector2:
		ws = raw
	var mode: String = str(stage.get("_camera_mode"))
	var src: Camera2D = stage.get("camera") as Camera2D
	if src == null:
		return [Vector2(640.0, 360.0)]
	var half: Vector2 = Vector2(640.0, 360.0) / src.zoom
	var lo := Vector2(float(src.limit_left) + half.x, float(src.limit_top) + half.y)
	var hi := Vector2(float(src.limit_right) - half.x, float(src.limit_bottom) - half.y)
	hi.x = maxf(lo.x, hi.x)
	hi.y = maxf(lo.y, hi.y)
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

# 가로 맵에서 요원이 그 x 의 바닥에 서 있을 때 화면 가운데의 높이. 단이 있는 방은 자리마다 다르다.
func _floor_view(stage: Node, x: float, lowest: float) -> float:
	if not (stage.get("_map_data") is Dictionary):
		return lowest      # 훈련장에는 배치 자료가 없다. 바닥이 한 높이다
	var room: Dictionary = stage.get("_map_data")
	var top: float = MapData.floor_top(room, x)
	return minf(lowest, top - 160.0 if room.get("camera_steps", false) else top)
