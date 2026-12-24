class_name VisorPane
extends PanelContainer

# 요원의 바이저에 뜨는 말의 창. 판이 아니라 빛이라서 테두리가 없고 가장자리가 흐려진다.
# VEIL 이 적을 짚을 때 쓰는 네 귀퉁이 조준틀(VeilSight)이 바깥에서 조여들어 자리를 잡고, 그 속에 어두운 띠와 아주 옅은 점 격자만 깐다.
# 말하는 이의 이름은 작은 렌즈와 함께 윗선이 끊긴 자리에 앉는다. 렌즈는 화면 귀퉁이의 눈(VeilEye)과 같은 물건이다.
# 바이저가 둥글어 위아래의 가는 선이 조금 휜다. 글은 휘지도 흔들리지도 않는다.
# 라이벌이 말하면 같은 화면을 빼앗긴 것이다. 보라색이고 귀퉁이 하나가 어긋나 있다.

const ARM: float = 18.0          # 조준틀 한 팔의 길이
const BOW: float = 3.5           # 위아래 선이 가운데에서 부푸는 높이
const SOFT_EDGE: float = 12.0    # 거기서 다시 흐려지며 사라지는 폭
const CLOSE_T: float = 0.30      # 조여드는 시간
const DOT: float = 8.0           # 점 격자의 간격
const GROUND: Color = Color(0.020, 0.034, 0.048)

static var _dots: ImageTexture = null

var tone: Color = UiKit.VEIL
var stolen: bool = false
var fill: float = 0.88
var over: float = 12.0            # 띠가 조준틀 바깥으로 넘치는 폭. 윗선에 걸친 이름도 이 어두운 띠 위에 놓인다
var body: VBoxContainer = null    # 내용은 여기에 얹는다
var _head: HBoxContainer = null   # 렌즈와 이름
var _pad: float = 0.0
var _wide: float = 0.0            # 조준틀이 아직 벌어져 있는 거리
var _show: float = 1.0

static func of(tone_: Color, pad_x: float, pad_y: float, who: String = "", stolen_: bool = false) -> VisorPane:
	var p := VisorPane.new()
	p.tone = tone_
	p.stolen = stolen_
	p._pad = pad_x
	var room := StyleBoxEmpty.new()
	room.content_margin_left = pad_x
	room.content_margin_right = pad_x
	room.content_margin_top = pad_y
	room.content_margin_bottom = pad_y
	p.add_theme_stylebox_override("panel", room)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED      # 점 격자
	p.body = UiKit.column(UiKit.S2)
	p.body.alignment = BoxContainer.ALIGNMENT_CENTER
	p.body.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	p.add_child(p.body)
	if who != "":
		p._name(who)
	return p

# 이름은 틀의 윗선에 걸친다. 컨테이너가 자리를 옮기지 않게 Node2D 아래에 둔다.
func _name(who: String) -> void:
	var at := Node2D.new()
	at.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	add_child(at)
	_head = UiKit.row(9)
	_head.add_child(Lens.new(tone, 22.0))
	_head.add_child(UiKit.label(who, UiKit.BODY, tone, 1))
	at.add_child(_head)
	var seat: Callable = func() -> void:
		_head.position = Vector2(_pad, -_head.size.y * 0.5).round()
		queue_redraw()
	_head.resized.connect(seat)
	seat.call()

# 말을 꺼낼 때 부른다. far 만큼 벌어진 조준틀이 조여들며 자리를 잡는다. fresh 면 띠도 함께 나타난다.
func close_in(far: float, fresh: bool) -> void:
	_wide = far
	_show = 0.0 if fresh else 1.0
	var tw: Tween = create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(func(v: float) -> void:
		_wide = v
		queue_redraw(), far, 0.0, CLOSE_T).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if fresh:
		tw.tween_property(self, "_show", 1.0, CLOSE_T * 0.6)
		if _head != null:
			_head.modulate.a = 0.0
			tw.tween_property(_head, "modulate:a", 1.0, CLOSE_T * 0.6)

static func _dot_tile() -> ImageTexture:
	if _dots == null:
		var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 0))
		for p in [Vector2i(7, 7), Vector2i(8, 7), Vector2i(7, 8), Vector2i(8, 8)]:
			img.set_pixelv(p, Color.WHITE)
		_dots = ImageTexture.create_from_image(img)
	return _dots

