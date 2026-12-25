class_name BakedDevice
extends RefCounted

# 3D 로 구운 장치 조각을 모아 메시 하나로 만든다. 좌표는 장치 노드 기준이고, 조각의 원점은 tools/bake/Devices.gd 가 지을 때 정한 자리다.
#
#   var d := BakedDevice.new()
#   d.part("lever_base", Vector2(0.0, 32.0))
#   d.commit(host, -1, "LeverBase")
#
# 판(assets/baked/devices/<판>.room)마다 재질 하나를 모든 장치가 함께 쓴다. 방의 빛은 방마다 한 번 셈해 작은 그림으로 넘기므로(light_up) 움직이는 장치도
# 매 프레임 할 일이 없다. DeviceArt 가 이 클래스를 부르고, 부르는 쪽(장치 스크립트)은 옛 그림을 쓸 때와 똑같이 움직이고 물들인다.

enum Kind { BODY, LIGHT, HALO, COAT, SHADE, CUT, LINE }

const SHADER: String = "res://assets/shaders/device_baked.gdshader"

# 장치가 받는 빛. 구운 방에 함께 구운 발판과 밝기가 같도록 맞췄다: 빛이 거의 바로 위에서 와서 윗면과 모서리는 밝고 앞면은 어둡다.
# 인물(RoomLight)은 어디서나 읽혀야 하므로 이보다 밝고, 빛도 더 앞에서 받는다.
const SUN := Vector3(1.72, 1.70, 1.62)
const SKY := Vector3(0.052, 0.062, 0.082)
const LOW := Vector3(0.018, 0.020, 0.026)
const FILL: float = 0.018

static var _mats: Dictionary = {}          # 판 이름 -> 재질. 방이 바뀌면 비운다. 쓰지 않는 판의 그림이 그래픽 메모리에 남지 않는다
static var _grid: ImageTexture = null
static var _room: String = "?"
static var _cells: Vector3 = Vector3(80.0, 1.0, 1.0)

var _page: String = ""
var _v: PackedVector2Array = PackedVector2Array()
var _uv: PackedVector2Array = PackedVector2Array()
var _c0: PackedFloat32Array = PackedFloat32Array()
var _c1: PackedFloat32Array = PackedFloat32Array()
var _k: PackedColorArray = PackedColorArray()
var _i: PackedInt32Array = PackedInt32Array()

# ── 조각 붙이기 ───────────────────────────────────────────

# 조각 하나를 at 에 놓는다. o 에 적을 수 있는 것
#   flip 좌우를 뒤집는다, turn 도는 각도(라디안), grow 배율(Vector2), tint 입힐 색(칠한 차체, 결정), shine 결정을 훑는 반짝임의 때(0~1),
#   own 제 등의 색(검정이면 꺼진 등), gain 제 등의 세기 배율, roof 이 높이(월드 y) 위는 그리지 않는다, fade 위와 아래의 짙기(Vector2), kind 종류,
#   ahead 요원의 줄보다 앞에 있는 것처럼 그릴 깊이(px). 음수로 적으면 위아래로만 옮긴다(길을 막는 것처럼 판정과 좌우가 맞아야 하는 것)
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

# 세로로 늘어나는 조각. 위 top px 과 아래 foot px 은 그대로 두고 가운데를 되풀이해 높이 h 를 채운다. at 은 위쪽 끝의 원점이다.
func column(id: String, at: Vector2, h: float, top: float = 0.0, foot: float = 0.0, o: Dictionary = {}) -> BakedDevice:
	var e: Array = BakedDevices.PARTS[id]
	var full := Vector2(float(e[3]), float(e[4])) / float(e[7])
	var x: float = float(e[5])
	if top > 0.0:
		_quad(e, at, Rect2(0.0, 0.0, 1.0, top / full.y), Rect2(x, 0.0, full.x, top), o)
	if foot > 0.0:
		_quad(e, at, Rect2(0.0, 1.0 - foot / full.y, 1.0, foot / full.y), Rect2(x, h - foot, full.x, foot), o)
	var rest: float = h - top - foot
	var mid: float = full.y - top - foot
	if rest > 0.01:
		var n: int = maxi(1, int(roundf(rest / mid)))
		var fade: Vector2 = o.get("fade", Vector2.ONE)
		for i in n:
			var one: Dictionary = o
			if o.has("fade"):
				one = o.duplicate()
				one["fade"] = Vector2(lerpf(fade.x, fade.y, float(i) / float(n)), lerpf(fade.x, fade.y, float(i + 1) / float(n)))
			_quad(e, at, Rect2(0.0, top / full.y, 1.0, mid / full.y), Rect2(x, top + rest * float(i) / float(n), full.x, rest / float(n)), one)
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

