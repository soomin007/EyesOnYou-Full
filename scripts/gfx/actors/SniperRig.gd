class_name SniperRig
extends HumanRig

# 저격수. 겨자색 판초를 두르고 무릎 쏴 자세로 앉은 사람. 몸보다 긴 총이 정체성이다.
# 총이 어디를 향하는지가 곧 정보라서, 총은 판정이 쏘는 점(발에서 위로 20)을 축으로 돌고 조준선은 총구에서 시작한다.
# 쏘기 전에는 조준경 앞알이 점점 밝아진다. 멀리서 번쩍이는 조준경이 저격수를 알아보는 오래된 신호다.
# 탐조등에 눈이 부시면 총구를 발판에 떨구고 빈 팔로 눈을 가린다.

const CLOAK := Color(0.80, 0.615, 0.185)
const CLOAK_DEEP := Color(0.60, 0.44, 0.135)
const PANTS := Color(0.47, 0.375, 0.215)
const BLACK := Color(0.235, 0.215, 0.21)
const STEEL := Color(0.42, 0.415, 0.44)
const WRAP := Color(0.80, 0.745, 0.58)          # 총열에 감은 천
const EYE := Color(1.0, 0.44, 0.26)
const GLINT := Color(1.0, 0.86, 0.70)

const AXIS := Vector2(0.0, -20.0)       # 판정이 쏘는 점
const GRIP_ALONG: float = 7.0           # 축에서 손잡이까지
const MUZZLE_X: float = 30.5            # 손잡이에서 총구까지
const REACH: float = GRIP_ALONG + MUZZLE_X   # 축에서 총구까지. 쏘는 쪽이 궤적을 여기서 시작한다

var _side: float = 0.0                  # 바라보는 쪽. 겨누는 동안에는 표적을 따라 돌아선다
var _aim: float = 0.0
var _ang: float = 0.24
var _kick: float = 0.0
var _walk: float = 0.0
var _prog: float = 0.0
var _glare: float = 0.0                 # 눈이 부신 정도(0~1)
var _up: Stance = Stance.new()
var _shy: Stance = Stance.new()
var _creep: Gait = Gait.new(0.8, 0.05, 0.050, 0.36, 0.50, 1.4)      # 몸을 낮춘 살금걸음. 머리 높이는 그대로 두고 어깨만 번갈아 나간다

func _init() -> void:
	head_top = -37.0
	middle = -18.0
	thigh = 11.6
	shin = 10.8
	neck = Vector2(0.8, -13.6)
	shoulder = Vector2(-0.2, -11.4)
	uarm = 7.4
	farm = 7.4
	hip_gap = 2.4
	grip_b = Vector2(6.6, -0.2)
	butt = Vector2(-10.8, -1.0)
	fling = 0.4
	gun_ends = [Vector2(-11.0, -3.2), Vector2(-11.0, 2.5), Vector2(30.5, -0.6), Vector2(30.5, -3.5), Vector2(4.2, 3.4), Vector2(3.6, -7.7), Vector2(10.7, -7.6), Vector2(-1.6, 3.9)]
	sight = Vector2(-3.0, -6.8)
	eye = Vector2(3.8, -4.2)

func _sheet() -> String:
	return "sniper"

