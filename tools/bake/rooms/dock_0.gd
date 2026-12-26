extends RefCounted

# 지하 승강장(route_dock). 막 2의 마지막 장소에서 화물 승강기로 내려온 요원이 여기에서 열차를 타고 막 3으로 간다.
#
# 눈이 가는 차례를 먼저 정하고 지었다. 낮은 천장 밑의 밝은 기계실을 지나면 천장이 갑자기 높아지며 둥근 콘크리트 천장이 드러난다.
# 그때까지 그 천장은 어둡다. 접속함을 두고 가면 하늘빛이 케이블을 타고 번지고, 등이 하나씩 켜질 때마다 천장도 밑에서부터 밝아진다.
#
#     -200 ~ 420      화물 승강기 앞. 요원이 막 내려온 칸이 열려 있다
#     420 ~ 1080      벽을 파고 들인 기계실. 증기관, 배전반, 추를 감는 기계가 나란히 있고, 그 앞에 막 2에서 빼앗은 장치가 하나씩 선다
#     1120 ~ 1800     승강장. 뒤쪽 선로에는 서버를 실은 짐차가 서 있다. 앞으로 갈 곳이 어디인지 알려 주는 짐이다
#     1800 ~ 2738     선로. 게임의 열차가 선다. 그 너머로 불 꺼진 관제실의 창과 멈춘 환풍기가 보인다
#     2738 ~ 2862     선로의 문
#     2862 ~ 5200     시설이 새로 판 네모난 굴. 달리는 동안 등과 이음매가 지나가고, 큰 유리창 너머로 막 3의 서버 홀이 잠깐 보인다
#
# 본 것: 워싱턴 지하철의 역은 등을 승강장과 벽 사이의 턱에 숨겨 두고 둥근 콘크리트 천장을 밑에서 비춘다. 그래서 천장이 역에서 가장 큰 등이 된다.
#   여기에서도 벽 밑의 턱(LEDGE)에 등을 숨겼다. 하프라이프의 첫 열차는 타고 가는 동안 시설이 하나씩 지나가는 것으로 어디에 왔는지를 알렸다.
#   여기에서는 뒤쪽 선로의 짐과 굴의 유리창이 그 몫을 한다. 같은 간격으로 늘어선 기둥은 화면에 세로줄로 읽히므로 뼈대의 간격을 모두 다르게 했다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsSubway 의 _dock)와 CutDock, CutGloom, CutGate, CutTrain 의 상수에서 읽는다. 바닥은 y = 420 이다.
#     python tools/bake/bake.py shoot dock_0 --res 0.5 --spp 0.3
#     python tools/bake/bake.py view dock_0 <그림.jpg> --cam "640,160;1400,160;2300,160" [--lit]

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Depot: GDScript = preload("res://tools/bake/parts/Depot.gd")
const Train: GDScript = preload("res://tools/bake/parts/Train.gd")
const PowerParts: GDScript = preload("res://tools/bake/parts/Power.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const Store: GDScript = preload("res://tools/bake/parts/Store.gd")
const DataParts: GDScript = preload("res://tools/bake/parts/Data.gd")

const X0: float = -200.0
const X1: float = 5200.0
const GROUND: float = 420.0
const NEAR: float = 840.0         # 천장의 앞 끝
const TRACK_Z: float = 6.0
const ROOF: float = 130.0         # 바닥에서 열차의 지붕까지
const SLAB: float = Depot.SLAB
const PIT: float = 452.0          # 바닥판의 아랫면
const HITHER: float = 560.0       # 앞 바닥의 끝. 화면 아래로 벗어난 자리다
const LID: float = -300.0         # 화면에 들어오지 않는 높이

const LOBBY_Z: float = -176.0     # 승강기 앞과 기계실의 벽
const CEIL: float = -120.0        # 그 천장
const COVE: float = 74.0
const NICHE: Rect2 = Rect2(424.0, 52.0, 640.0, 368.0)      # 기계실. 벽을 이만큼 파고 들였다
const NICHE_Z: float = -316.0
const LIFT: Rect2 = Rect2(44.0, 188.0, 216.0, 232.0)       # 승강기의 문
const LIFT_Z: float = -352.0

const DEEP_Z: float = -430.0      # 역의 뒷벽
const BOW: float = 330.0          # 둥근 천장의 반지름
const CROWN: float = -262.0       # 그 꼭대기. 앞쪽 끝(z -100)에서는 화면 위로 벗어난다
const LEDGE: float = 92.0         # 천장을 비추는 등을 숨긴 턱의 윗면
const HALL: Vector2 = Vector2(CutDock.DECK.x, CutDock.MOUTH - Depot.WING)
const REAR_Z: float = -286.0      # 뒤쪽 선로의 가운데
const BORE: float = -112.0        # 굴의 벽
const VAULT: float = -140.0       # 굴의 천장
const STAGE: float = 15500.0      # 열차를 짓는 자리. 방의 어디에서도 보이지 않는다
const CARS: Array = [["train_head", 0.0, 180.0], ["train_a", 400.0, 160.0], ["train_b", 700.0, 160.0]]      # 그림 이름, STAGE 에서 잰 가운데, 길이
const RIBS: Array[float] = [1420.0, 1868.0, 2440.0]        # 둥근 천장을 받치는 뼈대

const PALE: Color = Color(0.86, 1.0, 0.90)          # 막 2의 형광등
const PANEL: Color = Color(0.128, 0.148, 0.138)     # 시설의 벽판. 막 2의 녹회색 강철이다
const BLACK: Color = Color(0.020, 0.021, 0.021)     # 케이블의 겉
const CHALK: Color = Color(0.225, 0.235, 0.215)
const DAMP: float = 0.34          # 바닥이 젖은 정도

# 빛 묶음(비트)
enum G { LAMP = 1, LIFT = 2, NICHE = 4, FILL = 8, NEW = 16, VIEW = 32, DEEP = 64, TRAIN = 256, GUIDE = 512, L0 = 1024, L1 = 2048, L2 = 4096, L3 = 8192, L4 = 16384 }
const BULBS: int = G.L0 | G.L1 | G.L2 | G.L3 | G.L4      # VEIL 이 켜고 끄는 등 다섯
const BULB_POWER: Array = [430.0, 480.0, 500.0, 480.0, 260.0]      # 문의 벽에 가까운 등은 약하다. 그러지 않으면 가까운 면이 하얗게 날아간다
const COVE_POWER: float = 24.0    # 턱에 숨긴 등. 다섯 등과 짝을 이루어 켜진다

var k: RefCounted = null
var p: RefCounted = null
var dp: RefCounted = null
var pw: RefCounted = null
var co: RefCounted = null
var so: RefCounted = null
var da: RefCounted = null
var map: Dictionary = MapData.room("route_dock", 0)
var floors: Array[int] = []       # 왼쪽부터 적은 바닥 덩어리들

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF & ~(G.TRAIN | BULBS), "fog_lights": G.LIFT | G.DEEP | G.NICHE,
		"again": {"x": [CutDock.DECK.x - 330.0, X1], "lights": BULBS, "scale": 0.78},
		"fog": 0.00046, "fog_g": 0.42, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.1, "spp": 96, "lens": 2.0, "focus": -430.0},
		"mid": {"scale": 1.0, "spp": 96, "lens": 1.0, "focus": -230.0},
		"near": {"scale": 1.2, "spp": 80, "near": 140.0},
		"rush": {"scale": 0.8, "spp": 80, "near": 140.0},      # 열차가 달리는 굴
		"rows": {"scale": 0.9, "spp": 72, "far": 9000.0, "together": 0.006, "lights": G.VIEW | G.FILL},      # 굴의 유리창 너머. 서버 랙의 앞면과 통로다
		"lane": {"scale": 0.9, "spp": 72, "far": 9000.0, "lights": G.VIEW | G.FILL},
		"over": {"scale": 1.2, "spp": 80, "near": 840.0},      # 문 위의 벽. 케이블의 빛과 문짝과 요원보다 앞에 그린다
		"lit": {"scale": 1.2, "spp": 96, "lights": 0xFFFF & ~G.TRAIN, "lit": true},      # 켜진 등의 유리. 등이 켜진 모습에만 있다
		"train": {"scale": 1.5, "spp": 128, "lights": G.TRAIN, "fog": 0.0},
		"roof": {"scale": 0.2, "spp": 64, "near": 940.0},
		"apron": {"scale": 0.6, "spp": 80, "near": 600.0, "lens": 1.0, "focus": 40.0},
	}

