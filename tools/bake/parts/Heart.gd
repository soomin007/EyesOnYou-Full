extends "res://tools/bake/parts/Core.gd"

# 시설의 심장이 선 수직 갱. 막 5의 핵심 회수(core_recovery_0)가 쓴다.
#     var c: RefCounted = Heart.new(kit)
#
# 빛은 갱의 밑에서 올라온다. 그래서 배경의 물건은 모두 배가 밝고 등이 어둡다. 밟는 것만 윗선이 밝으므로 어디를 디딜지 헷갈리지 않는다.
# 갱과 심장은 둥글다. 카메라가 가로로 900px, 세로로 450px 을 오가는 방이라 둥근 몸은 모두 ring 으로 담는다. 갱의 벽은 처음부터 일곱 모로 지어서 ring 의 면과 꼭 겹친다.
# 치수의 근거(1 m 는 32px): 난간은 1.1 m, 점검구는 높이 2.2 m, 심장의 몸통은 지름 25 m, 갱은 지름 62 m 다. 핵융합로를 조립하는 구덩이가 지름 30 m 남짓이다.

const FACES: int = 7        # ring 이 반 바퀴를 나누는 면의 수

# ── 갱 ─────────────────────────────────────────────────────────

const OUT: float = 4.0       # 띠가 벽에서 나온 길이. 더 나오면 옆벽과 뒷벽이 만나는 모서리에서 띠가 어긋난다

# 갱의 벽. 앞이 트인 말굽 꼴이다. 뒤쪽 반 바퀴는 일곱 모로 꺾이고 두 옆벽은 앞으로 곧게 나온다. at 은 둥근 데의 가운데(x, z), r 은 반지름, front 는 옆벽이 나온 끝의 깊이다.
# ribs 는 벽을 두른 띠의 [윗변, 두께], rails 는 난간을 세울 띠의 윗변이다. doors 는 점검구의 [몇째 면, 면에서의 자리(-1~1), 문턱의 높이] 다.
func shaft(at: Vector2, r: float, front: float, y0: float, y1: float, ribs: Array, rails: Array, doors: Array, tone: float) -> void:
	var stone: Dictionary = skin(_dye(STONE * tone), Vector4(0.0, 0.0, 0.7, 0.5), 81)
	var band: Dictionary = skin(_dye(STONE * tone * 1.32), Vector4(0.0, 0.0, 0.5, 0.4), 83)
	var gap: Dictionary = clean(0.5)      # 띠의 위아래로 파인 틈
	k.ring(at.x, at.y, r, y0, y1, false)
	for i in FACES:
		_pane(at, r, i, -40.0, 0.0, y0, y1, Kit.M.CONCRETE, stone)
		for e in ribs:
			_pane(at, r, i, -2.0, OUT, float(e[0]), float(e[0]) + float(e[1]), Kit.M.CONCRETE, band)
			for y in [float(e[0]) - 5.0, float(e[0]) + float(e[1])]:
				_pane(at, r, i, -2.0, 1.0, float(y), float(y) + 5.0, Kit.M.PLAIN, gap)
	for y in rails:
		for i in FACES:
			_pane(at, r, i, OUT - 3.0, OUT - 1.0, float(y) - 35.0, float(y), Kit.M.PLAIN, {"shape": Kit.S.RAILING, "tint": _dye(IRON * 0.7), "wear": 0.0, "takes": false, "a": Vector4(2.0 * r * sin(PI / float(FACES) * 0.5) / 4.0, 1.9, 1.0, 4.0), "b": Vector4(0.0, 0.0, 0.0, 1.0)})
	for e in doors:
		var y: float = float(e[2])
		var side: float = float(e[1]) * r * sin(PI / float(FACES) * 0.5)
		_pane(at, r, int(e[0]), -2.0, 5.0, y - 80.0, y + 2.0, Kit.M.PAINT, iron(1.5), side, 27.0)
		_pane(at, r, int(e[0]), -2.0, 6.0, y - 72.0, y, Kit.M.PLAIN, {"tint": Color(0.004, 0.004, 0.005), "takes": false}, side, 20.0)
	k.unfold()
	wings(at, r, at.y, front, y0, y1, ribs, tone)

