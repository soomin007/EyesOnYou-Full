extends RefCounted

# 화물 리프트의 셋째 방(4막). 갱의 끝이 천장 크레인이 다니는 큰 홀이다. 크레인은 왼쪽에서 오른쪽 끝의 화물문까지 짐을 나른다.
#   왼쪽    6번 턱
#   가운데  바닥 없는 갱. 앞의 레일 보가 방을 가로지르고, 멈춘 크레인의 운전실 등이 갈 쪽인 오른쪽 아래를 비스듬히 비춘다
#   오른쪽  하역장으로 열린 화물문과 나가는 문
# 저격수가 선 화물대 둘은 레일 보에 매달려 있다. 움직이는 승강대는 게임이 그린다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWarehouse._freight_gantry)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Hoist: GDScript = preload("res://tools/bake/parts/Hoist.gd")

const NAME: String = "freight_lift_2"
const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const BACK: float = -260.0          # 턱의 뒷벽
const FAR: float = -720.0           # 갱 건너편 벽
const TOP: float = -300.0           # 짓는 가장 높은 곳
const DOWN: float = 1500.0          # 갱의 벽이 내려가는 깊이
const BEAM_Z: float = -50.0         # 앞의 레일 보
const RAIL_Y: float = 92.0          # 레일 보의 윗면
const TALL: float = 52.0            # 레일 보의 높이
const PIT: Vector2 = Vector2(500.0, 2600.0)
const OPEN: float = 1312.0         # 건너편 벽이 시작하는 자리. 그 왼쪽은 안쪽 층들까지 트여 있다
const CRANE: float = 1778.0         # 크레인의 가운데
const DOOR: Rect2 = Rect2(2640.0, 372.0, 156.0, 228.0)      # 화물문

# 빛 묶음(비트)
enum G { CAB = 1, HEAD = 2, MARK = 4, YARD = 8, SKY = 16, DOOR = 32, LOW = 64, FILL = 128, STOREY = 256 }

const HEAD: Vector3 = Vector3(1812.0, 318.0, -86.0)          # 운전실 밑의 큰 등
const AIM: Vector3 = Vector3(2430.0, 540.0, -720.0)          # 비추는 자리. 건너편 벽의 오른쪽 끝, 화물문 쪽이다. 가시에 비추면 주황 끝이 하얗게 바래 위험이 읽히지 않는다

var k: RefCounted = null
var p: RefCounted = null
var h: RefCounted = null
var map: Dictionary = MapData.room("route_freight_lift", 2)
var gy: float = MapData.ground_y(map)
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.YARD | G.SKY | G.LOW | G.STOREY,
		"fog": 0.00030, "fog_g": 0.40, "amb": Vector4(0.0030, 0.0030, 0.0031, 0.024),
		"fog_tint": Vector4(0.985, 0.99, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.4, "spp": 96, "lens": 3.0, "focus": -400.0, "far": 9000.0, "together": 0.010},
		"mid": {"scale": 1.4, "spp": 80},
		"near": {"scale": 1.6, "spp": 80},
		"low": {"scale": 1.2, "spp": 64},
	}

func beams() -> Array:
	return [
		{"name": "head", "from": HEAD, "to": AIM, "wide": 18.0, "fog": 0.0014, "fog_lights": G.HEAD, "behind": -6000.0, "eye": HEAD.x, "stop": FAR + 2.0, "order": [[-330.0, 1.0]], "soft": [16.0, 60.0, 40.0]},
	]

func rig() -> Dictionary:
	return {"devices": placed + ["spikes"], "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	h = Hoist.new(kit)
	_in("near")
	h.landing(-400.0, PIT.x, gy, BACK - 4.0, EDGE, "r")
	var last: int = h.landing(PIT.y, wide + 300.0, gy, BACK - 4.0, EDGE, "l", 66.0, 75)
	h.spike_bed((map["spikes"] as Array)[0], PIT.x, PIT.y, gy, BACK - 4.0, EDGE, [676.0, 888.0, 1120.0, 1318.0, 1534.0, 1708.0, 1900.0, 2130.0, 2292.0, 2470.0])
	_walls()
	_crane()
	_rails()
	_yard()
	_in("near")
	placed = h.finish(map, NAME, last, G.DOOR, BACK, -240.0, {"tint": Parts.CONC * 0.9, "b": Vector4(98.0, 124.0, 0.9, 0.6), "wear": 0.8, "r": 1.6, "takes": true})
	h.well(map, G.LOW, G.FILL, {"walls": [[-400.0, PIT.x - 8.0], [PIT.y + 8.0, wide + 300.0]], "posts": [[1148.0, 24.0, gy + 32.0], [1884.0, 26.0, gy + 32.0]], "lamps": [[176.0, 60.0], [2742.0, 80.0]], "drains": [332.0]})
	_lights()

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 1.0, seed_: int = 37) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(92.0, 124.0, 0.85, 0.7), "wear": 0.6, "r": 1.2, "seed": seed_, "takes": true}

