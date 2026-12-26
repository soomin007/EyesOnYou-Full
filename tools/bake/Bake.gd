extends Node

# 굽기 하니스. tools/bake/bake.py 가 숨은 데스크톱에서 forward_plus(vulkan)로 띄운다. 직접 띄우지 않는다.
# BAKE_JOB 에 적힌 JSON 을 읽어 방(tools/bake/rooms/<이름>.gd)을 짓고, 부품 상자(Kit)가 나눈 그림들을 구워 날것(.bin, 반 정밀도 실수 RGBA)으로 남긴다.
# 게임의 배치 자료(MapData)를 그대로 읽으므로 발판과 구덩이의 자리가 판정과 어긋나지 않는다.
#
# 할 일(job["do"])은 셋이다.
#   parts   앞면, 옆면, 빛줄기를 모두 굽는다. 게임에 들어가는 그림이다
#   truth   카메라 자리마다 한 자리에서 본 진짜 원근으로 한 번에 굽는다. 포갠 그림이 맞는지 견줄 정답이다
#   depth   카메라 자리마다 무엇이 어느 깊이에 보이는지만 적는다. 틈이나 겹침을 찾는 데 쓴다

const Tracer: GDScript = preload("res://tools/bake/Tracer.gd")
const StreetTracer: GDScript = preload("res://tools/bake/StreetTracer.gd")      # 야외와 지하의 재질을 쓰는 방
const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Sill: GDScript = preload("res://tools/bake/Sill.gd")

const SCREEN := Vector2(1280.0, 720.0)

# 방 파일의 setting() 에 적지 않은 것은 이 값으로 한다. 견본 방(freight_lift_0)의 값이다.
#   lights, fog_lights   물건을 비추는 빛 묶음과 안개를 비추는 빛 묶음(비트)
#   fog, fog_g           안개의 짙기와, 빛이 나아가는 쪽으로 쏠리는 정도
#   fog_tint, fog_room   안개의 색과, 안개가 짙어지는 모양(짙어지기 시작하는 깊이, 다 짙어지는 깊이, 앞쪽의 비율, 얼룩의 세기)
#   amb                  끝까지 튕긴 뒤 남는 빛(빨강, 초록, 파랑)과 안개에 고루 도는 빛
# again 은 적은 방에만 있다. 게임이 켜고 끄는 등이 있는 방에서, 그 등이 켜진 모습을 한 벌 더 굽는다(_again).
#   x        한 벌 더 구울 자리의 왼쪽 끝과 오른쪽 끝
#   lights   켜지는 등의 빛 묶음. 평소의 lights 에서는 빼 둔다
#   off      그때 꺼지는 등의 빛 묶음. 문이 풀리면 붉은 등이 꺼지고 초록 등이 켜지는 방에서 붉은 등을 적는다
#   scale    화질의 배율. 적지 않으면 1 이다
const PLAIN: Dictionary = {
	"lights": 0xFFFF, "fog_lights": 0xFFFF, "fog": 0.0006, "fog_g": 0.42, "fog_tint": Vector4(0.90, 0.95, 1.0, 0.0),
	"fog_room": Vector4(240.0, 900.0, 0.22, 0.7), "amb": Vector4(0.0030, 0.0031, 0.0034, 0.024),
}

var _job: Dictionary = {}
var _set: Dictionary = {}
var _lamps: int = 0
var _near: float = 90.0         # 정답을 구울 때 이보다 앞에 있는 것은 자른다. 앞쪽 실루엣(front)이 있거나 자리에 near 를 적은 방에서만 멀리 밀어 둔다
var _far: float = 9000.0        # 정답을 구울 때 광선이 닿는 거리. 방 파일의 자리 가운데 가장 먼 것을 따른다

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	_run.call_deferred()

