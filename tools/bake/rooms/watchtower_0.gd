extends RefCounted

# 감시탑(1막). SILO-7 의 외벽 바로 앞에 선 탑을 밑에서 꼭대기의 관제실까지 올라간다.
# 밑에서는 외벽과 그 뒤의 검은 창고가 하늘까지 막아서고, 오를수록 그 지붕이 발아래로 내려가면서 안마당, 사일로, 뒤쪽 외벽, 도시의 불빛이 차례로 드러난다.
# 그래서 먼 풍경을 화면 좌표에 세운 그림(Night.gd)으로 두지 않고 진짜 땅 위에 진짜 거리로 지었다. 지평선은 언제나 눈높이에 있다.
# 탑은 옛 콘크리트 기둥(계단이 든 속)의 둘레에 나중에 강철 골조를 세우고 관제실을 얹은 것이다. 옛 관제실은 가운데 높이에 버려져 있다.
# 빛은 꼭대기 관제실의 띠창이 맨 앞이고, 밑에서는 탑의 어귀에 켠 등 하나가 맡는다. 탐조등은 게임이 그린다.
#     python tools/bake/bake.py shoot watchtower_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view watchtower_0 <그림.jpg> --cam "640,160;640,700;640,1200;640,1700;640,2140"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")

const NAME: String = "watchtower_0"
const EDGE: float = 9.0          # 바닥 앞 끝이 게임 면보다 나온 길이
const FENCE: float = -330.0      # 탑의 마당을 두른 철망
const WALL: float = -600.0       # 외벽의 앞면
const HIGH: float = 226.0        # 외벽의 높이. 외곽 방의 외벽과 같다
const YARD: float = -646.0       # 안마당이 시작되는 자리. 외벽의 뒷면보다 뒤다
const FAR: float = -15600.0      # 뒤쪽 외벽
const RIM: float = -200000.0     # 땅의 끝. 여기서 지평선과 13px 떨어져 있고 도시가 그 앞을 가린다

# 탑의 치수. Street.gd 의 landing 이 읽는 꼴이다
const T: Dictionary = {"x": 640.0, "y0": 330.0, "y1": 2380.0, "z": -167.0, "low": 236.0, "high": 150.0, "deep": 83.0, "leg": 11.0}
const MAST_Z: float = -95.0      # 저격수의 둥지를 다는 두 기둥의 가운데 줄

enum G { SKY = 1, WALL = 2, YARD = 4, BASE = 8, STAIR = 16, CAB = 32, FILL = 64, LOW = 128, DOOR = 256, POST = 512, NEST = 1024, MID = 2048, ARM = 4096, LOWER = 8192 }      # 등의 무리

const AMBER := Color(1.0, 0.60, 0.28)
const OFFICE := Color(1.0, 0.74, 0.46)      # 사무실의 창

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var wt: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_watchtower", 0)
var gy: float = MapData.ground_y(map)      # 바닥의 높이
var decks: Array[Vector3] = []
var placed: Array[String] = []
var floor_: int = -1
var land_: int = -1              # 안마당 땅의 덩어리 번호

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.BASE | G.CAB,
		"fog": 0.0004, "fog_g": 0.42, "amb": Vector4(0.0040, 0.0060, 0.0100, 0.020),
		"fog_tint": Vector4(0.88, 0.93, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.3, 0.7),
	}

func zones() -> Dictionary:
	# 먼 데의 공기. 도시의 빛을 머금어 멀수록 지평선의 색으로 바랜다. 땅에 가까운 안개는 amb 의 넷째 값의 열에 하나만 빛나므로 크게 적는다
	var air: Dictionary = {"far": 300000.0, "fog": 0.000036, "fog_tint": Vector4(1.0, 0.86, 0.84, 0.0), "amb": Vector4(0.0040, 0.0056, 0.0086, 0.300), "fog_room": Vector4(0.0, 1.0, 0.0, 1.0), "fog_lights": 0, "lights": G.SKY | G.YARD | G.WALL}
	return {
		"sky": {"scale": 1.3, "spp": 24, "far": 400000.0, "fog": 0.0, "fog_lights": 0, "clean": [], "together": 1.0},
		"town": {"scale": 2.8, "spp": 24, "far": 300000.0, "fog": 0.0, "fog_lights": 0, "clean": []},
		"field": {"scale": 1.4, "spp": 48}.merged(air).merged({"fog": 0.000085}, true),
		"land": {"scale": 1.5, "spp": 64}.merged(air),
		"site": {"scale": 2.1, "spp": 64}.merged(air),
		"wall": {"scale": 1.35, "spp": 64, "lights": 0xffff & ~G.YARD & ~G.LOW},
		"near": {"scale": 1.32, "spp": 64, "lights": 0xffff & ~G.YARD & ~G.LOW},
		"low": {"scale": 0.8, "spp": 64, "lights": G.LOW},
	}

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	wt = Water.new(kit)
	s = Night.new(kit, gy)
	decks = st.decks(map)
	_heaven()
	_town()
	_land()
	_curtain()
	_works()
	_core()
	_rear()
	_wall()
	k.zone = "near"
	_ground()
	_apron()
	_foot()
	_shaft()
	_old_cabin()
	_clad()
	_frame()
	_walks()
	_masts()
	_cab()
	_lights()
	# 가까운 철골의 칠이 벗겨진 정도를 한꺼번에 누른다. 살마다 흰 점이 박히면 발판보다 먼저 눈에 띄고 그림도 커진다
	for q in k._p:
		var e: Dictionary = q
		if str(e["zone"]) == "near" and int(e["m"]) == Kit.M.PAINT and float(e["wear"]) > 0.3:
			e["wear"] = 0.3 + (float(e["wear"]) - 0.3) * 0.4
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, NAME)

func dice(n: int) -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	d.seed = n * 7919 + 13
	return d

# 깊이 z 에서 1px 이 화면에 몇 px 로 보이는가
func sc(z: float) -> float:
	return Kit.EYE_D / (Kit.EYE_D - z)

# 깊이 z 의 것이 화면의 가로 자리 sx 에 보이려면 서 있을 x
func wx(sx: float, z: float) -> float:
	return 640.0 + (sx - 640.0) / sc(z)

# ── 하늘과 도시 ─────────────────────────────────────────────

# 하늘과 먼 도시의 재질은 화면 좌표로 셈한다(gl/matter_street.comp 의 on_screen). 눈이 그 기준 자리(y 250)에 있을 때 지평선이 250 이므로 그 값을 적으면,
# 카메라가 어디까지 오르내려도 밝은 띠가 지평선에 붙어 있다
func _heaven() -> void:
	k.sky[0] = Vector4(0.0030, 0.0052, 0.0088, 0.58)
	k.sky[1] = Vector4(0.0112, 0.0158, 0.0214, 250.0)
	k.sky[2] = Vector4(0.0250, 0.0124, 0.0046, 88.0)
	k.sky[3] = Vector4.ZERO
	k.zone = "sky"
	var z: float = -230000.0
	k.block(Vector3(wx(-80.0, z), -36000.0, z - 400.0), Vector3(wx(1360.0, z), 46000.0, z), Kit.M.SKY, {"r": 0.1, "seed": 5})

# 공기에 묻힌 정도와 밑동. 도시의 재질이 읽는 값이다. haze 는 0(가까움)에서 1(공기 색뿐)까지다
func _air(z: float, haze: float, mist: float = 0.0) -> Vector4:
	return Vector4(haze, 0.8, mist, 250.0 + (gy - 250.0) * sc(z))

# 도시의 집 한 채. x 는 가운데, w 와 h 는 월드 px 다
func _tower_block(x: float, z: float, w: float, h: float, d: RandomNumberGenerator, haze: float, lit: float, glow: float) -> void:
	var cell := Vector2(d.randf_range(2.5, 3.4), d.randf_range(3.4, 4.6)) / sc(z)      # 창 한 칸. 화면에서 3px 안팎이라야 뭉개지지 않는다
	var tint := Color(0.16, 0.165, 0.175) * d.randf_range(0.6, 1.25)
	var o: Dictionary = {"tint": tint, "a": Vector4(cell.x, cell.y, lit, glow), "b": _air(z, haze, 1500.0 * sc(z)), "r": 0.1, "seed": d.randi() & 1023}
	var deep: float = w * d.randf_range(0.5, 0.9)
	k.block(Vector3(x - w * 0.5, gy - h, z - deep), Vector3(x + w * 0.5, gy, z), Kit.M.FAR, o)
	if d.randf() < 0.6:      # 옥상의 한 단
		var a: float = w * d.randf_range(0.2, 0.36)
		var c: float = x + w * d.randf_range(-0.16, 0.16)
		k.block(Vector3(c - a, gy - h - w * d.randf_range(0.10, 0.26), z - deep * 0.7), Vector3(c + a, gy - h, z - deep * 0.2), Kit.M.FAR, o.merged({"a": Vector4.ZERO, "tint": tint * 0.8}, true))

# 도시. 줄마다 깊이 하나씩 그림 한 장에 담는다. 가까운 줄은 낮고 먼 줄은 높으며, 가운데의 높은 집들은 지평선 위로 솟는다
func _town() -> void:
	k.zone = "town"
	# [깊이, 화면에서의 집 너비, 낮은 집, 높은 집, 공기에 묻힌 정도, 켜진 창의 비율, 창의 밝기]
	var rows: Array = [
		[-21000.0, 26.0, 300.0, 900.0, 0.42, 0.13, 0.30], [-25500.0, 24.0, 400.0, 1300.0, 0.52, 0.14, 0.28], [-31500.0, 22.0, 500.0, 1700.0, 0.60, 0.14, 0.26],
		[-40000.0, 20.0, 700.0, 2500.0, 0.68, 0.13, 0.24], [-54000.0, 18.0, 900.0, 3600.0, 0.75, 0.12, 0.22], [-80000.0, 16.0, 1200.0, 5200.0, 0.82, 0.10, 0.20],
	]
	for i in rows.size():
		var e: Array = rows[i]
		var z: float = float(e[0])
		var d: RandomNumberGenerator = dice(20 + i)
		k.card(z)
		var sx: float = -40.0
		while sx < 1330.0:
			var w: float = float(e[1]) * d.randf_range(0.6, 1.7)
			# 높은 집은 몇 군데에 몰려 있다
			var hill: float = 0.5 + 0.5 * sin(sx * 0.0071 + float(i) * 1.9) * sin(sx * 0.0173 + float(i) * 0.7 + 1.0)
			var h: float = lerpf(float(e[2]), float(e[3]), clampf(hill * hill * d.randf_range(0.5, 1.5), 0.0, 1.0))
			if not _on_avenue(sx, w, z):
				_tower_block(wx(sx + w * 0.5, z), z, w / sc(z), h, d, float(e[4]), float(e[5]), float(e[6]))
			sx += w + (d.randf_range(2.0, 14.0) if d.randf() < 0.7 else d.randf_range(14.0, 34.0))
		k.uncard()
	# 줄 사이로 난 큰길의 가로등. 가로로 늘어선 점들이다
	for i in rows.size() - 1:
		var z: float = lerpf(float(rows[i][0]), float(rows[i + 1][0]), 0.45)
		var d: RandomNumberGenerator = dice(60 + i)
		k.card(z)
		var sx: float = -30.0
		while sx < 1320.0:
			if d.randf() < 0.82:
				var r: float = d.randf_range(0.9, 1.35) / sc(z)
				k.put(Kit.S.BALL, Vector3(wx(sx, z), gy - 260.0, z), Vector3(r, r, r), Kit.M.GLOW, {"tint": Night.SODIUM if d.randf() < 0.8 else Color(0.85, 0.92, 1.0), "b": Vector4(d.randf_range(0.10, 0.34), 0.0, 0.0, 0.0)})
			sx += d.randf_range(7.0, 21.0) * (1.0 + 0.12 * float(i))
		k.uncard()

	_avenues()
	_outskirts()

# 도시 속으로 곧게 뻗은 큰길 둘. 높은 데서만 그 속이 들여다보이고, 가로등이 지평선 쪽으로 모인다. 길이 지나는 자리에는 집을 세우지 않는다
const AVENUES: Array = [-6900.0, 9800.0]

func _on_avenue(sx: float, w: float, z: float) -> bool:
	for x in AVENUES:
		if absf(640.0 + (float(x) - 640.0) * sc(z) - sx - w * 0.5) < w * 0.5 + 330.0 * sc(z):
			return true
	return false

func _avenues() -> void:
	var d: RandomNumberGenerator = dice(84)
	for x in AVENUES:
		var z: float = -19200.0
		while z > -90000.0:
			for side in [-1.0, 1.0]:
				if d.randf() < 0.9:
					var r: float = lerpf(1.35, 0.8, clampf((-z - 19000.0) / 50000.0, 0.0, 1.0)) / sc(z)
					k.card(z)
					k.put(Kit.S.BALL, Vector3(float(x) + 210.0 * float(side), gy - 270.0, z), Vector3(r, r * 0.8, r), Kit.M.GLOW, {"tint": Night.SODIUM, "b": Vector4(lerpf(0.62, 0.22, clampf((-z - 19000.0) / 50000.0, 0.0, 1.0)) * d.randf_range(0.8, 1.2), 0.0, 0.0, 0.0)})
					k.uncard()
			z *= 1.085

