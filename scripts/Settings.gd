extends Control

# 설정 창의 껍데기. 여기에는 창 모양과 크기 맞춤, 탭 전환, 포커스 이동, 닫기만 있다.
# 왼쪽에 탭 이름이 세로로 서고 오른쪽 판에 고른 탭의 내용이 뜬다. 일시정지 화면과 같은 구도다.
# 탭 이름이 길어지는 언어에서도 옆으로 밀려나지 않도록 가로 탭 대신 세로 목록을 쓴다.
# 탭 내용은 scripts/settings/Settings*Tab.gd 에 있고, 줄과 버튼과 토글과 슬라이더의 모양은
# scripts/settings/SettingsWidgets.gd 한 곳에서 정한다.
# 새 탭은 MarginContainer 를 잇는 스크립트를 하나 만들고 _ready 에서 _add_tab 으로 제목과 함께 끼운다.

signal closed

var panel: PanelContainer
var tabs: TabContainer
var keybind_tab: SettingsKeybindTab
var data_tab: SettingsDataTab

var _side: VBoxContainer = null      # 제목과 탭 이름
var _title: Label = null
var _names: Array = []               # 탭 이름 버튼. 순서는 tabs 의 자식과 같다
var _hint: UiHint = null
var _close: Button = null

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

	_paint_back()

	_side = UiKit.column(UiKit.S1)
	add_child(_side)
	_title = UiKit.label("설정", UiKit.DISPLAY if not OrientationGuard.is_touch_device() else UiKit.HEAD, UiKit.TEXT, 2)
	_side.add_child(_title)
	_side.add_child(UiKit.gap(UiKit.S5 if not OrientationGuard.is_touch_device() else UiKit.S2))

	# 좌우 여백의 나머지는 탭이 가진다(SettingsWidgets.tab_body). 강철판은 가장자리의 홈까지 비워야 고른 줄의 등이 홈에 걸치지 않는다
	var rim: float = 9.0 if UiKit.steel() else 0.0
	panel = UiKit.panel(UiKit.S3 + rim, UiKit.S4 + rim)
	add_child(panel)
	tabs = TabContainer.new()
	tabs.tabs_visible = false
	tabs.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.add_child(tabs)

	keybind_tab = SettingsKeybindTab.new()
	data_tab = SettingsDataTab.new()
	_add_tab("조작법", keybind_tab)
	_add_tab("화면과 소리", SettingsAvTab.new())
	# 말을 바꾸면 화면을 처음부터 다시 짜야 하므로, 타이틀에서 연 설정에만 언어 줄이 있다.
	var host: Node = get_parent()
	_add_tab("접근성", SettingsAccessTab.new(Callable(host, "open_language") if host != null and host.has_method("open_language") else Callable()))
	_add_tab("진행 기록", data_tab)
	_add_tab("크레딧", SettingsCreditsTab.new(self))
	# 디버그 탭은 잠금 해제(GameState.debug_unlocked) 시에만 노출.
	# 잠금 해제는 Title 화면에서 비밀 키 시퀀스 "snu" 입력으로.
	if GameState.debug_unlocked:
		_add_tab("디버그", SettingsDebugTab.new(self, data_tab))
	tabs.tab_changed.connect(_light_names)
	_light_names(0)

	_close = UiKit.button("닫기", UiKit.NORMAL, UiKit.BODY, 140.0)
	_close.pressed.connect(_on_close_pressed)
	UiKit.hover_focus(_close)
	add_child(_close)

	if not OrientationGuard.is_touch_device():
		_hint = UiHint.of(_hint_text(), 0.0, UiKit.NOTE)
		add_child(_hint)
		GameState.input_kind_changed.connect(_on_input_kind)

	keybind_tab.refresh_buttons()
	# 진입 시 첫 키바인드 버튼에 포커스 잡기 (1s 락아웃 · 메뉴 연타 사고 방지).
	# arm_focus_with_delay가 host 아래 Button들에 ui_focus/ui_confirm SFX도 자동 wire.
	GameState.arm_focus_with_delay(self, keybind_tab.first_button())
	# 패널을 화면 크기에 맞춘다(모바일 확대에서 닫기 버튼 잘림 방지). content_scale_factor는
	# OrientationGuard가 한 프레임 뒤 적용할 수 있어 size_changed로도 재적용.
	get_viewport().size_changed.connect(_fit_to_viewport)
	_fit_to_viewport.call_deferred()

func _hint_text() -> String:
	return "LB/RB : 탭 전환" if GameState.is_pad_mode() else "Q/E : 탭 전환"

func _on_input_kind(_kind: String) -> void:
	_hint.text = _hint_text()

# 뒤 그림. 이 게임의 주제 도형인 눈을 어두운 선으로만 크게 앉힌다. 뒤에 있던 화면은 비치지 않는다.
func _paint_back() -> void:
	var bd := UiBackdrop.new()
	add_child(bd)
	var p: MeshPainter = bd.layer()
	p.rect(0.0, 0.0, UiBackdrop.W, UiBackdrop.H, UiKit.INK)
	var c := Vector2(96.0, 640.0)
	var line: Color = UiKit.EDGE.lerp(UiKit.INK, 0.35)
	UiInk.iris(p, c, [[0.0, 0.55], [210.0, 0.30], [430.0, 0.0]], UiKit.PLATE)
	for r in [[96.0, 2.0], [176.0, 1.2], [262.0, 2.6], [352.0, 1.2]]:
		var pts: PackedVector2Array = PackedVector2Array()
		for k in 97:
			pts.append(c + Vector2.from_angle(TAU * float(k) / 96.0) * float(r[0]))
		UiInk.stroke(p, pts, float(r[1]), line)
	for k in 48:
		var d := Vector2.from_angle(TAU * float(k) / 48.0)
		UiInk.stroke(p, PackedVector2Array([c + d * 262.0, c + d * (290.0 if k % 4 == 0 else 274.0)]), 1.6, line)
	p.commit(bd.root, 0)

