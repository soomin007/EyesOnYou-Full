class_name BakedRoom
extends Node2D

# 3D 로 지어 구운 방 그림을 게임에 단다. 그림은 assets/baked/<방>/ 에 있고 tools/bake/bake.py 가 만든다.
# 깊이마다 나눈 층을 시차를 주어 포개고, 움직이는 것(승강대, 평형추, 도르래)은 따로 구운 그림을 노드에 붙인다.
# 판정에는 손대지 않는다. 켜고 끄는 스위치는 TexLook 이다.

const ROOMS: Dictionary = {"route_freight_lift:0": "freight_lift_0"}
const SHADER: String = "res://assets/shaders/baked.gdshader"
# 빛줄기는 두 번 놓는다. 대부분은 쇠붙이 뒤에 깔아 승강탑과 도르래의 윤곽이 또렷하고, 나머지만 앞에 얹어 공기가 느껴진다.
const BEAM_BACK: float = 0.68
const BEAM_BACK_Z: int = -14
# 층을 놓는 z. 인물(0) 뒤, 옛 그림과 같은 자리다. 앞쪽 실루엣만 인물보다 앞이고, 바닥보다 아래에만 있어 인물을 가리지 않는다.
const Z: Dictionary = {"far": -20, "mid": -19, "giant": -19, "wall": -18, "floor": -17, "yard": -16, "pier": -15, "fix": -11, "fix_off": -11, "beam": -10, "beam_b": -14, "front": 6}

# 고장 난 형광등이 한 차례에 꺼지는 때(x 부터 y 초 동안). 몇 초에 한 번 서너 번 깜빡인다.
const BLINK: Array[Vector2] = [Vector2(0.00, 0.05), Vector2(0.12, 0.04), Vector2(0.34, 0.15), Vector2(0.55, 0.04)]
const BLINK_EVERY: float = 6.4

static var live: BakedRoom = null      # 지금 방. 구운 그림이 없는 방이면 null

var _dir: String = ""
var _plan: Dictionary = {}
var _rig: Dictionary = {}
var _movers: int = 0
var _lift: Node2D = null
var _weight: Node2D = null
var _wheels: Array[Node2D] = []
var _ropes: Array[ColorRect] = []
var _sway: Array[Node2D] = []          # 승강로에 매달려 천천히 오르내리는 큰 승강대
var _sick: Array[MeshInstance2D] = []  # 고장 난 등이 꺼졌을 때 덮는 그림
var _age: float = 0.0
var _floor: Array[ShaderMaterial] = []  # 바닥 윗면. 인물과 이동 발판의 그림자를 받는다
var _size: Dictionary = {}              # 노드마다 재어 둔 [반너비, 발까지의 높이]

static func build(c: RoomCtx) -> bool:
	live = null
	var key: String = "%s:%d" % [c.rid, c.seg]
	if not TexLook.on() or not ROOMS.has(key):
		return false
	var dir: String = "res://assets/baked/%s" % str(ROOMS[key])
	var plan: JSON = load(dir + "/plan.json") as JSON
	if plan == null:
		return false
	var r := BakedRoom.new()
	r.name = "BakedRoom"
	r._dir = dir
	r._plan = plan.data
	r._rig = r._plan["rig"]
	c.host.add_child(r)
	r._mount()
	live = r
	return true

func _exit_tree() -> void:
	if live == self:
		live = null

func _mount() -> void:
	for e in _plan["layers"]:
		var t: Dictionary = e
		if not bool(t["sprite"]):
			var m: MeshInstance2D = _part(t, Vector2.ZERO, int(Z.get(str(t["layer"]), -12)))
			add_child(m)
			if bool(t["off"]):
				m.visible = false
				_sick.append(m)
			if str(t["layer"]) == "beam":
				var b: MeshInstance2D = m.duplicate() as MeshInstance2D
				b.material = (m.material as ShaderMaterial).duplicate()
				(b.material as ShaderMaterial).set_shader_parameter("beam", BEAM_BACK)
				(m.material as ShaderMaterial).set_shader_parameter("beam", 1.0 - BEAM_BACK)
				b.z_index = BEAM_BACK_Z
				add_child(b)
			if _rig.has("sway") and str((_rig["sway"] as Dictionary)["layer"]) == str(t["layer"]):
				_sway.append(m)
	if _rig.has("weight"):
		_hang()

