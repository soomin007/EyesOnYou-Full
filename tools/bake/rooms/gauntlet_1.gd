extends RefCounted

# 함정 통로의 둘째 방(2막). 벽과 천장이 가운데로 좁아졌다가 다시 벌어지는 통로다. 천장 레일에 포탑을 넣어 두는 포드가 매달려 지나간다.
#   왼쪽    넓은 칸. 닫힌 포드와 막 벌어진 포드가 레일에서 차례를 기다린다
#   가운데  가장 좁은 목. 레일이 바로 앞까지 나오고, 문이 벌어진 큰 포드가 바닥 가까이 내려와 있다. 문틈으로 접힌 기계가 보인다
#   오른쪽  다시 넓어지는 칸. 빈 고리만 남은 대차와, 속을 비우고 열려 있는 포드가 있다
# 빛은 천장판을 뚫은 긴 틈에서 떨어진다. 틈이 벽의 꺾임을 따라 돌면서 벽을 위에서 아래로 훑고, 포드의 바로 앞에도 짧은 틈이 하나씩 있어 포드의 앞면이 드러난다.
# 바닥 밑은 탄약고다. 탄띠를 감은 통이 비스듬한 선반을 굴러 내려와 승강기 앞에 모인다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsHazard._gauntlet_main)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Armor: GDScript = preload("res://tools/bake/parts/Armor.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const TOP: float = 92.0             # 두 끝 칸의 천장
const UP: float = -300.0            # 짓는 가장 높은 곳
const END: float = 3218.0           # 나가는 문이 달린 끝 벽의 왼쪽 면
const DEEP: float = -600.0          # 두 끝 칸의 뒷벽
const NECK: float = -250.0          # 가운데 좁은 목의 뒷벽
const X: Array[float] = [760.0, 1230.0, 2090.0, 2600.0]      # 벽이 꺾이는 자리. 비스듬히 나오고, 곧게 가고, 비스듬히 물러난다
const DROP: Array = [[760.0, 1230.0, 138.0], [1230.0, 2090.0, 186.0], [2090.0, 2600.0, 146.0]]      # 내려온 천장 [왼쪽, 오른쪽, 아랫면]
const RAIL: float = 222.0           # 레일의 아랫면
const LINE: Array = [[-400.0, -440.0], [620.0, -440.0], [800.0, -404.0], [1080.0, -226.0], [1250.0, -166.0], [2050.0, -166.0], [2230.0, -222.0], [2500.0, -400.0], [2680.0, -440.0], [3230.0, -440.0]]
# 천장의 틈 [왼쪽 끝의 x, z, 오른쪽 끝의 x, z, 세기, 벽 쪽으로 기운 몫]. 앞의 여덟은 벽을 훑고, 뒤의 셋은 포드의 앞면을 훑는다. 길이와 밝기가 저마다 다르고 두 군데는 끊겨 있다
const SLITS: Array = [[84.0, -520.0, 350.0, -520.0, 1.0, 0.15], [560.0, -520.0, 716.0, -520.0, 0.65, 0.15], [858.0, -437.0, 1084.0, -269.0, 0.9, 0.15], [1290.0, -182.0, 1476.0, -182.0, 0.7, 0.13], [1636.0, -212.0, 2010.0, -212.0, 1.0, 0.09],
	[2222.0, -254.0, 2411.0, -383.0, 0.95, 0.15], [2650.0, -520.0, 2744.0, -520.0, 0.75, 0.15], [2896.0, -520.0, 3176.0, -520.0, 1.4, 0.15],
	[774.0, -300.0, 896.0, -300.0, 0.6, 0.10], [1716.0, -62.0, 1912.0, -62.0, 0.7, 0.12], [2756.0, -348.0, 2904.0, -348.0, 0.6, 0.10]]
const POWER: float = 1150.0
const SLINGS: Array = [[TOP, 44.0], [138.0, 34.0], [186.0, 58.0], [186.0, 24.0], [146.0, 32.0]]      # 발판마다 [천장, 띠쇠가 벌어진 길이]

