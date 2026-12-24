extends RefCounted

# 옥상길. 뒷골목과 같은 동네의 지붕이다. 가게 뒷문에서 시작해 옥탑 살림집의 마당, 세 지붕이 마주 보는 갈림길, 한 채뿐인 낡은 고층을 타고 승강기 기계실까지 오른다.
# 아래에서는 이웃집의 벽과 창이 가깝고 달빛이 들지 않는다. 오를수록 이웃 지붕이 발아래로 내려가고 하늘이 넓어지며, 창의 호박빛이 줄고 달빛이 세진다.
# 왼쪽은 더 높은 집이 끝까지 따라오고, 오른쪽은 벽돌집의 지붕에서 트인다. 그 지붕에 뒷골목에서 본 것과 같은 큰 간판이 등을 돌리고 서 있다.
#     python tools/bake/bake.py shoot rooftops_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view rooftops_0 <그림.jpg> --cam "640,2140;640,1600;640,1000;640,360"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Alley: GDScript = preload("res://tools/bake/rooms/back_alley_0.gd")      # 살림살이(빨래, 화분, 함지, 자전거)는 뒷골목의 것을 그대로 빌려 쓴다

const ROOM: String = "rooftops_0"
const GROUND: float = 2380.0
const EDGE: float = 9.0
const LEFT: float = -260.0                # 카메라에 보이지 않는 양 끝
const RIGHT: float = 1560.0

# 집들. 겉은 앞면의 z 다
const BLOCK_Z: float = -62.0              # 왼쪽의 높은 집
const BLOCK_X: float = 150.0
const BLOCK_Y: float = 613.0
const LOW_Z: float = -100.0               # 그 옆의 낮은 집. 비밀 환기구가 있다
const LOW_X: float = 326.0
const LOW_Y: float = 1453.0
const HOUSE0: float = 392.0               # 가운데 집
const HOUSE1: float = 890.0
const SHOP_Z: float = -130.0              # 아래층 가게의 뒷벽
const HUT_Z: float = -236.0               # 옥탑 살림집의 벽. 위층이 앞으로 나와 처마가 된다
const UP_Z: float = -130.0
const BASE_Z: float = -190.0              # 고층의 밑동
const TOWER0: float = 440.0
const TOWER1: float = 830.0
const TOWER_Z: float = -130.0
const TOP_Z: float = -156.0               # 꼭대기 기계실의 겉
const BRICK_Z: float = -66.0              # 오른쪽 벽돌집
const BRICK_X: float = 965.0
const BRICK_Y: float = 1453.0
const WELL := Rect2(1110.0, 1453.0, 140.0, 400.0)      # 벽돌집 속으로 파인 뜰. 비밀 옥상이 여기 있다
const WELL_Z: float = -226.0
const SIGN := Rect2(1016.0, 872.0, 420.0, 286.0)       # 큰길을 보고 선 간판
const SIGN_Z: float = -92.0

# 빛 묶음(비트)
enum G { SKY = 1, MOON = 2, SHOP = 4, HUT = 8, GLASS = 16, WELL = 32, HOME = 64, SIGN = 128, DOOR = 256, LOW = 512, FAR = 1024, PERCH = 2048 }

const BRICK: Color = Color(0.166, 0.108, 0.086)
const REDDISH: Color = Color(0.150, 0.086, 0.066)
const TILE: Color = Color(0.30, 0.31, 0.29)
const RENDER: Color = Color(0.172, 0.162, 0.144)       # 고층의 바랜 칠
const MINT: Color = Color(0.092, 0.106, 0.101)         # 왼쪽 집의 옅은 풀빛 칠
const PROOF: Color = Color(0.056, 0.078, 0.064)        # 옥상 바닥의 풀빛 방수 칠
const LAMP: Color = Color(1.0, 0.58, 0.28)
const CLEAN: Color = Color(0.168, 0.164, 0.150)      # 빤 흰 천

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var s: RefCounted = null
var al: RefCounted = null
var map: Dictionary = MapData.room("route_rooftops", 0)
var D: Array[Vector3] = []       # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ (G.LOW | G.FAR), "fog_lights": G.SKY,
		"fog": 0.00030, "fog_g": 0.42, "amb": Vector4(0.0040, 0.0066, 0.0112, 0.060),
		"fog_tint": Vector4(0.86, 0.94, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.0, 0.6),
	}

func zones() -> Dictionary:
	return {
		"near": {"scale": 1.46, "spp": 64},
		"mid": {"scale": 1.66, "spp": 64, "far": 9000.0, "together": 0.006},
		"deep": {"scale": 1.20, "spp": 48, "far": 16000.0, "together": 0.01, "lights": G.SKY | G.MOON | G.FAR},
		"low": {"scale": 1.12, "spp": 48, "lights": G.LOW, "fog_lights": 0},
	}.merged(Night.zones())

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	s = Night.new(kit, GROUND)
	al = Alley.new()
	al.k = k
	al.p = p
	al.st = st
	D = st.decks(map)
	_sky()
	k.zone = "deep"
	_sea()
	k.zone = "mid"
	_behind()
	k.zone = "near"
	floor_ = st.road(LEFT, RIGHT, GROUND, -430.0, EDGE, {"b": Vector4(0.94, 0.7, 0.62, 0.55)})
	_block()
	_low()
	_brick()
	_house()
	_tower()
	_top()
	_sign()
	_steps()
	_homes()
	_lights()
	_devices()

func dice(n: int) -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	d.seed = n * 7919 + 31
	return d

# ── 하늘과 먼 지붕 ──────────────────────────────────────────

func _sky() -> void:
	s.sky({"horizon": GROUND - 130.0, "clouds": 0.6, "seed": 41, "top": Color(0.0036, 0.0062, 0.0104), "low": Color(0.0138, 0.0208, 0.0300), "glow": Color(0.0226, 0.0116, 0.0046), "moon": Vector4(1062.0, GROUND - 470.0, 19.0, 0.19)})      # 먼 것의 높이도 바닥을 기준으로 적는다
	s.city(-40.0, 1320.0, GROUND + 130.0, 150.0, 300.0, 0.90, {"seed": 9, "haze": 0.50, "lit": 0.0})      # 안개를 다 입히면 하늘에 묻혀 유리 상자처럼 테두리만 남는다

# 발아래로 깔리는 먼 지붕 세 줄. 꼭대기에 오르면 이 지붕들 너머로 도시가 보인다
func _sea() -> void:
	for e in [[-2500.0, 1440.0, 130.0, 5], [-3500.0, 1560.0, 150.0, 6], [-4800.0, 1760.0, 170.0, 7]]:
		var z: float = e[0]
		var d: RandomNumberGenerator = dice(int(e[3]))
		var half: float = 720.0 * (1300.0 - z) / 1300.0
		k.card(z)
		var x: float = 640.0 - half
		while x < 640.0 + half:
			var w: float = d.randf_range(170.0, 420.0)
			var top: float = float(e[1]) + d.randf_range(-1.0, 1.0) * float(e[2])
			_far_house(x, x + w - d.randf_range(0.0, 46.0), top, z, d.randf_range(180.0, 340.0), d)
			x += w
		k.uncard()

# 먼 집 한 채. 난간벽을 두른 지붕에 옥탑방과 물통이 있고, 몇 집에만 불이 켜져 있다
func _far_house(x0: float, x1: float, top: float, z: float, deep: float, d: RandomNumberGenerator) -> void:
	var tint: Color = [Color(0.190, 0.178, 0.160), Color(0.170, 0.136, 0.118), Color(0.150, 0.172, 0.170)][d.randi_range(0, 2)]
	k.block(Vector3(x0, top, z - deep), Vector3(x1, top + 1300.0, z - 1.0), Kit.M.PLAIN, {"tint": tint, "b": Vector4(0.1, 0.0, 0.8, 0.0)})
	k.block(Vector3(x0 + 2.0, top - 1.0, z - deep), Vector3(x1 - 2.0, top + 2.0, z - 1.0), Kit.M.PLAIN, {"tint": Color(0.300, 0.330, 0.320), "b": Vector4(0.0, 0.0, 0.6, 0.0)})
	k.block(Vector3(x0, top - 20.0, z - 12.0), Vector3(x1, top, z - 1.0), Kit.M.PLAIN, {"tint": tint * 1.1})
	k.block(Vector3(x0, top - 26.0, z - deep), Vector3(x1, top, z - deep + 12.0), Kit.M.PLAIN, {"tint": tint * 0.9})
	var a: float = lerpf(x0, x1, d.randf_range(0.08, 0.55))
	var w: float = minf(d.randf_range(60.0, 120.0), x1 - a - 6.0)
	k.block(Vector3(a, top - d.randf_range(64.0, 104.0), z - deep + 20.0), Vector3(a + w, top, z - deep * 0.45), Kit.M.PLAIN, {"tint": tint * 0.95})
	if d.randf() < 0.6:
		var tx: float = lerpf(x0, x1, d.randf_range(0.66, 0.90))
		k.put(Kit.S.CYL, Vector3(tx, top - 56.0, z - deep * 0.5), Vector3(24.0, 26.0, 24.0), Kit.M.PLAIN, {"tint": Color(0.060, 0.080, 0.092)})
		k.block(Vector3(tx - 20.0, top - 32.0, z - deep * 0.5 - 20.0), Vector3(tx + 20.0, top, z - deep * 0.5 + 20.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.032, 0.034)})
	var y: float = top + 56.0
	while y < top + 520.0:      # 층마다 창. 켜진 층과 꺼진 층이 섞인다
		var some: float = 0.34 if d.randf() < 0.45 else 0.06
		var wx: float = x0 + d.randf_range(20.0, 50.0)
		while wx < x1 - 34.0:
			var ww: float = d.randf_range(30.0, 52.0)
			var on: bool = d.randf() < some
			k.block(Vector3(wx, y - 24.0, z - 2.0), Vector3(wx + ww, y + 22.0, z), Kit.M.GLOW if on else Kit.M.PLAIN, {"tint": LAMP if on else Color(0.018, 0.022, 0.028), "b": Vector4(d.randf_range(0.10, 0.42), 0.0, 0.0, 0.0) if on else Vector4(0.5, 0.0, 0.0, 0.0), "r": 0.2})
			wx += ww + d.randf_range(26.0, 70.0)
		y += d.randf_range(100.0, 118.0)

# ── 뒷집들 ──────────────────────────────────────────────────

func _behind() -> void:
	# [왼쪽, 오른쪽, 지붕, 밑, 겉의 z, 깊이, 재질, 색, 켜진 창의 비율, 씨앗]
	for e in [[236.0, 486.0, 1812.0, 2388.0, -430.0, 170.0, Kit.M.CONCRETE, RENDER * 0.62, 0.40, 11],
			[800.0, 1090.0, 1960.0, 2388.0, -430.0, 200.0, Kit.M.BRICK, BRICK * 0.8, 0.40, 12],
			[40.0, 404.0, 1296.0, 1910.0, -640.0, 210.0, Kit.M.CONCRETE, MINT * 0.72, 0.22, 13],
			[886.0, 1236.0, 1372.0, 2060.0, -640.0, 220.0, Kit.M.CONCRETE, RENDER * 0.72, 0.24, 14],
			[-160.0, 318.0, 1120.0, 1900.0, -1150.0, 260.0, Kit.M.BRICK, BRICK * 0.9, 0.18, 15],
			[1160.0, 1740.0, 1216.0, 1900.0, -1000.0, 270.0, Kit.M.CONCRETE, MINT * 0.8, 0.16, 16],
			[760.0, 1230.0, 1262.0, 2000.0, -1600.0, 260.0, Kit.M.CONCRETE, RENDER * 0.8, 0.14, 17]]:
		_back_house(e)

