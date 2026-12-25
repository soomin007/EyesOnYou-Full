class_name OldVeil
extends Node2D

# 버려진 옛 VEIL 하나. 두건을 쓴 머리와 거기서 뜯겨 늘어진 천, 천장으로 이어진 타래까지다.
# 최종 보스의 몸(OldVeilRig)과 대화의 얼굴(OldVeilFace)이 함께 쓴다. 지금의 VEIL(VeilFace)과 같은 형태에서 3D 로 구웠다(tools/bake/hood.py).
# 대화의 얼굴은 방의 그림과 따로 게임에 늘 들어 있다(BUST). 천과 타래까지 한 장이라 띠가 없다. 방의 그림이 늦으면 보스도 이것을 빌려 입는다.
# 속의 어둠과 두 눈과 고리는 셰이더(old_veil.gdshader)가 그리고, 늘어진 천은 곧게 구운 조각을 띠로 삼아 휜다(old_veil_rag.gdshader).
# 쓰는 쪽은 아래의 값들만 고치고 wear_look() 을 부른다. 메시는 벌마다 하나를 만들어 나눠 쓴다.

const LOOK: Shader = preload("res://assets/shaders/old_veil.gdshader")
const RAG: Shader = preload("res://assets/shaders/old_veil_rag.gdshader")
const BUST: String = "res://assets/portraits/old_veil.webp"                                                        # hood.py face 가 굽는다
const BUST_PLAN: Dictionary = {"rows": 1, "tall": 1.0, "box": [-126.0, -165.0, 252.0, 318.0]}
const SKULL: float = 60.0                                   # 머리의 반지름(px)
const EYE: Vector4 = Vector4(17.0, -5.0, 9.4, 19.5)         # 눈의 자리와 반너비, 반높이. VeilFace 의 눈보다 조금 크고 세로로 길다
const COLS: int = 20
const ROWS: int = 24
const LONG: Array[float] = [0.86, 1.0, 1.16]                # 해질수록 늘어진 천이 길다

