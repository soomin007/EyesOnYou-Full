class_name RivalMemory
extends RefCounted

# 라이벌이 회차를 넘어 기억하는 것(축 C, replay_support_plan 4절)을 settings.cfg 의 rival 절에 읽고 쓴다.
# 값은 GameState.rival_* 에 있다. 새 기억을 넣는 순서: GameState 에 변수를 두고, 아래 load_from, save_to, clear 에 한 줄씩 넣는다.

static func load_from(cf: ConfigFile) -> void:
	GameState.rival_last_disposal = str(cf.get_value("rival", "last_disposal", ""))
	GameState.rival_disposal_counts = {}
	var rdc: Dictionary = cf.get_value("rival", "disposal_counts", {})
	for k in rdc:
		GameState.rival_disposal_counts[str(k)] = int(rdc[k])
	GameState.rival_lure_shown_total = int(cf.get_value("rival", "lure_shown_total", 0))
	GameState.rival_lure_followed_total = int(cf.get_value("rival", "lure_followed_total", 0))
	GameState.rival_kills = int(cf.get_value("rival", "kills", 0))
	GameState.rival_fake_clear_seen = bool(cf.get_value("rival", "fake_clear_seen", false))
	GameState.rival_reentry_count = int(cf.get_value("rival", "reentry_count", 0))
	GameState.rival_boss_first_side = int(cf.get_value("rival", "boss_first_side", -1))
	GameState.rival_boss_explosive = bool(cf.get_value("rival", "boss_explosive", false))

static func save_to(cf: ConfigFile) -> void:
	cf.set_value("rival", "last_disposal", GameState.rival_last_disposal)
	cf.set_value("rival", "disposal_counts", GameState.rival_disposal_counts)
	cf.set_value("rival", "lure_shown_total", GameState.rival_lure_shown_total)
	cf.set_value("rival", "lure_followed_total", GameState.rival_lure_followed_total)
	cf.set_value("rival", "kills", GameState.rival_kills)
	cf.set_value("rival", "fake_clear_seen", GameState.rival_fake_clear_seen)
	cf.set_value("rival", "reentry_count", GameState.rival_reentry_count)
	cf.set_value("rival", "boss_first_side", GameState.rival_boss_first_side)
	cf.set_value("rival", "boss_explosive", GameState.rival_boss_explosive)

# 본편을 끝낸 런의 처리 선택과 상충 추천 횟수를 누적한다. GameState.record_ending 이 본편 완주에서만 부른다.
static func absorb_finished_run() -> void:
	if GameState.disposal_choice != "":
		GameState.rival_last_disposal = GameState.disposal_choice
		GameState.rival_disposal_counts[GameState.disposal_choice] = int(GameState.rival_disposal_counts.get(GameState.disposal_choice, 0)) + 1
	GameState.rival_lure_shown_total += GameState.rival_lure_shown
	GameState.rival_lure_followed_total += GameState.rival_lure_followed

# 메타 기록 초기화. GameState.reset_meta_memory 가 부른다.
static func clear() -> void:
	GameState.rival_last_disposal = ""
	GameState.rival_disposal_counts = {}
	GameState.rival_lure_shown_total = 0
	GameState.rival_lure_followed_total = 0
	GameState.rival_kills = 0
	GameState.rival_fake_clear_seen = false
	GameState.rival_reentry_count = 0
	GameState.rival_boss_first_side = -1
	GameState.rival_boss_explosive = false
