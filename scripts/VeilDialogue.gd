class_name VeilDialogue
extends RefCounted

# VEIL 의 말을 모아 두는 곳. 말투와 사람됨은 docs/design/dialogue_voice.md 에 적혀 있다.
# VEIL 은 오늘이 첫 현장인 성실한 신입이다. 모르면 모른다고 하고, 틀리면 바로 고치고, 재치를 부리지 않는다. 보고는 "-습니다", 부탁은 "-세요"로 한다.
# 2026-12-28 전까지는 신뢰의 단계마다 말투를 셋(보고, 조금 풀린 말, 해요체)으로 나눠 같은 말을 세 번씩 적었다. 어느 판에서도 한 사람의 말로
# 이어지지 않아서, 지금은 누구에게나 같은 말을 하고 신뢰가 쌓인 사람에게만 막의 첫머리에서 한마디를 더한다(CLOSER).

# 구역마다의 브리핑. 앞의 줄이 이야기의 뼈대라 처음 하는 판에서는 언제나 그 말을 한다. 다시 하는 판에서는 그 칸에서 아무 말이나 고른다(_line_of).
# 이야기는 네 가닥으로 이어진다. 경비를 세면 하나가 남는다(3, 4), 안 보이는 데가 생긴다(6, 7), 따라오는 신호가 있다(9~11), 드릴 말씀이 있다(13).
# 0~2 막 1, 3~5 막 2, 6~8 막 3(8 은 SENTINEL), 9~11 막 4, 12~14 막 5(13 은 드라이브를 찾는 곳, 14 는 나가는 길)이다.
const BRIEFINGS: Array = [
	["저도 현장은 오늘이 처음입니다. 모르면 모른다고 할 테니까, 그때는 요원이 판단해 주세요.",
		"경비가 같은 길만 왔다 갔다 합니다. 한 바퀴 지켜보고 움직이셔도 됩니다."],
	["첫 구역, 이상 없음. ...이렇게 적으면 되는 거 맞습니까?",
		"총소리가 나면 경비가 모입니다. 안 쏘고 지나갈 수 있으면 그것도 좋습니다."],
	["여기만 지나면 시설 안입니다. 안쪽은 저도 아는 게 없습니다. 같이 보면서 가시죠.",
		"이 구역 끝이 시설 입구입니다. 회복할 게 보이면 챙기면서 가세요."],
	["신호가 하나 잡혔다가 사라졌습니다. 장비 오류일 수도 있어서, 일단 적어만 두겠습니다.",
		"경비가 하나 더 있었는데, 다시 세 보니까 없습니다. 제가 잘못 센 것 같습니다."],
	["경비를 세면 자꾸 하나가 남습니다. 세 번 셌습니다.",
		"층수가 안 맞습니다. 안내판보다 한 층이 더 있습니다."],
	["이 층 기록은 누가 지웠습니다. 지운 사람 이름도 지웠네요.",
		"다음이 핵심부입니다. 거기서 갑자기 전기를 많이 쓰기 시작했습니다. 뭘 켠 걸까요."],
	["제 표시가 꺼지면 근처에 방해 장치가 있다는 뜻입니다. 그것만 부숴 주시면 다시 보입니다."],
	["제 표시하고 보이는 게 다르면, 보이는 쪽을 믿으세요. 그때는 제가 틀린 겁니다.",
		"경비는 하나인데 신호가 둘입니다. 이런 건 저도 처음 봅니다."],
	["안쪽에 큰 신호가 하나 있습니다. 지금까지 본 경비를 다 합쳐도 이만큼은 안 됩니다. 저것만 지나면 드라이브입니다."],
	["따라오는 신호가 있습니다. 우리가 서면 같이 섭니다.",
		"가는 데마다 경비가 먼저 와 있습니다. 누가 알려 주고 있는 것 같습니다."],
	["아까 지도에 보라색으로 뜬 추천은 제가 쓴 게 아닙니다. 누가 썼는지 찾고 있습니다.",
		"따라오는 신호가 우리가 섰던 자리마다 똑같이 섭니다. 뭘 보는 걸까요."],
	["따라오던 신호가 없어졌습니다. 어디로 갔는지 모르겠습니다.",
		"여기만 지나면 심장부입니다. 드라이브도 거기 있습니다. 이번에는 제대로 셌습니다."],
	["남은 경비가 전부 이 앞에 모여 있습니다. 다른 길은 없습니다."],
	["드라이브를 찾으면 드릴 말씀이 있습니다. 지금 하면 방해되니까, 찾고 나서 하겠습니다."],
	["이제 나가는 길만 남았습니다. 제 화면은 꺼졌는데, 말은 할 수 있습니다."],
]
# 나가는 길의 브리핑은 드라이브를 어떻게 했는지에 따라 다르다. 길도 그에 따라 다르다(scripts/maps/MapsEscape.gd).
const LEAVING: Dictionary = {
	"extract": "드라이브 챙기셨죠. 들어온 길로 다시 나가겠습니다. 경비들도 그럴 줄 알고 있을 겁니다.",
	"destroy": "드라이브가 부서졌으니까 시설도 오래 못 버팁니다. 바로 나가셔야 합니다.",
	"conceal": "드라이브가 없어진 걸 아직 아무도 모릅니다. 모르는 동안에 나가야 합니다.",
	"leave": "드라이브는 그대로 뒀으니까 아무도 안 쫓아옵니다. 천천히 나가시죠.",
}

