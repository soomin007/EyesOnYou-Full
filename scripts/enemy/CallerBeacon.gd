class_name CallerBeacon
extends Node2D
# 원래 Enemy.gd 내부 클래스(_CallerBeacon), 2026-12-22 분리.
# 호출병의 발밑이 원점이다. 진행도(charge_frac)는 호출병 행동이 매 틱 넣는다.
# 호출병 안테나 표시 · 평상시 느린 점멸등, 호출 예고 중엔 안테나 끝에서 퍼지는 신호 링.
# 링이 보이는 동안 처치하면 이번 호출이 무산된다(끊는 손맛). 점멸은 느리게(광과민 기준 준수).

var charge_frac: float = -1.0   # -1 = 예고 아님, 0~1 = 예고 진행도(소유자가 매 틱 갱신)
var t: float = 0.0

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var tip := Vector2(0.0, -56.0)
	var idle_a: float = 0.45 + 0.25 * sin(t * 2.6)
	draw_circle(tip, 2.8, Color(1.0, 0.64, 0.22, idle_a))
	if charge_frac < 0.0:
		return
	for i in 3:
		var k: float = fmod(charge_frac * 1.4 + float(i) / 3.0, 1.0)
		draw_arc(tip, 7.0 + 30.0 * k, 0.0, TAU, 26, Color(1.0, 0.60, 0.20, 0.5 * (1.0 - k)), 3.25, true)
