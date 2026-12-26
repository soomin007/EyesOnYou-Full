extends RefCounted

# 물류 창고의 첫 방(2막). 바깥에서 온 트레일러가 꽁무니를 대는 하역 도크에서 시작해, 짐을 나누는 분류 구역을 지나 창고 안쪽으로 들어간다.
# 도크의 문 넷은 저마다 다르다. 1번은 트레일러가 없어 밤의 야적장이 내다보이고, 2번은 뒷문이 잠긴 트레일러가 물려 있고, 3번은 문을 연 트레일러의 빈 짐칸이 환하고, 4번은 닫혀 있다.
# 짐이 가는 길: 도크에서 굴림대를 타고 나선 컨베이어로 올라가, 분류선에서 활송대 셋으로 갈라져 내려오고, 게임의 컨베이어를 타고 랙으로 간다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWarehouse)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.
# 주된 빛은 도크 문 위의 작업등이다. 팔에 달린 등이 짐칸 속과 트레일러의 뒷문을 비추고, 그 빛이 문으로 되비쳐 바닥에 깔린다. 분류 구역에는 고천장 등 하나만 켜져 있다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const Store: GDScript = preload("res://tools/bake/parts/Store.gd")

const NAME: String = "warehouse_0"
const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const WALL: float = -300.0          # 도크 벽의 앞면
const REAR: float = -340.0          # 도크 벽의 뒷면. 그 너머는 야적장이다
const DEEP: float = -1400.0         # 분류 구역의 뒷벽
const CORNER: float = 1476.0        # 도크 벽이 끝나고 분류 구역이 뒤로 트이는 자리
const UP: float = -300.0            # 짓는 가장 높은 곳. 요원이 뛰어오르면 카메라도 오르므로 화면 위까지 채운다
const SILL: float = 500.0           # 벽 밑의 콘크리트 턱
const YARD: float = 639.0           # 야적장의 땅. 도크보다 1.2 m 낮다
const FIRE: float = 2640.0          # 나가는 문이 난 방화벽의 왼쪽 면
const RACK: Vector2 = Vector2(2270.0, 2430.0)
const FRONT: float = -86.0          # 랙의 가까운 끝. 컨베이어의 구덩이 뒤다
const GATE: Rect2 = Rect2(2668.0, 384.0, 132.0, 216.0)      # 방화벽의 셔터
const HOUSE: Vector2 = Vector2(1140.0, 1404.0)      # 반입 관리실의 두 옆면
const HUT: float = -100.0           # 반입 관리실의 앞면

# 도크의 문. [가운데 x, 너비, 높이]
const DOORS: Array = [[190.0, 170.0, 220.0], [404.0, 144.0, 160.0], [850.0, 144.0, 160.0], [1060.0, 144.0, 160.0]]
const BOX: Vector2 = Vector2(120.0, 136.0)          # 트레일러 짐칸의 속 너비와 높이
const BAYS: Array = [[86.0, 282.0], [320.0, 544.0], [576.0, 938.0], [972.0, 1290.0], [1310.0, 1440.0]]      # 벽 위의 가로로 긴 창. 창틀의 두 끝
const PANE: Vector2 = Vector2(100.0, 180.0)         # 그 창의 위아래
const POSTS: Array = [301.0, 560.0, 955.0]          # 벽 앞에 선 철골 기둥
const SCREW: Vector2 = Vector2(1600.0, -600.0)      # 나선 컨베이어의 기둥
const LAMP: Vector3 = Vector3(1940.0, 100.0, -420.0)         # 분류 구역의 고천장 등
const LINE: float = 250.0           # 분류선의 높이
const CHUTES: Array = [1766.0, 1912.0, 2104.0]

# 빛 묶음(비트)
enum G { YARD = 1, DOCK = 2, TAIL = 4, OFFICE = 8, HALL = 16, FAR = 32, DOOR = 64, LOW = 128, FILL = 256, ENTRY = 512 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_warehouse", 0)
var gy: float = MapData.ground_y(map)
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.LOW,
		"fog": 0.00050, "fog_g": 0.42, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"sky": {"scale": 2.0, "spp": 16, "fog": 0.0, "fog_lights": 0, "clean": [], "far": 110000.0, "together": 1.0},
		"far": {"scale": 2.6, "spp": 16, "fog": 0.0, "fog_lights": 0, "clean": [], "far": 40000.0, "together": 0.05},
		"yard": {"scale": 1.8, "spp": 80, "far": 9000.0, "together": 0.011, "fog": 0.0002, "fog_lights": 0, "lights": G.YARD | G.FILL},
		"mid": {"scale": 1.7, "spp": 80},
		"near": {"scale": 1.59, "spp": 72},
		"low": {"scale": 1.2, "spp": 64},
	}

func beams() -> Array:
	return [
		{"name": "hall", "from": LAMP + Vector3(0.0, 12.0, 0.0), "to": Vector3(LAMP.x, gy, LAMP.z), "wide": 50.0, "fog": 0.0008, "fog_lights": G.HALL, "behind": LAMP.z, "eye": LAMP.x, "order": [[LAMP.z, 1.0]], "soft": [10.0, 250.0, 30.0]},
	]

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
	ground = p.ground(map, REAR, EDGE, {"drain": false, "top": {"b": Vector4(232.0, 0.16, 0.0, 0.0)}})
	_shell()
	_dock()
	_office()
	_in("mid")
	_hall()
	_in("near")
	_racks()
	_decks()
	_exit()
	_stains()
	_lights()
	c.gallery(map, G.LOW, G.FILL, {"piers": [-30.0, 300.0, 840.0, 1330.0, 1610.0, 2560.0, 2830.0], "lamps": [[170.0, 30.0], [1420.0, 40.0], [2620.0, 24.0]]})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 0.95, side: float = 124.0) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(side, 96.0, 0.9, 0.7), "wear": 0.6, "r": 1.2}