func _back_house(e: Array) -> void:
	var x0: float = e[0]
	var x1: float = e[1]
	var top: float = e[2]
	var foot: float = e[3]
	var z: float = e[4]
	var zb: float = z - float(e[5])
	var d: RandomNumberGenerator = dice(int(e[9]))
	k.mass(Vector3(x0, top, zb), Vector3(x1, foot, z), {"sides": "lrt"})
	k.block(Vector3(x0, top + 3.0, zb), Vector3(x1, foot, z), int(e[6]), {"tint": e[7], "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true, "r": 0.6})
	k.block(Vector3(x0, top, zb), Vector3(x1, top + 3.0, z), Kit.M.CONCRETE, {"tint": PROOF * 0.7, "b": Vector4(0.0, 0.0, 0.9, 0.9), "r": 0.4, "takes": true})
	k.close()
	st.parapet(x0, x1, top, z - 8.0, z, {"h": 26.0, "tint": (e[7] as Color) * 1.05})
	st.parapet(x0, x1, top, zb, zb + 8.0, {"h": 26.0, "tint": (e[7] as Color) * 0.9})
	var a: float = lerpf(x0, x1, d.randf_range(0.10, 0.44))
	var w: float = d.randf_range(86.0, 128.0)
	var h: float = d.randf_range(78.0, 100.0)
	var hz: float = zb + float(e[5]) * 0.56
	k.mass(Vector3(a, top - h, zb + 14.0), Vector3(a + w, top, hz), {"sides": "lrt"})      # 옥탑방
	k.block(Vector3(a, top - h + 4.0, zb + 14.0), Vector3(a + w, top, hz), Kit.M.CONCRETE, {"tint": (e[7] as Color) * 0.95, "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true})
	k.block(Vector3(a - 5.0, top - h, zb + 9.0), Vector3(a + w + 5.0, top - h + 4.0, hz + 6.0), Kit.M.PLAIN, st.DULL)
	k.close()
	var lit: bool = d.randf() < 0.55
	st.window(a + w * 0.36, top - h * 0.52, hz, w * 0.42, h * 0.40, {"lit": 0.42 if lit else 0.0, "light": LAMP, "style": float(d.randi_range(1, 3)), "spill": 4.0 if lit else 0.0, "group": G.HOME, "sill": false})
	st.door(a + w * 0.80, top, hz, {"w": 20.0, "h": h * 0.74, "power": 0.0, "step": 1.0})
	if x1 - a - w > 84.0:
		_tub_tank(a + w + 48.0, top, zb + float(e[5]) * 0.45)
	_aerial(a + w * 0.2, top - h, zb + 40.0, d.randf_range(56.0, 86.0), d.randf_range(0.7, 1.2))
	var y: float = top + 58.0
	while y < foot - 40.0:
		var x: float = x0 + d.randf_range(26.0, 44.0)
		while x < x1 - 26.0:
			var ww: float = 44.0 if d.randf() < 0.62 else 22.0
			var o: Dictionary = {"sill": ww > 30.0, "style": float(d.randi_range(1, 4))}
			if d.randf() < float(e[8]):
				o["lit"] = d.randf_range(0.14, 0.34)
				o["light"] = Color(1.0, d.randf_range(0.50, 0.66), d.randf_range(0.20, 0.36))
			al._pane(x + ww * 0.5, y, z, ww, 42.0 if ww > 30.0 else 20.0, o)
			x += ww + d.randf_range(30.0, 66.0)
		y += 104.0

# 옥상에 놓인 둥근 물통. 뒷골목의 옥상에 있던 것과 같은 물건이다
func _tub_tank(x: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.050, 0.068, 0.080))
	for e in [-15.0, 15.0]:
		k.bar(Kit.S.HBEAM, Vector3(x - 24.0, y - 9.0, z + float(e)), Vector3(x + 24.0, y - 9.0, z + float(e)), 3.0, 3.0, Kit.M.PAINT, {"tint": st.DEEP, "a": Vector4(0.8, 0.8, 0.0, 0.0)})
		for q in [-20.0, 20.0]:
			st.post(x + float(q), y - 7.0, y, z + float(e), 1.8, st.DEEP)
	k.put(Kit.S.CYL, Vector3(x, y - 38.0, z), Vector3(23.0, 26.0, 23.0), Kit.M.PAINT, {"tint": tint, "wear": 0.25, "r": 5.0, "b": Vector4(0.5, 0.0, 0.0, 0.8)})
	for q in [-56.0, -46.0, -30.0, -20.0]:
		k.put(Kit.S.TUBE, Vector3(x, y + float(q), z), Vector3(23.8, 1.1, 23.8), Kit.M.PAINT, {"tint": tint * 0.88, "wear": 0.3, "a": Vector4(2.0, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, Vector3(x, y - 65.0, z), Vector3(9.0, 2.4, 9.0), Kit.M.PAINT, {"tint": tint * 0.8, "r": 1.0})
	st.run([Vector3(x + 20.0, y - 18.0, z + 12.0), Vector3(x + 30.0, y - 18.0, z + 12.0), Vector3(x + 30.0, y, z + 12.0)], 1.4, {"tint": Parts.ZINC * 0.3, "mat": Kit.M.GALV, "bend": 3.0})
	st.settle(was)

# 지붕 위의 텔레비전 안테나
func _aerial(x: float, y: float, z: float, h: float, wide: float = 1.0) -> void:
	k.card(z)
	var tint: Color = st.DEEP * 1.3
	st.post(x, y - h, y, z, 1.2, tint)
	st.rod(Vector3(x - 24.0 * wide, y - h + 8.0, z), Vector3(x + 16.0 * wide, y - h + 5.0, z), 0.9, tint)
	for i in 6:
		var ax: float = x - 23.0 * wide + 7.4 * wide * float(i)
		var r: float = 10.0 - 1.1 * float(i)
		st.rod(Vector3(ax, y - h + 7.4 - r, z), Vector3(ax, y - h + 7.4 + r, z), 0.7, tint)
	st.rod(Vector3(x, y - h * 0.55, z), Vector3(x + 15.0, y, z), 0.7, tint)
	k.uncard()

# ── 왼쪽의 높은 집 ──────────────────────────────────────────

func _skin(tint: Color, seed_: int) -> Dictionary:
	return {"tint": tint, "b": Vector4(0.0, 0.0, 0.9, 0.7), "seed": seed_, "wear": 0.7, "r": 0.8, "takes": true}

func _block() -> void:
	var deep: float = BLOCK_Z - 290.0
	k.mass(Vector3(LEFT, BLOCK_Y, deep), Vector3(BLOCK_X, GROUND + 6.0, BLOCK_Z), {"sides": "rt"})
	k.block(Vector3(LEFT, BLOCK_Y + 4.0, deep), Vector3(BLOCK_X, GROUND + 6.0, BLOCK_Z), Kit.M.CONCRETE, _skin(MINT, 71))
	k.block(Vector3(LEFT, BLOCK_Y, deep), Vector3(BLOCK_X, BLOCK_Y + 4.0, BLOCK_Z), Kit.M.CONCRETE, {"tint": PROOF * 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.9), "takes": true})
	for e in [[704.0, -270.0, 34.0, 40.0, 0.0], [812.0, -268.0, 34.0, 40.0, 0.0], [806.0, -150.0, 24.0, 24.0, 0.0], [920.0, -270.0, 34.0, 40.0, 0.22], [1026.0, -150.0, 24.0, 24.0, 0.0], [1130.0, -270.0, 34.0, 40.0, 0.0], [1236.0, -270.0, 34.0, 40.0, 0.0], [1232.0, -150.0, 24.0, 24.0, 0.0], [1344.0, -268.0, 34.0, 40.0, 0.0]]:
		var c := Vector3(BLOCK_X, float(e[0]), float(e[1]))
		k.put(Kit.S.BOX, c, Vector3(1.4, float(e[3]) * 0.5 + 3.0, float(e[2]) * 0.5 + 3.0), Kit.M.PAINT, {"tint": Color(0.085, 0.088, 0.085), "wear": 0.6, "r": 0.4})
		k.put(Kit.S.BOX, c + Vector3(0.6, 0.0, 0.0), Vector3(1.2, float(e[3]) * 0.5, float(e[2]) * 0.5), Kit.M.PANE, {"tint": Color(1.0, 0.56, 0.25), "b": Vector4(float(e[4]), 0.0, 0.3, 2.0), "r": 0.1})
		k.put(Kit.S.BOX, c + Vector3(1.2, 0.0, 0.0), Vector3(1.2, float(e[3]) * 0.5, 0.9), Kit.M.PAINT, {"tint": Color(0.085, 0.088, 0.085), "wear": 0.6, "r": 0.2})
	for i in 7:
		k.block(Vector3(BLOCK_X - 1.0, 750.0 + 106.0 * float(i), deep), Vector3(BLOCK_X + 1.6, 754.0 + 106.0 * float(i), BLOCK_Z), Kit.M.CONCRETE, {"tint": MINT * 0.55, "b": Vector4(0.0, 0.0, 0.9, 0.9), "wear": 0.7})
	k.block(Vector3(BLOCK_X - 1.0, BLOCK_Y + 10.0, -206.0), Vector3(BLOCK_X + 2.6, GROUND, -200.0), Kit.M.PAINT, {"tint": Color(0.074, 0.076, 0.070), "wear": 0.6, "r": 1.6})
	k.mark(Kit.K.RUN, Vector3(BLOCK_X, 900.0, -240.0), Vector2(90.0, 200.0), Kit.F.SIDE, Color(0.044, 0.044, 0.041), 0.7, Vector4(7.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.DAMP, Vector3(BLOCK_X, 670.0, -210.0), Vector2(150.0, 60.0), Kit.F.SIDE, Color.BLACK, 0.6)
	k.close()
	st.parapet(LEFT, 92.0, BLOCK_Y, BLOCK_Z - 9.0, BLOCK_Z, {"tint": MINT * 1.05})
	for i in 16:      # 층마다 창 둘
		var y: float = 690.0 + 106.0 * float(i)
		if y > GROUND - 120.0:
			break
		var n: int = (i * 5 + 2) % 7
		al._pane(16.0, y, BLOCK_Z, 52.0, 44.0, {"lit": 0.30, "light": LAMP, "style": 2.0, "spill": 5.0, "group": G.HOME} if n == 1 else {"bars": n == 3})
		if i % 5 != 2:
			al._pane(106.0, y - 6.0, BLOCK_Z, 24.0, 22.0, {"lit": 0.22, "light": Color(1.0, 0.62, 0.34), "style": 1.0, "dust": 0.9} if n == 5 else {})
		if n in [0, 4, 5]:
			st.aircon(20.0, y + 46.0, BLOCK_Z, {"hang": true, "dir": 1.0 if n > 0 else -1.0, "pipe": 12.0})
		k.block(Vector3(LEFT, y + 60.0, BLOCK_Z - 2.0), Vector3(BLOCK_X + 1.0, y + 64.0, BLOCK_Z + 2.0), Kit.M.CONCRETE, {"tint": MINT * 0.55, "b": Vector4(0.0, 0.0, 0.9, 0.9), "wear": 0.7})      # 층을 가르는 띠
	al._stack(68.0, BLOCK_Y + 30.0, GROUND, BLOCK_Z, 3.8, [[842.0, 1.0], [1160.0, 1.0], [1478.0, 1.0], [1796.0, 1.0], [2008.0, 1.0]])

# ── 왼쪽의 낮은 집 ──────────────────────────────────────────

func _low() -> void:
	var deep: float = LOW_Z - 230.0
	k.mass(Vector3(BLOCK_X, LOW_Y, deep), Vector3(LOW_X, GROUND + 6.0, LOW_Z), {"sides": "rt"})
	k.block(Vector3(BLOCK_X, LOW_Y + 4.0, deep), Vector3(LOW_X, GROUND + 6.0, LOW_Z), Kit.M.BRICK, {"tint": BRICK, "b": Vector4(0.0, 0.0, 0.9, 0.7), "seed": 51, "wear": 0.0, "r": 0.0, "takes": true})
	k.block(Vector3(BLOCK_X, LOW_Y, deep), Vector3(LOW_X, LOW_Y + 4.0, LOW_Z), Kit.M.CONCRETE, {"tint": PROOF * 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.9), "takes": true})
	k.close()
	_slab(D[11], LOW_Z, {"tint": PROOF * 1.1, "feet": [168.0, 292.0]})
	st.parapet(BLOCK_X, LOW_X, LOW_Y, deep, deep + 9.0, {"tint": BRICK, "mat": Kit.M.BRICK})
	st.water_tank(258.0, LOW_Y, -212.0, {"r": 38.0, "h": 78.0, "legs": 56.0})
	for e in [[286.0, 1532.0, 46.0, 42.0, {}], [198.0, 1530.0, 30.0, 42.0, {}], [286.0, 1636.0, 46.0, 42.0, {"lit": 0.34, "light": Color(1.0, 0.54, 0.22), "style": 2.0}], [198.0, 1636.0, 30.0, 42.0, {"bars": true}],
			[286.0, 1742.0, 46.0, 42.0, {}], [198.0, 1742.0, 30.0, 42.0, {}], [288.0, 1850.0, 44.0, 42.0, {}], [288.0, 1958.0, 44.0, 42.0, {"lit": 0.30, "light": LAMP, "style": 3.0}], [288.0, 2064.0, 44.0, 42.0, {}],
			[288.0, 2170.0, 44.0, 42.0, {}], [288.0, 2276.0, 44.0, 42.0, {"bars": true}]]:
		al._pane(float(e[0]), float(e[1]), LOW_Z, float(e[2]), float(e[3]), e[4])
	st.aircon(288.0, 1904.0, LOW_Z, {"hang": true, "dir": -1.0, "pipe": 12.0})
	st.aircon(288.0, 2222.0, LOW_Z, {"hang": true, "dir": 1.0, "pipe": 12.0})
	st.downpipe(318.0, LOW_Y + 8.0, GROUND, LOW_Z, 2.8)

# 게임 면까지 내민 옥상 바닥. 앞 끝만 밝고 뒤는 풀빛 방수 칠이며, 벽에 박은 까치발이 받친다. z0 은 벽면이다.
# o: tint, wet(물이 고인 넓이), feet(까치발의 자리), drop, back(벽 너머로 이어지는 뒤 끝)
func _slab(d: Vector3, z0: float, o: Dictionary = {}) -> int:
	var y: float = d.z
	var zb: float = float(o.get("back", z0))
	var h: float = float(o.get("thick", 15.0))
	var m: int = k.mass(Vector3(d.x, y, zb), Vector3(d.y, y + h, 6.4), {"sides": "lrtb"})
	k.block(Vector3(d.x + 1.0, y, zb), Vector3(d.y - 1.0, y + h - 1.2, 0.0), Kit.M.FLOOR, {"tint": o.get("tint", PROOF), "b": Vector4(150.0, float(o.get("wet", 0.30)), 0.0, 0.0), "seed": int(y) % 1000, "takes": true})
	k.block(Vector3(d.x, y + 0.6, -5.0), Vector3(d.y, y + h, 6.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.86, "b": Vector4(0.0, 0.0, 0.8, 0.9), "r": 1.0, "wear": 0.8, "takes": true, "seed": int(y) % 997})
	st.lip(d.x + 0.4, d.y - 0.4, y, 3.6, 6.4)
	for e in o.get("feet", []):      # 까치발의 가로대는 밑면에 붙은 띠로 둔다. 따로 떼면 위에서 볼 때 바닥판을 뚫고 보인다
		k.block(Vector3(float(e) - 1.8, y + h - 3.0, z0), Vector3(float(e) + 1.8, y + h + 0.6, -8.0), Kit.M.PAINT, {"tint": st.DEEP, "wear": 0.5, "r": 0.3})
	k.close()
	_feet(o.get("feet", []), y + h, z0, float(o.get("drop", 46.0)), false)
	return m

# 벽에 볼트로 박은 세모 까치발
func _feet(xs: Array, y: float, z0: float, drop: float, flat: bool = true) -> void:
	var was: int = k._p.size()
	for e in xs:
		var x: float = float(e)
		if flat:
			st.bar(Vector3(x, y + 1.6, z0), Vector3(x, y + 1.6, -8.0), 1.8, 2.0, st.DEEP)
		st.bar(Vector3(x, y + drop, z0 + 1.0), Vector3(x, y + 3.0, -18.0), 1.7, 1.9, st.DEEP * 1.15)
		k.card(z0)
		p.bolted(Vector3(x, y + drop * 0.5 + 2.0, z0 + 1.8), Vector2(4.4, drop * 0.5 + 4.0), 1.8, st.DEEP, Vector2(5.2, maxf(drop * 0.5, 16.0)))
		k.uncard()
	st.settle(was)

# ── 오른쪽의 벽돌집 ─────────────────────────────────────────

func _brick() -> void:
	var skin: Dictionary = {"tint": REDDISH, "b": Vector4(0.0, 0.0, 0.9, 0.7), "seed": 57, "wear": 0.0, "r": 0.0, "takes": true}
	var m: int = st.wall_with(BRICK_X, RIGHT, BRICK_Y + 10.0, GROUND + 6.0, BRICK_Z, Kit.M.BRICK, skin, [Rect2(WELL.position.x, WELL.position.y, WELL.size.x, WELL.size.y + 15.0)], BRICK_Z + 400.0)      # 지붕의 뒤 끝까지 두꺼워야 옆에서 볼 때 지붕이 허공에 뜨지 않는다
	k.face(m, "l", Vector3(WELL.end.x, WELL.position.y, WELL_Z), Vector3(WELL.end.x + 12.0, WELL.end.y, BRICK_Z), {"tol": 4.0})
	k.solid(Vector3(WELL.position.x - 10.0, WELL.position.y + 10.0, WELL_Z - 20.0), Vector3(WELL.end.x + 10.0, WELL.end.y + 15.0, WELL_Z), Kit.M.CONCRETE, _skin(RENDER * 0.9, 58), {"sides": ""})
	# 지붕. 뜰을 비우고 세 조각으로 깔되 한 덩어리로 묶는다. 따로 두면 서로 묻힌 옆면이 윗면 그림에 검은 금으로 담긴다
	var roof: Dictionary = {"tint": PROOF * 0.5, "b": Vector4(0.0, 0.0, 0.9, 0.9), "takes": true, "seed": 59}
	var top: int = k.mass(Vector3(BRICK_X, BRICK_Y, -400.0), Vector3(RIGHT, BRICK_Y + 10.0, BRICK_Z), {"sides": "tl"})
	for e in [[BRICK_X, WELL.position.x, BRICK_Z], [WELL.end.x, RIGHT, BRICK_Z], [WELL.position.x - 1.0, WELL.end.x + 1.0, WELL_Z]]:
		k.block(Vector3(float(e[0]), BRICK_Y, -400.0), Vector3(float(e[1]), BRICK_Y + 10.0, float(e[2])), Kit.M.CONCRETE, roof)
	k.close()
	k.face(top, "l", Vector3(WELL.end.x, BRICK_Y, WELL_Z), Vector3(WELL.end.x + 12.0, BRICK_Y + 10.0, BRICK_Z), {"tol": 4.0})
	k.solid(Vector3(WELL.position.x, BRICK_Y + 0.6, WELL_Z - 3.0), Vector3(WELL.end.x, BRICK_Y + 10.0, WELL_Z), Kit.M.CONCRETE, roof, {"sides": ""})      # 뜰 뒤쪽 처마. 덩어리의 앞면에서 멀어 따로 굽는다
	st.parapet(WELL.end.x, RIGHT, BRICK_Y, BRICK_Z - 9.0, BRICK_Z, {"mat": Kit.M.BRICK, "tint": REDDISH})
	st.parapet(BRICK_X, RIGHT, BRICK_Y, -400.0, -391.0, {"mat": Kit.M.BRICK, "tint": REDDISH})
	_slab(D[9], BRICK_Z, {"feet": [986.0, 1084.0]})
	_slab(D[7], BRICK_Z, {"back": WELL_Z, "feet": [1128.0, 1226.0], "wet": 0.2})
	for i in 9:
		var y: float = 1530.0 + 104.0 * float(i)
		if y > GROUND - 60.0:
			break
		al._pane(1040.0, y, BRICK_Z, 48.0, 44.0, {"lit": 0.36, "light": Color(1.0, 0.54, 0.22), "style": 2.0, "spill": 5.0, "group": G.HOME} if i == 5 else ({"bars": true} if i > 5 else {}))
		al._pane(1306.0, y, BRICK_Z, 48.0, 44.0, {"lit": 0.26, "light": Color(1.0, 0.60, 0.30), "style": 1.0} if i == 3 else {})
		if y > WELL.end.y + 40.0:
			al._pane(1180.0, y, BRICK_Z, 40.0, 40.0, {})
		if i in [1, 4, 6]:
			st.aircon(1042.0, y + 46.0, BRICK_Z, {"hang": true, "dir": -1.0, "pipe": 12.0})
	al._stack(1090.0, BRICK_Y + 30.0, GROUND, BRICK_Z, 3.8, [[1640.0, -1.0], [1952.0, -1.0], [2160.0, 1.0]])
	# 뜰의 안쪽. 창 하나에 불이 켜져 있고, 누군가 여기서 쉬었다
	al._pane(1196.0, 1786.0, WELL_Z, 62.0, 50.0, {"lit": 0.46, "light": Color(1.0, 0.52, 0.20), "style": 2.0, "spill": 11.0, "group": G.WELL, "panes": 3})
	st.door(1134.0, 1853.0, WELL_Z, {"w": 30.0, "h": 74.0, "power": 0.0, "step": 0.6, "tint": Color(0.070, 0.062, 0.050)})
	for y in [1680.0, 1576.0]:
		al._pane(1180.0, float(y), WELL_Z, 50.0, 42.0, {})

# ── 가운데 집 ───────────────────────────────────────────────

func _house() -> void:
	# 가게. 골목으로 난 뒷벽이다
	var tiles: Dictionary = {"tint": TILE, "b": Vector4(12.4, 6.2, 0.95, 0.35), "seed": 61, "wear": 0.0, "r": 0.0, "takes": true}
	st.wall_with(HOUSE0, HOUSE1, D[1].z + 15.0, GROUND + 6.0, SHOP_Z, Kit.M.TILE, tiles, [], 160.0)
	al._pane(560.0, 2330.0, SHOP_Z, 76.0, 74.0, {"lit": 0.32, "light": Color(1.0, 0.54, 0.22), "style": 4.0, "dust": 0.4, "spill": 10.0, "group": G.SHOP, "panes": 3, "sill": false})
	st.door(480.0, GROUND, SHOP_Z, {"power": 0.0, "w": 36.0, "h": 78.0, "step": 0.6, "tint": Color(0.070, 0.062, 0.050)})
	p.shutter(700.0, 812.0, 2288.0, GROUND, SHOP_Z + 6.4, Color(0.064, 0.078, 0.078))
	al._pane(420.0, 2190.0, SHOP_Z, 24.0, 22.0, {})
	al._pane(720.0, 2196.0, SHOP_Z, 50.0, 42.0, {})
	al._pane(816.0, 2196.0, SHOP_Z, 50.0, 42.0, {"lit": 0.24, "light": Color(1.0, 0.62, 0.34), "style": 3.0})
	al._stack(866.0, D[1].z + 20.0, GROUND, SHOP_Z, 3.8, [[2176.0, -1.0], [2290.0, -1.0]])
	# 옥탑 살림집. 위층이 처마처럼 덮은 마당이다
	_slab(D[1], SHOP_Z, {"back": HUT_Z, "feet": [424.0, 618.0, 852.0], "wet": 0.42})
	st.wall_with(D[1].x, D[1].y, D[3].z + 14.0, D[1].z, HUT_Z, Kit.M.CONCRETE, _skin(RENDER * 0.9, 62), [], 60.0)
	for x in [430.0, 836.0]:
		k.solid(Vector3(float(x), D[3].z + 14.0, UP_Z - 20.0), Vector3(float(x) + 18.0, D[1].z, UP_Z - 2.0), Kit.M.CONCRETE, {"tint": RENDER * 0.7, "b": Vector4(0.0, 0.0, 0.9, 0.8), "r": 1.2, "takes": true}, {"sides": "lr"})
	st.door(528.0, D[1].z, HUT_Z, {"power": 0.0, "w": 34.0, "h": 76.0, "step": 1.0, "tint": Color(0.080, 0.088, 0.080)})
	al._pane(612.0, 2050.0, HUT_Z, 72.0, 52.0, {"lit": 0.36, "light": Color(1.0, 0.50, 0.18), "style": 2.0, "spill": 16.0, "group": G.HUT, "panes": 3})
	al._pane(720.0, 2044.0, HUT_Z, 48.0, 44.0, {"lit": 0.22, "light": Color(1.0, 0.56, 0.24), "style": 4.0, "spill": 4.0, "group": G.HUT})
	# 위층
	var up: Dictionary = _skin(RENDER, 63)
	k.mass(Vector3(HOUSE0 + 20.0, D[5].z + 15.0, UP_Z - 170.0), Vector3(HOUSE1 - 18.0, D[3].z + 14.0, UP_Z), {"sides": "b"})
	k.block(Vector3(HOUSE0 + 20.0, D[5].z + 15.0, UP_Z - 170.0), Vector3(HOUSE1 - 18.0, D[3].z + 14.0, UP_Z), Kit.M.CONCRETE, up)
	k.close()
	_slab(D[3], UP_Z, {"wet": 0.26})
	for e in [[470.0, 1812.0, 46.0, 44.0, {}], [560.0, 1812.0, 46.0, 44.0, {"lit": 0.30, "light": Color(1.0, 0.56, 0.24), "style": 2.0, "spill": 4.0, "group": G.HOME}], [672.0, 1806.0, 22.0, 20.0, {}],
			[470.0, 1724.0, 46.0, 30.0, {}], [560.0, 1724.0, 46.0, 30.0, {}], [672.0, 1724.0, 46.0, 30.0, {}]]:
		al._pane(float(e[0]), float(e[1]), UP_Z, float(e[2]), float(e[3]), e[4])
	al._stack(626.0, D[5].z + 20.0, D[3].z, UP_Z, 3.4, [[1772.0, 1.0]])
	# 계단을 덮은 유리 칸
	var gx0: float = 744.0
	var gx1: float = 854.0
	k.mass(Vector3(gx0, D[4].z + 15.0, UP_Z), Vector3(gx1, D[3].z, -38.0), {"sides": "l"})
	k.block(Vector3(gx0, D[4].z + 15.0, UP_Z), Vector3(gx1, D[3].z, -38.0), Kit.M.CONCRETE, _skin(RENDER * 0.72, 64))
	k.close()
	st.window(800.0, 1836.0, -38.0, 88.0, 84.0, {"lit": 0.30, "light": Color(1.0, 0.56, 0.25), "style": 1.0, "dust": 0.85, "spill": 9.0, "group": G.GLASS, "panes": 4, "sill": false})
	_slab(D[4], UP_Z, {"wet": 0.1, "tint": Parts.CONC_DARK * 0.5})
	# 갈림길의 지붕
	_slab(D[5], UP_Z, {"back": -330.0, "wet": 0.42, "feet": [430.0, 604.0, 858.0], "drop": 52.0})

# ── 낡은 고층 ───────────────────────────────────────────────

func _tower() -> void:
	var skin: Dictionary = _skin(RENDER, 66)
	st.wall_with(TOWER0, TOWER1, D[12].z + 14.0, D[5].z, BASE_Z, Kit.M.CONCRETE, _skin(RENDER * 0.8, 67), [], 120.0)
	k.mass(Vector3(TOWER0, D[20].z, TOWER_Z - 210.0), Vector3(TOWER1, D[12].z + 15.0, TOWER_Z), {"sides": "tb"})
	k.block(Vector3(TOWER0, D[20].z + 4.0, TOWER_Z - 210.0), Vector3(TOWER1, D[12].z + 15.0, TOWER_Z), Kit.M.CONCRETE, skin)
	k.block(Vector3(TOWER0, D[20].z, TOWER_Z - 210.0), Vector3(TOWER1, D[20].z + 4.0, TOWER_Z), Kit.M.CONCRETE, {"tint": PROOF * 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.9), "takes": true})
	k.close()
	_slab(D[12], TOWER_Z, {"feet": [456.0, 610.0, 764.0], "wet": 0.40})
	# 모서리 밖으로 나간 왼쪽 끝은 벽에 박은 받침 하나에서 뒤와 앞으로 갈라져 뻗은 버팀대 둘이 받친다
	var foot := Vector3(TOWER0 + 12.0, D[12].z + 112.0, TOWER_Z + 4.0)
	k.card(TOWER_Z + 6.0)
	p.bolted(Vector3(foot.x, foot.y, TOWER_Z + 1.8), Vector2(9.0, 15.0), 2.0, st.DEEP * 1.1, Vector2(12.0, 22.0))
	st.bar(foot, Vector3(D[12].x + 16.0, D[12].z + 17.0, TOWER_Z + 8.0), 2.6, 2.4, st.DEEP * 1.15)
	k.uncard()
	var far := Vector3(D[12].x + 22.0, D[12].z + 17.0, -20.0)
	k.fold(Vector2(far.x, far.z), Vector2(foot.x, foot.z), D[12].z + 14.0, foot.y + 4.0)
	st.bar(foot, far, 2.6, 2.4, st.DEEP * 1.15)
	k.unfold()
	_slab(D[14], TOWER_Z, {"feet": [456.0, 664.0, 806.0]})
	_slab(D[16], TOWER_Z, {"feet": [478.0, 652.0, 804.0], "wet": 0.2})
	_slab(D[18], TOWER_Z, {"feet": [456.0, 624.0, 812.0], "wet": 0.36})
	_slab(D[20], TOWER_Z, {"feet": [476.0, 650.0, 802.0]})
	for y in [1213.0, 993.0, 773.0, 553.0]:      # 옥상 참이 없는 층의 바닥 띠
		k.block(Vector3(TOWER0 - 1.0, float(y), TOWER_Z - 2.0), Vector3(TOWER1 + 1.0, float(y) + 5.0, TOWER_Z + 2.4), Kit.M.CONCRETE, {"tint": RENDER * 0.55, "b": Vector4(0.0, 0.0, 0.9, 0.9), "wear": 0.7})
	# [가운데 x, 가운데 y, 너비, 높이, 더할 것]
	for e in [[500.0, 1262.0, 50.0, 44.0, {}], [584.0, 1262.0, 50.0, 44.0, {"lit": 0.36, "light": Color(1.0, 0.54, 0.22), "style": 2.0, "spill": 6.0, "group": G.HOME}], [790.0, 1262.0, 40.0, 44.0, {}],
			[492.0, 1158.0, 50.0, 42.0, {}], [570.0, 1158.0, 22.0, 20.0, {}], [676.0, 1150.0, 50.0, 40.0, {}], [782.0, 1150.0, 50.0, 40.0, {}],
			[486.0, 1044.0, 46.0, 44.0, {}], [690.0, 1040.0, 50.0, 44.0, {"lit": 0.18, "light": Color(1.0, 0.60, 0.30), "style": 1.0, "dust": 0.9}], [786.0, 1042.0, 46.0, 44.0, {}],
			[494.0, 938.0, 50.0, 42.0, {}], [590.0, 938.0, 50.0, 42.0, {}], [690.0, 930.0, 22.0, 20.0, {}], [786.0, 932.0, 46.0, 38.0, {}],
			[560.0, 824.0, 50.0, 44.0, {}], [700.0, 824.0, 50.0, 44.0, {}], [786.0, 824.0, 40.0, 44.0, {"broken": 0.5}],
			[494.0, 712.0, 50.0, 40.0, {}], [590.0, 712.0, 50.0, 40.0, {}], [704.0, 718.0, 50.0, 42.0, {}], [790.0, 718.0, 40.0, 42.0, {}],
			[486.0, 604.0, 46.0, 44.0, {}], [700.0, 604.0, 50.0, 44.0, {"lit": 0.34, "light": Color(1.0, 0.54, 0.22), "style": 2.0, "spill": 6.0, "group": G.HOME}], [790.0, 604.0, 40.0, 44.0, {}],
			[494.0, 494.0, 50.0, 40.0, {}], [590.0, 494.0, 50.0, 40.0, {}], [704.0, 498.0, 50.0, 42.0, {}], [790.0, 498.0, 40.0, 42.0, {}]]:
		al._pane(float(e[0]), float(e[1]), TOWER_Z, float(e[2]), float(e[3]), e[4])
	for e in [[708.0, 1323.0], [592.0, 1103.0], [484.0, 883.0], [590.0, 663.0]]:
		st.door(float(e[0]), float(e[1]), TOWER_Z, {"power": 0.0, "w": 32.0, "h": 76.0, "step": 0.6})
	al._stack(640.0, D[20].z + 24.0, D[12].z, TOWER_Z, 3.8, [[1180.0, 1.0], [960.0, -1.0], [740.0, 1.0], [520.0, 1.0]])
	# 밑동의 벽. 막아 버린 창과 덧댄 판이 섞여 있다
	for e in [[492.0, 1604.0, 62.0, 46.0, {"bars": true}], [660.0, 1608.0, 44.0, 40.0, {}], [780.0, 1610.0, 46.0, 44.0, {"lit": 0.18, "light": Color(1.0, 0.58, 0.28), "style": 1.0, "dust": 0.9}],
			[480.0, 1500.0, 34.0, 42.0, {}], [572.0, 1496.0, 64.0, 48.0, {"lit": 0.26, "light": Color(1.0, 0.54, 0.22), "style": 3.0}], [776.0, 1500.0, 50.0, 42.0, {}],
			[500.0, 1398.0, 50.0, 40.0, {}], [676.0, 1398.0, 24.0, 22.0, {}], [780.0, 1396.0, 46.0, 42.0, {"bars": true}]]:
		al._pane(float(e[0]), float(e[1]), BASE_Z, float(e[2]), float(e[3]), e[4])
	k.block(Vector3(652.0, 1474.0, BASE_Z - 2.0), Vector3(704.0, 1522.0, BASE_Z + 1.0), Kit.M.BRICK, {"tint": BRICK * 0.9, "b": Vector4(0.0, 0.0, 0.9, 0.7), "seed": 82, "takes": true})
	k.block(Vector3(566.0, 1378.0, BASE_Z), Vector3(616.0, 1420.0, BASE_Z + 2.0), Kit.M.BOARD, {"tint": Color(0.084, 0.068, 0.052), "b": Vector4(12.0, 1.0, 0.0, 0.3), "takes": true, "seed": 83})
	st.aircon(480.0, 1550.0, BASE_Z, {"hang": true, "dir": 1.0, "pipe": 12.0})
	st.aircon(774.0, 1550.0, BASE_Z, {"hang": true, "dir": -1.0, "pipe": 12.0})
	al._stack(738.0, D[12].z + 20.0, D[5].z, BASE_Z, 3.4, [[1480.0, 1.0], [1584.0, -1.0]])
	st.door(584.0, D[5].z, BASE_Z, {"power": 0.0, "w": 36.0, "h": 78.0, "step": 0.6})

# ── 꼭대기. 승강기 기계실 탑 ────────────────────────────────

func _top() -> void:
	var y: float = D[20].z
	var tint: Color = RENDER * 1.02
	k.mass(Vector3(474.0, -44.0, TOP_Z - 170.0), Vector3(778.0, y, TOP_Z), {"sides": "tb"})
	k.block(Vector3(474.0, -36.0, TOP_Z - 170.0), Vector3(778.0, y, TOP_Z), Kit.M.CONCRETE, _cast(tint))
	k.close()
	k.solid(Vector3(464.0, -44.0, TOP_Z - 178.0), Vector3(788.0, -34.0, TOP_Z + 12.0), Kit.M.CONCRETE, {"tint": RENDER * 0.6, "b": Vector4(0.0, 0.0, 0.9, 0.9), "r": 1.0, "takes": true}, {"sides": "tb"})
	_slab(D[21], TOP_Z, {"wet": 0.24, "feet": [488.0, 568.0, 666.0], "thick": 18.0})      # 문 안쪽의 바닥이 밑으로 비치지 않게 조금 두껍다
	k.solid(Vector3(D[21].y, D[21].z, TOP_Z - 2.0), Vector3(703.0, D[21].z + 18.0, -15.8), Kit.M.CONCRETE, _cast(tint * 0.9), {"sides": "b"})      # 문 벽이 참보다 넓어서 모자란 만큼 턱을 내밀어 받친다
	# 기계실의 환기창과 사다리
	for e in [[528.0, 120.0], [734.0, 120.0]]:
		var r := Vector2(float(e[0]), float(e[1]))
		p.plate(Vector3(r.x - 25.0, r.y - 21.0, TOP_Z - 2.0), Vector3(r.x + 25.0, r.y + 21.0, TOP_Z + 1.8), st.DARK, 0.6)
		k.block(Vector3(r.x - 22.0, r.y - 18.0, TOP_Z), Vector3(r.x + 22.0, r.y + 18.0, TOP_Z + 2.0), Kit.M.PLAIN, st.HOLE)
		k.block(Vector3(r.x - 22.0, r.y - 18.0, TOP_Z + 1.8), Vector3(r.x + 22.0, r.y + 18.0, TOP_Z + 5.4), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": st.DARK, "a": Vector4(5.2, 0.8, 0.9, 0.0), "wear": 0.55})
	p.ladder(746.0, -60.0, y - 6.0, TOP_Z + 10.0, 7.0, st.DARK)
	_plant()
	_aerial(520.0, -44.0, -230.0, 118.0, 1.5)
	_aerial(574.0, -44.0, -280.0, 84.0, 1.1)
	st.parapet(TOWER0, 474.0, y, TOWER_Z - 9.0, TOWER_Z, {"tint": RENDER})

# 거푸집 자국이 남은 콘크리트. 기계실과 그 앞의 계단실이 한 벽으로 이어진다
func _cast(tint: Color) -> Dictionary:
	return {"tint": tint, "b": Vector4(152.0, 116.0, 0.9, 0.75), "seed": 68, "wear": 0.8, "r": 1.0, "takes": true}

# 기계실 벽에 붙은 것들. 전선관과 배전함이 왼쪽에, 물을 올리는 관이 오른쪽에 있다
func _plant() -> void:
	var z: float = TOP_Z
	p.cabinet(Vector3(488.0, 232.0, z), Vector3(526.0, 290.0, z + 13.0), Color(0.086, 0.100, 0.098))
	for e in [[496.0, 0.0], [506.0, 0.0]]:
		p.conduit(Vector3(float(e[0]), -34.0, z + 2.0), Vector3(float(e[0]), 232.0, z + 2.0), 1.5)
	p.conduit(Vector3(526.0, 250.0, z + 2.4), Vector3(574.0, 250.0, z + 2.4), 1.5)
	p.plate(Vector3(546.0, 243.0, z), Vector3(560.0, 257.0, z + 5.0), st.DARK, 0.5)
	st.run([Vector3(768.0, D[20].z - 58.0, z + 12.0), Vector3(768.0, 30.0, z + 12.0), Vector3(768.0, 30.0, z)], 3.2, {"tint": Color(0.074, 0.076, 0.070), "bend": 9.0})
	for e in [[768.0, 30.0], [700.0, D[20].z - 60.0]]:      # 관이 벽을 뚫고 들어가는 자리의 덮개
		k.card(z + 2.0)
		p.bolted(Vector3(float(e[0]), float(e[1]), z + 1.8), Vector2(8.6, 8.6), 1.8, st.DARK * 1.2, Vector2(13.0, 13.0))
		k.uncard()
	for y in [70.0, 176.0, 288.0]:
		p.plate(Vector3(761.0, float(y) - 2.0, z), Vector3(775.0, float(y) + 2.0, z + 17.0), st.DARK, 0.6)
	al._pane(530.0, 40.0, z, 44.0, 34.0, {"bars": true})
	st.wall_lamp(Vector3(556.0, 190.0, z), 26.0, {"power": 0.0, "feed": 50.0})

# 창 위에 덧댄 함석 차양. 벽에 두 줄로 매달려 있다
func _visor(x: float, y: float, z: float, w: float, tint: Color = Color(0.066, 0.082, 0.082)) -> void:
	var was: int = k._p.size()
	k.put(Kit.S.WAVE, Vector3(x, y, z + 12.0), Vector3(w * 0.5, 1.6, 13.0), Kit.M.TIN, {"rot": Vector3(16.0, 0.0, 0.0), "tint": tint, "a": Vector4(7.4, 1.2, 0.0, 0.0), "b": Vector4(48.0, 0.0, 0.5, 0.7)})
	p.plate(Vector3(x - w * 0.5, y + 2.4, z + 22.6), Vector3(x + w * 0.5, y + 5.4, z + 24.0), st.DARK, 0.6)
	for q in [-0.42, 0.42]:
		st.rod(Vector3(x + w * float(q), y - 15.0, z), Vector3(x + w * float(q), y + 2.0, z + 22.0), 0.8, st.DARK)
	st.settle(was)

# 벽을 타고 내린 전선 다발. 곳곳에서 묶여 있고 몇 가닥은 늘어졌다
func _cables(x: float, y0: float, y1: float, z: float, n: int) -> void:
	var d: RandomNumberGenerator = dice(int(x) + int(y0))
	k.card(z + 3.0)
	for i in n:
		var ox: float = x + 2.0 * float(i)
		var y: float = y0
		while y < y1 - 4.0:
			var to: float = minf(y + d.randf_range(70.0, 130.0), y1)
			p.sag(Vector3(ox, y, z + 2.0), Vector3(ox + d.randf_range(-1.0, 1.0), to, z + 2.0), d.randf_range(0.0, 3.0), 0.7)
			y = to
	var ty: float = y0 + 30.0
	while ty < y1:
		p.plate(Vector3(x - 2.4, ty, z), Vector3(x + 2.0 * float(n) + 0.8, ty + 2.4, z + 4.0), st.DEEP, 0.4)
		ty += d.randf_range(60.0, 96.0)
	k.uncard()

# ── 간판의 뒷면 ─────────────────────────────────────────────

func _sign() -> void:
	var r: Rect2 = SIGN
	var z: float = SIGN_Z
	var tint := Color(0.040, 0.043, 0.043)
	var d: RandomNumberGenerator = dice(78)
	k.card(z)
	var x: float = r.position.x
	var i: int = 0
	while x < r.end.x - 4.0:      # 판은 폭이 제각각이고 한 장은 떨어져 나갔다
		var to: float = minf(x + d.randf_range(44.0, 70.0), r.end.x)
		if r.end.x - to < 30.0:
			to = r.end.x
		var y: float = r.position.y
		var rows: Array = [0.36, 0.64] if i % 3 == 0 else ([0.58, 0.42] if i % 3 == 1 else [1.0])
		for n in rows.size():
			var h: float = r.size.y * float(rows[n])
			if not (i == 1 and n == 1):
				p.plate(Vector3(x - 0.4, y - 0.3, z - 10.0), Vector3(to + 0.4, y + h + 0.3, z - 8.4 + 0.5 * float(i % 2)), tint * d.randf_range(0.70, 1.20), 0.70)
			y += h
		x = to
		i += 1
	p.plate(Vector3(r.position.x - 2.0, r.position.y - 3.0, z - 11.0), Vector3(r.end.x + 2.0, r.position.y + 1.6, z - 5.0), tint * 0.8, 0.6, 1.0)
	p.plate(Vector3(r.position.x - 2.0, r.end.y - 1.6, z - 11.0), Vector3(r.end.x + 2.0, r.end.y + 3.0, z - 5.0), tint * 0.8, 0.6)
	for e in [[1024.0, true], [1096.0, true], [1126.0, false], [1174.0, false], [1272.0, true], [1400.0, true]]:      # 뒤에서 판을 붙든 틀. 벽돌집의 지붕에 선다
		var foot: float = BRICK_Y if bool(e[1]) else r.end.y + 18.0
		k.bar(Kit.S.HBEAM, Vector3(float(e[0]), r.position.y - 1.0, z), Vector3(float(e[0]), foot, z), 3.4, 3.4, Kit.M.PAINT, {"tint": tint * 0.62, "wear": 0.6, "a": Vector4(1.0, 0.9, 0.0, 0.0)})
	for t in [0.10, 0.50, 0.90]:
		var ry: float = r.position.y + r.size.y * float(t)
		k.bar(Kit.S.ANGLE, Vector3(r.position.x + 2.0, ry, z + 1.0), Vector3(r.end.x - 2.0, ry, z + 1.0), 2.8, 2.8, Kit.M.PAINT, {"tint": tint * 0.62, "wear": 0.6, "a": Vector4(0.9, 0.0, 0.0, 0.0)})
	for e in [[1024.0, 1096.0], [1272.0, 1174.0], [1272.0, 1400.0]]:      # 엇갈린 가새
		for q in [[0.10, 0.50], [0.50, 0.90]]:
			st.rod(Vector3(float(e[0]), r.position.y + r.size.y * float(q[1]), z + 3.0), Vector3(float(e[1]), r.position.y + r.size.y * float(q[0]), z + 3.0), 1.2, tint * 0.72)
	for e in [[1024.0, 1096.0], [1096.0, 1024.0], [1272.0, 1400.0], [1400.0, 1272.0]]:      # 다리의 가새
		st.rod(Vector3(float(e[0]), BRICK_Y - 6.0, z), Vector3(float(e[1]), r.end.y + 20.0, z), 1.5, tint * 0.7)
	k.bar(Kit.S.HBEAM, Vector3(1016.0, r.end.y + 16.0, z), Vector3(r.end.x, r.end.y + 16.0, z), 3.6, 3.4, Kit.M.PAINT, {"tint": tint * 0.6, "wear": 0.6, "a": Vector4(1.0, 0.9, 0.0, 0.0)})
	for e in [[1052.0, 0.70, 15.0, 12.0], [1222.0, 0.74, 13.0, 17.0]]:      # 등에 전기를 대는 상자
		var by: float = r.position.y + r.size.y * float(e[1])
		p.plate(Vector3(float(e[0]) - float(e[2]), by - float(e[3]), z - 4.0), Vector3(float(e[0]) + float(e[2]), by + float(e[3]), z + 7.0), tint * 1.7, 0.55)
	for e in [[0.06, 1.0], [0.24, 0.0], [0.45, 0.9], [0.66, 1.0], [0.9, 0.8]]:      # 위로 뻗은 팔과 그 끝의 등
		var lx: float = r.position.x + r.size.x * float(e[0])
		var ly: float = r.position.y - 25.0
		st.rod(Vector3(lx, r.position.y + 4.0, z + 2.0), Vector3(lx, ly + 5.0, z + 2.0), 1.3, tint * 0.7)
		st.rod(Vector3(lx, ly + 6.0, z + 2.0), Vector3(lx - 7.0, ly, z - 12.0), 1.2, tint * 0.7)
		k.put(Kit.S.BOX, Vector3(lx - 7.0, ly, z - 14.0), Vector3(12.0, 4.4, 5.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, -4.0), "tint": tint * 0.8, "wear": 0.5, "r": 1.6})
		if float(e[1]) > 0.0:
			k.put(Kit.S.BOX, Vector3(lx - 7.0, ly + 5.0, z - 14.0), Vector3(10.0, 1.0, 4.0), Kit.M.GLOW, {"rot": Vector3(0.0, 0.0, -4.0), "tint": LAMP, "b": Vector4(6.0 * float(e[1]), 0.0, 0.0, 0.0)})
	k.uncard()
	st.grating(1016.0, r.end.x + 10.0, r.end.y + 16.0, z + 2.0, z + 24.0, 2.6, tint * 0.6)      # 등을 갈러 다니는 좁은 길
	p.railing(1016.0, r.end.x + 10.0, r.end.y + 16.0, z + 22.0, 31.0, 47.0, tint * 0.8, 1.0, true)

# 저격수의 자리. 벽이나 틀에 까치발로 붙인 발판에 함석을 두르고 알전구를 달았다. 뒤판이 등을 받아 밝으므로 저격수의 윤곽이 멀리서도 보인다. z0 은 붙은 면이다
func _perch(d: Vector3, z0: float, feet: Array, power: float, side: float) -> void:
	st.shelf(d.x, d.y, d.z, z0, 6.4, {"feet": feet, "drop": 40.0})
	var x: float = (d.x + d.y) * 0.5
	var half: float = (d.y - d.x) * 0.5
	var zf: float = -26.0
	var tin: Dictionary = {"shape": Kit.S.WAVE, "tint": Color(0.150, 0.152, 0.146), "a": Vector4(7.4, 1.5, 0.0, 0.0), "b": Vector4(52.0, 90.0, 0.6, 0.6), "takes": true}
	k.card(z0 + 5.0)
	k.block(Vector3(x - half, d.z - 74.0, z0 + 1.0), Vector3(x + half, d.z - 0.6, z0 + 5.0), Kit.M.TIN, tin)
	k.uncard()
	for q in [-1.0, 1.0]:
		k.solid(Vector3(x + (half - 1.4) * float(q) - 1.0, d.z - 72.0, z0 + 5.0), Vector3(x + (half - 1.4) * float(q) + 1.0, d.z - 0.6, zf), Kit.M.PAINT, {"tint": Color(0.090, 0.092, 0.088), "wear": 0.66, "r": 0.3}, {"sides": "lr"})
	k.solid(Vector3(x - half - 3.0, d.z - 77.0, z0 + 1.0), Vector3(x + half + 3.0, d.z - 72.0, zf + 5.0), Kit.M.PAINT, {"tint": Color(0.060, 0.064, 0.064), "wear": 0.7, "b": Vector4(0.8, 0.0, 0.0, 1.0)}, {"sides": "tb"})
	var was: int = k._p.size()
	var at := Vector3(x + (half - 13.0) * side, d.z - 60.0, z0 + 24.0)
	p.rope(at - Vector3(0.0, 12.0, 0.0), at - Vector3(0.0, 4.0, 0.0), 0.8, Parts.BLACK)
	st.bulb(at, 3.0, power, {"group": G.PERCH, "shine": 6.0})
	st.settle(was)

# ── 디딤 ────────────────────────────────────────────────────

func _steps() -> void:
	# 가게의 함석 차양과 그 밑의 등
	st.shelf(D[0].x, D[0].y, D[0].z, SHOP_Z, 6.4, {"solid": true, "feet": [474.0, 646.0]})
	st.shade_lamp(Vector3(600.0, D[0].z + 26.0, -92.0), 9.0, 520.0, 14.0, {"group": G.SHOP, "col": LAMP, "shine": 7.0})
	# 실외기 받침
	st.stand(D[2].x, D[2].y, D[2].z, D[1].z, -108.0, 6.4, {"feet": [414.0, 512.0]})
	st.roof_unit(462.0, D[1].z, -100.0, {"w": 84.0, "h": 52.0, "d": 44.0, "legs": 16.0})
	# 비밀 뜰의 물통 받침
	st.stand(D[6].x, D[6].y, D[6].z, D[7].z, BRICK_Z, 6.4, {"feet": [1124.0, 1166.0]})
	# 오른쪽 지붕으로 건너는 쇠 통로
	st.shelf(D[8].x, D[8].y, D[8].z, BRICK_Z, 6.4, {"feet": [984.0, 1026.0]})
	for x in [856.0, 890.0]:
		for z in [BRICK_Z + 8.0, -8.0]:
			st.post(float(x), D[8].z + 6.0, D[5].z, float(z), 2.0, st.DEEP * 1.15)
			st.base(Vector3(float(x), D[5].z, float(z)), 5.0, st.DEEP)
	st.settle(k._p.size())
	# 왼쪽 지붕으로 건너는 널다리
	st.shelf(D[10].x, D[10].y, D[10].z, LOW_Z, 6.4, {"feet": [262.0, 312.0]})
	for x in [394.0, 428.0]:
		for z in [LOW_Z + 8.0, -8.0]:
			st.post(float(x), D[10].z + 6.0, D[5].z, float(z), 2.0, st.DEEP * 1.15)
			st.base(Vector3(float(x), D[5].z, float(z)), 5.0, st.DEEP)
	# 고층의 디딤. 문 위의 차양과 실외기 받침이 번갈아 온다
	st.shelf(D[13].x, D[13].y, D[13].z, TOWER_Z, 6.4, {"solid": true, "feet": [622.0, 730.0, 814.0]})
	st.shelf(D[15].x, D[15].y, D[15].z, TOWER_Z, 6.4, {"feet": [664.0, 742.0, 818.0]})
	st.shelf(D[17].x, D[17].y, D[17].z, TOWER_Z, 6.4, {"solid": true, "feet": [456.0, 544.0, 642.0]})
	st.shelf(D[19].x, D[19].y, D[19].z, TOWER_Z, 6.4, {"feet": [456.0, 548.0, 644.0]})
	_perch(D[22], SIGN_Z + 4.0, [1126.0, 1174.0], 90.0, 1.0)
	_perch(D[23], BLOCK_Z, [112.0, 144.0], 90.0, -1.0)

# ── 살림 ────────────────────────────────────────────────────

func _homes() -> void:
	_yard()
	_forks()
	_floors()
	_roofs()
	_lane()
	_fittings()
	_marks()
	_worn_lips()

# 가게 뒷골목
func _lane() -> void:
	al._crates(650.0, GROUND, SHOP_Z + 6.0, [2, 1])
	al._cans(838.0, GROUND, SHOP_Z + 8.0)
	for x in [416.0, 431.0]:
		al._gas(float(x), GROUND, SHOP_Z + 10.0)
	st.bags(908.0, GROUND, -170.0, 3)
	al._bike(1032.0, GROUND, BRICK_Z + 10.0)
	st.door(1180.0, GROUND, BRICK_Z, {"power": 260.0, "cold": false, "group": G.DOOR, "w": 34.0, "h": 76.0, "step": 0.6, "tint": Color(0.074, 0.066, 0.054)})
	al._pots(1226.0, GROUND, BRICK_Z + 8.0, 2)
	st.door(24.0, GROUND, BLOCK_Z, {"power": 0.0, "w": 34.0, "h": 76.0, "step": 0.6, "tint": Color(0.080, 0.088, 0.080)})
	al._mop(98.0, GROUND, BLOCK_Z + 7.0)
	st.aircon(286.0, GROUND, LOW_Z, {"w": 38.0, "h": 32.0, "d": 14.0, "dir": -1.0})
	_wash(LOW_X - 2.0, HOUSE0 + 2.0, 2030.0, -190.0, 2030.0, [[2, 13.0, 31.0, Color(0.050, 0.055, 0.066)], [1, 15.0, 22.0, Color(0.120, 0.088, 0.066)], [3, 11.0, 19.0, Color(0.110, 0.124, 0.122)]])

# 옥탑 살림집의 마당. 뒷골목의 옥상에서 본 빨래와 물통이 여기서는 손에 닿을 만큼 가깝다
func _yard() -> void:
	var y: float = D[1].z
	_wash(560.0, 752.0, y - 72.0, -146.0, y, [[0, 40.0, 45.0, Color(0.128, 0.094, 0.086), Color(0.060, 0.034, 0.034)], [4, 18.0, 27.0, Color(0.056, 0.070, 0.086)], [2, 13.0, 33.0, Color(0.086, 0.082, 0.068)], [3, 12.0, 21.0, CLEAN], [3, 12.0, 20.0, Color(0.100, 0.122, 0.128)], [3, 12.0, 22.0, CLEAN * 0.9], [5, 22.0, 9.0, CLEAN]])
	_tub_tank(806.0, y, -180.0)
	st.shade_lamp(Vector3(486.0, D[3].z + 66.0, -188.0), 10.0, 620.0, 40.0, {"group": G.HUT, "col": LAMP, "shine": 7.0})
	al._tub(668.0, y, -196.0)
	al._pots(566.0, y, HUT_Z + 10.0, 1)
	al._stool(706.0, y, -200.0)
	_jars(738.0, y, -214.0, 3)
	al._mop(560.0, y, HUT_Z + 6.0)
	al._gas(856.0, y, HUT_Z + 12.0)
	_rail_side(HOUSE1 - 12.0, y, HUT_Z + 4.0, -30.0)
	# 위층의 발코니
	al._pots(500.0, D[3].z, UP_Z + 8.0, 3)
	al._crates(690.0, D[3].z, UP_Z + 6.0, [1])
	st.aircon(446.0, D[3].z, UP_Z, {"w": 36.0, "h": 31.0, "d": 14.0, "dir": 1.0})
	p.railing(D[4].x + 2.0, D[4].y - 2.0, D[4].z, UP_Z + 8.0, 32.0, 46.0, st.DARK, 1.2)

# 세 지붕이 마주 보는 갈림길
func _forks() -> void:
	var y: float = D[5].z
	_bench(636.0, 752.0, y, -176.0, -104.0)
	al._pots(446.0, y, BASE_Z + 8.0, 4)
	al._crates(812.0, y, BASE_Z + 8.0, [2])
	_wash(446.0, 546.0, y - 66.0, -142.0, y, [[2, 13.0, 33.0, Color(0.042, 0.048, 0.062)], [6, 13.0, 21.0, CLEAN], [1, 15.0, 22.0, Color(0.128, 0.082, 0.070)], [3, 11.0, 19.0, Color(0.084, 0.104, 0.092)]])
	_rail_side(D[5].x + 3.0, y, -322.0, -112.0)
	_rail_side(D[5].y - 3.0, y, -322.0, -80.0)
	# 비밀 뜰
	al._stool(1222.0, D[7].z, WELL_Z + 26.0)
	al._pots(1206.0, D[7].z, WELL_Z + 6.0, 2)
	_wash(WELL.position.x + 2.0, WELL.end.x - 2.0, 1712.0, -196.0, 1712.0, [[3, 12.0, 21.0, Color(0.120, 0.100, 0.084)], [0, 32.0, 38.0, Color(0.112, 0.128, 0.132)], [6, 13.0, 20.0, CLEAN * 0.9], [5, 22.0, 9.0, CLEAN]])
	al._tub(1144.0, D[6].z, -40.0)
	# 두 널다리의 뒤 난간
	p.railing(D[10].x + 88.0, D[10].y - 2.0, D[10].z, LOW_Z + 8.0, 32.0, 40.0, st.DARK, 1.2)
	p.railing(D[8].x + 2.0, BRICK_X - 2.0, D[8].z, BRICK_Z + 8.0, 32.0, 40.0, st.DARK, 1.2)

# 고층의 옥상 참. 층마다 사는 사람이 다르다
func _floors() -> void:
	var z: float = TOWER_Z
	# 빨래터
	var y: float = D[12].z
	_washer(640.0, y, z + 4.0)
	al._tub(672.0, y, z + 20.0)
	_wash(474.0, 616.0, y - 70.0, -84.0, y, [[3, 13.0, 21.0, Color(0.092, 0.114, 0.124)], [6, 14.0, 21.0, CLEAN], [1, 16.0, 23.0, Color(0.076, 0.096, 0.076)], [0, 36.0, 42.0, CLEAN], [2, 13.0, 32.0, Color(0.076, 0.070, 0.062)]])
	al._crates(746.0, y, z + 4.0, [1])
	_rail_side(D[12].x + 3.0, y, z + 2.0, -26.0)
	# 푸성귀를 기르는 집
	y = D[14].z
	_vines(644.0, 744.0, y, z + 8.0)
	al._pots(452.0, y, z + 6.0, 4)
	al._stool(560.0, y, z + 18.0)
	_rail_side(D[14].y - 3.0, y, z + 2.0, -26.0)
	# 비어 가는 층. 실외기만 남았다
	y = D[16].z
	for e in [[560.0, 1.0], [616.0, -1.0], [742.0, 1.0]]:
		st.aircon(float(e[0]), y, z, {"w": 44.0, "h": 38.0, "d": 17.0, "dir": e[1]})
	_dish(796.0, y - 58.0, z + 4.0, 17.0)
	_rail_side(D[16].x + 3.0, y, z + 2.0, -26.0)
	# 비둘기를 치는 집
	y = D[18].z
	_coop(452.0, 556.0, y, z + 2.0, z + 46.0)
	al._bike(742.0, y, z + 8.0)
	_rail_side(D[18].y - 3.0, y, z + 2.0, -26.0)
	# 고층의 지붕
	y = D[20].z
	_tub_tank(802.0, y, -112.0)
	st.run([Vector3(476.0, y - 12.0, TOP_Z + 18.0), Vector3(700.0, y - 12.0, TOP_Z + 18.0), Vector3(700.0, y - 60.0, TOP_Z + 18.0), Vector3(700.0, y - 60.0, TOP_Z)], 4.0, {"tint": Color(0.074, 0.076, 0.070), "bend": 9.0})
	for x in [520.0, 636.0]:
		k.block(Vector3(float(x) - 5.0, y - 9.0, TOP_Z + 10.0), Vector3(float(x) + 5.0, y, TOP_Z + 26.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6})
	p.valve(Vector3(584.0, y - 12.0, TOP_Z + 24.0), 9.0)
	p.railing(D[21].x + 4.0, 572.0, D[21].z - 2.4, TOP_Z + 8.0, 33.0, 44.0, st.DARK, 1.2)
	# 받침 위의 실외기
	st.aircon(716.0, D[15].z, z + 2.0, {"w": 44.0, "h": 32.0, "d": 17.0, "dir": 1.0})
	st.aircon(800.0, D[15].z, z + 2.0, {"w": 36.0, "h": 31.0, "d": 15.0, "dir": -1.0})
	st.aircon(470.0, D[19].z, z + 2.0, {"w": 44.0, "h": 38.0, "d": 17.0, "dir": 1.0})
	_dish(604.0, D[19].z - 34.0, z + 4.0, 15.0)

# 벽에 덧댄 것들. 사는 사람이 저마다 달아서 자리도 크기도 고르지 않다
func _fittings() -> void:
	for e in [[16.0, 976.0, BLOCK_Z, 66.0], [16.0, 1612.0, BLOCK_Z, 66.0], [286.0, 1714.0, LOW_Z, 60.0], [288.0, 2246.0, LOW_Z, 58.0], [1040.0, 1816.0, BRICK_Z, 62.0], [1180.0, 2124.0, BRICK_Z, 54.0], [1306.0, 1710.0, BRICK_Z, 62.0],
			[470.0, 1784.0, UP_Z, 60.0], [492.0, 1130.0, TOWER_Z, 64.0], [790.0, 1234.0, TOWER_Z, 52.0], [700.0, 796.0, TOWER_Z, 62.0], [704.0, 470.0, TOWER_Z, 62.0]]:
		_visor(float(e[0]), float(e[1]), float(e[2]), float(e[3]))
	_cables(136.0, 690.0, 1640.0, BLOCK_Z, 3)
	_cables(972.0, 1500.0, 2330.0, BRICK_Z, 3)
	_cables(822.0, 470.0, 1318.0, TOWER_Z, 2)
	_cables(400.0, 2140.0, 2372.0, SHOP_Z, 2)
	_dish(1290.0, 1980.0, BRICK_Z + 2.0, 15.0)
	_dish(132.0, 1290.0, BLOCK_Z + 2.0, 13.0)

func _marks() -> void:
	# [종류, 가운데, 반 너비, 반 높이, 색, 세기, 갈래]
	var rust := Color(0.058, 0.040, 0.026)
	var grime := Color(0.044, 0.044, 0.041)
	for e in [[16.0, 768.0, BLOCK_Z], [16.0, 1086.0, BLOCK_Z], [106.0, 1400.0, BLOCK_Z], [16.0, 1830.0, BLOCK_Z], [286.0, 1590.0, LOW_Z], [198.0, 1698.0, LOW_Z], [1040.0, 1700.0, BRICK_Z], [1306.0, 2110.0, BRICK_Z], [1040.0, 2016.0, BRICK_Z],
			[500.0, 1312.0, TOWER_Z], [690.0, 1090.0, TOWER_Z], [494.0, 980.0, TOWER_Z], [786.0, 978.0, TOWER_Z], [560.0, 868.0, TOWER_Z], [590.0, 752.0, TOWER_Z], [790.0, 650.0, TOWER_Z], [494.0, 536.0, TOWER_Z], [672.0, 1846.0, UP_Z], [492.0, 1650.0, BASE_Z], [780.0, 1430.0, BASE_Z]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + 14.0, float(e[2])), Vector2(26.0, 34.0), Kit.F.WALL, grime, 0.62, Vector4(5.0, 0.45, 0.0, 0.0))
	for e in [[528.0, 176.0, 26.0, 60.0], [734.0, 178.0, 20.0, 70.0], [640.0, 8.0, 150.0, 46.0], [560.0, 398.0, 80.0, 40.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), TOP_Z), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, grime, 0.8, Vector4(6.0, 0.5, 0.0, 0.0))
	for e in [[60.0, 664.0, 110.0, 44.0, BLOCK_Z], [238.0, 1500.0, 90.0, 40.0, LOW_Z], [636.0, 500.0, 190.0, 40.0, TOWER_Z], [636.0, 720.0, 180.0, 36.0, TOWER_Z], [630.0, 1160.0, 190.0, 40.0, TOWER_Z], [640.0, 1730.0, 220.0, 34.0, UP_Z], [640.0, 1370.0, 190.0, 40.0, BASE_Z], [640.0, 1950.0, 230.0, 50.0, HUT_Z], [640.0, 2160.0, 240.0, 40.0, SHOP_Z]]:
		k.mark(Kit.K.DAMP, Vector3(float(e[0]), float(e[1]), float(e[4])), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 0.55)
	for e in [[30.0, 2364.0, 110.0, 18.0, BLOCK_Z], [240.0, 2362.0, 84.0, 20.0, LOW_Z], [560.0, 2368.0, 150.0, 14.0, SHOP_Z], [1100.0, 2364.0, 130.0, 18.0, BRICK_Z], [70.0, 2120.0, 12.0, 50.0, BLOCK_Z], [866.0, 2250.0, 12.0, 70.0, SHOP_Z], [1090.0, 2180.0, 13.0, 90.0, BRICK_Z], [640.0, 1650.0, 160.0, 16.0, BASE_Z], [620.0, 2098.0, 200.0, 12.0, HUT_Z]]:
		k.mark(Kit.K.MOSS, Vector3(float(e[0]), float(e[1]), float(e[4])), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.046, 0.060, 0.028), 0.75, Vector4(1.0, 0.0, 0.0, 0.0))
	for e in [[318.0, 2200.0, 12.0, 130.0, LOW_Z], [866.0, 2330.0, 12.0, 44.0, SHOP_Z], [640.0, 1240.0, 10.0, 60.0, TOWER_Z], [640.0, 620.0, 10.0, 60.0, TOWER_Z], [738.0, 1620.0, 10.0, 46.0, BASE_Z]]:
		k.mark(Kit.K.WET, Vector3(float(e[0]), float(e[1]), float(e[4])), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 0.8, Vector4(5.0, 0.6, 0.0, 0.0))
	for e in [[60.0, 1000.0, 40.0, 60.0, BLOCK_Z], [90.0, 1760.0, 34.0, 60.0, BLOCK_Z], [560.0, 1180.0, 50.0, 30.0, TOWER_Z], [740.0, 860.0, 50.0, 30.0, TOWER_Z], [700.0, 260.0, 40.0, 70.0, TOP_Z], [540.0, 1850.0, 50.0, 30.0, UP_Z]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), float(e[1]), float(e[4])), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 12.0)
	for e in [[SIGN.position.x + 60.0, 1000.0], [SIGN.position.x + 230.0, 940.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), SIGN_Z - 8.0), Vector2(40.0, 90.0), Kit.F.WALL, rust, 0.8, Vector4(5.0, 0.5, 0.0, 0.0))
	# 옥상 바닥을 덧바른 자리와 골목 바닥의 금
	for e in [[470.0, D[5].z, -70.0, 44.0, 22.0], [690.0, D[12].z, -60.0, 50.0, 20.0], [560.0, D[14].z, -70.0, 40.0, 18.0], [720.0, D[1].z, -90.0, 50.0, 26.0], [600.0, D[18].z, -60.0, 46.0, 18.0]]:
		k.mark(Kit.K.PATCH, Vector3(float(e[0]), float(e[1]), float(e[2])), Vector2(float(e[3]), float(e[4])), Kit.F.TOP, Color(0.040, 0.050, 0.046), 0.7)
	for e in [[250.0, -60.0, 60.0, 22.0], [960.0, -80.0, 50.0, 24.0]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, 3.0)

