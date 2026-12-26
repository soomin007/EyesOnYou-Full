class_name SettingsDebugTab
extends MarginContainer

# 설정 창의 디버그 탭(개발용). 연습장, 엔딩 미리보기, 메타데이터 관리, 검증 직행, 문서 열람.
# 잠금 해제(GameState.debug_unlocked) 때만 만들어진다.

var host: Control               # 설정 창. 문서를 이 위에 겹쳐 띄운다("DebugDoc")
var data_tab: SettingsDataTab   # 초기화 뒤 현황 글자를 함께 갱신할 데이터 탭

func _init(p_host: Control, p_data_tab: SettingsDataTab) -> void:
	host = p_host
	data_tab = p_data_tab
	name = "Debug"
	# 스크롤은 Settings._scroll_wrap(모든 탭 공통)이 담당한다. 여기서 ScrollContainer를 또 만들면 이중 래핑:
	# 안쪽 스크롤이 최소 높이를 0으로 보고해 탭 내용 전체가 접혀 사라진다(2026-08-14, known_issues).
	var v := SettingsWidgets.tab_body(self, UiKit.S3)

	v.add_child(SettingsWidgets.header("연습장"))

	v.add_child(SettingsWidgets.note("스테이지/루트/난이도를 자유롭게 바꿔가며 테스트할 수 있어요. HUD에 토글 패널이 떠 있어 그 자리에서 설정을 바꾸면 맵이 즉시 다시 생성됩니다. 일반 진행 데이터에는 영향 없음."))

	var enter_btn := SettingsWidgets.button("연습장으로 진입")
	enter_btn.pressed.connect(_on_playground_pressed)
	v.add_child(enter_btn)

	# 엔딩 미리보기 · 9종 직접 진입(처리 4 × 신뢰 2 + 진실 1). 처리/신뢰/진실 플래그를 임시 세팅해
	# EndingResolver 분기를 강제한다. (대사는 플레이스홀더 · 사용자 검토.)
	v.add_child(SettingsWidgets.spacer(UiKit.S3))
	v.add_child(SettingsWidgets.header("엔딩 미리보기 (9종)"))
	v.add_child(SettingsWidgets.note("각 엔딩을 즉시 진입해 텍스트, BGM, 연출을 확인. 진행 데이터는 갱신되지 않아요."))
	var ending_row := SettingsWidgets.wrap()
	v.add_child(ending_row)
	var ending_btns: Array = []
	var ending_ids: Array = [
		"extract_hi", "destroy_hi", "conceal_hi",
		"extract_lo", "destroy_lo", "conceal_lo",
		"leave_hi", "leave_lo", EndingResolver.ENDING_TRUTH,
	]
	for eid in ending_ids:
		var btn := SettingsWidgets.small("%s (%s)" % [EndingResolver.get_ending_title(eid), eid])
		btn.pressed.connect(_on_ending_preview_pressed.bind(eid))
		ending_row.add_child(btn)
		ending_btns.append(btn)
	# 연습장 버튼에서 아래로 내려가면 늘 첫 엔딩에 선다(줄이 접혀도 같다).
	if ending_btns.size() > 0:
		enter_btn.focus_neighbor_bottom = enter_btn.get_path_to(ending_btns[0] as Button)

	# ── 메타데이터 관리(사용자 2026-08-13) · 새 환경 테스트용 초기화 + 현황 표시. ──
	v.add_child(SettingsWidgets.spacer(UiKit.S3))
	v.add_child(SettingsWidgets.header("메타데이터 관리"))
	var fact_box: VBoxContainer = SettingsWidgets.column(UiKit.S1)
	v.add_child(fact_box)
	for word in ["완주", "엔딩", "도감", "재진입 기록", "이어하기", "라이벌 처치"]:
		_facts.append(SettingsWidgets.fact(fact_box, word))
	_write_facts()
	var meta_grid := SettingsWidgets.wrap()
	v.add_child(meta_grid)
	var meta_btn_defs: Array = [
		{"label": "전체 초기화 (새 환경)", "cb": _on_meta_wipe_all},
		{"label": "완주, 엔딩 기록 초기화", "cb": _on_meta_reset_endings},
		{"label": "도감, 발견 초기화", "cb": _on_meta_reset_bestiary},
		{"label": "이어하기, 재진입 기록 삭제", "cb": _on_meta_reset_saves},
	]
	for entry in meta_btn_defs:
		var d: Dictionary = entry
		var mb := SettingsWidgets.small(str(d.get("label", "")))
		mb.pressed.connect(d.get("cb"))
		meta_grid.add_child(mb)
	v.add_child(SettingsWidgets.warn("즉시 적용, 되돌릴 수 없어요. 전체 초기화 후에는 게임 재시작(웹은 새로고침)을 권장해요. 키 바인드, 볼륨은 유지됩니다."))

	# ── 검증 직행(2026-09-04 · 검증 부담 상한 정책) · 갤러리 카드마다 2분 안에 그 장면에 닿는 점프. ──
	# 연습장 모드(playground_active)로 들어가 죽어도 그 자리에서 다시 시작하고 진행 데이터를 건드리지 않는다.
	# 빌드는 s13 시점 표준(lv18 · 2단 점프·대시·사격 강화 2·다발·활강). 맵별 세부는 연습장 HUD 패널에서.
	v.add_child(SettingsWidgets.spacer(UiKit.S3))
	v.add_child(SettingsWidgets.header("검증 직행"))
	v.add_child(SettingsWidgets.note("검증 갤러리 카드의 장면으로 바로 들어가요. 연습장 모드라 진행 데이터에 영향 없고, 쓰러지면 그 자리에서 다시 시작합니다."))
	var jump_defs: Array = [
		{"label": "14-1 최종 보스전, 처음부터 (두 팔)", "rid": "route_core_recovery", "stage": 13, "rival": 0, "boss": 0},
		{"label": "14-1 최종 보스전, 셋째 단계부터 (불이 꺼진 방)", "rid": "route_core_recovery", "stage": 13, "rival": 2, "boss": 0},
		{"label": "14-2 터널 (코어 목격, 리드아웃, 고백, 처리 선택)", "tunnel": true},
		{"label": "SENTINEL 보스전, 처음부터", "rid": "route_lab", "stage": 8, "rival": 0, "boss": 0},
		{"label": "SENTINEL 보스전, 3페이즈부터 (사망 재개 상태 확인)", "rid": "route_lab", "stage": 8, "rival": 0, "boss": 3},
	]
	for jump_entry in jump_defs:
		var jd: Dictionary = jump_entry
		var jb := SettingsWidgets.small(str(jd.get("label", "")))
		if bool(jd.get("tunnel", false)):
			jb.pressed.connect(_debug_jump_tunnel)
		else:
			jb.pressed.connect(_debug_jump_stage.bind(str(jd.get("rid", "")), int(jd.get("stage", 0)),
				int(jd.get("rival", 0)), int(jd.get("boss", 0))))
		v.add_child(jb)

	# ── 문서 열람(개발용 · 2026-08-30 갤러리 14차 전체 메모 "서식을 직접 체험할 수 있게 디버그 탭에") ──
	# 인게임 문서 3양식을 설정 위에서 바로 연다(문구 단일 소스 = VeilDialogue). 버튼에 실제 등장 위치를 적어
	# 실플레이 확인 경로도 안내. 타이틀 메뉴 버튼으로 냈던 것은 같은 날 회수(사용자 지정 자리 = 디버그 탭).
	v.add_child(SettingsWidgets.spacer(UiKit.S3))
	v.add_child(SettingsWidgets.header("문서 열람"))
	v.add_child(SettingsWidgets.note("인게임 문서 3양식을 바로 열어 서식, 등장 연출을 확인해요. 괄호 뒤는 실제 등장 위치."))
	var doc_defs: Array = [
		{"label": "아카이브 문서 (종이), 격리 병동 잠긴 문 너머", "style": "paper"},
		{"label": "서버 로그 (콘솔), 서버 복도 두 번째 방 선반 위 레버", "style": "terminal"},
		{"label": "회수 드라이브 (뷰어), 스토리 모드 핵심부 보스 뒤 (본편 14-2는 터널 리드아웃)", "style": "drive"},
	]
	for doc_entry in doc_defs:
		var dd: Dictionary = doc_entry
		var db := SettingsWidgets.small(str(dd.get("label", "")))
		db.set_meta("doc_style", str(dd.get("style", "")))
		db.pressed.connect(_open_debug_doc.bind(str(dd.get("style", ""))))
		v.add_child(db)

