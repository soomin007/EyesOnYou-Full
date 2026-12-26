extends RefCounted

# 응축실의 둘째 방(2막). 첫 방에서 갈라져 온 관들이 층층이 쌓인 코일로 들어가 김이 물로 돌아간다. 관은 오른쪽으로 갈수록 코일마다 두셋씩 빠져나가 마지막에 하나만 남는다.
#   왼쪽    낮은 코일 하나. 뒤의 빛이 약해 관의 윤곽만 보인다
#   가운데  가장 높은 코일 두 층. 맞은편 벽의 형광등이 관과 관의 틈으로 토막토막 새고, 관 밑에 맺힌 물방울이 그 빛을 받아 반짝인다. 김이 서리고 바닥이 젖어 빛이 비친다
#   오른쪽  관을 떼어 내 고치는 중인 코일. 빈자리로 맞은편 벽의 물 자국이 보인다. 그 너머에 작은 코일이 하나 더 있고 문이 있다
# 이 방은 뒷벽이 멀다. 코일이 방 한가운데에 서 있고 맞은편 벽은 그 뒤로 한참 물러나 있어서, 카메라가 지나가면 틈의 빛이 저절로 깜박인다.
# 바닥 밑에는 코일마다 받은 물이 쏟아져 한 줄기로 흐른다. 그 물은 다음 방의 집수조로 간다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWater._condenser_hall)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const BACK: float = -760.0          # 맞은편 벽의 앞면
const TOP: float = 26.0             # 천장
const CEIL: float = 0.6
const UP: float = -300.0            # 짓는 가장 높은 곳
const END: float = 3218.0           # 나가는 문이 달린 끝 벽의 왼쪽 면
const Z: float = -246.0             # 코일 앞줄의 깊이
const STEP: float = 24.0            # 코일의 줄 간격
const ROWS: Array = [122.0, 152.0, 182.0, 212.0, 242.0, 272.0]      # 앞 방에서 온 관들의 높이
const PAINT: Color = Color(0.158, 0.186, 0.176)      # 첫 방의 관과 같은 칠
const COIL: Color = Color(0.112, 0.128, 0.126)       # 물때가 앉은 코일

# 코일마다 [왼쪽, 오른쪽, 맨 위 관, 줄 수, 판의 x 들]
const A: Array = [270.0, 916.0, 242.0, 11, [282.0, 538.0, 662.0, 902.0]]
const B0: Array = [1168.0, 1940.0, 146.0, 7, [1180.0, 1372.0, 1500.0, 1620.0, 1812.0, 1926.0]]      # 위층
const B1: Array = [1168.0, 1940.0, 366.0, 6, [1180.0, 1372.0, 1500.0, 1620.0, 1812.0, 1926.0]]      # 아래층
const C: Array = [2226.0, 2690.0, 176.0, 13, [2238.0, 2352.0, 2590.0, 2676.0]]
const D: Array = [2930.0, 3172.0, 212.0, 11, [2942.0, 3060.0, 3158.0]]
const HOLE: Array = [[2366.0, 2578.0, 3, 4], [2366.0, 2690.0, 5, 6], [2424.0, 2690.0, 7, 7], [2366.0, 2578.0, 8, 8], [2470.0, 2578.0, 9, 9]]      # 떼어 낸 자리들. [왼쪽 x, 오른쪽 x, 첫 줄, 끝 줄]

# 맞은편 벽의 형광등. [x, 위 끝, 아래 끝, 세기]
const LAMPS: Array = [[596.0, 330.0, 440.0, 330.0], [1296.0, 170.0, 300.0, 700.0], [1724.0, 210.0, 380.0, 1500.0], [2084.0, 250.0, 360.0, 420.0], [2268.0, 210.0, 330.0, 700.0], [3044.0, 290.0, 370.0, 260.0], [1566.0, 492.0, 574.0, 520.0], [1290.0, 516.0, 574.0, 150.0]]
# 천장에 매달려 맞은편 벽을 넓게 비추는 등. [x, 세기, 반 길이]
const WASH: Array = [[430.0, 44.0, 60.0], [1030.0, 0.0, 40.0], [1530.0, 170.0, 70.0], [1880.0, 90.0, 50.0], [2420.0, 130.0, 60.0], [2830.0, 0.0, 40.0]]

