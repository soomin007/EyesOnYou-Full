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

# ── 숨은 방 ───────────────────────────────────────────────

const RAW: Color = Color(0.150, 0.152, 0.158)         # 거푸집만 떼어 낸 콘크리트
const DUST: Color = Color(0.225, 0.222, 0.212)        # 먼지가 앉은 덮개
const ZINCED: Color = Color(0.150, 0.158, 0.172)      # 벽체의 뼈대로 세우는 얇은 쇠
const CHALK: Color = Color(0.300, 0.306, 0.322)       # 시공 표시를 그은 분필

# 거푸집 자국이 남은 콘크리트의 재질값. side 는 거푸집 한 장의 너비다.
static func raw_of(tint: float = 1.0, side: float = 180.0, seed_: int = 37) -> Dictionary:
	return {"tint": RAW * tint, "b": Vector4(side, 122.0, 0.9, 0.5), "wear": 0.5, "r": 1.0, "seed": seed_}

# 덮개를 씌운 장비. 끈을 맨 자리 위로는 속에 든 것의 모양이 드러나고, 아래로는 자락이 벌어진다. 자락 밑으로 받침 나무가 보인다.
# kind 는 0 이 높이가 다른 것 둘을 함께 덮은 것, 1 이 키 큰 것, 2 가 둥근 것이다.
# 천의 면은 상자보다 주름만큼 안에 있다. 따로 굽는 면을 상자의 끝에 두면 천이 면에서 벗어나 가장자리가 너덜너덜해지고, 평균 자리에 두면 앞면과 옆면 사이에 검은 실금이 선다.
# 그래서 천이 가장 깊이 들어간 자리에 면을 두고 앞면의 그림이 옆면의 앞 끝을 덮게 한다.
# o: dim(1), tint(DUST), tail(늘어뜨린 끈이 있는가. true), pallet(받침 나무의 높이 9. 0 이면 자락이 바닥에 닿는다), fold(자락의 주름 깊이 5.4),
#    flat(멀리 있어서 옆면을 굽지 않고 앞 끝의 깊이에 한 장으로 담는다. false)
func draped(x0: float, x1: float, top: float, foot: float, z0: float, z1: float, kind: int, o: Dictionary = {}) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x0, top, z0))
	var tint: Color = (o.get("tint", DUST) as Color) * float(o.get("dim", 1.0)) * d.randf_range(0.92, 1.06)
	var tie: float = lerpf(foot, top, [0.50, 0.56, 0.52][kind])
	var how: Dictionary = {"tint": tint, "takes": false, "seed": d.randi() & 1023}
	var up: float = float(o.get("pallet", 9.0))
	var flat: bool = bool(o.get("flat", false))
	if up > 0.0:
		k.card(z1 - 9.0)
		for i in 3:
			var q: float = lerpf(x0 + 15.0, x1 - 15.0, float(i) * 0.5)
			k.block(Vector3(q - 9.0, foot - up, z0 + 12.0), Vector3(q + 9.0, foot, z1 - 9.0), Kit.M.BOARD, {"tint": Color(0.092, 0.071, 0.049), "wear": 0.5, "r": 0.5, "takes": false, "seed": i})
		k.block(Vector3(x0 + 5.0, foot - up - 3.0, z0 + 12.0), Vector3(x1 - 5.0, foot - up + 0.6, z1 - 8.0), Kit.M.BOARD, {"tint": Color(0.104, 0.080, 0.056), "wear": 0.5, "r": 0.4, "takes": false})
		k.uncard()
	if flat:
		k.card(z1 - 9.0)
	var low: float = foot - up * 0.72
	var fold: float = float(o.get("fold", 5.4))
	_sheet(Vector3(x0, tie, z0), Vector3(x1, low, z1), Vector4(23.0, fold, 0.0, 0.0), 5.0, how, not flat)
	match kind:
		0:
			var cut: float = lerpf(x0, x1, d.randf_range(0.54, 0.66))
			var one: bool = d.randf() < 0.5      # 낮은 쪽이 오른쪽에 오기도 하고 왼쪽에 오기도 한다
			if not one:
				cut = x0 + x1 - cut
			var less: float = top + (tie - top) * d.randf_range(0.16, 0.28)
			for e in [[x0 + 5.0, cut + 14.0, top if one else less], [cut - 14.0, x1 - 5.0, less if one else top]]:
				_sheet(Vector3(float(e[0]), float(e[2]), z0 + 4.0), Vector3(float(e[1]), tie + 16.0, z1 - 4.0), Vector4(31.0, 3.4, 4.0, 0.0), 9.0, how, not flat)
		1:
			_sheet(Vector3(x0 + 6.0, top, z0 + 4.0), Vector3(x1 - 6.0, tie + 14.0, z1 - 4.0), Vector4(27.0, 3.4, 0.0, 0.0), 13.0, how, not flat)
		_:      # 둥근 것은 옆면이 없다. 배의 앞면과 윤곽 사이의 깊이로 한 장에 담는다
			k.card(lerpf(z0, z1, 0.64))
			k.put(Kit.S.BALL, Vector3((x0 + x1) * 0.5, tie, (z0 + z1) * 0.5), Vector3((x1 - x0) * 0.5 - 7.0, tie - top, (z1 - z0) * 0.5 - 9.0), Kit.M.TARP, how)
			k.uncard()
	if flat:
		k.uncard()
	# 허리를 앞으로 돌려 묶은 밧줄. 두 토막이 매듭에서 만난다
	var hem: Color = Color(0.050, 0.047, 0.042)
	var sway: float = d.randf_range(-3.0, 3.0)
	k.card(z1 - 4.0)
	var knot := Vector3(lerpf(x0, x1, d.randf_range(0.26, 0.44)), tie + 3.0, z1 - 3.0)
	var ends: Array = [Vector3(x0 + 8.0, tie + sway, z1 - 7.0), knot, Vector3(x1 - 8.0, tie - sway, z1 - 7.0)]
	for i in 2:
		rod(ends[i], ends[i + 1], 1.6, hem, Kit.M.ROPE, {"takes": false})
	if bool(o.get("tail", true)):
		k.put(Kit.S.BALL, knot, Vector3(3.2, 2.7, 2.4), Kit.M.ROPE, {"tint": hem, "takes": false})
		for e in [[4.0, 33.0], [-5.0, 25.0]]:
			rod(knot, knot + Vector3(float(e[0]), float(e[1]), 3.0), 1.1, hem, Kit.M.ROPE, {"takes": false})
	k.uncard()

