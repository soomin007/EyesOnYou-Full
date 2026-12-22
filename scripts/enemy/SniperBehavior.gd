class_name SniperBehavior
extends EnemyBehavior

# 저격수의 기본값과 그림. 움직임과 조준은 아직 Enemy.gd 의 _tick_sniper 에 있다.

func _init() -> void:
	id = "sniper"
	base_hp = 1
	hp_bonus_act5 = 1
	elite_hp = 3

func build_visual() -> Node2D:
	return CharacterArt.build_sniper(e)

func setup() -> void:
	e.fire_timer = e._sniper_interval()

func is_telegraphing() -> bool:
	return e.aim_line != null

func tick(delta: float) -> void:
	e._tick_sniper(delta)

# 저격수 · 조준 중(고정 포함) 피격 = 조준 취소 · "쏴서 끊는다"가 성립(2026-08-29).
func on_damaged() -> void:
	if e.aim_line != null:
		e._clear_aim()
		e.fire_timer = e._reaim_timer()

func on_exit_tree() -> void:
	e._clear_aim()
