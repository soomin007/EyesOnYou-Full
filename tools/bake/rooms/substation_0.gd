extends RefCounted

# 변전소의 첫 방(2막). 바깥에서 온 송전선이 내려오는 인입 개폐소다.
# 왼쪽 끝은 울타리 문과 송전선이 걸린 철구이고, 가운데는 단로기와 차단기의 줄, 오른쪽 끝은 변압기 마당으로 들어가는 방화벽과 문이다.
# 전기가 가는 길이 곧 방의 차례다. 지평선의 송전탑에서 온 세 가닥이 철구에 걸려 요원의 머리 위로 내려오고, 가대마다 놓인 설비를 거쳐 벽을 뚫고 들어간다.
# 지날 때마다 애자와 도체가 굵어진다. 발판은 그 설비를 얹은 가대의 점검 발판이고, 요원이 걷는 바닥은 케이블 홈의 덮개다.
#
# 빛은 마당 뒤쪽 철구에 달린 투광등 하나다. 이쪽을 향해 있어서 설비가 검은 윤곽으로 서고 그림자가 자갈 위를 지나 요원 쪽으로 뻗는다.
# 등이 깊은 데 있으므로 방을 다 지나도록 화면에 남아 따라온다. 오른쪽 끝만 벽등이 따로 비춘다.
#     python tools/bake/bake.py shoot substation_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view substation_0 <그림.jpg> --cam "640,440;1080,440;1520,440;1960,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")
const PowerParts: GDScript = preload("res://tools/bake/parts/Power.gd")

const ROOM: String = "substation_0"
const LEFT: float = -900.0          # 땅을 이어 놓는 양 끝
const RIGHT: float = 3700.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const REAR: float = -1500.0         # 마당의 뒤 끝. 울타리가 선다
const GATE: float = 40.0            # 마당의 왼쪽 울타리
const NEAR: float = -430.0          # 앞 철구
const DEEP: float = -1010.0         # 뒤 철구. 송전선이 여기에 먼저 걸린다
const BEAM: float = 96.0            # 두 철구의 보의 윗선
const WALL: float = 2330.0          # 방화벽의 왼쪽 옆면
const FRONT: float = -16.0          # 방화벽의 앞면
const LAMP := Vector3(1240.0, 178.0, -978.0)      # 뒤 철구에 달린 투광등
const LAMP_TO := Vector3(1360.0, 600.0, -60.0)
const SIDE := Vector3(600.0, 262.0, -978.0)       # 가운데 다리에 달린 작은 등. 왼쪽 절반의 설비를 뒤에서 비춘다
const SIDE_TO := Vector3(210.0, 600.0, -170.0)
const LINE: Array[float] = [215.0, 360.0, 505.0]      # 인입선 세 가닥의 x
const SPUR: Array[float] = [740.0, 915.0, 1090.0]      # 둘째 회선
const ROAD := Vector2(1500.0, 1604.0)      # 점검 도로의 양옆
const HUT := Vector2(1470.0, 1800.0)       # 보호 계전기실의 양옆

const ORDER: Array = [[REAR - 10.0, 0.34], [-640.0, 0.30], [-340.0, 0.36]]      # 안개의 빛을 설비의 줄 사이에 나누어 넣는 몫

# 빛 묶음(비트)
enum G { KEY = 1, WALL = 2, SKY = 8, DOOR = 16, EARTH = 32, BACK = 64 }

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var w: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_substation", 0)
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.EARTH, "fog_lights": 0,
		"fog": 0.00040, "fog_g": 0.42, "amb": Vector4(0.0050, 0.0062, 0.0056, 0.030),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 1700.0, 0.30, 0.6),
	}

