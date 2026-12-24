extends "res://tools/bake/parts/Cool.gd"

# 막 2(함정 통로)의 부품. 두꺼운 강철판으로 지은 방의 벽과 문과 발판, 탄을 나르는 레일, 그리고 바닥 밑이다.
#     var c: RefCounted = Armor.new(kit)
#     c.armor(Vector3(654.0, 130.0, -470.0), Vector3(880.0, 599.0, -452.0))
#
# 앞의 두 구역(냉각동, 응축실)은 콘크리트 홀에 놓인 기계였다. 여기는 벽과 바닥과 천장이 통째로 강철이고, 두께가 모서리에서 드러난다.
# 널따란 강판에는 무늬 없는 재질(M.PLAIN)을 쓴다. M.PAINT 는 세로로 때가 흘러 널빤지처럼 보이고, M.STEEL 은 얼룩덜룩하다.

const PLATE: Color = Color(0.126, 0.144, 0.135)        # 장갑판의 칠
const BRASS: Color = Color(0.150, 0.122, 0.074)        # 탄피. 요원의 탄(노랑)과 섞이지 않게 물을 뺐다
const HULL: Color = Color(0.060, 0.070, 0.066)         # 벽 뒤와 바닥판의 앞면처럼 물러나야 하는 강판

# ── 장갑판 ────────────────────────────────────────────────

# 장갑판 한 장. 앞의 네 모서리를 비스듬히 갈아서 두께가 보인다. lo 와 hi 는 두 모서리이고, 뒷벽의 앞면에 얹어 쓴다.
# o: tint(PLATE), rim(갈아 낸 모서리의 색), mat, cut(갈아 낸 너비 4), sides(따로 구울 면. "lr"), gap(뚫을 네모 Rect2. 총안이나 점검 틈), bolts([x, y]들), r(볼트의 반지름 4.4)
func armor(lo: Vector3, hi: Vector3, o: Dictionary = {}) -> int:
	var cut: float = float(o.get("cut", 4.0))
	var d: RandomNumberGenerator = dice(lo)
	var tint: Color = (o.get("tint", PLATE) as Color) * d.randf_range(0.92, 1.07)
	var mat: int = int(o.get("mat", Kit.M.GALV))
	var skin_: Dictionary = {"tint": tint * 1.7, "r": 0.4, "seed": int(d.randi() & 511), "b": CLEAN, "takes": true, "wear": 0.0}
	var rim: Dictionary = {"tint": o.get("rim", tint * 1.5), "r": 0.2, "takes": false}
	var gap: Rect2 = o.get("gap", Rect2())
	var holed: bool = gap.has_area()
	var m: int = _open(lo, hi, {"cut": cut, "sides": str(o.get("sides", "lr")), "tol": cut + 2.0, "hollow": holed})
	for s in [[0.0, hi.z - cut], [cut, hi.z]]:      # 몸과, 네 모서리를 들인 앞판
		var q: float = float(s[0])
		var all: Array = [[lo.x + q, lo.y + q, hi.x - q, hi.y - q]]
		if holed:
			var g: Rect2 = gap.grow(q)
			all = [[lo.x + q, lo.y + q, hi.x - q, g.position.y], [lo.x + q, g.end.y, hi.x - q, hi.y - q], [lo.x + q, g.position.y, g.position.x, g.end.y], [g.end.x, g.position.y, hi.x - q, g.end.y]]
		for e in all:
			k.block(Vector3(float(e[0]), float(e[1]), lo.z), Vector3(float(e[2]), float(e[3]), float(s[1])), mat, skin_)
	var half: float = cut / sqrt(2.0)
	var rims: Array = [[lo.x + cut, lo.y, hi.y, 0.0], [hi.x - cut, lo.y, hi.y, 0.0], [lo.y + cut, lo.x, hi.x, 1.0], [hi.y - cut, lo.x, hi.x, 1.0]]
	if holed:
		rims += [[gap.position.x - cut, gap.position.y - cut, gap.end.y + cut, 0.0], [gap.end.x + cut, gap.position.y - cut, gap.end.y + cut, 0.0], [gap.position.y - cut, gap.position.x - cut, gap.end.x + cut, 1.0], [gap.end.y + cut, gap.position.x - cut, gap.end.x + cut, 1.0]]
	for e in rims:
		var mid: float = (float(e[1]) + float(e[2])) * 0.5
		var long_: float = (float(e[2]) - float(e[1])) * 0.5 - cut * 0.5
		if float(e[3]) < 0.5:
			k.put(Kit.S.BOX, Vector3(float(e[0]), mid, hi.z - cut), Vector3(half, long_, half), Kit.M.PLAIN, rim.merged({"rot": Vector3(0.0, 45.0, 0.0)}))
		else:
			k.put(Kit.S.BOX, Vector3(mid, float(e[0]), hi.z - cut), Vector3(long_, half, half), Kit.M.PLAIN, rim.merged({"rot": Vector3(45.0, 0.0, 0.0)}))
	for e in o.get("bolts", []):
		stud(Vector3(float(e[0]), float(e[1]), hi.z), float(o.get("r", 4.4)), tint)
	if holed:
		k.face(m, "r", Vector3(gap.position.x - 8.0, gap.position.y, lo.z), Vector3(gap.position.x, gap.end.y, hi.z - cut))
		k.face(m, "l", Vector3(gap.end.x, gap.position.y, lo.z), Vector3(gap.end.x + 8.0, gap.end.y, hi.z - cut))
		k.face(m, "t", Vector3(gap.position.x, gap.end.y, lo.z), Vector3(gap.end.x, gap.end.y + 8.0, hi.z - cut))
	_shut()
	return m