# 탭 하나를 더한다. 내용은 스크롤 컨테이너로 감싼다. 작은 화면에서 자리가 짧아도 밀어서 끝까지 볼 수 있다.
func _add_tab(title: String, content: Control) -> void:
	var sc: ScrollContainer = UiKit.scroll()
	sc.name = content.name
	sc.follow_focus = true
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(content)
	tabs.add_child(sc)
	var first: Control = _first_focusable(content)
	if first != null:
		first.focus_entered.connect(func() -> void: _show_head.call_deferred(sc, first))
	var b: Button = UiKit.button(title, UiKit.QUIET)
	# 탭 이름은 초점을 받지 않는다(사용자: "포커스가 위로 올라가지 않게"). 글쇠로는 Q/E, 패드로는 LB/RB 로 바꾼다.
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_go_tab.bind(tabs.get_tab_count() - 1))
	_side.add_child(b)
	_names.append(b)

# 지금 탭의 이름만 눌린 채 걸려 있는 누름쇠다. 시안 등은 초점의 표시이므로 여기서는 켜지 않는다.
func _light_names(now: int) -> void:
	for k in _names.size():
		var b: Button = _names[k]
		var box: StyleBox = UiKit.held(UiKit.S4, UiKit.S2)
		var none := StyleBoxEmpty.new()
		none.content_margin_left = UiKit.S4
		none.content_margin_right = UiKit.S4
		b.add_theme_stylebox_override("normal", box if k == now else none)
		b.add_theme_color_override("font_color", UiKit.TEXT if k == now else UiKit.SOFT)

func _go_tab(k: int) -> void:
	if k == tabs.current_tab or keybind_tab.is_capturing():
		return
	# 탭을 떠나면 초기화 무장 해제. 다른 탭에서 돌아왔을 때 확인 문구가 남아 있지 않게 한다.
	data_tab.disarm_reset()
	tabs.current_tab = k
	SfxPlayer.play("ui_focus")
	# 새 탭의 첫 컨트롤로 포커스 이동. 모든 탭에서 키보드 내비가 되고 포커스가 안 샌다.
	_focus_first_in_current_tab()

# 자리와 크기를 지금 화면에 맞춘다. 폰에서는 메뉴 배율(content_scale_factor)이 한 프레임 뒤에 바뀌므로 그때 다시 부른다.
var _last_fit_vp: Vector2 = Vector2.ZERO

func _fit_to_viewport() -> void:
	if panel == null or not is_inside_tree():
		return
	var vs: Vector2 = get_viewport_rect().size
	if vs == _last_fit_vp:
		return
	_last_fit_vp = vs
	var tight: bool = vs.y < 600.0
	var m: float = 72.0 if not tight else 24.0
	var top: float = 56.0 if not tight else 20.0
	# 이름 칸은 가장 긴 이름에 맞추되 화면의 1/3 을 넘지 않는다. 넘으면 이름이 두 줄이 된다.
	var side_w: float = 208.0 if not tight else 168.0
	for b in _names:
		side_w = maxf(side_w, UiKit.text_width((b as Button).text, UiKit.BODY, 1) + UiKit.S4 * 2.0 + 4.0)
	side_w = minf(side_w, vs.x * 0.32)
	UiKit.fit(_title, side_w + UiKit.S3)   # 제목이 긴 말에서는 오른쪽 판 밑으로 들어가지 않게 글자를 줄인다
	for b in _names:
		(b as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		(b as Button).custom_minimum_size = Vector2(side_w, UiKit.touch() if not tight else 52.0)
	_side.position = Vector2(m, top)
	_side.size = Vector2(side_w, 0.0)   # 묶음은 스스로 줄어들지 않는다
	var foot: float = UiKit.touch() + (UiKit.S4 if not tight else UiKit.S2)
	var gap: float = UiKit.S6 if not tight else UiKit.S4
	panel.position = Vector2(m + side_w + gap, top)
	panel.size = Vector2(vs.x - m - panel.position.x, vs.y - top - foot - (40.0 if not tight else 12.0))
	_close.position = Vector2(vs.x - m - _close.get_combined_minimum_size().x, panel.position.y + panel.size.y + foot - UiKit.touch())
	if _hint != null:
		_hint.size.x = side_w + gap
		_hint.position = Vector2(m + UiKit.S4, _close.position.y + (UiKit.touch() - 24.0) * 0.5)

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

# 첫 줄에 서면 그 위의 제목과 설명까지 보이게 맨 위로 민다. 스크롤은 초점을 받은 것만 보이게 하므로 제목이 잘린다.
func _show_head(sc: ScrollContainer, first: Control) -> void:
	if first.get_global_rect().end.y - (sc.get_child(0) as Control).get_global_rect().position.y <= sc.size.y:
		sc.scroll_vertical = 0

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
		var n: int = tabs.get_tab_count()
		if n > 0:
			_go_tab((tabs.current_tab + tab_dir + n) % n)
		get_viewport().set_input_as_handled()
		return

func _on_close_pressed() -> void:
	emit_signal("closed")
