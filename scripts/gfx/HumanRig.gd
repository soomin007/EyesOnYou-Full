class_name HumanRig
extends ActorRig

# 사람형 인물의 뼈대와 걸음걸이. 요원, 정찰병, 저격수, 자폭병, 방패병, 유탄병, 호출병이 함께 쓴다.
#
# 자세는 Stance 하나로 적는다. 발 위치와 골반과 총 위치를 정하면 무릎과 팔꿈치는 reach 가 푼다.
# 걸음은 시간이 아니라 움직인 거리로 진행한다. 딛고 있는 발은 땅이 흐르는 만큼만 뒤로 가므로 미끄러지지 않는다.

const LIMP: float = 1.05            # 아무것도 쥐지 않은 손이 아래팔에서 꺾인 각도(구운 몸)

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
var ball: float = 3.4               # 발목에서 발볼까지
var heel: float = 2.2

var st: Stance = Stance.new()       # 이번 프레임에 그릴 자세
var start: float = 0.0              # 요원을 막 알아채고 움찔한 정도. 느낌표가 떠 있는 동안 1 이다
var alert: float = 0.0              # 싸울 태세를 갖춘 정도. 요원을 알고 있는 동안 1 이다
var look: float = 0.0               # 다른 층에 있는 요원을 보는 각도. 아래가 양수다
var _shot: FxSprite = null          # 총구 불꽃. 처음 쏠 때 만든다
var _shot_k: float = 0.0            # 직전 프레임의 반동
var _shots: int = -1                # 마지막으로 본 발사 횟수
var phase: float = 0.0              # 걸음 위상 0~1
var _stand: float = 1.0             # 땅을 딛고 있는 정도. 발밑 그늘의 크기다
var _ground: float = 0.0            # 마지막으로 딛은 바닥의 높이(월드). 뛰어오르면 그늘은 바닥에 남아 사라진다
var _g: Stance = Stance.new()       # 땅에 있을 때
var _a: Stance = Stance.new()       # 섞을 다른 자세

# 달리기와 걷기에서 한 발이 그리는 길. x 는 딛는 폭의 절반을 1 로, y 는 다리 길이 24 기준 픽셀, z 는 발 각도.
# 앞부분(duty)은 땅을 딛고 있어 x 가 곧게 뒤로 간다.
const RUN_DUTY: float = 0.25
const RUN_KEYS: Array = [
	[0.00, 1.00, 0.0, -0.28], [0.06, 0.52, 0.0, 0.0], [0.15, -0.20, 0.0, 0.05], [0.25, -1.00, 0.0, 0.78],
	[0.36, -1.42, -9.0, 1.45], [0.48, -0.95, -13.2, 1.35], [0.60, 0.12, -11.6, 0.80], [0.74, 1.10, -8.6, 0.10],
	[0.88, 1.46, -4.2, -0.30],
]
const WALK_DUTY: float = 0.60
const WALK_KEYS: Array = [
	[0.00, 1.00, 0.0, -0.32], [0.08, 0.733, 0.0, 0.0], [0.38, -0.267, 0.0, 0.0], [0.60, -1.00, 0.0, 0.62],
	[0.70, -0.92, -4.2, 0.80], [0.80, -0.10, -4.4, 0.35], [0.90, 0.78, -3.0, -0.10],
]
const SAMPLES: int = 64
static var _run_path: PackedVector3Array = PackedVector3Array()
static var _walk_path: PackedVector3Array = PackedVector3Array()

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
	var path: PackedVector3Array = _run_path if run else _walk_path
	var u: float = fposmod(t, 1.0) * float(SAMPLES)
	var i: int = int(u) % SAMPLES
	return path[i].lerp(path[(i + 1) % SAMPLES], u - floorf(u))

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

# 눈과 귀로 요원을 알아채는 적이 지금 어떤 상태인지 읽어 start, alert, look 을 옮긴다. 그런 상태가 없는 주인이면 모두 0 이다.
func read_mood(dt: float) -> void:
	var up: bool = b("startled")
	start = ease_to(start, 1.0 if up else 0.0, 30.0 if up else 9.0, dt)
	alert = ease_to(alert, 1.0 if b("alert") else 0.0, 9.0, dt)
	look = ease_to(look, clampf(f("gaze"), -0.8, 0.8), 8.0, dt)

func advance(delta: float) -> void:
	var down: bool = grounded()
	if down:
		_ground = global_position.y
	_stand = ease_to(_stand, 1.0 if down else 0.0, 22.0, delta)
	super.advance(delta)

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

