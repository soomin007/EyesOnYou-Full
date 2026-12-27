class_name RouteData
extends RefCounted

# 경로 36개. Dead Cells 처럼 스테이지마다 고를 수 있는 후보가 다르다. 방은 경로마다 하나에서 여럿이고 scripts/maps/ 에 있다.
#   min_stage / max_stage : 등장 가능 stage 범위 (양 끝 포함)
#   available_stages       : 명시적 리스트 (있으면 우선, 없으면 min/max 사용)
#   guaranteed_in_stages   : 해당 stage 풀 빌드 시 항상 포함되는 맵 (셔플 전 fix-slot). 맨 앞이라 지도가 열릴 때 골라져 있다.
#                            앞 방과 높이가 맞지 않으면(옥상 다음의 지하) 빠진다
#   hidden                 : VEIL 추천 대상에서 제외 (??? 전용)
#
# ─── 어투 밴드 스윕(2026-08-21 사용자 승인) ───
#   veil_comment / entry_comment 기본 문안 = **중립 전술 보고체**(첫 판 = cold 밴드에서
#   warm처럼 들리지 않게). warm 밴드에서만 부드러운 변형을 쓰며, 그 문안은
#   veil_comment_warm / entry_comment_warm 키에 둔다(없으면 기본 폴백 · VeilDialogue.banded 참고).
#   warm 키는 warm 도달이 가능한 맵(스테이지 4+ 등장)에만 · 막1 전용 맵은 구조적으로 불가(trust 적립 속도).
#
# ─── 막 정체성 계약 (단일 소스 = docs/design/act_identity.md) · 새 맵 추가 시 지킬 것 ───
#   막1(침투, s0~2) 팔레트 = 사람 경비(patrol/방패병/저격)와, 옛 VEIL 이 케이블로 조종하는 포탑과 열차와 등. 드론과 자폭병과 증기는 막2+ 전용.
#     → 막2 진입의 "기계가 깨어난다" 문턱(첫 드론 반응, B-4)이 성립하려면 막1엔 스스로 움직이는 기계가 없어야 한다.
#     (막1 맵 9종 모두 drone/bomber 없음. 막1 맵에 drone/bomber 넣지 말 것.)
#   막1의 세 자리(docs/design/act1_spine.md, 2026-12-26) = s0 포탑을 처음 만나는 외곽 진입로나 외벽 옥상 / s1 곁길 여섯 가운데 셋 /
#     s2 폐쇄 지하철 하나. 지하철의 끝에서 장치를 맡기거나 끊고, 그 열차로 시설에 들어간다. 그래서 새 막1 맵은 s1 에만 놓는다.
#   막2(잠입, s3~5) 팔레트 = **기계·함정 도입**(드론/자폭병/증기/포탑/레이저). 위협의 장치화 = 막2 정체성.
#     램프 = s3 도입(risk2, 기계 입문) / s4 전개(ward ??? 복선 보장) / s5 고조(risk3 substation·relay + blackout
#     도전 보장). risk3 맵은 막2 첫 stage(s3) 금지 · 문턱 직후 스파이크 방지.
#   ── 5막 재구조화(2026-07-07) ── 내부 스테이지(0-based):
#   막3(핵심부, s6~8) = s6~7 전투 풀(datacenter/server_hall/control_corridor + ??? 보장, min6 max7) /
#     s8 lab SENTINEL 페이크 보스(단일·배타). §7 reveal은 여기서. 처리선택 없이 막4로 계속.
#   막4(추적, s9~11) = 기존 막2 기믹 맵 B그룹(추격·아레나·엄폐·리듬, min9 max12) · 후반 난이도 램프.
#   막5(대면, s12~14) = s12 전투(B그룹) / s13 route_core_recovery 회수+처리선택(§8 이주, 단일·배타 ·
#     다음 A4에 라이벌 최종 보스가 여기 얹힘) / s14 escape 탈출(단일·배타·마지막). 시야붕괴 onset=막5(is_late_act).
#     라이벌 VEIL: 재머·거짓 렌더 3타입(위장 적/함정/시선 거짓)이 막3 전투 풀에, reveal이 s8 lab에.

