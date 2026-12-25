extends Control

# 브리핑. 막의 장소 그림(ActScene) 앞에서 VEIL 이 다음 구역을 말해 준다.
#   왼쪽 위      큰 한 줄(STAGE n / N)
#   왼쪽 가운데  말하는 이의 얼굴과 이름, 한 글자씩 찍히는 말. 시스템 기록은 얼굴 없이 판 위에 찍힌다
#   왼쪽 아래    팁 한 줄
# 막의 첫 단계에서는 같은 그림을 환하게 보여 주며 막 이름을 먼저 띄우고, 그다음 왼쪽을 어둡게 눌러 말을 시작한다.

const FACE_SHAKE: Shader = preload("res://assets/shaders/portrait_glitch.gdshader")

var stage_label: Label
var speaker_label: Label
var text_label: Label
var hint_label: UiHint
var art: ActScene = null
var _page: Control = null
var _plate: PanelContainer = null
var _pane: VisorPane = null         # VEIL 과 라이벌의 말이 뜨는 바이저 창. 말이 바뀔 때마다 새로 만든다
var _face: TextureRect = null
var _live: VeilFace = null
var _old: OldVeilFace = null      # 라이벌의 얼굴. 끼어드는 말이 있을 때만 만든다
var _target: PanelContainer = null
var _tip: Control = null
var _tip_body: Label = null
var _next: UiMark = null
var _t: float = 0.0

const TYPE_INTERVAL: float = 0.04
# 막 진입 카드(B-1), 막의 첫 stage(0/3/6)에서 브리핑 *앞*에 "ACT N, 이름"을 띄워 막을 *느껴지게* 한다.
# (act_identity.md §3 B-1. 데이터 단일 소스 = GameState.ACTS.)
const ACT_ROMAN: Array = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"]

# 시퀀스 모델: 각 line은 {speaker: "SYS"/"VEIL", text: String}
# stage 0 진입 시 시스템 텍스트(OPERATION PALIMPSEST) + VEIL 첫 마디들이 먼저 나오고,
# 그 다음 평소처럼 stage 브리핑 한 줄. 그 외 stage는 brief 한 줄만.
var lines: Array = []
var line_idx: int = 0

# 막 진입 카드 진행 상태, true인 동안 브리핑 타이핑을 보류하고 카드 페이드만 돈다.
var card_active: bool = false
var _act_card: Control = null
var _card_tween: Tween = null

var revealed_chars: int = 0
var type_t: float = 0.0
var done: bool = false
# 진입 직후 입력 lockout, 보스 클리어 후 LevelUp + Briefing이 점프 연타로 자동
# 넘어가는 치명적 버그(사용자 보고) 차단.
var input_lockout_t: float = GameState.INPUT_LOCKOUT_DURATION

func _ready() -> void:
	# 안전망: 이전 scene에서 paused=true 상태가 carry되어 Briefing이 freeze되는 패턴 차단
	# (사용자 보고: "stage 6/7만 뜨고 텍스트 없는 멈춤". 도전방 fail/LevelUpOverlay 등에서 paused 해제 누락).
	get_tree().paused = false
	var act: int = GameState.act_for_stage(GameState.current_stage)
	art = ActScene.new(act)
	add_child(art)
	BakedSheet.ahead(["acts/act%d" % (act + 1)])      # 다음 막의 그림은 한 막 앞서 받아 둔다(웹)
	if act == GameState.ACTS.size() - 1:
		DisposalArt.ahead()                           # 드라이브를 처리하는 화면은 마지막 막에 나온다
	if GameState.disposal_choice != "":
		EndingArt.ahead(GameState.disposal_choice)    # 처리를 골랐으면 탈출하는 동안 결말의 그림을 받아 둔다
	_build_page()
	lines = _build_lines()
	if SceneRouter.straight_in():
		RoomPages.want(RoomPages.needs(SceneRouter.FIRST_ROUTE, 0))   # 지도를 거치지 않으므로 읽는 동안 첫 방의 그림을 받아 둔다(웹)
	GameState.input_kind_changed.connect(_on_input_kind_changed)
	art.refit.connect(_layout)
	_layout()
	# 막 진입 카드는 본편(비스토리)에서 막의 첫 stage일 때만. 그 외엔 곧장 브리핑 타이핑.
	if (not GameState.story_mode) and GameState.is_act_start(GameState.current_stage):
		_begin_act_card()
	else:
		art.dim(true, 0.0)
		_start_line()

