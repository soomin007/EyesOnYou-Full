extends RefCounted

# 냉각동의 첫 방(2막). 바깥 공기를 들이는 흡기 회랑이다. 요원은 이리로 시설의 속에 들어선다.
# 왼쪽은 벽 하나가 통째로 흡기 댐퍼인 높은 홀, 가운데는 그 공기를 거르는 필터 벽, 오른쪽은 거른 공기를 모아 보내는 송풍실과 나가는 문이다.
# 공기가 가는 길이 곧 방의 차례다. 댐퍼로 들어와 회랑을 지나 필터에 빨려 들고, 필터 묶음 사이의 가지를 타고 올라가 천장의 덕트에 모인다. 가지가 모일 때마다 덕트가 굵어지고, 끝에서 송풍실로 들어간다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWater._cooling_intake)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.
# 주된 빛은 바깥 마당의 투광등이다. 열린 댐퍼로 들어와 바닥에 가로 줄무늬로 눕는다. 나머지는 필터를 가는 자리의 형광등과 송풍실의 형광등뿐이다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const OUT: float = -590.0           # 건물의 바깥 면
const LOUVER: float = -560.0        # 댐퍼 날개의 축이 지나는 깊이
const FILTER: float = -330.0        # 필터를 끼운 벽의 앞면
const HOUSE: float = -118.0         # 송풍실의 앞벽. 회랑으로 나와 있는 큰 칸이다
const FANS: float = -640.0          # 송풍기가 박힌 벽의 앞면
const UP: float = -300.0            # 짓는 가장 높은 곳. 요원이 뛰어오르면 카메라도 오르므로 천장 위까지 채운다
const HALL: float = 16.0            # 흡기 홀의 천장
const ROOF: float = 104.0           # 필터 앞 회랑의 천장
const SUN: Vector3 = Vector3(-120.0, -578.0, -1800.0)      # 마당의 투광등

# 송풍기의 축. 두 줄 세 칸이다. 셋째 수는 초당 도는 각도(라디안)이고 하나는 멎어 있다
const WHEELS: Array = [[2292.0, 256.0, 3.1], [2436.0, 256.0, 2.7], [2580.0, 256.0, 3.4], [2292.0, 400.0, 2.9], [2436.0, 400.0, 0.0], [2580.0, 400.0, 3.2]]
const WHEEL_R: float = 60.0
const CELL_R: Vector2 = Vector2(72.0, 72.0)                 # 송풍기 한 칸의 반 크기
const SIDE: float = 2190.0                                  # 송풍실의 왼쪽 옆벽. 덕트가 이리로 들어온다
const GLASS: Rect2 = Rect2(2236.0, 178.0, 348.0, 406.0)     # 송풍실 앞벽의 유리 칸막이
const GLINT: Array = [Vector3(2560.0, 180.0, HOUSE + 1.0), Vector3(2456.0, 346.0, HOUSE + 1.0)]      # 유리에 비친 형광등 줄의 두 끝

# 빛 묶음(비트)
enum G { KEY = 1, FILTER = 2, FAN = 4, YARD = 8, DOOR = 16, DUCT = 32, LOW = 64, FILL = 128, CELL = 256, PLAIN = 512, ENTRY = 1024, GLINT = 2048 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_cooling", 0)
var gy: float = MapData.ground_y(map)
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.PLAIN ^ G.GLINT, "fog_lights": G.YARD | G.LOW,
		"fog": 0.00062, "fog_g": 0.42, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"sky": {"scale": 2.0, "spp": 16, "fog": 0.0, "fog_lights": 0, "clean": [], "far": 110000.0, "together": 1.0},
		"far": {"scale": 2.2, "spp": 96, "lens": 2.0, "focus": -900.0, "far": 40000.0, "together": 0.011, "fog": 0.00022, "fog_lights": 0, "lights": G.KEY | G.YARD},
		"mid": {"scale": 1.8, "spp": 80, "lens": 1.0, "focus": -300.0},
		"near": {"scale": 1.75, "spp": 72},
		"low": {"scale": 1.3, "spp": 64},
		"fan": {"spp": 160, "lights": G.PLAIN},      # 도는 그림이라 고른 빛 아래에서 굽는다
	}

