extends RefCounted

# 함정 통로의 첫 방(2막). 산을 파고 지은 방폭 시설의 문간이다. 요원은 이쪽으로 열린 두꺼운 문을 지나 들어왔다.
#   왼쪽    천장까지 닿는 방폭문 한 짝이 이쪽으로 열려 있다. 그 너머는 짧은 앞방이고, 끝에 똑같은 문이 하나 더 닫혀 있다(두 문은 함께 열리지 않는다)
#   가운데  장갑판을 이어 붙인 벽. 벽의 긴 틈 너머로 탄띠가 레일을 타고 지나간다
#   오른쪽  벽이 두 번 앞으로 나오고 천장이 내려온다. 판이 좁고 두꺼워지면서 틈이 깊은 총안이 된다
# 빛은 벽 밑동의 유도등에서만 온다. 낮은 등이 벽을 아래에서 위로 훑어 판의 두께가 드러나고, 천장으로 갈수록 어둡다.
# 바닥 밑은 이 건물을 바위 위에 얹은 용수철이다. 문이 닫힌 채 밖에서 폭발이 나도 건물이 통째로 흔들리고 만다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsHazard._gauntlet_entry)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Armor: GDScript = preload("res://tools/bake/parts/Armor.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const TOP: float = 118.0            # 천장
const CEIL: float = 0.6
const UP: float = -300.0            # 짓는 가장 높은 곳
const END: float = 2418.0           # 나가는 문이 달린 끝 벽의 왼쪽 면
const A: float = -580.0             # 방폭문이 난 뒷벽의 앞면
const B: float = -470.0             # 거기서 한 걸음 나온 벽
const C: float = -350.0             # 두 걸음
const D: float = -230.0             # 세 걸음. 오른쪽 끝이다
const OPEN := Rect2(318.0, 142.0, 300.0, 462.0)       # 방폭문이 난 자리
const FAR: float = -1060.0          # 앞방의 끝
const HINGE := Vector2(310.0, -562.0)      # 문짝의 경첩(x, z)
const SWING: float = 112.0          # 문짝이 열린 각도
const LEAF: float = 300.0           # 문짝의 너비
const PINS: Array = [186.0, 262.0, 338.0, 414.0, 490.0, 552.0]
const SLOTS: Array = [Rect2(902.0, 322.0, 182.0, 66.0), Rect2(1580.0, 318.0, 142.0, 62.0), Rect2(2150.0, 324.0, 116.0, 58.0)]
const RIBS: Array[Vector2] = [Vector2(634.0, 712.0), Vector2(1200.0, 1300.0), Vector2(1838.0, 1962.0)]      # 벽을 칸으로 나누는 강철 늑골. 뒤로 갈수록 두껍다
const FRONT: float = -104.0         # 늑골의 앞면
# 벽 밑동의 유도등 [가운데의 x, 벽의 앞면, 반 길이, 세기]. 칸마다 하나나 둘이고 밝기가 다르다
const GUIDES: Array = [[806.0, B + 16.0, 66.0, 0.9], [1152.0, B + 22.0, 26.0, 0.35], [1374.0, C + 34.0, 62.0, 1.0], [1704.0, C + 48.0, 34.0, 0.45], [2032.0, D + 52.0, 60.0, 0.75], [2262.0, D + 72.0, 28.0, 0.35]]

# 빛 묶음(비트)
enum G { GUIDE = 1, HALL = 2, SLOT = 4, DOOR = 8, LOW = 16, FILL = 32, WASH = 64 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_gauntlet", 0)
var gy: float = MapData.ground_y(map)
var foot: float = gy - Armor.SOLE
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.GUIDE | G.HALL | G.LOW,
		"fog": 0.00070, "fog_g": 0.40, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.0, "spp": 96, "together": 0.010, "fog": 0.00030},
		"mid": {"scale": 1.2, "spp": 80, "together": 0.0035},
		"near": {"scale": 1.55, "spp": 90},
		"low": {"scale": 1.0, "spp": 80},
	}