# 도시와 뒤쪽 외벽 사이의 들. 낮은 집 몇과, 도시를 두른 고가도로가 지난다. 고가도로가 도시의 밑동을 가린다
func _outskirts() -> void:
	var d: RandomNumberGenerator = dice(88)
	var z: float = -20300.0
	k.card(z)
	var o: Dictionary = {"tint": Color(0.11, 0.115, 0.12), "a": Vector4.ZERO, "b": _air(z, 0.34, 700.0 * sc(z)), "r": 0.1}
	k.block(Vector3(wx(-60.0, z), gy - 330.0, z - 240.0), Vector3(wx(1340.0, z), gy - 250.0, z), Kit.M.FAR, o)
	var sx: float = -40.0
	while sx < 1330.0:
		var x: float = wx(sx, z)
		k.block(Vector3(x - 40.0, gy - 252.0, z - 160.0), Vector3(x + 40.0, gy, z - 60.0), Kit.M.FAR, o)
		sx += d.randf_range(26.0, 40.0)
	k.uncard()
	k.card(z + 40.0)
	sx = -30.0
	while sx < 1320.0:      # 고가도로의 등과 달리는 차의 불빛
		var x: float = wx(sx, z)
		if d.randf() < 0.86:
			k.put(Kit.S.BALL, Vector3(x, gy - 560.0, z + 20.0), Vector3(22.0, 15.0, 20.0), Kit.M.GLOW, {"tint": Night.SODIUM, "b": Vector4(d.randf_range(0.34, 0.62), 0.0, 0.0, 0.0)})
			k.block(Vector3(x - 5.0, gy - 556.0, z), Vector3(x + 5.0, gy - 330.0, z + 10.0), Kit.M.FAR, o)
		if d.randf() < 0.35:
			var c: float = x + d.randf_range(200.0, 500.0)
			k.put(Kit.S.BALL, Vector3(c, gy - 344.0, z + 20.0), Vector3(17.0, 12.0, 12.0), Kit.M.GLOW, {"tint": Color(0.95, 0.96, 1.0), "b": Vector4(0.42, 0.0, 0.0, 0.0)})
		sx += d.randf_range(38.0, 74.0)
	k.uncard()
	for e in [[-17700.0, 0.26], [-18900.0, 0.30]]:      # 들의 낮은 집들
		z = float(e[0])
		k.card(z)
		sx = d.randf_range(-40.0, 20.0)
		while sx < 1320.0:
			var w: float = d.randf_range(12.0, 40.0) / sc(z)
			if not _on_avenue(sx, w * sc(z), z):
				_tower_block(wx(sx, z) + w * 0.5, z, w, d.randf_range(110.0, 260.0), d, float(e[1]), 0.16, 0.34)
			sx += w * sc(z) + d.randf_range(16.0, 96.0)
		k.uncard()

# ── 안마당 ──────────────────────────────────────────────────
# 자리는 실제 거리로 적는다. 화면에서의 크기는 거리에 따라 저절로 정해진다. z -8000 에서 1px 은 0.14px 로 보인다.

func _land() -> void:
	# 뒤쪽 외벽 너머의 들과 도시의 땅. 도시의 줄 사이로 드러나므로 도시만큼 짙은 공기에 묻는다
	k.zone = "field"
	k.solid(Vector3(-190000.0, gy, RIM), Vector3(190000.0, gy + 40.0, FAR), Kit.M.GRAVEL, {"tint": Color(0.040, 0.042, 0.038), "b": Vector4(0.0, 60.0, 0.1, 0.0), "seed": 71, "r": 0.0, "takes": false}, {"sides": "t"})
	k.zone = "land"
	# 마당
	land_ = k.mass(Vector3(-13000.0, gy, FAR), Vector3(14200.0, gy + 40.0, YARD), {"sides": "t", "look": "yard"})
	k.block(Vector3(-13000.0, gy, FAR), Vector3(14200.0, gy + 40.0, YARD), Kit.M.CONCRETE, {"tint": Color(0.092, 0.092, 0.088), "b": Vector4(600.0, 600.0, 0.9, 0.7), "seed": 72, "r": 0.0, "wear": 0.6, "takes": true})
	# 풀이 난 빈터와 밝은 콘크리트 마당. [x0, x1, z0, z1, 종류]
	for e in [
		[-3040.0, 1100.0, -2440.0, -2100.0, 1], [-5400.0, -3560.0, -4300.0, -1500.0, 0], [600.0, 2000.0, -4300.0, -3300.0, 1], [-2850.0, 2100.0, -6150.0, -5000.0, 0], [3700.0, 7600.0, -4300.0, -2200.0, 0],
		[3650.0, 6400.0, -6700.0, -5050.0, 2], [-9800.0, -3600.0, -8700.0, -5000.0, 0], [-150.0, 1900.0, -8600.0, -6300.0, 1], [4900.0, 9800.0, -8600.0, -7000.0, 0], [-3000.0, 3600.0, -10700.0, -9400.0, 0],
		[-10000.0, 11000.0, -15500.0, -13600.0, 0], [600.0, 1300.0, -13400.0, -10900.0, 1],
	]:
		var kind: int = int(e[4])
		var skin: Dictionary = [
			{"tint": Color(0.036, 0.042, 0.030), "b": Vector4(0.05, 30.0, 0.1, 0.0)}, {"tint": Color(0.140, 0.138, 0.130), "b": Vector4(420.0, 420.0, 0.8, 0.7)}, {"tint": Color(0.085, 0.080, 0.070), "b": Vector4(0.9, 24.0, 0.1, 0.0)}][kind]
		k.block(Vector3(float(e[0]), gy - 0.6, float(e[2])), Vector3(float(e[1]), gy + 4.0, float(e[3])), Kit.M.CONCRETE if kind == 1 else Kit.M.GRAVEL, skin.merged({"r": 0.0, "takes": true, "seed": int(absf(float(e[0])))  & 511}))
	# 포장한 길. 가로로 난 길 셋과, 정문에서 사일로로 뻗은 길과, 왼쪽을 곧게 가로지르는 길
	# 젖어 번들거리기만 하고 고인 물은 없다. 이만큼 멀면 웅덩이가 화면에서 1px 두께의 토막이 되어 깨진 그림처럼 보인다
	var way: Dictionary = {"tint": Color(0.050, 0.050, 0.052), "b": Vector4(0.45, 0.35, 0.0, 0.0), "r": 0.0, "takes": true}
	for e in [[-2080.0, -1700.0], [-4900.0, -4420.0], [-9300.0, -8800.0]]:
		k.block(Vector3(-13000.0, gy - 1.2, float(e[0])), Vector3(14200.0, gy + 4.0, float(e[1])), Kit.M.ASPHALT, way.merged({"seed": int(-float(e[0])) & 511}))
	_lane(Vector2(1290.0, -700.0), Vector2(3240.0, -7500.0), 240.0, way)
	_lane(Vector2(-3300.0, -700.0), Vector2(-3300.0, -15000.0), 200.0, way)
	k.close()

# 비스듬히 난 길. 두 끝은 (x, z) 이고 half 는 반 폭이다
func _lane(a: Vector2, b: Vector2, half: float, o: Dictionary) -> void:
	var d: Vector2 = b - a
	k.put(Kit.S.BOX, Vector3((a.x + b.x) * 0.5, gy + 0.5, (a.y + b.y) * 0.5), Vector3(half, 2.0, d.length() * 0.5), Kit.M.ASPHALT, o.merged({"rot": Vector3(0.0, rad_to_deg(atan2(d.x, d.y)), 0.0), "seed": 77}))

# 가로등. 머리는 dir 쪽으로 내민다. 멀리서도 기둥이 보이도록 화면에서 0.7px 보다 가늘어지지 않게 한다
func _lamp(x: float, z: float, h: float, power: float, dir: float = 1.0) -> void:
	var u: float = 1.0 / sc(z)      # 화면의 1px
	var r: float = maxf(4.0, 0.7 * u)
	var arm: float = 60.0 * dir
	k.card(z)
	k.block(Vector3(x - r, gy - h, z - r), Vector3(x + r, gy, z + r), Kit.M.PAINT, {"tint": st.DARK})
	k.block(Vector3(minf(x, x + arm), gy - h - r * 1.4, z - r), Vector3(maxf(x, x + arm), gy - h, z + r), Kit.M.PAINT, {"tint": st.DARK})
	_spark(Vector3(x + arm, gy - h + 6.0, z), 1.25, clampf(power / 900.0, 0.6, 2.6))
	k.uncard()
	k.rect_light(Vector3(x + arm, gy - h + 14.0, z), Vector3(14.0, 0.0, 0.0), Vector3(0.0, 0.0, 14.0), Vector3(0.0, 1.0, 0.0), AMBER, power, 44.0, 82.0, G.YARD)

# 멀리 켜진 등의 유리. r 은 화면에서의 반지름(px)이다
func _spark(at: Vector3, r: float, power: float) -> void:
	var keep: int = k.kind
	var g: float = maxf(7.0, r / sc(at.z))
	k.kind = Kit.LENS
	k.put(Kit.S.BALL, at, Vector3(g * 1.2, g * 0.8, g), Kit.M.LAMP, {"tint": st.GLASS, "b": Vector4(power, 0.0, 0.0, 0.0)})
	k.kind = keep

# 카메라가 끝에서 끝까지 오르는 동안 앞면과 뒷면이 화면에서 이만큼(px) 넘게 어긋나면 덩어리로 감싼다
func _deep(z0: float, z1: float) -> bool:
	return (sc(z1) - sc(z0)) * 990.0 > 5.0

# 네모난 집. z0 은 뒤, z1 은 앞이다. 앞뒤로 깊은 집은 덩어리로 감싸 지붕이 제 원근으로 열리게 하고, 얕은 집은 그림 한 장에 담는다.
# o: tint, mat, b, edge(지붕의 둘레 턱 9. 0 이면 없음. 덩어리의 tol 인 12 보다 높으면 지붕 바닥이 윗면 그림에서 빠져 뒤의 땅이 비친다)
func _house(x0: float, x1: float, z0: float, z1: float, h: float, o: Dictionary = {}) -> void:
	var edge: float = float(o.get("edge", 9.0))
	var top: float = gy - h
	var skin: Dictionary = {"tint": o.get("tint", Parts.CONC * 0.62), "b": o.get("b", Vector4(180.0, 120.0, 0.9, 0.7)), "r": 0.6, "wear": 0.6, "takes": true, "seed": int(absf(x0 + z1)) & 511}
	var close_: bool = _deep(z0, z1)
	if close_:
		k.mass(Vector3(x0, top - edge, z0), Vector3(x1, gy, z1), {"sides": "lrt", "tol": 12.0})
	else:
		k.card(z1)
	k.block(Vector3(x0, top, z0), Vector3(x1, gy, z1), int(o.get("mat", Kit.M.CONCRETE)), skin)
	if edge > 0.0:
		var t: float = maxf(8.0, 0.8 / sc(z1))
		for e in [[x0, x1, z1 - t, z1], [x0, x1, z0, z0 + t], [x0, x0 + t, z0, z1], [x1 - t, x1, z0, z1]]:
			k.block(Vector3(float(e[0]), top - edge, float(e[2])), Vector3(float(e[1]), top + 2.0, float(e[3])), Kit.M.CONCRETE, skin.merged({"tint": (skin["tint"] as Color) * 0.86}, true))
	if close_:
		k.close()
	else:
		k.uncard()

# 지붕에 얹힌 상자. h0 은 앉은 자리의 높이다
func _box(x0: float, x1: float, z0: float, z1: float, h0: float, h1: float, tint: Color, mat: int = Kit.M.PAINT) -> void:
	var o: Dictionary = {"tint": tint, "wear": 0.5, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0)}
	if _deep(z0, z1):
		k.solid(Vector3(x0, gy - h1, z0), Vector3(x1, gy - h0, z1), mat, o, {"sides": "lrt"})
	else:
		k.card(z1)
		k.block(Vector3(x0, gy - h1, z0), Vector3(x1, gy - h0, z1), mat, o)
		k.uncard()

# 창들. x0~x1 과 h0~h1(땅에서 잰 높이)을 nx 칸 ny 층으로 나누고 on 의 비율만 켠다. 몰려 있도록 층마다 비율을 달리한다.
# 화면에서 한 칸이 3px 도 안 되는 먼 집은 꺼진 창을 짓지 않는다
func _windows(x0: float, x1: float, h0: float, h1: float, z: float, nx: int, ny: int, on: float, power: float, seed_: int, col: Color = OFFICE) -> void:
	var d: RandomNumberGenerator = dice(300 + seed_)
	var cw: float = (x1 - x0) / float(nx)
	var ch: float = (h1 - h0) / float(ny)
	k.card(z)
	for j in ny:
		var busy: float = on * (2.4 if d.randf() < 0.28 else (0.9 if d.randf() < 0.6 else 0.25))
		for i in nx:
			var lit: bool = d.randf() < busy
			var x: float = x0 + cw * (float(i) + 0.5)
			var y: float = gy - h0 - ch * (float(j) + 0.5)
			var bright: float = power * d.randf_range(0.5, 1.2)
			if not lit and cw * sc(z) < 9.0:
				continue
			k.block(Vector3(x - cw * 0.30, y - ch * 0.30, z - 4.0), Vector3(x + cw * 0.30, y + ch * 0.26, z + 1.5), Kit.M.PANE if cw * sc(z) > 9.0 else Kit.M.GLOW,
				{"tint": col, "r": 0.1, "seed": d.randi() & 1023, "b": Vector4(bright if lit else 0.0, 0.0, 0.7, 0.0)})
	k.uncard()

