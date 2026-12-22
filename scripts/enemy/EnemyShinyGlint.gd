class_name EnemyShinyGlint
extends Node2D
# 원래 Enemy.gd 내부 클래스(_ShinyGlint), 2026-12-22 분리.
# Enemy._ready 가 황금 개체에 붙인다. 원점은 발밑이고 드론은 몸 가운데다.
# 황금 글린트 · 몸통 위 가산 혼합(ADD) 금빛 워시 + 주기적 사선 스윕. modulate는 곱셈이라
# 붉은 유니폼이 금색이 될 수 없다(빨강×금=주황) · 가산이라야 어떤 바탕색 위에서도 노랗게 뜬다.

var t: float = 0.0
# 몸통 워시 영역 · 지면형(발 원점) 기본. 드론 등 중심 원점 개체는 스폰 측에서 교체.
var body_rect: Rect2 = Rect2(-13.0, -46.0, 26.0, 44.0)

func _ready() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(t * 3.0)
	var a: float = lerp(0.14, 0.26, pulse)
	draw_rect(body_rect, Color(0.95, 0.72, 0.18, a), true)
	# 사선 글린트 스윕 · 금속 광택처럼 1.6s마다 몸통을 훑는 밝은 금띠.
	var ph: float = fmod(t, 1.6) / 1.6
	if ph < 0.35:
		var k: float = ph / 0.35
		var x: float = lerp(body_rect.position.x - 3.0, body_rect.end.x + 3.0, k)
		var ga: float = 0.55 * (1.0 - absf(k - 0.5) * 2.0)
		draw_line(Vector2(x - 6.0, body_rect.position.y - 2.0), Vector2(x + 6.0, body_rect.end.y + 2.0), Color(1.0, 0.95, 0.55, ga), 3.0)
