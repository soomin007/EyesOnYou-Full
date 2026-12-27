class_name VeilDialogue
extends RefCounted

# ─── Stage 브리핑 · 신뢰밴드 × 진행도 grid (veil_pool_remap.md) ──────────────
# 재설계(2026-06-13): 어투를 stage가 아니라 **신뢰 단계**로 고른다(veil_register_band).
#   - 내용(비트)=진행도 고정(시야 붕괴 아크는 막판 고정). 어투(register)=신뢰.
#   - 3밴드: COLD(격식 작전통신) / THAW(격식+해요·저도 누수) / WARM(해요체 사적).
#   - 도달 가능 밴드만 채우고, 빈 셀은 _resolve_band_cell이 인접 밴드로 폴백.
# 기존 ACT1/2/3 풀을 그대로 재활용 · 풀을 고르는 *축*만 stage→trust로 바뀐 것.

# 일반 모드 15스테이지 비트(5막 골격, 2026-07-07). 내부 인덱스:
# 0-2 막1 침투 / 3-5 막2 잠입 / 6-7 막3 핵심부 전투 · 8 SENTINEL / 9-11 막4 추적 / 12 막5 전투 · 13 회수 · 14 탈출.
# NOTE(골격): 9~13행은 새 막(추적·대면·회수) 플레이스홀더 · 어투/문구 사용자 검토·재작성 영역.
# (막·맵이 더 늘면 행도 함께 확대. 밴드별 빈 셀은 하위 밴드로 폴백됨.)
const BRIEFINGS_BY_BAND: Dictionary = {
	"cold": [
		["바깥 경비는 허술합니다. 몸은 여기서 풀어 두십시오.", "저도 현장은 오늘이 처음입니다. 모르는 건 모른다고 하겠습니다.", "경비가 같은 길만 돕니다. 한 바퀴 보고 움직이십시오."],
		["총소리가 나면 경비가 모여듭니다. 한번 쏘셨으면 오래 끌지 마십시오.", "경비는 뒤를 잘 안 봅니다. 돌아갈 길이 있으면 돌아가십시오.", "첫 구역 끝났습니다. 시설 입구까지 두 구역입니다."],
		["여기만 지나면 시설 안입니다. 안에서는 천장도 보십시오.", "이 구역 끝이 시설 입구입니다. 안쪽은 저도 아는 게 없습니다."],
		["신호가 하나 잡혔다가 사라졌습니다. 장비 오류로 적어 두겠습니다.", "경비가 하나 더 있었는데, 다시 세니 없습니다. 제가 잘못 셌습니다."],
		["층수가 안 맞습니다. 안에서 세니 하나가 더 있습니다.", "이 층 기록은 누가 지웠습니다. 누군지는 안 나옵니다."],
		["다음이 핵심부입니다. 회복할 게 보이면 지나치지 마십시오.", "핵심부에서 전기를 많이 쓰기 시작했습니다. 큰 걸 켠 것 같습니다."],
		["제 표시가 꺼지면 근처에 방해 장치가 있는 겁니다. 그것부터 부수십시오.", "드론하고 저격수가 같이 있습니다. 하나만 보고 계시면 안 됩니다."],
		["저한테 안 보이는 데가 늘었습니다. 제가 아무도 없다고 해도 믿지 마십시오.", "경비는 하나인데 신호가 둘입니다. 제 말하고 다르면 보이는 쪽을 믿으십시오."],
		["안쪽에 신호가 하나 있는데, 유난히 큽니다. 그것만 지나면 드라이브입니다."],
		["따라오는 신호는 우리가 서면 같이 섭니다. 우리를 잡으려는 것 같지는 않습니다.", "가는 데마다 경비가 먼저 와 있습니다. 누가 알려 주고 있습니다."],
		["아까 지도에 뜬 추천 중에 제 것이 아닌 게 있었습니다. 확인하고 있습니다.", "따라오는 신호가 우리가 섰던 자리마다 섭니다. 뭘 하는지는 안 보입니다."],
		["따라오던 신호가 없어졌습니다. 우리가 따돌렸거나 저쪽이 앞질러 갔거나, 둘 중 하나입니다.", "여기만 지나면 심장부입니다. 드라이브도 거기 있습니다. 이번에는 제대로 셌습니다."],
		["한 구역 남았습니다. 남은 경비가 전부 이 앞에 모여 있습니다.", "저쪽은 우리가 뭘 찾는지 압니다. 드라이브 앞에서 기다릴 겁니다."],
		["이 앞에 드라이브가 있습니다. 꺼낸 다음은 요원이 정하십시오.", "말씀드릴 게 있는데, 드라이브를 찾은 다음에 하겠습니다. 지금은 앞을 보십시오."],
		["나가는 길만 남았습니다. 제 표시는 이제 믿지 마십시오. 보이는 대로 가십시오.", "마지막 구역입니다. 나가실 때까지 회선은 안 끊겠습니다."],
	],
	"thaw": [
		["저도 현장은 오늘이 처음입니다. 바깥 경비로 손발부터 맞춰 보죠.", "경비가 같은 길만 도네요. 저라면 한 바퀴 지켜보고 가겠습니다."],
		["총소리가 나면 다 모입니다. 안 쏘고 지나가는 게 제일 싸게 먹힙니다.", "벌써 첫 구역이 끝났네요. 솔직히 더 걸릴 줄 알았습니다."],
		["여기만 지나면 시설 안입니다. 뭐가 나올지는 저도 모릅니다. 아는 척은 안 하겠습니다."],
		["경비가 하나 더 있었는데, 다시 세니 없네요. 장비 오류라고 적긴 했는데 찜찜합니다.", "신호가 하나 잡혔다가 사라졌습니다. 경비라고 적으려다 말았습니다. 걷는 게 경비 같지가 않아서요.", "회선에 잡음이 섞이네요. 제 쪽 문제는 아닌데, 어디서 나는지 모르겠습니다."],
		["층수가 안 맞네요. 안에서 세니 하나가 더 있습니다. 이번에는 세 번 셌습니다.", "이 층 기록은 누가 지웠네요. 지운 사람 이름까지 지웠습니다. 꼼꼼하죠."],
		["다음이 핵심부입니다. 저라면 여기서 회복할 건 다 챙기고 가겠습니다.", "핵심부에서 전기를 확 쓰기 시작했습니다. 뭘 켰는지는 몰라도 작은 건 아니겠죠."],
		["제 표시가 꺼지면 근처에 방해 장치가 있는 겁니다. 그것만 부숴 주시면 나머지는 제가 하죠.", "드론하고 저격수가 같이 있습니다. 둘 다 표시는 하겠지만, 제가 늦을 수도 있습니다."],
		["안 보이는 데가 자꾸 느네요. 장비는 멀쩡하다는데, 저는 잘 모르겠습니다.", "경비는 하나인데 신호가 둘입니다. 저도 처음 봅니다. 이번에는 요원 눈이 맞을 겁니다."],
		["안쪽에 신호가 하나 있는데, 지금까지 본 경비를 다 합쳐도 그만큼이 안 됩니다. 그게 마지막이겠죠."],
		["따라오는 신호는 우리가 서면 같이 섭니다. 잡을 거면 벌써 잡았을 텐데요.", "가는 데마다 경비가 먼저 와 있네요. 누가 알려 주고 있습니다. 저는 아닙니다."],
		["아까 지도에 뜬 추천 하나, 제가 쓴 게 아닙니다. 저는 말을 그렇게 안 합니다.", "따라오는 신호가 우리가 섰던 자리마다 섭니다. 구경하면서 오나 봅니다."],
		["따라오던 신호가 없어졌네요. 따돌린 거면 좋겠는데, 그럴 것 같지는 않습니다.", "여기만 지나면 심장부입니다. 사실 여기까지 올 확률은 반반으로 봤습니다. 이제 말해도 되겠죠."],
		["한 구역 남았습니다. 남은 경비가 전부 이 앞에 있네요. 저라면 서두르지 않겠습니다.", "저쪽도 드라이브를 노립니다. 우리가 먼저 가면 됩니다."],
		["이 앞에 드라이브가 있습니다. 꺼내서 어떻게 할지는 요원이 정하십시오. 거기에는 제 얘기도 들어 있어서, 저는 빠지겠습니다.", "드라이브를 찾으면 말씀드릴 게 있습니다. 진작 했어야 하는 말입니다."],
		["나가는 길만 남았네요. 제 표시는 이제 거의 안 맞습니다. 그래도 회선은 안 끊겠습니다."],
	],
	"warm": [
		[],
		[],
		[],
		[],
		[],
		["핵심부에서 전기를 엄청 쓰고 있어요. 이 정도면 냉방은 아니겠죠.", "벌써 여섯 번째 구역이네요. 세 번째쯤에서 쉬자고 하실 줄 알았는데요."],
		["제 표시가 꺼지면 근처에 방해 장치가 있는 거예요. 그것만 부숴 주세요. 나머지는 제가 할게요."],
		["안 보이는 데가 또 늘었어요. 그런 데는 요원이 저보다 나으니까 맡길게요."],
		["안쪽에 신호가 하나 있는데, 아주 커요. 그것만 지나면 바로 드라이브고요."],
		["우리 뒤에 오는 신호요, 우리가 서면 같이 서요. 가까이는 안 오고 보고만 있네요.", "계속 가요. 여기까지 와서 잡히면 억울하잖아요."],
		["아까 지도에 뜬 보라색 추천, 그거 저 아니에요. 제 말투는 이제 아시잖아요."],
		["따라오던 신호가 없어졌어요. 포기했거나 앞질러 갔거나. 저는 앞질러 간 쪽에 걸게요."],
		["한 구역 남았어요. 남은 경비가 전부 이 앞에 모여 있고요. 어디부터 뚫을까요?"],
		["이 앞에 드라이브가 있어요. 꺼내서 어떻게 할지는 요원이 정하세요. 거기엔 제 얘기도 들어 있으니까, 저는 빠질게요."],
		["나가는 길만 남았네요. 표시는 이제 못 하지만 말은 할 수 있어요. 시끄러워도 참으세요.", "마지막 구역이에요. 회선은 제가 잡고 있을게요. 앞만 보고 가세요."],
	],
}

