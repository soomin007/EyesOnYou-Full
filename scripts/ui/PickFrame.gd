class_name PickFrame
extends Control

# 메뉴에서 지금 고른 줄을 감싸는 네 귀퉁이. 전투에서 VEIL 이 적을 짚어 주는 표시와 같은 모양이다. 고른 줄에만 있고, 고른 것이 바뀌면 그리로 옮겨 간다.
# 전에는 고른 글이 조금 더 밝고 클 뿐이었고 빛이 이웃한 줄까지 덮어서 무엇을 골랐는지 헷갈렸다(2026-12-28 사용자 지적).

var _at: Rect2 = Rect2()
var _on: float = 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

# r 은 글이 차지한 네모(화면 좌표). 넓이가 0 이면 사라진다.
func follow(r: Rect2, delta: float) -> void:
	var show_: bool = r.size.x > 0.0
	if show_:
		var to: Rect2 = r.grow_individual(20.0, 5.0, 20.0, 5.0)
		var k: float = 1.0 if _on < 0.05 else 1.0 - exp(-delta * 24.0)
		_at = Rect2(_at.position.lerp(to.position, k), _at.size.lerp(to.size, k))
	_on = move_toward(_on, 1.0 if show_ else 0.0, delta * 9.0)
	visible = _on > 0.0
	queue_redraw()

func _draw() -> void:
	LightBox.corners(get_canvas_item(), _at, Color(UiKit.HOLD, _on))
