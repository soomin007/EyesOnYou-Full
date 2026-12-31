class_name BomberRig
extends HumanRig

# 자폭병. 회보라 방진복에 방독면을 쓴 작은 사람이 제 몸만 한 붉은 폭약 통을 등에 지고 구부정하게 달린다.
# 등짐이 머리보다 높아서 "저 사람은 위험한 것을 나르고 있다"가 실루엣에서 먼저 읽힌다.
# 통 꼭대기의 도화선 등이 평소에는 천천히, 터지기 직전에는 점점 크게 빛난다. 총에 맞으면 두 팔을 허우적거리며 몇 걸음 더 오다가 터진다.

const SUIT := Color(0.475, 0.42, 0.545)
const SUIT_DEEP := Color(0.33, 0.285, 0.39)
const BLACK := Color(0.215, 0.195, 0.25)
const CHARGE := Color(0.90, 0.215, 0.165)
const CHARGE_DEEP := Color(0.66, 0.135, 0.13)
const HAZARD := Color(0.98, 0.78, 0.22)
const EYE := Color(1.0, 0.36, 0.26)
const FUSE := Color(1.0, 0.44, 0.20)

const ROAM: int = 0
const STALK: int = 1
const ARM: int = 2
const LIT: int = 3
const DANGER: int = X0          # 터지기 직전 등짐 둘레에 커지는 붉은 빛
const LAMP := Vector2(-9.2, -24.4)      # 통 꼭대기의 도화선 등

var _walk: float = 0.0
var _rush: float = 0.0
var _arm: float = 0.0
var _arm_full: float = 0.0
var _burn: float = 0.0          # 총에 맞아 등짐에 불이 붙은 정도
var _heat: float = 0.0
var _dash: float = 0.0
var _arm_pose: Stance = Stance.new()
var _trudge: Gait = Gait.new(1.5, 0.05, 0.055, 0.36, 0.50, 1.2)     # 짐에 눌린 종종걸음
var _scurry: Gait = Gait.new(2.0, 0.125, 0.080, 0.50, 0.30, 1.4)    # 쫓아올 때

func _init() -> void:
	head_top = -43.0
	middle = -20.0
	flash_gain = 0.5            # 주인이 몸 전체를 빠르게 붉게 껐다 켜므로 세기를 반으로 줄이고, 급한 정도는 등이 말하게 한다
	thigh = 9.4
	shin = 8.6
	ankle = 2.2
	neck = Vector2(1.0, -11.0)
	shoulder = Vector2(0.4, -9.2)
	uarm = 6.2
	farm = 6.2
	hip_gap = 2.6
	ball = 3.0
	heel = 2.0
	_arm_pose.hip = Vector2(-2.0, -12.0)
	_arm_pose.lean = 0.50
	_arm_pose.head = -0.42
	_arm_pose.ff = Vector2(6.5, 0.0)
	_arm_pose.bf = Vector2(-6.5, 0.0)
	_arm_pose.ba = 0.4
	_arm_pose.gun = Vector2(6.0, -4.0)
	_arm_pose.ga = -0.5
	_arm_pose.off = Vector2(-5.0, 4.5)
	_arm_pose.two = 0.0

func _sheet() -> String:
	return "bomber"

