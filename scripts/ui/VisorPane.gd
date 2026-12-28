class_name VisorPane
extends PanelContainer

# 요원의 바이저에 뜨는 말의 창. 판이 아니라 빛이라서 테두리가 없고 가장자리가 흐려진다.
# VEIL 이 적을 짚을 때 쓰는 네 귀퉁이 조준틀(VeilSight)이 바깥에서 조여들어 자리를 잡고, 그 속에 어두운 띠와 아주 옅은 점 격자만 깐다.
# 말하는 이의 이름은 윗선이 끊긴 자리에 앉는다. 이름을 다는 창에는 늘 큰 얼굴이 곁에 있으므로 이름만 적는다.
# 얼굴이 없는 자막과 말줄(TalkLine)에는 이름 앞에 작은 얼굴(Badge)을 둔다. 눈동자는 라이벌만의 것이다.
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
var arm: float = 1.0              # 조준틀의 크기. 다른 판 안에 얹는 작은 창은 줄인다
var over: float = 12.0            # 띠가 조준틀 바깥으로 넘치는 폭. 윗선에 걸친 이름도 이 어두운 띠 위에 놓인다
var body: VBoxContainer = null    # 내용은 여기에 얹는다
var _head: HBoxContainer = null   # 이름
var _pad: float = 0.0
var _wide: float = 0.0            # 조준틀이 아직 벌어져 있는 거리
var _show: float = 1.0

static func of(tone_: Color, pad_x: float, pad_y: float, who: String = "", stolen_: bool = false, name_px: int = UiKit.SAID) -> VisorPane:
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
		p._name(who, name_px)
	return p

# 다른 판 안이나 그 곁에 얹는 작은 창. 띠가 옅고 바깥으로 넘치지 않는다. 이름은 글과 나란히 적는다.
static func small(tone_: Color, pad_x: float, pad_y: float, stolen_: bool = false) -> VisorPane:
	var p: VisorPane = of(tone_, pad_x, pad_y, "", stolen_)
	p.fill = 0.62
	p.over = 0.0
	return p

# 이름은 틀의 윗선에 걸친다. 컨테이너가 자리를 옮기지 않게 Node2D 아래에 둔다.
func _name(who: String, size_px: int) -> void:
	var at := Node2D.new()
	at.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	add_child(at)
	_head = UiKit.row(9)
	_head.add_child(UiKit.label(who, size_px, tone, UiKit.PRIOR if stolen else UiKit.SAY))      # 창 속의 말과 같은 크기
	at.add_child(_head)
	var seat: Callable = func() -> void:
		_head.position = Vector2(maxf(_pad, ARM + 6.0), -_head.size.y * 0.5).round()      # 조준틀의 팔을 덮지 않는다
		queue_redraw()
	_head.resized.connect(seat)
	seat.call()

# 한 줄짜리 말 앞에 두는 얼굴과 이름. 글이 두 줄이면 첫 줄의 높이에 맞춘다.
static func named(name_l: Label, tone_: Color, size_px: int, stolen_: bool = false) -> HBoxContainer:
	var r: HBoxContainer = UiKit.row(8)
	r.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	r.add_child(Badge.new(tone_, roundf(size_px * 1.16), stolen_))
	r.add_child(name_l)
	return r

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
static func _bowed(r: Rect2, x0: float, x1: float, y: float, lift: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n + 1:
		var x: float = lerpf(x0, x1, float(k) / float(n))
		var u: float = (x - r.position.x) / maxf(1.0, r.size.x) * 2.0 - 1.0
		pts.append(Vector2(x, y + lift * (1.0 - u * u)))
	return pts

func _draw() -> void:
	var all := Rect2(Vector2.ZERO, size)
	band(get_canvas_item(), all.grow(over), BOW, Vector2.ONE * SOFT_EDGE, Color(GROUND, fill * _show))
	var uv := PackedVector2Array()
	var box := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)])
	for p in box:
		uv.append(p / DOT)
	draw_colored_polygon(box, Color(tone.r, tone.g, tone.b, 0.10 * _show), uv, _dot_tile())
	var gap: float = ARM * arm + 8.0
	var after: float = gap if _head == null else _head.position.x + _head.size.x + 12.0
	var line := Color(tone.r, tone.g, tone.b, 0.26 * _show)
	draw_polyline(_bowed(all, after, size.x - gap, 0.0, -BOW, 28), line, 1.5, true)
	draw_polyline(_bowed(all, gap, size.x - gap, size.y, BOW, 28), line, 1.5, true)
	corners(self, all.grow(_wide), arm, Color(tone, _show), stolen)

# 네 귀퉁이만 있는 조준틀. 빛이라 둘레가 번진다. k 는 크기이고, skew 면 오른쪽 위가 어긋난다(라이벌이 빼앗은 화면).
static func corners(ci: CanvasItem, r: Rect2, k: float, col: Color, skew: bool = false) -> void:
	for q in 4:
		var side := Vector2(1.0 if q & 1 else -1.0, 1.0 if q & 2 else -1.0)
		var at: Vector2 = r.get_center() + r.size * 0.5 * side
		var off: bool = skew and q == 1
		if off:
			at += Vector2(9.0, -7.0) * k
		SteelBox.stamp(ci, "bracket_cut" if off else "bracket", at - side * 8.0 * k, col, k, Vector2(-side.x, -side.y))

# 어두운 띠. r 의 바깥으로 soft 만큼 흐려지며 사라진다. bow 면 위아래가 그만큼 부푼다.
# 가로는 부푼 만큼 잘게 나누고, 세로는 네 줄(흐린 위, 위, 아래, 흐린 아래)이다. 한 번에 그린다.
static func band(ci: RID, r: Rect2, bow: float, soft: Vector2, full: Color) -> void:
	var n: int = 24 if bow > 0.0 else 1
	var top: PackedVector2Array = _bowed(r, r.position.x, r.end.x, r.position.y, -bow, n)
	var low: PackedVector2Array = _bowed(r, r.position.x, r.end.x, r.end.y, bow, n)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var none := Color(full, 0.0)
	for k in n + 1:
		var x: float = top[k].x
		for e in [[top[k].y - soft.y, none], [top[k].y, full], [low[k].y, full], [low[k].y + soft.y, none]]:
			pts.append(Vector2(x, e[0]))
			cols.append(e[1])
	for k in n:
		for q in 3:
			var a: int = k * 4 + q
			idx.append_array([a, a + 4, a + 5, a, a + 5, a + 1])
	for s in 2:
		var base: int = 0 if s == 0 else n * 4
		var x2: float = r.position.x - soft.x if s == 0 else r.end.x + soft.x
		var at: int = pts.size()
		for q in 4:
			pts.append(Vector2(x2, pts[base + q].y))
			cols.append(none)
		for q in 3:
			idx.append_array([base + q, at + q, at + q + 1, base + q, at + q + 1, base + q + 1])
	RenderingServer.canvas_item_add_triangle_array(ci, idx, pts, cols)

# 이름 앞의 작은 얼굴. 라이벌이면 눈동자다. 눈동자는 고리라서 얼굴보다 조금 작아야 같은 크기로 보인다.
class Badge extends Control:
	var tone: Color = UiKit.VEIL
	var art: String = "veil"
	func _init(tone_: Color, d: float, rival: bool) -> void:
		tone = tone_
		if rival:
			art = "lens"
			d = roundf(d * 0.82)
		custom_minimum_size = Vector2(d, d)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		SteelBox.stamp(self, art, size * 0.5, tone, minf(size.x, size.y) / 24.0)
