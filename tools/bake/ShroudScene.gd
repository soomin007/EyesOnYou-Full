extends "res://tools/bake/HoodScene.gd"

# 최종 보스가 첫째 장과 둘째 장에 뒤집어쓴 큰 두건. 지금의 VEIL 과 같은 꼴의 두건을 버려진 천으로 크게 부풀리고, 제어 케이블로 꿰매고 매단 것이다.
# tools/bake/shroud.py 가 굽는다. 옛 VEIL 의 두건(HoodScene)과 같은 굵기의 실로 짠다.
#
# 겉은 천 두 폭이다. 정수리의 솔기에서 만나 얼굴의 양옆으로 휘장처럼 드리워지고, 가슴 앞에서 검은 케이블로 느슨하게 얽혀 있다.
# 그 속에 테두리 한 겹이 더 있고, 턱 아래는 속의 천이 가로로 늘어져 막는다. 정수리에서는 케이블 다발이 천을 뚫고 속으로 들어간다.
# 폭마다 겉면을 따로 펼쳐 구우므로, 게임에서 솔기가 터지고 두 폭이 벌어지고 흘러내린다.
#
# 자리는 게임의 px 로 적고(머리의 한가운데가 원점) 장면에 놓을 때만 U 를 곱한다. 옆모습은 게임의 맞는 몸(FinalHead 의 다각형)을 따른다.
# 지금의 VEIL 의 머리(ui/VeilFace.gd 의 ROWS)로 치면 반지름 88px 짜리다. 각은 앞에서 재고(라디안) 오른쪽이 양수다.

const U: float = 10.0 / 3.0
# 높이마다의 반너비. 정수리의 천은 케이블을 따라 끌려 올라가 있다. 목은 느슨하고, 자락은 어깨에 걸친 것처럼 퍼진다
const SHAPE: Array[Vector2] = [
	Vector2(-160.0, 36.0), Vector2(-142.0, 32.0), Vector2(-130.0, 30.0), Vector2(-120.0, 32.0), Vector2(-112.0, 38.0), Vector2(-102.0, 48.0), Vector2(-92.0, 58.0), Vector2(-78.0, 71.0),
	Vector2(-58.0, 86.0), Vector2(-30.0, 97.0), Vector2(0.0, 100.0), Vector2(28.0, 98.0), Vector2(48.0, 93.0), Vector2(66.0, 88.0), Vector2(82.0, 87.0), Vector2(98.0, 89.0),
	Vector2(114.0, 91.0), Vector2(130.0, 94.0), Vector2(150.0, 100.0), Vector2(180.0, 108.0), Vector2(240.0, 122.0),
]
const FLAT: float = 0.92                  # 앞뒤는 옆보다 조금 납작하다

# 얼굴 앞에서 두 폭이 갈라진 자리(오른쪽 반만 적는다. x 는 가운데에서 떨어진 거리다). 솔기의 아래 끝에서 시작해 옆으로 휘고, 그다음은 휘장처럼 곧게 떨어진다
# 오른쪽은 꺼진 눈의 위로 무겁게 처졌고 자락이 더 길다
const EDGE_L: Array[Vector2] = [Vector2(-2.0, -68.0), Vector2(14.0, -67.0), Vector2(31.0, -61.0), Vector2(47.0, -49.0), Vector2(60.0, -31.0), Vector2(68.0, -9.0), Vector2(71.0, 14.0), Vector2(71.0, 36.0), Vector2(68.0, 56.0), Vector2(62.0, 76.0), Vector2(55.0, 95.0), Vector2(50.0, 114.0), Vector2(51.0, 134.0), Vector2(55.0, 160.0)]
const EDGE_R: Array[Vector2] = [Vector2(-2.0, -68.0), Vector2(9.0, -61.0), Vector2(22.0, -51.0), Vector2(37.0, -46.0), Vector2(52.0, -36.0), Vector2(63.0, -17.0), Vector2(68.0, 6.0), Vector2(70.0, 30.0), Vector2(67.0, 54.0), Vector2(61.0, 76.0), Vector2(55.0, 98.0), Vector2(53.0, 120.0), Vector2(57.0, 146.0), Vector2(64.0, 178.0), Vector2(70.0, 240.0)]
const INSET: float = 13.0                 # 속의 천이 겉의 끝보다 안쪽으로 가장 많이 나온 만큼. 자리마다 다르다(_peek)
# 두 눈은 지금의 VEIL 과 같은 자리와 비례다(머리의 반지름이 88px 일 때)
const GLOW_L := Vector3(-30.0, 4.0, 46.0)
const GLOW_R := Vector3(30.0, 4.0, 46.0)

# 폭마다 [왼쪽 끝의 각, 오른쪽 끝의 각], [위 끝, 아래 끝](px), 겹의 높이, 밝기, 아래 끝이 찢긴 길이. 앞의 것이 밑에 깔린다
enum { IN_L, IN_R, COWL, SIDE_R, SIDE_L }
const PIECES: Array[Dictionary] = [
	{"a": Vector2(-1.42, 0.03), "y": Vector2(-84.0, 66.0), "up": -9.0, "tone": 0.90, "torn": 0.0},
	{"a": Vector2(-0.03, 1.42), "y": Vector2(-84.0, 66.0), "up": -9.0, "tone": 0.88, "torn": 0.0},
	{"a": Vector2(-1.24, 1.24), "y": Vector2(20.0, 166.0), "up": -6.0, "tone": 0.94, "torn": 34.0},
	{"a": Vector2(-0.05, 2.45), "y": Vector2(-136.0, 236.0), "up": 5.0, "tone": 0.98, "torn": 46.0},
	{"a": Vector2(-2.45, 0.05), "y": Vector2(-136.0, 160.0), "up": 7.0, "tone": 1.0, "torn": 38.0},
]
# 검은 실로 기워 붙인 조각. [각, 높이, 너비, 높이(px), 기운 각(도), 겹의 높이, 밝기]
const PATCHES: Array[Array] = [
	[-1.10, 66.0, 42.0, 54.0, 7.0, 12.0, 0.84],
	[1.02, -48.0, 40.0, 44.0, -14.0, 11.0, 0.88],
]
# 케이블이 천을 뚫고 들어간 자리. [각, 높이, 뻗어 나온 쪽(앞, 위, 옆)]
const PLUGS: Array[Array] = [[-0.62, -86.0, Vector3(-0.30, -0.80, 0.45)], [0.34, -98.0, Vector3(0.10, -0.90, 0.40)], [-1.20, -44.0, Vector3(-0.70, -0.60, 0.25)]]
# 천의 등성이. 정수리에서 자락까지 길게 내려온다. [각, 아래로 100px 내려가며 기우는 각, 높이(px), 너비(라디안), 시작, 끝]
const RIDGES: Array[Array] = [
	[-2.30, 0.06, 8.0, 0.15, -118.0, 260.0], [-1.94, -0.05, 9.0, 0.13, -118.0, 260.0], [-1.60, 0.07, 9.0, 0.12, -118.0, 260.0], [-1.27, -0.04, 7.0, 0.10, -118.0, 60.0], [-1.18, -0.03, 9.0, 0.10, 40.0, 260.0],
	[-0.86, -0.12, 7.0, 0.09, -118.0, -34.0], [-0.44, -0.16, 8.0, 0.09, -122.0, -52.0], [0.30, 0.20, 7.0, 0.08, -122.0, -44.0], [0.70, 0.22, 9.0, 0.10, -118.0, -20.0],
	[1.14, 0.05, 8.0, 0.10, -118.0, 260.0], [1.46, -0.05, 9.0, 0.12, -118.0, 260.0], [1.80, 0.06, 9.0, 0.13, -118.0, 260.0], [2.20, -0.06, 8.0, 0.15, -118.0, 260.0],
]
const GAP: float = 1.36                   # 올 사이의 간격(px)
const STEP: float = 4.2                   # 올 한 마디의 길이(px)