# 켜진 등에서 내려오는 빛줄기. 등이 켜진 모습에만 있다
func beams() -> Array:
	var out: Array = []
	for i in CutDock.LAMPS.size():
		var at := Vector3(CutDock.LAMPS[i], CutGloom.LAMP_Y + 6.0, 0.0)
		out.append({"name": "bulb%d" % i, "from": at, "to": at + Vector3(0.0, 330.0, 0.0), "wide": 40.0, "fog_lights": G.L0 << i, "order": [[0.0, 1.0]], "lit": true})
	return out

func rig() -> Dictionary:
	return {"devices": ["hurdle"], "hosts": [], "ground": GROUND, "slab": [GROUND, PIT, SLAB], "floors": {"over": 3},
		"bulbs": {"x": CutDock.LAMPS, "from": CutDock.DECK.x - 320.0, "ramp": 260.0, "reach": 300.0},
		"loose": CARS.map(func(e: Array) -> String: return str(e[0])) + ["train_step"], "track": Train.rails_of(TRACK_Z, ROOF, CARS + [["train_step", 0.0, CutTrain.STAIR.x]])}

func spots() -> Dictionary:
	var out: Dictionary = {}
	var trip: Array = []      # 열차가 화면의 어디에 있을 때 보이는가. 왼쪽 끝부터 오른쪽 끝까지다
	for i in 15:
		trip.append(X0 + 400.0 * float(i))
	for e in CARS + [["train_step", 1000.0, CutTrain.STAIR.x]]:
		var x: float = STAGE + float(e[1])
		out[str(e[0])] = {"at": [x, GROUND], "moves": trip.map(func(to: float) -> Array: return [to - x, 0.0])}
	return out

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	dp = Depot.new(kit)
	dp.y = GROUND
	dp.z = TRACK_Z
	dp.high = ROOF
	pw = PowerParts.new(kit)
	co = Cool.new(kit)
	so = Store.new(kit)
	da = DataParts.new(kit)
	_floor()
	_apron()
	_roof()
	_lobby()
	_lift()
	_machines()
	_hall()
	_control()
	_shaft()
	_rear()
	_deck()
	_lamps()
	_tunnel()
	_rows()
	_gate()
	_cables()
	_fills()
	dp.cars(STAGE, CARS, G.TRAIN, rough(0.8))

# 시설의 콘크리트. 거푸집의 자국이 가로로 길게 남아 있다
func rough(tint: float = 1.0, seed_: int = 41) -> Dictionary:
	return dp.skin(Parts.CONC_DARK * tint, Vector4(260.0, 92.0, 0.8, 0.5), seed_)

func iron(tone: float = 1.0) -> Dictionary:
	return {"tint": Color(0.092, 0.106, 0.099) * tone, "wear": 0.42, "r": 0.8, "b": Vector4(0.8, 0.3, 0.0, 0.0), "takes": true}

# 화면에는 보이지 않고 빛만 막는 벽
func dark(lo: Vector3, hi: Vector3) -> void:
	k.unseen()
	k.block(lo, hi, Kit.M.CONCRETE, rough(0.8))
	k.unfold()

# ── 바닥 ──────────────────────────────────────────────────

func _floor() -> void:
	k.zone = "near"
	for e in [[X0, HALL.x, LOBBY_Z], [HALL.x, CutDock.MOUTH, DEEP_Z], [CutDock.MOUTH, X1, BORE]]:
		var a: float = float(e[0])
		var b: float = float(e[1])
		var back: float = float(e[2]) - 6.0
		floors.append(k.mass(Vector3(a, GROUND, back), Vector3(b, PIT + 2.0, SLAB), {"sides": "t", "look": "floor", "tol": 6.5, "with": floors[-1] if not floors.is_empty() else -1}))
		k.block(Vector3(a, GROUND, back), Vector3(b, PIT + 2.0, SLAB - 1.0), Kit.M.FLOOR, {"tint": Parts.CONC_DARK * 0.92, "b": Vector4(240.0, DAMP, 0.0, 0.0), "seed": 24, "takes": true})
		k.block(Vector3(a, GROUND - 0.1, SLAB - 5.0), Vector3(b, GROUND + 3.4, SLAB), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.62, "wear": 0.8, "r": 1.4, "b": Vector4(0.0, 0.0, 0.7, 0.6), "seed": 23})
		if b > CutDock.DECK.y:
			dp.sunk_track(maxf(a, CutDock.DECK.y + 4.0), b, 31 + floors.size())
		if b == CutDock.MOUTH:      # 뒤쪽 선로
			dp.z = REAR_Z
			dp.sunk_track(a, HALL.y, 37)
			dp.z = TRACK_Z
		k.close()
	for e in [[300.0, -96.0, 120.0, 26.0], [846.0, -70.0, 96.0, 20.0]]:      # 기계실 앞에 고인 물
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 0.9)
	k.mark(Kit.K.SCUFF, Vector3(560.0, GROUND, -30.0), Vector2(520.0, 60.0), Kit.F.TOP, Color(0.060, 0.062, 0.058), 0.45)

# 앞 바닥. 화면의 아래 3분의 1이고 자막이 앉는 자리라서 이음매와 자국을 모두 옅게 칠한다
func _apron() -> void:
	k.zone = "apron"
	k.solid(Vector3(X0, GROUND, SLAB - 1.0), Vector3(X1, PIT, HITHER), Kit.M.FLOOR, {"tint": Parts.CONC_DARK * 0.84, "b": Vector4(240.0, DAMP * 0.45, 0.0, 0.0), "seed": 24, "takes": true}, {"sides": "t", "look": "apron"})
	var tar := Color(0.016, 0.017, 0.018)
	var deep: float = (HITHER - SLAB) * 0.5
	var x: float = ceilf((X0 - 63.0) / 240.0) * 240.0 + 63.0
	while x < X1:      # 바닥 재질이 이음매를 두는 자리에 맞추어 걷는 바닥의 것과 이어진다
		k.mark(Kit.K.STRIPE, Vector3(x, GROUND, SLAB + deep), Vector2(1.5, deep), Kit.F.TOP, tar, 0.9)
		x += 240.0
	for z in [SLAB + 0.6, 228.2, 401.0]:
		k.mark(Kit.K.STRIPE, Vector3((X0 + X1) * 0.5, GROUND, float(z)), Vector2((X1 - X0) * 0.5, 1.5), Kit.F.TOP, tar, 0.9)
	# 승강기에서 승강장의 앞을 지나 선로로 짐수레가 다닌 자국
	for e in RUTS:
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), 24.0), Kit.F.TOP, Color.BLACK, 0.62, Vector4(5.4, 0.0, 0.0, 0.0), float(e[3]))
	# 선로 옆의 물러서는 선. 칠이 바랬다
	k.mark(Kit.K.STRIPE, Vector3((CutDock.DECK.y + HALL.y) * 0.5, GROUND, 96.0), Vector2((HALL.y - CutDock.DECK.y) * 0.5, 4.0), Kit.F.TOP, CHALK, 0.55)
	for e in [[1210.0, 300.0, 60.0, 34.0], [2310.0, 214.0, 46.0, 26.0], [3480.0, 260.0, 70.0, 30.0]]:      # 기름이 샌 자리
		k.mark(Kit.K.OIL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 0.6)
	k.mark(Kit.K.PATCH, Vector3(1980.0, GROUND, 330.0), Vector2(210.0, 74.0), Kit.F.TOP, Parts.CONC_DARK * 0.52, 0.8)
	k.mark(Kit.K.PATCH, Vector3(3900.0, GROUND, 190.0), Vector2(260.0, 60.0), Kit.F.TOP, Parts.CONC_DARK * 0.55, 0.8)
	k.mark(Kit.K.CRACK, Vector3(620.0, GROUND, 330.0), Vector2(150.0, 60.0), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, 21.0)
	k.mark(Kit.K.SCUFF, Vector3(1400.0, GROUND, 220.0), Vector2(1200.0, 150.0), Kit.F.TOP, Color(0.070, 0.074, 0.068), 0.35)

