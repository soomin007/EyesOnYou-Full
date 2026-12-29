class_name SkillTreeData
extends RefCounted

# 스킬 트리 · 3계열 × 여러 라인 × 3티어.
# 플레이어가 한 라인에 보유한 티어는 GameState.skills[line_id]에 정수로 저장 (0=미보유, 1/2/3=보유 티어).
# 같은 라인의 다음 티어는 이전 티어 보유 시에만 후보 등장.

const FAMILY_COMBAT: String = "전투"
const FAMILY_MOBILITY: String = "이동"
const FAMILY_SURVIVAL: String = "생존"

# 계열 색 · 단일 소스. 스킬 트리 텍스트·아이콘·카드가 모두 이 값을 참조해 한 계열은 한 색으로 보인다.
const FAMILY_COLORS: Dictionary = {
	FAMILY_COMBAT: Color(0.97, 0.58, 0.48),
	FAMILY_MOBILITY: Color(0.55, 0.82, 0.97),
	FAMILY_SURVIVAL: Color(0.58, 0.92, 0.68),
}

const TIER_MAX: int = 3

# 단계가 열리는 막(0 이 막 1). 둘째 단계는 막 2부터, 셋째 단계는 막 4부터 카드에 나온다.
# 카드는 스테이지마다 한두 장씩 나오므로, 막아 두지 않으면 공격 스킬만 고른 사람은 막 2에서 모든 공격 스킬을 끝까지 익힌다(2026-12-29,
# "10분이면 다 썰고 다닌다"). 할로우 나이트가 대못을 벼릴 광석을 뒤쪽 지역에만 두는 것과 같은 방법이다. 많이 잡는다고 앞당겨지지 않는다.
const OPEN_ACT: Array = [0, 1, 3]

const RAPID: float = 0.83       # 속사를 익히면 쏘는 사이가 이만큼으로 준다(20% 빨라진다)

static func is_open(tier: int, act: int) -> bool:
	return act >= int(OPEN_ACT[clampi(tier, 1, TIER_MAX) - 1])

# 각 라인은 id + family + tiers(1~3 효과 정의).
# 글의 수는 Player.gd 의 상수와 맞춘다. 수를 바꾸면 여기와 번역도 함께 바꾼다. 말투는 docs/design/ui_text.md.
# tiers[0] = T1, tiers[1] = T2, tiers[2] = T3.
const LINES: Array = [
	# 전투 ────────────────────────────────────────────
	{
		"id": "fire_boost", "family": FAMILY_COMBAT,
		"tiers": [
			# 피해가 2가 되면 보통 경비가 한 발에 쓰러진다. 그래서 마지막 단계에 둔다.
			{"name": "속사", "desc": "20% 더 빨리 쏩니다. 쏘는 동안 발도 덜 느려집니다.", "active": false},
			{"name": "관통", "desc": "총알이 적 한 명을 뚫고 나가 뒤에 있는 적까지 맞힙니다.", "active": false},
			{"name": "사격 강화", "desc": "총알 피해가 1에서 2로 늘어납니다.", "active": false},
		],
	},
	{
		"id": "multishot", "family": FAMILY_COMBAT,
		"tiers": [
			{"name": "세 갈래 사격", "desc": "총알 세 발을 부채꼴로 쏩니다. 적 한 명에게는 한 발만 맞습니다.", "active": false},
			{"name": "다섯 갈래 사격", "desc": "총알 다섯 발을 부채꼴로 쏩니다.", "active": false},
			{"name": "사거리 연장", "desc": "다섯 발이 45% 더 멀리 날아갑니다.", "active": false},
		],
	},
	{
		"id": "explosive", "family": FAMILY_COMBAT,
		"tiers": [
			{"name": "폭발물", "desc": "스킬 버튼을 꾹 눌러 폭발물을 던집니다. 3.5초마다 한 번 쓸 수 있습니다.", "active": true, "key": "skill"},
			{"name": "폭발물+", "desc": "폭발 범위가 30% 넓어집니다. 3초마다 쓸 수 있습니다.", "active": true, "key": "skill"},
			{"name": "이중 충전", "desc": "폭발물이 두 개까지 쌓입니다. 연달아 던질 수 있습니다.", "active": true, "key": "skill"},
		],
	},
	# 이동 ────────────────────────────────────────────
	{
		"id": "glide", "family": FAMILY_MOBILITY,
		"tiers": [
			{"name": "활강", "desc": "점프를 누르고 있으면 천천히 떨어집니다.", "active": false},
			{"name": "삼단 점프", "desc": "공중에서 한 번 더 뛸 수 있습니다. 높이 떠 있는 노란 경험치에도 닿습니다.", "active": false},
			{"name": "유도 사격", "desc": "공중에서 쏘면 총알 한 발이 적 쪽으로 조금 휘어집니다.", "active": false},
		],
	},
	{
		"id": "dash_boost", "family": FAMILY_MOBILITY,
		"tiers": [
			{"name": "대시 강화", "desc": "대시 쿨타임이 20% 줄어듭니다.", "active": false},
			{"name": "대시 거리+", "desc": "대시로 30% 더 멀리 갑니다.", "active": false},
			{"name": "대시 무적", "desc": "대시하는 내내 다치지 않습니다. 대시가 끝난 직후에도 잠깐은 안전합니다.", "active": false},
		],
	},
	# 생존 ────────────────────────────────────────────
	{
		"id": "hp", "family": FAMILY_SURVIVAL,
		"tiers": [
			{"name": "체력 강화", "desc": "체력 칸이 하나 늘고, 한 칸 회복합니다.", "active": false},
			{"name": "체력 강화+", "desc": "체력 칸이 하나 더 늘고, 한 칸 회복합니다. 맞은 뒤에는 1초 동안 다치지 않습니다.", "active": false},
			{"name": "슬로모션", "desc": "맞는 순간 시간이 잠깐 느려집니다.", "active": false},
		],
	},
	{
		"id": "shield", "family": FAMILY_SURVIVAL,
		"tiers": [
			{"name": "비상 부활", "desc": "쓰러지면 체력 한 칸으로 되살아납니다. 한 번 쓰면 사라집니다.", "active": false},
			{"name": "부활 회복+", "desc": "쓰러지면 체력 두 칸으로 되살아납니다. 한 번 쓰면 사라집니다.", "active": false},
			{"name": "부활 재충전", "desc": "한 번 써도 사라지지 않습니다. 30초가 지나면 또 되살아날 수 있습니다.", "active": false},
		],
	},
	{
		"id": "barrier", "family": FAMILY_SURVIVAL,
		"tiers": [
			{"name": "방어막", "desc": "10초마다 방어막이 찹니다. 공격을 한 번 막아 줍니다.", "active": false},
			{"name": "방어막 가속", "desc": "방어막이 6초마다 찹니다.", "active": false},
			{"name": "방어막 무적", "desc": "공격을 막은 뒤 0.6초 동안 다치지 않습니다.", "active": false},
		],
	},
]

