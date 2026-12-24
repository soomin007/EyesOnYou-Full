class_name UiSwitch
extends Button

# 켜고 끄는 한 줄. 왼쪽에 이름, 오른쪽에 지금 상태와 스위치를 둔다. 줄 전체가 눌린다.
# 상태는 색 하나로만 알리지 않는다. 낱말과 손잡이의 자리가 함께 바뀐다.

const TRACK: Vector2 = Vector2(46.0, 24.0)

var _words: Array = ["", ""]      # [꺼진 상태, 켜진 상태]
var _row: HBoxContainer = null
var _state: Label = null
var _track: Control = null
var _k: float = 0.0               # 손잡이의 자리. 0 꺼짐, 1 켜짐

static func of(body: String, on: bool, off_word: String, on_word: String, size_px: int = UiKit.BODY) -> UiSwitch:
	var s := UiSwitch.new()
	s.toggle_mode = true
	s.button_pressed = on
	s._words = [off_word, on_word]
	s._k = 1.0 if on else 0.0
	UiKit.row_look(s)
	s._row = UiKit.row(UiKit.S3)
	s._row.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.add_child(s._row)
	var name_l: Label = UiKit.para(body, size_px, UiKit.TEXT)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	s._row.add_child(name_l)
	s._state = UiKit.label("", size_px, UiKit.SOFT)
	s._state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s._row.add_child(s._state)
	s._track = Control.new()
	s._track.custom_minimum_size = TRACK
	s._track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s._track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s._track.draw.connect(s._draw_track)
	s._row.add_child(s._track)
	s._write()
	s.toggled.connect(s._on_toggled)
	UiKit.hug(s, s._row)
	UiKit.hover_focus(s)
	return s

func _on_toggled(on: bool) -> void:
	_write()
	var tw: Tween = create_tween()
	tw.tween_method(_slide_to, _k, 1.0 if on else 0.0, 0.12).set_trans(Tween.TRANS_SINE)

# 이 줄을 누르지 않았는데 상태가 바뀌었을 때 그 상태를 보여 준다. toggled 는 보내지 않는다.
func follow(on: bool) -> void:
	if on != button_pressed:
		set_pressed_no_signal(on)
		_on_toggled(on)

func _write() -> void:
	_state.text = str(_words[1 if button_pressed else 0])
	_state.add_theme_color_override("font_color", UiKit.TEXT if button_pressed else UiKit.SOFT)

func _slide_to(v: float) -> void:
	_k = v
	_track.queue_redraw()

func _draw_track() -> void:
	if UiKit.steel():
		# 판에 파인 홈에 손잡이가 걸려 있다. 오른쪽으로 밀면 지나온 자리의 등이 켜진다
		var x: float = lerpf(9.0, TRACK.x - 9.0, _k)
		_track.draw_style_box(SteelBox.of("rail"), Rect2(0.0, 1.0, TRACK.x, TRACK.y - 2.0))
		if _k > 0.3:
			_track.draw_style_box(SteelBox.of("rail_on"), Rect2(6.0, TRACK.y * 0.5 - 5.0, x - 6.0, 10.0))
		SteelBox.stamp(_track, "knob_on" if button_pressed else "knob", Vector2(x, TRACK.y * 0.5))
		return
	var r: float = TRACK.y * 0.5
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(int(r))
	box.bg_color = UiKit.INK.lerp(UiKit.VEIL.darkened(0.55), _k)
	box.border_color = UiKit.FAINT.lerp(UiKit.VEIL, _k)
	box.set_border_width_all(1)
	_track.draw_style_box(box, Rect2(Vector2.ZERO, TRACK))
	_track.draw_circle(Vector2(lerpf(r, TRACK.x - r, _k), r), r - 5.0, UiKit.SOFT.lerp(UiKit.VEIL, _k), true, -1.0, true)
