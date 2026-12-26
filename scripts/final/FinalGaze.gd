class_name FinalGaze
extends Node2D

# 셋째 장에서 보스의 타는 눈이 비추는 빛. 불 꺼진 방의 손전등(NightTorch)과 같은 셈으로, 여덟 갈래의 줄을 쏘아 발판에서 자른다.
# 빛이 닿은 벽과 바닥은 구운 그림이 제 색으로 드러난다. 밝은 자리에 들면 쏘므로, 보이는 빛의 폭이 곧 맞는 폭(FinalBare.HALF)이다.

const RAYS: int = 8                      # 방의 셰이더에 vec4 두 개로 넘긴다
const TINT: Vector3 = Vector3(1.10, 0.74, 1.46)      # 빛이 닿은 방의 색
const PLAIN: Vector3 = Vector3(1.16, 1.06, 0.90)     # 셰이더에 적힌 처음 값. 떠날 때 되돌린다

var bare: FinalBare = null
var _ends: PackedFloat32Array = PackedFloat32Array()
var _fan: MeshInstance2D = null
var _pool: Node2D = null                 # 빛이 닿은 발판과 바닥에 고이는 빛
var _pts: PackedVector2Array = PackedVector2Array()
var _hot: float = 0.0                    # 눈길이 요원에게 닿아 있는 정도(0~1)
var _ask: PhysicsRayQueryParameters2D = null
var _at: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])     # 지난 틱과 이번 틱의 자리
var _turn: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
var _told: bool = false

static func of(b: FinalBare) -> FinalGaze:
	var g := FinalGaze.new()
	g.bare = b
	return g

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	z_index = 3
	_ends.resize(RAYS)
	_ask = PhysicsRayQueryParameters2D.new()
	_ask.collision_mask = 1
	_fan = MeshInstance2D.new()
	_fan.mesh = ArrayMesh.new()
	_fan.material = NightBeam._mat(FinalBare.HALF + 0.03, FinalBare.BEAM, 26.0, FinalWork.VIOLET, 1.0)
	_fan.visible = false
	add_child(_fan)
	_pool = Fx.canvas(self, _paint)

func _exit_tree() -> void:
	_tell(0.0)

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(bare):
		queue_free()
		return
	_at[0] = _at[1]
	_at[1] = bare.global_position
	_turn[0] = _turn[1]
	_turn[1] = bare.eye_a
	if bare.beam <= 0.0:
		return
	_ask.from = bare.global_position
	var space := get_world_2d().direct_space_state
	for i in RAYS:
		var a: float = bare.eye_a + lerpf(-FinalBare.HALF, FinalBare.HALF, float(i) / float(RAYS - 1))
		_ask.to = _ask.from + Vector2.from_angle(a) * FinalBare.BEAM
		var hit: Dictionary = space.intersect_ray(_ask)
		_ends[i] = FinalBare.BEAM if hit.is_empty() else _ask.from.distance_to(hit["position"])

func _process(_delta: float) -> void:
	if not is_instance_valid(bare):
		return
	var k: float = bare.beam
	_fan.visible = k > 0.0
	_pool.visible = _fan.visible
	_tell(k)
	if not _fan.visible:
		return
	var f: float = Engine.get_physics_interpolation_fraction()
	global_position = _at[0].lerp(_at[1], f)
	var a: float = lerp_angle(_turn[0], _turn[1], f)
	var eye := Vector2.ZERO                     # 빛은 그려진 두 눈의 사이에서 나온다. 맞는 부채꼴은 몸의 가운데에서 잰 그대로다
	if bare.hood != null:
		eye = (bare.hood.eye(0) + bare.hood.eye(1)) * 0.5
	var pts := PackedVector2Array([eye])
	var idx := PackedInt32Array()
	for i in RAYS:
		pts.append(Vector2.from_angle(a + lerpf(-FinalBare.HALF, FinalBare.HALF, float(i) / float(RAYS - 1)) * 1.14) * _ends[i])
		if i > 0:
			idx.append_array([0, i, i + 1])
	var mesh: ArrayMesh = _fan.mesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, NightBeam._arrays(pts, idx))
	var m: ShaderMaterial = _fan.material
	_hot = clampf(bare.lit / bare.seen_t(), 0.0, 1.0)      # 눈길이 닿아 있는 동안 점점 진해진다
	m.set_shader_parameter("axis", Vector2.from_angle(a))
	m.set_shader_parameter("gain", 0.36 + 0.54 * _hot)
	var c: Color = _tone()
	m.set_shader_parameter("tone", Vector3(c.r, c.g, c.b))
	_fan.modulate.a = k
	_pts = pts
	_pool.modulate.a = k
	_pool.queue_redraw()

