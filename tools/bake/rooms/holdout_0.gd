extends RefCounted

# 저지선(4막). 화물차가 한쪽 문으로 들어와 검사를 받고 맞은편 문으로 나가던 통제 구역이다. 가운데에 둥근 통제 데스크가 있고, 뒷벽의 회랑에서 점검 통로 둘이 앞으로 뻗어 나온다.
# 침입이 들켜 봉쇄됐고 양쪽 문의 셔터가 바닥까지 내려와 있다. 문틀을 두른 등이 붉다.
#
# 잠긴 동안의 빛은 데스크 위의 비상 투광등 하나와 두 통로 밑의 작은 등이다. 적이 서는 양쪽 바닥은 통로 밑의 등이 밝힌다.
# 적을 다 정리하면 문틀의 등이 초록으로 바뀌고 셔터가 올라가며, 그 밑으로 화물차의 전조등과 투광등이 바닥을 훑고 들어온다(BakedRoom.bolt).
# 그때는 두 문 앞이 가장 밝으므로 나갈 데가 보인다.
# 카메라가 멈춘 방이라 깊이를 800 까지 팠다. 요원의 뒤에는 바닥만 놓이고, 데스크와 회랑과 상황판은 모두 요원의 머리 위에 보인다.
# 바리케이드와 포탑은 게임이 그린다. 나가는 문은 없다.
#     python tools/bake/bake.py shoot holdout_0 --res 0.5 --spp 0.3
#     python tools/bake/bake.py view holdout_0 <그림.jpg> --cam "960,450,0.6667"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Core: GDScript = preload("res://tools/bake/parts/Core.gd")

const ROOM: String = "holdout_0"
const LEFT: float = -760.0          # 바닥을 이어 놓는 양 끝. 문 밖의 길이 셔터 밑으로 보인다
const RIGHT: float = 2680.0
const GROUND: float = 820.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const TOP: float = 6.0              # 천장의 아랫면
const BACK: float = -800.0
const WALL_L: float = 20.0          # 양끝 벽의 안쪽 면
const WALL_R: float = 1900.0
const GATE := Vector2(-476.0, -70.0)      # 차량 문의 뒤와 앞
const LINTEL: float = 540.0         # 차량 문의 위 끝
const RISE: float = 152.0           # 풀렸을 때 셔터가 올라가는 높이
const WALK: float = 520.0           # 회랑과 통로의 윗면. 저격 발판과 같은 높이다
const FRONT: float = -694.0         # 회랑의 앞 끝
const DESK := Vector3(960.0, 820.0, -486.0)

# 빛 묶음(비트)
enum G { LEFT = 1, RIGHT = 2, LAMP = 4, FILL = 8, NOSE = 16, LOW = 32, UNDER = 64, LOCK = 128, OPEN = 256 }
const FREED: int = G.LEFT | G.RIGHT | G.NOSE | G.OPEN      # 문이 풀렸을 때만 드는 빛

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_holdout", 0)
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF & ~(G.LOW | FREED), "fog_lights": 0,
		"again": {"x": [LEFT, RIGHT], "lights": FREED, "off": G.LOCK, "scale": 0.6},      # 문이 풀린 모습
		"fog": 0.00030, "fog_g": 0.42, "amb": Vector4(0.0046, 0.0046, 0.0047, 0.026),
		"fog_tint": Vector4(1.0, 0.99, 0.965, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 2.0, "spp": 80, "far": 9000.0, "together": 0.02},
		"near": {"scale": 2.0, "spp": 72, "far": 9000.0},
		"lock": {"scale": 2.0, "spp": 72, "far": 9000.0},
		"go": {"scale": 2.0, "spp": 72, "far": 9000.0, "lights": 0xFFFF & ~(G.LOW | G.LOCK), "lit": true},      # 문이 풀렸을 때 켜지는 등의 유리
		"low": {"scale": 1.2, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}

