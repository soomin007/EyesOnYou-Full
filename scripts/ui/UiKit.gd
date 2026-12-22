class_name UiKit
extends RefCounted

# 전투 밖 화면이 함께 쓰는 모양 모음. 색, 글자 크기, 여백, 판, 버튼, 초점, 선택 카드, 구분선, 등장 움직임.
# 새 화면은 여기 있는 것만으로 짜고, 숫자를 화면 파일에 박지 않는다.
#
# 재료는 인게임 그림에서 가져온다. 판은 윗변에 빛이 걸린 강판이고, 고른 것에는 나트륨등이 켜진다.
#   버튼 = 불 켜진 표지판(주황 바탕, 검은 글씨)   카드 = 위에서 등이 비춘 강판(주황 테두리)
# 색의 뜻은 게임과 같다. 시안은 VEIL, 보라는 정체를 숨긴 목소리, 빨강과 주황은 위험, 초록은 경험치다.
# 초점(키보드, 패드)과 마우스 올림은 늘 한 자리만 가리킨다. 마우스를 올리면 초점도 그리로 옮겨 온다.

# ── 색 ────────────────────────────────────────────────────

const INK: Color = Color(0.016, 0.022, 0.032)          # 화면 바닥
const PLATE: Color = Color(0.080, 0.100, 0.122)        # 판 위쪽
const PLATE_LOW: Color = Color(0.046, 0.060, 0.076)    # 판 아래쪽
const LIP: Color = Color(0.40, 0.48, 0.56)             # 판 윗변의 빛
const HAIR: Color = Color(0.23, 0.28, 0.33)            # 구분선
const TEXT: Color = Color(0.93, 0.94, 0.93)            # 본문
const SOFT: Color = Color(0.70, 0.76, 0.80)            # 보조 글
const FAINT: Color = Color(0.53, 0.60, 0.66)           # 가장 옅은 글(판 위 대비 4.5:1 이상)
const LAMP: Color = Color(1.0, 0.74, 0.42)             # 나트륨등. 초점과 갈 곳
const LAMP_HI: Color = Color(1.0, 0.88, 0.66)
const ON_LAMP: Color = Color(0.105, 0.070, 0.030)      # 주황 판 위의 글씨
const DANGER: Color = Color(1.0, 0.42, 0.34)
const VEIL: Color = Color(0.50, 0.88, 0.98)
const RIVAL: Color = Color(0.85, 0.50, 1.0)
const XP: Color = Color(0.36, 0.92, 0.56)
const HEAL: Color = Color(0.98, 0.36, 0.34)
const RECON: Color = Color(0.62, 0.82, 1.0)

# ── 글자 크기와 여백 ──────────────────────────────────────

const NOTE: int = 14       # 표식, 단위처럼 읽지 않고 훑는 것
const BODY: int = 16       # 읽는 글
const LEAD: int = 18
const HEAD: int = 22
const TITLE: int = 30
const DISPLAY: int = 44

const S1: int = 4
const S2: int = 8
const S3: int = 12
const S4: int = 16
const S5: int = 24
const S6: int = 32
const S7: int = 48

const TOUCH: float = 48.0  # 손가락으로 누르는 것의 최소 높이

enum { NORMAL, STRONG, RISKY, QUIET }   # 보통, 강조, 위험, 바탕 없이 그림 위에 얹는 목록

const FONT: String = "res://assets/fonts/Pretendard-Regular.otf"
const GRAIN: String = "res://assets/fx/grain.png"

static var _fonts: Dictionary = {}
static var _grain: Texture2D = null

# ── 글자 ──────────────────────────────────────────────────

# 굵기. 0 보통, 1 조금 굵게(제목, 버튼), 2 굵게(큰 제목). 글꼴이 한 벌뿐이라 획을 살짝 불린다.
static func font(weight: int = 0) -> Font:
	if not _fonts.has(weight):
		var base: Font = load(FONT) as Font
		if weight <= 0:
			_fonts[weight] = base
		else:
			var f := FontVariation.new()
			f.base_font = base
			f.variation_embolden = 0.42 if weight == 1 else 0.80
			_fonts[weight] = f
	return _fonts[weight] as Font