func zones() -> Dictionary:
	var out: Dictionary = {
		"land": {"scale": 1.2, "spp": 16, "fog": 0.0, "fog_lights": 0, "far": 60000.0, "together": 0.02, "clean": []},
		"mid": {"scale": 1.7, "spp": 72, "far": 9000.0, "together": 0.006},
		"near": {"scale": 1.8, "spp": 64},
		"low": {"scale": 1.2, "spp": 64, "lights": G.EARTH, "fog_lights": 0},
	}.merged(Night.zones())
	out["far"]["far"] = 60000.0
	return out

func beams() -> Array:
	return [
		# 등보다 아래와 위를 따로 굽는다. 아래는 등에서 요원의 발밑까지 비스듬히 내려오는 면에, 위는 등의 깊이에 놓는다. 둘은 등의 높이에서 14px 을 겹쳐 이어진다
		{"name": "flood", "from": LAMP, "to": LAMP_TO, "wide": 47.0, "fog_lights": G.KEY, "fog": 0.0011, "behind": -6000.0, "stop": REAR, "soft": [14.0, 40.0, 220.0], "order": ORDER},
		{"name": "halo", "from": LAMP - Vector3(0.0, 170.0, 0.0), "to": LAMP, "wide": 74.0, "fog_lights": G.KEY, "fog": 0.0011, "behind": -6000.0, "stop": REAR, "soft": [90.0, 14.0, 220.0], "floor": 250.0 + (LAMP.y - 250.0) * Kit.EYE_D / (Kit.EYE_D - LAMP.z), "order": [[REAR - 10.0, 1.0]]},
		{"name": "side", "from": SIDE, "to": SIDE_TO, "wide": 44.0, "fog_lights": G.BACK, "fog": 0.0011, "behind": -6000.0, "stop": REAR, "soft": [14.0, 40.0, 160.0], "order": ORDER},
		{"name": "side_halo", "from": SIDE - Vector3(0.0, 110.0, 0.0), "to": SIDE, "wide": 70.0, "fog_lights": G.BACK, "fog": 0.0011, "behind": -6000.0, "stop": REAR, "soft": [60.0, 14.0, 160.0], "floor": 250.0 + (SIDE.y - 250.0) * Kit.EYE_D / (Kit.EYE_D - SIDE.z), "order": [[REAR - 10.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	w = PowerParts.new(kit)
	s = Night.new(kit, GROUND)
	D = st.decks(map)
	_sky()
	_land()
	k.zone = "near"
	_ground()
	_fence()
	k.zone = "mid"
	_rear()
	_yard()
	k.zone = "near"
	_front()
	_circuit()
	_house()
	_below()
	_wear()
	_lights()

# ── 하늘과 먼 들판 ──────────────────────────────────────────

const HORIZON: float = 286.0

# 지평선으로 멀어지는 송전탑 [x, z, 키]. 노선이 꺾이므로 한 줄로 겹치지 않는다
const PYLONS: Array = [[-1000.0, -3000.0, 800.0], [1330.0, -8200.0, 800.0], [2900.0, -15000.0, 800.0], [2000.0, -23500.0, 800.0]]

func _sky() -> void:
	s.sky({"top": Color(0.0030, 0.0047, 0.0043), "low": Color(0.0190, 0.0252, 0.0222), "glow": Color(0.0240, 0.0232, 0.0178), "reach": 74.0, "clouds": 0.7, "horizon": HORIZON, "seed": 23})
	s.ridge(-60.0, 1340.0, 330.0, 104.0, 0.975, {"mist": 60.0, "seed": 9})
	s.city(-60.0, 1340.0, 306.0, 30.0, 58.0, 0.955, {"lit": 0.0, "seed": 41, "mist": 50.0, "big": 0.42, "gap": 0.45})
	var tips: Array = []
	for i in PYLONS.size():
		tips.append(_pylon(float(PYLONS[i][0]), float(PYLONS[i][1]), float(PYLONS[i][2]), [0.10, 0.34, 0.54, 0.68][i]))
	k.zone = "far"
	k.kind = Night.GHOST
	for i in tips.size() - 1:
		for j in 6:
			w.span(tips[i][j], tips[i + 1][j], 420.0, [3.4, 9.0, 16.0][i], [0.30, 0.55, 0.75][i])
	# 뒤 철구에 걸린 여섯 가닥이 첫 송전탑으로 간다
	for i in 3:
		w.span(Vector3(LINE[i], BEAM + 34.0, DEEP - 80.0), tips[0][i * 2], 120.0, 2.0, 0.12)
		w.span(Vector3(SPUR[i], BEAM + 34.0, DEEP - 80.0), tips[0][i * 2 + 1], 120.0, 2.0, 0.12)
	k.kind = Kit.SOLID

# 송전탑 하나. 땅에 제 크기로 선 것을 화면의 자리로 옮겨 짓는다. 전선을 거는 자리 여섯을 돌려준다(왼쪽과 오른쪽이 번갈아, 아래에서 위로)
func _pylon(x: float, z: float, h: float, haze: float) -> Array:
	var f: float = Kit.EYE_D / (Kit.EYE_D - z)
	var par: float = 1.0 - f
	s.pylon(640.0 + (x - 640.0) * f, 250.0 + (GROUND - 250.0) * f, h * f, par, {"haze": haze, "mist": 0.0, "tint": Color(0.062, 0.066, 0.064)})
	var out: Array = []
	for e in [[0.74, 0.15], [0.84, 0.12], [0.94, 0.09]]:
		for t in [-1.0, 1.0]:
			out.append(Vector3(x + h * float(e[1]) * float(t), GROUND - h * (float(e[0]) - 0.03), z))
	return out

# 울타리 너머의 들판. 멀수록 공기에 묻힌다
func _land() -> void:
	k.zone = "land"
	k.kind = Night.GHOST
	var at: float = REAR - 6.0
	for e in [[-2500.0, 0.02], [-4300.0, 0.06]]:
		var to: float = float(e[0])
		var wide: float = 900.0 - to * 0.62
		k.solid(Vector3(1300.0 - wide - 900.0, GROUND + 2.0, to), Vector3(1300.0 + wide + 900.0, GROUND + 40.0, at), Kit.M.FAR, {"tint": Color(0.034, 0.038, 0.030), "b": Vector4(float(e[1]), 1.0, 0.0, 0.0)}, {"sides": "t"})
		at = to
	k.kind = Kit.SOLID
	s.trees(-60.0, 1340.0, 340.0, 66.0, 0.765, {"seed": 61, "pines": 0.3, "haze": 0.05, "mist": 38.0})
	s.trees(-60.0, 1340.0, 308.0, 42.0, 0.86, {"seed": 19, "pines": 0.2, "haze": 0.26, "mist": 20.0})
	s.trees(-60.0, 1340.0, 288.0, 25.0, 0.93, {"seed": 37, "pines": 0.1, "haze": 0.52, "mist": 20.0})

# ── 마당 ────────────────────────────────────────────────────

func _dice(n: int) -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	d.seed = n * 7919 + 31
	return d

func _ground() -> void:
	floor_ = k.mass(Vector3(LEFT, GROUND, REAR), Vector3(RIGHT, GROUND + 10.0, EDGE), {"sides": "t", "look": "floor"})
	k.block(Vector3(LEFT, GROUND + 0.8, REAR), Vector3(RIGHT, GROUND + 9.0, -56.0), Kit.M.GRAVEL, {"tint": Color(0.076, 0.083, 0.078), "b": Vector4(0.96, 4.6, 0.30, 0.0), "seed": 61, "takes": true})
	k.block(Vector3(LEFT, GROUND - 0.6, -56.0), Vector3(RIGHT, GROUND + 9.0, -45.4), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(96.0, 0.1, 0.8, 0.6), "r": 1.0})
	k.block(Vector3(ROAD.x, GROUND - 0.2, -1156.0), Vector3(ROAD.y, GROUND + 9.0, -56.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.60, "b": Vector4(0.0, 0.0, 0.8, 0.5), "r": 1.0, "wear": 0.6})      # 점검 도로
	var d: RandomNumberGenerator = _dice(4)
	var x: float = LEFT
	while x < RIGHT - 1.0:      # 케이블 홈의 덮개. 두 사람이 드는 콘크리트판이다
		var to: float = minf(x + d.randf_range(29.0, 34.0), RIGHT)
		k.block(Vector3(x + 0.45, GROUND + d.randf_range(0.0, 0.6), -45.0), Vector3(to - 0.45, GROUND + 9.0, EDGE), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * d.randf_range(0.66, 0.92), "r": 1.1, "wear": 0.7, "b": Vector4(0.0, 0.0, 0.7, 0.6)})
		x = to
	st.lip(LEFT, RIGHT, GROUND - 0.15, 3.0, EDGE + 0.25, 0.14)
	k.close()

func _fence() -> void:
	# 마당의 왼쪽을 막은 철망. 앞에서 뒤로 뻗는다
	k.fold(Vector2(GATE, -62.0), Vector2(GATE, REAR), GROUND - 96.0, GROUND + 2.0)
	k.put(Kit.S.NET, Vector3(GATE, GROUND - 38.5, (REAR - 62.0) * 0.5), Vector3((-62.0 - REAR) * 0.5, 37.5, 2.2), Kit.M.GALV, {"rot": Vector3(0.0, 90.0, 0.0), "tint": Color(0.104, 0.114, 0.109), "a": Vector4(6.4, 0.5, 0.0, 0.0), "b": Vector4(0.30, 0.0, 0.0, 0.0)})
	var metal: Dictionary = {"tint": Color(0.112, 0.124, 0.118), "b": Vector4(0.35, 0.0, 0.0, 0.0)}
	k.bar(Kit.S.CYL, Vector3(GATE, GROUND - 77.0, -62.0), Vector3(GATE, GROUND - 77.0, REAR), 1.3, 1.3, Kit.M.GALV, metal)
	for z in [-190.0, -330.0, -520.0, -690.0, -905.0, -1080.0, -1300.0]:
		k.bar(Kit.S.CYL, Vector3(GATE, GROUND - 90.0, float(z)), Vector3(GATE, GROUND, float(z)), 1.8, 1.8, Kit.M.GALV, metal)
	for y in [82.0, 86.5, 91.0]:
		k.bar(Kit.S.CYL, Vector3(GATE, GROUND - float(y), -62.0), Vector3(GATE, GROUND - float(y), REAR), 0.6, 0.6, Kit.M.GALV, metal)
	k.unfold()
	var was: int = k._p.size()
	st.post(GATE, GROUND - 98.0, GROUND, -58.0, 3.6, PowerParts.MAST)
	st.base(Vector3(GATE, GROUND, -58.0), 7.0, PowerParts.MAST)
	st.settle(was)
	k.zone = "mid"
	st.fence(GATE, 3300.0, GROUND, REAR + 8.0, {"coil": false, "side": -1.0})
	k.zone = "near"

# ── 뒤 철구와 투광등 ────────────────────────────────────────

func _rear() -> void:
	w.gantry([120.0, 600.0, 1240.0], DEEP, BEAM, GROUND, {"bold": 1.3, "spikes": [[600.0, 62.0], [1240.0, 74.0]]})
	for x in LINE + SPUR:
		w.strain(Vector3(float(x), BEAM + 28.0, DEEP - 18.0), Vector3(float(x), BEAM + 40.0, DEEP - 120.0), 11, 5.6)
	p.flood(LAMP, LAMP_TO, Vector2(52.0, 34.0), 800.0, 40.0, 64.0, G.KEY, PowerParts.WHITE, PowerParts.MAST)
	k.card(LAMP.z)
	k.block(Vector3(LAMP.x - 34.0, LAMP.y - 26.0, LAMP.z - 16.0), Vector3(LAMP.x + 34.0, LAMP.y - 22.0, LAMP.z - 8.0), Kit.M.PAINT, {"tint": PowerParts.MAST})
	k.uncard()
	p.flood(SIDE, SIDE_TO, Vector2(38.0, 26.0), 340.0, 36.0, 60.0, G.BACK, PowerParts.WHITE, PowerParts.MAST)
	k.card(SIDE.z)
	k.block(Vector3(SIDE.x - 27.0, SIDE.y - 20.0, SIDE.z - 16.0), Vector3(SIDE.x + 27.0, SIDE.y - 17.0, SIDE.z - 8.0), Kit.M.PAINT, {"tint": PowerParts.MAST})
	k.uncard()

# ── 마당의 설비. 요원이 가지 않는 뒤쪽이다 ─────────────────────

const BUS: Array[float] = [-520.0, -600.0, -680.0]      # 관 모선 세 가닥의 깊이
const BUS_Y: float = 421.0

func _yard() -> void:
	# 두 회선. 뒤 철구에 매달린 줄에서 내려온 선이 받침 애자와 차단기를 지나 관 모선에 붙는다
	for i in 3:
		var x: float = LINE[i]
		var down: Vector3 = w.hang(Vector3(x, BEAM + 32.0, DEEP), 11, 5.6)
		w.perch(x, 522.0, GROUND, -880.0)
		var one: Vector3 = w.prop(x, 522.0, -880.0, 446.0, 8.0)
		w.perch(x, 524.0, GROUND, -745.0, 5.6)
		var two: Array = w.breaker(x, 524.0, -745.0, 0.82)
		w.perch(x, 526.0, GROUND, -640.0, 5.6)
		var three: Vector3 = w.prop(x, 526.0, -640.0, 418.0, 9.6)
		w.wire(down, one, 5.0, 1.6)
		w.wire(one, two[0], 5.0, 1.6)
		w.wire(two[1], three, 5.0, 1.6)
		w.wire(three, Vector3(x, BUS_Y, BUS[i]), 3.0, 1.6)
	for i in 3:
		var x: float = SPUR[i]
		var down: Vector3 = w.hang(Vector3(x, BEAM + 32.0, DEEP), 11, 5.6)
		w.perch(x, 520.0, GROUND, -905.0)
		var one: Vector3 = w.prop(x, 520.0, -905.0, 440.0, 8.0)
		w.perch(x, 524.0, GROUND, -770.0, 5.6)
		var two: Array = w.breaker(x, 524.0, -770.0, 0.86)
		w.perch(x, 526.0, GROUND, -640.0, 5.6)
		var three: Array = w.meter(x, 526.0, -640.0, 0.70)
		w.wire(down, one, 5.0, 1.6)
		w.wire(one, two[0], 5.0, 1.6)
		w.wire(two[1], three[1], 5.0, 1.6)
		w.wire(three[0], Vector3((three[0] as Vector3).x, BUS_Y, BUS[i]), 3.0, 1.6)
	# 두 회선이 모이는 관 모선. 오른쪽으로 가서 벽을 뚫고 변압기로 들어간다
	for i in 3:
		var z: float = BUS[i]
		for x in [288.0, 436.0, 676.0, 838.0, 1012.0, 1172.0, 1300.0, 1452.0, 1762.0, 1978.0]:
			w.perch(float(x), 520.0, GROUND, z, 5.0)
			w.prop(float(x), 520.0, z, BUS_Y + 3.0, 9.0)
		k.card(z)
		w.rod(Vector3(196.0, BUS_Y, z), Vector3(WALL - 90.0, BUS_Y, z), 3.6, PowerParts.ALU)
		k.uncard()
		w.through(WALL, BUS_Y, z, 82.0, 14.0)
	_hut()

# 보호 계전기실. 벽이 두꺼운 작은 집이고 밤새 불이 켜져 있다. 점검 도로가 문 앞까지 간다
func _hut() -> void:
	const Z: float = -1160.0
	const HIGH: float = 104.0
	var skin: Dictionary = {"tint": Parts.CONC * 0.52, "b": Vector4(0.0, 0.0, 0.8, 0.5), "wear": 0.4, "r": 0.8}
	k.solid(Vector3(HUT.x, GROUND - HIGH, Z - 190.0), Vector3(HUT.y, GROUND, Z), Kit.M.CONCRETE, skin, {"sides": "lr"})
	k.solid(Vector3(HUT.x - 12.0, GROUND - HIGH - 9.0, Z - 200.0), Vector3(HUT.y + 12.0, GROUND - HIGH, Z + 16.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "r": 1.0, "b": Vector4(0.0, 0.0, 0.9, 0.6)}, {"sides": "tlr"})
	k.card(Z + 2.0)
	p.plate(Vector3(1534.0, GROUND - 72.0, Z), Vector3(1570.0, GROUND, Z + 2.0), PowerParts.CASE * 0.8)
	for x in [1622.0, 1696.0]:
		k.block(Vector3(float(x) - 25.0, GROUND - 78.0, Z), Vector3(float(x) + 25.0, GROUND - 46.0, Z + 1.0), Kit.M.PAINT, {"tint": PowerParts.MAST})
		k.block(Vector3(float(x) - 22.0, GROUND - 75.0, Z + 0.6), Vector3(float(x) + 22.0, GROUND - 49.0, Z + 1.6), Kit.M.GLOW, {"tint": PowerParts.TUBE, "b": Vector4(0.34 if x < 1650.0 else 0.12, 0.0, 0.0, 0.0)})
		k.block(Vector3(float(x) - 1.0, GROUND - 75.0, Z + 1.4), Vector3(float(x) + 1.0, GROUND - 49.0, Z + 2.2), Kit.M.PAINT, {"tint": PowerParts.MAST})
	k.uncard()
	p.caged(Vector3(1552.0, GROUND - 86.0, Z), 5.0, 150.0, G.BACK, PowerParts.WHITE)

# ── 앞 철구 ────────────────────────────────────────────────

func _front() -> void:
	w.gantry([120.0, 600.0], NEAR, BEAM, GROUND, {"spikes": [[120.0, 78.0]]})
	# 철구 다리에 볼트로 죈 표지판
	k.card(NEAR + 24.0)
	k.block(Vector3(68.0, 470.0, NEAR + 22.0), Vector3(172.0, 526.0, NEAR + 24.0), Kit.M.PAINT, {"tint": Color(0.36, 0.38, 0.36), "wear": 0.4, "r": 0.4, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true})
	k.letters("volt", Vector3(120.0, 489.0, NEAR + 24.0), 21.0, Kit.F.WALL, Color(0.030, 0.032, 0.031), 0.9)
	k.letters("zone", Vector3(120.0, 512.0, NEAR + 24.0), 15.0, Kit.F.WALL, Color(0.030, 0.032, 0.031), 0.85)
	k.uncard()
	st.wall_lamp(Vector3(120.0, 440.0, NEAR + 23.0), 26.0, {"power": 90.0, "col": PowerParts.WHITE, "glass": PowerParts.TUBE, "group": G.WALL, "tint": PowerParts.MAST})
	for i in 3:
		var x: float = LINE[i]
		var hook: Vector3 = w.strain(Vector3(x, BEAM + 26.0, NEAR - 18.0), Vector3(x, BEAM + 40.0, NEAR - 120.0), 11)
		var far: Vector3 = w.strain(Vector3(x, BEAM + 26.0, DEEP + 18.0), Vector3(x, BEAM + 40.0, DEEP + 120.0), 11)
		w.wire(hook, far, 46.0, 1.5)
		var clamp_: Vector3 = w.hang(Vector3(x, BEAM + 32.0, NEAR), 11)
		w.wire(hook, clamp_, 22.0, 1.5)
		w.wire(clamp_, Vector3(D[0].x + 21.0, D[0].z - 93.0, PowerParts.PHASES[i]), 40.0 - 8.0 * float(i), 1.5)

# ── 요원을 따라가는 주회로 ───────────────────────────────────

func _circuit() -> void:
	var a: Vector3 = D[0]
	var b: Vector3 = D[1]
	var c: Vector3 = D[2]
	w.table(a.x, a.y, a.z, GROUND, PowerParts.PHASES, [a.x + 26.0, a.y - 24.0], 0)
	w.table(b.x, b.y, b.z, GROUND, PowerParts.PHASES, [b.x + 22.0, b.y - 28.0], 1)
	w.table(c.x, c.y, c.z, GROUND, PowerParts.PHASES, [c.x + 30.0, c.y - 34.0], 2)
	w.control(684.0, 718.0, GROUND, -186.0, 42.0, a.z + 10.0)
	w.control(1318.0, 1372.0, GROUND, -186.0, 54.0, b.z + 10.0)
	w.control(1958.0, 2036.0, GROUND, -186.0, 62.0, c.z + 10.0)
	# 조작함에서 나온 전선이 자갈 위를 지나 바닥에 깔린 전선과 이어진다. 살아 있는 전선이라는 말이 이것을 가리킨다
	for e in [[[704.0, -178.0], [760.0, -122.0], [862.0, -96.0], [930.0, -28.0]], [[1330.0, -178.0], [1268.0, -104.0], [1206.0, -92.0], [1168.0, -28.0]],
		[[1356.0, -178.0], [1440.0, -118.0], [1560.0, -104.0], [1632.0, -28.0]], [[1974.0, -178.0], [1936.0, -112.0], [1906.0, -70.0], [1868.0, -28.0]], [[2020.0, -178.0], [2110.0, -132.0], [2220.0, -150.0], [2322.0, -118.0]]]:
		var pts: Array = []
		for q in e:
			pts.append(Vector3(float(q[0]), GROUND, float(q[1])))
		w.lay(pts, 3.2, floor_)
	for z in PowerParts.PHASES:
		var one: Array = w.disconnector(a.x + 36.0, a.y - 36.0, a.z - 5.0, z, 74.0, 9.0)
		var two: Array = w.breaker((b.x + b.y) * 0.5 + 4.0, b.z - 5.0, z, 1.0)
		var three: Array = w.meter(c.x + 62.0, c.z - 5.0, z, 1.0)
		var stay: Vector3 = w.prop(c.x + 158.0, c.z - 5.0, z, c.z - 123.0, 13.0)
		var in_: Vector3 = w.through(WALL, c.z - 123.0, z, 118.0, 19.0)
		w.wire(one[1], two[0], 30.0, 1.9)
		w.wire(two[1], three[0], 34.0, 2.0, 9.0)
		k.card(z)
		w.rod(three[1], in_, 4.6, PowerParts.ALU)
		k.uncard()

# ── 방화벽과 변압기 마당으로 나가는 문 ────────────────────────

func _house() -> void:
	const TOP: float = 232.0
	var skin: Dictionary = {"tint": Parts.CONC * 0.80, "b": Vector4(118.0, 104.0, 0.9, 0.6), "wear": 0.5, "r": 0.8, "seed": 71, "takes": true}
	k.mass(Vector3(WALL, TOP, -760.0), Vector3(3500.0, GROUND, FRONT), {"sides": "lt", "hollow": true})
	for e in [[WALL, TOP, 2446.0, GROUND], [2514.0, TOP, 3500.0, GROUND], [2446.0, TOP, 2514.0, 438.0]]:
		k.block(Vector3(float(e[0]), float(e[1]), FRONT - 20.0), Vector3(float(e[2]), float(e[3]), FRONT), Kit.M.CONCRETE, skin)
	k.block(Vector3(WALL, TOP, -760.0), Vector3(WALL + 20.0, GROUND, FRONT - 20.0), Kit.M.CONCRETE, skin)
	k.block(Vector3(WALL, TOP, -760.0), Vector3(3500.0, TOP + 8.0, FRONT), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.5, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.6, "r": 1.0})
	k.close()
	k.letters("yard", Vector3(2490.0, 312.0, FRONT), 30.0, Kit.F.WALL, Color(0.40, 0.42, 0.40), 0.80)
	k.letters("live", Vector3(2490.0, 348.0, FRONT), 19.0, Kit.F.WALL, Color(0.40, 0.42, 0.40), 0.75)
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, ROOM)

