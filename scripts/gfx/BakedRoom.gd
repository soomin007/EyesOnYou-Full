class_name BakedRoom
extends Node2D

# 3D 로 지어 구운 방 그림을 게임에 단다. 그림은 assets/baked/rooms/<방>.room 에 있고 tools/bake/bake.py 가 만든다. 읽어 오는 일은 RoomPages 가 한다.
# 판정에는 손대지 않는다. 켜고 끄는 스위치는 TexLook 이다.
#
# 자리표(plan)의 draw 는 그릴 차례대로 적은 덩어리들이다. 덩어리마다 판 하나에서 오려 낸 네모들이고, 네모의 꼭짓점마다 제 깊이의 시차가
# 적혀 있다. 기둥의 옆면처럼 화면과 나란하지 않은 면은 앞 모서리와 뒤 모서리의 시차가 달라서, 카메라가 지나가면 진짜 원근대로 열리고 닫힌다.
# 움직이는 것은 따로 구운 그림을 노드에 붙인다. 노드는 3D 의 제자리(x, y)에 두면 되고 시차는 셰이더가 준다.

const SHADER: String = "res://assets/shaders/baked.gdshader"
const CLOUD: String = "res://assets/fx/cloud.png"
const FLOOD: String = "res://assets/shaders/flood.gdshader"
const BOTTOM: int = -30                # 방 그림을 놓기 시작하는 z. 인물(0)보다 뒤에서 끝난다
const FRONT: int = 6                   # 화면 맨 아래의 앞쪽 실루엣(방 파일의 front 자리)을 놓는 z. 인물과 탄보다 앞이다
const ON_HOST: int = 999               # 발판의 그림을 발판과 같은 z 에 놓는다는 뜻
const HUGE := Rect2(-100000.0, -100000.0, 200000.0, 200000.0)
const SEATS: int = 12                  # 셰이더의 feet 와 같은 수
const FLAG_FLOOR: int = 1

static var live: BakedRoom = null      # 지금 방. 구운 그림이 없는 방이면 null

var _tex: Dictionary = {}              # 그림 이름 → Texture2D
var _plan: Dictionary = {}
var _quads: PackedFloat64Array = PackedFloat64Array()      # 네모마다 [x0, y0, x1, y1, u, v, 시차, 시차]
var _rig: Dictionary = {}
var _skins: Dictionary = {}            # 판 이름 → ShaderMaterial
var _slots: Dictionary = {}            # 이동 발판의 그림 이름 → [[덩어리, z], ...]
var _hosts: Array[Node2D] = []         # 그림을 붙인 이동 발판. 방에 놓인 차례다
var _moves: Array = []                 # [노드, 움직이는 법]
var _loose: Dictionary = {}            # 방에 놓지 않은 그림의 이름 → [덩어리, ...]. loose() 로 꺼낸다
var _age: float = 0.0
var _floor: Array[ShaderMaterial] = [] # 바닥이 든 판. 인물과 이동 발판의 그림자를 받는다
var _size: Dictionary = {}             # 노드마다 재어 둔 [반너비, 발까지의 높이]
var _lean: Dictionary = {}             # 매단 발판의 이름 → [젖힌 각, 그동안의 z]
var _flood: MeshInstance2D = null      # 차오르는 물의 윗면
var _brim: float = 1000000.0           # 그 물의 높이. 물이 없으면 아주 낮은 곳이다

# 다른 방의 그림을 빌려 쓰는 방인가(MapsHome). 그러면 나가는 문이 그림에 있는 문과 다른 데에 있다.
static func lent() -> bool:
	return MapData.room(GameState.current_route_id, GameState.current_segment).has("look")

static func build(c: RoomCtx) -> bool:
	live = null
	var id: String = RoomPages.id_of(c.rid, c.seg)
	var got: RoomPages.Room = RoomPages.now(id)
	if got == null:
		return false
	var r := BakedRoom.new()
	r.name = "BakedRoom"
	r._tex = got.tex
	r._plan = got.plan
	r._quads = quads(got.plan)
	r._rig = r._plan["rig"]
	c.host.add_child(r)
	if c.mode == "FIXED" and OrientationGuard.is_touch_device():
		r._under(c)
	r._mount()
	r._pour()
	live = r
	return true

# 폰에서는 멈춘 방의 화면을 아래로 내려 보여 준다(Stage.view_lift). 그림이 끝나는 곳 밑이 드러나므로 바닥 밑의 어둠을 이어 칠한다.
func _under(c: RoomCtx) -> void:
	var dark := ColorRect.new()
	dark.color = Color(0.011, 0.015, 0.019)
	dark.position = Vector2(-600.0, c.gy + 40.0)
	dark.size = Vector2(c.w + 1200.0, 600.0)
	dark.z_index = BOTTOM - 1
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)

func _exit_tree() -> void:
	if live == self:
		live = null

