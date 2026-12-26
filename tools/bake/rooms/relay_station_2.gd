extends RefCounted

# 통신 중계소의 셋째 방(4막). 송신탑이 선 마당이다.
# 왼쪽 끝은 요원이 빠져나온 송신기실의 옆벽이고, 거기서 나온 도파관이 마당을 가로질러 차단기 함으로 들어간다. 차단기를 지난 도파관은 송신탑의 기단으로 간다.
# 탑은 마당 한가운데의 콘크리트 기단에 섰고, 지선이 왼쪽 아래의 앵커 블록 둘에서 오른쪽 위의 탑으로 화면을 가로지른다. 오른쪽 끝은 잠긴 문과 관리동의 벽이다.
# 발판은 앵커 블록 둘, 투광등의 배전함, 차단기 함, 관리동 앞의 콘크리트 단이다.
#
# 재질과 등에는 색을 두지 않고, 푸른 밤과 따뜻한 등의 차이는 look.json 이 만든다. 주광은 기단의 네 모서리에서 탑을 올려다보는 투광등이다. 빛을 받은 탑이 마당을 은은하게 되비춘다.
# 차단기를 내리면 이 등이 모두 꺼지고 탑은 하늘에 검은 골조로만 남는다. 그래서 등이 켜진 모습을 한 벌 더 굽는다. 게임은 켜 둔 채로 시작한다
# (scripts/Interference.gd). 신호를 보내는 동안에는 탑의 꼭대기에서 옅은 물결이 퍼진다.
# 하늘은 저격수의 조준선과 드론이 지나는 자리라 비워 둔다. 항공 장애등은 두지 않는다. 화면의 붉은 신호와 겹치기 때문이다.
#     python tools/bake/bake.py shoot relay_station_2 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view relay_station_2 <그림.jpg> --cam "640,440;1146,440;1652,440;2100,440;2560,440" --lit 1

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")
const Tower: GDScript = preload("res://tools/bake/parts/Tower.gd")

const NAME: String = "relay_station_2"
const LEFT: float = -900.0          # 땅을 이어 놓는 양 끝
const RIGHT: float = 4300.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const REAR: float = -1500.0         # 마당의 뒤 끝. 울타리가 선다
const HALL: float = 60.0            # 송신기실의 오른쪽 옆면
const FRONT: float = -16.0          # 문이 난 벽의 앞면. 문을 그리는 부품이 이 깊이에 맞춰져 있다
const HOUSE: float = 2470.0         # 관리동의 왼쪽 옆면
const DEEP: float = -58.0           # 잠긴 문이 선 데의 벽은 뒤로 물러나 있다
const STEP: float = 3002.0          # 벽이 문의 깊이로 나오는 자리
const TOP: float = 214.0            # 송신기실과 관리동의 지붕
const DOOR := Vector2(3046.0, 3114.0)
const FOOT := Vector3(2105.0, 456.0, -880.0)      # 탑이 선 자리
const HALF: float = 100.0
const BASE := Vector3(232.0, 486.0, 215.0)        # 기단의 반 너비, 윗면, 반 깊이
const RING: float = 100.0           # 지선이 걸리는 고리의 높이
const SPIRE: float = -342.0         # 탑을 그리는 위 끝. 요원이 가장 높이 뛰어도 화면 밖이다
const RUN: float = -420.0           # 도파관이 마당을 가로지르는 깊이
const LEVEL: float = 552.0          # 도파관의 가운데 높이

# 빛 묶음(비트)
enum G { KEY = 1, GLOW = 2, WALL = 4, SKY = 8, DOOR = 16, EARTH = 32, HALL = 64, BACK = 128, FILL = 256 }
const POWER: int = G.KEY | G.GLOW | G.BACK      # 차단기를 내리면 꺼지는 것

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var t: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_relay_station", 2)
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.EARTH ^ POWER, "fog_lights": 0,
		"again": {"x": [600.0, 3600.0], "lights": POWER, "zones": ["mid", "mast", "near"], "never": {"mast": G.GLOW}},      # 탑이 마당으로 되비추는 빛은 탑 자신에게는 들지 않는다
		"fog": 0.00040, "fog_g": 0.42, "amb": Vector4(0.0058, 0.0060, 0.0064, 0.030),
		"fog_tint": Vector4(0.97, 0.985, 1.0, 0.0), "fog_room": Vector4(240.0, 1700.0, 0.30, 0.6),
	}

