extends RefCounted

# 차량 엄폐 통로의 첫 방(4막). 정비 단지를 따라 난 곧은 길이고, 오른쪽에서 육교가 그 위를 가로지른다.
# 육교는 먼 데서 곧게 다가온다. 왼쪽 끝에서는 화면 가장자리에 작게 보이던 다리가 걸을수록 커져, 머리 위로 지나간다.
# 가장 밝은 것은 육교 밑면에 매단 투광등 둘이다. 왼쪽은 가로등 하나뿐이라 어둡고, 육교에 가까워질수록 길이 밝아진다.
# 육교 밑의 빈 터에는 차고를 들였다. 셔터가 올라간 칸으로 불 켜진 부품 선반이 보인다.
# 2026-12-31 에 5000 으로 늘렸다. 육교의 앞(1560~2420)은 트레일러를 세워 두는 마당이라 옹벽이 끊겨 있고, 육교를 지나면(3470~4440) 큰 차를 씻는 세차장이 나온다.
# 세차장의 지붕 밑에 단 형광등이 둘째 밝은 자리다. 더운 물을 끓이는 통이 곁에 서 있어, 바닥의 구멍에서 김이 솟는 까닭이 보인다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsGarage._carcover_row)에서 읽는다. 바닥은 y = 600 이다. 길에 늘어선 차와 포탑은 게임이 그린다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")
const Motor: GDScript = preload("res://tools/bake/parts/Motor.gd")

const NAME: String = "car_cover_0"
const WIDE: float = 5000.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const REAR: float = -1600.0         # 포장이 끝나는 깊이
const SIDE: float = -372.0          # 길과 단지를 가르는 낮은 옹벽의 앞면
const WING: Vector2 = Vector2(2664.0, 3456.0)      # 육교의 바닥판
const BOX: Vector2 = Vector2(2856.0, 3264.0)       # 그 밑에 달린 상자
const DECK: Array = [40.0, 72.0, 92.0, 150.0]      # 난간의 윗변, 바닥판의 윗면, 날개의 밑면, 상자의 밑면
const LEGS: Vector2 = Vector2(2894.0, 3226.0)      # 교각의 두 기둥
const ROWS: Array = [-420.0, -930.0]               # 교각이 선 줄
const SHOP: float = -1220.0         # 육교 밑에 들인 차고의 앞벽
const DEPOT: float = -1570.0        # 그 뒷벽
const HUT: float = 4796.0           # 오른쪽 끝 건물의 왼쪽 면
const KEY := Vector3(2956.0, 162.0, -190.0)        # 육교 밑의 투광등 둘
const TWIN := Vector3(3182.0, 162.0, -190.0)
const POST := Vector3(322.0, 600.0, -344.0)        # 가로등
const LOT: Vector2 = Vector2(1560.0, 2420.0)       # 트레일러 마당. 여기서는 옹벽이 끊긴다
const LOTPOST := Vector3(1746.0, 600.0, -392.0)    # 그 마당의 가로등
const WASH: Vector2 = Vector2(3700.0, 4060.0)      # 세차장 지붕의 두 줄 기둥
const WASHTOP: float = 322.0        # 그 지붕의 밑면

enum G { KEY = 1, TWIN = 2, POST = 4, SHOP = 8, DEEP = 16, DOOR = 32, SKY = 64, FILL = 128, EARTH = 256, GATE = 512, LOT = 1024, WASH = 2048 }

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var ru: RefCounted = null
var m: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_car_cover", 0)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.GATE,
		"fog": 0.00040, "fog_g": 0.42, "amb": Vector4(0.0058, 0.0060, 0.0063, 0.026),
		"fog_tint": Vector4(0.97, 0.985, 1.0, 0.0), "fog_room": Vector4(240.0, 1700.0, 0.30, 0.6),
	}

func zones() -> Dictionary:
	var on: int = 0xFFFF ^ G.EARTH
	return {
		"land": {"scale": 2.6, "spp": 16, "fog": 0.0, "fog_lights": 0, "far": 60000.0, "together": 0.004, "clean": []},      # 단지의 먼 건물
		"back": {"scale": 1.6, "spp": 96, "far": 26000.0, "lights": on},      # 차고와 먼 경간
		"deck": {"scale": 1.3, "spp": 80, "lights": on},
		"near": {"scale": 1.5, "spp": 64, "lights": on},
		"earth": {"scale": 0.8, "spp": 64, "lights": G.EARTH},
	}.merged(Night.zones())

