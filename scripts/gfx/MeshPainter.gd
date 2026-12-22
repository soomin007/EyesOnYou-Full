class_name MeshPainter
extends RefCounted

# 배경 그리기 도구. 사각형, 다각형, 선, 빛을 메시 한 장에 모아 그리기 호출 한 번으로 그린다.
#
# 왜 메시인가: GL Compatibility 는 Polygon2D 를 묶지 못해 다각형 하나가 그리기 호출 하나다. 배경을 풍부하게 그릴수록
# 폰 브라우저가 느려진다(탈출 맵은 노드 9,000개, 호출 1,000회까지 갔다). 메시로 모으면 도형이 수천 개여도 호출은 한 번이고
# 꼭짓점마다 색을 줄 수 있어 그라디언트와 빛 번짐이 공짜다.
#
# 쓰는 법:
#   var p := MeshPainter.new()
#   p.depth = 0.6                        # 시차. 0 = 월드 고정, 1 = 화면 고정(아주 멂), 음수 = 앞쪽
#   p.fog(Color(0.10, 0.14, 0.18), 0.5)  # 멀수록 공기 색으로 바랜다
#   p.rect(0, 100, 300, 200, Color(...))
#   p.commit(host, -15)                  # z_index -15 로 붙인다
# 그리는 순서가 곧 앞뒤 순서다. 전역 난수를 쓰지 않는다(봇 플레이 재현이 깨진다). 난수는 부르는 쪽이 rng 를 넘긴다.

const SHADER_PATH: String = "res://assets/shaders/backdrop.gdshader"
const GRAIN_PATH: String = "res://assets/fx/grain.png"
const FONT_PATH: String = "res://assets/fonts/Pretendard-Regular.otf"
const GRAIN_CONCRETE: float = 0.0
const GRAIN_METAL: float = 1.0
const GRAIN_GRIME: float = 2.0
# 빛의 종류(begin_light). 깜빡임은 셰이더가 맡으므로 노드나 트윈이 필요 없다.
const STEADY: int = 1
const PULSE: int = 2            # 경고등처럼 천천히 밝아졌다 어두워짐
const LED: int = 3              # 장비 표시등. 몇 픽셀짜리에만 쓴다
const FAULTY: int = 4           # 가끔 어두워지는 낡은 형광등

var depth: float = 0.0
var grain: float = 0.0          # 0 이면 질감 없음. grain_of(종류, 세기) 로 만든다
var anchor: Vector2 = Vector2(640.0, 360.0)   # 이 카메라 중심에서 시차 이동이 0 이다
var _fog_col: Color = Color.BLACK
var _fog_amt: float = 0.0
var _xf: Transform2D = Transform2D.IDENTITY
var _stack: Array[Transform2D] = []
var _light: float = 0.0          # 0 이면 물체, 1 이상이면 빛(정수부 종류, 소수부 위상)

var _v: PackedVector2Array = PackedVector2Array()
var _c: PackedColorArray = PackedColorArray()
var _uv: PackedVector2Array = PackedVector2Array()
var _i: PackedInt32Array = PackedInt32Array()

static func grain_of(kind: float, strength: float) -> float:
	return kind + clampf(strength, 0.0, 0.99)

# ── 상태 ──────────────────────────────────────────────────

func fog(col: Color, amount: float) -> void:
	_fog_col = col
	_fog_amt = clampf(amount, 0.0, 1.0)

func push(at: Vector2, scl: Vector2 = Vector2.ONE, rot: float = 0.0) -> void:
	_stack.append(_xf)
	_xf = _xf * Transform2D(rot, scl, 0.0, at)

func pop() -> void:
	if not _stack.is_empty():
		_xf = _stack.pop_back()

# 이 사이에 그리는 것은 더하기 빛이 된다. 색의 알파가 세기다. phase(0~1)를 다르게 주면 따로 깜빡인다.
func begin_light(kind: int = STEADY, phase: float = 0.0) -> void:
	_light = float(kind) + clampf(phase, 0.0, 0.99)

func end_light() -> void:
	_light = 0.0

func vertex_count() -> int:
	return _v.size()

func _tone(col: Color) -> Color:
	if _fog_amt <= 0.0 or _light > 0.0:
		return col
	return Color(lerpf(col.r, _fog_col.r, _fog_amt), lerpf(col.g, _fog_col.g, _fog_amt), lerpf(col.b, _fog_col.b, _fog_amt), col.a)