# 스토리 모드 5스테이지(곡선 짧음). 비트: 0 도입 / 1 진입 / 2 흠칫+시야새기[고정] /
# 3 역전 완성[고정] / 4 탈출. (드론 배제 → "머리 위" 대신 "이쪽".)
const STORY_BRIEFINGS_BY_BAND: Dictionary = {
	"cold": [
		["바깥 경비는 허술합니다. 몸은 여기서 풀어 두십시오."],
		["총소리가 나면 경비가 모여듭니다. 한번 쏘셨으면 오래 끌지 마십시오."],
		["신호가 하나 잡혔다가 사라졌습니다. 장비 오류로 적어 두겠습니다."],
		["제 화면이 거의 나갔습니다. 여기서는 저보다 요원 눈이 낫습니다."],
		["할 일은 끝났습니다. 이제 나가시면 됩니다."],
	],
	"thaw": [
		["저도 현장은 오늘이 처음입니다. 바깥 경비로 손발부터 맞춰 보죠."],
		["총소리가 나면 다 모입니다. 안 쏘고 지나가는 게 제일 싸게 먹힙니다."],
		["경비가 하나 더 있었는데, 다시 세니 없네요. 장비 오류라고 적긴 했는데 찜찜합니다."],
		["제 화면이 거의 나갔습니다. 왜 이러는지 모르겠네요. 이번에는 요원이 봐 주셔야 합니다."],
		["할 일은 끝났습니다. 이제 나가시죠. 저도 여기 오래 있고 싶지는 않습니다."],
	],
	"warm": [
		[],
		[],
		[],
		["제 화면이 거의 나갔어요. 하필 여기서요. 이번엔 요원이 봐 주세요.", "제 화면이 거의 안 나오네요. 지금은 요원 눈이 제일 정확해요."],
		["할 일은 끝났어요. 이제 나가죠. 저도 여기 오래 있고 싶지는 않거든요."],
	],
}

