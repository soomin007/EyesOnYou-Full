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
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")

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

enum G { SKY = 1, WALL = 2, YARD = 4, BASE = 8, STAIR = 16, CAB = 32, FILL = 64, LOW = 128, DOOR = 256, POST = 512, NEST = 1024 }      # 등의 무리

const AMBER := Color(1.0, 0.60, 0.28)
const OFFICE := Color(1.0, 0.74, 0.46)      # 사무실의 창

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var ru: RefCounted = null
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
	# 먼 데의 공기. 도시의 빛을 머금어 멀수록 지평선의 색으로 바랜다
	var air: Dictionary = {"far": 300000.0, "fog": 0.000050, "fog_tint": Vector4(1.0, 0.92, 0.90, 0.0), "amb": Vector4(0.0040, 0.0056, 0.0086, 0.150), "fog_room": Vector4(0.0, 1.0, 0.0, 1.0), "fog_lights": 0, "lights": G.SKY | G.YARD | G.WALL}
	return {
		"sky": {"scale": 1.3, "spp": 24, "far": 400000.0, "fog": 0.0, "fog_lights": 0, "clean": [], "together": 1.0},
		"town": {"scale": 3.2, "spp": 24, "far": 300000.0, "fog": 0.0, "fog_lights": 0, "clean": []},
		"land": {"scale": 1.9, "spp": 64}.merged(air),
		"site": {"scale": 2.5, "spp": 64}.merged(air),
		"wall": {"scale": 1.7, "spp": 64},
		"near": {"scale": 1.9, "spp": 64},
		"low": {"scale": 0.8, "spp": 64},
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
	ru = Ruin.new(kit)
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
	var o: Dictionary = {"tint": tint, "a": Vector4(cell.x, cell.y, lit, glow), "b": _air(z, haze), "r": 0.1, "seed": d.randi() & 1023}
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

# ── 안마당 ──────────────────────────────────────────────────

func _land() -> void:
	k.zone = "land"
	# 뒤쪽 외벽 너머의 들과 도시의 땅
	k.solid(Vector3(-190000.0, gy, RIM), Vector3(190000.0, gy + 40.0, FAR), Kit.M.GRAVEL, {"tint": Color(0.040, 0.042, 0.038), "b": Vector4(0.0, 60.0, 0.1, 0.0), "seed": 71, "r": 0.0, "takes": false}, {"sides": "t"})
	# 마당
	land_ = k.mass(Vector3(-11000.0, gy, FAR), Vector3(12200.0, gy + 40.0, YARD), {"sides": "t", "look": "yard"})
	k.block(Vector3(-11000.0, gy, FAR), Vector3(12200.0, gy + 40.0, YARD), Kit.M.CONCRETE, {"tint": Color(0.105, 0.104, 0.100), "b": Vector4(600.0, 600.0, 0.9, 0.7), "seed": 72, "r": 0.0, "wear": 0.6, "takes": true})
	# 포장한 길. 가로로 난 길 셋과, 외벽의 문에서 사일로로 뻗은 길
	var way: Dictionary = {"tint": Color(0.052, 0.052, 0.054), "b": Vector4(0.45, 0.5, 0.2, 0.0), "r": 0.0, "takes": true}
	for e in [[-2080.0, -1700.0], [-4900.0, -4420.0], [-9300.0, -8800.0]]:
		k.block(Vector3(-11000.0, gy - 1.0, float(e[0])), Vector3(12200.0, gy + 4.0, float(e[1])), Kit.M.ASPHALT, way.merged({"seed": int(-float(e[0])) & 511}))
	_lane(Vector2(1290.0, -700.0), Vector2(3240.0, -7700.0), 250.0, way)
	_lane(Vector2(-3300.0, -700.0), Vector2(-3300.0, -15000.0), 220.0, way)
	k.close()

# 비스듬히 난 길. 두 끝은 (x, z) 이고 half 는 반 폭이다
func _lane(a: Vector2, b: Vector2, half: float, o: Dictionary) -> void:
	var d: Vector2 = b - a
	k.put(Kit.S.BOX, Vector3((a.x + b.x) * 0.5, gy + 1.4, (a.y + b.y) * 0.5), Vector3(half, 2.0, d.length() * 0.5), Kit.M.ASPHALT, o.merged({"rot": Vector3(0.0, rad_to_deg(atan2(d.x, d.y)), 0.0), "seed": 77}))

# 가로등. 머리는 dir 쪽으로 내민다. 가는 기둥, 갓, 유리, 땅을 비추는 빛
func _lamp(x: float, z: float, h: float, power: float, dir: float = 1.0) -> void:
	var u: float = 1.0 / sc(z)      # 화면의 1px
	var r: float = maxf(4.0, 0.7 * u)
	var arm: float = 60.0 * dir
	k.card(z)
	k.block(Vector3(x - r, gy - h, z - r), Vector3(x + r, gy, z + r), Kit.M.PAINT, {"tint": st.DARK})
	k.block(Vector3(minf(x, x + arm), gy - h - r * 1.4, z - r), Vector3(maxf(x, x + arm), gy - h, z + r), Kit.M.PAINT, {"tint": st.DARK})
	var at := Vector3(x + arm, gy - h + 6.0, z)
	var g: float = maxf(9.0, 1.25 * u)
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BALL, at, Vector3(g * 1.3, g * 0.8, g), Kit.M.LAMP, {"tint": st.GLASS, "b": Vector4(clampf(power / 900.0, 0.6, 2.6), 0.0, 0.0, 0.0)})
	k.kind = keep
	k.uncard()
	k.rect_light(at + Vector3(0.0, 8.0, 0.0), Vector3(14.0, 0.0, 0.0), Vector3(0.0, 0.0, 14.0), Vector3(0.0, 1.0, 0.0), AMBER, power, 44.0, 82.0, G.YARD)