# 데스크 위의 비상등과, 문이 풀렸을 때 셔터 밑으로 들어오는 투광등이 먼지 낀 공기를 밝힌다. 문 앞의 것은 통로의 앞다리 바로 뒤에서 겹친다
func beams() -> Array:
	return [
		{"name": "left", "from": Vector3(WALL_L - 190.0, 640.0, -390.0), "to": Vector3(500.0, 850.0, -220.0), "wide": 24.0, "lit": true, "fog_lights": G.LEFT, "fog": 0.0009, "behind": -480.0, "stop": -800.0, "soft": [40.0, 30.0, 90.0], "order": [[-66.0, 1.0]]},
		{"name": "right", "from": Vector3(WALL_R + 190.0, 640.0, -410.0), "to": Vector3(1420.0, 850.0, -250.0), "wide": 24.0, "lit": true, "fog_lights": G.RIGHT, "fog": 0.0009, "behind": -480.0, "stop": -800.0, "soft": [40.0, 30.0, 90.0], "order": [[-66.0, 1.0]]},
		{"name": "lamp", "from": Vector3(DESK.x - 42.0, TOP + 84.0, DESK.z + 10.0), "to": Vector3(DESK.x - 74.0, GROUND, DESK.z + 30.0), "wide": 22.0, "fog_lights": G.LAMP, "fog": 0.0005, "behind": -700.0, "stop": -800.0, "soft": [16.0, 60.0, 60.0], "order": [[-190.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE],
		"gates": [0.55, 1.2], "bulbs": {"x": [DESK.x], "from": -9000.0, "ramp": 1.0, "reach": 100000.0},
		"moves": [{"sprite": "gate", "at": [DESK.x, GROUND], "lift": [0.0, -RISE]}]}

func spots() -> Dictionary:
	return {"gate": {"at": [DESK.x, GROUND], "moves": [[0.0, 0.0], [0.0, -RISE * 0.5], [0.0, -RISE]]}}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Core.new(kit)
	D = c.decks(map)
	k.zone = "near"
	_floor()
	_walls()
	_ceiling()
	_gallery()
	_piers()
	_desk()
	var dev: RefCounted = Devices.new(k)
	placed = dev.place(map, ROOM)
	_below()
	_lights()

# ── 껍데기 ──────────────────────────────────────────────────

func _floor() -> void:
	k.mass(Vector3(LEFT, GROUND, BACK - 8.0), Vector3(RIGHT, GROUND + 10.0, EDGE), {"sides": "t", "look": "floor"})
	k.block(Vector3(LEFT, GROUND, BACK - 8.0), Vector3(RIGHT, GROUND + 10.0, EDGE), Kit.M.FLOOR, {"tint": Core.STONE * 0.74, "b": Vector4(356.0, 0.05, 0.0, 0.0), "wear": 0.6, "r": 0.8, "takes": true, "seed": 27})
	k.close()
	c.lip(LEFT, RIGHT, GROUND, 3.4, EDGE + 0.3, 0.14)
	# 두 문을 잇는 바퀴 자국. 화물차가 데스크 앞을 지나다니며 남겼다
	for e in [[330.0, -226.0, 420.0, 4.0], [390.0, -150.0, 430.0, 3.0], [1540.0, -238.0, 440.0, -4.0], [1500.0, -160.0, 400.0, -2.5]]:
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), 9.0), Kit.F.TOP, Color(0.035, 0.035, 0.035), 0.5, Vector4(5.0, 0.0, 0.0, 0.0), float(e[3]))
	for e in [[352.0, -282.0, 9.0, 150.0], [1590.0, -262.0, 9.0, 132.0]]:      # 문마다 하나씩 그은 정지선. 차가 여기서 멈춰 검문을 받았다
		k.mark(Kit.K.STRIPE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Core.PALE * 0.55, 0.42)
	for e in [[704.0, -300.0, 60.0, 34.0], [1196.0, -640.0, 90.0, 40.0], [1010.0, -170.0, 84.0, 18.0]]:      # 데스크를 드나든 발길
		k.mark(Kit.K.SCUFF, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.12, 0.12, 0.118), 0.4)

