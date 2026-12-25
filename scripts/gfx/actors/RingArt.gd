class_name RingArt
extends Node2D

# 최종 보스의 머리 뒤에 걸린 배선 고리의 그림. FinalRing 의 자식으로 붙어, 그 자리와 기운 각과 깊이와 등의 밝기를 읽어 그리기만 한다.
# 그림은 tools/bake/Ring.gd 가 굽는다. 고리 한 장과 소켓마다 놓는 등과, 바닥에 부딪혀 갈라진 토막 둘이다.
# 깊이는 셰이더의 pose 로 넘기므로(device_baked.gdshader) 떨어지며 앞으로 나오는 동안에도 메시를 다시 짓지 않는다.

const PAGE: String = "ring"
const LAMP: float = 166.0                   # 소켓의 등이 놓인 둘레의 반지름
const FACE: float = 13.0                    # 고리 앞면의 깊이. 등은 이보다 앞에 있다
const HALF: float = 150.0                   # 토막이 놓인 둘레의 반지름
# 갈라진 토막. [조각, 좌우를 뒤집는가, 호의 가운데의 각(도), 날아가는 쪽, 도는 빠르기]
const BITS: Array[Array] = [
	["ring_bit_0", false, 228.0, Vector2(-210.0, -330.0), -2.6], ["ring_bit_0", true, 312.0, Vector2(230.0, -360.0), 2.9],
	["ring_bit_1", false, 43.0, Vector2(150.0, -190.0), 1.7], ["ring_bit_1", true, 137.0, Vector2(-170.0, -170.0), -1.5],
]

var ring: FinalRing = null
var _body: MeshInstance2D = null
var _lamps: MeshInstance2D = null
var _mat: ShaderMaterial = null
var _lamp_mat: ShaderMaterial = null
var _drawn := PackedFloat32Array()          # 등을 그린 때의 밝기와 깊이. 바뀌었을 때만 다시 짓는다
var _t: float = 0.0

static func able() -> bool:
	return BakedDevice.here(PAGE)

static func of(r: FinalRing) -> RingArt:
	var a := RingArt.new()
	a.ring = r
	a.name = "Art"
	a._build()
	return a

func _build() -> void:
	var b := BakedDevice.new()
	b.plane("ring", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, FACE)))
	_body = b.commit(self, 0, "Ring")
	_mat = _own(_body)
	_lamps = BakedDevice.blank(self, 0, "Lamps")

# 이 노드만 쓰는 재질. 깊이와 밝기를 따로 넘긴다
static func _own(n: MeshInstance2D) -> ShaderMaterial:
	var m: ShaderMaterial = n.material.duplicate() as ShaderMaterial
	n.material = m
	m.set_shader_parameter("back_light", Vector3(0.62, 0.74, 0.95) * 0.5)
	m.set_shader_parameter("glare", 0.3)
	RenderingServer.canvas_item_set_custom_rect(n.get_canvas_item(), true, Rect2(-300.0, -400.0, 600.0, 800.0))
	return m

func _ready() -> void:
	_process(0.0)                           # 화면이 바뀐 첫 장면은 _process 보다 먼저 그려진다

func _process(delta: float) -> void:
	_t += delta
	var far: float = clampf(ring.back / 200.0, 0.0, 1.0)
	var k: float = lerpf(1.0, 0.62, far)
	modulate = Color(k * lerpf(1.0, 0.93, far), k * lerpf(1.0, 0.97, far), k, 1.0)
	_mat.set_shader_parameter("pose", Vector4(0.0, 0.0, 0.0, -ring.back + 0.001))
	var seep: float = 1.25 + 0.20 * sin(_t * 1.9)
	if ring.falling():                                   # 케이블이 끊겨 새던 빛이 깜박이다 꺼진다
		seep = 1.4 if fmod(_t * 13.0, 1.0) > 0.62 else 0.12
	_mat.set_shader_parameter("live", CraneArm.VIOLET * seep)
	_light()