# 네모난 집. z0 은 뒤, z1 은 앞이다. 가까운 집은 덩어리로 감싸 지붕이 제 원근으로 열리게 하고, 먼 집은 그림 한 장에 담는다.
# o: tint, mat, b, edge(지붕의 둘레 턱 14. 0 이면 없음), roof(지붕의 색)
func _house(x0: float, x1: float, z0: float, z1: float, h: float, o: Dictionary = {}) -> void:
	var edge: float = float(o.get("edge", 14.0))
	var top: float = gy - h
	var skin: Dictionary = {"tint": o.get("tint", Parts.CONC * 0.62), "b": o.get("b", Vector4(180.0, 120.0, 0.9, 0.7)), "r": 0.6, "wear": 0.6, "takes": true, "seed": int(absf(x0 + z1)) & 511}
	var close_: bool = z1 > -5000.0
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

# 켜진 창들. x0~x1 과 y0~y1(땅에서 잰 높이)을 nx 칸 ny 층으로 나누고 on 의 비율만 켠다. 몰려 있도록 층마다 비율을 달리한다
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
			k.block(Vector3(x - cw * 0.30, y - ch * 0.30, z - 4.0), Vector3(x + cw * 0.30, y + ch * 0.26, z + 1.5), Kit.M.PANE,
				{"tint": col, "r": 0.1, "seed": d.randi() & 1023, "b": Vector4(power * d.randf_range(0.5, 1.2) if lit else 0.0, 0.0, 0.7, 0.0)})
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
		k.put(Kit.S.BOX, Vector3(-515.0, gy - 548.0, zf - 62.0), Vector3(985.0, 3.0, 78.0), Kit.M.TIN, {"rot": Vector3(-27.0, 0.0, 0.0), "tint": Color(0.10, 0.105, 0.105), "b": Vector4(60.0, 160.0, 0.6, 0.0)})
		var x: float = -1500.0
		while x < 466.0:
			var w: float = minf(d.randf_range(52.0, 66.0), 470.0 - x)
			var lit: float = 0.0 if d.randf() < 0.34 else d.randf_range(0.10, 0.30)
			k.block(Vector3(x + 2.0, gy - 578.0, zf - 6.0), Vector3(x + w - 2.0, gy - 522.0, zf - 2.0), Kit.M.PANE, {"tint": AMBER, "b": Vector4(lit, 0.0, 0.9, 1.0), "seed": d.randi() & 1023, "r": 0.1})
			x += w
		k.block(Vector3(-1500.0, gy - 584.0, zf - 8.0), Vector3(470.0, gy - 577.0, zf + 2.0), Kit.M.PAINT, {"tint": st.DARK})
		k.uncard()
	# 지붕이 판판한 기계동
	_house(560.0, 1150.0, -1480.0, -930.0, 440.0, {"tint": Parts.CONC * 0.56})
	# 막사
	_house(1460.0, 2700.0, -1500.0, -960.0, 600.0, {"tint": Parts.CONC * 0.54})
	_windows(1500.0, 2660.0, 40.0, 580.0, -960.0, 17, 5, 0.16, 0.5, 1)