# 가로로 긴 단열 강판. 한 장의 높이가 40 이고 이음매가 얕은 골이다. 옆으로 뻗은 줄이 창고의 너비를 보여 준다
func _sheet(tint: float = 1.0) -> Dictionary:
	return {"shape": Kit.S.PLATES, "tint": Cool.PANEL * tint, "b": Vector4(0.25, 0.0, 0.0, 0.0), "a": Vector4(40.0, 0.55, 0.0, 0.0), "seed": 81, "r": 0.6, "wear": 0.0, "takes": true}

# ── 바깥. 도크 문과 높은 창 너머의 야적장 ──────────────────────

func _outside() -> void:
	const FOOT: float = 410.0      # 먼 것들의 밑동. 서 있을 때는 창턱 밑에 가리고, 뛰어올라 창이 내려가도 건물의 아래층이 이어져 보인다
	_in("far")
	var night: RefCounted = Night.new(k, gy)
	night.sky({"top": Color(0.0040, 0.0064, 0.0058), "low": Color(0.0104, 0.0146, 0.0127), "glow": Color(0.0125, 0.0128, 0.0096), "reach": 120.0, "clouds": 0.6, "horizon": 400.0})
	night.city(-60.0, 1340.0, FOOT, 228.0, 298.0, 0.95, {"lit": 0.10, "power": 0.20, "seed": 9, "mist": 60.0, "haze": 0.14, "big": 1.35})
	night.works(520.0, 900.0, FOOT, 312.0, 0.93, {"tanks": 2, "stacks": 2, "columns": 1, "sparks": 6, "seed": 21, "mist": 40.0, "haze": 0.04})
	night.mirror(-3400.0, 4600.0, YARD, -9000.0, 0.4, 0)
	_in("yard")      # 안개는 마당에만 깔린다. 먼 도시와 한 구역에 두면 도시가 안개에 다 묻혀 창에 밋밋한 띠만 남는다
	k.solid(Vector3(-1900.0, YARD, -4200.0), Vector3(1440.0, YARD + 60.0, REAR - 2.0), Kit.M.ASPHALT, {"tint": Color(0.034, 0.036, 0.035), "b": Vector4(0.7, 0.5, 0.16, 0.16), "r": 0.6}, {"sides": "t", "look": "yard"})
	for x in [96.0, -112.0]:      # 트레일러를 대는 흰 선
		k.mark(Kit.K.STRIPE, Vector3(float(x), YARD, -700.0), Vector2(5.0, 330.0), Kit.F.TOP, Color(0.30, 0.31, 0.29), 0.5)
	# 마당 건너에 세워 둔 트레일러 한 대. 1번 문으로 옆모습이 보인다
	_parked(36.0, YARD, -1150.0)
	# 등주 둘. 머리는 높은 창으로 보이고, 왼쪽 것의 빛이 1번 문으로 들어온다
	for e in [[-430.0, 34.0, -1500.0], [1210.0, 66.0, -1900.0]]:
		k.bar(Kit.S.CYL, Vector3(float(e[0]), float(e[1]) - 6.0, float(e[2]) - 14.0), Vector3(float(e[0]), YARD, float(e[2]) - 14.0), 5.0, 5.0, Kit.M.PLAIN, {"tint": Color(0.090, 0.098, 0.095), "takes": false})
	p.flood(Vector3(-430.0, 34.0, -1500.0), Vector3(170.0, YARD - 40.0, -300.0), Vector2(26.0, 17.0), 2600.0, 26.0, 48.0, G.YARD, Cool.WHITE)
	p.flood(Vector3(1210.0, 66.0, -1900.0), Vector3(560.0, YARD, -1300.0), Vector2(26.0, 17.0), 700.0, 30.0, 52.0, G.YARD, Cool.WHITE)
	# 도크의 바깥벽에 달려 마당을 비추는 등. 세워 둔 트레일러의 옆면이 이 빛을 받는다
	k.rect_light(Vector3(250.0, 330.0, REAR - 12.0), Vector3(12.0, 0.0, 0.0), Vector3(0.0, 7.0, 0.0), Vector3(-0.22, 0.30, -0.92).normalized(), Cool.WHITE, 900.0, 40.0, 62.0, G.YARD)

