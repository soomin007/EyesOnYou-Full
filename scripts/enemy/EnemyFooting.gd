class_name EnemyFooting
extends RefCounted

# 교전 중인 적이 층을 옮기는 발. 발판으로 뛰어오르고, 발판을 뚫고 내려서고, 끝에서 뛰어내린다.
# 행동 객체가 하나씩 들고 있다가 요원이 다른 높이에 있을 때 seek 를 부른다. 옮기는 동안에는 tick 이 걸음을 맡는다.
#
# 뛰기 전에 반드시 웅크린다. 요원은 웅크림을 보고 어디로 올지 짐작하고 자리를 뜰 수 있다.
# 요원에게서 LAND_GAP 안쪽으로는 내려서지 않는다. 머리 위로 떨어지면 요원과 한 몸으로 겹쳐 보이기 때문이다.

enum Step { NONE, CROUCH, AIR }

const CROUCH_TIME: float = 0.25      # 뛰기 전 웅크리는 시간
const MIN_CLIMB: float = 26.0        # 이보다 낮은 턱은 층이 다른 것으로 치지 않는다
const MAX_CLIMB: float = 170.0       # 이 게임의 발판 사이 높이 차 열에 아홉이 이 안에 있다
const CLEAR_ABOVE: float = 18.0      # 발판보다 이만큼 더 솟았다가 내려앉는다
const MAX_DROP: float = 420.0        # 이보다 깊으면 바닥이 없는 것으로 보고 내려가지 않는다
const LAND_GAP: float = 110.0        # 요원과 이만큼 떨어진 곳에만 내려선다
const HEAD: float = 56.0             # 발에서 머리 위까지
const FOOT_HALF: float = 13.0        # 내려설 자리의 좌우로 이만큼 바닥이 있어야 한다
const TAKEN_COST: float = 12.0       # 어두운 방에서만 쓴다. 다른 적이 서 있는 자리는 높이가 이만큼 더 어긋난 것으로 셈한다
const RETRY: float = 0.45            # 길을 못 찾으면 이만큼 뒤에 다시 찾는다
const REST: float = 0.9              # 한 번 옮긴 뒤 다시 옮기기까지. 위아래로 쉴 새 없이 뛰어다니지 않게 한다
const AIR_LIMIT: float = 1.6         # 무언가에 걸려 내려앉지 못할 때 손을 놓는 시간
const HOLE_TIME: float = 0.35        # 딛고 있던 발판을 통과하는 동안 그 발판을 없는 것으로 치는 시간
const OVER_UP: float = 40.0          # 요원을 뛰어넘을 때 발판보다 이만큼 높이 솟는다(CLEAR_ABOVE 를 더한 만큼 뜬다)
const OVER_PAST: Array[float] = [130.0, 165.0, 100.0, -84.0, -70.0, -58.0]      # 요원을 지나 이만큼 떨어진 데에 내려선다. 음수는 넘지 않고 요원의 앞에 내려서는 것이다
const OVER_PACE: float = 420.0       # 이보다 빨리 날아가야 닿으면 뛰지 않는다
const REACH: Array[float] = [0.0, 40.0, -40.0, 80.0, -80.0, 120.0, -120.0, 160.0, -160.0]   # 뛰어오를 자리를 찾는 좌우 거리

var e: Enemy = null
var land_gap: float = LAND_GAP       # 위에서 오래 내려다보기만 한 적은 요원에게 더 가까이 내려선다(PatrolBehavior.perched)
var leaps: float = 0.0               # 요원보다 이만큼 낮은 데서도 뛰어서 쏠 수 있다(EnemyLeap). 0 이면 높이가 가까울수록 좋은 자리로 친다
var step: int = Step.NONE
var _t: float = 0.0
var _rest: float = 0.0
var _over_t: float = 0.0             # 뛰어넘을 길을 다시 찾을 때까지
var _vx: float = 0.0
var _rise: float = 0.0               # 0보다 크면 뛰어오를 높이, 0이면 발판을 뚫고 내려간다
var _hole: PhysicsBody2D = null
var _hole_t: float = 0.0

func _init(owner: Enemy) -> void:
	e = owner

func crouching() -> bool:
	return step == Step.CROUCH

# 층을 옮기는 중이면 걸음까지 정하고 true 를 준다. 중력을 더한 뒤, move_and_slide 앞에서 부른다.
func tick(delta: float) -> bool:
	_rest = maxf(_rest - delta, 0.0)
	_over_t = maxf(_over_t - delta, 0.0)
	_mend_hole(delta)
	match step:
		Step.CROUCH:
			e.velocity.x = 0.0
			_t -= delta
			if _t <= 0.0:
				_leave()
			return true
		Step.AIR:
			e.velocity.x = _vx
			_t += delta
			if (_t > 0.08 and e.is_on_floor()) or _t > AIR_LIMIT:
				step = Step.NONE
				_rest = REST
				e.origin_x = e.global_position.x
				return false
			return true
	return false

