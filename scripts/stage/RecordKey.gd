class_name RecordKey
extends PanelContainer

# ??? 방의 안내 둘. 다시 보기는 단말기 위에 뜨고 아래쪽 글쇠로 누른다. 이 방에는 내려갈 발판도 숨을 곳도 없어서 비어 있는 글쇠다.
# 다음은 기록 창 아래에 뜨고, 다른 대화창처럼 스페이스로 한 줄씩 넘긴다. 글쇠는 LineKey 가 읽으므로 여기에서는 적기만 한다.
# 터치에서는 둘 다 누르는 단추가 된다.

signal pressed

const GRACE: float = 0.3      # 뜨고 이만큼은 누른 것으로 치지 않는다. 말을 넘기려고 누른 것이 곧바로 다시 보기로 이어지지 않게 한다

var _age: float = 0.0
var _line: LineKey = null     # 다음 단추가 누르고 있는지를 적을 곳

static func of(word: String) -> RecordKey:
	return _made(word, "%s : %s" % [GameState.action_label("move_down", "S"), Loc.t(word)], "↓ : %s" % Loc.t(word), null)

static func next(line: LineKey) -> RecordKey:
	return _made("다음", "SPACE : %s" % Loc.t("다음"), "A : %s" % Loc.t("다음"), line)

static func _made(word: String, kb: String, pad: String, line: LineKey) -> RecordKey:
	var r := RecordKey.new()
	r._line = line
	r.visible = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if OrientationGuard.is_touch_device():
		r.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var b: Button = UiKit.button(word)
		b.focus_mode = Control.FOCUS_NONE
		if line == null:
			b.pressed.connect(r._press)
		else:
			b.button_down.connect(func() -> void: line.touch = true)
			b.button_up.connect(func() -> void: line.touch = false)
		r.add_child(b)
	else:
		r.add_theme_stylebox_override("panel", UiKit.shade(12.0, 5.0, 0.86))
		r.add_child(UiHint.two(kb, pad, 0.5))
	return r

func offer(on: bool) -> void:
	if on and not visible:
		_age = 0.0
	visible = on
	if not on and _line != null:
		_line.touch = false

func _process(delta: float) -> void:
	if not visible or _line != null:
		return
	_age += delta
	if Input.is_action_just_pressed("move_down"):
		_press()

func _press() -> void:
	if visible and _age >= GRACE:
		pressed.emit()
