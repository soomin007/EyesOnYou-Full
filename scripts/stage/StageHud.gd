class_name StageHud
extends StageModule
# 화면 위 정보: 스테이지와 맵 이름, 체력 하트, 경험치, VEIL 신뢰도, 보유 스킬, 점수, 쿨다운 게이지, 조작 안내.
# _build_hud 는 맵을 세울 때 한 번(Stage._ready, ??? 방은 StageHiddenArchive), _refresh_hud 는 Stage._process 가 매 프레임 부른다.
# 값은 매번 GameState 와 요원에게서 새로 읽는다. 여기에 따로 쌓아 두는 상태는 없다.

var canvas: CanvasLayer
var hp_label: Label
var hp_hearts: Control = null   # HP 하트 줄(채움·빈·잠금 통합 드로우) · hp_label 바로 오른쪽

# HP 하트 줄 · 채움/빈/잠금 하트를 전부 같은 윤곽·크기로 그린다.
# 4차 피드백 "잠금 하트만 모양·크기가 달라 이상함" → ♥ 글리프 표기를 폐지하고 한 드로우로 통일.
# 잠금 컷씬 쇼케이스도 같은 클래스를 draw_scale만 키워 재사용(하트 실물이 화면 기준으로 일치).
class HeartRow extends Control:
	const LOCK_COL: Color = Color(0.72, 0.42, 1.0)
	const FULL_COL: Color = Color(0.93, 0.93, 0.96)
	const EMPTY_COL: Color = Color(0.60, 0.64, 0.70, 0.95)
	const BASE_STEP: float = 32.0
	const BASE_SCALE: float = 0.82
	var hp: int = 0
	var max_hp: int = 0
	var locks: int = 0
	var draw_scale: float = BASE_SCALE
	var pulse_locks: bool = false   # 잠금 컷씬 쇼케이스 · 잠긴 하트가 맥동(새로 뺏긴 칸 지시)
	var _pulse_t: float = 0.0
	func set_state(p_hp: int, p_max: int, p_locks: int) -> void:
		hp = maxi(0, p_hp)
		max_hp = maxi(0, p_max)
		locks = maxi(0, p_locks)
		var k: float = draw_scale / BASE_SCALE
		custom_minimum_size = Vector2(BASE_STEP * k * float(max_hp + locks), 30.0 * k)
		queue_redraw()
	func _process(delta: float) -> void:
		if pulse_locks:
			_pulse_t += delta
			queue_redraw()
	static func heart_points(c: Vector2, s: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 41:
			var t: float = TAU * float(k) / 40.0
			var hx: float = 16.0 * pow(sin(t), 3.0)
			var hy: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
			# 수학 하트 곡선은 아래 꼬리(+17)가 로브(-11)의 1.5배로 길고 뾰족하다 · 아래쪽만
			# tanh 소프트 클램프로 압축해 짧고 둥근 게임 하트로(갤러리 지적 2026-08-25).
			if hy > 0.0:
				hy = 11.5 * tanh(hy / 11.5)
			pts.append(c + Vector2(hx, hy) * s)
		return pts
	func _draw() -> void:
		var k: float = draw_scale / BASE_SCALE
		var step: float = BASE_STEP * k
		var cy: float = size.y * 0.5
		for i in max_hp + locks:
			var c := Vector2(step * (float(i) + 0.5), cy)
			var pts := heart_points(c, draw_scale)
			if i < max_hp:
				draw_polyline(pts, Color(0, 0, 0, 0.7), 4.5 * k, true)   # 검정 테두리(밝은 배경 가독)
				if i < hp:
					draw_colored_polygon(pts, FULL_COL)
				else:
					draw_polyline(pts, EMPTY_COL, 2.2 * k, true)
				continue
			# 잠금 하트 · 같은 윤곽, 보라 선 + 자물쇠(밝은 몸통·굵은 고리·어두운 열쇠 구멍).
			var lock_col: Color = LOCK_COL
			if pulse_locks:
				lock_col.a = 0.62 + 0.38 * (0.5 + 0.5 * sin(_pulse_t * 5.2))
			draw_polyline(pts, Color(0, 0, 0, 0.7), 4.5 * k, true)
			draw_polyline(pts, lock_col, 2.2 * k, true)
			var lc := c + Vector2(0.0, 0.5 * k)
			var bright := Color(0.88, 0.76, 1.0, lock_col.a)
			var dark := Color(0.12, 0.06, 0.20)
			draw_arc(lc + Vector2(0.0, -4.2 * k), 4.2 * k, PI, TAU, 14, bright, 2.6 * k, true)   # 고리
			draw_rect(Rect2(lc + Vector2(-5.6, -4.2) * k, Vector2(11.2, 9.0) * k), bright, true)   # 몸통
			draw_circle(lc + Vector2(0.0, -1.2 * k), 1.8 * k, dark)                          # 열쇠 구멍
			draw_rect(Rect2(lc + Vector2(-0.9, -1.2) * k, Vector2(1.8, 4.2) * k), dark, true)  # 구멍 홈
var xp_label: Label
var xp_bar: ProgressBar   # 레벨업 EXP 진행 바 (피드백: 텍스트보다 바가 한눈에)
var stage_label: Label
var map_label: Label   # 현재 맵(루트) 이름 · HUD 상단
var trust_label: Label # VEIL 신뢰도 게이지 · HUD 상단
var skill_label: Label
var score_label: Label # 점수 · 우상단 VEIL 눈 아래(점수 보상이 인게임에 안 보인다는 피드백, 2026-08-11)

# 쿨다운 UI · 사격/대시/스킬/방어막 게이지
var cd_attack_slot: Control
var cd_dash_slot: Control
var cd_skill_slot: Control
var cd_barrier_slot: Control  # 에너지 방어막 · 충전 progress(헥스 + 남은 초), 완료 시 청록 가득
var cd_shield_slot: Control   # 비상 부활 · T3 재충전 카운트다운(없으면 ✓), 미보유 시 숨김
const CD_BAR_WIDTH: float = 90.0
# 초단위 쿨(사격 연사·대시)은 짧은 바 · 긴 타이머(스킬·방어막·부활)와 같은 길이면 과장돼 보인다
# (사용자: "굳이 이렇게 길게 똑같이?" 2026-08-11). 길이 자체가 쿨 체급을 말하게.
const CD_BAR_WIDTH_SHORT: float = 44.0

func _reset_hp_label_color() -> void:
	if hp_label != null and is_instance_valid(hp_label):
		hp_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))

