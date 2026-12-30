extends RefCounted

# 무너지는 터널(4막). 선로가 깔린 긴 갱도이고, 왼쪽에서 무너지며 쫓아온다. 요원은 걸어서 달아나다가 열차에 올라타 달리고, 선로가 끊긴 구덩이를 뛰어 건넌다.
# 열차의 차체(깊이 LANE)가 요원의 줄(깊이 0)을 앞뒤로 덮으므로, 바닥에서 지붕까지(y 600 부터 470) 그 깊이에는 아무것도 서 있지 않는다. 턱과 다리의 기둥은 모두 그 뒤에 선다.
#
# 달리는 동안에는 열차가 화면의 아래를 가린다. 그래서 바뀌어 보이는 것은 벽의 위쪽과 어깨와 천장에 있다. 구간마다 벽의 재료와 깊이와 빛이 다르다.
#
#     -300 ~ 760      들어선 자리. 천장이 뚫려 위층 바닥이 설비를 실은 채 내려왔고, 그 틈으로 빛이 떨어진다
#     760 ~ 2114      강재 버팀틀과 흙막이 널. 왼쪽으로 갈수록 휘고 빠져 있다. 끝에 통나무 동발을 여럿 덧세웠다(벽이 잠깐 버티는 자리)
#     2114 ~ 3340     수직갱의 밑. 천장이 위로 뚫렸고 줄이 끊긴 승강통이 떨어져 있다. 그 뒤로 물 관이 지나간다
#     3340 ~ 4280     갱도가 위아래 둘로 갈라진다. 위층의 바닥이 높은 다리로 이어진다
#     4290 ~ 5104     광석을 캐낸 빈방. 굵기가 저마다 다른 암반 기둥이 천장을 받친다
#     5104 ~ 5586     열차를 기다리는 동안 벽이 버티는 자리와 가로 갱도의 어귀
#     5586 ~ 6950     가장 성한 구간. 작업등이 이어지고 신호기와 배전함이 있다. 열차가 여기에 선다
#     6952 ~ 7288     다시 뚫린 천장
#     7288 ~ 8640     배선 통로가 지나는 구간. 둘째 다리가 선로 위를 건넌다
#     8640 ~ 9600     광석을 캐낸 넓은 방. 벽이 멀리 물러나고 암반 기둥 하나와 저장통이 서 있다
#     9600 ~ 10210    셋째 다리
#     10210 ~ 11662   옛 갱도. 널이 없는 맨 암벽을 통나무 동발로 받쳤다. 등이 거의 꺼져 있다
#     11662 ~ 12058   바닥과 천장이 함께 꺼진 구덩이(11700 부터 12020). 위에서 빛이 떨어져 건너편 턱이 보인다
#     12058 ~ 12920   건너편 턱과 출구가 난 격벽
#
# 게임과 맞물리는 자리는 배치 자료(MapsHazard 의 route_collapse)와 CutMine 의 상수에서 읽는다. 바닥은 y = 600 이다. 무너져 오는 흙벽은 게임이 그린다.
#     python tools/bake/bake.py shoot collapse_0 --res 0.5 --spp 0.2

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Fall: GDScript = preload("res://tools/bake/parts/Fall.gd")
const Train: GDScript = preload("res://tools/bake/parts/Train.gd")
const Depot: GDScript = preload("res://tools/bake/parts/Depot.gd")

const NAME: String = "collapse_0"
const WIDE: float = 12620.0
const GROUND: float = 600.0
const X0: float = -300.0
const X1: float = 12920.0
const TRACK_Z: float = 6.0          # 선로의 가운데. 레일 둘이 -18 과 30 에 놓인다
const LANE: Vector2 = Vector2(-36.0, 48.0)      # 열차의 차체가 지나는 깊이(Train.WIDE)
const ROOF: float = 130.0           # 바닥에서 열차의 지붕까지(CutTrain.TALL)
const SLAB: float = Depot.SLAB      # 선로를 얹은 바닥의 앞면
const BRINK: float = CutMine.BRINK  # 선로가 끊긴 자리와 건너편 턱의 끝
const LAND: float = CutMine.LAND
const PIT: float = 1010.0           # 구덩이의 바닥. 화면에 들어오지 않는다
const OPEN: Array = [[352.0, 742.0], [2478.0, 2708.0], [6952.0, 7288.0], [11662.0, 12058.0]]      # 천장이 뚫린 네 자리. 둘째는 수직갱이다
const CROSS: Vector2 = Vector2(5330.0, 5570.0)              # 가로 갱도의 어귀
const DEEP: float = -1900.0
const FORK: Vector2 = Vector2(3780.0, 4040.0)               # 두 층으로 갈라진 갱도의 입
const FORK_Z: float = -1560.0
const TIER: Vector2 = Vector2(342.0, 372.0)                 # 두 층을 가르는 바닥의 윗면과 밑면
const VAULT: Vector2 = Vector2(4290.0, 5104.0)              # 암반 기둥만 남기고 캐낸 빈방과 그 뒷벽
const VAULT_Z: float = -1180.0
# 빈방의 기둥 [왼쪽, 오른쪽, 뒤, 앞]. 캐다가 남긴 것이라 굵기가 저마다 다르다
const STUMPS: Array = [[4446.0, 4512.0, -500.0, -330.0], [4672.0, 4818.0, -560.0, -290.0], [4972.0, 5014.0, -470.0, -310.0],
	[4850.0, 4980.0, -960.0, -760.0]]
const HALL: Vector2 = Vector2(8640.0, 9600.0)               # 넓은 방의 두 끝과 뒷벽
const HALL_Z: float = -1250.0
const PILLAR: Vector2 = Vector2(8986.0, 9136.0)             # 그 방에 남긴 암반 기둥
const OLD: Vector2 = Vector2(10210.0, 11662.0)                # 널이 없는 옛 갱도
const HEAD: float = 12350.0          # 출구가 난 격벽의 왼쪽 면
const SETS: Array = [84.0, 306.0, 790.0, 1052.0, 1352.0, 1668.0, 1904.0, 2114.0, 2386.0, 2470.0, 2716.0, 2950.0, 3180.0, 3340.0, 3590.0, 5314.0, 5586.0, 5852.0, 6134.0, 6426.0, 6676.0, 6906.0,
	7332.0, 7616.0, 7902.0, 8072.0, 8408.0, 9636.0, 9900.0, 10180.0, 12084.0, 12292.0]      # 강재 버팀틀의 자리
const LOGS: Array = [10296.0, 10550.0, 10772.0, 11066.0, 11264.0, 11500.0, 11638.0]             # 통나무 동발의 자리
const LAMPS: Array = [[172.0, 262.0, 0.0], [930.0, 250.0, 0.0], [1212.0, 254.0, 700.0], [1520.0, 250.0, 1000.0], [1790.0, 256.0, 1250.0], [2040.0, 250.0, 0.0],
	[2214.0, 252.0, 1300.0], [2410.0, 256.0, 0.0], [2830.0, 250.0, 1400.0], [3064.0, 254.0, 1100.0], [3262.0, 250.0, 0.0], [3466.0, 252.0, 1500.0], [3646.0, 256.0, 1100.0], [5208.0, 252.0, 1500.0],
	[5720.0, 252.0, 1500.0], [6000.0, 250.0, 1500.0], [6284.0, 254.0, 1500.0], [6580.0, 250.0, 1400.0], [6840.0, 260.0, 0.0],
	[7430.0, 254.0, 1100.0], [7760.0, 250.0, 0.0], [8246.0, 252.0, 1500.0], [8556.0, 250.0, 0.0], [9700.0, 256.0, 0.0], [9912.0, 250.0, 1500.0], [10230.0, 254.0, 0.0], [10660.0, 262.0, 1000.0], [10960.0, 250.0, 0.0], [11350.0, 266.0, 760.0], [11580.0, 250.0, 0.0], [12190.0, 250.0, 1300.0]]
const STAGE: float = 15700.0        # 열차와 잔해를 짓는 자리. 방의 어디에서도 보이지 않는다
const CARS: Array = [["train_head", 0.0, 180.0], ["train_a", 400.0, 160.0], ["train_b", 700.0, 160.0]]      # 그림 이름, STAGE 에서 잰 가운데, 길이
const HEAPS_AT: Array = [1250.0, 1450.0]

# 16~128 은 작업등이 저마다 하나씩 쓴다(Common._own)
enum G { FILL = 1, FALL = 2, CROSS = 4, DOOR = 8, EARTH = 256, LATE = 512, LOW = 1024, TRAIN = 2048, PIT = 4096, SHAFT = 8192 }

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var f: RefCounted = null
var dp: RefCounted = null
var map: Dictionary = MapData.room("route_collapse", 0)
var placed: Array[String] = []
var floors: Array[int] = []
var glow: Array = []

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF & ~G.TRAIN, "fog_lights": G.CROSS | G.LOW,
		"fog": 0.00046, "fog_g": 0.42, "amb": Vector4(0.0070, 0.0072, 0.0075, 0.026),
		"fog_tint": Vector4(0.985, 0.99, 1.0, 0.0), "fog_room": Vector4(240.0, 1200.0, 0.32, 0.6),
	}

func zones() -> Dictionary:
	var on: int = 0xFFFF & ~(G.EARTH | G.TRAIN)
	return {
		"far": {"scale": 0.50, "spp": 96, "lights": on},
		"cross": {"scale": 0.80, "spp": 80, "lights": on},      # 가로 갱도의 속. 비스듬한 널벽은 성기게 구우면 널 사이의 틈이 끊겨 보인다
		"wall": {"scale": 0.76, "spp": 80, "lights": on},
		"near": {"scale": 1.00, "spp": 72, "lights": on},
		"rush": {"scale": 0.46, "spp": 80, "lights": on},      # 열차로 지나가는 구간. 한눈에 오래 머물지 않는다
		"earth": {"scale": 0.36, "spp": 64, "lights": G.EARTH},
		"train": {"scale": 1.5, "spp": 128, "lights": G.TRAIN, "fog": 0.0},
	}

func beams() -> Array:
	return [
		{"name": "fall", "from": Vector3(600.0, -150.0, -64.0), "to": Vector3(706.0, GROUND, -64.0), "wide": 15.0, "fog_lights": G.FALL, "behind": -64.0, "eye": 640.0, "floor": 580.0, "soft": [0.0, 70.0, 30.0], "order": [[-64.0, 1.0]]},
		{"name": "shaft", "from": Vector3(2580.0, -150.0, -150.0), "to": Vector3(2606.0, GROUND, -150.0), "wide": 13.0, "fog_lights": G.SHAFT, "behind": -150.0, "eye": 2590.0, "floor": 576.0, "soft": [0.0, 70.0, 30.0], "order": [[-150.0, 1.0]]},
		{"name": "late", "from": Vector3(7026.0, -150.0, -80.0), "to": Vector3(6986.0, GROUND, -80.0), "wide": 13.0, "fog_lights": G.LATE, "behind": -80.0, "eye": 6900.0, "floor": 576.0, "soft": [0.0, 70.0, 30.0], "order": [[-80.0, 1.0]]},
		{"name": "pit", "from": Vector3(11836.0, -150.0, -80.0), "to": Vector3(11912.0, 760.0, -80.0), "wide": 15.0, "fog_lights": G.PIT, "behind": -80.0, "eye": 11860.0, "floor": 740.0, "soft": [0.0, 90.0, 40.0], "order": [[-80.0, 1.0]]},
	] + glow

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 14.0, SLAB], "moves": [],
		"loose": CARS.map(func(e: Array) -> String: return str(e[0])) + ["train_step"] + CutMine.Heap.NAMES, "track": Train.rails_of(TRACK_Z, ROOF, CARS + [["train_step", 0.0, CutTrain.STAIR.x]])}

