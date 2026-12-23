class_name BakedDevice
extends RefCounted

# 3D 로 구운 장치 조각을 모아 메시 하나로 만든다. 좌표는 장치 노드 기준이고, 조각의 원점은 tools/bake/Devices.gd 가 지을 때 정한 자리다.
#
#   var d := BakedDevice.new()
#   d.part("lever_base", Vector2(0.0, 32.0))
#   d.commit(host, -1, "LeverBase")
#
# 판(그림 한 장)마다 재질 하나를 모든 장치가 함께 쓴다. 방의 빛은 방마다 한 번 셈해 작은 그림으로 넘기므로(light_up) 움직이는 장치도
# 매 프레임 할 일이 없다. DeviceArt 가 이 클래스를 부르고, 부르는 쪽(장치 스크립트)은 옛 그림을 쓸 때와 똑같이 움직이고 물들인다.

enum Kind { BODY, LIGHT, HALO, COAT, SHADE }

const SHADER: String = "res://assets/shaders/device_baked.gdshader"
const FOLDER: String = "res://assets/baked/devices/%s_%s.webp"

# 장치가 받는 빛. 구운 방에 함께 구운 발판과 밝기가 같도록 맞췄다: 빛이 거의 바로 위에서 와서 윗면과 모서리는 밝고 앞면은 어둡다.
# 인물(RoomLight)은 어디서나 읽혀야 하므로 이보다 밝고, 빛도 더 앞에서 받는다.
const SUN := Vector3(1.72, 1.70, 1.62)
const SKY := Vector3(0.052, 0.062, 0.082)
const LOW := Vector3(0.018, 0.020, 0.026)
const FILL: float = 0.018

static var _mats: Dictionary = {}          # 판 이름 -> 재질. 놓으면 그림도 함께 사라지므로 게임이 끝날 때까지 붙잡아 둔다
static var _grid: ImageTexture = null
static var _room: String = "?"
static var _cells: Vector3 = Vector3(80.0, 1.0, 1.0)

var _page: String = ""
var _v: PackedVector2Array = PackedVector2Array()
var _uv: PackedVector2Array = PackedVector2Array()
var _c0: PackedFloat32Array = PackedFloat32Array()
var _c1: PackedFloat32Array = PackedFloat32Array()
var _i: PackedInt32Array = PackedInt32Array()

# ── 조각 붙이기 ───────────────────────────────────────────

# 조각 하나를 at 에 놓는다. o 에 적을 수 있는 것
#   flip 좌우를 뒤집는다, turn 도는 각도(라디안), grow 배율(Vector2), tint 입힐 색(칠한 차체), own 제 등의 색, gain 제 등의 세기 배율, kind 종류
func part(id: String, at: Vector2 = Vector2.ZERO, o: Dictionary = {}) -> BakedDevice:
	var e: Array = BakedDevices.PARTS[id]
	_quad(e, at, Rect2(0.0, 0.0, 1.0, 1.0), Rect2(float(e[5]), float(e[6]), float(e[3]) / float(e[7]), float(e[4]) / float(e[7])), o)
	return self

# 가로로 늘어나는 조각. 양 끝 end px 은 그대로 두고 가운데 무늬를 되풀이해 너비 w 를 채운다. at 은 왼쪽 끝의 원점이다.
func strip(id: String, at: Vector2, w: float, end: float, o: Dictionary = {}) -> BakedDevice:
	var e: Array = BakedDevices.PARTS[id]
	var full := Vector2(float(e[3]), float(e[4])) / float(e[7])
	var edge: float = minf(end, w * 0.5)
	var ku: float = edge / full.x
	var y: float = float(e[6])
	_quad(e, at, Rect2(0.0, 0.0, ku, 1.0), Rect2(0.0, y, edge, full.y), o)
	_quad(e, at, Rect2(1.0 - ku, 0.0, ku, 1.0), Rect2(w - edge, y, edge, full.y), o)
	var room_: float = w - edge * 2.0
	var mid: float = full.x - edge * 2.0
	if room_ > 0.01:
		var n: int = maxi(1, int(roundf(room_ / mid)))
		for i in n:
			_quad(e, at, Rect2(ku, 0.0, 1.0 - ku * 2.0, 1.0), Rect2(edge + room_ * float(i) / float(n), y, room_ / float(n), full.y), o)
	return self

