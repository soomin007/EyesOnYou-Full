class_name Shroud
extends RefCounted

# 옛 VEIL 이 뒤집어쓴 두건의 형태. 최종 보스(actors/BigHood.gd)와 대화 창의 얼굴(ui/OldVeilFace.gd)이 같은 메시와 그림을 나눠 쓴다.
# 첫 화면부터 읽히는 얼굴이 보스전의 스크립트까지 끌고 오지 않도록, 움직임과 떨어뜨려 여기에 둔다.
# 그림은 tools/bake/shroud.py 가 굽고 셰이더는 big_hood.gdshader 다. 자리는 머리의 한가운데에서 잰 px 이고, 머리의 반지름은 88 이다.

const SHEET: String = "res://assets/title/shroud.room"     # shroud.py 가 묶는다. 대화 창의 얼굴(ui/OldVeilFace.gd)도 쓰므로 pck 에 든다
const LOOK: Shader = preload("res://assets/shaders/big_hood.gdshader")
const EYES: Array[Vector4] = [Vector4(-30.0, 4.0, 12.6, 20.5), Vector4(30.0, 4.0, 12.6, 20.5)]      # 눈의 자리와 반너비, 반높이. 지금의 VEIL(ui/VeilFace.gd)과 같은 비례다

# 폭의 번호. ShroudScene.gd 의 PIECES 와 PATCHES 와 같은 차례다. LACE 는 가슴 앞에서 두 폭을 얽은 케이블이다
enum { IN_L, IN_R, COWL, SIDE_R, SIDE_L, PATCH_L, PATCH_R, LACE }
const MANY: int = 8
const HOST: Array[int] = [IN_L, IN_R, COWL, SIDE_R, SIDE_L, SIDE_L, SIDE_R, LACE]      # 기운 조각은 바탕의 폭을 따라간다
# 폭이 매달린 자리. 여기를 축으로 벌어진다. 두 휘장은 정수리의 케이블에 매달려 있다
const PINS: Array[Vector3] = [Vector3(-44.0, -78.0, 30.0), Vector3(44.0, -78.0, 30.0), Vector3(0.0, 40.0, 66.0), Vector3(16.0, -112.0, 0.0), Vector3(-16.0, -112.0, 0.0), Vector3.ZERO, Vector3.ZERO, Vector3(-62.0, 78.0, 62.0)]
const REACH: Array[float] = [150.0, 150.0, 120.0, 340.0, 270.0, 1.0, 1.0, 130.0]      # 매달린 자리에서 가장 먼 데까지의 거리
# 천장으로 오르는 굵은 다발. [정수리에서 비켜난 x, z, 천장에서 비켜난 x, 반너비, 뻗어 나온 길이]
const TRESS: Array[Array] = [[-15.0, -18.0, -70.0, 14.0, 60.0], [14.0, -20.0, 78.0, 13.0, 64.0], [0.0, -4.0, 0.0, 30.0, 74.0]]

static var _page: Dictionary = {}
static var _mesh: Array[ArrayMesh] = []         # 그리는 차례대로 천장으로 오르는 다발, 두건의 뒤쪽, 앞쪽

# 두건의 메시 셋. 처음 부를 때 한 번 만들어 두고 얼굴과 보스가 나눠 쓴다
static func meshes() -> Array[ArrayMesh]:
	while ahead():
		pass
	return _mesh

# 그림을 펴고 메시를 만드는 일을 한 걸음씩 한다. 한꺼번에 하면 첫 대사에서 잠깐 멈추므로, 타이틀이 떠 있는 동안 나눠서 부른다(StageLoader).
# 남은 걸음이 있으면 참이다
static func ahead() -> bool:
	if _page.is_empty():
		_page = BakedSheet.read(SHEET)
		return not _page.is_empty()
	if _mesh.size() < 3:
		var p := Pile.new(_page["plan"])
		_mesh.append([p.ropes, p.inner, p.done][_mesh.size()].call())
	return _mesh.size() < 3