# 요원에게 닿아 있으면 보라에서 주황으로 달아오른다. 주황은 이 싸움에서 다칠 것의 색이다.
func _tone() -> Color:
	return FinalWork.VIOLET.lerp(FinalStrand.HOT, smoothstep(0.1, 0.9, _hot))

# 빛이 끝까지 닿지 않고 막힌 자리마다 그 면을 따라 밝은 줄이 고인다. 막은 것이 없으면 그리지 않는다.
func _paint(ci: Node2D) -> void:
	var c: Color = _tone().lerp(Color(1.0, 0.92, 1.0), 0.25)
	for i in range(1, _pts.size() - 1):
		var a: Vector2 = _pts[i]
		var b: Vector2 = _pts[i + 1]
		if absf(a.y - b.y) < 16.0 and absf(a.x - b.x) > absf(a.y - b.y):      # 두 갈래가 같은 윗면에 닿았다. 갈래를 조금 넓혀 그리므로 끝의 높이가 어긋난다
			b.y = a.y
		var far: float = maxf(a.length(), b.length())
		if far >= FinalBare.BEAM * 1.02 or absf(a.length() - b.length()) > 46.0:
			continue
		var mid: float = 1.0 - absf(float(i) - float(_pts.size() - 1) * 0.5) / float(_pts.size())      # 가운데 갈래가 가장 밝다
		var p: float = mid * (1.0 - 0.55 * far / FinalBare.BEAM) * (0.75 + 0.6 * _hot)
		Fx.thread(ci, a, b, 5.0, Color(c.r, c.g, c.b, 0.85 * p), 1.0)
		Fx.shape(ci, FxRecipes.K_GLOW, (a + b) * 0.5, Vector2(a.distance_to(b) * 0.9 + 16.0, 22.0), Color(c.r, c.g, c.b, 0.42 * p))

# 방의 셰이더에 빛의 자리를 알려 준다. 셰이더는 앞쪽(way)과 기운 각으로 받는다.
func _tell(k: float) -> void:
	if BakedRoom.live == null or (k <= 0.0 and not _told):
		return
	_told = k > 0.0
	var skins: Array = BakedRoom.live._skins.values()
	if not _told:
		for m: ShaderMaterial in skins:
			m.set_shader_parameter("torch_n", 0)
			m.set_shader_parameter("relit_tint", PLAIN)
		return
	var a: float = lerp_angle(_turn[0], _turn[1], Engine.get_physics_interpolation_fraction())
	var way: float = 1.0 if cos(a) >= 0.0 else -1.0
	var flip: bool = way < 0.0             # 왼쪽을 볼 때는 갈래의 차례가 뒤집힌다
	var e: PackedFloat32Array = _ends.duplicate()
	if flip:
		e.reverse()
	for m: ShaderMaterial in skins:
		m.set_shader_parameter("torch_n", 1)
		m.set_shader_parameter("relit_tint", TINT)
		m.set_shader_parameter("torch_at", PackedVector4Array([Vector4(global_position.x, global_position.y, atan2(sin(a), absf(cos(a))), way)]))
		m.set_shader_parameter("torch_near", PackedVector4Array([Vector4(e[0], e[1], e[2], e[3])]))
		m.set_shader_parameter("torch_far", PackedVector4Array([Vector4(e[4], e[5], e[6], e[7])]))
		m.set_shader_parameter("torch_on", PackedFloat32Array([2.0 * k]))