# 자리표에 한 줄로 줄여 적은 네모들을 되돌린다. 짜임은 tools/bake/bake.py 의 thread 에 있다. 방이 떠 있는 동안 한 번만 푼다.
static func quads(plan: Dictionary) -> PackedFloat64Array:
	if plan["quads"] is PackedFloat64Array:
		return plan["quads"]
	var n: int = int(plan["quads"][0])
	var raw: PackedInt32Array = Marshalls.base64_to_raw(str(plan["quads"][1])).decompress(n * 32, FileAccess.COMPRESSION_DEFLATE).to_int32_array()
	var out := PackedFloat64Array()
	out.resize(n * 8)
	for k in 8:
		var sum: int = 0
		var unit: float = 0.001 if k < 6 else 0.000001
		for i in n:
			sum += raw[k * n + i]
			out[i * 8 + k] = float(sum) * unit
	plan["quads"] = out
	# 덩어리의 조각마다 제 네모가 어디서 시작하는지 적어 둔다
	var at: int = 0
	for e in plan["draw"]:
		for p in e["parts"]:
			p["at"] = at
			at += int(p["n"])
	return out

func _mount() -> void:
	var draw: Array = _plan["draw"]
	var hosts: Array = _rig.get("hosts", [])
	var last: int = -1
	for i in draw.size():
		if not hosts.has(str(draw[i]["sprite"])) and not draw[i].has("front") and not draw[i].has("z") and not (_rig.get("loose", []) as Array).has(str(draw[i]["sprite"])):
			last = i
	var z: int = BOTTOM
	var lifted: bool = false           # 바로 앞의 덩어리가 발판의 것이었는가
	for i in draw.size():
		var e: Dictionary = draw[i]
		var who: String = str(e["sprite"])
		if e.has("front"):
			add_child(_part(e, FRONT))
			continue
		if e.has("z"):                     # 방의 앞쪽(방 파일의 floors). 뒤에 매달린 보스와 앞을 지나는 열차를 게임이 사이에 끼워 그린다
			add_child(_part(e, int(e["z"])))
			continue
		if hosts.has(who):
			# 발판의 그림은 발판 노드에 붙는다. 붙박이 사이에 끼는 것(승강탑의 두 틀 사이를 지나는 팔)만 z 를 따로 받는다
			if i < last and not lifted:
				z += 1
				lifted = true
			if not _slots.has(who):
				_slots[who] = []
			(_slots[who] as Array).append([e, z if i < last else ON_HOST])
			continue
		if (_rig.get("loose", []) as Array).has(who):
			if not _loose.has(who):
				_loose[who] = []
			(_loose[who] as Array).append(e)
			continue
		if lifted:
			z += 1
			lifted = false
		var found: bool = false
		for v in _rig.get("moves", []):
			var m: Dictionary = v
			if who != "" and str(m["sprite"]) == who:
				var n: MeshInstance2D = _part(e, z)
				var at: Array = m["at"]
				n.position = Vector2(float(at[0]), float(at[1]))
				add_child(n)
				_moves.append([n, m])
				found = true
		if not found:
			add_child(_part(e, z))

# 덩어리 하나를 노드 하나로 만든다.
func _part(e: Dictionary, z: int) -> MeshInstance2D:
	if not e.has("mesh"):              # 죽고 다시 시작할 때 다시 짓지 않으려고 자리표에 넣어 둔다
		e["mesh"] = _mesh(e)
	var page: String = str(e["page"])
	var m := MeshInstance2D.new()
	m.mesh = e["mesh"]
	m.texture = _tex[page] as Texture2D
	m.material = _skin(page, int(e["flags"]))
	m.z_index = z
	m.name = "Baked_%s_%s" % [str(e["sprite"]) if str(e["sprite"]) != "" else "still", page]
	m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# 시차로 자리를 옮긴 그림이 원래 자리 기준으로 잘려 나가지 않게 한다.
	RenderingServer.canvas_item_set_custom_rect(m.get_canvas_item(), true, HUGE)
	return m

# ── 발판의 앞쪽을 몸 위에 그리는 일 ────────────────────────
# 방의 그림은 모두 인물보다 뒤에 있다. 그런데 발판은 요원의 줄에서 앞으로 32, 뒤로 36 쯤 나와 있어서, 앞쪽 절반은 요원보다 눈에 가깝다.
# 요원이나 적이 뚫고 지나는 동안에는 그 앞쪽 절반을 몸 위에 한 번 더 그린다. 그러지 않으면 몸이 발판 앞에 붙은 종이처럼 보인다.
# 위에 선 몸은 앞쪽 절반과 겹치지 않으므로 다 올라선 순간에 덧그림을 거두어도 그림이 튀지 않는다.

const LIP: float = -0.0187             # 앞 끝의 시차가 이보다 작으면 바닥이나 발판이다. 다른 것은 z 24 까지 나오지 않는다(tools/bake/Sill.gd)