func zones() -> Dictionary:
	var out: Dictionary = {
		"land": {"scale": 1.2, "spp": 16, "fog": 0.0, "fog_lights": 0, "far": 60000.0, "together": 0.02, "clean": []},
		"mid": {"scale": 1.6, "spp": 72, "far": 9000.0, "together": 0.006},
		"mast": {"scale": 1.6, "spp": 72, "far": 9000.0, "together": 0.004},
		"on": {"scale": 1.6, "spp": 72, "far": 9000.0, "lights": 0xFFFF ^ G.EARTH, "lit": true},      # 켜진 등의 유리
		"near": {"scale": 1.7, "spp": 64},
		"low": {"scale": 1.0, "spp": 64, "lights": G.EARTH, "fog_lights": 0},
	}.merged(Night.zones())
	out["far"]["far"] = 60000.0
	return out

# 앞쪽 두 등에서 탑을 따라 오르는 빛. 탑의 앞뒤 골조 사이에 놓는다
func beams() -> Array:
	var out: Array = []
	for e in [["left", -1.0], ["right", 1.0]]:
		var a: Vector3 = _lamp(float(e[1]), 1.0)
		out.append({"name": str(e[0]), "lit": true, "from": a, "to": Vector3(FOOT.x - 60.0 * float(e[1]), -120.0, FOOT.z), "wide": 20.0, "fog_lights": G.KEY, "fog": 0.00034, "eye": FOOT.x, "soft": [60.0, 6.0, 90.0], "floor": FOOT.y + 30.0, "order": [[FOOT.z, 1.0]]})
		# 유리 바로 앞의 공기가 가장 밝다. 등이 켜져 있는 것이 이것으로 보인다
		out.append({"name": "glare_" + str(e[0]), "lit": true, "from": a + Vector3(0.0, 4.0, 0.0), "to": a + Vector3(-52.0 * float(e[1]), -236.0, 4.0), "wide": 24.0, "fog_lights": G.KEY, "fog": 0.00026, "behind": -600.0, "eye": FOOT.x, "soft": [170.0, 4.0, 60.0], "floor": BASE.y + 2.0, "order": [[-620.0, 1.0]]})
	return out

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE], "moves": [],
		"bulbs": {"x": [FOOT.x], "from": -9000.0, "ramp": 1.0, "reach": 100000.0, "rest": 0.82},      # 네 등이 함께 켜지고 꺼진다. 신호를 보내는 동안 조금 더 밝다
		"air": [[FOOT.x, SPIRE - 40.0, FOOT.z, 150.0, 1300.0]],
		"hides": [[HOUSE, TOP, -900.0, STEP, GROUND, DEEP], [STEP, TOP, -900.0, 4200.0, GROUND, FRONT], [LEFT, TOP, -900.0, HALL, GROUND, FRONT]]}

func spots() -> Dictionary:
	return {}

# 기단의 네 모서리에 앉은 등의 자리. side 는 왼쪽 -1 과 오른쪽 1, face 는 앞 1 과 뒤 -1 이다
func _lamp(side: float, face: float) -> Vector3:
	return Vector3(FOOT.x + 182.0 * side, BASE.y - 40.0, FOOT.z + (184.0 if face > 0.0 else -176.0))

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	t = Tower.new(kit)
	s = Night.new(kit, GROUND)
	D = st.decks(map)
	_sky()
	_land()
	k.zone = "near"
	_ground()
	k.zone = "mid"
	st.fence(LEFT, 3900.0, GROUND, REAR + 8.0, {"coil": false, "side": -1.0, "tint": Tower.ZINC})
	_base()
	k.zone = "mast"
	t.tower(FOOT, HALF, SPIRE, 178.0, {"ring": [RING], "eye": FOOT.x - 760.0})
	k.zone = "mid"
	t.spare(800.0, 1150.0, GROUND, -800.0, 54.0, 4)
	_run()
	k.zone = "near"
	_hall()
	_decks()
	_stays()
	_house()
	_below()
	_wear()
	_lights()