const RUTS: Array = [[560.0, 176.0, 620.0, 4.0], [566.0, 232.0, 620.0, 4.0], [1780.0, 158.0, 560.0, -6.0], [1786.0, 214.0, 560.0, -6.0]]      # 가운데 x, z, 반 길이, 기운 각도

# ── 천장 ──────────────────────────────────────────────────

func _roof() -> void:
	k.zone = "roof"
	# 승강기 앞과 기계실의 낮은 천장. 오른쪽 끝이 역의 높은 천장으로 트인다
	k.solid(Vector3(X0, LID, LOBBY_Z + COVE), Vector3(HALL.x, CEIL, NEAR), Kit.M.CONCRETE, rough(0.8), {"sides": "rb"})
	for e in [-40.0, 384.0, 1010.0]:
		k.solid(Vector3(float(e) - 13.0, CEIL, LOBBY_Z), Vector3(float(e) + 13.0, CEIL + 25.0, NEAR), Kit.M.CONCRETE, rough(0.7), {"sides": "lrb"})
	k.solid(Vector3(CutDock.MOUTH + CutGate.THICK * 0.5 + Depot.LINTEL, LID, BORE + 60.0), Vector3(X1, VAULT, NEAR), Kit.M.CONCRETE, rough(0.8), {"sides": "lb"})
	for e in JOINTS:
		k.solid(Vector3(float(e) - 10.0, VAULT, BORE), Vector3(float(e) + 10.0, VAULT + 16.0, NEAR), Kit.M.PAINT, iron(0.8), {"sides": "lrb"})
	k.zone = "near"
	dp.haunch(X0, HALL.x, CEIL, LOBBY_Z, COVE, {"tint": Parts.CONC_DARK * 0.72})

# ── 승강기 앞 ─────────────────────────────────────────────

func _lobby() -> void:
	k.zone = "near"
	co.panels([X0, -64.0, LIFT.position.x - 26.0, LIFT.end.x + 26.0, NICHE.position.x - 16.0, 590.0, 806.0, 960.0, NICHE.end.x + 16.0], CEIL + COVE, GROUND, LOBBY_Z, [LIFT, NICHE], {"tint": PANEL})
	# 역과 만나는 벽의 끝. 오른쪽 면이 역의 왼쪽 벽이다
	k.solid(Vector3(NICHE.end.x + 16.0, LID, DEEP_Z), Vector3(HALL.x, GROUND, LOBBY_Z), Kit.M.CONCRETE, rough(0.9, 52), {"sides": "r"})
	k.solid(Vector3(HALL.x - 9.0, CEIL, LOBBY_Z), Vector3(HALL.x + 1.0, GROUND, LOBBY_Z + 9.0), Kit.M.PAINT, iron(1.3), {"sides": "lr"})
	k.solid(Vector3(X0, 232.0, LOBBY_Z), Vector3(LIFT.position.x - 20.0, 240.0, LOBBY_Z + 6.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.8, "wear": 0.4}, {"sides": "tb"})
	# 승강기와 기계실 사이의 벽. 소화전함과 거기로 내려오는 관
	p.cabinet(Vector3(310.0, 300.0, LOBBY_Z), Vector3(362.0, 372.0, LOBBY_Z + 18.0), Color(0.150, 0.040, 0.030))
	k.card(LOBBY_Z + 10.0)
	dp.rod(Vector3(336.0, CEIL + COVE, LOBBY_Z + 9.0), Vector3(336.0, 301.0, LOBBY_Z + 9.0), 4.0, Color(0.120, 0.034, 0.026))
	k.uncard()
	for e in [[-120.0, 150.0], [286.0, 120.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), 110.0, LOBBY_Z), Vector2(20.0, float(e[1])), Kit.F.WALL, Color(0.050, 0.052, 0.044), 0.6, Vector4(8.0, 0.35, 0.0, 0.0))
	for e in [[156.0, 58.0, 150.0], [640.0, 74.0, 190.0], [962.0, 58.0, 150.0]]:      # 천장 밑에 매단 형광등
		co.batten(Vector3(float(e[0]), -64.0, -66.0), float(e[1]), float(e[2]), Vector3(0.0, 0.90, -0.44), CEIL, {"group": G.LAMP, "shine": 5.0, "inner": 60.0, "outer": 88.0})

# 요원이 타고 내려온 화물 승강기. 칸이 열려 있고 속의 등이 바닥까지 새어 나온다
func _lift() -> void:
	k.zone = "mid"
	var a: float = LIFT.position.x
	var b: float = LIFT.end.x
	var wall: Dictionary = {"tint": PANEL * 1.25, "wear": 0.55, "r": 0.6, "b": Vector4(0.8, 0.2, 0.0, 0.0), "takes": true}
	k.solid(Vector3(a - 30.0, GROUND, LIFT_Z), Vector3(b + 30.0, GROUND + 10.0, LOBBY_Z - 6.0), Kit.M.STEEL, {"tint": Color(0.110, 0.114, 0.110), "wear": 0.7, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true}, {"sides": "t"})
	k.solid(Vector3(a - 30.0, 160.0, LIFT_Z - 12.0), Vector3(b + 30.0, GROUND, LIFT_Z), Kit.M.PAINT, wall, {"sides": ""})
	for e in [[a - 18.0, "r"], [b + 4.0, "l"]]:
		k.solid(Vector3(float(e[0]), 160.0, LIFT_Z), Vector3(float(e[0]) + 14.0, GROUND, LOBBY_Z - 41.0), Kit.M.PAINT, wall, {"sides": str(e[1])})
	dark(Vector3(a - 30.0, 156.0, LIFT_Z - 12.0), Vector3(b + 30.0, 168.0, LOBBY_Z - 40.0))
	k.card(LIFT_Z + 8.0)      # 짐이 부딪히는 높이에 덧댄 나무
	for y in [306.0, 352.0, 398.0]:
		k.block(Vector3(a - 18.0, float(y), LIFT_Z), Vector3(b + 18.0, float(y) + 17.0, LIFT_Z + 8.0), Kit.M.BOARD, {"tint": Color(0.150, 0.118, 0.080), "wear": 0.6, "r": 0.8, "b": Vector4(0.0, 0.8, 0.0, 0.0), "seed": int(y)})
	k.uncard()
	k.rect_light(Vector3((a + b) * 0.5, 178.0, -286.0), Vector3(60.0, 0.0, 0.0), Vector3(0.0, 0.0, 14.0), Vector3(0.0, 0.94, 0.34).normalized(), PALE, 74.0, 62.0, 88.0, G.LIFT)
	# 문틀과, 오른쪽으로 걷힌 문짝
	k.zone = "near"
	for x in [a - 12.0, b]:
		k.solid(Vector3(float(x), LIFT.position.y - 12.0, LOBBY_Z - 41.0), Vector3(float(x) + 12.0, GROUND, LOBBY_Z + 7.0), Kit.M.PAINT, iron(1.5), {"sides": "lr"})
	k.solid(Vector3(a, LIFT.position.y - 12.0, LOBBY_Z - 41.0), Vector3(b, LIFT.position.y, LOBBY_Z + 7.0), Kit.M.PAINT, iron(1.5), {"sides": "b"})
	k.card(LOBBY_Z - 20.0)
	k.put(Kit.S.PLATES, Vector3(b - 24.0, (LIFT.position.y + GROUND) * 0.5, LOBBY_Z - 22.0), Vector3(24.0, (GROUND - LIFT.position.y) * 0.5, 3.0), Kit.M.PAINT, {"tint": PANEL * 0.9, "wear": 0.5, "r": 0.6, "a": Vector4(24.0, 0.7, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.3), "takes": true, "seed": 7})
	p.plate(Vector3(b - 51.0, LIFT.position.y, LOBBY_Z - 25.0), Vector3(b - 45.0, GROUND, LOBBY_Z - 18.0), Parts.STEEL * 0.7, 0.6)
	k.uncard()
	k.card(LOBBY_Z + 5.0)      # 부르는 단추
	p.plate(Vector3(b + 22.0, 306.0, LOBBY_Z), Vector3(b + 36.0, 334.0, LOBBY_Z + 5.0), Parts.STEEL * 1.1, 0.4)
	k.uncard()
	pw.lamp_dot(Vector3(b + 29.0, 314.0, LOBBY_Z + 5.4), true)
	pw.lamp_dot(Vector3(b + 29.0, 325.0, LOBBY_Z + 5.4), false)