func beams() -> Array:
	return [
		{"name": "key", "from": KEY, "to": Vector3(KEY.x, GROUND, KEY.z), "wide": 34.0, "fog_lights": G.KEY, "behind": KEY.z, "eye": KEY.x, "order": [[KEY.z, 0.8], [14.0, 0.2]]},
		{"name": "twin", "from": TWIN, "to": Vector3(TWIN.x, GROUND, TWIN.z), "wide": 34.0, "fog_lights": G.TWIN, "behind": TWIN.z, "eye": TWIN.x, "order": [[TWIN.z, 1.0]]},
		{"name": "post", "from": Vector3(POST.x + 70.0, 336.0, POST.z), "to": Vector3(POST.x + 70.0, GROUND, POST.z), "wide": 50.0, "fog_lights": G.POST, "behind": POST.z + 20.0, "eye": 640.0, "floor": 524.0, "soft": [10.0, 60.0, 40.0], "order": [[POST.z + 20.0, 1.0]]},
		{"name": "lot", "from": Vector3(LOTPOST.x + 70.0, 336.0, LOTPOST.z), "to": Vector3(LOTPOST.x + 70.0, GROUND, LOTPOST.z), "wide": 50.0, "fog_lights": G.LOT, "behind": LOTPOST.z + 20.0, "eye": LOTPOST.x + 70.0, "floor": 524.0, "soft": [10.0, 60.0, 40.0], "order": [[LOTPOST.z + 20.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	ru = Ruin.new(kit)
	m = Motor.new(kit)
	s = Night.new(kit, GROUND)
	_sky()
	_land()
	_ground()
	_left()
	_wall()
	_lot()
	_bridge()
	_shop()
	_wash()
	_right()
	_wear()
	_lights()
	m.ashen()
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, NAME)
	dev.stains(map, -240.0)

# ── 하늘과 단지 ──────────────────────────────────────────────

func _sky() -> void:
	s.sky({"top": Color(0.0060, 0.0062, 0.0066), "low": Color(0.0235, 0.0238, 0.0244), "glow": Color(0.0150, 0.0150, 0.0148), "reach": 120.0, "clouds": 0.85, "horizon": 300.0, "seed": 47})
	s.city(-60.0, 1660.0, 322.0, 24.0, 66.0, 0.93, {"lit": 0.0, "seed": 71, "mist": 60.0, "big": 0.55, "gap": 0.34})

func _land() -> void:
	k.zone = "land"
	k.kind = Night.GHOST
	for e in [[REAR - 4.0, -2400.0, 0.14, 0.044], [-2400.0, -3500.0, 0.30, 0.050], [-3500.0, -5200.0, 0.50, 0.056]]:      # 멀수록 공기에 묻힌다
		k.solid(Vector3(-4200.0, GROUND + 2.0, float(e[1])), Vector3(8000.0, GROUND + 40.0, float(e[0])), Kit.M.FAR, {"tint": Color(float(e[3]), float(e[3]), float(e[3])), "b": Vector4(float(e[2]), 1.0, 0.0, 0.0)}, {"sides": "t"})
	k.kind = Kit.SOLID
	# 톱니 지붕을 인 차고들. 앞의 것일수록 어둡다
	m.shed(-1700.0, -260.0, 268.0, GROUND + 30.0, -2500.0, 5, 62.0, 0.46, 0.085)
	m.shed(300.0, 1480.0, 236.0, GROUND + 30.0, -2700.0, 4, 70.0, 0.52, 0.085)
	m.shed(-820.0, 590.0, 342.0, GROUND + 30.0, -1900.0, 5, 58.0, 0.30, 0.080, [[-250.0, 420.0, 64.0, 13.0, 0.085], [330.0, 420.0, 40.0, 13.0, 0.045]])
	m.shed(840.0, 1560.0, 366.0, GROUND + 30.0, -1760.0, 3, 52.0, 0.24, 0.075, [[1010.0, 440.0, 52.0, 12.0, 0.075]])
	m.shed(2700.0, 4300.0, 262.0, GROUND + 30.0, -2600.0, 5, 66.0, 0.48, 0.085)
	m.shed(2560.0, 3420.0, 352.0, GROUND + 30.0, -1860.0, 3, 56.0, 0.28, 0.080, [[2826.0, 432.0, 60.0, 13.0, 0.075]])
	m.shed(3760.0, 4620.0, 330.0, GROUND + 30.0, -1960.0, 4, 60.0, 0.30, 0.080, [[4090.0, 430.0, 46.0, 13.0, 0.080]])
	m.shed(4760.0, 6400.0, 286.0, GROUND + 30.0, -2500.0, 5, 70.0, 0.46, 0.085, [[5230.0, 410.0, 58.0, 13.0, 0.060]])
	m.shed(4980.0, 5900.0, 366.0, GROUND + 30.0, -1820.0, 3, 54.0, 0.26, 0.078)

# ── 길 ──────────────────────────────────────────────────────

func _ground() -> void:
	k.zone = "near"
	floor_ = st.road(-260.0, WIDE + 560.0, GROUND, SIDE - 34.0, EDGE, {"tint": Color(0.105, 0.105, 0.105), "b": Vector4(0.40, 0.30, 0.16, 0.0), "deep": 40.0, "seed": 47})
	k.zone = "back"      # 옹벽 너머 단지의 마당. 왼쪽 끝이 화면에 들어오지 않게 길보다 훨씬 넓다
	k.solid(Vector3(-2500.0, GROUND + 0.4, REAR), Vector3(7600.0, GROUND + 30.0, SIDE - 33.0), Kit.M.ASPHALT, {"tint": Color(0.088, 0.088, 0.088), "b": Vector4(0.30, 0.20, 0.10, 0.0), "seed": 51, "takes": true}, {"sides": "t", "look": "floor"})
	k.zone = "earth"
	m.soil(-260.0, WIDE + 560.0, GROUND, EDGE, {"group": G.EARTH, "seed": 14})
	for e in [[742.0, 706.0, 30.0], [1986.0, 716.0, 26.0], [3404.0, 712.0, 34.0], [4236.0, 702.0, 30.0]]:      # 빗물을 단지 밖으로 보내는 관
		k.card(EDGE - 1.0)
		ru.drain(Vector3(float(e[0]), float(e[1]), EDGE), float(e[2]), false)
		k.uncard()
	k.zone = "near"

# ── 왼쪽 끝. 길이 나온 건물 ──────────────────────────────────

func _left() -> void:
	const FACE: float = -16.0
	k.zone = "near"
	k.mass(Vector3(-260.0, -160.0, SIDE - 60.0), Vector3(FACE, GROUND, -14.0), {"sides": "r", "tol": 14.0})
	for e in [[-160.0, 302.0, SIDE - 60.0, -14.0], [302.0, GROUND, SIDE - 60.0, SIDE + 46.0], [302.0, GROUND, -66.0, -14.0]]:
		k.block(Vector3(-260.0, float(e[0]), float(e[2])), Vector3(FACE, float(e[1]), float(e[3])), Kit.M.CONCRETE, m.stone(0.72, {"seed": 31, "b": Vector4(150.0, 110.0, 0.9, 0.7)}))
	k.put(Kit.S.PLATES, Vector3(FACE - 9.0, 451.0, (SIDE - 20.0) * 0.5), Vector3(150.0, 149.0, 2.6), Kit.M.PAINT, {"rot": Vector3(0.0, 90.0, 0.0), "tint": m.ASH * 1.5, "wear": 0.6, "r": 1.3, "a": Vector4(8.0, 0.25, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})      # 내려온 셔터
	k.block(Vector3(FACE - 4.0, 294.0, SIDE + 40.0), Vector3(FACE + 9.0, 312.0, -60.0), Kit.M.PAINT, m.iron(1.0))
	k.close()

# ── 길가의 옹벽 ──────────────────────────────────────────────

func _wall() -> void:
	k.zone = "near"
	const TOP: float = 512.0
	for e in [[-20.0, LOT.x], [LOT.y, 2652.0], [3468.0, 4900.0]]:
		var a: float = float(e[0])
		var b: float = float(e[1])
		k.mass(Vector3(a, TOP - 7.0, SIDE - 30.0), Vector3(b, GROUND, SIDE), {"sides": "lrt"})
		k.block(Vector3(a, TOP, SIDE - 28.0), Vector3(b, GROUND, SIDE - 3.0), Kit.M.CONCRETE, m.stone(1.0, {"seed": 43, "b": Vector4(262.0, 0.0, 0.9, 0.8), "wear": 0.8}))
		k.block(Vector3(a, TOP - 7.0, SIDE - 30.0), Vector3(b, TOP + 2.0, SIDE), Kit.M.CONCRETE, m.stone(0.66, {"seed": 44, "wear": 0.8}))
		k.close()
	for e in [LOT.x + 16.0, LOT.y - 16.0, 2668.0, 3452.0]:      # 단지로 들어가는 길목의 문기둥
		p.pillar(Vector3(float(e) - 19.0, 470.0, SIDE - 36.0), Vector3(float(e) + 19.0, GROUND, SIDE + 4.0), 4.0, m.STONE * 0.74, {"seed": 45, "wear": 0.8})
		k.solid(Vector3(float(e) - 23.0, 462.0, SIDE - 40.0), Vector3(float(e) + 23.0, 471.0, SIDE + 8.0), Kit.M.CONCRETE, m.stone(0.78, {"seed": 46}), {"sides": "lrtb"})
	for e in [[212.0, 26.0], [618.0, 34.0], [1036.0, 22.0], [1388.0, 30.0], [2536.0, 24.0], [3566.0, 32.0], [4386.0, 26.0], [4640.0, 28.0]]:      # 물 빠지는 구멍에서 흘러내린 자국
		k.mark(Kit.K.RUN, Vector3(float(e[0]), TOP + 46.0, SIDE - 3.0), Vector2(float(e[1]), 42.0), Kit.F.WALL, Color(0.040, 0.040, 0.040), 0.7, Vector4(5.0, 0.5, 0.0, 0.0))

# ── 육교 ────────────────────────────────────────────────────

func _bridge() -> void:
	k.zone = "deck"
	m.overpass(WING, BOX, DECK, [EDGE, ROWS[0], ROWS[1], SHOP])
	k.zone = "back"
	m.overpass(WING, BOX, DECK, [SHOP, DEPOT, -2500.0, -4300.0], {"cut": false})
	k.zone = "near"
	m.bent(LEGS, ROWS[0], DECK[3], GROUND, {"word": "7"})
	k.zone = "back"
	m.bent(LEGS, ROWS[1], DECK[3], GROUND, {"word": "8"})
	for z in [-2080.0, -2700.0, -3400.0]:
		m.bent(LEGS, float(z), DECK[3], GROUND, {"drain": false})
	k.zone = "near"
	# 길가에 선 교각은 차가 들이받지 못하게 방호벽을 둘렀다
	for x in [LEGS.x, LEGS.y]:
		st.jersey(float(x) - 4.0, GROUND, ROWS[0] + 62.0, 46.0, 0.0, {"tint": m.STONE * 0.60})

# ── 출고를 기다리는 트레일러 마당 ───────────────────────────

func _lot() -> void:
	k.zone = "near"
	var d: Vector3 = st.decks(map)[0]
	_flatbed(d.x, d.y, d.z)
	# 짐칸을 내려놓고 그 밑에서 빠져나온 차. 짐칸의 뒤에 서 있다
	_tractor(1742.0, GROUND, -300.0)
	# 뒷문을 이쪽으로 대고 선 짐칸들. 키와 간격이 다르고, 하나는 문이 열린 채 비어 있다
	_van_box(2112.0, 124.0, -176.0, 250.0, 0.150, 0)
	_van_box(2216.0, 112.0, -204.0, 230.0, 0.105, 1)
	_van_box(2352.0, 128.0, -186.0, 260.0, 0.175, 2)
	m.tyres(2284.0, GROUND, -196.0, 5, 15.0)
	m.tyres(2286.0, GROUND, -232.0, 3, 15.0)
	for x in [1530.0, 2046.0]:
		_cone(float(x), GROUND, -150.0)
	k.zone = "back"      # 마당 안쪽에 두 줄로 늘어선 차들
	st.truck(1560.0, GROUND, -760.0, 1.0, {"long": 300.0, "tint": m.ASH * 0.9, "box": Color(0.120, 0.120, 0.119), "dust": 0.8, "rust": 0.2})
	st.truck(1960.0, GROUND, -820.0, 1.0, {"long": 236.0, "tint": m.ASH * 0.8, "box": Color(0.095, 0.095, 0.094), "dust": 0.8, "rust": 0.2})
	st.truck(2330.0, GROUND, -770.0, -1.0, {"long": 270.0, "tint": m.ASH * 0.9, "box": Color(0.130, 0.130, 0.129), "dust": 0.8, "rust": 0.2})
	k.zone = "near"
	for x in [2060.0, 2164.0, 2284.0, 2400.0]:      # 세우는 칸을 나눈 줄. 뒤로 물러나며 모인다
		k.mark(Kit.K.STRIPE, Vector3(float(x), GROUND, -260.0), Vector2(2.4, 130.0), Kit.F.TOP, Color(0.33, 0.33, 0.32), 0.42)
	k.letters("ready", Vector3(1420.0, 556.0, SIDE - 3.0), 34.0, Kit.F.WALL, Color(0.42, 0.417, 0.405), 0.55)

# 네 다리로 세워 둔 짐칸. 차가 뒤로 들어와 등에 얹고 간다. 판이 발판이고 밑은 사람이 서서 지나갈 만큼 트여 있다.
func _flatbed(x0: float, x1: float, y: float) -> void:
	var was: int = k._p.size()
	const Z0: float = -92.0
	st._deck(x0, x1, y, Z0, 6.4, {"solid": true})
	for z in [Z0 + 14.0, -14.0]:      # 세로 뼈대 두 줄과 그 사이의 가로보
		p.beam(Vector3(x0 + 3.0, y + 12.0, float(z)), Vector3(x1 - 3.0, y + 12.0, float(z)), 9.0, 6.0, m.ASH * 0.9, 0.6)
	for i in 6:
		var x: float = lerpf(x0 + 12.0, x1 - 12.0, float(i) / 5.0)
		k.block(Vector3(x - 2.0, y + 4.0, Z0 + 4.0), Vector3(x + 2.0, y + 9.0, -4.0), Kit.M.PAINT, m.iron(0.7))
	for x in [x0 + 15.0, x1 - 15.0]:
		var way: float = 1.0 if float(x) < (x0 + x1) * 0.5 else -1.0
		for z in [Z0 + 12.0, -14.0]:
			p.beam(Vector3(float(x), y + 14.0, float(z)), Vector3(float(x), GROUND - 3.0, float(z)), 6.0, 6.0, m.ASH * 1.1, 0.6)
			k.block(Vector3(float(x) - 9.0, GROUND - 3.0, float(z) - 8.0), Vector3(float(x) + 9.0, GROUND, float(z) + 8.0), Kit.M.PAINT, m.iron(0.8, 0.8))
			st.rod(Vector3(float(x) + 1.0 * way, GROUND - 46.0, float(z)), Vector3(float(x) + 44.0 * way, y + 17.0, float(z)), 1.7, m.ASH * 0.9)      # 다리를 버티는 살
		st.rod(Vector3(float(x), GROUND - 18.0, Z0 + 12.0), Vector3(float(x), y + 40.0, -14.0), 1.3, m.ASH * 0.7)
	k.card(5.0)      # 옆테의 짐 묶는 고리와 끝의 번호판
	for i in 5:
		k.put(Kit.S.TUBE, Vector3(lerpf(x0 + 24.0, x1 - 24.0, float(i) / 4.0), y + 10.0, 5.0), Vector3(3.2, 1.0, 3.2), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.15, 0.15, 0.15), "a": Vector4(0.9, 0.0, 0.0, 0.0)})
	k.uncard()
	st.settle(was)
	# 뒤 끝에 기대 세운 막이 널과, 판의 뒤쪽에 묶어 둔 방수포 두루마리
	k.card(Z0 + 10.0)
	k.put(Kit.S.CYL, Vector3((x0 + x1) * 0.5 + 18.0, y - 8.0, Z0 + 12.0), Vector3(7.6, 62.0, 7.6), Kit.M.TARP, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.066, 0.066, 0.066), "wear": 0.6})
	for q in [-34.0, 26.0, 66.0]:
		k.put(Kit.S.TUBE, Vector3((x0 + x1) * 0.5 + float(q), y - 8.0, Z0 + 12.0), Vector3(8.6, 1.6, 8.6), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, 90.0), "tint": m.SOOT, "a": Vector4(1.4, 0.0, 0.0, 0.0)})
	k.uncard()

