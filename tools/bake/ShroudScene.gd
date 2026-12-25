extends "res://tools/bake/HoodScene.gd"

# 최종 보스가 첫째 장과 둘째 장에 뒤집어쓴 큰 두건. 버려진 천을 겹겹이 껴입고 검은 케이블로 꿰매고 묶은 것이다. tools/bake/shroud.py 가 굽는다.
# 옛 VEIL 의 두건(HoodScene)과 같은 굵기의 실로 짠다. 다른 점은 한 장이 아니라는 것이다. 겉의 천은 다섯 폭이고 그 속에 한 겹이 더 있으며,
# 얼굴이 열린 자리에 테두리 셋이 차례로 물러나 있다. 폭마다 겉면을 따로 펼쳐 구우므로, 게임에서 솔기가 터지고 폭이 저마다 벌어지고 흘러내린다.
#
# 자리는 게임의 px 로 적고(머리의 한가운데가 원점) 장면에 놓을 때만 U 를 곱한다. 옆모습은 게임의 맞는 몸(FinalHead 의 다각형)을 따른다.
# 각은 앞에서 재고(라디안) 오른쪽이 양수다.

const U: float = 10.0 / 3.0
# 높이마다의 반너비. 정수리는 다발이 꽂힌 자리이고, 86 은 케이블로 조인 목이다. 그 아래는 늘어진 자락이고, 발판에 놓이면 게임이 바닥에 펼친다
const SHAPE: Array[Vector2] = [
	Vector2(-130.0, 11.0), Vector2(-120.0, 14.0), Vector2(-112.0, 23.0), Vector2(-104.0, 38.0), Vector2(-96.0, 53.0), Vector2(-80.0, 72.0), Vector2(-58.0, 88.0), Vector2(-30.0, 97.0),
	Vector2(0.0, 99.0), Vector2(30.0, 97.0), Vector2(54.0, 90.0), Vector2(70.0, 78.0), Vector2(80.0, 67.0), Vector2(88.0, 62.0), Vector2(98.0, 66.0), Vector2(114.0, 77.0), Vector2(140.0, 86.0), Vector2(190.0, 94.0),
]
const FLAT: float = 0.92                  # 앞뒤는 옆보다 조금 납작하다

# 얼굴이 열린 자리. 겉의 천, 속의 천, 가장 속의 테두리의 차례다. [가운데 x, 가운데 y, 반너비, 위로 반높이, 아래로 반높이, 앞으로 나온 만큼]
const PORTS: Array[Array] = [
	[0.0, 8.0, 53.0, 70.0, 64.0, 13.0],
	[-1.0, 8.0, 46.0, 61.0, 56.0, 3.0],
	[0.5, 8.0, 39.5, 54.0, 50.0, -14.0],
]
const GLOW_L := Vector3(-19.0, 3.0, 46.0)
const GLOW_R := Vector3(20.0, 6.0, 46.0)

# 겉의 폭과 속의 천. up 은 겹의 높이(px), tone 은 밝기, end 는 아래 끝, torn 은 아래 끝이 찢긴 길이다. 앞의 것이 밑에 깔린다
enum { BACK_L, BACK_R, IN_L, IN_R, SIDE_R, SIDE_L, BROW }
const PIECES: Array[Dictionary] = [
	{"up": 1.0, "tone": 0.92, "top": -118.0, "end": 150.0, "torn": 34.0},
	{"up": 1.0, "tone": 0.90, "top": -118.0, "end": 144.0, "torn": 34.0},
	{"up": -8.0, "tone": 0.86, "top": -100.0, "end": 100.0, "torn": 6.0},
	{"up": -8.0, "tone": 0.84, "top": -100.0, "end": 100.0, "torn": 6.0},
	{"up": 4.0, "tone": 0.97, "top": -114.0, "end": 150.0, "torn": 40.0},
	{"up": 7.0, "tone": 1.0, "top": -114.0, "end": 158.0, "torn": 40.0},
	{"up": 13.0, "tone": 1.03, "top": -124.0, "end": 0.0, "torn": 7.0},
]
# 검은 실로 기워 붙인 조각. [각, 높이, 너비, 높이(px), 기운 각(도), 겹의 높이, 밝기]
const PATCHES: Array[Array] = [
	[-1.16, 20.0, 40.0, 62.0, 9.0, 12.0, 0.84],
	[0.62, -78.0, 44.0, 30.0, -18.0, 20.0, 0.86],
]
# 천의 등성이. [각, 아래로 100px 내려가며 기우는 각, 높이(px), 너비(라디안), 시작, 끝]
const RIDGES: Array[Array] = [
	[-2.35, 0.10, 6.0, 0.17, -118.0, 60.0], [-1.86, -0.10, 8.0, 0.16, -118.0, 66.0], [-1.42, 0.16, 9.0, 0.15, -118.0, 40.0], [-1.02, -0.12, 9.0, 0.12, -118.0, 74.0],
	[-0.56, -0.30, 9.0, 0.11, -122.0, -30.0], [-0.20, -0.12, 6.0, 0.08, -122.0, -46.0], [0.12, 0.20, 7.0, 0.08, -122.0, -40.0], [0.46, 0.34, 9.0, 0.11, -122.0, -30.0],
	[0.98, 0.14, 9.0, 0.13, -118.0, 70.0], [1.38, -0.16, 9.0, 0.15, -118.0, 44.0], [1.84, 0.12, 8.0, 0.17, -118.0, 66.0], [2.40, -0.10, 6.0, 0.17, -118.0, 60.0],
	# 목의 매듭에서 위로 뻗은 주름
	[-1.62, 0.30, 7.0, 0.10, 10.0, 88.0], [-1.24, 0.24, 8.0, 0.09, -6.0, 88.0], [-0.86, 0.16, 7.0, 0.08, 20.0, 88.0], [0.80, -0.16, 7.0, 0.08, 16.0, 88.0], [1.16, -0.24, 8.0, 0.09, -8.0, 88.0], [1.60, -0.30, 7.0, 0.10, 12.0, 88.0],
]
const GAP: float = 1.36                   # 올 사이의 간격(px)
const STEP: float = 4.2                   # 올 한 마디의 길이(px)

