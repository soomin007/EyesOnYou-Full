extends RefCounted

# 정비 갱도(5막, 드라이브를 숨겨서 들고 나가는 길). 환한 시설 복도가 끊긴 데서 수직굴의 턱 둘을 딛고 내려가, 천장이 낮은 굴로 빠져나간다.
# 빛은 거의 없다. 왼쪽 위에서 복도의 불빛이 굴 벽으로 쏟아지고, 아래에서는 대피 칸마다 달린 등이 오른쪽으로 갈수록 약해진다.
# 게임에서는 불이 꺼진 채로 지난다. 턱 둘의 위에 달린 벽등만 옅게 남아 뛰어내릴 자리를 보여 준다(LEDGES).
# 굴 옆은 아직 돌아가는 시설이다. 환기 틈 두 곳으로 그 안의 조용한 불빛이 새어 나온다. 끝에는 잠긴 둥근 철문이 하나 있다.
# 천장(y 1000)에 붙은 수색등의 레일과 등은 게임이 그린다. 굴의 위쪽은 그 자리를 비워 둔다.
#     python tools/bake/bake.py shoot escape_conceal_0 --res 0.5 --spp 0.12
#     python tools/bake/bake.py view escape_conceal_0 <그림.jpg> --cam "640,572;1100,1062;2010,1140;3360,1140"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Exit: GDScript = preload("res://tools/bake/parts/Exit.gd")

const ROOM: String = "escape_conceal_0"
const LEFT: float = -320.0
const RIGHT: float = 4320.0
const GROUND: float = 1300.0
const EDGE: float = 9.0
const HALL: float = -126.0          # 시설 복도의 뒷벽
const BACK: float = -170.0          # 수직굴과 굴의 뒷벽
const SKY: float = -420.0           # 수직굴이 올라가는 끝. 화면에는 들지 않는다
const LOW: float = 1000.0           # 굴의 천장
const FACE: float = -15.0           # 대피 칸을 품은 바위의 앞면
# [왼쪽 끝, 오른쪽 끝, 바닥, 천장, 뒷벽]
const RUNS: Array = [[LEFT, 440.0, 600.0, 234.0, HALL], [440.0, 720.0, 850.0, SKY, BACK], [720.0, 1000.0, 1090.0, SKY, BACK], [1000.0, 1180.0, 1300.0, SKY, BACK], [1180.0, RIGHT, 1300.0, LOW, BACK]]
const PIPES: Array = [[1064.0, 1082.0, 6.5], [1087.0, 1061.0, 6.5], [1109.0, 1042.0, 5.0]]      # 수직굴을 내려와 굴로 꺾이는 관 [내려오는 x, 굴에서의 y, 반지름]
const HATCH := Vector3(3465.0, 1238.0, 54.0)      # 둥근 철문의 가운데와 반지름

# 턱 위의 벽등. [x, y, 비추는 턱의 높이, 갓의 반너비, 구울 때의 세기, 어둠 속에서 번지는 반너비, 어둠 속에 남는 정도]. 둘째 것이 더 옅다.
# 빛 속에 서면 들킨다는 규칙이 모르는 빛이므로, 경비가 내다볼 수 있는 굴에는 두지 않는다.
const LEDGES: Array = [[604.0, 640.0, 850.0, 19.0, 52.0, 150.0, 0.50], [884.0, 884.0, 1090.0, 16.0, 40.0, 130.0, 0.38]]

const VENTS: Array = [Rect2(1486.0, 1108.0, 140.0, 56.0), Rect2(2444.0, 1108.0, 136.0, 56.0)]      # 옆 시설의 환기 틈

# 빛 묶음(비트)
enum G { HALL = 1, SHAFT = 2, NICHE = 4, VENT = 8, HATCH = 16, DOOR = 32, FILL = 64 }

var k: RefCounted = null
var p: RefCounted = null
var e: RefCounted = null
var map: Dictionary = MapData.room("route_escape_conceal", 0)
var placed: Array[String] = []
var floors: Array[int] = []

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": 0,
		"fog": 0.00042, "fog_g": 0.42, "amb": Vector4(0.0032, 0.0034, 0.0046, 0.024),
		"fog_tint": Vector4(0.93, 0.96, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.30, 0.6),
	}

func zones() -> Dictionary:
	return {
		"near": {"scale": 1.5, "spp": 64},
		"lit": {"scale": 1.5, "spp": 64},
		"low": {"scale": 0.8, "spp": 48},
	}

