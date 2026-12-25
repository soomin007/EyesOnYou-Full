extends RefCounted

# 방을 다 지은 뒤에 바닥과 발판의 앞 끝을 앞으로 낸다. 방 파일은 앞 끝을 z 9(바닥)와 z 6.4(발판)로 짓고, 굽기 전에 여기서 한꺼번에 옮긴다.
#
# 요원과 적은 z 0 에 서 있고 판정도 거기에 있다. 앞 끝이 z 9 에서 잘리면 발밑에 보이는 윗면이 2px 남짓이라, 발이 바닥이 아니라 앞 모서리의 흰 줄을
# 딛고 있는 것처럼 보인다. 앞 끝을 OUT 만큼 더 내면 흰 줄은 발보다 아래로 내려가고 발은 윗면 한가운데에 놓인다. 게임 면의 것(그림자, 총알, 줍는 것,
# VEIL 의 줄)은 모두 z 0 에 그대로 있으므로 서로 어긋날 일이 없다.
#
# 옮기는 규칙은 여섯이다.
#   바닥에 묻힌 것(앞면의 흙과 관과 콘크리트)은 통째로 앞으로 옮긴다. 뒤쪽까지 이어진 것은 앞 끝만 낸다
#   바닥과 단과 발판의 윗면을 이루는 것은 앞 끝만 낸다. 앞 모서리에만 있는 쇠와 흰 칠은 통째로 옮긴다
#   널을 나란히 깐 발판은 널마다 폭을 넓혀 앞 끝까지 채운다
#   도랑과 구덩이 속에 든 것은 그대로 두고 앞벽만 옮긴다. 컨베이어의 고무판과 옆날개는 밟는 면이므로 바닥처럼 앞 끝을 낸다
#   몸이 지나는 자리에 선 가는 기둥과 매단 줄은 요원의 등 뒤로 물린다. 부딪히지 않는 것이 요원의 줄에 서 있으면 몸이 그것을 뚫고 지나가는 것으로 보인다
#   발판을 받치는 덩어리는 앞면이 TUCK 에 오게 물린다. 요원은 그 앞의 바닥을 지나고, 뛰어오를 때는 앞으로 나온 상판만 뚫고 지나간다
#
# 물리는 것은 제 몸이 통째로 물러날 때뿐이다. 물리지 않는 것의 앞면에 붙은 쇠붙이와 테두리와 손잡이는 그대로 둔다. 그것만 물리면 몸속에 묻혀 사라진다.
# 장치(Devices.place 가 지은 것)도 물리지 않는다.
# 앞 끝이 이미 OWN 넘게 나와 있는 바닥과 발판(열차가 다니는 선로처럼 요원의 줄 앞까지 지은 것)은 방을 지은 사람이 정한 것으로 보고 건드리지 않는다.
# 바닥과 발판이 모두 그런 방은 통째로 그대로 둔다.
# 게임이 흔드는 매단 발판(rig 의 moves 에 half 를 적은 것)은 그 그림의 앞 끝을 낸다.
# 배치 자료에 없는 방(튜토리얼)은 방 파일에 walks() 를 두어 딛는 자리를 배치 자료의 꼴로 알려 준다.
# 앞 끝을 옮기면 안 되는 발판이 있으면 방 파일에 fixed() 를 두고 그 발판의 가운데 자리(배치 자료의 pos)를 적는다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")