func beams() -> Array:
	return [
		{"name": "cell", "from": Vector3(1330.0, 352.0, -322.0), "to": Vector3(1236.0, 600.0, -150.0), "wide": 9.0, "stop": -330.0, "fog": 0.0240, "fog_lights": G.CELL, "behind": -150.0, "eye": 1283.0, "order": [[-150.0, 1.0]]},
		# 송풍실의 유리에 비친 형광등. 유리는 그릴 것이 없어서, 유리가 선 깊이에 곧은 빛줄기를 비스듬히 걸쳐 놓는다. 창틀이 그 위에 그려져 유리에 비친 것으로 읽힌다
		{"name": "glint", "from": GLINT[0], "to": GLINT[1], "wide": 5.0, "near": HOUSE + 12.0, "stop": HOUSE - 10.0, "behind": HOUSE - 30.0, "fog": 0.0300, "fog_lights": G.GLINT, "order": [[HOUSE - 20.0, 1.0]], "soft": [4.0, 70.0, 8.0]},
	]

func rig() -> Dictionary:
	var moves: Array = []
	for e in WHEELS:
		moves.append({"sprite": "fan", "at": [float(e[0]), float(e[1])], "spin": float(e[2])})
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": moves}

func spots() -> Dictionary:
	var first := Vector2(float(WHEELS[0][0]), float(WHEELS[0][1]))
	var moves: Array = []
	for e in WHEELS:
		moves.append([float(e[0]) - first.x, float(e[1]) - first.y])
	return {"fan": {"at": [first.x, first.y], "moves": moves}}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Cool.new(kit)
	_outside()
	_in("mid")
	_intake()
	_fans()
	_in("near")
	ground = p.ground(map, FANS, EDGE, {"drain": false, "top": {"b": Vector4(176.0, 0.12, 0.0, 0.0)}})
	_hall()
	_filters()
	_duct()
	_house()
	_decks()
	_exit()
	_stains()
	_lights()
	c.undercroft(map, G.LOW, G.FILL, {"piers": [-40.0, 330.0, 880.0, 1240.0, 1800.0, 2330.0, 2760.0], "lamps": [[150.0, 34.0], [690.0, 44.0], [1400.0, 15.0], [1960.0, 40.0], [2560.0, 26.0]], "valves": [300.0, 1330.0, 2260.0]})
	_wheels()

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 0.95, side: float = 124.0) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(side, 96.0, 0.9, 0.7), "wear": 0.6, "r": 1.2}

# ── 바깥. 댐퍼 너머의 마당과 밤하늘 ─────────────────────────

func _outside() -> void:
	_in("far")
	# 막 1 에서 지나온 도시와 공장이 지평선에 남아 있다. 시설의 빛과 달리 낮은 하늘에 누런 기가 조금 돈다
	const FAR: float = 352.0      # 먼 것들의 밑동. 마당의 뒤 끝에 가린다. 뛰어올라 카메라가 오르면 마당의 끝이 먼 것보다 덜 올라오므로, 그 차이만큼 깊이 묻어 둔다
	var night: RefCounted = Night.new(k, gy)
	night.sky({"top": Color(0.0080, 0.0125, 0.0112), "low": Color(0.0370, 0.0500, 0.0430), "glow": Color(0.0480, 0.0420, 0.0290), "reach": 80.0, "clouds": 0.6, "horizon": 296.0})
	night.ridge(-60.0, 1340.0, FAR, 84.0, 0.975, {"mist": 74.0})
	night.city(-60.0, 1340.0, FAR, 60.0, 108.0, 0.95, {"lit": 0.05, "power": 0.10, "seed": 4, "mist": 104.0})
	night.works(60.0, 420.0, FAR, 202.0, 0.93, {"tanks": 2, "stacks": 2, "columns": 2, "sparks": 5, "seed": 11, "mist": 104.0})
	night.mirror(-3400.0, 4600.0, 640.0, -9000.0, 0.4, 0)      # 젖은 마당에 비치는 하늘
	_in("far")
	k.solid(Vector3(-3400.0, 640.0, -7400.0), Vector3(4600.0, 700.0, OUT - 60.0), Kit.M.ASPHALT, {"tint": Color(0.027, 0.0285, 0.028), "b": Vector4(0.5, 0.6, 0.30, 0.12), "r": 0.6}, {"sides": "t", "look": "yard"})      # 댐퍼를 비추는 등 바로 밑이라 그대로 두면 눈밭처럼 희다. 검게 칠하고 look 의 yard 로 밝은 데를 누른다
	var dark: Dictionary = {"tint": Color(0.110, 0.118, 0.115), "takes": false}
	# 냉각탑. 서버동에서 데워진 물이 관 두 줄로 건너와 여기서 식는다
	c.tower(120.0, 744.0, 196.0, 640.0, -2900.0, -3500.0, 3, Color(0.120, 0.128, 0.124))
	for y in [356.0, 396.0]:
		k.bar(Kit.S.CYL, Vector3(740.0, float(y), -3060.0), Vector3(1090.0, float(y), -3960.0), 13.0, 13.0, Kit.M.PLAIN, {"tint": Color(0.150, 0.158, 0.152), "takes": false})
	k.bar(Kit.S.BOX, Vector3(880.0, 340.0, -3420.0), Vector3(880.0, 640.0, -3420.0), 7.0, 7.0, Kit.M.PLAIN, dark)
	# 마당 건너의 서버동. 창이 띄엄띄엄 켜져 있다
	k.solid(Vector3(1010.0, 60.0, -4600.0), Vector3(3200.0, 640.0, -3900.0), Kit.M.PLAIN, dark, {"sides": "l"})
	for e in [[1090.0, 96.0, 150.0], [1290.0, 60.0, 150.0], [1580.0, 110.0, 250.0], [1790.0, 70.0, 150.0]]:
		k.block(Vector3(float(e[0]), float(e[2]), -3900.0), Vector3(float(e[0]) + float(e[1]), float(e[2]) + 22.0, -3896.0), Kit.M.GLOW, {"tint": Cool.TUBE, "b": Vector4(0.30, 0.0, 0.0, 0.0)})
	# 마당의 등주 둘. 가까운 것은 머리가 화면 밖에 있고, 먼 것은 켜진 머리가 보인다
	k.bar(Kit.S.CYL, Vector3(SUN.x, SUN.y, SUN.z - 30.0), Vector3(SUN.x, 640.0, SUN.z - 30.0), 7.0, 7.0, Kit.M.PLAIN, dark)
	k.bar(Kit.S.CYL, Vector3(900.0, -50.0, -2330.0), Vector3(900.0, 640.0, -2330.0), 6.0, 6.0, Kit.M.PLAIN, dark)
	p.flood(Vector3(896.0, -28.0, -2300.0), Vector3(640.0, 640.0, -1750.0), Vector2(58.0, 36.0), 1500.0, 30.0, 52.0, G.YARD, Cool.WHITE)
	k.rect_light(Vector3(872.0, 52.0, -2330.0), Vector3(20.0, 0.0, 0.0), Vector3(0.0, 16.0, 0.0), Vector3(-0.54, 0.34, -0.77).normalized(), Cool.WHITE, 520.0, 24.0, 58.0, G.YARD)      # 같은 등주에서 냉각탑 쪽을 비추는 등

