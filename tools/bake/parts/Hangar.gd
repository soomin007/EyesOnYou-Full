extends "res://tools/bake/parts/Armor.gd"

# 막 3(격납고와 숨은 방)의 부품. 병기를 물고 있던 요람, 그 둘레의 정비탑, 옆으로 밀려난 덧문, 바닥의 해치, 장갑 조각을 걸어 둔 걸이다.
#     var h: RefCounted = Hangar.new(kit)
#     h.yoke(Vector3(1100.0, 478.0, -190.0), 128.0, Vector2(905.0, 1295.0), -30.0)
#     h.frost()                      # 방을 다 지은 뒤에 한 번
#
# 막 3 의 빛은 천장의 광창에서 내려오는 얼음빛이다. 앞 막에서 빌려 온 부품은 녹색이 도는 회색이라서 frost() 가 남색이 도는 회색으로 옮긴다.
# 치수의 근거: 지하에 세워 둔 미사일은 둘레에 작업 발판을 여러 층 두르고, 이어 둔 선과 관을 모두 뽑은 뒤에야 움직인다. 큰 진공 시험실의 둥근 문은 두꺼운 테에 걸쇠를 둘러 문다.

const ICE: Color = Color(0.90, 1.0, 1.31)             # 비추는 빛(#cfd9f5)
const LIT: Color = Color(0.92, 1.0, 1.20)             # 켜진 등의 유리
const SLATE: Color = Color(0.112, 0.122, 0.148)       # 벽을 덮은 강판
const NAVY: Color = Color(0.050, 0.055, 0.069)        # 기계와 철골
const DUSK: Color = Color(0.030, 0.033, 0.041)        # 물러나야 하는 것
const RAIL: Color = Color(0.028, 0.029, 0.033)        # 난간

# ── 빛깔 ──────────────────────────────────────────────────

# 지금까지 지은 것의 빛깔을 이 막으로 옮긴다. 물기 없는 회색만 옮기고, 빨강과 노랑처럼 제 빛깔이 뚜렷한 것과 바랜 흰 칠은 그대로 둔다. from 과 lamps 는 그보다 먼저 지은 것을 빼고 싶을 때 적는다.
func frost(from: int = 0, lamps: int = 0) -> void:
	for i in range(from, k._p.size()):
		var e: Dictionary = k._p[i]
		e["tint"] = cold(e["tint"])
	for i in range(lamps, k._l.size()):
		var l: Array = k._l[i]
		l[8] = cold(l[8])

static func cold(t: Color) -> Color:
	var hi: float = maxf(t.r, maxf(t.g, t.b))
	var lo: float = minf(t.r, minf(t.g, t.b))
	if hi < 0.0001 or (hi - lo) / hi > 0.42 or t.r > t.b * 1.06:
		return t
	var v: float = t.r * 0.25 + t.g * 0.60 + t.b * 0.15
	return Color(v * 0.92, v, v * 1.24)

# 이 시설은 끝까지 관리되던 곳이다. 빌려 온 철골에 앉은 녹을 한꺼번에 누른다. 살마다 흰 점과 주황 점이 박히면 발판보다 먼저 눈에 띄고 그림도 커진다.
func keep_clean() -> void:
	for q in k._p:
		var e: Dictionary = q
		if int(e["m"]) == Kit.M.PAINT and float(e["wear"]) > 0.1:
			e["wear"] = 0.1 + (float(e["wear"]) - 0.1) * 0.2

# ── 벽 ────────────────────────────────────────────────────

# 강판을 덧댄 벽. 구멍이 난 자리의 판은 비운다. rows 는 [윗변, 아랫변, 이음매의 x 들] 이고 줄마다 이음매를 어긋나게 적는다. gaps 는 구멍의 네모들이다.
# 볼트는 판의 위쪽 두 귀에만 박는다. 네 귀에 다 박으면 넓은 벽에 점이 줄지어 선다.
func plating(x0: float, x1: float, z: float, rows: Array, tint: Color = SLATE, gaps: Array = [], out: float = 5.0) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x0, 3.0, z))
	wall_with(x0, x1, float(rows[0][0]) - 5.3, float(rows[-1][1]) + 0.7, z, Kit.M.PLAIN, {"tint": DUSK * 0.6, "r": 0.0, "takes": false}, gaps, 26.0)
	k.card(z + out)
	for r in rows:
		var cuts: Array = [x0] + (r[2] as Array) + [x1]
		for i in cuts.size() - 1:
			var a := Vector3(float(cuts[i]) + 1.5, float(r[0]) + 1.5, z)
			var b := Vector3(float(cuts[i + 1]) - 1.5, float(r[1]) - 1.5, z + out)
			var cell := Rect2(a.x, a.y, b.x - a.x, b.y - a.y)
			var open: bool = false
			for g in gaps:
				open = open or (g as Rect2).intersection(cell).get_area() > cell.get_area() * 0.3
			if open:
				continue
			var t: Color = tint * d.randf_range(0.90, 1.08)
			k.block(a, b, Kit.M.GALV, {"tint": t * 1.7, "r": 1.2, "seed": int(d.randi() & 511), "b": CLEAN, "wear": 0.0, "takes": true})
			for u in [a.x + 12.0, b.x - 12.0]:
				disc(Vector3(float(u), a.y + 12.0, z + out + 0.3), 3.6, 0.8, Kit.M.PLAIN, {"tint": t * 1.15, "takes": false})
	k.uncard()

