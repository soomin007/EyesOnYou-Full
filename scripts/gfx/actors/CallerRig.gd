class_name CallerRig
extends HumanRig

# 호출병. 올리브색 군복에 제 등보다 큰 무전기를 멘 통신병. 무기가 없다.
# 손에 든 수화기가 평소에는 가슴께, 부를 때는 입 앞으로 올라가므로 지금 끊어야 하는 순간이 자세로 보인다.
# 안테나 끝은 신호 고리가 퍼지는 자리(발에서 위로 56)에 늘 맞닿는다.

const OLIVE := Color(0.50, 0.545, 0.225)
const OLIVE_DEEP := Color(0.355, 0.39, 0.17)
const BLACK := Color(0.20, 0.205, 0.18)
const RADIO := Color(0.42, 0.455, 0.30)
const RADIO_DARK := Color(0.215, 0.23, 0.185)
const SKIN := Color(0.86, 0.69, 0.56)
const AMBER := Color(1.0, 0.64, 0.22)

const TIP := Vector2(0.0, -56.0)
const WHIP: int = X0
const HANDSET: int = X1
const CORD: int = X2            # 수화기에서 허리로 돌아가는 선(구운 그림에만 있다). 쓰러지면 빠진다

var _walk: float = 0.0
var _call: float = 0.0
var _whip: float = 0.0          # 안테나가 휘청거린 각도
var _air: float = 0.0
var _flee: Gait = Gait.new(1.9, 0.125, 0.060, 0.42, 0.30, 1.4)      # 요원을 보며 허둥지둥 물러나는 걸음

func _init() -> void:
	head_top = -58.0
	middle = -24.0
	thigh = 10.6
	shin = 9.8
	ankle = 2.3
	neck = Vector2(0.6, -14.8)
	shoulder = Vector2(0.0, -12.6)
	uarm = 6.8
	farm = 6.6
	hip_gap = 2.4
	ball = 3.2
	heel = 2.1

func _sheet() -> String:
	return "caller"

func _paint_baked(p: BakedPainter) -> void:
	p.bone = SHADE
	p.shade(Vector2(0.0, 0.7), 23.0, 3.6, 0.80)
	p.tone = 0.86
	p.part("sleeve", UARM_B, FARM_B, uarm, -6.5, 1.8)
	p.part("open", FARM_B, HAND_B, farm, -6.0, 1.1)
	p.part("boot", SHIN_B, FOOT_B, shin, -5.0, 1.6)
	p.part("leg", THIGH_B, SHIN_B, thigh, -4.5, 2.4)
	p.tone = 1.0
	p.part("whip", WHIP, -1, 0.0, -2.6)
	p.part("cord", CORD, -1, 0.0, -2.2)
	p.part("radio", PACK, -1, 0.0, -2.0)
	p.outline = false
	_paint_window(p)
	p.part("torso", CHEST, HIP, 0.0, 0.0, 3.0, true)
	p.part("boot", SHIN_F, FOOT_F, shin, 3.5, 1.6, true)
	p.part("leg", THIGH_F, SHIN_F, thigh, 3.6, 2.4, true)
	p.part("belt", HIP, -1, 0.0, 4.2, 0.0, true)
	p.part("head", HEAD, -1, 0.0, 1.8, 0.0, true)
	p.part("handset", HANDSET, -1, 0.0, 6.4)
	p.part("sleeve", UARM_F, FARM_F, uarm, 7.0, 1.8, true)
	p.part("fist", FARM_F, HAND_F, farm, 7.6, 1.1, true)
	p.bone = HEAD
	p.glow(Vector2(3.6, -4.5), 5.6, 4.0, Color(AMBER.r, AMBER.g, AMBER.b, 0.40), 2.0)
	p.bone = WHIP
	p.chan = 1
	p.lamp(Vector2.ZERO, 1.7, AMBER, 6.4, 0.75)
	p.chan = 0

# 무전기의 창에 뜬 불빛. 부르는 동안 빛 채널 1을 따라 밝아진다.
func _paint_window(p: ActorPainter) -> void:
	p.bone = PACK
	p.lit(1.0, 1)
	p.shape(p.box(-12.7, -14.5, -9.5, -12.5, 0.2), AMBER)
	p.shape(p.box(-12.2, -13.4, -11.0, -12.9, 0.0), Color(1.0, 0.84, 0.56))
	p.shape(p.box(-12.2, -14.1, -10.2, -13.7, 0.0), Color(1.0, 0.84, 0.56))
	p.glow(Vector2(-11.1, -13.5), 6.4, 5.4, Color(AMBER.r, AMBER.g, AMBER.b, 0.42), 2.0)
	p.chan = 0
	p.emit = 0.0