func _vtx(p: Vector2, col: Color) -> void:
	_v.append(_xf * p)
	_c.append(_tone(col))
	_uv.append(Vector2(depth, -_light if _light > 0.0 else grain))

# ── 면 ────────────────────────────────────────────────────

func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var n: int = _v.size()
	_vtx(a, ca)
	_vtx(b, cb)
	_vtx(c, cc)
	_vtx(d, cd)
	_i.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3]))

func rect(x: float, y: float, w: float, h: float, col: Color) -> void:
	quad(Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h), col, col, col, col)

# 위에서 아래로 변하는 사각형
func rect_v(x: float, y: float, w: float, h: float, top: Color, bottom: Color) -> void:
	quad(Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h), top, top, bottom, bottom)

# 왼쪽에서 오른쪽으로 변하는 사각형
func rect_h(x: float, y: float, w: float, h: float, left: Color, right: Color) -> void:
	quad(Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h), left, right, right, left)

# 여러 단계 세로 그라디언트. stops = [[0.0, 색], [0.4, 색], [1.0, 색]]
func sky(x: float, y: float, w: float, h: float, stops: Array) -> void:
	for k in stops.size() - 1:
		var s0: Array = stops[k]
		var s1: Array = stops[k + 1]
		var t0: float = s0[0]
		var t1: float = s1[0]
		var c0: Color = s0[1]
		var c1: Color = s1[1]
		rect_v(x, y + h * t0, w, h * (t1 - t0), c0, c1)

# 세 면이 보이는 상자. 윗면이 밝고 옆면이 어둡다. d > 0 이면 오른쪽 면, d < 0 이면 왼쪽 면이 보인다.
func box(x: float, y: float, w: float, h: float, col: Color, d: float = 6.0, lit: float = 0.12) -> void:
	var up: float = absf(d) * 0.5
	var topc: Color = col.lightened(lit * 1.6)
	var side: Color = col.darkened(0.35)
	quad(Vector2(x, y), Vector2(x + d, y - up), Vector2(x + w + d, y - up), Vector2(x + w, y), topc, topc, topc, topc)
	if d >= 0.0:
		quad(Vector2(x + w, y), Vector2(x + w + d, y - up), Vector2(x + w + d, y + h - up), Vector2(x + w, y + h), side, side, side, side)
	else:
		quad(Vector2(x + d, y - up), Vector2(x, y), Vector2(x, y + h), Vector2(x + d, y + h - up), side, side, side, side)
	rect_v(x, y, w, h, col.lightened(lit), col.darkened(0.18))

# 다각형. feather > 0 이면 테두리를 그만큼 흐려 계단 현상을 없앤다(사선이 있을 때 1.0~1.5).
func poly(pts: PackedVector2Array, col: Color, feather: float = 0.0) -> void:
	poly_v(pts, 0.0, col, 1.0, col, feather)

# 높이에 따라 색이 변하는 다각형. y0 에서 c0, y1 에서 c1.
func poly_v(pts: PackedVector2Array, y0: float, c0: Color, y1: float, c1: Color, feather: float = 0.0) -> void:
	var tri: PackedInt32Array = Geometry2D.triangulate_polygon(pts)
	if tri.is_empty():
		return
	var n: int = _v.size()
	var span: float = maxf(0.0001, y1 - y0)
	for p in pts:
		_vtx(p, c0.lerp(c1, clampf((p.y - y0) / span, 0.0, 1.0)))
	for t in tri:
		_i.append(n + t)
	if feather > 0.0:
		_fringe(pts, y0, c0, span, c1, feather)

func _fringe(pts: PackedVector2Array, y0: float, c0: Color, span: float, c1: Color, w: float) -> void:
	var cnt: int = pts.size()
	var sgn: float = -1.0 if Geometry2D.is_polygon_clockwise(pts) else 1.0
	var n: int = _v.size()
	for k in cnt:
		var a: Vector2 = pts[(k + cnt - 1) % cnt]
		var b: Vector2 = pts[k]
		var c: Vector2 = pts[(k + 1) % cnt]
		var n0: Vector2 = (b - a).normalized().orthogonal() * sgn
		var n1: Vector2 = (c - b).normalized().orthogonal() * sgn
		var m: Vector2 = (n0 + n1).normalized()
		var k2: float = w / maxf(0.35, m.dot(n1))
		var col: Color = c0.lerp(c1, clampf((b.y - y0) / span, 0.0, 1.0))
		_vtx(b, col)
		_vtx(b - m * k2, Color(col.r, col.g, col.b, 0.0))
	for k in cnt:
		var i0: int = n + k * 2
		var i1: int = n + ((k + 1) % cnt) * 2
		_i.append_array(PackedInt32Array([i0, i1, i1 + 1, i0, i1 + 1, i0 + 1]))