# 빛 묶음(비트)
enum G { SLIT = 1, POD = 2, DOOR = 8, LOW = 16, FILL = 32 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_gauntlet", 1)
var gy: float = MapData.ground_y(map)
var foot: float = gy - Armor.SOLE
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1
var lids: Dictionary = {}      # 천장의 높이마다 그 천장의 덩어리 번호

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.POD | G.LOW,
		"fog": 0.00055, "fog_g": 0.40, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 1.2, "spp": 80, "together": 0.0035},
		"near": {"scale": 1.5, "spp": 90},
		"low": {"scale": 1.0, "spp": 80},
	}

# 틈이 난 천장의 높이
func _lid(x: float) -> float:
	for e in DROP:
		if x > float(e[0]) and x < float(e[1]):
			return float(e[2])
	return TOP

func beams() -> Array:
	var out: Array = []
	for i in SLITS.size():
		var e: Array = SLITS[i]
		var a := Vector2(float(e[0]), float(e[1]))
		var b := Vector2(float(e[2]), float(e[3]))
		out.append(Armor.veil("slit%d" % i, a, b, _lid(a.x + 1.0), gy, G.SLIT, 0.0034 if i < 8 else 0.0013, clampf((a.x + b.x) * 0.5, 640.0, wide - 640.0)))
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
	_roof()
	_rail()
	_decks()
	_in("near")
	placed = c.close_end(map, "gauntlet_1", ground, G.DOOR, DEEP, TOP, Armor.PLATE)
	_lights()
	c.magazine(map, G.LOW, G.FILL, {
		"lanes": [[-60.0, 760.0, 8, -50.0], [1240.0, 830.0, 5, -120.0], [1330.0, 2010.0, 11, -46.0], [2480.0, 2120.0, 3, -130.0], [2590.0, 3340.0, 6, -52.0]],
		"lamps": [[250.0, 60.0, -170.0], [980.0, 90.0, -220.0], [1560.0, 34.0, -160.0], [2290.0, 90.0, -230.0], [2960.0, 60.0, -170.0]]})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _hide(tint: float = 1.0, seed_: int = 21) -> Dictionary:
	return {"tint": Armor.HULL * tint, "r": 0.6, "seed": seed_, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true}

# ── 바닥과 벽과 천장 ───────────────────────────────────────

func _floor() -> void:
	ground = p.ground(map, DEEP - 44.0, EDGE, {"drain": false, "thick": 66, "top": {"mat": Kit.M.STEEL, "tint": Color(0.196, 0.246, 0.226), "b": Vector4(-0.9, 0.0, 0.0, 0.0), "seed": 12, "takes": true}, "face": {"tint": Armor.HULL}})
	c.deckplates(ground, map, DEEP, EDGE, [-120.0, 214.0, 470.0, 818.0, 1066.0, 1392.0, 1612.0, 1930.0, 2236.0, 2470.0, 2812.0, 3060.0], [-430.0, -238.0, -92.0])
	# 포드가 내려앉는 자리. 바닥에 칠한 둥근 줄이 닳아 있다
	for e in [[372.0, -432.0, 88.0, 30.0, 330.0], [826.0, -372.0, 84.0, 150.0, 480.0], [2830.0, -432.0, 90.0, -20.0, 290.0]]:
		c.quadrant(ground, Vector2(float(e[0]), float(e[1])), float(e[2]), float(e[3]), float(e[4]), gy, 30)