# ── 기계실 ────────────────────────────────────────────────

# 막 2의 세 장치를 움직이는 기계가 나란히 있다. 게임이 그 앞에 장치를 하나씩 세운다(CutDock.SHOWN 의 x 700, 860, 1020)
func _machines() -> void:
	k.zone = "mid"
	var a: float = NICHE.position.x
	var b: float = NICHE.end.x
	k.solid(Vector3(a - 60.0, GROUND, NICHE_Z - 10.0), Vector3(b + 16.0, GROUND + 10.0, LOBBY_Z - 6.0), Kit.M.FLOOR, {"tint": Parts.CONC_DARK * 0.86, "b": Vector4(240.0, 0.2, 0.0, 0.0), "seed": 26, "takes": true}, {"sides": "t"})
	k.solid(Vector3(a - 60.0, 20.0, NICHE_Z - 20.0), Vector3(b + 60.0, GROUND, NICHE_Z), Kit.M.CONCRETE, rough(1.05, 67), {"sides": ""})
	for e in [[a - 22.0, "r"], [b, "l"]]:
		k.solid(Vector3(float(e[0]), 20.0, NICHE_Z), Vector3(float(e[0]) + 22.0, GROUND, LOBBY_Z - 41.0), Kit.M.CONCRETE, rough(1.0, 68), {"sides": str(e[1])})
	dark(Vector3(a - 60.0, 10.0, NICHE_Z - 20.0), Vector3(b + 60.0, 26.0, LOBBY_Z - 40.0))
	_steam(a)
	# 배전반. 전기를 바닥으로 흘려보내는 장치의 뒤다
	pw.switchgear([786.0, 830.0, 872.0, 930.0], 232.0, GROUND, -236.0, NICHE_Z, "wgp", {"spill": 0.34, "group": G.NICHE})
	pw.tray(786.0, b, 118.0, -240.0, -292.0, [[786.0, b, -282.0, 4.6], [800.0, b, -270.0, 3.6], [812.0, b, -256.0, 4.2]], [], 26.0)
	k.card(-262.0)
	for e in [[808.0, 4.2], [851.0, 3.6], [901.0, 4.6]]:
		dp.rod(Vector3(float(e[0]), 112.0, -266.0), Vector3(float(e[0]), 234.0, -266.0), float(e[1]), BLACK, Kit.M.RUBBER)
	k.uncard()
	_winch()
	k.rect_light(Vector3((a + b) * 0.5, 40.0, -226.0), Vector3(280.0, 0.0, 0.0), Vector3(0.0, 0.0, 12.0), Vector3(0.0, 0.93, -0.36).normalized(), PALE, 26.0, 62.0, 88.0, G.NICHE)
	# 테두리에 댄 강재
	k.zone = "near"
	for x in [a - 14.0, b]:
		k.solid(Vector3(float(x), NICHE.position.y - 14.0, LOBBY_Z - 42.0), Vector3(float(x) + 14.0, GROUND, LOBBY_Z + 6.0), Kit.M.PAINT, iron(1.2), {"sides": "lr"})
	k.solid(Vector3(a, NICHE.position.y - 14.0, LOBBY_Z - 42.0), Vector3(b, NICHE.position.y, LOBBY_Z + 6.0), Kit.M.PAINT, iron(1.2), {"sides": "b"})

# 겉을 싼 굵은 증기관이 벽을 지나고, 가지 하나가 밸브를 거쳐 바닥 밑으로 들어간다
func _steam(a: float) -> void:
	var lag := Color(0.250, 0.258, 0.240)
	const Y: float = 168.0
	const Z: float = -262.0
	k.barrel(a - 22.0, 760.0, Y, Z, 25.0)
	dp.rod(Vector3(a - 22.0, Y, Z), Vector3(760.0, Y, Z), 25.0, lag, Kit.M.GALV, {"wear": 0.3, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true})
	for x in [486.0, 566.0, 668.0, 742.0]:
		dp.rod(Vector3(float(x) - 2.6, Y, Z), Vector3(float(x) + 2.6, Y, Z), 26.2, lag * 0.62, Kit.M.GALV)
	k.unfold()
	k.card(Z)
	k.put(Kit.S.BALL, Vector3(760.0, Y, Z), Vector3(15.0, 25.0, 25.0), Kit.M.GALV, {"tint": lag * 0.9, "wear": 0.3, "takes": true})
	k.uncard()
	for e in [[540.0, 19.0], [700.0, 15.0]]:      # 내려가는 가지
		var x: float = float(e[0])
		var r: float = float(e[1])
		k.card(Z + 6.0)
		dp.post(x, Y + 18.0, GROUND, Z, r, lag * 0.94, Kit.M.GALV, {"wear": 0.3, "takes": true})
		for y in [Y + 34.0, 312.0, GROUND - 6.0]:
			dp.post(x, float(y) - 2.6, float(y) + 2.6, Z, r + 5.0, Parts.STEEL * 0.8)
		k.uncard()
	co.hand_valve(Vector3(700.0, 258.0, Z), 15.0, Vector3.UP, {"turn": 9.0})
	co.gauge(Vector3(620.0, 214.0, Z + 28.0), 11.0, -20.0)
	co.gauge(Vector3(592.0, 214.0, Z + 28.0), 11.0, 34.0)
	for e in [[448.0, 96.0], [598.0, 82.0], [716.0, 90.0]]:      # 천장에 매단 걸이
		p.hanger(Vector3(float(e[0]), Y, Z), 27.0, float(e[1]))
	k.mark(Kit.K.RUN, Vector3(470.0, 250.0, NICHE_Z), Vector2(24.0, 120.0), Kit.F.WALL, Color(0.060, 0.066, 0.050), 0.7, Vector4(8.0, 0.35, 0.0, 0.0))

