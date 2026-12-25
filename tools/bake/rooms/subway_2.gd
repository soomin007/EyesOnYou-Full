extends RefCounted

# 폐쇄 지하철의 셋째 방(1막). 환승홀이다. 홀의 바닥보다 한 층 높은 선로에 객차 두 량이 멈춰 있고, 객차의 창에서 새는 실내등이 이 방의 빛이다.
# 두 객차 사이의 선로는 무너졌다. 그 틈으로 홀의 끝까지 보이고, 개찰구와 멈춘 시계가 거기에 있다. 무너진 보의 토막 하나는 발판이 되었다.
# 오른쪽 끝에는 SILO-7 이 뚫고 들어온 둥근 갱이 있다. 새 콘크리트 벽이 홀과 선로를 막았고, 나가는 문은 그 갱을 막은 철판에 달려 있다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsSubway 의 셋째 토막)에서 읽는다. 바닥은 y = 420, 객차의 지붕은 y = 208 이다.
#     python tools/bake/bake.py shoot subway_2 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view subway_2 <그림.jpg> --cam "640,260;1150,260;1560,260;1960,260" --zoom 0.625

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Rail: GDScript = preload("res://tools/bake/parts/Rail.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")

const X0: float = -360.0
const X1: float = 2860.0
const GROUND: float = 420.0       # 홀의 바닥. 요원이 걷는 자리다
const CEIL: float = -120.0
const NEAR: float = 840.0
const WALK: float = 6.4           # 걷는 바닥의 앞 끝. 여기서 한 단 내려간다
const LOWER: float = 433.0        # 한 단 낮은 바닥
const HITHER: float = 520.0
const FAR: float = -640.0         # 홀의 먼 벽
const BEAD: float = 60.0          # 타일이 끝나고 콘크리트가 시작하는 높이
const FILL_Y: float = -30.0

const RAILS: float = 330.0        # 고가 선로의 레일 윗면. 객차의 지붕은 여기서 122 위다
const CARS: Array = [600.0, 1700.0]      # 두 객차의 가운데
const LINE: float = -9.6         # 고가 선로와 객차의 앞 끝. 요원의 줄보다 뒤에 두어, 요원이 객차 앞을 지나고 지붕 옆에 낸 디딤판(_boards) 위에 선다
const LONG: float = 700.0
const BROKEN: Array = [906.0, 1438.0]    # 선로가 무너진 구간

const WALL: float = 2168.0        # SILO-7 이 새로 세운 벽의 왼쪽 끝
const WALL_Z: float = -6.0
const MOUTH: Vector3 = Vector3(2484.0, 282.0, 208.0)      # 둥근 갱의 가운데와 안쪽 반지름

const TILE_TINT: Color = Color(0.46, 0.45, 0.40)
const NAVY: Color = Color(0.060, 0.110, 0.150)
const STEEL: Color = Color(0.094, 0.104, 0.106)

const ROW: Array = [-96.0, 258.0, 694.0, 984.0, 1372.0, 1646.0, 2064.0]      # 홀의 기둥과 천장 보

enum G { CAR = 1, HALF = 2, LAMP = 4, FILL = 8, NICHE = 16, WORK = 32 }

var k: RefCounted = null
var p: RefCounted = null
var rl: RefCounted = null
var ru: RefCounted = null
var dev: RefCounted = null
var map: Dictionary = MapData.room("route_subway", 2)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.CAR | G.HALF,
		"fog": 0.00042, "fog_g": 0.42, "amb": Vector4(0.0030, 0.0046, 0.0074, 0.022),
		"fog_tint": Vector4(0.86, 0.94, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.35, 0.6),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.4, "spp": 96, "lens": 2.0, "focus": -400.0},
		"mid": {"scale": 1.5, "spp": 96, "lens": 1.0, "focus": -200.0},
		"near": {"scale": 1.6, "spp": 96},
		"roof": {"scale": 0.42, "spp": 64, "near": 940.0},
		"hither": {"scale": 0.8, "spp": 80, "near": 620.0, "lens": 2.0, "focus": 0.0},
	}

