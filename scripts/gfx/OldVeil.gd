class_name OldVeil
extends Node2D

# 버려진 옛 VEIL 의 두건. 대화와 브리핑과 지도의 얼굴(OldVeilFace)이 쓴다. 지금의 VEIL(VeilFace)과 같은 형태에서 3D 로 구웠다(tools/bake/hood.py).
# 최종 보스의 몸은 더 크게 따로 구운 두건(BigHood)이고, 구운 점을 메시로 푸는 법(Hood)만 함께 쓴다.
# 머리는 납작한 그림이 아니라 겉면의 삼각형이고, 펼쳐서 구운 빛을 입는다. 고개를 돌리면 천과 얼굴의 단과 속의 어둠과 두 눈이 한 물건으로 함께 돈다.
# 게임에 늘 들어 있고(BUST), 천과 타래까지 한 벌이다. 속의 어둠과 두 눈은 셰이더(old_veil.gdshader)가 그린다.
# 쓰는 쪽은 아래의 값들만 고치고 wear_look() 을 부른다. 메시는 하나를 만들어 나눠 쓴다.

const LOOK: Shader = preload("res://assets/shaders/old_veil.gdshader")
const BUST: String = "res://assets/title/old_veil.room"     # hood.py face 가 묶는다. pck 에 든다
const EYE: Vector4 = Vector4(17.0, -5.0, 9.4, 19.5)         # 눈의 자리와 반너비, 반높이. VeilFace 의 눈보다 조금 크고 세로로 길다
const TURN: Vector2 = Vector2(0.58, 0.24)                   # head 가 1 일 때 고개를 돌리고 끄덕이는 각(라디안). 옆으로 33도다
const STRAY: Vector2 = Vector2(3.5, 2.0)                    # 눈이 얼굴의 제자리에서 벗어날 수 있는 거리(px)
const HOLD: float = 0.85                                    # 고개를 돌려도 얼굴의 한가운데가 제자리를 지키는 정도

var gaze: Vector2 = Vector2.ZERO          # 눈이 향한 쪽(-1~1). 눈이 먼저 조금 움직이고 고개가 뒤따른다
var head: Vector2 = Vector2.ZERO          # 고개가 향한 쪽(-1~1)
var roll: float = 0.0
var breath: float = 0.0
var cloth: float = 0.6                    # 천에 닿는 빛
var burn: float = 1.0                     # 타는 눈의 밝기
var ember: float = 0.35                   # 꺼져 가는 눈의 밝기
var lid: float = 0.0                      # 감은 정도(0~1)
var squint: float = 0.0                   # 가늘게 뜬 정도(0~1)
var ring: float = 0.0                     # 뒤에서 오는 빛
var clock: float = 0.0

static var _mesh: ArrayMesh = null
static var _bust: Dictionary = {}
var _h: ShaderMaterial = null

static func bust() -> OldVeil:
	if _bust.is_empty():
		_bust = BakedSheet.read(BUST)
	var suit: Dictionary = (_bust["plan"]["skins"] as Array)[0]
	if _mesh == null:
		_mesh = Hood.new(suit).done()
	var o := OldVeil.new()
	o._h = ShaderMaterial.new()
	o._h.shader = LOOK
	o._h.set_shader_parameter("sheet", _bust["tex"]["b"])
	o._h.set_shader_parameter("dim", Vector2(float(suit["dim"][0]), float(suit["dim"][1])))
	o._h.set_shader_parameter("axis", Vector4(float(suit["axis"][0]), float(suit["axis"][1]), float(suit["axis"][2]), HOLD))
	var m := MeshInstance2D.new()
	m.mesh = _mesh
	m.material = o._h
	o.add_child(m)
	RenderingServer.canvas_item_set_custom_rect(m.get_canvas_item(), true, Rect2(-150.0, -210.0, 300.0, 380.0))
	return o

# 이보다 위(머리에서 잰 px)는 그리지 않는다
func above(y: float) -> void:
	_h.set_shader_parameter("brow", y)