var _run_l := PackedFloat32Array()        # 갈라진 끝을 따라 잰 거리(px)
var _run_r := PackedFloat32Array()
var solo: int = 0                         # 0 이 아니면 그 번호의 폭 하나만 짓는다(1 부터). 벌어지고 떨어진 폭이 밝은 데로 나왔을 때의 빛을 굽는다
var _line_l := PackedVector2Array()
var _line_r := PackedVector2Array()

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	eye = Vector2.ZERO
	s = Night.new(kit, 600.0 + eye.y - Kit.REST.y)
	land = 900.0
	who = 0
	_line_l = _round(EDGE_L)
	_line_r = _round(EDGE_R)
	_run_l = _lengths(_line_l)
	_run_r = _lengths(_line_r)
	for i in _count():
		if solo == 0 or solo == i + 1:
			_as("p%d" % i, _sew.bind(i))
	_as("stitch", _stitches)
	if solo == 0:
		_as("tie", _lacing)
		_as("drip", _drip)
		_as("tress", _tress)
		_as("cord", _lone)
		_as("void", _gloom)
	var far: float = 1.75                       # 옛 두건보다 큰 만큼 빛을 멀리 둔다
	_spotlight(_swung(Vector3(1250.0, -1050.0, -760.0) * far), _swung(Vector3(150.0, -100.0, 0.0)), 130.0 * far, 3.8, Color(0.82, 0.86, 1.0), Vector2(18.0, 30.0))      # 옆과 뒤가 하얗게 타면 주름이 사라진다
	_spotlight(_swung(Vector3(-1150.0, -1250.0, -800.0) * far), _swung(Vector3(-150.0, -150.0, 0.0)), 130.0 * far, 2.8, Color(0.82, 0.86, 1.0), Vector2(18.0, 30.0))
	_spotlight(_swung(Vector3(-1340.0, -1120.0, 760.0) * far), _swung(Vector3(0.0, 0.0, 90.0)), 150.0 * far, 1.9, Color(0.92, 0.93, 1.0), Vector2(16.0, 28.0))
	_soft(_swung(Vector3(-200.0, -1300.0, 1100.0) * far), Vector3.ZERO, 560.0 * far, 0.20, Color(0.66, 0.66, 0.86), G.SKY)
	_soft(_swung(Vector3(1200.0, 300.0, 1300.0) * far), Vector3(0.0, 60.0, 0.0), 620.0 * far, 0.30, Color(0.66, 0.67, 0.86), G.SKY)
	# 멀리 떼어 놓은 케이블에도 같은 쪽에서 같은 빛을 준다
	_spotlight(AWAY + Vector3(1250.0, -1350.0, -560.0) * far, AWAY + Vector3(120.0, -700.0, 0.0), 130.0 * far, 7.0, Color(0.82, 0.86, 1.0), Vector2(18.0, 30.0))
	_spotlight(AWAY + Vector3(-1340.0, -1420.0, 760.0) * far, AWAY + Vector3(120.0, -700.0, 0.0), 150.0 * far, 2.6, Color(0.92, 0.93, 1.0), Vector2(16.0, 28.0))
	# 두 눈이 속에서 던지는 빛. 게임에서 눈이 밝은 만큼 더한다. 다발의 속에도 하나 두어, 케이블을 타고 가는 빛이 틈으로 샌다
	k.ball_light(GLOW_L * U, 26.0, PURPLE, 230.0, G.EYE)
	k.ball_light(GLOW_R * U, 26.0, PURPLE, 230.0, G.EYE2)
	for i in 5:
		k.ball_light(AWAY + Vector3(0.0, -140.0 - 36.0 * float(i), -9.0) * U, 8.0, PURPLE, 26.0, G.EYE)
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

