class_name MachineRig
extends ActorRig

# 기계(더미, 드론, 재머, 보스)의 바탕. 구운 그림을 쓸 때 기계 표를 읽는 붓(MachinePainter)으로 그리고, 빛을 조금 앞에서 받는다.

# 기계는 넓고 편평한 앞판이 많다. 사람에게 맞춘 빛은 거의 머리 위에서 내려와 앞판이 시커멓게 남으므로 보는 쪽으로 당겨 비춘다.
class FrontSeat extends RoomLight.Seat:
	func _send() -> void:
		super()
		_mat.set_shader_parameter("sun_dir", Vector3(_dir.x, _dir.y, maxf(_dir.z, 0.58)).normalized())

func mount(parent: Node2D, key: String) -> ActorRig:
	super(parent, key)
	if baked != "":
		_lit = FrontSeat.new(mat, edge_light)
	return self

func _sheet_size() -> Vector2:
	return BakedMachines.SIZE[baked]

func _build(key: String) -> ArrayMesh:
	if baked == "":
		return super(key)
	var p := MachinePainter.new(baked)
	_paint_aura(p)
	_paint_baked(p)
	_paint_mark(p)
	return p.to_mesh(bounds)

# 방의 빛은 요원과 적만 따라 읽는다(ActorRig.advance). 어느 쪽도 아닌 기계도 놓인 자리의 빛을 받게 한다.
func advance(delta: float) -> void:
	super(delta)
	if _lit != null and not (host.is_in_group("player") or host.is_in_group("enemy")):
		_lit.follow(global_position + Vector2(0.0, middle), delta)
