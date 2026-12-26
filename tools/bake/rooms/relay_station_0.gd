extends RefCounted

# 통신 중계소의 첫 방(4막). 울타리로 둘러친 안테나 마당이다.
# 왼쪽 끝은 하늘을 가리는 큰 접시 하나이고, 오른쪽으로 갈수록 접시가 작아지고 많아지며, 오른쪽 끝은 송신기실의 외벽과 문이다.
# 접시마다 도파관 하나가 나와 마당을 가로질러 곧게 송신기실로 간다. 접시를 지날 때마다 한 줄씩 늘어 넷이 벽으로 들어간다.
# 발판은 안테나 기단 둘과 외함과 접속함과 도파관 다리다.
#
# 재질과 등에는 색을 두지 않고, 푸른 밤과 따뜻한 등의 차이는 look.json 이 만든다. 주광은 큰 접시의 급전부에 달린 작업등 하나이고, 이 등이 접시의 속면을 비추면 접시가 마당을 환히 되비춘다.
# 하늘은 저격수의 조준선과 드론이 지나는 자리라 비워 둔다. 항공 장애등은 두지 않는다. 화면의 붉은 신호와 겹치기 때문이다.
# 신호를 보내는 동안에는 접시마다 급전부의 등이 켜져 접시의 속면이 환해지고, 옅은 물결이 접시에서 떨어져 나간다(scripts/Interference.gd).
#     python tools/bake/bake.py shoot relay_station_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view relay_station_0 <그림.jpg> --cam "640,440;1300,440;1960,440;2560,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")
const Mast: GDScript = preload("res://tools/bake/parts/Mast.gd")

const ROOM: String = "relay_station_0"
const LEFT: float = -900.0          # 땅을 이어 놓는 양 끝
const RIGHT: float = 4300.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const REAR: float = -1500.0         # 마당의 뒤 끝. 울타리가 선다
const WALL: float = 2930.0          # 송신기실의 왼쪽 옆면
const FRONT: float = -16.0          # 송신기실의 앞면
const HALL: float = 214.0           # 그 지붕의 높이
const DOOR := Vector2(3046.0, 3114.0)
const RUN: float = -196.0           # 도파관이 마당을 가로지르는 깊이
const LEVELS: Array[float] = [566.0, 552.0, 538.0, 524.0]      # 도파관 넷의 가운데 높이. 접시를 지날 때마다 위에 하나씩 얹힌다

# 접시 [테의 가운데, 반지름, 겨누는 쪽, 작업등의 세기]. 모두 같은 하늘을 겨눈다
const BIG := Vector3(182.0, 250.0, -620.0)
const MID := Vector3(1350.0, 372.0, -930.0)
const WAY := Vector3(0.45, -0.55, 0.704)
const FEW: Array = [[2080.0, 432.0, -1000.0, 118.0, 0.0], [2390.0, 458.0, -1230.0, 104.0, 60.0], [2720.0, 440.0, -1020.0, 112.0, 84.0], [3060.0, 464.0, -1230.0, 96.0, 0.0]]

# 빛 묶음(비트)
enum G { KEY = 1, MID = 2, WALL = 4, SKY = 8, DOOR = 16, EARTH = 32, FEW = 64, GLOW = 128, AIR = 256 }      # AIR 는 신호를 보내는 동안에만 켜진다

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var m: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_relay_station", 0)
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1
var airs: Array = []                # 신호를 보내는 접시들 [가운데 x, y, z, 반지름, 겨누는 쪽 x, y, z]

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.EARTH ^ G.AIR, "fog_lights": 0,
		"again": {"x": [-400.0, 3600.0], "lights": G.AIR, "zones": ["dish"], "scale": 0.85},      # 접시만 한 벌 더 굽는다
		"fog": 0.00040, "fog_g": 0.42, "amb": Vector4(0.0058, 0.0060, 0.0064, 0.030),
		"fog_tint": Vector4(0.97, 0.985, 1.0, 0.0), "fog_room": Vector4(240.0, 1700.0, 0.30, 0.6),
	}