# 높은 문의 옆 기둥. 벽에서 나온 두꺼운 강철이 바닥에서 천장까지 서고, 앞판은 길이가 다른 판 여러 장으로 나뉜다. cuts 는 앞판이 나뉘는 높이들이다.
func jamb(x0: float, x1: float, wall: float, front: float, top: float, foot: float, cuts: Array, tint: Color = SLATE * 0.86) -> void:
	k.solid(Vector3(x0 + 9.0, top + SOLE, wall - 30.0), Vector3(x1 - 9.0, foot - SOLE, front - 20.0), Kit.M.PLAIN, {"tint": tint * 0.62, "r": 0.8, "takes": false}, {"sides": "lr"})
	var ys: Array = [top + SOLE] + cuts + [foot - SOLE]
	var was: int = k._p.size()
	for i in ys.size() - 1:
		var a: float = float(ys[i]) + (2.0 if i > 0 else 0.0)
		var b: float = float(ys[i + 1]) - (2.0 if i < ys.size() - 2 else 0.0)
		armor(Vector3(x0, a, front - 26.0), Vector3(x1, b, front), {"tint": tint * 0.72, "rim": tint * 1.5, "mat": Kit.M.PLAIN, "bolts": corners(x0, x1, a, b, 14.0, 260.0), "r": 4.0})
	for i in range(was, k._p.size()):      # 장갑판의 아연 얼룩을 걷는다. 긴 기둥에 얼룩이 이어지면 콘크리트처럼 보인다
		if int(k._p[i]["m"]) == Kit.M.PLAIN:
			k._p[i]["b"] = Vector4(0.25, 0.0, 0.0, 0.0)

# 옆으로 밀려 열리는 덧문 한 짝. x 는 두 짝이 맞물리는 변, side 는 왼쪽 짝이면 -1, 오른쪽 짝이면 1 이다. y 는 윗변, z 는 앞면이다.
# 치수는 등장 장면의 덧문(SentinelDirector.shutter_panel)과 같다. 벽에 걸린 것과 화면을 덮었다가 갈라지는 것이 같은 문으로 보여야 한다.
const LEAF: Vector2 = Vector2(300.0, 330.0)
func gate(x: float, y: float, z: float, side: float, tint: Color = SLATE, sides: String = "lrb") -> void:
	var x0: float = x - LEAF.x if side < 0.0 else x
	var x1: float = x0 + LEAF.x
	var y1: float = y + LEAF.y
	var px: float = x0 + (14.0 if side < 0.0 else 34.0)
	var skin_: Dictionary = {"tint": tint * 1.7, "r": 1.2, "b": CLEAN, "wear": 0.0, "takes": true, "seed": 90 + int(side)}
	_open(Vector3(x0, y, z - 24.0), Vector3(x1, y1, z), {"sides": sides, "tol": 12.0})
	k.block(Vector3(x0 + 1.0, y + 1.0, z - 24.0), Vector3(x1 - 1.0, y1 - 1.0, z - 9.0), Kit.M.PLAIN, {"tint": tint * 0.62, "r": 0.5, "takes": false})
	for e in [[x0, y, x1, y + 16.0], [x0, y + 314.0, x1, y1], [x0, y + 16.0, px, y + 314.0], [px + 252.0, y + 16.0, x1, y + 314.0], [px, y + 146.0, px + 252.0, y + 184.0]]:      # 테와 가운데 들보
		k.block(Vector3(float(e[0]), float(e[1]), z - 14.0), Vector3(float(e[2]), float(e[3]), z), Kit.M.GALV, skin_)
	for i in 2:      # 들어간 판의 세로 골
		var top: float = y + 16.0 + 168.0 * float(i)
		for j in 6:
			k.block(Vector3(px + 17.0 + 40.0 * float(j), top + 9.0, z - 10.0), Vector3(px + 35.0 + 40.0 * float(j), top + 121.0, z - 3.0), Kit.M.GALV, skin_.merged({"tint": tint * 1.5, "r": 2.4}, true))
	k.block(Vector3(px - 4.0, y + 151.0, z - 2.0), Vector3(px + 256.0, y + 179.0, z + 3.4), Kit.M.GALV, skin_.merged({"tint": tint * 2.1}, true))
	for i in 6:
		disc(Vector3(px + 23.0 + 41.0 * float(i), y + 165.0, z + 3.7), 4.2, 0.9, Kit.M.PLAIN, {"tint": tint * 1.1, "takes": false})
	# 맞물리는 날. 빗금은 칠이 바랬다
	var ex: float = x - 22.0 if side < 0.0 else x
	k.block(Vector3(ex, y, z - 6.0), Vector3(ex + 22.0, y1, z + 2.0), Kit.M.PLAIN, {"tint": Color(0.040, 0.041, 0.046), "r": 1.0, "takes": true})
	k.mark(Kit.K.HAZARD, Vector3(ex + 11.0, (y + y1) * 0.5, z + 2.0), Vector2(10.0, LEAF.y * 0.5 - 3.0), Kit.F.WALL, Color(0.38, 0.27, 0.065), 0.80, Vector4(19.0, 1.0, 0.0, 0.0))
	_shut()

