extends RefCounted

# 철거지의 둘째 방. 헐린 집에서 나온 콘크리트를 부수어 다시 자갈로 만드는 마당이다.
# 왼쪽에서 굴착기가 덩이를 떠 파쇄기에 넣고, 부순 것은 벨트를 타고 가운데의 선별탑으로 올라간다.
# 덜 부서진 것은 머리 위의 벨트로 파쇄기에 되돌아가고, 고른 자갈은 오른쪽의 긴 벨트로 나가 산처럼 쌓인다.
# 돌이 떨어지는 두 구간은 이 두 벨트의 밑이고, 지붕은 선별탑 밑에만 있어 그 밑이 쉬는 자리다.
# 빛은 지붕 밑의 작업등이 맨 앞이고, 두 벨트의 받침에 하나씩 달린 투광등이 가운데에서 바깥쪽을 비춘다.
#     python tools/bake/bake.py shoot demolition_zone_1 --res 0.5 --spp 0.25
#     python tools/bake/bake.py view demolition_zone_1 <그림.jpg> --cam "640,440;1360,440;2160,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")

const NAME: String = "demolition_zone_1"
const WIDE: float = 2800.0
const GROUND: float = 600.0      # 바닥의 윗면
const EDGE: float = 9.0          # 바닥 앞 끝이 게임 면보다 나온 길이
const STAND: float = -60.0       # 발판의 뒤 끝
const REAR: float = -760.0       # 마당의 뒤 끝
const ROOF: float = 300.0        # 지붕을 인 트러스의 아래 끝
const LINE: float = -190.0       # 파쇄기와 탑으로 오르는 벨트가 선 줄
const RETURN: float = -92.0      # 파쇄기로 되돌아가는 벨트의 줄
const STACK: float = -160.0      # 자갈을 쌓는 벨트의 줄
const RISE_TO := Vector3(1436.0, 128.0, LINE)       # 탑으로 오르는 벨트의 끝
const BACK_FROM := Vector3(1230.0, 214.0, RETURN)   # 되돌아가는 벨트의 처음과 끝
const BACK_TO := Vector3(318.0, 104.0, RETURN)
const OUT_FROM := Vector3(1474.0, 238.0, STACK)     # 자갈을 쌓는 벨트의 처음과 끝
const OUT_TO := Vector3(2370.0, 78.0, STACK)
const PEAK: float = 2385.0       # 자갈 산의 꼭대기
const NEXT: float = -236.0       # 오른쪽 마당에서 같은 산에 붓는 벨트의 줄
const LAMP := Vector3(1352.0, 344.0, -116.0)        # 지붕 밑의 작업등
const WEST := Vector3(452.0, 300.0, -66.0)          # 되돌이 벨트의 받침에 달린 투광등
const WEST_TO := Vector3(222.0, 520.0, -170.0)
const EAST := Vector3(2026.0, 292.0, -152.0)        # 쌓는 벨트의 받침에 달린 투광등
const EAST_TO := Vector3(2376.0, 500.0, -204.0)

enum G { WORK = 1, WEST = 2, EAST = 4, SKY = 8, DOOR = 16, STREET = 32, FILL = 64, EARTH = 128 }      # 등의 무리

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var ru: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_demolition_zone", 1)
var decks: Array[Vector3] = []
var placed: Array[String] = []
var floor_: int = -1             # 바닥의 덩어리 번호

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.STREET,
		"fog": 0.00036, "fog_g": 0.42, "amb": Vector4(0.0040, 0.0070, 0.0125, 0.020),
		"fog_tint": Vector4(0.86, 0.93, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.4, 0.6),
	}

func zones() -> Dictionary:
	return {
		"back": {"scale": 1.4, "spp": 96, "far": 26000.0, "lights": 0x7F},      # 마당 뒤쪽의 잔해와 골재 칸과 사무실
		"near": {"scale": 1.46, "spp": 64, "lights": 0x7F},
		"earth": {"scale": 0.8, "spp": 64, "lights": G.EARTH},      # 땅의 잘린 앞면
		"low": {"scale": 0.8, "spp": 64, "lights": 0x7F},      # 포장 밑의 흙. 땅의 잘린 앞면이 거의 다 가린다
	}.merged(Night.zones())

