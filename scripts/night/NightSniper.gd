class_name NightSniper
extends SniperBehavior

# 어두운 방의 저격수. 조준경에는 어둠에 숨은 요원이 보이지 않는다. 총구의 불빛이나 손전등에 드러난 요원만 겨눈다.
# 한 발만 쏘고 숨으면 조준선이 떴다가 사라지고, 한자리에서 이어 쏘면 그 자리로 총알이 온다.
# 손전등도 없고 소리를 쫓아오지도 않는다. 불을 끈 요원이 가장 쉽게 쓰러뜨리는 적이다.

const SPOT: float = 1.15             # 드러난 요원을 쏘기까지. 총구의 불빛은 1.0초 동안 요원을 드러낸다(LightsOut.FLASH)

# 밝은 방에서 쓰던 행동을 이어받는다. 겨누던 선과 사거리 고리는 거둔다.
func take(old: SniperBehavior) -> void:
	old.on_exit_tree()
	if is_instance_valid(old._ring):
		old._ring.queue_free()
	setup()

func shot_range() -> float:
	return 0.0 if LightsOut.hides() else super()

func _interval() -> float:
	return SPOT

# 쏘고 나면 한참 다시 찾는다. 밝은 방에서처럼 곧바로 다시 겨누면, 싸우는 요원은 1.3초마다 한 발씩 맞는다.
func _reaim_timer() -> float:
	return FIRE_INTERVAL

# 발밑에 붙은 요원도 어둠 속이면 모른다.
func _at_foot(p: Node2D) -> bool:
	return not LightsOut.hides() and super(p)
