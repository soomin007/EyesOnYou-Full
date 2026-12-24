extends RefCounted

# 변전소의 둘째 방(2막). 변압기 마당이다. 앞 방의 벽을 뚫고 나온 세 가닥이 방화벽을 하나씩 타고 넘으며 변압기마다 가지를 내린다.
# 변압기는 오른쪽으로 갈수록 크다. 첫째는 방열기가 몸통에 붙었고, 둘째는 방열기가 따로 섰고, 셋째는 화면 하나를 다 차지한다. 방화벽도 함께 높아진다.
# 셋째에서 나온 굵은 덕트가 마지막 방화벽을 뚫고 시설 본체로 들어간다. 다음 방이 그 덕트가 닿는 배전반이다.
#
# 빛은 방화벽마다 하나씩 달린 투광등이고 모두 왼쪽 아래를 비춘다. 한 화면에는 하나만 들어온다. 등이 방화벽에 붙어 있으므로 벽의 뒤쪽 칸은
# 그늘에 잠기고, 요원은 밝은 칸과 어두운 칸을 번갈아 지난다. 가운데 등이 가장 세다.
#     python tools/bake/bake.py shoot substation_1 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view substation_1 <그림.jpg> --cam "640,440;1410,440;2190,440;2960,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")
const PowerParts: GDScript = preload("res://tools/bake/parts/Power.gd")

const ROOM: String = "substation_1"
const LEFT: float = -900.0          # 땅을 이어 놓는 양 끝
const RIGHT: float = 4700.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const REAR: float = -1250.0         # 마당의 뒤 끝. 울타리가 선다
const FROM: float = 44.0            # 앞 방의 방화벽. 부싱 셋이 여기서 나온다
const HOME: float = 3190.0          # 시설 본체의 왼쪽 옆면
const FRONT: float = -16.0          # 시설 본체의 앞면
const FIRE: Array = [[858.0, 925.0, 344.0, -430.0], [1734.0, 1812.0, 250.0, -540.0], [2826.0, 2920.0, 170.0, -660.0]]      # 방화벽 [왼쪽, 오른쪽, 윗면, 뒤 끝]
const FACE: float = -70.0           # 방화벽의 앞 끝
const WHITEWASH := Color(0.42, 0.44, 0.42)      # 몸통에 칠한 번호
const PHASES: Array[float] = [-178.0, -262.0, -346.0]      # 하늘을 지나는 세 상의 깊이
const LAMPS: Array = [[Vector3(846.0, 324.0, -92.0), Vector3(560.0, 600.0, -50.0), 640.0], [Vector3(1716.0, 228.0, -92.0), Vector3(1300.0, 600.0, -60.0), 1150.0], [Vector3(2806.0, 146.0, -92.0), Vector3(2300.0, 600.0, -60.0), 1100.0]]

# 빛 묶음(비트)
enum G { ONE = 1, TWO = 2, SKY = 8, DOOR = 16, EARTH = 32, SOFT = 64, THREE = 128, HOME = 256 }

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var w: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_substation", 1)
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.EARTH, "fog_lights": 0,
		"fog": 0.00040, "fog_g": 0.42, "amb": Vector4(0.0050, 0.0062, 0.0056, 0.030),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 1700.0, 0.30, 0.6),
	}

func zones() -> Dictionary:
	var out: Dictionary = {
		"land": {"scale": 1.2, "spp": 16, "fog": 0.0, "fog_lights": 0, "far": 60000.0, "together": 0.02, "clean": []},
		"mid": {"scale": 1.6, "spp": 72, "far": 9000.0, "together": 0.006},
		"near": {"scale": 1.6, "spp": 64},
		"low": {"scale": 1.1, "spp": 64, "lights": G.EARTH, "fog_lights": 0},
	}.merged(Night.zones())
	out["far"]["far"] = 60000.0
	return out