# 달빛을 바로 받는 방이라 앞 턱의 흰 칠이 다른 방보다 하얗게 뜬다. 칠을 낮춰 다른 방과 같은 밝기로 맞춘다
func _worn_lips() -> void:
	for e in k._p:
		if e["tint"] == Parts.LIP:
			e["tint"] = Parts.LIP * 0.60

# 밟을 수 없는 이웃 지붕
func _roofs() -> void:
	# 왼쪽 높은 집
	_coop(-20.0, 74.0, BLOCK_Y, -196.0, -130.0)
	_aerial(20.0, BLOCK_Y, -260.0, 128.0, 1.3)
	_aerial(110.0, BLOCK_Y, -310.0, 96.0, 1.0)
	_wash(-60.0, 84.0, BLOCK_Y - 70.0, -238.0, BLOCK_Y, [[0, 34.0, 40.0, CLEAN], [2, 13.0, 32.0, Color(0.060, 0.064, 0.072)], [4, 18.0, 26.0, CLEAN * 0.9], [3, 12.0, 20.0, Color(0.128, 0.086, 0.076)], [3, 12.0, 21.0, Color(0.100, 0.118, 0.110)]])
	# 왼쪽 낮은 집
	_aerial(168.0, LOW_Y, -300.0, 104.0, 1.0)
	# 오른쪽 벽돌집
	_tub_tank(1212.0, BRICK_Y, -300.0)
	_aerial(1000.0, BRICK_Y, -330.0, 116.0, 1.2)
	_aerial(1060.0, BRICK_Y, -260.0, 88.0, 0.9)
	st.roof_unit(1330.0, BRICK_Y, -240.0, {"w": 96.0, "h": 46.0, "d": 60.0})
	# 집과 집 사이에 걸린 줄. 빨래와 전선이다
	_wash(BLOCK_X + 2.0, TOWER0 - 2.0, 1150.0, -176.0, 1150.0, [[5, 22.0, 9.0, CLEAN], [4, 18.0, 28.0, CLEAN], [4, 18.0, 27.0, Color(0.086, 0.104, 0.124)], [1, 16.0, 23.0, Color(0.092, 0.088, 0.082)], [0, 46.0, 50.0, Color(0.072, 0.088, 0.084), Color(0.140, 0.136, 0.120)], [2, 14.0, 34.0, Color(0.048, 0.052, 0.060)], [2, 13.0, 31.0, Color(0.096, 0.084, 0.066)], [3, 12.0, 21.0, Color(0.122, 0.096, 0.090)]])
	for e in [[Vector3(150.0, 830.0, -150.0), Vector3(440.0, 792.0, -150.0), 26.0], [Vector3(150.0, 838.0, -156.0), Vector3(440.0, 806.0, -156.0), 38.0], [Vector3(150.0, 1040.0, -140.0), Vector3(440.0, 1016.0, -140.0), 22.0],
			[Vector3(830.0, 742.0, -140.0), Vector3(1024.0, 884.0, -100.0), 30.0], [Vector3(830.0, 1180.0, -150.0), Vector3(1024.0, 1262.0, -96.0), 34.0], [Vector3(326.0, 1902.0, -160.0), Vector3(412.0, 1880.0, -160.0), 12.0],
			[Vector3(872.0, 1836.0, -140.0), Vector3(965.0, 1790.0, -110.0), 14.0], [Vector3(872.0, 1850.0, -140.0), Vector3(965.0, 1812.0, -110.0), 20.0]]:
		p.sag(e[0], e[1], float(e[2]), 0.9)

