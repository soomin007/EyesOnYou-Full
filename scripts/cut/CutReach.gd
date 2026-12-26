class_name CutReach
extends Node2D

# VEIL 이 요원의 등에 멘 통신기에서 끊긴 접속함까지 뻗는 하늘빛. 이 빛이 닿으면 접속함이 달린 장치는 VEIL 의 것이 된다.

signal there

const GROW: float = 0.17
const HOLD: float = 0.20
const FADE: float = 0.24
const STEPS: int = 14
const SHORT: float = 0.6                 # 닿지 못하는 빛은 여기까지 간다

var from: Callable = Callable()          # 빛이 나오는 자리를 묻는 곳
var to: Vector2 = Vector2.ZERO
var tint: Color = CutCable.CYAN
var lost: bool = false                   # 닿지 못하고 가다가 흩어진다. 통신 중계소의 송신탑이 막고 있을 때다
var _t: float = 0.0
var _said: bool = false
var _light: Node2D = null

func _ready() -> void:
	z_index = 5
	_light = Fx.canvas(self, _paint)

func _process(delta: float) -> void:
	_t += delta
	_light.queue_redraw()
	if not _said and _t >= GROW:
		_said = true
		if lost:
			var a: Vector2 = from.call()
			Fx.spark_shower(get_parent(), _on_way(a, SHORT), 0.7, tint)
		else:
			there.emit()
	if _t >= GROW + HOLD + FADE:
		queue_free()

# 빛이 가는 길에서 u(0~1) 만큼 온 자리.
func _on_way(a: Vector2, u: float) -> Vector2:
	var bend: Vector2 = (a + to) * 0.5 + Vector2(0.0, -46.0 - 0.10 * absf(to.x - a.x))
	return a.lerp(bend, u).lerp(bend.lerp(to, u), u)

func _paint(ci: Node2D) -> void:
	var a: Vector2 = from.call()
	var grown: float = clampf(_t / GROW, 0.0, 1.0) * (SHORT if lost else 1.0)
	var k: float = 1.0 - clampf((_t - GROW - (0.0 if lost else HOLD)) / FADE, 0.0, 1.0)
	var c: Color = tint
	var was: Vector2 = a
	for i in range(1, STEPS + 1):
		var u: float = grown * float(i) / float(STEPS)
		var p: Vector2 = _on_way(a, u)
		if lost and _t > GROW:                                       # 흩어지면서 줄이 헝클어진다
			p += Vector2(0.0, sin(float(i) * 2.4 + _t * 60.0) * 26.0 * (1.0 - k) * u)
		Fx.thread(ci, was, p, 9.0 * k + 2.0, Color(c.r, c.g, c.b, 0.85 * k), 2.0)
		was = p
	Fx.shape(ci, FxRecipes.K_GLOW, was, Vector2(34.0, 34.0) * (0.6 + k), Color(c.r, c.g, c.b, 0.9 * k))
	Fx.shape(ci, FxRecipes.K_GLOW, a, Vector2(20.0, 20.0), Color(c.r, c.g, c.b, 0.7 * k))