# ── 때와 자국 ────────────────────────────────────────────────

func _wear() -> void:
	const GRIME := Color(0.046, 0.048, 0.044)
	# 벽. 지붕에서 넘친 물과 부싱의 테에서 흐른 녹물이다. 길이와 자리가 저마다 다르다
	for e in [[2362.0, 11.0, 62.0], [2411.0, 7.0, 34.0], [2560.0, 16.0, 96.0], [2720.0, 9.0, 54.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), 238.0 + float(e[2]), FRONT), Vector2(float(e[1]), float(e[2])), Kit.F.WALL, GRIME, 0.75, Vector4(4.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(2372.0, 470.0, FRONT), Vector2(26.0, 74.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 78.0)
	k.mark(Kit.K.DAMP, Vector3(2620.0, GROUND - 14.0, FRONT), Vector2(420.0, 44.0), Kit.F.WALL, GRIME, 0.32)
	for z in PowerParts.PHASES:
		k.mark(Kit.K.RUN, Vector3(WALL, D[2].z - 123.0 + 78.0, float(z)), Vector2(13.0, 58.0), Kit.F.SIDE, Color(0.058, 0.044, 0.034), 0.62, Vector4(3.6, 0.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(WALL, 300.0, -440.0), Vector2(26.0, 68.0), Kit.F.SIDE, GRIME, 0.7, Vector4(5.0, 0.0, 0.0, 0.0))
	# 점검 도로. 바퀴 자국과 기름, 홈 덮개에 고인 물
	for x in [1524.0, 1578.0]:
		k.mark(Kit.K.TYRE, Vector3(float(x), GROUND, -560.0), Vector2(9.0, 500.0), Kit.F.TOP, Color(0.030, 0.031, 0.030), 0.55)
	k.mark(Kit.K.OIL, Vector3(1546.0, GROUND, -250.0), Vector2(26.0, 34.0), Kit.F.TOP, Color(0.018, 0.018, 0.019), 0.8)
	k.mark(Kit.K.CRACK, Vector3(1560.0, GROUND, -420.0), Vector2(46.0, 60.0), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, 24.0)
	for e in [[1008.0, -24.0, 64.0, 12.0], [2214.0, -20.0, 48.0, 10.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.020, 0.022, 0.021), 0.9)
	k.mark(Kit.K.SCUFF, Vector3(2480.0, GROUND, -14.0), Vector2(60.0, 16.0), Kit.F.TOP, Color(0.10, 0.105, 0.10), 0.5)

# ── 바닥 밑 ────────────────────────────────────────────────

func _below() -> void:
	k.zone = "low"
	var low: float = w.trough(LEFT, RIGHT, GROUND, EDGE)
	var ru: RefCounted = Ruin.new(k)
	ru.earth(LEFT, RIGHT, low - 31.0, EDGE, {"group": G.EARTH, "seed": 5, "power": 0.44, "fill": Color(0.058, 0.058, 0.050), "clay": Color(0.034, 0.037, 0.034)})
	k.zone = "near"

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	st.skylight(0.0, 2700.0, GROUND, 0.10, {"col": Color(0.80, 1.0, 0.90), "group": G.SKY})
	st.wall_lamp(Vector3(2392.0, 268.0, FRONT), 46.0, {"power": 900.0, "col": PowerParts.WHITE, "glass": PowerParts.TUBE, "group": G.WALL, "yaw": 22.0, "feed": 26.0, "tint": PowerParts.MAST})
