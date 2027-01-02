class_name KeySign
extends PanelContainer

# 훈련 구역에서 VEIL 이 바이저에 띄워 주는 조작 표지. 글쇠나 패드 단추를 크게 그리고 그 밑에 낱말 하나를 둔다.
# 터치 기기에서는 글쇠 대신 화면의 단추(TouchControls)와 같은 그림을 보여 준다.
# 입력 장치가 바뀌면 refresh() 로 다시 그린다. 폭이 달라져도 처음 잡은 가운데는 움직이지 않는다.

const CAP: float = 46.0
const RISE: float = 28.0      # twice() 의 둘째 글쇠가 올라서는 높이
const STRIDE: float = 28.0    # twice() 의 두 글쇠 사이. 이 틈에 화살표를 그린다
const DIR: Dictionary = {"←": "left", "→": "right", "↑": "up", "↓": "down"}

var kb: Array = []        # "SPACE" 같은 글쇠 이름이나 "@jump" 같은 동작 이름(지금 배정된 글쇠를 찾아 적는다). 마우스는 "LMB", "RMB". "/" 는 둘 중 아무거나라는 뜻
var pad: Array = []
var acts: Array = []      # 터치 기기에서 보여 줄 동작 이름(move_left, jump 등)
var _caps: Control = null
var _mid: Vector2 = Vector2.ZERO
var _items: Array = []    # [{kind, text, w}]
var _rise: float = 0.0
var _key_box: StyleBox = null
var _filled: float = 0.0  # 길게 누르는 표지에 빛이 찬 만큼(0~1)

static func of(kb_keys: Array, pad_keys: Array, touch_acts: Array, word: String, at: Vector2) -> KeySign:
	var s := KeySign.new()
	s.kb = kb_keys
	s.pad = pad_keys
	s.acts = touch_acts
	s._mid = at
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_theme_stylebox_override("panel", UiKit.glass(20.0, 14.0, false, 0.86))
	var v: VBoxContainer = UiKit.column(8)
	s.add_child(v)
	s._caps = Control.new()
	s._caps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s._caps.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s._caps.draw.connect(s._draw_caps)
	v.add_child(s._caps)
	if word != "":
		var l: Label = UiKit.label(word, UiKit.BODY, UiKit.TEXT, 1)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	s.refresh()
	return s

# 같은 글쇠를 두 번 누르는 표지. 둘째 글쇠를 한 단 위에 그려, 뛰어오른 뒤 공중에서 한 번 더 누른다는 것을 그림으로 보인다.
static func twice(kb_key: String, pad_key: String, act: String, word: String, at: Vector2) -> KeySign:
	var s: KeySign = of([kb_key, kb_key], [pad_key, pad_key], [act, act], word, at)
	s._rise = RISE
	s.refresh()
	return s

# 지금 누르라고 요원 곁에 잠깐 띄우는 글쇠 하나. 네 귀퉁이가 잡고 있다.
static func press(kb_key: String, pad_key: String, act: String, at: Vector2) -> KeySign:
	var s: KeySign = of([kb_key], [pad_key], [act], "", at)
	var box: LightBox = UiKit.glass(10.0, 10.0, false, 0.90)
	box.hold = UiKit.HOLD
	s.add_theme_stylebox_override("panel", box)
	s.reset_size()
	return s

# 글쇠 없이 한 줄만 적는 표지.
static func words(body: String, at: Vector2, col: Color = UiKit.TEXT) -> KeySign:
	var s := KeySign.new()
	s._mid = at
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_theme_stylebox_override("panel", UiKit.glass(20.0, 12.0, false, 0.86))
	var l: Label = UiKit.label(UiKit.fold(body, UiKit.BODY, 420.0), UiKit.BODY, col, 1)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_child(l)
	return s

# 길게 눌러야 하는 표지. 누르고 있는 동안 글쇠에 빛이 차오른다. 패드의 둥근 단추는 둘레로 돌고, 글쇠가 없는 표지는 판 전체가 찬다.
func fill(u: float) -> void:
	if is_equal_approx(u, _filled):
		return
	_filled = u
	if _caps != null:
		_caps.queue_redraw()
	else:
		queue_redraw()

func _draw() -> void:
	if _caps == null and _filled > 0.0:
		draw_style_box(_light(8), Rect2(Vector2.ZERO, Vector2(size.x * _filled, size.y)))

