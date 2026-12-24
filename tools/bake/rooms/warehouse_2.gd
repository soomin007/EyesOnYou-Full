extends RefCounted

# 물류 창고의 셋째 방(2막). 짐이 건물을 떠나는 출하장이다. 천장에 매달린 굴림대 세 줄이 앞뒤로 나란히 뻗다가 저마다 활송대로 내려와 한 줄로 합쳐지고, 큰 롤업 문 앞에서 끝난다.
# 문은 반쯤 내려와 있고, 그 밑으로 시설 안쪽 도로가 보인다. 바닥에 묻은 계근대가 문을 가로질러 밖으로 이어진다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWarehouse)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.
# 주된 빛은 문 밑의 틈으로 들어온다. 큰 문으로는 도로 건너 높은 등의 빛이 문의 모양 그대로 바닥에 깔리고, 둘째 문의 틈으로는 밖에서 기다리는 트럭의 앞등이 낮게 비쳐
# 그림자가 앞으로 길게 뻗는다. 첫 문은 거의 닫혀 빛이 한 줄만 샌다. 오른쪽으로 갈수록 더 많이 열려 있다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const Store: GDScript = preload("res://tools/bake/parts/Store.gd")

const NAME: String = "warehouse_2"
const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const WALL: float = -640.0          # 문이 난 벽의 앞면
const REAR: float = -684.0          # 그 벽의 뒷면
const UP: float = -300.0            # 짓는 가장 높은 곳
const SILL: float = 486.0           # 벽 아래쪽에 짙게 칠한 띠의 윗끝
const ROAD: float = 604.0           # 문 밖 도로의 높이
const HEAD: float = 424.0           # 길 건너 건물을 지은 높이. 그 위는 문에 가려 보이지 않는다
const SIDE: float = 3012.0          # 나가는 문이 난 벽의 왼쪽 면
const RAIL: float = 96.0            # 발판이 매달린 레일의 윗면

# 롤업 문 [구멍의 네모, 막의 아래 끝]. 오른쪽으로 갈수록 크고 더 많이 열려 있다
const GATES: Array = [[Rect2(330.0, 372.0, 250.0, 228.0), 575.0], [Rect2(1010.0, 352.0, 280.0, 248.0), 536.0], [Rect2(2160.0, 150.0, 630.0, 450.0), 368.0]]
const POSTS: Array = [118.0, 664.0, 890.0, 1376.0, 1748.0, 2096.0, 2862.0]      # 벽 앞의 철골 기둥
# 매단 굴림대 [높이, 뒤, 앞, 내려오기 시작하는 x, 다 내려온 x]
const LINES: Array = [[112.0, -600.0, -556.0, 1112.0, 1838.0], [176.0, -470.0, -426.0, 1292.0, 1866.0], [244.0, -340.0, -296.0, 1436.0, 1880.0]]
const JOIN: float = 548.0           # 줄이 합쳐지는 판의 높이
const TRUNK: Vector2 = Vector2(1866.0, 2238.0)      # 합쳐진 줄의 두 끝
const SCALE_X: Vector2 = Vector2(2416.0, 2560.0)    # 계근대의 두 옆
const DIAL: float = 2352.0          # 무게를 알리는 숫자판이 선 자리
const HUT: Rect2 = Rect2(2846.0, 446.0, 166.0, 154.0)      # 계근실
const HUT_Z: float = -250.0

# 빛 묶음(비트)
enum G { ROAD = 1, SLIT = 2, GATE = 4, TUBE = 8, HUT = 16, DOOR = 64, LOW = 128, FILL = 256, ENTRY = 512 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_warehouse", 2)
var gy: float = MapData.ground_y(map)
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.LOW,
		"fog": 0.00046, "fog_g": 0.42, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"yard": {"scale": 2.0, "spp": 64, "fog": 0.00016, "fog_lights": 0, "far": 9000.0, "together": 0.02},
		"mid": {"scale": 1.62, "spp": 80, "far": 9000.0},
		"near": {"scale": 1.56, "spp": 72},
		"low": {"scale": 1.15, "spp": 64},
	}

# 빛줄기는 없다. 문 밖이 훤히 보이는 자리라, 문 앞에 뜬 빛줄기가 도로에 고인 흰 웅덩이로 읽혔다
func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Store.new(kit)
	_outside()
	_in("near")
	ground = p.ground(map, REAR + 4.0, EDGE, {"drain": false, "top": {"b": Vector4(214.0, 0.18, 0.0, 0.0)}})
	_shell()
	_gates()
	_lines()
	_weigh()
	_hut()
	_waiting()
	_decks()
	_exit()
	_stains()
	_lights()
	c.gallery(map, G.LOW, G.FILL, {"piers": [100.0, 560.0, 1580.0, 1720.0, 2380.0, 2600.0, 3060.0], "lamps": [[330.0, 30.0], [1650.0, 40.0], [2960.0, 24.0]]})
	_cells()

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 0.95, side: float = 124.0) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(side, 96.0, 0.9, 0.7), "wear": 0.6, "r": 1.2}

func _band(tint: float = 1.0) -> Dictionary:
	return {"tint": Cool.PANEL * 0.62 * tint, "b": Vector4(0.45, 0.0, 0.0, 0.0), "wear": 0.0, "r": 0.8, "takes": true, "seed": 85}

# ── 문 밖. 시설 안쪽의 도로 ─────────────────────────────────