func beams() -> Array:
	# 등보다 아래와 위를 따로 굽는다. 갓이 옆을 보고 있어서 빛이 등보다 조금 위로도 퍼지는데, 한 장에 담으면 등의 높이에서 안개가 가로로 잘린다
	var out: Array = []
	for i in 3:
		var at: Vector3 = LAMPS[i][0]
		var one: Dictionary = {"fog_lights": [G.ONE, G.TWO, G.THREE][i], "fog": 0.0012, "behind": -6000.0, "stop": -760.0, "order": [[-360.0, 0.4], [-112.0, 0.6]]}
		out.append(one.merged({"name": "lamp%d" % i, "from": at, "to": LAMPS[i][1], "wide": 50.0, "soft": [14.0, 40.0, 160.0]}))
		out.append(one.merged({"name": "halo%d" % i, "from": at - Vector3(0.0, 120.0, 0.0), "to": at, "wide": 76.0, "soft": [70.0, 14.0, 160.0], "floor": 250.0 + (at.y - 250.0) * Kit.EYE_D / (Kit.EYE_D - at.z)}))
	return out

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	w = PowerParts.new(kit)
	s = Night.new(kit, GROUND)
	D = st.decks(map)
	_sky()
	_land()
	k.zone = "near"
	_ground()
	k.zone = "mid"
	_works()
	k.zone = "near"
	_walls()
	_one()
	_two()
	_three()
	_bus()
	_home()
	_feeds()
	_below()
	_wear()
	_lights()

func _dice(n: int) -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	d.seed = n * 7919 + 47
	return d

# ── 하늘과 먼 들판 ──────────────────────────────────────────

func _sky() -> void:
	s.sky({"top": Color(0.0030, 0.0047, 0.0043), "low": Color(0.0190, 0.0252, 0.0222), "glow": Color(0.0240, 0.0232, 0.0178), "reach": 74.0, "clouds": 0.7, "horizon": 286.0, "seed": 57})

func _land() -> void:
	k.zone = "land"
	k.kind = Night.GHOST
	var at: float = REAR - 6.0
	for e in [[-2540.0, 0.02], [-4300.0, 0.06]]:
		k.solid(Vector3(-3200.0, GROUND + 2.0, float(e[0])), Vector3(6900.0, GROUND + 40.0, at), Kit.M.FAR, {"tint": Color(0.034, 0.038, 0.030), "b": Vector4(float(e[1]), 1.0, 0.0, 0.0)}, {"sides": "t"})
		at = float(e[0])
	k.kind = Kit.SOLID
	# 울타리 바로 뒤의 덤불. 들판의 뒤 끝이 곧은 줄로 보이지 않게 가린다
	s.trees(-60.0, 1340.0, 373.0, 60.0, 0.66, {"seed": 17, "pines": 0.0, "haze": 0.02, "mist": 10.0})
	s.trees(-60.0, 1340.0, 340.0, 66.0, 0.765, {"seed": 83, "pines": 0.3, "haze": 0.05, "mist": 38.0})
	s.trees(-60.0, 1340.0, 308.0, 42.0, 0.86, {"seed": 29, "pines": 0.2, "haze": 0.26, "mist": 20.0})
	s.trees(-60.0, 1340.0, 288.0, 25.0, 0.93, {"seed": 47, "pines": 0.1, "haze": 0.52, "mist": 20.0})

# ── 마당의 바닥 ─────────────────────────────────────────────

func _ground() -> void:
	floor_ = k.mass(Vector3(LEFT, GROUND, REAR), Vector3(RIGHT, GROUND + 10.0, EDGE), {"sides": "t", "look": "floor"})
	k.block(Vector3(LEFT, GROUND, REAR), Vector3(RIGHT, GROUND + 9.0, -56.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.70, "b": Vector4(196.0, 152.0, 0.9, 0.9), "wear": 0.6, "r": 0.8, "seed": 13})
	k.block(Vector3(LEFT, GROUND - 0.6, -56.0), Vector3(RIGHT, GROUND + 9.0, -45.4), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(96.0, 0.1, 0.8, 0.6), "r": 1.0})
	var d: RandomNumberGenerator = _dice(4)
	var x: float = LEFT
	while x < RIGHT - 1.0:      # 케이블 홈의 덮개. 앞 방에서 이어진다
		var to: float = minf(x + d.randf_range(29.0, 34.0), RIGHT)
		k.block(Vector3(x + 0.45, GROUND + d.randf_range(0.0, 0.6), -45.0), Vector3(to - 0.45, GROUND + 9.0, EDGE), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * d.randf_range(0.66, 0.92), "r": 1.1, "wear": 0.7, "b": Vector4(0.0, 0.0, 0.7, 0.6)})
		x = to
	st.lip(LEFT, RIGHT, GROUND - 0.15, 3.0, EDGE + 0.25, 0.14)
	k.close()