static func _light(round_: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(UiKit.VEIL, 0.42)
	box.set_corner_radius_all(round_)
	return box

func _ready() -> void:
	resized.connect(_seat)
	_seat()

func _seat() -> void:
	position = _mid - size * 0.5

func move_to(mid: Vector2) -> void:
	_mid = mid
	_seat()

func refresh() -> void:
	if _caps == null:
		return
	_items.clear()
	if OrientationGuard.is_touch_device():
		for a in acts:
			_items.append({"kind": "touch", "text": str(a), "w": CAP + 10.0})
	else:
		var on_pad: bool = GameState.is_pad_mode()
		for k in (pad if on_pad else kb):
			_items.append(_item(str(k), on_pad))
	var w: float = 0.0
	for it in _items:
		w += float((it as Dictionary)["w"]) + (_gap() if w > 0.0 else 0.0)
	_caps.custom_minimum_size = Vector2(w, CAP + (10.0 if OrientationGuard.is_touch_device() else 0.0) + _rise)
	_caps.queue_redraw()
	reset_size()

func _gap() -> float:
	return STRIDE if _rise > 0.0 else 8.0

func _item(k: String, on_pad: bool) -> Dictionary:
	if k.begins_with("@"):
		k = GameState.action_label(k.substr(1))
	if k == "/":
		return {"kind": "or", "text": k, "w": 14.0}
	if k == "LMB" or k == "RMB":
		return {"kind": "mouse", "text": k, "w": 36.0}
	if on_pad and PadMark.knows(k):
		return {"kind": "pad", "text": k, "w": PadMark.wide(k, CAP)}
	if DIR.has(k):
		return {"kind": "dir", "text": k, "w": CAP}
	return {"kind": "key", "text": k, "w": maxf(CAP, UiKit.text_width(k, _fs(k), 1) + 24.0)}

func _fs(k: String) -> int:
	return UiKit.HEAD if k.length() <= 2 else UiKit.BODY

func _draw_caps() -> void:
	if _key_box == null:
		_key_box = UiKit.keycap()
	var x: float = 0.0
	var h: float = _caps.size.y - _rise
	for i in _items.size():
		var d: Dictionary = _items[i]
		var w: float = float(d["w"])
		var t: String = str(d["text"])
		var c := Vector2(x + w * 0.5, h * 0.5 + (_rise if i == 0 else 0.0))
		if i > 0 and _rise > 0.0:
			_climb(Vector2(x - STRIDE + 6.0, h * 0.5 + _rise - 2.0), Vector2(x - 7.0, h * 0.5 + 1.0))
		match str(d["kind"]):
			"or":
				_write(t, c, UiKit.HEAD, UiKit.SOFT)
			"mouse":
				_mouse(c, t == "LMB")
			"dir":
				_caps.draw_style_box(_key_box, Rect2(x, c.y - CAP * 0.5, w, CAP))
				TouchControls.draw_sign(_caps, str(DIR[t]), c, CAP * 0.5, UiKit.TEXT)
			"pad":
				PadMark.draw(_caps, t, c, CAP)
				if _filled > 0.0:
					_caps.draw_arc(c, CAP * 0.5 + 4.0, -PI * 0.5, -PI * 0.5 + TAU * _filled, 48, UiKit.VEIL, 4.25, true)
			"touch":
				var look: Array = TouchControls.LOOK[t]
				_caps.draw_circle(c, w * 0.5, UiKit.INK, true, -1.0, true)
				_caps.draw_arc(c, w * 0.5 - 1.0, 0.0, TAU, 48, TouchControls.EDGE_COL, 3.25, true)
				TouchControls.draw_sign(_caps, str(look[0]), c, w * 0.5, look[1])
			_:
				_caps.draw_style_box(_key_box, Rect2(x, c.y - CAP * 0.5, w, CAP))
				if _filled > 0.0:
					_caps.draw_style_box(_light(6), Rect2(x + 1.0, c.y - CAP * 0.5 + 1.0, (w - 2.0) * _filled, CAP - 2.0))
				_write(t, c, _fs(t), UiKit.TEXT)
		x += w + _gap()

# 두 글쇠 사이를 오르는 화살표.
func _climb(from: Vector2, to: Vector2) -> void:
	var f: Vector2 = (to - from).normalized()
	var o: Vector2 = f.orthogonal()
	_caps.draw_line(from, to - f * 6.0, UiKit.SOFT, 4.25, true)
	_caps.draw_colored_polygon(PackedVector2Array([to + f * 3.0, to - f * 7.0 + o * 6.0, to - f * 7.0 - o * 6.0]), UiKit.SOFT)

func _write(t: String, c: Vector2, fs: int, col: Color) -> void:
	var f: Font = UiKit.font(1)
	_caps.draw_string(f, c + Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

# 마우스. 누를 단추만 사격의 노랑으로 칠한다.
func _mouse(c: Vector2, left: bool) -> void:
	var body := StyleBoxFlat.new()
	body.bg_color = UiKit.CAP
	body.border_color = UiKit.CAP_RIM
	body.set_border_width_all(1)
	body.set_corner_radius_all(16)
	var r := Rect2(c - Vector2(17.0, 23.0), Vector2(34.0, 46.0))
	_caps.draw_style_box(body, r)
	var hot := StyleBoxFlat.new()
	hot.bg_color = Color(1.0, 0.88, 0.45)
	if left:
		hot.corner_radius_top_left = 15
	else:
		hot.corner_radius_top_right = 15
	_caps.draw_style_box(hot, Rect2(r.position + Vector2(1.0 if left else 17.5, 1.0), Vector2(15.5, 19.0)))
	_caps.draw_line(c + Vector2(-17.0, -2.5), c + Vector2(17.0, -2.5), body.border_color, 2.25, true)
	_caps.draw_line(c + Vector2(0.0, -23.0), c + Vector2(0.0, -2.5), body.border_color, 2.25, true)
	_caps.draw_line(c + Vector2(0.0, -17.0), c + Vector2(0.0, -10.0), UiKit.TEXT, 4.25, true)