func beams() -> Array:
	# 유도등 위로 부채처럼 퍼지는 빛. 가라앉힌 배경에서도 등이 등으로 보이게 하는 몫이다. 등마다 제 깊이에 두고, 앞의 늑골과 발판은 보지 않고 굽는다
	var out: Array = []
	for i in GUIDES.size():
		var e: Array = GUIDES[i]
		var wall: float = float(e[1])
		out.append({"name": "guide%d" % i, "from": Vector3(float(e[0]), foot - 28.0, wall + 41.0), "to": Vector3(float(e[0]), foot - 290.0, wall + 34.0), "wide": rad_to_deg(atan((float(e[2]) + 80.0) / 262.0)) / 1.12,
			"stop": wall, "near": wall + 80.0, "behind": wall + 76.0, "eye": clampf(float(e[0]), 640.0, wide - 640.0), "fog": 0.0030, "fog_lights": G.GUIDE, "order": [[wall + 62.0, 1.0]], "soft": [90.0, 4.0, 46.0]})
	return out

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Armor.new(kit)
	_in("near")
	_floor()
	_walls()
	_plates()
	_hall()
	_door()
	_belt()
	_decks()
	_in("near")
	placed = c.close_end(map, "gauntlet_0", ground, G.DOOR, D, TOP, Armor.PLATE)
	_wear()
	_lights()
	c.springs(map, G.LOW, G.FILL, {
		"springs": [[96.0, -70.0], [182.0, -70.0], [420.0, -210.0], [506.0, -210.0], [664.0, -66.0], [1012.0, -72.0], [1098.0, -72.0], [1184.0, -72.0], [1420.0, -230.0], [1636.0, -68.0], [1722.0, -68.0], [1960.0, -200.0], [2046.0, -200.0], [2132.0, -200.0], [2330.0, -70.0], [2560.0, -70.0], [2646.0, -70.0]],
		"girders": [139.0, 463.0, 664.0, 1098.0, 1420.0, 1679.0, 2046.0, 2330.0, 2603.0],
		"lamps": [[300.0, 60.0, -300.0], [860.0, 24.0, -140.0], [1300.0, 90.0, -320.0], [1840.0, 40.0, -120.0], [2230.0, 70.0, -330.0]]})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _hide(tint: float = 1.0, seed_: int = 21) -> Dictionary:
	return {"tint": Armor.HULL * tint, "r": 0.6, "seed": seed_, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true}

# ── 껍데기 ────────────────────────────────────────────────

func _floor() -> void:
	ground = p.ground(map, A, EDGE, {"drain": false, "top": {"mat": Kit.M.STEEL, "tint": Color(0.196, 0.246, 0.226), "b": Vector4(-0.9, 0.0, 0.0, 0.0), "seed": 9, "takes": true}})
	c.deckplates(ground, map, A, EDGE, [64.0, 300.0, 676.0, 902.0, 1244.0, 1410.0, 1690.0, 1874.0, 2190.0, 2366.0], [-170.0, -372.0])

func _walls() -> void:
	# 왼쪽 끝 벽. 두께가 다른 판 세 장을 덧댔다
	k.solid(Vector3(-400.0, TOP + CEIL, A - 50.0), Vector3(40.0, foot, -60.0), Kit.M.PLAIN, _hide(1.6), {"sides": "r"})
	for e in [[-250.0, -64.0, 14.0], [-404.0, -254.0, 8.0], [-576.0, -408.0, 18.0]]:
		k.solid(Vector3(40.0, TOP + 8.0, float(e[0])), Vector3(40.0 + float(e[2]), foot, float(e[1])), Kit.M.PLAIN, {"tint": Armor.PLATE * 0.9, "r": 1.6, "seed": int(-float(e[0])), "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": true}, {"sides": "r"})
	_in("mid")
	var back: int = c.wall_with(40.0, 660.0, TOP + CEIL, gy, A, Kit.M.PLAIN, _hide(1.5), [OPEN], 44.0)
	k.face(back, "r", Vector3(OPEN.position.x - 10.0, OPEN.position.y, A - 44.0), Vector3(OPEN.position.x, gy, A))
	# 벽은 늑골을 지날 때마다 앞으로 나온다
	c.wall_with(646.0, 1262.0, TOP + CEIL, gy, B, Kit.M.PLAIN, _hide(1.0), [SLOTS[0].grow(7.0)], 40.0)
	c.wall_with(1238.0, 1912.0, TOP + CEIL, gy, C, Kit.M.PLAIN, _hide(1.0), [SLOTS[1].grow(7.0)], 40.0)
	c.wall_with(1888.0, END + 60.0, TOP + CEIL, gy, D, Kit.M.PLAIN, _hide(1.0), [SLOTS[2].grow(7.0)], 40.0)
	# 천장. 오른쪽으로 갈수록 두꺼운 덮개가 낮게 앞으로 나온다
	k.solid(Vector3(-400.0, TOP - 26.0, A - 44.0), Vector3(wide + 260.0, TOP, EDGE), Kit.M.PLAIN, _hide(1.4), {"sides": "b"})
	for e in [[964.0, 14.0]]:
		k.solid(Vector3(float(e[0]) - float(e[1]), TOP + Armor.SOLE, B + 1.0), Vector3(float(e[0]) + float(e[1]), TOP + 26.0, -60.0), Kit.M.PLAIN, _hide(1.3), {"sides": "lrb"})
	_in("near")
	c.armor(Vector3(RIBS[1].y - 14.0, TOP + Armor.SOLE, C - 6.0), Vector3(RIBS[2].x + 14.0, 188.0, -214.0), {"tint": Armor.HULL * 1.3, "rim": Armor.HULL * 1.5, "sides": "b", "cut": 5.0})
	c.armor(Vector3(RIBS[2].y - 14.0, TOP + Armor.SOLE, D - 6.0), Vector3(END - 0.6, 232.0, -128.0), {"tint": Armor.HULL * 1.3, "rim": Armor.HULL * 1.5, "sides": "b", "cut": 5.0})
	c._core(Vector3(-400.0, UP, A - 44.0), Vector3(wide + 260.0, TOP - 22.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})

