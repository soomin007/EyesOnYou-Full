class_name UiHint
extends Control

# 조작 안내 한 줄. "←/→ : 이동   ENTER : 선택" 처럼 적힌 글을 받아 글쇠 모양과 설명으로 나눠 그린다.
# 묶음 사이는 띄어쓰기 세 칸, 글쇠와 설명 사이는 " : " 이다.
# 화살표는 글자가 아니라 도형으로 그린다. 폭이 모자라면 두 줄로 나눈다. 원문은 text 에 그대로 남는다.
# 글쇠는 누를 수 있는 버튼과 헷갈리지 않게 낮고 작다. 쇠테와 등이 없다.

const ARROWS: String = "←→↑↓"
const DIR: Dictionary = {"→": 0.0, "↓": PI * 0.5, "←": PI, "↑": -PI * 0.5}

var text: String = "":
	set(v):
		if v != text:
			text = v
			_parse()
var fs: int = UiKit.BODY
var align: float = 0.0            # 0 왼쪽, 0.5 가운데, 1 오른쪽
var key_col: Color = UiKit.TEXT
var say_col: Color = UiKit.SOFT
var on_pad: bool = false          # 컨트롤러의 버튼으로 그린다(PadMark). 글을 넣을 때 쥐고 있는 것을 따른다
var _pads_only: bool = false

var _groups: Array = []           # [{keys: [..], say: ".."}]
var _kb: String = ""
var _pad: String = ""             # two() 로 만들었을 때만 있다
var _cap_box: StyleBox = _make_cap()

static func of(body: String, at: float = 0.0, size_px: int = UiKit.BODY) -> UiHint:
	var h := UiHint.new()
	h.fs = size_px
	h.align = at
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.text = body
	return h

# 글쇠로 할 때의 글과 패드로 할 때의 글을 함께 받는다. 화면이 떠 있는 동안 손에 잡은 것이 바뀌면 스스로 바꿔 적는다.
# 글쇠 이름이 든 안내는 이것으로 만든다(tools/name_lint.py 가 본다). 한 가지만 적어 두면 패드를 쥔 사람이 누를 것을 찾지 못한다.
static func two(kb: String, pad: String, at: float = 0.0, size_px: int = UiKit.BODY) -> UiHint:
	var h: UiHint = of(GameState.hint(kb, pad), at, size_px)
	h._kb = kb
	h._pad = pad
	h.custom_minimum_size.x = h.natural_width()
	return h

# 무엇을 쥐고 있든 컨트롤러의 버튼만 적는 줄(설정의 조작 표).
static func pads(body: String, at: float = 0.0, size_px: int = UiKit.BODY) -> UiHint:
	var h: UiHint = of("", at, size_px)
	h._pads_only = true
	h.text = body
	return h

func _follow(_kind: String) -> void:
	if text == GameState.hint(_kb, _pad):
		_parse()
	text = GameState.hint(_kb, _pad)
	custom_minimum_size.x = natural_width()

static func _make_cap() -> StyleBox:
	if UiKit.steel():
		return SteelBox.of("cap")
	var b: StyleBoxFlat = UiKit.plate("hover")
	b.set_corner_radius_all(4)
	b.border_color = UiKit.EDGE.lightened(0.16)
	return b

func _ready() -> void:
	resized.connect(_remeasure)
	if _pad != "":
		GameState.input_kind_changed.connect(_follow)
	_remeasure()

func _parse() -> void:
	_groups.clear()
	on_pad = _pads_only or GameState.is_pad_mode()
	var raw: PackedStringArray = text.split("   ", false)
	var said: PackedStringArray = Loc.t(text).split("   ", false)
	for i in said.size():
		var g: String = said[i].strip_edges()
		if g == "":
			continue
		var key: String = g.get_slice(" : ", 0)
		var keys: Array = _split_keys(key.strip_edges())
		if on_pad and raw.size() == said.size():
			# 버튼은 번역한 이름이 아니라 원문의 이름으로 찾는다
			var own: Array = _split_keys(raw[i].strip_edges().get_slice(" : ", 0).strip_edges())
			if own.size() == keys.size() and own.all(PadMark.knows):
				keys = own
		_groups.append({"keys": keys, "say": g.substr(key.length() + 3).strip_edges().replace("  ", " ")})
	_remeasure()
	queue_redraw()