# 짐칸을 내려놓은 견인차. 운전석 뒤로 뼈대와 연결판과 뒷바퀴만 남아 있다. x 는 앞 끝, z 는 가운데다. 오른쪽을 본다.
func _tractor(x: float, y: float, z: float) -> void:
	var was: int = k._p.size()
	var tint: Color = Color(0.150, 0.150, 0.149)
	var cab := Vector3(31.0, 43.0, 35.0)
	st._car_body(Vector3(x - cab.x, y - cab.y, z), cab, 1.0, 2, tint, {})
	st._wheel(Vector3(x - 27.0, y - 15.4, z + 29.0), 15.4, 4.4, 1.0)
	st._shut()
	for s in [-1.0, 1.0]:
		k.bar(Kit.S.CHANNEL, Vector3(x - 158.0, y - 27.0, z + 14.0 * float(s)), Vector3(x - 40.0, y - 27.0, z + 14.0 * float(s)), 4.4, 2.4, Kit.M.PAINT, m.iron(1.1))
		for q in [104.0, 138.0]:
			st._wheel(Vector3(x - float(q), y - 15.4, z + 27.0 * float(s)), 15.4, 8.0, float(s))
	k.block(Vector3(x - 142.0, y - 36.0, z - 18.0), Vector3(x - 98.0, y - 31.0, z + 18.0), Kit.M.PAINT, m.iron(1.5))      # 짐칸의 핀이 걸리는 판
	p.plate(Vector3(x - 70.0, y - 78.0, z - 30.0), Vector3(x - 66.0, y - 28.0, z + 30.0), m.ASH * 1.2, 0.6)
	for s in [-1.0, 1.0]:      # 운전석 뒤의 배기관
		st.rod(Vector3(x - 67.0, y - 98.0, z + 24.0 * float(s)), Vector3(x - 67.0, y - 30.0, z + 24.0 * float(s)), 2.4, m.ASH * 1.6)
	k.put(Kit.S.CYL, Vector3(x - 78.0, y - 19.0, z + 27.0), Vector3(7.6, 13.0, 7.6), Kit.M.STEEL, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.BARE * 0.42, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
	st.settle(was)

# 뒷문을 이쪽으로 대고 선 상자 짐칸. x 는 가운데, h 는 지붕까지의 높이, z 는 뒷문의 면, deep 은 뒤로 뻗은 길이다. how 는 0 닫힌 문, 1 왼쪽 문만 열림, 2 닫히고 사다리가 달림
func _van_box(x: float, h: float, z: float, deep: float, tone: float, how: int) -> void:
	const HALF: float = 40.0
	const SILL: float = 38.0
	var top: float = GROUND - h
	var foot: float = GROUND - SILL
	var c := Color(tone, tone, tone * 0.99)
	var open: bool = how == 1
	k.mass(Vector3(x - HALF, top, z - deep), Vector3(x + HALF, foot, z), {"sides": "lrt", "tol": 5.0, "hollow": open})
	if open:
		k.block(Vector3(x - HALF, top, z - deep), Vector3(x - HALF + 3.0, foot, z), Kit.M.PAINT, {"tint": c, "wear": 0.5, "b": Vector4(0.8, 0.0, 0.0, 0.4), "takes": true})
		k.block(Vector3(x + HALF - 3.0, top, z - deep), Vector3(x + HALF, foot, z), Kit.M.PAINT, {"tint": c, "wear": 0.5, "b": Vector4(0.8, 0.0, 0.0, 0.4), "takes": true})
		k.block(Vector3(x - HALF, top, z - deep), Vector3(x + HALF, top + 3.0, z), Kit.M.PAINT, {"tint": c, "wear": 0.5, "b": Vector4(0.8, 0.0, 0.0, 0.4)})
		k.block(Vector3(x - HALF, foot - 4.0, z - deep), Vector3(x + HALF, foot, z), Kit.M.PAINT, {"tint": c * 0.7, "wear": 0.6})
		k.block(Vector3(x - HALF + 3.0, top + 3.0, z - 70.0), Vector3(x + HALF - 3.0, foot - 4.0, z - 66.0), Kit.M.PLAIN, {"tint": m.PIT, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)})
	else:
		k.block(Vector3(x - HALF, top, z - deep), Vector3(x + HALF, foot, z - 2.0), Kit.M.PAINT, {"tint": c, "wear": 0.5, "r": 1.0, "b": Vector4(0.8, 0.0, 0.0, 0.4), "takes": true})
	k.close()
	k.card(z)
	var frame: Color = c * 0.62
	for e in [[x - HALF, x - HALF + 4.0, top, foot], [x + HALF - 4.0, x + HALF, top, foot], [x - HALF, x + HALF, top, top + 5.0], [x - HALF, x + HALF, foot - 5.0, foot]]:
		p.plate(Vector3(float(e[0]), float(e[2]), z - 2.0), Vector3(float(e[1]), float(e[3]), z + 1.6), frame, 0.6)
	for s in [-1.0, 1.0]:      # 문 두 짝. 저마다 잠그는 막대가 둘이다
		if open and float(s) < 0.0:
			continue
		var a: float = x + (1.0 if float(s) > 0.0 else -HALF + 4.0)
		var b: float = x + (HALF - 4.0 if float(s) > 0.0 else -1.0)
		p.plate(Vector3(a, top + 5.0, z - 3.0), Vector3(b, foot - 5.0, z + 0.4), c * 1.06, 0.5)
		for q in [0.28, 0.74]:
			var rx: float = lerpf(a, b, float(q))
			st.rod(Vector3(rx, top + 6.0, z + 1.8), Vector3(rx, foot - 4.0, z + 1.8), 0.9, Color(0.20, 0.20, 0.20))
			k.block(Vector3(rx - 1.6, foot - 30.0, z + 1.4), Vector3(rx + 7.0, foot - 27.6, z + 3.0), Kit.M.PAINT, m.iron(1.3))
	if how == 2:
		p.ladder(x + 24.0, top + 4.0, foot + 8.0, z + 3.0, 6.0, m.ASH * 1.4)
	# 밑의 뼈대와 받이, 바퀴
	k.block(Vector3(x - 15.0, foot, z - 40.0), Vector3(x + 15.0, foot + 7.0, z - 4.0), Kit.M.PAINT, m.iron(0.6))
	p.plate(Vector3(x - HALF + 3.0, GROUND - 22.0, z - 4.0), Vector3(x + HALF - 3.0, GROUND - 15.0, z), m.ASH * 0.8, 0.7)
	for s in [-1.0, 1.0]:
		k.block(Vector3(x + 18.0 * float(s) - 1.4, foot, z - 5.0), Vector3(x + 18.0 * float(s) + 1.4, GROUND - 16.0, z - 2.0), Kit.M.PAINT, m.iron(0.8))
		k.block(Vector3(x + 33.0 * float(s) - 3.0, GROUND - 21.0, z + 0.2), Vector3(x + 33.0 * float(s) + 3.0, GROUND - 17.0, z + 1.2), Kit.M.PLAIN, {"tint": Color(0.10, 0.012, 0.010)})
	k.uncard()
	k.card(z - 24.0)
	for s in [-1.0, 1.0]:
		k.put(Kit.S.CYL, Vector3(x + 28.0 * float(s), GROUND - 14.4, z - 40.0), Vector3(14.4, 9.0, 14.4), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.022, 0.022, 0.022), "r": 2.4})
	k.block(Vector3(x - 20.0, GROUND - 18.0, z - 44.0), Vector3(x + 20.0, GROUND - 12.0, z - 36.0), Kit.M.PAINT, m.iron(0.5))
	k.uncard()

