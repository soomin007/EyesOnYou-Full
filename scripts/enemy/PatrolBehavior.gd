class_name PatrolBehavior
extends EnemyBehavior

# 순찰병의 기본값과 그림. 움직임은 아직 Enemy.gd 의 _tick_patrol 에 있다.

func _init() -> void:
	id = "patrol"
	base_hp = 2
	hp_bonus_act4 = 1
	hp_bonus_act5 = 2
	elite_hp = 6
	trim_half_w = 20.0
	trim_top_y = -56.0

func build_visual() -> Node2D:
	var v := CharacterArt.build_patrol(e)
	# 사용자: patrol 크기 키우기 · 콜리전과 함께 시각도 1.3배.
	if v != null:
		v.scale = Vector2(1.3, 1.3)
	return v

func setup() -> void:
	# §4 거짓 렌더 · 시선 거짓(딴 데 보는 척 기습). patrol 전용, 위장(_disguised)과 배타(한 적이 종류와
	# 각성을 동시에 속이면 과함 §4.1). 각성을 숨긴 채 정지·응시하다 근접 시 홱 기습. 지직거림 tell 공유.
	if e.feign_ambush and not e.is_disguised():
		e._feigning = true
		e.show_glitch()

func is_telegraphing() -> bool:
	return e.patrol_state == Enemy.PatrolState.TELEGRAPH or e.patrol_state == Enemy.PatrolState.CHARGING

func tick(delta: float) -> void:
	e._tick_patrol(delta)