# 갱의 곧은 두 옆벽을 back 에서 front 까지 짓는다. 구덩이 쪽(shaft 가 부른다)과 바닥에 선 쪽을 나누어 짓고, 바닥에 선 쪽은 y1 을 바닥의 높이로 적는다.
# 한 장으로 바닥 밑까지 담으면 바닥보다 먼저 그려져서, 벽 속으로 이어진 바닥의 그림이 벽의 발치를 덮는다.
func wings(at: Vector2, r: float, back: float, front: float, y0: float, y1: float, ribs: Array, tone: float) -> void:
	var stone: Dictionary = skin(_dye(STONE * tone), Vector4(0.0, 0.0, 0.7, 0.5), 81)
	var band: Dictionary = skin(_dye(STONE * tone * 1.32), Vector4(0.0, 0.0, 0.5, 0.4), 83)
	for s in [-1.0, 1.0]:
		var x: float = at.x + r * float(s)
		if s < 0.0:
			k.fold(Vector2(x, front), Vector2(x, back), y0, y1)
		else:
			k.fold(Vector2(x, back), Vector2(x, front), y0, y1)
		k.block(Vector3(minf(x, x + 40.0 * float(s)), y0, back - 1.0), Vector3(maxf(x, x + 40.0 * float(s)), y1, front), Kit.M.CONCRETE, stone)
		for e in ribs:
			if float(e[0]) + float(e[1]) > y1:
				continue
			k.block(Vector3(minf(x - OUT * float(s), x + 2.0 * float(s)), float(e[0]), back), Vector3(maxf(x - OUT * float(s), x + 2.0 * float(s)), float(e[0]) + float(e[1]), front), Kit.M.CONCRETE, band)
			for y in [float(e[0]) - 5.0, float(e[0]) + float(e[1])]:
				k.block(Vector3(minf(x - float(s), x + 2.0 * float(s)), float(y), back), Vector3(maxf(x - float(s), x + 2.0 * float(s)), float(y) + 5.0, front), Kit.M.PLAIN, clean(0.5))
		k.unfold()

# 갱의 일곱 모 가운데 i 번째 면에 붙인 판. a 와 b 는 벽면에서 안쪽으로 잰 두 면이고(밖은 음수), side 와 half 를 적으면 면의 일부에만 놓는다.
func _pane(at: Vector2, r: float, i: int, a: float, b: float, y0: float, y1: float, mat: int, o: Dictionary, side: float = 0.0, half: float = 0.0) -> void:
	var step: float = PI / float(FACES)
	var turn: float = PI + step * (float(i) + 0.5)      # 왼쪽 끝에서 뒤를 돌아 오른쪽 끝까지
	var out := Vector3(cos(turn), 0.0, sin(turn))
	var way := Vector3(-out.z, 0.0, out.x)
	var flat: float = r * cos(step * 0.5)
	var m: Vector3 = Vector3(at.x, 0.0, at.y) + out * (flat - (a + b) * 0.5) + way * side
	var wide: float = half if half > 0.0 else r * sin(step * 0.5) + 1.0
	k.put(int(o.get("shape", Kit.S.BOX)), Vector3(m.x, (y0 + y1) * 0.5, m.z), Vector3(wide, (y1 - y0) * 0.5, (b - a) * 0.5), mat, o.merged({"quat": Basis(way, Vector3.UP, -out).get_rotation_quaternion()}))

# 이쪽으로 불룩한 반 바퀴를 연다. ring 하나로 열면 바로 앞에서 본 그림 한 장이라, 카메라가 옆에 섰을 때 바깥쪽 면이 길게 늘어난 화소로 보인다.
# 그래서 왼쪽, 가운데, 오른쪽 셋으로 나누어 저마다의 앞에서 본다. 도형은 한 번만 짓는다. 몸의 윤곽이 되는 바깥쪽은 면을 잘게 나눈다. 성기게 나누면 윤곽이
# 10px 쯤 안으로 들어가서 테의 윗면과 옆면이 어긋난다. unfold 로 닫는다.
const TURNS: Array = [[180.0, 172.0, 164.0, 155.0, 145.0, 134.0, 122.0], [122.0, 106.0, 90.0, 74.0, 58.0], [58.0, 46.0, 35.0, 25.0, 16.0, 8.0, 0.0]]