func zones() -> Dictionary:
	var out: Dictionary = {
		"land": {"scale": 1.2, "spp": 16, "fog": 0.0, "fog_lights": 0, "far": 60000.0, "together": 0.02, "clean": []},
		"mid": {"scale": 1.7, "spp": 72, "far": 9000.0, "together": 0.006},
		"dish": {"scale": 1.7, "spp": 72, "far": 9000.0, "together": 0.006, "lights": 0xFFFF ^ G.EARTH ^ G.GLOW ^ G.AIR},      # 접시가 마당으로 되비추는 빛은 접시 자신에게는 들지 않는다
		"on": {"scale": 1.7, "spp": 72, "far": 9000.0, "lights": 0xFFFF ^ G.EARTH ^ G.GLOW, "lit": true},      # 켜진 등의 유리
		"near": {"scale": 1.8, "spp": 64},
		"low": {"scale": 1.2, "spp": 64, "lights": G.EARTH, "fog_lights": 0},
	}.merged(Night.zones())
	out["far"]["far"] = 60000.0
	return out

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE], "moves": [],
		"bulbs": {"x": [1600.0], "from": -9000.0, "ramp": 1.0, "reach": 100000.0},      # 접시의 등은 모두 함께 켜진다
		"air": airs, "hides": [[WALL, HALL, -900.0, 4200.0, GROUND, FRONT]]}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	m = Mast.new(kit)
	s = Night.new(kit, GROUND)
	D = st.decks(map)
	_sky()
	_land()
	k.zone = "near"
	_ground()
	k.zone = "mid"
	st.fence(LEFT, 3900.0, GROUND, REAR + 8.0, {"coil": false, "side": -1.0, "tint": Mast.ZINC})
	k.zone = "dish"
	_dishes()
	k.zone = "near"
	_run()
	_decks()
	_sign()
	_hall()
	_below()
	_wear()
	_lights()

# ── 하늘과 울타리 너머 ───────────────────────────────────────

const HORIZON: float = 300.0

func _sky() -> void:
	s.sky({"top": Color(0.0060, 0.0062, 0.0066), "low": Color(0.0235, 0.0238, 0.0244), "glow": Color(0.0150, 0.0150, 0.0148), "reach": 120.0, "clouds": 0.85, "horizon": HORIZON, "seed": 31})
	s.city(-60.0, 1340.0, 322.0, 26.0, 70.0, 0.93, {"lit": 0.0, "seed": 53, "mist": 60.0, "big": 0.55, "gap": 0.30})

# 울타리 너머의 빈터와 시설의 외벽. 벽은 높이가 저마다 다른 토막으로 이어지고 창은 거의 꺼져 있다
func _land() -> void:
	k.zone = "land"
	k.kind = Night.GHOST
	k.solid(Vector3(-2600.0, GROUND + 2.0, -2700.0), Vector3(5600.0, GROUND + 40.0, REAR - 6.0), Kit.M.FAR, {"tint": Color(0.070, 0.070, 0.070), "b": Vector4(0.16, 1.0, 0.0, 0.0)}, {"sides": "t"})
	for e in [[-2600.0, -700.0, 300.0], [-700.0, 260.0, 342.0], [260.0, 640.0, 262.0], [640.0, 1700.0, 356.0], [1700.0, 2300.0, 290.0], [2300.0, 2620.0, 392.0], [2620.0, 3500.0, 322.0], [3500.0, 5600.0, 372.0]]:
		k.solid(Vector3(float(e[0]), float(e[2]), -3100.0), Vector3(float(e[1]), GROUND + 30.0, -2660.0 - (float(e[2]) - 262.0) * 0.4), Kit.M.FAR, {"tint": Color(0.085, 0.085, 0.085), "b": Vector4(0.42, 1.0, 0.0, 0.0)}, {"sides": ""})
	# 켜진 창 몇 개. 시설의 불빛에도 색이 없다
	k.card(-2640.0)
	for e in [[330.0, 372.0, 0.10], [386.0, 372.0, 0.05], [548.0, 444.0, 0.08], [1806.0, 372.0, 0.07], [2078.0, 440.0, 0.10], [2134.0, 440.0, 0.045], [2836.0, 412.0, 0.09], [3260.0, 470.0, 0.06], [-180.0, 432.0, 0.07], [1190.0, 470.0, 0.05]]:
		k.block(Vector3(float(e[0]) - 15.0, float(e[1]) - 13.0, -2644.0), Vector3(float(e[0]) + 15.0, float(e[1]) + 13.0, -2641.0), Kit.M.GLOW, {"tint": Mast.TUBE_, "b": Vector4(float(e[2]), 0.0, 0.0, 0.0)})
	k.uncard()
	k.kind = Kit.SOLID