func _outside() -> void:
	_in("yard")
	k.solid(Vector3(-200.0, ROAD, -5200.0), Vector3(4600.0, ROAD + 60.0, REAR - 1.0), Kit.M.ASPHALT, {"tint": Color(0.040, 0.043, 0.042), "b": Vector4(0.40, 0.5, 0.0, 0.0), "r": 0.6}, {"sides": "t", "look": "yard"})
	# 문 앞을 옆으로 지나는 도로. 가운데의 흰 점선과 가장자리의 선, 건너편의 연석
	for i in 8:
		k.mark(Kit.K.STRIPE, Vector3(1520.0 + 236.0 * float(i), ROAD, -1290.0), Vector2(66.0, 7.0), Kit.F.TOP, Color(0.30, 0.31, 0.29), 0.6)
	k.mark(Kit.K.STRIPE, Vector3(2500.0, ROAD, -1000.0), Vector2(1300.0, 5.0), Kit.F.TOP, Color(0.26, 0.27, 0.25), 0.5)
	k.solid(Vector3(1000.0, ROAD - 7.0, -1960.0), Vector3(4200.0, ROAD, -1640.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.62, "b": Vector4(96.0, 400.0, 0.9, 0.7), "wear": 0.6}, {"sides": "t"})
	# 건너편 건물의 아래층. 닫힌 셔터 셋과 불 켜진 문 하나가 있다. 문 위쪽은 이 방의 문에 가려 보이지 않으므로 짓지 않고, 그 위로 높은 등의 빛이 넘어온다
	k.block(Vector3(1000.0, HEAD, -2000.0), Vector3(4200.0, ROAD, -1960.0), Kit.M.PLAIN, {"tint": Color(0.092, 0.104, 0.098), "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": true, "seed": 86})
	k.card(-1958.0)
	for e in [[2010.0, 210.0], [2330.0, 190.0], [2960.0, 230.0]]:
		k.put(Kit.S.PLATES, Vector3(float(e[0]), ROAD - 74.0, -1958.0), Vector3(float(e[1]) * 0.5, 74.0, 2.0), Kit.M.PLAIN, {"tint": Color(0.066, 0.076, 0.072), "a": Vector4(13.0, 0.9, 0.0, 0.0), "takes": true})
		k.block(Vector3(float(e[0]) - float(e[1]) * 0.5 - 8.0, ROAD - 160.0, -1960.0), Vector3(float(e[0]) + float(e[1]) * 0.5 + 8.0, ROAD - 148.0, -1948.0), Kit.M.PLAIN, {"tint": Color(0.050, 0.057, 0.054), "takes": false})
	k.block(Vector3(2602.0, ROAD - 112.0, -1960.0), Vector3(2664.0, ROAD, -1956.0), Kit.M.PLAIN, {"tint": Color(0.036, 0.040, 0.039), "takes": false})
	k.kind = Kit.LENS
	k.block(Vector3(2610.0, ROAD - 100.0, -1957.0), Vector3(2656.0, ROAD - 66.0, -1955.0), Kit.M.GLOW, {"tint": Color(0.70, 0.88, 0.78), "b": Vector4(0.9, 0.0, 0.0, 0.0), "r": 0.1})
	k.kind = Kit.SOLID
	for x in [2609.0, 2632.2, 2655.0]:
		k.block(Vector3(float(x), ROAD - 104.0, -1956.0), Vector3(float(x) + 2.2, ROAD, -1953.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.034, 0.033), "takes": false})
	k.uncard()
	k.solid(Vector3(2590.0, ROAD - 122.0, -1960.0), Vector3(2676.0, ROAD - 116.0, -1916.0), Kit.M.PLAIN, {"tint": Color(0.060, 0.068, 0.064), "takes": false}, {"sides": "b"})
	k.rect_light(Vector3(2633.0, ROAD - 113.0, -1932.0), Vector3(20.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.0), Vector3(0.0, 1.0, 0.1), Cool.WHITE, 60.0, 60.0, 86.0, G.ROAD)
	for x in [2560.0, 2706.0, 2212.0]:
		k.put(Kit.S.CYL, Vector3(float(x), ROAD - 24.0, -1690.0), Vector3(6.0, 18.0, 6.0), Kit.M.PLAIN, {"tint": Color(0.110, 0.120, 0.115), "takes": false})
	for e in [[2448.0, -780.0, 100.0, 91.0], [2529.0, -780.0, 100.0, 89.0], [2470.0, -1010.0, 170.0, 112.0], [2560.0, -1030.0, 180.0, 108.0], [2900.0, -1180.0, 420.0, 6.0]]:      # 문으로 꺾어 들어온 바퀴 자국
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), ROAD, float(e[1])), Vector2(float(e[2]), 20.0), Kit.F.TOP, Color.BLACK, 0.8, Vector4(10.0, 0.0, 0.0, 0.0), float(e[3]))
	# 짐을 기다리는 빈 트럭 한 대. 등을 끄고 길가에 서 있다
	_lorry(2196.0, ROAD, -1130.0)

# 길가에 선 트럭의 옆모습. 문에 가려 아래쪽만 보이므로 바퀴와 짐칸의 밑단을 또렷하게 짓는다
func _lorry(x: float, y: float, z: float) -> void:
	var skin_: Color = Color(0.120, 0.132, 0.126)
	k.solid(Vector3(x - 250.0, y - 124.0, z - 80.0), Vector3(x + 60.0, y - 34.0, z), Kit.M.PLAIN, {"tint": skin_, "b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": true, "seed": 12}, {"sides": "lr"})
	k.solid(Vector3(x + 70.0, y - 92.0, z - 78.0), Vector3(x + 128.0, y - 18.0, z - 2.0), Kit.M.PLAIN, {"tint": skin_ * 0.8, "r": 5.0, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 13}, {"sides": "lr"})
	k.card(z)
	k.block(Vector3(x - 250.0, y - 38.0, z - 6.0), Vector3(x + 128.0, y - 29.0, z - 0.4), Kit.M.PLAIN, {"tint": Color(0.034, 0.038, 0.037), "takes": false})
	k.block(Vector3(x + 82.0, y - 84.0, z - 3.0), Vector3(x + 116.0, y - 58.0, z - 1.0), Kit.M.PLAIN, {"tint": Color(0.020, 0.024, 0.024), "b": Vector4(0.8, 0.0, 0.0, 0.0), "takes": false})
	for e in [-206.0, -168.0, 98.0]:
		k.put(Kit.S.CYL, Vector3(x + float(e), y - 17.0, z - 7.0), Vector3(17.0, 8.0, 17.0), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.016, 0.016, 0.017), "takes": false, "r": 2.0})
		k.put(Kit.S.CYL, Vector3(x + float(e), y - 17.0, z - 2.0), Vector3(8.4, 4.0, 8.4), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.080, 0.086, 0.083), "takes": false})
	k.uncard()

