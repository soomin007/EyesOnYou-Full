extends RefCounted

# 지하 주차장(1막). 외곽에서 내려온 차가 시설 밑으로 들어가는 곳이다.
# 왼쪽은 땅 위에서 내려오는 경사로다. 끝에 밤하늘이 보이고, 바깥의 푸른 빛이 젖은 길을 타고 흘러든다.
# 가운데 칸은 천장이 트여 있어 뒤로 겹겹이 쌓인 주차 층이 한눈에 보인다. 층은 낮고 차는 몇 대 남지 않았으며 형광등은 거의 다 꺼졌다. 발판 가운데 셋은 그 층들이 앞으로 내민 자락이다.
# 오른쪽은 다시 천장이 낮은 칸이다. 벽 너머에 위층과 아래층을 잇는 나선 경사로가 있다.
# 그다음은 차를 고치는 칸이다. 뒷벽이 크게 뚫려 불 켜진 작업장이 보이고, 그 앞에 차를 들어 올린 리프트가 그림자로 선다. 이어서 타일을 붙인 세차 칸 둘이 벽 속으로 들어가 있다.
# 셋째 셔터를 지나면 기계실과 경비 초소가 있고, 끝에 시설로 나가는 문이 있다.
# 빛은 푸른 바깥빛, 누렇게 바랜 형광등, 초소의 호박색 창 차례로 바뀐다. 기억에 남는 큰 물건은 겹겹이 쌓인 층이다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsGarage._parking_lot)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Motor: GDScript = preload("res://tools/bake/parts/Motor.gd")
const Drill: GDScript = preload("res://tools/bake/parts/Drill.gd")

const ROOM: String = "parking_lot_0"
const LEFT: float = -460.0                 # 방을 이어 놓는 양 끝. 카메라에는 보이지 않는다
const RIGHT: float = 6060.0
const GROUND: float = 600.0
const EDGE: float = 9.0
const CEIL: float = 140.0                  # 양쪽 칸의 천장
const TOP: float = -330.0                  # 가운데 칸에서 짓는 가장 높은 곳
const WALL: float = -300.0                 # 양쪽 칸의 뒷벽
const FRONT: float = -320.0                # 겹겹이 쌓인 층의 앞 끝
const REAR: float = -1000.0                # 그 층들의 뒷벽
const V0: float = 782.0                    # 천장이 트인 가운데 칸의 양 끝
const V1: float = 1728.0
const V2: float = 4508.0                  # 세차 칸과 기계실 쪽을 나누는 방화벽
const FIRE: float = 42.0                   # 칸을 나누는 방화벽의 두께. 셔터의 두 기둥보다 넓어야 비스듬히 볼 때 뒤가 비치지 않는다
const E0: float = 5400.0                   # 벽이 앞으로 나와 길을 막는 자리
const LEVELS: Array = [458.0, 338.0, 218.0, 98.0, -22.0, -142.0, -262.0]      # 층의 바닥. 앞의 둘은 발판의 높이와 같다
const DECK0: float = 440.0                 # 층들의 양 끝
const DECK1: float = 1880.0

# 경사로. 바닥 쪽 끝과 땅 위쪽 끝의 (왼쪽 x, 오른쪽 x), 깊이, 높이
const GATE := Rect2(60.0, 170.0, 270.0, 430.0)      # 벽에 난 어귀
const RAMP_FAR := Vector2(-130.0, 150.0)
const RAMP_Z := Vector2(-320.0, -1040.0)      # 앞 바닥판이 끝나는 자리에서 시작한다. 겹치면 그리는 차례가 꼬인다
const RAMP_Y := Vector2(600.0, 346.0)
const COVER: float = -520.0                # 경사로의 지붕이 끝나고 하늘이 트이는 깊이
const SLOT := Rect2(452.0, 236.0, 268.0, 95.0)       # 왼쪽 벽에 난 긴 틈. 위층이 들여다보인다
const DRUM := Rect2(1912.0, 232.0, 366.0, 368.0)     # 나선 경사로가 보이는 오른쪽 벽의 구멍
const HELIX := Vector2(2095.0, -540.0)
const DRUM_IN: float = -760.0
# 정비 작업장으로 뚫린 두 자리와 그 깊이. 너비가 서로 다르다
const SHOP: Array = [Rect2(2396.0, 226.0, 664.0, 374.0), Rect2(3138.0, 226.0, 316.0, 374.0)]
const SHOP_IN: float = -640.0
# 세차 칸 둘. 벽 속으로 난 굴이고 속은 흰 타일이다
const WASH: Array = [Rect2(3664.0, 262.0, 236.0, 338.0), Rect2(3972.0, 262.0, 236.0, 338.0)]
const WASH_IN: float = -640.0

const MOON: Color = Color(0.46, 0.68, 1.0)
const TUBE: Color = Color(1.0, 0.86, 0.50)      # 오래되어 누렇게 바랜 형광등
const PALE: Color = Color(0.128, 0.130, 0.122)
const GLAZE: Color = Color(0.300, 0.312, 0.298)      # 물때가 앉은 흰 타일
const BRUSH: Color = Color(0.120, 0.050, 0.038)      # 빛이 바랜 붉은 솔

# 빛 묶음(비트)
enum G { SKY = 1, FILL = 2, DECK = 4, HALL = 8, BOOTH = 16, RAMP = 32, DOOR = 64, LAMP = 128, LOW = 512, DIM = 1024, SHOP = 2048, WASH = 4096 }

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var s: RefCounted = null
var mo: RefCounted = null
var dr: RefCounted = null
var map: Dictionary = MapData.room("route_parking_lot", 0)
var D: Array[Vector3] = []       # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.LOW, "fog_lights": G.SKY | G.RAMP | G.DECK,
		"fog": 0.00055, "fog_g": 0.40, "amb": Vector4(0.0032, 0.0040, 0.0046, 0.040),
		"fog_tint": Vector4(0.95, 0.98, 1.0, 0.0), "fog_room": Vector4(-400.0, 700.0, 0.0, 0.6),
	}

func zones() -> Dictionary:
	var out: Dictionary = {
		"yard": {"scale": 2.4, "spp": 64, "far": 9000.0, "together": 0.006},
		"deep": {"scale": 1.2, "spp": 64, "far": 4000.0},
		"near": {"scale": 1.5, "spp": 64},
		"low": {"scale": 0.6, "spp": 64, "fog_lights": 0},
	}.merged(Night.zones())
	return out

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 26.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	s = Night.new(kit, GROUND)
	mo = Motor.new(kit)
	dr = Drill.new(kit)
	D = st.decks(map)
	_outside()
	k.zone = "yard"
	_ramp()
	k.zone = "deep"
	_levels()
	_drum()
	_shop()
	_wash()
	k.zone = "near"
	_shell()
	_tongues()
	_stacker(D[1], [0, Color(0.060, 0.074, 0.088)], [0, Color(0.120, 0.112, 0.098)])
	_stacker(D[5], [], [])
	st.hung_deck(D[0].x, D[0].y, D[0].z, CEIL)
	_van(D[7], 1.0, Color(0.170, 0.168, 0.156))
	_van(D[8], -1.0, Color(0.092, 0.110, 0.118))
	_van(D[9], 1.0, Color(0.128, 0.122, 0.108))
	_van(D[16], -1.0, Color(0.140, 0.142, 0.136))
	_plant_room(D[6])
	_service()
	_washers()
	_overhead()
	_right_end()
	_things()
	_marks()
	_lights()

func dice(n: int) -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	d.seed = n * 7919 + 31
	return d

func conc(tint: Color, n: int, wear: float = 0.8) -> Dictionary:
	return {"tint": tint, "b": Vector4(150.0, 100.0, 0.9, wear), "seed": n, "wear": 0.0, "r": 0.0, "takes": true}

# ── 바깥과 경사로 ───────────────────────────────────────────

func _outside() -> void:
	s.sky({"horizon": 330.0, "clouds": 0.75, "seed": 41, "top": Color(0.0030, 0.0052, 0.0095), "low": Color(0.0130, 0.0240, 0.0430), "glow": Color(0.0110, 0.0075, 0.0040), "reach": 130.0})
	s.city(90.0, 560.0, 300.0, 50.0, 100.0, 0.80, {"seed": 17})

# 깊이 z 에서 경사로의 왼쪽 끝과 오른쪽 끝, 그리고 높이
func _at(z: float) -> Vector3:
	var t: float = (z - RAMP_Z.x) / (RAMP_Z.y - RAMP_Z.x)
	return Vector3(lerpf(GATE.position.x, RAMP_FAR.x, t), lerpf(GATE.end.x, RAMP_FAR.y, t), lerpf(RAMP_Y.x, RAMP_Y.y, t))

