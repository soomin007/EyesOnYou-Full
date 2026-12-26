extends RefCounted

# 물류 창고의 둘째 방(2막). 랙이 천장까지 닿는 보관 구역이다. 낮고 꽉 찬 랙에서 시작해 갈수록 높아지고 빈 칸이 늘어, 끝에서는 뼈대만 남은 랙을 지나 나간다.
# 가운데에 통로 하나가 정면으로 멀리까지 이어지고, 그 앞에 짐을 넣고 빼는 스태커 크레인이 서 있다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWarehouse)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.
# 주된 빛은 통로 저편의 고천장 등이다. 빛이 뒤에서 앞으로 오므로 크레인과 랙의 그림자가 바닥을 타고 길게 앞으로 뻗는다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const Store: GDScript = preload("res://tools/bake/parts/Store.gd")

const NAME: String = "warehouse_1"
const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const FACE: float = -260.0          # 랙의 앞면
const REAR: float = -330.0          # 앞 바닥이 끝나는 깊이
const DEEP: float = -1400.0         # 창고의 뒷벽
const LONG: float = -4200.0         # 가운데 통로의 끝
const UP: float = -300.0            # 짓는 가장 높은 곳
const FIRE: float = 4390.0          # 나가는 문이 난 방화벽의 왼쪽 면
const AISLE: Vector2 = Vector2(2824.0, 3142.0)      # 가운데 통로의 두 랙 사이
const FAR_LAMP: Vector3 = Vector3(3040.0, -30.0, -3500.0)      # 가운데 통로 끝의 등

# 랙의 기둥이 선 x 들. 칸의 너비가 조금씩 다르다
const RUN_A: Array = [116.0, 214.0, 306.0, 408.0, 500.0, 604.0, 700.0]
const RUN_B: Array = [1000.0, 1096.0, 1198.0, 1292.0, 1394.0, 1490.0, 1590.0]
const RUN_C: Array = [1720.0, 1816.0, 1906.0, 2008.0, 2104.0, 2206.0, 2298.0, 2396.0, 2494.0, 2590.0, 2664.0, 2734.0]
const RUN_D: Array = [3232.0, 3310.0, 3394.0, 3488.0, 3580.0, 3684.0, 3776.0, 3878.0, 3970.0, 4060.0]
# 짐이 얹히는 높이(아래에서 위로). 오른쪽으로 갈수록 한 칸이 높아진다
const LOW: Array = [600.0, 536.0, 472.0, 408.0, 344.0]
const MID: Array = [600.0, 534.0, 468.0, 402.0, 336.0, 270.0, 204.0]
const HIGH: Array = [600.0, 528.0, 456.0, 384.0, 312.0, 240.0, 168.0, 96.0, 24.0, -48.0, -120.0, -192.0]
const BARE_: Array = [600.0, 508.0, 420.0, 332.0, 244.0, 156.0, 68.0, -20.0, -108.0, -196.0]

# 빛 묶음(비트)
enum G { BACK = 1, SIDE = 2, CRANE = 4, HERO = 8, LATTICE = 16, FAR = 32, DOOR = 64, LOW = 128, FILL = 256, ENTRY = 512, FRONT = 1024 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_warehouse", 1)
var gy: float = MapData.ground_y(map)
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.LOW | G.HERO,
		"fog": 0.00046, "fog_g": 0.42, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"end": {"scale": 2.4, "spp": 96, "fog": 0.00020, "far": 9000.0, "together": 0.011},
		"mid": {"scale": 1.28, "spp": 80, "far": 9000.0},
		"near": {"scale": 1.27, "spp": 72},
		"rack": {"scale": 1.27, "spp": 72},       # 둘째와 셋째 랙의 앞면. 짐이 빽빽해서 look.json 의 mist 로 옅은 안개를 덮는다
		"shade": {"scale": 0.7, "spp": 72},      # 그 짐 뒤의 어두운 판. 앞면과 같은 안개에 잠긴다
		"side": {"scale": 1.0, "spp": 72},       # 양 끝 벽의 옆면
		"dusk": {"scale": 0.7, "spp": 72},       # 뒷벽. 넓지만 거의 다 가려진다
		"low": {"scale": 1.0, "spp": 64},
	}