# 빛 묶음(비트)
enum G { SIDE = 1, HERO = 2, REST = 4, DOOR = 8, LOW = 16, FILL = 32, ENTRY = 64, WASH = 128 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var w: RefCounted = null
var map: Dictionary = MapData.room("route_condenser", 1)
var gy: float = MapData.ground_y(map)
var foot: float = gy - Cool.SOLE
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.LOW | G.HERO | G.REST,
		"fog": 0.00090, "fog_g": 0.40, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 1.0, "spp": 72, "together": 0.008},
		"near": {"scale": 1.45, "spp": 90},
		"low": {"scale": 1.0, "spp": 80},
		"wave": {"scale": 1.0, "spp": 128},
		"surf": {"scale": 1.2, "spp": 96},
		"fall": {"scale": 1.2, "spp": 64},
	}

func beams() -> Array:
	return [
		{"name": "mist", "from": Vector3(1640.0, 640.0, -520.0), "to": Vector3(1640.0, 90.0, -520.0), "wide": 34.0, "stop": BACK, "fog": 0.0024, "fog_lights": G.HERO, "behind": Z - 90.0, "order": [[Z - 92.0, 0.6], [-120.0, 0.6]], "soft": [90.0, 60.0, 200.0]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": [], "glim": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Cool.new(kit)
	w = Water.new(kit)
	_in("near")
	_floor()
	_walls()
	_feeds()
	_banks()
	_decks()
	placed = c.finish(map, "condenser_1", ground, G.DOOR, BACK, TOP, _conc(0.9))
	_stains()
	_lights()
	c.gutter(map, G.LOW, G.FILL, {
		"piers": [60.0, 760.0, 1210.0, 1980.0, 2380.0, 3120.0], "spouts": [[452.0, 9.0], [1424.0, 13.0], [1868.0, 13.0], [2606.0, 7.0]], "dry": [3010.0],
		"lamps": [[300.0, 260.0, -400.0, 70.0], [520.0, 60.0, -120.0, 14.0], [1000.0, 150.0, -380.0, 34.0], [1500.0, 90.0, -110.0, 16.0], [1640.0, 420.0, -410.0, 92.0], [1940.0, 60.0, -116.0, 14.0], [2230.0, 160.0, -390.0, 44.0], [2690.0, 60.0, -120.0, 14.0], [2840.0, 240.0, -400.0, 62.0], [3330.0, 150.0, -390.0, 30.0]]})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 0.95, side: float = 206.0) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(side, 118.0, 0.9, 0.9), "wear": 0.6, "r": 1.2, "seed": 53}

# ── 껍데기 ────────────────────────────────────────────────

func _floor() -> void:
	ground = p.ground(map, BACK, EDGE, {"drain": false, "top": {"b": Vector4(206.0, 0.50, 0.0, 0.0), "seed": 9}})