# 네 귀를 지키며 늘어나는 조각. area 를 채운다. edge 는 귀의 너비다.
func panel(id: String, area: Rect2, edge: float, o: Dictionary = {}) -> BakedDevice:
	var e: Array = BakedDevices.PARTS[id]
	var full := Vector2(float(e[3]), float(e[4])) / float(e[7])
	var xs: Array = _cuts(area.position.x, area.size.x, full.x, edge)
	var ys: Array = _cuts(area.position.y, area.size.y, full.y, edge)
	for a in xs:
		for b in ys:
			_quad(e, Vector2.ZERO, Rect2(float(a[2]), float(b[2]), float(a[3]), float(b[3])), Rect2(float(a[0]), float(b[0]), float(a[1]), float(b[1])), o)
	return self

# 한 줄을 자른다. [자리, 길이, 그림에서의 자리, 그림에서의 길이]
static func _cuts(from: float, size: float, full: float, edge: float) -> Array:
	var ed: float = minf(edge, size * 0.5)
	var k: float = ed / full
	var out: Array = [[from, ed, 0.0, k], [from + size - ed, ed, 1.0 - k, k]]
	var rest: float = size - ed * 2.0
	if rest > 0.01:
		var n: int = maxi(1, int(roundf(rest / (full - ed * 2.0))))
		for i in n:
			out.append([from + ed + rest * float(i) / float(n), rest / float(n), k, 1.0 - k * 2.0])
	return out

# 둥글게 번지는 빛. 등 하나를 켜는 노드에 함께 넣으면 그리기 호출이 늘지 않는다.
func halo(at: Vector2, rx: float, ry: float, col: Color, power: float = 2.0) -> BakedDevice:
	var c: PackedFloat32Array = PackedFloat32Array([1.0, 0.0, 1.0, float(Kind.HALO)])
	var d: PackedFloat32Array = PackedFloat32Array([col.r * col.a, col.g * col.a, col.b * col.a, power])
	_add([at + Vector2(-rx, -ry), at + Vector2(rx, -ry), at + Vector2(rx, ry), at + Vector2(-rx, ry)],
		[Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)], c, d)
	return self

# 둥글게 번지는 그늘
func shade(at: Vector2, rx: float, ry: float, dark: float, power: float = 1.2) -> BakedDevice:
	halo(at, rx, ry, Color(dark, 0.0, 0.0), power)
	for k in 4:
		_c0[_c0.size() - 1 - k * 4] = float(Kind.SHADE)
	return self

func _quad(e: Array, at: Vector2, src: Rect2, dst: Rect2, o: Dictionary) -> void:
	var page: String = e[0]
	assert(_page == "" or _page == page, "한 메시에는 한 판의 조각만 담는다")
	_page = page
	var size: Vector2 = BakedDevices.PAGES[page]
	var from: Vector2 = (Vector2(float(e[1]), float(e[2])) + src.position * Vector2(float(e[3]), float(e[4]))) / size
	var to: Vector2 = from + src.size * Vector2(float(e[3]), float(e[4])) / size
	var turn: float = float(o.get("turn", 0.0))
	var hand: float = -1.0 if bool(o.get("flip", false)) else 1.0
	var grow: Vector2 = o.get("grow", Vector2.ONE)
	var ax: Vector2 = Vector2.from_angle(turn)
	var ay := Vector2(-ax.y, ax.x)
	ax *= hand
	var pts: Array = []
	for q in [dst.position, Vector2(dst.end.x, dst.position.y), dst.end, Vector2(dst.position.x, dst.end.y)]:
		var p: Vector2 = (q as Vector2) * grow
		pts.append(at + ax * p.x + ay * p.y)
	var kind: int = int(o.get("kind", Kind.COAT if o.has("tint") else Kind.BODY))
	var col: Color = Color.WHITE
	var last: float = 0.0
	if kind == Kind.COAT:
		col = (o["tint"] as Color).srgb_to_linear()
	else:
		col = (o.get("own", Color.WHITE) as Color).srgb_to_linear()
		last = float(e[8]) * float(o.get("gain", 1.0))
	_add(pts, [from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)],
		PackedFloat32Array([ax.x, ax.y, hand, float(kind)]), PackedFloat32Array([col.r, col.g, col.b, last]))

func _add(pts: Array, uvs: Array, c: PackedFloat32Array, d: PackedFloat32Array) -> void:
	var n: int = _v.size()
	for k in 4:
		_v.append(pts[k])
		_uv.append(uvs[k])
		_c0.append_array(c)
		_c1.append_array(d)
	_i.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3]))

# 모은 조각을 메시 하나로 만들어 host 에 붙인다.
func commit(host: Node, z: int, node_name: String = "") -> MeshInstance2D:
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
	arr[Mesh.ARRAY_INDEX] = _i
	var fmt: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	light_up()
	var n := MeshInstance2D.new()
	n.mesh = mesh
	n.material = material_of(_page if _page != "" else "base")      # 빛무리만 있으면 아무 판이나 쓴다
	n.z_index = z
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if node_name != "":
		n.name = node_name
	if host != null:
		host.add_child(n)
	return n