# 가운데 마당. 창고와 변전소와 둥근 탱크
func _works() -> void:
	k.zone = "site"
	for i in 3:
		var x: float = -2900.0 + 960.0 * float(i)
		_house(x, x + 820.0, -4100.0, -2500.0 - 90.0 * float(i % 2), 250.0, {"tint": Parts.CONC * 0.58})
	_house(2100.0, 3600.0, -3700.0, -2600.0, 300.0, {"tint": Parts.CONC * 0.52})
	for e in [[-2850.0, -5600.0, 250.0], [-2230.0, -5750.0, 210.0]]:
		k.card(float(e[1]))
		k.put(Kit.S.BALL, Vector3(float(e[0]), gy - float(e[2]) - 70.0, float(e[1])), Vector3(float(e[2]), float(e[2]), float(e[2])), Kit.M.PAINT, {"tint": Color(0.24, 0.24, 0.23), "wear": 0.3})
		k.uncard()

# 사일로와 그 둘레
func _core() -> void:
	k.zone = "site"
	var at := Vector3(3240.0, 0.0, -8200.0)
	k.card(at.z + 200.0)
	k.put(Kit.S.CYL, Vector3(at.x, gy - 700.0, at.z), Vector3(480.0, 700.0, 480.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.95, "b": Vector4(500.0, 260.0, 0.9, 0.6)})
	k.put(Kit.S.BALL, Vector3(at.x, gy - 1400.0, at.z), Vector3(480.0, 210.0, 480.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.95})
	for v in [0.0, 0.26, 0.56, 0.86]:
		k.put(Kit.S.CYL, Vector3(at.x, gy - 1400.0 * (1.0 - float(v)), at.z), Vector3(512.0, 12.0, 512.0), Kit.M.PAINT, {"tint": st.DARK})
	k.uncard()
	_house(2300.0, 2700.0, -8700.0, -8000.0, 700.0)
	_house(3800.0, 4700.0, -8700.0, -8000.0, 560.0)
	# 냉각 시설
	_house(-2700.0, -300.0, -8300.0, -6300.0, 360.0, {"tint": Parts.CONC * 0.66})