# 천 조각의 번호. HoodScene.gd 의 RAGS 와 같다
const MANTLE: int = 0                                       # 목에서 흘러내리는 넓은 천 한 장
const SLIP: int = 1                                         # 비스듬히 뜯긴 조각
const STRAP: int = 2                                        # 좁고 긴 띠
const ROPE: int = 3                                         # 꼬인 타래
const YARN: int = 4                                         # 올 한 가닥
const POOL: int = 5                                         # 바닥에 닿아 양옆으로 퍼진 자락. 표의 길이는 위의 천이 내려오는 길이다. 그만큼 내려와도 바닥에 닿지 않으면 그리지 않는다
# 아래 표들의 한 줄은 [조각, 뒤집는가, 뿌리 x, 뿌리 y, 길이, 벌어지는 몫, 너비 배율, 밝기, 끝에 맺힌 빛, 몇째 벌부터]다
# 머리 뒤로 늘어진 천. 한쪽은 길게 끌리고 한쪽은 짧게 뜯겼다
const HANG: Array[Array] = [
	[YARN, 0, -52.0, 30.0, 330.0, -0.16, 1.0, 0.60, 0.9, 1],
	[STRAP, 0, 62.0, 20.0, 300.0, 0.10, 1.10, 0.50, 0.0, 1],
	[MANTLE, 0, -4.0, 6.0, 324.0, 0.0, 0.98, 0.56, 0.0, 0],
	[YARN, 1, 36.0, 40.0, 296.0, 0.07, 1.0, 0.66, 0.8, 0],
	[STRAP, 1, -64.0, 18.0, 352.0, -0.13, 1.15, 0.62, 0.0, 2],
	[YARN, 0, 70.0, 30.0, 262.0, 0.20, 1.0, 0.60, 0.7, 2],
	[POOL, 0, -4.0, 0.0, 250.0, 0.0, 1.0, 0.66, 0.0, 0],
]
# 목에서부터 두건 앞을 덮고 내려오는 천
const FORE: Array[Array] = [
	[MANTLE, 1, 2.0, 50.0, 232.0, 0.0, 1.00, 0.98, 0.0, 0],
	[SLIP, 0, -34.0, 64.0, 236.0, -0.06, 0.95, 0.92, 0.0, 1],
	[YARN, 0, 16.0, 66.0, 238.0, 0.03, 1.0, 0.84, 0.8, 0],
	[YARN, 1, -14.0, 66.0, 282.0, -0.05, 1.0, 0.84, 0.0, 1],
	[POOL, 1, 2.0, 0.0, 66.0, 0.0, 0.62, 0.86, 0.0, 0],
]
# 천장으로 오르는 타래. 벌어지는 몫은 위로 갈수록 옆으로 가는 만큼이고, 길이는 쓰지 않는다
const RISE: Array[Array] = [
	[ROPE, 0, -25.0, -92.0, 1.0, -0.62, 0.80, 0.62, 0.0, 0],
	[ROPE, 0, -13.0, -94.0, 1.0, -0.16, 0.62, 0.52, 0.0, 0],
	[ROPE, 0, 17.0, -96.0, 1.0, 0.34, 0.86, 0.66, 0.0, 0],
	[ROPE, 0, 26.0, -96.0, 1.0, 0.80, 0.64, 0.52, 0.0, 0],
	[STRAP, 0, 3.0, -88.0, 1.0, 0.08, 0.70, 0.40, 0.0, 0],
	[YARN, 0, -22.0, -90.0, 1.0, -0.95, 1.0, 0.50, 0.0, 0],
	[YARN, 0, -8.0, -90.0, 1.0, 0.30, 1.0, 0.45, 0.0, 1],
	[YARN, 0, 10.0, -90.0, 1.0, -0.34, 1.0, 0.50, 0.0, 0],
	[YARN, 0, 22.0, -92.0, 1.0, 1.10, 1.0, 0.50, 0.0, 1],
	[YARN, 0, -30.0, -84.0, 1.0, -1.25, 1.0, 0.45, 0.0, 2],
]
# 방에 걸린 꺼진 두건의 것. 살아 있는 것보다 천이 적고 짧아 뒤로 물러난다. 순서는 뒤에서 앞이고, 머리는 HUSK_HEAD 번째 다음에 온다
const HUSK: Array[Array] = [
	[ROPE, 0, -20.0, -92.0, 1.0, -0.34, 0.66, 0.70, 0.0, 0],
	[ROPE, 0, 20.0, -96.0, 1.0, 0.46, 0.58, 0.62, 0.0, 0],
	[YARN, 0, 4.0, -90.0, 1.0, -0.20, 1.0, 0.60, 0.0, 0],
	[MANTLE, 0, -4.0, 6.0, 262.0, 0.0, 0.84, 0.62, 0.0, 0],
	[YARN, 1, 30.0, 40.0, 214.0, 0.05, 1.0, 0.80, 0.0, 0],
	[POOL, 0, -4.0, 0.0, 170.0, 0.0, 0.86, 0.74, 0.0, 0],
]
const HUSK_FORE: Array[Array] = [
	[MANTLE, 1, 2.0, 50.0, 172.0, 0.0, 0.88, 0.94, 0.0, 0],
	[POOL, 1, 2.0, 0.0, 66.0, 0.0, 0.58, 0.90, 0.0, 0],
]

var gaze: Vector2 = Vector2.ZERO          # 눈이 향한 쪽(-1~1). 눈이 먼저 움직이고 고개가 뒤따른다
var head: Vector2 = Vector2.ZERO
var roll: float = 0.0
var breath: float = 0.0
var cloth: float = 0.6                    # 천에 닿는 방의 빛
var burn: float = 1.0                     # 타는 눈의 밝기
var ember: float = 0.35                   # 꺼져 가는 눈의 밝기
var lid: float = 0.0                      # 감은 정도(0~1)
var squint: float = 0.0                   # 겨눌 때 가늘어지는 정도(0~1)
var wince: float = 0.0                    # 맞아서 찡그린 정도(0~1)
var ring: float = 0.0                     # 얼굴 가장자리의 고리. 켜져 있으면 실물이라 맞는다
var picture: float = 0.0                  # 그려 낸 그림일 뿐인 정도. 가로줄로 성기고 뒤가 비친다
var tear: float = 0.0                     # 가로로 찢긴 정도
var fade: float = 1.0
var clock: float = 0.0
var pull: Vector4 = Vector4.ZERO          # 늘어진 천이 늦게 끌려오는 거리. 가운데와 끝
var wave: Vector4 = Vector4.ZERO          # 얼굴의 단에서 밀려 나가는 빛. 가운데(월드), 반지름, 세기
var pulse: float = 0.0                    # 타래를 타고 가는 빛의 자리(머리에서 올라간 px). 0 이면 없다

static var _heads: Dictionary = {}
static var _cloths: Dictionary = {}
var _plan: Dictionary = {}
var _hood: MeshInstance2D = null
var _rags: MeshInstance2D = null
var _fore: MeshInstance2D = null
var _h: ShaderMaterial = null
var _r: ShaderMaterial = null

