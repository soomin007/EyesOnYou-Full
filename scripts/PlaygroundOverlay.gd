class_name PlaygroundOverlay
extends Node

# 디버그 연습장 패널 · Stage._ready에서 playground_active일 때만 부착.
# 토글 버튼은 항상 떠 있고, 패널은 클릭 시 펼쳐짐.
# 항목을 누르면 GameState 값을 갱신하고 scene을 reload.

# 루트 목록은 RouteData.ALL_ROUTES 단일 소스에서 파생한다(_build_route_section). 예전엔 여기에 12개를
# 하드코딩해서 새 맵(반응로 제어실·무너지는 터널 등 17종)이 연습장에 안 뜨는 문제가 있었다(2026-07-04 수정).

# 엔딩 에필로그(처리별 탈출 4종 + 스토리 원형) 직행 · disposal_choice까지 세팅해야 맵이
# 실런과 같은 룰(경보 밀도·붕괴·수색·배웅)로 뜬다. 일반 루트 버튼에선 제외(아래 필터).
const ENDING_ESCAPES: Array = [
	{"rid": "route_escape_extract", "label": "반출", "disposal": "extract"},
	{"rid": "route_escape_destroy", "label": "파기", "disposal": "destroy"},
	{"rid": "route_escape_conceal", "label": "은닉", "disposal": "conceal"},
	{"rid": "route_escape_leave",   "label": "잔류", "disposal": "leave"},
	{"rid": "route_escape",         "label": "스토리 모드", "disposal": ""},
]

# 스킬 라인 · 연습장에서 티어 자유 조정용(짧은 라벨).
const SKILL_LINES: Array = [
	{"id": "fire_boost", "label": "속사"},
	{"id": "multishot",  "label": "다중사격"},
	{"id": "explosive",  "label": "폭발물"},
	{"id": "glide",      "label": "활강"},
	{"id": "dash_boost", "label": "대시강화"},
	{"id": "hp",         "label": "체력"},
	{"id": "shield",     "label": "부활"},
	{"id": "barrier",    "label": "방어막"},
]

var layer: CanvasLayer
var toggle_button: Button
var panel: PanelContainer
var open: bool = false

func _ready() -> void:
	# 패널이 열리면 트리를 일시정지하므로(키보드 내비), 오버레이 자신은 항상 동작해야 한다.
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = CanvasLayer.new()
	layer.layer = 30
	add_child(layer)

	# HUD 의 체력 판(왼쪽 위) 바로 아래. 누르는 글이 아니라 글쇠로 여닫는 일이 많아 초점은 받지 않는다.
	toggle_button = UiKit.chip("연습장 (F1)")
	toggle_button.focus_mode = Control.FOCUS_NONE
	toggle_button.position = Vector2(16, 124)
	toggle_button.pressed.connect(_toggle_panel)
	layer.add_child(toggle_button)

# F1 = 패널 여닫기(마우스 없이도 접근), 열린 상태의 ESC = 닫기.
# 패널이 열리면 paused라 Stage(PAUSABLE)는 입력을 못 받고, 이 노드(ALWAYS)만 받는다.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if key.keycode == KEY_F1 or (open and key.keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			_toggle_panel()

func _toggle_panel() -> void:
	if open:
		_close_panel()
	else:
		_open_panel()

