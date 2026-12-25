extends Node

# 방마다 무엇이 게임 면(z 0) 앞뒤의 어디까지 나와 있는지를 도형째로 적는다. 굽지 않으므로 창도 그래픽 카드도 쓰지 않는다.
# 셈과 표는 tools/bake/stance.py 가 한다. 이 장면도 거기서 부른다.
#   STANCE_JOB 에 적힌 JSON: {"rooms": [방 이름들], "out": 폴더}
# 방 하나에 파일 하나(<방>.json)가 나온다. prims 의 한 줄은 [도형, 재질, 자리, 움직이는 것의 이름, 덩어리 번호, 감춘 것인가, x0, y0, z0, x1, y1, z1, 기울었는가, 장치(Devices.place)인가] 이다.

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
		var at: PackedStringArray = name_.rsplit("_", true, 1)
		var map: Dictionary = MapData.room("route_" + at[0], int(at[1]))
		var kit: RefCounted = Kit.new()
		var room: RefCounted = plan_of.new()
		var set_: Dictionary = room.setting()
		kit.view = set_["view"]
		kit.path = Kit.path_of(map)
		if room.has_method("walks"):
			map = room.walks()
		room.build(kit)
		var sill: RefCounted = Sill.new()
		if OS.get_environment("BAKE_SILL") != "0":      # 방 파일이 지은 그대로를 재려면 0 을 준다
			sill.run(kit, room, map)
		for line in sill.notes:
			print("[STANCE] %s %s" % [name_, line])
		var rows: Array = []
		var placed: Array = kit.get_meta("placed", [[0, 0, 0, 0], [0, 0, 0, 0]])
		for i in kit._p.size():
			var d: Dictionary = kit._p[i]
			var b: AABB = kit._bounds(d)
			var q: Quaternion = d["q"]
			var turned: bool = false
			for axis in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
				var v: Vector3 = (q * (axis as Vector3)).abs()
				turned = turned or maxf(v.x, maxf(v.y, v.z)) < 0.999
			rows.append([int(d["s"]), int(d["m"]), str(d["zone"]), str(d["sprite"]), int(d["own"]), int(d["fold"]) == Kit.UNSEEN or not bool(d["shown"]),
				snappedf(b.position.x, 0.01), snappedf(b.position.y, 0.01), snappedf(b.position.z, 0.01), snappedf(b.end.x, 0.01), snappedf(b.end.y, 0.01), snappedf(b.end.z, 0.01), turned,
				i >= int(placed[0][0]) and i < int(placed[1][0])])
		var out: FileAccess = FileAccess.open("%s/%s.json" % [job["out"], name_], FileAccess.WRITE)
		out.store_string(JSON.stringify({"room": name_, "map": _map(map), "view": set_["view"], "rig": sill.rig(room.rig()), "prims": rows}))
		out.close()
		print("[STANCE] %s 도형 %d" % [name_, rows.size()])
	print("[STANCE] DONE")
	get_tree().quit()

# 발이 놓이는 자리와 몸을 막는 자리만 추린다. 네모는 [x0, y0, x1, y1] 이다.
func _map(map: Dictionary) -> Dictionary:
	var world: Vector2 = map.get("world_size", Vector2(4400.0, 720.0))
	var gy: float = MapData.ground_y(map)
	var out: Dictionary = {"world": [world.x, world.y], "ground": gy, "platforms": [], "moving": [], "flights": map.get("flights", []).size(), "terraces": [], "hurdles": [], "ceilings": [], "covers": [],
		"spikes": [], "belts": [], "niches": map.get("cover_niches", []), "niche_half": float(map.get("niche_half", 90.0))}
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
