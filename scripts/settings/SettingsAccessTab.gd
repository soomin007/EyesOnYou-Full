class_name SettingsAccessTab
extends MarginContainer

# 접근성 탭. 언어, 화면 밝기, 효과음 자막, 연출 강도. 값은 GameState에 영속, Accessibility 오버레이가 반영.

func _init(pick_language: Callable) -> void:
	name = "Access"
	var v := SettingsWidgets.tab_body(self, UiKit.S5)

	if pick_language.is_valid() and Loc.ready_langs().size() > 1:
		# 읽지 못하는 말로 켜졌을 때도 찾을 수 있게 영어 낱말을 늘 함께 적는다.
		var tongue := SettingsWidgets.column(UiKit.S2)
		v.add_child(tongue)
		tongue.add_child(SettingsWidgets.header("언어 (Language)"))
		var go: Button = SettingsWidgets.button(Loc.name_of(Loc.lang))
		go.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		go.pressed.connect(pick_language)
		tongue.add_child(go)

	var bright := SettingsWidgets.column(UiKit.S1)
	v.add_child(bright)
	bright.add_child(SettingsWidgets.header("화면 밝기"))
	bright.add_child(SettingsWidgets.note("회색 칸 여섯 개가 모두 구분되도록 맞추세요. 기본값은 100%입니다."))
	bright.add_child(_make_brightness_row())

	var back := SettingsWidgets.column(UiKit.S1)
	v.add_child(back)
	back.add_child(SettingsWidgets.header("배경 그림"))
	back.add_child(SettingsWidgets.note("배경이 산만하거나 눈이 피로하면 낮추세요. 요원과 적, 발판은 그대로 보입니다. 기본값은 100%입니다."))
	var sharp: UiSlide = SettingsWidgets.slider("또렷함", 0.5, 1.5, GameState.backdrop)
	sharp.bar.value_changed.connect(_on_backdrop_changed)
	back.add_child(sharp)

	var caps := SettingsWidgets.column(UiKit.S1)
	v.add_child(caps)
	caps.add_child(SettingsWidgets.header("효과음 자막"))
	caps.add_child(SettingsWidgets.note("적의 총소리나 폭발처럼 중요한 소리를 화면 오른쪽 위에 글로 보여 줍니다. 소리를 끄고 할 때 켜세요."))
	var cap: UiSwitch = SettingsWidgets.toggle("자막 표시", GameState.sfx_captions)
	cap.toggled.connect(_on_captions_toggled)
	caps.add_child(cap)

	# 연출 강도(2026-08-14 사용자) · 광과민·멀미 대응. 값은 GameState 영속(access/).
	var fx := SettingsWidgets.column(UiKit.S1)
	v.add_child(fx)
	fx.add_child(SettingsWidgets.header("흔들림과 번쩍임"))
	fx.add_child(SettingsWidgets.note("어지럽거나 눈이 부시면 끄세요. 꺼도 게임 규칙은 달라지지 않습니다."))
	fx.add_child(_make_fx_row("화면 흔들림", "camera"))
	fx.add_child(_make_fx_row("번쩍임과 화면 깨짐", "fx"))

func _make_fx_row(label_text: String, kind: String) -> Control:
	var t: UiSwitch = SettingsWidgets.toggle(label_text, GameState.camera_shake_enabled if kind == "camera" else GameState.screen_fx_enabled)
	t.toggled.connect(_on_fx_toggled.bind(kind))
	return t

func _on_fx_toggled(pressed: bool, kind: String) -> void:
	if kind == "camera":
		GameState.camera_shake_enabled = pressed
	else:
		GameState.screen_fx_enabled = pressed
	GameState.save_settings()
	SfxPlayer.play("ui_slider_tick")

func _make_brightness_row() -> Control:
	var s: UiSlide = SettingsWidgets.slider("밝기", 0.5, 1.5, GameState.screen_brightness, _steps())
	s.bar.value_changed.connect(_on_brightness_changed)
	return s

# 어두운 회색 여섯 칸. 밝기를 옮기는 동안 가장 어두운 칸이 바탕에서 갈라져 보이는지 바로 알 수 있다.
func _steps() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(168.0, 24.0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		c.draw_rect(Rect2(0.0, 0.0, 168.0, 24.0), Color.BLACK)
		for k in 6:
			var g: float = 0.035 + 0.045 * k * (1.0 + 0.35 * k)
			c.draw_rect(Rect2(4.0 + 27.0 * k, 4.0, 25.0, 16.0), Color(g, g, g)))
	return c

func _on_brightness_changed(value: float) -> void:
	GameState.screen_brightness = value
	Accessibility.apply()
	SfxPlayer.play("ui_slider_tick")
	GameState.save_settings()

func _on_backdrop_changed(value: float) -> void:
	GameState.backdrop = value
	BakedRoom.retune()
	SfxPlayer.play("ui_slider_tick")
	GameState.save_settings()

func _on_captions_toggled(pressed: bool) -> void:
	GameState.sfx_captions = pressed
	GameState.save_settings()
	# 켤 때 위치/모양을 보여주는 예시 한 줄.
	if pressed:
		Accessibility.preview_caption()