# 디버그 문서 열람 · 오버레이가 pause·닫기·해제를 자립 처리한다. 오버레이는 닫혀도 자기 노드를 남기므로
# (known_issues) finished에서 여기서 queue_free해 재열람 가드("DebugDoc")를 푼다. 설정 창은 열린 채 밑에 남고
# 문서가 열린 동안 설정의 키 처리(ESC 닫기·Q/E 탭 전환)는 Settings._input에서 막는다. 일시정지 메뉴(layer 30)에서
# 연 설정에서도 보이게 레이어를 60으로 올리고, 오버레이가 pause를 풀어도 진입 전 pause 상태를 되돌린다.
func _open_debug_doc(style: String) -> void:
	if host.get_node_or_null("DebugDoc") != null:
		return
	var was_paused: bool = get_tree().paused
	var doc := ArcturusDocumentOverlay.new()
	doc.name = "DebugDoc"
	doc.style = style
	doc.layer_index = 60
	host.add_child(doc)
	doc.finished.connect(func() -> void:
		doc.queue_free()
		get_tree().paused = was_paused)
	match style:
		"terminal":
			doc.show_doc(VeilDialogue.get_server_log_lines())
		"drive":
			doc.show_doc(VeilDialogue.get_recovery_doc_lines())
		_:
			doc.show_doc(VeilDialogue.get_arcturus_archive_lines())