const OUT: float = 26.0         # 앞 끝을 더 내는 길이. 바닥은 z 35, 발판은 z 32 에서 끝난다
const OWN: float = 20.0         # 앞 끝이 여기보다 나와 있으면 옮기지 않는다
const NEAR: float = 2.0         # 앞 끝이 여기보다 나와 있어야 윗면의 앞 모서리로 본다
const SKIN: float = -3.0        # 뒤 끝이 여기보다 앞이면 모서리에만 붙은 것이다
const DEEP: float = -60.0       # 바닥에 묻힌 것 가운데 뒤 끝이 여기보다 멀면 앞 끝만 낸다
const BACK: float = -9.0        # 몸이 지나는 자리에 선 것이 물러나는 자리
const TUCK: float = -16.0       # 발판을 받치는 덩어리의 앞면이 물러나는 자리
const TUCKED: float = -60.0     # 앞면이 여기보다 뒤에 있는 것은 덩어리와 함께 물리지 않는다
const KNOB: float = 5.0         # 덩어리의 앞면에 달린 것이 나와 있을 수 있는 데
const HELD: float = 0.5         # 뒤에 있는 것과 이만큼 넘게 겹치면 그 앞면에 붙은 것으로 본다
const PLANKS: Array[int] = [Kit.M.BOARD, Kit.M.WOOD, Kit.M.RUST]      # 널과, 널의 끝을 감싼 쇠
const HOLLOW: Array[int] = [Kit.S.GRATE, Kit.S.LADDER, Kit.S.RAILING, Kit.S.TRUSS, Kit.S.CABLE, Kit.S.CHAIN, Kit.S.BOLTS, Kit.S.MESHWIRE, Kit.S.COIL, Kit.S.BARBED, Kit.S.NET]

var kit: RefCounted
var out: float = OUT
var notes: Array[String] = []
var _floors: Array = []         # [x0, x1, 윗면]
var _decks: Array = []          # [x0, x1, 윗면]
var _pits: Array = []           # [x0, x1, 윗면]
var _belts: Array = []          # [x0, x1, 윗면]
var _flights: Array = []        # [x0, x1, 위 끝, 아래 끝]
var _riding: Dictionary = {}    # 움직이는 그림의 이름 → 그것이 그리는 발판 [x0, x1, 윗면]
var _low: bool = false          # 바닥의 앞 끝을 내는가
var _was: Array = []            # 덩어리마다 옮기기 전의 [뒤 끝, 앞 끝, 어떻게 옮겼는가]
var _step: Dictionary = {}      # 요원의 등 뒤로 물릴 도형의 번호 → 물러나는 길이
var _sheets: Dictionary = {}    # 카메라가 멈춘 방에서 한 장에 모은 것(card)의 이름 → 그 장을 앞으로 옮길 길이
var _under: Dictionary = {}     # 벽에 칠한 것의 번호 → [그것이 묻은 도형의 번호, 옮기기 전의 앞면]

func run(k: RefCounted, room: RefCounted, map: Dictionary) -> void:
	kit = k
	_read(room.walks() if room.has_method("walks") else map, room.fixed() if room.has_method("fixed") else [])
	_ride(room, map)
	_low = _front() < OWN
	var all: int = _decks.size()
	_decks = _decks.filter(func(d: Array) -> bool: return _lip(d) < OWN)
	if not _low and _decks.is_empty() and all > 0 and _riding.is_empty():
		_was.resize(kit.masses.size())
		return
	_paint()
	_tuck()
	_line_up()
	for m in kit.masses:
		_mass(m)
	for i in kit._p.size():
		_prim(i)
	if float(kit.view[1]) - float(kit.view[0]) < 1.0:
		_gather()
	for i in kit._k.size():
		_mark(i)

# 게임이 바닥에 가려진 빛을 셀 때 쓰는 바닥판의 앞 끝(rig 의 slab)도 함께 옮긴다. 차오른 물을 가리는 발판(flood 의 stand)도 그렇다.
func rig(r: Dictionary) -> Dictionary:
	var o: Dictionary = r.duplicate(true)
	if _low and o.has("slab"):
		var s: Array = o["slab"]
		s[2] = float(s[2]) + out
		for v in (o.get("flood", {}) as Dictionary).get("stand", []):
			var b: Array = v
			if float(b[5]) > 0.0 and float(b[5]) < 20.0:      # 게임 면의 뒤에서 끝나는 덩어리는 그대로 둔다
				b[5] = float(b[5]) + out
	return o