# ── 마당 ────────────────────────────────────────────────────

func _dice(n: int) -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	d.seed = n * 7919 + 31
	return d

func _ground() -> void:
	floor_ = k.mass(Vector3(LEFT, GROUND, REAR), Vector3(RIGHT, GROUND + 10.0, EDGE), {"sides": "t", "look": "floor"})
	# 자갈을 깔면 요원의 바로 뒤가 자잘한 점으로 들끓는다. 넓은 판으로 나눠 부은 콘크리트 마당으로 두고, 이음의 줄은 성기게 둔다
	k.block(Vector3(LEFT, GROUND + 0.8, REAR), Vector3(RIGHT, GROUND + 9.0, -64.0), Kit.M.CONCRETE, m.conc(0.62, {"b": Vector4(334.0, 268.0, 1.0, 1.0), "r": 1.0, "seed": 61, "takes": true}))
	k.block(Vector3(LEFT, GROUND - 0.6, -64.0), Vector3(RIGHT, GROUND + 9.0, -54.4), Kit.M.CONCRETE, m.conc(0.50, {"b": Vector4(96.0, 0.1, 0.8, 0.6), "r": 1.0}))
	k.block(Vector3(LEFT, GROUND + 1.8, -57.0), Vector3(RIGHT, GROUND + 9.0, EDGE - 1.0), Kit.M.CONCRETE, m.conc(0.26, {"r": 0.0}))      # 길의 판 사이 이음매에 보이는 밑바닥. 없으면 이음매로 하늘이 비친다
	var d: RandomNumberGenerator = _dice(7)
	var x: float = LEFT
	while x < RIGHT - 1.0:      # 마당을 따라 깐 콘크리트 길. 판의 길이가 저마다 다르다
		var to: float = minf(x + d.randf_range(88.0, 132.0), RIGHT)
		k.block(Vector3(x + 0.6, GROUND + d.randf_range(0.0, 0.5), -54.0), Vector3(to - 0.6, GROUND + 9.0, EDGE), Kit.M.CONCRETE, m.conc(d.randf_range(0.60, 0.74), {"r": 1.1, "wear": 0.7, "b": Vector4(0.0, 0.0, 0.7, 0.6), "takes": true}))
		x = to
	st.lip(LEFT, RIGHT, GROUND - 0.15, 3.0, EDGE + 0.25, 0.14)
	k.close()

# ── 접시 ────────────────────────────────────────────────────

func _dishes() -> void:
	var a: Dictionary = m.dish(BIG, 280.0, WAY)
	m.pedestal(a, GROUND, {"lamp": 190.0, "group": G.FEW})
	m.feed(a, 330.0, {"group": G.KEY})
	_glow(a, 17.0)
	_send(a, 1.15)
	var b: Dictionary = m.dish(MID, 196.0, WAY + Vector3(0.02, 0.01, 0.0))
	m.pedestal(b, GROUND)
	m.feed(b, 170.0, {"group": G.MID})
	_glow(b, 17.0)
	_send(b, 0.95)
	for e in FEW:
		var c: Dictionary = m.dish(Vector3(float(e[0]), float(e[1]), float(e[2])), float(e[3]), WAY, {"rows": [[0.0, 0.2, 8], [0.2, 0.62, 16], [0.62, 1.0, 24]]})
		m.pedestal(c, GROUND, {"door": false})
		m.feed(c, float(e[4]), {"group": G.FEW})
		_send(c, 0.75)

