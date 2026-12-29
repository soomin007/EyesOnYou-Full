class_name BestiaryData
extends RefCounted

# 적의 이름. id 는 scripts/enemy/ 의 행동 파일이 갖는 id 와 같다.
# 화면 밖의 적을 알리는 말(VeilSight)과 쓰러진 화면의 사망 원인(Death)에 쓴다.
# 처음 마주친 적을 두고 하는 말은 VeilDialogue.FIRST_SIGHT, 쓰러진 다음에 하는 말은 VeilDialogue.DEATH_TIP 에 있다.

const ENEMIES: Dictionary = {
	"patrol": "정찰병", "ace": "조준병", "sniper": "저격수", "drone": "드론", "bomber": "자폭병", "shield": "방패병",
	"grenadier": "유탄병", "jammer": "방해 장치", "caller": "통신병", "elite": "정예병",
}

static func title(id: String) -> String:
	return str(ENEMIES.get(id, ""))

static func all_ids() -> Array:
	return ENEMIES.keys()
