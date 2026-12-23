class_name SettingsKeybindTab
extends MarginContainer

# 설정 창의 조작법 탭. 키 칸을 누르면 새 키를 받고, 받는 동안의 입력은 설정 창이 capture_input 으로 넘긴다.

# pad 는 Xbox 컨트롤러의 기본 배열이다. 슬롯에는 키와 마우스만 뜨고 패드는 늘 켜져 있다(project.godot 기본값, 되돌릴 때도 복원).
const ACTIONS: Array = [
	{"id": "move_left",  "name": "왼쪽으로 이동", "pad": "왼쪽 스틱/D-Pad"},
	{"id": "move_right", "name": "오른쪽으로 이동", "pad": "왼쪽 스틱/D-Pad"},
	{"id": "jump",       "name": "점프", "pad": "A"},
	{"id": "attack",     "name": "사격", "pad": "X/RT"},
	{"id": "dash",       "name": "대시", "pad": "B/RB"},
	{"id": "skill",      "name": "스킬 (폭발물)", "pad": "Y"},
	{"id": "pause",      "name": "일시정지", "pad": "START"},
]

const MAX_KEYS_PER_ACTION: int = 2

var capturing_action: String = ""
var capturing_index: int = -1
var capturing_button: Button = null

var key_buttons: Dictionary = {}  # action_id -> Array[Button]
var _reset_btn: Button = null

