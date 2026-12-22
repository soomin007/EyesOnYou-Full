class_name ShieldImmuneRing
extends Node2D
# 원래 Enemy.gd 내부 클래스(_ImmuneRing), 2026-12-22 분리.
# 엘리트 방패병이 폭발을 막은 순간 몸 가운데에 뜬다.
# 폭발 무효 확산 링 · 바이올렛 원이 커지며 사라짐. 스스로 소멸.

var t: float = 0.0

func _process(delta: float) -> void:
	t += delta
	if t >= 0.45:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var k: float = t / 0.45
	var r: float = lerp(20.0, 66.0, k)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(0.72, 0.42, 1.0, 0.85 * (1.0 - k)), 3.0, true)
