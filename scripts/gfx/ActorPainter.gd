class_name ActorPainter
extends RefCounted

# 인물 그리기 도구. 팔다리와 장비를 뼈마다 나눠 그리되, 결과는 메시 한 장이다.
#
# MeshPainter(배경)와 다른 점은 셋이다.
#   1. 꼭짓점마다 뼈 번호를 적는다. 자세는 셰이더(actor.gdshader)가 뼈 행렬로 바꾸므로 메시는 한 번만 만든다.
#   2. 꼭짓점마다 바깥쪽 방향을 적는다. 밝은 면, 그늘, 윗가장자리 빛을 셰이더가 계산하므로 팔이 돌아가거나
#      인물이 돌아서도 빛은 늘 같은 쪽에서 온다.
#   3. outline 을 켠 도형은 뒤에 테두리를 한 겹 깐다. 모든 테두리를 모든 도형보다 먼저 그리므로
#      도형끼리는 이어 보이고 전체 실루엣만 테두리로 감싸인다.
#
# 쓰는 법:
#   var p := ActorPainter.new()
#   p.bone = ActorRig.CHEST
#   p.shape(p.smooth([...]), Color(...))      # 몸통
#   p.limb(Vector2.ZERO, Vector2(0, 8), 2.2, 1.8, Color(...))
#   var mesh: ArrayMesh = p.to_mesh()
# 좌표는 뼈 기준이고 단위는 게임 픽셀이다. 전역 난수를 쓰지 않는다.

const EDGE: int = 10
const GLOW: int = 20

var bone: int = 0
var outline: bool = true       # 바깥 테두리에 낄지
var sep: float = 0.0           # 0 보다 크면 도형 바로 뒤에 이 두께의 어두운 선을 깔아 겹친 도형과 떼어 놓는다
var sep_col: Color = Color(0.03, 0.04, 0.07, 0.85)
var bevel: float = 1.6         # 가장자리에서 안쪽으로 둥글어지는 폭
var puff: float = 1.0          # 1 이면 가장자리가 옆을 본다(둥근 천), 0.5 면 덜 꺾인다(판)
var tilt: Vector2 = Vector2.ZERO   # 면 전체가 기운 방향. (0, -0.5) 면 위를 보는 밝은 면
var dome: float = 0.5          # 면이 볼록한 정도. 도형 위쪽은 하늘을, 아래쪽은 바닥을 보게 해서 판 하나에 세 단계가 생긴다
var emit: float = 0.0          # 스스로 빛나는 정도. 빛과 그늘을 받지 않는다
var chan: int = 0              # 0 이면 늘 켜짐, 1~4 면 ActorRig 의 빛 채널을 따른다
var tone: float = 1.0          # 뒤쪽 팔다리를 가라앉힐 때 쓰는 밝기 배율
var tone_col: Color = Color(0.86, 0.94, 1.12)   # tone 이 1 보다 작을 때 섞이는 색조

var _g_on: bool = false
var _g_col: Color = Color.WHITE
var _g_a: Vector2 = Vector2.ZERO
var _g_b: Vector2 = Vector2.ZERO

var _xf: Transform2D = Transform2D.IDENTITY
var _stack: Array[Transform2D] = []

var _v: PackedVector2Array = PackedVector2Array()
var _uv: PackedVector2Array = PackedVector2Array()
var _c0: PackedFloat32Array = PackedFloat32Array()
var _c1: PackedFloat32Array = PackedFloat32Array()
var _back: PackedInt32Array = PackedInt32Array()     # 테두리(먼저 그림)
var _i: PackedInt32Array = PackedInt32Array()

# ── 상태 ──────────────────────────────────────────────────

func push(at: Vector2, rot: float = 0.0, scl: Vector2 = Vector2.ONE) -> void:
	_stack.append(_xf)
	_xf = _xf * Transform2D(rot, scl, 0.0, at)

func pop() -> void:
	if not _stack.is_empty():
		_xf = _stack.pop_back()

# 다음 도형부터 a 에서 b 로 갈수록 col 로 물든다. no_grad() 로 끈다.
func grad(col: Color, a: Vector2, b: Vector2) -> void:
	_g_on = true
	_g_col = col
	_g_a = a
	_g_b = b

func no_grad() -> void:
	_g_on = false

