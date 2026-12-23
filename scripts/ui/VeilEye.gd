class_name VeilEye
extends Control

# 화면 오른쪽 위에서 요원을 지켜보는 VEIL 의 눈. 제목 화면의 렌즈와 같은 물건이다.
# 통은 가만히 있고 눈동자만 요원이 있는 쪽으로 천천히 움직인다. 번쩍이지 않는다.
# VEIL 의 시야가 무너지면(GameState.veil_degraded) 빛이 약해지고, 가끔 신호가 끊겨 눈동자가 잠깐 사라진다.

const TONE: Color = Color(0.46, 0.86, 1.0)
const GAZE_SPEED: float = 3.0

var _iris: Node2D = null
var _weak: bool = false
var _drop_t: float = 0.0
var _next_t: float = 0.8
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 7
	_weak = GameState.veil_degraded
	_iris = Node2D.new()
	_iris.draw.connect(_draw_iris)
	add_child(_iris)
	resized.connect(func() -> void:
		_iris.position = size * 0.5
		_iris.queue_redraw())
	_iris.position = size * 0.5

func _r() -> float:
	return minf(size.x, size.y) * 0.5 - 2.0

func _process(delta: float) -> void:
	if GameState.veil_degraded != _weak:
		_weak = GameState.veil_degraded
		queue_redraw()
		_iris.queue_redraw()
	var want: Vector2 = Vector2.ZERO
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if p != null and is_instance_valid(p):
		var to: Vector2 = p.get_global_transform_with_canvas().origin - (get_global_transform_with_canvas() * (size * 0.5))
		want = to.normalized() * _r() * 0.26 * clampf(to.length() / 260.0, 0.0, 1.0)
	if _weak:
		_next_t -= delta
		if _next_t <= 0.0:
			_drop_t = _rng.randf_range(0.09, 0.20)
			_next_t = _rng.randf_range(0.7, 2.2)
			want += Vector2(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-3.0, 3.0))
			_iris.position = size * 0.5 + want
		_drop_t = maxf(0.0, _drop_t - delta)
		_iris.visible = _drop_t <= 0.0
	elif not _iris.visible:
		_iris.visible = true
	_iris.position = _iris.position.lerp(size * 0.5 + want, 1.0 - exp(-delta * GAZE_SPEED))

func _tone(a: float) -> Color:
	return Color(TONE.r, TONE.g, TONE.b, a * (0.45 if _weak else 1.0))

func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = _r()
	draw_circle(c, r, Color(0.020, 0.027, 0.036, 0.92), true, -1.0, true)
	draw_arc(c, r * 0.92, 0.0, TAU, 56, _tone(0.78), 3.25, true)
	draw_arc(c, r * 0.76, 0.0, TAU, 48, _tone(0.26), 2.25, true)
	for k in 12:
		var d: Vector2 = Vector2.from_angle(TAU * float(k) / 12.0)
		draw_line(c + d * r * (0.78 if k % 3 == 0 else 0.84), c + d * r * 0.90, _tone(0.55 if k % 3 == 0 else 0.30), 2.25, true)

func _draw_iris() -> void:
	var r: float = _r()
	for k in 4:
		_iris.draw_circle(Vector2.ZERO, r * (0.72 - 0.07 * k), _tone(0.045), true, -1.0, true)
	_iris.draw_circle(Vector2.ZERO, r * 0.46, _tone(1.0).darkened(0.42), true, -1.0, true)
	for k in 28:
		var d: Vector2 = Vector2.from_angle(TAU * float(k) / 28.0)
		_iris.draw_line(d * r * 0.22, d * r * (0.44 if k % 2 == 0 else 0.38), _tone(0.60 if k % 2 == 0 else 0.34), 2.25, true)
	_iris.draw_arc(Vector2.ZERO, r * 0.46, 0.0, TAU, 40, _tone(0.95), 2.65, true)
	_iris.draw_circle(Vector2.ZERO, r * 0.20, Color(0.01, 0.03, 0.05), true, -1.0, true)
	_iris.draw_circle(Vector2(-r * 0.15, -r * 0.17), r * 0.085, Color(1, 1, 1, 0.88 if not _weak else 0.35), true, -1.0, true)