func _ramp() -> void:
	var slant: float = -rad_to_deg(atan2(RAMP_Y.x - RAMP_Y.y, RAMP_Z.x - RAMP_Z.y))
	var long_: float = Vector2(RAMP_Y.x - RAMP_Y.y, RAMP_Z.x - RAMP_Z.y).length()
	# 길바닥. 양옆의 벽이 안쪽으로 기울어 있어 토막마다 너비를 맞춘다
	k.slope(RAMP_FAR.x - 8.0, GATE.end.x + 8.0, [[RAMP_Y.y, RAMP_Z.y], [RAMP_Y.x, RAMP_Z.x]])
	# 어귀가 화면에서 벗어난 자리에서는 그리지 않는다. 그리면 방 가운데에서 왼쪽 벽의 긴 틈 너머로 길의 귀퉁이가 떠 보인다
	k.folds[-1]["sees"] = [[-1.0, 0.0, GATE.end.x + 640.0 * (Kit.EYE_D - WALL) / Kit.EYE_D]]
	var n: int = 66
	for i in n:
		var z: float = lerpf(RAMP_Z.x, RAMP_Z.y, (float(i) + 0.5) / float(n))
		var mid: Vector3 = _at(z)
		k.put(Kit.S.BOX, Vector3((mid.x + mid.y) * 0.5, mid.z + 4.0, z - 1.4), Vector3((mid.y - mid.x) * 0.5 - 3.0, 4.0, long_ * 0.5 / float(n) + 0.3), Kit.M.ASPHALT,
			{"rot": Vector3(slant, 0.0, 0.0), "tint": Color(0.086, 0.088, 0.090), "b": Vector4(0.92, 0.6, 0.10, 0.75), "r": 0.0, "seed": 5, "takes": false})
		if i % 17 == 16:      # 판과 판 사이의 이음매
			k.put(Kit.S.BOX, Vector3((mid.x + mid.y) * 0.5, mid.z - 0.1, z), Vector3((mid.y - mid.x) * 0.5 - 14.0, 0.5, 1.2), Kit.M.PLAIN, {"rot": Vector3(slant, 0.0, 0.0), "tint": Color(0.024, 0.025, 0.026), "takes": false})
	for i in 9:      # 닳은 가운데 차선
		var ends: Array[Vector3] = []
		for t in [0.22, 0.70]:
			var z: float = lerpf(RAMP_Z.x, RAMP_Z.y, (float(i) + float(t)) / 9.0)
			var c: Vector3 = _at(z)
			ends.append(Vector3((c.x + c.y) * 0.5, c.z - 0.2, z))
		k.bar(Kit.S.BOX, ends[0], ends[1], 3.4, 0.5, Kit.M.PLAIN, {"tint": Color(0.250, 0.245, 0.222), "takes": false})
	for e in [0, 1]:      # 양옆의 턱
		var a := Vector3(GATE.position.x + 6.0 if e == 0 else GATE.end.x - 6.0, RAMP_Y.x - 3.0, RAMP_Z.x)
		var b := Vector3(RAMP_FAR.x + 6.0 if e == 0 else RAMP_FAR.y - 6.0, RAMP_Y.y - 3.0, RAMP_Z.y)
		k.bar(Kit.S.BOX, a, b, 8.0, 5.0, Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.9, "b": Vector4(0.0, 0.0, 0.9, 0.8), "takes": false})
	k.unfold()
	# 양옆의 벽. 지붕이 있는 데는 천장까지, 하늘이 트인 데는 땅 위로 조금만 올라온다
	var wall: Dictionary = conc(Color(0.225, 0.228, 0.226), 47)
	for e in [0, 1]:
		var a: Vector3 = _at(RAMP_Z.x)
		var m: Vector3 = _at(COVER)
		var b: Vector3 = _at(RAMP_Z.y)
		var way: float = 1.0 if e == 0 else -1.0      # 길 쪽만 보인다. 적지 않으면 방 저편에서 벽의 창 너머로 이 벽의 등이 떠 보인다
		_slab(Vector2(a[e], RAMP_Z.x), Vector2(m[e], COVER), GATE.position.y, way, wall)
		_slab(Vector2(m[e], COVER), Vector2(b[e], RAMP_Z.y), RAMP_Y.y - 34.0, way, wall)
	# 어귀와 트인 하늘 사이의 지붕, 그 끝의 들보
	k.solid(Vector3(-190.0, GATE.position.y - 12.0, COVER), Vector3(460.0, GATE.position.y, -318.0), Kit.M.CONCRETE, conc(Parts.CONC_DARK * 0.62, 49), {"sides": "b"})
	k.block(Vector3(-190.0, -80.0, COVER - 20.0), Vector3(460.0, GATE.position.y + 12.0, COVER), Kit.M.CONCRETE, conc(Parts.CONC_DARK * 0.62, 48))
	# 땅 위. 차단봉이 길을 막고 그 너머에 가로등이 하나 서 있다
	k.solid(Vector3(-440.0, RAMP_Y.y, -2100.0), Vector3(460.0, RAMP_Y.y + 8.0, RAMP_Z.y), Kit.M.ASPHALT, {"tint": Color(0.080, 0.080, 0.082), "b": Vector4(0.7, 0.6, 0.4, 0.5), "seed": 9}, {"sides": "t"})
	st.boom_gate(RAMP_FAR.x + 2.0, RAMP_Y.y, RAMP_Z.y - 46.0, 1.0, 250.0, 0.0)
	st.lamp_post(70.0, RAMP_Y.y, RAMP_Z.y - 96.0, -1.0, {"h": 152.0, "arm": 44.0, "group": G.LAMP, "power": 1500.0})

# 위에서 본 두 끝 a, b 를 잇는 경사로의 옹벽. 밑은 비탈을 따라 잘라 낸다. 비탈 밑까지 내려오면 보는 자리에 따라 길과 벽이 서로를 가려 그리는 차례가 정해지지 않는다
func _slab(a: Vector2, b: Vector2, y0: float, way: float, o: Dictionary) -> void:
	k.fold(a, b, y0, _at(a.y).z + 6.0, NAN, way)
	var v: Vector2 = b - a
	var turn := Vector3(0.0, rad_to_deg(atan2(-v.y, v.x)), 0.0)
	var n: int = int(ceil(v.length() / 16.0))
	for i in n:
		var c: Vector2 = a.lerp(b, (float(i) + 0.5) / float(n))
		var low: float = _at(c.y).z + 4.0
		k.put(Kit.S.BOX, Vector3(c.x, (y0 + low) * 0.5, c.y), Vector3(v.length() * 0.5 / float(n) + 0.2, (low - y0) * 0.5, 2.0), Kit.M.CONCRETE, o.merged({"rot": turn}, true))
	k.unfold()

# ── 뒤로 겹겹이 쌓인 층 ─────────────────────────────────────

func _levels() -> void:
	var skin: Dictionary = conc(Color(0.250, 0.246, 0.232), 61)
	# 맨 아래층의 바닥. 앞칸의 바닥이 그대로 이어진다
	k.mass(Vector3(DECK0, GROUND, REAR), Vector3(DECK1, GROUND + 14.0, FRONT), {"sides": "t"})
	k.block(Vector3(DECK0, GROUND, REAR), Vector3(DECK1, GROUND + 14.0, FRONT), Kit.M.FLOOR, _tiles())
	k.close()
	for i in LEVELS.size():
		var y: float = float(LEVELS[i])
		k.mass(Vector3(DECK0, y, REAR), Vector3(DECK1, y + 14.0, FRONT), {"sides": "t" if y > 300.0 else "tb"})
		k.block(Vector3(DECK0, y, REAR), Vector3(DECK1, y + 14.0, FRONT), Kit.M.CONCRETE, conc(Color(0.170, 0.168, 0.158), 62 + i))
		k.close()
		k.block(Vector3(DECK0, y - 7.0, FRONT - 14.0), Vector3(DECK1, y + 30.0, FRONT), Kit.M.CONCRETE, conc(Color(0.215, 0.212, 0.202), 71 + i))      # 앞 들보와 바퀴 턱
		_guard(y - 7.0, 300 + i, Vector2(1080.0, 1580.0) if i == 1 else (Vector2(1372.0, 1588.0) if i == 0 else Vector2(9e9, 9e9)))
	k.block(Vector3(DECK0 - 8.0, TOP, REAR - 10.0), Vector3(DECK1 + 8.0, GROUND + 8.0, REAR), Kit.M.CONCRETE, skin)      # 밑동은 바닥 아래로, 양 끝은 옆벽 뒤로 넘긴다. 딱 맞추면 두 그림의 흐린 가장자리 사이로 하늘이 가는 줄로 샌다
	k.solid(Vector3(DECK0 - 20.0, TOP, REAR), Vector3(DECK0, GROUND, FRONT - 2.0), Kit.M.CONCRETE, skin, {"sides": "r"})
	k.solid(Vector3(DECK1, TOP, REAR), Vector3(DECK1 + 20.0, GROUND, WALL - 40.0), Kit.M.CONCRETE, skin, {"sides": "lr"})
	for x in [628.0, 905.0, 1158.0, 1488.0, 1722.0]:
		k.mass(Vector3(float(x) - 15.0, TOP, FRONT - 46.0), Vector3(float(x) + 15.0, GROUND, FRONT - 15.0), {"sides": "lr"})
		k.block(Vector3(float(x) - 15.0, TOP, FRONT - 46.0), Vector3(float(x) + 15.0, GROUND, FRONT - 15.0), Kit.M.CONCRETE, conc(Color(0.225, 0.222, 0.212), 81))
		k.close()
	for x in [742.0, 1020.0, 1310.0, 1624.0]:
		k.block(Vector3(float(x) - 15.0, TOP, -690.0), Vector3(float(x) + 15.0, GROUND, -660.0), Kit.M.CONCRETE, conc(Color(0.210, 0.208, 0.198), 82))
	# 남은 차 몇 대. 앞이나 뒤를 이쪽으로 두고 서 있다
	for e in [[1022.0, 458.0, 0, false, Color(0.075, 0.088, 0.096)], [1290.0, 458.0, 1, true, Color(0.140, 0.136, 0.124)], [1392.0, 458.0, 0, true, Color(0.090, 0.062, 0.050)],
			[700.0, 338.0, 0, false, Color(0.080, 0.080, 0.078)], [832.0, 338.0, 1, false, Color(0.082, 0.096, 0.100)], [1604.0, 338.0, 0, true, Color(0.110, 0.106, 0.096)], [1240.0, 338.0, 0, false, Color(0.060, 0.066, 0.074)],
			[1064.0, 218.0, 0, true, Color(0.096, 0.090, 0.080)], [1424.0, 218.0, 1, false, Color(0.110, 0.112, 0.106)], [1330.0, 98.0, 0, false, Color(0.080, 0.086, 0.090)], [960.0, -22.0, 0, false, Color(0.080, 0.086, 0.090)],
			[1560.0, 600.0, 0, false, Color(0.070, 0.080, 0.088)], [1320.0, 600.0, 1, true, Color(0.120, 0.116, 0.104)]]:
		_nose(float(e[0]), float(e[1]), FRONT - 70.0, int(e[2]), bool(e[3]), e[4])
	# 형광등. 켜진 것은 층마다 자리가 다르고, 나머지는 죽었다. 뒷벽 가까이 켜진 것은 벽을 밝혀 앞에 선 기둥과 차를 그림자로 만든다
	for e in [[606.0, 218.0, 0.44, -440.0], [872.0, 218.0, 0.0, -560.0], [1030.0, 218.0, 0.42, -830.0], [1660.0, 218.0, 0.0, -560.0], [1130.0, 338.0, 0.0, -560.0], [1440.0, 338.0, 0.62, -800.0], [930.0, 338.0, 0.22, -820.0],
			[1180.0, 458.0, 0.42, -480.0], [1580.0, 98.0, 0.55, -820.0], [1108.0, 98.0, 0.0, -560.0], [930.0, -22.0, 0.46, -820.0], [1380.0, -22.0, 0.0, -560.0], [1290.0, -142.0, 0.42, -820.0], [1010.0, 458.0, 0.0, -560.0], [1700.0, 458.0, 0.26, -760.0]]:
		_batten(Vector3(float(e[0]), float(e[1]) + 26.0, float(e[3])), 34.0, 170.0 * float(e[2]), float(e[1]) + 14.0, G.DECK)