func beams() -> Array:
	return [
		{"name": "hood", "from": LAMP, "to": Vector3(LAMP.x, GROUND, LAMP.z), "wide": 62.0, "fog_lights": G.WORK, "behind": LAMP.z, "eye": LAMP.x, "order": [[LAMP.z, 1.0]]},
		{"name": "west", "from": WEST, "to": WEST_TO, "wide": 34.0, "fog_lights": G.WEST, "behind": -84.0, "order": [[-84.0, 1.0]]},
		{"name": "east", "from": EAST, "to": EAST_TO, "wide": 32.0, "fog_lights": G.EAST, "behind": -140.0, "eye": 2140.0, "order": [[-140.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	ru = Ruin.new(kit)
	s = Night.new(kit, GROUND)
	decks = st.decks(map)
	_sky()
	k.zone = "near"
	_ground()
	k.zone = "back"
	_yard()
	k.zone = "near"
	_entry()
	_plant()
	_belts()
	_tower()
	_pile()
	_hut()
	_walks()
	_marks()
	_lights()
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, NAME)
	dev.stains(map, -240.0)

# 콘크리트의 재질값. w 와 h 는 거푸집 자국의 간격이다
func _conc(gain: float, w: float, h: float, wear: float, seed_: int) -> Dictionary:
	return {"tint": Parts.CONC * gain, "b": Vector4(w, h, 0.9, 0.7), "wear": wear, "r": 1.4, "takes": true, "seed": seed_}

# ── 하늘과 먼 풍경 ───────────────────────────────────────────

func _sky() -> void:
	s.sky({"clouds": 0.85, "low": Color(0.0114, 0.0168, 0.0232), "glow": Color(0.0212, 0.0106, 0.0038), "reach": 112.0})      # 잔해 너머로 도시의 불빛이 더 가깝다
	s.city(-40.0, 1500.0, 500.0, 50.0, 170.0, 0.92, {"seed": 13, "lit": 0.10, "big": 0.7})
	s.city(-40.0, 1700.0, 560.0, 60.0, 130.0, 0.83, {"seed": 37, "lit": 0.06, "big": 1.6, "gap": 0.42})
	s.pylon(560.0, 620.0, 430.0, 0.70, {"to": [1450.0, -200.0]})
	s.pylon(1450.0, 620.0, 430.0, 0.70, {"to": [2300.0]})

# ── 땅 ───────────────────────────────────────────────────────

func _ground() -> void:
	floor_ = st.road(-210.0, WIDE + 500.0, GROUND, REAR, EDGE, {"mat": Kit.M.GRAVEL, "tint": Color(0.116, 0.108, 0.096), "b": Vector4(0.6, 4.2, 0.2, 0.0), "curb": false, "deep": 40.0, "seed": 47})
	k.zone = "earth"
	# 지붕의 기둥 밑에는 기초가 있고, 그 사이로 헐린 건물의 기초와 옛 하수도가 묻혀 있다
	ru.earth(-210.0, WIDE + 500.0, GROUND, EDGE, {"group": G.EARTH, "seed": 8,
		"footings": [[1236.0, 646.0, 40.0, 15.0], [1484.0, 646.0, 40.0, 15.0], [548.0, 690.0, 76.0, 17.0], [2470.0, 678.0, 66.0, 20.0]],
		"drains": [[884.0, 712.0, 25.0, false], [1968.0, 706.0, 36.0, true]]})

# ── 마당의 뒤쪽 ──────────────────────────────────────────────

func _yard() -> void:
	# 마당을 두른 블록 담. 두 군데가 무너졌다
	for e in [[-210.0, 470.0], [520.0, 1210.0], [1560.0, 2380.0], [2420.0, 3300.0]]:
		ru.block_wall(float(e[0]), float(e[1]), GROUND - 58.0, GROUND, REAR + 6.0, REAR + 25.0, {"sides": "l", "tint": Parts.CONC_DARK * 0.7, "gone": [3, 4, 9]})
	# 아직 부수지 않은 잔해. 사방에 산처럼 쌓여 있다
	for e in [[210.0, -620.0, 320.0, 150.0, 0.5], [820.0, -640.0, 270.0, 128.0, 0.3], [1160.0, -560.0, 170.0, 82.0, 0.7], [1880.0, -650.0, 250.0, 118.0, 0.3], [2700.0, -640.0, 330.0, 156.0, 0.5]]:
		ru.heaped(floor_, float(e[0]), GROUND, float(e[1]), float(e[2]), float(e[3]), {"deep": 80.0, "brick": e[4], "bars": 9, "planks": 3, "seed": int(e[0])})
	# 골라 놓은 모래를 담은 칸
	const X0: float = 1590.0
	const X1: float = 1838.0
	ru.block_wall(X0, X1, GROUND - 97.0, GROUND, -470.0, -451.0, {"sides": "", "gone": [2]})
	ru.block_wall(X0, X0 + 19.0, GROUND - 78.0, GROUND, -451.0, -330.0, {"sides": "rt"})
	ru.block_wall(X1 - 19.0, X1, GROUND - 78.0, GROUND, -451.0, -330.0, {"sides": "lt"})
	k.card(-352.0)
	k.put(Kit.S.HEAP, Vector3(1722.0, GROUND - 35.0, -396.0), Vector3(98.0, 36.0, 50.0), Kit.M.GRAVEL, {"tint": Color(0.138, 0.120, 0.090), "a": Vector4(0.05, 0.1, 5.0, 12.0), "b": Vector4(0.45, 2.4, 0.1, 0.0), "takes": false})
	k.uncard()
	_office(1262.0, 1444.0, -400.0, -336.0)

# 컨테이너를 고쳐 쓰는 현장 사무실. 지붕 밑의 등을 받는다
func _office(x0: float, x1: float, z0: float, z1: float) -> void:
	const TIN: Color = Color(0.128, 0.156, 0.150)
	k.block(Vector3(x0 + 12.0, GROUND - 7.0, z1 - 12.0), Vector3(x0 + 34.0, GROUND, z1 - 2.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.7, "wear": 0.8})      # 괴어 놓은 블록
	k.block(Vector3(x1 - 34.0, GROUND - 7.0, z1 - 12.0), Vector3(x1 - 12.0, GROUND, z1 - 2.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.7, "wear": 0.8})
	p.container(x0, x1, GROUND - 7.0, 82.0, z0, z1, TIN, 0.6)
	st.window(x0 + 52.0, GROUND - 56.0, z1 + 1.0, 44.0, 26.0, {"bars": true, "style": 3})
	var dx: float = x0 + 124.0      # 문. 문틀과 문짝과 손잡이
	p.plate(Vector3(dx - 16.0, GROUND - 72.0, z1 + 0.6), Vector3(dx + 16.0, GROUND - 7.0, z1 + 2.4), TIN * 0.55, 0.6)
	p.plate(Vector3(dx - 13.4, GROUND - 69.0, z1 + 1.0), Vector3(dx + 13.4, GROUND - 9.0, z1 + 3.4), TIN * 0.92, 0.55)
	p.plate(Vector3(dx - 7.0, GROUND - 62.0, z1 + 3.0), Vector3(dx + 7.0, GROUND - 48.0, z1 + 4.0), TIN * 0.4, 0.5)
	k.put(Kit.S.CYL, Vector3(dx + 10.0, GROUND - 38.0, z1 + 5.0), Vector3(1.0, 4.0, 1.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.6})
	k.card(z1 + 14.0)      # 문 앞의 발판과 전선
	k.block(Vector3(x0 + 104.0, GROUND - 7.0, z1 + 4.0), Vector3(x0 + 144.0, GROUND, z1 + 26.0), Kit.M.BOARD, {"tint": st.WOOD * 0.7, "b": Vector4(1.0, 0.0, 0.4, 0.2)})
	k.uncard()
	p.rope(Vector3(x1 - 6.0, GROUND - 88.0, z1 - 10.0), Vector3(1480.0, ROOF + 6.0, -234.0), 0.9, Parts.BLACK)      # 지붕의 트러스에서 끌어온 전선

# ── 왼쪽 끝. 앞 방의 계단실 ──────────────────────────────────

func _entry() -> void:
	const FACE: float = -20.0
	k.mass(Vector3(-210.0, -120.0, -240.0), Vector3(FACE, GROUND, -16.0), {"sides": "r"})
	k.block(Vector3(-210.0, -120.0, -240.0), Vector3(FACE, GROUND, -16.0), Kit.M.CONCRETE, _conc(0.80, 122.0, 96.0, 0.8, 71))
	k.close()
	for i in [1, 2, 3, 4, 5]:      # 떨어져 나간 바닥판의 그루터기
		var y: float = GROUND - 96.0 * float(i) - 24.0
		var long_: float = [0.0, 30.0, 62.0, 24.0, 48.0, 34.0][i]
		k.card(-70.0)
		k.put(Kit.S.RAGGED, Vector3(FACE + long_ * 0.5 - 2.0, y, -120.0), Vector3(long_ * 0.5 + 2.0, 7.0, 50.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.85, "a": Vector4(20.0, 10.0, 0.0, 0.0), "r": 0.6, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6)})
		ru.rebars(Vector3(FACE + long_ - 12.0, y, -80.0), Vector3(FACE + long_ - 12.0, y, -160.0), Vector3(1.0, 0.3, 0.1), 34.0, 6, 1.0, 0.9)
		k.uncard()

# ── 왼쪽. 파쇄기와 굴착기 ────────────────────────────────────

func _plant() -> void:
	# 굴착기가 올라선 잔해의 턱
	k.card(-76.0)
	k.put(Kit.S.HEAP, Vector3(94.0, GROUND - 40.0, -160.0), Vector3(142.0, 41.0, 88.0), Kit.M.GRAVEL, {"tint": ru.DUST * 0.38, "a": Vector4(0.46, 0.50, 16.0, 12.0), "b": Vector4(0.7, 4.6, 0.0, 0.0), "takes": false})
	var d: RandomNumberGenerator = st.dice(Vector3(84.0, 600.0, 3.0))
	for i in 34:      # 비탈에 박힌 덩이
		var u: float = lerpf(-0.9, 0.98, (float(i) + d.randf()) / 34.0)
		var up: float = d.randf_range(0.0, 0.86) * 78.0 * clampf((1.0 - absf(u)) / 0.54, 0.0, 1.0)
		ru.chunk(Vector3(94.0 + 142.0 * u, GROUND - up, -92.0 - up * 0.5), Vector3(d.randf_range(6.0, 23.0), d.randf_range(5.0, 14.0), d.randf_range(7.0, 12.0)), {"bars": 2 if i % 3 == 0 else 0})
	_toe(-18.0, 238.0, -70.0, 17, 9.0, 0.42)
	k.uncard()
	k.reopen(floor_)
	for i in 34:      # 턱의 앞에 굴러 나온 조각
		var r: float = d.randf_range(1.6, 4.6)
		k.put(Kit.S.ROCK, Vector3(d.randf_range(-14.0, 262.0), GROUND + r * 0.5, d.randf_range(-82.0, -46.0)), Vector3(r * d.randf_range(1.0, 1.7), r, r * d.randf_range(0.9, 1.4)), Kit.M.CONCRETE, {"rot": Vector3(d.randf_range(-20.0, 20.0), d.randf_range(0.0, 180.0), 0.0), "tint": Parts.CONC_DARK * d.randf_range(0.5, 0.9), "a": Vector4(r * 0.5, 3.0, 0.0, 0.0), "r": 0.4})
	k.close()
	ru.digger(86.0, GROUND - 78.0, -160.0, 1.0, [Vector3(126.0, 300.0, -174.0), Vector3(200.0, 236.0, -174.0), Vector3(236.0, 366.0, -174.0)], {"tool": "bucket"})
	ru.crusher(400.0, GROUND, LINE, 1.0, {"pile": 0.0})
	# 파쇄기의 앞에 흘린 돌
	ru.heaped(floor_, 706.0, GROUND, -150.0, 54.0, 26.0, {"deep": 30.0, "brick": 0.2, "bars": 2, "planks": 0})

# ── 벨트 ─────────────────────────────────────────────────────

func _belts() -> void:
	ru.conveyor(Vector3(652.0, 528.0, LINE), RISE_TO, {"legs": [690.0, 980.0]})
	ru.conveyor(BACK_FROM, BACK_TO, {"legs": [486.0, 838.0]})
	# 벨트 끝에서 호퍼까지 이어진 낙하관. 깔때기를 사슬로 이어 붙인 것이다
	var top := Vector3(300.0, 122.0, RETURN - 2.0)
	var end := Vector3(298.0, 470.0, LINE + 16.0)
	const MANY: int = 12
	k.card(-120.0)
	k.put(Kit.S.TAPER, top + Vector3(4.0, -6.0, 0.0), Vector3(21.0, 14.0, 19.0), Kit.M.PAINT, {"tint": ru.MACHINE * 0.8, "wear": 0.7, "a": Vector4(1.0, 0.66, 2.0, 0.7), "b": Vector4(0.9, 0.0, 0.0, 0.6)})
	for i in MANY:
		var t: float = (float(i) + 0.5) / float(MANY)
		var at: Vector3 = top.lerp(end, t) + Vector3(sin(t * PI) * -13.0, 6.0, 0.0)
		var lean: float = cos(t * PI) * 6.4
		k.put(Kit.S.CONE, at, Vector3(14.0, 17.4, 14.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, lean), "tint": Color(0.056, 0.062, 0.058) * (0.80 + 0.07 * float(i % 4)), "wear": 0.6, "a": Vector4(14.0, 10.4, 1.0, 0.0), "b": Vector4(0.5, 0.0, 0.0, 0.7)})
		for q in [-14.4, 14.4]:
			k.put(Kit.S.BOX, at + Vector3(float(q), -12.0, 0.0), Vector3(1.4, 3.2, 1.6), Kit.M.PAINT, {"tint": Parts.STEEL * 0.6, "wear": 0.7})
	k.uncard()
	# 자갈을 쌓는 벨트와, 그것을 진 바퀴 달린 받침. 다리가 아래에서 하나로 모인다
	ru.conveyor(OUT_FROM, OUT_TO, {"legs": []})
	# 오른쪽 마당의 파쇄기에서 같은 산에 붓는 벨트. 꼬리는 화면 밖에 있다. 돌은 x 2620 까지 떨어지므로 그 위에도 돌을 나르는 것이 지나가야 한다
	ru.conveyor(Vector3(3060.0, 194.0, NEXT), Vector3(2416.0, 74.0, NEXT), {"legs": [2736.0]})
	var under := func(x: float) -> float: return lerpf(OUT_FROM.y, OUT_TO.y, (x - OUT_FROM.x) / (OUT_TO.x - OUT_FROM.x)) + 15.0
	const HUB := Vector3(1908.0, 572.0, STACK)
	var tint: Color = ru.MACHINE * 0.72
	for q in [-1.0, 1.0]:
		var z: float = STACK + 21.0 * float(q)
		k.card(z)
		for e in [[1806.0, 3.6], [2050.0, 3.6], [1930.0, 2.4]]:
			st.bar(HUB + Vector3(0.0, 0.0, 21.0 * float(q)), Vector3(float(e[0]), under.call(float(e[0])), z), float(e[1]), float(e[1]), tint)
		var a: Vector3 = HUB.lerp(Vector3(1806.0, under.call(1806.0), STACK), 0.62)
		var b: Vector3 = HUB.lerp(Vector3(2050.0, under.call(2050.0), STACK), 0.62)
		st.bar(Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), 2.6, 2.6, tint)
		st.rod(Vector3(a.x, a.y, z), Vector3(1930.0, under.call(1930.0), z), 1.4, tint * 0.9)
		st.rod(Vector3(b.x, b.y, z), Vector3(1930.0, under.call(1930.0), z), 1.4, tint * 0.9)
		k.uncard()
		for dx in [-30.0, 30.0]:      # 바퀴
			k.card(z + 16.0 * float(q))
			k.put(Kit.S.CYL, Vector3(HUB.x + float(dx), GROUND - 25.0, z + 12.0 * float(q)), Vector3(25.0, 7.0, 25.0), Kit.M.RUBBER, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.034, 0.033, 0.032), "r": 5.0})
			k.put(Kit.S.SHEAVE, Vector3(HUB.x + float(dx), GROUND - 25.0, z + 15.0 * float(q) + 3.0), Vector3(12.0, 12.0, 4.0), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.7, "a": Vector4(3.0, 1.0, 3.0, 5.0)})
			k.uncard()
		st.bar(HUB + Vector3(-34.0, 0.0, 22.0 * float(q)), HUB + Vector3(34.0, 0.0, 22.0 * float(q)), 4.6, 3.0, tint * 0.9)