var solo: int = 0                         # 0 이 아니면 그 번호의 폭 하나만 짓는다(1 부터). 벌어지고 떨어진 폭이 밝은 데로 나왔을 때의 빛을 굽는다

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	eye = Vector2.ZERO
	s = Night.new(kit, 600.0 + eye.y - Kit.REST.y)
	land = 900.0
	who = 0
	for i in _count():
		if solo == 0 or solo == i + 1:
			_as("p%d" % i, _sew.bind(i))
	_as("stitch", _stitches)
	if solo == 0:
		_as("ring", _inner)
		_as("tie0", _wound.bind(0))
		_as("tie1", _wound.bind(1))
		_as("drip", _drip)
		_as("tress", _tress)
		_as("void", _gloom)
	var far: float = 1.75                       # 옛 두건보다 큰 만큼 빛을 멀리 둔다
	_spotlight(_swung(Vector3(1250.0, -1050.0, -760.0) * far), _swung(Vector3(150.0, -100.0, 0.0)), 130.0 * far, 7.0, Color(0.82, 0.86, 1.0), Vector2(18.0, 30.0))
	_spotlight(_swung(Vector3(-1150.0, -1250.0, -800.0) * far), _swung(Vector3(-150.0, -150.0, 0.0)), 130.0 * far, 5.0, Color(0.82, 0.86, 1.0), Vector2(18.0, 30.0))
	_spotlight(_swung(Vector3(-1500.0, -1240.0, 480.0) * far), _swung(Vector3(0.0, 0.0, 90.0)), 150.0 * far, 2.5, Color(0.92, 0.93, 1.0), Vector2(16.0, 28.0))
	_soft(_swung(Vector3(-200.0, -1300.0, 1100.0) * far), Vector3.ZERO, 560.0 * far, 0.19, Color(0.66, 0.66, 0.86), G.SKY)
	_soft(_swung(Vector3(1300.0, 200.0, 1100.0) * far), Vector3(0.0, 60.0, 0.0), 620.0 * far, 0.17, Color(0.62, 0.64, 0.86), G.SKY)
	# 두 눈이 속에서 던지는 빛. 게임에서 눈이 밝은 만큼 더한다. 다발의 속에도 하나 두어, 케이블을 타고 가는 빛이 틈으로 샌다
	k.ball_light(GLOW_L * U, 26.0, PURPLE, 230.0, G.EYE)
	k.ball_light(GLOW_R * U, 26.0, PURPLE, 230.0, G.EYE2)
	for i in 5:
		k.ball_light(Vector3(0.0, -140.0 - 36.0 * float(i), -9.0) * U, 8.0, PURPLE, 26.0, G.EYE)
	_pose(Vector3(0.0, 5000.0, -3000.0), 200.0, 0.0, STAND)

# ── 겉면 ──────────────────────────────────────────────────

static func _half(y: float) -> float:
	for i in range(1, SHAPE.size()):
		if y <= SHAPE[i].x or i == SHAPE.size() - 1:
			var a: Vector2 = SHAPE[i - 1]
			var b: Vector2 = SHAPE[i]
			return lerpf(a.y, b.y, clampf((y - a.x) / (b.x - a.x), 0.0, 1.0))
	return 0.0

static func _smooth_half(y: float) -> float:
	return (_half(y - 9.0) + _half(y + 9.0)) * 0.2 + (_half(y - 4.0) + _half(y + 4.0)) * 0.2 + _half(y) * 0.2

# 천의 큰 주름(px). 등성이는 좁고 골은 넓다
static func _folds(a: float, y: float) -> float:
	var d: float = 0.0
	for e in RIDGES:
		var at_: float = float(e[0]) + float(e[1]) * (y - float(e[4])) * 0.01
		var x: float = absf(wrapf(a - at_, -PI, PI)) / (float(e[3]) * (0.75 + 0.55 * clampf((y - float(e[4])) / 150.0, 0.0, 1.0)))
		if x > 4.0:
			continue
		var on: float = smoothstep(float(e[4]), float(e[4]) + 26.0, y) * (1.0 - smoothstep(float(e[5]) - 34.0, float(e[5]), y))
		d += float(e[2]) * on * exp(-1.25 * x * x / (0.35 + x))
	d *= 1.35
	d -= 4.0 * smoothstep(-110.0, -90.0, y) * (1.0 - smoothstep(60.0, 84.0, y))
	# 조인 데로 모여드는 잔주름
	d += 3.0 * exp(-pow((y + 100.0) / 22.0, 2.0)) * cos(17.0 * a + 1.5 * sin(3.0 * a + 0.5)) + 3.0 * exp(-pow((y - 80.0) / 20.0, 2.0)) * cos(19.0 * a + 1.7 * sin(2.0 * a + 2.0))
	# 자락은 조인 데서 퍼져 나가며 깊게 주름진다
	var low: float = smoothstep(86.0, 124.0, y)
	d += low * (5.6 * cos(9.0 * a + 1.1 * sin(2.3 * a + 0.6)) + 2.4 * cos(21.0 * a + 2.0))
	# 무거운 천이 허리에서 느슨하게 처진다
	d += 3.6 * sin(y * 0.052 + 2.2 * sin(1.3 * a + 0.4)) * smoothstep(-70.0, -20.0, y) * (1.0 - smoothstep(56.0, 80.0, y))
	return d

