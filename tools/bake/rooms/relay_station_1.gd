extends RefCounted

# 통신 중계소의 둘째 방(4막). 경비대가 불을 꺼 둔 송신기실이다.
# 앞 방의 접시들이 받은 전파가 도파관 넷을 타고 왼쪽 벽을 뚫고 들어와 천장 밑으로 올라간다. 송신기를 지날 때마다 맨 아랫줄 하나가 내려가 물리고,
# 송신기에서 나온 줄은 뒤에 있는 한 줄로 모인다. 그래서 오른쪽으로 갈수록 가는 줄은 줄고 굵은 줄 하나가 자란다. 굵은 줄은 뒷벽을 뚫고 나가 다음 방의 마당에서 이어진다.
# 발판은 송신기 넷과 접속함 넷과 문 옆의 배전함이다. 방해 장치가 서는 세 자리의 뒤에는 앞판을 떼어 낸 함이 있고, 거기서 끌어낸 선이 바닥을 타고 장치의 발밑으로 간다.
#
# 게임이 이 방을 어둡게 그리고 손전등과 등불이 닿은 자리만 드러낸다. 그래서 여기서는 불을 다 켠 방처럼 고르게 굽는다. 들키면 10초 동안 구운 밝기 그대로 보인다.
# 이 방에서 가장 밝아야 하는 것은 장치가 부서지는 순간과 VEIL 의 줄과 드러나는 경비다. 뒷벽은 조용히 두고,
# 숨은 경비가 서는 자리(x 850~1130, 2990~3240)의 뒤에는 사람으로 착각할 것을 두지 않는다. 틈(1750~1870)의 뒤는 벽을 더 물려서 어둡게 둔다.
#     python tools/bake/bake.py shoot relay_station_1 --res 0.5 --spp 0.25
#     python tools/bake/bake.py view relay_station_1 <그림.jpg> --cam "457,461;1000,461;1600,461;2200,461;2943,461"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Unlit: GDScript = preload("res://tools/bake/parts/Unlit.gd")
const Racks: GDScript = preload("res://tools/bake/parts/Comms.gd")
const Mast: GDScript = preload("res://tools/bake/parts/Mast.gd")

const ROOM: String = "relay_station_1"
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const THICK: float = 44.0           # 바닥판의 두께
const UP: float = -92.0             # 벽이 끝나는 높이. 가장 높이 뛰어도 그 위는 보이지 않는다
const BACK: float = -300.0          # 뒷벽의 앞면
const DEEP: float = -430.0          # 틈 뒤에서 물러난 벽
const REAR: float = -112.0          # 송신기의 뒤 몸통의 앞면. 발판의 뒤 끝이다
const LEFT: float = 36.0            # 왼쪽 벽의 안쪽 면. 바깥 면이 앞 방의 오른쪽 끝이다
const WAY_IN := Vector2(-130.0, -62.0)      # 요원이 들어온 문이 난 깊이
const EXIT: float = 3231.0          # 나가는 문이 난 벽의 왼쪽 끝
const FRONT: float = -16.0          # 그 벽의 앞면. 문을 그리는 부품이 이 깊이에 맞춰져 있다
const RUN: float = -196.0           # 도파관 넷의 깊이. 앞 방과 같다
const LEVELS: Array[float] = [566.0, 552.0, 538.0, 524.0]      # 넷이 왼쪽 벽을 뚫고 들어오는 높이. 앞 방과 같다
const FEED: Array[float] = [270.0, 256.0, 242.0, 228.0]        # 넷이 천장 밑을 지나는 높이
const OUT: float = -236.0           # 모이는 줄의 앞면
const LAST := Vector2(2906.0, 552.0)      # 모인 줄이 뒷벽으로 들어가는 자리. 다음 방에서 같은 높이로 나온다

# 송신기 [발판의 차례, 뒤 몸통의 왼쪽, 오른쪽, 꼭대기, 앞 함의 왼쪽, 오른쪽, 앞면의 z, 들어오는 줄의 x, 나가는 줄의 x]
const SETS: Array = [
	[1, 520.0, 760.0, 322.0, 518.0, 762.0, -12.0, 562.0, 716.0],
	[4, 1482.0, 1740.0, 314.0, 1500.0, 1742.0, -12.0, 1626.0, 1704.0],
	[5, 1880.0, 2280.0, 304.0, 1878.0, 2206.0, -12.0, 1926.0, 2232.0],
	[7, 2488.0, 2664.0, 300.0, 2492.0, 2658.0, -58.0, 2524.0, 2636.0],
]
const SWELL: Array = [[6.5, 288.0], [9.5, 285.0], [12.5, 282.0], [16.0, 278.5]]      # 송신기를 지날 때마다 굵어지는 줄 [반 높이, 가운데 높이]

# 빛 묶음(비트)
enum G { LAMP = 1, SKY = 2, FILL = 4, DOOR = 8, LOW = 16 }