func _front(at: Vector2, r: float, y0: float, y1: float) -> void:
	var of: int = k.ring(at.x, at.y, r, y0, y1, true)
	var whole: Dictionary = k.folds[of]
	for i in TURNS.size():
		var knots: Array = []
		var sees: Array = []
		var last: float = 0.0
		for deg in TURNS[i]:
			var a: float = deg_to_rad(float(deg))
			if not knots.is_empty():      # 면이 눈 쪽을 보고 있을 때만 그린다
				var m: float = (a + last) * 0.5
				var flat: float = r * cos((a - last) * 0.5)
				sees.append([cos(m), 0.0, sin(m) * (Kit.EYE_D - at.y - flat * sin(m)) - cos(m) * (at.x + flat * cos(m))])
			knots.append([at.x + r * cos(a), at.y + r * sin(a)])
			last = a
		var part: Dictionary = whole.duplicate()
		part.merge({"knots": knots, "sees": sees, "of": of}, true)
		if i == 0:
			k.folds[of] = part
		else:
			k.folds.append(part)

# ── 심장 ────────────────────────────────────────────────────────

# 갱의 한가운데에 선 거대한 기둥. 몸통은 아무것도 없는 매끈한 판이고, 볼거리는 위아래의 두꺼운 테에 몰아 두었다. 보스가 몸통 앞에 떠 있기 때문이다.
# seams 는 용접한 이음매의 높이다. foot 은 발치의 테가 두른 [윗변, 아랫변] 이다. 몸통은 거기서 위아래 둘로 나누어 담는다.
# 하나로 담으면 몸통의 그림이 테의 윗면을 덮는다. under 는 아래 토막에서 구덩이의 가장자리 너머로 보이는 데까지의 높이다.
func trunk(at: Vector2, r: float, y0: float, y1: float, foot: Vector2, under: float, seams: Array, tone: float) -> void:
	_front(at, r, foot.y - 2.0, under)
	k.put(Kit.S.CYL, Vector3(at.x, (foot.x + y1) * 0.5, at.y), Vector3(r, (y1 - foot.x) * 0.5, r), Kit.M.PLAIN, clean(tone, {"takes": true}))
	k.unfold()
	_front(at, r, y0, foot.x)
	k.put(Kit.S.CYL, Vector3(at.x, (y0 + foot.x) * 0.5, at.y), Vector3(r, (foot.x - y0) * 0.5, r), Kit.M.PLAIN, clean(tone, {"takes": true}))
	for i in seams.size():
		var y: float = float(seams[i])
		k.put(Kit.S.CYL, Vector3(at.x, y, at.y), Vector3(r + 2.0, 3.0, r + 2.0), Kit.M.PLAIN, clean(tone * 1.5))
		if i + 1 < seams.size():      # 판과 판의 세로 이음매. 층마다 어긋난다
			for deg in [38.0 + 17.0 * float(i % 3), 71.0 + 31.0 * float(i % 2), 139.0 - 13.0 * float(i % 3)]:
				_stud(at, r - 1.0, r + 1.6, float(deg), y, float(seams[i + 1]), 2.0, Kit.M.PLAIN, clean(tone * 1.4))
		elif y < foot.x:
			_stud(at, r - 1.0, r + 1.6, 97.0, y, foot.x, 2.0, Kit.M.PLAIN, clean(tone * 1.4))
	k.unfold()

# 둥근 몸에 붙인 상자. deg 는 0 이 오른쪽, 90 이 앞, 180 이 왼쪽이다. r0 과 r1 은 가운데 축에서 잰 거리, half 는 반 너비다.
func _stud(at: Vector2, r0: float, r1: float, deg: float, y0: float, y1: float, half: float, mat: int, o: Dictionary) -> void:
	var a: float = deg_to_rad(deg)
	var out := Vector3(cos(a), 0.0, sin(a))
	var way := Vector3(-out.z, 0.0, out.x)
	var m: Vector3 = Vector3(at.x, 0.0, at.y) + out * (r0 + r1) * 0.5
	k.put(Kit.S.BOX, Vector3(m.x, (y0 + y1) * 0.5, m.z), Vector3(half, absf(y1 - y0) * 0.5, absf(r1 - r0) * 0.5), mat, o.merged({"quat": Basis(way, Vector3.UP, -out).get_rotation_quaternion()}))