func _run() -> void:
	_job = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("BAKE_JOB")))
	var t0: int = Time.get_ticks_msec()
	var kit: RefCounted = Kit.new()
	kit.load_glyphs(str(_job["glyphs"]), _job["glyph_table"])
	var plan_of: GDScript = load("res://tools/bake/rooms/%s.gd" % str(_job["room"]))
	if plan_of == null or not plan_of.can_instantiate():      # 방 파일에 잘못이 있으면 기다리지 않고 바로 끝낸다
		print("[BAKE] FAIL 방 파일을 읽지 못했다")
		get_tree().quit(1)
		return
	var room: RefCounted = plan_of.new()
	_set = PLAIN.merged(room.setting(), true)
	kit.view = _set["view"]
	var at: PackedStringArray = str(_job["room"]).rsplit("_", true, 1)
	kit.path = Kit.path_of(MapData.room("route_" + at[0], int(at[1])))
	var zones: Dictionary = room.zones()
	for name_ in zones:
		if (zones[name_] as Dictionary).has("together"):
			kit.loose[name_] = zones[name_]["together"]
		kit.dots[name_] = float((zones[name_] as Dictionary).get("scale", 2.0)) * float(_job["res"])
		_far = maxf(_far, float((zones[name_] as Dictionary).get("far", 0.0)))
		_near = maxf(_near, float((zones[name_] as Dictionary).get("near", 0.0)))      # 첫 광선은 z 90 에서 떠난다. 그보다 앞에 지은 것(길가의 도랑)을 보이려면 그 자리에 near 를 적는다
	if zones.has("front"):
		_near = 1200.0
	room.build(kit)
	var sill: RefCounted = Sill.new()
	if OS.get_environment("BAKE_SILL") != "0":      # 앞 끝을 내기 전의 틈과 모서리를 다시 잴 때만 0 으로 둔다
		sill.run(kit, room, MapData.room("route_" + at[0], int(at[1])))
	for line in sill.notes:
		print("[BAKE] " + str(line))
	var data: Dictionary = kit.pack()
	_lamps = int(data["n_lamp"])
	var parts: Array = _name(data["jobs"], zones)
	_lost(parts)
	if _set.has("again"):
		parts.append_array(_again(parts, _set["again"]))
	var still: PackedInt32Array = PackedInt32Array()
	for i in kit.still():
		still.append(int((data["slot"] as PackedInt32Array)[i]))
	for e in room.beams():
		parts.append(_beam(e, kit, _past(e, kit, data["slot"], still), float((room.rig() as Dictionary).get("ground", 600.0)) + 12.0))
	print("[BAKE] 도형 %d, 빛 %d, 얼룩 %d, 그림 %d장, 짓기 %d ms" % [data["n"], _lamps, data["n_mark"], parts.size(), Time.get_ticks_msec() - t0])
	var plan: Dictionary = {"eye_d": Kit.EYE_D, "eye_up": Kit.EYE_UP, "view": _set["view"], "rig": sill.rig(room.rig()), "spots": room.spots(), "parts": parts.map(_brief), "rest": [kit.rest.x, kit.rest.y]}
	if int(at[1]) < MapData.segment_count("route_" + at[0]):
		plan["lay"] = RoomMark.of(MapData.room("route_" + at[0], int(at[1])))      # 어떤 배치에 맞춰 지은 그림인가. pack 이 rooms/<방>.lay 에 적는다
	if kit.seats.size() > 1 or float(kit.seats[0][4]) != 1.0 or kit.level or not kit.lift.is_empty():      # 낮은 가로 방이 아니면 카메라가 어떻게 다니는지를 함께 적는다
		plan.merge({"seats": kit.seats, "level": kit.level, "lift": kit.lift})
	_write("%s/plan.json" % _job["out"], JSON.stringify(plan))
	if bool(_job.get("dry", false)):
		for e in parts:
			var j: Dictionary = e
			print("[BAKE] %-14s %s z %s, 도형 %d, 네모 %s" % [j["name"], j["kind"], str(j.get("z", j.get("knots", ""))), (j["see"] as PackedInt32Array).size(), str(j["box"])])
		print("[BAKE] DONE")
		get_tree().quit()
		return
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
	for what in _job["do"]:
		match str(what):
			"parts":
				_parts(tr, parts)
			"truth":
				tr.show(still)
				for i in (_job["cams"] as Array).size():
					_one_eye(tr, i, Tracer.TRUTH)
			"depth":
				tr.show(still)
				for i in (_job["cams"] as Array).size():
					_one_eye(tr, i, Tracer.DEPTH)
	print("[BAKE] DONE")
	get_tree().quit()

