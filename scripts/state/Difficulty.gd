class_name Difficulty
extends RefCounted

# 난이도. 시작할 때 고르고(Title), 하는 도중에도 일시정지 화면과 쓰러진 화면에서 바꾼다(ui/LevelList.gd). 바꿔서 잃는 것은 없다.
# 전설 요원으로 시작한 판만은 도중에 바꾸지 못한다.
# 난이도마다 다른 숫자는 모두 여기에 있다. 정한 이유는 docs/design/balance_framework.md 14절에 적었다.
# - 견습 요원: 체력이 줄지 않고 적이 적고 순하다(GameState.story_mode). 방과 이야기는 다른 난이도와 똑같다. 전에는 이름이 "이야기"였는데, 혼자만 사람이 아니고
#   괄호도 없어서 고를 수 있는 난이도로 보이지 않는다는 말을 듣고 바꿨다(2027-01-01).
# - 신입 요원: 체력이 두 칸 많고, 쓰러지면 그 스테이지부터 다시 한다. 떼가 한 사람 적게 온다.
# - 현장 요원: 다른 난이도의 기준이 된다.
# - 베테랑 요원: 떼마다 로봇이 더 오고(EXTRA), 경비 로봇이 막 1부터 더 자주 서고, 한 번에 겨누는 적이 하나 더 많다.
# - 전설 요원: 적은 베테랑 요원과 같다. 한 번이라도 쓰러지면 게임을 처음부터 다시 한다. 현장 요원이나 베테랑 요원으로 엔딩을 본 다음에 열리고
#   (GameState.legend_open), 새로 시작할 때만 고른다. 시작하면 끝날 때까지 바꾸지 못한다(2027-01-01 사용자 결정, Hollow Knight 의 강철 영혼 모드처럼).
# 같은 모습의 적은 어느 난이도에서나 똑같이 단단하고 똑같이 빠르다. 어려움은 눈에 보이는 것, 곧 적의 수와 강한 적의 비율로만 올린다.

enum { STORY, ROOKIE, FIELD, VETERAN, LEGEND }

const NAMES: Array[String] = ["견습 요원", "신입 요원", "현장 요원", "베테랑 요원", "전설 요원"]
const PLAIN: Array[String] = ["매우 쉬움", "쉬움", "보통", "어려움", "하드코어"]
const ABOUT: Array[String] = [
	"맞아도 체력이 줄지 않고, 적이 적게 나옵니다.",
	"체력이 5칸이고 적이 조금 적게 나오며, 쓰러지면 그 스테이지부터 다시 시작합니다.",
	"체력이 3칸이고, 쓰러지면 그 막의 첫 스테이지부터 다시 시작합니다.",
	"현장 요원과 규칙이 같고, 적이 더 많이 나옵니다.",
	"적의 수는 베테랑 요원과 같고, 쓰러지면 게임을 처음부터 다시 시작합니다.",
]
# 난이도를 고르는 화면(Title)의 표. 왼쪽 낱말은 모두 같고 오른쪽만 바뀌어, 무엇이 다른지 눈으로 비교할 수 있다. ABOUT 과 같은 규칙을 말해야 한다.
const RULES: Array[String] = ["체력", "쓰러지면", "적", "점수"]
const HEART: int = 3                                       # 시작할 때의 체력(GameState.player_max_hp)
const FALLEN: Array[String] = ["해당 없음", "그 스테이지부터 다시 시작합니다.", "그 막의 첫 스테이지부터 다시 시작합니다.", "그 막의 첫 스테이지부터 다시 시작합니다.", "게임을 처음부터 다시 시작합니다."]
const FOES: Array[String] = ["적게 나옵니다.", "조금 적게 나옵니다.", "기본 수만큼 나옵니다.", "더 많이 나옵니다.", "더 많이 나옵니다."]
# 점수의 배율. 가장 낮은 난이도를 1로 두고 위로 올린다. 낮은 쪽을 깎으면 벌로 보인다.
const SCORE: Array[int] = [1, 2, 3, 5, 8]
const HEARTS: Array[int] = [0, 2, 0, 0, 0]                 # 더 주는 체력
const AIMERS: Array[int] = [0, -1, 0, 1, 1]                # 한 번에 겨누는 적의 수(EnemyTurns.AIM_LIMIT)에 더하는 값
const APART: Array[float] = [1.0, 1.25, 1.0, 0.65, 0.65]   # 겨누기와 겨누기 사이(EnemyTurns.AIM_APART)에 곱하는 값
const ACES: Array[float] = [0.0, -0.15, 0.0, 0.3, 0.3]     # 경비 로봇의 비율(StageWaves.ACE_SHARE)에 더하는 값
const MORE: Array[int] = [0, 0, 0, 1, 1]                   # 화면에 적이 이만큼 더 남아 있어도 다음 무리가 온다(StageRush.ROOM_FOR)
const BOSS: Array[float] = [0.6, 1.0, 1.0, 1.0, 1.0]       # 보스의 체력에 곱하는 값
const STORY_MEN: int = 2                                   # "견습 요원"에서 한 무리에 오는 사람
# 베테랑 요원과 전설 요원에서 한 무리에 더 오는 적(막마다). ace 는 경비 로봇, elite 는 대형 로봇, 빈 칸은 줄을 타고 내려오는 사람이다.
const EXTRA: Array[Array] = [["ace"], ["ace", ""], ["ace", ""], ["elite", ""], ["elite", ""]]