# 위층과 아래층을 잇는 나선 경사로. 위가 하늘로 트여 있어 바깥의 푸른 빛이 가운데 구멍으로 떨어진다
func _drum() -> void:
	var skin: Dictionary = conc(Color(0.225, 0.224, 0.216), 57)
	k.mass(Vector3(DECK1 + 20.0, GROUND, DRUM_IN), Vector3(2310.0, GROUND + 14.0, FRONT), {"sides": "t"})
	k.block(Vector3(DECK1 + 20.0, GROUND, DRUM_IN), Vector3(2310.0, GROUND + 14.0, FRONT), Kit.M.FLOOR, _tiles())
	k.close()
	k.block(Vector3(DECK1 + 12.0, 40.0, DRUM_IN - 10.0), Vector3(2310.0, GROUND + 8.0, DRUM_IN), Kit.M.CONCRETE, skin)
	k.solid(Vector3(2290.0, 40.0, DRUM_IN), Vector3(2310.0, GROUND, WALL - 40.0), Kit.M.CONCRETE, skin, {"sides": "l"})
	st.ramp(HELIX.x, 40.0, GROUND, HELIX.y, {"r": 168.0, "inner": 58.0, "pitch": 104.0, "turn": 40.0, "tint": Color(0.235, 0.234, 0.226)})
	k.rect_light(Vector3(HELIX.x, 20.0, HELIX.y), Vector3(54.0, 0.0, 0.0), Vector3(0.0, 0.0, 54.0), Vector3(0.0, 1.0, 0.0), MOON, 60.0, 30.0, 70.0, G.SKY)

# 뒷벽 너머의 정비 작업장. 불 켜진 형광등이 먼 벽의 선반을 밝혀, 앞에 선 리프트와 차가 그림자로 보인다
func _shop() -> void:
	var skin: Dictionary = conc(Color(0.240, 0.238, 0.228), 58)
	var x0: float = SHOP[0].position.x - 60.0
	var x1: float = SHOP[1].end.x + 60.0
	k.mass(Vector3(x0, GROUND, SHOP_IN), Vector3(x1, GROUND + 14.0, FRONT), {"sides": "t"})
	k.block(Vector3(x0, GROUND, SHOP_IN), Vector3(x1, GROUND + 14.0, FRONT), Kit.M.FLOOR, _tiles())
	k.close()
	k.block(Vector3(x0 - 8.0, 120.0, SHOP_IN - 10.0), Vector3(x1 + 8.0, GROUND + 8.0, SHOP_IN), Kit.M.CONCRETE, skin)
	k.solid(Vector3(x0 - 20.0, 120.0, SHOP_IN), Vector3(x0, GROUND, WALL - 40.0), Kit.M.CONCRETE, skin, {"sides": "r"})
	k.solid(Vector3(x1, 120.0, SHOP_IN), Vector3(x1 + 20.0, GROUND, WALL - 40.0), Kit.M.CONCRETE, skin, {"sides": "l"})
	k.solid(Vector3(x0 - 20.0, 120.0, SHOP_IN - 10.0), Vector3(x1 + 20.0, 146.0, WALL - 40.0), Kit.M.CONCRETE, conc(Parts.CONC_DARK * 0.7, 59), {"sides": "b"})
	# 먼 벽 앞의 부품 선반과 옷장과 작업대
	mo.bins(2420.0, 2610.0, GROUND, SHOP_IN + 44.0, [430.0, 486.0, 542.0, 590.0], 21)
	mo.bins(2636.0, 2748.0, GROUND, SHOP_IN + 44.0, [462.0, 526.0, 590.0], 22)
	dr.lockers(3190.0, GROUND, SHOP_IN, 6, {"ajar": 3})
	mo.bins(3330.0, 3462.0, GROUND, SHOP_IN + 44.0, [446.0, 500.0, 556.0, 590.0], 23)
	k.card(SHOP_IN + 52.0)
	k.block(Vector3(2806.0, 558.0, SHOP_IN + 8.0), Vector3(3010.0, 564.0, SHOP_IN + 50.0), Kit.M.WOOD, {"tint": Color(0.150, 0.120, 0.082), "wear": 0.6, "r": 0.5})
	for x in [2814.0, 2906.0, 3002.0]:
		k.block(Vector3(float(x) - 3.0, 564.0, SHOP_IN + 12.0), Vector3(float(x) + 3.0, GROUND, SHOP_IN + 46.0), Kit.M.PAINT, {"tint": st.DARK, "wear": 0.5})
	k.uncard()
	k.card(SHOP_IN + 5.0)      # 연장을 건 판
	k.block(Vector3(2822.0, 462.0, SHOP_IN), Vector3(2992.0, 540.0, SHOP_IN + 2.0), Kit.M.BOARD, {"tint": Color(0.110, 0.104, 0.088), "wear": 0.5})
	var d: RandomNumberGenerator = dice(451)
	var x: float = 2834.0
	while x < 2980.0:
		st.rod(Vector3(x, 474.0 + d.randf_range(0.0, 8.0), SHOP_IN + 3.6), Vector3(x + d.randf_range(-2.0, 2.0), 500.0 + d.randf_range(0.0, 26.0), SHOP_IN + 3.6), d.randf_range(1.0, 2.6), st.DARK * 0.7)
		x += d.randf_range(9.0, 19.0)
	k.uncard()
	mo.tyres(3120.0, GROUND, SHOP_IN + 60.0, 4)
	_nose(2580.0, GROUND, -430.0, 1, true, Color(0.092, 0.098, 0.100))
	for e in [[2530.0, -560.0, 0.86], [2900.0, -560.0, 1.0], [3260.0, -560.0, 0.70], [2700.0, -400.0, 0.0], [3340.0, -400.0, 0.0]]:
		_batten(Vector3(float(e[0]), 208.0, float(e[1])), 40.0, 118.0 * float(e[2]), 146.0, G.SHOP)

# 세차 칸 둘의 속. 세 벽이 흰 타일이고 문틀처럼 생긴 세차기가 레일 위에 서 있다. 왼쪽 칸에는 씻다 만 차가 그대로 있다
func _wash() -> void:
	var tile: Dictionary = {"tint": GLAZE, "b": Vector4(16.0, 16.0, 0.55, -1.0), "seed": 63, "wear": 0.0, "r": 0.0, "takes": true}
	for i in WASH.size():
		var g: Rect2 = WASH[i]
		var a: float = g.position.x - 14.0
		var b: float = g.end.x + 14.0
		var up: float = g.position.y - 40.0
		k.mass(Vector3(a, GROUND, WASH_IN), Vector3(b, GROUND + 14.0, FRONT), {"sides": "t"})
		k.block(Vector3(a, GROUND, WASH_IN), Vector3(b, GROUND + 14.0, FRONT), Kit.M.FLOOR, _tiles())
		k.close()
		k.block(Vector3(a - 8.0, up - 10.0, WASH_IN - 10.0), Vector3(b + 8.0, GROUND + 8.0, WASH_IN), Kit.M.TILE, tile)
		k.solid(Vector3(a - 16.0, up - 10.0, WASH_IN), Vector3(a, GROUND, WALL - 40.0), Kit.M.TILE, tile, {"sides": "r"})
		k.solid(Vector3(b, up - 10.0, WASH_IN), Vector3(b + 16.0, GROUND, WALL - 40.0), Kit.M.TILE, tile, {"sides": "l"})
		k.solid(Vector3(a - 16.0, up - 20.0, WASH_IN - 10.0), Vector3(b + 16.0, up, WALL - 40.0), Kit.M.CONCRETE, conc(Parts.CONC_DARK * 0.7, 59), {"sides": "b"})
		var mid: float = g.get_center().x
		if i == 0:
			_nose(mid, GROUND, -440.0, 1, true, Color(0.052, 0.058, 0.062))
		_gantry(mid, -410.0 if i == 0 else -500.0)
		_batten(Vector3(mid, up + 40.0, -590.0), 40.0, 96.0 if i == 0 else 52.0, up, G.WASH)

