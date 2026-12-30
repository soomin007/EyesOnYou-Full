extends RefCounted

# 외곽 순찰 도로. SILO-7 의 외벽 바깥을 도는 길이고, 첫 임무에서 처음 걷는 데다.
# 왼쪽 끝은 안개 낀 솔숲이고 오른쪽 끝은 불 켜진 정문이다. 등이 드문드문 켜진 외벽이 먼 데서 비스듬히 다가와 길에 닿는다.
# 그래서 길의 앞쪽 절반에서는 울타리와 빈터 너머로 외벽의 등과 망루와 저장 탱크가 겹쳐 보이고, 오른쪽으로 갈수록 그것들이 커진다.
# 벽이 길에 닿은 다음(x 3012)부터는 높은 벽 밑을 걷는다. 벽에 붙은 점검 통로, 벽을 넘어온 굵은 관, 길을 굽어보는 통로를 차례로 지나면 벽이 낮아지고 정문이 나온다.
# 길 앞은 옹벽이고 그 밑으로 배수로가 지난다. 숲 쪽 옹벽은 오래된 돌쌓기이고 시설 쪽은 콘크리트다.
#     python tools/bake/bake.py shoot perimeter_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view perimeter_0 <그림.jpg> --cam "640,440;1800,440;2960,440;3500,440;4100,440;4700,440;5560,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")
const Drill: GDScript = preload("res://tools/bake/parts/Drill.gd")

const ROOM: String = "perimeter_0"
const WIDE: float = 6200.0
const LEFT: float = -900.0                # 길을 이어 놓는 양 끝. 카메라에는 보이지 않는다
const RIGHT: float = 7200.0
const GROUND: float = 600.0
const EDGE: float = 9.0                   # 길 앞 끝이 게임 면보다 나온 길이
const VERGE: float = -290.0               # 길의 뒤 끝
const FENCE: float = -262.0
const FIELD: float = 650.0                # 울타리 너머 빈터의 높이. 길보다 낮다
const TOP: float = 430.0                  # 외벽의 윗선
const FAR_END := Vector2(-200.0, -1900.0)       # 외벽의 먼 끝(x, z)
const NEAR_END := Vector2(2650.0, -240.0)       # 외벽이 길에 닿는 자리. 여기서부터는 길과 나란하다
const BED: float = 692.0                  # 배수로의 바닥
const STONE: float = 690.0                # 옹벽이 돌쌓기에서 콘크리트로 바뀌는 자리
const HIGH := Vector3(3012.0, 3990.0, 196.0)      # 가장 높은 벽(왼쪽 끝, 오른쪽 끝, 윗선). 점검 통로가 붙어 있다
const NEXT := Vector3(3990.0, 5336.0, 318.0)      # 그다음의 벽. 여기부터 하늘이 다시 보인다
const HANG := Color(0.225, 0.238, 0.240)      # 배전함을 매단 기둥과 팔. 뒤의 탱크와 하늘보다 조금 밝아야 매달린 것으로 보인다
const PAST: float = 5664.0                # 정문의 왼쪽에서 낮은 벽이 끝나는 자리

# 빛 묶음(비트)
enum G { BOOTH = 1, HEAD = 2, WALL = 4, SKY = 8, CABIN = 16, YARD = 32, DOOR = 64, GATE = 128, PIPE = 256, MIST = 512, LOW = 1024, HOUSE = 2048, WATCH = 4096, HIGH = 8192 }

const PINE: Color = Color(0.026, 0.034, 0.022)
const GRASS: Color = Color(0.052, 0.054, 0.030)
const WOODEN: Dictionary = {"tint": Color(0.090, 0.076, 0.060), "b": Vector4(0.0, 1.0, 0.0, 0.2), "wear": 0.4}
const CLAY: Dictionary = {"tint": Color(0.070, 0.052, 0.044), "wear": 0.1}

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var wt: RefCounted = null
var dr: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_perimeter", 0)
var D: Array[Vector3] = []       # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1
var glow: Array = []

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ (G.MIST | G.LOW), "fog_lights": G.WALL,      # MIST 는 안개만 밝히고 LOW 는 길 아래만 밝힌다
		"fog": 0.00055, "fog_g": 0.42, "amb": Vector4(0.0040, 0.0066, 0.0110, 0.075),
		"fog_tint": Vector4(0.92, 0.97, 1.0, 0.0), "fog_room": Vector4(240.0, 1700.0, 0.12, 0.6),
	}

# 안개에 잠긴 숲과 들판, 어두운 도랑 바닥은 성글게 굽는다. 넓은 바닥 셋이 판의 절반을 차지하던 것을 이렇게 줄였다.
# 6200px 로 늘린 다음 1.5로 구우면 판이 3,530만 화소가 되어, 2,400만에 들도록 모든 자리의 배율을 함께 낮췄다.
func zones() -> Dictionary:
	var out: Dictionary = {
		"deep": {"scale": 1.8, "spp": 64, "far": 9000.0, "together": 0.008},
		"wood": {"scale": 1.2, "spp": 64, "far": 9000.0, "together": 0.004},
		"field": {"scale": 1.0, "spp": 64, "far": 9000.0, "together": 0.004},
		"back": {"scale": 1.0, "spp": 64, "far": 9000.0, "together": 0.004, "fog_lights": 0},      # 외벽 뒤의 안마당. 높이 뛰어야 보이는 땅이라, 보통 높이에서 벽 너머로 겹쳐 보이는 벽등의 안개를 담지 않는다
		"mid": {"scale": 1.3, "spp": 64},
		"near": {"scale": 1.18, "spp": 64},
		"low": {"scale": 1.0, "spp": 64, "lights": G.SKY | G.LOW | G.PIPE, "fog_lights": 0, "near": 140.0},      # 물가의 갈대가 z 76 에 섰다가 앞 끝을 내는 셈(Sill.gd)으로 z 102 까지 밀려난다
		"bed": {"scale": 0.62, "spp": 64, "lights": G.SKY | G.LOW | G.PIPE, "fog_lights": 0, "near": 380.0},
	}.merged(Night.zones())
	out["far"]["scale"] = 2.3
	return out