# ── 벽 ────────────────────────────────────────────────────

func _walls() -> void:
	_in("mid")
	k.solid(Vector3(-400.0, TOP, -1390.0), Vector3(520.0, DOWN, BACK), Kit.M.CONCRETE, _conc(1.0, 31), {"sides": "r"})      # 6번 턱의 벽
	h.level_mark("6", Vector3(300.0, 262.0, BACK), 76.0, 56.0, 0.86, {"group": G.MARK, "up": TOP})
	# 화물문이 난 끝 벽
	k.solid(Vector3(2580.0, TOP, FAR - 40.0), Vector3(2604.0, DOWN, BACK - 60.0), Kit.M.CONCRETE, _conc(1.0, 38), {"sides": "l"})
	var back: float = BACK - 70.0
	var hole: int = k.mass(Vector3(2580.0, TOP, back), Vector3(wide + 300.0, DOWN, BACK), {"sides": "l", "hollow": true})
	k.block(Vector3(2580.0, TOP, back), Vector3(DOOR.position.x, DOWN, BACK), Kit.M.CONCRETE, _conc(1.0, 39))
	k.block(Vector3(DOOR.end.x, TOP, back), Vector3(wide + 300.0, DOWN, BACK), Kit.M.CONCRETE, _conc(1.0, 39))
	k.block(Vector3(DOOR.position.x, TOP, back), Vector3(DOOR.end.x, DOOR.position.y, BACK), Kit.M.CONCRETE, _conc(1.0, 39))
	k.block(Vector3(DOOR.position.x, gy, back), Vector3(DOOR.end.x, DOWN, BACK), Kit.M.CONCRETE, _conc(1.0, 39))
	k.close()
	k.face(hole, "r", Vector3(2580.0, DOOR.position.y, BACK - 60.0), Vector3(DOOR.position.x, gy, BACK))
	k.face(hole, "l", Vector3(DOOR.end.x, DOOR.position.y, BACK - 60.0), Vector3(wide, gy, BACK))
	_in("near")
	h.cargo_door(DOOR.position.x, DOOR.end.x, DOOR.position.y, gy - 0.7, BACK, DOOR.position.y + 34.0)
	# 갱 건너편의 벽. 먼 레일 보를 받치는 기둥이 벽에서 나와 있다. 간격은 크레인이 서는 자리에 맞춰 저마다 다르다
	_in("far")
	k.solid(Vector3(OPEN, TOP, -1400.0), Vector3(2582.0, DOWN, FAR), Kit.M.CONCRETE, _conc(0.82, 47), {"sides": "l"})
	h.storeys([360.0, 640.0, 846.0, 1100.0, OPEN], -1080.0, 300.0, [[0, -2, 0.5], [2, -3, 0.6], [3, -1, 0.26], [1, 1, 0.10], [3, 4, 0.05]], {"group": G.STOREY, "seed": 63, "base": 590.0})
	for e in [[592.0, 34.0], [1010.0, 40.0], [OPEN + 30.0, 34.0], [1930.0, 46.0], [2396.0, 34.0]]:
		var at: Array = e
		var x: float = float(at[0])
		var r: float = float(at[1])
		k.solid(Vector3(x - r, RAIL_Y + 60.0, FAR), Vector3(x + r, DOWN, FAR + 62.0), Kit.M.CONCRETE, _conc(0.86, 48), {"sides": "lrt"})

# ── 크레인 ────────────────────────────────────────────────

