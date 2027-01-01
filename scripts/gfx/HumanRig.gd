class_name HumanRig
extends ActorRig

# 사람형 인물의 뼈대와 걸음걸이. 요원, 정찰병, 저격수, 자폭병, 방패병, 유탄병, 호출병이 함께 쓴다.
#
# 자세는 Stance 하나로 적는다. 발 위치와 골반과 총 위치를 정하면 무릎과 팔꿈치는 reach 가 푼다.
# 걸음은 시간이 아니라 움직인 거리로 진행한다. 딛고 있는 발은 땅이 흐르는 만큼만 뒤로 가므로 미끄러지지 않는다.
# 발은 stride_into 가, 윗몸은 sway_into 가 같은 위상으로 움직인다. 다리만 움직이면 몸통을 얹고 걷는 새처럼 보인다.
# 윗몸은 걸음마다 가라앉았다 떠오르고, 어깨는 골반과 반대로 돌고, 고개와 등짐은 조금 늦게 따라온다(docs/design/gfx_guide.md 의 "걸음").


class Stance:
	var hip: Vector2 = Vector2.ZERO    # 골반(발밑 기준)
	var lean: float = 0.0              # 윗몸 기울기. 양수가 앞으로
	var head: float = 0.0              # 고개. 양수가 숙임
	var ff: Vector2 = Vector2.ZERO     # 앞쪽 발바닥 위치
	var fa: float = 0.0                # 앞쪽 발 각도. 양수면 뒤꿈치가 들린다
	var bf: Vector2 = Vector2.ZERO     # 뒤쪽 발
	var ba: float = 0.0
	var gun: Vector2 = Vector2.ZERO    # 총 손잡이. 어깨 기준
	var ga: float = 0.0                # 총 각도. 양수면 총구가 내려간다
	var off: Vector2 = Vector2.ZERO    # 총을 받치지 않을 때 뒤쪽 손 위치. 어깨 기준
	var two: float = 1.0               # 1 이면 뒤쪽 손이 총을 받친다
	var turn: float = 0.0              # 가슴이 도는 각도. 양수면 보는 쪽 어깨가 앞으로 나오고 먼 쪽 어깨가 물러난다
	var hips: float = 0.0              # 골반이 돌아 보는 쪽 엉덩이 관절이 앞으로 나온 거리
	var drop: float = 0.0              # 두 어깨가 처진 거리
	var nod: Vector2 = Vector2.ZERO    # 목을 빼거나 움츠려 머리가 옮겨 간 거리. 뺨을 개머리에 댈 때 쓴다
	var pel: float = 0.35              # 골반이 윗몸의 기울기를 따라가는 정도. 깊이 숙일수록 커야 허리가 꺾여 보이지 않는다
	var grasp: float = 0.0             # 총을 거꾸로 쥔 정도. 1 이면 두 손이 총열 쪽을 쥐어, 개머리가 몽둥이처럼 손 밖으로 길게 나온다

	func copy(o: Stance) -> void:
		hip = o.hip
		lean = o.lean
		head = o.head
		ff = o.ff
		fa = o.fa
		bf = o.bf
		ba = o.ba
		gun = o.gun
		ga = o.ga
		off = o.off
		two = o.two
		turn = o.turn
		hips = o.hips
		drop = o.drop
		nod = o.nod
		pel = o.pel
		grasp = o.grasp

	func toward(o: Stance, k: float) -> void:
		if k <= 0.0:
			return
		hip = hip.lerp(o.hip, k)
		lean = lerpf(lean, o.lean, k)
		head = lerpf(head, o.head, k)
		ff = ff.lerp(o.ff, k)
		fa = lerpf(fa, o.fa, k)
		bf = bf.lerp(o.bf, k)
		ba = lerpf(ba, o.ba, k)
		gun = gun.lerp(o.gun, k)
		ga = lerpf(ga, o.ga, k)
		off = off.lerp(o.off, k)
		two = lerpf(two, o.two, k)
		turn = lerpf(turn, o.turn, k)
		hips = lerpf(hips, o.hips, k)
		drop = lerpf(drop, o.drop, k)
		nod = nod.lerp(o.nod, k)
		pel = lerpf(pel, o.pel, k)
		grasp = lerpf(grasp, o.grasp, k)

	# 두 발을 맞바꾼다. 어느 발이 앞에 있었는지에 따라 같은 자세를 거울처럼 쓴다.
	func swap_feet() -> void:
		var f: Vector2 = ff
		var a: float = fa
		ff = bf
		fa = ba
		bf = f
		ba = a

# 걸음에 실리는 윗몸의 움직임. 인물마다 값이 다르다. 폭은 모두 가운데에서 한쪽 끝까지이고, 때는 보는 쪽 발이 땅에 닿는 순간을 0 으로 한 걸음 위상이다.
class Gait:
	var bob: float = 1.0               # 골반이 오르내리는 폭
	var low: float = 0.05              # 골반이 가장 낮은 때. 걷기는 두 발이 함께 닿을 때, 달리기는 한 발로 딛는 한가운데
	var rock: float = 0.03             # 윗몸이 숙였다 펴지는 폭
	var twist: float = 0.25            # 가슴이 도는 폭
	var lead: float = 0.50             # 보는 쪽 어깨가 가장 앞으로 나오는 때
	var hips: float = 0.8              # 골반이 도는 폭

	func _init(b: float = 1.0, lo: float = 0.05, r: float = 0.03, t: float = 0.25, le: float = 0.50, h: float = 0.8) -> void:
		bob = b
		low = lo
		rock = r
		twist = t
		lead = le
		hips = h

# 늦게 따라오는 것. 고개와 어깨와 등짐이 몸통을 한 박자 뒤에서 쫓아간다. 감쇠 용수철이고, 느린 기기에서도 튀지 않게 잘게 나누어 센다.
class Lag:
	var at: float = 0.0
	var v: float = 0.0
	var awake: bool = false

	func follow(to: float, hz: float, damp: float, dt: float) -> float:
		if not awake:
			awake = true
			at = to
		var w: float = TAU * hz
		var left: float = minf(dt, 0.1)
		while left > 0.0001:
			var h: float = minf(left, 0.0084)
			v += ((to - at) * w * w - v * 2.0 * damp * w) * h
			at += v * h
			left -= h
		return at - to

# 딛은 발 하나. 뗄 때까지 땅의 같은 자리에 남는다.
class Tread:
	const STEP: float = 0.13         # 서서 발을 옮겨 딛는 데 걸리는 시간
	var at: float = 0.0              # 지난 프레임에 발이 있던 자리(몸 기준)
	var off: float = 0.0             # 자세가 정한 자리에서 어긋난 거리
	var down: bool = false
	var step: float = 0.0            # 0 보다 크면 발을 들어 옮기는 중이다
	var from: float = 0.0

	func settle(p: Vector2, moved: float, dt: float, far: float) -> Vector2:
		var y: float = p.y
		if step > 0.0:
			step += dt / STEP
			if step < 1.0:
				off = from * (1.0 - smoothstep(0.0, 1.0, step))
				y = minf(y, -2.4 * sin(PI * step))
			else:
				step = 0.0
				off = 0.0
				down = true
		elif y > -0.6:
			if down:
				off = at - moved - p.x
				if absf(off) > far:
					step = 0.001
					from = off
			down = true
		else:
			# 들린 발은 자세가 정한 자리로 돌아간다.
			down = false
			off *= exp(-dt * 16.0)
		at = p.x + off
		return Vector2(at, y)