# 요원이 선 높이(target_y)에 가까운 층으로 옮길 길을 찾는다. 찾으면 웅크리기 시작하고 true. 요원에게서 far 보다 먼 자리에는 오르지 않는다.
func seek(target_y: float, p: Node2D, far: float = INF) -> bool:
	if step != Step.NONE or _rest > 0.0 or e.post or not e.is_on_floor():
		return false
	var diff: float = target_y - e.global_position.y
	if diff < -MIN_CLIMB:
		var perch: Vector2 = _find_perch(target_y, p, far)
		if perch != Vector2.INF:
			_rise = e.global_position.y - perch.y
			_vx = (perch.x - e.global_position.x) / _air_time(_rise)
			return _crouch()
	elif diff > MIN_CLIMB and _can_sink(target_y, p):
		_rise = 0.0
		_vx = 0.0
		return _crouch()
	_rest = RETRY
	return false

# 요원의 바로 위에 서서 내려다보기만 하던 적이 요원의 머리를 넘어 반대쪽에 내려선다. 걸어서 내려서면 요원의 머리에 부딪히므로
# 갈 데가 없어서, 차 뒤에 붙은 요원을 지붕에서 지켜보기만 했다(2026-12-31). 뛰기 전에 웅크리고, 요원의 키보다 높이 지나간다.
# 차와 차 사이처럼 좁아서 넘어갈 데가 없으면 요원의 앞에 바로 뛰어내린다.
func leap_over(target_y: float, p: Node2D) -> bool:
	if step != Step.NONE or _over_t > 0.0 or e.post or not e.is_on_floor():
		return false
	_over_t = RETRY
	var from: Vector2 = e.global_position
	var top: float = from.y - OVER_UP - CLEAR_ABOVE
	var way: float = 1.0 if p.global_position.x >= from.x else -1.0
	for past: float in OVER_PAST:
		var x: float = p.global_position.x + way * past
		if (x - from.x) * way < FOOT_HALF:
			continue                         # 제 발밑이거나 등 뒤다
		var land: Vector2 = _ray(Vector2(x, top), Vector2(x, target_y + MIN_CLIMB))
		if land == Vector2.INF or land.y < target_y - MIN_CLIMB or not _flat_at(x - FOOT_HALF, land.y) or not _flat_at(x + FOOT_HALF, land.y):
			continue
		var pace: float = (x - from.x) / (sqrt(2.0 * (from.y - top) / Enemy.GRAVITY) + sqrt(2.0 * (land.y - top) / Enemy.GRAVITY))
		if absf(pace) > OVER_PACE or not e.is_clear(Vector2(from.x, from.y - 20.0), Vector2(from.x, top - HEAD)) or not e.is_clear(Vector2(from.x, top - HEAD), Vector2(x, top - HEAD)):
			continue
		_rise = OVER_UP
		_vx = pace
		return _crouch()
	return false

# 발판 끝에서 걸어 내려가도 되는가. 요원이 아래에 있고, 떨어질 곳이 보이고, 요원 머리 위가 아닐 때만이다.
func may_step_off(way: int, target_y: float, p: Node2D) -> bool:
	if e.post or target_y - e.global_position.y < MIN_CLIMB:
		return false
	var x: float = e.global_position.x + float(way) * Enemy.EDGE_LOOKAHEAD_X
	var land: Vector2 = _ray(Vector2(x, e.global_position.y - 6.0), Vector2(x, e.global_position.y + MAX_DROP))
	return land != Vector2.INF and land.y <= target_y + maxf(MIN_CLIMB, leaps) and absf(x + float(way) * 40.0 - p.global_position.x) > land_gap

# 그쪽으로 한 걸음 나가면 요원보다 낮은 곳으로 내려서는가. 그러면 곧바로 같은 발판으로 다시 뛰어올라, 오르내리기만 되풀이한다.
# Enemy.has_ground_ahead 는 발밑 74px 까지를 이어진 바닥으로 보므로 낮은 발판과 엄폐의 끝을 알아보지 못한다.
func drops_under(way: int, target_y: float) -> bool:
	var from := Vector2(e.global_position.x + float(way) * Enemy.EDGE_LOOKAHEAD_X, e.global_position.y - 6.0)
	var land: Vector2 = _ray(from, Vector2(from.x, e.global_position.y + MAX_DROP))
	var deep: float = maxf(MIN_CLIMB, leaps) if target_y - e.global_position.y > PatrolBehavior.LEVEL_DY else MIN_CLIMB      # 너무 높아 쏘지 못하는 적은 뛰어서 쏠 수 있는 데까지 내려간다
	return land == Vector2.INF or land.y > maxf(e.global_position.y, target_y) + deep