func _read(map: Dictionary, fixed: Array) -> void:
	var wide: float = (map["world_size"] as Vector2).x
	var gy: float = MapData.ground_y(map)
	_floors = [[-4000.0, wide + 4000.0, gy]]
	for r in MapData.terraces(map):
		_floors.append([r.position.x, r.end.x, r.position.y])
	for e in map.get("platforms", []):
		var c: Vector2 = e["pos"]
		if fixed.has(c):
			continue
		var h: float = float(e.get("w", 220.0)) * 0.5
		_decks.append([c.x - h, c.x + h, c.y - 12.0])
	_decks.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) if is_equal_approx(float(a[2]), float(b[2])) else float(a[2]) < float(b[2]))
	var i: int = 0
	while i + 1 < _decks.size():      # 같은 높이로 이어진 발판은 하나로 본다
		var a: Array = _decks[i]
		var b: Array = _decks[i + 1]
		if is_equal_approx(float(a[2]), float(b[2])) and float(b[0]) - float(a[1]) < 40.0:
			a[1] = maxf(float(a[1]), float(b[1]))
			_decks.remove_at(i + 1)
		else:
			i += 1
	for e in map.get("spikes", []):
		var w: float = float(e["w"]) * 0.5 + 10.0
		_pits.append([float(e["x"]) - w, float(e["x"]) + w, float(e.get("y", gy - 6.0)) + 6.0])
	for e in map.get("conveyors", []):
		_pits.append([float(e["x1"]) - 16.0, float(e["x2"]) + 16.0, float(e.get("y", gy))])
		_belts.append([float(e["x1"]) - 8.0, float(e["x2"]) + 8.0, float(e.get("y", gy))])
	for e in map.get("flights", []):
		_flights.append([minf(float(e[0]), float(e[2])), maxf(float(e[0]), float(e[2])), minf(float(e[1]), float(e[3])), maxf(float(e[1]), float(e[3]))])

# 움직이는 발판을 방과 함께 구운 방에서는 그 그림의 이름(rig 의 hosts)과 지은 자리(spots)를 읽는다. 매단 발판은 rig 의 moves 에서 읽는다.
func _ride(room: RefCounted, map: Dictionary) -> void:
	var rig_: Dictionary = room.rig()
	for e in rig_.get("moves", []):
		var m: Dictionary = e
		if m.has("half"):
			var on: Array = m["at"]
			var d: Array = [float(on[0]) - float(m["half"]), float(on[0]) + float(m["half"]), float(on[1])]
			_riding[str(m["sprite"])] = d
			_decks = _decks.filter(func(o: Array) -> bool: return absf(float(o[2]) - float(d[2])) > 2.0 or float(o[1]) < float(d[0]) or float(o[0]) > float(d[1]))
	var hosts: Array = rig_.get("hosts", [])
	var moving: Array = map.get("moving_platforms", [])
	for i in mini(hosts.size(), moving.size()):
		var at: Array = room.spots()[hosts[i]]["at"]
		var h: float = float((moving[i] as Dictionary).get("w", 160.0)) * 0.5
		_riding[str(hosts[i])] = [float(at[0]) - h, float(at[0]) + h, float(at[1]) - 12.0]

# 발판의 윗면이 요원의 줄 앞으로 나와 있는 만큼. 널을 나란히 깐 발판은 재지 못하므로 아직 내지 않은 것으로 본다
func _lip(d: Array) -> float:
	var far: float = -INF
	for e in kit._p:
		var b: AABB = kit._bounds(e)
		if str(e["sprite"]) == "" and absf(b.position.y - float(d[2])) < 2.0 and b.end.z < 200.0 and minf(b.end.x, float(d[1])) - maxf(b.position.x, float(d[0])) > 0.3 * (float(d[1]) - float(d[0])):
			far = maxf(far, b.end.z)
	return far