# 세워 둔 트레일러의 옆모습. 바퀴 둘과 받침다리로 서 있다
func _parked(x: float, y: float, z: float) -> void:
	var skin_: Color = Color(0.150, 0.165, 0.158)
	k.solid(Vector3(x - 230.0, y - 128.0, z - 80.0), Vector3(x + 230.0, y - 38.0, z), Kit.M.PLAIN, {"tint": skin_, "b": Vector4(0.45, 0.0, 0.0, 0.0), "takes": true, "seed": 12}, {"sides": "lr"})
	k.card(z)
	var d: RandomNumberGenerator = c.dice(Vector3(x, y, z))
	var q: float = x - 214.0
	while q < x + 224.0:
		k.block(Vector3(q - 0.7, y - 127.0, z), Vector3(q + 0.7, y - 40.0, z + 1.0), Kit.M.PLAIN, {"tint": skin_ * 0.62, "takes": false})
		q += 19.0 + d.randf_range(-0.6, 0.6)
	k.block(Vector3(x - 231.0, y - 42.0, z - 1.0), Vector3(x + 231.0, y - 36.0, z + 1.6), Kit.M.PLAIN, {"tint": Color(0.045, 0.050, 0.048), "takes": false})
	k.block(Vector3(x - 90.0, y - 36.0, z - 20.0), Vector3(x + 60.0, y - 24.0, z - 16.0), Kit.M.PLAIN, {"tint": Color(0.040, 0.044, 0.042), "takes": false})
	for e in [-176.0, -136.0]:
		k.put(Kit.S.CYL, Vector3(x + float(e), y - 17.0, z - 6.0), Vector3(17.0, 8.0, 17.0), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.018, 0.018, 0.019), "takes": false, "r": 2.0})
		k.put(Kit.S.CYL, Vector3(x + float(e), y - 17.0, z - 3.0), Vector3(9.0, 6.0, 9.0), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.10, 0.105, 0.10), "takes": false})
	for e in [92.0, 104.0]:
		k.block(Vector3(x + float(e) - 2.5, y - 38.0, z - 12.0), Vector3(x + float(e) + 2.5, y - 2.0, z - 7.0), Kit.M.PLAIN, {"tint": Color(0.050, 0.055, 0.052), "takes": false})
	k.block(Vector3(x + 86.0, y - 3.0, z - 16.0), Vector3(x + 110.0, y - 0.5, z - 4.0), Kit.M.PLAIN, {"tint": Color(0.050, 0.055, 0.052), "takes": false})
	k.uncard()

# ── 건물의 껍데기 ──────────────────────────────────────────

func _shell() -> void:
	# 왼쪽 끝 벽과, 요원이 들어온 철문
	k.solid(Vector3(-400.0, UP, REAR), Vector3(20.0, gy, -60.0), Kit.M.CONCRETE, _conc(0.86), {"sides": "r"})
	k.solid(Vector3(20.0, gy - 94.0, -262.0), Vector3(24.0, gy, -210.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.5, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(24.0, gy - 88.0, -257.0), Vector3(26.0, gy - 2.0, -215.0), Kit.M.PAINT, {"tint": Cool.PANEL * 1.1, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4}, {"sides": "r"})
	# 도크 벽. 밑은 콘크리트 턱이고 그 위는 가로로 긴 단열 강판이다
	var gaps: Array = []
	for e in DOORS:
		gaps.append(Rect2(float(e[0]) - float(e[1]) * 0.5, gy - float(e[2]), float(e[1]), float(e[2])))
	for e in BAYS:
		gaps.append(Rect2(float(e[0]), PANE.x, float(e[1]) - float(e[0]), PANE.y - PANE.x))
	var m: int = k.masses.size()
	c.wall_with(-400.0, CORNER - 36.0, UP, SILL, WALL - 5.0, Kit.M.PLAIN, {"tint": Cool.PANEL * 0.34, "r": 0.0, "takes": false, "seed": 82}, gaps, 35.0)
	c.wall_with(-400.0, CORNER - 36.0, UP, SILL, WALL, Kit.M.PLAIN, _sheet(), gaps, 5.0)
	c.wall_with(-400.0, CORNER - 36.0, SILL, gy, WALL + 2.0, Kit.M.CONCRETE, _conc(0.92, 172.0), gaps, 42.0)
	k.block(Vector3(-400.0, SILL - 2.4, WALL), Vector3(float(DOORS[0][0]) - float(DOORS[0][1]) * 0.5, SILL + 0.6, WALL + 3.4), Kit.M.PLAIN, Cool.DULL)      # 강판의 밑단에 댄 검은 물끊기
	for i in DOORS.size():
		var a: float = float(DOORS[i][0]) + float(DOORS[i][1]) * 0.5
		var b: float = float(DOORS[i + 1][0]) - float(DOORS[i + 1][1]) * 0.5 if i + 1 < DOORS.size() else CORNER - 36.0
		k.block(Vector3(a, SILL - 2.4, WALL), Vector3(b, SILL + 0.6, WALL + 3.4), Kit.M.PLAIN, Cool.DULL)
	for i in gaps.size():
		if i in [0, 4, 5, 6, 7, 8]:      # 속이 비쳐 보이는 구멍의 두 옆면
			var g: Rect2 = gaps[i]
			var foot: float = minf(g.end.y, SILL)
			k.face(m, "r", Vector3(g.position.x - 40.0, g.position.y, REAR), Vector3(g.position.x, foot, WALL))
			k.face(m, "l", Vector3(g.end.x, g.position.y, REAR), Vector3(g.end.x + 40.0, foot, WALL))
			if g.end.y > SILL:      # 강판 밑의 콘크리트 턱은 다른 덩어리다
				k.face(m + 2, "r", Vector3(g.position.x - 40.0, SILL, REAR), Vector3(g.position.x, g.end.y, WALL + 2.0))
				k.face(m + 2, "l", Vector3(g.end.x, SILL, REAR), Vector3(g.end.x + 40.0, g.end.y, WALL + 2.0))
	for e in BAYS:
		var a: float = float(e[0])
		var b: float = float(e[1])
		var bars: Array = [lerpf(a, b, 0.36), lerpf(a, b, 0.69)] if b - a > 180.0 else [lerpf(a, b, 0.42)]
		if b - a > 300.0:
			bars = [lerpf(a, b, 0.24), lerpf(a, b, 0.46), lerpf(a, b, 0.77)]
		c.sash(a, b, PANE.x, PANE.y, WALL, bars, [], {"wide": 5.0})
	# 벽 앞의 철골 기둥
	for e in POSTS:
		c.steel(Vector3(float(e), UP, WALL + 16.0), Vector3(float(e), gy - Cool.SOLE, WALL + 16.0), 13.0, 14.0, Cool.MACHINE * 1.15)
		var was: int = k._p.size()
		c.base(Vector3(float(e), gy - Cool.SOLE, WALL + 16.0), 21.0, Cool.MACHINE)
		c.settle(was)
	# 분류 구역과 만나는 모서리. 옆벽은 뒤로 1100 을 들어간다
	k.mass(Vector3(CORNER - 36.0, UP, DEEP), Vector3(CORNER, SILL, WALL), {"sides": "r"})
	k.block(Vector3(CORNER - 36.0, UP, DEEP), Vector3(CORNER - 5.0, SILL, WALL - 5.0), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.34, "r": 0.0, "takes": false, "seed": 82})
	k.block(Vector3(CORNER - 36.0, UP, DEEP), Vector3(CORNER, SILL, WALL), Kit.M.PLAIN, _sheet(0.94))
	k.close()
	k.solid(Vector3(CORNER - 36.0, SILL, DEEP), Vector3(CORNER + 2.0, gy, WALL + 2.0), Kit.M.CONCRETE, _conc(0.92, 172.0), {"sides": "r"})
	_in("yard")
	k.solid(Vector3(CORNER - 40.0, UP, DEEP), Vector3(CORNER - 36.4, YARD, REAR - 0.5), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.5, "takes": false}, {"sides": "l"})
	_in("near")
	# 지붕. 서 있을 때는 보이지 않을 만큼 높고, 뛰어올라도 분류 구역의 저 안쪽만 보인다
	k.solid(Vector3(CORNER - 36.0, UP - 30.0, DEEP - 40.0), Vector3(3240.0, UP, -540.0), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.4, "takes": false}, {"sides": "b"})

