extends RefCounted

# 폐쇄 지하철의 선로 방(route_subway 의 둘째 토막, 그림의 이름은 cut_0). 환승홀에서 선로로 내려온 요원이 옛 VEIL의 무인 열차를 빼앗아 시설의 하역장까지 달린다.
# 지하철의 둘째 방(subway_1)과 같은 선로이고 그 다음 구간이다. 더 낡고 물이 새는 굴에서 시작해, 시설에 가까워질수록 새 케이블과 정비 설비가 늘어난다.
#
# 열차의 차체(깊이 LANE)가 요원의 줄(깊이 0)을 앞뒤로 덮으므로, 바닥에서 지붕까지(y 290 부터 420) 그 깊이에는 아무것도 서 있지 않는다.
# 벽과 벽기둥은 모두 FACE 보다 뒤에 있다. 지붕에 선 요원의 앞쪽에도 아무것도 두지 않는다. 문짝이 오르내리는 홈 기둥도 벽 쪽에만 있다.
#
# 달리는 동안에는 860px 짜리 열차가 화면의 아래를 가린다. 그래서 바뀌어 보이는 것은 모두 벽의 위쪽(y 0 부터 260)에 있다.
# 구간마다 벽의 재료와 깊이와 등의 색이 다르다. 등과 굵은 기둥은 480px 넘게 띄운다. 1초에 600px 을 지나가는데 더 자주 스치면 화면이 깜박이는 것으로 보인다.
#
# 보이는 것의 차례를 먼저 정하고 지었다. 1막의 폐쇄 지하철에서 시작한 7호선이 시설의 하역장에서 끝나는 길이다.
#
#     -200 ~ 1700     환승홀 밑의 선로. 불 켜진 계단의 발치와 낡은 타일, 열차 위를 지나는 정비 통로
#     1700 ~ 2560     콘크리트 굴. 열차가 처음 서는 데이고 선로의 문이 끝을 막는다
#     2560 ~ 3600     물이 새는 벽돌 굴. 그을음이 물에 씻긴 줄무늬, 이끼, 고인 물
#     3600 ~ 4500     무너지지 않게 강재 틀과 널로 받친 굴
#     4500 ~ 5000     첫째 정비 다리와 벽 속으로 난 쇠문
#     5000 ~ 5870     옆으로 갈라지는 선로. 아치 둘 너머에 버려진 객차가 서 있다
#     5870 ~ 6900     둘째 정비 다리, 불 켜진 환기 틈, 굴의 물을 빼는 굵은 관
#     6900 ~ 8300     문을 닫은 7호선의 역. 열차가 도로 붙잡혀 서는 데다
#     8300 ~ 9150     붉은 비상등 하나만 켜진 굴과 벽돌로 막은 옆 굴
#     9150 ~ 10120    셋째 정비 다리부터 시설이 새로 붙인 벽판과 케이블 선반
#     10120 ~ 10640   벽을 파고 들인 자재 홈. 케이블 통과 상자와 크레인
#     10640 ~ 11000   줄이 가장 굵어진 벽. 셔터가 끝을 막는다
#     11000 ~ 12600   하역장
#     12600 ~ 13400   문 안쪽의 통로
#
# 게임과 맞물리는 자리는 배치 자료(MapsSubway 의 _subway_line)와 CutLine, CutGate, CutShutter, CutTrain 의 상수에서 읽는다. 바닥은 y = 420 이다.
#     python tools/bake/bake.py shoot cut_0 --res 0.5 --spp 0.3
#     python tools/bake/bake.py view cut_0 <그림.jpg> --cam "640,260;1700,260;2440,260" --zoom 0.625

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Rail: GDScript = preload("res://tools/bake/parts/Rail.gd")
const Train: GDScript = preload("res://tools/bake/parts/Train.gd")
const ExitParts: GDScript = preload("res://tools/bake/parts/Exit.gd")
const PowerParts: GDScript = preload("res://tools/bake/parts/Power.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const Store: GDScript = preload("res://tools/bake/parts/Store.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")

const X0: float = -200.0
const X1: float = 13400.0
const GROUND: float = 420.0       # 바닥과 침목의 윗면
const NEAR: float = 840.0         # 천장의 앞 끝
const TRACK_Z: float = 6.0        # 선로의 가운데. 레일 둘이 -18 과 30 에 놓인다
const LANE: Vector2 = Vector2(-36.0, 48.0)      # 열차의 차체가 지나는 깊이(Train.WIDE)
const ROOF: float = 130.0         # 바닥에서 열차의 지붕까지(CutTrain.TALL)
const SLAB: float = 58.0          # 선로를 얹은 콘크리트 바닥의 앞면
const PIT: float = 452.0          # 선로를 걷어 낸 자리의 바닥. 물이 고여 있다
const HITHER: float = 500.0       # 앞쪽 바닥의 끝. 화면 아래로 벗어난 자리다
const FACE: float = -58.0         # 문을 품은 벽기둥의 앞면. 문짝의 뒤 끝(-56)이 여기에 닿는다
const GUIDE: float = -40.0        # 문짝을 양옆에서 무는 홈 기둥의 앞 끝. 차체의 옆구리에서 4 떨어져 있다

const HALL_Z: float = -176.0      # 들머리의 뒷벽
const CEIL: float = -120.0        # 들머리의 천장
const COVE: float = 74.0
const BEAD: float = 66.0          # 타일이 끝나고 콘크리트가 시작하는 높이
const BORE: float = -76.0         # 굴의 벽
const VAULT: float = -140.0       # 굴의 천장
const ROUND: float = 180.0        # 굴의 벽이 천장으로 굽는 반지름. 요원의 줄에서는 천장이 y -107 이라 그 밑의 케이블(-88)이 콘크리트에 묻히지 않는다
const LID: float = -300.0         # 넓은 데의 천장. 화면에 들어오지 않는 높이다
const DEEP_Z: float = -430.0      # 하역장의 뒷벽
const STATION: float = -330.0     # 문을 닫은 역의 벽
const PLAT: float = 385.0         # 그 승강장의 윗면과 앞 끝
const PLAT_Z: float = -96.0
const CORR_Z: float = -112.0      # 문 안쪽 통로의 벽

const MOUTH: float = 1700.0       # 굴의 입구
const PORTAL: float = CutLine.PORTAL
const DOOR: float = CutLine.DOOR
const GATE: float = CutLine.GATE
const WING: float = 62.0          # 문을 품은 벽기둥의 반 폭
const LINTEL: float = 20.0        # 문 위를 건너는 벽이 문짝의 반 두께보다 양옆으로 넓은 만큼
const WIDE: Vector2 = Vector2(6900.0, 8300.0)      # 역이 있던 자리
const BAY: Rect2 = Rect2(10140.0, 88.0, 480.0, 332.0)      # 새 벽을 파고 들인 자재 홈
const STAGE: float = 15500.0      # 열차를 짓는 자리. 방의 어디에서도 보이지 않는다
const CARS: Array = [["train_head", 0.0, 180.0], ["train_a", 400.0, 160.0], ["train_b", 700.0, 160.0]]      # 그림 이름, STAGE 에서 잰 가운데, 길이
const HOOK: float = 271.0         # 매단 발판의 봉이 걸린 높이. 열차의 지붕보다 19 위다

const TILE_TINT: Color = Color(0.40, 0.395, 0.355)
const NAVY: Color = Color(0.060, 0.110, 0.150)
const ENAMEL: Color = Color(0.36, 0.355, 0.33)
const SLEEPER: Color = Color(0.250, 0.222, 0.190)   # 쇳가루가 앉은 콘크리트 침목
const BRICKS: Color = Color(0.150, 0.112, 0.092)    # 그을린 벽돌
const LINER: Color = Color(0.150, 0.158, 0.165)     # 시설이 새로 붙인 벽판
const COLD: Color = Color(0.86, 0.95, 1.0)          # 새 등의 빛
const RED: Color = Color(1.0, 0.10, 0.045)          # 비상등
const BLACK: Color = Color(0.020, 0.020, 0.022)     # 새 케이블의 겉

# 빛 묶음(비트)
enum G { LAMP = 1, SIDE = 2, STAIR = 4, FILL = 8, NEW = 16, RED = 32, DEEP = 64, DOOR = 128, TRAIN = 256, GUIDE = 512, L0 = 1024, L1 = 2048, L2 = 4096, L3 = 8192, L4 = 16384 }
const BULBS: int = G.L0 | G.L1 | G.L2 | G.L3 | G.L4      # 하역장과 통로의 천장에 매단 등 다섯. VEIL이 켜고 끈다
const HUE: Color = Color(0.86, 0.97, 1.0)                 # 그 등의 빛. 흰빛에 하늘색이 조금 섞였다
const BULB_POWER: Array = [500.0, 460.0, 300.0, 230.0, 120.0]      # 벽이나 문틀에 가까운 등일수록 약하다. 그러지 않으면 가까운 면이 하얗게 날아간다

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var rl: RefCounted = null
var ex: RefCounted = null
var pw: RefCounted = null
var co: RefCounted = null
var so: RefCounted = null
var wa: RefCounted = null
var dev: RefCounted = null
var map: Dictionary = MapData.room("route_subway", 1)
var placed: Array[String] = []
var hung: Array = []             # 매단 발판의 판과 봉. rig() 의 moves 로 넘긴다
var floors: Array[int] = []      # 왼쪽부터 적은 바닥 덩어리들
var airs: Array = []             # 벽등의 둘레에 번지는 빛. 게임이 배경을 가라앉히면 유리까지 어두워지므로, 가라앉지 않는 이 빛이 등이 켜져 있음을 알린다
var lids := PackedInt32Array()      # 굴의 천장을 이루는 평평한 판들의 번호(_brow)

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF & ~(G.TRAIN | BULBS), "fog_lights": G.SIDE | G.DEEP,
		"again": {"x": [DOOR - 330.0, X1], "lights": BULBS, "scale": 0.78},
		"fog": 0.00042, "fog_g": 0.42, "amb": Vector4(0.0030, 0.0046, 0.0074, 0.022),
		"fog_tint": Vector4(0.86, 0.94, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.35, 0.6),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.1, "spp": 96, "lens": 2.0, "focus": -400.0},
		"mid": {"scale": 1.0, "spp": 96, "lens": 1.0, "focus": -160.0},
		"near": {"scale": 1.2, "spp": 80, "near": 140.0},      # 굽은 천장과 뼈대가 z 110 까지 나온다. 첫 광선이 그보다 앞에서 떠나야 천장과 만나는 줄에 틈이 서지 않는다
		"rush": {"scale": 0.76, "spp": 80, "near": 140.0},      # 열차가 가장 빠르게 지나가는 구간
		"over": {"scale": 1.2, "spp": 80, "near": 840.0},       # 문 위의 벽. 케이블의 빛과 문짝과 요원보다 앞에 그린다. 옆면을 볼 때 앞쪽 천장에 가리는 데까지 담기지 않게 광선을 천장의 앞 끝에서 떠나보낸다
		"lit": {"scale": 1.2, "spp": 96, "lights": 0xFFFF & ~G.TRAIN, "lit": true},      # 켜진 등의 유리. 등이 켜진 모습에만 있다
		"train": {"scale": 1.5, "spp": 128, "lights": G.TRAIN, "fog": 0.0},
		"roof": {"scale": 0.14, "spp": 64, "near": 940.0},
		"hither": {"scale": 0.24, "spp": 64, "near": 600.0, "lens": 3.0, "focus": 0.0},
		"edge": {"scale": 0.7, "spp": 64, "near": 600.0},
		"apron": {"scale": 0.6, "spp": 80, "near": 600.0, "lens": 1.0, "focus": 40.0},      # 하역장의 앞 바닥. 이음매와 자국이 읽혀야 한다
		"pit": {"scale": 0.5, "spp": 64, "near": 600.0, "lens": 2.0, "focus": 60.0},      # 구덩이에 놓인 것. 눈앞을 가장 빠르게 지나간다
	}

# 벽등의 둘레에 번지는 빛과, 하역장의 켜진 등에서 내려오는 빛줄기. 뒤의 것은 등이 켜진 모습에만 있다
func beams() -> Array:
	var out: Array = airs.map(func(e: Dictionary) -> Dictionary: return e.merged({"scale": 0.9, "order": [[(e["from"] as Vector3).z + 14.0, 1.0]]}, true))      # 유리보다 앞에 얹는다
	for i in CutLine.LAMPS.size():
		var at := Vector3(CutLine.LAMPS[i], CutLine.LAMP_Y + 6.0, 0.0)
		out.append({"name": "bulb%d" % i, "from": at, "to": at + Vector3(0.0, 330.0, 0.0), "wide": 40.0, "fog_lights": G.L0 << i, "order": [[0.0, 1.0]], "lit": true})
	return out

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, PIT, SLAB], "moves": hung, "floors": {"over": 3},
		"bulbs": {"x": CutLine.LAMPS, "from": DOOR - 320.0, "ramp": 260.0, "reach": 300.0},
		"loose": CARS.map(func(e: Array) -> String: return str(e[0])) + ["train_step"], "track": Train.rails_of(TRACK_Z, ROOF, CARS + [["train_step", 0.0, CutTrain.STAIR.x]])}

func spots() -> Dictionary:
	var out: Dictionary = {}
	for m in hung:
		out[str(m["sprite"])] = {"at": m["at"], "moves": [[0.0, 0.0]]}
	var trip: Array = []      # 열차가 화면의 어디에 있을 때 보이는가. 왼쪽 끝부터 오른쪽 끝까지다
	for i in 35:
		trip.append(X0 + 400.0 * float(i))
	for e in CARS + [["train_step", 1000.0, CutTrain.STAIR.x]]:
		var x: float = STAGE + float(e[1])
		out[str(e[0])] = {"at": [x, GROUND], "moves": trip.map(func(to: float) -> Array: return [to - x, 0.0])}
	return out

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	rl = Rail.new(kit)
	ex = ExitParts.new(kit)
	pw = PowerParts.new(kit)
	co = Cool.new(kit)
	so = Store.new(kit)
	wa = Water.new(kit)
	dev = Devices.new(kit)
	_floor()
	_roof()
	_hall()
	_first()
	_leak()
	_shored()
	_branch()
	_drained()
	_drain()
	_station()
	_sealed()
	_fitted()
	_bay()
	_yard()
	_apron()
	_inside()
	_doors()
	_cables()
	_fills()
	_train()

# 지을 자리를 고른다. 빠르게 지나가는 구간의 벽은 화질을 낮춘 자리에 담는다
func _in(zone: String) -> void:
	k.zone = zone

