class_name UiSlide
extends PanelContainer

# 값을 밀어 고르는 한 줄. 이름, 막대, 지금 값을 둔다. 초점은 막대가 받고 줄 전체의 테두리로 알린다.
# 막대는 판에 파인 홈이고, 손잡이까지 홈 속의 등이 켜져 있다.
# 값이 바뀌는 신호는 bar.value_changed 를 쓴다.

var bar: HSlider = null
var _val: Label = null

static var _knobs: Dictionary = {}

static func of(body: String, from: float, to: float, value: float, size_px: int = UiKit.BODY, extra: Control = null) -> UiSlide:
	var s := UiSlide.new()
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	s.custom_minimum_size.y = UiKit.touch()
	s._light(false)
	var r: HBoxContainer = UiKit.row(UiKit.S4)
	s.add_child(r)
	var name_l: Label = UiKit.para(body, size_px, UiKit.TEXT)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.size_flags_stretch_ratio = 0.8
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.add_child(name_l)
	if extra != null:
		extra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(extra)
	s.bar = HSlider.new()
	s.bar.min_value = from
	s.bar.max_value = to
	s.bar.step = 0.05
	s.bar.value = value
	s.bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.bar.size_flags_vertical = Control.SIZE_FILL   # HSlider 는 처음부터 위쪽에 붙도록 정해져 있다
	s.bar.custom_minimum_size = Vector2(140.0, UiKit.touch() - 16.0)
	_dress(s.bar)
	r.add_child(s.bar)
	s._val = UiKit.label("", size_px, UiKit.TEXT)
	s._val.add_theme_font_override("font", UiKit.digits())
	s._val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s._val.custom_minimum_size.x = UiKit.text_width("100%", size_px) + 6.0
	r.add_child(s._val)
	s._write(value)
	s.bar.value_changed.connect(s._write)
	s.bar.focus_entered.connect(s._light.bind(true))
	s.bar.focus_exited.connect(s._light.bind(false))
	s.bar.mouse_entered.connect(func() -> void:
		if s.bar.is_inside_tree() and not s.bar.has_focus():
			s.bar.grab_focus())
	return s

func _write(v: float) -> void:
	_val.text = "%d%%" % int(round(v * 100.0))

func _light(on: bool) -> void:
	add_theme_stylebox_override("panel", UiKit.row_plate("focus") if on else StyleBoxEmpty.new())

static func _dress(h: HSlider) -> void:
	if UiKit.steel():
		for e in [["slider", "rail"], ["grabber_area", "rail_on"], ["grabber_area_highlight", "rail_on"]]:
			h.add_theme_stylebox_override(str(e[0]), SteelBox.of(str(e[1]), 5.0, 5.0))
		h.add_theme_icon_override("grabber", SteelBox.icon("knob"))
		h.add_theme_icon_override("grabber_highlight", SteelBox.icon("knob_on"))
		h.add_theme_icon_override("grabber_disabled", SteelBox.icon("knob"))
		return
	for e in [["slider", UiKit.EDGE.lightened(0.10)], ["grabber_area", UiKit.VEIL.darkened(0.18)], ["grabber_area_highlight", UiKit.VEIL]]:
		var b := StyleBoxFlat.new()
		b.bg_color = e[1]
		b.set_corner_radius_all(3)
		b.content_margin_top = 3.0
		b.content_margin_bottom = 3.0
		h.add_theme_stylebox_override(str(e[0]), b)
	h.add_theme_icon_override("grabber", _knob(UiKit.TEXT))
	h.add_theme_icon_override("grabber_highlight", _knob(UiKit.VEIL.lightened(0.35)))
	h.add_theme_icon_override("grabber_disabled", _knob(UiKit.FAINT))

# 동그란 손잡이. 그림 파일을 두지 않고 처음 쓸 때 한 번 찍는다.
static func _knob(col: Color) -> ImageTexture:
	if not _knobs.has(col):
		var n: int = 22
		var img: Image = Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
		var c := Vector2(n, n) * 0.5
		for y in n:
			for x in n:
				var d: float = Vector2(x + 0.5, y + 0.5).distance_to(c)
				var rim: float = clampf(d - 7.4, 0.0, 1.0)          # 안쪽 원과 어두운 테의 경계
				img.set_pixel(x, y, Color(col.lerp(UiKit.INK, rim), clampf(10.6 - d, 0.0, 1.0)))
		_knobs[col] = ImageTexture.create_from_image(img)
	return _knobs[col] as ImageTexture