func _paint_baked(p: BakedPainter) -> void:
	p.bone = SHADE
	p.shade(Vector2(0.0, 0.7), 22.0, 3.6, 0.80)
	# 터지기 직전의 빛
	p.bone = DANGER
	p.glow(Vector2.ZERO, 30.0, 30.0, Color(1.0, 0.26, 0.12, 0.55), 1.8, 20, 5)
	p.tone = 0.95
	p.part("sleeve", UARM_B, FARM_B, uarm, -6.5, 1.8)
	p.part("open", FARM_B, HAND_B, farm, -6.0, 1.1)
	p.part("leg", THIGH_B, SHIN_B, thigh, -4.5, 2.4)
	p.part("boot", SHIN_B, FOOT_B, shin, -4.5, 1.6)
	p.tone = 1.0
	p.part("pack", PACK, -1, 0.0, -1.5)
	p.part("torso", CHEST, HIP, 0.0, 0.0, 3.0, true)
	p.part("leg", THIGH_F, SHIN_F, thigh, 3.4, 2.4, true)
	p.part("boot", SHIN_F, FOOT_F, shin, 3.5, 1.6, true)
	p.part("belt", HIP, -1, 0.0, 4.2, 0.0, true)
	p.part("head", HEAD, -1, 0.0, 1.8, 0.0, true)
	p.part("switch", GUN, -1, 0.0, 6.4)
	p.part("sleeve", UARM_F, FARM_F, uarm, 7.0, 1.8, true)
	p.part("fist", FARM_F, HAND_F, farm, 7.6, 1.1, true)
	p.bone = HEAD
	p.glow(Vector2(4.4, -4.6), 7.5, 6.5, Color(EYE.r, EYE.g * 0.8, EYE.b * 0.7, 0.46), 2.2)
	# 통 꼭대기의 도화선 등과 손에 쥔 단추(빛 채널 1)
	p.outline = false
	p.chan = 1
	p.bone = PACK
	p.lamp(LAMP, 1.9, FUSE, 5.2, 0.85)
	p.bone = GUN
	p.lamp(Vector2(0.0, -4.0), 1.0, FUSE, 3.6, 0.7)
	p.chan = 0

func _dress_baked() -> void:
	mat.set_shader_parameter("bars", PackedVector4Array([
		Vector4(UARM_F, -1.0, 6.0, 2.8), Vector4(FARM_F, 0.0, 6.0, 2.2), Vector4(HEAD, -7.0, -1.0, 4.8), Vector4(THIGH_F, 0.5, 9.0, 3.2),
		Vector4(SHIN_F, 0.0, 8.4, 2.6), Vector4(CHEST, -11.0, -2.0, 4.8), Vector4(0, 0, 0, 0), Vector4(0, 0, 0, 0)]))
	mat.set_shader_parameter("bar_z", PackedVector4Array([Vector4(7.0, 7.0, 1.8, 3.4), Vector4(3.5, 0.0, 0.0, 0.0)]))
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(HEAD, 5.2, -4.6, 5.0), Vector4(PACK, LAMP.x, LAMP.y, 4.0)]))
	_shine_lamps()

# 도화선 등이 밝아지는 만큼 통과 두건도 물든다
func _shine_lamps() -> void:
	mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(1.45, 0.36, 0.24, 8.0), Vector4(2.1 * glow.x, 0.80 * glow.x, 0.28 * glow.x, 9.0 + 9.0 * _heat)]))

func _paint(p: ActorPainter) -> void:
	paint_arm(p, false, 0.74, SUIT, BLACK, Vector4(2.2, 1.9, 2.0, 1.7))
	paint_leg(p, false, 0.74, SUIT, BLACK, Vector4(3.1, 2.4, 2.4, 1.9))
	_paint_pack(p)
	paint_leg(p, true, 1.0, SUIT, BLACK, Vector4(3.1, 2.4, 2.4, 1.9), SUIT_DEEP)
	_paint_torso(p)
	_paint_head(p)
	_paint_switch(p)
	paint_arm(p, true, 1.0, SUIT, BLACK, Vector4(2.3, 2.0, 2.1, 1.7))