static func label(body: String, size: int = BODY, col: Color = TEXT, weight: int = 0) -> Label:
	var l := Label.new()
	l.text = body
	style(l, size, col, weight)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# 여러 줄로 감기는 글. 어절 가운데에서 꺾이지 않는다.
static func para(body: String, size: int = BODY, col: Color = TEXT, width: float = 0.0, weight: int = 0) -> Label:
	var l: Label = label(TextUtil.keep_all(body), size, col, weight)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	l.add_theme_constant_override("line_spacing", int(round(size * 0.34)))
	return l

static func style(l: Label, size: int, col: Color, weight: int = 0) -> void:
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)

# 그림 위에 바로 얹는 글에 어두운 테두리를 둘러 바탕과 떼어 놓는다.
static func ground(l: Label, w: int = 6, a: float = 0.72) -> Label:
	l.add_theme_color_override("font_outline_color", Color(INK.r, INK.g, INK.b, a))
	l.add_theme_constant_override("outline_size", w)
	return l

# 원문에서 낱말을 잇던 가운데 점을 쉼표로 바꿔 보여 준다. 저장하는 글은 건드리지 않는다.
static func plain(s: String) -> String:
	return s.replace(" · ", ", ").replace("·", ", ")

# ── 판 ────────────────────────────────────────────────────

static func plate(pad_x: float = S4, pad_y: float = S3) -> UiPlate:
	var p := UiPlate.new()
	p.top = Color(PLATE.r, PLATE.g, PLATE.b, 0.95)
	p.bottom = Color(PLATE_LOW.r, PLATE_LOW.g, PLATE_LOW.b, 0.96)
	p.lip = LIP
	p.halo = Color(0, 0, 0, 0.42)
	p.halo_r = 14.0
	p.halo_dy = 4.0
	p.grain = 0.05
	return p.pad(pad_x, pad_y)

# 켜진 판. 버튼의 초점이다.
static func lamp_plate(col: Color = LAMP, pad_x: float = S4, pad_y: float = S2) -> UiPlate:
	var p := UiPlate.new()
	p.top = col.lerp(Color.WHITE, 0.22)
	p.bottom = col.darkened(0.14)
	p.lip = col.lerp(Color.WHITE, 0.72)
	p.edge = Color(1, 1, 1, 0.20)
	p.halo = Color(col.r, col.g, col.b, 0.30)
	p.halo_r = 16.0
	p.grain = 0.05
	return p.pad(pad_x, pad_y)

static func card_plate(state: String, col: Color = LAMP, pad_x: float = S4, pad_y: float = S3) -> UiPlate:
	var p: UiPlate = plate(pad_x, pad_y)
	match state:
		"hover":
			p.lip = col.lerp(LIP, 0.35)
			p.fall = Color(col.r, col.g, col.b, 0.07)
		"focus":
			p.top = PLATE.lerp(col, 0.16)
			p.bottom = PLATE_LOW.lerp(col, 0.05)
			p.fall = Color(col.r, col.g, col.b, 0.16)
			p.lip = col.lerp(Color.WHITE, 0.45)
			p.lip_h = 3.0
			p.line = col
			p.halo = Color(col.r, col.g, col.b, 0.26)
			p.halo_r = 20.0
			p.halo_dy = 0.0
		"pressed":
			p.top = PLATE_LOW
			p.line = col
		"disabled":
			p.top = Color(PLATE_LOW.r, PLATE_LOW.g, PLATE_LOW.b, 0.86)
			p.bottom = Color(PLATE_LOW.r, PLATE_LOW.g, PLATE_LOW.b, 0.86)
			p.lip = Color(HAIR.r, HAIR.g, HAIR.b, 0.8)
			p.lip_h = 1.0
	return p

static func panel(pad_x: float = S5, pad_y: float = S4) -> PanelContainer:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", plate(pad_x, pad_y))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func divider(col: Color = HAIR, thick: float = 1.0) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.custom_minimum_size = Vector2(0.0, thick)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func gap(h: float, w: float = 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func column(sep: int = S2) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

static func row(sep: int = S2) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h