func _walls() -> void:
	k.zone = "mid"
	k.block(Vector3(WALL_L - 90.0, TOP - 8.0, BACK - 30.0), Vector3(WALL_R + 90.0, GROUND + 8.0, BACK), Kit.M.CONCRETE, c.skin(Core.STONE * 0.62, Vector4(262.0, 148.0, 0.7, 0.45), 61))
	for e in [[WALL_L, 1.0], [WALL_R, -1.0]]:
		c.gate_wall(float(e[0]), float(e[1]), TOP, GROUND, BACK, GATE.x, GATE.y, LINTEL, "line")
		c.gate_lamps(float(e[0]), float(e[1]), GROUND, GATE.x, GATE.y, LINTEL, G.LOCK, G.OPEN)
	c.nose(-150.0, 1.0, -410.0, GROUND, G.NOSE, 900.0)
	c.nose(2074.0, -1.0, -436.0, GROUND, G.NOSE, 900.0)
	c.zone_board(Rect2(596.0, 126.0, 728.0, 268.0), BACK, 7, 0.10, "board")
	c.wall_duct(WALL_L - 40.0, WALL_R + 40.0, TOP + 44.0, TOP + 92.0, BACK, [402.0, 1186.0, 1618.0])
	k.card(BACK + 6.0)
	for x in [1236.0, 1246.0, 1254.0]:      # 상황판의 배선. 회랑의 바닥을 지나 아래층의 벽을 타고 내려간다
		k.block(Vector3(float(x) - 2.4, 390.0, BACK), Vector3(float(x) + 2.4, GROUND, BACK + 6.0), Kit.M.PAINT, c.iron(1.5))
	k.uncard()
	for x in [452.0, 1492.0]:
		c.far_door(float(x), WALK, BACK)
	c.shield_rack(356.0, GROUND, BACK, 8, [2, 3, 6])
	c.spare_frames(1396.0, GROUND, BACK, 3)

func _ceiling() -> void:
	k.zone = "near"
	k.solid(Vector3(LEFT, TOP - 26.0, BACK - 30.0), Vector3(RIGHT, TOP, EDGE - 8.0), Kit.M.CONCRETE, c.skin(Core.STONE * 0.30, Vector4(300.0, 220.0, 0.6, 0.8), 43), {"sides": "b"})
	c._core(Vector3(LEFT, TOP - 420.0, BACK - 30.0), Vector3(RIGHT, TOP - 0.5, EDGE - 5.0), Kit.M.CONCRETE, {"tint": Core.STONE * 0.11, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})
	for e in [[-196.0, 1.1], [-472.0, 0.9], [-668.0, 0.8]]:      # 방을 가로지르는 보
		k.solid(Vector3(WALL_L - 60.0, TOP - 3.0, float(e[0]) - 14.0), Vector3(WALL_R + 60.0, TOP + 46.0, float(e[0]) + 14.0), Kit.M.PAINT, c.iron(float(e[1])), {"sides": "b"})
	for e in [[356.0, -196.0, 128.0], [1236.0, -196.0, 122.0], [646.0, -472.0, 118.0], [1700.0, -472.0, 124.0]]:
		c.dead_bay(float(e[0]), TOP + float(e[2]), float(e[1]), TOP + 44.0)

# ── 회랑과 통로 ─────────────────────────────────────────────

func _gallery() -> void:
	k.zone = "mid"
	k.solid(Vector3(WALL_L - 60.0, WALK, BACK), Vector3(WALL_R + 60.0, WALK + 20.0, FRONT), Kit.M.PAINT, c.iron(0.9), {"sides": "t"})
	k.block(Vector3(WALL_L, WALK - 1.0, FRONT), Vector3(WALL_R, WALK + 25.0, FRONT + 3.0), Kit.M.PAINT, c.iron(1.3))
	p.railing(D[0].y, D[1].x, WALK, FRONT - 2.0, 35.0, 88.0, Core.IRON * 1.3, 1.5)
	for x in [596.0, 1338.0]:
		k.solid(Vector3(float(x) - 11.0, WALK + 20.0, FRONT - 28.0), Vector3(float(x) + 11.0, GROUND, FRONT - 6.0), Kit.M.PAINT, c.iron(1.1), {"sides": "lr"})

func _piers() -> void:
	k.zone = "near"
	c.pier(D[0].x, D[0].y, D[0].z, GROUND, FRONT, "r")
	c.pier(D[1].x, D[1].y, D[1].z, GROUND, FRONT, "l")
	for e in [[D[0], 760.0, -92.0], [D[1], 790.0, -104.0]]:      # 통로 밑에 매단 작은 등. 잠긴 동안 양쪽 바닥을 밝힌다
		var at := Vector3((float(e[0].x) + float(e[0].y)) * 0.5, float(e[0].z) + 34.0, float(e[2]))
		k.card(at.z + 6.0)
		k.block(at + Vector3(-19.0, -13.0, -6.0), at + Vector3(19.0, 0.0, 6.0), Kit.M.PAINT, c.iron(1.3))
		c.lens(at + Vector3(0.0, 1.6, 0.0), Vector3(16.0, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 1.0, 0.10).normalized(), float(e[1]), {"group": G.UNDER, "col": Core.FLOOD, "glass": Core.FLOOD, "shine": 6.0, "inner": 40.0, "outer": 80.0})
		k.uncard()
	c.bracket(D[2].x, D[2].y, D[2].z, D[0].y - 8.0)
	c.bracket(D[3].x, D[3].y, D[3].z, D[1].x + 8.0)