# 천 한 장. deep 이면 옆면과 윗면을 따로 굽는다. a 와 r 은 Kit.S.CLOTH 의 주름값과 모서리의 반지름이다.
func _sheet(lo: Vector3, hi: Vector3, a: Vector4, r: float, how: Dictionary, deep: bool) -> void:
	var by: float = a.y * 2.6
	if deep:
		_open(lo + Vector3(by, a.y * 2.1 + a.z, a.y * 1.5), hi - Vector3(by, 0.0, a.y * 1.5), {"tol": 20.0, "sides": "lrt", "lip": false})
	k.put(Kit.S.CLOTH, (lo + hi) * 0.5, (hi - lo) * 0.5, Kit.M.TARP, how.merged({"a": a, "r": r}))
	if deep:
		_shut()

# 단말이 선 칸. 두꺼운 벽 둘에 상인방을 걸쳤고 앞은 트여 있다. z0 은 뒷벽, z1 은 앞 끝이다.
func cell(x: float, half: float, top: float, foot: float, z0: float, z1: float, tint: float, seed_: int) -> void:
	for s in [-1.0, 1.0]:
		var a: float = x + half * float(s)
		var b: float = x + (half + 18.0) * float(s)
		k.solid(Vector3(minf(a, b), top - 2.0, z0), Vector3(maxf(a, b), foot, z1), Kit.M.CONCRETE, raw_of(tint, 1000.0, seed_ + int(s)), {"sides": "lr"})
	k.solid(Vector3(x - half - 28.0, top - 24.0, z0), Vector3(x + half + 28.0, top, z1 + 9.0), Kit.M.CONCRETE, raw_of(tint * 0.96, 1000.0, seed_ + 5), {"sides": "lrtb"})

