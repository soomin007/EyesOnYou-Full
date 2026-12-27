class_name NightTorch
extends Node2D

# 손전등. 경비는 늘 켜고 다니고, 요원도 하나 들고 있다. 빛줄기 속에 든 것은 드러난다.
# 아무것도 모르는 경비의 빛은 발 앞까지만 닿고(far), 무언가를 찾거나 싸울 때 멀리 뻗는다. 돌아서면 빛이 짧은 데서부터 다시 뻗어 나간다.
# 빛줄기는 여덟 갈래의 줄을 쏘아 벽과 발판에서 자른다. 판정과 그림과 방의 셰이더가 같은 여덟 개의 거리를 읽는다.

const RAYS: int = 8                  # 셰이더에 vec4 두 개로 넘긴다

var holder: Node2D = null
var mine: bool = false               # 요원의 것인가
var on: bool = false
var tilt: float = 0.0                # 위아래로 기울인 각(라디안). 아래가 양수
var way: int = 1
var glow: float = 0.0
var far: float = NightRules.BEAM     # 지금 빛이 닿는 거리
var goal: float = NightRules.BEAM
var ends: PackedFloat32Array = PackedFloat32Array()     # 갈래마다 빛이 닿는 거리
var _fan: MeshInstance2D = null
var _ask: PhysicsRayQueryParameters2D = null
var _path: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])     # 앞 물리 프레임과 지금의 자리. 화면에는 그 사이를 그린다

static func give(who: Node2D, host: Node, own: bool) -> NightTorch:
	var t := NightTorch.new()
	t.name = "NightTorch"
	t.holder = who
	t.mine = own
	host.add_child(t)
	return t

func _ready() -> void:
	add_to_group("night_torch")
	z_index = 3
	ends.resize(RAYS)
	ends.fill(0.0)
	_ask = PhysicsRayQueryParameters2D.new()
	_ask.collision_mask = 1
	_path.fill(holder.global_position)
	_fan = NightBeam.fan(self)
	add_child(_fan)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

# 손전등이 달린 자리. 총열 밑이다.
func eye() -> Vector2:
	return holder.global_position + Vector2(15.0 * float(way), -31.0)

func _physics_process(delta: float) -> void:
	if holder == null or not is_instance_valid(holder) or holder.get("dead") == true:
		queue_free()
		return
	var was: int = way
	way = int(holder.get("facing")) if mine else int(holder.get("dir"))
	if way != was and not mine:
		far = minf(far, 40.0)
	far = goal if mine else move_toward(far, goal, delta * NightRules.BEAM_GROW)
	_path[0] = _path[1] if _path[1].distance_to(holder.global_position) < 40.0 else holder.global_position
	_path[1] = holder.global_position
	if not on:
		return
	var from: Vector2 = eye()
	var space := get_world_2d().direct_space_state
	for i in RAYS:
		var a: float = tilt + lerpf(-NightRules.BEAM_HALF, NightRules.BEAM_HALF, float(i) / float(RAYS - 1))
		var out := Vector2(cos(a) * float(way), sin(a)) * far
		_ask.from = from
		_ask.to = from + out
		var hit: Dictionary = space.intersect_ray(_ask)
		ends[i] = far if hit.is_empty() else from.distance_to(hit["position"])

func _process(delta: float) -> void:
	glow = move_toward(glow, 1.0 if on else 0.0, delta * (14.0 if on else 9.0))
	_fan.visible = glow > 0.0
	if not _fan.visible or holder == null or not is_instance_valid(holder):
		return
	global_position = _path[0].lerp(_path[1], Engine.get_physics_interpolation_fraction()) + Vector2(15.0 * float(way), -31.0)
	NightBeam.spread(self)

# 이 자리에 빛이 드는 정도(0~1).
func light_at(at: Vector2) -> float:
	if not on:
		return 0.0
	var d: Vector2 = at - eye()
	d.x *= float(way)
	if d.x <= 0.0:
		return 0.0
	var off: float = atan2(d.y, d.x) - tilt
	if absf(off) >= NightRules.BEAM_HALF:
		return 0.0
	var k: float = (off / NightRules.BEAM_HALF * 0.5 + 0.5) * float(RAYS - 1)
	var i: int = mini(int(k), RAYS - 2)
	var far: float = lerpf(ends[i], ends[i + 1], k - float(i))
	return 1.0 if d.length() <= far + 4.0 else 0.0