func _send(d: Dictionary, gain: float) -> void:
	var at: Vector3 = d["at"]
	var n: Vector3 = d["n"]
	m.beacon(d, gain, G.AIR, "on")
	airs.append([at.x, at.y, at.z, d["r"], n.x, n.y, n.z])

# 등을 받은 접시가 마당으로 되비추는 빛. 접시의 앞에 놓은 넓고 무른 빛이라 발판의 그림자가 오른쪽으로 부드럽게 진다
func _glow(d: Dictionary, power: float) -> void:
	var r: float = float(d["r"]) * 0.62
	k.rect_light((d["at"] as Vector3) + (d["n"] as Vector3) * float(d["r"]) * 0.12, (d["u"] as Vector3) * r, (d["w"] as Vector3) * r, Vector3(0.62, 0.42, 0.66), Mast.WHITE, power, 40.0, 86.0, G.GLOW)

# ── 도파관 ──────────────────────────────────────────────────

func _run() -> void:
	var was: int = k._p.size()
	m.guide([Vector3(196.0, LEVELS[0], -716.0), Vector3(446.0, LEVELS[0], -716.0), Vector3(446.0, LEVELS[0], RUN), Vector3(WALL + 6.0, LEVELS[0], RUN)], 8.0, 4.6)
	m.guide([Vector3(1366.0, LEVELS[1], -1000.0), Vector3(1444.0, LEVELS[1], -1000.0), Vector3(1444.0, LEVELS[1], RUN), Vector3(WALL + 6.0, LEVELS[1], RUN)], 8.0, 4.6)
	m.guide([Vector3(2110.0, LEVELS[2], -1040.0), Vector3(2168.0, LEVELS[2], -1040.0), Vector3(2168.0, LEVELS[2], RUN), Vector3(WALL + 6.0, LEVELS[2], RUN)], 8.0, 4.6)
	m.guide([Vector3(2744.0, LEVELS[3], -1060.0), Vector3(2788.0, LEVELS[3], -1060.0), Vector3(2788.0, LEVELS[3], RUN), Vector3(WALL + 6.0, LEVELS[3], RUN)], 8.0, 4.6)
	st.settle(was)
	for x in [486.0, 640.0, 842.0, 1006.0, 1192.0, 1392.0, 1560.0, 1768.0, 1932.0, 2110.0, 2262.0, 2438.0, 2640.0, 2836.0]:
		var ys: Array = []
		for i in 4:
			if float(x) > [440.0, 1440.0, 2164.0, 2784.0][i]:
				ys.append(LEVELS[i] + 5.0)
		m.rack(float(x), GROUND, ys, RUN)

# ── 발판 ────────────────────────────────────────────────────