# 세로로만 미는 자리. 막대는 가늘게 두고 바탕은 비운다.
static func scroll() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bar: VScrollBar = s.get_v_scroll_bar()
	bar.custom_minimum_size.x = 6.0
	for e in [["scroll", Color(1, 1, 1, 0.05)], ["grabber", Color(SOFT.r, SOFT.g, SOFT.b, 0.55)], ["grabber_highlight", LAMP], ["grabber_pressed", LAMP]]:
		var b := StyleBoxFlat.new()
		b.bg_color = e[1]
		b.content_margin_left = 3.0
		b.content_margin_right = 3.0
		bar.add_theme_stylebox_override(str(e[0]), b)
	return s

# ── 버튼 ──────────────────────────────────────────────────

static func button(body: String, kind: int = NORMAL, size: int = LEAD, min_w: float = 0.0) -> Button:
	var b := Button.new()
	b.text = body
	b.custom_minimum_size = Vector2(min_w, maxf(TOUCH, size * 2.2))
	b.add_theme_font_override("font", font(1))
	b.add_theme_font_size_override("font_size", size)
	var pad_x: float = S4 if kind == QUIET else S5
	var hot: Color = DANGER if kind == RISKY else LAMP
	var base := plate(pad_x, S2)
	base.halo_r = 6.0
	base.halo_dy = 2.0
	var col: Color = TEXT
	match kind:
		QUIET:
			base = UiPlate.new()
			base.top = Color(0, 0, 0, 0)
			base.bottom = Color(0, 0, 0, 0)
			base.lip = Color(0, 0, 0, 0)
			base.edge = Color(0, 0, 0, 0)
			base.pad(pad_x, S2)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		STRONG:
			base.line = Color(LAMP.r, LAMP.g, LAMP.b, 0.75)
			base.line_w = 1.0
			col = LAMP_HI
		RISKY:
			base.line = Color(DANGER.r, DANGER.g, DANGER.b, 0.70)
			base.line_w = 1.0
			col = Color(1.0, 0.72, 0.66)
	var over: UiPlate = base.copy()
	if kind == QUIET:
		over.top = Color(hot.r, hot.g, hot.b, 0.10)
		over.bottom = Color(hot.r, hot.g, hot.b, 0.04)
	else:
		over.fall = Color(hot.r, hot.g, hot.b, 0.10)
		over.lip = hot
	var lit: UiPlate = lamp_plate(hot if kind != RISKY else Color(0.86, 0.27, 0.20), pad_x, S2)
	var down: UiPlate = lit.copy()
	down.top = lit.bottom
	down.halo_r = 6.0
	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", over)
	b.add_theme_stylebox_override("focus", lit)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("hover_pressed", down)
	b.add_theme_stylebox_override("disabled", card_plate("disabled", hot, pad_x, S2) if kind != QUIET else base)
	var on_lit: Color = ON_LAMP if kind != RISKY else Color(1.0, 0.97, 0.95)
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_focus_color", on_lit)
	b.add_theme_color_override("font_pressed_color", on_lit)
	b.add_theme_color_override("font_hover_pressed_color", on_lit)
	b.add_theme_color_override("font_hover_color", col.lerp(Color.WHITE, 0.4))
	b.add_theme_color_override("font_disabled_color", FAINT)
	# 올림 상태의 글자색은 초점 여부를 모른다. 초점이 바뀔 때 함께 바꿔 준다.
	b.focus_entered.connect(func() -> void: b.add_theme_color_override("font_hover_color", on_lit))
	b.focus_exited.connect(func() -> void: b.add_theme_color_override("font_hover_color", col.lerp(Color.WHITE, 0.4)))
	return b

# 내용을 자유롭게 얹는 선택 카드. 아이콘과 여러 줄 글이 들어가므로 바탕을 통째로 켜지 않고 테두리와 빛만 켠다.
static func card(col: Color = LAMP, pad_x: float = S4, pad_y: float = S3) -> Button:
	var b := Button.new()
	b.add_theme_stylebox_override("normal", card_plate("normal", col, pad_x, pad_y))
	b.add_theme_stylebox_override("hover", card_plate("hover", col, pad_x, pad_y))
	b.add_theme_stylebox_override("focus", card_plate("focus", col, pad_x, pad_y))
	b.add_theme_stylebox_override("pressed", card_plate("pressed", col, pad_x, pad_y))
	b.add_theme_stylebox_override("hover_pressed", card_plate("pressed", col, pad_x, pad_y))
	b.add_theme_stylebox_override("disabled", card_plate("disabled", col, pad_x, pad_y))
	return b