# 추를 감아올리는 기계. 바닥에 앉힌 통에서 쇠줄이 천장의 도르래로 올라간다
func _winch() -> void:
	const X: float = 1000.0
	const Z: float = -258.0
	var paint := Color(0.110, 0.104, 0.062)
	p.chunk(Vector3(X - 52.0, GROUND - 16.0, Z - 30.0), Vector3(X + 52.0, GROUND, Z + 32.0), Parts.STEEL * 0.6, 0.6)
	for s in [-1.0, 1.0]:
		k.card(Z + 30.0)
		k.put(Kit.S.TAPER, Vector3(X + 40.0 * float(s), GROUND - 48.0, Z + 26.0), Vector3(12.0, 34.0, 4.0), Kit.M.PAINT, {"tint": paint * 1.2, "wear": 0.5, "a": Vector4(1.0, 0.5, 0.0, 1.0)})
		k.uncard()
	k.barrel(X - 34.0, X + 34.0, GROUND - 62.0, Z, 27.0)
	dp.rod(Vector3(X - 34.0, GROUND - 62.0, Z), Vector3(X + 34.0, GROUND - 62.0, Z), 21.0, Parts.STEEL * 0.8, Kit.M.STEEL)
	for i in 9:      # 감긴 쇠줄
		var x: float = X - 26.0 + 6.5 * float(i)
		dp.rod(Vector3(x - 2.6, GROUND - 62.0, Z), Vector3(x + 2.6, GROUND - 62.0, Z), 23.4, Color(0.060, 0.060, 0.056), Kit.M.ROPE)
	for s in [-1.0, 1.0]:
		dp.rod(Vector3(X + 33.0 * float(s) - 2.4, GROUND - 62.0, Z), Vector3(X + 33.0 * float(s) + 2.4, GROUND - 62.0, Z), 30.0, paint, Kit.M.PAINT)
	k.unfold()
	k.card(Z + 8.0)
	dp.rod(Vector3(X + 6.0, GROUND - 84.0, Z + 8.0), Vector3(X + 20.0, 76.0, Z + 8.0), 1.6, Color(0.075, 0.075, 0.070), Kit.M.ROPE)
	k.uncard()
	p.beam(Vector3(944.0, 70.0, Z), Vector3(NICHE.end.x, 70.0, Z), 8.0, 12.0, paint * 0.42, 0.6)

# ── 역 ────────────────────────────────────────────────────

# 천장의 굽은 면 위의 자리. turn 은 벽에서 천장까지의 각도(0~90)이고, off 는 면에서 안쪽으로 나온 길이다
func _bow(turn: float, off: float) -> Vector2:
	var a: float = deg_to_rad(turn)
	return Vector2(CROWN + BOW - (BOW - off) * sin(a), DEEP_Z + BOW - (BOW - off) * cos(a))

func _hall() -> void:
	k.zone = "far"
	var win: Rect2 = CONTROL
	dp.wall_with(HALL.x, HALL.y, CROWN + BOW, GROUND, DEEP_Z, Kit.M.CONCRETE, rough(0.98, 61), [win, Rect2(FAN.x - FAN_R - 26.0, FAN.y - FAN_R - 26.0, (FAN_R + 26.0) * 2.0, (FAN_R + 26.0) * 2.0)], 40.0)
	dp.haunch(HALL.x, HALL.y, CROWN, DEEP_Z, BOW, {"tint": Parts.CONC_DARK * 1.05, "b": Vector4(0.0, 0.0, 0.7, 0.4), "step": 22.0})
	for x in RIBS:
		dp.rib(x, CROWN, GROUND, DEEP_Z, {"half": 17.0, "thick": 20.0, "r": BOW - 20.0, "z1": DEEP_Z + BOW + 5.0, "tint": Parts.CONC_DARK * 0.95})
	# 천장을 가로로 지나는 턱 셋. 밑에서 비춘 빛이 여기에 걸려 줄마다 그늘이 진다
	for e in [[21.0, 6.0, 10.0], [43.0, 6.0, 10.0], [63.0, 6.0, 10.0]]:
		var at: Vector2 = _bow(float(e[0]), 3.0)
		k.card(at.y + 6.0)
		k.put(Kit.S.BOX, Vector3((HALL.x + HALL.y) * 0.5, at.x, at.y), Vector3((HALL.y - HALL.x) * 0.5, float(e[1]), float(e[2])), Kit.M.CONCRETE, {"rot": Vector3(90.0 - float(e[0]), 0.0, 0.0), "tint": Parts.CONC_DARK * 0.95, "r": 1.0, "wear": 0.6, "b": Vector4(0.0, 0.0, 0.7, 0.4), "takes": true})
		k.uncard()
	# 등을 숨긴 턱
	k.solid(Vector3(HALL.x, LEDGE, DEEP_Z), Vector3(HALL.y, LEDGE + 15.0, DEEP_Z + 36.0), Kit.M.CONCRETE, rough(0.9, 63), {"sides": "tb"})
	k.solid(Vector3(HALL.x, LEDGE - 9.0, DEEP_Z + 30.0), Vector3(HALL.y, LEDGE + 17.0, DEEP_Z + 38.0), Kit.M.CONCRETE, rough(1.1, 64), {"sides": "tb"})
	# 벽을 따라가는 관 둘과 케이블 선반. 기계실에서 굴로 간다
	k.card(DEEP_Z + 26.0)
	dp.rod(Vector3(HALL.x, 344.0, DEEP_Z + 26.0), Vector3(HALL.y, 344.0, DEEP_Z + 26.0), 12.0, Color(0.200, 0.208, 0.192), Kit.M.GALV, {"wear": 0.3, "takes": true})
	dp.rod(Vector3(HALL.x, 372.0, DEEP_Z + 24.0), Vector3(HALL.y, 372.0, DEEP_Z + 24.0), 7.0, PANEL * 1.1)
	for x in [1206.0, 1366.0, 1560.0, 1742.0, 1990.0, 2170.0, 2326.0, 2540.0, 2676.0]:
		dp.rod(Vector3(float(x) - 2.4, 344.0, DEEP_Z + 26.0), Vector3(float(x) + 2.4, 344.0, DEEP_Z + 26.0), 14.4, Parts.STEEL * 0.6)
	k.uncard()
	pw.tray(HALL.x, HALL.y, 146.0, DEEP_Z + 40.0, DEEP_Z + 4.0, [[HALL.x, HALL.y, DEEP_Z + 12.0, 4.4], [HALL.x, HALL.y, DEEP_Z + 21.0, 3.4], [1500.0, HALL.y, DEEP_Z + 30.0, 4.0]], [], LEDGE + 16.0)
	for e in [[1300.0, 180.0, 28.0, 150.0], [1660.0, 170.0, 20.0, 130.0], [2380.0, 190.0, 26.0, 140.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), DEEP_Z), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.052, 0.056, 0.046), 0.7, Vector4(8.0, 0.35, 0.0, 0.0))
	# 뼈대의 앞면에 단 비상 유도등. 등이 꺼져 있을 때도 벽 밑과 선로를 훑는다
	for x in RIBS:
		dp.wall_tube(Vector3(x, 252.0, DEEP_Z + 20.0), 13.0, 70.0, G.GUIDE, Color(0.80, 1.0, 0.92))

const CONTROL: Rect2 = Rect2(1960.0, 176.0, 420.0, 92.0)      # 관제실의 창