# 몸통에 난 네모난 점검구. 테두리에 걸쇠가 달렸다. deg 는 방향, y0 과 y1 은 위아래, half 는 반 너비다.
func hatch(at: Vector2, r: float, deg: float, y0: float, y1: float, half: float, tone: float) -> void:
	_front(at, r + 6.0, y0 - 8.0, y1 + 8.0)
	_stud(at, r - 6.0, r + 5.0, deg, y0 - 7.0, y1 + 7.0, half + 7.0, Kit.M.PLAIN, clean(tone * 1.25, {"r": 3.0}))
	_stud(at, r - 6.0, r + 7.0, deg, y0, y1, half, Kit.M.PLAIN, clean(tone, {"r": 3.0}))
	for y in [lerpf(y0, y1, 0.2), lerpf(y0, y1, 0.8)]:
		for s in [-1.0, 1.0]:
			_stud(at, r + 4.0, r + 11.0, deg + rad_to_deg((half + 1.0) * float(s) / r), float(y) - 5.0, float(y) + 5.0, 6.0, Kit.M.PLAIN, clean(tone * 1.5))
	k.unfold()

# 몸통의 위쪽을 두른 두꺼운 테. 아래 모서리를 비스듬히 깎아서 밑에서 올라온 빛을 받는다. slope 는 깎은 높이, body 는 몸통의 반지름이다. bolts 는 앞쪽 반 바퀴의 볼트 수다.
func hoop(at: Vector2, body: float, r: float, y0: float, y1: float, slope: float, bolts: int, tone: float) -> void:
	_front(at, r, y0 - 3.0, y1 + slope + 2.0)
	k.put(Kit.S.CYL, Vector3(at.x, (y0 + y1) * 0.5, at.y), Vector3(r, (y1 - y0) * 0.5, r), Kit.M.PLAIN, clean(tone, {"takes": true, "r": 3.0}))
	k.put(Kit.S.CONE, Vector3(at.x, y1 + slope * 0.5, at.y), Vector3(r, slope * 0.5, r), Kit.M.PLAIN, clean(tone * 1.1, {"takes": true, "a": Vector4(r, body + 2.0, 0.0, 0.0)}))
	for i in bolts:
		var deg: float = 180.0 * (float(i) + 0.5) / float(bolts)
		_stud(at, r - 2.0, r + 3.0, deg, y1 - 20.0, y1 - 11.0, 4.5, Kit.M.PLAIN, clean(tone * 1.6))
	k.unfold()

# 테의 옆면만 담은 얇은 껍질. 앞쪽 반 바퀴를 6도짜리 판으로 두른다. 속이 찬 원통으로 지으면 접힌 그림에 그 윗면까지 찍혀서, 뒤에 선 몸통을 네모난 그늘로 가린다.
func _shell(at: Vector2, r: float, y0: float, y1: float, o: Dictionary) -> void:
	const PLATES: int = 30
	for i in PLATES:
		_stud(at, r - 5.0, r, 180.0 * (float(i) + 0.5) / float(PLATES), y0, y1, r * tan(PI / float(PLATES) * 0.5) + 0.3, Kit.M.PLAIN, o)

# 테의 넓은 면만 담은 얇은 원판
func _flat(at: Vector2, r: float, y: float, face: String, o: Dictionary) -> void:
	k.solid(Vector3(at.x - r, y, at.y - r), Vector3(at.x + r, y + 3.0, at.y + r), Kit.M.PLAIN, o.merged({"shape": Kit.S.CYL}), {"sides": face})