func beams() -> Array:
	return [
		{"name": "back", "from": BACK_LAMP + Vector3(0.0, 12.0, 0.0), "to": Vector3(BACK_LAMP.x, gy, BACK_LAMP.z), "wide": 42.0, "fog": 0.0004, "fog_lights": G.BACK, "behind": BACK_LAMP.z, "near": FACE - 60.0, "order": [[BACK_LAMP.z, 1.0]], "soft": [10.0, 250.0, 30.0]},
		{"name": "bare", "from": BARE_LAMP + Vector3(0.0, 12.0, 0.0), "to": Vector3(BARE_LAMP.x, gy, BARE_LAMP.z), "wide": 42.0, "fog": 0.0005, "fog_lights": G.LATTICE, "behind": BARE_LAMP.z, "near": FACE - 60.0, "eye": BARE_LAMP.x, "order": [[BARE_LAMP.z, 1.0]], "soft": [10.0, 250.0, 30.0]},
		# 가운데 통로의 먼지에 번진 저 끝의 등. 게임이 뒤의 그림을 가라앉힐 때 통로의 안쪽과 어귀의 밝기가 서로 끌려가 깊이가 옅어지므로, 가라앉지 않는 빛 한 장을 덧댄다
		{"name": "aisle", "from": FAR_LAMP + Vector3(0.0, -170.0, 0.0), "to": Vector3(FAR_LAMP.x, gy, FAR_LAMP.z), "wide": 14.0, "fog": 0.00010, "fog_lights": G.HERO, "behind": -1700.0, "near": -400.0, "eye": FAR_LAMP.x, "order": [[-3500.0, 0.4], [-1700.0, 0.6]], "soft": [90.0, 260.0, 70.0]},
	]

const BACK_LAMP: Vector3 = Vector3(470.0, 74.0, -720.0)          # 첫 랙 너머의 고천장 등
const BARE_LAMP: Vector3 = Vector3(3700.0, 66.0, -820.0)         # 빈 랙 너머의 고천장 등
const FRONT_LAMP: Vector3 = Vector3(2236.0, 96.0, -40.0)         # 크레인을 옆에서 비추는 등. 앞 통로의 등 가운데 이것만 켜져 있다

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Store.new(kit)
	_in("near")
	ground = p.ground(map, REAR, EDGE, {"drain": false, "top": {"b": Vector4(232.0, 0.16, 0.0, 0.0)}})
	_in("mid")
	_shell()
	_beyond()
	_aisle()
	_in("near")
	_racks()
	_crane()
	_decks()
	_exit()
	_stains()
	_lights()
	c.gallery(map, G.LOW, G.FILL, {"piers": [240.0, 640.0, 1500.0, 2420.0, 2540.0, 3470.0, 4400.0], "lamps": [[430.0, 34.0], [2480.0, 40.0], [4350.0, 26.0]]})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 0.95, side: float = 124.0) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(side, 96.0, 0.9, 0.7), "wear": 0.6, "r": 1.2}

func _floor() -> Dictionary:
	return {"tint": Parts.CONC * 1.05, "b": Vector4(232.0, 0.16, 0.0, 0.0), "wear": 0.7, "r": 0.0}

# ── 건물의 껍데기 ──────────────────────────────────────────