var k: RefCounted = null
var p: RefCounted = null
var h: RefCounted = null
var m: RefCounted = null
var map: Dictionary = MapData.room("route_relay_station", 1)
var wide: float = (map["world_size"] as Vector2).x
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": [457.0, wide - 457.0, 190.0, 503.0, 1.4], "lights": 0xFFFF, "fog_lights": G.SKY,
		"fog": 0.00004, "fog_g": 0.2, "amb": Vector4(0.058, 0.060, 0.063, 0.10),
		"fog_tint": Vector4(1.0, 1.0, 1.0, 0.0), "fog_room": Vector4(200.0, 900.0, 0.3, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.2, "spp": 80, "together": 0.0045},
		"mid": {"scale": 1.4, "spp": 80, "together": 0.0035},
		"near": {"scale": 1.84, "spp": 80},
		"low": {"scale": 0.7, "spp": 60},
	}

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + THICK, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	h = Unlit.new(kit)
	m = Mast.new(kit)
	D = m.decks(map)
	_in("near")
	floor_ = p.ground(map, DEEP - 4.0, EDGE, {"drain": false, "thick": THICK, "top": {"tint": Color(0.236, 0.236, 0.232), "b": Vector4(248.0, 0.34, 0.0, 0.0), "wear": 0.6, "seed": 27, "takes": true}, "face": {"tint": Color(0.116, 0.116, 0.114)}})
	_walls()
	var from: int = k._p.size()
	_guides()
	for e in SETS:
		_machine(e)
	_boxes()
	_jammed()
	_fresh(from)
	_things()
	_crates()
	_exit()
	_wear()
	_lights()
	_below()

func _in(zone: String) -> void:
	k.zone = zone
	k.sprite = ""
	k.kind = Kit.SOLID

# 콘크리트의 얼룩은 다른 방보다 옅게 둔다. 뒷벽이 조용해야 드러나는 경비가 먼저 보인다
func _bare(tint: float, seed_: int = 41, cell: Vector2 = Vector2(236.0, 150.0)) -> Dictionary:
	return m.conc(tint, {"b": Vector4(cell.x, cell.y, 0.42, 0.34), "wear": 0.4, "r": 1.2, "seed": seed_, "takes": true})

# 비를 맞지 않는 실내의 쇠라 녹과 흘러내린 자국을 지운다. 밟는 모서리의 바랜 흰 칠은 그대로 둔다
func _fresh(from: int) -> void:
	for i in range(from, k._p.size()):
		var e: Dictionary = k._p[i]
		if int(e["m"]) == Kit.M.PAINT and (e["tint"] as Color).g < 0.45:
			e["wear"] = minf(float(e["wear"]), 0.14)
			e["b"] = Vector4.ZERO

# ── 벽 ─────────────────────────────────────────────────────

func _walls() -> void:
	_in("mid")
	_back(20.0, 1746.0, 0.94, 0.44)
	_back(1874.0, LAST.x, 0.94, 0.44)
	_back(LAST.x, 3260.0, 0.58, 0.40, 49)      # 숨은 경비 셋의 뒤. 이 방에서 가장 어두운 벽이다
	# 천장을 받치는 콘크리트 보. 바닥에서는 화면 위로 벗어나 있고 송신기 위에 올라서면 보인다
	k.solid(Vector3(20.0, 138.0, BACK), Vector3(EXIT + 20.0, 170.0, BACK + 34.0), Kit.M.CONCRETE, _bare(0.80, 43, Vector2(388.0, 0.0)), {"sides": "tb"})
	# 높은 데에 난 채광창. 밤이라 검다. 뛰어올랐을 때만 보인다
	k.card(BACK + 2.0)
	for e in [[214.0, 3], [838.0, 4], [1296.0, 2], [1944.0, 4], [2726.0, 3]]:
		for i in int(e[1]):
			var x: float = float(e[0]) + 62.0 * float(i)
			k.block(Vector3(x - 3.0, 39.0, BACK - 1.0), Vector3(x + 57.0, 101.0, BACK + 2.0), Kit.M.PAINT, m.paint(Mast.BOLD, 0.5))
			for j in 2:
				k.block(Vector3(x + 28.0 * float(j), 42.0, BACK), Vector3(x + 26.0 + 28.0 * float(j), 98.0, BACK + 2.6), Kit.M.PLAIN, {"tint": Color(0.016, 0.017, 0.018), "r": 0.2, "takes": false})
	k.uncard()
	# 틈의 뒤에서 물러난 벽
	_in("far")
	k.mass(Vector3(1680.0, UP, DEEP - 20.0), Vector3(1940.0, GROUND + 2.0, DEEP), {"sides": "lr", "hollow": true})
	k.block(Vector3(1680.0, UP, DEEP - 20.0), Vector3(1940.0, 154.0, DEEP), Kit.M.CONCRETE, _bare(0.13, 47).merged({"r": 0.0}, true))
	k.block(Vector3(1680.0, 154.0, DEEP - 20.0), Vector3(1940.0, GROUND + 2.0, DEEP), Kit.M.CONCRETE, _bare(0.50, 47).merged({"r": 0.0}, true))
	k.close()
	# 왼쪽 벽. 바깥 면이 앞 방의 오른쪽 끝이고, 요원이 들어온 문의 안쪽 면이 여기에 있다. 도파관 넷은 그 뒤에서 쇠판을 뚫고 들어온다
	_in("mid")
	var mid: float = (WAY_IN.x + WAY_IN.y) * 0.5
	k.mass(Vector3(-460.0, UP, BACK - 40.0), Vector3(LEFT, GROUND + 2.0, FRONT), {"sides": "r", "tol": 4.0})
	k.block(Vector3(-460.0, UP, BACK - 40.0), Vector3(LEFT, GROUND + 2.0, FRONT - 3.0), Kit.M.CONCRETE, _bare(0.90, 44))
	k.block(Vector3(-460.0, UP, FRONT - 8.0), Vector3(LEFT - 0.4, GROUND + 2.0, FRONT), Kit.M.CONCRETE, _bare(0.40, 45))      # 벽을 자른 면
	k.block(Vector3(LEFT - 2.0, GROUND - 162.0, WAY_IN.x - 5.0), Vector3(LEFT + 1.0, GROUND, WAY_IN.y + 5.0), Kit.M.PAINT, m.paint(Mast.BOLD, 0.5))
	k.block(Vector3(LEFT - 2.0, GROUND - 151.0, WAY_IN.x), Vector3(LEFT + 1.4, GROUND, WAY_IN.y), Kit.M.PAINT, m.paint(Mast.CASE * 1.1, 0.5, {"takes": true}))
	k.block(Vector3(LEFT, GROUND - 150.0, mid - 0.8), Vector3(LEFT + 1.6, GROUND, mid + 0.8), Kit.M.PLAIN, {"tint": Parts.BLACK, "takes": false})
	for s in [-1.0, 1.0]:      # 두 문짝을 미는 막대
		k.block(Vector3(LEFT + 1.0, GROUND - 40.0, mid + 17.0 * float(s) - 11.0), Vector3(LEFT + 2.4, GROUND - 35.0, mid + 17.0 * float(s) + 11.0), Kit.M.PAINT, m.paint(Mast.ZINC * 1.3, 0.4))
	k.block(Vector3(LEFT - 2.0, 508.0, RUN - 27.0), Vector3(LEFT + 2.6, 582.0, RUN + 27.0), Kit.M.PAINT, m.paint(Mast.BOLD, 0.5))
	k.close()