# 뒤로(등 뒤에서 맞았으면 앞으로) 넘어가 눕고, 총은 손에서 빠져 따로 떨어진다.
func _pose_dying(t: float, dt: float) -> void:
	if _drop == null:
		_drop = Stance.new()
		_drop.copy(st)
		_gun_at = Vector2(bones[GUN].z, bones[GUN].w)
		_gun_a = bone_angle(GUN)
		_gun_v = Vector2(26.0 if _fell_forward else 40.0, -120.0)
		_gun_w = 7.0 if _fell_forward else -8.0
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
	_gun_v.y += 620.0 * dt
	_gun_at += _gun_v * dt
	_gun_a += _gun_w * dt
	if _gun_at.y > -1.2:
		_gun_at.y = -1.2
		_gun_v = Vector2(_gun_v.x * 0.4, -_gun_v.y * 0.28 if _gun_v.y > 60.0 else 0.0)
		_gun_w *= 0.3
		_gun_a = lerpf(_gun_a, roundf(_gun_a / PI) * PI, 0.5)
	put(GUN, _gun_at, _gun_a)
	if baked != "":
		# 총을 놓친 손은 팔을 따라 늘어진다.
		put(HAND_F, tip(FARM_F, Vector2(0.0, farm)), bone_angle(FARM_F) + LIMP)
		put(HAND_B, tip(FARM_B, Vector2(0.0, farm)), bone_angle(FARM_B) + LIMP)
		hide_bone(TIPS)
		var on_floor: bool = grounded() if host != null else global_position.y >= _floor - 1.0
		_stand = ease_to(_stand, 1.0 if on_floor else 0.0, 14.0, dt)
		put(SHADE, Vector2((bones[HIP].z + bones[CHEST].z) * 0.5, 0.0), 0.0, _stand * lerpf(0.9, 1.5, clampf(t / 0.45, 0.0, 1.0)))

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
	var k: Vector2 = unscale()
	return Vector2((at.x * squash.x + shift.x) * k.x, (at.y * squash.y + shift.y) * k.y)

# st 를 뼈로 옮긴다.
func solve() -> void:
	var fr: Vector2 = _ankle_of(st.ff, st.fa)
	var bk: Vector2 = _ankle_of(st.bf, st.ba)
	var full: float = thigh + shin - 0.15
	var hip: Vector2 = st.hip
	# 딛고 있는 발이 골반에서 너무 멀면 골반을 낮춘다. 다리가 늘어나거나 발이 뜨지 않게 한다.
	for pair in [[fr, st.ff.y], [bk, st.bf.y]]:
		var ft: Vector2 = pair[0]
		if float(pair[1]) > -0.5:
			var dx: float = absf(ft.x - hip.x)
			if dx < full:
				hip.y = maxf(hip.y, ft.y - sqrt(full * full - dx * dx))
	var hf: Vector2 = hip + Vector2(hip_gap * 0.5, 0.0)
	var hb: Vector2 = hip - Vector2(hip_gap * 0.5, 0.0)
	put(FOOT_F, reach(THIGH_F, SHIN_F, hf, fr, thigh, shin, 1.0), st.fa)
	put(FOOT_B, reach(THIGH_B, SHIN_B, hb, bk, thigh, shin, 1.0), st.ba)
	put(HIP, hip, st.lean * 0.35)
	put(CHEST, hip, st.lean)
	put(HEAD, tip(CHEST, neck), st.lean * 0.25 + st.head)
	var sh: Vector2 = tip(CHEST, shoulder)
	var gun_at: Vector2 = sh + st.gun
	put(GUN, gun_at, st.ga)
	var wrist: Vector2 = reach(UARM_F, FARM_F, sh + Vector2(-0.4, 0.4), gun_at, uarm, farm, -1.0)
	if wrist.distance_squared_to(gun_at) > 0.05:
		put(GUN, wrist, st.ga)
	var far_sh: Vector2 = sh + Vector2(1.0, 0.2)
	var hold: Vector2 = tip(GUN, grip_b)
	reach(UARM_B, FARM_B, far_sh, (far_sh + st.off).lerp(hold, st.two), uarm, farm, -1.0)
	if baked != "":
		# 앞쪽 손은 총 손잡이를 쥐고 뒤쪽 손은 총 밑을 받치므로 총과 같은 각도로 선다.
		put(HAND_F, Vector2(bones[GUN].z, bones[GUN].w), st.ga)
		put(HAND_B, tip(FARM_B, Vector2(0.0, farm)), lerp_angle(bone_angle(FARM_B) + LIMP, st.ga, st.two))
		bones[TIPS] = bones[HAND_B]
		if st.two < 0.5:
			hide_bone(TIPS)
		# 발밑 그늘. 두 발 가운데에 깔리고 발이 뜨면 작아져 사라진다.
		var low: float = minf(st.hip.x, minf(fr.x, bk.x))
		var far: float = maxf(st.hip.x, maxf(fr.x, bk.x))
		put(SHADE, Vector2((low + far) * 0.5 + 1.0, clampf(_ground - global_position.y, 0.0, 60.0)), 0.0, _stand * (0.62 + (far - low) / 44.0))

# 발바닥 위치와 각도에서 발목 위치. 뒤꿈치를 들면 발볼을, 발끝을 들면 뒤꿈치를 축으로 돈다.
func _ankle_of(sole: Vector2, ang: float) -> Vector2:
	var pivot := Vector2(ball, 0.0) if ang > 0.0 else Vector2(-heel, 0.0)
	return sole + pivot + (Vector2(0.0, -ankle) - pivot).rotated(ang)