# 문틀 모양의 세차기. 양옆에 선 솔과 위에 누운 솔이 차를 감싼다. 바닥의 레일을 타고 앞뒤로 움직인다
func _gantry(x: float, z: float) -> void:
	var paint: Dictionary = {"tint": Color(0.150, 0.158, 0.156), "wear": 0.6, "r": 1.6, "b": Vector4(0.7, 0.0, 0.0, 0.4), "takes": true}
	for q in [-1.0, 1.0]:
		k.solid(Vector3(x + 84.0 * float(q) - 13.0, 448.0, z - 34.0), Vector3(x + 84.0 * float(q) + 13.0, GROUND - 6.0, z), Kit.M.PAINT, paint, {"sides": "lr"})
	k.solid(Vector3(x - 97.0, 420.0, z - 36.0), Vector3(x + 97.0, 450.0, z + 1.0), Kit.M.PAINT, paint, {"sides": "b"})
	k.card(z - 8.0)
	for q in [-1.0, 1.0]:      # 세로로 선 솔
		for i in 17:
			var r: float = 18.5 if i % 2 == 0 else 14.0
			k.put(Kit.S.CYL, Vector3(x + 53.0 * float(q), 466.0 + 7.4 * float(i), z - 22.0), Vector3(r, 3.0, r), Kit.M.TARP, {"tint": BRUSH * (1.0 if i % 2 == 0 else 0.5), "wear": 0.3, "r": 1.6})
		st.post(x + 53.0 * float(q), 450.0, GROUND - 8.0, z - 22.0, 2.4, st.DARK)
	for i in 9:      # 가로로 누운 솔
		var r: float = 16.0 if i % 2 == 0 else 12.0
		k.put(Kit.S.CYL, Vector3(x - 29.6 + 7.4 * float(i), 472.0, z - 20.0), Vector3(r, 3.0, r), Kit.M.TARP, {"rot": Vector3(0.0, 0.0, 90.0), "tint": BRUSH * (1.0 if i % 2 == 0 else 0.5), "wear": 0.3, "r": 1.6})
	k.uncard()
	var was: int = k._p.size()
	for q in [-1.0, 1.0]:
		k.block(Vector3(x + 84.0 * float(q) - 3.0, GROUND - 5.0, WASH_IN + 20.0), Vector3(x + 84.0 * float(q) + 3.0, GROUND, WALL - 6.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.30, "r": 0.6})
	st.settle(was)

# 층의 앞 끝에 세운 가드레일. 몇 칸은 휘었고 몇 칸은 없다. 앞으로 내민 자락과 이어지는 데(open)는 비워 둔다
func _guard(y: float, n: int, open: Vector2) -> void:
	var d: RandomNumberGenerator = dice(n)
	k.card(FRONT - 5.0)
	var x: float = DECK0 + d.randf_range(0.0, 60.0)
	while x < DECK1:
		var w: float = d.randf_range(110.0, 190.0)
		if d.randf() > 0.14 and (x + w < open.x or x > open.y):
			var sag: float = d.randf_range(-3.0, 3.0) if d.randf() < 0.25 else 0.0
			k.bar(Kit.S.CHANNEL, Vector3(x, y - 19.0, FRONT - 5.0), Vector3(x + w, y - 19.0 + sag, FRONT - 5.0), 4.6, 1.6, Kit.M.GALV, {"tint": Parts.ZINC * 0.21, "a": Vector4(0.8, 0.0, 0.0, 0.0), "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": false}, 90.0)
			st.rod(Vector3(x, y - 33.0, FRONT - 6.0), Vector3(x + w, y - 33.0, FRONT - 6.0), 1.2, st.DARK)
			for q in [0.06, 0.94]:
				st.post(x + w * float(q), y - 34.0, y, FRONT - 7.0, 1.7, st.DARK)
		x += w + 5.0
	k.uncard()

# 이쪽을 보거나 등지고 선 차. z 는 보는 쪽의 끝이다. 앞모습은 옆에서 본 윤곽을 따라 꺾인 면에, 양 옆은 저마다 한쪽만 보는 면에 담는다.
# NOSE 는 종류마다 먼 쪽부터 적은 윗선의 [뒤 끝에서 잰 거리, 높이](m)이고, 앞을 보인 차와 뒤를 보인 차가 다르다
const NOSE: Array = [
	[[[1.70, 1.44], [2.80, 1.37], [3.48, 1.04], [4.40, 0.88], [4.68, 0.62], [4.70, 0.10]], [[2.60, 1.42], [1.52, 1.40], [0.80, 1.08], [0.20, 1.05], [0.02, 0.70], [0.01, 0.10]]],
	[[[0.32, 1.90], [4.22, 1.93], [4.66, 1.82], [4.93, 1.06], [5.12, 0.80], [5.14, 0.10]], [[4.22, 1.93], [0.32, 1.90], [0.11, 1.76], [0.03, 1.10], [0.01, 0.10]]]]

func _nose(x: float, y: float, z: float, kind: int, away: bool, tint: Color) -> void:
	var h: Vector3 = Vector3(75.5, 23.2, 28.8) if kind == 0 else Vector3(82.4, 31.2, 30.4)
	var d: RandomNumberGenerator = dice(int(x) + int(y))
	var skin: Dictionary = {"rot": Vector3(0.0, 90.0 if away else -90.0, 0.0), "tint": tint, "r": 3.0, "wear": 0.4, "takes": false,
		"a": Vector4(float(kind), 0.0, 0.0, 0.0), "b": Vector4(float(kind), d.randf_range(0.45, 0.9), d.randf_range(0.2, 0.6), 0.0)}
	var whole: bool = y < 0.0      # 아무리 높이 뛰어도 눈보다 높은 층의 차는 윗면이 보이지 않아 한 장이면 된다
	if whole:
		k.card(z)
	else:
		var line: Array = []
		for e in NOSE[kind][1 if away else 0]:
			line.append([y - float(e[1]) * 32.0, z - (float(e[0]) * 32.0 if away else h.x * 2.0 - float(e[0]) * 32.0)])
		k.slope(x - h.z - 1.0, x + h.z + 1.0, line)
	k.put(Kit.S.CAR, Vector3(x, y - h.y, z - h.x), h, Kit.M.CAR, skin)
	for q in [-1.0, 1.0]:
		k.put(Kit.S.CYL, Vector3(x + (h.z - 5.6) * float(q), y - 10.5, z - 34.0), Vector3(10.5, 3.6, 10.5), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.030, 0.030, 0.031)})
	k.block(Vector3(x - 24.0, y - 9.0, z - 120.0), Vector3(x + 24.0, y - 5.0, z - 24.0), Kit.M.PLAIN, st.DULL)
	if whole:
		k.uncard()
		return
	k.unfold()
	for q in [-1.0, 1.0]:
		var side: float = x + (h.z - 2.0) * float(q)
		var eye: float = clampf(side + 520.0 * float(q), 640.0, 4960.0)
		if absf(eye - side) < 60.0:
			continue
		k.fold(Vector2(side, z - 3.0), Vector2(side, z - h.x * 2.0 + 4.0), y - h.y * 2.0, y - 1.0, eye, float(q))
		k.put(Kit.S.CAR, Vector3(x, y - h.y, z - h.x), h, Kit.M.CAR, skin.duplicate())
		for t in ([0.98, 3.72] if kind == 0 else [1.12, 4.18]):
			var at: float = float(t) * 32.0 if away else h.x * 2.0 - float(t) * 32.0
			k.put(Kit.S.CYL, Vector3(x + (h.z - 5.6) * float(q), y - 10.5, z - at), Vector3(10.5, 3.6, 10.5), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.030, 0.030, 0.031)})
		k.unfold()

# 누렇게 바랜 형광등. y 는 관의 높이, top 은 등판이 붙은 천장의 아랫면이다. power 가 0 이면 죽은 등이다
func _batten(at: Vector3, half: float, power: float, top: float, group: int) -> void:
	k.card(at.z)
	k.block(Vector3(at.x - half - 5.0, at.y - 4.6, at.z - 6.0), Vector3(at.x + half + 5.0, at.y - 1.6, at.z + 6.0), Kit.M.PAINT, {"tint": Color(0.150, 0.150, 0.138), "wear": 0.4, "r": 0.5})
	for q in [-0.7, 0.7]:
		st.post(at.x + half * float(q), top, at.y - 4.0, at.z, 1.0, st.DARK)
	if power > 0.0:
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.put(Kit.S.CYL, at, Vector3(1.7, half, 1.7), Kit.M.LAMP, {"rot": Vector3(0.0, 0.0, 90.0), "tint": TUBE, "b": Vector4(clampf(power * 0.042, 1.0, 7.5), 0.0, 0.0, 0.0)})
		k.kind = keep
	else:
		k.put(Kit.S.CYL, at, Vector3(1.6, half, 1.6), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.110, 0.112, 0.106), "takes": false})
	k.uncard()
	if power > 0.0:
		k.rect_light(at + Vector3(0.0, 2.4, 0.0), Vector3(half * 0.96, 0.0, 0.0), Vector3(0.0, 0.0, 4.4), Vector3(0.0, 1.0, 0.0), TUBE, power, 70.0, 89.0, group)

# ── 껍데기 ──────────────────────────────────────────────────

func _tiles() -> Dictionary:
	return {"tint": Color(0.146, 0.148, 0.140), "b": Vector4(150.0, 0.38, 0.0, 0.0), "seed": 12, "takes": true}