func _build_hud() -> void:
	canvas = CanvasLayer.new()
	host.add_child(canvas)
	var top := MarginContainer.new()
	top.add_theme_constant_override("margin_left", 24)
	top.add_theme_constant_override("margin_top", 16)
	top.add_theme_constant_override("margin_right", 24)
	top.add_theme_constant_override("margin_bottom", 16)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	canvas.add_child(top)
	# 두 줄 · 1행: STAGE/맵/HP/XP/VEIL. 2행: SKILL(아래로 분리).
	var top_v := VBoxContainer.new()
	top_v.add_theme_constant_override("separation", 4)
	top.add_child(top_v)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 28)
	top_v.add_child(hb)
	# EXP 진행 바 · 라벨 행과 스킬 행 사이 얇은 줄. 한눈에 레벨업까지 얼마 남았는지(피드백).
	var hb_xp := HBoxContainer.new()
	top_v.add_child(hb_xp)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(224.0, 8.0)
	xp_bar.show_percentage = false
	xp_bar.max_value = float(GameState.xp_to_next())
	var _xp_bg := StyleBoxFlat.new()
	_xp_bg.bg_color = Color(0.10, 0.12, 0.16, 0.85)
	_xp_bg.set_corner_radius_all(3)
	_xp_bg.set_border_width_all(1)
	_xp_bg.border_color = Color(0.0, 0.0, 0.0, 0.6)
	var _xp_fg := StyleBoxFlat.new()
	_xp_fg.bg_color = Color(0.45, 0.78, 1.0)
	_xp_fg.set_corner_radius_all(3)
	xp_bar.add_theme_stylebox_override("background", _xp_bg)
	xp_bar.add_theme_stylebox_override("fill", _xp_fg)
	hb_xp.add_child(xp_bar)
	var hb2 := HBoxContainer.new()
	hb2.add_theme_constant_override("separation", 12)
	top_v.add_child(hb2)
	hp_label = Label.new()
	xp_label = Label.new()
	stage_label = Label.new()
	map_label = Label.new()
	trust_label = Label.new()
	skill_label = Label.new()
	# HUD 전체 확대(3차 피드백 "좌상단 텍스트·우상단 베일 표식·점수 다 너무 작다") · 18→22.
	for l in [stage_label, map_label, hp_label, xp_label, trust_label]:
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
		# 검정 아웃라인 · 밝은 플랫폼 위에서도 또렷하게(가독성/선명도).
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		l.add_theme_constant_override("outline_size", 4)
	hb.add_child(stage_label)
	hb.add_child(map_label)
	# HP 라벨 + 하트 줄을 한 묶음으로 · 채움·빈·잠금 하트가 전부 HeartRow 한 드로우라
	# 모양·크기가 항상 같다(4차 피드백: 잠금 하트만 달라 보이는 문제의 근본 해소).
	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)
	hb.add_child(hp_row)
	hp_row.add_child(hp_label)
	hp_hearts = HeartRow.new()
	hp_row.add_child(hp_hearts)
	hb.add_child(xp_label)
	hb.add_child(trust_label)
	skill_label.add_theme_font_size_override("font_size", 17)
	skill_label.add_theme_color_override("font_color", Color(0.65, 0.72, 0.82))
	skill_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	skill_label.add_theme_constant_override("outline_size", 3)
	hb2.add_child(skill_label)
	_refresh_hud()
	host.rival_marks._maybe_rival_lock_beat()

	# 상시 VEIL 눈 · 게임 내내 우상단에 "VEIL이 함께 본다"를 띄운다(튜토리얼 눈과 동일, 더 작게).
	# 시야 붕괴(veil_degraded) 시 BriefingVisual이 알아서 글리치(드롭아웃·지터·흐려짐).
	var eye := Control.new()
	eye.set_script(load("res://scripts/BriefingVisual.gd"))
	# 우상단 앵커 · 어떤 화면비/해상도에서도 우측 위 모서리에 고정 (offset은 우측 기준 음수).
	eye.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	eye.size = Vector2(72.0, 72.0)
	eye.position = Vector2(-72.0 - 18.0, 14.0)
	eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(eye)
	var eye_cap := Label.new()
	eye_cap.text = "VEIL"
	eye_cap.add_theme_font_size_override("font_size", 13)
	eye_cap.add_theme_color_override("font_color", Color(0.46, 0.86, 1.0, 0.8))
	eye_cap.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	eye_cap.add_theme_constant_override("outline_size", 3)
	eye_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eye_cap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	eye_cap.size = Vector2(72.0, 18.0)
	eye_cap.position = Vector2(-72.0 - 18.0, 90.0)
	canvas.add_child(eye_cap)
	# 점수 · VEIL 눈 아래 상시 표시. 스테이지 클리어 가산·만렙 오버플로 '전술 기록'이 어디에도
	# 안 보여 빈 보상으로 읽히던 문제(2026-08-11 피드백).
	score_label = Label.new()
	score_label.add_theme_font_size_override("font_size", 16)
	score_label.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88, 0.9))
	score_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	score_label.add_theme_constant_override("outline_size", 3)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	score_label.size = Vector2(128.0, 18.0)
	score_label.position = Vector2(-118.0, 112.0)
	canvas.add_child(score_label)

	var bottom := MarginContainer.new()
	bottom.add_theme_constant_override("margin_left", 24)
	bottom.add_theme_constant_override("margin_bottom", 16)
	bottom.add_theme_constant_override("margin_right", 24)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	# anchor가 화면 하단(top=1.0)에 붙은 상태에서 콘텐츠가 위로 확장되도록 grow를 BEGIN으로.
	# (기본 END면 콘텐츠가 화면 아래로 빠져 게이지가 안 보임.)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	canvas.add_child(bottom)
	var bottom_v := VBoxContainer.new()
	bottom_v.add_theme_constant_override("separation", 8)
	bottom.add_child(bottom_v)

	# 쿨다운 게이지 행
	var cd_row := HBoxContainer.new()
	cd_row.add_theme_constant_override("separation", 18)
	bottom_v.add_child(cd_row)
	# 액센트 = 각 동작의 인게임 색(2026-08-11 "특성에 맞게"): 사격=탄환 노랑, 대시=잔상 시안.
	cd_attack_slot = _make_cd_slot("사격", CD_BAR_WIDTH_SHORT, Color(1.0, 0.90, 0.45))
	cd_dash_slot = _make_cd_slot("대시", CD_BAR_WIDTH_SHORT, Color(0.55, 0.90, 1.0))
	cd_skill_slot = _make_cd_slot("스킬")
	cd_barrier_slot = _make_barrier_slot()
	# 스킬 슬롯에만 충전 점 추가 · explosive T3에서 2개 보유 가능.
	# 항상 점 2개 생성하고 색으로 활성/비활성/(미사용) 구분.
	var charges_row := HBoxContainer.new()
	charges_row.name = "ChargesRow"
	charges_row.add_theme_constant_override("separation", 4)
	for i in 2:
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(8, 8)
		dot.size = Vector2(8, 8)
		dot.color = Color(0.20, 0.22, 0.26, 0.4)
		charges_row.add_child(dot)
	cd_skill_slot.add_child(charges_row)
	cd_shield_slot = _make_cd_slot("부활")
	cd_row.add_child(cd_attack_slot)
	cd_row.add_child(cd_dash_slot)
	cd_row.add_child(cd_skill_slot)
	cd_row.add_child(cd_barrier_slot)
	cd_row.add_child(cd_shield_slot)

	var keys := Label.new()
	keys.name = "KeysHint"
	keys.text = _keys_hint_text()
	keys.add_theme_font_size_override("font_size", 13)
	keys.add_theme_color_override("font_color", Color(0.55, 0.55, 0.6))
	keys.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	keys.add_theme_constant_override("outline_size", 3)
	bottom_v.add_child(keys)
	GameState.input_kind_changed.connect(func(_k: String) -> void:
		if is_instance_valid(keys):
			keys.text = _keys_hint_text())