# 심장의 발치. 두꺼운 핀 사이로 속의 빛이 샌다. groups 는 틈의 묶음마다 [첫 틈의 방향(도), 틈의 수] 다. 고르게 두르면 창살이나 눈썹처럼 보이므로 묶어서 놓는다.
# 묶음 사이는 볼트로 조인 막힌 판이다.
func fins(at: Vector2, r: float, y0: float, y1: float, groups: Array, shine: float, tone: float) -> void:
	const STEP: float = 6.0       # 틈과 틈 사이의 각도
	const DEEP_IN: float = 24.0   # 핀의 깊이
	_flat(at, r, y0, "t", clean(tone, {"takes": true}))
	_front(at, r, y0 - 1.0, y1)
	var rim: Dictionary = clean(tone, {"takes": true, "r": 3.0})
	_shell(at, r - DEEP_IN, y0 + 14.0, y1 - 10.0, clean(tone * 0.5))
	_shell(at, r, y0, y0 + 26.0, rim)
	_shell(at, r, y1 - 22.0, y1, rim)
	var open: Array = []
	for g in groups:
		for i in int(g[1]):
			open.append(float(g[0]) + STEP * float(i))
	for deg in open:
		_stud(at, r - DEEP_IN - 1.0, r - DEEP_IN + 1.0, float(deg), y0 + 26.0, y1 - 22.0, 18.0, Kit.M.GLOW, {"tint": GLARE, "takes": false, "b": Vector4(shine * 0.035, 0.0, 0.0, 0.0)})
		k.kind = Kit.LENS
		_stud(at, r - DEEP_IN - 1.0, r - DEEP_IN + 3.0, float(deg), y0 + 38.0, y1 - 40.0, 3.0, Kit.M.LAMP, {"tint": GLARE, "b": Vector4(shine, 0.0, 0.0, 0.0), "r": 0.1})
		k.kind = Kit.SOLID
	for g in groups:
		for i in int(g[1]) + 1:
			_stud(at, r - DEEP_IN - 2.0, r - 1.0, float(g[0]) + STEP * (float(i) - 0.5), y0 + 24.0, y1 - 20.0, 9.0, Kit.M.PLAIN, clean(tone * 1.1, {"takes": true}))
	for i in range(-1, groups.size()):      # 막힌 판과 그 둘레의 볼트. 두 끝까지 채운다. 비워 두면 윤곽에서 테만 갈고리처럼 튀어나온다
		var a: float = float(groups[i][0]) + STEP * (float(groups[i][1]) - 0.5) + 2.0 if i >= 0 else 0.0
		var b: float = (float(groups[i + 1][0]) if i + 1 < groups.size() else 185.0) - STEP * 0.5 - 2.0
		var n: int = maxi(1, int(round((b - a) / 9.0)))
		for j in n:
			var deg: float = lerpf(a, b, (float(j) + 0.5) / float(n))
			_stud(at, r - DEEP_IN - 2.0, r - 5.0, deg, y0 + 24.0, y1 - 20.0, deg_to_rad((b - a) / float(n)) * r * 0.5 - 0.6, Kit.M.PLAIN, clean(tone * 0.92, {"takes": true}))
			for y in [y0 + 36.0, y1 - 32.0]:
				_stud(at, r - 6.0, r - 2.0, deg, float(y) - 3.4, float(y) + 3.4, 3.4, Kit.M.PLAIN, clean(tone * 1.6))
	k.unfold()

# 테 위를 도는 정비 통로의 난간. 앞쪽 반 바퀴만 짓는다. 기둥은 n 개다.
func ring_rail(at: Vector2, r: float, y: float, n: int, tone: float) -> void:
	_front(at, r, y - 38.0, y + 1.0)
	var o: Dictionary = clean(tone)
	for i in n + 1:
		var a: float = PI * float(i) / float(n)
		var p0 := Vector3(at.x + r * cos(a), y, at.y + r * sin(a))
		k.bar(Kit.S.CYL, p0, p0 - Vector3(0.0, 36.0, 0.0), 1.5, 1.5, Kit.M.PLAIN, o)
		if i == n:
			break
		var b: float = PI * float(i + 1) / float(n)
		var p1 := Vector3(at.x + r * cos(b), y, at.y + r * sin(b))
		for h in [36.0, 19.0]:
			k.bar(Kit.S.CYL, p0 - Vector3(0.0, float(h), 0.0), p1 - Vector3(0.0, float(h), 0.0), 1.5, 1.5, Kit.M.PLAIN, o)
	k.unfold()