func _shell() -> void:
	var skin_: Dictionary = {"tint": Cool.PANEL * 0.6, "b": Vector4(0.25, 0.0, 0.0, 0.0), "takes": true, "seed": 83}
	# 뒤쪽 바닥. 가운데 통로의 바닥은 저 끝까지 이어진다
	k.solid(Vector3(-400.0, gy, DEEP - 4.0), Vector3(5000.0, gy + 60.0, REAR - 4.0), Kit.M.FLOOR, _floor(), {"sides": "t", "look": "floor", "with": ground})
	k.solid(Vector3(AISLE.x - 60.0, gy, LONG - 4.0), Vector3(AISLE.y + 60.0, gy + 60.0, DEEP - 4.0), Kit.M.FLOOR, _floor(), {"sides": "t", "look": "floor", "with": ground})
	# 뒷벽. 가운데 통로 자리만 트여 있다
	_in("dusk")
	k.block(Vector3(-40.0, UP - 100.0, DEEP - 10.0), Vector3(AISLE.x - 88.0, gy, DEEP), Kit.M.PLAIN, skin_)
	k.block(Vector3(AISLE.y + 46.0, UP - 100.0, DEEP - 10.0), Vector3(5000.0, gy, DEEP), Kit.M.PLAIN, skin_)      # 왼쪽 끝은 랙의 속에 묻는다. 맞대면 그 틈으로 통로의 빛이 한 줄 샌다
	# 왼쪽 끝 벽과, 요원이 들어온 철문
	_in("side")
	k.solid(Vector3(-400.0, UP, DEEP), Vector3(20.0, gy, -60.0), Kit.M.CONCRETE, _conc(0.86), {"sides": "r"})
	_in("mid")
	k.solid(Vector3(20.0, gy - 94.0, -222.0), Vector3(24.0, gy, -170.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.5, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(24.0, gy - 88.0, -217.0), Vector3(26.0, gy - 2.0, -175.0), Kit.M.PAINT, {"tint": Cool.PANEL * 1.1, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4}, {"sides": "r"})
	# 지붕과 지붕을 받치는 보. 지붕은 뛰어올랐을 때와 가운데 통로의 저 끝에서만 보이므로 그만큼만 짓는다
	for e in [[-400.0, 1722.0, DEEP], [AISLE.x - 130.0, AISLE.y + 130.0, LONG], [AISLE.y + 131.0, 4600.0, DEEP]]:
		k.solid(Vector3(float(e[0]), UP - 30.0, float(e[2]) - 40.0), Vector3(float(e[1]), UP, -740.0), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.4, "takes": false}, {"sides": "b"})
	for z in [-560.0, -960.0, -1330.0]:
		c.steel(Vector3(20.0, -92.0, float(z)), Vector3(AISLE.x - 88.0, -92.0, float(z)), 22.0, 8.0, Cool.MACHINE)
		c.steel(Vector3(AISLE.y + 88.0, -92.0, float(z)), Vector3(FIRE, -92.0, float(z)), 22.0, 8.0, Cool.MACHINE)

# ── 앞 랙의 너머 ───────────────────────────────────────────

func _beyond() -> void:
	# 첫 랙 뒤로 보이는, 옆으로 놓인 먼 랙
	c.rack_run([70.0, 158.0, 252.0, 340.0, 436.0, 524.0, 618.0, 706.0, 800.0], gy, 26.0, -1236.0, [600.0, 536.0, 472.0, 408.0, 344.0, 280.0, 216.0, 152.0, 88.0], _far_full, {"seed": 23, "dim": 0.9, "guard": false, "kinds": [0, 0, 1, 3, 0, 1]})
	# 빈 랙 너머의 먼 랙도 거의 비어 있다
	c.rack_run([3230.0, 3330.0, 3424.0, 3528.0, 3620.0, 3724.0, 3816.0, 3918.0, 4010.0, 4112.0, 4204.0, 4300.0], gy, -40.0, -1236.0, BARE_.slice(0, 8), _far_bare, {"seed": 29, "dim": 0.9, "guard": false, "kinds": [0, 1, 0]})

func _far_full(j: int, i: int) -> float:
	return 0.82 if j < 5 else 0.60 - 0.05 * float(i % 3)

func _far_bare(j: int, i: int) -> float:
	return 0.34 if j == 0 else 0.10 + 0.05 * float(i % 2)

# ── 가운데 통로 ────────────────────────────────────────────

