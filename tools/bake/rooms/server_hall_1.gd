extends RefCounted

# 서버 홀 본실(3막). 유리벽을 따라 오른쪽으로 길게 뻗은 복도다. 유리 너머에는 랙을 네 층으로 쌓은 통로가 화면 안쪽으로 곧게 들어가 있고, 불이 켜진 통로는 화면마다 하나 남짓이다.
# 천장의 케이블 간선은 벽을 타고 오른 가닥과 천장에서 내려온 가닥을 받아 오른쪽으로 갈수록 굵어지다가, 나가는 문 위의 벽으로 들어간다.
#
# 이 방의 빛은 뒤에서 온다. 통로 안의 등이 랙 사이로 새어 유리를 지나 복도 바닥에 부채꼴로 눕는다. 랙 묶음과 창살과 발판은 그 앞의 검은 윤곽이다.
#     python tools/bake/bake.py shoot server_hall_1 --res 0.5 --spp 0.15
#     python tools/bake/bake.py view server_hall_1 <그림.jpg> --cam "760,440;1690,440;2880,440;4160,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const DataParts: GDScript = preload("res://tools/bake/parts/Data.gd")

const ROOM: String = "server_hall_1"
const LEFT: float = -320.0          # 짓는 양 끝
const RIGHT: float = 5120.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const SIDE: float = -8.0            # 왼쪽 벽의 안쪽 면
const BACK: float = -170.0          # 유리벽의 앞면
const CEIL: float = 96.0            # 천장의 아랫면
const FRONT: float = -350.0         # 랙 묶음의 앞 끝
const TIERS: int = 4
const TOP: float = 206.0            # 유리의 위 끝과 아래 끝
const LOW: float = 566.0
const LINE: float = 112.0           # 케이블 간선 맨 윗줄의 윗면
const END: float = 4636.0           # 간선이 벽으로 들어가는 자리
const DOOR := Rect2(1046.0, 508.0, 70.0, 92.0)

# 유리벽의 칸: [네모, 세로 틀의 x 들]
const WALLS: Array = [
	[Rect2(330.0, TOP, 680.0, LOW - TOP), [510.0, 870.0]],
	[Rect2(1240.0, TOP, 560.0, LOW - TOP), [1480.0]],
	[Rect2(1960.0, TOP, 800.0, LOW - TOP), [2210.0, 2520.0]],
	[Rect2(3080.0, TOP, 740.0, LOW - TOP), [3360.0, 3630.0]],
	[Rect2(3960.0, TOP, 470.0, LOW - TOP), [4150.0]],
]
# 불이 켜진 통로: [왼쪽, 오른쪽, 끝의 z, 복도로 떨어지는 빛의 세기, 등들]
const AISLES: Array = [
	[685.0, 835.0, -1500.0, 1.0, [[-560.0, 22.0], [-900.0, 14.3], [-1240.0, 13.2]]],
	[1625.0, 1755.0, -1290.0, 0.85, [[-560.0, 18.7], [-960.0, 14.3]]],
	[2590.0, 2730.0, -1640.0, 1.1, [[-560.0, 22.0], [-860.0, 13.2], [-1300.0, 14.3]]],
	[3170.0, 3310.0, -1180.0, 0.7, [[-600.0, 18.7], [-940.0, 11.0]]],
	[4225.0, 4375.0, -1560.0, 1.2, [[-560.0, 24.2], [-900.0, 15.4], [-1260.0, 15.4]]],
]
# 끝에서만 빛이 비치는 통로
const DIM: Array = [[2030.0, 2140.0, -1400.0], [3690.0, 3800.0, -1300.0]]

# 빛 묶음(비트)
enum G { AISLE = 1, FAN = 2, FILL = 8, DOOR = 16, LOW = 32, HALL = 64, LAMP = 128, READ = 256 }

var k: RefCounted = null
var p: RefCounted = null
var w: RefCounted = null
var map: Dictionary = MapData.room("route_server_hall", 1)
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.LOW, "fog_lights": 0,
		"fog": 0.00040, "fog_g": 0.42, "amb": Vector4(0.0030, 0.0036, 0.0054, 0.026),
		"fog_tint": Vector4(0.74, 0.84, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 1.0, "spp": 72, "far": 9000.0, "together": 0.006, "lights": G.AISLE | G.FAN | G.HALL | G.FILL},
		"lane": {"scale": 1.1, "spp": 72, "far": 9000.0, "lights": G.AISLE | G.HALL | G.FILL},
		"near": {"scale": 1.4, "spp": 72},
		"lit": {"scale": 1.6, "spp": 72},
		"low": {"scale": 1.0, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}