# 벽체를 세우다 만 쇠 뼈대. xs 는 기둥의 자리이고 간격을 고르게 두지 않는다.
func studs(xs: Array, top: float, foot: float, z: float) -> void:
	var o: Dictionary = {"tint": ZINCED, "r": 0.4, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": false}
	k.card(z + 6.0)
	for y in [[top, top + 9.0], [foot - 8.0, foot]]:
		k.block(Vector3(float(xs[0]) - 5.0, float(y[0]), z - 6.0), Vector3(float(xs[-1]) + 5.0, float(y[1]), z + 6.0), Kit.M.GALV, o)
	for e in xs:
		var x: float = float(e)
		k.block(Vector3(x - 4.4, top + 4.0, z + 4.0), Vector3(x + 4.4, foot - 2.0, z + 5.4), Kit.M.GALV, o)
		k.block(Vector3(x - 4.4, top + 4.0, z - 5.4), Vector3(x - 3.0, foot - 2.0, z + 5.0), Kit.M.GALV, o)
	k.uncard()

# 슬래브를 받치는 동바리. 굵은 아래 관에 가는 위 관을 꽂고 조임쇠로 길이를 맞춘다. lean 은 발이 비켜난 만큼이다.
func strut(x: float, top: float, foot: float, z: float, lean: float = 0.0, tint: Color = Color(0.105, 0.066, 0.048)) -> void:
	var a := Vector3(x + lean, foot, z)
	var b := Vector3(x, top, z)
	var m: Vector3 = a.lerp(b, 0.58)
	var v: Vector3 = (b - a).normalized()
	rod(a, m, 3.7, tint, Kit.M.PAINT, {"wear": 0.5})
	rod(m, b, 2.6, ZINCED * 0.8, Kit.M.GALV)
	rod(m - v * 6.0, m + v * 5.0, 5.2, tint * 0.7, Kit.M.PAINT, {"wear": 0.5})
	k.block(b + Vector3(-9.0, 0.0, -9.0), b + Vector3(9.0, 2.4, 9.0), Kit.M.PAINT, {"tint": tint * 0.7, "wear": 0.4, "r": 0.4})

# 바닥 밑. 부어 놓은 슬래브를 받친 거푸집과 받침틀이 그대로 남아 있다. front 와 back 은 틀의 [왼쪽 x, 너비] 들이고, 앞줄은 굵게 뒷줄은 어둡게 보인다.
# lamp 는 틈으로 새는 빛의 묶음, fill_ 은 고인 빛의 묶음이다. o: leaks([x, 세기]들), thick(66)
func shored(map: Dictionary, lamp: int, fill_: int, front: Array, back: Array, o: Dictionary = {}) -> void:
	const WALL: float = -236.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 66.0))
	var deep: float = foot + 420.0
	var was: String = k.zone
	var d := RandomNumberGenerator.new()
	d.seed = 419
	k.zone = "low"
	k.block(Vector3(-400.0, foot - 6.0, WALL - 40.0), Vector3(wide + 400.0, deep, WALL), Kit.M.CONCRETE, raw_of(0.42, 268.0, 171))
	# 거푸집 널과 그 밑을 앞뒤로 받친 각목
	k.card(-8.0)
	k.block(Vector3(-400.0, foot - 2.0, -30.0), Vector3(wide + 400.0, foot + 5.0, -7.0), Kit.M.BOARD, {"tint": Color(0.080, 0.062, 0.044), "wear": 0.6, "b": Vector4(0.0, 0.6, 0.3, 0.5)})
	k.uncard()
	k.solid(Vector3(-400.0, foot - 2.0, WALL), Vector3(wide + 400.0, foot + 5.0, -29.0), Kit.M.BOARD, {"tint": Color(0.070, 0.055, 0.040), "wear": 0.6, "takes": false}, {"sides": "b"})
	for e in [[-46.0, front, 5.4, 1.0], [-170.0, back, 5.0, 0.7]]:
		var z: float = float(e[0])
		var r: float = float(e[2])
		var tint: Color = NAVY * 1.35 * float(e[3])
		k.card(z + r)
		k.block(Vector3(-400.0, foot + 5.0, z - 8.0), Vector3(wide + 400.0, foot + 25.0, z + 8.0), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.3, "r": 0.8, "takes": false})
		for q in e[1]:      # 기둥 둘에 가로대 둘과 가새 둘. 머리에는 높이를 맞추는 나사가 있다
			var a: float = float(q[0])
			var b: float = a + float(q[1])
			for x in [a, b]:
				post(x, foot + 46.0, deep - 40.0, z, r, tint, Kit.M.PAINT, {"wear": 0.4})
				post(x, foot + 25.0, foot + 47.0, z, r * 0.52, ZINCED * 0.8 * float(e[3]), Kit.M.GALV)
				k.block(Vector3(x - 13.0, foot + 25.0, z - 9.0), Vector3(x + 13.0, foot + 28.0, z + 9.0), Kit.M.PAINT, {"tint": tint, "wear": 0.4, "r": 0.4, "takes": false})
			for y in [foot + 62.0, foot + 196.0]:
				rod(Vector3(a, y, z), Vector3(b, y, z), r * 0.6, tint, Kit.M.PAINT, {"wear": 0.4})
			rod(Vector3(a, foot + 66.0, z - 4.0), Vector3(b, foot + 192.0, z - 4.0), r * 0.42, tint * 0.9, Kit.M.PAINT)
			rod(Vector3(b, foot + 66.0, z + 4.0), Vector3(a, foot + 192.0, z + 4.0), r * 0.42, tint * 0.9, Kit.M.PAINT)
		k.uncard()
	for e in o.get("leaks", []):
		k.rect_light(Vector3(float(e[0]), foot + 40.0, WALL + 50.0), Vector3(70.0, 0.0, 0.0), Vector3(0.0, 0.0, 16.0), Vector3(0.05, 1.0, -0.35), ICE, float(e[1]), 60.0, 86.0, lamp)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * float(i), foot + 18.0, 64.0), Vector3(146.7, 0.0, 0.0), Vector3(0.0, 9.4, 3.5), Vector3(0.0, 0.35, -0.94), ICE, 0.30, 46.0, 64.0, fill_)
	k.zone = was