# 접시머리 볼트 하나. 판의 앞면(at.z)에 거의 묻혀 있고 둘레에 얕은 골이 있다.
func stud(at: Vector3, r: float, tint: Color) -> void:
	disc(at + Vector3(0.0, 0.0, 0.1), r + 1.3, 0.5, Kit.M.PLAIN, {"tint": tint * 0.34, "takes": false})
	disc(at + Vector3(0.0, 0.0, 0.6), r, 0.9, Kit.M.PLAIN, {"tint": tint * 1.12, "takes": false})

# 네 귀퉁이에 볼트를 박을 자리. 긴 변에는 사이에도 박는다
static func corners(x0: float, x1: float, y0: float, y1: float, by: float = 15.0, step: float = 170.0) -> Array:
	var out: Array = []
	var many: int = maxi(1, roundi((y1 - y0 - by * 2.0) / step))
	for i in many + 1:
		var y: float = lerpf(y0 + by, y1 - by, float(i) / float(many))
		out.append([x0 + by, y])
		out.append([x1 - by, y])
	return out

# 벽 밑동의 유도등. 벽에서 나온 강철 함이고 위가 트여 있어서, 속의 등이 벽을 아래에서 위로 훑는다. 앞판의 긴 틈으로는 바닥을 비춘다. 등은 앞판에 가려 틈으로만 보인다.
# x 는 가운데, wall 은 벽의 앞면, half 는 등의 반 길이다. o: foot(599.3), out(벽에서 나온 길이 58), tall(36), group, up(벽을 훑는 몫 1), down(바닥을 비추는 몫 1), shine(6), tint
func guide(x: float, wall: float, half: float, power: float, o: Dictionary = {}) -> void:
	var foot: float = float(o.get("foot", 599.3))
	var z: float = wall + float(o.get("out", 58.0))
	var tall: float = float(o.get("tall", 36.0))
	var g: int = int(o.get("group", 1))
	var tint: Color = o.get("tint", MACHINE * 0.7)
	var skin_: Dictionary = {"tint": tint, "r": 0.8, "takes": false}
	var x0: float = x - half - 11.0
	var x1: float = x + half + 11.0
	var y: float = foot - tall
	var slit: float = y + tall * 0.44
	_open(Vector3(x0, y, wall + 0.6), Vector3(x1, foot, z), {"sides": "lr", "hollow": true})
	for e in [[x0, y, x1, slit - 3.2], [x0, slit + 3.2, x1, foot], [x0, slit - 3.2, x - half, slit + 3.2], [x + half, slit - 3.2, x1, slit + 3.2]]:
		k.block(Vector3(float(e[0]), float(e[1]), z - 5.0), Vector3(float(e[2]), float(e[3]), z), Kit.M.PLAIN, skin_)
	for e in [[x0, x0 + 5.0], [x1 - 5.0, x1]]:
		k.block(Vector3(float(e[0]), y, wall + 0.6), Vector3(float(e[1]), foot, z), Kit.M.PLAIN, skin_)
	k.block(Vector3(x0, slit - 7.0, z - 13.0), Vector3(x1, foot, z - 10.0), Kit.M.PLAIN, skin_)      # 등의 뒤판. 틈으로 벽이 비치지 않는다
	if power > 0.0:
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.block(Vector3(x - half + 0.6, slit - 2.2, z - 3.6), Vector3(x + half - 0.6, slit + 2.2, z - 2.6), Kit.M.LAMP, {"tint": TUBE, "b": Vector4(float(o.get("shine", 6.0)), 0.0, 0.0, 0.0)})
		k.kind = keep
	_shut()
	if power > 0.0:
		k.rect_light(Vector3(x, y + 7.0, z - 17.0), Vector3(half * 0.96, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, -1.0, -0.24), WHITE, power * float(o.get("up", 1.0)), 66.0, 89.0, g)
		k.rect_light(Vector3(x, slit, z + 1.0), Vector3(half * 0.96, 0.0, 0.0), Vector3(0.0, 2.2, 0.0), Vector3(0.0, 0.42, 0.91), WHITE, power * float(o.get("down", 1.0)), 60.0, 88.0, g)