# 베이스라인 스킬 (트리 외, 시작 시 자동 보유).
# GameState.skills에 항상 tier 1로 들어 있고, 추가 티어 없음.
const BASELINE: Dictionary = {
	"dash": {"name": "대시", "desc": "앞으로 짧게 돌진합니다. 출발하는 순간에는 맞아도 다치지 않습니다.", "family": FAMILY_MOBILITY, "active": true, "key": "dash"},
	"double_jump": {"name": "더블 점프", "desc": "공중에서 한 번 더 뜁니다.", "family": FAMILY_MOBILITY, "active": false},
}

# ─── 스킬-적 상성 (밸런스) ──────────────────────────────────
# 각 적 타입의 약점 스킬. 위협 우선순위 순(방패병=정면 막아 답답 → 저격=원거리 위험 → 드론 → 폭격).
# B(레벨업 추천 ★)와 C(출현 가중)가 공유해 "이 적엔 이 스킬"을 가르친다.
const MATCHUP: Array = [
	{"enemy": "shield", "skill": "explosive"},   # 방향 무시 AoE로 방패 관통
	{"enemy": "sniper", "skill": "barrier"},     # 한 발 막고 사선 통과 (둥지 저격수=회피 대상)
	{"enemy": "drone",  "skill": "glide"},       # 떠서 폭탄 피하고 활강 관통샷으로 처리
	{"enemy": "bomber", "skill": "fire_boost"},  # 붙기 전에 빠른 처치
]

# 현재 맵에 등장하는 적 중, 플레이어가 카운터 스킬을 아직 안 가진 최우선 약점 스킬 id.
# 없으면 빈 문자열. route_id가 비었거나 맵 데이터가 없으면 빈 문자열.
static func matchup_skill_for_route(route_id: String, player_skills: Dictionary) -> String:
	if route_id == "":
		return ""
	var counts: Dictionary = _route_enemy_counts(route_id)
	for m in MATCHUP:
		var entry: Dictionary = m
		var etype: String = str(entry.get("enemy", ""))
		var sk: String = str(entry.get("skill", ""))
		if int(counts.get(etype, 0)) > 0 and not player_skills.has(sk):
			return sk
	return ""

# 맵의 적 타입별 개체 수.
static func _route_enemy_counts(route_id: String) -> Dictionary:
	return MapData.route_enemy_counts(route_id)

static func find_line(line_id: String) -> Dictionary:
	for line in LINES:
		var l: Dictionary = line
		if l.get("id", "") == line_id:
			return l
	return {}

# tier는 1~TIER_MAX. 범위 밖이면 빈 Dictionary.
static func find_tier(line_id: String, tier: int) -> Dictionary:
	if tier < 1 or tier > TIER_MAX:
		return {}
	var line: Dictionary = find_line(line_id)
	if line.is_empty():
		return {}
	var tiers: Array = line.get("tiers", [])
	if tier - 1 >= tiers.size():
		return {}
	var t: Dictionary = tiers[tier - 1]
	return t

# 레벨업 카드용 표시 정보. 트리 라인이면 해당 티어 정보, 베이스라인이면 BASELINE 정보.
static func make_card(line_id: String, tier: int) -> Dictionary:
	if BASELINE.has(line_id):
		var base: Dictionary = BASELINE[line_id]
		return {
			"id": line_id, "tier": 1,
			"family": base.get("family", ""),
			"name": base.get("name", line_id),
			"desc": base.get("desc", ""),
			"active": base.get("active", false),
			"key": base.get("key", ""),
		}
	var line: Dictionary = find_line(line_id)
	var tier_def: Dictionary = find_tier(line_id, tier)
	if line.is_empty() or tier_def.is_empty():
		return {}
	return {
		"id": line_id, "tier": tier,
		"family": line.get("family", ""),
		"name": tier_def.get("name", ""),
		"desc": tier_def.get("desc", ""),
		"active": tier_def.get("active", false),
		"key": tier_def.get("key", ""),
	}