# 불 꺼진 관제실. 벽에 붙은 노선판과 화면 둘만 켜져 있다. 노선판의 불은 이 역에서 시설 안쪽으로 이어진다
func _control() -> void:
	k.zone = "far"
	var a: float = CONTROL.position.x
	var b: float = CONTROL.end.x
	const BACK: float = -566.0
	const FOOT: float = 306.0
	k.solid(Vector3(a - 140.0, 110.0, BACK - 6.0), Vector3(b + 140.0, FOOT, BACK), Kit.M.PLAIN, {"tint": PANEL * 1.1, "takes": false}, {"sides": ""})
	k.solid(Vector3(a - 140.0, FOOT, BACK), Vector3(b + 140.0, FOOT + 6.0, DEEP_Z - 41.0), Kit.M.PLAIN, {"tint": PANEL * 0.5, "takes": false}, {"sides": "t"})
	dark(Vector3(a - 140.0, 104.0, BACK - 6.0), Vector3(b + 140.0, 112.0, DEEP_Z - 40.0))
	# 노선판
	k.card(BACK + 6.0)
	p.plate(Vector3(a + 40.0, 178.0, BACK), Vector3(b - 70.0, 246.0, BACK + 5.0), Color(0.030, 0.036, 0.034), 0.2)
	var stops: Array = [[a + 66.0, 226.0], [a + 128.0, 226.0], [a + 176.0, 206.0], [a + 252.0, 206.0], [a + 318.0, 196.0]]
	k.kind = Kit.LENS
	for i in stops.size() - 1:
		var from := Vector3(float(stops[i][0]), float(stops[i][1]), BACK + 6.0)
		var to := Vector3(float(stops[i + 1][0]), float(stops[i + 1][1]), BACK + 6.0)
		k.bar(Kit.S.BOX, from, to, 1.3, 0.5, Kit.M.GLOW, {"tint": Color(0.42, 0.66, 0.54), "b": Vector4(0.7, 0.0, 0.0, 0.0), "r": 0.1})
	for i in stops.size():
		k.put(Kit.S.BOX, Vector3(float(stops[i][0]), float(stops[i][1]), BACK + 7.0), Vector3(4.6, 4.6, 0.6), Kit.M.GLOW, {"tint": Color(0.80, 1.0, 0.88) if i == 0 else Color(0.42, 0.66, 0.54), "b": Vector4(2.4 if i == 0 else 1.0, 0.0, 0.0, 0.0), "r": 1.4})
	k.kind = Kit.SOLID
	k.uncard()
	# 창 밑의 책상과 화면. 눈이 창보다 높아서 윗면이 보인다
	k.card(BACK + 70.0)
	k.block(Vector3(a - 30.0, 268.0, BACK + 40.0), Vector3(b + 30.0, 272.0, BACK + 78.0), Kit.M.PLAIN, {"tint": Color(0.090, 0.082, 0.064), "takes": false})
	for e in [[a + 60.0, true], [a + 104.0, false], [a + 196.0, false], [a + 330.0, true], [a + 374.0, false]]:
		k.block(Vector3(float(e[0]) - 16.0, 244.0, BACK + 52.0), Vector3(float(e[0]) + 16.0, 264.0, BACK + 56.0), Kit.M.PLAIN, {"tint": Color(0.020, 0.022, 0.022), "takes": false})
		if bool(e[1]):
			k.kind = Kit.LENS
			k.block(Vector3(float(e[0]) - 14.4, 245.6, BACK + 56.0), Vector3(float(e[0]) + 14.4, 262.4, BACK + 56.6), Kit.M.GLOW, {"tint": Color(0.46, 0.78, 0.66), "b": Vector4(0.9, 0.0, 0.0, 0.0), "r": 0.1})
			k.kind = Kit.SOLID
	k.block(Vector3(a + 258.0, 236.0, BACK + 74.0), Vector3(a + 278.0, 258.0, BACK + 78.0), Kit.M.PLAIN, {"tint": Color(0.022, 0.025, 0.024), "r": 1.6, "takes": false})      # 빈 의자의 등받이
	k.uncard()
	k.rect_light(Vector3((a + b) * 0.5 - 20.0, 214.0, BACK + 60.0), Vector3(150.0, 0.0, 0.0), Vector3(0.0, 30.0, 0.0), Vector3(0.0, 0.1, -1.0).normalized(), Color(0.62, 1.0, 0.82), 0.9, 60.0, 88.0, G.DEEP)
	k.rect_light(Vector3((a + b) * 0.5, 180.0, DEEP_Z - 10.0), Vector3(170.0, 0.0, 0.0), Vector3(0.0, 24.0, 0.0), Vector3(0.0, 0.42, 0.90).normalized(), Color(0.62, 1.0, 0.82), 1.1, 60.0, 88.0, G.DEEP)      # 화면의 빛이 창으로 새어 나온다
	co.sash(a, b, CONTROL.position.y, CONTROL.end.y, DEEP_Z, [a + 132.0, a + 290.0], [], {"tint": Color(0.080, 0.094, 0.088), "wide": 9.0, "deep": 24.0})

const FAN: Vector2 = Vector2(2596.0, 214.0)      # 벽의 구멍에 멈춰 선 환풍기
const FAN_R: float = 70.0