func step_off(vx: float) -> void:
	step = Step.AIR
	_t = 0.0
	_vx = vx

func _crouch() -> bool:
	step = Step.CROUCH
	_t = CROUCH_TIME
	if absf(_vx) > 1.0:
		e.dir = 1 if _vx > 0.0 else -1
	return true

func _leave() -> void:
	step = Step.AIR
	_t = 0.0
	if _rise > 0.0:
		e.velocity.y = -sqrt(2.0 * Enemy.GRAVITY * (_rise + CLEAR_ABOVE))
		return
	_hole = _floor_body()
	if _hole == null:
		step = Step.NONE
		return
	_hole_t = HOLE_TIME
	e.add_collision_exception_with(_hole)
	e.position.y += 2.0
	e.velocity.y = 80.0

func _air_time(rise: float) -> float:
	return sqrt(2.0 * (rise + CLEAR_ABOVE) / Enemy.GRAVITY) + sqrt(2.0 * CLEAR_ABOVE / Enemy.GRAVITY)

# 뛰어오를 자리. 닿을 수 있는 자리 가운데 요원과 높이가 가장 가까운 곳을 고른다.
func _find_perch(target_y: float, p: Node2D, far: float) -> Vector2:
	var from: Vector2 = e.global_position
	var best := Vector2.INF
	var best_off: float = absf(target_y - from.y) - MIN_CLIMB * 0.5
	for dx in REACH:
		var x: float = from.x + dx
		var away: float = absf(x - p.global_position.x)
		if away < LAND_GAP or away > far:
			continue
		var top: Vector2 = _ray(Vector2(x, from.y - MAX_CLIMB), Vector2(x, from.y - MIN_CLIMB))
		if top == Vector2.INF or absf(target_y - top.y) >= best_off or not _useful(top.y, target_y):
			continue
		var busy: bool = e.behavior.taken(top)
		if busy and not NightRules.on:
			continue                         # 꽉 찬 발판으로는 뛰어오르지 않는다. 올라가면 먼저 온 사람과 한 몸으로 겹쳐 선다
		var off: float = absf(target_y - top.y) + (TAKEN_COST if busy else 0.0)
		if off < best_off and _flat_at(top.x - FOOT_HALF, top.y) and _flat_at(top.x + FOOT_HALF, top.y):
			best = top
			best_off = off
	return best

# 그 높이에 오르면 쏠 수 있는가. 요원보다 30px 넘게 높은 발판에서는 총알이 머리 위로 지나가므로, 뛰어서 쏠 줄 아는 적은 그런 데로 오르지 않는다.
# 지금 자리에서도 뛰어서 쏠 수 있으면 요원과 높이가 같은 데로만 옮긴다.
func _useful(y: float, target_y: float) -> bool:
	if leaps <= 0.0:
		return true
	if y < target_y - PatrolBehavior.LEVEL_DY:
		return false
	return absf(y - target_y) <= PatrolBehavior.LEVEL_DY or e.global_position.y - target_y > leaps

func _flat_at(x: float, y: float) -> bool:
	return _ray(Vector2(x, y - 8.0), Vector2(x, y + 8.0)) != Vector2.INF

# 딛고 있는 발판을 뚫고 내려갈 수 있는가. 바닥은 못 뚫고, 요원이 있는 층보다 더 아래로는 가지 않는다.
func _can_sink(target_y: float, p: Node2D) -> bool:
	if _floor_body() == null or absf(e.global_position.x - p.global_position.x) < land_gap:
		return false
	var at: Vector2 = e.global_position
	var land: Vector2 = _ray(at + Vector2(0.0, 30.0), at + Vector2(0.0, MAX_DROP))
	return land != Vector2.INF and land.y <= target_y + maxf(MIN_CLIMB, leaps)

# 발밑의 뚫을 수 있는 발판. 움직이는 발판과 맨바닥은 아니다.
func _floor_body() -> PhysicsBody2D:
	var q := PhysicsRayQueryParameters2D.create(e.global_position + Vector2(0.0, -6.0), e.global_position + Vector2(0.0, 12.0), 1)
	q.exclude = [e.get_rid()]
	var hit: Dictionary = e.get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return null
	var body := hit["collider"] as PhysicsBody2D
	if body == null or not body.is_in_group("platform") or body.is_in_group("moving_platform"):
		return null
	return body

func _mend_hole(delta: float) -> void:
	if _hole_t <= 0.0:
		return
	_hole_t -= delta
	if _hole_t <= 0.0:
		if is_instance_valid(_hole):
			e.remove_collision_exception_with(_hole)
		_hole = null

func _ray(from: Vector2, to: Vector2) -> Vector2:
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	q.exclude = [e.get_rid()]
	var hit: Dictionary = e.get_world_2d().direct_space_state.intersect_ray(q)
	return Vector2.INF if hit.is_empty() else hit["position"] as Vector2
