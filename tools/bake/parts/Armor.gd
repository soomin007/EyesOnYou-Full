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

# 장갑판 한 장. 앞의 네 모서리를 비스듬히 갈아서 두께가 보인다. 갈아 낸 자리는 앞면의 그림에 납작하게 담기므로, 가까이 있는 큰 판에서 4 를 넘기면 화면 끝에서 그만큼 넓어 보인다. lo 와 hi 는 두 모서리이고, 뒷벽의 앞면에 얹어 쓴다.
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
# pins 는 잠금쇠의 높이들. o: tint, eye(구울 때 눈이 있는 x. 문이 화면에 가장 오래 머무는 카메라로 적는다. 비스듬한 면에서 솟은 테가 어긋나지 않는다)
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
	k.fold(flat_.call(wide, 5.0), flat_.call(0.0, 5.0), y0, y1, float(o.get("eye", NAN)))      # 판과 솟은 테의 가운데 깊이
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
		var q: Array[Vector2] = []
		for s in [0.0, 1.0]:
			var a: float = deg_to_rad(lerpf(a0, a1, (float(i) + float(s)) / float(many)))
			q.append(hinge + Vector2(cos(a), sin(a)) * r)
		var w: Array = _way(q[0], q[1])
		var mid: Vector2 = (q[0] + q[1]) * 0.5
		for e in [[7.0, 0.3, Color(0.020, 0.022, 0.021)], [3.6, 0.42, Color(0.34, 0.36, 0.345)]]:      # 바닥에서 0.5px 넘게 솟으면 바닥의 그림에 담기지 않는다. bar 는 눕힌 방향에 따라 넓은 쪽이 서 버리므로 쓰지 않는다
			k.put(Kit.S.BOX, Vector3(mid.x, y + 0.1, mid.y), Vector3(float(w[0]) * 0.5 + 0.8, float(e[1]), float(e[0])), Kit.M.PLAIN, {"rot": w[2], "tint": e[2], "r": 0.0, "takes": false})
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
	armor(Vector3(x0, top + SOLE, front - thick), Vector3(x1, foot, front), {"tint": tint, "cut": 4.0, "bolts": corners(x0, x1, top + 30.0, foot - 4.0, 17.0, 118.0), "r": 4.0})
	armor(Vector3(x0 - 9.0, foot - 30.0, wall + 40.0), Vector3(x1 + 9.0, foot, front + 9.0), {"tint": tint * 0.9, "cut": 4.0, "sides": "lrt"})      # 밑동을 감싼 굽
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
	k.solid(Vector3(x0 + 2.0, y + 2.6, z0 + 2.0), Vector3(x1 - 2.0, y + thick, z1 - 2.4), Kit.M.PLAIN, {"tint": DEEP * 1.5, "r": 1.6, "takes": false}, {"sides": "lr"})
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

# ── 천장 레일과 격납 포드 ─────────────────────────────────

# 두 점을 잇는 세운 면의 방향. [길이, 바깥을 보는 쪽(x, z), 도형을 돌릴 각도]
static func _way(a: Vector2, b: Vector2) -> Array:
	var d: Vector2 = b - a
	return [d.length(), Vector2(-d.y, d.x).normalized(), Vector3(0.0, rad_to_deg(atan2(-d.y, d.x)), 0.0)]

# 천장에 매단 외줄 레일. line 은 위에서 내려다본 꺾은선 [x, z] 들이고, y 는 레일의 아랫면이다. 휘는 곳은 짧은 토막으로 나누어 적는다.
# 토막마다 제 면에 구워서, 뒤에서 앞으로 나오는 동안에도 깊이가 어긋나지 않는다. hangs 는 천장에 매단 자리 [x, 천장의 높이] 들이다.
func monorail(line: Array, y: float, hangs: Array, tint: Color = MACHINE) -> void:
	const H: float = 26.0
	for i in line.size() - 1:
		var a := Vector2(float(line[i][0]), float(line[i][1]))
		var b := Vector2(float(line[i + 1][0]), float(line[i + 1][1]))
		var w: Array = _way(a, b)
		var mid := Vector3((a.x + b.x) * 0.5, y - H * 0.5, (a.y + b.y) * 0.5)
		k.fold(a, b, y - H - 1.0, y + 1.0)
		for e in [[0.0, H * 0.5, 1.6, 0.8], [H * 0.5 - 2.0, 2.0, 8.0, 1.3], [-H * 0.5 + 2.0, 2.0, 8.0, 1.1]]:
			k.put(Kit.S.BOX, mid + Vector3(0.0, float(e[0]), 0.0), Vector3(float(w[0]) * 0.5 + 0.4, float(e[1]), float(e[2])), Kit.M.PLAIN, {"rot": w[2], "tint": tint * float(e[3]), "r": 0.6, "takes": false})
		k.unfold()
	for e in hangs:
		var x: float = float(e[0])
		var z: float = along(line, x)
		k.card(z)
		k.block(Vector3(x - 5.0, float(e[1]) + SOLE, z - 1.5), Vector3(x + 5.0, y - H + 2.0, z + 1.5), Kit.M.PLAIN, {"tint": tint * 0.8, "r": 0.4, "takes": false})
		k.block(Vector3(x - 13.0, y - H - 5.0, z - 8.0), Vector3(x + 13.0, y - H + 3.0, z + 9.0), Kit.M.PLAIN, {"tint": tint, "r": 0.8, "takes": false})
		k.uncard()

# 꺾은선 [x, z] 위에서 x 의 깊이
static func along(line: Array, x: float) -> float:
	for i in line.size() - 1:
		if x <= float(line[i + 1][0]):
			return lerpf(float(line[i][1]), float(line[i + 1][1]), clampf((x - float(line[i][0])) / (float(line[i + 1][0]) - float(line[i][0])), 0.0, 1.0))
	return float(line[-1][1])

# 레일의 아래 날개를 양쪽에서 문 대차. x 와 z 는 레일 위의 자리, y 는 레일의 아랫면이다. to 는 매단 물건의 윗면이고, 적지 않으면 빈 고리만 달려 있다.
func trolley(x: float, z: float, y: float, to: float = NAN, tint: Color = MACHINE) -> void:
	var skin_: Dictionary = {"tint": tint * 1.1, "r": 1.0, "takes": false}
	k.card(z + 12.0)
	for s in [-1.0, 1.0]:
		var at: float = x + 27.0 * float(s)
		k.block(Vector3(at - 10.0, y - 19.0, z + 9.5), Vector3(at + 10.0, y + 13.0, z + 13.0), Kit.M.PLAIN, skin_)
		disc(Vector3(at, y - 9.0, z + 14.0), 6.6, 1.6, Kit.M.GALV, {"tint": SHEET, "b": CLEAN, "wear": 0.1})
		disc(Vector3(at, y - 9.0, z + 15.6), 2.2, 0.8, Kit.M.PLAIN, {"tint": DEEP, "takes": false})
	k.block(Vector3(x - 42.0, y + 9.0, z - 10.0), Vector3(x + 42.0, y + 20.0, z + 12.4), Kit.M.PLAIN, {"tint": tint * 0.9, "r": 1.2, "takes": false})
	if is_nan(to):
		k.put(Kit.S.TUBE, Vector3(x, y + 29.0, z), Vector3(10.0, 2.0, 10.0), Kit.M.GALV, {"rot": Vector3(90.0, 0.0, 0.0), "tint": SHEET * 0.8, "b": CLEAN, "a": Vector4(3.0, 0.0, 0.0, 0.0)})
	else:
		k.block(Vector3(x - 15.0, y + 18.0, z - 8.0), Vector3(x + 15.0, to + 1.0, z + 9.0), Kit.M.PLAIN, {"tint": tint * 0.7, "r": 1.0, "takes": false})
	k.uncard()

