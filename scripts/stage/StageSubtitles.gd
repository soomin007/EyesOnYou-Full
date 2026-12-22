class_name StageSubtitles
extends StageModule
# 화면에 뜨는 말: VEIL 과 라이벌의 자막, 세계를 멈추는 대화 창(StoryDialogue), 보스 경보, 웨이브 배너.
# 문구는 부르는 쪽이나 VeilDialogue 에 있고, 여기는 보여 주는 방법(자리, 색, 타자 속도, 머무는 시간)만 맡는다.
#
# - 화면 층은 자막 20, 보스 경보와 웨이브 배너 22. 클리어 페이드(38)보다 아래라 페이드가 시작된 뒤의 자막은 가려진다.
#   그때 보여야 하는 말은 StageClear 의 정산 배너(39)에 얹는다.

# 자막 · 스택형. 이미 떠 있는 자막이 있으면 한 줄 아래에 새 대사가 추가된다.
# 각 자막은 독립적인 fade-in/hold/fade-out tween을 가지며 수명이 끝나면 슬롯 비움.
# (이전 모델은 큐로 차례대로만 표시했지만, 사용자 의도: 동시 발화도 겹치지 않고
#  세로로 쌓이게 보이도록.)
var _subtitle_stack_layer: CanvasLayer = null
var _subtitle_stack_box: VBoxContainer = null

func _ensure_subtitle_stack() -> void:
	if _subtitle_stack_layer != null and is_instance_valid(_subtitle_stack_layer):
		return
	_subtitle_stack_layer = CanvasLayer.new()
	_subtitle_stack_layer.layer = 20
	host.add_child(_subtitle_stack_layer)
	# 화면 하단 중앙 · 플레이어가 캐릭터(화면 중앙~하단)를 보는 시선 가까이로. 상단에 두면
	# 조작 중 인지가 안 된다는 사용자 피드백. 하단 쿨다운 게이지(좌하단) 위쪽 band에 배치.
	# 단 ARENA(camera FIXED · datacenter/보스)는 맵 전체가 줌으로 보여 플레이어가 화면 하단 중앙에
	# 와 자막과 겹친다(사용자 보고) → 자막을 상단으로 올려 시야를 안 가린다.
	# 도전방(블랙아웃 런)도 상단 · 하단 밴드가 바닥의 가시 함정을 통째로 가렸다(2026-08-15 보고).
	# 도전은 지형 판독이 생사라 자막 인지보다 바닥 시야가 우선.
	var holder := Control.new()
	if host._camera_mode == "FIXED" or host.challenge.challenge_active or GameState.current_route_challenge:
		holder.set_anchors_preset(Control.PRESET_TOP_WIDE)
		holder.offset_top = 100.0
		holder.offset_bottom = 300.0
	else:
		holder.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		holder.offset_top = -320.0
		holder.offset_bottom = -112.0
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_stack_layer.add_child(holder)
	_subtitle_stack_box = VBoxContainer.new()
	_subtitle_stack_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	# END · 새 대사가 band 하단(시선 가까이)에 붙고 기존 줄은 위로 밀려 쌓인다.
	_subtitle_stack_box.alignment = BoxContainer.ALIGNMENT_END
	_subtitle_stack_box.add_theme_constant_override("separation", 6)
	holder.add_child(_subtitle_stack_box)