func _paint_baked(p: BakedPainter) -> void:
	p.bone = SHADE
	p.shade(Vector2(0.0, 0.7), 25.0, 3.8, 0.80)
	p.part("sleeve", UARM_B, FARM_B, uarm, -6.5, 1.9)
	p.part("palm", FARM_B, HAND_B, farm, -4.5, 1.2)
	p.part("leg", THIGH_B, SHIN_B, thigh, -4.5)
	p.part("boot", SHIN_B, FOOT_B, shin, -4.5, 1.7)
	p.part("cape", TAIL, -1, 0.0, -3.0)
	p.part("torso", CHEST, HIP, 0.0, 0.0, 3.4, true)
	p.part("leg", THIGH_F, SHIN_F, thigh, 3.4, 2.6, true)
	p.part("boot", SHIN_F, FOOT_F, shin, 3.5, 1.7, true)
	p.part("hood", HEAD, -1, 0.0, 1.8, 0.0, true)
	p.part("gun", GUN, -1, 0.0, 5.4, 0.0, true)
	p.part("tips", TIPS, -1, 0.0, 6.0)
	p.part("sleeve", UARM_F, FARM_F, uarm, 7.0, 1.9, true)
	p.part("grip", FARM_F, HAND_F, farm, 7.6, 1.2, true)
	p.part("hem", CHEST, -1, 0.0, 8.2, 0.0, true)
	# 외눈에서 번지는 빛
	p.bone = HEAD
	p.glow(Vector2(3.8, -4.2), 7.0, 5.5, Color(EYE.r, EYE.g * 0.8, EYE.b * 0.7, 0.50), 2.2)
	# 조준경 앞알의 번쩍임(빛 채널 1)
	p.bone = GUN
	p.outline = false
	_paint_glint(p)

func _dress_baked() -> void:
	mat.set_shader_parameter("bars", PackedVector4Array([
		Vector4(CHEST, -13.0, -8.0, 5.4), Vector4(FARM_F, 0.0, 7.0, 2.2), Vector4(100 + GUN, -8.0, 16.0, 1.6), Vector4(HEAD, -8.0, -1.0, 5.0),
		Vector4(THIGH_F, 0.5, 11.0, 3.6), Vector4(SHIN_F, 0.0, 10.0, 2.6), Vector4(0, 0, 0, 0), Vector4(0, 0, 0, 0)]))
	mat.set_shader_parameter("bar_z", PackedVector4Array([Vector4(8.2, 7.2, 5.4, 1.8), Vector4(3.4, 3.5, 0.0, 0.0)]))
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(HEAD, 4.4, -4.2, 4.6), Vector4.ZERO]))
	mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(1.60, 0.52, 0.26, 8.0), Vector4.ZERO]))

func _paint(p: ActorPainter) -> void:
	paint_arm(p, false, 0.74, CLOAK_DEEP, BLACK, Vector4(2.3, 1.9, 2.0, 1.6))
	paint_leg(p, false, 0.74, PANTS, BLACK, Vector4(3.5, 2.6, 2.5, 1.9))
	_paint_cape(p)
	_paint_torso(p)
	paint_leg(p, true, 1.0, PANTS, BLACK, Vector4(3.5, 2.6, 2.5, 1.9), CLOAK_DEEP)
	_paint_head(p)
	_paint_gun(p)
	paint_arm(p, true, 1.0, CLOAK_DEEP, BLACK, Vector4(2.4, 2.0, 2.1, 1.7))
	_paint_hem(p)

# 등 뒤로 늘어져 땅에 닿는 판초 자락
func _paint_cape(p: ActorPainter) -> void:
	p.bone = TAIL
	p.cloth(2.2)
	p.grad(CLOAK_DEEP.darkened(0.30), Vector2(0.0, 5.0), Vector2(-4.0, 18.0))
	p.shape(p.smooth([Vector2(2.4, -2.6), Vector2(-2.6, -2.0), Vector2(-5.0, 4.0), Vector2(-7.2, 12.0), Vector2(-8.6, 17.4), Vector2(-5.2, 15.8), Vector2(-3.4, 18.4),
			Vector2(-0.8, 15.4), Vector2(2.6, 16.6), Vector2(4.4, 9.0), Vector2(4.2, 2.0)], 3), CLOAK)
	p.no_grad()
	p.outline = false
	p.stroke([Vector2(-1.2, 2.0), Vector2(-3.4, 9.0), Vector2(-4.4, 14.6)], 0.7, CLOAK_DEEP.darkened(0.25))
	p.stroke([Vector2(1.6, 3.0), Vector2(0.6, 9.0), Vector2(0.4, 14.0)], 0.7, CLOAK_DEEP.darkened(0.25))
	p.outline = true