const LAMP: Vector3 = Vector3(1176.0, 84.0, -196.0)      # 개찰구 위에 아직 켜져 있는 작업등
const GATE: float = -250.0        # 개찰구의 앞 끝

func beams() -> Array:
	return [{"name": "lamp", "from": LAMP, "to": Vector3(LAMP.x, GROUND, LAMP.z), "wide": 64.0, "fog_lights": G.LAMP, "order": [[LAMP.z, 1.0]]}]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, LOWER, WALK], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	rl = Rail.new(kit)
	ru = Ruin.new(kit)
	dev = Devices.new(kit)
	_floor()
	_roof()
	_hall()
	_gate()
	_line()
	_cars()
	_steps()
	_silo()
	_exit()
	_signs()
	_wear()
	_lights()

func tile(gone: float, tone: float = 1.0) -> Dictionary:
	return rl.skin(TILE_TINT * tone, Vector4(0.0, 0.0, 0.9, gone))

func rough(tint: float = 1.0) -> Dictionary:
	return rl.skin(Parts.CONC_DARK * tint, Vector4(130.0, 96.0, 0.9, 0.7), 41)

# SILO-7 이 새로 친 콘크리트. 이음매가 고르고 때가 적다
func fresh(tint: float = 1.0) -> Dictionary:
	return rl.skin(Parts.CONC * 0.62 * tint, Vector4(196.0, 132.0, 0.35, 0.25), 47)

# ── 바닥 ──────────────────────────────────────────────────

func _floor() -> void:
	k.zone = "near"
	floor_ = k.mass(Vector3(X0, GROUND, -190.0), Vector3(X1, LOWER + 4.0, WALK), {"sides": "t", "look": "floor"})
	k.block(Vector3(X0, GROUND, -190.0), Vector3(X1, LOWER + 4.0, WALK - 1.0), Kit.M.FLOOR, {"tint": Color(0.135, 0.130, 0.116), "b": Vector4(64.0, 0.22, 0.0, 0.0), "seed": 14, "takes": true})
	rl.lip(X0, X1, GROUND, 3.6, WALK, 0.15)
	k.close()
	k.zone = "mid"
	k.solid(Vector3(X0, GROUND, FAR - 20.0), Vector3(X1, GROUND + 10.0, -190.0), Kit.M.FLOOR, {"tint": Color(0.135, 0.130, 0.116), "b": Vector4(64.0, 0.22, 0.0, 0.0), "seed": 14, "takes": true}, {"sides": "t"})
	k.zone = "hither"
	k.solid(Vector3(X0, LOWER, WALK - 6.0), Vector3(X1, LOWER + 6.0, HITHER), Kit.M.FLOOR, {"tint": Color(0.090, 0.086, 0.078), "b": Vector4(64.0, 0.04, 0.0, 0.0), "seed": 15, "takes": true}, {"sides": "t", "look": "across"})
	k.zone = "near"

# ── 천장 ──────────────────────────────────────────────────

func _roof() -> void:
	k.zone = "roof"
	k.solid(Vector3(X0, CEIL - 5.0, FAR), Vector3(X1, CEIL, NEAR), Kit.M.CONCRETE, rough(0.8), {"sides": "b"})
	for x in ROW:
		k.solid(Vector3(float(x) - 17.0, CEIL, FAR), Vector3(float(x) + 17.0, CEIL + 28.0, NEAR), Kit.M.CONCRETE, rough(0.7), {"sides": "lrb"})

# ── 홀의 안쪽 ─────────────────────────────────────────────

