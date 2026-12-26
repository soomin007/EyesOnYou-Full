extends RefCounted

# 화물 리프트의 둘째 방(4막). 갱이 셋 잇따라 나오고, 뒤로 갈수록 맞은편이 멀어진다. 갱과 갱 사이의 콘크리트 벽에 층 번호가 적혀 있고 그 위에 층 표시등이 달렸다.
#   왼쪽    3번 턱. 첫 갱은 얕아서 맞은편 층들이 가깝다
#   가운데  칸막이 벽 하나를 지나면 둘째 갱이다. 두 배쯤 깊고, 오른쪽으로 갈수록 불 켜진 칸이 는다
#   오른쪽  4번 벽 너머의 셋째 갱은 맞은편이 까마득하다. 5번 턱에 나가는 문이 있다
# 갱들을 건너는 환승 궤도의 큰 보 하나가 방의 끝에서 끝까지 간다. 움직이는 승강대는 게임이 그린다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWarehouse._freight_relay)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Hoist: GDScript = preload("res://tools/bake/parts/Hoist.gd")

const NAME: String = "freight_lift_1"
const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const BACK: float = -260.0          # 턱의 뒷벽
const TOP: float = -600.0           # 짓는 가장 높은 곳. 갱이 깊을수록 높이까지 올려다보인다
const DOWN: float = 2000.0          # 갱의 옆벽이 내려가는 깊이
const PIER: float = -84.0           # 4번 벽의 앞면
const FIN: float = -70.0            # 칸막이 벽의 앞면
const BEAM_Z: float = -56.0         # 환승 궤도의 큰 보
# 갱 [왼쪽 벽, 오른쪽 벽, 맞은편 층들의 앞 끝]. 뒤로 갈수록 멀다
const SHAFTS: Array = [[690.0, 1296.0, -760.0], [1354.0, 2046.0, -1340.0], [2374.0, 2724.0, -2300.0]]
# 턱 [왼쪽, 오른쪽, 갱과 맞닿은 끝]
const LANDS: Array = [[-400.0, 670.0, "r"], [2030.0, 2390.0, "lr"], [2690.0, 3300.0, "l"]]

# 빛 묶음(비트)
enum G { MARK = 1, HALL = 2, SKY = 4, DOOR = 8, LOW = 16, FILL = 32, MARK4 = 64, MARK5 = 128 }

var k: RefCounted = null
var p: RefCounted = null
var h: RefCounted = null
var map: Dictionary = MapData.room("route_freight_lift", 1)
var gy: float = MapData.ground_y(map)
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.HALL | G.SKY | G.LOW,
		"fog": 0.00030, "fog_g": 0.40, "amb": Vector4(0.0030, 0.0030, 0.0031, 0.024),
		"fog_tint": Vector4(0.985, 0.99, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.4, "spp": 96, "lens": 4.0, "focus": -400.0, "far": 9000.0, "together": 0.010},
		"mid": {"scale": 1.4, "spp": 80},
		"near": {"scale": 1.6, "spp": 80},
		"low": {"scale": 1.2, "spp": 64},
	}

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed + ["spikes"], "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	h = Hoist.new(kit)
	_in("near")
	var last: int = -1
	for i in LANDS.size():
		var e: Array = LANDS[i]
		last = h.landing(float(e[0]), float(e[1]), gy, BACK - 4.0, EDGE, str(e[2]), 66.0, 71 + 4 * i)
	_spikes()
	_shafts()
	_walls()
	_marks()
	_rails()
	_in("near")
	placed = h.finish(map, NAME, last, G.DOOR, BACK, -240.0, {"tint": Parts.CONC * 0.9, "b": Vector4(98.0, 124.0, 0.9, 0.6), "wear": 0.8, "r": 1.6, "takes": true})
	h.well(map, G.LOW, G.FILL, {"walls": [[-400.0, 662.0], [2038.0, 2382.0], [2698.0, 3300.0]], "lamps": [[236.0, 70.0], [2214.0, 54.0], [2846.0, 80.0]], "drains": [452.0]})
	_lights()

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 1.0, seed_: int = 37) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(92.0, 124.0, 0.85, 0.7), "wear": 0.6, "r": 1.2, "seed": seed_, "takes": true}

# ── 갱의 입 ───────────────────────────────────────────────

func _spikes() -> void:
	_in("near")
	var all: Array = map["spikes"]
	h.spike_bed(all[0], 670.0, 2030.0, gy, BACK - 4.0, EDGE, [866.0, 1070.0, 1230.0, 1486.0, 1660.0, 1872.0], [[SHAFTS[0][1], SHAFTS[1][0], FIN]])
	h.spike_bed(all[1], 2390.0, 2690.0, gy, BACK - 4.0, EDGE, [2512.0, 2620.0])

# ── 갱 ────────────────────────────────────────────────────