# ── 흡기 댐퍼 벽 ───────────────────────────────────────────

const HEAD: float = 86.0       # 댐퍼의 윗단과 아랫단
const SILL: float = 528.0

func _intake() -> void:
	var w: Dictionary = _conc()
	for e in [[-400.0, 330.0], [378.0, 872.0], [920.0, 1082.0]]:
		k.mass(Vector3(float(e[0]), SILL - 2.0, OUT), Vector3(float(e[1]), gy, -536.0), {"sides": "t", "look": "yard"})
		k.block(Vector3(float(e[0]), SILL, OUT), Vector3(float(e[1]), gy, -536.0), Kit.M.CONCRETE, w)
		k.block(Vector3(float(e[0]), SILL - 2.0, OUT), Vector3(float(e[1]), SILL + 3.0, -534.6), Kit.M.PLAIN, Cool.DULL)      # 턱을 덮은 검은 물끊기 철판. 맨 콘크리트면 바깥 빛에 하얗게 타서 밟을 수 있는 턱으로 보인다
		k.close()
		k.solid(Vector3(float(e[0]), HALL - 1.5, OUT), Vector3(float(e[1]), HEAD, -542.0), Kit.M.CONCRETE, w, {"sides": "b"})
	for e in [[330.0, 378.0], [872.0, 920.0], [1082.0, 1100.0]]:
		k.solid(Vector3(float(e[0]), HALL - 1.5, OUT), Vector3(float(e[1]), gy, -508.0), Kit.M.CONCRETE, _conc(1.0, 1000.0), {"sides": "lr"})
	# 왼쪽 칸은 닫혀 있고, 가운데는 활짝, 오른쪽은 반쯤 열려 있다
	# 열린 칸은 날개의 앞 끝이 조금 들려 있다. 눈에는 어두운 날개만 보이고, 빛을 받은 윗면은 보이지 않는다
	c.louver(-160.0, 326.0, HEAD, SILL, LOUVER, 84.0, {"pitch": 44.2, "chord": 47.0, "posts": [10.0, 170.0], "link": 308.0, "stuck": {6: 34.0}})
	c.louver(382.0, 868.0, HEAD, SILL, LOUVER, -8.0, {"pitch": 44.2, "chord": 33.0, "thick": 2.2, "posts": [540.0, 712.0], "link": 850.0})
	c.louver(924.0, 1078.0, HEAD, SILL, LOUVER, 61.0, {"pitch": 44.2, "chord": 47.0, "link": 942.0})
	for x in [354.0, 896.0]:
		c.actuator(Vector3(float(x), 330.0, -508.0), -1.0, 40.0)
		p.conduit(Vector3(float(x) + 5.0, 66.0, -506.4), Vector3(float(x) + 5.0, 312.0, -506.4), 1.6)