# ── 하역 도크 ──────────────────────────────────────────────

func _dock() -> void:
	# 1번. 트레일러가 없는 문. 말아 올린 막이 문 위의 통에 감겨 있다
	var e: Array = DOORS[0]
	var x: float = float(e[0])
	var w: float = float(e[1])
	var h: float = float(e[2])
	k.solid(Vector3(x - w * 0.5 - 14.0, gy - h - 40.0, WALL), Vector3(x + w * 0.5 + 14.0, gy - h + 3.0, WALL + 36.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.25, "wear": 0.4, "r": 3.0, "b": Vector4(0.6, 0.0, 0.0, 0.4), "takes": true}, {"sides": "lr"})
	k.card(WALL + 8.0)
	for s in [-1.0, 1.0]:
		p.plate(Vector3(x + (w * 0.5 + 6.0) * float(s) - 6.0, gy - h, WALL), Vector3(x + (w * 0.5 + 6.0) * float(s) + 6.0, gy - Cool.SOLE, WALL + 8.0), Cool.MACHINE * 1.3, 0.5)
	k.block(Vector3(x - w * 0.5, gy - h - 1.0, WALL - 10.0), Vector3(x + w * 0.5, gy - h + 7.0, WALL - 6.0), Kit.M.RUBBER, {"tint": Parts.BLACK})
	k.uncard()
	# 2번. 뒷문이 잠긴 트레일러가 물려 있다
	e = DOORS[1]
	c.dock_door(float(e[0]), gy, WALL, float(e[1]), float(e[2]), 1.0)
	c.dock_seal(float(e[0]), gy, WALL, float(e[1]), float(e[2]), BOX.x, BOX.y)
	c.trailer_rear(float(e[0]), gy, WALL - 44.0, BOX.x + 8.0, BOX.y + 4.0)
	c.leveler(ground, float(e[0]), gy, WALL, false)
	c.dock_lamp(Vector3(497.0, 458.0, WALL), Vector3(476.0, 466.0, -208.0), Vector3(398.0, 534.0, WALL - 44.0), 420.0, {"group": G.DOCK, "inner": 26.0, "outer": 42.0})
	# 3번. 문을 연 트레일러. 빈 짐칸의 속이 환하다
	e = DOORS[2]
	c.dock_door(float(e[0]), gy, WALL, float(e[1]), float(e[2]), 1.0)
	c.dock_seal(float(e[0]), gy, WALL, float(e[1]), float(e[2]), BOX.x, BOX.y)
	c.leveler(ground, float(e[0]), gy, WALL, true)
	c.dock_lamp(Vector3(757.0, 460.0, WALL), Vector3(784.0, 470.0, -212.0), Vector3(872.0, 544.0, -660.0), 900.0, {"group": G.TAIL, "inner": 14.0, "outer": 28.0})
	_in("mid")
	c.trailer_bay(float(e[0]), gy, WALL - 44.0, BOX.x, BOX.y, 400.0, {"group": G.TAIL, "power": 64.0})
	for q in [[-26.0, 0, 44.0], [27.0, 3, 34.0]]:      # 맨 안쪽에 남은 짐 둘
		k.mass(Vector3(850.0 + float(q[0]) - 24.0, gy - 6.0 - float(q[2]), WALL - 438.0), Vector3(850.0 + float(q[0]) + 24.0, gy - Cool.SOLE, WALL - 392.0), {"sides": "lrt", "tol": 5.0})
		c.load_(int(q[1]), 850.0 + float(q[0]) - 24.0, 850.0 + float(q[0]) + 24.0, gy - Cool.SOLE, WALL - 438.0, WALL - 392.0, float(q[2]), c.dice(Vector3(float(q[0]), 7.0, 3.0)))
		k.close()
	_in("near")
	# 4번. 닫힌 문. 등도 꺼져 있다
	e = DOORS[3]
	c.dock_door(float(e[0]), gy, WALL, float(e[1]), float(e[2]), 0.0)
	c.leveler(ground, float(e[0]), gy, WALL, false)
	c.dock_lamp(Vector3(976.0, 452.0, WALL), Vector3(994.0, 466.0, -222.0), Vector3(1060.0, 560.0, -400.0), 0.0)
	# 문마다 양옆에 선 강관 말뚝
	for at in [92.0, 284.0, 322.0, 486.0, 768.0, 932.0, 978.0]:
		p.bollard(float(at), gy, WALL + 34.0, 34.0, 5.0, Color(0.150, 0.158, 0.150))
	# 소화 본관. 왼쪽 끝 벽을 뚫고 들어와 벽을 따라가다가 모서리에서 지붕으로 올라간다
	c.run([Vector3(16.0, 199.0, WALL + 40.0), Vector3(1448.0, 199.0, WALL + 40.0), Vector3(1448.0, UP, WALL + 40.0)], 5.4, {"tint": Color(0.110, 0.070, 0.054)})
	# 지게차를 충전하는 자리. 2번 문과 3번 문 사이의 벽에 충전기가 달려 있고, 지게차가 코드를 꽂은 채 서 있다
	p.cabinet(Vector3(596.0, 480.0, WALL), Vector3(640.0, 560.0, WALL + 24.0), Cool.PANEL * 0.9)
	k.card(WALL + 24.0)
	for i in 3:
		c.pilot(Vector3(606.0 + 9.0 * float(i), 492.0, WALL + 24.6), i < 2)
	k.uncard()
	p.conduit(Vector3(601.0, 188.0, WALL + 2.0), Vector3(601.0, 480.0, WALL + 2.0), 1.8)
	c.forklift(612.0, gy, -196.0, 1.0)
	p.sag(Vector3(606.0, 552.0, WALL + 24.0), Vector3(584.0, 566.0, -198.0), 22.0, 1.4)
	# 빈 깔판 더미. 기둥 곁에 두 줄로 쌓여 있다
	for e2 in [[1010.0, -236.0, 9], [534.0, -232.0, 6]]:
		k.mass(Vector3(float(e2[0]) - 20.0, gy - 6.4 * float(e2[2]), float(e2[1]) - 19.0), Vector3(float(e2[0]) + 20.0, gy - Cool.SOLE, float(e2[1]) + 19.0), {"sides": "lrt", "tol": 5.0})
		for i in int(e2[2]):
			var y: float = gy - Cool.SOLE - 6.4 * float(i)
			var dx: float = 1.4 * sin(float(i) * 2.3)
			for q in [-1.0, 0.0, 1.0]:
				k.block(Vector3(float(e2[0]) - 18.0 + dx, y - 5.0, float(e2[1]) + 17.0 * float(q) - 1.6), Vector3(float(e2[0]) + 18.0 + dx, y, float(e2[1]) + 17.0 * float(q) + 1.6), Kit.M.WOOD, {"tint": Store.PLANK * 0.62, "r": 0.2})
			k.block(Vector3(float(e2[0]) - 18.0 + dx, y - 6.4, float(e2[1]) - 18.0), Vector3(float(e2[0]) + 18.0 + dx, y - 5.0, float(e2[1]) + 18.0), Kit.M.WOOD, {"tint": Store.PLANK * 0.8, "r": 0.2})
		k.close()