# 포탑을 넣어 두는 격납 포드. 여섯모 통을 앞에서 본 반쪽이고, 앞면과 비스듬한 두 옆면을 저마다의 면에 굽는다. 앞면이 가운데에서 갈라지는 두 짝 문이다. 천장 레일에 매달려 옮겨 다닌다.
# 문이 벌어지면 그 틈으로 속의 기계와 작은 등이 보인다. 총열처럼 보이는 것은 넣지 않는다. 진짜 포탑은 게임이 그린다.
# x 는 가운데, front 는 앞면의 z, y0~y1 은 몸통의 위아래다. 레일은 x 와 front - deep * 0.8 을 지나야 한다.
# o: half(몸통의 반 너비 104), face(앞면의 반 너비), deep(앞면에서 가장 넓은 데까지의 깊이), gap(문이 벌어진 반 너비. 0 이면 닫혔다), power(속의 등), group, tint, hoops(둘레의 테의 높이들), rail(레일의 아랫면), empty(속이 비었다)
func pod(x: float, front: float, y0: float, y1: float, o: Dictionary = {}) -> void:
	var half: float = float(o.get("half", 104.0))
	var face: float = float(o.get("face", half * 0.56))
	var deep: float = float(o.get("deep", half * 0.60))
	var gap: float = float(o.get("gap", 0.0))
	var back: float = front - deep
	var d: RandomNumberGenerator = dice(Vector3(x, y0, front))
	var tint: Color = (o.get("tint", PLATE * 0.92) as Color) * d.randf_range(0.95, 1.06)
	var skin_: Dictionary = {"tint": tint * 1.7, "r": 0.8, "seed": int(d.randi() & 511), "b": CLEAN, "wear": 0.0, "takes": true}
	var band: Dictionary = {"tint": tint * 1.35, "r": 1.4, "b": CLEAN, "wear": 0.0, "takes": false}
	var hoops: Array = o.get("hoops", [lerpf(y0, y1, 0.32), lerpf(y0, y1, 0.70)])
	var rings: Array = [[y0 + 3.0, 11.0, 7.0], [y1 - 2.0, 13.0, 8.0]]      # [높이, 반 높이, 나온 길이]
	for h in hoops:
		rings.append([float(h), 5.5, 3.4])
	for s in [-1.0, 1.0]:      # 비스듬한 옆면. 문짝의 바깥쪽이다
		var a: Vector2 = Vector2(x - half, back) if float(s) < 0.0 else Vector2(x + face, front)
		var b: Vector2 = Vector2(x - face, front) if float(s) < 0.0 else Vector2(x + half, back)
		var w: Array = _way(a, b)
		var n: Vector2 = w[1]
		var mid: Vector2 = (a + b) * 0.5
		var past: Vector2 = (b - a).normalized() * 9.0      # 둘레의 테는 몸통보다 나와 있어서 뒤 끝을 조금 늘려 담는다
		k.fold(a - past if float(s) < 0.0 else a, b if float(s) < 0.0 else b + past, y0 - 9.0, y1 + 12.0, NAN, float(s))
		k.put(Kit.S.BOX, Vector3(mid.x - n.x * 6.0, (y0 + y1) * 0.5, mid.y - n.y * 6.0), Vector3(float(w[0]) * 0.5, (y1 - y0) * 0.5, 6.0), Kit.M.GALV, skin_.merged({"rot": w[2]}))
		for e in rings:
			k.put(Kit.S.BOX, Vector3(mid.x + n.x * float(e[2]) * 0.2, float(e[0]), mid.y + n.y * float(e[2]) * 0.2), Vector3(float(w[0]) * 0.5 + float(e[2]) * 0.6, float(e[1]), float(e[2]) * 0.8), Kit.M.GALV, band.merged({"rot": w[2]}))
		k.unfold()
	# 앞면의 두 짝 문과 둘레의 테
	k.card(front + 2.0)
	var slit: float = maxf(gap, 0.8)
	for s in [-1.0, 1.0]:
		var x0: float = x + slit if float(s) > 0.0 else x - face
		var x1: float = x + face if float(s) > 0.0 else x - slit
		k.block(Vector3(x0, y0, front - 12.0), Vector3(x1, y1, front), Kit.M.GALV, skin_)
		for h in hoops:
			k.block(Vector3(x0, float(h) - 5.5, front - 2.0), Vector3(x1, float(h) + 5.5, front + 3.4), Kit.M.GALV, band)
		var edge: float = x0 + 5.0 if float(s) > 0.0 else x1 - 5.0      # 문짝의 끝에 덧댄 두꺼운 테
		k.block(Vector3(edge - 5.0, y0 + 12.0, front - 14.0), Vector3(edge + 5.0, y1 - 14.0, front + 4.2), Kit.M.GALV, band)
	for i in 2:
		var e: Array = rings[i]
		k.block(Vector3(x - face - float(e[2]) * 0.4, float(e[0]) - float(e[1]), front - 6.0), Vector3(x + face + float(e[2]) * 0.4, float(e[0]) + float(e[1]), front + float(e[2])), Kit.M.GALV, band)
	if gap <= 0.0:      # 닫힌 문을 무는 걸쇠 둘
		for q in [0.26, 0.62, 0.84]:
			var y: float = lerpf(y0, y1, float(q))
			k.block(Vector3(x - 15.0, y - 6.0, front + 3.0), Vector3(x + 15.0, y + 6.0, front + 9.0), Kit.M.PLAIN, {"tint": tint * 0.7, "r": 1.4, "takes": false})
	k.uncard()
	# 뚜껑의 윗면. 발판 위에 올라서면 내려다보인다
	k.solid(Vector3(x - face - 4.0, y0 - 8.0, back + 2.0), Vector3(x + face + 4.0, y0 + 8.0, front - 13.0), Kit.M.PLAIN, {"tint": tint, "r": 0.6, "takes": false}, {"sides": "t"})
	if gap > 0.0:
		_guts(x, front, back, y0, y1, face, gap, o)
	if o.has("rail"):
		trolley(x, back + deep * 0.2, float(o["rail"]), y0 - 8.0)

