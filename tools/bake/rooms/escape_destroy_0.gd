extends RefCounted

# 승강로(5막, 파기를 고른 뒤의 탈출 첫 방. 세로로 오른다). 승강기 둘이 나란히 다니던 깊은 갱이다.
# 왼쪽 승강기는 줄이 끊어져 바닥에 떨어졌고, 그 잔해에서 불씨가 타올라 갱의 아래쪽을 밝힌다. 오른쪽 승강기는 넷째 층 앞에 멈춰 있다. 등은 꺼졌고 문은 거의 닫혀 있다.
# 위에서는 차가운 빛이 빈 왼쪽 갱을 따라 내려온다. 그래서 아래는 불빛과 연기이고, 올라갈수록 차갑고 어둡다.
# 벽에 난 층 문과 승강기는 모두 못 나가는 곳이라 발판의 끝보다 어둡다. 밝은 문은 꼭대기의 출구 하나다.
# 요원은 두 갱 사이의 점검 발판을 딛고 오른다. 아래의 네 발판은 받침보에 얹힌 무너진 판이고, 위의 것은 벽에 붙은 쇠 발판이다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsEscape 의 route_escape_destroy)에서 읽는다. 바닥은 y = 2080 이다. 밑에서 쫓아오는 불길은 게임이 그린다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Fall: GDScript = preload("res://tools/bake/parts/Fall.gd")

const NAME: String = "escape_destroy_0"
const GROUND: float = 2080.0
const EDGE: float = 9.0
const BACK: float = -150.0                        # 뒷벽의 앞면
const SIDE: Vector2 = Vector2(6.0, 1274.0)        # 양옆 벽의 안쪽 면
const X0: float = -240.0
const X1: float = 1520.0
const TOP: float = -440.0
const LEFT: float = 190.0                         # 떨어진 승강기의 갱
const RIGHT: float = 900.0                        # 멈춘 승강기의 갱
const SILL: Array = [1850.0, 1530.0, 1210.0, 890.0, 560.0]      # B6 부터 B2 까지의 문턱
const PIER: Vector2 = Vector2(520.0, 760.0)       # 나가는 계단을 품은 기둥
const TAG: float = 1118.0                         # 층 번호를 칠한 자리

enum G { EMBER = 1, HAZE = 2, COLD = 4, CAR = 8, SHAFT = 16, FILL = 32, DOOR = 64, PALE = 128 }

var k: RefCounted = null
var p: RefCounted = null
var f: RefCounted = null
var map: Dictionary = MapData.room("route_escape_destroy", 0)
var placed: Array[String] = []
var floor_: int = -1
var deck_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.HAZE | G.COLD | G.CAR,
		"fog": 0.00052, "fog_g": 0.42, "amb": Vector4(0.0050, 0.0054, 0.0068, 0.024),
		"fog_tint": Vector4(0.98, 0.99, 1.0, 0.0),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.2, "spp": 96},
		"wall": {"scale": 1.3, "spp": 80},
		"near": {"scale": 1.6, "spp": 80},
	}