func _hall() -> void:
	k.zone = "mid"
	k.solid(Vector3(X0, BEAD, FAR - 40.0), Vector3(X1, GROUND, FAR), Kit.M.TILE, tile(0.30, 0.95), {"sides": ""})
	k.solid(Vector3(X0, CEIL - 20.0, FAR - 40.0), Vector3(X1, BEAD, FAR), Kit.M.CONCRETE, rough(0.8), {"sides": ""})
	for x in ROW:
		rl.column(float(x), CEIL, GROUND, -420.0, 20.0, {"b": Vector4(0.0, 0.0, 0.9, 0.30)})
	# SILO-7 의 물 관 두 줄. 새 벽에서 나와 홀을 지나고, 둘째 객차 뒤에서 꺾여 바닥으로 들어간다
	for e in [[24.0, 24.0, 1548.0], [84.0, 15.0, 1612.0]]:
		rl.run([Vector3(WALL + 40.0, float(e[0]), -330.0), Vector3(float(e[2]), float(e[0]), -330.0), Vector3(float(e[2]), GROUND + 4.0, -330.0)], float(e[1]), {"tint": STEEL * 1.3, "wear": 0.5, "bend": float(e[1]) * 2.0, "ring": 118.0})
	for x in [1690.0, 1874.0, 2032.0]:
		for z in [-358.0, -302.0]:
			rl.dull(Vector3(float(x), CEIL, float(z)), Vector3(float(x), 104.0, float(z)), 1.3)
		for y in [50.0, 101.0]:
			rl.bar(Vector3(float(x), float(y), -360.0), Vector3(float(x), float(y), -300.0), 2.6, 1.6, rl.DEEP)

# 개찰구와 멈춘 시계. 두 객차 사이로 보인다
func _gate() -> void:
	k.zone = "mid"
	rl.gates([1012.0, 1046.0, 1080.0, 1114.0, 1148.0, 1216.0, 1250.0], GROUND, GATE, {"open": [2]})
	rl.clock(1282.0, 96.0, GATE, 25.0, CEIL, 4.0, 52.0)
	# 개찰구 너머로 나가던 통로. 두 짝의 철문이 내려와 있다
	for e in [[930.0, 1120.0], [1188.0, 1350.0]]:
		p.shutter(float(e[0]), float(e[1]), 292.0, GROUND, FAR + 4.0, Parts.STEEL * 1.1)
	rl.ad_frame(-66.0, 286.0, FAR, 108.0, 58.0, {"kind": 2, "tear": 0.42, "seed": 9, "lamps": 0})
	rl.ad_frame(1530.0, 214.0, FAR, 92.0, 56.0, {"kind": 1, "tear": 0.62, "seed": 21, "lamps": 0})
	# 천장에 줄지어 있던 형광등. 몇 개만 남았고 하나는 한쪽 줄이 끊겼다
	for e in [[118.0, 20.0, false], [386.0, 28.0, true], [842.0, 20.0, false], [1478.0, 20.0, false]]:
		rl.dead_tube(float(e[0]), float(e[1]), -262.0, CEIL, 44.0, bool(e[2]))

# ── 고가 선로 ─────────────────────────────────────────────

func _line() -> void:
	k.zone = "near"
	rl.viaduct(X0, float(BROKEN[0]), RAILS, GROUND, LINE, {"legs": [-250.0, -52.0, 196.0, 386.0, 640.0, 808.0], "core": false})
	rl.viaduct_end(float(BROKEN[0]), RAILS, LINE, 1.0)
	rl.viaduct(float(BROKEN[1]), WALL + 4.0, RAILS, GROUND, LINE, {"legs": [1522.0, 1706.0, 1960.0, 2096.0], "core": false})
	rl.viaduct_end(float(BROKEN[1]), RAILS, LINE, -1.0)
	for x in [876.0, 899.0, 1448.0, 1471.0]:      # 끊어진 끝을 받친 철제 기둥
		for z in [-90.0, -42.0]:
			rl.bar(Vector3(float(x), RAILS + 36.0, float(z)), Vector3(float(x), GROUND, float(z)), 3.6, 3.6, rl.RUSTY * 0.7, Kit.M.RUST)
		p.plate(Vector3(float(x) - 7.0, RAILS + 35.0, -100.0), Vector3(float(x) + 7.0, RAILS + 38.0, -32.0), rl.DARK, 0.7)
		p.plate(Vector3(float(x) - 7.0, GROUND - 2.0, -100.0), Vector3(float(x) + 7.0, GROUND, -32.0), rl.DARK, 0.7)
	for x in [876.0, 1448.0]:
		rl.bar(Vector3(float(x), RAILS + 42.0, -38.0), Vector3(float(x) + 23.0, GROUND - 6.0, -38.0), 1.8, 1.2, rl.RUSTY * 0.6, Kit.M.RUST)
	rl.semaphore(104.0, RAILS + 12.0, -102.0, 132.0, {"dir": 1.0})

