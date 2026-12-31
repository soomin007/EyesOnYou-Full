class_name EnemyFooting
extends RefCounted

# 교전 중인 적이 층을 옮기는 발. 발판으로 뛰어오르고, 발판을 뚫고 내려서고, 끝에서 뛰어내린다.
# 행동 객체가 하나씩 들고 있다가 요원이 다른 높이에 있을 때 seek 를 부른다. 옮기는 동안에는 tick 이 걸음을 맡는다.
#
# 뛰기 전에 반드시 웅크린다. 요원은 웅크림을 보고 어디로 올지 짐작하고 자리를 뜰 수 있다.
# 사람은 요원의 한 번 점프만큼만 뛴다. 그보다 높은 발판에는 줄을 쏘아 걸고 끌려 올라간다(EnemyWire). 그동안은 총을 겨누지 못한다.
# 전에는 모두 170px 을 제자리에서 뛰어올랐다. 사람 키의 세 배라 말이 안 돼 보인다는 말을 들었다(2026-12-31). 로봇(Enemy.robot)만 다리의 불꽃으로 그렇게 뛴다.
# 요원에게서 LAND_GAP 안쪽으로는 내려서지 않는다. 머리 위로 떨어지면 요원과 한 몸으로 겹쳐 보이기 때문이다.

enum Step { NONE, CROUCH, AIR, WIRE }

const CROUCH_TIME: float = 0.25      # 뛰기 전 웅크리는 시간
const MIN_CLIMB: float = 26.0        # 이보다 낮은 턱은 층이 다른 것으로 치지 않는다
const MAX_CLIMB: float = 170.0       # 이 게임의 발판 사이 높이 차 열에 아홉이 이 안에 있다
const MAN_CLIMB: float = 86.0        # 사람이 발로 뛰어오르는 높이. CLEAR_ABOVE 를 더하면 요원의 한 번 점프(104)와 같다
const WIRE_CLIMB: float = 192.0      # 줄이 닿는 높이
const THROW_TIME: float = 0.36       # 팔을 들고 고리를 쏘아 걸 때까지
const FLY_TIME: float = 0.15         # 그 가운데 고리가 날아가는 시간
const HAUL: Vector2 = Vector2(0.62, 0.88)      # 끌려 올라가는 시간. MAN_CLIMB 만큼 오를 때와 WIRE_CLIMB 만큼 오를 때
const WIRE_GAP: float = 84.0         # 줄로 오를 때는 요원에게 이만큼까지 가까이 올라선다. 오르는 데 1초가 걸려서 요원이 먼저 쏘거나 비킬 수 있다
const WALK_STEP: float = 16.0        # 오를 발판의 밑을 이 간격으로 찾는다
const WALK_FAR: float = 480.0        # 그리고 이만큼 떨어진 데까지 찾는다
const IN_RANGE: float = PatrolBehavior.FIRE_RANGE - 16.0      # 올라선 데서 쏠 수 있는 거리
const HAUL_PACE: float = 460.0       # 끌려 올라가는 몸이 이보다 빨라지지 않는다. 무언가에 걸렸다가 풀릴 때 튀지 않게 한다
const LOOSE: float = 26.0            # 발이 고리의 밑으로 이만큼까지 올라오면 고리를 푼다. 몸이 발판 위에 있는데 줄이 밑에 매달려 있으면 어색하다
const EDGE_FAR: float = 180.0        # 고리를 걸 발판의 끝을 이만큼 안에서 찾는다
const ASIDE: float = 14.0            # 발판의 끝에서 이만큼 바깥으로 매달려 올라간다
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
var hook: Vector2 = Vector2.ZERO     # 고리를 건 자리. 그림(HumanRig.hang)도 읽는다
var hauled: float = 0.0              # 끌려 올라간 정도(0~1). 이것도 그림이 읽는다
var _wire: EnemyWire = null
var _from: Vector2 = Vector2.ZERO    # 끌려 올라가기 시작한 자리
var _land: Vector2 = Vector2.INF     # 줄을 타고 올라설 자리. INF 이면 줄을 쓰지 않고 뛴다
var _under: float = INF              # 오르려고 걸어가는 자리
var _under_t: float = 0.0
var _hole: PhysicsBody2D = null
var _hole_t: float = 0.0

func _init(owner: Enemy) -> void:
	e = owner

func crouching() -> bool:
	return step == Step.CROUCH and _land == Vector2.INF