func _shafts() -> void:
	_in("far")
	h.storeys([690.0, 852.0, 1090.0, 1296.0], -760.0, 300.0, [[2, -2, 0.42], [0, 0, 0.12], [2, 4, 0.10]], {"group": G.HALL, "seed": 52, "base": 548.0, "post": 17.0})
	h.storeys([1354.0, 1512.0, 1742.0, 1880.0, 2046.0], -1340.0, 340.0, [[1, -3, 0.7], [2, -2, 0.8], [3, -1, 0.5], [3, -4, 0.8], [1, 0, 0.10], [2, 4, 0.18]], {"group": G.HALL, "seed": 44, "base": 600.0})
	h.storeys([2374.0, 2560.0, 2724.0], -2300.0, 360.0, [[0, -3, 1.0], [1, -1, 0.9], [0, 1, 0.5], [1, 4, 0.5]], {"group": G.HALL, "seed": 47, "base": 640.0})

# ── 벽 ────────────────────────────────────────────────────

func _walls() -> void:
	_in("mid")
	k.solid(Vector3(-400.0, TOP, -1110.0), Vector3(690.0, DOWN, BACK), Kit.M.CONCRETE, _conc(1.0, 31), {"sides": "r"})
	k.solid(Vector3(1296.0, TOP, -1730.0), Vector3(1354.0, DOWN, FIN), Kit.M.CONCRETE, _conc(0.95, 33), {"sides": "lr"})
	k.solid(Vector3(2046.0, TOP, -2710.0), Vector3(2374.0, DOWN, PIER), Kit.M.CONCRETE, _conc(1.0, 35), {"sides": "lr"})
	k.solid(Vector3(2724.0, TOP, -2710.0), Vector3(3300.0, DOWN, BACK), Kit.M.CONCRETE, _conc(1.0, 39), {"sides": "l"})

func _marks() -> void:
	_in("mid")
	h.level_mark("3", Vector3(470.0, 262.0, BACK), 76.0, 118.0, 0.86, {"group": G.MARK, "up": -300.0, "floor_": 1.2})
	h.level_mark("4", Vector3(2204.0, 254.0, PIER), 70.0, 84.0, 0.80, {"group": G.MARK4, "up": -300.0, "floor_": 1.1})
	h.level_mark("5", Vector3(2770.0, 262.0, BACK), 66.0, 100.0, 0.76, {"group": G.MARK5, "up": -300.0, "wide": 24.0, "floor_": 1.2})

# ── 환승 궤도 ─────────────────────────────────────────────

func _rails() -> void:
	_in("near")
	var y: Array = (map["moving_platforms"] as Array).map(func(m: Dictionary) -> float: return (m["from"] as Vector2).y)
	h.transfer(-400.0, 2820.0, 84.0, BEAM_Z, [[846.0, y[0]], [1060.0, y[0]], [1572.0, y[1]], [1746.0, y[1]], [2486.0, y[2]], [2632.0, y[2]]], [[214.0, BACK], [650.0, BACK], [1325.0, FIN], [2084.0, PIER], [2336.0, PIER], [2744.0, BACK]])
	# 레일의 양 끝. 턱 위에 오는 끝은 받침대가, 벽 앞에 오는 끝은 벽에서 내민 팔이, 갱 위에 뜬 끝은 큰 보에서 내려온 쇠가 잡는다
	for i in 3:
		var m: Dictionary = (map["moving_platforms"] as Array)[i]
		var half: float = float(m["w"]) * 0.5 + 11.5
		for e in [[(m["from"] as Vector2).x - half, -1.0], [(m["to"] as Vector2).x + half, 1.0]]:
			var at := Vector3(float(e[0]), float(y[i]) + 4.6, -22.0)
			var wall: float = FIN if absf(at.x - 1325.0) < 40.0 else PIER
			if at.x < 660.0 or at.x > 2700.0:
				p.stand(at, gy)
			elif wall == PIER and (at.x < 2040.0 or at.x > 2380.0):
				h.hanger_rod(at.x, 84.0 + 30.0, at.y, BEAM_Z)
			else:
				p.bolted(Vector3(at.x, at.y, wall), Vector2(12.0, 15.0), 2.0, Hoist.IRON, Vector2(9.0, 12.0))
				p.chunk(Vector3(at.x - 4.0, at.y - 5.0, wall + 2.0), Vector3(at.x + 4.0, at.y + 5.0, -28.0), Hoist.IRON, 0.45)
	for e in h.decks(map):      # 저격수가 선 턱. 4번 벽에서 나온 두 팔이 받친다
		var at: Vector3 = e
		h.arm_deck(at.x, at.y, at.z, [at.x + 26.0, at.y - 26.0], PIER)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	# 갱의 꼭대기에서 드는 빛. 위가 밝고 아래로 갈수록 잠긴다. 깊은 갱일수록 옆벽을 따라 멀리까지 든다
	for e in [[990.0, -560.0, 200.0, 180.0, 3.4], [1700.0, -760.0, 260.0, 420.0, 2.6], [2550.0, -1300.0, 120.0, 860.0, 3.2]]:
		k.rect_light(Vector3(float(e[0]), -900.0, float(e[1])), Vector3(float(e[2]), 0.0, 0.0), Vector3(0.0, 0.0, float(e[3])), Vector3(0.0, 1.0, 0.0), Hoist.FLOOD, float(e[4]), 50.0, 86.0, G.SKY)
	h.fill(-200.0, wide + 300.0, 40.0, 0.22, {"group": G.FILL, "col": Color(1.0, 0.99, 0.97)})