func _dress_baked() -> void:
	mat.set_shader_parameter("bars", PackedVector4Array([
		Vector4(UARM_F, -1.0, 6.4, 2.7), Vector4(FARM_F, 0.0, 6.0, 2.3), Vector4(HEAD, -7.0, -3.0, 5.0), Vector4(THIGH_F, 0.5, 10.0, 3.2),
		Vector4(SHIN_F, 0.0, 9.0, 2.6), Vector4(CHEST, -12.0, -5.0, 5.2), Vector4(0, 0, 0, 0), Vector4(0, 0, 0, 0)]))
	mat.set_shader_parameter("bar_z", PackedVector4Array([Vector4(7.0, 7.0, 1.8, 3.6), Vector4(3.5, 0.0, 0.0, 0.0)]))
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(HEAD, 6.0, -4.4, 4.0), Vector4(WHIP, 0.0, 1.0, 5.0)]))
	_shine_lamps()

# 부르는 동안 안테나 끝의 불빛이 철모와 무전기 꼭대기를 물들인다.
func _shine_lamps() -> void:
	mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(1.10, 0.62, 0.22, 7.0), Vector4(1.30 * glow.x, 0.72 * glow.x, 0.24 * glow.x, 26.0)]))

func _paint(p: ActorPainter) -> void:
	paint_arm(p, false, 0.74, OLIVE, BLACK, Vector4(2.2, 1.9, 2.0, 1.6))
	paint_leg(p, false, 0.74, OLIVE_DEEP, BLACK, Vector4(3.3, 2.5, 2.4, 1.9))
	_paint_radio(p)
	paint_leg(p, true, 1.0, OLIVE_DEEP, BLACK, Vector4(3.3, 2.5, 2.4, 1.9), OLIVE)
	_paint_torso(p)
	_paint_head(p)
	_paint_handset(p)
	paint_arm(p, true, 1.0, OLIVE, BLACK, Vector4(2.4, 2.0, 2.1, 1.7))

func _paint_radio(p: ActorPainter) -> void:
	# 안테나. 끝이 원점이고 아래로 내려와 무전기 속에 꽂힌다.
	p.bone = WHIP
	p.plate(0.4)
	p.stroke([Vector2(0.0, 0.0), Vector2(0.0, 13.0)], 0.9, Color(0.72, 0.74, 0.66))
	p.stroke([Vector2(0.0, 12.0), Vector2(0.0, 26.0)], 1.5, Color(0.50, 0.52, 0.45))
	p.chan = 1
	p.lamp(Vector2.ZERO, 1.6, AMBER, 5.0, 0.7)
	p.chan = 0
	p.bone = PACK
	p.sep = 0.4
	p.plate(1.2)
	p.shape(p.rounded([Vector2(-15.0, -17.6), Vector2(-4.4, -17.6), Vector2(-3.6, 1.6), Vector2(-14.4, 1.6)], 1.4), RADIO)
	p.outline = false
	p.sep = 0.0
	# 위쪽 손잡이와 조작판
	p.plate(0.5)
	p.shape(p.box(-13.6, -15.6, -5.6, -9.4, 0.7), RADIO_DARK)
	p.lit(1.0, 1)
	p.shape(p.box(-12.8, -14.6, -9.4, -12.4, 0.3), AMBER)
	p.glow(Vector2(-11.0, -13.6), 6.0, 5.0, Color(AMBER.r, AMBER.g, AMBER.b, 0.45))
	p.chan = 0
	p.plate(0.4)
	p.disc(Vector2(-7.4, -13.4), 1.1, 1.1, Color(0.70, 0.72, 0.62), 0.0, 10)
	p.disc(Vector2(-7.4, -10.9), 0.8, 0.8, Color(0.70, 0.72, 0.62), 0.0, 10)
	# 소리 나오는 구멍
	for i in 4:
		p.stroke([Vector2(-13.2, -6.6 + 1.7 * float(i)), Vector2(-7.4, -6.6 + 1.7 * float(i))], 0.7, RADIO_DARK)
	p.shape(p.box(-14.6, -8.6, -4.0, -7.6), RADIO.darkened(0.25))
	p.outline = true
	p.plate(0.5)
	p.shape(p.rounded([Vector2(-12.4, -19.4), Vector2(-7.4, -19.4), Vector2(-6.8, -17.4), Vector2(-13.0, -17.4)], 0.5), RADIO_DARK)

