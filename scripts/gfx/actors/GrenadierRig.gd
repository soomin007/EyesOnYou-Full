class_name GrenadierRig
extends HumanRig

# 유탄병. 두툼한 청록 방폭복에 둥근 통 투구를 쓰고, 유탄이 든 가방을 허리 뒤에 멨다.
# 목이 깃에 파묻혀 몸 전체가 둥글게 읽힌다. 어깨가 각진 정찰병, 등짐이 머리 위로 솟은 자폭병과 실루엣에서 갈린다.
# 주황 불빛은 유탄에만 쓴다. 손의 유탄이 머리 뒤로 넘어가면 곧 날아온다는 뜻이고, 손이 비어 있으면 아직 던질 것이 없다는 뜻이다.
# 정예는 두 손에 하나씩 들고 있다가 함께 던진다.

const SUIT := Color(0.36, 0.63, 0.52)
const SUIT_DEEP := Color(0.225, 0.415, 0.355)
const PLATE := Color(0.80, 0.80, 0.655)        # 배와 정강이의 바랜 판. 청록 옷과 색이 갈려야 배가 둥글게 읽힌다
const BLACK := Color(0.185, 0.215, 0.215)
const LEATHER := Color(0.47, 0.335, 0.225)     # 가방과 멜빵
const STEEL := Color(0.40, 0.425, 0.475)
const GLASS := Color(0.055, 0.075, 0.085)
const AMBER := Color(1.0, 0.60, 0.22)

const WINDUP: int = 1
const FOLLOW: int = 2
const HELD: int = X0            # 앞손의 유탄
const SPARE: int = X1           # 정예가 뒷손에 든 둘째 유탄
const CUP: int = X2             # 유탄을 밑에서 감아 받친 손가락(구운 그림에만 있다)
const BALL: float = 5.0         # 유탄의 반지름. 던진 유탄(7)보다 조금 작아야 손에 쥔 것으로 보인다

const REACH_IN: float = 1.0     # 던진 뒤 이만큼 지나 가방에 손을 넣는다. 다음 유탄을 던질 수 있게 되는 때(2.6초)보다 넉넉히 앞선다
const DRAWN: float = 1.22       # 이때부터 새 유탄이 손에 보인다
const BAG_LOW: float = 6.4      # 쓰러졌을 때 가방의 가운데가 바닥에서 떨어져 있을 높이. 가방 두께의 절반이다

var _walk: float = 0.0
var _wind: float = 0.0
var _away: float = 0.0
var _since: float = 9.0         # 마지막으로 던진 뒤 지난 시간
var _start_pose: Stance = Stance.new()
var _wind_pose: Stance = Stance.new()
var _cast_pose: Stance = Stance.new()
var tube: bool = false          # 유탄 발사기를 들었다(Enemy.arms). 손으로 던지지 않는다
var _raise: float = 0.0
var _waddle: Gait = Gait.new(1.5, 0.05, 0.045, 0.40, 0.50, 1.8)     # 옷이 두꺼워 뒤뚱거리는 걸음

