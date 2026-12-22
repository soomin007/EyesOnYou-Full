class_name RunStore
extends RefCounted

# --- 런 진행 저장(이어하기) · user://run.cfg. RouteMap 진입(스테이지 사이)마다 자동저장. ---
# 직렬화 단일 소스: store_run_state/restore_run_state를 run.cfg(이어하기)와
# palimpsest.cfg(막 경계 스냅샷, 기록 재진입)가 공유한다. 필드 추가 시 두 함수만 고치면 된다.
# 값은 모두 GameState 에 있다. 바깥에서는 GameState.save_run() 처럼 GameState 로 부른다.

# 런 진행 저장(이어하기) · 설정과 분리한 별도 파일. 웹에선 user://가 브라우저 IndexedDB에 영속.
const RUN_PATH: String = "user://run.cfg"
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
	cf.set_value(section, "current_route_challenge", GameState.current_route_challenge)
	cf.set_value(section, "current_route_hidden", GameState.current_route_hidden)
	cf.set_value(section, "player_max_hp", GameState.player_max_hp)
	cf.set_value(section, "player_hp", GameState.player_hp)
	cf.set_value(section, "heal_shards", GameState.heal_shards)
	cf.set_value(section, "player_xp", GameState.player_xp)
	cf.set_value(section, "player_level", GameState.player_level)
	cf.set_value(section, "overflow_hp_bonus", GameState.overflow_hp_bonus)
	cf.set_value(section, "map_extension_seen", GameState.map_extension_seen)
	cf.set_value(section, "story_mode", GameState.story_mode)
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
	cf.set_value(section, "rival_cutscenes_seen_run", GameState.rival_cutscenes_seen_run)
	# 보스전 페이즈 체크포인트(§9.4 · 2026-09-04) · 이어하기도 도달 페이즈에서 다시 선다.
	cf.set_value(section, "rival_phase_reached", GameState.rival_phase_reached)
	cf.set_value(section, "boss_phase_reached", GameState.boss_phase_reached)
	# 막 시작 검문 스냅샷(감사 A-1) · 이어하기 후의 사망 되감기도 같은 기준점을 쓰게.
	cf.set_value(section, "act_checkpoint", GameState.act_checkpoint)

static func save_run() -> void:
	# debug_preview_run(감사 A-9/B-1) · 디버그 파생 런이 실런 세이브를 덮어쓰지 않게.
	if GameState.persist_blocked or GameState.debug_preview_run:
		return
	var cf := ConfigFile.new()
	cf.set_value("meta", "version", RUN_VERSION)
	store_run_state(cf, "run")
	cf.save(RUN_PATH)

static func has_run() -> bool:
	if not FileAccess.file_exists(RUN_PATH):
		return false
	# 구조 버전 불일치(본편 막 재배치 등)면 무효 · 이어하기 버튼 숨김, 풀 어긋남 방지.
	var cf := ConfigFile.new()
	if cf.load(RUN_PATH) != OK:
		return false
	return int(cf.get_value("meta", "version", 0)) == RUN_VERSION

static func clear_run() -> void:
	# debug_preview_run · 디버그 파생 런의 엔딩 도달이 실런 이어하기를 지우지 않게(감사 A-9).
	if GameState.persist_blocked or GameState.debug_preview_run:
		return
	var d := DirAccess.open("user://")
	if d != null and d.file_exists("run.cfg"):
		d.remove("run.cfg")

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
	GameState.current_route_tags = []
	for t in cf.get_value(section, "current_route_tags", []):
		GameState.current_route_tags.append(str(t))
	GameState.current_route_risk = int(cf.get_value(section, "current_route_risk", 1))
	GameState.current_route_reward_type = str(cf.get_value(section, "current_route_reward_type", ""))
	GameState.veilsight_recon_next = bool(cf.get_value(section, "veilsight_recon_next", false))
	GameState.veilsight_recon_active = bool(cf.get_value(section, "veilsight_recon_active", false))
	GameState.current_route_challenge = bool(cf.get_value(section, "current_route_challenge", false))
	GameState.current_route_hidden = bool(cf.get_value(section, "current_route_hidden", false))
	GameState.player_max_hp = int(cf.get_value(section, "player_max_hp", 3))
	GameState.player_hp = int(cf.get_value(section, "player_hp", GameState.player_max_hp))
	GameState.heal_shards = int(cf.get_value(section, "heal_shards", 0))
	GameState.player_xp = int(cf.get_value(section, "player_xp", 0))
	GameState.player_level = int(cf.get_value(section, "player_level", 1))
	GameState.overflow_hp_bonus = int(cf.get_value(section, "overflow_hp_bonus", 0))
	GameState.map_extension_seen = bool(cf.get_value(section, "map_extension_seen", false))
	GameState.story_mode = bool(cf.get_value(section, "story_mode", false))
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
	GameState.boss_phase_reached = int(cf.get_value(section, "boss_phase_reached", 0))
	GameState.rival_cutscenes_seen_run = []
	for k in cf.get_value(section, "rival_cutscenes_seen_run", []):
		GameState.rival_cutscenes_seen_run.append(str(k))
	GameState.act_checkpoint = {}
	var saved_cp: Dictionary = cf.get_value(section, "act_checkpoint", {})
	for k in saved_cp:
		GameState.act_checkpoint[str(k)] = saved_cp[k]
	if GameState.act_checkpoint.is_empty():
		# 구버전 세이브 폴백 · 현재(복원 직후) 값을 기준점으로 삼는다 - 종전과 동일 동작.
		GameState.capture_act_checkpoint()

# run.cfg를 GameState에 복원. 성공 시 true(이어하기 → ROUTE_MAP 복귀). 실패 시 false(상태 불변).
static func load_run() -> bool:
	var cf := ConfigFile.new()
	if cf.load(RUN_PATH) != OK:
		return false
	if int(cf.get_value("meta", "version", 0)) != RUN_VERSION:
		clear_run()
		return false
	restore_run_state(cf, "run")
	# 자가 치유(2026-08-29) · 막4 사망이 보스방으로 오인돼 lab을 다시 깬 세이브는 기록(route_history)
	# 없이 current_stage만 앞서 있다. 불변식(기록 길이 == 스테이지)으로 되돌려 그 막의 선택부터 재개.
	if not GameState.story_mode and GameState.route_history.size() < GameState.current_stage:
		print("[RUN] heal: stage %d > history %d · 기록 끝으로 되감기" % [GameState.current_stage, GameState.route_history.size()])
		GameState.current_stage = GameState.route_history.size()
		GameState.current_route_id = str(GameState.route_history.back()) if not GameState.route_history.is_empty() else ""
		GameState.death_restart_in_place = false
		save_run()
	return true
