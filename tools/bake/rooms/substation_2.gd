extends RefCounted

# 변전소의 셋째 방(2막). 배전 제어실이다. 마당의 셋째 변압기에서 온 굵은 덕트가 왼쪽 벽을 뚫고 들어와 첫 배전반으로 내려간다.
# 전기는 배전반 묶음을 지나며 케이블로 갈라지고, 케이블은 천장 밑의 선반에 모여 오른쪽으로 갈수록 불어나다가 바닥의 수직구로 쏟아져 내려간다.
# 뒷벽에는 그 길을 그대로 그린 계통도가 있다. 앞의 두 방에서 지나온 변압기 셋이 여기서는 동그라미 셋이다.
#
# 빛은 셋이고 한 화면에 하나씩만 주인이다. 왼쪽은 마당의 투광등이 창으로 비껴 들어 바닥에 창살 그림자를 눕히고, 가운데는 천장의 형광등 한 줄이 통로를 비추고,
# 오른쪽은 수직구 속의 작업등이 케이블을 밑에서 비춘다. 배전반의 계기 창은 저마다 켜져 있어 통로의 바닥에 비친다.
#     python tools/bake/bake.py shoot substation_2 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view substation_2 <그림.jpg> --cam "640,440;1150,440;1650,440;2160,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const PowerParts: GDScript = preload("res://tools/bake/parts/Power.gd")

const ROOM: String = "substation_2"
const LEFT: float = -320.0          # 짓는 양 끝
const RIGHT: float = 3140.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const SIDE: float = 40.0            # 왼쪽 벽의 안쪽 면. 덕트와 들어온 문이 있다
const BACK: float = -430.0          # 뒷벽의 앞면
const CEIL: float = 86.0            # 천장의 아랫면
const UP: float = -300.0            # 짓는 가장 높은 곳
const ROW: float = -296.0           # 뒷줄 배전반의 앞면
const FRONT: float = -60.0          # 앞줄 배전반의 앞면
const PANE := Rect2(196.0, 196.0, 372.0, 290.0)       # 마당을 내다보는 창
const BOARD := Rect2(716.0, 150.0, 1240.0, 232.0)     # 계통도
const PIT := Rect2(2204.0, -402.0, 190.0, 108.0)      # 케이블이 내려가는 수직구(x, z, 너비, 깊이)
const TRAY: float = 136.0           # 케이블 선반의 밑면
const SUN := Vector3(-300.0, -90.0, -1290.0)          # 마당의 투광등. 창 밖 왼쪽 위에 있어 보이지 않는다