# 외벽 바로 뒤의 창고와 막사. 밑에서는 이것들이 하늘까지 막아서고, 조금 오르면 지붕이 내려다보인다. 사이의 틈이 정문의 길이고 그 끝에 사일로가 보인다
func _curtain() -> void:
	k.zone = "site"
	# 톱니지붕의 창고. 지붕의 창에서 속의 불빛이 샌다
	_house(-1500.0, 470.0, -1560.0, -880.0, 520.0, {"edge": 0.0, "tint": Parts.CONC * 0.50})
	for i in 5:
		var zf: float = -884.0 - 134.0 * float(i)
		var d: RandomNumberGenerator = dice(90 + i)
		k.card(zf)
		k.put(Kit.S.BOX, Vector3(-515.0, gy - 548.0, zf - 62.0), Vector3(985.0, 3.0, 78.0), Kit.M.TIN, {"rot": Vector3(27.0, 0.0, 0.0), "tint": Color(0.10, 0.105, 0.105), "b": Vector4(60.0, 160.0, 0.6, 0.0)})
		var x: float = -1500.0
		var room: float = d.randf_range(200.0, 420.0)      # 속의 불은 칸막이마다 켜지고 꺼져 있다
		var lit: float = [0.20, 0.0, 0.10, 0.0, 0.0][i]
		while x < 466.0:
			var w: float = minf(d.randf_range(52.0, 66.0), 470.0 - x)
			room -= w
			if room < 0.0:
				room = d.randf_range(130.0, 460.0)
				lit = 0.0 if d.randf() < [0.40, 0.76, 0.60, 0.88, 0.70][i] else d.randf_range(0.06, 0.20) * [1.0, 0.6, 0.8, 0.5, 0.6][i]
			k.block(Vector3(x + 2.0, gy - 578.0, zf - 6.0), Vector3(x + w - 2.0, gy - 522.0, zf - 2.0), Kit.M.PANE, {"tint": AMBER, "b": Vector4(lit * d.randf_range(0.7, 1.1) if d.randf() > 0.12 else 0.0, 0.0, 0.9, 1.0), "seed": d.randi() & 1023, "r": 0.1})
			x += w
		k.block(Vector3(-1500.0, gy - 584.0, zf - 8.0), Vector3(470.0, gy - 577.0, zf + 2.0), Kit.M.PAINT, {"tint": st.DARK})
		k.uncard()
	# 창고의 벽. 판을 이은 세로 띠와 물받이, 높은 데 난 작은 창 몇
	k.card(-876.0)
	for x in [-1100.0, -640.0, -212.0, 140.0, 440.0]:
		k.block(Vector3(float(x) - 7.0, gy - 520.0, -882.0), Vector3(float(x) + 7.0, gy, -874.0), Kit.M.CONCRETE, conc(0.42))
	k.block(Vector3(-1500.0, gy - 526.0, -886.0), Vector3(476.0, gy - 512.0, -870.0), Kit.M.PAINT, {"tint": st.DARK, "wear": 0.6})
	k.uncard()
	_windows(-380.0, 120.0, 380.0, 450.0, -879.0, 7, 1, 0.30, 0.34, 5)
	k.card(-862.0)      # 벽을 타고 올라가 지붕으로 들어가는 굵은 배기관과, 지붕으로 오르는 사다리
	p.pipe(Vector3(262.0, gy, -858.0), Vector3(262.0, gy - 500.0, -858.0), 17.0, st.DARK * 1.5, 150.0, 0.6)
	k.put(Kit.S.ELBOW, Vector3(262.0, gy - 520.0, -858.0), Vector3(22.0, 22.0, 17.0), Kit.M.PAINT, {"tint": st.DARK * 1.4, "a": Vector4(20.0, 17.0, 0.0, 0.0)})
	for y in [120.0, 262.0, 430.0]:
		k.block(Vector3(240.0, gy - float(y) - 4.0, -878.0), Vector3(284.0, gy - float(y) + 4.0, -840.0), Kit.M.PAINT, {"tint": st.DEEP})
	p.ladder(388.0, gy - 560.0, gy, -866.0, 13.0, st.DARK * 1.3)
	k.uncard()
	# 지붕이 판판한 기계동
	_house(560.0, 1150.0, -1480.0, -930.0, 440.0, {"tint": Parts.CONC * 0.56})
	_box(610.0, 760.0, -1130.0, -1010.0, 440.0, 492.0, Color(0.115, 0.120, 0.118))
	_box(800.0, 890.0, -1290.0, -1200.0, 440.0, 520.0, Color(0.100, 0.104, 0.104))
	_box(960.0, 1120.0, -1420.0, -1180.0, 440.0, 540.0, Parts.CONC * 0.5, Kit.M.CONCRETE)
	k.card(-926.0)      # 앞벽의 환기창과 옥상으로 올라가는 관
	for e in [[600.0, 690.0, 330.0, 392.0], [716.0, 806.0, 330.0, 392.0], [1010.0, 1100.0, 306.0, 392.0]]:
		k.block(Vector3(float(e[0]), gy - float(e[3]), -930.0), Vector3(float(e[1]), gy - float(e[2]), -926.0), Kit.M.PAINT, {"tint": st.DEEP})
		var y: float = gy - float(e[3]) + 7.0
		while y < gy - float(e[2]) - 3.0:
			k.block(Vector3(float(e[0]) + 4.0, y, -927.0), Vector3(float(e[1]) - 4.0, y + 4.6, -922.0), Kit.M.PAINT, {"tint": st.DARK * 1.3, "wear": 0.6})
			y += 10.4
	for x in [902.0, 924.0]:
		k.bar(Kit.S.CYL, Vector3(float(x), gy, -918.0), Vector3(float(x), gy - 462.0, -918.0), 6.0, 6.0, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.6, "wear": 0.5})
	k.uncard()
	k.card(-1180.0)      # 옥상으로 나오는 문과 그 위의 등
	k.block(Vector3(1010.0, gy - 508.0, -1181.0), Vector3(1044.0, gy - 440.0, -1178.0), Kit.M.PAINT, {"tint": st.DARK, "wear": 0.4})
	_spark(Vector3(1027.0, gy - 518.0, -1174.0), 1.3, 1.6)
	k.uncard()
	k.rect_light(Vector3(1027.0, gy - 514.0, -1168.0), Vector3(8.0, 0.0, 0.0), Vector3(0.0, 0.0, 6.0), Vector3(0.0, 1.0, 0.25), AMBER, 700.0, 50.0, 84.0, G.YARD)
	for e in [[660.0, -1010.0, 30.0], [716.0, -1010.0, 30.0], [845.0, -1200.0, 26.0]]:      # 환기구의 둥근 팬
		k.card(float(e[1]) + 2.0)
		k.put(Kit.S.TUBE, Vector3(float(e[0]), gy - 466.0 if float(e[0]) < 800.0 else gy - 480.0, float(e[1]) + 1.0), Vector3(float(e[2]) * 0.7, 2.0, float(e[2]) * 0.7), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": st.DEEP, "a": Vector4(3.0, 0.0, 0.0, 0.0)})
		k.uncard()
	# 막사
	_house(1460.0, 2900.0, -1500.0, -960.0, 600.0, {"tint": Parts.CONC * 0.54})
	_windows(1500.0, 2660.0, 40.0, 580.0, -960.0, 17, 5, 0.18, 0.5, 1)
	_box(1560.0, 1700.0, -1260.0, -1120.0, 600.0, 660.0, Color(0.10, 0.105, 0.105))

# 길 건너의 물류 창고와 짐 부리는 마당
func _works() -> void:
	k.zone = "site"
	# 활처럼 굽은 지붕의 창고 셋
	for i in 3:
		var x: float = -2900.0 + 1000.0 * float(i)
		var zf: float = -2560.0 - 110.0 * float((i * 2) % 3)
		_house(x, x + 860.0, -4150.0, zf, 210.0, {"tint": Parts.CONC * [0.60, 0.54, 0.64][i], "edge": 0.0})
		_vault(x, x + 860.0, -4150.0, zf, 210.0, 70.0)
		for j in [[2, 5, 8], [1, 4, 9], [3, 6, 7]][i]:
			_box(x + 390.0, x + 470.0, zf - 160.0 * float(j) - 90.0, zf - 160.0 * float(j), 270.0, 326.0, Color(0.135, 0.140, 0.136))
		k.card(zf + 3.0)
		for j in 3:      # 짐을 싣는 문. 하나만 열려 불빛이 샌다
			var dx: float = x + 150.0 + 250.0 * float(j)
			var open_: bool = (i + j) % 4 == 1
			k.block(Vector3(dx, gy - 150.0, zf), Vector3(dx + 130.0, gy, zf + 3.0), Kit.M.PANE if open_ else Kit.M.TIN, {"tint": AMBER, "b": Vector4(0.34, 0.0, 0.2, 4.0)} if open_ else {"tint": Color(0.11, 0.115, 0.115), "b": Vector4(40.0, 80.0, 0.5, 1.0)})
		k.uncard()
	# 짐칸과 쌓은 컨테이너
	for e in [[-2560.0, -2300.0, 1], [-2420.0, -2300.0, 1], [-1500.0, -2310.0, 1], [-300.0, -2290.0, 1]]:
		_box(float(e[0]), float(e[0]) + 84.0, float(e[1]) - 230.0, float(e[1]), 34.0, 122.0, Color(0.155, 0.155, 0.148))
		_box(float(e[0]) + 4.0, float(e[0]) + 80.0, float(e[1]) - 236.0, float(e[1]) - 8.0, 0.0, 34.0, st.DEEP)
	var d: RandomNumberGenerator = dice(140)
	for i in 4:
		for j in 3:
			var x: float = 640.0 + 330.0 * float(i)
			var z: float = -3420.0 - 260.0 * float(j)
			var high: int = [2, 3, 1, 2, 1, 2, 3, 0, 2, 1, 2, 3][i * 3 + j]
			if high > 0:
				_box(x, x + 300.0, z - 78.0, z, 0.0, 84.0 * float(high), [Color(0.118, 0.066, 0.046), Color(0.070, 0.092, 0.100), Color(0.120, 0.116, 0.104), Color(0.074, 0.086, 0.066)][d.randi() % 4])
	# 오른쪽의 정비동. 옥상에 물탱크가 있다
	_house(2250.0, 3500.0, -3900.0, -2650.0, 330.0, {"tint": Parts.CONC * 0.56})
	_windows(2300.0, 3460.0, 60.0, 310.0, -2650.0, 14, 2, 0.22, 0.42, 6)
	_box(2360.0, 2600.0, -3300.0, -3060.0, 330.0, 420.0, Color(0.110, 0.114, 0.112))
	k.card(-3000.0)
	k.put(Kit.S.CYL, Vector3(3160.0, gy - 440.0, -3120.0), Vector3(120.0, 80.0, 120.0), Kit.M.PAINT, {"tint": Color(0.150, 0.152, 0.146), "wear": 0.6})
	k.put(Kit.S.CONE, Vector3(3160.0, gy - 536.0, -3120.0), Vector3(124.0, 18.0, 124.0), Kit.M.PAINT, {"tint": Color(0.110, 0.112, 0.108), "a": Vector4(10.0, 124.0, 0.0, 0.0)})
	for x in [3076.0, 3150.0, 3240.0]:
		k.block(Vector3(float(x), gy - 364.0, -3010.0), Vector3(float(x) + 12.0, gy - 330.0, -3000.0), Kit.M.PAINT, {"tint": st.DEEP})
	k.uncard()
	# 변전소. 격자 문형 셋과 변압기
	for i in 3:
		var z: float = -5300.0 - 480.0 * float(i)
		var r: float = 0.9 / sc(z)
		k.card(z)
		for x in [3900.0, 4520.0, 5200.0]:
			k.bar(Kit.S.BOX, Vector3(float(x) - 34.0, gy, z), Vector3(float(x), gy - 330.0, z), r, r, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.6})
			k.bar(Kit.S.BOX, Vector3(float(x) + 34.0, gy, z), Vector3(float(x), gy - 330.0, z), r, r, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.6})
		k.put(Kit.S.TRUSS, Vector3(4550.0, gy - 330.0, z), Vector3(660.0, 20.0, 4.0), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.6, "a": Vector4(46.0, 5.0, 6.0, 0.0)})
		k.uncard()
		for x in [4100.0, 4760.0]:
			_box(float(x), float(x) + 190.0, z - 330.0, z - 190.0, 0.0, 130.0, Color(0.105, 0.112, 0.108))
	# 둥근 가스탱크 둘. 다리가 허리를 받친다. 외곽의 길에서 보이던 그 탱크다
	for e in [[-2500.0, -5500.0, 250.0], [-1830.0, -5640.0, 205.0]]:
		_ball(float(e[0]), float(e[1]), float(e[2]))
	_house(-1500.0, -1260.0, -5760.0, -5560.0, 130.0, {"tint": Parts.CONC * 0.6})