const ALL_ROUTES: Array = [
	{
		"id": "route_back_alley",
		"name": "외곽 진입로",
		"elev": "ground",
		"description": "SILO-7 외벽을 따라 난 정비 통로. 경비망 사각이라 침투 시작점으로 쓴다.",
		"risk": 1,
		"reward_type": "recon",
		"device": "gun",
		"hidden": false,
		"min_stage": 0, "max_stage": 0,
		# 첫 지도는 스토리 모드처럼 늘 이 길이 골라진 채로 열린다. 섞어 두었을 때는 읽지 않고 확인을 누른 사람의
		# 절반이 첫 싸움을 저격수가 있는 옥상에서 했다.
		"guaranteed_in_stages": [0],
		"tags": ["우회", "어두운_환경"],
		"veil_comment": "길이 하나라 헤맬 일이 없습니다. 경비가 등을 보이면 그때 다가가십시오.",
		"entry_comment": "벽을 따라 오른쪽으로 가십시오. 출구는 통로 끝에 있습니다.",
		"entry_comment_replay": "벽을 따라 오른쪽으로 가십시오. 도면도 없는데 그냥 알고 있었습니다. 이유는 확인해 보겠습니다.",
	},
	{
		"id": "route_rooftops",
		"name": "외벽 옥상",
		"elev": "high",
		"description": "통신 안테나와 환풍기가 모인 외벽 옥상. 난간 없는 정비 발판을 타고 올라간다.",
		"risk": 2,
		"reward_type": "xp",
		"device": "gun",
		"hidden": false,
		"min_stage": 0, "max_stage": 0,
		"tags": ["원거리", "노출", "이동"],
		"veil_comment": "바람이 세고 숨을 데가 적습니다. 저격수도 자리를 잡고 있습니다.",
		"entry_comment": "출구는 옥상입니다. 위로만 가면 되니 길 걱정은 없습니다.",
	},
	{
		"id": "route_sewers",
		"name": "옛 배수로",
		"elev": "under",
		"description": "시설이 들어서기 전부터 있던 도시 배수로. 입구 쪽은 불이 꺼져 있고, 안쪽에는 지금도 물이 흐른다.",
		"risk": 2,
		"reward_type": "xp",
		"device": "gun",
		"hidden": false,
		# 옥상 다음에는 높이가 맞지 않아 나오지 않는다(_elev_jump).
		"min_stage": 1, "max_stage": 1,
		"tags": ["근접전", "어두운_환경", "함정", "전투"],
		"veil_comment": "입구 쪽은 어두워서 경비도 멀리 보지 못합니다. 더 내려가면 물이 찼다 빠졌다 합니다.",
		"veil_comment_warm": "입구 쪽은 어두워서 경비도 멀리 보지 못해요. 더 내려가면 물이 찼다 빠졌다 합니다.",
		"entry_comment": "옛 배수로입니다. 천장에서 들어오는 빛은 총으로 끌 수 없습니다.",
		"entry_comment_warm": "옛 배수로예요. 천장에서 들어오는 빛은 총으로 끌 수 없습니다.",
	},
	{
		"id": "route_subway",
		"name": "폐쇄 지하철",
		"elev": "under",
		"description": "SILO-7을 지으면서 묻어 버린 지하철역. 객차 두 대가 불을 켠 채 그대로 서 있다.",
		"risk": 2,
		"reward_type": "xp",
		"device": "train",
		"hidden": false,
		# 막 1 의 마지막. 누구나 지나간다. 여기에서 맡기거나 끊은 장치가 판에 남고(GameState.held), 뺏은 열차로 시설에 들어간다.
		"min_stage": 2, "max_stage": 2,
		"tags": ["근접전", "함정", "전투"],
		"veil_comment": "역은 닫혔는데 열차는 아직 다닙니다. 선로가 시설 안까지 이어져 있습니다.",
		"veil_comment_warm": "역은 닫혔는데 열차는 아직 다녀요. 선로가 시설 안까지 이어져 있어요.",
		# 옥상이나 탑에서 온 사람에게는 어떻게 땅 밑에 왔는지부터 말한다(entry_comment_high). 열차의 규칙은 선로에서 그때그때 거든다(CutLine).
		"entry_comment": "문 닫은 지하철역입니다. 오른쪽 끝의 문으로 나가면 선로가 나옵니다.",
		"entry_comment_warm": "문 닫은 지하철역이에요. 오른쪽 끝의 문으로 나가면 선로가 나와요.",
		"entry_comment_high": "승강기가 지하철역까지 이어져 있었습니다. 오른쪽 끝의 문으로 나가면 선로가 나옵니다.",
		"entry_comment_high_warm": "승강기가 지하철역까지 이어져 있었네요. 오른쪽 끝의 문으로 나가면 선로가 나와요.",
	},
	{
		"id": "route_cooling",
		"name": "냉각 시설",
		"description": "서버 열을 빼내는 냉각 설비. 배관 곳곳에서 증기가 샌다.",
		"risk": 2,
		"reward_type": "xp",
		"device": "steam",
		"hidden": false,
		# 드론 첫 등장 · 막2(잠입) 전반.
		"min_stage": 3, "max_stage": 5,
		"tags": ["전투", "드론", "함정"],
		"veil_comment": "바닥에서 증기가 솟고, 위에는 드론이 떠 있습니다. 위아래를 번갈아 보셔야 합니다.",
		"veil_comment_warm": "바닥에서는 증기, 위에서는 드론이에요. 좀 바쁘시겠네요.",
		"entry_comment": "서버를 식히는 곳입니다. 저를 돌리는 장비도 어딘가에서 이렇게 식히고 있을 겁니다.",
		"entry_comment_warm": "서버를 식히는 곳이에요. 저도 이런 데서 돌아가고 있을 텐데, 생각보다 시끄럽네요.",
		"entry_comment_replay": "서버를 식히는 곳입니다. 저를 돌리는 장비도 이런 데 있을 겁니다. 이 말을 전에도 한 것 같은데, 기록에는 없습니다.",
	},
	{
		"id": "route_watchtower",
		"name": "감시탑",
		"elev": "high",
		"description": "외곽을 내려다보는 높은 탑. 탐조등이 돌고, 저격수가 층마다 자리를 잡고 있다.",
		"risk": 3,
		"reward_type": "recon",
		"device": "beam",
		"hidden": false,
		# 막 1 의 곁길 가운데 가장 어렵다. 위험 셋이라고 적혀 있고, 곁에는 늘 쉬운 길이 둘 있다.
		"min_stage": 1, "max_stage": 1,
		"tags": ["원거리", "전투", "노출"],
		"veil_comment": "저격수가 많습니다. 조준선이 보이면 쏘기 전에 움직이십시오.",
		"entry_comment": "꼭대기 관제실이 출구입니다. 위로 갈수록 저격수 눈에 잘 띕니다.",
	},
	{
		"id": "route_ward",
		"name": "격리 병동",
		"description": "오래 봉인되어 불이 꺼진 격리 구역. 무엇을 가뒀는지 기록이 지워졌다.",
		"risk": 2,
		"reward_type": "recon",
		"device": "spark",
		"hidden": false,
		"min_stage": 3, "max_stage": 5,
		# 격리 병동은 ??? 맵 복선 트리거 · 막2 풀에 보장(guaranteed).
		"guaranteed_in_stages": [4, 5],
		"tags": ["우회", "어두운_환경", "은폐"],
		# 막 2 의 어두운 방(docs/design/dark_rooms.md). 자폭병이 소리를 쫓는다는 것까지만 알려 주고, 그것을 쓸 수 있다는 것은 방에서 겪게 한다.
		"veil_comment": "자폭병들이 총소리를 듣고 달려옵니다. 쏠 자리를 잘 고르십시오.",
		"veil_comment_warm": "자폭병들이 총소리를 듣고 달려와요. 쏠 자리를 잘 고르세요.",
		"entry_comment": "유리관 침상이 전부 비어 있습니다. 누가 누워 있었는지는 기록에 없습니다.",
		"entry_comment_warm": "유리관 침상이 전부 비어 있어요. 누가 누워 있었는지는 기록에 없네요.",
	},
	{
		"id": "route_datacenter",
		"name": "데이터 센터",
		"description": "핵심부 앞의 원형 서버 홀. 시설의 데이터가 전부 여기를 지난다.",
		"risk": 3,
		"reward_type": "xp",
		"hidden": false,
		# 막3 진입 전투(핵심부 직전, 시야붕괴 실연). server_hall·control_corridor·??? 와 함께 막3 전투 풀(s6-7).
		"min_stage": 6, "max_stage": 7,
		"device": "weight",
		"tags": ["전투", "드론", "원거리"],
		"veil_comment": "경비를 전부 정리해야 문이 열리는 방입니다. 드론과 저격수는 위쪽에 있습니다.",
		"veil_comment_warm": "경비를 전부 정리해야 문이 열리는 방이에요. 드론하고 저격수는 위쪽에 있고요.",
		"entry_comment": "나갈 길이 막혔습니다. 경비가 들어오는 두 문 위에 접속함이 하나씩 있습니다.",
		"entry_comment_warm": "나갈 길이 막혔어요. 경비가 들어오는 두 문 위에 접속함이 하나씩 있네요.",
	},
	{
		"id": "route_escape",
		"name": "비상 탈출로",
		"description": "핵심부를 돌아 나가는 비상 갱도.",
		"risk": 1,
		"reward_type": "",
		"hidden": false,
		# 막5 종착(s15=내부14). 본편은 처리별 탈출 4종(아래)이 대체 · 이 원형은 **스토리 모드 전용**
		# (STORY_SCHEDULE이 직접 참조). story_only는 본편 풀에서 제외 플래그(replay_support_plan §3.2).
		"min_stage": 14, "max_stage": 14,
		"available_stages": [14],
		"story_only": true,
		"tags": ["우회", "은폐"],
		"veil_comment": "나가는 길입니다. 경비는 거의 없습니다.",
		"veil_comment_warm": "나가는 길이에요. 경비는 거의 없네요.",
		"entry_comment": "벽에 적힌 숫자가 출구까지 남은 거리입니다. 줄어드는 쪽으로 가십시오.",
		"entry_comment_warm": "벽에 적힌 숫자가 출구까지 남은 거리예요. 줄어드는 쪽으로 가세요.",
		"entry_comment_replay": "벽에 적힌 숫자가 출구까지 남은 거리입니다. 처음 보는 길인데, 그 숫자가 제 기록에 벌써 적혀 있습니다.",
	},
	# ─── 처리별 탈출 4종(replay_support_plan §3.2, Dishonored 최종 미션 문법) ───
	# s13 처리 선택이 s14의 룰을 바꾼다. 전부 s14 배타 + disposal 키 = 그 처리를 골랐을 때만 풀 진입.
	# 정체성 = "시설과 라이벌이 그 처리에 어떻게 반응하는가"(드라이브 = 라이벌의 탈출 티켓).
	{
		"id": "route_escape_extract",
		"name": "봉쇄 게이트",
		"description": "봉쇄 셔터 다섯 개가 이어지는 통로. 챙긴 드라이브가 계속 신호를 낸다.",
		"risk": 3, "reward_type": "",
		"hidden": false,
		"min_stage": 14, "max_stage": 14, "available_stages": [14],
		"disposal": "extract",
		"tags": ["전투", "노출"],
		"veil_comment": "드라이브 신호를 따라 경비가 전부 이쪽으로 옵니다. 돌아갈 길이 없으니 뚫고 나가야 합니다.",
		"veil_comment_warm": "드라이브 신호를 따라 경비가 전부 이쪽으로 오고 있네요. 돌아갈 길이 없으니 뚫고 나가야 해요.",
		"entry_comment": "셔터에 5부터 1까지 번호가 있습니다. 1번을 지나면 밖입니다.",
		"entry_comment_warm": "셔터에 5부터 1까지 번호가 있는데, 1번을 지나면 밖이에요.",
	},
	{
		"id": "route_escape_destroy",
		"name": "붕괴 회랑",
		"description": "시설 제어가 드라이브에 묶여 있었다. 드라이브를 태우자 제어 장치가 멎었고, 시설이 맨 아래층부터 무너지고 있다.",
		"risk": 3, "reward_type": "",
		"hidden": false,
		"min_stage": 14, "max_stage": 14, "available_stages": [14],
		"disposal": "destroy",
		"tags": ["노출"],
		"veil_comment": "저쪽도 드라이브와 함께 타고 있습니다. 지금은 경비보다 무너지는 바닥이 급합니다.",
		"veil_comment_warm": "저쪽도 드라이브와 함께 타고 있어요. 지금은 경비보다 무너지는 바닥이 급하죠.",
		"entry_comment": "아래층부터 차례로 무너지고 있습니다. 위로 가십시오. 멈추면 안 됩니다.",
		"entry_comment_warm": "아래층부터 차례로 무너지고 있어요. 위로 가세요. 멈추면 안 돼요.",
	},
	{
		"id": "route_escape_conceal",
		"name": "정비 갱도",
		"description": "기록에 없는 정비 갱도. 드라이브를 빼돌린 것을 의뢰인은 아직 모른다.",
		"risk": 2, "reward_type": "",
		"hidden": false,
		"min_stage": 14, "max_stage": 14, "available_stages": [14],
		"disposal": "conceal",
		"tags": ["은폐", "우회", "어두운_환경"],   # 막 5 의 어두운 방이다(docs/design/dark_rooms.md)
		"veil_comment": "조용히 나가야 합니다. 드라이브가 없어진 것을 들키면 숨기는 의미가 없습니다.",
		"veil_comment_warm": "조용히 나가야 해요. 들키면 숨긴 보람이 없잖아요.",
		# EN: "Nobody knows yet. Keep it quiet."
		"entry_comment": "아직 아무도 모릅니다. 소리 내지 말고 가십시오.",
		"entry_comment_warm": "아직 아무도 몰라요. 살살 가죠.",
	},
	{
		"id": "route_escape_leave",
		"name": "무인 회랑",
		"description": "빈손으로 나가는 통로. 방마다 문이 열려 있고 창은 전부 환하다.",
		"risk": 1, "reward_type": "",
		"hidden": false,
		"min_stage": 14, "max_stage": 14, "available_stages": [14],
		"disposal": "leave",
		"tags": ["우회"],
		"veil_comment": "막는 경비가 하나도 없습니다. 제 화면이 고장 난 줄 알았습니다.",
		"veil_comment_warm": "막는 경비가 하나도 없네요. 제 화면이 고장 난 줄 알았어요.",
		"entry_comment": "불은 다 켜져 있는데 아무도 없습니다. 바닥을 보면서 가십시오.",
		"entry_comment_warm": "불은 다 켜져 있는데 아무도 없네요. 그래도 바닥은 보면서 가세요.",
	},
	{
		"id": "route_lab",
		"name": "핵심부",
		"description": "드라이브가 있다고 알려진 시설 중심부. 높은 천장에 큰 경비 장비 한 대가 매달려 있다.",
		"risk": 3,
		"reward_type": "record",
		"device": "steam",
		"hidden": false,
		# 막3 SENTINEL 페이크 보스(s9=내부8) · 5막: 처치 후 §7 reveal → 막4로 계속(회수/처리선택은 막5로 이주).
		# 보스 스테이지라 배타 배치(다른 route가 이 인덱스에 겹치면 보스 우회 가능 · 소프트락/스킵 위험).
		"min_stage": 8, "max_stage": 8,
		"tags": ["전투", "드론", "밝은_환경"],
		"veil_comment": "큰 신호는 장비 한 대에서 나옵니다. 피해 갈 길은 없습니다.",
		"veil_comment_warm": "엄청 큰 신호, 장비 한 대에서 나와요. 피해 갈 길은 없고요.",
		"entry_comment": "큰 신호는 저 위에 매달린 장비에서 나옵니다. 아직 안 움직입니다. 거리를 두고 보십시오.",
		"entry_comment_warm": "큰 신호가 저 위에 매달린 장비에서 나오네요. 아직은 안 움직여요. 거리 두고 보세요.",
		"entry_comment_replay": "큰 신호는 저 위에 매달린 장비에서 나옵니다. 아직 안 움직입니다. 그런데 저 장비 이름이 벌써 제 기록에 있습니다.",
	},
	{
		"id": "route_blackout",
		"name": "블랙아웃 런",
		"description": "통신이 끊기고 불이 꺼진 봉쇄 구역. 안에서는 VEIL의 목소리도 들리지 않는다.",
		"risk": 3,
		"reward_type": "xp",
		"device": "spark",
		"hidden": false,
		"challenge": true,
		"available_stages": [4, 5],
		"guaranteed_in_stages": [5],
		"tags": ["도전", "어두운_환경"],
		"veil_comment": "안에서는 통신이 끊겨 제 말이 들리지 않을 겁니다. 33초 안에 나오셔야 하고, 맞을 때마다 남은 시간이 줄어듭니다.",
		"veil_comment_warm": "안에서는 통신이 끊겨서 제 말이 안 들릴 거예요. 33초 안에 나와야 하는데, 맞을 때마다 남은 시간이 줄거든요.",
		"entry_comment": "문 안쪽은 제 화면에도 안 나옵니다. 나오시면 제가 먼저 부르겠습니다.",
		"entry_comment_warm": "문 안쪽은 저도 안 보여요. 나오면 제가 먼저 부를게요.",
	},
	{
		"id": "route_hidden",
		"name": "???",
		"description": "층별 안내에 없는 층. VEIL도 모르는 곳이라고 한다.",
		"risk": 2,
		"reward_type": "recon",
		"hidden": true,
		# 막3 진입 전투 풀의 진실 분기 · 정적 아카이브(VEIL-1 reveal). 클리어 시 truth_seen,
		# 엔딩 직행 폐기 → 다음 스테이지로 진행(특수 '진실' 엔딩의 신호).
		# 5막: 막3 전투 2스테이지(s6-7=내부6-7). 진실 분기가 항상 선택 가능하도록 첫 전투 스테이지에 guaranteed.
		"min_stage": 6, "max_stage": 7,
		"guaranteed_in_stages": [6],
		"tags": ["우회", "정보"],
		"veil_comment": "여기는 저도 모르는 곳입니다. 권하지도, 말리지도 못하겠습니다.",
		"veil_comment_warm": "여기는 저도 모르는 곳이에요. 권하지도, 말리지도 못하겠네요.",
		"entry_comment": "조명이 켜져 있습니다. 누가 켜 두고 갔는지는 모르겠습니다.",
	},
	{
		"id": "route_server_hall",
		"name": "서버 복도",
		"description": "서버 선반 사이로 이어지는 복도. 선반마다 불이 켜져 있다.",
		"risk": 3,
		"reward_type": "record",
		"hidden": false,
		# 막3 진입 전투(핵심부 직전). datacenter·control_corridor·??? 와 함께 막3 전투 풀(s6-7).
		"min_stage": 6, "max_stage": 7,
		"device": "spark",
		"tags": ["전투", "드론", "원거리"],
		"veil_comment": "저격수와 드론이 같이 있는 복도입니다. 아래로만 다니면 계속 맞습니다.",
		"veil_comment_warm": "저격수랑 드론이 같이 있는 복도라, 아래로만 다니면 계속 맞아요.",
		"entry_comment": "여기 서버는 전부 켜져 있습니다. 그런데 접속한 사람 기록이 없습니다.",
		"entry_comment_warm": "여기 서버는 전부 켜져 있어요. 그런데 접속한 사람 기록이 없네요.",
	},
	{
		"id": "route_parking_lot",
		"name": "지하 주차장",
		"elev": "under",
		"description": "외곽과 시설을 잇는 지하 주차장. 불이 거의 다 꺼져 있다.",
		"risk": 1,
		"reward_type": "recon",
		"device": "lamps",
		"hidden": false,
		# 첫 스테이지는 걷고 뛰고 쏘는 것을 익히는 곳이라 두지 않는다.
		"min_stage": 1, "max_stage": 1,
		# 본편의 첫 어두운 방(docs/design/dark_rooms.md). 골목에서 시작한 사람의 지도에는 늘 들고, 곁에는 밝은 길이 있다. 옥상에서는 이어지지 않는다.
		"guaranteed_in_stages": [1],
		"tags": ["우회", "근접전", "어두운_환경"],
		"veil_comment": "불이 꺼져 있어서 경비도 멀리 보지 못합니다. 조용히 지나가야 하는 길입니다.",
		"veil_comment_warm": "불이 꺼져 있어서 경비도 멀리 보지 못해요. 조용히 지나가야 하는 길입니다.",
		"entry_comment": "지하 주차장입니다. 불이 거의 다 꺼져 있습니다.",
		"entry_comment_warm": "지하 주차장이에요. 불이 거의 다 꺼져 있습니다.",
	},
	{
		"id": "route_substation",
		"name": "변전소",
		"description": "시설에 전기를 대는 변전소. 전선 피복이 벗겨져 바닥 곳곳에서 불꽃이 튄다.",
		"risk": 3,
		"reward_type": "xp",
		"device": "spark",
		"hidden": false,
		# 막2 고조(난이도 램프) · risk3(저격+드론 동시). 막2 첫 stage(s3) 제외해 문턱 직후 스파이크 제거.
		# act_identity.md §4: s3 도입(r2 기계 입문) / s4 전개 / s5 고조. s4~5 전개·고조 구간에 배치.
		"min_stage": 4, "max_stage": 5,
		"tags": ["원거리", "드론", "노출", "전투"],
		"veil_comment": "바닥 전선에 전기가 흐릅니다. 발판 위로 피하면 되는데, 거기는 저격수가 잘 봅니다.",
		"veil_comment_warm": "바닥 전선에 전기가 흘러요. 발판 위로 피하면 되는데, 거기는 저격수가 잘 보거든요.",
		# 재작성(2026-08-22 사용자 "변압기가 어딨고 왜 뒤에 붙어야 하는데") · 이 맵에 "뒤에 붙는"
		# 엄폐 문법은 없다. 실제 문법 = 바닥 방전은 발판 위로, 단 위에는 저격이 있다(체류 비용).
		# EN: "This is the substation. Every cable on the ground is live."
		# ("저격이 있으니" 행위명사 주어 = 번역투 지적 · 무맥락 검수 1차, 2026-08-23)
		"entry_comment": "변전소입니다. 바닥에 깔린 전선이 전부 살아 있습니다.",
		"entry_comment_warm": "변전소예요. 바닥 전선이 전부 살아 있으니까, 밟을 자리부터 보세요.",
	},
	{
		"id": "route_testing_grounds",
		"name": "실험 구역",
		"description": "실험실 다섯 칸이 나란히 붙은 구역. 무엇을 시험했는지는 기록에 없다.",
		"risk": 2,
		"reward_type": "record",
		"device": "weight",
		"hidden": false,
		# 막2 잠입 혼합 전투 · 시설 내부 단계(s3~5) 풀.
		"min_stage": 3, "max_stage": 5,
		"tags": ["근접전", "함정", "전투"],
		"veil_comment": "천장에 매달린 추 밑을 방패병이 지킵니다. 여기서 뭘 시험했는지 알 것 같습니다.",
		"veil_comment_warm": "천장에 매달린 추 밑을 방패병이 지켜요. 여기서 뭘 시험했는지 알 것 같네요.",
		"entry_comment": "실험실이 1번부터 5번까지 이어집니다. 천장에 매달린 추를 조심하십시오.",
		"entry_comment_warm": "실험실이 1번부터 5번까지 이어져요. 천장에 매달린 추를 조심하세요.",
	},
	{
		"id": "route_demolition_zone",
		"name": "철거 구역",
		"elev": "ground",
		"description": "헐다 만 외곽 건물들. 철거가 멈춘 뒤로 굴착기와 철구가 그대로 서 있다.",
		"risk": 2,
		"reward_type": "xp",
		"device": "gun",
		"hidden": false,
		"min_stage": 1, "max_stage": 1,
		"tags": ["근접전", "어두운_환경", "전투"],
		"veil_comment": "건물이 아직도 조금씩 무너집니다. 바닥에 그림자가 보이면 피하십시오.",
		"entry_comment": "철거하다 만 건물입니다. 안을 지나 뒷마당 끝까지 가면 출구입니다.",
	},
	{
		"id": "route_pump_station",
		"name": "배수 펌프장",
		"elev": "ground",
		"description": "외곽의 빗물을 퍼내는 펌프장. 방류구가 일정한 간격으로 물을 쏟아 낸다.",
		"risk": 2,
		"reward_type": "xp",
		"device": "gun",
		"hidden": false,
		"min_stage": 1, "max_stage": 1,
		"tags": ["원거리", "노출", "전투"],
		# EN: "When the water comes, the floor's dangerous. Up on the pipes, there are snipers. There's no good place
		#      to stand still."
		"veil_comment": "물이 나올 때는 아래쪽이 위험하고, 위쪽 파이프에는 저격수가 있습니다. 오래 서 있을 자리가 없습니다.",
		# EN: "The pumps are still running. Don't stand where the water comes out."
		"entry_comment": "펌프가 아직 돌고 있습니다. 물이 나오는 자리에는 서 있지 마십시오.",
	},
	{
		"id": "route_relay_station",
		"name": "통신 중계소",
		"description": "시설의 통신을 중계하는 안테나 구역. 안쪽 송신기실은 불이 꺼져 있다.",
		"risk": 3,
		"reward_type": "record",
		"device": "gun",
		"hidden": false,
		# 막4 램프 s10 전개(act_identity §6): 저격·드론·재머 복합 · s9 도입 금지.
		# 가운데 칸이 막 4 의 어두운 방이다(docs/design/dark_rooms.md). 막 5 에는 내지 않는다. 그때는 VEIL 의 시야가 무너져 있어서, 끊겼던 줄이 다시 그어지는 이 방의 뜻이 사라진다.
		"min_stage": 10, "max_stage": 11,
		"guaranteed_in_stages": [10],
		"tags": ["원거리", "드론", "노출", "전투", "어두운_환경"],
		"veil_comment": "저격수와 드론이 함께 있습니다. 전파가 튀면 제 표시도 같이 흐려집니다.",
		"veil_comment_warm": "저격수랑 드론이 같이 있어요. 전파가 튀면 제 표시도 같이 흐려지고요.",
		"entry_comment": "안테나가 지금도 송신하고 있습니다. 우리 위치도 여기를 거쳐 나갔을 겁니다.",
		"entry_comment_warm": "안테나가 지금도 송신하고 있어요. 우리 위치도 여기를 거쳐 나갔겠죠.",
	},
	{
		"id": "route_warehouse",
		"name": "물류 창고",
		"description": "시설 보급품을 쌓아 둔 창고. 사람은 없는데 바닥 컨베이어는 돌아간다.",
		"risk": 2,
		"reward_type": "xp",
		"device": "weight",
		"hidden": false,
		"min_stage": 3, "max_stage": 5,
		"tags": ["근접전", "전투"],
		"veil_comment": "바닥 벨트가 계속 돕니다. 거슬러 가는 길에 자폭병과 방패병이 있습니다.",
		"veil_comment_warm": "바닥이 계속 움직여요. 거슬러 가는 길에 자폭병이랑 방패병이 있고요.",
		"entry_comment": "물건을 내보내던 창고입니다. 출구는 오른쪽 끝에 있는 출하 게이트입니다.",
		"entry_comment_warm": "물건을 내보내던 창고예요. 출구는 오른쪽 끝에 있는 출하 게이트고요.",
	},
	{
		"id": "route_checkpoint",
		"name": "보안 검문소",
		"description": "구역과 구역 사이의 검문소. 바닥에 전기를 흘려 놓았다.",
		"risk": 2,
		"reward_type": "recon",
		"device": "spark",
		"hidden": false,
		"min_stage": 3, "max_stage": 5,
		"tags": ["함정", "원거리", "전투"],
		"veil_comment": "길목마다 바닥에 전기가 흐릅니다. 저격수들은 발판 위에서 그 자리를 내려다보고 있습니다.",
		"veil_comment_warm": "길목마다 바닥에 전기가 흘러요. 저격수들은 발판 위에서 그 자리를 내려다보고 있고요.",
		"entry_comment": "바닥에서 주황색으로 달아오르는 자리에는 곧 전기가 흐릅니다. 밟지 말고 뛰어넘으십시오.",
		"entry_comment_warm": "바닥에서 주황색으로 달아오르는 자리에는 곧 전기가 흘러요. 밟지 말고 뛰어넘으세요.",
	},
	{
		"id": "route_control_corridor",
		"name": "통제실 복도",
		"description": "핵심부 통제실로 이어지는 복도. 첫 구간은 불이 꺼져 있고, 벽 한쪽의 감시 화면만 켜져 있다.",
		"risk": 3,
		"reward_type": "recon",
		"hidden": false,
		# 막3 전투 풀(s6-7) · datacenter/server_hall과 같은 통과형. ???(guaranteed)와 함께 선택.
		"min_stage": 6, "max_stage": 7,
		"device": "steam",
		"tags": ["전투", "드론", "원거리"],
		"veil_comment": "복도가 곧아서 저격수가 멀리서부터 겨눕니다. 드론도 같이 있습니다.",
		"veil_comment_warm": "복도가 곧아서 저격수가 멀리서부터 겨눠요. 드론도 같이 있고요.",
		"entry_comment": "벽에 걸린 화면에 시설 안이 나옵니다. 우리가 지나온 곳도 있습니다.",
		"entry_comment_warm": "벽에 걸린 화면에 시설 안이 나와요. 우리가 지나온 데도 있네요.",
	},
	{
		"id": "route_condenser",
		"name": "응축기 구역",
		"description": "증기를 물로 되돌리는 응축 설비. 배관 이음새에서 끓는 물이 떨어진다.",
		"risk": 2,
		"reward_type": "record",
		"device": "steam",
		"hidden": false,
		"min_stage": 3, "max_stage": 5,
		"tags": ["드론", "함정", "전투"],
		"veil_comment": "머리 위를 조심하셔야 합니다. 배관에서 끓는 물이 떨어지고, 드론도 떠 있습니다.",
		"veil_comment_warm": "조심할 건 거의 다 머리 위에 있어요. 끓는 물 아니면 드론이죠.",
		"entry_comment": "배관에서 뜨거운 물이 떨어집니다. 물방울이 맺힌 자리 밑에는 서 있지 마십시오.",
		"entry_comment_warm": "배관에서 뜨거운 물이 떨어져요. 물방울이 맺힌 자리 밑에는 서 있지 마세요.",
	},
	{
		"id": "route_perimeter",
		"name": "외곽 순찰로",
		"elev": "ground",
		"description": "외벽을 따라 난 순찰 도로. 망루마다 탐조등이 바닥을 비춘다.",
		"risk": 2,
		"reward_type": "recon",
		"device": "beam",
		"hidden": false,
		"min_stage": 1, "max_stage": 1,
		"tags": ["우회", "이동"],
		"veil_comment": "지금 있는 경비는 상대할 만합니다. 대신 불빛에 걸리면 경비가 더 옵니다.",
		"entry_comment": "외벽을 따라 끝까지 가면 출구입니다. 망루에 저격수가 있으니 위도 보십시오.",
	},
	{
		"id": "route_gauntlet",
		"name": "함정 통로",
		"description": "천장에서 추를 떨어뜨리는 좁은 통로. 경비보다 함정이 많다.",
		"risk": 2,
		"reward_type": "xp",
		"device": "weight",
		"hidden": false,
		"min_stage": 3, "max_stage": 5,
		"tags": ["함정", "이동"],
		"veil_comment": "천장에 추를 줄지어 매달아 놓았습니다. 밑에 멈춰 서지만 않으면 지나갈 수 있습니다.",
		"veil_comment_warm": "천장에 추를 줄지어 매달아 놨어요. 밑에서 멈추지만 마세요.",
		"entry_comment": "추는 요원이 밑에 들어서면 떨어집니다. 떨어지기 전에 빠져나가십시오.",
		"entry_comment_warm": "추는 요원이 밑에 들어서면 떨어져요. 떨어지기 전에 빠져나가세요.",
	},
	{
		"id": "route_freight_lift",
		"name": "화물 리프트",
		"description": "화물을 나르던 리프트 구역. 가시 구덩이 위로 아직도 리프트가 오간다.",
		"risk": 2,
		"reward_type": "xp",
		"device": "gun",
		"hidden": false,
		# 막4 램프 s9-10 도입(act_identity §6): 전투 최소 타이밍 학습 · 막4의 순한 문.
		"min_stage": 9, "max_stage": 10,
		"tags": ["이동", "함정"],
		"veil_comment": "밑이 전부 가시 구덩이입니다. 경비보다 발밑이 먼저입니다.",
		"veil_comment_warm": "떨어지면 가시 구덩이라는 것만 빼면 괜찮은 길이에요. 경비보다 발밑부터 보세요.",
		"entry_comment": "리프트는 끝에 닿으면 잠깐 멈춥니다. 그때 타십시오.",
		"entry_comment_warm": "리프트는 끝에 닿으면 잠깐 멈춰요. 그때 타세요.",
	},
	{
		"id": "route_car_cover",
		"name": "차량 엄폐 통로",
		"description": "버려진 정비 차량이 줄지어 선 통로. 육교 위 저격수가 길 전체를 내려다본다.",
		"risk": 3,
		"reward_type": "xp",
		"device": "gun",
		"hidden": false,
		# 막4 램프 s10 전개~막5 s12(act_identity §6): 저격 레이스 · 재머 금지 맵(블라인드 unfair).
		"min_stage": 10, "max_stage": 12,
		"tags": ["원거리", "이동", "전투"],
		"veil_comment": "차 뒤에 붙어 있으면 저격수가 못 봅니다. 대신 차가 맞을 때마다 부서집니다.",
		"veil_comment_warm": "차 뒤에 붙어 있으면 저격수가 못 봐요. 대신 차도 맞을 때마다 부서지니까, 한 대에 오래 있지는 마세요.",
		"entry_comment": "앞에 저격수가 여럿 있습니다. 차 뒤에 숨어 있다가 다음 차까지 단번에 뛰십시오.",
		"entry_comment_warm": "앞에 저격수가 여럿 있어요. 차 뒤에 숨어 있다가 다음 차까지 단번에 뛰세요.",
	},
	{
		"id": "route_collapse",
		"name": "붕괴 갱도",
		"description": "무너지기 시작한 정비 갱도. 버팀목이 벌써 휘어 있고, 벽에는 대피 표지가 붙어 있다.",
		"risk": 3,
		"reward_type": "xp",
		"hidden": false,
		# 막4 램프 s11 고조~막5 s12(act_identity §6): 추격 절정 · 막4 "추적"의 시그니처. 재머 금지.
		# 막 4의 마지막 장소에 늘 나온다. 막 1에서 맡긴 열차를 이 방에서 되찾는다(docs/design/act345_spine.md).
		"min_stage": 11, "max_stage": 12,
		"guaranteed_in_stages": [11],
		"device": "train", "lent": true,
		"tags": ["이동", "노출"],
		"veil_comment": "뒤에서부터 무너집니다. 경비를 상대할 시간은 없을 겁니다.",
		"veil_comment_warm": "뒤에서부터 무너져요. 경비는 웬만하면 그냥 지나치세요.",
		"entry_comment": "벌써 무너지기 시작했습니다. 뒤를 보지 말고 앞으로 뛰십시오.",
		"entry_comment_warm": "벌써 무너지기 시작했어요. 뒤는 보지 말고 앞으로 뛰세요.",
	},
	{
		"id": "route_core_defense",
		"name": "반응로 제어실",
		"device": "steam",
		"description": "시설 한가운데의 반응로 제어실. 덮개도 없는 코어가 방 중앙에서 돌아간다.",
		"risk": 3,
		"reward_type": "record",
		"hidden": false,
		# 막5 전투 s12 전용(act_identity §7): "코어 방어" 직후 s13 "코어 회수" · 서사 랠리.
		"min_stage": 12, "max_stage": 12,
		"tags": ["전투", "원거리"],
		"veil_comment": "경비가 가운데 코어로 몰려듭니다. 코어가 부서지면 우리도 여기서 못 나갑니다.",
		"veil_comment_warm": "경비가 전부 가운데 코어로 몰려드네요. 코어가 부서지면 우리도 여기서 못 나가요.",
		"entry_comment": "경비가 코어를 부수러 옵니다. 코어 옆에 붙은 경비부터 잡으십시오.",
		"entry_comment_warm": "경비가 코어를 부수러 와요. 코어 옆에 붙은 경비부터 잡으세요.",
	},
	{
		"id": "route_scanner_sweep",
		"name": "감시 회랑",
		"device": "scan",
		"description": "천장 레일을 따라 스캔 장비가 오가는 통로. 벽에 정비용 대피 칸이 파여 있다.",
		"risk": 3,
		"reward_type": "recon",
		"hidden": false,
		# 막4 램프 s9-11(act_identity §6): 리듬 스텔스 · risk3이나 적 2뿐(전투 스파이크 아님)이라 s9 허용.
		"min_stage": 9, "max_stage": 11,
		"tags": ["이동", "노출"],
		# EN: "A scan beam keeps sweeping the passage. Hide in an alcove, let it pass, then move to the next one."
		"veil_comment": "스캔 빔이 통로를 계속 훑습니다. 벽 쪽 칸에 숨었다가, 빔이 지나가면 다음 칸으로 가십시오.",
		"veil_comment_warm": "스캔 빔이 통로를 계속 훑어요. 벽 쪽 칸에 숨었다가, 빔이 지나가면 다음 칸으로 가세요.",
		# EN: "When the beam comes, hide in an alcove with a blue stripe. Once it's past, run to the next. The beam
		#      hurts."
		"entry_comment": "빔이 오면 파란 띠가 있는 칸에 숨고, 지나가면 다음 칸까지 뛰십시오. 빔에 맞으면 체력이 깎입니다.",
		"entry_comment_warm": "빔이 오면 파란 띠가 있는 칸에 숨고, 지나가면 다음 칸까지 뛰세요. 빔에 맞으면 체력이 깎여요.",
	},
	{
		"id": "route_holdout",
		"name": "저지선",
		"description": "침입이 들켜 봉쇄된 통제 구역. 방 한가운데에 철제 바리케이드가 서 있다.",
		"risk": 3,
		"reward_type": "xp",
		"device": "gun",
		"hidden": false,
		# 막4 램프 s11 고조~막5 s12(act_identity §6): 발각 농성 + FINAL WAVE 재머.
		"min_stage": 11, "max_stage": 12,
		"tags": ["전투", "근접"],
		"veil_comment": "양쪽에서 경비가 옵니다. 바리케이드 뒤에 숨었다가 쏘고, 다시 숨으십시오.",
		"veil_comment_warm": "양쪽에서 경비가 와요. 바리케이드 뒤에 숨었다가 쏘고, 다시 숨으세요.",
		"entry_comment": "문이 잠겼습니다. 경비를 전부 정리해야 열립니다. 바리케이드는 포탑에 맞으면 부서집니다.",
		"entry_comment_warm": "문이 잠겼어요. 경비를 전부 정리해야 열리고, 바리케이드는 포탑에 맞으면 부서지니까 아껴 쓰세요.",
	},
	{
		"id": "route_core_recovery",
		"name": "핵심 회수",
		"description": "시설의 심장부. 드라이브는 여기에 있다.",
		"risk": 3,
		"reward_type": "xp",
		"hidden": false,
		# 막5 회수 스테이지(s14=내부13). 14-1 최종 보스전(방의 대본은 scripts/final/FinalStage.gd).
		# 클리어 후 회수 문서 + 처리 선택(B2, 막3서 이주 · 이후 14-2 터널로 이주 예정).
		# 배타 배치(다른 route가 겹치면 엔드게임 우회 가능).
		"min_stage": 13, "max_stage": 13,
		"tags": ["전투"],
		"veil_comment": "안에 신호가 둘 있습니다. 하나는 드라이브고, 하나는 우리를 따라오던 그 신호입니다.",
		"entry_comment": "드라이브가 이 앞에 있습니다. 그리고 누가 먼저 와 있습니다.",
	},
]