# ── 장갑판 ────────────────────────────────────────────────

func _plates() -> void:
	_in("mid")
	# 문틀과 문 위의 판
	c.armor(Vector3(56.0, TOP + 6.0, A), Vector3(286.0, foot, A + 12.0), {"tint": Armor.PLATE * 0.8})
	c.armor(Vector3(290.0, TOP + CEIL, A), Vector3(648.0, OPEN.position.y, A + 16.0), {"tint": Armor.PLATE * 0.9, "sides": "b"})
	var top: float = TOP + 4.0
	# [왼쪽, 오른쪽, 위, 아래, 벽의 z, 두께]
	c.armor(Vector3(700.0, top, B), Vector3(884.0, foot, B + 16.0), {"mat": Kit.M.PLAIN, "tint": Armor.PLATE * 0.66, "bolts": Armor.corners(700.0, 884.0, top, foot - 40.0, 16.0, 190.0)})      # 글씨를 쓴 판은 칠이 되어 있다
	for e in [[1102.0, 1214.0, top, 226.0, B, 12.0], [1102.0, 1214.0, 230.0, foot, B, 22.0],
			[1288.0, 1428.0, 192.0, foot, C, 34.0], [1432.0, 1556.0, 192.0, foot, C, 26.0], [1746.0, 1856.0, 192.0, foot, C, 38.0],
			[1946.0, 2044.0, 236.0, foot, D, 52.0], [2048.0, 2120.0, 236.0, foot, D, 44.0], [2296.0, 2352.0, 236.0, foot, D, 54.0], [2356.0, 2416.0, 236.0, foot, D, 64.0]]:
		var x0: float = float(e[0])
		var x1: float = float(e[1])
		c.armor(Vector3(x0, float(e[2]), float(e[4])), Vector3(x1, float(e[3]), float(e[4]) + float(e[5])), {"cut": 3.0 + float(e[5]) * 0.03, "bolts": Armor.corners(x0, x1, float(e[2]), float(e[3]) - 40.0, 16.0, 190.0)})
	# 총안이 난 판. 벽이 두꺼워질수록 틈이 깊다
	for e in [[888.0, 1098.0, top, B, 28.0, 0], [1560.0, 1742.0, 192.0, C, 48.0, 1], [2124.0, 2292.0, 236.0, D, 72.0, 2]]:
		var g: Rect2 = SLOTS[int(e[5])]
		c.armor(Vector3(float(e[0]), float(e[2]), float(e[3])), Vector3(float(e[1]), foot, float(e[3]) + float(e[4])), {"gap": g, "cut": 3.4 + float(e[4]) * 0.03, "bolts": [[float(e[0]) + 16.0, g.position.y - 18.0], [float(e[1]) - 16.0, g.position.y - 18.0], [float(e[0]) + 16.0, g.end.y + 20.0], [float(e[1]) - 16.0, g.end.y + 20.0]]})
	k.letters("entry", Vector3(806.0, 258.0, B + 16.0), 33.0, Kit.F.WALL, Color(0.46, 0.48, 0.45), 0.84)
	k.letters("zone", Vector3(806.0, 298.0, B + 16.0), 22.0, Kit.F.WALL, Color(0.44, 0.46, 0.43), 0.82)
	c.hatchway(1500.0, 586.0, C + 26.0, 31.0, 106.0, Armor.PLATE * 0.56)
	_in("near")
	for e in [[RIBS[0], B], [RIBS[1], B], [RIBS[2], C]]:
		c.rib((e[0] as Vector2).x, (e[0] as Vector2).y, float(e[1]), FRONT, TOP)

	# 문이 달린 끝 벽에 덧댄 판
	for e in [[2430.0, 2580.0, TOP + 8.0, 366.0], [2584.0, 2790.0, TOP + 8.0, 300.0], [2540.0, 2790.0, 388.0, foot]]:
		c.armor(Vector3(float(e[0]), float(e[2]), -17.0), Vector3(float(e[1]), float(e[3]), -8.0), {"tint": Armor.PLATE * 0.9, "sides": "", "bolts": Armor.corners(float(e[0]), float(e[1]), float(e[2]), float(e[3]), 17.0, 210.0)})