# 앞 끝이 나와 있는 네모들. 한 번만 찾아 자리표에 적어 둔다. 하나는 [덩어리, 조각, 네모의 번호, 앞 끝의 높이]다.
func _fore() -> Array:
	if _plan.has("fore"):
		return _plan["fore"]
	var out: Array = []
	for e in _plan["draw"]:
		if str(e["sprite"]) != "" or e.has("front"):
			continue
		for p in e["parts"]:
			var eye: float = float(p["r"][1])
			for w in range(int(p["at"]), int(p["at"]) + int(p["n"])):
				var low: float = minf(_quads[w * 8 + 6], _quads[w * 8 + 7])
				if low < LIP:
					out.append([e, p, w, eye + (_quads[w * 8 + 3] - eye) / (1.0 - low)])
	_plan["fore"] = out
	return out

# 그 가운데 box 에 든 것만 모아 판마다 노드 하나로 만든다.
func _over(box: Rect2, z: int) -> Array[Node2D]:
	var by: Dictionary = {}
	for v in _fore():
		var one: Array = v
		var q: int = int(one[2]) * 8
		if float(one[3]) < box.position.y or float(one[3]) > box.end.y or _quads[q + 2] < box.position.x or _quads[q] > box.end.x:
			continue
		var e: Dictionary = one[0]
		var p: Dictionary = (one[1] as Dictionary).duplicate()
		var own: PackedFloat64Array = _quads.slice(q, q + 8)
		p["own"] = own
		p["at"] = 0
		p["n"] = 1
		var page: String = str(e["page"])
		if not by.has(page):
			by[page] = {"sprite": "", "page": page, "flags": e.get("flags", 0), "parts": []}
		(by[page]["parts"] as Array).append(p)
	var out: Array[Node2D] = []
	for page in by:
		var m: MeshInstance2D = _part(by[page], z)
		add_child(m)
		out.append(m)
	return out

# 발판을 모두 한 번 더 그려 z 에 놓는다. 발판 뒤에 떠 있어야 하는 큰 몸(SENTINEL)을 이보다 낮은 z 에 두면, 몸은 발판 뒤로 지나가고 요원은 발판 위에
# 선다. 앞으로 나온 발판이 없는 방이면 거짓을 돌려준다.
func decks_over(z: int) -> bool:
	return not _over(Rect2(-10000.0, -10000.0, 30000.0, 10000.0 + float(_rig.get("ground", 100000.0)) - 40.0), z).is_empty()

func _skin(page: String, flags: int) -> ShaderMaterial:
	if not _skins.has(page):
		var mat := ShaderMaterial.new()
		mat.shader = load(SHADER) as Shader
		mat.set_shader_parameter("body", _tex[page + "_n"])
		mat.set_shader_parameter("cloud_tex", load(CLOUD))
		_calm(mat)
		if _rig.has("slab"):
			var s: Array = _rig["slab"]
			mat.set_shader_parameter("slab", Vector3(float(s[0]), float(s[1]), float(s[2])))
		var glim: Array = _rig.get("glim", [])      # 물에 되비쳐 벽에 어른거리는 빛. [x, 수면, z, 번지는 거리, 빨강, 초록, 파랑]. 여덟째에 1 을 적으면 잔잔한 물의 그물 무늬가 된다
		if not glim.is_empty():
			var at := PackedVector4Array()
			var col := PackedVector4Array()
			for i in 4:
				var g: Array = glim[i] if i < glim.size() else [0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0]
				at.append(Vector4(float(g[0]), float(g[1]), float(g[2]), float(g[3])))
				col.append(Vector4(float(g[4]), float(g[5]), float(g[6]), float(g[7]) if g.size() > 7 else 0.0))
			mat.set_shader_parameter("glim", at)
			mat.set_shader_parameter("glim_col", col)
			mat.set_shader_parameter("glim_n", mini(4, glim.size()))
		var embers: Array = _rig.get("embers", [])      # 불이 꺼져도 옅게 남는 벽등. [유리의 x, y, 비추는 바닥의 높이, 바닥에 번진 빛의 반너비, 남는 정도]
		if not embers.is_empty():
			var spot := PackedVector4Array()
			var left := PackedFloat32Array()
			for v in embers:
				var e: Array = v
				spot.append(Vector4(float(e[0]), float(e[1]), float(e[2]), float(e[3])))
				left.append(float(e[4]))
			mat.set_shader_parameter("ember_at", spot)
			mat.set_shader_parameter("ember_on", left)
			mat.set_shader_parameter("ember_n", mini(4, embers.size()))
		if _rig.has("bulbs"):
			var b: Dictionary = _rig["bulbs"]
			mat.set_shader_parameter("bulb_x", PackedFloat32Array(b["x"]))
			mat.set_shader_parameter("bulb_n", (b["x"] as Array).size())
			mat.set_shader_parameter("bulb_how", Vector3(float(b["from"]), float(b["ramp"]), float(b["reach"])))
			var on := PackedFloat32Array()
			on.resize((b["x"] as Array).size())
			on.fill(bulb_rest())
			mat.set_shader_parameter("bulb_on", on)
		_skins[page] = mat
	var skin: ShaderMaterial = _skins[page]
	if flags & FLAG_FLOOR and not _floor.has(skin):
		_floor.append(skin)
	return skin

