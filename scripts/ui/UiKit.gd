class_name UiKit
extends RefCounted

# 전투 밖 화면이 함께 쓰는 모양 모음. 색, 글자 크기, 여백, 판, 버튼, 초점, 선택 카드, 구분선, 등장 움직임.
# 새 화면은 여기 있는 것만으로 짜고, 숫자를 화면 파일에 박지 않는다.
#
# 수치는 docs/design/art_direction.md 6.2절을 따른다. 창과 버튼은 VEIL 이 요원의 바이저에 띄운 빛이다(LightBox). 철판도 쇠테도 그리지 않는다.
# 창은 뒤의 그림을 눌러 주는 어두운 바탕이고, 누를 수 있는 것은 그보다 조금 밝은 바탕이다.
# 고른 것에만 하늘색 빛이 들어오고 네 귀퉁이가 그것을 잡는다. 켜진 것은 한 화면에 하나다. 크기는 바뀌지 않는다.
# 색의 뜻은 게임과 같다. 시안은 VEIL 과 지금 고른 것, 주황은 위험, 보라는 정체를 숨긴 목소리, 초록은 경험치다.
# 초점(키보드, 패드)과 마우스 올림은 늘 한 자리만 가리킨다. 마우스를 올리면 초점도 그리로 옮겨 온다.

# ── 색 ────────────────────────────────────────────────────

const INK: Color = Color(0.043, 0.055, 0.075)          # 화면 바탕 0b0e13
const PLATE: Color = Color(0.075, 0.098, 0.133)        # 판 131922
const PLATE_HI: Color = Color(0.122, 0.165, 0.220)     # 고른 판. 한 단계 밝은 바탕
const EDGE: Color = Color(0.165, 0.204, 0.259)         # 판 테두리와 구분선 2a3442
const TEXT: Color = Color(0.902, 0.922, 0.949)         # 본문 e6ebf2
const SOFT: Color = Color(0.667, 0.714, 0.769)         # 보조 글
const FAINT: Color = Color(0.565, 0.612, 0.671)        # 잠긴 항목의 글
const VEIL: Color = Color(0.50, 0.88, 0.98)            # 강조색은 이것 하나다
const DANGER: Color = Color(1.0, 0.56, 0.27)
const RIVAL: Color = Color(0.85, 0.50, 1.0)
const XP: Color = Color(0.36, 0.92, 0.56)
const HEAL: Color = Color(0.93, 0.98, 1.0)       # 회복하는 것. 화면 위 하트와 같은 흰빛이다
const HURT: Color = Color(0.98, 0.42, 0.40)      # 잃은 칸과 마지막 한 칸
const RECON: Color = Color(0.62, 0.82, 1.0)
# 바탕의 색. 밝기가 네 단계다. 창, 누를 수 있는 것, 마우스가 스친 것, 고른 것.
const GLASS: Color = Color(0.020, 0.034, 0.048, 0.95)  # 창
const REST: Color = Color(0.098, 0.132, 0.170, 0.92)   # 누를 수 있는 것. 그림 위에 바로 놓여도 글이 읽힌다
const NEAR: Color = Color(0.120, 0.215, 0.262, 0.94)   # 마우스가 스친 것
const GLOW: Color = Color(0.150, 0.360, 0.420, 0.94)   # 고른 것에 들어온 빛
const GLOW_DOWN: Color = Color(0.215, 0.462, 0.540, 0.96)      # 누르는 동안
const GLOW_DEEP: Color = Color(0.060, 0.172, 0.212, 0.95)      # 여러 색의 글이 얹힌 카드와 줄을 골랐을 때. 보조 글까지 대비 4.5:1 을 지킨다
const LIT: Color = Color(0.93, 1.0, 1.0)               # 빛이 들어온 글. GLOW 위에서 대비 7:1 이다
const HOLD: Color = Color(0.625, 0.910, 0.985)         # 고른 것을 잡는 네 귀퉁이
const LINE: Color = Color(0.70, 0.85, 1.0, 0.16)       # 칸을 나누는 줄
const CAP: Color = Color(0.115, 0.145, 0.182)          # 그림으로 그린 글쇠와 그 테두리
const CAP_RIM: Color = Color(0.375, 0.440, 0.515)
# 위험도 0~3. 높을수록 주황이 짙어진다.
const RISK: Array = [Color(0.604, 0.651, 0.710), Color(0.71, 0.74, 0.78), Color(0.98, 0.76, 0.50), Color(1.0, 0.56, 0.27)]