# ─── 막 진입 문턱 멘트(B-4) · 막 진입 카드 직후 브리핑 앞에 1줄 ──────────────
# 막 경계를 *말*로도 박는 4중 문턱의 한 축(카드+BGM전환+이 멘트+첫 드론). 막2(잠입)=시설 내부로 들어가며
# "감시 장비도 본다" 예고, 막3(진실·탈출)=핵심부에서 "내 시야가 닿지 않는다" 예고. 막1은 PALIMPSEST 인트로가
# 담당하므로 제외. 본편 전용(스토리 모드 제외). 어투는 신뢰 밴드.  키 = 막 인덱스(act_for_stage).
const ACT_ENTRY_BY_BAND: Dictionary = {
	# 막2 · "기계" 단독 지칭은 첫 플레이어가 해석할 지시 대상이 없다는 지적(2026-08-15)으로
	# "시설의 감시 장비"로 구체화. 성분 생략 파편("제 시야 밖에서도.")도 온전한 문장으로.
	1: {
		"cold": "시설 안입니다. 사람은 없는데 설비는 다 돌고 있습니다.",
		"thaw": "시설 안입니다. 사람은 없는데 설비가 다 돌고 있네요. 저라면 배관 옆에는 안 섭니다.",
		"warm": "시설 안이에요. 사람은 없는데 설비는 다 돌고 있네요. 배관 옆에는 서지 마시고요.",
	},
	2: {
		"cold": "핵심부입니다. 저한테도 안 보이는 데가 있습니다. 거기는 요원이 보셔야 합니다.",
		"thaw": "핵심부입니다. 요원이 못 보는 쪽은 제가 보겠다고 했는데, 여기는 저도 군데군데 안 보입니다.",
		"warm": "핵심부예요. 여기는 저도 군데군데 안 보이거든요. 그런 데서는 제 말 기다리지 말고 움직이세요.",
	},
	# 막4 추적 · SENTINEL을 지났는데 무언가 따라온다(라이벌 노골화 직전). (골격 플레이스홀더 · 사용자 검토.)
	3: {
		"cold": "드라이브가 더 안쪽이었습니다. 제가 구역을 잘못 셌습니다. 여섯 구역을 더 가야 하고, 모르는 신호 하나가 따라붙었습니다.",
		"thaw": "끝인 줄 알았는데 여섯 구역이 더 있네요. 제가 잘못 셌습니다. 그리고 뒤에 모르는 신호가 하나 따라옵니다.",
		"warm": "끝인 줄 알았는데 여섯 구역이 더 있어요. 제가 잘못 셌네요. 아, 뒤에 모르는 신호가 하나 따라와요.",
	},
	# 막5 대면 · 심장부로 다시. 드라이브 회수와 처리, 그리고 그것을 노리는 또 하나의 시야. (골격 플레이스홀더.)
	4: {
		"cold": "심장부입니다. 드라이브 옆에 신호가 하나 더 있습니다. 우리를 따라오던 그 신호입니다.",
		"thaw": "심장부입니다. 드라이브 옆에 신호가 하나 더 있네요. 우리를 따라오던 게 먼저 와 있습니다.",
		"warm": "심장부예요. 드라이브 옆에 신호가 하나 더 있네요. 우리 따라오던 그거요. 언제 앞질렀을까요.",
	},
}

# 오프닝 맨 앞 의뢰 수리 문서(lore_expansion §3-1) · 요원이 "누구 밑에서 무엇을 하러 왔는지"를
# 갖고 시작하게 한다(오프닝 갑작스러움 해소). 마지막 조항(제7조)은 설명 없는 복선 · 다회차
# 오프닝의 "덮어쓰기됨", 첫 완주 스팅어(Credits)와 짝. 다회차에도 같은 문서(매번 같은 계약).
const INTRO_CONTRACT: String = "ARCTURUS 작전 수임 기록\n의뢰인: 익명. 신원 확인 생략.\n대상: 외곽 민간 연구시설 SILO-7\n회수물: 데이터 드라이브 1점. 내용 열람 금지.\n제7조: 본 작전의 현장 기록은 종료와 동시에 덮어쓴다."

# 처음 하는 판의 의뢰서. 작전명과 지원 AI 까지 한 장에 적는다. 목표를 의뢰서와 시스템 화면과 VEIL 이 세 번 내리 말해서,
# 다 읽는 사람은 첫 방에 들어서기까지 1분 넘게 움직이지 못했다.
const INTRO_CONTRACT_FIRST: String = "ARCTURUS 작전 수임 기록\n작전명: PALIMPSEST\n의뢰인: 익명. 신원 확인 생략.\n대상: 외곽 민간 연구시설 SILO-7\n도면 없음. 사전 정보 없음.\n회수물: 데이터 드라이브 1점. 내용 열람 금지.\n현장 지원 AI: VEIL\n제7조: 본 작전의 현장 기록은 종료와 동시에 덮어쓴다."

# 의뢰서 직후 VEIL 첫 마디. 두 화면으로 분리 · ① 교신/시야 분담, ② 목표·교전선택·진입.
# 튜토리얼에서 이미 인사를 나눈 사람에게는 ② 만 하고, ① 의 나머지는 첫 방에서 걸을 때 무전으로 한다(INTRO_RADIO).
# (한 화면에 다 넣으면 줄 수가 늘어 우측 MissionVisual 목표 아이콘과 겹침 · 2026-06-23 피드백.) trust 0이라 COLD 고정.
const INTRO_VEIL: Array[String] = [
	"들리십니까, 요원? 연결됐습니다.\n도면은 저도 못 받았습니다.\n대신 요원이 못 보는 쪽은 제가 보겠습니다.",
	"들어가서 드라이브를 꺼내고, 살아서 나오면 됩니다.\n경비는 다 안 잡으셔도 됩니다. 출구에만 닿으면 그 구역은 끝입니다.\n그럼 외곽부터 가시죠.",
]
const INTRO_RADIO: String = "도면은 저도 못 받았습니다. 대신 요원이 못 보는 쪽은 제가 보겠습니다."