# 그림마다 이름과 자리의 설정을 붙인다. 이름은 bake.py 가 파일 이름으로 쓴다.
func _name(jobs: Array, zones: Dictionary) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for e in jobs:
		var j: Dictionary = e
		j.merge(zones.get(j["sprite"], {}) as Dictionary)      # 움직이는 것에 따로 적은 설정이 자리의 설정보다 앞선다
		j.merge(zones.get(j["zone"], {}) as Dictionary)
		var head: String = str(j["sprite"]) if str(j["sprite"]) != "" else str(j["zone"])
		head += "_%s" % (str(j["side"]) if j.has("side") else "z%d" % int(-float(j["z"])))
		seen[head] = int(seen.get(head, 0)) + 1
		# 멀리 있는 것은 작게 보이므로 그만큼 줄여 굽는다. 어느 깊이에서나 물건의 1px 에 드는 화소의 수가 같아진다.
		# 다만 0.4 배 밑으로는 줄이지 않는다. 하늘처럼 아주 먼 것은 화면을 가득 채우므로 더 줄이면 뭉개진다
		# 화면을 넓게 잡는 싸움터에서는 모든 것이 그 배율만큼 작게 보이므로 또 그만큼 줄인다
		var zoom: float = float((_set["view"] as Array)[4]) if (_set["view"] as Array).size() > 4 else 1.0
		j["scale"] = snappedf(float(j.get("scale", 2.0)) * zoom * maxf(0.4, 1.0 - Kit.par(float(j["z"]) if j.has("z") else float(j["knots"][0][1]))), 0.01)
		j["name"] = head if int(seen[head]) == 1 else "%s_%d" % [head, seen[head]]
		out.append(j)
	return out

# 첫 광선은 자리마다 정한 깊이(near)에서 떠나므로 그보다 앞에 놓인 그림은 통째로 비고, 걸친 그림은 앞이 잘린다. 어느 쪽이든 뒤가 비쳐 보인다.
# 물가의 둑과 앞으로 굽어 나온 천장에서 되풀이한 실수라 이름을 적어 알린다. 그 자리의 설정에 near 를 적으면 사라진다.
func _lost(parts: Array) -> void:
	var names: PackedStringArray = PackedStringArray()
	for e in parts:
		var j: Dictionary = e
		var z: float = float(j["z"]) if j.has("z") else -INF
		for n in j.get("knots", []):
			z = maxf(z, float(n[1]))
		if z > _first(j) + 1.0:
			names.append("%s(z %d)" % [j["name"], int(z)])
	if not names.is_empty():
		print("[BAKE] 첫 광선보다 앞에 있어 비거나 잘리는 그림 %d장: %s" % [names.size(), ", ".join(names.slice(0, 16))])

# 첫 광선이 떠나는 깊이
func _first(j: Dictionary) -> float:
	return float(j.get("near", 1200.0 if str(j.get("zone", "")) == "front" else 90.0))

