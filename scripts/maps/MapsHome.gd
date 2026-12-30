class_name MapsHome

# 되짚어 나가는 길. 드라이브를 어떻게 할지 고른 다음에는 이번 판에 지나온 방을 거꾸로 지나간다(docs/design/escapes.md).
# 방을 새로 짓지 않는다. 배치와 그림은 그 방의 것을 그대로 쓰고("look"), 오른쪽 문에서 나와 왼쪽 끝의 문으로 나간다.
# 그 방에서 빼앗은 장치는 하늘빛인 채로 남아 요원을 돕는다. 끊기로 한 종류이면 멎어 있다("ours", scripts/cut/CutRoom.gd).

# 되짚을 수 있는 방. 막마다 그 판에서 가장 나중에 지난 것을 고른다. 오른쪽 문에서 왼쪽 끝까지 걸리는 것 없이 뛸 수 있는 방만 적는다.
#   seg   그 라우트의 몇 번째 방인가
#   door  왼쪽 끝에 여는 문의 x
#   far   여기에서 시작한다. 적지 않으면 그 방의 출구 앞이다. 긴 방은 가운데에서 시작한다
#   lob   유탄병이 설 자리. 적지 않으면 0.76 이다. 차가 늘어선 방에서는 머리 위가 트인 데가 따로 있다
const LATE: Dictionary = {          # 막 4와 막 5
	"route_car_cover": {"seg": 1, "door": 128.0, "far": 3060.0, "lob": 0.54},
	"route_relay_station": {"seg": 2, "door": 128.0},
	"route_scanner_sweep": {"seg": 0, "door": 150.0, "far": 3420.0},
}
const MID: Dictionary = {           # 막 3
	"route_server_hall": {"seg": 0, "door": 128.0, "far": 2480.0},
	"route_control_corridor": {"seg": 2, "door": 128.0, "far": 2740.0},
}
# 방 자료에서 그대로 가져오는 것. 나머지는 탈출하는 판의 것을 새로 적는다.
const KEEP: Array[String] = ["world_type", "world_size", "ground_y", "camera_mode", "platforms", "hurdles", "ceilings", "destructible_covers"]

# 이번 판에 지난 방 둘. 앞의 것이 드라이브에서 가깝다. 막 3에서 고를 방이 없으면 막 4에서 하나 더 고르고, 그것도 없으면 정해 둔 방이다.
static func passed() -> Array[String]:
	var late: Array[String] = _been(LATE)
	var mid: Array[String] = _been(MID)
	var out: Array[String] = [late[0] if not late.is_empty() else "route_relay_station"]
	if not mid.is_empty():
		out.append(mid[0])
	else:
		out.append(late[1] if late.size() > 1 else "route_server_hall")
	return out