# 거푸집을 아직 떼지 않은 벽. 합판을 세로로 이어 붙이고 가로 띠장 두 가닥씩을 볼트로 죄었다. cols 는 이음매의 x 들이다.
func forms(cols: Array, top: float, foot: float, z: float, walers: Array) -> void:
	var d: RandomNumberGenerator = dice(Vector3(float(cols[0]), top, z))
	for i in cols.size() - 1:
		k.block(Vector3(float(cols[i]) + 0.6, top + d.randf_range(-10.0, 12.0), z), Vector3(float(cols[i + 1]) - 0.6, foot - SOLE, z + 5.0), Kit.M.BOARD,
			{"tint": Color(0.150, 0.112, 0.070) * d.randf_range(0.80, 1.10), "wear": 0.5, "r": 0.4, "seed": 40 + i, "b": Vector4(0.0, 0.5, 0.2, 0.5)})
	for e in walers:
		var y: float = float(e)
		k.card(z + 17.0)
		for s in [-7.0, 7.0]:
			k.block(Vector3(float(cols[0]) - 12.0, y + float(s) - 4.0, z + 5.0), Vector3(float(cols[-1]) + 9.0, y + float(s) + 4.0, z + 17.0), Kit.M.PAINT, {"tint": NAVY * 1.5, "wear": 0.3, "r": 0.7, "takes": false})
		var x: float = float(cols[0]) + 34.0
		while x < float(cols[-1]) - 12.0:
			k.block(Vector3(x - 8.0, y - 7.0, z + 16.0), Vector3(x + 8.0, y + 7.0, z + 18.6), Kit.M.GALV, {"tint": ZINCED * 0.9, "r": 0.5, "takes": false})
			disc(Vector3(x, y, z + 21.0), 3.4, 2.6, Kit.M.STEEL, {"tint": ZINCED * 0.8})
			x += d.randf_range(78.0, 132.0)
		k.uncard()