# tex 와 plan 은 hood.py 가 묶은 그림과 자리표다. key 는 자리표마다 다른 이름이고, 메시를 나눠 쓰는 데 쓴다.
static func make(tex: Texture2D, plan: Dictionary, key: String) -> OldVeil:
	var o := OldVeil.new()
	o._plan = plan
	o.set_meta("key", key)
	o._h = _skin(LOOK, tex)
	var b: Array = plan["box"]
	o._h.set_shader_parameter("box", Vector4(float(b[0]), float(b[1]), float(b[2]), float(b[3])))
	o._hood = MeshInstance2D.new()
	o._hood.mesh = _head(plan, key)
	o._hood.material = o._h
	if plan.has("rags"):
		o._r = _skin(RAG, tex)
		o._rags = o._cloth(Rect2(-420.0, -1400.0, 840.0, 1900.0))
	o.add_child(o._hood)
	if plan.has("rags"):
		o._fore = o._cloth(Rect2(-420.0, -100.0, 840.0, 600.0))
	o.dress(0)
	return o

# 대화의 얼굴로 만든다. room 이면 방의 그림이 없을 때 보스가 빌려 입는 것이라 고리를 셰이더가 그린다
static func bust(room: bool) -> OldVeil:
	var o: OldVeil = make(load(BUST) as Texture2D, BUST_PLAN, "bust")
	o._h.set_shader_parameter("hoop" if room else "alone", 1.0)
	return o

func _cloth(all: Rect2) -> MeshInstance2D:
	var m := MeshInstance2D.new()
	m.material = _r
	add_child(m)
	RenderingServer.canvas_item_set_custom_rect(m.get_canvas_item(), true, all)
	return m

