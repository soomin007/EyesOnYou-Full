extends "res://tools/bake/parts/Common.gd"

# 지하철역과 터널의 부품. 폐역, 터널, 환승홀이 함께 쓴다.
#     var rl: RefCounted = Rail.new(kit)
#     rl.track(0.0, 2600.0, 600.0, -90.0)
#
# 치수의 근거: 궤간 1435 mm(46px), 침목 2.6 m 길이에 0.6 m 간격, 서울 지하철의 객차 19.5 x 3.12 x 3.8 m 에 한쪽 문 넷.
# 자갈은 침목 끝의 윗면까지 채운다(NSW 기준). 승강장 높이 1.1 m 와 레일 높이 172 mm 는 흔히 쓰는 값이다.

const GAUGE: float = 46.0       # 두 레일 안쪽 면 사이
const RAIL_TOP: float = 5.6     # 침목 윗면에서 레일 윗면까지
const ROOF: float = 122.0       # 레일 윗면에서 객차 지붕까지
const FLOOR: float = 37.0       # 레일 윗면에서 객차 바닥까지
const CAR_LONG: float = 624.0
const CAR_Z: float = 55.0        # 객차의 지붕 앞 모서리(z1)에서 대차의 가운데까지. 객차를 세울 선로의 z 는 z1 - CAR_Z 다

# ── 선로 ──────────────────────────────────────────────────

# 화면을 가로지르는 선로. y 는 자갈과 침목의 윗면, z 는 두 레일의 가운데다. 레일의 윗면은 y - RAIL_TOP 이다. 덩어리의 번호를 돌려주므로, 레일 위를 밟는 방은 그 번호를 floor_ 로 쓴다.
# o: bed(자갈의 두께 30. 0 이면 자갈 없이 놓는다), wide(자갈의 반 폭 56), wood(나무 침목. true), tie(침목의 색), worn(레일 윗면이 닳아 반들거리는가. false), third(전기가 흐르는 셋째 레일. false), gone([[x0, x1], ...] 레일이 뜯겨 나간 구간), wet(자갈이 젖은 정도 0.12. 0.76 부터는 낮은 자리에 물이 고여 등이 비친다), tint(자갈의 색)
func track(x0: float, x1: float, y: float, z: float, o: Dictionary = {}) -> int:
	var was: int = k._p.size()
	var top: int = 0
	var bed: float = float(o.get("bed", 30.0))
	var wide: float = float(o.get("wide", 56.0))
	var wood: bool = bool(o.get("wood", true))
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z))
	# 침목과 레일은 자갈의 윗면에 놓인 것이라 위에서 내려다본 그림 한 장에 함께 담는다. 자갈이 없으면 빈 틀로 연다.
	# 면은 자갈과 레일 윗면의 사이에 둔다. 자갈에 맞추면 뒤쪽 레일의 윗부분이 그림 밖으로 잘린다
	if bed > 0.0:
		top = _open(Vector3(x0, y - 1.6, z - wide), Vector3(x1, y + bed, z + wide), {"sides": "t", "look": "floor", "tol": 6.0})
	else:
		top = _open(Vector3(x0, y - 1.6, z - 46.0), Vector3(x1, y + 5.6, z + 46.0), {"sides": "t", "look": "floor", "tol": 6.0, "hollow": true})
	if bed > 0.0:
		k.block(Vector3(x0, y + 1.2, z - wide), Vector3(x1, y + bed, z + wide), Kit.M.GRAVEL, {"tint": o.get("tint", Color(0.105, 0.092, 0.078)), "b": Vector4(1.0, 5.0, float(o.get("wet", 0.12)), 0.45), "seed": 11})
	var x: float = x0 + 9.6
	var i: int = 0
	while x < x1 - 3.0:      # 침목. 기름에 절고, 몇은 기울거나 갈라졌다
		var tone: float = d.randf_range(0.72, 1.18)
		k.put(Kit.S.BOX, Vector3(x, y + 2.6 + d.randf_range(-0.2, 0.7), z + d.randf_range(-1.6, 1.6)), Vector3(4.0, 3.0, 41.5), Kit.M.BOARD if wood else Kit.M.CONCRETE,
			{"rot": Vector3(0.0, d.randf_range(-1.6, 1.6), 0.0), "tint": (o.get("tie", Color(0.058, 0.048, 0.039) if wood else Parts.CONC_DARK * 0.62) as Color) * tone, "r": 0.5, "wear": 0.6, "b": Vector4(0.0, 1.0, 0.0, 0.25) if wood else Vector4(0.0, 0.0, 0.8, 0.4)})
		x += 19.2
		i += 1
	for s in [-1.0, 1.0]:
		var rz: float = z + (GAUGE * 0.5 + 1.1) * float(s)
		for e in _parts_of(x0, x1, o.get("gone", [])):
			_rail(float(e[0]), float(e[1]), y, rz, bool(o.get("worn", false)))
		# 침목마다 못 네 개와 깔판
		k.put(Kit.S.BOLTS, Vector3((x0 + x1) * 0.5, y - 1.5, rz), Vector3((x1 - x0) * 0.5, 4.2, 1.0), Kit.M.RUST, {"rot": Vector3(90.0, 0.0, 0.0), "tint": RUSTY, "a": Vector4(9.6, 7.0, 1.0, 0.0)})
	_shut()
	if bool(o.get("third", false)):      # 덮개를 씌운 셋째 레일. 애자가 받친다
		var tz: float = z - GAUGE * 0.5 - 24.0
		k.card(tz + 2.0)
		k.block(Vector3(x0, y - 8.0, tz - 1.6), Vector3(x1, y - 4.4, tz + 1.6), Kit.M.RUST, {"tint": RUSTY * 0.9})
		k.block(Vector3(x0, y - 13.0, tz - 5.6), Vector3(x1, y - 11.6, tz + 4.0), Kit.M.PAINT, {"tint": Color(0.070, 0.070, 0.066), "wear": 0.5, "b": Vector4(0.4, 0.0, 0.0, 1.0)})
		var px: float = x0 + 30.0
		while px < x1 - 8.0:
			k.put(Kit.S.CONE, Vector3(px, y - 2.0, tz), Vector3(3.0, 2.6, 3.0), Kit.M.PAINT, {"tint": Color(0.080, 0.060, 0.050), "wear": 0.2, "a": Vector4(1.6, 3.0, 0.0, 0.0)})
			bar(Vector3(px + 5.0, y, tz - 5.0), Vector3(px + 5.0, y - 12.0, tz - 5.0), 1.2, 0.6, DEEP)
			px += d.randf_range(84.0, 112.0)
		k.uncard()
	settle(was)
	return top

func _parts_of(x0: float, x1: float, gone: Array) -> Array:
	var out: Array = []
	var a: float = x0
	for e in gone:
		if float(e[0]) > a:
			out.append([a, float(e[0])])
		a = float(e[1])
	if a < x1:
		out.append([a, x1])
	return out

# 레일 한 줄. 25 m 마다 이음판이 물려 있다.
func _rail(x0: float, x1: float, y: float, z: float, worn: bool) -> void:
	var c: float = (x0 + x1) * 0.5
	var h: float = (x1 - x0) * 0.5
	var old: Dictionary = {"tint": RUSTY * 1.05, "r": 0.2}
	k.put(Kit.S.BOX, Vector3(c, y - 0.6, z), Vector3(h, 0.7, 2.4), Kit.M.RUST, old)
	k.put(Kit.S.BOX, Vector3(c, y - 2.6, z), Vector3(h, 1.8, 0.5), Kit.M.RUST, old)
	if worn:
		k.put(Kit.S.BOX, Vector3(c, y - 4.8, z), Vector3(h, 0.9, 1.3), Kit.M.STEEL, {"tint": Parts.BARE * 0.8, "r": 0.4, "b": Vector4(0.35, 0.0, 0.0, 0.0)})
	else:
		k.put(Kit.S.BOX, Vector3(c, y - 4.8, z), Vector3(h, 0.9, 1.3), Kit.M.RUST, {"tint": Color(0.120, 0.098, 0.080), "r": 0.4})
	var x: float = x0 + 260.0
	while x < x1 - 20.0:
		p.plate(Vector3(x - 9.0, y - 3.8, z - 1.4), Vector3(x + 9.0, y - 1.2, z + 1.4), RUSTY * 0.8, 0.8)
		k.block(Vector3(x - 0.3, y - 5.9, z - 1.5), Vector3(x + 0.3, y - 0.6, z + 1.5), Kit.M.PLAIN, HOLE)
		for i in 4:
			rod(Vector3(x - 7.0 + 4.6 * float(i), y - 2.5, z + 1.0), Vector3(x - 7.0 + 4.6 * float(i), y - 2.5, z + 2.4), 0.8, RUSTY)
		x += 800.0

# ── 승강장 ────────────────────────────────────────────────

# 승강장. y 는 밟는 윗면, foot 은 선로 바닥의 y(보통 y + 35), z1 은 턱의 앞 끝이다.
# 가장자리의 돌은 아래 벽보다 앞으로 나와 있어 그 밑이 깊은 그늘이 된다. 아래 벽에는 사람이 피하는 구멍과 전선이 있다.
# o: back(12. 벽이 물러난 깊이), tile(바닥을 덮은 재질. 0 콘크리트, 1 타일), warn(시각 장애인용 판 줄. true), holes(피난 구멍의 x 들), lip(true), seed
func platform(x0: float, x1: float, y: float, foot: float, z0: float, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var back: float = float(o.get("back", 12.0))
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z1))
	var top_mat: int = Kit.M.TILE if int(o.get("tile", 0)) == 1 else Kit.M.FLOOR
	_open(Vector3(x0, y, z0), Vector3(x1, foot + 6.0, z1), {"sides": "tlr", "look": "floor"})
	k.block(Vector3(x0, y + 0.2, z0), Vector3(x1, y + 9.0, z1 - 13.0), top_mat, {"tint": Color(0.17, 0.165, 0.150) if top_mat == Kit.M.FLOOR else Color(0.20, 0.19, 0.165), "seed": 14, "b": Vector4(64.0, 0.25, 0.0, 0.0) if top_mat == Kit.M.FLOOR else Vector4(16.0, 16.0, 0.8, 0.06)})
	k.card(z1 - back)
	k.block(Vector3(x0, y + 8.0, z0), Vector3(x1, foot + 6.0, z1 - back), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.72, "seed": 15, "b": Vector4(110.0, 0.0, 1.0, 0.6), "takes": true})
	k.uncard()
	var x: float = x0
	while x < x1 - 1.0:      # 가장자리의 돌
		var to: float = minf(x + d.randf_range(44.0, 62.0), x1)
		if x1 - to < 20.0:
			to = x1
		k.block(Vector3(x + 0.3, y + d.randf_range(0.0, 0.4), z1 - 13.4), Vector3(to - 0.3, y + 8.6, z1), Kit.M.CONCRETE, {"tint": Parts.CONC * d.randf_range(0.52, 0.72), "r": 0.9, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.6, 0.4)})
		x = to
	if bool(o.get("lip", true)):
		lip(x0, x1, y, 3.4, z1 + 0.25, 0.15)
	if bool(o.get("warn", true)):      # 바랜 경계판. 군데군데 빠졌다
		x = x0 + 2.0
		while x < x1 - 11.0:
			if d.randf() > 0.07:
				k.block(Vector3(x, y - 0.35, z1 - 34.0), Vector3(x + 9.2, y + 0.6, z1 - 15.0), Kit.M.PAINT, {"shape": Kit.S.BOX, "tint": Color(0.215, 0.190, 0.130) * d.randf_range(0.7, 1.1), "wear": 0.6, "r": 0.3, "b": Vector4(0.2, 0.0, 0.0, 0.3)})
			x += 9.8
	_shut()
	k.card(z1 - back)
	k.mark(Kit.K.SOOT, Vector3((x0 + x1) * 0.5, foot - 8.0, z1 - back), Vector2((x1 - x0) * 0.5, 16.0), Kit.F.WALL, Color.BLACK, 0.7)
	for e in o.get("holes", []):
		k.block(Vector3(float(e) - 22.0, y + 13.0, z1 - back - 6.0), Vector3(float(e) + 22.0, foot + 1.0, z1 - back + 0.2), Kit.M.PLAIN, HOLE)
		p.plate(Vector3(float(e) - 24.0, y + 11.0, z1 - back - 2.0), Vector3(float(e) + 24.0, y + 13.0, z1 - back + 1.4), DEEP, 0.7, 1.0)
	var cy: float = y + 14.0
	var from: float = x0
	while from < x1 - 4.0:      # 벽에 매단 전선
		var to: float = minf(from + d.randf_range(60.0, 110.0), x1)
		p.sag(Vector3(from, cy, z1 - back + 1.6), Vector3(to, cy, z1 - back + 1.6), d.randf_range(1.0, 3.4), 1.0, Parts.BLACK)
		k.block(Vector3(to - 1.0, cy - 2.0, z1 - back), Vector3(to + 1.0, cy + 2.4, z1 - back + 3.0), Kit.M.PAINT, {"tint": DEEP, "wear": 0.6})
		from = to
	k.uncard()
	settle(was)

# 끊어져 남은 승강장 조각. 토막 난 바닥판을 콘크리트 받침벽이 받친다. y 는 밟는 윗면이다. cut 은 slab() 과 같다.
# o: clear([[x0, x1], ...] 받침벽을 세우지 않을 구간. 대피 칸의 입구를 막지 않게 한다)
func fragment(x0: float, x1: float, y: float, foot: float, z0: float, z1: float = 6.4, cut: int = 0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	slab(x0, x1, y, z0, z1, cut, {"thick": 13.0, "bite": 20.0})
	var d: RandomNumberGenerator = dice(Vector3(x0, y, foot))
	var w: float = x1 - x0
	var n: int = maxi(1, int(w / 130.0))
	for i in n:
		var c: float = x0 + w * (float(i) + 0.5) / float(n) + d.randf_range(-10.0, 10.0)
		var half: float = d.randf_range(13.0, 19.0)
		var free: bool = true
		for q in o.get("clear", []):
			free = free and (c + half < float(q[0]) or c - half > float(q[1]))
		if not free:
			continue
		var mid := Vector3(c, (y + 11.0 + foot + 6.0) * 0.5, (z0 + z1) * 0.5 - 8.0)
		var body := Vector3(half, (foot + 6.0 - y - 11.0) * 0.5, (z1 - z0) * 0.5 - 12.0)
		_open(mid - body, mid + body, {"sides": "lr", "tol": 9.0})
		k.put(Kit.S.ROCK, mid, body, Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "a": Vector4(4.0, 14.0, 0.0, 0.0), "r": 1.0, "b": Vector4(0.0, 0.0, 1.0, 0.6)})
		_shut()
	settle(was)