func _shell() -> void:
	floor_ = k.mass(Vector3(LEFT, GROUND, FRONT), Vector3(RIGHT, GROUND + 26.0, EDGE), {"sides": "t", "look": "floor", "hollow": true})
	k.block(Vector3(LEFT, GROUND, FRONT), Vector3(RIGHT, GROUND + 26.0, EDGE), Kit.M.FLOOR, _tiles())
	st.lip(LEFT, RIGHT, GROUND, 3.4, EDGE + 0.3, 0.14)
	k.close()
	k.zone = "low"
	k.mass(Vector3(LEFT, GROUND + 22.0, FRONT), Vector3(RIGHT, GROUND + 290.0, EDGE - 30.0), {"sides": ""})
	k.block(Vector3(LEFT, GROUND + 22.0, FRONT), Vector3(RIGHT, GROUND + 290.0, EDGE - 30.0), Kit.M.CONCRETE, conc(Parts.CONC_DARK * 0.42, 43, 1.0))
	k.close()
	k.zone = "near"
	var wall: Dictionary = conc(Color(0.270, 0.268, 0.256), 37)
	# 양쪽 칸의 천장과 그 위를 채우는 덩어리
	for e in [[LEFT, V0 - FIRE], [V1 + FIRE, RIGHT]]:
		var a: float = float(e[0])
		var b: float = float(e[1])
		k.mass(Vector3(a, CEIL - 26.0, WALL - 4.0), Vector3(b, CEIL, EDGE), {"sides": "b", "hollow": true})
		k.block(Vector3(a, CEIL - 26.0, WALL - 4.0), Vector3(b, CEIL, EDGE), Kit.M.CONCRETE, conc(Parts.CONC_DARK * 0.72, 41))
		k.close()
		k.zone = "low"
		k.mass(Vector3(a, CEIL - 470.0, WALL - 4.0), Vector3(b, CEIL - 22.0, EDGE - 30.0), {"sides": ""})
		k.block(Vector3(a, CEIL - 470.0, WALL - 4.0), Vector3(b, CEIL - 22.0, EDGE - 30.0), Kit.M.CONCRETE, conc(Parts.CONC_DARK * 0.42, 44, 1.0))
		k.close()
		k.zone = "near"
	# 뒷벽. 왼쪽 것에는 경사로의 어귀와 위층이 보이는 틈이, 오른쪽 것에는 나선 경사로가 보이는 구멍이 있다
	var m: int = st.wall_with(LEFT, V0 - FIRE, CEIL, GROUND, WALL, Kit.M.CONCRETE, wall, [GATE, SLOT], 20.0)
	k.face(m, "r", Vector3(GATE.position.x - 8.0, GATE.position.y, WALL - 20.0), Vector3(GATE.position.x, GROUND, WALL))
	k.face(m, "t", Vector3(SLOT.position.x, SLOT.end.y, WALL - 20.0), Vector3(SLOT.end.x, SLOT.end.y + 8.0, WALL))
	k.face(m, "r", Vector3(SLOT.position.x - 8.0, SLOT.position.y, WALL - 20.0), Vector3(SLOT.position.x, SLOT.end.y, WALL))
	k.face(m, "l", Vector3(SLOT.end.x, SLOT.position.y, WALL - 20.0), Vector3(SLOT.end.x + 8.0, SLOT.end.y, WALL))
	m = st.wall_with(V1 + FIRE, E0 + 40.0, CEIL, GROUND, WALL, Kit.M.CONCRETE, wall, [DRUM] + SHOP + WASH, 40.0)
	k.face(m, "r", Vector3(DRUM.position.x - 8.0, DRUM.position.y, WALL - 40.0), Vector3(DRUM.position.x, GROUND, WALL))
	k.face(m, "l", Vector3(DRUM.end.x, DRUM.position.y, WALL - 40.0), Vector3(DRUM.end.x + 8.0, GROUND, WALL))
	for e in SHOP + WASH:
		var g: Rect2 = e
		k.face(m, "r", Vector3(g.position.x - 8.0, g.position.y, WALL - 40.0), Vector3(g.position.x, GROUND, WALL))
		k.face(m, "l", Vector3(g.end.x, g.position.y, WALL - 40.0), Vector3(g.end.x + 8.0, GROUND, WALL))
	# 칸을 나누는 방화벽. 가운데 칸 쪽으로는 꼭대기까지 솟는다
	for x in [V0 - FIRE, V1]:
		k.solid(Vector3(float(x), CEIL, WALL - 20.0), Vector3(float(x) + FIRE, GROUND, -62.0), Kit.M.CONCRETE, conc(Color(0.250, 0.248, 0.238), 39), {"sides": "lr"})
		k.solid(Vector3(float(x), TOP, WALL - 20.0), Vector3(float(x) + FIRE, CEIL, -22.0), Kit.M.CONCRETE, conc(Color(0.200, 0.198, 0.190), 39), {"sides": "r" if float(x) < V1 else "l"})
	k.solid(Vector3(V2, CEIL, WALL), Vector3(V2 + FIRE, GROUND, -62.0), Kit.M.CONCRETE, conc(Color(0.250, 0.248, 0.238), 39), {"sides": "lr"})
	# 천장 밑으로 내려온 들보
	for e in [[LEFT, V0 - FIRE], [V1 + FIRE, V2], [V2 + FIRE, E0]]:
		k.block(Vector3(float(e[0]), CEIL, -96.0), Vector3(float(e[1]), CEIL + 34.0, -66.0), Kit.M.CONCRETE, conc(Parts.CONC_DARK * 0.80, 40))

# 층이 앞으로 내민 자락. 발판 셋이 여기에 얹힌다. 쇠기둥 두 줄이 받친다
func _tongues() -> void:
	for e in [[D[2], [1108.0, 1292.0]], [D[3], [1368.0, 1552.0]], [D[4], [1398.0, 1562.0]]]:
		var d: Vector3 = e[0]
		k.mass(Vector3(d.x, d.z, FRONT), Vector3(d.y, d.z + 15.0, 5.0), {"sides": "tlr"})
		k.block(Vector3(d.x, d.z, FRONT), Vector3(d.y, d.z + 15.0, 5.0), Kit.M.CONCRETE, conc(Color(0.112, 0.110, 0.103), 90 + int(d.x)))
		k.close()
		p.plate(Vector3(d.x, d.z + 0.4, 4.6), Vector3(d.y, d.z + 15.6, 6.2), st.DARK, 0.62, 1.0)
		st.lip(d.x, d.y, d.z, 3.6, 6.6)
		var was: int = k._p.size()
		for z in [-88.0, -214.0]:
			k.bar(Kit.S.HBEAM, Vector3(d.x + 4.0, d.z + 22.0, float(z)), Vector3(d.y - 4.0, d.z + 22.0, float(z)), 5.0, 7.0, Kit.M.PAINT, {"tint": st.DARK * 0.8, "wear": 0.6, "a": Vector4(1.1, 1.3, 0.0, 0.0)}, 90.0)
			for x in e[1]:
				k.bar(Kit.S.HBEAM, Vector3(float(x), d.z + 29.0, float(z)), Vector3(float(x), GROUND, float(z)), 6.0, 6.0, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.7, "a": Vector4(1.1, 1.3, 0.0, 0.0), "takes": true})
				st.base(Vector3(float(x), GROUND, float(z)), 9.0)
		st.settle(was)
	# 그 위층도 조금 내밀었다. 밑에 붙은 형광등이 발판 두 장을 비춘다
	var y: float = float(LEVELS[2])
	k.mass(Vector3(1124.0, y, FRONT), Vector3(1542.0, y + 13.0, -178.0), {"sides": "tblr"})
	k.block(Vector3(1124.0, y, FRONT), Vector3(1542.0, y + 13.0, -178.0), Kit.M.CONCRETE, conc(Color(0.170, 0.168, 0.158), 97))
	k.close()
	k.block(Vector3(1120.0, y - 5.0, -192.0), Vector3(1546.0, y + 20.0, -178.0), Kit.M.CONCRETE, conc(Color(0.215, 0.212, 0.202), 98))
	var at: int = k._p.size()
	for x in [1134.0, 1300.0, 1360.0, 1532.0]:
		k.bar(Kit.S.HBEAM, Vector3(float(x), y + 13.0, -206.0), Vector3(float(x), D[2].z, -206.0), 4.6, 4.6, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.7, "a": Vector4(1.0, 1.2, 0.0, 0.0), "takes": true})
	st.settle(at)
	_batten(Vector3(1218.0, y + 27.0, -236.0), 34.0, 128.0, y + 13.0, G.HALL)
	_batten(Vector3(1452.0, y + 27.0, -236.0), 34.0, 52.0, y + 13.0, G.HALL)

# 세 층짜리 주차기. 기둥 넷에 쇠판 둘이 걸려 있고 맨 위 판이 발판이다. low 와 high 는 땅과 가운데 판에 선 차의 [종류, 색]이고, 비우면 차가 없다
func _stacker(d: Vector3, low: Array, high: Array) -> void:
	var mid: float = d.z + 71.0
	var was: int = k._p.size()
	for x in [d.x + 7.0, d.y - 7.0]:
		for z in [-14.0, -98.0]:
			k.block(Vector3(float(x) - 4.6, d.z + 8.0, float(z) - 4.6), Vector3(float(x) + 4.6, GROUND, float(z) + 4.6), Kit.M.PAINT, {"tint": Color(0.076, 0.092, 0.100), "wear": 0.72, "r": 0.8, "b": Vector4(0.9, 0.0, 0.0, 0.4), "takes": true})
			st.base(Vector3(float(x), GROUND, float(z)), 8.0)
	st.settle(was)
	for e in [[d.z, 0], [mid, 1]]:
		var y: float = float(e[0])
		if int(e[1]) == 0:
			st._deck(d.x, d.y, y, -106.0, 6.4, {})
			st.settle(was)
			continue
		k.mass(Vector3(d.x + 13.0, y, -100.0), Vector3(d.y - 13.0, y + 7.0, -12.0), {"sides": "t"})
		k.block(Vector3(d.x + 13.0, y + 1.0, -100.0), Vector3(d.y - 13.0, y + 6.0, -12.0), Kit.M.PAINT, {"tint": st.DEEP, "wear": 0.6})
		k.block(Vector3(d.x + 13.0, y, -16.0), Vector3(d.y - 13.0, y + 7.0, -12.0), Kit.M.PAINT, {"tint": Color(0.070, 0.084, 0.090), "wear": 0.72})
		k.close()
	if low.size() == 2:
		st.car((d.x + d.y) * 0.5, GROUND, -56.0, -1.0, int(low[0]), {"tint": low[1], "dust": 0.9})
	if high.size() == 2:
		st.car((d.x + d.y) * 0.5, mid, -56.0, 1.0, int(high[0]), {"tint": high[1], "dust": 0.95, "rust": 0.5})
	was = k._p.size()
	p.plate(Vector3(d.y - 13.0, 548.0, -9.4), Vector3(d.y - 1.0, 566.0, -4.0), Color(0.110, 0.112, 0.106), 0.6)      # 조작반
	st.run([Vector3(d.y - 7.0, 548.0, -7.0), Vector3(d.y - 7.0, d.z + 12.0, -7.0)], 0.9, {"tint": st.DEEP})
	st.settle(was)