# 벌어진 문틈으로 보이는 포드의 속. 가운데에 접힌 기계가 서 있고, 위에 작은 등이 있다. 빈 포드에는 물건을 물고 있던 집게와 늘어진 전선만 있다.
func _guts(x: float, front: float, back: float, y0: float, y1: float, face: float, gap: float, o: Dictionary) -> void:
	var dark: Dictionary = {"tint": HULL * 1.5, "r": 0.6, "takes": false}
	var wall: float = back - 26.0
	k.solid(Vector3(x - face - 14.0, y0, wall - 6.0), Vector3(x + face + 14.0, y1, wall), Kit.M.PLAIN, dark, {"sides": ""})
	k.solid(Vector3(x - face - 8.0, y1 - 12.0, wall), Vector3(x + face + 8.0, y1, front - 14.0), Kit.M.PLAIN, dark, {"sides": "t"})
	for s in [-1.0, 1.0]:      # 문짝의 두께가 보이는 면
		var q: float = x + gap * float(s)
		k.solid(Vector3(minf(q, q + 12.0 * float(s)), y0 + 12.0, front - 34.0), Vector3(maxf(q, q + 12.0 * float(s)), y1 - 14.0, front - 12.6), Kit.M.PLAIN, {"tint": HULL * 2.2, "r": 0.6, "takes": false}, {"sides": "l" if float(s) > 0.0 else "r"})
	var z: float = lerpf(back, front, 0.30)
	var bare: Dictionary = {"b": CLEAN, "wear": 0.2}
	k.card(z + 6.0 if bool(o.get("empty", false)) else z + 14.0)      # 둥근 기계는 앞쪽 겉이 보인다. 겉의 깊이는 축보다 0~28 앞이다
	if bool(o.get("empty", false)):
		# 물건을 물고 있던 집게. 한쪽 기둥에만 두 개가 층층이 달려 있다. 양쪽에서 마주 보고 기울면 사람의 얼굴처럼 읽힌다
		var q: float = x - gap * 0.66
		post(q, y0 + 8.0, y1 - 12.0, z, 4.6, SHEET * 0.8, Kit.M.GALV, bare)
		for e in [[0.34, 40.0], [0.66, 31.0]]:
			var y: float = lerpf(y0, y1, float(e[0]))
			post(q, y - 9.0, y + 9.0, z, 9.0, MACHINE * 0.9, Kit.M.PLAIN, {"takes": false, "r": 1.4})
			k.block(Vector3(q + 6.0, y - 3.6, z - 5.0), Vector3(q + float(e[1]), y + 3.6, z + 5.0), Kit.M.PLAIN, {"tint": MACHINE * 1.1, "r": 1.2, "takes": false})
			k.block(Vector3(q + float(e[1]) - 5.0, y - 3.6, z - 6.0), Vector3(q + float(e[1]), y + 13.0, z + 6.0), Kit.M.PLAIN, {"tint": MACHINE * 0.8, "r": 1.2, "takes": false})
		p.sag(Vector3(x - 18.0, y0 + 14.0, z - 8.0), Vector3(x + 26.0, y0 + 14.0, z - 8.0), 74.0, 1.8, DEEP)
		p.sag(Vector3(x - 6.0, y0 + 14.0, z - 5.0), Vector3(x + 34.0, y0 + 14.0, z - 5.0), 46.0, 1.4, DEEP)
	else:
		var mid: float = lerpf(y0, y1, 0.52)
		post(x, y0 + 6.0, y1 - 10.0, z, 9.0, SHEET, Kit.M.GALV, bare)      # 가운데 축
		for e in [[0.16, 30.0, 6.0, 1.3], [0.24, 23.0, 9.0, 0.9], [0.60, 27.0, 13.0, 1.1], [0.72, 33.0, 5.0, 1.4], [0.90, 36.0, 9.0, 1.0]]:      # 축에 꿴 원판과 통
			var y: float = lerpf(y0, y1, float(e[0]))
			post(x, y - float(e[2]), y + float(e[2]), z, float(e[1]), MACHINE * float(e[3]), Kit.M.PLAIN, {"takes": false, "r": 1.6})
		k.put(Kit.S.COIL, Vector3(x, lerpf(y0, y1, 0.42), z), Vector3((y1 - y0) * 0.115, 19.0, 19.0), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, 90.0), "tint": SHEET * 0.9, "wear": 0.1, "a": Vector4(9.0, 2.7, 0.0, 0.0), "b": CLEAN})
		for s in [-1.0, 1.0]:      # 축을 따라 오르내리는 두 막대와 그 위의 전동기
			var q: float = x + 31.0 * float(s)
			post(q, y0 + 10.0, y1 - 12.0, z - 13.0, 3.0, SHEET * 0.7, Kit.M.GALV, bare)
			post(q, mid + 26.0 * float(s), mid + 26.0 * float(s) + 34.0, z - 9.0, 9.5, MACHINE * 0.8, Kit.M.PLAIN, {"takes": false, "r": 1.6})
		p.sag(Vector3(x - 40.0, lerpf(y0, y1, 0.18), z + 9.0), Vector3(x + 12.0, lerpf(y0, y1, 0.20), z + 9.0), 60.0, 1.7, DEEP)
	k.uncard()
	if float(o.get("power", 0.0)) > 0.0:
		p.tube(Vector3(x - gap * 0.2, y0 + 20.0, front - 24.0), minf(gap * 0.62, 30.0), float(o["power"]), int(o.get("group", 1)), WHITE)

# 천장판을 뚫은 긴 틈의 등. 벽을 따라 벽에서 조금 떨어뜨려 놓으면 빛이 벽을 위에서 아래로 훑어 판의 이음매와 볼트가 도드라진다. 벽이 꺾이면 틈도 꺾어서 벽과 나란히 놓는다.
# of 는 천장의 덩어리 번호다. 틈은 천장의 아랫면에 함께 담긴다. a 와 b 는 위에서 내려다본 틈의 두 끝(x, z)이고 왼쪽을 먼저 적는다. y 는 천장의 아랫면이다.
# o: tilt(벽 쪽으로 기운 몫 0.30. 음수면 이쪽으로 기운다), inner(5), outer(24), deep(틈의 반 폭 5), shine(틈이 화면에 보이는 밝기 5)
func cove(of: int, a: Vector2, b: Vector2, y: float, power: float, group: int, o: Dictionary = {}) -> void:
	var w: Array = _way(a, b)
	var mid: Vector2 = (a + b) * 0.5
	var n: Vector2 = w[1]
	var deep: float = float(o.get("deep", 5.0))
	var tilt: float = float(o.get("tilt", 0.30))
	var half: float = float(w[0]) * 0.5
	k.reopen(of)
	for s in [-1.0, 1.0]:      # 틈의 앞뒤에 댄 테
		var q: Vector2 = mid + n * (deep + 3.4) * float(s)
		k.put(Kit.S.BOX, Vector3(q.x, y, q.y), Vector3(half + 6.0, 0.4, 3.2), Kit.M.PLAIN, {"rot": w[2], "tint": HULL * 1.9, "r": 0.0, "takes": false})
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BOX, Vector3(mid.x, y, mid.y), Vector3(half, 0.3, deep), Kit.M.LAMP, {"rot": w[2], "tint": WHITE, "b": Vector4(float(o.get("shine", 5.0)), 0.0, 0.0, 0.0), "r": 0.0})
	k.kind = keep
	k.close()
	k.rect_light(Vector3(mid.x, y + 1.6, mid.y), Vector3(b.x - a.x, 0.0, b.y - a.y) * 0.49, Vector3(n.x, 0.0, n.y) * deep, Vector3(-n.x * tilt, 1.0, -n.y * tilt), WHITE, power, float(o.get("inner", 5.0)), float(o.get("outer", 24.0)), group)

# 그 틈에서 떨어지는 빛이 먼지에 비쳐 보이는 몫. 방의 beams() 에 넣는다. foot 은 바닥, eye 는 구울 때 눈이 있는 x 다. 틈의 앞뒤 reach 만큼만 세므로 다른 틈의 빛과 섞이지 않는다.
# 막보다 앞에 있는 발판과 포드는 보지 않고 굽는다(behind). 보고 구우면 그 윤곽이 막에 박혀, 걸을 때 옅은 허깨비가 따로 미끄러진다.
# 비스듬한 틈의 막은 비스듬한 벽보다 앞에서 겹친다(order). 막의 한가운데 깊이에 겹치면 벽이 그 깊이를 지나는 데서 빛이 뚝 끊겨 세로줄이 선다.
static func veil(name_: String, a: Vector2, b: Vector2, y: float, foot: float, group: int, fog: float, eye: float, reach: float = 60.0) -> Dictionary:
	var at := Vector3((a.x + b.x) * 0.5, y, (a.y + b.y) * 0.5)
	var half: float = absf(b.x - a.x) * 0.5
	var deep: float = absf(b.y - a.y) * 0.5
	return {"name": name_, "from": at, "to": Vector3(at.x, foot, at.z), "wide": rad_to_deg(atan((half + 60.0) / (foot - y))) / 1.12, "stop": at.z - deep - reach, "near": at.z + deep + reach, "behind": at.z + deep + reach * 0.4, "eye": eye,
		"fog": fog, "fog_lights": group, "order": [[at.z + (deep + reach * 0.4 if deep > 1.0 else 0.0), 1.0]], "soft": [54.0, 60.0, 34.0]}