# ── 건물의 껍데기 ──────────────────────────────────────────

func _shell() -> void:
	# 왼쪽 끝 벽과, 요원이 들어온 철문
	# 뒷벽의 앞면에 맞대고 hollow 로 둔다. 속이 찬 덩어리로 겹쳐 두면 뒷벽 그림이 모서리에서 딱 잘려 밖이 흰 실선으로 샌다
	k.solid(Vector3(-400.0, UP, WALL), Vector3(20.0, gy, -60.0), Kit.M.CONCRETE, _conc(0.86), {"sides": "r", "hollow": true})
	k.solid(Vector3(20.0, gy - 94.0, -222.0), Vector3(24.0, gy, -170.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.5, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(24.0, gy - 88.0, -217.0), Vector3(26.0, gy - 2.0, -175.0), Kit.M.PAINT, {"tint": Cool.PANEL * 1.1, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4}, {"sides": "r"})
	# 문이 난 벽. 위는 콘크리트이고 아래쪽에는 짙은 띠를 칠했다
	var gaps: Array = []
	for e in GATES:
		gaps.append(e[0])
	var m: int = k.masses.size()
	c.wall_with(8.0, SIDE + 6.0, UP, SILL, WALL, Kit.M.CONCRETE, _conc(0.66, 236.0), gaps, 44.0)
	c.wall_with(8.0, SIDE + 6.0, SILL, gy, WALL + 1.0, Kit.M.PLAIN, _band(), gaps, 45.0)
	for e in GATES:      # 문 구멍의 두 옆면
		var g: Rect2 = e[0]
		for i in 2:
			var y0: float = [g.position.y, SILL][i]
			var y1: float = [SILL, gy][i]
			k.face(m + i, "r", Vector3(g.position.x - 40.0, y0, REAR), Vector3(g.position.x, y1, WALL + float(i)))
			k.face(m + i, "l", Vector3(g.end.x, y0, REAR), Vector3(g.end.x + 40.0, y1, WALL + float(i)))
	# 벽 앞의 철골 기둥과, 그 위를 지나는 보
	for e in POSTS:
		c.steel(Vector3(float(e), UP, WALL + 17.0), Vector3(float(e), gy - Cool.SOLE, WALL + 17.0), 13.0, 14.0, Cool.MACHINE * 1.1)
		var was: int = k._p.size()
		c.base(Vector3(float(e), gy - Cool.SOLE, WALL + 17.0), 21.0, Cool.MACHINE)
		c.settle(was)
	c.steel(Vector3(20.0, 28.0, WALL + 48.0), Vector3(SIDE, 28.0, WALL + 48.0), 17.0, 9.0, Cool.MACHINE)
	# 지붕. 이 방에는 높은 발판이 없어 뛰어올라도 보이지 않는다
	k.unseen()
	k.block(Vector3(-400.0, UP - 30.0, REAR), Vector3(3400.0, UP, EDGE), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.4, "takes": false})
	k.unfold()

func _gates() -> void:
	for i in GATES.size():
		var g: Rect2 = GATES[i][0]
		var big: bool = i == 2
		c.roll_gate(g.position.x, g.end.x, g.position.y, gy, WALL, float(GATES[i][1]), {"box": 56.0 if big else 34.0, "motor": 1.0 if big else -1.0, "bars": [226.0, 306.0] if big else [g.position.y + 66.0, g.position.y + 132.0]})

# ── 굴림대. 천장에 매달려 오다가 내려와 합쳐진다 ───────────────────

