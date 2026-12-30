extends RefCounted

# 화물 승강기의 첫 방(4막). 깊은 승강로 곁에 난 하역장이다.
# 왼쪽은 컨테이너를 쌓아 둔 마당, 가운데는 짐을 올리던 승강탑, 그 오른쪽이 2번 하역문이다.
# 2번 문을 지나면 짐 나누는 자리다. 벽 뒤의 분류실에서 나온 짐이 미끄럼대 셋을 타고 벨트에 내려앉아 승강대 쪽으로 흐른다. 그다음에 무게를 재는 판, 화물차가 꽁무니를 댄 하역문, 나가는 문이 온다.
# 벽이 두 군데 크게 트여 있고 그 너머가 승강로다. 여러 층짜리 회랑과 매달린 큰 승강대가 안개 속에 보인다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWarehouse._freight_yard)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.
# 빛은 모두 보이는 등에서 나온다. 승강탑 머리의 투광등 두 대가 주인공이고, 나머지는 자리를 알려 줄 만큼만 켠다.
# 무엇을 몇 장으로 나누어 굽는지는 Kit 이 정한다. 여기서는 물건을 짓고, 굵은 것은 mass 로, 기운 것은 fold 로 감싸기만 한다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Hoist: GDScript = preload("res://tools/bake/parts/Hoist.gd")
const Store: GDScript = preload("res://tools/bake/parts/Store.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")

const GROUND: float = 600.0
const BACK: float = -260.0        # 뒷벽의 앞면
const EDGE: float = 9.0           # 바닥 끝이 게임 면보다 나온 길이
const TOP: float = -360.0         # 짓는 가장 높은 곳
const PAINT_W: Color = Color(0.55, 0.54, 0.50)
const RAIL_Z: float = -22.0       # 이동 발판이 타는 레일의 깊이

# 빛 묶음(비트). 빛줄기를 등마다 따로 구우므로 투광등은 저마다 한 자리를 쓴다.
enum G { KEY = 1, SECOND = 2, YARD = 4, CAGE = 8, DOOR = 16, HALL = 32, LOW = 64, FILL = 128, TWIN = 256, PLAIN = 512, SKY = 1024, SIDE = 2048, WORK = 4096, BELT = 8192, DOCK = 16384, SCALE = 32768 }

# 투광등: [이름, 자리, 겨눈 자리, 크기, 밝기, 안쪽 각도, 바깥 각도, 빛 묶음]
const FLOODS: Array = [
	# 승강탑 머리의 투광등 두 대. 왼쪽 가시 도랑과 벽을 비춘다
	["key", Vector3(1192.0, 98.0, -8.0), Vector3(860.0, 600.0, -130.0), Vector2(36.0, 24.0), 2100.0, 9.0, 18.0, G.KEY],
	["twin", Vector3(1222.0, 104.0, 2.0), Vector3(1060.0, 600.0, -70.0), Vector2(30.0, 22.0), 1100.0, 7.0, 15.0, G.TWIN],
	# 탑의 오른쪽 끝에서 1번 기둥을 스치는 등
	["side", Vector3(1452.0, 98.0, 34.0), Vector3(1600.0, 600.0, -84.0), Vector2(26.0, 18.0), 760.0, 12.0, 27.0, G.SIDE],
	# 머리 보 밑의 작업등. 고정 발판과 승강대의 윗면을 위에서 밝혀 밟는 자리가 읽힌다
	["work", Vector3(1392.0, 98.0, -16.0), Vector3(1322.0, 600.0, -24.0), Vector2(24.0, 16.0), 360.0, 12.0, 25.0, G.WORK],
	# 오른쪽 가시 도랑 위의 투광등
	["second", Vector3(1846.0, 58.0, -150.0), Vector3(1890.0, 600.0, -100.0), Vector2(34.0, 24.0), 1300.0, 9.0, 19.0, G.SECOND],
	# 마당의 등
	["yard", Vector3(520.0, -6.0, -110.0), Vector3(330.0, 600.0, -190.0), Vector2(26.0, 20.0), 700.0, 14.0, 34.0, G.YARD],
	# 2번 문 위의 등
	["cage", Vector3(2240.0, 180.0, -222.0), Vector3(2240.0, 420.0, -258.0), Vector2(26.0, 14.0), 190.0, 20.0, 44.0, G.CAGE],
	# 벨트 위의 투광등과, 무게를 재는 판과 추의 자리를 비추는 등
	["belt", Vector3(2596.0, 34.0, -140.0), Vector3(2500.0, 600.0, -60.0), Vector2(32.0, 22.0), 1050.0, 10.0, 23.0, G.BELT],
	["scale", Vector3(3196.0, 52.0, -150.0), Vector3(3262.0, 600.0, -80.0), Vector2(28.0, 20.0), 760.0, 10.0, 21.0, G.SCALE],
]

# 분류실에서 벨트로 내려오는 미끄럼대 [가운데 x, 너비, 벽 뒤의 불]
const CHUTES: Array = [[2412.0, 84.0, 0.0], [2540.0, 84.0, 34.0], [2780.0, 76.0, 0.0]]
const MOUTH: Vector2 = Vector2(396.0, 482.0)      # 그 어귀의 위아래
const DOCK_X: float = 3440.0                      # 화물차가 물린 하역문의 가운데
const DOCK: Vector2 = Vector2(144.0, 160.0)       # 그 문의 너비와 높이
const BOX: Vector2 = Vector2(120.0, 136.0)        # 짐칸의 속 너비와 높이
const PIER_X: float = 3111.0                      # 배전함이 달린 기둥

