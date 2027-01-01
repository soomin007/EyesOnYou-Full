class_name RunStore
extends RefCounted

# --- 런 진행 저장(이어하기) · user://run.cfg. RouteMap 진입(스테이지 사이)마다 자동저장. ---
# 직렬화 단일 소스: store_run_state/restore_run_state를 run.cfg(이어하기)와
# palimpsest.cfg(막 경계 스냅샷, 기록 재진입)가 공유한다. 필드 추가 시 두 함수만 고치면 된다.
# 값은 모두 GameState 에 있다. 바깥에서는 GameState.save_run() 처럼 GameState 로 부른다.

# 런 진행 저장(이어하기) · 설정과 분리한 별도 파일. 웹에선 user://가 브라우저 IndexedDB에 영속.
const RUN_PATH: String = "user://run.cfg"
# 지금 읽고 쓰는 자리. 게임은 늘 RUN_PATH 를 쓴다. 검사(tools/RuleSmoke.gd)는 진짜 파일을 막아 둔 채(persist_blocked)
# 이 자리만 시험용 파일로 바꿔서, 쓰고 읽고 지우는 일까지 실제로 확인한다.
static var path: String = RUN_PATH
const RUN_VERSION: int = 4  # 4: 5막 재구조화(15스테이지 / 엔드게임 막5 이주) · 구 run.cfg(v3, 9스테이지) 무효화

static func store_run_state(cf: ConfigFile, section: String) -> void:
	cf.set_value(section, "current_stage", GameState.current_stage)
	cf.set_value(section, "death_count", GameState.death_count)
	cf.set_value(section, "score", GameState.score)
	cf.set_value(section, "trust_score", GameState.trust_score)
	cf.set_value(section, "aggression_score", GameState.aggression_score)
	cf.set_value(section, "shared_hardship", GameState.shared_hardship)
	cf.set_value(section, "rec_count", GameState.rec_count)
	cf.set_value(section, "followed_count", GameState.followed_count)
	cf.set_value(section, "route_history", GameState.route_history)
	cf.set_value(section, "last_veil_recommended_route", GameState.last_veil_recommended_route)
	cf.set_value(section, "followed_veil_last_choice", GameState.followed_veil_last_choice)
	cf.set_value(section, "skills", GameState.skills)
	cf.set_value(section, "current_route_id", GameState.current_route_id)
	cf.set_value(section, "current_route_tags", GameState.current_route_tags)
	cf.set_value(section, "current_route_risk", GameState.current_route_risk)
	cf.set_value(section, "current_route_reward_type", GameState.current_route_reward_type)
	cf.set_value(section, "veilsight_recon_next", GameState.veilsight_recon_next)
	cf.set_value(section, "veilsight_recon_active", GameState.veilsight_recon_active)
	cf.set_value(section, "current_route_hidden", GameState.current_route_hidden)
	cf.set_value(section, "player_max_hp", GameState.player_max_hp)
	cf.set_value(section, "player_hp", GameState.player_hp)
	cf.set_value(section, "heal_shards", GameState.heal_shards)
	cf.set_value(section, "player_xp", GameState.player_xp)
	cf.set_value(section, "player_level", GameState.player_level)
	cf.set_value(section, "overflow_hp_bonus", GameState.overflow_hp_bonus)
	cf.set_value(section, "map_extension_seen", GameState.map_extension_seen)
	cf.set_value(section, "level", GameState.level)
	cf.set_value(section, "level_owed", GameState._level_owed)
	cf.set_value(section, "veil_degraded", GameState.veil_degraded)
	cf.set_value(section, "veil_reversal_pending", GameState.veil_reversal_pending)
	cf.set_value(section, "truth_seen", GameState.truth_seen)
	cf.set_value(section, "disposal_choice", GameState.disposal_choice)
	cf.set_value(section, "replaying", GameState.replaying)
	cf.set_value(section, "hits_taken", GameState.hits_taken)
	cf.set_value(section, "recent_stage_hits", GameState.recent_stage_hits)
	cf.set_value(section, "recent_stage_deaths", GameState.recent_stage_deaths)
	cf.set_value(section, "last_stage_secs", GameState.last_stage_secs)
	# §9 간파율 축적 · 기존 run.cfg 미저장 필드였음(이어하기 시 소실). 스냅샷 정합을 위해 추가.
	cf.set_value(section, "rival_lure_shown", GameState.rival_lure_shown)
	cf.set_value(section, "rival_lure_followed", GameState.rival_lure_followed)
	cf.set_value(section, "rival_locks_broken", GameState.rival_locks_broken)
	cf.set_value(section, "kills_total", GameState.kills_total)
	cf.set_value(section, "run_play_secs", GameState.run_play_secs)
	cf.set_value(section, "stage_time_log", GameState.stage_time_log)
	# 2026-08-25 감사 B-3 · 잠금 컷씬 플래그가 rival_locks_broken과 짝인데 미저장이라
	# 이어하기마다 컷씬이 재생됐다. 보스 인트로 1회 가드도 동반 저장.
	cf.set_value(section, "rival_lock_beat4_shown", GameState.rival_lock_beat4_shown)
	cf.set_value(section, "rival_lock_beat5_shown", GameState.rival_lock_beat5_shown)
	cf.set_value(section, "boss_intro_seen_run", GameState.boss_intro_seen_run)
	# 보스전에서 닿은 단계(§9.4, 2026-09-04). 이어하기도 닿은 단계에서 다시 선다.
	cf.set_value(section, "rival_phase_reached", GameState.rival_phase_reached)
	cf.set_value(section, "boss_phase_reached", GameState.boss_phase_reached)
	cf.set_value(section, "boss_holes", GameState.boss_holes)
	cf.set_value(section, "held", GameState.held)
	cf.set_value(section, "taken", GameState.taken)
	cf.set_value(section, "shiny_met", GameState.shiny_met)
	# 기록의 어느 자리에서 다시 시작한 판인가. 드라이브 앞에서 시작한 판은 쓰러져도 막의 처음으로 돌아가지 않는데, 이어 해도 그래야 한다.
	cf.set_value(section, "reentry_act", GameState.reentry_act)
	# 막 시작 검문 스냅샷(감사 A-1) · 이어하기 후의 사망 되감기도 같은 기준점을 쓰게.
	cf.set_value(section, "act_checkpoint", GameState.act_checkpoint)