func _cars() -> void:
	k.zone = "near"
	rl.carriage(float(CARS[0]), RAILS, LINE, {"lip": false, "long": LONG, "group": G.CAR, "power": 190.0, "spill": 7.0, "back": 9.0, "foggy": [3], "open": [1]})
	rl.carriage(float(CARS[1]), RAILS, LINE, {"lip": false, "long": LONG, "group": G.HALF, "power": 120.0, "spill": 1.2, "back": 3.0, "dead": [1, 3, 4], "foggy": [0], "cab": -1, "spray": false})

	for x in CARS:
		_boards(float(x) - LONG * 0.5, float(x) + LONG * 0.5)

# 지붕 옆에 낸 디딤판. 요원이 서는 자리(z 0)가 그 한가운데에 오고, 앞 끝은 다른 발판과 같이 z 32 에 있다. 버팀쇠가 객차의 옆구리에서 받친다
func _boards(a: float, b: float) -> void:
	var y: float = RAILS - rl.ROOF
	k.mass(Vector3(a, y, LINE - 8.0), Vector3(b, y + 4.4, 32.4), {"sides": "tblr"})
	k.block(Vector3(a, y, LINE - 8.0), Vector3(b, y + 3.0, 31.4), Kit.M.PAINT, {"tint": Parts.STEEL * 0.42, "wear": 0.6, "r": 0.5})
	k.block(Vector3(a, y, 29.8), Vector3(b, y + 4.4, 31.6), Kit.M.PAINT, {"tint": Parts.STEEL * 0.5, "wear": 0.6})
	rl.lip(a, b, y, 3.6, 32.4)
	k.close()
	var x: float = a + 26.0
	while x < b:
		rl.bar(Vector3(x, y + 4.4, 26.0), Vector3(x, y + 25.0, LINE - 6.0), 2.0, 2.0, rl.DARK)
		rl.bar(Vector3(x, y + 4.0, LINE - 6.0), Vector3(x, y + 28.0, LINE - 6.0), 2.4, 1.6, rl.DARK)
		x += 108.0

# 디딤판은 처음부터 제자리에 지으므로 앞 끝을 더 내지 않는다(tools/bake/Sill.gd).
func fixed() -> Array:
	return [Vector2(float(CARS[0]), 220.0), Vector2(float(CARS[1]), 220.0)]

# ── 작은 발판 ─────────────────────────────────────────────