# 뒤쪽. 병동과 데이터 센터와 뒤쪽 외벽
func _rear() -> void:
	k.zone = "site"
	_house(-6400.0, -3900.0, -12200.0, -11000.0, 620.0)
	_house(-2200.0, 400.0, -13200.0, -10800.0, 420.0)
	_house(1400.0, 3000.0, -13000.0, -11400.0, 760.0)
	_house(4200.0, 7200.0, -12800.0, -11200.0, 520.0)
	k.card(FAR + 60.0)
	k.block(Vector3(-11000.0, gy - 230.0, FAR), Vector3(12200.0, gy, FAR + 60.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.8, "b": Vector4(170.0, 110.0, 0.9, 0.6)})
	k.uncard()
	# 마당의 가로등. 자리마다 사이와 밝기가 다르다
	for e in [
		[-1900.0, -1690.0, 700.0, 1], [-700.0, -1690.0, 420.0, 1], [560.0, -1690.0, 640.0, 1], [2400.0, -1690.0, 760.0, -1], [3700.0, -1690.0, 380.0, -1],
		[1210.0, -1560.0, 900.0, 1], [1900.0, -2900.0, 800.0, 1], [2010.0, -4300.0, 900.0, 1], [2840.0, -5400.0, 760.0, -1], [2700.0, -6700.0, 900.0, 1], [3560.0, -7500.0, 700.0, -1],
		[-3600.0, -2700.0, 600.0, 1], [-3010.0, -4300.0, 800.0, -1], [-3610.0, -6100.0, 520.0, 1], [-3000.0, -7900.0, 760.0, -1], [-3600.0, -9700.0, 620.0, 1], [-3000.0, -11800.0, 700.0, -1],
		[-5200.0, -4400.0, 520.0, 1], [-1500.0, -4400.0, 640.0, 1], [-200.0, -4400.0, 380.0, 1], [900.0, -4400.0, 520.0, 1], [3900.0, -4400.0, 640.0, -1], [5200.0, -4400.0, 420.0, -1],
		[-6100.0, -8780.0, 700.0, 1], [-1400.0, -8780.0, 640.0, 1], [600.0, -8780.0, 520.0, 1], [1700.0, -8780.0, 900.0, 1], [5400.0, -8780.0, 700.0, -1], [7000.0, -8780.0, 520.0, -1],
	]:
		_lamp(float(e[0]), float(e[1]), 270.0, float(e[2]), float(e[3]))

# ── 외벽과 철망 ─────────────────────────────────────────────

func _wall() -> void:
	k.zone = "wall"
	k.mass(Vector3(-900.0, gy - HIGH - 8.0, WALL - 22.0), Vector3(2200.0, gy, WALL), {"sides": "t"})
	k.block(Vector3(-900.0, gy - HIGH, WALL - 14.0), Vector3(2200.0, gy, WALL), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.92, "b": Vector4(170.0, 110.0, 0.9, 0.6), "seed": 37, "wear": 0.4, "r": 0.4, "takes": true})
	k.block(Vector3(-900.0, gy - HIGH - 8.0, WALL - 22.0), Vector3(2200.0, gy - HIGH, WALL + 4.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.7, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.7, "r": 0.8})
	k.close()
	st.fence(-200.0, 1500.0, gy, FENCE, {"posts": [-200.0, -40.0, 130.0, 262.0, 420.0, 610.0, 742.0, 930.0, 1060.0, 1236.0, 1380.0, 1500.0], "lean": 8})

# ── 탑의 마당 ────────────────────────────────────────────────

func _ground() -> void:
	floor_ = st.road(-460.0, 1740.0, gy, YARD, EDGE, {"mat": Kit.M.GRAVEL, "tint": Color(0.092, 0.080, 0.064), "b": Vector4(0.7, 4.6, 0.3, 0.0), "deep": 40.0, "seed": 21})
	k.zone = "low"
	k.block(Vector3(-160.0, gy + 30.0, -40.0), Vector3(1440.0, gy + 260.0, 2.0), Kit.M.GRAVEL, {"tint": Color(0.074, 0.060, 0.047), "b": Vector4(0.16, 6.2, 0.15, 0.0)})
	k.zone = "near"

# 밑동의 마당에 놓인 것들. 순찰차와 발전기
func _apron() -> void:
	st.truck(196.0, gy, -214.0, 1.0, {"rust": 0.4})
	st.generator(934.0, gy, -168.0)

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