static func _may_write() -> bool:
	return not GameState.persist_blocked or path != RUN_PATH

static func save_run() -> void:
	# 디버그 탭에서 갈라져 나온 판이 하던 판의 저장을 덮어쓰지 않게 한다(감사 A-9/B-1).
	if GameState.is_side_trip() or not _may_write():
		return
	var cf := ConfigFile.new()
	cf.set_value("meta", "version", RUN_VERSION)
	store_run_state(cf, "run")
	SaveFile.write(cf, path)

# 방에서 난이도를 바꿨을 때. 저장 파일은 그 방을 고르기 전의 것이므로 난이도와, 그것이 더하거나 뺀 체력만 고쳐 적는다.
static func save_level(gained: int) -> void:
	if GameState.is_side_trip() or not _may_write():
		return
	var cf: ConfigFile = SaveFile.read(path)
	if cf == null:
		return
	cf.set_value("run", "level", GameState.level)
	cf.set_value("run", "level_owed", GameState._level_owed)
	cf.set_value("run", "player_hp", maxi(1, int(cf.get_value("run", "player_hp", 1)) + gained))
	SaveFile.write(cf, path)

static func has_run() -> bool:
	if not _held.is_empty():
		return true
	# 구조 버전 불일치(본편 막 재배치 등)면 무효 · 이어하기 버튼 숨김, 풀 어긋남 방지.
	var cf: ConfigFile = SaveFile.read(path)
	return cf != null and int(cf.get_value("meta", "version", 0)) == RUN_VERSION