# 승합차. 지붕의 짐받이가 발판이다. 짐받이는 옆으로 편 차양처럼 차체보다 앞으로 나와 있고, 차체는 요원의 줄에서 물러나 있다
func _van(d: Vector3, dir: float, tint: Color) -> void:
	var x: float = (d.x + d.y) * 0.5 + 8.5 * dir
	st.car(x, GROUND, -47.0, dir, 1, {"tint": tint, "dust": 0.75, "rust": 0.45, "blocks": dir < 0.0})
	st._deck(d.x, d.y, d.z, -72.0, 6.4, {"solid": true})
	var was: int = k._p.size()
	for q in [0.1, 0.5, 0.9]:
		for z in [-68.0, -22.0]:
			st.post(lerpf(d.x, d.y, float(q)), d.z + 1.0, d.z + 5.0, float(z), 1.4, st.DARK)
	for q in [0.04, 0.96]:      # 차양을 받치는 팔
		st.bar(Vector3(lerpf(d.x, d.y, float(q)), d.z + 4.0, 1.0), Vector3(lerpf(d.x, d.y, float(q)), d.z + 17.0, -18.0), 1.6, 1.4, st.DARK)
	st.settle(was)

# ── 정비 칸과 세차 칸 ───────────────────────────────────────

# 기둥 둘짜리 리프트. 기둥은 차의 가운데를 앞뒤에서 문다. up 은 차를 든 높이다
func _lift(x: float, z: float, up: float) -> void:
	var paint: Dictionary = {"tint": Color(0.070, 0.090, 0.100), "wear": 0.72, "r": 1.0, "b": Vector4(0.9, 0.0, 0.0, 0.4), "takes": true}
	for q in [-46.0, 46.0]:
		k.solid(Vector3(x - 9.0, 478.0, z + float(q) - 6.0), Vector3(x + 9.0, GROUND, z + float(q) + 6.0), Kit.M.PAINT, paint, {"sides": "lr"})
		var was: int = k._p.size()
		st.base(Vector3(x, GROUND, z + float(q)), 15.0)
		var y: float = GROUND - up + 1.0
		k.block(Vector3(x - 13.0, y - 12.0, z + float(q) - 9.0), Vector3(x + 13.0, y + 10.0, z + float(q) + 9.0), Kit.M.PAINT, {"tint": st.DARK * 1.3, "wear": 0.6, "r": 1.0})
		for e in [-52.0, 48.0]:      # 차 밑으로 뻗은 두 팔
			st.bar(Vector3(x, y + 4.0, z + float(q)), Vector3(x + float(e), y + 2.0, z + float(q) * 0.42), 3.2, 2.6, st.DARK * 1.2)
		st.settle(was)
	k.block(Vector3(x - 8.0, 472.0, z - 52.0), Vector3(x + 8.0, 480.0, z + 52.0), Kit.M.PAINT, paint)

func _service() -> void:
	# 다리로 선 정비 단. 밑에 형광등이 달려 있다
	st.stand(D[10].x, D[10].y, D[10].z, GROUND, -78.0, 6.4, {"feet": [D[10].x + 14.0, D[10].y - 14.0], "brace": false})
	st.hung_deck(D[11].x, D[11].y, D[11].z, CEIL)
	# 부품 선반. 맨 윗단이 발판이다
	st._deck(D[12].x, D[12].y, D[12].z, -58.0, 6.4, {"solid": true})
	mo.bins(D[12].x + 6.0, D[12].y - 6.0, GROUND, -20.0, [500.0, 546.0, 592.0], 31, {"deep": 34.0, "dim": 1.1})
	# 리프트 둘. 왼쪽 것은 승합차를 들고 있고 오른쪽 것은 승용차를 내려놓았다
	_lift(2976.0, -196.0, 66.0)
	st.car(2976.0, GROUND - 66.0, -196.0, 1.0, 1, {"tint": Color(0.110, 0.116, 0.112), "dust": 0.8, "rust": 0.5})
	_lift(3446.0, -196.0, 20.0)
	st.car(3446.0, GROUND - 20.0, -196.0, -1.0, 0, {"tint": Color(0.120, 0.086, 0.066), "dust": 0.8, "rust": 0.5})
	mo.tyres(2862.0, GROUND, -150.0, 3, 12.0)
	mo.tyres(2836.0, GROUND, -166.0, 2, 12.0)
	# 기름통 셋과 바퀴 달린 공구함
	for e in [[2424.0, -214.0, 0.9], [2450.0, -226.0, 1.2], [3118.0, -232.0, 1.0]]:
		k.card(float(e[1]) + 11.0)
		k.put(Kit.S.CYL, Vector3(float(e[0]), GROUND - 14.5, float(e[1])), Vector3(10.0, 14.5, 10.0), Kit.M.PAINT, {"tint": Color(0.086, 0.094, 0.090) * float(e[2]), "wear": 0.75, "r": 1.0})
		for y in [9.0, 19.0]:
			k.put(Kit.S.TUBE, Vector3(float(e[0]), GROUND - float(y), float(e[1])), Vector3(10.6, 0.7, 10.6), Kit.M.PAINT, {"tint": Color(0.070, 0.076, 0.072), "a": Vector4(0.8, 0.0, 0.0, 0.0), "wear": 0.6})
		k.uncard()
	k.card(-222.0)
	k.block(Vector3(3156.0, 560.0, -246.0), Vector3(3194.0, 594.0, -224.0), Kit.M.PAINT, {"tint": Color(0.130, 0.060, 0.046), "wear": 0.6, "r": 0.8})
	for y in [567.0, 574.0, 582.0]:
		k.block(Vector3(3158.0, float(y), -224.4), Vector3(3192.0, float(y) + 1.0, -223.0), Kit.M.PLAIN, st.DULL)
	for x in [3161.0, 3189.0]:
		k.put(Kit.S.CYL, Vector3(float(x), 597.0, -232.0), Vector3(3.0, 1.4, 3.0), Kit.M.RUBBER, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.030, 0.030, 0.031)})
	k.uncard()

func _washers() -> void:
	# 물통 선반. 누운 물통 둘을 얹은 틀이고 위가 발판이다
	st._deck(D[13].x, D[13].y, D[13].z, -84.0, 6.4, {})
	var was: int = k._p.size()
	for x in [D[13].x + 8.0, D[13].y - 8.0]:
		for z in [-78.0, -22.0]:
			st.post(float(x), D[13].z + 6.0, GROUND, float(z), 2.6, st.DARK)
			st.base(Vector3(float(x), GROUND, float(z)), 6.0)
	st.settle(was)
	for e in [[D[13].x + 58.0, 0.92], [D[13].x + 144.0, 1.1]]:
		var c := Vector3(float(e[0]), D[13].z + 48.0, -50.0)
		k.card(-24.0)
		k.put(Kit.S.CYL, c, Vector3(25.0, 36.0, 25.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.150, 0.156, 0.150) * float(e[1]), "wear": 0.6, "r": 2.0, "takes": true})
		for q in [-24.0, 24.0]:
			k.put(Kit.S.TUBE, c + Vector3(float(q), 0.0, 0.0), Vector3(25.8, 1.2, 25.8), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": st.DARK, "a": Vector4(1.0, 0.0, 0.0, 0.0), "wear": 0.5})
		k.uncard()
	st.run([Vector3(D[13].x + 14.0, D[13].z + 76.0, -40.0), Vector3(D[13].y - 14.0, D[13].z + 76.0, -40.0)], 2.2, {"tint": st.DARK})
	st.hung_deck(D[14].x, D[14].y, D[14].z, CEIL)
	# 매단 다리의 밑면에서 등으로 내려오는 줄
	st.rod(Vector3(4140.0, D[14].z + 6.0, -14.0), Vector3(4140.0, 410.0, -14.0), 1.2, st.DARK)
	_stacker(D[15], [0, Color(0.096, 0.100, 0.096)], [0, Color(0.076, 0.070, 0.060)])
	# 세차 칸 사이의 벽에 감아 둔 호스와 손잡이 달린 밸브
	k.card(WALL + 12.0)
	for i in 4:
		k.put(Kit.S.TUBE, Vector3(3936.0, 500.0 + 0.8 * float(i), WALL + 4.0 + 2.0 * float(i)), Vector3(17.0 - 1.6 * float(i), 1.9, 17.0 - 1.6 * float(i)), Kit.M.RUBBER, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.040, 0.044, 0.046), "a": Vector4(1.9, 0.0, 0.0, 0.0)})
	st.disc(Vector3(3936.0, 500.0, WALL + 6.0), 5.0, 6.0, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.5})
	st.rod(Vector3(3952.0, 508.0, WALL + 8.0), Vector3(3950.0, 572.0, WALL + 8.0), 1.8, Color(0.040, 0.044, 0.046), Kit.M.RUBBER)
	k.uncard()
	p.cabinet(Vector3(3596.0, 486.0, WALL), Vector3(3640.0, 556.0, WALL + 14.0), Color(0.092, 0.100, 0.098))
	# 물을 받는 도랑
	k.reopen(floor_)
	k.block(Vector3(3664.0, GROUND - 0.2, -290.0), Vector3(4208.0, GROUND + 0.6, -274.0), Kit.M.PLAIN, st.HOLE)
	st.grating(3664.0, 4208.0, GROUND - 0.9, -290.0, -274.0, 1.4)
	k.close()