# 길을 막을 때 세우는 고깔
func _cone(x: float, y: float, z: float) -> void:
	k.card(z)
	k.block(Vector3(x - 7.0, y - 2.0, z - 7.0), Vector3(x + 7.0, y, z + 7.0), Kit.M.RUBBER, {"tint": m.SOOT})
	k.put(Kit.S.CONE, Vector3(x, y - 13.0, z), Vector3(5.4, 11.0, 5.4), Kit.M.PLAIN, {"tint": Color(0.20, 0.20, 0.195), "wear": 0.6, "a": Vector4(1.2, 5.4, 0.0, 0.0)})
	k.uncard()

# ── 세차장 ──────────────────────────────────────────────────

func _wash() -> void:
	const BACKZ: float = -318.0
	const FRONTZ: float = -112.0
	k.zone = "near"
	k.reopen(floor_)      # 물이 가운데로 모이게 파 놓은 콘크리트 바닥과 그 앞의 물받이 홈
	k.block(Vector3(WASH.x - 46.0, GROUND - 0.7, BACKZ - 20.0), Vector3(WASH.y + 46.0, GROUND + 6.0, FRONTZ + 34.0), Kit.M.CONCRETE, m.stone(0.46, {"seed": 64, "b": Vector4(171.0, 0.0, 0.9, 1.0), "wear": 0.8}))
	k.close()
	k.mark(Kit.K.DAMP, Vector3(3880.0, GROUND, -196.0), Vector2(190.0, 100.0), Kit.F.TOP, Color.BLACK, 0.5)
	# 지붕. 앞뒤 두 줄의 기둥이 받치고, 앞의 처마는 어둡게 칠했다
	for x in [WASH.x, WASH.y]:
		for z in [BACKZ, FRONTZ]:
			p.beam(Vector3(float(x), WASHTOP - 4.0, float(z)), Vector3(float(x), GROUND - 14.0, float(z)), 9.0, 9.0, m.ASH * 1.2, 0.6)
			k.solid(Vector3(float(x) - 12.0, GROUND - 16.0, float(z) - 12.0), Vector3(float(x) + 12.0, GROUND + 1.0, float(z) + 12.0), Kit.M.CONCRETE, m.stone(0.62, {"seed": 75}), {"sides": "lrt"})
	k.solid(Vector3(WASH.x - 40.0, WASHTOP - 26.0, BACKZ - 22.0), Vector3(WASH.y + 40.0, WASHTOP, FRONTZ + 22.0), Kit.M.PAINT, {"tint": m.ASH * 0.86, "wear": 0.6, "r": 1.0, "b": Vector4(0.7, 0.0, 0.0, 0.6), "takes": true}, {"sides": "lrtb"})
	k.card(FRONTZ + 23.0)
	k.block(Vector3(WASH.x - 42.0, WASHTOP - 29.0, FRONTZ + 20.0), Vector3(WASH.y + 42.0, WASHTOP - 23.0, FRONTZ + 24.0), Kit.M.PAINT, m.iron(0.7))
	k.uncard()
	k.letters("wash", Vector3(3880.0, WASHTOP - 12.0, FRONTZ + 22.0), 20.0, Kit.F.WALL, Color(0.46, 0.455, 0.44), 0.7)
	# 씻다 만 화물차와, 물을 뿜는 기둥 두 쌍
	st.truck(3868.0, GROUND, -222.0, 1.0, {"long": 262.0, "tint": Color(0.135, 0.135, 0.134), "box": Color(0.150, 0.150, 0.149), "dust": 0.2, "rust": 0.12})
	for x in [3752.0, 3998.0]:
		var was: int = k._p.size()
		for z in [-290.0, -140.0]:
			st.post(float(x), WASHTOP, GROUND - 2.0, float(z), 2.6, m.ASH * 1.5)
			for i in 6:      # 분사구
				var y: float = GROUND - 34.0 - 34.0 * float(i)
				st.rod(Vector3(float(x), y, float(z)), Vector3(float(x) + 7.0, y, float(z) + (9.0 if float(z) < -200.0 else -9.0)), 1.3, m.ASH * 1.3)
		st.rod(Vector3(float(x), WASHTOP + 9.0, -290.0), Vector3(float(x), WASHTOP + 9.0, -140.0), 2.4, m.ASH * 1.5)
		st.settle(was)
	# 더운 물을 끓이는 통과 굴뚝. 관이 지붕으로 건너간다
	var t := Vector3(4176.0, 0.0, -252.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			p.beam(Vector3(t.x + 26.0 * float(sx), 500.0, t.z + 26.0 * float(sz)), Vector3(t.x + 26.0 * float(sx), GROUND, t.z + 26.0 * float(sz)), 5.0, 5.0, m.ASH, 0.6)
	k.put(Kit.S.CYL, Vector3(t.x, 432.0, t.z), Vector3(42.0, 74.0, 42.0), Kit.M.PAINT, {"tint": Color(0.150, 0.149, 0.148), "wear": 0.55, "r": 4.0, "b": Vector4(0.6, 0.0, 0.0, 0.5), "takes": true})
	for y in [366.0, 418.0, 478.0]:
		k.put(Kit.S.TUBE, Vector3(t.x, float(y), t.z), Vector3(43.4, 1.8, 43.4), Kit.M.PAINT, m.iron(1.0).merged({"a": Vector4(2.4, 0.0, 0.0, 0.0)}))
	k.put(Kit.S.CONE, Vector3(t.x, 350.0, t.z), Vector3(43.0, 9.0, 43.0), Kit.M.PAINT, m.iron(1.0).merged({"a": Vector4(9.0, 43.0, 0.0, 0.0)}))
	k.put(Kit.S.CYL, Vector3(t.x + 8.0, 300.0, t.z), Vector3(6.4, 46.0, 6.4), Kit.M.PAINT, m.iron(0.9))
	p.ladder(t.x - 20.0, 356.0, GROUND - 4.0, t.z + 40.0, 6.4, m.ASH * 1.3)
	k.card(t.z + 34.0)
	st.run([Vector3(t.x - 34.0, 470.0, t.z + 34.0), Vector3(t.x - 62.0, 470.0, t.z + 34.0), Vector3(t.x - 62.0, WASHTOP + 14.0, t.z + 34.0), Vector3(WASH.y + 4.0, WASHTOP + 14.0, t.z + 34.0)], 3.6, {"tint": m.ASH * 1.2, "wear": 0.6, "bend": 9.0, "ring": 74.0})
	k.uncard()
	p.cabinet(Vector3(4128.0, 520.0, -196.0), Vector3(4164.0, GROUND, -172.0), m.ASH * 1.4)
	# 옹벽에 감아 건 물 호스 둘과, 벽 밑의 통들
	for e in [[3586.0, 548.0, 17.0], [3634.0, 552.0, 14.0]]:
		k.card(SIDE + 4.0)
		k.block(Vector3(float(e[0]) - 3.0, float(e[1]) - 22.0, SIDE - 3.0), Vector3(float(e[0]) + 3.0, float(e[1]) + 4.0, SIDE + 3.0), Kit.M.PAINT, m.iron(1.2))
		for i in 3:
			k.put(Kit.S.TUBE, Vector3(float(e[0]), float(e[1]), SIDE + 4.0 + 2.6 * float(i)), Vector3(float(e[2]) + 1.4 * float(i % 2), 1.7, float(e[2])), Kit.M.RUBBER, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.050, 0.050, 0.050), "a": Vector4(3.4, 0.0, 0.0, 0.0)})
		k.uncard()
	for e in [[4262.0, -300.0, 14.0, 42.0], [4294.0, -312.0, 14.0, 42.0], [4280.0, -272.0, 12.0, 30.0]]:
		k.put(Kit.S.CYL, Vector3(float(e[0]), GROUND - float(e[3]) * 0.5, float(e[1])), Vector3(float(e[2]), float(e[3]) * 0.5, float(e[2])), Kit.M.PAINT, m.iron(1.0).merged({"r": 1.6}))
	for x in [4356.0, 4452.0]:      # 문 앞에서 길을 좁히는 방호벽
		st.jersey(float(x), GROUND, -300.0, 44.0, 0.0, {"tint": m.STONE * 0.60})
	_cone(3640.0, GROUND, -128.0)
	_cone(4110.0, GROUND, -108.0)