# ── 재질과 빛 ─────────────────────────────────────────────

static func material_of(page: String) -> ShaderMaterial:
	if _mats.has(page):
		return _mats[page]
	var m := ShaderMaterial.new()
	m.shader = load(SHADER) as Shader
	for k in ["a", "b", "c"]:
		m.set_shader_parameter("tex_" + str(k), load(FOLDER % [page, k]))
	_mats[page] = m
	_hand(m)
	return m

static func _hand(m: ShaderMaterial) -> void:
	if _grid != null:
		m.set_shader_parameter("grid", _grid)
		m.set_shader_parameter("room", _cells)

# 지금 방의 빛을 칸마다 셈해 둔다. 방이 바뀌었을 때만 다시 한다.
static func light_up() -> void:
	var key: String = "%s:%d" % [GameState.current_route_id, GameState.current_segment]
	if key == _room and _grid != null:
		return
	_room = key
	var nx: int = 1
	var ny: int = 1
	RoomLight.read(Vector2.ZERO)                     # 빛 그림을 읽어 둔다
	var box: Array = []
	if RoomLightMap.ROOMS.has(key) and RoomLight._map != null:
		box = RoomLightMap.ROOMS[key]
		nx = int(box[2])
		ny = int(box[3])
	var im: Image = Image.create(nx, ny * 3, false, Image.FORMAT_RGBAH)
	for y in ny:
		for x in nx:
			var l: Array = _base()
			if not box.is_empty():
				var px: int = int(box[0]) + x
				var py: int = int(box[1]) + y
				l = _cell(RoomLight._map.get_pixel(px, py), RoomLight._map.get_pixel(px, py + RoomLightMap.TALL), RoomLight._map.get_pixel(px, py + RoomLightMap.TALL * 2))
			for k in 3:
				im.set_pixel(x, y + ny * k, l[k])
	_grid = ImageTexture.create_from_image(im)
	_cells = Vector3(RoomLightMap.CELL, float(nx), float(ny))
	for p in _mats:
		_hand(_mats[p])

# 방을 모를 때(장치 표, 메뉴) 쓰는 빛
static func _base() -> Array:
	return _pack(Vector3(-0.48, -0.86, 0.20), SUN * 0.66, SKY * 2.0, LOW * 2.0, FILL)

static func _pack(dir: Vector3, sun: Vector3, sky: Vector3, low: Vector3, fill: float) -> Array:
	var d: Vector3 = dir.normalized()
	return [Color(sun.x, sun.y, sun.z, d.x), Color(sky.x, sky.y, sky.z, d.y), Color(low.x, low.y, low.z, fill)]

# 빛 그림의 한 칸을 장치가 받는 빛으로 바꾼다.
static func _cell(a: Color, b: Color, c: Color) -> Array:
	var key := Vector3(a.r * a.r, a.g * a.g, a.b * a.b)
	var up := Vector3(b.r * b.r, b.g * b.g, b.b * b.b)
	var low := Vector3(c.r * c.r, c.g * c.g, c.b * c.b)
	var s: float = a.a
	var way := Vector2(b.a * 2.0 - 1.0, c.a * 2.0 - 1.0)
	# 바닥에서 되비친 빛 때문에 빛이 아래에서 온다고 재어진 자리가 절반이다. 물건은 위에서 빛을 받아야 덩어리로 읽힌다.
	var dir := Vector3(way.x, minf(way.y, -0.62), 0.0).normalized()
	dir = Vector3(-0.42, -0.90, 0.0).lerp(dir, clampf(0.30 + s, 0.0, 1.0)).normalized()
	dir.z = lerpf(0.20, 0.13, s)
	var sun: Vector3 = SUN * RoomLight._hue(key, 0.40) * lerpf(0.42, 0.90, s)
	var sky: Vector3 = SKY * RoomLight._hue(up, 0.6) + up * 0.16
	var under: Vector3 = LOW * RoomLight._hue(low, 0.6) + low * 0.08 + key * (s * maxf(way.y, 0.0) * 0.05)
	# 정전된 방은 화면 전체가 가라앉는다. 장치까지 묻히지 않게 앞에서 조금 메운다.
	var gloom: float = 1.0 - smoothstep(0.03, 0.13, up.dot(Vector3(0.30, 0.55, 0.15)))
	return _pack(dir, sun, sky, under, FILL * (1.0 + 1.6 * gloom))