# 옆벽 밑동의 유도등. 오른쪽을 보는 벽에 붙는다. wall 은 벽의 x, z 는 가운데다.
func guide_side(wall: float, z: float, half: float, power: float, o: Dictionary = {}) -> void:
	var foot: float = float(o.get("foot", 599.3))
	var out: float = float(o.get("out", 40.0))
	var y: float = foot - 36.0
	var slit: float = y + 16.0
	var g: int = int(o.get("group", 1))
	var skin_: Dictionary = {"tint": MACHINE * 0.7, "r": 0.8, "takes": false}
	var x: float = wall + out
	_open(Vector3(wall + 0.6, y, z - half - 11.0), Vector3(x, foot, z + half + 11.0), {"sides": "r", "hollow": true})
	for e in [[y, slit - 3.2, half + 11.0], [slit + 3.2, foot, half + 11.0]]:
		k.block(Vector3(x - 5.0, float(e[0]), z - float(e[2])), Vector3(x, float(e[1]), z + float(e[2])), Kit.M.PLAIN, skin_)
	for s in [-1.0, 1.0]:
		var q: float = z + (half + 5.5) * float(s)
		k.block(Vector3(wall + 0.6, y, q - 5.5), Vector3(x, foot, q + 5.5), Kit.M.PLAIN, skin_)
	k.block(Vector3(x - 13.0, slit - 7.0, z - half - 11.0), Vector3(x - 10.0, foot, z + half + 11.0), Kit.M.PLAIN, skin_)
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.block(Vector3(x - 3.6, slit - 2.2, z - half), Vector3(x - 2.6, slit + 2.2, z + half), Kit.M.LAMP, {"tint": TUBE, "b": Vector4(float(o.get("shine", 6.0)), 0.0, 0.0, 0.0)})
	k.kind = keep
	_shut()
	k.rect_light(Vector3(x - 16.0, y + 7.0, z), Vector3(0.0, 0.0, half * 0.96), Vector3(5.0, 0.0, 0.0), Vector3(-0.24, -1.0, 0.0), WHITE, power * float(o.get("up", 1.0)), 66.0, 89.0, g)
	k.rect_light(Vector3(x + 1.0, slit, z), Vector3(0.0, 0.0, half * 0.96), Vector3(0.0, 2.2, 0.0), Vector3(0.91, 0.42, 0.0), WHITE, power * float(o.get("down", 1.0)), 60.0, 88.0, g)

# ── 방폭문 ────────────────────────────────────────────────

