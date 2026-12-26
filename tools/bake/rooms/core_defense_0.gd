extends RefCounted

# 반응로 제어실(5막). 코어 하나를 팔각의 단 둘이 말굽 꼴로 두르고 있다. 낮은 단에는 제어반이, 높은 단에는 난간이 있고, 어느 자리에 앉아도 코어가 보인다.
# 코어를 덮고 있던 차폐 덮개는 천장의 권양기로 들어 올려져 바로 위에 매달려 있다. 그래서 코어가 맨몸으로 돌아간다. 양끝의 두꺼운 문이 열려 있고 경비는 그리로 들어온다.
#
# 이 방의 빛은 코어 하나에서 사방으로 나간다. 코어 둘레가 가장 밝고 바깥으로 갈수록 어두워진다. 두 문 너머의 복도에만 약한 등이 하나씩 켜져 있어, 어두운 끝에서 적이 들어오는 자리가 보인다.
# 코어의 몸과 맥동과 지키는 구역의 테는 게임이 그린다(scripts/DefenseCore.gd). 구운 그림에는 맥동하지 않는 밝기로 담았다. 나가는 문은 없다.
# 카메라가 멈춘 방이라 물건을 몇 장의 그림에 통째로 담는다. 그림이 놓이는 깊이는 차례를 정하는 데만 쓰인다.
#     python tools/bake/bake.py shoot core_defense_0 --res 0.5 --spp 0.3
#     python tools/bake/bake.py view core_defense_0 <그림.jpg> --cam "960,450,0.6667"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Core: GDScript = preload("res://tools/bake/parts/Core.gd")

const ROOM: String = "core_defense_0"
const LEFT: float = -760.0
const RIGHT: float = 2680.0
const GROUND: float = 820.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const TOP: float = -60.0            # 천장의 아랫면
const HUB := Vector3(960.0, 820.0, 0.0)      # 코어가 선 자리
const HEART: float = 732.0          # 코어의 핵이 도는 높이(게임이 그린다)
const WALL: float = 940.0           # 가운데에서 벽까지의 거리
const DOOR := Vector2(-326.0, -82.0)         # 문의 뒤와 앞
const LINTEL: float = 592.0         # 문의 위 끝
const GUARD: float = 360.0          # 지키는 구역의 반지름(MapsHazard 의 defense_core)

# 빛 묶음(비트)
enum G { CORE = 1, LEFT = 2, RIGHT = 4, FILL = 8, HALL = 16, LOW = 32, GLOW = 64, WORK = 128, COVE = 256 }
const WORK := Color(0.95, 0.97, 1.0)         # 단 밑에 매단 작업등. 코어의 빛보다 덜 푸르다

var k: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_core_defense", 0)
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.LOW, "fog_lights": 0,
		"fog": 0.00026, "fog_g": 0.42, "amb": Vector4(0.0034, 0.0037, 0.0050, 0.026),
		"fog_tint": Vector4(0.92, 0.95, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 2.0, "spp": 80, "far": 9000.0, "together": 0.02},
		"near": {"scale": 2.0, "spp": 72, "far": 9000.0},
		"low": {"scale": 1.2, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}

