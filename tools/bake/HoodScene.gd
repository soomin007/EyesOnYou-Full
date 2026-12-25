extends "res://tools/bake/StoryScene.gd"

# 최종 보스의 몸. 버려진 옛 VEIL 의 두건과, 거기서 뜯겨 늘어진 천 조각을 따로 지은 장면이다. tools/bake/hood.py 가 TitleBake.gd 로 굽는다.
# 형태는 지금의 VEIL 과 같은 줄(VeilFace.ROWS)과 같은 주름(VeilFace._point)에서 나온다. 같은 두건이 낡아 처지고 뜯긴 것이라, 저쪽을 고치면 이쪽도 따라 바뀐다.
# 다른 점은 셋이다: 뼈 빛깔로 바랬고, 매달려 있어서 큰 주름이 깊고, 장마다 더 뜯긴다(worn 0, 1, 2).
# 천 조각(rag 0~4)은 곧게 늘어뜨려 굽는다. 게임에서 그것을 띠로 삼아 휘고, 끌고, 바닥에 눕히고, 천장에서도 내린다.
#
# 그림체의 기준은 docs/design/art_style.md 다. 큰 주름과 덩어리가 먼저 읽혀야 하므로 올은 굵고, 올 사이의 골은 얕다. 머리카락 같은 잔올은 쓰지 않는다.
# 머리의 한가운데가 원점이고, 머리의 반지름이 SKULL 이다. 속의 어둠과 두 눈은 굽지 않는다. 게임의 셰이더(assets/shaders/old_veil.gdshader)가 그려야 눈이 움직인다.

var worn: int = 0
var rag: int = -1                # 0 이상이면 두건 대신 그 번호의 천 조각을 짓는다
var bust: int = 0                # 1 이면 대화의 얼굴이다. 천이 그림의 아래 끝까지 한 장으로 흘러내리고, 천장으로 이어진 타래까지 짓는다
var rim: int = 0                 # 1 이면 뒤에서 오는 빛만 켠다. 눈이 꺼진 두건의 윤곽이 된다
var ribs: int = 128              # 한 바퀴에 도는 올의 수(짝수). 하나 걸러 하나는 조금 들어가 있고 끝단 전에 끝난다
var skin: int = 0                # 1 이면 겉면을 펼쳐 굽는다. 고개를 돌렸을 때 드러날 옆과 뒤까지 짓고, 천과 단과 흘러내린 올을 층으로 나눈다
var spin: int = 0                # 고개를 돌린 각(도). 빛은 방에 붙어 있으므로, 머리는 그대로 두고 빛을 거꾸로 돌려 굽는다

const SKULL: float = 200.0

# 뜯긴 자리. [앞에서 잰 각, 위아래 몫, 각의 반너비, 몫의 반높이]
const HOLES: Array[Array] = [
	[[1.10, 0.365, 0.11, 0.045]],
	[[1.12, 0.370, 0.27, 0.105], [-1.22, 0.600, 0.17, 0.040], [0.42, 0.150, 0.20, 0.028]],
	[[1.20, 0.350, 0.50, 0.185], [-1.16, 0.570, 0.23, 0.085], [-0.60, 0.150, 0.34, 0.042], [0.46, 0.735, 0.22, 0.050]],
]
# 대화의 얼굴은 두 배로 커 보이므로 따로 정한다. 뜯긴 자리, 얼굴을 두르는 올의 자리와 굵기, 얼굴 앞으로 흘러내린 올이다
const BUST_HOLES: Array[Array] = [[1.12, 0.370, 0.27, 0.105], [0.42, 0.150, 0.20, 0.028], [-0.92, 0.835, 0.045, 0.110], [0.20, 0.900, 0.060, 0.120], [0.86, 0.800, 0.050, 0.090]]
const BUST_BRIM: PackedFloat32Array = [8.6, 7.4, 8.0, 6.6, 7.6]
const BUST_FALLEN: Array[Array] = [
	[-0.70, 0.22, 3.4], [-0.56, 0.12, 3.0], [-0.02, 0.34, 3.2], [0.07, 0.20, 3.0], [0.14, 0.94, 3.8], [0.22, 0.48, 3.2], [0.31, 1.30, 3.6], [0.39, 0.70, 3.2],
	[0.47, 0.96, 3.8], [0.56, 0.52, 3.2], [0.64, 1.12, 3.6], [0.74, 0.60, 3.2], [0.84, 0.36, 3.0],
]
# 실이 걸린 자리의 각. 여기서 천이 당겨져 등성이가 서고, 아래로 내려오며 기운다. [각, 기우는 만큼, 높이, 너비]
const HOOKS: Array[Array] = [
	[-2.55, 0.3, 0.13, 0.20], [-1.78, 0.5, 0.17, 0.17], [-1.10, -0.55, 0.15, 0.13], [-0.52, -1.25, 0.12, 0.11], [0.10, 1.1, 0.10, 0.10], [0.66, 0.95, 0.15, 0.12], [1.28, 0.35, 0.18, 0.15], [1.95, -0.4, 0.16, 0.18], [2.70, -0.3, 0.13, 0.20],
]

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	eye = Vector2(0.0, 150.0) if rag < 0 else Vector2(0.0, 380.0) if rag < 5 else FLOOR_EYE      # 얼굴보다 아래에서 올려다본다
	s = Night.new(kit, 600.0 + eye.y - Kit.REST.y)
	land = 900.0
	who = 0
	if rag >= 0:
		_torn_piece()
		_pose(Vector3(0.0, 5000.0, -3000.0), 200.0, 0.0, STAND)
		return
	_as("hood" if skin == 0 else "weft", _weft)
	_as("hood" if skin == 0 else "brim", _brim)
	_as("hood" if skin == 0 else "fall", _fallen)
	if bust == 1:
		_as("hood" if skin == 0 else "hung", _hung)
	_as("void", _dark)
	_as("tips", _tips)
	# 왼쪽 위에서 비껴 오는 빛이 큰 주름을 세우고, 두 옆 뒤의 빛이 윤곽을 딴다
	_spotlight(_swung(Vector3(1250.0, -1050.0, -760.0)), _swung(Vector3(90.0, -60.0, 0.0)), 130.0, 9.0, Color(0.82, 0.86, 1.0), Vector2(16.0, 28.0))
	_spotlight(_swung(Vector3(-1150.0, -1250.0, -800.0)), _swung(Vector3(-90.0, -90.0, 0.0)), 130.0, 6.4, Color(0.82, 0.86, 1.0), Vector2(16.0, 28.0))
	if rim == 1:
		_pose(Vector3(0.0, 5000.0, -3000.0), 200.0, 0.0, STAND)
		return
	_spotlight(_swung(Vector3(-1500.0, -1040.0, 520.0)), _swung(Vector3(0.0, 0.0, 60.0)), 170.0, 4.9, Color(0.92, 0.93, 1.0), Vector2(14.0, 25.0))
	_soft(_swung(Vector3(-200.0, -1200.0, 1200.0)), Vector3(0.0, 0.0, 0.0), 560.0, 0.17, Color(0.66, 0.66, 0.86), G.SKY)
	_soft(_swung(Vector3(1300.0, 200.0, 1100.0)), Vector3(0.0, 40.0, 0.0), 620.0, 0.15, Color(0.62, 0.64, 0.86), G.SKY)
	# 타고 있는 눈의 빛. 게임에서 눈이 밝아지는 만큼 더한다
	k.ball_light(Vector3(-0.335, 0.06, 0.60) * SKULL, 20.0, PURPLE, 90.0, G.EYE)
	k.ball_light(Vector3(0.335, 0.06, 0.60) * SKULL, 12.0, PURPLE, 10.0, G.EYE)
	# 얼굴 가장자리가 고리처럼 켜질 때의 빛
	var ring: PackedVector3Array = _outline(0.0)
	for i in ring.size():
		if i % 2 == 0:
			var q: Vector3 = ring[i]
			k.ball_light(q * Vector3(0.90, 0.90, 1.0) + Vector3(0.0, 0.0, 6.0), 5.0, PURPLE, 7.5, G.EYE2)
	_pose(Vector3(0.0, 5000.0, -3000.0), 200.0, 0.0, STAND)