# 얼굴이 열린 반너비(px). side 는 -1 이 왼쪽이다. 열리지 않은 높이에서는 0 이다
static func _port_w(i: int, y: float) -> float:
	var e: Array = PORTS[i]
	var v: float = (y - float(e[1])) / (float(e[3]) if y < float(e[1]) else float(e[4]))
	if absf(v) >= 1.0:
		return 0.0
	return float(e[2]) * pow(1.0 - pow(absf(v), 2.0 if v < 0.0 else 1.9), 1.0 / (1.8 if v < 0.0 else 1.25))      # 아래는 옷깃처럼 여며져 뾰족하다

static func _port_a(i: int, y: float, side_: float) -> float:
	var w: float = _port_w(i, y)
	return asin(clampf((w * side_ + float(PORTS[i][0])) / (_half(y) + 6.0), -0.96, 0.96)) if w > 0.0 else 0.0

# 이마를 덮은 폭의 아래 끝. 타는 눈(왼쪽)의 위는 들려 있고 꺼진 눈(오른쪽)의 위로 처졌다
static func _brow_end(a: float) -> float:
	var x: float = 96.0 * sin(clampf(a, -1.4, 1.4))
	return -45.0 + 24.0 * exp(-pow((x - 30.0) / 30.0, 2.0)) + 26.0 * smoothstep(46.0, 86.0, absf(x)) + 1.6 * sin(x * 0.11 + 1.0)

# 겉면의 한 점(px)
static func _hull(a: float, y: float, up: float) -> Vector3:
	var r: float = _smooth_half(y) - 8.0 + up + _folds(a, y)
	var fore: float = 0.0
	if y > -70.0 and y < 84.0:                   # 얼굴의 가장자리는 앞으로 말려 나와 있다
		var gap: float = (absf(a) - 0.58) / 0.30
		fore = float(PORTS[0][5]) * exp(-gap * gap) * smoothstep(-70.0, -44.0, y) * (1.0 - smoothstep(58.0, 84.0, y))
	return Vector3(r * sin(a), y, r * FLAT * cos(a) + fore)

func _count() -> int:
	return PIECES.size() + PATCHES.size()

# 폭의 왼쪽 끝과 오른쪽 끝의 각
static func _span(i: int, y: float) -> Vector2:
	var low: float = smoothstep(62.0, 80.0, y)
	var high: float = 1.0 - smoothstep(-66.0, -50.0, y)
	match i:
		BACK_L:
			return Vector2(-2.62, -1.24)
		BACK_R:
			return Vector2(1.24, 2.62)
		IN_L:
			return Vector2(-2.10, lerpf(lerpf(_port_a(1, y, -1.0), 0.05, smoothstep(58.0, 68.0, y)), -0.02, 1.0 - smoothstep(-58.0, -48.0, y)))
		IN_R:
			return Vector2(lerpf(lerpf(_port_a(1, y, 1.0), -0.05, smoothstep(58.0, 68.0, y)), 0.02, 1.0 - smoothstep(-58.0, -48.0, y)), 2.10)
		SIDE_R:
			return Vector2(lerpf(lerpf(_port_a(0, y, 1.0), -0.16, low), 0.34, high), 1.52)
		SIDE_L:
			return Vector2(-1.52, lerpf(lerpf(_port_a(0, y, -1.0), 0.20 + 0.10 * smoothstep(90.0, 150.0, y), low), -0.34, high))
	return Vector2(-1.06, 1.06)

# 폭이나 조각의 한 점. u 는 가로 자리(0~1), v 는 위에서 아래(0~1). 조금 넘겨도 된다. rise 는 겉으로 더 띄우는 만큼(px)
func _on(i: int, u: float, v: float, rise: float = 0.0) -> Vector3:
	if i >= PIECES.size():
		var e: Array = PATCHES[i - PIECES.size()]
		var q := Vector2((u - 0.5) * float(e[2]), (v - 0.5) * float(e[3])).rotated(deg_to_rad(float(e[4])))
		var y: float = float(e[1]) + q.y
		return _hull(float(e[0]) + q.x / maxf(_half(y), 40.0), y, float(e[5]) + 1.4 * sin(u * 5.0 + v * 7.0 + float(i)) + rise)
	var e: Dictionary = PIECES[i]
	if i == BROW:
		var a: float = lerpf(-1.06, 1.06, u)
		var low: float = _brow_end(a)
		var y: float = lerpf(float(e["top"]), low, v)
		var lip: float = 9.0 * smoothstep(0.55, 1.0, v) * (1.0 - smoothstep(0.75, 1.05, absf(a)))      # 처마처럼 앞으로 나온다
		return _hull(a * lerpf(0.86, 1.0, v), y, float(e["up"]) + lip + rise + 1.2 * sin(u * 8.0 + v * 3.0))
	var y: float = lerpf(float(e["top"]), float(e["end"]), v)
	var s_: Vector2 = _span(i, clampf(y, -128.0, 200.0))
	var lift: float = 2.4 * smoothstep(0.94, 1.0, u if i in [SIDE_L, IN_L, BACK_L] else 1.0 - u) if i != BACK_L and i != BACK_R else 0.0
	return _hull(lerpf(s_.x, s_.y, u), y, float(e["up"]) + lift + rise + 1.0 * sin(u * 7.0 + float(i) * 1.7 + v * 6.0))