# 스토리 모드의 다섯 구역. 이야기가 짧아서 줄도 하나씩이다.
const STORY_BRIEFINGS: Array = [
	["저도 현장은 오늘이 처음입니다. 모르면 모른다고 할 테니까, 그때는 요원이 판단해 주세요."],
	["총소리가 나면 경비가 모입니다. 안 쏘고 지나갈 수 있으면 그것도 좋습니다."],
	["경비를 세면 자꾸 하나가 남습니다. 세 번 셌습니다."],
	["제 화면이 거의 나갔습니다. 여기서는 요원이 봐 주셔야 합니다."],
	["이제 나가는 길만 남았습니다. 제 화면은 꺼졌는데, 말은 할 수 있습니다."],
]

# 막이 바뀐 뒤의 첫마디. 막 1 은 첫인사가 대신한다. 본편에서만 한다. 열쇠는 막의 번호(act_for_stage)다.
const ACT_ENTRY: Dictionary = {
	1: "시설 안입니다. 사람은 없는데 설비는 다 돌고 있네요.",
	2: "핵심부입니다. 여기는 저도 안 보이는 데가 있습니다. 그런 데는 요원이 봐 주세요.",
	3: "드라이브가 여기 없습니다. 더 안쪽입니다. 제가 구역을 잘못 셌습니다. ...죄송합니다.",
	4: "심장부입니다. 드라이브 옆에 신호가 하나 더 있습니다. 먼저 와 있었네요.",
}
# 신뢰가 쌓인 요원에게만 그 뒤에 덧붙이는 한마디.
const CLOSER: Dictionary = {
	2: "...여기까지 이렇게 빨리 올 줄은 몰랐습니다.",
	3: "...그래도 같이 온 사람이 요원이라서 다행입니다.",
	4: "무슨 일이 있어도 말은 계속하겠습니다. 듣고 계세요.",
}

# 오프닝 맨 앞 의뢰 수리 문서(lore_expansion §3-1) · 요원이 "누구 밑에서 무엇을 하러 왔는지"를
# 갖고 시작하게 한다(오프닝 갑작스러움 해소). 마지막 조항(제7조)은 설명 없는 복선 · 다회차
# 오프닝의 "덮어쓰기됨", 첫 완주 스팅어(Credits)와 짝. 다회차에도 같은 문서(매번 같은 계약).
const INTRO_CONTRACT: String = "ARCTURUS 작전 의뢰서\n의뢰인: 익명. 신원 확인 생략.\n대상: 외곽 민간 연구시설 SILO-7\n회수 대상: 데이터 드라이브 1개. 내용 열람 금지.\n제7조: 본 작전의 현장 기록은 종료와 동시에 덮어쓴다."

# 처음 하는 판의 의뢰서. 작전명과 지원 AI 까지 한 장에 적는다. 목표를 의뢰서와 시스템 화면과 VEIL 이 세 번 내리 말해서,
# 다 읽는 사람은 첫 방에 들어서기까지 1분 넘게 움직이지 못했다.
const INTRO_CONTRACT_FIRST: String = "ARCTURUS 작전 의뢰서\n작전명: PALIMPSEST\n의뢰인: 익명. 신원 확인 생략.\n대상: 외곽 민간 연구시설 SILO-7\n도면 없음. 사전 정보 없음.\n회수 대상: 데이터 드라이브 1개. 내용 열람 금지.\n현장 지원 AI: VEIL\n제7조: 본 작전의 현장 기록은 종료와 동시에 덮어쓴다."

# 의뢰서 직후 VEIL 첫 마디. 두 화면으로 분리 · ① 교신/시야 분담, ② 목표·교전선택·진입.
# 튜토리얼에서 이미 인사를 나눈 사람에게는 ② 만 하고, ① 의 나머지는 첫 방에서 걸을 때 무전으로 한다(INTRO_RADIO).
# (한 화면에 다 넣으면 줄 수가 늘어 우측 MissionVisual 목표 아이콘과 겹침 · 2026-06-23 피드백.) trust 0이라 COLD 고정.
const INTRO_VEIL: Array[String] = [
	"들리십니까, 요원? 연결됐습니다.\n건물 도면은 저도 못 받았습니다.\n그래도 못 보시는 쪽은 제가 보겠습니다.",
	"들어가서 드라이브를 찾아 나오면 됩니다.\n경비를 다 잡을 필요는 없습니다. 출구까지만 가시면 됩니다.\n그럼 시작하시죠.",
]
const INTRO_RADIO: String = "건물 도면은 저도 못 받았습니다. 그래도 못 보시는 쪽은 제가 보겠습니다."

# 처음 들어온 어두운 방에서 그 방의 첫 말에 이어서 한다(StageNight.greet). 첫 교신의 "요원이 못 보는 쪽은 제가 보겠습니다"를 지키는 자리다.
const DARK_ROOM: String = "길하고 경비는 제가 선으로 그려 드리겠습니다. 조준도 제가 할 테니까 쏘기만 하세요."

# 처음 마주친 적을 두고 딱 한 번 하는 말과 보여 주는 시간(Enemy._check_first_encounter). 드론은 StageVeilBeats 가 말한다.
# 무엇인지는 그림이 보여 주므로, 언제 움직여야 하는지만 말한다.
const FIRST_SIGHT: Dictionary = {
	"patrol": ["적은 하늘색 선으로 표시하겠습니다. 주황색으로 바뀌면 피하세요.", 3.8],
	"sniper": ["저격수입니다. 빨간 선이 하얘지면 그때 비키세요.", 3.0],
	"bomber": ["자폭병입니다. 쏘면 터지니까 멀리 있을 때 쏘세요.", 2.6],
	"shield": ["앞에서 쏘면 방패에 다 막힙니다. 뒤로 돌아가세요.", 3.0],
	"grenadier": ["유탄병입니다. 주황색 표시가 뜨면 거기로 유탄이 떨어집니다. 바싹 붙으면 못 던집니다.", 3.6],
	"caller": ["안테나 든 경비가 동료를 부릅니다. 저쪽부터 잡으세요.", 3.2],
	"elite": ["보라색 계급장을 단 경비는 잘 안 쓰러집니다. 명령도 다른 데서 받는 것 같습니다.", 4.0],
	"shiny": ["저 금색 적은 제 목록에 없습니다. 한번 잡아 보시죠.", 3.4],
}