# ── 방폭문 ────────────────────────────────────────────────

func _door() -> void:
	_in("near")
	var way := Vector2(cos(deg_to_rad(SWING)), sin(deg_to_rad(SWING)))
	c.leaf(HINGE, way, LEAF, TOP + 4.0, foot - 5.0, 64.0, PINS, {"eye": 780.0})
	for y in [200.0, 366.0, 528.0]:
		c.knuckle(Vector3(HINGE.x + 5.0, float(y), HINGE.y + 14.0), 15.0, 25.0, Armor.PLATE * 1.1)
	c.quadrant(ground, HINGE, LEAF - 14.0, 8.0, SWING - 3.0, gy)

# 문 너머의 짧은 앞방. 끝에 같은 문이 하나 더 닫혀 있다
func _hall() -> void:
	_in("far")
	var skin_: Dictionary = _hide(2.0, 33)
	k.solid(Vector3(260.0, 132.0, FAR), Vector3(300.0, foot, A - 45.0), Kit.M.PLAIN, skin_, {"sides": "r"})
	k.solid(Vector3(640.0, 132.0, FAR), Vector3(680.0, foot, A - 45.0), Kit.M.PLAIN, skin_, {"sides": "l"})
	k.solid(Vector3(260.0, 100.0, FAR), Vector3(680.0, 132.0, A - 45.0), Kit.M.PLAIN, skin_, {"sides": "b"})
	k.solid(Vector3(260.0, gy, FAR - 40.0), Vector3(680.0, gy + 20.0, A - 3.0), Kit.M.GALV, {"tint": Armor.PLATE * 1.4, "b": Vector4(-0.5, 1.0, 0.0, 0.0)}, {"sides": "t"})
	k.solid(Vector3(200.0, 100.0, FAR - 60.0), Vector3(720.0, 640.0, FAR - 20.0), Kit.M.PLAIN, skin_)
	c.shut(324.0, 616.0, 150.0, foot, FAR, 24.0, [216.0, 318.0, 420.0, 522.0], Armor.PLATE * 1.1)

# ── 탄띠 ──────────────────────────────────────────────────

func _belt() -> void:
	_in("mid")
	# 벽 뒤의 통로. 벽마다 그 뒤가 좁은 통로이고 탄띠는 그 속을 지난다
	for e in [[660.0, 1260.0, B - 150.0], [1240.0, 1910.0, C - 118.0], [1890.0, END + 40.0, D - 118.0]]:
		k.solid(Vector3(float(e[0]), 240.0, float(e[2]) - 20.0), Vector3(float(e[1]), 470.0, float(e[2])), Kit.M.PLAIN, _hide(1.4))
	for e in [[0, B - 112.0, 0.0], [1, C - 92.0, 1.6], [2, D - 92.0, 3.1]]:
		var g: Rect2 = SLOTS[int(e[0])]
		var z: float = float(e[1])
		var from: float = g.position.x - 110.0      # 비스듬히 들여다볼 때 띠의 끝이 보이지 않게 틈보다 길게 놓는다
		var to: float = g.end.x + 110.0
		var line: Callable = func(x: float) -> float: return g.position.y + 38.0 + sin(x * 0.021 + float(e[2])) * 5.0
		c.rounds(from, to, line, z)
		k.card(z + 8.0)      # 띠를 잡아 주는 위의 레일
		p.plate(Vector3(from, g.position.y - 8.0, z - 9.0), Vector3(to, g.position.y + 5.0, z + 9.0), Armor.HULL * 1.4, 0.3)
		k.uncard()

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	_in("near")
	var at: Array[Vector3] = c.decks(map)
	for i in 3:
		c.ledge(at[i].x, at[i].y, at[i].z, [RIBS[i].x + 11.0, RIBS[i].y - 11.0], FRONT, {"drop": 62.0})

