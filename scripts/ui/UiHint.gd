class_name UiHint
extends Control

# 조작 안내 한 줄. "[ ←/→ : 선택 이동   ENTER : 결정 ]" 처럼 적힌 글을 받아 글쇠 모양과 설명으로 나눠 그린다.
# 화살표는 글자가 아니라 도형으로 그린다. 폭이 모자라면 두 줄로 나눈다. 원문은 text 에 그대로 남는다.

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

var _groups: Array = []           # [{keys: [..], say: ".."}]

static func of(body: String, at: float = 0.0, size_px: int = UiKit.BODY) -> UiHint:
	var h := UiHint.new()
	h.fs = size_px
	h.align = at
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.text = body
	return h

func _ready() -> void:
	resized.connect(_remeasure)
	_remeasure()

func _parse() -> void:
	_groups.clear()
	var body: String = text.replace("]", "   ").replace("[", "   ").replace(" · ", "   ")
	while body.contains("    "):
		body = body.replace("    ", "   ")
	for part in body.split("   ", false):
		var g: String = part.strip_edges()
		if g == "":
			continue
		var key: String = g
		var say: String = ""
		if g.contains(" : "):
			key = g.get_slice(" : ", 0)
			say = g.substr(key.length() + 3)
		else:
			var cut: int = g.find(" ")
			if cut > 0:
				key = g.substr(0, cut)
				say = g.substr(cut + 1).strip_edges()
		_groups.append({"keys": _split_keys(key.strip_edges()), "say": say.strip_edges().replace("  ", " ")})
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
	if ARROWS.contains(k):
		return _cap_h()
	return maxf(_cap_h(), UiKit.font(1).get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1).x + 16.0)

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
				_cap(Rect2(x, y, w, h))
				if ARROWS.contains(key):
					_arrow(Vector2(x + w * 0.5, y + h * 0.5 - 1.0), float(DIR[key]))
				else:
					var tw: float = f1.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1).x
					draw_string(f1, Vector2(x + (w - tw) * 0.5, y + h * 0.5 + fs * 0.33 - 1.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1, key_col)
				x += w + 4.0
			if str(g["say"]) != "":
				x += 5.0
				draw_string(f0, Vector2(x, y + h * 0.5 + fs * 0.36), str(g["say"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, say_col)
				x += f0.get_string_size(str(g["say"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			x += 22.0
		y += h + 8.0

func _cap(r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(0.0, 2.0), r.size), Color(0, 0, 0, 0.55))
	draw_rect(r, Color(0.115, 0.140, 0.168, 0.96))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 1.5)), Color(0.46, 0.54, 0.62))
	draw_rect(Rect2(r.position.x, r.end.y - 2.0, r.size.x, 2.0), Color(0.045, 0.058, 0.074))

func _arrow(c: Vector2, a: float) -> void:
	var f: Vector2 = Vector2.from_angle(a)
	var o: Vector2 = f.orthogonal()
	var r: float = fs * 0.42
	draw_line(c - f * r * 0.85, c + f * r * 0.15, key_col, 2.0, true)
	var pts: PackedVector2Array = PackedVector2Array([c + f * r * 0.95, c + f * r * 0.02 + o * r * 0.62, c + f * r * 0.02 - o * r * 0.62])
	draw_colored_polygon(pts, key_col)
	pts.append(pts[0])
	draw_polyline(pts, key_col, 1.0, true)