# 흡기 홀의 껍데기. 왼쪽 끝 벽, 천장의 보, 기둥, 필터실과 나누는 벽
func _hall() -> void:
	k.solid(Vector3(-400.0, HALL, OUT), Vector3(40.0, gy, -60.0), Kit.M.CONCRETE, _conc(0.9), {"sides": "r"})
	_roof(-400.0, 1100.0, HALL, OUT)
	# 요원이 들어온 철문. 벽에 붙은 등 하나가 그 앞을 비춘다
	k.solid(Vector3(40.0, gy - 92.0, -352.0), Vector3(44.0, gy, -304.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.5, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(44.0, gy - 86.0, -347.0), Vector3(46.0, gy - 2.0, -309.0), Kit.M.PAINT, {"tint": Cool.PANEL * 1.1, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4}, {"sides": "r"})
	for x in [354.0, 896.0]:
		k.solid(Vector3(float(x) - 20.0, HALL, -508.0), Vector3(float(x) + 20.0, 66.0, -120.0), Kit.M.CONCRETE, _conc(0.8, 1000.0), {"sides": "lrb"})
	var was: int = k._p.size()
	c.steel(Vector3(40.0, 81.0, -133.0), Vector3(1100.0, 81.0, -133.0), 15.0, 13.0)
	c.steel(Vector3(226.0, 96.0, -133.0), Vector3(226.0, gy, -133.0), 17.0, 15.0)
	c.base(Vector3(226.0, gy, -133.0), 25.0, Cool.MACHINE)
	c.settle(was)
	# 필터실과 나누는 벽. 회랑 쪽은 트여 있고 그 위를 인방이 건넌다
	k.solid(Vector3(1100.0, HALL, OUT), Vector3(1160.0, gy, -180.0), Kit.M.CONCRETE, _conc(1.0, 1000.0), {"sides": "lr"})
	k.solid(Vector3(1100.0, UP, -180.0), Vector3(1160.0, ROOF + 14.0, EDGE), Kit.M.CONCRETE, _conc(0.8, 1000.0), {"sides": "lrb"})
	_roof(1160.0, 2890.0, ROOF, -800.0)
	# 댐퍼 밑의 배수로
	k.reopen(ground)
	k.block(Vector3(40.0, gy - 0.4, -532.0), Vector3(1100.0, gy + 2.0, -506.0), Kit.M.PLAIN, Cool.DULL)
	k.close()

# 천장판과 그 위. 판의 단면이 앞에 보이고, 위를 채운 것은 뒤로 물러나 있다.
func _roof(x0: float, x1: float, y: float, back: float) -> void:
	var o: Dictionary = _conc(0.62)
	o["b"] = Vector4(124.0, 96.0, 0.3, 0.0)      # 천장 밑면은 비를 맞지 않아 젖은 자리가 없다
	k.solid(Vector3(x0, y - 26.0, back), Vector3(x1, y, EDGE), Kit.M.CONCRETE, o, {"sides": "b"})
	c._core(Vector3(x0, UP, back), Vector3(x1, y - 22.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})

# ── 필터 벽 ───────────────────────────────────────────────

const CELL: float = 40.0
const ROWS: int = 9
const FOOT: float = 584.0       # 필터 밑단
const BANKS: Array = [[1190.0, 5], [1446.0, 4], [1666.0, 5]]

func _filters() -> void:
	var top: float = FOOT - CELL * float(ROWS)
	var gaps: Array = []
	for e in BANKS:
		gaps.append(Rect2(float(e[0]), top, CELL * float(e[1]), FOOT - top))
	c.panels([1160.0, 1190.0, 1390.0, 1446.0, 1606.0, 1666.0, 1866.0, 1924.0, 1990.0, 2084.0, SIDE], UP, gy, FILTER, gaps, {"foot": 14.0})
	# 필터 뒤의 맑은 공기 칸. 빼 둔 칸으로 들여다보인다
	k.block(Vector3(1160.0, top - 20.0, -480.0), Vector3(1924.0, gy, -470.0), Kit.M.PLAIN, {"tint": Cool.PANEL * 1.4, "takes": false})
	for e in BANKS:
		c.filter_bank(float(e[0]), FOOT, FILTER - 2.0, int(e[1]), ROWS, CELL, _cell.bind(float(e[0])))
	# 빼낸 헌 필터 셋이 벽에 겹쳐 기대어 있다
	for e in [[1488.0, 12.0, 12.0, 2.0], [1476.0, 19.0, 15.0, -4.0], [1514.0, 14.0, 13.0, 5.0]]:
		c.filter(Vector3(float(e[0]), gy - 19.6, FILTER + float(e[1])), 18.4, 0.95, 0.0, Quaternion(Vector3.RIGHT, deg_to_rad(float(e[2]))) * Quaternion(Vector3.BACK, deg_to_rad(float(e[3]))))

# 필터의 때와 뒤에서 비쳐 드는 빛. 왼쪽부터 갈아 끼우는 중이라 넷째 줄까지는 새것이고, 빈 칸 하나가 지금 가는 자리다.
# 빛은 필터 뒤에 켜 둔 점검등 셋에서 온다. 새 필터는 등갓처럼 환하고, 막힌 필터는 등 앞에서만 붉은 기가 돈다.
func _cell(i: int, j: int, x0: float) -> Vector2:
	var at := Vector2(x0 + CELL * (float(i) + 0.5), FOOT - CELL * (float(ROWS - j) - 0.5))
	var lit: float = 0.0
	for e in [[1262.0, 330.0, 1.0, 24000.0], [1510.0, 300.0, 0.50, 5000.0], [1800.0, 460.0, 0.34, 5000.0]]:
		lit += float(e[2]) / (1.0 + (at - Vector2(float(e[0]), float(e[1]))).length_squared() / float(e[3]))
	if at.x < 1310.0 or (at.x < 1350.0 and j < 3):
		return Vector2(0.02 + 0.03 * float((i * 5 + j * 3) % 4), 0.42 * lit)
	if at.x < 1350.0 and j == 3:
		return Vector2(-1.0, 0.0)
	return Vector2(clampf(0.62 + 0.10 * sin(at.x * 0.021 + float(j) * 1.7) + 0.08 * sin(float(j) * 2.9 + at.x * 0.05) + 0.022 * float(j), 0.0, 1.0), 0.9 * lit)

# ── 덕트 ──────────────────────────────────────────────────

const AXIS: Vector2 = Vector2(162.0, -262.0)      # 덕트의 가운데 줄이 지나는 높이와 깊이
const DROP: float = 338.0                         # 송풍실로 들어가는 높이

func _duct() -> void:
	# 첫 가지가 그대로 꺾여 덕트의 머리가 되고, 가지가 모일 때마다 굵어진다
	for e in [[1418.0, 396.0], [1636.0, 430.0], [1895.0, 470.0]]:
		c.intake_box(float(e[0]), 25.0, float(e[1]), float(e[1]) + 74.0, FILTER, -234.0)
	c.duct([Vector3(1418.0, 396.0, AXIS.y), Vector3(1418.0, AXIS.x, AXIS.y), Vector3(1560.0, AXIS.x, AXIS.y)], 20.0, {"hang": [1512.0], "top": ROOF})
	c.reducer(1560.0, 1610.0, AXIS.x, AXIS.y, 20.0, 34.0)
	c.duct([Vector3(1636.0, 430.0, AXIS.y), Vector3(1636.0, AXIS.x, AXIS.y)], 18.0)
	c.duct([Vector3(1610.0, AXIS.x, AXIS.y), Vector3(1800.0, AXIS.x, AXIS.y)], 34.0, {"hang": [1782.0], "top": ROOF})
	c.reducer(1800.0, 1854.0, AXIS.x, AXIS.y, 34.0, 53.0)
	c.duct([Vector3(1895.0, 470.0, AXIS.y), Vector3(1895.0, AXIS.x, AXIS.y)], 18.0)
	# 다 모인 굵은 덕트가 한 번 내려앉아 송풍실의 옆벽으로 들어간다
	c.duct([Vector3(1854.0, AXIS.x, AXIS.y), Vector3(2016.0, AXIS.x, AXIS.y), Vector3(2016.0, DROP, AXIS.y), Vector3(SIDE, DROP, AXIS.y)], 53.0, {"hang": [1868.0], "top": ROOF, "wall": true})
	# 가지마다의 차압계를 모은 제어반. 전선관은 덕트 뒤로 올라가 천장으로 들어간다
	for x in [2078.0, 2088.0]:
		p.conduit(Vector3(float(x), ROOF, FILTER + 2.4), Vector3(float(x), 496.0, FILTER + 2.4), 1.7)
	p.cabinet(Vector3(2062.0, 494.0, FILTER - 2.0), Vector3(2122.0, 588.0, FILTER + 26.0), Cool.PANEL * 0.9)
	k.card(FILTER + 26.0)
	for i in 3:
		c.gauge(Vector3(2077.0 + 15.0 * float(i), 509.0, FILTER + 26.0), 6.2, [-62.0, 18.0, 54.0][i])
		c.pilot(Vector3(2077.0 + 15.0 * float(i), 521.0, FILTER + 26.4), i > 0)
	k.uncard()
	k.solid(Vector3(2058.0, 588.0, FILTER), Vector3(2126.0, gy, FILTER + 29.0), Kit.M.CONCRETE, _conc(0.8, 0.0), {"sides": "lr"})

# ── 송풍실. 회랑으로 나와 앉은 큰 칸 ──────────────────────────

func _house() -> void:
	var m: int = k.masses.size()
	c.panels([SIDE + 1.0, GLASS.position.x, 2352.0, 2468.0, GLASS.end.x, 2700.0], UP, gy, HOUSE, [GLASS], {"foot": 16.0, "tint": Cool.PANEL * 0.92})
	var a: Vector2 = GLASS.position
	var b: Vector2 = GLASS.end
	k.face(m, "r", Vector3(a.x - 40.0, a.y, HOUSE - 41.6), Vector3(a.x, b.y, HOUSE - 1.6))
	k.face(m, "l", Vector3(b.x, a.y, HOUSE - 41.6), Vector3(b.x + 40.0, b.y, HOUSE - 1.6))
	k.face(m, "b", Vector3(a.x, a.y - 40.0, HOUSE - 41.6), Vector3(b.x, a.y, HOUSE - 1.6))
	k.face(m, "t", Vector3(a.x, b.y, HOUSE - 41.6), Vector3(b.x, b.y + 16.0, HOUSE - 1.6))
	k.reopen(m)
	k.block(Vector3(a.x, b.y - 0.6, HOUSE - 41.6), Vector3(b.x, b.y + 1.0, HOUSE - 1.6), Kit.M.PLAIN, Cool.DULL)      # 유리벽의 턱에 덮은 검은 고무. 바로 위의 등을 받아 희게 타면 밟는 턱으로 보인다
	k.close()
	# 왼쪽 옆벽. 뒤쪽은 필터 벽 뒤에 가려 있다
	k.solid(Vector3(SIDE, ROOF, FILTER), Vector3(SIDE + 14.0, gy, HOUSE - 1.6), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.84, "b": Vector4(0.25, 0.0, 0.0, 0.0), "seed": 73, "takes": true}, {"sides": "l"})
	k.block(Vector3(SIDE, UP, -800.0), Vector3(SIDE + 14.0, gy, FILTER), Kit.M.PLAIN, Cool.DULL)
	# 맨 왼쪽 한 짝은 사람이 드나드는 유리문이다
	c.sash(a.x, b.x, a.y, b.y, HOUSE, [2304.0, 2444.0], [[a.x, 2304.0, 486.0]])
	p.plate(Vector3(2293.0, 520.0, HOUSE + 2.0), Vector3(2296.0, 542.0, HOUSE + 6.0), Cool.SHEET * 0.8, 0.4)
	# 유리에 비친 줄을 만드는 등. 안개만 비춘다. 등 곁은 원뿔 밖으로도 빛이 번져 뿌여므로, 창 위의 벽 앞에 달아 번진 데가 벽 그림에 가리게 한다
	var way: Vector3 = ((GLINT[1] as Vector3) - (GLINT[0] as Vector3)).normalized()
	for e in [[0.0, 5.0], [19.0, 1.6]]:      # 관 두 줄짜리 등이라 굵은 줄 곁에 가는 줄이 하나 더 비친다
		k.rect_light((GLINT[0] as Vector3) - way * 78.0 + Vector3(way.y, -way.x, 0.0) * float(e[0]), Vector3(0.0, 0.0, 8.0), Vector3(-way.y, way.x, 0.0) * float(e[1]), way, Cool.WHITE, 36000.0, 0.5, 1.5, G.GLINT)