# 두 문으로 새어 드는 복도의 빛
func beams() -> Array:
	return [
		{"name": "left", "from": Vector3(-190.0, 610.0, -290.0), "to": Vector3(330.0, 850.0, -190.0), "wide": 22.0, "fog_lights": G.LEFT, "fog": 0.0009, "behind": -334.0, "stop": -700.0, "soft": [40.0, 30.0, 80.0], "order": [[-66.0, 1.0]]},
		{"name": "right", "from": Vector3(2110.0, 610.0, -290.0), "to": Vector3(1590.0, 850.0, -190.0), "wide": 22.0, "fog_lights": G.RIGHT, "fog": 0.0009, "behind": -334.0, "stop": -700.0, "soft": [40.0, 30.0, 80.0], "order": [[-66.0, 1.0]]},
		{"name": "core", "from": Vector3(HUB.x, 700.0, HUB.z - 8.0), "to": Vector3(HUB.x, 476.0, HUB.z - 8.0), "wide": 17.0, "fog_lights": G.CORE, "fog": 0.0011, "behind": -330.0, "stop": -330.0, "soft": [50.0, 50.0, 60.0], "order": [[4.8, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	c = Core.new(kit)
	c.hue = Color(0.93, 0.955, 1.07)
	D = c.decks(map)
	_floor()
	_walls()
	_hall()
	_ceiling()
	_terraces()
	_cover()
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	placed = dev.place(map, ROOM)
	_below()
	_lights()

# ── 껍데기 ──────────────────────────────────────────────────

func _floor() -> void:
	k.zone = "near"
	k.mass(Vector3(LEFT, GROUND, -WALL - 8.0), Vector3(RIGHT, GROUND + 10.0, EDGE), {"sides": "t", "look": "floor"})
	k.block(Vector3(LEFT, GROUND, -WALL - 8.0), Vector3(RIGHT, GROUND + 10.0, EDGE), Kit.M.FLOOR, {"tint": c._dye(Core.STONE * 0.40), "b": Vector4(356.0, 0.05, 0.0, 0.0), "wear": 0.6, "r": 0.8, "takes": true, "seed": 27})
	# 지키는 구역. 코어를 두른 팔각의 철판 바닥이고, 둘레의 테가 게임이 그리는 반원의 양 끝과 만난다
	for deg in [-135.0, -90.0, -45.0]:
		c.facet(HUB, deg, 146.0, GUARD, GUARD * Core.OCT, GROUND - 0.5, GROUND + 2.0, Kit.M.PAINT, c.iron(0.95, {"wear": 0.6, "takes": true}))
		c.facet(HUB, deg, GUARD - 9.0, GUARD, GUARD * Core.OCT, GROUND - 1.0, GROUND + 2.0, Kit.M.PAINT, c.iron(2.3, {"wear": 0.6, "takes": true}))
	for s in [-1.0, 1.0]:
		k.block(Vector3(minf(HUB.x, HUB.x + GUARD * float(s)), GROUND - 0.6, -GUARD * Core.OCT), Vector3(maxf(HUB.x, HUB.x + GUARD * float(s)), GROUND + 2.0, EDGE), Kit.M.PAINT, c.iron(0.95, {"wear": 0.6, "takes": true}))
		k.block(Vector3(minf(HUB.x + (GUARD - 9.0) * float(s), HUB.x + GUARD * float(s)), GROUND - 1.0, -GUARD * Core.OCT), Vector3(maxf(HUB.x + (GUARD - 9.0) * float(s), HUB.x + GUARD * float(s)), GROUND + 2.0, EDGE), Kit.M.PAINT, c.iron(2.3, {"wear": 0.6, "takes": true}))
	for deg in [-135.0, -90.0, -45.0]:      # 코어에서 제어반으로 가는 배선의 덮개
		c.facet(HUB, deg, 84.0, 330.0, 15.0, GROUND - 1.4, GROUND + 2.0, Kit.M.PAINT, c.iron(0.7, {"takes": true}))
		c.facet(HUB, deg, 92.0, 104.0, 104.0 * Core.OCT, GROUND - 3.0, GROUND + 2.0, Kit.M.PAINT, c.iron(1.4, {"takes": true}))      # 덮개가 내려앉던 테
	for s in [-1.0, 1.0]:
		k.block(Vector3(minf(HUB.x + 92.0 * float(s), HUB.x + 104.0 * float(s)), GROUND - 3.0, -104.0 * Core.OCT), Vector3(maxf(HUB.x + 92.0 * float(s), HUB.x + 104.0 * float(s)), GROUND + 2.0, EDGE), Kit.M.PAINT, c.iron(1.4, {"takes": true}))
	k.close()
	c.lip(LEFT, RIGHT, GROUND, 3.4, EDGE + 0.3, 0.14)

func _walls() -> void:
	k.zone = "mid"
	c.blast_wall(HUB.x - WALL, 1.0, TOP, GROUND, -WALL * Core.OCT, DOOR.x, DOOR.y, LINTEL, 97.0, "room", 384.0)
	c.blast_wall(HUB.x + WALL, -1.0, TOP, GROUND, -WALL * Core.OCT, DOOR.x, DOOR.y, LINTEL, 68.0, "ward", 384.0)
	k.card(-WALL * Core.OCT + 1.0)
	c.shield_window(HUB.x - WALL * Core.OCT - 40.0, HUB.x + WALL * Core.OCT + 40.0, TOP - 4.0, GROUND + 4.0, -WALL, 92.0, Rect2(640.0, 26.0, 640.0, 352.0), [790.0, 1130.0])
	var stone: Dictionary = c.skin(c._dye(Core.STONE * 0.54), Vector4(262.0, 148.0, 0.7, 0.4), 67)
	for deg in [-135.0, -45.0]:
		c.facet(HUB, deg, WALL, WALL + 60.0, WALL * Core.OCT + 24.0, TOP - 4.0, GROUND + 4.0, Kit.M.CONCRETE, stone)
	for deg in [-157.5, -112.5, -67.5, -22.5]:      # 모서리마다 선 벽기둥
		c.facet(HUB, deg, WALL / cos(PI / 8.0) - 46.0, WALL / cos(PI / 8.0) + 10.0, 30.0, TOP - 4.0, GROUND + 4.0, Kit.M.CONCRETE, c.skin(c._dye(Core.STONE * 0.62), Vector4(262.0, 148.0, 0.7, 0.4), 71))
	c.lamp_wall(HUB, -135.0, WALL, 8.0, 230.0, 128.0, 372.0, 9, 5, [[2, 1, 0.022], [3, 1, 0.013], [6, 3, 0.018]], Core.GLARE)
	c.lamp_wall(HUB, -45.0, WALL, -22.0, 204.0, 150.0, 372.0, 7, 4, [[1, 2, 0.018], [5, 0, 0.016]], Core.GLARE)
	k.uncard()

# 차폐창 너머. 코어가 데운 물을 받는 용기들이 선 어두운 홀이다
func _hall() -> void:
	k.zone = "mid"
	k.card(-WALL - 90.0)
	k.block(Vector3(-400.0, -700.0, -2300.0), Vector3(2320.0, 900.0, -2260.0), Kit.M.CONCRETE, c.skin(c._dye(Core.STONE * 0.36), Vector4(420.0, 260.0, 0.7, 0.5), 73))
	for e in [[508.0, -1420.0, 96.0, 40.0], [792.0, -1640.0, 104.0, -30.0], [1040.0, -1360.0, 88.0, 72.0], [1322.0, -1700.0, 108.0, -46.0], [1500.0, -1380.0, 92.0, 30.0]]:
		c.vessel(float(e[0]), float(e[1]), float(e[2]), float(e[3]), 900.0)
	k.uncard()

func _ceiling() -> void:
	k.zone = "near"
	k.solid(Vector3(LEFT, TOP - 26.0, -WALL - 30.0), Vector3(RIGHT, TOP, EDGE - 8.0), Kit.M.CONCRETE, c.skin(c._dye(Core.STONE * 0.34), Vector4(300.0, 220.0, 0.6, 0.6), 43), {"sides": "b"})
	c._core(Vector3(LEFT, TOP - 420.0, -WALL - 30.0), Vector3(RIGHT, TOP - 0.5, EDGE - 5.0), Kit.M.CONCRETE, {"tint": c._dye(Core.STONE * 0.11), "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})
	k.card(-40.0)
	for deg in [-157.5, -112.5, -67.5, -22.5]:      # 코어 위로 모이는 보
		c.facet(HUB, deg, 130.0, WALL / cos(PI / 8.0), 15.0, TOP - 2.0, TOP + 44.0, Kit.M.PAINT, c.iron(1.2, {"takes": true}))
	for e in [[330.0, 1.0], [660.0, 0.9]]:
		for deg in [-135.0, -90.0, -45.0]:
			c.facet(HUB, deg, float(e[0]), float(e[0]) + 18.0, (float(e[0]) + 18.0) * Core.OCT, TOP - 2.0, TOP + 30.0, Kit.M.PAINT, c.iron(float(e[1]), {"takes": true}))
	k.uncard()

# ── 단 ─────────────────────────────────────────────────────

func _terraces() -> void:
	k.zone = "near"
	var low0: float = D[3].x - HUB.x      # 낮은 단의 안쪽과 바깥쪽 거리
	var low1: float = D[3].y - HUB.x
	var high0: float = D[1].x - HUB.x
	var high1: float = D[1].y - HUB.x
	k.card(1.6)
	c.terrace(HUB, high0, high1, D[1].z, 26.0, 40.0, 0.9)
	var mid: float = (high0 + high1) * 0.5 / cos(PI / 8.0)
	for deg in [-157.5, -112.5, -67.5, -22.5]:
		var a: float = deg_to_rad(float(deg))
		c.pillar(HUB.x + mid * cos(a), HUB.z + mid * sin(a), D[1].z + 26.0, GROUND, 13.0, 1.1)
	for s in [-1.0, 1.0]:      # 앞으로 뻗은 팔은 끝 벽에서 나온 보 셋이 받친다
		for z in [-34.0, -150.0]:
			var a: float = HUB.x + WALL * float(s)
			var b: float = HUB.x + (high0 + 8.0) * float(s)
			k.block(Vector3(minf(a, b), D[1].z + 26.0, float(z) - 11.0), Vector3(maxf(a, b), D[1].z + 48.0, float(z) + 11.0), Kit.M.PAINT, c.iron(1.15, {"takes": true}))
		c.pillar(HUB.x + (high0 + 18.0) * float(s), -150.0, D[1].z + 48.0, GROUND, 11.0, 1.2)
	k.uncard()
	k.card(1.8)
	for e in [[-1.0, 1.0], [1.0, 0.86]]:      # 경비가 들어서는 양쪽 바닥을 비춘다. 이 등이 없으면 문 앞에 선 경비가 바닥에 묻힌다
		_batten(HUB.x + (high0 + high1) * 0.5 * float(e[0]), 84.0, D[1].z + 26.0, -58.0, 20.0, 52.0 * float(e[1]))
	k.uncard()
	_cove(high1, D[1].z)
	k.card(4.6)
	c.terrace(HUB, low0, low1, D[3].z, 20.0, 0.0, 1.0)
	for e in [[-1.0, 0.9], [1.0, 1.0]]:
		_batten(HUB.x + (low0 + low1) * 0.5 * float(e[0]), 58.0, D[3].z + 20.0, -52.0, 12.0, 17.0 * float(e[1]))
	mid = (low0 + low1) * 0.5 / cos(PI / 8.0)
	for deg in [-157.5, -112.5, -67.5, -22.5]:
		var a: float = deg_to_rad(float(deg))
		c.pillar(HUB.x + mid * cos(a), HUB.z + mid * sin(a), D[3].z + 20.0, GROUND, 11.0, 1.2)
	c.console_row(HUB, -90.0, low0 + 22.0, 128.0, D[3].z, 0.0, [-84.0, -30.0, 62.0], [1], Core.GLARE)
	c.console_row(HUB, -135.0, low0 + 22.0, 120.0, D[3].z, 0.0, [-70.0, 6.0, 58.0], [], Core.GLARE)
	c.console_row(HUB, -45.0, low0 + 22.0, 120.0, D[3].z, 0.0, [-56.0, 20.0, 74.0], [2], Core.GLARE)
	k.uncard()
	for e in D:
		c.lip(e.x, e.y, e.z, 3.8, 6.4)

# 단의 밑면에 짧은 봉 둘로 매단 띠등. x 는 가운데, half 는 반 길이, under 는 단의 밑면, drop 은 매단 길이다. 유리가 앞으로 조금 기울어 있어 보는 쪽에서도 등이 보인다.
func _batten(x: float, half: float, under: float, z: float, drop: float, power: float) -> void:
	var way := Vector3(0.0, 0.86, 0.51).normalized()
	var side: Vector3 = way.cross(Vector3.RIGHT)
	var at := Vector3(x, under + drop, z)
	for s in [-0.7, 0.7]:
		k.bar(Kit.S.CYL, Vector3(x + half * float(s), under - 1.0, z), Vector3(x + half * float(s), under + drop - 4.0, z), 1.6, 1.6, Kit.M.PAINT, c.iron(1.2))
	k.put(Kit.S.BOX, at - way * 4.2, Vector3(half + 5.0, 9.0, 3.8), Kit.M.PAINT, c.iron(1.5, {"quat": Basis(Vector3.RIGHT, side, Vector3.RIGHT.cross(side)).get_rotation_quaternion()}))
	c.lens(at, Vector3(half, 0.0, 0.0), side * 6.0, way, power, {"group": G.WORK, "col": WORK, "glass": WORK, "shine": 3.4, "inner": 56.0, "outer": 86.0})

# 높은 단의 바깥 모서리 뒤에 숨긴 등. 벽을 아래에서 위로 훑어 올려, 단에 선 사람과 난간이 밝은 벽 앞의 윤곽으로 보이게 한다.
func _cove(r: float, y: float) -> void:
	k.card(1.0)
	for deg in [-135.0, -90.0, -45.0]:
		c.facet(HUB, deg, r + 1.0, r + 4.0, r * Core.OCT, y - 9.0, y + 12.0, Kit.M.PAINT, c.iron(1.1))      # 등을 가린 턱
	k.uncard()
	for e in [[-135.0, 1.0], [-90.0, 0.8], [-45.0, 0.86]]:
		var a: float = deg_to_rad(float(e[0]))
		var out := Vector3(cos(a), 0.0, sin(a))
		k.rect_light(HUB + out * (r + 12.0) + Vector3(0.0, y - HUB.y - 2.0, 0.0), Vector3(-out.z, 0.0, out.x) * r * Core.OCT * 0.84, out * 5.0, out * 0.66 + Vector3(0.0, -0.75, 0.0), Core.GLARE, 9.0 * float(e[1]), 56.0, 88.0, G.COVE)
	for e in [[-1.0, 0.9], [1.0, 1.0]]:      # 앞으로 뻗은 두 팔의 뒤쪽 벽
		var s: float = float(e[0])
		k.rect_light(Vector3(HUB.x + (r + 12.0) * s, y - 2.0, -196.0), Vector3(0.0, 0.0, 120.0), Vector3(5.0, 0.0, 0.0), Vector3(0.66 * s, -0.75, 0.0), Core.GLARE, 9.0 * float(e[1]), 56.0, 88.0, G.COVE)

# 들어 올린 차폐 덮개와 그것을 매단 권양기
func _cover() -> void:
	k.zone = "near"
	k.card(3.4)
	c.bell(Vector3(HUB.x, 466.0, HUB.z - 6.0), 88.0, 168.0, TOP + 40.0)
	k.block(Vector3(HUB.x - 150.0, TOP - 2.0, -26.0), Vector3(HUB.x + 150.0, TOP + 26.0, 8.0), Kit.M.PAINT, c.iron(1.4, {"takes": true}))
	k.block(Vector3(HUB.x - 46.0, TOP + 20.0, -34.0), Vector3(HUB.x + 46.0, TOP + 62.0, 12.0), Kit.M.PAINT, c.iron(1.7, {"takes": true, "r": 2.0}))
	k.uncard()

# ── 바닥 밑 ─────────────────────────────────────────────────

func _below() -> void:
	k.zone = "low"
	c.deep_stem(LEFT, RIGHT, HUB.x, 104.0, GROUND, EDGE)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	k.ball_light(Vector3(HUB.x, HEART, HUB.z - 8.0), 14.0, Core.GLARE, 16.0, G.CORE)
	k.ball_light(Vector3(HUB.x, 606.0, HUB.z - 8.0), 26.0, Core.GLARE, 64.0, G.GLOW)      # 핵에서 덮개까지 솟은 빛기둥. 핵 하나로만 비추면 발치만 타고 둘레가 꺼진다
	for e in [[-1.0, G.LEFT, 1.0], [1.0, G.RIGHT, 0.86]]:
		var s: float = float(e[0])
		k.rect_light(Vector3(HUB.x + (WALL + 190.0) * s, LINTEL + 16.0, -250.0), Vector3(70.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(-0.42 * s, 0.9, 0.10).normalized(), Core.GLARE, 30.0 * float(e[2]), 50.0, 86.0, int(e[1]))
		k.rect_light(Vector3(HUB.x + (WALL + 40.0) * s, LINTEL + 10.0, -200.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 60.0), Vector3(-0.62 * s, 0.78, 0.0).normalized(), Core.GLARE, 20.0 * float(e[2]), 44.0, 80.0, int(e[1]))
	c.fill(-200.0, 2120.0, 60.0, 0.36, {"group": G.FILL, "col": Color(0.90, 0.94, 1.0)})
	k.zone = "mid"
	k.rect_light(Vector3(960.0, -420.0, -1180.0), Vector3(520.0, 0.0, 0.0), Vector3(0.0, 0.0, 60.0), Vector3(0.0, 0.86, -0.5).normalized(), Core.GLARE, 3.2, 50.0, 86.0, G.HALL)
	k.zone = "low"
	k.rect_light(Vector3(960.0, 560.0, 760.0), Vector3(1200.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), Core.GLARE, 0.80, 70.0, 89.0, G.LOW)
	k.zone = "near"
