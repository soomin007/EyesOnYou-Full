class_name GuardRig
extends HumanRig

# 정찰병. 붉은 방호복에 넓은 어깨판, 각진 투구, 챙 아래 붉은 눈 한 줄.
# 몸통이 넓고 다리가 짧아 요원보다 무겁게 읽힌다. 어깨가 큰 이유는 어깨를 내밀고 달려들기 때문이다.
# 투구 옆 등은 달려들 준비를 할 때 붉게 깜빡이고(쓰러진 화면에서 VEIL 이 그렇게 알려 준다), 총을 들어 치려고 할 때는 켜진 채로 있다.

const RED := Color(0.82, 0.235, 0.19)
const RED_DEEP := Color(0.64, 0.17, 0.165)
const CLOTH := Color(0.58, 0.19, 0.185)        # 바지와 소매
const BLACK := Color(0.27, 0.225, 0.25)
const STEEL := Color(0.52, 0.505, 0.53)
const BAND := Color(0.96, 0.84, 0.38)
const BONE := Color(0.80, 0.755, 0.72)        # 무릎과 어깨 아랫단의 밝은 판
const EYE := Color(1.0, 0.36, 0.30)
const LAMP := Vector2(-3.1, -5.3)             # 구운 투구의 옆 등 자리
const EAR := Vector2(-2.4, -4.2)              # 떼의 복면에서 귀에 낀 수신기의 자리. 투구가 없으니 등이 여기에 있다

const TIP := Vector2(14.5, -1.9)              # 총에서 총구의 자리
const ACE_TIP := Vector2(22.4, -1.9)          # 조준병의 긴 총
const SCOPE := Vector2(6.8, -5.0)             # 조준병의 투구에서 조준경 유리의 자리

const ROAM: int = 0
const FIRE: int = 1
const TELL: int = 2
const CHARGE: int = 3
const REST: int = 4

var _walk: float = 0.0
var _fire: float = 0.0
var _level: float = 0.0            # 총을 어깨에 붙이고 수평으로 겨눈 정도. 일어서거나 뛰어올라 쏠 때다(EnemyLeap)
var _jet: float = 0.0              # 로봇이 뛰어오를 때 다리에서 뿜는 불꽃의 세기
var _jets: Node2D = null
var _beam: float = 0.0             # 손전등을 켜고 총을 수평으로 든 정도(어두운 방)
var _jog: bool = false             # 총을 든 채 가볍게 뛰는가(어두운 방)
var _call: float = 0.0             # 무전을 치는 정도(어두운 방). 총을 내리고 빈손을 투구 옆에 댄다
var _glare: float = 0.0            # 눈이 부신 정도(어두운 방). 고개를 돌리고 빈 팔로 눈을 가린다
var _tell: float = 0.0
var _rush: float = 0.0
var _rest: float = 0.0
var _flee: float = 0.0             # 무너지는 방에서 달아나는 정도(Enemy.flees)
var _kick: float = 0.0
var _tell_t: float = 0.0
var _dip: float = 0.0
var _wind: float = 0.0             # 총을 어깨 위로 든 정도(EnemyStrike)
var _blow: float = 0.0             # 개머리를 내리친 정도
var _held: float = 0.0
var _start_pose: Stance = Stance.new()
var _dip_pose: Stance = Stance.new()
var _call_pose: Stance = Stance.new()
var _glare_pose: Stance = Stance.new()
var _fire_pose: Stance = Stance.new()
var _tell_pose: Stance = Stance.new()
var _rest_pose: Stance = Stance.new()
var _wind_pose: Stance = Stance.new()
var _blow_pose: Stance = Stance.new()
var _patrol: Gait = Gait.new(1.4, 0.05, 0.040, 0.42, 0.50, 1.1)     # 순찰. 총을 한 손에 내려 들고 어깨를 흔들며 걷는다
var _hunt: Gait = Gait.new(0.8, 0.05, 0.020, 0.12, 0.50, 1.2)       # 싸울 태세. 총을 어깨에 붙였으므로 윗몸은 조금만 흔들린다
var _charge: Gait = Gait.new(2.6, 0.125, 0.080, 0.45, 0.30, 1.6)    # 돌진