func _keys_hint_text() -> String:
	return GameState.controls_hint_line()

func _make_cd_slot(label_text: String, bar_width: float = CD_BAR_WIDTH, accent: Color = Color(0.55, 0.95, 0.65)) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	# 슬롯 고유 액센트 · 준비 상태 색이자 게이지 정체성(쿨다운 중엔 같은 색을 어둡게).
	v.set_meta("accent", accent)
	var l := Label.new()
	l.text = label_text
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color(0.62, 0.7, 0.82))
	v.add_child(l)
	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.14, 0.16, 0.20)
	bar_bg.custom_minimum_size = Vector2(bar_width, 6)
	bar_bg.size = Vector2(bar_width, 6)
	var bar_fill := ColorRect.new()
	bar_fill.name = "Fill"
	bar_fill.color = accent
	bar_fill.position = Vector2.ZERO
	bar_fill.size = Vector2(bar_width, 6)
	bar_bg.add_child(bar_fill)
	v.add_child(bar_bg)
	return v

func _update_cd_slot(slot: Control, remaining: float, max_cd: float) -> void:
	if slot == null or not is_instance_valid(slot):
		return
	var bar_bg := slot.get_child(1) as ColorRect
	if bar_bg == null:
		return
	var fill := bar_bg.get_node_or_null("Fill") as ColorRect
	if fill == null:
		return
	var ratio: float = 1.0
	if max_cd > 0.0:
		ratio = 1.0 - clamp(remaining / max_cd, 0.0, 1.0)
	# 슬롯마다 바 길이가 다르다(짧은 쿨=짧은 바) · 상수 대신 실제 배경 폭 기준.
	fill.size.x = bar_bg.size.x * ratio
	var accent: Color = slot.get_meta("accent", Color(0.55, 0.95, 0.65))
	if ratio >= 1.0:
		fill.color = accent                       # 준비 · 고유색 밝게
	else:
		fill.color = accent.darkened(0.45)        # 쿨다운 중 · 같은 색 어둡게(정체성 유지)

