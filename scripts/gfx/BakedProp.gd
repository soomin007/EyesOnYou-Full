class_name BakedProp
extends MeshInstance2D

# 3D 로 구운 물건 하나. 적도 요원도 아닌 기계(탐조등, 포탑, 방어 핵)가 쓴다. 메시 한 장이라 그리기 호출도 하나다.
# 구운 그림을 쓰지 않거나(TexLook) 웹에서 아직 받지 못했으면 null 을 돌려준다. 그때는 예전 그림으로 그린다.
#
#   var kit: BakedProp = BakedProp.make("gear", "trolley", _couple)     # 기계 이름, 메시를 돌려쓸 이름, 부품을 붙이는 함수
#   if kit != null:
#       parent.add_child(kit)
#   kit.pose(1, Vector2(0.0, -8.0), 0.3)                                # 움직이는 마디만 뼈로 옮긴다
#
# 부품을 붙이는 함수는 MachinePainter 를 받는다. 메시는 이름마다 한 번만 만든다.

const EDGE := Vector3(1.10, 1.02, 0.92)          # 윤곽에 걸리는 빛. 적의 주황과 요원의 시안 어느 쪽도 아닌 흰빛

static var _meshes: Dictionary = {}

# 방의 빛을 받는 자리. 인물이 받는 빛은 어디서나 눈에 띄도록 세다. 몸집이 큰 물건이 그대로 받으면 방에서 오려 붙인 것처럼
# 떠 보이므로 gain 만큼만 받는다.
class Seat extends MachineRig.FrontSeat:
	var gain: float = 1.0

	func _send() -> void:
		super()
		if gain != 1.0:
			_mat.set_shader_parameter("sun_col", _sun * gain)
			_mat.set_shader_parameter("sky_col", _sky * gain)
			_mat.set_shader_parameter("floor_col", _low * gain)
			_mat.set_shader_parameter("fill_col", _fill * gain)
			_mat.set_shader_parameter("back_col", _back * gain)

var mat: ShaderMaterial = null
var bones: PackedVector4Array = PackedVector4Array()
var middle: float = 0.0                # 빛을 읽을 높이(원점에서)
var _lit: Seat = null
var _moved: bool = true

static func make(machine: String, key: String, build: Callable, tall: float = 60.0, bounds: Rect2 = Rect2(-90.0, -120.0, 180.0, 180.0), edge: Vector3 = EDGE) -> BakedProp:
	var page: RoomPages.Room = RoomPages.now("actors/" + machine)
	if page == null:
		return null
	if not _meshes.has(key):
		var p := MachinePainter.new(machine)
		build.call(p)
		_meshes[key] = p.to_mesh(bounds)
	return _of(page, key, BakedMachines.SIZE[machine], tall, edge)

# 인물의 그림에 들어 있는 부품 하나만 물건으로 놓는다(바닥에 떨어진 총).
static func piece(actor: String, part: String, tall: float = 16.0) -> BakedProp:
	var page: RoomPages.Room = RoomPages.now("actors/" + actor)
	if page == null:
		return null
	var key: String = actor + "/" + part
	if not _meshes.has(key):
		var p := BakedPainter.new(actor)
		p.part(part, 0)
		_meshes[key] = p.to_mesh()
	return _of(page, key, BakedParts.SIZE[actor], tall, EDGE)

static func _of(page: RoomPages.Room, key: String, sheet: Vector2, tall: float, edge: Vector3) -> BakedProp:
	var n := BakedProp.new()
	n.name = "Baked"
	n.mesh = _meshes[key] as ArrayMesh
	n.middle = -tall * 0.5
	n.bones.resize(ActorRig.BAKED_BONES)
	for i in n.bones.size():
		n.bones[i] = Vector4(1.0, 0.0, 0.0, 0.0)
	n.mat = ShaderMaterial.new()
	n.mat.shader = load(ActorRig.BAKED_SHADER) as Shader
	n.mat.set_shader_parameter("tex_a", page.tex["a"])
	n.mat.set_shader_parameter("tex_b", page.tex["b"])
	n.mat.set_shader_parameter("sheet", sheet)
	n.mat.set_shader_parameter("tall", tall)
	n.material = n.mat
	n._lit = Seat.new(n.mat, edge)
	n._send()
	return n

# 빛을 k 배만 받는다. 큰 물건일수록 작게 준다.
func dim(k: float) -> BakedProp:
	_lit.gain = k
	_lit._send()
	return self

# 뼈 i 를 at 에 놓고 rot 만큼 돌린다. scl 이 0 이면 숨는다.
func pose(i: int, at: Vector2, rot: float = 0.0, scl: float = 1.0) -> void:
	bones[i] = Vector4(cos(rot) * scl, sin(rot) * scl, at.x, at.y)
	_moved = true

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_lit.follow(global_position + Vector2(0.0, middle), delta)
	if _moved:
		_send()

func _send() -> void:
	_moved = false
	mat.set_shader_parameter("bones", bones)
