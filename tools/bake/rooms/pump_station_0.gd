extends RefCounted

# 배수 펌프장. 도시 외곽의 빗물 수로에서 들어온 물을 퍼 올려 강으로 내보내는 곳이다. 왼쪽에서 오른쪽으로 물이 가는 길을 따라간다.
#   취수구(x 960 까지)      하늘이 트인 콘크리트 기둥 사이로 걸름망이 서 있고, 그 너머로 빗물 수로가 다리까지 멀어진다
#   낡은 펌프실(3186 까지)  천장이 낮고 벽 아래에 타일을 둘렀다. 벽 하나가 크게 뚫려 물이 고이는 지하 기둥 숲이 보인다
#   큰 펌프실(5236 까지)    천장이 보이지 않게 높다. 달팽이 모양의 거대한 펌프가 구덩이에 앉아 있고, 같은 펌프들이 깊은 데까지 늘어서 있다
#   방류지(끝까지)          강가의 수문. 강 건너 도시의 불빛이 물에 비치고, 오른쪽 끝의 건물에 나가는 문이 있다
# 굵은 토출관 하나가 첫 펌프에서 나와 방류지까지 간다. 저격수의 발판은 모두 이 관 위에 얹혀 있다. 거대한 펌프 앞에서는 관이 바닥 밑으로 내려갔다가 다시 올라온다.
#
# 발판과 방류구와 관문의 자리는 배치 자료(MapsWater._pump_station)에서 읽는다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")
const Drill: GDScript = preload("res://tools/bake/parts/Drill.gd")

const NAME: String = "pump_station_0"
const WIDE: float = 6200.0
const GROUND: float = 600.0
const EDGE: float = 9.0           # 바닥 끝이 게임 면보다 나온 길이
const DECK: float = -130.0        # 앞쪽 작업 바닥의 뒤 끝. 취수구와 방류지에서는 그 뒤가 물이다
const WALL: float = -330.0        # 걸름망과 낡은 펌프실의 뒷벽이 선 깊이
const DEEP: float = -1300.0       # 큰 펌프실의 뒷벽
const QUAY: float = -440.0        # 방류지의 둑과 수문이 선 깊이
const TOP: float = -470.0         # 짓는 가장 높은 곳
const LEFT: float = -30.0         # 왼쪽 끝 벽의 안쪽 면
const W1 := Vector2(960.0, 1004.0)       # 취수구와 낡은 펌프실 사이의 벽
const W2 := Vector2(3186.0, 3234.0)      # 관문이 난 벽
const W3 := Vector2(5236.0, 5280.0)      # 큰 펌프실과 방류지 사이의 벽
const RIGHT: float = 5950.0       # 나가는 문이 있는 건물의 왼쪽 면
const DOORWAY: float = 392.0      # 벽을 뚫은 통로의 윗면
const CEIL2: float = 84.0         # 낡은 펌프실의 천장
const CEIL3: float = -150.0       # 큰 펌프실의 천장
const SEA: float = 652.0          # 수로와 방류지의 물 높이
const WELL: float = 772.0         # 바닥 밑에 고인 물의 높이
const MAIN_Y: float = 381.0       # 토출관의 가운데 높이. 저격수의 발판(340)보다 41 아래다
const MAIN_Z: float = -100.0
const MAIN_R: float = 26.0
const PIPE: float = MAIN_Z + MAIN_R * 0.6      # 토출관이 담기는 그림의 깊이. 관에 붙은 것은 같은 깊이에 담아야 카메라가 움직일 때 관에서 미끄러지지 않는다
const STAND: float = -60.0                      # 발판을 받치는 뒷다리의 깊이
const PROPS: Array = [1478.0, 1762.0, 2340.0, 2976.0, 3694.0, 4116.0, 4938.0]      # 굵은 관을 받치는 콘크리트 받침의 자리
const ON_WALL: float = WALL + 22.0             # 뒷벽에 붙은 것들이 담기는 깊이
const PAINT_W: Color = Color(0.50, 0.485, 0.44)
const TEAL: Color = Color(0.074, 0.096, 0.100)      # 펌프와 굵은 관의 칠

# 빛 묶음(비트). 빛줄기를 등마다 따로 구우므로 큰 등은 저마다 한 자리를 쓴다.
enum G { RACK = 1, GAUGE = 2, TANK = 4, GIANT = 8, ROW = 16, SLUICE = 32, DOOR = 64, STREET = 128, MOON = 256, LOW = 512, UNDER = 1024, FILL = 2048, SIDE = 4096, LEVER = 8192 }

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var wt: RefCounted = null
var dr: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_pump_station", 0)
var decks: Array[Vector3] = []   # 발판마다 (왼쪽, 오른쪽, 윗면)
var placed: Array[String] = []
var floor_: int = -1             # 앞쪽 작업 바닥의 덩어리 번호

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.TANK | G.STREET | G.ROW,
		"fog": 0.00070, "fog_g": 0.42, "amb": Vector4(0.0080, 0.0096, 0.0122, 0.022),
		"fog_tint": Vector4(0.88, 0.94, 1.0, 0.0), "fog_room": Vector4(400.0, 1100.0, 0.20, 0.6),
	}

func zones() -> Dictionary:
	return {
		"sky": {"scale": 0.75, "spp": 32, "far": 90000.0, "fog": 0.0, "together": 1.0},
		"canal": {"scale": 1.0, "spp": 110, "lens": 2.0, "focus": -400.0, "far": 9000.0, "together": 0.02, "fog": 0.00042},
		"deep": {"scale": 1.0, "spp": 110, "lens": 2.0, "focus": -400.0, "far": 9000.0, "together": 0.02},
		"river": {"scale": 1.3, "spp": 96, "fog": 0.0, "fog_lights": 0, "far": 26000.0, "together": 0.05},
		"tank": {"scale": 1.0, "spp": 128, "lens": 0.4, "focus": -760.0, "far": 9000.0, "together": 0.02, "fog": 0.00038},
		"near": {"scale": 1.12, "spp": 64},
		"side": {"scale": 0.75, "spp": 72},      # 방을 가르는 벽의 옆면. 넓고 어둡다
		"roof": {"scale": 0.6, "spp": 72},       # 천장
		"cut": {"scale": 0.4, "spp": 48, "fog": 0.0},
		"rake": {"scale": 1.3, "spp": 96},
		"low": {"scale": 0.9, "spp": 64, "lights": G.LOW | G.UNDER},
		"well": {"scale": 0.75, "spp": 96, "lights": G.LOW | G.UNDER},      # 바닥 밑의 물
	}.merged(Night.zones())

# 등마다의 빛줄기. order 는 [놓는 깊이, 얹는 몫]의 목록이다. 앞이 막힌 데서 생기는 빛은 막은 것의 바로 앞에 놓는다.
func beams() -> Array:
	return [
		{"name": "rack", "from": RACK_AT, "to": RACK_TO, "wide": 24.0, "fog_lights": G.RACK, "behind": -240.0, "eye": 760.0, "order": [[-240.0, 1.0]]},
		{"name": "gauge", "from": GAUGE_AT, "to": Vector3(GAUGE_AT.x, GROUND, GAUGE_AT.z), "wide": 60.0, "fog_lights": G.GAUGE, "behind": GAUGE_AT.z, "eye": GAUGE_AT.x, "order": [[GAUGE_AT.z, 1.0]]},
		{"name": "giant", "from": GIANT_AT, "to": GIANT_TO, "wide": 25.0, "fog_lights": G.GIANT, "behind": -190.0, "eye": GIANT_AT.x + 100.0, "order": [[-190.0, 1.0]]},
		{"name": "sluice", "from": SLUICE_AT, "to": Vector3(SLUICE_AT.x - 20.0, SEA, SLUICE_AT.z + 30.0), "wide": 52.0, "fog_lights": G.SLUICE, "behind": -370.0, "eye": 5560.0, "order": [[-370.0, 1.0]]},
		{"name": "door", "from": Vector3(6060.0, 470.0, -60.0), "to": Vector3(6060.0, GROUND, -30.0), "wide": 38.0, "fog_lights": G.DOOR, "order": [[-24.0, 1.0]]},
	]

# 걸름망의 쓰레기를 긁어 올리는 기계가 레일을 따라 천천히 오간다.
func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 66.0, EDGE],
		"moves": [{"sprite": "rake", "at": [RAKE.x, RAKE.y], "sway": [SWAY, 0.0, 58.0]}]}

func spots() -> Dictionary:
	return {"rake": {"at": [RAKE.x, RAKE.y], "moves": [[-SWAY, 0.0], [0.0, 0.0], [SWAY, 0.0]]}}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	wt = Water.new(kit)
	dr = Drill.new(kit)
	s = Night.new(kit, GROUND)
	decks = wt.decks(map)
	_sky()
	k.zone = "canal"
	_channel()
	k.zone = "tank"
	_tank()
	k.zone = "deep"
	_deep_hall()
	k.zone = "near"
	_floor()
	_intake()
	_rake()
	_old_hall()
	_big_hall()
	_main()
	_outlets()
	_outfall()
	_exit()
	_marks()
	_well()
	_lights()
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, NAME)
	dev.stains(map, WALL)

# 콘크리트의 결. 구역마다 거푸집 널의 크기와 낡은 정도가 다르다
func _conc(gain: float, w: float, h: float, wear: float, seed_: int) -> Dictionary:
	return {"tint": Parts.CONC * gain, "b": Vector4(w, h, 0.9, wear), "seed": seed_, "wear": 0.8, "r": 1.0, "takes": true}

# ── 하늘과 먼 풍경 ───────────────────────────────────────────