# 안개에 번진 빛. 숲 뒤에서 비치는 옅은 안개, 순찰차의 전조등, 먼 망루의 탐조등, 정문 너머 마당의 등이다.
func beams() -> Array:
	return glow + [
		{"name": "mist", "from": Vector3(-240.0, 700.0, -1760.0), "to": Vector3(-240.0, 60.0, -1760.0), "wide": 52.0, "fog_lights": G.MIST, "behind": -1000.0, "floor": 640.0, "soft": [150.0, 110.0, 420.0], "order": [[-1000.0, 0.62], [-520.0, 0.38]]},
		{"name": "head", "from": Vector3(1004.0, 562.0, -118.0), "to": Vector3(430.0, 592.0, -196.0), "wide": 17.0, "fog_lights": G.HEAD, "behind": -78.0, "soft": [16.0, 30.0, 60.0], "order": [[-78.0, 1.0]]},
		{"name": "watch", "from": WATCH_AT, "to": WATCH_TO, "wide": 7.0, "fog_lights": G.WATCH, "behind": -700.0, "floor": 700.0, "order": [[-700.0, 1.0]]},
		{"name": "yard", "from": Vector3(5746.0, 384.0, -760.0), "to": Vector3(5746.0, 602.0, -760.0), "wide": 62.0, "fog_lights": G.YARD, "behind": -300.0, "floor": 612.0, "soft": [30.0, 60.0, 90.0], "order": [[-300.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	wt = Water.new(kit)
	dr = Drill.new(kit)
	s = Night.new(kit, GROUND)
	D = st.decks(map)
	_sky()
	k.zone = "deep"
	_field()
	_forest()
	_outer_wall()
	_yard()
	k.zone = "near"
	_road()
	_fence()
	_power()
	_shelter()
	_post()
	_pipes()
	_kiosk()
	_lodge()
	_high_wall()
	_walkway()
	_burst()
	_crossing()
	_approach()
	_gate()
	_house()
	_footings()
	_channel()
	_marks()
	_lights()

func dice(n: int) -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	d.seed = n * 7919 + 31
	return d

# 외벽의 앞면. x 에서의 깊이
func wall_z(x: float) -> float:
	return lerpf(FAR_END.y, NEAR_END.y, clampf((x - FAR_END.x) / (NEAR_END.x - FAR_END.x), 0.0, 1.0))

# ── 하늘과 먼 풍경 ──────────────────────────────────────────

# 자리는 카메라가 왼쪽 끝(640)에 있을 때의 화면 좌표다. 0.62 인 것은 카메라가 1px 갈 때 0.38px 흐른다.
func _sky() -> void:
	s.sky({"horizon": 345.0, "clouds": 0.62, "seed": 11, "top": Color(0.0010, 0.0019, 0.0036), "low": Color(0.0098, 0.0186, 0.0310), "glow": Color(0.0098, 0.0074, 0.0050), "reach": 105.0})
	s.ridge(-260.0, 2060.0, 366.0, 44.0, 0.90, {"seed": 304})
	s.trees(-120.0, 470.0, 410.0, 170.0, 0.62, {"seed": 507, "pines": 0.85, "mist": 1.0, "haze": 0.30})
	s.chimney(764.0, 402.0, 11.0, 300.0, 0.62)
	s.tank(612.0, 402.0, 92.0, 150.0, 0.62)
	s.tank(792.0, 402.0, 56.0, 106.0, 0.62)
	_ball(1122.0, 300.0, 50.0)
	_ball(1254.0, 312.0, 40.0)
	s.works(1370.0, 1560.0, 402.0, 190.0, 0.62, {"tanks": 1, "stacks": 1, "columns": 3, "sparks": 5, "seed": 703})
	s.silo(1840.0, 410.0, 296.0, 0.62, {"sparks": 6, "lit": 0.10})
	s.chimney(2262.0, 402.0, 12.0, 330.0, 0.62)
	s.tank(2386.0, 402.0, 78.0, 132.0, 0.62)
	s.works(2530.0, 2742.0, 402.0, 204.0, 0.62, {"tanks": 2, "stacks": 1, "columns": 2, "sparks": 6, "seed": 719})
	_ball(2894.0, 306.0, 46.0)
	s.tank(3052.0, 402.0, 60.0, 118.0, 0.62)
	_sheds()

# 외벽 바로 너머의 낮은 건물들. 먼 탱크와 벽 사이를 한 겹 채우고, 높이 뛰면 드러나는 안마당의 뒤 끝을 군데군데 가린다.
# 다른 먼 풍경은 밑동이 안개에 묻히지만 이것들은 안마당의 땅 위에 바로 선다
func _sheds() -> void:
	var par: float = 0.575
	var foot: float = 403.0
	s._far(par)
	var b := Vector4(0.24, 0.8, 0.0, 0.0)
	var z: float = s.z_of(par)
	var f: float = (Kit.EYE_D - z) / Kit.EYE_D
	var tint := Color(0.105, 0.106, 0.104)
	# 안마당의 뒤 담. 건물 사이로 땅의 끝이 드러나지 않게 이어 세운다
	s._box(2160.0, foot + 9.0, 2500.0, 26.0, z - 40.0, 12.0, tint * 0.9, Vector4.ZERO, b)
	# 톱니지붕의 공장
	s._box(990.0, foot, 156.0, 76.0, z, 60.0, tint, Vector4.ZERO, b)
	for i in 6:
		k.put(Kit.S.BOX, s.at(925.0 + 26.0 * float(i), foot - 74.0, z - 30.0 * f), Vector3(11.4, 11.4, 29.0) * f, Kit.M.FAR, {"rot": Vector3(0.0, 0.0, 26.0), "tint": tint * (0.94 + 0.04 * float(i % 3)), "b": b, "r": 0.1})
	s._line(1075.0, foot, 1075.0, foot - 108.0, z, 5.0, tint * 0.8, b)
	s.spark(1052.0, foot - 62.0, z, 1.5, 0.34)
	# 탱크를 둘러막은 낮은 둑과 밸브 집, 조명 기둥
	s._box(1330.0, foot, 470.0, 25.0, z, 20.0, tint * 0.84, Vector4.ZERO, b)
	s._box(1206.0, foot, 26.0, 44.0, z + 10.0, 30.0, tint * 1.05, Vector4.ZERO, b)
	s._box(1206.0, foot - 43.0, 31.0, 3.0, z + 14.0, 34.0, tint * 0.7, Vector4.ZERO, b)
	for e in [[1318.0, 92.0], [1602.0, 84.0]]:
		s._line(float(e[0]), foot, float(e[0]), foot - float(e[1]), z + 12.0, 2.4, tint * 0.6, b)
		s._line(float(e[0]) - 6.0, foot - float(e[1]), float(e[0]) + 6.0, foot - float(e[1]), z + 12.0, 2.4, tint * 0.6, b)
	s.spark(1323.0, foot - 90.0, z + 14.0, 1.7, 0.40)
	# 정문 안쪽으로 보이는 사무동
	s._box(1712.0, foot, 128.0, 38.0, z, 40.0, tint * 0.9, Vector4.ZERO, b)
	s._box(1950.0, foot, 190.0, 58.0, z, 50.0, tint, Vector4(9.0, 12.0, 0.16, 0.20), b)
	s._box(1950.0, foot - 57.0, 196.0, 3.0, z + 4.0, 52.0, tint * 0.7, Vector4.ZERO, b)
	# 높은 벽을 지난 다음에 보이는 창고와 낮은 탱크 둑
	s._box(2310.0, foot, 214.0, 66.0, z, 60.0, tint * 0.94, Vector4.ZERO, b)
	s._box(2310.0, foot - 65.0, 222.0, 4.0, z + 4.0, 62.0, tint * 0.7, Vector4.ZERO, b)
	s._line(2452.0, foot, 2452.0, foot - 96.0, z + 12.0, 2.4, tint * 0.6, b)
	s.spark(2452.0, foot - 98.0, z + 14.0, 1.6, 0.36)
	s._box(2640.0, foot, 300.0, 30.0, z, 20.0, tint * 0.84, Vector4.ZERO, b)
	s._box(2904.0, foot, 118.0, 74.0, z, 50.0, tint, Vector4(9.0, 12.0, 0.12, 0.20), b)
	s._line(2986.0, foot, 2986.0, foot - 118.0, z, 5.0, tint * 0.8, b)
	s._box(3170.0, foot, 250.0, 48.0, z, 40.0, tint * 0.9, Vector4.ZERO, b)
	s.spark(3096.0, foot - 54.0, z + 14.0, 1.5, 0.32)
	s._done()

# 둥근 가스탱크. 다리가 허리를 받치고 꼭대기에 점검 자리가 있다
func _ball(x: float, y: float, r: float) -> void:
	var par: float = 0.62
	s._far(par)
	var b: Vector4 = s._air(par, 402.0, {})
	var z: float = s.z_of(par)
	var f: float = (Kit.EYE_D - z) / Kit.EYE_D
	var tint := Color(0.25, 0.25, 0.24)
	s._shape(Kit.S.BALL, x, y, z, Vector3(r, r, r), tint, Vector4.ZERO, b)
	for e in [-0.86, -0.45, 0.10, 0.62, 0.93]:
		s._line(x + r * float(e), y + 4.0, x + r * float(e) * 1.03, 404.0, z + r * 0.6 * f, 3.0, tint * 0.45, b)
	s._shape(Kit.S.TUBE, x, y, z, Vector3(r + 1.6, 1.4, r + 1.6), tint * 0.5, Vector4(2.0, 0.0, 0.0, 0.0) * f, b)
	s._box(x, y - r + 2.0, r * 0.36, 3.0, z, 12.0, tint * 0.5, Vector4.ZERO, b)
	s._line(x - r * 0.16, y - r - 9.0, x + r * 0.16, y - r - 9.0, z, 2.0, tint * 0.4, b)
	for e in [-0.16, 0.16]:
		s._line(x + r * float(e), y - r, x + r * float(e), y - r - 9.0, z, 2.0, tint * 0.4, b)
	s.spark(x, y - r - 13.0, z, 1.5, 0.30)
	s._done()

# ── 빈터와 숲 ───────────────────────────────────────────────

func _field() -> void:
	k.zone = "field"
	k.solid(Vector3(-2600.0, FIELD, -2100.0), Vector3(2700.0, FIELD + 3.0, VERGE), Kit.M.GRAVEL, {"tint": Color(0.058, 0.056, 0.044), "b": Vector4(0.10, 5.0, 0.30, 0.0), "seed": 61, "takes": true}, {"sides": "t", "look": "field"})
	# 빈터의 풀. 벽 밑과 울타리 가까이에 몰려 있고 가운데는 베어 내어 성기다
	for e in [[-620.0, 2150.0, DEPTHS[0], 30.0, 1.5, 11], [-900.0, 1900.0, DEPTHS[1], 24.0, 3.4, 12], [-1100.0, 1500.0, DEPTHS[3], 20.0, 4.6, 13], [-1200.0, 900.0, DEPTHS[5], 22.0, 4.0, 14], [-1900.0, 420.0, DEPTHS[7], 40.0, 1.6, 15], [-2300.0, 200.0, -2040.0, 58.0, 0.8, 16]]:
		_grass(float(e[0]), float(e[1]), FIELD, float(e[2]), float(e[3]), float(e[4]), int(e[5]))

# 풀 한 줄. 포기의 너비와 키와 사이가 자리마다 다르다. thin 이 클수록 성기다
func _grass(x0: float, x1: float, y: float, z: float, high: float, thin: float, n: int) -> void:
	var d: RandomNumberGenerator = dice(400 + n)
	var x: float = x0
	k.card(z)
	while x < x1:
		var w: float = d.randf_range(18.0, 74.0)
		var h: float = high * d.randf_range(0.45, 1.15)
		k.put(Kit.S.BLADES, Vector3(x + w * 0.5, y - h * 0.5, z), Vector3(w * 0.5, h * 0.5, 4.0), Kit.M.LEAF, {"tint": GRASS * d.randf_range(0.7, 1.2), "a": Vector4(d.randf_range(3.2, 5.4), 0.8 - z * 0.0004, d.randf_range(2.0, 8.0), 0.65)})
		x += w * d.randf_range(0.75, 1.0) + d.randf_range(0.0, 30.0) * thin
	k.uncard()

# 나무와 풀이 서는 깊이. 저마다 다른 깊이에 세우면 들판이 그 깊이마다 잘려 판이 커진다. 그림 하나하나의 깊이는 이 가운데 가장 가까운 것으로 맞춘다
const DEPTHS: Array[float] = [-345.0, -446.0, -565.0, -705.0, -870.0, -1040.0, -1240.0, -1440.0, -1740.0]

func _depth(z: float) -> float:
	var out: float = DEPTHS[0]
	for e in DEPTHS:
		if absf(e - z) < absf(out - z):
			out = e
	return out

# [x, z, 키, 기운 거리, 굵기의 배율]
const PINES: Array = [
	[-318.0, -345.0, 640.0, 20.0, 1.10], [-96.0, -372.0, 600.0, -26.0, 1.0], [62.0, -446.0, 660.0, 34.0, 1.15], [-486.0, -470.0, 620.0, 14.0, 1.0], [214.0, -560.0, 560.0, -18.0, 0.9],
	[-212.0, -590.0, 640.0, 8.0, 1.1], [-20.0, -700.0, 610.0, 30.0, 1.0], [352.0, -760.0, 520.0, 22.0, 0.95], [-640.0, -720.0, 600.0, -12.0, 1.0], [142.0, -860.0, 600.0, -28.0, 1.05],
	[-380.0, -900.0, 620.0, 16.0, 1.0], [-140.0, -1040.0, 600.0, -20.0, 1.0], [290.0, -1080.0, 540.0, 12.0, 0.9], [-860.0, -1000.0, 620.0, 10.0, 1.1], [40.0, -1240.0, 610.0, 24.0, 1.0],
	[-560.0, -1240.0, 600.0, -14.0, 1.0], [430.0, -1330.0, 480.0, 18.0, 0.9], [-300.0, -1440.0, 620.0, 8.0, 1.0], [180.0, -1560.0, 560.0, -16.0, 1.0], [-1020.0, -1420.0, 600.0, 12.0, 1.0],
	[-760.0, -1700.0, 620.0, 10.0, 1.1], [-60.0, -1740.0, 580.0, 12.0, 1.0], [-460.0, -1820.0, 600.0, -10.0, 1.0],
]

func _forest() -> void:
	k.zone = "wood"
	for i in PINES.size():
		var e: Array = PINES[i]
		_pine(float(e[0]), _depth(float(e[1])), float(e[2]), float(e[3]), float(e[4]), i + 1)
	var d: RandomNumberGenerator = dice(77)
	for e in [[-250.0, -352.0, 60.0, 26.0], [-20.0, -410.0, 44.0, 18.0], [150.0, -420.0, 70.0, 30.0], [262.0, -540.0, 54.0, 24.0], [-420.0, -500.0, 80.0, 34.0], [-110.0, -640.0, 70.0, 30.0]]:      # 나무 밑의 덤불
		k.card(_depth(float(e[1])))
		for i in 3:
			var w: float = float(e[2]) * d.randf_range(0.45, 0.8)
			k.put(Kit.S.BUSH, Vector3(float(e[0]) + (float(i) - 1.0) * float(e[2]) * 0.7, FIELD - float(e[3]) * d.randf_range(0.2, 0.5), _depth(float(e[1]))), Vector3(w, float(e[3]) * d.randf_range(0.6, 1.0), 20.0), Kit.M.LEAF, {"tint": PINE * d.randf_range(0.9, 1.4), "a": Vector4(10.0, 7.0, 0.2, 6.0)})
		k.uncard()

# 소나무 한 그루. 줄기가 두어 번 꺾이고, 가지는 위쪽에만 있고, 잎은 가지 끝마다 납작한 뭉치로 앉는다. 아래쪽에는 부러진 삭정이만 남는다
func _pine(x: float, z: float, high: float, lean: float, fat: float, n: int) -> void:
	var d: RandomNumberGenerator = dice(700 + n)
	var bark: Dictionary = {"tint": Color(0.050, 0.040, 0.032), "wear": 0.5, "b": Vector4(0.0, 1.0, 0.0, 0.2)}
	var pts: Array[Vector3] = [Vector3(x, FIELD, z)]
	for i in 5:
		var u: float = float(i + 1) / 5.0
		pts.append(Vector3(x + lean * u * u * 1.4 + d.randf_range(-0.018, 0.018) * high * (1.0 if i < 4 else 0.4), FIELD - high * u, z + d.randf_range(-6.0, 6.0)))
	var r0: float = high * 0.0150 * fat
	k.card(z)
	for i in 5:
		var a: float = r0 * lerpf(1.0, 0.26, float(i) / 5.0)
		var b: float = r0 * lerpf(1.0, 0.26, float(i + 1) / 5.0)
		k.bar(Kit.S.CONE, pts[i + 1], pts[i], a, a, Kit.M.BOARD, bark.merged({"a": Vector4(b, a, 0.0, 0.0)}))
		k.put(Kit.S.BALL, pts[i + 1], Vector3(b, b, b), Kit.M.BOARD, bark)
	for i in 5:      # 삭정이
		var u: float = d.randf_range(0.16, 0.52)
		var at: Vector3 = _on(pts, u)
		var side: float = 1.0 if d.randf() > 0.5 else -1.0
		k.bar(Kit.S.CYL, at, at + Vector3(side * d.randf_range(16.0, 46.0), d.randf_range(-16.0, 8.0), 6.0), 1.2, 1.2, Kit.M.BOARD, bark)
	var many: int = 9
	for i in many:
		var u: float = lerpf(0.50, 0.99, (float(i) + d.randf_range(0.0, 0.7)) / float(many))
		var at: Vector3 = _on(pts, u)
		var side: float = 1.0 if (i + n) % 2 == 0 else -1.0
		var long_: float = high * lerpf(0.215, 0.060, (u - 0.5) * 2.0) * d.randf_range(0.7, 1.15)
		var tip: Vector3 = at + Vector3(side * long_, -long_ * d.randf_range(0.02, 0.34), d.randf_range(-0.4, 0.4) * long_)
		k.bar(Kit.S.CONE, tip, at, r0 * 0.30, r0 * 0.30, Kit.M.BOARD, bark.merged({"a": Vector4(0.8, r0 * 0.30, 0.0, 0.0)}))
		for j in 3:
			var c: Vector3 = at.lerp(tip, lerpf(0.42, 1.06, float(j) / 2.0)) + Vector3(0.0, -long_ * 0.06 * float(j), d.randf_range(-0.12, 0.12) * long_)
			var w: float = long_ * d.randf_range(0.26, 0.44)
			k.put(Kit.S.BUSH, c, Vector3(w, w * d.randf_range(0.30, 0.44), w * 0.9), Kit.M.LEAF, {"tint": PINE * d.randf_range(0.8, 1.2), "a": Vector4(9.0, 6.0, 0.22, 6.0)})
	k.uncard()

func _on(pts: Array[Vector3], u: float) -> Vector3:
	var t: float = clampf(u, 0.0, 0.9999) * float(pts.size() - 1)
	return pts[int(t)].lerp(pts[int(t) + 1], t - floorf(t))

# ── 외벽 ────────────────────────────────────────────────────

# 외벽의 등. [x, 세기]. 0 은 꺼진 등이다. 간격과 밝기가 고르지 않다
const WALL_LAMPS: Array = [[36.0, 420.0], [330.0, 0.0], [566.0, 560.0], [1170.0, 2600.0], [1392.0, 170.0], [1610.0, 0.0], [1790.0, 420.0], [2150.0, 2500.0], [2430.0, 260.0]]
const WATCH_AT := Vector3(742.0, 312.0, -1346.0)      # 먼 망루의 탐조등. 울타리와 외벽 사이의 빈터를 비춘다
const WATCH_TO := Vector3(286.0, 650.0, -790.0)
const CUTS: Array = [-200.0, 420.0, 1040.0, 1620.0, 2186.0, 2560.0, 2650.0]
const RIBS: Array = [-120.0, 96.0, 352.0, 590.0, 846.0, 1180.0, 1398.0, 1660.0, 1862.0, 2126.0, 2360.0, 2520.0]
const FACE: Vector4 = Vector4(170.0, 110.0, 0.9, 0.6)

func _outer_wall() -> void:
	var way := Vector3(NEAR_END.x - FAR_END.x, 0.0, NEAR_END.y - FAR_END.y).normalized()
	var out := Vector3(-way.z, 0.0, way.x)      # 벽이 바라보는 쪽
	var turn := Vector3(0.0, -rad_to_deg(atan2(way.z, way.x)), 0.0)
	var skin: Dictionary = {"tint": Parts.CONC * 0.92, "b": FACE, "seed": 37, "wear": 0.4, "r": 0.4, "takes": true}
	for i in CUTS.size() - 1:
		var a := Vector3(float(CUTS[i]), 0.0, wall_z(float(CUTS[i])))
		var b := Vector3(float(CUTS[i + 1]), 0.0, wall_z(float(CUTS[i + 1])))
		var foot: float = FIELD if float(CUTS[i + 1]) < 2190.0 else GROUND
		var half: float = (b - a).length() * 0.5
		var mid: Vector3 = (a + b) * 0.5
		k.zone = "deep" if b.z < -420.0 else "mid"
		k.fold(Vector2(b.x, b.z), Vector2(a.x, a.z), TOP - 26.0, foot)
		k.put(Kit.S.BOX, mid - out * 6.0 + Vector3(0.0, (TOP + foot) * 0.5, 0.0), Vector3(half + 1.0, (foot - TOP) * 0.5, 6.0), Kit.M.CONCRETE, skin.merged({"rot": turn}))
		k.put(Kit.S.BOX, mid - out * 6.0 + Vector3(0.0, TOP - 3.0, 0.0), Vector3(half + 1.0, 4.0, 10.0), Kit.M.CONCRETE, {"rot": turn, "tint": Parts.CONC_DARK * 0.7, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.7, "r": 0.8})
		k.put(Kit.S.COIL, mid - out * 5.0 + Vector3(0.0, TOP - 17.0, 0.0), Vector3(half, 10.0, 10.0), Kit.M.GALV, {"rot": turn, "tint": Color(0.10, 0.105, 0.105), "a": Vector4(13.0, 0.9, 0.4, 0.0), "b": Vector4(0.3, 0.0, 0.0, 0.0)})
		for x in RIBS:
			if float(x) > a.x + 10.0 and float(x) < b.x - 10.0:
				k.put(Kit.S.BOX, Vector3(float(x), (TOP + foot) * 0.5, wall_z(float(x))) + out * 1.0, Vector3(9.0, (foot - TOP) * 0.5 - 0.2, 5.0), Kit.M.CONCRETE, {"rot": turn, "tint": Parts.CONC * 0.74, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.5, "r": 1.0, "takes": true})
		k.unfold()
	# 길과 나란한 벽. 출입구와 정문이 여기에 있다
	k.zone = "near"
	_low_wall(NEAR_END.x, HIGH.x, [2694.0, 2822.0, 2917.0, 3004.0])
	_low_wall(NEXT.y, PAST, [5348.0, 5447.0, 5583.0, 5652.0])
	for e in WALL_LAMPS:
		_wall_lamp(float(e[0]), float(e[1]), out)
	_far_post(760.0, 0.46, false)
	_far_post(1960.0, 0.52, true)

# 길과 나란한 낮은 벽 한 토막. posts 는 철조망을 잡는 말뚝의 자리다
func _low_wall(x0: float, x1: float, posts: Array) -> void:
	st.wall_with(x0, x1, TOP, GROUND, NEAR_END.y, Kit.M.CONCRETE, st.skin(Parts.CONC * 0.92, FACE), [], 14.0)
	k.block(Vector3(x0, TOP - 7.0, NEAR_END.y - 16.0), Vector3(x1, TOP + 1.0, NEAR_END.y + 4.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.7, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.7, "r": 0.8})
	_wire(x0, x1, TOP, posts)

# 벽 위에 감아 놓은 철조망. top 은 벽의 윗선이다. 앞에서 곧바로 보이므로 감긴 철사 하나(COIL)로 지으면 톱니로 보인다. 그래서 비스듬히 기운 고리를 하나씩 겹쳐 놓는다
func _wire(x0: float, x1: float, top: float, posts: Array) -> void:
	var wire: Dictionary = {"tint": Color(0.10, 0.105, 0.105), "b": Vector4(0.3, 0.0, 0.0, 0.0)}
	var mid_: float = NEAR_END.y - 5.0
	var d: RandomNumberGenerator = dice(61 if x0 == NEAR_END.x else int(x0))
	k.card(mid_)
	var x: float = x0 + 4.0
	while x < x1 - 6.0:
		var lean: float = d.randf_range(20.0, 44.0) * (1.0 if d.randf() > 0.24 else -1.0)
		var r: float = d.randf_range(9.4, 11.4)
		k.put(Kit.S.TUBE, Vector3(x, top - 6.5 - r, mid_), Vector3(r, 0.75, r), Kit.M.GALV, wire.merged({"quat": Quaternion(Vector3.UP, deg_to_rad(lean)) * Quaternion(Vector3.FORWARD, PI * 0.5 + d.randf_range(-0.10, 0.10)), "a": Vector4(1.5, 0.0, 0.0, 0.0)}))
		x += d.randf_range(5.6, 10.4)
	k.bar(Kit.S.CYL, Vector3(x0, top - 17.0, mid_), Vector3(x1 - 2.0, top - 16.0, mid_), 0.6, 0.6, Kit.M.GALV, wire)
	for e in posts:      # 고리를 꿴 철선과 그것을 잡는 말뚝
		k.bar(Kit.S.CYL, Vector3(float(e), top - 29.0, mid_), Vector3(float(e), top, mid_), 1.1, 1.1, Kit.M.PAINT, {"tint": st.DEEP})
	k.uncard()

# 벽에 붙은 등 하나. 갓이 앞을 가려 빛이 벽과 땅으로만 떨어진다
func _wall_lamp(x: float, power: float, out: Vector3) -> void:
	var at := Vector3(x, 456.0, wall_z(x)) + out * 9.0
	k.zone = "deep" if at.z < -420.0 else "mid"
	k.card(at.z)
	k.block(at + Vector3(-9.0, -7.0, -8.0), at + Vector3(9.0, -2.0, 6.0), Kit.M.PAINT, {"tint": st.DARK, "wear": 0.4, "r": 1.0})
	st.lens(at + Vector3(0.0, -1.2, 0.0), Vector3(8.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.0), Vector3(out.x * 0.24, 1.0, out.z * 0.24), power, {"group": G.WALL, "inner": 40.0, "outer": 84.0, "shine": 7.0 if power > 1000.0 else 3.0})
	if power > 0.0:      # 유리의 앞 테두리. 멀리서도 등이 점으로 보인다
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.block(at + Vector3(-8.0, -2.2, 5.0), at + Vector3(8.0, 1.6, 6.4), Kit.M.LAMP, {"tint": st.GLASS, "b": Vector4(7.0 if power > 1000.0 else 2.6, 0.0, 0.0, 0.0)})
		k.kind = keep
	k.uncard()

# 외벽에 올라앉은 먼 망루. 창이 둘러 있고 속에 불이 켜져 있다. manned 면 창에 사람의 윤곽이 선다
func _far_post(x: float, lit: float, manned: bool) -> void:
	var z: float = wall_z(x) - 14.0
	k.zone = "deep"
	k.solid(Vector3(x - 30.0, 388.0, z - 82.0), Vector3(x + 30.0, FIELD, z - 22.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.5, "r": 1.0}, {"sides": "lr"})
	# 바닥판, 벽, 지붕의 너비가 서로 달라 덩어리를 따로 연다. 하나로 묶으면 옆면 그림이 어느 것에도 닿지 않아 옆에서 볼 때 벽이 통째로 빠진다
	k.solid(Vector3(x - 54.0, 382.0, z - 88.0), Vector3(x + 54.0, 390.0, z + 16.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "b": Vector4(0.0, 0.0, 0.9, 0.7)}, {"sides": "lr"})
	k.mass(Vector3(x - 44.0, 336.0, z - 78.0), Vector3(x + 44.0, 383.0, z + 8.0), {"sides": "lr"})
	k.block(Vector3(x - 44.0, 366.0, z - 78.0), Vector3(x + 44.0, 383.0, z + 8.0), Kit.M.PAINT, {"tint": Color(0.10, 0.11, 0.11), "wear": 0.5})
	k.block(Vector3(x - 42.0, 338.0, z - 76.0), Vector3(x + 42.0, 367.0, z + 6.0), Kit.M.PANE, {"tint": Color(1.0, 0.60, 0.26), "b": Vector4(lit, 0.0, 0.3, 1.0)})
	for e in [-43.0, -15.0, 17.0, 43.0]:
		k.block(Vector3(x + float(e) - 1.6, 336.0, z + 4.0), Vector3(x + float(e) + 1.6, 368.0, z + 8.0), Kit.M.PAINT, {"tint": st.DEEP})
	if manned:
		k.put(Kit.S.BALL, Vector3(x + 2.0, 349.0, z + 7.0), Vector3(3.4, 4.2, 1.0), Kit.M.PLAIN, st.HOLE)
		k.put(Kit.S.BOX, Vector3(x + 2.0, 361.0, z + 7.0), Vector3(7.4, 7.6, 1.0), Kit.M.PLAIN, st.HOLE.merged({"r": 3.0}, true))
	k.close()
	k.solid(Vector3(x - 54.0, 326.0, z - 88.0), Vector3(x + 54.0, 337.0, z + 16.0), Kit.M.PAINT, {"tint": Color(0.050, 0.054, 0.054), "wear": 0.5}, {"sides": "lrt"})
	k.rect_light(Vector3(x, 352.0, z + 17.0), Vector3(36.0, 0.0, 0.0), Vector3(0.0, 12.0, 0.0), Vector3(0.0, 0.7, 1.0), st.AMBER, 7.0, 50.0, 86.0, G.WALL)
	k.card(z)
	k.bar(Kit.S.BOX, Vector3(x + 26.0, 326.0, z - 30.0), Vector3(x + 26.0, 280.0, z - 30.0), 1.2, 1.2, Kit.M.PAINT, {"tint": st.DEEP})
	if not manned:      # 탐조등을 다는 멍에
		k.put(Kit.S.CYL, Vector3(x - 18.0, 313.0, z + 2.0), Vector3(8.0, 7.0, 8.0), Kit.M.PAINT, {"rot": Vector3(62.0, 0.0, 34.0), "tint": st.DEEP, "wear": 0.4})
		k.bar(Kit.S.BOX, Vector3(x - 18.0, 326.0, z - 2.0), Vector3(x - 18.0, 313.0, z - 2.0), 1.8, 1.8, Kit.M.PAINT, {"tint": st.DEEP})
	k.uncard()

# ── 정문 너머의 안마당 ──────────────────────────────────────

func _yard() -> void:
	# 안마당의 땅. 정문으로 들여다보이고, 높이 뛰면 외벽 너머로 내려다보인다. 울타리 쪽 빈터보다 50px 높으므로 벽보다 뒤에만 깐다
	k.zone = "back"
	k.mass(Vector3(1240.0, GROUND + 0.6, -1790.0), Vector3(7300.0, GROUND + 4.0, VERGE), {"sides": "t", "look": "yard"})
	for e in [[1240.0, -1790.0, -1130.0], [1720.0, -1140.0, -800.0], [2700.0, -810.0, VERGE]]:
		k.block(Vector3(float(e[0]), GROUND + 0.6, float(e[1])), Vector3(7300.0, GROUND + 4.0, float(e[2])), Kit.M.ASPHALT, {"tint": Color(0.074, 0.074, 0.076), "b": Vector4(0.7, 0.6, 0.4, 0.0), "seed": 25, "r": 0.0, "wear": 0.0, "takes": true})
	k.close()
	# 벽 앞의 포장. 길의 뒤 끝과 가까운 외벽 사이를 메운다
	k.zone = "mid"
	k.solid(Vector3(2186.0, GROUND - 1.4, wall_z(2186.0)), Vector3(2198.0, FIELD, VERGE), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(120.0, 200.0, 1.0, 0.9), "seed": 26, "r": 1.0, "takes": true}, {"sides": "tl", "look": "yard"})      # 낮은 빈터와 만나는 축대. 센 벽등 바로 밑이라 어두운 콘크리트로 한다
	k.solid(Vector3(2198.0, GROUND + 0.6, -580.0), Vector3(2700.0, GROUND + 4.0, VERGE), Kit.M.GRAVEL, {"tint": Color(0.092, 0.080, 0.064), "b": Vector4(0.7, 4.6, 0.3, 0.0), "seed": 22, "takes": true}, {"sides": "t", "look": "yard"})
	k.zone = "deep"
	_vat(5900.0, -1060.0, 150.0, 276.0, 62.0)
	_vat(4560.0, -1240.0, 176.0, 176.0, -74.0)      # 높은 벽을 지나면 보이는 큰 탱크
	st.lamp_post(5684.0, GROUND, -760.0, 1.0, {"h": 220.0, "arm": 62.0, "power": 900.0, "group": G.YARD})
	k.rect_light(Vector3(5750.0, 384.0, -764.0), Vector3(14.0, 0.0, 0.0), Vector3(0.0, 0.0, 6.0), Vector3(0.42, 0.72, -0.55), st.AMBER, 760.0, 34.0, 82.0, G.YARD)

# 안마당의 저장 탱크. top 은 몸통의 윗선, step 은 앞에 붙은 사다리의 자리(가운데에서 왼쪽으로 잰 거리)다
func _vat(x: float, z: float, r: float, top: float, step: float) -> void:
	var half: float = (GROUND - top) * 0.5
	var at := Vector3(x, GROUND - half, z)
	k.card(z + r - 1.0)      # 몸통의 가장 앞. 가운데 깊이로 적으면 그 앞의 땅이 나중에 그려져 둥근 밑동을 덮는다
	k.put(Kit.S.CYL, at, Vector3(r, half, r), Kit.M.PAINT, {"tint": Color(0.20, 0.205, 0.20), "wear": 0.5, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CONE, Vector3(x, top - 10.0, z), Vector3(r, 11.0, r), Kit.M.PAINT, {"tint": Color(0.17, 0.175, 0.17), "a": Vector4(14.0, r, 0.0, 0.0)})
	for u in [0.074, 0.296, 0.648]:      # 겹쳐 댄 판의 이음과 바람막이 띠
		k.put(Kit.S.TUBE, Vector3(x, lerpf(top, GROUND, float(u)), z), Vector3(r + 2.4, 1.8, r + 2.4), Kit.M.PAINT, {"tint": Color(0.10, 0.105, 0.10), "a": Vector4(3.0, 0.0, 0.0, 0.0)})
	k.uncard()
	k.card(z + r + 6.0)
	k.put(Kit.S.LADDER, Vector3(x - step, GROUND - half - 8.0, z + r - 4.0), Vector3(9.0, half + 2.0, 2.0), Kit.M.PAINT, {"tint": st.DEEP, "a": Vector4(14.0, 1.6, 0.0, 0.0)})
	k.uncard()

# ── 길 ──────────────────────────────────────────────────────

func _road() -> void:
	floor_ = k.mass(Vector3(LEFT, GROUND, VERGE), Vector3(RIGHT, GROUND + 13.0, EDGE), {"sides": "t", "look": "floor"})
	k.block(Vector3(LEFT, GROUND, -236.0), Vector3(RIGHT, GROUND + 9.0, EDGE - 7.0), Kit.M.ASPHALT, {"tint": Color(0.074, 0.074, 0.076), "b": Vector4(0.55, 0.65, 0.40, 0.0), "seed": 21, "r": 0.6, "takes": true})
	k.block(Vector3(LEFT, GROUND + 0.7, VERGE), Vector3(RIGHT, GROUND + 9.0, -236.0), Kit.M.GRAVEL, {"tint": Color(0.092, 0.080, 0.064), "b": Vector4(0.7, 4.6, 0.3, 0.0), "seed": 22, "takes": true})
	var d: RandomNumberGenerator = dice(3)
	var x: float = LEFT
	while x < RIGHT - 1.0:      # 경계석
		var to: float = minf(x + d.randf_range(30.0, 37.0), RIGHT)
		k.block(Vector3(x + 0.35, GROUND + d.randf_range(0.0, 0.5), EDGE - 7.0), Vector3(to - 0.35, GROUND + 13.0, EDGE), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * d.randf_range(0.70, 0.95), "r": 1.2, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.6, 0.7)})
		x = to
	st.lip(LEFT, RIGHT, GROUND - 0.15, 3.0, EDGE + 0.25, 0.14)
	k.close()

func _fence() -> void:
	st.fence(-160.0, 2196.0, GROUND, FENCE, {"posts": [-160.0, -18.0, 158.0, 288.0, 452.0, 604.0, 786.0, 905.0, 1084.0, 1210.0, 1396.0, 1540.0, 1702.0, 1822.0, 2004.0, 2196.0], "lean": 6, "coil": false})
	var far: float = wall_z(2196.0) + 6.0      # 길이 외벽에 가까워지는 데서 꺾여 벽에 붙는다
	var half: float = (FENCE - far) * 0.5
	var metal: Dictionary = {"tint": Color(0.115, 0.122, 0.122), "b": Vector4(0.35, 0.0, 0.0, 0.0)}
	st._plane(Vector2(2196.0, FENCE), Vector2(2196.0, far), GROUND - 80.0, GROUND + 2.0)
	k.put(Kit.S.NET, Vector3(2196.0, GROUND - 38.5, FENCE - half), Vector3(half, 37.5, 2.2), Kit.M.GALV, {"rot": Vector3(0.0, 90.0, 0.0), "tint": Color(0.104, 0.110, 0.110), "a": Vector4(6.4, 0.46, 0.0, 0.0), "b": Vector4(0.30, 0.0, 0.0, 0.0)})
	for e in [FENCE - half * 0.9, far + 4.0]:
		k.bar(Kit.S.CYL, Vector3(2196.0, GROUND - 77.0, float(e)), Vector3(2196.0, GROUND, float(e)), 1.6, 1.6, Kit.M.GALV, metal)
	k.bar(Kit.S.CYL, Vector3(2196.0, GROUND - 77.0, FENCE), Vector3(2196.0, GROUND - 77.0, far), 1.2, 1.2, Kit.M.GALV, metal)
	k.unfold()
	_grass(-520.0, 2190.0, GROUND + 0.6, FENCE - 9.0, 21.0, 2.2, 21)
	_grass(-520.0, 2190.0, GROUND + 0.6, FENCE + 5.0, 13.0, 4.4, 22)
	# 시설의 이름판. 철망에 철사로 매어 놓았다
	k.card(FENCE + 5.0)
	k.block(Vector3(296.0, 531.0, FENCE + 3.4), Vector3(382.0, 579.0, FENCE + 5.0), Kit.M.PAINT, {"tint": Color(0.235, 0.232, 0.216), "wear": 0.5, "r": 0.3, "b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": true})
	k.uncard()
	k.mark(Kit.K.STRIPE, Vector3(339.0, 535.4, FENCE + 5.0), Vector2(43.0, 4.6), Kit.F.WALL, Color(0.035, 0.040, 0.042), 0.85)
	k.letters("silo", Vector3(338.0, 552.0, FENCE + 5.0), 16.0, Kit.F.WALL, Color(0.030, 0.034, 0.036), 0.85)
	k.letters("num", Vector3(364.0, 570.5, FENCE + 5.0), 9.0, Kit.F.WALL, Color(0.030, 0.034, 0.036), 0.80)
	k.mark(Kit.K.RUN, Vector3(306.0, 551.0, FENCE + 5.0), Vector2(9.0, 26.0), Kit.F.WALL, Color(0.090, 0.050, 0.028), 0.6, Vector4(3.0, 0.0, 0.0, 0.0))

# ── 발판을 받치는 것들 ──────────────────────────────────────

# 애자 하나. at 은 가로대의 윗면이고, 전선을 매는 자리를 돌려준다
func _insulator(at: Vector3) -> Vector3:
	st.post(at.x, at.y - 4.0, at.y + 1.0, at.z, 0.8, st.DARK)
	for i in 2:
		var r: float = 3.2 - 0.6 * float(i)
		k.put(Kit.S.CONE, at - Vector3(0.0, 5.0 + 3.6 * float(i), 0.0), Vector3(r, 1.6, r), Kit.M.PAINT, CLAY.merged({"a": Vector4(1.4, r, 0.0, 0.0)}))
	k.put(Kit.S.BALL, at - Vector3(0.0, 11.0, 0.0), Vector3(1.8, 1.6, 1.8), Kit.M.PAINT, CLAY)
	return at - Vector3(0.0, 11.4, 0.0)

# 기둥에 올린 변압기 한 대. y 는 단의 윗면이다. 몸통 앞에 기름을 식히는 관이 둘러 있다. 위 단자의 자리를 돌려준다
func _transformer(x: float, y: float, z: float, r: float, h: float, tint: Color) -> Vector3:
	k.card(z)
	k.put(Kit.S.CYL, Vector3(x, y - h * 0.5 - 3.0, z), Vector3(r, h * 0.5, r), Kit.M.PAINT, {"tint": tint, "wear": 0.6, "r": 1.4, "b": Vector4(1.0, 0.0, 0.0, 1.0)})
	k.put(Kit.S.CYL, Vector3(x, y - 2.0, z), Vector3(r * 0.86, 2.2, r * 0.86), Kit.M.PAINT, {"tint": st.DEEP, "wear": 0.6})
	k.put(Kit.S.CYL, Vector3(x, y - h - 3.6, z), Vector3(r + 1.2, 1.5, r + 1.2), Kit.M.PAINT, {"tint": st.DARK, "wear": 0.6})
	k.put(Kit.S.CONE, Vector3(x, y - h - 6.6, z), Vector3(r, 1.8, r), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.5, "a": Vector4(r * 0.4, r, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	for e in [-64.0, -38.0, -13.0, 12.0, 38.0, 64.0]:
		var a: float = deg_to_rad(float(e))
		var at := Vector3(x + sin(a) * (r + 3.2), 0.0, z + cos(a) * (r + 3.2))
		st.post(at.x, y - h + 4.0, y - 9.0, at.z, 1.3, tint * 0.9)
		for q in [y - h + 4.0, y - 9.0]:
			st.rod(Vector3(at.x, float(q), at.z), Vector3(x + sin(a) * (r - 1.0), float(q), z + cos(a) * (r - 1.0)), 1.3, tint * 0.9)
	for t in [-0.46, 0.46]:
		st.post(x + r * float(t), y - h - 17.0, y - h - 6.0, z, 1.0, st.DARK)
		for i in 3:
			k.put(Kit.S.CONE, Vector3(x + r * float(t), y - h - 8.6 - 3.0 * float(i), z), Vector3(2.7 - 0.4 * float(i), 1.3, 2.7 - 0.4 * float(i)), Kit.M.PAINT, CLAY.merged({"a": Vector4(1.2, 2.7 - 0.4 * float(i), 0.0, 0.0)}))
	k.uncard()
	return Vector3(x - r * 0.46, y - h - 17.0, z)

# 전신주 둘에 걸친 변압기 단. 왼쪽 밖에서 온 전선이 여기를 거쳐 외벽으로 건너간다
func _power() -> void:
	var d: Vector3 = D[0]
	var z: float = -36.0
	var l: float = d.x + 22.0
	var r: float = d.y - 26.0
	st._deck(d.x, d.y, d.z, -72.0, 6.4, {})
	var was: int = k._p.size()
	for e in [[l, 224.0, 2.0, 6.9], [r, 230.0, -3.0, 6.3]]:
		var x: float = e[0]
		var wide: float = e[3]
		var top := Vector3(x + float(e[2]), float(e[1]), z)
		k.bar(Kit.S.CONE, top, Vector3(x, GROUND, z), wide, wide, Kit.M.BOARD, WOODEN.merged({"a": Vector4(4.4, wide, 0.0, 0.0)}))
		k.put(Kit.S.CONE, top - Vector3(0.0, 1.2, 0.0), Vector3(5.0, 1.5, 5.0), Kit.M.PAINT, {"tint": Parts.ZINC * 0.35, "a": Vector4(0.8, 5.0, 0.0, 0.0)})
		k.put(Kit.S.CYL, Vector3(x, GROUND, z), Vector3(wide + 6.0, 2.6, wide + 6.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "b": Vector4(0.0, 0.0, 0.8, 0.8), "r": 1.0})
		for i in 5:      # 오르는 못
			var side: float = 1.0 if i % 2 == 0 else -1.0
			st.rod(Vector3(x + wide * 0.7 * side, 446.0 - 26.0 * float(i), z + 1.0), Vector3(x + (wide + 5.0) * side, 446.0 - 26.0 * float(i), z + 1.6), 0.8, st.DARK)
		# 단을 받치는 빗대와 기둥을 문 띠쇠
		for t in [-1.0, 1.0]:
			st.bar(Vector3(x + 4.0 * float(t), 546.0, z + 5.0), Vector3(clampf(x + 44.0 * float(t), d.x + 5.0, d.y - 5.0), 484.0, z + 9.0), 2.0, 1.2, st.DARK)
		st.rod(Vector3(x, 543.0, z), Vector3(x, 549.0, z), wide + 0.9, st.DEEP)
	for q in [z + 10.0, z - 12.0]:      # 기둥 앞뒤에 물린 받침보
		k.bar(Kit.S.CHANNEL, Vector3(d.x + 4.0, 481.0, float(q)), Vector3(d.y - 4.0, 481.0, float(q)), 5.0, 2.6, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.62, "a": Vector4(1.0, 0.0, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	# 위 가로대와 애자 셋, 그 밑의 가로대와 차단기 셋
	k.block(Vector3(l - 34.0, 243.0, z + 5.4), Vector3(r + 36.0, 248.6, z + 9.4), Kit.M.BOARD, WOODEN)
	k.block(Vector3(l - 6.0, 298.0, z + 5.4), Vector3(r + 8.0, 302.6, z + 8.8), Kit.M.BOARD, WOODEN)
	for x in [l, r]:
		for t in [-1.0, 1.0]:
			st.bar(Vector3(float(x) + 2.0 * float(t), 268.0, z + 6.4), Vector3(float(x) + 25.0 * float(t), 248.0, z + 9.8), 1.4, 0.5, st.DARK)
	var tops: Array = []
	for x in [l - 26.0, (l + r) * 0.5 + 3.0, r + 27.0]:
		tops.append(_insulator(Vector3(float(x), 243.0, z + 7.4)))
	st.settle(was)
	var cans: Array = [_transformer(d.x + 62.0, d.z, -50.0, 13.6, 41.0, Color(0.112, 0.122, 0.122)), _transformer(d.x + 101.0, d.z, -50.0, 15.4, 48.0, Color(0.128, 0.128, 0.118)), _transformer(d.x + 143.0, d.z, -50.0, 13.0, 39.0, Color(0.100, 0.112, 0.116))]
	was = k._p.size()
	k.card(z + 9.0)
	for i in 3:
		var can: Vector3 = cans[i]
		var cx: float = can.x + 4.0
		k.bar(Kit.S.CYL, Vector3(cx - 3.0, 303.0, z + 9.0), Vector3(cx + 2.0, 320.0, z + 9.0), 1.9, 1.9, Kit.M.PAINT, CLAY)
		k.bar(Kit.S.CYL, Vector3(cx - 7.0, 304.0, z + 9.0), Vector3(cx - 1.0, 323.0, z + 9.0), 0.9, 0.9, Kit.M.PAINT, {"tint": Parts.CONC * 0.5, "wear": 0.2})
		p.sag(Vector3((tops[i] as Vector3).x, 244.0, z + 9.0), Vector3(cx - 7.0, 304.0, z + 9.0), 9.0, 0.7)
		p.sag(Vector3(cx - 1.0, 323.0, z + 9.0), Vector3(can.x, can.y, z + 9.0), 7.0, 0.7)
	k.uncard()
	# 기둥을 타고 내려가 땅속으로 들어가는 전선관과, 그 옆의 개폐기 상자
	st.run([Vector3(d.x + 46.0, 452.0, z + 8.0), Vector3(l + 9.0, 452.0, z + 8.0), Vector3(l + 9.0, GROUND, z + 8.0)], 2.3, {"tint": Parts.ZINC * 0.5, "mat": Kit.M.GALV, "bend": 9.0})
	for y in [506.0, 566.0]:
		st.rod(Vector3(l, float(y) - 1.0, z + 1.6), Vector3(l, float(y) + 1.0, z + 1.6), 9.4, st.DEEP)
	p.plate(Vector3(r - 11.0, 528.0, z + 6.0), Vector3(r + 9.0, 558.0, z + 15.0), Color(0.120, 0.128, 0.126), 0.6)
	p.plate(Vector3(r - 9.4, 530.0, z + 14.6), Vector3(r + 7.4, 556.0, z + 15.8), Color(0.132, 0.140, 0.136), 0.6)
	st.post(r + 4.6, 541.0, 546.0, z + 16.6, 0.8, Parts.BARE * 0.6, Kit.M.STEEL)
	st.run([Vector3(r - 2.0, 558.0, z + 9.0), Vector3(r - 2.0, GROUND, z + 9.0)], 1.6, {"tint": Parts.ZINC * 0.45, "mat": Kit.M.GALV})
	st.settle(was)
	for i in 3:
		p.sag(Vector3(-460.0, 224.0 + 5.0 * float(i), z + 7.4), tops[i], 30.0 + 3.0 * float(i), 0.75)
		p.sag(tops[i], Vector3(1030.0 + 15.0 * float(i), 412.0, wall_z(1046.0) + 4.0), 40.0 + 5.0 * float(i), 0.95)
	# 외벽 위에서 전선을 받는 까치발
	k.zone = "deep"
	k.card(wall_z(1046.0) + 6.0)
	for i in 3:
		st.post(1030.0 + 15.0 * float(i), 412.0, 436.0, wall_z(1046.0) + 4.0, 2.2, st.DARK)
	k.block(Vector3(1022.0, 424.0, wall_z(1046.0)), Vector3(1068.0, 429.0, wall_z(1046.0) + 6.0), Kit.M.PAINT, {"tint": st.DARK})
	k.uncard()
	k.zone = "near"
	_grass(d.x - 6.0, d.x + 60.0, GROUND, z - 16.0, 14.0, 1.0, 31)
	_grass(d.y - 44.0, d.y + 14.0, GROUND, z - 16.0, 11.0, 1.0, 32)

# 순찰차를 세워 두는 함석 지붕. 빛이 들지 않아 숨기 좋다
func _shelter() -> void:
	var d: Vector3 = D[1]
	var back: float = -200.0
	k.mass(Vector3(d.x, d.z, back), Vector3(d.y, d.z + 9.0, 6.4), {"sides": "tlr", "hollow": true, "tol": 6.0})      # 골함석의 골은 윗면에서 3.5px 깊다. 담는 깊이가 기본값(3px)이면 골마다 뚫려 뒤가 비친다
	var n: int = 6
	for i in n:
		var w: float = (d.y - d.x) / float(n)
		k.put(Kit.S.WAVE, Vector3(d.x + w * (float(i) + 0.5), d.z + 2.0, (back + 5.0) * 0.5), Vector3(w * 0.5 + 0.8, (5.0 - back) * 0.5, 1.5), Kit.M.TIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.098, 0.106, 0.106) * [1.0, 0.86, 1.12, 0.94, 0.80, 1.05][i], "a": Vector4(7.4, 1.5, 0.0, 0.0), "b": Vector4(w + 2.0, 210.0, [0.4, 0.75, 0.3, 0.55, 0.85, 0.5][i], 0.0), "seed": 130 + i, "takes": false})
	p.plate(Vector3(d.x, d.z + 1.2, 3.6), Vector3(d.y, d.z + 9.0, 5.4), st.DARK, 0.6)
	for x in [d.x, d.y - 2.0]:
		p.plate(Vector3(float(x), d.z + 1.2, back), Vector3(float(x) + 2.0, d.z + 9.0, 5.0), st.DARK, 0.6)
	st.lip(d.x, d.y, d.z, 3.6, 6.4)
	k.close()
	var was: int = k._p.size()
	for x in [d.x + 10.0, d.y - 10.0]:
		var t: float = 1.0 if float(x) < d.x + 50.0 else -1.0
		for z in [-12.0, back + 12.0]:
			p.beam(Vector3(float(x), d.z + 8.0, float(z)), Vector3(float(x), GROUND, float(z)), 5.0, 5.0, st.DARK, 0.6, 90.0, 1.1, 1.3)
			st.base(Vector3(float(x), GROUND, float(z)), 8.0, st.DEEP)
		st.bar(Vector3(float(x) + 2.0 * t, 500.0, -12.0), Vector3(float(x) + 32.0 * t, d.z + 9.0, -12.0), 1.8, 1.8, st.DARK)
	k.bar(Kit.S.CHANNEL, Vector3(d.x + 4.0, d.z + 12.0, -12.0), Vector3(d.y - 4.0, d.z + 12.0, -12.0), 3.4, 2.2, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.6, "a": Vector4(1.0, 0.0, 0.0, 0.0)})
	st.settle(was)
	st.truck(1108.0, GROUND, -118.0, -1.0, {"long": 186.0, "on": true, "dust": 0.6, "tint": Color(0.150, 0.165, 0.162), "box": Color(0.190, 0.186, 0.170)})
	for z in [-141.0, -95.0]:
		k.rect_light(Vector3(1008.0, 570.0, float(z)), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 3.6, 0.0), Vector3(-1.0, 0.085, -0.13), Color(1.0, 0.70, 0.42), 16000.0, 7.0, 25.0, G.HEAD)

# 저격수가 선 망루. 낮은 철제 다리 위에 불 켜진 칸이 있고, 그 지붕이 또 하나의 발판이다
func _post() -> void:
	var d: Vector3 = D[3]
	var r: Vector3 = D[2]
	st._deck(d.x, d.y, d.z, -108.0, 6.4, {})
	var was: int = k._p.size()
	var a: float = d.x + 13.0
	var b: float = d.y - 13.0
	for x in [a, b]:
		var t: float = 1.0 if float(x) == a else -1.0
		for z in [-14.0, -98.0]:
			p.beam(Vector3(float(x), d.z + 6.0, float(z)), Vector3(float(x), GROUND - 6.0, float(z)), 6.4, 6.4, st.DARK, 0.62, 90.0, 1.3, 1.5)
			k.block(Vector3(float(x) - 12.0, GROUND - 7.0, float(z) - 12.0), Vector3(float(x) + 12.0, GROUND, float(z) + 12.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(0.0, 0.0, 0.8, 0.8), "r": 1.4})
			st.bar(Vector3(float(x) + 3.0 * t, 510.0, float(z)), Vector3(float(x) + 38.0 * t, d.z + 8.0, float(z)), 2.2, 2.2, st.DARK)
	for e in [[a, 586.0, b, 484.0], [b, 586.0, a, 484.0]]:      # 뒤쪽 다리 사이의 엇갈린 버팀
		st.bar(Vector3(float(e[0]), float(e[1]), -102.0), Vector3(float(e[2]), float(e[3]), -102.0), 1.6, 1.6, st.DEEP)
	k.bar(Kit.S.HBEAM, Vector3(d.x + 4.0, d.z + 11.0, -14.0), Vector3(d.y - 4.0, d.z + 11.0, -14.0), 4.6, 4.6, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.6, "a": Vector4(1.2, 1.4, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	p.ladder(b - 20.0, d.z - 34.0, GROUND, -114.0, 8.0, st.DARK)
	p.railing(r.y + 2.0, d.y - 1.0, d.z, -104.0, 35.0, 52.0, st.DEEP, 1.3, true)
	st.settle(was)
	st.booth((r.x + r.y) * 0.5, d.z, -100.0, {"w": 88.0, "h": 104.0, "d": 74.0, "power": 100.0, "spill": 16.0, "group": G.CABIN})
	st._deck(r.x, r.y, r.z, -106.0, 6.4, {"solid": true})
	was = k._p.size()
	for x in [r.x + 9.0, r.y - 9.0]:      # 앞으로 내민 지붕을 받치는 까치발
		st.bar(Vector3(float(x), r.z + 40.0, -24.0), Vector3(float(x), r.z + 9.0, 1.0), 1.8, 1.8, st.DARK)
	# 지붕 뒤쪽의 확성기와 꺼진 탐조등
	var mast := Vector3(r.x + 13.0, r.z, -94.0)
	st.post(mast.x, mast.y - 46.0, mast.y, mast.z, 1.5, st.DARK)
	st.base(mast, 5.0, st.DEEP)
	k.card(mast.z)
	k.bar(Kit.S.CONE, mast + Vector3(4.0, -40.0, 0.0), mast + Vector3(21.0, -37.0, 0.0), 6.4, 6.4, Kit.M.PAINT, {"tint": Color(0.135, 0.140, 0.136), "wear": 0.5, "a": Vector4(1.8, 6.4, 0.0, 0.0)})
	k.bar(Kit.S.CONE, mast + Vector3(-4.0, -28.0, 0.0), mast + Vector3(-17.0, -26.0, 0.0), 5.4, 5.4, Kit.M.PAINT, {"tint": Color(0.120, 0.124, 0.122), "wear": 0.5, "a": Vector4(1.8, 5.4, 0.0, 0.0)})
	k.uncard()
	var spot_ := Vector3(r.y - 22.0, r.z - 17.0, -88.0)
	k.card(spot_.z)
	st.post(spot_.x, spot_.y + 6.0, r.z, spot_.z, 1.8, st.DARK)
	k.put(Kit.S.CYL, spot_, Vector3(9.4, 7.6, 9.4), Kit.M.PAINT, {"rot": Vector3(68.0, 0.0, -38.0), "tint": Color(0.090, 0.096, 0.096), "wear": 0.6})
	k.put(Kit.S.TUBE, spot_, Vector3(11.4, 1.2, 11.4), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": st.DARK, "a": Vector4(1.6, 0.0, 0.0, 0.0)})
	k.uncard()
	st.settle(was)
	dr.sandbags(d.y - 74.0, d.z, -82.0, 3, 2, {"deep": 1})
	dr.sandbags(a + 24.0, GROUND, -66.0, 4, 3)

# 외벽을 넘어온 관들의 다리. 관은 벽을 뚫고 나와 길가에서 땅속으로 내려간다. 발판은 그 꺾인 자리를 살피는 단이다
func _pipes() -> void:
	var d: Vector3 = D[4]
	st._deck(d.x, d.y, d.z, -86.0, 6.4, {})
	# 땅에서 올라와 밸브를 지나 다시 땅으로 들어가는 관 둘. 벽 쪽으로 꺾으면 앞뒤로 뻗은 몸통이 구워지지 않아, 옆에서 볼 때 이음 테만 공중에 뜬다
	for e in [[d.x + 27.0, d.x + 134.0, 474.0, 13.0, Color(0.165, 0.182, 0.178)], [d.x + 58.0, d.x + 103.0, 517.0, 8.5, Color(0.200, 0.168, 0.130)]]:
		var r: float = e[3]
		var high: float = e[2]
		wt.main_pipe([Vector3(float(e[0]), GROUND, -44.0), Vector3(float(e[0]), high, -44.0), Vector3(float(e[1]), high, -44.0), Vector3(float(e[1]), GROUND, -44.0)], r, GROUND, {"tint": e[4], "joint": 96.0, "saddle": false})
		for x in [e[0], e[1]]:
			k.put(Kit.S.CYL, Vector3(float(x), GROUND - 1.8, -44.0), Vector3(r + 8.0, 1.8, r + 8.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(0.0, 0.0, 0.8, 0.8), "r": 1.4})
	var was: int = k._p.size()
	for x in [d.x + 9.0, d.y - 9.0]:
		p.beam(Vector3(float(x), d.z + 6.0, -70.0), Vector3(float(x), GROUND, -70.0), 6.0, 6.0, st.DARK, 0.62, 90.0, 1.2, 1.4)
		st.base(Vector3(float(x), GROUND, -70.0), 9.0, st.DEEP)
		st.bar(Vector3(float(x), d.z + 38.0, -70.0), Vector3(float(x), d.z + 9.0, 0.0), 2.2, 2.2, st.DARK)      # 앞으로 내민 단을 받치는 팔
	k.bar(Kit.S.HBEAM, Vector3(d.x + 4.0, 496.0, -70.0), Vector3(d.y - 4.0, 496.0, -70.0), 5.0, 5.0, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.6, "a": Vector4(1.2, 1.4, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	st.bar(Vector3(d.x + 11.0, 590.0, -72.0), Vector3(d.y - 11.0, 496.0, -72.0), 1.6, 1.6, st.DEEP)
	p.railing(d.x + 1.0, d.y - 1.0, d.z, -82.0, 35.0, 52.0, st.DEEP, 1.3, true)
	st.settle(was)
	for e in [[d.x + 27.0, 552.0, 11.0], [d.x + 103.0, 562.0, 7.0]]:      # 잠금 손잡이. 앞으로 나온 축에 달려 있다
		var z: float = -44.0 + float(e[2]) + 12.0
		k.card(z)
		k.bar(Kit.S.CYL, Vector3(float(e[0]), float(e[1]), -44.0), Vector3(float(e[0]), float(e[1]), z), 2.2, 2.2, Kit.M.STEEL, {"tint": Parts.BARE * 0.5})
		k.put(Kit.S.SHEAVE, Vector3(float(e[0]), float(e[1]), z), Vector3(10.5, 10.5, 1.2), Kit.M.PAINT, {"tint": Color(0.150, 0.050, 0.034), "wear": 0.62, "a": Vector4(2.0, 0.8, 2.2, 5.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})
		k.uncard()

# 경계등과 정문에 전기를 보내는 배전함
func _kiosk() -> void:
	var d: Vector3 = D[5]
	var tint := Color(0.105, 0.122, 0.114)
	var a: float = d.x + 9.0
	var b: float = d.y - 9.0
	k.solid(Vector3(a - 5.0, GROUND - 9.0, -98.0), Vector3(b + 5.0, GROUND, -10.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.66, "b": Vector4(0.0, 0.0, 0.9, 0.8), "r": 1.2}, {"sides": "tlr"})
	k.mass(Vector3(a, d.z + 6.0, -92.0), Vector3(b, GROUND - 9.0, -16.0), {"sides": "lr"})
	k.block(Vector3(a, d.z + 6.0, -92.0), Vector3(b, GROUND - 9.0, -17.0), Kit.M.PAINT, {"tint": tint, "wear": 0.55, "r": 0.8, "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
	var at: float = a + 2.4
	for e in [[27.0, true], [33.0, false], [27.0, true]]:      # 문짝 셋. 가운데 것만 넓고 계기창이 있다
		var w: float = e[0]
		p.plate(Vector3(at, d.z + 10.0, -17.4), Vector3(at + w, GROUND - 12.0, -15.6), tint * 1.12, 0.58)
		if bool(e[1]):
			for q in [[d.z + 16.0, d.z + 30.0], [GROUND - 34.0, GROUND - 18.0]]:
				k.block(Vector3(at + 5.0, float(q[0]), -16.0), Vector3(at + w - 5.0, float(q[1]), -14.4), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": st.DARK, "a": Vector4(3.0, 0.6, 0.8, 0.0), "wear": 0.5})
		else:
			k.block(Vector3(at + 7.0, d.z + 18.0, -16.0), Vector3(at + w - 7.0, d.z + 32.0, -14.8), Kit.M.PANE, {"tint": Color(0.02, 0.02, 0.02), "b": Vector4(0.0, 0.0, 0.7, 1.0)})
			k.block(Vector3(at + 8.0, d.z + 40.0, -16.0), Vector3(at + w - 8.0, d.z + 52.0, -14.9), Kit.M.PAINT, {"tint": Color(0.27, 0.26, 0.235), "wear": 0.5})
		for q in [0.22, 0.80]:
			st.post(at + 0.4, lerpf(d.z + 10.0, GROUND - 12.0, float(q)) - 3.0, lerpf(d.z + 10.0, GROUND - 12.0, float(q)) + 3.0, -14.6, 1.1, st.DARK)
		st.post(at + w - 3.6, 552.0, 560.0, -14.2, 0.9, Parts.BARE * 0.6, Kit.M.STEEL)
		at += w + 1.4
	k.close()
	st._deck(d.x, d.y, d.z, -104.0, 6.4, {"solid": true})
	st.run([Vector3(b, 584.0, -40.0), Vector3(b + 9.0, 584.0, -40.0), Vector3(b + 9.0, GROUND, -40.0)], 2.2, {"tint": Parts.ZINC * 0.45, "mat": Kit.M.GALV, "bend": 6.0})

# 외벽에 붙은 보행자 출입구. 지붕이 앞으로 길게 나와 있어 그 밑이 어둡다
func _lodge() -> void:
	var d: Vector3 = D[6]
	var z: float = -62.0
	var a: float = d.x + 12.0
	var b: float = d.y - 12.0
	k.solid(Vector3(a, d.z + 6.0, NEAR_END.y), Vector3(b, GROUND, z), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.62, "b": Vector4(88.0, 66.0, 0.9, 0.7), "seed": 53, "takes": true, "r": 0.8}, {"sides": "lr"})
	st._deck(d.x, d.y, d.z, NEAR_END.y, 6.4, {"solid": true})
	st.door(b - 34.0, GROUND, z, {"power": 0.0, "w": 36.0, "h": 78.0, "tint": Color(0.110, 0.126, 0.126)})
	p.shutter(a + 22.0, a + 82.0, 506.0, 552.0, z, Color(0.120, 0.128, 0.126))
	k.block(Vector3(a + 14.0, 552.0, z - 1.0), Vector3(a + 90.0, 556.0, z + 12.0), Kit.M.PAINT, {"tint": st.DARK, "wear": 0.6, "r": 0.6})
	p.plate(Vector3(b - 72.0, 534.0, z), Vector3(b - 62.0, 552.0, z + 4.0), st.DARK * 1.4, 0.5)      # 출입 단말기
	var was: int = k._p.size()
	for x in [d.x + 8.0, d.y - 8.0]:
		st.post(float(x), d.z + 6.0, GROUND, -12.0, 3.4)
		st.base(Vector3(float(x), GROUND, -12.0), 8.0, st.DEEP)
		var t: float = 1.0 if float(x) < d.x + 50.0 else -1.0
		st.bar(Vector3(float(x) + 2.0 * t, 502.0, -12.0), Vector3(float(x) + 30.0 * t, d.z + 8.0, -12.0), 1.8, 1.8, st.DARK)
	k.bar(Kit.S.CHANNEL, Vector3(d.x + 4.0, d.z + 11.0, -12.0), Vector3(d.y - 4.0, d.z + 11.0, -12.0), 3.8, 2.4, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.6, "a": Vector4(1.0, 0.0, 0.0, 0.0)})
	st.settle(was)
	st.bulkhead(Vector3(2676.0, 486.0, NEAR_END.y), 6.0, 70.0, 44.0, {"group": G.HOUSE, "shine": 4.0})

# ── 높은 벽 밑의 길 ─────────────────────────────────────────

# 벽에서 앞으로 나온 버팀벽. [x, 너비]. 사이가 고르면 세로줄이 배경에 서므로 자리와 너비를 다르게 한다
const PIERS: Array = [[3046.0, 30.0], [3456.0, 22.0], [3712.0, 34.0], [4304.0, 24.0], [4918.0, 32.0], [5160.0, 22.0]]

# 길과 나란한 높은 벽. 앞의 것은 화면 위까지 솟고, 다음 것은 그보다 낮아 안마당의 탱크와 시설이 넘어다보인다
func _high_wall() -> void:
	var z: float = NEAR_END.y
	for e in [[HIGH, 0.84, 38], [NEXT, 0.92, 39]]:
		var w: Vector3 = e[0]
		st.wall_with(w.x, w.y, w.z, GROUND, z, Kit.M.CONCRETE, st.skin(Parts.CONC * float(e[1]), FACE, int(e[2])), [], 60.0 if w == HIGH else 22.0)
		k.block(Vector3(w.x - 3.0, w.z - 8.0, z - (64.0 if w == HIGH else 25.0)), Vector3(w.y + 3.0, w.z + 2.0, z + 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.7, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.7, "r": 0.9})
	_wire(HIGH.x + 8.0, 3846.0, HIGH.z - 1.0, [3020.0, 3178.0, 3296.0, 3489.0, 3611.0, 3794.0])
	_wire(NEXT.x + 6.0, NEXT.y, NEXT.z - 1.0, [4006.0, 4133.0, 4322.0, 4460.0, 4662.0, 4781.0, 4987.0, 5094.0, 5262.0])
	k.card(z + 9.0)
	for e in PIERS:
		var top: float = (HIGH.z if float(e[0]) < HIGH.y else NEXT.z) + 26.0
		var half: float = float(e[1]) * 0.5
		k.block(Vector3(float(e[0]) - half, top, z - 1.0), Vector3(float(e[0]) + half, GROUND, z + 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.70, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.5, "r": 1.6, "takes": true})
	k.uncard()
	# 벽 밑의 굽. 버팀벽보다 앞으로 나와 있다
	for e in [[HIGH.x, 3500.0], [3500.0, HIGH.y], [HIGH.y, 4700.0], [4700.0, NEXT.y]]:
		k.block(Vector3(float(e[0]), GROUND - 30.0, z - 1.0), Vector3(float(e[1]), GROUND, z + 12.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(0.0, 0.0, 1.0, 0.8), "wear": 0.6, "r": 1.4, "takes": true})
	# 구역의 번호. 등이 위에서 비춘다
	k.letters("num", Vector3(3350.0, 312.0, z), 128.0, Kit.F.WALL, Color(0.42, 0.415, 0.39), 0.72)
	k.mark(Kit.K.STRIPE, Vector3(3350.0, 390.0, z), Vector2(84.0, 4.0), Kit.F.WALL, Color(0.40, 0.395, 0.37), 0.62)
	st.wall_lamp(Vector3(3214.0, 268.0, z), 52.0, {"power": 1700.0, "group": G.HIGH})
	st.wall_lamp(Vector3(3580.0, 236.0, z), 46.0, {"power": 0.0, "yaw": -24.0})
	st.wall_lamp(Vector3(4470.0, 366.0, z), 46.0, {"power": 1500.0, "yaw": -30.0, "group": G.HIGH, "feed": 34.0})
	st.wall_lamp(Vector3(5226.0, 366.0, z), 46.0, {"power": 1700.0, "group": G.HIGH, "feed": 34.0})
	# 빗물관과 벽에 박은 전선관, 환기구
	st.downpipe(3110.0, HIGH.z + 4.0, GROUND, z, 3.4)
	st.downpipe(4866.0, NEXT.z + 4.0, GROUND, z, 3.0)
	st.run([Vector3(3066.0, 540.0, z + 3.4), Vector3(3168.0, 540.0, z + 3.4), Vector3(3168.0, 214.0, z + 3.4), Vector3(3214.0, 214.0, z + 3.4)], 1.7, {"tint": Parts.ZINC * 0.34, "mat": Kit.M.GALV, "bend": 7.0})
	st.run([Vector3(4964.0, 556.0, z + 3.4), Vector3(5202.0, 556.0, z + 3.4), Vector3(5202.0, 340.0, z + 3.4), Vector3(5226.0, 340.0, z + 3.4)], 1.7, {"tint": Parts.ZINC * 0.34, "mat": Kit.M.GALV, "bend": 7.0})
	for e in [[3520.0, 226.0, 62.0, 30.0], [4352.0, 372.0, 76.0, 34.0]]:
		var a := Vector3(float(e[0]), float(e[1]), z)
		var b := Vector3(float(e[0]) + float(e[2]), float(e[1]) + float(e[3]), z)
		p.plate(a + Vector3(-4.0, -4.0, 0.0), b + Vector3(4.0, 4.0, 4.0), st.DARK, 0.6)
		k.block(a + Vector3(0.0, 0.0, 3.0), b + Vector3(0.0, 0.0, 5.0), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": Parts.ZINC * 0.30, "a": Vector4(5.0, 0.8, 0.8, 0.0), "wear": 0.6})
	_lookout(3918.0)
	# 갓돌 밑으로 흘러내린 물 자국, 굽 위의 이끼, 갈라진 금
	var d: RandomNumberGenerator = dice(97)
	for e in [[3084.0, 196.0], [3246.0, 196.0], [3404.0, 196.0], [3552.0, 262.0], [3668.0, 196.0], [3822.0, 196.0], [4040.0, 318.0], [4208.0, 318.0], [4390.0, 412.0], [4548.0, 318.0], [4730.0, 318.0], [5012.0, 318.0], [5108.0, 318.0], [5290.0, 318.0]]:
		var long_: float = d.randf_range(54.0, 128.0)
		k.mark(Kit.K.RUN, Vector3(float(e[0]) + d.randf_range(-14.0, 14.0), float(e[1]) + 4.0 + long_, z), Vector2(d.randf_range(14.0, 42.0), long_), Kit.F.WALL, Color(0.050, 0.049, 0.046), 0.6, Vector4(6.0, 0.4, 0.0, 0.0))
	for x in [3150.0, 3392.0, 3640.0, 4086.0, 4420.0, 5060.0, 5250.0]:
		k.mark(Kit.K.MOSS, Vector3(float(x), 582.0, z + 12.0), Vector2(d.randf_range(50.0, 110.0), 18.0), Kit.F.WALL, Color(0.046, 0.060, 0.028), 0.8, Vector4(1.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(3560.0, 440.0, z), Vector2(74.0, 44.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 12.0)
	k.mark(Kit.K.CRACK, Vector3(5040.0, 400.0, z), Vector2(66.0, 38.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 12.0)

# 높은 벽의 모서리에 얹힌 망루. 벽보다 앞으로 조금 나와 있고 창에 불이 켜져 있다
func _lookout(x: float) -> void:
	var z: float = NEAR_END.y
	var top: float = HIGH.z
	k.solid(Vector3(x - 62.0, top - 22.0, z - 84.0), Vector3(x + 62.0, top + 8.0, z + 16.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.72, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.5, "r": 1.4}, {"sides": "lrb"})
	k.mass(Vector3(x - 52.0, top - 88.0, z - 76.0), Vector3(x + 52.0, top - 22.0, z + 10.0), {"sides": "lr"})
	k.block(Vector3(x - 52.0, top - 46.0, z - 76.0), Vector3(x + 52.0, top - 22.0, z + 10.0), Kit.M.PAINT, {"tint": Color(0.10, 0.11, 0.11), "wear": 0.5, "takes": true})
	k.block(Vector3(x - 50.0, top - 86.0, z - 74.0), Vector3(x + 50.0, top - 45.0, z + 8.0), Kit.M.PANE, {"tint": Color(1.0, 0.60, 0.26), "b": Vector4(0.40, 0.0, 0.3, 1.0)})
	for e in [-51.0, -22.0, 14.0, 51.0]:
		k.block(Vector3(x + float(e) - 1.8, top - 88.0, z + 6.0), Vector3(x + float(e) + 1.8, top - 45.0, z + 10.0), Kit.M.PAINT, {"tint": st.DEEP})
	k.put(Kit.S.BALL, Vector3(x + 31.0, top - 68.0, z + 9.0), Vector3(4.4, 5.4, 1.0), Kit.M.PLAIN, st.HOLE)      # 창에 비친 사람
	k.put(Kit.S.BOX, Vector3(x + 31.0, top - 52.0, z + 9.0), Vector3(9.4, 10.0, 1.0), Kit.M.PLAIN, st.HOLE.merged({"r": 3.6}, true))
	k.close()
	k.solid(Vector3(x - 64.0, top - 100.0, z - 90.0), Vector3(x + 64.0, top - 87.0, z + 22.0), Kit.M.PAINT, {"tint": Color(0.050, 0.054, 0.054), "wear": 0.5}, {"sides": "lrb"})
	k.rect_light(Vector3(x, top - 64.0, z + 23.0), Vector3(44.0, 0.0, 0.0), Vector3(0.0, 16.0, 0.0), Vector3(0.0, 0.8, 1.0), st.AMBER, 8.0, 50.0, 86.0, G.HIGH)
	var was: int = k._p.size()
	st.post(x - 38.0, top - 156.0, top - 99.0, z - 30.0, 1.4, st.DEEP)
	st.rod(Vector3(x - 46.0, top - 140.0, z - 30.0), Vector3(x - 30.0, top - 140.0, z - 30.0), 1.0, st.DEEP)
	st.settle(was)

# 첫 발판의 밸브실, 자재 컨테이너, 벽에 붙은 점검 통로와 그리로 오르는 계단
func _walkway() -> void:
	var z: float = NEAR_END.y
	# 콘크리트로 지은 밸브실
	var d: Vector3 = D[7]
	k.solid(Vector3(d.x + 9.0, d.z + 6.0, -112.0), Vector3(d.y - 9.0, GROUND, -20.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.60, "b": Vector4(88.0, 66.0, 0.9, 0.7), "seed": 57, "takes": true, "r": 1.0}, {"sides": "lr"})
	st._deck(d.x, d.y, d.z, -118.0, 6.4, {"solid": true})
	p.plate(Vector3(d.x + 18.0, d.z + 20.0, -20.0), Vector3(d.x + 58.0, GROUND - 6.0, -17.0), Color(0.120, 0.128, 0.126), 0.6)      # 낮은 철문
	st.post(d.x + 53.0, d.z + 50.0, d.z + 58.0, -15.6, 0.9, Parts.BARE * 0.6, Kit.M.STEEL)
	k.block(Vector3(d.x + 68.0, d.z + 26.0, -20.0), Vector3(d.y - 18.0, d.z + 54.0, -17.6), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": st.DARK, "a": Vector4(4.4, 0.7, 0.8, 0.0), "wear": 0.6})
	var was: int = k._p.size()
	for x in [d.x + 16.0, d.y - 16.0]:
		st.bar(Vector3(float(x), d.z + 34.0, -19.0), Vector3(float(x), d.z + 8.0, 0.0), 1.8, 1.8, st.DARK)
	st.settle(was)
	# 자재 컨테이너 위에 올린 점검대
	d = D[8]
	p.container(d.x + 16.0, d.y - 16.0, GROUND, 86.0, -124.0, -46.0, Color(0.120, 0.112, 0.096))
	st.stand(d.x, d.y, d.z, GROUND, -132.0, 6.4, {"feet": [d.x + 12.0, d.y - 12.0], "rail": 33.0, "leg": 2.4, "brace": false})
	# 점검 통로. 벽의 문에서 짧은 다리가 건너온다
	d = D[9]
	st.stand(d.x, d.y, d.z, GROUND, -138.0, 6.4, {"feet": [d.x + 14.0, d.x + 118.0, d.y - 14.0], "leg": 3.0, "rail": 33.0})
	k.solid(Vector3(3634.0, d.z, z), Vector3(3694.0, d.z + 5.0, -138.0), Kit.M.PAINT, {"tint": st.DARK, "wear": 0.6}, {"sides": "tb"})
	st.door(3664.0, d.z, z, {"power": 90.0, "w": 38.0, "h": 78.0, "cold": false, "group": G.HIGH, "tint": Color(0.104, 0.118, 0.118)})
	was = k._p.size()
	for x in [3638.0, 3690.0]:
		st.bar(Vector3(float(x), d.z + 62.0, z + 1.0), Vector3(float(x), d.z + 7.0, -146.0), 1.8, 1.8, st.DEEP)
	st.settle(was)
	st.switchback(3790.0, d.z, GROUND, -184.0, {"half": 36.0, "lane": 17.0, "rise": 67.0, "lit": [1], "power": 90.0, "group": G.HIGH})
	dr.sandbags(3508.0, GROUND, -74.0, 4, 3)
	st.bags(3590.0, GROUND, -112.0, 3)
	# 계단 앞의 단
	d = D[10]
	st.stand(d.x, d.y, d.z, GROUND, -104.0, 6.4, {"feet": [d.x + 14.0, d.y - 14.0], "rail": 33.0, "leg": 2.4})
	k.put(Kit.S.CYL, Vector3(3916.0, GROUND - 15.0, -58.0), Vector3(10.0, 15.0, 10.0), Kit.M.PAINT, {"tint": Color(0.110, 0.080, 0.056), "wear": 0.7, "takes": true})      # 기름통 둘
	k.put(Kit.S.CYL, Vector3(3940.0, GROUND - 15.0, -66.0), Vector3(10.0, 15.0, 10.0), Kit.M.PAINT, {"tint": Color(0.080, 0.094, 0.098), "wear": 0.7, "takes": true})

# 벽을 넘어온 굵은 관 두 줄. 벽을 따라가다 길가에서 땅속으로 내려간다. 발판 하나는 그 앞의 가는 관을 살피는 단이다
func _burst() -> void:
	var z: float = NEAR_END.y
	wt.main_pipe([Vector3(4010.0, GROUND, -194.0), Vector3(4010.0, 288.0, -194.0), Vector3(4268.0, 288.0, -194.0), Vector3(4268.0, GROUND, -194.0)], 25.0, GROUND, {"tint": Color(0.140, 0.156, 0.154), "joint": 132.0, "saddle": false})
	wt.main_pipe([Vector3(4066.0, GROUND, -200.0), Vector3(4066.0, 366.0, -200.0), Vector3(4214.0, 366.0, -200.0), Vector3(4214.0, GROUND, -200.0)], 14.0, GROUND, {"tint": Color(0.176, 0.140, 0.104), "joint": 104.0, "saddle": false})
	for e in [[4010.0, 25.0, -194.0], [4268.0, 25.0, -194.0], [4066.0, 14.0, -200.0], [4214.0, 14.0, -200.0]]:
		k.put(Kit.S.CYL, Vector3(float(e[0]), GROUND - 3.0, float(e[2])), Vector3(float(e[1]) + 9.0, 3.0, float(e[1]) + 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(0.0, 0.0, 0.8, 0.8), "r": 1.4})
	var was: int = k._p.size()
	for x in [4116.0, 4176.0]:      # 벽에서 나와 두 관을 함께 떠받치는 팔
		p.beam(Vector3(float(x), 317.0, z), Vector3(float(x), 317.0, -174.0), 4.0, 4.0, st.DEEP, 0.6, 90.0, 1.1, 1.2)
		p.beam(Vector3(float(x), 384.0, z), Vector3(float(x), 384.0, -184.0), 3.4, 3.4, st.DEEP, 0.6, 90.0, 1.0, 1.1)
	st.settle(was)
	wt.gate_valve(Vector3(4140.0, 288.0, -194.0), 25.0)
	var d: Vector3 = D[11]
	wt.pipe_bridge(d.x, d.y, d.z, GROUND, z, {"r": 16.0, "z": -66.0, "out": 32.0, "tint": Color(0.150, 0.166, 0.160)})
	k.mark(Kit.K.RUN, Vector3(4066.0, 470.0, z), Vector2(30.0, 90.0), Kit.F.WALL, Color(0.090, 0.056, 0.034), 0.6, Vector4(5.0, 0.0, 0.0, 0.0))

# 경계등 둘 사이. 콘크리트 기둥 둘에 얹힌 통로가 길을 굽어본다. 배전함 둘이 그 위의 기둥에 달려 있고, 케이블은 등 옆의 기둥에서 건너온다
func _crossing() -> void:
	var z: float = NEAR_END.y
	# 벽을 손보는 비계
	var d: Vector3 = D[12]
	st.scaffold(d.x, d.y, GROUND, [d.z], -112.0, 6.4, {"tie": d.x + 20.0})
	d = D[13]
	st._deck(d.x, d.y, d.z, -164.0, 6.4, {"solid": true})
	for e in [d.x + 40.0, d.y - 40.0]:
		var x: float = e
		k.solid(Vector3(x - 21.0, d.z + 12.0, -156.0), Vector3(x + 21.0, GROUND, -66.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.60, "b": Vector4(0.0, 0.0, 0.9, 0.7), "seed": 63, "wear": 0.5, "r": 2.0, "takes": true}, {"sides": "lr"})
		k.solid(Vector3(x - 27.0, GROUND - 16.0, -162.0), Vector3(x + 27.0, GROUND, -58.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.60, "b": Vector4(0.0, 0.0, 1.0, 0.8), "wear": 0.6, "r": 1.6}, {"sides": "tlr"})
	var was: int = k._p.size()
	for q in [-140.0, -78.0]:      # 기둥 위에 얹힌 두 줄의 보
		k.bar(Kit.S.HBEAM, Vector3(d.x + 6.0, d.z + 11.0, float(q)), Vector3(d.y - 6.0, d.z + 11.0, float(q)), 5.0, 5.0, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.6, "a": Vector4(1.2, 1.4, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	for x in [d.x + 40.0, d.x + 116.0, d.y - 116.0, d.y - 40.0]:      # 앞으로 내민 바닥을 받치는 팔
		st.bar(Vector3(float(x), d.z + 44.0, -66.0), Vector3(float(x), d.z + 9.0, -2.0), 2.0, 2.0, st.DARK)
	st.settle(was)
	p.railing(d.x + 1.0, d.y - 1.0, d.z, -158.0, 35.0, 58.0, st.DEEP, 1.3, true)
	# 통로 밑의 쉬는 자리. 벽의 닫힌 문과 벽등, 앉을 상자와 모래주머니
	st.door(4664.0, GROUND, z, {"power": 0.0, "w": 40.0, "h": 80.0, "tint": Color(0.110, 0.126, 0.126)})
	st.bulkhead(Vector3(4712.0, 486.0, z), 6.4, 150.0, 60.0, {"group": G.HIGH, "shine": 5.0})
	k.solid(Vector3(4728.0, GROUND - 24.0, -196.0), Vector3(4776.0, GROUND, -166.0), Kit.M.BOARD, {"tint": st.WOOD * 0.7, "wear": 0.5, "b": Vector4(0.0, 1.0, 0.0, 0.2), "takes": true}, {"sides": "tlr"})
	dr.sandbags(4628.0, GROUND, -128.0, 3, 3)
	# 배전함을 다는 기둥과 케이블을 받는 기둥
	was = k._p.size()
	for e in [[4590.0, 36.0], [4810.0, -36.0]]:      # 상자의 가운데와, 거기에서 기둥까지의 거리. 케이블이 오지 않는 쪽에 세운다
		var x: float = e[0]
		var at: float = x + float(e[1])
		st.post(at, 190.0, d.z, -66.0, 3.0, HANG)
		st.base(Vector3(at, d.z, -66.0), 9.0, st.DARK)
		st.bar(Vector3(at, 200.0, -66.0), Vector3(x, 202.0, -8.0), 2.4, 2.4, HANG)      # 기둥에서 상자 위로 뻗은 팔과 그 밑의 버팀대
		st.rod(Vector3(at, 232.0, -66.0), Vector3(lerpf(at, x, 0.55), 203.0, -42.0), 1.6, HANG)
		st.bar(Vector3(x - 15.0, 202.0, -8.0), Vector3(x + 15.0, 202.0, -8.0), 2.0, 2.0, HANG)      # 상자의 고리를 거는 가로쇠
	for x in [4326.0, 5114.0]:
		st.post(float(x), 205.0, GROUND, -30.0, 3.2, st.DARK)
		st.base(Vector3(float(x), GROUND, -30.0), 10.0, st.DEEP)
		st.rod(Vector3(float(x), 206.0, -30.0), Vector3(float(x), 206.0, -2.0), 1.5, st.DARK)
		var t: float = 1.0 if float(x) < 4700.0 else -1.0
		st.rod(Vector3(float(x), 250.0, -31.0), Vector3(float(x) - 54.0 * t, GROUND, -86.0), 0.8, st.DEEP)      # 케이블이 당기는 반대쪽으로 박은 버팀줄
		st.base(Vector3(float(x) - 54.0 * t, GROUND, -86.0), 5.0, st.DEEP)
	st.settle(was)

# 정문으로 이어지는 길. 저격수가 선 전기실, 발전기 위의 단, 벽이 낮아지는 자리의 가로등과 방호벽, 경비동의 난간
func _approach() -> void:
	var d: Vector3 = D[14]
	k.solid(Vector3(d.x + 10.0, d.z + 6.0, -190.0), Vector3(d.y - 10.0, GROUND, -40.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.64, "b": Vector4(98.0, 71.0, 0.9, 0.7), "seed": 67, "takes": true, "r": 1.0}, {"sides": "lr"})
	st._deck(d.x, d.y, d.z, -196.0, 6.4, {"solid": true})
	st.door(d.x + 44.0, GROUND, -40.0, {"power": 0.0, "w": 36.0, "h": 78.0, "tint": Color(0.110, 0.126, 0.126)})
	st.window(d.y - 52.0, d.z + 62.0, -40.0, 54.0, 34.0, {"lit": 0.42, "style": 3.0, "bars": true, "spill": 5.0, "group": G.HOUSE})
	k.block(Vector3(d.x + 80.0, d.z + 44.0, -40.0), Vector3(d.x + 106.0, d.z + 84.0, -37.0), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": st.DARK, "a": Vector4(4.4, 0.7, 0.8, 0.0), "wear": 0.6})
	var was: int = k._p.size()
	for x in [d.x + 16.0, d.x + 98.0, d.y - 16.0]:
		st.bar(Vector3(float(x), d.z + 38.0, -39.0), Vector3(float(x), d.z + 8.0, -1.0), 1.9, 1.9, st.DARK)
	st.settle(was)
	dr.sandbags(d.x + 88.0, d.z, -120.0, 3, 2, {"deep": 1})
	p.railing(d.x + 1.0, d.y - 1.0, d.z, -190.0, 35.0, 52.0, st.DEEP, 1.3, true)
	d = D[15]
	st.stand(d.x, d.y, d.z, GROUND, -92.0, 6.4, {"feet": [d.x + 12.0, d.y - 12.0]})
	st.generator(d.x + 52.0, GROUND, -56.0)
	st.lamp_post(5400.0, GROUND, -176.0, 1.0, {"h": 236.0, "arm": 58.0, "power": 2200.0, "group": G.BOOTH})
	st.jersey(5400.0, GROUND, -128.0, 46.0, -4.0)
	st.jersey(5496.0, GROUND, -136.0, 46.0, 3.0)
	dr.sandbags(5452.0, GROUND, -186.0, 3, 3)
	# 경비동의 난간. 모서리의 기둥 둘이 앞을 받치고 뒤는 경비동의 벽에 물려 있다
	d = D[16]
	st._deck(d.x, d.y, d.z, -128.0, 6.4, {"solid": true})
	was = k._p.size()
	for q in [-22.0, -116.0]:
		p.beam(Vector3(d.x + 12.0, d.z + 6.0, float(q)), Vector3(d.x + 12.0, GROUND, float(q)), 5.6, 5.6, st.DARK, 0.62, 90.0, 1.2, 1.4)
		st.base(Vector3(d.x + 12.0, GROUND, float(q)), 9.0, st.DEEP)
		st.bar(Vector3(d.x + 15.0, d.z + 48.0, float(q)), Vector3(d.x + 52.0, d.z + 9.0, float(q)), 2.0, 2.0, st.DARK)
		st.bar(Vector3(d.y, d.z + 52.0, float(q)), Vector3(d.y - 44.0, d.z + 9.0, float(q)), 2.0, 2.0, st.DARK)
	k.bar(Kit.S.CHANNEL, Vector3(d.x + 4.0, d.z + 11.0, -22.0), Vector3(d.y, d.z + 11.0, -22.0), 3.8, 2.4, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.6, "a": Vector4(1.0, 0.0, 0.0, 0.0)})
	st.settle(was)
	p.railing(d.x + 1.0, d.y - 2.0, d.z, -122.0, 35.0, 52.0, st.DEEP, 1.3, true)

func _gate() -> void:
	st.booth(5575.0, GROUND, -170.0, {"power": 100.0, "spill": 16.0, "group": G.BOOTH})
	st.gate(5686.0, 5976.0, GROUND, -246.0, {"gap": 104.0, "h": 122.0})
	var was: int = k._p.size()
	for e in [[5675.0, true], [5987.0, false]]:      # 문기둥의 둥근 등. 오른쪽은 나갔다
		var c := Vector3(float(e[0]), 446.0, -248.0)
		st.globe(c, 5.8, bool(e[1]), {"shine": 3.0})
		st.post(c.x, c.y + 5.0, 463.0, c.z, 3.0, st.DARK)
		if bool(e[1]):
			k.ball_light(c, 5.8, st.AMBER, 30.0, G.GATE)
	st.settle(was)
	# 내려진 차단봉. 초소 처마에 단 등이 비춘다. 이 방에서 기억에 남을 물건이라 봉을 굵게 하고 가운데에 진입 금지 판을 달았다
	st.boom_gate(5640.0, GROUND, -142.0, 1.0, 188.0, 0.0, {"thick": 2.8, "pale": Color(0.44, 0.42, 0.38), "sign": 9.0})
	was = k._p.size()
	var eye := Vector3(5627.0, 521.0, -98.0)
	var way: Vector3 = Vector3(0.80, 0.54, -0.26).normalized()
	var side: Vector3 = Vector3(-0.54, 0.80, 0.0).normalized()
	k.put(Kit.S.BOX, eye, Vector3(4.6, 3.4, 4.6), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 34.0), "tint": st.DARK, "wear": 0.5, "r": 0.8})
	st.bar(Vector3(5619.0, 516.0, -98.0), eye, 1.2, 1.2, st.DARK)
	st.lens(eye + way * 4.9, side * 3.2, way.cross(side).normalized() * 4.0, way, 640.0, {"group": G.BOOTH, "inner": 26.0, "outer": 70.0, "shine": 5.0})
	st.settle(was)
	# 오른쪽 문기둥과 경비동 사이를 메운 벽
	k.block(Vector3(5998.0, 476.0, -256.0), Vector3(6030.0, GROUND, -242.0), Kit.M.CONCRETE, st.skin(Parts.CONC * 0.8, FACE))

# 정문 옆의 경비동. 나가는 문이 여기에 있다
func _house() -> void:
	var z: float = -16.0
	var top: float = 272.0
	k.mass(Vector3(6018.0, top - 8.0, -640.0), Vector3(6500.0, GROUND, z), {"sides": "lt", "hollow": true})
	var skin: Dictionary = {"tint": Parts.CONC * 0.82, "b": Vector4(98.0, 124.0, 0.9, 0.6), "wear": 0.5, "r": 0.8, "seed": 71, "takes": true}
	for e in [[6018.0, top, 6046.0, 600.0], [6114.0, top, 6500.0, 600.0], [6046.0, top, 6114.0, 438.0]]:
		k.block(Vector3(float(e[0]), float(e[1]), -36.0), Vector3(float(e[2]), float(e[3]), z), Kit.M.CONCRETE, skin)
	k.block(Vector3(6018.0, top, -640.0), Vector3(6038.0, GROUND, -36.0), Kit.M.CONCRETE, skin)
	k.block(Vector3(6016.0, top - 8.0, -640.0), Vector3(6500.0, top + 3.0, z), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.6, "r": 1.0})      # 지붕의 턱
	k.block(Vector3(6028.0, top - 8.6, -628.0), Vector3(6500.0, top - 2.0, z - 14.0), Kit.M.PLAIN, {"tint": Color(0.034, 0.036, 0.040), "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true})      # 기름종이를 깐 지붕. 높이 뛸 때만 보인다
	k.close()
	k.card(z + 4.0)
	k.block(Vector3(6013.0, top - 8.0, z - 2.0), Vector3(6500.0, top + 3.0, z + 4.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.6, "r": 1.0})
	for e in [[6017.0, 6041.0], [6119.0, 6500.0]]:
		k.block(Vector3(float(e[0]), GROUND - 26.0, z - 2.0), Vector3(float(e[1]), GROUND, z + 2.6), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(0.0, 0.0, 1.0, 0.8), "wear": 0.5, "r": 1.0})      # 벽 밑의 굽
	k.uncard()
	st.window(6166.0, 350.0, z, 58.0, 44.0, {"lit": 0.46, "style": 3.0, "bars": true, "spill": 6.0, "group": G.HOUSE})
	st.downpipe(6030.0, top + 6.0, GROUND, z, 2.8)
	k.letters("silo", Vector3(6156.0, 302.0, z), 24.0, Kit.F.WALL, Color(0.40, 0.395, 0.37), 0.76)
	var was: int = k._p.size()
	st.post(6040.0, top - 62.0, top - 6.0, -40.0, 1.5, st.DARK)
	k.card(-40.0)
	for e in [[-1.0, 44.0], [1.0, 34.0]]:
		var t: float = e[0]
		k.bar(Kit.S.CONE, Vector3(6040.0 + 4.0 * t, top - float(e[1]), -40.0), Vector3(6040.0 + 20.0 * t, top - float(e[1]) + 2.0, -40.0), 6.0, 6.0, Kit.M.PAINT, {"tint": Color(0.130, 0.134, 0.132), "wear": 0.5, "a": Vector4(1.8, 6.0, 0.0, 0.0)})
	k.uncard()
	st.settle(was)
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, ROOM)

# 게임이 그리는 경계등의 발밑. 기초와 볼트와 전선관만 굽는다
func _footings() -> void:
	for x in [1400.0, 2620.0, 4300.0, 5140.0]:
		k.solid(Vector3(float(x) - 17.0, GROUND - 7.0, -20.0), Vector3(float(x) + 17.0, GROUND, 1.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.72, "b": Vector4(0.0, 0.0, 0.8, 0.8), "r": 1.6}, {"sides": "tlr"})
		var was: int = k._p.size()
		st.base(Vector3(float(x), GROUND - 7.0, -6.0), 9.0, st.DARK)
		st.settle(was)

# ── 길 아래 ─────────────────────────────────────────────────

# 옹벽의 물구멍. [x, y, 물때의 길이]
const WEEPS: Array = [[-40.0, 656.0, 20.0], [148.0, 661.0, 24.0], [402.0, 653.0, 30.0], [604.0, 659.0, 16.0], [786.0, 652.0, 28.0], [1096.0, 657.0, 22.0], [1210.0, 657.0, 14.0], [1422.0, 654.0, 30.0], [1604.0, 658.0, 20.0], [1838.0, 652.0, 27.0], [2052.0, 656.0, 18.0], [2236.0, 653.0, 30.0], [2716.0, 657.0, 24.0], [2858.0, 654.0, 15.0], [3124.0, 656.0, 29.0], [3318.0, 652.0, 19.0], [3506.0, 658.0, 26.0],
	[3702.0, 655.0, 17.0], [3968.0, 652.0, 28.0], [4110.0, 659.0, 21.0], [4394.0, 654.0, 30.0], [4652.0, 657.0, 15.0], [4790.0, 653.0, 25.0], [5084.0, 656.0, 29.0], [5236.0, 660.0, 16.0], [5528.0, 653.0, 27.0], [5716.0, 657.0, 19.0], [6012.0, 654.0, 30.0]]
# 물가의 갈대 [x, z, 키, 포기의 수]와, 물에 닿은 턱에 낀 이끼 [x, z, 가로 반, 앞뒤 반, 짙은 정도]
const REEDS: Array = [[-96.0, 212.0, 44.0, 4], [322.0, 208.0, 58.0, 3], [398.0, 74.0, 30.0, 3], [872.0, 216.0, 38.0, 2], [1236.0, 72.0, 34.0, 4], [1532.0, 210.0, 62.0, 4], [1604.0, 222.0, 40.0, 2], [2098.0, 76.0, 27.0, 2], [2318.0, 214.0, 46.0, 3], [2868.0, 206.0, 56.0, 5], [3082.0, 73.0, 32.0, 3], [3470.0, 214.0, 42.0, 3],
	[3822.0, 75.0, 31.0, 3], [4056.0, 210.0, 60.0, 4], [4138.0, 220.0, 36.0, 2], [4548.0, 212.0, 40.0, 3], [4986.0, 74.0, 33.0, 3], [5210.0, 208.0, 57.0, 5], [5622.0, 214.0, 44.0, 2], [5904.0, 73.0, 28.0, 3], [6076.0, 212.0, 50.0, 3]]
const EDGES: Array = [[60.0, 72.0, 260.0, 13.0, 0.8], [760.0, 74.0, 320.0, 11.0, 0.6], [1500.0, 70.0, 210.0, 15.0, 0.9], [2350.0, 73.0, 440.0, 12.0, 0.7], [3300.0, 72.0, 360.0, 13.0, 0.8],
	[240.0, 208.0, 300.0, 12.0, 0.8], [1010.0, 210.0, 240.0, 14.0, 0.6], [1660.0, 207.0, 280.0, 11.0, 0.9], [2560.0, 209.0, 330.0, 13.0, 0.7], [3360.0, 208.0, 260.0, 12.0, 0.8],
	[4080.0, 71.0, 300.0, 14.0, 0.7], [4760.0, 73.0, 240.0, 11.0, 0.9], [5420.0, 72.0, 380.0, 13.0, 0.7], [6060.0, 74.0, 260.0, 12.0, 0.8], [4180.0, 209.0, 340.0, 12.0, 0.7], [4940.0, 207.0, 280.0, 14.0, 0.9], [5700.0, 208.0, 360.0, 12.0, 0.7]]
const RIBS_LOW: Array = [690.0, 1012.0, 1294.0, 1496.0, 1752.0, 2146.0, 2336.0, 2548.0, 2794.0, 3216.0, 3440.0, 3702.0, 3934.0, 4246.0, 4452.0, 4838.0, 5010.0, 5342.0, 5564.0, 5872.0, 6120.0]

func _channel() -> void:
	k.zone = "low"
	var stone: Dictionary = {"tint": Color(0.118, 0.110, 0.098), "b": Vector4(27.0, 12.5, 1.0, 0.8), "seed": 43, "takes": true}
	var wall: Dictionary = {"tint": Parts.CONC_DARK * 0.80, "b": Vector4(196.0, 300.0, 1.0, 0.9), "seed": 44, "takes": true}
	st._core(Vector3(LEFT, GROUND + 9.0, -40.0), Vector3(STONE, BED + 6.0, 4.0), Kit.M.BRICK, stone)
	st._core(Vector3(STONE, GROUND + 9.0, -40.0), Vector3(RIGHT, BED + 6.0, 4.0), Kit.M.CONCRETE, wall)
	k.zone = "bed"
	k.solid(Vector3(LEFT, BED, 4.0), Vector3(RIGHT, BED + 3.0, 330.0), Kit.M.CONCRETE, {"tint": Color(0.110, 0.104, 0.090), "b": Vector4(150.0, 92.0, 1.0, 1.0), "seed": 45, "takes": true}, {"sides": "t", "look": "bed"})
	k.solid(Vector3(LEFT, BED - 0.8, 84.0), Vector3(RIGHT, BED + 1.0, 196.0), Kit.M.WATER, {"tint": Color(0.058, 0.067, 0.052), "b": Vector4(2.2, 0.12, 0.0, 0.26), "takes": true}, {"sides": "t", "look": "bed"})
	k.zone = "low"
	var d: RandomNumberGenerator = dice(9)
	var was: int = k._p.size()
	var x: float = LEFT      # 옹벽의 갓돌
	while x < RIGHT - 1.0:
		var to: float = minf(x + d.randf_range(84.0, 150.0), RIGHT)
		k.block(Vector3(x + 0.6, GROUND + 13.4, 2.0), Vector3(to - 0.6, GROUND + 22.0 + d.randf_range(-0.6, 0.6), 7.4), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * d.randf_range(0.70, 0.95), "r": 1.6, "wear": 0.8, "b": Vector4(0.0, 0.0, 1.0, 0.8), "takes": true})
		x = to
	for e in RIBS_LOW:
		k.block(Vector3(float(e) - 10.0, GROUND + 22.0, 0.0), Vector3(float(e) + 10.0, BED + 2.0, 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.74, "b": Vector4(0.0, 0.0, 1.0, 0.8), "r": 1.2, "wear": 0.7, "takes": true})
	for e in WEEPS:
		st.disc(Vector3(float(e[0]), float(e[1]), 4.2), 2.6, 0.6, Kit.M.PLAIN, st.HOLE)
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + float(e[2]) * 0.5, 4.0), Vector2(6.0, float(e[2]) * 0.5), Kit.F.WALL, Color(0.052, 0.050, 0.040), 0.8, Vector4(2.4, 0.0, 0.0, 0.0))
	# 갓돌 밑을 따라가는 전선관. 돌쌓기가 끝나는 데서 벽 속으로 들어간다
	st.run([Vector3(STONE + 26.0, 632.0, 4.0), Vector3(STONE + 26.0, 632.0, 11.6), Vector3(RIGHT, 632.0, 11.6)], 1.9, {"tint": Parts.ZINC * 0.42, "mat": Kit.M.GALV, "bend": 5.0})
	x = STONE + 80.0
	while x < WIDE + 200.0:
		k.block(Vector3(x - 2.0, 628.6, 4.0), Vector3(x + 2.0, 635.4, 14.0), Kit.M.PAINT, {"tint": st.DEEP, "wear": 0.6})
		x += d.randf_range(86.0, 170.0)
	st.settle(was)
	wt.pipe_mouth(904.0, 662.0, 4.0, 13.0, {"out": 13.0, "drip": BED - 1.0})
	k.block(Vector3(2390.0, 629.0, 2.0), Vector3(2494.0, BED + 2.0, 13.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.86, "b": Vector4(0.0, 0.0, 1.0, 0.8), "r": 2.0, "wear": 0.7, "takes": true})
	wt.pipe_mouth(2442.0, 662.0, 13.0, 21.0, {"out": 12.0, "grille": true, "drip": BED - 1.0})
	st.bulkhead(Vector3(1330.0, 646.0, 4.0), 5.0, 60.0, 12.0, {"group": G.PIPE})
	st.bulkhead(Vector3(2520.0, 646.0, 4.0), 5.4, 110.0, 12.0, {"group": G.PIPE})
	wt.rungs(1905.0, GROUND + 24.0, BED - 6.0, 4.0, 8.0)
	wt.pipe_mouth(3608.0, 664.0, 4.0, 11.0, {"out": 15.0, "drip": BED - 1.0})
	k.block(Vector3(4146.0, 629.0, 2.0), Vector3(4234.0, BED + 2.0, 12.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.86, "b": Vector4(0.0, 0.0, 1.0, 0.8), "r": 2.0, "wear": 0.7, "takes": true})      # 굵은 관이 땅속으로 내려온 자리의 물구멍
	wt.pipe_mouth(4190.0, 663.0, 12.0, 17.0, {"out": 14.0, "grille": true, "drip": BED - 1.0})
	st.bulkhead(Vector3(4300.0, 646.0, 4.0), 5.4, 110.0, 12.0, {"group": G.PIPE})
	wt.rungs(4920.0, GROUND + 24.0, BED - 6.0, 4.0, 8.0)
	wt.pipe_mouth(5452.0, 660.0, 4.0, 14.0, {"out": 13.0, "drip": BED - 1.0})
	st.bulkhead(Vector3(5790.0, 646.0, 4.0), 5.0, 70.0, 12.0, {"group": G.PIPE})
	# 물가에 쌓인 흙과 가랑잎과 풀
	k.zone = "bed"
	for i in 44:
		var hx: float = lerpf(-120.0, 6360.0, (float(i) + d.randf_range(0.0, 0.8)) / 44.0)
		var hz: float = 28.0 if d.randf() < 0.7 else 214.0
		k.card(hz)
		k.put(Kit.S.HEAP, Vector3(hx, BED - 1.0, hz), Vector3(d.randf_range(18.0, 52.0), d.randf_range(2.4, 6.0), d.randf_range(9.0, 18.0)), Kit.M.GRAVEL, {"tint": Color(0.062, 0.054, 0.040) * d.randf_range(0.8, 1.2), "a": Vector4(0.5, 0.4, 2.0, 7.0), "b": Vector4(0.35, 4.0, 0.5, 0.0), "takes": false})
		k.uncard()
	for e in [[-300.0, 560.0, 11.0, 15.0, 2.0, 41], [640.0, 1180.0, 11.0, 11.0, 6.0, 42], [1560.0, 2180.0, 11.0, 13.0, 5.0, 43], [2620.0, 3700.0, 11.0, 10.0, 9.0, 44], [-300.0, 900.0, 214.0, 17.0, 5.0, 45], [1300.0, 2700.0, 214.0, 15.0, 8.0, 46], [3900.0, 4720.0, 11.0, 12.0, 7.0, 47], [5100.0, 6340.0, 11.0, 11.0, 8.0, 48], [3500.0, 5000.0, 214.0, 16.0, 8.0, 49], [5300.0, 6300.0, 214.0, 14.0, 9.0, 50]]:
		k.zone = "low" if float(e[2]) < 100.0 else "bed"
		_grass(float(e[0]), float(e[1]), BED, float(e[2]), float(e[3]), float(e[4]), int(e[5]))
	# 물가의 갈대. 화면을 가로지르는 물의 곧은 가장자리를 드문드문 끊는다
	for i in REEDS.size():
		var e: Array = REEDS[i]
		k.zone = "low" if float(e[1]) < 90.0 else "bed"
		k.card(float(e[1]))
		for j in int(e[3]):
			var high: float = float(e[2]) * d.randf_range(0.55, 1.0)
			var w: float = d.randf_range(7.0, 17.0)
			var at := Vector3(float(e[0]) + (float(j) - float(int(e[3]) - 1) * 0.5) * d.randf_range(12.0, 22.0), BED - high * 0.5, float(e[1]))
			k.put(Kit.S.BLADES, at, Vector3(w, high * 0.5, 5.0), Kit.M.LEAF, {"tint": Color(0.165, 0.148, 0.098) * d.randf_range(0.65, 1.15), "a": Vector4(d.randf_range(4.0, 6.5), d.randf_range(0.8, 1.2), d.randf_range(6.0, 15.0), 0.75)})
		k.uncard()
	k.zone = "bed"
	for e in EDGES:
		k.mark(Kit.K.MOSS, Vector3(float(e[0]), BED, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.036, 0.046, 0.022), float(e[4]), Vector4(1.0 if float(e[1]) < 100.0 else -1.0, 0.5, 0.0, 0.0))
	k.mark(Kit.K.TIDE, Vector3(3100.0, BED - 13.0, 4.0), Vector2(4000.0, 14.0), Kit.F.WALL, Color(0.20, 0.185, 0.145), 0.7)
	k.mark(Kit.K.MOSS, Vector3(3100.0, BED - 10.0, 4.0), Vector2(4000.0, 15.0), Kit.F.WALL, Color(0.050, 0.066, 0.030), 0.9, Vector4(1.0, 0.7, 0.0, 0.0))
	k.zone = "near"

# ── 길에 남은 자국 ──────────────────────────────────────────

func _marks() -> void:
	for x in [-172.0, -6.0, 170.0, 338.0, 676.0, 838.0, 1262.0, 1446.0, 1858.0, 2030.0, 2196.0, 2398.0, 2570.0, 2914.0, 3082.0, 3428.0, 3596.0, 4022.0, 4194.0, 4366.0, 4870.0, 5042.0, 5216.0, 5556.0]:      # 바랜 중앙선. 군데군데 닳아 없어졌다
		k.mark(Kit.K.STRIPE, Vector3(float(x), GROUND, -138.0), Vector2(34.0, 3.0), Kit.F.TOP, Color(0.30, 0.29, 0.26), 0.42)
	for e in [[820.0, -96.0, 88.5, 0.5], [1500.0, -178.0, 91.5, 0.4], [2140.0, -104.0, 90.8, 0.5], [2700.0, -150.0, 86.0, 0.5], [3390.0, -120.0, 89.0, 0.5], [4060.0, -156.0, 91.2, 0.4], [4760.0, -96.0, 88.8, 0.5], [5300.0, -150.0, 86.0, 0.5], [5660.0, -190.0, 60.0, 0.6]]:
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(8.0, 280.0), Kit.F.TOP, Color(0.026, 0.026, 0.028), float(e[3]), Vector4.ZERO, float(e[2]))
	for e in [[1050.0, -104.0, 26.0, 11.0], [1168.0, -88.0, 18.0, 8.0], [1752.0, -60.0, 14.0, 7.0], [2290.0, -52.0, 40.0, 12.0], [3340.0, -40.0, 30.0, 10.0], [4122.0, -34.0, 44.0, 13.0], [5290.0, -30.0, 34.0, 11.0]]:
		k.mark(Kit.K.OIL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.018, 0.018, 0.019), 0.8)
	for e in [[120.0, -70.0, 74.0, 24.0], [742.0, -176.0, 60.0, 30.0], [1322.0, -92.0, 66.0, 22.0], [1960.0, -150.0, 84.0, 30.0], [2470.0, -120.0, 58.0, 24.0], [3180.0, -150.0, 72.0, 24.0], [3700.0, -84.0, 62.0, 22.0], [4270.0, -160.0, 80.0, 28.0], [4920.0, -110.0, 56.0, 22.0], [5420.0, -92.0, 70.0, 26.0], [5780.0, -110.0, 80.0, 28.0]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, 3.0)
	for e in [[604.0, -196.0, 46.0, 22.0], [1984.0, -84.0, 38.0, 18.0], [3560.0, -170.0, 54.0, 24.0], [4470.0, -66.0, 34.0, 15.0], [5110.0, -180.0, 60.0, 26.0]]:
		k.mark(Kit.K.PATCH, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.052, 0.052, 0.054), 0.8)
	k.mark(Kit.K.SPLASH, Vector3(6300.0, GROUND - 40.0, -16.0), Vector2(200.0, 16.0), Kit.F.WALL, Color(0.055, 0.052, 0.048), 0.6)
	k.mark(Kit.K.RUN, Vector3(6196.0, 420.0, -16.0), Vector2(14.0, 40.0), Kit.F.WALL, Color(0.060, 0.056, 0.050), 0.6, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(6290.0, 330.0, -16.0), Vector2(56.0, 30.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 12.0)

# ── 빛 ──────────────────────────────────────────────────────

func _lights() -> void:
	st.skylight(-200.0, 6400.0, 400.0, 0.21, {"group": G.SKY})
	st.fill(-200.0, 6400.0, 420.0, 0.115, {"group": G.SKY, "z": 700.0, "col": Color(0.62, 0.78, 1.0)})      # 앞이 트여 있어 보는 쪽의 하늘빛도 앞면에 옅게 든다
	k.rect_light(Vector3(-240.0, 600.0, -2500.0), Vector3(900.0, 0.0, 0.0), Vector3(0.0, 70.0, 0.0), Vector3(0.0, -0.20, 1.0), Color(0.62, 0.78, 1.0), 25.0, 50.0, 84.0, G.MIST)
	var beam: Vector3 = (WATCH_TO - WATCH_AT).normalized()
	var u: Vector3 = Vector3.UP.cross(beam).normalized() * 5.0
	k.zone = "deep"
	k.card(WATCH_AT.z)
	st.lens(WATCH_AT, u, beam.cross(u).normalized() * 5.0, beam, 22000.0, {"group": G.WATCH, "col": Color(1.0, 0.86, 0.66), "inner": 2.6, "outer": 5.4, "shine": 7.0})
	k.uncard()
	k.zone = "near"
	st.fill(-200.0, 6400.0, 640.0, 0.10, {"group": G.LOW, "z": 420.0, "col": Color(0.66, 0.80, 1.0)})      # 하늘빛이 옹벽과 배수로에 고인 몫