# ── 육교 밑의 차고 ───────────────────────────────────────────

func _shop() -> void:
	const X0: float = 2716.0
	const X1: float = 3404.0
	const TOP: float = 158.0
	const BAY: Rect2 = Rect2(2896.0, 336.0, 328.0, 264.0)      # 셔터가 올라간 칸. 두 기둥 사이로 곧장 들여다보이는 자리다
	const SIDE_DOOR: Rect2 = Rect2(3286.0, 506.0, 60.0, 94.0)      # 사람이 드나드는 문
	k.zone = "back"
	var skin: Dictionary = m.stone(0.80, {"seed": 53, "b": Vector4(172.0, 0.0, 0.9, 0.6)})
	st.wall_with(X0, X1, TOP, GROUND, SHOP, Kit.M.CONCRETE, skin, [BAY, SIDE_DOOR], 26.0)
	k.solid(Vector3(X0 - 8.0, TOP - 7.0, DEPOT - 10.0), Vector3(X1 + 8.0, TOP + 8.0, SHOP + 9.0), Kit.M.CONCRETE, m.stone(0.66, {"seed": 54}), {"sides": "lrb"})
	for e in [[X0, X0 + 22.0], [X1 - 22.0, X1]]:
		k.solid(Vector3(float(e[0]), TOP, DEPOT), Vector3(float(e[1]), GROUND, SHOP - 20.0), Kit.M.CONCRETE, m.stone(0.74, {"seed": 55, "b": Vector4(140.0, 0.0, 0.9, 0.6)}), {"sides": "lr"})
	k.solid(Vector3(X0, TOP, DEPOT - 20.0), Vector3(X1, GROUND, DEPOT), Kit.M.PLAIN, {"tint": m.STONE * 0.86, "takes": true, "b": Vector4(0.5, 0.0, 0.0, 0.0)}, {"sides": ""})
	k.card(SHOP - 12.0)
	p.plate(Vector3(SIDE_DOOR.position.x, SIDE_DOOR.position.y, SHOP - 16.0), Vector3(SIDE_DOOR.end.x, GROUND, SHOP - 12.0), m.ASH * 1.3, 0.5)
	k.uncard()
	# 올라간 셔터의 상자와, 덜 말려 올라간 끝
	p.chunk(Vector3(BAY.position.x - 6.0, BAY.position.y - 26.0, SHOP - 6.0), Vector3(BAY.end.x + 6.0, BAY.position.y + 2.0, SHOP + 15.0), m.ASH * 1.2, 0.5, 1.0)
	k.card(SHOP - 10.0)
	k.put(Kit.S.PLATES, Vector3(BAY.get_center().x, BAY.position.y + 12.0, SHOP - 12.0), Vector3(BAY.size.x * 0.5, 14.0, 2.4), Kit.M.PAINT, {"tint": m.ASH * 1.4, "wear": 0.6, "a": Vector4(6.2, 0.25, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	k.uncard()
	# 속. 선반 둘과 타이어, 도르래, 공구함
	m.bins(2880.0, 3000.0, GROUND, DEPOT + 46.0, [398.0, 452.0, 504.0, 558.0], 3, {"dim": 0.7})
	m.bins(3136.0, 3214.0, GROUND, DEPOT + 46.0, [424.0, 486.0, 548.0], 8, {"dim": 0.7})
	m.hoist(Vector3(3068.0, 470.0, -1410.0), 340.0)
	k.card(-1410.0)
	k.block(Vector3(2730.0, 322.0, -1418.0), Vector3(3390.0, 340.0, -1402.0), Kit.M.PAINT, m.iron(1.6))
	k.uncard()
	m.tyres(3176.0, GROUND, -1400.0, 4, 22.0)
	k.solid(Vector3(2912.0, 540.0, -1346.0), Vector3(2964.0, GROUND, -1316.0), Kit.M.PAINT, m.iron(1.5), {"sides": "rt"})      # 바퀴 달린 공구함
	for y in [552.0, 566.0, 582.0]:
		k.block(Vector3(2915.0, float(y), -1316.4), Vector3(2961.0, float(y) + 1.8, -1315.0), Kit.M.PLAIN, {"tint": m.PIT})
	k.letters("1", Vector3(2950.0, 250.0, SHOP), 70.0, Kit.F.WALL, Color(0.034, 0.034, 0.034), 0.8)      # 문 위의 번호. 등을 받는 자리라 검게 적었다

# ── 오른쪽 끝. 정비동의 옆벽 ─────────────────────────────────

func _right() -> void:
	const TOP: float = 268.0
	const Z: float = -16.0
	var door: float = (map["goal_pos"] as Vector2).x
	var c: Dictionary = m.stone(0.80, {"seed": 143, "b": Vector4(196.0, 112.0, 0.9, 0.7), "wear": 0.8})
	k.zone = "near"
	k.mass(Vector3(HUT, TOP, SIDE + 6.0), Vector3(WIDE + 560.0, GROUND, Z), {"sides": "l", "hollow": true})
	k.block(Vector3(HUT, TOP, SIDE + 6.0), Vector3(door - 34.0, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door + 34.0, TOP, SIDE + 6.0), Vector3(WIDE + 560.0, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door - 34.0, TOP, SIDE + 6.0), Vector3(door + 34.0, GROUND - 162.0, Z), Kit.M.CONCRETE, c)
	k.close()
	k.solid(Vector3(HUT - 12.0, TOP - 14.0, SIDE - 2.0), Vector3(WIDE + 560.0, TOP + 2.0, Z + 12.0), Kit.M.CONCRETE, m.stone(0.66, {"seed": 151}), {"sides": "tlb"})
	k.letters("yard", Vector3(door - 70.0, 330.0, Z), 30.0, Kit.F.WALL, Color(0.46, 0.455, 0.44), 0.62)
	k.mark(Kit.K.RUN, Vector3(HUT + 28.0, TOP + 60.0, Z), Vector2(22.0, 58.0), Kit.F.WALL, Color(0.045, 0.045, 0.045), 0.6, Vector4(6.0, 0.4, 0.0, 0.0))
	st.downpipe(HUT + 16.0, TOP, GROUND, Z, 4.0)

# ── 땅의 자국 ────────────────────────────────────────────────

func _wear() -> void:
	k.zone = "near"
	const LINE: Color = Color(0.33, 0.33, 0.32)
	var x: float = 60.0
	while x < WIDE + 300.0:      # 차선. 3 m 를 긋고 5 m 를 비운다
		if absf(x + 48.0 - 3060.0) > 190.0 and absf(x + 48.0 - 3880.0) > 230.0:
			k.mark(Kit.K.STRIPE, Vector3(x + 48.0, GROUND, -178.0), Vector2(48.0, 2.6), Kit.F.TOP, LINE, 0.56)
		x += 256.0
	for e in [[-20.0, LOT.x], [LOT.y, 2650.0], [3470.0, 3650.0], [4110.0, 4900.0]]:      # 길섶의 줄
		k.mark(Kit.K.STRIPE, Vector3((float(e[0]) + float(e[1])) * 0.5, GROUND, SIDE + 36.0), Vector2((float(e[1]) - float(e[0])) * 0.5, 2.8), Kit.F.TOP, LINE, 0.42)
	for z in [-520.0, -690.0, -860.0, -1030.0]:      # 차고로 들어가는 길의 가운데 줄
		k.mark(Kit.K.STRIPE, Vector3(3060.0, GROUND, float(z)), Vector2(2.6, 46.0), Kit.F.TOP, LINE, 0.5)
	for e in [[240.0, -96.0, 88.0], [900.0, -240.0, 92.0], [1500.0, -110.0, 89.0], [2150.0, -120.0, 84.0], [3500.0, -230.0, 91.0], [4320.0, -130.0, 88.0]]:      # 바퀴 자국
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(13.0, 320.0), Kit.F.TOP, Color(0.030, 0.030, 0.030), 0.45, Vector4.ZERO, float(e[2]))
	for e in [[560.0, -96.0, 88.0, 15.0], [1210.0, -262.0, 110.0, 26.0], [1880.0, -330.0, 120.0, 34.0], [3332.0, -286.0, 84.0, 24.0], [3790.0, -92.0, 120.0, 18.0], [3990.0, -250.0, 96.0, 40.0], [4170.0, -120.0, 74.0, 16.0]]:      # 고인 물
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.024, 0.024, 0.024), 0.6)
	for e in [[980.0, -300.0, 130.0, 40.0], [2480.0, -180.0, 100.0, 52.0], [4600.0, -170.0, 120.0, 60.0]]:      # 때운 아스팔트
		k.mark(Kit.K.PATCH, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.050, 0.050, 0.050), 0.8)