# 기계실. 블록을 쌓은 낮은 방이고 지붕이 발판이다
func _plant_room(d: Vector3) -> void:
	var skin: Dictionary = {"tint": Color(0.205, 0.202, 0.190), "b": Vector4(26.0, 12.6, 0.9, 0.35), "seed": 101, "wear": 0.0, "r": 0.0, "takes": true}
	k.mass(Vector3(d.x + 6.0, d.z + 10.0, WALL), Vector3(d.y - 6.0, GROUND, -12.0), {"sides": "lr"})
	k.block(Vector3(d.x + 6.0, d.z + 10.0, WALL), Vector3(d.y - 6.0, GROUND, -12.0), Kit.M.BRICK, skin)
	k.close()
	k.mass(Vector3(d.x, d.z, WALL), Vector3(d.y, d.z + 12.0, 5.0), {"sides": "tlr"})
	k.block(Vector3(d.x, d.z, WALL), Vector3(d.y, d.z + 12.0, 5.0), Kit.M.CONCRETE, conc(Color(0.150, 0.148, 0.140), 102))
	k.close()
	st.lip(d.x, d.y, d.z, 3.6, 6.4)
	st.door(d.x + 58.0, GROUND, -12.0, {"power": 0.0, "w": 36.0, "h": 66.0, "step": 0.6})
	var was: int = k._p.size()
	k.block(Vector3(d.y - 72.0, 496.0, -13.0), Vector3(d.y - 24.0, 540.0, -8.0), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": st.DARK, "a": Vector4(5.0, 0.8, 0.8, 0.0), "wear": 0.6})
	k.block(Vector3(d.y - 74.0, 494.0, -13.0), Vector3(d.y - 22.0, 542.0, -12.4), Kit.M.PLAIN, st.HOLE)
	for e in [[d.x + 5.0, d.x + 34.0], [d.x + 82.0, d.y - 5.0]]:      # 벽 밑의 굽도리. 깨진 블록 밑으로 뒤가 비치지 않게 한다
		k.block(Vector3(float(e[0]), GROUND - 8.0, -13.0), Vector3(float(e[1]), GROUND + 1.5, -9.0), Kit.M.CONCRETE, conc(Color(0.120, 0.118, 0.112), 103))
	st.settle(was)

# ── 천장에 매달린 것들과 오른쪽 끝 ──────────────────────────

func _overhead() -> void:
	st.duct(LEFT, 8.0, 222.0, -214.0, -150.0, 36.0, CEIL, {"tint": Parts.ZINC * 0.30})
	for e in [[-28.0, 8.0], [382.0, 418.0]]:
		k.solid(Vector3(float(e[0]), 187.0, WALL), Vector3(float(e[1]), 221.0, -212.0), Kit.M.GALV, {"tint": Parts.ZINC * 0.28, "r": 0.6, "b": Vector4(0.1, 0.0, 0.0, 0.0), "takes": true}, {"sides": "lrb"})
	st.duct(382.0, 736.0, 222.0, -214.0, -150.0, 36.0, CEIL, {"tint": Parts.ZINC * 0.30})
	st.duct(1784.0, 2356.0, 214.0, -214.0, -150.0, 36.0, CEIL, {"tint": Parts.ZINC * 0.30})
	k.solid(Vector3(2320.0, 180.0, WALL), Vector3(2356.0, 213.0, -212.0), Kit.M.GALV, {"tint": Parts.ZINC * 0.28, "r": 0.6, "b": Vector4(0.1, 0.0, 0.0, 0.0), "takes": true}, {"sides": "lrb"})      # 정비 칸 앞에서 벽 속으로 꺾인다
	st.duct(4600.0, 5376.0, 214.0, -214.0, -150.0, 36.0, CEIL, {"tint": Parts.ZINC * 0.30})
	_batten(Vector3(676.0, 214.0, -122.0), 34.0, 60.0, CEIL, G.HALL)
	_batten(Vector3(404.0, 214.0, -122.0), 34.0, 0.0, CEIL, G.HALL)
	_batten(Vector3(5028.0, 214.0, -122.0), 34.0, 150.0, CEIL, G.HALL)
	_batten(Vector3(4676.0, 214.0, -122.0), 34.0, 0.0, CEIL, G.HALL)
	_batten(Vector3(2560.0, 214.0, -122.0), 34.0, 0.0, CEIL, G.HALL)
	_batten(Vector3(3570.0, 214.0, -122.0), 34.0, 84.0, CEIL, G.HALL)
	_batten(Vector3(4330.0, 214.0, -122.0), 34.0, 58.0, CEIL, G.HALL)
	_batten(Vector3(1846.0, 214.0, -122.0), 34.0, 66.0, CEIL, G.HALL)
	_batten(Vector3(2150.0, 214.0, -122.0), 34.0, 0.0, CEIL, G.HALL)
	# 천장 밑을 지나는 소화 배관
	for e in [[LEFT, V0 - FIRE], [V1 + FIRE, V2], [V2 + FIRE, E0]]:
		k.card(-60.0)
		st.run([Vector3(float(e[0]), 186.0, -60.0), Vector3(float(e[1]), 186.0, -60.0)], 3.0, {"tint": Color(0.090, 0.034, 0.028), "ring": 118.0})
		k.uncard()
	# 기계실에서 천장의 덕트로 올라가는 덕트와 단열재를 감은 관 둘
	var was: int = k._p.size()
	k.block(Vector3(5086.0, 213.0, -206.0), Vector3(5126.0, D[6].z + 1.0, -168.0), Kit.M.GALV, {"tint": Parts.ZINC * 0.30, "r": 0.6, "b": Vector4(0.08, 0.0, 0.0, 0.0), "takes": true})
	for y in [262.0, 330.0, 402.0]:
		k.block(Vector3(5084.4, float(y) - 1.4, -207.6), Vector3(5127.6, float(y) + 1.4, -166.4), Kit.M.GALV, {"tint": Parts.ZINC * 0.24, "r": 0.3, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
	st.settle(was)
	for x in [4994.0, 5010.0]:
		st.run([Vector3(float(x), CEIL, -250.0), Vector3(float(x), D[6].z + 2.0, -250.0)], 5.4, {"mat": Kit.M.TARP, "tint": Color(0.150, 0.146, 0.130), "ring": 64.0})

func _right_end() -> void:
	var wall: Dictionary = conc(Color(0.270, 0.268, 0.256), 37)
	k.mass(Vector3(E0, CEIL, WALL), Vector3(RIGHT, GROUND, -16.0), {"sides": "l", "hollow": true})
	for e in [[E0, CEIL, 5446.0, GROUND], [5514.0, CEIL, RIGHT, GROUND], [5446.0, CEIL, 5514.0, 438.0]]:
		k.block(Vector3(float(e[0]), float(e[1]), WALL if float(e[0]) == E0 else -40.0), Vector3(float(e[2]), float(e[3]), -16.0), Kit.M.CONCRETE, wall)
	k.close()
	st.booth(5276.0, GROUND, -190.0, {"power": 90.0, "spill": 14.0, "group": G.BOOTH})
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, ROOM)

# ── 살림 ────────────────────────────────────────────────────

func _things() -> void:
	# 경사로의 발치. 빗물을 받는 도랑의 격자, 높이를 막는 막대, 모퉁이를 비추는 볼록 거울
	k.reopen(floor_)
	k.block(Vector3(66.0, GROUND - 0.2, -299.0), Vector3(324.0, GROUND + 0.6, -281.0), Kit.M.PLAIN, st.HOLE)
	st.grating(66.0, 324.0, GROUND - 0.9, -299.0, -281.0, 1.4)
	# 잘라 내고 다시 메운 포장 두 장. 마른 아스콘이라 걷는 줄에서 경사로의 빛이 번들거리지 않는다
	for e in [[LEFT, 236.0, -70.0, 0.052, 11], [268.0, 424.0, -56.0, 0.066, 12]]:
		k.block(Vector3(float(e[0]), GROUND - 0.4, float(e[2])), Vector3(float(e[1]), GROUND + 1.0, 5.0), Kit.M.ASPHALT, {"tint": Color(1.0, 1.0, 0.97) * float(e[3]), "b": Vector4(0.05, 0.7, 0.0, 0.0), "seed": int(e[4]), "r": 0.0, "takes": true})
	k.close()
	k.card(-262.0)
	k.block(Vector3(72.0, 198.0, -264.0), Vector3(318.0, 208.0, -262.0), Kit.M.PAINT, {"tint": Color(0.250, 0.245, 0.225), "wear": 0.75, "r": 0.6, "takes": true})
	for x in [96.0, 294.0]:
		st.dull(Vector3(float(x), CEIL, -263.0), Vector3(float(x), 198.0, -263.0), 0.8)
	k.uncard()
	k.mark(Kit.K.HAZARD, Vector3(195.0, 203.0, -262.0), Vector2(123.0, 5.0), Kit.F.WALL, Color(0.030, 0.030, 0.031), 0.85, Vector4(24.0, 1.0, 0.0, 0.0))
	k.card(WALL + 16.0)
	k.put(Kit.S.BALL, Vector3(366.0, 316.0, WALL + 11.0), Vector3(17.0, 17.0, 5.0), Kit.M.STEEL, {"tint": Color(0.46, 0.48, 0.49), "wear": 0.0, "b": Vector4(0.10, 0.0, 0.0, 0.0), "takes": false})
	k.put(Kit.S.TUBE, Vector3(366.0, 316.0, WALL + 10.0), Vector3(18.6, 2.2, 18.6), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.150, 0.085, 0.040), "a": Vector4(2.2, 0.0, 0.0, 0.0), "wear": 0.6})
	st.rod(Vector3(366.0, 334.0, WALL), Vector3(366.0, 324.0, WALL + 9.0), 1.6, st.DARK)
	k.uncard()
	# 왼쪽 끝의 벽. 빗물관과 전기함
	st.downpipe(26.0, CEIL, GROUND, WALL, 4.0, {"head": false})
	p.cabinet(Vector3(-52.0, 470.0, WALL), Vector3(-12.0, 540.0, WALL + 13.0), Color(0.100, 0.112, 0.112))
	# 셔터 옆의 소화전함과 관
	p.cabinet(Vector3(1812.0, 486.0, WALL), Vector3(1862.0, 556.0, WALL + 14.0), Color(0.092, 0.044, 0.035))
	st.run([Vector3(1880.0, 186.0, WALL + 8.0), Vector3(1880.0, GROUND, WALL + 8.0)], 3.4, {"tint": Color(0.090, 0.034, 0.028), "ring": 92.0})
	st.car(652.0, GROUND, -218.0, -1.0, 0, {"tint": Color(0.112, 0.108, 0.094), "dust": 0.95, "rust": 0.4})      # 먼지를 뒤집어쓴 채 잊힌 차
	# 오른쪽 벽의 환기구
	k.card(WALL + 7.0)
	k.block(Vector3(5218.0, 262.0, WALL), Vector3(5330.0, 342.0, WALL + 2.0), Kit.M.PLAIN, st.HOLE)
	k.block(Vector3(5218.0, 262.0, WALL + 1.0), Vector3(5330.0, 342.0, WALL + 6.0), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": st.DARK * 1.2, "a": Vector4(9.0, 1.0, 0.8, 0.0), "wear": 0.6})
	for e in [[5212.0, 256.0, 5336.0, 262.0], [5212.0, 342.0, 5336.0, 348.0], [5212.0, 262.0, 5218.0, 342.0], [5330.0, 262.0, 5336.0, 342.0], [5272.0, 262.0, 5276.0, 342.0]]:
		k.block(Vector3(float(e[0]), float(e[1]), WALL), Vector3(float(e[2]), float(e[3]), WALL + 7.0), Kit.M.PAINT, {"tint": st.DARK, "wear": 0.6, "r": 0.6})
	k.uncard()
	st.jersey(1652.0, GROUND, -236.0, 40.0, 0.0)
	st.jersey(4866.0, GROUND, -244.0, 40.0, 0.0)
	st.jersey(4640.0, GROUND, -248.0, 34.0, 8.0)
	# 폐타이어 더미
	for e in [[1470.0, -128.0, 4], [1494.0, -120.0, 2], [2380.0, -90.0, 3], [4934.0, -96.0, 3]]:
		k.card(float(e[1]) + 10.5)
		for i in int(e[2]):
			k.put(Kit.S.TUBE, Vector3(float(e[0]) + 1.6 * sin(float(i) * 2.4), GROUND - 4.4 - 8.6 * float(i), float(e[1])), Vector3(10.8, 4.3, 10.8), Kit.M.RUBBER, {"tint": Color(0.036, 0.036, 0.037), "a": Vector4(4.6, 0.0, 0.0, 0.0), "r": 2.0})
		k.uncard()
	# 초소 앞의 차단봉은 들린 채 멈춰 있다
	st.boom_gate(5216.0, GROUND, -132.0, -1.0, 118.0, 74.0)

# ── 칠과 얼룩 ───────────────────────────────────────────────

func _marks() -> void:
	k.letters("b2", Vector3(540.0, 382.0, WALL), 72.0, Kit.F.WALL, Color(0.37, 0.37, 0.33), 0.62)
	k.letters("zone", Vector3(660.0, 394.0, WALL), 26.0, Kit.F.WALL, Color(0.36, 0.36, 0.32), 0.68)
	k.letters("fix", Vector3(2338.0, 306.0, WALL), 30.0, Kit.F.WALL, Color(0.36, 0.36, 0.32), 0.62)
	k.letters("wash", Vector3(3576.0, 330.0, WALL), 30.0, Kit.F.WALL, Color(0.36, 0.36, 0.32), 0.62)
	k.letters("c", Vector3(4740.0, 306.0, WALL), 78.0, Kit.F.WALL, Color(0.36, 0.36, 0.32), 0.56)
	st.bays(880.0, 10, 80.0, GROUND, FRONT - 180.0, FRONT - 10.0, [])
	for e in [[1906.0, "11"], [2136.0, "12"]]:
		st.bays(float(e[0]), 1, 188.0, GROUND, -150.0, -14.0, [])
	st.bays(384.0, 2, 180.0, GROUND, -274.0, -150.0, ["11", "12"])
	st.bays(4590.0, 2, 170.0, GROUND, -274.0, -150.0, ["11", "12"])
	_arrow(404.0, -96.0, 1.0)
	_arrow(1700.0, -200.0, 1.0)
	# 세차 칸 앞의 젖은 바닥
	for e in [[3782.0, -190.0, 150.0, 70.0], [4090.0, -180.0, 160.0, 76.0], [3930.0, -90.0, 90.0, 26.0]]:
		k.mark(Kit.K.WET, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 0.85)
	# 경사로에서 굴러 들어온 바퀴 자국과 물 자국
	for e in [[470.0, -118.0, 210.0], [540.0, -176.0, 170.0], [1010.0, -210.0, 150.0], [2350.0, -210.0, 190.0], [3560.0, -150.0, 170.0], [4720.0, -190.0, 180.0]]:
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), 7.0), Kit.F.TOP, Color(0.022, 0.022, 0.023), 0.7)
	# 경사로 앞의 바닥을 때운 자리. 걷는 줄에서 젖은 바닥이 번들거리지 않게 한다
	for e in [[150.0, -52.0, 150.0, 40.0], [352.0, -44.0, 74.0, 30.0]]:
		k.mark(Kit.K.PATCH, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.060, 0.060, 0.058), 0.85)
	for e in [[980.0, -58.0, 60.0, 18.0], [1240.0, -40.0, 46.0, 16.0], [2010.0, -60.0, 52.0, 20.0], [2230.0, -44.0, 40.0, 14.0], [700.0, -150.0, 34.0, 12.0], [2700.0, -120.0, 66.0, 22.0], [2990.0, -170.0, 74.0, 24.0], [3446.0, -140.0, 50.0, 18.0], [4840.0, -40.0, 44.0, 14.0], [5200.0, -110.0, 44.0, 14.0]]:
		k.mark(Kit.K.OIL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.018, 0.018, 0.019), 0.7)
	# 천장의 틈에서 샌 물이 벽을 타고 내린 자리
	for e in [[20.0, 380.0, 44.0, 220.0], [404.0, 380.0, 30.0, 220.0], [742.0, 460.0, 20.0, 140.0], [2312.0, 400.0, 26.0, 200.0], [3530.0, 380.0, 40.0, 200.0], [3936.0, 400.0, 24.0, 190.0], [4420.0, 360.0, 48.0, 220.0], [4580.0, 400.0, 26.0, 200.0], [5190.0, 360.0, 48.0, 220.0], [5366.0, 420.0, 26.0, 180.0], [1800.0, 330.0, 26.0, 190.0]]:
		k.mark(Kit.K.DAMP, Vector3(float(e[0]), float(e[1]), WALL), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 0.8)
	for e in [[350.0, 250.0, 18.0, 90.0], [470.0, 420.0, 26.0, 90.0], [690.0, 420.0, 18.0, 88.0], [1786.0, 420.0, 22.0, 150.0], [3098.0, 300.0, 26.0, 130.0], [4280.0, 330.0, 30.0, 170.0], [4880.0, 300.0, 34.0, 130.0], [5280.0, 330.0, 30.0, 170.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), WALL), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.060, 0.056, 0.048), 0.6, Vector4(6.0, 0.4, 0.0, 0.0))
	for e in [[-20.0, 578.0, 90.0, 26.0], [380.0, 584.0, 52.0, 18.0], [1830.0, 584.0, 60.0, 18.0], [2330.0, 582.0, 46.0, 20.0], [3620.0, 582.0, 44.0, 20.0], [4250.0, 582.0, 40.0, 20.0], [4900.0, 582.0, 50.0, 20.0]]:
		k.mark(Kit.K.MOSS, Vector3(float(e[0]), float(e[1]), WALL), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.046, 0.056, 0.030), 0.7, Vector4(1.0, 0.0, 0.0, 0.0))
	# 층의 들보에서 흘러내린 물때와, 맨 아래층 기둥의 밑동에 두른 칠
	var d: RandomNumberGenerator = dice(77)
	for i in 22:
		k.mark(Kit.K.RUN if i % 3 > 0 else Kit.K.DAMP, Vector3(d.randf_range(800.0, 1720.0), float(LEVELS[i % 6]) + 14.0, FRONT), Vector2(d.randf_range(12.0, 40.0), 20.0), Kit.F.WALL, Color(0.060, 0.056, 0.048), 0.65, Vector4(5.0, 0.4, 0.0, 0.0))
	for x in [905.0, 1158.0, 1488.0]:
		k.mark(Kit.K.STRIPE, Vector3(float(x), 580.0, FRONT - 15.0), Vector2(15.0, 20.0), Kit.F.WALL, Color(0.070, 0.082, 0.078), 0.72)
		k.mark(Kit.K.STRIPE, Vector3(float(x), 557.0, FRONT - 15.0), Vector2(15.0, 3.0), Kit.F.WALL, Color(0.30, 0.295, 0.27), 0.66)
	for e in [[430.0, 520.0, 60.0, 40.0], [5160.0, 300.0, 70.0, 50.0], [4440.0, 300.0, 60.0, 50.0], [1846.0, 290.0, 50.0, 40.0]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), float(e[1]), WALL), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 14.0)