# 송풍실의 속. 뒷벽에 송풍기 여섯이 박혀 있고, 날개 너머로 다음 홀의 빛이 든다
func _fans() -> void:
	var first := Vector2(float(WHEELS[0][0]), float(WHEELS[0][1])) - CELL_R
	var last := Vector2(float(WHEELS[-1][0]), float(WHEELS[-1][1])) + CELL_R
	var hole := Rect2(first, last - first)
	c.wall_with(SIDE + 14.0, 2700.0, ROOF - 40.0, gy, FANS - 4.0, Kit.M.PLAIN, {"tint": Cool.PANEL * 0.62, "r": 0.0, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true, "seed": 72}, [hole], 24.0)
	for e in WHEELS:
		c.fan_cell(float(e[0]), float(e[1]), WHEEL_R, CELL_R, FANS)
	k.block(Vector3(2160.0, 150.0, -800.0), Vector3(2720.0, 520.0, -780.0), Kit.M.PLAIN, {"tint": Color(0.30, 0.31, 0.30), "takes": false})
	k.rect_light(Vector3(2436.0, 176.0, -716.0), Vector3(230.0, 0.0, 0.0), Vector3(0.0, 6.0, 3.0), Vector3(0.0, 0.60, -0.80), Cool.WHITE, 26.0, 60.0, 80.0, G.FAN)
	k.solid(Vector3(2662.0, ROOF, -800.0), Vector3(2690.0, gy, HOUSE - 41.6), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.8, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true, "seed": 74}, {"sides": "l"})