# 소켓의 등 열. 밝기는 FinalRing 이 정한다
func _light() -> void:
	var now := PackedFloat32Array()
	for i in 10:
		now.append_array([snappedf(ring.lit(i).x, 0.01), snappedf(ring.lit(i).y, 0.01)])
	now.append(snappedf(ring.back, 0.5))
	if now == _drawn:
		return
	_drawn = now
	var b := BakedDevice.new()
	for i in 10:
		var turn_: float = deg_to_rad(FinalRing.TURN[i % 5])
		var at := Vector2(cos(turn_) * (1.0 if i < 5 else -1.0), sin(turn_)) * LAMP
		var on: Vector2 = ring.lit(i)
		var much: float = clampf(on.x + on.y, 0.0, 1.0)
		var tone: Color = FinalWork.VIOLET.lerp(FinalWork.CYAN, on.y / maxf(on.x + on.y, 0.001))
		b.plane("ring_lamp", Transform3D(Basis.IDENTITY, Vector3(at.x, at.y, FACE + 5.0)), {"own": tone * (0.06 + 0.94 * pow(much, 0.75))})
		if much > 0.02:
			var wide: float = lerpf(11.0, 24.0, much)
			b.halo(at, wide, wide, Color(tone.r, tone.g, tone.b, 0.75 * much), 2.4, {"deep": FACE + 5.0 - ring.back})
	b.into(_lamps)
	if _lamp_mat == null:
		_lamp_mat = _own(_lamps)
	_lamp_mat.set_shader_parameter("pose", Vector4(0.0, 0.0, 0.0, -ring.back + 0.001))

# 바닥에 부딪혀 네 토막으로 갈라진다. under 에 놓고 floor_y 에 한 번 튀게 한다
static func shatter(under: Node, at: Vector2, turned: float, floor_y: float) -> void:
	for e: Array in BITS:
		var b := BakedDevice.new()
		b.part(str(e[0]), Vector2.ZERO, {"flip": bool(e[1]), "own": Color.BLACK})
		var c := FinalChip.new()
		b.commit(c, 0)
		c.position = at + Vector2.from_angle(deg_to_rad(float(e[2])) + turned) * HALF
		c.position.y = minf(c.position.y, floor_y - 30.0)
		c.rotation = turned
		c.v = e[3]
		c.spin = float(e[4])
		c.low = floor_y - 26.0
		c.z_index = 2
		under.add_child(c)
		c.reset_physics_interpolation()

# 떨어진 다음의 토막들. 선로 뒤의 바닥에 물러나 누워 있어 요원과 겹치지 않는다. [조각, 뒤집기, 누운 자리의 x, 바닥에서 가운데까지, 기운 각, 깊이]
const LAID: Array[Array] = [
	["ring_bit_0", false, 246.0, 86.0, -0.10, 46.0], ["ring_bit_1", false, 402.0, 33.0, 0.42, 52.0],
	["ring_bit_1", true, 872.0, 31.0, -0.36, 50.0], ["ring_bit_0", true, 1052.0, 85.0, 0.14, 46.0],
]

# 부서진 뒤의 방을 새로 열 때 토막들을 눕힌다. 불이 꺼진 방에서는 어두운 윤곽만 보이고, 불이 돌아오면 드러난다
static func lie(under: Node, floor_y: float) -> void:
	for e: Array in LAID:
		var back: float = float(e[5])
		var n := Node2D.new()
		n.name = "RingBit"
		n.position = Depth.seen(Vector2(float(e[2]), floor_y), back, FinalRing.EYE)
		n.scale = Vector2.ONE * (1.0 - Depth.pull(back))
		n.z_index = -14                         # 발판을 받친 기둥(-15)의 앞, 발판과 선로를 지나는 것의 뒤
		under.add_child(n)
		BakedDevice.new().shade(Vector2(-60.0 if str(e[0]) == "ring_bit_0" and not bool(e[1]) else (60.0 if str(e[0]) == "ring_bit_0" else 0.0), 2.0), 62.0, 7.0, 0.62).commit(n, 0)
		var m: MeshInstance2D = BakedDevice.new().part(str(e[0]), Vector2.ZERO, {"flip": bool(e[1]), "own": Color.BLACK}).commit(n, 0)
		m.position = Vector2(0.0, -float(e[3]))
		m.rotation = float(e[4])