# 재질을 한 번에 정한다. 천(둥글게), 판(각지게), 빛나는 것.
func cloth(b: float = 1.8) -> void:
	bevel = b
	puff = 1.0
	dome = 0.5
	tilt = Vector2.ZERO
	emit = 0.0
	chan = 0

func plate(b: float = 0.9, t: Vector2 = Vector2.ZERO) -> void:
	bevel = b
	puff = 0.72
	dome = 0.55
	tilt = t
	emit = 0.0
	chan = 0

func lit(e: float = 1.0, channel: int = 0) -> void:
	bevel = 0.5
	puff = 0.2
	dome = 0.0
	tilt = Vector2.ZERO
	emit = e
	chan = channel

# ── 도형 만들기 ───────────────────────────────────────────

# 점들을 지나는 닫힌 곡선. 몸통, 어깨, 머리처럼 둥근 것에 쓴다.
func smooth(pts: Array, seg: int = 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = pts.size()
	for i in n:
		var p0: Vector2 = pts[(i - 1 + n) % n]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[(i + 1) % n]
		var p3: Vector2 = pts[(i + 2) % n]
		for k in seg:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(k) / float(seg)))
	return out

# 모서리만 r 만큼 둥글린 다각형. 장비와 갑옷판에 쓴다.
func rounded(pts: Array, r: float, seg: int = 3) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = pts.size()
	for i in n:
		var a: Vector2 = pts[(i - 1 + n) % n]
		var b: Vector2 = pts[i]
		var c: Vector2 = pts[(i + 1) % n]
		var la: float = b.distance_to(a)
		var lc: float = b.distance_to(c)
		var k: float = minf(r, minf(la, lc) * 0.5)
		if k < 0.05:
			out.append(b)
			continue
		var s: Vector2 = b + (a - b) / la * k
		var e: Vector2 = b + (c - b) / lc * k
		for j in seg + 1:
			var t: float = float(j) / float(seg)
			out.append(s.lerp(b, t).lerp(b.lerp(e, t), t))
	return out

func box(x0: float, y0: float, x1: float, y1: float, r: float = 0.0) -> PackedVector2Array:
	var pts: Array = [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]
	if r <= 0.0:
		return PackedVector2Array(pts)
	return rounded(pts, r)

func disc_points(at: Vector2, rx: float, ry: float) -> PackedVector2Array:
	return ellipse(at, rx, ry, 0.0, 14)

func ellipse(at: Vector2, rx: float, ry: float, rot: float = 0.0, seg: int = 18) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in seg:
		var t: float = TAU * float(i) / float(seg)
		out.append(at + Vector2(cos(t) * rx, sin(t) * ry).rotated(rot))
	return out