# 스토리 모드 · 5스테이지 고정 스케줄. 드론·도전·??? 맵 모두 빼고 핵심 동선만.
# Stage 3 lab 보스 → Stage 4 escape (보스 처치 후 빠져나오는 탈출로).
# 사용자 의도: 비상탈출로는 보스 잡고 나가는 길.
const STORY_SCHEDULE: Dictionary = {
	0: ["route_back_alley", "route_rooftops"],
	1: ["route_subway"],
	# 셋째 스테이지에서 VEIL 의 화면이 무너지기 시작한다. 격리 병동은 이야기의 복선이라 두고(불 꺼진 방), 곁에는 늘 밝은 길을 하나 놓는다.
	2: ["route_ward", "route_testing_grounds"],
	3: ["route_lab"],
	4: ["route_escape"],
}

# 해당 stage에 등장 가능한 맵 풀을 만든다.
# visited: 이미 선택한 route id 목록 (중복 방문 금지). 비워두면 필터 안 함.
# guaranteed_in_stages가 있는 맵은 셔플 전 우선 포함된다.
# 방에 들어서며 하는 첫 말(entry_comment)이 가리키는 것. 그것이 화면에 있으면 VEIL 의 실이 닿는다(StageSubtitles.seek).
const ENTRY_ABOUT: Dictionary = {
	"route_testing_grounds": "weight", "route_condenser": "drip", "route_freight_lift": "lift", "route_checkpoint": "floor", "route_datacenter": "box",
	"route_scanner_sweep": "bay", "route_pump_station": "jet", "route_gauntlet": "weight", "route_car_cover": "sniper",
}

