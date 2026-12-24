class_name DecoyHusk
extends Node2D

# 요원이 있던 자리에 VEIL 이 그려 두는 실루엣. 보스가 "요원은 여기 있다"고 믿는 자리다.
# 총을 쏜 순간의 자세를 그대로 본뜨고 속은 비운다. 속이 찬 것은 진짜 요원뿐이라 둘이 헷갈리지 않는다.
# 속을 비우는 그림은 어두운 방 시험판의 거짓 윤곽과 같은 것이다(night_hollow.gdshader).

const LOOK: Shader = preload("res://assets/shaders/night_hollow.gdshader")
const TINT: Color = Color(0.50, 0.90, 1.0)
const BOX: Rect2 = Rect2(-64.0, -92.0, 128.0, 104.0)
const POSE_AFTER: float = 0.06       # 반동으로 총이 들린 자세가 나온 다음에 본뜬다
const TEAR_T: float = 0.45

var who: Node2D = null               # 진짜 요원. 겹쳐 서 있는 동안에는 실루엣을 옅게 한다
var foot: float = 0.0                # 딛고 설 바닥. 뛰다가 쐈으면 이 높이까지 내려앉는다
var faint: float = 1.0               # 1 보다 작으면 그만큼 흐리게 그린다
var held: bool = false               # 자세만 떠 두고 아직 보여 주지 않는다
var _rig: AgentRig = null
var _copy: BackBufferCopy = null
var _body: MeshInstance2D = null
var _mat: ShaderMaterial = null
var _hollow: bool = false
var _wait: float = POSE_AFTER
var _drawn: float = 0.0
var _apart: float = 0.0
var _torn: float = -1.0

static func cast(host: Node2D, p: Player, floor_y: float) -> DecoyHusk:
	var h := DecoyHusk.new()
	h.name = "Husk"
	h.who = p
	h.foot = floor_y
	h._rig = p.visual as AgentRig
	h.z_index = 1
	h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	h.position = p.global_position
	host.add_child(h)
	return h

func _ready() -> void:
	if _rig == null:
		return
	_copy = BackBufferCopy.new()
	_copy.copy_mode = BackBufferCopy.COPY_MODE_RECT
	add_child(_copy)
	_body = MeshInstance2D.new()
	_body.mesh = _rig.body.mesh
	_mat = _rig.mat.duplicate() as ShaderMaterial
	_hollow = _rig.baked != ""
	if _hollow:
		_mat.shader = LOOK
		_mat.set_shader_parameter("veil", Vector4(TINT.r, TINT.g, TINT.b, 0.0))
	else:
		_mat.set_shader_parameter("solid", Color(TINT.r, TINT.g, TINT.b, 0.7))
		_mat.set_shader_parameter("edge_col", Color(TINT.r, TINT.g, TINT.b, 0.0))
	_body.material = _mat
	_body.transform = _rig.transform
	add_child(_body)
	_take_pose()

func _take_pose() -> void:
	if is_instance_valid(_rig):
		_mat.set_shader_parameter("bones", _rig.bones.duplicate())
		_body.transform = _rig.transform

# 보스가 이 자리를 쳤거나 더 믿지 않는다. 찢겨 사라진다.
func shatter() -> void:
	if _torn < 0.0:
		_torn = 0.0

func _process(delta: float) -> void:
	if _body == null:
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_take_pose()
	position.y = move_toward(position.y, foot, delta * 900.0) if position.y < foot else foot
	_drawn = 0.0 if held else minf(1.0, _drawn + delta / 0.14)
	if _torn >= 0.0:
		_torn += delta / TEAR_T
		if _torn >= 1.0:
			queue_free()
			return
	var far: float = who.global_position.distance_to(position) if is_instance_valid(who) else 100.0
	_apart = move_toward(_apart, smoothstep(14.0, 56.0, far), delta * 9.0)
	var a: float = 0.0 if held else maxf(_apart, clampf(_torn * 4.0, 0.0, 1.0)) * faint
	if _hollow:
		_mat.set_shader_parameter("veil", Vector4(TINT.r, TINT.g, TINT.b, a))
		_mat.set_shader_parameter("veil_how", Vector4(_drawn, maxf(_torn, 0.0), 2.4, 0.0))
		_copy.rect = (get_viewport().get_final_transform() * get_global_transform_with_canvas() * BOX).grow(24.0)
	else:
		_body.modulate.a = a * (1.0 - maxf(_torn, 0.0))
