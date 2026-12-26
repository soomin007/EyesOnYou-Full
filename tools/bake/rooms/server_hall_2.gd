extends RefCounted

# 코어 스위치룸(3막). 벽을 패치 패널이 채우고, 패널에서 나온 광섬유가 처지면서 모두 오른쪽의 둥근 인입구로 모인다. 인입구 너머는 핵심부로 이어지는 수직 덕트다.
# 발판은 랙의 기둥에서 뻗은 팔에 얹은 스위치 섀시의 윗면이다.
#
# 이 방의 빛은 둘이다. 패널에는 켜진 포트가 몇 무리만 작게 남아 있고, 주된 빛은 인입구의 둥근 구멍에서 나와 모여드는 가닥을 훑고 바닥에 둥글게 눕는다. 왼쪽으로 갈수록 어둡다.
# 켜진 포트는 요원이 걷는 높이에는 두지 않는다. 전파 방해 장치가 보라색으로 번지므로 보라도 쓰지 않는다.
#     python tools/bake/bake.py shoot server_hall_2 --res 0.5 --spp 0.3
#     python tools/bake/bake.py view server_hall_2 <그림.jpg> --cam "640,440;1160,440;1640,440;1960,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const DataParts: GDScript = preload("res://tools/bake/parts/Data.gd")

const ROOM: String = "server_hall_2"
const LEFT: float = -320.0          # 짓는 양 끝
const RIGHT: float = 2920.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const SIDE: float = -8.0            # 왼쪽 벽의 안쪽 면
const BACK: float = -190.0          # 뒷벽의 앞면
const CEIL: float = 96.0            # 천장의 아랫면
const RACKS: float = -148.0         # 패치 패널의 앞면
const HEAD: float = 120.0           # 랙의 꼭대기
const LOW: float = 428.0            # 패널이 끝나고 문짝이 시작하는 높이
const PORT := Vector2(2230.0, 300.0)      # 둥근 인입구의 가운데
const ROUND: float = 90.0           # 그 반지름
const NECK := Vector2(2100.0, 300.0)      # 가닥이 다발로 묶이는 자리
const TURN: float = 2212.0          # 다발이 구멍 속으로 꺾이는 자리의 x

# 패치 패널 랙: [왼쪽, 오른쪽, 켜진 포트의 무리들]
const FRAMES: Array = [
	[170.0, 334.0, [[1, 0.2, 7], [4, 0.6, 4]]],
	[348.0, 606.0, [[3, 0.5, 9]]],
	[620.0, 786.0, [[0, 0.3, 5]]],
	[800.0, 1046.0, [[5, 0.15, 8], [1, 0.7, 5]]],
	[1060.0, 1266.0, []],
	[1280.0, 1440.0, [[2, 0.4, 6]]],
	[1454.0, 1722.0, [[4, 0.75, 7]]],
	[1736.0, 1898.0, []],
	[1912.0, 2040.0, [[0, 0.2, 4]]],
]

# 빛 묶음(비트)
enum G { PORT = 1, POOL = 2, FILL = 8, DOOR = 16, LOW = 32, DUCT = 64, LAMP = 128 }

var k: RefCounted = null
var p: RefCounted = null
var w: RefCounted = null
var map: Dictionary = MapData.room("route_server_hall", 2)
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
		"mid": {"scale": 1.3, "spp": 72, "far": 9000.0, "lights": G.DUCT | G.FILL},
		"near": {"scale": 1.5, "spp": 72, "lights": 0xFFFF ^ (G.LOW | G.PORT)},
		"lit": {"scale": 1.7, "spp": 72},
		"neck": {"scale": 1.7, "spp": 80, "lights": 0xFFFF ^ (G.LOW | G.PORT | G.POOL)},
		"wire": {"scale": 1.7, "spp": 80, "lights": 0xFFFF ^ (G.LOW | G.DUCT | G.POOL)},
		"low": {"scale": 1.0, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}

func beams() -> Array:
	return [
		# 둥근 구멍을 지나 바닥으로 눕는 빛
		{"name": "port", "from": Vector3(PORT.x, 52.0, BACK - 140.0), "to": Vector3(PORT.x, 600.0, BACK + 170.0), "wide": 19.0, "fog_lights": G.POOL, "fog": 0.0032, "behind": BACK, "stop": BACK - 50.0, "near": EDGE, "soft": [40.0, 30.0, 40.0], "order": [[-150.0, 1.0]]},
	]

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
	_duct()
	_wires()
	_decks()
	_exit()
	_lights()

# ── 방의 껍데기 ─────────────────────────────────────────────

