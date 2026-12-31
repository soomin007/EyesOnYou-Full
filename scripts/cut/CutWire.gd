class_name CutWire
extends Node2D

# 천장의 정비 구멍에서 경비를 내려 주는 강철 줄. 경비의 등에 걸려 있어서, 사람이 허공에서 나타나지 않고 화면 위에서 매달려 내려온다.
# 발이 닿거나 도중에 쓰러지면 고리가 풀리고, 줄은 위로 말려 올라간다.
# 로봇(Enemy.robot)은 줄을 타지 않고 뛰어내려 무릎으로 받는다. 줄을 탄 사람과 같은 때에 닿도록 화면 위에서 그만큼 기다렸다가 떨어진다.

const TOP: float = -112.0                # 줄이 나오는 높이. 화면의 윗변보다 위다
const SLOW: float = 700.0                # 매달려 내려오는 빠르기
const HOOK: Vector2 = Vector2(-7.0, -40.0)      # 발에서 등의 고리까지. 오른쪽을 볼 때의 값이다
const WIND: float = 1300.0               # 풀린 줄이 말려 올라가는 빠르기
const SOFT: float = 0.5                  # 내려선 뒤 이만큼은 몸이 닿아도 아프지 않다. 머리 위로 내려온 경비에게 까닭 없이 다치지 않게 한다
const DARK: Color = Color(0.030, 0.032, 0.038)
const STEEL: Color = Color(0.50, 0.53, 0.58)

var who: Enemy = null
var pace: float = SLOW                   # 떼로 내려오는 무리는 이보다 천천히 내려온다. 매달린 동안에 쏘라는 것이다(StageRush)
var top: float = TOP                     # 줄이 나오는 높이. 위아래로 난 방에서는 화면의 윗변을 따른다
var _top: float = 0.0                    # 줄이 나오는 자리의 x
var _low: Vector2 = Vector2.ZERO         # 줄의 아래 끝
var _was: Vector2 = Vector2.ZERO         # 지난 물리 틱과 이번 물리 틱의 발 자리. 화면에는 그 사이가 보인다
var _now: Vector2 = Vector2.ZERO
var _side: float = 0.0
var _wait: float = INF                   # 로봇이 뛰어내리기까지 남은 시간. INF 면 아직 재지 않았다
var _off: float = -1.0                   # 고리가 풀린 뒤 흐른 시간. 아직 걸려 있으면 음수다

static func of(host: Node, e: Enemy, from: float = TOP) -> CutWire:
	var w := CutWire.new()
	w.top = from
	w.who = e
	w._top = e.global_position.x
	w._side = float(e.dir)
	w._was = e.global_position
	w._now = e.global_position
	w._low = e.global_position + HOOK * Vector2(w._side, 1.0)
	w.z_index = -1                       # 사람의 등 뒤로 지나간다
	w.process_physics_priority = 1       # 적이 움직인 다음에 빠르기를 줄인다
	w.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	w.visible = not e.robot
	host.add_child(w)
	return w

func _physics_process(delta: float) -> void:
	if _off >= 0.0:
		return
	if not is_instance_valid(who) or who.dead:
		_off = 0.0
		return
	who.touch_cd = maxf(who.touch_cd, SOFT)
	if who.is_on_floor():
		_off = 0.0
		if who.robot:
			Fx.land_dust(get_parent(), who.global_position, 1.0)
		return
	if who.robot:
		if is_inf(_wait):
			_wait = _late()
		if _wait > 0.0:
			_wait -= delta
			who.velocity.y = -Enemy.GRAVITY * delta      # 다음 틱에 붙을 빠르기를 미리 뺀다. 그동안 제자리에 떠 있다
		return
	who.velocity.y = minf(who.velocity.y, pace)
	_was = _now
	_now = who.global_position

# 줄을 타고 내려오는 것보다 뛰어내리는 것이 빠른 만큼. 밑에 바닥이 없으면 기다리지 않는다.
func _late() -> float:
	var land: float = INF
	for side: float in [-18.0, 0.0, 18.0]:
		var from := Vector2(who.global_position.x + side, who.global_position.y)
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 1200.0), 1))
		if not hit.is_empty():
			land = minf(land, (hit["position"] as Vector2).y)
	if is_inf(land):
		return 0.0
	var high: float = maxf(land - who.global_position.y, 0.0)
	return _drop_time(high, pace) - _drop_time(high, Enemy.MAX_FALL_SPEED)

# 가만히 있다가 떨어져서 high 만큼 내려오는 데 걸리는 시간. 빠르기는 most 를 넘지 않는다.
static func _drop_time(high: float, most: float) -> float:
	var ramp: float = most * most / (2.0 * Enemy.GRAVITY)
	return sqrt(2.0 * high / Enemy.GRAVITY) if high <= ramp else most / Enemy.GRAVITY + (high - ramp) / most

func _process(delta: float) -> void:
	if _off < 0.0 and is_instance_valid(who):
		_side = lerpf(_side, float(who.dir), 1.0 - exp(-18.0 * delta))
		_low = _was.lerp(_now, Engine.get_physics_interpolation_fraction()) + HOOK * Vector2(_side, 1.0)
	elif _off >= 0.0:
		_off += delta
		_low.y -= WIND * delta
		if _low.y < top:
			queue_free()
	queue_redraw()

func _draw() -> void:
	var a := Vector2(_top, top)
	var pts := PackedVector2Array()
	var free: float = maxf(0.0, _off)
	for i in 13:                         # 풀린 줄은 아래로 갈수록 크게 출렁인다
		var u: float = float(i) / 12.0
		pts.append(a.lerp(_low, u) + Vector2(sin(u * 7.0 - free * 26.0) * 9.0 * u * minf(1.0, free * 9.0), 0.0))
	draw_polyline(pts, DARK, 3.4, true)
	draw_polyline(pts, STEEL, 1.4, true)
	var tip: Vector2 = pts[12]
	draw_rect(Rect2(tip + Vector2(-2.5, -3.0), Vector2(5.0, 7.0)), DARK)
	draw_rect(Rect2(tip + Vector2(-1.5, -2.0), Vector2(1.5, 5.0)), STEEL)
