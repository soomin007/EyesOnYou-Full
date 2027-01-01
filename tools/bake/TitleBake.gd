extends Node

# 타이틀의 그림을 굽는 하니스. tools/bake/title.py 가 숨은 데스크톱에서 forward_plus(vulkan)로 띄운다. 직접 띄우지 않는다.
# BAKE_JOB(JSON)의 shots 에 그림이 하나씩 적혀 있다: name, eye(x, y), box(x, y, 너비, 높이), scale, spp, see(보일 층), lights(빛 묶음), fog, fog_lights, open(열어 둘 문)
# 막의 그림도 이것으로 굽는다(tools/bake/acts.py). 그때는 scene 에 장면 파일을, set 에 장면을 짓기 전에 고쳐 둘 값을 적는다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const TitleTracer: GDScript = preload("res://tools/bake/TitleTracer.gd")

var _tr: RefCounted = null
var _scene: RefCounted = null
var _data: Dictionary = {}
var _made: String = ""            # 지금 지어 둔 장면
var _worn: String = ""            # 격자에 담아 둔 몸

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	_go.call_deferred()

# 스크립트 오류로 _run 이 도중에 끊겨도 창이 남아 있지 않게 여기서 끝낸다
func _go() -> void:
	get_tree().quit(0 if _run() else 1)

func _run() -> bool:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("BAKE_JOB")))
	var t0: int = Time.get_ticks_msec()
	_tr = _tracer()
	if not _tr.open():
		print("[BAKE] FAIL 셰이더를 만들지 못했다")
		return false
	print("[BAKE] 셰이더 %d ms" % (Time.get_ticks_msec() - t0))
	for e in job["shots"]:
		if not _shoot(e, job):
			return false
	print("[BAKE] DONE")
	return true

# 쓸 추적기. 겉면을 펼쳐 굽는 하니스(SkinBake.gd)는 다른 것을 쓴다
func _tracer() -> RefCounted:
	return TitleTracer.new()

func _build(e: Dictionary, job: Dictionary) -> bool:
	var want: Dictionary = {"open": int(e.get("open", -1))}
	want.merge(e.get("set", {}), true)
	if JSON.stringify(want) == _made:
		return true
	var path: String = str(job.get("scene", "res://tools/bake/TitleScene.gd"))
	var make: GDScript = load(path)
	if make == null or not make.can_instantiate():
		print("[BAKE] FAIL %s 를 읽지 못했다" % path)
		return false
	var kit: RefCounted = Kit.new()
	kit.load_glyphs(str(job["glyphs"]), {})
	_scene = make.new()
	for n in want:
		_scene.set(str(n), int(want[n]))
	_scene.build(kit)
	_data = kit.pack(false)
	var body: String = var_to_str([_scene.body_half, _scene.body])
	if body != _worn and not _tr.fill(_scene.body_half, _scene.body, minf(1.0, _scene.size_ / 3.62)):
		print("[BAKE] FAIL 요원의 몸을 격자에 담지 못했다")
		return false
	_worn = body
	_made = JSON.stringify(want)
	_tr.load_scene(_data["prims"], _data["nodes"], _data["lamps"], _data["marks"], kit.glyphs)
	# 도형은 처음에 모두 보이는 것으로 적혀 있다. 한 번 다 고른 것으로 해 두어야 다음에 고른 층만 남는다
	var all: PackedInt32Array = PackedInt32Array()
	for i in int(_data["n"]):
		all.append(i)
	_tr.show(all)
	for i in kit.sky.size():
		_tr.option(20 + i, kit.sky[i])
	print("[BAKE] 도형 %d, 빛 %d, 얼룩 %d" % [_data["n"], _data["n_lamp"], _data["n_mark"]])
	return true

func _shoot(e: Dictionary, job: Dictionary) -> bool:
	if not _build(e, job):
		return false
	var t0: int = Time.get_ticks_msec()
	var ids: PackedInt32Array = PackedInt32Array()
	var slot: PackedInt32Array = _data["slot"]
	for n in e["see"]:
		if not _scene.layers.has(n):
			print("[BAKE] FAIL 없는 층: ", n)
			return false
		for i in (_scene.layers[n] as PackedInt32Array):
			ids.append(slot[i])
	_tr.show(ids)
	var eye := Vector2(e["eye"][0], e["eye"][1])
	var box := Rect2(e["box"][0], e["box"][1], e["box"][2], e["box"][3])
	var scale: float = float(e["scale"]) * float(job["res"])
	var amb: Array = e.get("amb", [0.0030, 0.0046, 0.0074, 0.05])
	_tr.option(0, Vector4(eye.y, float(e.get("dist", Kit.EYE_D)), eye.x, 0.0 if bool(e.get("level", false)) else 1.0))      # level 이면 줄마다 바로 앞에서 본다. 옆으로 이어 붙일 그림(LoadScene.gd)에 쓴다
	_tr.option(1, Vector4(0.0, 0.0, 0.0, float(e.get("near", 1200.0))))
	_tr.option(2, Vector4(float(int(_data["n_lamp"])), float(Kit.SEE), float(Kit.SOLID), float(int(e["lights"]))))
	_tr.option(3, Vector4(float(e.get("fog", 0.0)), 0.42, float(int(e.get("fog_lights", 0))), float(e.get("far", 9000.0))))
	_tr.option(4, Vector4(amb[0], amb[1], amb[2], amb[3]))
	_tr.option(5, Vector4(0.90, 0.95, 1.0, 0.0))
	var room: Array = e.get("room", [240.0, 1400.0, 0.0, 0.5])      # 안개가 짙어지기 시작하는 깊이, 다 짙어지는 깊이, 앞쪽의 비율, 얼룩의 세기
	_tr.option(6, Vector4(room[0], room[1], room[2], room[3]))
	_tr.option(7, Vector4(0.0, 0.0, 3.0, 0.0))
	_tr.option(8, Vector4(4.0, 24.0, 1.2, 0.03))
	_tr.option(9, Vector4(6.0, 6.0, 2.5, 0.10))
	_tr.option(10, Vector4(3.0, 30.0, 1.5, 0.05))
	_tr.option(11, Vector4(5.0, 0.0, 120.0, 0.06))
	_tr.option(12, Vector4.ZERO)
	_tr.option(17, Vector4.ZERO)
	var size := Vector2i((box.size * scale).round())
	var clean: Array = e.get("clean", [[0, 2], [1, 5], [2, 3], [3, 5]])
	var spp: int = maxi(1, int(round(float(e.get("spp", 64)) * float(job["spp"]))))
	# air 는 안개에 번진 빛만 모은 그림이다. 아무것도 맞지 않은 하늘 자리에도 빛이 담긴다
	var got: Array = _tr.shoot(box.position, size, scale, 0.0, spp, TitleTracer.BEAM if bool(e.get("air", false)) else TitleTracer.TRUTH, clean)
	for i in got.size():
		var f: FileAccess = FileAccess.open("%s/%s_%s.bin" % [job["out"], e["name"], ["color", "base", "shape"][i]], FileAccess.WRITE)
		f.store_buffer((got[i] as Image).get_data())
		f.close()
	var g: FileAccess = FileAccess.open("%s/%s.json" % [job["out"], e["name"]], FileAccess.WRITE)
	g.store_string(JSON.stringify({"x": box.position.x, "y": box.position.y, "w": size.x, "h": size.y, "scale": scale}))
	g.close()
	print("[BAKE] %-10s %dx%d, 표본 %d, %d ms (가장 긴 조각 %d ms)" % [e["name"], size.x, size.y, spp, Time.get_ticks_msec() - t0, int(_tr.worst_ms)])
	return true