# 배경을 가라앉히는 그림과 세기를 단다. 그림은 tools/bake/calm.py 가 방 파일에 넣어 둔다.
func _calm(mat: ShaderMaterial) -> void:
	if not _tex.has("calm") or not _plan.has("calm"):
		return
	var how: Dictionary = _plan["calm"]
	var box := PackedVector4Array()
	for v in how["box"]:
		var b: Array = v
		box.append(Vector4(float(b[0]), float(b[1]), 1.0 / float(b[2]), 1.0 / float(b[3])))
	var cut: Array = how["cut"]
	var mean: Texture2D = _tex["calm"]
	mat.set_shader_parameter("calm_tex", mean)
	mat.set_shader_parameter("calm_row", 0.125 if mean.get_height() > mean.get_width() else 0.25)
	mat.set_shader_parameter("calm_box", box)
	mat.set_shader_parameter("calm_cut", Vector3(float(cut[0]), float(cut[1]), float(cut[2])))
	var soft: Array = how.get("soft", [0.0, 0.0, 0.0])
	mat.set_shader_parameter("calm_soft", Vector3(float(soft[0]), float(soft[1]), float(soft[2])))
	mat.set_shader_parameter("calm", calm())

# 바닥의 앞 모서리가 요원의 줄에서 나와 있는 깊이. 구운 방이 아니면 0 이다. VEIL 이 어두운 방의 바닥에 긋는 줄이 이 모서리를 따른다.
# 바닥보다 덜 나와 있는 것(넘어 다니는 장애물, 엄폐물, 줄에 매단 발판)은 몸에 set_back 으로 그 차이를 적어 둔다(StageDark._tops).
static func brink() -> float:
	return float((live._rig["slab"] as Array)[2]) if live != null and live._rig.has("slab") else 0.0

# 배경을 얼마나 가라앉힐지. 설정의 또렷함이 100% 면 1, 150% 면 0(구운 그대로), 50% 면 2 다. 시험할 때는 EOY_CALM 으로 바꿔 본다.
static func calm() -> float:
	var forced: String = OS.get_environment("EOY_CALM")
	return forced.to_float() if forced != "" else clampf(3.0 - 2.0 * GameState.backdrop, 0.0, 2.0)

# 설정을 바꾸면 지금 있는 방에 바로 입힌다.
static func retune() -> void:
	if live == null or not live._plan.has("calm"):
		return
	for page in live._skins:
		(live._skins[page] as ShaderMaterial).set_shader_parameter("calm", calm())

# 네모는 [x0, y0, x1, y1, u, v, 시차, 시차]이고 u 와 v 는 판 위의 화소 자리다. a 가 1 이면 시차 둘은 위와 아래, 아니면 왼쪽과 오른쪽의 것이다.
# 셰이더는 꼭짓점을 (눈 - 노드의 자리) × 시차만큼 민다. 그림을 구운 눈자리(r)와 움직이는 것의 원점(at)은 여기서 미리 빼 둔다.
func _mesh(e: Dictionary) -> ArrayMesh:
	var page: Array = (_plan["pages"] as Dictionary)[str(e["page"])]
	var unit := Vector2(1.0 / float(page[0]), 1.0 / float(page[1]))
	var o: Array = (_plan["spots"] as Dictionary).get(str(e["sprite"]), [0.0, 0.0])
	var at := Vector2(float(o[0]), float(o[1]))
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var idx := PackedInt32Array()
	var flags: int = 0
	for v in e["parts"]:
		var p: Dictionary = v
		var r := Vector2(float(p["r"][0]), float(p["r"][1]))
		var see: Array = p["see"]
		var nx: float = float(see[0])
		var ny: float = float(see[1])
		var c: float = float(see[2]) + nx * at.x + ny * at.y
		var f: int = int(p["f"])
		var k: float = float(p["k"])
		var gain: float = float(p["g"])
		var tall: bool = int(p["a"]) == 1
		flags |= f
		var from: PackedFloat64Array = p.get("own", _quads)
		for w in int(p["n"]):
			var q: int = (int(p["at"]) + w) * 8
			var u0: float = from[q + 4] * unit.x
			var v0: float = from[q + 5] * unit.y
			var u1: float = (from[q + 4] + (from[q + 2] - from[q]) * k) * unit.x
			var v1: float = (from[q + 5] + (from[q + 3] - from[q + 1]) * k) * unit.y
			# 비스듬히 볼 때 여러 번 읽어도 되는 범위. 조각 둘레에 담아 둔 여백의 반까지다
			var lo: float = (v0 - 2.0 * unit.y) if tall else (u0 - 2.0 * unit.x)
			var hi: float = (v1 + 2.0 * unit.y) if tall else (u1 + 2.0 * unit.x)
			var n: int = pts.size()
			for i in 4:
				var right: bool = i == 1 or i == 2
				var low: bool = i >= 2
				var par: float = from[q + 7] if (low if tall else right) else from[q + 6]
				var t := Vector2(from[q + 2] if right else from[q], from[q + 3] if low else from[q + 1])
				pts.append(t - r * par - at * (1.0 - par))
				uvs.append(Vector2(u1 if right else u0, v1 if low else v0))
				c0.append_array([par, nx, ny, c])
				c1.append_array([float(f), lo, hi, gain])
			idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	e["flags"] = flags
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	arr[Mesh.ARRAY_INDEX] = idx
	var how: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, how)
	return mesh