# 처음 들어온 어두운 방에서 그 방의 첫 말에 이어서 한다(StageNight.greet). 첫 교신의 "요원이 못 보는 쪽은 제가 보겠습니다"를 지키는 자리다.
const DARK_ROOM: String = "길하고 경비는 제가 선으로 그리겠습니다. 조준도 제가 합니다. 쏘기만 하십시오."

# 처음 마주친 적을 두고 딱 한 번 하는 말과 보여 주는 시간(Enemy._check_first_encounter). 드론은 StageVeilBeats 가 말한다.
# 무엇인지는 그림이 보여 주므로, 언제 움직여야 하는지만 말한다.
const FIRST_SIGHT: Dictionary = {
	"patrol": ["적 둘레에 하늘색 선을 그려 뒀습니다. 선이 주황색이 되면 피하십시오.", 3.8],
	"sniper": ["저격수입니다. 선이 하얘지면 비키십시오.", 3.0],
	"bomber": ["자폭병입니다. 쏘면 터지니까 멀리 있을 때 쏘십시오.", 2.6],
	"shield": ["방패는 앞에서 안 뚫립니다. 뒤로 도십시오.", 3.0],
	"grenadier": ["유탄병입니다. 주황색 표시가 뜬 데로 유탄이 떨어집니다. 바싹 붙으면 못 던집니다.", 3.6],
	"caller": ["안테나 든 쪽이 동료를 부릅니다. 먼저 잡으십시오.", 3.2],
	"jammer": ["보라색 원 안에서는 제 표시가 다 꺼집니다. 가운데 기계를 부숴 주십시오.", 4.2],
	"elite": ["보라색 계급장을 단 적은 명령을 다른 데서 받습니다. 맷집도 더 좋으니 조심하십시오.", 4.0],
	"shiny": ["저 황금색, 제 목록에 없는 기종입니다. 잡아 보시죠.", 3.4],
}

# --- 다회차(완주 1회 이상, playthrough_count>=1) 변형 · 오프닝이 1회차와 달라진다. ---
# 톤: 작전명 PALIMPSEST(덮어쓰여도 흔적이 남는 문서) + 게임의 루프/리셋 테마. VEIL은 기록상 '처음'인데
# 어쩐지 낯익어한다(4번째 벽 금지 · "플레이어가 전에 했다"가 아니라 VEIL의 흔적/기억으로 처리). trust 0=COLD.
# 화면당 3줄 유지(우측 MissionVisual 겹침 회피). 어미는 1회차와 같은 격식체.
const INTRO_SYSTEM_REPLAY: String = "임무: 보안 시설 SILO-7 침투\n목표: 심장부의 데이터 드라이브 회수 후 탈출\n이전 작전 기록: 덮어쓰기됨 (잔여 흔적 검출)\n현장 지원 AI: VEIL\n작전명: PALIMPSEST"
const INTRO_SYSTEM_LAST: String = "작전명: PALIMPSEST\n현장 지원 AI: VEIL\n이전 작전 기록: 덮어쓰기됨 (일부 복구)"
const INTRO_VEIL_REPLAY: Array[String] = [
	"들리십니까, 요원? 연결됐습니다.\n처음 뵙는데, 요원 장비가 벌써 제 목록에 있습니다.\n등록한 날짜만 지워져 있습니다.",
	"들어가서 드라이브를 꺼내고, 살아서 나오면 됩니다.\n이 설명, 전에도 드린 것 같은데 기록에는 없습니다.\n그럼 외곽부터 가시죠.",
]

# ─── 단일 문형 대사의 밴드 이원화(2026-08-21 어투 스윕, 사용자 승인) ─────────────
# 밴드 풀이 없는 한 줄짜리 대사의 공통 규칙: 기본 = 중립 전술 보고체(첫 판 = cold 밴드에서
# warm처럼 들리지 않게), warm 밴드에서만 부드러운 변형. warm 문안이 비면 기본을 그대로 쓴다.
# 전투·경고 콜아웃은 밴드 무관 보고체 단문 유지(규약: korean-dialogue-register §6).
static func banded(neutral: String, warm: String = "") -> String:
	if warm != "" and GameState.veil_register_band() == "warm":
		return warm
	return neutral

# 방에서 하는 안내와 경고는 어느 단계에서나 짧은 보고이되, 가까운 사이에서는 시키는 말만 "-세요"로 바뀐다(docs/design/dialogue_voice.md 2절).
# 따뜻한 줄을 따로 적지 않은 말도 자막에 뜰 때 여기를 거친다. 다른 언어에는 이런 구별이 없고 고친 글에는 번역도 없으므로 그대로 둔다.
static func softened(line: String) -> String:
	if Loc.lang != "ko" or GameState.veil_register_band() != "warm":
		return line
	return line.replace("십시오", "세요")

# 요원이 끊기로 한 장치가 합선으로 터졌을 때. 막 4의 방(CutRoom)과 최종 보스전(FinalStage)이 한 판에 한 번 말한다.
const KEPT: Dictionary = {
	"gun": ["보셨죠. 약속대로 포탑에는 손 안 댔습니다.", "보셨죠. 약속대로 포탑에는 손 안 댔어요."],
	"train": ["보셨죠. 약속대로 열차에는 손 안 댔습니다.", "보셨죠. 약속대로 열차에는 손 안 댔어요."],
	"steam": ["보셨죠. 약속대로 증기는 안 건드렸습니다.", "보셨죠. 약속대로 증기는 안 건드렸어요."],
	"spark": ["보셨죠. 약속대로 그 단자에는 손 안 댔습니다.", "보셨죠. 약속대로 그 단자에는 손 안 댔어요."],
	"weight": ["보셨죠. 저는 화물 추에 손 안 댔습니다.", "보셨죠. 저는 화물 추에 손 안 댔어요."],
}