func beams() -> Array:
	return [
		{"name": "shaft", "from": Vector3(150.0, -900.0, 240.0), "to": Vector3(150.0, 1500.0, -150.0), "wide": 6.6, "fog_lights": G.SHAFT, "fog": 0.0007, "order": [[-100.0, 1.0]]},
		{"name": "ember", "from": Vector3(190.0, 2120.0, -84.0), "to": Vector3(190.0, 1420.0, -84.0), "wide": 24.0, "fog_lights": G.EMBER, "fog": 0.0009, "order": [[-84.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	f = Fall.new(kit)
	_shell()
	_rails()
	_car()
	_wreck()
	_decks()
	_exit()
	_signs()
	_lights()
	f.chill()
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.base = deck_
	dev.group = G.DOOR
	placed = dev.place(map, NAME)

# ── 갱의 몸 ──────────────────────────────────────────────────

func _shell() -> void:
	k.zone = "far"
	var gaps: Array = []
	for e in [
		[RIGHT, SILL[0], 118.0, [820.0, 1120.0], 1], [LEFT, SILL[0], 0.0, [], 0],
		[RIGHT, SILL[1], 0.0, [], 0], [LEFT, SILL[1], 84.0, [-90.0, 300.0], 2],
		[RIGHT, SILL[2], 104.0, [820.0, 1120.0], 2], [LEFT, SILL[2], 0.0, [], 0],
		[LEFT, SILL[3], 60.0, [-90.0, 300.0], 0],
		[RIGHT, SILL[4], 40.0, [820.0, 1120.0], 0], [LEFT, SILL[4], 0.0, [], 0],
	]:
		var o: Dictionary = {"wreck": int(e[4])}
		if not (e[3] as Array).is_empty():
			o["room"] = e[3]
		var r: Rect2 = f.lift_gate(float(e[0]), float(e[1]), float(e[2]), BACK, o)
		if r.size.x > 0.0:
			gaps.append(r)
	k.zone = "wall"
	f.wall_with(SIDE.x - 40.0, SIDE.y + 40.0, TOP, GROUND + 4.0, BACK, Kit.M.CONCRETE, f.slag(0.95, {"b": Vector4(212.0, 160.0, 0.9, 0.6), "wear": 0.8, "seed": 61}), gaps, 40.0)
	for s in [-1.0, 1.0]:
		var lo := Vector3(X0 if float(s) < 0.0 else SIDE.y, TOP, BACK - 40.0)
		var hi := Vector3(SIDE.x if float(s) < 0.0 else X1, GROUND + 4.0, EDGE)
		k.mass(lo, hi, {"sides": "r" if float(s) < 0.0 else "l", "hollow": true})
		k.block(lo, hi, Kit.M.CONCRETE, f.slag(0.8, {"b": Vector4(190.0, 160.0, 0.9, 0.6), "wear": 0.8, "seed": 62}))
		k.close()
	k.zone = "near"
	floor_ = k.mass(Vector3(X0, GROUND, BACK - 20.0), Vector3(X1, GROUND + 14.0, EDGE), {"sides": "t", "look": "floor", "hollow": true})
	k.block(Vector3(X0, GROUND, BACK - 20.0), Vector3(X1, GROUND + 14.0, EDGE), Kit.M.FLOOR, {"tint": Color(0.105, 0.106, 0.112), "b": Vector4(150.0, 0.35, 0.0, 0.0), "takes": true, "seed": 67})
	f._lips(X0, X1, [], GROUND, 3.6, EDGE + 0.3, 0.14)
	k.close()
	k.card(EDGE - 2.0)      # 바닥 아래의 단면
	k.block(Vector3(X0, GROUND + 12.0, BACK), Vector3(X1, 2440.0, EDGE - 5.0), Kit.M.CONCRETE, f.slag(0.42, {"b": Vector4(0.0, 74.0, 1.0, 0.9), "wear": 0.9, "seed": 63}))
	k.uncard()

# ── 안내 레일과 끊어진 줄 ─────────────────────────────────────

func _rails() -> void:
	k.zone = "near"
	var holds: Array = []
	for y in SILL:
		holds.append(float(y) - 214.0)
		holds.append(float(y) - 56.0)
	holds.append(290.0)
	holds.append(90.0)
	holds.append(-110.0)
	holds.append(1986.0)
	for z in [-112.0, -46.0]:
		f.guide(1012.0, TOP, GROUND - 1.0, BACK, float(z), holds if float(z) > -60.0 else [])
	f.guide(66.0, TOP, 1886.0, BACK, -46.0, holds.slice(1), 1640.0)
	f.guide(66.0, TOP, 1960.0, BACK, -112.0, [], 1700.0)
	for e in [[206.0, 712.0, -92.0, 1.0], [178.0, 1016.0, -78.0, -1.3], [234.0, 566.0, -70.0, -0.7]]:
		f.snapped(float(e[0]), TOP, float(e[1]), float(e[2]), float(e[3]))

# ── 승강기 둘 ────────────────────────────────────────────────

func _car() -> void:
	k.zone = "near"
	var d: Vector3 = f.decks(map)[10]
	f.lift_car(d.x, d.y, d.z, d.z + 222.0, -128.0, 6.4, TOP, "l", 7.0, G.CAR)
	var was: int = k._p.size()
	for y in [d.z + 26.0, d.z + 196.0]:      # 레일을 무는 안내 발
		f.bar(Vector3(d.y - 15.0, float(y), -46.0), Vector3(1004.0, float(y), -46.0), 5.0, 6.0, f.HULL * 2.0)
	f.settle(was)

func _wreck() -> void:
	k.zone = "near"
	f.spill(120.0, -128.0, 150.0, 84.0, {"deep": 36.0, "bars": 5, "foot": GROUND, "tone": 0.7})
	f.car_wreck(186.0, GROUND + 3.0, 104.0, 118.0, -62.0)
	f.embers(204.0, -104.0, 78.0, 60.0, 0.0, G.EMBER, {"foot": GROUND, "deep": 26.0})
	f.spill(322.0, -92.0, 62.0, 46.0, {"deep": 40.0, "bars": 3, "foot": GROUND, "tone": 0.7})
	f.spill(1146.0, -112.0, 150.0, 88.0, {"deep": 44.0, "bars": 6, "foot": GROUND, "tone": 0.7})

# ── 발판 ────────────────────────────────────────────────────

func _decks() -> void:
	k.zone = "near"
	var d: Array = f.decks(map)
	for i in d.size() - 1:      # 마지막은 출구의 바닥판이다
		var q: Vector3 = d[i]
		if i == 10:      # 카의 지붕
			continue
		if i < 4:
			f.perch([_aside(q.x + 34.0), _aside(q.y - 40.0)], q.z + 13.0, BACK, 2.0)
			f.slab(q.x, q.y, q.z, -104.0, 6.4, 0, {"thick": 13.0, "tint": f.SLAG * 0.9, "bars": 4, "bite": 10.0})
			continue
		var feet: Array = [_aside(q.x + 22.0), _aside(q.y - 22.0)]
		if q.y - q.x > 300.0:
			feet = [q.x + 24.0, q.x + 130.0, q.y - 130.0, q.y - 24.0]
		f.shelf(q.x, q.y, q.z, BACK, 6.4, {"solid": true, "feet": feet, "drop": 72.0})

# 카메라의 x 가 640 에 붙어 있으므로, 앞뒤로 뻗은 까치발이 그 자리에 오면 모로만 보인다. 30px 비켜 놓는다
static func _aside(x: float) -> float:
	return x if absf(x - 640.0) > 26.0 else 640.0 + (30.0 if x >= 640.0 else -30.0)

# ── 나가는 층 ────────────────────────────────────────────────

func _exit() -> void:
	const Z: float = -16.0
	k.zone = "near"
	var q: Vector3 = f.decks(map)[-1]
	var door: float = (map["goal_pos"] as Vector2).x
	var c: Dictionary = f.slag(1.05, {"b": Vector4(120.0, 150.0, 0.9, 0.6), "wear": 0.8, "seed": 64})
	deck_ = k.mass(Vector3(q.x, q.z, BACK - 6.0), Vector3(q.y, q.z + 26.0, 6.4), {"sides": "tb", "hollow": true})
	k.block(Vector3(q.x, q.z, BACK - 6.0), Vector3(q.y, q.z + 26.0, 5.4), Kit.M.CONCRETE, f.slag(0.9, {"wear": 0.8, "seed": 65}))
	f.lip(q.x + 1.0, q.y - 1.0, q.z, 4.0, 6.4)
	k.close()
	for x in [q.x + 46.0, q.y - 46.0]:      # 바닥판을 받치는 콘크리트 까치발
		var see: String = "b" + ("r" if float(x) < 640.0 else "l")      # 앞면의 깊이가 다른 두 단이라 따로 짓는다
		k.solid(Vector3(float(x) - 20.0, q.z + 25.0, BACK - 4.0), Vector3(float(x) + 20.0, q.z + 60.0, -24.0), Kit.M.CONCRETE, f.slag(0.8, {"seed": 66}), {"sides": see})
		k.solid(Vector3(float(x) - 20.0, q.z + 59.0, BACK - 4.0), Vector3(float(x) + 20.0, q.z + 120.0, -84.0), Kit.M.CONCRETE, f.slag(0.8, {"seed": 66}), {"sides": see})
	k.mass(Vector3(PIER.x, TOP, BACK - 6.0), Vector3(PIER.y, q.z, Z), {"sides": "", "hollow": true})
	k.block(Vector3(PIER.x, TOP, BACK - 6.0), Vector3(door - 34.0, q.z + 1.0, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door + 34.0, TOP, BACK - 6.0), Vector3(PIER.y, q.z + 1.0, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door - 34.0, TOP, BACK - 6.0), Vector3(door + 34.0, q.z - 162.0, Z), Kit.M.CONCRETE, c)
	k.close()

# ── 칠한 글자와 그을음 ────────────────────────────────────────

func _signs() -> void:
	k.zone = "wall"
	var names: Array = ["B6", "B5", "B4", "B3", "B2"]
	for i in names.size():
		k.letters(str(names[i]), Vector3(TAG, float(SILL[i]) - 92.0, BACK), 84.0, Kit.F.WALL, f.PALE, 0.62)
	k.letters("B7", Vector3(TAG, 1956.0, BACK), 84.0, Kit.F.WALL, f.PALE, 0.62)
	k.letters("shaft", Vector3(800.0, 1984.0, BACK), 30.0, Kit.F.WALL, f.PALE, 0.62)
	k.zone = "near"
	k.letters("up", Vector3(640.0, 18.0, -16.0), 30.0, Kit.F.WALL, f.PALE, 0.72)
	k.zone = "wall"
	for e in [[RIGHT, SILL[0], 150.0, 210.0, 0.9], [LEFT, SILL[1], 140.0, 200.0, 0.7]]:      # 열린 문 위로 피어오른 그을음
		k.mark(Kit.K.SOOT, Vector3(float(e[0]), float(e[1]) - 260.0, BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.004, 0.004, 0.004), float(e[4]))
	k.mark(Kit.K.SOOT, Vector3(170.0, 1900.0, BACK), Vector2(230.0, 260.0), Kit.F.WALL, Color(0.004, 0.004, 0.004), 0.7)
	for e in [[560.0, 1850.0, 130.0, 44.0, 74.0], [420.0, 1660.0, 110.0, 40.0, -62.0], [1160.0, 1590.0, 120.0, 42.0, 66.0]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, float(e[4]))

# ── 빛 ───────────────────────────────────────────────────────

func _lights() -> void:
	k.zone = "near"
	# 위에서 빈 갱을 따라 내려오는 차가운 빛
	k.rect_light(Vector3(150.0, -900.0, 240.0), Vector3(46.0, 0.0, 0.0), Vector3(0.0, 0.0, 46.0), Vector3(0.0, 1.0, -0.20).normalized(), f.CORE, 4200.0, 4.2, 6.6, G.SHAFT)
	# 떨어진 승강기에서 올라오는 잉걸불빛. 지붕 앞에서 위로 올라가 벽을 핥고, 속의 것은 벌어진 문틈으로만 보인다
	k.rect_light(Vector3(196.0, 1944.0, -34.0), Vector3(76.0, 0.0, 0.0), Vector3(0.0, 0.0, 26.0), Vector3(0.10, -1.0, -0.30), f.EMBER, 13.0, 40.0, 84.0, G.EMBER)
	k.rect_light(Vector3(196.0, 2050.0, -84.0), Vector3(70.0, 0.0, 0.0), Vector3(0.0, 0.0, 12.0), Vector3(0.0, -1.0, 0.0), f.EMBER, 5.5, 60.0, 88.0, G.EMBER)
	k.rect_light(Vector3(214.0, 2030.0, -48.0), Vector3(40.0, 0.0, 0.0), Vector3(0.0, 20.0, 0.0), Vector3(0.35, 0.25, 1.0), f.EMBER, 5.0, 60.0, 88.0, G.EMBER)
	# 층 문 너머. 아래의 두 층은 불이 옮겨 붙었고 위의 두 층은 비상등만 남았다
	for e in [[1000.0, SILL[0] - 30.0, f.EMBER, 3.4, G.HAZE], [40.0, SILL[1] - 30.0, f.EMBER, 2.4, G.HAZE]]:
		k.rect_light(Vector3(float(e[0]), float(e[1]), -470.0), Vector3(90.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, -0.8, -0.35), e[2], float(e[3]), 60.0, 88.0, int(e[4]))
		k.rect_light(Vector3(float(e[0]), float(e[1]), -470.0), Vector3(90.0, 0.0, 0.0), Vector3(0.0, 30.0, 0.0), Vector3(-0.3 if float(e[0]) > 640.0 else 0.3, -0.3, 1.0), e[2], float(e[3]) * 0.5, 60.0, 88.0, int(e[4]))
	for e in [[1000.0, SILL[2], 11.0], [40.0, SILL[3], 13.0], [1000.0, SILL[4], 9.0]]:
		k.rect_light(Vector3(float(e[0]), float(e[1]) - 200.0, -420.0), Vector3(60.0, 0.0, 0.0), Vector3(0.0, 0.0, 20.0), Vector3(0.0, 1.0, 0.0), f.CORE, float(e[2]), 62.0, 88.0, G.COLD)
	for y in [300.0, 1200.0, 2100.0]:      # 발판의 윗면에 드는 고른 빛
		f.skylight(0.0, 1280.0, float(y), 0.05, {"group": G.FILL, "col": f.CORE})
	for e in [[-60.0, 0.30], [760.0, 0.24], [1500.0, 0.24], [2200.0, 0.24]]:
		f.fill(X0, X1, float(e[0]), float(e[1]), {"group": G.FILL, "z": 1000.0})