func _aisle() -> void:
	# 두 옆의 높은 랙. 끝 틀이 통로의 어귀에 문설주처럼 선다
	c.rack_deep(AISLE.x - 90.0, AISLE.x, gy, -250.0, LONG, FACE, HIGH, "r", _left_full, {"seed": 31, "end": false, "eye": AISLE.x + 762.0, "bay": 100.0, "tall": Vector2(30.0, 54.0)})
	c.rack_deep(AISLE.y, AISLE.y + 45.0, gy, -250.0, LONG, FACE, HIGH, "l", _right_full, {"seed": 37, "end": false, "eye": AISLE.y - 762.0, "bay": 100.0, "tall": Vector2(30.0, 54.0)})
	c.rack_deep(AISLE.y + 45.0, AISLE.y + 90.0, gy, -250.0, DEEP + 4.0, FACE, HIGH, "r", _right_full, {"seed": 41, "end": false, "bay": 100.0, "tall": Vector2(30.0, 54.0)})
	c.rack_end(AISLE.x - 90.0, AISLE.x, gy, -250.0, FACE, HIGH, _left_full, {"rows": 1, "seed": 43})
	c.rack_end(AISLE.y, AISLE.y + 90.0, gy, -250.0, FACE, HIGH, _right_full, {"rows": 1, "seed": 47})
	# 랙보다 뒤로 물러난 벽. 랙의 꼭대기 위로 보인다
	k.solid(Vector3(AISLE.x - 130.0, UP, LONG), Vector3(AISLE.x - 90.0, gy, DEEP + 2.0), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.5, "takes": false}, {"sides": "r"})
	k.solid(Vector3(AISLE.y + 90.0, UP, LONG), Vector3(AISLE.y + 130.0, gy, DEEP + 2.0), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.5, "takes": false}, {"sides": "l"})
	# 랙의 꼭대기와 지붕 사이를 막는 판. 이것이 없으면 옆 홀에서 뛰어올랐을 때 통로의 빛이 랙 위로 네모나게 보인다
	for x in [AISLE.x - 40.0, AISLE.y + 6.0]:
		k.solid(Vector3(float(x), UP, LONG), Vector3(float(x) + 34.0, -247.0, FACE - 40.0), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.7, "takes": false}, {"sides": "lr"})
	_in("end")
	k.block(Vector3(AISLE.x - 200.0, UP - 200.0, LONG - 10.0), Vector3(AISLE.y + 200.0, gy, LONG), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.9, "b": Vector4(0.25, 0.0, 0.0, 0.0), "takes": false})
	_in("mid")
	# 통로를 따라 놓인 크레인의 레일과, 저만치 서 있는 크레인
	k.solid(Vector3(2968.0, gy - 5.0, LONG), Vector3(2974.0, gy - Cool.SOLE, -420.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.30, "r": 0.4}, {"sides": "tlr"})
	k.solid(Vector3(2962.0, gy - 22.0, -434.0), Vector3(2980.0, gy - Cool.SOLE, -420.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.3, "wear": 0.6, "r": 1.0}, {"sides": "lrt"})
	c.crane_end(2971.0, -1500.0, gy, UP, 372.0)
	# 통로를 따라 매단 등. 맨 끝의 것만 환하고 앞의 둘은 꺼졌거나 희미하다
	c.highbay(Vector3(3040.0, -30.0, -1980.0), 40.0, 0.0, UP, {"group": G.HERO, "shine": 0.0})
	c.highbay(Vector3(3040.0, -30.0, -2700.0), 40.0, 40.0, UP, {"group": G.HERO, "shine": 1.6})

func _left_full(j: int, i: int) -> float:
	return 0.84 if j < 4 else 0.66

func _right_full(j: int, i: int) -> float:
	return 0.66 if j < 4 else 0.42

# ── 앞 랙 ──────────────────────────────────────────────────

func _racks() -> void:
	# 가. 허리까지 오는 낮은 랙. 짐이 꽉 차 있고, 그 위와 틈으로 뒤의 빛이 샌다
	c.rack_run(RUN_A, gy, 322.0, FACE, LOW, _full_a, {"seed": 3, "back": false, "wide": 0.16})
	# 첫 통로의 왼쪽에 선 랙. 끝 틀이 앞을 본다
	c.rack_deep(790.0, 880.0, gy, 160.0, DEEP + 4.0, FACE, MID, "lr", _full_b, {"rows": 2, "seed": 9, "cap": true})
	# 나. 눈높이보다 조금 높은 랙
	c.rack_deep(1000.0, 1090.0, gy, 156.0, DEEP + 4.0, FACE - 2.0, MID, "l", _full_b, {"seed": 11, "end": false})
	_in("rack")
	c.rack_run(RUN_B, gy, 156.0, FACE, MID, _full_b, {"seed": 13, "dusk": "shade", "wide": 0.16, "skip": [Vector2i(2, 3), Vector2i(5, 1)]})
	_in("near")
	c.rack_deep(1500.0, 1590.0, gy, 156.0, DEEP + 4.0, FACE - 2.0, MID, "r", _full_b, {"seed": 17, "end": false, "eye": 2310.0})
	# 다. 천장까지 닿는 랙
	c.rack_deep(1720.0, 1810.0, gy, -250.0, DEEP + 4.0, FACE - 2.0, HIGH, "l", _full_c, {"seed": 19, "end": false, "eye": 1000.0, "bay": 100.0, "tall": Vector2(30.0, 54.0)})
	_in("rack")
	c.rack_run(RUN_C, gy, -250.0, FACE, HIGH, _full_c, {"seed": 21, "dusk": "shade", "over": Vector2(0.0, 28.0), "tall": Vector2(30.0, 54.0), "wide": 0.18, "skip": [Vector2i(1, 5), Vector2i(4, 3), Vector2i(2, 9), Vector2i(5, 7), Vector2i(7, 4)]})
	_in("near")
	# 라. 뼈대만 남은 랙. 뒤가 다 비친다
	c.rack_run(RUN_D, gy, -250.0, FACE, BARE_, _full_d, {"seed": 27, "back": false, "boxy": true, "tall": Vector2(34.0, 60.0), "kinds": [0, 1, 0, 3], "wide": 0.10, "skip": [Vector2i(3, 2), Vector2i(5, 6)]})