func beams() -> Array:
	return [{"name": "spill", "from": Vector3(330.0, 240.0, -66.0), "to": Vector3(900.0, 640.0, -110.0), "wide": 26.0, "fog_lights": G.HALL, "behind": -118.0, "eye": 640.0, "order": [[-124.0, 1.0]], "soft": [60.0, 120.0, 60.0]}]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 26.0, EDGE], "moves": [],
		"embers": LEDGES.map(func(q: Array) -> Array: return [q[0], q[1], q[2], q[5], q[6]])}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	e = Exit.new(kit)
	k.zone = "near"
	_shell()
	_hall()
	_shaft()
	_burrow()
	e.chill()
	_exit()
	_lights()

func rough(tone: float, seed_: int = 57) -> Dictionary:
	return e.skin(Exit.STONE * tone, Vector4(0.0, 0.0, 1.0, 0.95), seed_)

func _shell() -> void:
	var tile: Dictionary = e.skin(Color(0.250, 0.253, 0.265), Vector4(118.0, 0.25, 0.0, 0.0), 71).merged({"mat": Kit.M.FLOOR})
	floors = e.climb(RUNS, BACK, EDGE, {"floor": [tile, rough(0.95, 55), rough(0.95, 55), rough(0.75, 55), rough(0.75, 55)], "roof": [e.stone(0.8, 53), rough(0.7), rough(0.7), rough(0.7), rough(0.55, 54)], "riser": rough(0.95, 56),
		"fill": e.skin(Color(0.036, 0.037, 0.042), Vector4(0.0, 0.0, 1.0, 1.0), 43)})
	# 뒷벽들. 복도의 벽은 수직굴의 벽보다 앞에 있어 끊긴 두께가 보인다
	k.mass(Vector3(LEFT, 234.0, BACK), Vector3(440.0, 600.0, HALL), {"sides": "r", "hollow": true})
	k.block(Vector3(LEFT, 234.0, HALL - 30.0), Vector3(440.0, 600.0, HALL), Kit.M.PAINT, {"tint": Color(0.330, 0.334, 0.350), "wear": 0.16, "r": 0.0, "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": true, "seed": 63})
	k.block(Vector3(400.0, 234.0, BACK), Vector3(440.0, 600.0, HALL - 30.0), Kit.M.CONCRETE, rough(0.9))
	k.close()
	rock(Rect2(440.0, SKY, 740.0, GROUND - SKY), BACK, 1.0, 22)

# ── 시설 복도 ─────────────────────────────────────────────

func _hall() -> void:
	# 이어 댄 벽널의 이음매와 걸레받이, 천장등 둘
	k.card(HALL + 1.0)
	for x in [-214.0, -20.0, 152.0, 330.0]:
		k.block(Vector3(float(x) - 1.0, 234.0, HALL), Vector3(float(x) + 1.0, 586.0, HALL + 0.6), Kit.M.PLAIN, {"tint": Color(0.05, 0.05, 0.055), "takes": false})
	k.block(Vector3(LEFT, 586.0, HALL), Vector3(440.0, 600.0, HALL + 2.4), Kit.M.PAINT, e.iron(1.2))
	k.block(Vector3(LEFT, 496.0, HALL), Vector3(440.0, 586.0, HALL + 0.5), Kit.M.PAINT, {"tint": Exit.COAT * 1.2, "wear": 0.12, "r": 0.0, "b": Vector4.ZERO, "takes": true, "seed": 64})      # 허리 아래에 두른 짙은 칠. 환한 벽 앞에서도 요원이 또렷하다
	k.uncard()
	for x in [-60.0, 236.0]:
		e.panel_lamp(Vector3(float(x), 234.0, -72.0), Vector2(62.0, 13.0), 62.0, G.HALL)
	# 복도가 끊긴 자리의 쇠 테. 원래는 여기를 막은 판이 있었다
	k.solid(Vector3(424.0, 234.0, HALL + 0.4), Vector3(440.6, 600.0, HALL + 18.0), Kit.M.PAINT, e.iron(1.3), {"sides": "lr"})
	k.solid(Vector3(424.0, 234.0, HALL + 18.0), Vector3(440.6, 252.0, EDGE + 0.4), Kit.M.PAINT, e.iron(1.3), {"sides": "lrb"})

# ── 수직굴 ────────────────────────────────────────────────

