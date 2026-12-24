class_name DecoyLamp
extends MeshInstance2D

# 불이 꺼진 뒤에 보스가 배에 켜는 등불. 바로 밑을 비추며, 이 빛에 든 요원은 보스가 안다.
# 여기서 그리는 것은 공기 속의 빛이다. 벽과 바닥이 밝아지는 것은 방의 셰이더가 맡고, 그 값은 pool() 이 준다.

const LOOK: Shader = preload("res://assets/shaders/night_beam.gdshader")
const TOP: float = 13.0              # 등의 반너비. 빛은 여기서부터 벌어진다. baked.gdshader 의 등과 같은 값이다

var boss: DecoyBoss = null
var _mat: ShaderMaterial = null
var _at: Vector2 = Vector2.ZERO
var _foot: float = 0.0
var _wide: float = 0.0

func _ready() -> void:
	z_index = 1
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mesh = ArrayMesh.new()
	_mat = ShaderMaterial.new()
	_mat.shader = LOOK
	_mat.set_shader_parameter("cloud_tex", load("res://assets/fx/cloud.png"))
	_mat.set_shader_parameter("axis", Vector2(0.0, 1.0))
	_mat.set_shader_parameter("tone", Vector3(1.0, 0.80, 0.56))
	_mat.set_shader_parameter("gain", 0.42)
	material = _mat

# 방의 셰이더(lamp_at)에 넘길 값. x 와 y 는 등의 자리, z 는 바닥에서의 반너비, w 는 바닥의 높이다.
func pool() -> Vector4:
	return Vector4(_at.x, _at.y, _wide, _foot)

func _process(_delta: float) -> void:
	var k: float = boss.lamp if is_instance_valid(boss) and not boss.dead else 0.0
	visible = k > 0.0
	modulate.a = k
	if not visible:
		return
	_at = boss.shown_at() + Vector2(0.0, DecoyBoss.BELLY)
	_foot = boss.lamp_floor
	_wide = boss.lamp_half
	global_position = _at
	var tall: float = maxf(_foot - _at.y, 8.0)
	var slope: float = (_wide - TOP) / tall
	var w0: float = TOP + 14.0
	var w1: float = _wide + 14.0
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-w0, 0.0), Vector2(w0, 0.0), Vector2(w1, tall), Vector2(-w1, tall)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m: ArrayMesh = mesh
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_mat.set_shader_parameter("half_angle", atan(slope))
	_mat.set_shader_parameter("reach", tall)
	_mat.set_shader_parameter("back", TOP / maxf(slope, 0.001))