# 변압기 둘레의 기름받이. 새어 나온 기름이 자갈 밑으로 빠진다. 낮은 턱이 둘러싼다
func _pit(x0: float, x1: float, z1: float, z0: float) -> void:
	k.reopen(floor_)
	k.block(Vector3(x0, GROUND - 0.4, z0), Vector3(x1, GROUND + 8.0, z1), Kit.M.GRAVEL, {"tint": Color(0.058, 0.062, 0.058), "b": Vector4(0.96, 4.8, 0.4, 0.5), "seed": int(x0), "takes": true})
	k.close()
	k.solid(Vector3(x0 - 6.0, GROUND - 6.0, z1), Vector3(x1 + 6.0, GROUND + 1.0, z1 + 7.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(0.0, 0.0, 0.9, 0.7), "r": 1.2}, {"sides": "t"})

# ── 마당 뒤의 시설 본체 ──────────────────────────────────────

func _works() -> void:
	st.fence(-900.0, 4300.0, GROUND, REAR + 8.0, {"coil": false, "side": -1.0})
	var skin: Dictionary = {"tint": Parts.CONC * 0.40, "b": Vector4(150.0, 128.0, 0.9, 0.6), "wear": 0.5, "r": 1.0}
	for e in [[1010.0, 1720.0, 300.0, -1700.0], [1720.0, 2560.0, 96.0, -1640.0], [2560.0, 4600.0, -30.0, -1560.0]]:
		k.solid(Vector3(float(e[0]), float(e[2]), float(e[3]) - 260.0), Vector3(float(e[1]), GROUND, float(e[3])), Kit.M.CONCRETE, skin, {"sides": "l"})
		k.solid(Vector3(float(e[0]) - 8.0, float(e[2]) - 10.0, float(e[3]) - 260.0), Vector3(float(e[1]) + 4.0, float(e[2]), float(e[3]) + 8.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.36, "r": 1.0, "b": Vector4(0.0, 0.0, 0.9, 0.6)}, {"sides": "l"})
	# 밤새 켜진 창. 층마다 몰려 있고 몇 개는 꺼져 있다
	for e in [[1160.0, 420.0, -1700.0, 0.20], [1224.0, 420.0, -1700.0, 0.20], [1470.0, 420.0, -1700.0, 0.06], [1846.0, 214.0, -1640.0, 0.05], [1912.0, 214.0, -1640.0, 0.26], [1978.0, 214.0, -1640.0, 0.26], [2310.0, 214.0, -1640.0, 0.12],
		[1912.0, 390.0, -1640.0, 0.05], [2640.0, 120.0, -1560.0, 0.24], [2708.0, 120.0, -1560.0, 0.24], [2776.0, 120.0, -1560.0, 0.05], [3010.0, 120.0, -1560.0, 0.18], [2708.0, 300.0, -1560.0, 0.05], [2992.0, 300.0, -1560.0, 0.22], [3060.0, 300.0, -1560.0, 0.22]]:
		_window(float(e[0]), float(e[1]), float(e[2]), float(e[3]))
	# 지붕 위의 냉각기와 난간, 피뢰침
	for e in [[1420.0, 1500.0, 300.0, 34.0, -1740.0], [1806.0, 1866.0, 96.0, 46.0, -1700.0], [2420.0, 2520.0, 96.0, 30.0, -1720.0], [2840.0, 2960.0, -30.0, 40.0, -1640.0]]:
		k.solid(Vector3(float(e[0]), float(e[2]) - 10.0 - float(e[3]), float(e[4]) - 60.0), Vector3(float(e[1]), float(e[2]) - 8.0, float(e[4])), Kit.M.PAINT, {"tint": PowerParts.MAST * 0.6, "r": 1.4}, {"sides": "l"})
	p.railing(1040.0, 1380.0, 290.0, -1706.0, 36.0, 62.0, PowerParts.MAST * 0.5, 1.8, true)
	p.railing(2010.0, 2380.0, 86.0, -1646.0, 36.0, 66.0, PowerParts.MAST * 0.5, 1.8, true)
	k.card(-1690.0)
	w.rod(Vector3(1766.0, 90.0, -1690.0), Vector3(1766.0, -40.0, -1690.0), 2.2, PowerParts.MAST * 0.7)
	k.uncard()
	# 벽을 타고 오르는 굵은 배기관
	for e in [[2196.0, 96.0, -1640.0, 17.0], [2246.0, 96.0, -1640.0, 11.0]]:
		k.card(float(e[2]) + 22.0)
		w.rod(Vector3(float(e[0]), float(e[1]) - 74.0, float(e[2]) + 22.0), Vector3(float(e[0]), GROUND, float(e[2]) + 22.0), float(e[3]), PowerParts.MAST * 0.7)
		k.uncard()