# 바닥에 칠한 화살표. 앞뒤로 눌려 보이므로 길게 늘여 그린다
func _arrow(x: float, z: float, dir: float) -> void:
	var col := Color(0.30, 0.295, 0.275)
	k.mark(Kit.K.STRIPE, Vector3(x, GROUND, z), Vector2(52.0, 5.0), Kit.F.TOP, col, 0.55)
	for q in [-1.0, 1.0]:
		k.mark(Kit.K.STRIPE, Vector3(x + 40.0 * dir, GROUND, z + 13.0 * float(q)), Vector2(22.0, 5.0), Kit.F.TOP, col, 0.55, Vector4.ZERO, -38.0 * float(q) * dir)

func _lights() -> void:
	st.fill(LEFT + 300.0, RIGHT - 300.0, CEIL + 30.0, 0.26, {"group": G.FILL, "col": Color(0.80, 0.90, 1.0)})
	# 층마다 서로 되비춘 빛. 켜진 등이 몇 되지 않아 골조가 통째로 묻히는 것을 막는다
	k.rect_light(Vector3((V0 + V1) * 0.5, 40.0, -70.0), Vector3(430.0, 0.0, 0.0), Vector3(0.0, 230.0, 0.0), Vector3(0.0, 0.0, -1.0), Color(1.0, 0.93, 0.74), 0.28, 80.0, 90.0, G.DIM)
	# 바깥의 밤하늘이 트인 경사로로 쏟는 빛
	k.rect_light(Vector3(-20.0, 150.0, -790.0), Vector3(150.0, 0.0, 0.0), Vector3(0.0, 0.0, 230.0), Vector3(0.0, 1.0, 0.12), MOON, 1.0, 60.0, 88.0, G.SKY)
	k.rect_light(Vector3(10.0, 206.0, -930.0), Vector3(130.0, 0.0, 0.0), Vector3(0.0, 60.0, 0.0), Vector3(0.24, 0.42, 1.0), MOON, 13.0, 50.0, 80.0, G.RAMP)
