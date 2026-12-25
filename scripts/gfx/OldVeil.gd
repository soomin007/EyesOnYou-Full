class_name OldVeil
extends Node2D

# 버려진 옛 VEIL 하나. 두건을 쓴 머리와 거기서 뜯겨 늘어진 천, 천장으로 이어진 타래까지다.
# 최종 보스의 몸(OldVeilRig)과 대화의 얼굴(OldVeilFace)이 함께 쓴다. 지금의 VEIL(VeilFace)과 같은 형태에서 3D 로 구웠다(tools/bake/hood.py).
# 머리는 납작한 그림이 아니라 겉면의 삼각형이고, 펼쳐서 구운 빛을 입는다. 고개를 돌리면 천과 얼굴의 단과 속의 어둠과 두 눈이 한 물건으로 함께 돈다.
# 대화의 얼굴은 방의 그림과 따로 게임에 늘 들어 있다(BUST). 천과 타래까지 한 벌이라 띠가 없다. 방의 그림이 늦으면 보스도 이것을 빌려 입는다.
# 속의 어둠과 두 눈과 고리는 셰이더(old_veil.gdshader)가 그리고, 늘어진 천은 곧게 구운 조각을 띠로 삼아 휜다(old_veil_rag.gdshader).
# 쓰는 쪽은 아래의 값들만 고치고 wear_look() 을 부른다. 메시는 벌마다 하나를 만들어 나눠 쓴다.

const LOOK: Shader = preload("res://assets/shaders/old_veil.gdshader")
const RAG: Shader = preload("res://assets/shaders/old_veil_rag.gdshader")
const BUST: String = "res://assets/title/old_veil.room"     # hood.py face 가 묶는다. pck 에 든다
const SKULL: float = 60.0                                   # 머리의 반지름(px)
const EYE: Vector4 = Vector4(17.0, -5.0, 9.4, 19.5)         # 눈의 자리와 반너비, 반높이. VeilFace 의 눈보다 조금 크고 세로로 길다
const TURN: Vector2 = Vector2(0.58, 0.24)                   # head 가 1 일 때 고개를 돌리고 끄덕이는 각(라디안). 옆으로 33도다
const STRAY: Vector2 = Vector2(3.5, 2.0)                    # 눈이 얼굴의 제자리에서 벗어날 수 있는 거리(px)
const BANDS: int = 4                                        # 가로로 찢길 때 겹쳐 그리는 수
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

var gaze: Vector2 = Vector2.ZERO          # 눈이 향한 쪽(-1~1). 눈이 먼저 조금 움직이고 고개가 뒤따른다
var head: Vector2 = Vector2.ZERO          # 고개가 향한 쪽(-1~1)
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
static var _bust: Dictionary = {}
var _plan: Dictionary = {}
var _axis: Vector3 = Vector3(0.0, 0.0, 48.0)                # 얼굴의 한가운데
var _hold: float = 0.85                                     # 고개를 돌려도 얼굴의 한가운데가 제자리를 지키는 정도. 맞는 원이 거기에 있다
var _hood: MultiMeshInstance2D = null
var _rags: MeshInstance2D = null
var _fore: MeshInstance2D = null
var _h: ShaderMaterial = null
var _r: ShaderMaterial = null

# pages 와 plan 은 hood.py 가 묶은 그림과 자리표다. 그림 b 가 머리, a 가 늘어진 천이다. key 는 자리표마다 다른 이름이고, 메시를 나눠 쓰는 데 쓴다.
static func make(pages: Dictionary, plan: Dictionary, key: String) -> OldVeil:
	var o := OldVeil.new()
	o._plan = plan
	o.set_meta("key", key)
	o._h = _skin(LOOK, pages["b"] as Texture2D)
	o._hood = MultiMeshInstance2D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	mm.mesh = _head((plan["skins"] as Array)[0], key + ":0")
	mm.instance_count = BANDS
	for i in BANDS:
		mm.set_instance_transform_2d(i, Transform2D.IDENTITY)
		mm.set_instance_custom_data(i, Color((float(i) + 0.5) / float(BANDS) - 0.5, 0.0, 0.0, 0.0))
	mm.visible_instance_count = 1
	o._hood.multimesh = mm
	o._hood.material = o._h
	if plan.has("rags"):
		o._r = _skin(RAG, pages["a"] as Texture2D)
		o._rags = o._cloth(Rect2(-420.0, -1400.0, 840.0, 1900.0))
	o.add_child(o._hood)
	RenderingServer.canvas_item_set_custom_rect(o._hood.get_canvas_item(), true, Rect2(-150.0, -210.0, 300.0, 380.0))
	if plan.has("rags"):
		o._fore = o._cloth(Rect2(-420.0, -100.0, 840.0, 600.0))
	for i in (plan["skins"] as Array).size():      # 장이 바뀌는 순간에 멈칫하지 않게 벌을 미리 다 세워 둔다
		_head((plan["skins"] as Array)[i], "%s:%d" % [key, i])
	o.dress(0)
	return o