# ── 하늘과 울타리 너머 ───────────────────────────────────────

const HORIZON: float = 300.0

func _sky() -> void:
	s.sky({"top": Color(0.0060, 0.0062, 0.0066), "low": Color(0.0235, 0.0238, 0.0244), "glow": Color(0.0150, 0.0150, 0.0148), "reach": 120.0, "clouds": 0.85, "horizon": HORIZON, "seed": 77})
	s.city(-60.0, 1340.0, 322.0, 26.0, 70.0, 0.93, {"lit": 0.0, "seed": 41, "mist": 60.0, "big": 0.55, "gap": 0.32})

# 울타리 너머의 빈터와 시설의 외벽. 첫 방에서 보이던 것과 같은 시설의 다른 쪽이다
func _land() -> void:
	k.zone = "land"
	k.kind = Night.GHOST
	k.solid(Vector3(-2600.0, GROUND + 2.0, -2700.0), Vector3(5600.0, GROUND + 40.0, REAR - 6.0), Kit.M.FAR, {"tint": Color(0.070, 0.070, 0.070), "b": Vector4(0.16, 1.0, 0.0, 0.0)}, {"sides": "t"})
	for e in [[-2600.0, -300.0, 352.0], [-300.0, 420.0, 296.0], [420.0, 1180.0, 368.0], [1180.0, 1560.0, 312.0], [1560.0, 2660.0, 384.0], [2660.0, 3300.0, 330.0], [3300.0, 5600.0, 366.0]]:
		k.solid(Vector3(float(e[0]), float(e[2]), -3100.0), Vector3(float(e[1]), GROUND + 30.0, -2660.0 - (float(e[2]) - 262.0) * 0.4), Kit.M.FAR, {"tint": Color(0.085, 0.085, 0.085), "b": Vector4(0.42, 1.0, 0.0, 0.0)}, {"sides": ""})
	k.card(-2640.0)
	for e in [[96.0, 420.0, 0.09], [152.0, 420.0, 0.05], [660.0, 452.0, 0.07], [1310.0, 404.0, 0.10], [1366.0, 404.0, 0.05], [1980.0, 470.0, 0.06], [2460.0, 450.0, 0.08], [2900.0, 420.0, 0.06]]:
		k.block(Vector3(float(e[0]) - 15.0, float(e[1]) - 13.0, -2644.0), Vector3(float(e[0]) + 15.0, float(e[1]) + 13.0, -2641.0), Kit.M.GLOW, {"tint": Tower.TUBE_, "b": Vector4(float(e[2]), 0.0, 0.0, 0.0)})
	k.uncard()
	_others()
	k.kind = Kit.SOLID

# 시설의 다른 탑 둘. 공기에 묻혀 윤곽만 보인다. 탑마다 지선이 곧게 내려온다
func _others() -> void:
	const HAZE: Dictionary = {"tint": Color(0.050, 0.050, 0.050), "b": Vector4(0.46, 1.0, 0.0, 0.0)}
	for e in [[470.0, -2480.0, 19.0, -330.0], [1590.0, -2560.0, 15.0, -120.0]]:
		var x: float = float(e[0])
		var z: float = float(e[1])
		var half: float = float(e[2])
		var top: float = float(e[3])
		k.card(z)
		for q in [-half, half]:
			k.block(Vector3(x + float(q) - 2.4, top, z - 2.0), Vector3(x + float(q) + 2.4, GROUND, z), Kit.M.FAR, HAZE)
		var y: float = GROUND
		var side: float = 1.0
		while y > top + half * 3.0:
			k.bar(Kit.S.BOX, Vector3(x - half * side, y, z - 1.0), Vector3(x + half * side, y - half * 3.0, z - 1.0), 1.5, 1.0, Kit.M.FAR, HAZE)
			y -= half * 3.0
			side = -side
		for q in [[0.12, 0.62], [0.12, -0.70], [0.52, 0.34], [0.52, -0.38]]:
			var high: float = lerpf(top, GROUND, float(q[0]))
			k.bar(Kit.S.BOX, Vector3(x, high, z - 1.0), Vector3(x + (GROUND - top) * float(q[1]), GROUND, z - 1.0), 1.0, 1.0, Kit.M.FAR, HAZE)
		k.uncard()