# 계단이 든 옛 콘크리트 기둥. 앞에 세로로 긴 계단창이 있고 유리는 거의 다 빠졌다
func _shaft() -> void:
	st.wall_with(552.0, 728.0, 1343.0, 2140.0, -100.0, Kit.M.CONCRETE, conc(0.92, {"seed": 38}), [Rect2(604.0, 1392.0, 72.0, 716.0)], 22.0)
	k.solid(Vector3(552.0, 1343.0, -246.0), Vector3(564.0, 2140.0, -122.0), Kit.M.CONCRETE, conc(0.8), {"sides": "r"})
	k.solid(Vector3(716.0, 1343.0, -246.0), Vector3(728.0, 2140.0, -122.0), Kit.M.CONCRETE, conc(0.8), {"sides": "l"})
	st.switchback(640.0, 1323.0, gy, -180.0, {"half": 42.0, "rise": 96.0, "lane": 22.0, "lit": [1, 4, 5, 8], "power": 190.0, "group": G.STAIR})
	# 창틀. 층마다 가로대가 있고 몇 칸은 널로 막았다
	k.card(-106.0)
	for x in [606.0, 628.0, 652.0, 674.0]:
		k.block(Vector3(float(x) - 1.4, 1392.0, -112.0), Vector3(float(x) + 1.4, 2108.0, -106.0), Kit.M.PAINT, steel(0.6))
	var y: float = 1392.0
	while y < 2110.0:
		k.block(Vector3(604.0, y - 1.4, -112.0), Vector3(676.0, y + 1.4, -106.0), Kit.M.PAINT, steel(0.6))
		y += 35.8
	k.uncard()

# 가운데 높이에 버려진 옛 관제실. 창이 깨져 있고 안은 비었다. 새 계단통이 지붕에서 위로 이어진다
func _old_cabin() -> void:
	_bevel(Vector3(500.0, 1323.0, -262.0), Vector3(784.0, 1343.0, -74.0), 52.0, Kit.M.CONCRETE, conc(0.62), "lrtb")
	_bevel(Vector3(518.0, 1278.0, -250.0), Vector3(766.0, 1323.0, -92.0), 44.0, Kit.M.CONCRETE, conc(0.82), "lrt")
	_bevel(Vector3(522.0, 1204.0, -246.0), Vector3(762.0, 1280.0, -97.0), 42.0, Kit.M.PANE, {"tint": AMBER, "b": Vector4(0.0, 0.4, 0.9, 1.0), "r": 0.1}, "")
	_bevel(Vector3(492.0, 1180.0, -270.0), Vector3(792.0, 1196.0, -64.0), 56.0, Kit.M.CONCRETE, conc(0.58), "lrtb")
	_bevel(Vector3(518.0, 1194.0, -250.0), Vector3(766.0, 1206.0, -92.0), 44.0, Kit.M.CONCRETE, conc(0.7), "")

# 옛 기둥 위에 이어 올린 계단통. 골함석을 두른 좁은 탑이다
func _clad() -> void:
	var tin: Dictionary = {"tint": Color(0.150, 0.166, 0.160), "a": Vector4(9.0, 1.5, 0.0, 0.0), "b": Vector4(44.0, 178.0, 0.45, 1.0), "r": 0.2, "takes": true}
	k.mass(Vector3(576.0, 331.0, -232.0), Vector3(704.0, 1182.0, -132.0), {"sides": "", "tol": 8.0})
	k.block(Vector3(578.0, 331.0, -230.0), Vector3(702.0, 1182.0, -136.0), Kit.M.PAINT, steel(0.5))
	k.put(Kit.S.WAVE, Vector3(640.0, 756.0, -134.0), Vector3(64.0, 426.0, 2.0), Kit.M.TIN, tin)
	k.close()

