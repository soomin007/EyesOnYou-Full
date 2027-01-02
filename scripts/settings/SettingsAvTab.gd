class_name SettingsAvTab
extends MarginContainer

# 설정 창의 그래픽 / 사운드 탭. 전체화면, 창 크기, 요원의 스킨, 볼륨.

const GEARS: Dictionary = {"": "기본", "sky": "하늘색", "gold": "금색"}

var _gear_row: HFlowContainer = null

func _init() -> void:
	name = "Av"
	var v := SettingsWidgets.tab_body(self, UiKit.S5)

	v.add_child(_make_display_section())

	# 스킨을 하나라도 얻은 사람에게만 보이고, 얻은 것만 늘어놓는다.
	if not GameState.gears.is_empty():
		var gear := SettingsWidgets.column(UiKit.S2)
		v.add_child(gear)
		gear.add_child(SettingsWidgets.header("요원"))
		gear.add_child(UiKit.label("스킨", SettingsWidgets.read_size(), UiKit.TEXT))
		_gear_row = SettingsWidgets.wrap()
		gear.add_child(_gear_row)
		_refresh_gear_buttons()

	var section_b := SettingsWidgets.column(UiKit.S1)
	v.add_child(section_b)
	section_b.add_child(SettingsWidgets.header("소리"))
	section_b.add_child(_make_volume_row("배경 음악", "bgm"))
	section_b.add_child(_make_volume_row("효과음", "sfx"))

# 화면 섹션 · 전체화면 토글 + 창 크기 프리셋. 값은 GameState에 영속, apply_display_settings로 즉시 반영.
# 웹에선 창 크기를 브라우저가 정하므로 전체화면 토글과 안내만 노출.
var _size_row: HFlowContainer = null
var _fs_switch: UiSwitch = null

func _make_display_section() -> Control:
	var v := SettingsWidgets.column(UiKit.S1)
	v.add_child(SettingsWidgets.header("화면"))

	_fs_switch = SettingsWidgets.toggle("전체 화면", OrientationGuard.is_fullscreen_now())
	_fs_switch.toggled.connect(_on_fullscreen_toggled)
	v.add_child(_fs_switch)

	# 자동 전체화면 · 입력 시 자동으로 전체화면 전환(모바일 웹에서 브라우저 UI로 화면 잘림 완화).
	# OrientationGuard._input이 이 설정을 보고 입력마다(전체화면 아닐 때) 재시도한다.
	if OrientationGuard.is_touch_device():   # 터치할 화면이 없으면 켜도 아무 일이 없다
		var af: UiSwitch = SettingsWidgets.toggle("터치하면 전체 화면으로 바꾸기", GameState.auto_fullscreen)
		af.toggled.connect(_on_auto_fullscreen_toggled)
		v.add_child(af)

	# 웹: 창 크기는 브라우저 캔버스가 정함 → 프리셋 버튼 없이 안내만.
	if OS.has_feature("web"):
		v.add_child(SettingsWidgets.note("창 크기는 브라우저 창을 따라갑니다."))
		return v

	var pick: VBoxContainer = SettingsWidgets.column(UiKit.S2)
	v.add_child(UiKit.gap(UiKit.S1))
	v.add_child(pick)
	pick.add_child(UiKit.label("창 크기", SettingsWidgets.read_size(), UiKit.TEXT))
	_size_row = SettingsWidgets.wrap()
	pick.add_child(_size_row)
	_refresh_size_buttons()
	# 에디터 임베드 미리보기는 창 리사이즈를 막는다("Embedded window can't be resized").
	# 내보낸 빌드에선 즉시 적용되므로, 에디터에서 돌릴 때만 안내를 띄운다(최종 빌드엔 안 보임).
	if OS.has_feature("editor"):
		pick.add_child(SettingsWidgets.paragraph("에디터에서 실행하면 창 크기가 바뀌지 않을 수 있습니다.", UiKit.NOTE, UiKit.SOFT))
	return v