var k: RefCounted = null
var p: RefCounted = null
var h: RefCounted = null
var c: RefCounted = null
var ground: int = -1
var map: Dictionary = {}

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(MapsWarehouse._freight_yard()),
		"lights": 0xFFFF ^ G.PLAIN, "fog_lights": G.HALL | G.LOW,
		"fog": 0.00062, "fog_g": 0.42, "amb": Vector4(0.0030, 0.0031, 0.0034, 0.024),
		"fog_tint": Vector4(0.975, 0.985, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

# 자리마다의 설정. scale 은 게임 면에서 1px 당 화소로, 멀리 있어 작게 보이는 것일수록 그만큼 줄여 굽는다. spp 는 표본 수, lens 와 focus 는 흐림,
# together 는 한 장에 모으는 깊이의 너비(Kit.TOGETHER)다. 움직이는 것은 이름으로 따로 적는다.
func zones() -> Dictionary:
	return {
		"far": {"scale": 1.6, "spp": 96, "lens": 5.0, "focus": -500.0, "far": 9000.0, "together": 0.011},
		"mid": {"scale": 1.7, "spp": 80, "lens": 1.6, "focus": -260.0},
		"near": {"scale": 1.40, "spp": 64},
		"low": {"scale": 1.5, "spp": 64},              # 바닥 아래. 어둡고 볼 것이 적다
		"ferry_a": {"spp": 160}, "lift": {"spp": 160}, "ferry_b": {"spp": 160}, "weight": {"spp": 160}, "rope": {"spp": 64},
		"wheel": {"spp": 160, "lights": G.PLAIN},      # 도는 그림이라 고른 빛 아래에서 굽는다
	}

# 등마다의 빛줄기. order 는 [놓는 깊이, 얹는 몫]의 목록이다. 승강탑 둘레의 것은 대부분을 쇠붙이 뒤에 깔아 탑의 윤곽이 또렷하고, 나머지만 앞에 얹어 공기가 느껴진다.
# 앞에 엇살 다리와 난간이 서 있으므로 behind 를 아주 멀리 적어 그 윤곽이 빛줄기에 박히지 않게 한다. 그늘은 그대로 셈한다. eye 는 등의 x, stop 은 뒷벽의 앞면이다.
func beams() -> Array:
	var out: Array = []
	for e in FLOODS:
		var a: Vector3 = e[1]
		out.append({"name": e[0], "from": a, "to": e[2], "wide": e[6], "fog_lights": e[7], "behind": -6000.0, "eye": a.x, "stop": BACK - 2.0, "soft": [10.0, 90.0, 30.0], "order": [[-70.0, 0.68], [12.0, 0.32]] if a.z > -60.0 else [[a.z, 1.0]]})
	var x: float = (map["goal_pos"] as Vector2).x
	out.append({"name": "door", "from": Vector3(x, 470.0, -60.0), "to": Vector3(x, 600.0, -30.0), "wide": 38.0, "fog_lights": G.DOOR, "behind": -24.0, "eye": x, "order": [[-24.0, 1.0]]})
	return out

# 게임이 움직이는 것을 엮을 때 읽는다(쓰는 법은 BakedRoom.gd). 승강기가 내려가면 평형추가 오르고 도르래가 돈다.
func rig() -> Dictionary:
	var rest: float = _middle(map["moving_platforms"][1]).y      # 승강기가 가운데 있을 때. 평형추도 그때 가운데 있다
	var turn: float = -1.0 / WHEEL_R
	return {"devices": ["exit", "rail", "spikes", "belt"], "hosts": ["ferry_a", "lift", "ferry_b"], "ground": GROUND, "slab": [GROUND, GROUND + 66.0, EDGE], "moves": [
		{"sprite": "giant", "at": [905.0, 118.0], "sway": [0.0, 24.0, 64.0]},
		{"sprite": "wheel", "at": [WHEEL_A.x, WHEEL_A.y], "host": 1, "rest": rest, "turn": turn},
		{"sprite": "wheel", "at": [WHEEL_B.x, WHEEL_B.y], "host": 1, "rest": rest, "turn": turn},
		{"sprite": "rope", "at": [ROPE_X, WHEEL_A.y], "host": 1, "rest": rest, "long": [rest - 26.0 - WHEEL_A.y, 1.0]},
		{"sprite": "rope", "at": [WEIGHT_X, WHEEL_B.y], "host": 1, "rest": rest, "long": [WEIGHT_Y - 66.0 - WHEEL_B.y, -1.0]},
		{"sprite": "weight", "at": [WEIGHT_X, WEIGHT_Y], "host": 1, "rest": rest, "y": -1.0},
	]}

# 움직이는 것마다 그림의 원점이 되는 자리(at)와, 거기서 얼마나 움직이는지(moves). 앞뒤를 가려 그리는 차례를 정할 때도 쓴다
func spots() -> Dictionary:
	var out: Dictionary = {}
	var names: Array = ["ferry_a", "lift", "ferry_b"]
	for i in 3:
		var m: Dictionary = map["moving_platforms"][i]
		var c: Vector2 = _middle(m)
		var a: Vector2 = (m["from"] as Vector2) - c
		var b: Vector2 = (m["to"] as Vector2) - c
		out[names[i]] = {"at": [c.x, c.y], "moves": [[a.x, a.y], [0.0, 0.0], [b.x, b.y]]}
	out["weight"] = {"at": [WEIGHT_X, WEIGHT_Y], "moves": [[0.0, -120.0], [0.0, 0.0], [0.0, 120.0]]}
	out["wheel"] = {"at": [WHEEL_A.x, WHEEL_A.y], "moves": [[0.0, 0.0], [WHEEL_B.x - WHEEL_A.x, 0.0]]}
	out["rope"] = {"at": [ROPE_X, 100.0], "moves": [[0.0, 40.0], [0.0, 300.0], [WEIGHT_X - ROPE_X, 40.0], [WEIGHT_X - ROPE_X, 160.0]]}
	out["giant"] = {"at": [905.0, 118.0], "moves": [[0.0, -24.0], [0.0, 0.0], [0.0, 24.0]]}
	return out

func _middle(m: Dictionary) -> Vector2:
	return ((m["from"] as Vector2) + (m["to"] as Vector2)) * 0.5

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	h = Hoist.new(kit)
	c = Store.new(kit)
	map = MapsWarehouse._freight_yard()
	_hall()
	_giant()
	_in("near")
	_walls()
	_quay()
	# 바닥판 밑은 승강로다. 탑의 두 다리와 1번 기둥이 그대로 아래로 내려가 판을 받친다
	h.well(map, G.LOW, G.FILL, {"walls": [[-400.0, 742.0], [1520.0, 1632.0], [2068.0, 4000.0]], "posts": [[1238.0, 24.0], [1422.0, 24.0]], "lamps": [[212.0, 62.0], [604.0, 92.0], [2266.0, 74.0], [2874.0, 88.0], [3262.0, 40.0], [3506.0, 70.0]], "drains": [388.0, 2992.0]})
	_yard()
	_pier()
	_tower()
	_tracks()
	_right()
	_sorting()
	_weigh()
	_dock()
	_exit()
	_lights()
	_movers()

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

# ── 승강로. 벽 너머의 깊은 홀 ──────────────────────────────

const STOREY: float = 176.0
const COLS: Array = [-700.0, -470.0, -210.0, 40.0, 230.0, 470.0, 640.0, 905.0, 1075.0, 1290.0, 1530.0, 1700.0, 1960.0, 2120.0, 2400.0, 2590.0, 2880.0, 3140.0, 3420.0]
# 불이 켜진 칸 [기둥 번호, 층 번호, 세기]. 위쪽은 밝게, 인물이 다니는 높이는 희미하게 둔다.
const LIT: Array = [[7, -4, 1.0], [6, -3, 0.62], [8, -5, 0.9], [5, -5, 0.6], [9, -2, 0.42], [6, -1, 0.20], [8, 0, 0.16], [4, -3, 0.5], [3, -1, 0.25],
	[11, -3, 0.75], [10, -4, 0.7], [12, -1, 0.26], [11, -5, 0.6], [13, -4, 0.6], [10, 1, 0.12], [14, -2, 0.4], [8, 5, 0.30], [11, 4, 0.22], [6, 4, 0.14]]

func _hall() -> void:
	_in("far")
	var c: Dictionary = {"tint": Parts.CONC_DARK * 1.2, "b": Vector4(1.0, 0.0, 0.0, 0.0)}
	var dark: Dictionary = {"tint": Parts.STEEL * 0.8, "b": Vector4(0.0, 0.0, 0.0, 0.0)}
	k.block(Vector3(-1100.0, -1700.0, -1760.0), Vector3(3700.0, 2200.0, -1640.0), Kit.M.PLAIN, c)
	for i in range(-10, 10):
		var y: float = 560.0 + STOREY * float(i)
		k.solid(Vector3(-1100.0, y, -1640.0), Vector3(3700.0, y + 26.0, -1290.0), Kit.M.PLAIN, c, {"sides": "tb"})
		k.block(Vector3(-1100.0, y + 26.0, -1330.0), Vector3(3700.0, y + 40.0, -1304.0), Kit.M.PLAIN, c)
	for j in COLS.size():
		var x: float = float(COLS[j])
		var w: float = 24.0 + float((j * 7) % 4) * 6.0
		k.block(Vector3(x - w, -1700.0, -1334.0), Vector3(x + w, 2200.0, -1312.0), Kit.M.PLAIN, c)
	# 칸마다 쓰임이 다르다. 막힌 칸, 반쯤 내린 셔터, 문, 난간만 있는 빈 칸.
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in range(-9, 10):
		var y: float = 560.0 + STOREY * float(i)
		for j in COLS.size() - 1:
			var a: float = float(COLS[j]) + 24.0
			var b: float = float(COLS[j + 1]) - 24.0
			var kind: float = rng.randf()
			var lit: bool = false
			for e in LIT:
				if int(e[0]) == j and int(e[1]) == i:
					lit = true
			if lit:
				kind = 0.9
			if kind < 0.24:
				k.block(Vector3(a, y - STOREY + 40.0, -1360.0), Vector3(b, y, -1340.0), Kit.M.PLAIN, c)
				if kind < 0.10:
					k.block(Vector3(a + (b - a) * 0.4, y - 72.0, -1342.0), Vector3(a + (b - a) * 0.4 + 36.0, y, -1337.0), Kit.M.PLAIN, dark)
			elif kind < 0.42:
				var drop: float = 40.0 + 80.0 * rng.randf()
				k.put(Kit.S.PLATES, Vector3((a + b) * 0.5, y - STOREY + 40.0 + drop * 0.5, -1345.0), Vector3((b - a) * 0.5, drop * 0.5, 4.0), Kit.M.PLAIN, {"tint": Parts.STEEL_L * 0.7, "a": Vector4(9.0, 0.5, 0.0, 0.0), "r": 0.6})
			if kind >= 0.24:
				k.put(Kit.S.RAILING, Vector3((a + b) * 0.5, y - 18.0, -1296.0), Vector3((b - a) * 0.5 + 24.0, 18.0, 2.0), Kit.M.PLAIN, {"tint": Parts.STEEL * 0.7, "a": Vector4(43.0, 1.4, 1.0, 4.0)})
				# 안쪽 벽의 문과 배전함
				if rng.randf() < 0.7:
					var dx: float = a + (b - a) * (0.2 + 0.5 * rng.randf())
					k.block(Vector3(dx, y - 74.0, -1642.0), Vector3(dx + 40.0, y, -1634.0), Kit.M.PLAIN, dark)
				if rng.randf() < 0.4:
					var bx: float = a + (b - a) * rng.randf() * 0.7
					k.block(Vector3(bx, y - 60.0, -1600.0), Vector3(bx + 50.0 + 40.0 * rng.randf(), y, -1540.0), Kit.M.PLAIN, {"tint": Parts.CONC_DARK * (0.5 + 0.7 * rng.randf())})
	for e in LIT:
		var j: int = int(e[0])
		var y: float = 560.0 + STOREY * float(int(e[1]) - 1) + 52.0
		var mid: float = (float(COLS[j]) + float(COLS[j + 1])) * 0.5
		p.tube(Vector3(mid + 14.0, y, -1500.0), 34.0, 420.0 * float(e[2]), G.HALL, Hoist.FLOOD)
	# 승강로를 비스듬히 건너는 이송 다리. 두 끝이 어느 카메라 자리에서도 기둥 뒤에 숨도록 길게 잡았다
	var a := Vector3(380.0, -240.0, -1120.0)
	var b := Vector3(2480.0, 499.0, -1120.0)
	var turn: float = rad_to_deg(atan2(b.y - a.y, b.x - a.x))
	k.card(-1090.0)
	k.put(Kit.S.TRUSS, (a + b) * 0.5, Vector3((b - a).length() * 0.5, 40.0, 34.0), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, turn), "tint": Parts.STEEL * 0.8, "a": Vector4(80.0, 4.0, 2.6, 1.0), "r": 0.5})
	k.put(Kit.S.BOX, (a + b) * 0.5 + Vector3(0.0, 6.0, -10.0), Vector3((b - a).length() * 0.5, 24.0, 22.0), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, turn), "tint": Parts.STEEL * 0.9})
	k.uncard()
	# 회랑 앞을 지나는 굵은 환기관
	k.bar(Kit.S.PIPE, Vector3(1190.0, -1700.0, -1262.0), Vector3(1190.0, 2200.0, -1262.0), 34.0, 34.0, Kit.M.PLAIN, {"tint": Parts.STEEL_L * 0.55, "a": Vector4(30.0, 176.0, 4.0, 0.0)})