# 자막창 흔들림은 완전 제거됨(2026-08-14 2차: 잠깐의 등장 떨림조차 "글씨를 읽을 수 없다" 반려).
# 통신 두절 톤은 14-1 후반의 대사 조기 끊김(_show_veil_subtitle duration 캡)이 담당한다.
func _show_veil_subtitle(message: String, duration: float, _plain_prefix: bool = false, fast_in: bool = false) -> void:
	SfxPlayer.play("veil_subtitle_in")
	_ensure_subtitle_stack()
	# 14-1 가짜 클리어 이후(라이벌이 렌더를 쥔 구간) · 내 VEIL 목소리는 짧게 끊긴다.
	# 온전한 문장은 보라색(라이벌)만 나온다(사용자 2026-08-14). 정보 전달은 시각 tell이 담당.
	# 자막 흔들림/지직임은 전부 제거 · 가독성 우선(사용자 2026-08-14 2차: "글씨를 읽을 수 없다").
	var choked: bool = host.rival_director != null and host.rival_director._rival_phase >= 2 and not host.goal_reached
	if choked:
		duration = minf(duration, 1.4)
	# 어두운 반투명 pill 배경 · 게임 화면 위에서 또렷하게(사용자: 대사 인지 안 됨).
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.09, 0.82)
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	var pill := _build_speaker_pill("VEIL", Color(0.42, 0.86, 1.0), message, Color(0.90, 0.96, 1.0), sb)
	_subtitle_stack_box.add_child(pill)
	var tw := pill.create_tween()
	tw.tween_property(pill, "modulate:a", 1.0, 0.12 if fast_in else 0.3)
	# 타이핑 시간만큼 유지 연장(읽을 시간 보존). 14-1 억압 대사는 연장 없음 · 타이핑 도중
	# 끊기는 것 자체가 통신 두절 연출.
	tw.tween_interval(duration if choked else duration + _subtitle_type_time(message))
	tw.tween_property(pill, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func() -> void:
		if is_instance_valid(pill):
			pill.queue_free()
	)

# §7 라이벌 VEIL 자막 · 내 VEIL(_show_veil_subtitle, 시안)과 시각적으로 구별. 바이올렛 + 화자 불명("?").
# 라이벌은 다른 존재라 아직 "VEIL"로 이름 붙지 않는다(§2 정체는 막이 진행되며 한 겹씩 벗겨짐). 대사=플레이스홀더.
func _show_rival_subtitle(message: String, duration: float) -> void:
	SfxPlayer.play("veil_subtitle_in")
	# 대사 동기 화면 연출 없음 · 발화마다 화면이 번쩍이는 게 과했다(사용자 2026-08-14 2차,
	# 쿨다운 마이크로 글리치도 반려). 글리치·플래시는 구조 비트(P2 진입·가짜 클리어 찢김)에만.
	_ensure_subtitle_stack()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.02, 0.11, 0.86)   # 어두운 바이올렛 pill
	sb.set_corner_radius_all(7)
	sb.border_color = Color(0.55, 0.30, 0.95, 0.85)
	sb.set_border_width_all(1)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	var pill := _build_speaker_pill("?", Color(0.85, 0.50, 1.0), message, Color(0.92, 0.84, 1.0), sb)
	_subtitle_stack_box.add_child(pill)
	var tw := pill.create_tween()
	tw.tween_property(pill, "modulate:a", 1.0, 0.35)
	tw.tween_interval(duration + _subtitle_type_time(message))
	tw.tween_property(pill, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func() -> void:
		if is_instance_valid(pill):
			pill.queue_free()
	)