# 빨랫줄. foot 까지 기둥을 세운다(y 와 같으면 벽에서 벽으로 건넌 줄이다). goods 는 걸린 차례대로 [무엇, 너비, 길이, 색] 이다.
# 돌풍의 방향이 번번이 바뀌므로 잔잔할 때의 모습으로 둔다.
func _wash(x0: float, x1: float, y: float, z: float, foot: float, goods: Array) -> void:
	var d: RandomNumberGenerator = dice(int(x0) * 3 + int(y))
	k.card(z)
	for x in [x0, x1]:
		st.post(float(x), y - 6.0, foot, z, 1.5, st.DEEP * 1.2)
		st.rod(Vector3(float(x) - 9.0, y - 2.0, z), Vector3(float(x) + 9.0, y - 2.0, z), 1.0, st.DEEP * 1.2)
	p.sag(Vector3(x0, y - 2.0, z), Vector3(x1, y - 2.0, z), 7.0, 0.5)
	var wide: Array[float] = []
	var room: float = x1 - x0 - 8.0
	for e in goods:
		wide.append(float(e[1]) + (9.0 if int(e[0]) in [1, 4] else 0.0))
		room -= wide[-1]
	var share: Array[float] = []      # 사이는 고르지 않게 나눈다
	var all: float = 0.0
	for i in goods.size() + 1:
		share.append(d.randf_range(0.35, 1.65))
		all += share[-1]
	var x: float = x0 + 4.0
	for i in goods.size():
		var e: Array = goods[i]
		x += room * share[i] / all + wide[i] * 0.5
		var t: float = (x - x0) / (x1 - x0)
		_cloth(int(e[0]), Vector3(x, y - 2.0 + 28.0 * t * (1.0 - t), z), float(e[1]), float(e[2]), e[3], e[4] if e.size() > 4 else Color(0.0, 0.0, 0.0, 0.0), d)
		x += wide[i] * 0.5
	k.uncard()

