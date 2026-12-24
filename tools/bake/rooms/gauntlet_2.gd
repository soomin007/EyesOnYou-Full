extends RefCounted

# 함정 통로의 셋째 방(2막). 새로 만든 포탑을 쏘아 보는 시험 사로다. 쏘는 자리는 오른쪽 끝이고, 요원은 과녁 쪽 문으로 들어와 총구를 마주 보며 걸어간다.
#   왼쪽    탄을 받는 고무 벽돌 벽. 눈금이 촘촘하고 과녁이 작고 어둡다
#   가운데  천장의 가는 레일에 사람 꼴 과녁이 매달려 있다. 등이 과녁의 앞쪽 옆에서 비추므로 뒤의 눈금 벽에 커다란 사람 그림자가 진다
#   오른쪽  과녁과 그림자가 가장 크다. 레버로 여는 문 너머에 사로를 비추는 투광등 둘이 매달려 있다
# 빛은 모두 오른쪽에서 온다. 천장에서 내려온 방탄판마다 그 뒤(쏘는 쪽에서 보이지 않는 쪽)에 등이 하나씩 숨어 과녁을 비춘다. 오른쪽으로 갈수록 밝다.
# 눈금 벽의 밑은 탄피를 모으는 낮은 틈이고, 탄피는 바닥 밑의 느린 벨트로 떨어진다. 쏘는 쪽인 오른쪽에 많이 쌓인다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsHazard._gauntlet_goal)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Armor: GDScript = preload("res://tools/bake/parts/Armor.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const TOP: float = 116.0            # 천장의 아랫면. 레버로 여는 문의 틀이 여기까지 닿는다
const UP: float = -300.0            # 짓는 가장 높은 곳
const END: float = 2818.0           # 나가는 문이 달린 끝 벽의 왼쪽 면
const BACK: float = -430.0          # 눈금을 그린 벽
const SILL: float = 522.0           # 눈금 벽의 아랫변. 그 밑이 탄피를 모으는 틈이다
const REAR: float = -590.0          # 그 틈의 뒷벽
const RAIL: float = 152.0           # 과녁을 나르는 레일의 아랫면
const FAR_LINE: float = -318.0      # 뒤의 레일. 작은 과녁 둘
const NEAR_LINE: float = -262.0     # 앞의 레일. 큰 과녁 둘
# 방탄판 [x, 아랫변]
const PLATES: Array = [[668.0, 212.0], [1262.0, 220.0], [1768.0, 208.0], [2390.0, 222.0]]
# 과녁을 비추는 등 [x, y, z, 겨눈 데의 x, y, 세기]. 끝의 둘은 쏘는 쪽 끝에 매단 투광등이다
const LAMPS: Array = [[638.0, 200.0, -96.0, 250.0, 430.0, 0.58], [1232.0, 206.0, -96.0, 860.0, 430.0, 0.66], [1738.0, 196.0, -96.0, 1396.0, 430.0, 0.57], [2360.0, 204.0, -96.0, 1980.0, 430.0, 0.74]]
const BANK: Array = [[2770.0, 226.0, -190.0, 1900.0, 470.0, 1.0], [2770.0, 318.0, -300.0, 1900.0, 500.0, 0.8]]
const POWER: float = 635.0         # 등은 작고 세다. 렌즈가 작아야 과녁의 그림자가 또렷하다
const CELLS: Array = [38.0, 52.0, 72.0, 98.0]      # 발판 틀의 살 간격. 벽의 눈금과 함께 커진다

# 빛 묶음(비트)
enum G { BAY = 1, BANK = 2, DOOR = 8, LOW = 16, FILL = 32 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_gauntlet", 2)
var gy: float = MapData.ground_y(map)
var foot: float = gy - Armor.SOLE
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1
var marks: Array[float] = []        # 벽의 굵은 눈금. 바닥의 줄이 여기에서 이어진다

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.LOW,
		"fog": 0.00045, "fog_g": 0.40, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 1.2, "spp": 80, "together": 0.0035},
		"near": {"scale": 1.5, "spp": 90},
		"low": {"scale": 1.0, "spp": 80},
	}