func _window(x: float, y: float, z: float, power: float) -> void:
	k.card(z + 1.5)
	k.block(Vector3(x - 24.0, y - 18.0, z), Vector3(x + 24.0, y + 18.0, z + 1.0), Kit.M.PAINT, {"tint": PowerParts.MAST * 0.6})
	k.block(Vector3(x - 21.5, y - 15.5, z + 0.6), Vector3(x + 21.5, y + 15.5, z + 1.4), Kit.M.GLOW, {"tint": PowerParts.TUBE, "b": Vector4(power, 0.0, 0.0, 0.0)})
	for e in [-7.0, 7.0]:
		k.block(Vector3(x + float(e) - 1.0, y - 15.5, z + 1.2), Vector3(x + float(e) + 1.0, y + 15.5, z + 2.0), Kit.M.PAINT, {"tint": PowerParts.MAST * 0.6})
	k.uncard()

# ── 방화벽 ─────────────────────────────────────────────────

func _walls() -> void:
	for i in 3:
		var e: Array = FIRE[i]
		w.firewall(float(e[0]), float(e[1]), float(e[2]), GROUND, FACE, float(e[3]), 71 + i * 9)
	# 앞 방에서 보던 방화벽. 부싱 셋이 이쪽으로 나와 있다
	k.mass(Vector3(LEFT, 232.0, -760.0), Vector3(FROM, GROUND, FRONT), {"sides": "rt"})
	k.block(Vector3(LEFT, 232.0, -760.0), Vector3(FROM, GROUND, FRONT), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.80, "b": Vector4(118.0, 104.0, 0.9, 0.6), "wear": 0.5, "r": 0.8, "seed": 71, "takes": true})
	k.block(Vector3(LEFT, 230.4, -760.0), Vector3(FROM, 232.0, FRONT), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.34, "r": 0.6})
	k.close()

# ── 변압기 셋 ──────────────────────────────────────────────

var tips: Array = []      # 변압기마다 고압 부싱 셋의 끝

# 첫째의 뚜껑은 발판보다 두 뼘 낮다. 같은 높이면 발판이 왼쪽으로 이어진 것처럼 보인다
func _one() -> void:
	var a: Vector3 = D[0]
	_pit(262.0, 742.0, -78.0, -300.0)
	w.transformer(300.0, 700.0, 474.0, GROUND, -120.0, -262.0, {"ribs": [494.0, 556.0, 628.0, 690.0], "box": [578.0, 616.0], "low": [648.0, 662.0, 676.0]})
	w.radiator(312.0, 392.0, 484.0, 580.0, -78.0, -120.0, {"pitch": 5.6})
	w.radiator(402.0, 482.0, 484.0, 580.0, -78.0, -120.0, {"pitch": 5.6})
	w.oil_drum(304.0, 456.0, 428.0, -222.0, 19.0, 474.0, 440.0)
	k.letters("t1", Vector3(525.0, 532.0, -120.0), 30.0, Kit.F.WALL, WHITEWASH, 0.84)
	tips.append([w.bushing(Vector3(476.0, 474.0, -186.0), -11.0, 78.0, 9.6), w.bushing(Vector3(552.0, 474.0, -186.0), 0.0, 78.0, 9.6), w.bushing(Vector3(628.0, 474.0, -186.0), 11.0, 78.0, 9.6)])
	w.gallery(a.x, a.y, a.z, [a.x + 22.0, a.x + 98.0, a.y - 22.0], -120.0)

