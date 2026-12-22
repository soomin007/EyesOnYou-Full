class_name StoryDialogue
extends CanvasLayer

# 컷씬 대사 오버레이(2026-08-23 사용자: "스토리용 대사·보스전 오프닝은 온전히 그 대사에만
# 집중할 환경을 만들라") · 세계를 일시정지하고 대사를 한 줄씩 보여준다.
#  - 대상: 구조/스토리 발화 비트(막3 reveal · 회선 잠금 · 14-1 페이즈 오프닝/자백/격파).
#    전투 중 위협 콜아웃·조언·route_lines는 기존 자막 유지(눈앞의 것이 지시 대상이라 겹침이 정상).
#  - 조작: 스페이스/클릭/탭 = 줄 완성 → 다음 줄. ESC = 전체 건너뛰기. 아무 키나 길게(0.55s)도
#    전체 건너뛰기(터치·패드 대응). 진입 직후 0.3s는 잔여 입력 무시(문서 오버레이와 동형 가드).
#  - 일시정지 자립 관리: 열 때 pause, 닫을 때 복원(+ _exit_tree 안전판 · ArcturusDocumentOverlay 패턴).
#  - 시각: 어둡게 깔린 정지 화면 + 레터박스(표준 컷씬 문법) + 기존 자막 pill 문법(화자 색 동일)을
#    큰 폰트로. 게임 세계가 배경 무대로 얼어 있는 채 대사만 진행된다.

signal finished

const TYPE_SEC_PER_CHAR: float = 0.016   # StageSubtitles._subtitle_type_time과 같은 속도(2026-08-25 가속 개편)
const HOLD_SKIP_SEC: float = 0.55
const ENTER_LOCKOUT: float = 0.3

# 화자 초상(하데스식 액자 · 2026-08-23 사용자 제공 아트) · 아트가 어두운 배경까지 한 장이라
# 투명화 대신 프레임에 담는다(글리치판은 배경과 본체 분리 불가 · 사용자 후처리 지침).
# 라이벌은 정체 공개 전(첫 격파 전 + P3 도달 전)엔 글리치 은닉판.
const PORTRAIT_VEIL: String = "res://assets/portraits/veil.webp"
const PORTRAIT_RIVAL_HIDDEN: String = "res://assets/portraits/rival_hidden.webp"
const PORTRAIT_RIVAL_EYE: String = "res://assets/portraits/rival_eye.webp"

# 줄 서식: {who: "rival"/"veil", text: String, portrait?: "hidden"}
#  - portrait "hidden": 라이벌 공개 게이트를 무시하고 은닉판 강제 · 실체가 그 자리에 없는
#    무전 목소리 비트(막4/5 잠금)용. 다회차 런에서 거대 눈이 뜨던 문제(4차 피드백)도 막는다.
var _lines: Array = []

# 쇼케이스 · 대사가 가리키는 실물(예: 잠금 하트 줄)을 컷씬 화면 상단 중앙에 띄운다.
# HUD가 레터박스·딤에 가려 지시 대상이 화면에 없어지는 문제(4차 피드백)의 해소 장치.
# add_child 전에 세팅한다. 컷씬이 소유(종료 페이드·해제 포함).
var showcase: Control = null
var _idx: int = -1
var _typing: bool = false
var _type_t: float = 0.0
var _msg_label: Label = null
var _pill: PanelContainer = null
var _row: Control = null   # 초상 + 대사 패널 한 줄(하데스 구도 · 줄마다 재구성)
var _dots: Label = null
var _dim: ColorRect = null
var _bar_top: ColorRect = null
var _bar_bot: ColorRect = null
var _hint: Label = null
var _holder: Control = null
var _hold_t: float = 0.0
var _lockout_t: float = ENTER_LOCKOUT
var _done: bool = false
var _prev_paused: bool = false