# 먼 것의 x 는 카메라가 왼쪽 끝에 있을 때 보이는 자리다. 카메라가 오른쪽 끝에 가면 492px 왼쪽으로 흐르므로 취수구와 방류지에서 보이는 도시가 다르다.
func _sky() -> void:
	s.sky({"horizon": 292.0, "clouds": 0.62, "moon": Vector4(431.0, 171.0, 13.0, 0.19), "reach": 130.0})
	s.city(-60.0, 780.0, 304.0, 40.0, 104.0, 0.92, {"seed": 21, "big": 0.8, "lit": 0.14})
	s.city(800.0, 1960.0, 334.0, 34.0, 150.0, 0.90, {"seed": 34, "lit": 0.16})
	# 강 건너 둑길의 등. 물에는 같은 자리의 등이 따로 비친다
	var d := RandomNumberGenerator.new()
	d.seed = 77
	var z: float = s.z_of(0.90)
	k.zone = "far"
	var x: float = 824.0
	while x < 1920.0:
		var was: int = k.kind
		k.kind = Night.GHOST
		s.spark(x, 331.0, z, 1.5, 0.75)
		k.kind = was
		_glint(5560.0 + (x - 492.0 - 640.0) * 5.04, 628.0, 5.0 + d.randf() * 5.0, 9.0 + d.randf() * 12.0)
		x += d.randf_range(34.0, 92.0)
	# 강물. 먼 불빛이 비친 줄이 늘 불빛의 바로 밑에 오도록 도시와 같은 깊이의 그림에 담는다
	k.zone = "river"
	k.fold(Vector2(2600.0, z), Vector2(11400.0, z), 960.0, 4200.0, 5560.0)
	s.mirror(1800.0, 9800.0, 660.0, -5290.0, 1.0, 0)
	s.mirror(-1500.0, 2300.0, SEA, -2360.0, 1.0, 0)
	k.zone = "river"
	var wet: Dictionary = {"tint": Color(0.010, 0.014, 0.015), "b": Vector4(0.7, 0.0, 1.0, 0.34), "seed": 9}
	k.block(Vector3(4700.0, 660.0, -5200.0), Vector3(9000.0, 664.0, DEEP - 60.0), Kit.M.WATER, wet)      # 큰 펌프실의 뒤로는 벽 너머에서만 이어진다
	k.unfold()
	k.solid(Vector3(W3.y, 660.0, DEEP - 84.0), Vector3(6900.0, 664.0, QUAY - 60.0), Kit.M.WATER, wet, {"sides": "t"})      # 가까운 물은 제 원근으로 움직여야 카메라가 올라가도 둑과 떨어지지 않는다

# 물에만 비치는 불빛 하나
func _glint(x: float, y: float, half: float, power: float) -> void:
	var was: int = k.kind
	k.kind = Kit.LENS
	k.unseen()
	k.block(Vector3(x - half, y - 14.0, -5260.0), Vector3(x + half, y + 14.0, -5256.0), Kit.M.GLOW, {"tint": Night.SODIUM, "b": Vector4(power * 0.4, 0.0, 0.0, 0.0)})
	k.unfold()
	k.kind = was

# ── 1. 취수구 너머의 빗물 수로 ────────────────────────────────

const CANAL := Vector2(-40.0, 880.0)      # 수로 양쪽 둑의 안쪽 면
const BANK: float = 420.0                 # 둑의 윗면
const ROAD: float = -1500.0               # 수로를 덮은 찻길의 앞면. 물은 그 밑의 어두운 구멍 셋에서 나온다
const SIDE: float = 1010.0                # 수로를 따라 뒤로 뻗은 건물의 옆벽. 안쪽이 저수조다

func _channel() -> void:
	var wall: Dictionary = _conc(0.62, 190.0, 0.0, 0.8, 61)
	# 물. 멀리 있는 등이 비친 줄이 등의 바로 밑에 오도록 찻길의 깊이에 담는다
	k.fold(Vector2(-900.0, ROAD + 20.0), Vector2(1700.0, ROAD + 20.0), 640.0, 1010.0, 720.0)
	k.block(Vector3(CANAL.x - 4.0, SEA, ROAD - 60.0), Vector3(CANAL.y + 4.0, SEA + 4.0, WALL - 8.0), Kit.M.WATER, {"tint": Color(0.010, 0.014, 0.013), "b": Vector4(0.55, 0.0, 1.0, 0.30)})
	k.unfold()
	for e in [[-1700.0, CANAL.x, "rt"], [CANAL.y, SIDE, "lt"]]:
		k.solid(Vector3(float(e[0]), BANK, ROAD - 40.0), Vector3(float(e[1]), SEA + 4.0, WALL - 66.0), Kit.M.CONCRETE, wall, {"sides": str(e[2])})
	for e in [[CANAL.x - 7.0, 1.0], [CANAL.y + 7.0, -1.0]]:      # 둑 위의 난간
		var x: float = float(e[0])
		k.fold(Vector2(x, -410.0), Vector2(x, ROAD), BANK - 40.0, BANK + 2.0)
		k.put(Kit.S.RAILING, Vector3(x, BANK - 18.0, (ROAD - 410.0) * 0.5), Vector3((-ROAD - 410.0) * 0.5, 18.0, 1.6), Kit.M.PLAIN, {"rot": Vector3(0.0, 90.0, 0.0), "tint": Color(0.040, 0.042, 0.044), "takes": false, "a": Vector4(64.0, 1.6, 1.0, 4.0)})
		k.unfold()
	for e in [[CANAL.x - 54.0, -640.0, 1.0, 3400.0], [CANAL.x - 54.0, -1010.0, 1.0, 2600.0], [CANAL.y + 58.0, -820.0, -1.0, 3000.0]]:
		k.card(float(e[1]))
		st.lamp_post(float(e[0]), BANK, float(e[1]), float(e[2]), {"power": float(e[3]), "group": G.STREET, "shine": 9.0})
		k.uncard()
	# 찻길과 그 밑의 배수 암거. 오른쪽은 펌프장 건물에 닿는다
	k.card(ROAD)
	k.block(Vector3(-2400.0, 300.0, ROAD - 110.0), Vector3(SIDE, 330.0, ROAD - 2.0), Kit.M.CONCRETE, _conc(0.55, 0.0, 0.0, 0.7, 62))
	k.block(Vector3(-2400.0, 286.0, ROAD - 8.0), Vector3(SIDE, 308.0, ROAD), Kit.M.CONCRETE, _conc(0.72, 120.0, 0.0, 0.7, 63))
	wt.wall_with(CANAL.x - 30.0, CANAL.y + 30.0, 330.0, SEA + 4.0, ROAD - 12.0, Kit.M.CONCRETE, _conc(0.60, 150.0, 90.0, 0.8, 64), [Rect2(0.0, 430.0, 236.0, 230.0), Rect2(302.0, 430.0, 236.0, 230.0), Rect2(604.0, 430.0, 236.0, 230.0)], 60.0)
	k.block(Vector3(-200.0, 400.0, ROAD - 420.0), Vector3(1000.0, SEA + 4.0, ROAD - 400.0), Kit.M.PLAIN, {"tint": Color(0.004, 0.005, 0.006), "takes": false})
	k.block(Vector3(-60.0, SEA, ROAD - 402.0), Vector3(900.0, SEA + 4.0, ROAD - 60.0), Kit.M.WATER, {"tint": Color(0.010, 0.014, 0.013), "b": Vector4(0.55, 0.0, 1.0, 0.30)})      # 암거 속의 물
	k.block(Vector3(-900.0, SEA + 3.0, ROAD - 66.0), Vector3(1700.0, 1100.0, ROAD - 62.0), Kit.M.PLAIN, {"tint": Color(0.010, 0.012, 0.012), "takes": false})      # 카메라가 올라가면 물의 그림이 짧아진다. 그 밑으로 하늘이 비치지 않게 막는다
	for e in [[-330.0, 1.0], [268.0, 1.0], [586.0, -1.0]]:
		st.lamp_post(float(e[0]), 292.0, ROAD - 50.0, float(e[1]), {"h": 190.0, "arm": 46.0, "power": 2600.0, "group": G.STREET, "shine": 9.0})
	k.uncard()
	# 왼쪽 둑의 창고
	k.solid(Vector3(-760.0, 250.0, -1420.0), Vector3(-226.0, BANK, -1040.0), Kit.M.CONCRETE, _conc(0.42, 0.0, 0.0, 0.7, 66), {"sides": "r"})
	k.fold(Vector2(-226.0, -1040.0), Vector2(-226.0, -1420.0), 270.0, 330.0)
	for e in [-1120.0, -1206.0, -1330.0]:
		k.block(Vector3(-226.5, 284.0, float(e) - 22.0), Vector3(-225.4, 312.0, float(e) + 22.0), Kit.M.PANE, {"tint": Color(1.0, 0.62, 0.30), "r": 0.1, "b": Vector4(0.0 if float(e) == -1206.0 else 0.30, 0.0, 0.8, 1.0)})
	k.unfold()
	# 펌프장 건물의 옆벽. 등 하나가 비춘다
	k.solid(Vector3(SIDE, TOP, -1930.0), Vector3(SIDE + 15.0, BANK, WALL - 66.0), Kit.M.CONCRETE, _conc(0.60, 210.0, 168.0, 0.8, 67), {"sides": "l"})

# ── 1. 취수구 ────────────────────────────────────────────────

const PIERS: Array = [[236.0, 318.0], [655.0, 700.0], [890.0, 960.0]]      # 걸름망 사이의 기둥
const RACK_AT := Vector3(724.0, 176.0, -232.0)
const RACK_TO := Vector3(540.0, 640.0, -300.0)

