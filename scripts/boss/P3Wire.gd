class_name P3Wire
extends Node2D
# 원래 Stage.gd 내부 클래스(_P3Wire) · 2026-09-11 분리.
# 3장 · 배경 와이어 벗김 오버레이. 화면 전체 옅은 스캔라인 + 발판·지면 윤곽 와이어(1.5s 차오름 · 점멸 없음).

var plats: Array = []
var _t: float = 0.0
func _ready() -> void:
	z_index = 1
func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
func _draw() -> void:
	var k: float = clampf(_t / 1.5, 0.0, 1.0)
	var y: float = 0.0
	while y < 1300.0:
		draw_line(Vector2(0.0, y), Vector2(2400.0, y), Color(0.72, 0.42, 1.0, 0.045 * k), 1.0)
		y += 6.0
	var wc := Color(0.85, 0.62, 1.0, 0.5 * k)
	for p_raw in plats:
		var pd: Dictionary = p_raw
		var xa: float = float(pd.get("x_min", 0.0))
		var xb: float = float(pd.get("x_max", 0.0))
		var yy: float = float(pd.get("y", 0.0)) - 12.0
		draw_rect(Rect2(Vector2(xa, yy), Vector2(xb - xa, 24.0)), wc, false, 1.5)
		draw_line(Vector2(xa, yy), Vector2(xb, yy + 24.0), Color(wc.r, wc.g, wc.b, wc.a * 0.6), 1.0)
		draw_line(Vector2(xa, yy + 24.0), Vector2(xb, yy), Color(wc.r, wc.g, wc.b, wc.a * 0.6), 1.0)
	draw_line(Vector2(0.0, 1220.0), Vector2(2400.0, 1220.0), wc, 1.5)