# 층 하나를 그물 하나로 만든다. 판에 흩어 담은 조각마다 네모를 하나씩 놓는다. at 이 0 이 아니면 그 자리를 원점으로 삼는다(움직이는 것).
func _part(t: Dictionary, at: Vector2, z: int) -> MeshInstance2D:
	var page: Array = (_plan["pages"] as Dictionary)[str(t["page"])]
	var unit := Vector2(1.0 / float(page[0]), 1.0 / float(page[1]))
	var from := Vector2(float(t["x"]), float(t["y"])) - at
	var k: float = 1.0 / float(t["scale"])
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for e in t["quads"]:
		var q: Array = e
		var a: Vector2 = from + Vector2(float(q[0]), float(q[1])) * k
		var b: Vector2 = a + Vector2(float(q[4]), float(q[5])) * k
		var u: Vector2 = Vector2(float(q[2]), float(q[3])) * unit
		var v: Vector2 = u + Vector2(float(q[4]), float(q[5])) * unit
		var n: int = pts.size()
		pts.append_array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
		uvs.append_array([u, Vector2(v.x, u.y), v, Vector2(u.x, v.y)])
		idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER) as Shader
	var anchor: Array = _plan["anchor"]
	mat.set_shader_parameter("anchor", Vector2(float(anchor[0]), float(anchor[1])))
	mat.set_shader_parameter("par", float(t["par"]))
	mat.set_shader_parameter("near", clampf(1.0 - (float(t["par"]) - 0.17) * 6.0, 0.0, 1.0) if float(t["par"]) >= 0.0 else 0.0)
	if bool(t["ground"]):
		mat.set_shader_parameter("plane", Vector2(float(_plan["ground"]), float(_plan["eye_y"])))
		_floor.append(mat)
	if _rig.has("shade"):
		var s: Array = _rig["shade"]
		mat.set_shader_parameter("slab", Vector3(float(s[0]), float(s[1]), float(s[2])))
		mat.set_shader_parameter("pits", Vector4(float(s[3]), float(s[4]), float(s[5]), float(s[6])) if s.size() > 6 else Vector4.ZERO)
	if str(t["layer"]) == "far":
		mat.set_shader_parameter("drift", 1.0)
		mat.set_shader_parameter("cloud_tex", load("res://assets/fx/cloud.png"))
	if bool(t["beam"]):
		mat.set_shader_parameter("beam", 1.0)
		mat.set_shader_parameter("cloud_tex", load("res://assets/fx/cloud.png"))
	else:
		mat.set_shader_parameter("has_body", true)
		mat.set_shader_parameter("body", load("%s/%s_n.webp" % [_dir, str(t["page"])]))
	var m := MeshInstance2D.new()
	m.mesh = mesh
	m.texture = load("%s/%s.webp" % [_dir, str(t["page"])]) as Texture2D
	m.material = mat
	m.z_index = z
	m.name = "Baked_%s_%s" % [str(t["layer"]), str(t["page"])]
	m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if float(t["par"]) != 0.0 or bool(t["ground"]):
		# 시차로 자리를 옮긴 그림이 원래 자리 기준으로 잘려 나가지 않게 한다.
		RenderingServer.canvas_item_set_custom_rect(m.get_canvas_item(), true, Rect2(-100000.0, -100000.0, 200000.0, 200000.0))
	return m

# 움직이는 것 하나. 판의 경계에 걸리면 그물이 둘일 수 있어 노드 하나에 모은다.
func _sprite(layer: String, z: int) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	for e in _plan["layers"]:
		var t: Dictionary = e
		if str(t["layer"]) == layer:
			var at: Array = t["at"]
			n.add_child(_part(t, Vector2(float(at[0]), float(at[1])), 0))
	return n

# ── 장치. DeviceArt 와 StageProps 가 부른다 ─────────────────

# 이동 발판. 방에 놓이는 차례대로 그림을 붙인다.
func mover(host: Node2D) -> Node2D:
	var names: Array = _rig.get("movers", [])
	var i: int = _movers
	_movers += 1
	var s: Node2D = _sprite(str(names[i % names.size()]), 0)
	host.add_child(s)
	if i == int(_rig.get("lift", -1)):
		_lift = host
	return s

