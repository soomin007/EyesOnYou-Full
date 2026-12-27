class_name SentinelEye
extends Node2D

# 보스의 눈에서 바닥으로 내려오는 탐조등. 요원이 딛고 선 데를 뒤쫓아 비추고, 보스는 이 빛을 따라간다. 그래서 요원은 저를 미끼로 보스를 부를 수 있다는 것을 본다.
# 다치는 빛이 아니다. 돌진할 때와 떨어져 누웠을 때는 꺼진다. 급습을 겨눌 때는 내리꽂을 자리에 멎어 붉게 달아오른다. 자국이 누구를 보고 찍혔는지 이 빛이 잇는다.

const LOOK: Shader = preload("res://assets/shaders/night_beam.gdshader")
const TOP: float = 9.0                   # 눈에서 나올 때의 반 너비
const WIDE: float = 74.0                 # 바닥에서의 반 너비
const CHASE: float = 430.0               # 빛이 요원을 뒤쫓는 빠르기. 보스보다 빠르고 요원보다 빨라 먼저 가 닿는다
const TONE: Vector3 = Vector3(1.0, 0.74, 0.60)
const AIM: Vector3 = Vector3(1.0, 0.20, 0.13)      # 급습을 겨누는 빛

var boss: BossSentinel = null
var spot: Vector2 = Vector2.INF          # 빛이 닿은 바닥
var _k: float = 0.0
var _hot: float = 0.0                    # 겨누는 빛으로 달아오른 정도
var _mat: ShaderMaterial = null
var _fan: MeshInstance2D = null
var _pool: Node2D = null

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	z_index = -1                         # 보스의 앞, 발판의 뒤
	_mat = ShaderMaterial.new()
	_mat.shader = LOOK
	_mat.set_shader_parameter("cloud_tex", load("res://assets/fx/cloud.png"))
	_mat.set_shader_parameter("tone", TONE)
	_mat.set_shader_parameter("gain", 0.36)
	_fan = MeshInstance2D.new()
	_fan.mesh = ArrayMesh.new()
	_fan.material = _mat
	add_child(_fan)
	_pool = Fx.canvas(self, _paint)

# 지금 요원을 보고 있는가.
func watching() -> bool:
	return boss.down == 0 and boss._sweep_state == 0 and boss.phase_freeze_t <= 0.0 and not boss.self_destruct_active and not boss.intro_hold

# 급습할 자리를 찍었는가. 내리꽂기 시작하면 꺼진다
func aiming() -> bool:
	return boss.down == 0 and boss._sweep_state == 5

func _process(delta: float) -> void:
	if not is_instance_valid(boss) or boss.dead:
		queue_free()
		return
	var hero: Node2D = boss._find_player()
	var aim: bool = aiming()
	var on: bool = (watching() or aim) and hero != null
	_hot = move_toward(_hot, 1.0 if aim else 0.0, delta * (9.0 if aim else 4.0))
	_k = move_toward(_k, 1.0 if on else 0.0, delta * (2.6 if on else 7.0))
	visible = _k > 0.01
	if not on and not visible:
		spot = Vector2.INF
	if hero == null or not visible:
		return
	var eye: Vector2 = _eye()
	var foot := Vector2(hero.global_position.x, hero.global_position.y if is_nan(boss._player_ground_y) else boss._player_ground_y)
	if spot == Vector2.INF:
		spot = Vector2(boss.global_position.x, foot.y)      # 처음에는 바로 밑을 비추다가 요원을 찾아간다
	if aim:
		spot = spot.lerp(boss._lunge_target, 1.0 - exp(-16.0 * delta))
	elif on:
		spot = spot.move_toward(foot, CHASE * delta)
	_mat.set_shader_parameter("tone", TONE.lerp(AIM, _hot))
	_mat.set_shader_parameter("gain", lerpf(0.36, 0.85, _hot))
	global_position = eye
	modulate.a = _k
	_lay(spot - eye)
	_pool.queue_redraw()

func _eye() -> Vector2:
	var rig := boss.visual as HulkRig
	return rig.eye_at() if rig != null else boss.global_position

func _lay(to: Vector2) -> void:
	var far: float = maxf(to.length(), 40.0)
	var way: Vector2 = to / far
	var side: Vector2 = way.orthogonal()
	var slope: float = (WIDE - TOP) / far
	var w0: float = TOP + 12.0
	var w1: float = WIDE + 12.0
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector2Array([-side * w0, side * w0, way * far + side * w1, way * far - side * w1])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m: ArrayMesh = _fan.mesh
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_mat.set_shader_parameter("axis", way)
	_mat.set_shader_parameter("half_angle", atan(slope))
	_mat.set_shader_parameter("reach", far)
	_mat.set_shader_parameter("back", TOP / slope)

# 빛이 닿은 바닥에 고이는 빛
func _paint(ci: Node2D) -> void:
	if spot == Vector2.INF:
		return
	var at: Vector2 = spot - global_position
	var tone: Vector3 = TONE.lerp(AIM, _hot)
	Fx.shape(ci, FxRecipes.K_GLOW, at + Vector2(0.0, -4.0), Vector2(WIDE * 1.25, 26.0), Color(tone.x, tone.y, tone.z, 0.42 * (1.0 - 0.6 * _hot)))
	Fx.shape(ci, FxRecipes.K_CORE, at + Vector2(0.0, -1.5), Vector2(WIDE * 0.86, 2.4), Color(1.0, 0.86, 0.74, 0.55 * (1.0 - _hot)))