# 켜지는 등에 비친 모습을 한 벌 더 굽는다. 게임은 이것을 평소의 그림 위에 얹고, 켜진 등에 가까운 만큼만 보이게 한다(assets/shaders/baked.gdshader 의 LIT).
# 그래서 다 켜지면 셈으로 흉내 낸 빛이 아니라 정말 그 등들로 비춘 그림이 나온다. 움직이는 것은 여기저기로 다니므로 두 벌로 굽지 않는다.
# 자리 설정에 lit 을 적은 것(켜진 등의 유리)은 켜졌을 때의 그림에만 있으므로 여기서 다시 뜨지 않는다. how 에 zones 를 적으면 그 자리들만 다시 뜬다.
# never 는 자리마다 켜졌을 때도 받지 않는 빛 묶음이다. 빛을 받은 탑이 마당으로 되비추는 빛은 탑 자신에게 들지 않는다.
func _again(parts: Array, how: Dictionary) -> Array:
	var span: Array = how["x"]
	var out: Array = []
	for e in parts:
		var j: Dictionary = e
		if str(j["sprite"]) != "" or bool(j.get("lit", false)) or (how.has("zones") and not (how["zones"] as Array).has(str(j["zone"]))):
			continue
		var box: Rect2 = j["box"]
		if int(j.get("axis", 1)) == 0:                 # 옆을 보는 면. 깊이를 따라 접혀 있으므로 자르지 않고 통째로 굽는다
			var some: bool = false
			for n in j["knots"]:
				some = some or (float(n[0]) > float(span[0]) and float(n[0]) < float(span[1]))
			if not some:
				continue
		else:
			var seat: float = (j["eye"] as Vector2).x      # 그림의 네모는 그 그림을 구울 때의 눈에서 잰 자리다. 넓은 면은 저마다 눈이 다르다
			var q: Array = [Kit.par(float(j["z"]))] if j.has("z") else (j["knots"] as Array).map(func(n: Array) -> float: return Kit.par(float(n[1])))
			var lo: float = INF
			var hi: float = -INF
			for v in q:
				lo = minf(lo, lerpf(float(span[0]), seat, float(v)))
				hi = maxf(hi, lerpf(float(span[1]), seat, float(v)))
			box = box.intersection(Rect2(lo, box.position.y, hi - lo, box.size.y))
			if box.size.x < 2.0:
				continue
		var two: Dictionary = j.duplicate()
		two["name"] = "%s__on" % j["name"]
		two["twin"] = j["name"]
		two["box"] = box
		two["scale"] = snappedf(float(j["scale"]) * float(how.get("scale", 1.0)), 0.01)
		two["lights"] = (int(j.get("lights", _set["lights"])) | int(how["lights"])) & ~int(how.get("off", 0)) & ~int((how.get("never", {}) as Dictionary).get(str(j["zone"]), 0))
		out.append(two)
	return out

# 빛줄기를 구울 때 첫 광선이 보는 것. behind 를 적은 빛줄기는 그 깊이보다 앞에 있는 것을 보지 않는다. 앞의 것은 어차피 빛줄기 위에 다시 그려지는데,
# 빛줄기 속에 그 자리가 파여 있으면 카메라가 움직일 때 어두운 허깨비가 따로 미끄러진다. 숲이나 창살 너머에서 비치는 안개에 쓴다. 그늘은 그대로 드리운다.
func _past(e: Dictionary, kit: RefCounted, slot: PackedInt32Array, still: PackedInt32Array) -> PackedInt32Array:
	if not e.has("behind"):
		return still
	var out := PackedInt32Array()
	for i in kit.still():
		if (kit._bounds(kit._p[i]) as AABB).position.z < float(e["behind"]):
			out.append(slot[int(i)])
	return out