func _refresh_hud() -> void:
	# 하트 = 실효 최대(잠금 반영) + 잠긴 칸 = 바로 옆 자물쇠 걸린 보라 하트(빼앗김은 사라지지 않고 보인다).
	hp_label.text = "HP"
	if hp_hearts != null and is_instance_valid(hp_hearts):
		hp_hearts.call("set_state", GameState.player_hp, GameState.effective_max_hp(), GameState.rival_locks_active())
	xp_label.text = "LV %d   XP %d/%d" % [GameState.player_level, GameState.player_xp, GameState.xp_to_next()]
	if score_label != null and is_instance_valid(score_label):
		score_label.text = "SCORE %d" % GameState.score
	if xp_bar != null and is_instance_valid(xp_bar):
		xp_bar.max_value = float(GameState.xp_to_next())
		xp_bar.value = float(GameState.player_xp)
	var marks: Array = []
	if GameState.is_high_risk():
		marks.append("[고위험]")
	var marker: String = ("  " + " ".join(marks)) if marks.size() > 0 else ""
	# 표시용 총계 · 막1~3 동안 막4/5 확장을 숨긴다(노드맵 반전 공개와 동일 소스).
	stage_label.text = "STAGE %d/%d%s" % [GameState.current_stage + 1, GameState.displayed_total_stages(), marker]
	# 맵 이름 · RouteData에서 lookup. 튜토리얼/플레이그라운드 등 route_id 없으면 빈 문자열.
	var route_name: String = ""
	for r in RouteData.ALL_ROUTES:
		var route: Dictionary = r
		if route.get("id", "") == GameState.current_route_id:
			route_name = str(route.get("name", ""))
			break
	if map_label != null:
		map_label.text = (" ·  " + route_name) if route_name != "" else ""
	# VEIL 신뢰 · 5점 게이지, 0에서 차오름(재설계 §3.1). 색은 차가움→따뜻함.
	if trust_label != null:
		trust_label.text = "VEIL " + GameState.veil_trust_gauge_dots()
		trust_label.add_theme_color_override("font_color", GameState.veil_tone_color())
	var names: Array = []
	for sid in GameState.skills:
		# 대시·이중점프(베이스라인)는 기본 조작 · 스킬 보유 목록에서 제외(2026-08-11 피드백:
		# 시작부터 항상 떠 있어 "스킬로 넣었나" 혼란. 트리 화면의 "(기본)" 표기는 유지).
		if SkillTreeData.BASELINE.has(str(sid)):
			continue
		var tier: int = int(GameState.skills[sid])
		var skill: Dictionary = SkillSystem.find_by_id(str(sid), tier)
		var display: String = str(skill.get("name", sid))
		if tier > 1:
			display += " T%d" % tier
		names.append(display)
	if names.size() > 0:
		skill_label.text = "SKILL  " + ", ".join(names)
	else:
		skill_label.text = "SKILL"
	# 쿨다운 게이지 갱신
	if host.player != null and is_instance_valid(host.player):
		# 티어에 따라 실제 max 쿨다운이 달라지므로 player의 helper를 통해 조회.
		_update_cd_slot(cd_attack_slot, float(host.player.get("attack_cd")), host.player.get_attack_cd_max())
		_update_cd_slot(cd_dash_slot, float(host.player.get("dash_cd")), host.player.get_dash_cd_max())
		_update_cd_slot(cd_skill_slot, float(host.player.get("skill_cd")), host.player.get_skill_cd_max())
		# 보유 스킬에 따라 슬롯 가시성
		if cd_dash_slot != null:
			cd_dash_slot.visible = GameState.has_skill("dash")
		if cd_skill_slot != null:
			cd_skill_slot.visible = GameState.has_skill("explosive")
			_update_skill_charges()
		if cd_barrier_slot != null:
			cd_barrier_slot.visible = GameState.has_skill("barrier")
			if cd_barrier_slot.visible:
				_update_barrier_slot()
		if cd_shield_slot != null:
			cd_shield_slot.visible = GameState.has_skill("shield")
			if cd_shield_slot.visible:
				_update_shield_slot()