func _decks() -> void:
	# 큰 접시를 돌리는 구동반을 얹은 철제 기단
	var a: Vector3 = D[0]
	st.stand(a.x, a.y, a.z, GROUND, -82.0, 6.4, {"rail": 33.0})
	m.cabinet(a.x + 26.0, a.x + 108.0, a.z + 40.0, GROUND, -74.0, -22.0, {"doors": 2})
	m.cabinet(a.x + 128.0, a.x + 178.0, a.z + 74.0, GROUND, -70.0, -28.0, {"doors": 1})
	# 외함. 지붕이 발판이다
	var b: Vector3 = D[1]
	st._deck(b.x, b.y, b.z, -76.0, 6.4, {"solid": true})
	m.cabinet(b.x + 6.0, b.y - 6.0, b.z + 6.0, GROUND, -74.0, -12.0, {"doors": 3, "skip": [1]})
	# 도파관의 접속함을 얹은 콘크리트 단
	var c: Vector3 = D[2]
	m.plinth(c.x, c.y, c.z, GROUND, -72.0, {"tint": 0.66})
	k.card(-10.0)
	k.block(Vector3(c.x + 30.0, c.z + 24.0, -12.0), Vector3(c.x + 80.0, GROUND - 8.0, -9.6), Kit.M.PAINT, m.paint(Mast.BOLD, 0.5))
	k.block(Vector3(c.x + 32.0, c.z + 26.0, -12.0), Vector3(c.x + 78.0, GROUND - 10.0, -8.4), Kit.M.PAINT, m.paint(Mast.CASE * 0.9, 0.5, {"takes": true}))
	k.block(Vector3(c.x + 40.0, c.z + 32.0, -9.0), Vector3(c.x + 70.0, c.z + 44.0, -7.6), Kit.M.PAINT, m.paint(Mast.CASE * 0.5, 0.4, {"shape": Kit.S.SLATS, "a": Vector4(3.0, 0.6, 0.8, 0.0)}))
	k.block(Vector3(c.x + 71.0, c.z + 50.0, -9.0), Vector3(c.x + 73.4, c.z + 58.0, -6.6), Kit.M.PAINT, m.paint(Mast.BOLD, 0.5))
	k.uncard()
	# 접속함에서 나온 전선관이 도파관의 받침으로 간다
	var was: int = k._p.size()
	for i in 2:
		st.run([Vector3(c.y - 24.0 + 9.0 * float(i), GROUND - 1.0, -84.0), Vector3(c.y - 24.0 + 9.0 * float(i), GROUND - 14.0 - 6.0 * float(i), -84.0), Vector3(c.y - 24.0 + 9.0 * float(i), GROUND - 14.0 - 6.0 * float(i), RUN + 16.0)], 1.8, {"tint": Mast.ZINC * 0.8, "bend": 6.0})
	st.settle(was)
	# 접시가 아직 오르지 않은 안테나 기단
	var e: Vector3 = D[3]
	m.plinth(e.x, e.y, e.z, GROUND, -92.0, {"tint": 0.76, "joint": 96.0, "thick": 16.0})
	# 접시를 얹을 쇠판. 윗면 뒤쪽에 납작하게 박혀 있다. 볼트를 세우면 가시로 보이므로 세우지 않는다
	k.solid(Vector3(e.x + 42.0, e.z - 2.6, -84.0), Vector3(e.y - 42.0, e.z + 1.0, -38.0), Kit.M.PAINT, m.paint(Mast.ZINC * 0.7, 0.6), {"sides": "tlr"})
	k.card(-10.0)      # 전선이 드나들 구멍. 아직 비어 있어 덮개를 죄어 두었다
	k.block(Vector3(e.x + 118.0, e.z + 88.0, -12.0), Vector3(e.x + 176.0, e.z + 134.0, -9.4), Kit.M.PAINT, m.paint(Mast.BOLD * 0.8, 0.6))
	for q in [[122.0, 92.0], [172.0, 92.0], [122.0, 130.0], [172.0, 130.0], [147.0, 92.0], [147.0, 130.0]]:
		k.put(Kit.S.BALL, Vector3(e.x + float(q[0]), e.z + float(q[1]), -9.4), Vector3(1.7, 1.7, 1.2), Kit.M.PAINT, m.paint(Mast.ZINC, 0.4))
	k.uncard()
	_bridge(D[4])