# 이쪽으로 열린 방폭문 한 짝. hinge 는 경첩이 선 자리(x, z), way 는 문짝이 뻗은 쪽(단위 벡터), wide 는 문짝의 너비, t 는 두께다. way 에서 오른쪽으로 돌아선 면이 보인다.
# 앞쪽 판이 몸보다 넓어서 문틀의 턱에 걸리고, 몸의 끝에서 잠금쇠가 나와 문틀의 구멍에 꽂힌다. 세로 막대 하나가 잠금쇠를 함께 밀고 당긴다.
# pins 는 잠금쇠의 높이들. o: tint
func leaf(hinge: Vector2, way: Vector2, wide: float, y0: float, y1: float, t: float, pins: Array, o: Dictionary = {}) -> void:
	var n := Vector2(way.y, -way.x)
	var tint: Color = o.get("tint", PLATE * 1.05)
	var turn := Vector3(0.0, rad_to_deg(atan2(-way.y, way.x)), 0.0)
	var at: Callable = func(s: float, y: float, out: float) -> Vector3: return Vector3(hinge.x + way.x * s + n.x * out, y, hinge.y + way.y * s + n.y * out)
	var flat_: Callable = func(s: float, out: float) -> Vector2: return Vector2(hinge.x + way.x * s + n.x * out, hinge.y + way.y * s + n.y * out)
	var skin_: Dictionary = {"tint": tint, "r": 0.6, "seed": 311, "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": false}
	var lip_: float = t * 0.36
	var step: float = 17.0
	# 몸의 끝, 앞판의 끝, 보이는 면
	slant(flat_.call(wide - step, -t), flat_.call(wide - step, -lip_), y0 + 8.0, y1 - 6.0, Kit.M.PLAIN, skin_.merged({"tint": tint * 0.8}, true), 4.0)
	slant(flat_.call(wide, -lip_ - 1.0), flat_.call(wide, 0.0), y0, y1, Kit.M.PLAIN, skin_.merged({"tint": tint * 1.5}, true), 4.0)
	k.fold(flat_.call(wide, 0.0), flat_.call(0.0, 0.0), y0, y1)
	k.put(Kit.S.BOX, at.call(wide * 0.5, (y0 + y1) * 0.5, -lip_ * 0.5), Vector3(wide * 0.5, (y1 - y0) * 0.5, lip_ * 0.5), Kit.M.PLAIN, skin_.merged({"rot": turn}))
	var rib: Dictionary = {"rot": turn, "tint": tint * 0.86, "r": 1.0, "takes": false}
	for e in [[22.0, y0, y1, 9.0], [wide - 20.0, y0, y1, 9.0]]:      # 세로 테
		k.put(Kit.S.BOX, at.call(float(e[0]), (y0 + y1) * 0.5, 4.0), Vector3(float(e[3]), (y1 - y0) * 0.5 - 14.0, 5.0), Kit.M.PLAIN, rib)
	var bay: Array = [y0 + 20.0] + (o.get("ribs", [lerpf(y0, y1, 0.30), lerpf(y0, y1, 0.53), lerpf(y0, y1, 0.78)]) as Array) + [y1 - 18.0]
	for y in bay:
		k.put(Kit.S.BOX, at.call(wide * 0.5, float(y), 4.0), Vector3(wide * 0.5 - 12.0, 6.5, 6.0), Kit.M.PLAIN, rib)
	# 잠금쇠를 움직이는 세로 막대와 가지
	var bare: Dictionary = {"tint": SHEET * 0.8, "wear": 0.2, "r": 0.2, "b": CLEAN}
	var rail_: float = wide - 62.0
	k.bar(Kit.S.CYL, at.call(rail_, float(pins[0]) - 20.0, 12.0), at.call(rail_, float(pins[-1]) + 20.0, 12.0), 4.6, 4.6, Kit.M.GALV, bare)
	for y in pins:
		k.bar(Kit.S.CYL, at.call(rail_, float(y), 12.0), at.call(wide - 12.0, float(y), 12.0), 5.6, 5.6, Kit.M.GALV, bare)
		k.put(Kit.S.BOX, at.call(rail_, float(y), 12.0), Vector3(9.0, 9.0, 7.0), Kit.M.PLAIN, rib.merged({"tint": tint * 0.6}, true))
		k.put(Kit.S.BOX, at.call(wide - 20.0, float(y), 11.0), Vector3(10.0, 12.0, 8.0), Kit.M.PLAIN, rib.merged({"tint": tint * 0.7}, true))
	var box: float = lerpf(float(pins[0]), float(pins[-1]), 0.62)
	k.put(Kit.S.BOX, at.call(rail_ - 46.0, box, 12.0), Vector3(48.0, 17.0, 12.0), Kit.M.PLAIN, rib.merged({"tint": tint * 0.55}, true))      # 막대를 미는 유압통
	k.bar(Kit.S.CYL, at.call(rail_ - 128.0, box, 13.0), at.call(rail_ - 90.0, box, 13.0), 11.0, 11.0, Kit.M.PLAIN, {"tint": tint * 0.7, "takes": false})
	k.unfold()
	for y in pins:      # 문짝의 끝에서 나온 잠금쇠
		var a: Vector3 = at.call(wide - step - 2.0, float(y), -t * 0.68)
		var b: Vector3 = at.call(wide + 19.0, float(y), -t * 0.68)
		k.card(b.z - 4.0)
		rod(a, a.lerp(b, 0.34), 14.5, tint * 0.6, Kit.M.PLAIN, {"takes": false})
		rod(a, b, 10.5, SHEET * 1.05, Kit.M.GALV, {"b": CLEAN, "wear": 0.1, "r": 1.6})
		k.uncard()

# 문짝을 문틀에 거는 굵은 경첩. at 은 경첩의 축이다.
func knuckle(at: Vector3, r: float, half: float, tint: Color = PLATE) -> void:
	k.card(at.z + r * 0.6)
	post(at.x, at.y - half, at.y - half * 0.34, at.z, r, tint * 0.9, Kit.M.PLAIN, {"takes": false, "r": 1.6})
	post(at.x, at.y - half * 0.30, at.y + half * 0.30, at.z, r, tint * 1.1, Kit.M.PLAIN, {"takes": false, "r": 1.6})
	post(at.x, at.y + half * 0.34, at.y + half, at.z, r, tint * 0.9, Kit.M.PLAIN, {"takes": false, "r": 1.6})
	post(at.x, at.y - half - 5.0, at.y + half + 5.0, at.z, r * 0.44, SHEET, Kit.M.GALV, {"b": CLEAN})
	k.uncard()