# 천장에서 벌어지며 내려온 띠쇠 두 쌍에 매단 정비 발판. y 는 밟는 윗면, top 은 천장, spread 는 띠쇠가 천장에서 가운데와 벌어진 길이다.
func sling(x0: float, x1: float, y: float, top: float, spread: float, z0: float = -68.0, z1: float = 6.4) -> void:
	_deck(x0, x1, y, z0, z1, {"solid": true})
	k.solid(Vector3(x0 + 2.0, y + 2.6, z0 + 2.0), Vector3(x1 - 2.0, y + 13.0, z1 - 2.4), Kit.M.PLAIN, {"tint": DEEP * 1.5, "r": 1.6, "takes": false}, {"sides": "lr"})
	var mid: float = (x0 + x1) * 0.5
	for z in [z0 - 3.0, z1 - 7.0]:
		k.card(float(z))
		for s in [-1.0, 1.0]:
			var a := Vector3(mid + spread * float(s), top + SOLE, float(z))
			var b := Vector3(mid + ((x1 - x0) * 0.5 - 9.0) * float(s), y + 8.0, float(z))
			bar(a, b, 2.8, 1.0, DEEP * 1.25, Kit.M.PLAIN, {"takes": false})
			k.block(Vector3(a.x - 11.0, top + SOLE, float(z) - 5.0), Vector3(a.x + 11.0, top + 6.0, float(z) + 3.0), Kit.M.PLAIN, {"tint": DEEP * 1.4, "r": 0.6, "takes": false})
			disc(Vector3(b.x, b.y - 1.0, float(z) + 1.4), 4.6, 1.0, Kit.M.PLAIN, {"tint": DEEP * 1.9, "takes": false})
		k.uncard()
	p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 3.0, 33.0, 52.0, Color(0.028, 0.028, 0.029), 1.2, true)

# 앞을 보는 벽을 덮은 장갑판. rows 는 [윗변, 아랫변, 이음매의 x 들] 이고, 첫 윗변은 천장보다 6 아래로 적는다. 판과 판 사이가 골로 남아 그늘이 진다. 줄마다 이음매를 어긋나게 적는다. 한 장에 굽는다.
func sheath(x0: float, x1: float, z: float, rows: Array, tint: Color = PLATE, out: float = 6.0) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x0, 1.0, z))
	k.card(z + out)
	k.block(Vector3(x0 - 6.0, float(rows[0][0]) - 5.3, z - 24.0), Vector3(x1 + 6.0, float(rows[-1][1]) + 0.7, z), Kit.M.PLAIN, {"tint": HULL * 0.6, "r": 0.0, "takes": false})      # 판 사이의 골로 보이는 뒤판
	for r in rows:
		var cuts: Array = [x0] + (r[2] as Array) + [x1]
		for i in cuts.size() - 1:
			var a := Vector3(float(cuts[i]) + 1.6, float(r[0]) + 1.6, z)
			var b := Vector3(float(cuts[i + 1]) - 1.6, float(r[1]) - 1.6, z + out)
			var t: Color = tint * d.randf_range(0.90, 1.08)
			k.block(a, b, Kit.M.GALV, {"tint": t * 1.7, "r": 1.2, "seed": int(d.randi() & 511), "b": CLEAN, "wear": 0.0, "takes": true})
			for u in [a.x + 13.0, b.x - 13.0]:
				for v in [a.y + 13.0, b.y - 13.0]:
					disc(Vector3(float(u), float(v), z + out + 0.3), 4.2, 0.8, Kit.M.PLAIN, {"tint": t * 1.15, "takes": false})
	k.uncard()

# 비스듬한 벽에 덧댄 장갑판. a 와 b 는 벽의 두 끝(x 와 z)이고, rows 는 [윗변, 아랫변, 이음매의 자리들(0~1)] 이다. 판과 판 사이가 골로 남아 그늘이 진다. 벽째로 한 면에 굽는다.
func clad(a: Vector2, b: Vector2, y0: float, y1: float, rows: Array, tint: Color = PLATE) -> void:
	var w: Array = _way(a, b)
	var n: Vector2 = w[1]
	var d: RandomNumberGenerator = dice(Vector3(a.x, y0, a.y))
	k.fold(a, b, y0, y1)
	var mid: Vector2 = (a + b) * 0.5 - n * 20.0
	k.put(Kit.S.BOX, Vector3(mid.x, (y0 + y1) * 0.5, mid.y), Vector3(float(w[0]) * 0.5 + 6.0, (y1 - y0) * 0.5, 15.0), Kit.M.PLAIN, {"rot": w[2], "tint": HULL * 0.6, "r": 0.4, "takes": false})
	for r in rows:
		var cuts: Array = [0.0] + (r[2] as Array) + [1.0]
		for i in cuts.size() - 1:
			var s0: float = float(cuts[i]) * float(w[0]) + 1.6
			var s1: float = float(cuts[i + 1]) * float(w[0]) - 1.6
			var q: Vector2 = a.lerp(b, (s0 + s1) * 0.5 / float(w[0])) - n * 3.0
			var t: Color = tint * d.randf_range(0.90, 1.08)
			k.put(Kit.S.BOX, Vector3(q.x, (float(r[0]) + float(r[1])) * 0.5, q.y), Vector3((s1 - s0) * 0.5, (float(r[1]) - float(r[0])) * 0.5 - 1.6, 3.0), Kit.M.GALV, {"rot": w[2], "tint": t * 1.7, "r": 1.2, "seed": int(d.randi() & 511), "b": CLEAN, "wear": 0.0, "takes": true})
			for u in [s0 + 14.0, s1 - 14.0]:
				for v in [float(r[0]) + 14.0, float(r[1]) - 14.0]:
					var at: Vector2 = a.lerp(b, float(u) / float(w[0])) + n * 0.5
					k.put(Kit.S.CYL, Vector3(at.x, float(v), at.y), Vector3(4.2, 0.8, 4.2), Kit.M.PLAIN, {"rot": Vector3(90.0, (w[2] as Vector3).y, 0.0), "tint": t * 1.15, "takes": false})
	k.unfold()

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
		k.put(Kit.S.CONE, Vector3(x, y1 - tall * 0.85, z), Vector3(r * 0.76, tall * 0.15, r * 0.76), Kit.M.PLAIN, {"tint": Color(0.028, 0.030, 0.030), "takes": false, "a": Vector4(r * 0.16, r * 0.76, 0.0, 0.0)})
		for q in [0.16, 0.50]:      # 탄과 탄을 잇는 고리
			k.block(Vector3(x - step * 0.5, y1 - tall * float(q) - 1.6, z + r * 0.2), Vector3(x + step * 0.5, y1 - tall * float(q) + 1.6, z + r + 0.5), Kit.M.PLAIN, {"tint": Color(0.034, 0.038, 0.036), "r": 0.6, "takes": false})
		x += step
	k.uncard()

# ── 시험 사로 ─────────────────────────────────────────────