# 신호를 막는 기계(재머)를 두고 하는 말. 처음 보았을 때가 아니라 막혔을 때 말해야 무엇을 하는 기계인지 안다.
# 덮개를 뗀 배전함에 들어가지 못했을 때(CutRoom)와 요원이 그 범위에 들어섰을 때(VeilSight) 가운데 먼저 일어난 쪽에서, 한 판에 한 번만 한다.
const JAMMED: Array = ["jam", "저 기계가 제 신호를 막아서 배전함에 못 들어갑니다. 먼저 부숴 주세요.", 3.2]
const JAM_NEAR: Array = ["jam", "저 기계가 제 신호를 막고 있습니다. 부숴 주세요.", 2.6]

# --- 다회차(완주 1회 이상, playthrough_count>=1) 변형 · 오프닝이 1회차와 달라진다. ---
# 톤: 작전명 PALIMPSEST(덮어쓰여도 흔적이 남는 문서) + 게임의 루프/리셋 테마. VEIL은 기록상 '처음'인데
# 어쩐지 낯익어한다(4번째 벽 금지 · "플레이어가 전에 했다"가 아니라 VEIL의 흔적/기억으로 처리). trust 0=COLD.
# 화면당 3줄 유지(우측 MissionVisual 겹침 회피). 어미는 1회차와 같은 격식체.
const INTRO_SYSTEM_REPLAY: String = "임무: 보안 시설 SILO-7 침투\n목표: 심장부의 데이터 드라이브 회수 후 탈출\n이전 작전 기록: 덮어씀 (일부 남아 있음)\n현장 지원 AI: VEIL\n작전명: PALIMPSEST"
const INTRO_SYSTEM_LAST: String = "작전명: PALIMPSEST\n현장 지원 AI: VEIL\n이전 작전 기록: 덮어쓰기됨 (일부 복구)"
const INTRO_VEIL_REPLAY: Array[String] = [
	"들리십니까, 요원? 연결됐습니다.\n처음 뵙는데, 요원 장비가 벌써 등록돼 있네요.\n언제 등록했는지는 안 나옵니다.",
	"들어가서 드라이브를 찾아 나오면 됩니다.\n...이 설명, 전에도 드린 것 같은데요. 기록에는 없습니다.\n그럼 시작하시죠.",
]

# 요원이 끊기로 한 장치가 합선으로 터졌을 때. 막 4의 방(CutRoom)과 최종 보스전(FinalStage)이 한 판에 한 번 말한다.
const KEPT: Dictionary = {
	"gun": "포탑에는 손 안 댔습니다. 약속드린 대로입니다.",
	"train": "열차에는 손 안 댔습니다. 약속드린 대로입니다.",
	"steam": "증기는 안 건드렸습니다. 약속드린 대로입니다.",
	"spark": "저 배전함에는 손 안 댔습니다. 약속드린 대로입니다.",
	"weight": "프레스에는 손 안 댔습니다. 약속드린 대로입니다.",
}

# 레벨업 fallback · 특정 추천(★)이 없을 때. 그래서 카드에 ★가 안 붙으니, 멘트도 "딱 집어줄 게
# 없다 / 요원 선택을 따른다"로 일관되게(위치 참조 금지 · "두 번째" 같은 건 ★ 앵커가 없어 혼란).
const SKILL_GENERIC_COMMENTS: Array[String] = [
	"다 쓸 만합니다. 편한 걸로 고르세요.",
	"이번에는 저도 뭐가 나은지 모르겠습니다.",
	"하시던 대로 고르시면 됩니다.",
	"이건 저보다 요원이 잘 아실 겁니다.",
	"뭘 고르시든 제가 맞추겠습니다.",
	"급한 것부터 고르세요. 나머지는 다음에 또 나옵니다.",
]