# 바닥의 윗면이 요원의 줄 앞으로 나와 있는 만큼. 자갈처럼 조금 낮게 깐 것도 센다
func _front() -> float:
	var gy: float = float(_floors[0][2])
	var far: float = -INF
	for e in kit._p:
		var b: AABB = kit._bounds(e)
		if str(e["sprite"]) == "" and absf(b.position.y - gy) < 3.0 and b.size.x > 120.0 and b.position.z < -10.0 and b.end.z < 200.0:
			far = maxf(far, b.end.z)
	return far

# 그 너비에 걸친 바닥의 윗면 가운데 (가장 높은 것, 가장 낮은 것)
func _tops(x0: float, x1: float) -> Vector2:
	var in_: float = minf(2.0, (x1 - x0) * 0.25)
	var cuts: Array[float] = [x0 + in_, x1 - in_]
	for f in _floors:
		for x in [float(f[0]) - 0.1, float(f[0]) + 0.1, float(f[1]) - 0.1, float(f[1]) + 0.1]:
			if float(x) > cuts[0] and float(x) < cuts[1]:
				cuts.append(float(x))
	var got := Vector2(INF, -INF)
	for x in cuts:
		var top: float = INF
		for f in _floors:
			if x >= float(f[0]) and x <= float(f[1]):
				top = minf(top, float(f[2]))
		got = Vector2(minf(got.x, top), maxf(got.y, top))
	return got

# 도랑이나 구덩이의 속인가
func _sunk(lo: Vector3, hi: Vector3) -> bool:
	for p in _pits:
		if lo.x >= float(p[0]) - 1.0 and hi.x <= float(p[1]) + 1.0 and lo.y >= float(p[2]) - 60.0 and lo.y < float(p[2]) + 60.0:
			return true
	return false

# 컨베이어의 고무판과 그 앞에 달린 옆날개인가. 밑에 앉은 바퀴와 뼈대는 아니다
func _belting(lo: Vector3, hi: Vector3) -> bool:
	for b in _belts:
		if hi.z > 0.5 and lo.x >= float(b[0]) and hi.x <= float(b[1]) and lo.y >= float(b[2]) - 1.0 and hi.y <= float(b[2]) + 20.0:
			return true
	return false

# 발판의 상판을 이루는 높이에 있는가
func _topping(lo: Vector3, hi: Vector3) -> bool:
	for d in _decks:
		if lo.x >= float(d[0]) - 18.0 and hi.x <= float(d[1]) + 18.0 and lo.y >= float(d[2]) - 5.0 and hi.y <= float(d[2]) + 40.0:
			return true
	return false

# 계단을 이루는 것인가
func _climbing(lo: Vector3, hi: Vector3) -> bool:
	for f in _flights:
		if lo.x >= float(f[0]) - 20.0 and hi.x <= float(f[1]) + 20.0 and lo.y >= float(f[2]) - 12.0 and hi.y <= float(f[3]) + 2.0:
			return true
	return false

# 그 네모를 어떻게 옮길까: "" 그대로, "front" 앞 끝만, "all" 통째로
func _way(lo: Vector3, hi: Vector3, who: String = "") -> String:
	if who != "":
		var d: Array = _riding.get(who, [])
		if d.is_empty() or hi.z < NEAR or lo.x < float(d[0]) - 18.0 or hi.x > float(d[1]) + 18.0 or lo.y < float(d[2]) - 5.0 or hi.y > float(d[2]) + 40.0:
			return ""
		return "all" if lo.z >= SKIN else "front"
	if hi.z >= NEAR and _climbing(lo, hi):
		return "all" if lo.z >= SKIN else "front"
	if not _low:
		return "" if hi.z < NEAR or not _topping(lo, hi) else ("all" if lo.z >= SKIN else "front")
	var top: Vector2 = _tops(lo.x, hi.x)
	if _belting(lo, hi):
		return "all" if lo.z >= SKIN - 1.0 else "front"
	if _sunk(lo, hi):
		if lo.y < top.x - 4.0 and not _topping(lo, hi) or hi.z < 5.0:
			return ""
		return "all" if lo.z >= SKIN else "front"
	if lo.y >= top.y + 2.0:                  # 바닥에 묻힌 것
		if hi.z < -12.0:
			return ""
		return "all" if lo.z >= DEEP else "front"
	if hi.z >= NEAR and (lo.y >= top.x - 4.0 or _topping(lo, hi)):
		return "all" if lo.z >= SKIN else "front"
	if hi.z > 0.5 and lo.z < DEEP and hi.x - lo.x < 12.0 and _topping(lo, hi):      # 상판의 끝을 막은 옆판은 앞판의 바로 뒤에서 끝난다
		return "front"
	return ""