func _paint_torso(p: ActorPainter) -> void:
	p.bone = HIP
	p.cloth(2.0)
	p.shape(p.smooth([Vector2(-4.2, -3.2), Vector2(4.0, -3.2), Vector2(4.4, 0.6), Vector2(1.4, 2.6), Vector2(-2.4, 2.6), Vector2(-4.6, 0.8)], 4), OLIVE_DEEP)
	p.bone = CHEST
	p.sep = 0.4
	p.cloth(2.8)
	p.shape(p.smooth([Vector2(-1.8, -15.2), Vector2(-5.2, -13.0), Vector2(-5.4, -7.0), Vector2(-4.6, -0.6), Vector2(4.4, -0.6), Vector2(5.6, -5.6), Vector2(5.2, -12.0), Vector2(2.8, -15.2)], 4), OLIVE)
	p.sep = 0.0
	p.outline = false
	# 멜빵과 띠, 가슴 주머니
	p.stroke([Vector2(-1.8, -14.6), Vector2(1.6, -11.6), Vector2(1.4, -6.0), Vector2(-3.4, -2.6)], 1.4, BLACK)
	p.plate(0.6)
	p.shape(p.rounded([Vector2(2.4, -9.6), Vector2(5.4, -9.4), Vector2(5.2, -5.8), Vector2(2.4, -5.8)], 0.5), OLIVE_DEEP)
	p.shape(p.box(-4.8, -2.8, 4.8, -0.8, 0.4), BLACK)
	p.outline = true

func _paint_head(p: ActorPainter) -> void:
	p.bone = HEAD
	p.sep = 0.45
	# 얼굴은 턱이 드러나 있다. 다른 적과 달리 싸우는 사람이 아니다.
	p.cloth(2.0)
	p.shape(p.smooth([Vector2(-2.6, 0.8), Vector2(-3.8, -4.0), Vector2(-2.0, -7.6), Vector2(3.0, -7.6), Vector2(4.8, -5.0), Vector2(4.6, -1.8), Vector2(2.6, 0.2)], 4), SKIN)
	# 테가 둥근 철모
	p.cloth(2.6)
	p.dome = 0.62
	p.shape(p.smooth([Vector2(-6.2, -4.2), Vector2(-5.6, -8.4), Vector2(-1.6, -11.2), Vector2(3.2, -10.6), Vector2(6.2, -7.4), Vector2(7.2, -5.4), Vector2(3.0, -6.0), Vector2(-2.0, -4.8)], 4), OLIVE)
	p.sep = 0.0
	p.outline = false
	p.stroke([Vector2(-6.0, -5.2), Vector2(-1.6, -6.4), Vector2(3.0, -7.2), Vector2(6.8, -6.2)], 0.7, OLIVE_DEEP.darkened(0.2))
	# 귀를 덮은 수신기
	p.plate(0.7)
	p.disc(Vector2(-1.6, -4.0), 2.4, 2.7, BLACK)
	p.disc(Vector2(-1.6, -4.0), 1.2, 1.4, RADIO, 0.0, 10)
	# 한쪽 눈을 덮은 호박빛 표시창
	p.plate(0.4)
	p.shape(p.rounded([Vector2(1.6, -5.8), Vector2(5.8, -5.6), Vector2(5.6, -3.0), Vector2(1.8, -3.0)], 0.6), BLACK)
	p.lit()
	p.shape(p.rounded([Vector2(2.6, -5.2), Vector2(5.8, -5.0), Vector2(5.6, -3.6), Vector2(2.6, -3.6)], 0.4), AMBER)
	p.glow(Vector2(4.6, -4.4), 4.6, 3.4, Color(AMBER.r, AMBER.g, AMBER.b, 0.40))
	p.outline = true

func _paint_handset(p: ActorPainter) -> void:
	p.bone = HANDSET
	p.sep = 0.3
	p.plate(0.6)
	p.shape(p.smooth([Vector2(-1.1, -5.4), Vector2(2.4, -5.8), Vector2(2.6, -3.0), Vector2(0.9, -2.2), Vector2(0.9, 2.2), Vector2(2.6, 3.0), Vector2(2.4, 5.8), Vector2(-1.1, 5.4)], 3), BLACK.lightened(0.10))
	p.sep = 0.0
	p.outline = false
	p.chan = 1
	p.lamp(Vector2(0.0, 0.0), 0.7, AMBER, 3.6, 0.5)
	p.chan = 0
	p.outline = true

