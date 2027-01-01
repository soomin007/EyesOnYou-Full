class_name PalimpsestStore
extends RefCounted

# --- 기록 재진입(팔림프세스트) · user://palimpsest.cfg. replay_support_plan §2 ---
# 런 중 막 경계(RouteMap 진입 + is_act_start)마다 pending_actN에 스냅샷이 쌓이고,
# 엔딩 도달(record_ending) 시 actN으로 승격된다 = "완주한 기록"만 재진입 가능(확정 §7-1).
# 서사: 재진입 = 덮어쓴 기록의 진한 구간에서 다시 쓰기(PALIMPSEST 오프닝과 한 몸).
# 런 상태의 필드 목록은 RunStore 와 함께 쓴다. 바깥에서는 GameState.start_reentry() 처럼 GameState 로 부른다.

# 막 다섯의 첫머리 다음에 하나가 더 있다. 마지막 싸움이 끝나고 드라이브 앞에 선 자리(CoreTunnel)이다. 처리만 다시 골라 다른 결말을 보려는 사람이 쓴다.
const DRIVE: int = 5
# 기록 재진입(팔림프세스트) 스냅샷 · 완주 런의 막 경계 상태(act0~4 확정 + pending_actN 대기).
const PALIMPSEST_PATH: String = "user://palimpsest.cfg"
# 지금 읽고 쓰는 자리. 까닭은 RunStore.path 와 같다.
static var path: String = PALIMPSEST_PATH

static func _may_write() -> bool:
	return not GameState.persist_blocked or path != PALIMPSEST_PATH

# 설정의 초기화 단추가 부른다.
static func forget() -> void:
	if _may_write():
		SaveFile.erase(path)

static func save_act_snapshot() -> void:
	if GameState.is_side_trip() or not _may_write():
		return
	if not GameState.is_act_start(GameState.current_stage):
		return
	_store(GameState.act_for_stage(GameState.current_stage))

# 드라이브 앞(CoreTunnel). 스테이지 번호는 이미 탈출로의 것이다.
static func save_drive_snapshot() -> void:
	if GameState.is_side_trip() or not _may_write():
		return
	_store(DRIVE)

static func _store(act: int) -> void:
	var cf: ConfigFile = SaveFile.read(path)
	# 구조 버전이 바뀐 파일이면 구 스냅샷 전부 폐기(스테이지 재배치와 어긋난 재진입 방지).
	if cf == null or int(cf.get_value("meta", "version", 0)) != RunStore.RUN_VERSION:
		cf = ConfigFile.new()
	cf.set_value("meta", "version", RunStore.RUN_VERSION)
	RunStore.store_run_state(cf, "pending_act%d" % act)
	SaveFile.write(cf, path)

# 엔딩 도달 · 이번 런이 지나온 막 경계 pending을 확정 스냅샷으로 승격.
# 재진입 런은 진입한 막부터의 구간만 덮어쓴다(앞 구간은 이전 완주 기록 유지 = 팔림프세스트).
static func promote_act_snapshots() -> void:
	if not _may_write():
		return
	var cf: ConfigFile = SaveFile.read(path)
	if cf == null:
		return
	if int(cf.get_value("meta", "version", 0)) != RunStore.RUN_VERSION:
		return
	var promoted: bool = false
	for act in range(DRIVE + 1):
		var pend: String = "pending_act%d" % act
		if cf.has_section(pend):
			for key in cf.get_section_keys(pend):
				cf.set_value("act%d" % act, key, cf.get_value(pend, key))
			cf.erase_section(pend)
			promoted = true
	if promoted:
		SaveFile.write(cf, path)

# 완주 못 한 런의 잔여 pending 폐기 · 새 런 시작(start_main_game)·재진입 시작에서 호출.
# (이어하기는 같은 런의 연속이라 pending을 보존한다.)
static func clear_pending_snapshots() -> void:
	if not _may_write():
		return
	var cf: ConfigFile = SaveFile.read(path)
	if cf == null:
		return
	var changed: bool = false
	for act in range(DRIVE + 1):
		var pend: String = "pending_act%d" % act
		if cf.has_section(pend):
			cf.erase_section(pend)
			changed = true
	if changed:
		SaveFile.write(cf, path)