# ── 마당 ────────────────────────────────────────────────────

func _dice(n: int) -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	d.seed = n * 7919 + 31
	return d

func _ground() -> void:
	floor_ = k.mass(Vector3(LEFT, GROUND, REAR), Vector3(RIGHT, GROUND + 10.0, EDGE), {"sides": "t", "look": "floor"})
	k.block(Vector3(LEFT, GROUND + 0.8, REAR), Vector3(RIGHT, GROUND + 9.0, -64.0), Kit.M.CONCRETE, t.conc(0.44, {"b": Vector4(334.0, 268.0, 1.0, 1.0), "r": 1.0, "seed": 67, "takes": true}))
	k.block(Vector3(LEFT, GROUND - 0.6, -64.0), Vector3(RIGHT, GROUND + 9.0, -54.4), Kit.M.CONCRETE, t.conc(0.38, {"b": Vector4(96.0, 0.1, 0.8, 0.6), "r": 1.0}))
	k.block(Vector3(LEFT, GROUND + 1.8, -57.0), Vector3(RIGHT, GROUND + 9.0, EDGE - 1.0), Kit.M.CONCRETE, t.conc(0.26, {"r": 0.0}))      # 길의 판 사이 이음매에 보이는 밑바닥
	var d: RandomNumberGenerator = _dice(12)
	var x: float = LEFT
	while x < RIGHT - 1.0:      # 첫 방과 같은 콘크리트 길. 판의 길이가 저마다 다르다
		var to: float = minf(x + d.randf_range(88.0, 132.0), RIGHT)
		k.block(Vector3(x + 0.6, GROUND + d.randf_range(0.0, 0.5), -54.0), Vector3(to - 0.6, GROUND + 9.0, EDGE), Kit.M.CONCRETE, t.conc(d.randf_range(0.46, 0.58), {"r": 1.1, "wear": 0.7, "b": Vector4(0.0, 0.0, 0.7, 0.6), "takes": true}))
		x = to
	st.lip(LEFT, RIGHT, GROUND - 0.15, 3.0, EDGE + 0.25, 0.14)
	k.close()

# ── 기단 ────────────────────────────────────────────────────

func _base() -> void:
	var c: Dictionary = t.conc(0.86, {"seed": 83, "b": Vector4(232.0, 0.0, 0.9, 0.8), "wear": 0.8, "takes": true, "r": 3.0})
	k.solid(Vector3(FOOT.x - BASE.x, BASE.y, FOOT.z - BASE.z), Vector3(FOOT.x + BASE.x, GROUND, FOOT.z + BASE.z), Kit.M.CONCRETE, c, {"sides": "tlr"})
	k.solid(Vector3(FOOT.x - 138.0, FOOT.y, FOOT.z - 138.0), Vector3(FOOT.x + 138.0, BASE.y, FOOT.z + 138.0), Kit.M.CONCRETE, t.conc(0.52, {"seed": 84, "wear": 0.8, "r": 2.4}), {"sides": "tlr"})
	k.letters("base", Vector3(FOOT.x, 545.0, FOOT.z + BASE.z), 34.0, Kit.F.WALL, Color(0.42, 0.417, 0.405), 0.6)
	for side in [-1.0, 1.0]:
		var a: Vector3 = _lamp(float(side), 1.0)
		t.uplight(a, BASE.y, Vector3(FOOT.x - 40.0 * float(side), 40.0, FOOT.z + 70.0), 700.0, {"group": G.KEY, "inner": 22.0, "outer": 46.0, "shine": 14.0, "on": "on"})
		var b: Vector3 = _lamp(float(side), -1.0)
		t.uplight(b, BASE.y, Vector3(FOOT.x - 10.0 * float(side), 40.0, FOOT.z + 60.0), 460.0, {"group": G.BACK, "inner": 22.0, "outer": 46.0, "shine": 14.0, "size": Vector2(18.0, 13.0), "on": "on"})