func wear_look() -> void:
	_h.set_shader_parameter("pose", Vector4(head.x * TURN.x, head.y * TURN.y, roll, breath))
	# 눈은 얼굴의 제자리에 붙어 고개와 함께 돈다. 고개보다 먼저 볼 때와 끝까지 볼 때에만 조금 벗어난다
	var look := Vector2(clampf((gaze.x - head.x) * 6.0 + gaze.x * 1.5, -STRAY.x, STRAY.x), clampf((gaze.y - head.y) * 3.0 + gaze.y * 1.2, -STRAY.y, STRAY.y))
	var up: float = 1.0 - clampf(lid, 0.0, 1.0)
	_h.set_shader_parameter("at0", Vector4(-EYE.x + look.x, EYE.y + look.y, EYE.z, EYE.w * up * clampf(1.0 - 0.50 * squint, 0.1, 1.0)))
	_h.set_shader_parameter("at1", Vector4(EYE.x + 4.0 + look.x * 0.7, EYE.y + 5.0 + look.y * 0.8, EYE.z * 0.95, EYE.w * 0.66 * up))
	_h.set_shader_parameter("lid0", Vector4(0.08 + 0.20 * squint, 0.20 + 0.20 * squint, burn, 1.0 - 0.75 * squint))
	_h.set_shader_parameter("lid1", Vector4(0.40 + 0.10 * squint, -0.12, ember, -4.5))
	_h.set_shader_parameter("lit", Vector3(cloth, burn * up * (0.94 + 0.04 * sin(clock * 1.9) + 0.02 * sin(clock * 4.3)), ring))
	_h.set_shader_parameter("clock", clock)