func _wheels() -> void:
	_in("mid", "fan", Kit.MOVER)
	var e: Array = WHEELS[0]
	c.wheel(float(e[0]), float(e[1]), WHEEL_R, FANS - 8.0, 6, Cool.MACHINE * 0.45)
	k.rect_light(Vector3(float(e[0]), float(e[1]) - 200.0, 200.0), Vector3(300.0, 0.0, 0.0), Vector3(0.0, 300.0, 0.0), Vector3(0.0, 0.2, -1.0), Color.WHITE, 0.6, 88.0, 89.0, G.PLAIN)
	_in("near")

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	var at: Array[Vector3] = c.decks(map)
	# 댐퍼를 여닫는 조작함이 달린 기둥의 점검 발판. 여기 서면 댐퍼 벽이 한눈에 들어온다
	c.mast_deck(700.0, at[0].x, at[0].y, at[0].z, gy, 96.0)
	p.cabinet(Vector3(683.0, 366.0, -121.0), Vector3(717.0, 416.0, -106.0), Cool.MACHINE * 1.7)
	p.conduit(Vector3(706.0, 96.0, -115.0), Vector3(706.0, 366.0, -115.0), 1.5)
	k.card(-106.0)
	for i in 3:
		c.pilot(Vector3(691.0 + 9.0 * float(i), 376.0, -105.6), i == 1)
	k.uncard()
	# 높은 칸의 필터를 가는 작업대
	c.scissor(at[1].x, at[1].y, at[1].z, gy)
	# 덕트의 바람문을 손보는 매단 발판
	c.hung(at[2].x, at[2].y, at[2].z, ROOF, [at[2].x + 20.0, at[2].y - 20.0])