func _init() -> void:
	lead = -1.0                 # 던지기 좋게 보는 쪽 발을 뒤에 두고 선다
	head_top = -51.0
	middle = -24.0
	thigh = 10.2
	shin = 9.4
	ankle = 2.5
	neck = Vector2(1.4, -15.0)
	shoulder = Vector2(-0.4, -12.6)
	uarm = 7.6
	farm = 7.4
	hip_gap = 4.4
	ball = 3.6
	heel = 2.4
	# 움찔. 두 손이 가슴 앞으로 올라온다.
	_start_pose.hip = Vector2(-1.7, -21.4)
	_start_pose.lean = -0.12
	_start_pose.head = -0.06
	_start_pose.ff = Vector2(-7.4, 0.0)
	_start_pose.bf = Vector2(6.8, 0.0)
	_start_pose.ba = -0.25
	_start_pose.gun = Vector2(6.4, 1.0)
	_start_pose.off = Vector2(8.6, -1.4)
	_start_pose.two = 0.0
	# 던지기 직전. 유탄을 머리 뒤로 넘기고, 앞으로 뻗은 다른 손이 떨어질 쪽을 가리킨다.
	_wind_pose.hip = Vector2(-3.8, -18.8)
	_wind_pose.lean = -0.30
	_wind_pose.head = 0.02
	_wind_pose.ff = Vector2(-10.4, 0.0)
	_wind_pose.fa = 0.0
	_wind_pose.bf = Vector2(9.4, -2.6)
	_wind_pose.ba = -0.42
	_wind_pose.gun = Vector2(-7.4, -12.0)
	_wind_pose.ga = -0.9
	_wind_pose.off = Vector2(12.2, -6.2)
	_wind_pose.two = 0.0
	# 던진 직후. 앞발을 디디며 온몸이 따라 넘어간다.
	_cast_pose.hip = Vector2(4.2, -17.4)
	_cast_pose.lean = 0.62
	_cast_pose.head = -0.34
	_cast_pose.ff = Vector2(-9.0, 0.0)
	_cast_pose.fa = 0.95
	_cast_pose.bf = Vector2(11.0, 0.0)
	_cast_pose.ba = 0.0
	_cast_pose.gun = Vector2(10.0, 4.0)
	_cast_pose.ga = 0.6
	_cast_pose.off = Vector2(-7.0, 6.0)
	_cast_pose.two = 0.0

func _sheet() -> String:
	return "grenadier"

func mount(parent: Node2D, key: String) -> ActorRig:
	tube = parent.get("arms") == Arms.TUBE and RoomPages.known("actors/grenadier")
	if tube:
		var gun: Dictionary = Arms.KINDS[Arms.TUBE]
		grip_b = gun["hold"]
		butt = gun["butt"]
		gun_ends = gun["ends"]
		sight = Vector2(-2.0, -6.0)
	return super(parent, key)

func _mesh_id(key: String) -> String:
	return super(key + ("t" if tube else ""))

func _paint_baked(p: BakedPainter) -> void:
	p.bone = SHADE
	p.shade(Vector2(0.0, 0.7), 27.0, 4.0, 0.80)
	if not tube:
		_paint_orb(p, SPARE, -7.4)
	p.tone = 0.85
	p.part("sleeve", UARM_B, FARM_B, uarm, -7.5, 2.2)
	p.part("pauldron", UARM_B, -1, 0.0, -7.2)
	p.part("palm" if tube else "open", FARM_B, HAND_B, farm, -7.0, 1.3)
	p.part("boot", SHIN_B, FOOT_B, shin, -5.0, 2.0)
	p.part("leg", THIGH_B, SHIN_B, thigh, -4.5, 3.0)
	p.tone = 1.0
	p.part("bag", TAIL, -1, 0.0, -2.0)
	p.part("torso", CHEST, HIP, 0.0, 0.0, 3.6, true)
	p.part("boot", SHIN_F, FOOT_F, shin, 3.5, 2.0, true)
	p.part("leg", THIGH_F, SHIN_F, thigh, 3.6, 3.0, true)
	p.part("belt", HIP, -1, 0.0, 5.2, 0.0, true)
	p.part("helmet", HEAD, -1, 0.0, 1.8, 0.0, true)
	p.part("collar", CHEST, -1, 0.0, 4.6, 0.0, true)
	if tube:
		p.part("arm_tube", GUN, -1, 0.0, 6.6, 0.0, true)
	else:
		p.part("cup", CUP, -1, 0.0, 6.4)
		_paint_orb(p, HELD, 7.0)
		p.part("thumb", HAND_F, -1, 0.0, 9.4)
		p.part("open", TIPS, -1, 0.0, 9.4)
	p.part("sleeve", UARM_F, FARM_F, uarm, 8.2, 2.2, true)
	if tube:
		p.part("grip", FARM_F, HAND_F, farm, 8.6, 1.3, true)
	p.part("pauldron", UARM_F, -1, 0.0, 9.8, 0.0, true)
	p.bone = HEAD
	p.glow(Vector2(6.4, -5.4), 6.8, 5.4, Color(AMBER.r, AMBER.g, AMBER.b, 0.45), 2.0)