func _walls() -> void:
	k.solid(Vector3(-400.0, TOP + CEIL, BACK - 50.0), Vector3(40.0, foot, -60.0), Kit.M.CONCRETE, _conc(0.9), {"sides": "r"})
	_in("mid")
	k.solid(Vector3(40.0, TOP + CEIL, BACK - 40.0), Vector3(wide + 260.0, gy, BACK), Kit.M.CONCRETE, _conc(0.92), {"sides": "r"})
	var roof: Dictionary = _conc(0.62)
	roof["b"] = Vector4(206.0, 118.0, 0.3, 0.0)
	k.solid(Vector3(-400.0, TOP - 26.0, BACK - 40.0), Vector3(wide + 260.0, TOP, EDGE), Kit.M.CONCRETE, roof, {"sides": "b"})
	c._core(Vector3(-400.0, UP, BACK - 40.0), Vector3(wide + 260.0, TOP - 22.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})
	_in("near")
	k.solid(Vector3(40.0, gy - 92.0, -352.0), Vector3(44.0, gy, -304.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.5, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(44.0, gy - 86.0, -347.0), Vector3(46.0, gy - 2.0, -309.0), Kit.M.PAINT, {"tint": Cool.PANEL * 1.1, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4}, {"sides": "r"})

# ── 김을 나르는 관 ───────────────────────────────────────────

# 앞 방에서 갈라져 온 관들. 낮은 둘은 첫 코일로, 가운데 셋은 큰 코일로 들어가고, 맨 위의 하나가 천장 밑으로 올라가 나머지 둘을 먹인다
func _feeds() -> void:
	const R: float = 6.0
	var skin_: Dictionary = {"tint": PAINT, "bend": R * 2.0, "wear": 0.4, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	k.card(Z + 4.6)
	for i in [4, 5]:
		c.run([Vector3(40.7, ROWS[i], Z), Vector3(float(A[0]) - 16.0, ROWS[i], Z)], R, skin_)
	for i in [1, 2, 3]:
		c.run([Vector3(40.7, ROWS[i], Z), Vector3(float(B0[0]) - 16.0, ROWS[i], Z)], R, skin_)
	c.run([Vector3(40.7, ROWS[0], Z), Vector3(1068.0, ROWS[0], Z), Vector3(1068.0, 70.0, Z), Vector3(float(D[0]) - 16.0, 70.0, Z), Vector3(float(D[0]) - 16.0, float(D[2]) - 20.0, Z)], R, skin_)
	c.run([Vector3(float(C[0]) - 16.0, 70.0, Z), Vector3(float(C[0]) - 16.0, float(C[2]) - 20.0, Z)], R, skin_)
	for i in ROWS.size():      # 벽을 뚫고 나온 자리의 테
		c.rod(Vector3(40.7, ROWS[i], Z), Vector3(46.0, ROWS[i], Z), 10.0, Cool.DEEP * 1.4)
	k.uncard()
	for x in [150.0, 508.0, 812.0]:
		c.rack(float(x), ROWS if float(x) < 200.0 else ROWS.slice(0, 4), Z, R, TOP + Cool.SOLE)
	for x in [1290.0, 1716.0, 2080.0, 2504.0, 2796.0]:
		c.rack(float(x), [70.0], Z, R, TOP + Cool.SOLE)

# ── 응축 코일 ──────────────────────────────────────────────

func _low(e: Array) -> float:
	return float(e[2]) + STEP * float(int(e[3]) - 1)

func _bank(e: Array, o: Dictionary) -> void:
	c.coil_bank(float(e[0]), float(e[1]), float(e[2]), int(e[3]), Z, {"tint": COIL, "pitch": STEP, "plates": e[4]}.merged(o, true))

func _banks() -> void:
	const P0: float = Z - 98.0      # 물받이의 뒤와 앞
	const P1: float = Z + 22.0
	const TRAY: float = 58.0
	_bank(A, {"head": [ROWS[4] - 22.0, _low(A) + 14.0], "beads": [[600.0, 370.0, 16]], "seed": 3})
	c.pan(float(A[0]) - 30.0, float(A[1]) + 24.0, _low(A) + 22.0, P0, P1, foot, {"legs": [282.0, 560.0, 902.0], "drain": [452.0]})
	# 큰 코일 두 층. 위층의 물은 가운데 받이를 넘쳐 아래층의 관으로 떨어진다. 받이는 아래층의 첫 관까지 닿게 깊이 짠다.
	# 그 사이가 벌어지면 맞은편 벽의 빛이 코일의 끝에서 끝까지 한 줄로 새고, 그 줄이 앞에 달린 발판과 높이가 같아 이어진 발판으로 보인다
	_bank(B0, {"head": [ROWS[1] - 26.0, _low(B1) + 14.0], "beads": [[1296.0, 236.0, 22], [1724.0, 262.0, 40]], "seed": 5})
	_bank(B1, {"beads": [[1724.0, 380.0, 18]], "seed": 7})
	c.pan(float(B0[0]) - 4.0, float(B0[1]) + 24.0, _low(B0) + 13.0, P0 + 10.0, P1 - 8.0, foot, {"depth": TRAY})
	c.pan(float(B1[0]) - 30.0, float(B1[1]) + 24.0, _low(B1) + 22.0, P0, P1, foot, {"legs": [1180.0, 1500.0, 1620.0, 1926.0], "drain": [1424.0, 1868.0]})
	_in("near")
	k.zone = "fall"
	for e in [[1256.0, 1.5, 0.050], [1268.0, 0.9, 0.040], [1742.0, 1.9, 0.075], [1757.0, 1.0, 0.055], [1874.0, 1.2, 0.045]]:
		var y0: float = _low(B0) + 12.0 + TRAY
		var y1: float = _low(B1) + 24.0
		k.card(P1 - 5.0)
		for q in [[0.0, 0.62, 1.0], [0.66, 0.80, 0.8], [0.86, 0.91, 0.7], [0.955, 0.985, 0.6]]:      # 떨어지면서 가늘어지고 끝에서는 방울로 끊긴다
			k.bar(Kit.S.CYL, Vector3(float(e[0]), lerpf(y0, y1, float(q[0])), P1 - 7.0), Vector3(float(e[0]) + 0.6, lerpf(y0, y1, float(q[1])), P1 - 6.0), float(e[1]) * float(q[2]), 1.0, Kit.M.GLOW, {"tint": Cool.TUBE, "takes": false, "b": Vector4(float(e[2]), 0.0, 0.0, 0.0)})
		k.uncard()
	_in("near")
	k.solid(Vector3(float(B0[0]) - 26.0, float(B0[2]) - 46.0, P0), Vector3(float(B0[1]) + 22.0, float(B0[2]) - 24.0, P1), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.2, "wear": 0.5, "r": 1.0, "b": Vector4(0.9, 0.0, 0.0, 0.7)}, {"sides": "lrtb"})
	_bank(C, {"head": [float(C[2]) - 26.0, _low(C) + 14.0], "gone": HOLE, "beads": [[2268.0, 280.0, 14]], "seed": 11})
	c.pan(float(C[0]) - 30.0, float(C[1]) + 24.0, _low(C) + 22.0, P0, P1, foot, {"legs": [2238.0, 2676.0], "drain": [2606.0]})
	_bank(D, {"head": [float(D[2]) - 26.0, _low(D) + 14.0], "seed": 13})
	c.pan(float(D[0]) - 30.0, float(D[1]) + 20.0, _low(D) + 22.0, P0, P1, foot, {"legs": [2942.0, 3158.0], "drain": [3010.0]})
	# 앞에 선 기둥. 발판을 드는 팔이 여기에 물린다
	for e in [[538.0, 212.0], [662.0, 212.0], [1500.0, TOP + Cool.SOLE], [1620.0, TOP + Cool.SOLE], [1180.0, 116.0], [1926.0, 116.0], [2942.0, 180.0], [3060.0, 180.0]]:
		c.steel(Vector3(float(e[0]), float(e[1]), Z + 32.0), Vector3(float(e[0]), foot - 2.0, Z + 32.0), 6.0, 7.0, Cool.MACHINE * 1.1)
		c.base(Vector3(float(e[0]), foot, Z + 32.0), 13.0, Cool.MACHINE)

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	var at: Array[Vector3] = c.decks(map)
	var from: float = Z + 39.0
	c.arm_deck(at[0].x, at[0].y, at[0].z, [538.0, 662.0], from)
	c.stand(at[1].x, at[1].y, at[1].z, foot, -84.0, 6.4, {"rail": 33.0})
	c.arm_deck(at[2].x, at[2].y, at[2].z, [1500.0, 1620.0], from)
	c.hung(at[3].x, at[3].y, at[3].z, TOP + Cool.SOLE, [at[3].x + 18.0, at[3].y - 18.0])
	c.stand(at[4].x, at[4].y, at[4].z, foot, -84.0, 6.4, {"rail": 33.0})
	c.stand(at[5].x, at[5].y, at[5].z, foot, -84.0, 6.4)
	c.arm_deck(at[6].x, at[6].y, at[6].z, [2942.0, 3060.0], from)

# ── 얼룩 ──────────────────────────────────────────────────

func _stains() -> void:
	const WET: Color = Color(0.034, 0.039, 0.035)
	const LIME: Color = Color(0.235, 0.240, 0.215)
	Devices.new(k).stains(map, BACK, EDGE)
	# 큰 코일의 앞에 물이 고였다. 가장자리로 갈수록 얕다
	for e in [[1600.0, -420.0, 400.0, 250.0], [1500.0, -130.0, 330.0, 92.0], [1960.0, -330.0, 200.0, 120.0]]:
		k.mark(Kit.K.WET, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 0.9)
	for e in [[1580.0, -470.0, 190.0, 80.0], [1330.0, -190.0, 150.0, 34.0], [1640.0, -150.0, 210.0, 46.0], [1560.0, -60.0, 120.0, 20.0], [1880.0, -196.0, 96.0, 30.0], [2300.0, -180.0, 84.0, 24.0], [470.0, -170.0, 70.0, 22.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	# 맞은편 벽의 물 자국. 천장의 갈라진 데서 흘러내려 끝이 허옇게 굳었다
	_in("mid")
	for e in [[2430.0, 250.0, 26.0, 220.0, 1.0], [2520.0, 330.0, 16.0, 280.0, 1.0], [2392.0, 180.0, 11.0, 140.0, 1.0], [2566.0, 210.0, 13.0, 170.0, 1.0], [2110.0, 260.0, 20.0, 230.0, 1.0], [2040.0, 170.0, 12.0, 130.0, 1.0], [1012.0, 240.0, 18.0, 210.0, 1.0], [1078.0, 200.0, 11.0, 160.0, 1.0], [2810.0, 220.0, 17.0, 190.0, 1.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, WET, float(e[4]), Vector4(7.0, 0.35, 0.0, 0.0))
	for e in [[2440.0, 400.0, 60.0, 90.0], [2530.0, 520.0, 74.0, 60.0], [2106.0, 470.0, 48.0, 70.0], [1020.0, 450.0, 44.0, 64.0]]:
		k.mark(Kit.K.SALT, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, LIME, 0.8)
	k.mark(Kit.K.DAMP, Vector3(2470.0, 560.0, BACK), Vector2(260.0, 44.0), Kit.F.WALL, Color.BLACK, 0.8)
	_in("near")

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("mid")
	for i in LAMPS.size():
		var e: Array = LAMPS[i]
		c.strip_lamp(float(e[0]), float(e[1]), float(e[2]), BACK, float(e[3]), {"group": G.HERO if i in [1, 2, 6] else G.REST, "r": 3.0})
	for e in WASH:
		c.batten(Vector3(float(e[0]), 52.0, -590.0), float(e[2]), float(e[1]), Vector3(0.0, 0.62, -0.78), TOP + Cool.SOLE, {"group": G.WASH, "shine": 5.0, "inner": 60.0, "outer": 88.0})
	_in("near")
	c.fill(-200.0, 3600.0, 150.0, 0.34, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
	k.kind = Kit.LENS
	k.solid(Vector3(44.0, 488.0, -340.0), Vector3(47.0, 493.0, -316.0), Kit.M.LAMP, {"tint": Cool.TUBE, "b": Vector4(5.0, 0.0, 0.0, 0.0)}, {"sides": "r"})
	k.kind = Kit.SOLID
	k.rect_light(Vector3(53.0, 494.0, -328.0), Vector3(0.0, 0.0, 11.0), Vector3(2.4, 0.0, 0.0), Vector3(0.30, 0.95, 0.06), Cool.WHITE, 60.0, 66.0, 88.0, G.ENTRY)