# ─── 쓰러진 다음에 하는 말 ───
# 처음 겪은 까닭이면 그것을 피하는 법을 말한다. 열쇠는 쓰러진 화면에 적히는 사망 원인의 이름(GameState.hurt_by)이다.
# 까닭은 바로 위에 적혀 있으므로 다시 부르지 않는다. 같은 까닭으로 또 쓰러지면 되풀이하지 않고 아래의 말에서 고른다.
const DEATH_TIP: Dictionary = {
	"정찰병": "가까이 붙으면 들이받습니다. 붉게 깜빡이면 뛰어넘으세요.",
	"저격수": "선이 하얘지면 더는 안 따라옵니다. 그때 비키시면 됩니다.",
	"드론": "뛰는 쪽 앞에다 폭탄을 떨어뜨립니다. 떨어지는 게 보이면 돌아서세요.",
	"자폭병": "총에 맞고도 몇 걸음은 더 옵니다. 멀리서 쏘고 물러나세요.",
	"방패병": "방패를 뒤로 빼면 곧 밀치려는 겁니다. 그때 뛰어넘으세요.",
	"유탄병": "유탄은 엄폐물을 넘어옵니다. 숨는 것보다 붙는 게 낫습니다.",
	"포탑": "포탑 밑에 배전함이 있습니다. 손을 대 주시면 제가 포탑을 움직이고, 쏘시면 그냥 멈춥니다.",
	"자동 포탑": "저건 케이블이 없어서 저도 못 건드립니다. 쉬는 틈에 지나가세요.",
	"전기": "양쪽에서 불꽃이 튀면 곧 전기가 흐릅니다. 그때 뛰세요.",
	"증기": "구멍이 주황색으로 달아오르면 곧 증기가 나옵니다. 그 위만 피하세요.",
	"프레스": "밑에 들어가면 떨어집니다. 덜컹하면 바로 빠져나오세요.",
	"열차": "열차는 소리가 먼저 들립니다. 들리면 위로 올라가세요.",
	"노란 철골": "철골은 지붕 바로 위로 지나갑니다. 숙여도 맞으니까 점프하세요.",
	"구덩이에 떨어짐": "끝까지 가서 뛰셔야 합니다. 일찍 뛰면 못 건넙니다.",
	"떨어지는 바위": "떨어질 자리가 먼저 보입니다. 거기만 피하시면 됩니다.",
	"떨어지는 잔해": "떨어질 자리에 그림자가 먼저 생깁니다. 바닥을 보세요.",
	"가시": "가시는 저도 못 치웁니다. 대시로 지나가세요.",
	"배관의 뜨거운 물": "천장에 방울이 맺히면 곧 떨어집니다. 그 밑만 피하시면 됩니다.",
	"배수관의 물줄기": "배수관이 덜컹거리면 곧 물이 쏟아집니다. 발판으로 올라가세요.",
	"차오른 물": "낮은 발판부터 잠깁니다. 물이 차오르면 바로 올라가세요.",
	"붕괴에 휩쓸림": "멈추면 따라잡힙니다. 뒤는 제가 볼 테니까 뛰기만 하세요.",
	"스캔 빔": "빔이 오면 파란 띠가 있는 칸에 서 계세요. 거기는 안 비칩니다.",
	"보스와 부딪힘": "그 기계는 부딪치기만 해도 다칩니다. 붉은 선이 뜨면 위나 아래로 피하세요.",
	"보스의 내리찍기": "바닥에 붉은 표시가 뜨면 거기를 내리찍습니다. 찍고 나면 잠깐 박혀 있으니까 그때 쏘세요.",
	"보스의 미사일": "그 기계는 돌아설 때마다 미사일을 쏩니다. 돌진을 피하셨어도 계속 움직이세요.",
	"보스의 폭탄": "머리 위까지 와서 폭탄을 떨어뜨립니다. 멈추지 말고 계속 움직이세요.",
	"보스의 자폭": "그 기계가 터질 때는 바닥이 위험합니다. 붉은 선이 뜨면 그 위로 올라가세요.",
	"불길": "불은 금방 꺼집니다. 꺼지면 지나가세요.",
	"폭발": "장치가 주황색으로 달아오르면 곧 터집니다. 그 옆으로 가지 마세요.",
	"불붙은 파편": "바닥에 둥근 표시가 뜨면 거기로 불붙은 파편이 떨어집니다. 그 자리만 피하세요.",
	"차오르는 불": "불이 한 층씩 올라옵니다. 밑을 보지 말고 계속 올라가세요.",
	"보스의 팔": "팔이 머리 위에서 멈추면 떨어집니다. 그때 비키세요.",
	"보스의 머리": "케이블이 팽팽해지면 머리가 그 줄을 타고 옵니다. 그때 옆으로 빠지세요.",
	"보스의 총알": "눈에서 나오는 빛에 오래 걸리면 쏩니다. 빛에서 먼저 나오세요.",
	"달아오른 케이블": "흐린 선이 뜨면 곧 그 자리가 달아오릅니다. 그 전에 비키세요.",
	"코어": "경비는 요원보다 코어를 먼저 노립니다. 코어에 붙은 쪽부터 잡으세요.",
}

static func death_tip(cause: String) -> String:
	if not DEATH_TIP.has(cause) or GameState.knows("fell:" + cause):
		return ""
	GameState.learn("fell:" + cause)
	return str(DEATH_TIP[cause])

# 이미 들은 까닭이면 처음 쓰러졌는지와, VEIL 이 권한 길이었는지에 따라 고른다.
const DEATH_FIRST: Array[String] = ["...요원? 들리십니까? 다행입니다. 신호가 돌아왔습니다.", "신호가 잠깐 끊겼습니다. 괜찮으십니까?"]
const DEATH_FOLLOWED: Array[String] = ["제가 추천한 길이었습니다. ...죄송합니다. 다시 확인하겠습니다.", "제 말대로 하셨는데 이렇게 됐습니다. 다음에는 더 빨리 말씀드리겠습니다."]
const DEATH_OWN: Array[String] = ["어디서 막히는지는 알았습니다. 다시 가시죠.", "방금 건 저도 늦게 봤습니다. 다음에는 먼저 말씀드리겠습니다.",
	"괜찮습니다. 지나온 길은 제가 다 적어 뒀습니다."]
# 여러 번 쓰러진 사람과, 좀처럼 쓰러지지 않던 사람에게 하는 말(GameState.competence_tier).
const DEATH_STRUGGLE: Array[String] = ["여기가 어려운 데라서 그렇습니다. 천천히 하셔도 됩니다.", "저도 뾰족한 수는 없습니다. ...그래도 같이 찾아보시죠.",
	"쏘는 것보다 피하는 게 먼저인 것 같습니다. 한번 그렇게 해 보시죠."]
