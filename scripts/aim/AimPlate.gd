class_name AimPlate
extends PanelContainer

# 화면 위 가운데의 작은 판. VEIL 이 총구를 돌리고 있는지 알리고, 폰에서는 누르면 바뀐다. 키보드와 패드는 AimTrial 이 듣는다.
# 켜졌는지는 낱말과 스위치의 자리와 테두리의 색이 함께 알린다.

const WIDE: float = 206.0

var _turn: UiSwitch = null
var _box: StyleBoxFlat = null

static func of(key: String) -> AimPlate:
	var p := AimPlate.new()
	var tap: bool = OrientationGuard.is_touch_device()
	p.name = "AimPlate"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p._box = UiKit.shade(14.0, 4.0, 0.84)
	p._box.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", p._box)
	var line: HBoxContainer = UiKit.row(UiKit.S4)
	p.add_child(line)
	p._turn = UiSwitch.of("VEIL 조준", AimRun.on, "꺼짐", "켜짐")
	p._turn.custom_minimum_size.x = WIDE
	p._turn.focus_mode = Control.FOCUS_NONE
	p._turn.mouse_filter = Control.MOUSE_FILTER_STOP if tap else Control.MOUSE_FILTER_IGNORE
	p._turn.toggled.connect(func(_on: bool) -> void: AimStage.live.flip())
	# 폰에서는 손을 뗀 뒤에도 올려 둔 것으로 남아, 껐는데 켠 것처럼 푸르게 빛난다. 테두리의 색은 이 판이 정한다.
	for look: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		p._turn.add_theme_stylebox_override(look, StyleBoxEmpty.new())
	line.add_child(p._turn)
	if not tap:
		var how: UiHint = UiHint.of(key + " : 바꾸기")
		how.custom_minimum_size.x = how.natural_width()
		how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(how)
	p.follow()
	return p

func follow() -> void:
	_turn.follow(AimRun.on)
	_box.border_color = Color(UiKit.VEIL, 0.75) if AimRun.on else Color(UiKit.FAINT, 0.55)