# 방에 붙은 자리를 돌린 머리의 좌표로 옮긴다
func _swung(v: Vector3) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(float(-spin))) * v

# ── 겉면 ──────────────────────────────────────────────────

static func _near(x: float, at_: float, wide: float) -> float:
	return exp(-pow((x - at_) / wide, 2.0))

# 앞에서 잰 각. 오른쪽이 양수다
static func _front(a: float) -> float:
	return wrapf(a, -PI, PI)

# 매달려 낡은 만큼 더해진 큰 주름. 머리의 반지름에 견준 높이다
func _sag(a: float, t: float) -> float:
	var b: float = _front(a)
	var much: float = [1.0, 1.15, 1.35][worn]
	var d: float = 0.0
	for h in HOOKS:
		var at_: float = float(h[0]) + float(h[1]) * maxf(t - 0.10, 0.0)
		var x: float = absf(wrapf(b - at_, -PI, PI)) / (float(h[3]) * (0.8 + 1.6 * t))
		d += float(h[2]) * exp(-1.25 * x * x / (0.35 + x)) * smoothstep(0.02, 0.10, t) * (1.0 - smoothstep(0.50, 0.68, t))
	d -= 0.060 * smoothstep(0.03, 0.12, t) * (1.0 - smoothstep(0.50, 0.68, t))
	# 옆과 턱 아래로 흘러내린 자락의 주름. 아래로 이어지는 넓은 천과 결이 같다
	var hang: float = smoothstep(lerpf(0.655, 0.50, smoothstep(0.62, 1.10, absf(b))), 0.80, t)
	var fold: float = TAU * (1.55 * b + 0.30 * sin(2.1 * b + 0.7) + 0.10 * sin(6.3 * b + 2.0)) - 1.6 * (t - 0.65)
	d += hang * 0.115 * (0.80 + 0.30 * sin(3.4 * b + 1.2)) * (cos(fold) + 0.18 * cos(2.7 * fold + 1.0))
	d -= 0.13 * _near(b, 1.62, 0.42) * _near(t, 0.42, 0.10) * (0.5 + 0.5 * float(worn))      # 오른쪽 뺨이 꺼졌다
	return d * much

# 이마의 단이 꺼져 가는 눈(오른쪽) 위로 처졌다. 타는 눈 쪽은 안쪽이 조금 내려와 노려보는 얼굴이 된다
func _droop(a: float, t: float) -> float:
	var b: float = _front(a)
	return (([0.17, 0.22, 0.27][worn] if bust == 0 else 0.30) * _near(b, 0.42, 0.36) + 0.07 * _near(b, -0.12, 0.26)) * _near(t, 0.285, 0.060)

# 실이 정수리의 천을 집어 올린 만큼
func _pinch(a: float, t: float) -> float:
	var up: float = 0.0
	for h in HOOKS:
		up += float(h[2]) * 2.2 * exp(-pow(absf(wrapf(_front(a) - float(h[0]), -PI, PI)) / 0.21, 1.4)) * _near(t, 0.080, 0.045)
	return up

# 겉면의 한 점. a 는 앞에서 잰 각(0~TAU), t 는 정수리에서 끝단까지의 몫이다.
# 지금의 VEIL 은 턱 아래에서 목으로 조이지만, 버려진 것은 아무도 여며 주지 않아 가장 넓은 데서부터 그대로 흘러내린다.
# 그 아래로 따로 구운 넓은 천(RAGS 의 0 번)이 같은 너비로 이어진다
const CHIN: float = 0.655

func _cloth(a: float, t: float) -> Vector3:
	var soft: float = (0.038 if bust == 1 else 0.026 if skin == 1 else 0.0) * smoothstep(0.50, 0.62, t) * (1.0 - smoothstep(0.78, 0.92, t))
	if soft < 0.001:
		return _cloth_at(a, t)
	# 두 배로 커 보이는 얼굴과 고개를 돌리는 두건에서는 턱의 높이에서 꺾인 자리가 가로줄로 보인다. 위아래와 섞어 부드럽게 넘긴다
	return (_cloth_at(a, t - soft * 2.0) + _cloth_at(a, t + soft * 2.0)) / 16.0 + (_cloth_at(a, t - soft) + _cloth_at(a, t + soft)) * 0.25 + _cloth_at(a, t) * 0.375

func _cloth_at(a: float, t: float) -> Vector3:
	var rows: int = floori(VeilFace.ROWS.size() / float(VeilFace.STEP))
	var up: float = minf(t, CHIN)
	var j: int = 0
	while j < rows - 2 and VeilFace.ROWS[(j + 1) * VeilFace.STEP] <= up:
		j += 1
	var t0: float = VeilFace.ROWS[j * VeilFace.STEP]
	var t1: float = VeilFace.ROWS[(j + 1) * VeilFace.STEP]
	var at_: Vector3 = VeilFace._point(j, a).lerp(VeilFace._point(j + 1, a), clampf((up - t0) / (t1 - t0), 0.0, 1.0))
	at_.y += (t - up) * 5.9
	var fall: float = lerpf(smoothstep(CHIN, 0.77, t), smoothstep(0.42, 0.62, t), smoothstep(0.62, 1.10, absf(_front(a))))       # 옆은 일찍, 앞은 턱에서부터
	var r: float = Vector2(at_.x, at_.z).length()
	var wide: float = lerpf(r, 1.13 + 0.11 * (at_.y - 0.1), fall) / maxf(r, 0.001)
	at_.x *= wide
	at_.z *= wide
	var out := Vector3(at_.x, 0.0, at_.z).normalized()
	return (at_ + out * _sag(a, t) + Vector3(0.0, _droop(a, t) - _pinch(a, t), 0.0)) * SKULL