# ── 반입 관리실. 도크와 분류 구역 사이에 선 칸 ───────────────────

func _office() -> void:
	var gap := Rect2(1216.0, 520.0, 90.0, 58.0)
	c.desk_room(gap, HUT, gy, {"group": G.OFFICE, "power": 90.0})
	c.sash(gap.position.x, gap.end.x, gap.position.y, gap.end.y, HUT, [1256.0], [], {"wide": 4.0, "deep": 6.0})
	c.panels([HOUSE.x, 1200.0, 1322.0, 1372.0, HOUSE.y], 442.0, gy, HUT, [gap], {"tint": Cool.PANEL * 1.05, "foot": 14.0, "thick": 12.0})
	var side: Dictionary = {"tint": Cool.PANEL * 0.96, "b": Vector4(0.25, 0.0, 0.0, 0.0), "seed": 91, "takes": true}
	k.solid(Vector3(HOUSE.x, 442.0, WALL), Vector3(HOUSE.x + 6.0, gy, HUT - 1.6), Kit.M.PLAIN, side, {"sides": "l"})
	k.solid(Vector3(HOUSE.y - 6.0, 442.0, WALL), Vector3(HOUSE.y, gy, HUT - 1.6), Kit.M.PLAIN, side, {"sides": "r"})
	k.solid(Vector3(HOUSE.x - 3.0, 438.0, WALL), Vector3(HOUSE.y + 3.0, 446.0, HUT + 3.0), Kit.M.PLAIN, {"tint": Cool.MACHINE * 0.9, "takes": false}, {"sides": "tlr"})
	# 드나드는 문
	k.card(HUT + 2.0)
	p.plate(Vector3(1152.0, 512.0, HUT), Vector3(1194.0, gy - Cool.SOLE, HUT + 2.0), Cool.MACHINE * 1.4, 0.3)
	k.block(Vector3(1155.0, 515.0, HUT + 1.0), Vector3(1191.0, gy - 2.0, HUT + 2.8), Kit.M.PAINT, {"tint": Cool.PANEL * 1.2, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4})
	k.block(Vector3(1164.0, 524.0, HUT + 2.0), Vector3(1182.0, 548.0, HUT + 3.2), Kit.M.PLAIN, {"tint": Color(0.030, 0.034, 0.032), "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": false})
	p.plate(Vector3(1184.0, 556.0, HUT + 2.0), Vector3(1187.0, 568.0, HUT + 6.0), Cool.SHEET * 0.8, 0.4)
	k.uncard()
	# 지붕에 얹은 공조기와, 벽으로 들어가는 바람길
	p.chunk(Vector3(1332.0, 398.0, -236.0), Vector3(1390.0, 438.0, -178.0), Cool.MACHINE * 1.5, 0.4)
	k.card(-178.0)
	for i in 6:
		k.block(Vector3(1338.0, 404.0 + 5.4 * float(i), -178.6), Vector3(1384.0, 406.4 + 5.4 * float(i), -176.8), Kit.M.PLAIN, Cool.DULL)
	k.uncard()
	k.solid(Vector3(1346.0, 404.0, WALL), Vector3(1376.0, 432.0, -236.0), Kit.M.GALV, {"tint": Cool.SHEET * 0.6, "r": 0.6, "b": Vector4(0.3, 0.0, 0.0, 0.0)}, {"sides": "lrt"})

