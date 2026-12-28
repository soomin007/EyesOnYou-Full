class_name StoryDialogue
extends CanvasLayer

# 컷씬 대사 오버레이(2026-08-23 사용자: "스토리용 대사·보스전 오프닝은 온전히 그 대사에만
# 집중할 환경을 만들라") · 세계를 일시정지하고 대사를 한 줄씩 보여준다.
#  - 대상: 구조/스토리 발화 비트(막3 reveal · 회선 잠금 · 14-1 페이즈 오프닝/자백/격파).
#    전투 중 위협 콜아웃·조언·route_lines는 기존 자막 유지(눈앞의 것이 지시 대상이라 겹침이 정상).
#  - 조작: 스페이스/클릭/탭 = 줄 완성 → 다음 줄. ESC = 전체 건너뛰기. 아무 키나 길게(0.55s)도
#    전체 건너뛰기(터치·패드 대응). 진입 직후 0.3s는 잔여 입력 무시(문서 오버레이와 동형 가드).
#  - 일시정지 자립 관리: 열 때 pause, 닫을 때 복원(+ _exit_tree 안전판 · ArcturusDocumentOverlay 패턴).
#  - 시각: 어둡게 깔린 정지 화면 + 레터박스(표준 컷씬 문법) + 자막(TalkLine)과 같은 화자 색을 큰 글로.
#    게임 세계가 배경 무대로 얼어 있는 채 대사만 진행된다. 판은 글이 길면 위로 자란다.

signal finished

const TYPE_SEC_PER_CHAR: float = 0.016   # StageSubtitles._subtitle_type_time과 같은 속도(2026-08-25 가속 개편)
const HOLD_SKIP_SEC: float = 0.55
const ENTER_LOCKOUT: float = 0.3
const BAR_H: float = 52.0   # 레터박스 한 줄의 높이

# 말하는 이의 얼굴은 둘 다 살아 움직인다. VEIL 은 VeilFace, 라이벌은 버려진 옛 VEIL(OldVeilFace)이다.
# 라이벌은 정체가 드러나기 전(첫 격파 전이고 P3 에 닿기 전)에는 눈이 꺼진 채 윤곽만 보인다.

# 줄 서식: {who: "rival"/"veil", text: String, portrait?: "hidden", mood?: VeilFace.MOODS 의 이름}
#  - portrait "hidden": 라이벌이 드러난 뒤에도 윤곽만 보인다. 실체가 그 자리에 없는
#    무전 목소리(막 4와 막 5의 잠금)에 쓴다.
var _lines: Array = []

# 쇼케이스 · 대사가 가리키는 실물(예: 잠금 하트 줄)을 컷씬 화면 상단 중앙에 띄운다.
# HUD가 레터박스·딤에 가려 지시 대상이 화면에 없어지는 문제(4차 피드백)의 해소 장치.
# add_child 전에 세팅한다. 컷씬이 소유(종료 페이드·해제 포함).
var showcase: Control = null
var _idx: int = -1
var _typing: bool = false
var _type_t: float = 0.0
var _msg_label: Label = null
var _row: Control = null   # 초상 + 대사 패널 한 줄(하데스 구도 · 줄마다 재구성)
var _dots: _Steps = null
var _dim: ColorRect = null
var _bar_top: ColorRect = null
var _bar_bot: ColorRect = null
var _hint: Control = null
var _holder: Control = null
var _hold_t: float = 0.0
var _hands_off: bool = false   # 열린 뒤 한 번이라도 손을 뗐다
var _lockout_t: float = ENTER_LOCKOUT
var _done: bool = false
var _prev_paused: bool = false

# 초상 경계 월경 글리치(2026-08-25 사용자 안) · 초상을 대사 판 위로 올리고, 패널 윗변을
# 넘어온 부분을 셰이더가 잇는다. 상시 저강도 + 줄 시작 버스트 엔벨로프를 _process가 구동.
const PORTRAIT_GLITCH: Shader = preload("res://assets/shaders/portrait_glitch.gdshader")
var _portrait_mat: ShaderMaterial = null
var _live: VeilFace = null         # 살아 움직이는 VEIL 의 얼굴
var _old: OldVeilFace = null       # 살아 움직이는 라이벌의 얼굴
var _glitch_tick_t: float = 0.0
var _glitch_burst: float = 0.0