# 그 높이에서 얼굴이 열린 각의 반. 열리지 않은 데서는 0 이다
func _hole_half(t: float) -> float:
	var rows: int = floori(VeilFace.ROWS.size() / float(VeilFace.STEP))
	for j in rows - 1:
		var t1: float = VeilFace.ROWS[(j + 1) * VeilFace.STEP]
		if t <= t1:
			var t0: float = VeilFace.ROWS[j * VeilFace.STEP]
			return lerpf(VeilFace.ROWS[j * VeilFace.STEP + 5], VeilFace.ROWS[(j + 1) * VeilFace.STEP + 5], clampf((t - t0) / (t1 - t0), 0.0, 1.0))
	return 0.0

# 얼굴 가장자리에서 떨어진 정도(0~1). 가장자리의 올은 가늘어야 얼굴 속으로 불거지지 않는다
func _off_edge(b: float, t: float) -> float:
	var up: float = maxf(0.2612 - t, t - 0.6443) / 0.045          # 얼굴의 위와 아래
	var side_: float = (absf(b) - _hole_half(t)) / 0.34
	return clampf(maxf(up, side_), 0.0, 1.0)

# 얼굴이 열린 데로 들여다보이는 옆면의 올인가. 속은 새카매야 하므로 그런 올은 끊는다. 끊긴 데는 말린 단이 가린다
var _face: PackedVector2Array = PackedVector2Array()

func _on_glass(q: Vector3) -> Vector2:
	return eye + (Vector2(q.x, q.y) - eye) * Kit.EYE_D / (Kit.EYE_D - q.z)

func _seen_through(b: float, t: float) -> bool:
	if skin == 1 or t < 0.24 or t > 0.66 or absf(b) > 1.5:
		return false
	if _face.is_empty():
		for q in _outline(0.0):
			_face.append(_on_glass(q))
	var at_: Vector3 = _cloth(b, t)
	var in_: Vector3 = at_ - Vector3(at_.x, 0.0, at_.z).normalized() * 20.0
	return Geometry2D.is_point_in_polygon(_on_glass(in_), _face)

func _torn_at(b: float, t: float, rough: float) -> bool:
	for e in (HOLES[worn] if bust == 0 else BUST_HOLES):
		if Vector2((b - float(e[0])) / float(e[2]), (t - float(e[1])) / float(e[3])).length() < rough:
			return true
	return false

# ── 올 ────────────────────────────────────────────────────

var tips: Array[Vector3] = []

# 정수리에서 끝단까지 내려오는 굵은 올. 굵기가 간격보다 커서 서로 파묻히고, 겉에는 얕은 골만 남는다
func _weft() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(4.0, 7.0, 1.0))
	for i in ribs:
		var a: float = TAU * (float(i) + 0.5) / float(ribs)
		var b: float = _front(a)
		var rough: float = 1.0 + 0.13 * sin(b * 11.0 + 2.0) + d.randf_range(-0.10, 0.10)
		var pale: float = d.randf_range(0.97, 1.03)
		var far_: float = _cut_end(b) + d.randf_range(-0.006, 0.006)
		var droop: float = d.randf_range(0.20, 0.55) + 0.30 * float(worn) * d.randf()
		var loose: bool = d.randf() < [0.5, 0.42, 0.42][worn]
		var under: bool = i % 2 == 1
		if under:
			far_ -= 0.012 if bust == 0 else 0.05 * d.randf()
			loose = false
		if absf(b) > (1.86 if skin == 0 else AROUND + 0.10):
			continue                                 # 뒤쪽을 두면 얼굴이 열린 데로 들여다보인다
		var pts := PackedVector3Array()
		var wide := PackedFloat32Array()
		var t: float = 0.004
		var own: Vector3 = _stray(b)
		while t <= far_:
			var cut: bool = absf(b) < _hole_half(t) + 0.012 or _seen_through(b, t)
			var hole: bool = _torn_at(b, t, rough)
			if cut or hole:
				if cut and pts.size() > 0:                              # 단에 꼭 맞게 끝맺는다
					var lo: float = t - 0.0085
					var hi: float = t
					for q in 7:
						var m: float = 0.5 * (lo + hi)
						if absf(b) < _hole_half(m) + 0.012 or _seen_through(b, m):
							hi = m
						else:
							lo = m
					var end_: Vector3 = _cloth(b, lo)
					var fat_: float = wide[wide.size() - 1]
					pts.append(end_ - Vector3(end_.x, 0.0, end_.z).normalized() * fat_ * 0.86)
					wide.append(fat_)
				if hole and pts.size() > 3 and loose:
					_dangle(pts, wide, droop, d.randf() * TAU)
				_rope(pts, wide, pale, b)
				pts = PackedVector3Array()
				wide = PackedFloat32Array()
			else:
				var at_: Vector3 = _cloth(b, t)
				if bust == 1:
					at_ += own * smoothstep(0.68, 0.98, t)
				var gap: float = maxf(4.0, Vector2(at_.x, at_.z).length() * TAU / float(ribs))
				var fat: float = gap * lerpf(0.95, 1.9, _off_edge(b, t))
				fat = lerpf(fat, gap * 1.15, smoothstep(0.62, 0.70, t) if bust == 0 else smoothstep(0.42, 0.84, t)) * lerpf(1.0, 0.74 if bust == 0 else 0.26, smoothstep(far_ - (0.05 if bust == 0 else 0.10), far_, t))     # 뜯긴 가장자리는 얇다
				pts.append(at_ - Vector3(at_.x, 0.0, at_.z).normalized() * (fat * 0.86 + (0.8 if under else 0.0)))
				wide.append(fat)
			t += 0.0085
		_rope(pts if bust == 0 else _ironed(pts), wide, pale, b)

# 양 끝은 두고 가운데의 꺾인 마디를 편다
static func _ironed(pts: PackedVector3Array) -> PackedVector3Array:
	for turn in 8:
		var was: PackedVector3Array = pts.duplicate()
		for i in range(1, pts.size() - 1):
			pts[i] = was[i] * 0.5 + (was[i - 1] + was[i + 1]) * 0.25
	return pts

# 굽는 자리의 끝(정수리에서 끝단까지의 몫). 그림의 아래 끝을 조금 넘긴다. 게임에서는 거기서 옅어지며 넓은 천으로 이어진다
func _cut_end(b: float) -> float:
	if bust == 0:
		return 0.815
	var i: float = floorf(_strip(b))
	var v: float = 2.0 * (_strip(b) - i) - 1.0
	return 0.79 + 0.19 * _chance(i) + 0.05 * (_chance(i + 3.0) - 0.5) * v - 0.05 * pow(absf(v), 3.0)

# 대화의 얼굴에서 아래 자락은 폭이 제각각인 조각으로 찢겨 있고, 조각마다 조금 비켜 서로 겹친다
static func _strip(b: float) -> float:
	return b * 4.6 + 0.8 * sin(b * 4.0 + 1.0)