func _build_page() -> void:
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	# 표시용 총계. 막1~3 동안 막4/5 확장을 숨긴다(노드맵 반전 공개와 동일 소스).
	stage_label = UiKit.label("STAGE %d / %d" % [GameState.current_stage + 1, GameState.displayed_total_stages()], UiKit.DISPLAY, UiKit.TEXT, 1)
	_page.add_child(stage_label)
	_plate = UiKit.screen(24.0, 20.0)
	_page.add_child(_plate)
	_live = VeilFace.film(self, 132.0)
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.texture = _live.film_texture()
	_face.material = VeilFace.plain_film()
	_page.add_child(_face)
	speaker_label = UiKit.label("", UiKit.HEAD, UiKit.VEIL, 1)
	speaker_label.visible = not UiKit.steel()      # 바이저 창에는 이름이 틀의 윗선에 있다
	_page.add_child(speaker_label)
	text_label = UiKit.para("", UiKit.HEAD, UiKit.TEXT, 100.0)
	text_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_page.add_child(text_label)
	hint_label = UiHint.of("", 0.0, UiKit.BODY)
	hint_label.visible = not OrientationGuard.is_touch_device()
	_page.add_child(hint_label)
	# 폰에는 글쇠가 없다. 다음 말로 넘어갈 수 있다는 것만 화살표로 알린다.
	_next = UiMark.of("down", 26.0, UiKit.VEIL)
	_next.visible = false
	_page.add_child(_next)
	_build_tip()
	if GameState.current_stage == 0:
		_build_target()

# 로딩 팁. 맵마다 1개씩 로테이션(피드백 "게임이 안 알려준다" 보완). 화면 하단.
# 긴 말에서는 두 줄이 되므로 아래 끝을 붙들고 위로 늘어난다(_seat_tip).
func _build_tip() -> void:
	_tip = Control.new()
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 첫 팁은 더블 점프다. 튜토리얼에서 조금 전에 해 본 사람에게 같은 말을 또 읽히지 않는다.
	_tip.visible = GameState.current_stage > 0 or not GameState.tutorial_done
	_page.add_child(_tip)
	_tip.add_child(UiKit.label("TIP", UiKit.BODY, UiKit.TEXT, 1))
	_tip_body = UiKit.para(UiKit.plain(GameInfo.tip_at(GameState.current_stage)), UiKit.BODY, UiKit.SOFT, 100.0)
	_tip.add_child(_tip_body)

func _seat_tip(x: float, tight: bool) -> void:
	var cap: Label = _tip.get_child(0)
	cap.reset_size()
	_tip_body.position.x = cap.size.x + UiKit.S4
	_tip_body.custom_minimum_size.x = size.x - x * 2.0 - _tip_body.position.x
	_tip_body.size.x = _tip_body.custom_minimum_size.x
	# 줄 수는 지금의 폭으로 나뉜다. reset_size 는 바뀌기 전의 폭으로 잰 높이를 쓰므로 여기서는 곧바로 묻는다.
	_tip.position = Vector2(x, size.y - (58.0 if not tight else 40.0) + cap.size.y - _tip_body.get_minimum_size().y)