func _open_panel() -> void:
	open = true
	toggle_button.visible = false
	# 열려 있는 동안 일시정지 · 화살표/Enter로 패널을 조작해도 뒤의 플레이어가 움직이지 않게
	# (키보드 내비 지원). 닫기/reload/이탈 모든 경로에서 해제(known_issues paused carry 참조).
	get_tree().paused = true
	panel = UiKit.panel(UiKit.S5, UiKit.S4, 1.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.position = Vector2(16, 16)
	layer.add_child(panel)
	var page: VBoxContainer = UiKit.column(UiKit.S3)
	panel.add_child(page)
	var head: HBoxContainer = UiKit.row(UiKit.S3)
	var head_l: Label = UiKit.label("연습장", UiKit.HEAD, UiKit.TEXT, 1)
	head_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_l)
	var close_b: Button = _mini_button("닫기 (F1)")
	close_b.pressed.connect(_toggle_panel)
	head.add_child(close_b)
	page.add_child(head)
	page.add_child(UiKit.divider())

	# 행이 늘며 패널이 720px 화면 밖으로 넘치는 재발 방지(과거 스킬 8줄 사례와 동형 · 하단
	# 버튼이 안 보인다는 보고 2026-08-12). 전체를 스크롤 박스에 담고 포커스를 따라 자동 스크롤.
	var outer: ScrollContainer = UiKit.scroll()
	var vs: Vector2 = get_viewport().get_visible_rect().size
	outer.custom_minimum_size = Vector2(minf(860.0, vs.x - 96.0), vs.y - 148.0)
	outer.follow_focus = true
	page.add_child(outer)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(v)

	# ── 섹션 1 · 종반 직행 · 보스 페이즈 + 엔딩 에필로그. 맨 위 고정(오버플로로 안 보였던
	# 이력, 2026-08-12) + 별도 세팅(페이즈 플래그·처리 플래그)이 필요해 일반 루트와 분리.
	v.add_child(_make_section_header("최종 보스와 엔딩", UiKit.RIVAL))
	var ch14 := HBoxContainer.new()
	ch14.add_theme_constant_override("separation", 6)
	ch14.add_child(_make_row_label("최종 보스"))
	var first14: Button = null
	for entry in [["두 팔", 0], ["두 눈", 1], ["어둠", 2], ["마지막 케이블", 3]]:
		var e14: Array = entry
		var b14 := _mini_button(str(e14[0]))
		b14.pressed.connect(_on_ch14_phase.bind(int(e14[1])))
		ch14.add_child(b14)
		if first14 == null:
			first14 = b14
	var t_proto := _mini_button("터널 시험 구간")
	t_proto.pressed.connect(_on_tunnel_proto)
	ch14.add_child(t_proto)
	var t_live := _mini_button("보스전 뒤 터널")
	t_live.pressed.connect(_on_tunnel_live)
	ch14.add_child(t_live)
	v.add_child(ch14)
	var end_hb := HBoxContainer.new()
	end_hb.add_theme_constant_override("separation", 6)
	end_hb.add_child(_make_row_label("탈출"))
	for entry in ENDING_ESCAPES:
		var ed: Dictionary = entry
		var be := _mini_button(str(ed.get("label", "")))
		be.tooltip_text = str(ed.get("rid", ""))
		be.pressed.connect(_on_ending_escape.bind(str(ed.get("rid", "")), str(ed.get("disposal", ""))))
		end_hb.add_child(be)
	v.add_child(end_hb)
	v.add_child(UiKit.divider())

	# ── 섹션 2 · 진행 · 스테이지/위험·보상/루트.
	v.add_child(_make_section_header("스테이지와 맵", UiKit.RECON))
	v.add_child(_build_stage_row())
	v.add_child(_build_risk_reward_row())
	v.add_child(_build_route_section())
	v.add_child(UiKit.divider())

	# ── 섹션 3 · 빌드 · 스킬 3계열 + 기본기 + 전체 조작.
	v.add_child(_make_section_header("스킬 단계", Color(0.95, 0.75, 0.45)))
	v.add_child(_build_skill_families())
	v.add_child(_build_baseline_row())
	v.add_child(UiKit.divider())

	# ── 섹션 4 · 토글 + 종료.
	var tg_hb := HBoxContainer.new()
	tg_hb.add_theme_constant_override("separation", 14)
	tg_hb.add_child(_make_row_label("켜고 끄기"))
	var inv_cb := CheckButton.new()
	inv_cb.text = "무적"
	inv_cb.button_pressed = GameState.debug_invincible
	inv_cb.toggled.connect(_on_invincible_toggled)
	tg_hb.add_child(inv_cb)
	var el_cb := CheckButton.new()
	el_cb.text = "모두 정예병으로"
	el_cb.button_pressed = GameState.debug_force_elite
	el_cb.toggled.connect(_on_force_elite_toggled)
	tg_hb.add_child(el_cb)
	var vd_cb := CheckButton.new()
	vd_cb.text = "VEIL의 표시 끄기"
	vd_cb.button_pressed = GameState.veil_degraded
	vd_cb.toggled.connect(_on_veil_degraded_cb)
	tg_hb.add_child(vd_cb)
	v.add_child(tg_hb)
	var exit_btn: Button = _mini_button("연습장 나가기 (첫 화면으로)")
	exit_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	exit_btn.pressed.connect(_on_exit)
	v.add_child(exit_btn)
	# 키보드 내비 · 첫 버튼 포커스(화살표/Tab 이동 · Enter 실행 · 포커스 따라 자동 스크롤).
	if first14 != null:
		UiKit.focus_soon(first14)

