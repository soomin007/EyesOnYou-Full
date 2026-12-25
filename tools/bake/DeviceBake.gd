extends Node

# 장치 조각을 찍는 하니스. tools/bake/devices.py 가 숨은 데스크톱에서 forward_plus(vulkan)로 띄운다. 직접 띄우지 않는다.
# 무엇을 찍을지는 Devices.gd 의 sheet() 가 적고, BAKE_JOB(JSON)이 그 가운데 어느 것을 얼마나 곱게 찍을지 고른다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const DeviceTracer: GDScript = preload("res://tools/bake/DeviceTracer.gd")

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	_run.call_deferred()

func _run() -> void:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("BAKE_JOB")))
	var make: GDScript = load("res://tools/bake/Devices.gd")
	if make == null or not make.can_instantiate():      # 문법이 틀리면 기다리지 않고 바로 끝낸다
		print("[BAKE] FAIL Devices.gd 를 읽지 못했다")
		get_tree().quit(1)
		return
	if job.has("rooms"):
		await _rooms(make, job)
		get_tree().quit()
		return
	var tr: RefCounted = DeviceTracer.new()
	var t0: int = Time.get_ticks_msec()
	if not tr.open():
		print("[BAKE] FAIL 셰이더를 만들지 못했다")
		get_tree().quit(1)
		return
	print("[BAKE] 셰이더 %d ms" % (Time.get_ticks_msec() - t0))
	var only: Array = job["only"]
	var list: Array = []
	for e in make.sheet():
		var row: Dictionary = e
		var box: Rect2 = row["box"]
		list.append({"name": row["name"], "page": row["page"], "dots": row["dots"], "x": box.position.x, "y": box.position.y, "w": box.size.x, "h": box.size.y,
			"coat": bool(row.get("coat", false)), "own": bool(row.get("own", false)), "opt": {"peak": row.get("peak", 1.0), "dark": row.get("dark", 1.0)}})
		if only.is_empty() or _wanted(str(row["name"]), only):
			_shoot(tr, make, row, job)
	var f: FileAccess = FileAccess.open("%s/sheet.json" % job["out"], FileAccess.WRITE)
	f.store_string(JSON.stringify(list))
	f.close()
	print("[BAKE] DONE")
	get_tree().quit()

# 방마다 세 가지를 적는다. 맵이나 장치를 고친 뒤 빠지거나 어긋난 것이 없는지 보는 데 쓴다. 그림은 만들지 않는다.
#   Devices.place 가 방과 함께 짓는 것과 그때 필요한 벽(mounts)
#   게임이 판(assets/baked/devices)으로 그리는 것. 방을 실제로 띄워 센다
#   아직 예전 그림으로 그리는 것. 방을 짓는 그림(Art*, BakedRoom)과 인물의 몸(*Rig)은 장치가 아니므로 세지 않는다
func _rooms(make: GDScript, job: Dictionary) -> void:
	await get_tree().process_frame
	for r in RouteData.ALL_ROUTES:
		var rid: String = str((r as Dictionary).get("id", ""))
		for seg in MapData.segment_count(rid):
			var map: Dictionary = MapData.room(rid, seg)
			if map.is_empty():
				continue
			var room: String = "%s_%d" % [rid.trim_prefix("route_"), seg]
			var kit: RefCounted = Kit.new()
			kit.load_glyphs(str(job["glyphs"]), job["glyph_table"])
			var dev: RefCounted = make.new(kit)
			dev.base = Parts.new(kit).ground(map, -60.0)      # 방을 지을 때와 같은 차례다. 컨베이어의 구덩이와 문턱이 이 바닥에 붙는다
			var floors: int = kit._p.size()
			var names: Array[String] = dev.place(map, room)
			var count: int = kit._p.size() - floors
			dev.mount(map, room, -60.0)
			dev.stains(map, -60.0)
			for what in _strange(kit):
				print("[BAKE] FAIL %s 의 붙박이에 방을 굽는 셰이더가 모르는 것이 있다: %s" % [room, what])
			var walls: PackedStringArray = PackedStringArray()
			for m in make.mounts(map, room):
				var q: Rect2 = (m as Dictionary)["area"]
				walls.append("%s(%d,%d %dx%d z%d)" % [m["what"], int(q.position.x), int(q.position.y), int(q.size.x), int(q.size.y), int(m["z"])])
			var drawn: Array = await _drawn(r, seg)
			print("[BAKE] %s\t%s\t%d\t%s\t%s\t%s" % [room, ", ".join(names), count, " ".join(walls), ", ".join(drawn[0]), ", ".join(drawn[1])])
	print("[BAKE] DONE")