func _shaft() -> void:
	for q in LEDGES:
		e.door_lamp(Vector3(float(q[0]), float(q[1]), BACK), float(q[3]), float(q[4]), G.SHAFT, 90.0)
	# 관 셋이 벽을 타고 내려와 굴로 꺾인다. 굴에서는 칸을 품은 기둥들을 꿰고 오른쪽 끝의 벽으로 들어간다
	const BEND: float = 15.0
	for q in PIPES:
		var x: float = float(q[0])
		var y: float = float(q[1])
		var r: float = float(q[2])
		var z: float = BACK + 13.0
		var tint: Color = Exit.IRON * 1.5
		k.card(z + r)
		p.pipe(Vector3(x, SKY, z), Vector3(x, y - BEND, z), r, tint, 90.0, 0.3)
		p.elbow(Vector3(x + BEND, y - BEND, z), BEND, r, 90.0, tint)
		var from: float = x + BEND
		for c in ROCKS:
			if float(c[0]) > from:
				p.pipe(Vector3(from, y, z), Vector3(float(c[0]) + 1.0, y, z), r, tint, 90.0, 0.3)
			from = float(c[1])
		k.uncard()

# 대피 칸을 품은 바위의 [왼쪽, 오른쪽]. 고르게 파 낸 굴이 아니라 너비가 제각각이다. 맨 끝은 나가는 문이 달린 벽이다
const ROCKS: Array = [[1180.0, 1412.0], [1642.0, 1884.0], [2112.0, 2368.0], [2640.0, 2874.0], [3112.0, 3354.0], [3578.0, 3806.0], [3818.0, RIGHT]]

# ── 굴 ────────────────────────────────────────────────────