func _ball(x: float, z: float, r: float) -> void:
	var tint := Color(0.215, 0.215, 0.205)
	k.card(z + r * 0.7)
	k.put(Kit.S.BALL, Vector3(x, gy - r - 80.0, z), Vector3(r, r, r), Kit.M.PAINT, {"tint": tint, "wear": 0.35, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	k.put(Kit.S.TUBE, Vector3(x, gy - r - 80.0, z), Vector3(r + 8.0, 8.0, r + 8.0), Kit.M.PAINT, {"tint": tint * 0.5, "a": Vector4(12.0, 0.0, 0.0, 0.0)})
	for i in 6:
		var a: float = lerpf(-1.35, 1.35, float(i) / 5.0)
		k.bar(Kit.S.CYL, Vector3(x + sin(a) * r * 0.99, gy - r - 70.0, z + cos(a) * r * 0.99), Vector3(x + sin(a) * r * 1.02, gy, z + cos(a) * r * 1.02), 9.0, 9.0, Kit.M.PAINT, {"tint": tint * 0.55})
	k.put(Kit.S.CYL, Vector3(x, gy - 2.0 * r - 84.0, z), Vector3(r * 0.24, 10.0, r * 0.24), Kit.M.PAINT, {"tint": tint * 0.5})
	k.put(Kit.S.TUBE, Vector3(x, gy - 2.0 * r - 122.0, z), Vector3(r * 0.24, 3.0, r * 0.24), Kit.M.PAINT, {"tint": tint * 0.5, "a": Vector4(5.0, 0.0, 0.0, 0.0)})
	_spark(Vector3(x, gy - 2.0 * r - 136.0, z), 1.2, 1.0)
	k.uncard()

# 활처럼 굽은 지붕. 앞에서 뒤로 뻗은 반원통을 열 쪽의 판으로 잇는다. 쪽마다 높이가 다르므로 저마다 덩어리로 감싸 제 원근으로 열리게 한다
func _vault(x0: float, x1: float, z0: float, z1: float, h: float, rise: float) -> void:
	var n: int = 10
	var c: float = (x0 + x1) * 0.5
	var half: float = (x1 - x0) * 0.5 + 10.0
	for i in n:
		var a: float = PI * float(i) / float(n)
		var b: float = PI * float(i + 1) / float(n)
		var p0 := Vector2(c - cos(a) * half, gy - h - sin(a) * rise)
		var p1 := Vector2(c - cos(b) * half, gy - h - sin(b) * rise)
		var m: Vector2 = (p0 + p1) * 0.5
		var d: Vector2 = p1 - p0
		k.mass(Vector3(p0.x, m.y, z0), Vector3(p1.x, m.y + 16.0, z1 + 8.0), {"sides": "t", "tol": 12.0})
		k.put(Kit.S.BOX, Vector3(m.x, m.y + 5.0, (z0 + z1 + 8.0) * 0.5), Vector3(d.length() * 0.5 + 3.0, 5.0, (z1 + 8.0 - z0) * 0.5), Kit.M.TIN, {"rot": Vector3(0.0, 0.0, rad_to_deg(atan2(d.y, d.x))), "tint": Color(0.150, 0.154, 0.150), "b": Vector4(90.0, 240.0, 0.35, 1.0), "seed": 50 + i, "takes": true})
		k.close()
	k.card(z1)      # 활꼴의 앞벽
	for i in n:
		var a: float = PI * float(i) / float(n)
		var b: float = PI * float(i + 1) / float(n)
		k.block(Vector3(c - cos(a) * half, gy - h - minf(sin(a), sin(b)) * rise + 2.0, z1 - 8.0), Vector3(c - cos(b) * half, gy - h + 4.0, z1 - 1.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.5, "b": Vector4(0.0, 0.0, 0.9, 0.7)})
	k.uncard()

# 사일로와 그 둘레. 마당에서 가장 큰 것이고 이 시설의 얼굴이다
func _core() -> void:
	k.zone = "site"
	var at := Vector3(3240.0, 0.0, -8200.0)
	var r: float = 480.0
	var h: float = 1400.0
	var c: Color = Parts.CONC * 1.0
	k.card(at.z + 360.0)
	k.put(Kit.S.CYL, Vector3(at.x, gy - h * 0.5, at.z), Vector3(r, h * 0.5, r), Kit.M.CONCRETE, {"tint": c, "b": Vector4(420.0, 230.0, 0.9, 0.6), "takes": true})
	k.put(Kit.S.BALL, Vector3(at.x, gy - h, at.z), Vector3(r, 210.0, r), Kit.M.CONCRETE, {"tint": c * 0.96, "b": Vector4(0.0, 0.0, 0.9, 0.6)})
	k.put(Kit.S.CYL, Vector3(at.x, gy - h - 226.0, at.z), Vector3(70.0, 40.0, 70.0), Kit.M.PAINT, {"tint": st.DARK * 1.4})
	for v in [0.0, 0.26, 0.56, 0.86]:      # 점검 회랑과 난간
		var y: float = gy - h * (1.0 - float(v))
		k.put(Kit.S.CYL, Vector3(at.x, y, at.z), Vector3(r + 34.0, 9.0, r + 34.0), Kit.M.PAINT, {"tint": st.DARK * 1.2})
		k.put(Kit.S.TUBE, Vector3(at.x, y - 46.0, at.z), Vector3(r + 34.0, 4.0, r + 34.0), Kit.M.PAINT, {"tint": st.DARK * 1.2, "a": Vector4(8.0, 0.0, 0.0, 0.0)})
		for i in 13:
			var a: float = lerpf(-1.5, 1.5, float(i) / 12.0)
			k.bar(Kit.S.BOX, Vector3(at.x + sin(a) * (r + 32.0), y - 46.0, at.z + cos(a) * (r + 32.0)), Vector3(at.x + sin(a) * (r + 32.0), y, at.z + cos(a) * (r + 32.0)), 3.4, 3.4, Kit.M.PAINT, {"tint": st.DARK * 1.2})
	for e in [[0.50, 15.0], [0.60, 11.0], [-0.72, 9.0]]:      # 몸을 타고 오르는 관
		var a: float = float(e[0])
		k.put(Kit.S.CYL, Vector3(at.x + sin(a) * (r + 12.0), gy - h * 0.5, at.z + cos(a) * (r + 12.0)), Vector3(float(e[1]), h * 0.5, float(e[1])), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.7})
	for e in [[-0.9, 0.26], [0.2, 0.26], [0.95, 0.56], [-0.35, 0.56], [0.0, 0.0], [-0.6, 0.86], [0.75, 0.86]]:
		var a: float = float(e[0])
		_spark(Vector3(at.x + sin(a) * (r + 36.0), gy - h * (1.0 - float(e[1])) - 30.0, at.z + cos(a) * (r + 36.0)), 1.1, 0.9)
	k.uncard()
	k.letters("silo", Vector3(at.x - 36.0, gy - h * 0.29, at.z + r), 134.0, Kit.F.WALL, Color(0.030, 0.030, 0.030), 0.86)
	for e in [[-0.75, 2300.0], [0.85, 1300.0]]:      # 발치에서 올려 비추는 등
		var a: float = float(e[0])
		var from := Vector3(at.x + sin(a) * (r + 330.0), gy - 30.0, at.z + cos(a) * (r + 330.0))
		k.rect_light(from, Vector3(20.0, 0.0, 0.0), Vector3(0.0, 0.0, 20.0), Vector3(at.x, gy - h * 0.62, at.z) - from, AMBER, float(e[1]), 12.0, 52.0, G.YARD)
	# 곁의 건물들과, 거기서 사일로로 건너가는 통로
	_house(2050.0, 2560.0, -8750.0, -7950.0, 780.0, {"tint": Parts.CONC * 0.58})
	_windows(2080.0, 2540.0, 120.0, 740.0, -7950.0, 6, 5, 0.26, 0.55, 11)
	_house(3980.0, 4900.0, -8800.0, -7900.0, 520.0, {"tint": Parts.CONC * 0.60})
	_windows(4020.0, 4860.0, 60.0, 480.0, -7900.0, 12, 4, 0.20, 0.5, 12)
	_box(4200.0, 4460.0, -8400.0, -8160.0, 520.0, 610.0, Color(0.110, 0.114, 0.112))
	_house(2700.0, 3700.0, -7600.0, -7330.0, 190.0, {"tint": Parts.CONC * 0.64})
	_windows(2740.0, 3660.0, 40.0, 170.0, -7330.0, 13, 2, 0.34, 0.6, 13)
	k.card(-8060.0)
	for e in [[2560.0, 2800.0, 640.0], [3680.0, 3980.0, 440.0]]:
		var a: float = float(e[0])
		var b: float = float(e[1])
		k.block(Vector3(a, gy - float(e[2]) - 70.0, -8140.0), Vector3(b, gy - float(e[2]), -8060.0), Kit.M.PAINT, {"tint": Color(0.115, 0.120, 0.118), "wear": 0.6})
		k.block(Vector3(a, gy - float(e[2]) - 52.0, -8062.0), Vector3(b, gy - float(e[2]) - 24.0, -8058.0), Kit.M.PANE, {"tint": OFFICE, "b": Vector4(0.30, 0.0, 0.5, 1.0)})
	k.uncard()
	# 굴뚝 셋. 저마다 굵기와 높이가 다르다
	for e in [[4480.0, -9700.0, 74.0, 1900.0], [4760.0, -9760.0, 60.0, 1660.0], [5320.0, -9600.0, 84.0, 1480.0]]:
		var z: float = float(e[1])
		k.card(z)
		k.put(Kit.S.CONE, Vector3(float(e[0]), gy - float(e[3]) * 0.5, z), Vector3(float(e[2]), float(e[3]) * 0.5, float(e[2])), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.74, "a": Vector4(float(e[2]) * 0.72, float(e[2]), 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.9, 0.7)})
		k.put(Kit.S.CYL, Vector3(float(e[0]), gy - float(e[3]) + 14.0, z), Vector3(float(e[2]) * 0.72 + 14.0, 14.0, float(e[2]) * 0.72 + 14.0), Kit.M.PAINT, {"tint": st.DARK})
		k.uncard()
	_house(4200.0, 5900.0, -10300.0, -9900.0, 430.0, {"tint": Parts.CONC * 0.55})
	# 냉각 시설. 지붕에 둥근 팬이 두 줄로 앉아 있다
	_house(-2750.0, -350.0, -8300.0, -6300.0, 340.0, {"tint": Parts.CONC * 0.66, "edge": 10.0})
	for j in 3:
		for i in 5:
			if j == 1 and i == 3:      # 비어 있는 자리
				continue
			var x: float = -2480.0 + 460.0 * float(i)
			var z: float = -6460.0 - 620.0 * float(j)
			_box(x - 175.0, x + 175.0, z - 350.0, z, 340.0, 420.0, Color(0.135, 0.140, 0.138))
			k.card(z - 40.0)
			k.put(Kit.S.TUBE, Vector3(x, gy - 440.0, z - 175.0), Vector3(150.0, 26.0, 150.0), Kit.M.PAINT, {"tint": Color(0.170, 0.175, 0.170), "a": Vector4(9.0, 0.0, 0.0, 0.0)})
			k.put(Kit.S.CYL, Vector3(x, gy - 428.0, z - 175.0), Vector3(142.0, 3.0, 142.0), Kit.M.PLAIN, {"tint": Color(0.016, 0.017, 0.018)})
			for q in 3:
				k.put(Kit.S.BOX, Vector3(x, gy - 440.0, z - 175.0), Vector3(140.0, 3.0, 17.0), Kit.M.PAINT, {"rot": Vector3(0.0, 60.0 * float(q) + 17.0 * float(i + j), 0.0), "tint": Color(0.105, 0.110, 0.110)})
			k.uncard()
	_windows(-2700.0, -400.0, 40.0, 300.0, -6300.0, 22, 2, 0.16, 0.45, 14)
	k.card(-6270.0)      # 앞벽을 타고 가는 굵은 관 두 줄. 가스탱크의 집에서 나와 냉각 시설로 들어간다
	for y in [250.0, 300.0]:
		k.bar(Kit.S.CYL, Vector3(-1380.0, gy - float(y) + 190.0, -6270.0), Vector3(-380.0, gy - float(y) + 190.0, -6270.0), 16.0, 16.0, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.4})
	k.uncard()

# 뒤쪽. 격리 병동과 데이터 센터와 통신탑, 그리고 뒤쪽 외벽
func _rear() -> void:
	k.zone = "site"
	# 격리 병동. 몸통에서 세 갈래가 앞으로 나와 있다
	_house(-7000.0, -3700.0, -12700.0, -12000.0, 640.0, {"tint": Parts.CONC * 0.72})
	for i in 3:
		var x: float = -6800.0 + 1180.0 * float(i)
		_house(x, x + 520.0, -12000.0, -10400.0, 520.0, {"tint": Parts.CONC * 0.70})
		_windows(x + 30.0, x + 490.0, 60.0, 490.0, -10400.0, 5, 4, 0.34, 0.6, 20 + i)
	_windows(-6900.0, -3760.0, 100.0, 600.0, -12000.0, 30, 5, 0.20, 0.5, 24)
	# 데이터 센터. 창이 없는 납작한 덩이 위에 냉방기가 줄지어 있다
	_house(-2300.0, 500.0, -13300.0, -11000.0, 420.0, {"tint": Parts.CONC * 0.50})
	for j in 3:
		for i in 6:
			_box(-2100.0 + 440.0 * float(i), -1800.0 + 440.0 * float(i), -11500.0 - 640.0 * float(j), -11200.0 - 640.0 * float(j), 420.0, 510.0, Color(0.140, 0.144, 0.142))
	k.card(-10990.0)
	for x in [-2050.0, -1380.0, -600.0, 90.0]:
		_spark(Vector3(float(x), gy - 210.0, -10984.0), 1.0, 1.2)
	k.uncard()
	# 연구동과 창고
	_house(1500.0, 2700.0, -12600.0, -11600.0, 820.0, {"tint": Parts.CONC * 0.62})
	_windows(1540.0, 2660.0, 80.0, 780.0, -11600.0, 12, 7, 0.24, 0.55, 25)
	_house(3900.0, 5600.0, -13000.0, -11700.0, 380.0, {"tint": Parts.CONC * 0.56})
	_windows(3940.0, 5560.0, 60.0, 340.0, -11700.0, 16, 2, 0.22, 0.5, 26)
	_house(6400.0, 9200.0, -12600.0, -11000.0, 560.0, {"tint": Parts.CONC * 0.60})
	_windows(6440.0, 9160.0, 60.0, 520.0, -11000.0, 24, 4, 0.18, 0.5, 27)
	_house(6700.0, 8600.0, -8000.0, -6900.0, 300.0, {"tint": Parts.CONC * 0.58})
	_windows(6740.0, 8560.0, 60.0, 260.0, -6900.0, 16, 2, 0.24, 0.5, 28)
	_house(-9000.0, -7300.0, -7600.0, -6400.0, 260.0, {"tint": Parts.CONC * 0.58})
	_house(-6900.0, -4300.0, -7900.0, -6900.0, 230.0, {"tint": Parts.CONC * 0.62})
	_windows(-6860.0, -4340.0, 40.0, 200.0, -6900.0, 22, 1, 0.30, 0.5, 29)
	# 통신탑과 접시 안테나
	var z: float = -9600.0
	k.card(z)
	for sx in [-1.0, 1.0]:
		k.bar(Kit.S.BOX, Vector3(-4250.0 + 150.0 * float(sx), gy, z), Vector3(-4250.0 + 16.0 * float(sx), gy - 2000.0, z), 9.0, 9.0, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.7})
	for i in 8:
		var a: float = float(i) / 8.0
		var b: float = float(i + 1) / 8.0
		for sx in [-1.0, 1.0]:
			k.bar(Kit.S.BOX, Vector3(-4250.0 - lerpf(150.0, 16.0, a) * float(sx), gy - 2000.0 * a, z), Vector3(-4250.0 + lerpf(150.0, 16.0, b) * float(sx), gy - 2000.0 * b, z), 5.0, 5.0, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.6})
	for e in [[-4190.0, 1560.0, 62.0], [-4320.0, 1330.0, 78.0]]:
		k.put(Kit.S.CONE, Vector3(float(e[0]), gy - float(e[1]), z + 30.0), Vector3(float(e[2]), 14.0, float(e[2])), Kit.M.PAINT, {"rot": Vector3(78.0, 0.0, 20.0), "tint": Color(0.27, 0.27, 0.26), "a": Vector4(20.0, float(e[2]), 0.0, 0.0)})
	for y in [2010.0, 1400.0, 760.0]:
		_spark(Vector3(-4250.0, gy - float(y), z + 20.0), 1.2, 1.3)
	k.uncard()
	_house(-4700.0, -3800.0, -9900.0, -9650.0, 190.0, {"tint": Parts.CONC * 0.6})
	# 뒤쪽 외벽과 거기 선 낮은 망루들. 이 탑과 같은 것이 저쪽에도 있다
	k.card(FAR + 60.0)
	k.block(Vector3(-13000.0, gy - 230.0, FAR), Vector3(14200.0, gy, FAR + 60.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.8, "b": Vector4(170.0, 110.0, 0.9, 0.6)})
	for e in [[-5900.0, 0.5], [-1200.0, 0.0], [4100.0, 0.42], [8300.0, 0.5]]:
		var x: float = float(e[0])
		k.block(Vector3(x - 70.0, gy - 560.0, FAR - 60.0), Vector3(x + 70.0, gy, FAR + 70.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.62, "b": Vector4(0.0, 0.0, 0.9, 0.7)})
		k.block(Vector3(x - 150.0, gy - 690.0, FAR - 100.0), Vector3(x + 150.0, gy - 560.0, FAR + 110.0), Kit.M.PAINT, {"tint": st.DARK * 1.3})
		if float(e[1]) > 0.0:
			k.block(Vector3(x - 140.0, gy - 662.0, FAR + 60.0), Vector3(x + 140.0, gy - 604.0, FAR + 114.0), Kit.M.PANE, {"tint": AMBER, "b": Vector4(float(e[1]), 0.0, 0.3, 1.0)})
		k.block(Vector3(x - 176.0, gy - 712.0, FAR - 120.0), Vector3(x + 176.0, gy - 690.0, FAR + 130.0), Kit.M.PAINT, {"tint": st.DARK})
	var d: RandomNumberGenerator = dice(180)
	var wall_x: float = -9000.0
	while wall_x < 10400.0:      # 뒤쪽 외벽의 등
		if d.randf() < 0.8:
			_spark(Vector3(wall_x, gy - 170.0, FAR + 90.0), 1.0, d.randf_range(0.7, 1.6))
		wall_x += d.randf_range(420.0, 1300.0)
	k.uncard()
	# 마당의 가로등. 자리마다 사이와 밝기가 다르다. [x, z, 세기, 머리가 향한 쪽]
	for e in [
		[-1900.0, -1690.0, 700.0, 1], [-700.0, -1690.0, 420.0, 1], [560.0, -1690.0, 640.0, 1], [2400.0, -1690.0, 760.0, -1], [3700.0, -1690.0, 380.0, -1],
		[1180.0, -1540.0, 900.0, 1], [1990.0, -2300.0, 620.0, -1], [1800.0, -3300.0, 760.0, 1], [2520.0, -4300.0, 900.0, -1], [2320.0, -5500.0, 700.0, 1], [3130.0, -6300.0, 860.0, -1], [2760.0, -7100.0, 1100.0, 1],
		[-3560.0, -2500.0, 600.0, 1], [-3040.0, -4300.0, 800.0, -1], [-3560.0, -5900.0, 520.0, 1], [-3040.0, -7700.0, 760.0, -1], [-3560.0, -9900.0, 620.0, 1], [-3040.0, -11800.0, 700.0, -1], [-3560.0, -13600.0, 600.0, 1],
		[-5200.0, -4400.0, 520.0, 1], [-1300.0, -4400.0, 640.0, 1], [100.0, -4400.0, 380.0, 1], [900.0, -4400.0, 560.0, 1], [3500.0, -4400.0, 640.0, -1], [5600.0, -4400.0, 420.0, -1],
		[-8600.0, -8780.0, 600.0, 1], [-6100.0, -8780.0, 700.0, 1], [-1700.0, -8780.0, 640.0, 1], [500.0, -8780.0, 520.0, 1], [1500.0, -8780.0, 900.0, 1], [5700.0, -8780.0, 700.0, -1], [7600.0, -8780.0, 520.0, -1],
		[-4900.0, -10300.0, 560.0, 1], [1000.0, -11400.0, 640.0, 1], [3300.0, -11200.0, 620.0, 1], [6000.0, -11300.0, 560.0, 1], [4400.0, -6900.0, 620.0, 1], [600.0, -6600.0, 420.0, 1],
	]:
		_lamp(float(e[0]), float(e[1]), 270.0, float(e[2]) * 1.5, float(e[3]))
	# 뒤쪽 외벽 너머의 검은 숲과, 도시로 가는 큰길
	k.card(-17000.0)
	var tx: float = wx(-60.0, -17000.0)
	while tx < wx(1340.0, -17000.0):
		var w: float = d.randf_range(160.0, 520.0)
		k.put(Kit.S.BUSH, Vector3(tx, gy - 60.0, -17000.0), Vector3(w, d.randf_range(110.0, 330.0), 200.0), Kit.M.LEAF, {"tint": Color(0.030, 0.038, 0.030), "a": Vector4(60.0, 40.0, 0.2, 50.0)})
		tx += w * d.randf_range(0.7, 1.5)
	k.uncard()