func beams() -> Array:
	var out: Array = []
	for i in LAMPS.size() + BANK.size():
		var e: Array = LAMPS[i] if i < LAMPS.size() else BANK[i - LAMPS.size()]
		var at := Vector3(float(e[0]), float(e[1]), float(e[2]))
		var to := Vector3(float(e[3]), float(e[4]), at.z - 60.0 if i < LAMPS.size() else at.z + 65.0)
		out.append({"name": "lamp%d" % i, "from": at, "to": to, "wide": 30.0, "stop": at.z - 130.0, "near": at.z + 40.0, "behind": at.z + 30.0, "eye": clampf(at.x - 120.0, 640.0, wide - 640.0),
			"fog": 0.0022, "fog_lights": G.BAY if i < LAMPS.size() else G.BANK, "order": [[at.z - 60.0, 0.72 if i in [2, 3] else 1.0]], "soft": [20.0, 160.0, 90.0]})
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
	ground = p.ground(map, REAR - 44.0, EDGE, {"drain": false, "thick": 66, "top": {"mat": Kit.M.STEEL, "tint": Color(0.196, 0.246, 0.226), "b": Vector4(-0.9, 0.0, 0.0, 0.0), "seed": 15, "takes": true}, "face": {"tint": Armor.HULL}})
	_wall()
	_ends()
	_roof()
	_targets()
	_decks()
	_in("near")
	placed = c.close_end(map, "gauntlet_2", ground, G.DOOR, REAR, TOP, Armor.PLATE)
	_lights()
	c.collector(map, G.LOW, G.FILL, {
		"chutes": [[214.0, 58.0, 15.0, 16], [742.0, 74.0, 22.0, 26], [1070.0, 60.0, 17.0, 18], [1448.0, 92.0, 30.0, 40], [1934.0, 82.0, 27.0, 34], [2272.0, 118.0, 40.0, 60], [2668.0, 128.0, 46.0, 70]],
		"legs": [-40.0, 352.0, 596.0, 912.0, 1262.0, 1640.0, 1782.0, 2094.0, 2468.0, 2852.0],
		"lamps": [[150.0, 60.0, -30.0], [820.0, 90.0, -34.0], [1390.0, 120.0, -30.0], [1880.0, 95.0, -36.0], [2330.0, 150.0, -30.0], [2740.0, 130.0, -34.0]]})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _hide(tint: float = 1.0, seed_: int = 21) -> Dictionary:
	return {"tint": Armor.HULL * tint, "r": 0.6, "seed": seed_, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true}

# ── 눈금 벽 ───────────────────────────────────────────────