# 뒷벽 한 토막. 거푸집의 이음매(y 300) 위는 어두운 칠을 했다. 불이 꺼지면 게임이 밝은 것끼리의 차이를 지우므로,
# 그 앞을 지나는 도파관이 줄로 읽히려면 뒤가 어두워야 한다. 보(y 154)의 위는 천장의 빛에 가까워 가장 밝아지므로 칠을 더 어둡게 한다
func _back(x0: float, x1: float, low: float, high: float, seed_: int = 41) -> void:
	k.mass(Vector3(x0, UP, BACK - 140.0), Vector3(x1, GROUND + 2.0, BACK), {"sides": "lr", "hollow": true})
	k.block(Vector3(x0, UP, BACK - 140.0), Vector3(x1, 154.0, BACK), Kit.M.CONCRETE, _bare(high * 0.25, seed_))
	k.block(Vector3(x0, 154.0, BACK - 140.0), Vector3(x1, 300.0, BACK), Kit.M.CONCRETE, _bare(high, seed_))
	k.block(Vector3(x0, 300.0, BACK - 140.0), Vector3(x1, GROUND + 2.0, BACK), Kit.M.CONCRETE, _bare(low, seed_))
	k.close()

# ── 도파관 ──────────────────────────────────────────────────

func _guides() -> void:
	_in("mid")
	k.card(RUN + 8.0)
	for i in 4:
		var up: float = 126.0 - 14.0 * float(i)
		var to: float = float(SETS[i][7])
		var top: float = float(SETS[i][3])
		# 나란한 줄이 모서리에서도 같은 간격으로 가도록, 바깥을 도는 줄일수록 모서리를 더 깎는다
		m.bent([Vector3(LEFT - 6.0, LEVELS[i], RUN), Vector3(up, LEVELS[i], RUN), Vector3(up, FEED[i], RUN), Vector3(to, FEED[i], RUN), Vector3(to, top + 2.0, RUN)], 8.0, 4.6, {"cut": [34.6 - 8.2 * float(i), 10.0 + 8.2 * float(i), 14.0], "tint": Mast.GUIDE * 1.75})
		k.block(Vector3(to - 13.0, top - 7.0, RUN - 14.0), Vector3(to + 13.0, top + 1.0, RUN + 11.0), Kit.M.PAINT, m.paint(Mast.BOLD, 0.5))      # 송신기의 꼭대기에 물린 목
	k.uncard()
	# 벽을 타고 오르는 토막의 옆면. 도파관은 앞면만 한 장에 담기므로, 비켜서서 보면 두께가 사라져 납작한 판처럼 보인다
	for i in 4:
		var x: float = 126.0 - 14.0 * float(i)
		k.solid(Vector3(x + 4.2, FEED[i] + 10.0 + 8.2 * float(i), RUN - 7.6), Vector3(x + 4.9, LEVELS[i] - 34.6 + 8.2 * float(i), RUN + 7.6), Kit.M.PAINT, m.paint(Mast.GUIDE * 1.75, 0.14, {"b": Vector4.ZERO, "r": 0.0}), {"sides": "r"})
	# 벽에서 뻗은 받침. 사이를 고르지 않게 둔다
	for x in [230.0, 388.0, 478.0, 806.0, 1002.0, 1216.0, 1420.0, 1904.0, 2344.0, 2452.0]:
		var low: float = -1.0
		k.card(RUN + 9.0)
		for i in 4:
			if float(x) < float(SETS[i][7]) - 14.0:
				low = maxf(low, FEED[i])
				k.block(Vector3(float(x) - 2.6, FEED[i] + 4.6, RUN + 2.0), Vector3(float(x) + 2.6, FEED[i] + 8.0, RUN + 9.4), Kit.M.PAINT, m.paint(Mast.BOLD, 0.4))
		k.uncard()
		k.solid(Vector3(float(x) - 4.0, 216.0, BACK), Vector3(float(x) + 4.0, 306.0, BACK + 7.0), Kit.M.PAINT, m.paint(Mast.BOLD, 0.4), {"sides": ""})
	k.card(RUN + 10.0)
	for y in [336.0, 462.0]:      # 벽을 타고 오르는 넷을 묶은 띠
		k.block(Vector3(74.0, float(y) - 2.2, RUN), Vector3(136.0, float(y) + 2.2, RUN + 10.6), Kit.M.PAINT, m.paint(Mast.BOLD, 0.4))
	k.uncard()
	# 송신기에서 나와 뒤에서 모이는 줄
	k.card(OUT)
	var gray: Color = Mast.GUIDE * 1.50
	for i in 4:
		var x: float = float(SETS[i][8])
		var thick: float = float(SWELL[i][0])
		var y: float = float(SWELL[i][1])
		var w: float = [9.0, 11.0, 14.0, 17.0][i]
		var z: float = OUT - w
		var o: Dictionary = {"tint": gray, "step": 176.0}
		if i == 0:
			m.bent([Vector3(x, float(SETS[i][3]) + 2.0, z), Vector3(x, y, z), Vector3(float(SETS[1][8]), y, z)], w, thick, o.merged({"cut": 15.0}))
		else:
			# 두 줄이 만나는 통. 송신기의 꼭대기에서 올라온 짧은 줄이 밑으로 들어온다
			k.bar(Kit.S.BOX, Vector3(x, float(SETS[i][3]) + 2.0, z), Vector3(x, y, z), 8.0, w, Kit.M.PAINT, m.paint(gray, 0.3))
			k.block(Vector3(x - 23.0, y - thick - 4.0, OUT - 2.0 * w - 2.0), Vector3(x + 23.0, y + thick + 4.0, OUT + 1.0), Kit.M.PAINT, m.paint(gray * 0.72, 0.4, {"r": 0.9, "takes": true}))
			for s in [-1.0, 1.0]:
				k.block(Vector3(x + 23.0 * float(s) - 1.8, y - thick - 7.0, OUT - 2.0 * w), Vector3(x + 23.0 * float(s) + 1.8, y + thick + 7.0, OUT + 1.8), Kit.M.PAINT, m.paint(gray * 0.5, 0.4))
			if i < 3:
				m.bent([Vector3(x + 20.0, y, z), Vector3(float(SETS[i + 1][8]) - 18.0, y, z)], w, thick, o)
			else:
				m.bent([Vector3(x + 20.0, y, z), Vector3(LAST.x, y, z), Vector3(LAST.x, LAST.y - 20.0, z)], w, thick, o.merged({"cut": 40.0}))
	k.uncard()
	k.solid(Vector3(LAST.x - 16.3, float(SWELL[3][1]) + 40.0, OUT - 33.6), Vector3(LAST.x - 15.6, LAST.y - 26.0, OUT - 0.4), Kit.M.PAINT, m.paint(gray, 0.14, {"b": Vector4.ZERO, "r": 0.0}), {"sides": "l"})      # 내려오는 토막의 왼쪽 옆면
	k.card(OUT)
	# 뒷벽으로 꺾여 들어가는 마디와 벽의 쇠판
	k.block(Vector3(LAST.x - 23.0, LAST.y - 24.0, BACK), Vector3(LAST.x + 23.0, LAST.y + 22.0, OUT + 1.0), Kit.M.PAINT, m.paint(gray * 0.72, 0.4, {"r": 0.9, "takes": true}))
	k.uncard()
	k.solid(Vector3(LAST.x - 40.0, LAST.y - 38.0, BACK), Vector3(LAST.x + 40.0, LAST.y + 36.0, BACK + 3.0), Kit.M.PAINT, m.paint(Mast.BOLD, 0.5), {"sides": ""})
	k.card(OUT + 2.0)
	for y in [386.0, 474.0]:
		k.block(Vector3(LAST.x - 25.0, float(y) - 2.0, OUT - 34.0), Vector3(LAST.x + 25.0, float(y) + 2.0, OUT + 2.0), Kit.M.PAINT, m.paint(Mast.BOLD, 0.4))
	k.uncard()