func _steps() -> void:
	k.zone = "near"
	for e in [[530.0, 590.0], [1630.0, 1690.0]]:      # 객차의 문 밑에 붙은 발판
		var a: float = float(e[0])
		var b: float = float(e[1])
		k.mass(Vector3(a, 308.0, LINE - 13.0), Vector3(b, 312.0, 6.4), {"sides": "tb"})
		k.block(Vector3(a, 308.0, LINE - 13.0), Vector3(b, 311.4, 6.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.6, "wear": 0.6})
		rl.lip(a, b, 308.0, 3.6, 6.4)
		k.close()
		for x in [a + 8.0, b - 8.0]:
			rl.bar(Vector3(float(x), 311.0, -8.0), Vector3(float(x), 344.0, -14.0), 1.6, 1.4, rl.DARK)
	# 내려다보는 총이 걸린 자리. 객차에서는 디딤판 밑에 받침판을 달았고, 객차가 끝난 곳에서는 새 벽에서 팔이 나와 있다
	for x in [700.0, 1550.0, 1780.0]:
		p.plate(Vector3(float(x) - 19.0, 211.0, -6.0), Vector3(float(x) + 19.0, 223.0, 4.0), STEEL * 1.3, 0.5)
	p.plate(Vector3(WALL - 3.0, 206.0, -24.0), Vector3(WALL, 272.0, WALL_Z - 1.0), STEEL * 0.9, 0.5)      # 새 벽의 옆면에 볼트로 붙인 받침판
	rl.bar(Vector3(2080.0, 219.0, -12.0), Vector3(WALL - 2.0, 219.0, -12.0), 3.4, 4.0, STEEL * 1.3)
	rl.bar(Vector3(2106.0, 221.0, -12.0), Vector3(WALL - 2.0, 262.0, -12.0), 2.0, 2.0, STEEL * 1.1)
	# 무너진 보의 토막. 윗면이 발판이다
	k.mass(Vector3(1330.0, 360.0, -58.0), Vector3(1430.0, 392.0, 6.4), {"sides": "tlr", "hollow": true, "tol": 11.0})
	k.put(Kit.S.RAGGED, Vector3(1380.0, 376.0, -26.0), Vector3(50.0, 16.0, 32.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.80, "r": 0.8, "wear": 0.8, "a": Vector4(9.0, 11.0, 0.8, 0.0), "b": Vector4(0.0, 0.0, 0.7, 0.5), "takes": true})
	rl.lip(1331.0, 1429.0, 360.0, 3.6, 6.4)
	k.close()
	k.mass(Vector3(1341.0, 391.0, -57.0), Vector3(1427.0, GROUND, 1.0), {"sides": "lr", "hollow": true, "tol": 11.0})      # 밑에 깔린 토막. 위의 것보다 좁아서 덩어리를 나눠야 옆면이 구워진다
	k.put(Kit.S.RAGGED, Vector3(1384.0, 405.0, -28.0), Vector3(43.0, 16.0, 29.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "r": 0.8, "wear": 0.8, "a": Vector4(10.0, 11.0, 0.9, 0.0), "b": Vector4(0.0, 0.0, 0.9, 0.6), "seed": 5, "takes": true})
	k.close()
	rl.rebars(Vector3(1336.0, 386.0, -48.0), Vector3(1336.0, 386.0, 0.0), Vector3(-1.0, 0.10, 0.0), 30.0, 5)
	rl.rebars(Vector3(1424.0, 392.0, -48.0), Vector3(1424.0, 392.0, 0.0), Vector3(1.0, 0.05, 0.0), 24.0, 4)
	ru.rubble(1300.0, GROUND, -70.0, 60.0, 15.0)

# ── SILO-7 의 갱 ──────────────────────────────────────────