func _full_a(j: int, i: int) -> float:
	return 0.94 if j < 4 else 0.70

func _full_b(j: int, i: int) -> float:
	return 0.90 if j < 4 else 0.74

func _full_c(j: int, i: int) -> float:
	return 0.76 if j < 4 else 0.56

func _full_d(j: int, i: int) -> float:
	return [0.30, 0.10, 0.16, 0.06][mini(j, 3)]

# ── 스태커 크레인 ──────────────────────────────────────────

func _crane() -> void:
	c.crane(Vector2(1795.0, 1925.0), -164.0, gy, -240.0, 330.0, Vector2(1690.0, 2742.0), {"group": G.CRANE, "power": 60.0})

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	var at: Array[Vector3] = c.decks(map)
	c.rolling(at[0].x, at[0].y, at[0].z, gy, -84.0, 6.4, -1.0)
	# 첫 통로 어귀의 점검 탑. 두 층의 발판이 기둥을 나누어 쓴다
	c.gantry(at[1].x, at[1].y, at[1].z, gy, [1014.0, 1146.0], -92.0)
	c.gantry(at[2].x, at[2].y, at[2].z, gy, [1146.0, 1222.0], -92.0)
	c.gantry(at[3].x, at[3].y, at[3].z, gy, [1452.0, 1548.0], -92.0)
	# 크레인의 승강대에 달린 발판
	c.arm_deck(at[4].x, at[4].y, at[4].z, [1822.0, 1898.0], -168.0, -80.0, 40.0)
	c.gantry(at[5].x, at[5].y, at[5].z, gy, [1996.0, 2124.0], -92.0)
	c.gantry(at[6].x, at[6].y, at[6].z, gy, [2476.0, 2644.0], -92.0)
	# 저격수가 선 탑
	c.gantry(at[8].x, at[8].y, at[8].z, gy, [3256.0, 3344.0], -92.0)
	c.gantry(at[9].x, at[9].y, at[9].z, gy, [3210.0, 3256.0], -92.0)
	c.gantry(at[10].x, at[10].y, at[10].z, gy, [3684.0, 3836.0], -92.0)
	# 천장에 매단 것들. 아래층 둘과, 화물 추를 타야 닿는 위층 셋. 위아래로 겹친 둘은 같은 봉에 달려 있다
	c.hung(at[7].x, at[7].y, at[7].z, UP, [at[7].x + 24.0, at[7].y - 24.0])
	c.hung(at[13].x, at[13].y, at[13].z, UP, [at[7].x + 24.0, at[7].y - 24.0])
	c.hung(at[12].x, at[12].y, at[12].z, UP, [at[12].x + 22.0, at[12].y - 26.0])
	c.hung(at[11].x, at[11].y, at[11].z, UP, [at[11].x + 27.0, at[11].y - 27.0])
	c.hung(at[14].x, at[14].y, at[14].z, UP, [at[11].x + 27.0, at[11].y - 27.0])
	c.sleeves(at[11].z, UP, [at[11].x + 27.0, at[11].y - 27.0])      # 뒤가 어두운 마지막 통로라 봉이 묻힌다

	# 빈 랙 옆에 내려놓은 빔 묶음들
	c.beams_down(4100.0, 4246.0, gy, -300.0, 4)
	c.beams_down(4150.0, 4300.0, gy, -420.0, 7, {"dim": 0.9})