# ── 메타데이터 관리 · 현황/핸들러. 디버그 용도라 확인 대화 없음(라벨에 명시, 사용자가 알고 누름). ──
var _facts: Array = []

func _write_facts() -> void:
	var now: Array = ["%d회" % GameState.playthrough_count, "%d/9" % GameState.endings_seen.size(), "%d종" % GameState.seen_enemies.size(),
		"있음" if GameState.has_any_confirmed_snapshot() else "없음", "있음" if GameState.has_run() else "없음", "%d회" % GameState.rival_kills]
	for k in _facts.size():
		(_facts[k] as Label).text = str(now[k])

func _refresh_meta_status() -> void:
	_write_facts()
	# 데이터 탭 현황도 같이 갱신(디버그 탭 초기화 버튼을 눌러도 두 현황이 어긋나지 않게).
	data_tab.refresh_status()

# 전체 초기화 · 저장 파일 3종 삭제 + 영속 메타를 메모리에서도 기본값으로(재시작 없이도 새 환경).
func _on_meta_wipe_all() -> void:
	GameState.forget_run()
	for f in ["settings.cfg", "palimpsest.cfg"]:
		SettingsDataTab.remove_user_file(f)
	GameState.reset_meta_memory()
	_refresh_meta_status()

func _on_meta_reset_endings() -> void:
	GameState.playthrough_count = 0
	GameState.endings_seen = []
	GameState.observer_stinger_seen = false
	GameState.replaying = false
	GameState.save_settings()
	_refresh_meta_status()

func _on_meta_reset_bestiary() -> void:
	GameState.seen_enemies = []
	GameState._side_trip_cards = []
	GameState.hidden_visit_count = 0
	GameState.visited_arcturus = false
	GameState.found_server_log = false
	GameState.shiny_kills = 0
	GameState.alt_skin_unlocked = false
	GameState.save_settings()
	_refresh_meta_status()

func _on_meta_reset_saves() -> void:
	GameState.forget_run()
	SettingsDataTab.remove_user_file("palimpsest.cfg")
	_refresh_meta_status()

# ── 다른 판으로 건너가는 단추들. 저마다 GameState 를 제 값으로 덮으므로, 그 전에 하던 판을 담아 둔다(GameState.hold_run). ──

# 엔딩 미리보기 진입 · 처리(disposal)·신뢰(수용률)·진실(truth_seen)을 ending_id에 맞춰 강제.
func _on_ending_preview_pressed(ending_id: String) -> void:
	GameState.hold_run()
	# 디버그 파생 런 표시(감사 B-1). 이 흐름의 record_ending이 결말 도감과 완주 횟수를 적거나, 하던 판의 저장을 지우거나,
	# 끝까지 가지 않은 막 스냅샷을 확정하지 않게 한다. reset()이 끈다.
	GameState.debug_preview_run = true
	GameState.held = {}      # 하던 판에서 맡기거나 끊은 장치가 신뢰를 흔들지 않게 한다
	GameState.rec_count = 4  # 수용률 분모 고정 · followed_count로 신뢰 hi/lo 강제.
	GameState.rival_lure_followed = 0  # 유인 감점 잔재가 유효 수용을 깎아 hi 강제가 깨지는 것 방지.
	if ending_id == EndingResolver.ENDING_TRUTH:
		# 진실은 처리·신뢰 무관 · truth_seen만 켜면 수렴.
		GameState.truth_seen = true
		GameState.disposal_choice = GameState.DISPOSAL_EXTRACT
		GameState.followed_count = 4
	else:
		GameState.truth_seen = false
		GameState.disposal_choice = ending_id.trim_suffix("_hi").trim_suffix("_lo")
		GameState.followed_count = 4 if ending_id.ends_with("_hi") else 0
	GameState.trust_score = 12 if GameState.followed_count >= 4 else 0  # stats 게이지 표시용.
	SceneRouter.go(get_tree(), SceneRouter.ENDING)