func _two() -> void:
	_pit(1084.0, 1628.0, -78.0, -360.0)
	w.transformer(1140.0, 1580.0, 392.0, GROUND, -126.0, -306.0, {"ribs": [1166.0, 1218.0, 1290.0, 1346.0, 1428.0, 1496.0, 1558.0], "box": [1236.0, 1282.0], "ladder": 1392.0, "low": [1512.0, 1528.0, 1544.0], "tint": PowerParts.CASE * 1.04})
	w.radiator(966.0, 1096.0, 380.0, 572.0, -140.0, -250.0, {"pitch": 6.4, "legs": GROUND})
	for y in [398.0, 552.0]:      # 방열기와 몸통을 잇는 기름관
		w.run([Vector3(1090.0, float(y), -196.0), Vector3(1146.0, float(y), -196.0)], 7.0, {"tint": PowerParts.CASE * 0.8})
		w.collar(Vector3(1118.0, float(y), -196.0), 7.0, Vector3.RIGHT, PowerParts.MAST)
	w.oil_drum(1146.0, 1322.0, 338.0, -262.0, 25.0, 392.0, 1306.0)
	k.letters("t2", Vector3(1318.0, 452.0, -126.0), 38.0, Kit.F.WALL, WHITEWASH, 0.84)
	tips.append([w.bushing(Vector3(1376.0, 392.0, -206.0), -12.0, 96.0, 12.6, true), w.bushing(Vector3(1452.0, 392.0, -206.0), 0.0, 96.0, 12.6, true), w.bushing(Vector3(1530.0, 392.0, -206.0), 12.0, 96.0, 12.6, true)])
	w.wing(D[1].x, D[1].y, D[1].z, float(FIRE[0][1]), 1.0)
	w.gallery(D[2].x, D[2].y, D[2].z, [D[2].x + 20.0, D[2].y - 20.0], -126.0, 392.0)
	w.gallery(D[3].x, D[3].y, D[3].z, [D[3].x + 26.0, D[3].x + 116.0], -126.0)

func _three() -> void:
	_pit(1846.0, 2640.0, -80.0, -440.0)
	w.transformer(2022.0, 2566.0, 352.0, GROUND, -132.0, -372.0, {"ribs": [2046.0, 2102.0, 2182.0, 2238.0, 2320.0, 2372.0, 2446.0, 2526.0], "box": [2262.0, 2314.0], "ladder": 2408.0, "tint": PowerParts.CASE * 1.08})
	for e in [[1856.0, 1922.0], [1932.0, 1998.0]]:
		w.radiator(float(e[0]), float(e[1]), 330.0, 574.0, -140.0, -290.0, {"pitch": 7.2, "legs": GROUND})
	for y in [352.0, 552.0]:
		w.run([Vector3(1990.0, float(y), -214.0), Vector3(2030.0, float(y), -214.0)], 9.0, {"tint": PowerParts.CASE * 0.8})
	w.oil_drum(2392.0, 2594.0, 282.0, -322.0, 32.0, 352.0, 2412.0)
	k.letters("t3", Vector3(2279.0, 436.0, -132.0), 50.0, Kit.F.WALL, WHITEWASH, 0.84)
	tips.append([w.bushing(Vector3(2084.0, 352.0, -236.0), -13.0, 128.0, 16.4, true), w.bushing(Vector3(2188.0, 352.0, -236.0), 0.0, 128.0, 16.4, true), w.bushing(Vector3(2292.0, 352.0, -236.0), 13.0, 128.0, 16.4, true)])
	w.gallery(D[4].x, D[4].y, D[4].z, [D[4].x + 40.0, D[4].y - 20.0], -132.0)
	w.gallery(D[5].x, D[5].y, D[5].z, [D[5].x + 18.0, D[5].y - 18.0], -132.0, 352.0)
	w.gallery(D[6].x, D[6].y, D[6].z, [D[6].x + 24.0, D[6].x + 128.0], -132.0)
	# 셋째에서 나온 저압 덕트. 마지막 방화벽을 뚫고 시설 본체의 벽으로 들어간다
	w.bus_duct(2566.0, HOME, 398.0, 448.0, -292.0, -356.0, GROUND, [2702.0, 3060.0])
	w.wing(D[7].x, D[7].y, D[7].z, float(FIRE[2][1]), 1.0)