static func entry_about(route_id: String) -> String:
	return str(ENTRY_ABOUT.get(route_id, ""))

# 바로 앞에서 지나온 곳이 옥상이나 탑처럼 높은 곳인가.
static func from_high() -> bool:
	return GameState.route_history.size() >= 2 and _route_elev(str(GameState.route_history[-2])) == "high"

static func get_route_pool_for_stage(stage_index: int, visited: Array = []) -> Array:
	if GameState.story_mode:
		return _get_story_route_pool(stage_index)
	# 고도 인접 전이 필터(2026-08-25 A안) · 직전 맵이 옥상/탑(high)이면 지하(under) 후보 제외,
	# 지하였으면 high 제외. "옥상 직후 폐지하철" 같은 공간 비약 차단(사용자 지적). 막1 전용
	# (elev는 막1 맵에만 달려 있고, 막2+ 내부 맵은 "" = 무제약).
	var prev_elev: String = _route_elev(GameState.current_route_id)
	var guaranteed: Array = []
	var others: Array = []
	var elev_cut: Array = []
	for r in ALL_ROUTES:
		var route: Dictionary = r
		var rid: String = str(route.get("id", ""))
		if rid in visited:
			continue
		if not _stage_in_range(route, stage_index):
			continue
		if _elev_jump(prev_elev, _route_elev_of(route)):
			elev_cut.append(route)
			continue
		# 스토리 전용 원형(비상 탈출로)은 본편 풀에서 제외 · 처리별 4종이 대체.
		if bool(route.get("story_only", false)):
			continue
		# 처리별 탈출 · disposal 키가 있으면 이번 런의 처리 선택과 일치할 때만(§3.2).
		# 빈 값 폴백은 EndingResolver와 동일하게 extract(정상 흐름에선 s13 터널에서 항상 설정됨).
		if route.has("disposal"):
			var want: String = GameState.disposal_choice if GameState.disposal_choice != "" else GameState.DISPOSAL_EXTRACT
			if str(route.get("disposal", "")) != want:
				continue
		if stage_index in (route.get("guaranteed_in_stages", []) as Array):
			guaranteed.append(route)
		else:
			others.append(route)
	others.shuffle()
	if GameState.act_for_stage(stage_index) == 1:
		return _device_pool(guaranteed, others, visited)
	var pick_count: int = 3 if stage_index >= 1 else 2
	var pool: Array = []
	for r in guaranteed:
		pool.append(r)
		if pool.size() >= pick_count:
			return pool
	for r in others:
		pool.append(r)
		if pool.size() >= pick_count:
			break
	# 고도 필터로 후보가 모자라면 걸러낸 후보로 보충 · 선택지 수 보장이 개연성보다 우선.
	if pool.size() < pick_count:
		elev_cut.shuffle()
		for r in elev_cut:
			pool.append(r)
			if pool.size() >= pick_count:
				break
	# 셋의 위험과 보상이 모두 같으면 고를 까닭이 없다. 뽑히지 않은 방 가운데 앞에서부터 처음으로 다른 것을 마지막 자리에 넣는다.
	# 이미 섞어 둔 차례를 그대로 쓰므로 난수를 더 부르지 않는다. 보장된 방은 빼지 않고, 바꿀 방이 없으면 그대로 둔다.
	if pool.size() == 3 and guaranteed.size() < 3 and pool.all(func(r: Dictionary) -> bool: return _worth(r) == _worth(pool[0])):
		for r in others.slice(3 - guaranteed.size()):
			if _worth(r) != _worth(pool[0]):
				pool[2] = r
				break
	return pool