func _split_keys(key: String) -> Array:
	var out: Array = []
	for tok in key.split("/", false):
		var t: String = str(tok).strip_edges()
		var only_arrows: bool = t != ""
		for ch in t:
			if not ARROWS.contains(ch):
				only_arrows = false
		if only_arrows:
			for ch in t:
				out.append(ch)
		else:
			out.append(t)
	return out

func _cap_h() -> float:
	return fs + 10.0

func _key_w(k: String) -> float:
	if on_pad and PadMark.knows(k):
		return PadMark.wide(k, _cap_h())
	if ARROWS.contains(k):
		return _cap_h()
	return maxf(_cap_h(), UiKit.font(1).get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 16.0)

func _group_w(g: Dictionary) -> float:
	var w: float = 0.0
	for k in g["keys"]:
		w += _key_w(str(k)) + 4.0
	if str(g["say"]) != "":
		w += 5.0 + UiKit.font(0).get_string_size(str(g["say"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	return w

func _lines() -> Array:
	var lines: Array = [[]]
	var x: float = 0.0
	var room: float = size.x if size.x > 8.0 else 100000.0
	for g in _groups:
		var w: float = _group_w(g)
		var last: Array = lines[lines.size() - 1]
		if not last.is_empty() and x + 22.0 + w > room:
			lines.append([g])
			x = w
		else:
			x += w + (22.0 if not last.is_empty() else 0.0)
			last.append(g)
	return lines

func _remeasure() -> void:
	if fs <= 0:
		return
	custom_minimum_size.y = _lines().size() * (_cap_h() + 8.0) - 8.0
	queue_redraw()

func natural_width() -> float:
	var w: float = 0.0
	for g in _groups:
		w += _group_w(g) + (22.0 if w > 0.0 else 0.0)
	return w

func _draw() -> void:
	# 글쇠를 먼저 모두 그리고 글을 얹는다. 같은 그림판을 쓰는 것끼리 이어 그려야 한 번에 그려진다.
	_pass(true)
	_pass(false)

func _pass(caps: bool) -> void:
	var y: float = 0.0
	var h: float = _cap_h()
	var f0: Font = UiKit.font(0)
	var f1: Font = UiKit.font(1)
	for ln in _lines():
		var total: float = 0.0
		for g in ln:
			total += _group_w(g) + (22.0 if total > 0.0 else 0.0)
		var x: float = (size.x - total) * align
		for g in ln:
			for k in g["keys"]:
				var key: String = str(k)
				var w: float = _key_w(key)
				if on_pad and PadMark.knows(key):
					if caps:
						PadMark.draw(self, key, Vector2(x + w * 0.5, y + h * 0.5), h)
				elif caps:
					draw_style_box(_cap_box, Rect2(x, y, w, h))
				elif ARROWS.contains(key):
					_arrow(Vector2(x + w * 0.5, y + h * 0.5 - 1.0), float(DIR[key]))
				else:
					var tw: float = f1.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
					draw_string(f1, Vector2(x + (w - tw) * 0.5, y + h * 0.5 + fs * 0.33 ), key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, key_col)
				x += w + 4.0
			if str(g["say"]) != "":
				x += 5.0
				if not caps:
					draw_string(f0, Vector2(x, y + h * 0.5 + fs * 0.36), str(g["say"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, say_col)
				x += f0.get_string_size(str(g["say"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			x += 22.0
		y += h + 8.0

func _arrow(c: Vector2, a: float) -> void:
	var f: Vector2 = Vector2.from_angle(a)
	var o: Vector2 = f.orthogonal()
	var r: float = fs * 0.42
	draw_line(c - f * r * 0.85, c + f * r * 0.15, key_col, 3.25, true)
	var pts: PackedVector2Array = PackedVector2Array([c + f * r * 0.95, c + f * r * 0.02 + o * r * 0.62, c + f * r * 0.02 - o * r * 0.62])
	draw_colored_polygon(pts, key_col)
	pts.append(pts[0])
	draw_polyline(pts, key_col, 2.25, true)