func _burrow() -> void:
	rock(Rect2(1180.0, LOW, 2638.0, GROUND - LOW), BACK, 1.0, 21, VENTS)
	for v in VENTS:
		e.louver(v, BACK, G.VENT, 17.0)
	var xs: Array = map["cover_niches"]
	for i in xs.size():
		_pier(float(ROCKS[i][0]), float(ROCKS[i][1]), float(xs[i]), 30 + i)
	_brow()
	# 덜 파 낸 자리. 바위가 앞으로 나와 있어 관이 그 속을 지난다
	for q in [[1884.0, 2112.0, -86.0, 41], [2874.0, 3112.0, -112.0, 42]]:
		rock(Rect2(float(q[0]), LOW, float(q[1]) - float(q[0]), GROUND - LOW), float(q[2]), 0.95, int(q[3]), [], BACK)
	e.door_lamp(Vector3(1970.0, 1096.0, -86.0), 15.0, 8.0, G.SHAFT)
	e.round_door(HATCH, BACK, GROUND)
	e.door_lamp(Vector3(HATCH.x, HATCH.y - HATCH.z - 28.0, BACK), 16.0, 13.0, G.HATCH)
	k.rect_light(Vector3(HATCH.x, 1052.0, BACK + 96.0), Vector3(18.0, 0.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(0.0, 0.86, -0.50), Exit.CORE, 16.0, 40.0, 78.0, G.HATCH)      # 벽등이 문에 드리우는 빛
	# 바위에 박은 받침판. 무너지지 않게 바위를 속까지 꿰어 조인 자리다
	for q in [[1436.0, 1196.0, BACK], [1604.0, 1068.0, BACK], [1918.0, 1210.0, -86.0], [2084.0, 1150.0, -86.0], [2402.0, 1210.0, BACK], [2612.0, 1196.0, BACK], [2912.0, 1118.0, -112.0], [3004.0, 1206.0, -112.0], [3080.0, 1086.0, -112.0]]:
		k.card(float(q[2]) + 3.0)
		k.block(Vector3(float(q[0]) - 6.0, float(q[1]) - 6.0, float(q[2]) - 6.0), Vector3(float(q[0]) + 6.0, float(q[1]) + 6.0, float(q[2]) + 1.0), Kit.M.PAINT, e.iron(1.6, {"r": 0.6}))
		e.disc(Vector3(float(q[0]), float(q[1]), float(q[2]) + 2.0), 2.6, 1.6, Kit.M.STEEL, {"tint": Exit.IRON * 2.0, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
		k.uncard()

# 파낸 굴의 벽. 울퉁불퉁한 바위를 층층이 어긋나게 이어 세우고 gaps 의 네모는 비운다. r 은 벽의 네모, z 는 앞면이고, from 을 적으면 그 깊이까지 덩어리로 채운다
func rock(r: Rect2, z: float, tone: float, seed_: int, gaps: Array = [], from: float = NAN) -> void:
	k.mass(Vector3(r.position.x, r.position.y, z - 40.0 if is_nan(from) else from), Vector3(r.end.x, r.end.y, z), {"sides": "", "hollow": true})
	var at: float = r.position.x
	for g in gaps:
		var h: Rect2 = (g as Rect2).grow(14.0)
		_heap(Rect2(at, r.position.y, h.position.x - at, r.size.y), z, tone, seed_, "", 0.8)
		_heap(Rect2(h.position.x, r.position.y, h.size.x, h.position.y - r.position.y), z, tone, seed_ + 1, "", 0.6)
		_heap(Rect2(h.position.x, h.end.y, h.size.x, r.end.y - h.end.y), z, tone, seed_ + 2, "", 0.6)
		at = h.end.x
	_heap(Rect2(at, r.position.y, r.end.x - at, r.size.y), z, tone, seed_ + 3, "", 0.8 if r.size.y < 500.0 else 1.35)
	for g in gaps:      # 구멍 둘레는 콘크리트로 발라 반듯하게 다듬었다
		var q: Rect2 = g
		for c in [[q.position.x - 16.0, q.position.y - 16.0, q.end.x + 16.0, q.position.y], [q.position.x - 16.0, q.end.y, q.end.x + 16.0, q.end.y + 16.0], [q.position.x - 16.0, q.position.y, q.position.x, q.end.y], [q.end.x, q.position.y, q.end.x + 16.0, q.end.y]]:
			k.block(Vector3(float(c[0]), float(c[1]), z - 40.0), Vector3(float(c[2]), float(c[3]), z), Kit.M.CONCRETE, e.stone(0.9 * tone, 60))
	k.close()

# 네모 하나를 파낸 바위로 덮는다. 둥글게 부푼 덩이들이 서로 파고들어 울퉁불퉁한 면이 되고, 뒤에는 판을 대어 덩이 사이로 비치지 않게 한다.
# free 에 적은 쪽("l", "r")은 판을 9px 물려, 그쪽 모서리가 덩이의 둥근 선을 따라 들쭉날쭉해진다. size 는 덩이의 크기다
func _heap(r: Rect2, z: float, tone: float, seed_: int, free: String = "", size: float = 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 7919 + 3
	var a: float = r.position.x + (9.0 if "l" in free else 0.0)
	var b: float = r.end.x - (9.0 if "r" in free else 0.0)
	k.block(Vector3(a, r.position.y, z - 40.0), Vector3(b, r.end.y, z - 11.0), Kit.M.CONCRETE, rough(0.8 * tone, seed_))
	k.block(Vector3(a, r.end.y - 4.0, z - 40.0), Vector3(b, r.end.y, z - 1.0), Kit.M.CONCRETE, rough(0.8 * tone, seed_))      # 바닥과 만나는 자리에 뜬 틈이 남지 않게 한다
	if r.size.x < 120.0:      # 좁은 기둥. 덩이를 같은 너비로 쌓으면 구슬을 꿴 것처럼 보이므로, 키가 크고 너비가 다른 덩이를 깊이 겹친다
		var y: float = r.position.y + 10.0
		while y < r.end.y:
			var half := Vector3(r.size.x * rng.randf_range(0.34, 0.56), rng.randf_range(46.0, 88.0), rng.randf_range(15.0, 22.0))
			var at := Vector3(r.position.x + r.size.x * rng.randf_range(0.30, 0.70), clampf(y, r.position.y + half.y * 0.6, r.end.y - half.y * 0.6), z - half.z - rng.randf_range(0.0, 5.0))
			k.put(Kit.S.BALL, at, half, Kit.M.CONCRETE, rough(tone * rng.randf_range(0.86, 1.12), rng.randi() % 90).merged({"rot": Vector3(0.0, 0.0, rng.randf_range(-13.0, 13.0))}))
			y += rng.randf_range(22.0, 58.0)
		return
	var rows: int = maxi(1, int(r.size.y / (62.0 * size)))
	for i in rows:
		var x: float = r.position.x + rng.randf_range(0.0, 30.0) * size
		while x < r.end.x:
			var half := Vector3(minf(rng.randf_range(56.0, 108.0) * size, r.size.x * 0.5), minf(rng.randf_range(42.0, 74.0) * size, r.size.y * 0.5), rng.randf_range(13.0, 21.0))
			var at := Vector3(clampf(x, r.position.x + half.x, r.end.x - half.x), clampf(r.position.y + r.size.y * (float(i) + rng.randf_range(0.2, 0.8)) / float(rows), r.position.y + half.y, r.end.y - half.y), z - half.z - rng.randf_range(0.0, 5.0))
			k.put(Kit.S.BALL, at, half, Kit.M.CONCRETE, rough(tone * rng.randf_range(0.86, 1.12), rng.randi() % 90).merged({"rot": Vector3(0.0, 0.0, rng.randf_range(-24.0, 24.0))}))
			x += rng.randf_range(46.0, 96.0) * size

# 천장에서 처져 내린 바위와, 우묵한 자리의 위쪽 귀퉁이를 메운 바위. 반듯한 네모로 파 낸 것처럼 보이지 않게 한다. 게임이 그리는 수색등의 레일(y 1017)보다 위에서 끝난다
func _brow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60721
	k.card(7.0)
	var x: float = 1196.0
	while x < 3800.0:
		var half := Vector3(rng.randf_range(42.0, 104.0), rng.randf_range(9.0, 17.0), 7.0)
		k.put(Kit.S.BALL, Vector3(x + half.x, LOW - 5.0, 0.0), half, Kit.M.CONCRETE, rough(0.55 * rng.randf_range(0.86, 1.1), rng.randi() % 90))
		x += half.x * rng.randf_range(1.0, 2.1)
	k.uncard()
	for i in ROCKS.size() - 1:
		var a: float = float(ROCKS[i][1])
		var b: float = float(ROCKS[i + 1][0])
		if b - a < 40.0:
			continue
		# 기둥의 앞면과 한 장으로 묶이면 기둥의 옆면이 이 바위를 덮는다. 그래서 앞면보다 조금 앞에 두고, 그림의 깊이도 바위의 허리에 맞춘다.
		# 덩이의 [기둥 쪽에서 나온 거리, 천장에서 내려온 거리, 너비, 키, 기운 각도]. 위의 것은 비스듬히 눕고 아래로 갈수록 기둥에 묻힌다
		k.card(FACE + 6.0)
		for q in [[a, 1.0], [b, -1.0]]:
			for r in [[15.0, 10.0, 42.0, 23.0, -24.0], [2.0, 38.0, 30.0, 40.0, 16.0], [-7.0, 82.0, 21.0, 50.0, 7.0]]:
				var w: float = float(r[2]) * rng.randf_range(0.84, 1.12)
				k.put(Kit.S.BALL, Vector3(float(q[0]) + (float(r[0]) + rng.randf_range(-3.0, 3.0)) * float(q[1]), LOW + float(r[1]) * rng.randf_range(0.88, 1.10), FACE + 2.0),
					Vector3(w, float(r[3]) * rng.randf_range(0.86, 1.12), 10.0), Kit.M.CONCRETE, rough(rng.randf_range(0.86, 1.1), rng.randi() % 90).merged({"rot": Vector3(0.0, 0.0, (float(r[4]) + rng.randf_range(-7.0, 7.0)) * float(q[1]))}))
		k.uncard()

func _pier(a: float, b: float, x: float, seed_: int) -> void:
	var h: float = GROUND - 149.0
	k.mass(Vector3(a, LOW, BACK), Vector3(b, GROUND, FACE), {"sides": "lr", "hollow": true, "tol": 12.0})
	var i: int = 0
	for q in [[Rect2(a, LOW, x - 92.0 - a, GROUND - LOW), "l"], [Rect2(x + 92.0, LOW, b - x - 92.0, GROUND - LOW), "r"], [Rect2(x - 92.0, LOW, 184.0, h - LOW), ""]]:
		var r: Rect2 = q[0]
		k.block(Vector3(r.position.x + (6.0 if str(q[1]) == "l" else 0.0), r.position.y, BACK), Vector3(r.end.x - (6.0 if str(q[1]) == "r" else 0.0), r.end.y, FACE - 11.0), Kit.M.CONCRETE, rough(0.8, seed_))
		_heap(r, FACE, 1.0, seed_ * 3 + i, str(q[1]), 0.62)
		i += 1
	k.close()

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.base = floors[-1]
	dev.group = G.NICHE
	var power: Array = [30.0, 24.0, 20.0, 17.0, 15.0, 18.0]
	var xs: Array = map["cover_niches"]
	for i in xs.size():
		dev.niche(float(xs[i]), GROUND, float(map.get("niche_half", 90.0)), {"power": float(power[i]), "wall": rough(1.2, 61).merged({"mat": Kit.M.CONCRETE}), "light": Color(0.80, 0.88, 1.0)})
	dev.group = G.DOOR
	placed = e.way_out(dev, map, ROOM, LOW, BACK, rough(0.95, 61), {"cover_niches": []})
	placed.append("niche")

func _lights() -> void:
	# 끊긴 복도의 불빛이 수직굴로 쏟아진다
	k.rect_light(Vector3(432.0, 330.0, -62.0), Vector3(0.0, 66.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(0.80, 0.52, -0.30), Exit.CORE, 26.0, 26.0, 70.0, G.HALL)
	e.fill(LEFT, 1180.0, 500.0, 0.26, {"group": G.FILL, "col": Exit.CORE, "z": 900.0})
	e.fill(1000.0, RIGHT, 980.0, 0.26, {"group": G.FILL, "col": Exit.CORE, "z": 900.0})