# ── 가운데. 지붕과 그 위의 선별탑 ────────────────────────────

func _tower() -> void:
	ru.canopy(1236.0, 1484.0, ROOF, GROUND, -230.0, -20.0, {"over": 10.0, "high": 34.0, "gone": []})
	const DECK: float = 230.0
	var steel: Color = ru.MACHINE * 0.66
	for x in [1238.0, 1482.0]:      # 지붕 위로 이어 올린 기둥
		for z in [-206.0, -62.0]:
			p.beam(Vector3(float(x), 118.0, float(z)), Vector3(float(x), 262.0, float(z)), 4.6, 4.6, steel, 0.62, 90.0, 1.1, 1.3)
		# 앞뒤 기둥을 묶는 보와 가새. 앞에서 보면 겹쳐 있으므로 옆에서 구운 면으로 놓는다. 없으면 앞뒤의 틀이 따로 떠 보인다
		k.fold(Vector2(float(x), -202.0), Vector2(float(x), -66.0), 114.0, 232.0)
		p.beam(Vector3(float(x), 121.0, -206.0), Vector3(float(x), 121.0, -62.0), 4.0, 4.0, steel, 0.62, 0.0, 1.0, 1.2)
		st.rod(Vector3(float(x), 226.0, -200.0), Vector3(float(x), 126.0, -110.0), 1.3, steel)
		k.unfold()
	for z in [-206.0, -62.0]:
		p.beam(Vector3(1232.0, 121.0, float(z)), Vector3(1488.0, 121.0, float(z)), 4.0, 4.0, steel, 0.62, 0.0, 1.0, 1.2)
		st.rod(Vector3(1238.0, 226.0, float(z) - 3.0), Vector3(1306.0, 126.0, float(z) - 3.0), 1.3, steel)
		st.rod(Vector3(1482.0, 226.0, float(z) - 3.0), Vector3(1414.0, 126.0, float(z) - 3.0), 1.3, steel)
	k.solid(Vector3(1228.0, DECK, -214.0), Vector3(1492.0, DECK + 6.0, -52.0), Kit.M.PAINT, {"tint": steel * 0.9, "wear": 0.7, "b": Vector4(0.9, 0.0, 0.0, 0.5), "takes": true}, {"sides": "tblr"})
	p.railing(1230.0, 1490.0, DECK, -56.0, 28.0, 46.0, Color(0.110, 0.112, 0.108), 1.2, true)
	# 떠는 체. 왼쪽으로 기울어, 걸러지지 않은 덩이가 왼쪽 끝으로 나간다
	k.card(-98.0)
	const MID := Vector3(1356.0, 182.0, -132.0)
	var lean: float = -10.0
	var paint: Dictionary = {"rot": Vector3(0.0, 0.0, lean), "tint": ru.MACHINE, "wear": 0.62, "r": 0.8, "b": Vector4(0.9, 0.0, 0.0, 1.0), "takes": true}
	var along := Vector3(cos(deg_to_rad(lean)), sin(deg_to_rad(lean)), 0.0)
	var up := Vector3(along.y, -along.x, 0.0)
	k.put(Kit.S.BOX, MID, Vector3(84.0, 16.0, 34.0), Kit.M.PAINT, paint)
	for i in 6:      # 옆판의 갈빗대
		k.put(Kit.S.BOX, MID + along * (-70.0 + 28.0 * float(i)), Vector3(1.6, 17.6, 36.0), Kit.M.PAINT, paint)
	for q in [-1.0, 1.0]:
		k.put(Kit.S.BOX, MID + up * 16.0 * float(q), Vector3(85.0, 1.8, 36.6), Kit.M.PAINT, paint)
	st.disc(MID + along * 8.0 + Vector3(0.0, 0.0, 37.0), 9.0, 3.0, Kit.M.PAINT, {"tint": ru.MACHINE * 0.6, "wear": 0.7})      # 흔들이의 축
	for x in [1290.0, 1420.0]:      # 체를 받친 용수철과 다리
		k.put(Kit.S.COIL, Vector3(float(x), 212.0, -104.0), Vector3(6.0, 7.0, 6.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.5, "a": Vector4(1.1, 4.0, 0.0, 0.0)})
		k.put(Kit.S.BOX, Vector3(float(x), 224.0, -104.0), Vector3(9.0, 6.0, 10.0), Kit.M.PAINT, {"tint": steel, "wear": 0.7})
	k.uncard()
	# 오르는 벨트의 끝에서 체로, 체에서 두 벨트로 떨어뜨리는 통
	k.card(-88.0)
	k.put(Kit.S.TAPER, Vector3(1436.0, 146.0, -168.0), Vector3(25.0, 20.0, 40.0), Kit.M.PAINT, {"tint": ru.MACHINE * 0.86, "wear": 0.7, "a": Vector4(1.0, 0.7, 2.0, 0.8), "b": Vector4(0.9, 0.0, 0.0, 0.8)})
	k.put(Kit.S.TAPER, Vector3(1258.0, 208.0, -110.0), Vector3(22.0, 16.0, 22.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 14.0), "tint": ru.MACHINE * 0.8, "wear": 0.7, "a": Vector4(1.0, 0.7, 2.0, 0.8), "b": Vector4(0.9, 0.0, 0.0, 0.8)})
	k.put(Kit.S.TAPER, Vector3(1462.0, 216.0, -146.0), Vector3(24.0, 16.0, 26.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, -16.0), "tint": ru.MACHINE * 0.8, "wear": 0.7, "a": Vector4(1.0, 0.7, 2.0, 0.8), "b": Vector4(0.9, 0.0, 0.0, 0.8)})
	k.uncard()
	# 지붕 밑. 탑의 배전함과 전선, 엉킨 철근을 담은 통
	p.cabinet(Vector3(1246.0, 520.0, -226.0), Vector3(1284.0, 584.0, -206.0), Color(0.108, 0.124, 0.118))
	for q in [-6.0, 0.0, 6.0]:
		p.conduit(Vector3(1265.0 + float(q), 520.0, -216.0), Vector3(1265.0 + float(q), ROOF + 4.0, -216.0), 1.5)
	_skip(1436.0, -196.0)

