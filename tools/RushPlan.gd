extends Node

# 떼로 몰려오는 경비(scripts/stage/StageRush.gd)가 내려올 자리를 방마다 고른다. 결과는 scripts/maps/MapsRush.gd 의 표가 된다.
#   python tools/rush_plan.py            표를 새로 쓴다. 방의 발판이나 장치를 옮겼으면 다시 돌린다
# 자리는 방 자료만 보고 정해지므로 몇 번을 돌려도 같다. 고른 자리는 tools/PlacementRules.gd 의 _check_rush 가 다시 검사한다.

const R := preload("res://tools/PlacementRules.gd")
const STEP: Array[float] = [980.0, 860.0, 740.0, 660.0, 600.0]      # 무리와 무리 사이의 거리(막마다)
const FIRST: float = 420.0               # 출발점에서 첫 무리까지
const LAST: float = 460.0                # 마지막 무리에서 골까지
const APART: float = 50.0                # 한 무리 속의 두 사람 사이
const SLIDE: Array[float] = [0.0, 60.0, -60.0, 120.0, -120.0, 180.0, -180.0, 240.0, 300.0]
# 막마다 번갈아 오는 무리의 짜임 [앞, 뒤, 앞에 섞는 다른 적]. 막 2부터는 한 무리에 하나씩 공격이 다른 적을 섞는다.
# 전에는 거의 다 경비라서 총알이 수평으로만 날아왔다(2026-12-29 지적). 척탄병은 포물선으로 던지고, 자폭병은 바닥을 달려온다.
const SHAPES: Array = [
	[[2, 0, ""], [3, 0, ""]],
	[[3, 0, ""], [3, 1, "bomber"], [2, 2, ""]],
	[[4, 0, "grenadier"], [3, 2, ""], [4, 1, "bomber"]],
	[[4, 1, "grenadier"], [3, 2, "shield"], [5, 0, "bomber"], [3, 2, "tough"]],
	[[4, 2, "tough"], [5, 1, "bomber"], [3, 3, "shield"], [4, 2, "grenadier"], [3, 2, "grenadier"]],
]
# 이미 떼가 나오거나(지하철), 달아나거나 보는 방이거나, 위로 오르는 방이다.
const SKIP: Array[String] = ["route_subway:1", "route_dock:0", "route_collapse:0", "route_hidden:0", "route_core_recovery:0", "route_lab:0", "route_blackout:0"]      # 통신 두절 구역은 무리를 방 자료에 손으로 적었다
# 문이 잠긴 방은 물결마다 한두 번 더 온다 [물결, 몇 초 뒤, 왼쪽, 오른쪽, 가운데에서 떨어진 거리(적지 않으면 520)]
const SIEGE: Dictionary = {
	"route_datacenter:0": [[0, 7.0, 2, 2], [1, 5.0, 3, 2], [2, 6.0, 3, 3], [2, 15.0, 2, 3]],
	# 떼가 둘씩 방의 끝에 내려 코어까지 걸어온다. 코어 가까이에 한꺼번에 내리면 요원이 내려서는 떼와 몸이 부딪힌다.
	# 저격수가 오른쪽에 서는 마지막 웨이브에서는 왼쪽부터 내린다
	"route_core_defense:0": [
		[0, 5.0, 0, 2, 880.0], [0, 7.2, 0, 2, 880.0], [0, 9.4, 0, 2, 880.0],
		[1, 8.0, 0, 2, 880.0], [1, 10.2, 0, 2, 880.0], [1, 12.4, 2, 0, 820.0], [1, 14.6, 2, 0, 820.0],
		[2, 6.0, 0, 2, 880.0], [2, 8.2, 0, 2, 880.0], [2, 10.4, 0, 2, 880.0], [2, 12.6, 2, 0, 820.0], [2, 14.8, 2, 0, 820.0], [2, 17.0, 2, 0, 820.0],
		[3, 9.0, 2, 0, 820.0], [3, 11.2, 2, 0, 820.0], [3, 13.4, 0, 2, 880.0], [3, 15.6, 0, 2, 880.0], [3, 17.8, 0, 2, 880.0], [3, 20.0, 0, 2, 880.0],
		[4, 8.0, 2, 0, 820.0], [4, 10.2, 2, 0, 820.0], [4, 12.4, 2, 0, 820.0], [4, 14.6, 2, 0, 820.0], [4, 16.8, 0, 2, 880.0], [4, 19.0, 0, 2, 880.0],
		[5, 6.0, 0, 2, 880.0], [5, 8.2, 0, 2, 880.0], [5, 10.4, 0, 2, 880.0], [5, 12.6, 2, 0, 820.0], [5, 14.8, 2, 0, 820.0], [5, 17.0, 2, 0, 820.0],
		[6, 8.0, 2, 0, 820.0], [6, 10.2, 2, 0, 820.0], [6, 12.4, 2, 0, 820.0], [6, 14.6, 2, 0, 820.0], [6, 16.8, 0, 2, 880.0], [6, 19.0, 0, 2, 880.0], [6, 21.2, 0, 2, 880.0], [6, 23.4, 0, 2, 880.0]],
	"route_holdout:0": [[0, 6.0, 3, 2], [1, 5.0, 3, 3], [2, 5.0, 3, 3], [3, 6.0, 3, 3], [4, 6.0, 3, 3]],
}