# 화면에 적는 이름. 보통 쓰는 말을 괄호에 함께 적는다.
static func title(k: int) -> String:
	return "%s (%s)" % [Loc.t(NAMES[k]), Loc.t(PLAIN[k])]

# 표의 오른쪽에 적는 것. RULES 와 차례가 같다.
static func rules(k: int) -> Array[String]:
	var life: String = Loc.t("맞아도 줄지 않습니다.") if k == STORY else Loc.t("%d칸") % (HEART + HEARTS[k])
	return [life, Loc.t(FALLEN[k]), Loc.t(FOES[k]), Loc.t("%d배") % SCORE[k]]

static func hearts() -> int:
	return HEARTS[GameState.level]

static func aimers(n: int) -> int:
	return maxi(1, n + AIMERS[GameState.level])

static func apart() -> float:
	return APART[GameState.level]

# 방에 적을 세우는 규칙은 그 방에 들어설 때의 난이도를 따른다. 방에서 난이도를 바꾸면 문이 미리 세어 둔 적의 수와 어긋나기 때문이다.
# 막 1에는 로봇이 없다. 베테랑 요원과 전설 요원에서만 막 1부터 선다.
static func aces(share: float) -> float:
	return clampf(share + ACES[GameState.level_here], 0.0, 0.95) if share > 0.0 or GameState.level_here >= VETERAN else 0.0

static func more() -> int:
	return MORE[GameState.level_here]

# "견습 요원"으로 들어온 방인가. 떼의 앞장도, 매복도, 위장한 적도 없다.
static func calm() -> bool:
	return GameState.level_here == STORY

static func boss_share() -> float:
	return BOSS[GameState.level]

# 한 무리로 내려오는 사람들(StageRush). 더 오는 적은 맨 나중에, 요원에게서 가장 먼 사람의 뒤로 내려온다(StageRush._behind).
static func crew(men: Array) -> Array:
	match GameState.level_here:
		STORY:
			return _fewer(men, STORY_MEN)
		ROOKIE:
			return _fewer(men, maxi(STORY_MEN, men.size() - 1))
		VETERAN, LEGEND when not men.is_empty():
			var at: float = float((men[0] as Dictionary)["x"]) if men[0] is Dictionary else float(men[0])
			return men + EXTRA[clampi(GameState.act_for_stage(GameState.current_stage), 0, EXTRA.size() - 1)].map(func(lead: String) -> Dictionary:
				return {"x": at, "gem": false} if lead == "" else {"x": at, lead: true, "gem": false})
	return men

# 뒤에서부터 덜어 낸다. 기관총을 든 로봇은 남긴다. 총을 주워 쓰는 재미는 어느 난이도에서나 있어야 한다.
static func _fewer(men: Array, most: int) -> Array:
	var kept: Array = men.slice(0, most)
	for m: Variant in men.slice(most):
		if m is Dictionary and (m as Dictionary).has("arms"):
			kept[-1] = m
	return kept

# 쓰러진 스테이지부터 다시 하는가. 아니면 그 막의 처음부터 한다.
static func near_retry() -> bool:
	return GameState.level <= ROOKIE

# 한 번 쓰러지면 게임이 끝나는가. 어두운 방과 보스전과 나가는 길도 예외가 아니다(GameState.settle_fall, StageDeath). 연습장과 시험판은 끝날 판이 없으므로 그 방을 다시 한다.
static func one_life() -> bool:
	return GameState.level == LEGEND and not GameState.is_side_trip()