func _shaft() -> void:
	k.zone = "far"
	dp.ventilator(FAN.x, FAN.y, DEEP_Z, FAN_R, {"blades": 5, "turn": 23.0, "skin": rough(0.98, 61), "steel": Color(0.090, 0.104, 0.098)})
	k.solid(Vector3(FAN.x - 150.0, 70.0, -640.0), Vector3(FAN.x + 150.0, 380.0, -630.0), Kit.M.CONCRETE, rough(1.0, 71), {"sides": ""})
	dark(Vector3(FAN.x - 150.0, 60.0, -640.0), Vector3(FAN.x + 150.0, 72.0, DEEP_Z - 40.0))
	k.rect_light(Vector3(FAN.x + 40.0, 92.0, -540.0), Vector3(50.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(-0.2, 0.9, -0.4).normalized(), PALE, 26.0, 60.0, 88.0, G.DEEP)

# 뒤쪽 선로에 서 있는 짐차들. 아직 전기가 들어오지 않은 서버 랙이 실려 있다. 승강장 뒤에서는 짐의 위쪽만 보이고, 선로 쪽에서는 다 보인다
func _rear() -> void:
	k.zone = "mid"
	var tr: RefCounted = Train.new(k)
	tr.y = GROUND
	tr.z = REAR_Z
	tr.high = ROOF
	for e in [[1176.0, 3, 2], [1362.0, 2, 3], [1548.0, 3, 3], [1734.0, 2, 2], [1920.0, 3, 2], [2470.0, 0, 0]]:
		var x: float = float(e[0])
		tr.wagon(x, x + 176.0, {"load": "flat" if int(e[1]) > 0 else "crates", "link": x < 1900.0})
		if int(e[1]) > 0:
			_racks(x + 8.0, int(e[1]))
			_racks(x + 168.0 - RACK * float(e[2]), int(e[2]))

const RACK: float = DataParts.WIDE

# 받침에 얹어 띠로 묶은 서버 랙 n 대. x 는 왼쪽 끝이다
func _racks(x: float, n: int) -> void:
	var foot: float = GROUND - 42.0 - 9.0
	var top: float = foot - 72.0
	var z1: float = REAR_Z + 30.0
	var e: float = x + RACK * float(n)
	var tone := Color(0.118, 0.132, 0.142)      # 막 3의 랙과 같은 칠인데, 녹색 기가 도는 등 밑이라 푸른 기를 덜어 적는다
	var d: RandomNumberGenerator = da.dice(Vector3(x, foot, z1))
	k.solid(Vector3(x, top, REAR_Z - 26.0), Vector3(e, foot, z1 - 3.0), Kit.M.PLAIN, da.flat(tone * 0.8), {"sides": "lrt"})
	k.card(z1)
	for i in n:
		da.servers(x + RACK * float(i), x + RACK * float(i + 1), foot, z1, tone * d.randf_range(0.92, 1.08), 0.0, 0.0, d)
	for q in [0.30, 0.72]:      # 묶은 띠
		k.block(Vector3(x - 0.6, lerpf(top, foot, float(q)) - 1.6, z1), Vector3(e + 0.6, lerpf(top, foot, float(q)) + 1.6, z1 + 1.4), Kit.M.TARP, {"tint": Color(0.300, 0.310, 0.290), "wear": 0.3, "r": 0.3})
	k.block(Vector3(x - 1.0, top - 2.0, z1 - 3.0), Vector3(e + 1.0, top + 1.0, z1 + 1.0), Kit.M.PLAIN, da.flat(tone * 1.5))
	k.uncard()
	k.card(z1 + 2.0)      # 나무 받침
	k.block(Vector3(x - 3.0, foot, REAR_Z - 28.0), Vector3(e + 3.0, foot + 3.0, z1 + 2.0), Kit.M.BOARD, {"tint": Color(0.180, 0.142, 0.096), "wear": 0.5})
	for i in 3:
		var bx: float = lerpf(x, e - 8.0, float(i) * 0.5)
		k.block(Vector3(bx, foot + 3.0, REAR_Z - 28.0), Vector3(bx + 8.0, foot + 9.0, z1 + 1.0), Kit.M.BOARD, {"tint": Color(0.130, 0.102, 0.070), "wear": 0.5})
	k.uncard()

# 승강장. 바닥까지 꽉 찬 콘크리트 단이고, 오른쪽 끝이 바로 선로의 끝이다
func _deck() -> void:
	k.zone = "near"
	var a: float = CutDock.DECK.x
	var b: float = CutDock.DECK.y
	var y: float = CutDock.DECK.z
	k.mass(Vector3(a, y, LOBBY_Z), Vector3(b, GROUND, SLAB), {"sides": "tlr", "tol": 5.0})
	k.block(Vector3(a, y, LOBBY_Z), Vector3(b, GROUND, SLAB - 0.6), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.80, "r": 1.4, "wear": 0.8, "b": Vector4(170.0, 0.0, 0.9, 0.6), "seed": 63, "takes": true})
	k.block(Vector3(a - 0.4, y - 0.2, SLAB - 7.0), Vector3(b + 0.4, y + 7.0, SLAB), Kit.M.PAINT, {"tint": Parts.LIP * 0.60, "wear": 0.62, "r": 0.8, "b": Vector4(0.5, 0.0, 0.0, 0.0)})      # 모서리를 두른 강재
	for x in [a - 0.4, b - 6.6]:
		k.block(Vector3(float(x), y - 0.2, LOBBY_Z), Vector3(float(x) + 7.0, y + 7.0, SLAB), Kit.M.PAINT, {"tint": Parts.LIP * 0.46, "wear": 0.62, "r": 0.8, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	k.close()
	k.card(SLAB + 2.0)
	for x in [a + 52.0, a + 236.0, a + 470.0, a + 646.0]:      # 앞면에 박은 고무 받이
		k.block(Vector3(float(x) - 7.0, y + 20.0, SLAB - 1.0), Vector3(float(x) + 7.0, GROUND - 12.0, SLAB + 5.0), Kit.M.RUBBER, {"tint": BLACK, "r": 1.4})
	k.uncard()
	for x in [a + 140.0, a + 352.0, a + 560.0]:      # 앞면에 묻은 유도등. 앞 바닥을 비추며 단의 높이를 알린다
		k.card(SLAB + 2.0)
		p.plate(Vector3(float(x) - 21.0, y + 15.0, SLAB - 1.0), Vector3(float(x) + 21.0, y + 24.0, SLAB + 2.0), Parts.STEEL * 0.5, 0.4)
		k.uncard()
		dp.lens(Vector3(float(x), y + 20.0, SLAB + 2.6), Vector3(17.0, 0.0, 0.0), Vector3(0.0, 1.8, 1.2), Vector3(0.0, 0.62, 0.78), 34.0, {"group": G.GUIDE, "col": Color(0.80, 1.0, 0.92), "shine": 2.6, "inner": 56.0, "outer": 88.0})
	k.mark(Kit.K.STRIPE, Vector3((a + b) * 0.5, y, 30.0), Vector2((b - a) * 0.5 - 12.0, 3.0), Kit.F.TOP, CHALK, 0.6)      # 물러서는 선
	k.mark(Kit.K.SCUFF, Vector3((a + b) * 0.5, y, -40.0), Vector2((b - a) * 0.5 - 10.0, 60.0), Kit.F.TOP, Color(0.060, 0.062, 0.056), 0.5)
	k.mark(Kit.K.SOOT, Vector3((a + b) * 0.5, GROUND - 8.0, SLAB), Vector2((b - a) * 0.5, 16.0), Kit.F.WALL, Color(0.020, 0.020, 0.020), 0.7)
	k.mass(Vector3(b, 356.0, TRACK_Z - 30.0), Vector3(b + 4.0, 398.0, TRACK_Z + 30.0), {"sides": "tr", "tol": 4.0})      # 열차의 꼬리가 닿는 고무
	k.block(Vector3(b, 356.0, TRACK_Z - 30.0), Vector3(b + 4.0, 398.0, TRACK_Z + 30.0), Kit.M.RUBBER, {"tint": BLACK * 1.5, "r": 1.4})
	k.close()
	# 딛고 올라서는 화물 상자
	var c: Vector3 = CutDock.CRATE
	p.container(c.x, c.y, y, y - c.z, -52.0, 45.0, Color(0.110, 0.128, 0.098), 0.42)
	dp.lip(c.x, c.y, c.z, 4.0, 45.0)
	# 뒤쪽에 쌓아 둔 짐. 요원의 줄보다 한참 뒤다
	var d := RandomNumberGenerator.new()
	d.seed = 9
	for e in [[1342.0, 48.0, 42.0, 1], [1562.0, 54.0, 40.0, 7], [1618.0, 40.0, 28.0, 0]]:
		k.card(-112.0)
		so.load_(int(e[3]), float(e[0]) - float(e[1]) * 0.5, float(e[0]) + float(e[1]) * 0.5, y, -160.0, -112.0, float(e[2]), d, 0.9)
		k.uncard()

# ── 등 ────────────────────────────────────────────────────

# VEIL 이 켜고 끄는 등 다섯과, 저마다 짝을 이루어 천장을 밑에서 비추는 턱의 등
func _lamps() -> void:
	for i in CutDock.LAMPS.size():
		var x: float = CutDock.LAMPS[i]
		var group: int = G.L0 << i
		k.zone = "near"
		dp.highbay(x, CutGloom.LAMP_Y, LID, float(BULB_POWER[i]), group)
		var a: float = HALL.x + 24.0 if i == 0 else (x + CutDock.LAMPS[i - 1]) * 0.5 + 6.0
		var b: float = HALL.y - 24.0 if i == CutDock.LAMPS.size() - 1 else (x + CutDock.LAMPS[i + 1]) * 0.5 - 6.0
		k.zone = "far"
		k.card(DEEP_Z + 21.0)
		p.plate(Vector3(a, LEDGE - 5.0, DEEP_Z + 14.0), Vector3(b, LEDGE, DEEP_Z + 26.0), Parts.STEEL * 0.4, 0.4)
		k.uncard()
		k.zone = "lit"
		k.card(DEEP_Z + 22.0)
		k.kind = Kit.LENS
		k.block(Vector3(a + 4.0, LEDGE - 7.4, DEEP_Z + 16.0), Vector3(b - 4.0, LEDGE - 5.0, DEEP_Z + 24.0), Kit.M.LAMP, {"tint": Depot.HUE, "b": Vector4(3.4, 0.0, 0.0, 0.0), "r": 0.1})
		k.kind = Kit.SOLID
		k.uncard()
		k.rect_light(Vector3((a + b) * 0.5, LEDGE - 8.0, DEEP_Z + 20.0), Vector3((b - a) * 0.5, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, -0.84, 0.54).normalized(), Depot.HUE, COVE_POWER, 62.0, 88.0, group)
	k.zone = "near"

# ── 굴 ────────────────────────────────────────────────────

const JOINTS: Array[float] = [3290.0, 4330.0, 4760.0]      # 천장을 건너는 보
const VIEW: Rect2 = Rect2(3560.0, 58.0, 640.0, 304.0)      # 서버 홀로 낸 유리창
const FRONT: float = -330.0                                # 그 홀에 늘어선 랙의 앞면
const AISLES: Array = [[3592.0, 3732.0, -1330.0, [[-560.0, 30.0], [-900.0, 19.0], [-1160.0, 18.0]]], [3916.0, 4046.0, -1120.0, [[-560.0, 25.0], [-880.0, 19.0]]]]      # 랙 사이의 통로. 왼쪽, 오른쪽, 끝, 등들

# 시설이 새로 판 네모난 굴. 벽은 강판이고, 달리는 동안 등과 이음매와 배전함이 지나간다
func _tunnel() -> void:
	k.zone = "rush"
	var a: float = CutDock.MOUTH + Depot.WING
	var wall: int = co.panels([a, 3094.0, 3290.0, VIEW.position.x - 26.0, 3770.0, 3990.0, VIEW.end.x + 26.0, 4330.0, 4600.0, 4760.0, 4990.0, X1], VAULT + 60.0, GROUND, BORE, [VIEW], {"tint": PANEL * 1.05})
	da.glazing(wall, VIEW, BORE, [3772.0, 3988.0], [], {"wide": 5.0, "tall": 6.0})
	dp.haunch(a, X1, VAULT, BORE, 60.0, rough(1.0, 54))
	for x in JOINTS:
		k.solid(Vector3(x - 12.0, VAULT + 60.0, BORE), Vector3(x + 12.0, GROUND, BORE + 14.0), Kit.M.PAINT, iron(0.9), {"sides": "lr"})
	pw.tray(a, X1, 32.0, BORE + 46.0, BORE + 4.0, [[a, X1, BORE + 14.0, 4.4], [a, X1, BORE + 24.0, 3.4], [a, X1, BORE + 34.0, 4.0]], [], VAULT)
	dp.rod(Vector3(a, 390.0, BORE + 14.0), Vector3(X1, 390.0, BORE + 14.0), 8.0, Color(0.200, 0.208, 0.192), Kit.M.GALV, {"wear": 0.3})
	for e in [[3180.0, 34.0, 112.0, 214.0], [4470.0, 26.0, 120.0, 206.0], [4660.0, 40.0, 108.0, 216.0]]:
		p.cabinet(Vector3(float(e[0]) - float(e[1]), float(e[2]), BORE), Vector3(float(e[0]) + float(e[1]), float(e[3]), BORE + 24.0), PANEL * 1.1)
		pw.lamp_dot(Vector3(float(e[0]) - float(e[1]) * 0.5, float(e[2]) + 13.0, BORE + 25.0), true)
	for e in [[3010.0, 260.0], [3420.0, 260.0], [4560.0, 260.0], [4900.0, 260.0]]:
		dp.wall_tube(Vector3(float(e[0]), 78.0, BORE), 34.0, float(e[1]), G.NEW, PALE)

# 유리창 너머의 서버 홀. 층층이 쌓은 랙 사이로 통로가 깊이 들어간다. 막 3의 서버 홀(server_hall_1)과 같은 부품이다
func _rows() -> void:
	k.zone = "rows"
	var x: float = 3430.0
	for e in AISLES + [[4340.0, 4340.0]]:
		da.pod(x, float(e[0]), GROUND, 4, FRONT, 2.0)
		x = float(e[1])
	for e in AISLES:
		da.canyon(float(e[0]), float(e[1]), GROUND, 4, FRONT - 4.0, float(e[2]), e[3], G.VIEW, {"tone": 2.0})      # 앞면을 랙보다 조금 물려야 층 사이로 옆면의 속이 비치지 않는다
	var col: Color = DataParts.ICE
	k.solid(Vector3(3400.0, GROUND, FRONT - 2.0), Vector3(4370.0, GROUND + 8.0, BORE - 40.0), Kit.M.PLAIN, {"tint": Color(0.120, 0.136, 0.172), "r": 0.0, "takes": true}, {"sides": "t", "look": "floor"})
	k.block(Vector3(2800.0, -300.0, -1500.0), Vector3(5000.0, GROUND, -1480.0), Kit.M.PLAIN, {"tint": DataParts.SHELL * 1.1, "r": 0.0, "takes": false, "b": Vector4(0.0, 0.5, 0.0, 0.0)})      # 홀의 먼 벽
	for q in [3400.0, 4364.0]:      # 양옆으로 새는 빛을 막는다
		dark(Vector3(float(q), -320.0, -1500.0), Vector3(float(q) + 6.0, GROUND, BORE - 40.0))
	dark(Vector3(3400.0, -330.0, -1500.0), Vector3(4370.0, -320.0, BORE - 40.0))
	k.rect_light(Vector3(3880.0, 210.0, -1420.0), Vector3(470.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, -0.45, -0.9).normalized(), col, 2.2, 60.0, 88.0, G.VIEW)
	k.rect_light(Vector3(3880.0, 96.0, BORE - 62.0), Vector3(450.0, 0.0, 0.0), Vector3(0.0, 0.0, 18.0), Vector3(0.0, 0.66, -0.75).normalized(), col, 3.4, 62.0, 88.0, G.VIEW)
	k.rect_light(Vector3(3880.0, 180.0, BORE + 5.0), Vector3(300.0, 0.0, 0.0), Vector3(0.0, 100.0, 0.0), Vector3(0.0, 0.5, 0.866), col, 2.0, 62.0, 88.0, G.NEW)      # 유리를 지나 굴의 바닥으로 넘어오는 빛
	k.zone = "near"

func _gate() -> void:
	dp.frame(CutDock.MOUTH, CutGate.THICK * 0.5, CutGate.TOP, DEEP_Z, LID, floors[1], rough(0.95, 66), rough(0.95, 66))

# ── 천장의 케이블 ─────────────────────────────────────────

# 보랏빛이 흐르는 굵은 케이블과 그 밑의 하늘빛 케이블. 빛은 게임이 이 두 줄의 겉에 그리므로 처지지 않게 짧은 간격으로 매단다
func _cables() -> void:
	var d := RandomNumberGenerator.new()
	d.seed = 21
	for e in [[X0, HALL.x, CEIL, "near"], [HALL.x, CutDock.MOUTH, LID, "near"], [CutDock.MOUTH, X1, VAULT, "rush"]]:
		var a: float = float(e[0])
		var b: float = float(e[1])
		k.zone = str(e[3])
		k.card(0.0)
		dp.rod(Vector3(a, CutDock.CEILING, 0.0), Vector3(b, CutDock.CEILING, 0.0), 4.4, BLACK, Kit.M.RUBBER)
		dp.rod(Vector3(a, CutDock.CEILING + 12.0, 0.0), Vector3(b, CutDock.CEILING + 12.0, 0.0), 3.8, BLACK, Kit.M.RUBBER)
		k.uncard()
		var x: float = a + d.randf_range(40.0, 110.0)
		while x < b - 24.0:
			dp.ring(x, CutDock.CEILING, float(e[2]), true)
			x += d.randf_range(150.0, 290.0)
	k.zone = "near"

# ── 고인 빛 ────────────────────────────────────────────────

func _fills() -> void:
	for e in [[X0, HALL.x, 0.34], [HALL.x, CutDock.MOUTH, 0.28], [CutDock.MOUTH, X1, 0.32]]:
		dp.fill(float(e[0]), float(e[1]), -30.0, float(e[2]), {"group": G.FILL, "z": 1000.0, "col": Color(0.78, 0.94, 0.90)})
	# 등이 꺼져 있어도 승강장의 앞면과 선로가 바닥과 갈려 보이게 하는 옅은 빛
	k.rect_light(Vector3(1460.0, 236.0, 660.0), Vector3(330.0, 0.0, 0.0), Vector3(0.0, 40.0, 0.0), Vector3(0.0, 0.26, -0.965), Color(0.80, 1.0, 0.92), 10.0, 52.0, 88.0, G.GUIDE)
	k.rect_light(Vector3(2280.0, 0.0, 60.0), Vector3(260.0, 0.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(0.0, 0.9, -0.42).normalized(), Color(0.80, 1.0, 0.94), 4.4, 60.0, 88.0, G.GUIDE)
	k.rect_light(Vector3(CutDock.MOUTH - 90.0, 120.0, -30.0), Vector3(16.0, 0.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(-0.5, 0.86, 0.0), Color(0.80, 1.0, 0.92), 60.0, 56.0, 86.0, G.GUIDE)