# 초상 경계 월경 글리치(2026-08-25 사용자 안) · 초상을 대사 판 위로 올리고, 패널 윗변을
# 넘어온 부분을 셰이더가 잇는다. 상시 저강도 + 줄 시작 버스트 엔벨로프를 _process가 구동.
const PORTRAIT_GLITCH: Shader = preload("res://assets/shaders/portrait_glitch.gdshader")
var _portrait_mat: ShaderMaterial = null
var _glitch_tick_t: float = 0.0
var _glitch_burst: float = 0.0

static var active: StoryDialogue = null

# 패널 장식 · 이중 프레임(바깥 어두운 헤어라인) + 오른쪽 모서리 ㄱ자 브래킷 + 왼쪽 아래 틱 +
# 윗 레일 눈금·접점 노드(전술 콘솔 문법). 왼쪽 위 모서리는 초상이 덮으므로 비운다.
# 서식 리뉴얼 2차(5차 피드백 "여전히 너무 밋밋").
class _PanelTrim extends Control:
	var col: Color = Color.WHITE
	var rail_from_x: float = 0.0   # 레일 눈금 시작 x(트림 로컬) · 초상 오른쪽부터. 0이면 생략.
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var arm: float = 16.0
		var th: float = 2.0
		# 이중 프레임 · 판 바깥 한 겹의 어두운 창틀 라인.
		draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0), Color(col.r, col.g, col.b, 0.22), false, 1.0)
		# 오른쪽 모서리 브래킷.
		draw_rect(Rect2(w - arm, 0.0, arm, th), col, true)
		draw_rect(Rect2(w - th, 0.0, th, arm), col, true)
		draw_rect(Rect2(w - arm, h - th, arm, th), col, true)
		draw_rect(Rect2(w - th, h - arm, th, arm), col, true)
		# 왼쪽 아래 틱 · 초상에 안 덮이는 쪽 최소 마감(비대칭이 초상 자리를 설명한다).
		draw_rect(Rect2(0.0, h - th, arm, th), col, true)
		draw_rect(Rect2(0.0, h - arm, th, arm), col, true)
		# 윗 레일 · 접점 노드(밝은 점) + 96px 간격 짧은 눈금(전술 눈금자).
		if rail_from_x > 0.0:
			draw_rect(Rect2(rail_from_x - 2.0, 3.0, 5.0, 8.0), col, true)
			var tx: float = rail_from_x + 96.0
			while tx < w - 20.0:
				draw_rect(Rect2(tx, 5.0, 1.0, 5.0), Color(col.r, col.g, col.b, 0.55), true)
				tx += 96.0

func open(lines: Array) -> void:
	_lines = lines.duplicate()

func append_lines(lines: Array) -> void:
	for ln in lines:
		_lines.append(ln)
	_refresh_dots()

func _ready() -> void:
	layer = 47
	process_mode = Node.PROCESS_MODE_ALWAYS
	active = self
	_prev_paused = get_tree().paused
	get_tree().paused = true
	# 어둡게 · 정지된 게임 화면이 무대 배경으로 남는다(완전 암전 아님).
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.0)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	var dtw := _dim.create_tween()
	dtw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	dtw.tween_property(_dim, "color:a", 0.5, 0.22)
	# 레터박스 · 위/아래 바가 화면 밖에서 밀려 들어온다(컷씬 신호, 표준 기법).
	_bar_top = _make_bar(true)
	_bar_bot = _make_bar(false)
	# 대사 홀더 · 하단 1/3, 중앙 정렬.
	_holder = Control.new()
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	# 쇼케이스 · 상단 레터박스 바로 아래 중앙. 딤 위 레이어라 정지 화면보다 밝게 선다.
	if showcase != null:
		showcase.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sc_wrap := CenterContainer.new()
		sc_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
		sc_wrap.offset_top = 84.0
		sc_wrap.offset_bottom = 196.0
		sc_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sc_wrap.add_child(showcase)
		sc_wrap.modulate.a = 0.0
		_holder.add_child(sc_wrap)
		var stw := sc_wrap.create_tween()
		stw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		stw.tween_interval(0.25)
		stw.tween_property(sc_wrap, "modulate:a", 1.0, 0.35)
	# 하데스 구도(2026-08-23 사용자 "전혀 하데스스럽지 않다" 반려 반영) · 하단 전폭 대사
	# 패널 + 그 왼쪽에 큰 초상이 패널 위로 솟는 배치. 줄마다 _build_line이 재구성한다.
	# 진행 점 + 조작 힌트.
	_dots = Label.new()
	_dots.add_theme_font_size_override("font_size", 14)
	_dots.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8, 0.75))
	_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dots.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dots.offset_top = -46.0
	_dots.offset_bottom = -20.0
	_holder.add_child(_dots)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.add_theme_color_override("font_color", Color(0.7, 0.72, 0.78, 0.8))
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_hint.add_theme_constant_override("outline_size", 4)
	if OrientationGuard.is_touch_device():
		_hint.text = "탭: 다음   길게 누르기: 건너뛰기"
	else:
		_hint.text = "스페이스: 다음   ESC: 건너뛰기"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_left = -1000.0
	_hint.offset_right = -18.0
	_hint.offset_top = -40.0
	_hint.offset_bottom = -14.0
	_hint.modulate.a = 0.0
	_holder.add_child(_hint)
	var htw := _hint.create_tween()
	htw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	htw.tween_interval(0.6)
	htw.tween_property(_hint, "modulate:a", 1.0, 0.4)
	call_deferred("_advance")   # 첫 줄

