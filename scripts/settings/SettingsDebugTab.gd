class_name SettingsDebugTab
extends MarginContainer

# 설정 창의 디버그 탭(개발용). 연습장, 엔딩 미리보기, 메타데이터 관리, 검증 직행, 문서 열람.
# 잠금 해제(GameState.debug_unlocked) 때만 만들어진다.

var host: Control               # 설정 창. 문서를 이 위에 겹쳐 띄운다("DebugDoc")
var data_tab: SettingsDataTab   # 초기화 뒤 현황 글자를 함께 갱신할 데이터 탭

func _init(p_host: Control, p_data_tab: SettingsDataTab) -> void:
	host = p_host
	data_tab = p_data_tab
	name = "디버그"
	add_theme_constant_override("margin_left", 16)
	add_theme_constant_override("margin_right", 16)
	add_theme_constant_override("margin_top", 18)
	add_theme_constant_override("margin_bottom", 18)

	# 스크롤은 Settings._scroll_wrap(모든 탭 공통)이 담당한다. 여기서 ScrollContainer를 또 만들면 이중 래핑:
	# 안쪽 스크롤이 최소 높이를 0으로 보고해 탭 내용 전체가 접혀 사라진다(2026-08-14, known_issues).
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 14)
	add_child(v)

	v.add_child(SettingsWidgets.header("연습장"))

	var note := Label.new()
	note.text = "스테이지/루트/난이도를 자유롭게 바꿔가며 테스트할 수 있어요. HUD에 토글 패널이 떠 있어 그 자리에서 설정을 바꾸면 맵이 즉시 다시 생성됩니다. 일반 진행 데이터에는 영향 없음."
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.62, 0.72, 0.85))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)

	var enter_btn := Button.new()
	enter_btn.text = "연습장으로 진입"
	enter_btn.custom_minimum_size = Vector2(220, 40)
	enter_btn.add_theme_font_size_override("font_size", 14)
	enter_btn.pressed.connect(_on_playground_pressed)
	v.add_child(enter_btn)

	# 엔딩 미리보기 · 9종 직접 진입(처리 4 × 신뢰 2 + 진실 1). 처리/신뢰/진실 플래그를 임시 세팅해
	# EndingResolver 분기를 강제한다. (대사는 플레이스홀더 · 사용자 검토.)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	v.add_child(spacer)
	v.add_child(SettingsWidgets.header("엔딩 미리보기 (9종)"))
	var endings_note := Label.new()
	endings_note.text = "각 엔딩을 즉시 진입해 텍스트·BGM·연출을 확인. 진행 데이터는 갱신되지 않아요."
	endings_note.add_theme_font_size_override("font_size", 13)
	endings_note.add_theme_color_override("font_color", Color(0.62, 0.72, 0.85))
	endings_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(endings_note)
	var ending_row := GridContainer.new()
	ending_row.columns = 3
	ending_row.add_theme_constant_override("h_separation", 10)
	ending_row.add_theme_constant_override("v_separation", 8)
	v.add_child(ending_row)
	var ending_btns: Array = []
	var ending_ids: Array = [
		"extract_hi", "destroy_hi", "conceal_hi",
		"extract_lo", "destroy_lo", "conceal_lo",
		"leave_hi", "leave_lo", EndingResolver.ENDING_TRUTH,
	]
	for eid in ending_ids:
		var btn := Button.new()
		btn.text = "%s (%s)" % [EndingResolver.get_ending_title(eid), eid]
		btn.custom_minimum_size = Vector2(190, 34)
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(_on_ending_preview_pressed.bind(eid))
		ending_row.add_child(btn)
		ending_btns.append(btn)
	# 세로 포커스 연결 · 연습장 버튼 ↕ 엔딩 행. (HBox 내부 좌우는 Godot 자동.) 명시 안 하면
	# 키보드로 엔딩 버튼에 도달 못 하던 문제(사용자 보고). 좌우는 기본 geometry로 충분.
	if ending_btns.size() > 0:
		var first_ending: Button = ending_btns[0] as Button
		enter_btn.focus_neighbor_bottom = enter_btn.get_path_to(first_ending)
		for b in ending_btns:
			var eb: Button = b as Button
			eb.focus_neighbor_top = eb.get_path_to(enter_btn)

	# ── 메타데이터 관리(사용자 2026-08-13) · 새 환경 테스트용 초기화 + 현황 표시. ──
	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 12)
	v.add_child(spacer2)
	v.add_child(SettingsWidgets.header("메타데이터 관리"))
	_meta_status_label = Label.new()
	_meta_status_label.text = _meta_status_text()
	_meta_status_label.add_theme_font_size_override("font_size", 13)
	_meta_status_label.add_theme_color_override("font_color", Color(0.62, 0.72, 0.85))
	_meta_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_meta_status_label)
	var meta_grid := GridContainer.new()
	meta_grid.columns = 2
	meta_grid.add_theme_constant_override("h_separation", 10)
	meta_grid.add_theme_constant_override("v_separation", 8)
	v.add_child(meta_grid)
	var meta_btn_defs: Array = [
		{"label": "전체 초기화 (새 환경)", "cb": _on_meta_wipe_all},
		{"label": "완주·엔딩 기록 초기화", "cb": _on_meta_reset_endings},
		{"label": "도감·발견 초기화", "cb": _on_meta_reset_bestiary},
		{"label": "이어하기·재진입 기록 삭제", "cb": _on_meta_reset_saves},
	]
	for entry in meta_btn_defs:
		var d: Dictionary = entry
		var mb := Button.new()
		mb.text = str(d.get("label", ""))
		mb.custom_minimum_size = Vector2(290, 36)
		mb.add_theme_font_size_override("font_size", 13)
		mb.pressed.connect(d.get("cb"))
		meta_grid.add_child(mb)
	var meta_warn := Label.new()
	meta_warn.text = "즉시 적용·되돌릴 수 없어요. 전체 초기화 후에는 게임 재시작(웹은 새로고침)을 권장해요. 키 바인드·볼륨은 유지됩니다."
	meta_warn.add_theme_font_size_override("font_size", 12)
	meta_warn.add_theme_color_override("font_color", Color(0.95, 0.78, 0.5))
	meta_warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(meta_warn)

	# ── 검증 직행(2026-09-04 · 검증 부담 상한 정책) · 갤러리 카드마다 2분 안에 그 장면에 닿는 점프. ──
	# 연습장 모드(playground_active)로 들어가 죽어도 그 자리에서 다시 시작하고 진행 데이터를 건드리지 않는다.
	# 빌드는 s13 시점 표준(lv18 · 2단 점프·대시·사격 강화 2·다발·활강). 맵별 세부는 연습장 HUD 패널에서.
	var spacer_j := Control.new()
	spacer_j.custom_minimum_size = Vector2(0, 12)
	v.add_child(spacer_j)
	v.add_child(SettingsWidgets.header("검증 직행"))
	var jump_note := Label.new()
	jump_note.text = "검증 갤러리 카드의 장면으로 바로 들어가요. 연습장 모드라 진행 데이터에 영향 없고, 쓰러지면 그 자리에서 다시 시작합니다."
	jump_note.add_theme_font_size_override("font_size", 13)
	jump_note.add_theme_color_override("font_color", Color(0.62, 0.72, 0.85))
	jump_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(jump_note)
	var jump_defs: Array = [
		{"label": "14-1 최종 보스전 · 처음부터 (P1 지휘 → P2 빙의 → P3 눈)", "rid": "route_core_recovery", "stage": 13, "rival": 0, "boss": 0},
		{"label": "14-1 최종 보스전 · P3 눈부터 (1장 겨눔 → 2장 추격 → 3장 대면)", "rid": "route_core_recovery", "stage": 13, "rival": 2, "boss": 0},
		{"label": "14-2 터널 · 코어 목격 → 리드아웃 → 고백 → 처리 선택", "tunnel": true},
		{"label": "SENTINEL 보스전 · 처음부터", "rid": "route_lab", "stage": 8, "rival": 0, "boss": 0},
		{"label": "SENTINEL 보스전 · 3페이즈부터 (사망 재개 상태 확인)", "rid": "route_lab", "stage": 8, "rival": 0, "boss": 3},
	]
	for jump_entry in jump_defs:
		var jd: Dictionary = jump_entry
		var jb := Button.new()
		jb.text = str(jd.get("label", ""))
		jb.custom_minimum_size = Vector2(0, 36)
		jb.add_theme_font_size_override("font_size", 13)
		if bool(jd.get("tunnel", false)):
			jb.pressed.connect(_debug_jump_tunnel)
		else:
			jb.pressed.connect(_debug_jump_stage.bind(str(jd.get("rid", "")), int(jd.get("stage", 0)),
				int(jd.get("rival", 0)), int(jd.get("boss", 0))))
		v.add_child(jb)

	# ── 문서 열람(개발용 · 2026-08-30 갤러리 14차 전체 메모 "서식을 직접 체험할 수 있게 디버그 탭에") ──
	# 인게임 문서 3양식을 설정 위에서 바로 연다(문구 단일 소스 = VeilDialogue). 버튼에 실제 등장 위치를 적어
	# 실플레이 확인 경로도 안내. 타이틀 메뉴 버튼으로 냈던 것은 같은 날 회수(사용자 지정 자리 = 디버그 탭).
	var spacer3 := Control.new()
	spacer3.custom_minimum_size = Vector2(0, 12)
	v.add_child(spacer3)
	v.add_child(SettingsWidgets.header("문서 열람"))
	var docs_note := Label.new()
	docs_note.text = "인게임 문서 3양식을 바로 열어 서식·등장 연출을 확인해요. 괄호 뒤는 실제 등장 위치."
	docs_note.add_theme_font_size_override("font_size", 13)
	docs_note.add_theme_color_override("font_color", Color(0.62, 0.72, 0.85))
	docs_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(docs_note)
	var doc_defs: Array = [
		{"label": "아카이브 문서 (종이) · 격리 병동 잠긴 문 너머", "style": "paper"},
		{"label": "서버 로그 (콘솔) · 서버 복도 두 번째 방 선반 위 레버", "style": "terminal"},
		{"label": "회수 드라이브 (뷰어) · 스토리 모드 핵심부 보스 뒤 (본편 14-2는 터널 리드아웃)", "style": "drive"},
	]
	for doc_entry in doc_defs:
		var dd: Dictionary = doc_entry
		var db := Button.new()
		db.text = str(dd.get("label", ""))
		db.custom_minimum_size = Vector2(0, 36)
		db.add_theme_font_size_override("font_size", 13)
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
var _meta_status_label: Label = null