# 분필로 그은 시공 표시. 길이를 잰 금과 그 끝의 짧은 획, 뚫을 자리의 가위표다. 글자는 없다.
func chalked(x: float, y: float, z: float, half: float, crosses: Array) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x, y, z))
	var o: Dictionary = {"tint": CHALK, "r": 0.2, "takes": false}
	var lines: Array = [[-half, 0.0, half, d.randf_range(-3.0, 3.0)], [-half, -8.0, -half, 8.0], [half, -9.0, half, 7.0]]
	for e in crosses:
		var at: Vector2 = e
		lines.append([at.x - 8.0, at.y - 8.0, at.x + 8.0, at.y + 8.0])
		lines.append([at.x + 8.0, at.y - 9.0, at.x - 8.0, at.y + 8.0])
	for e in lines:
		k.bar(Kit.S.BOX, Vector3(x + float(e[0]), y + float(e[1]), z + 0.2), Vector3(x + float(e[2]), y + float(e[3]), z + 0.2), 1.1, 0.3, Kit.M.PLAIN, o)

# 위층 바닥 밑의 배선. 받침다리 사이로 굵은 다발이 지나가고, 뜯긴 데에서는 몇 가닥이 아래로 늘어진다.
# hole 은 뚫린 자리의 두 끝, top 은 위층 바닥판의 밑면, y 는 슬래브의 윗면, z0 은 뒤 끝이다. falls 는 늘어진 전선의 [x, z, 아래 끝의 y] 들이다.
func wiring(hole: Vector2, top: float, y: float, z0: float, falls: Array) -> void:
	var d: RandomNumberGenerator = dice(Vector3(hole.x, top, y))
	var a: float = hole.x - 260.0
	var b: float = hole.y + 260.0
	for e in [[-86.0, 0.62], [-178.0, 0.78], [-300.0, 0.9]]:      # 받침다리. 줄마다 어긋나게 선다
		var z: float = float(e[0])
		k.card(z)
		var x: float = a + d.randf_range(0.0, 60.0)
		while x < b:
			post(x, top, y, z, 2.2, NAVY * 1.3 * float(e[1]), Kit.M.PLAIN, {"takes": false})
			k.block(Vector3(x - 8.0, top, z - 8.0), Vector3(x + 8.0, top + 3.0, z + 8.0), Kit.M.PLAIN, {"tint": NAVY * 1.5 * float(e[1]), "takes": false})
			x += d.randf_range(92.0, 176.0)
		k.uncard()
	for i in 13:
		var z: float = [-60.0, -112.0, -148.0, -214.0, -262.0][i % 5] - d.randf_range(0.0, 14.0)
		var r: float = d.randf_range(3.0, 7.4)
		var at: float = lerpf(top + 16.0, y - 10.0, d.randf())
		var tint: Color = [DUSK * 1.5, NAVY * 1.2, SLATE * 0.72, Color(0.060, 0.050, 0.030)][d.randi() % 4]
		k.card(z)
		var x: float = a
		while x < b:
			var to: float = x + d.randf_range(150.0, 250.0)
			var next: float = clampf(at + d.randf_range(-13.0, 13.0), top + 12.0, y - 8.0)
			p.sag(Vector3(x, at, z), Vector3(to, next, z), d.randf_range(5.0, 17.0), r, tint)
			x = to
			at = next
		k.uncard()
	for e in falls:
		var at := Vector3(float(e[0]), y - 6.0, float(e[1]))
		k.card(at.z)
		p.sag(at + Vector3(-34.0, -14.0, 0.0), at, 5.0, 2.2, DUSK)
		var bow: float = d.randf_range(5.0, 9.0) * (1.0 if d.randf() < 0.5 else -1.0)
		for i in 9:      # 감겨 있던 버릇이 남아 활처럼 휘어 늘어진다
			var u: float = float(i + 1) / 9.0
			var to := Vector3(float(e[0]) + bow * sin(u * 4.2) * (0.4 + u), lerpf(y - 6.0, float(e[2]), u), at.z)
			rod(at, to, 2.2, DUSK, Kit.M.RUBBER)
			k.put(Kit.S.BALL, to, Vector3(2.2, 2.2, 2.2), Kit.M.RUBBER, {"tint": DUSK, "takes": false})
			at = to
		k.uncard()