# ── 하늘을 지나는 세 가닥 ─────────────────────────────────────

func _bus() -> void:
	for i in 3:
		var z: float = PHASES[i]
		var from: Vector3 = w.through(FROM, 325.0, [-125.0, -215.0, -305.0][i], 118.0, 19.0, 1.0)
		var one := Vector3(891.0, 0.0, z)
		var two := Vector3(1773.0, 0.0, z)
		one.y = w.prop(one.x, float(FIRE[0][2]), z, float(FIRE[0][2]) - 66.0, 12.0).y
		two.y = w.prop(two.x, float(FIRE[1][2]), z, float(FIRE[1][2]) - 78.0, 14.0).y
		var end: Vector3 = tips[2][i]
		w.wire(from, one, 44.0, 2.2, 10.0)
		w.wire(one, two, 58.0, 2.3, 10.0)
		w.wire(two, end, 30.0, 2.4, 10.0)
		var a: Vector3 = tips[0][i]
		var b: Vector3 = tips[1][i]
		w.wire(PowerParts.on_wire(from, one, 44.0, a.x) + Vector3(0.0, 5.0, 0.0), a, 4.0, 2.0)
		w.wire(PowerParts.on_wire(one, two, 58.0, b.x) + Vector3(0.0, 5.0, 0.0), b, 4.0, 2.1)

# ── 시설 본체와 나가는 문 ─────────────────────────────────────

func _home() -> void:
	const TOP: float = 120.0
	const DOOR := Vector2(3446.0, 3514.0)
	const PANE := Rect2(3236.0, 236.0, 132.0, 60.0)
	var skin: Dictionary = {"tint": Parts.CONC * 0.80, "b": Vector4(132.0, 112.0, 0.9, 0.6), "wear": 0.16, "r": 0.8, "seed": 93, "takes": true}      # 창과 문의 둘레가 조각난 벽이라 닳은 모서리를 줄인다
	k.mass(Vector3(HOME, TOP, -900.0), Vector3(4600.0, GROUND, FRONT), {"sides": "lt", "hollow": true})
	for e in [[HOME, TOP, PANE.position.x, GROUND], [PANE.end.x, TOP, DOOR.x, GROUND], [DOOR.y, TOP, 4600.0, GROUND], [DOOR.x, TOP, DOOR.y, 438.0], [PANE.position.x, TOP, PANE.end.x, PANE.position.y], [PANE.position.x, PANE.end.y, PANE.end.x, GROUND]]:
		k.block(Vector3(float(e[0]), float(e[1]), FRONT - 20.0), Vector3(float(e[2]), float(e[3]), FRONT), Kit.M.CONCRETE, skin)
	k.block(Vector3(HOME, TOP, -900.0), Vector3(HOME + 20.0, GROUND, FRONT - 20.0), Kit.M.CONCRETE, skin)
	k.block(Vector3(HOME, TOP - 1.6, -900.0), Vector3(4600.0, TOP + 8.0, FRONT), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.36, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.6, "r": 1.0})
	k.close()
	# 제어실의 창. 천장 등 두 줄과 배전반의 윗부분이 들여다보인다. 다음 방에서는 이 창으로 이 마당을 내다본다
	k.card(FRONT - 14.0)
	k.block(Vector3(PANE.position.x - 14.0, PANE.position.y - 14.0, FRONT - 18.0), Vector3(PANE.end.x + 14.0, PANE.end.y + 14.0, FRONT - 17.0), Kit.M.GLOW, {"tint": PowerParts.TUBE, "b": Vector4(0.10, 0.0, 0.0, 0.0)})      # 구멍보다 넓어야 비껴 볼 때 뒤가 비치지 않는다
	for e in [[8.0, 84.0, 9.0], [62.0, 126.0, 15.0]]:
		k.block(Vector3(PANE.position.x + float(e[0]), PANE.position.y + float(e[2]), FRONT - 17.0), Vector3(PANE.position.x + float(e[1]), PANE.position.y + float(e[2]) + 2.2, FRONT - 16.4), Kit.M.GLOW, {"tint": PowerParts.TUBE, "b": Vector4(1.6, 0.0, 0.0, 0.0)})
	for e in [[-14.0, 61.0, 31.0], [66.0, 146.0, 28.0]]:
		p.plate(Vector3(PANE.position.x + float(e[0]), PANE.position.y + float(e[2]), FRONT - 16.6), Vector3(PANE.position.x + float(e[1]), PANE.end.y + 14.0, FRONT - 16.0), PowerParts.MAST * 0.5)
	for x in [PANE.position.x, PANE.position.x + 43.0, PANE.position.x + 87.0, PANE.end.x - 3.0]:
		p.plate(Vector3(float(x), PANE.position.y, FRONT - 15.0), Vector3(float(x) + 3.0, PANE.end.y, FRONT - 11.0), PowerParts.MAST * 0.7)
	for y in [PANE.position.y, PANE.end.y - 3.0]:
		p.plate(Vector3(PANE.position.x, float(y), FRONT - 15.0), Vector3(PANE.end.x, float(y) + 3.0, FRONT - 11.0), PowerParts.MAST * 0.7)
	k.uncard()
	k.card(FRONT + 2.0)
	for e in [[-5.0, -5.0, 137.0, 0.0], [-5.0, 60.0, 137.0, 65.0], [-5.0, 0.0, 0.0, 60.0], [132.0, 0.0, 137.0, 60.0]]:
		p.plate(Vector3(PANE.position.x + float(e[0]), PANE.position.y + float(e[1]), FRONT), Vector3(PANE.position.x + float(e[2]), PANE.position.y + float(e[3]), FRONT + 2.0), PowerParts.MAST * 0.8)
	k.uncard()
	k.rect_light(Vector3(PANE.get_center().x, PANE.get_center().y, FRONT - 8.0), Vector3(62.0, 0.0, 0.0), Vector3(0.0, 26.0, 0.0), Vector3(0.0, 0.25, 1.0).normalized(), PowerParts.WHITE, 2.4, 60.0, 88.0, G.HOME)
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, ROOM)

