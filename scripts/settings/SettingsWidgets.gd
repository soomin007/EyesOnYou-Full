class_name SettingsWidgets
extends RefCounted

# 설정 창의 부품을 만드는 곳. 모든 탭이 여기서 만든 제목, 설명 글, 줄, 버튼, 토글, 슬라이더를 쓰므로
# 모양을 바꾸려면 이 파일만 고친다. 신호 연결과 값 저장은 부품을 부른 탭이 맡는다.
# 색과 크기는 UiKit 을 따른다. 글이 길어지면 줄이 바뀌고 줄의 높이가 늘어난다.

# ── 틀 ──

# 탭 뿌리에 여백을 주고, 내용을 위에서 아래로 쌓을 묶음을 끼워 돌려준다.
static func tab_body(root: MarginContainer, gap: int) -> VBoxContainer:
	# 고른 줄의 판이 양옆으로 넘치는 만큼 비운다. 오른쪽은 스크롤 막대와도 떼어 놓는다.
	root.add_theme_constant_override("margin_left", int(UiKit.BLEED))
	root.add_theme_constant_override("margin_right", int(UiKit.BLEED) + UiKit.S2)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := column(gap)
	root.add_child(v)
	return v

static func column(gap: int) -> VBoxContainer:
	return UiKit.column(gap)

static func grid(columns: int, h_gap: int, v_gap: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", h_gap)
	g.add_theme_constant_override("v_separation", v_gap)
	return g

# 폭이 모자라면 다음 줄로 넘어가는 버튼 묶음.
static func wrap(gap: int = UiKit.S2) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", gap)
	f.add_theme_constant_override("v_separation", gap)
	return f

static func spacer(height: float) -> Control:
	return UiKit.gap(height)

static func divider() -> ColorRect:
	return UiKit.divider()

# ── 글 ──

static func read_size() -> int:
	return UiKit.NOTE if OrientationGuard.is_touch_device() else UiKit.BODY

static func header(text: String) -> Label:
	return UiKit.label(text, UiKit.HEAD if not OrientationGuard.is_touch_device() else UiKit.BODY, UiKit.TEXT, 1)

# 폭에 맞춰 줄이 바뀌는 글. note 는 설명, warn 은 되돌릴 수 없는 일에 쓴다.
static func paragraph(text: String, font_size: int, color: Color) -> Label:
	var l: Label = UiKit.para(text, font_size, color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func note(text: String) -> Label:
	return paragraph(text, read_size(), UiKit.SOFT)

static func warn(text: String) -> Label:
	return paragraph(text, read_size(), UiKit.RISK[2])

# 이름과 값이 짝을 이루는 한 줄. 값은 돌려받은 라벨에 적는다. 눈이 건너뛰지 않게 둘 사이를 벌리지 않는다.
static func fact(into: VBoxContainer, label_text: String) -> Label:
	var r: HBoxContainer = UiKit.row(UiKit.S4)
	var l: Label = UiKit.para(label_text, read_size(), UiKit.SOFT, 200.0)
	r.add_child(l)
	var v: Label = UiKit.label("", read_size(), UiKit.TEXT)
	r.add_child(v)
	into.add_child(r)
	return v

# ── 조작 ──

# 켜고 끄는 한 줄. 값을 먼저 넣고 돌려주므로, 부른 쪽이 그 뒤에 toggled 를 연결하면 만들 때는 신호가 오지 않는다.
static func toggle(label_text: String, on: bool) -> UiSwitch:
	return UiSwitch.of(label_text, on, on_off(false), on_off(true), read_size())

static func on_off(on: bool) -> String:
	return "켜짐" if on else "꺼짐"

# 토글과 같은 이유로 bar.value_changed 는 부른 쪽이 돌려받은 뒤에 연결한다. extra 는 이름과 막대 사이에 끼울 그림이다.
static func slider(label_text: String, from: float, to: float, value: float, extra: Control = null) -> UiSlide:
	return UiSlide.of(label_text, from, to, value, read_size(), extra)

static func button(text: String, kind: int = UiKit.NORMAL) -> Button:
	var b: Button = UiKit.button(text, kind, read_size() if text.length() > 24 else UiKit.BODY)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiKit.hover_focus(b)
	return b

# 여러 개를 늘어놓는 작은 버튼. now 는 지금 값이다.
static func small(text: String, now: bool = false) -> Button:
	var b: Button = UiKit.chip(text, now, false)
	b.custom_minimum_size.y = 40.0
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiKit.hover_focus(b)
	return b