# 조각 하나를 되풀이해 area 를 채운다. 넘치는 데는 잘라 낸다. from 은 area 의 왼쪽 위에 올 무늬의 자리(px)다.
func fill(id: String, area: Rect2, from: Vector2 = Vector2.ZERO, o: Dictionary = {}) -> BakedDevice:
	var e: Array = BakedDevices.PARTS[id]
	var full := Vector2(float(e[3]), float(e[4])) / float(e[7])
	var y: float = area.position.y - fposmod(from.y, full.y)
	while y < area.end.y - 0.01:
		var x: float = area.position.x - fposmod(from.x, full.x)
		while x < area.end.x - 0.01:
			var r: Rect2 = Rect2(Vector2(x, y), full).intersection(area)
			if r.has_area():
				_quad(e, Vector2.ZERO, Rect2((r.position - Vector2(x, y)) / full, r.size / full), r, o)
			x += full.x
		y += full.y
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
# o: pulse 천천히 밝아졌다 어두워지는 몫(0~1, 3초에 한 번), roof 이 높이(월드 y) 위는 그리지 않는다, ahead 는 part 와 같다
func halo(at: Vector2, rx: float, ry: float, col: Color, power: float = 2.0, o: Dictionary = {}) -> BakedDevice:
	var c: PackedFloat32Array = PackedFloat32Array([float(o.get("pulse", 0.0)), float(o.get("roof", -1000000.0)), 1.0, _tag(Kind.HALO, o)])
	var d: PackedFloat32Array = PackedFloat32Array([col.r * col.a, col.g * col.a, col.b * col.a, power])
	_add([at + Vector2(-rx, -ry), at + Vector2(rx, -ry), at + Vector2(rx, ry), at + Vector2(-rx, ry)],
		[Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)], c, d)
	return self

# 둥글게 번지는 그늘
func shade(at: Vector2, rx: float, ry: float, dark: float, power: float = 1.2, o: Dictionary = {}) -> BakedDevice:
	halo(at, rx, ry, Color(dark, 0.0, 0.0), power)
	for k in 4:
		_c0[_c0.size() - 1 - k * 4] = _tag(Kind.SHADE, o)
	return self

# 종류와 앞으로 내놓는 깊이를 숫자 하나에 담는다. 셰이더가 다시 나눈다.
static func _tag(kind: int, o: Dictionary) -> float:
	return float(kind) + float(o.get("ahead", 0.0)) * 0.001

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
	var kind: int = int(o.get("kind", Kind.COAT if o.has("tint") else (Kind.CUT if o.has("roof") else Kind.BODY)))
	var col: Color = Color.WHITE
	var last: float = 0.0
	if kind == Kind.COAT:
		col = (o["tint"] as Color).srgb_to_linear()
		last = float(o.get("shine", 0.0))
	elif kind == Kind.CUT:
		col = (o.get("own", Color.WHITE) as Color).srgb_to_linear()
		last = float(o["roof"])
	else:
		col = (o.get("own", Color.WHITE) as Color).srgb_to_linear()
		last = float(e[8]) * float(o.get("gain", 1.0))
	_add(pts, [from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)],
		PackedFloat32Array([ax.x, ax.y, hand, _tag(kind, o)]), PackedFloat32Array([col.r, col.g, col.b, last]), o.get("fade", Vector2.ONE))

func _add(pts: Array, uvs: Array, c: PackedFloat32Array, d: PackedFloat32Array, fade: Vector2 = Vector2.ONE) -> void:
	var n: int = _v.size()
	for k in 4:
		_v.append(pts[k])
		_uv.append(uvs[k])
		_c0.append_array(c)
		_c1.append_array(d)
		var v: float = fade.x if k < 2 else fade.y
		_k.append(Color(v, v, v, v))
	_i.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3]))