# 새 판을 시작하거나 결말에 닿아서 게임이 스스로 지울 때 부른다. 갈라져 나온 판의 결말이 하던 판을 지우지 않게 한다.
static func clear_run() -> void:
	if not GameState.is_side_trip():
		forget_run()

# 설정의 초기화 단추처럼 사용자가 직접 지울 때 부른다. 연습장에서 눌러도 지운다.
static func forget_run() -> void:
	_held = {}
	if _may_write():
		SaveFile.erase(path)

# --- 하던 판을 잠시 내려놓기 ---
# 연습장, 검증 직행, 결말 미리보기(GameState.is_side_trip)는 레벨과 체력과 스킬을 제 마음대로 바꾼다. 방에서 멈추고 들어가면
# 저장 파일은 그 방을 고르기 전의 것이라 하던 대로 돌아오지 못한다. 그래서 들어가기 직전에 판을 통째로 담아 두고,
# 타이틀의 "이어하기"가 그 방의 처음으로 되돌린다. 게임을 끄면 사라지고, 그때는 저장 파일로 이어 간다.
static var _held: Dictionary = {}

# 디버그 탭이 다른 판으로 건너가기 직전에 부른다. 갈림길 지도에서는 저장 파일이 지금 상태와 같으므로 담지 않는다.
static func hold_run(scene: Node) -> void:
	if GameState.is_side_trip() or scene == null or scene.scene_file_path != SceneRouter.STAGE:
		return
	# 깬 방의 뒷정리 중이면 기록이 스테이지보다 앞서 있지 않다. 그 방으로 되돌리면 어긋나므로 저장 파일에 맡긴다.
	if GameState.route_history.size() != GameState.current_stage + 1:
		return
	# reset() 이 되돌리는 값이 곧 판의 값이다. 목록을 따로 적어 두면 새 변수를 넣을 때 빠진다.
	# replaying 만은 크레딧이 켜서 새 판까지 가져가는 값이라 reset() 이 일부러 남긴다. 판에 딸린 값이므로 함께 담는다.
	_held = {"_metrics": GameState._metrics, "replaying": GameState.replaying}
	var before: Dictionary = {}
	for p_raw in GameState.get_property_list():
		var p: Dictionary = p_raw
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(p["type"]) != TYPE_OBJECT:
			before[p["name"]] = GameState.get(p["name"])
	GameState._metrics = StageMetrics.new()
	GameState.reset()
	for k in before:
		var v: Variant = before[k]
		if GameState.get(k) == v:
			continue
		_held[k] = v
		GameState.set(k, v.duplicate(true) if v is Array or v is Dictionary else v)

# "이어하기". 내려놓은 판이 있으면 그 방으로, 없으면 저장 파일을 읽어 갈림길 지도로 간다.
# 갈 화면을 돌려준다. 이을 판이 없으면 빈 글이다.
static func continue_run() -> String:
	if _held.is_empty():
		return SceneRouter.ROUTE_MAP if load_run() else ""
	var held: Dictionary = _held
	_held = {}
	GameState.reset()
	for k in held:
		GameState.set(k, held[k])
	GameState.resume_in_room = true
	return SceneRouter.STAGE