# ── 도파관 ──────────────────────────────────────────────────

# 송신기실의 옆벽에서 나와 마당을 가로지르고, 차단기 함을 지나 기단으로 들어간 다음, 탑의 속을 타고 오른다
func _run() -> void:
	var c: Vector3 = D[3]
	var was: int = k._p.size()
	t.guide([Vector3(HALL - 4.0, LEVEL, RUN), Vector3(c.x - 44.0, LEVEL, RUN), Vector3(c.x - 44.0, LEVEL, -46.0), Vector3(c.x + 8.0, LEVEL, -46.0)], 8.0, 5.0)
	t.guide([Vector3(c.y - 8.0, LEVEL - 28.0, -46.0), Vector3(c.y + 34.0, LEVEL - 28.0, -46.0), Vector3(c.y + 34.0, LEVEL - 28.0, FOOT.z), Vector3(FOOT.x + BASE.x - 2.0, LEVEL - 28.0, FOOT.z)], 8.0, 5.0)
	st.settle(was)
	for x in [142.0, 306.0, 452.0, 634.0, 780.0, 962.0, 1124.0, 1290.0, 1466.0, 1618.0, 1790.0, 1934.0, 2096.0]:
		t.rack(float(x), GROUND, [LEVEL + 5.4], RUN, 13.0)
	was = k._p.size()
	for z in [-210.0, -430.0, -660.0]:      # 차단기에서 기단으로 가는 데를 받치는 기둥
		k.block(Vector3(c.y + 31.6, LEVEL - 22.6, float(z) - 2.0), Vector3(c.y + 36.4, GROUND, float(z) + 2.0), Kit.M.PAINT, t.paint(Tower.BOLD, 0.5))
		k.block(Vector3(c.y + 24.0, LEVEL - 22.6, float(z) - 3.0), Vector3(c.y + 44.0, LEVEL - 19.0, float(z) + 3.0), Kit.M.PAINT, t.paint(Tower.BOLD, 0.5))
	st.settle(was)
	k.zone = "mast"
	k.card(FOOT.z + 10.0)
	k.block(Vector3(FOOT.x + 26.0, SPIRE, FOOT.z + 2.0), Vector3(FOOT.x + 42.0, FOOT.y, FOOT.z + 12.0), Kit.M.PAINT, t.paint(Tower.GUIDE * 0.7, 0.3, {"r": 0.6}))
	for y in [398.0, 246.0, 118.0, -30.0, -186.0]:
		k.block(Vector3(FOOT.x + 22.6, float(y) - 1.6, FOOT.z), Vector3(FOOT.x + 45.4, float(y) + 1.6, FOOT.z + 14.0), Kit.M.PAINT, t.paint(Tower.GUIDE * 0.45, 0.4))
	k.uncard()
	k.zone = "mid"

# ── 송신기실의 옆벽 ──────────────────────────────────────────

