class_name JammerBehavior
extends EnemyBehavior

# 재머. 움직이지도 쏘지도 않고 주변에서 VEIL 의 신호를 막는 기계다. 막힌 범위에서는 VEIL 이 적을 표시하지 못하고(VeilSight),
# 배전함을 이어받지 못하고, 이미 쓰던 장치도 놓친다(CutRoom). 부수면 막혀 있던 것이 한꺼번에 돌아온다.
# 스폰 때 바닥에 한 번 붙은 뒤로는 중력도 받지 않는다. 공격하지 않는 기계라 몸에 닿아도 다치지 않는다(2026-12-29).
#
# 전에는 적의 표시만 껐다. 밝은 방에서는 표시가 없어도 적이 보여서 무엇을 하는 기계인지 알 수 없다는 지적을 받았다(2026-12-28).

const RADIUS: float = 340.0            # 신호를 막는 범위. 방 자료의 "reach" 로 바꿀 수 있다
const DROP: float = 860.0              # 물결로 오는 재머가 떨어지기 시작하는 높이. 화면의 위쪽 밖이다
const PULL: float = 3000.0

var field: JammerField = null
var _due: bool = false                 # 아직 떨어지지 않았다
var _land: float = INF                 # 내려앉을 높이
var _speed: float = 0.0

func _init() -> void:
	id = "jammer"
	base_hp = 3
	easy_hp = Vector2i(3, 0)

func build_visual() -> Node2D:
	return CharacterArt.build_jammer(e)

func can_touch() -> bool:
	return false

func setup() -> void:
	e.add_to_group("jammer")
	field = JammerField.new()
	field.name = "JamField"
	field.owner_ref = e
	field.z_index = -2                 # 원의 뒤쪽 반. 사람의 뒤에 그린다
	e.add_child(field)

# 싸우는 도중에 오는 재머는 위에서 떨어진다(StageWaves). 바닥에 내려앉은 다음부터 신호를 막는다.
# 떨어질 자리는 물결의 예고(StageWaves._WaveSpawnTelegraph)가 먼저 보여 준다.
func fall_in() -> void:
	_due = true
	e.remove_from_group("jammer")
	e.visible = false                  # 첫 틱에 바닥의 높이를 잰 뒤에 위로 올리고, 그림은 그다음 틱부터 보인다
	e.set_meta("no_marker", true)      # 떨어지는 동안에는 표시가 몸을 따라가지 못한다
	field.process_mode = Node.PROCESS_MODE_DISABLED
	field.visible = false

func tick(delta: float) -> void:
	if not _due:
		return
	if _land == INF:
		_land = e.global_position.y
		e.global_position.y -= DROP
		e.reset_physics_interpolation()
		return
	e.visible = true
	_speed += PULL * delta
	e.global_position.y = minf(_land, e.global_position.y + _speed * delta)
	if e.global_position.y < _land:
		return
	_due = false
	e.remove_meta("no_marker")
	e.add_to_group("jammer")
	field.t = 0.0                      # 첫 전파는 내려앉은 자리에서 퍼지기 시작한다
	field.process_mode = Node.PROCESS_MODE_INHERIT
	var stage: Node = e.get_parent()
	SfxPlayer.play_at("gate_land", e.global_position, 0.0, 1.12)
	Fx.land_dust(stage, e.global_position, 1.0)
	Fx.rubble(stage, e.global_position, 0.5)
	if stage.has_method("_camera_shake"):
		stage.call("_camera_shake", 5.0, 0.22)