# 바닥보다 높은 선로를 받치는 콘크리트 다리. 객차의 지붕이 홀 바닥에서 200px 넘게 올라가야 할 때 그 밑을 채운다. y 는 레일의 윗면, foot 은 홀의 바닥, z1 은 그 위에 세울 객차의 z1 과 같은 값이다.
# 선로까지 함께 놓는다. 자갈은 검게 눌러 두어 밟는 자리로 읽히지 않는다. 다리와 다리 사이에는 한 걸음 물러난 벽이 있어 요원이 그 앞에서 읽힌다.
# o: legs([x, ...] 다리의 자리. 없으면 100~150px 마다 어긋나게 세운다), half(다리의 반 폭 13), core(다리 사이를 막은 벽. true. false 면 뒤가 보인다), thick(보의 두께 20), third(셋째 레일. true), tint
func viaduct(x0: float, x1: float, y: float, foot: float, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Parts.CONC_DARK)
	var thick: float = float(o.get("thick", 20.0))
	var half: float = float(o.get("half", 13.0))
	var zc: float = z1 - CAR_Z
	var zf: float = zc + 42.0
	var zb: float = zc - 46.0
	var d: RandomNumberGenerator = dice(Vector3(x0, y, foot))
	var top: float = y + RAIL_TOP
	var low: float = top + 10.0 + thick
	track(x0, x1, top, zc, {"bed": 11.0, "wide": 39.0, "third": bool(o.get("third", true))})
	k.block(Vector3(x0, top + 10.0, zb), Vector3(x1, low, zf), Kit.M.CONCRETE, {"tint": tint * 0.86, "wear": 0.6, "r": 0.8, "b": Vector4(120.0, 0.0, 0.9, 0.6), "seed": 15, "takes": true})
	k.block(Vector3(x0, top + 1.0, zf - 4.0), Vector3(x1, top + 12.0, zf + 2.6), Kit.M.CONCRETE, {"tint": tint * 0.70, "wear": 0.8, "r": 1.0, "b": Vector4(96.0, 0.0, 0.9, 0.5), "seed": 16, "takes": true})      # 자갈을 막는 턱
	if bool(o.get("core", true)):
		k.block(Vector3(x0, low - 1.0, zc - 20.0), Vector3(x1, foot + 6.0, zc + 6.0), Kit.M.CONCRETE, {"tint": tint * 0.92, "b": Vector4(110.0, 0.0, 1.0, 0.7), "seed": 17, "takes": true})
	var legs: Array = o.get("legs", [])
	if legs.is_empty():
		var at: float = x0 + d.randf_range(34.0, 60.0)
		while at < x1 - half - 6.0:
			legs.append(at)
			at += d.randf_range(100.0, 150.0)
	for e in legs:      # 다리와 그 머리. 머리는 보를 넓게 받친다
		var c: float = float(e)
		k.block(Vector3(c - half, low + 7.0, zb + 6.0), Vector3(c + half, foot + 6.0, zf - 9.0), Kit.M.CONCRETE, {"tint": tint * d.randf_range(0.70, 0.84), "wear": 0.8, "r": 2.0, "b": Vector4(0.0, 0.0, 1.0, 0.7), "takes": true})
		k.put(Kit.S.TAPER, Vector3(c, low + 4.0, (zb + zf) * 0.5), Vector3(half + 9.0, 5.0, (zf - zb) * 0.5 - 2.0), Kit.M.CONCRETE, {"tint": tint * 0.66, "wear": 0.8, "a": Vector4(1.0, half / (half + 9.0), 0.0, 1.0), "b": Vector4(0.0, 0.0, 0.9, 0.5)})
		k.mark(Kit.K.DAMP, Vector3(c, foot - 9.0, zf - 9.0), Vector2(half, 14.0), Kit.F.WALL, Color.BLACK, 0.5)
	# 보의 앞면을 따라가는 전선관과 물 빠지는 관. 관은 다리 옆을 타고 바닥으로 내려간다
	p.pipe(Vector3(x0, low - 6.0, zf + 2.0), Vector3(x1, low - 6.0, zf + 2.0), 1.6, DEEP * 1.5, 58.0, 0.6)
	for i in legs.size():
		if i % 2 == 0:
			var px: float = float(legs[i]) + half + 5.0
			run([Vector3(px, top + 9.0, zf + 4.6), Vector3(px, foot - 5.0, zf + 4.6), Vector3(px + 9.0, foot - 2.0, zf + 9.0)], 2.2, {"tint": DARK * 0.9, "wear": 0.6, "bend": 4.0, "ring": 44.0})
			p.plate(Vector3(px - 4.0, top + 7.0, zf + 1.0), Vector3(px + 4.0, top + 12.0, zf + 7.4), DARK * 0.8, 0.6, 1.0)
			k.mark(Kit.K.RUN, Vector3(px, low - 8.0, zf), Vector2(11.0, 14.0), Kit.F.WALL, Color(0.060, 0.044, 0.032), 0.55, Vector4(5.0, 0.3, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3((x0 + x1) * 0.5, low - thick * 0.5, zf), Vector2((x1 - x0) * 0.5, thick * 0.6), Kit.F.WALL, Color(0.034, 0.032, 0.029), 0.55, Vector4(9.0, 0.5, 0.0, 0.0))
	settle(was)

# 끊어진 고가의 끝. 부서진 보에서 철근이 나오고, 떠받치던 것이 사라진 레일 두 줄이 허공으로 나와 휘어 있다.
# x 는 viaduct 가 끝난 자리, side 는 뜯긴 쪽(1 오른쪽, -1 왼쪽)이고, y 와 z1 은 viaduct 와 같다. o: bite(뜯긴 깊이 28), thick(20), tint, rails(레일이 나온 길이 54. 0 이면 없음)
func viaduct_end(x: float, y: float, z1: float = 6.4, side: float = 1.0, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", Parts.CONC_DARK)
	var bite: float = float(o.get("bite", 28.0))
	var zc: float = z1 - CAR_Z
	var top: float = y + RAIL_TOP
	var low: float = top + 10.0 + float(o.get("thick", 20.0))
	var lo := Vector3(minf(x, x + bite * side), top + 1.0, zc - 46.0)
	var hi := Vector3(maxf(x, x + bite * side), low, zc + 44.6)
	k.mass(lo, hi, {"sides": "rt" if side > 0.0 else "lt", "hollow": true})
	k.put(Kit.S.RAGGED, (lo + hi) * 0.5 - Vector3(3.0 * side, 0.0, 0.0), (hi - lo) * 0.5 + Vector3(3.0, 0.0, 0.0), Kit.M.CONCRETE, {"rot": Vector3(0.0, 0.0 if side > 0.0 else 180.0, 0.0), "tint": tint * 0.74, "wear": 0.8, "r": 0.8, "a": Vector4(bite, 12.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.9, 0.5), "takes": true})
	k.close()
	var was: int = k._p.size()
	for e in [[top + 13.0, 7], [low - 6.0, 8]]:
		rebars(Vector3(x + bite * 0.35 * side, float(e[0]), zc - 38.0), Vector3(x + bite * 0.35 * side, float(e[0]), zc + 38.0), Vector3(side, 0.16, 0.0), 34.0, int(e[1]), 1.0, 0.7)
	var long_: float = float(o.get("rails", 54.0))
	if long_ > 0.0:
		for s in [-1.0, 1.0]:
			var a := Vector3(x - 8.0 * side, y + 3.0, zc + GAUGE * 0.5 * float(s))
			var b: Vector3 = a + Vector3(long_ * 0.62 * side, 2.0, 0.0)
			var c: Vector3 = b + Vector3(long_ * (0.40 + 0.16 * float(s)) * side, 11.0 + 4.0 * float(s), 3.0 * float(s))
			bar(a, b, 1.5, 2.8, RUSTY * 0.8, Kit.M.RUST)
			bar(b, c, 1.5, 2.8, RUSTY * 0.8, Kit.M.RUST)
	settle(was)

# 개찰구 한 줄. 기계와 기계 사이로 한 사람씩 지나고, 그 사이를 막는 날개가 달려 있다. xs 는 기계의 가운데, y 는 바닥, z 는 기계의 앞 끝이다.
# o: open([차례, ...] 날개가 열린 채 멈춘 자리), tint, deep(기계의 길이 50)
func gates(xs: Array, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.150, 0.158, 0.158))
	var deep: float = float(o.get("deep", 50.0))
	var open_: Array = o.get("open", [])
	for i in xs.size():
		var x: float = float(xs[i])
		_open(Vector3(x - 6.6, y - 33.0, z - deep - 0.6), Vector3(x + 6.6, y, z + 0.6), {"sides": "lrt"})      # 윗면이 좁고 길어서 따로 적어야 구워진다
		k.block(Vector3(x - 6.0, y - 31.0, z - deep), Vector3(x + 6.0, y, z), Kit.M.PAINT, {"tint": tint, "wear": 0.5, "r": 2.4, "b": Vector4(0.7, 0.0, 0.0, 0.2), "takes": true})
		k.block(Vector3(x - 6.6, y - 33.0, z - deep - 0.6), Vector3(x + 6.6, y - 30.4, z + 0.6), Kit.M.PAINT, {"tint": tint * 0.5, "wear": 0.5, "r": 1.0, "b": Vector4(0.6, 0.0, 0.0, 0.8)})
		k.block(Vector3(x - 3.6, y - 27.0, z - 1.0), Vector3(x + 3.6, y - 20.0, z + 0.4), Kit.M.PLAIN, HOLE)
		k.block(Vector3(x - 7.0, y - 3.0, z - deep - 1.0), Vector3(x + 7.0, y, z + 1.0), Kit.M.PAINT, {"tint": tint * 0.4, "wear": 0.7})
		_shut()
		if i + 1 < xs.size() and float(xs[i + 1]) - x < 48.0:
			var gap: float = float(xs[i + 1]) - x - 12.0
			for s in [-1.0, 1.0]:
				var hinge: float = x + 6.0 if float(s) < 0.0 else float(xs[i + 1]) - 6.0
				var reach: float = gap * 0.47 * (0.3 if open_.has(i) else 1.0)
				p.plate(Vector3(minf(hinge, hinge - reach * float(s)), y - 27.0, z - deep * 0.5 - 1.0), Vector3(maxf(hinge, hinge - reach * float(s)), y - 9.0, z - deep * 0.5 + 1.0), tint * 0.72, 0.5)
	settle(was)

# 천장에 매단 역 시계. 멈춘 지 오래되어 바늘이 그대로다. x, y 는 가운데, top 은 매단 천장의 y 다. hour 와 minute 은 바늘이 멈춘 시각이다.
func clock(x: float, y: float, z: float, r: float, top: float, hour: float, minute: float) -> void:
	var was: int = k._p.size()
	for s in [-1.0, 1.0]:
		dull(Vector3(x + r * 0.42 * float(s), top, z - 4.0), Vector3(x + r * 0.42 * float(s), y - r * 0.92, z - 4.0), 1.1)
	disc(Vector3(x, y, z - 3.0), r + 3.0, 4.0, Kit.M.PAINT, {"tint": DARK, "wear": 0.55, "r": 0.8})
	disc(Vector3(x, y, z + 1.2), r, 0.6, Kit.M.PLAIN, {"tint": Color(0.36, 0.35, 0.31), "b": Vector4(0.35, 0.0, 0.0, 0.0), "takes": true})
	for i in 12:
		var a: float = TAU * float(i) / 12.0
		var d := Vector3(sin(a), -cos(a), 0.0)
		var long_: float = 0.24 if i % 3 == 0 else 0.13
		bar(Vector3(x, y, z + 2.0) + d * r * (0.92 - long_), Vector3(x, y, z + 2.0) + d * r * 0.92, r * (0.050 if i % 3 == 0 else 0.030), 0.3, Parts.INK, Kit.M.PLAIN)
	for e in [[TAU * (hour + minute / 60.0) / 12.0, 0.52, 0.055], [TAU * minute / 60.0, 0.80, 0.036]]:
		var d := Vector3(sin(float(e[0])), -cos(float(e[0])), 0.0)
		bar(Vector3(x, y, z + 2.6) - d * r * 0.14, Vector3(x, y, z + 2.6) + d * r * float(e[1]), r * float(e[2]), 0.3, Parts.INK, Kit.M.PLAIN)
	disc(Vector3(x, y, z + 3.0), r * 0.07, 0.5, Kit.M.PLAIN, {"tint": Parts.INK})
	k.mark(Kit.K.RUN, Vector3(x, y, z + 1.8), Vector2(r * 0.9, r * 0.9), Kit.F.WALL, Color(0.10, 0.080, 0.055), 0.6, Vector4(5.0, 0.3, 0.0, 0.0))
	settle(was)

# 타일을 붙인 네모 기둥. 아래에 굽도리가 있고 모서리에 쇠를 댔다.
func column(x: float, y0: float, y1: float, z: float, half: float = 17.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.46, 0.45, 0.40))
	k.block(Vector3(x - half, y0, z - half), Vector3(x + half, y1, z + half), Kit.M.TILE, {"tint": tint, "r": 0.8, "b": o.get("b", Vector4(0.0, 0.0, 0.9, 0.30)), "takes": true})
	k.block(Vector3(x - half - 1.4, y1 - 13.0, z - half - 1.4), Vector3(x + half + 1.4, y1, z + half + 1.4), Kit.M.TILE, {"tint": Color(0.060, 0.085, 0.100), "r": 0.5, "b": Vector4(9.0, 6.4, 1.0, 0.15)})
	k.block(Vector3(x - half - 2.0, y0, z - half - 2.0), Vector3(x + half + 2.0, y0 + 6.0, z + half + 2.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "b": Vector4(0.0, 0.0, 0.8, 0.6)})
	for s in [-1.0, 1.0]:
		k.bar(Kit.S.ANGLE, Vector3(x + (half + 0.2) * float(s), y0 + 6.0, z + half + 0.2), Vector3(x + (half + 0.2) * float(s), y1 - 13.0, z + half + 0.2), 2.0, 2.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.5, "a": Vector4(0.5, 0.0, 0.0, 0.0), "b": Vector4(0.4, 0.0, 0.0, 0.0)}, 180.0 if float(s) > 0.0 else 90.0)
	settle(was)