# ── 분류 구역 ──────────────────────────────────────────────

func _hall() -> void:
	k.solid(Vector3(CORNER, gy, DEEP - 4.0), Vector3(3240.0, gy + 60.0, REAR - 4.0), Kit.M.FLOOR, {"tint": Parts.CONC * 1.05, "b": Vector4(232.0, 0.16, 0.0, 0.0), "wear": 0.7, "r": 0.0}, {"sides": "t", "look": "floor", "with": ground})
	k.block(Vector3(CORNER - 36.0, UP - 100.0, DEEP - 10.0), Vector3(3240.0, gy, DEEP), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.6, "b": Vector4(0.25, 0.0, 0.0, 0.0), "takes": true, "seed": 83})
	for z in [-980.0, -1330.0]:
		c.steel(Vector3(CORNER - 36.0, -104.0, float(z)), Vector3(3240.0, -104.0, float(z)), 22.0, 8.0, Cool.MACHINE)
	# 저 안쪽에 옆으로 놓인 랙. 창고가 이 뒤로도 이어진다
	c.rack_run([1512.0, 1604.0, 1692.0, 1790.0, 1880.0, 1976.0, 2066.0, 2160.0, 2250.0], gy, -60.0, -1236.0, [600.0, 538.0, 474.0, 410.0, 346.0, 282.0, 218.0, 154.0, 90.0, 26.0], _far_full, {"seed": 17, "dim": 0.9, "guard": false, "kinds": [0, 0, 1, 3, 0, 1]})
	# 도크에서 나선으로 가는 굴림대
	c.rollers_out(1502.0, 1548.0, 566.0, -663.0, -186.0, {"legs": [-206.0, -330.0, -470.0, -610.0], "foot": gy})
	c.rollers(1548.0, SCREW.x, 566.0, -663.0, -618.0, {"legs": [], "foot": gy})
	c.spiral(SCREW.x, SCREW.y, 52.0, LINE, 566.0, gy, 15)
	c.sorter(SCREW.x, 2196.0, LINE, SCREW.y - 63.0, SCREW.y - 18.0, {"legs": [1706.0, 1846.0, 2010.0, 2176.0], "foot": gy})
	for i in CHUTES.size():
		var x: float = float(CHUTES[i])
		c.chute(x, 58.0, LINE + 12.0, SCREW.y - 16.0, 538.0, -204.0, {"legs": [0.30, 0.68], "foot": gy})
		c.rollers_out(x - 30.0, x + 30.0, 540.0, -204.0, -98.0, {"legs": [-190.0, -108.0], "foot": gy})
	for e in [[2206.0, -300.0, true], [2234.0, -262.0, false], [1444.0, -170.0, false]]:
		c.roll_cage(float(e[0]), gy, float(e[1]), {"full": bool(e[2])})

func _far_full(j: int, i: int) -> float:
	return 0.80 if j < 5 else 0.62 - 0.05 * float(i % 3)

# ── 랙과 방화벽 ────────────────────────────────────────────