# ── 빛 ───────────────────────────────────────────────────────

func _lights() -> void:
	k.zone = "near"
	p.flood(KEY, Vector3(KEY.x - 16.0, GROUND, KEY.z - 20.0), Vector2(40.0, 26.0), 800.0, 24.0, 46.0, G.KEY, m.WHITE, m.ASH, Vector3(KEY.x, DECK[3], KEY.z))
	p.flood(TWIN, Vector3(TWIN.x + 40.0, GROUND, TWIN.z - 10.0), Vector2(40.0, 26.0), 520.0, 24.0, 46.0, G.TWIN, m.WHITE, m.ASH, Vector3(TWIN.x, DECK[3], TWIN.z))
	k.zone = "back"
	p.flood(Vector3(3060.0, 164.0, -720.0), Vector3(3060.0, GROUND, -740.0), Vector2(40.0, 26.0), 560.0, 26.0, 48.0, G.DEEP, m.WHITE, m.ASH, Vector3(3060.0, DECK[3], -720.0))
	for z in [-2300.0, -3040.0]:
		p.flood(Vector3(3060.0, 164.0, float(z)), Vector3(3060.0, GROUND, float(z)), Vector2(40.0, 26.0), 900.0, 26.0, 48.0, G.DEEP, m.WHITE, m.ASH, Vector3(3060.0, DECK[3], float(z)))
	# 차고 속의 등과 문 위의 등
	k.rect_light(Vector3(3060.0, 330.0, -1420.0), Vector3(130.0, 0.0, 0.0), Vector3(0.0, 0.0, 20.0), Vector3(0.0, 1.0, -0.20), m.WHITE, 44.0, 62.0, 86.0, G.SHOP)
	st.wall_lamp(Vector3(3060.0, 306.0, SHOP), 40.0, {"yaw": 0.0, "power": 900.0, "feed": 40.0, "group": G.GATE, "tint": m.ASH})
	# 길가의 가로등
	k.zone = "near"
	st.lamp_post(POST.x, POST.y, POST.z, 1.0, {"power": 3000.0, "group": G.POST, "tint": m.ASH * 0.7})
	st.lamp_post(LOTPOST.x, LOTPOST.y, LOTPOST.z, 1.0, {"power": 6400.0, "group": G.LOT, "tint": m.ASH * 0.7})
	for e in [[3794.0, 1.0], [3968.0, 0.8]]:      # 세차장 지붕 밑의 긴 등 둘
		k.card(-206.0)
		k.block(Vector3(float(e[0]) - 62.0, WASHTOP, -211.0), Vector3(float(e[0]) + 62.0, WASHTOP + 5.0, -201.0), Kit.M.PAINT, m.iron(1.2))
		st.lens(Vector3(float(e[0]), WASHTOP + 7.0, -206.0), Vector3(58.0, 0.0, 0.0), Vector3(0.0, 0.0, 3.6), Vector3(0.0, 1.0, 0.05), 620.0 * float(e[1]), {"group": G.WASH, "col": m.WHITE, "glass": m.WHITE, "shine": 4.6, "inner": 56.0, "outer": 84.0})
		k.uncard()
	st.skylight(0.0, WIDE, 400.0, 0.46, {"group": G.SKY})
	st.fill(-160.0, WIDE + 160.0, 60.0, 0.56, {"group": G.FILL})