# 줄을 쏘거나 줄에 매달려 있는가
var roping: bool:
	get: return step == Step.WIRE or (step == Step.CROUCH and _land != Vector2.INF)

# 맞거나 눈이 부셔서 하던 일을 놓쳤다. 매달려 있었으면 떨어진다.
func let_go() -> void:
	if not roping:
		return
	_unhook()
	_rest = REST
	step = Step.AIR if not e.is_on_floor() else Step.NONE
	_t = 0.0
	_vx = 0.0

func _unhook() -> void:
	_land = Vector2.INF
	if is_instance_valid(_wire):
		_wire.free = true
	_wire = null

# 층을 옮기는 중이면 걸음까지 정하고 true 를 준다. 중력을 더한 뒤, move_and_slide 앞에서 부른다.
func tick(delta: float) -> bool:
	_rest = maxf(_rest - delta, 0.0)
	_over_t = maxf(_over_t - delta, 0.0)
	_mend_hole(delta)
	match step:
		Step.CROUCH:
			e.velocity.x = 0.0
			_t -= delta
			if _wire != null:
				_wire.out = clampf(1.0 - _t / FLY_TIME, 0.0, 1.0)
			if _t <= 0.0:
				_leave()
			return true
		Step.WIRE:
			_t += delta
			hauled = clampf(_t / lerpf(HAUL.x, HAUL.y, clampf(inverse_lerp(MAN_CLIMB, WIRE_CLIMB, _from.y - _land.y), 0.0, 1.0)), 0.0, 1.0)
			if is_instance_valid(_wire) and e.global_position.y <= hook.y + LOOSE:
				_wire.free = true        # 손이 고리를 지났다. 나머지는 발판을 짚고 넘어선다
			e.velocity = ((_hauled_to(hauled) - e.global_position) / delta).limit_length(HAUL_PACE)
			if hauled >= 1.0:
				_unhook()
				step = Step.AIR
				_t = 0.0
				_vx = 0.0
				e.velocity = Vector2.ZERO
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
			if _rise > MAN_CLIMB and not e.robot:
				return _throw(perch, p)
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
	return land != Vector2.INF and land.y <= target_y + _depth() and absf(x + float(way) * 40.0 - p.global_position.x) > land_gap

# 요원이 총이 닿지 않는 데에 있을 때 발판의 끝에서 내려가도 되는가. 내려선 데서 요원의 높이로 도로 올라올 수 있어야 한다.
# 전에는 옆 발판의 요원을 끝에 서서 바라보기만 했다.
func may_go_down(way: int, target_y: float) -> bool:
	if e.post or leaps <= 0.0 or e.has_ground_ahead(way):
		return false
	var x: float = e.global_position.x + float(way) * Enemy.EDGE_LOOKAHEAD_X
	var land: Vector2 = _ray(Vector2(x, e.global_position.y - 6.0), Vector2(x, e.global_position.y + MAX_DROP))
	return land != Vector2.INF and land.y <= target_y + _depth()

# 그쪽으로 한 걸음 나가면 요원보다 낮은 곳으로 내려서는가. 그러면 곧바로 같은 발판으로 다시 뛰어올라, 오르내리기만 되풀이한다.
# Enemy.has_ground_ahead 는 발밑 74px 까지를 이어진 바닥으로 보므로 낮은 발판과 엄폐의 끝을 알아보지 못한다.
func drops_under(way: int, target_y: float) -> bool:
	var from := Vector2(e.global_position.x + float(way) * Enemy.EDGE_LOOKAHEAD_X, e.global_position.y - 6.0)
	var land: Vector2 = _ray(from, Vector2(from.x, e.global_position.y + MAX_DROP))
	var deep: float = _depth() if target_y - e.global_position.y > PatrolBehavior.LEVEL_DY else MIN_CLIMB      # 너무 높아 쏘지 못하는 적은 뛰어서 쏠 수 있는 데까지 내려간다
	return land == Vector2.INF or land.y > maxf(e.global_position.y, target_y) + deep

func step_off(vx: float) -> void:
	step = Step.AIR
	_t = 0.0
	_vx = vx