func _init() -> void:
	limp = deg_to_rad(30.0)
	head_top = -52.0
	middle = -26.0
	thigh = 11.4
	shin = 10.6
	neck = Vector2(0.8, -17.0)
	shoulder = Vector2(-0.2, -13.8)
	uarm = 7.6
	farm = 7.4
	hip_gap = 3.2
	grip_b = Vector2(6.6, 0.1)
	butt = Vector2(-8.4, -0.8)
	gun_ends = [Vector2(-8.5, -2.9), Vector2(-8.5, 1.4), Vector2(14.5, -1.2), Vector2(14.5, -2.6), Vector2(5.0, 5.5), Vector2(1.2, -4.5), Vector2(-0.9, 3.5)]
	sight = Vector2(-2.2, -4.7)
	eye = Vector2(3.4, -5.0)
	# 움찔. 윗몸이 뒤로 젖혀지고 총구가 들린다.
	_start_pose.hip = Vector2(-1.8, -23.2)
	_start_pose.lean = -0.10
	_start_pose.head = -0.06
	_start_pose.ff = Vector2(7.6, 0.0)
	_start_pose.bf = Vector2(-7.2, 0.0)
	_start_pose.ba = 0.2
	_start_pose.gun = Vector2(4.2, 7.0)
	_start_pose.ga = -0.18
	# 뛰기 전에 웅크린 자세. 고개를 들어 올라갈 곳을 본다.
	# 무전. 총은 한 손에 내려 들고 빈손을 투구 옆에 댄다. 고개는 어깨 쪽으로 조금 숙인다.
	_call_pose.hip = Vector2(-0.8, -22.8)
	_call_pose.lean = 0.07
	_call_pose.head = 0.16
	_call_pose.ff = Vector2(5.8, 0.0)
	_call_pose.bf = Vector2(-5.8, 0.0)
	_call_pose.gun = Vector2(3.4, 11.2)
	_call_pose.ga = 0.86
	_call_pose.off = Vector2(4.4, -6.2)
	_call_pose.two = 0.0
	# 눈부심. 윗몸을 뒤로 빼고 턱을 묻으며 팔뚝을 눈앞에 세운다.
	_glare_pose.hip = Vector2(-1.6, -22.0)
	_glare_pose.lean = -0.08
	_glare_pose.head = 0.34
	_glare_pose.ff = Vector2(5.4, 0.0)
	_glare_pose.bf = Vector2(-6.6, 0.0)
	_glare_pose.gun = Vector2(3.0, 11.4)
	_glare_pose.ga = 0.92
	_glare_pose.off = Vector2(9.2, -5.4)
	_glare_pose.two = 0.0
	_dip_pose.hip = Vector2(-2.6, -12.6)
	_dip_pose.lean = 0.62
	_dip_pose.head = -0.62
	_dip_pose.ff = Vector2(4.6, 0.0)
	_dip_pose.bf = Vector2(-7.4, 0.0)
	_dip_pose.ba = 0.55
	_dip_pose.gun = Vector2(1.6, 8.4)
	_dip_pose.ga = 0.62
	# 무릎 쏴. 한쪽 무릎을 땅에 대고 그 발뒤꿈치에 앉아 앞으로 기댄다. 탄이 발밑에서 18 위에 태어나므로 총구를 될수록 낮춘다.
	_fire_pose.hip = Vector2(-4.0, -11.2)
	_fire_pose.lean = 0.62
	_fire_pose.head = 0.06
	_fire_pose.turn = -0.22
	_fire_pose.ff = Vector2(8.2, 0.0)
	_fire_pose.bf = Vector2(-13.0, -1.7)
	_fire_pose.ba = 1.10
	_fire_pose.gun = Vector2(5.0, 11.6)
	_tell_pose.hip = Vector2(-3.5, -16.0)
	_tell_pose.lean = 0.46
	_tell_pose.head = -0.30
	_tell_pose.ff = Vector2(7.0, 0.0)
	_tell_pose.bf = Vector2(-10.0, 0.0)
	_tell_pose.ba = 0.6
	_tell_pose.gun = Vector2(1.0, 9.5)
	_tell_pose.ga = 0.9
	_rest_pose.hip = Vector2(-0.6, -19.8)
	_rest_pose.lean = 0.52
	_rest_pose.head = 0.30
	_rest_pose.ff = Vector2(6.0, 0.0)
	_rest_pose.bf = Vector2(-5.5, 0.0)
	_rest_pose.gun = Vector2(3.2, 11.5)
	_rest_pose.ga = 1.15
	# 붙은 요원을 치려고 총열을 두 손으로 쥐고 개머리를 머리 위로 치켜든다. 무게를 뒷발에 싣고 윗몸을 젖힌다.
	# 총이 몸에 겹치면 윤곽이 뭉개져 무엇을 하려는지 보이지 않는다. 든 총은 언제나 몸 밖으로 나와 있어야 한다.
	_wind_pose.hip = Vector2(-4.8, -21.4)
	_wind_pose.lean = -0.30
	_wind_pose.head = 0.20
	_wind_pose.turn = -0.34
	_wind_pose.ff = Vector2(7.4, 0.0)
	_wind_pose.fa = -0.24
	_wind_pose.bf = Vector2(-8.8, 0.0)
	_wind_pose.gun = Vector2(-2.0, -13.6)
	_wind_pose.ga = 0.86
	_wind_pose.grasp = 1.0
	# 앞발을 크게 내디디며 개머리를 머리 위에서 앞으로 내리친다. 요원이 치는 자세(AgentRig._fell_pose)와 짝이 된다.
	_blow_pose.hip = Vector2(4.6, -19.6)
	_blow_pose.lean = 0.46
	_blow_pose.head = -0.10
	_blow_pose.turn = 0.46
	_blow_pose.ff = Vector2(14.0, 0.0)
	_blow_pose.bf = Vector2(-11.6, 0.0)
	_blow_pose.ba = 0.6
	_blow_pose.gun = Vector2(13.6, 1.0)
	_blow_pose.ga = 3.36
	_blow_pose.grasp = 1.0

# 떼로 몰려오는 경비(Enemy.swarm)는 투구와 갑옷 없이 복면과 붉은 천옷만 입는다. 한 발이면 쓰러진다는 것이 생김새로 보인다.
var light: bool = false
# 조준병(Enemy.ace). 정찰병과 같은 뼈대에 잿빛 장갑, 한쪽 눈 조준경, 솟은 어깨 날, 긴 총을 입힌다.
var ace: bool = false:
	set(on):
		ace = on
		red = Color(0.45, 0.43, 0.57) if on else RED
		deep = Color(0.31, 0.29, 0.41) if on else RED_DEEP
		cloth = Color(0.27, 0.26, 0.32) if on else CLOTH
		bone = Color(0.70, 0.67, 0.80) if on else BONE
		eye_col = Color(0.76, 0.42, 1.0) if on else EYE
		if on:
			gun_ends[2] = Vector2(ACE_TIP.x, -1.2)
			gun_ends[3] = Vector2(ACE_TIP.x, -2.6)
# 밝은 방의 조준병과 정예병은 사람이 아니라 옛 VEIL 이 움직이는 로봇이다(Enemy.robot). 뼈대와 자세는 그대로이고 그림과 크기가 다르다.
# 둘은 같은 그림을 쓴다. 대형 로봇(big)은 몸을 더 키우고 앞가슴, 어깨, 정강이, 머리에 판을 덧댄다.
const ROBO_BULK := Vector2(1.20, 1.40)        # 경비 로봇과 대형 로봇의 크기. 머리가 납작해서 이만큼 키워야 사람의 1.15배와 1.35배가 된다
const LENS := Vector2(5.4, -5.0)              # 감지기 머리에서 렌즈의 가운데
const LENS_COL := Color(0.72, 0.36, 1.0)
const STIFF: float = 0.35                     # 걸을 때 윗몸이 흔들리는 정도(사람이 1). 로봇은 숨도 쉬지 않는다
const NOTCH: float = 0.20                     # 고개가 한 번에 도는 각도. 로봇은 요원을 부드럽게 따라 보지 않고 나누어 돌아본다
var robo: bool = false
var big: bool = false
var mg: bool = false              # 기관총을 들었다(Enemy.arms). 로봇만 든다
var _notch: float = 0.0            # 고개가 지금 멈춰 있는 칸
var _shorts: int = 0               # 지금까지 튄 불꽃의 수