# 구운 쇠구슬 위에 불빛 띠를 얹는다. 띠와 번지는 빛은 빛 채널 1을 따른다.
func _paint_orb(p: BakedPainter, on: int, z: float) -> void:
	p.bone = on
	p.chan = 1
	p.glow(Vector2.ZERO, 13.0, 13.0, Color(AMBER.r, AMBER.g, AMBER.b, 0.42), 2.2)
	p.part("shell", on, -1, 0.0, z)
	p.outline = false
	p.lit(1.0, 1)
	p.shape(p.smooth(_band(BALL), 3), AMBER)
	p.shape(p.smooth(_band(BALL, 0.36), 3), Color(1.0, 0.72, 0.36))
	p.chan = 0
	p.emit = 0.0

func _dress_baked() -> void:
	mat.set_shader_parameter("bars", PackedVector4Array([
		Vector4(UARM_F, -1.0, 7.0, 3.4), Vector4(FARM_F, 0.0, 6.6, 2.8), Vector4(HEAD, -8.0, -4.0, 5.2), Vector4(THIGH_F, 0.5, 9.6, 4.2),
		Vector4(SHIN_F, 0.0, 9.0, 3.5), Vector4(CHEST, -13.0, -4.0, 7.0), Vector4(0, 0, 0, 0), Vector4(0, 0, 0, 0)]))
	mat.set_shader_parameter("bar_z", PackedVector4Array([Vector4(8.2, 8.2, 1.8, 3.6), Vector4(3.5, 0.0, 0.0, 0.0)]))
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(HEAD, 7.4, -5.4, 4.0), Vector4(HELD, 0.0, 1.6, 6.5)]))
	_shine_lamps()

# 손에 든 유탄의 띠가 배와 장갑과 투구를 물들인다. 손이 비면 빛도 사라진다.
func _shine_lamps() -> void:
	var held: float = glow.x if _since >= DRAWN else 0.0
	mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(1.35, 0.72, 0.24, 8.0), Vector4(0.80 * held, 0.42 * held, 0.14 * held, 13.0)]))

# 유탄에 두른 불빛 띠의 모양. thin 을 줄이면 띠 가운데의 가는 줄이 된다.
func _band(r: float, thin: float = 1.0) -> Array:
	var up: Array = [Vector2(-0.93, -0.10), Vector2(0.0, 0.12), Vector2(0.93, -0.30)]
	var low: Array = [Vector2(-0.92, 0.28), Vector2(0.0, 0.50), Vector2(0.95, 0.06)]
	var line: Array = []
	for i in 3:
		line.append((low[i] as Vector2).lerp(up[i], 0.5 + thin * 0.5) * r)
	for i in [2, 1, 0]:
		line.append((up[i] as Vector2).lerp(low[i], 0.5 + thin * 0.5) * r)
	return line

# 유탄을 쥔 동안은 감싼 손을, 빈손일 때는 편 손을 보인다. 손가락은 팔이 어디를 보든 유탄 둘레에 붙어 있어야 하므로
# 손이 아니라 유탄이 놓인 자리를 따라간다. 유탄의 가운데는 손가락의 뼈에서 (2.0, 2.8) 이다.
func _swap_hand(full: bool, shell_at: Vector2 = Vector2.ZERO) -> void:
	bones[TIPS] = bones[HAND_F]
	if full:
		var turn: float = bone_angle(HAND_F)
		put(CUP, shell_at - Vector2(2.0, 2.8).rotated(turn), turn)
		hide_bone(TIPS)
	else:
		hide_bone(CUP)
		hide_bone(HAND_F)