func _wall() -> void:
	_in("mid")
	k.solid(Vector3(-60.0, SILL - 40.0, REAR - 40.0), Vector3(END + 60.0, foot, REAR), Kit.M.PLAIN, _hide(1.1), {"sides": ""})
	var paint := Color(0.120, 0.135, 0.127)
	var wall: int = k.masses.size()
	k.solid(Vector3(34.0, TOP + Armor.SOLE, BACK - 34.0), Vector3(END + 60.0, SILL, BACK), Kit.M.PLAIN, {"tint": paint, "r": 0.6, "seed": 61, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true}, {"sides": ""})
	marks = c.chart(wall, 92.0, END - 6.0, TOP + 1.0, SILL - 12.0, BACK, Vector2(38.0, 128.0), [186.0, 252.0, 338.0, 448.0], Color(0.034, 0.039, 0.036), paint * 0.66)
	k.reopen(wall)
	k.block(Vector3(34.0, SILL - 11.0, BACK - 4.0), Vector3(END + 60.0, SILL, BACK + 2.4), Kit.M.PLAIN, {"tint": Armor.HULL * 1.5, "r": 1.0, "takes": false})      # 아랫변을 감싼 쇠
	# 눈금 위에 덧칠한 자리. 튄 탄에 패인 데를 메우고 다시 칠해서 그 밑의 줄이 끊겨 있다
	for e in [[126.0, 330.0, 74.0, 52.0, 1.10], [610.0, 262.0, 60.0, 34.0, 0.90], [1010.0, 408.0, 96.0, 44.0, 1.08], [1228.0, 318.0, 52.0, 70.0, 0.92], [1842.0, 246.0, 120.0, 40.0, 1.07], [2452.0, 352.0, 88.0, 62.0, 0.91]]:
		k.block(Vector3(float(e[0]), float(e[1]), BACK - 1.0), Vector3(float(e[0]) + float(e[2]), float(e[1]) + float(e[3]), BACK + 0.34), Kit.M.PLAIN, {"tint": paint * float(e[4]), "r": 0.0, "seed": 62, "takes": true})
	# 튄 탄이 스친 자국. 벽과 나란히 날아온 것이라 길고 얕으며, 모두 왼쪽으로 뻗는다
	for e in [[716.0, 448.0, 38.0, -5.0], [1118.0, 286.0, 54.0, 4.0], [1296.0, 452.0, 34.0, -7.0], [1866.0, 426.0, 44.0, -4.0], [2288.0, 300.0, 62.0, 3.5], [2356.0, 456.0, 46.0, -6.0]]:
		var a: float = deg_to_rad(float(e[3]))
		var at := Vector3(float(e[0]), float(e[1]), BACK)
		k.put(Kit.S.BOX, at, Vector3(float(e[2]) * 0.5, 0.9, 0.4), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, float(e[3])), "tint": paint * 1.7, "takes": false, "r": 0.0})
		k.put(Kit.S.BOX, at + Vector3(cos(a), sin(a), 0.0) * float(e[2]) * 0.42 + Vector3(0.0, 1.5, 0.0), Vector3(float(e[2]) * 0.16, 1.2, 0.42), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, float(e[3])), "tint": Color(0.030, 0.033, 0.031), "takes": false, "r": 0.0})
	k.close()
	for i in marks.size():
		if i > 0 and i < 7:
			var tall: float = lerpf(22.0, 40.0, float(i - 1) / 5.0)
			k.letters("n%d" % (i * 5), Vector3(marks[i] + tall * 0.75, 210.0 + tall * 0.10, BACK), tall, Kit.F.WALL, Color(0.030, 0.034, 0.032), 0.86)
	_in("near")
	# 바닥의 줄. 벽의 굵은 눈금에서 앞까지 이어진다
	k.reopen(ground)
	for x in marks:
		k.block(Vector3(x - 1.5, gy - 0.16, BACK + 4.0), Vector3(x + 1.5, gy + 1.0, EDGE - 5.0), Kit.M.PLAIN, {"tint": Color(0.300, 0.315, 0.300), "r": 0.0, "takes": false})
	k.close()
	c.deckplates(ground, map, REAR, EDGE, [180.0, 760.0, 1330.0, 2010.0, 2700.0], [-214.0])
	# 틈에 쌓인 탄피. 쏘는 쪽으로 갈수록 많다
	_in("mid")
	for e in [[720.0, 40.0, 14.0, 9], [1090.0, 54.0, 20.0, 14], [1494.0, 66.0, 27.0, 20], [1980.0, 84.0, 34.0, 28], [2236.0, 62.0, 25.0, 18], [2560.0, 104.0, 46.0, 42], [2742.0, 78.0, 38.0, 28]]:
		c.brass(Vector3(float(e[0]), foot, -486.0), Vector2(float(e[1]), 44.0), float(e[2]), int(e[3]))

# ── 두 끝 ─────────────────────────────────────────────────

