class_name NightRules
extends RefCounted

# 어두운 방의 규칙과 숫자(docs/design/dark_rooms.md, dark_trial.md).
# 맵 자료에 "night" 가 있는 방에서만 켜진다. 밝은 방에서는 on 이 늘 거짓이고, 적과 요원은 예전 그대로 움직인다.
# 시험판의 방(Trial)에서는 trial 도 켜진다. 체력을 채워 주고, 화면 표시를 덜어 내고, 스킬을 따로 고르고, 끝 카드를 띄우는 일은
# 시험판의 틀에 드는 것이라 그때만 한다. 본편의 어두운 방은 체력과 경험치와 스킬이 다른 방과 똑같다.
# 장면의 차례와 되살아나는 일은 scripts/stage/StageNight.gd 가 맡는다.
# 적과 요원과 화면이 모두 이 파일을 부르므로 여기에는 숫자와 깃발만 둔다. StageNight 나 Enemy 를 이름으로 부르면
# 타이틀과 경로 지도까지 스테이지의 스크립트를 모두 읽게 된다(tools/load_order.py --check 가 본다).
#
#   빛과 어둠은 둘뿐이다. 등불 밑에 섰거나, 경비의 손전등에 비쳤거나, 총을 쏜 뒤 1초 동안이거나, 제 손전등을 켰으면 드러난 것이다.
#   드러난 요원은 멀리서도 보인다. 경비는 모두 손전등을 켜고 다니며, 어둠에 숨은 요원은 그 빛에 닿아야 보인다. 그래서 화면의 빛이 곧 경비의 눈이다.
#   전에는 경비가 소리를 들은 뒤에야 손전등을 켰고, 그전에는 바로 앞의 어둠만 보았다. 화면으로는 왜 못 보는지 알 수 없다는 말을 들었다(2026-12-27).
#   손전등을 끄고 있는 경비("unlit")는 숨어서 기다리는 사람이거나 VEIL 이 눈을 잃은 방의 사람이다. 이들은 DARK_SEE 까지 본다.
#   소리를 들은 경비는 곧바로 덤비지 않는다. 손전등을 멀리 비추며 소리가 난 자리로 와서 둘러본다(EnemySenses 의 SEEKING).
#   총은 가까이에서 쏘아도 소리가 난다. 조용히 쓰러뜨리려면 뛰어들어 제압한다(NightPounce).

const ROUTE: String = "route_dark_trial"       # 새로 지은 방
const ALLEY: String = "route_dark_alley"       # 본편의 첫 방에 같은 규칙을 입힌 것

# 보기
const LIT_SEE: float = 430.0         # 드러난 요원이 보이는 거리
const DARK_SEE: float = 190.0        # 손전등을 끈 경비가 어둠에 숨은 요원을 보는 거리
const BESIDE: float = 84.0           # 손전등을 켠 경비가 빛줄기 밖의 어둠을 보는 거리. 제 불빛에 눈이 익어 바로 앞밖에 못 본다
const BEHIND: float = 34.0           # 등 뒤는 몸이 닿을 때에야 안다
const KNOWN: float = 230.0           # 이미 싸우는 경비가 어둠 속에서 요원을 놓치지 않는 거리

# 듣기
const HEAR_SHOT: float = 760.0       # 총소리. 겨눌 수 있는 거리의 두 배를 넘게 간다. 크게 한 발 쏘면 그 자리에 있던 경비가 모두 안다
const HEAR_LAMP: float = 380.0       # 등이 깨지는 소리

# 반응. 사람은 보거나 듣고 나서 이만큼 뒤에야 움직인다. 총알은 그보다 먼저 닿으므로, 등 뒤에서 쏜 총에 돌아서서 맞는 일이 없다.
const REACT: float = 0.24

