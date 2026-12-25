class_name DrillCircle
extends Node2D

# 터지려는 보스를 둘러싼 붉은 원. 보스를 따라다니다가, 멈춰 서서 터지기 직전에 굵어지며 잠긴다. 이 안에 있으면 다친다.
# 내려치기의 붉은 고리(DrillRing)와 같은 말을 쓴다: 따라다니는 동안은 끊긴 줄이고, 잠기면 이어진 줄이다.

const TINT: Color = Color(1.0, 0.24, 0.17)

var boss: DrillBoss = null
var _t: float = 0.0

func _ready() -> void:
	z_index = 5
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(boss):
		position = boss.shown_at()
		queue_redraw()

func _draw() -> void:
	if not is_instance_valid(boss):
		return
	var r: float = DrillBoss.BLAST
	var shut: float = clampf(1.0 - boss.act_t / DrillBoss.HOLD_T, 0.0, 1.0)
	if boss.act_t > DrillBoss.HOLD_T:
		for i in 6:
			var a: float = _t * 1.3 + TAU * float(i) / 6.0
			draw_arc(Vector2.ZERO, r, a, a + TAU / 6.0 * 0.66, 22, Color(TINT, 0.80), 3.0, true)
		return
	draw_circle(Vector2.ZERO, r, Color(TINT, 0.10 + 0.26 * shut))
	draw_circle(Vector2.ZERO, r * shut, Color(TINT, 0.20))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 96, Color(1.0, 0.55, 0.46, 1.0), 6.0, true)