func _make_bar(top: bool) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = Color(0, 0, 0, 0.92)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if top:
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
		bar.offset_bottom = 0.0
	else:
		bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = 0.0
	add_child(bar)
	# 안쪽 가장자리 헤어라인 · 검은 바가 그냥 잘린 화면이 아니라 프레임으로 읽히게(서식 리뉴얼).
	var edge := ColorRect.new()
	edge.color = Color(0.45, 0.62, 0.78, 0.30)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if top:
		edge.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		edge.offset_top = -1.0
	else:
		edge.set_anchors_preset(Control.PRESET_TOP_WIDE)
		edge.offset_bottom = 1.0
	bar.add_child(edge)
	var tw := bar.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if top:
		tw.tween_property(bar, "offset_bottom", 52.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(bar, "offset_top", -52.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return bar

# 현재 줄 pill 재구성 · Stage 자막 pill과 같은 화자 문법(? 바이올렛 / VEIL 시안), 폰트만 큼.
func _build_line(ln: Dictionary) -> void:
	if _row != null and is_instance_valid(_row):
		_row.queue_free()
	var who: String = str(ln.get("who", "veil"))
	var sb := StyleBoxFlat.new()
	var sp_color: Color
	var msg_color: Color
	var speaker: String
	if who == "rival":
		sb.bg_color = Color(0.07, 0.02, 0.11, 0.92)
		sp_color = Color(0.85, 0.50, 1.0)
		msg_color = Color(0.92, 0.84, 1.0)
		speaker = "?"
	else:
		sb.bg_color = Color(0.03, 0.05, 0.09, 0.92)
		sp_color = Color(0.42, 0.86, 1.0)
		msg_color = Color(0.90, 0.96, 1.0)
		speaker = "VEIL"
	# 서식 리뉴얼(4차 피드백 "AI 기본 생성 틀 같다") · 둥근 말풍선 대신 전술 콘솔 판:
	# 모서리를 세우고, 화자색 1px 테두리 + 아래 그림자로 정지 화면에서 판을 띄운다.
	sb.set_corner_radius_all(3)
	sb.border_color = Color(sp_color.r, sp_color.g, sp_color.b, 0.55)
	sb.set_border_width_all(1)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0.0, 6.0)
	# 하데스 구도(레퍼런스 실물 기준) · 왼쪽 대형 초상이 액자 없이 하단에서 솟고(에셋에
	# 가장자리 페더 알파 베이크), 대사 패널이 초상 하단을 덮으며, 이름표는 패널 윗변에
	# 걸치는 별도 판. 줄마다 재구성.
	_row = Control.new()
	_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(_row)
	# 초상을 먼저 추가 · 나중에 추가되는 패널이 위에 그려져 초상 하단을 자연스럽게 덮는다.
	# 화자색 헤일로(라디얼 글로우)를 초상 뒤에 깔아 페더된 아트가 장면 위에 뜨는 근거를 만든다.
	var halo := TextureRect.new()
	var halo_grad := Gradient.new()
	halo_grad.set_color(0, Color(sp_color.r, sp_color.g, sp_color.b, 0.50))
	halo_grad.set_color(1, Color(sp_color.r, sp_color.g, sp_color.b, 0.0))
	var halo_tex := GradientTexture2D.new()
	halo_tex.gradient = halo_grad
	halo_tex.fill = GradientTexture2D.FILL_RADIAL
	halo_tex.fill_from = Vector2(0.5, 0.5)
	halo_tex.fill_to = Vector2(0.5, 0.0)
	halo_tex.width = 256
	halo_tex.height = 256
	halo.texture = halo_tex
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	halo.offset_left = 8.0
	halo.offset_right = 508.0
	halo.offset_top = -556.0
	halo.offset_bottom = -56.0
	_row.add_child(halo)
	var p_tex := TextureRect.new()
	var p_path: String = PORTRAIT_VEIL
	if who == "rival":
		var revealed: bool = GameState.rival_kills >= 1 or GameState.rival_phase_reached >= 2
		p_path = PORTRAIT_RIVAL_EYE if revealed else PORTRAIT_RIVAL_HIDDEN
		if str(ln.get("portrait", "")) == "hidden":
			p_path = PORTRAIT_RIVAL_HIDDEN   # 실체 없는 무전 비트 · 공개 게이트보다 우선
	p_tex.texture = load(p_path)
	p_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	p_tex.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	p_tex.offset_left = 48.0
	p_tex.offset_right = 468.0
	p_tex.offset_top = -516.0
	p_tex.offset_bottom = -96.0
	# add_child는 패널·림·브래킷 뒤로 미룬다 · 초상이 대사 판 *위에* 그려져 경계를 넘어온
	# 구도(2026-08-25 사용자 안).
	var panel := PanelContainer.new()
	# 대사 판 자체를 이름표 자리까지 당긴다(2026-08-30 사용자 "텍스트가 아니라 대화창을 거기로") ·
	# 판 left 466, 이름표 486이 윗변에 걸터앉고 텍스트 시작 = 466 + 20 = 486(이름표 왼끝 정렬 유지 ·
	# 왼쪽 여백 20은 이 정렬 계약이라 고정). 초상(48~468)은 판 왼쪽 바깥에 선다.
	# 위/아래/오른쪽 여백 확대 + 판 8px 상향(15차 판정 "글씨가 테두리에 딱 붙은 느낌" · 2026-09-03).
	sb.content_margin_left = 20.0
	sb.content_margin_right = 46.0
	sb.content_margin_top = 28.0
	sb.content_margin_bottom = 26.0
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 466.0
	panel.offset_right = -130.0
	panel.offset_top = -216.0
	panel.offset_bottom = -64.0
	_row.add_child(panel)
	# 윗변 림 · 초상 오른쪽부터 패널 오른끝까지 화자색 라인(이름표가 걸터앉는 레일).
	var rim := ColorRect.new()
	rim.color = Color(sp_color.r, sp_color.g, sp_color.b, 0.8)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	rim.offset_left = 476.0
	rim.offset_right = -138.0
	rim.offset_top = -217.0
	rim.offset_bottom = -215.0
	_row.add_child(rim)
	# 모서리 브래킷 + 이중 프레임 + 레일 눈금 · 패널보다 6px 바깥.
	var trim := _PanelTrim.new()
	trim.col = Color(sp_color.r, sp_color.g, sp_color.b, 0.75)
	trim.rail_from_x = 476.0 - 460.0   # 림 시작(476)을 트림 로컬(left 460)로 환산
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	trim.offset_left = 460.0
	trim.offset_right = -124.0
	trim.offset_top = -222.0
	trim.offset_bottom = -58.0
	_row.add_child(trim)
	# 초상을 패널 위에 얹고, 월경부는 셰이더 글리치가 잇는다(명명 연출=셰이더급 규칙).
	# edge_y = (초상 상단 516 - 패널 윗변 216) / 초상 높이 420 · 초상 에셋이 정사각이라
	# KEEP_ASPECT로 렉트에 꽉 찬다(스크린샷 실측 확인).
	_portrait_mat = null
	if GameState.screen_fx_enabled:
		var pm := ShaderMaterial.new()
		pm.shader = PORTRAIT_GLITCH
		pm.set_shader_parameter("edge_y", (516.0 - 216.0) / 420.0)
		pm.set_shader_parameter("block_tint",
			Vector3(0.55, 0.30, 0.85) if who == "rival" else Vector3(0.30, 0.75, 1.0))
		p_tex.material = pm
		_portrait_mat = pm
		_glitch_burst = 1.0   # 줄 시작 버스트 · 경계를 뚫고 들어오는 순간감, _process에서 감쇠
	_row.add_child(p_tex)
	_msg_label = Label.new()
	_msg_label.text = str(ln.get("text", ""))
	_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_msg_label.add_theme_font_size_override("font_size", 23)
	_msg_label.add_theme_color_override("font_color", msg_color)
	_msg_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_msg_label.add_theme_constant_override("outline_size", 4)
	_msg_label.visible_characters = 0
	panel.add_child(_msg_label)
	# 이름표 · 패널 윗변 림에 걸터앉는 기운 판(하데스 명판 자리: 초상 오른쪽 어깨 높이).
	# 서식 리뉴얼: 사각 칩 대신 평행사변형(skew) + 화자색 테두리 · 콘솔 탭 문법.
	var plate := PanelContainer.new()
	var pl_sb := StyleBoxFlat.new()
	if who == "rival":
		pl_sb.bg_color = Color(0.10, 0.04, 0.16, 0.97)
	else:
		pl_sb.bg_color = Color(0.04, 0.07, 0.12, 0.97)
	pl_sb.border_color = Color(sp_color.r, sp_color.g, sp_color.b, 0.9)
	pl_sb.set_border_width_all(1)
	pl_sb.set_corner_radius_all(3)
	pl_sb.skew = Vector2(0.18, 0.0)
	pl_sb.shadow_color = Color(0, 0, 0, 0.4)
	pl_sb.shadow_size = 6
	pl_sb.content_margin_left = 20.0
	pl_sb.content_margin_right = 20.0
	pl_sb.content_margin_top = 5.0
	pl_sb.content_margin_bottom = 5.0
	plate.add_theme_stylebox_override("panel", pl_sb)
	plate.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	plate.offset_left = 486.0
	plate.offset_right = 586.0
	plate.offset_top = -234.0
	plate.offset_bottom = -200.0
	var name_l := Label.new()
	name_l.text = speaker
	name_l.add_theme_font_size_override("font_size", 18)
	name_l.add_theme_color_override("font_color", sp_color)
	name_l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	name_l.add_theme_constant_override("outline_size", 5)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(name_l)
	_row.add_child(plate)
	_typing = true
	_type_t = 0.0
	SfxPlayer.play("veil_subtitle_in")
	_refresh_dots()

func _refresh_dots() -> void:
	if _dots == null or not is_instance_valid(_dots):
		return
	var s: String = ""
	for i in _lines.size():
		s += "●" if i <= _idx else "○"
		if i < _lines.size() - 1:
			s += " "
	_dots.text = s

func _advance() -> void:
	if _done:
		return
	if _typing and _msg_label != null and is_instance_valid(_msg_label):
		# 타자 중 입력 = 현재 줄 즉시 완성.
		_msg_label.visible_characters = -1
		_typing = false
		return
	_idx += 1
	if _idx >= _lines.size():
		_finish()
		return
	var ln: Dictionary = _lines[_idx]
	_build_line(ln)

func _skip_all() -> void:
	if _done:
		return
	_idx = _lines.size()
	_finish()

func _finish() -> void:
	if _done:
		return
	_done = true
	if active == self:
		active = null
	get_tree().paused = _prev_paused
	emit_signal("finished")
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for n: CanvasItem in ([_dim, _bar_top, _bar_bot, _holder] as Array[CanvasItem]):
		if n != null and is_instance_valid(n):
			tw.parallel().tween_property(n, "modulate:a", 0.0, 0.25)
	tw.tween_callback(queue_free)

# 안전판 · 어떤 경로로든 트리에서 빠지면 pause 복원(문서 오버레이와 동형).
func _exit_tree() -> void:
	if active == self:
		active = null
	if not _done:
		var tree := get_tree()
		if tree != null:
			tree.paused = _prev_paused

func _process(delta: float) -> void:
	if _done:
		return
	# 초상 글리치 구동 · 0.09s 간격 시드 재추첨(연속 갱신은 스트로브처럼 번져 11Hz 이산 틱) +
	# 버스트 감쇠. lockout 중에도 진행(진입 순간이 곧 버스트 구간).
	if _portrait_mat != null:
		_glitch_tick_t += delta
		if _glitch_tick_t >= 0.09:
			_glitch_tick_t = 0.0
			_portrait_mat.set_shader_parameter("seed", randf() * 113.0)
		_glitch_burst = maxf(0.0, _glitch_burst - delta * 2.4)
		_portrait_mat.set_shader_parameter("intensity", 0.22 + 0.55 * _glitch_burst)
	if _lockout_t > 0.0:
		_lockout_t -= delta
		return
	# 타자 진행 · smoothstep(시작·끝 완속, 중간 가속). 등속 타자기가 늘어진다는
	# 갤러리 지적(2026-08-25) 반영: 총 시간도 글자당 16ms · 0.3~1.0s 클램프로 단축.
	if _typing and _msg_label != null and is_instance_valid(_msg_label):
		_type_t += delta
		var n: int = _msg_label.text.length()
		var total: float = clampf(float(n) * TYPE_SEC_PER_CHAR, 0.3, 1.0)
		var u: float = clampf(_type_t / maxf(total, 0.01), 0.0, 1.0)
		_msg_label.visible_characters = int(round(float(n) * u * u * (3.0 - 2.0 * u)))
		if u >= 1.0:
			_msg_label.visible_characters = -1
			_typing = false
	# 길게 누르면 전체 건너뛰기(터치·패드 포함) · 힌트 라벨이 채워지는 걸로 진행 표시.
	var held: bool = Input.is_action_pressed("ui_accept") or Input.is_action_pressed("ui_skip") \
		or Input.is_action_pressed("attack") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if held:
		_hold_t += delta
		if _hint != null and is_instance_valid(_hint):
			_hint.modulate = Color(1.0, 1.0, 1.0, 1.0).lerp(Color(0.85, 0.5, 1.0, 1.0), clampf(_hold_t / HOLD_SKIP_SEC, 0.0, 1.0))
		if _hold_t >= HOLD_SKIP_SEC:
			_skip_all()
	else:
		_hold_t = 0.0
		if _hint != null and is_instance_valid(_hint):
			_hint.modulate = Color(1, 1, 1, _hint.modulate.a)

func _input(event: InputEvent) -> void:
	if _done or _lockout_t > 0.0:
		return
	# ESC = 전체 건너뛰기(즉시). ui_skip에 스페이스도 묶여 있어 키코드로 구분한다.
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_skip_all()
		return
	var pressed: bool = false
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_skip") \
			or event.is_action_pressed("attack") or OrientationGuard.is_tap(event):
		pressed = true
	# 터치 기기에선 탭이 좌클릭으로도 합성돼 중복 진행 → 데스크톱만 좌클릭 인정(문서 오버레이와 동형).
	elif not OrientationGuard.is_touch_device() and event is InputEventMouseButton \
			and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pressed = true
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	_advance()