static func _chance(i: float) -> float:
	return fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)

func _stray(b: float) -> Vector3:
	if bust == 0:
		return Vector3.ZERO
	var i: float = floorf(_strip(b))
	var v: float = 2.0 * (_strip(b) - i) - 1.0
	var turn: float = 2.0 * (_chance(i + 11.0) - 0.5) * v          # 조각마다 비틀려 있어 저마다 다르게 빛을 받는다
	return Vector3(80.0 * (_chance(i + 7.0) - 0.5) - 44.0 - 22.0 * v * absf(turn), 0.0, 60.0 * (_chance(i + 19.0) - 0.5)) + Vector3(sin(b), 0.0, cos(b)) * 58.0 * turn

# 이어진 점들을 굵은 올 하나로 잇는다. 빛깔은 넓은 얼룩으로만 바뀐다
func _rope(pts: PackedVector3Array, wide: PackedFloat32Array, pale: float, b: float) -> void:
	for i in range(1, pts.size()):
		var y: float = pts[i].y / SKULL
		var worn_: float = 0.90 + 0.13 * sin(b * 2.3 + 1.1) * sin(y * 2.6 + 0.4) + 0.06 * sin(b * 5.0 + y * 3.0)
		var o: Dictionary = {"tint": BONE * pale * worn_, "b": Vector4(0.0, 0.85, 0.0, 0.0)}
		var w: float = maxf(wide[i - 1], wide[i])
		k.bar(Kit.S.CONE, pts[i - 1], pts[i], w, w, Kit.M.PLAIN, o.merged({"a": Vector4(wide[i - 1], wide[i], 0.0, 0.0)}))      # 굵기가 이어져야 마디가 뜨개질처럼 불거지지 않는다
		k.put(Kit.S.BALL, pts[i], Vector3.ONE * wide[i], Kit.M.PLAIN, o)

# 끊긴 올이 구멍 위에서 힘없이 늘어진다
func _dangle(pts: PackedVector3Array, wide: PackedFloat32Array, far_: float, own: float) -> void:
	var tail: Vector3 = pts[pts.size() - 1]
	var fat: float = wide[wide.size() - 1]
	for q in range(1, 9):
		var t: float = float(q) / 8.0
		tail += Vector3(3.0 * sin(t * 5.0 + own), far_ * SKULL / 8.0, -2.0 * t)
		pts.append(tail)
		wide.append(maxf(4.2, fat * lerpf(0.55, 0.24, t)))
	if fmod(own, 1.0) < 0.35:
		tips.append(tail)

# ── 얼굴 가장자리 ─────────────────────────────────────────

# 얼굴이 열린 자리의 둘레. 위에서 오른쪽으로 돌아 한 바퀴다. more 는 바깥으로 비킨 각이다
func _outline(more: float) -> PackedVector3Array:
	var right := PackedVector3Array()
	var left := PackedVector3Array()
	var t: float = 0.2590
	while t < 0.6500:
		var g: float = maxf(_hole_half(t), 0.02) + more
		right.append(_cloth(g, t))
		left.append(_cloth(TAU - g, t))
		t += 0.0105
	left.reverse()
	right.append_array(left)
	return _even(right, 84)

# 둘레의 점을 같은 간격으로 다시 놓고 모난 데를 둥글린다. 단이 관 하나로 매끈하게 이어진다
static func _even(loop: PackedVector3Array, n: int) -> PackedVector3Array:
	var all: float = 0.0
	for i in loop.size():
		all += loop[i].distance_to(loop[(i + 1) % loop.size()])
	var out := PackedVector3Array()
	var i: int = 0
	var gone: float = 0.0
	for q in n:
		var want: float = all * float(q) / float(n)
		while gone + loop[i % loop.size()].distance_to(loop[(i + 1) % loop.size()]) < want:
			gone += loop[i % loop.size()].distance_to(loop[(i + 1) % loop.size()])
			i += 1
		var a: Vector3 = loop[i % loop.size()]
		var b: Vector3 = loop[(i + 1) % loop.size()]
		out.append(a.lerp(b, (want - gone) / maxf(a.distance_to(b), 0.001)))
	for turn in 5:
		var soft := PackedVector3Array()
		for q in n:
			soft.append(out[q] * 0.5 + (out[(q + n - 1) % n] + out[(q + 1) % n]) * 0.25)
		out = soft
	return out

# 말린 단. 매끈한 관 두 줄이다. 여기가 보라로 켜지면 맞는 때라는 뜻이다. 해지면 오른쪽 위가 풀린다
func _brim() -> void:
	for j in (2 if bust == 0 else BUST_BRIM.size()):
		var pts: PackedVector3Array = _outline([0.050, -0.012][j] if bust == 0 else -0.010)
		var fat: float = [17.0, 12.0][j] if bust == 0 else BUST_BRIM[j]
		var n: int = pts.size()
		if bust == 1:                                    # 대화의 얼굴에서는 올 다섯 가닥이 느슨하게 꼬이며 얼굴을 두른다
			var far_: PackedVector3Array = _outline(0.085)
			for i in n:
				var a: float = TAU * (float(i) / float(n) * 7.0 + float(j) / float(BUST_BRIM.size())) + 0.7 * sin(float(i) * 0.21 + float(j) * 1.7)
				pts[i] = pts[i].lerp(far_[i], 0.5 + 0.5 * sin(a)) + Vector3(0.0, 0.0, 8.0 * cos(a))
		for i in n:
			var u: float = float(i) / float(n)
			if bust == 1 and j < 3 and absf(fposmod(u - 0.10 - 0.05 * float(j) + 0.5, 1.0) - 0.5) < 0.035 + 0.02 * float(j):
				continue
			if worn == 2 and j == 0 and u > 0.07 and u < 0.27:
				continue
			if bust == 0 and worn == 1 and j == 0 and u > 0.12 and u < 0.20:
				continue
			var w: float = fat * (1.0 + 0.10 * sin(u * TAU * 5.0 + float(j) * 2.0))
			var w2: float = fat * (1.0 + 0.10 * sin(float(i + 1) / float(n) * TAU * 5.0 + float(j) * 2.0))
			var fore := Vector3(0.0, 0.0, -3.0 if j == 0 else -4.0)
			var a_: Vector3 = pts[i] + fore
			var b_: Vector3 = pts[(i + 1) % n] + fore
			var o: Dictionary = {"tint": BONE * (1.02 + 0.06 * sin(u * TAU * 3.0)), "b": Vector4(0.0, 0.85, 0.0, 0.0)}
			k.bar(Kit.S.CONE, a_, b_, maxf(w, w2), maxf(w, w2), Kit.M.PLAIN, o.merged({"a": Vector4(w, w2, 0.0, 0.0)}))
			k.put(Kit.S.BALL, b_, Vector3.ONE * w2, Kit.M.PLAIN, o)