# 엉킨 철근을 담은 쇠통. 콘크리트에서 발라낸 것이다
func _skip(x: float, z: float) -> void:
	k.card(z + 24.0)
	k.put(Kit.S.TAPER, Vector3(x, GROUND - 21.0, z), Vector3(46.0, 18.0, 26.0), Kit.M.PAINT, {"tint": Color(0.090, 0.112, 0.118), "wear": 0.8, "a": Vector4(1.0, 0.76, 2.0, 0.9), "b": Vector4(0.9, 0.0, 0.0, 0.8), "takes": true})
	for q in [-1.0, 1.0]:
		k.put(Kit.S.BOX, Vector3(x, GROUND - 38.0, z + 26.0 * float(q)), Vector3(48.0, 1.8, 1.8), Kit.M.PAINT, {"tint": Color(0.080, 0.100, 0.106), "wear": 0.8})
		k.put(Kit.S.BOX, Vector3(x + 28.0 * float(q), GROUND - 21.0, z + 25.0), Vector3(1.8, 17.0, 2.4), Kit.M.PAINT, {"tint": Color(0.080, 0.100, 0.106), "wear": 0.8})
		k.put(Kit.S.CYL, Vector3(x + 26.0 * float(q), GROUND - 3.0, z + 20.0), Vector3(3.0, 5.0, 3.0), Kit.M.RUST, {"rot": Vector3(90.0, 0.0, 0.0), "tint": st.RUSTY * 0.6})
	var d: RandomNumberGenerator = st.dice(Vector3(x, 1.0, z))
	for i in 15:
		var at := Vector3(x + d.randf_range(-36.0, 36.0), GROUND - 36.0, z + d.randf_range(-16.0, 18.0))
		ru.rebar(at, Vector3(d.randf_range(-1.6, 1.6), -1.0, d.randf_range(-0.2, 0.4)), d.randf_range(26.0, 58.0), 1.0, d.randf_range(0.6, 1.6))
	k.uncard()

