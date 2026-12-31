class_name CloseHit
extends RefCounted

# 몸이 겹친 적을 총의 개머리로 치기(docs/design/fun_pass.md 3.4). 총알은 총구 앞에서 태어나므로 몸이 겹친 적을 그냥 지나쳤다
# (2026-12-31 사용자의 지적과 제안). 시노비와 메탈 슬러그처럼 단추는 하나로 두고, 쏠지 칠지는 거리가 정한다.
#
#   닿는 자리    몸과 몸 사이가 앞으로 AHEAD, 뒤로 BEHIND, 위아래로 HIGH 안이고 사이에 막힌 것이 없는 적. 셋까지 친다
#                경비도 같은 거리에서 총을 들었다가 친다(EnemyStrike). 드는 동안 먼저 치면 끊긴다
#   세기         총알 한 발보다 하나 더 깎는다. 경비(체력 3)는 한 번 치고 한 발 쏘면 쓰러진다
#   밀려나기     맞은 적은 하던 공격이 끊기고 PUSH 만큼 밀려난다(Enemy.shove)
#   달려드는 적  돌진하는 경비와 방패를 내밀고 달려오는 방패병은 맞기만 하고 밀리지 않는다. 밀린다면 공격을 누르고만 있어도 다 막힌다
#
# Player 와 Enemy 를 이름으로 부르면 서로 물고 있는 스크립트가 하나 는다(tools/load_order.py). 그래서 둘 다 몸으로만 받는다.

const AHEAD: float = 46.0
const BEHIND: float = 32.0
const HIGH: float = 40.0
const MOST: int = 3
const PUSH: float = 54.0
const SWING: float = 0.25          # 치는 자세로 있는 시간. 맞는 것은 누른 순간이고, 이것은 보이는 시간이다. 0.16초일 때는 쳤는지 알아보기 어려웠다
const AGAIN: float = 0.42          # 다시 칠 수 있을 때까지. 총을 쏜 다음에는 기다리지 않고 바로 칠 수 있다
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
	for n: Node in near.slice(0, MOST):
		var gap: float = _off(p, n).x
		n.call("shove", int(p.get("facing")) if absf(gap) <= 6.0 else (1 if gap > 0.0 else -1), PUSH, harm)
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
