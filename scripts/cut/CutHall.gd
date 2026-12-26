class_name CutHall
extends CutStage

# 첫 방, 환승홀. 천장에서 내려온 기둥 둘에 포탑이 하나씩 달려 있다.
# 첫째는 앞에서 끊는다. 지붕에 올라 포탑의 총알을 피하며 접속함을 쏘면, 포탑이 바로 밑의 무리를 쓸어 버린다.
# 둘째는 뒤에서 끊는다. 방패병이 아랫길을 막고 포탑이 그 뒤에서 거든다. 지붕으로 돌아가 접속함을 끊으면 포탑이 방패병의 등을 쏜다.

const ROOF: float = 208.0                # 두 열차의 지붕
const GUN: float = 31.0                  # 발에서 총구까지
const CEILING: float = -74.0             # 케이블이 지나는 높이
const HANGERS: Array = [1246.0, 1428.0, 1662.0, 1846.0, 2068.0, 2262.0, 2470.0, 2672.0]      # 케이블을 천장에 매단 자리. 고르게 놓지 않는다

const LOW_T: float = 8.0                 # 아랫길에서 이만큼 끊지 못하고 있으면 지붕에서 쏘라고 알려 준다

var guns: Array[CutGun] = []
var _late: bool = false
var _low: float = 0.0                    # 접속함을 앞에 두고 아랫길에 머문 시간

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
	_pole(1150.0, 112.0, 0.0, CEILING)
	_pole(2130.0, 318.0, PI, CEILING - 11.0)
	say("start", "저 포탑은 케이블로 조종됩니다. 기둥에 달린 접속함을 쏘십시오.", 3.2)

# high 는 이 포탑의 케이블이 천장 밑을 지나는 높이다. 두 케이블이 나란히 가는 자리에서 겹치지 않게 조금 띄운다
func _pole(x: float, gun_y: float, look: float, high: float) -> void:
	var plug := Vector2(x, ROOF - GUN)
	var rods: Array = HANGERS.filter(func(at: float) -> bool: return at > x + 60.0)
	var g: CutGun = CutGun.of(self, Vector2(x, gun_y), plug, [Vector2(2760.0, high), Vector2(x + 26.0, high), Vector2(x + 8.0, high + 16.0)], look, rods)
	guns.append(g)
	add_box(g.box)

func points_at(b: CutBox) -> bool:
	return b == guns[0].box and saying("start")

func on_taken(what: Node2D) -> void:
	if what == guns[0]:
		say("taken", "포탑을 이어받았습니다.", 1.8, true)

# 들어서자마자 무엇을 쏘면 되는지 말하고, 첫 포탑을 이어받아 조용해지면 장치를 움직이는 쪽의 이야기를 한다. 그 밖에는 막혀 있을 때에만 말한다.
# 케이블에 흐르는 빛과 방패병의 등처럼 보면 아는 것까지 말했더니 "너무 열심히 알려주고, 쓸데없는 대사도 많다"는 말을 들었다(2026-12-26).
func run(delta: float) -> void:
	var p: Player = agent()
	var first: CutGun = guns[0]
	_low = _low + delta if _under_box(p) else 0.0
	if _low > LOW_T and not speaking():
		say("roof", "열차 지붕에 올라가면 접속함을 맞힐 수 있습니다.", 3.2)
	if first.ours and not speaking() and _calm(p):
		say("who", "누군가 케이블로 이 시설의 장치를 움직이고 있습니다.", 3.6)
	if guns[1].ours and not _late and p.global_position.x > 2060.0:
		_late = true
		for x: float in [2540.0, 2580.0]:
			put("patrol", Vector2(x, 419.0))

# 아직 끊지 않은 접속함을 앞에 두고 지붕보다 낮은 데에 서 있는가.
func _under_box(p: Player) -> bool:
	if p.global_position.x < 420.0 or p.global_position.y < ROOF + 40.0:
		return false
	return guns.any(func(g: CutGun) -> bool: return not g.box.done and absf(g.box.home.x - p.global_position.x) < 640.0)

# 요원 가까이에 싸울 적이 없고 요원을 겨누는 포탑도 없는가.
func _calm(p: Player) -> bool:
	if guns.any(func(g: CutGun) -> bool: return not g.ours and g.st != CutGun.S.WATCH):
		return false
	return not foes().any(func(e: Enemy) -> bool: return e.on_screen() and e.global_position.distance_to(p.global_position) < 460.0)