# 첫 임무에만 뜨는 목표물 카드. 무엇을 빼 오는지 그림으로 먼저 보여 준다.
func _build_target() -> void:
	_target = UiKit.panel(18.0, 14.0 if not UiKit.steel() else 18.0, 0.94, false)
	var v: VBoxContainer = UiKit.column(UiKit.S2)
	_target.add_child(v)
	var box := Control.new()
	box.custom_minimum_size = Vector2(232.0, 132.0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(box)
	var pic := Node2D.new()
	box.add_child(pic)
	var baked := BakedSheet.new("story/drive", pic, pic)
	box.add_child(baked)
	if not baked.open():
		var p := MeshPainter.new()
		if UiKit.steel():
			p.rect_v(-116.0, -68.0, 232.0, 132.0, Color(0.020, 0.027, 0.036), Color(0.042, 0.053, 0.067))
		_draw_drive(p)
		var m: MeshInstance2D = p.commit(pic, 0, "Drive")
		m.position = Vector2(116.0, 68.0)
	if UiKit.steel():
		box.size = box.custom_minimum_size
		box.add_child(UiKit.key_window(box))
	var l: Label = UiKit.label("목표: 핵심 데이터", UiKit.BODY, UiKit.TEXT, 1)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	_page.add_child(_target)

# 붓으로 그리는 예전 데이터 드라이브. 원점은 가운데, 폭 190. 구운 그림은 tools/bake/story.py 의 drive 다.
func _draw_drive(p: MeshPainter) -> void:
	var body: Color = Color(0.190, 0.222, 0.262)
	p.glow(Vector2(4.0, 48.0), 118.0, 16.0, Color(0.0, 0.0, 0.0, 0.8), 1.2)
	# 손잡이
	UiInk.stroke(p, UiInk.curve(PackedVector2Array([Vector2(-46.0, -40.0), Vector2(-42.0, -58.0), Vector2(0.0, -62.0), Vector2(42.0, -58.0), Vector2(46.0, -40.0)]), false), 9.0, Color(0.120, 0.142, 0.170))
	UiInk.stroke(p, UiInk.curve(PackedVector2Array([Vector2(-46.0, -42.0), Vector2(-42.0, -61.0), Vector2(0.0, -65.0), Vector2(42.0, -61.0), Vector2(46.0, -42.0)]), false), 2.0, Color(0.36, 0.41, 0.47))
	# 윗면과 앞면
	p.poly_v(PackedVector2Array([Vector2(-82.0, -44.0), Vector2(82.0, -44.0), Vector2(95.0, -28.0), Vector2(-95.0, -28.0)]), -44.0, body.lightened(0.10), -28.0, body.lightened(0.20), 0.8)
	p.poly_v(PackedVector2Array([Vector2(-95.0, -28.0), Vector2(95.0, -28.0), Vector2(95.0, 42.0), Vector2(87.0, 50.0), Vector2(-87.0, 50.0), Vector2(-95.0, 42.0)]), -28.0, body, 50.0, body.darkened(0.45), 0.8)
	p.rect(-95.0, -28.5, 190.0, 1.4, Color(0.48, 0.54, 0.61))
	# 방열 홈과 이름표 자리
	for k in 6:
		p.rect(-80.0, -15.0 + k * 9.0, 74.0, 4.0, Color(0.048, 0.058, 0.072))
		p.rect(-80.0, -11.0 + k * 9.0, 74.0, 1.0, Color(0.27, 0.31, 0.36))
	p.rect_v(10.0, -15.0, 72.0, 27.0, Color(0.60, 0.62, 0.62), Color(0.44, 0.46, 0.47))
	for e in [[16.0, -9.0, 44.0], [16.0, -3.0, 58.0], [16.0, 3.0, 30.0]]:
		p.rect(float(e[0]), float(e[1]), float(e[2]), 2.4, Color(0.17, 0.185, 0.205))
	# 꽂는 자리와 상태등
	p.rect(10.0, 22.0, 40.0, 14.0, Color(0.030, 0.036, 0.046))
	for k in 7:
		p.rect(13.0 + k * 5.0, 25.0, 2.6, 8.0, Color(0.56, 0.46, 0.28))
	for c in [Vector2(-88.0, -21.0), Vector2(88.0, -21.0), Vector2(-88.0, 41.0), Vector2(88.0, 41.0)]:
		p.disc(c as Vector2, 2.6, Color(0.075, 0.090, 0.110))
	p.disc(Vector2(70.0, 29.0), 5.0, Color(1.0, 0.74, 0.42))
	p.begin_light(MeshPainter.PULSE, 0.0)
	p.glow(Vector2(70.0, 29.0), 34.0, 28.0, Color(1.0, 0.66, 0.30, 0.60), 1.6)
	p.end_light()

func _tight() -> bool:
	return size.y < 600.0

func _layout() -> void:
	if _page == null or size.x < 8.0:
		return
	var tight: bool = _tight()
	var x: float = 64.0 if not tight else 34.0
	var w: float = 640.0 if not tight else 500.0
	UiKit.style(stage_label, UiKit.DISPLAY if not tight else UiKit.HEAD, UiKit.TEXT, 1)
	stage_label.reset_size()
	stage_label.position = Vector2(x, 44.0 if not tight else 22.0)
	var top: float = 176.0 if not tight else 84.0
	var face: float = 132.0 if not tight else 84.0
	_face.position = Vector2(x - 6.0, top)
	_face.custom_minimum_size = Vector2(face, face)
	_face.size = Vector2(face, face)
	speaker_label.position = Vector2(x + face + 14.0, top + face * 0.5 - 17.0)
	text_label.add_theme_font_size_override("font_size", UiKit.HEAD if not tight else UiKit.BODY)
	text_label.add_theme_constant_override("line_spacing", 9 if not tight else 6)
	text_label.custom_minimum_size.x = w
	if text_label.text != "" and line_idx < lines.size():
		_put_text()
	_seat_tip(x, tight)
	if _target != null:
		_target.reset_size()
		# 폰에서는 조금 줄여 옆에 선 요원을 가리지 않게 한다.
		var k: float = 1.0 if not tight else 0.84
		_target.scale = Vector2(k, k)
		# 도움말이 두 줄인 말에서는 그 위로 올라선다.
		var foot: float = size.y - (84.0 if not tight else 56.0)
		if _tip.visible:
			foot = minf(foot, _tip.position.y - 8.0)
		_target.position = Vector2(size.x - _target.size.x * k - (56.0 if not tight else 24.0), foot - _target.size.y * k)
	hint_label.position = Vector2(x, size.y - (118.0 if not tight else 84.0))
	hint_label.size.x = 400.0
	_next.position = hint_label.position
	_next.size = _next.custom_minimum_size
	_seat_text()

# 말은 얼굴 아래에, 시스템 기록은 판 안에 앉힌다.
func _seat_text() -> void:
	if lines.is_empty() or line_idx >= lines.size():
		_plate.visible = false
		return
	var tight: bool = _tight()
	var x: float = 64.0 if not tight else 34.0
	var sys: bool = str((lines[line_idx] as Dictionary).get("speaker", "")) == "SYS"
	var top: float = 176.0 if not tight else 84.0
	text_label.reset_size()
	if sys:
		# 긴 기록은 아래의 글쇠 안내나 도움말에 닿지 않을 만큼 위로 올린다. 스테이지 번호 아래까지만 간다.
		var low: float = _tip.position.y if _tip.visible else size.y
		if hint_label.visible:
			low = minf(low, hint_label.position.y)
		top = clampf(low - 10.0 - (text_label.size.y + 40.0), stage_label.position.y + stage_label.size.y + 4.0, top)
	text_label.position = Vector2(x + 24.0, top + 20.0) if sys else Vector2(x, top + (150.0 if not tight else 94.0))
	_plate.visible = sys
	_face.visible = not sys
	if _pane != null:
		# 얼굴 오른쪽에 창을 띄운다. 장면 대사(StoryDialogue)와 같은 짜임이다.
		var face: float = _face.size.x
		_pane.position = Vector2(x + face + 14.0, top + 4.0)
		_pane.size = Vector2(text_label.custom_minimum_size.x + 48.0, maxf(face, text_label.size.y + (52.0 if not tight else 38.0)))
		text_label.position = (_pane.position + Vector2(24.0, (_pane.size.y - text_label.size.y) * 0.5 + 2.0)).round()
		_face.position.y = _pane.position.y + (_pane.size.y - face) * 0.5
	if sys:
		_plate.position = Vector2(x, top)
		_plate.size = Vector2(text_label.custom_minimum_size.x + 48.0, text_label.size.y + 40.0)
	if UiKit.steel():
		# 다음 말이 있다는 표시는 말이 적힌 창의 오른쪽 아래 옆에 붙인다. 글과 도움말 어느 쪽에도 겹치지 않는다.
		var box: Rect2 = Rect2(_plate.position, _plate.size) if sys or _pane == null else Rect2(_pane.position, _pane.size)
		_next.position = box.end + Vector2(12.0, -_next.size.y - 6.0)

# --- 막 진입 카드 (B-1) ---
# 페이드인(0.4), 유지(1.1), 페이드아웃(0.5) 후 브리핑 타이핑 시작. 입력으로 건너뛸 수 있다.
func _begin_act_card() -> void:
	card_active = true
	_page.visible = false
	var act_idx: int = GameState.act_for_stage(GameState.current_stage)
	var act: Dictionary = GameState.ACTS[act_idx]
	_act_card = _build_act_card(act_idx, str(act.get("name", "")))
	add_child(_act_card)
	_act_card.modulate.a = 0.0
	_card_tween = create_tween()
	_card_tween.tween_property(_act_card, "modulate:a", 1.0, 0.4)
	_card_tween.tween_interval(1.1)
	_card_tween.tween_property(_act_card, "modulate:a", 0.0, 0.5)
	_card_tween.tween_callback(_finish_card)

func _build_act_card(act_idx: int, act_name: String) -> Control:
	var roman: String = str(ACT_ROMAN[act_idx]) if act_idx < ACT_ROMAN.size() else str(act_idx + 1)
	var r: HBoxContainer = UiKit.row(UiKit.S5)
	r.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	r.grow_vertical = Control.GROW_DIRECTION_BEGIN
	r.offset_left = 64.0 if not _tight() else 34.0
	r.offset_bottom = -52.0 if not _tight() else -30.0
	r.add_child(UiKit.ground(UiKit.label("ACT " + roman, UiKit.DISPLAY, UiKit.TEXT, 2), 8, 0.6))
	r.add_child(UiKit.ground(UiKit.label(act_name, UiKit.DISPLAY, UiKit.TEXT, 0), 8, 0.6))
	return r

func _finish_card() -> void:
	if not card_active:
		return
	card_active = false
	if _card_tween != null and _card_tween.is_valid():
		_card_tween.kill()
	if is_instance_valid(_act_card):
		_act_card.queue_free()
		_act_card = null
	art.dim(true)
	_page.visible = true
	UiKit.enter(_page, 0.10)
	_start_line()

func _on_input_kind_changed(_kind: String) -> void:
	# 타이핑 진행 중엔 hint 비어 있음. 완료 상태에서만 갱신.
	if done:
		hint_label.text = _continue_hint()

func _continue_hint() -> String:
	return GameState.hint("SPACE : 계속" if line_idx >= lines.size() - 1 else "SPACE : 다음   ESC : 건너뛰기", "A : 계속")

func _build_lines() -> Array:
	var out: Array = []
	# 기록 재진입(팔림프세스트), 재개 직후 첫 브리핑에만 1회. 오프닝 "덮어쓰기됨" 문법의 연장.
	if GameState.reentry_line_pending:
		GameState.reentry_line_pending = false
		out.append({"speaker": "SYS", "text": "이전 작전 기록에서 남은 구간 검출. 해당 지점부터 재개."})
		out.append({"speaker": "VEIL", "text": "여기까지는 지나온 것으로 되어 있습니다. 저는 그런 기억이 없는데, 기록 형식은 제 것이 맞습니다. 이어서 가겠습니다."})
		# 라이벌 기억(축 C), 재진입 = 라이벌과 같은 짓(기록을 뒤지는 것). 그는 알아본다.
		out.append({"speaker": "RIVAL", "text": "덮어쓴 기록을 뒤지셨군요. 저도 잘 아는 방법입니다."})
	# 첫 진입 시 1회만: 의뢰 수리 문서 → VEIL 인사. 인사가 임무와 "외곽부터 들어갑니다"까지 말하므로 스테이지 브리핑은 덧붙이지 않는다.
	# 쓰러지면 막의 처음으로 돌아와 이 화면을 다시 지난다. 그때는 이미 읽은 인사를 건너뛴다.
	if GameState.current_stage == 0 and GameState.death_count == 0:
		for s in VeilDialogue.get_intro_records():
			out.append({"speaker": "SYS", "text": str(s)})
		for s in VeilDialogue.get_intro_veil_lines():
			out.append({"speaker": "VEIL", "text": str(s)})
		# 라이벌 기억(축 C), 다회차 오프닝 반 박자: 내 VEIL의 "기록상 처음" 뒤에 끼어드는 한 줄.
		# 재진입 런은 위 재진입 라인이 그 역할(런당 라이벌 언급 1~2회 상한).
		if not GameState.story_mode and GameState.playthrough_count >= 1 and not GameState.reentry_run:
			out.append({"speaker": "RIVAL", "text": "'기록상'이라고 하는군요. 틀린 말은 아닙니다."})
		return out
	# 막 진입(막2+)의 첫 stage면 문턱 멘트 1줄을 브리핑 앞에, 막 진입 카드와 한 박자(B-4).
	# 쓰러지면 막의 처음으로 돌아오므로, 이 막에서 이미 들은 말은 되풀이하지 않는다.
	var act: int = GameState.act_for_stage(GameState.current_stage)
	if GameState.act_line_told < act:
		GameState.act_line_told = act
		var entry_line: String = VeilDialogue.get_act_entry_line(GameState.current_stage)
		if entry_line != "":
			out.append({"speaker": "VEIL", "text": entry_line})
		# 라이벌 기억(축 C), 막4 문턱: 지난 완주의 처리 선택을 정확히 짚는다(그는 기억한다).
		if not GameState.story_mode and GameState.is_act_start(GameState.current_stage) \
				and act == 3 \
				and GameState.rival_last_disposal != "":
			var recall: Dictionary = {
				"extract": "지난번에는 드라이브를 가지고 나가셨죠. 바깥은 마음에 드셨습니까.",
				"destroy": "지난번에는 드라이브를 태우셨습니다. 이번에도 그러실 겁니까.",
				"conceal": "지난번에는 드라이브를 숨기셨죠. 어디 두셨는지 저는 압니다.",
				"leave": "지난번에는 드라이브를 두고 가셨습니다. 이번에도 그렇게 해 주시면 서로 편합니다.",
			}
			var line: String = str(recall.get(GameState.rival_last_disposal, ""))
			if line != "":
				out.append({"speaker": "RIVAL", "text": line})
	out.append({"speaker": "VEIL", "text": VeilDialogue.get_briefing(GameState.current_stage)})
	return out

func _start_line() -> void:
	revealed_chars = 0
	type_t = 0.0
	done = false
	hint_label.text = ""
	_next.visible = false
	var line: Dictionary = lines[line_idx]
	var sp: String = str(line.get("speaker", ""))
	var tone: Color = UiKit.TEXT
	if sp == "SYS":
		speaker_label.text = ""
	elif sp == "RIVAL":
		# 라이벌(화자 불명 "?"). 인게임 자막과 같은 바이올렛 문법.
		speaker_label.text = "?"
		speaker_label.add_theme_color_override("font_color", UiKit.RIVAL)
		if _old == null:
			_old = OldVeilFace.film(self, 132.0, true)
		_old.speak(true, true)
		_face.texture = _old.film_texture()
		tone = UiKit.RIVAL.lerp(UiKit.TEXT, 0.35)
	else:
		speaker_label.text = "VEIL"
		speaker_label.add_theme_color_override("font_color", GameState.veil_tone_color())
		_face.texture = _live.film_texture()
		_live.speak(true, "worry" if GameState.veil_degraded else "calm")
	if UiKit.steel():
		var before: String = "" if _pane == null else str(_pane.get_meta("who"))
		if _pane != null:
			_pane.queue_free()
			_pane = null
		if sp != "SYS":
			_pane = VisorPane.of(speaker_label.get_theme_color("font_color"), 0.0, 0.0, speaker_label.text, sp == "RIVAL")
			_pane.set_meta("who", sp)
			_pane.fill = 0.74
			_page.add_child(_pane)
			_page.move_child(_pane, _plate.get_index())
			_pane.close_in(26.0 if before != sp else 10.0, before != sp)
	_shake_face(sp == "RIVAL" or (sp == "VEIL" and GameState.veil_degraded), sp)
	text_label.add_theme_color_override("font_color", tone)
	_put_text()
	text_label.visible_ratio = 0.0
	_seat_text()

# 긴 말은 문장이 끝나는 곳에서 두 줄로 접는다. 폭과 글자 크기는 지금 화면의 것을 쓰므로 화면이 바뀌면 다시 접는다.
# 접을 때 빈칸 하나가 줄바꿈 하나로 바뀔 뿐이라 글자 수와 타이핑 속도는 그대로다.
func _put_text() -> void:
	var raw: String = str((lines[line_idx] as Dictionary).get("text", ""))
	text_label.text = TextUtil.keep_all(UiKit.fold(raw, text_label.get_theme_font_size("font_size"), text_label.custom_minimum_size.x))

# 정체를 숨긴 목소리와 시야가 무너진 VEIL 은 얼굴이 어긋나 보인다. 장면 대사(StoryDialogue)와 같은 셰이더를 쓴다.
func _shake_face(on: bool, sp: String) -> void:
	if not on:
		_face.material = VeilFace.plain_film()
		return
	var m := ShaderMaterial.new()
	m.shader = FACE_SHAKE
	m.set_shader_parameter("edge_y", 0.12)
	m.set_shader_parameter("film", 1.0)
	m.set_shader_parameter("intensity", 0.55 if sp == "VEIL" else 0.35)
	m.set_shader_parameter("block_tint", Vector3(0.62, 0.36, 1.0) if sp == "RIVAL" else Vector3(0.30, 0.75, 1.0))
	_face.material = m

func _process(delta: float) -> void:
	_t += delta
	var m: ShaderMaterial = _face.material as ShaderMaterial
	if m != null:
		m.set_shader_parameter("seed", floorf(_t * 6.0))
	if input_lockout_t > 0.0:
		input_lockout_t -= delta
	if card_active:
		return  # 막 진입 카드가 도는 동안엔 브리핑 타이핑 보류
	if done:
		return
	type_t += delta
	if type_t >= TYPE_INTERVAL:
		type_t = 0.0
		revealed_chars += Loc.pace()
		var full: String = str(lines[line_idx].get("text", ""))
		if revealed_chars >= full.length():
			_show_all(full)
		else:
			text_label.visible_ratio = float(revealed_chars) / float(full.length())

func _show_all(full: String) -> void:
	revealed_chars = full.length()
	text_label.visible_ratio = 1.0
	done = true
	_live.speak(false)
	if _old != null:
		_old.speak(false, true)
	hint_label.text = _continue_hint()
	_next.visible = OrientationGuard.is_touch_device()

# 모바일: 화면 탭(ScreenTouch)이 UI Control(루트 Control이 화면을 덮음)에 먹히기 전에 받으려
# _unhandled_input 대신 _input을 쓴다. 키보드 동작은 동일(자체 클릭 버튼이 없는 멘트 화면).
func _input(event: InputEvent) -> void:
	# ESC는 최우선, 입력 락아웃과 무관하게 브리핑 전체를 건너뛰고 루트 선택으로.
	# (오프닝/브리핑에서 ESC가 안 먹던 문제. 어떤 화면에서도 ESC는 즉시 반응.)
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		SceneRouter.after_briefing(get_tree())
		return
	if card_active:
		# 막 진입 카드는 락아웃 경과 후 점프/스킵으로 건너뛴다(ESC는 위에서 처리됨).
		if input_lockout_t <= 0.0 and (event.is_action_pressed("ui_skip") or event.is_action_pressed("jump") or OrientationGuard.is_tap(event)):
			get_viewport().set_input_as_handled()
			_finish_card()
		return
	if input_lockout_t > 0.0:
		# 보스 클리어 후 잔여 점프 연타 차단.
		return
	if event.is_action_pressed("ui_skip") or event.is_action_pressed("jump") or OrientationGuard.is_tap(event):
		if not done:
			# 한 줄 즉시 완성
			_show_all(str(lines[line_idx].get("text", "")))
			return
		_advance()

func _advance() -> void:
	line_idx += 1
	if line_idx >= lines.size():
		SceneRouter.after_briefing(get_tree())
		return
	_start_line()