static func _skin(shader: Shader, tex: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("sheet", tex)
	return m

# 몇째 벌인가(0, 1, 2). 뒤로 갈수록 해졌다
func dress(worn: int) -> void:
	var n: int = int(_plan["rows"])
	var tall: float = float(_plan["tall"])
	_h.set_shader_parameter("row", Vector2(tall * float(clampi(worn, 0, n - 1)), tall))
	if _r == null:
		return
	_rags.mesh = rags(_plan, str(get_meta("key")), worn, 0)
	_fore.mesh = rags(_plan, str(get_meta("key")), worn, 1)

# 발판과 바닥 뒤로 숨는다. decks 는 월드의 (왼쪽, 위, 오른쪽, 아래)다
func behind(decks: PackedVector4Array, ground: float, roof: float) -> void:
	_h.set_shader_parameter("decks", decks)
	_h.set_shader_parameter("deck_n", decks.size())
	if _r == null:
		return
	_r.set_shader_parameter("decks", decks)
	_r.set_shader_parameter("deck_n", decks.size())
	_r.set_shader_parameter("ground", ground)
	_r.set_shader_parameter("roof", roof)

# 이보다 위(머리에서 잰 px)는 그리지 않는다
func above(y: float) -> void:
	_h.set_shader_parameter("brow", y)

func wear_look() -> void:
	var yaw: float = head.x * 0.24
	var pitch: float = head.y * 0.11
	_h.set_shader_parameter("pose", Vector4(yaw, pitch, roll, breath))
	_h.set_shader_parameter("pull", Vector2(pull.x, pull.y) * 0.22)
	var look := Vector2(gaze.x * 12.0 - head.x * 1.5, gaze.y * 5.0 - head.y * 1.0)
	var up: float = 1.0 - clampf(lid, 0.0, 1.0)
	var tight: float = clampf(1.0 - 0.50 * squint - 0.42 * wince, 0.1, 1.0)
	_h.set_shader_parameter("at0", Vector4(-EYE.x + look.x, EYE.y + look.y, EYE.z * (1.0 + 0.10 * wince), EYE.w * up * tight))
	_h.set_shader_parameter("at1", Vector4(EYE.x + 4.0 + look.x * 0.7, EYE.y + 5.0 + look.y * 0.8, EYE.z * 0.95, EYE.w * 0.66 * up * (1.0 - 0.3 * wince)))
	_h.set_shader_parameter("lid0", Vector4(0.08 + 0.20 * squint + 0.10 * wince, 0.20 + 0.20 * squint + 0.20 * wince, burn, 1.0 - 0.75 * squint))
	_h.set_shader_parameter("lid1", Vector4(0.40 + 0.10 * squint, -0.12, ember, -4.5))
	var sway: float = 0.94 + 0.04 * sin(clock * 1.9) + 0.02 * sin(clock * 4.3)
	var live: float = burn * up * sway
	_h.set_shader_parameter("lit", Vector4(cloth, live, ring, picture))
	_h.set_shader_parameter("how", Vector3(tear, fade, clock))
	_h.set_shader_parameter("wave", wave)
	if _r == null:
		return
	_r.set_shader_parameter("turn", Vector3(roll, -46.0 * sin(yaw), -46.0 * sin(pitch)))
	_r.set_shader_parameter("wave", wave)
	_r.set_shader_parameter("pull", pull)
	_r.set_shader_parameter("lit", Vector4(cloth, live * 0.24, picture, fade))
	_r.set_shader_parameter("show", Vector4(1.0, 0.0, clock, pulse))

# ── 메시 ──────────────────────────────────────────────────

# 앞면의 깊이. 고개를 돌릴 때 앞으로 나온 얼굴이 더 많이 움직인다
static func _depth(x: float, y: float) -> float:
	var t: PackedFloat32Array = VeilFace.ROWS
	var n: int = VeilFace.STEP
	var rows: int = floori(t.size() / float(n))
	var j: int = 0
	while j < rows - 2 and t[(j + 1) * n + 1] < y:
		j += 1
	var k: float = clampf(inverse_lerp(t[j * n + 1], t[(j + 1) * n + 1], y), 0.0, 1.0)
	var rx: float = maxf(lerpf(t[j * n + 2], t[(j + 1) * n + 2], k), 0.05)
	var rz: float = lerpf(t[j * n + 3], t[(j + 1) * n + 3], k)
	var at_: float = lerpf(t[j * n + 4], t[(j + 1) * n + 4], k)
	return rz * sqrt(maxf(1.0 - pow(x / rx, 2.0), 0.0)) + at_ + 0.20 * exp(-pow(x / 0.8, 2.0)) * maxf(0.0, 1.0 - pow((y + 0.10) / 1.05, 2.0))

static func _head(plan: Dictionary, key: String) -> ArrayMesh:
	if _heads.has(key):
		return _heads[key]
	var b: Array = plan["box"]
	var from := Vector2(float(b[0]), float(b[1]))
	var size := Vector2(float(b[2]), float(b[3]))
	var v := PackedVector2Array()
	var c := PackedFloat32Array()
	var idx := PackedInt32Array()
	for j in ROWS + 1:
		for i in COLS + 1:
			var p: Vector2 = from + size * Vector2(float(i) / float(COLS), float(j) / float(ROWS))
			v.append(p)
			# 한 장에 담긴 타래는 천장에 걸려 있어 고개를 돌려도 위쪽이 옮겨 가지 않는다
			c.append_array([lerpf(_depth(p.x / SKULL, p.y / SKULL) * SKULL, 52.0, smoothstep(-92.0, -150.0, p.y)), smoothstep(46.0, 96.0, p.y), 0.0, 0.0])
	for j in ROWS:
		for i in COLS:
			var q: int = j * (COLS + 1) + i
			idx.append_array([q, q + 1, q + COLS + 1, q + 1, q + COLS + 2, q + COLS + 1])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_CUSTOM0] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_heads[key] = m
	return m

# 두건 하나에 딸린 천. part 0 은 머리 뒤의 것(타래와 늘어진 천), 1 은 머리 앞에 걸친 것, 2 는 꺼진 두건 하나를 머리까지 통째로 담은 것이다
static func rags(plan: Dictionary, key: String, worn: int, part: int) -> ArrayMesh:
	var name_: String = "%s:%d:%d" % [key, worn, part]
	if _cloths.has(name_):
		return _cloths[name_]
	var w := Weaver.new(plan)
	match part:
		0:
			_weave(w, RISE, worn, 1, 0)
			_weave(w, HANG, worn, 0, 40)
		1:
			_weave(w, FORE, worn, 3, 80)
		2:
			_weave(w, HUSK.slice(0, 3), 0, 1, 0)
			_weave(w, HUSK.slice(3), 0, 0, 40)
			w.head(worn)
			_weave(w, HUSK_FORE, 0, 3, 80)
	_cloths[name_] = w.done()
	return _cloths[name_]

static func _weave(w: Weaver, list: Array[Array], worn: int, kind: int, from: int) -> void:
	for i in list.size():
		var e: Array = list[i]
		if int(e[0]) == POOL:
			w.pool(int(e[1]) == 1, float(e[2]), float(e[4]) * LONG[worn], float(e[6]), float(e[7]))
		elif int(e[9]) <= worn:
			w.band(int(e[0]), int(e[1]) == 1, Vector2(float(e[2]), float(e[3])), float(e[4]) * (LONG[worn] if kind != 1 else 1.0), float(e[5]), float(e[6]), float(e[7]), _own(i + from), kind, float(e[8]), 0, 14)