# 심장에 꽂힌 굵은 관. 갱의 벽에서 나와 몸통으로 곧게 들어간다. deg 는 심장에서 본 방향이다. 옆벽과 비스듬히 만나므로, 벽에 붙은 둥근 판을 달아 관의 끝을 덮는다. 판이 없으면 관이 벽에 닿기 전에 끊긴 것처럼 보인다. joints 는 관을 이은 자리(0 이 몸통, 1 이 벽)다.
func artery(at: Vector2, body: float, wall: float, deg: float, y: float, r: float, joints: Array, tone: float) -> void:
	var a: float = deg_to_rad(deg)
	var dir := Vector3(cos(a), 0.0, sin(a))
	var hub := Vector3(at.x, y, at.y)
	var from: Vector3 = hub + dir * (body - 3.0)
	var to: Vector3 = hub + dir * (wall / absf(cos(a)) + r * absf(tan(a)))
	var out := Vector3(-dir.z, 0.0, dir.x) * signf(dir.x) * r * 0.5      # 보이는 배는 가운데 줄보다 앞에 있다. 그 사이에 그림의 깊이를 둔다
	var end: Vector3 = to + dir * 26.0 + out
	var tip: Vector3 = from + out
	var left: Vector3 = end if cos(a) < 0.0 else tip
	var right: Vector3 = tip if cos(a) < 0.0 else end
	k.fold(Vector2(left.x, left.z), Vector2(right.x, right.z), y - r * 1.62, y + r * 1.62)
	var paint: Dictionary = clean(tone, {"takes": true})
	k.bar(Kit.S.CYL, from, to, r, r, Kit.M.PLAIN, paint)
	var seat: float = at.x + wall * signf(dir.x)
	k.put(Kit.S.CYL, Vector3(seat - 4.0 * signf(dir.x), y, at.y + wall * tan(a) * signf(dir.x)), Vector3(r * 1.5, 8.0, r * 1.5), Kit.M.PLAIN, clean(tone * 1.15, {"takes": true, "r": 2.0, "rot": Vector3(0.0, 0.0, 90.0)}))
	for e in [0.022] + joints:
		var m: Vector3 = from.lerp(to, float(e))
		var half: float = 9.0 if float(e) > 0.03 and float(e) < 0.97 else 6.0
		k.bar(Kit.S.CYL, m - dir * half, m + dir * half, r * 1.26, r * 1.26, Kit.M.PLAIN, clean(tone * 1.15, {"takes": true}))
	k.unfold()

# 몸통을 타고 오르는 가는 관 한 묶음. 발치의 테에서 나와 위의 테로 들어간다. degs 는 관마다의 방향이다.
func risers(at: Vector2, r: float, degs: Array, y0: float, y1: float, thick: float, clamps: Array, tone: float) -> void:
	_front(at, r + thick * 2.0, y0, y1)
	for deg in degs:
		var a: float = deg_to_rad(float(deg))
		var x: float = at.x + (r + thick * 1.6) * cos(a)
		var z: float = at.y + (r + thick * 1.6) * sin(a)
		k.bar(Kit.S.CYL, Vector3(x, y0, z), Vector3(x, y1, z), thick, thick, Kit.M.PLAIN, clean(tone))
	var mid: float = (float(degs[0]) + float(degs[-1])) * 0.5
	var half: float = absf(deg_to_rad(float(degs[-1]) - float(degs[0]))) * r * 0.5 + thick * 2.4
	for y in clamps:
		_stud(at, r - 1.0, r + thick * 2.9, mid, float(y) - 5.0, float(y) + 5.0, half, Kit.M.PLAIN, clean(tone * 1.25))
	k.unfold()

# ── 발판과 받침 ───────────────────────────────────────────────────────

# 두께 24 의 발판. 싸움의 마지막 고비에 게임이 발판 하나를 지우는데(P3ErasedPlatform), 그때 덮는 네모가 이 앞띠와 꼭 맞는다. 윗면은 얕고 어두워서 지워진 뒤에 남아도 디딜 데로 보이지 않는다.
func plank(x0: float, x1: float, y: float, z0: float, ribs: Array, tone: float) -> void:
	const THICK: float = 24.0
	k.mass(Vector3(x0, y, z0), Vector3(x1, y + THICK, 6.4), {"sides": "tlr"})
	k.block(Vector3(x0, y, z0), Vector3(x1, y + 4.0, 5.4), Kit.M.PAINT, iron(tone, {"takes": true, "wear": 0.5}))
	k.block(Vector3(x0 + 0.5, y + 3.5, z0), Vector3(x1 - 0.5, y + THICK - 1.0, 1.0), Kit.M.PLAIN, clean(tone * 2.5))
	k.block(Vector3(x0, y + THICK - 5.0, z0), Vector3(x1, y + THICK, 5.0), Kit.M.PAINT, iron(tone * 2.8))
	for x in [x0 + 2.0, x1 - 2.0] + ribs:
		k.block(Vector3(float(x) - 2.0, y + 3.5, 0.0), Vector3(float(x) + 2.0, y + THICK - 4.0, 4.4), Kit.M.PAINT, iron(tone * 2.8))
	lip(x0, x1, y, 3.8, 6.4)
	k.close()