# 비탈을 굴러 내려와 더미의 발치에 멈춘 굵은 돌. 더미의 그림을 여는 사이에 부른다. 큰 것은 드물고, 땅에 닿은 데서 끝난다
func _toe(x0: float, x1: float, z: float, many: int, big: float, gain: float) -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(x0, z, big))
	for i in many:
		var r: float = lerpf(3.4, big, pow(d.randf(), 1.8))
		var h: float = r * d.randf_range(0.62, 0.86)
		k.put(Kit.S.ROCK, Vector3(lerpf(x0, x1, (float(i) + d.randf()) / float(many)), GROUND - h * 0.84, z + d.randf_range(-4.0, 4.0)), Vector3(r * d.randf_range(1.0, 1.5), h, r), Kit.M.CONCRETE, {"rot": Vector3(d.randf_range(-14.0, 14.0), d.randf_range(0.0, 180.0), d.randf_range(-16.0, 16.0)), "tint": ru.DUST * (gain * d.randf_range(0.72, 1.12)), "a": Vector4(r * 0.55, 3.0, 0.0, 0.0), "r": 0.5, "takes": false})

# ── 오른쪽. 자갈 산 ──────────────────────────────────────────

func _pile() -> void:
	k.card(-146.0)      # 땅에 닿은 앞 끝의 깊이
	k.put(Kit.S.HEAP, Vector3(PEAK, GROUND - 156.0, -236.0), Vector3(400.0, 157.0, 90.0), Kit.M.GRAVEL, {"tint": ru.DUST * 0.42, "a": Vector4(0.03, 0.22, 9.0, 7.0), "b": Vector4(0.55, 2.7, 0.0, 0.0), "takes": false})
	_toe(2010.0, 2600.0, -141.0, 27, 9.0, 0.46)
	k.uncard()
	k.reopen(floor_)
	var d: RandomNumberGenerator = st.dice(Vector3(PEAK, 2.0, 4.0))
	for i in 90:      # 굴러 나온 돌
		var r: float = d.randf_range(1.6, 4.4)
		k.put(Kit.S.ROCK, Vector3(d.randf_range(2010.0, 2600.0), GROUND + r * 0.5, d.randf_range(-148.0, -56.0)), Vector3(r * d.randf_range(1.0, 1.6), r, r * d.randf_range(0.9, 1.4)), Kit.M.CONCRETE, {"rot": Vector3(d.randf_range(-20.0, 20.0), d.randf_range(0.0, 180.0), 0.0), "tint": Parts.CONC_DARK * d.randf_range(0.6, 1.0), "a": Vector4(r * 0.5, 3.0, 0.0, 0.0), "r": 0.4})
	k.close()