func _paint_torso(p: ActorPainter) -> void:
	p.bone = HIP
	p.cloth(2.0)
	p.shape(p.smooth([Vector2(-4.4, -3.2), Vector2(4.0, -3.2), Vector2(4.6, 0.6), Vector2(1.4, 2.8), Vector2(-2.4, 2.8), Vector2(-4.8, 0.8)], 4), PANTS)
	p.bone = CHEST
	p.sep = 0.4
	p.cloth(2.6)
	p.shape(p.smooth([Vector2(-2.0, -14.2), Vector2(-5.2, -12.0), Vector2(-5.2, -6.0), Vector2(-4.4, -0.8), Vector2(4.2, -0.8), Vector2(5.0, -6.4), Vector2(4.6, -11.6), Vector2(2.4, -14.2)], 4), CLOAK_DEEP)
	p.sep = 0.0
	p.outline = false
	p.plate(0.6)
	p.shape(p.box(-4.8, -3.6, 4.6, -1.5, 0.5), BLACK)
	p.shape(p.box(-0.6, -4.2, 2.6, 0.4, 0.6), STEEL.darkened(0.3))
	p.outline = true

func _paint_head(p: ActorPainter) -> void:
	p.bone = HEAD
	p.sep = 0.5
	p.cloth(3.0)
	p.dome = 0.62
	# 앞으로 뾰족하게 나온 두건
	p.shape(p.smooth([Vector2(3.4, 0.4), Vector2(-1.4, 1.6), Vector2(-5.2, 0.6), Vector2(-6.0, -3.8), Vector2(-5.2, -8.2), Vector2(-1.8, -10.6), Vector2(2.4, -10.2),
			Vector2(6.2, -7.8), Vector2(6.6, -6.4), Vector2(5.0, -3.0)], 5), CLOAK)
	p.sep = 0.0
	p.plate(0.9)
	p.shape(p.smooth([Vector2(2.4, -7.6), Vector2(5.8, -6.9), Vector2(6.0, -4.8), Vector2(4.8, -1.4), Vector2(2.4, -0.4), Vector2(0.8, -2.8), Vector2(1.0, -5.8)], 4), Color(0.065, 0.055, 0.06))
	p.outline = false
	# 외눈 조준경
	p.plate(0.5)
	p.disc(Vector2(4.4, -4.4), 2.0, 2.0, STEEL.darkened(0.2))
	p.lamp(Vector2(4.8, -4.4), 1.25, EYE, 4.2, 0.6)
	p.outline = true

func _paint_gun(p: ActorPainter) -> void:
	p.bone = GUN
	p.sep = 0.4
	p.plate(0.7)
	# 개머리판, 탄창, 몸체
	p.shape(p.rounded([Vector2(-10.6, -3.5), Vector2(-3.0, -3.4), Vector2(-0.6, -2.6), Vector2(-1.2, 0.2), Vector2(-4.2, 0.2), Vector2(-6.6, -0.2), Vector2(-9.0, 2.6), Vector2(-10.9, 2.4)], 0.7), STEEL.darkened(0.22))
	p.shape(p.rounded([Vector2(2.6, -0.8), Vector2(5.0, -0.8), Vector2(5.4, 3.2), Vector2(3.0, 3.4)], 0.4), STEEL.darkened(0.4))
	# 총열. 길어서 굵기를 두 단으로 나눴다.
	p.shape(p.box(15.0, -2.7, 28.0, -1.2, 0.4), STEEL.lightened(0.08))
	p.shape(p.box(26.4, -3.5, 30.5, -0.5, 0.5), STEEL.darkened(0.12))
	p.shape(p.rounded([Vector2(-2.0, -3.7), Vector2(7.4, -3.7), Vector2(7.6, -0.3), Vector2(-1.4, -0.2)], 0.5), STEEL)
	p.shape(p.box(7.0, -3.4, 16.4, -0.7, 0.5), WRAP)
	p.outline = false
	p.sep = 0.0
	for i in 3:
		p.stroke([Vector2(9.0 + 2.6 * float(i), -3.3), Vector2(8.2 + 2.6 * float(i), -0.8)], 0.6, WRAP.darkened(0.45))
	p.stroke([Vector2(27.6, -3.3), Vector2(27.6, -0.7)], 0.5, BLACK)
	p.stroke([Vector2(29.0, -3.3), Vector2(29.0, -0.7)], 0.5, BLACK)
	p.outline = true
	# 조준경
	p.sep = 0.3
	p.shape(p.box(-0.6, -6.8, 8.0, -4.6, 0.6), STEEL.darkened(0.30))
	p.shape(p.rounded([Vector2(7.0, -7.0), Vector2(10.2, -7.7), Vector2(10.2, -3.7), Vector2(7.0, -4.4)], 0.4), STEEL.darkened(0.18))
	p.sep = 0.0
	p.outline = false
	p.shape(p.box(1.2, -4.8, 2.4, -3.6), STEEL.darkened(0.45))
	p.shape(p.box(5.4, -4.8, 6.6, -3.6), STEEL.darkened(0.45))
	_paint_glint(p)
	p.outline = true