func _lines() -> void:
	const HANG: Array = [[86.0, 352.0, 590.0, 868.0, 1064.0], [140.0, 420.0, 706.0, 960.0, 1242.0], [64.0, 300.0, 634.0, 912.0, 1168.0, 1394.0]]
	const LEGS: Array = [[1420.0, 1716.0], [1510.0, 1752.0], [1650.0, 1812.0]]
	for i in LINES.size():
		var e: Array = LINES[i]
		var y: float = float(e[0])
		var z0: float = float(e[1])
		var z1: float = float(e[2])
		c.rollers(20.0, float(e[3]), y, z0, z1, {"hang": HANG[i], "top": UP, "foot": gy, "high": 14.0, "pins": true})
		c.slide(Vector2(float(e[3]) - 4.0, y + 2.0), Vector2(float(e[4]), JOIN + 1.0), z0, z1, {"legs": LEGS[i], "foot": gy})
		# 왼쪽 벽을 뚫고 나온 자리. 고무 발을 드리운 구멍에 쇠 테를 둘렀다
		k.mass(Vector3(19.4, y - 48.0, z0 - 8.0), Vector3(22.4, y + 22.0, z1 + 8.0), {"sides": "r"})
		k.block(Vector3(19.4, y - 46.0, z0 - 5.0), Vector3(20.5, y + 20.0, z1 + 5.0), Kit.M.PLAIN, {"tint": Color(0.012, 0.014, 0.013), "takes": false})
		for q in [[y - 48.0, y - 43.0, z0 - 8.0, z1 + 8.0], [y + 17.0, y + 22.0, z0 - 8.0, z1 + 8.0], [y - 43.0, y + 17.0, z0 - 8.0, z0 - 3.4], [y - 43.0, y + 17.0, z1 + 3.4, z1 + 8.0]]:
			k.block(Vector3(19.4, float(q[0]), float(q[2])), Vector3(22.4, float(q[1]), float(q[3])), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.5, "wear": 0.5, "r": 0.5, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
		k.close()
	# 합쳐지는 판. 뒤와 앞의 두 줄이 비스듬히 들어온다
	var m: int = k.mass(Vector3(1834.0, JOIN - 1.6, -602.0), Vector3(TRUNK.y, JOIN + 4.0, -294.0), {"sides": "t", "tol": 4.0, "hollow": true})
	k.close()
	c.spur(m, Vector2(1838.0, -578.0), Vector2(2010.0, -452.0), JOIN, 20.0)
	c.spur(m, Vector2(1880.0, -318.0), Vector2(2026.0, -420.0), JOIN, 20.0)
	c.rollers(TRUNK.x, TRUNK.y, JOIN, -472.0, -400.0, {"legs": [1902.0, 2060.0, 2214.0], "foot": gy})
	k.card(-399.0)
	p.plate(Vector3(TRUNK.y - 2.0, JOIN - 12.0, -472.0), Vector3(TRUNK.y + 2.0, JOIN + 9.0, -399.0), Cool.MACHINE * 1.4, 0.5)
	k.uncard()
	# 줄 위에 남은 짐. 두셋씩 붙어 선 채로 멈춰 있다
	var d: RandomNumberGenerator = c.dice(Vector3(3.0, 5.0, 7.0))
	for e in [[0, 196.0, 40.0, 26.0], [0, 240.0, 44.0, 32.0], [0, 640.0, 46.0, 30.0], [0, 688.0, 40.0, 22.0], [0, 732.0, 42.0, 36.0], [0, 1010.0, 48.0, 28.0],
			[1, 96.0, 44.0, 30.0], [1, 468.0, 38.0, 24.0], [1, 512.0, 46.0, 36.0], [1, 1056.0, 44.0, 32.0], [1, 1106.0, 48.0, 24.0],
			[2, 344.0, 42.0, 22.0], [2, 392.0, 46.0, 32.0], [2, 846.0, 34.0, 28.0], [2, 1318.0, 44.0, 26.0], [2, 1366.0, 40.0, 34.0]]:
		var l: Array = LINES[int(e[0])]
		_box(float(e[1]), float(l[0]), float(l[1]) + 5.0, float(l[2]) - 5.0, float(e[2]), float(e[3]), d)
	for e in [[2212.0, 40.0, 30.0], [2166.0, 38.0, 22.0], [2098.0, 46.0, 34.0], [2050.0, 40.0, 26.0]]:
		_box(float(e[0]), JOIN, -460.0, -412.0, float(e[1]), float(e[2]), d)
	# 활송대의 아래 끝에 밀려 서 있는 짐. 비탈을 따라 기울어 있다
	for e in [[0, 0.93, 42.0, 26.0], [0, 0.862, 46.0, 32.0], [1, 0.90, 44.0, 28.0], [2, 0.90, 40.0, 24.0], [2, 0.80, 42.0, 34.0], [1, 0.34, 44.0, 26.0]]:
		_slid(LINES[int(e[0])], float(e[1]), float(e[2]), float(e[3]), d)

# 활송대에 걸린 상자. 비탈과 나란히 기울어서 옆면과 윗면이 화면과 어긋나므로, 앞을 보는 그림 한 장에 담는다
func _slid(l: Array, t: float, w: float, h: float, d: RandomNumberGenerator) -> void:
	var a := Vector2(float(l[3]) - 4.0, float(l[0]) + 2.0)
	var b := Vector2(float(l[4]), JOIN + 1.0)
	var dir: Vector2 = (b - a).normalized()
	var q: Vector2 = a.lerp(b, t) + Vector2(dir.y, -dir.x) * (h * 0.5 + 0.6)
	var tint: Color = _paper(d)
	k.card(float(l[2]) - 6.0)
	k.put(Kit.S.BOX, Vector3(q.x, q.y, (float(l[1]) + float(l[2])) * 0.5), Vector3(w * 0.5, h * 0.5, 16.0), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, rad_to_deg(atan2(dir.y, dir.x))), "tint": tint, "r": 0.6, "b": Vector4(0.15, 0.0, 0.0, 0.0), "takes": true, "seed": int(q.x) % 97})
	k.uncard()

func _paper(d: RandomNumberGenerator) -> Color:
	return [Color(0.235, 0.196, 0.146), Color(0.180, 0.194, 0.184), Color(0.212, 0.186, 0.146)][d.randi() % 3] * d.randf_range(0.8, 1.05)