func _on_invincible_toggled(on: bool) -> void:
	# 무적은 연습장에서만 효과가 있다(Player.take_hit이 playground_active로 가드) · 일반 모드엔 영향 없음.
	GameState.debug_invincible = on

func _on_force_elite_toggled(on: bool) -> void:
	# 실런은 확률 램프(s9 5%→s12 30%)라 엘리트 전 타입을 못 만날 수 있다(2026-08-11 피드백).
	# 연습장 한정 강제 승격 · 켠 뒤 맵을 다시 진입하면 적용. 재머/둥지 저격수/위장·시선 거짓
	# 제외는 실런과 동일(StageWaves._spawn_enemy 가드). 일반 모드엔 영향 없음(playground_active 가드).
	GameState.debug_force_elite = on

func _close_panel() -> void:
	open = false
	toggle_button.visible = true
	get_tree().paused = false
	if panel != null and is_instance_valid(panel):
		panel.queue_free()
	panel = null

# ─── 행 빌더 ────────────────────────────────────────────────

func _build_stage_row() -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.add_child(_make_row_label("스테이지"))
	for i in GameState.TOTAL_STAGES:
		var b: Button = _mini_button("%d" % (i + 1), GameState.current_stage == i)
		b.pressed.connect(_on_stage_pressed.bind(i))
		hb.add_child(b)
	return hb

# 본편의 방(RouteData.every_place) 전체를 막별로 모아 스크롤 박스에 보인다. 지도에 나오지 않는 지하 승강장도 들어 있다.
# 막 경계는 GameState.ACTS(act_for_stage) 단일 소스에서 파생 · 맵이 늘거나 막이 추가돼도 자동 정렬.
# 라이벌 VEIL 요소(재머/위장/reveal)가 있는 맵은 바이올렛으로 강조 + 툴팁에 상세(사용자: "정돈해서 보여줘").
func _build_route_section() -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	var lbl := _make_row_label("루트")
	lbl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hb.add_child(lbl)
	var sc: ScrollContainer = UiKit.scroll()
	sc.custom_minimum_size = Vector2(0, 260)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	# 막별 버킷 · min_stage가 속한 막으로 분류. min_stage 없는 곳(통신 두절 구역 등)은 따로 모은다.
	var buckets: Array = []
	for _i in GameState.ACTS.size():
		buckets.append([])
	var special: Array = []
	for r in RouteData.every_place():
		var route: Dictionary = r
		var rid_s: String = str(route.get("id", ""))
		if rid_s == "":
			continue
		# 종반 직행 섹션이 전담하는 맵은 일반 목록에서 제외 · 처리 플래그(disposal_choice)나
		# 페이즈 플래그(rival_phase_reached) 세팅 없이 들어가면 실런과 다른 룰로 뜬다(중복+혼란).
		if route.has("disposal") or bool(route.get("story_only", false)) or rid_s == "route_core_recovery":
			continue
		if not route.has("min_stage"):
			special.append(route)
			continue
		var ai: int = GameState.act_for_stage(int(route.get("min_stage", 0)))
		if ai >= 0 and ai < buckets.size():
			buckets[ai].append(route)
		else:
			special.append(route)
	# 각 막 섹션 · 헤더(막 이름 + 스테이지 범위) + 그 막 맵 그리드.
	var acc: int = 0
	for ai in GameState.ACTS.size():
		var adef: Dictionary = GameState.ACTS[ai]
		var s_from: int = acc + 1
		acc += int(adef.get("stages", 0))
		var s_to: int = acc
		var header: String = "막 %d  %s (스테이지 %d~%d)" % [ai + 1, str(adef.get("name", "")), s_from, s_to]
		if not (buckets[ai] as Array).is_empty():
			vb.add_child(_route_act_section(header, buckets[ai]))
	if not special.is_empty():
		vb.add_child(_route_act_section("순서에 없는 맵", special))
	sc.add_child(vb)
	hb.add_child(sc)
	return hb

