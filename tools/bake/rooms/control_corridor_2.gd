extends RefCounted

# 통제 회랑의 셋째 방(3막). 핵심부로 들어가는 검증 게이트 앞이다. 복도의 천장이 게이트로 갈수록 낮아지다가, 게이트 앞에서 트인다.
#   왼쪽    어두운 복도. 드나드는 사람을 대조하던 책상 둘이 벽에 붙어 있다
#   가운데  벽이 앞으로 나와 목이 좁아진다
#   게이트  둥근 게이트에서 문짝을 빼냈지만 구멍은 쇠창살이 막고 있다. 안쪽은 불이 꺼져 어둡다. 갈 수 있는 문은 오른쪽 끝의 것 하나다
#   오른쪽  빼낸 문짝이 레일을 따라 옆으로 굴러가 서 있다. 노란 선이 그어진 바닥을 천장등이 비추고, 오른쪽 끝의 문으로 갈수록 밝다
# 바닥 밑에는 문짝을 굴리는 긴 축과 전동기가 있다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsFacility._control_exit)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const WatchParts: GDScript = preload("res://tools/bake/parts/Watch.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const THICK: float = 58.0           # 바닥판의 두께
const UP: float = -300.0            # 짓는 가장 높은 곳
const WALL: float = -330.0          # 뒷벽
const NECK: float = -214.0          # 앞으로 나온 목의 앞면
const END: float = 2618.0           # 나가는 문이 달린 끝 벽의 왼쪽 면
const GATE: Vector3 = Vector3(1990.0, 368.0, 200.0)      # 둥근 게이트의 가운데와 앞테의 안쪽 반지름
# 천장 [왼쪽, 오른쪽, 아랫면]. 게이트로 갈수록 낮아지다가 게이트 앞에서 트인다
const LIDS: Array = [[-400.0, 480.0, 104.0], [480.0, 960.0, 124.0], [960.0, 1400.0, 148.0], [1400.0, 1700.0, 172.0], [1700.0, 3080.0, 88.0]]

# 빛 묶음(비트)
enum G { HALL = 1, LAMP = 4, DOOR = 8, LOW = 16, FILL = 32 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_control_corridor", 2)
var gy: float = MapData.ground_y(map)
var foot: float = gy - WatchParts.SOLE
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.LAMP | G.LOW,
		"fog": 0.00015, "fog_g": 0.35, "amb": Vector4(0.0026, 0.0030, 0.0043, 0.024),
		"fog_tint": Vector4(0.92, 1.0, 1.22, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.2, "spp": 80, "together": 0.0050},
		"mid": {"scale": 1.2, "spp": 80, "together": 0.0035},
		"near": {"scale": 1.5, "spp": 90},
		"low": {"scale": 1.0, "spp": 80},
	}

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + THICK, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = WatchParts.new(kit)
	_in("near")
	ground = p.ground(map, WALL - 4.0, EDGE, {"drain": false, "thick": THICK, "top": {"mat": Kit.M.STEEL, "tint": Color(0.215, 0.228, 0.274), "b": Vector4(-0.9, 0.0, 0.0, 0.0), "seed": 29, "takes": true}, "face": {"tint": WatchParts.NAVY}})
	c.tiles(ground, map, WALL, EDGE, [118.0, 402.0, 812.0, 1090.0, 1398.0, 1702.0, 2246.0, 2520.0], [-168.0])
	_wall()
	_gate()
	_desks()
	_roof()
	_decks()
	_in("near")
	placed = c.close_end(map, "control_corridor_2", ground, G.DOOR, WALL, 88.0, WatchParts.SLATE)
	_lights()
	c.gearway(map, G.LOW, G.FILL, {"thick": THICK, "motor": [1330.0, 1560.0], "shaft": 2480.0, "rests": [1690.0, 2010.0, 2290.0], "gears": [[2396.0, 44.0, 22], [2466.0, 26.0, 13]],
		"piers": [-60.0, 330.0, 905.0, 1235.0, 1850.0, 2570.0], "lamps": [[180.0, 60.0], [760.0, 80.0], [1420.0, 80.0], [2160.0, 110.0], [2440.0, 130.0]]})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _hide(tint: float = 1.0, seed_: int = 21) -> Dictionary:
	return {"tint": WatchParts.NAVY * tint, "r": 0.6, "seed": seed_, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true}