# 덧문이 걸린 레일. 벽에 박은 받침이 띄엄띄엄 문다. x0~x1 은 레일의 두 끝, y 는 가운데 높이, wall 은 벽의 앞면, z 는 레일의 앞면이다.
func track(x0: float, x1: float, y: float, wall: float, z: float) -> void:
	k.solid(Vector3(x0, y - 8.0, z - 13.0), Vector3(x1, y + 8.0, z), Kit.M.PLAIN, {"tint": NAVY * 1.3, "r": 1.0, "takes": false}, {"sides": "tb"})
	k.card(z + 1.0)
	k.block(Vector3(x0, y - 2.0, z - 1.0), Vector3(x1, y + 2.0, z + 1.0), Kit.M.PLAIN, {"tint": DUSK * 0.6, "r": 0.2, "takes": false})
	k.uncard()
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z))
	var x: float = x0 + 26.0
	while x < x1 - 10.0:
		k.block(Vector3(x - 7.0, y - 13.0, wall), Vector3(x + 7.0, y + 13.0, z - 12.0), Kit.M.PLAIN, {"tint": NAVY, "r": 0.8, "takes": false})
		x += d.randf_range(96.0, 150.0)

# ── 요람 ──────────────────────────────────────────────────

# 병기를 물고 있던 요람. 두꺼운 고리에 걸쇠 여덟이 둘러 있고 양옆의 팔이 두 기둥의 레일을 문다. 병기가 나갔으므로 걸쇠마다 벌어진 만큼이 다르고, 뽑힌 선이 고리 밑으로 늘어져 있다.
# at 은 고리의 가운데이고 z 는 앞면이다. r 은 고리의 안쪽 반지름, masts 는 두 기둥의 안쪽 면의 x, top 은 선이 내려오는 천장이다.
const CLAMPS: Array = [0.0, 58.0, 12.0, 66.0, 34.0, 0.0, 74.0, 22.0]      # 걸쇠마다 젖혀진 각도
func yoke(at: Vector3, r: float, masts: Vector2, top: float) -> void:
	var face := Vector3(90.0, 0.0, 0.0)
	var iron: Dictionary = {"tint": SLATE * 1.75, "r": 1.0, "b": Vector4(0.45, 0.0, 0.0, 0.0), "wear": 0.0, "takes": true, "rot": face, "seed": 401}
	var dark: Dictionary = {"tint": DUSK * 0.8, "r": 0.6, "takes": false, "rot": face}
	var c := Vector3(at.x, at.y, at.z - 15.0)
	# 위에서 내려온 굵은 선 여섯. 넷은 고리에 꽂혀 있고 둘은 빠져 늘어졌다
	k.card(at.z - 26.0)
	for e in [[-96.0, 7.0, 0.0], [-78.0, 5.0, 0.0], [-34.0, 5.0, 170.0], [44.0, 6.5, 0.0], [62.0, 4.5, 214.0], [104.0, 6.0, 0.0]]:
		var x: float = at.x + float(e[0])
		var low: float = at.y - sqrt(maxf(1.0, (r + 30.0) * (r + 30.0) - float(e[0]) * float(e[0]))) if float(e[2]) <= 0.0 else top + float(e[2])
		rod(Vector3(x, top, at.z - 27.0), Vector3(x, low, at.z - 27.0), float(e[1]), Color(0.021, 0.022, 0.026), Kit.M.RUBBER)
		post(x, low - 17.0, low + 3.0, at.z - 27.0, float(e[1]) + 3.0, SLATE * 1.5, Kit.M.GALV, {"b": CLEAN})
	k.uncard()
	k.card(at.z)
	k.put(Kit.S.TUBE, c, Vector3(r + 34.0, 15.0, r + 34.0), Kit.M.PLAIN, iron.merged({"a": Vector4(32.0, 0.0, 0.0, 0.0)}))
	k.put(Kit.S.TUBE, c, Vector3(r + 40.0, 10.0, r + 40.0), Kit.M.PLAIN, iron.merged({"a": Vector4(8.0, 0.0, 0.0, 0.0), "tint": SLATE * 1.2}, true))
	k.put(Kit.S.TUBE, c, Vector3(r + 20.0, 15.8, r + 20.0), Kit.M.PLAIN, dark.merged({"a": Vector4(4.0, 0.0, 0.0, 0.0)}))
	k.put(Kit.S.TUBE, c, Vector3(r + 5.0, 17.0, r + 5.0), Kit.M.RUBBER, dark.merged({"a": Vector4(6.0, 0.0, 0.0, 0.0)}))
	for i in 24:
		var a: float = TAU * (float(i) + 0.5) / 24.0
		disc(Vector3(at.x + cos(a) * (r + 28.0), at.y + sin(a) * (r + 28.0), at.z + 0.4), 3.0, 0.9, Kit.M.PLAIN, {"tint": SLATE * 1.1, "takes": false})
	for i in 8:
		var a: float = TAU * (float(i) + 0.5) / 8.0
		var dir := Vector3(cos(a), sin(a), 0.0)
		var deg: float = rad_to_deg(a)
		k.put(Kit.S.BOX, at + dir * (r + 18.0) + Vector3(0.0, 0.0, 5.0), Vector3(21.0, 19.0, 9.0), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, deg), "tint": SLATE * 1.35, "r": 2.0, "b": CLEAN, "wear": 0.0, "takes": false})
		k.put(Kit.S.BOX, at + dir * (r + 18.0) + Vector3(0.0, 0.0, 14.4), Vector3(13.0, 11.0, 1.2), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, deg), "tint": DUSK, "r": 0.6, "takes": false})
		# 손가락. 고리의 안쪽 변에 경첩이 있고 저마다 다르게 젖혀졌다
		var root: Vector3 = at + dir * (r + 1.0) + Vector3(0.0, 0.0, 8.0)
		var way: float = a + PI + deg_to_rad(float(CLAMPS[i])) * (1.0 if i % 2 == 0 else -1.0)
		var tip := Vector3(cos(way), sin(way), 0.0)
		k.put(Kit.S.BOX, root + tip * 15.0, Vector3(17.0, 9.0, 6.0), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, rad_to_deg(way)), "tint": SLATE * 1.8, "r": 2.2, "b": CLEAN, "wear": 0.0, "takes": false})
		k.put(Kit.S.BOX, root + tip * 31.0, Vector3(4.0, 12.0, 7.0), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, rad_to_deg(way)), "tint": Color(0.022, 0.023, 0.026), "r": 1.6})
		disc(root + Vector3(0.0, 0.0, 6.6), 6.0, 1.2, Kit.M.PLAIN, {"tint": SLATE * 0.9, "takes": false})
	# 양옆의 팔과, 기둥의 레일을 무는 틀
	for s in [-1.0, 1.0]:
		var side: float = float(s)
		var rail_: float = masts.x if side < 0.0 else masts.y
		var from: float = at.x + side * (r + 24.0)
		for dy in [-24.0, 24.0]:
			bar(Vector3(from, at.y + float(dy) * 0.8, at.z - 12.0), Vector3(rail_ - side * 6.0, at.y + float(dy) * 1.5, at.z - 12.0), 7.0, 8.0, SLATE * 1.3, Kit.M.GALV, {"b": CLEAN, "wear": 0.0})
		k.block(Vector3(rail_ - 13.0, at.y - 66.0, at.z - 22.0), Vector3(rail_ + 13.0, at.y + 66.0, at.z - 2.0), Kit.M.GALV, {"tint": SLATE * 1.3, "r": 2.0, "b": CLEAN, "wear": 0.0, "takes": false})
		for dy in [-50.0, 0.0, 50.0]:
			disc(Vector3(rail_, at.y + float(dy), at.z - 1.6), 8.0, 1.6, Kit.M.PLAIN, {"tint": SLATE * 0.7, "takes": false})
	k.uncard()
	# 뽑힌 선. 고리의 밑에서 늘어지고 끝에 꽂개가 달려 있다
	k.card(at.z - 8.0)
	for e in [[-66.0, 118.0, 4.0], [-46.0, 74.0, 3.0], [58.0, 150.0, 4.4], [82.0, 62.0, 3.0]]:
		var x: float = at.x + float(e[0])
		var y0: float = at.y + sqrt((r + 30.0) * (r + 30.0) - float(e[0]) * float(e[0]))
		var y1: float = y0 + float(e[1])
		rod(Vector3(x, y0 - 6.0, at.z - 10.0), Vector3(x, y1, at.z - 10.0), float(e[2]), Color(0.021, 0.022, 0.026), Kit.M.RUBBER)
		post(x, y1 - 2.0, y1 + 13.0, at.z - 10.0, float(e[2]) + 2.4, SLATE * 1.7, Kit.M.GALV, {"b": CLEAN})
	k.uncard()