func _mass(m: Dictionary) -> void:
	var lo: Vector3 = m["lo"]
	var hi: Vector3 = m["hi"]
	var way: String = _way(lo, hi, str(m["sprite"]))
	_was.append([lo.z, hi.z, way])
	if way == "all":
		lo.z += out
	if way != "":
		hi.z += out
	m["lo"] = lo
	m["hi"] = hi

func _prim(i: int) -> void:
	var e: Dictionary = kit._p[i]
	var who: String = str(e["sprite"])
	if who != "" and not _riding.has(who):
		return
	var own: int = int(e["own"])
	var was: float = float(e["z"])
	var b: AABB = kit._bounds(e)
	var at: Vector3 = e["at"]
	var h: Vector3 = e["h"]
	var by: float = 0.0             # 앞면이 옮겨 간 길이. 묶어 둔 깊이(card)도 이만큼 옮긴다
	if own >= 0 and str(_was[own][2]) == "front" and b.size.y < 3.6 and PLANKS.has(int(e["m"])) and _topping(b.position, b.end):
		var from: float = float(_was[own][0])
		var more: float = out / (float(_was[own][1]) - from)
		by = (b.end.z - from) * more
		at.z += (at.z - from) * more
		h[_deep(e)] *= 1.0 + more
	else:
		match _way(b.position, b.end, who):
			"all":
				at.z += out
				by = out
			"front":
				var axis: int = _deep(e)
				if axis >= 0:
					at.z += out * 0.5
					h[axis] += out * 0.5
					by = out
				elif b.position.z > -12.0:
					at.z += out
					by = out
				elif b.end.z > 4.0:
					notes.append("기울어 있어 앞 끝을 내지 못한 도형: %s ~ %s" % [str(b.position), str(b.end)])
			_:
				by = float(_step.get(i, 0.0))
				at.z += by
	e["at"] = at
	e["h"] = h
	if own >= 0 and is_equal_approx(was, float(_was[own][1])):      # 덩어리의 앞면에 담기던 것은 덩어리를 따라간다
		e["z"] = float((kit.masses[own]["hi"] as Vector3).z)
	elif not is_nan(was):
		e["z"] = was + by
		var sheet: String = "%s|%s|%.2f" % [e["zone"], who, was]
		e["sheet"] = [sheet, was]
		_sheets[sheet] = maxf(float(_sheets.get(sheet, 0.0)), by)

# 카메라가 멈춘 방에서는 물건을 한 장에 통째로 담고, 그림의 깊이는 차례를 정하는 데만 쓴다. 그 가운데 앞 끝을 낸 것만 앞장으로 갈라져 나오면
# 제 앞에 서 있던 난간을 덮으므로, 한 장에 담겨 있던 것은 옮긴 뒤에도 한 장에 담는다. 카메라가 다니는 방에서는 그림의 깊이가 시차를 정하므로 갈라 둔다.
func _gather() -> void:
	for e in kit._p:
		if e.has("sheet"):
			var s: Array = e["sheet"]
			e["z"] = float(s[1]) + float(_sheets[s[0]])