# 빨래 한 점. kind 는 0 홑이불(edge 를 적으면 단을 댄 담요), 1 반소매, 2 바지, 3 수건, 4 긴소매, 5 양말을 문 집게걸이, 6 민소매
func _cloth(kind: int, at: Vector3, w: float, h: float, tint: Color, edge: Color, d: RandomNumberGenerator) -> void:
	var hang: Quaternion = Quaternion.from_euler(Vector3(deg_to_rad(d.randf_range(-6.0, 9.0)), 0.0, deg_to_rad(d.randf_range(-2.6, 2.6))))
	var n: int = d.randi_range(1, 400)
	# 천 조각 하나. off 는 줄에 문 자리에서 잰 가운데, fold 는 주름의 간격과 깊이다
	var piece: Callable = func(off: Vector3, half: Vector2, fold: Vector2, col: Color, turn: float, thick: float) -> void:
		var deep: float = fold.y * 1.6
		k.put(Kit.S.CLOTH, at + hang * off, Vector3(half.x + deep, half.y + deep, thick + deep + fold.y * 0.8), Kit.M.PLAIN,
			{"quat": hang * Quaternion(Vector3(0.0, 0.0, 1.0), deg_to_rad(turn)), "tint": col, "r": 0.4, "a": Vector4(fold.x, fold.y, 0.0, 0.0), "wear": 0.0, "takes": false, "seed": n})
	match kind:
		0:
			piece.call(Vector3(0.0, h * 0.5 + 2.4, -2.6), Vector2(w * 0.5 - 0.8, h * 0.5 + 2.4), Vector2(8.0, 0.9), tint * 0.74, 0.0, 0.5)      # 줄 너머로 넘긴 뒷자락
			piece.call(Vector3(0.0, h * 0.5, 1.4), Vector2(w * 0.5, h * 0.5), Vector2(d.randf_range(8.5, 11.5), 1.5), tint, 0.0, 0.6)
			if edge.a > 0.0:
				k.put(Kit.S.BOX, at + hang * Vector3(0.0, h - 3.4, 2.4), Vector3(w * 0.5 + 0.2, 3.2, 2.2), Kit.M.PLAIN, {"quat": hang, "tint": edge, "r": 1.0, "wear": 0.0, "takes": false})
		1:
			piece.call(Vector3(0.0, h * 0.5, 0.0), Vector2(w * 0.5, h * 0.5), Vector2(6.2, 0.8), tint, 0.0, 0.7)
			for s_ in [-1.0, 1.0]:
				piece.call(Vector3((w * 0.5 + 1.7) * float(s_), 6.2, -0.2), Vector2(2.9, 5.4), Vector2(5.0, 0.4), tint * 0.94, -31.0 * float(s_), 0.8)
			k.put(Kit.S.BOX, at + hang * Vector3(0.0, 0.9, 0.6), Vector3(2.7, 1.2, 1.9), Kit.M.PLAIN, {"quat": hang, "tint": tint * 0.30, "r": 0.7, "wear": 0.0, "takes": false})
		2:
			k.put(Kit.S.BOX, at + hang * Vector3(0.0, 2.4, 0.0), Vector3(w * 0.5, 2.6, 1.7), Kit.M.PLAIN, {"quat": hang, "tint": tint * 0.86, "r": 0.6, "wear": 0.0, "takes": false})
			for s_ in [-1.0, 1.0]:
				var one: float = d.randf_range(-1.6, 0.8)
				piece.call(Vector3((w * 0.25 + 0.2) * float(s_) , h * 0.5 + 1.6, 0.0), Vector2(w * 0.225, h * 0.5 - 1.6 + one * 0.6), Vector2(5.4, 0.55), tint * (1.0 if s_ > 0.0 else 0.92), (one - 1.4) * float(s_), 0.9)
		3:
			piece.call(Vector3(0.0, h * 0.5, 0.0), Vector2(w * 0.5, h * 0.5), Vector2(7.0, 0.6), tint, 0.0, 0.7)
			k.put(Kit.S.BOX, at + hang * Vector3(0.0, h * 0.80, 0.4), Vector3(w * 0.5 - 0.4, 0.9, 1.7), Kit.M.PLAIN, {"quat": hang, "tint": tint * 0.52, "r": 0.4, "wear": 0.0, "takes": false})
		4:
			piece.call(Vector3(0.0, h * 0.5, 0.0), Vector2(w * 0.5, h * 0.5), Vector2(6.8, 0.8), tint, 0.0, 0.7)
			for s_ in [-1.0, 1.0]:
				piece.call(Vector3((w * 0.5 + 1.9) * float(s_), h * 0.43, 0.6), Vector2(2.3, h * 0.41), Vector2(4.6, 0.45), tint * 0.92, (-6.0 - d.randf_range(0.0, 5.0)) * float(s_), 0.8)
			k.put(Kit.S.BOX, at + hang * Vector3(0.0, h * 0.48, 1.0), Vector3(0.45, h * 0.44, 1.5), Kit.M.PLAIN, {"quat": hang, "tint": tint * 0.62, "r": 0.2, "wear": 0.0, "takes": false})
			k.put(Kit.S.BOX, at + hang * Vector3(0.0, 1.0, 0.8), Vector3(3.4, 1.5, 2.0), Kit.M.PLAIN, {"quat": hang, "tint": tint * 0.72, "r": 0.7, "wear": 0.0, "takes": false})
		5:
			st.rod(at + Vector3(0.0, -1.0, 0.0), at + Vector3(0.0, 5.0, 0.0), 0.7, st.DARK)
			st.rod(at + Vector3(-w * 0.5, 5.0, 0.0), at + Vector3(w * 0.5, 5.0, 0.0), 0.9, Color(0.080, 0.104, 0.116))
			var pair: Array[Color] = [CLEAN, Color(0.044, 0.050, 0.064), Color(0.104, 0.104, 0.098), Color(0.112, 0.074, 0.066)]
			var sx: float = -w * 0.5 + 1.8
			for i in 6:
				if d.randf() > 0.14:
					var long_: float = d.randf_range(3.6, 5.0) if i < 4 else d.randf_range(2.6, 3.4)
					k.put(Kit.S.BOX, at + Vector3(sx, 6.4 + long_, 0.0), Vector3(1.35, long_, 0.9), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, d.randf_range(-5.0, 5.0)), "tint": pair[i / 2], "r": 0.6, "wear": 0.0, "takes": false})
				sx += (w - 3.6) / 5.0
			return
		6:
			piece.call(Vector3(0.0, h * 0.5 + 2.6, 0.0), Vector2(w * 0.5, h * 0.5 - 2.6), Vector2(6.0, 0.7), tint, 0.0, 0.7)
			for s_ in [-1.0, 1.0]:
				k.put(Kit.S.BOX, at + hang * Vector3(w * 0.30 * float(s_), 3.2, 0.0), Vector3(1.5, 3.8, 1.2), Kit.M.PLAIN, {"quat": hang, "tint": tint, "r": 0.5, "wear": 0.0, "takes": false})
	# 집게. 옷마다 빛깔이 다르다
	var peg: Color = [Color(0.140, 0.082, 0.070), Color(0.070, 0.096, 0.128), Color(0.150, 0.148, 0.136), Color(0.074, 0.104, 0.080)][n % 4]
	for s_ in ([-1.0, 0.0, 1.0] if kind == 0 else [-1.0, 1.0]):
		k.put(Kit.S.BOX, at + Vector3((w * 0.5 - 2.2) * float(s_), -0.2, 0.0), Vector3(0.8, 2.3, 3.2 if kind == 0 else 2.2), Kit.M.PAINT, {"tint": peg, "wear": 0.0, "r": 0.2, "takes": false})