# 한 막 섹션 · 헤더 라벨 + 그 막에 속한 맵 버튼 그리드(5열).
func _route_act_section(header: String, routes: Array) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.add_child(UiKit.label(header, UiKit.NOTE, UiKit.on_steel(UiKit.SOFT)))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for r in routes:
		var route: Dictionary = r
		var rid: String = str(route.get("id", ""))
		var b: Button = _mini_button(str(route.get("name", rid)), GameState.current_route_id == rid)
		b.custom_minimum_size.x = 138.0
		b.clip_text = true
		# 툴팁 · id·위험/보상·태그(+라이벌 요소). 이름만으론 안 보이는 정보.
		var rival: String = _route_rival_info(rid)
		var tip: String = "%s\nrisk %d, %s" % [rid, int(route.get("risk", 1)), RouteData.reward_type_label(str(route.get("reward_type", "")))]
		if rival != "":
			tip += "\n옛 VEIL이 둔 것: " + rival
			for k in ["font_color", "font_hover_color", "font_focus_color"]:
				b.add_theme_color_override(k, UiKit.RIVAL.lightened(0.2))   # 라이벌 맵 = 보라 강조
		b.tooltip_text = tip
		b.pressed.connect(_on_route_pressed.bind(rid))
		grid.add_child(b)
	col.add_child(grid)
	return col

# 맵에 배치된 라이벌 VEIL 요소를 MapData 레이아웃에서 파생(단일 소스 · 새 배치도 자동 반영).
func _route_rival_info(rid: String) -> String:
	var layout: Dictionary = MapData.get_layout(rid)
	var parts: Array = []
	if _layout_has_jammer(layout):
		parts.append("방해 장치")
	if not (layout.get("deceits", []) as Array).is_empty():
		parts.append("가짜 경비")
	if not (layout.get("feigns", []) as Array).is_empty():
		parts.append("가짜 표시")
	if not (layout.get("deceit_spikes", []) as Array).is_empty():
		parts.append("가짜 가시")
	if rid == "route_lab":
		parts.append("SENTINEL reveal")
	return " / ".join(parts)

func _layout_has_jammer(layout: Dictionary) -> bool:
	if not (layout.get("enemies", {}).get("jammer", []) as Array).is_empty():
		return true
	for w in layout.get("waves", []):
		if not ((w as Dictionary).get("enemies", {}).get("jammer", []) as Array).is_empty():
			return true
	return false

# 위험·보상 한 줄 통합 · 행 수 절감(패널 정리, 사용자 2026-08-17 "깔끔하고 직관적이게").
func _build_risk_reward_row() -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.add_child(_make_row_label("위험도와 보상"))
	for n in [1, 2, 3]:
		var b: Button = _mini_button("위험도 %d" % n, GameState.current_route_risk == n)
		b.pressed.connect(_on_risk_pressed.bind(n))
		hb.add_child(b)
	var gap := Label.new()
	gap.text = "  "
	hb.add_child(gap)
	# 보상 축 개편(2026-08-19): 양 1~3 대신 종류 토글.
	for t in ["xp", "record", "recon"]:
		var b2: Button = _mini_button(RouteData.reward_type_label(t), GameState.current_route_reward_type == t)
		b2.pressed.connect(_on_reward_type_pressed.bind(t))
		hb.add_child(b2)
	return hb