func _racks() -> void:
	c.rack_deep(RACK.x, RACK.y, gy, 176.0, -1240.0, FRONT, [600.0, 536.0, 472.0, 408.0, 344.0, 280.0, 226.0], "lr", _full, {"rows": 4, "seed": 5, "cap": true})
	# 랙이 늘어선 다음 칸과 나누는 방화벽. 지게차가 드나드는 큰 셔터는 닫혀 있고, 사람은 그 옆의 문으로 나간다
	var m: int = k.masses.size()
	c.wall_with(FIRE, 2818.0, UP, gy, -16.0, Kit.M.CONCRETE, _conc(0.92, 150.0), [GATE], 60.0)
	k.solid(Vector3(FIRE, UP, DEEP), Vector3(2818.0, gy, -75.0), Kit.M.CONCRETE, _conc(0.92, 150.0), {"sides": "l"})
	k.face(m, "r", Vector3(GATE.position.x - 40.0, GATE.position.y, -76.0), Vector3(GATE.position.x, gy, -16.0))
	k.face(m, "l", Vector3(GATE.end.x, GATE.position.y, -76.0), Vector3(GATE.end.x + 40.0, gy, -16.0))
	p.shutter(GATE.position.x + 5.0, GATE.end.x - 5.0, GATE.position.y + 14.0, gy - Cool.SOLE, -48.0, Cool.PANEL * 0.95)

func _full(j: int, i: int) -> float:
	return 0.86 if j < 4 else 0.66

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	var at: Array[Vector3] = c.decks(map)
	c.gantry(at[0].x, at[0].y, at[0].z, gy, [at[0].x + 30.0, at[0].y - 30.0], -92.0)
	c.arm_deck(at[1].x, at[1].y, at[1].z, [1203.0, 1318.0], HUT, HUT + 4.0, 74.0)
	c.hung(at[2].x, at[2].y, at[2].z, UP, [at[2].x + 22.0, at[2].y - 22.0])
	c.arm_deck(at[3].x, at[3].y, at[3].z, [RACK.x + 41.0, RACK.y - 41.0], FRONT, FRONT + 6.0, 70.0)
	c.hung(at[4].x, at[4].y, at[4].z, UP, [at[4].x + 20.0, at[4].y - 26.0])      # 천장에 매단 위층. 화물 추를 타고 오른다

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = ground
	dev.mount(map, NAME, -170.0, Kit.M.CONCRETE, _conc(0.92, 150.0))
	placed = dev.place(map, NAME)
	c.pit_lip(1180.0 + Parts.WELL.x, gy, 1.0, EDGE)

# ── 얼룩과 글자 ────────────────────────────────────────────