# 대화의 얼굴로 만든다. room 이면 방의 그림이 없을 때 보스가 빌려 입는 것이라 고리를 셰이더가 그린다
static func bust(room: bool) -> OldVeil:
	if _bust.is_empty():
		_bust = BakedSheet.read(BUST)
	var o: OldVeil = make(_bust["tex"], _bust["plan"], "bust")
	o._h.set_shader_parameter("hoop" if room else "alone", 1.0)
	if not room:
		o._hold = 0.5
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
	var suits: Array = _plan["skins"]
	var n: int = clampi(worn, 0, suits.size() - 1)
	var suit: Dictionary = suits[n]
	_hood.multimesh.mesh = _head(suit, "%s:%d" % [get_meta("key"), n])
	_axis = Vector3(float(suit["axis"][0]), float(suit["axis"][1]), float(suit["axis"][2]))
	_h.set_shader_parameter("dim", Vector2(float(suit["dim"][0]), float(suit["dim"][1])))
	_h.set_shader_parameter("axis", Vector4(_axis.x, _axis.y, _axis.z, _hold))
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

# 머리의 한 점이 화면의 어디에 오는가(머리의 한가운데에서 잰 px). old_veil.gdshader 가 하는 셈과 같다. 갸웃한 각은 빠져 있다
func seen(p: Vector3) -> Vector2:
	var a: Vector2 = Vector2(head.x * TURN.x, head.y * TURN.y)
	var slack: float = 1.0 - 0.60 * smoothstep(34.0, 112.0, p.y)
	var q: Vector3 = _turned(p, a * slack)
	var gone: Vector3 = (_turned(_axis, a) - _axis) * _hold
	q -= Vector3(gone.x, gone.y, 0.0)
	return Vector2(0.0, 45.0) + (Vector2(q.x, q.y) - Vector2(0.0, 45.0)) * 390.0 / (390.0 - q.z)

static func _turned(p: Vector3, a: Vector2) -> Vector3:
	var q := Vector3(cos(a.x) * p.x + sin(a.x) * p.z, p.y, cos(a.x) * p.z - sin(a.x) * p.x)
	return Vector3(q.x, cos(a.y) * q.y + sin(a.y) * q.z, cos(a.y) * q.z - sin(a.y) * q.y)

func wear_look() -> void:
	_h.set_shader_parameter("pose", Vector4(head.x * TURN.x, head.y * TURN.y, roll, breath))
	_h.set_shader_parameter("pull", Vector2(pull.x, pull.y) * 0.22)
	# 눈은 얼굴의 제자리에 붙어 고개와 함께 돈다. 고개보다 먼저 볼 때와 끝까지 볼 때에만 조금 벗어난다
	var look := Vector2(clampf((gaze.x - head.x) * 6.0 + gaze.x * 1.5, -STRAY.x, STRAY.x), clampf((gaze.y - head.y) * 3.0 + gaze.y * 1.2, -STRAY.y, STRAY.y))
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
	_hood.multimesh.visible_instance_count = BANDS if tear > 0.001 else 1
	if _r == null:
		return
	_r.set_shader_parameter("pose", Vector4(head.x * TURN.x, head.y * TURN.y, roll, breath))
	_r.set_shader_parameter("axis", Vector4(_axis.x, _axis.y, _axis.z, _hold))
	_r.set_shader_parameter("wave", wave)
	_r.set_shader_parameter("pull", pull)
	_r.set_shader_parameter("lit", Vector4(cloth, live * 0.24, picture, fade))
	_r.set_shader_parameter("show", Vector4(1.0, 0.0, clock, pulse))

# ── 메시 ──────────────────────────────────────────────────

# 벌 하나의 형태. suit 는 hood.py 가 적은 자리표의 한 칸이다. 그리는 차례는 속의 어둠, 속의 벽, 두 눈, 천, 고리의 번짐, 얼굴의 단, 흘러내린 올이다
static func _head(suit: Dictionary, key: String) -> ArrayMesh:
	if _heads.has(key):
		return _heads[key]
	_heads[key] = Hood.new(suit).done()
	return _heads[key]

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

# 구운 겉면의 점들을 풀어 메시 한 장으로 만든다. 꼭짓점의 뜻은 old_veil.gdshader 의 머리말에 있다
class Hood:
	const FINE: float = 32.0                                # 자리표의 자리는 이만큼 나눈 px 이다
	const DEEP: float = 43.0                                # 두 눈이 놓인 판의 깊이(px). 얼굴의 단보다 조금 속에 있다
	const BEND: float = 0.008                               # 판이 얼굴을 따라 휜 정도. 먼 쪽의 눈이 더 좁아 보인다
	enum { VOID, WALL, EYES, CLOTH, BRIM, YARN, GLOW }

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
		_glow(rim)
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

	# 고리가 켜질 때 단의 둘레로 번지는 빛
	func _glow(rim: int) -> void:
		var n: int = int(_suit["rim"])
		var mid := Vector3.ZERO
		for i in n:
			mid += _p[rim + i] / float(n)
		var from: int = _v.size()
		for i in n + 1:
			var q: Vector3 = _p[rim + i % n]
			var way := Vector3(q.x - mid.x, q.y - mid.y, 0.0).normalized()
			for off in [-24.0, 0.0, 24.0]:
				_put(q + way * float(off) + Vector3(0.0, 0.0, 4.0), Vector3.BACK, Vector2(1.0 - absf(float(off)) / 24.0, 0.0), float(off), 0.0, 0.0, GLOW)
			if i > 0:
				for k in 2:
					_quad(from + i * 3 - 3 + k, from + i * 3 - 2 + k, from + i * 3 + k, from + i * 3 + 1 + k)