# 양 끝 굵기가 다른 둥근 막대. 팔다리의 기본이다.
func capsule(a: Vector2, b: Vector2, ra: float, rb: float, seg: int = 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	var ang: float = (b - a).angle()
	for i in seg + 1:
		var t: float = ang + PI * 0.5 + PI * float(i) / float(seg)
		out.append(a + Vector2(cos(t), sin(t)) * ra)
	for i in seg + 1:
		var t: float = ang - PI * 0.5 + PI * float(i) / float(seg)
		out.append(b + Vector2(cos(t), sin(t)) * rb)
	return out

# ── 칠하기 ────────────────────────────────────────────────

func limb(a: Vector2, b: Vector2, ra: float, rb: float, col: Color) -> void:
	var keep: float = bevel
	bevel = maxf(ra, rb) * 0.9
	shape(capsule(a, b, ra, rb), col)
	bevel = keep

func disc(at: Vector2, rx: float, ry: float, col: Color, rot: float = 0.0, seg: int = 18) -> void:
	shape(ellipse(at, rx, ry, rot, seg), col)

# 닫힌 다각형 하나를 칠한다. 가장자리 부드러움, 둥근 면, 테두리가 함께 만들어진다.
func shape(pts_in: PackedVector2Array, col: Color) -> void:
	var pts := PackedVector2Array()
	for q in pts_in:
		var w: Vector2 = _xf * q
		if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(w) > 0.0004:
			pts.append(w)
	while pts.size() > 2 and pts[0].distance_squared_to(pts[pts.size() - 1]) <= 0.0004:
		pts.remove_at(pts.size() - 1)
	var n: int = pts.size()
	if n < 3:
		return
	if _area(pts) < 0.0:
		pts.reverse()
	var nrm := PackedVector2Array()
	var mit := PackedFloat32Array()
	for i in n:
		var a: Vector2 = pts[(i - 1 + n) % n]
		var b: Vector2 = pts[i]
		var c: Vector2 = pts[(i + 1) % n]
		var n0: Vector2 = Vector2(b.y - a.y, a.x - b.x).normalized()
		var n1: Vector2 = Vector2(c.y - b.y, b.x - c.x).normalized()
		var m: Vector2 = n0 + n1
		m = n0 if m.length_squared() < 0.0001 else m.normalized()
		nrm.append(m)
		mit.append(minf(1.0 / maxf(m.dot(n0), 0.45), 1.7))
	if outline:
		_ring(pts, nrm, mit, 0.0, _back, Color.BLACK, 100.0)
	if sep > 0.0:
		_ring(pts, nrm, mit, sep, _i, sep_col, 0.0)
	# 바깥(투명), 가장자리(불투명), 안쪽 고리(면이 정면을 봄) 세 겹
	var o0: int = _v.size()
	for i in n:
		_vert(pts[i], nrm[i], mit[i], 1.0, col, 0.0, puff)
	var e0: int = _v.size()
	for i in n:
		_vert(pts[i], nrm[i], mit[i], -1.0, col, 1.0, puff)
	var inner := PackedVector2Array()
	for i in n:
		var reach: float = _reach(pts, i, nrm[i])
		inner.append(pts[i] - nrm[i] * minf(bevel * mit[i], reach * 0.47))
	var tri: PackedInt32Array = Geometry2D.triangulate_polygon(inner)
	if tri.is_empty():
		inner = pts.duplicate()
		tri = Geometry2D.triangulate_polygon(inner)
		if tri.is_empty():
			push_warning("인물 도형의 외곽선이 스스로를 가로질러 면이 비었다. 뼈 %d, 첫 점 %s" % [bone, str(pts[0])])
	var i0: int = _v.size()
	var lo: Vector2 = inner[0]
	var hi: Vector2 = inner[0]
	for q in inner:
		lo = lo.min(q)
		hi = hi.max(q)
	var mid: Vector2 = (lo + hi) * 0.5
	var half: Vector2 = ((hi - lo) * 0.5).max(Vector2(0.01, 0.01))
	for i in n:
		_flat(inner[i], col, tilt + (inner[i] - mid) / half * dome)
	for i in n:
		var j: int = (i + 1) % n
		_i.append_array(PackedInt32Array([o0 + i, o0 + j, e0 + j, o0 + i, e0 + j, e0 + i]))
		_i.append_array(PackedInt32Array([e0 + i, e0 + j, i0 + j, e0 + i, i0 + j, i0 + i]))
	for k in tri:
		_i.append(i0 + k)

# 가는 선. 이음매, 끈, 글자 획처럼 몸 위에 얹는 것.
func stroke(line: Array, w: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for q in line:
		var v: Vector2 = q
		pts.append(_xf * v)
	var n: int = pts.size()
	if n < 2:
		return
	var base: int = _v.size()
	for i in n:
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[mini(i + 1, n - 1)]
		var d: Vector2 = (b - a).normalized()
		var side := Vector2(-d.y, d.x)
		var along: Vector2 = Vector2.ZERO
		if i == 0:
			along = -d
		elif i == n - 1:
			along = d
		_edge_vert(pts[i] + side * w * 0.5, side + along * 0.6, 1.0, col, 0.0)
		_edge_vert(pts[i] + side * w * 0.5, side + along * 0.6, -1.0, col, 1.0)
		_edge_vert(pts[i] - side * w * 0.5, -side + along * 0.6, -1.0, col, 1.0)
		_edge_vert(pts[i] - side * w * 0.5, -side + along * 0.6, 1.0, col, 0.0)
	for i in n - 1:
		var p: int = base + i * 4
		for k in 3:
			_i.append_array(PackedInt32Array([p + k, p + k + 4, p + k + 5, p + k, p + k + 5, p + k + 1]))

# 더하기 빛. 채널은 begin 이 아니라 chan 값(1~4)을 따른다. 0 이면 늘 켜져 있다.
func glow(at: Vector2, rx: float, ry: float, col: Color, power: float = 2.0, seg: int = 16, steps: int = 4) -> void:
	var kind: int = GLOW + chan
	var c: Vector2 = _xf * at
	var bx: Vector2 = _xf.basis_xform(Vector2(rx, 0.0))
	var by: Vector2 = _xf.basis_xform(Vector2(0.0, ry))
	var first: int = _v.size()
	_raw(c, Vector2.ZERO, 0.0, col, 0.0, kind)
	for s in steps:
		var t: float = float(s + 1) / float(steps)
		var f: Color = col
		f.a = col.a * pow(1.0 - t, power)
		for k in seg:
			var g: float = TAU * float(k) / float(seg)
			_raw(c + bx * cos(g) * t + by * sin(g) * t, Vector2.ZERO, 0.0, f, 0.0, kind)
	for k in seg:
		_i.append_array(PackedInt32Array([first, first + 1 + k, first + 1 + (k + 1) % seg]))
	for s in steps - 1:
		var a: int = first + 1 + s * seg
		var b: int = a + seg
		for k in seg:
			var k2: int = (k + 1) % seg
			_i.append_array(PackedInt32Array([a + k, b + k, b + k2, a + k, b + k2, a + k2]))

# 더하기 빛 다각형. 총구 불꽃과 분사 불길처럼 모양이 있는 빛이다. 가운데가 가장 밝고 가장자리로 사라진다.
func flare(pts_in: Array, core: Vector2, col: Color, rim: Color) -> void:
	var kind: int = GLOW + chan
	var first: int = _v.size()
	_raw(_xf * core, Vector2.ZERO, 0.0, col, 0.0, kind)
	for q in pts_in:
		var v: Vector2 = q
		_raw(_xf * core.lerp(v, 0.5), Vector2.ZERO, 0.0, col.lerp(rim, 0.55), 0.0, kind)
	var last: int = _v.size()
	for q in pts_in:
		var v: Vector2 = q
		_raw(_xf * v, Vector2.ZERO, 0.0, rim, 0.0, kind)
	var n: int = pts_in.size()
	for k in n:
		var j: int = (k + 1) % n
		_i.append_array(PackedInt32Array([first, first + 1 + k, first + 1 + j]))
		_i.append_array(PackedInt32Array([first + 1 + k, last + k, last + j, first + 1 + k, last + j, first + 1 + j]))

# 눈, 표시등. 밝은 알맹이와 번지는 빛을 함께 그린다.
func lamp(at: Vector2, r: float, col: Color, halo: float = 3.2, strength: float = 0.55) -> void:
	var keep_o: bool = outline
	var keep_e: float = emit
	outline = false
	emit = 1.0
	disc(at, r, r, col, 0.0, 12)
	disc(at + Vector2(-r * 0.22, -r * 0.25), r * 0.5, r * 0.5, col.lerp(Color.WHITE, 0.75), 0.0, 8)
	glow(at, r * halo, r * halo, Color(col.r, col.g, col.b, strength), 2.2)
	outline = keep_o
	emit = keep_e

func vertex_count() -> int:
	return _v.size()

func to_mesh(bounds: Rect2 = Rect2(-90.0, -120.0, 180.0, 180.0)) -> ArrayMesh:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_TEX_UV] = _uv
	# 흰색을 꼭 채운다. 비워 두면 앞서 그린 다른 도형의 색이 새어 들어온다.
	var white := PackedColorArray()
	white.resize(_v.size())
	white.fill(Color.WHITE)
	arr[Mesh.ARRAY_COLOR] = white
	arr[Mesh.ARRAY_CUSTOM0] = _c0
	arr[Mesh.ARRAY_CUSTOM1] = _c1
	var idx := PackedInt32Array()
	idx.append_array(_back)
	idx.append_array(_i)
	arr[Mesh.ARRAY_INDEX] = idx
	# 바이트형(RGBA8)은 2D 메시에서 첫 성분만 전달된다(GL Compatibility, 4.6.1). 반드시 실수형으로 보낸다.
	var fmt: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	# 뼈가 꼭짓점을 옮기므로 메시가 아는 크기와 실제 크기가 다르다. 화면 밖 판정이 틀리지 않게 넉넉히 적어 준다.
	mesh.custom_aabb = AABB(Vector3(bounds.position.x, bounds.position.y, -1.0), Vector3(bounds.size.x, bounds.size.y, 2.0))
	return mesh

# ── 내부 ──────────────────────────────────────────────────

static func _area(p: PackedVector2Array) -> float:
	var s: float = 0.0
	var n: int = p.size()
	for i in n:
		s += p[i].cross(p[(i + 1) % n])
	return s * 0.5

# 꼭짓점에서 안쪽으로 곧게 들어갔을 때 반대편까지의 거리. 얇은 도형에서 안쪽 고리가 뒤집히지 않게 한다.
static func _reach(pts: PackedVector2Array, i: int, nrm: Vector2) -> float:
	var from: Vector2 = pts[i] - nrm * 0.02
	var to: Vector2 = pts[i] - nrm * 60.0
	var best: float = 60.0
	var n: int = pts.size()
	for k in n:
		var j: int = (k + 1) % n
		if k == i or j == i:
			continue
		var hit: Variant = Geometry2D.segment_intersects_segment(from, to, pts[k], pts[j])
		if hit != null:
			var h: Vector2 = hit
			best = minf(best, h.distance_to(pts[i]))
	return best

func _paint(col: Color, at: Vector2) -> Color:
	var c: Color = col
	if _g_on:
		var d: Vector2 = _g_b - _g_a
		var t: float = clampf((_xf.affine_inverse() * at - _g_a).dot(d) / maxf(d.length_squared(), 0.0001), 0.0, 1.0)
		c = c.lerp(_g_col, t)
	if tone < 1.0:
		var k: float = 1.0 - tone
		c = Color(c.r * tone * lerpf(1.0, tone_col.r, k), c.g * tone * lerpf(1.0, tone_col.g, k),
				c.b * tone * lerpf(1.0, tone_col.b, k), c.a)
	return c

func _vert(at: Vector2, nrm: Vector2, mitre: float, k_aa: float, col: Color, alpha: float, pf: float) -> void:
	var c: Color = _paint(col, at)
	c.a *= alpha
	var n: Vector2 = nrm * pf + tilt * (1.0 - pf)
	_push(at, Vector2(float(bone), k_aa * mitre), c, n.limit_length(1.0), emit, chan)

func _flat(at: Vector2, col: Color, nrm: Vector2) -> void:
	_push(at, Vector2(float(bone), 0.0), _paint(col, at), nrm.limit_length(1.0), emit, chan)

func _edge_vert(at: Vector2, dir: Vector2, k_aa: float, col: Color, alpha: float) -> void:
	var c: Color = _paint(col, at)
	c.a *= alpha
	_push(at, Vector2(float(bone), k_aa * 0.8), c, dir.normalized() * 0.55, emit, chan)

func _raw(at: Vector2, nrm: Vector2, k_aa: float, col: Color, e: float, kind: int) -> void:
	_push(at, Vector2(float(bone), k_aa), col, nrm, e, kind)

# 도형 바깥을 두르는 어두운 띠. far 가 100 이면 두께를 셰이더(edge)가 정하고, 0 이면 w 로 굳힌다.
func _ring(pts: PackedVector2Array, nrm: PackedVector2Array, mit: PackedFloat32Array, w: float,
		into: PackedInt32Array, col: Color, far: float) -> void:
	var n: int = pts.size()
	var base: int = _v.size()
	for i in n:
		var at: Vector2 = pts[i] + nrm[i] * w * mit[i]
		var clear := Color(col.r, col.g, col.b, 0.0)
		_push(pts[i] - nrm[i] * 0.6, Vector2(float(bone), 0.0), col, nrm[i], 0.0, EDGE)
		_push(at, Vector2(float(bone) + far, -1.0), col, nrm[i], 0.0, EDGE)
		_push(at, Vector2(float(bone) + far, 1.0), clear, nrm[i], 0.0, EDGE)
	for i in n:
		var a: int = base + i * 3
		var b: int = base + ((i + 1) % n) * 3
		into.append_array(PackedInt32Array([a, b, b + 1, a, b + 1, a + 1]))
		into.append_array(PackedInt32Array([a + 1, b + 1, b + 2, a + 1, b + 2, a + 2]))

func _push(at: Vector2, uv: Vector2, col: Color, nrm: Vector2, e: float, kind: int) -> void:
	_v.append(at)
	_uv.append(uv)
	_c0.append_array(PackedFloat32Array([col.r, col.g, col.b, col.a]))
	_c1.append_array(PackedFloat32Array([nrm.x, nrm.y, e, float(kind)]))