# 요람 뒤의 벽에 박은 둥근 받침판. 두꺼운 테와 살 여덟이 있고 가운데에는 선을 꽂던 구멍이 모여 있다. at 의 z 는 벽의 앞면이다.
func rosette(at: Vector3, r: float) -> void:
	var face := Vector3(90.0, 0.0, 0.0)
	var iron: Dictionary = {"tint": SLATE * 1.5, "r": 1.4, "b": CLEAN, "wear": 0.0, "takes": false, "rot": face}
	k.card(at.z + 8.0)
	disc(at + Vector3(0.0, 0.0, 2.0), r - 8.0, 2.0, Kit.M.GALV, {"tint": SLATE * 0.9, "b": CLEAN, "wear": 0.0, "takes": true})
	for i in 8:
		var a: float = TAU * float(i) / 8.0
		k.put(Kit.S.BOX, at + Vector3(cos(a), sin(a), 0.0) * r * 0.66 + Vector3(0.0, 0.0, 7.0), Vector3(r * 0.27, 8.0, 5.0), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, rad_to_deg(a)), "tint": SLATE * 1.3, "r": 1.6, "b": CLEAN, "wear": 0.0, "takes": false})
	k.put(Kit.S.TUBE, at + Vector3(0.0, 0.0, 8.0), Vector3(r, 9.0, r), Kit.M.GALV, iron.merged({"a": Vector4(24.0, 0.0, 0.0, 0.0)}))
	k.put(Kit.S.TUBE, at + Vector3(0.0, 0.0, 8.0), Vector3(r * 0.42, 9.0, r * 0.42), Kit.M.GALV, iron.merged({"a": Vector4(15.0, 0.0, 0.0, 0.0)}))
	for i in 28:
		var a: float = TAU * (float(i) + 0.5) / 28.0
		disc(at + Vector3(cos(a), sin(a), 0.0) * (r - 12.0) + Vector3(0.0, 0.0, 17.2), 4.6, 1.0, Kit.M.PLAIN, {"tint": SLATE * 1.0, "takes": false})
	for i in 7:
		var a: float = TAU * float(i) / 6.0
		var q: Vector3 = at + (Vector3(cos(a), sin(a), 0.0) * r * 0.20 if i < 6 else Vector3.ZERO) + Vector3(0.0, 0.0, 6.0)
		disc(q, r * 0.075, 3.0, Kit.M.GALV, {"tint": SLATE * 1.6, "b": CLEAN, "wear": 0.0, "takes": false})
		disc(q + Vector3(0.0, 0.0, 3.4), r * 0.048, 0.8, Kit.M.PLAIN, HOLE)
	k.uncard()