func _paint(p: ActorPainter) -> void:
	_paint_shell(p, SPARE)
	_paint_sleeve(p, false, 0.74)
	paint_leg(p, false, 0.74, SUIT, BLACK, Vector4(4.7, 3.7, 3.6, 2.9), SUIT_DEEP, 0.58)
	_paint_bag(p)
	paint_leg(p, true, 1.0, SUIT, BLACK, Vector4(4.7, 3.7, 3.6, 2.9), PLATE, 0.58)
	_paint_torso(p)
	_paint_head(p)
	_paint_collar(p)
	_paint_shell(p, HELD)
	_paint_sleeve(p, true, 1.0)

# 유탄 하나. 던진 뒤의 그림(FxRecipes.K_ORB)과 같은 쇠구슬에 불빛 띠 한 줄이다.
func _paint_shell(p: ActorPainter, on: int) -> void:
	p.bone = on
	p.chan = 1
	p.glow(Vector2.ZERO, 13.0, 13.0, Color(AMBER.r, AMBER.g, AMBER.b, 0.42), 2.2)
	p.chan = 0
	_shell(p, Vector2.ZERO, BALL, 1)

func _shell(p: ActorPainter, at: Vector2, r: float, channel: int) -> void:
	p.push(at)
	p.sep = 0.4
	p.plate(r * 0.55)
	p.puff = 1.0
	p.dome = 0.75
	p.disc(Vector2.ZERO, r, r, STEEL)
	p.sep = 0.0
	p.outline = false
	p.lit(1.0, channel)
	p.shape(p.smooth(_band(r), 3), AMBER)
	p.chan = 0
	p.lit(0.6)
	p.disc(Vector2(-r * 0.32, -r * 0.46), r * 0.20, r * 0.16, Color(0.88, 0.92, 1.0), 0.0, 8)
	p.outline = true
	p.pop()

# 유탄이 든 가방. 덮개 밑으로 둘이 고개를 내민다.
func _paint_bag(p: ActorPainter) -> void:
	p.bone = TAIL
	_shell(p, Vector2(-3.4, -4.6), 3.7, 0)
	_shell(p, Vector2(2.6, -5.2), 3.7, 0)
	p.sep = 0.4
	p.cloth(2.0)
	p.shape(p.smooth([Vector2(-7.0, -3.4), Vector2(0.0, -2.6), Vector2(6.2, -4.0), Vector2(6.8, 3.0), Vector2(4.6, 6.0), Vector2(-4.4, 6.4), Vector2(-7.0, 3.6)], 4), LEATHER)
	p.sep = 0.0
	p.outline = false
	p.shape(p.smooth([Vector2(-6.8, -3.2), Vector2(0.0, -2.4), Vector2(6.2, -3.8), Vector2(6.0, -0.6), Vector2(0.0, 1.0), Vector2(-6.8, 0.2)], 3), LEATHER.darkened(0.22))
	p.plate(0.4)
	p.shape(p.box(-1.8, -0.6, 0.6, 2.4, 0.4), Color(0.80, 0.68, 0.42))
	p.outline = true