func _ends() -> void:
	_in("near")
	k.solid(Vector3(-400.0, TOP + Armor.SOLE, REAR - 40.0), Vector3(40.0, foot, -60.0), Kit.M.PLAIN, _hide(1.6), {"sides": "r"})
	c.rubber(40.0, TOP + 10.0, foot, -424.0, -64.0, [[372.0, -300.0, 92.0], [330.0, -176.0, 60.0]])
	for e in [[2830.0, 2990.0, TOP + 8.0, 300.0], [2994.0, 3180.0, TOP + 8.0, 392.0], [2934.0, 2990.0, 304.0, foot]]:
		c.armor(Vector3(float(e[0]), float(e[2]), -17.0), Vector3(float(e[1]), float(e[3]), -8.0), {"tint": Armor.PLATE * 0.9, "sides": "", "bolts": Armor.corners(float(e[0]), float(e[1]), float(e[2]), float(e[3]), 17.0, 210.0)})

func _roof() -> void:
	_in("near")
	k.solid(Vector3(-400.0, TOP - 26.0, REAR - 44.0), Vector3(wide + 260.0, TOP, EDGE), Kit.M.PLAIN, _hide(1.4), {"sides": "b"})
	c._core(Vector3(-400.0, UP, REAR - 44.0), Vector3(wide + 260.0, TOP - 22.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 51})
	for e in PLATES:
		c.baffle(float(e[0]), TOP, float(e[1]), BACK + 1.0, -58.0)

# ── 과녁과 발판 ───────────────────────────────────────────

func _targets() -> void:
	_in("mid")
	c.wire(44.0, END - 2.0, RAIL, FAR_LINE, TOP, [118.0, 470.0, 824.0, 1290.0, 1640.0, 2070.0, 2640.0])
	c.wire(44.0, END - 2.0, RAIL, NEAR_LINE, TOP, [260.0, 700.0, 1086.0, 1420.0, 1880.0, 2300.0, 2700.0])
	c.dummy(Vector3(338.0, 366.0, FAR_LINE), 0.80, {"rail": RAIL, "holes": 13, "paper": 5, "tint": Color(0.180, 0.190, 0.178)})
	c.dummy(Vector3(934.0, 352.0, FAR_LINE), 0.92, {"rail": RAIL, "holes": 9, "paper": 3})
	c.dummy(Vector3(1528.0, 326.0, NEAR_LINE), 1.0, {"rail": RAIL, "turn": 34.0, "holes": 7, "paper": 2})
	c.dummy(Vector3(2148.0, 312.0, NEAR_LINE), 1.20, {"rail": RAIL, "holes": 5, "paper": 1})
	c.carriage(1392.0, RAIL, FAR_LINE, 32.0, 92.0)      # 과녁을 떼어 낸 수레
	c.carriage(2496.0, RAIL, NEAR_LINE, 46.0, 124.0)

func _decks() -> void:
	_in("near")
	var at: Array[Vector3] = c.decks(map)
	for i in at.size():
		c.trellis(at[i].x, at[i].y, at[i].z, foot, float(CELLS[i]), 1.4 + 0.3 * float(i))

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	for i in LAMPS.size() + BANK.size():
		var e: Array = LAMPS[i] if i < LAMPS.size() else BANK[i - LAMPS.size()]
		var at := Vector3(float(e[0]), float(e[1]), float(e[2]))
		var end: bool = i >= LAMPS.size()
		p.flood(at, Vector3(float(e[3]), float(e[4]), at.z + 130.0 if end else BACK), Vector2(70.0, 50.0) if end else Vector2(27.0, 24.0), POWER * float(e[5]) * (0.26 if end else 1.0), 24.0, 62.0, G.BANK if end else G.BAY, Armor.WHITE, Armor.MACHINE, Vector3(at.x, TOP, at.z))
	c.fill(-200.0, 3200.0, 170.0, 0.26, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