# ── 선 ────────────────────────────────────────────────────

func line(a: Vector2, b: Vector2, w: float, col: Color, col_b: Color = Color(0, 0, 0, -1.0)) -> void:
	var e: Color = col if col_b.a < 0.0 else col_b
	var o: Vector2 = (b - a).normalized().orthogonal() * w * 0.5
	quad(a + o, b + o, b - o, a - o, col, e, e, col)

func path(pts: PackedVector2Array, w: float, col: Color) -> void:
	var cnt: int = pts.size()
	if cnt < 2:
		return
	var n: int = _v.size()
	for k in cnt:
		var d0: Vector2 = (pts[k] - pts[maxi(0, k - 1)]).normalized()
		var d1: Vector2 = (pts[mini(cnt - 1, k + 1)] - pts[k]).normalized()
		var t: Vector2 = (d0 + d1).normalized()
		var o: Vector2 = t.orthogonal()
		var ref: Vector2 = d1 if d1 != Vector2.ZERO else d0
		var kk: float = w * 0.5 / maxf(0.4, o.dot(ref.orthogonal()))
		_vtx(pts[k] + o * kk, col)
		_vtx(pts[k] - o * kk, col)
	for k in cnt - 1:
		var i: int = n + k * 2
		_i.append_array(PackedInt32Array([i, i + 2, i + 3, i, i + 3, i + 1]))

# 늘어진 전선
func cable(a: Vector2, b: Vector2, sag: float, w: float, col: Color, seg: int = 14) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for k in seg + 1:
		var t: float = float(k) / float(seg)
		pts.append(a.lerp(b, t) + Vector2(0.0, sag * 4.0 * t * (1.0 - t)))
	path(pts, w, col)

# ── 원과 빛 ───────────────────────────────────────────────

func disc(at: Vector2, r: float, col: Color, seg: int = 24, feather: float = 1.0) -> void:
	ring(at, 0.0, r, col, seg, feather)

func ring(at: Vector2, r0: float, r1: float, col: Color, seg: int = 28, feather: float = 1.0) -> void:
	var clear: Color = Color(col.r, col.g, col.b, 0.0)
	var radii: Array[float] = []
	var cols: Array[Color] = []
	if r0 > 0.0 and feather > 0.0:
		radii.append(maxf(0.0, r0 - feather))
		cols.append(clear)
	radii.append(r0)
	cols.append(col)
	radii.append(r1)
	cols.append(col)
	if feather > 0.0:
		radii.append(r1 + feather)
		cols.append(clear)
	_bands(at, radii, cols, Vector2.ONE, seg)

func _bands(at: Vector2, radii: Array[float], cols: Array[Color], scl: Vector2, seg: int) -> void:
	var n: int = _v.size()
	var m: int = radii.size()
	for k in seg:
		var dir: Vector2 = Vector2.from_angle(TAU * float(k) / float(seg)) * scl
		for j in m:
			_vtx(at + dir * radii[j], cols[j])
	for k in seg:
		var a: int = n + k * m
		var b: int = n + ((k + 1) % seg) * m
		for j in m - 1:
			_i.append_array(PackedInt32Array([a + j, a + j + 1, b + j + 1, a + j, b + j + 1, b + j]))

# 가운데가 밝고 가장자리로 부드럽게 사라지는 타원. begin_light 안에서 쓰면 빛 번짐, 밖에서 검은색으로 쓰면 그늘이다.
func glow(at: Vector2, rx: float, ry: float, col: Color, power: float = 2.0, seg: int = 28, steps: int = 6) -> void:
	var radii: Array[float] = []
	var cols: Array[Color] = []
	for j in steps + 1:
		var t: float = float(j) / float(steps)
		radii.append(t)
		cols.append(Color(col.r, col.g, col.b, col.a * pow(1.0 - t, power)))
	_bands(at, radii, cols, Vector2(rx, ry), seg)

# 아주 작은 빛 번짐(표시등, 먼 창문). glow 보다 열 배 가볍다. 수십 개 넘게 찍을 때 쓴다.
func glint(at: Vector2, r: float, col: Color) -> void:
	var n: int = _v.size()
	var clear: Color = Color(col.r, col.g, col.b, 0.0)
	_vtx(at, col)
	_vtx(at + Vector2(0.0, -r), clear)
	_vtx(at + Vector2(r, 0.0), clear)
	_vtx(at + Vector2(0.0, r), clear)
	_vtx(at + Vector2(-r, 0.0), clear)
	_i.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3, n, n + 3, n + 4, n, n + 4, n + 1]))

