class_name DrillRig
extends SentinelRig

# 고리가 하나씩 떨어져 나가는 SENTINEL. 부품은 본편의 것 그대로이고, 떨어져 나간 조각의 뼈만 숨긴다. 조각을 밀던 유압 통은
# 뜯긴 자리에 그루터기로 남는다.

var lost: Array[int] = []                # 떨어져 나간 고리 조각(0~3)
var slant_to: float = 0.0                 # 장치에 걸렸을 때 몸이 기울 각도
var _slant: float = 0.0
var _spin: float = 0.0

func _pose(dt: float) -> void:
	_slant = ease_to(_slant, slant_to, 14.0, dt)
	super(dt)

func _place(at: Vector2, ang: float) -> void:
	_spin = ang * 1.3 + _ring + sin(clock * 0.62) * 0.11
	super(at, ang + _slant)
	for i in lost:
		hide_bone(SEG + i)

# 고리 조각 i 가 지금 놓인 각도와, 몸 가운데에서 본 그 조각의 자리
func ring_turn(i: int) -> float:
	return PI * 0.25 + PI * 0.5 * float(i) + _spin + _slant

func ring_at(i: int) -> Vector2:
	var a: float = ring_turn(i)
	return Vector2(sin(a), -cos(a)) * (RING_IN + RING_OUT) * 0.5