# 아래 끝. 폭이 제각각인 조각으로 찢겨 있다. 돌려주는 값은 v 의 끝이다
func _frayed(i: int, u: float) -> float:
	if i >= PIECES.size():
		return 1.0 + 0.010 * sin(u * 31.0 + float(i))
	var e: Dictionary = PIECES[i]
	var long: float = float(e["end"]) - float(e["top"]) if i != BROW else 80.0
	var x: float = u * _across(i) / (17.0 if i != BROW else 23.0) + 0.9 * sin(u * 5.0 + float(i) * 2.3)
	var cell: float = floorf(x)
	var f: float = 2.0 * (x - cell) - 1.0
	var off: float = (_chance(cell * 1.7 + float(i) * 5.3) - 0.5) - 0.22 * pow(absf(f), 5.0) + 0.24 * (_chance(cell + float(i) * 3.1) - 0.5) * f
	return 1.0 + float(e["torn"]) * off / long

var _wide_of: Dictionary = {}
var _tall_of: Dictionary = {}

# 폭의 너비와 높이(px). 가장 넓은 높이에서 잰다
func _across(i: int) -> float:
	if not _wide_of.has(i):
		var most: float = 0.0
		for v: float in [0.3, 0.45, 0.6, 0.9]:
			var d: float = 0.0
			for q in 24:
				d += _on(i, float(q) / 24.0, v).distance_to(_on(i, float(q + 1) / 24.0, v))
			most = maxf(most, d)
		_wide_of[i] = most
	return _wide_of[i]

func _tall(i: int) -> float:
	if not _tall_of.has(i):
		var d: float = 0.0
		for q in 24:
			d += _on(i, 0.5, float(q) / 24.0).distance_to(_on(i, 0.5, float(q + 1) / 24.0))
		_tall_of[i] = d
	return _tall_of[i]

func _tone(i: int) -> float:
	return float(PATCHES[i - PIECES.size()][6]) if i >= PIECES.size() else float(PIECES[i]["tone"])

# 뜯긴 자리. [폭, u, v, 반너비, 반높이]
const RIPS: Array[Array] = [[SIDE_L, 0.30, 0.52, 0.050, 0.030], [SIDE_R, 0.66, 0.36, 0.085, 0.034], [SIDE_L, 0.62, 0.88, 0.045, 0.060], [BROW, 0.24, 0.42, 0.040, 0.060], [IN_R, 0.80, 0.50, 0.10, 0.06]]

func _ripped(i: int, u: float, v: float, rough: float) -> bool:
	for e in RIPS:
		if int(e[0]) == i and Vector2((u - float(e[1])) / float(e[3]), (v - float(e[2])) / float(e[4])).length() < rough:
			return true
	return false

# ── 짓기 ──────────────────────────────────────────────────

# 폭 하나를 짠다. 올은 굵기가 간격보다 커서 서로 파묻히고, 하나 걸러 하나는 조금 들어가 있다. 기운 조각은 올이 가로로 간다
func _sew(i: int) -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(4.0 + float(i), 7.0, 21.0))
	var patch: bool = i >= PIECES.size()
	var wide: float = _across(i)
	var tall: float = _tall(i)
	var many: int = roundi((tall if patch else wide) / GAP)
	var steps: int = roundi((wide if patch else tall) / STEP)
	for j in many + 1:
		var c: float = float(j) / float(many)
		var under: bool = j % 2 != 0
		var pale: float = d.randf_range(0.965, 1.035) * _tone(i)
		var own: float = d.randf() * TAU
		var rough: float = 1.0 + d.randf_range(-0.16, 0.16)
		var over: float = d.randf_range(0.0, 0.05) if d.randf() < 0.25 else 0.0      # 드문드문 끝에서 풀려 나온 올
		var pts := PackedVector3Array()
		var wides := PackedFloat32Array()
		for q in steps + 1:
			var t: float = float(q) / float(steps)
			var u: float = lerpf(-0.004, 1.004, t) if patch else c + 0.0022 * sin(t * 7.0 + own)
			var v: float = c if patch else t * 1.15
			if not patch and v > _frayed(i, clampf(u, 0.0, 1.0)) + over * 0.6:
				break
			if not patch and _ripped(i, u, v, rough):
				_thread(pts, wides, pale, c, i)
				pts = PackedVector3Array()
				wides = PackedFloat32Array()
				continue
			var gap: float = GAP if patch else _gap_at(i, v, many)
			var edge: float = minf(minf(u, 1.0 - u) * wide, minf(v, 1.1 - v) * tall)
			var fat: float = clampf(gap, 0.8, 3.2) * (1.02 if not under else 0.94) * lerpf(0.72, 1.0, clampf(edge / 6.0, 0.0, 1.0))
			pts.append(_on(i, u, v, -fat * 0.86 - (0.14 if under else 0.0)) * U)
			wides.append(fat * U)
		_thread(pts, wides, pale, c, i)
	_bound(i, wide, tall, d)