# 열차가 화면의 어디에 있을 때 보이는가. 왼쪽 끝부터 구덩이의 끝까지다. 잔해는 놓인 자리에서만 보인다
func spots() -> Dictionary:
	var out: Dictionary = {}
	var trip: Array = []
	for i in 32:
		trip.append(X0 + 400.0 * float(i))
	for e in CARS + [["train_step", 1000.0, CutTrain.STAIR.x]]:
		var x: float = STAGE + float(e[1])
		out[str(e[0])] = {"at": [x, GROUND], "moves": trip.map(func(to: float) -> Array: return [to - x, 0.0])}
	for i in 2:
		var x: float = STAGE + float(HEAPS_AT[i])
		var on: Array = CutMine.HEAPS.filter(func(e: Array) -> bool: return int(e[1]) == i)
		out[CutMine.Heap.NAMES[i]] = {"at": [x, GROUND], "moves": on.map(func(e: Array) -> Array: return [float(e[0]) - x, 0.0])}
	return out

# 무너진 정도. 왼쪽 끝이 1 이고 가운데가 0 이며, 넓은 방을 지나면 다시 오른다. 건너편 턱은 성하다
static func hurt(x: float) -> float:
	if x > LAND:
		return 0.10
	return clampf(maxf(1.0 - x / 1900.0, maxf(maxf(0.42 - absf(x - 2593.0) / 460.0, 0.55 - absf(x - 7120.0) / 620.0), (x - 9400.0) / 2000.0)), 0.0, 1.0)

# 빠르게 지나가는 구간은 화질을 낮춘 자리에 담는다
func _at(x: float) -> void:
	k.zone = "rush" if x > 6900.0 and x < BRINK - 60.0 else "near"

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	f = Fall.new(kit)
	f.brow = 9.0
	_shell()
	_floor()
	_pit()
	_cross()
	_shaft()
	_fork()
	_vault()
	_hall()
	_old()
	_holes()
	_sets()
	_right()
	_decks()
	_debris()
	_fixtures()
	_lights()
	_heaps()
	f.ashen()
	dp = Depot.new(kit)
	dp.y = GROUND
	dp.z = TRACK_Z
	dp.high = ROOF
	dp.cars(STAGE, CARS, G.TRAIN, f.stone(0.5))
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.base = floors[-1]
	dev.group = G.DOOR
	placed = dev.place(map, NAME)
	dev.stains(map, -240.0)

# ── 갱도의 몸 ────────────────────────────────────────────────

func _between(a: float, b: float) -> Array:
	return [a] + SETS.filter(func(x: float) -> bool: return x > a and x < b) + [b]

func _shell() -> void:
	k.zone = "wall"
	f.lagging(_between(X0, float(OPEN[0][0])), hurt)
	f.lagging(_between(float(OPEN[0][1]), float(OPEN[1][0])), hurt)
	f.lagging(_between(float(OPEN[1][1]), FORK.x), hurt)
	f.lagging(_between(VAULT.y, float(OPEN[2][0])), hurt, {"skip": [[CROSS.x - 16.0, CROSS.y + 16.0]]})
	f.lagging(_between(float(OPEN[3][1]), HEAD + 40.0), hurt)
	k.zone = "rush"
	f.lagging(_between(float(OPEN[2][1]), HALL.x), hurt)
	f.lagging(_between(HALL.y, OLD.x), hurt)
	k.zone = "wall"
	f.footing(X0, FORK.x, {"sides": "tr"})
	f.footing(VAULT.y, CROSS.x, {"sides": "tl"})
	f.footing(CROSS.y, 6900.0)
	f.footing(LAND, HEAD + 40.0, {"sides": "tl"})
	k.zone = "rush"
	f.footing(6900.0, HALL.x, {"sides": "tr"})
	f.footing(HALL.y, BRINK, {"sides": "tlr"})
	# 천장. 뚫린 자리마다 끊긴다. 위의 암반은 앞에 세우는 단면(rockface)이 가리므로, 끊긴 끝에서만 높이 짓고 나머지는 얇게 둔다. 이음매는 버팀틀이 가린다
	for e in [[X0, 306.0, "b"], [306.0, OPEN[0][0], "rb"], [OPEN[0][1], 790.0, "lb"], [790.0, 2386.0, "b"], [2386.0, OPEN[1][0], "rb"], [OPEN[1][1], 2950.0, "lb"], [2950.0, 3590.0, "b"], [3590.0, 5314.0, "b"], [5314.0, 5586.0, "b"], [5586.0, 6906.0, "b"], [6906.0, OPEN[2][0], "rb"], [OPEN[2][1], 7332.0, "lb"], [7332.0, 8408.0, "b"], [8408.0, 9636.0, "b"], [9636.0, 10180.0, "b"], [10180.0, 11638.0, "b"], [11638.0, OPEN[3][0], "rb"], [OPEN[3][1], 12084.0, "lb"], [12084.0, X1, "b"]]:
		_at((float(e[0]) + float(e[1])) * 0.5)
		f.roof(float(e[0]), float(e[1]), {"sides": str(e[2]), "up": 92.0 if str(e[2]) == "b" else -260.0})
	k.zone = "earth"
	var cut: Array = [[X0, float(OPEN[0][0]) - 4.0], [float(OPEN[0][1]) + 4.0, float(OPEN[1][0]) - 4.0], [float(OPEN[1][1]) + 4.0, float(OPEN[2][0]) - 4.0], [float(OPEN[2][1]) + 4.0, float(OPEN[3][0]) - 4.0], [float(OPEN[3][1]) + 4.0, X1]]
	for e in cut:
		f.rockface(float(e[0]), float(e[1]), -260.0, f.crown.x - 13.0, f.brow - 1.0, {"group": G.EARTH, "way": 1.0})
	f.rockface(X0, BRINK - 2.0, GROUND + 14.0, 880.0, SLAB - 1.0, {"group": G.EARTH, "tone": 0.9})
	f.rockface(LAND + 2.0, X1, GROUND + 14.0, 880.0, SLAB - 1.0, {"group": G.EARTH, "tone": 0.9})
	k.zone = "near"

# 선로를 묻은 바닥. 한 장으로 두면 조각이 너무 많아져 여러 덩어리로 나눈다. 침목의 윗면이 바닥과 같아서 어디를 밟아도 발이 뜨지 않는다
func _floor() -> void:
	dp = Depot.new(k)
	dp.y = GROUND
	dp.z = TRACK_Z
	dp.high = ROOF
	var tone: Array = [0.150, 0.150, 0.146, 0.132, 0.148, 0.148, 0.150, 0.140, 0.146, 0.120, 0.112, 0.146]
	var on: Array = [[X0, 1130.0], [1130.0, 2470.0], [2470.0, 3780.0], [3780.0, 5104.0], [5104.0, 5670.0], [5670.0, 6900.0], [6900.0, HALL.x], [HALL.x, HALL.y], [HALL.y, OLD.x], [OLD.x, 10960.0], [10960.0, BRINK], [LAND, X1]]
	for i in on.size():
		var a: float = float(on[i][0])
		var b: float = float(on[i][1])
		_at((a + b) * 0.5)
		var ends: bool = is_equal_approx(b, BRINK)
		var how: Dictionary = {"sides": "tr" if ends else "tl" if a == LAND else "t", "look": "floor", "hollow": true, "tol": 6.5}
		if not floors.is_empty() and a != LAND:
			how["with"] = floors[-1]
		floors.append(k.mass(Vector3(a, GROUND, f.wall.y - 30.0), Vector3(b, GROUND + 14.0, SLAB), how))
		k.block(Vector3(a, GROUND, f.wall.y - 30.0), Vector3(b, GROUND + 14.0, SLAB - 1.0), Kit.M.CONCRETE if a >= OLD.x and a < LAND else Kit.M.FLOOR, {"tint": Color.WHITE * float(tone[i]), "b": Vector4(150.0, 0.0, 0.9, 0.7) if a >= OLD.x and a < LAND else Vector4(150.0, 0.35, 0.0, 0.0), "takes": true, "seed": 67 + i})
		dp.sunk_track(a, minf(b, HEAD - 24.0), 14 + i)
		if ends:
			f.torn_edge(BRINK, 1.0, GROUND, 14.0, f.wall.y - 24.0, SLAB - 2.0)
		elif a == LAND:
			f.torn_edge(LAND, -1.0, GROUND, 14.0, f.wall.y - 24.0, SLAB - 2.0)
		k.block(Vector3(a, GROUND - 0.1, SLAB - 5.0), Vector3(b, GROUND + 3.4, SLAB), Kit.M.CONCRETE, f.stone(0.34, {"wear": 0.8, "r": 1.4, "seed": 23}))      # 요원의 발은 이 끝보다 58 뒤에 있다. 밝으면 여기를 딛는 것으로 읽힌다
		k.close()
	k.zone = "near"