static func _own(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + 4.1) * 43758.5453, 1.0)

# 띠를 모아 메시 한 장으로 만든다. 꼭짓점의 뜻은 old_veil_rag.gdshader 의 머리말에 있다
class Weaver:
	var plan: Dictionary = {}
	var _v: PackedVector2Array = PackedVector2Array()
	var _uv: PackedVector2Array = PackedVector2Array()
	var _c0: PackedFloat32Array = PackedFloat32Array()
	var _c1: PackedFloat32Array = PackedFloat32Array()
	var _col: PackedColorArray = PackedColorArray()
	var _idx: PackedInt32Array = PackedInt32Array()

	func _init(from: Dictionary) -> void:
		plan = from

	func band(piece: int, flip: bool, root: Vector2, long: float, splay: float, wide: float, tone: float, own: float, kind: int, bead: float, chapter: int, rows: int) -> void:
		var s: Array = (plan["rags"] as Array)[piece]
		var box: Array = [s[2], s[1], s[0], s[3]] if flip else [s[0], s[1], s[2], s[3]]
		var half: float = float(s[4]) * wide
		var tile: float = floorf(float(s[5]) * wide) + minf(own, 0.99)
		if piece != MANTLE:
			_strip(box, root, Vector2.ZERO, long, half, splay, tone, tile, kind, bead, chapter, rows, -1.0, 2)
			return
		# 넓은 천은 가운데에서 반으로 나눈다. 바닥에 닿으면 반은 왼쪽으로, 반은 오른쪽으로 눕는다
		_strip([box[2], box[1], box[0], box[3]], root, Vector2.ZERO, long, -half, splay, tone, tile, kind, bead, chapter, rows, 0.0, 5)
		_strip(box, root, Vector2.ZERO, long, half, splay, tone, tile, kind, bead, chapter, rows, 0.0, 5)

	func pool(flip: bool, x: float, reach: float, wide: float, tone: float) -> void:
		var s: Array = (plan["rags"] as Array)[POOL]
		var box: Array = [s[2], s[1], s[0], s[3]] if flip else [s[0], s[1], s[2], s[3]]
		_strip(box, Vector2(x, 0.0), Vector2.ZERO, float(s[5]) * wide, float(s[4]) * wide, reach, tone, 0.0, 4, 0.0, 0, 1, -1.0, 2)

	func head(worn: int) -> void:
		var b: Array = plan["box"]
		var tall: float = float(plan["tall"])
		var line: float = tall * float(mini(worn, int(plan["rows"]) - 1))
		_strip([0.0, line, 2.0 / 3.0, line + tall], Vector2(float(b[0]) + float(b[2]) * 0.5, float(b[1])), Vector2(0.0, float(b[3])), float(b[3]), float(b[2]) * 0.5, 0.0, 1.0, 0.0, 2, 0.0, 0, 1, -1.0, 2)

	# from 은 가로 자리가 시작하는 데(-1 이나 0)이고 끝은 늘 1 이다
	func _strip(seat: Array, root: Vector2, step: Vector2, long: float, half: float, splay: float, tone: float, own: float, kind: int, bead: float, chapter: int, rows: int, from: float, cols: int) -> void:
		var n: int = _v.size()
		for j in rows + 1:
			var k: float = float(j) / float(rows)
			for i in cols + 1:
				_v.append(root + step * k)
				_uv.append(Vector2(lerpf(from, 1.0, float(i) / float(cols)), k))
				_c0.append_array([float(seat[0]), float(seat[1]), float(seat[2]), float(seat[3])])
				_c1.append_array([long, half, splay, own])
				_col.append(Color(tone, float(kind) * 0.25, bead, float(chapter) * 0.25))
		for j in rows:
			for i in cols:
				var q: int = n + j * (cols + 1) + i
				_idx.append_array([q, q + 1, q + cols + 1, q + 1, q + cols + 2, q + cols + 1])

	func done() -> ArrayMesh:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _v
		arr[Mesh.ARRAY_TEX_UV] = _uv
		arr[Mesh.ARRAY_COLOR] = _col
		arr[Mesh.ARRAY_CUSTOM0] = _c0
		arr[Mesh.ARRAY_CUSTOM1] = _c1
		arr[Mesh.ARRAY_INDEX] = _idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
				(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		return m