static func restore_run_state(cf: ConfigFile, section: String) -> void:
	GameState.current_stage = int(cf.get_value(section, "current_stage", 0))
	GameState.death_count = int(cf.get_value(section, "death_count", 0))
	GameState.score = int(cf.get_value(section, "score", 0))
	GameState.trust_score = int(cf.get_value(section, "trust_score", 0))
	GameState.aggression_score = int(cf.get_value(section, "aggression_score", 0))
	GameState.shared_hardship = int(cf.get_value(section, "shared_hardship", 0))
	GameState.rec_count = int(cf.get_value(section, "rec_count", 0))
	GameState.followed_count = int(cf.get_value(section, "followed_count", 0))
	GameState.route_history = []
	for v in cf.get_value(section, "route_history", []):
		GameState.route_history.append(str(v))
	# 불변식 복구(2026-08-25) · 사망 후퇴가 기록을 안 자르던 구버전 세이브는 history가
	# current_stage보다 길어 맵 풀이 말라 있었다. 로드 시 잘라 기존 세이브도 치유한다.
	if GameState.route_history.size() > GameState.current_stage:
		GameState.route_history.resize(GameState.current_stage)
	GameState.last_veil_recommended_route = str(cf.get_value(section, "last_veil_recommended_route", ""))
	GameState.followed_veil_last_choice = bool(cf.get_value(section, "followed_veil_last_choice", false))
	var saved_skills: Dictionary = cf.get_value(section, "skills", {})
	GameState.skills = {}
	for k in saved_skills:
		GameState.skills[str(k)] = int(saved_skills[k])
	GameState.current_route_id = str(cf.get_value(section, "current_route_id", ""))
	GameState.current_segment = 0   # 방 체인 · 이어하기는 항상 체인 첫 방부터(중간 상태는 저장 안 됨)
	GameState.leave_hall()
	GameState.cards_due = 0
	GameState.held = {}
	var held_raw: Dictionary = cf.get_value(section, "held", {})
	for k in held_raw:
		GameState.held[str(k)] = int(held_raw[k])
	GameState.taken = cf.get_value(section, "taken", [])
	GameState.shiny_met = bool(cf.get_value(section, "shiny_met", false))
	GameState.reentry_act = int(cf.get_value(section, "reentry_act", -1))
	GameState.reentry_run = GameState.reentry_act >= 0
	GameState.current_route_tags = []
	for t in cf.get_value(section, "current_route_tags", []):
		GameState.current_route_tags.append(str(t))
	GameState.current_route_risk = int(cf.get_value(section, "current_route_risk", 1))
	GameState.current_route_reward_type = str(cf.get_value(section, "current_route_reward_type", ""))
	GameState.veilsight_recon_next = bool(cf.get_value(section, "veilsight_recon_next", false))
	GameState.veilsight_recon_active = bool(cf.get_value(section, "veilsight_recon_active", false))
	GameState.current_route_hidden = bool(cf.get_value(section, "current_route_hidden", false))
	GameState.player_max_hp = int(cf.get_value(section, "player_max_hp", 3))
	GameState.player_hp = int(cf.get_value(section, "player_hp", GameState.player_max_hp))
	GameState.heal_shards = int(cf.get_value(section, "heal_shards", 0))
	GameState.player_xp = int(cf.get_value(section, "player_xp", 0))
	GameState.player_level = int(cf.get_value(section, "player_level", 1))
	GameState.overflow_hp_bonus = int(cf.get_value(section, "overflow_hp_bonus", 0))
	GameState.map_extension_seen = bool(cf.get_value(section, "map_extension_seen", false))
	GameState.level = clampi(int(cf.get_value(section, "level", Difficulty.FIELD)), Difficulty.STORY, Difficulty.LEGEND)
	GameState._level_owed = int(cf.get_value(section, "level_owed", 0))
	GameState.veil_degraded = bool(cf.get_value(section, "veil_degraded", false))
	GameState.veil_reversal_pending = bool(cf.get_value(section, "veil_reversal_pending", false))
	GameState.truth_seen = bool(cf.get_value(section, "truth_seen", false))
	GameState.disposal_choice = str(cf.get_value(section, "disposal_choice", ""))
	GameState.replaying = bool(cf.get_value(section, "replaying", false))
	GameState.hits_taken = int(cf.get_value(section, "hits_taken", 0))
	GameState.recent_stage_hits = []
	for h in cf.get_value(section, "recent_stage_hits", []):
		GameState.recent_stage_hits.append(int(h))
	GameState.recent_stage_deaths = []
	for dd in cf.get_value(section, "recent_stage_deaths", []):
		GameState.recent_stage_deaths.append(int(dd))
	GameState.last_stage_secs = float(cf.get_value(section, "last_stage_secs", 0.0))
	GameState.rival_lure_shown = int(cf.get_value(section, "rival_lure_shown", 0))
	GameState.rival_lure_followed = int(cf.get_value(section, "rival_lure_followed", 0))
	GameState.rival_locks_broken = int(cf.get_value(section, "rival_locks_broken", 0))
	GameState.kills_total = int(cf.get_value(section, "kills_total", 0))
	GameState.run_play_secs = float(cf.get_value(section, "run_play_secs", 0.0))
	GameState.stage_time_log = []
	for t in cf.get_value(section, "stage_time_log", []):
		GameState.stage_time_log.append(str(t))
	# 2026-08-25 감사 B-3/A-1 · 잠금 컷씬 플래그·보스 인트로 가드·막 검문 스냅샷 복원.
	GameState.rival_lock_beat4_shown = bool(cf.get_value(section, "rival_lock_beat4_shown", false))
	GameState.rival_lock_beat5_shown = bool(cf.get_value(section, "rival_lock_beat5_shown", false))
	GameState.boss_intro_seen_run = bool(cf.get_value(section, "boss_intro_seen_run", false))
	GameState.rival_phase_reached = int(cf.get_value(section, "rival_phase_reached", 0))
	GameState.boss_phase_reached = mini(int(cf.get_value(section, "boss_phase_reached", 0)), 3)      # 예전 판에는 넷째 페이즈가 있었다
	GameState.boss_holes = cf.get_value(section, "boss_holes", [])
	GameState.act_checkpoint = {}
	var saved_cp: Dictionary = cf.get_value(section, "act_checkpoint", {})
	for k in saved_cp:
		GameState.act_checkpoint[str(k)] = saved_cp[k]
	if bool(cf.get_value(section, "story_mode", false)):
		_from_old_story()
	GameState.player_hp = mini(GameState.player_hp, GameState.effective_max_hp())      # 없앤 규칙으로 하트를 더 받은 채 저장된 판이 있다
	if GameState.act_checkpoint.is_empty():
		# 구버전 세이브 폴백 · 현재(복원 직후) 값을 기준점으로 삼는다 - 종전과 동일 동작.
		GameState.capture_act_checkpoint()