# 뜯긴 슬래브의 끝에서 나온 철근. at 은 가장자리의 한 점, way 는 나온 쪽(1 오른쪽, -1 왼쪽)이고 z0 과 z1 사이에 n 가닥이 있다.
func stubs(at: Vector2, way: float, z0: float, z1: float, n: int) -> void:
	var d: RandomNumberGenerator = dice(Vector3(at.x, at.y, z0 + way))
	for i in n:
		var z: float = lerpf(z0, z1, (float(i) + d.randf_range(0.2, 0.8)) / float(n))
		var a := Vector3(at.x - 12.0 * way, at.y + d.randf_range(-7.0, 7.0), z)
		var b: Vector3 = a + Vector3(d.randf_range(24.0, 38.0) * way, d.randf_range(0.0, 6.0), d.randf_range(-3.0, 3.0))
		var c: Vector3 = b + Vector3(d.randf_range(5.0, 18.0) * way, d.randf_range(9.0, 30.0), d.randf_range(-3.0, 3.0))
		k.card(z)
		rod(a, b, 1.5, Color(0.070, 0.044, 0.030), Kit.M.RUST)
		rod(b, c, 1.5, Color(0.070, 0.044, 0.030), Kit.M.RUST)
		k.put(Kit.S.BALL, b, Vector3(1.5, 1.5, 1.5), Kit.M.RUST, {"tint": Color(0.070, 0.044, 0.030)})
		k.uncard()

# 벽 속의 빈 곳. 뜯긴 구멍의 뒤에 대면 위층에서 내려온 배선이 보인다. box 는 빈 곳의 네모, z 는 앞 끝(벽의 뒷면)이다. 위가 트여 있어 위층의 빛이 샌다.
func cavity(box: Rect2, z: float, power: float, group: int) -> void:
	var d: RandomNumberGenerator = dice(Vector3(box.position.x, box.position.y, z))
	var lo := Vector3(box.position.x, box.position.y, z - 74.0)
	k.block(lo, Vector3(box.end.x, box.end.y, z - 62.0), Kit.M.CONCRETE, raw_of(0.55, 1000.0, 88))
	for e in [box.position.x, box.end.x - 6.0]:
		k.block(Vector3(float(e), box.position.y, z - 62.0), Vector3(float(e) + 6.0, box.end.y, z), Kit.M.CONCRETE, raw_of(0.5, 1000.0, 89))
	k.block(Vector3(box.position.x, box.end.y - 6.0, z - 62.0), Vector3(box.end.x, box.end.y, z), Kit.M.CONCRETE, raw_of(0.5, 1000.0, 90))
	k.card(z - 26.0)
	var x: float = box.position.x + 16.0
	while x < box.end.x - 14.0:      # 곧은 것과 비스듬히 넘어가는 것이 섞여 있어야 널빤지로 보이지 않는다
		var r: float = d.randf_range(1.7, 4.0)
		var zz: float = z - d.randf_range(18.0, 46.0)
		var lean: float = d.randf_range(-20.0, 20.0) if d.randf() < 0.45 else 0.0
		rod(Vector3(clampf(x + lean, box.position.x + 9.0, box.end.x - 9.0), box.position.y, zz), Vector3(x, box.end.y - 6.0, zz), r, [DUSK * 1.9, NAVY * 1.8, SLATE * 0.9, Color(0.074, 0.062, 0.040), Color(0.066, 0.040, 0.036)][d.randi() % 5], Kit.M.RUBBER)
		x += r + d.randf_range(3.6, 11.0)
	k.uncard()
	k.rect_light(Vector3(box.get_center().x, box.position.y + 2.0, z - 24.0), Vector3(box.size.x * 0.4, 0.0, 0.0), Vector3(0.0, 0.0, 16.0), Vector3(0.0, 1.0, -0.1), ICE, power, 40.0, 80.0, group)