# 자막 pill 공통 빌더 · 화자명과 대사를 분리해 색·아웃라인·구분선으로 구별(화자 "?"·"VEIL"이
# 대사와 붙어 문장처럼 읽힌다는 피드백 2026-08-11). 화자명=진한 고유색, 대사=밝은 본문색.
func _build_speaker_pill(speaker: String, sp_color: Color, message: String, msg_color: Color, sb: StyleBoxFlat) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", sb)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.modulate.a = 0.0
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	pill.add_child(hb)
	var name_l := Label.new()
	name_l.text = speaker
	name_l.add_theme_font_size_override("font_size", 20)
	name_l.add_theme_color_override("font_color", sp_color)
	name_l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	name_l.add_theme_constant_override("outline_size", 6)
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(name_l)
	var divider := ColorRect.new()
	divider.color = Color(sp_color.r, sp_color.g, sp_color.b, 0.55)
	divider.custom_minimum_size = Vector2(2.0, 20.0)
	divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(divider)
	var msg_l := Label.new()
	msg_l.text = message
	msg_l.add_theme_font_size_override("font_size", 20)
	msg_l.add_theme_color_override("font_color", msg_color)
	msg_l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	msg_l.add_theme_constant_override("outline_size", 4)
	# 타자기 출력 · 문장이 한 번에 턱 뜨는 게 어색하다는 피드백(2026-08-14). 글자 단위로 흘려
	# 쓴다. pill 크기는 전체 텍스트 기준이라(visible_characters는 렌더만 자름) 레이아웃 안 튐.
	msg_l.visible_characters = 0
	var total_chars: int = message.length()
	var type_tw := msg_l.create_tween()
	type_tw.tween_interval(0.15)
	# 큐빅 in-out · 시작·끝만 타자기 체감, 중간은 가속(갤러리 2026-08-25 "등속일 필요 없다").
	type_tw.tween_method(func(v: float) -> void:
		if is_instance_valid(msg_l):
			msg_l.visible_characters = int(v)
	, 0.0, float(total_chars), _subtitle_type_time(message)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	hb.add_child(msg_l)
	return pill

# 타자기 소요 시간 · 글자당 16ms, 0.2~0.85s 클램프(2026-08-25 가속 개편 · 큐빅 in-out과 한 세트).
# 표시 유지 시간 연장에도 같은 값을 쓴다.
func _subtitle_type_time(message: String) -> float:
	return clampf(float(message.length()) * 0.016, 0.2, 0.85)

# 화면에 떠있는 모든 자막 일괄 폐기. ARCTURUS 문서 진입처럼 화면을 깨끗이 비워야
# 하는 상황에서 호출. paused 동안 멈춘 fade-out이 outro 자막 위에 잔재로 남는 문제
# 차단(사용자 보고).
func _purge_subtitles() -> void:
	if _subtitle_stack_layer != null and is_instance_valid(_subtitle_stack_layer):
		_subtitle_stack_layer.queue_free()
	_subtitle_stack_layer = null
	_subtitle_stack_box = null

# 컷씬 대사(2026-08-23 사용자: "스토리용 대사는 온전히 집중할 환경") · 세계 일시정지 +
# 한 줄씩 진행 + 건너뛰기. 구조/스토리 비트 전용(전투 중 콜아웃·조언은 기존 자막 유지).
# lines = [{who: "rival"/"veil", text}]. 이미 컷씬이 떠 있으면 그 뒤에 줄을 잇는다(중복 정지 방지).
func _play_story_dialogue(lines: Array, on_done: Callable = Callable(), showcase: Control = null) -> void:
	if not host.is_inside_tree():
		if showcase != null:
			showcase.queue_free()
		return
	if StoryDialogue.active != null and is_instance_valid(StoryDialogue.active):
		StoryDialogue.active.append_lines(lines)
		if on_done.is_valid():
			StoryDialogue.active.finished.connect(on_done, CONNECT_ONE_SHOT)
		if showcase != null:
			showcase.queue_free()   # 이미 열린 컷씬에 합류 · 쇼케이스는 첫 개설자만
		return
	_purge_subtitles()   # 떠 있던 전투 자막이 컷씬 위에 겹치지 않게
	var dlg := StoryDialogue.new()
	dlg.open(lines)
	dlg.showcase = showcase
	if on_done.is_valid():
		dlg.finished.connect(on_done, CONNECT_ONE_SHOT)
	host.add_child(dlg)

# 보스전 전용 강조 자막 · 일반 _show_veil_subtitle보다 큰 폰트 + 어두운 박스 배경 +
# 색상으로 위험도 차등화. 화면 중앙 위쪽에 배치해 폭발 효과/총알 위에서도 인지 가능.
func _show_boss_alert(message: String, color: Color, duration: float) -> void:
	SfxPlayer.play("boss_alert_text")
	# 절대 size 1280로 좌측 치우침 발생하던 문제 · anchor preset만으로 화면 폭 채움.
	var msg_layer := CanvasLayer.new()
	msg_layer.layer = 22
	host.add_child(msg_layer)
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_TOP_WIDE)
	holder.offset_top = 96.0
	holder.offset_bottom = 200.0
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	msg_layer.add_child(holder)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.08, 0.88)
	sb.border_color = color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	holder.add_child(panel)
	var l := Label.new()
	l.text = "VEIL   " + message
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(l)
	# 살짝 스케일 인 + 페이드 인/아웃
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.92, 0.92)
	var tw := panel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.25)
	tw.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.3).set_trans(Tween.TRANS_BACK)
	tw.chain().tween_interval(duration)
	tw.chain().tween_property(panel, "modulate:a", 0.0, 0.5)
	tw.chain().tween_callback(msg_layer.queue_free)

func _show_wave_banner(text: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 22
	host.add_child(layer)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_color_override("font_color", Color(0.95, 0.85, 0.30))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 5)
	l.position = Vector2(140, 200)
	l.size = Vector2(1000, 50)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	layer.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.4)
	tw.tween_interval(1.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(layer.queue_free)