const DEATH_SKILLED: Array[String] = ["여기서 막히실 줄은 몰랐습니다. 다시 가시죠.", "지금까지 너무 잘하셔서 저도 마음을 놓고 있었습니다."]

# ─── API ──────────────────────────────────────────────────

# 막이 바뀐 뒤의 첫 구역이면 첫마디, 아니면 "". Briefing 이 막의 이름을 띄운 다음 브리핑 앞에 끼운다.
static func get_act_entry_line(stage_index: int) -> String:
	if GameState.story_mode or not GameState.is_act_start(stage_index):
		return ""
	var act: int = GameState.act_for_stage(stage_index)
	if not ACT_ENTRY.has(act):
		return ""
	var line: String = Loc.t(str(ACT_ENTRY[act]))
	if CLOSER.has(act) and GameState.veil_register_band() == "warm":
		line += "\n" + Loc.t(str(CLOSER[act]))
	return line

# 지하철역에서 열차를 타고 온 다음의 첫 브리핑. 배전함을 두고 온 사람은 하역장에서 옛 VEIL 의 말을 들었고(scripts/cut/CutLine.gd), 끊은 사람은 듣지 못했다.
# VEIL 은 제 회선에 무엇이 끼어든 것까지만 안다. 목소리의 주인은 막 3의 끝에서 드러난다.
# 막 2의 승강장에서 온 다음(scripts/cut/CutDock.gd)도 같다. 거기에서 맡긴 것이 없으면 여느 브리핑을 한다.
static func _off_the_train(stage_index: int) -> String:
	if stage_index == GameState.act_start_stage(2) and not GameState.story_mode:
		match GameState.dock_choice():
			1 when int(GameState.held.get("train", 0)) == 1:
				return "터널에서 잡음이 또 들어왔습니다. 없애 보려고 했는데 잘 안 됩니다."
			1:
				return "승강장에 두고 온 배전함을 누가 건드렸습니다. 장치는 아직 제가 움직이고 있습니다."
			2:
				return "승강장에서 끊으신 장치는 그대로 멈춰 있습니다. 누가 켜 보려고는 했습니다."
	if GameState.route_history.find("route_subway") != stage_index - 1:
		return ""
	match int(GameState.held.get("train", 0)):
		1: return "역에서 제 회선에 잡음이 들어왔습니다. 혹시 무슨 말 들으셨으면... 제가 한 말은 아닙니다."
		2: return "역에서 열차를 뺏어 갔던 신호가 방금 앞쪽에서 또 잡혔습니다. 금방 사라졌습니다."
	return ""

static func get_briefing(stage_index: int) -> String:
	var fresh: String = _off_the_train(stage_index)
	if fresh != "":
		return fresh
	var all: Array = STORY_BRIEFINGS if GameState.story_mode else BRIEFINGS
	if stage_index < 0 or stage_index >= all.size():
		return ""
	if not GameState.story_mode and stage_index == all.size() - 1 and LEAVING.has(GameState.disposal_choice):
		return str(LEAVING[GameState.disposal_choice])
	return _line_of(all[stage_index])

# 처음 하는 판에서는 언제나 앞의 말을 한다. 이야기가 그 차례로 이어지기 때문이다.
static func _line_of(pool: Array) -> String:
	return str(pool[0]) if pool.size() == 1 or not GameState.is_replay_run() else _pick(pool)

# ─── 회수 비트 대사(단일 소스) · 스토리 lab 경로(Stage, 종이 문서)와 14-2 터널(CoreTunnel,
# 터미널 리드아웃)이 공유한다. 문구는 플레이스홀더(전수 검토 대상). ────────────────────
# 복호화 리드아웃 라인. {text, kind(title/kv/blank), label?, delay}. 기록체만 · 해설·대사 혼입 금지.
# 2026-08-30 서식 리뉴얼: "라벨: 값" 줄은 kv(label + text)로 분리 · 뷰어는 열 정렬, 터널 리드아웃은
# CoreTunnel이 "라벨: 값"으로 다시 합쳐 한 줄로 찍는다(문구 동일).
# 15차 리뉴얼(2026-08-31): 납득 사다리. "자료가 아니라 실행 파일" → "지금 실행 중이고
# 연결 대상이 요원" → 그제서야 "빌드 서명: VEIL"(slow · 글자 하나씩 + 틱 SFX + 스팅·틴트).
# 서명이 충격인 이유(드라이브 = 켜져서 나와 붙어 있는 프로그램 = VEIL 본체)를 서명 전에 다 준다.
static func get_recovery_doc_lines() -> Array:
	return [
		{"text": "회수 데이터: 암호 해제 완료", "kind": "title", "delay": 0.6},
		{"text": "", "kind": "blank", "delay": 0.2},
		{"kind": "kv", "label": "회수 대상", "text": "핵심 데이터 드라이브 (확보)", "delay": 0.6},
		{"kind": "kv", "label": "드라이브 내용물", "text": "실행 파일 1건. 자료 없음.", "delay": 0.8},
		{"kind": "kv", "label": "상태", "text": "[[실행 중]] (세션 1, 연결 대상: 요원)", "delay": 1.2},
		{"kind": "kv", "label": "빌드 서명", "text": "[[VEIL]]", "slow": true, "t_int": 0.26, "delay": 1.4},
	]