func _hall() -> void:
	var skin: Dictionary = {"tint": Parts.CONC * 0.66, "b": Vector4(118.0, 104.0, 0.9, 0.6), "wear": 0.5, "r": 0.8, "seed": 73, "takes": true}
	k.mass(Vector3(LEFT, TOP, -900.0), Vector3(HALL, GROUND, FRONT), {"sides": "rt", "hollow": true})
	k.block(Vector3(LEFT, TOP, FRONT - 20.0), Vector3(HALL, GROUND, FRONT), Kit.M.CONCRETE, skin)
	k.block(Vector3(HALL - 20.0, TOP, -900.0), Vector3(HALL, GROUND, FRONT - 20.0), Kit.M.CONCRETE, skin)
	k.block(Vector3(LEFT, TOP, -900.0), Vector3(HALL, TOP + 8.0, FRONT), Kit.M.CONCRETE, t.conc(0.44, {"r": 1.0}))
	k.block(Vector3(HALL - 1.0, LEVEL - 26.0, RUN - 28.0), Vector3(HALL + 2.4, LEVEL + 24.0, RUN + 28.0), Kit.M.PAINT, t.paint(Tower.BOLD, 0.5))      # 도파관이 나오는 자리의 쇠판
	k.block(Vector3(HALL - 1.0, 300.0, -700.0), Vector3(HALL + 1.6, 396.0, -580.0), Kit.M.PAINT, t.paint(Tower.BOLD * 0.35, 0.3))      # 송신기의 열을 빼는 바람구멍
	for i in 11:
		k.block(Vector3(HALL, 305.0 + 8.4 * float(i), -697.0), Vector3(HALL + 2.8, 308.0 + 8.4 * float(i), -583.0), Kit.M.PAINT, t.paint(Tower.BOLD, 0.4))
	k.block(Vector3(HALL - 1.0, 497.0, -190.0), Vector3(HALL + 1.2, GROUND, -134.0), Kit.M.PAINT, t.paint(Tower.BOLD * 0.6, 0.5))      # 요원이 나온 문
	k.block(Vector3(HALL - 1.0, 502.0, -186.0), Vector3(HALL + 2.4, GROUND, -138.0), Kit.M.PAINT, t.paint(Tower.BOLD * 1.3, 0.5))
	k.close()

# ── 발판 ────────────────────────────────────────────────────

func _decks() -> void:
	# 지선의 앵커 블록 둘. 무게로 버티는 덩어리라 앞뒤로 두껍다
	t.plinth(D[0].x, D[0].y, D[0].z, GROUND, -168.0, {"tint": 0.72, "thick": 16.0, "in": 9.0})
	t.plinth(D[1].x, D[1].y, D[1].z, GROUND, -176.0, {"tint": 0.68, "thick": 16.0, "in": 9.0, "joint": 88.0})
	# 투광등의 배전함. 전선관이 기단의 등으로 간다
	var c: Vector3 = D[2]
	st._deck(c.x, c.y, c.z, -76.0, 6.4, {"solid": true})
	t.cabinet(c.x + 6.0, c.y - 6.0, c.z + 6.0, GROUND, -74.0, -12.0, {"doors": 2, "skip": [1]})
	var was: int = k._p.size()
	for i in 2:
		var x: float = c.x + 52.0 + 11.0 * float(i)
		st.run([Vector3(x, GROUND - 5.0, -70.0), Vector3(x, GROUND - 5.0, FOOT.z + BASE.z + 6.0), Vector3(x, BASE.y - 5.0, FOOT.z + BASE.z + 6.0), Vector3(x, BASE.y - 5.0, FOOT.z + BASE.z - 24.0)], 2.6, {"tint": Tower.ZINC * 0.7, "bend": 7.0})
	st.settle(was)
	# 차단기
	var e: Vector3 = D[3]
	t.breaker(e.x, e.y, e.z, GROUND, -92.0)
	# 관리동 앞의 단
	var f: Vector3 = D[4]
	t.plinth(f.x, f.y, f.z, GROUND, DEEP - 6.0, {"tint": 0.74})
	for q in D:      # 밟는 앞 모서리의 칠. 다섯이 모두 같은 밝기로 읽히게 한다
		st.lip((q as Vector3).x, (q as Vector3).y, (q as Vector3).z - 0.2, 4.0, 6.8, 0.25)