# ── 글자 크기와 여백 ──────────────────────────────────────

const NOTE: int = 14       # 표식, 단위처럼 훑는 것
const BODY: int = 18       # 읽는 글, 버튼
const HEAD: int = 24       # 제목
const DISPLAY: int = 40    # 한 화면에 한 줄

const S1: int = 4
const S2: int = 8
const S3: int = 12
const S4: int = 16
const S5: int = 24
const S6: int = 32
const S7: int = 48

const TOUCH: float = 48.0  # 누르는 것의 최소 높이. 터치 기기에서는 touch() 가 돌려주는 값을 쓴다

enum { NORMAL, STRONG, RISKY, QUIET }   # 보통, 강조, 위험, 바탕 없이 그림 위에 얹는 목록

const FONT: String = "res://assets/fonts/Pretendard-Regular.otf"

# 말하는 글씨. 굵기 자리에 넣는다: UiKit.label(말, UiKit.SAID, 색, UiKit.SAY)
# VEIL 의 얼굴은 털실로 짠 두건이라 말도 점을 하나씩 찍은 글씨로 나온다. 옛 VEIL 과 시설의 안내판은 더 낡은 기계의 점 글씨다.
# 게임 속에 뜨는 제목과 이름과 점수도 이 글씨로 적는다. 첫 화면과 메뉴와 설정, 글쇠 안내, 길게 읽는 설명에는 쓰지 않는다(docs/design/ui_text.md).
const SAY: int = 10
const OLD: int = 11
const PRIOR: int = 12      # 옛 VEIL 의 말. 세로로 길다
const SAID: int = 24       # 점 하나가 화면의 두 점이 되어 또렷하다. 좁은 화면에서만 BODY 로 낮춘다
const SIGN: int = 36       # 점 글씨로 적는 제목. 점 글씨의 크기는 12의 배수라야 점이 고르다
const LOUD: int = 48       # 점 글씨로 화면에 한 줄

static var _fonts: Dictionary = {}

# 누르는 것의 높이. 폰(높이 390)에서 48px 이 되는 크기다. 터치 기기는 메뉴가 1.4배로, 방에서 뜨는 창이 1.1배로 커지므로
# 메뉴의 63과 방의 81이 화면에서 같은 크기다.
static func touch() -> float:
	if not OrientationGuard.is_touch_device():
		return TOUCH
	return 81.0 if (Engine.get_main_loop() as SceneTree).get_first_node_in_group("stage") != null else 63.0

# 읽는 글의 크기. 폰은 1.4배로 커지므로 한 단계 낮춰도 화면에서 20px 이다.
static func read_size(tight: bool) -> int:
	return NOTE if tight else BODY

# ── 글자 ──────────────────────────────────────────────────

# 굵기. 0 보통, 1 조금 굵게(제목, 버튼), 2 굵게(큰 제목). 글꼴이 한 벌뿐이라 획을 살짝 불린다.
static func font(weight: int = 0) -> Font:
	if weight == PRIOR:
		return Loc.prior()
	if weight >= SAY:
		return Loc.voice(weight == OLD)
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

# 줄어드는 시간과 점수처럼 자리가 흔들리면 안 되는 숫자. 글자 폭이 모두 같다.
static func digits(weight: int = 0) -> Font:
	if weight >= SAY:
		return Loc.clock()
	var key: int = 100 + weight
	if not _fonts.has(key):
		var f := FontVariation.new()
		f.base_font = load(FONT) as Font
		f.variation_embolden = 0.0 if weight <= 0 else (0.42 if weight == 1 else 0.80)
		f.opentype_features = {"tnum": 1}
		_fonts[key] = f
	return _fonts[key] as Font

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

static func style(l: Control, size: int, col: Color, weight: int = 0) -> void:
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
	return Loc.t(s).replace(" · ", ", ").replace("·", ", ")