# 몸의 크기
static func size_of(is_robot: bool, is_elite: bool) -> float:
	return (ROBO_BULK.y if is_elite else ROBO_BULK.x) if is_robot else 1.0

# 충돌 상자(StageWaves). 키는 몸이 커진 만큼 크고, 옆으로는 그 절반만 넓다. 사람의 상자가 이미 몸보다 넓었다.
static func box_of(is_robot: bool, is_elite: bool) -> Vector2:
	var k: float = size_of(is_robot, is_elite)
	return Vector2(36.0 * lerpf(1.0, k, 0.5), 52.0 * k).round()

func make_robot(is_big: bool) -> void:
	robo = true
	big = is_big
	bulk = size_of(true, big)
	stark = true
	eye = Vector2(3.4, 0.6)           # 렌즈가 조준경 위로 내다본다. 뺨을 총에 붙이지 않는다
	neck = Vector2(1.4, -15.2) if big else Vector2(0.8, -16.4)      # 대형 로봇은 머리가 어깨 사이에 묻힌다
	head_top = -53.5 if big else -53.0
	thud = "shell_fall"

var red: Color = RED
var deep: Color = RED_DEEP
var cloth: Color = CLOTH
var bone: Color = BONE
var eye_col: Color = EYE

func mount(parent: Node2D, key: String) -> ActorRig:
	light = parent.get("swarm") == true
	ace = parent.get("ace") == true
	if parent.get("robot") == true:
		make_robot(parent.get("elite") == true)
		if parent.get("arms") == Arms.MG:
			mg = true
			var gun: Dictionary = Arms.KINDS[Arms.MG]
			grip_b = gun["hold"]
			butt = gun["butt"]
			gun_ends = gun["ends"]
	return super(parent, key)

func _mesh_id(key: String) -> String:
	return super(key + (("*" if big else "%") + ("m" if mg else "") if robo else ("-" if light else ("+" if ace else ""))))

func _end() -> Vector2:
	return (Arms.KINDS[Arms.MG]["tip"] as Vector2) if mg else (ACE_TIP if ace else TIP)

func _paint(p: ActorPainter) -> void:
	_paint_arm(p, false, 0.74)
	paint_leg(p, false, 0.74, cloth, BLACK, Vector4(3.9, 2.8, 2.7, 2.0), deep)
	paint_leg(p, true, 1.0, cloth, BLACK, Vector4(3.9, 2.8, 2.7, 2.0), bone)
	_paint_torso(p)
	_paint_head(p)
	_paint_gun(p)
	_paint_arm(p, true, 1.0)

# ── 3D 로 구운 몸 (assets/baked/actors/guard_*.webp) ──────

func _sheet() -> String:
	return "robo" if robo else ("ace" if ace else ("swarm" if light else "guard"))

func _paint_baked(p: BakedPainter) -> void:
	if robo:
		_paint_robot(p)
		return
	p.bone = SHADE
	p.shade(Vector2(0.0, 0.7), 23.0, 3.6, 0.80)
	p.part("sleeve", UARM_B, FARM_B, uarm, -6.5, 1.9)
	if not light:
		p.part("pauldron", UARM_B, -1, 0.0, -6.2)
	p.part("palm", FARM_B, HAND_B, farm, -4.5, 1.2)
	p.part("leg" if light else "leg_far", THIGH_B, SHIN_B, thigh, -4.5)
	p.part("boot", SHIN_B, FOOT_B, shin, -4.5, 1.7)
	if not light:
		p.part("radio", PACK, -1, 0.0, -2.5)
	p.part("torso", CHEST, HIP, 0.0, 0.0, 3.4, true)
	p.part("leg", THIGH_F, SHIN_F, thigh, 3.4, 2.6, true)
	p.part("boot", SHIN_F, FOOT_F, shin, 3.5, 1.7, true)
	p.part("belt", HIP, -1, 0.0, 4.2, 0.0, true)
	p.part("helmet", HEAD, -1, 0.0, 1.8, 0.0, true)
	p.part("gun", GUN, -1, 0.0, 5.4, 0.0, true)
	p.part("tips", TIPS, -1, 0.0, 6.0)
	p.part("sleeve", UARM_F, FARM_F, uarm, 7.0, 1.9, true)
	p.part("grip", FARM_F, HAND_F, farm, 7.6, 1.2, true)
	if not light:
		p.part("pauldron", UARM_F, -1, 0.0, 8.4, 0.0, true)
	# 눈에서 번지는 빛과 투구 옆 등(돌진 예고, 빛 채널 1)
	p.bone = HEAD
	if ace:
		p.glow(SCOPE, 7.5, 6.0, Color(eye_col, 0.62), 2.2)
	elif light:
		p.glow(EAR, 4.5, 4.0, Color(eye_col.r, eye_col.g * 0.8, eye_col.b * 0.7, 0.34), 2.2)
	else:
		p.glow(Vector2(4.6, -5.1), 7.0, 5.0, Color(eye_col.r, eye_col.g * 0.8, eye_col.b * 0.7, 0.50), 2.2)
	p.chan = 1
	p.lamp(EAR if light else LAMP, 1.0 if light else 1.35, Color(1.0, 0.30, 0.22), 8.0, 0.9)
	p.chan = 0

