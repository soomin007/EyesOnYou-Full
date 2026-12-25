class_name DrillRun
extends RefCounted

# 지나온 방들이 보스를 부수는 시험판의 한 판. 방을 옮겨도 남아야 하는 것을 여기에 둔다.
# 방 안의 일은 DrillStage 를 물려받은 방마다의 스크립트가, 보스의 몸은 DrillBoss 가, 카드와 단추는 DrillTrial 이 맡는다.
#
# 보스의 체력은 다섯 토막이다. 앞의 넷은 몸을 덮은 갑옷의 몫이고 마지막 긴 토막이 알맹이의 몫이다. 방의 장치에 한 번 걸리면
# 한 토막만큼 깎이고, 한 토막이 다할 때마다 갑옷이 한 장 떨어진다. 총으로 깎은 만큼은 다음 방으로 이어지므로 쏘기는 늘 쓸모가 있다.

const HEARTS: int = 3
const PLATES: int = 4
const CELL: int = 48                     # 갑옷 한 장의 몫. 사격 강화 한 단계를 가진 요원의 탄이 한 발에 2를 깎고, 0.42초에 한 발씩 나간다
const CORE: int = 150                    # 알맹이의 몫
const TOUGH: int = CELL * PLATES + CORE

static var at: int = 0                   # 몇 번째 방인가(DrillRooms.ROOMS)
static var hp: int = TOUGH               # 이 방에 들어설 때 보스에게 남은 체력
static var want: String = ""             # 방이 끝나고 할 일. "again" 은 이 방을 처음부터, "next" 는 다음 방, "end" 는 끝
static var told: Dictionary = {}         # VEIL 이 이미 한 말
static var tries: int = 0                # 이 방에서 쓰러진 횟수
static var falls: int = 0                # 한 판에서 쓰러진 횟수
static var secs: float = 0.0             # 싸운 시간. 카드를 읽거나 쓰러지는 동안은 세지 않는다
static var hurt: int = 0

# 처음부터 다시 시작한다. 방을 여는 것은 부르는 쪽이 한다. 재는 도구(tools/DrillPlay.gd)도 이것을 부른다.
static func start(from: int = 0) -> void:
	StageDecoy.on = true
	StageDecoy.song = "confront"
	MapData.dress = DrillRooms.dress
	told = {}
	falls = 0
	secs = 0.0
	hurt = 0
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
	hp = TOUGH
	for i in from:
		hp -= CELL * int(DrillRooms.ROOMS[i]["plates"])
	enter(from)

static func enter(room: int) -> void:
	at = room
	tries = 0
	open()

# 지금의 방을 연다. 쓰러진 다음에도 이것으로 다시 연다. 보스의 체력은 이 방에 들어설 때의 것이다.
static func open() -> void:
	want = ""
	var r: Dictionary = DrillRooms.ROOMS[at]
	StageDecoy.play = str(r["play"])
	GameState.current_stage = int(r["stage"])
	GameState.record_route_choice({"id": str(r["route"]), "tags": [], "risk": 1}, "")
	GameState.current_segment = int(r["seg"])
	GameState.player_hp = GameState.effective_max_hp()

static func is_last() -> bool:
	return at >= DrillRooms.ROOMS.size() - 1

# 그 체력이면 갑옷이 몇 장 남아 있는가.
static func plates_at(left: int) -> int:
	return clampi(ceili(float(left - CORE) / float(CELL)), 0, PLATES)

static func close() -> void:
	StageDecoy.on = false
	StageDecoy.song = ""
	StageDecoy.play = StageDecoy.PLAY
	MapData.dress = Callable()