static var active: StoryDialogue = null

var _said: Color = Color.TRANSPARENT      # 앞줄을 말한 이의 색. 말하는 이가 바뀔 때만 창이 새로 나타난다
const PORTRAIT_BOX: Rect2 = Rect2(48.0, -516.0, 420.0, 420.0)   # 왼쪽 아래 구석을 기준으로 잡은 초상의 자리

# 몇 줄 가운데 몇 번째인지. 지난 줄은 흐린 점, 지금 줄은 밝은 점, 남은 줄은 고리.
class _Steps extends Control:
	var count: int = 0
	var at: int = 0
	func put(n: int, now: int) -> void:
		count = n
		at = now
		queue_redraw()
	func _draw() -> void:
		var gap_w: float = minf(16.0, 420.0 / maxf(1.0, float(count)))
		var x: float = size.x * 0.5 - gap_w * float(count - 1) * 0.5
		for i in count:
			var c := Vector2(x + gap_w * float(i), size.y * 0.5)
			if i > at:
				draw_arc(c, 3.5, 0.0, TAU, 20, Color(UiKit.SOFT.r, UiKit.SOFT.g, UiKit.SOFT.b, 0.75), 2.65, true)
			else:
				draw_circle(c, 4.0 if i == at else 3.2, UiKit.TEXT if i == at else Color(UiKit.SOFT.r, UiKit.SOFT.g, UiKit.SOFT.b, 0.6), true, -1.0, true)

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
	# 아래 레터박스 안에 진행 점과 조작 안내.
	_dots = _Steps.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dots.offset_top = -BAR_H
	_dots.offset_bottom = 0.0
	_holder.add_child(_dots)
	if OrientationGuard.is_touch_device():
		var tip: Label = UiKit.label("탭: 다음   길게 누르기: 건너뛰기", UiKit.NOTE, UiKit.SOFT)
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_hint = tip
	else:
		_hint = UiHint.two("SPACE : 다음   ESC : 건너뛰기", "A : 다음   B : 건너뛰기", 1.0, UiKit.NOTE)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_left = 640.0
	_hint.offset_right = -24.0
	_hint.offset_top = -BAR_H + (BAR_H - (UiKit.NOTE + 10.0)) * 0.5
	_hint.offset_bottom = _hint.offset_top + UiKit.NOTE + 10.0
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
	# 안쪽 가장자리의 가는 선 · 검은 띠가 잘린 화면이 아니라 틀로 읽히게(서식 리뉴얼).
	var edge: ColorRect = UiKit.divider()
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
		tw.tween_property(bar, "offset_bottom", BAR_H, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(bar, "offset_top", -BAR_H, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return bar

# 하데스 구도(레퍼런스 실물 기준) · 왼쪽 큰 초상이 액자 없이 아래에서 솟고(에셋 가장자리가 흐려지게 구워져
# 있다), 대사 판은 그 오른쪽에, 이름표는 판의 윗변에 걸친다. 줄마다 다시 만든다.
# 판 왼끝 466, 이름표와 글은 둘 다 486에서 시작한다(2026-08-30 사용자 "대화창을 거기로").
# 위와 아래의 여백은 "글씨가 테두리에 딱 붙은 느낌"(2026-09-03) 뒤로 넉넉하게 둔다.
func _build_line(ln: Dictionary) -> void:
	if _row != null and is_instance_valid(_row):
		_row.queue_free()
	var rival: bool = str(ln.get("who", "veil")) == "rival"
	var tone: Color = UiKit.RIVAL if rival else UiKit.VEIL
	_row = Control.new()
	_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(_row)
	_row.add_child(_halo(tone))

	var who: String = str(ln.get("name", UiKit.prior_name())) if rival else "VEIL"
	var panel: PanelContainer = VisorPane.of(tone, 24.0, 28.0, who, rival) if UiKit.steel() else _flat_box(rival, tone)
	if panel is VisorPane:
		(panel as VisorPane).fill = 0.95      # 멈춘 화면의 자막이 뒤에서 비치지 않게 한다
	var box: StyleBox = panel.get_theme_stylebox("panel")
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 466.0
	panel.offset_right = -minf(130.0, get_viewport().get_visible_rect().size.x * 0.06)
	panel.offset_top = -72.0 - 144.0
	panel.offset_bottom = -72.0
	_row.add_child(panel)
	# 판 안쪽 폭을 재어, 한 줄이 넘는 말은 문장이 끝나는 곳에서 접는다.
	var room: float = get_viewport().get_visible_rect().size.x + panel.offset_right - panel.offset_left - box.content_margin_left - box.content_margin_right
	var ink: int = UiKit.PRIOR if rival else UiKit.SAY
	_msg_label = UiKit.para(UiKit.fold(str(ln.get("text", "")), UiKit.SAID, room, 0, ink), UiKit.SAID, Color(0.93, 0.86, 1.0) if rival else UiKit.TEXT, 0.0, ink)
	_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_msg_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING   # 치는 동안 줄이 바뀌지 않게
	_msg_label.visible_characters = 0
	if panel is VisorPane:
		(panel as VisorPane).body.add_child(_msg_label)
	else:
		panel.add_child(_msg_label)

	# 초상은 판 위에 그린다. 판의 윗변을 넘어온 자리는 셰이더 글리치가 잇는다(2026-08-25 사용자 아이디어).
	var face := TextureRect.new()
	# 얼굴은 살아 움직인다. 줄이 바뀌어도 같은 얼굴이 이어 말하고, 듣고 있는 쪽은 찍지 않는다.
	if rival:
		if _old == null:
			_old = OldVeilFace.film(self, PORTRAIT_BOX.size.x, _is_masked(ln))
		_old.speak(true, _is_masked(ln))
		face.texture = _old.film_texture()
	else:
		if _live == null:
			_live = VeilFace.film(self, PORTRAIT_BOX.size.x)
		_live.speak(true, str(ln.get("mood", "calm")))
		face.texture = _live.film_texture()
	for f in [_old, _live]:
		if f != null:
			((f as Node).get_parent() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if (f == _old) == rival else SubViewport.UPDATE_DISABLED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	face.material = VeilFace.plain_film()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seat_bottom_left(face, PORTRAIT_BOX)
	_portrait_mat = null
	if GameState.screen_fx_enabled:
		var pm := ShaderMaterial.new()
		pm.shader = PORTRAIT_GLITCH
		pm.set_shader_parameter("block_tint",
			Vector3(0.55, 0.30, 0.85) if rival else Vector3(0.30, 0.75, 1.0))
		pm.set_shader_parameter("film", 1.0)
		face.material = pm
		_portrait_mat = pm
		_glitch_burst = 1.0   # 줄 시작 버스트 · 경계를 뚫고 들어오는 순간감, _process에서 감쇠
	_row.add_child(face)

	# 판이 글을 따라 자라면 이름표와 글리치의 경계도 따라간다.
	if panel is VisorPane:
		panel.resized.connect(_seat_edge.bind(panel))
		_seat_edge(panel)
		(panel as VisorPane).close_in(26.0 if _said != tone else 10.0, _said != tone)
		_said = tone
	else:
		var plate: PanelContainer = _name_tag(who, tone, box as StyleBoxFlat)
		_row.add_child(plate)
		panel.resized.connect(_seat_tag.bind(panel, plate))
		plate.resized.connect(_seat_tag.bind(panel, plate))
		_seat_tag(panel, plate)

	_typing = true
	_type_t = 0.0
	SfxPlayer.play("veil_subtitle_in")
	_refresh_dots()

func _seat_bottom_left(c: Control, r: Rect2) -> void:
	c.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	c.offset_left = r.position.x
	c.offset_right = r.end.x
	c.offset_top = r.position.y
	c.offset_bottom = r.end.y

# 예전의 납작한 창(EOY_UI=0).
func _flat_box(rival: bool, tone: Color) -> PanelContainer:
	var box: StyleBoxFlat = UiKit.plate("normal", 20.0, 28.0, UiKit.EDGE.lightened(0.14), 0.95)
	if rival:
		box.bg_color = Color(0.07, 0.03, 0.11, 0.95)
		box.border_color = Color(tone.r, tone.g, tone.b, 0.55)
	box.content_margin_right = 40.0
	box.content_margin_bottom = 26.0
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel

func _name_tag(who: String, tone: Color, box: StyleBoxFlat) -> PanelContainer:
	var plate := PanelContainer.new()
	var tag_box: StyleBoxFlat = box.duplicate() as StyleBoxFlat
	tag_box.bg_color.a = 1.0
	tag_box.content_margin_left = 16.0
	tag_box.content_margin_right = 16.0
	tag_box.content_margin_top = 4.0
	tag_box.content_margin_bottom = 4.0
	plate.add_theme_stylebox_override("panel", tag_box)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(UiKit.label(who, UiKit.BODY, tone, 1))
	return plate

func _seat_tag(panel: Control, plate: Control) -> void:
	plate.position = panel.position + Vector2(20.0, -plate.size.y * 0.55)
	_seat_edge(panel)

func _seat_edge(panel: Control) -> void:
	if _portrait_mat != null and _row != null:
		var top: float = panel.position.y - _row.size.y   # 화면 아래에서 잰 판의 윗변
		_portrait_mat.set_shader_parameter("edge_y", clampf((top - PORTRAIT_BOX.position.y) / PORTRAIT_BOX.size.y, 0.2, 0.95))

# 화자 색의 옅은 빛. 가장자리가 흐린 초상이 정지 화면 위에 떠 보이지 않게 뒤를 받친다.
func _halo(tone: Color) -> TextureRect:
	var grad := Gradient.new()
	grad.set_color(0, Color(tone.r, tone.g, tone.b, 0.34))
	grad.set_color(1, Color(tone.r, tone.g, tone.b, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 256
	tex.height = 256
	var halo := TextureRect.new()
	halo.texture = tex
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seat_bottom_left(halo, Rect2(8.0, -556.0, 500.0, 500.0))
	return halo

# 라이벌이 윤곽으로만 보이는 줄인가.
func _is_masked(ln: Dictionary) -> bool:
	return str(ln.get("portrait", "")) == "hidden" or (GameState.rival_kills < 1 and GameState.rival_phase_reached < 2)

func _refresh_dots() -> void:
	if _dots != null and is_instance_valid(_dots):
		_dots.put(_lines.size(), _idx)

func _advance() -> void:
	if _done:
		return
	if _typing and _msg_label != null and is_instance_valid(_msg_label):
		# 타자 중 입력 = 현재 줄 즉시 완성.
		_msg_label.visible_characters = -1
		_said_all()
		return
	_idx += 1
	if _idx >= _lines.size():
		_finish()
		return
	var ln: Dictionary = _lines[_idx]
	_build_line(ln)

func _said_all() -> void:
	_typing = false
	if _live != null:
		_live.speak(false)
	if _old != null:
		_old.speak(false, _old.masked)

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
	# 싸우다가 대화가 열리면 쏘거나 뛰던 손이 그대로 눌려 있다. 한 번 떼기 전까지는 길게 누르기로 세지 않는다.
	var held: bool = Input.is_action_pressed("ui_accept") or Input.is_action_pressed("ui_skip") \
		or Input.is_action_pressed("attack") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_hands_off = _hands_off or not held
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
			_said_all()
	# 길게 누르면 전체 건너뛰기(터치·패드 포함) · 힌트 라벨이 채워지는 걸로 진행 표시.
	if held and _hands_off:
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
	if _done or _lockout_t > 0.0 or OrientationGuard.is_tap_echo(event):
		return
	# ESC 와 패드의 B = 전체 건너뛰기(즉시). ui_skip에 스페이스도 묶여 있어 무엇을 눌렀는지로 구분한다.
	if (event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_ESCAPE) \
			or (event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B):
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
