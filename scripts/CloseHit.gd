class_name CloseHit
extends RefCounted

# 몸이 겹친 적을 총의 개머리로 치기(docs/design/fun_pass.md 3.4). 총알은 총구 앞에서 태어나므로 몸이 겹친 적을 그냥 지나쳤다
# (2026-12-31 사용자의 지적과 제안). 시노비와 메탈 슬러그처럼 단추는 하나로 두고, 쏠지 칠지는 거리가 정한다.
#
#   닿는 자리    몸과 몸 사이가 앞으로 AHEAD, 뒤로 BEHIND, 위아래로 HIGH 안이고 사이에 막힌 것이 없는 적. 셋까지 친다
#                경비도 같은 거리에서 총을 들었다가 친다(EnemyStrike). 드는 동안 먼저 치면 끊긴다
#   세기         총알 한 발과 같다. 치기는 붙은 적을 떼어 놓는 것이고, 쓰러뜨리는 일은 총이 한다
#   밀려나기     맞은 적은 하던 공격이 끊기고 PUSH 만큼 밀려난다(Enemy.shove)
#   달려드는 적  돌진하는 경비와 방패를 내밀고 달려오는 방패병은 맞기만 하고 밀리지 않는다. 밀린다면 공격을 누르고만 있어도 다 막힌다
#   로봇         쇠로 된 몸이라 통하지 않는다. 쇳소리와 불꽃이 나고 다치지도 밀리지도 않는다. 붙어 있으면 맞으므로 떨어져서 쏴야 한다
#
# 2027-01-01 에 약하게 했다. "누르고만 있어도 근접 공격이 다 처리한다, 상성 없이 가장 강하다"는 사용자의 말을 듣고 재 보니,
# 한 번에 셋까지 총알의 두 배를 깎으면서 0.42초마다 나갔다. 경비가 총을 드는 데 0.55초가 걸리므로 붙어 있는 적은 한 번도 반격하지 못했다.
# 다른 게임은 센 근접 공격에 값을 붙이거나(Vanquish 는 슈트가 과열되고, 바이오하자드 4 의 칼은 닳는다) 비틀거리는 적에게만 쓰게 한다(둠 이터널).
# 우리는 누르고 있으면 저절로 나가는 공격이라 값을 붙이면 모르는 사이에 빠져나간다. 그래서 세기를 총알에 맞추고 쉬는 시간을 늘리고 상성을 두었다.
# 가까이에서 쓰러뜨리면 회복 조각이 나오는 것은 그대로다. 붙어서 싸우는 사람은 위험한 대신 그것을 얻는다.
#
# Player 와 Enemy 를 이름으로 부르면 서로 물고 있는 스크립트가 하나 는다(tools/load_order.py). 그래서 둘 다 몸으로만 받는다.

const AHEAD: float = 46.0
const BEHIND: float = 32.0
const HIGH: float = 40.0
const MOST: int = 3
const PUSH: float = 64.0
const SWING: float = 0.25          # 치는 자세로 있는 시간. 맞는 것은 누른 순간이고, 이것은 보이는 시간이다. 0.16초일 때는 쳤는지 알아보기 어려웠다
const AGAIN: float = 0.85          # 다시 칠 수 있을 때까지. 그사이에는 누르고 있으면 총을 쏜다. 총을 쏜 다음에는 기다리지 않고 바로 칠 수 있다
const AGAIN_DARK: float = 0.42     # 어두운 방. 거기서는 조용히 다가가 쓰러뜨리는 것이 본래의 방법이라 약하게 하지 않는다
const CHEST := Vector2(0.0, -30.0)

# 요원 p 가 공격을 눌렀다. 붙어 있는 적이 있으면 치고 참을 돌려준다.
static func strike(p: Node2D, harm: int) -> bool:
	var near: Array[Node] = p.get_tree().get_nodes_in_group("enemy").filter(func(n: Node) -> bool: return _within(p, n))
	if near.is_empty():
		return false
	near.sort_custom(func(a: Node, b: Node) -> bool: return _off(p, a).length_squared() < _off(p, b).length_squared())
	var side: float = _off(p, near[0]).x
	if absf(side) > 6.0:
		p.set("facing", 1 if side > 0.0 else -1)
	SfxPlayer.play("takedown")
	EnemySenses.make_noise(p, p.global_position, EnemySenses.HEAR_IMPACT)
	var bounced: bool = true           # 친 것이 모두 쇠나 방패여서 총이 튕겼는가
	for n: Node in near.slice(0, MOST):
		var gap: float = _off(p, n).x
		if not n.call("shove", int(p.get("facing")) if absf(gap) <= 6.0 else (1 if gap > 0.0 else -1), PUSH, harm):
			bounced = false
	p.set("bounced", bounced)
	return true

# 요원의 가슴에서 적의 가슴까지. 나는 적은 원점이 몸의 가운데에 있다.
static func _off(p: Node2D, n: Node) -> Vector2:
	return (n as Node2D).global_position + (Vector2.ZERO if n.behavior.flies else CHEST) - p.global_position - CHEST

static func _within(p: Node2D, n: Node) -> bool:
	if not n.has_method("shove") or n.spent() or n.harmless:
		return false
	var off: Vector2 = _off(p, n)
	var ahead: float = off.x * float(p.get("facing"))
	return ahead <= AHEAD and ahead >= -BEHIND and absf(off.y) <= HIGH and n.is_clear(p.global_position + CHEST, p.global_position + CHEST + off)
