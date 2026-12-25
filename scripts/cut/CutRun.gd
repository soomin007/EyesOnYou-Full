class_name CutRun
extends RefCounted

# 끊고 잇기 시험판의 한 판(docs/design/new_spine.md 9절). 방을 다시 열어도 남아야 하는 것을 여기에 둔다.
# 방 안의 일은 CutStage 를 물려받은 CutHall(환승홀)과 CutLine(선로)이, 카드는 CutTrial 이 맡는다.

const HEARTS: int = 4

static var at: int = 0                   # 몇 번째 자리인가(CutRooms.ROOMS). 선로는 처음, 열차에 올라탄 자리, 하역장, 이렇게 셋이다
static var want: String = ""             # 방이 끝나고 할 일. "again" 은 이 자리를 처음부터, "next" 는 다음 방, "end" 는 끝
static var told: Dictionary = {}         # VEIL 이 이미 한 말
static var tries: int = 0                # 이 자리에서 쓰러진 횟수
static var falls: int = 0                # 한 판에서 쓰러진 횟수
static var secs: float = 0.0             # 논 시간. 카드를 읽거나 쓰러지는 동안은 세지 않는다
static var hurt: int = 0
static var swept: int = 0                # 빼앗은 장치가 쓰러뜨린 적
static var kept: int = 0                 # 하역장의 회선. 0 아직 정하지 않았다, 1 VEIL 에게 맡겼다, 2 끊었다

# 처음부터 다시 시작한다. 방을 여는 것은 부르는 쪽이 한다. 재는 도구(tools/CutPlay.gd)도 이것을 부른다.
static func start(from: int = 0) -> void:
	StageDecoy.on = true
	StageDecoy.song = ""
	MapData.dress = CutRooms.dress
	told = {}
	falls = 0
	secs = 0.0
	hurt = 0
	swept = 0
	kept = 0
	GameState.start_main_game()
	GameState.playground_active = true
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.veilsight_intro_shown = true
	GameState.veilsight_tag_shown = true
	for id: String in ["dash", "double_jump", "fire_boost"]:
		GameState.add_skill(id)
	GameState.player_max_hp = HEARTS
	enter(from)

static func enter(room: int) -> void:
	at = room
	tries = 0
	open()

static func open() -> void:
	want = ""
	var r: Dictionary = CutRooms.ROOMS[at]
	StageDecoy.play = str(r["play"])
	GameState.current_stage = 1
	GameState.record_route_choice({"id": str(r["route"]), "tags": [], "risk": 1}, "")
	GameState.current_segment = int(r["seg"])
	GameState.player_hp = GameState.effective_max_hp()

static func close() -> void:
	StageDecoy.on = false
	StageDecoy.song = ""
	StageDecoy.play = StageDecoy.PLAY
	MapData.dress = Callable()