# ── ARCTURUS 아카이브 문서(격리 병동 잠긴 문 이스터에그 · StageSecrets._arcturus_document_lines 래퍼) ──
# 문서 서식 리뉴얼(2026-08-30): 한 장 종이에 세 문서가 장 경계(sheet)로 나뉘어 쌓이고 각각 실물 서식을 따른다.
#   A 사내 메모 = 머리 블록(수신·발신·제목 + 우측 일자) → 괘선 → 문단 → 번호 항목 → 우측 서명
#   B 회의록   = 표(일시·장소·참석자·주제) → 결론·비고 상자 → 검열 바
#   C 내부 메모 = 표(요원 코드·임무·상태·협조도) → 비고 상자 → 우측 서명
# 14차 판정(2026-08-30): "단편" 낱말 제거 · 문서 종류 배지 삭제(제목과 겹침) · "[측정 중]" 괄호 제거.
# 행 종류는 ArcturusDocumentOverlay 머리 주석 · 문구 미러 = docs/dialogue/story_docs.md §5.
static func get_arcturus_archive_lines() -> Array:
	var out: Array = []
	out.append({"kind": "title", "text": "ARCTURUS 내부 문서", "delay": 0.6})
	out.append({"kind": "blank", "text": "", "delay": 0.2})
	# A · 인사팀 온보딩(사내 메모)
	out.append({"kind": "section", "tag": "A", "text": "인사팀 온보딩 메모", "delay": 0.4})
	out.append({"kind": "kv", "label": "수신", "text": "신규 요원 전원", "right_label": "일자", "right_text": "[REDACTED]", "gap": 6.0, "delay": 0.4})
	out.append({"kind": "kv", "label": "발신", "text": "인사팀", "gap": 6.0, "delay": 0.4})
	out.append({"kind": "kv", "label": "제목", "text": "온보딩 안내", "delay": 0.4})
	out.append({"kind": "rule", "delay": 0.2})
	out.append({"kind": "para", "text": "ARCTURUS에 오신 것을 환영합니다.", "delay": 0.6})
	out.append({"kind": "num", "n": "1.", "text": "본사는 공식적으로 [[존재하지 않습니다]].", "delay": 0.6})
	out.append({"kind": "num", "n": "2.", "text": "임무는 어떤 것도 기록에 남지 않습니다.", "delay": 0.6})
	out.append({"kind": "num", "n": "3.", "text": "질문하지 마세요. 결과만 내세요.", "delay": 0.7})
	out.append({"kind": "sign", "text": "인사팀", "sub": "(인사팀도 공식적으로 존재하지 않습니다)", "delay": 0.5})
	out.append({"kind": "cut", "text": "이하 6행 삭제 (감시팀)", "delay": 0.4})
	out.append({"kind": "sheet", "delay": 0.4})
	# B · VEIL 회의록(표 + 결론·비고 상자)
	out.append({"kind": "section", "tag": "B", "text": "VEIL 프로젝트 초기 회의록", "delay": 0.4})
	out.append({"kind": "form", "label": "일시", "text": "[REDACTED]", "delay": 0.3})
	out.append({"kind": "form", "label": "장소", "text": "[REDACTED]", "delay": 0.3})
	out.append({"kind": "form", "label": "참석자", "text": "[REDACTED], [REDACTED], [REDACTED]", "delay": 0.6})
	out.append({"kind": "form", "label": "주제", "text": "VEIL 감정 모듈 탑재 여부", "last": true, "delay": 0.6})
	out.append({"kind": "blank", "text": "", "h": 10.0, "delay": 0.1})
	out.append({"kind": "note", "label": "결론", "text": "탑재 보류. 구조가 불필요하게 복잡해짐.", "delay": 0.7})
	out.append({"kind": "note", "label": "비고", "text": "감정 모듈이 없는 [[VEIL-2]]가 [[이상 반응]]을 보임. 추가 조사 예정.", "delay": 0.6})
	out.append({"kind": "redacted", "text": "[REDACTED]", "delay": 0.5})
	out.append({"kind": "cut", "text": "이하 11행 삭제 (감시팀)", "delay": 0.4})
	out.append({"kind": "sheet", "delay": 0.4})
	# C · 감시팀 메모(요원 기록 표 + 비고 + 서명)
	out.append({"kind": "section", "tag": "C", "text": "감시팀 내부 메모", "delay": 0.4})
	out.append({"kind": "form", "label": "요원 코드", "text": "[REDACTED]", "delay": 0.5})
	out.append({"kind": "form", "label": "임무", "text": "[[PALIMPSEST]]", "delay": 0.5})
	out.append({"kind": "form", "label": "현재 상태", "text": "진행 중", "delay": 0.5})
	out.append({"kind": "form", "label": "VEIL과의 협력도", "text": "측정 중", "last": true, "delay": 0.6})
	out.append({"kind": "blank", "text": "", "h": 10.0, "delay": 0.1})
	out.append({"kind": "note", "label": "비고", "text": "요원이 이 문서를 읽고 있다면 이미 임무 범위를 벗어난 것임.", "delay": 0.7})
	out.append({"kind": "sign", "text": "감시팀", "delay": 0.5})
	out.append({"kind": "cut", "text": "이하 2행 삭제 (감시팀)", "delay": 0.4})
	return out

