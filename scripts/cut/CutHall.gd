class_name CutHall
extends CutStage

# 첫 방, 환승홀. 천장에서 내려온 기둥 둘에 포탑이 하나씩 달려 있다.
# 첫째는 앞에서 끊는다. 지붕에 올라 포탑의 총알을 피하며 접속함을 쏘면, 포탑이 바로 밑의 무리를 쓸어 버린다.
# 둘째는 뒤에서 끊는다. 방패병이 아랫길을 막고 포탑이 그 뒤에서 거든다. 지붕으로 돌아가 접속함을 끊으면 포탑이 방패병의 등을 쏜다.

const ROOF: float = 208.0                # 두 열차의 지붕
const GUN: float = 31.0                  # 발에서 총구까지
const CEILING: float = -74.0             # 케이블이 지나는 높이

var guns: Array[CutGun] = []
var _late: bool = false

func place() -> bool:
	put("patrol", Vector2(560.0, 420.0), {"face": 1})                            # 처음 만나는 경비. 등을 보이고 섰다
	put("patrol", Vector2(820.0, ROOF), {"face": -1, "post": true})              # 첫 지붕
	for x: float in [1215.0, 1262.0, 1308.0]:                                    # 첫 포탑 밑의 무리
		put("patrol", Vector2(x, 420.0), {"face": -1})
	put("shield", Vector2(1590.0, 420.0), {"face": -1})                          # 아랫길을 막은 방패와 그 뒤의 무리
	for x: float in [1670.0, 1735.0, 1800.0]:
		put("patrol", Vector2(x, 420.0), {"face": -1})
	put("sniper", Vector2(1940.0, ROOF), {"face": -1, "post": true})
	return true

func furnish() -> void:
	_pole(1150.0, 112.0, 0.0)
	_pole(2130.0, 318.0, PI)
	say("start", "이 시설의 설비는 누가 케이블로 움직이고 있습니다. 보랏빛이 흐르면 곧 움직입니다.", 4.6)

func _pole(x: float, gun_y: float, look: float) -> void:
	var plug := Vector2(x, ROOF - GUN)
	var g: CutGun = CutGun.of(self, Vector2(x, gun_y), plug, [Vector2(2760.0, CEILING), Vector2(x + 26.0, CEILING), Vector2(x + 8.0, CEILING + 16.0)], look)
	guns.append(g)
	add_box(g.box)

func on_taken(what: Node2D) -> void:
	if what == guns[0]:
		say("taken", "포탑을 이어받았습니다. 이제 경비를 쏩니다.", 3.2, true)
	else:
		say("taken2", "방패병은 등이 비어 있습니다. 포탑으로 쏘겠습니다.", 3.2, true)

func run(_delta: float) -> void:
	var p: Player = agent()
	if p.global_position.x > 420.0:
		say("aim", "기둥에 달린 접속함을 쏘아 케이블을 끊으십시오. 지붕에 오르면 맞힐 수 있습니다.", 4.6)
	if guns[1].ours and not _late and p.global_position.x > 2060.0:
		_late = true
		for x: float in [2540.0, 2580.0]:
			put("patrol", Vector2(x, 419.0))