# ── 정비탑 ────────────────────────────────────────────────

# 정비탑의 기둥들. xs 는 기둥의 x, top 은 위 끝, z 는 기둥의 앞면이다. ties 는 두 끝 기둥 사이에 엇갈린 가새를 넣을 [위, 아래] 들이다.
func legs(xs: Array, top: float, foot: float, z: float, ties: Array = [], w: float = 11.0) -> void:
	for e in xs:
		steel(Vector3(float(e), top, z - 13.0), Vector3(float(e), foot - SOLE, z - 13.0), w, 13.0, NAVY * 1.35, 0.3)
		base(Vector3(float(e), foot - SOLE, z - 13.0), w + 9.0, NAVY)
	if xs.size() < 2:
		return
	var a: float = float(xs[0])
	var b: float = float(xs[-1])
	k.card(z - 13.0)
	for e in ties:
		var y0: float = float(e[0])
		var y1: float = float(e[1])
		rod(Vector3(a, y0, z - 12.0), Vector3(b, y1, z - 12.0), 2.0, NAVY * 1.3)
		rod(Vector3(b, y0, z - 16.0), Vector3(a, y1, z - 16.0), 2.0, NAVY * 1.3)
		bar(Vector3(a, y1, z - 13.0), Vector3(b, y1, z - 13.0), 4.0, 5.0, NAVY * 1.2)
	k.uncard()

# 기둥에 매단 정비 발판. y 는 밟는 윗면, cols 는 발판을 드는 기둥의 x(왼쪽부터), z 는 기둥의 앞면이다. 기둥의 앞면에 볼트로 죈 보가 판의 밑을 가로지른다.
# 보의 끝이 기둥에서 멀면 빗살이 기둥에서 올라와 받치고, 기둥이 판의 바깥에 서 있으면 보가 기둥까지 뻗는다.
# o: drop(빗살이 기둥에 닿는 깊이 118), rail(true), step(장선의 간격 74)
func perch(x0: float, x1: float, y: float, cols: Array, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var z0: float = z + 19.0
	var zb: float = z + 8.0
	_deck(x0, x1, y, z0, 6.4, {})
	var first: float = float(cols[0])
	var last: float = float(cols[-1])
	var a: float = minf(x0 + 9.0, first - 14.0)
	var b: float = maxf(x1 - 9.0, last + 14.0)
	p.beam(Vector3(a, y + 17.0, zb), Vector3(b, y + 17.0, zb), 9.0, 8.0, NAVY * 1.25, 0.3, 90.0)
	var many: int = maxi(2, roundi((x1 - x0) / float(o.get("step", 74.0))))
	for i in many:
		var x: float = lerpf(x0 + 13.0, x1 - 13.0, float(i) / float(many - 1))
		bar(Vector3(x, y + 9.0, zb - 6.0), Vector3(x, y + 9.0, -5.0), 2.4, 4.4, NAVY * 1.1)
	k.bar(Kit.S.CHANNEL, Vector3(x0 + 9.0, y + 9.0, -7.0), Vector3(x1 - 9.0, y + 9.0, -7.0), 4.2, 2.2, Kit.M.PAINT, {"tint": NAVY * 1.1, "wear": 0.4, "a": Vector4(1.0, 0.0, 0.0, 0.0)})
	for e in [[a, first, -1.0], [b, last, 1.0]]:
		var far: float = absf(float(e[0]) - float(e[1]))
		if far > 46.0:
			var dir: float = float(e[2])
			k.card(zb + 1.0)
			bar(Vector3(float(e[1]) + 10.0 * dir, y + 28.0 + minf(far * 0.74, float(o.get("drop", 118.0))), zb), Vector3(float(e[0]) - 9.0 * dir, y + 27.0, zb), 3.4, 5.0, NAVY * 1.3)
			k.uncard()
	k.card(zb + 9.0)
	for e in cols:
		p.bolted(Vector3(float(e), y + 17.0, zb + 8.4), Vector2(9.0, 8.0), 1.4, NAVY * 1.6, Vector2(6.0, 5.0))
	k.uncard()
	if bool(o.get("rail", true)):
		p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 3.0, 33.0, 52.0, RAIL, 1.2, true)
	settle(was)

# ── 바닥 ──────────────────────────────────────────────────