# 켜켜이 쌓인 암벽 한 폭. 앞면의 깊이는 z 이고, low 는 아래 끝의 밝기가 위 끝의 몇 배인가이다
func _rocks(a: float, b: float, y0: float, y1: float, z: float, tone: float = 1.0, low: float = 1.0) -> void:
	k.card(z)
	k.block(Vector3(a, y0, z - 46.0), Vector3(b, y1, z - 8.0), Kit.M.CONCRETE, {"tint": f.rock * 0.8 * tone * lerpf(1.0, low, 0.7), "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8), "takes": true})
	var d: RandomNumberGenerator = f.dice(Vector3(a, b, y1))
	var y: float = y0 + 22.0
	while y < y1 - 10.0:
		var x: float = a + 8.0
		while x < b - 30.0:
			var w: float = minf(d.randf_range(54.0, 130.0), b - x)
			var h: float = d.randf_range(24.0, 44.0)
			k.put(Kit.S.ROCK, Vector3(x + w * 0.5, y, z - 6.0 + d.randf_range(-3.0, 3.0)), Vector3(w * 0.56, h, 11.0), Kit.M.CONCRETE, {"rot": Vector3(d.randf_range(-6.0, 6.0), 0.0, -9.0 + d.randf_range(-5.0, 5.0)), "tint": f.rock * tone * lerpf(1.0, low, minf(1.0, (y - y0) / (y1 - y0) * 1.3)) * d.randf_range(0.8, 1.5), "a": Vector4(7.0, 15.0, 0.0, 0.0), "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.5), "takes": true})
			x += w
		y += 46.0
	k.uncard()

# 옆에서 보이는 암반의 끝. x 는 그 면의 자리, way 는 트인 쪽(1 오른쪽, -1 왼쪽), low 는 아래 끝의 밝기가 위 끝의 몇 배인가이다
func _flank(x: float, way: float, y0: float, y1: float, z0: float, z1: float, tone: float = 1.0, low: float = 1.0) -> void:
	var lo := Vector3(x if way < 0.0 else x - 120.0, y0, z0)
	var hi := Vector3(x + 120.0 if way < 0.0 else x, y1, z1)
	k.mass(lo, hi, {"sides": "r" if way > 0.0 else "l", "tol": 14.0})
	k.block(lo + Vector3(8.0 if way < 0.0 else 0.0, 0.0, 0.0), hi - Vector3(8.0 if way > 0.0 else 0.0, 0.0, 2.0), Kit.M.CONCRETE, {"tint": f.rock * 0.7 * tone * lerpf(1.0, low, 0.6), "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8), "takes": true})
	var d: RandomNumberGenerator = f.dice(Vector3(x, y0, z0))
	var y: float = y0 + 20.0
	while y < y1 - 6.0:
		var z: float = z0
		while z < z1 - 20.0:
			var w: float = minf(d.randf_range(40.0, 96.0), z1 - z)
			k.put(Kit.S.ROCK, Vector3(x - 6.0 * way, y, z + w * 0.5 - 2.0), Vector3(8.0, d.randf_range(22.0, 34.0), w * 0.5), Kit.M.CONCRETE, {"rot": Vector3(d.randf_range(-9.0, 9.0), 0.0, 0.0), "tint": f.rock * tone * lerpf(1.0, low, minf(1.0, (y - y0) / (y1 - y0) * 1.6)) * d.randf_range(0.8, 1.6), "a": Vector4(6.0, 13.0, 0.0, 0.0), "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.5), "takes": true})
			z += w
		y += 40.0
	k.close()

# ── 구덩이 ───────────────────────────────────────────────────

# 바닥이 꺼진 자리. 양쪽 땅의 끝과 구덩이의 뒷벽이 보이고, 선로는 두 끝에서 휘어 끊겼다
func _pit() -> void:
	k.zone = "near"
	_flank(BRINK, 1.0, GROUND + 14.0, PIT, f.wall.y - 30.0, SLAB - 2.0, 0.9, 0.08)
	_flank(LAND, -1.0, GROUND + 14.0, PIT, f.wall.y - 30.0, SLAB - 2.0, 0.9, 0.08)
	k.zone = "wall"
	_rocks(BRINK - 60.0, LAND + 60.0, f.kerb.x - 10.0, PIT, f.wall.y - 14.0, 0.8, 0.06)      # 아래로 갈수록 어두워 바닥이 보이지 않는다
	k.zone = "near"
	for e in [[BRINK, 1.0, [Vector2(46.0, 8.0), Vector2(84.0, 34.0), Vector2(104.0, 78.0)]], [LAND, -1.0, [Vector2(34.0, 12.0), Vector2(58.0, 44.0)]]]:
		for s in [-1.0, 1.0]:
			var z: float = TRACK_Z + 24.1 * float(s)
			var way: float = float(e[1])
			var last := Vector2(float(e[0]) - 6.0 * way, GROUND - 3.0)
			k.card(z)
			for i in (e[2] as Array).size():
				var bend: Vector2 = e[2][i]
				var to := Vector2(float(e[0]) + (bend.x - (9.0 if float(s) < 0.0 else 0.0)) * way, GROUND - 3.0 + bend.y * (1.0 if float(s) > 0.0 else 1.25))
				k.bar(Kit.S.HBEAM, Vector3(last.x, last.y, z), Vector3(to.x, to.y, z), 2.6, 3.0, Kit.M.RUST, {"tint": dp.RUSTY * 1.05, "r": 0.2, "a": Vector4(1.4, 0.9, 0.0, 0.0)}, 90.0)
				last = to
			k.uncard()
	for e in [[BRINK + 40.0, GROUND + 9.0, 14.0], [BRINK + 78.0, GROUND + 38.0, 40.0], [LAND - 30.0, GROUND + 14.0, -24.0]]:      # 레일에 매달린 침목
		k.card(30.0)
		k.put(Kit.S.BOX, Vector3(float(e[0]), float(e[1]), TRACK_Z), Vector3(4.6, 2.7, 34.0), Kit.M.CONCRETE, f.stone(0.72, {"rot": Vector3(0.0, 0.0, float(e[2])), "r": 0.5}))
		k.uncard()

# ── 가로 갱도 ────────────────────────────────────────────────

func _cross() -> void:
	const TOP: float = 344.0
	k.zone = "cross"
	k.solid(Vector3(CROSS.x - 90.0, GROUND + 0.2, DEEP), Vector3(CROSS.y + 90.0, GROUND + 14.0, f.wall.y - 29.0), Kit.M.CONCRETE, f.stone(0.36, {"wear": 0.9, "seed": 68}), {"sides": "t", "look": "floor"})
	var cut: Array = [f.wall.y - 20.0, -560.0, -920.0, -1360.0, DEEP]
	for i in cut.size() - 1:
		for s in [-1.0, 1.0]:
			var x: float = CROSS.x if float(s) < 0.0 else CROSS.y
			var lo := Vector3(x - (70.0 if float(s) < 0.0 else 0.0), TOP, float(cut[i + 1]))
			var hi := Vector3(x + (0.0 if float(s) < 0.0 else 70.0), GROUND, float(cut[i]))
			k.mass(lo, hi, {"sides": "r" if float(s) < 0.0 else "l", "tol": 12.0})
			k.block(lo + Vector3(0.0 if float(s) < 0.0 else 5.4, 0.0, 0.0), hi - Vector3(5.4 if float(s) < 0.0 else 0.0, 0.0, 0.0), Kit.M.CONCRETE, {"tint": f.rock * 0.8, "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8)})
			var y: float = TOP + 6.0
			var j: int = 0
			while y < GROUND - 8.0:
				k.block(Vector3(x - (6.0 if float(s) < 0.0 else 0.0), y, lo.z + 3.0), Vector3(x + (0.0 if float(s) < 0.0 else 6.0), y + 26.0, hi.z - 3.0), Kit.M.BOARD, {"tint": f.boards * (0.72 + 0.10 * float((i * 5 + j * 3) % 4)), "wear": 0.6, "r": 0.8, "b": Vector4(0.0, 1.0, 0.5, 0.3), "seed": i * 40 + j})
				y += 29.0
				j += 1
			k.close()
	for z in [f.wall.y - 14.0, -560.0, -920.0, -1360.0]:      # 틀
		k.card(float(z) + 8.0)
		p.beam(Vector3(CROSS.x - 24.0, TOP + 6.0, float(z)), Vector3(CROSS.y + 24.0, TOP + 6.0, float(z)), 8.0, 8.0, f.steel, 0.78, 90.0, 1.5, 2.0)
		for x in [CROSS.x + 12.0, CROSS.y - 12.0]:
			p.beam(Vector3(float(x), GROUND, float(z)), Vector3(float(x), TOP + 14.0, float(z)), 8.0, 8.0, f.steel, 0.78, 0.0, 1.5, 2.0)
		k.uncard()
	k.solid(Vector3(CROSS.x - 60.0, TOP - 40.0, DEEP - 20.0), Vector3(CROSS.y + 60.0, GROUND + 10.0, DEEP), Kit.M.CONCRETE, f.stone(0.5, {"seed": 69}), {"sides": ""})
	# 레일과 세워 둔 광차
	k.solid(Vector3(CROSS.x + 30.0, GROUND - 1.0, DEEP), Vector3(CROSS.y - 30.0, GROUND + 1.0, -250.0), Kit.M.CONCRETE, f.stone(0.24, {"wear": 0.9, "seed": 70}), {"sides": "t"})
	for x in [5450.0 - 21.0, 5450.0 + 21.0]:
		k.solid(Vector3(float(x) - 2.4, GROUND - 5.0, DEEP), Vector3(float(x) + 2.4, GROUND, -252.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.62, "r": 0.5}, {"sides": "tlr"})
	f.tub(5450.0, GROUND - 5.0, -700.0, f.ASH * 1.7)
	k.zone = "wall"      # 어귀 위의 벽
	k.solid(Vector3(CROSS.x - 20.0, f.wall.x - 6.0, f.wall.y - 30.0), Vector3(CROSS.y + 20.0, TOP + 2.0, f.wall.y - 2.0), Kit.M.CONCRETE, f.stone(0.5), {"sides": "b"})
	k.zone = "cross"
	for z in [-470.0, -1080.0]:
		f.shade_lamp(Vector3(5450.0, 372.0, float(z)), 12.0, 900.0, 18.0, {"group": G.CROSS, "col": f.WHITE, "glass": Color(1.0, 0.975, 0.93), "shine": 9.0, "tint": f.ASH * 0.8, "rope": true, "inner": 54.0, "outer": 80.0})

# ── 수직갱 ───────────────────────────────────────────────────

# 천장이 위로 뚫린 자리. 사람과 광석을 올리던 승강통이 줄이 끊겨 밑에 떨어져 있다. 안내 레일은 벽에 남아 위로 올라간다
func _shaft() -> void:
	const TOP: float = -300.0
	var a: float = float(OPEN[1][0])
	var b: float = float(OPEN[1][1])
	var back: float = f.wall.y - 14.0
	k.zone = "wall"
	_rocks(a - 20.0, b + 20.0, TOP, f.kerb.x + 8.0, back, 0.85)
	k.zone = "near"
	k.card(back + 22.0)      # 벽을 두른 틀. 아래로 갈수록 성기다
	for y in [-150.0, -26.0, 92.0, 236.0]:
		p.beam(Vector3(a - 6.0, float(y), back + 8.0), Vector3(b + 6.0, float(y), back + 8.0), 8.0, 7.0, f.steel * 0.8, 0.8, 90.0, 1.5, 2.0)
	for x in [a + 8.0, b - 8.0]:
		p.beam(Vector3(float(x), f.kerb.x + 4.0, back + 14.0), Vector3(float(x), TOP, back + 14.0), 7.0, 7.0, f.steel * 0.8, 0.8, 0.0, 1.5, 2.0)
	k.uncard()
	for e in [[a + 58.0, 330.0], [b - 50.0, 404.0]]:
		f.guide(float(e[0]), TOP, float(e[1]), back, -236.0, [-116.0, 60.0, 262.0], 210.0)
	f.spill(2540.0, -196.0, 96.0, 66.0, {"deep": 44.0, "tone": 1.2, "bars": 2})
	_cage(2598.0, -134.0, 9.0)
	f.spill(2668.0, -112.0, 44.0, 30.0, {"deep": 26.0, "tone": 1.1, "bars": 1})
	for e in [[2570.0, 372.0, -172.0, 1.2], [2622.0, 296.0, -150.0, -1.0]]:
		f.snapped(float(e[0]), TOP, float(e[1]), float(e[2]), float(e[3]))

# 줄이 끊겨 떨어진 승강통. 쇠살로 짠 상자에 철망을 둘렀고, 한쪽으로 기울어 돌무더기에 박혔다. lean 은 기운 각도다
func _cage(x: float, z: float, lean: float) -> void:
	const HALF := Vector2(62.0, 63.0)
	var a: float = deg_to_rad(lean)
	var on := func(u: float, v: float, d: float) -> Vector3:      # 상자의 가로(-1~1)와 바닥에서 잰 높이(0~1)로 적은 자리
		var q := Vector2(HALF.x * u, -HALF.y * 2.0 * v).rotated(a)
		return Vector3(x + q.x, GROUND - 5.0 + q.y, z + d)
	var turn := Vector3(0.0, 0.0, lean)
	k.card(z - 30.0)      # 뒤쪽
	k.put(Kit.S.NET, on.call(0.0, 0.42, -36.0), Vector3(HALF.x - 3.0, HALF.y * 0.80, 0.8), Kit.M.PAINT, {"rot": turn, "tint": f.ASH * 1.0, "a": Vector4(6.4, 0.5, 0.0, 0.0)})
	for u in [-0.94, 0.94]:
		k.bar(Kit.S.BOX, on.call(float(u), 0.0, -36.0), on.call(float(u), 1.0, -36.0), 3.4, 3.4, Kit.M.PAINT, f.iron(1.0, 0.8))
	k.uncard()
	k.card(z + 6.0)
	k.put(Kit.S.BOX, on.call(0.0, 0.02, -16.0), Vector3(HALF.x + 3.0, 4.4, 22.0), Kit.M.PAINT, f.iron(1.5, 0.8).merged({"rot": turn}))      # 바닥
	for e in [[-0.95, 4.4], [0.18, 3.0], [0.95, 4.4]]:
		k.bar(Kit.S.BOX, on.call(float(e[0]), 0.0, 0.0), on.call(float(e[0]), 1.0, 0.0), float(e[1]), 4.0, Kit.M.PAINT, f.iron(2.2, 0.8))
	k.bar(Kit.S.BOX, on.call(-0.95, 0.42, 1.0), on.call(0.18, 0.42, 1.0), 2.8, 2.0, Kit.M.PAINT, f.iron(1.9, 0.8))
	k.bar(Kit.S.BOX, on.call(-0.95, 0.96, 1.0), on.call(0.95, 0.96, 1.0), 4.0, 2.4, Kit.M.PAINT, f.iron(2.2, 0.8))
	k.put(Kit.S.NET, on.call(-0.38, 0.23, 2.0), Vector3(HALF.x * 0.54, HALF.y * 0.38, 0.8), Kit.M.PAINT, {"rot": turn, "tint": f.ASH * 1.5, "a": Vector4(6.4, 0.6, 0.0, 0.0)})      # 문이 떨어져 나가고 왼쪽 허리 밑에만 남은 앞 철망
	k.uncard()
	k.card(z + 10.0)      # 지붕과 줄을 매던 고리. 위에 줄 한 토막이 늘어졌다
	for e in [[-1.12, 0.985, 0.04, 1.115], [1.12, 0.985, -0.04, 1.115]]:
		k.bar(Kit.S.BOX, on.call(float(e[0]), float(e[1]), -16.0), on.call(float(e[2]), float(e[3]), -16.0), 2.6, 24.0, Kit.M.PAINT, f.iron(1.7, 0.8), 90.0)
	k.bar(Kit.S.BOX, on.call(0.0, 1.08, -14.0), on.call(0.0, 1.24, -14.0), 4.0, 4.0, Kit.M.PAINT, f.iron(1.3, 0.8))
	k.put(Kit.S.TUBE, on.call(0.0, 1.29, -14.0), Vector3(8.0, 2.4, 8.0), Kit.M.PAINT, f.iron(1.4, 0.8).merged({"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(2.6, 0.0, 0.0, 0.0)}))
	k.uncard()
	k.card(z + 16.0)
	p.sag(on.call(0.0, 1.27, -4.0), on.call(1.5, 0.94, 2.0), 26.0, 2.2, f.SOOT)
	p.rope(on.call(1.5, 0.94, 2.0), on.call(1.62, 0.30, 4.0), 2.2, f.SOOT)
	k.uncard()

# ── 두 층으로 갈라진 갱도 ─────────────────────────────────────

# 벽이 트이고 갱도가 위아래 둘로 갈라져 뒤로 뻗는다. 위층의 바닥이 앞으로 나와 게임의 높은 다리로 이어진다
func _fork() -> void:
	var lid: float = f.crown.x
	var mid: float = (FORK.x + FORK.y) * 0.5
	k.zone = "far"
	k.solid(Vector3(FORK.x - 60.0, GROUND + 0.2, FORK_Z), Vector3(FORK.y + 60.0, GROUND + 14.0, f.wall.y - 29.0), Kit.M.CONCRETE, f.stone(0.32, {"wear": 0.9, "seed": 78}), {"sides": "t", "look": "floor"})
	k.solid(Vector3(FORK.x - 60.0, lid - 50.0, FORK_Z), Vector3(FORK.y + 60.0, lid, f.wall.y - 39.0), Kit.M.CONCRETE, {"tint": f.rock * 1.1, "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8), "seed": 79}, {"sides": "b"})
	k.solid(Vector3(FORK.x - 60.0, lid - 20.0, FORK_Z - 20.0), Vector3(FORK.y + 60.0, GROUND + 10.0, FORK_Z), Kit.M.CONCRETE, f.stone(0.4, {"seed": 80}), {"sides": ""})
	_flank(FORK.x, 1.0, lid - 6.0, GROUND + 6.0, FORK_Z, f.wall.y - 34.0)
	_flank(FORK.y, -1.0, lid - 6.0, GROUND + 6.0, FORK_Z, f.wall.y - 34.0)
	# 두 층을 가르는 바닥
	k.solid(Vector3(FORK.x - 8.0, TIER.x, FORK_Z), Vector3(FORK.y + 8.0, TIER.y, f.wall.y - 30.0), Kit.M.CONCRETE, f.stone(0.5, {"wear": 0.9, "seed": 82}), {"sides": "tb"})
	for z in [-430.0, -760.0, -1140.0]:      # 층마다 세운 틀
		k.card(float(z) + 8.0)
		p.beam(Vector3(FORK.x + 4.0, lid + 8.0, float(z)), Vector3(FORK.y - 4.0, lid + 8.0, float(z)), 8.0, 8.0, f.steel, 0.78, 90.0, 1.5, 2.0)
		p.beam(Vector3(FORK.x + 4.0, TIER.y + 8.0, float(z)), Vector3(FORK.y - 4.0, TIER.y + 8.0, float(z)), 8.0, 8.0, f.steel, 0.78, 90.0, 1.5, 2.0)
		for x in [FORK.x + 22.0, FORK.y - 22.0]:
			p.beam(Vector3(float(x), TIER.x, float(z)), Vector3(float(x), lid + 14.0, float(z)), 8.0, 8.0, f.steel, 0.78, 0.0, 1.5, 2.0)
			p.beam(Vector3(float(x), GROUND, float(z)), Vector3(float(x), TIER.y + 14.0, float(z)), 8.0, 8.0, f.steel, 0.78, 0.0, 1.5, 2.0)
		k.uncard()
	for e in [[GROUND, mid - 34.0], [TIER.x, mid + 30.0]]:      # 층마다 깔린 레일과 광차
		for s in [-21.0, 21.0]:
			k.solid(Vector3(float(e[1]) + float(s) - 2.0, float(e[0]) - 4.0, FORK_Z), Vector3(float(e[1]) + float(s) + 2.0, float(e[0]), -96.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.34, "r": 0.5}, {"sides": "tlr"})
		k.solid(Vector3(float(e[1]) - 38.0, float(e[0]) - 0.8, FORK_Z), Vector3(float(e[1]) + 38.0, float(e[0]) + 0.6, -98.0), Kit.M.CONCRETE, f.stone(0.24, {"wear": 0.9, "seed": 83}), {"sides": "t"})
	f.tub(mid - 34.0, GROUND - 4.0, -470.0, f.ASH * 1.5)
	f.tub(mid + 30.0, TIER.x - 4.0, -820.0, f.ASH * 1.5)
	for e in [[mid + 26.0, 416.0, -540.0, 26.0], [mid - 20.0, 426.0, -1000.0, 34.0], [mid - 30.0, 186.0, -560.0, 38.0], [mid + 16.0, 190.0, -1020.0, 40.0]]:
		f.shade_lamp(Vector3(float(e[0]), float(e[1]), float(e[2])), 12.0, 900.0, float(e[3]), {"group": G.CROSS, "col": f.WHITE, "glass": Color(1.0, 0.975, 0.93), "shine": 9.0, "tint": f.ASH * 0.8, "rope": true, "inner": 54.0, "outer": 80.0})
	k.zone = "near"
	# 벽과 어깨의 잘린 끝을 가리는 암반. 오른쪽은 빈방의 어귀까지 한 덩어리다
	_flank(FORK.x + 26.0, 1.0, lid - 2.0, GROUND, f.wall.y - 34.0, -104.0, 1.6)
	_rocks(FORK.x - 94.0, FORK.x + 26.0, lid - 2.0, GROUND, -104.0, 2.4)
	_flank(FORK.y - 26.0, -1.0, lid - 2.0, GROUND, f.wall.y - 34.0, -104.0, 1.6)
	_rocks(FORK.y - 26.0, VAULT.x + 26.0, lid - 2.0, GROUND, -104.0, 2.2)
	# 앞으로 나온 위층의 바닥과 그것을 받친 보와 동발
	k.solid(Vector3(FORK.x + 26.0, TIER.x, f.wall.y - 30.0), Vector3(FORK.y - 26.0, TIER.y, -70.0), Kit.M.CONCRETE, f.stone(0.62, {"wear": 0.9, "seed": 88}), {"sides": "tb"})
	k.card(-62.0)
	p.beam(Vector3(FORK.x + 20.0, TIER.y + 6.0, -72.0), Vector3(FORK.y - 20.0, TIER.y + 6.0, -72.0), 9.0, 8.0, f.steel * 0.9, 0.8, 90.0, 1.5, 2.0)
	k.uncard()
	f.bulkhead(Vector3(4110.0, 292.0, -100.0), 7.0, 150.0, 120.0, {"group": G.LOW, "col": f.WHITE, "glass": Color(1.0, 0.975, 0.93)})
	f.prop(FORK.x + 44.0, -84.0, TIER.y + 14.0, 3.0, 9.5)
	f.prop(FORK.y - 46.0, -84.0, TIER.y + 14.0, -4.0, 9.5)

# ── 암반 기둥이 남은 빈방 ─────────────────────────────────────

# 벽이 물러나고 굵기가 저마다 다른 기둥이 천장을 받친다. 광석은 다 캐 갔고 쓰던 것들만 남았다
func _vault() -> void:
	var lid: float = f.crown.x
	k.zone = "far"
	k.solid(Vector3(VAULT.x - 60.0, GROUND + 0.2, VAULT_Z), Vector3(VAULT.y + 60.0, GROUND + 14.0, f.wall.y - 29.0), Kit.M.CONCRETE, f.stone(0.30, {"wear": 0.9, "seed": 89}), {"sides": "t", "look": "floor"})
	k.solid(Vector3(VAULT.x - 60.0, lid - 50.0, VAULT_Z), Vector3(VAULT.y + 60.0, lid, f.wall.y - 39.0), Kit.M.CONCRETE, {"tint": f.rock * 1.1, "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8), "seed": 90}, {"sides": "b"})
	_rocks(VAULT.x - 60.0, VAULT.y + 60.0, lid - 10.0, GROUND + 10.0, VAULT_Z, 1.2)
	_flank(VAULT.x, 1.0, lid - 6.0, GROUND + 6.0, VAULT_Z, f.wall.y - 34.0)
	_flank(VAULT.y, -1.0, lid - 6.0, GROUND + 6.0, VAULT_Z, f.wall.y - 34.0)
	for e in STUMPS:
		k.zone = "near" if float(e[3]) > -400.0 else "far"
		var tone: float = 1.5 if float(e[3]) > -400.0 else 1.3
		_flank(float(e[1]), 1.0, lid - 2.0, GROUND, float(e[2]), float(e[3]), 1.1)
		_flank(float(e[0]), -1.0, lid - 2.0, GROUND, float(e[2]), float(e[3]), 1.1)
		_rocks(float(e[0]), float(e[1]), lid - 2.0, GROUND, float(e[3]), tone)
	k.zone = "near"
	_flank(VAULT.x + 26.0, 1.0, lid - 2.0, GROUND, f.wall.y - 34.0, -104.0, 1.6)
	_flank(VAULT.y - 26.0, -1.0, lid - 2.0, GROUND, f.wall.y - 34.0, -104.0, 1.6)
	_rocks(VAULT.y - 26.0, VAULT.y + 94.0, lid - 2.0, GROUND, -104.0, 2.4)
	for e in [[4560.0, 254.0, 1500.0], [4900.0, 246.0, 1400.0]]:
		f.shade_lamp(Vector3(float(e[0]), float(e[1]), -190.0), 13.0, float(e[2]), float(e[1]) - lid - 10.0, {"glow": glow, "col": f.WHITE, "glass": Color(1.0, 0.975, 0.93), "shine": 9.0, "tint": f.ASH * 0.9, "rope": true, "inner": 50.0, "outer": 78.0})
	# 가운데 기둥은 금이 가서 띠를 둘렀다
	k.card(-276.0)
	for y in [286.0, 438.0]:
		p.plate(Vector3(4669.0, float(y), -289.0), Vector3(4809.0, float(y) + 14.0, -280.0), f.steel * 0.9, 0.8)
		p.plate(Vector3(4730.0, float(y) - 5.0, -281.0), Vector3(4748.0, float(y) + 19.0, -277.0), f.steel * 1.1, 0.8)
	k.uncard()
	k.mark(Kit.K.CRACK, Vector3(4728.0, 366.0, -290.0), Vector2(70.0, 34.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 72.0)
	_crib(4590.0, -440.0, 56.0, lid)
	f.prop(4872.0, -360.0, lid, -9.0, 11.0)
	f.spill(4548.0, -390.0, 60.0, 44.0, {"foot": GROUND, "deep": 50.0, "tone": 1.3, "bars": 0})
	f.spill(4920.0, -400.0, 70.0, 50.0, {"foot": GROUND, "deep": 44.0, "tone": 1.2, "bars": 0})
	_tipped(4392.0, -196.0)
	_drill(4836.0, -224.0)
	k.zone = "far"
	f.spill(4500.0, -960.0, 150.0, 100.0, {"foot": GROUND, "deep": 80.0, "tone": 1.1, "bars": 0})
	for e in [[4520.0, 250.0, -640.0, 1400.0], [4836.0, 240.0, -610.0, 1500.0], [4700.0, 256.0, -960.0, 1300.0], [5040.0, 250.0, -800.0, 1300.0]]:
		f.shade_lamp(Vector3(float(e[0]), float(e[1]), float(e[2])), 15.0, float(e[3]), float(e[1]) - lid - 9.0, {"group": G.CROSS, "col": f.WHITE, "glass": Color(1.0, 0.975, 0.93), "shine": 9.0, "tint": f.ASH * 0.8, "rope": true, "inner": 54.0, "outer": 82.0})
	k.zone = "near"

# 통나무를 우물 정 자로 어긋나게 쌓은 받침. 기둥이 모자란 자리의 천장을 받친다. half 는 반 폭이다
func _crib(x: float, z: float, half: float, top: float) -> void:
	k.mass(Vector3(x - half, top, z - half), Vector3(x + half, GROUND, z + half), {"sides": "lr", "hollow": true, "tol": 14.0})
	var d: RandomNumberGenerator = f.dice(Vector3(x, z, half))
	var y: float = GROUND - 9.0
	var i: int = 0
	while y > top + 4.0:
		for s in ([-1.0, 1.0] if i % 2 == 0 else [-1.0, -0.36, 0.30, 1.0]):
			var off: float = d.randf_range(-3.0, 3.0)
			var in_: float = (half - 13.0) * float(s) + off
			if i % 2 == 0:
				k.bar(Kit.S.CYL, Vector3(x - half + off, y, z + in_), Vector3(x + half + off, y, z + in_), 9.0, 9.0, Kit.M.BOARD, f.timber(d.randf_range(0.7, 1.0), 130 + i))
			else:
				k.bar(Kit.S.CYL, Vector3(x + in_, y, z - half), Vector3(x + in_, y, z + half - 1.0), 9.0, 9.0, Kit.M.BOARD, f.timber(d.randf_range(0.7, 1.0), 130 + i))
		y -= 17.0
		i += 1
	k.close()

# 옆으로 넘어진 광차. 바퀴와 밑판이 이쪽을 본다
func _tipped(x: float, z: float) -> void:
	k.mass(Vector3(x - 48.0, GROUND - 58.0, z - 46.0), Vector3(x + 48.0, GROUND, z - 4.0), {"sides": "lrt", "hollow": true, "tol": 12.0})
	k.put(Kit.S.TAPER, Vector3(x, GROUND - 29.0, z - 26.0), Vector3(46.0, 20.0, 28.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": f.ASH * 1.7, "wear": 0.8, "r": 1.6, "a": Vector4(1.0, 0.8, 0.0, 0.9), "b": Vector4(0.8, 0.0, 0.0, 0.3)})
	k.close()
	k.card(z + 8.0)
	k.block(Vector3(x - 40.0, GROUND - 46.0, z - 7.0), Vector3(x + 40.0, GROUND - 12.0, z - 1.0), Kit.M.PAINT, f.iron(1.0, 0.8))
	for s in [-24.0, 24.0]:
		k.bar(Kit.S.CYL, Vector3(x + float(s), GROUND - 58.0, z + 2.0), Vector3(x + float(s), GROUND - 1.0, z + 2.0), 2.4, 2.4, Kit.M.STEEL, {"tint": Parts.BARE * 0.5})
		for y in [GROUND - 55.0, GROUND - 5.0]:
			k.put(Kit.S.CYL, Vector3(x + float(s), float(y), z + 2.0), Vector3(9.0, 2.6, 9.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.6})
	k.uncard()
	f.spill(x + 74.0, z - 24.0, 42.0, 24.0, {"deep": 24.0, "tone": 1.5, "bars": 0})

# 다리 하나로 버티고 선 착암기. 긴 날이 기둥에 박힌 채 남았고 바람 호스가 바닥에 늘어졌다
func _drill(x: float, z: float) -> void:
	k.card(z + 9.0)
	k.bar(Kit.S.CYL, Vector3(x - 6.0, GROUND - 92.0, z), Vector3(x - 44.0, GROUND - 98.0, z), 1.6, 1.6, Kit.M.STEEL, {"tint": Parts.BARE * 0.7})
	k.bar(Kit.S.CYL, Vector3(x + 34.0, GROUND - 84.0, z), Vector3(x - 8.0, GROUND - 92.0, z), 7.0, 7.0, Kit.M.PAINT, f.iron(1.7, 0.7))
	k.bar(Kit.S.CYL, Vector3(x + 42.0, GROUND - 82.0, z), Vector3(x + 32.0, GROUND - 84.0, z), 9.0, 9.0, Kit.M.PAINT, f.iron(1.3, 0.7))
	k.bar(Kit.S.CYL, Vector3(x + 40.0, GROUND - 94.0, z + 2.0), Vector3(x + 44.0, GROUND - 70.0, z + 2.0), 2.0, 2.0, Kit.M.RUBBER, {"tint": f.SOOT * 1.2})
	k.bar(Kit.S.CYL, Vector3(x + 12.0, GROUND - 86.0, z - 2.0), Vector3(x + 40.0, GROUND - 1.0, z - 2.0), 3.4, 3.4, Kit.M.PAINT, f.iron(1.4, 0.7))
	p.sag(Vector3(x + 40.0, GROUND - 78.0, z + 1.0), Vector3(x + 96.0, GROUND - 4.0, z + 1.0), 20.0, 2.0, f.SOOT)
	p.rope(Vector3(x + 96.0, GROUND - 3.0, z + 1.0), Vector3(x + 150.0, GROUND - 2.0, z + 1.0), 2.0, f.SOOT)
	k.uncard()

# 어깨 밑으로 지나가는 물 관. 이음매 하나가 새서 벽과 바닥이 젖었다
func _pipe() -> void:
	const Y: float = 214.0
	const Z: float = -150.0
	k.barrel(2742.0, 3666.0, Y, Z, 11.0)
	k.put(Kit.S.CYL, Vector3(3204.0, Y, Z), Vector3(9.0, 461.0, 9.0), Kit.M.PAINT, f.iron(1.3, 0.8).merged({"rot": Vector3(0.0, 0.0, 90.0)}))
	for x in [2744.0, 2862.0, 2996.0, 3118.0, 3262.0, 3384.0, 3502.0, 3620.0]:
		k.put(Kit.S.CYL, Vector3(float(x), Y, Z), Vector3(11.0, 4.0, 11.0), Kit.M.PAINT, f.iron(1.0, 0.8).merged({"rot": Vector3(0.0, 0.0, 90.0)}))
	k.unfold()
	for x in [2800.0, 2934.0, 3062.0, 3190.0, 3326.0, 3452.0, 3570.0]:
		k.card(Z + 6.0)
		p.plate(Vector3(float(x) - 2.0, f.crown.x, Z + 1.0), Vector3(float(x) + 2.0, Y - 8.0, Z + 5.0), f.ASH * 0.7, 0.6)
		k.uncard()
	for e in [[3118.0, 410.0, 30.0, 66.0], [3104.0, 540.0, 40.0, 58.0]]:
		k.mark(Kit.K.DAMP, Vector3(float(e[0]), float(e[1]), f.wall.y if float(e[1]) < f.kerb.x else f.kerb.y), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 0.9)

# ── 광석을 캐낸 넓은 방 ───────────────────────────────────────

# 벽과 어깨가 사라지고 뒤로 깊이 트인다. 열차 위에서 보이는 것은 y 470 보다 위뿐이라, 높은 저장통과 비스듬히 올라가는 운반대와 암반 기둥을 둔다
func _hall() -> void:
	var lid: float = f.crown.x
	k.zone = "far"
	k.solid(Vector3(HALL.x - 60.0, GROUND + 0.2, HALL_Z), Vector3(HALL.y + 60.0, GROUND + 14.0, f.wall.y - 29.0), Kit.M.CONCRETE, f.stone(0.30, {"wear": 0.9, "seed": 76}), {"sides": "t", "look": "floor"})
	k.solid(Vector3(HALL.x - 60.0, lid - 50.0, HALL_Z), Vector3(HALL.y + 60.0, lid, f.wall.y - 39.0), Kit.M.CONCRETE, {"tint": f.rock * 1.1, "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8), "seed": 77}, {"sides": "b"})
	_rocks(HALL.x - 60.0, HALL.y + 60.0, lid - 10.0, GROUND + 10.0, HALL_Z, 1.2)
	_flank(HALL.x, 1.0, lid - 6.0, GROUND + 6.0, HALL_Z, f.wall.y - 34.0)
	_flank(HALL.y, -1.0, lid - 6.0, GROUND + 6.0, HALL_Z, f.wall.y - 34.0)
	k.zone = "rush"
	# 벽과 어깨의 잘린 끝을 가리는 암반
	for e in [[HALL.x, 1.0], [HALL.y, -1.0]]:
		var x: float = float(e[0])
		var way: float = float(e[1])
		_flank(x + 26.0 * way, way, lid - 2.0, GROUND, f.wall.y - 34.0, -104.0, 1.6)
		_rocks(minf(x - 94.0 * way, x + 26.0 * way), maxf(x - 94.0 * way, x + 26.0 * way), lid - 2.0, GROUND, -104.0, 2.4)
	_flank(PILLAR.y, 1.0, lid - 2.0, GROUND, -470.0, -286.0, 1.1)
	_flank(PILLAR.x, -1.0, lid - 2.0, GROUND, -470.0, -286.0, 1.1)
	_rocks(PILLAR.x, PILLAR.y, lid - 2.0, GROUND, -286.0, 1.5)
	f.shade_lamp(Vector3((PILLAR.x + PILLAR.y) * 0.5 - 6.0, 256.0, -178.0), 13.0, 1300.0, 256.0 - lid - 10.0, {"glow": glow, "col": f.WHITE, "glass": Color(1.0, 0.975, 0.93), "shine": 9.0, "tint": f.ASH * 0.9, "rope": true, "inner": 50.0, "outer": 78.0})
	k.card(-272.0)      # 기둥을 조인 강재 띠 둘
	for y in [262.0, 420.0]:
		p.plate(Vector3(PILLAR.x - 3.0, float(y), -285.0), Vector3(PILLAR.y + 3.0, float(y) + 15.0, -276.0), f.steel * 0.9, 0.8)
		p.plate(Vector3((PILLAR.x + PILLAR.y) * 0.5 - 9.0, float(y) - 5.0, -277.0), Vector3((PILLAR.x + PILLAR.y) * 0.5 + 9.0, float(y) + 20.0, -273.0), f.steel * 1.1, 0.8)
	k.uncard()
	k.zone = "far"
	# 광석을 모으는 통. 다리 넷에 얹혔고 밑이 좁아진다
	const Z: float = -560.0
	const C: float = 9366.0
	k.mass(Vector3(C - 104.0, 210.0, Z - 90.0), Vector3(C + 104.0, 316.0, Z + 90.0), {"sides": "lrt", "hollow": true, "tol": 10.0})
	k.block(Vector3(C - 100.0, 214.0, Z - 86.0), Vector3(C + 100.0, 316.0, Z + 86.0), Kit.M.PAINT, {"tint": f.ASH * 1.7, "wear": 0.8, "r": 1.2, "b": Vector4(0.8, 0.0, 0.0, 0.3), "takes": true})
	for x in [-100.0, -38.0, 22.0, 96.0]:
		p.plate(Vector3(C + float(x) - 4.0, 212.0, Z + 85.0), Vector3(C + float(x) + 4.0, 316.0, Z + 90.0), f.steel * 0.8, 0.8)
	k.close()
	k.card(Z + 60.0)
	k.put(Kit.S.TAPER, Vector3(C, 362.0, Z), Vector3(100.0, 46.0, 86.0), Kit.M.PAINT, {"tint": f.ASH * 1.4, "wear": 0.8, "r": 1.2, "a": Vector4(1.0, 0.34, 0.0, 0.92), "b": Vector4(0.8, 0.0, 0.0, 0.3)})
	k.block(Vector3(C - 26.0, 404.0, Z - 24.0), Vector3(C + 26.0, 440.0, Z + 24.0), Kit.M.PAINT, f.iron(1.1, 0.8))
	k.uncard()
	for e in [[-92.0, 78.0], [92.0, 78.0], [-92.0, -78.0], [92.0, -78.0]]:
		k.card(Z + float(e[1]) + 8.0)
		p.beam(Vector3(C + float(e[0]) * 1.12, GROUND, Z + float(e[1])), Vector3(C + float(e[0]), 314.0, Z + float(e[1])), 7.0, 7.0, f.steel * 0.9, 0.78, 0.0, 1.5, 2.0)
		k.uncard()
	k.card(Z + 84.0)
	p.beam(Vector3(C - 99.0, 496.0, Z + 78.0), Vector3(C + 95.0, 352.0, Z + 78.0), 3.4, 3.4, f.steel * 0.7, 0.78, 0.0, 1.0, 1.4)
	k.uncard()
	# 통으로 올라가는 운반대. 다리가 왼쪽으로 갈수록 짧다
	k.card(Z + 26.0)
	p.beam(Vector3(8720.0, 500.0, Z + 16.0), Vector3(C - 58.0, 196.0, Z + 16.0), 11.0, 4.0, f.steel * 0.9, 0.8, 90.0, 1.4, 1.8)
	p.beam(Vector3(8720.0, 500.0, Z - 40.0), Vector3(C - 58.0, 196.0, Z - 40.0), 11.0, 4.0, f.steel * 0.7, 0.8, 90.0, 1.4, 1.8)
	k.bar(Kit.S.BOX, Vector3(8714.0, 490.0, Z - 12.0), Vector3(C - 54.0, 183.0, Z - 12.0), 2.4, 24.0, Kit.M.RUBBER, {"tint": f.SOOT * 1.2, "r": 0.4})
	for u in [0.10, 0.46, 0.78]:
		var x: float = lerpf(8720.0, C - 58.0, float(u))
		var y: float = lerpf(500.0, 196.0, float(u)) + 9.0
		p.beam(Vector3(x - 10.0, GROUND, Z + 16.0), Vector3(x, y, Z + 16.0), 4.6, 4.6, f.steel * 0.8, 0.78, 0.0, 1.2, 1.6)
	k.uncard()
	f.spill(C - 20.0, Z + 30.0, 130.0, 84.0, {"foot": GROUND, "deep": 60.0, "tone": 1.3, "bars": 0})
	f.spill(8840.0, -700.0, 170.0, 120.0, {"foot": GROUND, "deep": 80.0, "tone": 1.1, "bars": 0})
	f.prop(8800.0, -400.0, lid, 4.0, 10.0)
	f.prop(9240.0, -900.0, lid, -6.0, 11.0)
	f.prop(9544.0, -430.0, lid, -5.0, 10.0)
	for e in [[8850.0, 250.0, -520.0, 1500.0], [9210.0, 236.0, -470.0, 1300.0], [9490.0, 262.0, -760.0, 1500.0]]:
		f.shade_lamp(Vector3(float(e[0]), float(e[1]), float(e[2])), 15.0, float(e[3]), float(e[1]) - lid - 9.0, {"group": G.CROSS, "col": f.WHITE, "glass": Color(1.0, 0.975, 0.93), "shine": 9.0, "tint": f.ASH * 0.8, "rope": true, "inner": 54.0, "outer": 82.0})
	k.zone = "near"

# ── 옛 갱도 ──────────────────────────────────────────────────

# 널을 대지 않은 맨 암벽. 뒷벽은 한 깊이에 두고, 어깨는 기운 면 한 장에 돌을 박는다
func _old() -> void:
	k.zone = "rush"
	_rocks(OLD.x, OLD.y, f.wall.x - 8.0, f.kerb.x + 8.0, f.wall.y, 1.2)
	var long_: float = (f.wall - f.crown).length()
	var tilt: float = rad_to_deg(atan2(f.wall.y - f.crown.y, f.wall.x - f.crown.x))
	var n := Vector3(0.0, -(f.wall.y - f.crown.y), f.wall.x - f.crown.x).normalized()
	var mid := Vector3((OLD.x + OLD.y) * 0.5, (f.wall.x + f.crown.x) * 0.5, (f.wall.y + f.crown.y) * 0.5)
	k.slope(OLD.x, OLD.y, [[f.crown.x, f.crown.y], [f.wall.x, f.wall.y]])
	k.put(Kit.S.BOX, mid - n * 20.0, Vector3((OLD.y - OLD.x) * 0.5, long_ * 0.5 + 8.0, 10.0), Kit.M.CONCRETE, {"rot": Vector3(tilt, 0.0, 0.0), "tint": f.rock * 0.8, "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8), "takes": true})
	var d: RandomNumberGenerator = f.dice(mid)
	var t: float = 16.0
	while t < long_ - 8.0:
		var x: float = OLD.x - 10.0
		var on: Vector2 = f.crown.lerp(f.wall, t / long_)
		while x < OLD.y - 20.0:
			var w: float = minf(d.randf_range(64.0, 170.0), OLD.y - x)
			k.put(Kit.S.ROCK, Vector3(x + w * 0.5, on.x, on.y) - n * d.randf_range(7.0, 11.0), Vector3(w * 0.56, d.randf_range(24.0, 38.0), 11.0), Kit.M.CONCRETE, {"rot": Vector3(tilt, 0.0, d.randf_range(-10.0, 4.0)), "tint": f.rock * d.randf_range(0.9, 1.7), "a": Vector4(7.0, 15.0, 0.0, 0.0), "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.5), "takes": true})
			x += w
		t += 44.0
	k.unfold()
	# 바닥에서 천장까지 덧세운 동발. 열차의 옆구리보다 뒤에 선다
	for e in [[10680.0, -78.0, 7.0], [11152.0, -92.0, -11.0], [11418.0, -76.0, 9.0]]:
		f.prop(float(e[0]), float(e[1]), f.crown.x + 6.0, float(e[2]), 8.5)
	k.zone = "near"
	# 벽이 잠깐 버티는 자리(CutMine.HOLDS). 동발을 여럿 덧세우고 머리에 통나무를 가로질렀다
	for e in [[1912.0, -92.0, 5.0], [1968.0, -112.0, -4.0], [2062.0, -96.0, -7.0], [3204.0, -94.0, -5.0], [3246.0, -110.0, 6.0], [3318.0, -92.0, 4.0], [4158.0, -84.0, 7.0], [4214.0, -90.0, -5.0], [4266.0, -80.0, 3.0],
			[5132.0, -92.0, 6.0], [5226.0, -106.0, -6.0], [5284.0, -92.0, 4.0]]:
		f.prop(float(e[0]), float(e[1]), f.crown.x + 6.0, float(e[2]), 9.0)
	for e in [[1880.0, 2096.0], [3190.0, 3336.0], [4138.0, 4288.0], [5116.0, 5302.0]]:
		k.card(-88.0)
		k.bar(Kit.S.CYL, Vector3(float(e[0]), f.crown.x + 9.0, -97.0), Vector3(float(e[1]), f.crown.x + 9.0, -97.0), 8.0, 8.0, Kit.M.BOARD, f.timber(0.9, 99))
		k.uncard()

# ── 뚫린 천장과 내려앉은 위층 ─────────────────────────────────

func _holes() -> void:
	const FLOOR_: float = 62.0      # 위층 바닥
	for e in OPEN:
		if e == OPEN[1]:
			continue
		var a: float = float(e[0])
		var b: float = float(e[1])
		k.zone = "far"
		k.solid(Vector3(a - 60.0, FLOOR_, -760.0), Vector3(b + 60.0, FLOOR_ + 24.0, -324.0), Kit.M.CONCRETE, f.stone(0.55, {"seed": 74}), {"sides": "t"})
		k.solid(Vector3(a - 200.0, -560.0, -790.0), Vector3(b + 200.0, FLOOR_ + 4.0, -760.0), Kit.M.CONCRETE, f.stone(0.72, {"seed": 75, "b": Vector4(170.0, 120.0, 0.9, 0.6)}), {"sides": ""})
		k.zone = "wall"      # 무너져 드러난 암벽
		_rocks(a - 20.0, b + 20.0, FLOOR_ + 20.0, f.kerb.x + 8.0, f.wall.y - 14.0)
	k.zone = "near"
	# 왼쪽. 전동기와 배전함을 실은 채 내려온 바닥과 그것을 떠받친 받침틀
	var a: Dictionary = f.tray(378.0, 714.0, Vector2(66.0, -318.0), Vector2(296.0, -112.0))
	f.motor(a, 500.0, 176.0, 78.0, 38.0, f.ASH * 1.5)
	f.ride(a, 612.0, 690.0, 150.0, 196.0, 74.0, f.ASH * 1.8, 2)
	f.shore(392.0, 708.0, 312.0, -118.0, [436.0, 664.0], [0.0, 9.0])
	# 가운데. 막 내려앉기 시작한 바닥
	k.zone = "rush"
	var b: Dictionary = f.tray(7068.0, 7264.0, Vector2(66.0, -318.0), Vector2(250.0, -172.0))
	f.ride(b, 7096.0, 7230.0, 114.0, 160.0, 62.0, f.ASH * 1.6, 3)
	k.card(-160.0)      # 위층에 걸린 쇠줄 둘이 앞 끝을 붙들고 있다
	for e in [[7088.0, 7080.0], [7242.0, 7254.0]]:
		k.bar(Kit.S.CYL, Vector3(float(e[0]), 246.0, -166.0), Vector3(float(e[1]), -540.0, -166.0), 1.5, 1.5, Kit.M.ROPE, {"tint": Parts.BARE * 0.5})
		k.put(Kit.S.BOX, Vector3(float(e[0]), 250.0, -166.0), Vector3(7.0, 6.0, 4.0), Kit.M.PAINT, f.iron(1.0))
	k.uncard()
	# 끊어져 늘어진 전선들
	for e in [[360.0, 40.0, 372.0, 214.0, -96.0], [728.0, 20.0, 722.0, 262.0, -100.0], [738.0, 30.0, 744.0, 176.0, -70.0], [6964.0, 30.0, 6972.0, 220.0, -90.0], [7278.0, 20.0, 7272.0, 246.0, -120.0], [11678.0, 30.0, 11690.0, 238.0, -96.0], [12042.0, 20.0, 12034.0, 196.0, -110.0]]:
		_at(float(e[0]))
		k.card(float(e[4]))
		p.rope(Vector3(float(e[0]), -540.0, float(e[4])), Vector3(float(e[0]), float(e[1]), float(e[4])), 1.3, f.SOOT)
		p.rope(Vector3(float(e[0]), float(e[1]), float(e[4])), Vector3((float(e[0]) + float(e[2])) * 0.5 + 3.0, (float(e[1]) + float(e[3])) * 0.5, float(e[4])), 1.3, f.SOOT)
		p.rope(Vector3((float(e[0]) + float(e[2])) * 0.5 + 3.0, (float(e[1]) + float(e[3])) * 0.5, float(e[4])), Vector3(float(e[2]), float(e[3]), float(e[4])), 1.3, f.SOOT)
		k.uncard()
	k.zone = "near"

# ── 버팀틀 ──────────────────────────────────────────────────

func _sets() -> void:
	var i: int = 0
	for e in SETS.map(func(x: float) -> Array: return [x, false]) + LOGS.map(func(x: float) -> Array: return [x, true]):
		var x: float = float(e[0])
		_at(x)
		_frame(x, bool(e[1]), 1.0 if i % 2 == 0 else -1.0)
		i += 1
	k.zone = "near"

# 무너진 만큼 휜 틀 하나. 기둥은 가운데가 밀려 나오고 위는 옆으로 쏠렸다
func _frame(x: float, log_: bool, s: float) -> void:
	var r: float = hurt(x)
	var o: Dictionary = {"apart": x > 700.0 and x < 900.0}
	if log_:
		o.merge({"log": true, "w": 10.0, "d": 9.0})
	if r < 0.12:
		f.steel_set(x, [], o)
		return
	var ok: Array = f.set_line(float(o.get("d", 7.0)))
	var foot_: Vector3 = ok[0]
	var knee: Vector3 = ok[1]
	var top: Vector3 = ok[2]
	var end: Vector3 = ok[3]
	r *= 0.55 if log_ else 1.0      # 통나무는 휘지 않고 꺾인 자리에서 어긋난다
	f.steel_set(x, [foot_, foot_.lerp(knee, 0.55) + Vector3(13.0 * r * s, 0.0, 15.0 * r), knee + Vector3(-9.0 * r * s, 7.0 * r, 5.0 * r), knee.lerp(top, 0.55) + Vector3(-17.0 * r * s, 13.0 * r, 11.0 * r), top + Vector3(-20.0 * r * s, 11.0 * r, 5.0 * r), end + Vector3(-20.0 * r * s, 0.0, 0.0)], o)

# ── 오른쪽 끝. 출구가 난 격벽 ─────────────────────────────────

func _right() -> void:
	const Z: float = -16.0
	var door: float = (map["goal_pos"] as Vector2).x
	var c: Dictionary = f.stone(0.72, {"seed": 143, "b": Vector4(196.0, 112.0, 0.9, 0.7), "wear": 0.8})
	k.zone = "near"
	k.mass(Vector3(HEAD, f.crown.x - 2.0, f.wall.y - 20.0), Vector3(X1, GROUND, Z), {"sides": "l", "hollow": true})
	k.block(Vector3(HEAD, f.crown.x - 2.0, f.wall.y - 20.0), Vector3(door - 34.0, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door + 34.0, f.crown.x - 2.0, f.wall.y - 20.0), Vector3(X1, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door - 34.0, f.crown.x - 2.0, f.wall.y - 20.0), Vector3(door + 34.0, GROUND - 162.0, Z), Kit.M.CONCRETE, c)
	k.close()

# ── 턱과 다리 ────────────────────────────────────────────────

# 낮은 턱의 기둥과 높은 다리의 받침은 모두 열차의 옆구리(깊이 -36)보다 뒤에 있다. 판의 밑면은 열차의 지붕보다 17 높다
func _decks() -> void:
	for e in f.decks(map):
		var q: Vector3 = e
		_at(q.x)
		var high: bool = q.z < 400.0
		f.slab(q.x, q.y, q.z, -66.0, 6.4, 0, {"thick": 13.0, "tint": f.STONE * 0.70, "bars": 3, "bite": 9.0})
		if high:      # 선로 위를 건너는 다리. 뒷벽에서 나온 받침에 얹히고 천장에서 내린 봉이 앞을 붙든다. 갈라진 갱도 앞의 것은 오른쪽이 위층의 바닥에 얹힌다
			f.perch([q.x + 46.0] if q.x > FORK.x - 200.0 and q.x < FORK.y else [q.x + 46.0, q.y - 58.0], q.z + 13.0, f.wall.y - 2.0, 3.0, 88.0)
			for x in [q.x + 22.0, q.y - 30.0]:
				k.card(-46.0)
				k.block(Vector3(float(x) - 2.0, f.crown.x - 2.0, -52.0), Vector3(float(x) + 2.0, q.z + 2.0, -48.0), Kit.M.PAINT, f.iron(1.4, 0.7))
				k.block(Vector3(float(x) - 7.0, q.z - 5.0, -55.0), Vector3(float(x) + 7.0, q.z, -45.0), Kit.M.PAINT, f.iron(1.7, 0.7))
				k.uncard()
			continue
		k.card(-54.0)
		p.beam(Vector3(q.x + 16.0, GROUND, -58.0), Vector3(q.x + 34.0, q.z + 13.0, -58.0), 6.0, 6.0, f.steel * 0.7, 0.4, 0.0, 1.3, 1.6)
		p.beam(Vector3(q.y - 13.0, GROUND, -58.0), Vector3(q.y - 36.0, q.z + 13.0, -58.0), 6.0, 6.0, f.steel * 0.7, 0.4, 0.0, 1.3, 1.6)
		k.uncard()
	k.zone = "near"

# ── 잔해 ─────────────────────────────────────────────────────

func _debris() -> void:
	k.zone = "near"
	# 왼쪽 끝. 무너져 막힌 갱도
	f.spill(-150.0, -228.0, 250.0, 430.0, {"deep": 60.0, "bars": 5})
	f.spill(-170.0, -128.0, 220.0, 380.0, {"deep": 60.0, "bars": 5, "tone": 1.1})
	f.spill(-180.0, -86.0, 196.0, 320.0, {"deep": 44.0, "bars": 4, "tone": 0.9})
	for e in [[548.0, -226.0, 150.0, 84.0, 1.0], [1204.0, -236.0, 116.0, 62.0, 0.9], [2300.0, -232.0, 90.0, 52.0, 1.0], [3040.0, -236.0, 84.0, 44.0, 0.9], [7038.0, -232.0, 120.0, 72.0, 1.0], [10414.0, -230.0, 140.0, 96.0, 1.1], [10890.0, -236.0, 96.0, 60.0, 1.0], [11530.0, -226.0, 120.0, 118.0, 1.1], [12160.0, -236.0, 90.0, 46.0, 0.9]]:
		_at(float(e[0]))
		f.spill(float(e[0]), float(e[1]), float(e[2]), float(e[3]), {"tone": float(e[4])})
	# 금. 양 끝의 밑단과 격벽에 났다
	for e in [[250.0, 540.0, 62.0, 34.0, 74.0], [842.0, 534.0, 58.0, 30.0, -66.0], [1120.0, 530.0, 50.0, 26.0, 62.0], [2416.0, 534.0, 56.0, 30.0, -68.0], [2900.0, 538.0, 52.0, 26.0, 66.0], [3560.0, 532.0, 58.0, 30.0, -72.0], [6820.0, 536.0, 54.0, 28.0, 70.0], [7370.0, 540.0, 60.0, 32.0, -72.0], [10630.0, 532.0, 62.0, 30.0, 66.0], [11310.0, 536.0, 66.0, 32.0, -70.0], [11620.0, 540.0, 60.0, 34.0, 72.0], [12070.0, 536.0, 54.0, 30.0, -64.0]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), float(e[1]), f.kerb.y), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, float(e[4]))
	for e in [[HEAD + 38.0, 210.0, 96.0, 40.0, 58.0], [HEAD + 158.0, 330.0, 110.0, 44.0, -64.0], [HEAD + 18.0, 470.0, 70.0, 30.0, 80.0]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), float(e[1]), -16.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, float(e[4]))

# 게임이 이름으로 꺼내 선로에 놓는 잔해 둘. 판정의 네모(CutMine.Heap.SIZE)를 돌로 메우고, 디딜 윗면은 넓적한 판 하나로 덮는다
func _heaps() -> void:
	k.zone = "train"
	k.kind = Kit.MOVER
	for i in 2:
		var size: Vector2 = CutMine.Heap.SIZE[i]
		var x: float = STAGE + float(HEAPS_AT[i])
		var d: RandomNumberGenerator = f.dice(Vector3(x, size.x, 1.0))
		k.sprite = CutMine.Heap.NAMES[i]
		k.block(Vector3(x - size.x * 0.40, GROUND - size.y + 10.0, -26.0), Vector3(x + size.x * 0.40, GROUND, 18.0), Kit.M.CONCRETE, f.stone(0.18))
		var rows: int = 3 if i == 0 else 4
		var tall: float = (size.y - 9.0) / float(rows)
		for j in rows:
			var n: int = 3 if (i == 1 and j % 2 == 0) else 2
			var w: float = size.x / float(n)
			var off: float = d.randf_range(-3.0, 3.0)
			for m in n:
				var half: float = w * d.randf_range(0.50, 0.58)
				var at: float = clampf(-size.x * 0.5 + w * (float(m) + 0.5) + off, -size.x * 0.5 + half, size.x * 0.5 - half)
				k.put(Kit.S.ROCK, Vector3(x + at, GROUND - tall * (float(j) + 0.5), 16.0 + d.randf_range(-4.0, 6.0)), Vector3(half, tall * d.randf_range(0.54, 0.62), 18.0), Kit.M.CONCRETE, f.stone(d.randf_range(0.42, 0.74), {"rot": Vector3(0.0, 0.0, d.randf_range(-9.0, 9.0)), "a": Vector4(5.0, 12.0, 0.0, 0.0), "wear": 0.8, "seed": 100 + j * 5 + m, "takes": false}))
		k.put(Kit.S.RAGGED, Vector3(x, GROUND - size.y + 5.0, 4.0), Vector3(size.x * 0.5 - 1.0, 5.0, 26.0), Kit.M.CONCRETE, f.stone(0.86, {"a": Vector4(6.0, 7.0, 1.0, 0.0), "wear": 0.8, "seed": 121 + i, "takes": false}))
		for s in [-1.0, 1.0]:      # 판과 돌 사이로 삐져나온 철근
			f.rebar(Vector3(x + size.x * 0.34 * float(s), GROUND - size.y + 12.0, 24.0), Vector3(float(s) * 0.7, 0.5, 0.4), 15.0, 0.9, 0.6)
	k.sprite = ""
	k.kind = Kit.SOLID
	k.zone = "near"

# ── 설비 ─────────────────────────────────────────────────────

# 벽 앞에 세운 함. x 는 왼쪽, w 는 폭, h 는 높이, doors 는 문짝의 수다
func _cabinet(x: float, w: float, h: float, doors: int, tone: float = 1.0) -> void:
	const Z: float = -232.0
	k.mass(Vector3(x, GROUND - h, Z - 40.0), Vector3(x + w, GROUND - 5.0, Z), {"sides": "lrt", "tol": 4.0})
	k.block(Vector3(x, GROUND - h, Z - 40.0), Vector3(x + w, GROUND - 5.0, Z - 1.4), Kit.M.PAINT, {"tint": f.ASH * 1.5 * tone, "wear": 0.6, "r": 1.0, "b": Vector4(0.8, 0.0, 0.0, 0.3), "takes": true})
	var one: float = w / float(doors)
	for i in doors:
		k.block(Vector3(x + one * float(i) + 1.6, GROUND - h + 4.0, Z - 2.0), Vector3(x + one * float(i + 1) - 1.6, GROUND - 10.0, Z), Kit.M.PAINT, {"tint": f.ASH * 1.8 * tone, "wear": 0.6, "r": 0.8, "b": Vector4(0.8, 0.0, 0.0, 0.3), "takes": true})
		k.block(Vector3(x + one * (float(i) + 0.76), GROUND - h * 0.58, Z - 0.5), Vector3(x + one * (float(i) + 0.82), GROUND - h * 0.46, Z + 1.6), Kit.M.STEEL, {"tint": Parts.BARE * 0.7})
		for j in 3:
			k.block(Vector3(x + one * (float(i) + 0.20), GROUND - h + 13.0 + 6.0 * float(j), Z - 0.5), Vector3(x + one * (float(i) + 0.66), GROUND - h + 15.4 + 6.0 * float(j), Z + 0.4), Kit.M.PLAIN, {"tint": f.PIT, "takes": false})
	k.block(Vector3(x + 2.0, GROUND - 5.0, Z - 38.0), Vector3(x + w - 2.0, GROUND, Z - 4.0), Kit.M.PLAIN, {"tint": f.PIT * 2.0, "takes": false})
	k.close()

func _fixtures() -> void:
	k.zone = "near"
	# 신호기. 갓을 씌운 등 둘이 꺼져 있다. 배전함은 게임이 그 앞에 그린다
	const X: float = 6068.0
	k.card(-60.0)
	p.beam(Vector3(X, GROUND, -66.0), Vector3(X, 262.0, -66.0), 5.0, 5.0, f.steel * 0.9, 0.7, 0.0, 1.3, 1.6)
	p.plate(Vector3(X - 14.0, GROUND - 6.0, -76.0), Vector3(X + 14.0, GROUND, -54.0), f.steel * 0.7, 0.7)
	p.plate(Vector3(X - 15.0, 254.0, -64.0), Vector3(X + 15.0, 326.0, -54.0), f.ASH * 1.5, 0.5)
	for y in [274.0, 306.0]:
		f.disc(Vector3(X, float(y), -52.6), 8.6, 1.4, Kit.M.PANE, {"tint": Color(0.02, 0.02, 0.022), "b": Vector4(0.0, 0.0, 0.8, 1.0)})
		k.put(Kit.S.TUBE, Vector3(X, float(y), -48.0), Vector3(10.4, 6.0, 10.4), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": f.ASH * 0.8, "a": Vector4(1.2, 0.0, 0.0, 0.0)})
	k.uncard()
	_cabinet(3388.0, 60.0, 110.0, 2, 1.0)
	_cabinet(5894.0, 58.0, 118.0, 2)
	_cabinet(6166.0, 96.0, 104.0, 3, 0.9)
	_at(7500.0)
	_cabinet(7470.0, 64.0, 112.0, 2, 1.1)
	_cabinet(9720.0, 92.0, 108.0, 3, 0.9)
	# 경고판. 등 밑이라 글자를 검게 적었다
	k.zone = "wall"
	k.block(Vector3(6494.0, 352.0, f.wall.y - 2.0), Vector3(6666.0, 434.0, f.wall.y + 3.0), Kit.M.PLAIN, {"tint": Color(0.27, 0.27, 0.265), "r": 1.0, "wear": 0.6, "takes": true})
	k.letters("going", Vector3(6581.0, 380.0, f.wall.y + 3.0), 30.0, Kit.F.WALL, Color(0.006, 0.006, 0.006), 1.0)
	k.letters("leave", Vector3(6581.0, 414.0, f.wall.y + 3.0), 21.0, Kit.F.WALL, Color(0.006, 0.006, 0.006), 1.0)
	_pipe()
	# 풍관. 오른쪽에서 와서 무너진 데서 뜯겨 있다
	k.zone = "near"
	f.duct(5134.0, 6938.0, Vector2(190.0, -124.0), 27.0, [5180.0, 5320.0, 5466.0, 5710.0, 5990.0, 6280.0, 6550.0, 6760.0])
	# 배선 통로. 넓은 방의 어귀에서 끝이 내려앉았다
	k.zone = "rush"
	f.hung_tray(Vector2(7340.0, 186.0), Vector2(8180.0, 186.0), -96.0, [[7410.0, 132.0], [7690.0, 132.0], [8020.0, 132.0]])
	f.hung_tray(Vector2(8180.0, 186.0), Vector2(8530.0, 246.0), -96.0, [[8230.0, 132.0]], 120.0)
	f.duct(9624.0, 10192.0, Vector2(192.0, -124.0), 27.0, [9740.0, 9990.0, 10150.0])
	k.zone = "near"

# ── 빛 ───────────────────────────────────────────────────────

func _lights() -> void:
	# 줄은 구간마다 끊긴다. 빠르게 지나가는 데의 등은 화질을 낮춘 자리에 담는다
	for e in [[0.0, 6900.0], [6900.0, BRINK - 60.0], [LAND, X1]]:
		_at((float(e[0]) + float(e[1])) * 0.5)
		f.festoon(LAMPS.filter(func(l: Array) -> bool: return float(l[0]) > float(e[0]) and float(l[0]) < float(e[1])), 226.0, -168.0, glow, [[380.0, 700.0], [2412.0, 2760.0], [3660.0, 5180.0], [8600.0, 9650.0]])
	for e in [[172.0, 262.0, 0.0], [930.0, 740.0, 1.0], [2410.0, 2462.0, 1.0], [2830.0, 2722.0, 1.0], [3646.0, 3676.0, 1.0], [5208.0, 5196.0, 1.0], [6840.0, 6942.0, 1.0], [8556.0, 8610.0, 1.0], [11580.0, 11652.0, 1.0], [12190.0, 12072.0, 1.0]]:      # 줄의 끊긴 끝들
		_at(float(e[0]))
		k.card(-168.0)
		var from := Vector3(float(e[0]), 226.0, -168.0)
		var hung := Vector3(float(e[1]), 250.0, -168.0)
		p.sag(from, hung, 12.0, 1.2, f.SOOT * 0.7)
		if float(e[2]) > 0.0:
			p.rope(hung, hung + Vector3(-7.0, 96.0, 0.0), 1.2, f.SOOT * 0.7)
		else:
			p.rope(hung, Vector3(150.0, 470.0, -168.0), 1.2, f.SOOT * 0.7)
			p.rope(Vector3(150.0, 470.0, -168.0), Vector3(112.0, 584.0, -168.0), 1.2, f.SOOT * 0.7)
		k.uncard()
	k.zone = "near"
	# 위층에서 떨어지는 빛
	k.rect_light(Vector3(600.0, -210.0, -120.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 22.0), Vector3(0.12, 1.0, 0.04), f.WHITE, 1400.0, 20.0, 38.0, G.FALL)
	k.rect_light(Vector3(2582.0, -240.0, -176.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 22.0), Vector3(0.03, 1.0, 0.05), f.WHITE, 950.0, 18.0, 36.0, G.SHAFT)
	k.rect_light(Vector3(7032.0, -210.0, -130.0), Vector3(26.0, 0.0, 0.0), Vector3(0.0, 0.0, 20.0), Vector3(-0.05, 1.0, 0.04), f.WHITE, 900.0, 18.0, 34.0, G.LATE)
	k.rect_light(Vector3(11840.0, -210.0, -110.0), Vector3(34.0, 0.0, 0.0), Vector3(0.0, 0.0, 24.0), Vector3(0.09, 1.0, 0.05), f.WHITE, 1500.0, 20.0, 38.0, G.PIT)
	# 줄에서 떨어져 바닥에 구르는 작업등 하나. 아직 켜져 있어 들어선 자리의 밑단을 비춘다
	k.card(-236.0)
	k.put(Kit.S.CONE, Vector3(118.0, 588.0, -240.0), Vector3(12.0, 5.0, 12.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, -104.0), "tint": f.ASH * 0.9, "wear": 0.6, "a": Vector4(3.0, 12.0, 0.7, 0.0)})
	f.globe(Vector3(126.0, 589.0, -238.0), 5.0, true, {"glass": Color(1.0, 0.975, 0.93), "shine": 9.0})
	k.uncard()
	k.rect_light(Vector3(134.0, 584.0, -232.0), Vector3(0.0, 8.0, 0.0), Vector3(0.0, 0.0, 8.0), Vector3(1.0, -0.16, 0.10), f.WHITE, 260.0, 58.0, 86.0, G.LOW)
	st.fill(-160.0, WIDE + 160.0, 60.0, 0.60, {"group": G.FILL})
