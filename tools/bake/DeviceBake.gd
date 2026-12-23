extends Node

# 장치 조각을 찍는 하니스. tools/bake/devices.py 가 숨은 데스크톱에서 forward_plus(vulkan)로 띄운다. 직접 띄우지 않는다.
# 무엇을 찍을지는 Devices.gd 의 sheet() 가 적고, BAKE_JOB(JSON)이 그 가운데 어느 것을 얼마나 곱게 찍을지 고른다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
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
			"coat": bool(row.get("coat", false)), "own": bool(row.get("own", false)), "opt": {"peak": row.get("peak", 1.0)}})
		if only.is_empty() or _wanted(str(row["name"]), only):
			_shoot(tr, make, row, job)
	var f: FileAccess = FileAccess.open("%s/sheet.json" % job["out"], FileAccess.WRITE)
	f.store_string(JSON.stringify(list))
	f.close()
	print("[BAKE] DONE")
	get_tree().quit()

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
	kit.layer = 1
	dev.callv(str(row["make"]), row["args"])
	var at: Vector2 = row["at"]
	var box: Rect2 = row["box"]
	if row.has("hide"):                       # 그늘만 드리우고 찍히지 않는 것
		kit.layer = 2
		var h: Array = row["hide"]
		dev.callv(str(h[0]), h[1])
	if bool(row.get("floor", false)):
		kit.layer = 1
		kit.block(Vector3(at.x - 400.0, at.y, -34.0), Vector3(at.x + 400.0, at.y + 30.0, 0.0), make.X.CATCH, {"b": Vector4(26.0, 0.92, 0.0, 0.0), "tint": Color.BLACK, "r": 0.1})
	var data: Dictionary = kit.pack()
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