func _silo() -> void:
	k.zone = "near"
	# 새 벽. 둥근 구멍이 뚫려 있고 왼쪽 옆면이 홀의 끝까지 이어진다
	var c := Vector2(MOUTH.x, MOUTH.y)
	var r: float = MOUTH.z
	k.mass(Vector3(WALL, CEIL, FAR), Vector3(X1, GROUND, WALL_Z), {"sides": "l", "hollow": true})
	k.put(Kit.S.HOLED, Vector3((WALL + X1) * 0.5, (CEIL + GROUND) * 0.5, WALL_Z - 6.0), Vector3((X1 - WALL) * 0.5, (GROUND - CEIL) * 0.5, 6.0), Kit.M.CONCRETE, fresh().merged({"a": Vector4(c.x - (WALL + X1) * 0.5, c.y - (CEIL + GROUND) * 0.5, r + 3.0, 0.0)}, true))
	k.block(Vector3(WALL, CEIL, FAR), Vector3(WALL + 12.0, GROUND, WALL_Z - 1.0), Kit.M.CONCRETE, fresh())
	k.close()
	# 강판 테. 여섯 조각을 볼트로 이었다
	var lie := Vector3(90.0, 0.0, 0.0)
	k.put(Kit.S.TUBE, Vector3(c.x, c.y, WALL_Z - 4.0), Vector3(r + 6.0, 9.0, r + 6.0), Kit.M.PAINT, {"rot": lie, "tint": STEEL * 1.2, "wear": 0.6, "r": 0.8, "a": Vector4(9.0, 0.0, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	k.put(Kit.S.TUBE, Vector3(c.x, c.y, WALL_Z + 2.0), Vector3(r + 34.0, 2.6, r + 34.0), Kit.M.PAINT, {"rot": lie, "tint": STEEL * 1.7, "wear": 0.60, "r": 0.6, "a": Vector4(28.0, 0.0, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
	k.put(Kit.S.TUBE, Vector3(c.x, c.y, WALL_Z + 4.0), Vector3(r + 9.0, 5.0, r + 9.0), Kit.M.PAINT, {"rot": lie, "tint": STEEL * 1.2, "wear": 0.55, "r": 0.8, "a": Vector4(8.0, 0.0, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	for i in 30:
		var a: float = TAU * (float(i) + 0.5) / 30.0
		var e := Vector3(c.x + cos(a) * (r + 22.0), c.y + sin(a) * (r + 22.0), WALL_Z + 5.4)
		if e.y < GROUND - 4.0:
			rl.disc(e, 3.4, 1.6, Kit.M.STEEL, {"tint": Parts.BARE * 0.40, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	for e in [-3.02, -2.42, -1.84, -1.22, -0.60]:      # 테 조각의 이음
		var d := Vector3(cos(float(e)), sin(float(e)), 0.0)
		rl.bar(Vector3(c.x, c.y, WALL_Z + 5.0) + d * (r + 7.0), Vector3(c.x, c.y, WALL_Z + 5.0) + d * (r + 33.0), 8.0, 1.6, STEEL * 1.3)

func _exit() -> void:
	k.zone = "near"
	dev.base = floor_
	dev.group = G.NICHE
	# 갱을 막은 철판. 나가는 문이 달려 있다
	var skin: Dictionary = {"tint": STEEL * 1.1, "wear": 0.55, "r": 0.6, "b": Vector4(0.9, 0.0, 0.0, 0.3), "takes": true}
	var door: float = 2480.0
	var back: float = -112.0
	var top: float = MOUTH.y - MOUTH.z - 8.0
	k.mass(Vector3(MOUTH.x - MOUTH.z - 8.0, top, back), Vector3(X1, GROUND, -16.0), {"sides": "", "hollow": true})
	k.block(Vector3(MOUTH.x - MOUTH.z - 8.0, top, back), Vector3(door - 34.0, GROUND + 3.0, -16.0), Kit.M.PAINT, skin)      # 바닥 밑으로 조금 묻는다. 바닥에 맞추면 닿은 자리에 1px 틈이 비친다
	k.block(Vector3(door + 34.0, top, back), Vector3(X1, GROUND + 3.0, -16.0), Kit.M.PAINT, skin)
	k.block(Vector3(door - 34.0, top, back), Vector3(door + 34.0, GROUND - 162.0, -16.0), Kit.M.PAINT, skin)
	k.close()
	for x in [2302.0, 2358.0, 2414.0, 2560.0, 2640.0]:      # 철판을 버티는 살
		p.plate(Vector3(float(x) - 2.4, top, -16.0), Vector3(float(x) + 2.4, GROUND, -11.0), STEEL * 0.9, 0.55)
	for y in [140.0, 246.0]:
		p.plate(Vector3(MOUTH.x - MOUTH.z - 8.0, float(y) - 2.4, -16.0), Vector3(X1, float(y) + 2.4, -12.0), STEEL * 0.9, 0.55)
	placed = dev.place(map, "subway_2")

# ── 글씨 ──────────────────────────────────────────────────

# 천장에 매단 안내판. arrow 를 켜면 글자 오른쪽에 화살표를 그린다
func _hung(word: String, at: Vector3, half: Vector2, high: float, arrow: bool = false) -> void:
	k.card(at.z)
	k.block(at - Vector3(half.x + 2.0, half.y + 2.0, 9.0), at + Vector3(half.x + 2.0, half.y + 2.0, -1.0), Kit.M.PAINT, {"tint": Color(0.050, 0.056, 0.058), "wear": 0.5, "r": 1.0, "b": Vector4(0.7, 0.0, 0.0, 0.6)})
	k.block(at - Vector3(half.x, half.y, 8.0), at + Vector3(half.x, half.y, 0.0), Kit.M.PAINT, {"tint": NAVY * 0.9, "wear": 0.30, "r": 0.4, "b": Vector4(0.3, 0.0, 0.0, 0.3), "takes": true})
	for s in [-0.72, 0.72]:
		rl.dull(Vector3(at.x + half.x * float(s), CEIL, at.z - 5.0), Vector3(at.x + half.x * float(s), at.y - half.y, at.z - 5.0), 0.9)
	var ink := Color(0.52, 0.51, 0.46)
	k.letters(word, at - Vector3(13.0 if arrow else 0.0, 0.0, 0.0), high, Kit.F.WALL, ink, 0.9)
	if arrow:
		var c := Vector3(at.x + half.x - 17.0, at.y, at.z)
		k.mark(Kit.K.STRIPE, c - Vector3(2.0, 0.0, 0.0), Vector2(8.0, 1.5), Kit.F.WALL, ink, 0.95)
		for s in [-1.0, 1.0]:
			k.mark(Kit.K.STRIPE, c + Vector3(3.4, 2.9 * float(s), 0.0), Vector2(5.2, 1.5), Kit.F.WALL, ink, 0.95, Vector4.ZERO, -42.0 * float(s))
	k.uncard()

func _signs() -> void:
	k.zone = "near"
	_hung("transfer", Vector3(424.0, 104.0, -176.0), Vector2(48.0, 14.0), 17.0, true)
	_hung("ground", Vector3(528.0, 104.0, -176.0), Vector2(36.0, 14.0), 17.0)
	_hung("gate", Vector3(1066.0, 104.0, -232.0), Vector2(60.0, 15.0), 18.0)
	k.card(-232.0)
	k.block(Vector3(1006.0, 123.0, -238.0), Vector3(1126.0, 141.0, -232.0), Kit.M.PAINT, {"tint": Color(0.26, 0.255, 0.23), "wear": 0.4, "r": 0.5, "b": Vector4(0.4, 0.0, 0.0, 0.2), "takes": true})
	k.letters("no_record", Vector3(1066.0, 132.0, -232.0), 12.5, Kit.F.WALL, Color(0.030, 0.034, 0.036), 0.9)
	k.uncard()
	k.letters("silo", Vector3(2262.0, 40.0, WALL_Z), 21.0, Kit.F.WALL, Color(0.40, 0.42, 0.41), 0.7)

# ── 낡은 자국 ─────────────────────────────────────────────

func _wear() -> void:
	k.zone = "mid"
	for e in [[150.0, 180.0, 40.0, 150.0], [560.0, 150.0, 60.0, 130.0], [1420.0, 170.0, 44.0, 160.0], [1880.0, 160.0, 70.0, 140.0]]:      # 먼 벽을 타고 내린 물
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), FAR), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.052, 0.046, 0.034), 0.75, Vector4(8.0, 0.35, 0.0, 0.0))
	k.zone = "near"
	for e in [[2262.0, 60.0, 20.0, 110.0], [2210.0, 380.0, 16.0, 50.0], [2690.0, 120.0, 30.0, 120.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), WALL_Z), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.070, 0.050, 0.034), 0.6, Vector4(6.0, 0.35, 0.0, 0.0))
	for e in [[300.0, -120.0, 90.0, 24.0], [1160.0, -90.0, 120.0, 30.0], [1880.0, -130.0, 80.0, 22.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)

# ── 빛 ────────────────────────────────────────────────────

func _lights() -> void:
	k.zone = "mid"
	rl.shade_lamp(LAMP, 12.0, 700.0, LAMP.y - CEIL, {"group": G.LAMP, "rope": true, "inner": 46.0, "outer": 80.0})
	k.zone = "near"
	# 갱의 테 곁에 박은 등. 빛이 비껴 들어 테와 볼트가 도드라진다
	rl.bulkhead(Vector3(2214.0, 322.0, WALL_Z), 10.0, 84.0, 90.0, {"group": G.WORK})
	rl.fill(X0, X1, FILL_Y, 0.36, {"group": G.FILL, "z": 1000.0})