# 막 2 의 세 스테이지에서는 증기와 전기와 화물 추를 하나씩 빼앗는다. 이미 빼앗은 장치의 장소는 나오지 않고, 남은 장치는
# 적어도 한 곳씩 나온다. 그래서 어떤 차례로 골라도 막이 끝나면 셋을 모두 만난 것이 된다(docs/design/act2_spine.md 1절).
# 보장된 방(due)은 제 장치가 아직 남아 있을 때 먼저 든다.
static func _device_pool(due: Array, others: Array, visited: Array) -> Array:
	var had: Array = visited.map(func(rid: Variant) -> String: return device_of(str(rid)))
	var fresh: Callable = func(r: Dictionary) -> bool: return not str(r.get("device", "")) in had
	var first: Array = due.filter(fresh)
	var rest: Array = others.filter(fresh)
	var pool: Array = []
	for turn in 12:                      # 셋의 위험과 보상이 모두 같으면 다시 섞는다
		var by: Dictionary = {}
		for r in first + rest:
			(by.get_or_add(str((r as Dictionary).get("device", "")), []) as Array).append(r)
		var kinds: Array = by.keys()
		kinds.shuffle()
		pool = []
		while pool.size() < 3 and kinds.any(func(k: String) -> bool: return not (by[k] as Array).is_empty()):
			for k in kinds:
				if pool.size() < 3 and not (by[k] as Array).is_empty():
					pool.append((by[k] as Array).pop_front())
		if pool.size() < 2 or not pool.all(func(r: Dictionary) -> bool: return _worth(r) == _worth(pool[0])):
			break
		rest.shuffle()
	return pool