# 굴림대에 얹힌 상자 하나. 테이프를 붙인 자리가 앞면 가운데로 지난다
func _box(x: float, y: float, z0: float, z1: float, w: float, h: float, d: RandomNumberGenerator) -> void:
	var tint: Color = _paper(d)
	k.mass(Vector3(x - w * 0.5, y - h, z0), Vector3(x + w * 0.5, y - 0.2, z1), {"sides": "lrtb"})
	k.block(Vector3(x - w * 0.5, y - h, z0), Vector3(x + w * 0.5, y - 0.2, z1), Kit.M.PLAIN, {"tint": tint, "r": 0.6, "b": Vector4(0.15, 0.0, 0.0, 0.0), "takes": true, "seed": int(x) % 97})
	k.block(Vector3(x - w * 0.5 + 0.3, y - h * 0.62, z1 - 0.4), Vector3(x + w * 0.5 - 0.3, y - h * 0.52, z1), Kit.M.PLAIN, {"tint": tint * 1.5, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": false})
	k.close()

# ── 계근대 ─────────────────────────────────────────────────

func _weigh() -> void:
	var a: float = SCALE_X.x
	var b: float = SCALE_X.y
	# 바닥과 같은 높이로 묻은 쇠판. 한 장의 길이가 78 이고 이음매가 검다
	k.reopen(ground)
	k.block(Vector3(a - 5.0, gy - 0.5, -676.0), Vector3(b + 5.0, gy + 1.0, -188.0), Kit.M.PLAIN, {"tint": Color(0.018, 0.020, 0.019), "takes": false})
	var z: float = -190.0
	var d: RandomNumberGenerator = c.dice(Vector3(a, 0.0, b))
	while z > -676.0:
		var far: float = maxf(z - 78.0, -676.0)
		for e in [[a, (a + b) * 0.5 - 0.8], [(a + b) * 0.5 + 0.8, b]]:
			k.block(Vector3(float(e[0]), gy - 1.5, far + 1.2), Vector3(float(e[1]), gy + 0.4, z), Kit.M.PLAIN, {"tint": Color(0.072, 0.084, 0.078) * d.randf_range(0.78, 1.18), "r": 0.3, "b": Vector4(0.0, 0.0, 0.0, 1.0), "seed": int(d.randi() & 255), "takes": true})
		z -= 78.0
	k.close()
	# 바퀴가 벗어나지 않게 두 옆에 놓은 낮은 턱
	for e in [[a - 13.0, a - 6.0], [b + 6.0, b + 13.0]]:
		k.solid(Vector3(float(e[0]), gy - 11.0, -636.0), Vector3(float(e[1]), gy - Cool.SOLE, -206.0), Kit.M.PAINT, {"tint": Color(0.082, 0.094, 0.088), "wear": 0.5, "r": 2.4, "b": Vector4(0.7, 0.0, 0.0, 0.5)}, {"sides": "tlr"})
	# 무게를 알리는 숫자판. 계근대를 내려오는 운전수가 보는 쪽에 서 있다
	c.post(DIAL, 456.0, gy - Cool.SOLE, -372.0, 3.0, Cool.MACHINE * 1.3)
	k.card(-360.0)
	p.plate(Vector3(DIAL - 12.0, gy - 3.0, -384.0), Vector3(DIAL + 12.0, gy - Cool.SOLE, -360.0), Cool.MACHINE * 1.2, 0.6)
	k.uncard()
	k.solid(Vector3(DIAL - 54.0, 416.0, -382.0), Vector3(DIAL + 54.0, 458.0, -364.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.2, "wear": 0.3, "r": 1.4, "b": Vector4(0.6, 0.0, 0.0, 0.0)}, {"sides": "lrt"})
	k.card(-363.0)
	k.block(Vector3(DIAL - 49.0, 421.0, -364.4), Vector3(DIAL + 49.0, 453.0, -363.4), Kit.M.PLAIN, {"tint": Color(0.010, 0.012, 0.012), "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": false})
	k.uncard()
	c.seven("00000", Vector3(DIAL - 40.0, 427.0, -363.2), 20.0, Color(0.50, 0.92, 0.74), 1.1)

# 계근대의 네 받침에서 내려온 신호선이 바닥 밑의 함 하나로 모이고, 거기서 계근실로 간다
func _cells() -> void:
	var foot: float = gy + 66.0
	var mid: float = (SCALE_X.x + SCALE_X.y) * 0.5 + 6.0
	_in("low")
	k.card(-17.0)
	p.cabinet(Vector3(mid - 15.0, foot + 12.0, -26.0), Vector3(mid + 15.0, foot + 34.0, -17.0), Cool.MACHINE * 2.0)
	for e in [[SCALE_X.x + 12.0, -9.0], [SCALE_X.x + 30.0, -4.0], [SCALE_X.y - 34.0, 3.0], [SCALE_X.y - 10.0, 8.0]]:
		var x: float = float(e[0])
		var q: float = mid + float(e[1])
		c.dull(Vector3(x, foot - 2.0, -20.0), Vector3(x, foot + 5.0, -20.0), 1.1)
		c.dull(Vector3(x, foot + 5.0, -20.0), Vector3(q, foot + 8.0, -20.0), 1.1)
		c.dull(Vector3(q, foot + 8.0, -20.0), Vector3(q, foot + 13.0, -20.0), 1.1)
	c.dull(Vector3(mid + 15.0, foot + 27.0, -21.0), Vector3(SIDE - 60.0, foot + 27.0, -21.0), 1.3)
	c.dull(Vector3(SIDE - 60.0, foot + 27.0, -21.0), Vector3(SIDE - 60.0, foot - 2.0, -21.0), 1.3)
	k.uncard()

# ── 계근실 ─────────────────────────────────────────────────

func _hut() -> void:
	var gap := Rect2(2872.0, 508.0, 80.0, 50.0)
	var a: float = HUT.position.x
	var b: float = HUT.end.x
	c.desk_room(gap, HUT_Z, gy, {"group": G.HUT, "power": 70.0, "deep": 104.0, "left": gap.position.x - a - 8.0, "right": 56.0})
	c.sash(gap.position.x, gap.end.x, gap.position.y, gap.end.y, HUT_Z, [2908.0], [], {"wide": 4.0, "deep": 6.0})
	c.panels([a, 2962.0, b], HUT.position.y, gy, HUT_Z, [gap], {"tint": Cool.PANEL * 0.92, "foot": 16.0, "thick": 12.0})
	k.solid(Vector3(a, HUT.position.y, WALL), Vector3(a + 6.0, gy, HUT_Z - 1.6), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.9, "b": Vector4(0.25, 0.0, 0.0, 0.0), "seed": 91, "takes": true}, {"sides": "l"})
	k.solid(Vector3(a - 4.0, HUT.position.y - 5.0, WALL), Vector3(b, HUT.position.y + 4.0, HUT_Z + 4.0), Kit.M.PLAIN, {"tint": Cool.MACHINE * 0.9, "takes": false}, {"sides": "tl"})
	# 계근대 쪽으로 난 문. 숫자판을 보러 드나든다
	k.mass(Vector3(a - 2.6, gy - 92.0, -340.0), Vector3(a, gy - Cool.SOLE, -290.0), {"sides": "l"})
	k.block(Vector3(a - 1.4, gy - 92.0, -340.0), Vector3(a, gy - Cool.SOLE, -290.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.034, 0.032), "takes": false})
	k.block(Vector3(a - 2.6, gy - 88.0, -336.0), Vector3(a - 0.4, gy - 2.0, -294.0), Kit.M.PLAIN, {"tint": Cool.PANEL * 1.25, "b": Vector4(0.4, 0.0, 0.0, 0.0), "seed": 92, "takes": true})
	k.block(Vector3(a - 2.7, gy - 78.0, -326.0), Vector3(a - 1.0, gy - 52.0, -304.0), Kit.M.PLAIN, {"tint": Color(0.300, 0.350, 0.325), "b": Vector4(0.8, 0.0, 0.0, 0.0), "takes": false})
	k.close()
	# 지붕에 얹은 배전함과 벽을 타고 내려온 관
	p.conduit(Vector3(2966.0, HUT.position.y - 4.0, HUT_Z + 2.0), Vector3(2966.0, 566.0, HUT_Z + 2.0), 1.6)