# 강철 골조. 굵은 다리 넷과 뒷면의 엇갈린 가새. 앞면의 가로대는 발판마다 landing 이 단다
func _frame() -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var z: float = float(T["z"]) + float(T["deep"]) * float(sz)
			var tint: Color = st.DARK * (1.5 if float(sz) > 0.0 else 0.9)
			k.card(z)
			p.beam(_leg(330.0, float(sx), z), _leg(gy, float(sx), z), 11.0, 11.0, tint, 0.5, 0.0, 2.4, 2.6)
			k.uncard()
			var foot: Vector3 = _leg(gy, float(sx), z)
			k.solid(foot + Vector3(-30.0, -16.0, -30.0), foot + Vector3(30.0, 4.0, 30.0), Kit.M.CONCRETE, conc(0.6), {"sides": "lrt"})
			p.plate(foot + Vector3(-19.0, -19.0, -19.0), foot + Vector3(19.0, -16.0, 19.0), tint * 0.8, 0.6)
	var back: float = float(T["z"]) - float(T["deep"])
	k.card(back)
	for e in [[331.0, 610.0], [610.0, 890.0], [890.0, 1180.0]]:
		for sx in [-1.0, 1.0]:
			p.beam(_leg(float(e[0]), float(sx), back), _leg(float(e[1]), -float(sx), back), 4.4, 4.4, st.DARK * 0.8, 0.5)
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
	st.tower(120.0, 905.0, gy, MAST_Z, {"low": 32.0, "high": 26.0, "depth": 23.0 / 29.0, "leg": 2.9, "tint": st.DARK * 1.1})
	st.tower(1150.0, 360.0, gy, MAST_Z, {"low": 32.0, "high": 26.0, "depth": 23.0 / 29.0, "leg": 2.9, "tint": st.DARK * 1.1})
	for e in decks:
		if e.y - e.x < 100.0:
			st.nest((e.x + e.y) * 0.5, e.z, gy, MAST_Z, 6.4, {"mast": false, "power": 60.0, "group": G.NEST, "dir": 1.0 if e.x < 640.0 else -1.0})
	for e in [[-6.0, 1070.0, 146.0], [1286.0, 350.0, 1124.0]]:
		var x: float = float(e[0])
		k.card(-20.0)
		k.bar(Kit.S.CYL, Vector3(x, float(e[1]), -20.0), Vector3(x, gy, -20.0), 7.0, 7.0, Kit.M.PAINT, {"tint": st.DARK, "wear": 0.55, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
		k.uncard()

# ── 관제실 ──────────────────────────────────────────────────

const SILL: float = 60.0         # 띠창의 아래 끝
const HEAD: float = -14.0        # 띠창의 위 끝
const DECK: float = 88.0         # 관제실 회랑의 바닥

# 꼭대기의 관제실. 아래층은 문이 있는 기계실이고, 그 위에 옆으로 내민 회랑과 창을 두른 방이 있다
func _cab() -> void:
	var trim: Dictionary = steel(0.6, {"wear": 0.6})
	# 아래층의 바닥판. 골조의 다리가 이 판을 인다
	k.solid(Vector3(452.0, 313.0, -296.0), Vector3(808.0, 331.0, -20.0), Kit.M.PAINT, trim, {"sides": "lrb"})
	st._deck(460.0, 780.0, 313.0, -19.0, 6.4, {"solid": true})
	# 문이 난 아래층
	k.mass(Vector3(480.0, 104.0, -290.0), Vector3(800.0, 313.0, -16.0), {"cut": 60.0, "sides": "lr", "hollow": true})
	for e in [[480.0, 606.0, 104.0, 313.0, -290.0, -76.0], [674.0, 800.0, 104.0, 313.0, -290.0, -76.0], [540.0, 606.0, 104.0, 313.0, -76.0, -16.0], [674.0, 740.0, 104.0, 313.0, -76.0, -16.0], [606.0, 674.0, 104.0, 151.0, -290.0, -16.0], [606.0, 674.0, 151.0, 313.0, -290.0, -124.0]]:
		k.block(Vector3(float(e[0]), float(e[2]), float(e[4])), Vector3(float(e[1]), float(e[3]), float(e[5])), Kit.M.PAINT, steel())
	for x in [540.0, 740.0]:
		k.put(Kit.S.BOX, Vector3(float(x), 208.5, -76.0), Vector3(60.0 / sqrt(2.0), 104.5, 60.0 / sqrt(2.0)), Kit.M.PAINT, steel(1.0, {"rot": Vector3(0.0, 45.0, 0.0)}))
	k.close()
	# 회랑
	_bevel(Vector3(404.0, DECK, -330.0), Vector3(876.0, 104.0, 0.0), 92.0, Kit.M.PAINT, trim, "lrtb")
	# 창 아래의 벽과 창 위의 띠, 지붕
	_bevel(Vector3(434.0, SILL, -300.0), Vector3(846.0, DECK, -30.0), 80.0, Kit.M.PAINT, steel(), "")
	_bevel(Vector3(434.0, HEAD - 12.0, -300.0), Vector3(846.0, HEAD, -30.0), 80.0, Kit.M.PAINT, steel(0.8), "b")
	_bevel(Vector3(418.0, HEAD - 28.0, -316.0), Vector3(862.0, HEAD - 12.0, -14.0), 86.0, Kit.M.PAINT, trim, "lrtb")
	k.card(-290.0)
	k.block(Vector3(440.0, HEAD, -300.0), Vector3(840.0, SILL, -290.0), Kit.M.PLAIN, {"tint": Color(0.36, 0.32, 0.26)})
	k.uncard()
	for x in [500.0, 640.0, 780.0]:
		st.lens(Vector3(float(x), HEAD + 1.0, -150.0), Vector3(34.0, 0.0, 0.0), Vector3(0.0, 0.0, 9.0), Vector3(0.0, 1.0, 0.0), 300.0, {"group": G.CAB, "inner": 70.0, "outer": 89.0, "shine": 5.0})

func _lights() -> void:
	s.moonlight(Vector3(640.0, 1400.0, 0.0), Vector3(-0.5, -1.1, 1.2), 0.20, G.SKY)
	for y in [500.0, 1400.0, 2300.0]:
		st.skylight(0.0, 1280.0, float(y), 0.24, {"group": G.SKY})
	# 먼 마당에 드는 하늘빛. 가까이의 달빛은 이만큼 멀리 닿지 않는다
	_far_light(Vector3(640.0, gy, -8000.0), Vector3(-0.42, -1.0, 0.55), 42000.0, 900.0, Color(0.62, 0.78, 1.0), 0.34)
	_far_light(Vector3(640.0, gy, -8000.0), Vector3(0.1, -1.0, 0.1), 30000.0, 14000.0, Color(0.62, 0.78, 1.0), 0.20)
	# 어귀의 갓등
	st.shade_lamp(Vector3(640.0, 2262.0, -66.0), 13.0, 900.0, 10.0, {"group": G.BASE})
	# 관제실의 창에서 나와 앞과 아래로 번지는 빛
	k.rect_light(Vector3(640.0, 20.0, -22.0), Vector3(150.0, 0.0, 0.0), Vector3(0.0, 34.0, 0.0), Vector3(0.0, 0.6, 1.0), AMBER, 40.0, 50.0, 88.0, G.CAB)
	for x in [470.0, 640.0, 810.0]:
		st.lens(Vector3(float(x), 105.0, -40.0), Vector3(10.0, 0.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(0.0, 1.0, 0.0), 500.0, {"group": G.CAB, "inner": 40.0, "outer": 70.0, "shine": 6.0})

func _far_light(aim: Vector3, from: Vector3, reach: float, half: float, col: Color, e: float) -> void:
	var d: Vector3 = from.normalized()
	var u: Vector3 = Vector3.UP.cross(d).normalized()
	var v: Vector3 = d.cross(u).normalized()
	k.rect_light(aim + d * reach, u * half, v * half, -d, col, e * reach * reach / (4.0 * half * half), 60.0, 80.0, G.YARD)