static func device_of(route_id: String) -> String:
	for r in ALL_ROUTES:
		if str((r as Dictionary).get("id", "")) == route_id:
			return str((r as Dictionary).get("device", ""))
	return ""

# 카드에 적히는 위험과 보상. 숨은 방은 물음표로 적히므로 어느 방과도 같지 않다.
static func _worth(route: Dictionary) -> String:
	return "???" if bool(route.get("hidden", false)) else "%d %s" % [int(route.get("risk", 0)), str(route.get("reward_type", ""))]

static func _get_story_route_pool(stage_index: int) -> Array:
	var ids: Array = STORY_SCHEDULE.get(stage_index, [])
	# 스토리 고정 스케줄에도 고도 전이 필터 적용 · 옥상(s0) 뒤 지하철(s1) 같은 비약 조합은
	# 그 판에서 숨긴다. 전부 걸러지면 필터 해제(선택지 0 방지).
	var prev_elev: String = _route_elev(GameState.current_route_id)
	var out: Array = []
	var cut: Array = []
	for rid in ids:
		for r in ALL_ROUTES:
			var route: Dictionary = r
			if route.get("id", "") == rid:
				if _elev_jump(prev_elev, _route_elev_of(route)):
					cut.append(_apply_story_overrides(route))
				else:
					out.append(_apply_story_overrides(route))
				break
	return out if not out.is_empty() else cut

# ─── 고도 밴드(elev) · 막1 공간 개연성 필터 ───
static func _route_elev_of(route: Dictionary) -> String:
	return str(route.get("elev", ""))

static func _route_elev(route_id: String) -> String:
	for r in ALL_ROUTES:
		var route: Dictionary = r
		if str(route.get("id", "")) == route_id:
			return _route_elev_of(route)
	return ""

# 옥상/탑(high) ↔ 지하(under) 직행만 비약으로 본다. 지상(ground)·미지정("")은 어느 쪽과도 인접 가능.
static func _elev_jump(prev: String, next: String) -> bool:
	return (prev == "high" and next == "under") or (prev == "under" and next == "high")

# 스토리 모드에서 명칭/설명/멘트가 일반 모드와 의미가 다른 경우 override.
# 사용자 피드백: "비상 탈출로"가 보스 후 stage라 임무 시작 단계에서 어색했음.
const STORY_OVERRIDES: Dictionary = {
	"route_escape": {
		"name": "최종 탈출",
		"description": "임무를 마치고 시설 밖으로 나가는 비상 통로.",
		"veil_comment": "나가는 길입니다. 경비는 거의 없습니다.",
		"veil_comment_warm": "나가는 길이에요. 경비는 거의 없네요.",
	},
}

