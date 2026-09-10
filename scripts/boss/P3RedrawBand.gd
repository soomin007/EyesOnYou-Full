class_name P3RedrawBand
extends Node2D
# 원래 Stage.gd 내부 클래스(_P3RedrawBand) · 2026-09-11 분리.
# 2장 다시 그리기 예고 밴드 · 요원과 새 자리 사이 구간에 1.0s 바이올렛 밴드(스윕 warn 문법 · 가장자리 광 +
# 위아래 경계선 · 연속 감쇠, 점멸 없음). 끝나면 finished → Stage가 그린다.

signal finished
const DUR: float = 1.0
var x0: float = 0.0
var x1: float = 100.0
var _t: float = 0.0
var _done: bool = false
func _ready() -> void:
	z_index = 3
func _process(delta: float) -> void:
	_t += delta
	if _t >= DUR and not _done:
		_done = true
		emit_signal("finished")
		queue_free()
		return
	queue_redraw()
func _draw() -> void:
	var k: float = clampf(_t / DUR, 0.0, 1.0)
	var wa: float = (0.10 + 0.08 * sin(_t * 9.0)) * (1.0 - k * 0.5)
	draw_rect(Rect2(Vector2(x0, 0.0), Vector2(x1 - x0, 1300.0)), Color(0.72, 0.42, 1.0, wa), true)
	draw_rect(Rect2(Vector2(x0 - 2.0, 0.0), Vector2(4.0, 1300.0)), Color(0.88, 0.62, 1.0, 0.55), true)
	draw_rect(Rect2(Vector2(x1 - 2.0, 0.0), Vector2(4.0, 1300.0)), Color(0.88, 0.62, 1.0, 0.55), true)
	# 그려지는 중 · 위에서 아래로 내려오는 스캔 줄(진행도).
	var sy: float = lerpf(0.0, 1300.0, k)
	draw_rect(Rect2(Vector2(x0, sy - 1.5), Vector2(x1 - x0, 3.0)), Color(0.98, 0.88, 1.0, 0.7), true)