# 방어막 슬롯 · 일반 cd_slot과 달리 헥스 셀 8개로 표시 (에너지 방어막 패턴).
# 충전이 진행되면 셀이 좌→우로 청록빛으로 차오름. ready 상태에서는 전체 셀 밝게 + 펄스.
const BARRIER_HEX_COUNT: int = 8

func _make_barrier_slot() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var l := Label.new()
	l.text = "방어막"
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	v.add_child(l)
	var holder := Control.new()
	holder.name = "HexHolder"
	holder.custom_minimum_size = Vector2(CD_BAR_WIDTH, 14)
	holder.size = Vector2(CD_BAR_WIDTH, 14)
	v.add_child(holder)
	# CD_BAR_WIDTH(90) 안에 헥스 8개 + 간격 2px씩.
	var gap: float = 2.0
	var cell_w: float = (CD_BAR_WIDTH - gap * float(BARRIER_HEX_COUNT - 1)) / float(BARRIER_HEX_COUNT)
	for i in BARRIER_HEX_COUNT:
		var hex := Polygon2D.new()
		hex.name = "Hex%d" % i
		var cx: float = float(i) * (cell_w + gap) + cell_w * 0.5
		var cy: float = 7.0
		var hw: float = cell_w * 0.5
		var hh: float = 5.0
		# 가로 평평 헥스 (좌/우 점이 뾰족, 위/아래 평면)
		hex.polygon = PackedVector2Array([
			Vector2(cx - hw * 0.5, cy - hh),
			Vector2(cx + hw * 0.5, cy - hh),
			Vector2(cx + hw,       cy),
			Vector2(cx + hw * 0.5, cy + hh),
			Vector2(cx - hw * 0.5, cy + hh),
			Vector2(cx - hw,       cy),
		])
		hex.color = Color(0.12, 0.18, 0.24, 0.85)
		holder.add_child(hex)
	return v