# 등 하나의 빛줄기. 등에서 겨눈 자리까지 내려가며 깊이가 바뀌므로 그 비스듬한 면에 놓는다. 그래야 카메라가 움직여도 빛줄기의 끝이 빛 웅덩이를 따라간다.
# from 과 to 는 등과 겨눈 자리, wide 는 빛이 퍼지는 각도의 반(도)이다. eye 는 구울 때 눈이 있는 x 다. 방의 처음 화면에서 먼 곳에 비스듬히 떨어지는 굵은 빛줄기는 그 앞의 x 를 적어야 어긋나지 않는다. behind 는 위의 _past 에 적었다. soft 는 그림의 테두리에서 빛을 지워 가는 길이 [위, 아래, 양옆]이고, 등 없이 번진 안개처럼 상자보다 넓게 퍼지는 빛에 길게 적는다. floor 는 빛줄기를 자를 높이다. 적지 않으면 바닥 조금 밑이다.
# scale 은 화질이다. 적지 않으면 0.5 인데, 지름이 15px 쯤인 벽등의 번진 빛은 그 화질에서 네모나 보이므로 0.9 로 적는다.
# fog 는 이 빛줄기에만 쓸 안개의 짙기다. 가는 빛줄기는 방의 안개로는 보이지 않으므로 짙게 적는다.
# stop 은 이보다 먼 데의 공기를 세지 않는 깊이다. 바깥의 등이 창이나 루버로 들어오는 방에서 벽의 깊이를 적는다. 적지 않으면 구멍 너머의 공기까지 함께 빛나 바깥이 뿌옇게 덮인다.
# near 는 이보다 가까운 데의 공기를 세지 않는 깊이다. stop 과 함께 적어 얇은 한 겹만 남기면, 유리에 비스듬히 비친 등처럼 면에 붙은 가는 줄이 된다.
func _beam(e: Dictionary, kit: RefCounted, still: PackedInt32Array, low: float) -> Dictionary:
	var a: Vector3 = e["from"]
	var b: Vector3 = e["to"]
	var eye := Vector2(float(e.get("eye", kit.rest.x)), kit.abreast(a.y, b.y))
	var out: Dictionary = {"name": "beam_%s" % e["name"], "kind": "beam", "zone": "beam", "sprite": "", "eye": eye, "see": still, "rects": [], "scale": float(e.get("scale", 0.5)), "spp": 128,
		"fog_lights": e["fog_lights"], "order": e["order"], "axis": 1, "knots": [[a.y, a.z], [b.y, b.z]]}
	if kit.level:
		out["one"] = true
	if e.has("soft"):
		out["soft"] = e["soft"]
	out["lift"] = kit.lift
	if e.has("stop"):
		out["far"] = Kit.EYE_D - float(e["stop"])
	if e.has("near"):
		out["near"] = float(e["near"])
	if e.has("fog"):
		out["fog"] = float(e["fog"])
	if e.has("lit"):                                   # 켜고 끄는 등의 빛줄기
		out["lit"] = e["lit"]
	var box := Rect2(Kit.spot(a, eye), Vector2.ZERO)
	var q0: float = minf(Kit.par(a.z), Kit.par(b.z))
	var q1: float = maxf(Kit.par(a.z), Kit.par(b.z))
	for i in 13:
		var s: float = 1.1 * float(i) / 12.0
		var v: Vector3 = a.lerp(b, s)
		var r: float = (b - a).length() * s * tan(deg_to_rad(float(e["wide"]) * 1.12)) + 14.0
		for d in [Vector3(-r, 0.0, 0.0), Vector3(r, 0.0, 0.0), Vector3(0.0, -minf(r, 40.0), 0.0), Vector3(0.0, minf(r, 40.0), 0.0)]:
			box = box.expand(Kit.spot(v + (d as Vector3), eye))
	low = float(e.get("floor", low))
	box.end.y = minf(box.end.y, low if kit.lift.is_empty() else Kit.spot(Vector3(0.0, low, b.z), eye).y)
	out["box"] = kit.reach(eye, q0, q1).intersection(box)
	return out

# plan.json 에 적을 만큼만 추린다.
func _brief(e: Dictionary) -> Dictionary:
	var eye: Vector2 = e["eye"]
	var out: Dictionary = {"name": e["name"], "kind": e["kind"], "zone": e["zone"], "sprite": e["sprite"], "eye": [eye.x, eye.y]}
	for key in ["z", "side", "look", "axis", "knots", "sees", "span", "own", "order", "soft", "lit", "twin"]:
		if e.has(key):
			out[key] = e[key]
	if e["kind"] == "card":
		out["solids"] = e.get("solids", [])
	return out