# ── 나가는 문과 분출구 ─────────────────────────────────────

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = ground
	dev.mount(map, "cooling_0", HOUSE - 2.0, Kit.M.CONCRETE, _conc(0.9))
	placed = dev.place(map, "cooling_0")

# ── 얼룩과 글자. 저마다 까닭이 있는 자리에만 둔다 ──────────────────

func _stains() -> void:
	const WET: Color = Color(0.050, 0.055, 0.050)
	const PAINT_W: Color = Color(0.172, 0.191, 0.180)      # 벽보다 조금만 밝다. 가까이 가야 읽히는 글자다
	# 열린 댐퍼로 비가 들이쳐 그 밑의 턱과 바닥이 젖어 있다. 닫힌 칸 밑은 마른 채다
	for e in [[470.0, 60.0, 30.0], [606.0, 92.0, 34.0], [768.0, 74.0, 28.0]]:
		k.mark(Kit.K.DAMP, Vector3(float(e[0]), SILL + float(e[2]), -536.0), Vector2(float(e[1]), float(e[2])), Kit.F.WALL, Color.BLACK, 0.9)
	for e in [[436.0, 30.0], [573.0, 34.0], [742.0, 26.0], [828.0, 33.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), SILL + float(e[1]), -536.0), Vector2(13.0, float(e[1])), Kit.F.WALL, WET, 0.8, Vector4(5.0, 0.4, 0.0, 0.0))
	for e in [[500.0, -446.0, 118.0, 40.0], [640.0, -404.0, 96.0, 34.0], [792.0, -420.0, 126.0, 46.0], [560.0, -318.0, 84.0, 24.0], [836.0, -286.0, 70.0, 22.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	# 증기가 식어 떨어진 물. 분출구마다 치우친 쪽이 다르다
	for e in [[520.0, -34.0, 52.0], [1050.0, 30.0, 40.0], [1600.0, -20.0, 58.0], [2120.0, 38.0, 46.0], [2460.0, -30.0, 38.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]) + float(e[1]), gy, -54.0), Vector2(float(e[2]), 15.0), Kit.F.TOP, Color.BLACK, 0.9)
	# 작업대를 밀고 다닌 바퀴 자국
	for z in [-74.0, -14.0]:
		k.mark(Kit.K.TYRE, Vector3(1652.0, gy, float(z)), Vector2(190.0, 6.0), Kit.F.TOP, Color.BLACK, 0.6, Vector4(3.4, 0.0, 0.0, 0.0))
	# 헌 필터를 털어 낸 먼지와 제어반 앞에 선 발자취
	k.mark(Kit.K.OIL, Vector3(1500.0, gy, -288.0), Vector2(76.0, 30.0), Kit.F.TOP, Color.BLACK, 0.55)
	k.mark(Kit.K.SCUFF, Vector3(2092.0, gy, -268.0), Vector2(46.0, 18.0), Kit.F.TOP, Color(0.10, 0.105, 0.10), 0.5)
	# 덕트의 이음에 맺혔다가 벽을 타고 내린 물
	k.mark(Kit.K.RUN, Vector3(2150.0, 470.0, FILTER), Vector2(12.0, 78.0), Kit.F.WALL, WET, 0.55, Vector4(5.0, 0.4, 0.0, 0.0))
	# 벽의 글자는 예전 그림에 있던 두 낱말뿐이다
	k.letters("filter", Vector3(1290.0, 170.0, FILTER), 30.0, Kit.F.WALL, PAINT_W, 0.78)
	k.letters("intake", Vector3(1712.0, AXIS.x + 1.0, AXIS.y + 34.0), 27.0, Kit.F.WALL, Color(0.076, 0.082, 0.078), 0.80)      # 아연 철판에는 검은 글자라야 읽힌다

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("far")
	p.flood(SUN, Vector3(640.0, 320.0, LOUVER), Vector2(54.0, 42.0), 17000.0, 24.0, 34.0, G.KEY, Cool.WHITE)
	_in("near")
	# 새 필터에 비쳐 든 빛이 회랑에 번지는 몫과, 빈 칸으로 곧장 떨어지는 빛
	k.rect_light(Vector3(1262.0, 400.0, FILTER + 8.0), Vector3(74.0, 0.0, 0.0), Vector3(0.0, 170.0, 0.0), Vector3(0.0, 0.12, 0.99), Cool.WHITE, 0.10, 70.0, 88.0, G.FILTER)
	k.rect_light(Vector3(1390.0, 206.0, -446.0), Vector3(9.0, 0.0, 0.0), Vector3(0.0, 4.0, -5.0), Vector3(-60.0, 158.0, 114.0).normalized(), Cool.WHITE, 5600.0, 13.0, 19.0, G.CELL)
	k.rect_light(Vector3(1330.0, 250.0, -400.0), Vector3(40.0, 0.0, 0.0), Vector3(0.0, 8.0, 0.0), Vector3(0.0, 0.7, -0.7), Cool.WHITE, 40.0, 60.0, 80.0, G.CELL)
	# 덕트가 내려앉는 자리를 비추는 형광등
	c.batten(Vector3(2104.0, 122.0, -116.0), 50.0, 190.0, Vector3(0.0, 0.96, -0.28), ROOF, {"group": G.DUCT})
	# 들어온 문 위의 등
	k.kind = Kit.LENS
	k.solid(Vector3(44.0, 488.0, -340.0), Vector3(47.0, 493.0, -316.0), Kit.M.LAMP, {"tint": Cool.TUBE, "b": Vector4(5.0, 0.0, 0.0, 0.0)}, {"sides": "r"})
	k.kind = Kit.SOLID
	k.rect_light(Vector3(53.0, 494.0, -328.0), Vector3(0.0, 0.0, 11.0), Vector3(2.4, 0.0, 0.0), Vector3(0.30, 0.95, 0.06), Cool.WHITE, 90.0, 66.0, 88.0, G.ENTRY)
	_in("mid")
	c.batten(Vector3(2410.0, 200.0, -300.0), 62.0, 420.0, Vector3(0.0, 0.88, 0.47), ROOF, {"group": G.FAN})
	_in("near")
	c.fill(-200.0, 3000.0, 150.0, 0.29, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