# 바닥에 낸 낮은 해치. 윗면이 바닥보다 12 높고, 앞 모서리에 디딜 수 있는 자리의 흰 칠이 있다. slots 를 켜면 윗면에 창살이 난다.
func hatch(x0: float, x1: float, gy: float, slots: bool = true) -> void:
	var y: float = gy - 12.0
	_open(Vector3(x0, y, -84.0), Vector3(x1, gy - SOLE, 6.4), {"sides": "tlr"})
	k.block(Vector3(x0, y, -84.0), Vector3(x1, gy - SOLE, 5.4), Kit.M.GALV, {"tint": SLATE * 1.5, "r": 1.2, "b": CLEAN, "wear": 0.0, "takes": true, "seed": int(x0) & 511})
	var a: float = x0 + 12.0
	var b: float = x1 - 12.0
	k.block(Vector3(a, y - 0.2, -74.0), Vector3(b, y + 2.0, -10.0), Kit.M.PLAIN, {"tint": DUSK * 0.5, "r": 0.2, "takes": false})
	if slots:
		var x: float = a + 6.0
		while x < b - 3.0:
			k.block(Vector3(x - 2.2, y - 0.5, -73.0), Vector3(x + 2.2, y + 1.0, -11.0), Kit.M.PLAIN, {"tint": SLATE * 1.1, "r": 0.2, "takes": false})
			x += 9.4
	else:      # 두 쪽으로 갈라지는 뚜껑
		for e in [[a + 2.0, (a + b) * 0.5 - 1.2], [(a + b) * 0.5 + 1.2, b - 2.0]]:
			k.block(Vector3(float(e[0]), y - 0.6, -72.0), Vector3(float(e[1]), y + 1.0, -12.0), Kit.M.GALV, {"tint": SLATE * 1.35, "r": 0.4, "b": CLEAN, "wear": 0.0, "takes": true})
	lip(x0, x1, y, 3.6, 6.4)
	_shut()

# 바닥에 깐 두 줄의 레일. 병기를 실은 수레가 이 위로 드나들었다. of 는 바닥의 덩어리 번호, x 는 두 레일의 가운데, gauge 는 반 너비다.
func rails(of: int, x: float, gauge: float, y: float, z0: float, z1: float) -> void:
	k.reopen(of)
	for s in [-1.0, 1.0]:
		var c: float = x + gauge * float(s)
		k.block(Vector3(c - 7.0, y - 0.15, z0), Vector3(c + 7.0, y + 1.0, z1), Kit.M.PLAIN, {"tint": DUSK * 0.7, "takes": false})
		k.block(Vector3(c - 2.6, y - 0.4, z0), Vector3(c + 2.6, y + 1.0, z1), Kit.M.PLAIN, {"tint": SLATE * 2.0, "takes": false})
	k.close()

# ── 벽가의 물건 ───────────────────────────────────────────

# 짐이 드나드는 큰 문. 가로로 이은 강판이 위로 말려 올라가는 문이고 닫혀 있다. z 는 벽의 앞면이다.
func freight(x0: float, x1: float, y0: float, foot: float, z: float) -> void:
	k.card(z + 8.0)
	k.block(Vector3(x0, y0, z - 2.0), Vector3(x1, foot - SOLE, z + 3.0), Kit.M.PLAIN, {"tint": DUSK, "r": 0.2, "takes": false})
	var y: float = y0 + 4.0
	while y < foot - 24.0:
		k.block(Vector3(x0 + 2.0, y, z + 1.0), Vector3(x1 - 2.0, y + 21.4, z + 6.0), Kit.M.PLAIN, {"tint": SLATE * 1.05, "r": 1.8, "takes": true, "seed": int(y) & 511})
		y += 23.0
	k.block(Vector3(x0 + 2.0, y, z + 1.0), Vector3(x1 - 2.0, foot - SOLE, z + 7.0), Kit.M.PLAIN, {"tint": Color(0.040, 0.041, 0.046), "r": 1.0, "takes": true})
	k.mark(Kit.K.HAZARD, Vector3((x0 + x1) * 0.5, (y + foot) * 0.5, z + 7.0), Vector2((x1 - x0) * 0.5 - 4.0, (foot - y) * 0.5 - 2.0), Kit.F.WALL, Color(0.38, 0.27, 0.065), 0.62, Vector4(19.0, 1.0, 0.0, 0.0))
	for x in [x0 - 12.0, x1]:
		k.block(Vector3(float(x), y0 - 26.0, z - 1.0), Vector3(float(x) + 12.0, foot - SOLE, z + 11.0), Kit.M.PLAIN, {"tint": NAVY * 1.6, "r": 1.0, "takes": false})
	k.block(Vector3(x0 - 12.0, y0 - 28.0, z - 1.0), Vector3(x1 + 12.0, y0 + 2.0, z + 14.0), Kit.M.PLAIN, {"tint": NAVY * 1.7, "r": 1.2, "takes": false})
	k.uncard()

# 옆벽(x = at)에 난 철문. z0~z1 은 문의 뒤 끝과 앞 끝, way 는 방 쪽으로 난 방향이다.
func side_door(at: float, foot: float, z0: float, z1: float, way: float) -> void:
	var side: String = "r" if way > 0.0 else "l"
	for e in [[5.0, 5.0, 98.0, NAVY * 1.7], [6.6, 0.0, 92.0, SLATE * 1.25]]:
		var x: float = at + float(e[0]) * way
		k.solid(Vector3(minf(at, x), foot - float(e[2]), z0 - float(e[1])), Vector3(maxf(at, x), foot - SOLE, z1 + float(e[1])), Kit.M.PLAIN, {"tint": e[3], "r": 0.5, "takes": true}, {"sides": side})

# 벽을 따라 곧게 오르내리는 굵은 관. 층마다 벽에 문 띠가 있다.
func riser(x: float, z: float, r: float, top: float, foot: float) -> void:
	k.card(z + r * 0.5)
	post(x, top + SOLE, foot - SOLE, z, r, SLATE * 0.9, Kit.M.PLAIN, {"b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": true})
	var d: RandomNumberGenerator = dice(Vector3(x, top, z))
	var y: float = top + 90.0
	while y < foot - 30.0:
		post(x, y, y + 9.0, z, r + 2.6, NAVY * 1.6, Kit.M.PLAIN, {"takes": false})
		y += d.randf_range(170.0, 260.0)
	k.uncard()