# 빛 묶음(비트)
enum G { KEY = 1, YARD = 2, FILL = 8, DOOR = 16, LOW = 32, PIT = 64, BOARD = 128, CELL = 256, EAST = 512, OUT = 1024 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var w: RefCounted = null
var map: Dictionary = MapData.room("route_substation", 2)
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.LOW, "fog_lights": 0,
		"fog": 0.00050, "fog_g": 0.42, "amb": Vector4(0.0034, 0.0040, 0.0037, 0.026),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	var out: Dictionary = {
		"mid": {"scale": 1.3, "spp": 72, "far": 9000.0, "together": 0.006, "lights": G.OUT},
		"near": {"scale": 1.68, "spp": 72},
		"low": {"scale": 1.1, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}.merged(Night.zones())
	out["far"]["far"] = 60000.0
	return out

func beams() -> Array:
	return [
		{"name": "yard", "from": SUN, "to": Vector3(420.0, 600.0, -1000.0), "wide": 46.0, "fog_lights": G.OUT, "fog": 0.00036, "behind": -6000.0, "stop": -2000.0, "soft": [30.0, 40.0, 200.0], "order": [[-1500.0, 0.6], [-700.0, 0.4]]},
		{"name": "pane", "from": Vector3(400.0, 150.0, BACK), "to": Vector3(640.0, 600.0, -140.0), "wide": 74.0, "fog_lights": G.YARD, "fog": 0.0010, "behind": -6000.0, "stop": BACK, "soft": [270.0, 30.0, 160.0], "order": [[-340.0, 0.52], [-232.0, 0.16], [-58.0, 0.32]]},
		{"name": "pit", "from": Vector3(PIT.get_center().x, 640.0, -350.0), "to": Vector3(PIT.get_center().x + 8.0, 170.0, -350.0), "wide": 17.0, "fog_lights": G.PIT, "fog": 0.0016, "behind": -6000.0, "stop": BACK, "soft": [160.0, 20.0, 60.0], "order": [[-290.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Cool.new(kit)
	w = PowerParts.new(kit)
	D = c.decks(map)
	_yard()
	k.zone = "near"
	_shell()
	_board()
	_rows()
	_duct()
	_cables()
	_decks()
	_exit()
	_below()
	_wear()
	_lights()

func _conc(tint: float = 0.9, side: float = 124.0) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(side, 96.0, 0.9, 0.5), "wear": 0.4, "r": 1.0, "takes": true}

# ── 창밖. 방금 지나온 변압기 마당 ─────────────────────────────

func _yard() -> void:
	var s: RefCounted = Night.new(k, GROUND)
	s.sky({"top": Color(0.0040, 0.0060, 0.0054), "low": Color(0.0200, 0.0262, 0.0232), "glow": Color(0.0240, 0.0232, 0.0178), "reach": 74.0, "clouds": 0.7, "horizon": 286.0, "seed": 57})
	k.zone = "mid"
	k.solid(Vector3(-2600.0, GROUND + 3.0, -2300.0), Vector3(3000.0, GROUND + 60.0, BACK - 44.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(196.0, 152.0, 0.9, 0.9)}, {"sides": "t", "look": "yard"})
	# 시설의 옆 동. 창 너머의 하늘을 반쯤 가린다
	k.solid(Vector3(-1400.0, 150.0, -2300.0), Vector3(1500.0, GROUND + 6.0, -2050.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.40, "b": Vector4(150.0, 128.0, 0.9, 0.6), "r": 1.0}, {"sides": ""})
	w.transformer(70.0, 486.0, 384.0, GROUND + 2.0, -1080.0, -1310.0, {"ribs": [92.0, 150.0, 232.0, 288.0, 372.0, 462.0], "ladder": 336.0, "tint": PowerParts.CASE * 1.08})
	w.radiator(-104.0, 54.0, 366.0, 574.0, -1080.0, -1240.0, {"pitch": 9.0, "legs": GROUND + 2.0})
	w.oil_drum(330.0, 520.0, 314.0, -1262.0, 32.0, 384.0, 346.0)
	for e in [[122.0, -9.0], [208.0, 0.0], [294.0, 9.0]]:
		w.bushing(Vector3(float(e[0]), 384.0 + absf(float(e[1])) * 0.33, -1180.0), float(e[1]), 116.0, 16.4, true)
	w.firewall(640.0, 730.0, 176.0, GROUND + 2.0, -1010.0, -1620.0, 89)

# ── 방의 껍데기 ─────────────────────────────────────────────

func _shell() -> void:
	var wall: int = c.wall_with(LEFT, RIGHT, UP, GROUND + 8.0, BACK, Kit.M.CONCRETE, _conc(0.52, 148.0), [PANE], 44.0)
	# 창의 속벽. 벽의 두께가 보인다. 창턱의 윗면은 창틀의 아래 테 뒤에 숨긴다. 마당의 빛을 비스듬히 받아서 아무리 검은 것을 덮어도 흰 줄이 된다
	k.face(wall, "r", Vector3(PANE.position.x - 8.0, PANE.position.y, BACK - 44.0), Vector3(PANE.position.x, PANE.end.y, BACK))
	k.face(wall, "l", Vector3(PANE.end.x, PANE.position.y, BACK - 44.0), Vector3(PANE.end.x + 8.0, PANE.end.y, BACK))
	k.face(wall, "b", Vector3(PANE.position.x, PANE.position.y - 8.0, BACK - 44.0), Vector3(PANE.end.x, PANE.position.y, BACK))
	# 창틀
	c.sash(PANE.position.x, PANE.end.x, PANE.position.y, PANE.end.y - 1.5, BACK - 8.0, [292.0, 380.0, 478.0], [[PANE.position.x, PANE.end.x, 290.0], [PANE.position.x, PANE.end.x, 392.0]], {"tint": PowerParts.MAST * 0.7, "wide": 6.0, "deep": 3.0})
	k.card(BACK - 5.0)      # 가로 살과 아래 테의 앞에 세운 얇은 날. 살의 윗면은 마당의 빛을 거울처럼 되비쳐 흰 줄이 되므로 보는 쪽에서 가린다
	for y in [286.7, 388.7, PANE.end.y - 1.5 - 3.8]:
		k.block(Vector3(PANE.position.x + 3.0, float(y) - 1.5, BACK - 5.0), Vector3(PANE.end.x - 3.0, float(y) + 1.0, BACK - 4.4), Kit.M.PLAIN, Cool.DULL)
	k.uncard()
	# 왼쪽 벽
	k.solid(Vector3(LEFT, UP, BACK), Vector3(SIDE, GROUND, EDGE - 40.0), Kit.M.CONCRETE, _conc(0.64, 148.0), {"sides": "r"})
	# 들어온 철문
	k.solid(Vector3(SIDE, GROUND - 94.0, -262.0), Vector3(SIDE + 4.0, GROUND, -206.0), Kit.M.PAINT, {"tint": PowerParts.MAST * 1.3, "wear": 0.3, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(SIDE + 4.0, GROUND - 88.0, -257.0), Vector3(SIDE + 6.0, GROUND - 2.0, -211.0), Kit.M.PAINT, {"tint": Color(0.170, 0.186, 0.176), "wear": 0.3, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4}, {"sides": "r"})
	# 천장과 그 위. 앞뒤로 뻗은 보가 띄엄띄엄 걸려 있다
	var o: Dictionary = _conc(0.60)
	o["b"] = Vector4(148.0, 110.0, 0.3, 0.0)
	k.solid(Vector3(LEFT, CEIL - 26.0, BACK), Vector3(RIGHT, CEIL, EDGE), Kit.M.CONCRETE, o, {"sides": "b"})
	c._core(Vector3(LEFT, UP, BACK), Vector3(RIGHT, CEIL - 22.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})
	for x in [262.0, 742.0, 1010.0, 1474.0, 1770.0, 2150.0, 2560.0]:
		k.solid(Vector3(float(x) - 9.0, CEIL - 1.0, BACK), Vector3(float(x) + 9.0, CEIL + 17.0, -33.0), Kit.M.CONCRETE, _conc(0.56, 0.0), {"sides": "lrb"})
	k.solid(Vector3(LEFT, CEIL - 1.0, -34.0), Vector3(RIGHT, CEIL + 19.0, -14.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(0.0, 0.0, 0.8, 0.4), "r": 1.0}, {"sides": "b"})      # 앞쪽의 큰 보. 뒤에서 온 보들이 여기에 걸린다
	# 바닥. 들어 올린 마룻바닥이라 두 자짜리 판을 깔았다. 닦아 놓은 판이라 빛이 비친다. 수직구가 뚫려 있다
	var a: Vector2 = PIT.position
	var b: Vector2 = PIT.end
	var tile: Dictionary = {"tint": Color(0.092, 0.106, 0.098), "b": Vector4(19.2, 0.44, 0.0, 0.0), "seed": 21, "takes": true}
	floor_ = k.mass(Vector3(LEFT, GROUND, BACK), Vector3(RIGHT, GROUND + 10.0, EDGE), {"sides": "t", "look": "floor"})
	for e in [[LEFT, a.x, BACK, EDGE], [b.x, RIGHT, BACK, EDGE], [a.x, b.x, BACK, a.y], [a.x, b.x, b.y, EDGE]]:
		k.block(Vector3(float(e[0]), GROUND, float(e[2])), Vector3(float(e[1]), GROUND + 9.0, float(e[3])), Kit.M.FLOOR, tile)
	c.lip(LEFT, RIGHT, GROUND - 0.15, 3.0, EDGE + 0.25, 0.14)
	k.close()
	# 수직구의 뒷벽과 테
	k.solid(Vector3(a.x, GROUND, a.y - 6.0), Vector3(b.x, GROUND + 90.0, a.y), Kit.M.CONCRETE, _conc(0.8, 0.0), {"sides": ""})
	k.solid(Vector3(a.x - 5.0, GROUND - 5.0, b.y), Vector3(b.x + 5.0, GROUND + 1.0, b.y + 5.0), Kit.M.PAINT, {"tint": PowerParts.MAST * 0.7, "wear": 0.4, "r": 0.6}, {"sides": "t"})
	p.railing(a.x - 4.0, b.x + 4.0, GROUND, b.y + 8.0, 34.0, 48.0, PowerParts.MAST * 0.6, 1.4, true)

# ── 계통도 ─────────────────────────────────────────────────

const FACE: float = BACK + 9.0      # 계통도 판의 앞면
const HIGH: float = 188.0           # 들어오는 높은 전압의 모선
const LOW_BUS: float = 302.0        # 나가는 낮은 전압의 모선

func _ink(x0: float, y0: float, x1: float, y1: float, half: float, power: float) -> void:
	k.block(Vector3(minf(x0, x1) - half, minf(y0, y1) - half, FACE), Vector3(maxf(x0, x1) + half, maxf(y0, y1) + half, FACE + 0.7), Kit.M.GLOW, {"tint": PowerParts.TUBE, "b": Vector4(power, 0.0, 0.0, 0.0)})

# 차단기를 뜻하는 네모. 닫혀 있으면 속이 차고 열려 있으면 비어 있다
func _switch(x: float, y: float, half: float, shut: bool) -> void:
	k.block(Vector3(x - half - 1.0, y - half - 1.0, FACE), Vector3(x + half + 1.0, y + half + 1.0, FACE + 0.9), Kit.M.PLAIN, {"tint": Color(0.030, 0.036, 0.033), "takes": false})
	k.block(Vector3(x - half, y - half, FACE + 0.6), Vector3(x + half, y + half, FACE + 1.3), Kit.M.GLOW, {"tint": PowerParts.TUBE, "b": Vector4(0.16 if shut else 0.012, 0.0, 0.0, 0.0)})
	if not shut:
		k.block(Vector3(x - half + 1.3, y - half + 1.3, FACE + 1.0), Vector3(x + half - 1.3, y + half - 1.3, FACE + 1.6), Kit.M.PLAIN, {"tint": Color(0.020, 0.024, 0.022), "takes": false})

func _ring(x: float, y: float, r: float, power: float) -> void:
	k.bar(Kit.S.TUBE, Vector3(x, y, FACE + 0.2), Vector3(x, y, FACE + 1.2), r, r, Kit.M.GLOW, {"a": Vector4(1.6 + r * 0.05, 0.0, 0.0, 0.0), "tint": PowerParts.TUBE, "b": Vector4(power, 0.0, 0.0, 0.0)})

func _board() -> void:
	var a: Vector2 = BOARD.position
	var b: Vector2 = BOARD.end
	const LONG: float = 0.024       # 긴 줄의 밝기. 밝으면 밟는 턱으로 보인다
	const SHORT: float = 0.075
	k.mass(Vector3(a.x - 8.0, a.y - 8.0, BACK), Vector3(b.x + 8.0, b.y + 8.0, FACE + 4.0), {"sides": "tblr", "tol": 6.0})
	k.block(Vector3(a.x, a.y, BACK), Vector3(b.x, b.y, FACE), Kit.M.PLAIN, {"tint": Color(0.034, 0.042, 0.038), "r": 0.0, "b": Vector4(0.2, 0.0, 0.0, 0.0), "seed": 7, "takes": true})
	for x in [872.0, 1096.0, 1210.0, 1452.0, 1604.0, 1764.0]:      # 판의 이음매
		k.block(Vector3(float(x) - 0.5, a.y, FACE - 0.2), Vector3(float(x) + 0.5, b.y, FACE + 0.2), Kit.M.PLAIN, {"tint": Color(0.012, 0.014, 0.013), "takes": false})
	for e in [[a.x - 8.0, a.y - 8.0, b.x + 8.0, a.y], [a.x - 8.0, b.y, b.x + 8.0, b.y + 8.0], [a.x - 8.0, a.y, a.x, b.y], [b.x, a.y, b.x + 8.0, b.y]]:
		k.block(Vector3(float(e[0]), float(e[1]), BACK), Vector3(float(e[2]), float(e[3]), FACE + 4.0), Kit.M.PLAIN, {"tint": PowerParts.MAST * 0.34, "r": 0.4, "b": Vector4(0.0, 0.0, 0.0, 1.0), "takes": false})
	# 높은 전압. 가는 줄 하나가 변압기 셋을 지난다
	_ink(a.x + 14.0, HIGH, 1412.0, HIGH, 1.0, LONG)
	_switch(746.0, HIGH, 3.6, true)
	# 변압기 셋. 마당에서 본 차례와 크기 그대로다
	for e in [[816.0, 10.0, "t1"], [1010.0, 14.0, "t2"], [1356.0, 20.0, "t3"]]:
		var x: float = float(e[0])
		var r: float = float(e[1])
		var one: float = HIGH + 30.0 + r
		_ink(x, HIGH, x, HIGH + 30.0, 1.0, SHORT)
		_switch(x, HIGH + 15.0, 4.2, true)
		_ring(x, one, r, 0.10)
		_ring(x, one + r * 1.24, r, 0.10)
		_ink(x, one + r * 2.24, x, LOW_BUS, 1.0 + r * 0.05, SHORT)
		k.letters(str(e[2]), Vector3(x + r + 21.0, one + r * 0.62, FACE), 20.0, Kit.F.WALL, Color(0.30, 0.32, 0.30), 1.0)
	# 낮은 전압. 변압기가 클수록 줄이 굵다
	for e in [[758.0, 914.0, 1.3], [944.0, 1238.0, 1.9], [1270.0, 1878.0, 2.8]]:
		_ink(float(e[0]), LOW_BUS, float(e[1]), LOW_BUS, float(e[2]), LONG)
	_switch(929.0, LOW_BUS, 4.6, false)
	_switch(1254.0, LOW_BUS, 5.0, true)
	for e in [[782.0, 344.0, 1], [872.0, 350.0, 1], [974.0, 340.0, 1], [1062.0, 352.0, 0], [1122.0, 340.0, 1], [1206.0, 346.0, 1], [1306.0, 342.0, 1], [1424.0, 350.0, 0], [1482.0, 340.0, 1]]:
		var on: bool = int(e[2]) == 1
		_ink(float(e[0]), LOW_BUS, float(e[0]), float(e[1]), 1.1, SHORT if on else 0.006)
		_switch(float(e[0]), LOW_BUS + 17.0, 4.0, on)
		_ink(float(e[0]) - 3.6, float(e[1]), float(e[0]) + 3.6, float(e[1]), 1.1, SHORT if on else 0.006)
	# 오른쪽 넷은 한 줄로 모여 판 밑으로 내려간다. 케이블이 수직구로 내려가는 자리다
	for x in [1580.0, 1652.0, 1704.0, 1816.0]:
		_ink(float(x), LOW_BUS, float(x), 356.0, 1.3, SHORT)
		_switch(float(x), LOW_BUS + 19.0, 4.4, true)
	_ink(1580.0, 356.0, 1916.0, 356.0, 3.2, LONG)
	_ink(1916.0, 356.0, 1916.0, b.y - 4.0, 3.2, LONG)
	k.close()
	# 판의 윗변을 따라 단 등갓. 관은 갓 속에 있어 보이지 않고 판의 윗부분만 쓸어내린다
	k.solid(Vector3(a.x - 8.0, a.y - 20.0, BACK), Vector3(b.x + 8.0, a.y - 9.0, BACK + 50.0), Kit.M.PAINT, {"tint": PowerParts.MAST * 0.7, "wear": 0.2, "r": 1.0}, {"sides": "b"})

# ── 배전반 ─────────────────────────────────────────────────

func _rows() -> void:
	# 뒷줄. 오른쪽으로 갈수록 길고 높다
	for e in [[[598.0, 666.0, 716.0, 762.0], 502.0, "wgp"], [[814.0, 864.0, 910.0, 970.0, 1018.0], 494.0, "wnwg"], [[1082.0, 1136.0, 1182.0, 1244.0, 1292.0, 1348.0], 484.0, "pwvwg"],
		[[1442.0, 1498.0, 1544.0, 1608.0, 1664.0, 1710.0, 1774.0, 1828.0], 470.0, "wgwnpww"]]:
		w.switchgear(e[0], float(e[1]), GROUND, ROW, BACK + 26.0, str(e[2]), {"spill": 0.9, "group": G.CELL})
	# 앞줄. 발판을 이고 선 셋이다
	w.switchgear([536.0, 594.0, 644.0, 704.0], D[0].z + 8.0, GROUND, FRONT, -170.0, "wgn", {"spill": 1.4, "group": G.CELL, "glow": 0.34})
	w.switchgear([1071.0, 1118.0, 1180.0, 1229.0], D[1].z + 8.0, GROUND, FRONT, -170.0, "pwg", {"spill": 1.4, "group": G.CELL, "glow": 0.34})
	# 셋째는 케이블 칸의 문을 열어 두었다. 케이블이 바닥 밑에서 올라와 물리는 것이 보인다
	w.switchgear([1621.0, 1667.0], D[2].z + 8.0, GROUND, FRONT, -170.0, "g", {"spill": 0.5, "group": G.CELL, "glow": 0.34})
	w.switchgear([1723.0, 1779.0], D[2].z + 8.0, GROUND, FRONT, -170.0, "n")
	w.opened(1667.0, 1723.0, D[2].z + 8.0, 500.0, GROUND, FRONT, -170.0, 1779.0, {"group": G.CELL, "power": 34.0, "lines": [
		[1676.0, 1677.0, 2.8, 0], [1683.0, 1681.0, 2.0, 1], [1689.0, 1688.0, 3.4, 0], [1698.0, 1691.0, 2.2, 1], [1703.0, 1701.0, 2.6, 1], [1709.0, 1704.0, 3.0, 0], [1715.0, 1713.0, 2.2, 1]]})

# 마당에서 온 덕트. 왼쪽 벽을 뚫고 들어와 천장 밑을 지나 첫 배전반으로 내려간다
func _duct() -> void:
	const Y0: float = 124.0
	const Y1: float = 172.0
	const Z1: float = -270.0
	const Z0: float = -326.0
	var skin: Dictionary = {"tint": Color(0.200, 0.216, 0.208), "wear": 0.12, "r": 1.6, "b": Vector4(0.7, 0.0, 0.0, 0.4), "takes": true}
	k.solid(Vector3(SIDE, Y0, Z0), Vector3(664.0, Y1, Z1), Kit.M.PAINT, skin, {"sides": "br"})
	k.solid(Vector3(606.0, Y1 - 1.0, Z0), Vector3(660.0, 503.0, Z1), Kit.M.PAINT, skin, {"sides": "lr"})
	k.card(Z1 + 4.0)
	for x in [58.0, 178.0, 272.0, 402.0, 506.0, 598.0]:
		p.plate(Vector3(float(x) - 4.0, Y0 - 4.0, Z1 - 2.0), Vector3(float(x) + 4.0, Y1 + 4.0, Z1 + 4.0), PowerParts.CASE * 0.9)
	for y in [186.0, 296.0, 388.0, 492.0]:
		p.plate(Vector3(602.0, float(y) - 4.0, Z1 - 2.0), Vector3(664.0, float(y) + 4.0, Z1 + 4.0), PowerParts.CASE * 0.9)
	k.uncard()
	for x in [140.0, 330.0, 548.0]:
		for z in [Z1 + 6.0, Z0 - 6.0]:
			c.dull(Vector3(float(x), CEIL, float(z)), Vector3(float(x), Y1 + 6.0, float(z)), 1.3)
		k.solid(Vector3(float(x) - 3.0, Y1 + 4.0, Z0 - 9.0), Vector3(float(x) + 3.0, Y1 + 10.0, Z1 + 9.0), Kit.M.PAINT, {"tint": PowerParts.MAST * 0.7, "wear": 0.3}, {"sides": "b"})

# 천장 밑의 케이블 선반과 수직구로 쏟아지는 케이블
func _cables() -> void:
	var lines: Array = []
	for e in [[826.0, -388.0, 4.6], [960.0, -379.0, 3.4], [1010.0, -371.0, 4.0], [1130.0, -363.0, 5.0], [1262.0, -354.0, 3.8], [1300.0, -346.0, 3.0], [1470.0, -339.0, 4.8], [1560.0, -330.0, 5.4], [1690.0, -321.0, 4.2], [1800.0, -313.0, 5.0]]:
		lines.append([float(e[0]), 2150.0, float(e[1]), float(e[2])])
	w.tray(800.0, 2168.0, TRAY, -304.0, -396.0, lines, [846.0, 1064.0, 1330.0, 1540.0, 1846.0, 2068.0], CEIL)
	w.downpour(2130.0, TRAY, GROUND + 26.0, -350.0, BACK, [[2224.0, 5.4], [2236.0, 4.0], [2246.0, 5.0], [2272.0, 6.2], [2284.0, 4.4], [2293.0, 3.6], [2304.0, 5.6], [2318.0, 4.6], [2346.0, 6.0], [2359.0, 5.0], [2370.0, 3.8]], [[236.0, 2214.0, 2330.0], [352.0, 2212.0, 2382.0], [486.0, 2214.0, 2384.0]])

# ── 발판과 차단기 ───────────────────────────────────────────

func _decks() -> void:
	w.bench(D[0].x, D[0].y, D[0].z, FRONT, [D[0].x + 22.0, D[0].y - 24.0])
	w.bench(D[1].x, D[1].y, D[1].z, FRONT, [D[1].x + 24.0, D[1].y - 20.0])
	w.bench(D[2].x, D[2].y, D[2].z, FRONT, [D[2].x + 20.0, D[2].y - 22.0])
	# 레버는 둘째 배전반의 위에 있다. 이 방의 전기를 모두 끊는 차단기다
	k.letters("breaker", Vector3((D[1].x + D[1].y) * 0.5, 498.5, FRONT), 17.0, Kit.F.WALL, Color(0.40, 0.42, 0.40), 0.9)
	# 오른쪽 끝의 발판. 제 다리로 서고, 밑에는 쓰지 않는 예비 함이 있다
	c.stand(D[3].x, D[3].y, D[3].z, GROUND, -66.0, 6.4, {"rail": 33.0, "brace": false, "feet": [D[3].x + 11.0, D[3].y - 11.0]})
	p.ladder(D[3].y - 24.0, D[3].z + 6.0, GROUND, -60.0, 8.0, PowerParts.MAST * 0.8)
	w.switchgear([D[3].x + 22.0, D[3].x + 116.0], 470.0, GROUND, -76.0, -150.0, "w", {"glow": 0.34, "spill": 1.0, "group": G.CELL})
	k.letters("spare", Vector3(D[3].x + 69.0, 489.0, -76.0), 17.0, Kit.F.WALL, Color(0.40, 0.42, 0.40), 0.9)

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = floor_
	dev.mount(map, ROOM, BACK, Kit.M.CONCRETE, {"tint": Parts.CONC * 0.74, "b": Vector4(124.0, 96.0, 0.6, 0.2), "wear": 0.3, "r": 1.0, "takes": true})
	placed = dev.place(map, ROOM)

# ── 바닥 밑의 케이블실 ───────────────────────────────────────

func _below() -> void:
	k.zone = "low"
	var low: float = w.trough(LEFT, RIGHT, GROUND, EDGE, {"deep": 122.0, "fat": 1.7, "many": [5, 7, 6], "walls": [420.0, 1290.0, 2030.0], "split": true})
	c._core(Vector3(LEFT, low - 3.0, -40.0), Vector3(RIGHT, 1000.0, EDGE - 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 61})
	for e in [[330.0, 40.0], [1176.0, 22.0], [1926.0, 46.0]]:
		c.bulb(Vector3(float(e[0]), GROUND + 24.0, -26.0), 3.4, float(e[1]), {"group": G.LOW, "col": PowerParts.WHITE, "glass": PowerParts.TUBE, "shine": 2.0})
	k.rect_light(Vector3(1400.0, 330.0, 760.0), Vector3(1900.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), PowerParts.WHITE, 0.34, 70.0, 89.0, G.LOW)      # 바닥 밑의 앞면이 검게 뭉개지지 않게 받치는 빛
	k.zone = "near"

# ── 때와 글자 ───────────────────────────────────────────────

func _wear() -> void:
	const PAINT_W := Color(0.300, 0.325, 0.308)
	k.letters("room", Vector3(118.0, 268.0, BACK), 33.0, Kit.F.WALL, PAINT_W, 0.96)
	k.letters("control", Vector3(118.0, 312.0, BACK), 33.0, Kit.F.WALL, PAINT_W, 0.96)
	const GRIME := Color(0.050, 0.052, 0.048)
	for e in [[214.0, 494.0, 12.0, 52.0], [548.0, 494.0, 9.0, 44.0], [664.0, 90.0, 10.0, 110.0], [2030.0, 90.0, 14.0, 130.0], [2540.0, 90.0, 9.0, 90.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + float(e[3]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, GRIME, 0.7, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(2088.0, 300.0, BACK), Vector2(26.0, 84.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 78.0)
	# 문 앞과 통로에 난 발자취, 창 밑에 들이친 물
	k.mark(Kit.K.SCUFF, Vector3(120.0, GROUND, -150.0), Vector2(70.0, 60.0), Kit.F.TOP, Color(0.13, 0.14, 0.13), 0.5)
	k.mark(Kit.K.SCUFF, Vector3(930.0, GROUND, -24.0), Vector2(110.0, 18.0), Kit.F.TOP, Color(0.13, 0.14, 0.13), 0.4)
	k.mark(Kit.K.SCUFF, Vector3(2670.0, GROUND, -20.0), Vector2(70.0, 22.0), Kit.F.TOP, Color(0.13, 0.14, 0.13), 0.5)
	k.mark(Kit.K.POOL, Vector3(300.0, GROUND, -390.0), Vector2(70.0, 22.0), Kit.F.TOP, Color(0.020, 0.022, 0.021), 0.9)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	# 마당의 투광등. 창으로 비껴 들어 통로에 창살 그림자를 눕힌다
	k.rect_light(SUN, Vector3(40.0, 0.0, 20.0), Vector3(0.0, 30.0, 10.0), (Vector3(600.0, 600.0, -160.0) - SUN).normalized(), PowerParts.WHITE, 11000.0, 30.0, 46.0, G.YARD)
	k.rect_light(SUN, Vector3(40.0, 0.0, 20.0), Vector3(0.0, 30.0, 10.0), (Vector3(420.0, 600.0, -900.0) - SUN).normalized(), PowerParts.WHITE, 620.0, 36.0, 62.0, G.OUT)      # 같은 등이 창밖의 마당을 비추는 몫. 창밖이 하얗게 타지 않게 따로 줄인다
	c.batten(Vector3(870.0, 118.0, -40.0), 56.0, 0.0, Vector3(0.0, 1.0, -0.1), CEIL)
	c.batten(Vector3(1392.0, 118.0, -40.0), 66.0, 430.0, Vector3(0.0, 0.97, -0.24), CEIL, {"group": G.KEY})
	c.batten(Vector3(1938.0, 118.0, -40.0), 56.0, 90.0, Vector3(0.0, 0.97, -0.24), CEIL, {"group": G.EAST, "shine": 3.0})
	c.batten(Vector3(2560.0, 118.0, -150.0), 50.0, 190.0, Vector3(0.0, 0.97, -0.24), CEIL, {"group": G.EAST, "shine": 5.0})
	var a: Vector2 = BOARD.position
	k.rect_light(Vector3(BOARD.get_center().x, a.y - 6.0, BACK + 42.0), Vector3(BOARD.size.x * 0.5, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 0.90, -0.44).normalized(), PowerParts.WHITE, 2.6, 60.0, 88.0, G.BOARD)
	k.rect_light(Vector3(BOARD.get_center().x, BOARD.get_center().y, FACE + 8.0), Vector3(BOARD.size.x * 0.48, 0.0, 0.0), Vector3(0.0, BOARD.size.y * 0.42, 0.0), Vector3(0.0, 0.2, 0.98).normalized(), PowerParts.WHITE, 0.020, 70.0, 89.0, G.BOARD)      # 계통도의 줄들이 방에 보태는 빛
	k.rect_light(Vector3(PIT.get_center().x, GROUND + 44.0, -330.0), Vector3(74.0, 0.0, 0.0), Vector3(0.0, 0.0, 24.0), Vector3(0.0, -0.985, -0.17), PowerParts.WHITE, 70.0, 40.0, 74.0, G.PIT)
	c.fill(-200.0, 3000.0, 150.0, 0.20, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