# 예전의 스토리 모드는 스테이지가 다섯뿐인 짧은 판이었다(2026-12-31에 없앴다). 첫 스테이지만 지금의 것과 같으므로 그다음부터 "견습 요원"으로 잇는다.
static func _from_old_story() -> void:
	GameState.level = Difficulty.STORY
	GameState.current_stage = mini(GameState.current_stage, 1)
	GameState.route_history.resize(mini(GameState.route_history.size(), GameState.current_stage))
	GameState.current_route_id = str(GameState.route_history.back()) if not GameState.route_history.is_empty() else ""
	GameState.held = {}
	GameState.taken = []
	GameState.disposal_choice = ""
	GameState.veil_degraded = false
	GameState.veil_reversal_pending = false
	GameState.act_checkpoint = {}

# run.cfg를 GameState에 복원. 성공 시 true(이어하기 → ROUTE_MAP 복귀). 실패 시 false(상태 불변).
static func load_run() -> bool:
	var cf: ConfigFile = SaveFile.read(path)
	if cf == null:
		return false
	if int(cf.get_value("meta", "version", 0)) != RUN_VERSION:
		clear_run()
		return false
	restore_run_state(cf, "run")
	# 자가 치유(2026-08-29) · 막4 사망이 보스방으로 오인돼 lab을 다시 깬 세이브는 기록(route_history)
	# 없이 current_stage만 앞서 있다. 불변식(기록 길이 == 스테이지)으로 되돌려 그 막의 선택부터 재개.
	if GameState.route_history.size() < GameState.current_stage:
		print("[RUN] heal: stage %d > history %d · 기록 끝으로 되감기" % [GameState.current_stage, GameState.route_history.size()])
		GameState.current_stage = GameState.route_history.size()
		GameState.current_route_id = str(GameState.route_history.back()) if not GameState.route_history.is_empty() else ""
		GameState.death_restart_in_place = false
		save_run()
	return true