# 요원의 등 뒤로 물릴 것을 고른다. 물리지 않는 것의 앞면에 붙어 있던 것은 뺀다. 그것이 빠지면 그 위에 붙은 것도 빠지므로 더 빠질 것이 없을 때까지 되풀이한다.
func _line_up() -> void:
	var placed: Array = kit.get_meta("placed", [[0, 0, 0, 0], [0, 0, 0, 0]])
	for i in kit._p.size():
		var e: Dictionary = kit._p[i]
		if str(e["sprite"]) != "" or (i >= int(placed[0][0]) and i < int(placed[1][0])):
			continue
		var b: AABB = kit._bounds(e)
		if _way(b.position, b.end) == "" and _stands(b.position, b.end, int(e["own"]), _slim(e)):
			_step[i] = BACK + (b.end.z - 2.0) * 0.6 - b.end.z      # 앞뒤 차례를 지키면서 물린다
	while true:
		var stuck: Array[int] = _stuck(_step)
		if stuck.is_empty():
			return
		for i in stuck:
			_step.erase(i)

# 물리면 묻히는 것을 찾는다. by 는 {도형의 번호: 물러나는 길이} 이고, 여기에 없는 도형은 제자리에 남는 것으로 본다.
func _stuck(by: Dictionary) -> Array[int]:
	var got: Array[int] = []
	var rest: Array = []
	for j in kit._p.size():
		var e: Dictionary = kit._p[j]
		if not by.has(j) and str(e["sprite"]) == "" and bool(e["shown"]) and int(e["fold"]) != Kit.UNSEEN:
			rest.append([kit._bounds(e), _fill(e)])
	for i in by:
		var b: AABB = kit._bounds(kit._p[i])
		var to: float = b.end.z + float(by[i])
		var need: float = b.size.x * b.size.y * (HELD if b.size.y > b.size.x else HELD * 0.6)      # 선 기둥에는 뒤로 뻗은 버팀대가 겹친다
		for o in rest:
			var r: AABB = o[0]
			if r.end.z < b.end.z - 0.01 and r.end.z > to - 0.05 and r.position.z < b.end.z:
				var w: float = minf(r.end.x, b.end.x) - maxf(r.position.x, b.position.x)
				var h: float = minf(r.end.y, b.end.y) - maxf(r.position.y, b.position.y)
				if w > 0.0 and h > 0.0 and w * h * float(o[1]) > need:
					got.append(i)
					break
	return got

# 앞에서 본 몸이 두르는 네모를 채우는 몫. 기울여 놓은 막대는 네모가 제 몸보다 훨씬 크다
func _fill(e: Dictionary) -> float:
	var basis := Basis(e["q"] as Quaternion)
	var h: Vector3 = e["h"]
	var box: Vector3 = kit._bounds(e).size
	return minf(1.0, 4.0 * (absf(basis.x.z) * h.y * h.z + absf(basis.y.z) * h.x * h.z + absf(basis.z.z) * h.x * h.y) / (box.x * box.y))

# 도형의 세 축 가운데 앞뒤로 누운 것. 비스듬하면 -1 이다
func _deep(e: Dictionary) -> int:
	var basis := Basis(e["q"] as Quaternion)
	for a in 3:
		if absf(basis[a].z) > 0.999:
			return a
	return -1

# 몸이 지나는 자리에 선 가는 것인가. 덩어리에 든 것과 도랑 속의 가시는 여기서 다루지 않는다
func _stands(lo: Vector3, hi: Vector3, own: int, slim: bool) -> bool:
	if own >= 0 or hi.z < -6.0 or hi.z > 6.0 or lo.z < -24.0 or not slim or _sunk(lo, hi):
		return false
	for w in _floors + _decks:
		if hi.x > float(w[0]) - 10.0 and lo.x < float(w[1]) + 10.0 and hi.y > float(w[2]) - 70.0 and lo.y < float(w[2]) - 4.0:
			return true
	return false