# ── 송신기 ──────────────────────────────────────────────────

# 앞의 낮은 함 위가 요원이 밟는 점검 통로이고, 그 뒤로 창과 계기가 달린 몸통이 솟아 있다.
func _machine(e: Array) -> void:
	var n: int = SETS.find(e)
	var d: Vector3 = D[int(e[0])]
	var a: float = float(e[1])
	var b: float = float(e[2])
	var top: float = float(e[3])
	var tone: float = [1.0, 0.94, 1.04, 0.98][n]
	# 창 [네모, 속의 종류, 반지름, 반 길이, 감은 간격, 굵기]
	var wins: Array = [
		[[Rect2(618.0, 346.0, 120.0, 56.0), 0, 18.0, 46.0, 8.6, 2.2]],
		[[Rect2(1500.0, 340.0, 96.0, 60.0), 0, 20.0, 34.0, 9.4, 2.4], [Rect2(1668.0, 340.0, 56.0, 60.0), 2, 13.0, 25.0, 0.0, 0.0]],
		[[Rect2(1898.0, 330.0, 60.0, 72.0), 2, 15.0, 30.0, 0.0, 0.0], [Rect2(1998.0, 324.0, 150.0, 78.0), 0, 27.0, 58.0, 10.8, 3.0], [Rect2(2212.0, 330.0, 52.0, 72.0), 1, 16.0, 24.0, 7.6, 2.2]],
		[[Rect2(2546.0, 322.0, 100.0, 80.0), 0, 30.0, 35.0, 11.6, 3.2]],
	][n]
	_in("near")
	k.mass(Vector3(a, top, BACK), Vector3(b, GROUND, REAR), {"sides": "lrt", "hollow": true, "tol": 4.0})
	for x in [a, b - 6.0]:
		k.block(Vector3(float(x), top, BACK), Vector3(float(x) + 6.0, GROUND, REAR - 6.0), Kit.M.PAINT, m.paint(Mast.CASE * 0.86 * tone, 0.44, {"r": 0.0, "takes": true}))
	k.block(Vector3(a, top, BACK), Vector3(b, top + 6.0, REAR - 1.0), Kit.M.PAINT, m.paint(Mast.BOLD * 0.7, 0.4, {"b": Vector4(0.2, 0.0, 0.0, 0.8)}))      # 밟을 수 없는 윗면이라 때에 절어 검다
	m.faced(a, b, top, GROUND, REAR, wins.map(func(w: Array) -> Rect2: return w[0]), Mast.CASE * tone, 5 + n)
	k.block(Vector3(a - 0.6, top - 0.4, REAR - 8.0), Vector3(b + 0.6, top + 4.6, REAR + 1.6), Kit.M.PAINT, m.paint(Mast.BOLD, 0.5))
	match n:
		0:
			m.meters(540.0, 344.0, REAR, [-34.0, 12.0, -8.0], [[548.0, 368.0], [566.0, 368.0], [584.0, 368.0]], [[602.0, 350.0]])
		1:
			m.meters(1606.0, 340.0, REAR, [-20.0, 30.0, -42.0], [[1614.0, 364.0], [1632.0, 364.0], [1650.0, 364.0]], [[1614.0, 380.0]])
		2:
			m.meters(1966.0, 332.0, REAR, [-26.0], [[1974.0, 356.0], [1974.0, 370.0]], [[1974.0, 384.0]])
			m.meters(2156.0, 328.0, REAR, [18.0, -30.0, 6.0], [[2166.0, 352.0], [2182.0, 352.0], [2198.0, 352.0]], [[2166.0, 366.0]])
		3:
			for i in 3:
				m.meters(2500.0, 324.0 + 22.0 * float(i), REAR, [[-14.0, 26.0, -38.0][i]], [[2528.0, 331.0 + 22.0 * float(i)]], [[2508.0, 394.0]] if i == 2 else [])
	k.close()
	for w in wins:
		if int(w[1]) != 2:
			m.tank(w[0], REAR, int(w[1]), float(w[2]), float(w[3]), float(w[4]), float(w[5]))
		else:
			m.tank(w[0], REAR, 2, float(w[2]), float(w[3]))
	_top(d, REAR)
	# 앞의 낮은 함. 위에는 손이 닿는 점검구가, 아래에는 사람 키의 문이 있다
	var x0: float = float(e[4])
	var x1: float = float(e[5])
	var z: float = float(e[6])
	k.solid(Vector3(x0, d.z + 24.0, REAR + 1.0), Vector3(x1, GROUND, z - 5.0), Kit.M.PAINT, m.paint(Mast.BOLD * 0.7, 0.4), {"sides": "lr"})
	var low: Array = [
		[[518.0, 602.0, 2, [1]], [605.0, 676.0, 1, []], [679.0, 762.0, 2, [0]]],
		[[1500.0, 1566.0, 1, []], [1569.0, 1662.0, 2, [0]], [1665.0, 1742.0, 2, []]],
		[[1878.0, 1962.0, 2, []], [1965.0, 2032.0, 1, [0]], [2035.0, 2130.0, 2, [1]], [2133.0, 2206.0, 1, []]],
		[[2492.0, 2570.0, 2, [0]], [2573.0, 2658.0, 2, []]],
	][n]
	var high: Array = [
		[[518.0, 634.0, 1, [0], 5], [637.0, 762.0, 2, [0]]],
		[[1500.0, 1596.0, 1, []], [1599.0, 1742.0, 1, [0], 6]],
		[[1878.0, 1996.0, 1, [0]], [1999.0, 2098.0, 1, [0], 4], [2101.0, 2206.0, 1, []]],
		[[2492.0, 2658.0, 2, [0, 1]]],
	][n]
	for q in low:
		m.cabinet(float(q[0]), float(q[1]), 524.0, GROUND, z - 5.0, z, {"doors": q[2], "skip": q[3], "tint": Mast.CASE * tone * 0.76})
	for q in high:
		var of: int = m.cabinet(float(q[0]), float(q[1]), d.z + 27.0, 521.0, z - 5.0, z, {"doors": q[2], "skip": q[3], "base": 0.0, "tint": Mast.CASE * tone * 0.90})
		if q.size() > 4:      # 운전판. 계기 한 줄과 손잡이 한 줄이 있다. 사람의 머리보다 높은 데라 앞에 선 사람과 겹치지 않는다
			var many: int = int(q[4])
			var from: float = float(q[0]) + 9.0
			k.reopen(of)
			m.meters(from, d.z + 34.0, z, range(many).map(func(i: int) -> float: return 38.0 * sin(float(i) * 2.3 + from)),
				range(many - 1).map(func(i: int) -> Array: return [from + 9.0 + 19.0 * float(i), d.z + 60.0]), [[from + 18.0 * float(many) + 3.0, d.z + 41.0]])
			for i in 3:
				k.block(Vector3(from + 2.0 + 27.0 * float(i), d.z + 72.0, z - 1.0), Vector3(from + 21.0 + 27.0 * float(i), d.z + 78.0, z + 1.0), Kit.M.PLAIN, {"tint": Mast.BOLD * 0.5, "r": 0.4, "takes": false})
			k.close()
	# 발판의 끝이 함보다 더 나간 데는 납작한 쇠기둥이 든다. 두꺼우면 화면의 끝에서 옆면만큼 어긋나 보인다
	k.card(0.0)
	for x in [[], [], [2286.0], [2486.0, 2664.0]][n]:
		k.block(Vector3(float(x) - 3.0, d.z + 22.0, -3.0), Vector3(float(x) + 3.0, GROUND - 1.0, 0.0), Kit.M.PAINT, m.paint(Mast.BOLD * 1.2, 0.5))
		k.block(Vector3(float(x) - 5.6, GROUND - 3.0, -6.0), Vector3(float(x) + 5.6, GROUND, 1.2), Kit.M.PAINT, m.paint(Mast.BOLD, 0.5))
	k.uncard()