# 점들을 부드럽게 잇는다
static func _round(line: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = line.size()
	for i in n - 1:
		for q in 5:
			out.append(line[i].cubic_interpolate(line[i + 1], line[maxi(i - 1, 0)], line[mini(i + 2, n - 1)], float(q) / 5.0))
	out.append(line[n - 1])
	return out

static func _lengths(line: PackedVector2Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		out.append(out[i - 1] + line[i].distance_to(line[i - 1]))
	return out

# 갈라진 자리의 끝까지의 거리(px)와, 거기가 솔기에서부터 끝을 따라 얼마나 간 자리인가. 천이 있는 쪽이 양수다. side_ 는 -1 이 왼쪽이고 x 는 가운데에서 잰 거리다
func _rim_near(x: float, y: float, side_: float) -> Vector2:
	var line: PackedVector2Array = _line_l if side_ < 0.0 else _line_r
	var runs: PackedFloat32Array = _run_l if side_ < 0.0 else _run_r
	var best: float = 1e9
	var at_ := Vector2(x, y)
	var way: float = 1.0
	var run_: float = 0.0
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var d: Vector2 = line[i + 1] - a
		var w: Vector2 = at_ - a
		var t: float = clampf(w.dot(d) / d.length_squared(), 0.0, 1.0)
		var near: float = (w - d * t).length_squared()
		if near < best:
			best = near
			way = signf(w.cross(d))
			run_ = lerpf(runs[i], runs[i + 1], t)
	return Vector2(sqrt(best) * way, run_)

func _rim_far(x: float, y: float, side_: float) -> float:
	return _rim_near(x, y, side_).x

# 속의 천이 겉의 끝보다 안쪽으로 나온 만큼(px). 구겨진 천이라 들쭉날쭉하고, 겉의 밑으로 아주 들어간 데도 있다.
# 고르게 나오면 얼굴 자리의 둘레에 매끈한 테가 둘려 유리공으로 보인다
static func _peek(run_: float, side_: float) -> float:
	var w: float = run_ + 40.0 * side_
	var slow: float = 0.5 + 0.5 * sin(w * 0.083 + 1.4 * sin(w * 0.031 + side_))
	return INSET * (1.25 * slow - 0.35) + 2.6 * sin(w * 0.47 + 1.9 * sin(w * 0.13)) + 1.2 * sin(w * 1.21)

# 속의 천에 잡힌 주름(px). 얼굴 자리의 끝에서 바깥으로 뻗는다. 두 눈의 빛은 이 등성이에만 걸린다
static func _crimp(run_: float, side_: float) -> float:
	var w: float = run_ + 60.0 * side_
	var u: float = w / 10.5 + 0.55 * sin(w * 0.087) + 0.35 * sin(w * 0.21 + 2.0)
	return 5.6 * (pow(absf(sin(PI * u)), 1.5) - 0.55) * (0.70 + 0.45 * sin(w * 0.057 + 1.0))

# 폭의 겉에서 한 점이 앞에서 보아 가운데로부터 떨어진 거리
static func _flat_x(a: float, y: float, up: float) -> float:
	return (_smooth_half(y) - 8.0 + up) * sin(minf(absf(a), 1.45)) + maxf(absf(a) - 1.45, 0.0) * 90.0

# 천의 큰 주름(px). 등성이는 좁고 골은 넓다
static func _folds(a: float, y: float) -> float:
	var d: float = 0.0
	for e in RIDGES:
		var at_: float = float(e[0]) + float(e[1]) * (y - float(e[4])) * 0.01
		var x: float = absf(wrapf(a - at_, -PI, PI)) / (float(e[3]) * (0.75 + 0.55 * clampf((y - float(e[4])) / 150.0, 0.0, 1.0)))
		if x > 4.0:
			continue
		var on: float = smoothstep(float(e[4]), float(e[4]) + 30.0, y) * (1.0 - smoothstep(float(e[5]) - 34.0, float(e[5]), y))
		d += float(e[2]) * on * exp(-1.25 * x * x / (0.35 + x)) * (1.0 + 0.45 * smoothstep(60.0, 160.0, y))
	d *= 1.2
	d -= 4.4 * smoothstep(-108.0, -84.0, y)
	# 케이블에 끌려 모여드는 잔주름
	d += 3.2 * exp(-pow((y + 112.0) / 22.0, 2.0)) * cos(17.0 * a + 1.5 * sin(3.0 * a + 0.5))
	# 무거운 천이 허리에서 느슨하게 처진다
	d += 2.6 * sin(y * 0.047 + 2.2 * sin(1.3 * a + 0.4)) * smoothstep(-70.0, -20.0, y)
	return d

# 턱 아래에 가로로 늘어진 속의 천. 두 어깨에서 가운데로 처진다
static func _swag(a: float, y: float) -> float:
	var x: float = absf(a + 0.05)
	var phase: float = (y + 24.0 * pow(x / 0.9, 1.8) - 44.0) / (19.0 + 0.05 * (y - 44.0))
	var deep: float = 6.4 * smoothstep(30.0, 52.0, y) * (1.0 - 0.75 * smoothstep(96.0, 140.0, y))
	return deep * (pow(0.5 + 0.5 * sin(phase * TAU + 0.6 * sin(a * 2.6 + 1.0)), 1.6) * 2.0 - 0.8) + smoothstep(96.0, 150.0, y) * 5.0 * cos(9.0 * a + 1.0 * sin(2.0 * a))

# 겉면의 한 점(px). edge 는 얼굴의 앞이 갈라진 끝까지의 거리다. 끝은 앞으로 말려 나오고, 그 옆으로 주름이 나란히 잡힌다
func _shell_at(i: int, a: float, y: float, rise: float) -> Vector3:
	var up: float = float(_row(i)["up"]) + rise
	if i == COWL:
		var r: float = maxf(_smooth_half(y) - 8.0 + up + _swag(a, y), 6.0)
		return Vector3(r * sin(a), y, r * FLAT * cos(a) + 6.0 * smoothstep(60.0, 30.0, y))
	var side_: float = -1.0 if i in [SIDE_L, IN_L] else 1.0
	var x: float = a * side_
	var near: Vector2 = _rim_near(_flat_x(a, y, float(_row(i)["up"])) * signf(x) if x < 1.45 else 200.0, y, side_)
	var d: float = maxf(near.x, 0.0)
	var hem: float = exp(-pow(d / 15.0, 2.0))
	var r: float = _smooth_half(y) - 8.0 + up
	var fore: float = 0.0
	if i in [IN_L, IN_R]:
		var in_: float = clampf(near.x + INSET, 0.0, 60.0)                 # 안쪽 끝에서 들어온 거리
		var fold_: float = _crimp(near.y, side_)
		r += fold_ * 0.55 + 1.0 * sin(y * 0.09 + a * 5.0)
		fore = fold_ * 0.70 - 5.0 * exp(-in_ / 9.0) - 1.0                  # 끝이 속으로 말려 들어가 어둠에 잠긴다
	else:
		r += _folds(a, y) * (1.0 - 0.70 * hem)
		r += 4.6 * exp(-d / 34.0) * (cos((d + 5.0 * sin(y * 0.031 + side_)) / 23.0 * TAU) - 0.35) * smoothstep(-112.0, -76.0, y)      # 얼굴의 둘레로 나란한 주름
		var fade: float = smoothstep(-108.0, -70.0, y) * (1.0 - 0.45 * smoothstep(60.0, 110.0, y))
		fore = (11.0 + 2.2 * sin(y * 0.055 + 1.7 * side_)) * hem * fade
		var near_: Vector2 = _near_plug(a, y)
		var hole: float = near_.x
		var pin_: Array = PLUGS[int(near_.y)]
		var way_: float = atan2(y - float(pin_[1]), (a - float(pin_[0])) * 80.0)
		r += 6.5 * exp(-pow(hole / 7.5, 2.0)) + 1.6 * exp(-hole / 15.0) * cos(7.0 * way_)            # 뚫린 자리의 천이 케이블을 따라 솟아 있고, 둘레로 주름이 뻗는다
		if y < -68.0 and absf(a) < 0.2:                        # 솔기에서 두 폭이 겹쳐 도드라진다
			r += 1.6 * exp(-pow(a * _half(y) / 5.0, 2.0))
	r = maxf(r, 6.0)
	return Vector3(r * sin(a), y, r * FLAT * cos(a) + fore)

# 폭과 기운 조각의 표. 작은 두건(BareScene)이 제 것으로 바꾼다
func _many() -> int:
	return PIECES.size()

func _row(i: int) -> Dictionary:
	return PIECES[i]

func _patches() -> Array:
	return PATCHES

func _count() -> int:
	return _many() + _patches().size()

# 케이블이 뚫고 들어간 자리까지의 거리(px)와 그 번호
static func _near_plug(a: float, y: float) -> Vector2:
	var best := Vector2(999.0, -1.0)
	for i in PLUGS.size():
		var d: float = Vector2((a - float(PLUGS[i][0])) * maxf(_half(y), 40.0), y - float(PLUGS[i][1])).length()
		if d < best.x:
			best = Vector2(d, float(i))
	return best

func _where(i: int, u: float, v: float) -> Vector2:
	var a: Vector2 = _row(i)["a"]
	var y: Vector2 = _row(i)["y"]
	return Vector2(lerpf(a.x, a.y, u), lerpf(y.x, y.y, v))

# 폭이나 조각의 한 점. u 는 가로 자리(0~1), v 는 위에서 아래(0~1). 조금 넘겨도 된다. rise 는 겉으로 더 띄우는 만큼(px)
func _on(i: int, u: float, v: float, rise: float = 0.0) -> Vector3:
	if i >= _many():
		var e: Array = _patches()[i - _many()]
		var q := Vector2((u - 0.5) * float(e[2]), (v - 0.5) * float(e[3])).rotated(deg_to_rad(float(e[4])))
		var y: float = float(e[1]) + q.y
		return _shell_at(SIDE_L if float(e[0]) < 0.0 else SIDE_R, float(e[0]) + q.x / maxf(_half(y), 40.0), y, float(e[5]) - 6.0 + 1.4 * sin(u * 5.0 + v * 7.0 + float(i)) + rise)
	var w: Vector2 = _where(i, u, v)
	return _shell_at(i, w.x, w.y, rise + 1.0 * sin(u * 9.0 + float(i) * 1.7 + v * 6.0))

# 찢긴 끝의 높이(px). 자락의 아래 끝과, 정수리에서 케이블을 따라 끌려 올라간 위 끝이다
func _hem_y(i: int, a: float) -> float:
	var base: float = 200.0
	match i:
		COWL:
			base = 146.0
		SIDE_L:
			base = lerpf(142.0, 122.0, smoothstep(-0.5, -1.7, a))
		SIDE_R:
			base = lerpf(150.0, 212.0, smoothstep(0.55, 1.25, a)) - 46.0 * smoothstep(1.5, 2.4, a)
		_:
			return 400.0
	var x: float = a * 100.0 / 17.0 + 0.9 * sin(a * 5.0 + float(i) * 2.3) + 60.0
	var cell: float = floorf(x)
	var f: float = 2.0 * (x - cell) - 1.0
	var tip: float = 1.4 * (_chance(cell * 2.3 + float(i)) - 0.5)                     # 조각마다 가장 긴 데가 다르다
	return base + float(_row(i)["torn"]) * ((_chance(cell * 1.7 + float(i) * 5.3) - 0.5) - 0.30 * absf(f - tip) - 0.45 * pow(absf(f), 7.0))

func _lip_y(i: int, a: float) -> float:
	if i == COWL:
		return 51.0 - 29.0 * pow(minf(absf(a) / 0.90, 1.3), 2.4) + 3.4 * sin(a * 6.1 + 0.8) + 2.4 * sin(a * 14.3 + 2.1) + 1.4 * sin(a * 31.0)
	if i in [IN_L, IN_R]:
		return -84.0
	var x: float = a * 3.1 + 0.6 * sin(a * 4.0 + float(i)) + 30.0
	var cell: float = floorf(x)
	var f: float = 2.0 * (x - cell) - 1.0
	return -113.0 - 20.0 * ((0.15 + 0.95 * _chance(cell * 3.7)) * (1.0 - pow(absf(f), 2.4)) - 0.35 * pow(absf(f), 4.0))

# 거기에 천이 있는가
func _there(i: int, a: float, y: float, rough: float) -> bool:
	if i >= _many():
		return true
	if y < _lip_y(i, a) or y > _hem_y(i, a):
		return false
	if i == COWL:
		return true
	var side_: float = -1.0 if i in [SIDE_L, IN_L] else 1.0
	if a * side_ < 1.45:
		var near: Vector2 = _rim_near(_flat_x(a, y, float(_row(i)["up"])) * signf(a * side_), y, side_)
		var d: float = near.x
		if i in [IN_L, IN_R]:
			return d > -_peek(near.y, side_) - 1.5 * (rough - 1.0) / 0.16 and d < 26.0
		if d < 0.0:
			return false
	for e in RIPS:
		if int(e[0]) == i and Vector2((a - float(e[1])) * 100.0 / float(e[3]), (y - float(e[2])) / float(e[4])).length() < rough:
			return false
	return _near_plug(a, y).x > 3.6 * rough or i in [IN_L, IN_R]

# 뜯긴 자리. [폭, 각, 높이, 반너비, 반높이(px)]
const RIPS: Array[Array] = [[SIDE_R, 1.12, 96.0, 8.0, 15.0], [SIDE_R, 1.42, 150.0, 6.0, 20.0], [SIDE_L, -1.52, 34.0, 7.0, 13.0], [SIDE_R, 0.86, -78.0, 7.0, 8.0]]

var _wide_of: Dictionary = {}
var _tall_of: Dictionary = {}

# 뜯긴 자리의 뒤를 막은 어두운 천. 그대로 두면 구멍으로 방이 비친다
func _back_rips(i: int) -> void:
	for e in RIPS:
		if int(e[0]) != i:
			continue
		var many: int = roundi(float(e[3]) * 3.0 / GAP)
		for j in many + 1:
			var a: float = float(e[1]) + (float(j) / float(many) - 0.5) * float(e[3]) * 3.0 * 0.01
			var pts := PackedVector3Array()
			var wides := PackedFloat32Array()
			for q in 9:
				var y: float = float(e[2]) + (float(q) / 8.0 - 0.5) * float(e[4]) * 2.9
				pts.append(_shell_at(i, a, y, -5.6 + 0.8 * sin(float(j) * 0.9)) * U)
				wides.append(GAP * 1.05 * U)
			_thread(pts, wides, 0.34, 0.5, i)

# 폭의 너비와 높이(px). 가장 넓은 높이와 가장 긴 자리에서 잰다
func _across(i: int) -> float:
	if not _wide_of.has(i):
		var most: float = 0.0
		for v: float in [0.3, 0.45, 0.6]:
			var d: float = 0.0
			for q in 40:
				d += _on(i, float(q) / 40.0, v).distance_to(_on(i, float(q + 1) / 40.0, v))
			most = maxf(most, d)
		_wide_of[i] = most
	return _wide_of[i]

func _tall(i: int) -> float:
	if not _tall_of.has(i):
		var most: float = 0.0
		for u: float in [0.1, 0.5, 0.9]:
			var d: float = 0.0
			for q in 40:
				d += _on(i, u, float(q) / 40.0).distance_to(_on(i, u, float(q + 1) / 40.0))
			most = maxf(most, d)
		_tall_of[i] = most
	return _tall_of[i]

func _tone(i: int) -> float:
	return float(_patches()[i - _many()][6]) if i >= _many() else float(_row(i)["tone"])

# ── 짓기 ──────────────────────────────────────────────────

# 폭 하나를 짠다. 올은 굵기가 간격보다 커서 서로 파묻히고, 하나 걸러 하나는 조금 들어가 있다. 기운 조각은 올이 가로로 간다
func _sew(i: int) -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(4.0 + float(i), 7.0, 21.0))
	if i >= _many():
		_sew_patch(i, d)
		return
	var wide: float = _across(i)
	var y: Vector2 = _row(i)["y"]
	var many: int = roundi(wide / GAP)
	var steps: int = roundi((y.y - y.x + 12.0) / STEP)
	for j in many + 1:
		var c: float = float(j) / float(many)
		var under: bool = j % 2 != 0
		var pale: float = d.randf_range(0.965, 1.035) * _tone(i)
		var own: float = d.randf() * TAU
		var rough: float = 1.0 + d.randf_range(-0.16, 0.16)
		var over: float = d.randf_range(0.0, 6.0) if d.randf() < 0.22 else 0.0      # 드문드문 끝에서 풀려 나온 올(px)
		var run: Array[float] = []                           # 천이 이어지는 구간들의 끝(v)
		var was: bool = false
		for q in steps + 1:
			var v: float = lerpf(0.0, 1.0, float(q) / float(steps))
			var w: Vector2 = _where(i, c, v)
			var here: bool = _there(i, w.x, w.y, rough)
			if here != was:                                  # 끝나는 자리를 꼭 맞춘다. 마디의 길이로 끊으면 끝이 계단처럼 보인다
				var lo: float = maxf(v - 1.0 / float(steps), 0.0)
				var hi: float = v
				for n in 6:
					var m: float = (lo + hi) * 0.5
					w = _where(i, c, m)
					if _there(i, w.x, w.y, rough) == here:
						hi = m
					else:
						lo = m
				run.append((lo + hi) * 0.5)
				was = here
		if was:
			run.append(1.0)
		for n in run.size() / 2:
			var from: float = run[n * 2]
			var to: float = run[n * 2 + 1]
			var long: float = (to - from) * (y.y - y.x)
			if long < 3.0:
				continue
			if n == run.size() / 2 - 1:
				to += (over + 1.5 * sin(own * 3.0)) / (y.y - y.x)
			var parts: int = maxi(2, roundi(long / STEP))
			var pts := PackedVector3Array()
			var wides := PackedFloat32Array()
			for q in parts + 1:
				var v: float = lerpf(from, to, float(q) / float(parts))
				var u: float = c + 0.0016 * sin(v * 9.0 + own)
				var gap: float = _on(i, c - 0.03, v).distance_to(_on(i, c + 0.03, v)) / 0.06 / float(many)
				var edge: float = minf(float(q), float(parts - q)) * long / float(parts)
				var fat: float = clampf(gap, 0.8, 3.0) * (1.02 if not under else 0.94) * lerpf(0.70, 1.0, clampf(edge / 6.0, 0.0, 1.0))
				pts.append(_on(i, u, v, -fat * 0.86 - (0.14 if under else 0.0)) * U)
				wides.append(fat * U)
			_thread(pts, wides, pale, c, i)
	_finish(i)

# 폭을 다 짠 뒤에 가장자리를 마무른다
func _finish(i: int) -> void:
	if i in [SIDE_L, SIDE_R]:                               # 속의 천과 턱 아래의 천은 끝이 풀린 채다. 말린 단이 있으면 그 줄에 빛이 고르게 걸린다
		_bound(i)
		_back_rips(i)

func _sew_patch(i: int, d: RandomNumberGenerator) -> void:
	var wide: float = _across(i)
	var tall: float = _tall(i)
	var many: int = roundi(tall / GAP)
	for j in many + 1:
		var v: float = float(j) / float(many)
		var pts := PackedVector3Array()
		var wides := PackedFloat32Array()
		for q in 15:
			var fat: float = GAP * (1.02 if j % 2 == 0 else 0.94) * (0.75 if q == 0 or q == 14 else 1.0)
			pts.append(_on(i, lerpf(-0.004, 1.004, float(q) / 14.0), v, -fat * 0.86 - (0.14 if j % 2 != 0 else 0.0)) * U)
			wides.append(fat * U)
		_thread(pts, wides, d.randf_range(0.965, 1.035) * _tone(i), v, i)
	for e in 4:                                             # 네 변을 검은 실로 기웠다
		var long: float = tall if e < 2 else wide
		var pts := PackedVector3Array()
		var wides := PackedFloat32Array()
		for q in roundi(long / 3.0) + 1:
			var t: float = float(q) / float(roundi(long / 3.0))
			pts.append((_on(i, float(e), t, 0.4) if e < 2 else _on(i, t, float(e - 2), 0.4)) * U)
			wides.append(1.7 * U)
		_thread(pts, wides, _tone(i) * 1.05, 0.3, i)
		var n: int = roundi(long / 9.0)
		for q in n:
			var t: float = (float(q) + d.randf_range(0.30, 0.70)) / float(n)
			var way: float = d.randf_range(-2.4, 2.4)
			var line := PackedVector3Array()
			for w in 5:
				var f: float = lerpf(-4.6, 4.6, float(w) / 4.0)
				var out_: float = f if e % 2 == 1 else -f
				var u: float = float(e) + out_ / wide if e < 2 else t + way * f / 4.6 / wide
				var v: float = t + way * f / 4.6 / tall if e < 2 else float(e - 2) + out_ / tall
				line.append(_on(i, u, v, 2.6 * (1.0 - pow(absf(f) / 4.6, 2.0)) - (3.4 if out_ > 3.0 else 0.4)) * U)
			_black_line(line, 0.75)

func _thread(pts: PackedVector3Array, wides: PackedFloat32Array, pale: float, c: float, i: int) -> void:
	if pts.size() > 1:
		_rope(pts, wides, pale, c * 1.6 + float(i) * 0.7)

# 갈라진 끝의 한 점에서의 각. far 는 끝에서 천 쪽으로 들어간 거리(px)다
func _rim_at(i: int, q: int, far: float) -> Vector2:
	var side_: float = -1.0 if i in [SIDE_L, IN_L] else 1.0
	var line: PackedVector2Array = _line_l if side_ < 0.0 else _line_r
	var along: Vector2 = (line[mini(q + 1, line.size() - 1)] - line[maxi(q - 1, 0)]).normalized()
	var at_: Vector2 = line[q] + Vector2(along.y, -along.x) * far
	return Vector2(asin(clampf(at_.x / (_smooth_half(at_.y) - 8.0 + float(_row(i)["up"])), -0.98, 0.98)) * side_, at_.y)

# 겉의 두 폭의 말아 기운 가장자리. 겹의 두께가 여기서 보인다. 말린 단은 올 세 가닥이 나란하다
func _bound(i: int) -> void:
	for roll in 3:
		var in_: float = float(roll) * 2.4
		var rise: float = 1.5 - absf(float(roll) - 1.0) * 1.1
		var pts := PackedVector3Array()
		var wides := PackedFloat32Array()
		var line: PackedVector2Array = _line_l if i == SIDE_L else _line_r
		for q in line.size():
			var at_: Vector2 = _rim_at(i, q, in_)
			if at_.y > _hem_y(i, at_.x) - 3.0:
				break
			pts.append(_shell_at(i, at_.x, at_.y, rise) * U)
		for q in pts.size():
			wides.append(1.9 * U)
		_thread(pts, wides, _tone(i) * 1.05, 0.3 + 0.1 * float(roll), i)
	for roll in 2:                                          # 정수리의 솔기를 따라 접힌 단
		var pts := PackedVector3Array()
		var wides := PackedFloat32Array()
		for q in 16:
			var y: float = lerpf(-112.0, -69.0, float(q) / 15.0)
			pts.append(_shell_at(i, (0.05 - float(roll) * 2.4 / _half(y)) * (1.0 if i == SIDE_L else -1.0), y, 1.0) * U)
			wides.append(1.8 * U)
		_thread(pts, wides, _tone(i) * 1.05, 0.3, i)

func _black_line(pts: PackedVector3Array, fat: float) -> void:
	for q in range(1, pts.size()):
		k.bar(Kit.S.CYL, pts[q - 1], pts[q], fat * U, fat * U, Kit.M.PLAIN, {"tint": RUBBER, "b": Vector4(0.0, 0.42, 0.0, 0.0)})
		k.put(Kit.S.BALL, pts[q], Vector3.ONE * fat * U, Kit.M.PLAIN, {"tint": RUBBER, "b": Vector4(0.0, 0.42, 0.0, 0.0)})

const RUBBER := Color(0.026, 0.027, 0.032)

# 두 폭을 정수리에서 이마까지 꿰맨 검은 케이블. 두 폭의 그림에 함께 담기므로, 솔기가 터지면 끊긴 실밥으로 남는다
func _stitches() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(31.0, 5.0, 8.0))
	for q in 5:
		var y: float = -108.0 + 8.8 * float(q)
		var tilt_: float = d.randf_range(-3.0, 3.0)
		var pts := PackedVector3Array()
		for w in 9:
			var f: float = lerpf(-1.0, 1.0, float(w) / 8.0)
			var at_y: float = y + tilt_ * f
			var side_: int = SIDE_L if f < 0.0 else SIDE_R
			pts.append(_shell_at(side_, f * 9.5 / _half(at_y), at_y, 3.6 * (1.0 - f * f) + (0.6 if side_ == SIDE_L else 2.0) - (4.0 if absf(f) > 0.99 else 0.0)) * U)
		_black_line(pts, 1.75)
	for i in PLUGS.size():                                   # 천을 뚫고 들어간 케이블의 밑동
		var row: PackedVector3Array = _plug(i)
		_black_line(PackedVector3Array([(row[0] - row[1] * 9.0) * U, (row[0] + row[1] * 9.0) * U]), 3.3)