# 바닥에 드러난 전선. 몸통 앞의 함에서 내려와 턱을 넘고 방전 구간의 기둥까지 땅을 긴다. 왜 거기서 불꽃이 튀는지 눈으로 따라갈 수 있다
func _feeds() -> void:
	for e in [[1259.0, -100.0, 1226.0, 1.0], [2288.0, -102.0, 2180.0, 1.25]]:
		var x: float = float(e[0])
		var to: float = float(e[2])
		w.rod(Vector3(x - 7.0, 552.0, float(e[1])), Vector3(x - 7.0, GROUND - 9.0, float(e[1])), 2.8 * float(e[3]), Color(0.022, 0.023, 0.023), Kit.M.RUBBER)
		w.lay([Vector3(x - 7.0, GROUND, -66.0), Vector3(x - 12.0, GROUND, -52.0), Vector3(lerpf(x, to, 0.6), GROUND, -37.0), Vector3(to, GROUND, -20.0)], 3.0 * float(e[3]), floor_)

# ── 때와 자국 ────────────────────────────────────────────────

func _wear() -> void:
	const GRIME := Color(0.046, 0.048, 0.044)
	for e in [[3222.0, 122.0, 9.0, 88.0], [3300.0, 302.0, 40.0, 26.0], [3560.0, 122.0, 15.0, 120.0], [3420.0, 122.0, 7.0, 46.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + float(e[3]), FRONT), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, GRIME, 0.7, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(3372.0, 498.0, FRONT), Vector2(24.0, 70.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 82.0)
	# 방화벽의 앞 끝. 윗면에서 흘러내린 물과 바퀴에 긁힌 자리
	for i in 3:
		var e: Array = FIRE[i]
		k.mark(Kit.K.RUN, Vector3(lerpf(float(e[0]), float(e[1]), [0.62, 0.30, 0.74][i]), float(e[2]) + 4.0 + [44.0, 70.0, 96.0][i], FACE), Vector2([9.0, 13.0, 11.0][i], [44.0, 70.0, 96.0][i]), Kit.F.WALL, GRIME, 0.8, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.SCUFF, Vector3(1756.0, 548.0, FACE), Vector2(18.0, 9.0), Kit.F.WALL, Color(0.20, 0.21, 0.20), 0.6)
	for i in 3:
		k.mark(Kit.K.RUN, Vector3(FROM, 325.0 + 78.0, [-125.0, -215.0, -305.0][i]), Vector2(13.0, 58.0), Kit.F.SIDE, Color(0.058, 0.044, 0.034), 0.62, Vector4(3.6, 0.0, 0.0, 0.0))
	# 기름받이 앞에 샌 기름, 덮개의 틈에 고인 물, 마당의 금
	for e in [[1180.0, -66.0, 40.0, 8.0], [2110.0, -64.0, 56.0, 9.0], [430.0, -66.0, 30.0, 7.0]]:
		k.mark(Kit.K.OIL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.018, 0.018, 0.019), 0.8)
	for e in [[772.0, -150.0, 58.0, 44.0], [1668.0, -210.0, 40.0, 70.0], [2726.0, -120.0, 74.0, 40.0], [3080.0, -40.0, 66.0, 12.0], [196.0, -30.0, 52.0, 11.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.020, 0.022, 0.021), 0.9)
	k.mark(Kit.K.CRACK, Vector3(790.0, GROUND, -320.0), Vector2(70.0, 60.0), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, 30.0)
	k.mark(Kit.K.SCUFF, Vector3(3480.0, GROUND, -14.0), Vector2(60.0, 16.0), Kit.F.TOP, Color(0.10, 0.105, 0.10), 0.5)

