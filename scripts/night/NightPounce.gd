class_name NightPounce
extends RefCounted

# 붙어서 제압하기(docs/design/dark_rooms.md). 요원을 아직 모르는 경비에게 뛰어들어 총의 개머리로 친다.
# 총을 쏘지 않으므로 아무도 듣지 못한다. 전에는 가까이에서 쏜 총에 소리가 나지 않았는데, 믿기지 않는다는 말을 들었다(2026-12-27).
#
#   뛰어들기   경비의 코앞(HAND)까지 미끄러져 들어간다. 그동안 경비는 제자리에 굳어 있고, 요원은 다치지 않는다
#   치기       닿고 나서 HIT 뒤에 맞는다. 몸은 총을 돌려 잡고 개머리를 앞으로 내지른다(AgentRig 가 pouncing 과 felling 을 읽는다)
#   거두기     REST 동안 그 자리에 선다. 그다음부터는 늘 하던 대로 움직인다
#
# Player 와 Enemy 를 이름으로 부르면 서로 물고 있는 스크립트가 하나 는다(tools/load_order.py). 그래서 둘 다 몸으로만 받는다.
# 경비가 한 단 높거나 낮은 데 서 있어도 닿는다. 가슴과 가슴 사이가 비어 있을 때에만 시작하므로(StageNight.prey) 그 줄을 따라 옮긴다.

const RUSH: float = 1150.0           # 뛰어드는 빠르기. 대시보다 조금 빠르다
const HAND: float = 25.0             # 이만큼 붙어서 친다
const ARC: float = 7.0               # 뛰어드는 동안 떠오르는 높이
const HIT: float = 0.07
const REST: float = 0.15

var p: CharacterBody2D = null        # 요원(Player)
var foe: CharacterBody2D = null      # 경비나 방해 장치(Enemy)
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _long: float = 0.05              # 뛰어드는 데 걸리는 시간
var _t: float = 0.0
var _hit: bool = false

func _init(who: CharacterBody2D, prey: CharacterBody2D) -> void:
	p = who
	foe = prey
	foe.set_physics_process(false)
	foe.velocity = Vector2.ZERO
	_from = p.global_position
	var gap: float = (foe.global_position.x - _from.x) * float(p.facing)
	_to = Vector2(_from.x + float(p.facing) * maxf(0.0, gap - HAND), foe.global_position.y if absf(foe.global_position.y - _from.y) > 3.0 else _from.y)
	_long = maxf(0.04, _from.distance_to(_to) / RUSH)
	p.pouncing = true
	p.torch_on = false
	SfxPlayer.play("takedown_rush")

# 한 틱. 아직 하는 중이면 참을 준다.
func step(delta: float) -> bool:
	_t += delta
	if GameState.is_dead() or (not _hit and (not is_instance_valid(foe) or foe.dead)):
		drop()
		return false
	if _t < _long:
		_guard()
		var k: float = _t / _long
		p.velocity = (_to - _from) / _long
		p.global_position = _from.lerp(_to, k) - Vector2(0.0, ARC * sin(PI * k) * minf(1.0, _long / 0.10))
		return true
	if p.pouncing:
		p.pouncing = false
		p.felling = true
		p.global_position = _to
		p.velocity = Vector2.ZERO
	if not _hit and _t >= _long + HIT:
		_hit = true
		NightRules.stage.fell(foe)
	if not _hit:
		_guard()
		return true
	if _t < _long + HIT + REST:
		p.velocity.x = 0.0
		p.fall(delta)
		p.move_and_slide()
		return true
	drop()
	return false

func _guard() -> void:
	p.invuln = maxf(p.invuln, 0.05)
	p._dash_guard_t = maxf(p._dash_guard_t, 0.05)      # 대시의 무적처럼 몸이 깜박이지 않는다

# 하던 것을 놓는다. 요원이 쓰러졌거나 방을 다시 시작할 때에도 부른다.
func drop() -> void:
	p.pouncing = false
	p.felling = false
	if not _hit and is_instance_valid(foe) and not foe.dead:
		foe.set_physics_process(true)