# ── 외벽과 철망 ─────────────────────────────────────────────

# 외벽의 등. [x, 세기]. 0 은 꺼진 등이다. 외곽 방의 외벽에 달린 것과 같은 등이고 간격과 밝기가 고르지 않다
const WALL_LAMPS: Array = [[-190.0, 0.0], [232.0, 1000.0], [1052.0, 2600.0], [1262.0, 0.0], [1500.0, 150.0]]
const RIBS: Array = [-262.0, -44.0, 122.0, 372.0, 530.0, 782.0, 934.0, 1172.0, 1372.0, 1546.0]

func _wall() -> void:
	k.zone = "wall"
	k.mass(Vector3(-900.0, gy - HIGH - 8.0, WALL - 22.0), Vector3(2200.0, gy, WALL + 4.0), {"sides": "t"})
	k.block(Vector3(-900.0, gy - HIGH, WALL - 14.0), Vector3(2200.0, gy, WALL), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.92, "b": Vector4(170.0, 110.0, 0.9, 0.6), "seed": 37, "wear": 0.4, "r": 0.4, "takes": true})
	k.block(Vector3(-900.0, gy - HIGH - 8.0, WALL - 22.0), Vector3(2200.0, gy - HIGH, WALL + 4.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.7, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.7, "r": 0.8})
	for x in RIBS:
		k.block(Vector3(float(x) - 9.0, gy - HIGH, WALL - 2.0), Vector3(float(x) + 9.0, gy, WALL + 4.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.74, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.5, "r": 1.0, "takes": true})
	k.close()
	var grime := Color(0.050, 0.045, 0.038)
	for e in [[-90.0, 70.0, 110.0], [190.0, 46.0, 96.0], [306.0, 38.0, 150.0], [846.0, 50.0, 120.0], [1010.0, 60.0, 84.0], [1118.0, 34.0, 150.0], [1270.0, 80.0, 100.0], [1452.0, 60.0, 130.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), gy - HIGH + float(e[2]) * 0.5, WALL), Vector2(float(e[1]), float(e[2]) * 0.5), Kit.F.WALL, grime, 0.62, Vector4(4.6, 0.0, 0.0, 0.0))
	k.mark(Kit.K.DAMP, Vector3(1060.0, gy - 26.0, WALL), Vector2(520.0, 30.0), Kit.F.WALL, grime, 0.5)
	k.mark(Kit.K.PATCH, Vector3(1200.0, gy - 96.0, WALL), Vector2(20.0, 28.0), Kit.F.WALL, Color(0.236, 0.232, 0.220), 0.6)
	k.mark(Kit.K.CRACK, Vector3(880.0, gy - 120.0, WALL), Vector2(44.0, 60.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 62.0)
	k.letters("num", Vector3(1122.0, gy - 90.0, WALL), 56.0, Kit.F.WALL, Color(0.40, 0.395, 0.37), 0.66)
	_barbs(-330.0, 1610.0, gy - HIGH - 8.0, WALL - 9.0)
	for e in WALL_LAMPS:
		_wall_lamp(float(e[0]), float(e[1]))
	st.fence(-200.0, 1500.0, gy, FENCE, {"posts": [-200.0, -40.0, 130.0, 262.0, 420.0, 610.0, 742.0, 930.0, 1060.0, 1236.0, 1380.0, 1500.0], "lean": 8})

# 외벽 위의 둥근 가시철선. 앞에서 곧바로 보이므로 비스듬히 기운 고리를 하나씩 겹쳐 놓는다. 탑에 가린 데는 비운다
func _barbs(x0: float, x1: float, top: float, z: float) -> void:
	var wire: Dictionary = {"tint": Color(0.10, 0.105, 0.105), "b": Vector4(0.3, 0.0, 0.0, 0.0)}
	var d: RandomNumberGenerator = dice(61)
	k.card(z)
	var x: float = x0
	while x < x1:
		if absf(x - 640.0) > 108.0:
			var lean: float = d.randf_range(20.0, 44.0) * (1.0 if d.randf() > 0.24 else -1.0)
			var r: float = d.randf_range(10.0, 12.6)
			k.put(Kit.S.TUBE, Vector3(x, top + 2.0 - r, z), Vector3(r, 0.95, r), Kit.M.GALV, wire.merged({"quat": Quaternion(Vector3.UP, deg_to_rad(lean)) * Quaternion(Vector3.FORWARD, PI * 0.5 + d.randf_range(-0.10, 0.10)), "a": Vector4(1.9, 0.0, 0.0, 0.0)}))
		x += d.randf_range(7.0, 13.0)
	k.bar(Kit.S.CYL, Vector3(x0, top - 10.0, z), Vector3(x1, top - 10.0, z), 0.8, 0.8, Kit.M.GALV, wire)
	for e in [-236.0, -96.0, 88.0, 214.0, 402.0, 884.0, 1004.0, 1196.0, 1318.0, 1500.0]:
		k.bar(Kit.S.CYL, Vector3(float(e), top - 24.0, z), Vector3(float(e), top + 2.0, z), 1.4, 1.4, Kit.M.PAINT, {"tint": st.DEEP})
	k.uncard()

# 외벽의 등 하나. 갓이 앞을 가려 빛이 벽과 땅으로만 떨어진다
func _wall_lamp(x: float, power: float) -> void:
	var at := Vector3(x, gy - 172.0, WALL + 9.0)
	k.card(at.z)
	k.block(at + Vector3(-9.0, -7.0, -10.0), at + Vector3(9.0, -2.0, 6.0), Kit.M.PAINT, {"tint": st.DARK, "wear": 0.4, "r": 1.0})
	p.conduit(Vector3(x, gy - HIGH, WALL + 2.0), at + Vector3(0.0, -7.0, -7.0), 1.3)
	st.lens(at + Vector3(0.0, -1.2, 0.0), Vector3(8.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.0), Vector3(0.0, 1.0, 0.24), power, {"group": G.WALL, "inner": 40.0, "outer": 84.0, "shine": 7.0 if power > 900.0 else 3.0})
	if power > 0.0:      # 유리의 앞 테두리. 멀리서도 등이 점으로 보인다
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.block(at + Vector3(-8.0, -2.2, 5.0), at + Vector3(8.0, 1.6, 6.4), Kit.M.LAMP, {"tint": st.GLASS, "b": Vector4(7.0 if power > 900.0 else 2.6, 0.0, 0.0, 0.0)})
		k.kind = keep
	k.uncard()

# ── 탑의 마당 ────────────────────────────────────────────────

func _ground() -> void:
	# 다져진 흙에 자갈이 드문드문하다. 자갈을 빽빽이 깔면 돌로 포장한 길처럼 보인다
	floor_ = st.road(-460.0, 1740.0, gy, YARD, EDGE, {"mat": Kit.M.GRAVEL, "tint": Color(0.092, 0.080, 0.064), "b": Vector4(0.28, 4.4, 0.35, 0.0), "deep": 22.0, "seed": 21})
	var mud := Color(0.034, 0.029, 0.023)
	for e in [[64.0, -262.0, 88.0], [92.0, -168.0, 88.0], [1210.0, -470.0, 90.0], [1190.0, -424.0, 90.0]]:      # 화물차가 드나든 자국
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), gy, float(e[1])), Vector2(14.0, 330.0), Kit.F.TOP, mud, 0.8, Vector4.ZERO, float(e[2]))
	for e in [[270.0, -196.0, 26.0, 12.0], [934.0, -150.0, 30.0, 14.0], [1010.0, -60.0, 20.0, 9.0]]:
		k.mark(Kit.K.OIL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.018, 0.018, 0.019), 0.8)
	for e in [[560.0, -44.0, 66.0, 17.0], [990.0, -236.0, 84.0, 30.0], [1240.0, -120.0, 70.0, 24.0], [318.0, -60.0, 52.0, 14.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.020, 0.022, 0.024), 0.95)
	_ditch()
	k.zone = "near"

# 마당 앞의 도랑. 외곽 방의 길 아래에 있던 그 옹벽이 여기까지 이어진다
func _ditch() -> void:
	k.zone = "low"
	var d: RandomNumberGenerator = dice(9)
	k.card(4.0)
	k.block(Vector3(-160.0, gy + 9.0, -40.0), Vector3(1440.0, gy + 260.0, 4.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.80, "b": Vector4(196.0, 300.0, 1.0, 0.9), "seed": 44, "takes": true})
	var x: float = -160.0      # 갓돌
	while x < 1439.0:
		var to: float = minf(x + d.randf_range(84.0, 150.0), 1440.0)
		k.block(Vector3(x + 0.6, gy + 22.0, 2.0), Vector3(to - 0.6, gy + 31.0 + d.randf_range(-0.6, 0.6), 10.4), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * d.randf_range(0.70, 0.95), "r": 1.6, "wear": 0.8, "b": Vector4(0.0, 0.0, 1.0, 0.8), "takes": true})
		x = to
	for e in [96.0, 380.0, 604.0, 916.0, 1148.0]:
		k.block(Vector3(float(e) - 10.0, gy + 31.0, 0.0), Vector3(float(e) + 10.0, gy + 260.0, 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.74, "b": Vector4(0.0, 0.0, 1.0, 0.8), "r": 1.2, "wear": 0.7, "takes": true})
	for e in [[-20.0, 66.0, 34.0], [208.0, 61.0, 46.0], [488.0, 68.0, 30.0], [742.0, 63.0, 50.0], [1026.0, 66.0, 28.0], [1236.0, 62.0, 44.0]]:      # 옹벽의 물구멍
		st.disc(Vector3(float(e[0]), gy + float(e[1]), 4.2), 2.6, 0.6, Kit.M.PLAIN, st.HOLE)
		k.mark(Kit.K.RUN, Vector3(float(e[0]), gy + float(e[1]) + float(e[2]) * 0.5, 4.0), Vector2(6.0, float(e[2]) * 0.5), Kit.F.WALL, Color(0.052, 0.050, 0.040), 0.8, Vector4(2.4, 0.0, 0.0, 0.0))
	k.uncard()
	wt.pipe_mouth(296.0, gy + 78.0, 4.0, 17.0, {"out": 12.0, "grille": true})
	wt.rungs(1088.0, gy + 34.0, gy + 200.0, 4.0, 8.0)
	k.mark(Kit.K.DAMP, Vector3(640.0, gy + 60.0, 4.0), Vector2(860.0, 34.0), Kit.F.WALL, Color(0.050, 0.045, 0.038), 0.5)
	k.rect_light(Vector3(640.0, gy - 40.0, 520.0), Vector3(700.0, 0.0, 0.0), Vector3(0.0, 60.0, 30.0), Vector3(0.0, 0.40, -0.92), Color(0.94, 0.97, 1.0), 0.40, 70.0, 89.0, G.LOW)