# 얼굴 앞으로 흘러내린 굵은 올. 타고 있는 눈(왼쪽)은 가리지 않는다. [가로 자리(-1~1), 길이(SKULL 에 견준 몫), 굵기]
const FALLEN: Array[Array] = [
	[[-0.62, 0.20, 5.0], [0.12, 0.34, 5.6], [0.24, 0.22, 4.6], [0.72, 0.30, 5.0]],
	[[-0.62, 0.22, 5.0], [-0.02, 0.30, 4.8], [0.12, 0.62, 5.8], [0.24, 0.40, 4.8], [0.46, 0.52, 5.4], [0.74, 0.40, 5.0]],
	[[-0.66, 0.26, 5.0], [-0.04, 0.44, 5.0], [0.10, 0.98, 6.0], [0.20, 0.62, 5.0], [0.34, 1.22, 5.8], [0.50, 0.78, 5.4], [0.62, 1.06, 5.4], [0.80, 0.56, 5.0]],
]

func _fallen() -> void:
	var list: Array = FALLEN[worn] if bust == 0 else BUST_FALLEN
	for i in list.size():
		var e: Array = list[i]
		var u: float = float(e[0])
		# 가장자리의 위쪽 절반에서 가로 자리가 u 인 점
		var from := Vector3.ZERO
		var best: float = 1.0e9
		for q in _outline(0.0):
			if q.y < 0.0 and absf(q.x / (0.726 * SKULL) - u) < best:
				best = absf(q.x / (0.726 * SKULL) - u)
				from = q
		var pts := PackedVector3Array()
		var wide := PackedFloat32Array()
		var own: float = float(i) * 2.4
		for q in 15:
			var t: float = float(q) / 14.0
			pts.append(from + Vector3(7.0 * sin(t * 3.4 + own) * t, -8.0 + float(e[1]) * SKULL * t, 8.0 * sin(t * PI) - 26.0 * t))
			wide.append(float(e[2]) * lerpf(1.25, 0.62, t))
		_rope(pts, wide, 0.98, u)
		# 펼쳐 구울 때는 둥근 끝과 거기 맺힌 빛까지 담기게 한 마디를 더 내린다
		var line: PackedVector3Array = pts.duplicate()
		var half: PackedFloat32Array = wide.duplicate()
		line.append(pts[14] + (pts[14] - pts[13]).normalized() * maxf(wide[14] * 1.3, 7.0))
		half.append(wide[14])
		fell.append([line, half])
		if i % 3 == 2:
			tips.append(pts[pts.size() - 1])

# 집어 올린 자리마다 천장으로 이어진 타래와 올. 게임의 몸은 타래를 따로 구워 띠로 잇지만, 대화의 얼굴은 한 장이라 여기서 함께 짓는다
# [걸린 각, 위로 가며 옆으로 가는 만큼, 굵기(올 한 가닥이면 0)]
const HUNG: Array[Array] = [[-1.10, -84.0, 15.0], [-0.52, -34.0, 12.0], [0.10, 10.0, 0.0], [0.66, 46.0, 16.0], [1.28, 96.0, 12.0], [-0.85, -190.0, 0.0], [0.42, -70.0, 0.0], [0.98, 170.0, 0.0], [-0.30, 60.0, 0.0]]

func _hung() -> void:
	for i in HUNG.size():
		var e: Array = HUNG[i]
		var from: Vector3 = _cloth(float(e[0]), 0.085) + Vector3(0.0, 26.0, 0.0)
		var to := Vector3(from.x + float(e[1]), -640.0, from.z * 0.4)
		var r: float = float(e[2])
		var n: int = 3 if r > 0.0 else 1
		var line := PackedVector3Array()
		var half := PackedFloat32Array()
		for q in 15:
			line.append(from.lerp(to, float(q) / 14.0) + Vector3(9.0 * sin(float(q) / 14.0 * 4.0 + float(i) * 2.1) * float(q) / 14.0, 0.0, 0.0))
			half.append(maxf(1.86 * r, 4.8))
		strung.append([line, half])
		for j in n:
			var pts := PackedVector3Array()
			var wides := PackedFloat32Array()
			for q in 61:
				var t: float = float(q) / 60.0
				var a: float = TAU * (float(j) / float(n) + 1.9 * t) + float(i)
				var fat: float = r * lerpf(0.55, 1.0, smoothstep(0.0, 0.25, t))
				pts.append(from.lerp(to, t) + Vector3(fat * cos(a) + 9.0 * sin(t * 4.0 + float(i) * 2.1) * t, 0.0, fat * sin(a)))
				wides.append(fat * 0.86 if n > 1 else 4.8)
			_rope(pts, wides, 0.94, 0.4 * float(i + j))

# 두건 속의 어둠. 빛만 막고 그림에는 담지 않는다
func _dark() -> void:
	k.put(Kit.S.BALL, Vector3(0.0, -24.0, -24.0), Vector3(192.0, 236.0, 112.0), Kit.M.PLAIN, {"tint": Color(0.005, 0.004, 0.007), "b": Vector4(0.0, 1.0, 0.0, 0.6)})

# 몇 가닥의 끝에 맺힌 보라. 눈과 함께 켜지고 꺼진다
func _tips() -> void:
	var keep: int = k.kind
	k.kind = Kit.LENS
	for i in tips.size():
		k.put(Kit.S.BALL, tips[i], Vector3(5.6, 5.6, 5.6), Kit.M.LAMP, {"tint": PURPLE, "b": Vector4(1.3 if i % 2 == 0 else 0.8, 0.0, 0.0, 0.0)})
	k.kind = keep

# ── 펼쳐 굽는 겉면 ────────────────────────────────────────
# 게임의 두건은 납작한 그림이 아니라 여기서 나온 삼각형이다. 고개를 돌리면 천과 얼굴의 단과 속의 어둠과 눈이 한 물건으로 함께 돈다.
# 겉면은 저마다 가로 nu, 세로 nv 의 격자다. cage 는 굽는 광선이 출발할 자리를 촘촘히 뽑고, form 은 게임이 그릴 점을 성기게 뽑는다.

const AROUND: float = 2.30       # 천을 담는 각의 반(앞에서 잰 라디안). 고개를 40도 가까이 돌려도 옆이 비지 않는다
const LOOP: int = 84             # 얼굴의 둘레를 나눈 수

var fell: Array = []             # 얼굴 앞으로 흘러내린 올마다 [가운데 줄, 굵기]
var strung: Array = []           # 천장으로 오르는 타래마다 [가운데 줄, 반너비]

# 세로 자리 v(0~1)가 놓인 몫 t. 화면에서의 높이가 고르게 나뉜다
func _down(v: float) -> float:
	var low: float = 0.815 if bust == 0 else 0.875         # 대화의 얼굴은 그 아래가 어둠으로 스러진다
	var k: float = 2.20 / (2.20 + (low - CHIN) * 5.9)
	return lerpf(0.006, CHIN, v / k) if v < k else lerpf(CHIN, low, (v - k) / (1.0 - k))