# ── 장치. DeviceArt 와 StageProps 가 부른다 ─────────────────

# 이동 발판. 방에 놓이는 차례대로 그림을 붙인다.
func mover(host: Node2D) -> Node2D:
	var names: Array = _rig.get("hosts", [])
	var n := Node2D.new()
	n.name = "BakedMover"
	for s in _slots.get(str(names[_hosts.size() % names.size()]), []):
		var z: int = int(s[1])
		var m: MeshInstance2D = _part(s[0], 0 if z == ON_HOST else z)
		m.z_as_relative = z == ON_HOST
		n.add_child(m)
	host.add_child(n)
	_hosts.append(host)
	return n

# 방에 놓지 않고 구워만 둔 그림 하나를 꺼낸다. 이름은 방 파일의 rig()["loose"] 에 적는다. 보스가 나올 때 화면을 덮었다가 갈라지는 덧문처럼 연출이 제자리에 놓는 것에 쓴다.
# 화면에 바로 얹는 것이므로 배경처럼 가라앉히지 않는다. 그 이름의 그림이 없는 방이면 null 이다.
func loose(who: String) -> Node2D:
	if not _loose.has(who):
		return null
	var n := Node2D.new()
	n.name = "Baked_%s" % who
	for v in _loose[who]:
		var m: MeshInstance2D = _part(v, 0)
		m.material = m.material.duplicate() as Material
		(m.material as ShaderMaterial).set_shader_parameter("calm", 0.0)
		n.add_child(m)
	return n

# 게임이 켜고 끄는 등. 방 파일의 rig()["bulbs"] 에 등의 자리가 있고, 등이 켜진 모습은 방에 한 벌 더 구워 두었다(tools/bake/Bake.gd 의 _again).
# on 은 왼쪽 등부터의 밝기(0~1)다. 그런 등이 없는 방이면 거짓을 돌려준다.
func bulbs(on: PackedFloat32Array) -> bool:
	if not _rig.has("bulbs"):
		return false
	for page in _skins:
		(_skins[page] as ShaderMaterial).set_shader_parameter("bulb_on", on)
	return true

# 아무도 켜거나 끄지 않았을 때의 밝기. 평소에 켜져 있다가 꺼지는 등(중계소의 송신탑)은 rig()["bulbs"] 의 rest 에 적는다.
func bulb_rest() -> float:
	return float((_rig.get("bulbs", {}) as Dictionary).get("rest", 0.0))

# 신호를 보내는 접시와 탑의 자리, 그 물결을 앞에서 가리는 건물들. 방 파일의 rig()["air"] 와 ["hides"] 가 적고 Interference 가 읽는다.
func antennas() -> Array:
	return [_rig.get("air", []), _rig.get("hides", [])]

# 벽에 걸린 감시 화면 가운데 구운 그림에서 켜져 있는 것들의 유리 [왼쪽, 위, 오른쪽, 아래]. 방 파일의 rig()["screens"] 가 적고 NightScreen 이 읽는다.
func screens() -> Array:
	return _rig.get("screens", [])

# ── 잠기는 문. 방 파일의 rig()["gates"] 에 [닫히는 데 걸리는 초, 열리는 데 걸리는 초, 등이 바뀌는 데 걸리는 초]를 적은 방에만 있다. 셋째는 적지 않으면 0.2 다 ──
# 적을 다 정리해야 나가는 싸움터의 셔터다. 판정은 없고 그림만 움직인다. 들어서면 등 뒤에서 내려와 붉은 등이 켜지고, 다 정리하면 초록 등이 켜지며 올라간다.
# 셔터는 rig()["moves"] 의 lift 가 움직이고, 등은 켜고 끄는 등(bulbs)으로 굽는다. 평소의 그림이 잠긴 때이고 켜진 그림이 풀린 때다
# (tools/bake/rooms/datacenter_0.gd).