# 갓을 씌운 벽등. 벽을 아래로 훑는다. at 은 벽에 붙은 자리, half 는 반 길이다.
func hooded(at: Vector3, half: float, power: float, group: int) -> void:
	k.card(at.z + 12.0)
	k.block(Vector3(at.x - half - 4.0, at.y - 9.0, at.z), Vector3(at.x + half + 4.0, at.y - 5.0, at.z + 25.0), Kit.M.PLAIN, {"tint": NAVY * 1.7, "r": 0.8, "takes": false})
	k.block(Vector3(at.x - half - 4.0, at.y - 9.0, at.z + 22.0), Vector3(at.x + half + 4.0, at.y + 3.0, at.z + 25.0), Kit.M.PLAIN, {"tint": NAVY * 1.7, "r": 0.8, "takes": false})
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.CYL, Vector3(at.x, at.y - 1.0, at.z + 13.0), Vector3(2.6, half, 2.6), Kit.M.LAMP, {"rot": Vector3(0.0, 0.0, 90.0), "tint": LIT, "b": Vector4(6.0, 0.0, 0.0, 0.0)})
	k.kind = keep
	k.uncard()
	k.rect_light(Vector3(at.x, at.y + 2.6, at.z + 13.0), Vector3(half * 0.96, 0.0, 0.0), Vector3(0.0, 0.0, 3.0), Vector3(0.0, 1.0, 0.12), ICE, power, 66.0, 88.0, group)

# 등받이가 달린 의자. way 는 비스듬히 돌아앉은 쪽이다.
func chair(x: float, foot: float, z: float, way: float) -> void:
	var o: Dictionary = {"tint": Color(0.022, 0.024, 0.029), "r": 1.2, "takes": false}
	k.card(z)
	k.put(Kit.S.BOX, Vector3(x, foot - 38.0, z), Vector3(8.0, 9.0, 1.5), Kit.M.PLAIN, o.merged({"rot": Vector3(-6.0, 24.0 * way, 0.0)}))
	k.put(Kit.S.BOX, Vector3(x - 1.6 * way, foot - 23.0, z - 9.0), Vector3(9.0, 1.6, 9.0), Kit.M.PLAIN, o.merged({"rot": Vector3(0.0, 24.0 * way, 0.0)}))
	post(x - 1.6 * way, foot - 22.0, foot - 5.0, z - 9.0, 1.4, NAVY * 1.6, Kit.M.PLAIN)
	k.put(Kit.S.BOX, Vector3(x - 1.6 * way, foot - 4.0, z - 9.0), Vector3(9.0, 1.2, 2.0), Kit.M.PLAIN, o)
	k.uncard()

# 장갑 조각을 세워 둔 걸이. 병기의 둘레를 도는 여덟 조각의 여벌이다. xs 는 칸의 가운데 x 들이고, 비어 있는 칸은 none 에 차례를 적는다.
func spares(xs: Array, foot: float, z: float, half: float = 40.0, none: Array = []) -> void:
	var y0: float = foot - 178.0
	var x0: float = float(xs[0]) - half - 14.0
	var x1: float = float(xs[-1]) + half + 14.0
	var was: int = k._p.size()
	for y in [y0, foot - 58.0]:
		bar(Vector3(x0, float(y), z - 30.0), Vector3(x1, float(y), z - 30.0), 5.0, 5.0, DUSK * 0.8, Kit.M.PLAIN, {"takes": false})
	for x in [x0, x1]:
		bar(Vector3(float(x), y0 - 16.0, z - 30.0), Vector3(float(x), foot - SOLE, z - 30.0), 5.0, 6.0, NAVY * 1.3)
		bar(Vector3(float(x), foot - 5.0, z - 34.0), Vector3(float(x), foot - 5.0, z + 14.0), 4.0, 6.0, NAVY * 1.3)
	settle(was)
	for i in xs.size():
		var x: float = float(xs[i])
		k.card(z)
		for dy in [y0 + 4.0, foot - 54.0]:      # 조각을 거는 고리
			k.block(Vector3(x - 9.0, float(dy) - 5.0, z - 26.0), Vector3(x + 9.0, float(dy) + 5.0, z - 8.0), Kit.M.PLAIN, {"tint": NAVY * 1.8, "r": 1.0, "takes": false})
		k.uncard()
		if none.has(i):
			continue
		# 조각 하나. 가운데가 두껍고 네 귀를 잘랐다. 앞면에 세로 등뼈와 걸쇠가 무는 홈이 있다
		k.card(z)
		var t: Color = SLATE * (1.0 + 0.10 * float(i % 2))
		k.put(Kit.S.TAPER, Vector3(x, y0 + 34.0, z - 10.0), Vector3(half, 34.0, 11.0), Kit.M.GALV, {"tint": t * 1.9, "r": 1.4, "b": CLEAN, "wear": 0.0, "takes": true, "a": Vector4(0.58, 1.0, 0.0, 1.0), "seed": 30 + i})
		k.put(Kit.S.TAPER, Vector3(x, y0 + 104.0, z - 10.0), Vector3(half, 36.0, 11.0), Kit.M.GALV, {"tint": t * 1.9, "r": 1.4, "b": CLEAN, "wear": 0.0, "takes": true, "a": Vector4(1.0, 0.72, 0.0, 1.0), "seed": 30 + i})
		k.block(Vector3(x - 8.0, y0 + 12.0, z), Vector3(x + 8.0, y0 + 130.0, z + 4.0), Kit.M.GALV, {"tint": t * 1.5, "r": 2.0, "b": CLEAN, "wear": 0.0, "takes": false})
		k.block(Vector3(x - half + 7.0, y0 + 62.0, z + 0.4), Vector3(x + half - 7.0, y0 + 67.0, z + 1.6), Kit.M.PLAIN, {"tint": DUSK * 0.6, "r": 0.4, "takes": false})
		k.uncard()