# 공사장의 큰 투광등. 삼각대의 대에 멍에로 물려 있다. at 은 유리의 한가운데, n 은 유리가 보는 쪽, size 는 (너비, 높이, 깊이)다.
# 유리는 보는 이 쪽으로 조금 돌려야 켜진 등으로 읽힌다. 옆을 곧게 보면 유리가 날로 서서 빛이 어디서 나오는지 보이지 않는다. 빛은 부르는 쪽이 유리 앞에 단다.
func flood(at: Vector3, foot: float, n: Vector3, size: Vector3, glass: Color, shine: float) -> void:
	var d: Vector3 = n.normalized()
	var u: Vector3 = Vector3(0.0, 1.0, 0.0).cross(d).normalized()
	var v: Vector3 = d.cross(u)
	var skin: Dictionary = {"quat": Basis(u, v, d).get_rotation_quaternion(), "tint": NAVY * 2.1, "wear": 0.5, "r": 1.2, "b": Vector4(0.6, 0.0, 0.0, 0.8), "takes": false}
	k.card(at.z)      # 작은 물건이라 한 장에 담는다. 면을 나누면 유리가 옆면에만 담겨 왼쪽에서 볼 때 꺼진 등이 된다
	k.put(Kit.S.BOX, at - d * size.z * 0.30, Vector3(size.x * 0.5, size.y * 0.5, size.z * 0.28), Kit.M.PAINT, skin)
	k.put(Kit.S.BOX, at - d * size.z * 0.74, Vector3(size.x * 0.36, size.y * 0.35, size.z * 0.20), Kit.M.PAINT, skin)
	for i in 5:      # 방열판
		k.put(Kit.S.BOX, at - d * size.z * 1.04 + v * (float(i) - 2.0) * size.y * 0.14, Vector3(size.x * 0.33, 0.8, size.z * 0.14), Kit.M.PAINT, skin)
	for s in [-1.0, 1.0]:      # 유리를 두른 테와, 위아래로 벌어진 차양
		k.put(Kit.S.BOX, at + d * 0.6 + u * float(s) * size.x * 0.5, Vector3(1.2, size.y * 0.5 + 1.2, 2.2), Kit.M.PAINT, skin)
		k.put(Kit.S.BOX, at + d * 2.4 + v * float(s) * (size.y * 0.5 + 0.6), Vector3(size.x * 0.5 + 1.2, 1.0, 4.2), Kit.M.PAINT, skin)
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BOX, at + d * 0.8, Vector3(size.x * 0.5 - 1.2, size.y * 0.5 - 0.6, 0.5), Kit.M.LAMP, {"quat": skin["quat"], "tint": glass, "b": Vector4(shine, 0.0, 0.0, 0.0), "r": 0.1})
	k.kind = keep
	var hub: Vector3 = at - d * size.z * 0.42      # 멍에의 축
	var low: float = at.y + size.y * 0.5 + 6.0
	for s in [-1.0, 1.0]:
		var arm: Vector3 = hub + u * float(s) * (size.x * 0.5 + 2.8)
		rod(arm + Vector3(0.0, -2.0, 0.0), Vector3(arm.x, low, arm.z), 1.5, NAVY * 1.7)
		k.put(Kit.S.BALL, arm + u * float(s) * 1.4, Vector3(2.7, 2.7, 2.7), Kit.M.RUBBER, {"tint": DUSK})
	rod(hub + u * (size.x * 0.5 + 2.8) + Vector3(0.0, low - hub.y, 0.0), hub - u * (size.x * 0.5 + 2.8) + Vector3(0.0, low - hub.y, 0.0), 1.5, NAVY * 1.7)
	var top := Vector3(hub.x, low, hub.z)
	var knee := Vector3(hub.x, foot - 46.0, hub.z)
	rod(top, Vector3(hub.x, foot - 74.0, hub.z), 1.7, ZINCED * 0.8, Kit.M.STEEL)
	rod(Vector3(hub.x, foot - 78.0, hub.z), Vector3(hub.x, foot - 17.0, hub.z), 2.5, NAVY * 1.7)
	rod(knee + Vector3(0.0, 4.0, 0.0), knee - Vector3(0.0, 4.0, 0.0), 4.0, NAVY * 1.4)
	for e in [Vector2(-31.0, 8.0), Vector2(29.0, 13.0), Vector2(4.0, -27.0)]:
		var leg := Vector3(hub.x + (e as Vector2).x, foot - 0.8, hub.z + (e as Vector2).y)
		rod(knee, leg, 1.7, NAVY * 1.7)
		rod(Vector3(hub.x, foot - 19.0, hub.z), knee.lerp(leg, 0.52), 1.0, NAVY * 1.5)
		k.put(Kit.S.BALL, leg, Vector3(2.6, 1.8, 2.6), Kit.M.RUBBER, {"tint": DUSK})
	p.rope(hub - d * size.z * 0.7 + Vector3(0.0, size.y * 0.3, 0.0), Vector3(hub.x + 2.0, knee.y, hub.z + 3.0), 1.1, DUSK)
	k.uncard()