const GATE_WAIT: float = 0.3           # 방이 보이고 나서 셔터가 내려오기 시작할 때까지

var _ajar: float = 0.0                 # 셔터가 올라간 정도(0~1)
var _free: float = 0.0                 # 등이 붉은빛에서 초록빛으로 넘어간 정도(0~1)
var _shown: float = 0.0                # 셰이더에 마지막으로 일러 준 그 정도
var _unbarred: bool = false

# 문을 잠그거나 푼다. 그런 문이 없는 방이면 거짓을 돌려준다.
func bolt(shut: bool) -> bool:
	if not _rig.has("gates"):
		return false
	_unbarred = not shut
	if shut:
		_ajar = 1.0 + GATE_WAIT / float((_rig["gates"] as Array)[0])
		_free = 1.0
	return true

func _swing(delta: float) -> void:
	var pace: Array = _rig["gates"]
	_ajar = move_toward(_ajar, 1.0 if _unbarred else 0.0, delta / float(pace[1] if _unbarred else pace[0]))
	_free = move_toward(_free, 1.0 if _unbarred or _ajar > 0.0 else 0.0, delta / (float(pace[2]) if pace.size() > 2 else 0.2))
	if _free == _shown:
		return
	_shown = _free
	var on := PackedFloat32Array()
	on.resize(((_rig["bulbs"] as Dictionary)["x"] as Array).size())
	on.fill(_free)
	bulbs(on)

# 셔터가 제자리에서 올라간 몫. 내려올 때는 점점 빨라지고 올라갈 때는 천천히 떠나 천천히 멎는다.
func _raised() -> float:
	var t: float = clampf(_ajar, 0.0, 1.0)
	return smoothstep(0.0, 1.0, t) if _unbarred else 1.0 - (1.0 - t) * (1.0 - t)

# 열차가 다니는 선로. 방 파일의 rig()["track"] 이 적고 TrainArt 가 읽는다. 선로가 없는 방이면 비어 있다.
func track() -> Dictionary:
	return _rig.get("track", {})

# 문과 대피 칸이 보통 방보다 더 물러나 있는 깊이(tools/bake/Devices.gd 의 recess). 열차가 그 앞을 지나가는 방에서만 0 이 아니다.
static func recess() -> float:
	return float(live._rig.get("recess", 0.0)) if live != null else 0.0

# 대피 칸(x 가운데, y 반너비)에 back 만큼 들어선 몸이 문틀 사이로 보이는 가로의 자리. 아직 문틀 앞이면 다 보인다.
# 9 와 30 은 칸을 두른 문틀의 앞면과 뒷면이 있는 깊이이다(tools/bake/Devices.gd 의 NICHE_FRONT 와 NICHE_REAR).
static func niche_gap(bay: Vector2, back: float, from: Vector2) -> Vector2:
	var wall: float = recess()
	return Depth.gap(bay.x - bay.y, bay.x + bay.y, 9.0 + wall, 30.0 + wall, from) if back > 9.0 + wall else Vector2(-1000000.0, 1000000.0)

# 바닥 위를 지나가는 열차의 그늘. span 은 차체의 왼쪽 끝과 오른쪽 끝이고, 둘이 같으면 그늘을 걷는다.
func under(span: Vector2) -> void:
	var t: Dictionary = track()
	if t.is_empty() or span == _shade:
		return
	_shade = span
	for m in _floor:
		m.set_shader_parameter("bulk", Vector4(span.x, span.y, float(t["z"]) - float(t["half"]), float(t["z"]) + float(t["half"])))

var _shade: Vector2 = Vector2.ZERO

# 봉에 매단 발판들. rig()["moves"] 에서 hang 과 rod 를 적은 것이 판이다.
func hangers() -> Array:
	return (_rig.get("moves", []) as Array).filter(func(m: Dictionary) -> bool: return m.has("rod"))

# 매단 발판을 a 라디안만큼 젖힌다. 봉은 걸린 자리를 축으로 돌고 판은 수평을 지키며 따라간다. z 가 0 이 아니면 그동안 그 z 에 그린다(열차의 지붕 위).
func hang(id: String, a: float, z: int = 0) -> void:
	_lean[id] = [a, z]

# 나가는 문은 벽과 함께 구웠다. 표지의 글자만 말에 따라 바뀌므로 여기서 쓴다.
func exit_sign(host: Node2D, bottom: float) -> void:
	var p := MeshPainter.new()
	var y: float = bottom - 181.0
	p.text(Vector2(-9.0, y - 9.4), Loc.t("출구"), 14.5, Color(0.10, 0.065, 0.02), 0.5, 0.0, 0.45)
	p.poly(PackedVector2Array([Vector2(14.0, y - 4.5), Vector2(28.0, y - 4.5), Vector2(21.0, y + 4.5)]), Color(0.10, 0.065, 0.02), 0.7)
	p.commit(host, 0, "ExitSign")

