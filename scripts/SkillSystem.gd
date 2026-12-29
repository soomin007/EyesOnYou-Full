class_name SkillSystem
extends RefCounted

# 레벨업 시 다음 티어 후보를 굴린다. 각 라인에서 보유 티어 +1이 다음 후보.
# 이미 T3까지 찍은 라인과 아직 열리지 않은 단계(SkillTreeData.OPEN_ACT)는 후보에서 제외. 베이스라인은 트리 외라 후보에 안 뜸.

# 카드는 전투, 이동, 생존에서 한 장씩 나온다(2026-12-29 사용자 "아무거나 다 할 수 있는 것처럼 보여줘놓고 막상 게임에서는 뜨는 게 다르면").
# 스킬 트리가 세 갈래로 갈라져 있으니, 나무에서 본 세 갈래가 그대로 카드 세 장이 된다. 공격 카드만 세 장이 나와 금방 강해지는 일도 없다.
# owned: GameState.skills (Dictionary[String, int] · line_id → 보유 티어 0~3).
# route_id가 주어지면 현재 맵의 적 약점 스킬(상성)을 그 갈래의 카드로 앞세운다.
static func roll_choices(owned: Dictionary, count: int = 3, route_id: String = "") -> Array:
	var by_family: Dictionary = {SkillTreeData.FAMILY_COMBAT: [], SkillTreeData.FAMILY_MOBILITY: [], SkillTreeData.FAMILY_SURVIVAL: []}
	var closed: Array = []                  # 아직 열리지 않은 단계의 카드
	var act: int = GameState.act_for_stage(GameState.current_stage)
	for line in SkillTreeData.LINES:
		var line_dict: Dictionary = line
		var line_id: String = line_dict.get("id", "")
		var next_tier: int = int(owned.get(line_id, 0)) + 1
		if next_tier > SkillTreeData.TIER_MAX:
			continue
		var card: Dictionary = SkillTreeData.make_card(line_id, next_tier)
		if not card.is_empty():
			(by_family[line_dict["family"]] if SkillTreeData.is_open(next_tier, act) else closed).append(card)
	# 앞세울 카드. 지금 맵에 나오는 적의 약점이 되는 스킬과, 체력이 3분의 1 이하일 때 절반의 확률로 최대 체력(갤러리 제안 2026-08-25).
	var first: Array = [SkillTreeData.matchup_skill_for_route(route_id, owned)]
	if GameState.player_hp <= maxi(1, int(ceil(float(GameState.effective_max_hp()) / 3.0))) and randf() < 0.5:
		first.append("hp")
	var picks: Array = []
	var rest: Array = []
	for family: String in by_family:
		var cards: Array = by_family[family]
		cards.shuffle()
		for id: String in first:
			for i in cards.size():
				if str((cards[i] as Dictionary).get("id", "")) == id:
					cards.push_front(cards.pop_at(i))
					break
		if not cards.is_empty():
			picks.append(cards.pop_front())
		rest.append_array(cards)
	# 한 갈래에 남은 것이 없으면 다른 갈래에서 채운다. 그래도 모자라면 닫힌 단계를 앞당긴다. 구슬을 남김없이 모은 사람은 막 3의 끝에서 열린 단계를 거의 다 익힌다.
	rest.shuffle()
	closed.shuffle()
	while picks.size() < count and not (rest.is_empty() and closed.is_empty()):
		picks.append((rest if not rest.is_empty() else closed).pop_back())
	return picks.slice(0, count)

# 단일 스킬(라인) 정보 조회. tier 미지정 시 1티어 정보.
# 베이스라인(dash, double_jump)은 트리 외라 BASELINE 정보 반환.
static func find_by_id(id: String, tier: int = 1) -> Dictionary:
	return SkillTreeData.make_card(id, tier)