# ── 끝. 땅 밑으로 내려가는 계단집 ────────────────────────────

func _hut() -> void:
	const X0: float = 2606.0
	const X1: float = 3110.0
	const TOP: float = 372.0
	const Z: float = -16.0
	const Z0: float = -128.0
	const DOOR: float = 2680.0
	var c: Dictionary = _conc(0.72, 118.0, 76.0, 0.85, 143)
	k.mass(Vector3(X0, TOP, Z0), Vector3(X1, GROUND, Z), {"sides": "l", "hollow": true})
	k.block(Vector3(X0, TOP, Z0), Vector3(DOOR - 34.0, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(DOOR + 34.0, TOP, Z0), Vector3(X1, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(DOOR - 34.0, TOP, Z0), Vector3(DOOR + 34.0, GROUND - 162.0, Z), Kit.M.CONCRETE, c)
	k.close()
	k.solid(Vector3(X0 - 15.0, TOP - 15.0, Z0 - 8.0), Vector3(X1, TOP, Z + 13.0), Kit.M.CONCRETE, _conc(0.62, 0.0, 0.0, 0.9, 151), {"sides": "tlb"})      # 두꺼운 지붕판
	for e in [[2632.0, 40.0], [2752.0, 66.0], [2796.0, 34.0]]:      # 지붕 끝에서 흘러내린 물자국
		k.mark(Kit.K.RUN, Vector3(float(e[0]), TOP + float(e[1]), Z), Vector2(20.0, float(e[1])), Kit.F.WALL, Color(0.050, 0.046, 0.040), 0.55, Vector4(6.0, 0.4, 0.0, 0.0))
	# 지붕까지 밀려 내려온 자갈
	k.card(-30.0)
	k.put(Kit.S.HEAP, Vector3(2960.0, TOP - 15.0 - 40.0, -76.0), Vector3(270.0, 41.0, 46.0), Kit.M.GRAVEL, {"tint": ru.DUST * 0.58, "a": Vector4(0.1, 0.2, 8.0, 7.0), "b": Vector4(0.8, 3.8, 0.0, 0.0), "takes": false})
	for e in [[2700.0, 9.0], [2738.0, 13.0], [2766.0, 7.0], [2806.0, 15.0], [2850.0, 10.0]]:
		ru.chunk(Vector3(float(e[0]), TOP - 14.0, -44.0), Vector3(float(e[1]), float(e[1]) * 0.6, float(e[1]) * 0.8), {"bars": 0})
	k.uncard()
	k.card(-60.0)      # 공기 구멍
	st.run([Vector3(2630.0, TOP - 14.0, -66.0), Vector3(2630.0, TOP - 62.0, -66.0), Vector3(2606.0, TOP - 62.0, -66.0), Vector3(2606.0, TOP - 50.0, -66.0)], 6.0, {"tint": Color(0.110, 0.116, 0.112), "bend": 11.0})
	k.uncard()

# ── 땅의 자국 ────────────────────────────────────────────────

func _marks() -> void:
	const MUD: Color = Color(0.034, 0.030, 0.025)
	for e in [[1000.0, -430.0, 88.0], [1060.0, -330.0, 86.0], [1560.0, -250.0, 93.0], [2060.0, -480.0, 80.0]]:      # 짐차가 다닌 자국
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(14.0, 340.0), Kit.F.TOP, MUD, 0.8, Vector4.ZERO, float(e[2]))
	for e in [[884.0, -110.0, 78.0, 17.0], [1130.0, -250.0, 90.0, 24.0], [1560.0, -96.0, 60.0, 14.0], [1720.0, -210.0, 84.0, 22.0], [2580.0, -40.0, 46.0, 11.0]]:      # 패인 데 고인 빗물
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.020, 0.022, 0.024), 0.95)
	for e in [[420.0, -150.0, 240.0, 90.0], [1360.0, -130.0, 130.0, 80.0], [2200.0, -90.0, 260.0, 50.0]]:      # 하얗게 내려앉은 콘크리트 가루
		k.mark(Kit.K.BLEACH, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.176, 0.168, 0.154), 0.6)