# 등에서 내려오는 빛줄기. 옆과 끝이 부드럽게 사라진다. dir 은 빛이 나아가는 방향(라디안, 아래 = PI/2).
func shaft(from: Vector2, dir: float, length: float, w0: float, w1: float, col: Color, soft: float = 1.6, fall: float = 1.2) -> void:
	var f: Vector2 = Vector2.from_angle(dir)
	var s: Vector2 = f.orthogonal()
	var nu: int = 8
	var nv: int = 7
	var n: int = _v.size()
	for j in nv + 1:
		var v: float = float(j) / float(nv)
		var half: float = lerpf(w0, w1, v) * 0.5
		var av: float = pow(1.0 - v, fall)
		for k in nu + 1:
			var u: float = float(k) / float(nu) * 2.0 - 1.0
			_vtx(from + f * length * v + s * half * u, Color(col.r, col.g, col.b, col.a * av * pow(1.0 - u * u, soft)))
	for j in nv:
		for k in nu:
			var a: int = n + j * (nu + 1) + k
			_i.append_array(PackedInt32Array([a, a + 1, a + nu + 2, a, a + nu + 2, a + nu + 1]))

# ── 마무리 ────────────────────────────────────────────────

static var _grain_tex: Texture2D = null
static var _font: Font = null

static func material_for(at: Vector2) -> ShaderMaterial:
	if _grain_tex == null:
		_grain_tex = load(GRAIN_PATH) as Texture2D
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_PATH) as Shader
	m.set_shader_parameter("grain_tex", _grain_tex)
	m.set_shader_parameter("anchor", at)
	return m

func commit(parent: Node, z: int, node_name: String = "") -> MeshInstance2D:
	if _v.is_empty():
		return null
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_INDEX] = _i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance2D.new()
	mi.mesh = mesh
	mi.material = material_for(anchor)
	mi.z_index = z
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if node_name != "":
		mi.name = node_name
	parent.add_child(mi)
	# 시차로 자리를 옮긴 메시가 원래 자리 기준으로 잘려 나가지 않게 한다.
	RenderingServer.canvas_item_set_custom_rect(mi.get_canvas_item(), true, Rect2(-100000.0, -100000.0, 200000.0, 200000.0))
	return mi

# ── 글자 ──────────────────────────────────────────────────

# 벽에 칠한 글씨. 글꼴 윤곽을 삼각형으로 바꿔 같은 메시에 넣으므로 시차와 질감, 안개가 그대로 실린다.
# at 은 글자 상자의 왼쪽 위(align = 0), 가운데 위(0.5), 오른쪽 위(1). size 는 글자 높이(px).
# bold 는 획을 사방으로 이만큼(px) 두껍게 한다. 겹쳐 그리므로 굵게 쓸 때는 불투명한 색을 준다.
func text(at: Vector2, body: String, size: float, col: Color, align: float = 0.0, spacing: float = 0.0, bold: float = 0.0) -> float:
	if _font == null:
		_font = load(FONT_PATH) as Font
	var font: Font = _font
	var tm := TextMesh.new()
	tm.font = font
	tm.font_size = 64
	tm.pixel_size = size / 64.0
	tm.depth = 0.0
	tm.curve_step = 1.5
	tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tm.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var pen: float = 0.0
	var width: float = 0.0
	var parts: Array[Array] = []
	if spacing == 0.0:
		tm.text = body
		var a: Array = tm.get_mesh_arrays()
		width = tm.get_aabb().end.x
		parts.append([0.0, a])
	else:
		for ch in body:
			if ch != " ":
				tm.text = ch
				parts.append([pen, tm.get_mesh_arrays()])
			pen += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * size / 64.0 + spacing
		width = pen - spacing
	for part in parts:
		var arr: Array = part[1]
		if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
			continue
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var off: Vector2 = at + Vector2(float(part[0]) - width * align, 0.0)
		var copies: int = 1 if bold <= 0.0 else 8
		for k in copies:
			var o: Vector2 = off if bold <= 0.0 else off + Vector2.from_angle(TAU * float(k) / 8.0) * bold
			var n: int = _v.size()
			for v in vs:
				_vtx(o + Vector2(v.x, -v.y), col)
			for t in idx:
				_i.append(n + t)
	return width