# 길이가 말마다 다른 한 줄을 폭에 맞춘다. 넘칠 때만, 안에 든 글을 모두 같은 만큼 줄인다.
# 화면에 붙인 뒤에 부른다. 붙기 전에는 글이 아직 원문이고 눈금 같은 그림의 크기도 0 이라 폭이 틀린다.
static func fit(box: Control, width: float, least: int = 11) -> void:
	if not box.is_inside_tree():
		push_error("[UiKit] fit 을 화면에 붙이기 전에 불렀다")
		return
	var said: Array = [box] if box is Label else box.find_children("*", "Label", true, false)
	if box.get_combined_minimum_size().x > width:        # 점 글씨는 조금씩 줄이면 점이 뭉개진다. 넘치면 보통 글씨로 바꾸고 나서 줄인다
		for l in said:
			if (l as Label).get_theme_font("font") in [Loc.voice(false), Loc.voice(true)]:
				(l as Label).add_theme_font_override("font", font(1))
	for turn in 12:
		if box.get_combined_minimum_size().x <= width:
			return
		var moved: bool = false
		for l in said:
			var px: int = (l as Label).get_theme_font_size("font_size")
			if px > least:
				(l as Label).add_theme_font_size_override("font_size", px - 1)
				moved = true
		if not moved:
			return