# 길쭉하거나 납작한 것인가. 기울여 놓은 막대는 두르는 네모가 제 굵기보다 훨씬 크므로 도형의 반 치수로 본다
func _slim(e: Dictionary) -> bool:
	var h: Vector3 = e["h"]
	if _deep(e) >= 0 and absf(Basis(e["q"] as Quaternion).x.x) > 0.999:
		return h.x <= 7.0 or h.y <= 7.0
	return h.x + h.y + h.z - maxf(h.x, maxf(h.y, h.z)) - minf(h.x, minf(h.y, h.z)) <= 7.0

# ── 발판을 받치는 덩어리 ───────────────────────────────────

# 발판마다 그 밑에 있는 것들을 모아, 가장 앞에 나온 면이 TUCK 에 오도록 함께 물린다. 함께 물려야 문과 창과 손잡이가 제 벽에서 떨어지지 않는다.
func _tuck() -> void:
	var placed: Array = kit.get_meta("placed", [[0, 0, 0, 0], [0, 0, 0, 0]])
	for d in _decks:
		var x0: float = float(d[0]) - 24.0
		var x1: float = float(d[1]) + 24.0
		var top: float = float(d[2]) - 1.0
		var low: float = _tops(float(d[0]), float(d[1])).x + 12.0
		for o in _decks:
			if float(o[2]) > top + 30.0 and minf(float(o[1]), float(d[1])) - maxf(float(o[0]), float(d[0])) > 0.6 * (float(d[1]) - float(d[0])):
				low = minf(low, float(o[2]) + 12.0)
		var room_ := AABB(Vector3(x0, top, TUCKED), Vector3(x1 - x0, low - top, -TUCKED))
		var moved: Array[int] = []
		for i in kit.masses.size():
			var m: Dictionary = kit.masses[i]
			if (i < int(placed[0][1]) or i >= int(placed[1][1])) and str(m["sprite"]) == "" and _within(room_, m["lo"], m["hi"]):
				moved.append(i)
		var kept: Dictionary = {}      # 물리지 않는 것의 앞면에 붙어 있어 제자리에 두는 도형
		var picked: Array[int] = []
		var by: float = 0.0
		while true:
			picked.clear()
			var face: float = -INF
			for i in kit._p.size():
				var e: Dictionary = kit._p[i]
				if (i >= int(placed[0][0]) and i < int(placed[1][0])) or str(e["sprite"]) != "" or kept.has(i):
					continue
				var b: AABB = kit._bounds(e)
				if not (moved.has(int(e["own"])) if int(e["own"]) >= 0 else _within(room_, b.position, b.end)):
					continue
				picked.append(i)
				if b.size.x >= 14.0 and b.size.y >= 14.0 and not HOLLOW.has(int(e["s"])) and _deep(e) >= 0:
					face = maxf(face, b.end.z)
			by = TUCK - face if face > TUCK + 0.5 else 0.0
			var steps: Dictionary = {}
			for i in picked:
				steps[i] = by
			var stuck: Array[int] = []
			if by < 0.0:
				stuck = _stuck(steps)
			if stuck.is_empty():
				break
			for i in stuck:
				kept[i] = true
				moved.erase(int(kit._p[i]["own"]))
		if by == 0.0:
			continue
		for i in moved:
			kit.masses[i]["lo"] = (kit.masses[i]["lo"] as Vector3) + Vector3(0.0, 0.0, by)
			kit.masses[i]["hi"] = (kit.masses[i]["hi"] as Vector3) + Vector3(0.0, 0.0, by)
		for i in picked:
			var e: Dictionary = kit._p[i]
			e["at"] = (e["at"] as Vector3) + Vector3(0.0, 0.0, by)
			if not is_nan(float(e["z"])):
				e["z"] = float(e["z"]) + by
		for i in kit._l.size():
			if (i < int(placed[0][3]) or i >= int(placed[1][3])) and _within(room_, kit._l[i][0], kit._l[i][0]) and picked.has(_lamp(kit._l[i][0], picked, by)):
				kit._l[i][0] = (kit._l[i][0] as Vector3) + Vector3(0.0, 0.0, by)
		notes.append("발판(x %.0f~%.0f, y %.0f) 밑의 덩어리를 %.1f 물렸다" % [float(d[0]), float(d[1]), float(d[2]), -by])