# 그 x 의 천장 높이
func _lid(x: float) -> float:
	for e in LIDS:
		if x < float(e[1]):
			return float(e[2])
	return 88.0

# ── 벽 ────────────────────────────────────────────────────

func _wall() -> void:
	_in("mid")
	c.sheath(34.0, 1420.0, WALL - 6.0, [
		[96.0, 300.0, [232.0, 560.0, 786.0, 1074.0, 1330.0]],
		[300.0, 456.0, [330.0, 640.0, 930.0, 1240.0]],
		[456.0, foot, [180.0, 520.0, 850.0, 1150.0]]], WatchParts.SLATE, 6.0)
	k.letters("name", Vector3(1196.0, 236.0, WALL), 40.0, Kit.F.WALL, Color(0.520, 0.560, 0.660), 0.86)
	k.letters("check", Vector3(1196.0, 284.0, WALL), 27.0, Kit.F.WALL, Color(0.450, 0.484, 0.572), 0.84)
	# 앞으로 나온 목
	k.solid(Vector3(1400.0, 172.0 + WatchParts.SOLE, WALL - 2.0), Vector3(1700.0, foot, NECK - 8.0), Kit.M.PLAIN, {"tint": WatchParts.SLATE * 0.9, "r": 0.8, "seed": 25, "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": true}, {"sides": "lr"})
	c.sheath(1406.0, 1694.0, NECK - 8.0, [[180.0, 330.0, [1540.0]], [330.0, 500.0, [1492.0, 1620.0]], [500.0, foot, [1560.0]]], WatchParts.SLATE, 6.0)
	# 게이트 오른쪽의 벽
	c.sheath(2300.0, END + 40.0, WALL - 6.0, [[90.0, 330.0, [2470.0]], [330.0, foot, [2400.0, 2560.0]]], WatchParts.SLATE, 6.0)
	_in("near")
	k.solid(Vector3(-400.0, 104.0 + WatchParts.SOLE, WALL - 40.0), Vector3(40.0, foot, -60.0), Kit.M.PLAIN, _hide(1.8), {"sides": "r"})

# ── 게이트와 빼낸 문짝 ────────────────────────────────────

func _gate() -> void:
	_in("far")
	c.iris(GATE.x, GATE.y, WALL, GATE.z, [1696.0, 2302.0, 88.0 + WatchParts.SOLE, foot], {"core": 0.0, "glow": 0.0, "line": 0.0, "rams": [-154.0, -128.0, -52.0, -26.0]})
	c.grille(GATE.x, GATE.y, WALL + 8.0, GATE.z)
	_in("mid")
	for i in 3:      # 문턱으로 오르는 계단
		k.solid(Vector3(1886.0, 568.0 + 10.6 * float(i), WALL + 20.0), Vector3(2094.0, foot, -276.0 + 26.0 * float(i)), Kit.M.PLAIN, {"tint": WatchParts.SLATE * 1.1, "r": 1.0, "takes": false}, {"sides": "tlr"})
	c.plug(2404.0, foot - 7.0 - 211.0, -286.0, 211.0, WatchParts.SLATE * 0.7)      # 이 문짝도 문으로 보이지 않게 어둡게 칠했다
	k.card(-240.0)      # 문짝이 굴러온 레일
	k.block(Vector3(2110.0, foot - 5.0, -250.0), Vector3(END, foot, -240.0), Kit.M.PLAIN, {"tint": WatchParts.SLATE * 1.3, "r": 0.8, "takes": false})
	k.uncard()

# ── 대조 책상 ─────────────────────────────────────────────

