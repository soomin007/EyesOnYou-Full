extends Node

# 장치가 움직일 때의 모습을 한 장에 모은다(한 줄이 장치 하나, 왼쪽부터 전, 도중, 뒤).
# 가만히 있는 모습은 MapShots 와 DeviceSheet 가 찍는다. 여기서는 눌리고 열리고 부서지는 순간만 본다.
# 실행: python tools/hidden_desktop.py --timeout 80 --env SHOT_OUT=<폴더> -- --path . --audio-driver Dummy
#       --windowed --resolution 1280x720 --fixed-fps 60 --disable-vsync tools/device_states.tscn
# SHOT_ONLY=이름,이름 이면 그 줄만 찍는다.

const CELL: Vector2i = Vector2i(560, 400)
const SHOTS: int = 3

# 이름, 라우트, 화면에 담을 자리를 찾는 함수, 전/도중/뒤 사이의 프레임 수
const CASES: Array = [
	["gate_lever", "route_cooling", 24, 60],
	["lever", "route_cooling", 6, 40],
	["gate_clear", "route_checkpoint", 24, 90],
	["gate_beam", "route_scanner_sweep", 4, 30],
	["plate", "route_ward", 2, 30],
	["cover", "route_car_cover", 4, 26],
	["shutter", "route_parking_lot", 110, 60],
	["hatch", "route_back_alley", 14, 40],
	["spikes_off", "route_datacenter", 20, 50],
	["terminal", "route_hidden", 4, 60],
]

var _out: String = ""
var _focus: Vector2 = Vector2.ZERO

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_out = OS.get_environment("SHOT_OUT")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()

func _run() -> void:
	var only: PackedStringArray = OS.get_environment("SHOT_ONLY").split(",", false)
	var rows: Array[Image] = []
	for e in CASES:
		var c: Array = e
		if only.size() > 0 and not only.has(str(c[0])):
			continue
		var img: Image = await _case(str(c[0]), str(c[1]), int(c[2]), int(c[3]))
		if img != null:
			rows.append(img)
	if rows.size() > 0:
		var sheet := Image.create(CELL.x * SHOTS, CELL.y * rows.size(), false, Image.FORMAT_RGB8)
		for i in rows.size():
			sheet.blit_rect(rows[i], Rect2i(Vector2i.ZERO, rows[i].get_size()), Vector2i(0, CELL.y * i))
		sheet.save_png(_out + "/device_states.png")
	print("[STATES] DONE rows=", rows.size())
	get_tree().quit()

func _case(id: String, rid: String, mid: int, end: int) -> Image:
	var route: Dictionary = {}
	for r in RouteData.ALL_ROUTES:
		if str((r as Dictionary).get("id", "")) == rid:
			route = r
	if route.is_empty():
		print("[STATES] NO ROUTE ", id, " ", rid)
		return null
	for seg in MapData.segment_count(rid):
		GameState.start_main_game()
		GameState.player_level = 99
		GameState.seen_enemies = ["patrol", "sniper", "drone", "bomber", "shield", "jammer", "elite", "caller"]
		GameState.current_stage = 1
		GameState.record_route_choice(route, "")
		GameState.current_segment = seg
		seed(20261222)
		var stage: Node = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
		add_child(stage)
		await _frames(20)
		var act: Callable = _find(id, stage)
		if not act.is_valid():
			stage.queue_free()
			get_tree().paused = false
			await _frames(2)
			continue
		for n in get_tree().get_nodes_in_group("enemy"):
			(n as Node).set_physics_process(false)
		var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if p != null:
			p.set("clear_protect", true)
		var cam := Camera2D.new()
		add_child(cam)
		cam.global_position = _focus
		cam.make_current()
		cam.reset_physics_interpolation()
		var row := Image.create(CELL.x * SHOTS, CELL.y, false, Image.FORMAT_RGB8)
		await _frames(4)
		await _snap(row, 0)
		act.call()
		await _frames(mid)
		await _snap(row, 1)
		await _frames(end)
		await _snap(row, 2)
		cam.queue_free()
		stage.queue_free()
		get_tree().paused = false
		await _frames(2)
		return row
	print("[STATES] NOT FOUND ", id)
	return null

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _snap(row: Image, k: int) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	row.blit_rect(img, Rect2i((img.get_size() - CELL) / 2, CELL), Vector2i(CELL.x * k, 0))