# 살피기
const WONDER: float = 0.55           # 소리를 듣고 멈춰 서 있는 시간. 손전등이 켜진다
const SEEK_SPEED: float = 125.0
const WALK: float = 84.0             # 순찰 걸음. 본편(70)보다 빨라야 어둠 속에서 돌아서기를 기다리는 시간이 지루하지 않고, 더 빠르면 발이 종종거린다
const LOOK: float = 2.0              # 소리가 난 자리에서 둘러보는 시간. 가운데에서 한 번 돌아선다
const NEAR: float = 50.0             # 소리가 난 자리에 이만큼 가까이 가서 멈춘다

# 싸우기
const AIM_TIME: float = 0.65         # 경비가 겨누는 시간. 그동안 총구에서 붉은 선이 뻗는다
const AIM_LOCK: float = 0.30         # 쏘기 전 이만큼은 붉은 선이 움직이지 않는다. 그때 선에서 비키면 맞지 않는다. 총알이 빨라서 쏜 뒤에는 늦다
const FIRE_GAP: float = 0.75
const SHOULDER: Vector2 = Vector2(0.0, -31.0)      # 발밑에서 총을 견착한 어깨까지
const TOUGH: int = 3                 # 마주 보는 경비를 쓰러뜨리는 데 드는 총알. 방탄조끼가 앞만 막아 주므로 뒤에서는 한 발이다
const FLINCH: float = 0.08           # 맞은 경비가 총을 겨누기까지 멈칫하는 시간. 보고 알아챌 때보다 빠르다
const BOLT: float = 3200.0           # 요원의 총알. 겨눌 수 있는 거리를 0.1초에 날아간다
const SHOT_SPEED: float = 1300.0     # 경비의 총알
const FIGHT_SPEED: float = 130.0
const HEARTS: int = 2                # 시험판의 요원이 버티는 횟수. 본편은 요원의 체력 그대로다
const HOLD: float = 0.18             # 폭발물을 익힌 요원이 스킬 단추를 이만큼 누르고 있으면 손전등을 켜는 대신 폭발물을 겨눈다

# 들켰을 때(NightAlarm)
const CALL: float = 1.15             # 무전을 치는 시간. 그동안은 쏘지 않는다. 세 발을 쉬지 않고 쏘면 끊을 수 있다
const ALARM: float = 10.0            # VEIL 이 방의 불을 다시 끄는 데 걸리는 시간
const CREW: Array[int] = [3, 6, 9]   # 만남마다 달려오는 증원. 한 발에 하나씩 쓰러지는 대신 셋씩 무리 지어 온다. 방의 자료에 "crew" 가 있으면 그것을 쓴다
const DAZED: float = 0.8             # 불이 다시 꺼진 뒤 경비가 아무것도 못 보는 시간. 요원이 그 자리를 벗어날 틈이다
const RUN: float = 200.0             # 불이 켜져 있는 동안 경비가 움직이는 빠르기
const BRIGHT_AIM: float = 0.52       # 불이 켜져 있는 동안 겨누는 시간

# VEIL 이 끊기는 자리. 방해 장치에서 이만큼 안에 들어서면 윤곽도 바닥의 줄도 조준도 없다. 장치를 부수면 돌아온다.
const JAM: float = 300.0

# VEIL 의 조준
const REACH: float = 330.0           # 총구에서 표적까지. 손전등보다 짧아서, 불을 켜고 다가오는 경비를 정면에서 먼저 쏠 수는 없다
const BRIGHT_REACH: float = 430.0    # 불이 켜져 있을 때. 경비가 요원을 보는 거리와 같다
const SIDE: float = 0.80             # 위아래로 돌릴 수 있는 각(라디안)
const SIDE_LAMP: float = 1.05        # 등은 머리 위에 있으므로 더 높이 든다
const CLOSE: float = 150.0           # 이 안의 모르는 경비에게는 총을 쏘는 대신 뛰어들어 제압한다. 80 이었는데 너무 짧아서 어렵다는 말을 들었다(2026-12-27)
const CLOSE_LIT: float = 80.0        # 빛을 사이에 두었거나 다음 한 발이 여럿에게 나뉘는 때에는 여기까지다. 빛을 가로지르는 총알은 눈에 띄므로, 대시로 뚫고 나가서 쏜다(NightShafts)