# ── 닳은 자국 ─────────────────────────────────────────────

func _wear() -> void:
	_in("near")
	# 사람과 수레가 다닌 길. 문에서 나와 오른쪽으로 이어진다
	for e in [[300.0, -210.0, 150.0, 60.0], [560.0, -190.0, 130.0, 40.0], [880.0, -230.0, 170.0, 50.0], [1130.0, -150.0, 90.0, 34.0], [1500.0, -180.0, 150.0, 40.0], [1760.0, -140.0, 90.0, 30.0], [2110.0, -90.0, 130.0, 34.0], [2340.0, -70.0, 80.0, 30.0]]:
		k.mark(Kit.K.SCUFF, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.30, 0.31, 0.30), 0.5)
	for e in [[446.0, -330.0, 60.0, 26.0], [1010.0, -330.0, 44.0, 20.0], [1590.0, -250.0, 52.0, 18.0]]:
		k.mark(Kit.K.OIL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 0.7)
	_in("mid")
	# 유도등에서 유도등으로, 다시 늑골로 이어지는 전선관
	for e in [[884.0, 1115.0, B + 32.0], [1450.0, 1660.0, C + 52.0], [2102.0, 2224.0, D + 76.0]]:
		k.card(float(e[2]))
		c.rod(Vector3(float(e[0]), 588.0, float(e[2])), Vector3(float(e[1]), 588.0, float(e[2])), 2.6, Armor.MACHINE * 0.8)
		k.uncard()
	_in("near")

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	for e in GUIDES:
		c.guide(float(e[0]), float(e[1]), float(e[2]), 150.0 * float(e[3]), {"group": G.GUIDE, "down": 2.2})
	c.guide_side(54.0, -190.0, 46.0, 120.0, {"group": G.GUIDE, "down": 2.0})
	# 앞방의 등
	_in("far")
	c.guide(470.0, FAR + 8.0, 70.0, 100.0, {"group": G.HALL})
	c.guide_side(300.0, -800.0, 60.0, 70.0, {"group": G.HALL})
	_in("near")
	k.rect_light(Vector3(520.0, 520.0, -430.0), Vector3(40.0, 0.0, 40.0), Vector3(0.0, 40.0, 0.0), Vector3(-0.86, -0.34, 0.38), Armor.WHITE, 9.0, 40.0, 70.0, G.WASH)      # 앞방에서 새어 나와 열린 문짝의 안쪽을 비추는 빛
	# 탄띠가 지나는 통로의 등
	_in("mid")
	for e in [[SLOTS[0], B - 60.0, 24.0], [SLOTS[1], C - 60.0, 19.0], [SLOTS[2], D - 60.0, 16.0]]:
		var g: Rect2 = e[0]
		k.rect_light(Vector3(g.get_center().x + 14.0, g.position.y - 22.0, float(e[1]) + 14.0), Vector3(g.size.x * 0.5, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 0.72, -0.70), Armor.WHITE, float(e[2]), 60.0, 88.0, G.SLOT)
	_in("near")
	# 바닥에 떨어진 빛이 벽과 천장으로 되비치는 몫. 등 가까이만 타고 위가 꺼지지 않게 넓게 올려 보낸다
	for e in [[330.0, -330.0, 200.0, 0.4], [940.0, -290.0, 210.0, 0.8], [1570.0, -190.0, 240.0, 0.8], [2180.0, -90.0, 200.0, 0.7]]:
		k.rect_light(Vector3(float(e[0]), gy - 4.0, float(e[1])), Vector3(float(e[2]), 0.0, 0.0), Vector3(0.0, 0.0, 80.0), Vector3(0.0, -0.94, -0.34), Armor.WHITE, float(e[3]), 60.0, 88.0, G.WASH)
	c.fill(-200.0, 2800.0, 170.0, 0.16, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