func _init() -> void:
	name = "Keys"
	var v := SettingsWidgets.tab_body(self, UiKit.S4)

	var touch: bool = OrientationGuard.is_touch_device()
	var grid := SettingsWidgets.grid(4, UiKit.S3, UiKit.S1)
	v.add_child(grid)
	for k in 3:
		grid.add_child(Control.new())   # 표 머리의 빈칸. 패드 열에만 이름이 있다
	var pad_h: Label = UiKit.label("Xbox 컨트롤러", UiKit.NOTE, UiKit.SOFT)
	grid.add_child(pad_h)

	for entry in ACTIONS:
		var action_id: String = str(entry["id"])
		var label: Label = UiKit.para(str(entry["name"]), SettingsWidgets.read_size(), UiKit.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(label)

		var btns: Array = []
		for i in MAX_KEYS_PER_ACTION:
			# 폭을 고정한다. 글 길이에 따라 열의 폭이 흔들리면 위아래 이동이 두 번 눌러야 되던 일이 있었다.
			var btn: Button = UiKit.button("", UiKit.NORMAL, SettingsWidgets.read_size(), 172.0 if not touch else 132.0)
			_tighten(btn)
			btn.custom_minimum_size.y = 44.0 if not touch else UiKit.touch()
			btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			btn.clip_text = true
			btn.pressed.connect(_on_key_button_pressed.bind(action_id, i, btn))
			UiKit.hover_focus(btn)
			grid.add_child(btn)
			btns.append(btn)
		key_buttons[action_id] = btns
		var pad: UiHint = UiHint.of(str(entry["pad"]), 0.0, UiKit.NOTE)
		pad.key_col = UiKit.SOFT
		pad.custom_minimum_size.x = pad.natural_width()
		pad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(pad)

	v.add_child(SettingsWidgets.note(Loc.t("칸을 누른 뒤 새 키나 마우스 버튼을 누르면 바뀝니다.\n칸에 없는 %s와 위쪽 화살표(점프), 마우스 왼쪽(사격), Shift(대시), 마우스 오른쪽(스킬)도 쓸 수 있습니다.") % KeyNames.of(KEY_Z)))
	_reset_btn = SettingsWidgets.button("기본값으로 되돌리기")
	_reset_btn.pressed.connect(reset_to_default)
	v.add_child(_reset_btn)
	# 명시적 focus_neighbor 설정 · 같은 column 내 위/아래 이동을 결정적으로.
	# Godot 자동 계산은 인접 cell의 geometry가 미세하게 어긋나면(라벨 폭 차이 등)
	# "두 번 눌러야 이동" 같은 결과를 낳을 수 있어서 직접 잡아준다.
	_wire_keybind_focus()

# 좁은 칸에 긴 이름("마우스 오른쪽")이 들어가도록 버튼의 안쪽 여백을 줄인다.
func _tighten(b: Button) -> void:
	for st in ["normal", "hover", "focus", "pressed", "hover_pressed", "disabled"]:
		var box: StyleBox = b.get_theme_stylebox(st)
		box.content_margin_left = UiKit.S2
		box.content_margin_right = UiKit.S2

func is_capturing() -> bool:
	return capturing_action != ""

# 설정 창을 열었을 때 처음 포커스를 줄 버튼.
func first_button() -> Button:
	if ACTIONS.size() > 0:
		var first_btns: Array = key_buttons.get(str(ACTIONS[0]["id"]), [])
		if first_btns.size() > 0 and first_btns[0] is Button:
			return first_btns[0]
	return null

func _wire_keybind_focus() -> void:
	for action_idx in ACTIONS.size():
		var aid: String = str(ACTIONS[action_idx]["id"])
		var btns: Array = key_buttons.get(aid, [])
		if btns.size() < MAX_KEYS_PER_ACTION:
			continue
		var prev_btns: Array = []
		var next_btns: Array = []
		if action_idx > 0:
			prev_btns = key_buttons.get(str(ACTIONS[action_idx - 1]["id"]), [])
		if action_idx < ACTIONS.size() - 1:
			next_btns = key_buttons.get(str(ACTIONS[action_idx + 1]["id"]), [])
		for col in MAX_KEYS_PER_ACTION:
			var btn: Button = btns[col] as Button
			if btn == null:
				continue
			if prev_btns.size() > col and prev_btns[col] is Control:
				btn.focus_neighbor_top = btn.get_path_to(prev_btns[col])
			else:
				# 첫 행 · 위로 더 못 가게 (탭 헤더로 안 새도록).
				btn.focus_neighbor_top = btn.get_path_to(btn)
			if next_btns.size() > col and next_btns[col] is Control:
				btn.focus_neighbor_bottom = btn.get_path_to(next_btns[col])
			else:
				btn.focus_neighbor_bottom = btn.get_path_to(_reset_btn)
			if col == 0 and btns.size() > 1 and btns[1] is Control:
				btn.focus_neighbor_right = btn.get_path_to(btns[1])
			if col == 1 and btns[0] is Control:
				btn.focus_neighbor_left = btn.get_path_to(btns[0])

	var last: Array = key_buttons.get(str(ACTIONS[ACTIONS.size() - 1]["id"]), [])
	if not last.is_empty():
		_reset_btn.focus_neighbor_top = _reset_btn.get_path_to(last[0])

func refresh_buttons() -> void:
	for entry in ACTIONS:
		var action_id: String = str(entry["id"])
		var btns: Array = key_buttons.get(action_id, [])
		var events: Array = []
		if InputMap.has_action(action_id):
			# 패드 배열은 오른쪽 열에 따로 적혀 있다. 슬롯에는 키와 마우스만 보인다.
			for ev in InputMap.action_get_events(action_id):
				if ev is InputEventKey or ev is InputEventMouseButton:
					events.append(ev)
		for i in btns.size():
			var btn: Button = btns[i]
			if i < events.size():
				btn.text = _event_label(events[i])
			else:
				btn.text = "-"
			btn.disabled = false

func _event_label(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var ke := ev as InputEventKey
		var kc: int = ke.physical_keycode
		if kc == 0:
			kc = ke.keycode
		var n: String = KeyNames.of(kc)
		if n == "":
			n = "Key %d" % kc
		return n
	elif ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_LEFT:   return "마우스 왼쪽"
			MOUSE_BUTTON_RIGHT:  return "마우스 오른쪽"
			MOUSE_BUTTON_MIDDLE: return "마우스 가운데"
			MOUSE_BUTTON_XBUTTON1: return "마우스 X1"
			MOUSE_BUTTON_XBUTTON2: return "마우스 X2"
			_: return Loc.t("마우스 버튼 %d") % mb.button_index
	elif ev is InputEventJoypadButton:
		var jb := ev as InputEventJoypadButton
		match jb.button_index:
			JOY_BUTTON_A: return "패드 A"
			JOY_BUTTON_B: return "패드 B"
			JOY_BUTTON_X: return "패드 X"
			JOY_BUTTON_Y: return "패드 Y"
			JOY_BUTTON_LEFT_SHOULDER: return "패드 LB"
			JOY_BUTTON_RIGHT_SHOULDER: return "패드 RB"
			JOY_BUTTON_BACK: return "패드 BACK"
			JOY_BUTTON_START: return "패드 START"
			JOY_BUTTON_DPAD_UP: return "패드 위"
			JOY_BUTTON_DPAD_DOWN: return "패드 아래"
			JOY_BUTTON_DPAD_LEFT: return "패드 왼쪽"
			JOY_BUTTON_DPAD_RIGHT: return "패드 오른쪽"
			_: return Loc.t("패드 버튼 %d") % jb.button_index
	elif ev is InputEventJoypadMotion:
		var jm := ev as InputEventJoypadMotion
		var sign_str: String = "+" if jm.axis_value >= 0.0 else "-"
		match jm.axis:
			JOY_AXIS_LEFT_X: return "좌스틱 오른쪽" if sign_str == "+" else "좌스틱 왼쪽"
			JOY_AXIS_LEFT_Y: return "좌스틱 아래" if sign_str == "+" else "좌스틱 위"
			JOY_AXIS_RIGHT_X: return "우스틱 오른쪽" if sign_str == "+" else "우스틱 왼쪽"
			JOY_AXIS_RIGHT_Y: return "우스틱 아래" if sign_str == "+" else "우스틱 위"
			JOY_AXIS_TRIGGER_LEFT: return "패드 LT"
			JOY_AXIS_TRIGGER_RIGHT: return "패드 RT"
			_: return Loc.t("축 %d %s") % [jm.axis, sign_str]
	return "-"

func _on_key_button_pressed(action_id: String, index: int, btn: Button) -> void:
	if capturing_action != "":
		return
	capturing_action = action_id
	capturing_index = index
	capturing_button = btn
	btn.text = "새 키를 누르세요"
	_set_all_buttons_disabled(true)
	btn.disabled = true

func _set_all_buttons_disabled(value: bool) -> void:
	for action_id in key_buttons.keys():
		for b in key_buttons[action_id]:
			(b as Button).disabled = value

# 새 키를 받는 중일 때의 입력. 설정 창의 _input 이 넘겨준다.
func capture_input(event: InputEvent) -> void:
	var new_ev: InputEvent = null
	if event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		get_viewport().set_input_as_handled()
		if ke.physical_keycode == KEY_ESCAPE and capturing_action != "pause":
			_cancel_capture()
			return
		var key_ev := InputEventKey.new()
		key_ev.physical_keycode = ke.physical_keycode
		new_ev = key_ev
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed or mb.canceled:
			return
		# 휠/드래그는 무시
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_LEFT or mb.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
			return
		get_viewport().set_input_as_handled()
		# 화면을 두드린 것도 마우스 클릭으로 들어온다. 폰에는 ESC 가 없으니, 두드리면 그만둔다.
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			_cancel_capture()
			return
		var mouse_ev := InputEventMouseButton.new()
		mouse_ev.button_index = mb.button_index
		new_ev = mouse_ev
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		# 패드의 단추는 바꾸지 않는다. 패드로 칸을 연 사람이 빠져나오지 못하는 일이 없게, 아무 단추나 누르면 그만둔다.
		get_viewport().set_input_as_handled()
		_cancel_capture()
		return
	else:
		return

	var action_id: String = capturing_action
	var index: int = capturing_index
	# UI 슬롯은 키보드/마우스만 표시·편집. 조이패드 이벤트는 보존해 따로 다시 등록.
	var kb_events: Array = []
	var preserved_pad: Array = []
	if InputMap.has_action(action_id):
		for ev in InputMap.action_get_events(action_id):
			if ev is InputEventKey or ev is InputEventMouseButton:
				kb_events.append(ev)
			else:
				preserved_pad.append(ev)
	var new_events: Array = []
	for e in kb_events:
		new_events.append(e)
	while new_events.size() <= index:
		new_events.append(null)
	new_events[index] = new_ev

	InputMap.action_erase_events(action_id)
	for e in new_events:
		if e is InputEventKey or e is InputEventMouseButton:
			InputMap.action_add_event(action_id, e)
	for e in preserved_pad:
		InputMap.action_add_event(action_id, e)

	capturing_action = ""
	capturing_index = -1
	capturing_button = null
	_set_all_buttons_disabled(false)
	refresh_buttons()
	GameState.save_settings()

func _cancel_capture() -> void:
	capturing_action = ""
	capturing_index = -1
	capturing_button = null
	_set_all_buttons_disabled(false)
	refresh_buttons()

# 설정 창 아래쪽 '기본값으로' 버튼.
func reset_to_default() -> void:
	_apply_default_keybindings()
	refresh_buttons()
	GameState.save_settings()

func _apply_default_keybindings() -> void:
	# 각 entry: ["key", keycode] / ["mouse", button] / ["pad", JOY_BUTTON_*] / ["axis", axis, value]
	var defaults := {
		"move_left":  [["key", KEY_A], ["key", KEY_LEFT], ["pad", JOY_BUTTON_DPAD_LEFT], ["axis", JOY_AXIS_LEFT_X, -1.0]],
		"move_right": [["key", KEY_D], ["key", KEY_RIGHT], ["pad", JOY_BUTTON_DPAD_RIGHT], ["axis", JOY_AXIS_LEFT_X, 1.0]],
		"jump":       [["key", KEY_W], ["key", KEY_SPACE], ["key", KEY_Z], ["key", KEY_UP], ["pad", JOY_BUTTON_A]],
		"attack":     [["key", KEY_J], ["key", KEY_X], ["mouse", MOUSE_BUTTON_LEFT], ["pad", JOY_BUTTON_X], ["axis", JOY_AXIS_TRIGGER_RIGHT, 1.0]],
		"dash":       [["key", KEY_K], ["key", KEY_C], ["key", KEY_SHIFT], ["pad", JOY_BUTTON_B], ["pad", JOY_BUTTON_RIGHT_SHOULDER]],
		"skill":      [["key", KEY_L], ["key", KEY_V], ["mouse", MOUSE_BUTTON_RIGHT], ["pad", JOY_BUTTON_Y]],
		"pause":      [["key", KEY_ESCAPE], ["key", KEY_P], ["pad", JOY_BUTTON_START]],
	}
	for action_id in defaults.keys():
		if not InputMap.has_action(action_id):
			continue
		InputMap.action_erase_events(action_id)
		for entry in defaults[action_id]:
			var t: String = str(entry[0])
			if t == "key":
				var ev := InputEventKey.new()
				ev.physical_keycode = int(entry[1])
				InputMap.action_add_event(action_id, ev)
			elif t == "mouse":
				var mev := InputEventMouseButton.new()
				mev.button_index = int(entry[1])
				InputMap.action_add_event(action_id, mev)
			elif t == "pad":
				var pev := InputEventJoypadButton.new()
				pev.device = SettingsStore.ANY_PAD
				pev.button_index = int(entry[1])
				InputMap.action_add_event(action_id, pev)
			elif t == "axis":
				var aev := InputEventJoypadMotion.new()
				aev.device = SettingsStore.ANY_PAD
				aev.axis = int(entry[1])
				aev.axis_value = float(entry[2])
				InputMap.action_add_event(action_id, aev)