# 문짝의 바퀴가 구르는 바닥의 둥근 레일. of 는 바닥의 덩어리 번호, a0 에서 a1 까지(도. 0 이 오른쪽, 90 이 이쪽) 돈다. y 는 바닥이다.
func quadrant(of: int, hinge: Vector2, r: float, a0: float, a1: float, y: float, many: int = 22) -> void:
	k.reopen(of)
	for i in many:
		var q: Array[Vector3] = []
		for s in [0.0, 1.0]:
			var a: float = deg_to_rad(lerpf(a0, a1, (float(i) + float(s)) / float(many)))
			q.append(Vector3(hinge.x + cos(a) * r, y - 0.2, hinge.y + sin(a) * r))
		bar(q[0], q[1], 7.0, 0.35, Color(0.020, 0.022, 0.021), Kit.M.PLAIN, {"takes": false})
		bar(q[0] - Vector3(0.0, 0.3, 0.0), q[1] - Vector3(0.0, 0.3, 0.0), 3.6, 0.6, Color(0.34, 0.36, 0.345), Kit.M.PLAIN, {"takes": false})
	k.close()

# 닫힌 방폭문. 테와 가로대가 앞으로 나와 있고 가운데에 잠금 막대가 지난다. 문틀의 턱에 물려 있다.
func shut(x0: float, x1: float, y0: float, y1: float, z: float, t: float, ribs: Array, tint: Color = PLATE) -> void:
	armor(Vector3(x0, y0, z - t), Vector3(x1, y1, z), {"tint": tint, "sides": "", "cut": 5.0})
	k.card(z + 6.0)
	for x in [x0 + 26.0, x1 - 26.0]:
		k.block(Vector3(float(x) - 9.0, y0 + 14.0, z), Vector3(float(x) + 9.0, y1 - 12.0, z + 6.0), Kit.M.PLAIN, {"tint": tint * 0.84, "r": 1.0, "takes": false})
	for y in ribs:
		k.block(Vector3(x0 + 14.0, float(y) - 8.0, z), Vector3(x1 - 14.0, float(y) + 8.0, z + 7.0), Kit.M.PLAIN, {"tint": tint * 0.84, "r": 1.0, "takes": false})
	k.uncard()

# ── 발판 ──────────────────────────────────────────────────

# 발판을 드는 강철 까치발. 벽에서 앞으로 뻗은 삼각 판이다. x 는 가운데, wall 은 벽의 앞면, front 는 앞 끝, y0 은 윗변, y1 은 벽에 닿는 아래 끝이다.
func knee(x: float, wall: float, front: float, y0: float, y1: float, half: float = 5.0, tint: Color = DEEP * 1.6) -> void:
	const TIP: float = 0.14
	var reach: float = front - wall
	var skin_: Dictionary = {"tint": tint, "r": 0.3, "takes": false}
	k.fold(Vector2(x, front), Vector2(x, wall), y0, y1)
	k.put(Kit.S.TAPER, Vector3(x, (y0 + y1) * 0.5, wall), Vector3(reach, (y1 - y0) * 0.5, half - 1.0), Kit.M.PLAIN, skin_.merged({"rot": Vector3(0.0, 90.0, 0.0), "a": Vector4(1.0, TIP, 0.0, 1.0)}))
	k.unfold()
	k.slope(x - half, x + half, [[y0, front], [y1, wall + reach * TIP]])
	k.bar(Kit.S.BOX, Vector3(x, y0, front - 1.2), Vector3(x, y1, wall + reach * TIP - 1.2), half, 1.2, Kit.M.PLAIN, skin_)
	k.unfold()

# 강철 늑골. 벽에서 앞으로 나온 T 꼴 기둥이고 천장까지 닿는다. 앞을 보는 판이 두껍고 그 뒤의 몸은 좁다. 벽을 칸으로 나누고 장갑 턱을 든다.
# x0~x1 은 앞판의 너비, wall 은 벽의 앞면, front 는 앞판의 앞면, top 은 천장이다. o: tint, thick(앞판의 두께 26), web(몸이 앞판보다 좁은 만큼 15), foot
func rib(x0: float, x1: float, wall: float, front: float, top: float, o: Dictionary = {}) -> void:
	var foot: float = float(o.get("foot", 599.3))
	var thick: float = float(o.get("thick", 26.0))
	var in_: float = float(o.get("web", 15.0))
	var tint: Color = o.get("tint", PLATE * 0.80)
	k.solid(Vector3(x0 + in_, top + SOLE, wall - 2.0), Vector3(x1 - in_, foot, front - thick + 2.0), Kit.M.GALV, {"tint": tint * 1.5, "r": 0.8, "b": CLEAN, "wear": 0.0, "takes": true, "seed": int(x0) & 511}, {"sides": "lr"})
	armor(Vector3(x0, top + SOLE, front - thick), Vector3(x1, foot, front), {"tint": tint, "cut": 7.0, "bolts": corners(x0, x1, top + 30.0, foot - 4.0, 17.0, 118.0), "r": 4.0})
	armor(Vector3(x0 - 9.0, foot - 30.0, wall + 40.0), Vector3(x1 + 9.0, foot, front + 9.0), {"tint": tint * 0.9, "cut": 7.0})      # 밑동을 감싼 굽
	# 천장을 받치는 어깨. 앞판 뒤에서 양옆으로 벌어진다
	var half: float = (x1 - x0) * 0.5
	var arm: float = float(o.get("arm", 58.0))
	if arm > 0.0:
		k.card(front - thick)
		k.put(Kit.S.TAPER, Vector3((x0 + x1) * 0.5, top + SOLE + arm * 0.42, front - thick - 9.0), Vector3(half + arm, arm * 0.42, 9.0), Kit.M.GALV, {"tint": tint * 1.4, "b": CLEAN, "wear": 0.0, "takes": false, "a": Vector4(1.0, (half - 4.0) / (half + arm), 0.0, 1.0)})
		k.uncard()