func _paint_pack(p: ActorPainter) -> void:
	# 터지기 직전의 빛
	p.bone = DANGER
	p.glow(Vector2.ZERO, 30.0, 30.0, Color(1.0, 0.26, 0.12, 0.55), 1.8, 20, 5)
	p.bone = PACK
	# 통 두 개. 뒤엣것이 어깨 위로 더 솟는다.
	p.sep = 0.5
	for i in 2:
		var x: float = -12.6 + 5.2 * float(i)
		var top: float = -20.6 + 2.6 * float(i)
		p.plate(2.6)
		p.puff = 0.95
		p.dome = 0.35
		p.shape(p.rounded([Vector2(x, top), Vector2(x + 7.4, top), Vector2(x + 7.4, 1.6), Vector2(x, 1.6)], 1.8), CHARGE if i == 0 else CHARGE.darkened(0.06))
		p.outline = false
		p.plate(0.6)
		p.shape(p.box(x + 0.1, top + 3.2, x + 7.3, top + 4.7, 0.2), CHARGE_DEEP)
		# 노랑과 검정 빗금 띠
		p.shape(p.box(x + 0.1, -9.0, x + 7.3, -4.8, 0.2), HAZARD)
		for k in 3:
			var sx: float = x + 0.3 + 2.5 * float(k)
			p.shape(PackedVector2Array([Vector2(sx, -4.8), Vector2(sx + 1.2, -4.8), Vector2(sx + 2.6, -9.0), Vector2(sx + 1.4, -9.0)]), BLACK)
		p.outline = true
	p.sep = 0.3
	p.plate(0.7)
	p.shape(p.box(-12.0, -23.2, -6.4, -20.2, 0.6), BLACK)
	p.shape(p.box(-6.2, -20.4, -1.2, -17.6, 0.6), BLACK)
	p.sep = 0.0
	# 도화선 등
	p.chan = 1
	p.lamp(LAMP, 1.9, FUSE, 5.2, 0.85)
	p.chan = 0
	p.outline = true

func _paint_torso(p: ActorPainter) -> void:
	p.bone = HIP
	p.cloth(2.0)
	p.shape(p.smooth([Vector2(-4.2, -3.0), Vector2(4.0, -3.0), Vector2(4.4, 0.6), Vector2(1.4, 2.6), Vector2(-2.4, 2.6), Vector2(-4.6, 0.8)], 4), SUIT)
	p.bone = CHEST
	p.sep = 0.4
	p.cloth(2.6)
	p.shape(p.smooth([Vector2(-1.8, -11.8), Vector2(-4.6, -9.8), Vector2(-4.8, -5.0), Vector2(-4.2, -0.4), Vector2(4.0, -0.4), Vector2(5.2, -4.6), Vector2(5.0, -9.4), Vector2(2.6, -11.8)], 4), SUIT)
	p.sep = 0.0
	p.outline = false
	# 등짐을 멘 끈과 허리띠
	p.stroke([Vector2(-2.6, -11.0), Vector2(1.6, -9.0), Vector2(3.0, -4.6), Vector2(-0.6, -1.2)], 1.5, BLACK)
	p.shape(p.box(-4.4, -2.4, 4.4, -0.6, 0.4), BLACK)
	p.outline = true

func _paint_head(p: ActorPainter) -> void:
	p.bone = HEAD
	p.sep = 0.5
	p.cloth(3.0)
	p.dome = 0.62
	p.shape(p.smooth([Vector2(2.6, 1.0), Vector2(-2.2, 1.4), Vector2(-5.0, -1.4), Vector2(-5.2, -5.8), Vector2(-2.4, -9.0), Vector2(2.0, -9.2), Vector2(5.0, -6.8), Vector2(5.2, -2.6)], 5), SUIT.lightened(0.08))
	# 방독면. 앞으로 튀어나온 정화통과 둥근 외눈
	p.plate(0.9)
	p.shape(p.smooth([Vector2(1.6, -7.2), Vector2(5.2, -6.6), Vector2(6.4, -3.6), Vector2(5.4, -0.6), Vector2(2.4, 0.4), Vector2(0.6, -2.4)], 4), BLACK)
	p.shape(p.rounded([Vector2(4.4, -2.2), Vector2(8.6, -1.4), Vector2(8.0, 1.8), Vector2(3.8, 1.0)], 0.7), Color(0.44, 0.42, 0.48))
	p.sep = 0.0
	p.outline = false
	p.stroke([Vector2(7.0, -1.6), Vector2(6.4, 1.4)], 0.5, BLACK)
	p.disc(Vector2(3.8, -4.6), 2.3, 2.3, Color(0.46, 0.44, 0.50))
	p.lamp(Vector2(4.0, -4.6), 1.6, EYE, 3.6, 0.6)
	p.outline = true