# 파다 만 바위의 옆벽. 비스듬히 누운 결을 따라 켜켜이 떨어져 나가 턱이 층마다 다르게 나와 있다. x 는 바위의 평균 자리이고 방은 왼쪽에 있다.
# 옆에서 비스듬히 보는 벽이라 앞뒤로 긴 덩이는 세로줄로 눌려 커튼처럼 보인다. 그래서 누운 켜를 쌓는다. 켜가 반듯하면 돌담으로 보이므로 기울인다.
# 켜는 바닥 밑으로 내려가지 않게 끊고, 바닥에 닿는 데는 반듯한 밑단이 앞으로 나와 받는다. 이 벽을 담는 덩어리는 lip 을 끄지 않는다. 끄면 그리는 차례의 셈에서 빠져 바닥이 바위 위에 놓이고 밑동이 검게 잘린다.
func ledges(x: float, top: float, foot: float, z0: float, z1: float, tint: Color) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x, top, z0))
	var skin: Dictionary = {"b": Vector4(0.0, 0.0, 0.7, 0.9), "wear": 0.9, "r": 1.6, "takes": false}
	var y: float = top - 40.0
	while y < foot - 40.0:
		var tall: float = d.randf_range(17.0, 34.0) if d.randf() < 0.45 else d.randf_range(48.0, 96.0)
		tall = minf(tall, foot - 26.0 - y)
		var out: float = d.randf_range(-6.0, 10.0)
		k.put(Kit.S.ROCK, Vector3(x + out + 160.0, y + tall * 0.5, (z0 + z1) * 0.5), Vector3(160.0, tall * 0.5 + 5.0, (z1 - z0) * 0.5 + 8.0), Kit.M.CONCRETE,
			skin.merged({"rot": Vector3(d.randf_range(3.4, 5.6), 0.0, 0.0), "tint": tint * d.randf_range(0.78, 1.12), "a": Vector4(d.randf_range(5.0, 11.0), d.randf_range(22.0, 40.0), 0.0, 0.0), "seed": d.randi() & 1023}))
		y += tall
	var z: float = z0
	while z < z1:      # 밑단. 앞뒤로 토막마다 키가 다르다
		var long_: float = d.randf_range(54.0, 118.0)
		var high: float = d.randf_range(38.0, 58.0)
		k.put(Kit.S.ROCK, Vector3(x + 150.0 + d.randf_range(-3.0, 3.0), foot - high * 0.5, z + long_ * 0.5), Vector3(160.0, high * 0.5, long_ * 0.5 + 3.0), Kit.M.CONCRETE, skin.merged({"tint": tint * d.randf_range(0.74, 0.94), "a": Vector4(7.0, 27.0, 0.0, 0.0), "seed": d.randi() & 1023}))
		z += long_