# 그 높이에서 올과 올이 떨어진 거리(px)
func _gap_at(i: int, v: float, many: int) -> float:
	return _on(i, 0.45, v).distance_to(_on(i, 0.55, v)) * 10.0 / float(many)

func _thread(pts: PackedVector3Array, wides: PackedFloat32Array, pale: float, c: float, i: int) -> void:
	if pts.size() > 1:
		_rope(pts, wides, pale, c * 1.6 + float(i) * 0.7)

# 말아 기운 가장자리. 겹의 두께가 여기서 보인다. 조각천은 네 변을 검은 실로 기웠다
func _bound(i: int, wide: float, tall: float, d: RandomNumberGenerator) -> void:
	var patch: bool = i >= PIECES.size()
	var sides: Array = [0, 1, 2, 3] if patch else [3, 0, 1] if i == BROW else [1] if i in [SIDE_L, IN_L] else [0] if i in [SIDE_R, IN_R] else []
	for e in sides:
		var long: float = tall if int(e) < 2 else wide
		var steps: int = roundi(long / 3.0)
		for roll in (1 if patch else 3):                     # 말린 단은 올 세 가닥이 나란하다
			var pts := PackedVector3Array()
			var wides := PackedFloat32Array()
			var fat: float = 1.9 if not patch else 1.7
			var in_: float = float(roll) * 2.5
			for q in steps + 1:
				var t: float = float(q) / float(steps)
				var u: float = (in_ / wide if int(e) == 0 else 1.0 - in_ / wide) if int(e) < 2 else t
				var v: float = t * (_frayed(i, u) - 0.01) if int(e) < 2 else (0.0 if int(e) == 2 else (1.0 if patch else _frayed(i, t))) - in_ / tall
				pts.append(_on(i, u, v, 1.5 - absf(float(roll) - 1.0) * 1.1) * U)
				wides.append(fat * U)
			_thread(pts, wides, _tone(i) * 1.05, 0.3 + 0.1 * float(roll), i)
		if not patch:
			continue
		var n: int = roundi(long / 9.0)
		for q in n:
			var t: float = (float(q) + d.randf_range(0.30, 0.70)) / float(n)
			var way: float = d.randf_range(-2.4, 2.4)
			var pts := PackedVector3Array()
			for w in 5:
				var f: float = lerpf(-4.6, 4.6, float(w) / 4.0)
				var out_: float = f if int(e) % 2 == 1 else -f
				var u: float = float(e) + out_ / wide if int(e) < 2 else t + way * f / 4.6 / wide
				var v: float = t + way * f / 4.6 / tall if int(e) < 2 else float(int(e) - 2) + out_ / tall
				pts.append(_on(i, u, v, 2.6 * (1.0 - pow(absf(f) / 4.6, 2.0)) - (3.4 if out_ > 3.0 else 0.4)) * U)
			_black_line(pts, 0.75)

func _black_line(pts: PackedVector3Array, fat: float) -> void:
	for q in range(1, pts.size()):
		k.bar(Kit.S.CYL, pts[q - 1], pts[q], fat * U, fat * U, Kit.M.PLAIN, {"tint": RUBBER, "b": Vector4(0.0, 0.42, 0.0, 0.0)})
		k.put(Kit.S.BALL, pts[q], Vector3.ONE * fat * U, Kit.M.PLAIN, {"tint": RUBBER, "b": Vector4(0.0, 0.42, 0.0, 0.0)})

const RUBBER := Color(0.026, 0.027, 0.032)

# 폭과 폭을 꿰맨 검은 케이블. 이마의 두 옆과 턱 아래의 솔기에 있다. 두 폭의 그림에 반씩 담기므로, 솔기가 터지면 끊긴 실밥으로 남는다
func _stitches() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(31.0, 5.0, 8.0))
	for side_: float in [-1.0, 1.0]:
		for q in 7:
			var v: float = 0.30 + 0.105 * float(q)
			var u: float = 0.0 if side_ < 0.0 else 1.0
			var tilt_: float = d.randf_range(-0.05, 0.05)
			var pts := PackedVector3Array()
			for w in 9:
				var f: float = lerpf(-1.0, 1.0, float(w) / 8.0)
				var a_: Vector3 = _on(BROW, u - side_ * f * 0.062, v + tilt_ * f, 0.0)      # 이마 쪽 절반은 이마의 겉에, 나머지는 옆 폭의 겉에 닿는다
				var bump: float = 3.4 * (1.0 - f * f) - (4.0 if absf(f) > 0.99 else 0.0)
				var out_ := Vector3(a_.x, 0.0, a_.z).normalized()
				pts.append((a_ + out_ * (bump - (9.0 * smoothstep(0.0, 0.5, -f) if f < 0.0 else 0.0))) * U)
			_black_line(pts, 1.75)
	for q in 3:
		var y: float = 104.0 + 15.0 * float(q)
		var pts := PackedVector3Array()
		var v: float = (y - float(PIECES[SIDE_L]["top"])) / (float(PIECES[SIDE_L]["end"]) - float(PIECES[SIDE_L]["top"]))
		var tilt_: float = d.randf_range(-0.012, 0.012)
		for w in 9:
			var f: float = lerpf(-1.0, 1.0, float(w) / 8.0)
			pts.append(_on(SIDE_L, 1.0 + f * 0.070, v + tilt_ * f, 3.2 * (1.0 - f * f) - 4.0 * smoothstep(0.0, 0.5, f) - (4.0 if absf(f) > 0.99 else 0.0)) * U)
		_black_line(pts, 1.75)

