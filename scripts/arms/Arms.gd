class_name Arms
extends RefCounted

# 적이 들고 있다가 떨어뜨리는 총 셋. 요원이 주워 든 동안에는 원래 총 대신 이것을 쏘고, 다 쏘면 버린다(HeldArm).
# 본편에는 기관총과 저격총만 나온다(2027-01-02 사용자가 해 보고 골랐다). 유탄 발사기는 시험 방(?try=guns)에만 있다.
# 총의 숫자는 모두 여기에 있다. 셋은 잘하는 일이 서로 다르다.
#   기관총       경비 로봇이 들고 있다. 몰려오는 떼를 쓸어버린다
#   저격총       저격수가 들고 있다. 멀리 있는 적을 한 발에 쓰러뜨리고 한 줄로 선 적을 방패까지 셋을 뚫는다
#   유탄 발사기   유탄병이 들고 있다. 뭉쳐 있는 적을 방패까지 한꺼번에 날려 버린다
# 기관총과 유탄 발사기는 적 자료에 {"arms": "mg"} 처럼 적는다. 기관총을 든 로봇은 모습이 다르고 세 발을 잇달아 쏜다.
# 저격수는 모두 똑같이 생겼으므로 누구나 저격총을 떨어뜨린다(StageWaves._spawn_enemy). 어떤 저격수만 떨어뜨리면 겉으로 가려낼 수 없다.

const MG: String = "mg"
const RIFLE: String = "rifle"
const TUBE: String = "tube"

# 스테이지의 모듈은 이 둘을 이름이 아니라 경로로 부른다. 이름으로 부르면 Stage 와 함께 한 번에 읽혀야 하는 묶음이 커져서, 첫 방에 들어갈 때 화면이 더 오래 멈춘다(tools/load_order.py).
const HELD: String = "res://scripts/arms/HeldArm.gd"
const FALLEN: String = "res://scripts/arms/FallenArm.gd"

# 한 자루가 떼 두 무리쯤을 맡는다. 처음에는 기관총 60발, 저격총이 줄 위의 적 모두, 유탄 6발이었는데 해 본 사용자가 재미는 있지만 너무 세다고 했다(2027-01-02).
# 봇으로 재니 기관총 한 자루가 적을 열일곱쯤 잡았다. 본편의 무리 하나는 둘에서 넷이다. 재는 방법은 docs/design/weapon_pickups.md 에 있다.
# rounds 는 탄 수, gap 은 다음 발까지의 시간, harm 은 한 발의 피해, slow 는 쏜 뒤 발이 느려지는 시간이다.
# part 부터는 그림이 읽는다(AgentRig.take_arm). tip 은 총구, hold 는 받치는 손, butt 는 개머리의 끝, sight 는 눈이 오는 자리, low 는 손잡이에서
# 총의 바닥까지, ends 는 떨어진 총이 바닥에 닿는 귀퉁이들, kick 은 반동의 세기, settle 은 반동이 가라앉는 빠르기, flash 는 총구 불꽃의 반너비다.
const KINDS: Dictionary = {
	MG: {
		"name": "기관총", "tag": "기관총 %d발", "swap": "기관총으로 바꾸기 (%d발)", "rounds": 45, "gap": 0.1, "harm": 1, "slow": 0.20, "sound": "mg_fire",
		"part": "arm_mg", "tip": Vector2(24.0, -1.9), "hold": Vector2(7.4, 0.6), "butt": Vector2(-9.5, -1.6), "low": 7.0,
		"ends": [Vector2(-9.8, 1.6), Vector2(-9.8, -3.0), Vector2(5.0, 7.0), Vector2(9.0, 7.0), Vector2(24.0, -0.8), Vector2(24.0, -3.0), Vector2(4.0, -7.6), Vector2(-2.0, 4.6)],
		"kick": 0.55, "settle": 2.0, "flash": 21.0,
	},
	RIFLE: {
		"name": "저격총", "tag": "저격총 %d발", "swap": "저격총으로 바꾸기 (%d발)", "rounds": 6, "gap": 0.8, "harm": 5, "slow": 0.45, "sound": "enemy_sniper_fire",
		"part": "arm_rifle", "tip": Vector2(30.5, -2.05), "hold": Vector2(7.6, -0.1), "butt": Vector2(-10.8, -1.0), "sight": Vector2(-3.0, -6.8), "low": 4.8,
		"ends": [Vector2(-11.0, -3.2), Vector2(-11.0, 2.5), Vector2(30.5, -0.6), Vector2(30.5, -3.5), Vector2(4.2, 4.4), Vector2(3.6, -7.7), Vector2(10.7, -7.6), Vector2(-1.6, 4.8)],
		"kick": 2.6, "settle": 0.45, "flash": 34.0,
	},
	TUBE: {
		"name": "유탄 발사기", "tag": "유탄 발사기 %d발", "swap": "유탄 발사기로 바꾸기 (%d발)", "rounds": 6, "gap": 0.8, "harm": 4, "slow": 0.45, "sound": "bomb_throw",
		"part": "arm_tube", "tip": Vector2(17.6, -3.0), "hold": Vector2(7.2, 2.8), "butt": Vector2(-9.0, -1.4), "low": 5.0,
		"ends": [Vector2(-9.4, 1.2), Vector2(-9.4, -3.6), Vector2(-1.4, 5.0), Vector2(11.4, 4.6), Vector2(17.8, -0.4), Vector2(17.8, -5.6), Vector2(3.0, -9.0)],
		"kick": 2.0, "settle": 0.5, "flash": 26.0,
	},
}