# 벽에서 뻗은 한쪽 보. 벽 쪽이 두껍고 끝으로 갈수록 얇다. a 는 벽의 x, b 는 끝의 x, y 는 윗변, root 와 tip 은 두 끝의 높이다. bare 는 벽에서 발판이 시작하는 데까지의 x 다. 그 사이는 윗면이 드러난다.
func cantilever(a: float, b: float, bare: float, y: float, root: float, tip: float, z0: float, z1: float, tone: float) -> void:
	const CUTS: int = 9
	k.card(z1)
	for i in CUTS:
		var x0: float = lerpf(a, b, float(i) / float(CUTS))
		var x1: float = lerpf(a, b, float(i + 1) / float(CUTS))
		var high: float = lerpf(root, tip, (float(i) + 0.5) / float(CUTS))
		k.block(Vector3(minf(x0, x1) - 0.4, y, z0 + 8.0), Vector3(maxf(x0, x1) + 0.4, y + high, z1 - 7.0), Kit.M.PLAIN, clean(tone))
	for u in [0.24, 0.52, 0.80]:      # 배가 우그러지지 않게 세운 살
		var x: float = lerpf(a, b, float(u))
		k.block(Vector3(x - 2.4, y, z0 + 4.0), Vector3(x + 2.4, y + lerpf(root, tip, float(u)), z1 - 2.0), Kit.M.PLAIN, clean(tone * 1.2))
	k.block(Vector3(minf(bare, b), y, z0), Vector3(maxf(bare, b), y + 8.0, z1), Kit.M.PLAIN, clean(tone * 1.2))
	k.bar(Kit.S.BOX, Vector3(a, y + root, (z0 + z1) * 0.5), Vector3(b, y + tip, (z0 + z1) * 0.5), 8.0, (z1 - z0) * 0.5, Kit.M.PLAIN, clean(tone * 1.3))
	k.uncard()
	var s: float = signf(b - a)
	k.solid(Vector3(minf(a, bare), y, z0), Vector3(maxf(a, bare), y + 8.0, z1), Kit.M.PLAIN, clean(tone * 1.2), {"sides": "t"})
	k.solid(Vector3(minf(b, b + 6.0 * s), y, z0), Vector3(maxf(b, b + 6.0 * s), y + tip + 9.0, z1), Kit.M.PLAIN, clean(tone * 1.3), {"sides": "r" if s > 0.0 else "l"})      # 끝을 막은 판

# 천장에서 내려온 줄 네 가닥. 발판의 네 귀를 문다. y 는 발판의 윗면, top 은 줄이 닿는 천장이다.
func slings(x0: float, x1: float, y: float, top: float, z0: float, z1: float, tone: float) -> void:
	for x in [x0, x1]:
		for z in [z0, z1]:
			k.card(float(z))
			k.bar(Kit.S.CYL, Vector3(float(x), top, float(z)), Vector3(float(x), y - 40.0, float(z)), 1.5, 1.5, Kit.M.PLAIN, clean(tone))
			k.bar(Kit.S.CYL, Vector3(float(x), y - 42.0, float(z)), Vector3(float(x), y + 4.0, float(z)), 2.8, 2.8, Kit.M.PLAIN, clean(tone * 1.2))
			k.put(Kit.S.BOX, Vector3(float(x), y - 41.0, float(z)), Vector3(4.2, 5.0, 4.2), Kit.M.PLAIN, clean(tone * 1.2))
			k.uncard()

