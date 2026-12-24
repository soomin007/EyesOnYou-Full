class_name VeilEye
extends Control

# 화면 오른쪽 위에서 요원을 지켜보는 VEIL 의 눈. 제목 화면의 렌즈와 같은 물건이다.
# 통은 가만히 있고 눈동자만 움직인다. 평소에는 요원을 따라보다가, 적을 새로 짚거나 말로 알릴 때는 그쪽을 재빨리 보고 돌아온다.
# 누가 공격하려 하면 그 적을 놓치지 않고 노려보며 눈동자가 조여든다. 말을 꺼낼 때 한 번 깜빡인다. 번쩍이지 않는다.
# 표시가 "화면에 뜨는 것"이 아니라 "VEIL 이 보고 짚는 것"으로 읽히게 하려고 눈과 표시를 같은 순간에 움직인다(2026-12-24).
# VEIL 의 시야가 무너지면(GameState.veil_degraded) 빛이 약해지고, 가끔 신호가 끊겨 눈동자가 잠깐 사라진다. 전파 방해 속에서는 초점을 잃고 헤맨다.

const TONE: Color = Color(0.46, 0.86, 1.0)
const GAZE_SPEED: float = 3.0
const SNAP_SPEED: float = 16.0            # 적을 볼 때 눈동자가 옮겨 가는 빠르기
const LID_T: float = 0.17                 # 한 번 깜빡이는 시간

# 지금 보고 있는 것. VeilSight 와 자막이 적는다. 화면 좌표다.
static var _look_at: Vector2 = Vector2.ZERO
static var _look_t: float = 0.0           # 그쪽을 보고 있을 남은 시간
static var _alarm: float = 0.0            # 공격이 임박한 적을 보고 있는 정도(0~1)
static var _lost: float = 0.0             # 전파 방해로 앞이 안 보이는 정도(0~1)
static var _blink: float = 0.0            # 깜빡임의 남은 시간

var _tight: float = 0.0                   # 눈동자가 조여든 정도
var _idle: float = 4.0                    # 다음에 저절로 깜빡일 때까지
var _lid: float = 0.0

var _iris: Node2D = null
var _shade: Node2D = null                 # 눈꺼풀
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
	_shade = Node2D.new()
	_shade.draw.connect(_draw_lids)
	add_child(_shade)
	resized.connect(func() -> void:
		_iris.position = size * 0.5
		_iris.queue_redraw())
	_iris.position = size * 0.5

# VEIL 이 화면의 한 곳을 본다. alarm 이면 공격이 임박한 것을 노려본다.
static func glance(at: Vector2, hold: float, alarm: bool = false) -> void:
	_look_at = at
	_look_t = maxf(_look_t, hold)
	if alarm:
		_alarm = 1.0

static func blink() -> void:
	_blink = LID_T

static func lose(how_much: float) -> void:
	_lost = how_much

func _exit_tree() -> void:
	_look_t = 0.0
	_alarm = 0.0
	_lost = 0.0

func _r() -> float:
	return minf(size.x, size.y) * 0.5 - 2.0

func _process(delta: float) -> void:
	if GameState.veil_degraded != _weak:
		_weak = GameState.veil_degraded
		queue_redraw()
		_iris.queue_redraw()
	var want: Vector2 = Vector2.ZERO
	var here: Vector2 = get_global_transform_with_canvas() * (size * 0.5)
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var speed: float = GAZE_SPEED
	_look_t = maxf(0.0, _look_t - delta)
	_alarm = move_toward(_alarm, 0.0, delta * 3.0)
	if _lost > 0.35:
		# 앞이 안 보인다. 눈동자가 가운데 언저리를 천천히 더듬는다
		var t: float = Time.get_ticks_msec() * 0.001
		want = Vector2(sin(t * 1.7) + 0.6 * sin(t * 2.9), 0.7 * sin(t * 2.3)) * _r() * 0.13
	elif _look_t > 0.0 or (p != null and is_instance_valid(p)):
		var to: Vector2 = (_look_at if _look_t > 0.0 else p.get_global_transform_with_canvas().origin) - here
		want = to.normalized() * _r() * (0.30 if _look_t > 0.0 else 0.26) * clampf(to.length() / 260.0, 0.0, 1.0)
		if _look_t > 0.0:
			speed = SNAP_SPEED
	_tight = lerpf(_tight, maxf(_alarm, 0.35 if _look_t > 0.0 else 0.0), 1.0 - exp(-delta * 14.0))
	_iris.scale = Vector2.ONE * (1.0 - 0.17 * _tight + 0.10 * _lost)
	_iris.modulate = Color.WHITE.lerp(Color(0.52, 0.56, 0.66, 0.75), _lost)
	_idle -= delta
	if _idle <= 0.0:
		_idle = _rng.randf_range(3.6, 8.0)
		blink()
	_blink = maxf(0.0, _blink - delta)
	var lid: float = sin(PI * _blink / LID_T)
	if absf(lid - _lid) > 0.01:
		_lid = lid
		_shade.queue_redraw()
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
	_iris.position = _iris.position.lerp(size * 0.5 + want, 1.0 - exp(-delta * speed))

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

# 위아래에서 닫히는 조리개. 통의 안쪽 원을 벗어나지 않는다.
func _draw_lids() -> void:
	if _lid <= 0.01:
		return
	var c: Vector2 = size * 0.5
	var r: float = _r() * 0.74
	for up in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for k in 19:
			pts.append(c + Vector2(cos(PI * k / 18.0), up * sin(PI * k / 18.0)) * r)
		for k in 19:
			var x: float = -cos(PI * k / 18.0)
			pts.append(c + Vector2(x * r, up * sin(PI * k / 18.0) * r * (1.0 - _lid)))
		_shade.draw_colored_polygon(pts, Color(0.030, 0.046, 0.060))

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
