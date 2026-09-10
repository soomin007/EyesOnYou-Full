class_name P3CampWarn
extends Node2D
# 원래 Stage.gd 내부 클래스(_P3CampWarn) · 2026-09-11 분리.
# 캠핑 경고 · 서 있는 발판 윗면을 따라 바이올렛 선이 차오르고 양끝에 짧은 세로 눈금(연속 감쇠 · 점멸 없음).

var x0: float = 0.0
var x1: float = 100.0
var y: float = 0.0
var _t: float = 0.0
func _ready() -> void:
	z_index = 3
func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
func _draw() -> void:
	var k: float = clampf(_t / 1.2, 0.0, 1.0)
	var a: float = 0.45 + 0.35 * k + 0.1 * sin(_t * 8.0)
	var c := Color(0.72, 0.42, 1.0, a)
	var mid: float = (x0 + x1) * 0.5
	var half: float = (x1 - x0) * 0.5 * k
	draw_rect(Rect2(Vector2(mid - half, y - 3.0), Vector2(half * 2.0, 3.0)), c, true)
	draw_rect(Rect2(Vector2(mid - half, y), Vector2(half * 2.0, 10.0)), Color(c.r, c.g, c.b, a * 0.25), true)
	for ex in [x0, x1]:
		draw_rect(Rect2(Vector2(float(ex) - 1.5, y - 16.0), Vector2(3.0, 16.0)), c, true)