static func _apply_story_overrides(route: Dictionary) -> Dictionary:
	var rid: String = str(route.get("id", ""))
	if not STORY_OVERRIDES.has(rid):
		return route
	var copy: Dictionary = route.duplicate()
	var override: Dictionary = STORY_OVERRIDES[rid]
	for k in override.keys():
		copy[k] = override[k]
	return copy

static func _stage_in_range(route: Dictionary, stage_index: int) -> bool:
	# 명시적 available_stages가 있으면 우선 (디버그/특수 용도).
	# 없으면 min_stage/max_stage 범위 사용.
	if route.has("available_stages"):
		var stages: Array = route.get("available_stages", [])
		if not stages.is_empty():
			return stage_index in stages
	if route.has("min_stage") and route.has("max_stage"):
		return stage_index >= int(route["min_stage"]) and stage_index <= int(route["max_stage"])
	# 둘 다 없으면 모든 stage 등장 (안전 폴백).
	return true

# ─── 보상 축 개편(2026-08-19 사용자 확정: "양 1~3" → "종류") ─────────────────────
# 문제: 종전엔 reward가 risk와 사실상 1:1 상관(보상<위험 조합이 1개뿐, 3/3이 42%)이라
# 두 축이 정보를 못 줬고, "보상 같은데 위험만 높은" 열세 카드 추천 사고까지 났다.
# 새 규칙:
#   · 클리어 경험치 = 위험도 그대로(r1=1 … r3=3). 위험할수록 항상 더 번다 · 열세 카드가
#     구조적으로 사라진다(위험 증가에 보상이 자동 동행).
#   · reward_type = 부가 효과 종류. "xp"(경험치 +2) / "record"(체력 1칸 회복, 가득하면 +2 XP ·
#     2026-08-23 통일: 종전 "기록 회복"의 HP판. id는 route id 함정과 동형이라 유지, 라벨·효과만) /
#     "recon"(다음 구간 숨은 요소 표시 · 재정의 2026-08-21) / ""(탈출 종착 = 없음).
# 지급은 GameState.on_stage_clear, 표시는 RouteMap(카드 한 줄 + 우측 패널).
const REWARD_TYPE_LABELS: Dictionary = {
	"xp": "경험치",
	"record": "회복",
	"recon": "정찰",
	"": "-",
}

static func reward_type_label(t: String) -> String:
	return str(REWARD_TYPE_LABELS.get(t, "-"))

# 그곳에서 케이블을 끊어 빼앗을 수 있는 장치. 라우트의 "device" 를 카드에 적는 이름이다(MapPieces.choice).
const DEVICE_LABELS: Dictionary = {
	"gun": "포탑", "beam": "탐조등", "scan": "스캔 빔", "lamps": "조명", "train": "열차", "steam": "증기", "spark": "전기", "weight": "화물 추",
}

# 방에 접속함이 아직 없는 곳은 빈 글자를 준다. 카드가 없는 것을 약속하지 않게 한다.
# "lent" 가 적힌 곳은 그 장치를 맡겼던 판에서만 되찾을 것이 있다. 끊은 판에는 접속함 대신 레버가 있다(CutMine).
static func device_label(route: Dictionary) -> String:
	if route.get("lent", false) == true and int(GameState.held.get(str(route["device"]), 0)) != 1:
		return ""
	return str(DEVICE_LABELS.get(str(route.get("device", "")), "")) if MapData.cabled(str(route.get("id", ""))) else ""

# VEIL 추천. 플레이어의 실제 수행(GameState.competence_tier)과 현재 필요(체력 소모 여부)에
# 반응해 맵을 고르고, 사유는 짧은 대사(REC_REASON)로 돌려준다. 우선순위:
#   ① first(첫 스테이지) / struggling(고전) → 안전(가장 낮은 risk). 상태가 나쁘면 종류보다 생존.
#      카드의 위험이 모두 같으면 안전으로는 고를 수 없으므로 ②로 넘어간다.
#   ② 체력이 깎인 채로 들어갈 방 + 풀에 record(회복) 루트 존재 → 그 루트(동종 여럿이면 저위험).
#   ③ skilled(능숙) → 최고 risk. 클리어 경험치만 보면 위험 2에 경험치인 방(4)이 위험 3에 정찰인 방(3)보다 많다.
#      그래서 까닭으로 경험치를 말해도 되는지는 _pays_more 가 카드와 견주어 정한다.
#   ④ steady(무난) → 중간 risk(2 선호, 없으면 저위험).
# hidden / challenge 루트는 항상 제외. 사유 대사는 종결어미 단조 회피(어투 규칙).
# 어투 밴드 스윕(2026-08-21): 기본 = 중립 보고체, warm 밴드는 REC_REASON_WARM(부드러운 변형).
# "first"는 데이터 없는 첫 스테이지 전용이라 항상 cold · warm 풀 불필요.
const REC_REASON: Dictionary = {
	"dark": [
		"불이 꺼진 곳에서는 제가 경비보다 잘 봅니다. 이 길이라면 제가 가장 잘 도울 수 있습니다.",
	],
	"first": [
		"처음이니 쉬운 쪽을 권하겠습니다.",
		"이쪽이 제일 덜 위험합니다.",
		"몸 풀기에는 이쪽이 낫습니다.",
	],
	"struggling": [
		"방금 많이 맞으셨습니다. 이쪽이 그나마 덜 위험합니다.",
		"무리할 때가 아닙니다. 위험도가 낮은 쪽으로 골랐습니다.",
		"이번에는 쉬어 가는 셈 치십시오. 덜 위험한 쪽입니다.",
	],
	"record": [
		"체력이 깎여 있습니다. 이 길을 지나면 한 칸 찹니다.",
		"지금 체력으로는 다음이 걱정됩니다. 채울 수 있는 길로 가십시오.",
		"이쪽을 지나면 체력이 한 칸 채워집니다.",
	],
	"skilled": [
		"지금 실력이면 험한 길도 됩니다. 여기가 얻는 것도 많습니다.",
		"쉬운 길은 이제 심심하실 겁니다. 이쪽이 경험치를 더 줍니다.",
		"위험한 만큼 경험치가 많습니다. 지금이면 해 볼 만합니다.",
	],
	"steady": [
		"이쪽을 권하겠습니다. 위험도가 중간쯤 됩니다.",
		"무난하게 가려면 이쪽입니다.",
		"저라면 이쪽으로 가겠습니다.",
	],
	# 위험을 들어 권할 수 없는 지도에서는 그 방의 보상을 든다(_pick_rec_reason). 이름은 "pay_" 뒤에 reward_type 을 붙인 것이다.
	"pay_xp": [
		"이쪽 보상은 경험치입니다. 레벨을 미리 올려 두면 나중에 편합니다.",
		"갈수록 적이 강해집니다. 경험치를 챙길 수 있는 쪽으로 가십시오.",
		"저라면 이쪽으로 가겠습니다.",
	],
	"pay_recon": [
		"이쪽을 정찰해 두면, 다음에는 제가 숨은 보급품까지 표시할 수 있습니다.",
	],
	"pay_record": [
		"여기서는 다치셔도 나올 때 체력이 한 칸 찹니다.",
	],
}
const REC_REASON_WARM: Dictionary = {
	"dark": [
		"불이 꺼진 곳에서는 제가 경비보다 잘 봐요. 이 길이라면 제가 가장 잘 도울 수 있습니다.",
	],
	"struggling": [
		"방금 많이 맞으셨잖아요. 이쪽이 그나마 덜 위험해요.",
		"무리할 때가 아니라서, 덜 위험한 쪽으로 골랐어요.",
		"이번엔 쉬어 가는 셈 치죠. 덜 위험한 쪽이에요.",
	],
	"record": [
		"체력이 깎여 있네요. 이 길을 지나면 한 칸 차요.",
		"지금 체력으로는 다음이 걱정돼요. 채울 수 있는 길로 가시죠.",
		"이쪽을 지나면 체력이 한 칸 채워져요.",
	],
	"skilled": [
		"지금 실력이면 험한 길도 돼요. 여기가 얻는 것도 많고요.",
		"쉬운 길은 이제 심심하실걸요. 이쪽이 경험치를 더 줘요.",
		"위험하긴 한데 경험치가 많아요. 지금이면 해 볼 만하죠.",
	],
	"steady": [
		"이쪽을 권할게요. 위험도가 중간쯤 돼요.",
		"무난하게 가려면 이쪽이에요.",
		"저라면 이쪽부터 가요.",
	],
	"pay_xp": [
		"이쪽 보상은 경험치예요. 레벨을 미리 올려 두면 나중에 편합니다.",
		"갈수록 적이 강해지네요. 경험치를 챙길 수 있는 쪽으로 가세요.",
		"저라면 이쪽부터 가요.",
	],
	"pay_recon": [
		"이쪽을 정찰해 두면, 다음에는 제가 숨은 보급품까지 표시할 수 있어요.",
	],
	"pay_record": [
		"여기서는 다치셔도 나올 때 체력이 한 칸 차요.",
	],
}