func _paint_torso(p: ActorPainter) -> void:
	p.bone = HIP
	p.cloth(2.4)
	p.shape(p.smooth([Vector2(-6.4, -3.8), Vector2(6.0, -3.8), Vector2(6.8, 0.6), Vector2(2.4, 3.6), Vector2(-3.2, 3.6), Vector2(-7.0, 0.8)], 4), SUIT)
	p.bone = CHEST
	p.sep = 0.4
	p.cloth(3.4)
	p.dome = 0.62
	p.shape(p.smooth([Vector2(-2.8, -15.4), Vector2(-7.0, -13.0), Vector2(-8.6, -7.6), Vector2(-7.8, -2.4), Vector2(-5.4, 0.2), Vector2(5.4, 0.2), Vector2(8.8, -2.6), Vector2(9.8, -7.2), Vector2(8.0, -12.6), Vector2(4.0, -15.4)], 4), SUIT)
	p.sep = 0.0
	p.outline = false
	# 누빈 자국. 두꺼운 솜옷이라 옆구리가 층층이 접힌다.
	p.stroke([Vector2(-8.2, -8.2), Vector2(-4.4, -7.2), Vector2(-1.0, -7.4)], 0.8, SUIT_DEEP)
	p.stroke([Vector2(-7.8, -3.8), Vector2(-4.0, -2.8), Vector2(-0.6, -3.0)], 0.8, SUIT_DEEP)
	# 배를 덮은 방폭판
	p.sep = 0.35
	p.plate(1.5, Vector2(0.05, -0.12))
	p.dome = 0.7
	p.shape(p.smooth([Vector2(1.0, -12.8), Vector2(6.8, -12.0), Vector2(9.6, -7.4), Vector2(8.4, -2.8), Vector2(3.0, -1.4), Vector2(0.0, -4.6), Vector2(-0.4, -9.4)], 4), PLATE)
	p.sep = 0.0
	p.stroke([Vector2(0.0, -6.8), Vector2(4.6, -5.8), Vector2(9.2, -6.8)], 0.8, SUIT_DEEP)
	# 가방 멜빵과 허리띠
	p.stroke([Vector2(3.8, -14.6), Vector2(0.4, -9.6), Vector2(-4.4, -4.2), Vector2(-7.4, -2.0)], 2.0, LEATHER)
	p.plate(0.6)
	p.shape(p.box(-7.0, -1.6, 7.0, 0.8, 0.6), BLACK)
	p.shape(p.box(2.4, -2.2, 5.6, 1.4, 0.5), Color(0.80, 0.68, 0.42))
	p.outline = true

func _paint_head(p: ActorPainter) -> void:
	p.bone = HEAD
	p.sep = 0.5
	# 통 투구
	p.cloth(3.4)
	p.puff = 0.95
	p.dome = 0.66
	p.shape(p.smooth([Vector2(-6.4, 0.0), Vector2(-7.6, -5.4), Vector2(-5.2, -11.0), Vector2(0.4, -13.2), Vector2(6.0, -11.0), Vector2(8.2, -5.6), Vector2(6.8, 0.0)], 5), SUIT)
	# 정수리에서 뒤통수로 넘어가는 보강대
	p.sep = 0.3
	p.outline = false
	p.plate(0.7, Vector2(0.0, -0.3))
	p.shape(p.smooth([Vector2(1.6, -13.0), Vector2(-2.6, -12.4), Vector2(-6.0, -9.2), Vector2(-7.4, -5.0), Vector2(-5.6, -4.8), Vector2(-4.4, -8.2), Vector2(-1.8, -10.6), Vector2(1.8, -11.2)], 3), PLATE)
	# 둥근 앞창
	p.plate(1.0)
	p.shape(p.smooth([Vector2(1.0, -9.6), Vector2(6.4, -9.4), Vector2(8.6, -5.8), Vector2(7.4, -1.8), Vector2(2.0, -1.2), Vector2(-0.6, -5.4)], 4), SUIT_DEEP)
	p.sep = 0.0
	p.plate(0.8)
	p.shape(p.smooth([Vector2(1.8, -8.4), Vector2(6.0, -8.2), Vector2(7.8, -5.6), Vector2(6.8, -2.8), Vector2(2.6, -2.4), Vector2(0.8, -5.4)], 4), GLASS)
	# 창 안의 눈
	p.lit()
	p.shape(p.rounded([Vector2(2.8, -6.6), Vector2(7.0, -6.4), Vector2(6.8, -4.2), Vector2(3.0, -4.2)], 0.9), AMBER)
	p.glow(Vector2(5.4, -5.4), 6.8, 5.4, Color(AMBER.r, AMBER.g, AMBER.b, 0.45), 2.0)
	p.outline = true

# 턱까지 올라온 깃. 투구 아래쪽을 감싸 목이 보이지 않는다.
func _paint_collar(p: ActorPainter) -> void:
	p.bone = CHEST
	p.sep = 0.5
	p.cloth(2.2)
	p.shape(p.smooth([Vector2(-7.4, -12.4), Vector2(-8.0, -16.8), Vector2(-5.4, -18.6), Vector2(1.0, -16.0), Vector2(7.2, -17.8), Vector2(9.2, -15.6), Vector2(8.2, -11.8), Vector2(1.4, -10.8)], 4), SUIT.lightened(0.06))
	p.sep = 0.0
	p.outline = false
	p.stroke([Vector2(-7.6, -15.0), Vector2(1.0, -13.4), Vector2(8.6, -14.2)], 0.8, SUIT_DEEP)
	p.outline = true

