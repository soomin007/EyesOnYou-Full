class_name FinalRun
extends RefCounted

# 최종 보스전 시험판의 한 판(docs/design/final_boss.md). 장을 다시 열어도 남아야 하는 것을 여기에 둔다.
# 방의 차례는 FinalStage, 보스의 체력과 지휘는 FinalBoss, 두 손은 FinalHand, 장치는 FinalWork 를 물려받은 것들, 카드는 FinalTrial 이 맡는다.

const HEARTS: int = 4
const TOUGH: int = 452                   # 첫째 장은 144 다. 장치를 다섯 번쯤 빼앗으면 끝난다
const ENDS: Array[int] = [308, 146, 20, 0]     # 보스의 체력이 여기까지 내려가면 그 장이 끝난다. 넷째는 싸우지 않는 끝 장면이다

static var chapter: int = 0
static var want: String = ""             # 방이 끝나고 할 일. "again" 은 이 장을 처음부터, "end" 는 끝
static var told: Dictionary = {}         # 이미 한 말
static var tries: int = 0                # 이 장에서 쓰러진 횟수
static var falls: int = 0                # 한 판에서 쓰러진 횟수
static var secs: float = 0.0             # 싸운 시간. 카드를 읽거나 쓰러지는 동안은 세지 않는다
static var hurt: int = 0
static var cuts: int = 0                 # 끊은 매듭

# 처음부터 다시 시작한다. 방을 여는 것은 부르는 쪽이 한다. 재는 도구(tools/FinalPlay.gd)도 이것을 부른다.
static func start(from: int = 0) -> void:
	StageDecoy.on = true
	StageDecoy.play = "res://scripts/final/FinalStage.gd"
	StageDecoy.song = "confront"
	SfxPlayer.bring("day_thread")            # 이 싸움에서만 나는 소리
	SfxPlayer.bring("day_line")              # VEIL 이 이어받는 소리와 포탑의 소리. 지하철 시험판과 함께 쓴다
	told = {}
	falls = 0
	secs = 0.0
	hurt = 0
	cuts = 0
	GameState.start_main_game()
	GameState.playground_active = true
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	GameState.veilsight_intro_shown = true
	GameState.veilsight_tag_shown = true
	for id: String in ["dash", "double_jump", "fire_boost"]:
		GameState.add_skill(id)
	GameState.player_max_hp = HEARTS
	GameState.rival_locks_broken = 2         # 막 5 에서는 옛 VEIL 이 하트 두 칸을 잠근다. 시험판에서는 네 칸을 다 쓴다
	turn(from)

static func turn(to: int) -> void:
	chapter = to
	tries = 0
	open()

# 지금의 장을 처음부터 연다. 쓰러진 다음에도 이것으로 다시 연다.
static func open() -> void:
	want = ""
	GameState.current_stage = 13
	GameState.record_route_choice({"id": "route_wiring", "tags": [], "risk": 1}, "")
	GameState.veil_degraded = false
	GameState.veil_reversal_pending = false
	GameState.current_segment = 0
	GameState.player_hp = GameState.effective_max_hp()

# 이 장에 들어설 때 보스의 체력.
static func hp_in() -> int:
	return TOUGH if chapter == 0 else ENDS[chapter - 1]

static func hp_out() -> int:
	return ENDS[chapter]

static func close() -> void:
	StageDecoy.on = false
	StageDecoy.song = ""
	StageDecoy.play = StageDecoy.PLAY