# ── 발밑 그림자 ────────────────────────────────────────────

# 요원과 적과 이동 발판이 바닥에서 얼마나 떠 있는지 바닥 그림에 넘긴다. 자리만 읽고 아무것도 바꾸지 않는다.
func _cast() -> void:
	var ground: float = float(_rig["ground"])
	var out: PackedVector4Array = PackedVector4Array()
	for g in ["player", "enemy", "moving_platform"]:
		for e in get_tree().get_nodes_in_group(str(g)):
			var n: Node2D = e as Node2D
			if n == null or out.size() >= SEATS or not n.is_visible_in_tree() or n.has_meta("forged"):
				continue                         # 남이 그려 넣은 거짓 윤곽(NightForged)에는 몸이 없으니 그림자도 없다
			var h: Vector2 = _half(n)
			var gap: float = ground - n.global_position.y - h.y
			if gap > -10.0 and gap < 180.0:
				var back: float = float(n.get("inward")) if g == "player" else 0.0        # 문 안이나 대피 칸에 들어간 만큼 그림자도 뒤에 진다
				var rig: Object = n.get("visual") as Object if g == "enemy" else null
				var aside: Variant = rig.get("aside") if rig != null else null            # 요원에게 길을 비킨 적의 그림자도 함께 물러난다
				var deep: float = -4.0 - back if back > 0.0 else 4.0 - (float(aside) if aside != null else 0.0)
				out.append(Vector4(n.global_position.x, maxf(gap, 0.0), h.x, 30.0 if g == "moving_platform" else deep))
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

# ── 차오르는 물의 윗면. 방 파일의 rig()["flood"] 가 적는다 ───────
# WaterLevel 은 물을 앞에서 자른 단면으로 그린다. 구운 방에는 깊이가 있으므로, 앞의 수면 선에서 뒷벽까지 물러나는 윗면을 인물의 뒤에 함께 그린다.
#   parts [[왼쪽, 오른쪽, 앞 z, 뒤 z], ...]   물이 퍼지는 자리. 앞 z 가 0 보다 뒤면 벽에 난 통로 속의 물이다
#   from  높이                               이 높이부터 물이 보인다. 걷는 바닥보다 낮은 물길이 그림에 있는 방만 적는다
#   stand [[왼쪽, 오른쪽, 위, 아래, 뒤 z, 앞 z], ...]   물속에 서서 뒤의 물을 가리는 덩어리. 윗면은 그림보다 앞에 그려지므로, 계단집이나 발판처럼
#         물 위로 솟는 것을 적지 않으면 그 뒤의 물이 앞면을 덮어 물에 잠긴 것처럼 보인다

const FLOOD_NEAR: Color = Color(0.170, 0.380, 0.350, 0.50)
const FLOOD_DEEP: Color = Color(0.050, 0.135, 0.135, 0.70)

func _pour() -> void:
	if not _rig.has("flood"):
		return
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var cut := PackedFloat32Array()
	var idx := PackedInt32Array()
	for v in (_rig["flood"] as Dictionary)["parts"]:
		var e: Array = v
		var across: int = maxi(1, int(ceil((float(e[1]) - float(e[0])) / 40.0)))
		var back: Array = e[3] if e[3] is Array else [e[3], e[3]]      # 뒤 끝이 굽은 자리는 왼쪽 끝부터 같은 간격으로 잰 z 를 배열로 적는다
		var rows: int = maxi(1, int(ceil((float(e[2]) - float(back.min())) / 60.0)))
		var first: int = pts.size()
		for j in rows + 1:
			for i in across + 1:
				var t: float = float(i) / float(across)
				var c: int = mini(int(t * float(back.size() - 1)), back.size() - 2)
				var far: float = lerpf(float(back[c]), float(back[c + 1]), t * float(back.size() - 1) - float(c))
				var at := Vector2(lerpf(float(e[0]), float(e[1]), t), lerpf(float(e[2]), far, float(j) / float(rows)))
				pts.append(Vector2(at.x, 0.0))
				uvs.append(at)
				cols.append(FLOOD_NEAR.lerp(FLOOD_DEEP, smoothstep(0.0, 330.0, -at.y)))
				cut.append_array([float(e[0]), float(e[1]), float(e[2]), 0.0])
				if i < across and j < rows:
					var o: int = first + j * (across + 1) + i
					idx.append_array([o, o + 1, o + across + 1, o + 1, o + across + 2, o + across + 1])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_CUSTOM0] = cut
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mat := ShaderMaterial.new()
	mat.shader = load(FLOOD) as Shader
	mat.set_shader_parameter("cloud_tex", load(CLOUD))
	_flood = MeshInstance2D.new()
	_flood.name = "BakedFlood"
	_flood.mesh = mesh
	_flood.material = mat
	_flood.z_index = -1
	_flood.visible = false
	_flood.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_flood)
	RenderingServer.canvas_item_set_custom_rect(_flood.get_canvas_item(), true, HUGE)