func _pose(dt: float) -> void:
	var v: Vector2 = vel()
	var fwd: float = v.x * face()
	var ground: bool = grounded()
	var calling: bool = mb("charging")
	_air = ease_to(_air, 0.0 if ground else 1.0, 18.0, dt)
	_call = ease_to(_call, 1.0 if calling else 0.0, 13.0 if calling else 7.0, dt)
	_walk = ease_to(_walk, clampf(absf(fwd) / 45.0, 0.0, 1.0) if ground else 0.0, 12.0, dt)
	var breath: float = sin(clock * 2.6)
	_g.hip = Vector2(0.6, -21.0 + breath * 0.3)
	_g.lean = 0.20 + breath * 0.012
	_g.head = -0.12
	_g.ff = Vector2(5.0, 0.0)
	_g.fa = 0.0
	_g.bf = Vector2(-5.0, 0.0)
	_g.ba = 0.0
	_g.gun = Vector2(7.4, 6.4 + breath * 0.2)
	_g.ga = 0.0
	_g.off = Vector2(5.0, 8.4)
	_g.two = 0.0
	_g.turn = 0.0
	_g.hips = 0.0
	_g.drop = 0.0
	var moved: float = gone(v.x, dt) * face()
	stir(fwd, 80.0, true, 64.0, ground, dt)
	if lead < 0.0:
		_g.swap_feet()
	# 요원을 보면서 뒤로 물러난다. 앞으로 간 거리가 음수라 걸음이 거꾸로 감긴다.
	if ground:
		stride_into(_g, true, moved, 64.0, _walk, 0.62)
	var s: float = cos(TAU * (phase - 0.32))                  # 1 이면 보는 쪽 팔이 앞, -1 이면 뒤
	var thud: float = cos(2.0 * TAU * (phase - 0.17))
	_g.hip = _g.hip.lerp(Vector2(0.0, -20.4), _walk)
	_g.lean = lerpf(_g.lean, -0.04 if fwd < 0.0 else 0.30, _walk)
	# 수화기를 쥔 손은 가슴 앞에서, 빈손은 균형을 잡느라 크게 흔들린다.
	_g.gun = _g.gun.lerp(hand_at(0.25 + 0.45 * s, 1.55 + 0.15 * s - 0.10 * thud), _walk)
	_g.off = _g.off.lerp(hand_at(0.05 - 0.85 * s, 1.10 - 0.25 * s), _walk)
	sway_into(_g, _flee, _walk)
	st.copy(_g)
	if _air > 0.01:
		st.ff = st.ff.lerp(Vector2(4.0, -4.0), _air)
		st.bf = st.bf.lerp(Vector2(-5.0, -5.0), _air)
		st.ba = lerpf(st.ba, 0.7, _air)
	# 호출. 수화기를 입에 대고 몸을 웅크린 채 다른 손으로 무전기 조작판을 돌린다.
	if _call > 0.01:
		st.hip = st.hip.lerp(Vector2(0.0, -18.4), _call)
		st.lean = lerpf(st.lean, 0.36 + sin(clock * 11.0) * 0.015, _call)
		st.head = lerpf(st.head, 0.02 + sin(clock * 7.3) * 0.05, _call)
		st.gun = st.gun.lerp(Vector2(8.6, -3.4), _call)
		st.off = st.off.lerp(Vector2(-9.0, 1.0 + sin(clock * 13.0) * 0.8), _call)
	st.lean -= hurt * 0.34
	st.head -= hurt * 0.3
	st.hip.x -= hurt * 1.6
	brace(0.6)
	trail(dt)
	plant(moved, dt, ground)
	solve()
	var late: float = haul(8.6, 3.0, 0.50, dt)
	_whip = spring(clampf(-fwd * 0.0012, -0.2, 0.2) + (late * 0.07 + st.turn * 0.12) * (1.0 - _call), 70.0, 4.5, dt) * (1.0 - _call)
	put(HANDSET, tip(GUN, Vector2(1.4, 0.0)), lerpf(0.5, -0.22, _call))
	_plant_whip()
	glow.x = lerpf(0.42 + 0.10 * sin(clock * 2.6), 1.15, _call)
	if baked != "":
		put(HAND_F, Vector2(bones[GUN].z, bones[GUN].w), bone_angle(HANDSET))      # 주먹은 수화기를 따라 기운다
		bones[CORD] = bones[HANDSET]
		_shine_lamps()

# 안테나 끝을 신호 자리에 두고, 아래쪽이 무전기 꼭대기를 향하게 눕힌다. 부르지 않을 때는 걸음마다 뒤늦게 휘청거린다.
func _plant_whip() -> void:
	var base: Vector2 = tip(PACK, Vector2(-10.0, -17.0))
	var top: Vector2 = base + (TIP - base).rotated(_whip)
	put(WHIP, top, (base - top).angle() - PI * 0.5)
	# 주인이 그리는 깜빡이등(CallerBeacon)도 안테나 끝을 따라간다.
	var dot: Node2D = mind.get("_beacon") as Node2D if mind != null else null
	if dot != null:
		dot.position = Vector2((top.x - TIP.x) * face(), top.y - TIP.y)

func _pose_dying(t: float, dt: float) -> void:
	_fell_forward = true        # 등에 멘 무전기가 무거워 늘 앞으로 엎어진다
	super._pose_dying(t, dt)
	put(HANDSET, Vector2(bones[GUN].z, bones[GUN].w), bone_angle(GUN))
	var a: float = bone_angle(CHEST)
	put(WHIP, tip(CHEST, Vector2(-10.0, -40.0)), a)
	glow.x = maxf(0.0, 0.5 - t)
	if baked != "":
		hide_bone(CORD)
		_shine_lamps()