# 옥상 끝을 막은 난간. 앞뒤로 뻗어 있어 비스듬히 보인다
func _rail_side(x: float, y: float, z0: float, z1: float, h: float = 33.0) -> void:
	k.fold(Vector2(x, z0), Vector2(x, z1), y - h - 2.0, y + 1.0)
	var n: int = maxi(2, int(roundf((z1 - z0) / 42.0)))
	for i in n + 1:
		st.post(x, y - h, y, lerpf(z0 + 1.4, z1 - 1.4, float(i) / float(n)), 1.3, st.DARK)
	for q in [h - 1.2, h * 0.52]:
		st.rod(Vector3(x, y - float(q), z0), Vector3(x, y - float(q), z1), 1.3, st.DARK)
	k.unfold()

# 세탁기. 문을 열어 둔 채 밖에 내놓았다
func _washer(x: float, y: float, z: float) -> void:
	var was: int = k._p.size()
	var tint := Color(0.215, 0.212, 0.198)
	k.block(Vector3(x - 10.5, y - 29.0, z), Vector3(x + 10.5, y - 1.4, z + 19.0), Kit.M.PAINT, {"tint": tint, "wear": 0.5, "r": 1.6, "b": Vector4(0.8, 0.0, 0.0, 0.8), "takes": true})
	k.block(Vector3(x - 9.4, y - 27.4, z + 18.4), Vector3(x + 9.4, y - 23.0, z + 19.6), Kit.M.PAINT, {"tint": tint * 0.5, "wear": 0.3, "r": 0.4})
	st.disc(Vector3(x, y - 12.6, z + 19.2), 7.6, 0.6, Kit.M.PAINT, {"tint": tint * 0.72, "wear": 0.4})
	st.disc(Vector3(x, y - 12.6, z + 19.8), 5.8, 0.5, Kit.M.PANE, {"tint": Color(0.05, 0.05, 0.05), "b": Vector4(0.0, 0.0, 0.5, 1.0)})
	for q in [-7.0, 7.0]:
		st.post(x + float(q), y - 1.6, y, z + 15.0, 1.4, Parts.BLACK, Kit.M.RUBBER)
	st.run([Vector3(x + 8.0, y - 24.0, z + 2.0), Vector3(x + 17.0, y - 24.0, z + 2.0), Vector3(x + 17.0, y - 58.0, z + 2.0)], 1.0, {"mat": Kit.M.RUBBER, "tint": Color(0.050, 0.050, 0.048), "bend": 4.0})
	st.settle(was)