# 몸 치수. 인물마다 덮어쓴다.
var thigh: float = 12.4
var shin: float = 11.4
var ankle: float = 2.4              # 발바닥에서 발목까지
var neck: Vector2 = Vector2(0.2, -17.0)       # 골반에서 목까지
var shoulder: Vector2 = Vector2(-0.2, -14.4)
var uarm: float = 7.8
var farm: float = 7.6
var hip_gap: float = 1.5            # 두 엉덩이 관절이 앞뒤로 벌어진 폭
var grip_b: Vector2 = Vector2(5.0, 0.6)       # 총에서 뒤쪽 손이 받치는 자리
var limp: float = 1.05              # 아무것도 쥐지 않은 손이 아래팔에서 꺾인 각도(구운 몸)
var _jolt: Lag = Lag.new()          # 고개와 어깨
var _load: Lag = Lag.new()          # 등짐과 옷자락
var go: float = 0.0                 # 막 걷기 시작한 정도. 1 에서 0 으로 줄어든다
var halt: float = 0.0               # 막 멈춘 정도. 젖혔다가 되돌아오느라 음수가 되기도 한다
var turned: float = 0.0             # 막 돌아선 정도
var lead: float = 1.0               # 1 이면 보는 쪽 발이 앞에 있다
var lifted: float = 0.0             # 발이 땅에서 떨어진 정도
var sink: float = 0.0               # 0 이면 솟는 중, 1 이면 떨어지는 중
var leap: float = 0.0                # 막 땅을 찬 정도
var land: float = 0.0               # 내려앉으며 무릎이 접힌 정도
var _land_age: float = 9.0
var _land_force: float = 0.0
var _plunge: float = 0.0            # 떨어지던 빠르기
var _halt_t: float = 9.0
var _pace: float = 0.0
var _faced: float = 0.0
var _stood: bool = false            # 지난 프레임에 땅을 딛고 있었다
var _running: bool = false
var _treads: Array[Tread] = [Tread.new(), Tread.new()]
var _tick: int = 0
var _way: Vector2 = Vector2.ZERO    # 지난 물리 박자와 이번 물리 박자까지 간 거리
var _seen: float = 0.0
var ball: float = 3.4               # 발목에서 발볼까지
var heel: float = 2.2
var girth: float = 5.0              # 몸통 가운데에서 어깨까지. 가슴이 돌면 두 어깨가 이만큼을 반지름으로 앞뒤로 엇갈린다

var st: Stance = Stance.new()       # 이번 프레임에 그릴 자세
var start: float = 0.0              # 요원을 막 알아채고 움찔한 정도. 느낌표가 떠 있는 동안 1 이다
var alert: float = 0.0              # 싸울 태세를 갖춘 정도. 요원을 알고 있는 동안 1 이다
var look: float = 0.0               # 다른 층에 있는 요원을 보는 각도. 아래가 양수다
var buffet: float = 0.0             # 요원의 개머리에 맞아 밀려나는 정도(Enemy.shove)
var _buffet_way: float = -1.0       # 앞에서 맞아 뒤로 밀리면 -1, 등 뒤에서 맞아 앞으로 밀리면 1
var _shot: FxSprite = null          # 총구 불꽃. 처음 쏠 때 만든다
var _shot_k: float = 0.0            # 직전 프레임의 반동
var _shots: int = -1                # 마지막으로 본 발사 횟수
var phase: float = 0.0              # 걸음 위상 0~1
var _duty: float = 0.0              # 지금 딛는 비율. 두 걸음을 섞는 인물(stride_between)만 0 보다 크다
var eye: Vector2 = Vector2(3.2, -5.6)       # 머리뼈에서 눈까지. 겨눌 때 이 자리가 조준경 뒤에 온다
var butt: Vector2 = Vector2(-8.8, -0.8)     # 총에서 어깨에 닿는 개머리 끝
var sight: Vector2 = Vector2(-3.0, -4.6)    # 총에서 눈이 오는 자리. 조준경 바로 뒤다
var _stand: float = 1.0             # 땅을 딛고 있는 정도. 발밑 그늘의 크기다
var _ground: float = 0.0            # 마지막으로 딛은 바닥의 높이(월드). 뛰어오르면 그늘은 바닥에 남아 사라진다
var climb: float = 0.0              # 문 안의 계단을 오른 높이(ExitWalk). 층계에는 넓은 그늘이 깔릴 바닥이 없다
var _fore: float = 0.0              # 달리느라 골반이 발보다 앞으로 나간 거리(fore)
var _g: Stance = Stance.new()       # 땅에 있을 때
var _a: Stance = Stance.new()       # 섞을 다른 자세

# 달리기와 걷기에서 한 발이 그리는 길. x 는 딛는 폭의 절반을 1 로, y 는 다리 길이 24 기준 픽셀, z 는 발 각도.
# 앞부분(duty)은 땅을 딛고 있어 x 가 곧게 뒤로 간다.
# 달리기는 발을 앞으로 뻗어 딛지 않는다. 몸이 앞으로 넘어지는 것을 발이 받쳐 주는 동작이라, 발은 골반의 조금 앞에서 땅에 닿아
# 골반보다 훨씬 뒤에서 떨어진다. 딛는 폭의 가운데는 0 이고 그만큼 골반이 앞에 있다(FORE). 뗀 발은 엉덩이 쪽으로 접혀 올라왔다가
# 무릎이 먼저 앞으로 나가고, 정강이는 무릎 밑에서 뒤늦게 펴진다(docs/design/gfx_guide.md 의 "걸음").
const RUN_DUTY: float = 0.235
const FORE: float = 0.36                      # 달릴 때 골반이 딛는 폭의 가운데보다 앞에 있는 거리. 폭의 절반이 1 이다
const RUN_KEYS: Array = [
	[0.00, 1.00, 0.0, -0.10], [0.05, 0.57, 0.0, 0.0], [0.13, -0.10, 0.0, 0.08], [0.235, -1.00, 0.0, 0.82],
	[0.33, -1.23, -7.0, 1.30], [0.44, -0.81, -12.0, 1.42], [0.56, 0.06, -12.6, 1.05], [0.68, 0.93, -9.6, 0.50],
	[0.80, 1.34, -6.2, 0.02], [0.91, 1.30, -2.6, -0.16],
]
const WALK_DUTY: float = 0.60
const WALK_KEYS: Array = [
	[0.00, 1.00, 0.0, -0.32], [0.08, 0.733, 0.0, 0.0], [0.38, -0.267, 0.0, 0.0], [0.60, -1.00, 0.0, 0.62],
	[0.70, -0.92, -4.2, 0.80], [0.80, -0.10, -4.4, 0.35], [0.90, 0.78, -3.0, -0.10],
]
# 총을 겨누고 걷는 걸음. 무릎을 굽힌 채 보폭을 줄이고, 발을 낮게 들어 뒤꿈치에서 발끝으로 굴린다. 두 발이 함께 뜨는 때가 거의 없어
# 윗몸이 출렁이지 않는다. 무릎이 충격을 받아 내므로 총구가 흔들리지 않는다(docs/design/gfx_guide.md 의 "쏘는 자세").
const STALK_DUTY: float = 0.46
const STALK_KEYS: Array = [
	[0.00, 1.00, 0.0, -0.30], [0.07, 0.70, 0.0, 0.0], [0.27, -0.17, 0.0, 0.0], [0.46, -1.00, 0.0, 0.66],
	[0.55, -1.10, -3.6, 0.95], [0.67, -0.52, -5.4, 0.62], [0.80, 0.34, -4.6, 0.12], [0.92, 1.04, -2.0, -0.26],
]
const BREAST: int = X4               # 가슴 앞에 붙은 것. 가슴이 돌면 몸통 위를 앞뒤로 미끄러진다
const PACK: int = X5                 # 등짐. 몸통보다 조금 늦게 따라온다
const FACE: float = 0.55             # 가만히 있을 때 가슴이 보는 사람 쪽으로 돌아앉은 각도. 구운 몸통도 이 각도로 구웠다
const SAMPLES: int = 64
# 열차에 치인 몸의 자세 넷. 등 뒤에서 치인 몸, 앞에서 치인 몸, 공처럼 만 몸, 한쪽 무릎을 꿇은 몸이고, 값은 골반과 윗몸과 고개, 앞발과 뒷발, 총과 빈손 차례이다.
const THROWN: Array[Array] = [
	[Vector2(3.0, -25.0), -0.42, -0.55, Vector2(-8.0, -5.0), 0.9, Vector2(-17.0, -9.0), 1.3, Vector2(-4.0, 9.0), 0.9, Vector2(-13.0, 4.0)],
	[Vector2(-5.0, -25.0), 0.85, 0.45, Vector2(13.0, -9.0), -0.6, Vector2(16.0, -4.0), -0.4, Vector2(11.0, 3.0), 0.25, Vector2(14.0, 1.0)],
	[Vector2(-1.5, -21.0), 0.95, 0.42, Vector2(8.0, -13.5), 0.85, Vector2(4.6, -11.5), 1.05, Vector2(2.6, 4.6), 1.85, Vector2(6.0, 8.6)],
	[Vector2(-3.0, -12.5), 0.78, 0.30, Vector2(7.0, 0.0), 0.0, Vector2(-11.0, 0.0), 0.95, Vector2(3.0, 10.5), 0.55, Vector2(9.0, 15.0)],
]
static var _thrown: Array[Stance] = []
static var _run_path: PackedVector3Array = PackedVector3Array()
static var _walk_path: PackedVector3Array = PackedVector3Array()
static var _stalk_path: PackedVector3Array = PackedVector3Array()