# 손에 쥔 기폭 단추
func _paint_switch(p: ActorPainter) -> void:
	p.bone = GUN
	p.plate(0.5)
	p.shape(p.rounded([Vector2(-1.2, -3.6), Vector2(1.2, -3.6), Vector2(1.1, 2.4), Vector2(-1.1, 2.4)], 0.5), BLACK)
	p.chan = 1
	p.lamp(Vector2(0.0, -4.0), 1.0, FUSE, 3.6, 0.7)
	p.chan = 0

func _pose(dt: float) -> void:
	var v: Vector2 = vel()
	var fwd: float = v.x * face()
	var state: int = int(mf("state"))
	var ground: bool = grounded()
	soar(v, ground, dt)
	_rush = ease_to(_rush, 1.0 if state == STALK or state == LIT else 0.0, 10.0, dt)
	_burn = ease_to(_burn, 1.0 if state == LIT else 0.0, 20.0, dt)
	_arm = ease_to(_arm, 1.0 if state == ARM else 0.0, 18.0, dt)
	_dash = ease_to(_dash, 1.0 if mb("sprinting") else 0.0, 12.0, dt)
	read_mood(dt)
	# 남은 시간은 무장을 시작할 때의 값을 기준으로 센다.
	var left: float = mf("state_timer")
	if state == ARM or state == LIT:
		_arm_full = maxf(_arm_full, left)
		_heat = 1.0 - left / maxf(_arm_full, 0.01)
	else:
		_arm_full = 0.0
		_heat = maxf(0.0, _heat - dt * 4.0)
	_walk = ease_to(_walk, clampf(absf(fwd) / 30.0, 0.0, 1.0) if ground else 0.0, 12.0, dt)
	var moved: float = gone(v.x, dt) * face()
	var run: bool = _rush > 0.5
	var stride: float = lerpf(58.0, 74.0, _dash) if run else 34.0
	stir(fwd, lerpf(150.0, 222.0, _dash) if run else 56.0, run, stride, ground, dt)

	# 짐이 무거워 늘 앞으로 숙이고 있다. 숨이 가쁘다.
	var breath: float = sin(clock * 4.4)
	_g.hip = Vector2(-1.0, -17.2 + breath * 0.35)
	_g.lean = 0.42 + breath * 0.018
	_g.head = -0.26
	_g.ff = Vector2(4.6, 0.0)
	_g.fa = 0.0
	_g.bf = Vector2(-5.0, 0.0)
	_g.ba = 0.0
	_g.gun = Vector2(6.6, 3.6 + breath * 0.2)
	_g.ga = 0.1
	_g.off = Vector2(-1.0, 7.6)
	_g.two = 0.0
	_g.turn = 0.0
	_g.hips = 0.0
	_g.drop = 0.0
	if lead < 0.0:
		_g.swap_feet()
	if ground:
		stride_into(_g, run, moved, stride, _walk, lerpf(0.72, 0.9, _dash) if run else 0.8)
	var s: float = cos(TAU * (phase - (0.32 if run else 0.54)))      # 1 이면 보는 쪽 팔이 앞, -1 이면 뒤
	var thud: float = cos(2.0 * TAU * (phase - (0.17 if run else 0.11)))
	_g.hip = _g.hip.lerp(Vector2(-0.4 + fore(run, stride, fwd, dt), lerpf(-16.6, -16.9, _rush)), _walk)
	_g.lean = lerpf(_g.lean, lerpf(0.48, 0.70, _rush), _walk)
	_g.head = lerpf(_g.head, lerpf(-0.28, -0.46, _rush), _walk)
	# 단추를 쥔 손은 배 앞에서 짧게, 빈손은 크게 젓는다.
	_g.off = _g.off.lerp(hand_at(-0.12 - 0.68 * s, 0.62 - 0.26 * s).lerp(hand_at(-0.18 - 1.05 * s, 1.35 - 0.30 * s), _rush), _walk)
	_g.gun = _g.gun.lerp(hand_at(0.12 + 0.34 * s, 1.50 + 0.14 * s - 0.10 * thud).lerp(hand_at(0.05 + 0.62 * s, 1.66 + 0.20 * s - 0.10 * thud), _rush), _walk)
	sway_into(_g, _trudge, _walk * (1.0 - _rush))
	sway_into(_g, _scurry, _walk * _rush)

	st.copy(_g)
	hover(18.8, 0.7, 0.9)
	look_after(1.0 - _arm, 0.0)
	# 막 알아챘다. 고개를 번쩍 들고 두 손이 올라간다.
	st.hip += Vector2(-0.8, -1.8) * start
	st.lean -= 0.20 * start
	st.head -= 0.10 * start
	st.gun = st.gun.lerp(Vector2(6.8, -0.6), start)
	st.off = st.off.lerp(Vector2(5.0, 1.0), start)
	# 달려들 때는 몸을 더 던지고 뒤쪽 손을 앞으로 뻗는다.
	st.lean += 0.12 * _dash * _walk
	st.head -= 0.12 * _dash * _walk
	st.off = st.off.lerp(Vector2(9.0 - s * 2.4, 0.6 + thud * 1.2), _dash * _walk)
	st.toward(_arm_pose, _arm)
	# 무장한 채 미끄러지는 동안에는 뒤로 버틴다.
	var skid: float = clampf(absf(fwd) / 180.0, 0.0, 1.0) * _arm
	st.hip.x -= 3.0 * skid
	st.lean -= 0.62 * skid
	st.ff.x += 4.0 * skid
	st.fa = lerpf(st.fa, -0.35, skid)
	if _arm > 0.05:
		# 터지기 직전. 단추를 치켜들고, 남은 시간이 줄수록 심하게 떤다.
		var shake: float = lerpf(0.25, 1.1, _heat) * _arm
		st.hip.x += sin(clock * 57.0) * shake
		st.lean += sin(clock * 43.0) * 0.03 * shake
		st.gun.y -= _heat * 2.6
	if _burn > 0.02:
		# 등짐에 불이 붙었다. 떼어 내려고 두 팔을 머리 위로 허우적거린다.
		var w: float = sin(clock * 24.0)
		st.lean += (0.10 * w - 0.10) * _burn
		st.head += 0.22 * _burn
		st.gun = st.gun.lerp(Vector2(3.0 + 3.0 * w, -11.0 - 1.4 * w), _burn)
		st.off = st.off.lerp(Vector2(-1.0 - 3.4 * w, -11.4 + 1.6 * w), _burn)
		st.ga = lerpf(st.ga, -1.2, _burn)
	st.lean -= hurt * 0.35
	st.head -= hurt * 0.3
	st.hip.x -= hurt * 1.6
	brace(0.6 * (1.0 - _arm))
	trail(dt)
	hang(dt)
	plant(moved if state != ARM else 0.0, dt, ground)      # 무장하고 미끄러질 때는 발도 함께 미끄러진다
	solve()
	# 등짐은 무겁고 헐거워서 걸음마다 한 박자 늦게 출렁인다.
	haul(6.4, 2.5, 0.85, dt)
	# 도화선 등. 평소에는 1초에 한 번 숨 쉬듯 밝아지고, 무장하면 켜진 채로 점점 커진다.
	var idle: float = 0.35 + 0.45 * smoothstep(0.55, 1.0, 0.5 + 0.5 * sin(clock * TAU * (1.0 + 0.6 * _rush)))
	var hot: float = maxf(_arm, _burn)
	glow.x = lerpf(idle, 1.0 + 0.5 * _heat, hot)
	if baked != "":
		_shine_lamps()
	if hot > 0.05:
		put(DANGER, tip(PACK, Vector2(-6.0, -12.0)), 0.0, hot * lerpf(0.45, 1.35, _heat))
	else:
		hide_bone(DANGER)

# 제 폭탄에 터졌으면 남는 몸이 없다.
func _leaves_body() -> bool:
	return not (int(mf("state")) in [ARM, LIT] and mf("state_timer") <= 0.0)

func _pose_dying(t: float, dt: float) -> void:
	_fell_forward = true        # 등짐이 무거워 늘 앞으로 엎어진다
	super._pose_dying(t, dt)
	hide_bone(DANGER)
	glow.x = maxf(0.0, 0.6 - t * 2.0)
	if baked != "":
		_shine_lamps()
