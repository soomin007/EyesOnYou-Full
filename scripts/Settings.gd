extends Control

# 설정 창의 껍데기. 여기에는 창 모양과 크기 맞춤, 탭 전환, 포커스 이동, 닫기만 있다.
# 탭 내용은 scripts/settings/Settings*Tab.gd, 제목과 버튼 모양은 scripts/settings/SettingsWidgets.gd 에 있다.
# 새 탭은 MarginContainer 를 잇는 스크립트를 하나 만들고(노드 이름 = 탭 제목) _ready 에서 끼운다.

signal closed

var dim: ColorRect
var panel: PanelContainer
var tabs: TabContainer
var keybind_tab: SettingsKeybindTab
var data_tab: SettingsDataTab

# 위/아래 포커스 hold 연속 이동 (사용자 피드백: "쭉 누르고 있어도 드르륵").
# 사용자 후속: 속도 좀 더 늦게 · 0.06 → 0.18로.
const NAV_INITIAL_DELAY: float = 0.4
const NAV_REPEAT_INTERVAL: float = 0.18
var nav_dir: int = 0
var nav_hold_t: float = 0.0
var nav_repeat_t: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(center)

	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 580)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.07, 0.08, 0.10, 0.98)
	panel_style.border_color = Color(0.55, 0.62, 0.78, 0.55)
	panel_style.set_border_width_all(1)
	panel_style.content_margin_left = 36
	panel_style.content_margin_right = 36
	panel_style.content_margin_top = 32
	panel_style.content_margin_bottom = 32
	panel_style.corner_radius_top_left = 6
	panel_style.corner_radius_top_right = 6
	panel_style.corner_radius_bottom_left = 6
	panel_style.corner_radius_bottom_right = 6
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	panel.add_child(v)

	var title := Label.new()
	title.text = "설정"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	v.add_child(title)

	var divider := ColorRect.new()
	divider.color = Color(0.55, 0.62, 0.78, 0.30)
	divider.custom_minimum_size = Vector2(0, 1)
	v.add_child(divider)

	var tab_hint := Label.new()
	tab_hint.text = "탭 전환: Q / E   (패드: LB / RB)"
	tab_hint.add_theme_font_size_override("font_size", 12)
	tab_hint.add_theme_color_override("font_color", Color(0.55, 0.65, 0.78))
	v.add_child(tab_hint)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.custom_minimum_size = Vector2(0, 380)
	# 위쪽 탭 헤더는 포커스 받지 않게 · 사용자: "포커스가 위로 올라가지 않게".
	# 탭 전환은 Q/E (패드 LB/RB)로만.
	tabs.focus_mode = Control.FOCUS_NONE
	v.add_child(tabs)

	keybind_tab = SettingsKeybindTab.new()
	data_tab = SettingsDataTab.new()
	# 탭 내용을 ScrollContainer로 감싼다 · 작은 화면(모바일 확대)에서 탭 영역이 짧아져도 내용이 잘리지
	# 않고 스크롤된다. TabContainer 탭 제목 = 자식 노드 이름이라 _scroll_wrap이 이름을 보존한다.
	tabs.add_child(_scroll_wrap(keybind_tab))
	tabs.add_child(_scroll_wrap(SettingsAvTab.new()))
	tabs.add_child(_scroll_wrap(SettingsAccessTab.new()))
	tabs.add_child(_scroll_wrap(data_tab))
	tabs.add_child(_scroll_wrap(SettingsCreditsTab.new(self)))
	# 디버그 탭은 잠금 해제(GameState.debug_unlocked) 시에만 노출.
	# 잠금 해제는 Title 화면에서 비밀 키 시퀀스 "snu" 입력으로.
	if GameState.debug_unlocked:
		tabs.add_child(_scroll_wrap(SettingsDebugTab.new(self, data_tab)))

	var divider2 := ColorRect.new()
	divider2.color = Color(0.55, 0.62, 0.78, 0.30)
	divider2.custom_minimum_size = Vector2(0, 1)
	v.add_child(divider2)

	var bottom_hb := HBoxContainer.new()
	bottom_hb.alignment = BoxContainer.ALIGNMENT_END
	bottom_hb.add_theme_constant_override("separation", 12)
	v.add_child(bottom_hb)
	var btn_reset := SettingsWidgets.secondary_button("기본값으로")
	btn_reset.pressed.connect(keybind_tab.reset_to_default)
	bottom_hb.add_child(btn_reset)
	var btn_close := SettingsWidgets.primary_button("닫기")
	btn_close.pressed.connect(_on_close_pressed)
	bottom_hb.add_child(btn_close)

	keybind_tab.refresh_buttons()
	# 진입 시 첫 키바인드 버튼에 포커스 잡기 (1s 락아웃 · 메뉴 연타 사고 방지).
	# arm_focus_with_delay가 host 아래 Button들에 ui_focus/ui_confirm SFX도 자동 wire.
	GameState.arm_focus_with_delay(self, keybind_tab.first_button())
	# 패널을 화면 크기에 맞춘다(모바일 확대에서 닫기 버튼 잘림 방지). content_scale_factor는
	# OrientationGuard가 한 프레임 뒤 적용할 수 있어 size_changed로도 재적용.
	get_viewport().size_changed.connect(_fit_to_viewport)
	_fit_to_viewport.call_deferred()