# 구운 그림을 입힌 재질. 폭은 모두 제자리에 붙어 있다. 작은 두건(actors/BareHood.gd)은 제 자리표와 그림을 준다
static func skin(plan: Dictionary = {}, pic: Texture2D = null) -> ShaderMaterial:
	if pic == null:
		meshes()
		plan = _page["plan"]
		pic = _page["tex"]["a"]
	var m := ShaderMaterial.new()
	m.shader = LOOK
	m.set_shader_parameter("sheet", pic)
	m.set_shader_parameter("dim", Vector2(float(plan["dim"][0]), float(plan["dim"][1])))
	var pins := PackedVector3Array()
	var still := PackedVector4Array()
	var none := PackedVector4Array()
	for i in MANY:
		pins.append(PINS[HOST[i]])
		still.append(Vector4(0.0, 0.0, 0.0, 1.0))
		none.append(Vector4.ZERO)
	m.set_shader_parameter("pin", pins)
	m.set_shader_parameter("loose", still)
	m.set_shader_parameter("slid", none)
	return m

# 구운 겉면의 점들을 풀어 메시 한 장으로 만든다. 꼭짓점의 뜻은 big_hood.gdshader 의 머리말에 있다
class Pile:
	extends RefCounted

	const FINE: float = 32.0                                # 자리표의 자리는 이만큼 나눈 px 이다. tools/bake/shroud.py 와 같다
	enum { VOID, EYES = 2, CLOTH, BRIM, YARN }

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

	# near 와 past 는 꼭짓점의 양옆에 붙은 면이 각각 보는 쪽이다. 없으면 way 와 같다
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

	# 얼굴 앞으로 흘러내린 올 한 가닥
	func _line(what: String, at_: int, half: Array) -> void:
		var cell: Array = _suit["cells"][what]
		var n: int = half.size()
		var from: int = _v.size()
		for i in n:
			var q: Vector3 = _p[at_ + i]
			var way: Vector3 = (_p[at_ + mini(i + 1, n - 1)] - _p[at_ + maxi(i - 1, 0)]).normalized()
			var u: float = lerpf(float(cell[0]), float(cell[2]), float(i) / float(n - 1))
			_put(q, way, Vector2(u, float(cell[1])), float(half[i]), 0.0, 0.0, YARN)
			_put(q, way, Vector2(u, float(cell[3])), -float(half[i]), 0.0, 0.0, YARN)
			if i > 0:
				_quad(from + i * 2 - 2, from + i * 2 - 1, from + i * 2, from + i * 2 + 1)

	# 격자마다 [첫 점의 번호, 가로, 세로]. 맨 끝의 "" 는 격자 다음에 오는 점의 번호다
	func _seats() -> Dictionary:
		var at_: Dictionary = {}
		var n: int = 0
		for g: Array in _suit["grids"]:
			at_[str(g[0])] = [n, int(g[1]), int(g[2])]
			n += int(g[1]) * int(g[2])
		at_[""] = [n, 0, 0]
		return at_

	# 뒤쪽. 발판에 지는 그늘과 속의 어둠과 먼 쪽 천의 속이다
	func inner() -> ArrayMesh:
		var at_: Dictionary = _seats()
		_ground(1.0)
		_hull()
		for i: int in [SIDE_R, SIDE_L]:
			var from: int = _v.size()
			_lay_out("p%d" % i, at_["p%d" % i], CLOTH, i, -1000.0, "i%d" % i)
			_flag(from, 1.0)
		return _bake()

	func done() -> ArrayMesh:
		var at_: Dictionary = _seats()
		var falls: int = int(at_[""][0])
		_void(_p.size() - int(_suit["rim"]), 13.0)
		_sight(1.0)
		for i: int in [IN_L, IN_R, COWL]:
			_lay_out("p%d" % i, at_["p%d" % i], CLOTH, i)
		_lay_out("tie", at_["tie"], BRIM, LACE)
		var lines: Array = _suit["wide"]
		for i in lines.size():
			var from: int = _v.size()
			_line("fall%d" % i, falls, lines[i])
			falls += (lines[i] as Array).size()
			_mark(from, YARN, SIDE_R)
		for i: int in [SIDE_R, PATCH_R, SIDE_L, PATCH_L]:
			if i in [SIDE_R, SIDE_L]:                            # 밑에 받친 천
				var from: int = _v.size()
				_lay_out("p%d" % i, at_["p%d" % i], CLOTH, i, -34.0)
				_flag(from, 2.0)
			_lay_out("p%d" % i, at_["p%d" % i], CLOTH, i)
		return _bake()

	func _flag(from: int, what: float) -> void:
		for q in range(from, _v.size()):
			_c1[q * 4 + 2] = what

	# 구운 겉면 하나를 펼친 격자. 머리의 뒤쪽에서 앞쪽으로 그려서, 어느 쪽으로 돌려도 앞에 온 주름이 뒤의 주름을 덮는다.
	# behind 보다 뒤에 있는 칸은 그리지 않는다. skin 을 적으면 그림만 다른 칸의 것을 쓴다
	func _lay_out(what: String, seat: Array, kind: int, id: int, behind: float = -1000.0, skin: String = "") -> void:
		var from: int = _v.size()
		var at_: int = int(seat[0])
		var nu: int = int(seat[1])
		var nv: int = int(seat[2])
		var cell: Array = _suit["cells"][what if skin == "" else skin]
		var ways := PackedVector3Array()
		var out_: float = 0.0
		for j in nv:
			for i in nu:
				var q: int = at_ + j * nu + i
				var way: Vector3 = (_p[q + 1 if i < nu - 1 else q] - _p[q - 1 if i > 0 else q]).cross(_p[q + nu if j < nv - 1 else q] - _p[q - nu if j > 0 else q]).normalized()
				ways.append(way)
				out_ += way.dot(Vector3(_p[q].x, 0.0, _p[q].z))
		var side_: float = signf(out_)
		for j in nv:
			for i in nu:
				var q: int = at_ + j * nu + i
				var down: Vector3 = _p[q + nu if j < nv - 1 else q] - _p[q - nu if j > 0 else q]      # 주름은 세로로 흐르므로 왼쪽과 오른쪽의 면을 본다
				var near: Vector3 = (_p[q] - _p[q - 1]).cross(down).normalized() * side_ if i > 0 else Vector3.ZERO
				var past: Vector3 = (_p[q + 1] - _p[q]).cross(down).normalized() * side_ if i < nu - 1 else Vector3.ZERO
				_put(_p[q], ways[j * nu + i] * side_, Vector2(lerpf(float(cell[0]), float(cell[2]), float(i) / float(nu - 1)), lerpf(float(cell[1]), float(cell[3]), float(j) / float(nv - 1))), 0.0, 0.0, 0.0, kind, near, past)
		for n in nu - 1:
			var i: int = _next(n, nu, id)
			for j in nv - 1:
				var q: int = from + j * nu + i
				if _c0[q * 4] > behind or _c0[q * 4 + 4] > behind:
					_quad(q, q + 1, q + nu, q + nu + 1)
		_mark(from, kind, id)

	# 뒤쪽에서 앞쪽으로 가는 차례로 센 n 번째 줄의 번호
	func _next(n: int, nu: int, id: int) -> int:
		if id in [SIDE_R, IN_R, PATCH_R]:                          # 오른쪽의 폭은 오른쪽 끝이 뒤에 있다
			return nu - 2 - n
		if id in [COWL, LACE]:                                     # 가운데가 앞이다
			return floori(n / 2.0) if n % 2 == 0 else nu - 2 - floori(n / 2.0)
		return n

	# 발판에 지는 그늘. 두건의 밑에서 가장 짙고 둘레로 스러진다. 발판의 윗면(너비 280, 깊이 72)을 벗어나지 않는다
	func _ground(big: float) -> void:
		var from: int = _v.size()
		_put(Vector3(0.0, 8.0, 0.0), Vector3.UP, Vector2(0.92, 0.0), 0.0, 0.0, 0.0, 1)
		for i in 33:
			var way := Vector2.from_angle(TAU * float(i) / 32.0)
			_put(Vector3(way.x * 106.0 * big, way.y * 30.0, 0.0), Vector3.UP, Vector2(0.80, 0.0), 0.0, 0.0, 0.0, 1)
			_put(Vector3(way.x * 139.0 * big, way.y * 36.0, 0.0), Vector3.UP, Vector2.ZERO, 0.0, 0.0, 0.0, 1)
			if i > 0:
				_idx.append_array([from, from + i * 2 - 1, from + i * 2 + 1])
				_quad(from + i * 2 - 1, from + i * 2 + 1, from + i * 2, from + i * 2 + 2)

	# from 부터의 꼭짓점에 폭의 번호와, 매달린 자리에서 먼 정도를 적는다
	func _mark(from: int, kind: int, id: int) -> void:
		var pin: Vector3 = PINS[HOST[id]]
		var most: float = REACH[HOST[id]]
		for i in range(from, _v.size()):
			var q := Vector3(_v[i].x, _v[i].y, _c0[i * 4])
			_c1[i * 4 + 1] = clampf(q.distance_to(pin) / most, 0.0, 1.0)
			_c1[i * 4 + 2] = 0.0
			_c1[i * 4 + 3] = float(kind + 16 * id)

	# 천이 벌어진 틈으로 보이는 속의 어둠. 겉보다 조금 작고 늘 보는 쪽을 향한다
	func _hull() -> void:
		var from: int = _v.size()
		var rows: int = 0
		for e: Array in _suit["shape"]:
			var y: float = float(e[0])
			if y < -112.0 or y > 116.0:
				continue
			var w: float = (float(e[1]) - 9.0) * smoothstep(-114.0, -58.0, y)      # 정수리로 가며 뾰족해진다. 벌어진 솔기 사이로 네모난 어둠이 보이지 않게 한다
			for x: Array in [[-w, 0.0], [-maxf(w - 15.0, 0.0), 1.0], [maxf(w - 15.0, 0.0), 1.0], [w, 0.0]]:
				_put(Vector3(float(x[0]), y, -14.0), Vector3.BACK, Vector2(float(x[1]), 1.0), 1.0, 0.0, 0.0, VOID)
			if rows > 0:
				for k in 3:
					_quad(from + rows * 4 - 4 + k, from + rows * 4 - 3 + k, from + rows * 4 + k, from + rows * 4 + 1 + k)
			rows += 1

	# 얼굴이 열린 자리를 메우는 어둠. soft 만큼 둘레로 스러져, 고개를 돌렸을 때 그 끝이 속천 위에 줄로 보이지 않는다.
	# 아래쪽은 더 멀리 내린다. 목을 감은 천이 찢겨 내려앉으면 그 위로 열린 자리가 넓어지기 때문이다
	func _void(rim: int, soft: float = 0.0) -> void:
		var n: int = int(_suit["rim"])
		var mid := Vector3.ZERO
		for i in n:
			mid += _p[rim + i] / float(n)
		var from: int = _v.size()
		_put(mid - Vector3(0.0, 0.0, 6.0), Vector3.BACK, Vector2(1.0, 0.0), 0.0, 0.0, 0.0, VOID)
		for i in n + 1:
			_put(_p[rim + i % n], Vector3.BACK, Vector2(1.0, 0.0), 0.0, 0.0, 0.0, VOID)
			if i > 0:
				_idx.append_array([from, from + i, from + i + 1])
		if soft <= 0.0:
			return
		from = _v.size()
		for i in n + 1:
			var q: Vector3 = _p[rim + i % n]
			var way: Vector3 = (q - mid).normalized()
			var more: float = smoothstep(0.05, 0.60, way.y)
			var edge_: Vector3 = q + Vector3(q.x * -0.10, 36.0, -10.0) * more      # 목으로 가며 좁아진다. 옆으로 넓히면 천의 밖으로 어둠이 비어져 나온다
			way = Vector3(way.x, maxf(way.y, 0.45 * more), 0.0).normalized()
			_put(q, Vector3.BACK, Vector2(1.0, 1.0), 0.0, 0.0, 0.0, VOID)
			_put(edge_, Vector3.BACK, Vector2(1.0, 1.0), 0.0, 0.0, 0.0, VOID)
			_put(edge_ + way * soft * (1.0 + 0.5 * more) - Vector3(0.0, 0.0, soft * 0.4), Vector3.BACK, Vector2(0.0, 1.0), 0.0, 0.0, 0.0, VOID)
			if i > 0:
				for k in 2:
					_quad(from + i * 3 - 3 + k, from + i * 3 - 2 + k, from + i * 3 + k, from + i * 3 + 1 + k)

	# 두 눈이 놓인 판. 얼굴을 따라 조금 휘어 먼 쪽의 눈이 더 좁아 보인다. big 은 큰 두건에 견준 크기다
	func _sight(big: float) -> void:
		var cols: int = 16
		var rows: int = 6
		var from: int = _v.size()
		for j in rows + 1:
			for i in cols + 1:
				var at_ := Vector2(lerpf(-72.0, 72.0, float(i) / float(cols)), lerpf(-58.0, 52.0, float(j) / float(rows)))
				var fade: float = smoothstep(72.0, 54.0, absf(at_.x)) * smoothstep(58.0, 38.0, absf(at_.y))
				_put(Vector3(at_.x, at_.y + 4.0, 50.0 - 0.006 * at_.x * at_.x) * big, Vector3.BACK, Vector2(fade, 0.0), at_.x * big, 0.0, (at_.y + 4.0) * big, EYES)
		for j in rows:
			for i in cols:
				var q: int = from + j * (cols + 1) + i
				_quad(q, q + 1, q + cols + 1, q + cols + 2)

	# 천장으로 오르는 다발들. 머리의 뒤에 그린다
	func ropes() -> ArrayMesh:
		for i in TRESS.size():
			var e: Array = TRESS[i]
			_strand("tress", Vector3(float(e[0]), -84.0, float(e[1])), Vector3(float(e[2]) * 0.004, -1.0, 0.0).normalized(), float(e[3]), float(e[4]) + 1000.0 * float(i + 1), float(e[2]), 2,
				SIDE_L if float(e[0]) < 0.0 else SIDE_R)
		return _bake()

	# 정수리에서 천장까지 가는 다발 하나. 구운 토막을 tiles 번 잇댄다
	func _strand(what: String, at_: Vector3, way: Vector3, half: float, arm: float, aside: float, tiles: int, id: int) -> void:
		var cell: Array = _suit["cells"][what]
		var out_: float = _fold(way)
		var rows: int = 8
		for tile in tiles:
			var from: int = _v.size()
			for j in rows + 1:
				var k: float = float(j) / float(rows)
				for s: float in [-1.0, 1.0]:
					_v.append(Vector2((float(tile) + k) / float(tiles), s))
					_uv.append(Vector2(lerpf(float(cell[0]), float(cell[2]), s * 0.5 + 0.5), lerpf(float(cell[3]), float(cell[1]), k)))
					_c0.append_array([at_.x, at_.y, at_.z, out_])
					_c1.append_array([half * s, arm, aside, 7.0 + 16.0 * float(id)])
				if j > 0:
					_quad(from + j * 2 - 2, from + j * 2 - 1, from + j * 2, from + j * 2 + 1)

	func _bake() -> ArrayMesh:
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