func _desk() -> void:
	k.zone = "mid"
	c.ring_desk(DESK, 256.0, [[36.0, 50.0, 0.0], [66.0, 58.0, 0.0], [98.0, 50.0, 0.0], [128.0, 58.0, 0.0], [158.0, 46.0, 0.0], [203.0, 48.0, 0.0], [232.0, 58.0, 0.0], [262.0, 58.0, 0.05], [334.0, 52.0, 0.0], [4.0, 44.0, 0.0]], [[-118.0, 66.0, 250.0], [64.0, -96.0, 80.0], [136.0, 46.0, 200.0], [-40.0, -110.0, 20.0]], 300.0)
	_lamp(Vector3(DESK.x - 20.0, TOP + 78.0, DESK.z + 10.0))

# 데스크 위에 매달린 비상 투광등. 가로보에서 봉 둘로 내려온 틀에 등 넷이 달려 있고 비상 전원이 닿는 것은 가운데 하나뿐이다
func _lamp(at: Vector3) -> void:
	k.card(at.z + 8.0)
	k.block(at + Vector3(-92.0, -20.0, -5.0), at + Vector3(92.0, -13.0, 5.0), Kit.M.PAINT, c.iron(1.5))
	for x in [-66.0, 66.0]:
		k.block(at + Vector3(float(x) - 1.6, -80.0, -1.6), at + Vector3(float(x) + 1.6, -16.0, 1.6), Kit.M.PAINT, c.iron(1.2))
	for i in 4:
		var x: float = -69.0 + 46.0 * float(i)
		k.put(Kit.S.TAPER, at + Vector3(x, -5.0, 0.0), Vector3(17.0, 9.0, 13.0), Kit.M.PAINT, c.iron(1.3, {"a": Vector4(0.6, 0.6, 0.0, 0.0)}))
		c.lens(at + Vector3(x, 4.6, 0.0), Vector3(14.0, 0.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(-0.05, 1.0, 0.03), 1500.0 if i == 1 else 0.0, {"group": G.LAMP, "col": Core.FLOOD, "glass": Core.FLOOD, "shine": 9.0, "inner": 13.0, "outer": 33.0})
	k.uncard()

# ── 바닥 밑 ─────────────────────────────────────────────────

func _below() -> void:
	k.zone = "low"
	c.cable_pit(LEFT, RIGHT, GROUND, EDGE, DESK.x)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	for e in [[-1.0, WALL_L, -390.0, G.LEFT], [1.0, WALL_R, -410.0, G.RIGHT]]:
		var s: float = float(e[0])
		var x: float = float(e[1])
		var z: float = float(e[2])
		k.rect_light(Vector3(x + 190.0 * s, 636.0, z), Vector3(0.0, 0.0, 90.0), Vector3(0.0, 22.0, 0.0), Vector3(-0.92 * s, 0.38, 0.20).normalized(), Core.FLOOD, 30.0, 46.0, 84.0, int(e[3]))      # 문 밖의 투광등
		k.rect_light(Vector3(x + 250.0 * s, 440.0, z - 40.0), Vector3(0.0, 0.0, 200.0), Vector3(160.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Core.FLOOD, 2.2, 60.0, 85.0, int(e[3]))      # 셔터 밑으로 보이는 문 밖의 바닥을 밝힌다
	c.fill(-200.0, 2120.0, 60.0, 0.54, {"group": G.FILL, "col": Color(1.0, 0.99, 0.97)})
	k.zone = "low"
	k.rect_light(Vector3(960.0, 560.0, 760.0), Vector3(1200.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), Core.FLOOD, 0.60, 70.0, 89.0, G.LOW)
	k.zone = "near"