func _walls() -> void:
	# 왼쪽 끝 벽과, 레일이 들어오는 자리의 내려진 셔터
	k.solid(Vector3(-400.0, TOP + Armor.SOLE, DEEP - 50.0), Vector3(40.0, foot, -60.0), Kit.M.PLAIN, _hide(1.6), {"sides": "r"})
	k.solid(Vector3(40.0, TOP + 8.0, -316.0), Vector3(50.0, foot, -64.0), Kit.M.PLAIN, {"tint": Armor.PLATE * 0.9, "r": 1.6, "seed": 5, "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": true}, {"sides": "r"})
	_in("mid")
	_gate(40.0, 1.0)
	_gate(END, -1.0)
	for e in [[-60.0, X[0] + 8.0], [X[3] - 8.0, END + 60.0]]:
		k.solid(Vector3(float(e[0]), TOP + Armor.SOLE, DEEP - 40.0), Vector3(float(e[1]), foot, DEEP), Kit.M.PLAIN, _hide(0.7), {"sides": ""})
	k.solid(Vector3(X[1] - 8.0, TOP + Armor.SOLE, NECK - 40.0), Vector3(X[2] + 8.0, foot, NECK), Kit.M.PLAIN, _hide(0.7), {"sides": ""})
	c.sheath(42.0, X[0], DEEP, [[TOP + 6.0, 236.0, [330.0, 612.0]], [236.0, 432.0, [186.0, 520.0]], [432.0, 598.6, [300.0, 664.0]]])
	c.sheath(X[3], END, DEEP, [[TOP + 6.0, 220.0, [2770.0, 3080.0]], [220.0, 424.0, [2690.0, 2960.0]], [424.0, 598.6, [2856.0, 3150.0]]])
	c.sheath(X[1], X[2], NECK, [[188.0, 300.0, [1500.0, 1690.0, 1990.0]], [300.0, 470.0, [1410.0, 1700.0, 1940.0]], [470.0, 598.6, [1560.0, 1820.0]]], Armor.PLATE * 0.94)
	c.clad(Vector2(X[0], DEEP), Vector2(X[1], NECK), TOP + 4.0, foot, [[TOP + 6.0, 270.0, [0.52]], [270.0, 446.0, [0.30, 0.74]], [446.0, 598.6, [0.46]]])
	c.clad(Vector2(X[2], NECK), Vector2(X[3], DEEP), TOP + 4.0, foot, [[TOP + 6.0, 284.0, [0.40]], [284.0, 454.0, [0.24, 0.66]], [454.0, 598.6, [0.56]]])
	# 문이 달린 끝 벽에 덧댄 판. 줄마다 이음매를 어긋나게 둔다
	for e in [[3230.0, 3420.0, TOP + 8.0, 236.0], [3424.0, 3590.0, TOP + 8.0, 330.0], [3230.0, 3354.0, 240.0, 398.0], [3358.0, 3420.0, 240.0, 598.0]]:
		c.armor(Vector3(float(e[0]), float(e[2]), -17.0), Vector3(float(e[1]), float(e[3]), -8.0), {"tint": Armor.PLATE * 0.9, "sides": "", "bolts": Armor.corners(float(e[0]), float(e[1]), float(e[2]), float(e[3]), 17.0, 210.0)})
	k.letters("name", Vector3(1330.0, 336.0, NECK + 6.0), 36.0, Kit.F.WALL, Color(0.022, 0.026, 0.024), 0.88)
	_in("near")

# 레일이 벽을 지나는 자리의 셔터. 포드가 드나들 때만 올라간다. wall 은 벽의 x, way 는 벽이 보는 쪽(오른쪽 1, 왼쪽 -1)이다.
func _gate(wall: float, way: float) -> void:
	var from: float = wall if way > 0.0 else wall - 9.0
	k.mass(Vector3(from, 176.0, -566.0), Vector3(from + 9.0, 590.0, -326.0), {"sides": "r" if way > 0.0 else "l", "tol": 9})
	for e in [[176.0, 194.0, -566.0, -326.0], [194.0, 590.0, -566.0, -550.0], [194.0, 590.0, -342.0, -326.0]]:      # 문틀
		k.block(Vector3(from, float(e[0]), float(e[2])), Vector3(from + 9.0, float(e[1]), float(e[3])), Kit.M.PLAIN, {"tint": Armor.PLATE * 0.8, "r": 1.0, "takes": false})
	k.block(Vector3(from + 1.0, 194.0, -550.0), Vector3(from + (2.0 if way > 0.0 else 8.0), 590.0, -342.0), Kit.M.PLAIN, {"tint": Armor.HULL * 0.6, "takes": false})
	var y: float = 194.0
	while y < 589.0:      # 가로살
		k.block(Vector3(from + (2.0 if way > 0.0 else 3.0), y + 1.0, -550.0), Vector3(from + (6.0 if way > 0.0 else 7.0), minf(y + 17.0, 590.0), -342.0), Kit.M.PLAIN, {"tint": Armor.PLATE * 1.05, "r": 2.6, "takes": false})
		y += 18.0
	k.close()