# 방을 굽는 셰이더가 모르는 도형, 재질, 얼룩. Devices.gd 의 D, X, J 는 조각을 찍는 셰이더만 안다.
# 붙박이에 섞이면 아무 말 없이 그 부품만 빠진 방이 구워진다(대피 칸의 손잡이 봉이 그랬다).
static func _strange(kit: RefCounted) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for e in kit._p:
		var q: Dictionary = e
		var at: Vector3 = q["at"]
		if not Kit.S.values().has(int(q["s"])):
			out.append("도형 %d (%d, %d)" % [int(q["s"]), int(at.x), int(at.y)])
		if not Kit.M.values().has(int(q["m"])):
			out.append("재질 %d (%d, %d)" % [int(q["m"]), int(at.x), int(at.y)])
	for e in kit._k:
		var j: Dictionary = e
		var on: Vector3 = j["at"]
		if not Kit.K.values().has(int(j["kind"])):
			out.append("얼룩 %d (%d, %d)" % [int(j["kind"]), int(on.x), int(on.y)])
	return out

# 예전 그림을 일부러 쓰는 것. 출구 표지의 글과 봉쇄 구역의 어둠은 메시로 그리는 편이 낫고, 차단막은 빛이다
const MEANT: Array[String] = ["ExitSign", "GateField", "Back", "DoorShade"]
# 구운 몸(BakedProp) 뒤에 까는 어둠. 곁에 구운 몸이 없으면 그것이 곧 예전 그림의 몸이다
const BEHIND: Array[String] = ["ChaseHazard 의 Body"]
# 몸을 _draw 로 그리는 장치. 구운 몸이 달려 있지 않으면 예전 그림이다
const BY_HAND: Array[String] = ["BulletTrap", "Searchlight", "DefenseCore", "DisguisedSpike"]

# 방 하나를 띄워 [판으로 그리는 것, 예전 그림으로 그리는 것]의 이름을 모은다.
func _drawn(route: Dictionary, seg: int) -> Array:
	GameState.start_main_game()
	GameState.player_level = 99      # 레벨업 창이 멈추지 않게 한다
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = 1
	for s in 15:
		if RouteData._stage_in_range(route, s):
			GameState.current_stage = s
			break
	GameState.record_route_choice(route, "")
	GameState.current_segment = seg
	var stage: Node = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
	add_child(stage)
	for i in 4:
		await get_tree().process_frame
	var fresh: Array[String] = []
	var old: Array[String] = []
	for n in stage.find_children("*", "CanvasItem", true, false):
		var item: CanvasItem = n
		var title: Array[String] = _title(item, stage)
		var name_: String = title[0]
		var sc: Script = item.get_script()
		if sc != null and BY_HAND.has(sc.resource_path.get_file().get_basename()):
			var bodies: Array[Node] = item.find_children("*", "MeshInstance2D", true, false).filter(func(m: Node) -> bool: return _shader(m).ends_with("_baked.gdshader"))
			_note(old if bodies.is_empty() else fresh, sc.resource_path.get_file().get_basename())
		elif not (item is MeshInstance2D) or name_ == "":
			continue
		elif _shader(item).ends_with("baked.gdshader"):      # 판의 조각과, 방과 함께 구워 게임이 움직이는 발판(BakedMover)
			_note(fresh, name_)
		elif not MEANT.has(name_):
			var full: String = name_ if title[1] == "" or title[1] == name_ else "%s 의 %s" % [title[1], name_]
			if not BEHIND.has(full) or not item.get_parent().get_children().any(func(m: Node) -> bool: return m is BakedProp):
				_note(old, full)
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.restrict_combat_input = false
	stage.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	return [fresh, old]

