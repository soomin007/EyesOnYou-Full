class_name BomberBehavior
extends EnemyBehavior

# 폭탄병의 기본값과 그림. 움직임과 폭발은 아직 Enemy.gd 의 _tick_bomber 에 있다.

func _init() -> void:
	id = "bomber"
	base_hp = 1

func build_visual() -> Node2D:
	return CharacterArt.build_bomber(e)

func is_telegraphing() -> bool:
	return e.bomber_state == Enemy.BomberState.ARMING

# bomber는 자체 폭발만 · 평상시 근접 데미지 없음.
func can_touch() -> bool:
	return false

func tick(delta: float) -> void:
	e._tick_bomber(delta)

# Bomber는 _bomber_explode가 폭발 SFX를 먼저 재생하므로 여기서 enemy_death는 생략 · 음향 중복 방지.
func on_death() -> void:
	pass