# 로봇의 몸. 순서와 깊이는 정찰병과 같고, 허리띠가 없는 대신 대형 로봇만 덧판을 입는다.
func _paint_robot(p: BakedPainter) -> void:
	var cap: String = "big_pauldron" if big else "pauldron"
	p.bone = SHADE
	p.shade(Vector2(0.0, 0.7), 23.0, 3.6, 0.80)
	p.tone = 0.82
	p.part("sleeve", UARM_B, FARM_B, uarm, -6.5, 1.9)
	p.part(cap, UARM_B, -1, 0.0, -6.2)
	p.part("palm", FARM_B, HAND_B, farm, -4.5, 1.2)
	p.part("leg", THIGH_B, SHIN_B, thigh, -4.5)
	if big:
		p.part("shin_plate", SHIN_B, -1, 0.0, -4.0)
	p.part("boot", SHIN_B, FOOT_B, shin, -4.5, 1.7)
	p.tone = 1.0
	p.part("radio", PACK, -1, 0.0, -2.5)
	p.part("torso", CHEST, HIP, 0.0, 0.0, 3.4, true)
	p.part("leg", THIGH_F, SHIN_F, thigh, 3.4, 2.6, true)
	if big:
		p.part("shin_plate", SHIN_F, -1, 0.0, 3.6, 0.0, true)
	p.part("boot", SHIN_F, FOOT_F, shin, 3.5, 1.7, true)
	p.chan = 2
	p.part("big_helmet" if big else "helmet", HEAD, -1, 0.0, 1.8, 0.0, true)
	p.chan = 0
	if big:
		p.part("chest_plate", CHEST, HIP, 0.0, 4.4, 3.4, true)
	p.part("arm_mg" if mg else "gun", GUN, -1, 0.0, 5.4, 0.0, true)
	p.part("tips", TIPS, -1, 0.0, 6.0)
	p.part("sleeve", UARM_F, FARM_F, uarm, 7.0, 1.9, true)
	p.part("grip", FARM_F, HAND_F, farm, 7.6, 1.2, true)
	p.part(cap, UARM_F, -1, 0.0, 8.4, 0.0, true)
	# 렌즈에서 번지는 빛(빛 채널 2)과 머리 옆의 등(돌진 예고, 빛 채널 1). 등의 유리는 머리에 함께 구웠고 여기서는 켜졌을 때의 빛만 얹는다
	p.bone = HEAD
	p.chan = 2
	p.glow(LENS, 5.4, 4.8, Color(LENS_COL, 0.42), 2.0)      # 총구 쪽을 덮지 않을 만큼만
	p.chan = 1
	p.glow(LAMP, 3.0, 3.0, Color(1.0, 0.62, 0.50, 1.0), 1.2)
	p.glow(LAMP, 11.0, 11.0, Color(1.0, 0.30, 0.22, 0.95), 2.0)
	p.chan = 0

func _dress_baked() -> void:
	mat.set_shader_parameter("bars", PackedVector4Array([
		Vector4(UARM_F, -1.5, 7.2, 3.6), Vector4(FARM_F, 0.0, 7.4, 2.3), Vector4(100 + GUN, -7.0, 11.0, 1.6), Vector4(HEAD, -8.0, -2.0, 4.8),
		Vector4(THIGH_F, 0.5, 11.0, 3.4), Vector4(SHIN_F, 0.0, 10.4, 2.6), Vector4(CHEST, -14.0, -3.0, 5.2), Vector4(0, 0, 0, 0)]))
	mat.set_shader_parameter("bar_z", PackedVector4Array([Vector4(7.0, 7.0, 5.4, 1.8), Vector4(3.4, 3.5, 0.0, 0.0)]))
	if light:
		return                       # 눈에서 나는 빛이 없다
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(HEAD, LENS.x, LENS.y, 5.0) if robo else Vector4(HEAD, SCOPE.x, SCOPE.y, 5.0) if ace else Vector4(HEAD, 5.6, -5.1, 4.5), Vector4.ZERO]))
	mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(0.95, 0.42, 1.50, 9.0) if ace else Vector4(1.50, 0.34, 0.22, 9.0), Vector4.ZERO]))

func _paint_arm(p: ActorPainter, front: bool, tone: float) -> void:
	paint_arm(p, front, tone, cloth, BLACK, Vector4(2.6, 2.2, 2.3, 1.9))
	# 들이받는 어깨판. 두 장을 겹쳤고, 노란 계급 표시를 세로로 두 줄 붙였다.
	p.tone = tone
	p.bone = UARM_F if front else UARM_B
	p.plate(1.2, Vector2(0.0, -0.10))
	p.sep = 0.5 if front else 0.0
	p.shape(p.rounded([Vector2(-3.9, 1.0), Vector2(4.1, 0.6), Vector2(3.3, 5.2), Vector2(-3.1, 5.4)], 1.0), bone)
	p.shape(p.smooth([Vector2(-4.4, 1.6), Vector2(-4.4, -2.2), Vector2(-1.4, -4.4), Vector2(2.8, -3.8), Vector2(4.8, -0.4), Vector2(4.2, 2.6), Vector2(0.0, 3.0)], 4), red)
	p.sep = 0.0
	p.outline = false
	p.lit(0.55)
	for i in 2:
		var x: float = -0.6 + 2.1 * float(i)
		p.shape(p.rounded([Vector2(x, -1.6), Vector2(x + 1.2, -1.7), Vector2(x + 1.0, 1.5), Vector2(x - 0.2, 1.6)], 0.2), BAND)
	p.outline = true
	p.tone = 1.0

