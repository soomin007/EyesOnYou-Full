class_name EnemyLeap
extends RefCounted

# 요원보다 낮은 데 선 순찰병이 제자리에서 뛰어올라 요원의 높이에서 쏜다. 총은 어깨에 붙여 수평으로 든다.
#
# 순찰병은 요원과 높이가 30px 안으로 같을 때만 쏜다. 그런데 방의 발판은 40~150px 씩 어긋나 있어서, 발판 하나에 올라서면
# 밑의 경비가 모두 쳐다보기만 했다. 2026-12-31 에 사용자가 첫 방의 트럭 지붕에서 "얘네 왜 공격을 안 하지?" 하고 물었고, 재 보니
# 요원이 설 만한 자리 셋 가운데 하나가 그랬다(tools/IdleSweep.gd). 록맨의 조처럼 뛰어서 쏘면 그동안은 요원의 총알과도 높이가 같아진다.
# 위에 선 요원은 안전하지는 않지만, 뛰어오르는 적을 내려가지 않고 잡을 수 있다.
# 사람은 요원의 한 번 점프만큼만 뛴다. 발이 아니라 총구를 요원의 가슴 높이에 맞추므로, 조금 높은 데 선 요원에게는 뛰지 않고 일어서서 쏜다.
# 전에는 무릎 쏘는 자세 그대로 178px 까지 솟아올라 말이 안 돼 보였다(2026-12-31). 이제 그렇게 높이 뛰는 것은 로봇(Enemy.robot)뿐이다.
# 조준병(Enemy.ace)은 총을 기울여 쏘므로 뛰지 않고, 어두운 방의 경비는 규칙이 따로 있다(NightRules).

const LOW: float = 14.0        # 이보다 더 낮으면 서서 쏜 총알이 요원이 선 발판의 옆면에 맞는다
const MAN: float = 104.0       # 사람의 발이 뜨는 높이. 요원의 한 번 점프와 같다
const ROBOT: float = 178.0     # 다리에서 불꽃을 뿜는 로봇이 뜨는 높이
const GUN: float = 43.0        # 총을 어깨에 붙였을 때 발에서 총구까지
const MAN_TALL: float = 52.0   # 사람인 적의 충돌 상자의 높이
const CHEST: float = 26.0      # 총알이 지나갈 높이. 요원의 발에서 잰다
const SHIN: float = 14.0       # 다 떠도 가슴에 못 미치면 여기까지는 낮춰 쏜다. 이보다 낮으면 요원이 선 발판의 옆면에 맞는다
const HOP: float = 10.0        # 이보다 적게 떠도 되면 뛰지 않고 서서 쏜다
const READY: float = 0.42      # 뛰기 전에 겨누고 서 있는 시간. 뛰어오르는 시간(0.18~0.52초)을 더하면 서서 쏠 때의 예고(0.7초)만큼 된다
const TELL: float = 0.7        # 겨누기 시작해서 쏠 때까지는 적어도 이만큼이다
const COIL: float = 0.24       # 발이 떨어지기 전에 웅크리는 시간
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
var raised: bool = false       # 총을 어깨에 붙였다. 쏘고 나서 다음 행동을 할 때까지. 그림(GuardRig)이 읽는다
var _to: float = INF           # 뛸 자리로 고른 x
var _look: float = 0.0
var _kept: float = 0.0
var _size: float = 0.0

func _init(owner: Enemy) -> void:
	e = owner

# 요원이 뛰어서 쏠 높이에 있는가
func low(target_y: float) -> bool:
	var down: float = e.global_position.y - target_y
	return down > LOW and down <= most()

# 이만큼 높은 데 선 요원까지 쏠 수 있다.
func most() -> float:
	return _jump() + gun() - SHIN

func _jump() -> float:
	return ROBOT if e.robot else MAN

# 발에서 총구까지. 몸이 큰 적은 그만큼 높다.
func gun() -> float:
	return GUN * _tall()

# 사람보다 몇 배나 큰가. 그림은 충돌 상자와 같은 비율로 커지므로 상자의 높이로 잰다.
func _tall() -> float:
	if _size <= 0.0:
		_size = 1.0
		for node in e.get_children():
			var box := (node as CollisionShape2D).shape as RectangleShape2D if node is CollisionShape2D else null
			if box != null:
				_size = box.size.y / MAN_TALL
	return _size

func _rise(target_y: float) -> float:
	var up: float = minf(e.global_position.y - target_y + CHEST - gun(), _jump())
	return up if up > HOP else 0.0

func hops(target_y: float) -> bool:
	return _rise(target_y) > 0.0

# 뛰려고 웅크린 중인가. left 는 쏠 때까지 남은 시간이다.
func coiling(left: float) -> bool:
	return on and not flying and hops(e.senses.player_floor) and left <= up_time(e.senses.player_floor) + COIL

# 겨누기 시작해서 쏠 때까지
func span(target_y: float) -> float:
	return maxf(READY + up_time(target_y), TELL)

# 발이 떨어져서 다 뜰 때까지 걸리는 시간
func up_time(target_y: float) -> float:
	return sqrt(2.0 * _rise(target_y) / Enemy.GRAVITY)

# x 에서 뛰면 머리 위가 비어 있고, 다 떴을 때 요원까지 트여 있는가
func open(x: float, p: Node2D) -> bool:
	var gap: float = absf(p.global_position.x - x)
	if gap < NEAR or gap > FAR:
		return false
	var top: float = e.global_position.y - _rise(e.senses.player_floor)
	for side: float in [-BODY.x, BODY.x]:
		if not e.is_clear(Vector2(x + side, e.global_position.y - 12.0), Vector2(x + side, top - BODY.y * _tall())):
			return false
	return e.is_clear(Vector2(x, top - gun()), Vector2(p.global_position.x, top - gun()))

func begin() -> void:
	on = true
	raised = true
	flying = false
	_to = INF

func launch() -> void:
	flying = true
	e.velocity.y = -kick(_rise(e.senses.player_floor))

# 꼭 rise 만큼 뜨게 하는 처음 빠르기. 틱마다 끊어 셈하면 반 틱만큼 더 뜨므로 그만큼을 뺀다.
static func kick(rise: float) -> float:
	var half: float = 0.5 / float(Engine.physics_ticks_per_second)
	return Enemy.GRAVITY * (sqrt(half * half + 2.0 * rise / Enemy.GRAVITY) - half)

# 쏘았다. 내려앉을 때까지 총은 어깨에 붙인 채로 둔다.
func shot() -> void:
	on = false
	flying = false

func drop() -> void:
	shot()
	raised = false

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