# 문
const DOOR_NEAR: float = 78.0        # 문의 가운데에서 이만큼 안에 서 있으면 VEIL 이 문을 연다
const DOOR_TIME: float = 1.7         # 여는 데 걸리는 시간. 자리를 뜨면 처음부터 다시 한다

# 손전등
const BEAM: float = 360.0
const BEAM_CALM: float = 170.0       # 아무것도 모르는 경비는 발 앞을 비추며 걷는다. 이만큼이 그 경비가 보는 거리다
const BEAM_GROW: float = 760.0       # 돌아서거나 손전등을 쳐들 때 빛이 뻗어 나가는 빠르기
const BEAM_HALF: float = 0.27        # 빛줄기가 벌어진 각의 반(라디안)

static var on: bool = false
static var trial: bool = false        # 시험판의 방인가
static var stage: Node = null         # StageNight
static var tough: int = TOUGH         # 이 방의 방탄조끼. 방의 자료에 "tough" 가 있으면 그것을 쓴다(StageNight)
static var blind: bool = false        # VEIL 이 눈을 잃은 방. 윤곽도 바닥의 줄도 조준도 없고 소리만 듣는다(NightRail)

# 시험판인지는 방의 이름으로 안다. Trial 이 켜고 끄게 하면, 끝맺지 않고 다음 방을 여는 도구에서 깃발이 켜진 채로 남는다.
static func begin(owner: Node) -> void:
	on = true
	trial = GameState.current_route_id == ROUTE or GameState.current_route_id == ALLEY
	stage = owner
	tough = TOUGH
	blind = false
	LightsOut.on = true
	LightsOut.see = DARK_SEE
	LightsOut.touch = BEHIND
	LightsOut.known = KNOWN
	LightsOut.wave_r = 0.0
	LightsOut.show(1.0)

static func end() -> void:
	on = false
	trial = false
	stage = null
	tough = TOUGH
	blind = false
	LightsOut.reset()

# 이 총알 한 발에 쓰러지는가. from_dir 은 총알이 날아가던 쪽이다(폭발은 0).
# 방탄조끼는 앞을 막아 준다. 방에 불이 켜져 있으면 VEIL 이 조끼의 틈을 보고 겨누므로 앞에서도 한 발이다. 연속 조준으로 겨눠 둔 경비도 그렇고,
# 눈이 부셔 팔로 얼굴을 가린 경비(Enemy.dazzle)는 팔을 든 만큼 조끼의 틈이 벌어져 있다.
static func fells(e: Node2D, from_dir: int) -> bool:
	if e.is_in_group("jammer"):
		return from_dir == 0
	return from_dir == 0 or from_dir == int(e.get("dir")) or (bright() and not cut_off()) or e.has_meta("marked") or e.get("reels") == true

# 들켜서 방에 불이 들어와 있는가.
static func bright() -> bool:
	return stage != null and stage.alarm.on

# 방해 장치 때문에 VEIL 이 끊겨 있는가.
static func cut_off() -> bool:
	return stage != null and stage.jam >= 0.5

static func aim_reach() -> float:
	return BRIGHT_REACH if bright() else REACH

static func fight_speed() -> float:
	return RUN if bright() else FIGHT_SPEED

static func aim_time() -> float:
	return BRIGHT_AIM if bright() else AIM_TIME

# 한꺼번에 요원을 겨눌 수 있는 경비의 수(EnemyTurns).
static func aimers() -> int:
	return 3 if bright() else 2

# 이 자리가 빛 속인가. 등과 켜진 손전등을 모두 본다. skip 은 그 손전등을 든 사람이다(제 빛에 제가 드러나지는 않는다).
static func lit(at: Vector2, skip: Node2D = null) -> bool:
	return stage != null and stage.lit_at(at, skip) >= 0.5