# 벽에 붙은 철제 사물함과 공구장. xs 는 칸의 경계, open 은 문이 조금 열린 칸의 차례다.
func lockers(xs: Array, top: float, foot: float, z: float, deep: float = 34.0, ajar: Array = []) -> void:
	_open(Vector3(float(xs[0]), top, z - deep), Vector3(float(xs[-1]), foot - SOLE, z), {"sides": "lrt", "tol": 6.0})
	k.block(Vector3(float(xs[0]), top, z - deep), Vector3(float(xs[-1]), foot - SOLE, z - 2.0), Kit.M.PLAIN, {"tint": DUSK, "r": 0.8, "takes": false})
	k.block(Vector3(float(xs[0]) - 1.0, top - 1.0, z - deep), Vector3(float(xs[-1]) + 1.0, top + 3.0, z + 0.8), Kit.M.PLAIN, DULL)      # 윗면은 먼지로 검다. 바로 위의 등을 받아 밝아지면 디딜 턱으로 읽힌다
	for i in xs.size() - 1:
		var a: float = float(xs[i]) + 2.0
		var b: float = float(xs[i + 1]) - 2.0
		var d: RandomNumberGenerator = dice(Vector3(a, top, z))
		if ajar.has(i):
			k.block(Vector3(a, top + 3.0, z - deep + 1.0), Vector3(b, foot - 9.0, z - 1.6), Kit.M.PLAIN, {"tint": DUSK * 0.3, "r": 0.2, "takes": false})
			k.block(Vector3(a, top + 3.0, z - 2.0), Vector3(a + 7.0, foot - 9.0, z + 3.0), Kit.M.PLAIN, {"tint": SLATE * 0.9, "r": 0.8, "takes": false})
			k.block(Vector3(a + 8.0, top + 46.0, z - 6.0), Vector3(b, top + 49.0, z - 2.0), Kit.M.PLAIN, {"tint": SLATE * 0.7, "takes": false})
			continue
		k.block(Vector3(a, top + 3.0, z - 2.4), Vector3(b, foot - 9.0, z), Kit.M.PLAIN, {"tint": SLATE * d.randf_range(0.82, 1.02), "r": 0.8, "takes": true, "seed": int(d.randi() & 511)})
		for j in 3:
			k.block(Vector3(a + 8.0, top + 14.0 + 6.0 * float(j), z - 0.6), Vector3(b - 8.0, top + 16.0 + 6.0 * float(j), z + 0.4), Kit.M.PLAIN, {"tint": DUSK * 0.5, "r": 0.1, "takes": false})
		k.block(Vector3(b - 8.0, lerpf(top, foot, 0.44), z), Vector3(b - 5.0, lerpf(top, foot, 0.56), z + 2.6), Kit.M.PLAIN, {"tint": SLATE * 1.9, "r": 0.6, "takes": false})
	_shut()

# 천장 밑의 등 레일. 싸움이 벌어지면 이 레일을 타고 등이 움직이며 병기를 비춘다. 게임이 그리는 빛기둥의 꼭대기(y 40)에 레일의 밑이 온다. at 은 꺼진 등이 멈춰 선 x 들이다.
func lamp_rail(x0: float, x1: float, y: float, top: float, z: float, at: Array) -> void:
	k.card(z + 9.0)
	k.put(Kit.S.TRUSS, Vector3((x0 + x1) * 0.5, y, z), Vector3((x1 - x0) * 0.5, 13.0, 2.0), Kit.M.PLAIN, {"tint": NAVY * 1.2, "a": Vector4(34.0, 1.3, 1.6, 0.0), "takes": false})
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z))
	var x: float = x0 + 60.0
	while x < x1:
		dull(Vector3(x, top, z), Vector3(x, y - 12.0, z), 1.6)
		x += d.randf_range(190.0, 290.0)
	for e in at:
		k.block(Vector3(float(e) - 13.0, y + 11.0, z - 8.0), Vector3(float(e) + 13.0, y + 17.0, z + 8.0), Kit.M.PLAIN, {"tint": NAVY * 1.6, "r": 1.0, "takes": false})
		k.put(Kit.S.CYL, Vector3(float(e), y + 27.0, z), Vector3(11.0, 10.0, 11.0), Kit.M.PLAIN, {"tint": NAVY * 1.4, "r": 1.4, "takes": false})
		k.put(Kit.S.CYL, Vector3(float(e), y + 37.4, z), Vector3(9.0, 0.8, 9.0), Kit.M.PLAIN, {"tint": Color(0.10, 0.11, 0.14), "takes": false})
	k.uncard()