func _paint_torso(p: ActorPainter) -> void:
	p.bone = HIP
	p.cloth(2.2)
	p.shape(p.smooth([Vector2(-5.4, -3.6), Vector2(5.0, -3.6), Vector2(5.6, 0.4), Vector2(1.6, 3.0), Vector2(-2.8, 3.0), Vector2(-5.8, 0.6)], 4), cloth)
	# 등에 멘 무전기
	p.bone = PACK
	p.plate(0.8)
	p.shape(p.rounded([Vector2(-4.6, -14.0), Vector2(-8.8, -13.4), Vector2(-9.2, -5.4), Vector2(-4.6, -4.8)], 0.9), STEEL.darkened(0.15))
	p.stroke([Vector2(-7.6, -13.4), Vector2(-8.8, -22.5)], 0.8, STEEL)
	p.bone = CHEST
	p.sep = 0.4
	p.cloth(3.0)
	p.shape(p.smooth([Vector2(-2.8, -17.0), Vector2(-7.0, -14.8), Vector2(-7.4, -9.0), Vector2(-5.6, -3.6), Vector2(-5.6, -1.0),
			Vector2(5.2, -1.0), Vector2(5.2, -4.0), Vector2(7.6, -8.4), Vector2(7.4, -13.4), Vector2(3.6, -17.0)], 4), deep)
	p.sep = 0.0
	# 가슴판
	p.bone = BREAST
	p.plate(1.4, Vector2(0.05, -0.10))
	p.shape(p.rounded([Vector2(-1.8, -15.4), Vector2(5.0, -15.2), Vector2(8.2, -11.6), Vector2(7.4, -6.4), Vector2(0.4, -5.8), Vector2(-2.8, -9.4)], 1.4), red)
	p.outline = false
	# 가슴판 가운데 이음매와 앞섶 주머니
	p.stroke([Vector2(2.6, -15.0), Vector2(3.4, -10.6), Vector2(2.8, -6.2)], 0.6, deep.darkened(0.25))
	p.plate(0.5, Vector2(0.0, -0.2))
	p.shape(p.rounded([Vector2(3.9, -10.6), Vector2(7.2, -10.4), Vector2(6.8, -7.4), Vector2(3.6, -7.2)], 0.5), deep)
	# 띠와 탄주머니
	p.bone = CHEST
	p.plate(0.6)
	p.shape(p.box(-5.8, -3.4, 5.5, -1.2, 0.5), BLACK)
	p.shape(p.box(-3.8, -4.2, -0.8, 0.8, 0.6), STEEL.darkened(0.25))
	p.shape(p.box(0.2, -4.2, 3.2, 0.8, 0.6), STEEL.darkened(0.25))
	p.outline = true

func _paint_head(p: ActorPainter) -> void:
	p.bone = HEAD
	p.push(Vector2(0.2, 0.0), 0.0, Vector2(1.04, 1.0))
	p.sep = 0.5
	p.cloth(1.2)
	p.shape(p.smooth([Vector2(-3.0, 0.8), Vector2(-3.2, -2.4), Vector2(3.0, -2.4), Vector2(3.4, 0.8)], 3), BLACK)
	# 얼굴 가리개
	p.plate(0.8)
	p.shape(p.smooth([Vector2(0.6, -7.8), Vector2(5.4, -7.6), Vector2(5.8, -4.4), Vector2(4.6, -0.8), Vector2(1.4, -0.4), Vector2(-1.0, -3.0)], 4), Color(0.075, 0.055, 0.075))
	# 각진 투구. 앞챙이 눈 위로 나온다.
	p.cloth(2.8)
	p.puff = 0.95
	p.dome = 0.62
	p.shape(p.rounded([Vector2(-4.9, -1.6), Vector2(-5.6, -6.4), Vector2(-3.8, -10.4), Vector2(1.4, -11.2), Vector2(4.9, -9.6), Vector2(7.0, -6.6), Vector2(1.0, -6.2),
			Vector2(-0.4, -2.0)], 1.6, 4), red)
	p.sep = 0.3
	p.outline = false
	# 투구 앞에서 뒤로 넘어가는 밝은 띠
	p.plate(0.6, Vector2(0.0, -0.3))
	p.shape(p.smooth([Vector2(4.6, -9.9), Vector2(1.4, -11.5), Vector2(-2.6, -10.9), Vector2(-5.0, -8.4), Vector2(-3.8, -8.0), Vector2(-1.8, -9.6), Vector2(1.4, -10.0), Vector2(4.0, -8.9)], 3), bone.darkened(0.14))
	p.sep = 0.0
	# 눈. 챙 아래 붉은 한 줄.
	p.lit()
	p.shape(p.rounded([Vector2(1.4, -6.0), Vector2(6.0, -6.1), Vector2(5.8, -4.0), Vector2(1.7, -4.2)], 0.5), eye_col)
	p.glow(Vector2(4.6, -5.0), 6.4, 4.6, Color(eye_col.r, eye_col.g, eye_col.b, 0.55), 2.0)
	if ace:
		p.plate(0.8)
		p.shape(p.box(3.6, -6.9, SCOPE.x, -3.1, 0.7), STEEL.darkened(0.4))
		p.lit()
		p.disc(SCOPE, 0.9, 1.8, eye_col)
	# 투구 옆 등. 돌진 예고 때 켜진다.
	p.plate(0.5)
	p.disc(Vector2(-2.3, -5.4), 1.7, 1.7, BLACK)
	p.chan = 1
	p.lamp(Vector2(-2.3, -5.4), 1.1, Color(1.0, 0.30, 0.22), 7.0, 0.8)
	p.chan = 0
	p.outline = true
	p.pop()

func _paint_gun(p: ActorPainter) -> void:
	p.bone = GUN
	p.sep = 0.45
	p.plate(0.7)
	# 개머리판, 탄창, 몸체, 총열 덮개와 총열
	p.shape(p.rounded([Vector2(-2.4, -2.9), Vector2(-8.5, -2.9), Vector2(-8.5, 1.4), Vector2(-7.4, 1.4), Vector2(-2.6, -0.5)], 0.5), STEEL.darkened(0.45))
	p.shape(p.rounded([Vector2(2.6, -0.6), Vector2(5.0, -0.6), Vector2(5.6, 5.0), Vector2(3.4, 5.2)], 0.5), STEEL.darkened(0.45))
	p.shape(p.box(12.0, -2.7, _end().x, -1.1, 0.3), STEEL.darkened(0.45))
	if ace:
		p.shape(p.box(-1.8, -7.0, 6.4, -4.6, 0.6), STEEL.darkened(0.5))
	p.shape(p.rounded([Vector2(-3.0, -3.4), Vector2(7.0, -3.4), Vector2(7.2, -0.5), Vector2(-1.4, -0.1), Vector2(-3.0, -0.5)], 0.6), STEEL.darkened(0.18))
	p.shape(p.box(6.7, -3.0, 10.8, -0.5, 0.4), STEEL.darkened(0.40))
	p.shape(p.box(10.5, -2.9, 13.3, -0.9, 0.3), STEEL.darkened(0.26))
	p.outline = false
	p.shape(p.box(-1.4, -4.5, 4.0, -3.7, 0.2), STEEL.darkened(0.45))
	p.shape(p.box(12.6, -4.1, 13.2, -2.8, 0.1), STEEL.darkened(0.45))
	p.outline = true
	p.sep = 0.0

