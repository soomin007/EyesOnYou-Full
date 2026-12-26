extends Node

# 방마다 카메라를 옮겨 가며 배경만 찍어 둔다. 찍은 것으로 빛을 재는 일은 tools/bake/room_light.py 가 하고, 이 장면도 거기서 부른다.
#   PROBE_OUT 저장 폴더, PROBE_SHARD 0/4 나눠 돌리기, PROBE_ONLY 라우트 id 를 쉼표로
# 방 하나에 파일 둘이 나온다. <방>.raw 는 640x360 RGB 사진을 이어 붙인 것, <방>.json 은 월드 크기와 카메라 자리들이다.

const STAGE_SCENE: String = "res://scenes/stage.tscn"
const LESSON: String = "route_training"                       # 훈련장. 라우트가 아니라 튜토리얼 화면이 스스로 짓는 방이다(MapShots 와 같은 이름)
const LESSON_SCENE: String = "res://scenes/tutorial.tscn"
const TRIALS: Array[String] = ["route_subway_old"]    # 예전의 지하철. 본편의 목록에 없으므로 따로 부른다
const STEP := Vector2(256.0, 192.0)

func _ready() -> void:
	GameState.persist_blocked = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _run() -> void:
	var shard: PackedStringArray = OS.get_environment("PROBE_SHARD").split("/")
	var only: PackedStringArray = OS.get_environment("PROBE_ONLY").split(",", false)
	var n: int = 0
	var t0: int = Time.get_ticks_msec()
	for r in RouteData.every_place():
		var route: Dictionary = r
		var rid: String = str(route.get("id", ""))
		if not only.is_empty() and not only.has(rid):
			continue
		for seg in MapData.segment_count(rid):
			if n % int(shard[1]) == int(shard[0]):
				await _probe(route, rid, seg)
			n += 1
	if (only.is_empty() or only.has(LESSON)) and n % int(shard[1]) == int(shard[0]):
		await _probe({}, LESSON, 0)
	for rid in TRIALS:
		for seg in MapData.segment_count(rid):
			n += 1
			if (only.is_empty() or only.has(rid)) and n % int(shard[1]) == int(shard[0]):
				await _probe({"id": rid, "tags": [], "risk": 1, "available_stages": [3]}, rid, seg)
	print("[PROBE] DONE %.1f초" % (float(Time.get_ticks_msec() - t0) / 1000.0))
	get_tree().quit()

func _probe(route: Dictionary, rid: String, seg: int) -> void:
	GameState.start_main_game()
	GameState.player_level = 99
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = 1
	if rid != LESSON:
		for s in 15:
			if RouteData._stage_in_range(route, s):
				GameState.current_stage = s
				break
		GameState.record_route_choice(route, "")
	GameState.current_segment = seg
	StageHall.on = rid == FinalRun.ROOM      # 최종 보스전의 방에는 대본을 붙이지 않는다. 보스와 장치가 빛을 가리지 않은 방을 잰다
	StageHall.play = ""
	seed(20261223)
	var stage: Node = (load(LESSON_SCENE if rid == LESSON else STAGE_SCENE) as PackedScene).instantiate()
	add_child(stage)
	for i in 10:
		await get_tree().physics_frame
	var trial: StageChallenge = stage.get("challenge") as StageChallenge
	if trial != null and trial.challenge_gate_visual != null:      # 도전 방은 시작 판을 밟기 전의 막이 방을 가린다. 막이 걷힌 방을 잰다
		trial.challenge_curtain.visible = false
		trial.challenge_gate_visual.visible = false
	get_tree().paused = true
	for c in stage.get_children() + get_tree().root.find_children("*", "CanvasLayer", true, false):
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	for g in ["enemy", "player"]:
		for a in get_tree().get_nodes_in_group(g):
			if a is CanvasItem:
				(a as CanvasItem).visible = false
	var src: Camera2D = stage.get("camera") as Camera2D
	var world: Vector2 = stage.get("_world_size") if stage.get("_world_size") is Vector2 else Vector2(1280.0, 720.0)
	if rid == LESSON:
		world = Vector2(float(src.limit_right), 720.0)
	var zoom: float = src.zoom.x if src != null else 1.0
	var half: Vector2 = Vector2(640.0, 360.0) / zoom
	var lo: Vector2 = half
	var hi: Vector2 = half
	if src != null:
		lo = Vector2(float(src.limit_left), float(src.limit_top)) + half
		hi = Vector2(float(src.limit_right), float(src.limit_bottom)) - half
		hi = hi.max(lo)
	var cam := Camera2D.new()
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	cam.zoom = Vector2(zoom, zoom)
	add_child(cam)
	cam.make_current()
	var out: String = "%s/%s_%d" % [OS.get_environment("PROBE_OUT"), rid, seg]
	var file := FileAccess.open(out + ".raw", FileAccess.WRITE)
	var spots: Array = []
	var nx: int = maxi(1, ceili((hi.x - lo.x) / STEP.x) + 1) if hi.x > lo.x + 1.0 else 1
	var ny: int = maxi(1, ceili((hi.y - lo.y) / STEP.y) + 1) if hi.y > lo.y + 1.0 else 1
	for j in ny:
		for i in nx:
			var at := Vector2(lerpf(lo.x, hi.x, float(i) / float(maxi(nx - 1, 1))), lerpf(lo.y, hi.y, float(j) / float(maxi(ny - 1, 1))))
			cam.global_position = at
			cam.reset_smoothing()
			cam.reset_physics_interpolation()
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			if img.get_size() != Vector2i(640, 360):
				img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
			file.store_buffer(img.get_data())
			spots.append([at.x, at.y])
	file.close()
	var meta := FileAccess.open(out + ".json", FileAccess.WRITE)
	meta.store_string(JSON.stringify({"room": "%s:%d" % [rid, seg], "w": world.x, "h": world.y, "view": [half.x * 2.0, half.y * 2.0], "spots": spots}))
	meta.close()
	cam.queue_free()
	stage.queue_free()
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.restrict_combat_input = false
	await get_tree().process_frame
	await get_tree().process_frame
