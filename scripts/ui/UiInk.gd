class_name UiInk
extends RefCounted

# MeshPainter 에 얹는 붓질 몇 가지. 전투 밖 그림은 인물과 글자를 크게 그리므로 매끈한 곡선과 획이 필요하다.

# 점을 지나는 부드러운 곡선(Catmull-Rom). 모서리를 살리려면 같은 점을 두 번 넣는다.
static func curve(pts: PackedVector2Array, closed: bool = true, seg: int = 5) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var n: int = pts.size()
	var last: int = n if closed else n - 1
	for k in last:
		var a: Vector2 = pts[(k + n - 1) % n] if closed or k > 0 else pts[0]
		var b: Vector2 = pts[k]
		var c: Vector2 = pts[(k + 1) % n]
		var d: Vector2 = pts[(k + 2) % n] if closed or k + 2 < n else pts[n - 1]
		if b.is_equal_approx(c):
			continue
		for j in seg:
			out.append(b.cubic_interpolate(c, a, d, float(j) / float(seg)))
	if not closed:
		out.append(pts[n - 1])
	return out

# 가장자리가 매끈한 획. taper 를 주면 양끝이 가늘어진다(0 고른 굵기, 1 양끝이 사라짐).
static func stroke(p: MeshPainter, pts: PackedVector2Array, w: float, col: Color, taper: float = 0.0, feather: float = 1.0) -> void:
	var cnt: int = pts.size()
	if cnt < 2:
		return
	var clear: Color = Color(col.r, col.g, col.b, 0.0)
	var n: int = p.vertex_count()
	for k in cnt:
		var d: Vector2 = (pts[mini(cnt - 1, k + 1)] - pts[maxi(0, k - 1)]).normalized()
		var o: Vector2 = d.orthogonal()
		var t: float = float(k) / float(cnt - 1)
		var half: float = w * 0.5 * lerpf(1.0, pow(sin(PI * t), 0.7), taper)
		p._vtx(pts[k] + o * (half + feather), clear)
		p._vtx(pts[k] + o * half, col)
		p._vtx(pts[k] - o * half, col)
		p._vtx(pts[k] - o * (half + feather), clear)
	for k in cnt - 1:
		var i: int = n + k * 4
		for j in 3:
			p._i.append_array(PackedInt32Array([i + j, i + j + 4, i + j + 5, i + j, i + j + 5, i + j + 1]))

# 점마다 색을 물어 칠하는 다각형. 등 아래에서 밝아지는 면을 한 장으로 그릴 때 쓴다.
static func shaded(p: MeshPainter, pts: PackedVector2Array, tone: Callable, feather: float = 1.0) -> void:
	var tri: PackedInt32Array = Geometry2D.triangulate_polygon(pts)
	if tri.is_empty():
		return
	var n: int = p.vertex_count()
	for q in pts:
		p._vtx(q, tone.call(q) as Color)
	for t in tri:
		p._i.append(n + t)
	if feather <= 0.0:
		return
	var cnt: int = pts.size()
	var sgn: float = -1.0 if Geometry2D.is_polygon_clockwise(pts) else 1.0
	var m: int = p.vertex_count()
	for k in cnt:
		var a: Vector2 = pts[(k + cnt - 1) % cnt]
		var b: Vector2 = pts[k]
		var c: Vector2 = pts[(k + 1) % cnt]
		var n1: Vector2 = (c - b).normalized().orthogonal() * sgn
		var o: Vector2 = ((b - a).normalized().orthogonal() * sgn + n1).normalized()
		var col: Color = tone.call(b) as Color
		p._vtx(b, col)
		p._vtx(b + o * feather / maxf(0.35, o.dot(n1)), Color(col.r, col.g, col.b, 0.0))
	for k in cnt:
		var i0: int = m + k * 2
		var i1: int = m + ((k + 1) % cnt) * 2
		p._i.append_array(PackedInt32Array([i0, i1, i1 + 1, i0, i1 + 1, i0 + 1]))

# 긴 변 가운데에 점을 더 넣는다. shaded 가 변 안쪽의 밝기 변화를 놓치지 않게 한다.
static func dense(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for k in pts.size():
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[(k + 1) % pts.size()]
		var m: int = maxi(1, int(a.distance_to(b) / step))
		for j in m:
			out.append(a.lerp(b, float(j) / float(m)))
	return out

# 한 곳만 남기고 둘레를 어둡게 닫는 조리개. stops 는 [반지름, 짙기] 를 안쪽부터 적는다.
static func iris(p: MeshPainter, at: Vector2, stops: Array, col: Color, seg: int = 56) -> void:
	for i in stops.size() - 1:
		var r0: float = float(stops[i][0])
		var r1: float = float(stops[i + 1][0])
		var c0: Color = Color(col.r, col.g, col.b, float(stops[i][1]))
		var c1: Color = Color(col.r, col.g, col.b, float(stops[i + 1][1]))
		for j in seg:
			var a: Vector2 = Vector2.from_angle(TAU * float(j) / float(seg))
			var b: Vector2 = Vector2.from_angle(TAU * float(j + 1) / float(seg))
			p.quad(at + a * r0, at + b * r0, at + b * r1, at + a * r1, c0, c0, c1, c1)
