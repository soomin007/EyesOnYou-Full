class_name EnemyShinyAura
extends Node2D
# 원래 Enemy.gd 내부 클래스(_ShinyAura), 2026-12-22 분리.
# Enemy._ready 가 황금 개체의 몸 가운데에 붙인다.
# 황금 오라 · modulate와 무관한 별도 발광(피격/텔레그래프 색 변화에 안 덮임).

var t: float = 0.0

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(t * 3.0)
	var a: float = lerp(0.22, 0.44, pulse)
	# 발광 이중 원 + 맥동 링 · "더 황금스럽게" 피드백(2026-08-11)으로 기존보다 넓고 밝게.
	draw_circle(Vector2.ZERO, 34.0, Color(1.0, 0.80, 0.26, a * 0.4))
	draw_circle(Vector2.ZERO, 18.0, Color(1.0, 0.90, 0.48, a))
	draw_arc(Vector2.ZERO, 30.0 + 3.0 * pulse, 0.0, TAU, 40, Color(1.0, 0.88, 0.40, a * 0.8), 2.75, true)
	# 회전 반짝이 4점 · 납작한 궤도(원근감)를 도는 작은 마름모.
	for i in 4:
		var ang: float = t * 1.6 + TAU * float(i) / 4.0
		var c: Vector2 = Vector2(cos(ang), sin(ang) * 0.55) * 30.0
		var s: float = 2.6 + 1.4 * sin(t * 5.0 + float(i) * 1.7)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0),
		]), Color(1.0, 0.95, 0.62, 0.85))
