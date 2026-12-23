extends Node

# 굽기 하니스. tools/bake/bake.py 가 숨은 데스크톱에서 forward_plus(vulkan)로 띄운다. 직접 띄우지 않는다.
# BAKE_JOB 에 적힌 JSON 을 읽어 방(tools/bake/rooms/<이름>.gd)을 짓고, 시킨 네모들을 구워 날것(.bin, 반 정밀도 실수 RGBA)으로 남긴다.
# 게임의 배치 자료(MapData)를 그대로 읽으므로 발판과 구덩이의 자리가 판정과 어긋나지 않는다.

const Tracer: GDScript = preload("res://tools/bake/Tracer.gd")
const StreetTracer: GDScript = preload("res://tools/bake/StreetTracer.gd")      # 야외와 지하의 재질을 쓰는 방
const Kit: GDScript = preload("res://tools/bake/Kit.gd")

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	_run.call_deferred()

func _run() -> void:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("BAKE_JOB")))
	var t0: int = Time.get_ticks_msec()
	var kit: RefCounted = Kit.new()
	kit.load_glyphs(str(job["glyphs"]), job["glyph_table"])
	var plan_of: GDScript = load("res://tools/bake/rooms/%s.gd" % str(job["room"]))
	if plan_of == null or not plan_of.can_instantiate():      # 방 파일에 잘못이 있으면 기다리지 않고 바로 끝낸다
		print("[BAKE] FAIL 방 파일을 읽지 못했다")
		get_tree().quit(1)
		return
	var room: RefCounted = plan_of.new()
	room.build(kit)
	var data: Dictionary = kit.pack()
	print("[BAKE] 도형 %d, 빛 %d, 얼룩 %d, 짓기 %d ms" % [data["n"], data["n_lamp"], data["n_mark"], Time.get_ticks_msec() - t0])
	var tr: RefCounted = (StreetTracer if bool(kit.street()) else Tracer).new()
	t0 = Time.get_ticks_msec()
	if not tr.open():
		print("[BAKE] FAIL 셰이더를 만들지 못했다")
		get_tree().quit(1)
		return
	print("[BAKE] 셰이더 %d ms" % (Time.get_ticks_msec() - t0))
	tr.load_scene(data["prims"], data["nodes"], data["lamps"], data["marks"], kit.glyphs)
	for i in kit.sky.size():
		tr.option(20 + i, kit.sky[i])
	var o: Dictionary = room.setting()
	var plan: Dictionary = {"anchor": [o["anchor_x"], o["anchor_y"]], "eye_y": o["eye_y"], "ground": room.GROUND, "view": o["view"], "home": [o["home_x"], o["sway"]], "rig": room.rig(), "layers": []}
	var only: Array = job["only"]
	var crop: Array = job["crop"]
	var jobs: Array = []
	for e in room.layers():
		var lay: Dictionary = e
		(plan["layers"] as Array).append({"name": lay["name"], "par": lay["par"]})
		if only.is_empty() or only.has(lay["name"]):
			jobs.append(lay)
	_write("%s/plan.json" % job["out"], JSON.stringify(plan))
	for e in jobs:
		var lay: Dictionary = e
		var box: Rect2 = lay["box"]
		if crop.size() == 4:
			box = box.intersection(Rect2(crop[0], crop[1], crop[2], crop[3]))
		if box.size.x < 2.0 or box.size.y < 2.0:
			continue
		var scale: float = float(lay.get("scale", 2.0)) * float(job["res"])
		var size := Vector2i(int(ceilf(box.size.x * scale)), int(ceilf(box.size.y * scale)))
		var spp: int = maxi(1, int(round(float(lay.get("spp", 64)) * float(job["spp"]))))
		_options(tr, o, lay, int(data["n_lamp"]))
		t0 = Time.get_ticks_msec()
		tr.busy_ms = 0.0
		var clean: Array = lay.get("clean", [[0, 2], [1, 5], [2, 3], [3, 5]]) if bool(job.get("clean", true)) else []
		var beam: bool = bool(lay.get("beam", false))
		var got: Array = tr.shoot(box.position, size, scale, float(lay["par"]), spp, beam, clean)
		var tags: Array = ["color", "base", "shape"]
		for i in got.size():
			var f: FileAccess = FileAccess.open("%s/%s_%s.bin" % [job["out"], lay["name"], tags[i]], FileAccess.WRITE)
			f.store_buffer((got[i] as Image).get_data())
			f.close()
		_write("%s/%s.json" % [job["out"], lay["name"]], JSON.stringify({"x": box.position.x, "y": box.position.y, "w": size.x, "h": size.y, "scale": scale, "par": lay["par"], "beam": beam, "ground": lay.get("ground", 0.0),
			"sprite": lay.get("sprite", false), "off": lay.get("off", false), "at": [(lay.get("at", Vector2.ZERO) as Vector2).x, (lay.get("at", Vector2.ZERO) as Vector2).y]}))
		print("[BAKE] %s %dx%d, 표본 %d, %d ms (그래픽 카드 %d ms)" % [lay["name"], size.x, size.y, spp, Time.get_ticks_msec() - t0, int(tr.busy_ms)])
	print("[BAKE] DONE")
	get_tree().quit()

func _write(path: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

# 셰이더의 설정 칸(gl/base.comp 의 opt)을 채운다.
func _options(tr: RefCounted, o: Dictionary, lay: Dictionary, lamps: int) -> void:
	tr.option(0, Vector4(o["eye_y"], o["eye_d"], o["home_x"], o["sway"]))
	tr.option(1, Vector4(o["anchor_x"], float(lay.get("lens", 0.0)), float(lay.get("focus", 0.0)), float(lay.get("near", 90.0))))
	tr.option(2, Vector4(float(lamps), float(lay["see"]), float(Kit.SOLID | int(lay.get("also", 0))), float(lay.get("lights", o["lights"]))))
	# 안개의 짙기는 층마다 따로 적을 수 있다. 아주 먼 층은 거리가 길어 방의 값으로는 안개에 다 묻히므로 fog 를 0 으로 두고 재질(M.FAR)이 공기 색을 섞는다.
	tr.option(3, Vector4(float(lay.get("fog", o["fog"])), o["fog_g"], float(lay.get("fog_lights", o["fog_lights"])), float(lay.get("far", 6000.0))))
	tr.option(4, lay.get("amb", o["amb"]))
	tr.option(5, lay.get("fog_tint", o["fog_tint"]))
	tr.option(6, lay.get("fog_room", o["fog_room"]))
	tr.option(7, Vector4(float(lay.get("ground", 0.0)), float(lay.get("hold", 0)), 0.0, 0.0))
	# 다듬는 세기: x 밝기 차 허용, y 법선, z 평면에서 벗어난 거리, w 밝기 차의 바닥
	tr.option(8, Vector4(4.0, 24.0, 1.2, 0.03))
	tr.option(9, Vector4(6.0, 6.0, 2.5, 0.10))
	tr.option(10, Vector4(3.0, 30.0, 1.5, 0.05))
	tr.option(11, Vector4(5.0, 0.0, 120.0, 0.06))