# ── 발판 ─────────────────────────────────────────────────────

func _walks() -> void:
	for i in [0, 3, 5]:      # 잔해 더미에 걸친 철판
		ru.plate_bridge(decks[i].x, decks[i].y, decks[i].z, GROUND, STAND)
	for i in [1, 4]:      # 블록을 쌓은 다리에 걸친 철판
		ru.plate_on_blocks(decks[i].x, decks[i].y, decks[i].z, GROUND, STAND)
	# 지붕의 트러스에 매단 발판. 매단 자리마다 앞뒤 트러스를 잇는 보가 있다
	var d: Vector3 = decks[2]
	var hang: Array = [d.x + 24.0, d.y - 24.0]
	for x in hang:
		p.beam(Vector3(float(x), ROOF - 4.0, -230.0), Vector3(float(x), ROOF - 4.0, -4.0), 3.6, 3.6, st.DARK * 1.05, 0.6, 0.0, 0.9, 1.1)
	var m: int = k.masses.size()
	ru.truss_walk(d.x, d.y, d.z, STAND, 6.4, {"hang": ROOF, "feet": hang})
	k.face(m, "l", Vector3(d.x, d.z, STAND), Vector3(d.y, d.z + 7.0, 6.4))
	k.face(m, "r", Vector3(d.x, d.z, STAND), Vector3(d.y, d.z + 7.0, 6.4))