# 케이블이 뚫고 들어간 자리와, 거기서 뻗어 나온 쪽
func _plug(i: int) -> PackedVector3Array:
	var e: Array = PLUGS[i]
	var a: float = float(e[0])
	return PackedVector3Array([_shell_at(SIDE_L if a < 0.0 else SIDE_R, a, float(e[1]), -4.0), (e[2] as Vector3).normalized()])

# 가슴 앞에서 두 폭을 얽은 검은 케이블. 느슨해서 가운데가 처져 있다. [왼쪽 높이, 오른쪽 높이, 처진 깊이]
const LACES: Array[Array] = [[70.0, 78.0, 15.0], [94.0, 88.0, 26.0]]
const COIL: float = 2.9

func _lace(j: int, t: float) -> Vector3:
	var e: Array = LACES[j]
	var ends: Array[Vector3] = []
	for side_: float in [-1.0, 1.0]:
		var i: int = SIDE_L if side_ < 0.0 else SIDE_R
		var y: float = float(e[0]) if side_ < 0.0 else float(e[1])
		var line: PackedVector2Array = _line_l if side_ < 0.0 else _line_r
		var x: float = 60.0
		for q in line.size() - 1:
			if line[q].y <= y and line[q + 1].y > y:
				x = lerpf(line[q].x, line[q + 1].x, (y - line[q].y) / (line[q + 1].y - line[q].y))
		ends.append(_shell_at(i, asin((x + 7.0) / (_smooth_half(y) - 8.0 + float(_row(i)["up"]))) * side_, y, 1.5))
	var out: Vector3 = ends[0].lerp(ends[1], t)
	var bow: float = 4.0 * t * (1.0 - t)
	out.y += float(e[2]) * bow
	var r: float = _smooth_half(out.y) - 8.0
	var a: float = asin(clampf(out.x / (r + 2.0), -0.95, 0.95))
	out.z = maxf(out.z * (1.0 - bow), 0.0) + bow * (_shell_at(COWL, a, out.y, 0.0).z + 6.0)
	return out