static func _bake(keys: Array, duty: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n: int = keys.size()
	for s in SAMPLES:
		var t: float = float(s) / float(SAMPLES)
		var i: int = 0
		while i < n - 1 and t >= float(keys[i + 1][0]):
			i += 1
		var at: Array = []
		var tm: Array = []
		for k in [i - 1, i, i + 1, i + 2]:
			var j: int = posmod(int(k), n)
			at.append(keys[j])
			tm.append(float(keys[j][0]) + floorf(float(k) / float(n)))
		var t1: float = tm[1]
		var t2: float = tm[2]
		var t0: float = tm[0]
		var t3: float = tm[3]
		var w: float = (t - t1) / (t2 - t1)
		var v: Array = []
		for c in [1, 2, 3]:
			var p0: float = at[0][c]
			var p1: float = at[1][c]
			var p2: float = at[2][c]
			var p3: float = at[3][c]
			v.append(cubic_interpolate_in_time(p1, p2, p0, p3, w, t2 - t1, t0 - t1, t3 - t1))
		var x: float = v[0]
		var y: float = v[1]
		if t <= duty:
			x = 1.0 - 2.0 * t / duty
			y = 0.0
		out.append(Vector3(x, minf(y, 0.0), v[2]))
	return out

static func foot_path(run: bool, t: float) -> Vector3:
	if _run_path.is_empty():
		_run_path = _bake(RUN_KEYS, RUN_DUTY)
		_walk_path = _bake(WALK_KEYS, WALK_DUTY)
	return _along(_run_path if run else _walk_path, t)

static func _along(path: PackedVector3Array, t: float) -> Vector3:
	var u: float = fposmod(t, 1.0) * float(SAMPLES)
	var i: int = int(u) % SAMPLES
	return path[i].lerp(path[(i + 1) % SAMPLES], u - floorf(u))

# 달리기와 겨누고 걷기 사이의 발. m 이 0 이면 달리기, 1 이면 겨누고 걷기다. 딛고 있는 때와 떠 있는 때를 따로 섞으므로
# 섞이는 동안에도 딛은 발은 땅이 흐르는 만큼만 뒤로 가고, 뗀 발이 땅을 다시 밟지 않는다.
static func foot_between(t: float, m: float, duty: float) -> Vector3:
	if _stalk_path.is_empty():
		_stalk_path = _bake(STALK_KEYS, STALK_DUTY)
	t = fposmod(t, 1.0)
	if t < duty:
		var u: float = t / duty
		return Vector3(1.0 - 2.0 * u, 0.0, lerpf(foot_path(true, u * RUN_DUTY).z, _along(_stalk_path, u * STALK_DUTY).z, m))
	var w: float = (t - duty) / (1.0 - duty)
	return foot_path(true, lerpf(RUN_DUTY, 1.0, w)).lerp(_along(_stalk_path, lerpf(STALK_DUTY, 1.0, w)), m)

# 걸음을 자세에 섞는다. dist 는 이번 프레임에 앞으로 간 거리(뒷걸음이면 음수), stride 는 한 바퀴에 가는 거리.
# k 는 섞는 세기. 0 이면 서 있는 자세 그대로다.
func stride_into(s: Stance, run: bool, dist: float, stride: float, k: float, lift: float = 1.0) -> void:
	phase = fposmod(phase + dist / stride, 1.0)
	if k <= 0.0:
		return
	var duty: float = RUN_DUTY if run else WALK_DUTY
	var half: float = stride * duty * 0.5
	var a: Vector3 = foot_path(run, phase)
	var c: Vector3 = foot_path(run, phase + 0.5)
	s.ff = s.ff.lerp(Vector2(a.x * half, a.y * lift), k)
	s.fa = lerpf(s.fa, a.z, k)
	s.bf = s.bf.lerp(Vector2(c.x * half, c.y * lift), k)
	s.ba = lerpf(s.ba, c.z, k)

# 달리기와 겨누고 걷기 사이의 걸음을 자세에 섞는다. m 은 겨누고 걷는 정도, run_stride 와 stalk_stride 는 두 걸음의 한 바퀴다.
# 딛는 비율이 바뀌면 위상도 옮겨서, 딛던 발은 딛던 대로, 뜬 발은 뜬 대로 이어지게 한다.
func stride_between(s: Stance, m: float, dist: float, run_stride: float, stalk_stride: float, k: float) -> void:
	var duty: float = lerpf(RUN_DUTY, STALK_DUTY, m)
	if _duty > 0.0 and duty != _duty:
		var base: float = 0.0 if phase < 0.5 else 0.5
		var t: float = phase - base
		phase = base + (t / _duty * duty if t < _duty else duty + (t - _duty) / (0.5 - _duty) * (0.5 - duty))
	_duty = duty
	var stride: float = lerpf(run_stride, stalk_stride, m)
	phase = fposmod(phase + dist / stride, 1.0)
	if k <= 0.0:
		return
	var half: float = stride * duty * 0.5
	var a: Vector3 = foot_between(phase, m, duty)
	var c: Vector3 = foot_between(phase + 0.5, m, duty)
	s.ff = s.ff.lerp(Vector2(a.x * half, a.y), k)
	s.fa = lerpf(s.fa, a.z, k)
	s.bf = s.bf.lerp(Vector2(c.x * half, c.y), k)
	s.ba = lerpf(s.ba, c.z, k)

# 달릴 때 골반이 딛는 폭의 가운데보다 앞에 있는 거리(FORE). 뒷걸음질이면 뒤다. 돌아서는 순간에는 가던 쪽에 남았다가 새 방향으로 넘어온다.
func fore(run: bool, stride: float, ahead: float, dt: float) -> float:
	_fore = ease_to(_fore, stride * RUN_DUTY * 0.5 * FORE * signf(ahead) if run else 0.0, 14.0, dt)
	return _fore * (1.0 - 2.0 * turned * turned)

# 이번 프레임에 화면에서 옆으로 간 거리. 물리 보간 때문에 몸은 지금 속도보다 한 박자 늦게 그려진다. 속도에 dt 를 곱해 쓰면
# 출발하고 멈추는 프레임에 딛은 발이 그만큼(요원은 4픽셀) 밀린다. 도구가 손으로 돌리는 인형은 물리 박자가 없으므로 그대로 곱한다.
func gone(vx: float, dt: float) -> float:
	if not is_processing():
		return vx * dt
	var tick: int = Engine.get_physics_frames()
	if tick != _tick:
		_way.x = _way.y + vx * get_physics_process_delta_time() * float(clampi(tick - _tick - 1, 0, 4))
		_way.y = _way.x + vx * get_physics_process_delta_time()
		_tick = tick
	var now: float = lerpf(_way.x, _way.y, Engine.get_physics_interpolation_fraction())
	var d: float = now - _seen
	_seen = now
	return d

# 딛은 발을 땅에 붙인다. 서고, 출발하고, 빠르기가 바뀌는 동안에는 두 자세를 섞느라 딛은 발이 바닥을 미끄러진다.
# 그만큼을 되돌려 놓고, 어긋난 거리는 발을 들었을 때 없앤다. 서 있는데 많이 어긋났으면 한 발씩 들어 옮긴다.
# moved 는 이번 프레임에 바닥 위에서 앞으로 간 거리다. 자세를 다 만든 뒤 solve 바로 앞에서 부른다.
func plant(moved: float, dt: float, ground: bool) -> void:
	if not ground:
		for t in _treads:
			t.down = false
			t.step = 0.0
			t.off = 0.0
		return
	var far: float = 3.6 if absf(moved) < 0.2 else (14.0 if _running else 7.0)
	if stairs != null and absf(moved) < 0.2:
		far = 0.8                       # 층계에서는 발 놓을 자리가 정해져 있다
	st.ff = _treads[0].settle(st.ff, moved, dt, far if _treads[1].step <= 0.0 else 99.0)
	st.bf = _treads[1].settle(st.bf, moved, dt, far if _treads[0].step <= 0.0 else 99.0)

# ── 계단 ──────────────────────────────────────────────────
# 계단에서 몸은 비탈을 따라 매끈하게 오르내리고, 발만 디딤판에 층층이 놓인다(Flight).

const NO_RUNG: int = -1
var stairs: Flight = null            # 딛고 있거나 이제 막 딛으려는 계단
var _rungs: PackedInt32Array = PackedInt32Array([NO_RUNG, NO_RUNG])      # 발마다 딛고 있는 디딤판
var _uphill: float = 0.0             # 보는 쪽이 오르막이면 1, 내리막이면 -1
var _pair: float = 0.0               # 내리막을 보고 선 정도. 두 발을 한 디딤판에 모은다. 앞발을 아래층계에 내리면 뒷무릎이 꿇는 것처럼 꺾인다

# 주인이 어느 계단을 딛는지 읽고, 바닥을 따라 실제로 가는 빠르기를 돌려준다. 비탈에서는 옆으로 가는 거리가 속도보다 짧다.
func read_stairs(v: Vector2, dt: float) -> Vector2:
	var feet: Flight.Feet = host.get("stairs")
	stairs = feet.near if feet != null else null
	var on: bool = stairs != null and feet.on != null
	_uphill = ease_to(_uphill, -signf(stairs.slope()) * face() if on else 0.0, 10.0, dt)
	if on:
		v.x = (host as CharacterBody2D).get_position_delta().x / get_physics_process_delta_time() / bulk
	_pair = ease_to(_pair, 1.0 if on and _uphill < -0.3 and absf(v.x) < 8.0 else 0.0, 14.0, dt)
	return v

# 계단에서는 한 발에 디딤판 treads 개를 오르는 보폭으로 걷는다.
func stair_stride(flat: float, treads: float) -> float:
	return lerpf(flat, stairs.deep() * treads * 2.0 / bulk, absf(_uphill)) if stairs != null else flat

# 서 있을 때는 두 발을 이웃한 디딤판에 하나씩 놓는다. 평지처럼 벌리면 뒷발이 두 층 위에 걸려 무릎을 꿇은 것처럼 보인다.
func stand_on_stairs(s: Stance) -> void:
	if stairs == null:
		return
	var half: float = stairs.deep() * 0.5 / bulk
	s.ff.x = lerpf(s.ff.x, half, absf(_uphill))
	s.bf.x = lerpf(s.bf.x, -half, absf(_uphill))

# 오를 때는 윗몸을 숙이고 발을 앞쪽에 딛는다. 내려갈 때는 조금 젖힌다. plant 앞에서 부른다.
func climb_into() -> void:
	st.lean += 0.12 * _uphill if _uphill > 0.0 else 0.06 * _uphill
	st.ff.x += 4.0 * maxf(_uphill, 0.0)
	st.bf.x += 4.0 * maxf(_uphill, 0.0)

# 발을 디딤판 위에 놓는다. plant 뒤, solve 앞에서 부른다.
func on_treads(ground: bool) -> void:
	if stairs == null or not ground:
		_rungs.fill(NO_RUNG)
		return
	var body: CharacterBody2D = host as CharacterBody2D
	# 화면의 몸은 지난 물리 박자와 이번 물리 박자 사이에 그려진다.
	var at: Vector2 = body.global_position - body.get_position_delta() * (1.0 - Engine.get_physics_interpolation_fraction())
	st.ff = _on_tread(0, st.ff, at)
	st.bf = _on_tread(1, st.bf, at)

func _on_tread(i: int, sole: Vector2, at: Vector2) -> Vector2:
	var x: float = at.x + sole.x * bulk * face()
	var n: int = _rungs[i]
	if sole.y <= -0.6:
		_rungs[i] = NO_RUNG
		n = stairs.rung(x)
	elif n == NO_RUNG:
		n = stairs.rung(x)
		_rungs[i] = n
	# 든 발은 디딤판의 코를 이은 줄을 따라 넘어가고, 내려놓을수록 디딤판의 가운데로 간다.
	var k: float = clampf(1.0 + sole.y / 5.0, 0.0, 1.0)
	var out := Vector2((lerpf(x, stairs.middle(n, x), k) - at.x) * face() / bulk, sole.y + (lerpf(stairs.line(x), stairs.top(n), k) - at.y) / bulk)
	if _pair > 0.0:
		var m: int = stairs.rung(at.x)
		out = out.lerp(Vector2((stairs.middle(m, at.x) - at.x) * face() / bulk + 2.2 * signf(sole.x), (stairs.top(m) - at.y) / bulk), _pair)
	return out

# 출발과 멈춤과 돌아서기를 알아챈다. ahead 는 지금 앞으로 가는 빠르기(뒷걸음이면 음수), fast 는 이 걸음의 보통 빠르기다. 걸음을 섞기 전에 부른다.
# side 는 그림이 보는 쪽이다. 주인이 보는 쪽과 다르게 그리는 인물만 준다.
func stir(ahead: float, fast: float, run: bool, stride: float, ground: bool, dt: float, side: float = 0.0) -> void:
	var pace: float = absf(ahead)
	_running = run
	if side == 0.0:
		side = face()
	var duty: float = _duty if _duty > 0.0 else (RUN_DUTY if run else WALK_DUTY)
	turned = maxf(0.0, turned - dt * 6.0)
	if side != _faced:
		if _faced != 0.0:
			turned = 1.0
			lead = -lead
			about_face(duty)
		_faced = side
	go *= exp(-dt * 6.5)
	_halt_t += dt
	if ground:
		if pace > fast * 0.6 and _pace < fast * 0.25:
			go = 1.0
			if _stood:
				# 앞에 있던 발로 땅을 밀고 뒤에 있던 발이 먼저 나간다. 이동 키를 짧게 끊어 눌러 한 걸음씩 뗄 때에도 두 발이 번갈아 나간다.
				var half: float = stride * duty * 0.5
				var way: float = signf(ahead)
				var near: bool = lead * way > 0.0                # 땅에 남는 발이 보는 쪽 발인가
				var x: float = clampf(_treads[0 if near else 1].at * way, -half * 0.40, half * 0.93)
				phase = fposmod((1.0 - x * way / half) * duty * 0.5 + (0.0 if near else 0.5), 1.0)
		elif pace < fast * 0.17 and _pace > fast * 0.6 and _stood:
			_halt_t = 0.0
			lead = 1.0 if st.ff.x > st.bf.x else -1.0
	_pace = pace
	_stood = ground
	halt = exp(-_halt_t * 8.5) * cos(_halt_t * 15.0) if _halt_t < 0.8 else 0.0

# 돌아섰다. 그림이 좌우로 뒤집히므로, 땅을 딛은 발이 제자리에 남도록 걸음을 거꾸로 이어 붙이고 늘어진 것은 가던 쪽에 남긴다.
func about_face(duty: float) -> void:
	phase = fposmod(duty - phase, 1.0)
	for t in _treads:
		t.at = -t.at
		t.off = -t.off
		t.from = -t.from
	_spring_a = -_spring_a
	_spring_v = -_spring_v

# 걸음에 맞춰 윗몸을 움직인다. 지금 자세에 더하므로 서 있는 자세나 겨누는 자세를 바탕에 두고 부른다.
func sway_into(s: Stance, g: Gait, k: float) -> void:
	if k <= 0.0:
		return
	var step: float = cos(2.0 * TAU * (phase - g.low))      # 한 걸음에 한 번. 1 이면 가장 낮다
	s.hip.y += g.bob * step * k
	s.lean += g.rock * cos(2.0 * TAU * (phase - g.low - 0.02)) * k
	s.turn += g.twist * cos(TAU * (phase - g.lead)) * k
	s.hips += g.hips * cos(TAU * phase) * k

# 출발과 멈춤과 돌아서기를 몸에 싣는다. k 는 세기이고, 빠르게 달리는 요원이 1 이다.
func brace(k: float) -> void:
	# 돌아서는 순간 가슴이 보는 사람 쪽을 지나며 돌고, 몸을 낮춰 뒷발로 새 방향을 민다.
	var pivot: float = turned * turned * k
	st.turn -= pivot * 0.85
	st.hip += Vector2(-pivot * 1.6, pivot * 1.8)
	st.lean -= pivot * 0.14
	# 출발할 때는 몸을 앞으로 던지고 고개를 든다. 멈출 때는 발이 먼저 서고 윗몸이 뒤로 젖혔다가 앞으로 되돌아온다.
	st.lean += (go * 0.20 - halt * 0.34) * k
	st.hip += Vector2(go * 1.4 - absf(halt) * 1.8, go + absf(halt) * 2.4) * k
	st.head += (halt * 0.20 - go * 0.12) * k

# 뜨고 내려앉는 때를 알아챈다. 적이 함께 쓴다(요원은 두 번 뛰고 활강하므로 제 리그에서 센다). stir 보다 먼저 부른다.
func soar(v: Vector2, ground: bool, dt: float) -> void:
	lifted = ease_to(lifted, 0.0 if ground else 1.0, 30.0 if ground else 18.0, dt)
	leap = maxf(0.0, leap - dt * 6.0)
	_land_age += dt
	if ground and not _stood:
		_land_age = 0.0
		_land_force = smoothstep(60.0, 560.0, _plunge)
		if absf(v.x) > 20.0:
			phase = 0.0 if lead > 0.0 else 0.5          # 앞으로 뻗은 발이 먼저 닿는다
	elif not ground and _stood:
		if absf(v.x) > 20.0:
			lead = -1.0 if phase < 0.5 else 1.0         # 딛고 있던 발이 땅을 밀고 반대쪽 무릎이 앞으로 나간다
		if v.y < -100.0:
			leap = 1.0
	if not ground:
		_plunge = maxf(v.y, 0.0)
		sink = smoothstep(-300.0, 320.0, v.y)
	land = _land_force * _land_age * 14.0 * exp(1.0 - _land_age * 14.0) if _land_age < 0.7 else 0.0

# 공중의 몸과 내려앉는 몸을 지금 자세에 싣는다. 든 것은 그대로 들고 있다. 솟을 때는 딛던 다리로 땅을 밀어 몸을 펴고 반대쪽 무릎을
# 당긴다. 떨어질 때는 두 발을 뻗어 땅을 찾고 윗몸이 펴지며 팔이 떠오른다. 내려앉으면 무릎이 접혔다가 다시 선다.
# tall 은 떠 있을 때 골반의 높이, knee 는 무릎을 당기는 폭, loose 는 팔이 떠오르는 폭, mid 는 두 발의 가운데다.
func hover(tall: float, knee: float, loose: float, mid: float = 0.0) -> void:
	if lifted > 0.01:
		var a := Vector2(mid + lerpf(7.0, 4.8, sink), lerpf(-9.0 * knee, -2.2, sink))
		var c := Vector2(mid + lerpf(-7.0, -6.2, sink), lerpf(-2.6, -7.4 * knee, sink)).lerp(Vector2(mid - 8.4, -0.6), leap)
		var aa: float = lerpf(0.40, 0.12, sink)
		var ca: float = lerpf(0.95, 1.05, maxf(sink, leap))
		var fore: bool = lead > 0.0
		st.ff = st.ff.lerp(a if fore else c, lifted)
		st.fa = lerpf(st.fa, aa if fore else ca, lifted)
		st.bf = st.bf.lerp(c if fore else a, lifted)
		st.ba = lerpf(st.ba, ca if fore else aa, lifted)
		st.hip.y = lerpf(st.hip.y, -tall - leap * 1.4, lifted)
		st.lean += lerpf(0.18, -0.12, sink) * lifted
		st.head += lerpf(-0.10, 0.18, sink) * lifted
		st.turn += lerpf(0.12, -0.26, sink) * lifted
		st.drop += lerpf(0.9, -1.4, sink) * loose * lifted
		st.gun.y += lerpf(1.6, -3.2, sink) * loose * lifted
		st.off = st.off.lerp(hand_at(lerpf(-0.90, 1.25, sink), 0.70), lifted * loose * 0.85)
	st.hip.y += land * 5.0
	st.lean += land * 0.20
	st.head += land * 0.10

# 줄을 쏘아 발판으로 끌려 올라가는 몸(EnemyFooting). 한 손에 쥔 총은 옆으로 내리고, 빈 팔을 고리 쪽으로 뻗어 줄을 쥔다. 다리는 늘어뜨렸다가
# 발판에 이르면 무릎을 당겨 넘어선다. 고리는 제자리에 있으므로 다 올라가면 그 손이 발판을 짚고 몸을 미는 그림이 된다. solve 앞에서 부른다.
var _hang: float = 0.0
func hang(dt: float) -> void:
	var foot: Object = mind.get("foot") as Object if mind != null else null
	var on: bool = foot != null and bool(foot.get("roping"))
	_hang = ease_to(_hang, 1.0 if on else 0.0, 18.0 if on else 11.0, dt)
	if _hang < 0.01 or foot == null:
		return
	var up: float = float(foot.get("hauled")) if on else 1.0
	var over: float = smoothstep(0.62, 0.90, up)          # 발판을 넘어서는 정도
	var k: float = _hang * lifted                         # 땅에서 줄을 쏠 때는 다리가 그대로 서 있다
	st.ff = st.ff.lerp(Vector2(3.4, -3.2).lerp(Vector2(8.6, -12.5), over), k)
	st.fa = lerpf(st.fa, lerpf(0.55, 0.0, over), k)
	st.bf = st.bf.lerp(Vector2(-4.4, -5.6).lerp(Vector2(-4.0, -4.0), over), k)
	st.ba = lerpf(st.ba, lerpf(1.0, 0.7, over), k)
	st.hip.y = lerpf(st.hip.y, -25.2, k)
	st.lean = lerpf(st.lean, lerpf(-0.10, 0.42, over), _hang)
	st.head = lerpf(st.head, lerpf(-0.42, 0.0, over), _hang)
	st.turn = lerpf(st.turn, -0.30, _hang)
	st.two = lerpf(st.two, 0.0, _hang)
	st.nod = st.nod.lerp(Vector2.ZERO, _hang)
	st.gun = st.gun.lerp(hand_at(-0.22, 0.42), _hang)
	st.ga = lerpf(st.ga, 1.02, _hang)
	var r: Vector4 = _root()
	var at: Vector2 = to_local(foot.get("hook") as Vector2)
	at = Vector2((at.x - r.z) / r.x, (at.y - r.w) / r.y)
	var from: Vector2 = st.hip + shoulder.rotated(st.lean) + Vector2(1.0 + girth * (sin(FACE - st.turn) - sin(FACE)), st.drop)
	st.off = st.off.lerp((at - from).limit_length(uarm + farm - 0.4), _hang)

# 빈손의 자리(월드). 줄이 여기에서 나간다.
func glove_at() -> Vector2:
	return to_global(_on_body(tip(FARM_B, Vector2(0.0, farm))))

# 고개와 어깨가 몸통을 한 박자 뒤에서 따라오게 한다. 총을 쥔 손의 자리를 정하기 전에 부른다. soft 는 그 폭이다.
func trail(dt: float, soft: float = 1.0) -> void:
	var late: float = _jolt.follow(st.hip.y, 7.5, 0.34, dt)
	st.drop += clampf(late * 0.55 * soft, -1.7, 1.7)
	st.head += clampf(late * 0.050 * soft, -0.14, 0.14)

# 총을 어깨에 붙인다(견착). 개머리 끝이 보는 쪽 어깨 앞에 닿고, 받치는 손이 총열 덮개를 쥐고, 고개를 숙여 뺨을 개머리에 댄다.
# 몸이 먼저고 총이 따라간다. 그래서 몸을 낮추면 총구도 내려가고, 반동(push)은 총과 어깨가 함께 받는다.
# k 는 총을 올린 정도, ang 은 총의 각도, tuck 은 목이 움직일 수 있는 거리다. 기울기와 어깨를 다 정한 뒤, solve 앞에서 부른다.
const POCKET := Vector2(1.9, -0.6)   # 어깨 관절에서 개머리가 닿는 오목한 자리까지
const KNEE: float = 2.4              # 무릎 관절에서 무릎 앞면까지
func shoulder_gun(k: float, ang: float, push: float, tuck: float = 3.0) -> void:
	if k <= 0.0:
		return
	var at: Vector2 = grip_from_hip(ang, push)
	st.gun = st.gun.lerp(at - shoulder.rotated(st.lean) - Vector2(0.0, st.drop), k)
	st.ga = lerpf(st.ga, ang, k)
	st.two = lerpf(st.two, 1.0, k)
	lay_cheek(k, at, ang, tuck)

# 개머리가 어깨에 닿아 있을 때 골반에서 손잡이까지. 총의 자리가 먼저 정해진 인물은 이것을 거꾸로 써서 골반을 옮긴다(저격수).
func grip_from_hip(ang: float, push: float) -> Vector2:
	var slide: float = girth * (sin(FACE - st.turn) - sin(FACE))
	return shoulder.rotated(st.lean) + Vector2(-0.4 - slide, st.drop + 0.4 + st.turn * 0.8) + POCKET.rotated(st.lean) - (butt + Vector2(push, 0.0)).rotated(ang)

# 고개를 숙여 눈을 조준경 뒤에 댄다. at 은 골반에서 손잡이까지다.
func lay_cheek(k: float, at: Vector2, ang: float, tuck: float) -> void:
	var want: Vector2 = at + sight.rotated(ang) - neck.rotated(st.lean) - eye.rotated(st.lean * 0.25 + st.head)
	st.nod = st.nod.lerp(want.limit_length(tuck), k)

# 등짐을 옮긴다. 가슴이 돌면 몸통을 돌아 앞뒤로 밀리고, 걸음마다 한 박자 늦게 덜컥인다. solve 다음에 부른다.
# r 은 몸통 가운데에서 등짐까지, hz 는 흔들리는 빠르기(무거울수록 작다), loose 는 헐거운 정도다. 늦게 따라온 거리를 돌려준다.
func haul(r: float, hz: float, loose: float, dt: float) -> float:
	var late: float = clampf(_load.follow(st.hip.y, hz, 0.30, dt), -4.0, 4.0)
	var chest: float = bone_angle(CHEST)
	var off: float = (late - lifted * 1.8) * loose          # 떠 있는 동안에는 짐도 무게를 잃고 떠오른다
	put(PACK, tip(CHEST, Vector2(r * (cos(FACE) - cos(FACE - st.turn)), 0.0)) + Vector2(0.0, off), chest - off * 0.07)
	return late

# 위팔을 swing 만큼 들고(앞이 양수) 팔꿈치를 bend 만큼 굽혔을 때 손목의 자리. 어깨 기준이다.
func hand_at(swing: float, bend: float) -> Vector2:
	return Vector2(sin(swing), cos(swing)) * uarm + Vector2(sin(swing + bend), cos(swing + bend)) * farm

# 눈과 귀로 요원을 알아채는 적이 지금 어떤 상태인지 읽어 start, alert, look 을 옮긴다. 그런 상태가 없는 주인이면 모두 0 이다.
func read_mood(dt: float) -> void:
	var up: bool = b("startled")
	start = ease_to(start, 1.0 if up else 0.0, 30.0 if up else 9.0, dt)
	alert = ease_to(alert, 1.0 if b("alert") else 0.0, 9.0, dt)
	look = ease_to(look, clampf(f("gaze"), -0.8, 0.8), 8.0, dt)
	var pushed: bool = f("shoved") > 0.0
	if pushed and buffet < 0.2:
		_buffet_way = signf(f("_shove_v")) * face()
	buffet = ease_to(buffet, 1.0 if pushed else 0.0, 44.0 if pushed else 9.0, dt)

# 개머리에 맞아 비틀거린다. 앞에서 맞으면 윗몸이 젖혀지며 앞발이 들리고 뒷발이 바닥을 긁는다. 등 뒤에서 맞으면 앞으로 고꾸라질 듯 숙인다.
func _stagger(k: float) -> void:
	if _buffet_way < 0.0:
		st.lean -= 0.46 * k
		st.head += 0.16 * k               # 턱이 가슴에 붙는다
		st.hip += Vector2(-2.6, 2.4) * k
		st.ff = st.ff.lerp(Vector2(9.6, -3.4), k)
		st.fa = lerpf(st.fa, -0.40, k)
		st.bf = st.bf.lerp(Vector2(-10.4, 0.0), k)
		st.ba = lerpf(st.ba, 0.10, k)
		st.drop -= 1.6 * k
	else:
		st.lean += 0.52 * k
		st.head -= 0.20 * k
		st.hip += Vector2(3.0, 2.0) * k
		st.ff = st.ff.lerp(Vector2(12.0, 0.0), k)
		st.fa = lerpf(st.fa, 0.0, k)
		st.bf = st.bf.lerp(Vector2(-9.0, -2.4), k)
		st.ba = lerpf(st.ba, 0.90, k)
	st.off = st.off.lerp(hand_at(0.95 * -_buffet_way, 0.5), k * (1.0 - st.two))

func advance(delta: float) -> void:
	var down: bool = grounded()
	if down:
		_ground = global_position.y
	_stand = ease_to(_stand, 1.0 if down else 0.0, 22.0, delta)
	super.advance(delta)

func flush() -> void:
	super.flush()
	if baked != "":
		mat.set_shader_parameter("turn", st.turn)       # 구운 몸은 가슴이 돈 만큼 돌아간 장으로 바꿔 끼운다

# 다른 층의 요원을 눈과 총구로 따라간다. k 는 그럴 겨를이 있는 정도다(공격 동작을 하는 중이면 0). gun 은 총구가 따라가는 정도.
func look_after(k: float, gun: float) -> void:
	st.head += look * 0.72 * k
	st.lean += look * 0.16 * k
	st.ga += look * gun * k

# ── 쓰러짐 ────────────────────────────────────────────────

var _drop: Stance = null            # 쓰러지기 시작할 때의 자세
var _lie: Stance = Stance.new()
var _gun_at: Vector2 = Vector2.ZERO
var _gun_v: Vector2 = Vector2.ZERO
var _gun_a: float = 0.0
var _gun_w: float = 0.0
var fling: float = 1.0               # 놓친 물건이 튀어 오르는 세기. 무거운 총은 작게 한다
var disarmed: bool = false           # 들고 있던 총이 주울 수 있는 것으로 따로 떨어졌다(FallenArm). 쓰러진 몸에는 그리지 않는다
var gun_ends: PackedVector2Array = [Vector2(-3.0, -1.2), Vector2(-3.0, 1.2), Vector2(3.0, -1.2), Vector2(3.0, 1.2)]   # 떨어진 물건이 바닥에 닿는 귀퉁이들

# 뒤로(등 뒤에서 맞았으면 앞으로) 넘어가 눕고, 총은 손에서 빠져 따로 떨어진다.
func _pose_dying(t: float, dt: float) -> void:
	if _drop == null:
		_drop = Stance.new()
		_drop.copy(st)
		_gun_at = Vector2(bones[GUN].z, bones[GUN].w)
		_gun_a = bone_angle(GUN)
		_gun_v = Vector2(26.0 if _fell_forward else 40.0, -120.0) * fling
		_gun_w = (7.0 if _fell_forward else -8.0) * fling
		var reach_x: float = thigh + shin
		if _fell_forward:
			_lie.hip = Vector2(3.0, -4.8)
			_lie.lean = 1.50
			_lie.head = 0.15
			_lie.ff = Vector2(-2.0 - reach_x, -1.0)      # 엎드리면 무릎이 아래로 접히므로 다리를 곧게 편다
			_lie.fa = 1.35
			_lie.bf = Vector2(2.0 - reach_x, -0.2)
			_lie.ba = 1.2
			_lie.gun = Vector2(uarm + farm - 3.0, 1.0)
			_lie.off = Vector2(5.0, 2.0)
		else:
			_lie.hip = Vector2(-3.0, -5.2)
			_lie.lean = -1.50
			_lie.head = -0.12
			_lie.ff = Vector2(reach_x * 0.80 - 3.0, -0.2)
			_lie.fa = -0.75
			_lie.bf = Vector2(reach_x - 5.0, -0.6)
			_lie.ba = -1.1
			_lie.gun = Vector2(-3.0, 2.2)
			_lie.off = Vector2(-uarm - farm + 5.0, 2.6)
		_lie.two = 0.0
	var k: float = clampf(t / 0.40, 0.0, 1.0)
	k = k * k * (1.6 - 0.6 * k)
	st.copy(_drop)
	st.toward(_lie, k)
	# 처음에는 무릎이 꺾이고, 바닥에 닿은 뒤 한 번 작게 튄다.
	st.hip.y += sin(minf(t / 0.40, 1.0) * PI) * 3.0
	if t > 0.40:
		var after: float = t - 0.40
		var bounce: float = absf(sin(after * 17.0)) * exp(-after * 11.0)
		st.hip.y -= bounce * 2.6
		st.lean += bounce * (0.10 if not _fell_forward else -0.10)
	st.ff = _unsink(st.ff, st.fa)
	st.bf = _unsink(st.bf, st.ba)
	solve()
	var knee: float = maxf(bones[SHIN_F].w, bones[SHIN_B].w) + 2.6
	if knee > 0.0:
		st.hip.y -= knee
		solve()
	_fall_gun(dt)
	put(GUN, _gun_at, _gun_a)
	if disarmed:
		hide_bone(GUN)
	put(PACK, tip(CHEST, Vector2.ZERO), bone_angle(CHEST))
	put(BREAST, tip(CHEST, Vector2.ZERO), bone_angle(CHEST))
	if baked != "":
		# 총을 놓친 손은 팔을 따라 늘어진다.
		put(HAND_F, tip(FARM_F, Vector2(0.0, farm)), bone_angle(FARM_F) + limp)
		put(HAND_B, tip(FARM_B, Vector2(0.0, farm)), bone_angle(FARM_B) + limp)
		hide_bone(TIPS)
		var on_floor: bool = grounded() if host != null else global_position.y >= _floor - 1.0
		_stand = ease_to(_stand, 1.0 if on_floor else 0.0, 14.0, dt)
		put(SHADE, Vector2((bones[HIP].z + bones[CHEST].z) * 0.5, 0.0), 0.0, _stand * lerpf(0.9, 1.5, clampf(t / 0.45, 0.0, 1.0)))

# 놓친 총이 떨어진다. 개머리, 탄창, 조준경, 총구 가운데 먼저 닿은 귀퉁이가 튀고, 그 힘으로 총이 돌아 두 귀퉁이로 눕는다.
func _fall_gun(dt: float) -> void:
	const SPIN: float = 90.0          # 총이 돌지 않으려는 정도(길이의 제곱을 12로 나눈 값보다 조금 크게)
	_gun_v.y += 620.0 * dt
	_gun_at += _gun_v * dt
	_gun_a += _gun_w * dt
	var low := Vector2(0.0, -INF)
	for c in gun_ends:
		var r: Vector2 = c.rotated(_gun_a)
		if r.y > low.y:
			low = r
	var deep: float = _gun_at.y + low.y
	if deep <= 0.0:
		return
	_gun_at.y -= deep
	var hit: float = _gun_v.y + _gun_w * low.x
	if hit > 0.0:
		var push: float = hit * (1.28 if hit > 60.0 else 1.0) / (1.0 + low.x * low.x / SPIN)
		_gun_v.y -= push
		_gun_w -= low.x * push / SPIN
	var rub: float = pow(0.0001, dt)
	_gun_v.x *= rub
	_gun_w *= lerpf(rub, 1.0, 0.3)

# 발끝이나 뒤꿈치가 바닥 밑으로 들어간 만큼 발을 들어 올린다. 엎어질 때 발이 세워지기 때문이다.
func _unsink(sole: Vector2, ang: float) -> Vector2:
	var at: Vector2 = _ankle_of(sole, ang)
	var low: float = maxf((at + Vector2(ball + 2.4, ankle).rotated(ang)).y, (at + Vector2(-heel - 1.0, ankle).rotated(ang)).y)
	return Vector2(sole.x, sole.y - maxf(low, 0.0))

# ── 팔다리 그리기 ─────────────────────────────────────────

# 다리 하나. w 는 허벅지 위, 무릎, 종아리, 발목 굵기(반지름). plate 의 a 가 0 이면 정강이 판이 없다.
func paint_leg(p: ActorPainter, front: bool, tone: float, cloth: Color, boot: Color, w: Vector4, plate: Color = Color(0, 0, 0, 0), boot_top: float = 0.45) -> void:
	var t: int = THIGH_F if front else THIGH_B
	var s: int = SHIN_F if front else SHIN_B
	p.tone = tone
	p.sep = 0.5 if front else 0.0
	p.cloth()
	p.bone = s
	p.limb(Vector2.ZERO, Vector2(-0.3, shin - 1.5), w.z, w.w, cloth)
	p.bone = t
	p.limb(Vector2(0.0, 0.2), Vector2(0.0, thigh), w.x, w.y, cloth)
	# 장화
	p.bone = s
	var y0: float = shin * boot_top
	var k: float = w.w + 0.6
	p.shape(p.smooth([Vector2(-k, y0 + 0.5), Vector2(k - 0.4, y0), Vector2(k - 0.2, (y0 + shin) * 0.5), Vector2(k, shin + 1.0), Vector2(-k - 0.1, shin + 1.0),
			Vector2(-k - 0.1, (y0 + shin) * 0.5)], 3), boot)
	p.bone = FOOT_F if front else FOOT_B
	p.sep = 0.0
	p.shape(p.smooth([Vector2(-k - 0.1, -ankle), Vector2(k - 0.2, -ankle - 0.1), Vector2(k + 1.0, -0.5), Vector2(ball + 1.7, 0.1),
			Vector2(ball + 2.6, ankle - 1.0), Vector2(ball + 2.1, ankle), Vector2(0.4, ankle + 0.05), Vector2(-k - 0.3, ankle), Vector2(-k - 0.7, 0.4)], 3), boot)
	if plate.a > 0.0:
		p.bone = s
		p.plate(0.8)
		p.outline = false
		p.sep = 0.4 if front else 0.0
		p.shape(p.smooth([Vector2(-0.8, -2.0), Vector2(w.z - 0.5, -2.2), Vector2(w.z + 0.8, 0.6), Vector2(w.z + 0.3, shin * 0.52), Vector2(0.8, shin * 0.60), Vector2(-0.4, 2.0)], 3), plate)
		p.sep = 0.0
		p.outline = true
	p.tone = 1.0

# 팔 하나. w 는 어깨, 팔꿈치 위, 팔꿈치 아래, 손목 굵기.
func paint_arm(p: ActorPainter, front: bool, tone: float, cloth: Color, glove: Color, w: Vector4) -> void:
	p.tone = tone
	p.sep = 0.55 if front else 0.0
	p.cloth()
	p.bone = UARM_F if front else UARM_B
	p.limb(Vector2.ZERO, Vector2(0.0, uarm), w.x, w.y, cloth)
	p.bone = FARM_F if front else FARM_B
	p.limb(Vector2.ZERO, Vector2(0.0, farm - 1.0), w.z, w.w, cloth)
	p.sep = 0.0
	var k: float = w.w
	p.shape(p.smooth([Vector2(-k, farm - 2.8), Vector2(k, farm - 2.8), Vector2(k + 0.2, farm + 0.7), Vector2(0.2, farm + 1.8), Vector2(-k, farm + 0.9)], 3), glove)
	p.tone = 1.0

# 이번 프레임에 쏘았는가. 행동(EnemyBehavior.shots)이 센 횟수를 본다. 조준이 풀리는 것만으로는 쏜 것이 아니다.
func just_fired() -> bool:
	var n: int = int(mf("shots"))
	var yes: bool = _shots >= 0 and n > _shots
	_shots = n
	return yes

# 총구 불꽃. 모양은 이펙트 모음의 것이고, 여기서는 쏘는 순간과 총구의 자리와 방향만 정한다. 이펙트 층에 띄우면 뛰면서 쏠 때
# 총구에서 뒤처지기 때문에 몸에 붙인다. muzzle 은 총 기준의 총구 자리, half 는 불꽃의 반너비다.
# k 는 반동(쏜 순간 1, 곧 0)이고, 갑자기 커지면 방금 쏜 것이다.
func show_flash(muzzle: Vector2, k: float, col: Color, half: float) -> void:
	if k > _shot_k + 0.1:
		if _shot == null:
			_shot = FxSprite.new()
			_shot.name = "MuzzleFlash"
			_shot.kind = FxRecipes.K_FLARE
			_shot.life = 0.05
			add_child(_shot)
		_shot.half = Vector2(half, half * 0.8)
		_shot.tint = col
		_shot.play()
		if baked != "":
			# 구운 몸은 제 총구 불빛을 받는다. 벽과 옆에 선 인물도 함께 밝아진다.
			var at: Vector2 = to_global(_on_body(tip(GUN, muzzle) + Vector2.from_angle(st.ga) * half * 0.5))
			FxLight.flash(at, col.lerp(Color(1.0, 0.62, 0.26), 0.45), 2.0, 145.0, 0.13, 34.0, 22.0)
	_shot_k = k
	if _shot != null and _shot.visible:
		# 불꽃의 뿌리는 그림 중심에서 반너비의 0.62 만큼 뒤에 있다.
		seat(_shot, tip(GUN, muzzle) + Vector2.from_angle(st.ga) * half * 0.62, st.ga)

# 인물 기준 좌표를 이 노드의 좌표로 옮긴다. 셰이더의 root 와 같은 계산이다.
func _on_body(at: Vector2) -> Vector2:
	var r: Vector4 = _root()
	return Vector2(at.x * r.x + r.z, at.y * r.y + r.w)

# st 를 뼈로 옮긴다.
func solve() -> void:
	if buffet > 0.01 and _dying < 0.0:
		_stagger(buffet)
	if flung != null and _dying < 0.0:
		_be_thrown()
	elif _shelter > 0.0 and _shelter < 1.0:
		_step_feet(_shelter)
	var fr: Vector2 = _ankle_of(st.ff, st.fa)
	var bk: Vector2 = _ankle_of(st.bf, st.ba)
	var full: float = thigh + shin - 0.15
	var hip: Vector2 = st.hip
	var half: float = hip_gap * 0.5 + st.hips
	# 딛고 있는 발이 엉덩이 관절에서 너무 멀면 골반을 낮춘다. 다리가 늘어나거나 발이 뜨지 않게 한다.
	var dx: float = absf(fr.x - hip.x - half)
	if st.ff.y > -0.5 and dx < full:
		hip.y = maxf(hip.y, fr.y - sqrt(full * full - dx * dx))
	dx = absf(bk.x - hip.x + half)
	if st.bf.y > -0.5 and dx < full:
		hip.y = maxf(hip.y, bk.y - sqrt(full * full - dx * dx))
	var hf: Vector2 = hip + Vector2(half, 0.0)
	var hb: Vector2 = hip - Vector2(half, 0.0)
	put(FOOT_F, reach(THIGH_F, SHIN_F, hf, fr, thigh, shin, 1.0), st.fa)
	put(FOOT_B, reach(THIGH_B, SHIN_B, hb, bk, thigh, shin, 1.0), st.ba)
	# 꿇은 무릎이 바닥을 뚫지 않게, 뚫은 만큼 발을 몸 쪽으로 당겨 다시 푼다.
	if _stand > 0.5:
		for i in 2:
			var under: float = bones[SHIN_B].w + KNEE
			if under <= 0.0:
				break
			bk.x += under * 1.1
			put(FOOT_B, reach(THIGH_B, SHIN_B, hb, bk, thigh, shin, 1.0), st.ba)
	put(HIP, hip, st.lean * st.pel)
	put(CHEST, hip, st.lean)
	put(HEAD, tip(CHEST, neck) + st.nod, st.lean * 0.25 + st.head)
	# 가슴이 돌면 두 어깨가 앞뒤로 엇갈린다. 두 손으로 쥔 총은 가슴 앞에 남고, 한 손으로 든 총은 그 어깨를 따라간다.
	var sh: Vector2 = tip(CHEST, shoulder) + Vector2(0.0, st.drop)
	var slide: float = girth * (sin(FACE - st.turn) - sin(FACE))
	var gun_at: Vector2 = sh + st.gun - Vector2(slide * (1.0 - st.two), 0.0)
	put(GUN, gun_at, st.ga)
	var wrist: Vector2 = reach(UARM_F, FARM_F, sh + Vector2(-0.4 - slide, 0.4 + st.turn * 0.8), gun_at, uarm, farm, -1.0)
	if st.grasp > 0.001:
		put(GUN, wrist - (grip_b * st.grasp).rotated(st.ga), st.ga)      # 앞쪽 손이 총열 덮개까지 미끄러져 간 만큼 총이 손 밖으로 물러난다
	elif wrist.distance_squared_to(gun_at) > 0.05:
		put(GUN, wrist, st.ga)
	var far_sh: Vector2 = sh + Vector2(1.0 + slide, 0.2 - st.turn * 0.8)
	var hold: Vector2 = tip(GUN, grip_b * (1.0 + 0.62 * st.grasp))
	reach(UARM_B, FARM_B, far_sh, (far_sh + st.off).lerp(hold, st.two), uarm, farm, -1.0)
	if baked != "":
		# 앞쪽 손은 총 손잡이를 쥐고 뒤쪽 손은 총 밑을 받치므로 총과 같은 각도로 선다.
		if st.grasp > 0.001:
			put(HAND_F, wrist, st.ga)
		else:
			bones[HAND_F] = bones[GUN]
		put(HAND_B, tip(FARM_B, Vector2(0.0, farm)), lerp_angle(bone_angle(FARM_B) + limp, st.ga, st.two))
		bones[TIPS] = bones[HAND_B]
		if st.two < 0.5:
			hide_bone(TIPS)
		# 발밑 그늘. 두 발 가운데에 깔리고 발이 뜨면 작아져 사라진다.
		var low: float = minf(st.hip.x, minf(fr.x, bk.x))
		var far: float = maxf(st.hip.x, maxf(fr.x, bk.x))
		put(SHADE, Vector2((low + far) * 0.5 + 1.0, clampf((_ground - global_position.y) / bulk, 0.0, 60.0)), 0.0, _stand * (0.62 + (far - low) / 44.0) * clampf(1.0 - climb / 12.0, 0.0, 1.0))
		if stairs != null and _uphill != 0.0:
			# 층계에는 넓은 그늘이 깔릴 바닥이 없다. 낮은 쪽 발 밑에만 작게 깐다.
			put(SHADE, st.ff if st.ff.y > st.bf.y else st.bf, 0.0, _stand * 0.45)

# 열차에 치인 몸. 등 뒤에서 치였으면 가슴이 내밀리고 팔다리가 뒤에 남으며, 앞에서 치였으면 허리가 접히고 팔다리가 앞에 남는다.
# 날아가는 동안에는 공처럼 말아 구르고, 떨어지면 한쪽 무릎을 꿇고 바닥을 짚었다가 일어선다.
func _be_thrown() -> void:
	if _thrown.is_empty():
		for v: Array in THROWN:
			var s := Stance.new()
			s.hip = v[0]
			s.lean = v[1]
			s.head = v[2]
			s.ff = v[3]
			s.fa = v[4]
			s.bf = v[5]
			s.ba = v[6]
			s.gun = v[7]
			s.ga = v[8]
			s.off = v[9]
			s.two = 0.0
			_thrown.append(s)
	st.toward(_thrown[0 if flung.way * face() > 0.0 else 1], flung.struck())
	st.toward(_thrown[2], flung.tuck())
	st.toward(_thrown[3], flung.kneel())
	if flung.up > 0.0:
		_step_feet(flung.home)

# 깊이를 옮기는 동안 두 발을 한 번씩 뗀다. 발을 붙인 채 옮기면 미끄러지는 것으로 보인다.
func _step_feet(k: float) -> void:
	st.ff.y -= 5.0 * maxf(0.0, sin(TAU * minf(k, 0.5)))
	st.bf.y -= 5.0 * maxf(0.0, sin(TAU * clampf(k - 0.5, 0.0, 0.5)))

# 발바닥 위치와 각도에서 발목 위치. 뒤꿈치를 들면 발볼을, 발끝을 들면 뒤꿈치를 축으로 돈다.
func _ankle_of(sole: Vector2, ang: float) -> Vector2:
	var pivot := Vector2(ball, 0.0) if ang > 0.0 else Vector2(-heel, 0.0)
	return sole + pivot + (Vector2(0.0, -ankle) - pivot).rotated(ang)