# 가장 속의 테두리. 실 여럿이 나란히 말려 있다
func _loop(i: int) -> PackedVector3Array:
	var e: Array = PORTS[i]
	var out := PackedVector3Array()
	for q in 240:
		var a: float = TAU * float(q) / 240.0
		var c := Vector2(sin(a), -cos(a))
		var tall: float = float(e[3]) if c.y < 0.0 else float(e[4])
		var h := Vector2(signf(c.x) * pow(absf(c.x), 0.86) * float(e[2]) * (1.0 - 0.30 * pow(maxf(c.y, 0.0), 2.0)), signf(c.y) * pow(absf(c.y), 0.90) * tall)
		h += Vector2(1.6 * sin(a * 3.0 + 1.0), 2.0 * sin(a * 2.0 + float(i)))
		var x: float = float(e[0]) + h.x
		var y: float = float(e[1]) + h.y
		var r: float = _half(y) - 4.0
		out.append(Vector3(x, y, FLAT * sqrt(maxf(r * r - x * x, 300.0)) + float(e[5])))
	return _even(out, LOOP)

const ROLL: float = 4.6

func _inner() -> void:
	var line: PackedVector3Array = _loop(2)
	var n: int = line.size()
	for j in 9:
		var a: float = TAU * float(j) / 9.0
		var pts := PackedVector3Array()
		var wides := PackedFloat32Array()
		for q in n + 1:
			var f: Array = _frame(line, q % n)
			var fat: float = 1.85 + 0.25 * sin(float(q) * 0.31 + float(j) * 2.0)
			var turn_: float = a + 0.35 * sin(TAU * float(q) / float(n) * 2.0)
			pts.append((line[q % n] + ((f[0] as Vector3) * cos(turn_) + (f[1] as Vector3) * sin(turn_)) * (ROLL - fat)) * U)
			wides.append(fat * U)
		_rope(pts, wides, 0.92, float(j) * 0.4)

# 고리의 한 점에서 앞을 보는 쪽과 가운데를 보는 쪽
static func _frame(line: PackedVector3Array, q: int) -> Array:
	var n: int = line.size()
	var mid := Vector3.ZERO
	for e in line:
		mid += e / float(n)
	var along: Vector3 = (line[(q + 1) % n] - line[(q + n - 1) % n]).normalized()
	var in_: Vector3 = mid - line[q]
	in_ = (in_ - along * in_.dot(along)).normalized()
	var fore: Vector3 = in_.cross(along)
	return [fore * signf(fore.z), in_]

# 정수리와 목을 조인 검은 케이블. [위 끝, 아래 끝, 감은 바퀴, 겹의 높이, 굵기]
const TIES: Array[Array] = [[-123.0, -104.0, 4.0, 17.0, 2.9], [78.0, 95.0, 3.0, 12.0, 3.1]]

func _wound(i: int) -> void:
	var e: Array = TIES[i]
	var n: int = roundi(110.0 * float(e[2]))
	var pts := PackedVector3Array()
	for q in n + 1:
		var t: float = float(q) / float(n)
		var a: float = wrapf(t * TAU * float(e[2]) + 0.4, -PI, PI)
		var y: float = lerpf(float(e[0]) + float(e[4]), float(e[1]) - float(e[4]), t) + 1.2 * sin(a * 2.0 + float(i)) + (2.6 * cos(a) if i == 1 else 0.0)
		var r: float = _smooth_half(y) - 8.0 + float(e[3]) + 0.8 * sin(t * 40.0)
		pts.append(Vector3(r * sin(a), y, r * FLAT * cos(a)) * U)
	_black_line(pts, float(e[4]))
	if i == 1:                                        # 앞에서 물린 집게와 늘어진 끝
		var at_: Vector3 = _hull(0.30, 87.0, float(e[3]) + 1.0) * U
		k.block(at_ - Vector3(3.2, 9.8, 3.0) * U, at_ + Vector3(3.2, 9.8, 2.4) * U, Kit.M.PLAIN, {"tint": Color(0.085, 0.087, 0.094), "b": Vector4(0.9, 0.38, 0.0, 0.0), "r": 4.0})

# 이마에서 얼굴 앞으로 흘러내린 올. 타는 눈(왼쪽)은 가리지 않는다. [가로 자리(u), 길이(px), 굵기(px)]
const DRIPS: Array[Array] = [[0.300, 26.0, 1.3], [0.345, 15.0, 1.1], [0.500, 24.0, 1.3], [0.530, 47.0, 1.5], [0.560, 30.0, 1.2], [0.610, 62.0, 1.5], [0.640, 38.0, 1.2], [0.675, 54.0, 1.4], [0.710, 34.0, 1.2]]