# 역의 긴 의자
func bench(x: float, y: float, z: float, long_: float = 58.0) -> void:
	var was: int = k._p.size()
	for s in [-0.72, 0.70]:
		var lx: float = x + long_ * 0.5 * float(s)
		bar(Vector3(lx, y, z + 1.0), Vector3(lx, y - 13.0, z + 1.0), 1.4, 5.0, DARK)
		bar(Vector3(lx, y - 13.0, z - 5.0), Vector3(lx, y - 28.0, z - 9.0), 1.2, 1.2, DARK)
	for i in 3:
		k.block(Vector3(x - long_ * 0.5, y - 15.0, z - 5.0 + 5.4 * float(i)), Vector3(x + long_ * 0.5, y - 13.0, z - 0.4 + 5.4 * float(i)), Kit.M.BOARD, {"tint": WOOD * 0.5, "b": Vector4(0.0, 0.8, 0.0, 0.0), "r": 0.5})
	for i in 2:
		k.put(Kit.S.BOX, Vector3(x, y - 20.0 - 6.4 * float(i), z - 6.0 - 1.4 * float(i)), Vector3(long_ * 0.5, 2.5, 0.9), Kit.M.BOARD, {"rot": Vector3(-13.0, 0.0, 0.0), "tint": WOOD * 0.55, "b": Vector4(0.0, 0.8, 0.0, 0.0), "r": 0.4})
	settle(was)

# 타일 벽의 둥근 역 표지. 금빛 테를 두른 모자이크이고, 가장자리에 도자기 테가 도드라져 있다. x, y 는 가운데, z 는 벽면이다.
# o: tint(바탕의 색), gone(떨어진 정도 0.16), core(가운데 원의 크기 0.55), band(양옆으로 뻗는 띠의 반 길이. 0 이면 없음)
func roundel(x: float, y: float, z: float, r: float = 46.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.060, 0.110, 0.150))
	var band: float = float(o.get("band", 0.0))
	if band > 0.0:
		for s in [-1.0, 1.0]:
			var a: float = x + (r - 3.0) * float(s)
			var b: float = x + band * float(s)
			k.block(Vector3(minf(a, b), y - r * 0.30, z - 1.0), Vector3(maxf(a, b), y + r * 0.30, z + 0.9), Kit.M.TILE, {"tint": tint * 1.5, "b": Vector4(7.6, 7.6, 0.8, 0.22), "r": 0.3})
	k.put(Kit.S.CYL, Vector3(x, y, z + 0.2), Vector3(r, 1.0, r), Kit.M.CONCRETE, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.CONC_DARK * 0.8, "takes": true})
	k.mark(Kit.K.MOSAIC, Vector3(x, y, z + 1.2), Vector2(r - 1.0, r - 1.0), Kit.F.WALL, tint, 1.0, Vector4(0.0, float(o.get("gone", 0.16)), float(o.get("core", 0.55)), 0.0))
	k.put(Kit.S.TUBE, Vector3(x, y, z + 0.8), Vector3(r + 3.4, 1.7, r + 3.4), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.150, 0.120, 0.072), "wear": 0.35, "r": 0.8, "a": Vector4(4.4, 0.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.0, 0.2)})
	settle(was)

# ── 터널 ──────────────────────────────────────────────────