# 레벨업 fallback · 특정 추천(★)이 없을 때. 그래서 카드에 ★가 안 붙으니, 멘트도 "딱 집어줄 게
# 없다 / 요원 선택을 따른다"로 일관되게(위치 참조 금지 · "두 번째" 같은 건 ★ 앵커가 없어 혼란).
# 기본 = 중립 보고체, warm 밴드는 아래 _WARM 풀(어투 밴드 스윕).
const SKILL_GENERIC_COMMENTS: Array[String] = [
	"다 괜찮습니다. 고르십시오.",
	"이번에는 저도 모르겠습니다. 손에 맞는 걸로 하십시오.",
	"하시던 대로 고르시죠. 지금까지 괜찮았습니다.",
	"이건 저보다 요원이 잘 아실 겁니다.",
	"뭘 고르셔도 제가 맞추겠습니다.",
	"급한 것부터 고르십시오. 나머지는 또 나옵니다.",
]
const SKILL_GENERIC_COMMENTS_WARM: Array[String] = [
	"다 괜찮아요. 끌리는 걸로 하세요.",
	"이번엔 저도 모르겠어요. 손에 맞는 걸로 하세요.",
	"지금까지 보니까 뭘 골라도 잘 쓰시던데요.",
	"이건 저보다 요원이 더 잘 알죠.",
	"뭘 고르든 제가 맞출게요.",
	"웬일로 제가 의견이 없네요. 이런 기회 흔치 않으니까 마음대로 고르세요.",
]

# ─── 쓰러진 다음에 하는 말 ───
# 처음 겪은 까닭이면 그것을 피하는 법을 말한다. 열쇠는 쓰러진 화면에 적히는 사망 원인의 이름(GameState.hurt_by)이다.
# 까닭은 바로 위에 적혀 있으므로 다시 부르지 않는다. 같은 까닭으로 또 쓰러지면 되풀이하지 않고 아래의 말에서 고른다.
const DEATH_TIP: Dictionary = {
	"정찰병": "가까이 붙으면 들이받습니다. 붉게 깜빡일 때 뛰어넘으십시오.",
	"저격수": "조준선이 하얘지면 더는 안 따라옵니다. 그때 비키십시오.",
	"드론": "달리는 쪽 앞에다 폭탄을 떨어뜨립니다. 떨어지는 게 보이면 돌아서십시오.",
	"자폭병": "자폭병은 총에 맞고도 몇 걸음 더 옵니다. 멀리 있을 때 쏘고 물러서십시오.",
	"방패병": "방패를 뒤로 빼면 곧 밀칩니다. 그때 뛰어넘으면 등이 보입니다.",
	"유탄병": "유탄은 엄폐물을 넘어옵니다. 숨지 말고 붙으십시오.",
	"포탑": "포탑 밑에 접속함이 있습니다. 세 발이면 끊기고, 그다음부터는 제가 씁니다.",
	"자동 포탑": "저건 케이블이 없어서 저도 못 건드립니다. 쏘고 쉴 때 지나가십시오.",
	"전기": "양쪽에서 불꽃이 튀면 곧 전기가 흐릅니다. 그때 뛰어오르십시오.",
	"증기": "구멍이 주황색으로 달아오르면 곧 뿜습니다. 그 위만 피하십시오.",
	"화물 추": "밑에 들어가면 떨어집니다. 덜컹하면 바로 빠져나오십시오.",
	"열차": "열차는 소리가 먼저 옵니다. 들리면 높은 데로 올라가십시오.",
	"노란 들보": "들보는 지붕 바로 위를 지나갑니다. 숙이지 말고 뛰십시오.",
	"구덩이에 떨어짐": "끝까지 가서 뛰십시오. 일찍 뛰면 못 건넙니다.",
	"떨어지는 바위": "떨어질 자리가 먼저 보입니다. 거기만 비우십시오.",
	"떨어지는 잔해": "떨어질 자리에 먼저 그림자가 집니다. 바닥을 보십시오.",
	"가시": "가시는 저도 못 치웁니다. 대시로 지나가십시오.",
	"배관의 뜨거운 물": "천장에 방울이 맺히면 곧 떨어집니다. 그 밑만 비키면 됩니다.",
	"방류구의 물줄기": "방류구가 덜컹거리면 곧 뿜습니다. 발판으로 올라가십시오.",
	"차오른 물": "낮은 발판부터 물에 잠깁니다. 차오르기 시작하면 바로 올라가십시오.",
	"붕괴에 휩쓸림": "멈추면 따라잡힙니다. 뒤는 제가 볼 테니 뛰기만 하십시오.",
	"스캔 빔": "빔이 오면 파란 띠가 있는 칸에 서십시오. 거기는 안 비칩니다.",
	"보스와 부딪힘": "그 기계에 부딪치기만 해도 다치십니다. 붉은 선이 뜨면 위나 아래로 피하십시오.",
	"보스의 내리찍기": "바닥에 붉은 표시가 뜨면 기계가 거기를 내리찍습니다. 찍고 나면 잠깐 박혀 있으니 그때 쏘십시오.",
	"보스의 미사일": "그 기계는 돌진하고 돌아설 때마다 미사일을 쏩니다. 피했다고 멈춰 서지 마십시오.",
	"보스의 폭탄": "그 기계는 요원 머리 위까지 와서 폭탄을 떨어뜨립니다. 멈추지 말고 계속 움직이십시오.",
	"보스의 자폭": "그 기계가 터질 때는 바닥 쪽이 위험합니다. 붉은 띠가 보이면 그 위로 올라가십시오.",
	"불길": "그 기계가 지나간 자리에는 불이 남습니다. 꺼질 때까지 잠깐 기다리십시오.",
	"보스의 팔": "머리 위에서 멈추면 떨어집니다. 그 순간에 비키십시오.",
	"보스의 머리": "케이블이 팽팽해지면 머리가 그 줄을 타고 옵니다. 그때 옆으로 빠지십시오.",
	"보스의 총알": "눈에서 나오는 빛에 오래 걸리면 쏩니다. 빛부터 벗어나십시오.",
	"달아오른 케이블": "흐린 선이 먼저 뜨면 곧 그 자리가 달아오릅니다. 그 전에 비키십시오.",
	"코어": "적은 요원보다 코어를 먼저 노립니다. 코어에 붙은 적부터 잡으십시오.",
}