# 창 크기 버튼. 지금 크기에는 체크를 그려 넣는다. 전체화면이면 창 크기가 뜻이 없으므로 모두 잠근다.
func _refresh_size_buttons() -> void:
	var fs: bool = OrientationGuard.is_fullscreen_now()
	# 현재 모니터 해상도보다 큰 창 크기는 목록에서 숨긴다(사용자 2026-08-25).
	var screen: Vector2i = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	var held: int = -1
	for c in _size_row.get_children():
		if (c as Control).has_focus():
			held = int(c.get_meta("index"))
		_size_row.remove_child(c)
		c.queue_free()
	for i in GameState.WINDOW_SIZES.size():
		var sz: Vector2i = GameState.WINDOW_SIZES[i]
		if sz.x > screen.x or sz.y > screen.y:
			continue
		var btn: Button = SettingsWidgets.small("%d × %d" % [sz.x, sz.y], i == GameState.window_size_index)
		btn.set_meta("index", i)
		btn.disabled = fs
		btn.pressed.connect(_on_window_size_pressed.bind(i))
		_size_row.add_child(btn)
		if i == held:
			UiKit.focus_soon(btn)

func _on_fullscreen_toggled(pressed: bool) -> void:
	GameState.fullscreen = pressed
	GameState.apply_display_settings()
	GameState.save_settings()
	SfxPlayer.play("ui_slider_tick")
	if _size_row != null:
		_refresh_size_buttons()
	# 브라우저는 조금 뒤에 바뀌고, 다른 사이트에 끼워 넣은 화면이나 아이폰에서는 거절하기도 한다.
	get_tree().create_timer(1.0).timeout.connect(_follow_fullscreen)

func _enter_tree() -> void:
	get_window().size_changed.connect(_follow_fullscreen)

func _exit_tree() -> void:
	get_window().size_changed.disconnect(_follow_fullscreen)

# F11 이나 브라우저의 Esc 로도 전체 화면이 바뀐다. 스위치가 옛 상태로 남으면 두 번 눌러야 듣는다.
func _follow_fullscreen() -> void:
	GameState.fullscreen = OrientationGuard.is_fullscreen_now()
	if _fs_switch.button_pressed == GameState.fullscreen:
		return
	_fs_switch.follow(GameState.fullscreen)
	if _size_row != null:
		_refresh_size_buttons()

func _on_auto_fullscreen_toggled(pressed: bool) -> void:
	GameState.auto_fullscreen = pressed
	GameState.save_settings()
	SfxPlayer.play("ui_slider_tick")

# 스킨 단추. 지금 입은 것에는 체크를 그려 넣는다.
func _refresh_gear_buttons() -> void:
	var held: String = "-"
	for c in _gear_row.get_children():
		if (c as Control).has_focus():
			held = str(c.get_meta("gear"))
		_gear_row.remove_child(c)
		c.queue_free()
	for id: String in GEARS:
		if id != "" and not GameState.gears.has(id):
			continue
		var btn: Button = SettingsWidgets.small(GEARS[id], id == GameState.gear)
		btn.set_meta("gear", id)
		btn.pressed.connect(_on_gear_pressed.bind(id))
		_gear_row.add_child(btn)
		if id == held:
			UiKit.focus_soon(btn)

# 이름(Player)으로 부르면 설정 창이 스테이지의 스크립트까지 읽으므로 무리 이름으로 찾아 부른다(tools/load_order.py).
# 게임 중에 바꾸면 그 자리에서 갈아입는다. "다음 스테이지부터"로 하면 바뀌지 않은 것으로 오인된다(2026-08-16 사용자 지적).
func _on_gear_pressed(id: String) -> void:
	GameState.gear = id
	var p := get_tree().get_first_node_in_group("player")
	if p != null and p.has_method("refresh_gear"):
		p.call("refresh_gear")
	GameState.save_settings()
	SfxPlayer.play("ui_slider_tick")
	_refresh_gear_buttons()

func _on_window_size_pressed(index: int) -> void:
	GameState.window_size_index = index
	GameState.apply_display_settings()
	GameState.save_settings()
	SfxPlayer.play("ui_slider_tick")
	_refresh_size_buttons()

func _make_volume_row(label_text: String, kind: String) -> Control:
	var s: UiSlide = SettingsWidgets.slider(label_text, 0.0, 1.0, GameState.bgm_volume if kind == "bgm" else GameState.sfx_volume)
	s.bar.value_changed.connect(_on_volume_changed.bind(kind))
	return s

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