# 겉면 하나의 격자. p 는 점, out 은 바깥을 보는 쪽이다
func _spread(what: String, nu: int, nv: int) -> Dictionary:
	var pts := PackedVector3Array()
	var out := PackedVector3Array()
	match what:
		"cloth":
			for j in nv:
				var t: float = _down(float(j) / float(nv - 1))
				for i in nu:
					pts.append(_cloth(lerpf(-AROUND, AROUND, float(i) / float(nu - 1)), t))
			for j in nv:
				for i in nu:
					var at_: Vector3 = pts[j * nu + i]
					var du: Vector3 = pts[j * nu + mini(i + 1, nu - 1)] - pts[j * nu + maxi(i - 1, 0)]
					var dv: Vector3 = pts[mini(j + 1, nv - 1) * nu + i] - pts[maxi(j - 1, 0) * nu + i]
					var round_ := Vector3(at_.x, 0.0, at_.z).normalized()
					out.append((du.cross(dv).normalized() * 0.65 + round_ * 0.35).normalized())
		"brim", "wall":
			var a: PackedVector3Array = _outline(0.050 if bust == 0 else 0.085)
			var b: PackedVector3Array = _outline(-0.012 if bust == 0 else -0.010)
			var mid := Vector3.ZERO
			for q in b:
				mid += q / float(b.size())
			for j in nv:
				for i in nu:
					var n: int = i % LOOP
					var along: Vector3 = (b[(n + 1) % LOOP] - b[(n + LOOP - 1) % LOOP]).normalized()
					var in_: Vector3 = mid - b[n]
					in_ = (in_ - along * in_.dot(along)).normalized()               # 얼굴 속을 보는 쪽
					var fore: Vector3 = in_.cross(along)
					fore *= signf(fore.z)
					if what == "wall":                                               # 단의 바로 뒤에서 속으로 이어지는 안벽
						var deep: float = float(j) / float(nv - 1)
						pts.append(b[n] - (in_ * 0.42 + fore * 0.88) * deep * 74.0)
						out.append((in_ * 0.90 - fore * 0.44).normalized())
						continue
					var angle: float = lerpf(deg_to_rad(-120.0), deg_to_rad(170.0), float(j) / float(nv - 1))
					var way: Vector3 = fore * cos(angle) + in_ * sin(angle)
					if bust == 1:                                                    # 느슨하게 꼬인 올 다섯 가닥을 한 겹으로 감싼다
						var half: float = a[n].distance_to(b[n]) * 0.5 + 9.0
						pts.append(a[n].lerp(b[n], 0.5) + fore * cos(angle) * 17.0 + in_ * sin(angle) * half)
					else:                                                            # 관 두 줄을 함께 감싼 겉
						var c0: Vector3 = a[n] + Vector3(0.0, 0.0, -3.0)
						var c1: Vector3 = b[n] + Vector3(0.0, 0.0, -4.0)
						var from: Vector3 = c0.lerp(c1, 0.4)
						var reach: float = 0.0
						for e in [[c0, 17.0], [c1, 12.0]]:
							var to: Vector3 = (e[0] as Vector3) - from
							var in_way: float = way.dot(to)
							var rest: float = pow(float(e[1]), 2.0) - to.length_squared() + in_way * in_way
							if rest > 0.0:
								reach = maxf(reach, in_way + sqrt(rest))
						pts.append(from + way * reach)
					out.append(way)
		_:
			var row: Array = fell[int(what.trim_prefix("fall"))] if what.begins_with("fall") else strung[int(what.trim_prefix("hung"))]
			var line: PackedVector3Array = row[0]
			var half: PackedFloat32Array = row[1]
			for j in nv:
				for i in nu:
					var at_: float = float(i) / float(nu - 1) * float(line.size() - 1)
					var q: int = mini(int(at_), line.size() - 2)
					var along: Vector3 = (line[mini(q + 2, line.size() - 1)] - line[maxi(q - 1, 0)]).normalized()
					var side_: Vector3 = along.cross(Vector3(0.0, 0.0, 1.0)).normalized()
					pts.append(line[q].lerp(line[q + 1], at_ - float(q)) + side_ * lerpf(-1.25, 1.25, float(j) / float(nv - 1)) * lerpf(half[q], half[q + 1], at_ - float(q)))
					out.append(Vector3(0.0, 0.0, 1.0))
	return {"p": pts, "out": out}

# 겉면마다 [광선이 출발하는 높이, 들어가 보는 깊이, 보는 층]
const REACH: Dictionary = {"cloth": [22.0, 64.0, "weft"], "brim": [12.0, 30.0, "brim"], "wall": [30.0, 96.0, "weft"], "fall": [24.0, 60.0, "fall"], "hung": [60.0, 130.0, "hung"]}

func cage(what: String) -> Dictionary:
	var kind_: String = what.rstrip("0123456789")
	var nu: int = 241 if kind_ == "cloth" else LOOP + 1 if kind_ != "fall" and kind_ != "hung" else 57
	var nv: int = {"cloth": 161, "brim": 41, "wall": 9}.get(kind_, 3)
	var g: Dictionary = _spread(what, nu, nv)
	var how: Array = REACH[kind_]
	var high: float = float(how[0]) if bust == 0 or kind_ != "cloth" else 66.0          # 대화의 얼굴은 자락이 찢겨 저마다 비켜 있다
	var from := PackedVector3Array()
	var way := PackedVector3Array()
	var out: PackedVector3Array = g["out"]
	for i in out.size():
		from.append((g["p"] as PackedVector3Array)[i] + out[i] * high)
		way.append(-out[i])
	return {"nu": nu, "from": from, "way": way, "see": [how[2]], "far": high + float(how[1]) - float(how[0]) * (1.0 if bust == 0 or kind_ != "cloth" else -1.0)}

# 게임이 그릴 형태. 단위는 장면의 것이고 hood.py 가 게임의 px 로 옮긴다
func form() -> Dictionary:
	var all: Dictionary = {}
	for e in [["cloth", 65, 37], ["brim", LOOP + 1, 13], ["wall", LOOP + 1, 4]]:
		var g: Dictionary = _spread(str(e[0]), int(e[1]), int(e[2]))
		all[e[0]] = {"nu": e[1], "nv": e[2], "p": _flat(g["p"])}
	all["rim"] = _flat(_outline(0.02))
	all["fall"] = fell.map(func(e: Array) -> Array: return [_flat(e[0]), Array(e[1] as PackedFloat32Array)])
	all["hung"] = strung.map(func(e: Array) -> Array: return [_flat(e[0]), Array(e[1] as PackedFloat32Array)])
	return all

static func _flat(v: PackedVector3Array) -> Array:
	var out: Array = []
	for q in v:
		out.append_array([snappedf(q.x, 0.01), snappedf(q.y, 0.01), snappedf(q.z, 0.01)])
	return out