# 장갑 턱. 두꺼운 강판을 까치발이 받친 발판이다. y 는 밟는 윗면, at 은 까치발의 x 들, wall 은 까치발이 박힌 벽의 앞면이다. 포탑은 이 판의 밑에 매달린다.
# o: z0(판의 뒤 끝 -70), z1(6.4), thick(16), drop(까치발이 벽에 닿는 데까지의 높이 130), rail(난간 true)
func ledge(x0: float, x1: float, y: float, at: Array, wall: float, o: Dictionary = {}) -> void:
	var z0: float = float(o.get("z0", -70.0))
	var z1: float = float(o.get("z1", 6.4))
	var thick: float = float(o.get("thick", 16.0))
	_deck(x0, x1, y, z0, z1, {"solid": true})
	k.solid(Vector3(x0 + 2.0, y + 2.6, z0 + 2.0), Vector3(x1 - 2.0, y + thick, z1 - 2.4), Kit.M.PLAIN, {"tint": DEEP * 1.5, "r": 1.6, "takes": false}, {"sides": ""})
	for x in at:
		knee(float(x), wall, z1 - 16.0, y + thick, y + float(o.get("drop", 130.0)))
	if bool(o.get("rail", true)):
		p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 3.0, 33.0, 52.0, Color(0.028, 0.028, 0.029), 1.2, true)

# 배에서 쓰는 것과 같은 수밀 해치. 귀퉁이를 자른 문짝을 테에 대고 둘레의 걸쇠 여섯으로 누른다. x 는 가운데, sill 은 문턱의 높이, z 는 벽의 앞면이다. 사람이 드나드는 크기다.
func hatchway(x: float, sill: float, z: float, half: float = 27.0, tall: float = 92.0, tint: Color = PLATE * 0.86) -> void:
	k.card(z + 7.0)
	for e in [[half + 9.0, tall + 18.0, 0.0, 5.0, 0.55], [half, tall, 4.0, 7.0, 1.0]]:      # 테와 문짝
		var w: float = float(e[0])
		var h: float = float(e[1])
		var skin_: Dictionary = {"tint": tint * 1.6 * float(e[4]), "b": CLEAN, "wear": 0.0, "r": 1.0, "takes": false}
		var mid: float = sill - tall * 0.5
		var z0: float = z + float(e[2])
		var z1: float = z + float(e[3])
		const CLIP: float = 13.0
		k.block(Vector3(x - w, mid - h * 0.5 + CLIP, z0), Vector3(x + w, mid + h * 0.5 - CLIP, z1), Kit.M.GALV, skin_)
		for s in [-1.0, 1.0]:
			var a: Vector4 = Vector4((w - CLIP) / w, 1.0, 0.0, 1.0) if float(s) < 0.0 else Vector4(1.0, (w - CLIP) / w, 0.0, 1.0)
			k.put(Kit.S.TAPER, Vector3(x, mid + (h - CLIP) * 0.5 * float(s), (z0 + z1) * 0.5), Vector3(w, CLIP * 0.5, (z1 - z0) * 0.5), Kit.M.GALV, skin_.merged({"a": a}))
	for q in [0.20, 0.52, 0.82]:
		for s in [-1.0, 1.0]:
			var y: float = sill - tall * float(q)
			bar(Vector3(x + (half + 6.0) * float(s), y - 5.0 * float(s), z + 9.0), Vector3(x + (half - 7.0) * float(s), y + 5.0 * float(s), z + 9.0), 2.2, 2.0, DEEP * 1.8)
			rod(Vector3(x + (half + 5.0) * float(s), y - 4.0 * float(s), z + 4.0), Vector3(x + (half + 5.0) * float(s), y - 4.0 * float(s), z + 11.0), 2.6, DEEP * 1.4)
	k.put(Kit.S.TUBE, Vector3(x, sill - tall * 0.54, z + 13.0), Vector3(11.0, 1.4, 11.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": DEEP * 2.2, "wear": 0.6, "a": Vector4(2.2, 0.0, 0.0, 0.0)})
	for t in [30.0, 90.0, 150.0]:
		k.put(Kit.S.BOX, Vector3(x, sill - tall * 0.54, z + 13.0), Vector3(10.0, 0.9, 0.9), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, float(t)), "tint": DEEP * 2.0, "wear": 0.5})
	rod(Vector3(x, sill - tall * 0.54, z + 6.0), Vector3(x, sill - tall * 0.54, z + 14.0), 2.6, DEEP * 1.8)
	k.uncard()

