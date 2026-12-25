class_name CharacterArt
extends RefCounted

# 인물과 기계의 그림을 만들어 붙이는 창구다. 그림은 scripts/gfx/actors/ 의 인물별 파일이 그리고,
# 여기 함수는 parent 에 "Visual" 이라는 이름의 자식을 붙여 돌려준다.
#
# 원점은 사람과 장치는 발 가운데, 드론과 보스는 몸 가운데다. 좌우 반전은 돌려받은 노드의 scale.x 로 한다.
# 부르는 쪽이 곱하는 크기(1.3배, 1.4배)는 그림이 스스로 지운다. 그림은 이미 제 크기로 그려져 있다.
# 충돌 상자의 크기(가로 x 세로)는 요원 28x56, 정찰병 36x52, 저격수와 자폭병 28x40, 방패병 40x56, 호출병 32x48, 유탄병 34x52, 재머 44x44, 드론 42x32 다.
#
# 걷기, 조준, 반동, 피격, 쓰러짐은 그림이 parent 의 속도와 상태를 읽어 스스로 움직인다(scripts/gfx/ActorRig.gd).

static func build_player(parent: Node2D) -> Node2D:
	return AgentRig.new().mount(parent, "agent")

static func build_patrol(parent: Node2D) -> Node2D:
	return GuardRig.new().mount(parent, "patrol")

static func build_sniper(parent: Node2D) -> Node2D:
	return SniperRig.new().mount(parent, "sniper")

static func build_drone(parent: Node2D) -> Node2D:
	return DroneRig.new().mount(parent, "drone")

static func build_false_veil(parent: Node2D) -> Node2D:
	return FalseVeilRig.new().mount(parent, "false_veil")

static func build_sentinel(parent: Node2D) -> Node2D:
	# 새 몸의 그림이 아직 오지 않았으면(웹) 예전 몸으로 싸운다
	if HulkRig.able():
		return HulkRig.new().mount(parent, "sentinel")
	return SentinelRig.new().mount(parent, "sentinel")

static func build_bomber(parent: Node2D) -> Node2D:
	return BomberRig.new().mount(parent, "bomber")

static func build_shield(parent: Node2D) -> Node2D:
	return ShieldRig.new().mount(parent, "shield")

static func build_jammer(parent: Node2D) -> Node2D:
	return JammerRig.new().mount(parent, "jammer")

static func build_caller(parent: Node2D) -> Node2D:
	return CallerRig.new().mount(parent, "caller")

static func build_grenadier(parent: Node2D) -> Node2D:
	return GrenadierRig.new().mount(parent, "grenadier")

static func build_tutorial_dummy(parent: Node2D) -> Node2D:
	var rig := DummyRig.new()
	rig.plated = bool(parent.get("skill_only"))
	return rig.mount(parent, "dummy_plated" if rig.plated else "dummy")

# 요원의 장비. 스킬이 바뀔 때마다(skills_changed) 불리고, 가진 스킬에 맞춰 부품을 갈아입힌다.
static func attach_player_skill_parts(torso: Node2D, skills: Dictionary) -> void:
	var rig: AgentRig = torso.get_parent() as AgentRig if torso != null else null
	if rig != null:
		rig.wear(skills)
