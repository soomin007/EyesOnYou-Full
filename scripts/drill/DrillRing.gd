class_name DrillRing
extends Node2D

# 보스가 내려칠 자리에 뜨는 붉은 고리. 요원의 발밑을 따라다니는 동안에는 네 토막으로 끊겨서 돌고, 자리가 잠기면 토막이 맞물려
# 굵은 고리 하나가 되면서 바닥이 붉게 찬다. 고리의 크기가 곧 충격이 닿는 반지름이다. 점멸은 없다(광과민).

const FLAT: float = 0.32                 # 바닥에 누운 고리라 납작하게 그린다
const RED := Color(1.0, 0.30, 0.22)

var r: float = 86.0
var k: float = 0.0                       # 잠긴 뒤로 내려칠 때까지(0~1)
var _shut: bool = false
var _t: float = 0.0
var _pop: float = 0.0                    # 잠기는 순간의 튕김(1~0)

func _init() -> void:
	material = Fx.material()
	z_index = 4

# 자리가 잠겼다.
func shut() -> void:
	_shut = true
	_pop = 1.0

func _process(delta: float) -> void:
	_t += delta
	_pop = maxf(0.0, _pop - delta / 0.12)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, FLAT))
	if not _shut:
		var seen: float = clampf(_t / 0.10, 0.0, 1.0)
		Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(r, r) * 1.15, Color(RED.r, RED.g, RED.b, 0.24 * seen))
		for i in 4:
			var a: float = _t * 2.4 + PI * 0.5 * float(i)
			draw_arc(Vector2.ZERO, r, a, a + 0.86, 14, Color(1.0, 0.46, 0.34, 0.85 * seen), 3.6, true)
	else:
		var wide: float = r * (1.0 + 0.16 * _pop)
		var hot := Color(1.0, lerpf(0.30, 0.86, _pop), lerpf(0.22, 0.72, _pop), 1.0)
		Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(wide, wide) * 1.30, Color(RED.r, RED.g * 0.5, RED.b * 0.5, 0.55 + 0.35 * k))
		draw_arc(Vector2.ZERO, wide, 0.0, TAU, 56, hot, 7.0, true)
		draw_arc(Vector2.ZERO, wide * 0.56, 0.0, TAU, 40, Color(hot.r, hot.g, hot.b, 0.55), 3.4, true)
		for i in 4:
			var v := Vector2.from_angle(PI * 0.25 + PI * 0.5 * float(i))
			draw_line(v * wide * 0.66, v * wide * 1.0, hot, 6.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