# ── 탄 ────────────────────────────────────────────────────

# 급탄 띠. 탄을 세로로 엮은 띠가 벽 뒤의 레일을 타고 간다. line 은 x 를 받아 탄의 가운데 높이를 돌려주는 함수, z 는 띠의 깊이다. o: r(5.4), tall(38), step(탄의 간격)
func rounds(x0: float, x1: float, line: Callable, z: float, o: Dictionary = {}) -> void:
	var r: float = float(o.get("r", 7.0))
	var tall: float = float(o.get("tall", 46.0))
	var step: float = float(o.get("step", r * 2.0 + 2.2))
	var tint: Color = o.get("tint", BRASS)
	k.card(z + r * 0.6)
	var x: float = x0
	while x < x1:
		var y: float = line.call(x)
		var y1: float = y + tall * 0.5
		post(x, y1 - tall * 0.60, y1 - 2.4, z, r, tint, Kit.M.GALV, {"b": CLEAN, "wear": 0.1, "r": 0.8})
		post(x, y1 - 1.8, y1, z, r, tint * 0.9, Kit.M.GALV, {"b": CLEAN, "wear": 0.1})
		post(x, y1 - tall * 0.70, y1 - tall * 0.60, z, r * 0.78, tint * 1.05, Kit.M.GALV, {"b": CLEAN, "wear": 0.1})
		k.put(Kit.S.CONE, Vector3(x, y1 - tall * 0.85, z), Vector3(r * 0.76, tall * 0.15, r * 0.76), Kit.M.PLAIN, {"tint": Color(0.050, 0.054, 0.053), "takes": false, "a": Vector4(r * 0.16, r * 0.76, 0.0, 0.0)})
		for q in [0.30, 0.52]:      # 탄과 탄을 잇는 고리
			k.block(Vector3(x - step * 0.5, y1 - tall * float(q) - 2.0, z + r * 0.4), Vector3(x + step * 0.5, y1 - tall * float(q) + 2.0, z + r + 0.7), Kit.M.PLAIN, {"tint": Color(0.034, 0.038, 0.036), "r": 0.6, "takes": false})
		x += step
	k.uncard()

# ── 껍데기 ────────────────────────────────────────────────

# 강판을 깐 바닥의 이음매와 앞면. of 는 바닥의 덩어리 번호다. 앞면(바닥판을 자른 단면)에는 용접해 이은 강판을 붙인다. seams 는 앞뒤로 난 이음매의 x 들, rows 는 가로 이음매의 z 들이다.
func deckplates(of: int, map: Dictionary, back: float, edge: float, seams: Array, rows: Array, thick: float = 66.0) -> void:
	var wide: float = (map["world_size"] as Vector2).x
	var gy: float = MapData.ground_y(map)
	k.reopen(of)
	for x in seams:
		k.block(Vector3(float(x) - 0.8, gy - 0.12, back), Vector3(float(x) + 0.8, gy + 1.0, edge - 4.0), Kit.M.PLAIN, DULL)
	for z in rows:
		k.block(Vector3(-300.0, gy - 0.12, float(z) - 0.9), Vector3(wide + 180.0, gy + 1.0, float(z) + 0.9), Kit.M.PLAIN, DULL)
	var d: RandomNumberGenerator = dice(Vector3(wide, gy, thick))
	var x: float = -400.0
	while x < wide + 200.0:
		var to: float = minf(x + d.randf_range(170.0, 340.0), wide + 200.0)
		k.block(Vector3(x + 0.7, gy + 13.6, edge - 3.0), Vector3(to - 0.7, gy + thick - 9.0, edge - 0.6), Kit.M.PLAIN, {"tint": HULL * d.randf_range(0.92, 1.1), "r": 0.5, "seed": int(d.randi() & 511), "b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": true})
		x = to
	k.block(Vector3(-400.0, gy + thick - 9.0, edge - 22.0), Vector3(wide + 200.0, gy + thick, edge + 0.4), Kit.M.PLAIN, {"tint": HULL * 0.7, "r": 1.0, "takes": false})
	k.close()