func rough(tint: float = 1.0, seed_: int = 41) -> Dictionary:
	return rl.skin(Parts.CONC_DARK * tint, Vector4(130.0, 96.0, 0.9, 0.7), seed_)

# 굴의 콘크리트 벽
func seg(tint: float = 1.0, seed_: int = 43) -> Dictionary:
	return rl.skin(Parts.CONC_DARK * 0.8 * tint, Vector4(212.0, 118.0, 0.9, 0.6), seed_)

func tile(gone: float, tone: float = 1.0) -> Dictionary:
	return rl.skin(TILE_TINT * tone, Vector4(0.0, 0.0, 0.9, gone))

func brick(tone: float = 1.0) -> Dictionary:
	return rl.skin(BRICKS * tone, Vector4(0.0, 0.0, 0.9, 0.7), 47)

# 화면에는 보이지 않고 빛만 막는 벽
func dark(lo: Vector3, hi: Vector3) -> void:
	k.unseen()
	k.block(lo, hi, Kit.M.CONCRETE, rough(0.8))
	k.unfold()

# 배치 자료에서 윗면이 top 이고 x 를 품은 발판
func deck(x: float, top: float) -> Vector3:
	for d in st.decks(map):
		if x > d.x and x < d.y and is_equal_approx(d.z, top):
			return d
	push_error("cut_0: 발판이 없다 %s %s" % [x, top])
	return Vector3.ZERO

# ── 바닥과 선로 ───────────────────────────────────────────

# [왼쪽, 오른쪽, 뒤 끝, 밝기, 이음매의 간격, 씨앗, 자리]
const SECTIONS: Array = [
	[X0, MOUTH, HALL_Z, 0.78, 150.0, 14, "near"], [MOUTH, PORTAL, BORE, 0.70, 190.0, 15, "near"], [PORTAL, 3620.0, BORE, 0.54, 130.0, 16, "near"],
	[3620.0, 5000.0, BORE, 0.62, 190.0, 17, "rush"], [5000.0, 5870.0, BORE, 0.66, 190.0, 18, "rush"], [5870.0, WIDE.x, BORE, 0.62, 170.0, 19, "rush"],
	[WIDE.x, WIDE.y, PLAT_Z - 16.0, 0.72, 150.0, 20, "near"], [WIDE.y, 9150.0, BORE, 0.56, 190.0, 21, "rush"], [9150.0, DOOR, BORE, 0.74, 220.0, 22, "rush"],
	[DOOR, CutLine.DOCK_END, DEEP_Z, 0.94, 240.0, 24, "near"], [CutLine.DOCK_END, GATE, DEEP_Z, 0.94, 240.0, 24, "near"], [GATE, X1, CORR_Z, 0.94, 240.0, 24, "near"],
]
const DAMP: float = 0.34          # 하역장의 바닥이 젖은 정도

func _floor() -> void:
	for e in SECTIONS:
		var a: float = float(e[0])
		var b: float = float(e[1])
		_in(str(e[6]))
		floors.append(k.mass(Vector3(a, GROUND, float(e[2]) - 6.0), Vector3(b, PIT + 2.0, SLAB), {"sides": "t", "look": "floor", "tol": 6.5, "with": floors[-1] if not floors.is_empty() else -1}))
		# 하역장은 사람과 짐차가 늘 다니던 바닥이라 먼지가 앉지 않는다. 굴의 콘크리트에는 먼지가 앉아 자국이 묻힌다
		var trod: bool = a >= DOOR
		k.block(Vector3(a, GROUND, float(e[2]) - 6.0), Vector3(b, PIT + 2.0, SLAB - 1.0), Kit.M.FLOOR if trod else Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * float(e[3]), "b": Vector4(float(e[4]), DAMP, 0.0, 0.0) if trod else Vector4(float(e[4]), 0.0, 0.9, 0.7), "seed": int(e[5]), "takes": true})
		k.block(Vector3(a, GROUND - 0.1, SLAB - 5.0), Vector3(b, GROUND + 3.4, SLAB), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.62, "wear": 0.8, "r": 1.4, "b": Vector4(0.0, 0.0, 0.7, 0.6), "seed": 23})
		if a < CutLine.DOCK:
			_rails(a, minf(b, CutLine.DOCK - 12.0), int(e[5]))
		k.close()
	# 앞쪽. 굴에서는 선로를 걷어 낸 구덩이에 물이 고여 있고, 하역장에서는 바닥이 앞으로 이어진다(_apron)
	# 구덩이의 바닥은 하역장의 바닥 밑으로 조금 들어간다. 거칠게 굽는 그림이라 끝을 맞대면 가장자리가 흐려져 그 사이로 빈 데가 비친다
	_in("hither")
	k.solid(Vector3(X0, PIT, SLAB - 4.0), Vector3(DOOR + 30.0, PIT + 6.0, HITHER), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.34, "b": Vector4(170.0, 0.0, 0.9, 0.8), "seed": 19, "takes": true}, {"sides": "t", "look": "across"})
	# 하역장 앞 바닥의 왼쪽 끝. 거친 그림끼리 모서리를 맞대면 번진 가장자리가 서로를 덮어 바닥이 깊이마다 썰리므로, 이 면만 촘촘하게 굽는다
	_in("edge")
	k.solid(Vector3(DOOR - 0.5, GROUND - 1.2, SLAB - 1.0), Vector3(DOOR, PIT, HITHER), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.72, "b": Vector4(240.0, 0.0, 0.9, 0.6), "seed": 24, "takes": true}, {"sides": "l", "tol": 0.4})
	_in("hither")
	var d := RandomNumberGenerator.new()
	d.seed = 5
	var x: float = 120.0
	while x < DOOR - 300.0:      # 고인 물. 물이 새는 굴에서는 거의 이어져 있다
		var wet: bool = x > PORTAL and x < 3700.0
		var half: float = d.randf_range(220.0, 340.0) if wet else d.randf_range(150.0, 300.0)
		k.mark(Kit.K.POOL, Vector3(x, PIT, d.randf_range(150.0, 220.0)), Vector2(half, d.randf_range(52.0, 78.0)), Kit.F.TOP, Color.BLACK, 1.0)
		x += half + (d.randf_range(180.0, 260.0) if wet else d.randf_range(360.0, 760.0))
	_in("near")

# 바닥에 묻은 침목과 그 위의 레일. 열려 있는 바닥 덩어리의 윗면에 함께 담는다. 침목의 윗면이 바닥과 같아서 어디를 밟아도 발이 뜨지 않는다
func _rails(a: float, b: float, seed_: int) -> void:
	var d := RandomNumberGenerator.new()
	d.seed = seed_
	var x: float = a + 9.6
	while x < b - 4.0:
		var tone: float = d.randf_range(0.78, 1.16)
		for s in [-1.0, 1.0]:
			k.put(Kit.S.BOX, Vector3(x, GROUND + 2.2, TRACK_Z + 24.1 * float(s)), Vector3(4.6, 2.7, 13.0), Kit.M.CONCRETE, {"tint": SLEEPER * tone, "r": 0.5, "wear": 0.6, "b": Vector4(0.0, 0.0, 0.8, 0.5)})
		x += 19.2
	for s in [-1.0, 1.0]:
		var rz: float = TRACK_Z + 24.1 * float(s)
		rl._rail(a, b, GROUND, rz, true)
		k.put(Kit.S.BOLTS, Vector3((a + b) * 0.5, GROUND - 1.5, rz), Vector3((b - a) * 0.5, 4.2, 1.0), Kit.M.RUST, {"rot": Vector3(90.0, 0.0, 0.0), "tint": rl.RUSTY, "a": Vector4(9.6, 7.0, 1.0, 0.0)})
		k.mark(Kit.K.SCUFF, Vector3((a + b) * 0.5, GROUND, rz), Vector2((b - a) * 0.5, 13.0), Kit.F.TOP, Color(0.070, 0.046, 0.030), 0.5)

# ── 천장 ──────────────────────────────────────────────────

func _roof() -> void:
	_in("roof")
	k.solid(Vector3(X0, CEIL - 5.0, HALL_Z + COVE), Vector3(MOUTH - 22.0, CEIL, NEAR), Kit.M.CONCRETE, rough(0.8), {"sides": "b"})      # 굴 입구의 뼈대에 닿는 데까지다
	for e in [40.0, 560.0, 1010.0, 1390.0]:
		k.solid(Vector3(float(e) - 13.0, CEIL, HALL_Z), Vector3(float(e) + 13.0, CEIL + 25.0, NEAR), Kit.M.CONCRETE, rough(0.7), {"sides": "lrb"})
	# 문 위를 건너는 벽에 닿는 데까지 잇는다. 벽기둥에서 끝내면 요원이 뛰어 화면이 올라갈 때 그 사이로 검은 틈이 보인다
	for e in [[MOUTH, WIDE.x, BORE + ROUND], [WIDE.y, DOOR - CutShutter.THICK * 0.5 - LINTEL, BORE + ROUND], [GATE + CutGate.THICK * 0.5 + LINTEL, X1, CORR_Z + 60.0]]:
		var tall: bool = float(e[0]) > GATE      # 하역장의 천장은 통로보다 높아서, 화면이 올라가면 통로 천장의 왼쪽 끝이 보인다
		lids.append(k.solid(Vector3(float(e[0]), LID if tall else VAULT - 5.0, float(e[2])), Vector3(float(e[1]), VAULT, NEAR), Kit.M.CONCRETE, seg(0.8), {"sides": "lb" if tall else "b"}))
	for x in SETS:      # 강재 틀은 천장에서도 보로 이어진다
		k.solid(Vector3(float(x) - 6.0, VAULT, BORE + ROUND), Vector3(float(x) + 6.0, VAULT + 14.0, NEAR), Kit.M.RUST, {"tint": rl.RUSTY * 0.7, "wear": 0.8}, {"sides": "lrb"})
	_in("near")
	rl.haunch(X0, MOUTH - 22.0, CEIL, HALL_Z, COVE, {"tint": Parts.CONC_DARK * 0.72})

# 굴의 굽은 천장 한 토막
func _vault(x0: float, x1: float, o: Dictionary) -> void:
	rl.haunch(x0, x1, VAULT, BORE, ROUND, o)

# 굴의 벽에 붙은 작업등 하나. pool 은 그 등이 벽과 선로에 넓게 번지는 빛의 세기다
func _wall_lamp(at: Vector3, power: float, feed: float, pool: float, col: Color = Color.BLACK, r: float = 9.0) -> void:
	var tone: Color = rl.AMBER if col == Color.BLACK else col
	var group: int = G.NEW if tone == COLD else G.LAMP
	k.card(at.z + r * 0.7)      # 유리와 그것을 싼 쇠망을 한 그림에 담는다. 나누면 배경을 가라앉힐 때 앞으로 나온 쇠망만 밝은 줄로 남는다
	rl.bulkhead(at, r, power, feed, {"group": group, "col": tone, "glow": airs})
	k.uncard()
	_pool(at, tone, pool)

# 벽에 붙은 등은 벽까지의 거리가 몇 px 라서 제 둘레만 동그랗게 밝힌다. 맞은편 벽에서 되비친 빛 몫으로 앞에서 벽을 넓게 비춘다.
# 이것이 없으면 등과 등 사이가 한 가지 밝기로 이어져 빨리 달릴 때 지나가는 것이 보이지 않는다.
# 벽등과 다른 빛 묶음에 둔다. 같은 묶음이면 벽등의 번진 빛을 구울 때 허공에 뜬 이 빛의 자리까지 뿌옇게 빛난다.
func _pool(at: Vector3, col: Color, power: float) -> void:
	k.rect_light(Vector3(at.x, at.y + 16.0, at.z + 150.0), Vector3(14.0, 0.0, 0.0), Vector3(0.0, 14.0, 0.0), Vector3(0.0, 0.26, -0.965).normalized(), col, power, 34.0, 76.0, G.FILL)

# 문을 품은 벽기둥 위에서도 굽은 천장을 문 위의 벽까지 잇는다. 기둥의 앞면보다 앞으로 나온 몫만 짓는다
func _over_pier(x0: float, x1: float, o: Dictionary) -> void:
	rl.haunch(x0, x1, VAULT, BORE, ROUND, o.merged({"from": FACE - BORE}))

# 굴의 단면을 받치는 콘크리트 뼈대. 천장에서도 보로 이어진다. cap 은 굽은 천장이 끝나면 잘린 끝이 보는 쪽이다.
# 보는 천장의 밑면에서 시작한다. 천장 속으로 묻으면 두 면의 앞뒤가 깊이마다 갈려 천장이 스무 토막 넘게 썰린다.
# 굴의 입구에서는 들머리의 천장이 더 낮으므로 보의 밑면을 그 높이에 맞추고 왼쪽 면은 짓지 않는다.
func _rib(x: float, half: float, thick: float, cap: int = 0) -> void:
	rl.rib(x, VAULT, GROUND, BORE, {"half": half, "thick": thick, "r": ROUND - thick, "z1": BORE + ROUND + 6.0, "tint": Parts.CONC_DARK * 0.8, "cap": cap})
	var was: String = k.zone
	_in("roof")
	k.solid(Vector3(x - half, VAULT, BORE + ROUND), Vector3(x + half, CEIL if x == MOUTH else VAULT + thick, NEAR), Kit.M.CONCRETE, rough(0.7), {"sides": "rb" if x == MOUTH else "lrb"})
	_in(was)

# ── 환승홀 밑의 선로 ─────────────────────────────────────────