# 벽에 그은 눈금. 세로줄의 간격이 step.x 에서 step.y 까지 오른쪽으로 갈수록 벌어지고, 다섯째 줄마다 굵다. 굵은 줄의 x 들을 돌려준다.
# of 는 벽의 덩어리 번호, z 는 벽의 앞면, rows 는 가로줄의 높이들, bold 는 굵은 줄의 색, thin 은 가는 줄의 색이다. 벽의 앞면에 함께 담긴다.
# 가는 줄까지 진하면 화면이 모눈종이처럼 어지럽다. 벽의 칠보다 조금만 어둡게 준다.
func chart(of: int, x0: float, x1: float, y0: float, y1: float, z: float, step: Vector2, rows: Array, bold: Color, thin: Color) -> Array[float]:
	var out: Array[float] = []
	k.reopen(of)
	var x: float = x0
	var i: int = 0
	while x < x1 - 24.0:
		var fifth: bool = i % 5 == 0
		var w: float = 1.7 if fifth else 0.9
		k.block(Vector3(x - w, y0, z - 1.0), Vector3(x + w, y1, z + 0.25), Kit.M.PLAIN, {"tint": bold if fifth else thin, "r": 0.0, "takes": false})
		if fifth:
			out.append(x)
		x += lerpf(step.x, step.y, (x - x0) / (x1 - x0))
		i += 1
	for y in rows:
		k.block(Vector3(x0, float(y) - 0.9, z - 1.0), Vector3(x1, float(y) + 0.9, z + 0.22), Kit.M.PLAIN, {"tint": thin, "r": 0.0, "takes": false})
	k.close()
	return out

# 천장에서 내려온 방탄판. 사로를 가로질러 앞뒤로 걸려 있어 위로 튄 탄을 막는다. 두꺼운 강판이고 아래 끝에 굵은 테를 둘렀다. back 과 front 는 앞뒤 끝의 z 다.
func baffle(x: float, top: float, low: float, back: float, front: float, tint: Color = PLATE * 0.8) -> void:
	k.solid(Vector3(x - 8.0, top + SOLE, back), Vector3(x + 8.0, low - 13.0, front), Kit.M.PLAIN, {"tint": tint, "r": 1.0, "seed": int(x) & 511, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true}, {"sides": "lr"})
	k.solid(Vector3(x - 11.0, low - 14.0, back), Vector3(x + 11.0, low, front + 3.0), Kit.M.PLAIN, {"tint": tint * 1.25, "r": 1.2, "takes": false}, {"sides": "lrbt"})      # 테가 판보다 나온 턱은 높이 뛰면 내려다보인다
	for z in [front - 16.0, lerpf(front, back, 0.52)]:      # 탄에 밀리지 않게 뒤를 받친 버팀대
		k.card(float(z))
		bar(Vector3(x - 78.0, top + SOLE, float(z)), Vector3(x - 8.0, low - 30.0, float(z)), 3.0, 3.0, tint * 0.6, Kit.M.PLAIN, {"takes": false})
		k.block(Vector3(x - 92.0, top + SOLE, float(z) - 7.0), Vector3(x - 66.0, top + 5.0, float(z) + 5.0), Kit.M.PLAIN, {"tint": tint * 0.7, "r": 0.6, "takes": false})
		k.uncard()

# 표적을 나르는 가는 레일. y 는 레일의 아랫면이다.
func wire(x0: float, x1: float, y: float, z: float, top: float, hangs: Array, tint: Color = DEEP * 1.5) -> void:
	k.card(z)
	k.block(Vector3(x0, y - 7.0, z - 2.4), Vector3(x1, y, z + 2.4), Kit.M.PLAIN, {"tint": tint, "r": 0.8, "takes": false})
	for x in hangs:
		k.block(Vector3(float(x) - 2.2, top + SOLE, z - 1.6), Vector3(float(x) + 2.2, y - 6.0, z + 1.6), Kit.M.PLAIN, {"tint": tint, "r": 0.3, "takes": false})
	k.uncard()

# 사람 꼴 표적판. 레일의 수레에 막대 둘로 매달려 있다. 쏘는 쪽에서 옆으로 돌려 두어서 이쪽에서는 앞면이 보인다. at 은 가슴에 그린 고리의 가운데, s 는 크기(1 이면 높이 156)다.
# 등이 판의 앞쪽 옆에 있으면 뒤의 벽에 같은 꼴의 그림자가 커다랗게 진다. 판과 벽이 나란하면 그림자가 일그러지지 않는다.
# o: rail(레일의 아랫면 150), turn(판을 돌린 각도), holes(탄 자국의 수 8), paper(자국에 덧붙인 종이의 수 3), tint
func dummy(at: Vector3, s: float, o: Dictionary = {}) -> void:
	var turn: float = float(o.get("turn", 0.0))
	var q: float = deg_to_rad(turn)
	var e := Vector3(cos(q), 0.0, -sin(q))      # 판의 가로 방향
	var n := Vector3(sin(q), 0.0, cos(q))       # 판이 보는 쪽
	var rail: float = float(o.get("rail", 150.0))
	var d: RandomNumberGenerator = dice(at)
	var tint: Color = o.get("tint", Color(0.205, 0.216, 0.203))
	var skin_: Dictionary = {"tint": tint, "r": 0.3, "takes": false, "rot": Vector3(0.0, turn, 0.0)}
	var flat: Dictionary = {"tint": tint, "takes": false, "rot": Vector3(90.0, turn, 0.0)}
	var on: Callable = func(u: float, v: float, w: float) -> Vector3: return at + e * u * s + Vector3(0.0, v * s, 0.0) + n * w
	if absf(turn) < 3.0:
		k.card(at.z + 1.6)
	else:
		var a: Vector3 = on.call(-54.0, 0.0, 1.0)
		var b: Vector3 = on.call(54.0, 0.0, 1.0)
		k.fold(Vector2(a.x, a.z), Vector2(b.x, b.z), rail + 26.0, at.y + 62.0 * s)
	for r in [[0.0, 17.0, 52.0, 43.0], [0.0, -36.0, 29.0, 15.0], [0.0, -53.0, 10.0, 9.0]]:      # 몸통, 어깨 사이, 목
		k.put(Kit.S.BOX, on.call(float(r[0]), float(r[1]), 0.0), Vector3(float(r[2]) * s, float(r[3]) * s, 1.6), Kit.M.PLAIN, skin_)
	for r in [[-28.0, -26.0, 24.0], [28.0, -26.0, 24.0], [0.0, -76.0, 20.0]]:      # 두 어깨와 머리
		k.put(Kit.S.CYL, on.call(float(r[0]), float(r[1]), 0.0), Vector3(float(r[2]) * s, 1.6, float(r[2]) * s), Kit.M.PLAIN, flat)
	for r in [13.0, 25.0, 37.0]:
		k.put(Kit.S.TUBE, on.call(0.0, 0.0, 1.6), Vector3(float(r) * s, 0.5, float(r) * s), Kit.M.PLAIN, flat.merged({"tint": Color(0.055, 0.058, 0.054), "a": Vector4(1.7, 0.0, 0.0, 0.0)}, true))
	for i in int(o.get("paper", 3)):      # 자국에 덧붙인 네모난 종이
		k.put(Kit.S.BOX, on.call(d.randf_range(-30.0, 30.0), d.randf_range(-24.0, 38.0), 1.9), Vector3(4.6, 4.6, 0.5), Kit.M.PLAIN, skin_.merged({"tint": tint * d.randf_range(1.12, 1.3)}, true))
	for i in int(o.get("holes", 8)):
		var r: float = 34.0 * d.randf() * d.randf()
		var a: float = d.randf_range(0.0, TAU)
		k.put(Kit.S.CYL, on.call(cos(a) * r, sin(a) * r + 3.0, 1.9), Vector3(2.1, 0.7, 2.1), Kit.M.PLAIN, flat.merged({"tint": Color(0.012, 0.012, 0.012)}, true))
	var hook: float = rail + 12.0 if absf(turn) < 3.0 else rail + 32.0
	for u in [-34.0, 34.0]:      # 어깨를 문 집게와 매단 막대
		var foot: Vector3 = on.call(float(u), -46.0, 0.0)
		rod(Vector3(foot.x, hook, foot.z), foot, 1.5, DEEP * 1.6, Kit.M.PLAIN, {"takes": false})
		k.put(Kit.S.BOX, foot + Vector3(0.0, 2.0, 0.0) + n * 0.2, Vector3(4.0, 6.0, 3.6), Kit.M.PLAIN, {"rot": Vector3(0.0, turn, 0.0), "tint": DEEP * 1.8, "r": 0.6, "takes": false})
	if absf(turn) >= 3.0:      # 돌아간 판은 두 막대를 묶은 가로대째로 축 하나에 매달려 돈다
		k.put(Kit.S.BOX, Vector3(at.x, hook, at.z), Vector3(38.0 * s, 2.4, 2.4), Kit.M.PLAIN, {"rot": Vector3(0.0, turn, 0.0), "tint": DEEP * 1.8, "r": 0.6, "takes": false})
		k.unfold()
		k.card(at.z + 1.6)
		rod(Vector3(at.x, rail + 12.0, at.z), Vector3(at.x, hook, at.z), 2.2, DEEP * 1.7, Kit.M.PLAIN, {"takes": false})
	carriage(at.x, rail, at.z, 40.0 * s)
	k.uncard()