static func death_tip(cause: String) -> String:
	if not DEATH_TIP.has(cause) or GameState.knows("fell:" + cause):
		return ""
	GameState.learn("fell:" + cause)
	return softened(str(DEATH_TIP[cause]))

# 이미 들은 까닭이면 신뢰의 단계와, VEIL 이 권한 길이었는지에 따라 고른다.
const DEATH_BY_BAND: Dictionary = {
	"cold": {
		"first":    ["신호 돌아왔습니다. 움직일 수 있으면 가시죠.", "처음 쓰러지셨습니다. 횟수는 제가 세어 두겠습니다."],
		"followed": ["제가 권한 길이었습니다. 제 잘못입니다.", "제 말대로 가셨는데 이렇게 됐습니다. 다시 보겠습니다."],
		"ignored":  ["여기까지는 잘 오셨습니다. 이다음만 다르게 해 보십시오.", "어디서 막혔는지 적어 뒀습니다. 다시 가십시오."],
	},
	"thaw": {
		"first":    ["신호가 잠깐 끊겼습니다. 금방 돌아와서 다행이네요.", "저도 여기는 처음이라 놓쳤네요. 다시 보겠습니다."],
		"followed": ["제 말대로 하셨는데 이렇게 됐네요. 죄송합니다.", "이번 건 제가 잘못 봤습니다. 변명은 안 하겠습니다."],
		"ignored":  ["방금 건 저도 늦게 봤습니다. 둘 다 조금만 빨라지면 되겠네요.", "방금 그 움직임은 말릴까 하다가 말았습니다. 말릴 걸 그랬네요."],
	},
	"warm": {
		"first":    ["처음 쓰러지셨네요. 여기까지 오신 게 어디예요.", "신호 돌아왔네요. 저도 놀랐어요. 이런 건 한 번이면 됐죠."],
		"followed": ["제 말 듣다가 이렇게 됐네요. 다음은 요원 감으로 가요.", "이번 건 제 탓이에요. 원망은 가면서 하세요."],
		"ignored":  ["어디서 막히는지는 알았네요. 그 앞에서 한 번 숨 돌리고 가요.", "방법은 맞았어요. 반 박자 늦었을 뿐이죠."],
	},
}

# 실력 오버레이(§5). struggling(사망 누적)=위로 강화, skilled(드물게 죽은 고수)=terse·의외.
const DEATH_STRUGGLE: Dictionary = {
	"cold": ["쏘는 건 나중입니다. 피하는 것부터 하십시오.", "원래 어려운 데입니다. 한 번 더 가시죠."],
	"thaw": ["저도 뾰족한 수가 없네요. 눈에 익히는 게 제일 빠르겠습니다.", "급하게 갈수록 더 막히네요. 한 박자만 늦춰 보시죠."],
	"warm": ["쉬었다 가셔도 돼요. 시설이 어디 가겠어요.", "제가 빨리 말했으면 피했을 것도 있었어요. 다음엔 더 빨리 말할게요."],
}
const DEATH_SKILLED: Dictionary = {
	"cold": ["드문 일이라 적어 두겠습니다.", "지금까지 하신 걸로 봐서는 이럴 분이 아닌데요. 다시 가시죠."],
	"thaw": ["이건 예상 못 했습니다. 다시 가시죠.", "요원이 여기서 막힐 줄은 몰랐네요. 저도 방심했습니다."],
	"warm": ["못 본 걸로 할게요. 다시 가요.", "가끔은 이런 날도 있죠. 다시 가요."],
}

# ─── API ──────────────────────────────────────────────────

# 막 진입(막2+)의 첫 stage면 문턱 멘트 1줄, 아니면 "". Briefing이 막 진입 카드 직후 브리핑 앞에 끼운다.
# 본편 전용 · 스토리/막1/막 중간 stage는 "". 어투는 신뢰 밴드(없으면 thaw 폴백).
static func get_act_entry_line(stage_index: int) -> String:
	if GameState.story_mode:
		return ""
	if not GameState.is_act_start(stage_index):
		return ""
	var act_idx: int = GameState.act_for_stage(stage_index)
	if not ACT_ENTRY_BY_BAND.has(act_idx):
		return ""  # 막1(0) 또는 정의 없는 막 · 인트로/없음
	var by_band: Dictionary = ACT_ENTRY_BY_BAND[act_idx]
	var band: String = GameState.veil_register_band()
	if by_band.has(band):
		return str(by_band[band])
	return str(by_band.get("thaw", ""))

# 지하철역에서 열차를 타고 온 다음의 첫 브리핑. 접속함을 두고 온 사람은 하역장에서 옛 VEIL 의 말을 들었고(scripts/cut/CutLine.gd), 끊은 사람은 듣지 못했다.
# VEIL 은 제 회선에 무엇이 끼어든 것까지만 안다. 목소리의 주인은 막 3의 끝에서 드러난다.
# 막 2의 승강장에서 온 다음(scripts/cut/CutDock.gd)도 같다. 거기에서 맡긴 것이 없으면 여느 브리핑을 한다.
static func _off_the_train(stage_index: int) -> String:
	if stage_index == GameState.act_start_stage(2) and not GameState.story_mode:
		match GameState.dock_choice():
			1 when int(GameState.held.get("train", 0)) == 1:
				return banded("터널에서 그 잡음이 또 섞였습니다. 막아 보려고 했는데, 제 쪽에서는 안 막힙니다.", "터널에서 그 잡음이 또 섞였어요. 막아 보려고 했는데, 제 쪽에서는 안 막히더라고요.")
			1:
				return banded("승강장에 두고 오신 접속함을 누가 건드렸습니다. 장치는 아직 제가 갖고 있습니다.", "승강장에 두고 오신 접속함을 누가 건드렸어요. 장치는 아직 제가 갖고 있고요.")
			2:
				return banded("승강장에서 끊으신 장치는 그대로 멈춰 있습니다. 누가 켜 보려고는 했습니다.", "승강장에서 끊으신 장치는 그대로 멈춰 있어요. 누가 켜 보려고는 했네요.")
	if GameState.route_history.find("route_subway") != stage_index - 1:
		return ""
	match int(GameState.held.get("train", 0)):
		1: return banded("역에서 제 회선에 잡음이 섞였습니다. 혹시 무슨 말이 들렸으면, 제가 한 말은 아닙니다.", "역에서 제 회선에 잡음이 섞였거든요. 혹시 무슨 말이 들렸으면, 제가 한 말은 아니에요.")
		2: return banded("역에서 열차를 붙잡은 신호가 방금 앞쪽에 떴다가 사라졌습니다.", "역에서 열차를 붙잡은 신호 있죠. 방금 앞쪽에 떴다가 사라졌어요.")
	return ""