func _pose(dt: float) -> void:
	var v: Vector2 = read_stairs(vel() / bulk, dt)
	var fwd: float = v.x * face()
	var speed: float = maxf(absf(fwd), sidle)      # 길을 비켜 줄 때는 앞뒤로 걷는다
	var state: int = int(mf("state"))
	var ground: bool = grounded()
	soar(v, ground, dt)
	var up: bool = mb("raised")
	_fire = ease_to(_fire, 1.0 if state == FIRE and not b("lantern") and not up else 0.0, 14.0, dt)      # 손전등을 켠 경비와 뛰어오르는 경비는 무릎을 꿇지 않는다
	_level = ease_to(_level, 1.0 if up else 0.0, 14.0, dt)
	_tell = ease_to(_tell, 1.0 if state == TELL else 0.0, 18.0, dt)
	_rush = ease_to(_rush, 1.0 if state == CHARGE else 0.0, 20.0, dt)
	_rest = ease_to(_rest, 1.0 if state == REST else 0.0, 9.0, dt)
	_flee = ease_to(_flee, 1.0 if b("flees") else 0.0, 12.0, dt)
	_dip = ease_to(_dip, 1.0 if mb("crouching") else 0.0, 22.0, dt)
	if not mb("swinging"):               # 내리치는 동안에는 치켜든 자리에서 이어진다
		_wind = ease_to(_wind, 1.0 if mb("winding") else 0.0, 12.0 if mb("winding") else 30.0, dt)
	_blow_into(dt)
	read_mood(dt)
	_beam = ease_to(_beam, 1.0 if b("lantern") else 0.0, 10.0, dt)
	_call = ease_to(_call, 1.0 if b("calling") else 0.0, 13.0, dt)
	_glare = ease_to(_glare, 1.0 if b("glared") else 0.0, 16.0 if b("glared") else 7.0, dt)
	_kick = maxf(0.0, _kick - dt * 8.0)
	if just_fired():
		_kick = 1.0
	var moved: float = gone(v.x, dt) * face() + sidle * dt
	# 어두운 방에서 소리를 듣고 오거나 자리를 옮길 때는 걷기에 빠른 속도라 가볍게 뛴다. 걸음으로 그리면 발이 종종거린다.
	_jog = b("lantern") and fwd > (100.0 if _jog else 112.0)
	var rush: bool = _rush > 0.5 or _flee > 0.3
	var bolt: float = maxf(_rush, _flee)
	var run: bool = rush or _jog
	var stride: float = stair_stride(112.0 if rush else (88.0 if _jog else lerpf(50.0, 58.0, alert)), 3.0 if rush or _jog else 2.0)
	stir(fwd, 240.0 if rush else (125.0 if _jog else 66.0), run, stride, ground, dt)

	var breath: float = 0.0 if robo else sin(clock * 1.9)
	_g.hip = Vector2(-0.6, -23.2 + breath * 0.3)
	_g.lean = 0.06 + breath * 0.01
	_g.head = 0.02
	_g.ff = Vector2(5.2, 0.0)
	_g.fa = 0.0
	_g.bf = Vector2(-5.4, 0.0)
	_g.ba = 0.0
	_g.gun = Vector2(4.6, 10.4 + breath * 0.25)
	_g.ga = 0.55
	_g.off = Vector2(3.0, 9.6)
	_g.two = 1.0
	_g.turn = 0.0
	_g.hips = 0.0
	_g.drop = 0.0
	# 싸울 태세. 무릎을 굽히고 총을 어깨까지 올려 요원을 겨눈 채 움직인다.
	_g.hip = _g.hip.lerp(Vector2(-1.2, -21.0 + breath * 0.3), alert)
	_g.lean = lerpf(_g.lean, 0.16, alert)
	_g.ff.x += 1.8 * alert
	_g.bf.x -= 2.0 * alert
	_g.gun = _g.gun.lerp(Vector2(4.2, 9.6), alert)
	_g.ga = lerpf(_g.ga, 0.10, alert)
	stand_on_stairs(_g)
	if lead < 0.0:
		_g.swap_feet()
	_walk = ease_to(_walk, clampf(speed / 40.0, 0.0, 1.0) if ground else 0.0, 12.0, dt)
	if ground:
		stride_into(_g, run, moved, stride, _walk)
	var s: float = cos(TAU * (phase - (0.32 if run else 0.54)))      # 1 이면 보는 쪽 팔이 앞, -1 이면 뒤
	var thud: float = cos(2.0 * TAU * (phase - 0.11))                # 디딜 때마다 손이 덜컥 내려앉는다
	var calm: float = _walk * (1.0 - alert) * (1.0 - bolt)
	var ahead: float = fore(run, stride, fwd, dt)
	_g.hip = _g.hip.lerp(Vector2(0.6 + ahead, lerpf(-22.8, -20.6, alert)), _walk)
	_g.lean = lerpf(_g.lean, lerpf(0.12, 0.22, alert), _walk)
	# 순찰할 때는 총을 한 손에 내려 들고 빈 팔을 흔든다. 요원을 알아채면 두 손으로 겨눈 채 낮게 걷는다.
	_g.gun = _g.gun.lerp(Vector2(4.2 + s * 0.9, 9.4 + thud * 0.7), _walk * alert)
	_g.ga = lerpf(_g.ga, 0.10 + thud * 0.04, _walk * alert)
	_g.gun = _g.gun.lerp(hand_at(0.0 + 0.40 * s, 0.56 + 0.20 * s - 0.08 * thud), calm)
	_g.ga = lerpf(_g.ga, 0.64 - 0.20 * s, calm)
	_g.off = _g.off.lerp(hand_at(0.06 - 0.56 * s, 0.56 - 0.30 * s - 0.08 * thud), calm)
	_g.two = lerpf(_g.two, 0.0, calm)
	# 돌진. 앞어깨를 내밀고 고개를 묻은 채 빈 팔을 크게 젓는다.
	if _rush > 0.01:
		_g.hip = _g.hip.lerp(Vector2(-2.6 + ahead, -18.8), _rush)
		_g.lean = lerpf(_g.lean, 0.86, _rush)
		_g.head = lerpf(_g.head, -0.34, _rush)
		_g.gun = _g.gun.lerp(Vector2(1.8 + s * 2.2, 8.4 - s * 0.8), _rush)
		_g.ga = lerpf(_g.ga, 0.95 - 0.12 * s, _rush)
		_g.off = _g.off.lerp(hand_at(-0.05 - 1.05 * s, 1.45 - 0.25 * s), _rush)
		_g.two = lerpf(_g.two, 0.0, _rush)
		_g.turn += 0.18 * _rush
	# 달아난다. 몸을 앞으로 기울이고 보폭을 넓혀 두 팔을 크게 젓는다. 총은 앞손에 쥔 채 함께 흔들린다.
	if _flee > 0.01:
		_g.hip = _g.hip.lerp(Vector2(-1.6 + ahead, -20.4), _flee)
		_g.lean = lerpf(_g.lean, 0.50, _flee)
		_g.head = lerpf(_g.head, -0.16, _flee)
		_g.gun = _g.gun.lerp(hand_at(0.10 + 0.86 * s, 1.20 + 0.22 * s), _flee)
		_g.ga = lerpf(_g.ga, 0.62 - 0.42 * s, _flee)
		_g.off = _g.off.lerp(hand_at(-0.05 - 1.05 * s, 1.40 - 0.25 * s), _flee)
		_g.two = lerpf(_g.two, 0.0, _flee)
	var soft: float = STIFF if robo else 1.0
	sway_into(_g, _patrol, calm * soft)
	sway_into(_g, _hunt, _walk * alert * (1.0 - bolt) * soft)
	sway_into(_g, _charge, _walk * bolt)

	st.copy(_g)
	hover(24.8, lerpf(1.3, 0.95, _level), 1.0)      # 뛰어올라 쏠 때는 무릎을 덜 당긴다. 웅크린 채 떠 있는 것처럼 보이지 않게 한다
	if robo:
		st.hip.y += land * 4.0        # 무거운 몸이라 뛰어내리면 무릎을 더 깊이 굽힌다
		st.lean += land * 0.12
	look_after(1.0 - bolt, 0.80)
	st.toward(_start_pose, start)
	st.toward(_dip_pose, _dip)
	st.toward(_glare_pose, _glare)
	st.toward(_call_pose, _call)
	st.toward(_fire_pose, _fire)
	st.toward(_tell_pose, _tell)
	st.toward(_rest_pose, _rest)
	st.toward(_wind_pose, _wind)
	st.toward(_blow_pose, _blow)
	if _rest > 0.05:
		st.hip.y += sin(clock * 9.0) * 0.7 * _rest
		st.lean += sin(clock * 9.0) * 0.03 * _rest
	if _tell > 0.05:
		# 땅을 고르는 뒷발과 부르르 떠는 몸
		st.hip.x += sin(clock * 46.0) * 0.45 * _tell
		st.bf += Vector2(sin(clock * 15.0) * 1.6, -0.7) * _tell
	st.lean -= hurt * 0.36 + _kick * 0.05
	st.head -= hurt * 0.3
	st.hip += Vector2(-hurt * 1.8 - _kick * 0.7, hurt * 0.8)
	# 요원을 알고 있는 동안에는 개머리를 어깨에 붙이고 총구를 내린 채 고개를 들고 걷는다(움직이거나 돌아설 때의 로 레디 자세).
	# 쏘기 전에는 무릎을 꿇으며 총구를 수평으로 올리고 뺨을 총에 댄다. 몸과 총구와 고개가 함께 바뀌어 쏠 때를 미리 알 수 있다.
	# 다른 동작을 하는 동안에는 그 동작의 자리에 총을 둔다.
	var busy: float = maxf(maxf(maxf(bolt, _tell), maxf(_rest, _dip)), maxf(maxf(start, maxf(_wind, _blow)), maxf(_call, _glare)))
	# 손전등을 켜고 있으면 총을 수평으로 들고 비춘다(어두운 방).
	var held: float = maxf(maxf(alert, _beam) * (1.0 - busy), maxf(_fire, _level * (1.0 - _dip))) * (1.0 - 0.7 * turned * turned)
	brace(0.6 - 0.3 * held)
	trail(dt, 1.0 - 0.6 * held)
	shoulder_gun(held, lerpf(lerpf(0.52 + look * 0.8, 0.04 + f("lantern_tilt"), _beam), 0.05 + f("gun_tilt"), maxf(_fire, _level)) - _kick * 0.06, _kick * 1.4, 3.0 * maxf(_fire, _level))
	hang(dt)
	climb_into()
	plant(moved * (1.0 - _blow), dt, ground)      # 내지르며 내디딜 때는 두 발이 몸과 함께 나간다. 뒷발을 바닥에 붙여 두면 다리가 찢어지며 주저앉는다
	on_treads(ground)
	solve()
	haul(7.4, 3.8, 0.55, dt)
	_burn(v, ground, dt)
	put(BREAST, tip(CHEST, Vector2(5.4 * (cos(FACE - st.turn) - cos(FACE)), 0.0)), bone_angle(CHEST))
	if _swept != null:
		if _blow_t > 0.0 and _blow < 0.999 and mb("swinging"):
			_swept.feed(_on_body(tip(HAND_F, Vector2.ZERO)), _on_body(tip(GUN, butt)))
		_swept.step(dt)
	# 돌진 예고 등. 예고가 시작되면 바로 켜지고 초당 세 번보다 느리게 깜빡인다.
	_tell_t = _tell_t + dt if state == TELL else 0.0
	glow.x = maxf(maxf(_rush, _wind), _tell * (1.0 if fmod(_tell_t * 2.8, 1.0) < 0.62 else 0.2))
	show_flash(_end(), _kick, Fx.ENEMY_FLASH, 20.0)