func _meta_status_text() -> String:
	return "완주 %d회 · 엔딩 %d/9 · 도감 %d종 · 재진입 기록 %s · 이어하기 %s · 라이벌 처치 %d회" % [
		GameState.playthrough_count, GameState.endings_seen.size(), GameState.seen_enemies.size(),
		"있음" if GameState.has_any_confirmed_snapshot() else "없음",
		"있음" if GameState.has_run() else "없음", GameState.rival_kills]

func _refresh_meta_status() -> void:
	if _meta_status_label != null and is_instance_valid(_meta_status_label):
		_meta_status_label.text = _meta_status_text()
	# 데이터 탭 현황도 같이 갱신(디버그 탭 초기화 버튼을 눌러도 두 현황이 어긋나지 않게).
	data_tab.refresh_status()

# 전체 초기화 · 저장 파일 3종 삭제 + 영속 메타를 메모리에서도 기본값으로(재시작 없이도 새 환경).
func _on_meta_wipe_all() -> void:
	for f in ["settings.cfg", "run.cfg", "palimpsest.cfg"]:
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
	GameState.hidden_visit_count = 0
	GameState.visited_arcturus = false
	GameState.found_server_log = false
	GameState.shiny_kills = 0
	GameState.alt_skin_unlocked = false
	GameState.save_settings()
	_refresh_meta_status()

