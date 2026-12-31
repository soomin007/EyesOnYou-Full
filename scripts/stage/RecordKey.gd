class_name RecordKey
extends PanelContainer

# ??? 방의 기록을 다시 틀거나 건너뛰는 안내. 글쇠와 할 일을 적고, 터치에서는 누르는 단추가 된다. 다시 보기는 단말기 위에,
# 건너뛰기는 기록 창 아래에 뜨는데 누르는 글쇠가 같으므로 모양도 같게 둔다. 글쇠는 아래쪽이다. 이 방에는 내려갈 발판도 숨을 곳도 없어서 비어 있다.

signal pressed

const GRACE: float = 0.3      # 뜨고 이만큼은 누른 것으로 치지 않는다. 건너뛰려고 누른 것이 곧바로 다시 보기로 이어지지 않게 한다

var _age: float = 0.0

static func of(word: String) -> RecordKey:
	var r := RecordKey.new()
	r.visible = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if OrientationGuard.is_touch_device():
		r.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var b: Button = UiKit.button(word)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(r._press)
		r.add_child(b)
	else:
		r.add_theme_stylebox_override("panel", UiKit.shade(12.0, 5.0, 0.86))
		var say: String = Loc.t(word)
		r.add_child(UiHint.two("%s : %s" % [GameState.action_label("move_down", "S"), say], "↓ : %s" % say, 0.5))
	return r

func offer(on: bool) -> void:
	if on and not visible:
		_age = 0.0
	visible = on

func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if Input.is_action_just_pressed("move_down"):
		_press()

func _press() -> void:
	if visible and _age >= GRACE:
		pressed.emit()