# 밑동의 마당에 놓인 것들. 순찰차와, 탑에 전기를 대는 발전기
func _apron() -> void:
	st.truck(196.0, gy, -214.0, 1.0, {"rust": 0.4})
	var plug: Vector3 = st.generator(934.0, gy, -168.0)
	st.generator(976.0, gy, -186.0)
	k.card(-88.0)
	st.rod(plug, Vector3(plug.x - 6.0, gy - 1.6, plug.z + 14.0), 1.5, Parts.BLACK, Kit.M.RUBBER)
	st._ground_cable(Vector3(plug.x - 6.0, gy - 1.6, plug.z + 14.0), Vector3(776.0, gy - 1.6, -86.0), 1.5)
	k.uncard()
	k.card(-84.0)
	p.cabinet(Vector3(760.0, gy - 86.0, -92.0), Vector3(792.0, gy - 34.0, -80.0), st.DARK * 1.4)
	p.conduit(Vector3(776.0, gy - 34.0, -88.0), Vector3(776.0, gy - 2.0, -88.0), 2.0)
	p.conduit(Vector3(770.0, gy - 86.0, -88.0), Vector3(770.0, 2152.0, -88.0), 1.8)
	p.conduit(Vector3(782.0, gy - 86.0, -88.0), Vector3(782.0, 2152.0, -88.0), 1.4)
	k.uncard()

# ── 탑 ──────────────────────────────────────────────────────

# 옛 콘크리트의 재질값. 거푸집 자국이 170 x 110 이다. 외곽 방의 외벽과 같다
func conc(tint: float = 0.9, more: Dictionary = {}) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(170.0, 110.0, 0.9, 0.6), "wear": 0.6, "r": 1.0, "takes": true}.merged(more, true)

func steel(tint: float = 1.0, more: Dictionary = {}) -> Dictionary:
	return {"tint": Color(0.112, 0.126, 0.128) * tint, "wear": 0.5, "r": 0.4, "b": Vector4(0.9, 0.0, 0.0, 0.0)}.merged(more, true)

# 앞의 두 모서리를 45도로 깎은 판이나 벽. 덩어리의 cut 과 모양이 같다
func _bevel(lo: Vector3, hi: Vector3, cut: float, mat: int, o: Dictionary, sides: String) -> void:
	k.mass(lo, hi, {"cut": cut, "sides": sides})
	k.block(Vector3(lo.x + cut, lo.y, lo.z), hi - Vector3(cut, 0.0, 0.0), mat, o)
	k.block(lo, hi - Vector3(0.0, 0.0, cut), mat, o)
	var half: float = cut / sqrt(2.0)
	for x in [lo.x + cut, hi.x - cut]:
		k.put(Kit.S.BOX, Vector3(float(x), (lo.y + hi.y) * 0.5, hi.z - cut), Vector3(half, (hi.y - lo.y) * 0.5, half), mat, o.merged({"rot": Vector3(0.0, 45.0, 0.0)}, true))
	k.close()