func _update_barrier_slot() -> void:
	if cd_barrier_slot == null or host.player == null or not is_instance_valid(host.player):
		return
	var holder := cd_barrier_slot.get_node_or_null("HexHolder") as Control
	if holder == null:
		return
	var ready: bool = bool(host.player.get("barrier_ready"))
	var ratio: float
	var remaining: float = 0.0
	if ready:
		ratio = 1.0
	else:
		var charge_t: float = float(host.player.get("barrier_charge_t"))
		var tier: int = GameState.get_skill_tier("barrier")
		var charge_max: float = 6.0 if tier >= 2 else 10.0  # Player.BARRIER_CHARGE_T1/T2
		ratio = clamp(charge_t / charge_max, 0.0, 1.0)
		remaining = maxf(0.0, charge_max - charge_t)
	# 라벨에 실제 남은 초 표시(헥스 칸 수가 직관적이지 않다는 피드백) · "방어막  6s" / "방어막  준비".
	var blbl := cd_barrier_slot.get_child(0) as Label
	if blbl != null:
		blbl.text = "방어막  준비" if ready else "방어막  %ds" % int(ceil(remaining))
	var filled: int = int(round(ratio * float(BARRIER_HEX_COUNT)))
	var ready_color: Color = Color(0.55, 0.95, 1.0, 0.95)
	var charging_color: Color = Color(0.35, 0.70, 0.95, 0.90)
	var empty_color: Color = Color(0.10, 0.16, 0.22, 0.85)
	for i in BARRIER_HEX_COUNT:
		var hex := holder.get_node_or_null("Hex%d" % i) as Polygon2D
		if hex == null:
			continue
		if i < filled:
			hex.color = ready_color if ready else charging_color
		else:
			hex.color = empty_color
	if ready:
		var pulse: float = 0.80 + sin(float(Time.get_ticks_msec()) / 200.0) * 0.20
		holder.modulate.a = pulse
	else:
		holder.modulate.a = 1.0