func _stains() -> void:
	const PAINT_W: Color = Color(0.300, 0.330, 0.310)
	const WET: Color = Color(0.060, 0.066, 0.060)
	const RUSTY: Color = Color(0.120, 0.082, 0.060)
	# 1번 문으로 들이친 빗물. 문턱에서 안쪽으로 갈수록 잦아든다
	for e in [[206.0, -270.0, 78.0, 20.0], [160.0, -228.0, 44.0, 13.0], [248.0, -206.0, 30.0, 9.0], [118.0, -262.0, 26.0, 9.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	# 지게차가 다닌 길. 트레일러에서 나와 옆으로 꺾어 굴림대 쪽으로 간다
	for zone in ["mid", "near"]:      # 분류 구역의 바닥은 앞뒤 두 장이고, 자국은 같은 자리에서 지은 면에만 묻는다
		_in(zone)
		for e in [[834.0, -206.0, 74.0, 90.0], [868.0, -200.0, 70.0, 90.0], [398.0, -214.0, 60.0, 90.0], [990.0, -128.0, 118.0, 4.0], [1000.0, -152.0, 106.0, 3.0], [1470.0, -132.0, 70.0, 2.0], [2534.0, -520.0, 430.0, 89.0], [2572.0, -480.0, 380.0, 91.0], [2690.0, -40.0, 50.0, 0.0]]:
			k.mark(Kit.K.TYRE, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), 14.0), Kit.F.TOP, Color.BLACK, 0.85, Vector4(7.0, 0.0, 0.0, 0.0), float(e[3]))
		for x in [2470.0, 2628.0]:      # 랙 옆 통로의 흰 선
			k.mark(Kit.K.STRIPE, Vector3(float(x), gy, -660.0), Vector2(560.0, 2.4), Kit.F.TOP, Color(0.34, 0.36, 0.34), 0.55, Vector4.ZERO, 90.0)
	k.mark(Kit.K.OIL, Vector3(618.0, gy, -168.0), Vector2(48.0, 17.0), Kit.F.TOP, Color.BLACK, 0.7)
	k.mark(Kit.K.OIL, Vector3(1330.0, gy, -56.0), Vector2(34.0, 9.0), Kit.F.TOP, Color.BLACK, 0.5)
	k.mark(Kit.K.STRIPE, Vector3(700.0, gy, -250.0), Vector2(420.0, 2.2), Kit.F.TOP, Color(0.34, 0.36, 0.34), 0.62)      # 문 앞을 비워 두라는 흰 선
	# 창틀의 귀퉁이와 배관의 고정쇠에서 흘러내린 물 자국
	for e in [[92.0, 222.0, 11.0, 38.0], [540.0, 236.0, 13.0, 54.0], [934.0, 220.0, 9.0, 38.0], [1286.0, 238.0, 12.0, 58.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), WALL), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, WET, 0.75, Vector4(5.0, 0.4, 0.0, 0.0))
	for e in [[330.0, 230.0, 7.0, 32.0], [1180.0, 244.0, 8.0, 44.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), WALL), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, RUSTY, 0.6, Vector4(4.0, 0.2, 0.0, 0.0))
	k.mark(Kit.K.SOOT, Vector3(1361.0, 372.0, WALL), Vector2(52.0, 58.0), Kit.F.WALL, Color(0.040, 0.044, 0.042), 0.40)      # 공조기 위로 그을린 자국
	# 콘크리트 턱의 긁힌 자국과 젖은 밑단
	for e in [[338.0, 566.0, 16.0, 20.0], [700.0, 560.0, 40.0, 22.0], [1110.0, 572.0, 22.0, 18.0]]:
		k.mark(Kit.K.SCUFF, Vector3(float(e[0]), float(e[1]), WALL + 2.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.070, 0.074, 0.070), 0.75)
	k.mark(Kit.K.DAMP, Vector3(74.0, 578.0, WALL + 2.0), Vector2(52.0, 30.0), Kit.F.WALL, Color.BLACK, 0.85)
	k.mark(Kit.K.BLEACH, Vector3(60.0, 540.0, WALL + 2.0), Vector2(34.0, 26.0), Kit.F.WALL, Color(0.40, 0.42, 0.40), 0.35, Vector4(6.0, 0.0, 0.0, 0.0))
	# 방화벽. 셔터 위와 모서리에 오래 흘러내린 자국이 있다
	k.mark(Kit.K.RUN, Vector3(2656.0, 180.0, -16.0), Vector2(16.0, 250.0), Kit.F.WALL, WET, 0.70, Vector4(6.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(2806.0, 230.0, -16.0), Vector2(20.0, 130.0), Kit.F.WALL, WET, 0.60, Vector4(6.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.DAMP, Vector3(2930.0, 20.0, -16.0), Vector2(60.0, 210.0), Kit.F.WALL, Color.BLACK, 0.7)
	k.mark(Kit.K.SCUFF, Vector3(2654.0, 560.0, -16.0), Vector2(12.0, 36.0), Kit.F.WALL, Color(0.070, 0.074, 0.070), 0.8)
	k.mark(Kit.K.SCUFF, Vector3(2734.0, 566.0, -45.0), Vector2(58.0, 26.0), Kit.F.WALL, Color(0.060, 0.064, 0.060), 0.6)
	for i in DOORS.size():
		k.letters(str(i + 1), Vector3(float(DOORS[i][0]), 231.0, WALL), 45.0, Kit.F.WALL, PAINT_W, 0.86)
	k.letters("a", Vector3(2734.0, 250.0, -16.0), 128.0, Kit.F.WALL, PAINT_W, 0.80)
	k.letters("dock", Vector3(690.0, 284.0, WALL), 36.0, Kit.F.WALL, PAINT_W, 0.80)
	k.letters("office", Vector3(1261.0, 497.0, HUT), 21.0, Kit.F.WALL, PAINT_W, 0.90)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	# 짐칸에서 되비쳐 도크의 바닥에 깔리는 빛
	k.rect_light(Vector3(850.0, 540.0, WALL - 40.0), Vector3(56.0, 0.0, 0.0), Vector3(0.0, 54.0, 0.0), Vector3(0.0, 0.30, 1.0), Cool.WHITE, 9.0, 60.0, 88.0, G.TAIL)
	# 이름을 비추는 형광등 하나. 다른 등은 모두 문에 달려 있다
	c.wall_tube(Vector3(690.0, 246.0, WALL + 36.0), 46.0, WALL, 42.0, {"group": G.DOCK, "feed": 40.0, "way": Vector3(0.0, 0.90, -0.44)})
	c.wall_tube(Vector3(2734.0, 356.0, 4.0), 30.0, -16.0, 16.0, {"group": G.DOCK, "feed": 34.0, "way": Vector3(0.0, 0.94, -0.34)})
	# 분류 구역의 고천장 등
	c.highbay(LAMP, 32.0, 300.0, UP, {"group": G.HALL, "inner": 44.0, "outer": 66.0})
	_in("mid")
	c.highbay(Vector3(1690.0, 34.0, -1090.0), 30.0, 120.0, UP, {"group": G.FAR})
	c.highbay(Vector3(2535.0, 40.0, -1130.0), 28.0, 90.0, UP, {"group": G.FAR, "inner": 40.0, "outer": 62.0})
	_in("near")
	c.fill(-200.0, 3200.0, 150.0, 0.29, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
	# 들어온 문 위의 등
	k.kind = Kit.LENS
	k.solid(Vector3(24.0, 486.0, -248.0), Vector3(27.0, 491.0, -224.0), Kit.M.LAMP, {"tint": Cool.TUBE, "b": Vector4(5.0, 0.0, 0.0, 0.0)}, {"sides": "r"})
	k.kind = Kit.SOLID
	k.rect_light(Vector3(33.0, 492.0, -236.0), Vector3(0.0, 0.0, 11.0), Vector3(2.4, 0.0, 0.0), Vector3(0.30, 0.95, 0.06), Cool.WHITE, 60.0, 66.0, 88.0, G.ENTRY)