# 두께 24 의 발판. 접은 철판으로 두른 틀에 눈물 무늬 철판을 얹었다
func _top(d: Vector3, z0: float) -> void:
	k.mass(Vector3(d.x, d.z, z0), Vector3(d.y, d.z + 24.0, 6.4), {"sides": "tblr", "tol": 4.0})
	k.block(Vector3(d.x + 0.8, d.z + 1.0, z0), Vector3(d.y - 0.8, d.z + 23.0, 3.8), Kit.M.PAINT, m.paint(Mast.BOLD * 1.15, 0.5, {"r": 0.3, "takes": true}))
	k.block(Vector3(d.x, d.z, z0), Vector3(d.y, d.z + 2.6, 4.4), Kit.M.STEEL, {"tint": Mast.CASE * 1.55, "b": Vector4(-0.7, 0.0, 0.0, 0.0), "r": 0.2, "takes": true})
	k.block(Vector3(d.x, d.z + 20.4, z0), Vector3(d.y, d.z + 24.0, 6.4), Kit.M.PAINT, m.paint(Mast.BOLD * 1.7, 0.5, {"r": 0.4}))
	var rng: RandomNumberGenerator = m.dice(d)
	var x: float = d.x + rng.randf_range(16.0, 30.0)
	while x < d.y - 8.0:
		k.put(Kit.S.BALL, Vector3(x, d.z + 13.0, 3.8), Vector3(1.6, 1.6, 1.3), Kit.M.PAINT, m.paint(Mast.ZINC * 1.2, 0.4))
		x += rng.randf_range(34.0, 62.0)
	m.lip(d.x, d.y, d.z, 3.6, 6.4)
	k.close()