# 줄을 쏜다. 고리는 perch 가 있는 발판의 가까운 끝에 걸고, 끝이 멀면 perch 의 바로 앞턱에 건다.
func _throw(perch: Vector2, p: Node2D) -> bool:
	hook = perch
	_land = perch
	var near: float = 1.0 if e.global_position.x >= perch.x else -1.0
	var best: float = EDGE_FAR
	for way: float in [near, -near]:
		var x: float = perch.x
		while absf(x - perch.x) < EDGE_FAR and _flat_at(x + way * 8.0, perch.y):
			x += way * 8.0
		var stand := Vector2(x - way * (FOOT_HALF + 4.0), perch.y)
		if absf(x - e.global_position.x) < best and absf(stand.x - p.global_position.x) >= WIRE_GAP \
				and absf(stand.x - p.global_position.x) <= maxf(IN_RANGE, absf(perch.x - p.global_position.x)) and _flat_at(stand.x - way * FOOT_HALF, perch.y) \
				and not e.behavior.taken(stand) and e.is_clear(e.global_position + Vector2(0.0, -30.0), Vector2(x + way * ASIDE, e.global_position.y - 30.0)):
			best = absf(x - e.global_position.x)
			hook = Vector2(x, perch.y)
			_land = stand
	step = Step.CROUCH
	_t = THROW_TIME
	_vx = 0.0
	hauled = 0.0
	if absf(_land.x - e.global_position.x) > 1.0:
		e.dir = 1 if _land.x > e.global_position.x else -1
	_wire = EnemyWire.of(e, hook)
	return true

# u 만큼 끌려 올라간 자리. 고리의 밑으로 흔들려 들어가며 오르고, 다 올라가서 발판 위로 넘어선다.
func _hauled_to(u: float) -> Vector2:
	var out: float = hook.x + (ASIDE * signf(hook.x - _land.x) if hook.x != _land.x else 0.0)
	var swing: float = 1.0 - pow(1.0 - clampf(u / 0.62, 0.0, 1.0), 2.0)
	var x: float = lerpf(lerpf(_from.x, out, swing), _land.x, smoothstep(0.76, 1.0, u))
	return Vector2(x, lerpf(_from.y, _land.y - 5.0, smoothstep(0.0, 0.94, u)))

func _crouch() -> bool:
	step = Step.CROUCH
	_t = CROUCH_TIME
	if absf(_vx) > 1.0:
		e.dir = 1 if _vx > 0.0 else -1
	return true

func _leave() -> void:
	_t = 0.0
	if _land != Vector2.INF:
		step = Step.WIRE
		_from = e.global_position
		SfxPlayer.play_at("plate_step_active", hook, 0.0, 1.0, "hook_catch")
		return
	step = Step.AIR
	if _rise > 0.0:
		if e.robot:
			SfxPlayer.play_at("boss_missile_launch", e.global_position, 0.0, 1.0, "robot_jump")
		e.velocity.y = -EnemyLeap.kick(_rise + CLEAR_ABOVE)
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
		if away < WIRE_GAP:
			continue
		var top: Vector2 = _ledge(x, from.y)
		if top == Vector2.INF or away < _gap_for(from.y - top.y) or absf(target_y - top.y) >= best_off or not _useful(top.y, target_y) or not _comes_near(top, p, far):
			continue
		var busy: bool = e.behavior.taken(top)
		if busy and not NightRules.on:
			continue                         # 꽉 찬 발판으로는 뛰어오르지 않는다. 올라가면 먼저 온 사람과 한 몸으로 겹쳐 선다
		var off: float = absf(target_y - top.y) + (TAKEN_COST if busy else 0.0)
		if off < best_off and _flat_at(top.x - FOOT_HALF, top.y) and _flat_at(top.x + FOOT_HALF, top.y):
			best = top
			best_off = off
	return best

# 거기 올라서면 요원을 쏠 수 있는 데까지 갈 수 있는가. 멀리 있는 발판에 올랐다가 그 끝에서 바라보기만 하는 일이 없게 한다.
# far 가 끝이 있으면(농성 맵) 그 발판을 걸어서 다가가는 것은 치지 않는다.
func _comes_near(top: Vector2, p: Node2D, far: float) -> bool:
	var away: float = absf(top.x - p.global_position.x)
	if away <= IN_RANGE or away > far:
		return away <= far
	var way: float = signf(p.global_position.x - top.x)
	var x: float = 0.0
	while x < away - IN_RANGE:
		x = minf(x + 40.0, away - IN_RANGE)
		if not _flat_at(top.x + way * x, top.y):
			return false
	return true