# 그 빛이 달린 등을 이루는 도형. 빛에 가장 가까운 것이다. picked 는 이미 by 만큼 물렸으므로 물리기 전의 자리에서 잰다
func _lamp(at: Vector3, picked: Array[int], by: float) -> int:
	var got: int = -1
	var near: float = INF
	for i in kit._p.size():
		var e: Dictionary = kit._p[i]
		if str(e["sprite"]) != "" or not bool(e["shown"]):
			continue
		var b: AABB = kit._bounds(e)
		if picked.has(i):
			b.position.z -= by
		var off: float = (at - at.clamp(b.position, b.end)).length()
		if off < near:
			near = off
			got = i
	return got

# 앞면이 그 자리 속에 있고 좌우와 위아래도 벗어나지 않는가. 뒤로는 벗어나도 된다.
# 상판보다 아래에 있으면 덩어리에 달린 문짝이나 손잡이까지(KNOB) 함께 고른다. 상판의 높이에서는 앞 끝을 내야 할 것과 헷갈리므로 NEAR 에서 자른다
func _within(r: AABB, lo: Vector3, hi: Vector3) -> bool:
	return lo.x >= r.position.x and hi.x <= r.end.x and lo.y >= r.position.y and hi.y <= r.end.y and hi.z >= r.position.z and hi.z < (KNOB if lo.y > r.position.y + 9.0 else NEAR)

# 벽에 칠한 얼룩과 글자가 어느 도형의 앞면에 묻어 있는지 옮기기 전에 적어 둔다. 칠의 가운데를 품은 것 가운데 앞면이 가장 가까운 것이다.
func _paint() -> void:
	for n in kit._k.size():
		var m: Dictionary = kit._k[n]
		if int(m["plane"]) != Kit.F.WALL:
			continue
		var at: Vector3 = m["at"]
		var near: float = 8.0
		for i in kit._p.size():
			var e: Dictionary = kit._p[i]
			if str(e["zone"]) != str(m["zone"]) or str(e["sprite"]) != str(m["sprite"]) or not bool(e["shown"]):
				continue
			var b: AABB = kit._bounds(e)
			var off: float = absf(b.end.z - at.z)
			if off < near and at.x > b.position.x and at.x < b.end.x and at.y > b.position.y and at.y < b.end.y:
				near = off
				_under[n] = [i, b.end.z]

func _mark(n: int) -> void:
	var m: Dictionary = kit._k[n]
	var who: String = str(m["sprite"])
	if who != "" and not _riding.has(who):
		return
	var at: Vector3 = m["at"]
	var h: Vector2 = m["half"]
	if int(m["plane"]) == Kit.F.TOP and int(m["kind"]) == Kit.K.HAZARD and at.z + h.y >= NEAR - 0.01:      # 바닥에 칠한 빗금은 칠한 판과 함께 앞 끝을 낸다
		if _way(Vector3(at.x - h.x, at.y, at.z - h.y), Vector3(at.x + h.x, at.y + 1.0, at.z + h.y + 0.01), who) == "front":
			m["at"] = at + Vector3(0.0, 0.0, out * 0.5)
			m["half"] = h + Vector2(0.0, out * 0.5)
		return
	if int(m["plane"]) != Kit.F.WALL:
		return
	if _under.has(n):                       # 제 면을 따라간다
		m["at"] = at + Vector3(0.0, 0.0, kit._bounds(kit._p[int(_under[n][0])]).end.z - float(_under[n][1]))
		return
	if _way(Vector3(at.x - h.x, at.y, at.z - 1.0), Vector3(at.x + h.x, at.y + 1.0, at.z), who) != "":
		at.z += out
		m["at"] = at
