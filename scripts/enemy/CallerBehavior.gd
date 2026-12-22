class_name CallerBehavior
extends EnemyBehavior

# 호출병의 기본값과 그림. 움직임과 호출은 아직 Enemy.gd 의 _tick_caller 에 있다.

func _init() -> void:
	id = "caller"
	base_hp = 2

func build_visual() -> Node2D:
	return CharacterArt.build_caller(e)

func setup() -> void:
	e.caller_cycle_t = Enemy.CALLER_FIRST_DELAY
	var beacon := CallerBeacon.new()
	beacon.z_index = 3
	e.add_child(beacon)
	e._caller_beacon = beacon

func is_telegraphing() -> bool:
	return e.caller_charging   # 호출 예고 중 = "지금 끊어야 하는" 순간

# 호출병은 무공격 정체성이라 접촉도 없음.
func can_touch() -> bool:
	return false

func tick(delta: float) -> void:
	e._tick_caller(delta)

func register_summon(s: Node) -> void:
	e._caller_summons.append(s)