# 밑동의 집. 앞이 트여 있어 계단이 들여다보인다
func _foot() -> void:
	st.wall_with(470.0, 810.0, 2150.0, gy, -92.0, Kit.M.CONCRETE, conc(), [Rect2(572.0, 2250.0, 136.0, 130.0)], 22.0)
	k.solid(Vector3(460.0, 2140.0, -258.0), Vector3(820.0, 2152.0, -84.0), Kit.M.CONCRETE, conc(0.62), {"sides": "lrtb"})
	k.solid(Vector3(548.0, 2152.0, -246.0), Vector3(562.0, gy, -114.0), Kit.M.CONCRETE, conc(0.8), {"sides": "r"})
	k.solid(Vector3(718.0, 2152.0, -246.0), Vector3(732.0, gy, -114.0), Kit.M.CONCRETE, conc(0.8), {"sides": "l"})
	k.solid(Vector3(562.0, gy - 0.8, -246.0), Vector3(718.0, gy + 5.0, -93.0), Kit.M.CONCRETE, conc(0.62), {"sides": "t"})
	k.card(-246.0)
	k.block(Vector3(548.0, 1323.0, -256.0), Vector3(732.0, gy, -246.0), Kit.M.CONCRETE, conc(0.86, {"seed": 41}))
	k.uncard()
	# 트인 데를 두른 강철 테. 위의 보는 볼트로 물려 있다
	k.card(-90.0)
	p.beam(Vector3(560.0, 2246.0, -92.0), Vector3(720.0, 2246.0, -92.0), 6.0, 5.0, st.DARK * 1.3, 0.6)
	for x in [570.0, 710.0]:
		k.block(Vector3(float(x) - 3.0, 2250.0, -96.0), Vector3(float(x) + 3.0, gy, -88.0), Kit.M.PAINT, steel(0.7, {"wear": 0.7}))
	k.uncard()
	var dirt := Color(0.050, 0.044, 0.036)
	k.mark(Kit.K.SPLASH, Vector3(520.0, gy - 14.0, -92.0), Vector2(56.0, 14.0), Kit.F.WALL, dirt, 0.6)
	k.mark(Kit.K.SPLASH, Vector3(764.0, gy - 14.0, -92.0), Vector2(56.0, 14.0), Kit.F.WALL, dirt, 0.6)
	k.mark(Kit.K.RUN, Vector3(506.0, 2196.0, -92.0), Vector2(30.0, 44.0), Kit.F.WALL, Color(0.060, 0.044, 0.030), 0.6, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(520.0, 2306.0, -92.0), Vector2(40.0, 34.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 34.0)

# 계단이 든 옛 콘크리트 기둥. 앞에 세로로 긴 계단창이 있고 유리는 거의 다 빠졌다
func _shaft() -> void:
	st.wall_with(552.0, 728.0, 1343.0, 2140.0, -100.0, Kit.M.CONCRETE, conc(0.92, {"seed": 38}), [Rect2(604.0, 1392.0, 72.0, 716.0)], 22.0)
	k.solid(Vector3(552.0, 1343.0, -246.0), Vector3(564.0, 2140.0, -122.0), Kit.M.CONCRETE, conc(0.8), {"sides": "r"})
	k.solid(Vector3(716.0, 1343.0, -246.0), Vector3(728.0, 2140.0, -122.0), Kit.M.CONCRETE, conc(0.8), {"sides": "l"})
	st.switchback(640.0, 1323.0, gy, -180.0, {"half": 42.0, "rise": 96.0, "lane": 22.0, "lit": [1, 4, 5, 8], "power": 330.0, "group": G.STAIR})
	# 창틀. 층마다 가로대가 있고 몇 칸은 널로 막았다
	k.card(-106.0)
	for x in [606.0, 628.0, 652.0, 674.0]:
		k.block(Vector3(float(x) - 1.4, 1392.0, -112.0), Vector3(float(x) + 1.4, 2108.0, -106.0), Kit.M.PAINT, steel(0.6))
	var y: float = 1392.0
	while y < 2110.0:
		k.block(Vector3(604.0, y - 1.4, -112.0), Vector3(676.0, y + 1.4, -106.0), Kit.M.PAINT, steel(0.6))
		y += 35.8
	var wood: Dictionary = {"b": Vector4(0.6, 0.0, 0.0, 0.0), "wear": 0.6, "r": 0.4}
	for e in [[603.0, 677.0, 1468.0, 1489.0, -1.6], [603.0, 654.0, 1492.0, 1512.0, 1.2], [626.0, 677.0, 1716.0, 1740.0, 2.2], [603.0, 677.0, 1861.0, 1880.0, 0.8], [603.0, 677.0, 1883.0, 1904.0, -1.4], [603.0, 631.0, 1906.0, 1926.0, 0.0], [648.0, 677.0, 2044.0, 2066.0, -2.0]]:      # 널로 막은 칸
		k.put(Kit.S.BOX, Vector3((float(e[0]) + float(e[1])) * 0.5, (float(e[2]) + float(e[3])) * 0.5, -104.0), Vector3((float(e[1]) - float(e[0])) * 0.5, (float(e[3]) - float(e[2])) * 0.5, 1.4), Kit.M.BOARD, wood.merged({"rot": Vector3(0.0, 0.0, float(e[4])), "tint": Color(0.150, 0.124, 0.094), "seed": int(float(e[2])) & 255}))
	for e in [[0, 1], [2, 4], [1, 7], [0, 10], [2, 13], [1, 17], [0, 17], [2, 19]]:      # 남아 있는 유리. 먼지가 앉아 속이 비치지 않는다
		var px: float = [617.0, 640.0, 663.0][int(e[0])]
		var py: float = 1392.0 + 35.8 * (float(e[1]) + 0.5)
		k.block(Vector3(px - 10.0, py - 16.4, -110.0), Vector3(px + 10.0, py + 16.4, -108.6), Kit.M.PANE, {"tint": AMBER, "b": Vector4(0.0, 0.3, 0.9, 1.0), "seed": int(py) & 255, "r": 0.1})
	k.uncard()
	# 밑동에서 관제실까지 올라가는 전선관 두 줄
	k.card(-97.0)
	p.conduit(Vector3(702.0, 2140.0, -97.0), Vector3(702.0, 1343.0, -97.0), 2.0)
	p.conduit(Vector3(710.0, 2140.0, -97.0), Vector3(710.0, 1343.0, -97.0), 1.5)
	k.uncard()
	var grime := Color(0.052, 0.045, 0.036)
	for e in [[566.0, 1400.0, 14.0, 70.0], [590.0, 1560.0, 12.0, 90.0], [716.0, 1660.0, 12.0, 80.0], [572.0, 1800.0, 16.0, 60.0], [690.0, 1420.0, 12.0, 56.0], [584.0, 1990.0, 14.0, 80.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + float(e[3]), -100.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, grime, 0.7, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(580.0, 1712.0, -100.0), Vector2(26.0, 60.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 74.0)
	k.mark(Kit.K.CRACK, Vector3(698.0, 1986.0, -100.0), Vector2(26.0, 40.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 58.0)
	k.mark(Kit.K.PATCH, Vector3(578.0, 1620.0, -100.0), Vector2(18.0, 24.0), Kit.F.WALL, Color(0.236, 0.232, 0.220), 0.6)

# 옛 관제실의 둘레(x, z)
const RING_OLD: Array = [Vector2(518.0, -250.0), Vector2(518.0, -136.0), Vector2(562.0, -92.0), Vector2(722.0, -92.0), Vector2(766.0, -136.0), Vector2(766.0, -250.0)]

# 가운데 높이에 버려진 옛 관제실. 유리가 빠져 텅 빈 속이 들여다보인다. 새 계단통이 지붕에서 위로 이어진다
func _old_cabin() -> void:
	_bevel(Vector3(500.0, 1323.0, -262.0), Vector3(784.0, 1343.0, -74.0), 52.0, Kit.M.CONCRETE, conc(0.62), "lrtb")
	_bevel(Vector3(518.0, 1278.0, -250.0), Vector3(766.0, 1323.0, -92.0), 44.0, Kit.M.CONCRETE, conc(0.86), "lrt")
	_bevel(Vector3(492.0, 1180.0, -270.0), Vector3(792.0, 1196.0, -64.0), 56.0, Kit.M.CONCRETE, conc(0.58), "lrtb")
	_bevel(Vector3(518.0, 1194.0, -250.0), Vector3(766.0, 1206.0, -92.0), 44.0, Kit.M.CONCRETE, conc(0.7), "lrb")
	k.card(-240.0)      # 뒷벽. 창으로 드는 빛이 여기까지 닿는다
	k.block(Vector3(518.0, 1200.0, -250.0), Vector3(766.0, 1323.0, -240.0), Kit.M.CONCRETE, conc(0.70, {"seed": 43}))
	k.uncard()
	for i in 5:
		var e: Array = _side(i, 1200.0, 1282.0, 0.0, RING_OLD)
		var c: Vector3 = e[0]
		var way: Vector3 = e[1]
		var half: float = e[2]
		var turn := Vector3(0.0, float(e[3]), 0.0)
		for s_ in [-1.0, 1.0]:      # 귀마다 선 콘크리트 기둥
			k.put(Kit.S.BOX, c + way * (half - 3.5) * float(s_) + Vector3.UP * 1242.0, Vector3(4.0, 38.0, 4.0), Kit.M.CONCRETE, conc(0.8, {"rot": turn}))
		var n: int = maxi(1, int(round(half * 2.0 / 40.0)))
		for j in range(1, n):      # 남은 창살. 하나는 휘었고 하나는 없다
			if i == 2 and j == 2:
				continue
			k.put(Kit.S.BOX, c + way * half * (2.0 * float(j) / float(n) - 1.0) + Vector3.UP * 1242.0, Vector3(1.2, 38.0, 1.6), Kit.M.RUST, {"rot": turn + Vector3(0.0, 0.0, 5.0 if i == 2 and j == 3 else 0.0), "tint": Color(0.120, 0.082, 0.058)})
		_shut(i)
	k.card(-90.0)      # 창틀에 남은 유리 조각
	for e in [[566.0, 1206.0, 598.0, 1226.0, 1], [682.0, 1206.0, 720.0, 1278.0, 2]]:
		k.block(Vector3(float(e[0]), float(e[1]), -93.0), Vector3(float(e[2]), float(e[3]), -91.6), Kit.M.PANE, {"tint": AMBER, "b": Vector4(0.0, 0.5, 0.9, 1.0), "seed": 60 + int(e[4]), "r": 0.1})
	k.uncard()
	k.letters("num", Vector3(604.0, 1300.0, -92.0), 27.0, Kit.F.WALL, Color(0.42, 0.41, 0.38), 0.60)
	var rust := Color(0.095, 0.056, 0.032)
	for e in [[570.0, 16.0], [662.0, 14.0], [706.0, 22.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), 1300.0, -92.0), Vector2(float(e[1]), 22.0), Kit.F.WALL, rust, 0.66, Vector4(3.4, 0.0, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(690.0, 1302.0, -92.0), Vector2(30.0, 18.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 20.0)

# 옛 기둥 위에 이어 올린 계단통. 골함석을 두른 좁은 탑이다
func _clad() -> void:
	var tin: Dictionary = {"tint": Color(0.150, 0.166, 0.160), "a": Vector4(9.0, 1.5, 0.0, 0.0), "b": Vector4(44.0, 178.0, 0.45, 1.0), "r": 0.2, "takes": true}
	k.mass(Vector3(576.0, 331.0, -232.0), Vector3(704.0, 1182.0, -132.0), {"sides": "", "tol": 8.0})
	k.block(Vector3(578.0, 331.0, -230.0), Vector3(702.0, 1182.0, -136.0), Kit.M.PAINT, steel(0.5))
	k.put(Kit.S.WAVE, Vector3(640.0, 756.0, -134.0), Vector3(64.0, 426.0, 2.0), Kit.M.TIN, tin)
	k.close()
	k.card(-129.0)
	for y in [340.0, 548.0, 774.0, 962.0, 1174.0]:      # 함석을 뼈대에 누른 띠쇠
		p.bolted(Vector3(640.0, float(y), -129.0), Vector2(66.0, 4.0), 2.4, st.DARK * 1.3, Vector2(18.0, 8.0))
	for x in [577.0, 703.0]:      # 모서리를 덮은 앵글
		k.block(Vector3(float(x) - 3.0, 331.0, -133.0), Vector3(float(x) + 3.0, 1182.0, -129.4), Kit.M.PAINT, steel(0.7))
	# 계단참마다 난 작은 창. [x, y, 높이의 반, 켜진 세기]
	for e in [[618.0, 1056.0, 22.0, 0.52], [662.0, 947.0, 17.0, 0.0], [618.0, 838.0, 22.0, 0.0], [662.0, 727.0, 17.0, 0.44], [618.0, 617.0, 22.0, 0.0], [662.0, 488.0, 21.0, 0.56], [618.0, 377.0, 15.0, 0.0]]:
		var at := Vector2(float(e[0]), float(e[1]))
		var h: float = float(e[2])
		k.block(Vector3(at.x - 15.0, at.y - h - 3.0, -133.0), Vector3(at.x + 15.0, at.y + h + 3.0, -129.0), Kit.M.PAINT, steel(0.55, {"wear": 0.7}))
		k.block(Vector3(at.x - 12.0, at.y - h, -130.0), Vector3(at.x + 12.0, at.y + h, -128.6), Kit.M.PANE, {"tint": OFFICE, "b": Vector4(float(e[3]), 0.0 if float(e[3]) > 0.0 else 0.3, 0.8, 1.0), "seed": int(at.y) & 255, "r": 0.1})
		k.block(Vector3(at.x - 0.8, at.y - h, -129.0), Vector3(at.x + 0.8, at.y + h, -127.6), Kit.M.PAINT, steel(0.4))
		k.block(Vector3(at.x - 17.0, at.y - h - 6.0, -131.0), Vector3(at.x + 17.0, at.y - h - 3.0, -120.0), Kit.M.PAINT, steel(0.6))      # 비를 막는 차양
	p.conduit(Vector3(688.0, 1180.0, -129.0), Vector3(688.0, 331.0, -129.0), 2.0)
	p.conduit(Vector3(695.0, 1180.0, -129.0), Vector3(695.0, 331.0, -129.0), 1.5)
	k.uncard()
	var rust := Color(0.110, 0.062, 0.034)
	for e in [[600.0, 554.0, 22.0, 60.0], [672.0, 780.0, 26.0, 74.0], [596.0, 968.0, 18.0, 80.0], [650.0, 346.0, 30.0, 40.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + float(e[3]), -132.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, rust, 0.7, Vector4(4.4, 0.0, 0.0, 0.0))

# 강철 골조. 굵은 다리 넷과 뒷면의 엇갈린 가새. 앞면의 가로대는 발판마다 landing 이 단다
func _frame() -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var z: float = float(T["z"]) + float(T["deep"]) * float(sz)
			var tint: Color = st.DARK * (1.5 if float(sz) > 0.0 else 0.9)
			k.card(z + 5.0 if float(sz) > 0.0 else z)
			p.beam(_leg(330.0, float(sx), z), _leg(gy, float(sx), z), 11.0, 11.0, tint, 0.5, 0.0, 2.4, 2.6)
			if float(sz) > 0.0:      # 다리의 이음매. 덧판을 대고 볼트로 죄었다
				for y in [598.0, 1012.0, 1462.0, 1716.0, 2050.0]:
					p.bolted(_leg(float(y), float(sx), z + 13.4), Vector2(12.0, 24.0), 2.6, tint * 1.1, Vector2(8.0, 9.0))
			k.uncard()
			var foot: Vector3 = _leg(gy, float(sx), z)
			k.solid(foot + Vector3(-30.0, -16.0, -30.0), foot + Vector3(30.0, 4.0, 30.0), Kit.M.CONCRETE, conc(0.6), {"sides": "lrt"})
			p.plate(foot + Vector3(-19.0, -19.0, -19.0), foot + Vector3(19.0, -16.0, 19.0), tint * 0.8, 0.6)
	var back: float = float(T["z"]) - float(T["deep"])
	k.card(back)
	for e in [[331.0, 610.0], [610.0, 890.0], [890.0, 1180.0]]:
		for sx in [-1.0, 1.0]:
			p.beam(_leg(float(e[0]), float(sx), back), _leg(float(e[1]), -float(sx), back), 4.4, 4.4, st.DARK * 0.8, 0.5)
			p.bolted(_leg(float(e[1]) - 6.0, float(sx), back + 12.6) - Vector3(12.0 * float(sx), 0.0, 0.0), Vector2(15.0, 13.0), 1.8, st.DARK * 0.9, Vector2(8.0, 8.0))
		p.beam(_leg(float(e[1]), -1.0, back), _leg(float(e[1]), 1.0, back), 5.0, 5.0, st.DARK * 0.8, 0.5)
	k.uncard()
	# 앞뒤의 다리를 잇는 가로대와, 아래쪽에서 골조를 옛 기둥에 묶는 가로대
	var was: int = k._p.size()
	for y in [452.0, 610.0, 760.0, 890.0, 1035.0, 1180.0, 1392.0, 1624.0, 1850.0, 2072.0]:
		for sx in [-1.0, 1.0]:
			st.bar(_leg(float(y), float(sx), -88.0), _leg(float(y), float(sx), back), 4.0, 4.0, st.DARK)
	st.settle(was)
	for y in [1624.0, 1850.0, 2072.0]:
		for sx in [-1.0, 1.0]:
			k.card(back + 60.0)
			p.beam(_leg(float(y), float(sx), back + 60.0), Vector3(640.0 + 88.0 * float(sx), float(y), back + 60.0), 5.0, 5.0, st.DARK * 0.9, 0.5)
			k.uncard()

# 골조의 다리가 높이 y 에서 서 있는 자리. sx 는 왼쪽 -1, 오른쪽 1
func _leg(y: float, sx: float, z: float) -> Vector3:
	return Vector3(640.0 + lerpf(float(T["high"]), float(T["low"]), (y - 330.0) / (gy - 330.0)) * sx, y, z)

# 발판. 가운데 것들은 골조의 앞면에 걸고, 왼쪽의 넷은 골조와 왼쪽 기둥을 잇는 트러스 위에 놓는다
func _walks() -> void:
	for e in decks:
		if e.y - e.x < 100.0 or e.z < 320.0:      # 둥지와 관제실 앞의 발판은 따로 짓는다
			continue
		if e.x > 380.0:
			st.landing(e.x, e.y, e.z, T, 6.4, {"solid": true, "tint": st.DARK})
		else:
			var to: float = _leg(e.z + 20.0, -1.0, 0.0).x
			var c: float = (120.0 + to) * 0.5
			k.card(-71.0)
			k.put(Kit.S.TRUSS, Vector3(c, e.z + 21.0, -72.0), Vector3((to - 120.0) * 0.5, 13.0, 1.4), Kit.M.PAINT, steel(0.8, {"a": Vector4(27.0, 1.2, 1.8, 0.0)}))
			k.uncard()
			st.shelf(e.x, e.y, e.z, -68.0, 6.4, {"solid": true})

# 저격수의 둥지를 단 두 기둥과, 화면의 양 끝에서 탐조등과 포탑을 무는 기둥
func _masts() -> void:
	var from: int = k._p.size()
	st.tower(120.0, 905.0, gy, MAST_Z, {"low": 32.0, "high": 26.0, "depth": 23.0 / 29.0, "leg": 2.9, "tint": st.DARK * 1.1})
	st.tower(1150.0, 360.0, gy, MAST_Z, {"low": 32.0, "high": 26.0, "depth": 23.0 / 29.0, "leg": 2.9, "tint": st.DARK * 1.1})
	for i in range(from, k._p.size()):
		k._p[i]["wear"] = minf(float(k._p[i]["wear"]), 0.22)
	for e in decks:
		if e.y - e.x < 100.0:
			st.nest((e.x + e.y) * 0.5, e.z, gy, MAST_Z, 6.4, {"mast": false, "power": 60.0, "group": G.NEST, "dir": 1.0 if e.x < 640.0 else -1.0})
	for e in [[-6.0, 1070.0, 146.0], [1286.0, 350.0, 1124.0]]:
		var x: float = float(e[0])
		k.card(-20.0)
		k.bar(Kit.S.CYL, Vector3(x, float(e[1]), -20.0), Vector3(x, gy, -20.0), 7.0, 7.0, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.55, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
		k.uncard()
	# 두 기둥과 골조를 잇는 전선
	var was: int = k._p.size()
	for e in [[Vector3(146.0, 930.0, -95.0), Vector3(_leg(1010.0, -1.0, 0.0).x, 1010.0, -100.0), 30.0], [Vector3(146.0, 938.0, -95.0), Vector3(_leg(1022.0, -1.0, 0.0).x, 1022.0, -100.0), 38.0],
		[Vector3(1123.0, 470.0, -95.0), Vector3(_leg(590.0, 1.0, 0.0).x, 590.0, -100.0), 34.0], [Vector3(1122.0, 1560.0, -95.0), Vector3(_leg(1470.0, 1.0, 0.0).x, 1470.0, -100.0), 26.0]]:
		p.sag(e[0], e[1], float(e[2]), 0.9)
	st.settle(was)

# ── 관제실 ──────────────────────────────────────────────────

const SILL: float = 58.0         # 띠창의 아래 끝
const HEAD: float = -16.0        # 띠창의 위 끝. 천장의 아랫면이다
const DECK: float = 88.0         # 관제실 회랑의 바닥
const RING: Array = [Vector2(434.0, -300.0), Vector2(434.0, -110.0), Vector2(514.0, -30.0), Vector2(766.0, -30.0), Vector2(846.0, -110.0), Vector2(846.0, -300.0)]      # 방의 둘레(x, z)

func plate(tint: float = 1.0, more: Dictionary = {}) -> Dictionary:
	return {"tint": Color(0.122, 0.138, 0.138) * tint, "wear": 0.5, "r": 0.4, "b": Vector4(64.0, 105.0, 0.30, 0.90), "takes": true}.merged(more, true)

# 꼭대기의 관제실. 아래층은 문이 있는 기계실이고, 그 위에 옆으로 내민 회랑과 창을 두른 방이 있다
func _cab() -> void:
	var trim: Dictionary = steel(0.6, {"wear": 0.6})
	# 아래층의 바닥판. 골조의 다리가 이 판을 인다
	k.solid(Vector3(452.0, 313.0, -296.0), Vector3(808.0, 331.0, -20.0), Kit.M.PAINT, trim, {"sides": "lrtb"})
	st._deck(460.0, 780.0, 313.0, -19.0, 6.4, {"solid": true})
	k.card(-18.0)
	for x in [478.0, 560.0, 640.0, 716.0, 764.0]:      # 앞으로 내민 발판을 받치는 까치발
		k.bar(Kit.S.BOX, Vector3(float(x), 319.0, 0.0), Vector3(float(x), 336.0, -18.0), 2.2, 2.2, Kit.M.PAINT, {"tint": st.DEEP})
	k.uncard()
	# 문이 난 아래층. 리벳을 박은 철판을 둘렀다
	k.mass(Vector3(480.0, 104.0, -290.0), Vector3(800.0, 313.0, -16.0), {"cut": 60.0, "sides": "lr", "hollow": true})
	for e in [[480.0, 606.0, 104.0, 313.0, -290.0, -76.0], [674.0, 800.0, 104.0, 313.0, -290.0, -76.0], [540.0, 606.0, 104.0, 313.0, -76.0, -16.0], [674.0, 740.0, 104.0, 313.0, -76.0, -16.0], [606.0, 674.0, 104.0, 151.0, -290.0, -16.0], [606.0, 674.0, 151.0, 313.0, -290.0, -124.0]]:
		k.block(Vector3(float(e[0]), float(e[2]), float(e[4])), Vector3(float(e[1]), float(e[3]), float(e[5])), Kit.M.IRON, plate())
	for x in [540.0, 740.0]:
		k.put(Kit.S.BOX, Vector3(float(x), 208.5, -76.0), Vector3(60.0 / sqrt(2.0), 104.5, 60.0 / sqrt(2.0)), Kit.M.IRON, plate(1.0, {"rot": Vector3(0.0, 45.0, 0.0)}))
	k.close()
	k.card(-14.0)      # 벽에 붙은 것들. 환기구와 전기함과 관
	k.block(Vector3(556.0, 140.0, -18.0), Vector3(592.0, 164.0, -12.0), Kit.M.PAINT, {"tint": st.DARK, "wear": 0.5})
	for i in 5:
		k.block(Vector3(559.0, 143.0 + 4.2 * float(i), -13.0), Vector3(589.0, 145.4 + 4.2 * float(i), -11.0), Kit.M.PAINT, {"tint": st.DEEP})
	p.cabinet(Vector3(692.0, 232.0, -16.0), Vector3(724.0, 276.0, -7.0), st.DARK * 1.3)
	p.conduit(Vector3(700.0, 232.0, -12.0), Vector3(700.0, 104.0, -12.0), 1.6)
	p.conduit(Vector3(712.0, 232.0, -12.0), Vector3(712.0, 104.0, -12.0), 1.3)
	k.uncard()
	# 회랑. 아래층의 네 귀에서 올라온 까치발이 받친다
	_bevel(Vector3(404.0, DECK, -330.0), Vector3(876.0, 104.0, 0.0), 92.0, Kit.M.PAINT, trim, "lrtb")
	for sx in [-1.0, 1.0]:
		for z in [-104.0, -250.0]:
			k.card(z)
			p.beam(Vector3(640.0 + 161.0 * float(sx), 196.0, z), Vector3(640.0 + 226.0 * float(sx), 106.0, z), 5.0, 5.0, st.DARK, 0.5)
			k.uncard()
	k.card(-2.0)      # 회랑의 앞테. 접은 철판이다
	k.block(Vector3(496.0, DECK - 5.0, -4.0), Vector3(784.0, 106.0, 0.0), Kit.M.PAINT, steel(0.8))
	k.uncard()
	_ring_rail()
	_glazing()
	# 지붕. 창보다 밖으로 나와 있고, 가운데가 한 단 높다
	_bevel(Vector3(416.0, HEAD - 26.0, -318.0), Vector3(864.0, HEAD - 10.0, -12.0), 87.0, Kit.M.PAINT, trim, "lrtb")
	_bevel(Vector3(500.0, HEAD - 46.0, -270.0), Vector3(780.0, HEAD - 26.0, -86.0), 54.0, Kit.M.PAINT, steel(0.7), "lrt")
	_mast_top()
	_inside()

# 둘레의 i 번째 면을 연다. 화면과 나란한 앞면은 그 깊이의 그림에, 비스듬한 면은 접힌 면에 담는다. [가운데, 옆 방향, 반 폭, 도는 각] 을 돌려준다
func _side(i: int, y0: float, y1: float, out: float = 0.0, ring: Array = RING) -> Array:
	var a: Vector2 = ring[i]
	var b: Vector2 = ring[i + 1]
	var t: Vector2 = (b - a).normalized()
	var n := Vector2(-t.y, t.x)      # 바깥 방향
	a += n * out - t * out * 0.414 * signf(float(i))
	b += n * out + t * out * 0.414
	if i == 2:
		k.card(a.y)
	else:
		st._plane(a if a.y > b.y else b, b if a.y > b.y else a, y0, y1)
	return [Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5), Vector3(t.x, 0.0, t.y), (b - a).length() * 0.5, rad_to_deg(atan2(-t.y, t.x))]

func _shut(i: int) -> void:
	if i == 2:
		k.uncard()
	else:
		k.unfold()

# 띠창. 창 아래의 벽과 창턱, 창살과 모서리 기둥, 창 위의 띠. 유리는 짓지 않으므로 속이 그대로 보인다
func _glazing() -> void:
	for i in 5:
		var e: Array = _side(i, HEAD - 12.0, DECK)
		var c: Vector3 = e[0]
		var t: Vector3 = e[1]
		var half: float = e[2]
		var turn := Vector3(0.0, float(e[3]), 0.0)
		var up := Vector3.UP
		k.put(Kit.S.BOX, c + up * ((SILL + DECK) * 0.5), Vector3(half, (DECK - SILL) * 0.5, 1.4), Kit.M.IRON, plate(1.0, {"rot": turn, "b": Vector4(63.0, 0.0, 0.3, 0.9)}))
		k.put(Kit.S.BOX, c + up * (HEAD - 5.0), Vector3(half, 5.4, 1.4), Kit.M.PAINT, steel(0.8, {"rot": turn}))
		k.put(Kit.S.BOX, c + up * (SILL + 0.6), Vector3(half + 1.0, 1.8, 4.0), Kit.M.PAINT, steel(0.55, {"rot": turn}))
		var n: int = maxi(1, int(round(half * 2.0 / 58.0)))
		for j in n + 1:
			var q: Vector3 = c + t * half * (2.0 * float(j) / float(n) - 1.0)
			k.put(Kit.S.BOX, q + up * ((HEAD + SILL) * 0.5), Vector3(2.6 if j == 0 or j == n else 1.4, (SILL - HEAD) * 0.5, 2.4), Kit.M.PAINT, steel(0.42, {"rot": turn}))
		_shut(i)

# 회랑의 난간. 앞면과 비스듬한 두 면과 양옆에 선다
func _ring_rail() -> void:
	for i in 5:
		var e: Array = _side(i, DECK - 38.0, DECK, 26.0)
		var c: Vector3 = e[0]
		var t: Vector3 = e[1]
		var half: float = e[2]
		for dy in [35.0, 19.0]:
			st.dull(c + Vector3(0.0, DECK - float(dy), 0.0) - t * half, c + Vector3(0.0, DECK - float(dy), 0.0) + t * half, 1.2)
		var n: int = maxi(1, int(round(half * 2.0 / 62.0)))
		for j in n + 1:
			var q: Vector3 = c + t * half * (2.0 * float(j) / float(n) - 1.0)
			st.dull(q + Vector3(0.0, DECK - 35.0, 0.0), q + Vector3(0.0, DECK, 0.0), 1.15)
		k.put(Kit.S.BOX, c + Vector3(0.0, DECK - 3.0, 0.0), Vector3(half, 3.0, 0.8), Kit.M.PAINT, {"rot": Vector3(0.0, float(e[3]), 0.0), "tint": st.DEEP})
		_shut(i)

# 지붕 위의 안테나와 접시
func _mast_top() -> void:
	var top: float = HEAD - 46.0
	k.card(-170.0)
	k.bar(Kit.S.CYL, Vector3(706.0, top - 104.0, -170.0), Vector3(706.0, top, -170.0), 2.2, 2.2, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.5})
	for e in [[-96.0, 20.0], [-82.0, 15.0], [-68.0, 24.0]]:
		k.bar(Kit.S.CYL, Vector3(706.0 - float(e[1]), top + float(e[0]), -170.0), Vector3(706.0 + float(e[1]) * 0.8, top + float(e[0]), -170.0), 1.1, 1.1, Kit.M.PAINT, {"tint": st.DARK})
	for sx in [-1.0, 1.0]:
		k.bar(Kit.S.CYL, Vector3(706.0, top - 58.0, -170.0), Vector3(706.0 + 30.0 * float(sx), top, -170.0), 1.0, 1.0, Kit.M.PAINT, {"tint": st.DARK})
	k.bar(Kit.S.CYL, Vector3(566.0, top - 74.0, -170.0), Vector3(566.0, top, -170.0), 1.5, 1.5, Kit.M.PAINT, {"tint": st.DARK})
	k.uncard()
	k.card(-150.0)
	k.put(Kit.S.CONE, Vector3(604.0, top - 27.0, -160.0), Vector3(23.0, 5.0, 23.0), Kit.M.PAINT, {"rot": Vector3(62.0, 0.0, -28.0), "tint": Color(0.24, 0.245, 0.24), "a": Vector4(5.0, 23.0, 0.0, 0.0), "wear": 0.5})
	k.bar(Kit.S.CYL, Vector3(604.0, top - 24.0, -166.0), Vector3(604.0, top, -166.0), 2.0, 2.0, Kit.M.PAINT, {"tint": st.DARK})
	k.block(Vector3(730.0, top - 22.0, -196.0), Vector3(764.0, top, -160.0), Kit.M.PAINT, {"tint": Color(0.13, 0.135, 0.13), "wear": 0.5})
	k.uncard()

# 관제실의 속. 뒷벽의 게시판과 장, 앞창 밑의 계기대, 천장의 등
func _inside() -> void:
	k.card(-298.0)
	k.block(Vector3(434.0, HEAD - 2.0, -306.0), Vector3(846.0, DECK, -298.0), Kit.M.PLAIN, {"tint": Color(0.300, 0.268, 0.215), "b": Vector4(0.4, 0.0, 0.0, 0.0)})
	k.block(Vector3(434.0, 50.0, -298.0), Vector3(846.0, DECK, -297.0), Kit.M.PLAIN, {"tint": Color(0.150, 0.150, 0.135)})
	k.block(Vector3(566.0, -4.0, -298.0), Vector3(690.0, 40.0, -295.6), Kit.M.PLAIN, {"tint": Color(0.110, 0.105, 0.090)})      # 마당의 배치도
	k.block(Vector3(570.0, -0.5, -296.0), Vector3(686.0, 36.5, -295.0), Kit.M.PLAIN, {"tint": Color(0.420, 0.400, 0.340)})
	for e in [[578.0, 604.0, 6.0, 15.0], [608.0, 648.0, 4.0, 12.0], [578.0, 596.0, 20.0, 31.0], [602.0, 640.0, 18.0, 30.0], [656.0, 678.0, 8.0, 30.0]]:
		k.block(Vector3(float(e[0]), float(e[2]), -295.4), Vector3(float(e[1]), float(e[3]), -294.4), Kit.M.PLAIN, {"tint": Color(0.150, 0.165, 0.160)})
	k.uncard()
	for e in [[470.0, 512.0, 6.0], [514.0, 548.0, 14.0], [712.0, 748.0, 10.0]]:      # 기계를 끼운 장
		k.card(-262.0)
		k.block(Vector3(float(e[0]), float(e[2]), -296.0), Vector3(float(e[1]), DECK, -262.0), Kit.M.PAINT, {"tint": Color(0.070, 0.076, 0.076), "wear": 0.3})
		var y: float = float(e[2]) + 5.0
		while y < 56.0:
			k.block(Vector3(float(e[0]) + 3.0, y, -263.0), Vector3(float(e[1]) - 3.0, y + 7.0, -261.0), Kit.M.PAINT, {"tint": Color(0.110, 0.115, 0.112), "wear": 0.2})
			k.put(Kit.S.BOX, Vector3(float(e[0]) + 7.0, y + 3.5, -260.8), Vector3(1.0, 1.0, 0.3), Kit.M.GLOW, {"tint": AMBER, "b": Vector4(0.8, 0.0, 0.0, 0.0), "r": 0.1})
			y += 11.0
		k.uncard()
	var dim := Color(0.026, 0.028, 0.029)
	k.card(-64.0)      # 앞창 밑의 계기대와 화면의 뒤통수. 등이 뒤에 있어 어두운 윤곽으로 보인다
	k.block(Vector3(536.0, 48.0, -88.0), Vector3(700.0, DECK, -64.0), Kit.M.PAINT, {"tint": dim})
	for e in [[552.0, 578.0, 24.0], [586.0, 606.0, 30.0], [628.0, 660.0, 26.0]]:
		k.block(Vector3(float(e[0]), float(e[2]), -80.0), Vector3(float(e[1]), 45.0, -74.0), Kit.M.PAINT, {"tint": dim, "r": 1.6})
		k.block(Vector3((float(e[0]) + float(e[1])) * 0.5 - 2.0, 44.0, -79.0), Vector3((float(e[0]) + float(e[1])) * 0.5 + 2.0, 49.0, -75.0), Kit.M.PAINT, {"tint": dim})
	k.bar(Kit.S.CYL, Vector3(684.0, 48.0, -76.0), Vector3(690.0, 22.0, -76.0), 0.9, 0.9, Kit.M.PAINT, {"tint": dim})
	k.uncard()
	k.card(-140.0)      # 비어 있는 의자
	k.block(Vector3(716.0, 38.0, -142.0), Vector3(736.0, 64.0, -138.0), Kit.M.RUBBER, {"tint": dim, "r": 2.0})
	k.bar(Kit.S.CYL, Vector3(726.0, 64.0, -140.0), Vector3(726.0, DECK, -140.0), 1.6, 1.6, Kit.M.PAINT, {"tint": dim})
	k.uncard()
	_bevel(Vector3(434.0, HEAD - 10.0, -300.0), Vector3(846.0, HEAD, -30.0), 80.0, Kit.M.PLAIN, {"tint": Color(0.300, 0.285, 0.250)}, "b")
	for x in [508.0, 640.0, 772.0]:
		st.lens(Vector3(float(x), HEAD + 1.0, -190.0), Vector3(36.0, 0.0, 0.0), Vector3(0.0, 0.0, 9.0), Vector3(0.0, 1.0, 0.0), 230.0, {"group": G.CAB, "inner": 74.0, "outer": 89.0, "shine": 5.0})

func _lights() -> void:
	s.moonlight(Vector3(640.0, 1400.0, 0.0), Vector3(-0.5, -1.1, 1.2), 0.30, G.SKY)
	for y in [500.0, 1400.0, 2300.0]:
		st.skylight(0.0, 1280.0, float(y), 0.27, {"group": G.SKY})
	# 먼 마당에 드는 하늘빛. 가까이의 달빛은 이만큼 멀리 닿지 않는다
	_far_light(Vector3(640.0, gy, -8000.0), Vector3(-0.42, -1.0, 0.55), 42000.0, 900.0, Color(0.62, 0.78, 1.0), 0.34)
	_far_light(Vector3(640.0, gy, -8000.0), Vector3(0.1, -1.0, 0.1), 30000.0, 14000.0, Color(0.62, 0.78, 1.0), 0.20)
	# 밑동의 벽에 붙은 작업등. 첫 발판과 둘째 발판 사이를 밝힌다
	st.bulkhead(Vector3(596.0, 2190.0, -92.0), 7.0, 300.0, 30.0, {"group": G.BASE, "shine": 6.0})
	# 어귀의 갓등
	st.shade_lamp(Vector3(640.0, 2262.0, -66.0), 13.0, 900.0, 10.0, {"group": G.BASE})
	# 버려진 옛 관제실에 저격수가 매달아 둔 알전구. 깨진 창으로 새어 나온다
	p.rope(Vector3(690.0, 1206.0, -176.0), Vector3(690.0, 1226.0, -176.0), 0.8, Parts.BLACK)
	st.bulb(Vector3(690.0, 1231.0, -176.0), 3.6, 420.0, {"group": G.MID, "shine": 6.0})
	# 둘째 망보기 발판의 팔등
	st.wall_lamp(Vector3(640.0, 806.0, -129.0), 52.0, {"yaw": 34.0, "power": 900.0, "feed": 26.0, "group": G.ARM})
	# 아래쪽 발판 밑에 매단 갓등
	st.shade_lamp(Vector3(712.0, 1592.0, -50.0), 11.0, 620.0, 16.0, {"group": G.LOWER})
	# 관제실의 창에서 나와 앞과 아래로 번지는 빛
	k.rect_light(Vector3(640.0, 20.0, -22.0), Vector3(150.0, 0.0, 0.0), Vector3(0.0, 34.0, 0.0), Vector3(0.0, 0.6, 1.0), AMBER, 40.0, 50.0, 88.0, G.CAB)
	for x in [470.0, 640.0, 810.0]:
		st.lens(Vector3(float(x), 105.0, -40.0), Vector3(10.0, 0.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(0.0, 1.0, 0.0), 500.0, {"group": G.CAB, "inner": 40.0, "outer": 70.0, "shine": 6.0})

func _far_light(aim: Vector3, from: Vector3, reach: float, half: float, col: Color, e: float) -> void:
	var d: Vector3 = from.normalized()
	var u: Vector3 = Vector3.UP.cross(d).normalized()
	var v: Vector3 = d.cross(u).normalized()
	k.rect_light(aim + d * reach, u * half, v * half, -d, col, e * reach * reach / (4.0 * half * half), 60.0, 80.0, G.YARD)