# 장독. 뚜껑을 덮어 옥상 구석에 모아 두었다
func _jars(x: float, y: float, z: float, n: int) -> void:
	var d: RandomNumberGenerator = dice(int(x) + int(y))
	var was: int = k._p.size()
	var cx: float = x
	for i in n:
		var r: float = d.randf_range(7.5, 11.5)
		var h: float = r * d.randf_range(2.1, 2.5)
		var tint: Color = Color(0.074, 0.044, 0.030) * d.randf_range(0.8, 1.15)
		var how: Dictionary = {"tint": tint, "wear": 0.12, "b": Vector4(0.2, 0.0, 0.0, 0.0), "r": 1.0}
		k.put(Kit.S.BALL, Vector3(cx, y - h * 0.54, z + float(i % 2) * 5.0), Vector3(r, h * 0.50, r), Kit.M.PAINT, how)
		k.put(Kit.S.CYL, Vector3(cx, y - 2.4, z + float(i % 2) * 5.0), Vector3(r * 0.66, 2.4, r * 0.66), Kit.M.PAINT, how)
		k.put(Kit.S.CYL, Vector3(cx, y - h * 0.96, z + float(i % 2) * 5.0), Vector3(r * 0.74, 1.6, r * 0.74), Kit.M.PAINT, how)
		k.put(Kit.S.CONE, Vector3(cx, y - h * 1.07, z + float(i % 2) * 5.0), Vector3(r * 0.84, 2.2, r * 0.84), Kit.M.PAINT, how.merged({"a": Vector4(2.0, r * 0.84, 0.0, 0.0)}))
		cx += r * 2.0 + d.randf_range(0.6, 3.0)
	st.settle(was)