# 장치를 찾아 화면 자리(_focus)를 정하고, 움직이게 하는 함수를 돌려준다. 그 방에 없으면 빈 값.
func _find(id: String, stage: Node) -> Callable:
	var gy: float = float(stage.get("GROUND_Y"))
	var gate: Object = stage.get("mid_gate") as Object
	match id:
		"gate_lever", "gate_clear", "gate_beam":
			var want: String = id.trim_prefix("gate_")
			if gate == null or str(gate.get("_mid_gate_mode")) != want:
				return Callable()
			_focus = Vector2(float(gate.get("_mid_gate_x")) - 60.0, gy - 170.0)
			if want == "beam":
				# 빔이 관문을 막 지나간 자리로 옮긴다. 그 뒤는 게임이 스스로 연다.
				var beam: Object = (stage.get("gimmicks") as Object).get("_sweep_beam_node") as Object
				return beam.set.bind("_beam_x", float(gate.get("_mid_gate_x")) + 60.0)
			return gate.call.bind("_open_mid_gate")
		"lever":
			var l: Node = _of(stage, "LeverInteractable")
			if l == null:
				return Callable()
			_focus = (l as Node2D).global_position + Vector2(0.0, -40.0)
			return l.call.bind("try_pull")
		"plate":
			var q: Node = _of(stage, "PressurePlate")
			if q == null:
				return Callable()
			_focus = (q as Node2D).global_position + Vector2(0.0, -120.0)
			return func() -> void:
				(stage.get("secrets") as Object).call("_on_arcturus_lever_pulled", "")
				q.call("arm")
				q.call("_try_step")
		"cover":
			var v: Node = _of(stage, "DestructibleCover")
			if v == null:
				return Callable()
			_focus = (v as Node2D).global_position + Vector2(0.0, -60.0)
			return func() -> void:
				for i in 2:
					v.call("hit_by_bullet")
				get_tree().create_timer(0.25).timeout.connect(func() -> void:
					for i in 20:
						if is_instance_valid(v):
							v.call("hit_by_bullet"))
		"shutter":
			var s: Node = _of(stage, "CycleShutter")
			if s == null:
				return Callable()
			_focus = Vector2((s as Node2D).global_position.x, float(s.get("ground_y")) - 150.0)
			return func() -> void: pass
		"hatch":
			var h: Node = null
			for n in get_tree().get_nodes_in_group("recon_poi"):
				if (n as Node).has_meta("opened"):
					h = n
			if h == null:
				return Callable()
			_focus = (h as Node2D).global_position + Vector2(0.0, 60.0)
			var lv: Node = _of(stage, "LeverInteractable")
			return lv.call.bind("try_pull")
		"spikes_off":
			_focus = Vector2(610.0, 700.0)
			var d: Node = _of(stage, "LeverInteractable")
			return d.call.bind("try_pull") if d != null else Callable()
		"terminal":
			var t: Node = stage.find_child("Term_term_2", true, false)
			if t == null:
				return Callable()
			_focus = (t as Node2D).global_position + Vector2(-60.0, -60.0)
			return func() -> void:
				var a: Object = stage.get("archive") as Object
				a.set("archive_active_term", "term_1")
				a.call("_on_archive_finished")
	return Callable()

func _of(stage: Node, cls: String) -> Node:
	for n in stage.find_children("*", "", true, false):
		var s: Script = (n as Node).get_script() as Script
		if s != null and s.get_global_name() == StringName(cls):
			return n
	return null