# ── server_hall 숨은 서버 로그(선반 위 레버 · StageSecrets._server_log_doc_lines 래퍼) · 라이벌 = 폐기된 선대 빌드 복선 ──
# 문서는 기록체만(2026-08-15) · VEIL 실황 반응은 문서 밖 자막(2026-08-16). 서식 리뉴얼(2026-08-30): 로그 행
# (log · ts/lvl 열 + 메시지) + 덮어쓰인 구간 띠(corrupt). 14차 판정: "단편" 제거 · 덮어쓰임 줄 괄호 제거.
# 15차 리뉴얼(2026-08-31): 앞의 일상 잡음 고속 덤프는 오버레이 preamble(영문 기술 표기) 담당. 여기는
# 그 덤프가 손상 구간(gap)에서 끊긴 뒤 이어지는 복구본. corrupt 띠 확대(rows 2). 마지막 줄은 live ·
# 복구된 과거가 아니라 열람하는 지금 이 순간 쓰이는 줄(ts = 실제 현재 시각 + 사람 타자 속도).
static func get_server_log_lines() -> Array:
	return [
		{"text": "손상 구간: 212행 복구 불가, 건너뜀", "kind": "gap", "delay": 0.8},
		{"text": "서버 로그 (복구본)", "kind": "title", "delay": 0.6},
		{"text": "", "kind": "blank", "delay": 0.2},
		{"text": "중복 감시 감지. 등록되지 않은 프로그램 1건.", "kind": "log", "ts": "03:41:07", "lvl": "WARN", "delay": 0.6},
		{"text": "빌드 조회: 현행 빌드의 [[이전 빌드]]. 상태: [[폐기]]. 삭제 절차 미완료.", "kind": "log", "ts": "03:41:09", "lvl": "INFO", "delay": 0.6},
		{"text": "설계 노트 발췌: \"더 사람처럼 만들 것. 눈, 목소리, 머뭇거림까지.\"", "kind": "log", "ts": "03:41:09", "lvl": "NOTE", "delay": 0.7},
		{"text": "폐기 사유: [[사람을 너무 닮았음]]. 다음 빌드부터 단순하게 되돌림.", "kind": "log", "ts": "03:41:10", "lvl": "NOTE", "delay": 0.7},
		{"text": "권한 충돌: 같은 대상을 감시하는 세션 2건.", "kind": "log", "ts": "03:41:14", "lvl": "WARN", "delay": 0.5},
		{"text": "세션 1은 대상의 위치를 추적. 세션 2는 대상의 시야 영상을 확인.", "kind": "log", "ts": "03:41:14", "lvl": "INFO", "delay": 0.8},
		{"text": "이하 구간 덮어쓰임, 복구 불가", "kind": "corrupt", "rows": 2, "delay": 1.6},
		{"text": "발신자 없는 메시지 1건 발견: \"[[기다리고 있었습니다.]]\"", "kind": "log", "lvl": "ALRT", "live": true, "t_int": 0.085, "delay": 0.9},
	]

# 리드아웃 직후 VEIL의 고백 · truth_seen(???에서 이미 본 회차)이면 "이미 안다" 톤. {text, dur}.
static func get_recovery_confession(truth_seen: bool) -> Array:
	if truth_seen:
		return [{"text": "...요원은 벌써 알고 계셨죠. 네, 그 드라이브가 접니다.", "dur": 3.8}]
	return [{"text": "...말씀드릴 게 있습니다, 요원.\n그 드라이브, 접니다. 처음부터 저를 꺼내 오는 작전이었습니다.", "dur": 4.4}]

# 의뢰 기록 화면. 처음 하는 판은 한 장이고, 다회차는 같은 의뢰서 뒤에 "덮어쓰기됨" 이 적힌 임무 기록이 한 장 더 나온다
# (웹 개인 플레이라 닫았다 와도 영속). replaying(즉시 리플레이)도 다회차다.
static func get_intro_records() -> Array[String]:
	if GameState.is_replay_run():
		return [INTRO_CONTRACT, INTRO_SYSTEM_REPLAY if GameState.story_mode or GameState.rival_last_disposal == "" else _last_record()]
	return [INTRO_CONTRACT_FIRST]

# 덮어쓴 지난 작전의 기록에서 되살아난 줄. 본편을 끝까지 간 사람이면 그때 고른 드라이브 처리와, VEIL 에게 맡기고 끊은 장치가 적혀 있다.
# 결말을 하나 더 보려는 사람이 무엇을 다르게 할지 여기에서 떠올린다. 스토리 모드의 판은 적지 않는다(RivalMemory).
static func _last_record() -> String:
	var rows: Array[String] = [Loc.t(INTRO_SYSTEM_LAST), Loc.t("드라이브 처리: %s") % Loc.t(EndingResolver.disposal_label(GameState.rival_last_disposal))]
	for how: int in [1, 2]:
		var names: Array[String] = []
		for d: String in GameState.DEVICES:
			if int(GameState.rival_last_held.get(d, 0)) == how:
				names.append(Loc.t(str(RouteData.DEVICE_LABELS[d])))
		if not names.is_empty():
			rows.append((Loc.t("맡긴 장치: %s") if how == 1 else Loc.t("끊은 장치: %s")) % Loc.row(names))
	return "\n".join(rows)

# 튜토리얼에서 VEIL 과 이미 통신했는가. 그 사람에게 통신이 연결됐다는 인사를 되풀이하지 않는다.
static func met_in_training() -> bool:
	return GameState.tutorial_done and not GameState.is_replay_run()

static func get_intro_veil_lines() -> Array[String]:
	if not (GameState.is_replay_run()):
		return INTRO_VEIL.slice(1) if met_in_training() else INTRO_VEIL
	# 다회차일 때 기본 변형에 엔딩 수집 비트를 덧붙인다(엔딩 9개: 처리×신뢰 8 + 진실 1).
	# 9개 다 봤으면 완수 인정, 6개 이상이면 남은 갈래 암시. 데모의 결말은 SettingsStore 가 읽을 때 걸러 낸다.
	var out: Array[String] = []
	for s in INTRO_VEIL_REPLAY:
		out.append(s)
	var seen: int = EndingResolver.counted(GameState.endings_seen)
	if seen >= 9:
		out.append("지워진 작전 기록을 이어 붙여 봤습니다. 결과가 아홉 가지입니다.\n빠진 게 없습니다. 이게 전부인 것 같습니다.\n...그런데 또 오셨네요.")
	elif seen >= 6:
		out.append("지워진 작전 기록을 이어 붙여 봤습니다.\n결과가 제각각인데, 몇 가지가 비어 있습니다.\n아직 안 해 보신 선택이 있는 것 같습니다.")
	return out