# 지선. 앵커 판은 발판의 뒤쪽에 서서 요원의 앞을 가리지 않는다
func _stays() -> void:
	const CUT: float = -292.0
	var at := Vector2(FOOT.x - HALF - 22.0, FOOT.z + HALF + 22.0)
	t.stays(Vector3(D[0].y - 62.0, D[0].z, -112.0), at, [-640.0, -1280.0], CUT)
	t.stays(Vector3(D[1].y - 66.0, D[1].z, -118.0), at, [RING, -640.0], CUT)
	# 뒤로 가는 지선. 울타리 앞의 앵커에 걸린다
	k.zone = "mid"
	for e in [[1290.0, -1420.0, -1.0], [2890.0, -1420.0, 1.0]]:
		var x: float = float(e[0])
		k.solid(Vector3(x - 46.0, 548.0, float(e[1]) - 40.0), Vector3(x + 46.0, GROUND, float(e[1]) + 34.0), Kit.M.CONCRETE, t.conc(0.52, {"seed": 88}), {"sides": "tlr"})
		t.stays(Vector3(x, 548.0, float(e[1])), Vector2(FOOT.x + (HALF + 22.0) * float(e[2]), FOOT.z - HALF - 22.0), [RING, -640.0], CUT - 80.0, 1.8)
	k.zone = "near"

# ── 관리동과 잠긴 문 ──────────────────────────────────────────

func _house() -> void:
	var skin: Dictionary = {"tint": Parts.CONC * 0.72, "b": Vector4(118.0, 104.0, 0.9, 0.6), "wear": 0.5, "r": 0.8, "seed": 79, "takes": true}
	k.mass(Vector3(HOUSE, TOP, -900.0), Vector3(STEP, GROUND, DEEP), {"sides": "lt", "hollow": true})
	k.block(Vector3(HOUSE, TOP, DEEP - 20.0), Vector3(STEP, GROUND, DEEP), Kit.M.CONCRETE, skin)
	k.block(Vector3(HOUSE, TOP, -900.0), Vector3(HOUSE + 20.0, GROUND, DEEP - 20.0), Kit.M.CONCRETE, skin.merged({"tint": Parts.CONC * 0.40, "wear": 0.2, "b": Vector4(118.0, 104.0, 0.28, 0.25)}, true))
	k.block(Vector3(HOUSE, TOP, -900.0), Vector3(STEP, TOP + 8.0, DEEP), Kit.M.CONCRETE, t.conc(0.44, {"r": 1.0}))
	k.close()
	k.mass(Vector3(STEP, TOP, -900.0), Vector3(4200.0, GROUND, FRONT), {"sides": "lt", "hollow": true})
	k.block(Vector3(STEP, TOP, -900.0), Vector3(4200.0, TOP + 8.0, FRONT - 60.0), Kit.M.CONCRETE, t.conc(0.44, {"r": 1.0}))
	for e in [[STEP, TOP, DOOR.x, GROUND], [DOOR.y, TOP, 4200.0, GROUND], [DOOR.x, TOP, DOOR.y, 438.0]]:
		k.block(Vector3(float(e[0]), float(e[1]), FRONT - 60.0), Vector3(float(e[2]), float(e[3]), FRONT), Kit.M.CONCRETE, skin.merged({"seed": 80}, true))
	k.close()
	# 신호관을 벽에 붙드는 까치발
	k.card(-24.0)
	for x in [2486.0, 2548.0]:
		k.block(Vector3(float(x) - 2.0, 376.0, DEEP), Vector3(float(x) + 2.0, 380.0, -15.0), Kit.M.PAINT, t.paint(Tower.BOLD, 0.5))
	k.uncard()
	k.letters("ban", Vector3(2770.0, 322.0, DEEP), 30.0, Kit.F.WALL, Color(0.375, 0.372, 0.362), 0.80)
	st.downpipe(STEP - 14.0, TOP, GROUND, DEEP, 3.4, {"tint": Tower.BOLD})
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, NAME)

# ── 때와 자국 ────────────────────────────────────────────────

