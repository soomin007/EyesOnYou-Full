class_name GunRun
extends RefCounted

# 적의 총을 주워 쓰는 시험 방의 한 판. 방을 옮겨도 남아야 하는 것을 여기에 둔다. 방 안의 일은 GunStage 가, 카드와 단추는 GunTrial 이 맡는다.

const PLAY: String = "res://scripts/arms/GunStage.gd"
const HEARTS: int = 5                    # 총을 써 보는 판이라 본편(3)보다 넉넉하게 준다

static var at: int = 0                   # 몇 번째 방인가(GunRooms.ROOMS)
static var told: Dictionary = {}         # VEIL 이 이미 한 말
static var want: String = ""             # 방이 끝나고 할 일. "again" 은 이 방을 처음부터, "next" 는 다음 방, "end" 는 끝
static var tally: Dictionary = {}        # 잰 것

# 처음부터 다시 시작한다. 방을 여는 것은 부르는 쪽이 한다. 재는 도구(tools/GunPlay.gd)도 이것을 부른다.
static func start(room: int = 0) -> void:
	StageHall.on = true
	StageHall.play = PLAY
	MapData.dress = GunRooms.dress
	told = {}
	tally = {"secs": 0.0, "falls": 0, "hurt": 0, "own": 0, Arms.MG: 0, Arms.RIFLE: 0, Arms.TUBE: 0}
	GameState.start_main_game()
	GameState.playground_active = true
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	GameState.learn("marks")
	GameState.player_max_hp = HEARTS
	enter(room)

static func enter(room: int) -> void:
	at = room
	want = ""
	var r: Dictionary = GunRooms.ROOMS[room]
	GameState.current_stage = int(r["stage"])
	GameState.record_route_choice({"id": str(r["route"]), "tags": [], "risk": 1}, "")
	GameState.current_segment = int(r["seg"])
	GameState.player_hp = GameState.effective_max_hp()

static func is_last() -> bool:
	return at >= GunRooms.ROOMS.size() - 1

static func close() -> void:
	StageHall.on = false
	StageHall.play = StageHall.PLAY
	MapData.dress = Callable()

static func add(what: String, much: float = 1.0) -> void:
	tally[what] = tally[what] + (much if what == "secs" else int(much))