func _drip() -> void:
	fell.clear()
	for i in DRIPS.size():
		var e: Array = DRIPS[i]
		var from: Vector3 = _on(BROW, float(e[0]), _frayed(BROW, float(e[0])) - 0.03, -1.0)
		var pts := PackedVector3Array()
		var wides := PackedFloat32Array()
		for q in 17:
			var t: float = float(q) / 16.0
			pts.append((from + Vector3(2.4 * sin(t * 3.4 + float(i) * 2.4) * t, float(e[1]) * t, -3.0 * t)) * U)
			wides.append(float(e[2]) * lerpf(1.25, 0.60, t) * U)
		_rope(pts, wides, 0.98, float(i))
		fell.append([pts, wides])

# 정수리에서 천장으로 오르는 케이블 다발의 한 토막. 위아래가 이어지므로 길게 잇대어 쓴다. [가로 자리, 앞뒤 자리, 굵기, 흔들리는 폭]
const LONG: float = 180.0
const LINES_: Array[Array] = [[-19.0, -4.0, 4.6, 2.0], [-11.5, 5.0, 5.6, 1.6], [-4.0, -6.0, 6.4, 1.2], [2.5, 7.0, 4.4, 2.2], [9.0, -2.0, 6.0, 1.4], [16.5, 4.0, 4.8, 1.8], [22.0, -6.0, 3.6, 2.4], [-24.0, 3.0, 3.2, 2.6], [6.0, 11.0, 3.0, 3.4], [-8.0, 12.0, 2.8, 3.8]]

func _tress() -> void:
	for i in LINES_.size():
		var e: Array = LINES_[i]
		var pts := PackedVector3Array()
		for q in range(-3, 40):
			var t: float = float(q) / 36.0
			var w: float = TAU * t
			pts.append(Vector3(float(e[0]) * (0.86 + 0.14 * cos(w * 2.0)) + float(e[3]) * sin(w + float(i) * 1.9), -120.0 - LONG * t, float(e[1]) + float(e[3]) * cos(w + float(i))) * U)
		_black_line(pts, float(e[2]))
	for v: float in [0.25, 0.75]:                       # 다발을 묶은 띠
		k.block(Vector3(-26.0, -120.0 - LONG * v - 3.4, -12.0) * U, Vector3(25.0, -120.0 - LONG * v + 3.4, 14.5) * U, Kit.M.PLAIN, {"tint": Color(0.075, 0.077, 0.084), "b": Vector4(0.9, 0.40, 0.0, 0.0), "r": 10.0})

# 속의 어둠. 빛만 막고 그림에는 담지 않는다
func _gloom() -> void:
	k.put(Kit.S.BALL, Vector3(0.0, -8.0, -22.0) * U, Vector3(78.0, 94.0, 48.0) * U, Kit.M.PLAIN, {"tint": Color(0.005, 0.004, 0.007), "b": Vector4(0.0, 1.0, 0.0, 0.6)})

# ── 펼쳐 굽는 겉면 ────────────────────────────────────────

# 폭의 격자가 가장자리를 넘어가는 만큼(px). 풀린 올과 말린 단까지 담는다
const PAST: float = 5.0

func _past(i: int) -> Rect2:
	var x: float = PAST / _across(i)
	var y: float = PAST / _tall(i)
	var low: float = 1.0
	if i < PIECES.size():
		for q in 97:
			low = maxf(low, _frayed(i, float(q) / 96.0))
		low += 0.02
	return Rect2(-x, -y, 1.0 + 2.0 * x, low + 2.0 * y)