func _lacing() -> void:
	for j in LACES.size():
		var pts := PackedVector3Array()
		for q in 41:
			pts.append(_lace(j, float(q) / 40.0) * U)
		_black_line(pts, COIL)
		for t: float in [0.0, 1.0]:                          # 천에 박은 쇠고리
			var at_: Vector3 = _lace(j, t) * U
			k.put(Kit.S.BALL, at_, Vector3(6.4, 6.4, 3.0) * U, Kit.M.PLAIN, {"tint": Color(0.10, 0.102, 0.11), "b": Vector4(0.9, 0.36, 0.0, 0.0)})

# 이마에서 흘러내린 올. 꺼진 눈의 바깥쪽에만 두 가닥 있다. [갈라진 끝에서의 자리(0~1), 길이(px), 굵기(px)]
const DRIPS: Array[Array] = [[0.315, 44.0, 1.4], [0.345, 62.0, 1.5]]

func _drip() -> void:
	fell.clear()
	for i in DRIPS.size():
		var e: Array = DRIPS[i]
		var at_: Vector2 = _rim_at(SIDE_R, roundi(float(e[0]) * float(_line_r.size() - 1)), 2.0)
		var from: Vector3 = _shell_at(SIDE_R, at_.x, at_.y, -2.0)
		var pts := PackedVector3Array()
		var wides := PackedFloat32Array()
		for q in 17:
			var t: float = float(q) / 16.0
			pts.append((from + Vector3(2.4 * sin(t * 3.4 + float(i) * 2.4) * t, float(e[1]) * t, -3.0 * t)) * U)
			wides.append(float(e[2]) * lerpf(1.25, 0.60, t) * U)
		_rope(pts, wides, 0.98, float(i))
		fell.append([pts, wides])