func _on_meta_reset_saves() -> void:
	GameState.clear_run()
	SettingsDataTab.remove_user_file("palimpsest.cfg")
	_refresh_meta_status()

# 엔딩 미리보기 진입 · 처리(disposal)·신뢰(수용률)·진실(truth_seen)을 ending_id에 맞춰 강제.
# 기존 진행도는 백업 안 함 · 디버그 용도라 진행 데이터 손실은 무시 (사용자가 알고 누름).
func _on_ending_preview_pressed(ending_id: String) -> void:
	# 디버그 파생 런 표시(감사 B-1) · 이 흐름의 record_ending이 실런 세이브 삭제·완주 카운트·
	# 미완주 스냅샷 승격을 일으키지 않게(결말 도감 등록은 유지). reset()이 끈다.
	GameState.debug_preview_run = true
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
	GameState.visited_arcturus = true
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(SceneRouter.ENDING)

func _on_playground_pressed() -> void:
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
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(SceneRouter.STAGE)

# 검증 직행 · 연습장 모드로 특정 맵·페이즈에 바로 선다(PlaygroundOverlay._on_ch14_phase와 같은 세팅 +
# 표준 빌드). rival_phase = 14-1 도달 페이즈(0/1/2 · RivalBossDirector._init_rival_boss 체크포인트 경로) ·
# boss_phase = SENTINEL 도달 페이즈(2/3 · SentinelDirector._spawn_boss restore_phase).
func _debug_jump_stage(rid: String, stage_idx: int, rival_phase: int, boss_phase: int) -> void:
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
	GameState.player_hp = GameState.effective_max_hp()
	GameState.rival_phase_reached = rival_phase
	GameState.boss_phase_reached = boss_phase
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(SceneRouter.STAGE)

# 14-2 터널 실런 비트 직행(PlaygroundOverlay._on_tunnel_live와 동일 세팅) · 확인 후 일시정지 → 처음으로.
func _debug_jump_tunnel() -> void:
	GameState.playground_active = false
	GameState.debug_preview_run = true
	GameState.core_tunnel_live = true
	GameState.current_stage = 14
	GameState.rival_phase_reached = 0
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(SceneRouter.CORE_TUNNEL)