func _wear() -> void:
	const GRIME := Color(0.046, 0.046, 0.045)
	for e in [[2520.0, 10.0, 62.0], [2634.0, 13.0, 70.0], [2962.0, 8.0, 44.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), 220.0 + float(e[2]), DEEP), Vector2(float(e[1]), float(e[2])), Kit.F.WALL, GRIME, 0.72, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(HALL, 466.0, -640.0), Vector2(44.0, 66.0), Kit.F.SIDE, GRIME, 0.7, Vector4(5.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(HALL, 290.0, -300.0), Vector2(20.0, 74.0), Kit.F.SIDE, GRIME, 0.7, Vector4(5.0, 0.0, 0.0, 0.0))
	# 앵커 블록에서 흘러내린 물자국
	for e in [[540.0, 474.0, 7.0, 34.0], [662.0, 474.0, 11.0, 52.0], [1436.0, 444.0, 9.0, 44.0], [1520.0, 444.0, 12.0, 66.0], [2856.0, 471.0, 8.0, 40.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + float(e[3]), -11.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, GRIME, 0.8, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(1572.0, 548.0, -11.0), Vector2(20.0, 54.0), Kit.F.WALL, Color.BLACK, 0.9, Vector4.ZERO, 74.0)
	for e in [[300.0, -28.0, 70.0, 14.0], [1220.0, -30.0, 62.0, 13.0], [1770.0, -26.0, 78.0, 14.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.022, 0.022, 0.022), 0.9)
	k.mark(Kit.K.SCUFF, Vector3(3080.0, GROUND, -14.0), Vector2(60.0, 16.0), Kit.F.TOP, Color(0.10, 0.10, 0.10), 0.5)

# ── 바닥 밑 ────────────────────────────────────────────────

func _below() -> void:
	k.zone = "low"
	var ru: RefCounted = Ruin.new(k)
	ru.earth(LEFT, RIGHT, GROUND - 21.0, EDGE, {"group": G.EARTH, "seed": 13, "power": 0.86, "fill": Color(0.060, 0.060, 0.059), "clay": Color(0.036, 0.036, 0.036)})
	k.card(EDGE - 1.0)      # 앵커 블록의 뿌리. 지선이 당기는 힘을 땅속의 무게로 버틴다
	for e in [[D[0].x - 26.0, D[0].y + 26.0, 700.0], [D[1].x - 34.0, D[1].y + 34.0, 716.0]]:
		k.block(Vector3(float(e[0]), GROUND + 34.0, -30.0), Vector3(float(e[1]), float(e[2]), EDGE - 2.0), Kit.M.CONCRETE, {"tint": Color(0.086, 0.086, 0.085), "wear": 0.9, "r": 2.0, "b": Vector4(0.0, 0.0, 1.0, 0.9)})
	k.uncard()
	k.zone = "near"

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	st.skylight(0.0, 3200.0, GROUND, 0.21, {"col": Color(0.96, 0.98, 1.0), "group": G.SKY})
	st.fill(-160.0, 3360.0, 60.0, 0.13, {"col": Color(0.97, 0.985, 1.0), "group": G.FILL})
	# 빛을 받은 탑이 마당으로 되비추는 빛. 넓고 무르다
	k.rect_light(Vector3(FOOT.x, 236.0, FOOT.z + HALF + 40.0), Vector3(112.0, 0.0, 0.0), Vector3(0.0, 180.0, 0.0), Vector3(0.0, 0.42, 0.90), Tower.WHITE, 7.0, 44.0, 88.0, G.GLOW)
	st.wall_lamp(Vector3(2904.0, 262.0, DEEP), 46.0, {"power": 700.0, "col": Tower.WHITE, "glass": Tower.TUBE_, "group": G.WALL, "yaw": 22.0, "feed": 26.0, "tint": Tower.BOLD})
	# 송신기실의 옆문 위에 달린 등
	k.card(-162.0)
	k.block(Vector3(HALL, 452.0, -186.0), Vector3(HALL + 13.0, 462.0, -138.0), Kit.M.PAINT, t.paint(Tower.BOLD, 0.5))
	st.lens(Vector3(HALL + 8.0, 463.0, -162.0), Vector3(0.0, 0.0, 20.0), Vector3(5.0, 0.0, 0.0), Vector3(0.45, 0.89, 0.0), 84.0, {"group": G.HALL, "col": Tower.WHITE, "glass": Tower.TUBE_, "shine": 5.0, "inner": 40.0, "outer": 80.0})
	k.uncard()
