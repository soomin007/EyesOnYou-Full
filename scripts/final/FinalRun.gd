class_name FinalRun
extends RefCounted

# 최종 보스전의 판(docs/design/final_boss.md). 방의 차례는 FinalStage, 보스의 체력과 지휘는 FinalBoss, 두 손은 FinalHand,
# 장치는 FinalWork 를 물려받은 것들이 맡는다.
# 쓰러진 다음에도 남아야 하는 것은 본편의 판 상태에 있다. 지금의 장은 GameState.rival_phase_reached, 그 장에서 쓰러진 횟수는
# GameState.hall_falls 이고, 여기의 chapter 와 tries 는 그 둘을 읽고 쓰는 이름이다. 나머지는 끝의 카드(FinalTrial)와
# 재는 도구(tools/FinalPlay.gd)만 읽는 기록이다.

const ROOM: String = "route_core_recovery"
const STAGE: int = 13                    # 막 5의 둘째 스테이지
const TOUGH: int = 700                   # 첫째 장은 260 이다. 장치를 대여섯 번 빼앗고 나머지를 총으로 깎으면 끝난다(재는 것은 python tools/final_play.py pace)
const ENDS: Array[int] = [440, 190, 20, 0]     # 보스의 체력이 여기까지 내려가면 그 장이 끝난다. 넷째는 싸우지 않는 끝 장면이다

static var chapter: int:
	get:
		return clampi(GameState.rival_phase_reached, 0, ENDS.size() - 1)
	set(v):
		GameState.rival_phase_reached = v
static var tries: int:
	get:
		return GameState.hall_falls
	set(v):
		GameState.hall_falls = v
static var done: Callable = Callable()   # 이기면 나가는 길을 여는 대신 부를 것. 시험 주소만 건다
static var want: String = ""             # 방이 끝난 까닭. "again" 은 쓰러짐, "end" 는 이김
static var falls: int = 0                # 한 판에서 쓰러진 횟수
static var secs: float = 0.0             # 싸운 시간. 장이 넘어가는 장면은 세지 않는다
static var hurt: int = 0
static var cuts: int = 0                 # 끊은 매듭
static var by_gun: int = 0               # 보스의 체력 가운데 총으로 깎은 몫. 나머지는 빼앗은 장치가 깎았다

# 본편에서 여기까지 온 것처럼 판을 차린다. 시험 주소와 재는 도구가 쓰고, 방을 여는 것은 부르는 쪽이 한다. from 은 처음 열 장,
# skills 는 기술의 이름과 단계, how 는 막 1의 끝에서 포탑과 열차를 VEIL 에게 맡겼는지(1) 끊었는지(2)이다. 0 이면 정하지 않은 것이다.
static func arm(from: int = 0, skills: Dictionary = {}, how: int = 0) -> void:
	want = ""
	falls = 0
	secs = 0.0
	hurt = 0
	cuts = 0
	by_gun = 0
	GameState.start_main_game()
	GameState.current_stage = STAGE
	for id: String in skills:
		while GameState.get_skill_tier(id) < mini(int(skills[id]), 3):
			GameState.add_skill(id)
			GameState.player_level += 1
	if how > 0:
		GameState.hold(["gun", "train"], how)
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	GameState.veil_degraded = true           # 막 4부터 VEIL 의 화면은 무너져 있다
	GameState.record_route_choice(RouteData.get_route_by_id(ROOM), "")
	GameState.rival_phase_reached = from
	GameState.rival_locks_broken = mini(from, 2)      # 장이 넘어갈 때마다 하나씩 풀린다(FinalStage)
	GameState.player_hp = GameState.effective_max_hp()

# 이 장에 들어설 때 보스의 체력.
static func hp_in() -> int:
	return TOUGH if chapter == 0 else ENDS[chapter - 1]

static func hp_out() -> int:
	return ENDS[chapter]