func _crane() -> void:
	_in("mid")
	var low: float = RAIL_Y + TALL
	var z: float = FAR + 34.0
	k.mass(Vector3(440.0, RAIL_Y, z - 10.0), Vector3(2590.0, low, z + 10.0), {"sides": "b"})      # 먼 레일 보
	p.beam(Vector3(440.0, RAIL_Y + TALL * 0.5, z), Vector3(2590.0, RAIL_Y + TALL * 0.5, z), 10.0, TALL * 0.5, Hoist.IRON * 1.1, 0.3, 90.0, 2.4, 2.8, 118.0, 1.0)
	k.close()
	_in("near")
	k.mass(Vector3(-400.0, RAIL_Y, BEAM_Z - 11.0), Vector3(2820.0, low, BEAM_Z + 11.0), {"sides": "tb"})      # 앞의 레일 보
	p.beam(Vector3(-400.0, RAIL_Y + TALL * 0.5, BEAM_Z), Vector3(2820.0, RAIL_Y + TALL * 0.5, BEAM_Z), 11.0, TALL * 0.5, Hoist.IRON * 1.1, 0.3, 90.0, 2.4, 3.2, 122.0, 1.0)
	k.close()
	for e in [[120.0, BACK], [466.0, BACK], [2612.0, BACK]]:      # 벽에서 나온 까치발
		var x: float = float((e as Array)[0])
		k.solid(Vector3(x - 8.0, low + 0.6, BACK), Vector3(x + 8.0, low + 13.0, BEAM_Z + 13.0), Kit.M.PAINT, {"tint": Hoist.IRON * 0.9, "wear": 0.4, "r": 0.6, "b": Vector4(0.6, 0.0, 0.0, 0.0)}, {"sides": "lrb"})
	h.crane_bridge(CRANE, low, z, BEAM_Z, -430.0, 392.0)
	h.crane_cab(CRANE, low + 64.0, low + 148.0, -66.0, low + 40.0, G.CAB)
	p.flood(HEAD, AIM, Vector2(40.0, 26.0), 900.0, 3.0, 20.0, G.HEAD, Hoist.FLOOD, Parts.STEEL, Vector3(HEAD.x, low + 154.0, HEAD.z))

# ── 레일과 발판 ───────────────────────────────────────────

func _rails() -> void:
	_in("near")
	var movers: Array = map["moving_platforms"]
	var low: float = RAIL_Y + TALL
	var hangs: Array = [[[812.0]], [[1586.0]], [[2246.0]]]
	for i in 3:
		var m: Dictionary = movers[i]
		var y: float = (m["from"] as Vector2).y + 4.6
		for x in hangs[i][0]:
			h.hanger_rod(float(x), low, y, BEAM_Z)
		var half: float = float(m["w"]) * 0.5 + 11.5
		for e in [(m["from"] as Vector2).x - half, (m["to"] as Vector2).x + half]:
			var at := Vector3(float(e), y, -22.0)
			if at.x < PIT.x - 4.0 or at.x > PIT.y + 4.0:
				p.stand(at, gy)
			else:      # 갱 위에 뜬 끝은 레일 보에서 내려온 쇠가 잡는다
				h.hanger_rod(at.x, low, y, BEAM_Z)
	for e in h.decks(map):
		h.slung_deck(e, low, BEAM_Z)

# ── 하역장 ────────────────────────────────────────────────

func _yard() -> void:
	_in("far")
	k.solid(Vector3(2600.0, gy - 0.4, -2600.0), Vector3(4400.0, gy + 20.0, BACK - 3.4), Kit.M.PLAIN, {"tint": Hoist.ASH * 0.40, "b": Vector4(0.4, 0.0, 0.0, 0.0)}, {"sides": "t"})
	k.block(Vector3(2100.0, -900.0, -2640.0), Vector3(5200.0, gy + 20.0, -2600.0), Kit.M.PLAIN, {"tint": Color(0.050, 0.050, 0.052), "b": Vector4(0.0, 0.0, 0.0, 0.0)})
	# 문보다 눈이 높아 문으로는 마당의 바닥과 그 위에 선 것만 보인다. 그래서 컨테이너를 줄지어 세워 문의 위쪽을 채운다
	for e in [[2660.0, 2855.0, 0.0, -800.0, 1.0], [2648.0, 2843.0, 1.0, -806.0, 1.5], [2904.0, 3099.0, 0.0, -790.0, 1.4], [2916.0, 3111.0, 1.0, -800.0, 0.8], [3150.0, 3345.0, 0.0, -812.0, 1.0], [3144.0, 3339.0, 1.0, -806.0, 1.3]]:
		var c: Array = e
		p.container(float(c[0]), float(c[1]), gy - 84.0 * float(c[2]), 83.0, float(c[3]) - 78.0, float(c[3]), Hoist.ASH * 0.42 * float(c[4]))

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	# 하역장 바깥벽에 달린 투광등. 문 앞의 마당과 컨테이너의 앞을 비춘다
	k.rect_light(Vector3(3010.0, -260.0, -420.0), Vector3(60.0, 0.0, 0.0), Vector3(0.0, 0.0, 60.0), Vector3(-0.16, 0.96, -0.20).normalized(), Hoist.FLOOD, 150.0, 12.0, 46.0, G.YARD)
	k.rect_light(Vector3(1550.0, -900.0, -400.0), Vector3(900.0, 0.0, 0.0), Vector3(0.0, 0.0, 200.0), Vector3(0.0, 1.0, 0.0), Hoist.FLOOD, 2.2, 50.0, 86.0, G.SKY)
	h.fill(-200.0, wide + 300.0, 60.0, 0.30, {"group": G.FILL, "col": Color(1.0, 0.99, 0.97)})