func _spread(what: String, nu: int, nv: int) -> Dictionary:
	var pts := PackedVector3Array()
	var out := PackedVector3Array()
	var kind_: String = what.rstrip("0123456789")
	var id: int = int(what.trim_prefix(kind_)) if what != kind_ else 0
	match kind_:
		"p":
			var box: Rect2 = _past(id)
			for j in nv:
				for i in nu:
					pts.append(_on(id, box.position.x + box.size.x * float(i) / float(nu - 1), box.position.y + box.size.y * float(j) / float(nv - 1)) * U)
		"tie":
			var e: Array = TIES[id]
			for j in nv:
				for i in nu:
					var a: float = lerpf(-2.45, 2.45, float(i) / float(nu - 1))
					var y: float = lerpf(float(e[0]) - 3.0, float(e[1]) + 3.0, float(j) / float(nv - 1)) + (2.6 * cos(a) if id == 1 else 0.0)
					var r: float = _smooth_half(y) - 8.0 + float(e[3]) + float(e[4]) * 0.7
					pts.append(Vector3(r * sin(a), y, r * FLAT * cos(a)) * U)
		"tress":
			for j in nv:
				for i in nu:
					pts.append(Vector3(lerpf(-32.0, 32.0, float(i) / float(nu - 1)), -120.0 - LONG + LONG * float(j) / float(nv - 1), 0.0) * U)
					out.append(Vector3(0.0, 0.0, 1.0))
			return {"p": pts, "out": out}
		"ring":
			var line: PackedVector3Array = _loop(2)
			var frames: Array = []
			for q in LOOP:
				frames.append(_frame(line, q))
			for j in nv:
				var a: float = lerpf(deg_to_rad(-120.0), deg_to_rad(165.0), float(j) / float(nv - 1))
				for i in nu:
					var f: Array = frames[i % LOOP]
					var way: Vector3 = (f[0] as Vector3) * cos(a) + (f[1] as Vector3) * sin(a)
					pts.append((line[i % LOOP] + way * ROLL) * U)
					out.append(way.normalized())
			return {"p": pts, "out": out}
		"wall":
			var line: PackedVector3Array = _loop(2)
			var frames: Array = []
			for q in LOOP:
				frames.append(_frame(line, q))
			for j in nv:
				var deep: float = float(j) / float(nv - 1)
				for i in nu:
					var in_: Vector3 = (frames[i % LOOP][1] as Vector3) * Vector3(1.0, 1.0, 0.0)
					in_ = in_.normalized()
					pts.append((line[i % LOOP] - (in_ * 0.30 + Vector3(0.0, 0.0, 0.95)) * deep * 30.0) * U)
					out.append((in_ * 0.92 - Vector3(0.0, 0.0, 0.38)).normalized())
			return {"p": pts, "out": out}
		"fall":
			var row: Array = fell[id]
			var line: PackedVector3Array = row[0]
			var half: PackedFloat32Array = row[1]
			for j in nv:
				for i in nu:
					var at_: float = float(i) / float(nu - 1) * float(line.size() - 1)
					var q: int = mini(int(at_), line.size() - 2)
					var along: Vector3 = (line[mini(q + 2, line.size() - 1)] - line[maxi(q - 1, 0)]).normalized()
					var side_: Vector3 = along.cross(Vector3(0.0, 0.0, 1.0)).normalized()
					pts.append(line[q].lerp(line[q + 1], at_ - float(q)) + side_ * lerpf(-1.30, 1.30, float(j) / float(nv - 1)) * lerpf(half[q], half[q + 1], at_ - float(q)))
					out.append(Vector3(0.0, 0.0, 1.0))
			return {"p": pts, "out": out}
	for j in nv:
		for i in nu:
			var du: Vector3 = pts[j * nu + mini(i + 1, nu - 1)] - pts[j * nu + maxi(i - 1, 0)]
			var dv: Vector3 = pts[mini(j + 1, nv - 1) * nu + i] - pts[maxi(j - 1, 0) * nu + i]
			var at_: Vector3 = pts[j * nu + i]
			var way: Vector3 = du.cross(dv).normalized()
			var round_ := Vector3(at_.x, 0.0, at_.z).normalized()
			if way.dot(round_) < 0.0:
				way = -way
			out.append((way * 0.6 + round_ * 0.4).normalized())
	return {"p": pts, "out": out}

# 겉면마다 [격자의 가로, 세로, 광선이 출발하는 높이, 들어가 보는 깊이(px), 보는 층]
func _net(what: String) -> Array:
	match what.rstrip("0123456789"):
		"p":
			var sewn: bool = int(what.trim_prefix("p")) in [SIDE_L, SIDE_R, BROW]
			return [97, 97, 7.0, 7.0, [what, "stitch"] if sewn else [what]]
		"tie":
			return [121, 13, 7.0, 9.0, [what]]
		"tress":
			return [33, 65, 24.0, 40.0, ["tress"]]
		"ring":
			return [LOOP + 1, 25, 3.0, 6.0, ["ring"]]
		"wall":
			return [LOOP + 1, 7, 6.0, 30.0, ["ring"]]
	return [33, 3, 7.0, 12.0, ["drip"]]

func cage(what: String) -> Dictionary:
	var net: Array = _net(what)
	var g: Dictionary = _spread(what, int(net[0]), int(net[1]))
	var from := PackedVector3Array()
	var way := PackedVector3Array()
	var out: PackedVector3Array = g["out"]
	for i in out.size():
		from.append((g["p"] as PackedVector3Array)[i] + out[i] * float(net[2]) * U)
		way.append(-out[i])
	return {"nu": net[0], "from": from, "way": way, "see": net[4], "far": (float(net[2]) + float(net[3])) * U}

# 게임이 그릴 형태. 단위는 장면의 것이고 shroud.py 가 게임의 px 로 옮긴다. 화면에서의 크기(px)도 함께 넘겨 그림의 화소 수를 정한다
func form() -> Dictionary:
	var all: Dictionary = {}
	var grids: Array = []
	for i in _count():
		var box: Rect2 = _past(i)
		var wide: float = _across(i) * box.size.x
		var tall: float = _tall(i) * box.size.y
		grids.append(["p%d" % i, clampi(roundi(wide / 6.0), 7, 34) + 1, clampi(roundi(tall / 9.0), 5, 32) + 1, wide, tall])
	grids.append(["ring", LOOP + 1, 9, 300.0, 24.0])
	grids.append(["wall", LOOP + 1, 4, 280.0, 30.0])
	grids.append(["tie0", 33, 5, 150.0, 25.0])
	grids.append(["tie1", 41, 4, 330.0, 23.0])
	for e in grids:
		var g: Dictionary = _spread(str(e[0]), int(e[1]), int(e[2]))
		all[e[0]] = {"nu": e[1], "nv": e[2], "p": _flat(g["p"]), "px": [snappedf(e[3], 0.1), snappedf(e[4], 0.1)]}
	all["rim"] = _flat(_even(_loop(2), LOOP))
	all["fall"] = fell.map(func(e: Array) -> Array: return [_flat(e[0]), Array(e[1] as PackedFloat32Array)])
	all["shape"] = SHAPE.map(func(e: Vector2) -> Array: return [e.x, e.y])
	return all
