class_name EnemyLeap
extends RefCounted

# 요원보다 낮은 데 선 순찰병이 제자리에서 뛰어올라 요원의 높이에서 쏜다. 총은 서서 쏠 때와 똑같이 수평이다.
#
# 순찰병은 요원과 높이가 30px 안으로 같을 때만 쏜다. 그런데 방의 발판은 40~150px 씩 어긋나 있어서, 발판 하나에 올라서면
# 밑의 경비가 모두 쳐다보기만 했다. 2026-12-31 에 사용자가 첫 방의 트럭 지붕에서 "얘네 왜 공격을 안 하지?" 하고 물었고, 재 보니
# 요원이 설 만한 자리 셋 가운데 하나가 그랬다(tools/IdleSweep.gd). 록맨의 조처럼 뛰어서 쏘면 그동안은 요원의 총알과도 높이가 같아진다.
# 위에 선 요원은 안전하지는 않지만, 뛰어오르는 적을 내려가지 않고 잡을 수 있다.
# 조준병(Enemy.ace)은 총을 기울여 쏘므로 뛰지 않고, 어두운 방의 경비는 규칙이 따로 있다(NightRules).

const LOW: float = 14.0        # 이보다 더 낮으면 서서 쏜 총알이 요원이 선 발판의 옆면에 맞는다
const MOST: float = 178.0      # 이보다 높은 데 선 요원에게는 닿게 뛰지 못한다. 발판으로 뛰어오를 때(EnemyFooting)와 같은 높이까지다
const READY: float = 0.42      # 뛰기 전에 겨누고 서 있는 시간. 뛰어오르는 시간(0.18~0.52초)을 더하면 서서 쏠 때의 예고(0.7초)만큼 된다
const OVER: float = 8.0        # 요원의 발보다 이만큼 높이 뜬다. 발에서 18px 위로 나가는 총알이 선 요원의 가슴을 지난다
const NEAR: float = 100.0      # 요원과 이만큼은 떨어진 데서 뛴다
const FAR: float = 460.0
const BODY: Vector2 = Vector2(21.0, 64.0)      # 뛰어오를 길에 비어 있어야 하는 반너비와, 다 뜬 자리의 발에서 머리 위까지. 몸보다 좁게 보면 옆 발판의 끝에 올라선다
const STEP: float = 28.0       # 뛸 자리를 이 간격으로 찾는다
const STEPS: int = 11
const LOOK: float = 0.4        # 뛸 자리를 이만큼에 한 번 다시 찾는다
const HERE: float = 3.0        # 고른 자리에서 이만큼 안이면 다 온 것이다
const KEEP: float = 3.0        # 고른 자리로 이만큼은 간다. 볼 때마다 새로 고르면 비슷한 두 자리 사이를 오락가락한다

var e: Enemy = null
var on: bool = false           # 뛰어서 쏘는 중이다. 겨눌 때부터 쏠 때까지
var flying: bool = false       # 발이 떨어졌다
var _to: float = INF           # 뛸 자리로 고른 x
var _look: float = 0.0
var _kept: float = 0.0

func _init(owner: Enemy) -> void:
	e = owner

# 요원이 뛰어서 쏠 높이에 있는가
func low(target_y: float) -> bool:
	var down: float = e.global_position.y - target_y
	return down > LOW and down <= MOST

func _rise(target_y: float) -> float:
	return e.global_position.y - target_y + OVER

# 발이 떨어져서 다 뜰 때까지 걸리는 시간
func up_time(target_y: float) -> float:
	return sqrt(2.0 * maxf(_rise(target_y), 1.0) / Enemy.GRAVITY)

# x 에서 뛰면 머리 위가 비어 있고, 다 떴을 때 요원까지 트여 있는가
func open(x: float, p: Node2D) -> bool:
	var gap: float = absf(p.global_position.x - x)
	if gap < NEAR or gap > FAR:
		return false
	var top: float = e.global_position.y - _rise(e.senses.player_floor)
	for side: float in [-BODY.x, BODY.x]:
		if not e.is_clear(Vector2(x + side, e.global_position.y - 12.0), Vector2(x + side, top - BODY.y)):
			return false
	return e.is_clear(Vector2(x, top - 18.0), Vector2(p.global_position.x, top - 18.0))

func begin() -> void:
	on = true
	flying = false
	_to = INF

func launch() -> void:
	flying = true
	e.velocity.y = -sqrt(2.0 * Enemy.GRAVITY * maxf(_rise(e.senses.player_floor) + 4.0, 1.0))      # 4 는 틱마다 끊어 셈해서 모자라는 만큼이다

func drop() -> void:
	on = false
	flying = false

# 걸어서 갈 수 있는 자리 가운데 쏠 수 있고(fits) 요원과의 거리가 want 에 가장 가까운 x. 없으면 INF.
func spot(delta: float, p: Node2D, want: float, fits: Callable = open) -> float:
	_look -= delta
	if _look > 0.0:
		return _to
	_look = LOOK
	_kept += LOOK
	if is_finite(_to) and _kept < KEEP and absf(_to - e.global_position.x) > HERE and fits.call(_to, p):
		return _to
	_kept = 0.0
	_to = INF
	var here: Vector2 = e.global_position
	var best: float = INF
	for way: float in [1.0, -1.0]:
		for i in range(0 if way > 0.0 else 1, STEPS + 1):
			var x: float = here.x + way * STEP * float(i)
			if i > 0 and (not _flat(x, here.y) or not e.is_clear(here + Vector2(0.0, -20.0), Vector2(x + way * 14.0, here.y - 20.0))):
				break
			if e.post and absf(x - e.home.x) > e.patrol_range:
				break
			var off: float = absf(absf(p.global_position.x - x) - want) + float(i) * 6.0      # 비슷하면 가까운 데서 뛴다
			if off < best and fits.call(x, p) and (i == 0 or not e.behavior.taken(Vector2(x, here.y))):
				best = off
				_to = x
	return _to

func _flat(x: float, y: float) -> bool:
	return not e.is_clear(Vector2(x, y - 8.0), Vector2(x, y + 8.0))