# ── 검수를 기다리는 짐 ───────────────────────────────────────

func _waiting() -> void:
	# 첫 문 옆의 낮은 랙
	c.rack_run([44.0, 130.0, 226.0], gy, 330.0, -560.0, [600.0, 538.0, 474.0, 410.0], _shelf_full, {"seed": 45, "back": false, "dim": 0.95, "guard": false, "kinds": [0, 1, 3, 0]})
	# 바닥의 흰 네모 속에 줄지어 세운 깔판들
	var d: RandomNumberGenerator = c.dice(Vector3(11.0, 2.0, 5.0))
	for e in [[688.0, -520.0, 0, 52.0], [742.0, -516.0, 1, 40.0], [862.0, -522.0, 0, 58.0], [700.0, -400.0, 3, 36.0], [812.0, -396.0, 0, 46.0], [866.0, -392.0, 4, 34.0], [758.0, -280.0, 0, 38.0], [974.0, -452.0, 0, 50.0], [992.0, -330.0, 1, 38.0], [1436.0, -520.0, 1, 44.0], [1326.0, -500.0, 2, 30.0]]:
		var x: float = float(e[0])
		var z: float = float(e[1])
		k.mass(Vector3(x - 22.0, gy - 5.4 - float(e[3]), z - 22.0), Vector3(x + 22.0, gy - Cool.SOLE, z + 22.0), {"sides": "lrt", "tol": 5.0})
		c.load_(int(e[2]), x - 22.0, x + 22.0, gy - Cool.SOLE, z - 22.0, z + 22.0, float(e[3]), d)
		k.close()
	c.wrapper(1196.0, gy, -300.0, 1.0)

func _shelf_full(j: int, i: int) -> float:
	return 0.7

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	var at: Array[Vector3] = c.decks(map)
	# 앞의 세 발판은 천장의 레일에 매달려 있다. 짐이 걸리면 굴림대 곁으로 밀고 다니며 손본다
	c.steel(Vector3(540.0, RAIL + 9.0, -33.0), Vector3(2070.0, RAIL + 9.0, -33.0), 9.0, 7.0, Cool.MACHINE * 1.1)
	for x in [560.0, 906.0, 1130.0, 1486.0, 1716.0, 2050.0]:
		k.card(-33.0)
		c.dull(Vector3(float(x) - 5.0, UP, -33.0), Vector3(float(x) - 5.0, RAIL, -33.0), 1.6)
		c.dull(Vector3(float(x) + 5.0, UP, -33.0), Vector3(float(x) + 5.0, RAIL, -33.0), 1.6)
		k.uncard()
	for x in [540.0, 2070.0]:
		p.chunk(Vector3(float(x) - 4.0, RAIL - 5.0, -44.0), Vector3(float(x) + 4.0, RAIL + 24.0, -22.0), Cool.MACHINE * 1.2, 0.5, 1.0)
	for i in 3:
		var rods: Array = [at[i].x + 26.0, at[i].y - 26.0]
		c.hung(at[i].x, at[i].y, at[i].z, RAIL + 31.0, rods)
		for x in rods:      # 레일을 문 도르래와, 두 봉을 잇는 앞뒤의 가로대
			k.card(-30.0)
			p.plate(Vector3(float(x) - 8.0, RAIL + 4.0, -45.0), Vector3(float(x) + 8.0, RAIL + 26.0, -23.0), Cool.MACHINE * 0.9, 0.5)
			for s in [-4.6, 4.6]:
				c.disc(Vector3(float(x) + float(s), RAIL + 13.0, -22.4), 3.4, 0.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.30})
			k.block(Vector3(float(x) - 2.4, RAIL + 25.0, -70.0), Vector3(float(x) + 2.4, RAIL + 31.0, 3.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 0.8, "wear": 0.5, "r": 0.6})
			k.uncard()
	# 화물칸을 들여다보며 검수하는 발판
	c.scissor(at[3].x, at[3].y, at[3].z, gy)

