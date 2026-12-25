class_name CutReach
extends Node2D

# VEIL 이 요원의 등에 멘 통신기에서 끊긴 접속함까지 뻗는 하늘빛. 이 빛이 닿으면 접속함이 달린 장치는 VEIL 의 것이 된다.

signal there

const GROW: float = 0.17
const HOLD: float = 0.20
const FADE: float = 0.24
const STEPS: int = 14

var from: Callable = Callable()          # 빛이 나오는 자리를 묻는 곳
var to: Vector2 = Vector2.ZERO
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
		there.emit()
	if _t >= GROW + HOLD + FADE:
		queue_free()

func _paint(ci: Node2D) -> void:
	var a: Vector2 = from.call()
	var bend: Vector2 = (a + to) * 0.5 + Vector2(0.0, -46.0 - 0.10 * absf(to.x - a.x))
	var grown: float = clampf(_t / GROW, 0.0, 1.0)
	var k: float = 1.0 - clampf((_t - GROW - HOLD) / FADE, 0.0, 1.0)
	var c: Color = CutCable.CYAN
	var was: Vector2 = a
	for i in range(1, STEPS + 1):
		var u: float = grown * float(i) / float(STEPS)
		var p: Vector2 = a.lerp(bend, u).lerp(bend.lerp(to, u), u)
		Fx.thread(ci, was, p, 9.0 * k + 2.0, Color(c.r, c.g, c.b, 0.85 * k), 2.0)
		was = p
	Fx.shape(ci, FxRecipes.K_GLOW, was, Vector2(34.0, 34.0) * (0.6 + k), Color(c.r, c.g, c.b, 0.9 * k))
	Fx.shape(ci, FxRecipes.K_GLOW, a, Vector2(20.0, 20.0), Color(c.r, c.g, c.b, 0.7 * k))