# ── 뜯겨 늘어진 천 ────────────────────────────────────────

# [너비, 길이, 올의 수, 주름의 깊이, 주름의 수, 아래로 갈수록 비틀리는 만큼]. 길이의 단위는 장면의 것이다(게임의 1px 이 3.33)
# 올을 촘촘히 겹쳐 얇은 천 한 장으로 만든다. 굵은 올 몇 개로 지으면 손가락이나 뿌리처럼 보인다
const RAGS: Array[Array] = [
	[766.0, 1000.0, 156, 66.0, 2.7, 0.0],      # 목에서 흘러내리는 넓은 천 한 장. 늘어진 천의 몸통이다
	[122.0, 780.0, 25, 24.0, 1.6, 0.9],        # 비스듬히 뜯긴 조각
	[72.0, 780.0, 16, 16.0, 1.1, -1.3],        # 좁고 긴 띠
	[84.0, 780.0, 4, 13.0, 0.0, 0.0],          # 꼬인 타래. 위아래가 이어지므로 길게 잇대어 쓴다
	[26.0, 780.0, 1, 0.0, 0.0, 0.0],           # 올 한 가닥. 끝이 풀렸다
	[1300.0, 210.0, 19, 0.0, 0.0, 0.0],        # 바닥에 닿아 양옆으로 퍼진 자락. 올의 수가 아니라 조각의 수다
]
const FLOOR_EYE: Vector2 = Vector2(0.0, -420.0)      # 바닥의 자락은 조금 위에서 내려다본다

# 가로 자리 u(-1~1)에서 좁은 조각이 끝나는 몫(0~1)
func _ends(u: float) -> float:
	match rag:
		1:
			return maxf(0.99 - 0.62 * absf(u - 0.55), 0.66 - 0.6 * absf(u + 0.7))
		2:
			return 0.99 - 0.34 * absf(u - 0.25)
	return 1.0

# 넓은 천의 끝단이 대체로 어디까지 내려오는가. 왼쪽은 길게 끌리고 오른쪽은 짧게 뜯겼다
static func _hem(u: float) -> float:
	return 0.80 + 0.20 * _near(u, -0.52, 0.30) - 0.24 * _near(u, 0.34, 0.30) + 0.10 * _near(u, 0.90, 0.18)

# 위는 목에 모이고 아래로 퍼진다. 끝은 폭도 길이도 제각각인 조각으로 찢겨 있고, 갈라진 조각은 저마다 조금 비켜 서로 겹친다
func _mantle(wide_: float, long: float, n: int, deep_: float, folds: float) -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(17.0, 3.0, 5.0))
	# [왼쪽 u, 오른쪽 u, 갈라지는 몫, 끝나는 몫, 끝이 기운 만큼, 옆으로, 앞뒤로 비키는 만큼, 비틀리는 각]
	var strips: Array = []
	var at_: float = -1.0
	while at_ < 0.999:
		var w: float = minf(d.randf_range(0.10, 0.27), 1.0 - at_)
		if 1.0 - at_ - w < 0.07:
			w = 1.0 - at_
		var end_: float = clampf(_hem(at_ + 0.5 * w) + d.randf_range(-0.15, 0.08), 0.40, 1.0)
		strips.append([at_, at_ + w, end_ * d.randf_range(0.50, 0.78), end_, d.randf_range(-0.11, 0.11), d.randf_range(-24.0, 24.0), d.randf_range(-28.0, 28.0), d.randf_range(-0.75, 0.75)])
		at_ += w
	for j in n:
		var u: float = lerpf(-1.0, 1.0, float(j) / float(n - 1))
		var s_: Array = strips[strips.size() - 1]
		for e in strips:
			if u < float((e as Array)[1]):
				s_ = e
				break
		var v: float = clampf(inverse_lerp(float(s_[0]), float(s_[1]), u), 0.0, 1.0) - 0.5
		var end_: float = float(s_[3]) + float(s_[4]) * v - 0.055 * pow(absf(2.0 * v), 3.0) + d.randf_range(-0.010, 0.010)
		var pale: float = d.randf_range(0.98, 1.02)
		var own: float = d.randf() * TAU
		var loose: float = d.randf_range(0.05, 0.15) if j % 13 == 6 else 0.0
		var pts := PackedVector3Array()
		var wides := PackedFloat32Array()
		var steps: int = 84
		for i in steps + 1:
			var t: float = (end_ + loose) * float(i) / float(steps)
			if t > 1.02:
				break
			var free: float = smoothstep(end_ - 0.02, end_ + 0.05, t) if loose > 0.0 else 0.0
			var open: float = smoothstep(float(s_[2]), float(s_[2]) + 0.30, t)
			var half: float = 0.5 * wide_ * lerpf(0.60, 1.0, smoothstep(0.0, 0.85, t))
			var fold: float = TAU * (folds * u + 0.34 * sin(2.6 * u + 0.7) + 0.13 * sin(7.3 * u + 2.0)) + 0.9 * sin(2.4 * t + 2.0 * u)
			var deep: float = deep_ * (0.30 + 0.70 * smoothstep(0.0, 0.6, t)) * (0.78 + 0.34 * sin(4.1 * u + 1.2 + 1.3 * t))       # 주름마다 깊이가 다르다
			var x: float = half * u + 0.40 * deep * sin(fold)
			var z: float = deep * (cos(fold) + 0.16 * cos(2.7 * fold + 1.0))
			var mid: float = half * 0.5 * (float(s_[0]) + float(s_[1]))
			var turn: float = float(s_[7]) * open
			var q := Vector3(mid + (x - mid) * cos(turn) + z * sin(turn) + float(s_[5]) * open, long * t, z * cos(turn) - (x - mid) * sin(turn) + float(s_[6]) * open)
			q += Vector3(6.0 * sin(t * 17.0 + own) - 6.0 * sin(end_ * 17.0 + own), 0.0, 6.0) * free
			pts.append(q)
			wides.append(half * 2.0 / float(n - 1) * 1.25 * (1.0 - 0.60 * smoothstep(end_ - 0.07, end_, t)))
		_rope(pts, wides, pale, u * 0.8)

func _torn_piece() -> void:
	_as("hood", _piece)
	_spotlight(Vector3(-1420.0, -640.0, 1080.0), Vector3(0.0, 330.0, 0.0), 420.0, 4.3, Color(0.92, 0.93, 1.0), Vector2(16.0, 28.0))
	_spotlight(Vector3(1250.0, -900.0, -760.0), Vector3(0.0, 330.0, 0.0), 420.0, 7.4, Color(0.82, 0.86, 1.0), Vector2(16.0, 30.0))
	_spotlight(Vector3(-1150.0, -1100.0, -800.0), Vector3(0.0, 330.0, 0.0), 420.0, 5.2, Color(0.82, 0.86, 1.0), Vector2(16.0, 30.0))
	_soft(Vector3(-200.0, -1000.0, 1300.0), Vector3(0.0, 380.0, 0.0), 640.0, 0.36, Color(0.66, 0.66, 0.86), G.SKY)
	_soft(Vector3(1300.0, 500.0, 1100.0), Vector3(0.0, 380.0, 0.0), 640.0, 0.22, Color(0.62, 0.64, 0.86), G.SKY)