static func _been(of: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for i in range(GameState.route_history.size() - 1, -1, -1):
		var rid: String = str(GameState.route_history[i])
		if of.has(rid) and not out.has(rid):
			out.append(rid)
	return out

# 지나온 방을 뒤집어 준다. more 는 이 판에서만 있는 것(적, 말, 보상)이다.
static func back(rid: String, more: Dictionary) -> Dictionary:
	var how: Dictionary = LATE.get(rid, MID.get(rid, {}))
	return turn(rid, int(how["seg"]), float(how["door"]), float(how.get("far", 0.0)), more)

static func turn(rid: String, seg: int, door: float, far: float, more: Dictionary) -> Dictionary:
	var raw: Dictionary = MapData._layout_raw(rid)
	var from: Dictionary = (raw.get("segments", [raw]) as Array)[seg]
	var out: Dictionary = {"goal_type": "POSITION", "elite_chance": 0.0, "no_spike_fallback": true, "spikes": [], "platforms": [], "enemies": {},
		"devices": ["link", "still", "hazard", "weight"], "rewards": {"xp_orbs": [], "hp_pickups": []}}
	for k in KEEP:
		if from.has(k):
			out[k] = from[k]
	out["look"] = RoomMark.name_of(rid, seg)
	var foot: float = MapData.ground_y(from)
	out["goal_pos"] = Vector2(door, foot - 60.0)
	if far > 0.0:
		out["player_start"] = Vector2(far, foot - 60.0)
		out["world_size"] = Vector2(far + 140.0, (from["world_size"] as Vector2).y)
	else:
		out["player_start"] = (from["goal_pos"] as Vector2) + Vector2(-60.0, 0.0)
	out["ours"] = _taken(from).filter(func(d: Dictionary) -> bool: return float(d["x"] if d.has("x") else (d["at"] as Vector2).x) < (out["world_size"] as Vector2).x)      # 가운데에서 시작하는 방은 그 오른쪽의 장치를 세우지 않는다
	out.merge(more, true)
	return out

# 그 방의 배전함이 거느리던 장치들. 배전함은 이미 떼어 냈으므로 장치만 남아 있다. 빛은 다루지 않는다(되짚는 방은 밝다).
static func _taken(from: Dictionary) -> Array:
	var out: Array = []
	for one: Dictionary in from.get("boxes", []):
		for d: Dictionary in [one] + (one.get("with", []) as Array):
			match str(d["what"]):
				"gun":
					var g: Dictionary = {"what": "gun", "at": d["at"]}
					for k in ["stand", "roof"]:
						if d.has(k):
							g[k] = d[k]
					out.append(g)
				"steam":
					for x in d["vents"]:
						out.append({"what": "steam", "x": float(x)})
				"spark":
					for z in d["zones"]:
						if z is Dictionary:
							out.append({"what": "spark", "x": float((z as Dictionary)["x"])})
				"weight":
					for w in d["weights"]:
						out.append({"what": "weight", "x": (w as Vector2).x if w is Vector2 else float(w)})
	return out

static func lob(rid: String) -> float:
	return float((LATE.get(rid, MID.get(rid, {})) as Dictionary).get("lob", 0.76))

# 오른쪽 문을 0, 왼쪽 문을 1 로 본 자리 k 에서 가장 가까운 빈 바닥의 x. 방마다 차와 상자가 다른 데에 있어, 그 속에 사람이나 물건을 놓지 않게 비킨다.
static func spot(room: Dictionary, k: float, half: float = 24.0, taken: Array = []) -> float:
	var solid: Array[Vector2] = []
	for c: Dictionary in room.get("destructible_covers", []):
		solid.append(Vector2((c["pos"] as Vector2).x, float(c.get("w", 96.0)) * 0.5))
	for h: Dictionary in room.get("hurdles", []):
		solid.append(Vector2(float(h["x"]), float(h.get("w", 50.0)) * 0.5))
	for p: Dictionary in room.get("platforms", []):
		if (p["pos"] as Vector2).y > 534.0:
			solid.append(Vector2((p["pos"] as Vector2).x, float(p.get("w", 220.0)) * 0.5))
	for x: float in taken:
		solid.append(Vector2(x, 20.0))
	var want: float = lerpf((room["player_start"] as Vector2).x, (room["goal_pos"] as Vector2).x, k)
	for i in 40:
		var x: float = want + 12.0 * float((i + 1) / 2) * (1.0 if i % 2 == 0 else -1.0)
		if not solid.any(func(s: Vector2) -> bool: return absf(x - s.x) < s.y + half):
			return x
	return want

# 되짚는 방의 폭에 맞춰 세운 경비. 오른쪽에서 뛰어오는 요원의 앞에 세 무리가 있고, 가운데를 지나면 등 뒤로 줄을 타고 내려온다.
static func guards(room: Dictionary, how: Dictionary) -> Dictionary:
	var foes: Dictionary = {}
	var taken: Array = []
	for kind: String in how:
		foes[kind] = []
		for one: Array in how[kind]:
			var x: float = lerpf((room["player_start"] as Vector2).x, (room["goal_pos"] as Vector2).x, float(one[0]))
			if one.size() == 1:
				x = spot(room, float(one[0]), 24.0, taken)
				taken.append(x)
			var spot: Dictionary = {"pos": Vector2(x, 600.0 - (float(one[1]) if one.size() > 1 else 0.0)), "face": 1}
			if kind == "shield" or kind == "grenadier":
				spot["post"] = true
			foes[kind].append(spot)
	return foes