# 나가는 문은 벽과 함께 구웠다. 표지의 글자만 말에 따라 바뀌므로 여기서 쓴다.
func exit_sign(host: Node2D, bottom: float) -> void:
	var p := MeshPainter.new()
	var y: float = bottom - 181.0
	p.text(Vector2(-9.0, y - 9.4), Loc.t("출구"), 14.5, Color(0.10, 0.065, 0.02), 0.5, 0.0, 0.45)
	p.poly(PackedVector2Array([Vector2(14.0, y - 4.5), Vector2(28.0, y - 4.5), Vector2(21.0, y + 4.5)]), Color(0.10, 0.065, 0.02), 0.7)
	p.commit(host, 0, "ExitSign")

# ── 승강탑. 승강기가 내려가면 평형추가 오르고 도르래가 돈다 ───────

func _hang() -> void:
	for i in 2:
		var at: Array = (_rig["wheels"] as Array)[i]
		var w: Node2D = _sprite("wheel", -12)
		w.position = Vector2(float(at[0]), float(at[1]))
		add_child(w)
		_wheels.append(w)
	for i in 2:
		var r := ColorRect.new()
		r.color = Color(0.075, 0.075, 0.078)
		r.z_index = -13
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		_ropes.append(r)
	_weight = _sprite("weight", -12)
	add_child(_weight)

# ── 발밑 그림자 ────────────────────────────────────────────

const SEATS: int = 12                  # 셰이더의 feet 와 같은 수

# 요원과 적과 이동 발판이 바닥에서 얼마나 떠 있는지 바닥 그림에 넘긴다. 자리만 읽고 아무것도 바꾸지 않는다.
func _cast() -> void:
	var ground: float = float(_plan["ground"])
	var out: PackedVector4Array = PackedVector4Array()
	for g in ["player", "enemy", "moving_platform"]:
		for e in get_tree().get_nodes_in_group(str(g)):
			var n: Node2D = e as Node2D
			if n == null or out.size() >= SEATS or not n.is_visible_in_tree():
				continue
			var h: Vector2 = _half(n)
			var gap: float = ground - n.global_position.y - h.y
			if gap > -10.0 and gap < 180.0:
				out.append(Vector4(n.global_position.x, maxf(gap, 0.0), h.x, 30.0 if g == "moving_platform" else 4.0))
	var many: int = out.size()
	out.resize(SEATS)
	for m in _floor:
		m.set_shader_parameter("feet_n", many)
		m.set_shader_parameter("feet", out)

# 판정 모양에서 재는 [반너비, 원점에서 발까지의 높이]. 한 번 재면 적어 둔다.
func _half(n: Node2D) -> Vector2:
	var id: int = n.get_instance_id()
	if not _size.has(id):
		var h := Vector2(12.0, 24.0)
		for ch in n.get_children():
			var s: CollisionShape2D = ch as CollisionShape2D
			if s != null and s.shape != null:
				var r: Rect2 = s.shape.get_rect()
				h = Vector2(r.size.x * 0.5, s.position.y + r.end.y)
				break
		_size[id] = h
	return _size[id]

# 고장 난 등이 지금 꺼져 있는지. 전역 난수를 쓰지 않으려고 몇 번째 차례인지로 때를 흩뜨린다.
static func _out(age: float) -> bool:
	var turn: float = floorf(age / BLINK_EVERY)
	var t: float = age - turn * BLINK_EVERY - 0.6 - 4.6 * absf(fmod(sin(turn * 12.9898 + 1.7) * 43.7, 1.0))
	for b in BLINK:
		if t >= b.x and t < b.x + b.y:
			return true
	return false

func _process(delta: float) -> void:
	_age += delta
	if not _floor.is_empty():
		_cast()
	for m in _sick:
		m.visible = _out(_age)
	if not _sway.is_empty():
		var o: Dictionary = _rig["sway"]
		for n in _sway:
			n.position.y = float(o["by"]) * sin(_age * TAU / float(o["secs"]))
	if _lift == null or not is_instance_valid(_lift):
		return
	var y: float = _lift.position.y
	var drop: float = float(_rig["low"]) - y
	var w: Array = _rig["weight"]
	var r: float = float(_rig["wheel_r"])
	_weight.position = Vector2(float(w[0]), float(w[1]) + drop)
	for n in _wheels:
		n.rotation = drop / r
	var a: Array = (_rig["wheels"] as Array)[0]
	_rope(0, float(a[0]) - r, float(a[1]), y - 26.0)
	_rope(1, float(w[0]), float(a[1]), _weight.position.y - 66.0)

func _rope(i: int, x: float, top: float, bottom: float) -> void:
	_ropes[i].position = Vector2(x - 0.9, top)
	_ropes[i].size = Vector2(1.8, maxf(0.0, bottom - top))