# 내리치는 동작은 시간으로 센다. 느리게 돌기 시작해 앞에 닿을 때 가장 빠르고, 뻗은 채로 잠깐 멈춰 있다가 거둔다.
# 전에는 세 프레임 만에 자세가 바뀌고 바로 거두어서, 쳤는지조차 알아보기 어려웠다.
const HELD: float = 0.12             # 다 내리친 다음 뻗은 채로 머무는 시간
var _blow_t: float = 0.0             # 내리친 정도(0~1). 1 을 넘은 만큼은 뻗은 채로 머문 시간이다
var _swept: SwingTrail = null

func _blow_into(dt: float) -> void:
	if mb("swinging"):
		if _blow_t <= 0.0:
			if _swept == null:
				_swept = SwingTrail.on(self, Color(1.0, 0.80, 0.74, 0.85))
			_swept.clear()
		_wind = ease_to(_wind, 1.0, 40.0, dt)      # 달려들던 경비는 치켜들 틈이 없었으므로 내리치면서 든다
		_blow_t = minf(_blow_t + dt / SwingTrail.LAND, 1.0)
		_blow = pow(_blow_t, 1.6)
		_held = HELD
	elif _held > 0.0:
		_held -= dt
	else:
		_blow_t = 0.0
		_blow = ease_to(_blow, 0.0, 8.0, dt)

