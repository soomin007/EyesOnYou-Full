extends Node

# 방마다 무엇이 게임 면(z 0) 앞뒤의 어디까지 나와 있는지를 도형째로 적는다. 굽지 않으므로 창도 그래픽 카드도 쓰지 않는다.
# 셈과 표는 tools/bake/stance.py 가 한다. 이 장면도 거기서 부른다.
#   STANCE_JOB 에 적힌 JSON: {"rooms": [방 이름들], "out": 폴더}
# 방 하나에 파일 하나(<방>.json)가 나온다. prims 의 한 줄은 [도형, 재질, 자리, 움직이는 것의 이름, 덩어리 번호, 감춘 것인가, x0, y0, z0, x1, y1, z1, 기울었는가, 장치(Devices.place)인가,
# 앞 끝을 내기 전의 z0, z1, 그림의 깊이를 손으로 정했으면(card) 내기 전과 뒤의 그 깊이] 이다. marks 의 한 줄은 앞 끝을 내면서 제 면을 잃은 얼룩과 글자의 [종류, x, y, 전의 z, 뒤의 z] 이다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Sill: GDScript = preload("res://tools/bake/Sill.gd")

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	_run.call_deferred()

func _run() -> void:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("STANCE_JOB")))
	for e in job["rooms"]:
		var name_: String = str(e)
		var plan_of: GDScript = load("res://tools/bake/rooms/%s.gd" % name_)
		if plan_of == null or not plan_of.can_instantiate():
			print("[STANCE] FAIL %s 의 방 파일을 읽지 못했다" % name_)
			continue
		var home: Array = RoomMark.room_of(name_)
		var map: Dictionary = {} if home.is_empty() else MapData.room(str(home[0]), int(home[1]))
		var kit: RefCounted = Kit.new()
		var room: RefCounted = plan_of.new()
		var set_: Dictionary = room.setting()
		kit.view = set_["view"]
		kit.path = Kit.path_of(map)
		if room.has_method("walks"):
			map = room.walks()
		room.build(kit)
		var was: Array = kit._p.map(func(e: Dictionary) -> AABB: return kit._bounds(e))
		var deep: Array = kit._p.map(func(e: Dictionary) -> float: return float(e["z"]))
		var on: Array = kit._k.map(func(m: Dictionary) -> Array: return [(m["at"] as Vector3).z, _under(kit, m, was)])
		var sill: RefCounted = Sill.new()
		if OS.get_environment("BAKE_SILL") != "0":      # 방 파일이 지은 그대로를 재려면 0 을 준다
			sill.run(kit, room, map)
		for line in sill.notes:
			print("[STANCE] %s %s" % [name_, line])
		var rows: Array = []
		var lost: Array = []
		var now: Array = kit._p.map(func(e: Dictionary) -> AABB: return kit._bounds(e))
		for i in kit._k.size():
			var m: Dictionary = kit._k[i]
			var spot: Vector3 = m["at"]
			var held: Array = _under(kit, m, now)
			if (on[i][1] as Array).any(func(j: int) -> bool: return not held.has(j)):
				lost.append([int(m["kind"]), snappedf(spot.x, 0.1), snappedf(spot.y, 0.1), snappedf(float(on[i][0]), 0.1), snappedf(spot.z, 0.1)])
		var placed: Array = kit.get_meta("placed", [[0, 0, 0, 0], [0, 0, 0, 0]])
		for i in kit._p.size():
			var d: Dictionary = kit._p[i]
			var b: AABB = now[i]
			var old: AABB = was[i]
			var own: int = int(d["own"])
			var card: bool = not is_nan(float(deep[i])) and (own < 0 or absf(float(deep[i]) - old.end.z) > 0.2)
			var q: Quaternion = d["q"]
			var turned: bool = false
			for axis in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
				var v: Vector3 = (q * (axis as Vector3)).abs()
				turned = turned or maxf(v.x, maxf(v.y, v.z)) < 0.999
			rows.append([int(d["s"]), int(d["m"]), str(d["zone"]), str(d["sprite"]), int(d["own"]), int(d["fold"]) == Kit.UNSEEN or not bool(d["shown"]),
				snappedf(b.position.x, 0.01), snappedf(b.position.y, 0.01), snappedf(b.position.z, 0.01), snappedf(b.end.x, 0.01), snappedf(b.end.y, 0.01), snappedf(b.end.z, 0.01), turned,
				i >= int(placed[0][0]) and i < int(placed[1][0]), snappedf(old.position.z, 0.01), snappedf(old.end.z, 0.01),
				snappedf(float(deep[i]), 0.01) if card else null, snappedf(float(d["z"]), 0.01) if card else null])
		var out: FileAccess = FileAccess.open("%s/%s.json" % [job["out"], name_], FileAccess.WRITE)
		out.store_string(JSON.stringify({"room": name_, "map": _map(map), "view": set_["view"], "rig": sill.rig(room.rig()), "prims": rows, "marks": lost}))
		out.close()
		print("[STANCE] %s 도형 %d" % [name_, rows.size()])
	print("[STANCE] DONE")
	get_tree().quit()