# 도파관을 건너는 다리. 다리의 뒤쪽 기둥이 도파관 너머에 서 있어서 도파관 넷이 발판 밑을 지나간다
func _bridge(f: Vector3) -> void:
	const BACK: float = -238.0
	var was: int = k._p.size()
	st._deck(f.x, f.y, f.z, BACK, 6.4, {})
	for z in [BACK + 6.0, -5.0]:
		k.bar(Kit.S.CHANNEL, Vector3(f.x + 6.0, f.z + 7.0, float(z)), Vector3(f.y - 6.0, f.z + 7.0, float(z)), 3.4, 1.8, Kit.M.PAINT, m.paint(Mast.BOLD * 0.7, 0.4, {"a": Vector4(0.9, 0.0, 0.0, 0.0)}))
		for x in [f.x + 14.0, f.y - 14.0]:
			st.post(float(x), f.z + 8.0, GROUND - 1.0, float(z), 2.3, Mast.BOLD * 0.7)
			st.base(Vector3(float(x), GROUND, float(z)), 6.0, Mast.BOLD * 0.7)
	for x in [f.x + 14.0, f.y - 14.0]:
		st.rod(Vector3(float(x), f.z + 9.0, BACK + 6.0), Vector3(float(x), f.z + 9.0, -5.0), 1.8, Mast.BOLD * 0.7)
		var way: float = 1.0 if float(x) < (f.x + f.y) * 0.5 else -1.0
		st.rod(Vector3(float(x), f.z + 46.0, -5.0), Vector3(float(x) + 36.0 * way, f.z + 9.0, -5.0), 1.3, Mast.BOLD * 0.7)
		st.rod(Vector3(float(x), f.z + 46.0, BACK + 6.0), Vector3(float(x) + 36.0 * way, f.z + 9.0, BACK + 6.0), 1.3, Mast.BOLD * 0.7)
	p.railing(f.x + 1.0, f.y - 1.0, f.z, BACK + 3.0, 33.0, 58.0, Color(0.028, 0.028, 0.028), 1.2, true)
	st.settle(was)

# 접시와 송신기실 사이에 세운 표지판. 다리 둘이 땅에 박혀 있다
func _sign() -> void:
	const Z: float = -128.0
	k.card(Z)
	for x in [1186.0, 1270.0]:
		k.block(Vector3(float(x) - 2.0, 452.0, Z - 5.0), Vector3(float(x) + 2.0, GROUND, Z - 2.0), Kit.M.PAINT, m.paint(Mast.BOLD, 0.5))
	k.block(Vector3(1166.0, 446.0, Z - 2.0), Vector3(1290.0, 504.0, Z), Kit.M.PAINT, m.paint(Color(0.30, 0.30, 0.296), 0.4, {"takes": true}))
	k.letters("site", Vector3(1228.0, 467.0, Z), 23.0, Kit.F.WALL, Color(0.026, 0.026, 0.026), 0.9)
	k.letters("test", Vector3(1228.0, 490.0, Z), 14.0, Kit.F.WALL, Color(0.026, 0.026, 0.026), 0.85)
	k.uncard()

# ── 송신기실의 외벽과 문 ──────────────────────────────────────

func _hall() -> void:
	const TOP: float = HALL
	var skin: Dictionary = {"tint": Parts.CONC * 0.72, "b": Vector4(118.0, 104.0, 0.9, 0.6), "wear": 0.5, "r": 0.8, "seed": 71, "takes": true}
	k.mass(Vector3(WALL, TOP, -900.0), Vector3(4200.0, GROUND, FRONT), {"sides": "lt", "hollow": true})
	for e in [[WALL, TOP, DOOR.x, GROUND], [DOOR.y, TOP, 4200.0, GROUND], [DOOR.x, TOP, DOOR.y, 438.0]]:
		k.block(Vector3(float(e[0]), float(e[1]), FRONT - 20.0), Vector3(float(e[2]), float(e[3]), FRONT), Kit.M.CONCRETE, skin)
	k.block(Vector3(WALL, TOP, -900.0), Vector3(WALL + 20.0, GROUND, FRONT - 20.0), Kit.M.CONCRETE, skin)
	k.block(Vector3(WALL, TOP, -900.0), Vector3(4200.0, TOP + 8.0, FRONT), Kit.M.CONCRETE, m.conc(0.44, {"r": 1.0}))
	# 옆벽. 도파관 넷이 들어가는 자리의 쇠판과, 송신기의 열을 빼는 바람구멍
	k.block(Vector3(WALL - 2.4, 508.0, RUN - 27.0), Vector3(WALL + 1.0, 582.0, RUN + 27.0), Kit.M.PAINT, m.paint(Mast.BOLD, 0.5))
	for e in [[-470.0, 300.0], [-640.0, 300.0]]:
		k.block(Vector3(WALL - 1.6, float(e[1]), float(e[0]) - 58.0), Vector3(WALL + 1.0, float(e[1]) + 96.0, float(e[0]) + 58.0), Kit.M.PAINT, m.paint(Mast.BOLD * 0.35, 0.3))
		for i in 11:
			k.block(Vector3(WALL - 2.8, float(e[1]) + 5.0 + 8.4 * float(i), float(e[0]) - 55.0), Vector3(WALL, float(e[1]) + 8.0 + 8.4 * float(i), float(e[0]) + 55.0), Kit.M.PAINT, m.paint(Mast.BOLD, 0.4))
	k.close()
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, ROOM)