func _hall() -> void:
	_in("near")
	var hole := Rect2(82.0, 258.0, 136.0, GROUND - 258.0)
	k.mass(Vector3(X0, BEAD, HALL_Z - 40.0), Vector3(MOUTH, GROUND, HALL_Z), {"sides": "", "hollow": true})
	for e in [[X0, BEAD, hole.position.x, GROUND], [hole.position.x, BEAD, hole.end.x, hole.position.y], [hole.end.x, BEAD, 330.0, GROUND]]:
		k.block(Vector3(float(e[0]), float(e[1]), HALL_Z - 40.0), Vector3(float(e[2]), float(e[3]), HALL_Z), Kit.M.TILE, tile(0.34, 0.94))
	k.block(Vector3(330.0, BEAD, HALL_Z - 40.0), Vector3(610.0, GROUND, HALL_Z), Kit.M.TILE, tile(0.66, 0.84))
	k.block(Vector3(610.0, BEAD, HALL_Z - 40.0), Vector3(930.0, GROUND, HALL_Z), Kit.M.TILE, tile(0.88, 0.76))
	k.block(Vector3(930.0, BEAD, HALL_Z - 40.0), Vector3(MOUTH, GROUND, HALL_Z), Kit.M.CONCRETE, rough(0.80))
	k.close()
	rl.wall_with(X0, MOUTH, CEIL - 20.0, BEAD, HALL_Z, Kit.M.CONCRETE, rough(0.8), [], 40.0)
	k.solid(Vector3(X0, BEAD - 10.0, HALL_Z), Vector3(930.0, BEAD + 2.0, HALL_Z + 9.0), Kit.M.CONCRETE, {"tint": Color(0.090, 0.086, 0.078), "wear": 0.6, "r": 1.6, "b": Vector4(0.0, 0.0, 1.0, 0.8), "takes": true})
	_descent(hole)
	_walkway()
	_stock()
	_plate("no_entry", Vector3(306.0, 214.0, HALL_Z + 2.6), Vector2(70.0, 15.0), 18.0, NAVY * 0.9, Color(0.46, 0.45, 0.41))
	_plate("unmanned", Vector3(306.0, 244.0, HALL_Z + 2.6), Vector2(56.0, 11.0), 13.0, ENAMEL, Color(0.10, 0.030, 0.022))
	rl.shade_lamp(Vector3(352.0, 76.0, -96.0), 12.0, 900.0, 76.0 - CEIL, {"group": G.LAMP, "rope": true, "inner": 46.0, "outer": 80.0})
	rl.shade_lamp(Vector3(1128.0, 84.0, -96.0), 12.0, 760.0, 84.0 - CEIL, {"group": G.LAMP, "rope": true, "inner": 46.0, "outer": 80.0})
	for e in [[430.0, 200.0, 26.0, 150.0], [760.0, 170.0, 34.0, 110.0], [1290.0, 210.0, 24.0, 140.0], [1590.0, 190.0, 40.0, 120.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + 10.0, HALL_Z), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.060, 0.050, 0.036), 0.75, Vector4(8.0, 0.35, 0.0, 0.0))
	for e in [[330.0, -104.0, 66.0, 20.0], [980.0, -110.0, 90.0, 26.0], [1470.0, -96.0, 70.0, 18.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	k.mark(Kit.K.SCUFF, Vector3(1200.0, GROUND, 4.0), Vector2(1200.0, 10.0), Kit.F.TOP, Color(0.10, 0.095, 0.085), 0.35)

# 정비 통로 밑에 부려 둔 선로 자재. 벽에 붙어 있어 선로를 막지 않고, 통로의 밑면보다 한참 낮다
func _stock() -> void:
	for e in [[0, -150.0, 0], [0, -137.0, 0], [0, -124.0, 0], [1, -144.0, 1], [1, -131.0, 1]]:      # 갈아 끼울 레일
		var y: float = GROUND - 6.4 - 12.8 * float(e[0])
		p.beam(Vector3(996.0 + 5.0 * float(e[2]), y, float(e[1])), Vector3(1252.0 - 9.0 * float(e[2]), y, float(e[1])), 4.6, 6.0, rl.RUSTY * 1.1, 0.8)
	for x in [1040.0, 1190.0]:
		k.block(Vector3(float(x) - 5.0, GROUND - 27.0, -156.0), Vector3(float(x) + 5.0, GROUND, -114.0), Kit.M.BOARD, {"tint": rl.WOOD * 0.5, "r": 0.5, "wear": 0.6, "b": Vector4(0.0, 0.8, 0.0, 0.0)})
	var d := RandomNumberGenerator.new()
	d.seed = 12
	for j in 4:      # 헌 나무 침목
		for i in 3 - j / 2:
			var x: float = 700.0 + 7.0 * float(j) + d.randf_range(-3.0, 3.0)
			k.block(Vector3(x, GROUND - 11.0 * float(j + 1), -166.0 + 19.0 * float(i) + 4.0 * float(j)), Vector3(x + 104.0 + d.randf_range(-4.0, 4.0), GROUND - 11.0 * float(j) - 0.6, -149.0 + 19.0 * float(i) + 4.0 * float(j)), Kit.M.BOARD, {"tint": rl.WOOD * d.randf_range(0.34, 0.56), "r": 0.8, "wear": 0.7, "b": Vector4(0.0, 0.8, 0.4, 0.2)})
	# 궤도 손수레
	k.card(-104.0)
	p.plate(Vector3(1330.0, GROUND - 25.0, -150.0), Vector3(1428.0, GROUND - 19.0, -104.0), Color(0.115, 0.086, 0.044), 0.65)
	for x in [1346.0, 1412.0]:
		rl.disc(Vector3(float(x), GROUND - 10.0, -107.0), 9.6, 2.4, Kit.M.RUST, {"tint": Color(0.090, 0.074, 0.060)})
	k.uncard()
	p.cabinet(Vector3(1352.0, GROUND - 47.0, -142.0), Vector3(1396.0, GROUND - 25.0, -112.0), Color(0.086, 0.100, 0.104))

# 환승홀에서 내려온 계단의 발치. 요원이 여기서 선로로 내려섰다. 위의 불빛이 단을 타고 내려온다
func _descent(r: Rect2) -> void:
	const N: int = 13
	const RISE: float = 6.0
	const TREAD: float = 12.0
	var far: float = HALL_Z - TREAD * float(N)
	var a: float = r.position.x
	var b: float = r.end.x
	k.slope(a, b, [[GROUND - RISE * float(N), far], [GROUND, HALL_Z]])
	for i in N:
		k.block(Vector3(a, GROUND - RISE * float(i + 1), far - 20.0), Vector3(b, GROUND - RISE * float(i) + 1.0, HALL_Z - TREAD * float(i)), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 1.1, "r": 0.5, "wear": 0.8, "seed": 31 + i, "b": Vector4(0.0, 0.0, 0.8, 0.5)})
	k.unfold()
	var back: float = far - 110.0
	k.solid(Vector3(a - 60.0, GROUND - RISE * float(N), back - 10.0), Vector3(b + 60.0, GROUND - RISE * float(N) + 8.0, far), Kit.M.CONCRETE, rough(0.9), {"sides": "t"})
	k.solid(Vector3(a - 60.0, 40.0, back - 20.0), Vector3(b + 60.0, GROUND, back), Kit.M.TILE, tile(0.22, 1.0), {"sides": ""})
	k.solid(Vector3(a - 24.0, 40.0, back), Vector3(a, GROUND, HALL_Z - 1.0), Kit.M.TILE, tile(0.30, 0.94), {"sides": "r"})
	k.solid(Vector3(b, 40.0, back), Vector3(b + 24.0, GROUND, HALL_Z - 1.0), Kit.M.TILE, tile(0.30, 0.94), {"sides": "l"})
	dark(Vector3(a - 60.0, 30.0, back - 20.0), Vector3(b + 60.0, 44.0, HALL_Z - 40.0))
	rl.dull(Vector3(b - 5.0, GROUND - 32.0, HALL_Z - 6.0), Vector3(b - 5.0, GROUND - RISE * float(N) - 32.0, far), 1.4)
	k.rect_light(Vector3((a + b) * 0.5, 150.0, back + 60.0), Vector3(40.0, 0.0, 0.0), Vector3(0.0, 0.0, 14.0), Vector3(0.06, 0.62, 0.78).normalized(), rl.AMBER, 300.0, 44.0, 78.0, G.STAIR)
	# 문틀
	for x in [a - 9.0, b]:
		k.solid(Vector3(float(x), r.position.y - 9.0, HALL_Z), Vector3(float(x) + 9.0, GROUND, HALL_Z + 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.9, "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6), "takes": true}, {"sides": "lr"})
	k.solid(Vector3(a, r.position.y - 9.0, HALL_Z), Vector3(b, r.position.y, HALL_Z + 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.9, "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6), "takes": true})

# 달리는 열차의 바로 위를 지나는 정비 통로와, 거기로 오르는 매단 발판 둘
func _walkway() -> void:
	var d: Vector3 = deck(1000.0, 258.0)
	rl.shelf(d.x, d.y, d.z, HALL_Z, 6.4, {"feet": [604.0, 748.0, 902.0, 1066.0, 1204.0, 1352.0, 1538.0], "rail": 30.0})
	var low: Vector3 = deck(470.0, 336.0)
	for x in [low.x + 6.0, low.y - 6.0]:
		_bracket(float(x), HALL_Z)
	_hang(0, low)
	# 통로의 오른쪽 끝 밑에 있는 발판은 통로의 밑면에 매단다
	var under: Vector3 = deck(1450.0, 336.0)
	for x in [under.x + 6.0, under.y - 6.0]:
		k.card(2.0)
		p.plate(Vector3(float(x) - 3.0, d.z + 6.0, -5.0), Vector3(float(x) + 3.0, HOOK + 3.0, 1.0), rl.DARK, 0.6)
		rl.disc(Vector3(float(x), HOOK, 1.0), 4.0, 1.6, Kit.M.PAINT, {"tint": rl.DARK * 1.5, "wear": 0.6})
		k.uncard()
	_hang(1, under)

# 벽에서 요원의 줄까지 뻗은 팔. 끝에 봉이 걸리는 고리가 달렸다. 밑의 버팀대도 열차의 지붕보다 높다
func _bracket(x: float, wall: float) -> void:
	var was: int = k._p.size()
	p.plate(Vector3(x - 5.0, HOOK - 6.0, wall), Vector3(x + 5.0, HOOK + 62.0, wall + 2.4), rl.DARK, 0.6)
	rl.bar(Vector3(x, HOOK - 1.0, wall), Vector3(x, HOOK - 1.0, 4.0), 1.8, 2.6, rl.DARK)
	rl.bar(Vector3(x, HOOK + 56.0, wall + 1.0), Vector3(x, HOOK + 1.0, FACE - 8.0), 1.5, 1.8, rl.DARK)
	rl.settle(was)
	k.card(2.0)
	rl.disc(Vector3(x, HOOK, 0.0), 4.0, 2.0, Kit.M.PAINT, {"tint": rl.DARK * 1.5, "wear": 0.6})
	k.uncard()

# 흔들리는 몫. 열차가 오면 앞머리에 떠밀려 지붕 위로 젖혀진다. 봉은 걸린 자리가 원점이고 판은 윗면의 가운데가 원점이다
func _hang(i: int, s: Vector3) -> void:
	var keep: int = k.kind
	k.kind = Kit.MOVER
	var id: String = "step_%d" % i
	for j in 2:
		var x: float = [s.x + 6.0, s.y - 6.0][j]
		k.sprite = "%s_%s" % [id, "lr"[j]]
		k.card(2.0)
		rl.bar(Vector3(x, HOOK, 0.0), Vector3(x, s.z + 2.0, 0.0), 1.5, 1.5, rl.DARK * 1.2)
		rl.disc(Vector3(x, HOOK, 1.6), 2.6, 0.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.6})
		k.uncard()
		hung.append({"sprite": k.sprite, "at": [x, HOOK], "hang": id})
	k.sprite = id
	k.mass(Vector3(s.x, s.z, -9.0), Vector3(s.y, s.z + 4.0, 6.4), {"sides": "tb"})
	k.block(Vector3(s.x, s.z, -9.0), Vector3(s.y, s.z + 3.4, 6.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.6, "wear": 0.6})
	rl.lip(s.x, s.y, s.z, 3.6, 6.4)
	k.close()
	hung.append({"sprite": id, "at": [(s.x + s.y) * 0.5, s.z], "hang": id, "rod": s.z - HOOK, "half": (s.y - s.x) * 0.5})
	k.sprite = ""
	k.kind = keep

# 벽에 붙인 법랑 표지판. at 은 앞면의 가운데다. arrow 를 켜면 오른쪽을 가리키는 화살을 끝에 그린다
func _plate(word: String, at: Vector3, half: Vector2, high: float, ground: Color, ink: Color, arrow: bool = false) -> void:
	k.card(at.z)
	k.block(at - Vector3(half.x, half.y, 2.4), at + Vector3(half.x, half.y, 0.0), Kit.M.PAINT, {"tint": ground, "wear": 0.42, "r": 0.6, "b": Vector4(0.5, 0.0, 0.0, 0.3), "takes": true})
	k.letters(word, at - Vector3(13.0 if arrow else 0.0, 0.0, 0.0), high, Kit.F.WALL, ink, 0.88)
	if arrow:
		var c := Vector3(at.x + half.x - 17.0, at.y, at.z)
		k.mark(Kit.K.STRIPE, c - Vector3(2.0, 0.0, 0.0), Vector2(8.0, 1.5), Kit.F.WALL, ink, 0.95)
		for s in [-1.0, 1.0]:
			k.mark(Kit.K.STRIPE, c + Vector3(3.4, 2.9 * float(s), 0.0), Vector2(5.2, 1.5), Kit.F.WALL, ink, 0.95, Vector4.ZERO, -42.0 * float(s))
	k.uncard()

# ── 열차가 처음 서는 굴 ───────────────────────────────────────

func _first() -> void:
	_in("near")
	k.solid(Vector3(MOUTH - 22.0, CEIL - 6.0, HALL_Z), Vector3(MOUTH + 10.0, GROUND, BORE), Kit.M.CONCRETE, seg(0.9), {"sides": "l"})      # 홀의 뒷벽과 굴의 벽 사이를 막는 끝 벽
	rl.wall_with(MOUTH + 10.0, PORTAL - WING, VAULT + ROUND, GROUND, BORE, Kit.M.CONCRETE, seg(), [], 40.0)
	_vault(MOUTH, PORTAL - WING, seg(0.9))
	_over_pier(PORTAL - WING, PORTAL - CutGate.THICK * 0.5 - LINTEL, seg(0.9))
	_rib(MOUTH, 22.0, 17.0, -1)
	_rib(2204.0, 11.0, 14.0)
	rl.cables(MOUTH + 40.0, PORTAL - WING, 100.0, BORE, {"n": 4, "ends": [false, false]})
	_wall_lamp(Vector3(1968.0, 150.0, BORE), 230.0, 46.0, 58.0)
	p.cabinet(Vector3(2326.0, 168.0, BORE), Vector3(2366.0, 232.0, BORE + 15.0), Color(0.082, 0.098, 0.100))
	p.conduit(Vector3(2346.0, 122.0, BORE + 4.0), Vector3(2346.0, 168.0, BORE + 4.0), 2.0, Parts.ZINC * 0.4)
	k.mark(Kit.K.SOOT, Vector3(2100.0, 60.0, BORE), Vector2(420.0, 90.0), Kit.F.WALL, Color(0.012, 0.012, 0.013), 0.5)
	for e in [[1790.0, 150.0, 26.0, 110.0], [2120.0, 200.0, 18.0, 150.0], [2440.0, 170.0, 34.0, 120.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + 20.0, BORE), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.060, 0.050, 0.036), 0.75, Vector4(8.0, 0.35, 0.0, 0.0))

# ── 물이 새는 벽돌 굴 ────────────────────────────────────────

# 오래 새는 굴의 벽은 그을음으로 검고, 물이 흐르는 데만 씻겨 벽돌의 색이 드러난다. 물이 마르는 가장자리에는 석회가 허옇게 앉는다
const WASHED: Array = [[2716.0, 30.0], [2872.0, 54.0], [3052.0, 22.0], [3166.0, 68.0], [3372.0, 36.0], [3530.0, 24.0]]

func _leak() -> void:
	_in("near")
	rl.wall_with(PORTAL + WING, 3600.0, VAULT + ROUND, GROUND, BORE, Kit.M.BRICK, brick(), [], 40.0)
	_over_pier(PORTAL + CutGate.THICK * 0.5 + LINTEL, PORTAL + WING, brick(0.8).merged({"mat": Kit.M.BRICK}))
	_vault(PORTAL + WING, 3600.0, brick(0.8).merged({"mat": Kit.M.BRICK}))
	_rib(3600.0, 16.0, 15.0)
	for i in 5:
		k.mark(Kit.K.SOOT, Vector3(2700.0 + 210.0 * float(i), 130.0, BORE), Vector2(230.0, 190.0), Kit.F.WALL, Color(0.012, 0.012, 0.013), 0.72)
	for e in WASHED:
		var x: float = float(e[0])
		var w: float = float(e[1])
		k.mark(Kit.K.BLEACH, Vector3(x, 230.0, BORE), Vector2(w, 190.0), Kit.F.WALL, Color(0.250, 0.200, 0.160), 0.85, Vector4(w * 0.34, 0.0, 0.0, 0.0))
		k.mark(Kit.K.WET, Vector3(x + w * 0.2, 230.0, BORE), Vector2(w * 0.8, 190.0), Kit.F.WALL, Color.BLACK, 0.9, Vector4(6.0, 0.4, 0.0, 0.0))
		k.mark(Kit.K.BLEACH, Vector3(x - w * 0.8, 150.0, BORE), Vector2(w * 0.5, 110.0), Kit.F.WALL, Color(0.46, 0.45, 0.42), 0.7, Vector4(5.0, 0.0, 0.0, 0.0))
		k.mark(Kit.K.POOL, Vector3(x, GROUND, -50.0), Vector2(w * 1.5, 13.0), Kit.F.TOP, Color.BLACK, 1.0)
	k.mark(Kit.K.MOSS, Vector3(2790.0, 386.0, BORE), Vector2(150.0, 40.0), Kit.F.WALL, Color(0.046, 0.060, 0.028), 0.8, Vector4(1.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.MOSS, Vector3(3240.0, 392.0, BORE), Vector2(190.0, 34.0), Kit.F.WALL, Color(0.046, 0.060, 0.028), 0.8, Vector4(1.0, 0.0, 0.0, 0.0))
	# 새는 물을 받아 바닥의 도랑으로 보내는 양철 홈통. 굴이 새기 시작한 뒤에 덧댄 것이라 비뚤다
	p.plate(Vector3(2868.0, 52.0, BORE), Vector3(3018.0, 58.0, BORE + 11.0), Parts.ZINC * 0.34, 0.6)
	p.conduit(Vector3(3012.0, 56.0, BORE + 6.0), Vector3(3006.0, GROUND - 4.0, BORE + 6.0), 3.4, Parts.ZINC * 0.42)
	# 불룩해진 벽을 앞뒤로 꿰어 죄는 쇠판. 벽이 밀려난 데에만 박았으므로 자리가 고르지 않다
	for e in [[2676.0, 206.0, 13.0], [3108.0, 96.0, 15.0], [3108.0, 214.0, 15.0], [3262.0, 158.0, 13.0], [3516.0, 92.0, 15.0], [3546.0, 218.0, 13.0]]:
		k.card(BORE + 2.6)
		rl.disc(Vector3(float(e[0]), float(e[1]), BORE + 1.6), float(e[2]), 1.4, Kit.M.RUST, {"tint": rl.RUSTY * 0.9})
		rl.disc(Vector3(float(e[0]), float(e[1]), BORE + 3.6), 4.2, 1.8, Kit.M.RUST, {"tint": rl.RUSTY * 1.3})
		k.uncard()
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + 58.0, BORE), Vector2(7.0, 52.0), Kit.F.WALL, Color(0.084, 0.046, 0.026), 0.8, Vector4(5.0, 0.4, 0.0, 0.0))
	_wall_lamp(Vector3(2806.0, 128.0, BORE), 190.0, 40.0, 64.0)
	_wall_lamp(Vector3(3424.0, 136.0, BORE), 120.0, 40.0, 34.0)

# ── 강재로 받친 굴과 첫째 다리 ─────────────────────────────────

# 나중에 덧댄 강재 틀의 자리. 무너질 듯한 데에는 촘촘하고 성한 데에는 없다
const SETS: Array = [3668.0, 3802.0, 4034.0, 4142.0, 4418.0]

func _shored() -> void:
	_in("rush")
	rl.wall_with(3600.0, 5000.0, VAULT + ROUND, GROUND, BORE, Kit.M.CONCRETE, seg(0.9, 44), [], 40.0)
	_vault(3600.0, 5000.0, seg(0.82, 44))
	for x in SETS:
		rl.rib(float(x), VAULT, GROUND, BORE, {"steel": true, "r": ROUND, "z1": BORE + ROUND, "tint": rl.RUSTY * 0.8})
	# 강재 틀에 끼워 흙을 막은 널. 아래쪽은 썩어 빠졌다
	var d := RandomNumberGenerator.new()
	d.seed = 77
	for e in [[SETS[0], SETS[1]], [SETS[2], SETS[3]]]:
		var a: float = float(e[0]) + 7.0
		var b: float = float(e[1]) - 7.0
		k.card(BORE + 7.0)
		var y: float = 44.0
		while y < 392.0:
			var h: float = d.randf_range(15.0, 20.0)
			if d.randf() > 0.10 + 0.22 * y / 400.0:
				k.put(Kit.S.BOX, Vector3((a + b) * 0.5, y + h * 0.5, BORE + 4.0), Vector3((b - a) * 0.5, h * 0.5 - 0.9, 2.4), Kit.M.BOARD, {"rot": Vector3(0.0, 0.0, d.randf_range(-0.7, 0.7)), "tint": rl.WOOD * d.randf_range(0.42, 0.72), "r": 0.6, "wear": 0.6, "b": Vector4(0.0, 1.0, 0.5, 0.3), "takes": true})
			y += h
		k.uncard()
	k.mark(Kit.K.CRACK, Vector3(3920.0, 180.0, BORE), Vector2(110.0, 90.0), Kit.F.WALL, Color.BLACK, 1.0)
	k.mark(Kit.K.CRACK, Vector3(4280.0, 150.0, BORE), Vector2(130.0, 80.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 34.0)
	k.mark(Kit.K.RUN, Vector3(3926.0, 250.0, BORE), Vector2(40.0, 150.0), Kit.F.WALL, Color(0.060, 0.050, 0.036), 0.8, Vector4(8.0, 0.35, 0.0, 0.0))
	_wall_lamp(Vector3(3912.0, 118.0, BORE), 190.0, 40.0, 56.0)
	_bridge(4700.0, [4584.0, 4690.0, 4806.0, 4880.0], 4646.0)
	rl.cables(4460.0, 5000.0, 62.0, BORE, {"n": 3, "ends": [true, false]})

# 굴을 가로질러 벽에서 내민 정비 다리. 벽의 쇠문에서 나와 선다. x 는 발판의 가운데, feet 은 까치발, gate 는 문의 가운데다
func _bridge(x: float, feet: Array, gate: float, cold: bool = false) -> void:
	var d: Vector3 = deck(x, CutLine.HIGH)
	rl.shelf(d.x, d.y, d.z, BORE, 6.4, {"feet": feet, "rail": 32.0, "drop": 40.0})
	if is_nan(gate):
		return
	var iron: Color = Color(0.074, 0.088, 0.090) if not cold else Color(0.120, 0.132, 0.140)
	k.card(BORE + 3.0)
	p.plate(Vector3(gate - 27.0, d.z - 92.0, BORE), Vector3(gate + 27.0, d.z, BORE + 3.0), iron * 0.7, 0.6)
	p.plate(Vector3(gate - 22.0, d.z - 87.0, BORE + 1.0), Vector3(gate + 22.0, d.z, BORE + 4.0), iron, 0.6)
	p.plate(Vector3(gate + 12.0, d.z - 46.0, BORE + 4.0), Vector3(gate + 18.0, d.z - 40.0, BORE + 6.6), Parts.BARE * 0.5, 0.4)
	k.uncard()
	_wall_lamp(Vector3(gate + 58.0, d.z - 66.0, BORE), 150.0, 22.0, 40.0, COLD if cold else rl.AMBER, 8.0)

# ── 옆으로 갈라지는 선로 ──────────────────────────────────────

const ARCHES: Array = [[5178.0, 118.0], [5560.0, 138.0]]      # 옆 굴로 뚫린 아치의 가운데와 반지름. 사이의 벽은 들보(x 5350)의 뒤에 선다
const LEG: float = 176.0
const SIDE_BACK: float = -330.0

func _branch() -> void:
	_in("rush")
	var s: Dictionary = seg(0.95, 45)
	var gaps: Array = []
	for a in ARCHES:
		gaps.append(rl.portal(float(a[0]), GROUND, BORE, float(a[1]), LEG, 44.0, {"skin": s}))
	rl.wall_with(5000.0, 5870.0, VAULT + ROUND, GROUND, BORE, Kit.M.CONCRETE, s, gaps, 44.0)
	_vault(5000.0, 5870.0, seg(0.85, 45))
	_rib(5000.0, 13.0, 15.0)
	# 옆 굴. 녹슨 선로가 오른쪽으로 물러나고, 멀리 있는 불빛이 벽을 스친다
	_in("mid")
	k.solid(Vector3(4900.0, GROUND, SIDE_BACK - 40.0), Vector3(6060.0, GROUND + 10.0, BORE - 6.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "b": Vector4(150.0, 0.0, 0.9, 0.7), "seed": 17, "takes": true}, {"sides": "t"})
	k.solid(Vector3(4900.0, 20.0, SIDE_BACK - 40.0), Vector3(6060.0, GROUND, SIDE_BACK), Kit.M.CONCRETE, seg(1.1), {"sides": ""})
	rl.track(4900.0, 6060.0, GROUND, -212.0, {"bed": 0.0})
	for e in [[5096.0, 9.0], [5262.0, 15.0], [5470.0, 9.0], [5668.0, 15.0]]:      # 빛이 스치면 긴 그늘을 끄는 벽기둥
		k.solid(Vector3(float(e[0]) - float(e[1]), 20.0, SIDE_BACK), Vector3(float(e[0]) + float(e[1]), GROUND, SIDE_BACK + 18.0), Kit.M.CONCRETE, seg(1.0), {"sides": "lr"})
	rl.cables(4900.0, 6060.0, 196.0, SIDE_BACK + 18.0, {"n": 3, "ends": [false, false]})
	dark(Vector3(4890.0, 10.0, SIDE_BACK), Vector3(6100.0, 60.0, BORE - 44.0))
	dark(Vector3(4890.0, 10.0, SIDE_BACK), Vector3(4900.0, GROUND, BORE - 44.0))
	k.rect_light(Vector3(6010.0, 200.0, -224.0), Vector3(0.0, 0.0, 40.0), Vector3(0.0, 40.0, 0.0), Vector3(-1.0, 0.08, 0.10).normalized(), rl.AMBER, 74.0, 60.0, 88.0, G.SIDE)
	# 옆 선로에 버려진 객차. 실내등이 하나만 살아 있다
	rl.carriage(5476.0, GROUND - rl.RAIL_TOP, -157.0, {"group": G.SIDE, "lip": false, "power": 90.0, "dead": [0, 1, 2, 5], "foggy": [1], "cab": -1, "spill": 1.4, "back": 5.0})

# ── 둘째 다리와 물 빼는 관 ─────────────────────────────────────

func _drained() -> void:
	_in("rush")
	var s: Dictionary = rl.skin(TILE_TINT * 0.62, Vector4(0.0, 0.0, 0.9, 0.55), 49)
	var win := Rect2(5958.0, 70.0, 128.0, 44.0)
	rl.wall_with(5870.0, 6420.0, VAULT + ROUND, GROUND, BORE, Kit.M.TILE, s, [win], 40.0)
	rl.wall_with(6420.0, WIDE.x, VAULT + ROUND, GROUND, BORE, Kit.M.CONCRETE, seg(0.92, 46), [], 40.0)
	_vault(5870.0, WIDE.x, seg(0.85, 46))
	_rib(5870.0, 12.0, 14.0)
	_rib(WIDE.x, 24.0, 18.0, 1)
	_bridge(6020.0, [5884.0, 6016.0, 6156.0], NAN)
	ex.louver(win, BORE, G.NEW, 120.0)
	# 굴의 물을 모아 올려 보내는 관 둘
	wa.main_pipe([Vector3(6240.0, 104.0, BORE + 19.0), Vector3(WIDE.x + 6.0, 104.0, BORE + 19.0)], 15.0, GROUND, {"wall": BORE, "tint": Color(0.074, 0.092, 0.098), "joint": 190.0})
	wa.main_pipe([Vector3(6240.0, 176.0, BORE + 15.0), Vector3(WIDE.x + 6.0, 176.0, BORE + 15.0)], 10.0, GROUND, {"wall": BORE, "tint": Color(0.110, 0.074, 0.056), "joint": 230.0})
	p.cabinet(Vector3(6206.0, 78.0, BORE), Vector3(6248.0, 204.0, BORE + 36.0), Color(0.078, 0.092, 0.096))
	_wall_lamp(Vector3(6604.0, 66.0, BORE), 190.0, 20.0, 52.0)
	for e in [[6350.0, 26.0], [6724.0, 34.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), 300.0, BORE), Vector2(float(e[1]), 110.0), Kit.F.WALL, Color(0.084, 0.046, 0.026), 0.8, Vector4(7.0, 0.4, 0.0, 0.0))

# ── 구덩이에 놓인 것 ────────────────────────────────────────

# 새는 굴의 바닥에 고인 물을 빼는 관이다. 물에 잠긴 펌프에서 시작해, 굴의 물을 벽 위의 관으로 올려 보내는 데(x 6240)의 물받이까지 구덩이를 따라간다.
# 요원의 줄보다 앞에 있어 열차가 달리면 가장 빠르게 지나간다. 받침과 이음매의 간격이 고르지 않아 얼마나 빨리 달리는지가 보인다.
# 바닥의 앞 모서리보다 아래에 그려지므로 선로에 선 사람의 발을 가리지 않는다.
const DRAIN: Vector3 = Vector3(2716.0, 432.0, 134.0)      # 펌프의 자리와 관의 높이
const DRAIN_R: float = 8.4
const DRAIN_END: float = 6236.0
const PROPS: Array = [[2802.0, 0], [2874.0, 1], [3086.0, 0], [3318.0, 2], [3390.0, 0], [3622.0, 1], [3704.0, 0], [3958.0, 0], [4168.0, 2], [4236.0, 1],
	[4512.0, 0], [4604.0, 0], [4866.0, 2], [5112.0, 1], [5180.0, 0], [5442.0, 0], [5676.0, 2], [5748.0, 0], [6012.0, 1], [6138.0, 0]]      # [x, 0 콘크리트 토막 1 포갠 침목 2 쇠 받침]
const JOINTS: Array = [2932.0, 3246.0, 3486.0, 3860.0, 4390.0, 4730.0, 5010.0, 5330.0, 5582.0, 5900.0]

func _drain() -> void:
	_in("pit")
	var y: float = DRAIN.y
	var z: float = DRAIN.z
	var tint: Color = Color(0.120, 0.112, 0.098)
	var d := RandomNumberGenerator.new()
	d.seed = 31
	k.card(z + 8.0)
	rl.rod(Vector3(DRAIN.x + 10.0, y, z), Vector3(DRAIN_END - 20.0, y, z), DRAIN_R, tint, Kit.M.PAINT, {"wear": 0.7, "b": Vector4(0.9, 0.0, 0.0, 0.8)})
	for x in JOINTS:      # 관과 관을 맞댄 테
		for s in [-1.7, 1.7]:
			rl.collar(Vector3(float(x) + float(s), y, z), DRAIN_R, Vector3.RIGHT, tint * 0.9)
	for e in PROPS:
		var x: float = float(e[0])
		match int(e[1]):
			0:
				k.block(Vector3(x - 13.0, y + 3.0, z - 16.0), Vector3(x + 13.0, PIT + 1.0, z + 10.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.9, "r": 1.6, "wear": 0.9, "b": Vector4(0.0, 0.0, 0.8, 0.6), "takes": true})
				rl.rod(Vector3(x - 2.6, y, z), Vector3(x + 2.6, y, z), DRAIN_R + 1.4, rl.DARK * 1.4)
			1:
				for i in 2:
					k.put(Kit.S.BOX, Vector3(x + d.randf_range(-3.0, 3.0), PIT - 2.0 - 7.4 * float(i), z), Vector3(20.0 - 4.0 * float(i), 3.6, 14.0), Kit.M.BOARD, {"rot": Vector3(0.0, 0.0, d.randf_range(-2.4, 2.4)), "tint": rl.WOOD * d.randf_range(0.7, 1.0), "r": 0.8, "wear": 0.7, "b": Vector4(0.0, 1.0, 0.5, 0.3)})
			_:
				for s in [-1.0, 1.0]:
					rl.bar(Vector3(x + 15.0 * float(s), PIT + 2.0, z + 4.0), Vector3(x + 7.0 * float(s), y - 11.0, z + 4.0), 1.7, 1.7, rl.RUSTY * 1.2, Kit.M.RUST)
				p.plate(Vector3(x - 12.0, y + DRAIN_R, z - 4.0), Vector3(x + 12.0, y + DRAIN_R + 3.0, z + 6.0), rl.RUSTY * 1.2, 0.8)
	# 물에 잠긴 펌프. 밑동의 거름망으로 물을 빨아 옆으로 낸다
	var at := Vector3(DRAIN.x, y, z)
	k.put(Kit.S.CYL, at + Vector3(0.0, 6.0, 0.0), Vector3(13.0, 13.0, 13.0), Kit.M.PAINT, {"tint": Color(0.074, 0.096, 0.104), "wear": 0.6, "r": 1.6, "b": Vector4(0.8, 0.0, 0.0, 0.5)})
	for i in 4:
		k.put(Kit.S.TUBE, at + Vector3(0.0, -3.0 + 5.4 * float(i), 0.0), Vector3(14.4, 0.9, 14.4), Kit.M.PAINT, {"tint": Color(0.074, 0.096, 0.104) * 0.8, "wear": 0.6, "a": Vector4(2.0, 0.0, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, at + Vector3(0.0, -10.0, 0.0), Vector3(8.0, 4.0, 8.0), Kit.M.PAINT, {"tint": Color(0.090, 0.100, 0.100), "wear": 0.5, "r": 1.2})
	rl.collar(at + Vector3(13.6, 0.0, 0.0), DRAIN_R, Vector3.RIGHT, tint)
	k.uncard()
	# 관이 끝나는 물받이. 물은 여기서 선로 밑을 지나 벽 위의 관으로 올라간다
	k.solid(Vector3(DRAIN_END - 30.0, y - 13.0, z - 26.0), Vector3(DRAIN_END + 34.0, PIT, z + 20.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.86, "r": 2.0, "wear": 0.9, "b": Vector4(0.0, 0.0, 0.8, 0.6), "takes": true}, {"sides": "t"})
	k.card(z + 21.0)
	rl.collar(Vector3(DRAIN_END - 32.0, y, z), DRAIN_R, Vector3.RIGHT, tint)
	k.uncard()
	# 선로를 걷어 내고 긁어모은 자갈 더미. 헌 침목이 몇 군데 얹혀 있다
	for e in [[2976.0, 262.0, 74.0, 13.0, true], [3228.0, 318.0, 48.0, 10.0, false], [3566.0, 240.0, 92.0, 15.0, true], [4078.0, 304.0, 62.0, 12.0, false], [4336.0, 256.0, 40.0, 9.0, false],
			[4950.0, 316.0, 84.0, 14.0, true], [5318.0, 248.0, 56.0, 11.0, false], [5860.0, 292.0, 78.0, 13.0, true], [8460.0, 270.0, 66.0, 12.0, false], [8690.0, 310.0, 90.0, 15.0, true],
			[9030.0, 246.0, 52.0, 10.0, false], [9480.0, 300.0, 70.0, 12.0, false], [9790.0, 256.0, 44.0, 10.0, true]]:
		var x: float = float(e[0])
		var fore: float = float(e[1])
		k.card(fore)
		for i in 4:
			var r: float = float(e[2]) * d.randf_range(0.34, 0.62)
			k.put(Kit.S.BALL, Vector3(x + float(e[2]) * (0.42 * float(i) - 0.63) + d.randf_range(-6.0, 6.0), PIT + 3.0, fore + d.randf_range(-8.0, 8.0)), Vector3(r, float(e[3]) * d.randf_range(0.6, 1.0), 18.0), Kit.M.GRAVEL, {"tint": Color(0.105, 0.092, 0.078) * 1.2, "b": Vector4(1.0, 5.0, 0.12, 0.45), "seed": 11 + i})
		if bool(e[4]):
			k.put(Kit.S.BOX, Vector3(x + 8.0, PIT - float(e[3]) * 0.62, fore + 6.0), Vector3(float(e[2]) * 0.62, 3.8, 6.0), Kit.M.BOARD, {"rot": Vector3(0.0, 0.0, d.randf_range(-9.0, 9.0)), "tint": rl.WOOD * 0.9, "r": 1.2, "wear": 0.8, "b": Vector4(0.0, 1.0, 0.5, 0.3)})
		k.uncard()

# ── 문을 닫은 역 ───────────────────────────────────────────

# 경비가 떨어지는 천장의 정비 구멍들(CutLine 이 열차 앞얼굴에서 90, 620, 60, 760 못 미친 데에 떨군다)
const HATCHES: Array = [7110.0, 7250.0, 7795.0]

# 7호선의 한 역. 승강장과 벽의 둥근 표지가 지하철에서 보던 것과 같다. 열차가 도로 붙잡혀 여기서 선다.
# 열차가 승강장의 아래쪽을 가리므로 알아볼 것은 모두 지붕(290)보다 위에 있다.
func _station() -> void:
	_in("mid")
	var a: float = WIDE.x
	var b: float = WIDE.y
	k.mass(Vector3(a - 60.0, 34.0, STATION - 40.0), Vector3(b + 60.0, PLAT, STATION), {"sides": "", "hollow": true})
	k.block(Vector3(a - 60.0, 34.0, STATION - 40.0), Vector3(7690.0, PLAT, STATION), Kit.M.TILE, tile(0.26, 0.96))
	k.block(Vector3(7690.0, 34.0, STATION - 40.0), Vector3(b + 60.0, PLAT, STATION), Kit.M.TILE, tile(0.58, 0.86))
	k.close()
	rl.wall_with(a - 60.0, b + 60.0, LID, 34.0, STATION, Kit.M.CONCRETE, rough(0.8, 57), [], 40.0)
	k.solid(Vector3(a - 60.0, 26.0, STATION), Vector3(b + 60.0, 37.0, STATION + 9.0), Kit.M.CONCRETE, {"tint": Color(0.090, 0.086, 0.078), "wear": 0.6, "r": 1.6, "b": Vector4(0.0, 0.0, 1.0, 0.8), "takes": true})
	rl.platform(a - 40.0, b + 40.0, PLAT, GROUND, STATION, PLAT_Z, {"lip": false, "holes": [7180.0, 7890.0]})
	rl.roundel(7548.0, 186.0, STATION, 66.0, {"tint": NAVY, "gone": 0.10, "core": 1.55})
	k.letters("seven", Vector3(7548.0, 187.0, STATION + 1.2), 64.0, Kit.F.WALL, Color(0.050, 0.085, 0.115), 0.86)
	rl.ad_frame(7176.0, 190.0, STATION, 112.0, 58.0, {"kind": 1, "tear": 0.46, "seed": 12, "lamps": 2})
	rl.ad_frame(7880.0, 194.0, STATION, 92.0, 56.0, {"kind": 2, "tear": 0.64, "seed": 23, "lamps": 0})
	_plate("shut", Vector3(8130.0, 212.0, STATION + 2.6), Vector2(62.0, 14.0), 17.0, ENAMEL * 0.9, Color(0.10, 0.030, 0.022))
	for x in [7360.0, 7716.0, 8068.0]:
		rl.bench(float(x), PLAT, STATION + 24.0, 72.0)
	for e in [[7052.0, 0.35], [7404.0, 0.25], [8212.0, 0.55]]:      # 고르게 서지 않는다. 하나는 무너져서 걷어 냈다. 접속함(CutLine.GRAB)의 바로 뒤에는 세우지 않는다
		rl.column(float(e[0]), LID, PLAT, -150.0, 17.0, {"b": Vector4(0.0, 0.0, 0.9, float(e[1]))})
	k.block(Vector3(7694.0, PLAT - 46.0, -168.0), Vector3(7730.0, PLAT, -132.0), Kit.M.CONCRETE, {"shape": Kit.S.RAGGED, "tint": Parts.CONC_DARK * 0.9, "r": 0.6, "wear": 0.8, "a": Vector4(8.0, 9.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.6, 0.5)})
	rl.rebars(Vector3(7698.0, PLAT - 46.0, -150.0), Vector3(7726.0, PLAT - 46.0, -150.0), Vector3(0.1, -1.0, 0.0), 26.0, 4)
	rl.clock(7262.0, 92.0, -170.0, 21.0, LID, 1.0, 12.0)
	rl.dead_tube(7134.0, 60.0, -196.0, LID, 46.0)
	rl.dead_tube(7840.0, 56.0, -196.0, LID, 46.0, true)
	for e in [[7452.0, 52.0, -236.0, 1900.0], [8096.0, 60.0, -236.0, 900.0]]:
		rl.shade_lamp(Vector3(float(e[0]), float(e[1]), float(e[2])), 14.0, float(e[3]), float(e[1]) - LID, {"group": G.DEEP, "rope": true, "inner": 56.0, "outer": 86.0})
	for e in [[7000.0, 26.0, 90.0], [7630.0, 34.0, 120.0], [7980.0, 30.0, 110.0], [8230.0, 24.0, 140.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), 60.0 + float(e[2]), STATION), Vector2(float(e[1]), float(e[2])), Kit.F.WALL, Color(0.060, 0.050, 0.036), 0.75, Vector4(8.0, 0.35, 0.0, 0.0))
	for e in [[a - 20.0, "r"], [b, "l"]]:      # 굴의 입구를 품은 양 끝 벽. 승강장 위에 서 있다. 승강장 속으로 파묻으면 두 면의 앞뒤가 깊이마다 갈려 잘게 나뉜다
		k.solid(Vector3(float(e[0]), LID, STATION), Vector3(float(e[0]) + 20.0, PLAT, BORE - 40.0), Kit.M.CONCRETE, rough(0.8, 58), {"sides": str(e[1])})
	_in("rush")
	# 선로 위를 지나는 정비 통로. 밑판의 뚜껑 셋이 열려 처져 있다
	k.solid(Vector3(WIDE.x + 24.0, -176.0, -64.0), Vector3(WIDE.y - 24.0, -104.0, 34.0), Kit.M.PAINT, {"tint": Color(0.070, 0.078, 0.082), "wear": 0.5, "r": 0.8, "b": Vector4(0.7, 0.4, 0.0, 0.6), "takes": true}, {"sides": "b"})
	for x in HATCHES:
		k.solid(Vector3(float(x) - 24.0, -104.6, -46.0), Vector3(float(x) + 24.0, -103.0, 16.0), Kit.M.PLAIN, {"tint": Color(0.004, 0.004, 0.005), "takes": false}, {"sides": "b"})
		k.card(-45.0)
		p.plate(Vector3(float(x) - 23.0, -104.0, -48.0), Vector3(float(x) + 23.0, -50.0, -46.0), Color(0.062, 0.070, 0.074), 0.6)
		for q in [-15.0, 15.0]:      # 돌쩌귀와 안쪽의 살
			p.plate(Vector3(float(x) + float(q) - 2.0, -104.0, -46.0), Vector3(float(x) + float(q) + 2.0, -54.0, -44.6), Color(0.090, 0.100, 0.104), 0.6)
		p.plate(Vector3(float(x) - 6.0, -60.0, -46.0), Vector3(float(x) + 6.0, -56.6, -43.0), Parts.BARE * 0.5, 0.4)
		k.uncard()

# 케이블을 감은 통. 앞에서 보면 살이 박힌 둥근 판이다
func _reel(x: float, z: float, r: float) -> void:
	var y: float = GROUND - r - 1.0
	var wood: Color = rl.WOOD * 0.62
	k.card(z)
	rl.disc(Vector3(x, y, z - 26.0), r * 0.84, 24.0, Kit.M.RUBBER, {"tint": BLACK, "r": 1.0})
	rl.disc(Vector3(x, y, z), r, 2.6, Kit.M.BOARD, {"tint": wood, "r": 0.8, "wear": 0.6, "b": Vector4(11.0, 0.0, 0.0, 0.3)})
	for i in 3:
		k.put(Kit.S.BOX, Vector3(x, y, z + 3.4), Vector3(r * 0.94, 4.2, 1.4), Kit.M.BOARD, {"rot": Vector3(0.0, 0.0, 60.0 * float(i) + 14.0), "tint": wood * 0.7, "r": 0.4, "wear": 0.6})
	rl.disc(Vector3(x, y, z + 5.0), r * 0.17, 1.6, Kit.M.PAINT, {"tint": rl.DARK, "wear": 0.6})
	k.uncard()

# ── 붉은 비상등이 하나 켜진 굴 ──────────────────────────────────

func _sealed() -> void:
	_in("rush")
	rl.wall_with(WIDE.y, 9150.0, VAULT + ROUND, GROUND, BORE, Kit.M.CONCRETE, seg(0.9, 52), [], 40.0)
	_vault(WIDE.y, 9150.0, seg(0.8, 52))
	_rib(WIDE.y, 24.0, 18.0, -1)
	# 막아 버린 옆 굴. 아치의 테만 남고 속은 벽돌로 메웠다
	var r: float = 104.0
	k.card(BORE + 3.0)
	k.put(Kit.S.ARCH, Vector3(8540.0, 226.0 - r * 0.5, BORE + 1.0), Vector3(r + 11.0, (r + 11.0) * 0.5, 3.4), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "a": Vector4(11.0, r + 11.0, 0.0, 0.0), "r": 0.8, "wear": 0.8, "takes": true})
	for s in [-1.0, 1.0]:
		k.block(Vector3(8540.0 + (r + 5.5) * float(s) - 5.5, 220.0, BORE - 2.0), Vector3(8540.0 + (r + 5.5) * float(s) + 5.5, GROUND, BORE + 4.4), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "r": 0.8, "wear": 0.8, "takes": true})
	k.uncard()
	k.solid(Vector3(8540.0 - r, 232.0, BORE - 2.0), Vector3(8540.0 + r, GROUND, BORE + 1.0), Kit.M.BRICK, brick(0.9), {"sides": ""})
	k.solid(Vector3(8540.0 - r * 0.72, 156.0, BORE - 2.0), Vector3(8540.0 + r * 0.72, 232.0, BORE + 1.0), Kit.M.BRICK, brick(0.9), {"sides": ""})
	_lit_red(Vector3(8772.0, 138.0, BORE))
	for e in [[8420.0, 240.0], [8960.0, 260.0]]:
		k.mark(Kit.K.SOOT, Vector3(float(e[0]), 130.0, BORE), Vector2(float(e[1]), 190.0), Kit.F.WALL, Color(0.012, 0.012, 0.013), 0.6)
	rl.cables(WIDE.y + 30.0, 9150.0, 84.0, BORE, {"n": 3, "ends": [false, false]})

func _lit_red(at: Vector3) -> void:
	k.card(at.z + 7.0)
	rl.bulkhead(at, 10.0, 150.0, 40.0, {"group": G.RED, "col": RED, "glass": Color(1.0, 0.20, 0.10), "shine": 4.0, "glow": airs})
	k.uncard()
	_pool(at, RED, 26.0)

# ── 시설이 새로 손본 굴 ───────────────────────────────────────

func _fitted() -> void:
	_in("rush")
	rl.wall_with(9150.0, 9560.0, VAULT + ROUND, GROUND, BORE, Kit.M.CONCRETE, seg(1.0, 53), [], 40.0)
	_rib(9150.0, 13.0, 15.0)
	_bridge(9260.0, [9196.0, 9322.0], 9290.0, true)
	co.panels([9560.0, 9730.0, 9896.0, 10040.0, BAY.position.x, 10300.0, 10460.0, BAY.end.x, 10808.0, DOOR - WING], VAULT + ROUND, GROUND, BORE, [BAY], {"tint": LINER * 0.8})
	_vault(9150.0, DOOR - WING, seg(1.0, 53))
	_over_pier(DOOR - WING, DOOR - CutShutter.THICK * 0.5 - LINTEL, seg(1.0, 53))
	# 벽을 따라가는 새 케이블 선반 둘. 셔터로 갈수록 줄이 늘어난다
	var top: Array = [[9400.0, DOOR - WING, -62.0, 4.4], [9400.0, DOOR - WING, -52.0, 3.2], [9720.0, DOOR - WING, -44.0, 4.0], [10240.0, DOOR - WING, -36.0, 4.6]]
	pw.tray(9400.0, DOOR - WING, 84.0, -30.0, BORE + 4.0, top, [], VAULT)
	var low: Array = [[9880.0, DOOR - WING, -62.0, 3.6], [10180.0, DOOR - WING, -52.0, 4.6], [10480.0, DOOR - WING, -45.0, 3.0]]
	pw.tray(9880.0, DOOR - WING, 128.0, -38.0, BORE + 4.0, low, [], VAULT)
	for e in [[9420.0, 9880.0, 62.0], [9880.0, DOOR - WING, 92.0]]:      # 선반을 받치는 벽의 팔
		var x: float = float(e[0]) + 26.0
		var d := RandomNumberGenerator.new()
		d.seed = int(e[0])
		while x < float(e[1]) - 20.0:
			k.card(BORE + 4.0)
			p.plate(Vector3(x - 3.0, 66.0, BORE), Vector3(x + 3.0, 66.0 + float(e[2]) + 12.0, BORE + 4.0), Parts.STEEL * 0.7, 0.4)
			k.uncard()
			x += d.randf_range(130.0, 230.0)
	# 벽에 단 배전함. 선반에서 굵은 줄이 내려와 꽂힌다
	for e in [[9640.0, 26.0, 160.0, 250.0], [9964.0, 34.0, 164.0, 262.0], [10040.0, 24.0, 164.0, 236.0], [10700.0, 40.0, 160.0, 264.0], [10796.0, 28.0, 160.0, 232.0]]:
		var x: float = float(e[0])
		p.cabinet(Vector3(x - float(e[1]), float(e[2]), BORE), Vector3(x + float(e[1]), float(e[3]), BORE + 22.0), Color(0.130, 0.142, 0.150))
		k.card(BORE + 14.0)
		for q in [-0.4, 0.3]:
			rl.rod(Vector3(x + float(e[1]) * float(q), 84.0, BORE + 12.0), Vector3(x + float(e[1]) * float(q), float(e[2]) + 1.0, BORE + 12.0), 3.0, BLACK, Kit.M.RUBBER)
		k.uncard()
		pw.lamp_dot(Vector3(x - float(e[1]) * 0.5, float(e[2]) + 12.0, BORE + 23.0), true)
	for e in [[9850.0, 92.0], [10874.0, 92.0]]:
		_new_lamp(Vector3(float(e[0]), 44.0, BORE), 26.0, float(e[1]) * 2.4)

# 새 벽을 파고 들인 자재 홈. 시설로 들어갈 케이블 통과 상자를 부려 두는 자리이고, 흰 등이 그 속을 비춘다
func _bay() -> void:
	_in("mid")
	var a: float = BAY.position.x
	var b: float = BAY.end.x
	var iron: Dictionary = {"tint": Color(0.110, 0.122, 0.130), "wear": 0.45, "r": 0.8, "b": Vector4(0.8, 0.3, 0.0, 0.0), "takes": true}
	k.solid(Vector3(a - 60.0, GROUND, -410.0), Vector3(b + 60.0, GROUND + 10.0, BORE - 6.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.80, "b": Vector4(200.0, 0.0, 0.9, 0.5), "seed": 26, "takes": true}, {"sides": "t"})
	k.solid(Vector3(a - 60.0, 30.0, -430.0), Vector3(b + 60.0, GROUND, -400.0), Kit.M.CONCRETE, rough(1.1, 67), {"sides": ""})
	for e in [[a - 22.0, "r"], [b, "l"]]:
		k.solid(Vector3(float(e[0]), 30.0, -400.0), Vector3(float(e[0]) + 22.0, GROUND, BORE - 41.0), Kit.M.CONCRETE, rough(1.0, 68), {"sides": str(e[1])})
	dark(Vector3(a - 60.0, 20.0, -430.0), Vector3(b + 60.0, 34.0, BORE - 40.0))
	for e in [a + 96.0, a + 330.0]:      # 바퀴를 들어 올리는 문형 크레인
		p.lattice(float(e), 150.0, GROUND, -344.0, -250.0, 9.0, 34.0, Color(0.130, 0.112, 0.062))
	p.beam(Vector3(a + 60.0, 138.0, -298.0), Vector3(a + 366.0, 138.0, -298.0), 9.0, 14.0, Color(0.130, 0.112, 0.062), 0.6)
	p.hook(Vector3(a + 214.0, 236.0, -296.0), 150.0)
	_reel(a + 220.0, -262.0, 58.0)
	_reel(a + 420.0, -236.0, 46.0)
	for e in [[a + 28.0, 0.0], [a + 96.0, 0.0], [a + 58.0, 60.0]]:
		p.container(float(e[0]) - 32.0, float(e[0]) + 32.0, GROUND - float(e[1]), 60.0, -240.0, -176.0, Color(0.080, 0.098, 0.108), 0.35)
	rl.shade_lamp(Vector3(a + 236.0, 66.0, -230.0), 15.0, 1500.0, 34.0, {"group": G.NEW, "rope": false, "col": COLD, "inner": 60.0, "outer": 86.0})
	_in("rush")
	# 홈의 테두리에 댄 강재
	for x in [a - 14.0, b]:
		k.solid(Vector3(float(x), BAY.position.y - 14.0, BORE - 42.0), Vector3(float(x) + 14.0, GROUND, BORE + 6.0), Kit.M.PAINT, iron, {"sides": "lr"})
	k.solid(Vector3(a, BAY.position.y - 14.0, BORE - 42.0), Vector3(b, BAY.position.y, BORE + 6.0), Kit.M.PAINT, iron, {"sides": "b"})

# 새로 단 벽등. 짧은 형광등이고 빛이 희다
func _new_lamp(at: Vector3, half: float, power: float) -> void:
	k.card(at.z + 13.0)
	p.plate(at + Vector3(-half - 3.0, -7.0, 0.0), at + Vector3(half + 3.0, -1.0, 13.0), Parts.STEEL * 0.8, 0.3)
	k.uncard()
	rl.lens(at + Vector3(0.0, 1.0, 9.0), Vector3(half, 0.0, 0.0), Vector3(0.0, 1.8, -2.4), Vector3(0.0, 0.8, 0.6), power, {"group": G.NEW, "col": COLD, "shine": 5.0, "inner": 52.0, "outer": 86.0})

# ── 하역장 ────────────────────────────────────────────────

func _yard() -> void:
	_in("mid")
	var a: float = DOOR
	var b: float = GATE
	# 뒷벽. 바깥으로 짐을 내던 큰 문 셋이 모두 닫혀 있다
	var gates: Array = [[a + 170.0, a + 420.0], [a + 520.0, a + 770.0], [a + 1010.0, a + 1330.0]]
	var holes: Array = gates.map(func(e: Array) -> Rect2: return Rect2(float(e[0]), 150.0, float(e[1]) - float(e[0]), GROUND - 150.0))
	rl.wall_with(a - 20.0, b + 20.0, LID, GROUND, DEEP_Z, Kit.M.CONCRETE, rl.skin(Parts.CONC_DARK * 0.95, Vector4(236.0, 150.0, 0.9, 0.6), 61), holes, 26.0)
	for i in gates.size():
		so.roll_gate(float(gates[i][0]), float(gates[i][1]), 150.0, GROUND, DEEP_Z, GROUND, {"tint": Color(0.105, 0.118, 0.124), "slat": 13.0, "groove": 0.4, "motor": 1.0 if i != 1 else -1.0})
	for i in gates.size():      # 문마다 위에 크게 적어 둔 번호. 짐을 부리던 자리임을 알린다
		k.letters(["1", "2", "3"][i], Vector3((float(gates[i][0]) + float(gates[i][1])) * 0.5, 32.0, DEEP_Z), 50.0, Kit.F.WALL, Color(0.30, 0.30, 0.285), 0.60)
	for e in [[a + 96.0, 22.0], [a + 470.0, 26.0], [a + 890.0, 34.0], [a + 1400.0, 24.0]]:
		k.solid(Vector3(float(e[0]) - float(e[1]), LID, DEEP_Z), Vector3(float(e[0]) + float(e[1]), GROUND, DEEP_Z + 34.0), Kit.M.CONCRETE, rough(0.9, 62), {"sides": "lr"})
	# 천장 크레인의 길과 멈춘 갈고리
	p.beam(Vector3(a, -44.0, DEEP_Z + 70.0), Vector3(b, -44.0, DEEP_Z + 70.0), 12.0, 16.0, Color(0.110, 0.118, 0.122), 0.4)
	p.hook(Vector3(a + 960.0, 96.0, DEEP_Z + 84.0), -40.0)
	# 부려 놓은 짐
	for e in [[a + 236.0, 78.0, 96.0], [a + 400.0, 60.0, 72.0], [a + 1120.0, 84.0, 92.0], [a + 1216.0, 84.0, 92.0], [a + 1172.0, 78.0, 184.0]]:
		p.container(float(e[0]) - float(e[1]) * 0.5, float(e[0]) + float(e[1]) * 0.5, GROUND - (92.0 if float(e[2]) > 180.0 else 0.0), minf(float(e[2]), 92.0), -344.0, -272.0, Color(0.080, 0.096, 0.106) if int(e[0]) % 3 > 0 else Color(0.110, 0.080, 0.062), 0.35)
	_reel(a + 1440.0, -230.0, 52.0)
	so.forklift(a + 1332.0, GROUND, -318.0, -1.0, {"tint": Color(0.130, 0.106, 0.056)})      # 셋째 문의 짐을 들려다 만 지게차
	_wiring(a, b)
	_in("near")
	_lanes(gates)
	_dock()
	_guides()
	for i in CutLine.LAMPS.size():
		_highbay(i)

# 하역 승강장. 바닥까지 꽉 찬 콘크리트 단이고, 선로의 끝을 막은 완충기가 왼쪽 면에 붙어 있다
func _dock() -> void:
	var a: float = CutLine.DOCK
	var b: float = CutLine.DOCK_END
	var y: float = CutLine.DOCK_TOP
	var look: Dictionary = {"tint": Parts.CONC * 0.84, "r": 1.4, "wear": 0.8, "b": Vector4(180.0, 0.0, 0.9, 0.6), "seed": 63, "takes": true}
	k.mass(Vector3(a, y, HALL_Z), Vector3(b, GROUND, SLAB), {"sides": "tlr", "tol": 5.0})
	k.block(Vector3(a, y, HALL_Z), Vector3(b, GROUND, SLAB - 0.6), Kit.M.CONCRETE, look)
	k.block(Vector3(a - 0.4, y - 0.2, SLAB - 7.0), Vector3(b + 0.4, y + 7.0, SLAB), Kit.M.PAINT, {"tint": Parts.LIP * 0.60, "wear": 0.62, "r": 0.8, "b": Vector4(0.5, 0.0, 0.0, 0.0)})      # 모서리를 두른 강재
	for x in [a - 0.4, b - 6.6]:
		k.block(Vector3(float(x), y - 0.2, HALL_Z), Vector3(float(x) + 7.0, y + 7.0, SLAB), Kit.M.PAINT, {"tint": Parts.LIP * 0.46, "wear": 0.62, "r": 0.8, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	k.close()
	k.card(SLAB + 2.0)
	for x in [a + 44.0, a + 172.0, a + 306.0]:      # 앞면에 박은 고무 받이
		k.block(Vector3(float(x) - 7.0, y + 20.0, SLAB - 1.0), Vector3(float(x) + 7.0, GROUND - 12.0, SLAB + 5.0), Kit.M.RUBBER, {"tint": BLACK, "r": 1.4})
	k.uncard()
	for x in [a + 108.0, a + 239.0]:      # 앞면에 묻은 유도등. 앞 바닥을 비추며 단의 높이를 알린다
		k.card(SLAB + 2.0)
		p.plate(Vector3(float(x) - 21.0, y + 15.0, SLAB - 1.0), Vector3(float(x) + 21.0, y + 24.0, SLAB + 2.0), Parts.STEEL * 0.5, 0.4)
		k.uncard()
		rl.lens(Vector3(float(x), y + 20.0, SLAB + 2.6), Vector3(17.0, 0.0, 0.0), Vector3(0.0, 1.8, 1.2), Vector3(0.0, 0.62, 0.78), 34.0, {"group": G.GUIDE, "col": Color(0.80, 1.0, 0.92), "shine": 2.6, "inner": 56.0, "outer": 88.0})
	k.mark(Kit.K.SCUFF, Vector3((a + b) * 0.5, y, -40.0), Vector2((b - a) * 0.5 - 10.0, 60.0), Kit.F.TOP, Color(0.060, 0.058, 0.054), 0.5)
	k.mark(Kit.K.SOOT, Vector3((a + b) * 0.5, GROUND - 8.0, SLAB), Vector2((b - a) * 0.5, 16.0), Kit.F.WALL, Color(0.020, 0.020, 0.020), 0.7)
	# 등이 꺼져 있어도 앞면이 바닥과 갈려 보이게 앞에서 옅은 빛을 준다
	k.rect_light(Vector3((a + b) * 0.5, 236.0, 660.0), Vector3(200.0, 0.0, 0.0), Vector3(0.0, 40.0, 0.0), Vector3(0.0, 0.26, -0.965), Color(0.80, 1.0, 0.92), 7.6, 52.0, 88.0, G.GUIDE)
	# 다 와서 선 열차의 전조등이 왼쪽 면과 완충기를 비춘다
	for e in Train.rails_of(TRACK_Z, ROOF, CARS)["lamps"]:
		k.rect_light(Vector3(CutLine.STOP_IN + CutTrain.HALF + 3.0, GROUND - float(e[0]), float(e[1])), Vector3(0.0, 5.0, 0.0), Vector3(0.0, 0.0, 8.0), Vector3(0.99, 0.12, 0.0), TrainArt.GLARE, 6.0, 40.0, 82.0, G.GUIDE)
	# 완충기
	k.mass(Vector3(a - 13.0, 356.0, TRACK_Z - 38.0), Vector3(a, 392.0, TRACK_Z + 38.0), {"sides": "ltr", "tol": 6.0})
	p.plate(Vector3(a - 13.0, 362.0, TRACK_Z - 38.0), Vector3(a, 386.0, TRACK_Z + 38.0), Color(0.110, 0.074, 0.056), 0.7)
	k.close()
	for s in [-1.0, 1.0]:
		k.mass(Vector3(a - 24.0, 362.0, TRACK_Z + 24.0 * float(s) - 11.0), Vector3(a - 12.0, 386.0, TRACK_Z + 24.0 * float(s) + 11.0), {"sides": "lt", "tol": 5.0})
		k.put(Kit.S.CYL, Vector3(a - 18.0, 374.0, TRACK_Z + 24.0 * float(s)), Vector3(11.0, 6.0, 11.0), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, 90.0), "tint": BLACK * 1.4, "r": 2.0})
		k.close()
	# 단의 뒤쪽에 쌓아 둔 상자. 요원의 줄보다 한참 뒤다
	var d := RandomNumberGenerator.new()
	d.seed = 9
	for e in [[a + 70.0, 46.0, 44.0, 1], [a + 128.0, 40.0, 30.0, 0], [a + 268.0, 54.0, 40.0, 7]]:
		k.card(-112.0)
		so.load_(int(e[3]), float(e[0]) - float(e[1]) * 0.5, float(e[0]) + float(e[1]) * 0.5, y, -160.0, -112.0, float(e[2]), d, 0.9)
		k.uncard()

# 문의 전동기와 등으로 가는 배선. 굴에서 온 줄이 선반을 타고 벽을 지나 통로로 가고, 단 옆의 배전함에서 한 갈래가 내려온다
func _wiring(a: float, b: float) -> void:
	const Y: float = 86.0
	var back: float = DEEP_Z + 36.0      # 벽기둥의 앞면보다 앞을 지난다
	pw.tray(a, b, Y, back + 30.0, back, [[a, b, back + 6.0, 4.4], [a, b, back + 15.0, 3.2], [a, b, back + 24.0, 4.0]], [], LID)
	for x in [a + 34.0, a + 214.0, a + 452.0, a + 806.0, a + 886.0, a + 1172.0, a + 1392.0, a + 1512.0]:      # 선반을 받치는 벽의 팔
		k.card(back + 4.0)
		p.plate(Vector3(float(x) - 3.0, Y, DEEP_Z), Vector3(float(x) + 3.0, Y + 12.0, back + 4.0), Parts.STEEL * 0.7, 0.4)
		k.uncard()
	for e in [[a + 812.0, 27.0, 172.0, 268.0], [a + 960.0, 22.0, 184.0, 252.0]]:
		var x: float = float(e[0])
		var half: float = float(e[1])
		p.cabinet(Vector3(x - half, float(e[2]), DEEP_Z), Vector3(x + half, float(e[3]), DEEP_Z + 26.0), Color(0.130, 0.142, 0.150))
		k.card(DEEP_Z + 16.0)
		for q in [-0.45, 0.10, 0.5]:
			rl.rod(Vector3(x + half * float(q), Y, DEEP_Z + 14.0), Vector3(x + half * float(q), float(e[2]) + 1.0, DEEP_Z + 14.0), 2.6, BLACK, Kit.M.RUBBER)
		rl.rod(Vector3(x + half * 0.3, float(e[3]) - 1.0, DEEP_Z + 14.0), Vector3(x + half * 0.3, GROUND, DEEP_Z + 14.0), 2.6, BLACK, Kit.M.RUBBER)
		k.uncard()

# 바닥에 칠한 짐 부리는 자리와, 지게차가 드나든 바퀴 자국. 칠은 바래고 벗겨졌다. 움직이는 문에만 쓰는 샛노란 띠와 헷갈리지 않게 색을 죽였다
const WORN: Color = Color(0.170, 0.150, 0.096)
const CHALK: Color = Color(0.225, 0.225, 0.212)

func _lanes(gates: Array) -> void:
	for e in gates:
		for x in [float(e[0]) + 4.0, float(e[1]) - 4.0]:
			k.mark(Kit.K.STRIPE, Vector3(float(x), GROUND, -268.0), Vector2(4.0, 128.0), Kit.F.TOP, WORN, 0.56)
		k.mark(Kit.K.STRIPE, Vector3((float(e[0]) + float(e[1])) * 0.5, GROUND, -142.0), Vector2((float(e[1]) - float(e[0])) * 0.5, 4.0), Kit.F.TOP, WORN, 0.52)
	for e in RUTS:
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), 26.0), Kit.F.TOP, Color.BLACK, 0.66, Vector4(5.4, 0.0, 0.0, 0.0), float(e[3]))