# 평상. 널을 깐 낮은 마루에 돗자리와 주전자가 있다
func _bench(x0: float, x1: float, y: float, z0: float, z1: float) -> void:
	k.mass(Vector3(x0, y - 14.0, z0), Vector3(x1, y, z1), {"sides": "lrt", "hollow": true})
	k.block(Vector3(x0, y - 14.0, z0), Vector3(x1, y - 11.0, z1), Kit.M.BOARD, {"tint": Color(0.058, 0.046, 0.034), "b": Vector4(13.0, 0.9, 0.0, 0.3), "takes": true, "seed": 81})
	k.block(Vector3(x0 + 2.0, y - 11.0, z1 - 3.4), Vector3(x1 - 2.0, y - 6.4, z1 - 0.6), Kit.M.WOOD, {"tint": Color(0.050, 0.038, 0.028), "wear": 0.6})
	for x in [x0 + 5.0, (x0 + x1) * 0.5, x1 - 5.0]:
		k.block(Vector3(float(x) - 2.6, y - 11.0, z1 - 7.0), Vector3(float(x) + 2.6, y, z1 - 1.0), Kit.M.WOOD, {"tint": Color(0.044, 0.034, 0.026), "wear": 0.6})
	k.close()
	k.card(z1 - 30.0)      # 주전자
	k.put(Kit.S.BALL, Vector3(x0 + 34.0, y - 19.6, z1 - 30.0), Vector3(6.6, 5.4, 6.6), Kit.M.STEEL, {"tint": Parts.BARE * 0.5, "r": 0.6})
	st.run([Vector3(x0 + 39.0, y - 19.0, z1 - 30.0), Vector3(x0 + 45.0, y - 24.0, z1 - 30.0)], 1.1, {"mat": Kit.M.STEEL, "tint": Parts.BARE * 0.5})
	st.run([Vector3(x0 + 29.0, y - 23.0, z1 - 30.0), Vector3(x0 + 30.0, y - 30.0, z1 - 30.0), Vector3(x0 + 38.0, y - 30.0, z1 - 30.0), Vector3(x0 + 39.0, y - 23.0, z1 - 30.0)], 0.8, {"mat": Kit.M.STEEL, "tint": Parts.BARE * 0.4, "bend": 3.0})
	k.uncard()

# 비둘기 집. 널 테두리에 철망을 치고 함석을 덮었다
func _coop(x0: float, x1: float, y: float, z0: float, z1: float) -> void:
	var h: float = 62.0
	var wood := Color(0.070, 0.056, 0.042)
	k.solid(Vector3(x0, y - h + 6.0, z0), Vector3(x1, y, z0 + 2.0), Kit.M.BOARD, {"tint": wood * 0.7, "b": Vector4(12.0, 1.0, 0.0, 0.3), "takes": true}, {"sides": ""})
	k.card(z0 + 19.0)
	for e in [[0.22, -34.0], [0.44, -34.0], [0.71, -34.0]]:      # 홰에 앉은 비둘기
		var bx: float = lerpf(x0, x1, float(e[0]))
		k.put(Kit.S.BALL, Vector3(bx, y + float(e[1]) - 3.0, z0 + 16.0), Vector3(5.6, 3.4, 3.2), Kit.M.PLAIN, {"tint": Color(0.150, 0.156, 0.166), "rot": Vector3(0.0, 0.0, -14.0)})
		k.put(Kit.S.BALL, Vector3(bx - 4.4, y + float(e[1]) - 7.0, z0 + 16.0), Vector3(2.2, 2.2, 2.0), Kit.M.PLAIN, {"tint": Color(0.110, 0.120, 0.132)})
	st.rod(Vector3(x0 + 3.0, y - 33.0, z0 + 16.0), Vector3(x1 - 3.0, y - 33.0, z0 + 16.0), 1.0, wood, Kit.M.WOOD)
	k.uncard()
	k.mass(Vector3(x0, y - h, z0), Vector3(x1, y, z1), {"sides": "lrt", "hollow": true, "tol": 6.0})
	k.block(Vector3(x0, y - h, z0), Vector3(x1, y - h + 5.0, z1), Kit.M.TIN, {"shape": Kit.S.WAVE, "tint": Color(0.074, 0.082, 0.080), "a": Vector4(7.4, 1.5, 0.0, 0.0), "b": Vector4(52.0, 80.0, 0.7, 0.6)})
	k.block(Vector3(x0, y - 20.0, z1 - 3.0), Vector3(x1, y, z1 - 0.6), Kit.M.BOARD, {"tint": wood, "b": Vector4(11.0, 1.0, 0.0, 0.3), "takes": true})
	for i in 5:
		var x: float = lerpf(x0 + 1.6, x1 - 1.6, float(i) / 4.0)
		k.block(Vector3(x - 1.5, y - h + 4.0, z1 - 3.4), Vector3(x + 1.5, y, z1), Kit.M.WOOD, {"tint": wood * 0.9, "wear": 0.6})
	k.block(Vector3(x0, y - h + 5.0, z1 - 3.0), Vector3(x1, y - h + 8.4, z1), Kit.M.WOOD, {"tint": wood * 0.9, "wear": 0.6})
	k.put(Kit.S.NET, Vector3((x0 + x1) * 0.5, y - h * 0.5 - 7.0, z1 - 2.0), Vector3((x1 - x0) * 0.5 - 1.0, h * 0.5 - 13.0, 0.5), Kit.M.PLAIN, {"tint": Color(0.110, 0.112, 0.108), "a": Vector4(6.4, 0.42, 0.0, 0.0)})
	k.close()

# 접시 안테나
func _dish(x: float, y: float, z: float, r: float) -> void:
	var was: int = k._p.size()
	st.rod(Vector3(x, y + 12.0, z), Vector3(x, y, z + 9.0), 1.4, st.DARK)
	p.plate(Vector3(x - 5.0, y + 8.0, z - 1.0), Vector3(x + 5.0, y + 20.0, z + 1.4), st.DARK, 0.6)
	k.put(Kit.S.CYL, Vector3(x, y, z + 12.0), Vector3(r, 1.1, r), Kit.M.PAINT, {"rot": Vector3(66.0, 0.0, 24.0), "tint": Color(0.170, 0.172, 0.166), "wear": 0.4, "r": 0.8, "b": Vector4(0.7, 0.0, 0.0, 0.6)})
	st.rod(Vector3(x + r * 0.55, y + r * 0.62, z + 13.0), Vector3(x + r * 0.42, y - r * 0.18, z + 26.0), 0.8, st.DARK)
	k.put(Kit.S.BALL, Vector3(x + r * 0.42, y - r * 0.18, z + 26.0), Vector3(2.0, 2.0, 2.4), Kit.M.PAINT, {"tint": Color(0.120, 0.120, 0.114)})
	st.settle(was)

# 줄을 타고 오른 덩굴. 밑에는 스티로폼 상자가 줄지어 있다
func _vines(x0: float, x1: float, y: float, z: float) -> void:
	al._pots(x0 + 9.0, y, z - 2.0, int((x1 - x0) / 21.0))
	var d: RandomNumberGenerator = dice(int(x0) + 11)
	k.card(z + 9.0)
	for i in 6:
		var x: float = lerpf(x0, x1, float(i) / 5.0)
		st.rod(Vector3(x, y - 88.0, z + 9.0), Vector3(x + d.randf_range(-2.0, 2.0), y - 8.0, z + 9.0), 0.6, Color(0.090, 0.082, 0.064), Kit.M.ROPE)
	st.rod(Vector3(x0 - 6.0, y - 88.0, z + 9.0), Vector3(x1 + 6.0, y - 87.0, z + 9.0), 1.2, Color(0.070, 0.056, 0.042), Kit.M.WOOD)
	for i in 30:
		var t: float = d.randf()
		var up: float = d.randf() * d.randf_range(0.6, 1.0)
		k.put(Kit.S.BUSH, Vector3(lerpf(x0, x1, t), y - 14.0 - 74.0 * up, z + 9.0), Vector3(d.randf_range(6.0, 10.0), d.randf_range(5.0, 9.0), 4.0), Kit.M.LEAF, {"tint": Color(0.030, 0.048, 0.022) * d.randf_range(0.8, 1.3), "a": Vector4(4.4, 1.8, 0.4, 3.0), "takes": false})
	k.uncard()

# ── 빛 ──────────────────────────────────────────────────────

func _lights() -> void:
	s.moonlight(Vector3(640.0, 900.0, 0.0), Vector3(0.80, -0.84, 1.15), 1.05, G.MOON)
	st.skylight(-200.0, 1480.0, 260.0, 0.30, {"group": G.SKY})
	# 층마다 위에서 내려오는 하늘빛. 앞집 그늘보다 이쪽에 두어야 아래 골목까지 든다. 벽 속으로 파고들지 않게 z 200 보다 앞에만 놓는다
	for e in [[640.0, 0.36], [1240.0, 0.34], [1760.0, 0.22]]:
		k.rect_light(Vector3(640.0, float(e[0]), 310.0), Vector3(840.0, 0.0, 0.0), Vector3(0.0, 60.0, 90.0), Vector3(0.0, 0.83, -0.56), Color(0.62, 0.80, 1.0), float(e[1]) * 3.4, 70.0, 89.0, G.SKY)
	for e in [[2160.0, 0.15], [1960.0, 0.09], [1540.0, 0.11], [860.0, 0.15], [420.0, 0.12]]:
		st.fill(-200.0, 1480.0, float(e[0]), float(e[1]), {"group": G.SKY, "z": 380.0, "col": Color(0.62, 0.78, 1.0)})
	st.fill(-200.0, 1480.0, GROUND + 60.0, 0.08, {"group": G.LOW, "z": 420.0, "col": Color(0.66, 0.80, 1.0)})
	# 보는 쪽에 있는 집들. 화면에 나오지 않고 아래의 골목에 그늘만 드리운다
	k.unseen()
	for e in [[-900.0, 340.0, 1860.0], [340.0, 800.0, 1700.0], [800.0, 1240.0, 1790.0], [1240.0, 2300.0, 1620.0]]:
		k.block(Vector3(float(e[0]), float(e[2]), 420.0), Vector3(float(e[1]), GROUND + 300.0, 460.0), Kit.M.PLAIN, st.DULL)
	k.unfold()
	# 간판이 큰길을 비추는 빛
	k.rect_light(Vector3(SIGN.get_center().x, SIGN.get_center().y, SIGN_Z - 20.0), Vector3(SIGN.size.x * 0.46, 0.0, 0.0), Vector3(0.0, SIGN.size.y * 0.44, 0.0), Vector3(0.0, 0.12, -1.0), LAMP, 5.0, 60.0, 88.0, G.SIGN)

func _devices() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.mount(map, ROOM, TOP_Z, Kit.M.CONCRETE, _cast(RENDER * 1.02), ["hatch", "hoist"])
	dev.mount(map, ROOM, LOW_Z, Kit.M.CONCRETE, {}, ["exit"])
	placed = dev.place(map, ROOM)