func _rise() -> void:
	var w: WaterLevel = get_tree().get_first_node_in_group("water_level") as WaterLevel
	_flood.visible = w != null and w.surface_y < w.ground_y - 2.0
	if _flood.visible:
		var mat: ShaderMaterial = _flood.material
		mat.set_shader_parameter("level", w.surface_y)
		mat.set_shader_parameter("beat", w.wave_time())
		_stand(mat, w.surface_y)
	var top: float = w.surface_y if _flood.visible else 1000000.0
	if top != _brim:      # 떨어지는 물이 차오른 수면에서 끝나게 한다
		_brim = top
		for m in _skins.values():
			(m as ShaderMaterial).set_shader_parameter("flood", top)

# 이 높이의 물을 가릴 수 있는 덩어리만 골라 넘긴다. 물의 먼 끝은 화면에서 수면보다 많아야 150px 위에 보인다.
func _stand(mat: ShaderMaterial, level: float) -> void:
	var at := PackedVector4Array()
	var deep := PackedVector2Array()
	for v in (_rig["flood"] as Dictionary).get("stand", []):
		var b: Array = v
		if at.size() < 6 and float(b[2]) < level and float(b[3]) > level - 170.0:
			at.append(Vector4(float(b[0]), float(b[1]), float(b[2]), float(b[3])))
			deep.append(Vector2(float(b[4]), float(b[5])))
	mat.set_shader_parameter("stand_n", at.size())
	at.resize(6)
	deep.resize(6)
	mat.set_shader_parameter("stand", at)
	mat.set_shader_parameter("stand_z", deep)

# 물이 보이기 시작하는 높이. 적지 않은 방은 걷는 바닥부터 보인다.
func flood_from(ground: float) -> float:
	return float((_rig.get("flood", {}) as Dictionary).get("from", ground))

# ── 움직이는 붙박이. 방 파일의 rig()["moves"] 가 적는다 ───────
# sprite 그림 이름, at 제자리. 나머지는 있는 것만 쓴다.
#   sway [x, y, 초]   제자리를 가운데 두고 천천히 오간다
#   spin 라디안        제자리에서 1초에 이만큼 돈다. 송풍기의 날개가 그렇다
#   host, rest        몇 번째 이동 발판을 따르는가와 그 발판의 기준 높이. 발판이 기준에서 내려간 거리를 d 라 하면
#   y                 d 에 이 값을 곱한 만큼 아래로 간다. 평형추는 -1 이다
#   turn              d 에 이 값을 곱한 각도(라디안)만큼 돈다
#   long [길이, 곱]    길이가 (길이 + d × 곱)이 되도록 늘인다. 그림은 위 끝이 원점이고 길이가 100 이어야 한다
#   lift [x, y]       잠긴 문이 풀리면(bolt) 제자리에서 이만큼 옮겨 간다
#   hang 이름          봉에 매단 발판의 한 조각이다. 평소에는 가만히 있고 hang() 이 젖힌다. 판에는 봉의 길이(rod)와 반 폭(half)을 함께 적는다

func _process(delta: float) -> void:
	_age += delta
	if not _floor.is_empty():
		_cast()
	if _flood != null:
		_rise()
	if _rig.has("gates"):
		_swing(delta)
	for v in _moves:
		var n: Node2D = v[0]
		var m: Dictionary = v[1]
		var at: Array = m["at"]
		var to := Vector2(float(at[0]), float(at[1]))
		if m.has("sway"):
			var s: Array = m["sway"]
			to += Vector2(float(s[0]), float(s[1])) * sin(_age * TAU / float(s[2]))
		if m.has("spin"):
			n.rotation = fposmod(_age * float(m["spin"]), TAU)
		if m.has("lift"):
			to += Vector2(float(m["lift"][0]), float(m["lift"][1])) * _raised()
		if m.has("hang"):
			var lean: Array = _lean.get(m["hang"], [0.0, 0])
			var a: float = lean[0]
			if m.has("rod"):
				to += Vector2(sin(a), cos(a) - 1.0) * float(m["rod"])
			else:
				n.rotation = -a
			if not n.has_meta("z"):
				n.set_meta("z", n.z_index)
			n.z_index = int(lean[1]) if int(lean[1]) != 0 else int(n.get_meta("z"))
		if m.has("host"):
			var i: int = int(m["host"])
			if i >= _hosts.size() or not is_instance_valid(_hosts[i]):
				continue
			var d: float = _hosts[i].position.y - float(m["rest"])
			to.y += d * float(m.get("y", 0.0))
			n.rotation = d * float(m.get("turn", 0.0))
			if m.has("long"):
				n.scale.y = maxf(0.001, (float(m["long"][0]) + d * float(m["long"][1])) * 0.01)
		n.position = to
