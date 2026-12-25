extends RefCounted

# 튜토리얼의 훈련장. 버려진 격납고 안에 합판으로 지은 모의 시가지다.
# 왼쪽 끝은 격납고의 얇은 끝 벽과 옷장이 있는 준비 자리, 가운데는 비계를 세운 빈터, 그 오른쪽으로 사격 칸, 모의 집, 폭파 칸, 가시 길이 이어지고,
# 오른쪽 끝은 콘크리트 건물에 난 나가는 문이다. 칸마다 앞뒤로 뻗은 벽이 가르고, 차단막은 그 벽의 앞 끝에 난 문이다.
# 집에는 지붕이 없어서 속에 건 등의 빛이 문과 창과 벽 너머로 샌다. 천장의 레일에는 훈련을 지켜보는 관찰차가 매달려 있다.
#
# 튜토리얼은 배치 자료(MapData)의 방이 아니라 scripts/Tutorial.gd 가 스스로 짓는 화면이다. 그래서 발판과 관문과 가시의 자리를 그 파일의 상수에서 읽는다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Drill: GDScript = preload("res://tools/bake/parts/Drill.gd")
const Rail: GDScript = preload("res://tools/bake/parts/Rail.gd")
const Tutorial: GDScript = preload("res://scripts/Tutorial.gd")

const WIDE: float = Tutorial.STAGE_LENGTH
const GROUND: float = Tutorial.GROUND_Y
const EDGE: float = 9.0           # 바닥 끝이 게임 면보다 나온 길이
const FAR: float = -1240.0        # 격납고 뒷벽의 앞면
const ROOF: float = -120.0        # 지붕의 아랫면
const CHORD: float = 6.0          # 지붕 트러스의 아랫단. 등과 봉이 여기서 내려온다
const HANG: float = 250.0         # 안내판이 걸리는 높이(Tutorial 이 부르는 Training.PIPE_Y)
const LEFT: float = -40.0         # 왼쪽 끝 벽의 안쪽 면
const RIGHT: float = 3590.0       # 오른쪽 콘크리트 건물의 왼쪽 면
const PAINT_W: Color = Color(0.50, 0.485, 0.44)

# 빛 묶음(비트). 빛줄기를 등마다 따로 구우므로 큰 등은 저마다 한 자리를 쓴다.
enum G { HOUSE = 1, FLOOD = 2, RANGE = 4, TOWN = 8, BLAST = 16, DOOR = 32, MOON = 64, LOW = 128, FILL = 256, CAR = 512, LOCK = 1024, BACKLOT = 2048, TRAP = 4096, UNDER = 8192 }

var k: RefCounted = null
var p: RefCounted = null
var dr: RefCounted = null
var st: RefCounted = null
var rl: RefCounted = null
var floor_: int = -1             # 바닥의 덩어리 번호

func setting() -> Dictionary:
	return {
		"view": [640.0, WIDE - 640.0, 160.0, GROUND - 160.0], "fog_lights": G.MOON | G.CAR,
		"fog": 0.00085, "fog_g": 0.42, "amb": Vector4(0.0130, 0.0156, 0.0194, 0.022),
		"fog_tint": Vector4(0.84, 0.93, 1.0, 0.0), "fog_room": Vector4(420.0, 1050.0, 0.20, 0.6),
	}

func zones() -> Dictionary:
	return {
		# 먼 옆면(far_l 과 far_r_3 부터)은 폭이 좁아 달빛의 얼룩이 눈에 띈다. 통째로 구운 다음 `--only` 로 그것만 `--spp 8` 로 다시 굽는다(1분)
		"far": {"scale": 1.1, "spp": 150, "lens": 3.0, "focus": -500.0, "far": 9000.0, "together": 0.011},
		"roof": {"scale": 0.7, "spp": 64, "lens": 2.0, "focus": -500.0},
		"mid": {"scale": 1.3, "spp": 80, "lens": 1.0, "focus": -300.0},
		"near": {"scale": 1.5, "spp": 64, "lights": 0xFFFF ^ G.MOON},      # 달빛은 깊은 데에만 든다. 앞쪽 바닥에 새는 몫은 젖은 결처럼 번져 보여서 뺀다
		"car": {"scale": 1.3, "spp": 96, "lens": 1.0, "focus": -400.0},
		"low": {"scale": 1.0, "spp": 64, "lights": 0xFFFF ^ G.FILL},
	}

# 등마다의 빛줄기. order 는 [놓는 깊이, 얹는 몫]의 목록이다. 집의 속에 건 등은 앞벽 바로 뒤에 놓는다. 등의 깊이에 놓으면 바닥보다 먼저 그려져 뒷벽에 덮일 때가 있다.
# 칸막이 사이에 건 등은 칸막이의 앞 끝 바로 앞에 놓는다. 등의 깊이에 놓으면 칸막이가 제 앞에 뜬 빛까지 덮어 빛이 세로로 잘린다.
func beams() -> Array:
	var out: Array = []
	var ahead: Dictionary = {"house": -131.0, "town": -151.0, "range": -45.0, "blast": -45.0, "trap": -45.0}
	for e in LAMPS:
		var at: Vector3 = e[1]
		var z: float = float(ahead.get(e[0], at.z))
		out.append({"name": e[0], "from": at, "to": Vector3(at.x, GROUND, at.z), "wide": 60.0, "fog_lights": int(e[4]), "behind": z, "eye": clampf(at.x, 640.0, WIDE - 640.0), "order": [[z, 1.0]]})
		if e[0] == "alley":      # 바닥이 등의 깊이에서 앞뒤로 갈려, 빛무리가 발치에서 가로로 뚝 끊겨 보였다. 바닥에 닿기 전에 스러지게 한다
			(out.back() as Dictionary).merge({"floor": 466.0, "soft": [10.0, 52.0, 30.0]})
	out.append({"name": "flood", "from": FLOOD_AT, "to": FLOOD_TO, "wide": 21.0, "fog_lights": G.FLOOD, "behind": -100.0, "eye": 1385.0, "order": [[-70.0, 0.75], [12.0, 0.25]]})
	out.append({"name": "door", "from": Vector3(Tutorial.GOAL_X, 470.0, -60.0), "to": Vector3(Tutorial.GOAL_X, GROUND, -30.0), "wide": 38.0, "fog_lights": G.DOOR, "order": [[-24.0, 1.0]]})
	return out

# 관찰차는 레일을 따라 천천히 오간다.
func rig() -> Dictionary:
	return {"devices": ["exit", "spikes", "emitters"], "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 66.0, EDGE],
		"moves": [{"sprite": "car", "at": [EYE.x, EYE.y], "sway": [SWAY, 0.0, 52.0]}]}

func spots() -> Dictionary:
	return {"car": {"at": [EYE.x, EYE.y], "moves": [[-SWAY, 0.0], [0.0, 0.0], [SWAY, 0.0]]}}