# 그 높이에 오르면 쏠 수 있는가. 요원보다 30px 넘게 높은 발판에서는 총알이 머리 위로 지나가므로, 뛰어서 쏠 줄 아는 적은 그런 데로 오르지 않는다.
# 지금 자리에서도 뛰어서 쏠 수 있으면 요원과 높이가 같은 데로만 옮긴다.
func _useful(y: float, target_y: float) -> bool:
	if leaps <= 0.0:
		return true
	if y < target_y - PatrolBehavior.LEVEL_DY:
		return false
	return absf(y - target_y) <= PatrolBehavior.LEVEL_DY or e.global_position.y - target_y > leaps

# x 의 위쪽에서 오를 수 있는 발판의 윗면. 없으면 INF.
func _ledge(x: float, y: float) -> Vector2:
	return _ray(Vector2(x, y - (MAX_CLIMB if e.robot else WIRE_CLIMB)), Vector2(x, y - MIN_CLIMB))

# 그만큼 높은 발판에 올라설 때 요원과 떨어져야 하는 거리
func _gap_for(rise: float) -> float:
	return WIRE_GAP if rise > MAN_CLIMB and not e.robot else LAND_GAP

# 요원이 선 높이의 발판으로 오를 수 있는 가장 가까운 자리의 x. 걸어서 갈 수 있는 데만 본다. 없으면 INF.
# 요원이 발판의 한쪽 끝에 서 있으면 그 밑에서 올려다보기만 하던 경비가, 반대쪽 끝의 밑으로 가서 오른다.
func under_perch(delta: float, target_y: float, p: Node2D) -> float:
	_under_t -= delta
	if _under_t > 0.0:
		return _under
	_under_t = RETRY
	_under = INF
	var from: Vector2 = e.global_position
	if e.post or from.y - target_y <= MIN_CLIMB:
		return INF
	var shut: Array[bool] = [false, false]
	for i in range(1, int(WALK_FAR / WALK_STEP) + 1):
		for k in 2:
			var way: float = 1.0 if k == 0 else -1.0
			var x: float = (roundf(from.x / WALK_STEP) + way * float(i)) * WALK_STEP      # 걸어가는 동안에도 같은 자리를 보도록 눈금에 맞춘다
			var away: float = absf(x - p.global_position.x)
			if shut[k] or away < WIRE_GAP or away > IN_RANGE:
				continue
			var top: Vector2 = _ledge(x, from.y)
			if top == Vector2.INF or absf(top.y - target_y) > PatrolBehavior.LEVEL_DY or away < _gap_for(from.y - top.y) \
					or not _flat_at(x - FOOT_HALF, top.y) or not _flat_at(x + FOOT_HALF, top.y) or e.behavior.taken(top):
				continue
			if not _walkable(from, x):
				shut[k] = true
				continue
			_under = x
			return x
	return INF

# 거기까지 같은 바닥으로 걸어갈 수 있는가
func _walkable(from: Vector2, x: float) -> bool:
	if not e.is_clear(from + Vector2(0.0, -20.0), Vector2(x, from.y - 20.0)):
		return false
	var way: float = signf(x - from.x)
	var at: float = from.x
	while absf(x - at) > 1.0:
		at += way * minf(40.0, absf(x - at))
		if not _flat_at(at, from.y):
			return false
	return true

func _flat_at(x: float, y: float) -> bool:
	return _ray(Vector2(x, y - 8.0), Vector2(x, y + 8.0)) != Vector2.INF

# 딛고 있는 발판을 뚫고 내려갈 수 있는가. 바닥은 못 뚫고, 요원이 있는 층보다 더 아래로는 가지 않는다.
func _can_sink(target_y: float, p: Node2D) -> bool:
	if _floor_body() == null or absf(e.global_position.x - p.global_position.x) < land_gap:
		return false
	var at: Vector2 = e.global_position
	var land: Vector2 = _ray(at + Vector2(0.0, 30.0), at + Vector2(0.0, MAX_DROP))
	return land != Vector2.INF and land.y <= target_y + _depth()

# 위에서 요원을 내려다보기만 하는 적은 요원보다 이만큼 낮은 데까지 내려간다. 거기서 뛰어올라 쏘거나, 다시 줄을 걸고 요원의 높이로 올라올 수 있다.
func _depth() -> float:
	return MIN_CLIMB if leaps <= 0.0 else maxf(leaps, MAX_CLIMB if e.robot else WIRE_CLIMB)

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