# ── 접속함과 배전함 ───────────────────────────────────────────

func _boxes() -> void:
	_in("near")
	# 들어온 줄을 처음 재는 함
	var a: Vector3 = D[0]
	_top(a, -84.0)
	m.cabinet(a.x + 6.0, a.y - 6.0, a.z + 24.0, GROUND, -82.0, -12.0, {"doors": 3, "skip": [1]})
	# 첫 장치 뒤의 콘크리트 단. 숨은 경비가 서는 자리라 아무것도 달지 않는다
	m.plinth(D[2].x, D[2].y, D[2].z, GROUND, -84.0, {"thick": 24.0, "tint": 0.66})
	var c: Vector3 = D[3]
	_top(c, -84.0)
	m.cabinet(c.x + 6.0, c.y - 6.0, c.z + 24.0, GROUND, -82.0, -12.0, {"doors": 2, "skip": [0]})
	# 전선이 드나드는 콘크리트 단. 앞에 납작한 덮개가 있다
	var e: Vector3 = D[6]
	m.plinth(e.x, e.y, e.z, GROUND, -84.0, {"thick": 24.0, "tint": 0.72})
	k.card(-10.0)
	k.block(Vector3(e.x + 34.0, e.z + 34.0, -12.0), Vector3(e.y - 22.0, GROUND - 12.0, -9.4), Kit.M.PAINT, m.paint(Mast.BOLD, 0.5))
	k.block(Vector3(e.x + 36.0, e.z + 36.0, -12.0), Vector3(e.y - 24.0, GROUND - 14.0, -8.4), Kit.M.PAINT, m.paint(Mast.CASE * 0.9, 0.5, {"takes": true}))
	k.uncard()
	# 문 옆에 선 배전함. 이 언저리는 방에서 가장 조용해야 하므로 문짝의 줄만 있다
	var f: Vector3 = D[8]
	_top(f, -96.0)
	m.cabinet(f.x + 5.0, EXIT, f.z + 24.0, GROUND, -94.0, -12.0, {"doors": 1, "tint": Mast.CASE * 0.56})

# ── 방해 장치가 물린 자리 ───────────────────────────────────────

# 장치는 게임이 그린다. 그 뒤의 설비에서 끌어낸 굵은 선이 바닥에 붙어 장치의 발밑으로 들어간다.
func _jammed() -> void:
	_in("mid")
	m.tapped(782.0, 846.0, 470.0, 532.0, BACK, GROUND, [796.0, 806.0, 818.0])
	_lead([796.0, 806.0, 818.0], BACK + 11.0, 820.0)
	m.tapped(2946.0, 3000.0, 492.0, 546.0, BACK, GROUND, [2958.0, 2967.0, 2980.0])
	_lead([2958.0, 2967.0, 2980.0], BACK + 11.0, 2970.0)
	_in("far")
	var from: int = k._p.size()
	var w: RefCounted = Racks.new(k)
	w.racks([1758.0, 1782.0, 1806.0], 526.0, GROUND, "eo", DEEP + 48.0, DEEP + 6.0)
	_gray(from, 3.0)
	_lead([1776.0, 1788.0], DEEP + 42.0, 1780.0)

func _lead(xs: Array, z0: float, to: float) -> void:
	const STEPS: int = 12
	k.reopen(floor_)
	for i in xs.size():
		var last := Vector2(to + 5.0 * (float(i) - float(xs.size() - 1) * 0.5), -10.0 - 3.0 * float(i))
		var sway: float = [16.0, -12.0, 7.0][i]
		var a := Vector2(float(xs[i]), z0)
		for s in STEPS:
			var t: float = float(s + 1) / float(STEPS)
			var b := Vector2(lerpf(float(xs[i]), last.x, smoothstep(0.0, 1.0, t)) + sway * sin(PI * t), lerpf(z0, last.y, t))
			k.bar(Kit.S.CYL, Vector3(a.x, GROUND - 1.1, a.y), Vector3(b.x, GROUND - 1.1, b.y), 1.6, 1.6, Kit.M.RUBBER, {"tint": Color(0.028, 0.028, 0.028), "r": 0.3, "takes": false})
			a = b
	k.close()