# 바닥에 선 제어함. 앞면에 문 셋과 숨구멍이 있다. 그 위에 발판이 얹힌다.
func cabinet(x0: float, x1: float, y: float, foot: float, z0: float, z1: float, tone: float) -> void:
	k.mass(Vector3(x0, y, z0), Vector3(x1, foot, z1), {"sides": "tlr"})      # 윗면을 빼면 그 몫이 앞면의 그림에 섞여, 높은 데서 볼 때 위에 얹힌 발판의 윗선을 가린다
	k.block(Vector3(x0, y, z0), Vector3(x1, foot - 9.0, z1 - 4.0), Kit.M.PLAIN, clean(tone * 0.8))
	k.block(Vector3(x0 - 3.0, foot - 10.0, z0), Vector3(x1 + 3.0, foot, z1), Kit.M.PLAIN, clean(tone * 0.6))
	var wide: float = (x1 - x0) / 3.0
	for i in 3:
		var a: float = x0 + wide * float(i)
		k.block(Vector3(a + 2.0, y + 5.0, z1 - 6.0), Vector3(a + wide - 2.0, foot - 14.0, z1 - 1.0), Kit.M.PLAIN, clean(tone, {"r": 1.6}))
		k.block(Vector3(a + wide - 11.0, y + 66.0, z1 - 2.0), Vector3(a + wide - 8.0, y + 86.0, z1 + 0.6), Kit.M.PLAIN, clean(tone * 2.0))
		if i != 1:
			for j in 4:
				k.block(Vector3(a + 11.0, foot - 32.0 - 7.0 * float(j), z1 - 2.0), Vector3(a + wide - 11.0, foot - 29.0 - 7.0 * float(j), z1 - 0.6), Kit.M.PLAIN, clean(tone * 0.35))
	for e in [[x0 - 1.6, x0 + 1.0], [x1 - 1.0, x1 + 1.6]]:      # 옆판. 두 장이고 아래에 숨구멍이 있다
		var mid: float = lerpf(z0, z1, 0.54)
		for q in [[z0 + 5.0, mid - 1.5], [mid + 1.5, z1 - 7.0]]:
			k.block(Vector3(float(e[0]), y + 9.0, float(q[0])), Vector3(float(e[1]), foot - 15.0, float(q[1])), Kit.M.PLAIN, clean(tone * 0.9, {"r": 1.2}))
		for j in 5:
			k.block(Vector3(float(e[0]) - 0.6, foot - 38.0 - 8.0 * float(j), mid + 9.0), Vector3(float(e[1]) + 0.6, foot - 34.6 - 8.0 * float(j), z1 - 15.0), Kit.M.PLAIN, clean(tone * 0.3))
	k.close()

# 아래층에서 올라온 승강기 탑. 발치의 두 짝 문은 닫혀 있다. y 는 꼭대기의 발판에 닿는 높이다.
func lift(x: float, half: float, y: float, foot: float, z0: float, z1: float, bands: Array, tone: float) -> void:
	const DOOR := Vector2(31.0, 86.0)      # 문의 반 너비와 높이
	k.mass(Vector3(x - half, y, z0), Vector3(x + half, foot, z1), {"sides": "tlr"})
	for e in [[x - half, x - DOOR.x, y, foot], [x + DOOR.x, x + half, y, foot], [x - DOOR.x - 0.5, x + DOOR.x + 0.5, y, foot - DOOR.y]]:
		k.block(Vector3(float(e[0]), float(e[2]), z0), Vector3(float(e[1]), float(e[3]), z1), Kit.M.PLAIN, clean(tone, {"takes": true}))
	k.block(Vector3(x - DOOR.x, foot - DOOR.y, z0), Vector3(x - 0.8, foot, z1 - 9.0), Kit.M.PLAIN, clean(tone * 0.72, {"r": 1.0}))
	k.block(Vector3(x + 0.8, foot - DOOR.y, z0), Vector3(x + DOOR.x, foot, z1 - 9.0), Kit.M.PLAIN, clean(tone * 0.72, {"r": 1.0}))
	k.block(Vector3(x - 3.0, foot - DOOR.y, z0), Vector3(x + 3.0, foot, z1 - 13.0), Kit.M.PLAIN, clean(tone * 0.2))      # 두 짝 사이의 틈을 뒤에서 막는다
	for s in [-1.0, 1.0]:      # 모서리의 앵글과 문틀
		k.block(Vector3(minf(x + half * float(s), x + (half - 9.0) * float(s)), y, z1 - 3.0), Vector3(maxf(x + half * float(s), x + (half - 9.0) * float(s)), foot, z1 + 2.0), Kit.M.PLAIN, clean(tone * 1.3))
		k.block(Vector3(minf(x + DOOR.x * float(s), x + (DOOR.x + 6.0) * float(s)), foot - DOOR.y - 6.0, z1 - 3.0), Vector3(maxf(x + DOOR.x * float(s), x + (DOOR.x + 6.0) * float(s)), foot, z1 + 2.0), Kit.M.PLAIN, clean(tone * 1.5))
	k.block(Vector3(x - DOOR.x - 6.0, foot - DOOR.y - 6.0, z1 - 3.0), Vector3(x + DOOR.x + 6.0, foot - DOOR.y, z1 + 2.0), Kit.M.PLAIN, clean(tone * 1.5))
	for e in bands:
		k.block(Vector3(x - half, float(e), z0), Vector3(x + half, float(e) + 7.0, z1 + 2.0), Kit.M.PLAIN, clean(tone * 1.3))
	k.close()