# 딛는 자리와 가시. 배치 자료에 없는 방이라 바닥의 앞 끝을 내는 쪽(tools/bake/Sill.gd)에 여기서 알려 준다.
func walks() -> Dictionary:
	return {"world_size": Vector2(WIDE, 720.0), "ground_y": GROUND,
		"platforms": [{"pos": Tutorial.JUMP_PLATFORM_1, "w": 180.0}, {"pos": Tutorial.JUMP_PLATFORM_2, "w": 180.0}, {"pos": Tutorial.JUMP_PLATFORM_3, "w": 160.0}],
		"spikes": [{"x": (Tutorial.SPIKE_X_START + Tutorial.SPIKE_X_END) * 0.5, "w": Tutorial.SPIKE_X_END - Tutorial.SPIKE_X_START, "y": GROUND - 6.0}]}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	dr = Drill.new(kit)
	st = Street.new(kit)
	rl = Rail.new(kit)
	k.zone = "roof"
	_roof()
	k.zone = "far"
	_shell()
	_ends()
	_backlot()
	k.zone = "near"
	_floor()
	_ready_corner()
	_house_one()
	_climb()
	_range()
	_house_four()
	_blast()
	_trap()
	_gates()
	_exit()
	_car()
	_lights()
	_marks()

# ── 격납고 ──────────────────────────────────────────────────

# 뒷벽의 높은 창. 달빛이 여기로 들어 비스듬히 내려온다. [왼쪽 x, 오른쪽 x, 드는 달빛의 몫]
const WINDOWS: Array = [[60.0, 330.0, 0.35], [560.0, 900.0, 0.85], [1470.0, 1790.0, 0.8], [2080.0, 2290.0, 0.25], [2520.0, 2860.0, 1.0], [3120.0, 3330.0, 0.3]]
const WIN_TOP: float = 8.0
const WIN_FOOT: float = 126.0
const BIG_DOOR := Rect2(1060.0, 206.0, 390.0, 394.0)
const TRUSSES: Array = [70.0, 520.0, 1010.0, 1400.0, 1840.0, 2270.0, 2580.0, 3130.0, 3500.0]
const MOON := Vector3(0.44, 0.66, 0.61)

# 뒷벽은 허리까지 콘크리트이고 그 위는 함석이다. 가운데에 비행기가 드나들던 큰 문이 닫혀 있다
func _shell() -> void:
	var gaps: Array = WINDOWS.map(func(e: Array) -> Rect2: return Rect2(float(e[0]), WIN_TOP, float(e[1]) - float(e[0]), WIN_FOOT - WIN_TOP))
	dr.wall_with(LEFT - 20.0, RIGHT + 20.0, ROOF - 10.0, 452.0, FAR, Kit.M.TIN, {"tint": Color(0.150, 0.165, 0.172), "wear": 0.4, "b": Vector4(96.0, 190.0, 0.30, 1.0), "takes": false}, gaps, 16.0)
	k.block(Vector3(LEFT - 20.0, 452.0, FAR - 20.0), Vector3(RIGHT + 20.0, GROUND, FAR + 8.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "b": Vector4(190.0, 0.0, 0.7, 0.6)})
	var d: RandomNumberGenerator = dr.dice(Vector3(7.0, 3.0, 1.0))
	for e in WINDOWS:
		_window(float(e[0]), float(e[1]), d)
		var half: float = (float(e[1]) - float(e[0])) * 0.5
		k.rect_light(Vector3(float(e[0]) + half, (WIN_TOP + WIN_FOOT) * 0.5, FAR + 3.0), Vector3(half, 0.0, 0.0), Vector3(0.0, 58.0, 0.0), MOON, Color(0.66, 0.82, 1.0), 86.0 * float(e[2]), 7.0, 13.0, G.MOON)      # 창의 바로 앞에서 낸다. 벽 너머에 두면 창을 비스듬히 벗어난 벽에 깔깔한 잡음이 남는다
	for x in TRUSSES:      # 골조의 기둥. 트러스를 떠받친다
		k.card(FAR + 26.0)
		k.block(Vector3(float(x) - 9.0, ROOF, FAR), Vector3(float(x) + 9.0, GROUND, FAR + 26.0), Kit.M.PLAIN, {"tint": Parts.STEEL * 0.7})
		k.uncard()
	# 큰 문. 두 짝이 가운데서 만나고, 위의 문틀을 따라 미끄러진다
	k.block(Vector3(BIG_DOOR.position.x - 60.0, BIG_DOOR.position.y - 22.0, FAR), Vector3(BIG_DOOR.end.x + 60.0, BIG_DOOR.position.y, FAR + 22.0), Kit.M.PLAIN, {"tint": Parts.STEEL * 0.34})
	for i in 2:
		var x0: float = BIG_DOOR.position.x + BIG_DOOR.size.x * 0.5 * float(i)
		var w: float = BIG_DOOR.size.x * 0.5
		k.block(Vector3(x0 + 1.5, BIG_DOOR.position.y, FAR + 4.0), Vector3(x0 + w - 1.5, GROUND, FAR + 13.0), Kit.M.TIN, {"tint": Color(0.120, 0.135, 0.130), "b": Vector4(65.0, 131.0, 0.45, 1.0), "wear": 0.5, "takes": false})
		for q in [0.0, w - 9.0]:
			k.block(Vector3(x0 + 1.5 + float(q), BIG_DOOR.position.y, FAR + 13.0), Vector3(x0 + 7.5 + float(q), GROUND, FAR + 18.0), Kit.M.PLAIN, {"tint": Parts.STEEL * 0.7})
		for y in [BIG_DOOR.position.y + 4.0, BIG_DOOR.position.y + 196.0, GROUND - 14.0]:
			k.block(Vector3(x0 + 7.5, float(y), FAR + 13.0), Vector3(x0 + w - 7.5, float(y) + 7.0, FAR + 17.0), Kit.M.PLAIN, {"tint": Parts.STEEL * 0.7})

# 창 하나. 유리마다 때가 다르고, 더러는 빠졌거나 판자로 막았다
func _window(a: float, b: float, d: RandomNumberGenerator) -> void:
	var n: int = int(round((b - a) / 34.0))
	var w: float = (b - a) / float(n)
	var h: float = (WIN_FOOT - WIN_TOP) / 3.0
	for i in n + 1:
		var x: float = a + w * float(i)
		var fat: float = 3.4 if i % 3 == 0 else 1.5
		k.block(Vector3(x - fat, WIN_TOP, FAR - 9.0), Vector3(x + fat, WIN_FOOT, FAR + 1.0), Kit.M.PLAIN, {"tint": Parts.STEEL * 0.5})
	for j in 4:
		k.block(Vector3(a, WIN_TOP + h * float(j) - 1.6, FAR - 9.0), Vector3(b, WIN_TOP + h * float(j) + 1.6, FAR + 1.0), Kit.M.PLAIN, {"tint": Parts.STEEL * 0.5})
	var keep: int = k.kind
	for i in n:
		for j in 3:
			var at := Vector3(a + w * (float(i) + 0.5), WIN_TOP + h * (float(j) + 0.5), FAR - 6.0)
			var luck: float = d.randf()
			var tone: float = d.randf_range(0.80, 1.0) * (1.0 - 0.18 * float(j))
			if luck < 0.07:
				k.kind = keep
				k.put(Kit.S.BOX, at, Vector3(w * 0.5, h * 0.5, 0.8), Kit.M.BOARD, {"tint": Drill.PLY * 0.6})
				continue
			k.kind = Kit.LENS
			k.put(Kit.S.BOX, at, Vector3(w * 0.5, h * 0.5, 0.5), Kit.M.GLOW, {"tint": Color(0.40, 0.52, 0.68).lerp(Color(0.44, 0.48, 0.50), d.randf()), "b": Vector4((0.10 if luck < 0.18 else 0.34) * tone, 0.0, 0.0, 0.0)})
	k.kind = keep

