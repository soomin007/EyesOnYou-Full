class_name BestiaryData
extends RefCounted

# 적 도감 · 첫 조우 시 BestiaryOverlay가 이 데이터를 카드로 표시.
# id는 scripts/enemy/ 행동 파일의 id와 일치해야 함.

# 도감은 눈에 보이는 행동과 그 신호만 짧게 적는다. 잡는 법은 플레이로 알아가게 둔다(사용자 디자인 방향).
# 굵게 보일 낱말은 BestiaryOverlay._highlight_keywords 에 있고, 여기 적힌 꼴과 똑같아야 한다.
const ENEMIES: Dictionary = {
	"patrol": {
		"name": "정찰병",
		"blurb": "요원을 보면 머리 위에 느낌표가 뜹니다. 거리를 두고 쏘다가 가까이 붙으면 들이받습니다. 쏘기 전에는 노랗게, 들이받기 전에는 붉게 깜빡입니다.",
	},
	"sniper": {
		"name": "저격수",
		"blurb": "붉은 조준선으로 요원을 따라 겨눕니다. 선이 하얗게 변하며 멈추면 곧 쏩니다. 그때 비키면 빗나갑니다.",
	},
	"drone": {
		"name": "드론",
		"blurb": "머리 위로 날아와 폭탄을 떨어뜨립니다. 서 있으면 그 자리에, 달리면 가는 쪽 앞에 떨어집니다. 요원이 뛰어도 따라 올라오지 않습니다.",
	},
	"bomber": {
		"name": "자폭병",
		"blurb": "요원을 보면 달려옵니다. 곁에서 붉게 깜빡이면 곧 터집니다.",
	},
	"shield": {
		"name": "방패병",
		"blurb": "앞에서 쏜 총알은 방패에 튕깁니다. 가까이 가면 방패를 뒤로 당겼다가 밀칩니다. 밀친 직후에는 앞이 빕니다.",
	},
	"grenadier": {
		"name": "유탄병",
		"blurb": "멀리서 유탄을 던집니다. 떨어질 자리가 먼저 바닥에 붉게 나타납니다. 바싹 붙으면 던지지 못하고 물러납니다.",
	},
	"jammer": {
		"name": "방해 장치",
		"blurb": "움직이지 않는 기계입니다. 보랏빛 원 안에서는 VEIL의 표시가 꺼집니다. 부수면 다시 켜집니다.",
	},
	"caller": {
		"name": "호출병",
		"blurb": "싸우지 않고 다른 경비를 부릅니다. 안테나가 올라가면 부르는 중입니다. 그때 잡으면 아무도 오지 않습니다. 불려 온 경비는 잡아도 얻는 것이 없습니다.",
	},
	# 엘리트(라이벌의 군대) · 타입 무관 단일 카드. 첫 조우 시 기반 타입 카드가 우선(Enemy._check_first_encounter).
	"elite": {
		"name": "정예",
		"blurb": "보랏빛 계급장을 달고, 시설 밖에서 신호를 받습니다. 더 빠르고 더 오래 버팁니다. 방패를 든 정예에게는 폭발물도 통하지 않습니다.",
	},
}

static func get_data(id: String) -> Dictionary:
	return ENEMIES.get(id, {})

# 도감에 있는 이름 전부. 검사 도구가 첫 조우 카드를 이미 본 것으로 칠 때 쓴다. 카드가 뜨면 게임이 멈춘다.
static func all_ids() -> Array:
	return ENEMIES.keys()