# ── 때와 자국 ────────────────────────────────────────────────

func _wear() -> void:
	const GRIME := Color(0.046, 0.046, 0.045)
	for e in [[2958.0, 11.0, 70.0], [3022.0, 7.0, 38.0], [3150.0, 15.0, 92.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), 220.0 + float(e[2]), FRONT), Vector2(float(e[1]), float(e[2])), Kit.F.WALL, GRIME, 0.75, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(WALL, 466.0, -470.0), Vector2(46.0, 66.0), Kit.F.SIDE, GRIME, 0.7, Vector4(5.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(WALL, 290.0, -240.0), Vector2(20.0, 74.0), Kit.F.SIDE, GRIME, 0.7, Vector4(5.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.DAMP, Vector3(3150.0, GROUND - 14.0, FRONT), Vector2(300.0, 40.0), Kit.F.WALL, GRIME, 0.32)
	# 콘크리트 단에서 흘러내린 물자국. 길이와 자리가 저마다 다르다
	for e in [[1612.0, 531.0, 6.0, 26.0], [1690.0, 531.0, 9.0, 34.0], [1834.0, 454.0, 10.0, 58.0], [1902.0, 454.0, 6.0, 30.0], [1978.0, 454.0, 12.0, 70.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + float(e[3]), -11.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, GRIME, 0.8, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(1862.0, 560.0, -11.0), Vector2(22.0, 60.0), Kit.F.WALL, Color.BLACK, 0.9, Vector4.ZERO, 70.0)
	# 길에 고인 물과 구두 자국
	for e in [[330.0, -26.0, 74.0, 15.0], [1420.0, -30.0, 58.0, 13.0], [2330.0, -24.0, 82.0, 14.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.022, 0.022, 0.022), 0.9)
	k.mark(Kit.K.SCUFF, Vector3(3080.0, GROUND, -14.0), Vector2(60.0, 16.0), Kit.F.TOP, Color(0.10, 0.10, 0.10), 0.5)

# ── 바닥 밑 ────────────────────────────────────────────────

func _below() -> void:
	k.zone = "low"
	var ru: RefCounted = Ruin.new(k)
	ru.earth(LEFT, RIGHT, GROUND - 21.0, EDGE, {"group": G.EARTH, "seed": 9, "power": 0.44, "fill": Color(0.060, 0.060, 0.059), "clay": Color(0.036, 0.036, 0.036)})
	k.zone = "near"

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	st.skylight(0.0, 3200.0, GROUND, 0.26, {"col": Color(0.96, 0.98, 1.0), "group": G.SKY})
	st.wall_lamp(Vector3(2990.0, 262.0, FRONT), 46.0, {"power": 900.0, "col": Mast.WHITE, "glass": Mast.TUBE_, "group": G.WALL, "yaw": 22.0, "feed": 26.0, "tint": Mast.BOLD})