# 벽에 칠한 얼룩과 글자가 묻어 있는 도형의 번호들. 칠의 가운데에 있고 면이 가까운 것만 센다.
func _under(kit: RefCounted, m: Dictionary, boxes: Array) -> Array:
	var out: Array = []
	if int(m["plane"]) != Kit.F.WALL:
		return out
	var at: Vector3 = m["at"]
	for i in boxes.size():
		var b: AABB = boxes[i]
		if at.x > b.position.x and at.x < b.end.x and at.y > b.position.y and at.y < b.end.y and absf(b.end.z - at.z) < 8.0 and bool(kit._p[i]["shown"]) \
				and str(kit._p[i]["zone"]) == str(m["zone"]) and str(kit._p[i]["sprite"]) == str(m["sprite"]):
			out.append(i)
	return out

# 발이 놓이는 자리와 몸을 막는 자리만 추린다. 네모는 [x0, y0, x1, y1] 이다.
func _map(map: Dictionary) -> Dictionary:
	var world: Vector2 = map.get("world_size", Vector2(4400.0, 720.0))
	var gy: float = MapData.ground_y(map)
	var out: Dictionary = {"world": [world.x, world.y], "ground": gy, "platforms": [], "moving": [], "flights": map.get("flights", []).size(), "terraces": [], "hurdles": [], "ceilings": [], "covers": [],
		"spikes": [], "belts": [], "pits": map.get("pits", []).map(func(e: Vector2) -> Array: return [e.x, gy, e.y]), "niches": map.get("cover_niches", []), "niche_half": float(map.get("niche_half", 90.0))}
	for e in map.get("platforms", []):
		var d: Dictionary = e
		var p: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 220.0))
		out["platforms"].append([p.x - w * 0.5, p.y - 12.0, p.x + w * 0.5, p.y + 12.0])
	for e in map.get("moving_platforms", []):
		var d: Dictionary = e
		var a: Vector2 = d.get("from", Vector2.ZERO)
		var b: Vector2 = d.get("to", Vector2.ZERO)
		out["moving"].append([a.x, a.y, b.x, b.y, float(d.get("w", 160.0))])
	for r in MapData.terraces(map):
		out["terraces"].append([r.position.x, r.position.y, r.end.x, r.end.y])
	for e in map.get("hurdles", []):
		var d: Dictionary = e
		if not bool(d.get("floor", false)):
			out["hurdles"].append([float(d["x"]) - float(d.get("w", 50.0)) * 0.5, gy - float(d.get("h", 100.0)), float(d["x"]) + float(d.get("w", 50.0)) * 0.5, gy])
	for e in map.get("ceilings", []):
		var d: Dictionary = e
		out["ceilings"].append([float(d["x0"]), -400.0, float(d["x1"]), float(d["y"])])
	for e in map.get("destructible_covers", []):
		var d: Dictionary = e
		var p: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 96.0))
		out["covers"].append([p.x - w * 0.5, p.y - float(d.get("h", 72.0)), p.x + w * 0.5, p.y])
	for e in map.get("spikes", []):
		var d: Dictionary = e
		var w: float = float(d.get("w", 90.0))
		out["spikes"].append([float(d["x"]) - w * 0.5, float(d.get("y", gy - 6.0)) + 6.0, float(d["x"]) + w * 0.5])
	for e in map.get("conveyors", []):
		var d: Dictionary = e
		out["belts"].append([float(d["x1"]), float(d.get("y", gy)), float(d["x2"])])
	return out
