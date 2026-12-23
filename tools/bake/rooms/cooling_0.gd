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
const SKIN: float = -260.0          # 송풍실을 가린 강판 벽의 앞면
const FANS: float = -640.0          # 송풍기가 박힌 벽의 앞면
const UP: float = -300.0            # 짓는 가장 높은 곳. 요원이 뛰어오르면 카메라도 오르므로 천장 위까지 채운다
const HALL: float = 16.0            # 흡기 홀의 천장
const ROOF: float = 104.0           # 필터 앞 회랑의 천장
const SUN: Vector3 = Vector3(-120.0, -578.0, -1800.0)      # 마당의 투광등

# 송풍기의 축. 두 줄 네 칸이다. 셋째 수는 초당 도는 각도(라디안)이고 하나는 멎어 있다
const WHEELS: Array = [[2276.0, 300.0, 2.5], [2380.0, 300.0, 2.2], [2484.0, 300.0, 2.7], [2588.0, 300.0, 2.4], [2276.0, 404.0, 2.3], [2380.0, 404.0, 2.6], [2484.0, 404.0, 0.0], [2588.0, 404.0, 2.5]]
const WHEEL_R: float = 42.0
const WINDOW: Rect2 = Rect2(2240.0, 196.0, 236.0, 284.0)

# 빛 묶음(비트)
enum G { KEY = 1, FILTER = 2, FAN = 4, YARD = 8, DOOR = 16, LOW = 64, FILL = 128, PLAIN = 512 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_cooling", 0)
var gy: float = MapData.ground_y(map)
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.PLAIN, "fog_lights": G.YARD | G.LOW | G.FAN,
		"fog": 0.00062, "fog_g": 0.42, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"sky": {"scale": 1.6, "spp": 16, "fog": 0.0, "fog_lights": 0, "clean": [], "far": 110000.0, "together": 1.0},
		"far": {"scale": 1.7, "spp": 96, "lens": 2.0, "focus": -900.0, "far": 9000.0, "together": 0.011, "fog": 0.00007, "fog_lights": 0},
		"mid": {"scale": 1.9, "spp": 80, "lens": 1.0, "focus": -300.0},
		"near": {"scale": 1.9, "spp": 64},
		"low": {"scale": 1.5, "spp": 64},
		"fan": {"spp": 160, "lights": G.PLAIN},      # 도는 그림이라 고른 빛 아래에서 굽는다
	}