# 깊은 홀 가운데 매달린 큰 승강대. 덮개를 씌운 짐이 실려 있다. 아주 천천히 오르내린다.
func _giant() -> void:
	_in("mid", "giant")
	var y: float = 118.0
	var x0: float = 690.0
	var x1: float = 1120.0
	var tint: Color = Parts.STEEL * 0.9
	for z in [-860.0, -640.0]:
		k.put(Kit.S.TRUSS, Vector3((x0 + x1) * 0.5, y + 20.0, float(z)), Vector3((x1 - x0) * 0.5, 20.0, 5.0), Kit.M.PAINT, {"tint": tint, "wear": 0.4, "a": Vector4(43.0, 3.0, 1.9, 1.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	k.mass(Vector3(x0, y - 3.0, -866.0), Vector3(x1, y, -634.0), {"sides": "tb"})
	p.plate(Vector3(x0, y - 3.0, -866.0), Vector3(x1, y, -634.0), tint)
	k.close()
	k.card(-640.0)
	for i in 6:
		var x: float = x0 + 12.0 + float(i) * (x1 - x0 - 24.0) / 5.0
		p.beam(Vector3(x, y + 14.0, -860.0), Vector3(x, y + 14.0, -640.0), 5.0, 11.0, tint, 0.4, 0.0)
	k.uncard()
	p.railing(x0 + 4.0, x1 - 4.0, y - 3.0, -862.0, 35.0, 52.0, tint)
	p.railing(x0 + 4.0, x0 + 150.0, y - 3.0, -638.0, 35.0, 47.0, tint)
	# 짐. 방수포를 씌우고 띠로 묶었다
	for e in [[832.0, 58.0, 84.0, 66.0, -750.0, Color(0.133, 0.132, 0.127), 15.0, 3.2, 6.0, [790.0, 874.0]], [1006.0, 38.0, 66.0, 60.0, -742.0, Color(0.090, 0.092, 0.088), 13.0, 2.6, 5.0, [1006.0]]]:
		var at := Vector3(e[0], y - float(e[1]), e[4])
		var half := Vector3(e[2], float(e[1]) - 2.0, e[3])
		k.mass(at - half, at + half, {"tol": 7.5, "sides": "lrt"})
		k.put(Kit.S.CLOTH, at, half, Kit.M.TARP, {"tint": e[5], "a": Vector4(float(e[6]), float(e[7]), 0.0, 0.0), "r": e[8]})
		for x in e[9]:
			k.put(Kit.S.BOX, Vector3(float(x), at.y, at.z), Vector3(1.6, half.y - 1.0, half.z - 2.0), Kit.M.RUBBER, {"tint": Color(0.20, 0.19, 0.17), "r": 5.0})
		k.close()
	# 네 귀의 밧줄과 도르래 덩이
	for x in [x0 + 16.0, x1 - 16.0]:
		for z in [-852.0, -648.0]:
			k.card(float(z))
			for d in [-3.0, 3.0]:
				p.rope(Vector3(float(x) + float(d), -430.0, float(z)), Vector3(float(x) + float(d), y - 60.0, float(z)), 1.5)
			p.plate(Vector3(float(x) - 8.0, y - 66.0, float(z) - 4.0), Vector3(float(x) + 8.0, y - 40.0, float(z) + 4.0), tint)
			p.beam(Vector3(float(x), y - 44.0, float(z)), Vector3(float(x), y, float(z)), 5.0, 5.0, tint)
			k.uncard()
	# 오른쪽 트인 곳 너머의 건널 다리. 왼쪽 끝은 승강로 바닥에서 올라온 기둥에 박혀 있다. 상판이 밟는 자리로 보이지 않게 어둡게 칠했다
	_in("mid")
	const POST: float = 1512.0
	k.solid(Vector3(POST - 56.0, -460.0, -744.0), Vector3(POST, 1300.0, -684.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.55, "b": Vector4(1000.0, 124.0, 0.8, 0.4), "wear": 0.5, "r": 1.2}, {"sides": "lr"})
	p.beam(Vector3(POST, 352.0, -700.0), Vector3(2620.0, 352.0, -700.0), 9.0, 15.0, tint, 0.4, 90.0, 2.4, 2.8, 70.0)
	k.mass(Vector3(POST, 332.0, -800.0), Vector3(2620.0, 336.0, -684.0), {"sides": "tb"})
	p.plate(Vector3(POST, 332.0, -800.0), Vector3(2620.0, 336.0, -684.0), Parts.STEEL * 0.30, 0.15)
	k.close()
	p.railing(POST, 2620.0, 332.0, -688.0, 35.0, 56.0, tint * 0.5, 1.3, true)

# ── 뒷벽. 두 군데가 트여 있다 ──────────────────────────────

func _walls() -> void:
	var wide: float = (map["world_size"] as Vector2).x + 200.0
	var skin: Dictionary = {"tint": Parts.CONC, "b": Vector4(92.0, 124.0, 0.85, 0.7), "wear": 0.6, "r": 1.2}
	k.solid(Vector3(-400.0, TOP, -420.0), Vector3(760.0, GROUND, BACK), Kit.M.CONCRETE, skin)
	var gaps: Array = [Rect2(DOCK_X - DOCK.x * 0.5, GROUND - DOCK.y, DOCK.x, DOCK.y)]
	for e in CHUTES:
		gaps.append(Rect2(float(e[0]) - float(e[1]) * 0.5 - 7.0, MOUTH.x, float(e[1]) + 14.0, MOUTH.y - MOUTH.x))
	var m: int = h.wall_with(2060.0, wide, TOP, GROUND, BACK, Kit.M.CONCRETE, skin.merged({"r": 0.0}, true), gaps, 160.0)
	for e in gaps:
		var g: Rect2 = e
		k.face(m, "r", Vector3(g.position.x - 40.0, g.position.y, -420.0), Vector3(g.position.x, g.end.y, BACK))
		k.face(m, "l", Vector3(g.end.x, g.position.y, -420.0), Vector3(g.end.x + 40.0, g.end.y, BACK))
	# 트인 곳의 가장자리 기둥. 벽보다 앞으로 나온다.
	p.pillar(Vector3(704.0, TOP, -430.0), Vector3(786.0, GROUND, -226.0), 13.0, Parts.CONC, {"b": Vector4(1000.0, 124.0, 1.0, 0.6)})
	p.pillar(Vector3(2050.0, TOP, -430.0), Vector3(2124.0, GROUND, -226.0), 13.0, Parts.CONC, {"b": Vector4(1000.0, 124.0, 1.0, 0.6)})
	p.pillar(Vector3(296.0, TOP, -300.0), Vector3(362.0, GROUND, -238.0), 9.0, Parts.CONC, {"b": Vector4(1000.0, 124.0, 1.0, 0.6)})
	# 전선을 거는 받침쇠
	p.plate(Vector3(738.0, 30.0, -227.0), Vector3(752.0, 56.0, -222.0), Parts.STEEL, 0.6)
	p.plate(Vector3(2058.0, 8.0, -227.0), Vector3(2070.0, 28.0, -222.0), Parts.STEEL, 0.6)
	# 기중기 레일을 받치는 턱. 기둥 옆면에 닿아 끝난다
	for e in [Vector2(-400.0, 704.0), Vector2(2124.0, wide)]:
		var s: Vector2 = e
		var t: Dictionary = {"tint": Parts.CONC, "b": Vector4(184.0, 200.0, 0.7, 0.5), "wear": 0.8, "r": 1.4}
		k.solid(Vector3(s.x, 118.0, BACK - 2.0), Vector3(s.y, 142.0, -234.0), Kit.M.CONCRETE, t, {"sides": "tb"})
		k.solid(Vector3(s.x, 142.0, BACK - 2.0), Vector3(s.y, 156.0, -247.0), Kit.M.CONCRETE, t, {"sides": "b"})
		p.beam(Vector3(s.x, 111.0, -247.0), Vector3(s.y, 111.0, -247.0), 5.0, 7.0, Parts.STEEL, 0.6, 90.0)
	_left_wall()
	# 트인 곳 위의 큰 보와 트러스
	k.solid(Vector3(786.0, TOP, -420.0), Vector3(2050.0, -186.0, -270.0), Kit.M.CONCRETE, skin, {"sides": "b"})
	# 배전함이 달린 기둥. 벨트의 환기관이 여기서 끝난다
	p.pillar(Vector3(PIER_X - 37.0, TOP, -300.0), Vector3(PIER_X + 37.0, GROUND, -196.0), 11.0, Parts.CONC, {"b": Vector4(1000.0, 124.0, 1.0, 0.6)})
	k.put(Kit.S.TRUSS, Vector3(1410.0, -120.0, -330.0), Vector3(650.0, 44.0, 7.0), Kit.M.PAINT, {"tint": Parts.STEEL, "wear": 0.4, "a": Vector4(100.0, 5.0, 3.0, 1.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	# 승강로 쪽 난간. 뒤에서 오는 빛에 윗줄이 빛나면 밟는 선처럼 보이므로 번들거리지 않는 검은 칠을 했다.
	p.railing(788.0, 1514.0, GROUND, -250.0, 35.0, 52.0, Parts.BLACK, 1.1, true)
	p.railing(1638.0, 2052.0, GROUND, -250.0, 35.0, 52.0, Parts.BLACK, 1.1, true)

# 전기함과 거기로 내려오는 전선관. 전기함 둘레의 벽은 그을었고, 턱의 이음매 아래로는 물이 흘렀다.
func _left_wall() -> void:
	var z: float = BACK
	for i in 3:
		var y: float = 176.0 + 7.0 * float(i)
		var x: float = 676.0 - 7.0 * float(i)
		p.conduit(Vector3(362.0, y, z + 3.0), Vector3(x, y, z + 3.0), 1.7)
		p.conduit(Vector3(x, y, z + 3.0), Vector3(x, 514.0, z + 3.0), 1.7)
	p.cabinet(Vector3(640.0, 514.0, z - 2.0), Vector3(690.0, 590.0, z + 17.0), Color(0.205, 0.212, 0.200))
	k.solid(Vector3(636.0, 590.0, z), Vector3(694.0, 600.0, z + 20.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.9, "b": Vector4(0.0, 0.0, 0.0, 0.0), "wear": 1.0, "r": 1.6})
	k.mark(Kit.K.SOOT, Vector3(664.0, 502.0, z), Vector2(58.0, 74.0), Kit.F.WALL, Color(0.030, 0.028, 0.026), 0.86)
	k.mark(Kit.K.RUN, Vector3(484.0, 250.0, z), Vector2(34.0, 108.0), Kit.F.WALL, Color(0.095, 0.088, 0.078), 0.85, Vector4(9.0, 0.45, 0.0, 0.0))
	k.mark(Kit.K.BLEACH, Vector3(470.0, 226.0, z), Vector2(20.0, 80.0), Kit.F.WALL, Color(0.46, 0.45, 0.43), 0.45, Vector4(6.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(120.0, 270.0, z), Vector2(46.0, 128.0), Kit.F.WALL, Color(0.090, 0.084, 0.076), 0.75, Vector4(11.0, 0.45, 0.0, 0.0))

# ── 하역장 바닥 ─────────────────────────────────────────────

func _quay() -> void:
	ground = p.ground(map, BACK, EDGE)
	# 물이 고인 자리. 낮은 곳과 관 아래다. 승강로의 빛과 등이 비친다.
	for e in [[1306.0, -112.0, 92.0, 40.0], [1586.0, -36.0, 70.0, 22.0], [736.0, -96.0, 50.0, 34.0], [1184.0, -186.0, 46.0, 30.0], [3560.0, -196.0, 58.0, 40.0], [2150.0, -60.0, 70.0, 24.0], [2930.0, -150.0, 60.0, 26.0], [250.0, -58.0, 84.0, 26.0], [520.0, -118.0, 60.0, 30.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	# 지게차가 다닌 자국과 기름
	for e in [[330.0, -118.0, 420.0, 26.0], [340.0, -70.0, 400.0, 24.0], [1330.0, -210.0, 190.0, 20.0], [2216.0, -130.0, 104.0, 26.0], [3290.0, -120.0, 270.0, 26.0], [3320.0, -72.0, 230.0, 24.0]]:
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 0.9, Vector4(6.0, 0.0, 0.0, 0.0))
	for e in [[1344.0, -40.0, 60.0, 26.0], [1482.0, -62.0, 34.0, 26.0], [700.0, -64.0, 40.0, 20.0], [2196.0, -70.0, 40.0, 22.0], [3226.0, -150.0, 46.0, 24.0]]:
		k.mark(Kit.K.OIL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 0.9)
	# 바닥판 앞면의 자국
	var z: float = EDGE - 2.0
	for e in [[92.0, 30.0], [418.0, 44.0], [640.0, 26.0], [880.0, 40.0], [1040.0, 24.0], [1192.0, 34.0], [1410.0, 40.0], [1560.0, 28.0], [1760.0, 30.0], [1930.0, 44.0], [2170.0, 36.0], [2290.0, 26.0], [2860.0, 40.0], [3040.0, 24.0], [3210.0, 46.0], [3372.0, 30.0], [3548.0, 40.0], [3740.0, 28.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), GROUND + 42.0, z), Vector2(float(e[1]), 32.0), Kit.F.WALL, Color(0.085, 0.075, 0.064), 0.80, Vector4(8.0, 0.5, 0.0, 0.0))
	for e in [[250.0, 60.0], [1300.0, 70.0], [2946.0, 52.0], [3460.0, 60.0]]:
		k.mark(Kit.K.BLEACH, Vector3(float(e[0]), GROUND + 44.0, z), Vector2(float(e[1]), 30.0), Kit.F.WALL, Color(0.44, 0.43, 0.41), 0.40, Vector4(9.0, 0.0, 0.0, 0.0))

# ── 왼쪽 마당. 쌓아 둔 컨테이너 ────────────────────────────

func _yard() -> void:
	var h: float = 83.0
	var g: float = GROUND
	p.container(-34.0, 161.0, g, h, -246.0, -166.0, Hoist.ash(Color(0.052, 0.078, 0.080)))
	p.container(176.0, 371.0, g, h, -250.0, -160.0, Hoist.ash(Color(0.128, 0.104, 0.070)))
	p.container(398.0, 593.0, g, h, -244.0, -164.0, Hoist.ash(Color(0.056, 0.066, 0.082)))
	p.container(-20.0, 175.0, g - h - 1.0, h, -248.0, -164.0, Hoist.ash(Color(0.130, 0.127, 0.112)))
	p.container(190.0, 385.0, g - h - 1.0, h, -246.0, -170.0, Hoist.ash(Color(0.062, 0.080, 0.074)))
	p.container(158.0, 353.0, g - (h + 1.0) * 2.0, h, -248.0, -166.0, Hoist.ash(Color(0.150, 0.168, 0.164)))
	# 부려 놓은 짐. 깔판 더미와 덮개를 씌운 상자
	k.mass(Vector3(607.0, g - 20.8, -194.0), Vector3(650.0, g, -159.0), {"tol": 5.0})
	for i in 4:
		p.pallet(628.0 + [0.0, 2.0, -1.5, 2.5][i], g - 5.2 * float(i), -176.0 + [0.0, 1.0, -1.0, 2.0][i])
	k.close()
	k.mass(Vector3(408.0, g - h - 42.0, -236.0), Vector3(488.0, g - h, -176.0), {"tol": 7.5, "sides": "lrt"})
	k.put(Kit.S.CLOTH, Vector3(448.0, g - h - 21.0, -206.0), Vector3(40.0, 21.0, 30.0), Kit.M.TARP, {"tint": Color(0.109, 0.107, 0.101), "a": Vector4(9.0, 2.2, 0.0, 0.0), "r": 4.0})
	for x in [430.0, 468.0]:
		k.put(Kit.S.BOX, Vector3(float(x), g - h - 20.0, -206.0), Vector3(1.3, 20.4, 28.6), Kit.M.RUBBER, {"tint": Color(0.17, 0.16, 0.14), "r": 3.0})
	k.close()
	# 천장 기중기에서 내려온 갈고리
	p.hook(Vector3(560.0, 312.0, -170.0), -700.0)

# ── 1번 기둥 ───────────────────────────────────────────────

func _pier() -> void:
	p.pillar(Vector3(1512.0, TOP, -250.0), Vector3(1640.0, GROUND, -84.0), 17.0, Parts.CONC, {"b": Vector4(1000.0, 118.0, 1.0, 0.6), "wear": 1.0})
	k.letters("1", Vector3(1576.0, 262.0, -84.0), 74.0, Kit.F.WALL, Hoist.INKED, 0.92)
	# 밑동의 보호대. 짐수레에 하도 받혀서 덧댔다.
	for x in [1529.0, 1623.0]:
		p.plate(Vector3(float(x) - 7.0, 492.0, -88.0), Vector3(float(x) + 7.0, 600.0, -81.6), Color(0.34, 0.33, 0.30), 0.86)
		for y in [502.0, 546.0, 590.0]:
			k.put(Kit.S.CYL, Vector3(float(x), float(y), -81.2), Vector3(1.7, 0.7, 1.7), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.6, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	k.mark(Kit.K.SCUFF, Vector3(1576.0, 566.0, -84.0), Vector2(52.0, 26.0), Kit.F.WALL, Color(0.075, 0.072, 0.070), 0.9)
	k.mark(Kit.K.SPLASH, Vector3(1576.0, 576.0, -84.0), Vector2(60.0, 26.0), Kit.F.WALL, Color(0.110, 0.102, 0.090), 0.7)
	k.mark(Kit.K.CRACK, Vector3(1588.0, 398.0, -84.0), Vector2(92.0, 42.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 62.0)
	k.mark(Kit.K.PATCH, Vector3(1562.0, 446.0, -84.0), Vector2(21.0, 27.0), Kit.F.WALL, Color(0.36, 0.355, 0.34), 0.55)
	k.mark(Kit.K.RUN, Vector3(1604.0, 176.0, -84.0), Vector2(24.0, 120.0), Kit.F.WALL, Color(0.085, 0.080, 0.072), 0.75, Vector4(8.0, 0.45, 0.0, 0.0))
	# 투광등으로 올라가는 전선관과 배선함
	p.conduit(Vector3(1537.0, -400.0, -81.0), Vector3(1537.0, 338.0, -81.0), 1.8)
	p.plate(Vector3(1528.0, 338.0, -86.0), Vector3(1546.0, 362.0, -75.0), Parts.STEEL_L, 0.5)
	p.conduit(Vector3(1537.0, 362.0, -81.0), Vector3(1537.0, 488.0, -81.0), 1.8)
	k.mark(Kit.K.RUN, Vector3(1537.0, 420.0, -84.0), Vector2(8.0, 58.0), Kit.F.WALL, Color(0.140, 0.092, 0.062), 0.7, Vector4(5.0, 0.0, 0.0, 0.0))

# ── 승강탑 ─────────────────────────────────────────────────

const WHEEL_A: Vector2 = Vector2(1351.0, 112.0)     # 승강기 쪽 도르래
const WHEEL_B: Vector2 = Vector2(1461.0, 112.0)     # 평형추 쪽 도르래
const WHEEL_R: float = 21.0
const WEIGHT_X: float = 1482.0
const WEIGHT_Y: float = 350.0     # 평형추가 오르내리는 길의 가운데
const ROPE_X: float = 1330.0
const HANG_Z: float = -63.0       # 밧줄과 도르래와 평형추가 움직이는 깊이. 탑의 뒤 틀 바로 앞이다

func _tower() -> void:
	var up: Dictionary = map["platforms"][0]
	var x: float = (up["pos"] as Vector2).x
	var y: float = (up["pos"] as Vector2).y - 12.0
	var w: float = float(up["w"]) * 0.5
	for s in [-1.0, 1.0]:
		var lx: float = x + 92.0 * float(s)
		p.lattice(lx, 85.0, GROUND - 3.0, -78.0, -38.0, 12.0)
		p.chunk(Vector3(lx - 19.0, GROUND - 4.0, -86.0), Vector3(lx + 19.0, GROUND, -30.0), Parts.STEEL, 0.6)
		k.card(-31.0)
		for bx in [-15.0, 15.0]:
			for bz in [-35.0, -81.0]:
				k.put(Kit.S.CYL, Vector3(lx + float(bx), GROUND - 5.0, float(bz)), Vector3(1.7, 1.4, 1.7), Kit.M.STEEL, {"tint": Parts.BARE * 0.6, "r": 0.3})
		k.uncard()
	# 머리 보. 두 다리 위에 얹혀 있고 양 끝은 쇠판으로 막았다
	k.mass(Vector3(1184.0, 59.0, -71.0), Vector3(1512.0, 85.0, -45.0))
	p.beam(Vector3(1184.0, 72.0, -58.0), Vector3(1512.0, 72.0, -58.0), 13.0, 13.0, Parts.STEEL, 0.4, 90.0, 2.2, 2.4, 64.0)
	for ex in [1184.0, 1510.0]:
		p.plate(Vector3(float(ex), 59.4, -70.6), Vector3(float(ex) + 2.0, 84.6, -45.4), Parts.STEEL, 0.5)
	k.close()
	# 도르래를 무는 두 귀와 축
	for e in [WHEEL_A, WHEEL_B]:
		var c: Vector2 = e
		for z in [-72.0, -54.0]:
			p.plate(Vector3(c.x - 7.0, 84.0, float(z) - 1.2), Vector3(c.x + 7.0, c.y + 7.0, float(z) + 1.2), Parts.STEEL, 0.5)
		k.card(-52.0)
		k.put(Kit.S.CYL, Vector3(c.x, c.y, HANG_Z), Vector3(3.4, 12.0, 3.4), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE})
		k.uncard()
	p.rope(Vector3(WHEEL_A.x, WHEEL_A.y - WHEEL_R + 1.0, HANG_Z), Vector3(WHEEL_B.x, WHEEL_B.y - WHEEL_R + 1.0, HANG_Z), 1.2)
	# 평형추가 타는 두 줄. 위는 머리 보에 물리고 아래는 바닥판에 볼트로 박았다
	for gx in [WEIGHT_X - 20.0, WEIGHT_X + 20.0]:
		k.bar(Kit.S.ANGLE, Vector3(float(gx), 84.0, HANG_Z), Vector3(float(gx), GROUND, HANG_Z), 2.4, 2.4, Kit.M.STEEL, {"tint": Parts.BARE * 0.7, "r": 0.2, "a": Vector4(1.1, 0.0, 0.0, 0.0), "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	p.chunk(Vector3(WEIGHT_X - 28.0, GROUND - 2.4, HANG_Z - 9.0), Vector3(WEIGHT_X + 28.0, GROUND, HANG_Z + 9.0), Parts.STEEL, 0.6)
	# 머리 보 위의 권양기. 전동기, 감속기, 밧줄을 감는 통이 한 줄로 앉아 있다.
	p.plate(Vector3(1268.0, 55.0, -73.0), Vector3(1410.0, 59.0, -41.0), Parts.STEEL, 0.5)
	k.mass(Vector3(1275.0, 27.0, -71.0), Vector3(1317.0, 55.0, -43.0), {"sides": "lrt", "tol": 12.0})
	k.put(Kit.S.CYL, Vector3(1296.0, 41.0, -57.0), Vector3(12.5, 21.0, 12.5), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL_L, "wear": 0.5, "r": 2.0, "b": Vector4(0.7, 0.0, 0.0, 0.0)})
	for i in 6:
		k.put(Kit.S.CYL, Vector3(1283.0 + 5.0 * float(i), 41.0, -57.0), Vector3(14.0, 0.7, 14.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL_L * 0.9, "wear": 0.5, "r": 0.2})
	k.close()
	p.chunk(Vector3(1322.0, 28.0, -69.0), Vector3(1342.0, 55.0, -45.0), Parts.STEEL_L * 0.9, 0.55, 0.0, "lrt")
	k.mass(Vector3(1344.0, 24.0, -73.0), Vector3(1393.0, 56.0, -41.0), {"sides": "lrt", "tol": 12.0})
	k.put(Kit.S.CYL, Vector3(1368.0, 40.0, -57.0), Vector3(12.0, 22.0, 12.0), Kit.M.ROPE, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.13, 0.13, 0.125)})
	for rx in [1346.0, 1391.0]:
		k.put(Kit.S.CYL, Vector3(float(rx), 40.0, -57.0), Vector3(16.0, 1.6, 16.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL, "wear": 0.7})
	k.close()
	p.chunk(Vector3(1393.0, 36.0, -63.0), Vector3(1402.0, 55.0, -51.0), Parts.STEEL, 0.5, 0.0, "lr")
	# 양쪽 기둥으로 늘어진 전선. 끝마다 물린 쇠가 있다
	p.plate(Vector3(1181.0, 60.0, -66.0), Vector3(1185.0, 80.0, -50.0), Parts.STEEL, 0.5)
	p.sag(Vector3(747.0, 40.0, -222.0), Vector3(1183.0, 66.0, -58.0), 62.0, 1.5)
	p.sag(Vector3(747.0, 48.0, -222.0), Vector3(1183.0, 74.0, -58.0), 80.0, 1.0)
	p.sag(Vector3(1511.0, 66.0, -58.0), Vector3(1537.0, 40.0, -81.0), 10.0, 1.3)
	p.plate(Vector3(1639.0, 18.0, -128.0), Vector3(1644.0, 38.0, -110.0), Parts.STEEL, 0.5)
	p.sag(Vector3(1643.0, 28.0, -119.0), Vector3(2064.0, 18.0, -222.0), 78.0, 1.5)
	# 다리에 붙은 조작반
	p.chunk(Vector3(1411.0, 512.0, -38.0), Vector3(1433.0, 546.0, -27.0), Parts.STEEL_L * 0.9, 0.6)
	k.put(Kit.S.CYL, Vector3(1422.0, 530.0, -26.4), Vector3(3.6, 1.0, 3.6), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.32, 0.31, 0.28), "wear": 0.7})
	k.put(Kit.S.CYL, Vector3(1422.0, 519.0, -26.4), Vector3(1.5, 0.8, 1.5), Kit.M.GLOW, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(1.0, 0.95, 0.85), "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	p.conduit(Vector3(1422.0, 88.0, -33.0), Vector3(1422.0, 512.0, -33.0), 1.5)
	# 고정 발판. 뒤쪽 보가 두 다리를 건너지르고, 거기서 내민 짧은 보 넷이 상판을 받친다. 앞 모서리에는 바랜 흰 칠을 둘렀다
	k.mass(Vector3(x - w, y, -62.0), Vector3(x + w, y + 21.0, 6.4), {"sides": "lrt"})
	p.plate(Vector3(x - w, y + 0.4, -62.0), Vector3(x + w, y + 4.0, 4.0), Parts.STEEL_L * 0.8, 0.6)
	p.beam(Vector3(x - w, y + 12.5, 0.5), Vector3(x + w, y + 12.5, 0.5), 4.0, 8.0, Parts.STEEL, 0.5, 90.0)
	for s in [-1.0, 1.0]:
		var bx: float = x - w if float(s) < 0.0 else x + w - 2.0
		p.plate(Vector3(bx, y + 1.0, -62.0), Vector3(bx + 2.0, y + 20.6, 4.0), Parts.STEEL * 0.95, 0.5)
	p.lip(x - w, x + w, y, 4.0, 6.4, 0.18)
	k.close()
	p.beam(Vector3(x - 92.0, y + 13.0, -57.0), Vector3(x + 92.0, y + 13.0, -57.0), 5.0, 9.0, Parts.STEEL, 0.5, 90.0)
	# 승강대가 내려앉는 고무 완충. 바닥에 닿기 전에 여기서 선다
	k.card(-14.0)
	for bx in [1296.0, 1364.0]:
		p.plate(Vector3(float(bx) - 7.0, GROUND - 1.4, -21.0), Vector3(float(bx) + 7.0, GROUND, -7.0), Parts.STEEL, 0.6)
		k.put(Kit.S.CYL, Vector3(float(bx), GROUND - 4.2, -14.0), Vector3(5.0, 3.2, 5.0), Kit.M.RUBBER, {"tint": Color(0.030, 0.030, 0.031), "r": 1.2})
	k.uncard()

# ── 가시 도랑을 건너는 레일 ─────────────────────────────────

func _tracks() -> void:
	var a: Array = p.track(map["moving_platforms"][0], RAIL_Z, [776.0, 884.0, 1013.0, 1118.0])
	var b: Array = p.track(map["moving_platforms"][2], RAIL_Z, [1662.0, 1771.0, 1863.0, 1968.0, 2057.0])
	# 바깥쪽 끝은 바닥에서 올라온 받침대가 떠받친다
	p.stand(a[0], GROUND)
	p.stand(b[1], GROUND)
	# 안쪽 끝은 승강탑의 다리와 1번 기둥에서 내민 팔이 잡는다
	var t: Vector3 = a[1]
	p.chunk(Vector3(t.x - 5.0, t.y - 6.0, -44.0), Vector3(1237.0, t.y + 6.0, -28.0), Parts.STEEL * 0.8, 0.45)
	var q: Vector3 = b[0]
	p.bolted(Vector3(q.x, q.y, -82.0), Vector2(15.0, 17.0), 2.0, Parts.STEEL * 0.9, Vector2(13.0, 15.0))
	p.chunk(Vector3(q.x - 5.0, q.y - 6.0, -82.0), Vector3(q.x + 5.0, q.y + 6.0, -28.0), Parts.STEEL * 0.8, 0.45)

# ── 오른쪽 벽과 2번 하역문 ─────────────────────────────────

func _right() -> void:
	k.letters("2", Vector3(2240.0, 290.0, BACK), 74.0, Kit.F.WALL, Hoist.INKED, 0.92)
	# 닫힌 하역문. 홈통, 받이 고무, 문턱 앞의 말뚝이 있다.
	p.shutter(2154.0, 2326.0, 352.0, 600.0, BACK + 8.0, Color(0.205, 0.206, 0.196))
	for x in [2141.0, 2339.0]:
		k.solid(Vector3(float(x) - 6.0, 548.0, BACK), Vector3(float(x) + 6.0, 594.0, BACK + 14.0), Kit.M.RUBBER, {"tint": Parts.BLACK, "r": 2.0})
		p.bollard(float(x), GROUND, -190.0, 33.0, 5.0, Color(0.16, 0.16, 0.155))
	k.put(Kit.S.BOX, Vector3(2240.0, 599.0, BACK + 5.0), Vector3(80.0, 0.8, 0.8), Kit.M.GLOW, {"tint": Hoist.FLOOD, "b": Vector4(1.6, 0.0, 0.0, 0.0), "r": 0.1})
	k.mark(Kit.K.SCUFF, Vector3(2240.0, 560.0, BACK + 7.0), Vector2(80.0, 34.0), Kit.F.WALL, Color(0.060, 0.058, 0.056), 0.8)
	k.mark(Kit.K.RUN, Vector3(2240.0, 420.0, BACK + 7.0), Vector2(78.0, 70.0), Kit.F.WALL, Color(0.130, 0.092, 0.066), 0.55, Vector4(9.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(2240.0, 306.0, BACK), Vector2(26.0, 44.0), Kit.F.WALL, Color(0.090, 0.082, 0.072), 0.6, Vector4(8.0, 0.0, 0.0, 0.0))
	# 새는 배수관. 이음쇠 아래로 물때가 길게 남고 발치에 물이 고였다.
	const DRAIN: float = 3564.0
	p.pipe(Vector3(DRAIN, -400.0, BACK + 14.0), Vector3(DRAIN, GROUND - 0.7, BACK + 14.0), 7.0, Parts.STEEL_L, 146.0, 0.6)
	for y in [60.0, 250.0, 440.0, 560.0]:
		p.plate(Vector3(DRAIN - 10.0, float(y) - 2.0, BACK), Vector3(DRAIN + 10.0, float(y) + 2.0, BACK + 23.0), Parts.STEEL, 0.6)
	k.mark(Kit.K.DAMP, Vector3(DRAIN + 2.0, 470.0, BACK), Vector2(34.0, 132.0), Kit.F.WALL, Color.BLACK, 0.9)
	k.mark(Kit.K.RUN, Vector3(DRAIN + 2.0, 440.0, BACK), Vector2(26.0, 160.0), Kit.F.WALL, Color(0.080, 0.076, 0.066), 0.85, Vector4(8.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.BLEACH, Vector3(DRAIN + 16.0, 420.0, BACK), Vector2(20.0, 130.0), Kit.F.WALL, Color(0.46, 0.45, 0.42), 0.55, Vector4(6.0, 0.0, 0.0, 0.0))

# ── 짐 나누는 자리 ─────────────────────────────────────────

# 벽 뒤의 분류실에서 나온 짐이 미끄럼대를 타고 벨트에 내려앉는다. 벨트 위에는 점검대 둘이 있다.
func _sorting() -> void:
	for e in CHUTES:
		var x: float = float(e[0])
		var w: float = float(e[1])
		var a: float = x - w * 0.5 - 7.0
		var b: float = x + w * 0.5 + 7.0
		k.block(Vector3(a - 60.0, MOUTH.x - 60.0, -560.0), Vector3(b + 60.0, MOUTH.y + 40.0, -550.0), Kit.M.PLAIN, {"tint": Parts.CONC_DARK * 0.5})
		if float(e[2]) > 0.0:      # 분류실에 불이 켜져 있다. 등은 윗벽에 가려 보이지 않는다
			k.rect_light(Vector3(x, MOUTH.x - 20.0, -486.0), Vector3(40.0, 0.0, 0.0), Vector3(0.0, 0.0, 12.0), Vector3(0.0, 0.92, 0.38), Hoist.FLOOD, float(e[2]), 50.0, 84.0, G.BELT)
		# 어귀의 쇠틀과, 반쯤 드리운 고무 자락
		k.card(BACK + 5.0)
		for q in [[a - 6.0, MOUTH.x - 6.0, a, MOUTH.y], [b, MOUTH.x - 6.0, b + 6.0, MOUTH.y], [a, MOUTH.x - 6.0, b, MOUTH.x]]:
			p.plate(Vector3(float(q[0]), float(q[1]), BACK), Vector3(float(q[2]), float(q[3]), BACK + 5.0), Hoist.IRON * 1.3, 0.5)
		k.uncard()
		k.card(BACK - 12.0)
		var d: RandomNumberGenerator = c.dice(Vector3(x, 3.0, 1.0))
		var n: int = 7
		for i in n:
			var s: float = lerpf(a, b, float(i) / float(n))
			k.block(Vector3(s + 0.5, MOUTH.x - 4.0, BACK - 13.4), Vector3(s + (b - a) / float(n) - 0.5, MOUTH.x + d.randf_range(34.0, 46.0), BACK - 12.0), Kit.M.RUBBER, {"tint": Parts.BLACK * d.randf_range(1.0, 1.8), "r": 0.4})
		k.uncard()
		c.chute(x, w, MOUTH.y - 12.0, BACK - 24.0, 582.0, -90.0, {"legs": [0.62], "foot": GROUND, "tint": Hoist.IRON * 1.5, "steel": 0.026})
		k.mark(Kit.K.SCUFF, Vector3(x, MOUTH.y + 30.0, BACK), Vector2(w * 0.6, 30.0), Kit.F.WALL, Color(0.075, 0.072, 0.070), 0.7)
	# 점검대. 벨트의 구덩이 뒤에 선 기둥이 앞으로 팔을 뻗어 판을 든다
	var at: Array[Vector3] = c.decks(map)
	c.gantry(at[1].x, at[1].y, at[1].z, GROUND, [2612.0, 2722.0], -92.0)
	c.gantry(at[2].x, at[2].y, at[2].z, GROUND, [2846.0, 2950.0], -92.0)
	# 먼지를 빨아들이는 굵은 환기관. 2번 문의 오른쪽에서 천장으로 올라간다
	c.run([Vector3(PIER_X, 226.0, -204.0), Vector3(2366.0, 226.0, -204.0), Vector3(2366.0, TOP, -204.0)], 22.0, {"tint": Parts.STEEL_L * 0.62})
	for e in CHUTES:      # 어귀마다 갈라져 내려온 관
		p.pipe(Vector3(float(e[0]) + 22.0, 226.0, -210.0), Vector3(float(e[0]) + 22.0, 372.0, -210.0), 9.0, Parts.STEEL_L * 0.55, 60.0, 0.5)
		p.plate(Vector3(float(e[0]) + 4.0, 372.0, BACK), Vector3(float(e[0]) + 40.0, 386.0, -198.0), Parts.STEEL_L * 0.5, 0.5)
	k.mark(Kit.K.RUN, Vector3(2664.0, 320.0, BACK), Vector2(30.0, 150.0), Kit.F.WALL, Color(0.090, 0.084, 0.076), 0.75, Vector4(9.0, 0.45, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(2906.0, 300.0, BACK), Vector2(40.0, 130.0), Kit.F.WALL, Color(0.090, 0.084, 0.076), 0.7, Vector4(11.0, 0.45, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(2890.0, 452.0, BACK), Vector2(84.0, 40.0), Kit.F.WALL, Color.BLACK, 0.9, Vector4.ZERO, 24.0)

# 무게를 재는 판과 그 위에 두고 간 짐, 기둥 옆의 빈 깔판 더미
func _weigh() -> void:
	k.reopen(ground)
	k.block(Vector3(2968.0, GROUND - 0.4, -214.0), Vector3(3066.0, GROUND + 2.0, -122.0), Kit.M.PLAIN, Parts.DULL)
	k.block(Vector3(2971.0, GROUND - 1.0, -211.0), Vector3(3063.0, GROUND + 2.0, -125.0), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.8, "wear": 0.6, "r": 0.4, "b": Vector4(0.5, 0.0, 0.0, 0.7), "takes": true})
	k.close()
	k.mass(Vector3(2992.0, GROUND - 78.0, -198.0), Vector3(3046.0, GROUND - 1.2, -148.0), {"tol": 6.0, "sides": "lrt"})
	c.load_(0, 2992.0, 3046.0, GROUND - 1.2, -198.0, -148.0, 70.0, c.dice(Vector3(9.0, 2.0, 5.0)), 0.8)
	k.close()
	# 눈금판. 바늘은 짐의 무게에 멈춰 있다
	p.beam(Vector3(2978.0, 486.0, -222.0), Vector3(2978.0, GROUND, -222.0), 4.0, 4.0, Hoist.IRON * 1.4, 0.4)
	k.card(-214.0)
	k.put(Kit.S.CYL, Vector3(2978.0, 474.0, -219.0), Vector3(17.0, 3.6, 17.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Hoist.IRON * 1.6, "wear": 0.4, "r": 1.2})
	k.put(Kit.S.CYL, Vector3(2978.0, 474.0, -215.0), Vector3(14.0, 0.6, 14.0), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.46, 0.45, 0.42)})
	k.bar(Kit.S.BOX, Vector3(2978.0, 474.0, -214.2), Vector3(2986.0, 465.0, -214.2), 0.8, 0.3, Kit.M.PLAIN, {"tint": Color(0.03, 0.03, 0.03)})
	k.uncard()
	k.mass(Vector3(3158.0, GROUND - 32.0, -232.0), Vector3(3202.0, GROUND, -196.0), {"tol": 5.0})
	for i in 6:
		p.pallet(3180.0 + [0.0, 1.5, -2.0, 1.0, 2.5, -1.0][i], GROUND - 5.2 * float(i), -214.0 + [0.0, 1.0, -1.0, 2.0, 0.0, 1.0][i])
	k.close()
	# 기둥의 비상 멈춤 단추와 그리로 내려온 전선관
	p.conduit(Vector3(PIER_X - 24.0, TOP, -194.0), Vector3(PIER_X - 24.0, 452.0, -194.0), 1.6)
	p.chunk(Vector3(PIER_X - 32.0, 452.0, -196.0), Vector3(PIER_X - 16.0, 472.0, -188.0), Hoist.IRON * 1.7, 0.5)
	k.mark(Kit.K.SPLASH, Vector3(PIER_X, 578.0, -196.0), Vector2(34.0, 24.0), Kit.F.WALL, Color(0.110, 0.102, 0.090), 0.7)

# 화물차가 꽁무니를 댄 하역문. 짐칸의 문이 열려 있고, 지게차가 짐을 싣다 만 채 서 있다
func _dock() -> void:
	c.dock_door(DOCK_X, GROUND, BACK, DOCK.x, DOCK.y, 1.0, {"tint": Hoist.ASH * 0.5})
	c.dock_seal(DOCK_X, GROUND, BACK, DOCK.x, DOCK.y, BOX.x, BOX.y)
	c.leveler(ground, DOCK_X, GROUND, BACK, true)
	c.dock_lamp(Vector3(DOCK_X - 93.0, 458.0, BACK), Vector3(DOCK_X - 66.0, 468.0, BACK + 88.0), Vector3(DOCK_X + 22.0, 544.0, BACK - 360.0), 620.0, {"group": G.DOCK, "inner": 14.0, "outer": 28.0})
	_in("mid")
	c.trailer_bay(DOCK_X, GROUND, BACK - 44.0, BOX.x, BOX.y, 400.0, {"group": G.DOCK, "power": 24.0, "tint": Hoist.ASH * 0.75})
	for q in [[-28.0, 0, 60.0], [26.0, 1, 38.0]]:
		var x: float = DOCK_X + float(q[0])
		k.mass(Vector3(x - 25.0, GROUND - 6.0 - float(q[2]), BACK - 432.0), Vector3(x + 25.0, GROUND - Store.SOLE, BACK - 384.0), {"sides": "lrt", "tol": 5.0})
		c.load_(int(q[1]), x - 25.0, x + 25.0, GROUND - Store.SOLE, BACK - 432.0, BACK - 384.0, float(q[2]), c.dice(Vector3(x, 7.0, 3.0)))
		k.close()
	_in("near")
	c.forklift(3262.0, GROUND, -196.0, 1.0, {"tint": Hoist.ash(Store.LORRY) * 0.9})
	for x in [DOCK_X - 88.0, DOCK_X + 88.0]:
		p.bollard(float(x), GROUND, BACK + 34.0, 33.0, 5.0, Color(0.16, 0.16, 0.155))
	k.mark(Kit.K.RUN, Vector3(DOCK_X - 30.0, 206.0, BACK), Vector2(34.0, 60.0), Kit.F.WALL, Color(0.090, 0.082, 0.072), 0.65, Vector4(8.0, 0.0, 0.0, 0.0))

# ── 나가는 문이 있는 덩어리 ────────────────────────────────

# 문과 문틀과 안쪽 계단은 어느 방이나 같은 것(Devices.exit_door)을 쓴다. 여기서는 문을 품은 끝 벽만 이 방의 콘크리트로 세운다
func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = ground
	dev.mount(map, "freight_lift_0", BACK - 2.0, Kit.M.CONCRETE, {"tint": Parts.CONC * 0.9, "b": Vector4(98.0, 124.0, 0.9, 0.6), "wear": 0.8, "r": 1.6, "takes": true})
	var at: Vector2 = Devices.exit_at(map)
	dev.exit_door(at.x, at.y)
	for e in map.get("conveyors", []):
		dev.belt(float(e["x1"]), float(e["x2"]), GROUND, float(e["dir"]))
	k.mark(Kit.K.RUN, Vector3(at.x - 52.0, 250.0, -16.0), Vector2(9.0, 150.0), Kit.F.WALL, Color(0.085, 0.080, 0.072), 0.7, Vector4(8.0, 0.45, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(at.x + 96.0, 300.0, -16.0), Vector2(30.0, 180.0), Kit.F.WALL, Color(0.085, 0.080, 0.072), 0.7, Vector4(9.0, 0.45, 0.0, 0.0))

# ── 움직이는 것 ────────────────────────────────────────────

func _movers() -> void:
	for e in [["ferry_a", 0], ["ferry_b", 2]]:
		_in("near", str(e[0]), Kit.MOVER)
		var m: Dictionary = map["moving_platforms"][int(e[1])]
		p.deck(_middle(m), float(m["w"]) * 0.5, RAIL_Z)
	_in("near", "lift", Kit.MOVER)
	var up: Dictionary = map["moving_platforms"][1]
	var c: Vector2 = _middle(up)
	p.deck(c, float(up["w"]) * 0.5)
	# 탑의 두 다리를 무는 안내 팔과 밧줄을 거는 멍에
	k.card(-50.0)
	k.block(Vector3(c.x - 78.0, c.y + 1.0, -58.0), Vector3(c.x + 78.0, c.y + 10.0, -50.0), Kit.M.PLAIN, Parts.DULL)
	for s in [-1.0, 1.0]:
		for dy in [-9.0, 14.0]:
			k.put(Kit.S.CYL, Vector3(c.x + 75.0 * float(s), c.y + float(dy), -52.0), Vector3(4.6, 3.0, 4.6), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.8, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
		p.plate(Vector3(c.x + 76.0 * float(s) - 3.0, c.y - 16.0, -58.0), Vector3(c.x + 76.0 * float(s) + 3.0, c.y + 20.0, -54.0), Parts.STEEL, 0.5)
	k.uncard()
	k.card(-58.0)
	k.block(Vector3(c.x - 9.0, c.y - 20.0, -68.0), Vector3(c.x + 9.0, c.y + 4.0, -58.0), Kit.M.PLAIN, Parts.DULL)
	k.put(Kit.S.CYL, Vector3(c.x, c.y - 23.0, HANG_Z), Vector3(3.4, 5.0, 3.4), Kit.M.PLAIN, Parts.DULL)
	k.uncard()
	# 평형추. 쇳덩이를 틀에 포개 넣었다.
	_in("near", "weight", Kit.MOVER)
	var wy: float = WEIGHT_Y
	k.mass(Vector3(WEIGHT_X - 17.4, wy - 60.0, HANG_Z - 9.0), Vector3(WEIGHT_X + 17.4, wy + 57.0, HANG_Z + 9.0), {"sides": "lrtb"})
	k.put(Kit.S.PLATES, Vector3(WEIGHT_X, wy + 2.0, HANG_Z), Vector3(15.0, 50.0, 8.6), Kit.M.PAINT, {"tint": Parts.STEEL * 0.72, "wear": 0.48, "r": 0.8, "a": Vector4(10.0, 0.35, 0.7, 0.0), "b": Vector4(1.0, 0.0, 0.0, 0.0)})
	for s in [-1.0, 1.0]:
		p.plate(Vector3(WEIGHT_X + 16.0 * float(s) - 1.4, wy - 58.0, HANG_Z - 8.8), Vector3(WEIGHT_X + 16.0 * float(s) + 1.4, wy + 56.0, HANG_Z + 8.8), Parts.STEEL * 0.8, 0.45)
	p.plate(Vector3(WEIGHT_X - 17.4, wy - 60.0, HANG_Z - 9.0), Vector3(WEIGHT_X + 17.4, wy - 54.0, HANG_Z + 9.0), Parts.STEEL * 0.8, 0.45)
	p.plate(Vector3(WEIGHT_X - 17.4, wy + 52.0, HANG_Z - 9.0), Vector3(WEIGHT_X + 17.4, wy + 57.0, HANG_Z + 9.0), Parts.STEEL * 0.8, 0.45)
	k.close()
	k.put(Kit.S.CYL, Vector3(WEIGHT_X, wy - 64.0, HANG_Z), Vector3(3.4, 5.0, 3.4), Kit.M.STEEL, {"tint": Parts.BARE * 0.7})
	# 도르래
	_in("near", "wheel", Kit.MOVER)
	k.put(Kit.S.SHEAVE, Vector3(WHEEL_A.x, WHEEL_A.y, HANG_Z), Vector3(WHEEL_R + 1.5, WHEEL_R + 1.5, 4.5), Kit.M.PAINT, {"tint": Parts.STEEL * 1.2, "wear": 0.7, "a": Vector4(4.2, 1.0, 5.0, 5.0), "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	k.rect_light(Vector3(WHEEL_A.x, WHEEL_A.y, 500.0), Vector3(300.0, 0.0, 0.0), Vector3(0.0, 300.0, 0.0), Vector3(0.0, 0.0, -1.0), Color(1.0, 1.0, 1.0), 0.35, 88.0, 89.0, G.PLAIN)
	# 밧줄 한 토막. 게임이 길이에 맞추어 늘인다. 원점은 위 끝이고 길이는 100 이다
	_in("near", "rope", Kit.MOVER)
	p.rope(Vector3(ROPE_X, 100.0, HANG_Z), Vector3(ROPE_X, 200.0, HANG_Z), 1.0)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	for e in FLOODS:
		var at: Vector3 = e[1]
		var hang := Vector3.INF
		match str(e[0]):
			"second", "yard", "belt", "scale":
				hang = Vector3(at.x, TOP, at.z)
			"cage":
				p.beam(Vector3(2240.0, 170.0, BACK), Vector3(2240.0, 170.0, -224.0), 2.4, 2.4, Parts.STEEL, 0.5)
			_:
				# 머리 보에서 앞으로 내민 팔 끝에 달렸다
				k.mass(Vector3(at.x - 2.4, 76.0, -46.0), Vector3(at.x + 2.4, 81.0, at.z + 3.0), {"sides": "lrb"})
				p.plate(Vector3(at.x - 2.4, 76.0, -46.0), Vector3(at.x + 2.4, 81.0, at.z + 3.0), Parts.STEEL, 0.5)
				k.close()
				hang = Vector3(at.x, 80.0, at.z)
		p.flood(at, e[2], e[3], float(e[4]), float(e[5]), float(e[6]), int(e[7]), Hoist.FLOOD, Parts.STEEL, hang)
	# 승강로 꼭대기의 천창. 회랑의 턱과 짐의 윗면에 빛이 걸리고 아래층은 어둠에 잠긴다.
	k.rect_light(Vector3(1250.0, -1250.0, -860.0), Vector3(1100.0, 0.0, 0.0), Vector3(0.0, 0.0, 260.0), Vector3(0.0, 1.0, 0.0), Hoist.FLOOD, 9.0, 60.0, 86.0, G.SKY)
	# 깊은 홀의 높은 등. 빛이 위에만 고이고 아래로는 잦아든다. 매달린 승강대의 뒤와 위를 비춰 윤곽이 산다.
	for e in [[905.0, -300.0, -1010.0, 1.0], [1960.0, -330.0, -1000.0, 0.7], [140.0, -330.0, -1000.0, 0.5]]:
		k.rect_light(Vector3(float(e[0]), float(e[1]), float(e[2])), Vector3(26.0, 0.0, 0.0), Vector3(0.0, 0.0, 26.0), Vector3(0.0, 1.0, 0.0), Hoist.FLOOD, 230.0 * float(e[3]), 12.0, 27.0, G.HALL)
	# 승강로 건너편에서 하역장 쪽을 비추는 등. 난간과 기둥의 그림자가 바닥을 타고 앞으로 길게 눕고, 젖은 바닥이 번득인다.
	_in("mid")
	p.flood(Vector3(1262.0, -196.0, -930.0), Vector3(1196.0, 600.0, -50.0), Vector2(44.0, 30.0), 1500.0, 7.0, 15.0, G.HALL, Hoist.FLOOD)
	p.flood(Vector3(1986.0, -196.0, -930.0), Vector3(1820.0, 600.0, -50.0), Vector2(40.0, 28.0), 1300.0, 7.0, 14.0, G.HALL, Hoist.FLOOD)
	_in("near")
	# 하역장 천장, 보는 쪽 머리 위의 큰 등 세 대. 앞면의 굴곡이 드러날 만큼만 비스듬히 스친다. 화면에는 나오지 않는다.
	for e in [[330.0, 1.0], [1230.0, 1.25], [2170.0, 0.9], [2820.0, 1.1], [3480.0, 0.95]]:
		k.rect_light(Vector3(float(e[0]), -620.0, 380.0), Vector3(120.0, 0.0, 0.0), Vector3(0.0, 0.0, 34.0), Vector3(0.0, 0.93, -0.36), Color(1.0, 0.97, 0.92), 14.0 * float(e[1]), 26.0, 52.0, G.FILL)
	k.rect_light(Vector3(1900.0, -640.0, 640.0), Vector3(2500.0, 0.0, 0.0), Vector3(0.0, 90.0, 90.0), Vector3(0.0, 0.72, -0.69), Color(1.0, 0.99, 0.97), 0.22 * 1.3, 70.0, 88.0, G.FILL)