# ── 빛 ───────────────────────────────────────────────────────

func _lights() -> void:
	# 투광등을 기둥에 붙든 팔
	k.card(WEST.z - 4.0)
	st.bar(Vector3(WEST.x - 4.0, WEST.y - 22.0, WEST.z - 4.0), Vector3(478.0, WEST.y - 22.0, WEST.z - 4.0), 2.2, 2.2, st.DARK)
	k.uncard()
	k.card(EAST.z - 4.0)
	st.bar(Vector3(1990.0, EAST.y - 22.0, EAST.z - 4.0), Vector3(EAST.x + 4.0, EAST.y - 22.0, EAST.z - 4.0), 2.2, 2.2, st.DARK)
	k.uncard()
	st.shade_lamp(LAMP, 22.0, 1050.0, LAMP.y - 13.6 - ROOF, {"group": G.WORK, "rope": true})
	p.flood(WEST, WEST_TO, Vector2(28.0, 20.0), 3000.0, 18.0, 42.0, G.WEST, st.AMBER, Parts.STEEL, Vector3(WEST.x + 4.0, WEST.y - 22.0, WEST.z - 2.0))
	p.flood(EAST, EAST_TO, Vector2(28.0, 20.0), 2500.0, 18.0, 42.0, G.EAST, st.AMBER, Parts.STEEL, Vector3(EAST.x - 4.0, EAST.y - 22.0, EAST.z - 2.0))
	s.moonlight(Vector3(1400.0, 400.0, 0.0), Vector3(-0.4, -0.9, 1.4), 0.29, G.SKY)
	st.skylight(0.0, WIDE, 400.0, 0.27, {"group": G.SKY})
	st.fill(-160.0, WIDE + 160.0, 60.0, 0.39, {"group": G.FILL})