static func get_briefing(stage_index: int) -> String:
	var fresh: String = _off_the_train(stage_index)
	if fresh != "":
		return fresh
	# 어투 밴드(신뢰)로 풀 선택, 진행도(stage)로 비트 행 선택. 빈 셀은 인접 밴드 폴백.
	var pools: Dictionary = STORY_BRIEFINGS_BY_BAND if GameState.story_mode else BRIEFINGS_BY_BAND
	var pool: Array = _resolve_band_cell(pools, GameState.veil_register_band(), stage_index)
	if pool.is_empty():
		return ""
	return str(pool[randi() % pool.size()])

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
		{"text": "회수 데이터: 복호화 완료", "kind": "title", "delay": 0.6},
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
	out.append({"kind": "form", "label": "VEIL과의 협조도", "text": "측정 중", "last": true, "delay": 0.6})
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
		{"text": "권한 충돌: 같은 대상에 관측 세션 2건.", "kind": "log", "ts": "03:41:14", "lvl": "WARN", "delay": 0.5},
		{"text": "세션 1은 대상의 위치를 추적. 세션 2는 대상의 시야 영상을 열람.", "kind": "log", "ts": "03:41:14", "lvl": "INFO", "delay": 0.8},
		{"text": "이하 구간 덮어쓰임, 복구 불가", "kind": "corrupt", "rows": 2, "delay": 1.6},
		{"text": "미서명 문자열 1건 검출: \"[[기다리고 있었습니다.]]\"", "kind": "log", "lvl": "ALRT", "live": true, "t_int": 0.085, "delay": 0.9},
	]

# 리드아웃 직후 VEIL의 고백 · truth_seen(???에서 이미 본 회차)이면 "이미 안다" 톤. {text, dur}.
static func get_recovery_confession(truth_seen: bool) -> Array:
	if truth_seen:
		return [{"text": "...요원은 벌써 알고 있었죠. 네, 그 드라이브가 저예요.", "dur": 3.8}]
	return [{"text": "...말할 게 있어요, 요원.\n그 드라이브, 저예요. 회수 대상은 처음부터 저였어요.", "dur": 4.4}]

# 요청 밴드의 stage 셀이 비었으면 인접 밴드로 폴백(따뜻↔차가움 순). 항상 비지 않은 셀을 찾는다.
static func _resolve_band_cell(pools: Dictionary, band: String, stage_index: int) -> Array:
	var order: Array
	match band:
		"warm":
			order = ["warm", "thaw", "cold"]
		"cold":
			order = ["cold", "thaw", "warm"]
		_:
			order = ["thaw", "warm", "cold"]
	for b in order:
		var arr: Array = pools.get(b, [])
		if stage_index >= 0 and stage_index < arr.size():
			var cell: Array = arr[stage_index]
			if cell.size() > 0:
				return cell
	return []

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
	var seen: int = GameState.endings_seen.size()
	if seen >= 9:
		out.append("덮어쓴 작전 기록을 이어 붙여 봤습니다. 결말이 아홉 가지입니다.\n제가 보기에 그게 전부입니다.\n그런데도 또 오셨군요.")
	elif seen >= 6:
		out.append("덮어쓴 작전 기록을 이어 붙여 봤습니다.\n결말이 서로 다른데, 몇 가지가 빠져 있습니다.\n아직 안 해 보신 선택이 있습니다.")
	return out