# 표적을 매다는 작은 수레. half 는 반 너비다. 표적을 뗀 수레에는 집게 둘만 늘어져 있다.
func carriage(x: float, rail: float, z: float, half: float, bare: float = 0.0) -> void:
	k.card(z + 1.6)
	k.block(Vector3(x - half, rail + 5.0, z - 5.0), Vector3(x + half, rail + 14.0, z + 5.0), Kit.M.PLAIN, {"tint": MACHINE * 0.8, "r": 1.4, "takes": false})
	for u in [-0.6, 0.6]:
		disc(Vector3(x + half * float(u), rail + 1.0, z + 4.0), 6.4, 1.4, Kit.M.PLAIN, {"tint": MACHINE * 1.3, "takes": false})
	if bare > 0.0:
		for u in [-0.85, 0.85]:
			rod(Vector3(x + half * float(u), rail + 12.0, z), Vector3(x + half * float(u) + 3.0, rail + bare, z), 1.5, DEEP * 1.6, Kit.M.PLAIN, {"takes": false})
			k.block(Vector3(x + half * float(u) - 1.0, rail + bare - 3.0, z - 3.0), Vector3(x + half * float(u) + 7.0, rail + bare + 9.0, z + 3.6), Kit.M.PLAIN, {"tint": DEEP * 1.8, "r": 0.6, "takes": false})
	k.uncard()

# 격자 틀에 얹은 발판. 두 기둥 사이를 엇갈린 대각선 살이 채우고, 발판은 그 틀의 윗가로대다. cell 은 살 사이의 간격이라 방의 눈금과 함께 커진다.
# 살이 모두 비스듬해서 밟을 수 있는 단으로 읽히지 않는다. foot 은 기둥이 닿는 바닥이다.
func trellis(x0: float, x1: float, y: float, foot: float, cell: float, thick: float = 1.7) -> void:
	const Z: float = -38.0
	const BACK: float = -66.0
	_deck(x0, x1, y, -72.0, 6.4, {"solid": true})
	k.solid(Vector3(x0 + 2.0, y + 2.6, -70.0), Vector3(x1 - 2.0, y + 14.0, 4.0), Kit.M.PLAIN, {"tint": DEEP * 1.5, "r": 1.6, "takes": false}, {"sides": "lr"})
	var a: float = x0 + 12.0
	var w: float = x1 - x0 - 24.0
	var top: float = y + 13.0
	var h: float = foot - 6.0 - top
	var post_: Dictionary = {"tint": DEEP * 1.7, "r": 1.0, "takes": false}
	k.card(BACK)
	for x in [a + 1.0, a + w - 1.0]:
		k.block(Vector3(float(x) - 3.6, top - 2.0, BACK - 3.6), Vector3(float(x) + 3.6, foot, BACK + 3.6), Kit.M.PLAIN, post_.merged({"tint": DEEP * 1.1}, true))
	k.uncard()
	k.card(Z)
	for x in [a, a + w]:
		k.block(Vector3(float(x) - 4.6, top - 2.0, Z - 4.6), Vector3(float(x) + 4.6, foot, Z + 4.6), Kit.M.PLAIN, post_)
		k.block(Vector3(float(x) - 13.0, foot - 4.0, Z - 11.0), Vector3(float(x) + 13.0, foot, Z + 11.0), Kit.M.PLAIN, post_)
	var gap: float = cell * sqrt(2.0)
	var many: int = int(ceilf((w + h) / gap))
	for i in many:
		var c: float = (float(i) + 0.5) * gap - 0.5 * (float(many) * gap - w - h)
		var u0: float = maxf(0.0, w - c)      # 오른쪽으로 내려가는 살
		var u1: float = minf(w, w - c + h)
		if u1 - u0 > 5.0:
			bar(Vector3(a + u0, top + u0 - w + c, Z - 1.4), Vector3(a + u1, top + u1 - w + c, Z - 1.4), thick, 1.2, DEEP * 1.4, Kit.M.PLAIN, {"takes": false})
		u0 = maxf(0.0, c - h)                 # 왼쪽으로 내려가는 살
		u1 = minf(w, c)
		if u1 - u0 > 5.0:
			bar(Vector3(a + u0, top + c - u0, Z + 1.4), Vector3(a + u1, top + c - u1, Z + 1.4), thick, 1.2, DEEP * 1.4, Kit.M.PLAIN, {"takes": false})
	k.uncard()
	p.railing(x0 + 1.0, x1 - 1.0, y, -69.0, 33.0, 52.0, Color(0.028, 0.028, 0.029), 1.2, true)