func beams() -> Array:
	return [
		{"name": "louver", "from": Vector3(400.0, 80.0, -556.0), "to": Vector3(900.0, 600.0, -240.0), "wide": 34.0, "stop": -584.0, "fog_lights": G.KEY, "order": [[-170.0, 0.62], [-60.0, 0.38]]},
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
	ground = p.ground(map, FANS, EDGE, {"drain": false})
	_hall()
	_filters()
	_duct()
	_skin()
	_decks()
	_exit()
	_lights()
	c.undercroft(map, G.LOW, G.FILL, {"piers": [-40.0, 330.0, 880.0, 1240.0, 1800.0, 2330.0, 2760.0], "lamps": [[150.0, 34.0], [690.0, 44.0], [1400.0, 38.0], [1960.0, 30.0], [2560.0, 44.0]], "valves": [300.0, 1330.0, 2260.0]})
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
	var sky: RefCounted = Night.new(k, gy)
	sky.sky({"top": Color(0.0030, 0.0052, 0.0046), "low": Color(0.0125, 0.0190, 0.0165), "glow": Color(0.0150, 0.0185, 0.0150), "reach": 120.0, "clouds": 0.5, "horizon": 262.0})
	k.solid(Vector3(-2600.0, 640.0, -5200.0), Vector3(4200.0, 700.0, OUT - 60.0), Kit.M.ASPHALT, {"tint": Color(0.090, 0.092, 0.092), "b": Vector4(0.6, 0.6, 0.45, 0.0), "r": 0.6}, {"sides": "t"})
	# 마당 건너의 서버동. 창이 띄엄띄엄 켜져 있다
	var dark: Dictionary = {"tint": Color(0.110, 0.118, 0.115), "takes": false}
	k.solid(Vector3(-2400.0, 20.0, -4600.0), Vector3(640.0, 640.0, -3900.0), Kit.M.PLAIN, dark, {"sides": "r"})
	for e in [[-1500.0, 96.0], [-1180.0, 60.0], [-640.0, 110.0], [-60.0, 70.0], [330.0, 96.0]]:
		k.block(Vector3(float(e[0]), 118.0, -3900.0), Vector3(float(e[0]) + float(e[1]), 140.0, -3896.0), Kit.M.GLOW, {"tint": Cool.TUBE, "b": Vector4(0.34, 0.0, 0.0, 0.0)})
	# 냉각탑. 네모난 칸을 이어 붙인 몸통 위에 통풍구가 하나씩 있다
	k.solid(Vector3(760.0, 170.0, -3500.0), Vector3(1560.0, 640.0, -2900.0), Kit.M.PLAIN, dark, {"sides": "l"})
	for i in 3:
		k.put(Kit.S.CONE, Vector3(890.0 + 268.0 * float(i), 128.0, -3180.0), Vector3(104.0, 44.0, 104.0), Kit.M.PLAIN, {"tint": Color(0.13, 0.138, 0.134), "takes": false, "a": Vector4(92.0, 104.0, 0.0, 0.0)})
	# 마당의 등주 둘. 가까운 것은 머리가 화면 밖에 있고, 먼 것은 켜진 머리가 보인다
	k.bar(Kit.S.CYL, Vector3(SUN.x, SUN.y, SUN.z - 30.0), Vector3(SUN.x, 640.0, SUN.z - 30.0), 7.0, 7.0, Kit.M.PLAIN, dark)
	k.bar(Kit.S.CYL, Vector3(900.0, -50.0, -2330.0), Vector3(900.0, 640.0, -2330.0), 6.0, 6.0, Kit.M.PLAIN, dark)
	p.flood(Vector3(896.0, -28.0, -2300.0), Vector3(640.0, 640.0, -1750.0), Vector2(58.0, 36.0), 1500.0, 30.0, 52.0, G.YARD, Cool.WHITE)

# ── 흡기 댐퍼 벽 ───────────────────────────────────────────

const HEAD: float = 86.0       # 댐퍼의 윗단과 아랫단
const SILL: float = 528.0

func _intake() -> void:
	var w: Dictionary = _conc()
	for e in [[-400.0, 330.0], [378.0, 872.0], [920.0, 1082.0]]:
		k.solid(Vector3(float(e[0]), SILL, OUT), Vector3(float(e[1]), gy, -536.0), Kit.M.CONCRETE, w, {"sides": "t"})
		k.solid(Vector3(float(e[0]), UP, OUT), Vector3(float(e[1]), HEAD, -542.0), Kit.M.CONCRETE, w, {"sides": "b"})
	for e in [[330.0, 378.0], [872.0, 920.0], [1082.0, 1100.0]]:
		k.solid(Vector3(float(e[0]), UP, OUT), Vector3(float(e[1]), gy, -508.0), Kit.M.CONCRETE, _conc(1.0, 1000.0), {"sides": "lr"})
	# 왼쪽 칸은 닫혀 있고, 가운데는 활짝, 오른쪽은 반쯤 열려 있다
	c.louver(-160.0, 326.0, HEAD, SILL, LOUVER, 84.0, {"posts": [10.0, 170.0], "link": 308.0})
	c.louver(382.0, 868.0, HEAD, SILL, LOUVER, 16.0, {"posts": [540.0, 712.0], "link": 850.0})
	c.louver(924.0, 1078.0, HEAD, SILL, LOUVER, 60.0, {"link": 942.0})
	c.actuator(Vector3(896.0, 330.0, -508.0), -1.0, 40.0)
	c.actuator(Vector3(354.0, 330.0, -508.0), -1.0, 40.0)

# 흡기 홀의 껍데기. 왼쪽 끝 벽, 천장의 보, 기둥, 필터실과 나누는 벽
func _hall() -> void:
	k.solid(Vector3(-400.0, UP, OUT), Vector3(40.0, gy, -60.0), Kit.M.CONCRETE, _conc(0.9), {"sides": "r"})
	_roof(-400.0, 1100.0, HALL, OUT)
	for x in [354.0, 896.0]:
		k.solid(Vector3(float(x) - 20.0, HALL, -508.0), Vector3(float(x) + 20.0, 66.0, -120.0), Kit.M.CONCRETE, _conc(0.8, 1000.0), {"sides": "lrb"})
	var was: int = k._p.size()
	p.beam(Vector3(40.0, 81.0, -133.0), Vector3(1100.0, 81.0, -133.0), 15.0, 13.0, Cool.MACHINE, 0.4, 90.0, 2.4, 2.8)
	p.beam(Vector3(226.0, 96.0, -133.0), Vector3(226.0, gy, -133.0), 17.0, 15.0, Cool.MACHINE, 0.42, 0.0, 2.4, 2.8)
	c.base(Vector3(226.0, gy, -133.0), 25.0, Cool.MACHINE)
	c.settle(was)
	# 필터실과 나누는 벽. 회랑 쪽은 트여 있고 그 위를 인방이 건넌다
	k.solid(Vector3(1100.0, UP, OUT), Vector3(1160.0, gy, -180.0), Kit.M.CONCRETE, _conc(1.0, 1000.0), {"sides": "lr"})
	k.solid(Vector3(1100.0, UP, -180.0), Vector3(1160.0, ROOF + 14.0, EDGE), Kit.M.CONCRETE, _conc(0.8, 1000.0), {"sides": "lb"})
	_roof(1160.0, 2890.0, ROOF, -800.0)
	# 비가 들이치는 열린 칸 밑과, 김이 맺혀 떨어지는 분출구 둘레만 젖어 있다
	for e in [[520.0, -430.0, 120.0, 46.0], [716.0, -372.0, 130.0, 50.0], [850.0, -452.0, 70.0, 34.0], [600.0, -266.0, 74.0, 24.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	for e in map["steam_vents"]:
		var x: float = float((e as Dictionary)["x"])
		k.mark(Kit.K.OIL, Vector3(x + 6.0, gy, -44.0), Vector2(74.0, 40.0), Kit.F.TOP, Color.BLACK, 0.7)
		k.mark(Kit.K.POOL, Vector3(x - 18.0, gy, -52.0), Vector2(40.0, 17.0), Kit.F.TOP, Color.BLACK, 0.9)
	# 댐퍼 밑의 배수로
	k.reopen(ground)
	k.block(Vector3(40.0, gy - 0.4, -532.0), Vector3(1100.0, gy + 2.0, -506.0), Kit.M.PLAIN, Cool.DULL)
	k.close()

# 천장판과 그 위. 판의 단면이 앞에 보이고, 위를 채운 것은 뒤로 물러나 있다.
func _roof(x0: float, x1: float, y: float, back: float) -> void:
	k.solid(Vector3(x0, y - 26.0, back), Vector3(x1, y, EDGE), Kit.M.CONCRETE, _conc(0.62), {"sides": "b"})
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
	c.wall_with(1160.0, 1924.0, UP, gy, FILTER, Kit.M.PAINT, {"tint": Cool.PANEL * 0.8, "wear": 0.3, "r": 0.0, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": 71}, gaps, 44.0)
	k.block(Vector3(1160.0, top - 20.0, -470.0), Vector3(1924.0, gy, -450.0), Kit.M.PLAIN, Cool.HOLE)
	for e in BANKS:
		c.filter_bank(float(e[0]), FOOT, FILTER - 2.0, int(e[1]), ROWS, CELL, _age.bind(float(e[0])))
	# 빼낸 헌 필터 한 장이 벽에 기대어 있다
	c.filter(Vector3(1478.0, gy - 20.0, FILTER + 12.0), 18.4, 0.95, Quaternion(Vector3.RIGHT, deg_to_rad(14.0)) * Quaternion(Vector3.BACK, deg_to_rad(3.0)))

# 필터의 때. 왼쪽부터 갈아 끼우는 중이라 넷째 줄까지는 새것이고, 빈 칸 하나가 지금 가는 자리다.
func _age(i: int, j: int, x0: float) -> float:
	var x: float = x0 + CELL * (float(i) + 0.5)
	if x < 1310.0 or (x < 1350.0 and j < 3):
		return 0.02 + 0.03 * float((i * 5 + j * 3) % 4)
	if x < 1350.0 and j == 3:
		return -1.0
	return clampf(0.62 + 0.10 * sin(x * 0.021 + float(j) * 1.7) + 0.08 * sin(float(j) * 2.9 + x * 0.05) + 0.022 * float(j), 0.0, 1.0)

# ── 덕트 ──────────────────────────────────────────────────

const AXIS: Vector2 = Vector2(166.0, -194.0)      # 덕트의 가운데 줄이 지나는 높이와 깊이

func _duct() -> void:
	# 첫 가지가 그대로 꺾여 덕트의 머리가 되고, 가지가 모일 때마다 굵어진다
	for e in [[1418.0, 396.0], [1636.0, 430.0], [1895.0, 470.0]]:
		c.intake_box(float(e[0]), 23.0, float(e[1]), float(e[1]) + 74.0, FILTER, -170.0)
	c.duct([Vector3(1418.0, 396.0, AXIS.y), Vector3(1418.0, AXIS.x, AXIS.y), Vector3(1560.0, AXIS.x, AXIS.y)], 20.0, {"hang": [1512.0], "top": ROOF})
	c.reducer(1560.0, 1610.0, AXIS.x, AXIS.y, 20.0, 34.0)
	c.duct([Vector3(1636.0, 430.0, AXIS.y), Vector3(1636.0, AXIS.x, AXIS.y)], 18.0)
	c.duct([Vector3(1610.0, AXIS.x, AXIS.y), Vector3(1814.0, AXIS.x, AXIS.y)], 34.0, {"hang": [1744.0], "top": ROOF})
	c.reducer(1814.0, 1868.0, AXIS.x, AXIS.y, 34.0, 53.0)
	c.duct([Vector3(1895.0, 470.0, AXIS.y), Vector3(1895.0, AXIS.x, AXIS.y)], 18.0)
	# 끝은 벽에 붙은 큰 함으로 들어가 송풍실로 넘어간다
	c.duct([Vector3(1868.0, AXIS.x, AXIS.y), Vector3(2090.0, AXIS.x, AXIS.y)], 53.0, {"hang": [1996.0], "top": ROOF})
	c.plenum(Vector3(2084.0, ROOF, SKIN - 4.0), Vector3(2220.0, 236.0, -126.0), [2152.0])

# ── 강판 벽과 송풍실 ───────────────────────────────────────

func _skin() -> void:
	var m: int = k.masses.size()
	c.panels([1924.0, 1990.0, 2096.0, 2160.0, 2240.0, 2350.0, 2476.0, 2552.0, 2700.0], UP, gy, SKIN, [WINDOW])
	var a: Vector2 = WINDOW.position
	var b: Vector2 = WINDOW.end
	k.face(m, "r", Vector3(a.x - 40.0, a.y, SKIN - 41.6), Vector3(a.x, b.y, SKIN - 1.6))
	k.face(m, "l", Vector3(b.x, a.y, SKIN - 41.6), Vector3(b.x + 40.0, b.y, SKIN - 1.6))
	k.face(m, "b", Vector3(a.x, a.y - 40.0, SKIN - 41.6), Vector3(b.x, a.y, SKIN - 1.6))
	k.face(m, "t", Vector3(a.x, b.y, SKIN - 41.6), Vector3(b.x, b.y + 40.0, SKIN - 1.6))
	# 송풍실을 들여다보는 창틀. 왼쪽 한 짝은 여닫는 문이다
	k.card(SKIN + 4.0)
	for e in [[a.x - 7.0, a.x + 3.0], [b.x - 3.0, b.x + 7.0], [2326.0, 2333.0]]:
		p.plate(Vector3(float(e[0]), a.y - 6.0, SKIN - 6.0), Vector3(float(e[1]), b.y + 6.0, SKIN + 4.0), Cool.MACHINE * 1.2, 0.4)
	for e in [[a.y - 7.0, a.y + 3.0], [b.y - 3.0, b.y + 7.0]]:
		p.plate(Vector3(a.x - 7.0, float(e[0]), SKIN - 6.0), Vector3(b.x + 7.0, float(e[1]), SKIN + 4.0), Cool.MACHINE * 1.2, 0.4)
	k.uncard()
	# 송풍기를 켜고 끄는 제어반
	p.cabinet(Vector3(2502.0, 494.0, SKIN - 2.0), Vector3(2562.0, 588.0, SKIN + 24.0), Cool.PANEL * 0.8)
	k.solid(Vector3(2498.0, 588.0, SKIN), Vector3(2566.0, gy, SKIN + 27.0), Kit.M.CONCRETE, _conc(0.8, 0.0), {"sides": "l"})
	for i in 2:
		p.conduit(Vector3(2524.0 + 12.0 * float(i), ROOF, SKIN + 3.0), Vector3(2524.0 + 12.0 * float(i), 494.0, SKIN + 3.0), 1.7)

func _fans() -> void:
	var hole := Rect2(2224.0, 248.0, 416.0, 208.0)
	c.wall_with(1960.0, 2900.0, UP, gy, FANS - 4.0, Kit.M.PAINT, {"tint": Cool.MACHINE * 1.1, "wear": 0.3, "r": 0.0, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 72}, [hole], 24.0)
	for e in WHEELS:
		c.fan_cell(float(e[0]), float(e[1]), WHEEL_R, Vector2(52.0, 52.0), FANS)
	# 날개 너머로 다음 홀의 빛이 비친다
	k.block(Vector3(2160.0, 190.0, -800.0), Vector3(2720.0, 520.0, -780.0), Kit.M.PLAIN, {"tint": Color(0.30, 0.31, 0.30), "takes": false})
	k.rect_light(Vector3(2440.0, 220.0, -700.0), Vector3(230.0, 0.0, 0.0), Vector3(0.0, 6.0, 3.0), Vector3(0.0, 0.55, -0.83), Cool.WHITE, 5.0, 60.0, 80.0, G.FAN)
	k.solid(Vector3(1960.0, UP, -800.0), Vector3(1990.0, gy, -300.0), Kit.M.PLAIN, Cool.DULL, {"sides": "r"})
	k.solid(Vector3(2740.0, UP, -800.0), Vector3(2770.0, gy, -300.0), Kit.M.PLAIN, Cool.DULL, {"sides": "l"})

func _wheels() -> void:
	_in("mid", "fan", Kit.MOVER)
	var e: Array = WHEELS[0]
	c.wheel(float(e[0]), float(e[1]), WHEEL_R, FANS - 8.0)
	k.rect_light(Vector3(float(e[0]), float(e[1]) - 200.0, 200.0), Vector3(300.0, 0.0, 0.0), Vector3(0.0, 300.0, 0.0), Vector3(0.0, 0.2, -1.0), Color.WHITE, 0.6, 88.0, 89.0, G.PLAIN)
	_in("near")

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	var at: Array[Vector3] = c.decks(map)
	# 댐퍼를 여닫는 조작함이 달린 기둥의 점검 발판. 여기 서면 댐퍼 벽이 한눈에 들어온다
	c.mast_deck(700.0, at[0].x, at[0].y, at[0].z, gy, 96.0)
	p.cabinet(Vector3(683.0, 366.0, -121.0), Vector3(717.0, 416.0, -106.0), Cool.MACHINE * 1.7)
	p.conduit(Vector3(706.0, 96.0, -115.0), Vector3(706.0, 366.0, -115.0), 1.5)
	# 높은 칸의 필터를 가는 작업대
	c.scissor(at[1].x, at[1].y, at[1].z, gy)
	# 덕트의 바람문을 손보는 매단 발판
	c.hung(at[2].x, at[2].y, at[2].z, ROOF, [at[2].x + 20.0, at[2].y - 20.0])

# ── 나가는 문과 분출구 ─────────────────────────────────────

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = ground
	dev.mount(map, "cooling_0", SKIN - 2.0, Kit.M.CONCRETE, _conc(0.9))
	placed = dev.place(map, "cooling_0")

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("far")
	p.flood(SUN, Vector3(640.0, 320.0, LOUVER), Vector2(54.0, 42.0), 12000.0, 24.0, 34.0, G.KEY, Cool.WHITE)
	_in("near")
	c.batten(Vector3(1322.0, 232.0, -118.0), 62.0, 400.0, Vector3(0.0, 0.88, -0.47), ROOF, {"group": G.FILTER})
	_in("mid")
	c.batten(Vector3(2366.0, 214.0, -392.0), 62.0, 620.0, Vector3(0.0, 0.92, 0.39), ROOF, {"group": G.FAN})
	_in("near")
	c.fill(-200.0, 3000.0, 150.0, 0.20, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