# 그림 자체가 카드인 자리(문, 방). 누르는 넓이만 잡고 바탕은 그리지 않는다. 초점은 화면이 따로 그린다.
static func hotspot() -> Button:
	var b := Button.new()
	for st in ["normal", "hover", "focus", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	return b

# 켜고 끄는 문패. 누르는 것은 바깥의 hotspot 이고 이것은 이름과 불빛만 맡는다.
static func tag(body: String, size: int = LEAD, pad_x: float = S5, pad_y: float = S2) -> PanelContainer:
	var c := PanelContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: Label = label(body, size, TEXT, 1)
	l.name = "Name"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(l)
	c.set_meta("pad", Vector2(pad_x, pad_y))
	tag_light(c, false)
	return c

static func tag_light(c: PanelContainer, on: bool, col: Color = LAMP) -> void:
	var pad: Vector2 = c.get_meta("pad", Vector2(S5, S2))
	c.add_theme_stylebox_override("panel", lamp_plate(col, pad.x, pad.y) if on else plate(pad.x, pad.y))
	(c.get_node("Name") as Label).add_theme_color_override("font_color", ON_LAMP if on else TEXT)

# 마우스를 올리면 초점도 옮긴다. 켜진 자리가 둘이 되지 않게 한다.
# hold_s 는 화면이 뜬 직후 손이 미끄러져 고르는 사고를 막는 시간이다(arm_focus_with_delay 와 같은 값을 준다).
static func hover_focus(b: Button, hold_s: float = 0.0) -> void:
	var born: int = Time.get_ticks_msec()
	b.mouse_entered.connect(func() -> void:
		if b.disabled or b.focus_mode == Control.FOCUS_NONE or not b.is_inside_tree():
			return
		if Time.get_ticks_msec() - born >= int(hold_s * 1000.0) and not b.has_focus():
			b.grab_focus())

# 목록의 위아래 끝을 이어 초점이 막히지 않게 한다. vertical 이 거짓이면 좌우로 잇는다.
static func ring_focus(items: Array, vertical: bool = true) -> void:
	var n: int = items.size()
	for k in n:
		var c: Control = items[k] as Control
		var prev: Control = items[(k + n - 1) % n] as Control
		var next: Control = items[(k + 1) % n] as Control
		var a: NodePath = c.get_path_to(prev)
		var z: NodePath = c.get_path_to(next)
		if vertical:
			c.focus_neighbor_top = a
			c.focus_neighbor_bottom = z
		else:
			c.focus_neighbor_left = a
			c.focus_neighbor_right = z
		c.focus_previous = a
		c.focus_next = z

# ── 움직임 ────────────────────────────────────────────────

# 짧은 등장. 살짝 아래에서 올라오며 나타난다. 컨테이너 안의 노드는 자리를 컨테이너가 정하므로 slide 를 0 으로 둔다.
static func enter(c: CanvasItem, delay: float = 0.0, slide: float = 0.0, dur: float = 0.26) -> void:
	c.modulate.a = 0.0
	var tw: Tween = c.create_tween().set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, dur).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if slide != 0.0 and c is Control:
		var ctl: Control = c as Control
		var y: float = ctl.position.y
		ctl.position.y = y + slide
		tw.tween_property(ctl, "position:y", y, dur * 1.3).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

# ── 재료 ──────────────────────────────────────────────────

# 판에 얹는 금속 결. 배경 셰이더가 쓰는 결 그림의 초록 채널(솔질한 금속)을 밝은 점과 어두운 점으로 바꿔 둔다.
static func grain_texture() -> Texture2D:
	if _grain == null:
		var src: Texture2D = load(GRAIN) as Texture2D
		var img: Image = src.get_image() if src != null else null
		if img == null:
			return null
		img = img.duplicate() as Image
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		var data: PackedByteArray = img.get_data()
		for k in range(0, data.size(), 4):
			var g: int = data[k + 1] - 128
			var lum: int = 255 if g > 0 else 0
			data[k] = lum
			data[k + 1] = lum
			data[k + 2] = lum
			data[k + 3] = mini(255, absi(g) * 2)
		_grain = ImageTexture.create_from_image(Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data))
	return _grain