# 정수리에서 천장으로 오르는 케이블 다발의 한 토막. 위아래가 이어지므로 길게 잇대어 쓴다. [가로 자리, 앞뒤 자리, 굵기, 흔들리는 폭]
# 두건에 그늘이 지지 않도록 멀리 떼어 놓고 짓는다
const AWAY := Vector3(4200.0, 0.0, 0.0)
const LONG: float = 180.0
const LINES_: Array[Array] = [[-19.0, -4.0, 4.6, 2.0], [-11.5, 5.0, 5.6, 1.6], [-4.0, -6.0, 6.4, 1.2], [2.5, 7.0, 4.4, 2.2], [9.0, -2.0, 6.0, 1.4], [16.5, 4.0, 4.8, 1.8], [22.0, -6.0, 3.6, 2.4], [-24.0, 3.0, 3.2, 2.6], [6.0, 11.0, 3.0, 3.4], [-8.0, 12.0, 2.8, 3.8]]

func _tress() -> void:
	for i in LINES_.size():
		var e: Array = LINES_[i]
		var pts := PackedVector3Array()
		for q in range(-3, 40):
			var t: float = float(q) / 36.0
			var w: float = TAU * t
			pts.append(AWAY + Vector3(float(e[0]) * (0.86 + 0.14 * cos(w * 2.0)) + float(e[3]) * sin(w + float(i) * 1.9), -120.0 - LONG * t, float(e[1]) + float(e[3]) * cos(w + float(i))) * U)
		_black_line(pts, float(e[2]))
	for v: float in [0.25, 0.75]:                       # 다발을 묶은 띠
		k.block(AWAY + Vector3(-26.0, -120.0 - LONG * v - 3.4, -12.0) * U, AWAY + Vector3(25.0, -120.0 - LONG * v + 3.4, 14.5) * U, Kit.M.PLAIN, {"tint": Color(0.075, 0.077, 0.084), "b": Vector4(0.9, 0.40, 0.0, 0.0), "r": 10.0})