func _exit() -> void:
	k.solid(Vector3(SIDE, UP, WALL), Vector3(SIDE + 6.0, gy, -16.0), Kit.M.CONCRETE, _conc(0.92, 150.0), {"sides": "l", "hollow": true})
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = ground
	dev.mount(map, NAME, -170.0, Kit.M.CONCRETE, _conc(0.92, 150.0))
	placed = dev.place(map, NAME)
	# 둘째 컨베이어의 오른쪽 끝을 덮은 고무판. 옆면 그림은 먼 왼쪽에서 비스듬히 본 것이라, 거기에 딸려 담긴 구덩이 가의 윗면이 문 밖의 등을
	# 거울처럼 되비쳐 흰 실금으로 보였다. 윗면을 따로 굽는 얇은 판을 덮으면 그 자리가 옆면 그림에서 빠진다
	var end: float = 2500.0 + Parts.WELL.x
	k.solid(Vector3(end - 7.4, gy - 1.7, Parts.WELL.z - 5.0), Vector3(end + 5.4, gy - Cool.SOLE, EDGE - 1.0), Kit.M.PLAIN, {"tint": Color(0.026, 0.029, 0.028), "b": Vector4(0.0, 0.0, 0.0, 1.0), "takes": false}, {"sides": "t", "look": "floor"})

# ── 얼룩과 글자 ────────────────────────────────────────────