func _exit() -> void:
	_in("side")
	k.solid(Vector3(FIRE, UP, DEEP), Vector3(4418.0, gy, -16.0), Kit.M.CONCRETE, _conc(0.92, 150.0), {"sides": "l"})
	_in("near")
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = ground
	dev.mount(map, NAME, -170.0, Kit.M.CONCRETE, _conc(0.92, 150.0))
	placed = dev.place(map, NAME)
	c.pit_lip(3420.0 + Parts.WELL.x, gy, 1.0, EDGE)
	c.pit_lip(3600.0 - Parts.WELL.x, gy, -1.0, EDGE)

# ── 얼룩과 글자 ────────────────────────────────────────────

func _stains() -> void:
	const WHITE_: Color = Color(0.34, 0.36, 0.34)
	const WET: Color = Color(0.060, 0.066, 0.060)
	const RUSTY: Color = Color(0.120, 0.082, 0.060)
	# 통로의 두 옆에 그은 흰 선. 멀리까지 한 점으로 모인다
	for zone in ["near", "mid"]:      # 바닥은 앞뒤 두 장이고, 자국은 같은 자리에서 지은 면에만 묻는다
		_in(zone)
		for e in [[AISLE.x + 20.0, -1300.0, 980.0], [AISLE.y - 20.0, -1420.0, 1100.0], [902.0, -700.0, 420.0], [1612.0, -640.0, 360.0]]:
			k.mark(Kit.K.STRIPE, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), 2.6), Kit.F.TOP, WHITE_, 0.55, Vector4.ZERO, 90.0)
	_in("near")
	# 랙의 발치를 따라 그은 선. 자주 다니는 데는 닳아 없어졌다
	for e in [[330.0, 210.0], [1240.0, 160.0], [2010.0, 250.0], [2560.0, 150.0], [3620.0, 260.0]]:
		k.mark(Kit.K.STRIPE, Vector3(float(e[0]), gy, -236.0), Vector2(float(e[1]), 2.2), Kit.F.TOP, WHITE_, 0.55)
	# 지게차가 다닌 자국. 통로로 들어간 것은 뒤쪽 바닥까지 이어진다
	for zone in ["mid", "near"]:
		_in(zone)
		for e in [[760.0, -190.0, 130.0, 24.0], [936.0, -290.0, 200.0, 87.0], [1500.0, -160.0, 170.0, 3.0], [1660.0, -250.0, 180.0, 88.0], [2420.0, -150.0, 150.0, 2.0], [2950.0, -420.0, 330.0, 89.0], [3014.0, -380.0, 300.0, 91.0], [4200.0, -200.0, 170.0, 8.0], [3420.0, -140.0, 140.0, 4.0]]:
			k.mark(Kit.K.TYRE, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), 14.0), Kit.F.TOP, Color.BLACK, 0.85, Vector4(7.0, 0.0, 0.0, 0.0), float(e[3]))
	for e in [[1862.0, -150.0, 64.0, 16.0, 0.75], [1560.0, -112.0, 34.0, 10.0, 0.5], [3880.0, -210.0, 46.0, 15.0, 0.6]]:
		k.mark(Kit.K.OIL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, float(e[4]))
	k.mark(Kit.K.POOL, Vector3(4316.0, gy, -210.0), Vector2(56.0, 17.0), Kit.F.TOP, Color.BLACK, 1.0)
	# 양 끝 벽의 물 자국
	_in("side")
	k.mark(Kit.K.RUN, Vector3(20.0, 210.0, -420.0), Vector2(26.0, 200.0), Kit.F.SIDE, WET, 0.7, Vector4(6.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.DAMP, Vector3(20.0, 560.0, -520.0), Vector2(120.0, 60.0), Kit.F.SIDE, Color.BLACK, 0.8)
	k.mark(Kit.K.RUN, Vector3(FIRE, 180.0, -360.0), Vector2(40.0, 230.0), Kit.F.SIDE, WET, 0.8, Vector4(6.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(FIRE, 240.0, -700.0), Vector2(30.0, 180.0), Kit.F.SIDE, RUSTY, 0.6, Vector4(5.0, 0.3, 0.0, 0.0))
	_in("near")
	k.mark(Kit.K.RUN, Vector3(4456.0, 150.0, -16.0), Vector2(18.0, 220.0), Kit.F.WALL, WET, 0.70, Vector4(6.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.DAMP, Vector3(4576.0, 60.0, -16.0), Vector2(56.0, 230.0), Kit.F.WALL, Color.BLACK, 0.7)
	c.hang_sign("a", 940.0, 120.0, FACE + 10.0, UP)
	c.hang_sign("b", 1655.0, 112.0, FACE + 10.0, UP)
	c.hang_sign("c", 2779.0, 104.0, FACE + 10.0, UP)
	c.hang_sign("d", 4224.0, 116.0, FACE + 10.0, UP)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("mid")
	# 첫 랙 너머의 등. 빛이 랙의 틈으로 새어 나와 앞 바닥에 줄무늬로 떨어진다
	c.highbay(BACK_LAMP, 32.0, 90.0, UP, {"group": G.BACK, "inner": 48.0, "outer": 72.0})
	k.rect_light(BACK_LAMP + Vector3(0.0, 14.0, 0.0), Vector3(16.0, 0.0, 0.0), Vector3(0.0, 5.0, 0.0), Vector3(0.0, 0.56, 0.83), Cool.WHITE, 1100.0, 30.0, 54.0, G.BACK)
	# 첫 통로와 둘째 통로의 끝
	# 뒷벽에서는 허리 아래만 비춘다. 위까지 비추면 높이 뛰어올랐을 때 통로 폭만큼 환한 벽이 앞 랙 위로 네모나게 떠 보인다
	c.highbay(Vector3(940.0, 96.0, -1240.0), 26.0, 64.0, UP, {"group": G.SIDE, "inner": 14.0, "outer": 32.0})
	c.highbay(Vector3(1655.0, 70.0, -760.0), 26.0, 90.0, UP, {"group": G.SIDE, "inner": 40.0, "outer": 62.0})
	# 빈 랙 너머의 등
	c.highbay(BARE_LAMP, 34.0, 110.0, UP, {"group": G.LATTICE, "inner": 48.0, "outer": 72.0})
	k.rect_light(BARE_LAMP + Vector3(0.0, 14.0, 0.0), Vector3(16.0, 0.0, 0.0), Vector3(0.0, 5.0, 0.0), Vector3(0.0, 0.52, 0.85), Cool.WHITE, 1700.0, 32.0, 56.0, G.LATTICE)
	# 앞 통로의 등. 랙의 앞면과 크레인을 오른쪽에서 비스듬히 비춰 크레인의 그림자가 랙에 진다
	c.highbay(FRONT_LAMP, 34.0, 60.0, UP, {"group": G.CRANE, "inner": 50.0, "outer": 76.0})
	k.rect_light(FRONT_LAMP + Vector3(0.0, 12.0, 0.0), Vector3(12.0, 0.0, 0.0), Vector3(0.0, 0.0, 12.0), Vector3(-0.62, 0.62, -0.48).normalized(), Cool.WHITE, 420.0, 40.0, 66.0, G.CRANE)
	# 둘째 랙 앞의 형광등 한 줄. 갓이 없어 빛이 넓고 옅게 퍼진다
	c.batten(Vector3(1306.0, 108.0, -46.0), 78.0, 92.0, Vector3(0.0, 0.80, -0.60), UP, {"group": G.FRONT, "inner": 60.0, "outer": 86.0})
	# 가운데 통로 끝의 등. 앞으로 기울어 통로를 따라 비춘다
	_in("end")
	c.highbay(FAR_LAMP, 40.0, 180.0, UP, {"group": G.HERO, "shine": 9.0})
	k.rect_light(FAR_LAMP + Vector3(0.0, 18.0, 6.0), Vector3(20.0, 0.0, 0.0), Vector3(0.0, 7.0, 0.0), Vector3(-0.016, 0.225, 0.974), Cool.WHITE, 17000.0, 13.0, 30.0, G.HERO)
	_in("near")
	c.fill(-200.0, 4800.0, 150.0, 0.40, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
	# 들어온 문 위의 등
	k.kind = Kit.LENS
	k.solid(Vector3(24.0, 486.0, -208.0), Vector3(27.0, 491.0, -184.0), Kit.M.LAMP, {"tint": Cool.TUBE, "b": Vector4(5.0, 0.0, 0.0, 0.0)}, {"sides": "r"})
	k.kind = Kit.SOLID
	k.rect_light(Vector3(33.0, 492.0, -196.0), Vector3(0.0, 0.0, 11.0), Vector3(2.4, 0.0, 0.0), Vector3(0.30, 0.95, 0.06), Cool.WHITE, 60.0, 66.0, 88.0, G.ENTRY)