# 바퀴 자국 [가운데 x, z, 반 길이, 기운 각도]. 걷는 바닥과 앞 바닥에 걸치므로 두 바닥에 같은 것을 칠한다
const RUTS: Array = [
	[12080.0, -40.0, 420.0, 62.0], [12134.0, -40.0, 420.0, 62.0], [11600.0, 330.0, 300.0, 84.0], [11656.0, 330.0, 300.0, 84.0], [12560.0, 246.0, 420.0, 7.0], [12564.0, 296.0, 420.0, 7.0],
]

# 하역장의 앞 바닥. 화면의 아래 3분의 1을 차지하므로 이음매와 지나다닌 자국을 넣어 바닥으로 읽히게 한다. 자막이 앉는 자리라서 모두 옅게 칠한다
func _apron() -> void:
	_in("apron")
	k.solid(Vector3(DOOR, GROUND, SLAB - 1.0), Vector3(X1, PIT, HITHER + 60.0), Kit.M.FLOOR, {"tint": Parts.CONC_DARK * 0.86, "b": Vector4(240.0, DAMP * 0.85, 0.0, 0.0), "seed": 24, "takes": true}, {"sides": "t", "look": "apron"})      # 걷는 바닥보다 조금 말랐다. 물이 고이면 승강장의 등이 자막이 앉는 자리에 거울처럼 되비친다
	var tar := Color(0.016, 0.017, 0.018)
	var deep: float = (HITHER - SLAB) * 0.5
	var x0: float = ceilf((DOOR - 63.0) / 240.0) * 240.0 + 63.0
	while x0 < X1:      # 판과 판 사이를 메운 검은 이음매. 바닥 재질이 이음매를 두는 자리(gl/matter.comp 의 floor_top)에 맞추어 걷는 바닥의 것과 이어진다
		k.mark(Kit.K.STRIPE, Vector3(x0, GROUND, SLAB + deep), Vector2(1.5, deep), Kit.F.TOP, tar, 0.9)
		x0 += 240.0
	for z in [SLAB + 0.6, 228.2, 401.0]:
		k.mark(Kit.K.STRIPE, Vector3((DOOR + X1) * 0.5, GROUND, float(z)), Vector2((X1 - DOOR) * 0.5, 1.5), Kit.F.TOP, tar, 0.9)
	# 굴에서 이어지던 옆 선로를 걷어 내고 메운 자리
	k.mark(Kit.K.PATCH, Vector3(DOOR + 330.0, GROUND, 192.0), Vector2(350.0, 86.0), Kit.F.TOP, Parts.CONC_DARK * 0.52, 0.85)
	k.mark(Kit.K.CRACK, Vector3(DOOR + 1330.0, GROUND, 150.0), Vector2(150.0, 60.0), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, 24.0)
	k.mark(Kit.K.CRACK, Vector3(DOOR + 700.0, GROUND, 380.0), Vector2(170.0, 60.0), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, -18.0)
	# 짐차를 대던 자리의 흰 선. 하역 승강장의 앞면으로 곧장 들어온다
	for x in [CutLine.DOCK + 20.0, CutLine.DOCK + 130.0, CutLine.DOCK + 240.0, CutLine.DOCK_END - 10.0]:
		k.mark(Kit.K.STRIPE, Vector3(float(x), GROUND, 218.0), Vector2(3.4, 138.0), Kit.F.TOP, CHALK, 0.54)
	for e in RUTS:
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), 26.0), Kit.F.TOP, Color.BLACK, 0.66, Vector4(5.4, 0.0, 0.0, 0.0), float(e[3]))
	for e in [[11742.0, 300.0, 54.0, 30.0], [12214.0, 128.0, 40.0, 20.0], [12590.0, 340.0, 62.0, 34.0]]:      # 기름이 샌 자리
		k.mark(Kit.K.OIL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 0.6)
	k.mark(Kit.K.SCUFF, Vector3(DOOR + 1000.0, GROUND, 220.0), Vector2(900.0, 150.0), Kit.F.TOP, Color(0.070, 0.070, 0.066), 0.35)