# 두꺼운 소매. 어깨가 공처럼 부풀고 손목을 가죽끈으로 조였다.
func _paint_sleeve(p: ActorPainter, front: bool, tone: float) -> void:
	paint_arm(p, front, tone, SUIT, BLACK, Vector4(3.5, 3.0, 3.1, 2.5))
	p.tone = tone
	p.bone = FARM_F if front else FARM_B
	p.plate(0.6)
	p.outline = false
	p.shape(p.box(-2.9, farm - 4.6, 2.9, farm - 2.6, 0.5), LEATHER)
	p.outline = true
	p.bone = UARM_F if front else UARM_B
	p.sep = 0.5 if front else 0.0
	p.cloth(2.2)
	p.dome = 0.66
	p.shape(p.smooth([Vector2(-4.4, 1.8), Vector2(-4.4, -2.0), Vector2(-1.0, -4.4), Vector2(3.2, -3.4), Vector2(4.6, 0.2), Vector2(3.2, 3.8), Vector2(-2.6, 4.2)], 4), SUIT.lightened(0.10))
	p.sep = 0.0
	p.tone = 1.0

func _pose(dt: float) -> void:
	var v: Vector2 = vel()
	var fwd: float = v.x * face()
	var state: int = int(mf("state"))
	var ground: bool = grounded()
	soar(v, ground, dt)
	_walk = ease_to(_walk, clampf(absf(fwd) / 34.0, 0.0, 1.0) if ground else 0.0, 11.0, dt)
	_wind = ease_to(_wind, 1.0 if state == WINDUP else 0.0, 11.0 if state == WINDUP else 26.0, dt)
	_away = ease_to(_away, 1.0 if mb("crowded") else 0.0, 11.0, dt)
	read_mood(dt)
	_since += dt
	if just_fired():
		_since = 0.0

	# 평소. 배를 내밀고 서서 유탄을 손바닥 위로 던졌다 받는다.
	var breath: float = sin(clock * 1.7)
	var lob: float = (fmod(clock, 1.7) - 0.8) / 0.52
	var toss: float = 4.0 * lob * (1.0 - lob) if lob > 0.0 and lob < 1.0 else 0.0
	toss *= (1.0 - alert) * (1.0 - _walk) * (1.0 - start)
	_g.hip = Vector2(-0.6, -20.8 + breath * 0.25)
	_g.lean = -0.02 + breath * 0.01
	_g.head = 0.04 - toss * 0.10
	_g.ff = Vector2(-5.0, 0.0)
	_g.fa = 0.0
	_g.bf = Vector2(5.0, 0.0)
	_g.ba = 0.0
	_g.gun = Vector2(7.6, 5.4 - toss * 1.0)
	_g.ga = 0.0
	_g.off = Vector2(3.4, 10.4)
	_g.two = 0.0
	_g.turn = 0.0
	_g.hips = 0.0
	_g.drop = 0.0
	# 싸울 태세. 무릎을 굽히고 유탄을 어깨 앞에 든 채 다른 손으로 거리를 잰다.
	_g.hip = _g.hip.lerp(Vector2(-1.2, -19.2 + breath * 0.25), alert)
	_g.lean = lerpf(_g.lean, 0.14, alert)
	_g.ff.x -= 2.2 * alert
	_g.bf.x += 2.2 * alert
	_g.gun = _g.gun.lerp(Vector2(2.6, 6.6), alert)
	_g.off = _g.off.lerp(Vector2(9.4, 3.4 + breath * 0.3), alert)
	var moved: float = gone(v.x, dt) * face()
	var stride: float = lerpf(40.0, 48.0, alert)
	stir(fwd, 54.0, false, stride, ground, dt)
	if lead > 0.0:
		_g.swap_feet()
	if ground:
		stride_into(_g, false, moved, stride, _walk, 0.85)
	# 무거운 옷이라 딛는 발 쪽으로 몸이 기우뚱하고, 어깨가 그쪽으로 처진다.
	var s: float = cos(TAU * (phase - 0.54))                  # 1 이면 보는 쪽 팔이 앞, -1 이면 뒤
	var thud: float = cos(2.0 * TAU * (phase - 0.11))
	var tilt: float = cos(TAU * (phase - 0.30)) * _walk
	_g.hip = _g.hip.lerp(Vector2(0.0, lerpf(-20.4, -18.8, alert)), _walk)
	_g.hip.x += tilt * 0.9
	_g.drop += tilt * 1.0
	_g.lean += 0.05 * _walk
	_g.gun = _g.gun.lerp(hand_at(0.22 + 0.42 * s, 0.86 + 0.16 * s - 0.06 * thud), _walk * (1.0 - alert))
	_g.off = _g.off.lerp(hand_at(0.10 - 0.62 * s, 0.62 - 0.26 * s - 0.08 * thud), _walk * (1.0 - alert))
	_g.gun += Vector2(s * 1.2, thud * 0.8) * _walk * alert
	_g.off += Vector2(-s * 1.8, thud * 0.9) * _walk * alert
	sway_into(_g, _waddle, _walk)

	st.copy(_g)
	hover(22.2, 0.7, 0.8)
	look_after(1.0 - _wind, 0.0)
	# 너무 가깝다. 유탄을 등 뒤로 감추고 손바닥을 내밀며 뒷걸음친다.
	if _away > 0.01:
		st.lean = lerpf(st.lean, -0.12 + thud * 0.05 * _walk, _away)
		st.gun = st.gun.lerp(Vector2(-8.0, 6.2), _away)
		st.off = st.off.lerp(Vector2(12.4, -1.0 + sin(clock * 9.0) * 0.9), _away)
	# 던지고 나서 가방에서 새 유탄을 꺼낸다.
	var dig: float = smoothstep(REACH_IN - 0.18, REACH_IN, _since) * (1.0 - smoothstep(DRAWN + 0.03, DRAWN + 0.28, _since))
	if dig > 0.01:
		st.gun = st.gun.lerp(Vector2(-6.6, 10.6), dig)
		st.lean += 0.05 * dig
	st.toward(_start_pose, start)
	st.toward(_wind_pose, _wind)
	if _wind > 0.05:
		st.hip.x += sin(clock * 40.0) * 0.3 * _wind
	var cast: float = smoothstep(0.0, 0.08, _since) * (1.0 - smoothstep(0.30, 0.55, _since))
	if cast > 0.0:
		_cast_pose.gun = Vector2(12.6, -7.0).lerp(Vector2(7.6, 9.6), smoothstep(0.05, 0.24, _since))
		st.toward(_cast_pose, cast)
	if tube:
		_shoulder_tube(dt, breath, s, thud)
	st.lean -= hurt * 0.32
	st.head -= hurt * 0.28
	st.hip.x -= hurt * 1.6
	brace(0.6 * (1.0 - _wind))
	trail(dt)
	plant(moved, dt, ground)
	solve()
	if tube:
		hide_bone(HELD)
		hide_bone(SPARE)
		hide_bone(CUP)
		glow.x = 0.45
		show_flash(Arms.KINDS[Arms.TUBE]["tip"], exp(-_since * 9.0), Fx.ENEMY_FLASH, 24.0)
		haul(7.6, 2.8, 0.7, dt)
		put(TAIL, tip(PACK, Vector2(-8.6, -3.2)), st.lean * 0.4)
		return
	if baked != "":
		put(HAND_F, tip(FARM_F, Vector2(0.0, farm)), bone_angle(FARM_F))      # 유탄을 받친 손은 총이 아니라 아래팔을 따라 돈다

	# 손의 유탄. 던진 순간 사라지고, 가방에서 꺼낸 뒤에 다시 나타난다.
	if _since < DRAWN:
		hide_bone(HELD)
		hide_bone(SPARE)
	else:
		put(HELD, tip(FARM_F, Vector2(0.0, farm + 1.6)) + Vector2(1.2, -2.0 - toss * 9.0) * (1.0 - _wind), st.ga)
		if b("elite"):
			put(SPARE, tip(FARM_B, Vector2(0.0, farm + 3.0)), 0.0)
		else:
			hide_bone(SPARE)
	glow.x = lerpf(lerpf(0.45, 0.70, alert), 1.35, _wind)
	if baked != "":
		_shine_lamps()
		_swap_hand(_since >= DRAWN, tip(FARM_F, Vector2(0.0, farm + 1.6)) + Vector2(1.2, -2.0) * (1.0 - _wind))
	# 가방은 엉덩이 뒤에서 걸음마다 덜렁거린다.
	haul(7.6, 2.8, 0.7, dt)
	put(TAIL, tip(PACK, Vector2(-8.6, -3.2)), st.lean * 0.4 + spring(clampf(-fwd * 0.002, -0.2, 0.2) + (s * 0.12 + thud * 0.08) * _walk, 90.0, 9.0, dt))

