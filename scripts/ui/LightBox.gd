class_name LightBox
extends StyleBox

# 창과 버튼의 바탕. 철판도 쇠테도 없이 빛으로만 그린다(2027-01-01, "철판처럼 보이는 거랑 그 파란 테두리 철 버튼 좀 별로인데").
# 첫 화면에서 고른 줄과 VEIL 의 말이 뜨는 창이 전부터 이 모양이었다. 모든 화면이 그것을 따른다.
# - 창은 뒤의 그림을 눌러 주는 어두운 바탕이다. 가장자리가 흐려지고, 위아래에만 가는 선이 있다.
# - 누를 수 있는 것은 바탕보다 조금 밝기만 하다.
# - 고른 것 하나에만 하늘색 빛이 들어오고, 적을 짚는 표시와 같은 네 귀퉁이가 그것을 잡는다. 색을 못 가려도 모양으로 안다.
# 그림 파일 없이 선과 면으로 그리므로 화면을 크게 늘려도 뭉개지지 않는다. 색과 크기는 UiKit 이 정한다.

const CLOSE_T: float = 0.14             # 고르는 순간 귀퉁이가 조여드는 시간
const OPEN: float = 7.0                 # 그때 벌어져 있는 거리

var fill: Color = Color.TRANSPARENT     # 바탕
var soft: float = 0.0                   # 가장자리가 흐려지는 폭
var rails: Color = Color.TRANSPARENT    # 위아래의 가는 선
var hold: Color = Color.TRANSPARENT     # 네 귀퉁이
var bleed: float = 0.0                  # 양옆으로 넘쳐 그리는 폭. 자리의 크기는 바뀌지 않는다
var bow: float = 0.0                    # 위아래가 가운데에서 부푸는 높이. 바이저가 둥글어 큰 창은 조금 휜다
var reach: float = 0.0                  # 귀퉁이가 바탕 바깥으로 나가 있는 거리
var _wide: float = 0.0                  # 귀퉁이가 아직 벌어져 있는 거리

static func of(fill_: Color, pad_x: float, pad_y: float, soft_: float = 3.0, hold_: Color = Color.TRANSPARENT) -> LightBox:
	var b := LightBox.new()
	b.fill = fill_
	b.soft = soft_
	b.hold = hold_
	b.content_margin_left = pad_x
	b.content_margin_right = pad_x
	b.content_margin_top = pad_y
	b.content_margin_bottom = pad_y
	return b

# 고르는 순간에 부른다. 벌어진 귀퉁이가 조여들며 자리를 잡는다.
func close_in(on: Control) -> void:
	if not on.is_inside_tree():
		return
	_wide = OPEN
	var tw: Tween = on.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(func(v: float) -> void:
		_wide = v
		on.queue_redraw(), OPEN, 0.0, CLOSE_T).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

func _draw(to: RID, at: Rect2) -> void:
	var r: Rect2 = at.grow_individual(bleed, 0.0, bleed, 0.0)
	if fill.a > 0.0:
		band(to, r.grow(-soft * 0.5), bow, Vector2.ONE * soft, fill)
	if rails.a > 0.0:
		rail(to, bowed(r, r.position.x, r.end.x, r.position.y, -bow, 24), rails)
		rail(to, bowed(r, r.position.x, r.end.x, r.end.y, bow, 24), rails)
	if hold.a > 0.0:
		corners(to, r.grow(reach + _wide), hold)

# 창의 위아래에 긋는 가는 선. 양 끝으로 갈수록 옅어져 사라진다.
static func rail(to: RID, pts: PackedVector2Array, col: Color) -> void:
	var cols := PackedColorArray()
	for k in pts.size():
		var u: float = absf(float(k) / float(pts.size() - 1) * 2.0 - 1.0)
		cols.append(Color(col, col.a * (1.0 - smoothstep(0.45, 1.0, u))))
	RenderingServer.canvas_item_add_polyline(to, pts, cols, 1.5, true)

# 네 귀퉁이만 있는 틀. 작은 버튼에서는 팔이 짧고 가늘다. 위아래의 팔이 이어져 보이면 테두리가 되어 버린다.
static func corners(to: RID, r: Rect2, col: Color) -> void:
	var arm: float = minf(clampf(r.size.y * 0.24, 6.0, 18.0) + clampf((r.size.y - 160.0) * 0.05, 0.0, 9.0), r.size.x * 0.28)
	var w: float = clampf(r.size.y * 0.05, 1.8, 3.0)
	for q in 4:
		var side := Vector2(1.0 if q & 1 else -1.0, 1.0 if q & 2 else -1.0)
		var c: Vector2 = r.get_center() + r.size * 0.5 * side
		var pts := PackedVector2Array([c - Vector2(0.0, arm * side.y), c, c - Vector2(arm * side.x, 0.0)])
		RenderingServer.canvas_item_add_polyline(to, pts, PackedColorArray([Color(0.0, 0.0, 0.0, 0.45 * col.a)]), w + 2.4, true)
		RenderingServer.canvas_item_add_polyline(to, pts, PackedColorArray([col]), w, true)

# 가운데가 부푼 가로선의 점들. lift 가 음수면 위로 부푼다.
static func bowed(r: Rect2, x0: float, x1: float, y: float, lift: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n + 1:
		var x: float = lerpf(x0, x1, float(k) / float(n))
		var u: float = (x - r.position.x) / maxf(1.0, r.size.x) * 2.0 - 1.0
		pts.append(Vector2(x, y + lift * (1.0 - u * u)))
	return pts

# 가장자리가 흐려지는 네모. r 의 바깥으로 fade 만큼 흐려지며 사라진다. bow 면 위아래가 그만큼 부푼다.
# 가로는 부푼 만큼 잘게 나누고, 세로는 네 줄(흐린 위, 위, 아래, 흐린 아래)이다. 한 번에 그린다.
static func band(to: RID, r: Rect2, bow: float, fade: Vector2, full: Color) -> void:
	var n: int = 24 if bow > 0.0 else 1
	var top: PackedVector2Array = bowed(r, r.position.x, r.end.x, r.position.y, -bow, n)
	var low: PackedVector2Array = bowed(r, r.position.x, r.end.x, r.end.y, bow, n)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var none := Color(full, 0.0)
	for k in n + 1:
		var x: float = top[k].x
		for e in [[top[k].y - fade.y, none], [top[k].y, full], [low[k].y, full], [low[k].y + fade.y, none]]:
			pts.append(Vector2(x, e[0]))
			cols.append(e[1])
	for k in n:
		for q in 3:
			var a: int = k * 4 + q
			idx.append_array([a, a + 4, a + 5, a, a + 5, a + 1])
	for s in 2:
		var base: int = 0 if s == 0 else n * 4
		var x2: float = r.position.x - fade.x if s == 0 else r.end.x + fade.x
		var at: int = pts.size()
		for q in 4:
			pts.append(Vector2(x2, pts[base + q].y))
			cols.append(none)
		for q in 3:
			idx.append_array([base + q, at + q, at + q + 1, base + q, at + q + 1, base + q + 1])
	RenderingServer.canvas_item_add_triangle_array(to, idx, pts, cols)
