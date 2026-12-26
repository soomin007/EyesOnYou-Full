class_name RivalMemory
extends RefCounted

# 라이벌이 회차를 넘어 기억하는 것(축 C, replay_support_plan 4절)을 settings.cfg 의 rival 절에 읽고 쓴다.
# 다음 판의 의뢰서(VeilDialogue.get_intro_records)와, 지난 판에 맡긴 장치의 접속함(CutRoom.echo)에 남는 자국도 여기에서 온다.
# 값은 GameState.rival_* 에 있다. 새 기억을 넣는 순서: GameState 에 변수를 두고, 아래 load_from, save_to, clear 에 한 줄씩 넣는다.

static func load_from(cf: ConfigFile) -> void:
	GameState.rival_last_disposal = str(cf.get_value("rival", "last_disposal", ""))
	GameState.rival_disposal_counts = {}
	var rdc: Dictionary = cf.get_value("rival", "disposal_counts", {})
	for k in rdc:
		GameState.rival_disposal_counts[str(k)] = int(rdc[k])
	GameState.rival_last_held = {}
	var held: Dictionary = cf.get_value("rival", "last_held", {})
	for k in held:
		GameState.rival_last_held[str(k)] = int(held[k])
	GameState.rival_lure_shown_total = int(cf.get_value("rival", "lure_shown_total", 0))
	GameState.rival_lure_followed_total = int(cf.get_value("rival", "lure_followed_total", 0))
	GameState.rival_kills = int(cf.get_value("rival", "kills", 0))
	GameState.rival_reentry_count = int(cf.get_value("rival", "reentry_count", 0))

static func save_to(cf: ConfigFile) -> void:
	cf.set_value("rival", "last_disposal", GameState.rival_last_disposal)
	cf.set_value("rival", "disposal_counts", GameState.rival_disposal_counts)
	cf.set_value("rival", "last_held", GameState.rival_last_held)
	cf.set_value("rival", "lure_shown_total", GameState.rival_lure_shown_total)
	cf.set_value("rival", "lure_followed_total", GameState.rival_lure_followed_total)
	cf.set_value("rival", "kills", GameState.rival_kills)
	cf.set_value("rival", "reentry_count", GameState.rival_reentry_count)

# 본편을 끝낸 런의 처리 선택과 장치, 상충 추천 횟수를 적는다. GameState.record_ending 이 본편 완주에서만 부른다.
static func absorb_finished_run() -> void:
	if GameState.disposal_choice != "":
		GameState.rival_last_disposal = GameState.disposal_choice
		GameState.rival_disposal_counts[GameState.disposal_choice] = int(GameState.rival_disposal_counts.get(GameState.disposal_choice, 0)) + 1
		GameState.rival_last_held = GameState.held.duplicate()
	GameState.rival_lure_shown_total += GameState.rival_lure_shown
	GameState.rival_lure_followed_total += GameState.rival_lure_followed

# 메타 기록 초기화. GameState.reset_meta_memory 가 부른다.
static func clear() -> void:
	GameState.rival_last_disposal = ""
	GameState.rival_disposal_counts = {}
	GameState.rival_last_held = {}
	GameState.rival_lure_shown_total = 0
	GameState.rival_lure_followed_total = 0
	GameState.rival_kills = 0
	GameState.rival_reentry_count = 0