# 탄을 받는 고무 벽돌 벽. 오른쪽을 보는 벽(x)에 어긋나게 쌓았고, 맞은 데는 벽돌이 패었다. hit 은 패인 자리들 [y, z, 반지름] 이다.
func rubber(x: float, y0: float, y1: float, z0: float, z1: float, hit: Array) -> void:
	const TALL: float = 41.0
	const LONG: float = 66.0
	var d: RandomNumberGenerator = dice(Vector3(x, y0, z0))
	var laid: Array = []      # 벽돌마다의 [y0, y1, z0, z1, 겉의 x]
	k.mass(Vector3(x, y0, z0), Vector3(x + 18.0, y1, z1), {"sides": "r", "tol": 10})
	k.block(Vector3(x, y0, z0), Vector3(x + 2.0, y1, z1), Kit.M.PLAIN, {"tint": HULL * 0.4, "takes": false})
	var row: int = 0
	var y: float = y1
	while y > y0 + 8.0:
		var z: float = z0 - (LONG * 0.5 if row % 2 == 1 else 0.0)
		while z < z1 - 3.0:
			var out: float = d.randf_range(15.4, 18.6)
			var worn: float = 1.0
			var at := Vector2(y - TALL * 0.5, z + LONG * 0.5)
			for e in hit:
				var far: float = at.distance_to(Vector2(float(e[0]), float(e[1]))) / float(e[2])
				if far < 1.0:
					out = minf(out, lerpf(10.0, 15.0, far))
					worn = minf(worn, lerpf(0.42, 0.95, far))      # 패인 데는 납가루가 묻어 검다
			k.block(Vector3(x, maxf(y - TALL + 1.0, y0), maxf(z + 1.0, z0)), Vector3(x + out, y - 1.0, minf(z + LONG - 1.0, z1)), Kit.M.PLAIN, {"tint": HULL * d.randf_range(1.55, 2.0) * worn, "r": 2.4, "seed": int(d.randi() & 511), "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": false})
			laid.append([y - TALL, y, z, z + LONG, x + out])
			z += LONG
		y -= TALL
		row += 1
	for e in hit:      # 고무에 박힌 탄 자국. 가운데에 몰리고 밖으로 갈수록 드물다
		for i in int(float(e[2]) * 0.60):
			var a: float = d.randf_range(0.0, TAU)
			var r: float = float(e[2]) * 1.35 * d.randf() * d.randf_range(0.4, 1.0)
			var h := Vector2(float(e[0]) + sin(a) * r, float(e[1]) + cos(a) * r)
			var q: float = d.randf_range(1.3, 2.9)
			for b in laid:
				if h.x - q > float(b[0]) + 2.0 and h.x + q < float(b[1]) - 2.0 and h.y - q > float(b[2]) + 2.0 and h.y + q < float(b[3]) - 2.0:
					k.put(Kit.S.CYL, Vector3(float(b[4]), h.x, h.y), Vector3(q, 0.35, q), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.010, 0.011, 0.011), "takes": false})
					break
	k.close()

# ── 탄피 ──────────────────────────────────────────────────

# 탄피 하나. at 은 가운데, yaw 는 위에서 본 방향, dip 은 기운 각도(도)다. 뒤쪽에 테가 있고 입이 뚫려 있다.
func shell(at: Vector3, yaw: float, dip: float, r: float = 5.0, half: float = 11.0, tint: Color = BRASS) -> void:
	var q: Quaternion = Quaternion(Vector3.UP, deg_to_rad(yaw)) * Quaternion(Vector3.BACK, deg_to_rad(90.0 + dip))
	k.put(Kit.S.TUBE, at, Vector3(r, half, r), Kit.M.GALV, {"quat": q, "tint": tint * 1.3, "b": CLEAN, "wear": 0.1, "a": Vector4(1.3, 0.0, 0.0, 0.0), "takes": false})
	k.put(Kit.S.CYL, at + q * Vector3(0.0, half - 1.2, 0.0), Vector3(r + 0.7, 1.2, r + 0.7), Kit.M.GALV, {"quat": q, "tint": tint * 1.1, "b": CLEAN, "wear": 0.1, "takes": false})

# 탄피 더미. at 은 더미 밑의 가운데, half 는 반 너비와 반 깊이, high 는 높이, many 는 겉에 드러난 탄피의 수다. 속은 뭉친 덩어리 하나로 채운다.
func brass(at: Vector3, half: Vector2, high: float, many: int, tint: Color = BRASS) -> void:
	var d: RandomNumberGenerator = dice(at)
	k.card(at.z + half.y * 0.72)
	k.put(Kit.S.HEAP, Vector3(at.x, at.y - high * 0.5 + 1.0, at.z), Vector3(half.x, high * 0.5 + 1.0, half.y), Kit.M.PLAIN, {"tint": tint * 0.30, "a": Vector4(0.12, 0.2, 4.0, 9.0), "r": 0.6, "takes": false})
	for i in many:
		var u: float = d.randf_range(-0.94, 0.94)
		var w: float = d.randf_range(-0.10, 0.86)
		var t: float = clampf(minf((1.0 - absf(u)) / 0.88, (1.0 - absf(w)) / 0.8), 0.0, 1.0)
		t = lerpf(t, smoothstep(0.0, 1.0, t), 0.55)
		shell(Vector3(at.x + u * half.x, at.y - maxf(high * t - 1.0, 6.0), at.z + w * half.y), d.randf_range(0.0, 360.0), d.randf_range(-26.0, 26.0), 6.4, 14.5, tint * d.randf_range(0.75, 1.15))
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

# 바닥 아래의 탄약고. 탄띠를 감은 둥근 통이 비스듬한 선반을 굴러 내려와 승강기 앞에 모인다. 통이 쓰이는 만큼 선반의 위쪽 끝부터 비므로 줄마다 남은 수가 다르다.
# lamp 는 등의 빛 묶음, fill_ 은 고인 빛의 묶음이다. o: lanes([낮은 끝의 x, 높은 끝의 x, 통의 수, 앞면의 z]들. 낮은 끝에 승강기가 선다), lamps([x, 세기, z]들), thick(66), dim
func magazine(map: Dictionary, lamp: int, fill_: int, o: Dictionary = {}) -> void:
	const WALL: float = -300.0
	const R: float = 27.0
	const DEEP_: float = 46.0        # 통의 길이
	const FALL: float = 0.052        # 선반의 기울기
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 66.0))
	var bed: float = foot + 136.0
	var was: String = k.zone
	k.zone = "low"
	k.solid(Vector3(-400.0, foot - 6.0, WALL - 40.0), Vector3(wide + 200.0, bed + 40.0, WALL), Kit.M.PLAIN, {"tint": HULL * 1.1, "b": Vector4(0.4, 0.0, 0.0, 0.0), "r": 1.0, "seed": 45, "takes": true})
	k.solid(Vector3(-400.0, bed, WALL), Vector3(wide + 200.0, bed + 240.0, 4.0), Kit.M.PLAIN, {"tint": HULL * 1.0, "b": Vector4(0.4, 0.0, 0.0, 0.0), "r": 1.0, "seed": 46, "takes": true}, {"sides": "t"})
	var frame: Dictionary = {"tint": HULL * 1.7, "r": 0.8, "takes": false}
	for e in o.get("lanes", []):
		var low: float = float(e[0])
		var high: float = float(e[1])
		var way: float = signf(high - low)
		var z: float = float(e[3])
		var y0: float = bed - 26.0      # 낮은 끝의 선반
		var line: Callable = func(x: float) -> float: return y0 - absf(x - low) * FALL
		for q in [[z - 6.0, 1.0], [z - DEEP_ + 4.0, 0.7]]:      # 앞뒤의 두 선반 줄과 다리
			k.card(float(q[0]))
			k.bar(Kit.S.BOX, Vector3(low, line.call(low) + 5.0, float(q[0])), Vector3(high, line.call(high) + 5.0, float(q[0])), 4.4, 3.0, Kit.M.PLAIN, frame.merged({"tint": HULL * 1.9 * float(q[1])}, true))
			var x: float = low + 46.0 * way
			while (high - x) * way > 0.0:
				k.block(Vector3(x - 3.4, line.call(x) + 8.0, float(q[0]) - 3.0), Vector3(x + 3.4, bed + 1.0, float(q[0]) + 3.0), Kit.M.PLAIN, frame)
				x += (168.0 + fposmod(x * 0.37, 61.0)) * way
			k.uncard()
		for i in int(e[2]):      # 통. 굴러 내려온 것이라 저마다 다르게 돌아가 있다
			var x: float = low + (R + 5.0 + float(i) * (R * 2.0 + 1.4)) * way
			drum(Vector3(x, line.call(x) - R + 0.6, z), R, DEEP_, float(i) * 71.0 + low)
		# 승강기. 바닥까지 선 두 기둥 사이로 통을 하나씩 올린다
		var cage: float = low - (R + 9.0) * way
		for s in [-1.0, 1.0]:
			k.solid(Vector3(cage + (R + 5.0) * float(s) - 4.0, foot, z - DEEP_), Vector3(cage + (R + 5.0) * float(s) + 4.0, bed + 1.0, z), Kit.M.PLAIN, frame.merged({"tint": HULL * 2.1}, true), {"sides": "lr"})
		k.card(z - 4.0)
		k.block(Vector3(cage - R - 4.0, bed - 22.0, z - DEEP_), Vector3(cage + R + 4.0, bed - 12.0, z - 3.0), Kit.M.PLAIN, frame)
		k.uncard()
		drum(Vector3(cage, foot + 38.0, z - 6.0), R - 2.0, DEEP_ - 10.0, low * 1.7)
	for e in o.get("lamps", []):
		p.tube(Vector3(float(e[0]), foot + 5.0, float(e[2]) if (e as Array).size() > 2 else -150.0), 19.0, float(e[1]), lamp, WHITE)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * (float(i) + 0.5), foot + 24.0, 170.0), Vector3(146.0, 0.0, 0.0), Vector3(0.0, 20.0, 14.0), Vector3(0.0, 0.26, -0.96), WHITE, float(o.get("dim", 0.42)), 60.0, 86.0, fill_)
	k.zone = was