# 고개를 나누어 돌린다. look 은 부드럽게 따라가는 값이라 가장 가까운 칸으로 옮겨 쓴다.
func look_after(k: float, gun: float) -> void:
	if not robo:
		super(k, gun)
		return
	var smooth: float = look
	_notch = move_toward(_notch, snappedf(look, NOTCH), 4.0 * get_process_delta_time())
	look = _notch
	super(k, gun)
	look = smooth

# 로봇이 꺼진다. 렌즈가 깜박이다 꺼지고, 끊어진 전선에서 불꽃이 튀고 몸에서 연기가 오른다.
const SHORTS: Array[float] = [0.14, 0.40, 0.66, 0.98]      # 쓰러지기 시작한 뒤 불꽃이 튀는 때
func _pose_dying(t: float, dt: float) -> void:
	super(t, dt)
	if not robo:
		return
	glow.x = 0.0
	glow.y = 0.0 if t > 0.62 else (1.0 if sin(t * 61.0) + sin(t * 23.0) > 0.5 * t else 0.12)
	if _smoke_in == null or _shorts >= SHORTS.size() or t < SHORTS[_shorts]:
		return
	var from: Vector2 = to_global(_on_body(tip(CHEST, Vector2(0.0, -5.0)) if _shorts % 2 == 0 else tip(HEAD, Vector2(0.0, -2.0))))
	Fx.spark_shower(_smoke_in, from, 0.62 if _shorts == 0 else 0.42)
	if _shorts > 0:
		Fx.steam_puff(_smoke_in, from, Vector2(-0.10, -1.0).normalized(), 0.62, Color(0.30, 0.30, 0.32, 0.60))
	_shorts += 1

# 로봇(Enemy.robot)은 두 발바닥에서 불꽃을 뿜으며 뛰어오른다. 사람보다 훨씬 높이 뜨는 이유가 눈에 보이게 한다.
func _burn(v: Vector2, ground: bool, dt: float) -> void:
	var on: bool = not ground and v.y < -40.0 and b("robot")
	if on and _jet <= 0.08:
		if _jets == null:
			_jets = Fx.canvas(self, _draw_jets)
			_jets.show_behind_parent = true
		var feet: Vector2 = (host as Node2D).global_position
		Fx.smoke_pop(host.get_parent(), feet + Vector2(0.0, -4.0), 0.8, Color(0.34, 0.32, 0.33), feet.y)
		FxLight.flash(feet + Vector2(0.0, -8.0), Fx.ENEMY_FLASH, 1.6, 150.0, 0.25, 34.0, 10.0)
	_jet = ease_to(_jet, 1.0 if on else 0.0, 30.0 if on else 18.0, dt)
	if _jets != null:
		_jets.visible = _jet > 0.08
		_jets.queue_redraw()

func _draw_jets(ci: Node2D) -> void:
	var i: int = 0
	for bone: int in [FOOT_B, FOOT_F]:
		var at: Vector2 = _on_body(tip(bone, Vector2(0.6, 2.4)))
		var long: float = (30.0 + 4.0 * sin(clock * 41.0 + float(i) * 2.0)) * _jet
		Fx.shape(ci, FxRecipes.K_GLOW, at + Vector2(0.0, long * 0.3), Vector2(20.0, 26.0) * _jet, Color(1.0, 0.46, 0.18, 0.55 * _jet))
		ci.draw_set_transform(at, PI + bone_angle(bone) * 0.4, Vector2.ONE)
		Fx.shape(ci, FxRecipes.K_FLAME, Vector2(0.0, -long * 0.5), Vector2(5.2, long * 0.5), Color(1.0, 0.60, 0.26, 0.95), fposmod(clock * 1.5 + float(i) * 0.4, 1.0), 9 + i * 8)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Fx.shape(ci, FxRecipes.K_CORE, at + Vector2(0.0, 3.0), Vector2(4.6, 7.0) * _jet, Color(1.0, 0.88, 0.70, 0.95 * _jet))
		i += 1

# 지금 그려진 총구의 자리(월드). 탄의 그림이 여기서 시작한다.
func muzzle_at() -> Vector2:
	return to_global(_on_body(tip(GUN, _end())))
