class_name BodySmear
extends Node2D

# 빠르게 움직이는 몸이 뒤로 번지는 그림. 셔터를 길게 열고 찍은 사진과 같은 원리다.
# 몸을 작은 화면에 한 번 더 그리고(같은 메시와 재질을 쓰므로 자세와 빛이 똑같다), 그 그림을 지나온 쪽으로 겹쳐 읽어 편다.
# 인물(ActorRig)의 자식으로 붙어 몸 뒤에 깔린다. 번지지 않는 동안에는 아무것도 그리지 않는다.

const SPAN: Vector2 = Vector2(96.0, 64.0)        # 몸을 담는 넓이(게임 픽셀)
const MID: Vector2 = Vector2(0.0, -26.0)         # 그 가운데. 발밑이 원점이다

const _SHADER: Shader = preload("res://assets/shaders/smear.gdshader")

var _view: SubViewport = null
var _twin: MeshInstance2D = null
var _mat: ShaderMaterial = null

func _init() -> void:
	name = "Smear"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	_view = SubViewport.new()
	_view.size = Vector2i(SPAN)                  # 게임의 점 하나에 그림의 점 하나. 더 잘게 그리면 겹쳐 읽는 사이가 벌어져 줄이 보인다
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.gui_disable_input = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_twin = MeshInstance2D.new()
	_twin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.add_child(_twin)
	_mat = ShaderMaterial.new()
	_mat.shader = _SHADER
	_mat.set_shader_parameter("span", SPAN)
	_mat.set_shader_parameter("mid", MID)
	material = _mat

# 이번 장면의 몸을 번지게 한다. tail 은 셔터가 열려 있는 동안 지나온 거리(뒤를 향한다)이고, k 는 짙기(0~1)다.
func smear(body: MeshInstance2D, tail: Vector2, k: float) -> void:
	var on: bool = k > 0.02 and tail.length_squared() > 4.0 and body.is_visible_in_tree()
	if on != visible:
		visible = on
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	# 뒤집힌 부모 밑에서도 이 그림은 바로 선다. 몸을 이미 뒤집어 담았다.
	scale = Vector2(_take((get_parent() as Node2D).global_transform, body.mesh, body.material), 1.0)
	_mat.set_shader_parameter("tail", tail)
	_mat.set_shader_parameter("amount", k)

# 몸을 작은 화면에 담는다. 작은 화면의 자리는 월드와 같게 둔다. 몸이 방의 빛을 제자리에서 받아야 하기 때문이다.
# 스킬 카드처럼 통째로 키운 곳에서도 담는 크기는 그대로다. 왼쪽을 보고 있으면 -1 을 돌려준다.
func _take(at: Transform2D, mesh: Mesh, look: Material) -> float:
	var side: float = -1.0 if at.determinant() < 0.0 else 1.0
	_twin.mesh = mesh
	_twin.material = look
	_twin.transform = Transform2D(Vector2(side, 0.0), Vector2(0.0, 1.0), at.origin)
	_view.canvas_transform = Transform2D(0.0, SPAN * 0.5 - MID - at.origin)
	return side

# 지금 자세를 그 자리에 한 장 얼려 두고, back 쪽으로 풀어지며 사라지게 한다. 다 사라지면 스스로 없어진다.
# look 은 이 그림만 쓰는 재질이어야 한다. 몸과 함께 쓰면 자세가 따라 움직인다.
func freeze(at: Transform2D, mesh: Mesh, look: Material, back: Vector2, life: float) -> void:
	global_position = at.origin
	reset_physics_interpolation()
	_take(at, mesh, look)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_mat.set_shader_parameter("lamps", 0.0)
	visible = true
	var t := create_tween()
	t.tween_method(func(f: float) -> void:
		_mat.set_shader_parameter("tail", back * f * f)
		_mat.set_shader_parameter("amount", 1.0 - f * f), 0.0, 1.0, life)
	t.tween_callback(queue_free)

func _draw() -> void:
	draw_texture_rect(_view.get_texture(), Rect2(MID - SPAN * 0.5, SPAN), false)       # 꼬리만큼은 셰이더가 늘인다
