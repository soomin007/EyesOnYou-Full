class_name EnemyEliteCrest
extends Node2D
# 원래 Enemy.gd 내부 클래스(_EliteCrest), 2026-12-22 분리.
# Enemy._ready 가 엘리트에 붙인다. 원점은 발밑이고 드론은 몸 가운데다.
# 엘리트 계급장 · 항상 켜진 고정 기하(머리 위 셰브론 2단 + 발밑 링). 깜빡이지 않는다:
# "지직이면 거짓(EnemyGlitchTell), 고정 기호면 정예"의 시각 문법(elite_enemies_plan.md §3).
# modulate 함정 회피 · 텔레그래프/피격 플래시가 visual을 리셋해도 독립 자식이라 불변.

func _draw() -> void:
	var vi: Color = Color(0.72, 0.42, 1.0, 0.95)
	for i in 2:
		var y: float = -64.0 - float(i) * 9.0
		draw_polyline(PackedVector2Array([
			Vector2(-9.0, y), Vector2(0.0, y - 7.0), Vector2(9.0, y),
		]), vi, 3.75, true)
	draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 40, Color(vi.r, vi.g, vi.b, 0.55), 2.85, true)