# 통로마다 안개에 번진 빛 한 장씩. 먼 그림은 가라앉아 그려지지만 더해지는 빛은 그대로라, 이것이 역광을 만든다
func beams() -> Array:
	var out: Array = []
	for i in AISLES.size():
		var e: Array = AISLES[i]
		var c: float = (float(e[0]) + float(e[1])) * 0.5
		out.append({"name": "aisle_%d" % i, "from": Vector3(c, 300.0, float(e[2]) + 10.0), "to": Vector3(c, 470.0, FRONT + 40.0), "wide": 22.0, "fog_lights": G.AISLE, "fog": 0.0200,
			"behind": -6000.0, "stop": float(e[2]), "near": FRONT - 20.0, "soft": [40.0, 40.0, 40.0], "order": [[-640.0, 1.0]]})      # 두 깊이에 나누면 겹쳐 칠하는 넓이가 화면의 0.6배 늘고 모습은 거의 같다
		# 유리를 지나 복도 바닥으로 눕는 빛
		out.append({"name": "fan_%d" % i, "from": Vector3(c, 224.0, FRONT - 130.0), "to": Vector3(c, 600.0, -96.0), "wide": 24.0, "fog_lights": G.FAN, "fog": 0.0026,
			"behind": BACK, "stop": BACK - 40.0, "near": EDGE, "soft": [30.0, 30.0, 40.0], "order": [[-124.0, 1.0]]})
	return out

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	w = DataParts.new(kit)
	D = w.decks(map)
	k.zone = "near"
	_shell()
	_hall()
	_trunk()
	_piers()
	_decks()
	_exit()
	_lights()

# ── 복도의 껍데기 ────────────────────────────────────────────