# 발사기를 두 손으로 든다. 평소에는 배 앞에 비스듬히 안고, 쏘기 전에 어깨에 대고 총구를 든다. 쏘면 몸이 뒤로 밀린다.
func _shoulder_tube(dt: float, breath: float, s: float, thud: float) -> void:
	var back: float = exp(-_since * 7.0)
	_raise = ease_to(_raise, 1.0 if _wind > 0.02 or _since < 0.35 else 0.0, 13.0, dt)
	st.two = 1.0
	st.hip = st.hip.lerp(Vector2(-1.6, -19.4), _raise)
	st.ff = st.ff.lerp(Vector2(-8.4, 0.0), _raise)
	st.bf = st.bf.lerp(Vector2(7.6, 0.0), _raise)
	st.fa = lerpf(st.fa, 0.0, _raise)
	st.ba = lerpf(st.ba, 0.0, _raise)
	st.lean = lerpf(lerpf(0.02, 0.10, alert), -0.06, _raise) - back * 0.16
	st.head = lerpf(0.0, -0.10, _raise)
	st.gun = Vector2(1.4, 9.4 + breath * 0.3) + Vector2(s * 0.7, thud * 0.7) * _walk
	st.ga = lerpf(0.34, 0.06, alert) + s * 0.04 * _walk
	shoulder_gun(_raise, -0.60 + back * -0.12, back * 2.4, 1.6)