# 탭 내용을 세로 스크롤 컨테이너로 감싼다 · 작은 화면에서 탭 영역이 짧아도 내용을 스크롤로 볼 수 있게.
# TabContainer 탭 제목은 자식 노드 이름이라 원래 이름을 스크롤 컨테이너로 옮겨 보존한다.
func _scroll_wrap(content: Control) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.name = content.name
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(content)
	return sc

# 패널을 현재 화면(뷰포트)에 맞춘다. 모바일 확대(content_scale_factor)에서 논리 화면이 작아지면
# 고정 크기 패널(760×580)이 화면을 넘겨 아래(닫기 버튼)가 잘렸다. 폭은 캡, 세로는 탭 최소높이를 줄여
# 내용 총합이 화면을 안 넘게 한다(패널 높이는 내용이 결정 → 항상 화면 안). 데스크톱은 기존과 동일(탭 380).
var _last_fit_vp: Vector2 = Vector2.ZERO

func _fit_to_viewport() -> void:
	if panel == null:
		return
	var vs: Vector2 = get_viewport_rect().size
	if vs == _last_fit_vp:
		return
	_last_fit_vp = vs
	# 폭 캡(세로 높이 floor는 0 → 내용이 높이를 결정하게, 안 그러면 580 floor가 작은 화면서 잘림 유발).
	panel.custom_minimum_size = Vector2(minf(760.0, maxf(vs.x - 24.0, 300.0)), 0.0)
	# 탭 최소높이 = 화면높이 - 고정요소(~286: 제목/구분선/힌트/버튼바/여백/separation). 130~380 클램프.
	if tabs != null:
		tabs.custom_minimum_size.y = clampf(vs.y - 286.0, 130.0, 380.0)

