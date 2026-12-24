extends RefCounted

# 봉쇄 게이트(5막, 드라이브를 반출하고 나가는 길). 단마다 천장에서 두꺼운 셔터가 내려오다 멈춰 있는 쇠 통로다.
# 빛은 왼쪽 끝에서 쫓아오는 투광등 하나뿐이다. 빛은 셔터 밑으로만 새어 나오므로 오른쪽으로 갈수록 남은 틈과 함께 얇아진다.
# 셔터의 번호는 5 에서 1 까지 줄어들고, 바닥에서 셔터까지의 틈은 300 에서 160 까지 좁아진다. 틈이 가장 좁은 데서도 요원의 키(56)보다 훨씬 높다.
#     python tools/bake/bake.py shoot escape_extract_0 --res 0.5 --spp 0.12
#     python tools/bake/bake.py view escape_extract_0 <그림.jpg> --cam "640,890;1500,800;2400,620;3160,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Exit: GDScript = preload("res://tools/bake/parts/Exit.gd")

const ROOM: String = "escape_extract_0"
const LEFT: float = -320.0
const RIGHT: float = 4120.0
const GROUND: float = 1050.0
const EDGE: float = 9.0
const BACK: float = -420.0          # 통로의 뒷벽
# 단마다 [왼쪽 끝, 오른쪽 끝, 바닥, 천장]
const RUNS: Array = [[LEFT, 600.0, 1050.0, 580.0], [600.0, 1360.0, 960.0, 490.0], [1360.0, 2080.0, 870.0, 400.0], [2080.0, 2730.0, 780.0, 290.0], [2730.0, 3290.0, 690.0, 220.0], [3290.0, RIGHT, 600.0, 130.0]]
# 셔터 [가운데 x, 틈의 높이, 번호, 선 단]
const GATES: Array = [[738.0, 300.0, "g5", 1], [1430.0, 262.0, "g4", 2], [2150.0, 226.0, "g3", 3], [2797.0, 192.0, "g2", 4], [3392.0, 160.0, "g1", 5]]
const HALF: float = 42.0            # 셔터 두께의 반
const CHASE := Vector3(-12000.0, 2198.0, 3300.0)      # 쫓아오는 투광등. 아주 먼 데서 오므로 빛이 나란하다
const CHASE_AT := Vector3(2000.0, 676.0, -170.0)

# 위쪽 벽의 틈 [단, 네모]. 너머에 나란히 달리는 점검 통로가 어둑하게 보인다
const SLITS: Dictionary = {2: Rect2(1706.0, 478.0, 196.0, 62.0), 4: Rect2(3010.0, 296.0, 168.0, 58.0)}

# 빛 묶음(비트)
enum G { CHASE = 1, DOOR = 2, FILL = 4, SIDE = 8 }

var k: RefCounted = null
var p: RefCounted = null
var e: RefCounted = null
var map: Dictionary = MapData.room("route_escape_extract", 0)
var D: Array[Vector3] = []
var placed: Array[String] = []
var floors: Array[int] = []

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": 0,
		"fog": 0.00042, "fog_g": 0.42, "amb": Vector4(0.0036, 0.0038, 0.0050, 0.027),
		"fog_tint": Vector4(0.93, 0.96, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.30, 0.6),
	}

func zones() -> Dictionary:
	return {
		"near": {"scale": 1.5, "spp": 64},
		"cut": {"scale": 1.2, "spp": 48, "lights": 0xFFFF & ~G.CHASE},      # 보는 쪽으로 잘린 면. 통로를 훑는 빛이 닿지 않는다
		"low": {"scale": 0.8, "spp": 48, "lights": 0xFFFF & ~G.CHASE},
	}

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 26.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	e = Exit.new(kit)
	D = e.decks(map)
	k.zone = "near"
	_shell()
	_gates()
	_decks()
	e.chill()
	_exit()
	_lights()

