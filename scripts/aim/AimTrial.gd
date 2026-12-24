class_name AimTrial
extends Trial

# 밝은 방에서 VEIL 이 요원의 총구를 돌려 주는 시험판을 여는 곳. 주소 끝에 ?try=aim 을 붙여 열었을 때만 Main 이 경로로 읽어 부른다(Main.TRIALS).
# 카드의 모양과 저장을 지키는 방법은 어두운 방 시험판(Trial)에서 물려받는다. 방 안의 일은 scripts/aim/AimStage.gd 가 맡는다.
# 끝 화면(over, _show_over)은 Trial 의 것과 이름을 달리한다. 어두운 방의 끝 화면이 받는 값이 바뀌어도 이 시험판이 깨지지 않는다.

const KEYS: Array = [KEY_Q, KEY_E, KEY_TAB]      # 앞의 것부터, 요원이 다른 일에 묶어 두지 않은 키를 쓴다

static func begin(tree: SceneTree) -> void:
	tree.root.add_child.call_deferred(AimTrial.new())

# Trial._ready 를 부르지 않고 필요한 것만 다시 적는다. 어두운 방 시험판은 거기서 제 소리를 켜는데, 이 방은 본편의 곡과 소리로 싸운다.
func _ready() -> void:
	Trial.live = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	_seen_before = GameState.seen_enemies.duplicate()
	_blocked_before = GameState.persist_blocked
	GameState.persist_blocked = true
	get_viewport().size_changed.connect(func() -> void:
		if _card != null:
			_filled.call())
	_enter()

func _exit_tree() -> void:
	super()
	AimRun.close()

func _enter() -> void:
	_run(true)

func _run(aim: bool) -> void:
	_close()
	AimRun.start(aim)
	var last: Node = get_tree().get_first_node_in_group("player")
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
	while is_instance_valid(last):       # 다시 하기를 눌렀다. 앞 판의 방이 치워진 다음부터 센다
		await get_tree().process_frame
	while AimStage.live == null:
		await get_tree().process_frame
	for i in 3:
		await get_tree().process_frame
	get_tree().paused = true
	_filled = _show_start
	_show_start()

# ─── 켜고 끄는 키 ───

static func key_code() -> int:
	for code: int in KEYS:
		var ev := InputEventKey.new()
		ev.physical_keycode = code as Key
		if not InputMap.get_actions().any(func(a: StringName) -> bool: return not str(a).begins_with("ui_") and InputMap.event_is_action(ev, a)):
			return code
	return KEYS[0]

static func key_name() -> String:
	return "LB" if GameState.is_pad_mode() else KeyNames.of(key_code())

func _input(event: InputEvent) -> void:
	if _card != null or get_tree().paused or AimStage.live == null or AimStage.live.falling:
		return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if (key != null and key.pressed and not key.echo and key.physical_keycode == key_code()) \
			or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_LEFT_SHOULDER):
		AimStage.live.flip()
		get_viewport().set_input_as_handled()

# ─── 카드 ───

func _show_start() -> void:
	var how: Control = null
	if not OrientationGuard.is_touch_device():
		how = UiHint.of(_keys())
	var swap: String = "화면 위의 단추를" if OrientationGuard.is_touch_device() else "%s 키를" % key_name() if not GameState.is_pad_mode() else "LB를"
	_open("VEIL이 겨눠 주는 총구",
		"요원이 바라보는 쪽의 적에게 VEIL이 총구를 돌려 줍니다.\n%s 누르면 언제든 끄고 켤 수 있습니다.\n같은 자리에서 번갈아 써 보세요. 방은 셋이고 3분쯤 걸립니다." % swap,
		how, [["시작하기", _start]])

func _keys() -> String:
	if GameState.is_pad_mode():
		return "왼쪽 스틱/D-Pad : 이동   A : 점프   ↓ : 내려가기   X/RT : 사격   B/RB : 대시   LB : 조준 켜고 끄기"
	return "%s/%s : 이동   %s : 점프   %s : 내려가기   %s : 사격   %s : 대시   %s : 조준 켜고 끄기" % [
		GameState.action_label("move_left", "A"), GameState.action_label("move_right", "D"), GameState.action_label("jump", "W"),
		GameState.action_label("move_down", "S"), GameState.action_label("attack", "J"), GameState.action_label("dash", "K"), key_name()]

# 셋째 방의 출구에 닿았다(AimStage._go).
func over() -> void:
	get_tree().paused = true
	_filled = _show_over
	_show_over()

func _show_over() -> void:
	var sheet: VBoxContainer = UiKit.column(UiKit.S2)
	var off: Dictionary = AimRun.tally[0]
	var with: Dictionary = AimRun.tally[1]
	_line(sheet, "", "켰을 때", "껐을 때")
	_line(sheet, "걸린 시간", _long(with), _long(off))
	_line(sheet, "쓰러뜨린 적", _many(with, "kills", "기"), _many(off, "kills", "기"))
	_line(sheet, "맞힌 사격", _share(with), _share(off))
	_line(sheet, "맞은 횟수", _many(with, "hurt", "번"), _many(off, "hurt", "번"))
	sheet.add_child(UiKit.gap(UiKit.S2))
	_open("세 방을 모두 지났습니다", "조준을 켰을 때와 껐을 때를 나누어 적었습니다.\n어느 쪽이 더 재미있었는지 견주어 보세요.", sheet,
		[["다시 하기", _run.bind(true)], ["조준을 끄고 다시 하기", _run.bind(false)], ["나가기", leave]])

func _line(sheet: VBoxContainer, what: String, a: String, b: String) -> void:
	var line: HBoxContainer = UiKit.row(UiKit.S4)
	var head: bool = what == ""
	for i in 3:
		var l: Label = UiKit.label([what, a, b][i], UiKit.BODY, UiKit.SOFT if i == 0 or head else UiKit.TEXT, 0 if i == 0 or head else 1)
		l.custom_minimum_size.x = 128.0
		line.add_child(l)
	sheet.add_child(line)

func _long(t: Dictionary) -> String:
	return _span(t["secs"]) if float(t["secs"]) >= 1.0 else "-"

func _many(t: Dictionary, what: String, unit: String) -> String:
	return "%d%s" % [t[what], unit] if float(t["secs"]) >= 1.0 else "-"

func _share(t: Dictionary) -> String:
	return "%d%%" % roundi(100.0 * float(t["landed"]) / float(t["shots"])) if int(t["shots"]) > 0 else "-"