# ── 바닥 밑 ────────────────────────────────────────────────

func _below() -> void:
	k.zone = "low"
	var low: float = w.trough(LEFT, RIGHT, GROUND, EDGE, {"fat": 1.7, "many": [1, 3, 2]})
	var ru: RefCounted = Ruin.new(k)
	ru.earth(LEFT, RIGHT, low - 31.0, EDGE, {"group": G.EARTH, "seed": 11, "power": 0.44, "fill": Color(0.058, 0.058, 0.050), "clay": Color(0.034, 0.037, 0.034)})
	k.zone = "near"

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	st.skylight(0.0, 3600.0, GROUND, 0.17, {"col": Color(0.80, 1.0, 0.90), "group": G.SKY})
	for i in 3:
		var at: Vector3 = LAMPS[i][0]
		var top: float = float(FIRE[i][2])
		p.flood(at, LAMPS[i][1], [Vector2(34.0, 24.0), Vector2(52.0, 34.0), Vector2(46.0, 30.0)][i], float(LAMPS[i][2]), [24.0, 34.0, 34.0][i], [43.0, 58.0, 58.0][i], [G.ONE, G.TWO, G.THREE][i], PowerParts.WHITE, PowerParts.MAST)
		var foot: float = float(FIRE[i][0]) + 12.0
		w.rod(Vector3(foot, top + 1.0, at.z), Vector3(foot, at.y - 12.0, at.z), 2.4, PowerParts.MAST)
		w.rod(Vector3(foot, at.y - 12.0, at.z), Vector3(at.x + 12.0, at.y - 12.0, at.z), 2.4, PowerParts.MAST)
	# 첫째 등에서 옆으로 번지는 몫. 넓은 면에서 나오게 해서 기름통의 그림자가 왼쪽 벽에 또렷이 맺히지 않는다. 또렷하면 사람의 머리와 어깨로 보인다
	k.rect_light(Vector3(842.0, 318.0, -100.0), Vector3(0.0, 0.0, 96.0), Vector3(0.0, 92.0, 0.0), Vector3(-0.97, 0.24, -0.05).normalized(), PowerParts.WHITE, 8.5, 40.0, 66.0, G.SOFT)
	# 마지막 발판 밑의 형광등. 방화벽과 시설 본체 사이의 그늘에서 바닥만 밝힌다
	p.tube(Vector3(3000.0, D[7].z + 20.0, -30.0), 34.0, 60.0, G.HOME, PowerParts.WHITE)
	st.wall_lamp(Vector3(3408.0, 300.0, FRONT), 40.0, {"power": 420.0, "col": PowerParts.WHITE, "glass": PowerParts.TUBE, "group": G.HOME, "yaw": 20.0, "feed": 30.0, "tint": PowerParts.MAST})