func _pose_dying(t: float, dt: float) -> void:
	if tube:
		super._pose_dying(t, dt)
		var low: Vector2 = tip(CHEST, Vector2(-8.6, -3.2))
		put(TAIL, Vector2(low.x, minf(low.y, -BAG_LOW)), bone_angle(CHEST))
		hide_bone(SPARE)
		hide_bone(HELD)
		hide_bone(CUP)
		glow.x = maxf(0.0, 0.45 - t * 1.6)
		return
	var armed: bool = _since >= DRAWN
	var first: bool = _drop == null
	super._pose_dying(t, dt)
	if first:
		_lie.hip.y -= 2.8        # 옷이 두꺼워 그만큼 덜 가라앉는다
	# 등으로 누우면 가방이 몸에 깔린다. 바닥에 묻히지 않게 옆구리로 밀려 나온다.
	var bag: Vector2 = tip(CHEST, Vector2(-8.6, -3.2))
	put(TAIL, Vector2(bag.x, minf(bag.y, -BAG_LOW)), bone_angle(CHEST))
	hide_bone(SPARE)
	# 놓친 유탄은 터지지 않는다. 불이 꺼진 채 굴러 떨어진다.
	if armed:
		put(HELD, _gun_at + Vector2(0.0, 1.2 - BALL), _gun_a)
	else:
		hide_bone(HELD)
	glow.x = maxf(0.0, 0.45 - t * 1.6)
	if baked != "":
		_shine_lamps()
		_swap_hand(false)