static func choose_veil_recommendation(pool: Array) -> String:
	var pair: Dictionary = choose_veil_recommendation_with_reason(pool)
	return str(pair.get("id", ""))

# dark 는 이 판에서 처음 만나는 불 꺼진 방이다(MapData.first_dark). VEIL 의 눈이 가장 쓸모 있는 곳이므로 위험이나 체력보다 먼저 권한다.
# 한 번 지나갔으면 다른 방과 똑같이 견준다.
static func choose_veil_recommendation_with_reason(pool: Array, dark: String = "") -> Dictionary:
	if dark != "":
		return {"id": dark, "reason": _reason_line("dark", "dark")}
	var candidates: Array = []
	for r in pool:
		var route: Dictionary = r
		if route.get("hidden", false):
			continue
		if route.get("challenge", false):
			continue
		candidates.append(route)
	if candidates.is_empty():
		if pool.size() > 0:
			return {"id": pool[0].get("id", ""), "reason": ""}
		return {"id": "", "reason": ""}
	# 후보가 하나뿐인 배타 스테이지(lab s8 · core_recovery s13 · escape s14)엔 고를 게 없다 ·
	# 실력 기반 사유가 강제 진행 맵에 붙으면 모순(사용자 보고 2026-08-12). reason을 비우면
	# RouteMap이 ★추천 대신 그 맵 고유 veil_comment를 보여준다.
	if candidates.size() == 1:
		return {"id": candidates[0].get("id", ""), "reason": ""}
	# 모드 · 데이터 없으면 first(첫 스테이지), 아니면 실력 tier.
	var mode: String = GameState.competence_tier()
	if GameState.recent_stage_hits.is_empty():
		mode = "first"
	# ① 안전 우선 · 고전 중이거나 첫 판이면 종류를 따지지 않고 가장 수월한 길.
	var span: Vector2i = _risk_span(pool)
	if (mode == "first" or mode == "struggling") and span.x < span.y:
		return _urge(_pick_by_risk(candidates, 1), mode, pool)
	# ② 필요 기반 · 체력이 깎였고 채울 길이 있으면 그쪽. VEIL이 플레이어 상태를 읽고
	#    권하는 그림(관측 프레임과 정합).
	if entry_hp() < GameState.effective_max_hp():
		var rec_routes: Array = []
		for c in candidates:
			if str((c as Dictionary).get("reward_type", "")) == "record":
				rec_routes.append(c)
		if not rec_routes.is_empty():
			return _urge(_pick_by_risk(rec_routes, 1), "record", pool)
	# ③ 능숙하면 가장 위험한 방. 위험이 같으면 경험치 방을 먼저 고른다.
	if mode == "skilled":
		var best: Dictionary = candidates[0]
		var best_s: float = -INF
		for c in candidates:
			var route: Dictionary = c
			var s: float = float(route.get("risk", 0)) * 10.0
			if str(route.get("reward_type", "")) == "xp":
				s += 1.0
			if s > best_s:
				best_s = s
				best = route
		return _urge(best, mode, pool)
	# ④ 무난 · 중간 위험(2) 선호, 없으면 낮은 쪽.
	var mid: Array = []
	for c in candidates:
		if int((c as Dictionary).get("risk", 0)) == 2:
			mid.append(c)
	var pool2: Array = mid if not mid.is_empty() else candidates
	return _urge(_pick_by_risk(pool2, 1), mode, pool)

# 다음 방에 들어설 때의 체력. 막이 바뀌면 가득 찬 채로 들어간다. Stage._ready 와 같은 규칙이고, 둘이 같은지는 RuleSmoke 의 map_hearts 가 본다.
# 지도의 하트와 VEIL 의 추천이 함께 쓴다. 앞 막에서 깎인 체력을 보고 회복을 권하면 가득 찬 하트와 어긋난다.
static func entry_hp() -> int:
	if GameState.story_mode or GameState.playground_active or GameState.is_act_start(GameState.current_stage):
		return GameState.effective_max_hp()
	return mini(GameState.player_hp, GameState.effective_max_hp())

# 카드에 적힌 위험 가운데 가장 낮은 것과 가장 높은 것. 숨은 방은 물음표로 적히므로 세지 않는다.
static func _risk_span(pool: Array) -> Vector2i:
	var span: Vector2i = Vector2i(99, 0)
	for r in pool:
		var route: Dictionary = r
		if not bool(route.get("hidden", false)):
			span = Vector2i(mini(span.x, int(route.get("risk", 0))), maxi(span.y, int(route.get("risk", 0))))
	return span

# 이 방이 더 쉬운 방보다 경험치를 더 주고, 더 많이 주는 카드가 따로 없는가. 받는 양은 GameState.on_stage_clear 가 정한다.
# 위험도만큼 받고 보상이 경험치면 2를 더 받는다. 회복 방은 체력이 가득할 때 2를, 도전 방은 제때 나왔을 때 4를 더 주므로 견줄 방은 그 값으로 친다.
static func _pays_more(route: Dictionary, pool: Array) -> bool:
	var risk: int = int(route.get("risk", 0))
	var mine: int = risk + (2 if str(route.get("reward_type", "")) == "xp" else 0)
	for r in pool:
		var other: Dictionary = r
		if other == route or bool(other.get("hidden", false)):
			continue
		var most: int = int(other.get("risk", 0)) + (2 if str(other.get("reward_type", "")) in ["xp", "record"] else 0) + (4 if bool(other.get("challenge", false)) else 0)
		if most > mine or (most == mine and int(other.get("risk", 0)) < risk):
			return false
	return true

static func _urge(route: Dictionary, mode: String, pool: Array) -> Dictionary:
	return {"id": route.get("id", ""), "reason": _pick_rec_reason(mode, route, pool)}

# risk 정렬 픽 · dir 1 = 최저 위험(동률이면 풀 순서 = 셔플 유지).
static func _pick_by_risk(candidates: Array, dir: int) -> Dictionary:
	var best: Dictionary = candidates[0]
	for c in candidates:
		var route: Dictionary = c
		if dir * int(route.get("risk", 0)) < dir * int(best.get("risk", 0)):
			best = route
	return best

# 위험을 견주는 까닭은 카드의 위험이 서로 다르고, 권하는 방이 그 말대로 가장 낮거나(first, struggling) 가장 높거나(skilled) 가운데(steady)일 때만
# 댄다. skilled 의 까닭은 경험치를 더 받는다는 말이므로 카드의 보상까지 맞아야 한다. 맞지 않으면 그 방의 보상을 까닭으로 든다.
static func _pick_rec_reason(mode: String, route: Dictionary, pool: Array) -> String:
	var span: Vector2i = _risk_span(pool)
	var key: String = mode
	var claim: int = int({"first": span.x, "struggling": span.x, "skilled": span.y, "steady": 2}.get(mode, 0))
	if mode != "record" and (span.x == span.y or int(route.get("risk", 0)) != claim or (mode == "skilled" and not _pays_more(route, pool))):
		key = "pay_" + str(route.get("reward_type", ""))
	return _reason_line(key, mode)

# 가까워진 뒤에는 그 말투로 적은 줄을 쓴다. 없으면 처음 말투로 한다.
static func _reason_line(key: String, mode: String) -> String:
	var arr: Array = []
	if GameState.veil_register_band() == "warm":
		arr = REC_REASON_WARM.get(key, [])
	if arr.is_empty():
		arr = REC_REASON.get(key, REC_REASON[mode])
	return str(arr[randi() % arr.size()])

# id로 ALL_ROUTES에서 맵 정보를 찾는다. 진행 시각화(RouteMap 노드맵)에서 지나온 경로 표시에 사용.
static func get_route_by_id(rid: String) -> Dictionary:
	for r in ALL_ROUTES:
		var route: Dictionary = r
		if str(route.get("id", "")) == rid:
			return route
	return {}

# 지도에 나오지 않는 본편의 방. 막 2의 마지막 장소에 이어진다(GameState.enter_dock).
const OFF_MAP: Array = [{"id": "route_dock", "name": "지하 승강장", "tags": [], "risk": 1, "available_stages": [5]}]

# 본편에 있는 방 모두. 방을 하나씩 열어 보는 도구들이 쓴다.
static func every_place() -> Array:
	return ALL_ROUTES + OFF_MAP

# 지금 서 있는 방의 이름. 튜토리얼처럼 장소가 없으면 빈 글이다.
static func place_name(rid: String) -> String:
	for r: Dictionary in every_place():
		if str(r["id"]) == rid:
			return str(r["name"])
	return ""

# id → 표시용 맵 이름. 스토리 모드면 override 명칭(예: route_escape="최종 탈출")을 반영한다.
static func name_for_id(rid: String) -> String:
	var route: Dictionary = get_route_by_id(rid)
	if route.is_empty():
		return "?"
	if GameState.story_mode:
		route = _apply_story_overrides(route)
	return str(route.get("name", "?"))