# 따로 꽂힌 케이블 한 줄. 이것도 길이로 잇대어 쓴다. 겉에 줄무늬가 있고 한 군데에 쇠테를 물렸다
const LINE_L: float = 96.0
const LINE_R: float = 4.0

func _lone() -> void:
	var at_: Vector3 = AWAY * 1.12 + Vector3(0.0, -130.0, 0.0) * U
	k.bar(Kit.S.CYL, at_ + Vector3(0.0, 12.0, 0.0) * U, at_ - Vector3(0.0, LINE_L + 12.0, 0.0) * U, LINE_R * U, LINE_R * U, Kit.M.PLAIN, {"tint": RUBBER, "b": Vector4(0.0, 0.42, 0.0, 0.0)})
	for q in 7:
		var y: float = -LINE_L * (0.08 + 0.055 * float(q))
		k.bar(Kit.S.CYL, at_ + Vector3(0.0, y, 0.0) * U, at_ + Vector3(0.0, y - 2.6, 0.0) * U, (LINE_R + 0.7) * U, (LINE_R + 0.7) * U, Kit.M.PLAIN, {"tint": RUBBER * 1.5, "b": Vector4(0.0, 0.36, 0.0, 0.0)})
	k.bar(Kit.S.CYL, at_ - Vector3(0.0, LINE_L * 0.72 - 4.0, 0.0) * U, at_ - Vector3(0.0, LINE_L * 0.72 + 4.0, 0.0) * U, (LINE_R + 1.5) * U, (LINE_R + 1.5) * U, Kit.M.PLAIN, {"tint": Color(0.10, 0.102, 0.11), "b": Vector4(0.9, 0.36, 0.0, 0.0)})