static func has_any_confirmed_snapshot() -> bool:
	var cf: ConfigFile = SaveFile.read(path)
	if cf == null:
		return false
	if int(cf.get_value("meta", "version", 0)) != RunStore.RUN_VERSION:
		return false
	for act in range(DRIVE + 1):
		if cf.has_section("act%d" % act):
			return true
	return false

# 재진입 UI용 요약 · 없으면 빈 사전(그 막은 "기록 없음").
static func get_act_snapshot_summary(act: int) -> Dictionary:
	var cf: ConfigFile = SaveFile.read(path)
	if cf == null:
		return {}
	if int(cf.get_value("meta", "version", 0)) != RunStore.RUN_VERSION:
		return {}
	var sec: String = "act%d" % act
	if not cf.has_section(sec):
		return {}
	var skill_dict: Dictionary = cf.get_value(sec, "skills", {})
	return {
		"level": int(cf.get_value(sec, "player_level", 1)),
		"max_hp": int(cf.get_value(sec, "player_max_hp", 3)),
		"skill_count": skill_dict.size(),
		"trust_score": int(cf.get_value(sec, "trust_score", 0)),
		"rec_count": int(cf.get_value(sec, "rec_count", 0)),
		"followed_count": int(cf.get_value(sec, "followed_count", 0)),
		"truth_seen": bool(cf.get_value(sec, "truth_seen", false)),
		"held": cf.get_value(sec, "held", {}),
	}

# 확정 스냅샷(actN)을 현재 상태로 복원하고 그 막의 첫 스테이지(DRIVE 면 드라이브 앞)에서 재개. 성공 시 true.
static func start_reentry(act: int) -> bool:
	var cf: ConfigFile = SaveFile.read(path)
	if cf == null:
		return false
	if int(cf.get_value("meta", "version", 0)) != RunStore.RUN_VERSION:
		return false
	var sec: String = "act%d" % act
	if not cf.has_section(sec):
		return false
	GameState.reset()   # 런 파생 세션 상태 청소(체크포인트·터널 플래그 등) 후 스냅샷 복원
	RunStore.restore_run_state(cf, sec)
	# 기록에는 그때의 난이도가 적혀 있다. 지금 하는 난이도로 이어 간다. 전설 요원은 처음부터 하는 판에만 있으므로, 그 기록에서 잇는 판은 베테랑 요원이다.
	GameState.level = mini(GameState.level, Difficulty.VETERAN)
	var now: int = mini(GameState.level_last, Difficulty.VETERAN)
	if GameState.level != now:
		GameState.change_level(now)
	# 스냅샷은 막 시작 스테이지의 RouteMap 진입 시점 상태라 current_stage가 이미 막 경계지만,
	# 명시 고정으로 불변식(route_history.size() == current_stage)을 보증한다.
	if act != DRIVE:
		GameState.current_stage = GameState.act_start_stage(act)
	GameState.core_tunnel_live = act == DRIVE
	clear_pending_snapshots()   # 이전에 버려진 런의 잔여 pending 제거 · 이번 런이 새로 쌓는다
	GameState.reentry_run = true
	GameState.reentry_act = act
	GameState.reentry_line_pending = act != DRIVE      # 이 말은 막의 첫 브리핑에서 한다. 드라이브 앞에서는 브리핑보다 처리가 먼저이다
	GameState.rival_reentry_count += 1   # 라이벌 기억(축 C) · 기록을 뒤진 횟수
	# 감사 B-2 · 재진입 확인문("덮어씁니다")과 실제를 일치 - 옛 런의 이어하기를 즉시 정리
	# (안 지우면 첫 RouteMap 저장 전까지 이어하기가 예전 런을 되살린다).
	GameState.clear_run()
	# 재진입 시작점 = 막 시작 검문(감사 A-1) · 이 지점의 사망 되감기 기준.
	GameState.capture_act_checkpoint()
	GameState.save_settings()
	return true
