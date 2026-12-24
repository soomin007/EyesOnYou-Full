class_name AimRun
extends RefCounted

# 총구를 겨눠 주는 시험판의 한 판. 방을 옮겨도 남아야 하는 것을 여기에 둔다. 방 안의 일은 AimStage 가, 카드와 단추는 AimTrial 이 맡는다.

const PLAY: String = "res://scripts/aim/AimStage.gd"
const HEARTS: int = 3

static var at: int = 0                   # 몇 번째 방인가(AimRooms.ROOMS)
static var on: bool = true               # VEIL 이 겨누는가. 방을 옮기거나 다시 서도 그대로다
static var told: Dictionary = {}         # VEIL 이 이미 한 말
static var want: String = ""             # 방이 끝나고 할 일. "again" 은 이 방을 처음부터, "next" 는 다음 방, "end" 는 끝
static var tally: Array = [{}, {}]       # 끈 동안과 켠 동안에 잰 것
static var _kept: Dictionary = {}        # 방에 들어설 때의 요원

# 처음부터 다시 시작한다. 방을 여는 것은 부르는 쪽이 한다. 재는 도구(tools/AimPlay.gd)도 이것을 부른다.
static func start(aim: bool) -> void:
	StageDecoy.on = true
	StageDecoy.play = PLAY
	MapData.dress = AimRooms.dress
	on = aim
	told = {}
	tally = [_blank(), _blank()]
	GameState.start_main_game()
	GameState.playground_active = true
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	GameState.veilsight_intro_shown = true
	GameState.veilsight_tag_shown = true
	GameState.player_max_hp = HEARTS
	enter(0)

static func enter(room: int) -> void:
	at = room
	want = ""
	var r: Dictionary = AimRooms.ROOMS[room]
	GameState.current_stage = int(r["stage"])
	GameState.record_route_choice({"id": str(r["route"]), "tags": [], "risk": 1}, "")
	GameState.current_segment = int(r["seg"])
	GameState.player_hp = GameState.effective_max_hp()

static func is_last() -> bool:
	return at >= AimRooms.ROOMS.size() - 1

# 방에 들어선 순간의 요원을 적어 두었다가, 쓰러지면 그 모습으로 되돌린다. 방에서 얻은 경험치와 스킬도 되돌아간다.
static func keep() -> void:
	_kept = {"level": GameState.player_level, "xp": GameState.player_xp, "skills": GameState.skills.duplicate(), "hearts": GameState.player_max_hp}

static func rewind() -> void:
	GameState.player_level = int(_kept["level"])
	GameState.player_xp = int(_kept["xp"])
	GameState.skills = (_kept["skills"] as Dictionary).duplicate()
	GameState.player_max_hp = int(_kept["hearts"])
	enter(at)

static func close() -> void:
	StageDecoy.on = false
	StageDecoy.play = StageDecoy.PLAY
	MapData.dress = Callable()

# ─── 재는 것 ───

static func _blank() -> Dictionary:
	return {"secs": 0.0, "shots": 0, "landed": 0, "kills": 0, "hurt": 0, "falls": 0}

static func add(what: String, much: float = 1.0, aim: bool = on) -> void:
	var t: Dictionary = tally[1 if aim else 0]
	t[what] = t[what] + (much if what == "secs" else int(much))