# 조준경 앞알. 빛 채널 1 이 켜질수록 밝아진다.
func _paint_glint(p: ActorPainter) -> void:
	p.lit(1.0, 1)
	p.shape(p.box(9.8, -7.4, 10.9, -4.0, 0.4), GLINT)
	p.glow(Vector2(10.8, -5.7), 9.0, 9.0, Color(1.0, 0.62, 0.40, 0.85), 2.4)
	p.flare([Vector2(10.8, -14.0), Vector2(11.6, -6.6), Vector2(21.0, -5.7), Vector2(11.6, -4.8), Vector2(10.8, 2.6), Vector2(10.0, -4.8), Vector2(3.0, -5.7), Vector2(10.0, -6.6)],
			Vector2(10.8, -5.7), Color(1.0, 0.90, 0.78, 0.9), Color(1.0, 0.60, 0.36, 0.0))
	p.chan = 0
	p.emit = 0.0

# 어깨를 덮고 팔 위로 늘어진 판초 앞자락. 팔이 그 밑에서 나온다.
func _paint_hem(p: ActorPainter) -> void:
	p.bone = CHEST
	p.sep = 0.5
	p.cloth(2.4)
	p.dome = 0.66
	p.shape(p.smooth([Vector2(-3.8, -15.6), Vector2(1.6, -15.8), Vector2(5.4, -13.0), Vector2(7.0, -8.4), Vector2(5.6, -5.4), Vector2(3.4, -7.4), Vector2(1.6, -3.4),
			Vector2(-1.0, -5.6), Vector2(-3.4, -2.6), Vector2(-6.6, -5.4), Vector2(-6.4, -11.4)], 4), CLOAK)
	p.sep = 0.0
	p.outline = false
	p.stroke([Vector2(0.8, -14.4), Vector2(1.6, -9.4), Vector2(1.4, -5.0)], 0.6, CLOAK.darkened(0.20))
	p.stroke([Vector2(-2.2, -14.0), Vector2(-3.0, -9.0), Vector2(-3.2, -4.8)], 0.6, CLOAK.darkened(0.20))
	p.outline = true