# 다른 막의 부품은 저마다 색이 돈다. 잿빛의 막에 맞춰 색을 뺀다. gain 은 밝기에 곱하는 값이다
func _gray(from: int, gain: float = 1.0) -> void:
	for i in range(from, k._p.size()):
		var e: Dictionary = k._p[i]
		var c: Color = e["tint"]
		var y: float = (c.r * 0.30 + c.g * 0.59 + c.b * 0.11) * gain
		e["tint"] = Color(y, y, y).lerp(c * gain, 0.16)

# ── 벽과 바닥의 물건 ──────────────────────────────────────────

func _things() -> void:
	_in("mid")
	var from: int = k._p.size()
	h.notice(196.0, 262.0, 452.0, 500.0, BACK, [[202.0, 458.0, 14.0, 19.0], [222.0, 460.0, 20.0, 14.0], [246.0, 462.0, 11.0, 16.0], [208.0, 482.0, 13.0, 13.0]])
	h.vent(1322.0, 1444.0, 346.0, 404.0, BACK, Mast.CASE)
	h.vent(2716.0, 2822.0, 366.0, 420.0, BACK, Mast.CASE)
	# 송신기를 지켜보던 자리. 화면은 꺼져 있다
	h.desk(1158.0, 1290.0, GROUND, -226.0, [[1206.0, 17.0]], [[1172.0, 12.0, 14.0], [1246.0, 24.0, -9.0], [1262.0, 14.0, 6.0]])
	_in("near")
	h.toolbox(2706.0, GROUND, -96.0)
	_gray(from)
	_in("mid")
	k.letters("hall", Vector3(1226.0, 446.0, BACK), 36.0, Kit.F.WALL, Color(0.030, 0.030, 0.030), 0.72)
	k.card(BACK + 3.0)
	k.block(Vector3(2346.0, 424.0, BACK), Vector3(2446.0, 456.0, BACK + 3.0), Kit.M.PAINT, m.paint(Color(0.30, 0.30, 0.296), 0.4, {"takes": true}))
	k.letters("line", Vector3(2396.0, 440.0, BACK + 3.0), 17.0, Kit.F.WALL, Color(0.026, 0.026, 0.026), 0.9)
	k.uncard()
	# 접속함으로 내려오는 전선관
	var was: int = k._p.size()
	for i in 2:
		var x: float = 2382.0 + 11.0 * float(i)
		m.run([Vector3(x, 210.0, BACK + 4.0), Vector3(x, 417.0, BACK + 4.0)], 2.0, {"tint": Mast.ZINC * 0.9})
	m.run([Vector3(262.0, 306.0, BACK + 4.0), Vector3(338.0, 306.0, BACK + 4.0), Vector3(338.0, 602.0, BACK + 4.0)], 2.0, {"tint": Mast.ZINC * 0.9, "bend": 8.0})
	m.settle(was)

# 뒤에 숨는 장비 상자. 넷이 모두 다르다
func _crates() -> void:
	_in("near")
	var kinds: Array[int] = [1, 0, 2, 3]
	var from: int = k._p.size()
	for i in (map["hurdles"] as Array).size():
		var e: Dictionary = map["hurdles"][i]
		h.crate(float(e["x"]), GROUND, float(e["w"]), float(e["h"]), kinds[i])
	_gray(from, 1.1)

# ── 나가는 문 ────────────────────────────────────────────────

func _exit() -> void:
	const HOLE := Vector2(3246.0, 3314.0)
	_in("near")
	var skin_: Dictionary = _bare(0.56, 44)
	k.mass(Vector3(EXIT, UP, BACK - 40.0), Vector3(wide + 460.0, GROUND + 2.0, FRONT), {"sides": "l", "hollow": true})
	for e in [[EXIT, UP, HOLE.x, GROUND + 2.0], [HOLE.y, UP, wide + 460.0, GROUND + 2.0], [HOLE.x, UP, HOLE.y, 438.0]]:
		k.block(Vector3(float(e[0]), float(e[1]), FRONT - 20.0), Vector3(float(e[2]), float(e[3]), FRONT), Kit.M.CONCRETE, skin_)
	k.block(Vector3(EXIT, UP, BACK - 40.0), Vector3(EXIT + 14.0, GROUND + 2.0, FRONT - 20.0), Kit.M.CONCRETE, _bare(0.34, 44))
	k.close()
	var rest: Dictionary = map.duplicate()
	rest.erase("hurdles")      # 상자는 위에서 지었다. 게임이 다시 그리지 않게 장치의 이름만 올린다
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(rest, ROOM)
	placed.append("hurdle")

# ── 때와 자국 ────────────────────────────────────────────────