# 모은 조각을 메시 하나로 만들어 host 에 붙인다.
func commit(host: Node, z: int, node_name: String = "") -> MeshInstance2D:
	var n: MeshInstance2D = show(mesh(), _page)
	n.z_index = z
	if node_name != "":
		n.name = node_name
	if host != null:
		host.add_child(n)
	return n

# 메시 하나를 그리는 노드. 같은 메시를 여러 번 쓰는 것(구슬)은 mesh() 를 한 번만 부르고 이것으로 여러 개를 만든다.
static func show(m: ArrayMesh, page: String) -> MeshInstance2D:
	light_up()
	var n := MeshInstance2D.new()
	n.mesh = m
	n.material = material_of(page if page != "" else "common")      # 빛무리만 있으면 아무 판이나 쓴다
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return n

func mesh() -> ArrayMesh:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_COLOR] = _k                       # 비워 두면 앞서 그린 다른 도형의 색이 새어 들어온다
	arr[Mesh.ARRAY_CUSTOM0] = _c0
	arr[Mesh.ARRAY_CUSTOM1] = _c1
	arr[Mesh.ARRAY_INDEX] = _i
	var fmt: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out

# ── 어느 방에 어느 판이 드는가 ────────────────────────────

# 이 방에 나오는 장치를 그리는 데 드는 판의 이름. RoomPages.needs 가 부른다. room 은 맵 자료 하나다.
#   common 어느 방에나 나올 수 있는 움직이는 것, still 어느 방에나 나올 수 있는 붙박이, cover 부서지는 엄폐물, hazard 물과 김과 전기가 나오는 틀과 선로 신호등,
#   plant 컨베이어와 길을 막은 콘크리트와 지켜야 하는 구역, sealed 한 방에만 나오는 것(도면에 없는 문, 옛 단말, 봉쇄 구역, 발판 단추)
static func needs(room: Dictionary) -> Array[String]:
	var out: Array[String] = ["common", "still"]
	if not (room.get("destructible_covers", []) as Array).is_empty():
		out.append("cover")
	var harm: bool = str((room.get("boss", {}) as Dictionary).get("type", "")) == "sentinel"      # 보스가 시설의 증기와 전기를 끌어다 쓴다(SentinelDirector)
	harm = harm or room.has("train_hazard")
	for key in ["discharge_jets", "steam_vents", "drips", "arc_zones"]:
		harm = harm or not (room.get(key, []) as Array).is_empty()
	if harm:
		out.append("hazard")
	if str((room.get("boss", {}) as Dictionary).get("type", "")) == "sentinel":
		out.append("sentinel")
	var plant: bool = not (room.get("conveyors", []) as Array).is_empty() or str((room.get("mid_gate", {}) as Dictionary).get("mode", "")) == "clear"
	for e in room.get("hurdles", []):
		plant = plant or not bool((e as Dictionary).get("floor", false))
	if plant:
		out.append("plant")
	if room.has("easter_egg") or bool(room.get("challenge", false)) or str(room.get("goal_type", "")) == "SEQUENCE":
		out.append("sealed")
	return out

# 이 판으로 그릴 수 있는가. 새 그림을 끈 동안과, 웹에서 그림이 아직 오지 않은 동안은 거짓이고 그때는 예전 그림으로 그린다.
static func here(page: String) -> bool:
	if not TexLook.on():
		return false
	light_up()
	return _mats.has(page) or RoomPages.now("devices/" + page) != null

# ── 재질과 빛 ─────────────────────────────────────────────

static func material_of(page: String) -> ShaderMaterial:
	if _mats.has(page):
		return _mats[page]
	var m := ShaderMaterial.new()
	m.shader = load(SHADER) as Shader
	var got: RoomPages.Room = RoomPages.now("devices/" + page)
	if got != null:
		for k in got.tex:
			m.set_shader_parameter("tex_" + str(k), got.tex[k])
	_mats[page] = m
	_hand(m)
	return m

static func _hand(m: ShaderMaterial) -> void:
	if _grid != null:
		m.set_shader_parameter("grid", _grid)
		m.set_shader_parameter("room", _cells)

# 지금 방의 빛을 칸마다 셈해 둔다. 방이 바뀌었을 때만 다시 한다.
static func light_up() -> void:
	var key: String = RoomLight.here()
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
	_mats.clear()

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