func _process(delta: float) -> void:
	# content_scale_factor를 OrientationGuard가 프레임 뒤 바꿀 수 있어 매 프레임 패널 맞춤 재확인
	# (_fit_to_viewport는 뷰포트 크기 변화 시에만 실제 재배치 → 저렴).
	_fit_to_viewport()
	# 위/아래 hold 연속 이동 · Godot 기본 ui_up/down은 echo로 자동 반복되지 않음.
	if keybind_tab.is_capturing():
		return
	# 포커스 가드 · 포커스가 설정창 밖(뒤 메뉴 버튼 등)으로 새면 즉시 현재 탭으로 회수.
	# (사용자 보고: 설정창이 떠 있는데 뒤 메뉴가 선택되던 누수.) focus가 null인 경우는
	# 진입 직후 arm_focus_with_delay의 1초 락아웃이라 건드리지 않는다.
	var fo: Control = get_viewport().gui_get_focus_owner()
	if fo != null and not is_ancestor_of(fo):
		_focus_first_in_current_tab()
		return
	var new_dir: int = 0
	if Input.is_action_pressed("ui_up"):
		new_dir = -1
	elif Input.is_action_pressed("ui_down"):
		new_dir = 1
	if new_dir != nav_dir:
		nav_dir = new_dir
		nav_hold_t = 0.0
		nav_repeat_t = NAV_INITIAL_DELAY
		return
	if nav_dir == 0:
		return
	nav_hold_t += delta
	nav_repeat_t -= delta
	if nav_hold_t >= NAV_INITIAL_DELAY and nav_repeat_t <= 0.0:
		_step_focus_vertical(nav_dir)
		nav_repeat_t = NAV_REPEAT_INTERVAL

func _step_focus_vertical(dir: int) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null or not (focused is Control):
		return
	var ctrl: Control = focused as Control
	var side: int = SIDE_TOP if dir < 0 else SIDE_BOTTOM
	var nb: Control = ctrl.find_valid_focus_neighbor(side)
	if nb != null:
		nb.grab_focus()

# 현재 탭의 첫 조작 가능한 컨트롤로 포커스를 옮긴다. 탭 전환(Q/E) 직후 호출 · 안 그러면
# 포커스가 이전 탭(숨겨진 키바인드 버튼 등)에 남아 키보드 네비가 안 되고 뒤 메뉴로 새어나간다.
func _focus_first_in_current_tab() -> void:
	if tabs == null:
		return
	var content: Control = tabs.get_current_tab_control()
	if content == null:
		return
	var target: Control = _first_focusable(content)
	if target != null:
		target.grab_focus()

func _first_focusable(node: Node) -> Control:
	if node is Control:
		var c: Control = node as Control
		if c.visible and c.focus_mode != Control.FOCUS_NONE and not (c is Button and (c as Button).disabled):
			return c
	for child in node.get_children():
		var found: Control = _first_focusable(child)
		if found != null:
			return found
	return null

func _input(event: InputEvent) -> void:
	# 디버그 문서 열람 중엔 오버레이가 입력을 갖는다 · 설정의 ESC 닫기·탭 전환이 밑에서 먹지 않게.
	if get_node_or_null("DebugDoc") != null:
		return
	# 새 키를 받는 중이면 입력을 조작법 탭이 갖는다. 그 외엔 Q/E or LB/RB로 탭 전환 가능.
	if keybind_tab.is_capturing():
		keybind_tab.capture_input(event)
		return
	# ESC/뒤로 = 닫기 (최우선). 캡쳐 중 ESC는 조작법 탭이 캡쳐 취소로 처리하므로 여기까지 오지 않는다.
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_close_pressed()
		return
	var tab_dir: int = 0
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_Q:
				tab_dir = -1
			elif ke.keycode == KEY_E:
				tab_dir = 1
	elif event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			if jb.button_index == JOY_BUTTON_LEFT_SHOULDER:
				tab_dir = -1
			elif jb.button_index == JOY_BUTTON_RIGHT_SHOULDER:
				tab_dir = 1
	if tab_dir != 0 and tabs != null:
		# 탭을 떠나면 초기화 무장 해제 · 다른 탭에서 돌아왔을 때 확인 문구가 남아있지 않게.
		data_tab.disarm_reset()
		var n: int = tabs.get_tab_count()
		if n > 0:
			tabs.current_tab = (tabs.current_tab + tab_dir + n) % n
			# 새 탭의 첫 컨트롤로 포커스 이동 · 모든 탭에서 키보드 네비가 되고 포커스가 안 샌다.
			_focus_first_in_current_tab()
		get_viewport().set_input_as_handled()
		return

func _on_close_pressed() -> void:
	emit_signal("closed")
