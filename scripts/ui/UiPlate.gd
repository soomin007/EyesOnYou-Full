class_name UiPlate
extends StyleBox

# 화면 판과 버튼의 바탕. 인게임 발판처럼 윗변에 빛이 걸린 강판 한 장이다.
# 색 이름과 쓰임은 UiKit 이 정한다. 여기서는 그리는 법만 안다.
# 도형 전부를 삼각형 한 묶음으로 보내므로 판 하나가 그리기 호출 하나다(결을 얹으면 둘).

var top: Color = Color(0.080, 0.100, 0.122, 0.96)      # 바탕 위쪽
var bottom: Color = Color(0.048, 0.062, 0.078, 0.96)   # 바탕 아래쪽
var lip: Color = Color(0.40, 0.48, 0.56, 1.0)          # 윗변에 걸린 빛
var lip_h: float = 2.0
var edge: Color = Color(1.0, 1.0, 1.0, 0.055)          # 옆면과 아랫변의 가는 선
var line: Color = Color(0, 0, 0, 0)                    # 둘레 전체 외곽선(초점, 강조)
var line_w: float = 2.0
var fall: Color = Color(0, 0, 0, 0)                    # 윗변 등에서 아래로 떨어지는 빛
var fall_k: float = 0.75                               # 그 빛이 닿는 높이(판 높이 대비)
var halo: Color = Color(0, 0, 0, 0)                    # 판 바깥으로 번지는 빛이나 그늘
var halo_r: float = 0.0
var halo_dy: float = 0.0
var grain: float = 0.0                                 # 금속 결의 세기(0 이면 없음)

var _v: PackedVector2Array = PackedVector2Array()
var _c: PackedColorArray = PackedColorArray()
var _i: PackedInt32Array = PackedInt32Array()

func pad(x: float, y: float) -> UiPlate:
	content_margin_left = x
	content_margin_right = x
	content_margin_top = y
	content_margin_bottom = y
	return self

# 값만 같은 새 판. 스크립트 변수는 Resource.duplicate 가 옮겨 주지 않으므로 직접 옮긴다.
func copy() -> UiPlate:
	var p := UiPlate.new()
	for k in ["top", "bottom", "lip", "lip_h", "edge", "line", "line_w", "fall", "fall_k", "halo", "halo_r", "halo_dy", "grain",
			"content_margin_left", "content_margin_right", "content_margin_top", "content_margin_bottom"]:
		p.set(k, get(k))
	return p

func _draw(ci: RID, r: Rect2) -> void:
	_v = PackedVector2Array()
	_c = PackedColorArray()
	_i = PackedInt32Array()
	if halo_r > 0.0 and halo.a > 0.0:
		_ring(r, halo_r, halo, halo_dy)
	_box(r.position.x, r.position.y, r.size.x, r.size.y, top, bottom)
	if fall.a > 0.0:
		_box(r.position.x, r.position.y, r.size.x, r.size.y * fall_k, fall, Color(fall.r, fall.g, fall.b, 0.0))
	if edge.a > 0.0:
		_box(r.position.x, r.position.y, 1.0, r.size.y, edge, edge)
		_box(r.end.x - 1.0, r.position.y, 1.0, r.size.y, edge, edge)
		_box(r.position.x, r.end.y - 1.0, r.size.x, 1.0, edge, edge)
	if lip.a > 0.0:
		_box(r.position.x, r.position.y, r.size.x, lip_h, lip, lip)
		_box(r.position.x, r.position.y + lip_h, r.size.x, 1.0, Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.35))
	if line.a > 0.0:
		_box(r.position.x, r.position.y, r.size.x, line_w, line, line)
		_box(r.position.x, r.end.y - line_w, r.size.x, line_w, line, line)
		_box(r.position.x, r.position.y + line_w, line_w, r.size.y - line_w * 2.0, line, line)
		_box(r.end.x - line_w, r.position.y + line_w, line_w, r.size.y - line_w * 2.0, line, line)
	RenderingServer.canvas_item_add_triangle_array(ci, _i, _v, _c)
	if grain > 0.0:
		var t: Texture2D = UiKit.grain_texture()
		if t != null:
			RenderingServer.canvas_item_add_texture_rect(ci, r, t.get_rid(), true, Color(1, 1, 1, grain))

func _get_draw_rect(r: Rect2) -> Rect2:
	return r.grow(halo_r + absf(halo_dy))

func _box(x: float, y: float, w: float, h: float, a: Color, b: Color) -> void:
	var n: int = _v.size()
	_v.append_array(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]))
	_c.append_array(PackedColorArray([a, a, b, b]))
	_i.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3]))

# 판 둘레로 번지는 띠. 안쪽 변은 판 모서리, 바깥쪽은 완전히 투명하다.
func _ring(r: Rect2, s: float, col: Color, dy: float) -> void:
	var clear: Color = Color(col.r, col.g, col.b, 0.0)
	var o: Vector2 = Vector2(0.0, dy)
	var corners: Array[Vector2] = [r.position + o, Vector2(r.end.x, r.position.y) + o, r.end + o, Vector2(r.position.x, r.end.y) + o]
	var seg: int = 5
	var n: int = _v.size()
	for k in 4:
		var a0: float = PI + PI * 0.5 * float(k)
		for j in seg + 1:
			var d: Vector2 = Vector2.from_angle(a0 + PI * 0.5 * float(j) / float(seg))
			_v.append(corners[k])
			_c.append(col)
			_v.append(corners[k] + d * s)
			_c.append(clear)
			# 가운데를 한 번 꺾어 선형보다 부드럽게 사라지게 한다.
			_v.append(corners[k] + d * s * 0.45)
			_c.append(Color(col.r, col.g, col.b, col.a * 0.34))
	var cnt: int = 4 * (seg + 1)
	for k in cnt:
		var a: int = n + k * 3
		var b: int = n + ((k + 1) % cnt) * 3
		_i.append_array(PackedInt32Array([a, a + 2, b + 2, a, b + 2, b, a + 2, a + 1, b + 1, a + 2, b + 1, b + 2]))