func _on_playground_pressed() -> void:
	GameState.hold_run()
	GameState.playground_active = true
	GameState.current_stage = 0
	# 재머가 있는 맵으로 바로 시작(보스 맵 lab의 자폭 경보음 우회 + 진입 즉시 재머 확인).
	# stage 0 유지 · 막3 시야붕괴 onset이 재머 붕괴와 겹쳐 헷갈리는 것 방지. 다른 맵은 HUD 패널에서 전환.
	GameState.current_route_id = "route_server_hall"
	GameState.current_segment = 0
	GameState.current_route_tags = ["전투", "드론", "원거리"]
	GameState.current_route_risk = 3
	GameState.current_route_reward_type = "xp"
	GameState.player_hp = GameState.player_max_hp
	GameState.player_xp = 0
	GameState.player_level = 1
	# pause 메뉴에서 진입한 경우 paused 해제 후 scene 전환
	SceneRouter.go(get_tree(), SceneRouter.STAGE)

# 검증 직행. 연습장 모드로 특정 맵과 페이즈에 바로 선다(PlaygroundOverlay._on_ch14_phase 와 같은 세팅에 표준 빌드를 더한 것).
# rival_phase 는 14-1 에서 도달한 단계(0~3, scripts/final/FinalRun.gd), boss_phase 는 SENTINEL 의 도달 페이즈(2, 3. SentinelDirector._spawn_boss 의 restore_phase)이다.
func _debug_jump_stage(rid: String, stage_idx: int, rival_phase: int, boss_phase: int) -> void:
	GameState.hold_run()
	GameState.playground_active = true
	GameState.current_route_id = rid
	GameState.current_segment = 0
	GameState.current_stage = stage_idx
	for r in RouteData.ALL_ROUTES:
		var route: Dictionary = r
		if str(route.get("id", "")) == rid:
			GameState.current_route_tags = route.get("tags", [])
			GameState.current_route_risk = int(route.get("risk", 3))
			GameState.current_route_reward_type = str(route.get("reward_type", "xp"))
			break
	GameState.player_level = 18
	GameState.player_xp = 0
	# 표준 빌드 = 실런 14-1 도달 시점(2026-08-23 XP 재캘리브레이션: 풀런 종료 ~lv18 · 레벨업 1회 = 스킬
	# 티어 1픽 → lv18 = 17픽, "절반만 T3" 밴드). 종전엔 레벨만 18이고 티어가 6개뿐이라 실런보다
	# 한참 약한 요원으로 보스전을 검증했다(사용자 2026-09-10 "풀 테스팅 때보다 레벨이 너무 낮다").
	# add_skill 경유 = hp 라인의 최대 체력 증가 같은 즉시 효과도 실런과 같게 적용된다.
	GameState.skills = GameState.STARTING_SKILLS.duplicate()
	GameState.player_max_hp = 3
	GameState.overflow_hp_bonus = 0
	# 픽 배열은 GameState.STANDARD_BUILD_LV18 단일 소스(SentinelAudit 하니스와 공유 · 2026-09-11).
	for pick in GameState.STANDARD_BUILD_LV18:
		GameState.add_skill(str(pick))
	GameState.rival_phase_reached = rival_phase
	GameState.rival_locks_broken = mini(rival_phase, 2)      # 14-1 은 단계가 넘어갈 때마다 잠긴 하트가 하나씩 풀린다
	GameState.boss_phase_reached = boss_phase
	GameState.player_hp = GameState.effective_max_hp()
	_forget()
	SceneRouter.go(get_tree(), SceneRouter.STAGE)

# 단추로 다시 열 때마다 처음 온 것처럼 본다. 방의 대본이 적어 둔 자리와 쓰러진 횟수, 이번 판에 이미 한 말을 지운다.
func _forget() -> void:
	GameState.leave_hall()
	GameState.said_this_run = []

# 14-2 터널 실런 비트 직행(PlaygroundOverlay._on_tunnel_live와 동일 세팅) · 확인 후 일시정지 → 처음으로.
func _debug_jump_tunnel() -> void:
	GameState.hold_run()
	GameState.playground_active = false
	GameState.debug_preview_run = true
	GameState.core_tunnel_live = true
	GameState.current_stage = 14
	GameState.rival_phase_reached = 0
	SceneRouter.go(get_tree(), SceneRouter.CORE_TUNNEL)