func _parts(tr: RefCounted, parts: Array) -> void:
	var only: Array = _job["only"]
	var crop: Array = _job["crop"]
	var spent: int = 0
	var made: int = 0
	var points: float = 0.0
	for e in parts:
		var j: Dictionary = e
		if not only.is_empty() and not _wanted(j, only):
			continue
		var box: Rect2 = j["box"]
		if crop.size() == 4:
			box = box.intersection(Rect2(crop[0], crop[1], crop[2], crop[3]))
		if box.size.x < 1.0 or box.size.y < 1.0:
			continue
		var scale: float = float(j.get("scale", 2.0)) * float(_job["res"])
		var size := Vector2i(int(ceilf(box.size.x * scale)), int(ceilf(box.size.y * scale)))
		var spp: int = maxi(1, int(round(float(j.get("spp", 64)) * float(_job["spp"]))))
		var beam: bool = str(j["kind"]) == "beam"
		_options(tr, j)
		tr.show(j["see"])
		var t0: int = Time.get_ticks_msec()
		var clean: Array = j.get("clean", [[0, 2], [1, 5], [2, 3], [3, 5]]) if bool(_job.get("clean", true)) else []      # 잡음이 없는 먼 풍경은 자리 설정에서 비운다
		var got: Array = tr.shoot(box.position, size, scale, Kit.par(float(j.get("z", 0.0))), spp, Tracer.BEAM if beam else Tracer.COLOR, clean, j.get("rects", []))
		_save(str(j["name"]), got, ["color", "base", "shape"], {"x": box.position.x, "y": box.position.y, "w": size.x, "h": size.y, "scale": scale})
		made += 1
		points += float(size.x) * float(size.y)
		spent += Time.get_ticks_msec() - t0
	print("[BAKE] 그림 %d장, %.1f M 화소, %d ms (그래픽 카드 %d ms, 가장 긴 조각 %d ms)" % [made, points / 1e6, spent, int(tr.busy_ms), int(tr.worst_ms)])

func _wanted(j: Dictionary, only: Array) -> bool:
	for e in only:
		if str(j["name"]) == str(e) or str(j["zone"]) == str(e) or str(j["sprite"]) == str(e) or (str(e).ends_with("*") and str(j["name"]).begins_with(str(e).trim_suffix("*"))):
			return true
	return false

# 카메라 한 자리에서 본 그대로
func _one_eye(tr: RefCounted, i: int, mode: int) -> void:
	var c: Array = (_job["cams"] as Array)[i]
	var cam := Vector2(float(c[0]), float(c[1]))
	var zoom: float = float(c[2])
	var scale: float = (float(_job["cam_scale"]) if mode == Tracer.TRUTH else float(_job["depth_scale"])) * zoom
	var j: Dictionary = {"eye": cam - Vector2(0.0, Kit.EYE_UP), "one": true, "far": _far, "near": _near}
	_options(tr, j)
	var at: Vector2 = cam - SCREEN * 0.5 / zoom
	var size := Vector2i((SCREEN / zoom * scale).round())
	var clean: Array = [[0, 2], [1, 5], [2, 3], [3, 5]] if mode == Tracer.TRUTH else []
	var spp: int = maxi(1, int(round(64.0 * float(_job["spp"])))) if mode == Tracer.TRUTH else 1
	var got: Array = tr.shoot(at, size, scale, 0.0, spp, mode, clean)
	var head: String = "truth_%d" % i if mode == Tracer.TRUTH else "depth_%d" % i
	_save(head, got, ["color", "base", "shape"], {"x": at.x, "y": at.y, "w": size.x, "h": size.y, "scale": scale, "cam": [cam.x, cam.y, zoom]})

