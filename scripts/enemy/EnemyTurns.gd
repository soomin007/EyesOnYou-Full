class_name EnemyTurns
extends RefCounted

# 공격 차례. 동시에 겨누는 적과 동시에 달려드는 적의 수를 막마다 제한한다.
# 차례를 못 받은 적은 자리를 옮기며 기다린다. 적이 많아도 피할 틈이 남고, 다음에 누가 움직일지 읽을 수 있다.
# 누가 차례를 쥐고 있는지 따로 적어 두지 않고 그때그때 센다. 차례를 쥔 채 죽거나 사라져도 막히지 않는다.
# 저격수는 조준선이 따로 보이고 드론은 머리 위에서 내려오므로 세지 않는다. 숫자의 출처는 docs/design/fun_pass.md 3.3 이다.
# 난이도에 따라 겨누는 수와 사이가 달라진다(Difficulty). 어두운 방(NightRules)과 달려드는 적은 어느 난이도에서나 같다.

const AIM_LIMIT: Array[int] = [1, 2, 2, 3, 3]     # 막 1은 배우는 구간이라 한 번에 하나만 겨눈다
const BOSS_AIM_LIMIT: int = 1                      # 보스와 싸우는 방. 보스도 공격 자리를 차지하므로 졸병은 하나씩만 겨눈다
const RUSH_LIMIT: Array[int] = [1, 1, 1, 1, 1]    # 달려드는 적은 언제나 하나다. 둘이 겹치면 피할 쪽이 없다
# 한 사람이 겨누기 시작하고 다음 사람이 겨누기까지의 가장 짧은 사이(초). 떼로 몰려와도 총알과 총알 사이에 뛸 틈이 남는다.
const AIM_APART: Array[float] = [1.0, 0.75, 0.62, 0.52, 0.45]

# 하나가 개머리로 치고(EnemyStrike) 다음 사람이 총을 들거나 달려들기까지(초). 예고하는 시간까지 더하면 맞는 때와 맞는 때 사이가 1초쯤 벌어져서, 떼에 둘러싸여도 빠져나올 틈이 남는다.
const STRIKE_APART: float = 0.5

static var _aimed_at: int = 0                      # 마지막으로 누가 겨누기 시작한 물리 틱
static var _struck_at: int = -9999                 # 마지막으로 누가 개머리를 내지른 물리 틱

static func may_aim(e: Enemy) -> bool:
	var limit: int = NightRules.aimers() if NightRules.on else Difficulty.aimers(_limit(AIM_LIMIT))
	if e.get_tree().get_first_node_in_group("boss_fight") != null:
		limit = mini(limit, BOSS_AIM_LIMIT)
	if not NightRules.on:
		var since: int = Engine.get_physics_frames() - _aimed_at
		if since >= 0 and float(since) < AIM_APART[_act()] * Difficulty.apart() * float(Engine.physics_ticks_per_second):
			return false
	return _busy(e, EnemyBehavior.Turn.AIM) < limit

# 방금 겨누기 시작했다.
static func aimed() -> void:
	_aimed_at = Engine.get_physics_frames()

# 달려들거나 총을 들어 칠 차례인가. 둘은 한 차례를 나눠 쓴다.
static func may_rush(e: Enemy) -> bool:
	var since: int = Engine.get_physics_frames() - _struck_at
	if since >= 0 and float(since) < STRIKE_APART * float(Engine.physics_ticks_per_second):
		return false
	return _busy(e, EnemyBehavior.Turn.RUSH) < _limit(RUSH_LIMIT)

static func struck() -> void:
	_struck_at = Engine.get_physics_frames()

static func _limit(by_act: Array[int]) -> int:
	return by_act[_act()]

static func _act() -> int:
	return clampi(GameState.act_for_stage(GameState.current_stage), 0, AIM_LIMIT.size() - 1)

static func _busy(me: Enemy, turn: int) -> int:
	var n: int = 0
	for node in me.get_tree().get_nodes_in_group("enemy"):
		var o := node as Enemy
		if o != null and o != me and not o.dead and o.behavior != null and o.behavior.turn() == turn:
			n += 1
	return n