# 비상 부활 슬롯 · 일반 cd_slot(fill 바) 재사용. 부활 가능하면 "부활  ✓"(가득/초록),
# T3 재충전 중이면 남은 초 카운트다운("부활  12s")으로 진행 바 채워짐. (T1/T2는 1회용이라
# 사용 후 skills에서 erase → 슬롯 자체가 숨겨진다.)
func _update_shield_slot() -> void:
	if cd_shield_slot == null or host.player == null or not is_instance_valid(host.player):
		return
	var lbl := cd_shield_slot.get_child(0) as Label
	var bar_bg := cd_shield_slot.get_child(1) as ColorRect
	if bar_bg == null:
		return
	var fill := bar_bg.get_node_or_null("Fill") as ColorRect
	if fill == null:
		return
	var spent: bool = bool(host.player.get("shield_spent"))
	if spent:
		var remaining: float = maxf(0.0, float(host.player.get("shield_recharge_t")))
		var ratio: float = 1.0 - clamp(remaining / 30.0, 0.0, 1.0)  # Player.SHIELD_RECHARGE_TIME
		fill.size.x = CD_BAR_WIDTH * ratio
		fill.color = Color(0.55, 0.78, 0.95)  # 재충전 중
		if lbl != null:
			lbl.text = "부활  %ds" % int(ceil(remaining))
	else:
		fill.size.x = CD_BAR_WIDTH
		fill.color = Color(0.55, 0.95, 0.65)  # 준비
		if lbl != null:
			lbl.text = "부활  준비"

# 스킬 충전 점 갱신 · explosive T3에서 2개 보유. 색으로 활성/비활성/(미사용) 구분.
func _update_skill_charges() -> void:
	if cd_skill_slot == null or host.player == null or not is_instance_valid(host.player):
		return
	var charges_row := cd_skill_slot.get_node_or_null("ChargesRow") as HBoxContainer
	if charges_row == null:
		return
	var cur: int = int(host.player.get("skill_charges"))
	var max_c: int = int(host.player.get("skill_max_charges"))
	for i in charges_row.get_child_count():
		var dot := charges_row.get_child(i) as ColorRect
		if dot == null:
			continue
		if i >= max_c:
			# T1/T2 · 두번째 점은 미사용(회색 옅게)
			dot.color = Color(0.15, 0.16, 0.20, 0.35)
		elif i < cur:
			# 활성 충전
			dot.color = Color(0.95, 0.65, 0.30)
		else:
			# 충전 중(비활성)
			dot.color = Color(0.30, 0.32, 0.36)