# 탄띠를 감아 넣은 둥근 통. 앞을 보는 마구리에 테와 손잡이와 탄띠가 나오는 입이 있다. at 은 앞 마구리의 가운데, turn 은 굴러서 돌아간 각도다.
func drum(at: Vector3, r: float, deep: float, turn: float) -> void:
	var d: RandomNumberGenerator = dice(at)
	var tint: Color = MACHINE * d.randf_range(0.75, 1.05)
	k.card(at.z)
	disc(at - Vector3(0.0, 0.0, deep * 0.5 + 1.0), r - 1.0, deep * 0.5, Kit.M.PLAIN, {"tint": tint * 0.8, "takes": false})
	k.put(Kit.S.TUBE, at - Vector3(0.0, 0.0, 3.0), Vector3(r, 4.0, r), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint * 1.6, "a": Vector4(3.4, 0.0, 0.0, 0.0), "takes": false})
	disc(at - Vector3(0.0, 0.0, 1.0), r * 0.30, 1.6, Kit.M.PLAIN, {"tint": tint * 1.5, "takes": false, "r": 0.6})
	var a: float = deg_to_rad(turn)
	var out := Vector3(cos(a), sin(a), 0.0)
	k.put(Kit.S.BOX, at + out * r * 0.64 - Vector3(0.0, 0.0, 1.4), Vector3(r * 0.20, r * 0.30, 1.6), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, -turn), "tint": Color(0.010, 0.011, 0.011), "takes": false})      # 탄띠가 나오는 입
	for q in [2.2, 4.1]:
		var b := Vector3(cos(a + float(q)), sin(a + float(q)), 0.0)
		bar(at + b * r * 0.34, at + b * r * 0.84, 1.6, 1.0, tint * 1.5, Kit.M.PLAIN, {"takes": false})
	k.uncard()

# 바닥 아래의 탄피 길. 사로의 바닥에 난 구멍으로 떨어진 탄피가 깔때기를 지나 느린 벨트에 쌓인다. 오른쪽(쏘는 쪽)일수록 더미가 높다.
# lamp 는 등의 빛 묶음, fill_ 은 고인 빛의 묶음이다. o: chutes([x, 더미의 반 너비, 높이, 탄피의 수]들), legs(받침의 x 들), lamps([x, 세기, z]들), thick(66), dim
func collector(map: Dictionary, lamp: int, fill_: int, o: Dictionary = {}) -> void:
	const WALL: float = -290.0
	const NEAR: float = -46.0        # 벨트의 앞 끝
	const FAR_: float = -138.0       # 벨트의 뒤 끝
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 66.0))
	var bed: float = foot + 138.0
	var belt: float = foot + 92.0
	var was: String = k.zone
	k.zone = "low"
	var hull: Dictionary = {"tint": HULL * 1.1, "b": Vector4(0.4, 0.0, 0.0, 0.0), "r": 1.0, "seed": 47, "takes": true}
	k.solid(Vector3(-400.0, foot - 6.0, WALL - 40.0), Vector3(wide + 200.0, bed + 40.0, WALL), Kit.M.PLAIN, hull)
	k.solid(Vector3(-400.0, bed, WALL), Vector3(wide + 200.0, bed + 240.0, 4.0), Kit.M.PLAIN, hull.merged({"tint": HULL * 1.0}, true), {"sides": "t"})
	k.solid(Vector3(-400.0, belt, FAR_), Vector3(wide + 200.0, belt + 7.0, NEAR), Kit.M.PLAIN, {"tint": HULL * 0.75, "r": 2.0, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true, "seed": 48}, {"sides": "t"})
	k.card(NEAR - 2.0)      # 벨트를 받친 굴림대와 그 밑의 옆틀
	k.block(Vector3(-400.0, belt + 25.0, NEAR - 8.0), Vector3(wide + 200.0, belt + 34.0, NEAR), Kit.M.PLAIN, {"tint": HULL * 1.9, "r": 1.0, "takes": false})
	var rx: float = -360.0
	var ri: int = 0
	while rx < wide + 160.0:
		disc(Vector3(rx, belt + 15.6, NEAR - 6.0), 9.0, 4.0, Kit.M.PLAIN, {"tint": HULL * 1.7, "takes": false})
		disc(Vector3(rx, belt + 15.6, NEAR - 2.0), 3.2, 1.6, Kit.M.PLAIN, {"tint": HULL * 0.5, "takes": false})
		rx += float([68.0, 92.0, 76.0, 104.0, 84.0][ri % 5])
		ri += 1
	k.uncard()
	for x in o.get("legs", []):
		k.card(NEAR)
		k.block(Vector3(float(x) - 4.0, belt + 33.0, NEAR - 8.0), Vector3(float(x) + 4.0, bed + 1.0, NEAR), Kit.M.PLAIN, {"tint": HULL * 1.8, "r": 0.8, "takes": false})
		k.uncard()
	for e in o.get("chutes", []):
		var x: float = float(e[0])
		var half: float = float(e[1])
		brass(Vector3(x, belt + 1.0, (NEAR + FAR_) * 0.5), Vector2(half, 40.0), float(e[2]), int(e[3]))
		k.card(-66.0)      # 깔때기. 바닥의 구멍 밑에 매달려 있다
		k.put(Kit.S.TAPER, Vector3(x, foot + 17.0, -92.0), Vector3(half * 0.62 + 16.0, 17.0, 30.0), Kit.M.PLAIN, {"tint": HULL * 1.7, "r": 0.6, "a": Vector4(1.0, 0.52, 0.0, 1.0), "takes": false})
		k.block(Vector3(x - half * 0.62 - 20.0, foot, -124.0), Vector3(x + half * 0.62 + 20.0, foot + 6.0, -60.0), Kit.M.PLAIN, {"tint": HULL * 2.0, "r": 0.8, "takes": false})
		k.uncard()
	for e in o.get("lamps", []):
		p.tube(Vector3(float(e[0]), foot + 5.0, float(e[2]) if (e as Array).size() > 2 else -150.0), 19.0, float(e[1]), lamp, WHITE)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * (float(i) + 0.5), foot + 24.0, 170.0), Vector3(146.0, 0.0, 0.0), Vector3(0.0, 20.0, 14.0), Vector3(0.0, 0.26, -0.96), WHITE, float(o.get("dim", 0.42)), 60.0, 86.0, fill_)
	k.zone = was