static func _note(out: Array[String], what: String) -> void:
	if not out.has(what):
		out.append(what)

static func _shader(n: Node) -> String:
	var mat: ShaderMaterial = (n as CanvasItem).material as ShaderMaterial
	return mat.shader.resource_path.get_file() if mat != null and mat.shader != null else ""

# [그림의 이름, 그것을 단 스크립트의 이름]. 같은 이름이 둘이면 엔진이 뒤의 이름을 지우므로 그때는 스크립트의 이름을 쓴다. 방의 그림과 인물의 몸이면 빈 글이다.
static func _title(n: Node, stage: Node) -> Array[String]:
	var name_: String = ""
	var kind: String = ""
	var up: Node = n
	while up != null and up != stage:
		var sc: Script = up.get_script()
		var of: String = sc.resource_path.get_file().get_basename() if sc != null else ""
		var own: String = str(up.name)
		if own.begins_with("Art") or of == "BakedRoom" or of.ends_with("Rig") or up is CanvasLayer or own.begins_with("Baked_"):
			return ["", ""]
		if name_ == "" and not own.begins_with("@"):
			name_ = own.rstrip("0123456789")
		if kind == "":
			kind = of
		up = up.get_parent()
	if name_ == "":
		name_ = kind if kind != "" else "이름 없는 메시"
	return [name_, kind]

func _wanted(id: String, only: Array) -> bool:
	for o in only:
		if id == str(o) or (str(o).ends_with("*") and id.begins_with(str(o).trim_suffix("*"))):
			return true
	return false

func _shoot(tr: RefCounted, make: GDScript, row: Dictionary, job: Dictionary) -> void:
	var t0: int = Time.get_ticks_msec()
	var kit: RefCounted = Kit.new()
	kit.load_glyphs(str(job["glyphs"]), job["glyph_table"])
	var dev: RefCounted = make.new(kit)
	dev.callv(str(row["make"]), row["args"])
	var at: Vector2 = row["at"]
	var box: Rect2 = row["box"]
	if row.has("hide"):                       # 그늘만 드리우고 찍히지 않는 것
		kit.shown = false
		var h: Array = row["hide"]
		dev.callv(str(h[0]), h[1])
		kit.shown = true
	if bool(row.get("floor", false)):
		kit.block(Vector3(at.x - 400.0, at.y, -34.0), Vector3(at.x + 400.0, at.y + 30.0, 0.0), make.X.CATCH, {"b": Vector4(26.0, 0.92, 0.0, 0.0), "tint": Color.BLACK, "r": 0.1})
	var data: Dictionary = kit.pack(false)
	tr.load_scene(data, kit.glyphs)
	tr.option(0, Vector4(float(row.get("eye", 250.0)), 1300.0, 0.0, 0.0))
	tr.option(1, Vector4(0.0, 0.0, 0.0, 400.0))
	tr.option(2, Vector4(float(int(data["n_lamp"])), 1.0, float(Kit.SOLID), 0.0))
	tr.option(3, Vector4(0.0, 0.0, 0.0, 4000.0))
	tr.option(7, Vector4(0.0, 0.0, float(row.get("reach", 40.0)), float(row.get("cast", 60.0))))
	var scale: float = float(row["dots"]) * float(job["res"])
	var size := Vector2i(int(ceilf(box.size.x * scale - 0.001)), int(ceilf(box.size.y * scale - 0.001)))
	var spp: int = maxi(4, int(float(row.get("spp", 96)) * float(job["spp"])))
	var raw: PackedByteArray = tr.shoot(at + box.position, size, scale, spp)
	var f: FileAccess = FileAccess.open("%s/%s.bin" % [job["out"], row["name"]], FileAccess.WRITE)
	f.store_buffer(raw)
	f.close()
	f = FileAccess.open("%s/%s.json" % [job["out"], row["name"]], FileAccess.WRITE)
	f.store_string(JSON.stringify({"w": size.x, "h": size.y, "scale": scale}))
	f.close()
	print("[BAKE] %s %dx%d, 도형 %d, 얼룩 %d, 표본 %d, %d ms" % [row["name"], size.x, size.y, data["n"], data["n_mark"], spp, Time.get_ticks_msec() - t0])
