class_name AimShield
extends ShieldBehavior

# 이 시험판의 방패병. 본편과 다른 것은 하나다. 위에서 가파르게 내려오는 총알은 방패 너머로 들어가 맞는다.
# 본편에서는 총알이 수평으로만 나가므로 왼쪽에서 왔는지 오른쪽에서 왔는지만 본다.

const OVER: float = 0.50                 # 이보다 가파르게(라디안) 내려오면 방패를 넘는다
const HEAD: Vector2 = Vector2(0.0, -46.0)    # 방패 너머로 보이는 머리와 어깨

# 막 세운 방패병에게 이 행동을 준다. 그림(ShieldRig)도 새 행동을 읽게 한다.
static func give(who: Enemy) -> void:
	var b := AimShield.new()
	b.e = who
	who.behavior = b
	b.setup()
	var rig := who.visual as ActorRig
	if rig != null:
		rig.mind = b

# dir 쪽으로 날아가며 slope 만큼 숙인 총알이 이 방패병의 방패에 막히는가.
func stops(dir: int, slope: float) -> bool:
	return dir * e.dir < 0 and state != State.OPEN and slope < OVER

func blocks_hit(from_dir: int) -> bool:
	var b: Bullet = _striking() if from_dir != 0 else null
	if b == null:
		return super(from_dir)
	if not stops(from_dir, b.angle):
		return false
	b.set_meta("stopped", true)
	return super(from_dir)

# 지금 닿은 총알. Bullet 은 때리기 직전에 제 자리를 Fx.contact 에 적는다.
func _striking() -> Bullet:
	for n in e.get_tree().get_nodes_in_group("player_bullet"):
		var b := n as Bullet
		if b != null and b.global_position == Fx.contact:
			return b
	return null