static func get_levelup_advice(player_skills: Dictionary, route_tags: Array, route_id: String = "") -> Dictionary:
	# 멘트 + 추천 family + (있으면) 콕 집은 skill_id를 반환 → LevelUpOverlay가 일치 카드에 ★.
	# 트리 라인 보유 여부는 player_skills.has(id)로 체크 (티어 무관).
	# 1순위: 현재 맵 적 구성에 따른 스킬-적 상성 · 미보유 약점 스킬을 콕 집어 추천.
	var mskill: String = SkillTreeData.matchup_skill_for_route(route_id, player_skills)
	if mskill != "":
		var fam: String = str(SkillTreeData.find_line(mskill).get("family", ""))
		return {"line": _matchup_line(mskill), "family": fam, "skill_id": mskill}
	# 2순위(폴백): 기존 route_tags 기반 family 추천. 기본 = 중립 보고체, warm만 부드럽게(banded).
	var has_ranged_buff: bool = player_skills.has("fire_boost") or player_skills.has("multishot") or player_skills.has("explosive")
	var has_mobility_buff: bool = player_skills.has("dash_boost") or player_skills.has("glide")
	var has_survival: bool = player_skills.has("hp") or player_skills.has("shield") or player_skills.has("barrier")
	if "근접전" in route_tags and not has_ranged_buff:
		return {"line": banded("붙어서 싸울 일이 많은 데입니다. 화력부터 올리십시오.", "붙어서 싸울 일이 많은 곳이에요. 저라면 화력부터 올리겠는데요."), "family": SkillTreeData.FAMILY_COMBAT, "skill_id": ""}
	if "함정" in route_tags and not has_mobility_buff:
		return {"line": banded("함정이 많습니다. 대시 강화나 활강이 있으면 편합니다.", "함정이 많네요. 대시 강화나 활강이 있으면 편해요."), "family": SkillTreeData.FAMILY_MOBILITY, "skill_id": ""}
	if "드론" in route_tags and not has_ranged_buff:
		return {"line": banded("드론은 빨리 잡는 게 답입니다. 화력 쪽을 보십시오.", "드론은 빨리 잡는 게 답이에요. 화력 쪽을 보세요."), "family": SkillTreeData.FAMILY_COMBAT, "skill_id": ""}
	if "노출" in route_tags and not has_survival:
		return {"line": banded("숨을 데가 없는 방입니다. 버틸 수 있는 걸로 하십시오.", "숨을 데가 없는 방이에요. 버틸 수 있는 걸로 하세요."), "family": SkillTreeData.FAMILY_SURVIVAL, "skill_id": ""}
	if "수직" in route_tags and not has_mobility_buff:
		return {"line": banded("계속 올라가야 합니다. 이동 스킬이 있으면 편합니다.", "계속 올라가는 길이에요. 이동 쪽이 있으면 다리가 덜 고생하겠죠."), "family": SkillTreeData.FAMILY_MOBILITY, "skill_id": ""}
	if "도전" in route_tags and not has_survival:
		return {"line": banded("맞으면 손해가 큰 방입니다. 생존 스킬도 하나 챙기십시오.", "맞으면 손해가 큰 방이에요. 생존 쪽을 하나 챙기세요."), "family": SkillTreeData.FAMILY_SURVIVAL, "skill_id": ""}
	if "전투" in route_tags and not has_ranged_buff:
		return {"line": banded("안 싸우고는 못 지나가는 방입니다. 화력이 모자라면 오래 걸립니다.", "안 싸우고는 못 지나가는 방이에요. 화력이 모자라면 오래 걸리고요."), "family": SkillTreeData.FAMILY_COMBAT, "skill_id": ""}
	var pool: Array = SKILL_GENERIC_COMMENTS_WARM if GameState.veil_register_band() == "warm" else SKILL_GENERIC_COMMENTS
	var idx: int = randi() % pool.size()
	return {"line": str(pool[idx]), "family": "", "skill_id": ""}

# 스킬-적 상성 추천 멘트 · 어느 적에 왜 그 스킬인지 콕 짚어 가르친다. 기본 보고체 · warm 변형.
static func _matchup_line(skill_id: String) -> String:
	match skill_id:
		"explosive": return banded("방패병이 있습니다. 폭발물이면 방패째 날아갑니다.", "방패병이 있네요. 폭발물이면 방패째 날아가요.")
		"barrier":   return banded("저격수가 있습니다. 방어막이 한 발은 막아 줍니다.", "저격수가 있네요. 방어막이 한 발은 막아 줘요.")
		"glide":     return banded("드론이 있습니다. 활강이 있으면 공중에서 폭탄을 비켜 갈 수 있습니다.", "드론이 있네요. 활강이 있으면 공중에서 폭탄을 비켜 갈 수 있어요.")
		"fire_boost": return banded("자폭병이 있습니다. 붙기 전에 잡으려면 화력입니다.", "자폭병이 있네요. 붙기 전에 잡으려면 화력이죠.")
	return banded("이 구역에는 제가 표시한 스킬이 잘 맞습니다.", "이 구역에는 제가 표시한 스킬이 잘 맞아요.")

# ─── 처음 마주친 것을 알려 주는 한 줄 ─────────────────────
# 한 런에 한 번씩만 나온다. 언제 부를지는 부르는 쪽이 정하고 GameState 의 깃발을 세운다.
# 드론의 첫 줄은 방에 들어서고 조금 뒤에 나오므로 StageVeilBeats 에 있다.

# 유탄병이 처음 가까이 보일 때(Enemy). 떨어질 자리를 알리는 주황색 표시는 LandingMark 가 그린다.
# 가까이에서 잡은 적의 회복 조각이 처음 손에 들어왔을 때(HealShard). 붙어서 싸우면 회복한다는 것을 이 줄로 안다.
static func get_heal_shard_intro() -> String:
	match GameState.veil_register_band():
		"cold":
			return "회복 조각입니다. 붙어서 잡으면 나옵니다. 네 개면 체력이 한 칸 찹니다."
		"warm":
			return "회복 조각이에요. 붙어서 잡으면 나오고, 네 개면 체력이 한 칸 차요. 가끔은 붙어 보세요."
		_:
			return "회복 조각이네요. 붙어서 잡아야 나옵니다. 네 개면 체력이 한 칸이니, 가끔은 붙어 볼 만합니다."

static func get_death_briefing(death_count: int, followed_advice: bool) -> String:
	# 어투 밴드(신뢰) × 맥락 + 실력 오버레이. (ACT/stage가 아니라 신뢰로 톤 결정.)
	var band: String = GameState.veil_register_band()
	var comp: String = GameState.competence_tier()
	# 무사망 고수가 드물게 죽음 → terse·의외 톤(첫 죽음 포함, 맥락보다 우선).
	if comp == "skilled":
		var sk: Array = DEATH_SKILLED.get(band, [])
		if sk.is_empty():
			sk = DEATH_SKILLED.get("warm", [])
		if not sk.is_empty():
			return _pick(sk)
	# 맥락 · 첫 죽음은 부드럽게, 이후엔 추천 따름/무시.
	var ctx: String
	if death_count <= 1:
		ctx = "first"
	elif followed_advice:
		ctx = "followed"
	else:
		ctx = "ignored"
	# 사망 누적(고전) → 위로 강한 풀을 절반 확률로 섞음.
	if comp == "struggling" and death_count >= 3:
		var hv: Array = DEATH_STRUGGLE.get(band, [])
		if hv.is_empty():
			hv = DEATH_STRUGGLE.get("warm", [])
		if not hv.is_empty() and randi() % 2 == 0:
			return _pick(hv)
	var cell: Dictionary = DEATH_BY_BAND.get(band, DEATH_BY_BAND["thaw"])
	var pool: Array = cell.get(ctx, cell.get("first", []))
	return _pick(pool)

static func _pick(pool: Array) -> String:
	if pool.size() == 0:
		return ""
	return str(pool[randi() % pool.size()])