# 속의 어둠. 빛만 막고 그림에는 담지 않는다
func _gloom() -> void:
	k.put(Kit.S.BALL, Vector3(0.0, -8.0, -26.0) * U, Vector3(80.0, 92.0, 46.0) * U, Kit.M.PLAIN, {"tint": Color(0.005, 0.004, 0.007), "b": Vector4(0.0, 1.0, 0.0, 0.6)})

# ── 펼쳐 굽는 겉면 ────────────────────────────────────────

# 폭의 격자가 가장자리를 넘어가는 만큼(px). 풀린 올과 말린 단까지 담는다
const PAST: float = 6.0

func _past(i: int) -> Rect2:
	var x: float = PAST / _across(i)
	var y: float = PAST / _tall(i)
	return Rect2(-x, -y, 1.0 + 2.0 * x, 1.0 + 2.0 * y)

# 얼굴이 열린 자리를 메우는 어둠의 둘레. 겉의 끝보다 조금 바깥이라 틈이 보이지 않는다
func _hollow() -> PackedVector3Array:
	var out := PackedVector3Array()
	var left := PackedVector3Array()
	for q in 41:                                            # 솔기의 아래 끝에서 턱까지
		for i: int in [IN_R, IN_L]:
			var at_: Vector2 = _rim_at(i, q, 3.0)
			var r: float = _smooth_half(at_.y) - 21.0
			var one := Vector3(r * sin(at_.x), at_.y, r * FLAT * cos(at_.x) - 4.0)
			if i == IN_R:
				out.append(one)
			else:
				left.append(one)
	left.reverse()
	out.append_array(left)
	return out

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
			for j in nv:
				for i in nu:
					var t: float = lerpf(-0.06, 1.06, float(i) / float(nu - 1))
					var v: float = lerpf(-0.42, 1.36, float(j) / float(nv - 1))
					var top_: Vector3 = _lace(0, t)
					var low_: Vector3 = _lace(1, t)
					pts.append((top_.lerp(low_, v) + Vector3(0.0, 0.0, COIL * 0.5)) * U)
					out.append(Vector3(0.35 * (t * 2.0 - 1.0), 0.0, 1.0).normalized())
			return {"p": pts, "out": out}
		"tress", "cord":
			var half: float = 32.0 if kind_ == "tress" else 7.0
			var long: float = LONG if kind_ == "tress" else LINE_L
			var mid: Vector3 = AWAY + Vector3(0.0, -120.0, 0.0) * U if kind_ == "tress" else AWAY * 1.12 + Vector3(0.0, -130.0, 0.0) * U
			for j in nv:
				for i in nu:
					pts.append(mid + Vector3(lerpf(-half, half, float(i) / float(nu - 1)), -long + long * float(j) / float(nv - 1), 0.0) * U)
					out.append(Vector3(0.0, 0.0, 1.0))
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
			var sewn: bool = int(what.trim_prefix("p")) in [SIDE_L, SIDE_R]
			return [129, 129, 7.0, 7.0, [what, "stitch"] if sewn else [what]]
		"tie":
			return [81, 25, 9.0, 13.0, ["tie"]]
		"tress":
			return [33, 65, 24.0, 40.0, ["tress"]]
		"cord":
			return [9, 33, 10.0, 16.0, ["cord"]]
	return [33, 3, 7.0, 12.0, ["drip"]]

# 이름이 i 로 시작하면 그 폭의 속이다. 같은 격자를 속에서 겉으로 내다본다. 벌어진 두건의 틈으로 보이는 먼 쪽의 천이 이것이다
func cage(what: String) -> Dictionary:
	var within: bool = what.begins_with("i")
	if within:
		what = "p" + what.substr(1)
	var net: Array = _net(what)
	var g: Dictionary = _spread(what, int(net[0]), int(net[1]))
	var from := PackedVector3Array()
	var way := PackedVector3Array()
	var out: PackedVector3Array = g["out"]
	for i in out.size():
		var side_: Vector3 = -out[i] if within else out[i]
		from.append((g["p"] as PackedVector3Array)[i] + side_ * float(net[2]) * U)
		way.append(-side_)
	return {"nu": net[0], "from": from, "way": way, "see": net[4], "far": (float(net[2]) + float(net[3])) * U}

# 게임이 그릴 형태. 단위는 장면의 것이고 shroud.py 가 게임의 px 로 옮긴다. 화면에서의 크기(px)도 함께 넘겨 그림의 화소 수를 정한다
func form() -> Dictionary:
	var all: Dictionary = {}
	var grids: Array = []
	for i in _count():
		var box: Rect2 = _past(i)
		var wide: float = _across(i) * box.size.x
		var tall: float = _tall(i) * box.size.y
		grids.append(["p%d" % i, clampi(roundi(wide / 6.0), 7, 56) + 1, clampi(roundi(tall / 8.5), 5, 48) + 1, wide, tall])
	grids.append(["tie", 25, 7, 150.0, 40.0])
	for e in grids:
		var g: Dictionary = _spread(str(e[0]), int(e[1]), int(e[2]))
		all[e[0]] = {"nu": e[1], "nv": e[2], "p": _flat(g["p"]), "px": [snappedf(e[3], 0.1), snappedf(e[4], 0.1)]}
	var hollow: PackedVector3Array = _hollow()
	for q in hollow.size():
		hollow[q] *= U
	all["rim"] = _flat(hollow)
	all["fall"] = fell.map(func(e: Array) -> Array: return [_flat(e[0]), Array(e[1] as PackedFloat32Array)])
	all["shape"] = SHAPE.map(func(e: Vector2) -> Array: return [e.x, e.y])
	var plugs: Array = []
	for i in PLUGS.size():
		var row: PackedVector3Array = _plug(i)
		plugs.append([row[0].x, row[0].y, row[0].z, row[1].x, row[1].y, row[1].z])
	all["plug"] = plugs
	return all