const SPREAD: float = 2.5            # 기관총 총알이 위아래로 벌어지는 각(도)
const MG_REACH: float = 1.3          # 기관총 총알은 원래 총보다 이만큼 멀리 간다
const LINE: float = 900.0            # 저격총이 닿는 거리. 화면의 끝쯤이다
const LINE_HALF: float = 5.0         # 조준선에서 위아래로 이만큼까지 맞는다
const THROUGH: int = 3               # 저격총 한 발이 맞히는 적의 수. 하나를 지날 때마다 피해가 반으로 준다. 스킬 "관통"(Bullet)과 같은 규칙이다
# 처음에는 45도로 높이 쏘아 올려서 발판 위의 적까지 잡게 했다. 그러면 앞의 400픽셀 안에 있는 적은 머리 위로 넘어가 버려서, 정작 다가오는 적을 못 막았다.
# 거의 곧게 날아가다가 420픽셀쯤에서 바닥에 닿는다. 가는 길에 선 적은 앉아 있는 저격수까지 모두 맞고, 발판 위의 적은 원래 총처럼 뛰어서 쏜다.
const LOB: float = 1100.0            # 유탄이 나가는 빠르기
const TILT: float = 0.14             # 유탄을 쏘아 올리는 각(라디안)
const BLAST: float = 120.0           # 유탄의 폭발이 닿는 거리
const BLAST_MOST: int = 5            # 한 번의 폭발에 다치는 적의 수
const MOST: int = 2                  # 같은 총을 또 주우면 탄이 늘지만 처음의 이 배까지만 들 수 있다

# 이 방에서 적의 총을 주워 쓸 수 있는가. 어두운 방에서는 쓰지 않는다. 총소리를 내지 않고 하나씩 처리하는 방이라 연발로 쏘는 총이 규칙과 부딪친다.
static func live(room: Dictionary) -> bool:
	return not room.has("night")

# 바닥의 총 위에 뜨는 이름과, 바꿔 들라는 안내.
static func tag(kind: String, rounds: int) -> String:
	return Loc.t(str(KINDS[kind]["tag"])) % rounds

static func swap(kind: String, rounds: int) -> String:
	return Loc.t(str(KINDS[kind]["swap"])) % rounds

static func named(kind: String) -> String:
	return str(KINDS[kind]["name"])

static func full(kind: String) -> int:
	return int(KINDS[kind]["rounds"])