func _pose(dt: float) -> void:
	var v: Vector2 = vel()
	var speed: float = absf(v.x)
	var ground: bool = grounded()
	if _side == 0.0:
		_side = face()
	var line: Line2D = mind.get("aim_line") as Line2D if mind != null else null
	var aiming: bool = line != null and is_instance_valid(line) and line.get_point_count() > 1
	var lock_at: Vector2 = mind.get("aim_lock_point") if mind != null else Vector2.INF
	var locked: bool = lock_at != Vector2.INF
	var want: float = 0.24 + sin(clock * 0.7) * 0.05
	if aiming:
		var to: Vector2 = line.get_point_position(1) - (host.global_position + AXIS)
		if absf(to.x) > 2.0:
			_side = signf(to.x)
		want = Vector2(to.x * _side, to.y).angle()
		# 조준선은 몸 한가운데가 아니라 총구에서 나간다. 쏘는 판정은 위치로 계산하므로 선은 그림일 뿐이다.
		var gap: float = minf(REACH, to.length() * 0.8)
		line.set_point_position(0, host.global_position + AXIS + to.normalized() * gap)
	elif speed > 5.0:
		_side = signf(v.x)
	else:
		var gaze: Variant = mind.get("gaze") if mind != null else null
		if gaze is float and not is_nan(gaze):      # 눈길의 부채꼴이 떠 있다. 총이 그 쪽을 보고 있어야 부채꼴이 총구에서 나온 것으로 보인다
			var out: Vector2 = Vector2.from_angle(gaze)
			if absf(out.x) > 0.1:
				_side = signf(out.x)
			want = clampf(Vector2(out.x * _side, out.y).angle(), -0.9, 0.9)
	var glared: bool = b("reels")
	if glared:
		_side = f("dir")                                          # 빛이 오는 쪽
		want = 0.36
	_glare = ease_to(_glare, 1.0 if glared else 0.0, 15.0 if glared else 5.0, dt)
	if just_fired():
		_kick = 1.0
	_kick = maxf(0.0, _kick - dt * 5.0)
	_aim = ease_to(_aim, 1.0 if aiming else 0.0, 16.0 if aiming else 4.0, dt)
	_ang = lerp_angle(_ang, want, 1.0 - exp(-(24.0 if aiming else 5.0) * dt))
	_walk = ease_to(_walk, clampf(speed / 25.0, 0.0, 1.0) if ground else 0.0, 9.0, dt)
	soar(v, ground, dt)
	var moved: float = gone(v.x, dt) * _side
	var stride: float = lerpf(42.0, 60.0, clampf((speed - 42.0) / 68.0, 0.0, 1.0))
	stir(v.x * _side, 42.0, false, stride, ground, dt, _side)

	# 무릎 쏴. 뒷무릎을 땅에 대고 그 발뒤꿈치에 앉고 앞무릎은 세운다. 평소에는 고개를 들어 조준경 너머로 살피고,
	# 겨누기 시작하면 몸을 숙여 눈을 조준경에 붙인다. 겨누는 동안에는 숨도 멎는다. 골반의 자리는 밑에서 총에 맞춘다.
	var breath: float = sin(clock * 1.7) * (1.0 - _aim)
	var tilt: float = clampf(_ang, -0.9, 0.9)
	_g.hip = Vector2(-9.6, -11.0)
	_g.lean = lerpf(0.42, 0.58, _aim) + breath * 0.012
	_g.head = lerpf(0.02 + tilt * 0.30, tilt * 0.85 - 0.14, _aim)
	_g.ff = Vector2(6.0, 0.0)
	_g.fa = 0.0
	_g.bf = Vector2(-16.6, -1.9)
	_g.ba = 1.15
	_g.two = 1.0
	_g.ga = _ang
	_g.turn = -0.45
	_g.nod = Vector2.ZERO
	# 자리를 옮길 때는 몸을 반쯤 일으켜 총을 낮게 들고 걷는다.
	_up.copy(_g)
	_up.hip = Vector2(-2.6, -17.8)
	_up.lean = 0.54
	_up.head = -0.20
	_up.ff = Vector2(5.0, 0.0)
	_up.bf = Vector2(-7.0, 0.0)
	_up.ba = 0.0
	_up.turn = 0.0
	_up.hips = 0.0
	stride_into(_up, false, moved, stride, 1.0 if ground else 0.0, 0.9)
	sway_into(_up, _creep, 1.0 if ground else 0.0)
	var s: float = cos(TAU * (phase - 0.54))                  # 1 이면 보는 쪽 어깨가 앞
	var thud: float = cos(2.0 * TAU * (phase - 0.11))
	st.copy(_g)
	st.toward(_up, _walk)
	if _glare > 0.0:
		# 윗몸을 뒤로 물리고 턱을 당긴 채 빈 팔을 눈앞에 든다. 빛을 피하려고 고개를 자꾸 튼다.
		_shy.copy(_g)
		_shy.lean = 0.02 + sin(clock * 2.3) * 0.03
		_shy.head = 0.30 + sin(clock * 3.1) * 0.05
		_shy.two = 0.0
		_shy.off = Vector2(9.4, -6.4 + sin(clock * 3.1 + 0.6) * 0.5)
		_shy.turn = -0.15
		st.toward(_shy, _glare)
	hover(19.6, 0.7, 0.6, -1.0)
	st.lean -= hurt * 0.30 + _kick * 0.12
	st.head -= hurt * 0.25 + _kick * 0.08
	st.hip += Vector2(-hurt * 1.4 - _kick * 0.8, 0.0)
	brace(0.5)
	trail(dt, 0.6)
	# 총을 축에 맞춘다. 손잡이 자리는 축에서 총을 따라 앞으로 나간 곳이다.
	var ga: float = st.ga - _kick * 0.13
	var drop: Vector2 = Vector2(0.0, -3.0 * _walk)
	var grip: Vector2 = AXIS + drop + Vector2(GRIP_ALONG - _kick * 4.0, 2.0).rotated(ga)
	# 걷는 동안에는 총이 축이 아니라 몸을 따라간다. 총구를 내린 채 어깨와 함께 앞뒤로 밀린다.
	var loose: float = maxf(maxf(_walk, lifted) * (1.0 - _aim), _glare)
	# 총의 자리가 정해져 있으므로 몸이 총으로 간다. 개머리가 어깨에 닿도록 골반을 옮기고, 반동은 어깨와 몸이 나누어 받는다.
	var seat: Vector2 = grip + Vector2(_kick * 1.6, 0.0).rotated(ga) - grip_from_hip(ga, 0.0)
	seat = Vector2(clampf(seat.x, -14.0, -6.0), clampf(seat.y + breath * 0.25, -14.0, -9.4))
	st.hip = st.hip.lerp(seat, (1.0 - loose) * (1.0 - hurt * 0.5))
	lay_cheek(_aim, grip - st.hip, ga, 3.4)
	var chest: Vector2 = st.hip + shoulder.rotated(st.lean) + Vector2(0.0, st.drop)
	grip = grip.lerp(chest + Vector2(3.4 + s * 1.5, 7.8 + thud * 0.8).lerp(Vector2(1.4, 9.6), _glare), loose)
	st.ga = ga + (0.10 + 0.08 * s + 0.03 * thud) * loose * (1.0 - _glare)
	st.gun = grip - chest
	plant(moved, dt, ground)
	solve()
	squash = Vector2(_side * face(), 1.0)
	var sway: float = spring(clampf(speed * 0.006, 0.0, 0.4) + clampf(v.y * 0.0012, -0.3, 0.8) + _kick * 0.35 + (thud * 0.10 + s * 0.05) * _walk, 120.0, 11.0, dt)
	put(TAIL, tip(CHEST, Vector2(-2.6, -11.2)), sway + 0.10 * _walk + sin(clock * 1.3) * 0.02)
	# 조준경 앞알. 발사가 가까울수록 밝아지고, 조준이 고정되면 활짝 번쩍인다.
	var near: float = 0.0
	if aiming:
		near = 1.0 if locked else 0.30 + 0.35 * clampf((line.width - 1.5) / 3.0, 0.0, 1.0)
	_prog = ease_to(_prog, near, 18.0, dt)
	glow.x = _prog
	show_flash(Vector2(MUZZLE_X, -2.0), _kick, Fx.ENEMY_FLASH, 30.0)

func _pose_dying(t: float, dt: float) -> void:
	super._pose_dying(t, dt)
	# 뒤로 누우면 자락이 몸 밑에 깔린다. 땅속으로 파고들지 않게 줄여서 눕힌다.
	var down: float = 0.0 if _fell_forward else smoothstep(0.1, 0.4, t)
	put(TAIL, tip(CHEST, Vector2(-2.6, -11.2)) - Vector2(0.0, 2.5 * down), bone_angle(CHEST), 1.0 - 0.55 * down)
	glow.x = 0.0