func _save(head: String, got: Array, tags: Array, meta: Dictionary) -> void:
	for i in got.size():
		var f: FileAccess = FileAccess.open("%s/%s_%s.bin" % [_job["out"], head, tags[i]], FileAccess.WRITE)
		f.store_buffer((got[i] as Image).get_data())
		f.close()
	_write("%s/%s.json" % [_job["out"], head], JSON.stringify(meta))

func _write(path: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

# 셰이더의 설정 칸(gl/base.comp 의 opt)을 채운다.
func _options(tr: RefCounted, j: Dictionary) -> void:
	var o: Dictionary = _set
	var eye: Vector2 = j["eye"]
	var one: bool = bool(j.get("one", false)) or int(j.get("axis", 1)) == 0      # 옆면은 한 자리에서, 앞면과 누운 면은 가로로 나란히 본다
	var lift: Array = j.get("lift", [])
	var along: int = int(j.get("axis", 1))
	tr.option(0, Vector4(eye.y, Kit.EYE_D, eye.x, 1.0 if one else 0.0))
	tr.option(1, Vector4(float(j.get("z", 0.0)), float(j.get("lens", 0.0)), float(j.get("focus", 0.0)), _first(j)))
	var also: int = int(j.get("cast", Kit.MOVER)) if str(j.get("sprite", "")) != "" else 0      # 움직이는 것끼리는 그림자를 주고받는다. 한자리에 겹쳐 지은 것(부서져 가는 단계들)은 kind 와 cast 에 저마다의 비트를 적어 서로 보지 못하게 한다
	tr.option(2, Vector4(float(_lamps), float(Kit.SEE), float(Kit.SOLID | also), float(j.get("lights", o["lights"]))))
	# 안개는 자리마다 따로 적을 수 있다. 아주 먼 자리는 방의 값으로는 안개에 다 묻힌다
	tr.option(3, Vector4(float(j.get("fog", o["fog"])), o["fog_g"], float(j.get("fog_lights", o["fog_lights"])), float(j.get("far", 6000.0))))
	tr.option(4, j.get("amb", o["amb"]))
	tr.option(5, j.get("fog_tint", o["fog_tint"]))
	tr.option(6, j.get("fog_room", o["fog_room"]))
	var planes: Array = j.get("planes", [])
	var rows: Array = []
	if (not one or not lift.is_empty()) and j.has("knots"):
		for e in j["knots"]:
			var z: float = float(e[1])
			rows.append(Vector2(Kit.spot(Vector3(float(e[0]), float(e[0]), z), eye)[along], Kit.par(z)))
		rows.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	tr.option(7, Vector4(float(rows.size()) * (-1.0 if along == 0 else 1.0), float(planes.size()), float(j.get("tol", 3.0)), 0.0))
	tr.option(12, Vector4.ZERO if lift.is_empty() else Vector4(lift[0], lift[1], lift[2], lift[3]))
	var ends: Array = j.get("ends", [])
	tr.option(17, Vector4.ZERO if ends.is_empty() else Vector4(ends[0], ends[1], 1.0, 0.0))
	for i in 4:
		tr.option(13 + i, planes[i] if i < planes.size() else Vector4.ZERO)
		var a: Vector2 = rows[i * 2] if i * 2 < rows.size() else Vector2.ZERO
		var b: Vector2 = rows[i * 2 + 1] if i * 2 + 1 < rows.size() else Vector2.ZERO
		tr.option(24 + i, Vector4(a.x, a.y, b.x, b.y))
	# 다듬는 세기: x 밝기 차 허용, y 법선, z 평면에서 벗어난 거리, w 밝기 차의 바닥
	tr.option(8, Vector4(4.0, 24.0, 1.2, 0.03))
	tr.option(9, Vector4(6.0, 6.0, 2.5, 0.10))
	tr.option(10, Vector4(3.0, 30.0, 1.5, 0.05))
	tr.option(11, Vector4(5.0, 0.0, 120.0, 0.06))