func _ready() -> void:
	var seen: Dictionary = {}
	for one: Dictionary in RouteData.every_place():
		var id: String = str(one.get("id", ""))
		if seen.has(id):
			continue
		seen[id] = true
		for n in MapData.segment_count(id):
			var key: String = "%s:%d" % [id, n]
			var d: Dictionary = MapData.room(id, n)
			var raw: Dictionary = MapData._layout_raw(id)
			if (raw if not raw.has("segments") else raw["segments"][n] as Dictionary).has("rush"):
				continue                                  # 무리를 방 자료에 손으로 적은 방이다. 늘린 방은 싸움의 차례를 손으로 짠다(docs/design/room_growth.md)
			var act: int = GameState.act_for_stage(int(one.get("min_stage", (one.get("available_stages", [0]) as Array)[0])))
			if d.has("waves"):
				_print(key, _siege(key, d))
			elif not (key in SKIP or id.begins_with("route_escape") or d.has("night") or d.has("boss") or d.has("truce") or d.get("camera_mode", "") == "VERTICAL"):
				_print(key, _corridor(d, act, id))
	get_tree().quit()

func _print(key: String, rows: Array) -> void:
	print("RUSH\t%s\t%s" % [key, JSON.stringify(rows)])

func _corridor(d: Dictionary, act: int, id: String) -> Array:
	var sx: float = (d["player_start"] as Vector2).x
	var gx: float = (d["goal_pos"] as Vector2).x
	var way: float = signf(gx - sx)
	var out: Array = []
	var line: float = sx + way * FIRST
	var k: int = absi(hash(id)) % (SHAPES[act] as Array).size()
	while (gx - line) * way > LAST:
		var shape: Array = SHAPES[act][k % (SHAPES[act] as Array).size()]
		var best: Array = []
		var at: float = line
		for off: float in SLIDE:                 # 장치나 가시가 많은 자리면 선을 조금 옮겨 본다
			var here: float = line + way * off
			if (gx - here) * way < LAST or not _free(d, here) or (not out.is_empty() and absf(here - float(out[-1]["x"])) < STEP[act] * 0.72):
				continue
			var got: Array = _group(d, here, way, shape)
			if got.size() > best.size():
				best = got
				at = here
			if best.size() == int(shape[0]) + int(shape[1]):
				break
		if best.size() >= 2:
			out.append({"x": roundf(at), "men": best})
			k += 1
			line = at
		line += way * STEP[act]
	return out

# 매복이 나오는 자리에서는 비켜선다.
func _free(d: Dictionary, line: float) -> bool:
	return (d.get("ambushes", []) as Array).all(func(a: Dictionary) -> bool: return absf(float(a.get("x", INF)) - line) >= 260.0)

func _group(d: Dictionary, line: float, way: float, shape: Array) -> Array:
	var spots: Array = _spots(d, line)
	var ahead: Array = _pick(spots.filter(func(x: float) -> bool: return (x - line) * way > 0.0), line + way * 330.0, int(shape[0]))
	var behind: Array = _pick(spots.filter(func(x: float) -> bool: return (x - line) * way < 0.0), line - way * 330.0, int(shape[1]))
	if ahead.is_empty() or (ahead.size() < 2 and behind.is_empty()):
		return []
	var men: Array = ahead.duplicate()
	var other: String = str(shape[2])
	if other == "bomber" and d.has("steam_vents"):
		other = ""                  # 자폭병은 앞만 보고 달려서 증기에 저절로 죽는다
	if other != "":
		men[men.size() - 1] = {"kind": "patrol", "x": ahead[-1], "tough": true} if other == "tough" else {"kind": other, "x": ahead[-1]}
	return men + behind

func _siege(key: String, d: Dictionary) -> Array:
	var out: Array = []
	var mid: float = (d["world_size"] as Vector2).x * 0.5
	for w: Array in SIEGE.get(key, []):
		var spots: Array = _spots(d, mid, 900.0, 200.0)
		var from: float = float(w[4]) if w.size() > 4 else 520.0      # 가운데에서 이만큼 떨어진 데부터 채운다
		var left: Array = _pick(spots.filter(func(x: float) -> bool: return x < mid), mid - from, int(w[2]))
		var right: Array = _pick(spots.filter(func(x: float) -> bool: return x > mid), mid + from, int(w[3]))
		var one: Dictionary = {"wave": w[0], "after": w[1], "men": left + right}
		if w.size() > 4 and out.any(func(o: Dictionary) -> bool: return o["wave"] == w[0]):
			one["next"] = true      # 둘씩 나누어 자주 내리는 방에서 같은 무리의 나머지
		out.append(one)
	return out

# 선 앞뒤에서 내려설 수 있는 자리들.
func _spots(d: Dictionary, line: float, far: float = 470.0, near: float = 240.0) -> Array:
	var out: Array = []
	var gate: float = float((d.get("mid_gate", {}) as Dictionary).get("x", INF))
	var world: float = (d["world_size"] as Vector2).x
	var cam: float = clampf(line, 640.0, maxf(640.0, world - 640.0))
	var x: float = ceilf((line - far) / 10.0) * 10.0
	while x <= line + far:
		if absf(x - line) >= near and (x < gate) == (line < gate) and (far > 600.0 or absf(x - cam) <= 596.0) and R.rush_spot(d, x) == "":
			out.append(x)
		x += 10.0
	return out

# want 에 가까운 자리부터 서로 떨어진 n 곳.
func _pick(spots: Array, want: float, n: int) -> Array:
	var near: Array = spots.duplicate()
	near.sort_custom(func(a: float, b: float) -> bool: return absf(a - want) < absf(b - want))
	var out: Array = []
	for x: float in near:
		if out.size() < n and out.all(func(o: float) -> bool: return absf(o - x) >= APART):
			out.append(x)
	out.sort()
	return out