func _stains() -> void:
	const PAINT_W: Color = Color(0.300, 0.330, 0.310)
	k.letters("ship", Vector3(2475.0, 268.0, WALL - 3.6), 72.0, Kit.F.WALL, PAINT_W, 0.84)
	for i in 3:
		var g: Rect2 = GATES[i][0]
		k.letters(str(i + 1), Vector3(g.position.x - 54.0 if i < 2 else 2034.0, 424.0, WALL), 44.0, Kit.F.WALL, PAINT_W, 0.80)
	c.hang_sign("wait", 860.0, 312.0, -236.0, UP, {"half": Vector2(66.0, 22.0)})
	# 검수를 기다리는 자리를 나눈 흰 선
	for x in [650.0, 782.0, 906.0]:
		k.mark(Kit.K.STRIPE, Vector3(float(x), gy, -400.0), Vector2(170.0, 2.4), Kit.F.TOP, Color(0.34, 0.36, 0.34), 0.55, Vector4.ZERO, 90.0)
	# 바퀴 자국. 트럭은 뒤로 들어와 계근대에 올라선 채로 짐을 받고, 지게차가 굴림대의 끝에서 계근대까지 오간다. 뒤의 수는 자국의 반 너비다
	for e in [[2448.0, -420.0, 262.0, 91.0, 9.0], [2529.0, -424.0, 256.0, 89.0, 9.0], [2452.0, -110.0, 74.0, 97.0, 8.0], [2530.0, -118.0, 66.0, 95.0, 8.0], [2306.0, -238.0, 128.0, 24.0, 6.0], [2284.0, -292.0, 118.0, 31.0, 6.0], [1108.0, -430.0, 190.0, 82.0, 8.0], [1190.0, -440.0, 180.0, 86.0, 8.0],
			[760.0, -190.0, 260.0, -6.0, 7.0], [1000.0, -226.0, 160.0, 14.0, 7.0], [1336.0, -262.0, 190.0, -10.0, 7.0], [410.0, -470.0, 120.0, 78.0, 7.0], [494.0, -470.0, 120.0, 84.0, 7.0], [2776.0, -330.0, 150.0, 20.0, 6.0]]:
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[4]) * 2.0), Kit.F.TOP, Color.BLACK, 0.95, Vector4(float(e[4]), 0.0, 0.0, 0.0), float(e[3]))
	# 고쳐 바른 바닥과 갈라진 금. 무거운 차가 드나드는 큰 문 앞에 몰려 있다
	for e in [[2262.0, -128.0, 66.0, 34.0, 0.92], [2690.0, -150.0, 40.0, 58.0, 0.86], [1484.0, -330.0, 74.0, 40.0, 0.9], [516.0, -132.0, 88.0, 30.0, 0.9]]:
		k.mark(Kit.K.PATCH, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Parts.CONC * float(e[4]) * 0.72, 0.85)
	for e in [[2370.0, -246.0, 120.0, 40.0, 24.0], [2600.0, -420.0, 90.0, 34.0, 70.0], [1130.0, -236.0, 130.0, 44.0, -18.0], [300.0, -210.0, 120.0, 40.0, 12.0]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 0.8, Vector4.ZERO, float(e[4]))
	# 기름. 승강대 밑과, 트럭이 서서 기다리는 자리
	for e in [[2628.0, -52.0, 40.0, 16.0, 0.7], [2330.0, -420.0, 46.0, 40.0, 0.62], [2588.0, -300.0, 20.0, 36.0, 0.55], [2492.0, -560.0, 22.0, 30.0, 0.6], [1236.0, -262.0, 30.0, 9.0, 0.5], [350.0, -300.0, 44.0, 16.0, 0.55], [1986.0, -372.0, 34.0, 12.0, 0.6]]:
		k.mark(Kit.K.OIL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, float(e[4]))
	# 문 밑으로 들이친 빗물이 마르고 있는 자리
	for e in [[1112.0, -586.0, 74.0, 26.0], [2218.0, -604.0, 60.0, 24.0], [2700.0, -590.0, 54.0, 30.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	# 벽을 타고 내린 물. 보와 벽이 만나는 데와 문의 함 끝에서 시작한다
	const WET: Color = Color(0.030, 0.034, 0.032)
	const RUSTY: Color = Color(0.110, 0.062, 0.030)
	for e in [[196.0, 150.0, 34.0, 118.0], [612.0, 128.0, 22.0, 160.0], [858.0, 172.0, 40.0, 140.0], [1340.0, 140.0, 20.0, 190.0], [1560.0, 120.0, 46.0, 150.0], [1836.0, 176.0, 26.0, 130.0], [2020.0, 132.0, 30.0, 170.0], [2826.0, 150.0, 22.0, 200.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), WALL), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, WET, 0.75, Vector4(5.0, 0.4, 0.0, 0.0))
	for e in [[322.0, 452.0, 7.0, 34.0], [588.0, 446.0, 6.0, 40.0], [1002.0, 440.0, 7.0, 46.0], [1298.0, 436.0, 6.0, 40.0], [2150.0, 330.0, 8.0, 110.0], [2798.0, 340.0, 7.0, 120.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), WALL), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, RUSTY, 0.6, Vector4(4.0, 0.2, 0.0, 0.0))
	# 지게차가 들이받은 자국과, 바닥에서 올라온 물기
	for e in [[812.0, 552.0, 46.0, 20.0], [980.0, 540.0, 26.0, 34.0], [1328.0, 546.0, 30.0, 26.0], [1620.0, 560.0, 60.0, 16.0], [2060.0, 540.0, 34.0, 36.0], [2822.0, 536.0, 20.0, 30.0]]:
		k.mark(Kit.K.SCUFF, Vector3(float(e[0]), float(e[1]), WALL + 1.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.070, 0.074, 0.070), 0.75)
	for e in [[250.0, 578.0, 70.0, 26.0], [1480.0, 574.0, 84.0, 30.0], [1960.0, 580.0, 60.0, 24.0]]:
		k.mark(Kit.K.DAMP, Vector3(float(e[0]), float(e[1]), WALL + 1.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 0.85)
	# 두 끝 벽
	k.mark(Kit.K.RUN, Vector3(20.0, 210.0, -430.0), Vector2(34.0, 190.0), Kit.F.SIDE, WET, 0.75, Vector4(5.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(20.0, 250.0, -128.0), Vector2(18.0, 170.0), Kit.F.SIDE, WET, 0.70, Vector4(6.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.DAMP, Vector3(20.0, 566.0, -330.0), Vector2(80.0, 40.0), Kit.F.SIDE, Color.BLACK, 0.8)
	k.mark(Kit.K.RUN, Vector3(SIDE, 200.0, -420.0), Vector2(40.0, 210.0), Kit.F.SIDE, WET, 0.75, Vector4(5.0, 0.4, 0.0, 0.0))

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	c.fill(-200.0, 3400.0, 150.0, 0.37, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
	# 큰 문 밖, 길 건너 건물 뒤의 높은 등. 건물의 지붕을 넘어 문 밑으로 들어와 문의 모양 그대로 바닥에 깔린다
	k.rect_light(Vector3(3900.0, -700.0, -3600.0), Vector3(40.0, 0.0, 0.0), Vector3(0.0, 30.0, 0.0), Vector3(-1425.0, 1200.0, 2960.0), Cool.WHITE, 11200.0, 30.0, 52.0, G.ROAD)
	# 길 건너 건물의 셔터 위에 달린 등
	k.rect_light(Vector3(2170.0, HEAD + 14.0, -1930.0), Vector3(40.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.0), Vector3(0.0, 1.0, 0.16), Cool.WHITE, 34.0, 60.0, 86.0, G.ROAD)
	k.rect_light(Vector3(2800.0, HEAD + 14.0, -1930.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.0), Vector3(0.0, 1.0, 0.16), Cool.WHITE, 22.0, 60.0, 86.0, G.ROAD)
	# 첫 문의 틈으로 한 줄 새는 빛과, 둘째 문의 틈으로 낮게 비치는 트럭의 앞등
	k.rect_light(Vector3(455.0, 589.0, -704.0), Vector3(82.0, 0.0, 0.0), Vector3(0.0, 8.0, 0.0), Vector3(0.0, 0.05, 1.0), Cool.WHITE, 22.0, 60.0, 86.0, G.SLIT)
	k.rect_light(Vector3(1180.0, 470.0, -1360.0), Vector3(70.0, 0.0, 0.0), Vector3(0.0, 12.0, 0.0), Vector3(-0.05, 0.075, 1.0), Cool.WHITE, 1150.0, 24.0, 44.0, G.SLIT)
	# 활송대와 합쳐지는 판 위의 형광등
	c.batten(Vector3(1650.0, -8.0, -520.0), 74.0, 72.0, Vector3(0.10, 0.94, -0.10), UP, {"group": G.TUBE, "inner": 48.0, "outer": 76.0})
	# 큰 문 앞에 매단 형광등 둘. 하나는 꺼졌다. 켜진 것이 막의 글자를 왼쪽에서 비춘다
	c.batten(Vector3(2356.0, 66.0, -430.0), 80.0, 150.0, Vector3(0.10, 0.70, -0.72), UP, {"group": G.GATE, "inner": 40.0, "outer": 70.0})
	c.batten(Vector3(2662.0, 66.0, -430.0), 80.0, 0.0, Vector3(0.0, 0.70, -0.72), UP, {"group": G.GATE})
	# 작은 문 둘의 형광등. 함의 앞을 비추고 막에는 조금만 닿는다
	c.wall_tube(Vector3(455.0, 322.0, WALL + 62.0), 52.0, WALL, 18.0, {"group": G.TUBE, "feed": 40.0, "way": Vector3(0.0, 0.90, -0.44)})
	c.wall_tube(Vector3(1150.0, 302.0, WALL + 62.0), 60.0, WALL, 24.0, {"group": G.TUBE, "feed": 40.0, "way": Vector3(0.0, 0.90, -0.44)})
	# 들어온 문 위의 등
	k.kind = Kit.LENS
	k.solid(Vector3(24.0, 486.0, -208.0), Vector3(27.0, 491.0, -184.0), Kit.M.LAMP, {"tint": Cool.TUBE, "b": Vector4(5.0, 0.0, 0.0, 0.0)}, {"sides": "r"})
	k.kind = Kit.SOLID
	k.rect_light(Vector3(33.0, 492.0, -196.0), Vector3(0.0, 0.0, 11.0), Vector3(2.4, 0.0, 0.0), Vector3(0.30, 0.95, 0.06), Cool.WHITE, 110.0, 66.0, 88.0, G.ENTRY)