# 구운 겉면의 점들을 풀어 메시 한 장으로 만든다. 꼭짓점의 뜻은 old_veil.gdshader 의 머리말에 있다
class Hood:
	const FINE: float = 32.0                                # 자리표의 자리는 이만큼 나눈 px 이다
	const DEEP: float = 43.0                                # 두 눈이 놓인 판의 깊이(px). 얼굴의 단보다 조금 속에 있다
	const BEND: float = 0.008                               # 판이 얼굴을 따라 휜 정도. 먼 쪽의 눈이 더 좁아 보인다
	enum { VOID, WALL, EYES, CLOTH, BRIM, YARN }

	var _suit: Dictionary = {}
	var _p: PackedVector3Array = PackedVector3Array()
	var _v: PackedVector2Array = PackedVector2Array()
	var _uv: PackedVector2Array = PackedVector2Array()
	var _c0: PackedFloat32Array = PackedFloat32Array()
	var _c1: PackedFloat32Array = PackedFloat32Array()
	var _idx: PackedInt32Array = PackedInt32Array()

	func _init(suit: Dictionary) -> void:
		_suit = suit
		var n: int = int(suit["n"])
		var raw: PackedByteArray = Marshalls.base64_to_raw(str(suit["form"])).decompress(n * 6, FileAccess.COMPRESSION_DEFLATE)
		_p.resize(n)
		var axis: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
		for k in 3:
			axis[k].resize(n)
			var at_: int = 0
			for i in n:
				at_ = (at_ + raw[k * n * 2 + i] + (raw[(k * 2 + 1) * n + i] << 8)) & 0xffff
				axis[k][i] = float(at_ - 0x10000 if at_ > 0x7fff else at_) / FINE
		for i in n:
			_p[i] = Vector3(axis[0][i], axis[1][i], axis[2][i])

	func done() -> ArrayMesh:
		var grids: Array = _suit["grids"]
		var from: Array[int] = [0]
		for g in grids:
			from.append(from[from.size() - 1] + int(g[0]) * int(g[1]))
		var lines: Array = _suit["wide"]
		var rim: int = _p.size() - int(_suit["rim"])
		_back(from[0], int(grids[0][0]), int(grids[0][1]))
		var cloth_at: int = _v.size()
		var cloth_idx: int = _idx.size()
		_grid("cloth", from[0], int(grids[0][0]), int(grids[0][1]), CLOTH, 1.0)
		var cloth_n: int = _v.size() - cloth_at
		var cloth_m: int = _idx.size() - cloth_idx
		_void(rim)
		_grid("wall", from[2], int(grids[2][0]), int(grids[2][1]), WALL)
		_eyes()
		for i in range(int(_suit["falls"]), lines.size()):          # 천장으로 오르는 타래. 밑동은 정수리의 천이 가린다
			_line("hung%d" % (i - int(_suit["falls"])), from[3] + _before(lines, i), lines[i], true)
		_over(cloth_at, cloth_n, cloth_idx, cloth_m)
		var late := PackedInt32Array()                              # 흘러내린 올은 밑동이 단 밑에서 나오고 끝은 단 앞에 온다
		for i in int(_suit["falls"]):
			var root: int = from[3] + _before(lines, i)
			var under: int = _idx.size()
			_line("fall%d" % i, root, lines[i], false)
			for q in (lines[i] as Array).size() - 1:
				if _p[root + q].distance_to(_p[root]) < 6.6:
					under += 6
			late.append_array(_idx.slice(under))
			_idx.resize(under)
		_grid("brim", from[1], int(grids[1][0]), int(grids[1][1]), BRIM)
		_idx.append_array(late)
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _v
		arr[Mesh.ARRAY_TEX_UV] = _uv
		arr[Mesh.ARRAY_CUSTOM0] = _c0
		arr[Mesh.ARRAY_CUSTOM1] = _c1
		arr[Mesh.ARRAY_INDEX] = _idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
				(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		return m

	static func _before(lines: Array, i: int) -> int:
		var n: int = 0
		for q in i:
			n += (lines[q] as Array).size()
		return n

	# near 와 past 는 꼭짓점의 양옆에 붙은 면이 저마다 보는 쪽이다. 없으면 way 와 같다
	func _put(at_: Vector3, way: Vector3, uv: Vector2, one: float, fix: float, two: float, kind: int, near: Vector3 = Vector3.ZERO, past: Vector3 = Vector3.ZERO) -> void:
		_v.append(Vector2(at_.x, at_.y))
		_uv.append(uv)
		_c0.append_array([at_.z, _fold(way), _fold(near if near != Vector3.ZERO else way), _fold(past if past != Vector3.ZERO else way)])
		_c1.append_array([one, fix, two, float(kind)])

	# 방향 하나를 수 하나에 접어 넣는다. 화면에 그리는 셰이더가 받는 칸이 둘(CUSTOM0, CUSTOM1)뿐이라서다. 셰이더의 unfold 가 편다
	static func _fold(way: Vector3) -> float:
		var e: Vector2 = way.octahedron_encode()
		return floorf(e.x * 4095.0 + 0.5) + floorf(e.y * 4095.0 + 0.5) * 4096.0

	func _quad(a: int, b: int, c: int, d: int) -> void:
		_idx.append_array([a, b, c, b, d, c])

	# 뒤통수. 구운 천은 앞에서 132도까지만 돌아가므로 나머지를 어둠으로 막는다. 뜯긴 구멍으로 들여다보일 때만 보인다
	func _back(at_: int, nu: int, nv: int) -> void:
		var from: int = _v.size()
		for j in nv:
			var a: Vector3 = _p[at_ + j * nu]
			var b: Vector3 = _p[at_ + j * nu + nu - 1]
			var mid: Vector3 = (a + b) * 0.5
			for q in [a, Vector3(mid.x, mid.y, minf(a.z, b.z) * 1.4), b]:
				_put(q, Vector3.BACK, Vector2.ZERO, 0.0, 0.0, 0.0, VOID)
			if j > 0:
				_quad(from + j * 3 - 3, from + j * 3 - 2, from + j * 3, from + j * 3 + 1)
				_quad(from + j * 3 - 2, from + j * 3 - 1, from + j * 3 + 1, from + j * 3 + 2)

	# 얼굴이 열린 자리를 메우는 어둠. 단의 한가운데에서 둘레로 펼친다
	func _void(rim: int) -> void:
		var n: int = int(_suit["rim"])
		var mid := Vector3.ZERO
		for i in n:
			mid += _p[rim + i] / float(n)
		var from: int = _v.size()
		_put(mid - Vector3(0.0, 0.0, 6.0), Vector3.BACK, Vector2.ZERO, 0.0, 0.0, 0.0, VOID)
		for i in n + 1:
			_put(_p[rim + i % n], Vector3.BACK, Vector2.ZERO, 0.0, 0.0, 0.0, VOID)
			if i > 0:
				_idx.append_array([from, from + i, from + i + 1])

	# 두 눈이 놓인 판. 자리는 구울 때의 눈에서 본 화면의 px 로 적어, 고개를 돌리지 않았을 때 예전 자리와 같다
	func _eyes() -> void:
		var cols: int = 16
		var rows: int = 6
		var from: int = _v.size()
		for j in rows + 1:
			for i in cols + 1:
				var at_ := Vector2(lerpf(-78.0, 78.0, float(i) / float(cols)), lerpf(-64.0, 64.0, float(j) / float(rows)))
				var z: float = DEEP
				var x: float = 0.0
				for turn in 3:                                      # 깊이에 따라 커 보이는 만큼을 되돌린다
					x = at_.x * (390.0 - z) / 390.0
					z = DEEP - BEND * x * x
				var fade: float = smoothstep(78.0, 50.0, absf(at_.x)) * smoothstep(64.0, 46.0, absf(at_.y))
				_put(Vector3(x, 45.0 + (at_.y - 45.0) * (390.0 - z) / 390.0, z), Vector3.BACK, Vector2(fade, 0.0), at_.x, 0.0, at_.y, EYES)
		for j in rows:
			for i in cols:
				var q: int = from + j * (cols + 1) + i
				_quad(q, q + 1, q + cols + 1, q + cols + 2)

	# under 가 1 이면 천의 밑에 한 겹 더 까는 것이다. 안쪽을 보인 천은 새카맣다
	func _grid(what: String, at_: int, nu: int, nv: int, kind: int, under: float = 0.0) -> void:
		var cell: Array = _suit["cells"][what]
		var from: int = _v.size()
		var loop: bool = kind != CLOTH
		var mid := Vector3.ZERO
		for i in nu * nv:
			mid += _p[at_ + i] / float(nu * nv)
		var out: float = 0.0
		var ways := PackedVector3Array()
		for j in nv:
			for i in nu:
				var q: int = at_ + j * nu + i
				var left_: int = q - 1 if i > 0 else (q + nu - 2 if loop else q)
				var right_: int = q + 1 if i < nu - 1 else (q - nu + 2 if loop else q)
				var way: Vector3 = (_p[right_] - _p[left_]).cross(_p[q + nu if j < nv - 1 else q] - _p[q - nu if j > 0 else q]).normalized()
				ways.append(way)
				out += way.dot(_p[q] - (Vector3(0.0, _p[q].y, 0.0) if kind == CLOTH else mid - Vector3(0.0, 0.0, 30.0 if kind == BRIM else 0.0)))
		var side_: float = signf(out) * (-1.0 if kind == WALL else 1.0)      # 속의 벽만 안쪽을 본다
		for j in nv:
			for i in nu:
				var q: int = at_ + j * nu + i
				var near := Vector3.ZERO
				var past := Vector3.ZERO
				if kind == CLOTH:                                   # 주름은 세로로 흐르므로 왼쪽과 오른쪽의 면을 본다
					var down: Vector3 = _p[q + nu if j < nv - 1 else q] - _p[q - nu if j > 0 else q]
					near = (_p[q] - _p[q - 1]).cross(down).normalized() * side_ if i > 0 else Vector3.ZERO
					past = (_p[q + 1] - _p[q]).cross(down).normalized() * side_ if i < nu - 1 else Vector3.ZERO
					if j == 0:                                          # 정수리의 끝은 어느 쪽에서 보아도 윤곽이다
						past = -ways[j * nu + i] * side_
						near = -past
				elif kind == BRIM:                                  # 단은 둥글게 말려 있으므로 안쪽과 바깥쪽의 면을 본다
					var along: Vector3 = _p[q + 1 if i < nu - 1 else q - nu + 2] - _p[q - 1 if i > 0 else q + nu - 2]
					near = along.cross(_p[q] - _p[q - nu]).normalized() * side_ if j > 0 else Vector3.ZERO
					past = along.cross(_p[q + nu] - _p[q]).normalized() * side_ if j < nv - 1 else Vector3.ZERO
				_put(_p[q], ways[j * nu + i] * side_, Vector2(lerpf(float(cell[0]), float(cell[2]), float(i) / float(nu - 1)), lerpf(float(cell[1]), float(cell[3]), float(j) / float(nv - 1))), float(j) / float(nv - 1), 0.0, under, kind, near, past)
		# 천은 양옆에서 가운데로 그린다. 어느 쪽으로 돌려도 앞에 온 주름이 뒤의 주름을 덮는다
		for n in nu - 1:
			var i: int = n if loop else (floori(n / 2.0) if n % 2 == 0 else nu - 2 - floori(n / 2.0))
			for j in nv - 1:
				var q: int = from + j * nu + i
				_quad(q, q + 1, q + nu, q + nu + 1)

	# 밑에 깐 천과 같은 것을 위에 한 번 더 놓는다. 다시 셈하지 않고 베낀다
	func _over(at_: int, n: int, idx_at: int, m: int) -> void:
		var shift: int = _v.size() - at_
		_v.append_array(_v.slice(at_, at_ + n))
		_uv.append_array(_uv.slice(at_, at_ + n))
		_c0.append_array(_c0.slice(at_ * 4, (at_ + n) * 4))
		var own: PackedFloat32Array = _c1.slice(at_ * 4, (at_ + n) * 4)
		for i in n:
			own[i * 4 + 2] = 0.0
		_c1.append_array(own)
		var idx: PackedInt32Array = _idx.slice(idx_at, idx_at + m)
		for i in m:
			idx[i] += shift
		_idx.append_array(idx)

	func _line(what: String, at_: int, half: Array, hung: bool) -> void:
		var cell: Array = _suit["cells"][what]
		var n: int = half.size()
		var from: int = _v.size()
		for i in n:
			var q: Vector3 = _p[at_ + i]
			var way: Vector3 = (_p[at_ + mini(i + 1, n - 1)] - _p[at_ + maxi(i - 1, 0)]).normalized()
			var u: float = lerpf(float(cell[0]), float(cell[2]), float(i) / float(n - 1))
			var fix: float = smoothstep(-90.0, -165.0, q.y) if hung else 0.0      # 위쪽은 천장에 걸려 있어 고개를 돌려도 옮겨 가지 않는다
			_put(q, way, Vector2(u, float(cell[1])), float(half[i]), fix, 0.0, YARN)
			_put(q, way, Vector2(u, float(cell[3])), -float(half[i]), fix, 0.0, YARN)
			if i > 0:
				_quad(from + i * 2 - 2, from + i * 2 - 1, from + i * 2, from + i * 2 + 1)