func _piece() -> void:
	var how: Array = RAGS[rag]
	var wide_: float = how[0]
	var long: float = how[1]
	var n: int = how[2]
	var d: RandomNumberGenerator = st.dice(Vector3(10.0 + float(rag), 3.0, 5.0))
	if rag == 0:
		_mantle(wide_, long, n, float(how[3]), float(how[4]))
		return
	if rag == 3:
		_skein(wide_, long, n)
		return
	if rag == 5:
		_pool(wide_, long, n)
		return
	for j in n:
		var u: float = 0.0 if n == 1 else lerpf(-1.0, 1.0, float(j) / float(n - 1))
		var end_: float = _ends(u) + d.randf_range(-0.012, 0.012)
		var gap: float = wide_ / float(maxi(n - 1, 1))
		var fat: float = (gap * 1.05) if n > 1 else 7.5
		var pale: float = d.randf_range(0.98, 1.02)
		var own: float = d.randf() * TAU
		var pts := PackedVector3Array()
		var wides := PackedFloat32Array()
		var loose: float = d.randf_range(0.10, 0.24) if n > 1 and j % 9 == 4 else 0.0      # 드문드문 올 하나가 끝에서 풀려 내려온다
		var steps: int = 62
		for i in steps + 1:
			var t: float = (end_ + loose) * float(i) / float(steps)
			if t > 1.0:
				break
			var free: float = smoothstep(end_ - 0.02, end_ + 0.05, t) if loose > 0.0 else 0.0
			var thin: float = 1.0 - 0.62 * smoothstep(end_ - 0.05, end_, t) if n > 1 else lerpf(1.0, 0.62, smoothstep(0.6, 1.0, t))
			var pull: float = lerpf(0.66, 1.0, smoothstep(0.0, 0.45, t)) * lerpf(1.0, 0.82, smoothstep(0.5, 1.0, t))
			var turn: float = float(how[5]) * t + 0.16 * sin(t * 4.0)
			var fold: float = PI * float(how[4]) * u + 0.8 + 1.7 * t + 0.5 * sin(3.0 * t)
			var ridge: float = 1.0 - 1.6 * pow(absf(sin(0.5 * fold)), 0.8)                   # 등성이는 뾰족하고 골은 둥글다
			var deep: float = float(how[3]) * (0.55 + 0.60 * t) if n > 1 else 0.0
			var x: float = 0.5 * wide_ * u * pull + deep * 0.34 * sin(fold)
			var z: float = deep * ridge
			var q := Vector3(x * cos(turn) + z * sin(turn), long * t, z * cos(turn) - x * sin(turn))
			q.x += 10.0 * sin(t * 4.2 + float(rag + 1) * 1.7) * t                             # 조각이 통째로 조금 휜다
			q += Vector3(7.0 * sin(t * 15.0 + own) - 7.0 * sin(end_ * 15.0 + own), 0.0, 6.0) * free
			if n == 1:
				q.x += 3.2 * sin(t * 9.0) + 1.6 * sin(t * 23.0 + 1.0)
			pts.append(q)
			wides.append(fat * thin)
		_rope(pts, wides, pale, u * 0.8)

# 바닥(y 가 0)에 닿은 자락. 가운데에서 내려온 조각들이 저마다 다른 데까지 미끄러져 나가고, 그 위에 옆 조각이 얹힌다
func _pool(wide_: float, high: float, n: int) -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(31.0, 3.0, 5.0))
	for i in n:
		var u: float = lerpf(-1.0, 1.0, (float(i) + 0.5) / float(n)) + d.randf_range(-0.05, 0.05)
		var way: float = signf(u)
		var far_: float = 0.5 * wide_ * clampf((0.34 + 0.62 * absf(u)) * d.randf_range(0.72, 1.16), 0.2, 0.97)
		var deep_: float = lerpf(60.0, -120.0, absf(u)) + d.randf_range(-60.0, 60.0)                 # 바깥쪽 조각이 뒤에 있다
		var top: float = high * d.randf_range(0.92, 1.08)          # 잘린 윗단은 그림 밖에 있다
		var own: float = d.randf() * TAU
		var half: float = d.randf_range(44.0, 78.0)
		var folds: float = d.randf_range(0.7, 1.3)
		var many: int = roundi(half / 4.4)
		for j in many:
			var v: float = lerpf(-1.0, 1.0, float(j) / float(many - 1))
			var end_: float = 1.0 - 0.10 * absf(v) - d.randf_range(0.0, 0.05)
			var pts := PackedVector3Array()
			var wides := PackedFloat32Array()
			for q in 49:
				var t: float = end_ * float(q) / 48.0
				var lie: float = 1.0 - exp(-5.2 * t)
				var x: float = lerpf(200.0 * u, way * far_, pow(t, 0.86))
				var fold: float = folds * TAU * v + own + 1.8 * t
				var bump: float = (0.5 + 0.5 * cos(fold)) * lerpf(26.0, 13.0, lie) * (1.0 - 0.65 * smoothstep(0.7, 1.0, t))
				# 내려오는 동안에는 옆으로 너비가 있고, 누우면 앞뒤로 너비가 있다
				var y: float = -5.0 - (top - 16.0) * exp(-5.2 * t) - bump * lie
				pts.append(Vector3(x + v * half * (1.0 - lie) + 9.0 * sin(3.0 * v + own + 5.0 * t) * lie, y, deep_ + v * half * 0.85 * lie + bump * (1.0 - lie)))
				wides.append(5.6 * (1.0 - 0.62 * smoothstep(0.86, 1.0, t)))
			_rope(pts, wides, 0.97 + 0.03 * sin(own), u)

# 두 번 꼬여 제자리로 돌아오는 타래. 위아래 끝이 똑같아 잇대어도 이은 자리가 없다
func _skein(wide_: float, long: float, n: int) -> void:
	for j in n + 3:
		var thin: bool = j >= n
		var own: float = TAU * float(j) / float(n) + (0.6 if thin else 0.0)
		var r: float = wide_ * (0.21 if not thin else 0.36)
		var pts := PackedVector3Array()
		var wides := PackedFloat32Array()
		for i in 95:
			var t: float = float(i) / 90.0 - 0.022
			var a: float = own + TAU * 2.0 * t * (1.0 if not thin else -0.5)
			pts.append(Vector3(r * cos(a) + 3.0 * sin(TAU * t + own), long * t, r * sin(a)))
			wides.append((wide_ * 0.17 * (1.0 + 0.12 * sin(TAU * 3.0 * t + own))) if not thin else 4.6)
		_rope(pts, wides, 0.97 + 0.03 * float(j % 3), 0.3 * float(j))
