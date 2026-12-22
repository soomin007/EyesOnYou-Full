class_name SettingsAvTab
extends MarginContainer

# 설정 창의 그래픽 / 사운드 탭. 전체화면, 창 크기, 숨은 스킨, 볼륨.

func _init() -> void:
	name = "그래픽 / 사운드"
	add_theme_constant_override("margin_left", 16)
	add_theme_constant_override("margin_right", 16)
	add_theme_constant_override("margin_top", 18)
	add_theme_constant_override("margin_bottom", 18)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	add_child(v)

	v.add_child(_make_display_section())

	# 숨은 스킨 토글 · 해금한 사람에게만 보인다(비해금자에겐 스포일러라 숨김).
	# 황금 3처치/코나미로 해금되면 캐릭터가 시작부터 시안 틴트라 "왜 파랗지?" 혼란이
	# 있었음(사용자 2026-08-12) · 해금은 유지한 채 입을지만 고른다.
	if GameState.alt_skin_unlocked:
		var skin_section := VBoxContainer.new()
		skin_section.add_theme_constant_override("separation", 10)
		v.add_child(skin_section)
		skin_section.add_child(SettingsWidgets.header("캐릭터"))
		var sk_row := HBoxContainer.new()
		sk_row.add_theme_constant_override("separation", 14)
		var sk_l := Label.new()
		sk_l.text = "숨겨진 색 (황금 보상)"
		sk_l.custom_minimum_size = Vector2(180, 28)
		sk_l.add_theme_font_size_override("font_size", 14)
		sk_l.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
		sk_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sk_row.add_child(sk_l)
		_skin_toggle = CheckButton.new()
		_skin_toggle.button_pressed = GameState.alt_skin_enabled
		_skin_toggle.text = "켜짐" if GameState.alt_skin_enabled else "꺼짐"
		_skin_toggle.add_theme_font_size_override("font_size", 14)
		_skin_toggle.toggled.connect(_on_skin_toggled)
		sk_row.add_child(_skin_toggle)
		skin_section.add_child(sk_row)

	var section_b := VBoxContainer.new()
	section_b.add_theme_constant_override("separation", 10)
	v.add_child(section_b)
	section_b.add_child(SettingsWidgets.header("사운드"))
	section_b.add_child(_make_volume_row("배경음 볼륨", "bgm"))
	section_b.add_child(_make_volume_row("효과음 볼륨", "sfx"))

# 화면 섹션 · 전체화면 토글 + 창 크기 프리셋. 값은 GameState에 영속, apply_display_settings로 즉시 반영.
# 웹에선 창 크기를 브라우저가 정하므로 전체화면 토글과 안내만 노출.
var _fullscreen_toggle: CheckButton
var _auto_fs_toggle: CheckButton
var _skin_toggle: CheckButton
var _size_buttons: Array = []

func _make_display_section() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(SettingsWidgets.header("화면"))

	var fs_row := HBoxContainer.new()
	fs_row.add_theme_constant_override("separation", 14)
	var fs_l := Label.new()
	fs_l.text = "전체화면"
	fs_l.custom_minimum_size = Vector2(140, 28)
	fs_l.add_theme_font_size_override("font_size", 14)
	fs_l.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	fs_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fs_row.add_child(fs_l)
	_fullscreen_toggle = CheckButton.new()
	_fullscreen_toggle.button_pressed = GameState.fullscreen
	_fullscreen_toggle.text = "켜짐" if GameState.fullscreen else "꺼짐"
	_fullscreen_toggle.add_theme_font_size_override("font_size", 14)
	_fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	fs_row.add_child(_fullscreen_toggle)
	v.add_child(fs_row)

	# 자동 전체화면 · 입력 시 자동으로 전체화면 전환(모바일 웹에서 브라우저 UI로 화면 잘림 완화).
	# OrientationGuard._input이 이 설정을 보고 입력마다(전체화면 아닐 때) 재시도한다.
	var af_row := HBoxContainer.new()
	af_row.add_theme_constant_override("separation", 14)
	var af_l := Label.new()
	af_l.text = "입력 시 자동 전체화면"
	af_l.custom_minimum_size = Vector2(180, 28)
	af_l.add_theme_font_size_override("font_size", 14)
	af_l.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	af_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	af_row.add_child(af_l)
	_auto_fs_toggle = CheckButton.new()
	_auto_fs_toggle.button_pressed = GameState.auto_fullscreen
	_auto_fs_toggle.text = "켜짐" if GameState.auto_fullscreen else "꺼짐"
	_auto_fs_toggle.add_theme_font_size_override("font_size", 14)
	_auto_fs_toggle.toggled.connect(_on_auto_fullscreen_toggled)
	af_row.add_child(_auto_fs_toggle)
	v.add_child(af_row)

	# 웹: 창 크기는 브라우저 캔버스가 정함 → 프리셋 버튼 없이 안내만.
	if OS.has_feature("web"):
		var web_note := Label.new()
		web_note.text = "창 크기는 브라우저 창에 맞춰져요. 전체화면은 위 토글로 전환하세요."
		web_note.add_theme_font_size_override("font_size", 13)
		web_note.add_theme_color_override("font_color", Color(0.62, 0.72, 0.85))
		web_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(web_note)
		return v

	var size_l := Label.new()
	size_l.text = "창 크기"
	size_l.add_theme_font_size_override("font_size", 14)
	size_l.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	v.add_child(size_l)
	# 6종으로 늘어 한 줄이 패널 폭을 넘는다 · 3열 그리드로.
	var size_row := GridContainer.new()
	size_row.columns = 3
	size_row.add_theme_constant_override("h_separation", 10)
	size_row.add_theme_constant_override("v_separation", 8)
	v.add_child(size_row)
	_size_buttons.clear()
	for i in GameState.WINDOW_SIZES.size():
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(140, 36)
		btn.add_theme_font_size_override("font_size", 14)
		btn.pressed.connect(_on_window_size_pressed.bind(i))
		size_row.add_child(btn)
		_size_buttons.append(btn)
	_refresh_size_buttons()
	# 에디터 임베드 미리보기는 창 리사이즈를 막는다("Embedded window can't be resized").
	# 내보낸 빌드에선 즉시 적용되므로, 에디터에서 돌릴 때만 안내를 띄운다(최종 빌드엔 안 보임).
	if OS.has_feature("editor"):
		var ed_note := Label.new()
		ed_note.text = "에디터 미리보기는 임베드 창이라 크기가 안 바뀔 수 있어요. 내보낸 빌드에선 바로 적용돼요."
		ed_note.add_theme_font_size_override("font_size", 12)
		ed_note.add_theme_color_override("font_color", Color(0.78, 0.7, 0.5))
		ed_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(ed_note)
	return v