func _desks() -> void:
	_in("mid")
	c.console(452.0, 676.0, foot, -186.0, {"group": G.LAMP, "legs": [[458.0, 36.0], [636.0, 34.0]], "sets": [[528.0, 24.0, 0.45, 6], [596.0, 21.0, 0.0, 0]], "keys": [[620.0, 5]]})
	c.console(1108.0, 1322.0, foot, -186.0, {"group": G.LAMP, "legs": [[1114.0, 34.0], [1282.0, 34.0]], "sets": [[1182.0, 22.0, 0.0, 0], [1246.0, 25.0, 0.5, 1]], "keys": [[1124.0, 5]]})
	c.seat(556.0, foot, -140.0, -22.0)
	c.seat(1222.0, foot, -132.0, 150.0)

# ── 천장과 발판 ───────────────────────────────────────────

func _roof() -> void:
	_in("near")
	for i in LIDS.size():
		var e: Array = LIDS[i]
		k.solid(Vector3(float(e[0]), 80.0, WALL - 44.0), Vector3(float(e[1]), float(e[2]), EDGE), Kit.M.PLAIN, _hide(1.3 + 0.1 * float(i % 2), 31 + i), {"sides": "b" + ("l" if i > 0 and float(LIDS[i - 1][2]) < float(e[2]) else "") + ("r" if i < LIDS.size() - 1 and float(LIDS[i + 1][2]) < float(e[2]) else "")})
	c._core(Vector3(-400.0, UP, WALL - 44.0), Vector3(wide + 260.0, 84.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": WatchParts.NAVY * 1.6, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 51})
	for e in [[2630.0, 2790.0, 96.0, 300.0], [2794.0, 2980.0, 96.0, 392.0], [2734.0, 2790.0, 304.0, foot]]:      # 나가는 문이 달린 끝 벽의 판
		c.armor(Vector3(float(e[0]), float(e[2]), -17.0), Vector3(float(e[1]), float(e[3]), -8.0), {"tint": WatchParts.SLATE * 0.8, "sides": "", "cut": 3.0})

func _decks() -> void:
	_in("near")
	for e in c.decks(map):
		var at: Vector3 = e
		c.drive_deck(at.x, at.y, at.z, [_lid(at.x + 24.0), _lid(at.y - 24.0)])

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	p.tube(Vector3(286.0, 111.0, -230.0), 56.0, 66.0, G.LAMP, WatchParts.ICE)
	p.tube(Vector3(1052.0, 155.0, -230.0), 44.0, 56.0, G.LAMP, WatchParts.ICE)
	p.tube(Vector3(1548.0, 179.0, -130.0), 48.0, 46.0, G.LAMP, WatchParts.ICE)
	# 게이트 앞의 천장등 셋. 하나는 창살을 비스듬히 비추고, 둘은 싸움이 벌어지는 바닥만 비춘다. 나가는 문 쪽으로 갈수록 세다
	for e in [[1822.0, 130.0, Vector3(0.30, 1.0, -0.66), 50.0], [2176.0, 700.0, Vector3(0.0, 1.0, 0.0), 43.0], [2474.0, 860.0, Vector3(0.0, 1.0, 0.0), 43.0]]:
		p.plate(Vector3(float(e[0]) - 46.0, 87.0, -84.0), Vector3(float(e[0]) + 46.0, 93.0, -58.0), WatchParts.DUSK * 2.0, 0.3)
		c.lens(Vector3(float(e[0]), 94.0, -71.0), Vector3(42.0, 0.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(0.0, 1.0, 0.0), 1.0, {"group": G.HALL, "col": WatchParts.ICE})
		k.rect_light(Vector3(float(e[0]), 96.0, -71.0), Vector3(40.0, 0.0, 0.0), Vector3(0.0, 0.0, 9.0), e[2], WatchParts.ICE, float(e[1]), 14.0, float(e[3]), G.HALL)
	c.fill(-200.0, wide + 300.0, 170.0, 0.58, {"group": G.FILL, "col": Color(0.88, 1.0, 1.36)})