# 한 줄에 다 들어가지 않는 글은 괄호 앞에서 줄을 나눈다. 괄호 안이 두 줄로 갈라지지 않는다.
static func break_paren(raw: String, size: int, width: float) -> String:
	var body: String = Loc.t(raw)
	var f: Font = font(0)
	var cut: int = body.find(" (")
	if cut < 0 or f.get_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width:
		return body
	if f.get_string_size(body.substr(0, cut), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		return body
	return body.substr(0, cut) + "\n" + body.substr(cut + 1)

# 폭을 넘치는 줄은 문장이 끝나는 곳에서 나눈다. 끝 낱말 하나만 다음 줄로 떨어지지 않는다.
static func break_sentence(raw: String, size: int, width: float, weight: int = 0) -> String:
	var body: String = Loc.bare(Loc.t(raw))
	var f: Font = font(weight)
	var out: PackedStringArray = PackedStringArray()
	for line in body.split("\n"):
		if f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width:
			out.append(line)
			continue
		out.append(line.replace(". ", ".\n").replace("? ", "?\n").replace("! ", "!\n"))
	return Loc.bare("\n".join(out))

# 네오둥근모에는 프랑스어의 œ 가 없다. 굵은 이웃 글꼴에서 한 글자만 빌려 오면 대문자처럼 튀므로, 옛 기계가 그러듯 oe 로 풀어 적는다.
static func _spoken(raw: String, weight: int) -> String:
	var body: String = Loc.bare(Loc.t(raw))
	return body if weight != OLD else body.replace("œ", "oe").replace("Œ", "OE")

static func text_width(raw: String, size: int, weight: int = 0) -> float:
	var body: String = _spoken(raw, weight)
	var f: Font = font(weight)
	var w: float = 0.0
	for line in body.split("\n"):
		w = maxf(w, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return w

# 폭을 넘치는 글을 되도록 적은 줄로 접는다. 나누는 자리는 TextUtil 이 고른다. 폭에 들어가는 글은 그대로 돌려준다.
# 일본어와 중국어는 띄어 쓰지 않으므로, 번역 파일에 넣어 둔 폭 없는 빈칸(U+200B)에서 접는다.
static func fold(raw: String, size: int, room: float, most: int = 0, weight: int = 0) -> String:
	var body: String = _spoken(raw, weight)
	var fits: bool = text_width(body, size, weight) <= room and (most == 0 or body.count("\n") < most)
	return body if fits else TextUtil.fold(body, font(weight), size, room, most)

# 한 줄에 다 들어가지 않으면 먼저 문장마다 줄을 바꾸고, 그래도 넘치는 문장만 접는다. 이어지는 짧은 문장은 한 줄에 둔다.
# 폭이 좁은 창에 쓴다. 거기서 fold 를 쓰면 줄 수를 아끼느라 문장 한가운데에서 나뉜다. 한국어와 일본어와 중국어에서는 줄 끝의 마침표가 빠진다(Loc.bare).
static func by_sentence(raw: String, size: int, room: float, weight: int = 0) -> String:
	var f: Font = font(weight)
	var out: PackedStringArray = PackedStringArray()
	for given in _spoken(raw, weight).split("\n"):
		var row: String = ""
		for one in _sentences(given):
			if row != "" and f.get_string_size(row + str(one), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
				out.append(row)
				row = ""
			row += str(one)
		out.append(row)
	for k in out.size():
		if k < out.size() - 1 and (out[k].ends_with(" ") or out[k].ends_with("\u200b")):
			out[k] = out[k].left(-1)      # 문장 사이의 빈칸이 줄바꿈으로 바뀐다
		if f.get_string_size(out[k], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
			out[k] = TextUtil.fold(out[k], f, size, room)
	return Loc.bare("\n".join(out))

# 문장으로 나눈다. 뒤에 붙은 빈칸은 그 문장에 남긴다.
static func _sentences(line: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var from: int = 0
	for k in range(1, line.length()):
		if TextUtil.STOPS.contains(line[k - 1]) and (line[k] == " " or line[k] == "\u200b"):
			out.append(line.substr(from, k + 1 - from))
			from = k + 1
	if from < line.length():
		out.append(line.substr(from))
	return out

# 한 줄 글. 글 속의 화살표와 별 글자는 도형으로 바꿔 끼운다.
const SIGNS: Dictionary = {"←": "left", "→": "right", "↑": "up", "↓": "down", "★": "star"}

static func flow(raw: String, size: int = BODY, col: Color = TEXT, weight: int = 0) -> HBoxContainer:
	var body: String = Loc.t(raw)
	var r: HBoxContainer = row(2)
	var run: String = ""
	for ch in body:
		if not SIGNS.has(ch):
			run += ch
			continue
		if run != "":
			r.add_child(label(run, size, col, weight))
			run = ""
		r.add_child(UiMark.of(str(SIGNS[ch]), size * 0.92, col))
	if run != "":
		r.add_child(label(run, size, col, weight))
	return r

# ── 판 ────────────────────────────────────────────────────

# 전투 화면의 글과 표식 뒤에 까는 어두운 바탕. 테두리가 없어 눈에 띄지 않고, 흰 벽 위에서도 글의 대비 4.5:1 을 지킨다.
static func shade(pad_x: float = S3, pad_y: float = S2, a: float = 0.80) -> LightBox:
	return LightBox.of(Color(INK, a), pad_x, pad_y, 7.0)

# 창의 바탕. 뒤의 그림을 눌러 주는 어둠이고 가장자리가 흐려진다. big 이면 위아래에 가는 선이 있고 바이저처럼 조금 휜다.
# 작은 것(big 이 거짓)은 표지나 알림처럼 그림 위에 잠깐 얹는 것이라 선을 긋지 않는다.
static func glass(pad_x: float = S5, pad_y: float = S4, big: bool = true, a: float = GLASS.a) -> LightBox:
	var b: LightBox = LightBox.of(Color(GLASS, a), pad_x, pad_y, 14.0 if big else 8.0)
	if big:
		b.rails = Color(VEIL, 0.34)
		b.bow = 3.5
	return b

static func panel(pad_x: float = S5, pad_y: float = S4, a: float = GLASS.a, big: bool = true) -> PanelContainer:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", glass(pad_x, pad_y, big, a))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

# 시설이 글을 띄우는 화면. 단말의 기록과 줄어드는 시간이 여기에 뜬다. VEIL 이 띄운 창이 아니므로 선이 하늘색이 아니다.
static func screen(pad_x: float = S5, pad_y: float = S4, a: float = 0.94) -> PanelContainer:
	var c: PanelContainer = panel(pad_x, pad_y, a)
	(c.get_theme_stylebox("panel") as LightBox).rails = Color(SOFT, 0.36)
	return c

# 안내에 그리는 글쇠 하나.
static func keycap() -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.set_corner_radius_all(4)
	b.corner_detail = 4
	b.anti_aliasing_size = 0.8
	b.bg_color = CAP
	b.border_color = CAP_RIM
	b.set_border_width_all(1)
	return b

# 칸을 나누는 줄.
static func divider(col: Color = LINE, thick: float = 1.0) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.custom_minimum_size = Vector2(0.0, thick)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

# 옛 VEIL 의 이름표. 막 4에서 누구인지 밝히기 전까지는 "?" 다(StageRivalMarks). 지난 판에 끝까지 가 본 사람에게는 처음부터 밝힌다.
# 자리를 빼앗은 옛 VEIL 은 VEIL 이라는 이름으로 말한다(FinalClose). 이름이 같으므로 보이지 않는 글자 하나로 가른다.
const PRIOR_NAME: String = "VEIL-1"
const PRIOR_TAKEN: String = "VEIL\u200b"

static func prior_name() -> String:
	return PRIOR_NAME if GameState.rival_lock_beat4_shown or GameState.rival_kills > 0 else "?"

static func is_prior(who: String) -> bool:
	return who == "?" or who == PRIOR_NAME or who == PRIOR_TAKEN

# 말하는 이의 얼굴. veil, rival_eye(드러난 옛 VEIL), rival_hidden(아직 숨은 옛 VEIL), agent.
static func face(who: String, s: float, mood: String = "calm") -> Control:
	if who == "veil":
		return VeilFace.bust(s, mood)
	if who.begins_with("rival"):
		return OldVeilFace.bust(s, who == "rival_hidden")
	var t := TextureRect.new()
	t.texture = load("res://assets/portraits/%s.webp" % who) as Texture2D
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(s, s)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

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
	for e in [["scroll", Color(1, 1, 1, 0.06)], ["grabber", Color(SOFT.r, SOFT.g, SOFT.b, 0.55)], ["grabber_highlight", VEIL], ["grabber_pressed", VEIL]]:
		var b := StyleBoxFlat.new()
		b.bg_color = e[1]
		b.set_corner_radius_all(3)
		b.content_margin_left = 3.0
		b.content_margin_right = 3.0
		bar.add_theme_stylebox_override(str(e[0]), b)
	return s

# ── 버튼 ──────────────────────────────────────────────────

static func button(body: String, kind: int = NORMAL, size: int = BODY, min_w: float = 0.0) -> Button:
	var b := Button.new()
	b.text = body
	b.custom_minimum_size = Vector2(min_w, touch())
	b.add_theme_font_override("font", font(1))
	b.add_theme_font_size_override("font_size", size)
	var col: Color = TEXT
	match kind:
		QUIET:      # 어두운 바탕에 글만 적힌 목록. 고른 것 하나에만 빛이 들어온다
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			lights(b, S4, S2, Color.TRANSPARENT)
			col = SOFT
		STRONG:     # 먼저 권하는 것. 빛이 반쯤 들어와 있다. 폰에는 켜진 빛(초점)이 없는 화면이 있어 이것으로 알아본다
			lights(b, S5, S2, Color(0.095, 0.245, 0.292, 0.94))
		RISKY:      # 되돌릴 수 없는 것. 빛의 색이 주황이다
			lights(b, S5, S2, Color(0.215, 0.098, 0.060, 0.94), Color(0.480, 0.205, 0.105, 0.95), DANGER.lightened(0.30))
			col = Color(1.0, 0.76, 0.58)
		_:
			lights(b, S5, S2)
	b.add_theme_color_override("font_color", col)
	return b

# 그림 위에 글만 적는 목록의 한 줄. 글이 위의 제목과 같은 자리에서 시작하고, 고른 줄에만 빛이 들어온다. 빛은 글의 양옆으로 S4 만큼 넘친다.
# 폰에는 켜진 빛(초점)이 없으므로 고르지 않은 줄에도 바탕을 깔아 누르는 것임을 알린다.
static func line_button(body: String, size: int = BODY, weight: int = 1) -> Button:
	var b := Button.new()
	b.text = body
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size.y = touch()
	b.add_theme_font_override("font", font(weight))
	b.add_theme_font_size_override("font_size", size)
	var hand: bool = OrientationGuard.is_touch_device()
	lights(b, 0.0, S2, REST if hand else Color.TRANSPARENT, GLOW, HOLD, S4)
	b.add_theme_color_override("font_color", TEXT if hand else SOFT)
	return b

# 누르는 것의 상태마다 바탕을 넣는다. rest 는 고르지 않았을 때, glow 는 골랐을 때의 바탕이고 hold 는 귀퉁이의 색이다.
# bleed 는 빛이 양옆으로 넘치는 폭, reach 는 귀퉁이가 바깥으로 나가 있는 거리다.
static func lights(b: Button, pad_x: float, pad_y: float, rest: Color = REST, glow: Color = GLOW, hold: Color = HOLD, bleed: float = 0.0, reach: float = 0.0) -> void:
	var lit: LightBox = LightBox.of(glow, pad_x, pad_y, 4.0, hold)
	var down: LightBox = LightBox.of(glow.lerp(GLOW_DOWN if hold == HOLD else hold, 0.5 if glow == GLOW_DEEP or hold != HOLD else 1.0), pad_x, pad_y, 4.0, hold.lightened(0.35))
	var near: LightBox = LightBox.of(NEAR if hold == HOLD else glow.lerp(rest, 0.6), pad_x, pad_y, 4.0)
	var idle: LightBox = LightBox.of(rest, pad_x, pad_y, 4.0)
	var shut: LightBox = LightBox.of(Color(rest, rest.a * 0.55), pad_x, pad_y, 4.0)
	for box: LightBox in [lit, down, near, idle, shut]:
		box.bleed = bleed
		box.reach = reach
	for e: Array in [["normal", idle], ["hover", near], ["focus", lit], ["pressed", down], ["hover_pressed", down], ["disabled", shut]]:
		b.add_theme_stylebox_override(str(e[0]), e[1])
	for k in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, LIT)
	b.add_theme_color_override("font_disabled_color", FAINT)
	b.focus_entered.connect(lit.close_in.bind(b))
	# 초점의 그림은 다른 상태 위에 덧그려진다. 누르는 동안에는 초점의 그림도 눌린 것으로 바꾼다.
	b.button_down.connect(func() -> void: b.add_theme_stylebox_override("focus", down))
	b.button_up.connect(func() -> void: b.add_theme_stylebox_override("focus", lit))

# 한 줄에 여러 개를 늘어놓는 작은 버튼. now 는 지금 값이다. 체크를 그려 넣고 글을 시안으로 적는다.
# lock 이 참이면 지금 값은 다시 누를 일이 없으므로 잠근다.
static func chip(body: String, now: bool = false, lock: bool = true) -> Button:
	var b: Button = button(body, NORMAL, NOTE)
	b.custom_minimum_size = Vector2(36.0, 32.0)
	for st in ["normal", "hover", "focus", "pressed", "disabled"]:
		var box: StyleBox = b.get_theme_stylebox(st)
		box.content_margin_left = 10.0 if not now else 28.0
		box.content_margin_right = 10.0
		box.content_margin_top = 5.0
		box.content_margin_bottom = 5.0
	if not now:
		return b
	b.disabled = lock
	b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal"))
	for k in ["font_color", "font_focus_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(k, VEIL if k != "font_focus_color" else LIT)
	var m: UiMark = UiMark.of("check", 13.0, VEIL)
	m.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	m.offset_left = 10.0
	m.offset_right = 23.0
	m.offset_top = -6.5
	m.offset_bottom = 6.5
	b.add_child(m)
	return b

# 내용을 자유롭게 얹는 선택 카드와, 여러 색의 글이 든 목록의 한 줄. 글자리는 부르는 쪽이 정한다.
static func card(reach: float = 0.0) -> Button:
	var b := Button.new()
	lights(b, 0.0, 0.0, REST, GLOW_DEEP, HOLD, 0.0, reach)
	return b

# 카드에 넣은 그림. 고른 카드에서만 제 밝기로 보이고 나머지는 어둡게 가라앉는다. 폰에는 고른 표시가 없으므로 모두 제 밝기다.
const DIM: Color = Color(0.52, 0.56, 0.62)

static func lit_when_chosen(b: Button, art: CanvasItem) -> void:
	if OrientationGuard.is_touch_device():
		return
	art.modulate = DIM
	for e: Array in [[b.focus_entered, Color.WHITE], [b.focus_exited, DIM]]:
		(e[0] as Signal).connect(func() -> void:
			if not art.is_inside_tree():
				return
			var tw: Tween = art.create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(art, "modulate", e[1], 0.14))

# 지금 열려 있는 탭. 고르는 중인 것은 아니지만 켜져 있으므로 빛이 옅게 들어와 있고 귀퉁이는 없다.
static func open_tab(pad_x: float, pad_y: float) -> LightBox:
	return LightBox.of(Color(0.095, 0.245, 0.292, 0.94), pad_x, pad_y, 4.0)

# 설정처럼 줄이 이어지는 목록의 한 줄. 보통은 바탕이 없고, 고른 줄에만 빛이 들어온다.
# 줄의 글이 위아래 제목과 같은 자리에서 시작하도록 빛은 글의 양옆으로 BLEED 만큼 넘쳐 그린다. 목록 쪽에 그만한 여백을 둔다.
# 누른 채 머무는 단추(켜고 끄기)가 늘 눌린 모양으로 보이지 않게 눌림도 보통과 같게 둔다.
const BLEED: float = 12.0

static func row_look(b: Button) -> void:
	for st in ["normal", "pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for st in ["hover", "hover_pressed"]:
		b.add_theme_stylebox_override(st, row_light(false))
	var lit: LightBox = row_light(true)
	b.add_theme_stylebox_override("focus", lit)
	b.focus_entered.connect(lit.close_in.bind(b))

static func row_light(chosen: bool) -> LightBox:
	var b: LightBox = LightBox.of(GLOW_DEEP if chosen else REST, 0.0, S1, 4.0, HOLD if chosen else Color.TRANSPARENT)
	b.bleed = BLEED
	return b

# 버튼 안에 얹은 내용이 여러 줄로 늘어나면 버튼의 높이도 따라 늘어난다. low 는 글이 짧을 때의 높이다.
static func hug(b: Button, inner: Container, pad_y: float = S3, low: float = 0.0) -> void:
	var fit: Callable = func() -> void:
		if is_instance_valid(inner):
			b.custom_minimum_size.y = maxf(maxf(touch(), low), inner.get_combined_minimum_size().y + pad_y)
	inner.minimum_size_changed.connect(fit)
	b.resized.connect(fit)
	fit.call()

# 그림 자체가 카드인 자리(문, 방). 누르는 넓이만 잡고 바탕은 그리지 않는다. 초점은 화면이 따로 그린다.
static func hotspot() -> Button:
	var b := Button.new()
	for st in ["normal", "hover", "focus", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	return b

# 마우스를 올리면 초점도 옮긴다. 켜진 자리가 둘이 되지 않게 한다.
# hold_s 는 화면이 뜬 직후 손이 미끄러져 고르는 사고를 막는 시간이다(arm_focus_with_delay 와 같은 값을 준다).
static func hover_focus(b: Button, hold_s: float = 0.0) -> void:
	var born: int = Time.get_ticks_msec()
	b.mouse_entered.connect(func() -> void:
		if b.disabled or b.focus_mode == Control.FOCUS_NONE or not b.is_inside_tree():
			return
		if Time.get_ticks_msec() - born >= int(hold_s * 1000.0) and not b.has_focus():
			b.grab_focus())

# 이번 프레임이 끝날 때 초점을 준다. 한 프레임에 화면이 두 번 바뀌면 처음 만든 단추는 그때 이미 떨어져 있으므로 그냥 넘어간다.
static func focus_soon(b: Control) -> void:
	var ref: WeakRef = weakref(b)
	(func() -> void:
		var c: Control = ref.get_ref() as Control
		if c != null and c.is_inside_tree():
			c.grab_focus()).call_deferred()

# 막 뜬 화면에 날아온 클릭과 탭을 secs 초 동안 받아 버린다. 마우스로 쏘던 손이나 대사를 넘기던 손이 방금 뜬 카드를 고르지 않게 한다.
# 키와 패드는 GameState.arm_focus_with_delay 가 초점을 늦춰 같은 시간만큼 막는다. 고를 것을 모두 놓은 뒤에 부른다.
static func hold_clicks(over: Node, secs: float) -> void:
	var lid := Control.new()
	lid.name = "ClickHold"
	lid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.add_child(lid)
	over.get_tree().create_timer(secs).timeout.connect(lid.queue_free)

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