func _roof() -> void:
	k.solid(Vector3(LEFT - 300.0, ROOF - 84.0, FAR - 40.0), Vector3(RIGHT + 500.0, ROOF, 66.0), Kit.M.PLAIN, {"tint": Color(0.080, 0.088, 0.096)}, {"sides": "b"})
	k.block(Vector3(LEFT - 300.0, ROOF - 84.0, 66.0), Vector3(RIGHT + 500.0, ROOF - 0.4, 67.0), Kit.M.PLAIN, Drill.HOLE)      # 앞을 터서 보여 주는 방이라 지붕의 잘린 면이 있다. 검게 가라앉힌다
	for x in TRUSSES:
		k.fold(Vector2(float(x), -30.0), Vector2(float(x), FAR + 20.0), ROOF + 4.0, CHORD)      # 지붕의 아랫면과 같은 높이에서 시작하면 두 그림의 앞뒤를 정할 수 없다
		k.put(Kit.S.TRUSS, Vector3(float(x), (ROOF + 4.0 + CHORD) * 0.5, (FAR - 10.0) * 0.5), Vector3((-FAR - 50.0) * 0.5, (CHORD - ROOF - 4.0) * 0.5, 3.0), Kit.M.PAINT, {"rot": Vector3(0.0, 90.0, 0.0), "tint": Parts.STEEL * 0.7, "wear": 0.4, "a": Vector4(118.0, 5.0, 2.6, 1.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})
		k.unfold()

# 안쪽 깊은 데의 모의 골목. 지붕 없는 합판 집들이 골목 양쪽에 두 채씩 서 있고, 골목의 끝에 격납고의 큰 문이 보인다.
# [왼쪽, 오른쪽, 뒤 z, 앞 z, 줄, 앞면에 난 구멍들(왼쪽 끝과 바닥에서 잰 네모), 골목 쪽 옆면(1 오른쪽, -1 왼쪽, 0 없음), 앞판과 골목 쪽 벽만 세웠는가]
# 앞판만 세운 세 채는 창에서 드는 달빛 줄기 속에 있다. 상자로 지으면 달빛을 정면으로 받는 벽만 밝은 세로 띠나 세모로 떠서 얇은 판을 따로 세운 것처럼 보인다.
const HOMES: Array = [
	[868.0, 1126.0, -790.0, -540.0, 3, [Rect2(30.0, 0.0, 40.0, 74.0), Rect2(104.0, 42.0, 48.0, 34.0), Rect2(186.0, 42.0, 48.0, 34.0), Rect2(104.0, 120.0, 44.0, 40.0)], 1],
	[930.0, 1126.0, -1110.0, -870.0, 4, [Rect2(34.0, 42.0, 48.0, 34.0), Rect2(120.0, 42.0, 48.0, 34.0), Rect2(34.0, 130.0, 48.0, 40.0), Rect2(120.0, 130.0, 48.0, 40.0)], 1, true],
	[1384.0, 1630.0, -800.0, -560.0, 4, [Rect2(28.0, 42.0, 48.0, 34.0), Rect2(112.0, 0.0, 40.0, 74.0), Rect2(180.0, 42.0, 44.0, 34.0), Rect2(28.0, 126.0, 48.0, 40.0), Rect2(180.0, 126.0, 44.0, 40.0)], -1],
	[1384.0, 1700.0, -1120.0, -880.0, 3, [Rect2(40.0, 42.0, 48.0, 34.0), Rect2(150.0, 0.0, 40.0, 74.0)], -1, true],
	[250.0, 560.0, -960.0, -740.0, 4, [Rect2(40.0, 126.0, 48.0, 40.0), Rect2(210.0, 126.0, 48.0, 40.0)], 0],
	[2030.0, 2360.0, -1060.0, -820.0, 4, [Rect2(50.0, 126.0, 48.0, 40.0), Rect2(180.0, 126.0, 48.0, 40.0), Rect2(50.0, 220.0, 48.0, 40.0)], 0, true],
]

func _backlot() -> void:
	for e in HOMES:
		_home(float(e[0]), float(e[1]), float(e[2]), float(e[3]), int(e[4]), e[5], int(e[6]), e.size() > 7)
	_tower(2766.0, 2946.0, -790.0, -610.0, 146.0)
	st.car(1212.0, GROUND, -640.0, 1.0, 0, {"tint": Color(0.090, 0.098, 0.100), "dust": 0.9, "rust": 0.8, "blocks": true})      # 골목을 막아 둔 헌 차. 바퀴를 빼고 벽돌로 괴었다
	dr.stand_target(1326.0, GROUND, -716.0, {"turn": 14.0, "s": 0.7, "high": 46.0})

func _home(a: float, b: float, z0: float, z1: float, rows: int, holes: Array, lane: int, open: bool = false) -> void:
	var skin: Dictionary = {"tint": Drill.PLY * 1.05, "wear": 0.4, "b": Vector4(38.0, 0.3, 0.1, 0.12)}
	var top: float = GROUND - 76.0 * float(rows)
	var gaps: Array = holes.map(func(r: Rect2) -> Rect2: return Rect2(a + r.position.x, GROUND - r.end.y, r.size.x, r.size.y))
	dr.wall_with(a, b, top, GROUND, z1, Kit.M.BOARD, skin, gaps, 8.0)
	for s in [-1, 1]:
		var x: float = a + 4.0 if s < 0 else b - 4.0
		if open and s != lane:
			continue
		if s == lane:      # 골목 쪽 벽에는 문과 창이 나 있다
			var deep: float = z1 - 8.0 - z0
			dr.ply_side(x, GROUND, z0, z1 - 8.0, rows, {"face": float(s), "tint": Drill.PLY * 1.05, "holes": [[z0 + deep * 0.16, z0 + deep * 0.16 + 44.0, 42.0, 76.0], [z0 + deep * 0.56, z0 + deep * 0.56 + 38.0, 0.0, 74.0]]})
		else:
			k.solid(Vector3(x - 4.0, top, z0), Vector3(x + 4.0, GROUND, z1 - 8.0), Kit.M.BOARD, skin, {"sides": "lr"})
	if open:      # 뒤에서 버팀목이 앞판을 받친다
		for x in [a + 38.0, a + 114.0]:
			dr.rod(Vector3(float(x), top + 60.0, z1 - 12.0), Vector3(float(x), GROUND, z1 - 104.0), 3.4, Drill.PLY * 0.7)
		return
	k.block(Vector3(a, top, z0 - 8.0), Vector3(b, GROUND, z0), Kit.M.BOARD, skin)

# 줄 타고 내려오기를 익히는 탑. 쇠기둥 골조의 앞면에 합판을 대고 층마다 창을 냈다. 꼭대기의 들보에서 줄이 내려온다
func _tower(a: float, b: float, z0: float, z1: float, top: float) -> void:
	var skin: Dictionary = {"tint": Drill.PLY * 0.95, "wear": 0.4, "b": Vector4(38.0, 0.3, 0.1, 0.12)}
	var mid: float = (a + b) * 0.5
	dr.wall_with(a, b, top + 40.0, GROUND, z1, Kit.M.BOARD, skin, [Rect2(mid - 25.0, 500.0, 50.0, 100.0), Rect2(a + 24.0, 366.0, 46.0, 56.0), Rect2(b - 74.0, 250.0, 46.0, 56.0)], 8.0)
	k.solid(Vector3(a, top + 40.0, z0), Vector3(a + 8.0, GROUND, z1 - 8.0), Kit.M.BOARD, skin, {"sides": "lr"})
	k.solid(Vector3(b - 8.0, top + 40.0, z0), Vector3(b, GROUND, z1 - 8.0), Kit.M.BOARD, skin, {"sides": "lr"})
	k.block(Vector3(a, top + 40.0, z0 - 8.0), Vector3(b, GROUND, z0), Kit.M.BOARD, skin)
	k.card(z1 + 6.0)
	for x in [a + 4.0, b - 4.0]:
		dr.post(float(x), top - 30.0, GROUND, z1 + 5.0, 4.0, Parts.STEEL * 0.8)
	p.beam(Vector3(a - 14.0, top - 26.0, z1 + 5.0), Vector3(b + 14.0, top - 26.0, z1 + 5.0), 9.0, 12.0, Parts.STEEL * 0.8, 0.4)
	for x in [a + 47.0, b - 51.0]:
		p.rope(Vector3(float(x), top - 20.0, z1 + 8.0), Vector3(float(x) + 2.0, GROUND, z1 + 14.0), 1.5, Color(0.12, 0.11, 0.09))
	k.uncard()

# ── 바닥과 양 끝 ─────────────────────────────────────────────

func _floor() -> void:
	var x0: float = LEFT - 360.0
	var x1: float = WIDE + 500.0
	var pit := Vector2(Tutorial.SPIKE_X_START - 8.0, Tutorial.SPIKE_X_END + 8.0)
	const PIT_BACK: float = -122.0
	var top: Dictionary = {"tint": Parts.CONC * 0.92, "b": Vector4(208.0, 0.34, 0.0, 0.0), "wear": 0.7, "r": 0.8}
	var face: Dictionary = {"tint": Parts.CONC * 0.9, "b": Vector4(232.0, 400.0, 0.9, 0.9), "wear": 0.9, "r": 1.6}
	var iron: Dictionary = {"tint": Parts.STEEL, "wear": 0.6, "r": 1.1, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	floor_ = k.mass(Vector3(x0, GROUND, FAR - 40.0), Vector3(x1, GROUND + 66.0, EDGE), {"sides": "t", "look": "floor", "hollow": true})
	for e in [Vector2(x0, pit.x), Vector2(pit.y, x1)]:
		var s: Vector2 = e
		k.block(Vector3(s.x, GROUND, FAR - 40.0), Vector3(s.y, GROUND + 6.0, EDGE - 3.0), Kit.M.FLOOR, top)
		k.block(Vector3(s.x, GROUND + 5.0, FAR - 40.0), Vector3(s.y, GROUND + 66.0, EDGE - 2.0), Kit.M.CONCRETE, face)
		k.block(Vector3(s.x, GROUND + 0.6, EDGE - 4.0), Vector3(s.y, GROUND + 13.0, EDGE), Kit.M.PAINT, iron)
	k.block(Vector3(pit.x, GROUND, FAR - 40.0), Vector3(pit.y, GROUND + 6.0, PIT_BACK), Kit.M.FLOOR, top)
	k.block(Vector3(pit.x, GROUND + 14.0, FAR - 40.0), Vector3(pit.y, GROUND + 66.0, EDGE - 2.0), Kit.M.CONCRETE, face)
	k.block(Vector3(pit.x, GROUND + 12.6, EDGE - 4.0), Vector3(pit.y, GROUND + 21.0, EDGE), Kit.M.PAINT, iron)
	dr.lip(-60.0, pit.x - 4.5, GROUND, 3.0, EDGE + 0.6, 0.14)
	dr.lip(pit.y + 4.5, WIDE + 60.0, GROUND, 3.0, EDGE + 0.6, 0.14)
	k.close()
	var xs: Array = []
	var first: float = Tutorial.SPIKE_X_START + 18.0
	for j in int((Tutorial.SPIKE_X_END - 12.0 - (first - 6.0)) / 24.0) + 1:
		xs.append(first + 24.0 * float(j))
	p.trench(pit.x, pit.y, GROUND, 12.0, PIT_BACK, EDGE, GROUND - 30.0, xs, floor_)
	for x in [pit.x - 47.0, pit.y + 47.0]:
		k.mark(Kit.K.HAZARD, Vector3(float(x), GROUND + 24.0, EDGE - 2.0), Vector2(46.0, 7.0), Kit.F.WALL, Color(0.34, 0.33, 0.30), 0.60, Vector4(15.0, 1.0, 0.0, 0.0))
	p.under({"world_size": Vector2(WIDE, 720.0), "ground_y": GROUND}, G.LOW, G.UNDER, {"valves": [610.0, 1930.0, 3250.0]})

# 왼쪽 끝 벽. 아래는 콘크리트 턱이고 위는 함석이다. 요원이 들어온 쇠문과 그 위의 등이 있다
func _ends() -> void:
	k.mass(Vector3(LEFT - 40.0, ROOF, FAR - 30.0), Vector3(LEFT, 470.0, 60.0), {"sides": "r", "tol": 8.0})
	k.block(Vector3(LEFT - 40.0, ROOF, FAR - 30.0), Vector3(LEFT, 470.0, 60.0), Kit.M.TIN, {"tint": Color(0.150, 0.165, 0.172), "wear": 0.4, "takes": false, "b": Vector4(96.0, 190.0, 0.30, 1.0)})
	k.close()
	k.solid(Vector3(LEFT - 40.0, 470.0, FAR - 30.0), Vector3(LEFT + 6.0, GROUND, 60.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.8, "b": Vector4(150.0, 0.0, 0.8, 0.7)}, {"sides": "rt"})
	k.mass(Vector3(LEFT, 484.0, -206.0), Vector3(LEFT + 10.0, GROUND, -138.0), {"sides": "r", "tol": 5.0})
	k.block(Vector3(LEFT, 484.0, -206.0), Vector3(LEFT + 10.0, GROUND, -138.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.6, "wear": 0.5})
	p.plate(Vector3(LEFT + 1.0, 491.0, -200.0), Vector3(LEFT + 8.4, GROUND - 2.0, -144.0), Color(0.100, 0.112, 0.110), 0.6)
	p.plate(Vector3(LEFT + 8.0, 542.0, -152.0), Vector3(LEFT + 12.0, 545.0, -160.0), Parts.STEEL_L, 0.5)
	k.close()

# ── 1. 준비 자리와 첫 집 ──────────────────────────────────────

func _ready_corner() -> void:
	dr.ply_wall(-30.0, GROUND, -230.0, 6, 2, [], {"prop": 0.0, "shots": 0})
	dr.lockers(-14.0, GROUND, -229.0, 5, {"ajar": 3})
	dr.plan_board(92.0, 496.0, -229.6, 74.0, 46.0, [Rect2(0.05, 0.30, 0.17, 0.42), Rect2(0.11, 0.30, 0.0, 0.26), Rect2(0.30, 0.44, 0.10, 0.16), Rect2(0.44, 0.10, 0.16, 0.62), Rect2(0.60, 0.30, 0.17, 0.42), Rect2(0.68, 0.30, 0.0, 0.30), Rect2(0.80, 0.44, 0.14, 0.28), Rect2(0.03, 0.88, 0.94, 0.0)])
	rl.bench(134.0, GROUND, -196.0, 66.0)

const H1 := Vector2(330.0, 788.0)

func _house_one() -> void:
	dr.ply_wall(H1.x, GROUND, -130.0, 6, 2, [Rect2(120.0, 40.0, 48.0, 32.0)], {"prop": 0.0, "shots": 7})
	dr.ply_wall(H1.x + 306.0, GROUND, -130.0, 4, 2, [Rect2(84.0, 40.0, 40.0, 32.0)], {"prop": 0.0, "shots": 5})
	dr.ply_wall(H1.x, GROUND, -430.0, 12, 3, [Rect2(48.0, 0.0, 40.0, 74.0)], {"prop": 0.0, "shots": 12})
	dr.ply_side(H1.x + 4.0, GROUND, -430.0, -136.0, 2, {"face": 1.0})
	dr.ply_side(H1.y - 4.0, GROUND, -430.0, -136.0, 2, {"face": -1.0, "holes": [[-330.0, -290.0, 0.0, 72.0]]})
	dr.ply_side(H1.x + 330.0, GROUND, -430.0, -260.0, 2, {"face": -1.0})
	# 두 앞벽을 잇는 각목. 문 위를 가로질러 벽이 벌어지지 않게 잡는다
	dr.bar(Vector3(H1.x + 222.0, 453.0, -133.0), Vector3(H1.x + 312.0, 453.0, -133.0), 3.4, 6.0, Drill.PLY * 0.42, Kit.M.BOARD, {"b": Vector4(0.0, 0.4, 0.3, 0.5)})
	k.letters("1", Vector3(H1.x + 46.0, 498.0, -129.4), 74.0, Kit.F.WALL, PAINT_W, 0.72)
	dr.stand_target(604.0, GROUND, -388.0, {"turn": 6.0})
	dr.tyres(470.0, GROUND, -396.0, 5)
	dr.tyres(496.0, GROUND, -400.0, 3)

# ── 2. 비계 ─────────────────────────────────────────────────

func _climb() -> void:
	for e in [[Tutorial.JUMP_PLATFORM_1, 180.0], [Tutorial.JUMP_PLATFORM_2, 180.0], [Tutorial.JUMP_PLATFORM_3, 160.0]]:
		var at: Vector2 = e[0]
		var half: float = float(e[1]) * 0.5
		var y: float = at.y - 12.0
		st.scaffold(at.x - half, at.x + half, GROUND, [y], -50.0, 6.4, {"tie": false})
		if GROUND - y > 150.0:      # 키가 큰 것은 뒤로 뻗은 버팀대가 붙든다
			for s in [-1.0, 1.0]:
				var px: float = at.x + (half - 16.0) * float(s)
				dr.rod(Vector3(px, GROUND - (GROUND - y) * 0.62, -40.0), Vector3(px + 12.0 * float(s), GROUND - 2.0, -112.0), 1.3, Drill.DEEP * 1.25)
				p.plate(Vector3(px + 12.0 * float(s) - 5.0, GROUND - 2.0, -118.0), Vector3(px + 12.0 * float(s) + 5.0, GROUND, -107.0), Drill.DEEP, 0.7)
	dr.ply_wall(973.0, GROUND, -60.0, 2, 1, [], {"prop": 0.0, "shots": 2})      # 첫 비계의 뒷기둥에 세워 묶은 합판. 칸의 번호를 적었다
	k.letters("2", Vector3(1011.0, 561.0, -59.4), 54.0, Kit.F.WALL, PAINT_W, 0.72)

# ── 3. 사격 칸 ───────────────────────────────────────────────

func _range() -> void:
	dr.ply_wall(1662.0, GROUND, -430.0, 13, 3, [], {"prop": 0.0, "shots": 46})
	for x in [1653.4, 2155.6]:      # 뒷벽과 칸막이가 만나는 모서리의 기둥. 없으면 그 틈으로 빛이 새어 벽이 따로 선 것처럼 보인다
		k.block(Vector3(float(x), GROUND - 227.0, -438.0), Vector3(float(x) + 9.0, GROUND, -429.6), Kit.M.BOARD, {"tint": Drill.PLY * 0.50, "wear": 0.5, "r": 0.4, "b": Vector4(0.0, 0.4, 0.3, 0.5)})
	dr.target_rail(1796.0, 2110.0, 352.0, -330.0, ROOF)      # 왼쪽 끝이 화면에 들 때는 칸막이가 이미 비켜난 자리다. 더 길면 칸막이 너머로 비친다
	for e in [[1822.0, 0.84], [1930.0, 1.14], [2058.0, 0.76]]:
		dr.paper_target(float(e[0]), 352.0, -330.0, float(e[1]))
	dr.sandbags(1700.0, GROUND, -380.0, 16, 4)
	k.letters("3", Vector3(2112.0, 508.0, -429.4), 72.0, Kit.F.WALL, PAINT_W, 0.78)      # 왼쪽에 적으면 사격 안내판이 반쯤 가린다
	dr.brass(1690.0, 1800.0, GROUND, -84.0, -8.0, 44)

# ── 4. 모의 집 ───────────────────────────────────────────────

const H4 := Vector2(2214.0, 2632.0)

func _house_four() -> void:
	dr.ply_wall(H4.x, GROUND, -150.0, 11, 3, [Rect2(74.0, 40.0, 56.0, 40.0), Rect2(170.0, 0.0, 44.0, 76.0), Rect2(292.0, 40.0, 56.0, 40.0), Rect2(100.0, 130.0, 46.0, 44.0), Rect2(292.0, 130.0, 46.0, 44.0)], {"prop": 0.0, "shots": 12})
	dr.ply_wall(H4.x, GROUND, -430.0, 11, 4, [], {"prop": 0.0, "shots": 9})
	dr.ply_side(H4.x + 4.0, GROUND, -430.0, -156.0, 3, {"face": -1.0, "holes": [[-330.0, -280.0, 40.0, 76.0]]})
	dr.ply_side(H4.y - 4.0, GROUND, -430.0, -156.0, 3, {"face": 1.0})
	dr.ply_side(H4.x + 256.0, GROUND, -430.0, -230.0, 3, {"face": 1.0})
	k.letters("4", Vector3(H4.x + 40.0, 424.0, -149.4), 74.0, Kit.F.WALL, PAINT_W, 0.72)
	dr.stand_target(2400.0, GROUND, -380.0, {"turn": -9.0})

# ── 5. 폭파 칸 ───────────────────────────────────────────────

func _blast() -> void:
	dr.blast_bay(2712.0, 3058.0, GROUND, -240.0, {"h": 206.0, "burns": [[0.34, 0.24, 62.0], [0.62, 0.36, 78.0], [0.88, 0.60, 38.0]]})
	k.letters("5", Vector3(2748.0, 433.0, -239.4), 58.0, Kit.F.WALL, PAINT_W, 0.72)      # 안내판의 뒤로 들어갈 때 아래가 삐져나오지 않는 크기다
	dr.sandbags(2978.0, GROUND, -196.0, 3, 3)

# ── 6. 가시 길 ───────────────────────────────────────────────

func _trap() -> void:
	dr.ply_wall(3100.0, GROUND, -170.0, 8, 2, [Rect2(190.0, 38.0, 50.0, 34.0)], {"prop": 0.0, "shots": 6})
	k.letters("6", Vector3(3138.0, 498.0, -169.4), 74.0, Kit.F.WALL, PAINT_W, 0.72)

# ── 칸막이와 차단막 ──────────────────────────────────────────

func _gates() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	for x in Tutorial.GATES.values():
		dev.emitters(Vector2(float(x), HANG), 350.0)
	var at: Array = Tutorial.GATES.values()
	dr.ply_side(float(at[0]), GROUND, -430.0, -46.0, 4, {"face": -1.0})
	dr.ply_side(float(at[1]), GROUND, -430.0, -46.0, 3, {"face": -1.0})
	for i in [2, 3]:
		k.solid(Vector3(float(at[i]) - 9.0, 350.0, -300.0), Vector3(float(at[i]) + 9.0, GROUND, -46.0), Kit.M.IRON, {"tint": Color(0.100, 0.108, 0.112), "wear": 0.5, "b": Vector4(84.0, 120.0, 0.2, 0.8), "takes": true}, {"sides": "lrt"})
	dr.ply_side(float(at[4]), GROUND, -430.0, -46.0, 3, {"face": -1.0})
	# 안내판이 걸리는 봉. [왼쪽, 오른쪽, 쇠줄의 자리들]
	for e in [[190.0, 372.0, [210.0, 350.0]], [872.0, 1030.0, [886.0, 1014.0]], [1590.0, 1840.0, [1604.0, 1822.0]], [2110.0, 2512.0, [2130.0, 2330.0, 2490.0]], [2640.0, 3130.0, [2660.0, 2890.0, 3110.0]], [3180.0, 3470.0, [3200.0, 3450.0]]]:
		dr.batten(float(e[0]), float(e[1]), HANG - 3.0, -6.0, ROOF, e[2])

# ── 7. 나가는 문 ─────────────────────────────────────────────

func _exit() -> void:
	var x: float = Tutorial.GOAL_X
	var c: Dictionary = {"tint": Parts.CONC * 0.9, "b": Vector4(98.0, 124.0, 0.9, 0.6), "wear": 0.8, "r": 1.6, "takes": true}
	var z: float = -16.0
	const DEEP: float = -110.0
	k.mass(Vector3(RIGHT, ROOF, DEEP), Vector3(WIDE + 500.0, GROUND, z), {"sides": "l", "hollow": true})
	k.block(Vector3(RIGHT, ROOF, DEEP), Vector3(x - 34.0, GROUND, z), Kit.M.CONCRETE, c)
	k.block(Vector3(x + 34.0, ROOF, DEEP), Vector3(WIDE + 500.0, GROUND, z), Kit.M.CONCRETE, c)
	k.block(Vector3(x - 34.0, ROOF, DEEP), Vector3(x + 34.0, GROUND - 162.0, z), Kit.M.CONCRETE, c)
	k.close()
	k.zone = "far"      # 뒤로 이어지는 옆면은 성기게 구워도 된다
	k.solid(Vector3(RIGHT, ROOF, FAR - 30.0), Vector3(WIDE + 500.0, GROUND, DEEP), Kit.M.CONCRETE, c, {"sides": "l"})
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	dev.exit_door(x, GROUND)
	# 문 위의 표지에 전기를 대는 관. 위로 올라가 단자함에서 벽 속으로 들어간다
	k.card(z)
	p.conduit(Vector3(x + 52.0, 300.0, z + 1.6), Vector3(x + 52.0, 411.0, z + 1.6), 1.3)
	p.conduit(Vector3(x + 52.0, 411.0, z + 1.6), Vector3(x + 26.0, 411.0, z + 1.6), 1.3)
	p.cabinet(Vector3(x + 42.0, 262.0, z), Vector3(x + 62.0, 300.0, z + 8.0), Parts.STEEL * 0.8)
	p.conduit(Vector3(x + 52.0, ROOF, z + 1.6), Vector3(x + 52.0, 262.0, z + 1.6), 1.3)
	k.uncard()

# ── 관찰차 ──────────────────────────────────────────────────

# 격납고의 천장 기중기. 두 대들보가 앞뒤로 뻗어 있고, 지붕 트러스에 매단 레일을 따라 좌우로 다닌다. 운전실을 관찰실로 고쳐 쓰고,
# 그 밑에 둥근 카메라를 달았다. 쇠공 속의 큰 눈이 훈련 시작점을 내려다본다.
const RAILS: Array = [-300.0, -1190.0]
const GIRDERS: Array = [1152.0, 1288.0]
const CAB := Rect2(1122.0, 84.0, 196.0, 94.0)
const CAB_Z := Vector2(-476.0, -350.0)
const EYE := Vector3(1220.0, 232.0, -404.0)
const EYE_R: float = 50.0
const SWAY: float = 36.0          # 레일을 따라 좌우로 오가는 길이

func _car() -> void:
	k.zone = "mid"
	for z in RAILS:      # 트러스 밑에 매단 레일
		k.card(float(z) + 1.4)      # 가운데 판의 깊이로 놓는다
		p.beam(Vector3(LEFT, 20.0, float(z)), Vector3(RIGHT, 20.0, float(z)), 12.0, 26.0, Parts.STEEL * 0.7, 0.4, 90.0, 2.4, 2.8, 150.0, 1.0)
		k.uncard()
	k.zone = "car"
	k.sprite = "car"
	k.kind = Kit.MOVER
	for x in GIRDERS:
		k.solid(Vector3(float(x) - 9.0, 34.0, float(RAILS[1]) + 6.0), Vector3(float(x) + 9.0, 78.0, float(RAILS[0]) - 2.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.95, "wear": 0.5, "b": Vector4(0.7, 0.0, 0.0, 1.0)}, {"sides": "lrb"})
		k.card(float(RAILS[0]) + 14.0)      # 레일을 물고 구르는 바퀴 틀
		p.plate(Vector3(float(x) - 21.0, 15.0, float(RAILS[0]) + 7.0), Vector3(float(x) + 21.0, 50.0, float(RAILS[0]) + 13.0), Parts.STEEL_L * 0.55, 0.5)
		for q in [-11.0, 11.0]:
			k.put(Kit.S.CYL, Vector3(float(x) + float(q), 26.0, float(RAILS[0]) + 14.0), Vector3(6.5, 1.6, 6.5), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.42, "b": Vector4(0.5, 0.0, 0.0, 0.0), "r": 0.6})
		k.uncard()
	# 운전실. 아래는 쇠판이고 위는 창이다
	var a := Vector3(CAB.position.x, CAB.position.y, CAB_Z.x)
	var b := Vector3(CAB.end.x, CAB.end.y, CAB_Z.y)
	var tint: Color = Parts.STEEL_L * 0.62
	const SILL: float = 140.0
	k.mass(a, b, {"sides": "lrb", "hollow": true})
	p.plate(a, Vector3(b.x, a.y + 9.0, b.z), tint, 0.5)
	p.plate(Vector3(a.x, SILL, a.z), b, tint, 0.55)
	p.plate(a, Vector3(b.x, b.y, a.z + 5.0), tint * 0.5, 0.4)
	for x in [a.x, a.x + 62.0, b.x - 67.0, b.x - 5.0]:
		p.plate(Vector3(float(x), a.y, b.z - 5.0), Vector3(float(x) + 5.0, SILL + 2.0, b.z), tint, 0.5)
	for x in [a.x, b.x - 5.0]:
		p.plate(Vector3(float(x), a.y, a.z), Vector3(float(x) + 5.0, SILL + 2.0, a.z + 8.0), tint, 0.5)
	for e in [[a.x + 4.0, a.x + 64.0, 3.0, 0.085, 11], [a.x + 65.0, b.x - 65.0, 1.0, 0.105, 407], [b.x - 64.0, b.x - 4.0, 4.0, 0.080, 733]]:      # 때 낀 유리. 속의 불빛이 비친다. 왼쪽 칸은 블라인드를 내렸고 오른쪽 칸에는 선반이 있다
		k.block(Vector3(float(e[0]), a.y + 8.0, b.z - 3.4), Vector3(float(e[1]), SILL + 1.0, b.z - 2.6), Kit.M.PANE, {"tint": Color(1.0, 0.64, 0.34), "r": 0.1, "b": Vector4(float(e[3]), 0.0, 0.9, float(e[2])), "seed": int(e[4])})
	for x in [a.x + 14.0, a.x + 56.0, a.x + 98.0, a.x + 140.0, a.x + 182.0]:      # 쇠판의 리벳
		for y in [SILL + 5.0, b.y - 5.0]:
			dr.disc(Vector3(float(x), float(y), b.z + 0.2), 1.3, 0.6, Kit.M.PAINT, {"tint": tint * 1.1, "wear": 0.5})
	k.close()
	k.card(CAB_Z.y + 2.0)      # 지붕의 처마와 앞 난간
	p.plate(Vector3(a.x - 5.0, a.y - 3.0, b.z - 4.0), Vector3(b.x + 5.0, a.y + 2.0, b.z + 9.0), tint * 0.8, 0.5, 1.0)
	k.uncard()
	for x in GIRDERS:      # 대들보에 매단 네 다리
		for z in [CAB_Z.x + 14.0, CAB_Z.y - 14.0]:
			k.card(float(z))
			p.plate(Vector3(float(x) - 6.0, 76.0, float(z) - 6.0), Vector3(float(x) + 6.0, a.y + 1.0, float(z) + 6.0), Parts.STEEL * 0.8, 0.5)
			k.uncard()
	# 레일을 따라 늘어진 전깃줄이 운전실로 들어간다
	k.card(-296.0)
	p.sag(Vector3(1306.0, 34.0, -296.0), Vector3(1412.0, 34.0, -296.0), 34.0, 1.6)
	p.sag(Vector3(1412.0, 34.0, -296.0), Vector3(1532.0, 34.0, -296.0), 40.0, 1.6)
	k.uncard()
	# 둥근 카메라. 멍에의 두 팔이 쇠공을 양옆에서 잡는다
	k.card(EYE.z)
	k.put(Kit.S.CYL, Vector3(EYE.x, CAB.end.y + 3.0, EYE.z), Vector3(30.0, 4.0, 30.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.7, "wear": 0.5, "r": 1.0})
	for q in [-1.0, 1.0]:
		var x: float = EYE.x + (EYE_R + 5.0) * float(q)
		p.plate(Vector3(x - 4.0, CAB.end.y + 5.0, EYE.z - 13.0), Vector3(x + 4.0, EYE.y + 14.0, EYE.z + 13.0), tint * 0.9, 0.5)
		k.put(Kit.S.CYL, Vector3(x, EYE.y, EYE.z), Vector3(11.0, 6.5, 11.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL * 0.6, "wear": 0.5, "r": 0.8})
		k.put(Kit.S.CYL, Vector3(x + 6.0 * float(q), EYE.y, EYE.z), Vector3(4.4, 2.0, 4.4), Kit.M.STEEL, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.BARE * 0.5, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.5})
	p.plate(Vector3(EYE.x - EYE_R - 9.0, CAB.end.y + 5.0, EYE.z - 13.0), Vector3(EYE.x + EYE_R + 9.0, CAB.end.y + 11.0, EYE.z + 13.0), tint * 0.9, 0.5)
	k.put(Kit.S.BALL, EYE, Vector3(EYE_R, EYE_R, EYE_R), Kit.M.PAINT, {"tint": Color(0.060, 0.068, 0.074), "wear": 0.25, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	var d := Vector3(-0.42, 0.34, 0.84).normalized()
	var turn := Quaternion(Vector3.UP, d)
	var ice := Color(0.74, 0.90, 1.0)
	k.put(Kit.S.TUBE, EYE + d * (EYE_R - 2.0), Vector3(37.0, 9.0, 37.0), Kit.M.PAINT, {"quat": turn, "tint": Parts.STEEL * 0.7, "wear": 0.5, "a": Vector4(4.0, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, EYE + d * (EYE_R + 0.5), Vector3(33.5, 0.8, 33.5), Kit.M.PLAIN, {"quat": turn, "tint": Color(0.006, 0.008, 0.010), "takes": false})
	k.put(Kit.S.TUBE, EYE + d * (EYE_R + 2.0), Vector3(32.0, 0.8, 32.0), Kit.M.GLOW, {"quat": turn, "tint": ice, "a": Vector4(1.6, 0.0, 0.0, 0.0), "b": Vector4(0.22, 0.0, 0.0, 0.0)})
	k.put(Kit.S.TUBE, EYE + d * (EYE_R + 2.0), Vector3(18.0, 0.8, 18.0), Kit.M.GLOW, {"quat": turn, "tint": ice, "a": Vector4(10.0, 0.0, 0.0, 0.0), "b": Vector4(0.13, 0.0, 0.0, 0.0)})
	k.put(Kit.S.TUBE, EYE + d * (EYE_R + 2.4), Vector3(19.0, 0.9, 19.0), Kit.M.GLOW, {"quat": turn, "tint": ice, "a": Vector4(1.6, 0.0, 0.0, 0.0), "b": Vector4(0.42, 0.0, 0.0, 0.0)})
	k.uncard()
	k.rect_light(EYE + d * (EYE_R + 9.0), turn * Vector3(18.0, 0.0, 0.0), turn * Vector3(0.0, 0.0, 18.0), d, ice, 2.0, 50.0, 80.0, G.CAR)
	k.zone = "near"
	k.sprite = ""
	k.kind = Kit.SOLID

# ── 얼룩과 바닥의 줄 ─────────────────────────────────────────

func _marks() -> void:
	# 비행기를 끌어들이던 안내 줄. 큰 문까지 곧게 이어진다
	k.mark(Kit.K.STRIPE, Vector3(1255.0, GROUND, -690.0), Vector2(3.2, 520.0), Kit.F.TOP, Color(0.36, 0.35, 0.31), 0.60)
	for x in [236.0, 1716.0]:      # 출발선과 사격선
		k.mark(Kit.K.STRIPE, Vector3(float(x), GROUND, -58.0), Vector2(2.6, 60.0), Kit.F.TOP, Color(0.44, 0.43, 0.39), 0.70)
	for e in [[430.0, -60.0, 90.0, 22.0], [905.0, -190.0, 60.0, 40.0], [1130.0, -520.0, 80.0, 50.0], [1610.0, -88.0, 52.0, 26.0], [2100.0, -240.0, 70.0, 34.0], [2560.0, -70.0, 66.0, 24.0], [3500.0, -120.0, 74.0, 40.0], [3300.0, -90.0, 40.0, 22.0]]:
		k.mark(Kit.K.OIL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.020, 0.020, 0.021), 0.75)
	for e in [[1040.0, -410.0, 0.10], [1330.0, -430.0, -0.06], [3500.0, -420.0, 0.22]]:
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(9.0, 300.0), Kit.F.TOP, Color(0.030, 0.030, 0.032), 0.55, Vector4.ZERO, float(e[2]))
	for x in [700.0, 1480.0, 2400.0, 3540.0]:
		k.mark(Kit.K.CRACK, Vector3(float(x), GROUND, -150.0 - fmod(float(x), 90.0)), Vector2(70.0, 26.0), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, 0.4)
	# 합판 벽의 아래쪽은 발과 신에 쓸렸고, 비에 젖은 자리가 있다
	for e in [[430.0, -129.6, 90.0], [700.0, -129.6, 60.0], [1870.0, -429.6, 180.0], [2300.0, -149.6, 80.0], [2540.0, -149.6, 80.0], [3230.0, -169.6, 120.0]]:
		k.mark(Kit.K.SPLASH, Vector3(float(e[0]), GROUND - 14.0, float(e[1])), Vector2(float(e[2]), 14.0), Kit.F.WALL, Color(0.050, 0.046, 0.040), 0.55)
	for e in [[372.0, -129.6, 0.5], [744.0, -129.6, 0.4], [2244.0, -149.6, 0.45], [2600.0, -149.6, 0.55], [3380.0, -169.6, 0.5]]:
		k.mark(Kit.K.DAMP, Vector3(float(e[0]), GROUND - 100.0, float(e[1])), Vector2(24.0, 46.0), Kit.F.WALL, Color(0.060, 0.052, 0.042), float(e[2]))
	# 콘크리트 건물의 물 자국과 금
	k.mark(Kit.K.RUN, Vector3(3648.0, 210.0, -16.0), Vector2(26.0, 120.0), Kit.F.WALL, Color(0.055, 0.052, 0.048), 0.62, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(3778.0, 330.0, -16.0), Vector2(20.0, 150.0), Kit.F.WALL, Color(0.060, 0.056, 0.050), 0.55, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(3640.0, 380.0, -16.0), Vector2(64.0, 30.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 1.2)
	k.mark(Kit.K.PATCH, Vector3(3630.0, 500.0, -16.0), Vector2(18.0, 13.0), Kit.F.WALL, Color(0.250, 0.246, 0.236), 0.7)
	k.mark(Kit.K.SPLASH, Vector3(3700.0, GROUND - 12.0, -16.0), Vector2(200.0, 12.0), Kit.F.WALL, Color(0.055, 0.052, 0.048), 0.6)

# ── 빛 ──────────────────────────────────────────────────────

# 등 하나가 빛 묶음 하나를 쓴다. [이름, 갓의 자리, 반지름, 세기, 묶음]
const LAMPS: Array = [
	["lock", Vector3(112.0, 404.0, -160.0), 14.0, 430.0, G.LOCK],            # 옷장과 도면판 위
	["house", Vector3(560.0, 330.0, -300.0), 24.0, 1300.0, G.HOUSE],         # 첫 집의 속. 문과 창과 벽 너머로 빛이 샌다
	["alley", Vector3(1262.0, 356.0, -800.0), 18.0, 560.0, G.BACKLOT],       # 깊은 골목에 켜 둔 등
	["range", Vector3(1848.0, 262.0, -120.0), 24.0, 1150.0, G.RANGE],        # 표적 위
	["town", Vector3(2424.0, 340.0, -300.0), 20.0, 760.0, G.TOWN],           # 모의 집의 속
	["blast", Vector3(2840.0, 300.0, -120.0), 22.0, 950.0, G.BLAST],         # 폭파 칸
	["trap", Vector3(3336.0, 330.0, -90.0), 16.0, 440.0, G.TRAP],            # 가시 길
]
const FLOOD_AT := Vector3(1600.0, 40.0, 58.0)
const FLOOD_TO := Vector3(1170.0, GROUND, -80.0)

func _lights() -> void:
	for e in LAMPS:
		var at: Vector3 = e[1]
		k.zone = "far" if at.z < -500.0 else "near"
		dr.shade_lamp(at, float(e[2]), float(e[3]), at.y - ROOF, {"rope": true, "group": int(e[4])})
	k.zone = "near"
	p.flood(FLOOD_AT, FLOOD_TO, Vector2(34.0, 24.0), 2300.0, 11.0, 22.0, G.FLOOD, Drill.AMBER, Parts.STEEL, Vector3(FLOOD_AT.x, ROOF, FLOOD_AT.z))      # 비계를 비추는 투광등
	k.rect_light(Vector3(Tutorial.GOAL_X, 456.0, -76.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, 1.0, 0.18), Color(1.0, 0.66, 0.30), 30.0, 70.0, 89.0, G.DOOR)
	dr.fill(LEFT, WIDE + 60.0, ROOF + 40.0, 0.44, {"group": G.FILL})