func _shell() -> void:
	floors = e.climb(RUNS, BACK, EDGE, {"floor": e.stone(0.72, 55, Vector2(236.0, 0.0)), "riser": e.stone(0.42, 56), "roof": e.stone(0.62, 53), "cut": "cut", "fill": e.skin(Color(0.040, 0.041, 0.046), Vector4(140.0, 96.0, 0.5, 0.55), 43)})
	for i in RUNS.size():
		var r: Array = RUNS[i]
		var y: float = float(r[2])
		var rows: Array = [float(r[3]), y - 306.0, y - 128.0, y - 26.0, y]
		var hole := Rect2()
		if SLITS.has(i):
			hole = e.gallery(SLITS[i], BACK, 7.0, G.SIDE)
			rows = [float(r[3]), hole.position.y, hole.end.y, y - 300.0 + 26.0, y - 128.0, y - 26.0, y]
		e.plated(float(r[0]), float(r[1]), rows, BACK, Exit.IRON * 1.5, 31 + i, hole)

func _gates() -> void:
	for g in GATES:
		var r: Array = RUNS[int(g[3])]
		e.shutter(float(g[0]), HALF, float(r[2]), float(r[2]) - float(g[1]), float(r[3]), BACK, str(g[2]), floors[int(g[3])])
		e.drive(float(g[0]) + HALF + 27.0, float(r[3]) + 72.0, BACK, float(r[3]) + 23.0, Exit.IRON * 1.9)
	# 구동부들을 잇는 전선관. 왼쪽 시설에서 와서 셔터의 머리를 차례로 지나 오른쪽 끝의 벽으로 들어간다
	var w: float = HALF + 26.0
	var tint: Color = Exit.IRON * 1.7
	e.trunk([Vector2(LEFT, 603.0), Vector2(622.0, 603.0), Vector2(622.0, 513.0), Vector2(738.0 - w, 513.0)], BACK + 0.4, 6.0, tint)
	e.trunk([Vector2(738.0 + w, 513.0), Vector2(1430.0 - w, 513.0)], BACK + 0.4, 6.0, tint)
	e.trunk([Vector2(1430.0 + w, 423.0), Vector2(2150.0 - w, 423.0)], BACK + 0.4, 6.0, tint)
	e.trunk([Vector2(2150.0 + w, 313.0), Vector2(2797.0 - w, 313.0)], BACK + 0.4, 6.0, tint)
	e.trunk([Vector2(2797.0 + w, 243.0), Vector2(3308.0, 243.0), Vector2(3308.0, 153.0), Vector2(3392.0 - w, 153.0)], BACK + 0.4, 6.0, tint)
	e.trunk([Vector2(3392.0 + w, 153.0), Vector2(3618.0, 153.0)], BACK + 0.4, 6.0, tint)

func _decks() -> void:
	k.zone = "cut"      # 통로를 훑는 빛이 다리까지 하얗게 밝히면 발판의 앞 모서리가 묻힌다
	for d in D:
		var y: float = GROUND
		for r in RUNS:
			if d.x >= float(r[0]) - 1.0 and d.y <= float(r[1]) + 1.0:
				y = float(r[2])
		e.stand(d.x, d.y, d.z, y, -92.0, 6.4, {"solid": true})
	k.zone = "near"

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.base = floors[-1]
	dev.group = G.DOOR
	placed = e.way_out(dev, map, ROOM, 130.0, BACK, e.stone(0.92, 61))
	# 끝 벽의 옆면에 덧댄 쇠판. 옆면은 쫓아오는 빛을 바로 마주 보아 하얗게 뜨므로 그 빛이 닿지 않는 자리에 담는다
	k.zone = "cut"
	k.solid(Vector3(3612.0, 130.0, BACK + 0.4), Vector3(3618.4, 600.0, -17.0), Kit.M.PAINT, e.iron(1.4, {"wear": 0.10, "b": Vector4.ZERO}), {"sides": "l"})
	k.zone = "near"

func _lights() -> void:
	var way: Vector3 = (CHASE_AT - CHASE).normalized()
	var side: Vector3 = way.cross(Vector3.UP).normalized()
	k.unseen()      # 화면 왼쪽 밖에 남은 셔터. 처음 화면의 벽도 위쪽은 어둡게 남는다
	k.block(Vector3(-300.0, 560.0, BACK), Vector3(-260.0, 796.0, 460.0), Kit.M.PLAIN, {"tint": Color(0.01, 0.01, 0.01), "takes": false})
	k.unfold()
	k.rect_light(CHASE, Vector3(0.0, 130.0, 0.0), side * 130.0, way, Exit.CORE, 17000.0, 7.0, 10.0, G.CHASE)
	e.slant_fill(Vector2(LEFT, 720.0), Vector2(RIGHT, 190.0), 900.0, 0.55, G.FILL)
