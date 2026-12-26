class_name NightDrone
extends DroneBehavior

# 어두운 방의 드론. 카메라가 어둠에 숨은 요원을 못 잡는다. 총구의 불빛이나 손전등에 드러난 동안만 쫓아와 폭탄을 떨어뜨리고, 놓치면 그 자리에 떠 있는다.

const BRAKE: float = 220.0           # 놓치고 멈춰 서는 힘
const AGAIN: float = 0.5             # 다시 찾아도 이만큼은 폭탄을 놓지 못한다

# 밝은 방에서 쓰던 행동을 이어받는다. 날개 소리는 끊기지 않는다.
func take(old: DroneBehavior) -> void:
	_hover_audio = old._hover_audio
	placed = old.placed
	way = old.way                        # 발판을 돌아가는 길. 빠뜨리면 요원을 쫓는 순간 오류가 난다
	bomb_cd = old.bomb_cd

func tick(delta: float) -> void:
	if not LightsOut.hides():
		super(delta)
		return
	bomb_cd = maxf(bomb_cd - delta, AGAIN)
	_sync_hover_volume()
	e.velocity = e.velocity.move_toward(Vector2.ZERO, BRAKE * delta)
	e.move_and_slide()

func on_death() -> void:
	super()
	Fx.death_burst(e.get_parent(), e.global_position, false, false)