func _roof() -> void:
	lids[TOP] = _lid_mass(k.solid(Vector3(-400.0, TOP - 26.0, DEEP - 44.0), Vector3(wide + 260.0, TOP, EDGE), Kit.M.PLAIN, _hide(1.4), {"sides": "b"}))
	for e in DROP:
		lids[float(e[2])] = c.armor(Vector3(float(e[0]), TOP - 2.0, DEEP - 40.0), Vector3(float(e[1]), float(e[2]), EDGE), {"mat": Kit.M.PLAIN, "tint": Armor.HULL * 0.85, "rim": Armor.HULL * 1.9, "sides": "lrb", "cut": 5.0})
	c._core(Vector3(-400.0, UP, DEEP - 44.0), Vector3(wide + 260.0, TOP - 22.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 47})

# 방금 지은 도형이 든 덩어리의 번호
func _lid_mass(_prim: int) -> int:
	return k.masses.size() - 1

# ── 레일과 포드 ───────────────────────────────────────────

func _rail() -> void:
	_in("mid")
	c.monorail(LINE, RAIL, [[136.0, TOP], [548.0, TOP], [704.0, TOP], [980.0, 138.0], [1300.0, 186.0], [1600.0, 186.0], [2010.0, 186.0], [2196.0, 146.0], [2444.0, 146.0], [2650.0, TOP], [3090.0, TOP]])
	c.pod(372.0, -394.0, 256.0, 472.0, {"half": 96.0, "rail": RAIL})
	k.letters("warn", Vector3(400.0, 352.0, -394.0), 25.0, Kit.F.WALL, Color(0.42, 0.44, 0.41), 0.80)
	c.pod(826.0, -342.0, 256.0, 452.0, {"half": 90.0, "gap": 14.0, "power": 24.0, "group": G.POD, "rail": RAIL, "hoops": [336.0, 402.0]})
	c.trolley(1322.0, -166.0, RAIL)
	c.pod(1815.0, -108.0, 256.0, 512.0, {"half": 122.0, "gap": 45.0, "power": 60.0, "group": G.POD, "rail": RAIL, "hoops": [334.0, 442.0]})
	c.trolley(2340.0, Armor.along(LINE, 2340.0), RAIL)
	c.pod(2830.0, -392.0, 256.0, 468.0, {"half": 98.0, "gap": 42.0, "power": 20.0, "group": G.POD, "rail": RAIL, "empty": true, "hoops": [322.0, 410.0]})

func _decks() -> void:
	_in("near")
	var at: Array[Vector3] = c.decks(map)
	for i in at.size():
		c.sling(at[i].x, at[i].y, at[i].z, float(SLINGS[i][0]), float(SLINGS[i][1]))

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	for i in SLITS.size():
		var e: Array = SLITS[i]
		var a := Vector2(float(e[0]), float(e[1]))
		var b := Vector2(float(e[2]), float(e[3]))
		var y: float = _lid(a.x + 1.0)
		c.cove(int(lids[y]), a, b, y, POWER * float(e[4]) * (150.0 if i < 8 else 70.0) / a.distance_to(b), G.SLIT, {"tilt": float(e[5]), "inner": 3.0, "outer": 30.0 if i < 8 else 18.0})
	c.fill(-200.0, 3600.0, 170.0, 0.31, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