func _shell() -> void:
	floor_ = w.data_floor(LEFT, RIGHT, GROUND, BACK, EDGE, [[LEFT, RIGHT, 34.0, EDGE - 14.0, 5, 9], [1500.0, RIGHT, 53.0, EDGE - 34.0, 3, 10]])
	w.bed(LEFT, RIGHT, GROUND + 58.0, GROUND + 290.0, -90.0, EDGE)
	var gaps: Array = []
	for e in WALLS:
		gaps.append(e[0])
	var wall: int = w.panels([LEFT, 36.0, 214.0, 330.0, 1010.0, 1160.0, 1240.0, 1800.0, 1960.0, 2760.0, 2866.0, 3080.0, 3820.0, 3960.0, 4430.0, 4618.0, RIGHT], CEIL - 34.0, GROUND + 8.0, BACK, gaps,
		{"tint": DataParts.SHELL * 0.92, "foot": 12.0, "b": Vector4(0.10, 0.70, 0.0, 0.0)})
	for e in WALLS:
		w.glazing(wall, e[0], BACK, e[1], [322.0], {"wide": 4.2, "tall": 6.5})
	# 왼쪽 벽과 들어온 문
	var skin_: Dictionary = {"tint": DataParts.SHELL * 0.8, "r": 0.0, "takes": true, "b": Vector4(0.0, 0.6, 0.0, 0.0)}
	k.solid(Vector3(LEFT, CEIL - 4.0, BACK), Vector3(SIDE, GROUND, -20.0), Kit.M.PLAIN, skin_, {"sides": "r"})
	k.solid(Vector3(SIDE, GROUND - 94.0, -136.0), Vector3(SIDE + 4.0, GROUND, -76.0), Kit.M.PAINT, {"tint": DataParts.CAB * 1.3, "wear": 0.1, "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(SIDE + 4.0, GROUND - 88.0, -130.0), Vector3(SIDE + 6.0, GROUND - 2.0, -82.0), Kit.M.PAINT, {"tint": DataParts.CAB * 2.6, "wear": 0.1, "r": 0.4}, {"sides": "r"})
	w.ceiling(LEFT, RIGHT, CEIL, BACK, EDGE)

# ── 유리 너머의 통로 ─────────────────────────────────────────

func _hall() -> void:
	k.zone = "mid"
	var x: float = 180.0
	var holes: Array = []
	for e in AISLES:
		holes.append([e[0], e[1]])
	for e in DIM:
		holes.append([e[0], e[1]])
	holes.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for h in holes + [[4640.0, 4640.0]]:
		w.pod(x, float(h[0]), GROUND, TIERS, FRONT)
		x = float(h[1])
	for e in AISLES:
		w.canyon(float(e[0]), float(e[1]), GROUND, TIERS, FRONT, float(e[2]), e[4], G.AISLE)
		var c: float = (float(e[0]) + float(e[1])) * 0.5      # 통로 어귀의 등. 랙 묶음의 모서리가 빛의 양옆을 자르고, 유리의 살이 바닥에 그림자를 놓는다
		k.rect_light(Vector3(c, 224.0, FRONT - 130.0), Vector3(22.0, 0.0, 0.0), Vector3(0.0, 0.0, 8.0), Vector3(0.0, 0.676, 0.737).normalized(), DataParts.ICE, 1050.0 * float(e[3]), 12.0, 27.0, G.FAN)
	for e in DIM:
		w.canyon(float(e[0]), float(e[1]), GROUND, TIERS, FRONT, float(e[2]), [], G.AISLE, {"end": [2.6, 5.0]})
	# 유리와 랙 사이를 가로지르는 바닥과 그 위의 케이블 선반
	k.solid(Vector3(180.0, GROUND, FRONT - 2.0), Vector3(4640.0, GROUND + 8.0, BACK - 40.0), Kit.M.TILE, {"tint": Color(0.150, 0.170, 0.216), "b": Vector4(38.0, 38.0, 0.25, -0.5), "r": 0.0, "takes": true, "seed": 72}, {"sides": "t", "look": "floor"})
	# 홀의 먼 벽. 랙의 머리 위로만 보인다
	k.block(Vector3(-600.0, -260.0, -1860.0), Vector3(5400.0, GROUND, -1840.0), Kit.M.PLAIN, {"tint": DataParts.SHELL * 1.1, "r": 0.0, "takes": false, "b": Vector4(0.0, 0.5, 0.0, 0.0)})
	k.rect_light(Vector3(2400.0, 210.0, -1700.0), Vector3(2300.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, -0.45, -0.9).normalized(), DataParts.ICE, 1.8, 60.0, 88.0, G.HALL)
	k.rect_light(Vector3(2400.0, 128.0, BACK - 62.0), Vector3(2200.0, 0.0, 0.0), Vector3(0.0, 0.0, 18.0), Vector3(0.0, 0.66, -0.75).normalized(), DataParts.ICE, 2.2, 62.0, 88.0, G.HALL)
	k.zone = "near"

# ── 케이블 간선 ─────────────────────────────────────────────

func _trunk() -> void:
	var a: Array = [[0.0, "s", 3.0]]      # 벽 쪽의 두 줄. 벽을 타고 오른 가닥이 들어온다
	var b: Array = [[0.0, "s", 2.6]]
	for e in [[1196.0, 4], [1846.0, 5], [2800.0, 6], [3890.0, 6], [4486.0, 6]]:
		for i in int(e[1]):
			var x: float = float(e[0]) + 6.6 * (float(i) - float(int(e[1]) - 1) * 0.5)
			(a if i % 2 == 0 else b).append([x, "w", [2.8, 2.2, 3.1, 2.5, 2.9, 2.3][i], GROUND])
		w.climb(float(e[0]), 6.6 * float(e[1]) * 0.5 + 3.0, LINE + 40.0, GROUND, -148.0)
	var c: Array = [[0.0, "s", 3.6], [0.0, "s", 2.7], [0.0, "s", 3.2], [590.0, "c", 3.0], [1336.0, "c", 3.4], [2196.0, "c", 2.8], [2226.0, "c", 3.6], [3142.0, "c", 3.0], [4012.0, "c", 3.4], [4030.0, "c", 2.8]]
	var d: Array = [[0.0, "s", 3.0], [0.0, "s", 3.6], [940.0, "c", 3.3], [1546.0, "c", 2.8], [2420.0, "c", 3.4], [3164.0, "c", 3.2], [3420.0, "c", 3.6], [4056.0, "c", 3.0], [4390.0, "c", 3.4]]
	w.trunk_line(LEFT, END, LINE, CEIL, [[-150.0, a], [-138.0, b], [-114.0, c], [-94.0, d]],
		[150.0, 430.0, 652.0, 1010.0, 1290.0, 1580.0, 1730.0, 2070.0, 2330.0, 2690.0, 2960.0, 3340.0, 3580.0, 3800.0, 4130.0, 4350.0, 4570.0])
	k.solid(Vector3(4604.0, CEIL + 2.0, -164.0), Vector3(4617.0, 212.0, -76.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.4), {"sides": "lb"})      # 간선이 벽으로 들어가는 자리의 틀

# ── 창과 창 사이의 벽 ────────────────────────────────────────

func _piers() -> void:
	k.letters("name", Vector3(140.0, 250.0, BACK), 34.0, Kit.F.WALL, DataParts.SIGN, 1.0)
	k.letters("core_way", Vector3(140.0, 293.0, BACK), 24.0, Kit.F.WALL, DataParts.SIGN * 0.9, 1.0)
	w.sign_lamp(140.0, 220.0, 72.0, BACK, 7.0, G.LAMP)
	w.steel_door(DOOR.position.x, DOOR.end.x, DOOR.position.y, DOOR.end.y, BACK)
	w.wall_screen(Vector3(1916.0, 418.0, BACK), 22.0, 15.0, 0.9, G.READ)      # 숨은 레버 옆의 단말
	k.letters("zone", Vector3(2898.0, 262.0, BACK), 40.0, Kit.F.WALL, DataParts.SIGN, 1.0)      # 벽을 타는 가닥과 매단 발판 사이의 빈 벽
	w.counter(2856.0, 3040.0, 566.0, GROUND, -96.0, -142.0, [2940.0])      # 관리대. 두 화면 가운데 하나만 살아 있다
	w.reader(Vector3(2900.0, 566.0, -128.0), 0.9, G.READ)
	w.reader(Vector3(2984.0, 566.0, -128.0), 0.0, G.READ)
	w.stool(2922.0, GROUND, -74.0)
	k.letters("core", Vector3(4716.0, 292.0, -16.0), 42.0, Kit.F.WALL, DataParts.SIGN * 0.8, 1.0)

# ── 발판과 나가는 문 ─────────────────────────────────────────

func _decks() -> void:
	# 매단 발판: [봉의 x 들(왼쪽 끝에서 잰 것), 간선에서 가닥이 내려오는 자리와 들어가는 쪽]
	var how: Array = [[[26.0, 190.0], [24.0, 1.0]], [[22.0, 172.0], []], [[30.0, 188.0], [160.0, -1.0]], [[28.0, 170.0], []], [[24.0, 186.0], [30.0, 1.0]], [[26.0, 176.0], []], [[34.0, 194.0], []], [[24.0, 184.0], [28.0, 1.0]]]
	var i: int = 0
	for e in D:
		if e.z > 500.0:
			w.trolley(e.x, e.y, e.z, GROUND)
			continue
		var h: Array = how[i]
		var at: Array = []
		for q in h[0]:
			at.append(e.x + float(q))
		w.tray_deck(e.x, e.y, e.z, CEIL, at, [] if (h[1] as Array).is_empty() else [e.x + float(h[1][0]), h[1][1], LINE + 12.0])
		i += 1

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = floor_
	dev.mount(map, ROOM, BACK, Kit.M.PLAIN, {"tint": DataParts.SHELL * 0.8, "b": Vector4(0.0, 0.6, 0.0, 0.0), "r": 1.0, "takes": true})
	placed = dev.place(map, ROOM)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	w.recessed(Vector3(120.0, CEIL, -66.0), 50.0, 5.0, G.LAMP)
	w.recessed(Vector3(1090.0, CEIL, -66.0), 44.0, 6.0, G.LAMP)
	w.recessed(Vector3(1846.0, CEIL, -66.0), 40.0, 0.0, G.LAMP)
	w.recessed(Vector3(2950.0, CEIL, -66.0), 58.0, 6.0, G.LAMP)
	w.recessed(Vector3(3570.0, CEIL, -66.0), 46.0, 0.0, G.LAMP)
	w.recessed(Vector3(4520.0, CEIL, -66.0), 44.0, 4.0, G.LAMP)
	k.zone = "low"
	k.rect_light(Vector3(2400.0, 340.0, 760.0), Vector3(2900.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), DataParts.ICE, 0.20, 70.0, 89.0, G.LOW)
	k.zone = "near"
	w.fill(-200.0, 5000.0, 150.0, 0.35, {"group": G.FILL, "col": DataParts.ICE})