# 비상 유도등. 하역장이 비어 있을 때도 켜져 있다. 벽 밑과 승강장의 모서리에서 바닥을 훑는다
func _guides() -> void:
	var pale := Color(0.80, 1.0, 0.92)
	for e in [[DOOR + 96.0, DEEP_Z + 34.0, 60.0], [DOOR + 890.0, DEEP_Z + 34.0, 70.0], [DOOR + 1400.0, DEEP_Z + 34.0, 80.0]]:      # 벽기둥의 앞면에 달았다
		var at := Vector3(float(e[0]), 372.0, float(e[1]))
		k.card(at.z + 8.0)
		p.plate(at + Vector3(-20.0, -6.0, 0.0), at + Vector3(20.0, 0.0, 8.0), Parts.STEEL * 0.7, 0.4)
		k.uncard()
		rl.lens(at + Vector3(0.0, 1.6, 5.0), Vector3(17.0, 0.0, 0.0), Vector3(0.0, 1.4, -2.0), Vector3(0.0, 0.8, 0.6), float(e[2]), {"group": G.GUIDE, "col": pale, "shine": 2.6, "inner": 56.0, "outer": 88.0})
	# 문 위의 유도등은 벽에서 나와 요원이 갈 쪽을 비춘다
	k.rect_light(Vector3(GATE - 90.0, 120.0, -30.0), Vector3(16.0, 0.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(-0.5, 0.86, 0.0), pale, 60.0, 56.0, 86.0, G.GUIDE)
	k.rect_light(Vector3(DOOR + 1010.0, -60.0, 60.0), Vector3(200.0, 0.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(0.0, 0.9, -0.42).normalized(), COLD, 5.0, 60.0, 88.0, G.GUIDE)

# 하역장과 통로의 천장에 매단 등. VEIL의 빛이 케이블을 타고 지나가면 왼쪽부터 켜진다(CutLine.LAMPS)
func _highbay(i: int) -> void:
	var x: float = CutLine.LAMPS[i]
	var y: float = CutLine.LAMP_Y
	var iron: Color = Color(0.092, 0.102, 0.108)
	k.card(12.0)
	for s in [-1.0, 1.0]:
		rl.dull(Vector3(x + 15.0 * float(s), LID if x < GATE else VAULT, 0.0), Vector3(x + 15.0 * float(s), y - 18.0, 0.0), 1.1)
	k.put(Kit.S.CONE, Vector3(x, y - 10.0, 0.0), Vector3(27.0, 10.0, 18.0), Kit.M.PAINT, {"tint": iron, "wear": 0.4, "a": Vector4(10.0, 27.0, 1.2, 0.0), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	p.plate(Vector3(x - 17.0, y - 26.0, -8.0), Vector3(x + 17.0, y - 17.0, 8.0), iron * 0.8, 0.4)
	k.put(Kit.S.BALL, Vector3(x, y - 2.0, 0.0), Vector3(15.0, 5.0, 11.0), Kit.M.PANE, {"tint": Color(0.05, 0.055, 0.06), "b": Vector4(0.0, 0.0, 0.8, 1.0)})
	k.uncard()
	# 켜졌을 때의 유리는 켜진 모습에만 담겨 꺼진 유리를 덮는다
	_in("lit")
	k.card(13.0)
	k.kind = Kit.LENS
	k.put(Kit.S.BALL, Vector3(x, y - 1.6, 0.0), Vector3(15.8, 6.0, 11.8), Kit.M.LAMP, {"tint": HUE, "b": Vector4(7.0, 0.0, 0.0, 0.0), "r": 0.1})
	k.kind = Kit.SOLID
	k.uncard()
	k.rect_light(Vector3(x, y + 5.0, 0.0), Vector3(13.0, 0.0, 0.0), Vector3(0.0, 0.0, 9.0), Vector3(0.0, 1.0, 0.0), HUE, float(BULB_POWER[i]), 58.0, 84.0, G.L0 << i)
	_in("near")

# ── 문 안쪽의 통로 ─────────────────────────────────────────

func _inside() -> void:
	_in("near")
	var a: float = GATE + WING
	co.panels([a, a + 118.0, a + 250.0, a + 420.0, X1], VAULT + 60.0, GROUND, CORR_Z, [], {"tint": LINER})
	rl.haunch(a, X1, VAULT, CORR_Z, 60.0, seg(1.0, 54))
	k.solid(Vector3(a, 232.0, CORR_Z), Vector3(X1, 240.0, CORR_Z + 6.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.8, "wear": 0.4}, {"sides": "tb"})
	var rest: Dictionary = {"hurdles": []}
	dev.group = G.DOOR
	dev.base = floors[-1]
	placed = ex.way_out(dev, map, "cut_0", VAULT, CORR_Z, rough(0.95, 55), rest)
	placed.append("hurdle")      # 하역 승강장은 방에 지었다. 게임이 다시 그리지 않게 이름만 올린다

# ── 문틀 ──────────────────────────────────────────────────

func _doors() -> void:
	# 선로의 문은 굴 한가운데에 있다. 문 위의 벽은 케이블과 요원보다 앞에 그려지므로 굽은 천장을 뚫고 올라가면 천장을 검게 덮는다. 천장에 닿는 데서 끝내고, 그 앞은 천장으로 잇는다
	var crown: float = VAULT + ROUND - sqrt(ROUND * ROUND - (BORE + ROUND - SLAB) * (BORE + ROUND - SLAB))
	_frame(PORTAL, CutGate.THICK * 0.5, CutGate.TOP, BORE - 40.0, VAULT - 60.0, seg(0.95, 64), seg(0.95, 64), crown)
	rl.haunch(PORTAL - CutGate.THICK * 0.5 - LINTEL, PORTAL + CutGate.THICK * 0.5 + LINTEL, VAULT, BORE, ROUND, seg(0.95, 64).merged({"from": SLAB - BORE}))
	_frame(DOOR, CutShutter.THICK * 0.5, CutShutter.TOP, DEEP_Z, LID, rough(0.95, 65), seg(1.0, 65))
	_frame(GATE, CutGate.THICK * 0.5, CutGate.TOP, DEEP_Z, LID, rough(0.95, 66), rough(0.95, 66))

# 선로를 가로막는 벽과 거기에 난 문의 틀. 문짝은 게임의 장치다(깊이 -56 부터 44). x 는 문짝의 가운데, half 는 그 반 두께, top 은 열린 자리의 위 끝이다.
# 선로 뒤의 벽기둥, 선로 위를 건너는 벽, 문짝의 뒤 끝을 양옆에서 무는 홈 기둥, 문짝이 내려앉는 문턱으로 되어 있다.
# lid 는 벽기둥의 위 끝이고, crown 은 건너는 벽의 위 끝이다(적지 않으면 lid 와 같다).
func _frame(x: float, half: float, top: float, back: float, lid: float, body: Dictionary, over: Dictionary, crown: float = NAN) -> void:
	_in("near")
	var iron: Dictionary = {"tint": Color(0.098, 0.108, 0.114), "wear": 0.5, "r": 0.8, "b": Vector4(0.8, 0.4, 0.0, 0.0), "takes": true}
	k.solid(Vector3(x - WING, lid, back), Vector3(x + WING, GROUND, FACE), Kit.M.CONCRETE, body, {"sides": "lr"})
	for s in [-1.0, 1.0]:
		var a: float = x + (half + 2.6) * float(s)
		var b: float = x + (half + 12.0) * float(s)
		k.solid(Vector3(minf(a, b), top, FACE), Vector3(maxf(a, b), GROUND, GUIDE), Kit.M.PAINT, iron, {"sides": "lr"})
	_in("over")
	var w: float = half + LINTEL
	var up: float = lid if is_nan(crown) else crown
	k.mass(Vector3(x - w, up, FACE), Vector3(x + w, top, SLAB), {"sides": "lrb", "tol": 5.0, "past": _brow(x)})
	k.block(Vector3(x - w, up, FACE), Vector3(x + w, top - 4.0, SLAB - 0.6), Kit.M.CONCRETE, over)
	k.block(Vector3(x - w - 1.0, top - 15.0, FACE), Vector3(x + w + 1.0, top, SLAB), Kit.M.PAINT, iron)
	k.close()
	for f in [[Vector3(x, top - 7.5, SLAB), Vector2(w, 5.4), Kit.F.WALL], [Vector3(x - w - 1.0, top - 7.5, 0.0), Vector2(56.0, 5.4), Kit.F.SIDE], [Vector3(x + w + 1.0, top - 7.5, 0.0), Vector2(56.0, 5.4), Kit.F.SIDE]]:
		k.mark(Kit.K.HAZARD, f[0], f[1], int(f[2]), Color(0.40, 0.30, 0.035), 0.75, Vector4(17.0, 1.0, 0.0, 0.0))
	_in("near")
	k.reopen(floors[_section(x)])
	k.block(Vector3(x - half - 9.0, GROUND - 0.6, FACE), Vector3(x + half + 9.0, GROUND + 1.0, SLAB - 5.0), Kit.M.STEEL, {"tint": Color(0.090, 0.092, 0.094), "r": 0.4, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true})
	k.close()

# 문 x 의 양옆에서 천장을 이루는 도형들의 번호. 문 위의 벽은 위로 갈수록 뒤쪽부터 굽은 천장에 묻히는데, 그냥 구우면 묻힌 몫이 검게 담겨 천장을 덮는다.
func _brow(x: float) -> PackedInt32Array:
	var out: PackedInt32Array = lids.duplicate()
	for i in k._p.size():
		var e: Dictionary = k._p[i]
		if int(e["s"]) == Kit.S.HOLED and absf((e["at"] as Vector3).x - x) < (e["h"] as Vector3).z + 200.0:
			out.append(i)
	return out

func _section(x: float) -> int:
	for i in SECTIONS.size():
		if x < float(SECTIONS[i][1]):
			return i
	return SECTIONS.size() - 1

# ── 천장의 케이블 ─────────────────────────────────────────

# 보랏빛이 흐르는 굵은 케이블과, 하역장부터 그 밑에 나란히 가는 하늘빛 케이블. 빛은 게임이 이 두 줄의 겉에 그린다(CutLine._draw_runner).
# 빛이 곧게 흐르므로 케이블도 처지지 않게 짧은 간격으로 매단다. 매단 자리의 간격은 고르지 않다.
func _cables() -> void:
	var d := RandomNumberGenerator.new()
	d.seed = 21
	for e in SECTIONS:
		var a: float = maxf(float(e[0]), CutLine.CALL.x + 30.0)
		var b: float = float(e[1])
		if b <= a:
			continue
		_in(str(e[6]))
		k.card(0.0)
		rl.rod(Vector3(a, CutLine.CEILING, 0.0), Vector3(b, CutLine.CEILING, 0.0), 4.4, BLACK, Kit.M.RUBBER)
		if b > DOOR:
			rl.rod(Vector3(a + 30.0 if a == DOOR else a, CutLine.CEILING + 12.0, 0.0), Vector3(b, CutLine.CEILING + 12.0, 0.0), 3.8, BLACK, Kit.M.RUBBER)
		k.uncard()
		var x: float = a + d.randf_range(40.0, 110.0)
		while x < b - 24.0:
			_ring(x, b > DOOR)
			x += d.randf_range(150.0, 290.0)

# 케이블을 문 고리와 그것을 매단 봉. 굴에서는 바로 위의 콘크리트에 박히고, 넓은 데서는 높은 천장에서 내려온다
func _ring(x: float, two: bool) -> void:
	var up: float = CEIL if x < MOUTH else (-104.0 if x > WIDE.x and x < WIDE.y else (LID if x > DOOR and x < GATE else -112.0))
	k.card(5.0)
	for y in [CutLine.CEILING, CutLine.CEILING + 12.0]:
		if y > CutLine.CEILING and not two:
			continue
		k.put(Kit.S.TUBE, Vector3(x, float(y), 0.0), Vector3(6.6, 2.6, 6.6), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.ZINC * 0.42, "a": Vector4(1.8, 0.0, 0.0, 0.0)})
	p.plate(Vector3(x - 2.4, up, -2.0), Vector3(x + 2.4, CutLine.CEILING - 5.0, 2.0), rl.DARK * 1.3, 0.5)
	k.uncard()

# ── 고인 빛 ────────────────────────────────────────────────

func _fills() -> void:
	for e in [[X0, PORTAL, 0.42], [PORTAL, 5000.0, 0.38], [5000.0, WIDE.x, 0.36], [WIDE.x, WIDE.y, 0.34], [WIDE.y, 9150.0, 0.32], [9150.0, DOOR, 0.36], [DOOR, GATE, 0.30], [GATE, X1, 0.46]]:
		rl.fill(float(e[0]), float(e[1]), -30.0, float(e[2]), {"group": G.FILL, "z": 1000.0})

# ── 열차 ──────────────────────────────────────────────────

# 게임이 이름으로 꺼내 달리게 하는 량들과 꼬리의 발판이다. 방의 어느 자리에서나 같은 그림을 쓰므로 방의 등이 아니라 제 등(G.TRAIN)만 받는다.
func _train() -> void:
	var tr: RefCounted = Train.new(k)
	tr.y = GROUND
	tr.z = TRACK_Z
	tr.high = ROOF
	_in("train")
	k.kind = Kit.MOVER
	for i in CARS.size():
		var x: float = STAGE + float(CARS[i][1])
		var half: float = float(CARS[i][2]) * 0.5
		k.sprite = str(CARS[i][0])
		if i == 0:
			tr.head(x - half, x + half)
		else:
			tr.wagon(x - half, x + half, {"tint": tr.NAVY if i == 1 else tr.BRICK})
	k.sprite = "train_step"
	tr.step(STAGE + 1000.0 - CutTrain.STAIR.x * 0.5, STAGE + 1000.0 + CutTrain.STAIR.x * 0.5, CutTrain.STAIR.y)
	k.sprite = ""
	k.kind = Kit.SOLID
	# 굴의 바닥과 벽과 천장. 그려지지 않고 그늘과 되비친 빛만 준다
	var a: float = STAGE - 700.0
	var b: float = STAGE + 1700.0
	k.unseen()
	k.block(Vector3(a, GROUND + 0.5, HALL_Z), Vector3(b, GROUND + 20.0, 400.0), Kit.M.CONCRETE, rough(0.8))
	k.block(Vector3(a, CEIL, BORE - 20.0), Vector3(b, GROUND, BORE), Kit.M.CONCRETE, rough(0.8))
	k.block(Vector3(a, CEIL - 20.0, BORE), Vector3(b, CEIL, 400.0), Kit.M.CONCRETE, rough(0.8))
	k.unfold()
	var mid: float = (a + b) * 0.5
	k.rect_light(Vector3(mid, CEIL + 40.0, 170.0), Vector3(1150.0, 0.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(0.0, 1.0, -0.42).normalized(), Color(0.80, 0.90, 1.0), 9.0, 60.0, 88.0, G.TRAIN)
	k.rect_light(Vector3(mid, GROUND - 60.0, 420.0), Vector3(1150.0, 0.0, 0.0), Vector3(0.0, 60.0, 0.0), Vector3(0.0, -0.1, -1.0).normalized(), Color(1.0, 0.86, 0.70), 1.1, 70.0, 89.0, G.TRAIN)
	for s in [-1.0, 1.0]:      # 량마다 앞뒤에서 스치는 빛. 앞얼굴과 뒷면이 옆구리와 다른 밝기로 보인다
		for e in CARS + [["train_step", 1000.0, 46.0]]:
			k.rect_light(Vector3(STAGE + float(e[1]) + 190.0 * float(s), GROUND - 190.0, 30.0), Vector3(0.0, 0.0, 50.0), Vector3(0.0, 40.0, 0.0), Vector3(-float(s), 0.5, 0.0).normalized(), Color(0.86, 0.92, 1.0), 6.0, 56.0, 84.0, G.TRAIN)
	_in("near")
