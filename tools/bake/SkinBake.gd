extends "res://tools/bake/TitleBake.gd"

# 겉면을 펼쳐서 굽는 하니스. tools/bake/shroud.py 의 skin 이 띄운다(acts.SKIN_ARGS). 그림의 목록은 TitleBake 와 같고 두 가지를 더 안다.
#   skin  장면의 cage(이름)이 주는 격자를 따라 겉면을 굽는다. w, h 가 화소 수다(배율이 1일 때). with 는 함께 보일 층이다
#   form  장면의 form() 이 주는 형태를 <name>.json 에 그대로 적는다. 게임의 메시가 여기서 나온다

const SkinTracer: GDScript = preload("res://tools/bake/SkinTracer.gd")

func _tracer() -> RefCounted:
	return SkinTracer.new()

func _shoot(e: Dictionary, job: Dictionary) -> bool:
	if e.has("form"):
		if not _build(e, job):
			return false
		var f: FileAccess = FileAccess.open("%s/%s.json" % [job["out"], e["name"]], FileAccess.WRITE)
		f.store_string(JSON.stringify(_scene.form()))
		f.close()
		print("[BAKE] %-10s 형태" % e["name"])
		return true
	if not e.has("skin"):
		return super(e, job)
	if not _build(e, job):
		return false
	var c: Dictionary = _scene.cage(str(e["skin"]))
	if c.is_empty():
		print("[BAKE] FAIL 없는 겉면: ", e["skin"])
		return false
	var size := Vector2(e["w"], e["h"])
	_tr.cage(int(c["nu"]), c["from"], c["way"], size)
	var one: Dictionary = e.duplicate()
	one.merge({"eye": [0.0, 0.0], "box": [0.0, 0.0, size.x, size.y], "scale": 1.0, "see": (c["see"] as Array) + (e.get("with", []) as Array), "far": c["far"], "clean": []}, true)
	var ok: bool = super(one, job)
	_tr.no_cage()
	return ok