func _shell() -> void:
	floor_ = w.data_floor(LEFT, RIGHT, GROUND, BACK, EDGE, [[LEFT, RIGHT, 34.0, EDGE - 14.0, 7, 10], [500.0, RIGHT, 53.0, EDGE - 34.0, 3, 12]])
	w.bed(LEFT, RIGHT, GROUND + 58.0, GROUND + 290.0, -90.0, EDGE)
	var hole := Rect2(PORT.x - ROUND - 8.0, PORT.y - ROUND - 8.0, (ROUND + 8.0) * 2.0, (ROUND + 8.0) * 2.0)
	w.panels([LEFT, 36.0, 160.0, 620.0, 1060.0, 1454.0, 1912.0, 2060.0, 2396.0, RIGHT], CEIL - 34.0, GROUND + 8.0, BACK, [hole],
		{"tint": DataParts.SHELL * 0.94, "foot": 12.0, "b": Vector4(0.10, 0.70, 0.0, 0.0)})
	# 왼쪽 벽과 들어온 문
	var skin_: Dictionary = {"tint": DataParts.SHELL * 0.8, "r": 0.0, "takes": true, "b": Vector4(0.0, 0.6, 0.0, 0.0)}
	k.solid(Vector3(LEFT, CEIL - 4.0, BACK), Vector3(SIDE, GROUND, -20.0), Kit.M.PLAIN, skin_, {"sides": "r"})
	k.solid(Vector3(SIDE, GROUND - 94.0, -136.0), Vector3(SIDE + 4.0, GROUND, -76.0), Kit.M.PAINT, {"tint": DataParts.CAB * 1.3, "wear": 0.1, "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(SIDE + 4.0, GROUND - 88.0, -130.0), Vector3(SIDE + 6.0, GROUND - 2.0, -82.0), Kit.M.PAINT, {"tint": DataParts.CAB * 2.6, "wear": 0.1, "r": 0.4}, {"sides": "r"})
	w.ceiling(LEFT, RIGHT, CEIL, BACK, EDGE)
	k.letters("name", Vector3(77.0, 222.0, BACK), 25.0, Kit.F.WALL, DataParts.SIGN, 1.0)
	k.letters("lost", Vector3(77.0, 258.0, BACK), 21.0, Kit.F.WALL, DataParts.SIGN * 0.9, 1.0)
	w.sign_lamp(77.0, 196.0, 64.0, BACK, 8.0, G.LAMP)

# ── 인입구와 그 너머의 수직 덕트 ────────────────────────────────

func _duct() -> void:
	w.round_port(PORT, ROUND, ROUND + 8.0, BACK, DataParts.SHELL * 0.9)
	k.zone = "mid"
	k.block(Vector3(PORT.x - 420.0, -200.0, BACK - 420.0), Vector3(PORT.x + 420.0, GROUND + 100.0, BACK - 410.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.2))
	k.card(BACK - 228.0)      # 핵심부로 올라가는 굵은 관들. 왼쪽에서 받은 빛이 둥근 옆을 훑는다
	for e in [[-74.0, 9.0], [-50.0, 13.0], [-20.0, 15.0], [8.0, 8.0], [36.0, 17.0], [68.0, 11.0]]:
		k.bar(Kit.S.CYL, Vector3(PORT.x + float(e[0]), -160.0, BACK - 240.0), Vector3(PORT.x + float(e[0]), GROUND + 60.0, BACK - 240.0), float(e[1]), float(e[1]), Kit.M.PLAIN, {"tint": Color(0.27, 0.30, 0.37), "r": 1.0, "takes": false, "b": Vector4.ZERO})
	for y in [188.0, 356.0]:      # 관들을 묶은 띠
		k.block(Vector3(PORT.x - 100.0, float(y), BACK - 240.0), Vector3(PORT.x + 100.0, float(y) + 9.0, BACK - 220.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.6))
	k.uncard()
	k.rect_light(Vector3(PORT.x - 190.0, 300.0, BACK - 130.0), Vector3(18.0, 0.0, -24.0), Vector3(0.0, 170.0, 0.0), Vector3(0.86, 0.0, -0.51).normalized(), DataParts.ICE, 16.0, 56.0, 84.0, G.DUCT)
	k.zone = "near"

# ── 패치 패널과 광섬유 ────────────────────────────────────────

func _wires() -> void:
	var from: Array = []
	var d: RandomNumberGenerator = w.dice(Vector3(ROUND, HEAD, LOW))
	for e in FRAMES:
		var rows: Array = w.patch_frame(float(e[0]), float(e[1]), HEAD, GROUND, RACKS, LOW, e[2], 1.9, 0.9)
		var many: int = 2 if float(e[1]) - float(e[0]) < 230.0 else 3
		for i in many:
			from.append([lerpf(float(e[0]) + 24.0, float(e[1]) - 24.0, (float(i) + d.randf_range(0.1, 0.9)) / float(many)), rows[d.randi() % mini(7, rows.size())]])      # 위쪽 단에서만 나온다. 아래에서 나온 가닥은 발판에 선 요원의 뒤를 지난다
	k.zone = "wire"
	w.strands(from, NECK, 25.0, [-138.0, -122.0, -106.0])
	# 섀시에서 나온 가닥도 같은 데로 간다
	w.strands([[D[0].y - 24.0, D[0].z + 22.0], [D[1].y - 26.0, D[1].z + 18.0], [D[2].x + 60.0, D[2].z + 20.0]], NECK, 20.0, [-90.0], {"plug": false})
	# 가닥을 묶는 목. 다발은 구멍 속으로 꺾여 들어간 다음 수직 덕트를 타고 위로 올라간다
	k.zone = "neck"
	var was: int = k._p.size()
	for i in 9:
		var t: float = TAU * float(i) / 8.0
		var off := Vector2(12.0 * cos(t), 12.0 * sin(t)) if i < 8 else Vector2.ZERO      # 앞쪽 가닥일수록 더 바깥에서 굽는다
		w.run([Vector3(NECK.x - 8.0, NECK.y + off.y, -122.0 + off.x), Vector3(TURN + off.x, NECK.y + off.y, -122.0 + off.x), Vector3(TURN + off.x, NECK.y + off.y, BACK - 78.0 + off.y), Vector3(TURN + off.x, -160.0, BACK - 78.0 + off.y)],
			5.4, {"bend": 24.0, "mat": Kit.M.RUBBER, "tint": Color(0.215, 0.240, 0.300) * [0.7, 1.15, 0.8, 1.3, 0.75, 1.1, 0.9, 1.2, 0.7][i], "wear": 0.0, "b": Vector4.ZERO})
	w.settle(was)
	k.card(-104.0)
	for x in [NECK.x + 2.0, NECK.x + 60.0]:
		w.collar(Vector3(float(x), NECK.y, -122.0), 21.0, Vector3.RIGHT, DataParts.CAB * 2.2)
	k.uncard()
	k.zone = "near"
	for x in [NECK.x + 2.0, NECK.x + 60.0]:      # 목을 벽에 붙잡는 팔
		k.solid(Vector3(float(x) - 3.0, NECK.y + 28.0, BACK), Vector3(float(x) + 3.0, NECK.y + 36.0, -92.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.5), {"sides": "tl"})

# ── 발판과 나가는 문 ─────────────────────────────────────────

func _decks() -> void:
	w.chassis(D[0].x, D[0].y, D[0].z, RACKS, [624.0, 782.0])
	w.chassis(D[1].x, D[1].y, D[1].z, RACKS, [1284.0, 1432.0])
	w.chassis(D[2].x, D[2].y, D[2].z, RACKS, [1916.0, 2036.0])

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = floor_
	dev.mount(map, ROOM, BACK, Kit.M.PLAIN, {"tint": DataParts.SHELL * 0.8, "b": Vector4(0.0, 0.6, 0.0, 0.0), "r": 1.0, "takes": true})
	placed = dev.place(map, ROOM)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	# 구멍에서 왼쪽 앞으로 퍼지는 빛. 모여드는 가닥과 목과 끝의 발판을 훑는다
	k.rect_light(Vector3(PORT.x, PORT.y, BACK + 9.0), Vector3(ROUND * 0.74, 0.0, 0.0), Vector3(0.0, ROUND * 0.74, 0.0), Vector3(-0.72, 0.22, 0.66).normalized(), DataParts.ICE, 70.0, 58.0, 86.0, G.PORT)
	# 구멍을 지나 바닥에 둥글게 눕는 빛
	k.rect_light(Vector3(PORT.x, 52.0, BACK - 140.0), Vector3(20.0, 0.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(0.0, 0.87, 0.49).normalized(), DataParts.ICE, 1100.0, 16.0, 24.0, G.POOL)
	w.recessed(Vector3(86.0, CEIL, -100.0), 46.0, 5.0, G.LAMP)
	w.recessed(Vector3(900.0, CEIL, -84.0), 52.0, 15.0, G.LAMP)
	w.recessed(Vector3(1560.0, CEIL, -84.0), 46.0, 0.0, G.LAMP)
	w.recessed(Vector3(2356.0, CEIL, -100.0), 40.0, 0.0, G.LAMP)
	k.zone = "low"
	k.rect_light(Vector3(1300.0, 340.0, 760.0), Vector3(1800.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), DataParts.ICE, 0.20, 70.0, 89.0, G.LOW)
	k.zone = "near"
	w.fill(-200.0, 2900.0, 150.0, 0.45, {"group": G.FILL, "col": DataParts.ICE})
