class_name SettingsKeybindTab
extends MarginContainer

# 설정 창의 조작법 탭. 키 칸을 누르면 새 키를 받고, 받는 동안의 입력은 설정 창이 capture_input 으로 넘긴다.

const ACTIONS: Array = [
	{"id": "move_left",  "name": "이동 (왼쪽)"},
	{"id": "move_right", "name": "이동 (오른쪽)"},
	{"id": "jump",       "name": "점프"},
	{"id": "attack",     "name": "사격"},
	{"id": "dash",       "name": "대시"},
	{"id": "skill",      "name": "액티브 스킬 (폭발물 등)"},
	{"id": "pause",      "name": "일시정지 / 메뉴"},
]

const MAX_KEYS_PER_ACTION: int = 2

var capturing_action: String = ""
var capturing_index: int = -1
var capturing_button: Button = null

var key_buttons: Dictionary = {}  # action_id -> Array[Button]

func _init() -> void:
	name = "조작법"
	add_theme_constant_override("margin_left", 16)
	add_theme_constant_override("margin_right", 16)
	add_theme_constant_override("margin_top", 18)
	add_theme_constant_override("margin_bottom", 18)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	add_child(v)

	var hint := Label.new()
	hint.text = "슬롯을 클릭한 뒤 새 키나 마우스 버튼을 누르면 변경됩니다. 액션당 슬롯은 2개까지 보여요. 화면에 없는 기본 보조 키(점프 Z·↑, 사격 좌클릭, 대시 Shift, 스킬 우클릭)도 함께 작동하고, '기본값으로'를 누르면 모두 초기화됩니다."
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.62, 0.72, 0.85))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)

	# 게임패드 안내 · Xbox 컨트롤러 기본 매핑. 슬롯에는 키/마우스만 표시되지만,
	# 패드는 별도로 항상 활성화되어 있음 (project.godot 기본값 + 리셋 시에도 복원).
	var pad_hint := Label.new()
	pad_hint.text = "Xbox 컨트롤러:  좌스틱/D-Pad 이동 · A 점프 · X 사격(또는 RT) · B 대시(또는 RB) · Y 스킬 · START 메뉴"
	pad_hint.add_theme_font_size_override("font_size", 12)
	pad_hint.add_theme_color_override("font_color", Color(0.55, 0.65, 0.78))
	pad_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(pad_hint)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)

	for entry in ACTIONS:
		var action_id: String = str(entry["id"])
		var label := Label.new()
		label.text = str(entry["name"])
		label.custom_minimum_size = Vector2(180, 36)
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", Color(0.92, 0.92, 0.92))
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grid.add_child(label)

		var btns: Array = []
		for i in MAX_KEYS_PER_ACTION:
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(160, 36)
			btn.add_theme_font_size_override("font_size", 15)
			# 가로/세로 size_flags를 SHRINK으로 고정 → 텍스트 길이로 인한 column 폭 변화 방지
			# (이전엔 "마우스 왼쪽" 등 긴 라벨이 있는 행에서 포커스 이동이 두 번 필요했음).
			btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			btn.clip_text = true
			btn.pressed.connect(_on_key_button_pressed.bind(action_id, i, btn))
			grid.add_child(btn)
			btns.append(btn)
		key_buttons[action_id] = btns
	# 명시적 focus_neighbor 설정 · 같은 column 내 위/아래 이동을 결정적으로.
	# Godot 자동 계산은 인접 cell의 geometry가 미세하게 어긋나면(라벨 폭 차이 등)
	# "두 번 눌러야 이동" 같은 결과를 낳을 수 있어서 직접 잡아준다.
	_wire_keybind_focus()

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
			if col == 0 and btns.size() > 1 and btns[1] is Control:
				btn.focus_neighbor_right = btn.get_path_to(btns[1])
			if col == 1 and btns[0] is Control:
				btn.focus_neighbor_left = btn.get_path_to(btns[0])

func refresh_buttons() -> void:
	for entry in ACTIONS:
		var action_id: String = str(entry["id"])
		var btns: Array = key_buttons.get(action_id, [])
		var events: Array = []
		if InputMap.has_action(action_id):
			events = InputMap.action_get_events(action_id)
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
		var n := OS.get_keycode_string(kc)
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
			_: return "마우스 버튼 %d" % mb.button_index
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
			JOY_BUTTON_DPAD_UP: return "패드 ↑"
			JOY_BUTTON_DPAD_DOWN: return "패드 ↓"
			JOY_BUTTON_DPAD_LEFT: return "패드 ←"
			JOY_BUTTON_DPAD_RIGHT: return "패드 →"
			_: return "패드 버튼 %d" % jb.button_index
	elif ev is InputEventJoypadMotion:
		var jm := ev as InputEventJoypadMotion
		var sign_str: String = "+" if jm.axis_value >= 0.0 else "-"
		match jm.axis:
			JOY_AXIS_LEFT_X: return "좌스틱 " + ("→" if sign_str == "+" else "←")
			JOY_AXIS_LEFT_Y: return "좌스틱 " + ("↓" if sign_str == "+" else "↑")
			JOY_AXIS_RIGHT_X: return "우스틱 " + ("→" if sign_str == "+" else "←")
			JOY_AXIS_RIGHT_Y: return "우스틱 " + ("↓" if sign_str == "+" else "↑")
			JOY_AXIS_TRIGGER_LEFT: return "패드 LT"
			JOY_AXIS_TRIGGER_RIGHT: return "패드 RT"
			_: return "축 %d %s" % [jm.axis, sign_str]
	return "-"

func _on_key_button_pressed(action_id: String, index: int, btn: Button) -> void:
	if capturing_action != "":
		return
	capturing_action = action_id
	capturing_index = index
	capturing_button = btn
	btn.text = "새 키를 누르세요..."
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
		var mouse_ev := InputEventMouseButton.new()
		mouse_ev.button_index = mb.button_index
		new_ev = mouse_ev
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
		"pause":      [["key", KEY_ESCAPE], ["pad", JOY_BUTTON_START]],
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
				pev.button_index = int(entry[1])
				InputMap.action_add_event(action_id, pev)
			elif t == "axis":
				var aev := InputEventJoypadMotion.new()
				aev.axis = int(entry[1])
				aev.axis_value = float(entry[2])
				InputMap.action_add_event(action_id, aev)