func _wear() -> void:
	const GRIME := Color(0.040, 0.040, 0.039)
	_in("mid")
	for e in [[424.0, 316.0, 9.0, 60.0], [886.0, 306.0, 14.0, 88.0], [1424.0, 412.0, 8.0, 52.0], [2300.0, 306.0, 10.0, 70.0], [2738.0, 428.0, 7.0, 46.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + float(e[3]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, GRIME, 0.60, Vector4(4.0, 0.0, 0.0, 0.0))
	for e in [[700.0, 900.0], [1480.0, 500.0], [2620.0, 700.0]]:
		k.mark(Kit.K.DAMP, Vector3(float(e[0]), GROUND - 12.0, BACK), Vector2(float(e[1]), 34.0), Kit.F.WALL, GRIME, 0.30)
	_in("near")
	# 게임이 등 밑을 밝게 드러내고 뒤의 결은 가라앉히므로, 등 밑의 자국은 다른 방보다 진하게 둔다
	for e in [[2546.0, -30.0, 78.0, 15.0, 4.0], [2628.0, -38.0, 44.0, 12.0, -6.0], [820.0, -18.0, 52.0, 13.0, 3.0], [1782.0, -22.0, 50.0, 14.0, -4.0], [2968.0, -18.0, 48.0, 12.0, 5.0], [1668.0, -8.0, 90.0, 10.0, 0.0], [180.0, -60.0, 84.0, 26.0, 0.0]]:
		k.mark(Kit.K.SCUFF, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.030, 0.030, 0.029), 0.85, Vector4.ZERO, float(e[4]))
	k.mark(Kit.K.CRACK, Vector3(1238.0, GROUND, -66.0), Vector2(62.0, 46.0), Kit.F.TOP, Color.BLACK, 0.9, Vector4.ZERO, 3.0)
	k.mark(Kit.K.OIL, Vector3(2690.0, GROUND, -64.0), Vector2(40.0, 18.0), Kit.F.TOP, Color(0.016, 0.016, 0.016), 0.8)
	for z in [-52.0, -70.0]:      # 장비 상자를 실어 온 손수레의 바퀴 자국
		k.mark(Kit.K.TYRE, Vector3(1120.0, GROUND, float(z)), Vector2(250.0, 3.6), Kit.F.TOP, Color(0.022, 0.022, 0.022), 0.8, Vector4(2.4, 0.0, 0.0, 0.0), 2.0)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	var e: Dictionary = map["night"]["lamps"][0]
	var at: Vector2 = e["pos"]
	# 발판의 밑면에 바로 붙은 납작한 갓등. 켜진 유리는 게임이 그리므로 갓과 받침만 있다
	var top: float = D[7].z + 24.0
	k.card(0.0)
	k.put(Kit.S.CYL, Vector3(at.x, top + 1.4, 0.0), Vector3(8.0, 1.8, 8.0), Kit.M.PLAIN, {"tint": Mast.BOLD * 0.8, "takes": false})
	k.put(Kit.S.CONE, Vector3(at.x, at.y - 2.4, 0.0), Vector3(17.0, 4.4, 17.0), Kit.M.PLAIN, {"tint": Mast.BOLD * 0.9, "a": Vector4(6.0, 17.0, 0.8, 0.0), "takes": false})
	k.put(Kit.S.TUBE, Vector3(at.x, at.y + 1.6, 0.0), Vector3(17.2, 0.8, 17.2), Kit.M.PLAIN, {"tint": Mast.BOLD * 2.4, "a": Vector4(1.0, 0.0, 0.0, 0.0), "takes": false})
	k.uncard()
	h.shine(at, float(e["foot"]), float(e["reach"]), 1.3, G.LAMP)      # 총에 맞으면 꺼지는 등이라 약하게만 굽는다. 나머지는 게임이 덧그린다
	# 고루 도는 빛. 천장 가득한 넓은 면과 앞에서 받쳐 주는 면이다. 문 앞의 숨은 경비들이 서는 데는 덜 준다
	for i in 14:
		var x: float = -150.0 + 300.0 * float(i)
		var less: float = 0.45 if x > 2900.0 else 1.0
		k.rect_light(Vector3(x, -170.0, 20.0), Vector3(150.0, 0.0, 0.0), Vector3(0.0, 0.0, 230.0), Vector3(0.0, 0.96, -0.28), Unlit.EVEN, 1.75 * less, 74.0, 89.0, G.SKY)
		k.rect_light(Vector3(x, 250.0, 620.0), Vector3(150.0, 0.0, 0.0), Vector3(0.0, 180.0, 0.0), Vector3(0.0, 0.16, -0.99), Unlit.EVEN, 0.95 * less, 74.0, 89.0, G.FILL)

# ── 바닥 밑 ────────────────────────────────────────────────

# 바닥판 밑의 배선 도랑. 콘크리트 갈빗대 사이로 굵은 전선 묶음이 선반을 타고 지나간다
func _below() -> void:
	h.crawlway(map, THICK, [-236.0, 158.0, 604.0, 930.0, 1398.0, 1744.0, 2166.0, 2486.0, 2902.0, 3208.0, 3640.0], G.LOW)
	_in("low")
	for e in [[734.0, 5.0, -52.0, 0.8], [743.0, 3.6, -46.0, 1.4], [724.0, 3.2, -58.0, 1.1], [757.0, 4.2, -50.0, 0.7]]:
		k.bar(Kit.S.CYL, Vector3(-460.0, float(e[0]), float(e[2])), Vector3(wide + 460.0, float(e[0]), float(e[2])), float(e[1]), float(e[1]), Kit.M.RUBBER, {"tint": Color(0.060, 0.060, 0.060) * float(e[3]), "r": 0.4})
	for x in [18.0, 330.0, 452.0, 772.0, 1130.0, 1262.0, 1560.0, 1920.0, 2040.0, 2322.0, 2660.0, 2780.0, 3052.0, 3404.0]:
		k.solid(Vector3(float(x) - 2.4, 646.0, -44.0), Vector3(float(x) + 2.4, 768.0, -39.0), Kit.M.PAINT, m.paint(Mast.BOLD * 0.9, 0.5), {"sides": ""})