func _intake() -> void:
	var c: Dictionary = _conc(0.72, 168.0, 112.0, 0.9, 51)
	# 왼쪽 끝 벽. 요원이 타고 내려온 사다리가 있다
	var rear: int = _slab(Vector3(LEFT - 760.0, TOP, WALL - 90.0), Vector3(LEFT, SEA + 2.0, DECK), c, {"sides": "r"})
	_slab(Vector3(LEFT - 760.0, TOP, DECK), Vector3(LEFT, GROUND, 60.0), c, {"sides": "r", "with": rear})
	k.mass(Vector3(LEFT, TOP, -92.0), Vector3(LEFT + 10.0, GROUND, -60.0), {"sides": "r", "tol": 8.0})
	k.put(Kit.S.LADDER, Vector3(LEFT + 8.0, (TOP + GROUND) * 0.5, -76.0), Vector3(12.0, (GROUND - TOP) * 0.5, 1.8), Kit.M.PAINT, {"rot": Vector3(0.0, 90.0, 0.0), "tint": Water.RUSTY * 1.2, "wear": 0.7, "a": Vector4(10.0, 1.2, 1.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	k.close()
	for e in PIERS:
		p.pillar(Vector3(float(e[0]), TOP, WALL - 70.0), Vector3(float(e[1]), SEA + 1.0, WALL + 40.0), 9.0, Parts.CONC * 0.70, {"b": Vector4(0.0, 112.0, 0.9, 0.9), "takes": true})
	# 걸름망. 왼쪽 칸은 살이 뜯겨 있다
	k.card(WALL - 12.0)
	for e in [[LEFT + 6.0, 84.0], [166.0, 230.0], [324.0, 649.0], [706.0, 884.0]]:
		wt.trash_rack(float(e[0]), float(e[1]), 300.0, SEA + 40.0, WALL - 6.0, {"gap": 11.0, "junk": SEA - 16.0})
	for e in [[90.0, 300.0, 98.0, 430.0, 74.0, 520.0], [102.0, 300.0, 120.0, 380.0, 134.0, 452.0], [160.0, 300.0, 152.0, 404.0, 176.0, 500.0], [90.0, 690.0, 96.0, 590.0, 78.0, 540.0], [158.0, 690.0, 156.0, 610.0, 170.0, 566.0]]:      # 휘어 벌어진 살
		wt.bar(Vector3(float(e[0]), float(e[1]), WALL - 30.0), Vector3(float(e[2]), float(e[3]), WALL - 18.0), 1.1, 2.6, Color(0.070, 0.058, 0.048), Kit.M.RUST)
		wt.bar(Vector3(float(e[2]), float(e[3]), WALL - 18.0), Vector3(float(e[4]), float(e[5]), WALL - 4.0), 1.1, 2.6, Color(0.070, 0.058, 0.048), Kit.M.RUST)
	k.uncard()
	wt.water(LEFT, W1.x, SEA, WALL - 12.0, DECK, {"flow": 0.4, "deep": 40.0})
	k.card(DECK)
	p.railing(LEFT + 2.0, W1.x - 2.0, GROUND, DECK + 3.0, 37.0, 61.0, Parts.STEEL * 0.7, 1.6)
	k.uncard()
	# 물 높이를 재는 눈금자
	k.card(WALL + 40.0)
	k.block(Vector3(264.0, 330.0, WALL + 40.0), Vector3(284.0, SEA, WALL + 41.4), Kit.M.PAINT, {"tint": PAINT_W * 0.8, "wear": 0.6, "takes": true})
	var y: float = 336.0
	var i: int = 0
	while y < SEA:
		k.block(Vector3(264.0, y, WALL + 41.0), Vector3(264.0 + (13.0 if i % 5 == 0 else 7.0), y + 1.7, WALL + 41.8), Kit.M.PLAIN, {"tint": Parts.INK})
		y += 8.0
		i += 1
	k.uncard()
	var e: Vector3 = decks[0]
	wt.stand(e.x, e.y, e.z, GROUND, STAND, 6.4, {"rail": 33.0, "feet": [e.x + 18.0, e.x + 92.0, e.y - 18.0]})
	k.card(-100.0)
	st.dumpster(e.x + 56.0, GROUND, -112.0, {"w": 82.0, "ajar": 24.0})
	k.uncard()

# 걸름망에 걸린 것을 긁어 올리는 기계. 기둥에 건 레일을 따라 옆으로 다니고, 밧줄에 매단 갈퀴를 내렸다가 올린다.
const RAKE := Vector3(520.0, 150.0, -244.0)
const SWAY: float = 70.0

func _rake() -> void:
	k.card(RAKE.z + 6.0)
	for x in [LEFT + 7.0, 277.0, 677.0, 925.0]:      # 레일을 받치는 팔
		k.block(Vector3(float(x) - 7.0, 118.0, WALL + 38.0), Vector3(float(x) + 7.0, 140.0, RAKE.z + 6.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.6, "wear": 0.6, "b": Vector4(0.8, 0.0, 0.0, 0.6)})
	p.beam(Vector3(LEFT, 104.0, RAKE.z), Vector3(W1.x, 104.0, RAKE.z), 9.0, 13.0, Parts.STEEL * 0.8, 0.6, 90.0, 1.8, 2.0, 60.0)
	k.uncard()
	k.zone = "rake"
	k.sprite = "rake"
	k.kind = Kit.MOVER
	var z: float = RAKE.z + 14.0
	k.card(z)
	var tint := Color(0.100, 0.118, 0.112)
	for x in [-34.0, 34.0]:
		k.put(Kit.S.SHEAVE, Vector3(RAKE.x + float(x), 104.0, z - 2.0), Vector3(9.0, 9.0, 2.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.8, "wear": 0.6, "a": Vector4(2.0, 0.8, 2.4, 4.0)})
		p.plate(Vector3(RAKE.x + float(x) - 5.0, 98.0, z - 5.0), Vector3(RAKE.x + float(x) + 5.0, 130.0, z), tint * 0.8, 0.6)
	p.plate(Vector3(RAKE.x - 58.0, 126.0, z - 16.0), Vector3(RAKE.x + 58.0, 176.0, z), tint, 0.6, 1.0)
	p.plate(Vector3(RAKE.x - 52.0, 133.0, z), Vector3(RAKE.x - 6.0, 170.0, z + 2.0), tint * 0.9, 0.6)
	for i in 6:
		p.plate(Vector3(RAKE.x + 6.0, 134.0 + 6.0 * float(i), z), Vector3(RAKE.x + 34.0, 136.4 + 6.0 * float(i), z + 1.6), tint * 0.6, 0.5)
	k.put(Kit.S.CYL, Vector3(RAKE.x, 184.0, z - 4.0), Vector3(12.0, 46.0, 12.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL * 0.7, "wear": 0.6, "r": 1.0, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	for x in [-30.0, 30.0]:
		p.rope(Vector3(RAKE.x + float(x), 186.0, z + 4.0), Vector3(RAKE.x + float(x), 356.0, z + 4.0), 1.0)
	# 갈퀴. 이가 아래로 굽어 있고 건져 올린 풀이 걸려 있다
	p.plate(Vector3(RAKE.x - 48.0, 354.0, z - 6.0), Vector3(RAKE.x + 48.0, 366.0, z + 6.0), tint * 0.9, 0.7)
	for i in 9:
		var x: float = RAKE.x - 44.0 + 11.0 * float(i)
		wt.bar(Vector3(x, 364.0, z + 2.0), Vector3(x, 392.0, z + 2.0), 1.4, 2.6, Parts.STEEL * 0.8, Kit.M.RUST)
		wt.bar(Vector3(x, 391.0, z + 2.0), Vector3(x + 1.5, 399.0, z + 9.0), 1.4, 2.4, Parts.STEEL * 0.8, Kit.M.RUST)
	for e in [[-20.0, 396.0, 30.0, 9.0], [22.0, 402.0, 22.0, 12.0]]:
		k.put(Kit.S.BUSH, Vector3(RAKE.x + float(e[0]), float(e[1]), z + 4.0), Vector3(float(e[2]), float(e[3]), 6.0), Kit.M.LEAF, {"tint": Color(0.074, 0.062, 0.042), "a": Vector4(6.0, 1.4, 0.15, 3.4), "takes": false})
	k.uncard()
	k.zone = "near"
	k.sprite = ""
	k.kind = Kit.SOLID

# ── 바닥과 벽 ────────────────────────────────────────────────

const PIT := Rect2(4096.0, -490.0, 600.0, 296.0)      # 거대한 펌프가 앉은 구덩이 (x, z, 너비, 깊이)

# 상자 하나로 된 콘크리트 덩어리. 덩어리의 번호를 돌려준다
func _slab(lo: Vector3, hi: Vector3, c: Dictionary, how: Dictionary) -> int:
	var m: int = k.mass(lo, hi, how)
	k.block(lo, hi, Kit.M.CONCRETE, c)
	k.close()
	return m

# 바닥과 벽과 천장은 서로 만나는 모서리에서 끝난다. 벽을 바닥 밑이나 천장 위로 넘겨 지으면 서로 앞뒤로 엇갈려, 그리는 차례를 세우려고 면이 잘게 나뉜다.
func _floor() -> void:
	var x1: float = WIDE + 560.0
	var top: Dictionary = {"tint": Parts.CONC * 0.78, "b": Vector4(208.0, 0.40, 0.0, 0.0), "wear": 0.7, "r": 0.8, "takes": true}
	var face: Dictionary = {"tint": Parts.CONC * 0.9, "b": Vector4(232.0, 400.0, 0.9, 0.9), "wear": 0.9, "r": 1.6, "takes": true}
	floor_ = k.mass(Vector3(LEFT - 40.0, GROUND, DECK), Vector3(x1, GROUND + 66.0, EDGE), {"sides": "t", "look": "floor", "hollow": true})
	k.block(Vector3(LEFT - 40.0, GROUND, DECK), Vector3(x1, GROUND + 6.0, EDGE - 3.0), Kit.M.FLOOR, top)
	k.block(Vector3(LEFT - 40.0, GROUND + 5.0, DECK), Vector3(x1, GROUND + 66.0, EDGE - 2.0), Kit.M.CONCRETE, face)
	k.block(Vector3(LEFT - 40.0, GROUND + 0.6, EDGE - 4.0), Vector3(x1, GROUND + 13.0, EDGE), Kit.M.PAINT, {"tint": Parts.STEEL, "wear": 0.6, "r": 1.1, "b": Vector4(0.7, 0.0, 0.0, 0.0)})
	wt.lip(LEFT - 40.0, WIDE + 60.0, GROUND, 3.0, EDGE + 0.6, 0.14)
	k.close()
	# 낡은 펌프실의 안쪽 바닥
	k.mass(Vector3(W1.y, GROUND, WALL - 44.0), Vector3(W2.x, GROUND + 60.0, DECK), {"sides": "t", "look": "floor", "hollow": true, "with": floor_})
	k.block(Vector3(W1.y, GROUND, WALL - 44.0), Vector3(W2.x, GROUND + 60.0, DECK), Kit.M.FLOOR, top)
	k.close()
	# 큰 펌프실의 안쪽 바닥. 구덩이만큼 비어 있다
	var big: int = k.mass(Vector3(W2.y, GROUND, DEEP), Vector3(W3.x, GROUND + 60.0, DECK), {"sides": "t", "look": "floor", "hollow": true, "with": floor_})
	for e in [[W2.y, PIT.position.x, DEEP, DECK], [PIT.end.x, W3.x, DEEP, DECK], [PIT.position.x, PIT.end.x, DEEP, PIT.position.y], [PIT.position.x, PIT.end.x, PIT.end.y, DECK]]:
		k.block(Vector3(float(e[0]), GROUND, float(e[2])), Vector3(float(e[1]), GROUND + 60.0, float(e[3])), Kit.M.FLOOR, top)
	k.close()
	wt._hole(big, PIT, GROUND, GROUND + 60.0, DECK, Kit.M.CONCRETE, _conc(0.40, 0.0, 0.0, 0.9, 52))
	k.block(Vector3(PIT.position.x, GROUND + 60.0, PIT.position.y), Vector3(PIT.end.x, GROUND + 70.0, PIT.end.y), Kit.M.PLAIN, Drill.HOLE)

# 앞뒤로 뻗어 방을 가르는 벽. 왼쪽 면과 오른쪽 면은 높이가 다르므로 두 겹으로 짓는다. l 과 r 은 왼쪽 면과 오른쪽 면의 [위 끝, 아래 끝, 뒤 끝]이다.
# near 보다 앞쪽은 사람이 지나는 통로라 head 위만 막혀 있고, 그 위의 벽은 바닥 끝까지 나온다. 바닥 끝의 앞면(cut)은 건물을 자른 단면이다.
func _partition(x: Vector2, l: Vector3, r: Vector3, near: float, head: float, c: Dictionary, cut: Dictionary) -> void:
	var mid: float = (x.x + x.y) * 0.5
	k.zone = "side"
	for e in [[x.x, mid, l, "l"], [mid, x.y, r, "r"]]:
		var y: Vector3 = e[2]
		var a: float = float(e[0])
		var b: float = float(e[1])
		var rear: int = _slab(Vector3(a, y.x, y.z), Vector3(b, y.y, near), c, {"sides": str(e[3])})
		if y.x < head - 20.0:
			k.mass(Vector3(a, y.x, near), Vector3(b, head, EDGE), {"sides": str(e[3]) + "b", "with": rear})
			k.block(Vector3(a, y.x, near), Vector3(b, head, EDGE - 2.0), Kit.M.CONCRETE, c)
			k.block(Vector3(a, y.x, EDGE - 2.0), Vector3(b, head, EDGE), Kit.M.CONCRETE, cut)
			k.close()
	k.zone = "near"

# 천장. x 는 두 벽의 안쪽 면이고 y 는 천장의 높이다. 천장판의 앞 끝은 벽의 두께만큼 양옆으로 이어지고, 그 위는 건물을 자른 단면이라 검게 가라앉는다
func _roof(x: Vector2, y: float, back: float) -> void:
	var c: Dictionary = _conc(0.50, 0.0, 0.0, 0.8, 53)
	k.zone = "roof"
	k.solid(Vector3(x.x, y - 26.0, back), Vector3(x.y, y, EDGE), Kit.M.CONCRETE, c, {"sides": "b"})
	for e in [x.x - 22.0, x.y]:
		k.solid(Vector3(float(e), y - 26.0, back), Vector3(float(e) + 22.0, y, EDGE), Kit.M.CONCRETE, c, {"sides": ""})
	k.zone = "cut"
	k.solid(Vector3(x.x - 22.0, TOP, back), Vector3(x.y + 22.0, y - 26.0, EDGE), Kit.M.CONCRETE, _conc(0.20, 0.0, 0.0, 0.9, 54), {"sides": ""})      # 벽과 앞면이 나란해야 카메라가 올라갔을 때 사이로 하늘이 보이지 않는다
	k.zone = "near"

# ── 2. 낡은 펌프실 ───────────────────────────────────────────

const HOLE := Vector2(1560.0, 2380.0)      # 지하 기둥 숲이 보이는 자리
const HOLE_TOP: float = 150.0
const DADO: float = 432.0                   # 타일을 두른 높이
const GAUGE_AT := Vector3(2483.0, 418.0, -249.0)

func _old_hall() -> void:
	var c: Dictionary = _conc(0.78, 0.0, 0.0, 0.8, 55)
	var tile: Dictionary = {"tint": Color(0.27, 0.285, 0.26), "b": Vector4(0.0, 0.0, 0.8, 0.35), "seed": 56, "wear": 0.0, "r": 0.0, "takes": true}
	_partition(W1, Vector3(TOP, SEA + 2.0, WALL - 60.0), Vector3(CEIL2, GROUND, WALL), DECK, DOORWAY, _conc(0.74, 150.0, 112.0, 0.9, 57), _conc(0.34, 0.0, 0.0, 0.6, 58))
	k.card(EDGE + 1.0)      # 통로의 문틀
	p.plate(Vector3(W1.x - 4.0, DOORWAY - 5.0, EDGE - 8.0), Vector3(W1.y + 4.0, DOORWAY + 2.0, EDGE + 1.0), Parts.STEEL * 0.7, 0.6)
	k.uncard()
	_roof(Vector2(W1.y, W2.x), CEIL2, WALL)
	wt.wall_with(W1.y, W2.x, CEIL2, DADO, WALL, Kit.M.CONCRETE, c, [Rect2(HOLE.x, HOLE_TOP, HOLE.y - HOLE.x, DADO - HOLE_TOP)], 44.0)
	wt.wall_with(W1.y, W2.x, DADO, GROUND, WALL + 2.0, Kit.M.TILE, tile, [Rect2(HOLE.x, DADO, HOLE.y - HOLE.x, GROUND - DADO)], 46.0)
	k.card(WALL + 2.0)
	for e in [[W1.y, HOLE.x - 34.0], [HOLE.y + 34.0, W2.x]]:      # 타일의 윗단
		k.block(Vector3(float(e[0]), DADO - 5.0, WALL), Vector3(float(e[1]), DADO + 3.0, WALL + 6.0), Kit.M.TILE, tile.merged({"tint": Color(0.060, 0.085, 0.078), "b": Vector4(18.0, 9.0, 0.7, 0.2)}, true))
	k.uncard()
	for x in [HOLE.x - 34.0, HOLE.y]:
		p.pillar(Vector3(float(x), HOLE_TOP, WALL - 50.0), Vector3(float(x) + 34.0, GROUND, WALL + 14.0), 5.0, Parts.CONC * 0.74, {"b": Vector4(0.0, 112.0, 0.9, 0.8), "takes": true})
	k.solid(Vector3(HOLE.x - 34.0, HOLE_TOP - 34.0, WALL - 50.0), Vector3(HOLE.y + 34.0, HOLE_TOP, WALL + 14.0), Kit.M.CONCRETE, _conc(0.70, 0.0, 0.0, 0.8, 59), {"sides": "b"})
	k.card(WALL)
	p.railing(HOLE.x, HOLE.y, GROUND, WALL - 26.0, 38.0, 58.0, Parts.STEEL * 0.7, 1.7)
	k.uncard()
	for x in [1190.0, 1470.0, 1786.0, 2196.0, 2474.0, 2842.0]:      # 천장의 들보
		k.solid(Vector3(float(x) - 15.0, CEIL2, WALL), Vector3(float(x) + 15.0, CEIL2 + 26.0, -6.0), Kit.M.CONCRETE, _conc(0.50, 0.0, 0.0, 0.8, 60), {"sides": "lrb"})
	k.letters("name", Vector3(1262.0, 232.0, WALL), 40.0, Kit.F.WALL, PAINT_W, 0.72)
	k.letters("b2", Vector3(2596.0, 246.0, WALL), 58.0, Kit.F.WALL, PAINT_W, 0.72)
	# 펌프 둘
	k.card(PIPE)
	for x in PUMPS:
		wt.pump(float(x), GROUND - 16.0, MAIN_Z, {"size": 0.95, "up": MAIN_Y + 14.0 if float(x) > 2000.0 else MAIN_Y + 34.0, "tint": TEAL})
	k.uncard()
	# 계기반과 갓등. 이 방의 주광원이다
	k.card(ON_WALL)
	wt.gauge_board(2480.0, GROUND, WALL, {"w": 146.0, "h": 108.0, "dials": 12, "power": 820.0, "drop": 74.0, "reach": 60.0, "group": G.GAUGE})
	p.cabinet(Vector3(2690.0, 470.0, WALL), Vector3(2744.0, 584.0, WALL + 24.0), Parts.STEEL * 0.8)
	p.cabinet(Vector3(2752.0, 470.0, WALL), Vector3(2790.0, 584.0, WALL + 24.0), Parts.STEEL * 0.7)
	for x in [2702.0, 2716.0, 2730.0, 2770.0]:
		p.conduit(Vector3(float(x), CEIL2, WALL + 3.0), Vector3(float(x), 470.0, WALL + 3.0), 1.9)
	st.wall_lamp(Vector3(1120.0, 318.0, WALL), 62.0, {"power": 1000.0, "yaw": 24.0, "feed": 190.0, "group": G.SIDE})
	k.uncard()
	# 발판들
	var e: Vector3 = decks[1]
	wt.stand(e.x, e.y, e.z, GROUND, STAND, 6.4, {"rail": 33.0})
	e = decks[3]
	wt.pipe_bridge(e.x, e.y, e.z, GROUND, WALL, {"r": 15.0, "z": -58.0, "out": 34.0})
	e = decks[5]
	wt.stand(e.x, e.y, e.z, GROUND, STAND, 6.4, {"rail": 33.0})

# 벽 너머의 지하 저수조. 납작한 기둥이 물 속에서 줄지어 솟아 있고, 물 위에 세워 둔 등 몇 개가 안개를 밝힌다.
const TANK_Y: float = 668.0
const TANK_BACK: float = -1900.0

const HEAD: float = 124.0         # 저수조의 천장. 들보는 여기서 34px 내려온다
const TIDE: float = 446.0         # 비가 오면 물이 차오르는 높이. 그 아래는 젖어 어둡다
const CATWALK := Vector3(0.0, 344.0, -1010.0)      # 점검 통로의 밟는 면과 통로가 붙은 기둥의 앞면

# 저수조의 기둥. 거푸집을 이어 올린 자리마다 가는 홈이 둘러 있고, 물이 차오르던 높이 아래는 젖어 어둡다
func _column(x: float, z: float, o: Dictionary) -> void:
	const CUT: float = 15.0
	const HALF: float = 48.0
	k.mass(Vector3(x - HALF, HEAD + 34.0, z - 210.0), Vector3(x + HALF, TANK_Y, z), {"cut": CUT, "sides": "lr"})
	var rows: Array = [[HEAD + 34.0, TIDE, 0.0, 0.62], [TIDE, TANK_Y, 0.0, 0.36]]
	for y in [232.0, 338.0, 550.0]:
		rows.append([float(y) - 1.5, float(y) + 1.5, 0.6, 0.12])
	for e in rows:
		var lo: float = float(e[0])
		var hi: float = float(e[1])
		var g: float = float(e[2])
		var opt: Dictionary = o.merged({"tint": Parts.CONC * float(e[3]), "r": 0.6}, true)
		k.block(Vector3(x - HALF + CUT, lo, z - 210.0), Vector3(x + HALF - CUT, hi, z + g), Kit.M.CONCRETE, opt)
		k.block(Vector3(x - HALF - g, lo, z - 210.0), Vector3(x + HALF + g, hi, z - CUT), Kit.M.CONCRETE, opt)
		for side in [-1.0, 1.0]:
			k.put(Kit.S.BOX, Vector3(x + (HALF - CUT) * float(side), (lo + hi) * 0.5, z - CUT), Vector3(CUT / sqrt(2.0) + g, (hi - lo) * 0.5, CUT / sqrt(2.0) + g), Kit.M.CONCRETE, opt.merged({"rot": Vector3(0.0, 45.0, 0.0)}, true))
	k.close()

func _tank() -> void:
	const COLS: Array = [1160.0, 1530.0, 1895.0, 2290.0, 2640.0, 3030.0]
	var c: Dictionary = _conc(0.62, 0.0, 112.0, 0.8, 71)
	var o: Dictionary = {"b": Vector4(0.0, 112.0, 1.0, 0.9), "seed": 72, "wear": 0.9, "takes": true}
	wt.water(SIDE + 30.0, W2.x, TANK_Y, TANK_BACK, WALL - 50.0, {"flow": 0.4, "deep": 8.0, "gloss": 0.34})
	_slab(Vector3(SIDE + 15.0, HEAD, TANK_BACK), Vector3(SIDE + 30.0, TANK_Y, DEEP - 60.0), c, {"sides": "r"})
	_slab(Vector3(SIDE + 15.0, HEAD - 30.0, TANK_BACK - 30.0), Vector3(W2.x + 24.0, TANK_Y, TANK_BACK), c, {"sides": ""})
	# 천장. 앞뒤로 달리는 들보가 안쪽의 한 점으로 모여 얼마나 깊은지 보인다
	_slab(Vector3(SIDE + 15.0, HEAD - 30.0, TANK_BACK), Vector3(W2.x, HEAD, WALL - 62.0), c, {"sides": "b"})
	for x in [1530.0, 1895.0, 2290.0, 2640.0]:
		k.solid(Vector3(float(x) - 30.0, HEAD, TANK_BACK), Vector3(float(x) + 30.0, HEAD + 34.0, WALL - 124.0), Kit.M.CONCRETE, c.merged({"r": 4.0}), {"sides": "b"})
	k.solid(Vector3(SIDE + 15.0, HEAD, WALL - 122.0), Vector3(W2.x, HEAD + 40.0, WALL - 62.0), Kit.M.CONCRETE, c, {"sides": ""})
	for z in [-640.0, -1010.0]:
		for x in COLS:
			if absf(float(x) - 1970.0) < 470.0 - 0.4926 * (float(z) + 330.0):
				_column(float(x), float(z), o)
				for e in [[2.0, 30.0], [-26.0, 16.0]]:      # 물이 차오르내린 자국
					k.mark(Kit.K.TIDE, Vector3(float(x), TIDE + float(e[0]), float(z)), Vector2(48.0, float(e[1])), Kit.F.WALL, Color(0.10, 0.092, 0.072), 0.85)
				k.mark(Kit.K.RUN, Vector3(float(x) + 10.0, HEAD + 34.0, float(z)), Vector2(20.0, 190.0), Kit.F.WALL, Color(0.10, 0.092, 0.080), 0.6, Vector4(4.0, 0.2, 0.0, 0.0))
	k.card(-1500.0)      # 맨 뒷줄은 옆면이 보여도 몇 px 이라 한 장에 담는다
	for x in COLS:
		for e in [[HEAD + 34.0, TIDE, 0.62], [TIDE, TANK_Y, 0.36]]:
			k.put(Kit.S.BOX, Vector3(float(x), (float(e[0]) + float(e[1])) * 0.5, -1600.0), Vector3(48.0, (float(e[1]) - float(e[0])) * 0.5, 100.0), Kit.M.CONCRETE, {"tint": Parts.CONC * float(e[2]), "r": 0.6}.merged(o))
	k.uncard()
	k.card(TANK_BACK + 2.0)      # 안쪽 벽의 젖은 아래쪽
	k.block(Vector3(SIDE + 30.0, TIDE, TANK_BACK - 2.0), Vector3(W2.x, TANK_Y, TANK_BACK + 1.0), Kit.M.CONCRETE, c.merged({"tint": Parts.CONC * 0.36}, true))
	k.uncard()
	# 둘째 줄의 기둥을 따라가는 점검 통로와, 물가로 내려가는 사다리. 사람의 크기가 보여야 기둥이 얼마나 굵은지 안다
	const REACH: float = 46.0
	k.card(CATWALK.z + REACH)
	k.block(Vector3(SIDE + 30.0, CATWALK.y, CATWALK.z + 2.0), Vector3(W2.x, CATWALK.y + 4.0, CATWALK.z + REACH), Kit.M.PAINT, {"tint": Water.DARK * 0.8, "wear": 0.7, "r": 0.4, "b": Vector4(0.8, 0.0, 0.0, 0.3)})
	for x in COLS:      # 기둥에 물린 까치발
		for side in [-30.0, 30.0]:
			p.beam(Vector3(float(x) + float(side), CATWALK.y + 7.0, CATWALK.z), Vector3(float(x) + float(side), CATWALK.y + 7.0, CATWALK.z + REACH), 3.0, 5.0, Water.DARK * 0.8, 0.7)
			wt.rod(Vector3(float(x) + float(side), CATWALK.y + 44.0, CATWALK.z), Vector3(float(x) + float(side), CATWALK.y + 8.0, CATWALK.z + REACH - 6.0), 1.7, Water.DARK * 0.8)
	p.railing(SIDE + 30.0, W2.x, CATWALK.y, CATWALK.z + REACH - 3.0, 36.0, 74.0, Water.DARK * 0.8, 1.5)
	p.ladder(2060.0, CATWALK.y - 30.0, TANK_Y, CATWALK.z + REACH + 3.0, 9.0, Water.DARK * 0.9)
	k.uncard()
	# 물가에 세워 천장으로 올려 비추는 투광등 셋. 앞줄의 기둥은 그늘로 남고 안쪽일수록 밝다
	for e in [[1395.0, -1010.0, 1500.0, -1640.0, 900.0], [2115.0, -1010.0, 1990.0, -1700.0, 700.0], [2440.0, -640.0, 2330.0, -1100.0, 760.0]]:
		var foot := Vector3(float(e[0]), 636.0, float(e[1]))
		k.card(foot.z)
		wt.post(foot.x, foot.y + 6.0, TANK_Y, foot.z, 2.0, Water.DARK)
		k.uncard()
		p.flood(foot, Vector3(float(e[2]), 250.0, float(e[3])), Vector2(30.0, 22.0), float(e[4]), 24.0, 52.0, G.TANK, Water.AMBER, Parts.STEEL)
	for e in [[1700.0, -640.0, 420.0], [2204.0, -1010.0, 500.0]]:      # 물가의 작은 등. 물에 비친다
		var at := Vector3(float(e[0]), 556.0, float(e[1]))
		k.card(at.z)
		wt.post(at.x, at.y + 4.0, TANK_Y, at.z, 2.0, Water.DARK)
		wt.bulb(at, 7.0, float(e[2]), {"group": G.TANK})
		k.uncard()

# ── 3. 큰 펌프실 ─────────────────────────────────────────────

const GIANT_X: float = 4380.0
const GIANT_AT := Vector3(4176.0, 92.0, -196.0)
const GIANT_TO := Vector3(4400.0, 500.0, -330.0)
const HIGH_Y: float = 118.0      # 거대한 펌프의 토출관이 천장 가까이 지나는 높이
const HIGH_Z: float = -320.0
const HIGH_R: float = 50.0

# 깊은 데. 같은 펌프들이 안쪽 벽까지 늘어서 있고 저마다 머리 위에 등이 하나씩 있다. 멀어서 앞뒤 두께가 몇 px 이므로 하나를 한 장에 담는다
func _deep_hall() -> void:
	var c: Dictionary = _conc(0.72, 260.0, 170.0, 0.6, 81)
	var room: Rect2 = dr.observation(3316.0, 3566.0, 290.0, 362.0, DEEP, {"power": 200.0, "col": Color(1.0, 0.72, 0.44), "group": G.ROW, "desks": 3})
	dr.wall_with(W2.y, W3.x, CEIL3, GROUND, DEEP, Kit.M.CONCRETE, c, [room])
	for e in [[3730.0, -740.0, 3770.0, 176.0, 620.0], [3680.0, -1100.0, 3700.0, 196.0, 900.0], [5030.0, -880.0, 5050.0, 150.0, 700.0]]:
		var z: float = float(e[1])
		k.card(z + 40.0)
		wt.pump(float(e[0]), GROUND - 8.0, z, {"size": 1.9, "pad": 8.0, "up": CEIL3 + 2.0, "suction": false, "motor": false, "tint": TEAL})
		dr.shade_lamp(Vector3(float(e[2]), float(e[3]), z + 100.0), 24.0, float(e[4]), float(e[3]) - CEIL3, {"group": G.ROW})
		k.uncard()
	k.card(DEEP + 2.0)
	p.shutter(4420.0, 4700.0, 330.0, GROUND, DEEP + 2.0, Color(0.110, 0.120, 0.118))
	k.uncard()
	k.solid(Vector3(W2.y, CEIL3, -930.0), Vector3(W3.x, CEIL3 + 56.0, -900.0), Kit.M.CONCRETE, _conc(0.5, 0.0, 0.0, 0.7, 82), {"sides": ""})

func _big_hall() -> void:
	var c: Dictionary = _conc(0.76, 260.0, 170.0, 0.6, 83)
	var edge: Dictionary = _conc(0.34, 0.0, 0.0, 0.6, 84)
	# 관문이 난 벽. 문의 구동부 위로는 바닥 끝까지 나오고, 그 아래는 문 뒤에서 멈춘다
	_partition(W2, Vector3(CEIL2, GROUND, WALL), Vector3(CEIL3, GROUND, DEEP), -60.0, GROUND - 510.0, c, edge)
	_partition(W3, Vector3(CEIL3, GROUND, DEEP), Vector3(TOP, SEA + 2.0, DEEP - 40.0), DECK, DOORWAY, c, edge)
	k.card(EDGE + 1.0)
	p.plate(Vector3(W3.x - 4.0, DOORWAY - 5.0, EDGE - 8.0), Vector3(W3.y + 4.0, DOORWAY + 2.0, EDGE + 1.0), Parts.STEEL * 0.7, 0.6)
	k.uncard()
	_roof(Vector2(W2.y, W3.x), CEIL3, DEEP)
	# 거대한 펌프. 구덩이에 앉아 있어 아래가 바닥에 가린다
	var out: Vector3 = wt.pump(GIANT_X, GROUND + 56.0, HIGH_Z, {"size": 2.5, "pad": 6.0, "up": HIGH_Y + 92.0, "suction": false, "motor": false, "tint": TEAL * 1.1})
	k.card(HIGH_Z + HIGH_R * 0.6)
	wt.main_pipe([out, Vector3(out.x, HIGH_Y, HIGH_Z), Vector3(W3.x, HIGH_Y, HIGH_Z)], HIGH_R, GROUND, {"bend": 84.0, "saddle": false, "hang": CEIL3, "joint": 330.0, "tint": TEAL * 1.1})
	wt.collar(Vector3(W3.x - 2.0, HIGH_Y, HIGH_Z), HIGH_R, Vector3.RIGHT, Water.DARK, 12)
	k.uncard()
	for z in [PIT.position.y - 8.0, PIT.end.y + 8.0]:
		k.card(z)
		p.railing(PIT.position.x - 8.0, PIT.end.x + 8.0, GROUND, float(z), 38.0, 66.0, Parts.STEEL * 0.8, 1.7)
		k.uncard()
	for x in [PIT.position.x - 8.0, PIT.end.x + 8.0]:
		k.fold(Vector2(float(x), PIT.end.y + 8.0), Vector2(float(x), PIT.position.y - 8.0), GROUND - 40.0, GROUND + 1.0)
		k.put(Kit.S.RAILING, Vector3(float(x), GROUND - 19.0, PIT.position.y + PIT.size.y * 0.5), Vector3(PIT.size.y * 0.5 + 8.0, 19.0, 1.8), Kit.M.PAINT, {"rot": Vector3(0.0, 90.0, 0.0), "tint": Parts.STEEL * 0.8, "wear": 0.55, "takes": false, "a": Vector4(60.0, 1.7, 1.0, 4.0), "b": Vector4(0.7, 0.0, 0.0, 0.0)})
		k.unfold()
	# 펌프의 뚜껑을 들어내는 감개. 천장에 매단 레일을 따라 거대한 펌프의 위까지 다닌다
	const RAIL: float = HIGH_Z - 40.0
	k.card(RAIL)
	p.beam(Vector3(W2.y, 58.0, RAIL), Vector3(4430.0, 58.0, RAIL), 9.0, 13.0, Parts.STEEL * 0.8, 0.6, 90.0, 1.8, 2.0, 60.0)
	for x in [3330.0, 3640.0, 4010.0, 4400.0]:
		p.plate(Vector3(float(x) - 3.0, CEIL3, RAIL - 3.0), Vector3(float(x) + 3.0, 52.0, RAIL + 3.0), Parts.STEEL * 0.6, 0.6)
	p.plate(Vector3(3862.0, 48.0, RAIL + 6.0), Vector3(3910.0, 88.0, RAIL + 12.0), Parts.STEEL * 0.9, 0.6, 1.0)
	k.put(Kit.S.CYL, Vector3(3886.0, 96.0, RAIL), Vector3(11.0, 26.0, 11.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.30, 0.175, 0.045) * 0.8, "wear": 0.6, "r": 1.0})
	k.uncard()
	p.hook(Vector3(3886.0, 214.0, RAIL), 104.0)
	# 발판들
	var e: Vector3 = decks[7]
	wt.pipe_bridge(e.x, e.y, e.z, GROUND, WALL, {"r": 15.0, "z": -58.0, "out": 34.0})
	e = decks[9]
	wt.stand(e.x, e.y, e.z, GROUND, STAND, 6.4, {"rail": 33.0})

# ── 토출관 ───────────────────────────────────────────────────

const PUMPS: Array = [1306.0, 2126.0]      # 낡은 펌프 둘의 가운데 x
const DIVE := Vector2(4262.0, 4836.0)       # 거대한 펌프 앞에서 관이 바닥 밑으로 지나는 구간

# 첫 펌프에서 방류지까지 이어지는 굵은 관. 벽을 지날 때마다 벽면에 덮개가 있고, 바닥으로 들어가는 데마다 콘크리트 테가 있다.
func _main() -> void:
	var z: float = MAIN_Z
	var o: Dictionary = {"joint": 420.0, "tint": TEAL, "saddle": false}
	var neck: float = float(PUMPS[0]) + 66.0 * 0.95
	for x in PROPS:      # 관을 받치는 콘크리트 받침. 옆면까지 구워야 얇은 판으로 보이지 않는다
		var at: float = float(x)
		k.mass(Vector3(at - 15.0, MAIN_Y + 12.0, z - 22.0), Vector3(at + 15.0, GROUND - 13.0, z + 14.0), {"sides": "lr"})
		k.block(Vector3(at - 15.0, MAIN_Y + 12.0, z - 22.0), Vector3(at + 15.0, GROUND, z + 14.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.52, "r": 2.4, "wear": 0.9, "b": Vector4(0.0, 62.0, 0.8, 0.9), "seed": int(at)})
		p.plate(Vector3(at - 5.0, MAIN_Y + 9.0, z + 14.0), Vector3(at + 5.0, MAIN_Y + 34.0, z + 15.6), Water.DARK, 0.6)
		k.close()
		k.solid(Vector3(at - 24.0, GROUND - 13.0, z - 26.0), Vector3(at + 24.0, GROUND, z + 16.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.46, "r": 2.0, "wear": 0.9}, {"sides": "tlr"})
	k.card(PIPE)
	wt.main_pipe([Vector3(neck, MAIN_Y + 36.0, z), Vector3(neck, MAIN_Y, z), Vector3(W2.x, MAIN_Y, z)], MAIN_R, GROUND, o.merged({"bend": 34.0}))
	wt.main_pipe([Vector3(W2.y, MAIN_Y, z), Vector3(DIVE.x, MAIN_Y, z), Vector3(DIVE.x, GROUND, z)], MAIN_R, GROUND, o)
	wt.main_pipe([Vector3(DIVE.y, GROUND, z), Vector3(DIVE.y, MAIN_Y, z), Vector3(W3.x, MAIN_Y, z)], MAIN_R, GROUND, o)
	wt.main_pipe([Vector3(W3.y, MAIN_Y, z), Vector3(5346.0, MAIN_Y, z), Vector3(5346.0, GROUND, z)], MAIN_R, GROUND, o)
	for x in PROPS:      # 받침에 관을 죄는 띠쇠
		wt.rod(Vector3(float(x) - 5.0, MAIN_Y, z), Vector3(float(x) + 5.0, MAIN_Y, z), MAIN_R + 1.4, Water.DARK)
	for x in [W2.x - 2.0, W2.y + 2.0, W3.x - 2.0, W3.y + 2.0]:
		wt.collar(Vector3(float(x), MAIN_Y, z), MAIN_R, Vector3.RIGHT, Water.DARK, 10)
	for x in [DIVE.x, DIVE.y, 5346.0]:
		wt.collar(Vector3(float(x), GROUND - 5.0, z), MAIN_R, Vector3.UP, Water.DARK, 10)
		k.put(Kit.S.CYL, Vector3(float(x), GROUND - 2.0, z), Vector3(MAIN_R * 1.7, 2.4, MAIN_R * 1.7), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.5, "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.9)})
	k.uncard()
	for i in [2, 4, 6, 8, 10]:
		var e: Vector3 = decks[i]
		wt.pipe_walk(e.x, e.y, e.z, MAIN_Y, z, MAIN_R)

# 게임이 그리는 방류구에 물을 대는 관. 토출관에서 갈라져 내려오고, 토출관이 없는 취수구에서는 바닥에서 올라와 넘어온다.
func _outlets() -> void:
	const Z: float = -27.0
	var tint := Color(0.086, 0.150, 0.174) * 0.8
	for e in map["discharge_jets"]:
		var x: float = float((e as Dictionary)["x"])
		k.card(Z)
		if x < W1.x:
			wt.run([Vector3(x, GROUND - 76.0, Z), Vector3(x, 432.0, Z), Vector3(x - 62.0, 432.0, Z), Vector3(x - 62.0, GROUND, Z)], 9.0, {"bend": 22.0, "tint": tint})
			wt.collar(Vector3(x - 62.0, GROUND - 3.0, Z), 9.0, Vector3.UP, Water.DARK, 6)
		else:
			wt.run([Vector3(x, GROUND - 76.0, Z), Vector3(x, MAIN_Y, Z)], 9.0, {"tint": tint})
			k.put(Kit.S.BALL, Vector3(x, MAIN_Y, Z), Vector3(12.0, 12.0, 12.0), Kit.M.PAINT, {"tint": tint, "wear": 0.5})
			wt.disc(Vector3(x, MAIN_Y, Z + 11.0), 15.0, 2.0, Kit.M.PAINT, {"tint": tint * 1.2, "wear": 0.6})
			wt.collar(Vector3(x, MAIN_Y + 22.0, Z), 9.0, Vector3.UP, tint, 6)
		wt.collar(Vector3(x, 470.0, Z), 9.0, Vector3.UP, tint, 6)
		k.uncard()

# ── 4. 방류지 ────────────────────────────────────────────────

const SLUICE_X: float = 5722.0
const SLUICE_AT := Vector3(5660.0, 176.0, QUAY + 74.0)

func _outfall() -> void:
	var c: Dictionary = _conc(0.70, 150.0, 0.0, 0.9, 91)
	const GATE: float = 230.0
	wt.water(W3.y, RIGHT, SEA, QUAY - 40.0, DECK, {"flow": 0.7, "deep": 40.0})
	k.card(DECK)
	p.railing(W3.y + 2.0, RIGHT - 2.0, GROUND, DECK + 3.0, 37.0, 57.0, Parts.STEEL * 0.7, 1.6)
	k.uncard()
	for e in [[W3.y, SLUICE_X - GATE * 0.5 - 26.0], [SLUICE_X + GATE * 0.5 + 26.0, RIGHT]]:      # 강을 막은 둑
		_slab(Vector3(float(e[0]), 520.0, QUAY - 46.0), Vector3(float(e[1]), SEA + 1.0, QUAY), c, {"sides": "t"})
	wt.sluice(SLUICE_X, SEA + 8.0, QUAY, GATE, GATE, {"open": 0.42, "water": SEA - 6.0})
	# 거대한 펌프의 토출관이 벽에서 나와 방류지로 떨어진다
	k.card(HIGH_Z + HIGH_R * 0.6)
	wt.main_pipe([Vector3(W3.y, HIGH_Y, HIGH_Z), Vector3(5410.0, HIGH_Y, HIGH_Z), Vector3(5410.0, SEA + 1.0, HIGH_Z)], HIGH_R, GROUND, {"bend": 84.0, "saddle": false, "joint": 210.0, "tint": TEAL * 1.1})
	wt.collar(Vector3(W3.y + 2.0, HIGH_Y, HIGH_Z), HIGH_R, Vector3.RIGHT, Water.DARK, 12)
	k.uncard()
	k.card(QUAY + 14.0)
	for e in [[5466.0, 150.0], [5902.0, 90.0]]:      # 둑에 박힌 낮은 등. 물에 비친다
		wt.bulkhead(Vector3(float(e[0]), 566.0, QUAY), 8.0, float(e[1]), 22.0, {"group": G.SLUICE, "shine": 3.0})
	st.wall_lamp(Vector3(5642.0, 200.0, QUAY + 16.0), 58.0, {"power": 2600.0, "yaw": 18.0, "feed": 0.0, "group": G.SLUICE, "shine": 9.0})
	k.uncard()
	var e: Vector3 = decks[11]
	wt.stand(e.x, e.y, e.z, GROUND, STAND, 6.4, {"rail": 33.0})

func _exit() -> void:
	const HEAD: float = 196.0
	const FAR_X: float = WIDE + 560.0
	const Z: float = -16.0
	var x: float = 6060.0
	var c: Dictionary = _conc(0.84, 98.0, 124.0, 0.7, 95)
	var rear: int = _slab(Vector3(RIGHT, HEAD, QUAY - 40.0), Vector3(FAR_X, SEA + 2.0, DECK), c, {"sides": "l"})
	k.mass(Vector3(RIGHT, HEAD, DECK), Vector3(FAR_X, GROUND, Z), {"sides": "l", "hollow": true, "with": rear})
	k.block(Vector3(RIGHT, HEAD, DECK), Vector3(x - 34.0, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(x + 34.0, HEAD, DECK), Vector3(FAR_X, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(x - 34.0, HEAD, DECK), Vector3(x + 34.0, GROUND - 162.0, Z), Kit.M.CONCRETE, c)
	k.close()
	_slab(Vector3(RIGHT, HEAD - 14.0, QUAY - 46.0), Vector3(FAR_X, HEAD, Z + 7.0), _conc(0.6, 0.0, 0.0, 0.8, 96), {"sides": "t"})
	_slab(Vector3(RIGHT - 7.0, HEAD - 14.0, QUAY - 46.0), Vector3(RIGHT, HEAD, Z + 7.0), _conc(0.6, 0.0, 0.0, 0.8, 96), {"sides": "ltb"})      # 벽 밖으로 나온 처마
	k.letters("n2", Vector3(5988.0, 318.0, Z), 58.0, Kit.F.WALL, PAINT_W, 0.70)

# ── 바닥 밑 ──────────────────────────────────────────────────

# 바닥 밑은 펌프가 물을 빨아올리는 물웅덩이다. 기둥과 흡입관이 물에 잠겨 있고, 거대한 펌프 앞에서 내려온 토출관이 여기를 지난다.
func _well() -> void:
	const BACK: float = -430.0
	const ROOF: float = GROUND + 66.0
	const MURK: Color = Color(0.060, 0.058, 0.046)
	k.zone = "low"
	var c: Dictionary = _conc(0.62, 0.0, 0.0, 0.9, 98)
	k.zone = "well"
	wt.water(LEFT, WIDE + 260.0, WELL, BACK, 72.0, {"flow": 0.5, "deep": 330.0, "gloss": 0.32, "tint": MURK})      # 앞 끝은 화면의 아래 끝보다 앞으로 나온다
	k.zone = "low"
	_slab(Vector3(LEFT, GROUND + 16.0, BACK - 30.0), Vector3(WIDE + 400.0, WELL, BACK), c, {"sides": ""})      # 위 끝은 바닥 뒤에 숨는다. 낮으면 저수조의 등이 물에 비친다
	_slab(Vector3(LEFT - 200.0, ROOF - 6.0, BACK - 30.0), Vector3(LEFT, WELL, 3.0), c, {"sides": "r"})
	# 기둥의 자리와 거기 단 등의 세기. 꺼진 데가 많고 켜진 것도 밝기가 다르다
	for e in [[190.0, 44.0], [760.0, 0.0], [1090.0, 70.0], [1560.0, 18.0], [1950.0, 0.0], [2560.0, 58.0], [2890.0, 0.0], [3300.0, 26.0], [3960.0, 74.0], [4420.0, 0.0], [4710.0, 40.0], [5250.0, 0.0], [5610.0, 66.0], [6080.0, 16.0]]:
		var x: float = float(e[0])
		p.pillar(Vector3(x - 24.0, ROOF - 6.0, -84.0), Vector3(x + 24.0, WELL, -34.0), 6.0, Parts.CONC * 0.62, {"b": Vector4(0.0, 0.0, 0.9, 0.9), "takes": true})
		k.mark(Kit.K.MOSS, Vector3(x, WELL - 12.0, -34.0), Vector2(24.0, 16.0), Kit.F.WALL, Water.MOSSY, 0.9, Vector4(1.0, 0.7, 0.0, 0.0))
		if float(e[1]) > 0.0:
			k.card(-34.0)
			wt.bulkhead(Vector3(x, 690.0 + 8.0 * fposmod(x * 0.013, 1.0), -33.0), 7.0, float(e[1]), 26.0, {"group": G.LOW, "shine": 3.0})
			k.uncard()
	k.card(BACK)
	for e in [[520.0, 420.0], [2230.0, 640.0], [3620.0, 460.0], [5000.0, 600.0], [5880.0, 380.0]]:      # 뒷벽의 등
		wt.bulkhead(Vector3(float(e[0]), 694.0, BACK), 9.0, float(e[1]), 24.0, {"group": G.LOW, "shine": 3.0})
	k.uncard()
	for i in int(ceilf((WIDE + 920.0) / 293.4)) + 1:      # 고인 빛
		k.rect_light(Vector3(-460.0 + 293.4 * float(i), 690.0, 64.0), Vector3(146.7, 0.0, 0.0), Vector3(0.0, 9.4, 3.5), Vector3(0.0, 0.22, -0.97), Color(0.94, 0.97, 1.0), 1.5, 60.0, 80.0, G.UNDER)
	# 펌프의 흡입관과, 바닥 밑을 지나는 토출관
	k.card(PIPE)
	for x in PUMPS:
		var at: float = float(x) - 91.0 * 0.95
		wt.post(at, ROOF - 6.0, WELL, MAIN_Z, 16.0, TEAL * 0.9)
		wt.collar(Vector3(at, 706.0, MAIN_Z), 16.0, Vector3.UP, TEAL * 0.8, 8)
	wt.main_pipe([Vector3(DIVE.x, ROOF - 6.0, MAIN_Z), Vector3(DIVE.x, 738.0, MAIN_Z), Vector3(DIVE.y, 738.0, MAIN_Z), Vector3(DIVE.y, ROOF - 6.0, MAIN_Z)], MAIN_R, 738.0, {"tint": TEAL, "saddle": false, "joint": 190.0})
	wt.post(5346.0, ROOF - 6.0, WELL, MAIN_Z, MAIN_R, TEAL)
	k.uncard()
	k.zone = "near"

# ── 얼룩 ─────────────────────────────────────────────────────

# 물이 닿는 데는 물때와 이끼가, 쇠가 박힌 데 밑에는 녹물이, 기계 앞에는 기름이 있다. 같은 얼룩이 되풀이되지 않게 자리와 크기를 하나씩 적는다.
func _marks() -> void:
	const RUSTY: Color = Color(0.085, 0.052, 0.030)
	const DIRT: Color = Color(0.050, 0.046, 0.040)
	for e in [[277.0, 41.0, WALL + 40.0], [677.0, 22.0, WALL + 40.0], [925.0, 35.0, WALL + 40.0], [5420.0, 140.0, QUAY], [5915.0, 34.0, QUAY]]:      # 물이 차오르내린 자국
		k.mark(Kit.K.TIDE, Vector3(float(e[0]), SEA - 15.0, float(e[2])), Vector2(float(e[1]), 17.0), Kit.F.WALL, Color(0.20, 0.185, 0.145), 0.7)
		k.mark(Kit.K.MOSS, Vector3(float(e[0]), SEA - 9.0, float(e[2])), Vector2(float(e[1]), 14.0), Kit.F.WALL, Water.MOSSY, 0.9, Vector4(1.0, 0.7, 0.0, 0.0))
	for e in [[277.0, 236.0, WALL + 40.0, 9.0, 96.0], [677.0, 204.0, WALL + 40.0, 8.0, 64.0], [1120.0, 392.0, WALL, 7.0, 60.0], [1668.0, 146.0, WALL + 14.0, 16.0, 28.0], [2232.0, 142.0, WALL + 14.0, 9.0, 24.0], [2716.0, 172.0, WALL, 20.0, 84.0], [2980.0, 150.0, WALL, 12.0, 66.0], [5976.0, 252.0, -16.0, 8.0, 56.0], [6148.0, 296.0, -16.0, 12.0, 98.0]]:      # 녹물
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), float(e[2])), Vector2(float(e[3]), float(e[4])), Kit.F.WALL, RUSTY, 0.66, Vector4(4.0, 0.2, 0.0, 0.0))
	for e in [[1048.0, 556.0, 34.0, 44.0, 0.7], [2938.0, 548.0, 62.0, 52.0, 0.8]]:      # 벽 아래의 젖은 자국
		k.mark(Kit.K.DAMP, Vector3(float(e[0]), float(e[1]), WALL + 2.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.060, 0.052, 0.042), float(e[4]))
	k.mark(Kit.K.CRACK, Vector3(1424.0, 318.0, WALL), Vector2(66.0, 40.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 1.1)
	k.mark(Kit.K.CRACK, Vector3(2866.0, 206.0, WALL), Vector2(74.0, 34.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 0.3)
	k.mark(Kit.K.PATCH, Vector3(1090.0, 172.0, WALL), Vector2(30.0, 21.0), Kit.F.WALL, Color(0.250, 0.246, 0.236), 0.6)
	k.mark(Kit.K.PATCH, Vector3(2508.0, 352.0, WALL), Vector2(24.0, 32.0), Kit.F.WALL, Color(0.230, 0.226, 0.214), 0.6)
	k.mark(Kit.K.BLEACH, Vector3(1318.0, 124.0, WALL), Vector2(58.0, 36.0), Kit.F.WALL, Color(0.40, 0.39, 0.37), 0.45, Vector4(6.0, 0.0, 0.0, 0.0))
	for e in [[1352.0, -46.0, 60.0, 20.0], [2086.0, -52.0, 44.0, 17.0], [2486.0, -286.0, 52.0, 22.0], [3700.0, -560.0, 96.0, 60.0], [4252.0, -168.0, 58.0, 18.0], [4560.0, -160.0, 84.0, 20.0]]:      # 기계 앞의 기름
		k.mark(Kit.K.OIL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.020, 0.020, 0.021), 0.78)
	for e in [[430.0, -78.0, 116.0, 30.0], [742.0, -96.0, 70.0, 22.0], [5470.0, -92.0, 96.0, 26.0], [5836.0, -84.0, 70.0, 24.0]]:      # 물이 튀어 젖은 바닥
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.020, 0.022, 0.024), 0.9)
	for x in [3470.0, 3990.0, 4960.0]:      # 큰 펌프실 바닥의 길을 알리는 칠. 안쪽으로 멀어진다
		k.mark(Kit.K.STRIPE, Vector3(float(x), GROUND, -720.0), Vector2(3.0, 560.0), Kit.F.TOP, Color(0.36, 0.33, 0.24), 0.55)
	k.mark(Kit.K.CRACK, Vector3(3560.0, GROUND, -230.0), Vector2(84.0, 30.0), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, 0.4)
	k.mark(Kit.K.CRACK, Vector3(4880.0, GROUND, -260.0), Vector2(70.0, 26.0), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, 0.9)
	for e in [[5984.0, 34.0], [6170.0, 76.0]]:
		k.mark(Kit.K.SPLASH, Vector3(float(e[0]), GROUND - 13.0, -16.0), Vector2(float(e[1]), 13.0), Kit.F.WALL, DIRT, 0.6)

# ── 빛 ──────────────────────────────────────────────────────

func _lights() -> void:
	# 취수구의 투광등. 레일에 매달려 걸름망을 비춘다
	p.flood(Vector3(RACK_AT.x, RACK_AT.y, RAKE.z + 6.0), RACK_TO, Vector2(34.0, 24.0), 1500.0, 16.0, 34.0, G.RACK, Water.AMBER, Parts.STEEL, Vector3(RACK_AT.x, 112.0, RAKE.z + 6.0))
	# 레버 자리의 작업등
	k.card(DECK)
	dr.shade_lamp(Vector3(3036.0, 196.0, -150.0), 15.0, 420.0, 196.0 - CEIL2, {"group": G.LEVER, "rope": true})
	k.uncard()
	# 거대한 펌프를 비추는 투광등. 천장에서 내려온 가로대에 매달려 있다
	p.flood(GIANT_AT, GIANT_TO, Vector2(42.0, 30.0), 1150.0, 14.0, 30.0, G.GIANT, Water.AMBER, Parts.STEEL, Vector3(GIANT_AT.x, 40.0, GIANT_AT.z))
	k.card(GIANT_AT.z)
	p.beam(Vector3(4080.0, 36.0, GIANT_AT.z - 6.0), Vector3(4300.0, 36.0, GIANT_AT.z - 6.0), 6.0, 7.0, Parts.STEEL * 0.8, 0.5, 90.0)
	for x in [4096.0, 4284.0]:
		p.rope(Vector3(float(x), CEIL3, GIANT_AT.z - 6.0), Vector3(float(x), 30.0, GIANT_AT.z - 6.0), 1.2)
	k.uncard()
	k.rect_light(Vector3(6060.0, 456.0, -76.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, 1.0, 0.18), Color(1.0, 0.66, 0.30), 30.0, 70.0, 89.0, G.DOOR)
	# 달은 하늘의 달이 있는 뒤쪽에서 비춘다. 지붕이 있는 두 펌프실에는 들지 않는다
	s.moonlight(Vector3(420.0, 500.0, -120.0), Vector3(-0.16, -0.72, -0.68), 0.26, G.MOON)
	s.moonlight(Vector3(5640.0, 500.0, -120.0), Vector3(-0.26, -0.72, -0.64), 0.26, G.MOON)
	wt.skylight(LEFT, 700.0, 400.0, 0.17, {"group": G.MOON})
	wt.skylight(5560.0, WIDE, 400.0, 0.17, {"group": G.MOON})
	wt.fill(LEFT - 200.0, W1.x, 60.0, 0.16, {"group": G.FILL})
	wt.fill(W1.x, W2.x, CEIL2 + 40.0, 0.30, {"group": G.FILL})
	wt.fill(W2.x, W3.x, 60.0, 0.42, {"group": G.FILL})
	wt.fill(W3.x, WIDE + 300.0, 60.0, 0.18, {"group": G.FILL})