# 나가는 문이 달린 끝 벽을 강판으로 짓고 그 방의 장치를 놓는다. 하는 일은 finish 와 같다.
func close_end(map: Dictionary, room: String, base_: int, group: int, back: float, top: float, tint: Color = PLATE) -> Array:
	var dev: RefCounted = Devices.new(k)
	dev.group = group
	dev.base = base_
	var end: float = Devices.exit_at(map).x - 62.0
	var from: int = k.masses.size()
	dev.mount(map, room, back - 2.0, Kit.M.PLAIN, {"tint": tint, "r": 0.8, "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": true, "seed": 77})
	var lid: float = top + 0.6
	for i in range(from, k.masses.size()):
		var m: Dictionary = k.masses[i]
		if absf((m["lo"] as Vector3).x - end) > 1.0 or (m["hi"] as Vector3).y < MapData.ground_y(map) - 100.0:
			continue
		m["lo"] = Vector3(end, lid, (m["lo"] as Vector3).z)
		for e in k._p:
			var at: Vector3 = e["at"]
			var h: Vector3 = e["h"]
			if int(e["own"]) == i and at.y - h.y < lid:
				var lo: float = minf(lid, at.y + h.y - 0.5)
				e["h"] = Vector3(h.x, (at.y + h.y - lo) * 0.5, h.z)
				e["at"] = Vector3(at.x, (at.y + h.y + lo) * 0.5, at.z)
	return dev.place(map, room)

# ── 바닥 아래 ─────────────────────────────────────────────

# 바닥 아래의 용수철. 산을 파고 지은 방폭 시설은 건물을 바위에 바로 놓지 않고 굵은 용수철에 얹는다. 강철 상자로 된 바닥 밑에 용수철이 무리 지어 서 있고, 그 사이로 거친 바위가 보인다.
# lamp 는 등의 빛 묶음, fill_ 은 고인 빛의 묶음이다. o: springs([x, z]들), lamps([x, 세기]들), girders(바닥을 받치는 보의 x 들), thick(66)
func springs(map: Dictionary, lamp: int, fill_: int, o: Dictionary = {}) -> void:
	const WALL: float = -420.0
	const R: float = 31.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 66.0))
	var bed: float = foot + 128.0
	var was: String = k.zone
	k.zone = "low"
	var rock: Dictionary = {"tint": Color(0.105, 0.108, 0.103), "b": Vector4(1000.0, 1000.0, 1.0, 1.0), "wear": 0.9, "r": 3.0, "seed": 45}
	k.solid(Vector3(-400.0, foot - 6.0, WALL - 60.0), Vector3(wide + 200.0, bed + 40.0, WALL), Kit.M.CONCRETE, rock)
	k.solid(Vector3(-400.0, bed, WALL), Vector3(wide + 200.0, bed + 240.0, 4.0), Kit.M.CONCRETE, rock.merged({"tint": Color(0.092, 0.095, 0.090)}, true), {"sides": "t"})
	for x in o.get("girders", []):      # 바닥 밑을 앞뒤로 지나는 보. 앞에서는 끝의 I 꼴만 보인다
		k.solid(Vector3(float(x) - 15.0, foot, WALL), Vector3(float(x) + 15.0, foot + 12.0, -4.0), Kit.M.PLAIN, {"tint": HULL, "r": 0.6, "takes": false}, {"sides": "lr"})
	for e in o.get("springs", []):
		var x: float = float(e[0])
		var z: float = float(e[1])
		var y0: float = foot + 9.0
		var y1: float = bed - 19.0
		k.card(z + R * 0.6)
		k.put(Kit.S.COIL, Vector3(x, (y0 + y1) * 0.5, z), Vector3((y1 - y0) * 0.5, R, R), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, 90.0), "tint": SHEET * 0.62, "wear": 0.2, "a": Vector4(20.0, 5.6, 0.0, 0.0), "b": CLEAN, "seed": int(absf(x)) & 511})
		post(x, foot, y0 + 2.0, z, R * 1.06, HULL * 1.3, Kit.M.PLAIN, {"takes": false})
		post(x, y1 - 2.0, y1 + 5.0, z, R * 1.10, HULL * 1.3, Kit.M.PLAIN, {"takes": false})
		p.plate(Vector3(x - R * 1.34, y1 + 5.0, z - R * 1.34), Vector3(x + R * 1.34, bed + 1.0, z + R * 0.6 - 1.0), HULL, 0.5)
		k.uncard()
	for e in o.get("lamps", []):
		p.tube(Vector3(float(e[0]), foot + 5.0, float(e[2]) if (e as Array).size() > 2 else -150.0), 19.0, float(e[1]), lamp, WHITE)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * (float(i) + 0.5), foot + 24.0, 170.0), Vector3(146.0, 0.0, 0.0), Vector3(0.0, 20.0, 14.0), Vector3(0.0, 0.26, -0.96), WHITE, float(o.get("dim", 0.42)), 60.0, 86.0, fill_)
	k.zone = was