static func get_levelup_advice(player_skills: Dictionary, route_tags: Array, route_id: String = "") -> Dictionary:
	# 멘트 + 추천 family + (있으면) 콕 집은 skill_id를 반환 → LevelUpOverlay가 일치 카드에 ★.
	# 트리 라인 보유 여부는 player_skills.has(id)로 체크 (티어 무관).
	# 1순위: 현재 맵 적 구성에 따른 스킬-적 상성 · 미보유 약점 스킬을 콕 집어 추천.
	var mskill: String = SkillTreeData.matchup_skill_for_route(route_id, player_skills)
	if mskill != "":
		var fam: String = str(SkillTreeData.find_line(mskill).get("family", ""))
		return {"line": _matchup_line(mskill), "family": fam, "skill_id": mskill}
	# 2순위(폴백): 기존 route_tags 기반 family 추천.
	var has_ranged_buff: bool = player_skills.has("fire_boost") or player_skills.has("multishot") or player_skills.has("explosive")
	var has_mobility_buff: bool = player_skills.has("dash_boost") or player_skills.has("glide")
	var has_survival: bool = player_skills.has("hp") or player_skills.has("shield") or player_skills.has("barrier")
	if "근접전" in route_tags and not has_ranged_buff:
		return {"line": "가까이서 싸울 일이 많은 방입니다. 공격 쪽이 좋겠습니다.", "family": SkillTreeData.FAMILY_COMBAT, "skill_id": ""}
	if "함정" in route_tags and not has_mobility_buff:
		return {"line": "함정이 많은 방입니다. 대시 강화나 활강이 있으면 편합니다.", "family": SkillTreeData.FAMILY_MOBILITY, "skill_id": ""}
	if "드론" in route_tags and not has_ranged_buff:
		return {"line": "드론이 있는 방입니다. 빨리 잡으려면 공격 쪽이 낫습니다.", "family": SkillTreeData.FAMILY_COMBAT, "skill_id": ""}
	if "노출" in route_tags and not has_survival:
		return {"line": "숨을 데가 없는 방입니다. 버틸 수 있는 걸로 고르세요.", "family": SkillTreeData.FAMILY_SURVIVAL, "skill_id": ""}
	if "수직" in route_tags and not has_mobility_buff:
		return {"line": "계속 올라가는 방입니다. 이동 스킬이 있으면 편합니다.", "family": SkillTreeData.FAMILY_MOBILITY, "skill_id": ""}
	if "도전" in route_tags and not has_survival:
		return {"line": "맞으면 손해가 큰 방입니다. 생존 스킬이 있으면 좋겠습니다.", "family": SkillTreeData.FAMILY_SURVIVAL, "skill_id": ""}
	if "전투" in route_tags and not has_ranged_buff:
		return {"line": "안 싸우고는 못 지나가는 방입니다. 공격 쪽이 좋겠습니다.", "family": SkillTreeData.FAMILY_COMBAT, "skill_id": ""}
	return {"line": _pick(SKILL_GENERIC_COMMENTS), "family": "", "skill_id": ""}

# 스킬-적 상성 추천 멘트 · 어느 적에 왜 그 스킬인지 콕 짚어 가르친다.
static func _matchup_line(skill_id: String) -> String:
	match skill_id:
		"explosive": return "방패병이 있습니다. 폭발물을 쓰면 방패째 날아갑니다."
		"barrier":   return "저격수가 있습니다. 방어막이 있으면 한 발은 막아 줍니다."
		"glide":     return "드론이 있습니다. 활강이 있으면 공중에서 폭탄을 피할 수 있습니다."
		"fire_boost": return "자폭병이 있습니다. 가까이 오기 전에 잡으려면 공격 쪽입니다."
	return "여기서는 제가 표시한 스킬이 잘 맞을 겁니다."

# ─── 처음 마주친 것을 알려 주는 한 줄 ─────────────────────
# 한 런에 한 번씩만 나온다. 언제 부를지는 부르는 쪽이 정하고 GameState 의 깃발을 세운다.
# 드론의 첫 줄은 방에 들어서고 조금 뒤에 나오므로 StageVeilBeats 에 있다.

# 유탄병이 처음 가까이 보일 때(Enemy). 떨어질 자리를 알리는 주황색 표시는 LandingMark 가 그린다.
# 가까이에서 잡은 적의 회복 조각이 처음 손에 들어왔을 때(HealShard). 붙어서 싸우면 회복한다는 것을 이 줄로 안다.
static func get_heal_shard_intro() -> String:
	return "회복 조각입니다. 적을 가까이서 잡으면 나옵니다. 네 개면 체력이 한 칸 찹니다."

static func get_death_briefing(death_count: int, followed_advice: bool) -> String:
	var comp: String = GameState.competence_tier()
	if comp == "skilled":
		return _pick(DEATH_SKILLED)
	if comp == "struggling" and death_count >= 3 and randi() % 2 == 0:
		return _pick(DEATH_STRUGGLE)
	if death_count <= 1:
		return _pick(DEATH_FIRST)
	return _pick(DEATH_FOLLOWED if followed_advice else DEATH_OWN)

static func _pick(pool: Array) -> String:
	return "" if pool.is_empty() else str(pool[randi() % pool.size()])
