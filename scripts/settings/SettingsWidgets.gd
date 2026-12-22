class_name SettingsWidgets
extends RefCounted

# 설정 창의 부품을 만드는 곳. 모든 탭이 여기서 만든 제목, 설명 글, 줄, 버튼, 토글, 슬라이더를 쓰므로
# 모양을 바꾸려면 이 파일만 고친다. 신호 연결과 값 저장은 부품을 부른 탭이 맡는다.

const NOTE_COLOR: Color = Color(0.62, 0.72, 0.85)
const WARN_COLOR: Color = Color(0.95, 0.78, 0.5)
const DIVIDER_COLOR: Color = Color(0.55, 0.62, 0.78, 0.30)

# ── 틀 ──

# 탭 뿌리에 여백을 주고, 내용을 위에서 아래로 쌓을 묶음을 끼워 돌려준다.
static func tab_body(root: MarginContainer, gap: int) -> VBoxContainer:
	root.add_theme_constant_override("margin_left", 16)
	root.add_theme_constant_override("margin_right", 16)
	root.add_theme_constant_override("margin_top", 18)
	root.add_theme_constant_override("margin_bottom", 18)
	var v := column(gap)
	root.add_child(v)
	return v

static func column(gap: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v

static func grid(columns: int, h_gap: int, v_gap: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", h_gap)
	g.add_theme_constant_override("v_separation", v_gap)
	return g

static func spacer(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c

static func divider() -> ColorRect:
	var r := ColorRect.new()
	r.color = DIVIDER_COLOR
	r.custom_minimum_size = Vector2(0, 1)
	return r

# ── 글 ──

static func header(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(0.85, 0.88, 0.95))
	return l

# 폭에 맞춰 줄이 바뀌는 글. 보통은 note(설명)와 warn(되돌릴 수 없는 일)을 쓴다.
static func paragraph(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func note(text: String) -> Label:
	return paragraph(text, 13, NOTE_COLOR)

static func warn(text: String) -> Label:
	return paragraph(text, 12, WARN_COLOR)

# ── 조작 ──

# 이름표가 앞에 붙은 가로 줄. 뒤에 토글이나 슬라이더를 붙인다.
static func row(label_text: String, label_width: float) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(label_width, 28)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(l)
	return hb

# 값을 먼저 넣고 돌려주므로, 부른 쪽이 그 뒤에 toggled 를 연결하면 만들 때는 신호가 오지 않는다.
# 눌러서 값이 바뀌면 부른 쪽이 text 를 on_off 로 갱신한다.
static func toggle(on: bool) -> CheckButton:
	var t := CheckButton.new()
	t.button_pressed = on
	t.text = on_off(on)
	t.add_theme_font_size_override("font_size", 14)
	return t

static func on_off(on: bool) -> String:
	return "켜짐" if on else "꺼짐"

# 토글과 같은 이유로 value_changed 는 부른 쪽이 돌려받은 뒤에 연결한다.
static func slider(from: float, to: float, value: float, width: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = from
	s.max_value = to
	s.step = 0.05
	s.custom_minimum_size = Vector2(width, 28)
	s.value = value
	return s

static func button(text: String, min_size: Vector2, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	return b

# 창 아래쪽 줄의 버튼.
static func primary_button(text: String) -> Button:
	return button(text, Vector2(120, 36), 14)

static func secondary_button(text: String) -> Button:
	return button(text, Vector2(140, 36), 13)