# 벽과 천장이 만나는 귀퉁이를 둥글게 메운 콘크리트. x0~x1 로 길게 이어진다. (y0, z0) 이 벽과 천장이 만나는 모서리다.
# 굽은 면은 깊이가 하나가 아니다. 한 장으로 구우면 화면 끝에서 벽과 6px 까지 어긋나 미끄러지므로, 앞뒤로 16px 마다 가로로 잘라 저마다의 깊이에 둔다.
# 맨 아랫줄은 벽에 거의 붙은 채 길게 이어지므로 한 번 더 나눈다.
# o 에는 재질값을 준다. bore 는 파낸 원통의 반지름이다(r). r 보다 작게 주면 그만큼 안쪽으로 나온 테가 된다(rib).
# from 은 벽에서 이만큼 나온 데부터 짓는다(0). 벽보다 앞으로 나온 벽기둥 위로 천장을 잇는 자리에서, 기둥에 묻히는 몫을 빼려고 쓴다.
func haunch(x0: float, x1: float, y0: float, z0: float, r: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var bore: float = float(o.get("bore", r))
	var skip: float = maxf(r - bore, float(o.get("from", 0.0)))      # 테의 두께. 이 깊이까지는 곧은 기둥이 맡는다
	var opt: Dictionary = {"rot": Vector3(0.0, 90.0, 0.0), "tint": Parts.CONC_DARK * 0.9, "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true}
	opt.merge(o, true)
	var many: int = maxi(1, int(ceil(r / float(o.get("step", 16.0)))))
	var low: float = y0 + r      # 이 줄의 아래 끝
	var cuts: Array = [skip, skip + r * 0.3 / float(many)]
	for i in many:
		var to: float = r * float(i + 1) / float(many)
		if to > float(cuts[-1]) + 2.0:
			cuts.append(to)
	for i in cuts.size() - 1:
		var za: float = float(cuts[i])
		var zb: float = float(cuts[i + 1])
		var high: float = y0 + r - sqrt(maxf(0.0, bore * bore - (r - zb) * (r - zb)))
		if i == cuts.size() - 2:
			high = y0
		# 상자에서 원통을 파낸 도형이다. 파낸 자리는 어느 줄에서나 같은 원통(y0 + r, z0 + r)이다. 
		# 상자는 아랫줄이 끝난 깊이에서 시작한다. 벽에서부터 채우면 줄마다 아래로 잘린 면이 제 그림에 검게 담겨 아랫줄을 덮는다
		var half := Vector3((zb - za) * 0.5 + 1.0, (low - high) * 0.5, (x1 - x0) * 0.5)
		var at := Vector3((x0 + x1) * 0.5, (low + high) * 0.5, z0 + (za + zb) * 0.5)
		opt["a"] = Vector4(at.z - (z0 + r), y0 + r - at.y, bore, 0.0)
		k.card(z0 + (za + zb) * 0.5)
		k.put(Kit.S.HOLED, at, half, int(o.get("mat", Kit.M.CONCRETE)), opt.duplicate())
		k.uncard()
		low = high
	settle(was)

# 터널의 단면을 받치는 뼈대 하나. 뒷벽의 기둥, 둥근 귀퉁이, 천장의 보가 한 몸이다. x 는 가운데, y0 은 천장, y1 은 바닥, z0 은 벽면이다.
# 눈에 세로줄로 읽히므로 같은 간격으로 늘어놓지 않는다.
# o: half(반 폭 11), thick(벽에서 나온 두께 13), r(귀퉁이의 반지름 70), z1(보가 앞으로 나온 끝 -4), steel(true 면 H형강을 이어 세운다), tint
#    leg(기둥의 오른쪽 반 폭. 칸을 파낸 벽에 묻히는 뼈대는 줄여서 기둥이 칸 속으로 튀어나오지 않게 한다)
#    cap(굽은 천장이 여기서 끝나면 잘린 끝이 보는 쪽. 1 오른쪽, -1 왼쪽), from(그 끝을 막는 면이 시작하는 깊이. 벽보다 앞으로 나온 기둥이 곁에 있으면 그 앞면의 z)
func rib(x: float, y0: float, y1: float, z0: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var w: float = float(o.get("half", 11.0))
	var t: float = float(o.get("thick", 13.0))
	var r: float = float(o.get("r", 70.0))
	var z1: float = float(o.get("z1", -4.0))
	k.block(Vector3(x - w - 0.4, y0, z1), Vector3(x + w + 0.4, y0 + t + 0.4, z1 + 0.8), Kit.M.PLAIN, HOLE)      # 앞 끝은 검게 덮는다. 밝으면 천장에 매달린 상자로 보인다
	if bool(o.get("steel", false)):
		var tint: Color = o.get("tint", RUSTY * 0.7)
		var lo := Vector3(x, y1, z0 + 8.0)
		var hip := Vector3(x, y0 + r, z0 + 8.0)
		p.beam(lo, hip, 6.0, 7.0, tint, 0.8, 0.0, 1.2, 1.5)
		k.put(Kit.S.BOX, hip, Vector3(8.0, 1.2, 9.0), Kit.M.RUST, {"rot": Vector3(-20.0, 0.0, 0.0), "tint": tint * 0.8})
		base(lo, 10.0, tint)
		settle(was)
		# 천장을 따라 굽은 어깨. 앞으로 180px 넘게 나오므로 한 깊이에 담으면 화면 끝에서 기둥과 떨어져 보인다. 앞을 보는 날개를 따라 접힌 면으로 놓는다
		const TURNS: int = 6
		var skin_: Array = []      # 날개의 앞면을 위에서 아래로 적은 [y, z]
		for i in TURNS + 1:
			var turn: float = PI * 0.5 * (1.0 - float(i) / float(TURNS))
			skin_.append([y0 + r - (r - 15.0) * sin(turn), z0 + r - (r - 15.0) * cos(turn)])
		k.slope(x - 9.0, x + 9.0, skin_)
		for i in TURNS:
			var ends: Array[Vector3] = []
			for j in 2:
				var turn: float = PI * 0.5 * (1.0 - float(i + j) / float(TURNS))
				ends.append(Vector3(x, y0 + r - (r - 8.0) * sin(turn), z0 + r - (r - 8.0) * cos(turn)))
			var on: Vector3 = (ends[1] - ends[0]).normalized() * 1.2      # 꺾인 자리에 틈이 서지 않게 조금 겹친다
			p.beam(ends[0] - on, ends[1] + on, 6.0, 7.0, tint, 0.8, 0.0, 1.2, 1.5)
		k.unfold()
		return
	var opt: Dictionary = {"tint": o.get("tint", Parts.CONC_DARK), "r": 1.4, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true}
	var big: float = r + t
	k.block(Vector3(x - w, y0 + big, z0), Vector3(x + float(o.get("leg", w)), y1, z0 + t), Kit.M.CONCRETE, opt)
	k.block(Vector3(x - w, y0, z0 + big), Vector3(x + w, y0 + t, z1), Kit.M.CONCRETE, opt)
	haunch(x - w, x + w, y0, z0, big, opt.merged({"bore": r}))      # 뼈대 사이의 굽은 천장과 같은 깊이에서 썰려야 그림이 합쳐진다
	settle(was)
	# 옆면. 앞에서 본 토막만으로는 옆에서 볼 때 가장자리가 계단처럼 끊긴다
	var cap: int = int(o.get("cap", 0))
	for s in [-1, 1]:
		var at: float = x + w * float(s)
		var eye: float = clampf(at + 700.0 * float(s), float(k.view[0]) - 50.0, float(k.view[1]) + 50.0)
		if (eye - at) * float(s) < 70.0:
			continue
		var turned: Dictionary = opt.merged({"rot": Vector3(0.0, 90.0, 0.0), "r": 0.0}, true)
		var from: float = float(o.get("from", z0)) if cap == s else z0
		k.fold(Vector2(at, from), Vector2(at, z0 + big), y0, y0 + big if from > z0 + t else y1, eye)
		if cap == s:
			k.put(Kit.S.HOLED, Vector3(at - float(s), y0 + big * 0.5, z0 + big * 0.5), Vector3(big * 0.5, big * 0.5, 1.0), Kit.M.CONCRETE, turned.merged({"a": Vector4(-big * 0.5, big * 0.5, r, 0.0)}, true))
		else:
			k.put(Kit.S.ARCH, Vector3(at - float(s), y0 + big * 0.5, z0 + big), Vector3(big, big * 0.5, 1.0), Kit.M.CONCRETE, turned.merged({"a": Vector4(t, big, 0.0, 0.0)}, true))
		if from <= z0 + t:
			k.block(Vector3(at - 1.0 - float(s), y0 + big, z0), Vector3(at + 1.0 - float(s), y1, z0 + t), Kit.M.CONCRETE, opt)
		k.unfold()

# 벽에 뚫린 아치 통로. 양옆으로 r + 24, 바닥에서 leg + r + 24 까지의 벽을 이 조각이 대신한다. 대신한 네모를 돌려주므로 wall_with 의 gaps 에 넘긴다.
# x 는 가운데, y 는 바닥, z 는 벽면, r 은 아치의 반지름, leg 는 곧은 기둥의 높이, deep 은 통로의 깊이다. 통로 너머는 부르는 쪽이 세운다.
# o: mat(Kit.M.CONCRETE), tint, ring(테의 재질. Kit.M.CONCRETE), b, skin(벽의 재질값)
# 안쪽 면은 앞뒤로 썰어 저마다의 깊이에 둔다(_throat). 정면에서 본 한 장에 담으면 옆에서 볼 때 두꺼운 벽이 판자처럼 보인다.
func portal(x: float, y: float, z: float, r: float = 40.0, leg: float = 46.0, deep: float = 90.0, o: Dictionary = {}) -> Rect2:
	var was: int = k._p.size()
	var w: float = r + 24.0
	var h: float = (leg + r + 24.0) * 0.5
	var mat: int = int(o.get("mat", Kit.M.CONCRETE))
	var face: Dictionary = {"tint": o.get("tint", Parts.CONC_DARK), "a": Vector4(0.0, h - leg, r, leg + 4.0), "b": o.get("b", Vector4(0.0, 0.0, 0.9, 0.7)), "takes": true}.merged(o.get("skin", {}), true)
	k.put(Kit.S.HOLED, Vector3(x, y - h, z - 1.5), Vector3(w, h, 1.5), mat, face)      # 벽의 앞면. 속은 _throat 가 짓는다
	_throat(x, y, z - 3.0, r, leg, deep - 3.0, mat, face)
	var ring: int = int(o.get("ring", Kit.M.CONCRETE))
	var th: float = 9.0
	k.put(Kit.S.ARCH, Vector3(x, y - leg - (r + th) * 0.5, z + 0.6), Vector3(r + th, (r + th) * 0.5, 2.8), ring, {"tint": Parts.CONC_DARK * 0.8 if ring == Kit.M.CONCRETE else Color(0.140, 0.093, 0.076), "a": Vector4(th, r + th, 0.0, 0.0), "r": 0.6, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.7)})
	for s in [-1.0, 1.0]:
		k.block(Vector3(x + (r + th * 0.5) * float(s) - th * 0.5, y - leg, z - 2.0), Vector3(x + (r + th * 0.5) * float(s) + th * 0.5, y, z + 3.4), ring, {"tint": Parts.CONC_DARK * 0.8 if ring == Kit.M.CONCRETE else Color(0.140, 0.093, 0.076), "r": 0.6, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.7)})
	settle(was)
	return Rect2(x - w, y - h * 2.0, w * 2.0, h * 2.0)

# 아치 통로의 안쪽 면. 굽은 면은 판 한 장에 담기지 않으므로 앞뒤로 10px 마다 썬다. 썬 토막마다 테두리가 온전한 원이라 옆에서 보아도 계단이 지지 않는다.
# 토막은 그 면이 가장 넓게 보이는 자리에서 굽는다. 카메라가 그보다 가까우면 앞 토막이 뒤 토막을 조금 더 덮을 뿐이라 틈이 나지 않는다.
func _throat(x: float, y: float, z: float, r: float, leg: float, deep: float, mat: int, look: Dictionary) -> void:
	const RIM: float = 3.0      # 토막의 두께. 이보다 바깥은 앞 토막에 늘 가려진다
	var cy: float = y - leg
	var many: int = maxi(1, int(ceilf(deep / 10.0)))
	var step: float = deep / float(many)
	var top: float = cy - r - RIM
	for s in [-1.0, 1.0]:
		var side: float = float(s)
		var edge: float = x + r * side
		var eye: float = clampf(edge - 780.0 * side, float(k.view[0]) - 50.0, float(k.view[1]) + 50.0)
		if (edge - eye) * side < 70.0:      # 카메라가 다니는 어디에서도 보이지 않는 쪽
			continue
		var out: float = x + (r + RIM) * side
		var at := Vector3((x + out) * 0.5, (top + y) * 0.5, 0.0)
		var ring: Dictionary = look.duplicate()
		ring["a"] = Vector4(x - at.x, cy - at.y, r, leg + 4.0)
		for i in many:
			at.z = z - step * (float(i) + 0.5)
			k.fold(Vector2(minf(x, out), at.z), Vector2(maxf(x, out), at.z), top, y, eye)
			k.put(Kit.S.HOLED, at, Vector3((r + RIM) * 0.5, (y - top) * 0.5, step * 0.5), mat, ring)
			k.unfold()
	# 빛을 막는 벽의 속. 구멍을 조금 크게 뚫어 토막의 안쪽 면이 드러나게 한다
	var w: float = r + 24.0
	var h: float = (leg + r + 24.0) * 0.5
	var body: Dictionary = look.duplicate()
	body["a"] = Vector4(0.0, h - leg, r + 1.5, leg + 4.0)
	k.unseen()
	k.put(Kit.S.HOLED, Vector3(x, y - h, z - deep * 0.5), Vector3(w, h, deep * 0.5), mat, body)
	k.unfold()

# 벽에 뚫린 둥근 구멍에 멈춰 선 큰 환풍기. 날개 사이로 환기 갱의 빛이 새어 나온다. x, y 는 가운데, z 는 벽면, r 은 구멍의 반지름이다.
# 양옆과 위아래로 r + 26 의 벽을 이 조각이 대신한다. 대신한 네모를 돌려주므로 wall_with 의 gaps 에 넘긴다. 구멍 너머의 방과 빛은 부르는 쪽이 세운다.
# o: deep(벽의 두께 40), blades(날개 수 6), turn(날개가 멈춘 각도), guard(앞의 철망. true), skin(벽의 재질값), steel(테의 색)
func ventilator(x: float, y: float, z: float, r: float = 88.0, o: Dictionary = {}) -> Rect2:
	var was: int = k._p.size()
	var deep: float = float(o.get("deep", 40.0))
	var w: float = r + 26.0
	var steel: Color = o.get("steel", Color(0.094, 0.104, 0.106))
	var look: Dictionary = {"tint": Parts.CONC_DARK, "b": Vector4(130.0, 96.0, 0.9, 0.7), "takes": true}.merged(o.get("skin", {}), true)
	k.put(Kit.S.HOLED, Vector3(x, y, z - deep * 0.5), Vector3(w, w, deep * 0.5), Kit.M.CONCRETE, look.merged({"a": Vector4(0.0, 0.0, r + 5.0, 0.0)}, true))
	var lie := Vector3(90.0, 0.0, 0.0)
	k.put(Kit.S.TUBE, Vector3(x, y, z - deep * 0.5), Vector3(r + 5.4, deep * 0.5, r + 5.4), Kit.M.IRON, {"rot": lie, "tint": steel * 0.72, "a": Vector4(5.0, 0.0, 0.0, 0.0), "b": Vector4(46.0, 40.0, 0.4, 0.5), "wear": 0.5})
	k.put(Kit.S.TUBE, Vector3(x, y, z + 1.6), Vector3(r + 15.0, 2.0, r + 15.0), Kit.M.PAINT, {"rot": lie, "tint": steel * 0.9, "wear": 0.6, "r": 0.5, "a": Vector4(15.0, 0.0, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
	for i in 16:
		var a: float = TAU * (float(i) + 0.5) / 16.0
		disc(Vector3(x + cos(a) * (r + 10.0), y + sin(a) * (r + 10.0), z + 3.8), 2.2, 1.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.36, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	settle(was)
	was = k._p.size()
	# 날개와 축. 뒤에서 모터가 받치고, 모터는 네 팔로 테에 매달려 있다
	var fz: float = z - deep * 0.42
	k.card(fz)
	k.put(Kit.S.FAN, Vector3(x, y, fz), Vector3(r * 0.965, r * 0.965, 4.0), Kit.M.PAINT, {"tint": steel * 0.62, "wear": 0.55, "a": Vector4(float(o.get("blades", 6)), r * 0.21, r * 0.17, 0.62), "rot": Vector3(0.0, 0.0, float(o.get("turn", 11.0))), "b": Vector4(0.8, 0.0, 0.0, 0.6)})
	disc(Vector3(x, y, fz + 5.0), r * 0.13, 1.6, Kit.M.PAINT, {"tint": steel * 0.8, "wear": 0.6})
	k.uncard()
	k.card(z - deep + 4.0)
	disc(Vector3(x, y, z - deep + 6.0), r * 0.24, 9.0, Kit.M.PAINT, {"tint": steel * 0.5, "wear": 0.6})
	for a in [38.0, 128.0, 218.0, 308.0]:
		var d := Vector3(cos(deg_to_rad(float(a))), sin(deg_to_rad(float(a))), 0.0)
		bar(Vector3(x, y, z - deep + 4.0) + d * r * 0.2, Vector3(x, y, z - deep + 4.0) + d * (r + 3.0), 3.6, 2.4, steel * 0.55, Kit.M.PAINT, {"wear": 0.6})
	k.uncard()
	if bool(o.get("guard", true)):
		k.card(z + 2.0)
		k.put(Kit.S.RINGS, Vector3(x, y, z + 2.0), Vector3(r + 1.0, r + 1.0, 1.4), Kit.M.PAINT, {"tint": DEEP, "wear": 0.6, "a": Vector4(r * 0.128, 0.62, 12.0, r * 0.13)})
		k.uncard()
	settle(was)
	return Rect2(x - w, y - w, w * 2.0, w * 2.0)

# 벽을 따라가는 전선 다발. 까치발마다 걸려 조금씩 처진다. 까치발의 간격은 고르지 않다.
# 양 끝은 벽의 접속함으로 들어간다. 화면 밖까지 이어지는 끝은 ends 로 끈다.
# o: n(가닥 수 4), gap(가닥 사이 6), r(1.5), ends([왼쪽, 오른쪽] 끝에 접속함을 두는가. [true, true])
func cables(x0: float, x1: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var n: int = int(o.get("n", 4))
	var gap: float = float(o.get("gap", 6.0))
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z))
	var stops: Array = [x0]
	var x: float = x0 + d.randf_range(20.0, 60.0)
	while x < x1 - 20.0:
		stops.append(x)
		x += d.randf_range(62.0, 128.0)
	stops.append(x1)
	var ends: Array = o.get("ends", [true, true])
	for i in 2:
		if bool(ends[i]):
			var ex: float = x0 if i == 0 else x1
			p.cabinet(Vector3(ex - 11.0, y - 9.0, z), Vector3(ex + 11.0, y + gap * float(n - 1) + 11.0, z + 9.0), DARK * 1.2)
	for i in range(1, stops.size() - 1):
		var sx: float = float(stops[i])
		bar(Vector3(sx, y - 4.0, z + 1.0), Vector3(sx, y + gap * float(n - 1) + 5.0, z + 1.0), 1.3, 0.8, DEEP)
		for j in n:
			bar(Vector3(sx, y + gap * float(j) + 1.8, z + 1.0), Vector3(sx, y + gap * float(j) + 0.6, z + 5.6), 1.0, 0.6, DEEP)
	for j in n:
		var r: float = float(o.get("r", 1.5)) * d.randf_range(0.75, 1.25)
		var tint: Color = Parts.BLACK * d.randf_range(0.9, 2.0)
		for i in stops.size() - 1:
			var a: float = float(stops[i])
			var b: float = float(stops[i + 1])
			p.sag(Vector3(a, y + gap * float(j), z + 3.4), Vector3(b, y + gap * float(j), z + 3.4), d.randf_range(0.2, 3.6) + (b - a) * 0.012, r, tint)
	settle(was)

# 신호등 기둥. 등은 모두 꺼져 있다. 켜진 신호는 게임 장치가 따로 그린다. y 는 땅, h 는 등판의 가운데까지의 높이다.
# o: hang(true 면 y 를 천장으로 보고 아래로 매단다), dir(등판이 보는 쪽. 0 앞, 1 오른쪽, -1 왼쪽), ladder(true)
func semaphore(x: float, y: float, z: float, h: float = 110.0, o: Dictionary = {}) -> Vector3:
	var was: int = k._p.size()
	var hang: bool = bool(o.get("hang", false))
	var at := Vector3(x, y + h if hang else y - h, z)
	var turn: float = 78.0 * float(o.get("dir", 0.0))
	if hang:
		post(x, y, at.y, z - 4.0, 1.9, DARK)
		p.plate(Vector3(x - 6.0, y, z - 10.0), Vector3(x + 6.0, y + 2.0, z + 2.0), DARK, 0.6)
	else:
		base(Vector3(x, y, z - 4.0), 8.0, DARK)
		post(x, at.y - 24.0, y, z - 4.0, 2.4, DARK)
		p.cabinet(Vector3(x - 7.0, y - 24.0, z - 2.0), Vector3(x + 7.0, y - 7.0, z + 5.0), DARK * 1.3)
		if bool(o.get("ladder", true)):
			p.ladder(x, at.y + 10.0, y - 26.0, z - 10.0, 5.0, DARK)
	var q := Quaternion(Vector3.UP, deg_to_rad(turn))
	var put_: Callable = func(shape: int, off: Vector3, half: Vector3, mat: int, opt: Dictionary, rot: Quaternion) -> void:
		var e: Dictionary = opt.duplicate()
		e["quat"] = q * rot
		k.put(shape, at + q * off, half, mat, e)
	put_.call(Kit.S.BOX, Vector3(0.0, 0.0, -1.6), Vector3(10.5, 23.0, 0.8), Kit.M.PAINT, {"tint": Color(0.022, 0.022, 0.023), "wear": 0.6, "r": 0.8, "b": Vector4(0.9, 0.0, 0.0, 0.0)}, Quaternion.IDENTITY)
	put_.call(Kit.S.BOX, Vector3(0.0, 0.0, 1.4), Vector3(6.4, 19.0, 3.0), Kit.M.PAINT, {"tint": Color(0.030, 0.031, 0.032), "wear": 0.6, "r": 1.0, "b": Vector4(0.9, 0.0, 0.0, 0.0)}, Quaternion.IDENTITY)
	var up := Quaternion(Vector3.RIGHT, PI * 0.5)
	for i in 3:
		var c := Vector3(0.0, -12.0 + 12.0 * float(i), 4.6)
		put_.call(Kit.S.CYL, c, Vector3(4.2, 0.5, 4.2), Kit.M.PLAIN, {"tint": [Color(0.060, 0.012, 0.010), Color(0.055, 0.034, 0.010), Color(0.010, 0.038, 0.030)][i], "b": Vector4(0.0, 0.0, 0.0, 0.0), "takes": false}, up)
		put_.call(Kit.S.TUBE, c + Vector3(0.0, -0.6, 4.2), Vector3(5.0, 4.0, 5.0), Kit.M.PAINT, {"tint": Color(0.024, 0.024, 0.025), "wear": 0.5, "a": Vector4(0.7, 0.0, 0.0, 0.0)}, up)
	settle(was)
	return at

# 벽에 붙은 대형 광고판의 틀. 판에는 옛 벽보가 겹겹이 찢겨 있고, 위의 등은 꺼져 있다. x, y 는 가운데, z 는 벽면이다. w 와 h 는 반 크기다.
# o: kind(벽보의 그림 1), tear(찢긴 정도 0.5), seed(4), lamps(위에 달린 꺼진 등의 수 2), tint(종이의 색), old(밑에 깔린 벽보의 색)
func ad_frame(x: float, y: float, z: float, w: float = 88.0, h: float = 44.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var seed_: float = float(o.get("seed", 4.0))
	k.card(z + 5.0)      # 판과 틀과 말린 종이는 서로 파고들므로 한 장에 담는다
	k.block(Vector3(x - w, y - h, z), Vector3(x + w, y + h, z + 3.0), Kit.M.GALV, {"tint": Parts.ZINC * 0.34, "b": Vector4(0.45, 0.0, 0.0, 0.0), "takes": true})
	k.mark(Kit.K.POSTER, Vector3(x, y, z + 3.0), Vector2(w - 5.0, h - 5.0), Kit.F.WALL, o.get("old", Color(0.200, 0.205, 0.200)), 0.75, Vector4(3.0, 0.30, 0.7, seed_ + 11.0))
	k.mark(Kit.K.POSTER, Vector3(x, y, z + 3.0), Vector2(w - 5.0, h - 5.0), Kit.F.WALL, o.get("tint", Color(0.36, 0.33, 0.27)), 0.85, Vector4(float(o.get("kind", 1.0)), float(o.get("tear", 0.5)), 0.9, seed_))
	k.mark(Kit.K.RUN, Vector3(x + w * 0.3, y + 2.0, z + 3.0), Vector2(w * 0.4, h * 0.9), Kit.F.WALL, Color(0.050, 0.046, 0.038), 0.5, Vector4(7.0, 0.4, 0.0, 0.0))
	for e in [Vector4(-w - 3.0, -h - 3.0, w + 3.0, -h + 1.6), Vector4(-w - 3.0, h - 1.6, w + 3.0, h + 3.0), Vector4(-w - 3.0, -h, -w + 1.6, h), Vector4(w - 1.6, -h, w + 3.0, h)]:
		var v: Vector4 = e
		k.block(Vector3(x + v.x, y + v.y, z), Vector3(x + v.z, y + v.w, z + 6.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.42, "r": 0.7, "b": Vector4(0.45, 0.0, 0.0, 0.0)})
	# 뜯겨 말려 내려온 종이 한 자락
	var fx: float = x + w * 0.42
	k.put(Kit.S.CLOTH, Vector3(fx, y + h * 0.18, z + 7.0), Vector3(w * 0.15, h * 0.40, 2.6), Kit.M.PLAIN, {"rot": Vector3(-17.0, 0.0, 6.0), "tint": Color(0.230, 0.210, 0.170), "a": Vector4(7.0, 1.8, 0.0, 0.0), "takes": false})
	k.uncard()
	var n: int = int(o.get("lamps", 2))
	for i in n:
		var lx: float = x + w * (2.0 * (float(i) + 0.5) / float(n) - 1.0)
		run([Vector3(lx, y - h - 1.0, z + 1.0), Vector3(lx, y - h - 9.0, z + 1.0), Vector3(lx, y - h - 9.0, z + 15.0)], 0.9, {"bend": 4.0, "tint": DEEP})
		k.put(Kit.S.CYL, Vector3(lx, y - h - 8.0, z + 16.0), Vector3(2.6, 13.0, 2.6), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": DEEP, "wear": 0.6})
	settle(was)

# ── 등 ────────────────────────────────────────────────────

# 꺼진 형광등. 천장(top)에서 두 줄로 매달려 있고, fallen 이면 한쪽 줄이 끊겨 기울어 있다. x 는 가운데, y 는 등의 높이다.
func dead_tube(x: float, y: float, z: float, top: float, half: float = 42.0, fallen: bool = false) -> void:
	var was: int = k._p.size()
	var tilt: float = 13.0 if fallen else 0.0
	var d := Vector3(cos(deg_to_rad(tilt)), sin(deg_to_rad(tilt)), 0.0)
	var a: Vector3 = Vector3(x - half * 0.72, y, z)
	var c: Vector3 = a + d * half * 0.72
	k.put(Kit.S.TAPER, c, Vector3(half, 2.6, 5.4), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, tilt), "tint": Color(0.190, 0.188, 0.175), "wear": 0.55, "a": Vector4(0.97, 1.0, 0.0, 0.0), "b": Vector4(0.7, 0.0, 0.0, 1.0)})
	for s in [-1.0, 1.0]:
		k.put(Kit.S.CYL, c + Vector3(0.0, 3.6, 2.3 * float(s)), Vector3(1.4, half * 0.92, 1.4), Kit.M.PLAIN, {"quat": Quaternion(Vector3.UP, d), "tint": Color(0.23, 0.23, 0.215), "takes": false})
	dull(Vector3(a.x, top, z), a, 0.8)
	var b: Vector3 = c + d * half * 0.72
	if fallen:
		p.sag(Vector3(b.x + 6.0, top, z), b, 8.0, 0.7, Parts.BLACK)
	else:
		dull(Vector3(b.x, top, z), b, 0.8)
	settle(was)

# 임시로 건 작업등 줄. hooks 는 줄을 건 자리(Vector3)의 배열이고, 줄은 그 사이에서 처진다. 등은 걸린 자리마다 하나씩 아래로 내려온다.
# on 은 켜진 등의 차례 배열이다. 비워 두면 모두 켠다. 켜진 등의 자리를 돌려준다.
# o: power(한 등의 세기 120), r(유리의 반지름 4.2), drop(줄에서 등까지 11), sag(16), group, shine(7)
func work_lights(hooks: Array, on: Array = [], o: Dictionary = {}) -> Array:
	var was: int = k._p.size()
	var out: Array = []
	var r: float = float(o.get("r", 4.2))
	var drop: float = float(o.get("drop", 11.0))
	for i in hooks.size():
		var at: Vector3 = hooks[i]
		if i < hooks.size() - 1:
			p.sag(at, hooks[i + 1], float(o.get("sag", 16.0)), 0.95, Parts.BLACK)
		dull(at - Vector3(0.0, 5.0, 0.0), at + Vector3(0.0, 1.0, 0.0), 0.9)
		if i == 0:
			continue
		var c: Vector3 = at + Vector3(0.0, drop + r, 0.0)
		p.rope(at, c - Vector3(0.0, r + 4.0, 0.0), 0.8, Parts.BLACK)
		post(c.x, c.y - r - 5.0, c.y - r + 0.6, c.z, 2.1, Parts.BLACK, Kit.M.RUBBER)
		var lit: bool = on.is_empty() or on.has(i)
		bulb(c, r, float(o.get("power", 120.0)) if lit else 0.0, {"shine": 7.0}.merged(o, true))
		for e in [Vector3(90.0, 0.0, 0.0), Vector3(0.0, 0.0, 90.0)]:      # 유리를 싼 철망
			k.put(Kit.S.TUBE, c, Vector3(r * 1.7, 0.45, r * 1.7), Kit.M.PAINT, {"rot": e, "tint": DEEP, "a": Vector4(0.8, 0.0, 0.0, 0.0)})
		k.put(Kit.S.TUBE, c, Vector3(r * 1.7, 0.45, r * 1.7), Kit.M.PAINT, {"tint": DEEP, "a": Vector4(0.8, 0.0, 0.0, 0.0)})
		if lit:
			out.append(c)
	settle(was)
	return out

# ── 계단과 갱구 ───────────────────────────────────────────

# 옆에서 보이는 계단. (x, y) 는 첫 단의 아래 끝, dir 은 오르는 쪽(1 오른쪽), n 은 단의 수다. 위 끝의 자리를 돌려준다.
# 앞쪽은 비스듬한 옆판이 단의 끝을 가리고, 그 밑은 한 걸음 물러난 벽이 채운다.
# blocked 를 켜면 위의 출구를 널로 막는다. 널 틈으로 바깥 가로등빛이 새어 단마다 줄무늬가 진다. 출구 너머의 빛은 콘크리트 통로가 감싼다.
# o: tread(9.6), rise(5.4), blocked(false), leak(새는 빛의 세기 2800), shaft(출구를 감싼 통로의 길이 150), group, tint
func stairs(x: float, y: float, z0: float, z1: float, n: int, dir: float = 1.0, o: Dictionary = {}) -> Vector3:
	var was: int = k._p.size()
	var tread: float = float(o.get("tread", 9.6))
	var rise: float = float(o.get("rise", 5.4))
	var tint: Color = o.get("tint", Parts.CONC_DARK * 0.9)
	var top := Vector3(x + tread * float(n) * dir, y - rise * float(n), (z0 + z1) * 0.5)
	var half := Vector3(tread * float(n) * 0.5, rise * float(n) * 0.5, (z1 - z0) * 0.5 - 2.0)
	# 단은 앞뒤로 다섯 토막쯤 나눠 토막마다 한 장에 담는다. 단마다 윗면을 따로 구우면 그림이 수십 장이 된다
	var cuts: int = maxi(1, int(ceil((z1 - 3.0 - z0) / 22.0)))
	for q in cuts:
		var za: float = lerpf(z0, z1 - 3.0, float(q) / float(cuts))
		var zb: float = lerpf(z0, z1 - 3.0, float(q + 1) / float(cuts))
		k.card(zb)
		for i in n:
			var a: float = x + tread * float(i) * dir
			var b: float = a + tread * 1.6 * dir
			k.block(Vector3(minf(a, b), y - rise * float(i + 1), za), Vector3(maxf(a, b), y - rise * float(i) + 2.0, zb), Kit.M.CONCRETE, {"tint": tint, "r": 0.5 if q == cuts - 1 else 0.0, "wear": 0.8 if q == cuts - 1 else 0.0, "seed": 31 + i, "b": Vector4(0.0, 0.0, 0.7, 0.5)})
		k.uncard()
	var slope := Vector3(tread * dir, -rise, 0.0).normalized()
	var side: Vector3 = Vector3(x + half.x * dir, y - half.y, z1 - 2.0) + Vector3(0.0, 7.0, 0.0)
	k.put(Kit.S.BOX, side, Vector3(half.length() + 6.0, 11.0, 2.0), Kit.M.CONCRETE, {"quat": Quaternion(Vector3.RIGHT if dir > 0.0 else Vector3.LEFT, slope), "tint": tint, "r": 0.8, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.5), "takes": true})
	var step: int = 3
	k.card(z1 - 5.0)
	for i in range(0, n, step):      # 옆판 밑을 채운 벽
		var a: float = x + tread * float(i + 1) * dir
		var b: float = top.x
		if absf(b - a) > 1.0 and (b - a) * dir > 0.0:
			k.block(Vector3(minf(a, b), y - rise * float(i + 1) + 7.0, z0), Vector3(maxf(a, b), y - rise * float(maxi(i + 1 - step, 0)) + 7.2, z1 - 5.0), Kit.M.CONCRETE, {"tint": tint * 0.62, "r": 0.0, "wear": 0.0, "b": Vector4(0.0, 0.0, 1.0, 0.6), "seed": 33})
	k.uncard()
	# 뒤쪽 벽의 손잡이
	var up := Vector3(0.0, -29.0, 0.0)
	dull(Vector3(x, y, z0 + 5.0) + up, Vector3(top.x, top.y, z0 + 5.0) + up, 1.3)
	for t in [0.08, 0.46, 0.90]:
		var c: Vector3 = Vector3(x, y, z0 + 5.0).lerp(Vector3(top.x, top.y, z0 + 5.0), float(t))
		dull(c + up, c + Vector3(0.0, -29.0, -5.0), 0.9)
	if bool(o.get("blocked", false)):
		var d: RandomNumberGenerator = dice(top)
		var bx: float = top.x + 3.0 * dir
		var z: float = z0
		k.fold(Vector2(bx - 1.0 * dir, z1 + 7.0), Vector2(bx - 1.0 * dir, z0), top.y - 96.0, top.y + 2.0)
		p.plate(Vector3(minf(top.x, top.x - 1.6 * dir), top.y - 95.0, z1 - 4.0), Vector3(maxf(top.x, top.x - 1.6 * dir), top.y + 1.5, z1 + 7.0), DARK, 0.7)      # 널을 박은 문틀. 앞벽과의 틈을 막아 안의 빛이 새지 않는다
		while z < z1 - 2.0:      # 출구를 막은 널. 틈이 고르지 않고 둘은 비스듬히 덧댔다
			var w: float = d.randf_range(9.0, 14.0)
			k.block(Vector3(bx - 1.0, top.y - 86.0 - d.randf_range(0.0, 6.0), z), Vector3(bx + 1.0, top.y + 1.0, minf(z + w, z1)), Kit.M.BOARD, {"tint": WOOD * d.randf_range(0.5, 0.9), "b": Vector4(0.0, 1.0, 0.0, 0.3), "r": 0.3})
			z += w + d.randf_range(1.6, 5.0)
		for e in [[-22.0, -30.0], [-58.0, -50.0]]:
			bar(Vector3(bx - 2.2 * dir, top.y + float(e[0]), z0), Vector3(bx - 2.2 * dir, top.y + float(e[1]), z1), 1.0, 4.4, WOOD * 0.6, Kit.M.BOARD, {"b": Vector4(0.0, 1.0, 0.0, 0.3)})
		k.unfold()
		var shaft: float = float(o.get("shaft", 150.0))
		var a: float = minf(top.x, top.x + shaft * dir)
		var b: float = maxf(top.x, top.x + shaft * dir)
		if shaft > 0.0:      # 출구를 감싼 통로의 앞벽과 천장과 바닥
			var body: Dictionary = {"tint": tint, "r": 1.0, "wear": 0.7, "b": Vector4(0.0, 0.0, 0.9, 0.7)}
			k.block(Vector3(a, top.y - 150.0, z1 - 1.0), Vector3(b, y, z1 + 7.0), Kit.M.CONCRETE, body)
			k.block(Vector3(a, top.y - 158.0, z0), Vector3(b, top.y - 148.0, z1 + 7.0), Kit.M.CONCRETE, body)
			k.block(Vector3(a, top.y - 158.0, z0), Vector3(a + 8.0 if dir > 0.0 else a, top.y - 84.0, z1 + 7.0) if dir > 0.0 else Vector3(b, top.y - 84.0, z1 + 7.0), Kit.M.CONCRETE, body) if dir > 0.0 else k.block(Vector3(b - 8.0, top.y - 158.0, z0), Vector3(b, top.y - 84.0, z1 + 7.0), Kit.M.CONCRETE, body)
			k.block(Vector3(a, top.y, z0), Vector3(b, y, z1), Kit.M.CONCRETE, body)
			k.block(Vector3(b - 8.0, top.y - 158.0, z0), Vector3(b, y, z1 + 7.0), Kit.M.CONCRETE, body) if dir > 0.0 else k.block(Vector3(a, top.y - 158.0, z0), Vector3(a + 8.0, y, z1 + 7.0), Kit.M.CONCRETE, body)
		k.rect_light(Vector3(top.x + minf(118.0, maxf(shaft - 20.0, 60.0)) * dir, top.y - 124.0, top.z), Vector3(0.0, 5.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(-0.74 * dir, 0.67, 0.0), AMBER, float(o.get("leak", 2800.0)), 34.0, 52.0, int(o.get("group", 1)))
	settle(was)
	return top

# 벽을 뚫고 들어간 갱구. 뜯긴 콘크리트 안쪽으로 H형강 지보와 흙막이 널이 이어지고, 천장에 관과 전선이 지나간다.
# x 는 가운데, y 는 바닥, z 는 벽면, r 은 구멍의 반지름이다. 양옆으로 r * 1.5, 바닥에서 r * 2.1 까지의 벽을 이 조각이 대신한다. 대신한 네모를 돌려주므로 wall_with 의 gaps 에 넘긴다.
# o: deep(260), power(안쪽 등의 세기 220. 0 이면 어둠), group, wall(벽의 두께 26), tint, skin(벽의 재질값)
func adit(x: float, y: float, z: float, r: float = 92.0, o: Dictionary = {}) -> Rect2:
	var was: int = k._p.size()
	var deep: float = float(o.get("deep", 260.0))
	var thick: float = float(o.get("wall", 26.0))
	var tint: Color = o.get("tint", (o.get("skin", {}) as Dictionary).get("tint", Parts.CONC_DARK))
	var h: float = r * 2.1
	k.put(Kit.S.BREACH, Vector3(x, y - h * 0.5, z - thick * 0.5), Vector3(r * 1.5, h * 0.5, thick * 0.5), Kit.M.CONCRETE, {"tint": tint, "a": Vector4(0.0, h * 0.5 - r * 0.78, r, 9.0), "b": Vector4(120.0, 90.0, 0.8, 0.6), "takes": true}.merged(o.get("skin", {}), true))
	rebars(Vector3(x - r * 0.62, y - r * 1.50, z - thick * 0.5), Vector3(x + r * 0.70, y - r * 1.48, z - thick * 0.5), Vector3(0.0, 1.0, 0.2), 20.0, 6, 0.9, 0.2)
	rebars(Vector3(x + r * 0.92, y - r * 1.15, z - thick * 0.5), Vector3(x + r * 0.96, y - r * 0.35, z - thick * 0.5), Vector3(-1.0, 0.1, 0.3), 16.0, 3)
	# 굴의 속: 흙벽과 천장과 바닥
	var a: float = r * 0.92
	var roof: float = y - r * 1.62
	var back: float = z - thick - deep
	var soil: Dictionary = {"tint": Color(0.062, 0.052, 0.042), "a": Vector4(5.0, 22.0, 0.0, 0.0), "b": Vector4(0.25, 7.0, 0.2, 0.0)}
	k.put(Kit.S.ROCK, Vector3(x, roof - 14.0, (z - thick + back) * 0.5), Vector3(a + 30.0, 14.0, deep * 0.5), Kit.M.GRAVEL, soil)
	_open(Vector3(x - a - 30.0, y, back), Vector3(x + a + 30.0, y + 8.0, z), {"sides": "t"})
	k.block(Vector3(x - a - 30.0, y, back), Vector3(x + a + 30.0, y + 8.0, z), Kit.M.GRAVEL, {"tint": Color(0.074, 0.060, 0.047), "b": Vector4(0.5, 5.0, 0.25, 0.0)})
	_shut()
	k.block(Vector3(x - a - 30.0, roof - 30.0, back - 6.0), Vector3(x + a + 30.0, y + 8.0, back), Kit.M.PLAIN, HOLE)
	# 지보. 간격이 조금씩 다르고, 사이에 널을 끼워 흙을 막았다. 흙벽과 널과 기둥은 굴의 옆면 한 장에 담는다
	var fz: Array = [z - thick - 10.0, z - thick - deep * 0.36, z - thick - deep * 0.70]
	for s in [-1.0, 1.0]:
		var in_: float = x + a * float(s)
		var out: float = x + (a + 32.0) * float(s)
		_open(Vector3(minf(in_, out), roof - 30.0, back), Vector3(maxf(in_, out), y + 8.0, z - thick), {"sides": "l" if float(s) > 0.0 else "r", "tol": 12.0})
		k.put(Kit.S.ROCK, Vector3(x + (a + 16.0) * float(s), y - h * 0.5, (z - thick + back) * 0.5), Vector3(16.0, h * 0.5, deep * 0.5), Kit.M.GRAVEL, soil)
		for j in 5:
			var by: float = y - 8.0 - float(j) * (y - roof - 10.0) / 5.0
			k.block(Vector3(x + (a + 1.0) * float(s) - 1.4, by - 12.0, z - thick - deep * 0.68), Vector3(x + (a + 1.0) * float(s) + 1.4, by, z - thick - 6.0), Kit.M.BOARD, {"tint": WOOD * 0.42, "b": Vector4(0.0, 1.0, 0.3, 0.4), "seed": 71 + j})
		for i in fz.size():
			var q: float = float(fz[i])
			var c: Color = RUSTY * (0.80 - 0.12 * float(i))
			p.beam(Vector3(x + (a - 6.0) * float(s), roof + 7.0, q), Vector3(x + (a - 6.0) * float(s), y, q), 5.0, 5.0, c, 0.8, 90.0, 1.2, 1.4)
			bar(Vector3(x + (a - 7.0) * float(s), roof + 26.0, q), Vector3(x + (a - 26.0) * float(s), roof + 9.0, q), 1.8, 2.6, c)
		_shut()
	for i in fz.size():
		p.beam(Vector3(x - a, roof + 6.0, float(fz[i])), Vector3(x + a, roof + 6.0, float(fz[i])), 5.0, 5.0, RUSTY * (0.80 - 0.12 * float(i)), 0.8, 0.0, 1.2, 1.4)
	# 굴의 물을 빼는 관. 천장 보에 매달려 나와 입구에서 꺾이고, 바닥으로 들어간다
	var px: float = x - a * 0.62
	run([Vector3(px, roof + 18.0, back), Vector3(px, roof + 18.0, z + 13.0), Vector3(px, y + 2.0, z + 13.0)], 5.0, {"tint": DARK, "wear": 0.6, "bend": 11.0, "ring": 70.0})
	collar(Vector3(px, y - 1.2, z + 13.0), 5.0, Vector3.UP, DARK)
	for q in fz:
		bar(Vector3(px, roof + 9.0, float(q)), Vector3(px, roof + 14.0, float(q)), 1.6, 3.0, DEEP)
	p.rope(Vector3(x + a * 0.50, roof + 13.0, float(fz[0])), Vector3(x + a * 0.50, roof + 13.0, back), 1.4, Parts.BLACK)
	var power: float = float(o.get("power", 220.0))
	if power > 0.0:
		var c := Vector3(x + a * 0.30, roof + 26.0, z - thick - deep * 0.52)
		p.rope(Vector3(c.x, roof + 8.0, c.z), c - Vector3(0.0, 6.0, 0.0), 0.8, Parts.BLACK)
		bulb(c, 4.6, power, {"group": int(o.get("group", 1)), "shine": 7.0})
	# 바닥에 남은 부스러기
	k.put(Kit.S.HEAP, Vector3(x - r * 0.74, y - 7.0, z + 6.0), Vector3(34.0, 8.0, 20.0), Kit.M.CONCRETE, {"tint": tint * 0.6, "a": Vector4(0.2, 0.2, 0.8, 7.0), "takes": false, "b": Vector4(0.0, 0.0, 0.8, 0.3)})
	settle(was)
	return Rect2(x - r * 1.5, y - h, r * 3.0, h)

# ── 객차 ──────────────────────────────────────────────────

# 멈춰 선 객차 한 량. 창이 진짜로 뚫려 있어 속의 등이 창 모양으로 새고, 창 너머로 빈 좌석과 뒤쪽 창이 보인다.
# x 는 가운데, y 는 레일의 윗면, z1 은 지붕 앞 모서리다. 지붕의 윗면은 y - ROOF 이고 그 위를 걸을 수 있다.
# o: long(객차의 길이 624. 발판의 너비에 맞춘다), power(실내등 기구 하나의 세기 34. 0 이면 어두운 객차), dead(꺼진 기구의 차례 배열. 0~5), spill(창밖으로 더 보태는 빛 2.0), back(뒤쪽 창밖으로 새는 빛 0), tint(몸의 칠), band(허리띠의 색), lip(지붕 앞 모서리의 칠. true), foggy(뿌연 유리로 덮은 창의 차례 배열), open(열린 문의 차례 배열), spray(낙서. true), group, cab(운전실이 있는 끝. 0 없음, 1 오른쪽, -1 왼쪽)
func carriage(x: float, y: float, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.165, 0.168, 0.160))
	var band: Color = o.get("band", Color(0.048, 0.070, 0.088))
	var power: float = float(o.get("power", 34.0))
	var g: int = int(o.get("group", 1))
	var hl: float = float(o.get("long", CAR_LONG)) * 0.5
	var wide: float = hl / (CAR_LONG * 0.5)      # 길이를 바꾸면 문과 창과 대차의 사이도 같은 비율로 벌어진다
	var zf: float = z1 - 7.0
	var zb: float = zf - 96.0
	var zc: float = (zf + zb) * 0.5
	var skin: Dictionary = {"tint": tint, "wear": 0.55, "r": 0.5, "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true}
	var pale: Dictionary = {"tint": Color(0.215, 0.208, 0.180), "wear": 0.35, "r": 0.3, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true}
	_car_wall(x, y, zf, 3.0, skin, o, true)
	_car_wall(x, y, zb, -3.0, pale, {"long": hl * 2.0}, false)
	# 지붕. 앞 모서리가 밟는 턱이다. 가운데가 조금 높고 뒤쪽에 환풍기가 있다
	k.block(Vector3(x - hl, y - ROOF, zb - 3.0), Vector3(x + hl, y - ROOF + 6.0, zf + 1.0), Kit.M.PAINT, {"tint": Color(0.082, 0.084, 0.082), "wear": 0.62, "r": 2.0, "b": Vector4(0.8, 0.0, 0.0, 0.7), "takes": true})
	k.block(Vector3(x - hl + 2.0, y - ROOF + 5.0, zb), Vector3(x + hl - 2.0, y - ROOF + 9.4, zf - 1.0), Kit.M.PLAIN, {"tint": Color(0.235, 0.230, 0.205)})
	p.plate(Vector3(x - hl, y - ROOF, zf - 1.0), Vector3(x + hl, y - ROOF + 5.0, z1 - 0.4), Color(0.075, 0.077, 0.076), 0.6)
	if bool(o.get("lip", true)):
		lip(x - hl + 1.0, x + hl - 1.0, y - ROOF, 3.4, z1, 0.15)
	for e in [[-168.0, 52.0], [142.0, 60.0]]:      # 지붕의 환풍기. 걷는 자리보다 뒤에 있고 윗면은 검다
		var vx: float = x + float(e[0]) * wide
		_open(Vector3(vx - float(e[1]), y - ROOF - 9.6, zb + 6.0), Vector3(vx + float(e[1]), y - ROOF + 1.0, zc - 8.0), {"sides": "lrt", "hollow": true})      # 얇아서 저절로는 옆면이 구워지지 않는다. 비켜서면 그 자리로 뒤의 벽이 비친다
		p.plate(Vector3(vx - float(e[1]), y - ROOF - 9.0, zb + 6.0), Vector3(vx + float(e[1]), y - ROOF + 1.0, zc - 8.0), Color(0.070, 0.072, 0.071), 0.6)
		k.block(Vector3(vx - float(e[1]) + 0.6, y - ROOF - 9.6, zb + 6.6), Vector3(vx + float(e[1]) - 0.6, y - ROOF - 8.6, zc - 8.6), Kit.M.PLAIN, DULL)
		k.block(Vector3(vx - float(e[1]) + 6.0, y - ROOF - 7.0, zc - 8.4), Vector3(vx + float(e[1]) - 6.0, y - ROOF - 1.6, zc - 6.4), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": DEEP, "a": Vector4(2.8, 0.5, 0.7, 0.0)})
		_shut()
	# 양 끝의 벽
	for s in [-1.0, 1.0]:
		k.block(Vector3(x + hl * float(s) - (3.0 if float(s) > 0.0 else 0.0), y - ROOF + 4.0, zb), Vector3(x + hl * float(s) + (0.0 if float(s) > 0.0 else 3.0), y - 28.0, zf), Kit.M.PAINT, skin)
	# 바닥과 속
	k.block(Vector3(x - hl + 1.0, y - FLOOR, zb), Vector3(x + hl - 1.0, y - FLOOR + 3.0, zf), Kit.M.PLAIN, {"tint": Color(0.105, 0.100, 0.090)})
	var seats: Color = o.get("seat", Color(0.088, 0.108, 0.122))
	for e in [[-200.0, -100.0], [-50.0, 50.0], [100.0, 200.0], [-306.0, -250.0], [250.0, 306.0]]:
		var a: float = x + float(e[0]) * wide
		var b: float = x + float(e[1]) * wide
		k.block(Vector3(a, y - FLOOR - 15.0, zb + 2.0), Vector3(b, y - FLOOR - 9.0, zb + 20.0), Kit.M.PLAIN, {"tint": seats, "r": 1.6, "takes": false})
		k.put(Kit.S.BOX, Vector3((a + b) * 0.5, y - FLOOR - 20.0, zb + 4.4), Vector3((b - a) * 0.5, 6.0, 1.8), Kit.M.PLAIN, {"rot": Vector3(-8.0, 0.0, 0.0), "tint": seats, "r": 1.2, "takes": false})
		k.block(Vector3(a + 1.0, y - FLOOR - 9.0, zb + 4.0), Vector3(b - 1.0, y - FLOOR, zb + 16.0), Kit.M.PLAIN, {"tint": Color(0.050, 0.050, 0.048)})
		for q in [a, b]:      # 좌석 끝의 기둥
			post(q, y - ROOF + 9.0, y - FLOOR, zb + 21.0, 0.9, Parts.BARE * 0.8, Kit.M.STEEL, {"b": Vector4(0.05, 0.0, 0.0, 0.0)})
		dull(Vector3(a, y - FLOOR - 58.0, zf - 22.0), Vector3(b, y - FLOOR - 58.0, zf - 22.0), 0.8)
		var n: int = int((b - a) / 19.0)
		for i in n:      # 손잡이
			var hx: float = a + (b - a) * (float(i) + 0.5) / float(n)
			bar(Vector3(hx, y - FLOOR - 58.0, zf - 22.0), Vector3(hx, y - FLOOR - 51.0, zf - 22.0), 0.8, 0.4, Color(0.14, 0.135, 0.12), Kit.M.PLAIN, {"takes": false})
			k.put(Kit.S.TUBE, Vector3(hx, y - FLOOR - 48.4, zf - 22.0), Vector3(3.0, 0.6, 3.0), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.26, 0.25, 0.22), "a": Vector4(0.9, 0.0, 0.0, 0.0), "takes": false})
	# 실내등은 1.9 m 짜리 기구 여섯이다. 한 줄로 길게 만들면 가까운 자리가 잘 뽑히지 않아 그림이 거칠어진다
	var dead: Array = o.get("dead", [])
	for i in 6:
		var lx: float = x + 104.0 * wide * (float(i) - 2.5)
		p.plate(Vector3(lx - 33.0, y - ROOF + 8.0, zc - 2.0), Vector3(lx + 33.0, y - ROOF + 10.4, zc + 10.0), Color(0.200, 0.195, 0.175), 0.3)
		lens(Vector3(lx, y - ROOF + 11.0, zc + 4.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 3.4), Vector3(0.0, 1.0, 0.0), 0.0 if dead.has(i) else power, {"group": g, "inner": 74.0, "outer": 89.0, "shine": 4.0, "col": o.get("col", AMBER), "glass": o.get("glass", GLASS)})
	if power > 0.0 and float(o.get("spill", 2.0)) > 0.0:
		for i in 3:
			k.rect_light(Vector3(x + 190.0 * wide * float(i - 1), y - 78.0, zf + 1.4), Vector3(88.0 * wide, 0.0, 0.0), Vector3(0.0, 12.0, 0.0), Vector3(0.0, 0.42, 1.0), o.get("col", AMBER), float(o.get("spill", 2.0)), 48.0, 86.0, g)
	if power > 0.0 and float(o.get("back", 0.0)) > 0.0:      # 뒤쪽 창으로 새는 빛. 객차 뒤의 바닥과 벽을 밝혀 객차와 기둥이 검은 모양으로 도드라진다
		for i in 3:
			k.rect_light(Vector3(x + 190.0 * wide * float(i - 1), y - 78.0, zb - 4.6), Vector3(88.0 * wide, 0.0, 0.0), Vector3(0.0, 12.0, 0.0), Vector3(0.0, 0.14, -1.0), o.get("col", AMBER), float(o["back"]), 44.0, 84.0, g)
	# 허리띠와 때
	k.mark(Kit.K.STRIPE, Vector3(x, y - 53.0, zf), Vector2(hl, 5.4), Kit.F.WALL, band, 0.72)
	k.mark(Kit.K.RUN, Vector3(x - 120.0, y - 78.0, zf), Vector2(150.0, 40.0), Kit.F.WALL, Color(0.040, 0.038, 0.034), 0.55, Vector4(8.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(x + 190.0, y - 74.0, zf), Vector2(110.0, 38.0), Kit.F.WALL, Color(0.060, 0.044, 0.032), 0.5, Vector4(6.0, 0.4, 0.0, 0.0))
	if bool(o.get("spray", true)):
		var sr: RandomNumberGenerator = dice(Vector3(x, y, z1))
		var spots: Array = [-150.0, 0.0, 150.0, -270.0, 280.0]
		for i in 2:
			var j: int = sr.randi_range(0, spots.size() - 1)
			var sx: float = float(spots[j]) * wide
			spots.remove_at(j)
			var big: bool = absf(sx) < 200.0 * wide
			k.mark(Kit.K.SPRAY, Vector3(x + sx + sr.randf_range(-10.0, 10.0), y - sr.randf_range(48.0, 58.0), zf), Vector2(44.0 if big else 24.0, 19.0 if big else 14.0), Kit.F.WALL, Color(0.24, 0.26, 0.27) if i == 0 else Color(0.045, 0.045, 0.050), 0.72, Vector4(float(sr.randi_range(0, 3)), 1.9, 0.0, float(sr.randi_range(1, 60))), sr.randf_range(-4.0, 4.0))
	# 밑틀. 두 대차 사이에 공기통과 상자들이 매달려 있다
	for z in [zf - 6.0, zb + 6.0]:
		k.bar(Kit.S.CHANNEL, Vector3(x - hl + 2.0, y - 32.0, float(z)), Vector3(x + hl - 2.0, y - 32.0, float(z)), 4.4, 2.2, Kit.M.PAINT, {"tint": DEEP, "a": Vector4(1.0, 0.0, 0.0, 0.0), "wear": 0.6})
	var d: RandomNumberGenerator = dice(Vector3(x, y, 5.0))
	var bx: float = x - 158.0 * wide
	while bx < x + 130.0 * wide:
		var w: float = d.randf_range(30.0, 62.0)
		if d.randf() < 0.24:
			k.put(Kit.S.CYL, Vector3(bx + w * 0.5, y - 20.0, zf - 18.0), Vector3(6.6, w * 0.5, 6.6), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": DARK, "wear": 0.6, "r": 3.0})
			for t in [0.2, 0.8]:
				p.plate(Vector3(bx + w * float(t) - 1.2, y - 29.0, zf - 25.4), Vector3(bx + w * float(t) + 1.2, y - 12.8, zf - 10.8), DEEP, 0.6)
		else:
			var low: float = d.randf_range(8.0, 14.0)
			p.plate(Vector3(bx, y - 28.0, zf - 46.0), Vector3(bx + w, y - low, zf - 9.0), DEEP * d.randf_range(0.9, 1.5), 0.6)
			p.plate(Vector3(bx + 3.0, y - 25.0, zf - 9.0), Vector3(bx + w - 3.0, y - low - 3.0, zf - 8.0), DEEP * 1.3, 0.6)
		bx += w + d.randf_range(5.0, 14.0)
	p.pipe(Vector3(x - 170.0 * wide, y - 30.0, zf - 5.0), Vector3(x + 170.0 * wide, y - 30.0, zf - 5.0), 1.5, DEEP, 46.0, 0.6)
	for s in [-1.0, 1.0]:
		_bogie(x + 217.0 * wide * float(s), y, zc, zf)
	if int(o.get("cab", 0)) != 0:
		_cab(x + hl * float(int(o["cab"])), y, zb, zf, float(int(o["cab"])), tint)
	settle(was)

# 객차의 옆벽 하나. 문 넷과 창이 뚫려 있다. z 는 바깥면, t 는 안쪽으로 들어가는 두께(부호가 방향)다.
func _car_wall(x: float, y: float, z: float, t: float, skin: Dictionary, o: Dictionary, front: bool) -> void:
	var z0: float = minf(z, z - t)
	var z2: float = maxf(z, z - t)
	var hl: float = float(o.get("long", CAR_LONG)) * 0.5
	var wide: float = hl / (CAR_LONG * 0.5)
	var doors: Array = [-225.0 * wide, -75.0 * wide, 75.0 * wide, 225.0 * wide]
	var piece: Callable = func(a: float, b: float, h0: float, h1: float, opt: Dictionary, in_: float) -> void:
		k.block(Vector3(x + a, y - h1, z0 - in_), Vector3(x + b, y - h0, z2 - in_), Kit.M.PAINT, opt)
	piece.call(-hl, hl, 97.0, 118.0, skin, 0.0)
	piece.call(-hl, hl, 29.0, FLOOR, skin, 0.0)
	var foggy: Array = o.get("foggy", [])
	var open_: Array = o.get("open", [])
	var edge: Dictionary = {"tint": Color(0.030, 0.031, 0.032), "wear": 0.4, "r": 0.4}
	var from: float = -hl
	for i in 5:
		var to: float = float(doors[i]) - 21.0 if i < 4 else hl
		var a: float = from + (9.0 if i > 0 else 16.0)
		var b: float = to - (9.0 if i < 4 else 16.0)
		piece.call(from, to, FLOOR, 64.0, skin, 0.0)
		piece.call(from, to, 93.0, 97.0, skin, 0.0)
		piece.call(from, a, 64.0, 93.0, skin, 0.0)
		piece.call(b, to, 64.0, 93.0, skin, 0.0)
		if front:
			for e in [Vector4(a, 64.0, b, 65.6), Vector4(a, 91.4, b, 93.0), Vector4(a, 64.0, a + 1.5, 93.0), Vector4(b - 1.5, 64.0, b, 93.0)]:      # 창틀 고무
				var v: Vector4 = e
				piece.call(v.x, v.z, v.y, v.w, edge, -0.8)
			if foggy.has(i):
				k.block(Vector3(x + a, y - 92.0, z - 2.4), Vector3(x + b, y - 65.0, z - 1.4), Kit.M.PANE, {"tint": Color(1.0, 0.60, 0.26), "b": Vector4(0.30, 0.0, 1.0, 1.0), "r": 0.1})
		if b - a > 60.0:
			piece.call((a + b) * 0.5 - 1.7, (a + b) * 0.5 + 1.7, 64.0, 93.0, skin, 0.0)
		if i < 4:
			from = float(doors[i]) + 21.0
	for i in 4:
		var c: float = float(doors[i])
		var slide: float = 15.0 if front and open_.has(i) else 0.0
		for s in [-1.0, 1.0]:      # 문짝 둘. 창 아래의 판, 위의 띠, 양쪽의 살
			var e: float = c + (10.4 + slide) * float(s)
			for v in [Vector4(-10.2, FLOOR, 10.2, 65.0), Vector4(-10.2, 91.0, 10.2, 97.0), Vector4(-10.2, 65.0, -6.6, 91.0), Vector4(6.6, 65.0, 10.2, 91.0)]:
				var q: Vector4 = v
				piece.call(e + q.x, e + q.z, q.y, q.w, skin, 1.6 if front else 0.0)
		if front:
			piece.call(c - 21.0, c + 21.0, FLOOR - 1.6, FLOOR + 0.6, {"tint": Parts.BARE * 0.4, "wear": 0.8}, -1.4)
			piece.call(c - 24.0, c + 24.0, 97.0, 99.0, edge, -1.2)

# 대차. 바퀴 네 개와 옆틀, 축 상자, 스프링. x 는 가운데, y 는 레일의 윗면이다.
func _bogie(x: float, y: float, z: float, zf: float) -> void:
	for s in [-1.0, 1.0]:
		var wx: float = x + 33.5 * float(s)
		for t in [-1.0, 1.0]:
			disc(Vector3(wx, y - 13.8, z + (GAUGE * 0.5 + 1.0) * float(t)), 13.8, 2.2, Kit.M.RUST, {"tint": Color(0.110, 0.088, 0.070), "r": 0.6})
			disc(Vector3(wx, y - 13.8, z + (GAUGE * 0.5 - 1.6) * float(t)), 15.3, 0.7, Kit.M.STEEL, {"tint": Color(0.085, 0.080, 0.075), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
		rod(Vector3(wx, y - 13.8, z - 34.0), Vector3(wx, y - 13.8, z + 34.0), 2.6, DEEP)
		var bz: float = minf(z + 36.0, zf - 9.0)
		p.plate(Vector3(wx - 6.6, y - 20.0, bz - 4.0), Vector3(wx + 6.6, y - 8.0, bz + 4.4), DARK * 0.9, 0.65)      # 축 상자
		disc(Vector3(wx, y - 13.8, bz + 4.8), 4.6, 0.9, Kit.M.PAINT, {"tint": DARK, "wear": 0.6})
		for e in [-3.4, 3.4]:
			k.put(Kit.S.COIL, Vector3(wx + 3.2 * float(e), y - 19.4, bz), Vector3(5.4, 3.0, 3.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": DEEP * 1.3, "a": Vector4(3.0, 0.8, 0.0, 0.0)})
	var fz: float = minf(z + 36.0, zf - 9.0)
	bar(Vector3(x - 46.0, y - 26.0, fz), Vector3(x + 46.0, y - 26.0, fz), 3.0, 3.4, DARK * 0.9)
	k.put(Kit.S.TAPER, Vector3(x, y - 18.5, fz), Vector3(17.0, 6.0, 3.4), Kit.M.PAINT, {"tint": DARK * 0.9, "wear": 0.6, "a": Vector4(1.0, 0.62, 0.0, 1.0)})
	k.block(Vector3(x - 7.0, y - 30.0, z - 40.0), Vector3(x + 7.0, y - 18.0, fz + 1.0), Kit.M.PAINT, {"tint": DEEP, "wear": 0.6})
	k.put(Kit.S.COIL, Vector3(x, y - 19.0, fz + 3.6), Vector3(6.0, 4.4, 4.4), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": DEEP * 1.4, "a": Vector4(3.4, 1.0, 0.0, 0.0)})

# 운전실이 있는 끝. 앞유리와 꺼진 전조등, 아래의 배장기를 붙인다.
func _cab(x: float, y: float, zb: float, zf: float, s: float, tint: Color) -> void:
	_open(Vector3(minf(x, x + 9.0 * s), y - ROOF + 1.0, zb + 2.0), Vector3(maxf(x, x + 9.0 * s), y - 26.0, zf - 1.0), {"sides": "lrt"})      # 윗면이 좁고 길어서 따로 적어야 구워진다
	k.block(Vector3(minf(x, x + 9.0 * s), y - ROOF + 1.0, zb + 2.0), Vector3(maxf(x, x + 9.0 * s), y - 26.0, zf - 1.0), Kit.M.PAINT, {"tint": tint, "wear": 0.55, "r": 5.0, "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
	_shut()
	for e in [[zb + 9.0, zb + 37.0], [zf - 36.0, zf - 8.0]]:
		k.block(Vector3(minf(x + 7.6 * s, x + 9.8 * s), y - 100.0, float(e[0])), Vector3(maxf(x + 7.6 * s, x + 9.8 * s), y - 66.0, float(e[1])), Kit.M.PANE, {"tint": Color(0.02, 0.02, 0.02), "b": Vector4(0.0, 0.0, 0.8, 1.0)})
	for e in [zb + 18.0, zf - 17.0]:
		k.put(Kit.S.CYL, Vector3(x + 9.4 * s, y - 44.0, float(e)), Vector3(5.0, 1.2, 5.0), Kit.M.PANE, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.05, 0.05, 0.05), "b": Vector4(0.0, 0.0, 0.7, 1.0)})
	var skirt := Vector3(x + 7.0 * s, y - 15.5, (zb + zf) * 0.5)      # 위 끝이 몸의 아래 끝(y - 26)에 닿는다
	_open(skirt - Vector3(6.0, 10.5, 40.0), skirt + Vector3(6.0, 10.5, 40.0), {"sides": "lr", "tol": 8.0})      # 아래가 넓은 판이라 가장 넓은 데에 둘레를 맞춘다
	k.put(Kit.S.TAPER, skirt, Vector3(4.0, 10.5, 40.0), Kit.M.PAINT, {"tint": DEEP, "a": Vector4(1.0, 1.5, 0.0, 1.0), "wear": 0.6})
	_shut()

# 두 객차 사이의 이음. 주름진 통로와 연결기, 늘어진 전선이다. cover 를 켜면 위에 발판을 덮어 지붕에서 지붕으로 건널 수 있다.
# x0 과 x1 은 두 객차의 끝, y 는 레일의 윗면이다.
func gangway(x0: float, x1: float, y: float, z1: float = 6.4, cover: bool = false) -> void:
	var was: int = k._p.size()
	var zc: float = z1 - 7.0 - 48.0
	k.block(Vector3(x0, y - 110.0, zc - 24.0), Vector3(x1, y - 33.0, zc + 24.0), Kit.M.RUBBER, {"shape": Kit.S.WAVE, "tint": Color(0.030, 0.030, 0.031), "a": Vector4(4.6, 1.5, 0.0, 0.0)})
	k.block(Vector3(x0, y - 111.0, zc - 25.0), Vector3(x1, y - 109.0, zc + 25.0), Kit.M.PLAIN, DULL)
	bar(Vector3(x0 - 6.0, y - 23.0, zc), Vector3(x1 + 6.0, y - 23.0, zc), 3.0, 3.4, DARK)
	k.block(Vector3((x0 + x1) * 0.5 - 5.0, y - 28.0, zc - 5.0), Vector3((x0 + x1) * 0.5 + 5.0, y - 17.0, zc + 6.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.7, "r": 1.4})
	for e in [[14.0, 9.0], [22.0, 12.0], [-16.0, 10.0]]:
		p.sag(Vector3(x0, y - 31.0, zc + float(e[0])), Vector3(x1, y - 31.0, zc + float(e[0])), float(e[1]), 1.3, Parts.BLACK)
	if cover:
		p.plate(Vector3(x0 - 3.0, y - ROOF, z1 - 84.0), Vector3(x1 + 3.0, y - ROOF + 2.6, z1 - 0.4), DARK, 0.7)
		lip(x0 - 3.0, x1 + 3.0, y - ROOF, 3.4, z1, 0.15)
		for x in [x0 + 2.0, x1 - 2.0]:
			bar(Vector3(float(x), y - ROOF + 3.4, z1 - 80.0), Vector3(float(x), y - ROOF + 3.4, z1 - 4.0), 1.4, 1.0, DEEP)
	settle(was)

# 벽을 뚫고 들어간 둥근 갱구. SILO-7 이 파고든 굴이다. 구멍 둘레에 강판 테를 볼트로 물렸고, 강재 테가 겹겹이 뒤로 물러나 눈동자처럼 보이고, 바닥에는 철판 길이 깔려 있다.
# x 는 가운데, y 는 바닥, z 는 벽면, r 은 테의 바깥 반지름이다. 양옆으로 r + 44, 바닥에서 r * 1.8 + 44 까지의 벽을 이 조각이 대신한다. 대신한 네모를 돌려주므로 wall_with 의 gaps 에 넘긴다.
# o: deep(240), power(굴 속 등의 세기 420. 0 이면 어둠), group, tint(벽), steel(테의 색), skin(벽의 재질값)
func bored(x: float, y: float, z: float, r: float = 116.0, o: Dictionary = {}) -> Rect2:
	var was: int = k._p.size()
	var deep: float = float(o.get("deep", 240.0))
	var tint: Color = o.get("tint", Parts.CONC_DARK)
	var steel: Color = o.get("steel", Color(0.094, 0.104, 0.106))
	var c := Vector3(x, y - r * 0.80, z)
	var w: float = r + 44.0
	var body: Dictionary = {"tint": tint, "b": o.get("b", Vector4(130.0, 90.0, 0.9, 0.7)), "takes": true}
	# 벽. 구멍이 바닥에서 잘리므로 바닥 밑으로 내려간 만큼 상자를 줄인다
	var top: float = c.y - w
	k.put(Kit.S.HOLED, Vector3(x, (top + y) * 0.5, z - 16.0), Vector3(w, (y - top) * 0.5, 16.0), Kit.M.CONCRETE, body.merged({"a": Vector4(0.0, c.y - (top + y) * 0.5, r + 7.0, 0.0)}).merged(o.get("skin", {}), true))
	# 구멍 둘레를 볼트로 물린 강판 테. 여섯 조각을 이어 붙였고, 뚫을 때 생긴 금이 벽으로 뻗는다
	var ring := Vector3(90.0, 0.0, 0.0)
	k.put(Kit.S.TUBE, Vector3(x, c.y, z + 1.4), Vector3(r + 24.0, 1.8, r + 24.0), Kit.M.PAINT, {"rot": ring, "tint": steel * 0.86, "wear": 0.60, "r": 0.5, "a": Vector4(23.0, 0.0, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
	for i in 26:
		var a: float = TAU * (float(i) + 0.5) / 26.0
		var e := Vector3(x + cos(a) * (r + 16.0), c.y + sin(a) * (r + 16.0), z + 3.4)
		if e.y < y - 4.0:
			disc(e, 2.6, 1.2, Kit.M.STEEL, {"tint": Parts.BARE * 0.36, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	for e in [0.02, 0.22, 0.41, 0.60, 0.79, 0.98]:
		var a: float = PI + PI * lerpf(-0.18, 1.18, float(e))
		var o_ := Vector3(cos(a), sin(a), 0.0)
		if c.y + o_.y * (r + 14.0) < y - 8.0:
			bar(c + o_ * (r + 3.0) + Vector3(0.0, 0.0, 3.0), c + o_ * (r + 24.0) + Vector3(0.0, 0.0, 3.0), 7.0, 1.4, steel * 0.72, Kit.M.PAINT, {"wear": 0.6, "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	for e in [[-2.45, 34.0], [-0.92, 40.0], [-0.16, 26.0]]:
		var a: float = float(e[0])
		k.mark(Kit.K.CRACK, Vector3(x + cos(a) * (r + 30.0), c.y + sin(a) * (r + 30.0), z), Vector2(float(e[1]), 15.0), Kit.F.WALL, Color(0.020, 0.018, 0.016), 0.9, Vector4.ZERO, a)
	# 테와 그 사이의 철판
	var lie := Vector3(90.0, 0.0, 0.0)
	k.put(Kit.S.TUBE, Vector3(x, c.y, z - deep * 0.5), Vector3(r + 2.0, deep * 0.5, r + 2.0), Kit.M.IRON, {"rot": lie, "tint": steel * 0.72, "a": Vector4(5.0, 0.0, 0.0, 0.0), "b": Vector4(46.0, 40.0, 0.4, 0.5), "wear": 0.5})
	var n: int = maxi(3, int(deep / 42.0))
	for i in n:
		var at: float = z + 1.0 - float(i) * 42.0
		var fade: float = 1.0 - 0.07 * float(i)
		k.put(Kit.S.TUBE, Vector3(x, c.y, at), Vector3(r + 1.0, 5.0, r + 1.0), Kit.M.PAINT, {"rot": lie, "tint": steel * 1.25 * fade, "wear": 0.62, "r": 0.8, "a": Vector4(13.0, 0.0, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0)})
		if i < 3:
			for j in 18:
				var a: float = TAU * (float(j) + 0.3) / 18.0
				var e := Vector3(x + cos(a) * (r - 6.0), c.y + sin(a) * (r - 6.0), at + 5.6)
				if e.y < y - 2.0:
					disc(e, 2.2, 1.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.42, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	for e in [0.16, 0.36, 0.64, 0.84]:      # 테 조각을 잇는 세로 이음
		var a: float = PI + PI * float(e)
		bar(Vector3(x + cos(a) * (r - 5.0), c.y + sin(a) * (r - 5.0), z), Vector3(x + cos(a) * (r - 5.0), c.y + sin(a) * (r - 5.0), z - deep), 3.4, 2.2, steel * 0.9, Kit.M.PAINT, {}, rad_to_deg(a))
	k.block(Vector3(x - w, top, z - deep - 6.0), Vector3(x + w, y + 8.0, z - deep), Kit.M.PLAIN, HOLE)
	# 바닥의 철판 길과 그 위의 관
	var half: float = sqrt(maxf(r * r - 0.64 * r * r, 1.0)) - 8.0
	k.block(Vector3(x - half - 12.0, y - 1.0, z - deep), Vector3(x + half + 12.0, y + 8.0, z + 3.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.8, "b": Vector4(0.9, 0.0, 0.0, 0.5), "takes": true})
	# 굴에서 나오는 관. 테마다 매달려 있고, 입구에서 꺾여 바닥으로 들어간다
	var px: float = x + r * 0.70
	var py: float = c.y - r * 0.20
	run([Vector3(px, py, z - deep), Vector3(px, py, z + 15.0), Vector3(px, y + 2.0, z + 15.0)], 6.0, {"tint": DARK * 1.1, "wear": 0.6, "bend": 13.0, "ring": 60.0})
	collar(Vector3(px, y - 1.2, z + 15.0), 6.0, Vector3.UP, DARK)
	var hold: Vector3 = Vector3(0.70, -0.20, 0.0).normalized()
	for i in n:
		var at: float = z + 1.0 - float(i) * 42.0
		bar(Vector3(px, py, at) + hold * 5.0, Vector3(c.x, c.y, at) + hold * (r - 10.0), 1.6, 3.6, DEEP)
		k.put(Kit.S.TUBE, Vector3(px, py, at), Vector3(7.2, 2.2, 7.2), Kit.M.PAINT, {"rot": lie, "tint": DEEP, "wear": 0.6, "a": Vector4(1.6, 0.0, 0.0, 0.0)})
	# 전선 두 가닥. 맨 앞 테에 붙은 단자함에서 나와 테 안쪽에 묶여 들어간다
	var side: Vector3 = Vector3(-0.66, -0.42, 0.0).normalized()
	var edge: Vector3 = side.cross(Vector3(0.0, 0.0, 1.0))
	for q in [-3.0, 3.0]:
		var e: Vector3 = Vector3(c.x, c.y, 0.0) + side * (r - 14.0) + edge * float(q)
		p.rope(Vector3(e.x, e.y, z - 2.0), Vector3(e.x, e.y, z - deep), 1.6, Parts.BLACK)
	bar(Vector3(c.x, c.y, z - 3.0) + side * (r - 11.0), Vector3(c.x, c.y, z - 3.0) + side * (r - 22.0), 16.0, 9.0, steel * 0.8, Kit.M.PAINT, {"wear": 0.55, "r": 1.0})
	var power: float = float(o.get("power", 420.0))
	if power > 0.0:
		var b := Vector3(x + r * 0.10, c.y - r * 0.60, z - deep * 0.52)
		p.rope(Vector3(b.x, c.y - r * 0.92, b.z), b - Vector3(0.0, 6.0, 0.0), 0.8, Parts.BLACK)
		bulb(b, 4.8, power, {"group": int(o.get("group", 1)), "shine": 7.0})
	k.mark(Kit.K.RUN, Vector3(x, c.y - r * 0.2, z), Vector2(w, w * 0.9), Kit.F.WALL, Color(0.050, 0.044, 0.038), 0.45, Vector4(9.0, 0.6, 0.0, 0.0))
	settle(was, Rect2(x - r, c.y - r, r * 2.0, y - c.y + r), z, deep)
	return Rect2(x - w, top, w * 2.0, y - top)