# 스킬 라인 한 줄 · 0/1/2/3 티어 버튼(현재 티어는 disabled로 표시).
func _build_skill_row(line_id: String, label_text: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.add_child(_make_row_label(label_text))
	var cur: int = GameState.get_skill_tier(line_id)
	for n in [0, 1, 2, 3]:
		var b: Button = _mini_button("%d" % n, cur == n)
		b.pressed.connect(_on_skill_set.bind(line_id, n))
		hb.add_child(b)
	return hb

# 스킬을 스킬트리와 동일한 3계열(전투/이동/생존)로 묶어 세 열로 배치한다.
# 8줄 세로 나열이 패널을 화면 밖으로 밀어 "연습장 종료" 버튼이 안 보이던 문제도 함께 해소(사용자 보고).
# 계열 구분·색은 SkillTreeData(FAMILY_*/FAMILY_COLORS) 단일 소스를 참조 · 스킬트리 화면과 일관.
func _build_skill_families() -> HBoxContainer:
	# id → family 매핑(SkillTreeData 단일 소스).
	var fam_of: Dictionary = {}
	for line in SkillTreeData.LINES:
		var ld: Dictionary = line
		fam_of[str(ld.get("id", ""))] = str(ld.get("family", ""))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	for fam in [SkillTreeData.FAMILY_COMBAT, SkillTreeData.FAMILY_MOBILITY, SkillTreeData.FAMILY_SURVIVAL]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		# 계열 헤더 · FAMILY_COLORS 색으로 스킬트리와 동일한 계열 식별.
		var fc: Color = SkillTreeData.FAMILY_COLORS.get(fam, UiKit.TEXT)
		col.add_child(UiKit.label(str(fam), UiKit.NOTE, UiKit.on_steel(fc), 1))
		for line in SKILL_LINES:
			var d: Dictionary = line
			var sid: String = str(d.get("id", ""))
			if str(fam_of.get(sid, "")) == str(fam):
				col.add_child(_build_skill_row(sid, str(d.get("label", ""))))
		cols.add_child(col)
	return cols

# 시야 붕괴(veil_degraded) 토글 · ACT3 진입 경고/붕괴 톤 대사·비네트를 연습장에서 테스트.
func _on_veil_degraded_cb(on: bool) -> void:
	GameState.veil_degraded = on
	_reload()

# 베이스라인(대시, 더블 점프) on/off + 전체 조작 한 줄 통합(패널 정리 2026-08-17).
func _build_baseline_row() -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.add_child(_make_row_label("기본"))
	for entry in [["dash", "대시"], ["double_jump", "더블 점프"]]:
		var bid: String = str(entry[0])
		var has: bool = GameState.has_skill(bid)
		var b: Button = _mini_button("%s %s" % [str(entry[1]), "켜짐" if has else "꺼짐"])
		b.pressed.connect(_on_skill_set.bind(bid, 0 if has else 1))
		hb.add_child(b)
	var gap := Label.new()
	gap.text = "  "
	hb.add_child(gap)
	var b_max: Button = _mini_button("모두 최고 단계로")
	b_max.pressed.connect(_on_skill_all.bind(3))
	hb.add_child(b_max)
	var b_clr: Button = _mini_button("모두 빼기")
	b_clr.pressed.connect(_on_skill_all.bind(0))
	hb.add_child(b_clr)
	return hb

# 섹션 헤더 · 패널을 훑어 읽는 기준선(색 = 섹션 성격).
func _make_section_header(text: String, col: Color) -> Label:
	return UiKit.label(text, UiKit.BODY, UiKit.on_steel(col), 1)

func _mini_button(text: String, now: bool = false) -> Button:
	return UiKit.chip(text, now)

func _make_row_label(text: String) -> Label:
	var l: Label = UiKit.label(text, UiKit.NOTE, UiKit.SOFT)
	l.custom_minimum_size = Vector2(72, 32)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

# ─── 버튼 핸들러 ────────────────────────────────────────────

func _on_stage_pressed(idx: int) -> void:
	GameState.current_stage = idx
	_reload()

func _on_route_pressed(rid: String) -> void:
	GameState.current_route_id = rid
	GameState.current_segment = 0   # 방 체인 · 디버그 점프는 항상 첫 방부터
	GameState.cards_due = 0         # 앞의 방 출구에서 오른 레벨의 카드가 옮겨 간 방의 첫머리에 뜨지 않게 한다
	GameState.held = {}             # 앞의 방에서 맡기거나 끊은 장치를 잊는다. 어느 방이든 처음 온 것처럼 연다
	GameState.taken = []
	GameState.dock_from = ""
	# 맵 선택 시 그 맵의 기본 위험/보상/스테이지로 자동 설정(직관적 테스트 · 사용자 요청).
	# (이후 Risk/Reward/스테이지 행에서 따로 미세조정 가능.)
	for r in RouteData.every_place():
		var route: Dictionary = r
		if route.get("id", "") == rid:
			GameState.current_route_tags = route.get("tags", [])
			GameState.current_route_risk = int(route.get("risk", GameState.current_route_risk))
			GameState.current_route_reward_type = str(route.get("reward_type", GameState.current_route_reward_type))
			GameState.current_stage = int(route.get("min_stage", GameState.current_stage))
			break
	_reload()

func _on_risk_pressed(n: int) -> void:
	GameState.current_route_risk = n
	_reload()

func _on_reward_type_pressed(t: String) -> void:
	GameState.current_route_reward_type = t
	_reload()

# 스킬 티어 직접 지정 · 0이면 해제. hp는 add_skill의 max_hp 즉시효과를 재현.
func _set_skill_tier(id: String, n: int) -> void:
	if n <= 0:
		GameState.skills.erase(id)
	else:
		GameState.skills[id] = n
	if id == "hp":
		# hp: 기본 max 3 + min(tier,2). T3는 max 변화 없음.
		GameState.player_max_hp = 3 + min(n, 2)
		GameState.player_hp = GameState.player_max_hp

func _on_skill_set(id: String, n: int) -> void:
	_set_skill_tier(id, n)
	_reload()

func _on_skill_all(n: int) -> void:
	for line in SKILL_LINES:
		_set_skill_tier(str((line as Dictionary).get("id", "")), n)
	# 베이스라인은 MAX=켜짐, 해제=꺼짐
	_set_skill_tier("dash", 1 if n > 0 else 0)
	_set_skill_tier("double_jump", 1 if n > 0 else 0)
	_reload()

func _on_tunnel_proto() -> void:
	# 14-2 코어 대면 터널 프로토(rival_veil_concept §7.1) · 손맛 검증용 진입.
	# 플래그 누수 차단: 터널의 모든 퇴장 경로는 Title(reset)로 가지만, 여기서도 미리 끈다.
	GameState.playground_active = false
	SceneRouter.go(get_tree(), SceneRouter.CORE_TUNNEL)

# 엔딩 에필로그 직행 · 처리 플래그 + s14 + 해당 탈출 맵. 원형(스토리)은 disposal 없이 뜬다.
func _on_ending_escape(rid: String, disposal: String) -> void:
	GameState.disposal_choice = disposal
	GameState.current_route_id = rid
	GameState.current_segment = 0
	GameState.current_stage = 14
	for r in RouteData.ALL_ROUTES:
		var route: Dictionary = r
		if str(route.get("id", "")) == rid:
			GameState.current_route_tags = route.get("tags", [])
			GameState.current_route_risk = int(route.get("risk", GameState.current_route_risk))
			GameState.current_route_reward_type = str(route.get("reward_type", GameState.current_route_reward_type))
			break
	_reload()

# 14-1 최종 보스전의 단계로 곧장 간다. 방의 대본(scripts/final/FinalStage.gd)이 rival_phase_reached 를 읽어 그 단계부터 연다.
func _on_ch14_phase(phase: int) -> void:
	GameState.current_route_id = "route_core_recovery"
	GameState.current_segment = 0
	GameState.current_stage = 13
	GameState.current_route_risk = 3
	GameState.current_route_reward_type = "xp"
	GameState.current_route_tags = ["전투"]
	GameState.rival_phase_reached = phase
	GameState.rival_locks_broken = mini(phase, 2)
	GameState.leave_hall()                   # 단추로 다시 열 때마다 처음 온 것처럼 인사와 이야기의 말까지 본다
	GameState.said_this_run = []
	_reload()

# 14-2 실런 비트(목격→리드아웃→고백→처리 선택) 테스트 · 선택 후 탈출 브리핑으로 이어지니
# 확인이 끝나면 일시정지 → 처음으로로 빠져나오면 된다(Title reset이 플래그를 정리).
func _on_tunnel_live() -> void:
	GameState.playground_active = false
	# 디버그 파생 런 표시(감사 A-9) · 이후 흐름(처리 선택→탈출→엔딩)이 실런과 같지만,
	# run.cfg 저장/삭제·완주 카운트·스냅샷 승격은 막는다. reset()이 끈다.
	GameState.debug_preview_run = true
	GameState.core_tunnel_live = true
	# 실런 흐름에선 14-1 클리어의 on_stage_clear가 13→14로 올려둔 뒤 터널로 온다. 여기서
	# 안 맞추면 처리 선택 후 브리핑이 stage 13 풀(=14-1)로 되돌아가 보스를 다시 하게 된다
	# (사용자 재현 2026-08-14). 탈출(s14) 풀로 이어지도록 스테이지를 실런과 동일하게 세팅.
	GameState.current_stage = 14
	GameState.rival_phase_reached = 0
	SceneRouter.go(get_tree(), SceneRouter.CORE_TUNNEL)

func _on_exit() -> void:
	GameState.playground_active = false
	GameState.reset()
	# SceneRouter.go = paused 해제 보장(패널 열림 = paused 상태에서 눌릴 수 있음).
	SceneRouter.go(get_tree(), SceneRouter.TITLE)

func _reload() -> void:
	# Stage scene을 다시 로드 · _ready에서 새 GameState 값으로 빌드.
	# playground_active가 true이므로 패널도 다시 부착됨.
	# 멈춘 것을 푸는 일과 방 그림을 기다리는 일은 SceneRouter.go 가 한다.
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