# 창 크기 버튼 라벨·색·활성 상태 갱신. 선택=● 강조, 전체화면이면 전체 비활성(창 크기 무의미).
func _refresh_size_buttons() -> void:
	var fs: bool = GameState.fullscreen
	# 현재 모니터 해상도보다 큰 창 크기는 목록에서 숨긴다(사용자 2026-08-25).
	var screen: Vector2i = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	for i in _size_buttons.size():
		var btn: Button = _size_buttons[i] as Button
		if btn == null:
			continue
		var sz: Vector2i = GameState.WINDOW_SIZES[i]
		btn.visible = sz.x <= screen.x and sz.y <= screen.y
		var selected: bool = (i == GameState.window_size_index)
		btn.text = "%s  %d × %d" % ["●" if selected else "○", sz.x, sz.y]
		btn.disabled = fs
		var col: Color = Color(0.5, 0.55, 0.62) if fs else (Color(0.96, 0.92, 0.55) if selected else Color(0.85, 0.88, 0.92))
		btn.add_theme_color_override("font_color", col)

func _on_fullscreen_toggled(pressed: bool) -> void:
	GameState.fullscreen = pressed
	if _fullscreen_toggle != null:
		_fullscreen_toggle.text = "켜짐" if pressed else "꺼짐"
	GameState.apply_display_settings()
	GameState.save_settings()
	SfxPlayer.play("ui_slider_tick")
	_refresh_size_buttons()

func _on_auto_fullscreen_toggled(pressed: bool) -> void:
	GameState.auto_fullscreen = pressed
	if _auto_fs_toggle != null:
		_auto_fs_toggle.text = "켜짐" if pressed else "꺼짐"
	GameState.save_settings()
	SfxPlayer.play("ui_slider_tick")

# 숨은 스킨(대체 색) 입기 토글: 해금 플래그는 건드리지 않는다. 살아있는 플레이어가 있으면
# 즉시 반영. "다음 스테이지부터"는 안 바뀐 걸로 오인됨(사용자 2026-08-16).
func _on_skin_toggled(pressed: bool) -> void:
	GameState.alt_skin_enabled = pressed
	if _skin_toggle != null:
		_skin_toggle.text = "켜짐" if pressed else "꺼짐"
	var p := get_tree().get_first_node_in_group("player")
	if p != null and p.has_method("refresh_alt_skin"):
		p.call("refresh_alt_skin")
	GameState.save_settings()
	SfxPlayer.play("ui_slider_tick")

func _on_window_size_pressed(index: int) -> void:
	GameState.window_size_index = index
	GameState.apply_display_settings()
	GameState.save_settings()
	SfxPlayer.play("ui_slider_tick")
	_refresh_size_buttons()

func _make_volume_row(label_text: String, kind: String) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(140, 28)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(l)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.custom_minimum_size = Vector2(280, 28)
	slider.value = GameState.bgm_volume if kind == "bgm" else GameState.sfx_volume
	slider.value_changed.connect(_on_volume_changed.bind(kind))
	hb.add_child(slider)
	return hb

func _on_volume_changed(value: float, kind: String) -> void:
	SfxPlayer.play("ui_slider_tick")
	if kind == "bgm":
		GameState.bgm_volume = value
		# BGM autoload · 배경음 볼륨 즉시 반영(다음 트랙 전환까지 기다리지 않게).
		BgmPlayer.refresh_volume()
	else:
		GameState.sfx_volume = value
		# SfxPlayer._target_db()가 매 play 호출 시 GameState.sfx_volume 참조 · 즉시 반영.
	GameState.save_settings()