# 가운데가 부푼 가로선의 점들. lift 가 음수면 위로 부푼다.
func _bowed(x0: float, x1: float, y: float, lift: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n + 1:
		var x: float = lerpf(x0, x1, float(k) / float(n))
		var u: float = (x / maxf(1.0, size.x)) * 2.0 - 1.0
		pts.append(Vector2(x, y + lift * (1.0 - u * u)))
	return pts

func _draw() -> void:
	_draw_band()
	var gap: float = ARM + 8.0
	var after: float = gap if _head == null else _head.position.x + _head.size.x + 12.0
	var line := Color(tone.r, tone.g, tone.b, 0.26 * _show)
	draw_polyline(_bowed(after, size.x - gap, 0.0, -BOW, 28), line, 1.5, true)
	draw_polyline(_bowed(gap, size.x - gap, size.y, BOW, 28), line, 1.5, true)
	for k in 4:
		var side := Vector2(1.0 if k & 1 else -1.0, 1.0 if k & 2 else -1.0)
		var at: Vector2 = size * 0.5 + (size * 0.5 + Vector2.ONE * _wide) * side
		var arm := Vector2(ARM, ARM)
		if stolen and k == 1:
			at += Vector2(9.0, -7.0)
			arm.x *= 0.55
		var pts := PackedVector2Array([at - Vector2(arm.x * side.x, 0.0), at, at - Vector2(0.0, arm.y * side.y)])
		for e in [[11.0, 0.07], [6.0, 0.14], [2.2, 0.95]]:      # 빛이라 둘레가 번진다
			draw_polyline(pts, Color(tone.r, tone.g, tone.b, float(e[1]) * _show), float(e[0]), true)

# 어두운 띠. 가로로 스물네 토막, 세로로 네 줄(흐린 위, 위, 아래, 흐린 아래)이고 양옆도 한 칸씩 흐려진다.
func _draw_band() -> void:
	var top: PackedVector2Array = _bowed(-over, size.x + over, -over, -BOW, 24)
	var low: PackedVector2Array = _bowed(-over, size.x + over, size.y + over, BOW, 24)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var full := Color(GROUND.r, GROUND.g, GROUND.b, fill * _show)
	var none := Color(GROUND.r, GROUND.g, GROUND.b, 0.0)
	var n: int = top.size()
	for k in n:
		var x: float = top[k].x
		for e in [[top[k].y - SOFT_EDGE, none], [top[k].y, full], [low[k].y, full], [low[k].y + SOFT_EDGE, none]]:
			pts.append(Vector2(x, e[0]))
			cols.append(e[1])
	for k in n - 1:
		for r in 3:
			var a: int = k * 4 + r
			idx.append_array([a, a + 4, a + 5, a, a + 5, a + 1])
	for s in 2:
		var base: int = 0 if s == 0 else (n - 1) * 4
		var x2: float = -over - SOFT_EDGE if s == 0 else size.x + over + SOFT_EDGE
		var at: int = pts.size()
		for r in 4:
			pts.append(Vector2(x2, pts[base + r].y))
			cols.append(none)
		for r in 3:
			idx.append_array([base + r, at + r, at + r + 1, base + r, at + r + 1, base + r + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
	var box := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)])
	var uv := PackedVector2Array()
	for p in box:
		uv.append(p / DOT)
	draw_colored_polygon(box, Color(tone.r, tone.g, tone.b, 0.10 * _show), uv, _dot_tile())

# 이름 앞의 작은 렌즈. 크기가 작아 눈금과 홍채의 결은 뺐다.
class Lens extends Control:
	var tone: Color = UiKit.VEIL
	func _init(tone_: Color, d: float) -> void:
		tone = tone_
		custom_minimum_size = Vector2(d, d)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.5 - 1.0
		draw_circle(c, r, Color(0.020, 0.027, 0.036), true, -1.0, true)
		draw_arc(c, r * 0.90, 0.0, TAU, 40, Color(tone, 0.85), 1.8, true)
		draw_circle(c, r * 0.56, tone.darkened(0.45), true, -1.0, true)
		draw_arc(c, r * 0.56, 0.0, TAU, 32, Color(tone, 0.95), 1.4, true)
		draw_circle(c, r * 0.25, Color(0.01, 0.03, 0.05), true, -1.0, true)
		draw_circle(c + Vector2(-0.18, -0.20) * r, r * 0.12, Color(1, 1, 1, 0.9), true, -1.0, true)
