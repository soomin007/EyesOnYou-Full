class_name DroneBehavior
extends EnemyBehavior

# 드론의 기본값과 그림. 움직임과 폭탄은 아직 Enemy.gd 의 _tick_drone 에 있다.

func _init() -> void:
	id = "drone"
	base_hp = 1
	hp_bonus_act5 = 1
	elite_hp = 3
	flies = true
	trim_half_w = 26.0
	trim_top_y = -18.0
	trim_bot_y = 18.0

func build_visual() -> Node2D:
	var v := CharacterArt.build_drone(e)
	# 사용자: drone 크기 키우기 · 콜리전과 함께 시각도 1.3배 (피드백: 드론이 잘 안 맞음).
	if v != null:
		v.scale = Vector2(1.3, 1.3)
	return v

func setup() -> void:
	e._setup_drone_hover_audio()
	e.drone_bomb_cd = 1.2  # 스폰 직후 즉시 폭격 방지

func tick(delta: float) -> void:
	e._tick_drone(delta)
