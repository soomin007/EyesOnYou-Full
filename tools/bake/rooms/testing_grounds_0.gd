extends RefCounted

# 실험 구역(2막). 두꺼운 콘크리트로 따로따로 지은 시험실 일곱이 큰 건물 속에 나란히 서 있고, 요원은 그 앞의 복도를 지난다. 시험실 사이의 좁은 골목으로 건물의 안쪽이 들여다보인다.
# 누군가 이곳을 지우다 말았다. 관측창에는 검은 칠을 밀었고, 벽에 적은 시험의 이름은 한 줄씩 덮었고, 배관과 계측선은 잘라 막았다. 번호만 남아 있다.
# 문의 봉인은 번호를 따라 두꺼워진다. 1번은 쇠막대, 2번은 용접한 강판 띠, 3번은 벽에 박은 형강, 4번은 문에 대고 부은 콘크리트다.
# 5번은 더 두껍게 부은 콘크리트에 형강까지 가로질렀고, 6번은 처음부터 금고처럼 지은 두 짝의 철문이다. 7번만 문이 열려 있고 무거운 것을 끌어낸 자국이 복도로 이어진다.
# 5번과 6번 사이의 골목은 넓다. 봉인하던 사람들이 쓰던 지게차와 남은 강판이 그대로 있다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsHazard)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.
# 주된 빛은 시험실에서 샌다. 1번은 덜 닫힌 문틈으로 한 줄, 3번은 칠하다 만 창으로 붓질의 모양 그대로, 7번은 열린 문으로 바닥 가득 나온다. 복도의 등은 거의 꺼져 있다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const Seal: GDScript = preload("res://tools/bake/parts/Seal.gd")

const NAME: String = "testing_grounds_0"
const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const BACK: float = -296.0          # 복도 바닥의 뒤 끝. 가장 물러난 시험실의 앞면보다 조금 뒤다
const DEEP: float = -1120.0         # 건물 안쪽 끝 벽의 앞면
const UP: float = -300.0            # 짓는 가장 높은 곳
const ROOF: float = -128.0          # 건물 천장의 아랫면
const LEFT: float = 20.0            # 들어온 문이 난 벽의 오른쪽 면
const SIDE: float = 5312.0          # 나가는 문이 난 벽의 왼쪽 면
const SKIN: float = 46.0            # 시험실 앞벽의 두께

# 시험실마다 [왼쪽, 오른쪽, 앞면의 z, 지붕의 높이, 콘크리트의 밝기, 거푸집 판의 너비, 배관을 막은 판의 x]
const BAYS: Array = [[20.0, 748.0, -250.0, 104.0, 0.90, 236.0, 380.0], [872.0, 1404.0, -292.0, 86.0, 0.84, 178.0, 1290.0], [1404.0, 1916.0, -236.0, 112.0, 0.94, 256.0, 1786.0], [2044.0, 2660.0, -268.0, 94.0, 0.82, 204.0, 2344.0],
	[2790.0, 3560.0, -240.0, 110.0, 0.88, 218.0, 2872.0], [3800.0, 4760.0, -286.0, 82.0, 0.80, 262.0, 4702.0], [4890.0, 5540.0, -250.0, 104.0, 0.92, 228.0, 0.0]]
# 문마다 [구멍의 왼쪽, 오른쪽, 윗끝, 문짝의 왼쪽, 오른쪽, 레일의 왼쪽, 오른쪽]
const DOORS: Array = [[132.0, 262.0, 412.0, 118.0, 256.0, 100.0, 306.0], [1212.0, 1342.0, 408.0, 1200.0, 1354.0, 1182.0, 1392.0], [1720.0, 1846.0, 408.0, 1708.0, 1858.0, 1692.0, 1898.0], [2100.0, 2240.0, 404.0, 2088.0, 2252.0, 2064.0, 2300.0],
	[3274.0, 3426.0, 404.0, 3262.0, 3438.0, 3240.0, 3484.0], [4303.0, 4537.0, 372.0, 4303.0, 4537.0, 0.0, 0.0], [5130.0, 5280.0, 400.0, 4958.0, 5122.0, 4938.0, 5304.0]]
const ALLEYS: Array = [Vector2(748.0, 872.0), Vector2(1916.0, 2044.0), Vector2(2660.0, 2790.0), Vector2(3560.0, 3800.0), Vector2(4760.0, 4890.0)]      # 시험실 사이의 골목
const PANES: Array = [Rect2(432.0, 310.0, 262.0, 136.0), Rect2(906.0, 292.0, 230.0, 136.0), Rect2(1436.0, 306.0, 232.0, 168.0), Rect2(2368.0, 314.0, 238.0, 130.0), Rect2(2968.0, 296.0, 232.0, 106.0), Rect2(3936.0, 306.0, 246.0, 134.0)]      # 관측창
const LAB: Vector2 = Vector2(1414.0, 1882.0)      # 3번 시험실 속의 두 옆벽
const LAB_BACK: float = -700.0
const CELL: Vector2 = Vector2(4950.0, 5538.0)     # 7번 시험실 속의 두 옆벽
const CELL_BACK: float = -760.0
const BENCH: Vector3 = Vector3(1604.0, 474.0, -470.0)      # 실험대 윗면의 가운데

const TRAIL: Array = [Vector2(5246.0, -500.0), Vector2(5230.0, -400.0), Vector2(5212.0, -300.0), Vector2(5204.0, -220.0), Vector2(5210.0, -164.0), Vector2(5236.0, -122.0), Vector2(5280.0, -98.0), Vector2(5340.0, -88.0), Vector2(5430.0, -84.0)]      # 끌려 나간 것이 지나간 (x, z)

# 빛 묶음(비트)
enum G { LAB = 1, SLIT = 2, CELL = 4, TUBE = 8, HALL = 16, DOOR = 64, LOW = 128, FILL = 256, ENTRY = 512 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_testing_grounds", 0)
var gy: float = MapData.ground_y(map)
var placed: Array = []
var ground: int = -1
var bay: Array = []            # 시험실마다의 덩어리 번호

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.LOW | G.HALL,
		"fog": 0.00046, "fog_g": 0.42, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"hall": {"scale": 1.1, "spp": 80, "far": 4000.0, "together": 0.006},
		"mid": {"scale": 1.45, "spp": 96, "far": 4000.0},
		"near": {"scale": 1.06, "spp": 72},
		"low": {"scale": 0.95, "spp": 64},
	}

const SPILL: Vector3 = Vector3(1606.0, 236.0, -372.0)      # 3번 시험실의 창 바로 뒤, 천장에 붙은 등

func beams() -> Array:
	return [
		# 칠하다 만 창으로 새는 빛. 붓질 사이마다 갈라져 복도 바닥으로 내려온다
		{"name": "streak", "from": SPILL + Vector3(0.0, 10.0, 6.0), "to": Vector3(SPILL.x - 6.0, gy, -70.0), "wide": 22.0, "fog": 0.0011, "fog_lights": G.LAB, "behind": -300.0, "near": -40.0, "stop": -236.0, "eye": SPILL.x, "order": [[-236.0, 1.0]], "soft": [6.0, 200.0, 30.0]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Seal.new(kit)
	_in("near")
	ground = p.ground(map, BACK, EDGE, {"drain": false, "top": {"b": Vector4(196.0, 0.22, 0.0, 0.0)}})
	_hall()
	_bays()
	_alleys()
	_first()
	_lab()
	_cell()
	_in("near")
	_doors()
	_fifth()
	_sixth()
	_panes()
	_ducts()
	_decks()
	_exit()
	_names()
	_stains()
	_lights()
	c.severed(map, G.LOW, G.FILL, [[196.0, true], [1254.0, true], [1772.0, true], [2168.0, true], [3350.0, true], [4420.0, true], [5196.0, false]],
		{"piers": [60.0, 640.0, 960.0, 1590.0, 2010.0, 2700.0, 3140.0, 3610.0, 3990.0, 4230.0, 4830.0, 5400.0], "lamps": [[268.0, 46.0], [1172.0, 40.0], [1846.0, 60.0], [2250.0, 34.0], [2920.0, 42.0], [3470.0, 58.0], [3850.0, 30.0], [4330.0, 50.0], [4700.0, 36.0], [5110.0, 64.0]]})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 0.95, side: float = 124.0, seed_: int = 37) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(side, 124.0, 0.9, 0.6), "wear": 0.6, "r": 1.2, "seed": seed_}

func _skin(i: int) -> Dictionary:
	return _conc(float(BAYS[i][4]), float(BAYS[i][5]), 61 + i * 7)

# ── 건물의 껍데기 ──────────────────────────────────────────

func _hall() -> void:
	# 왼쪽 끝 벽과, 요원이 들어온 철문
	k.solid(Vector3(-400.0, UP, DEEP), Vector3(LEFT, gy, -60.0), Kit.M.CONCRETE, _conc(0.80, 160.0, 33), {"sides": "r", "hollow": true})
	k.solid(Vector3(LEFT, gy - 94.0, -206.0), Vector3(LEFT + 4.0, gy, -154.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.5, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(LEFT + 4.0, gy - 88.0, -201.0), Vector3(LEFT + 6.0, gy - 2.0, -159.0), Kit.M.PAINT, {"tint": Cool.PANEL * 1.1, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4}, {"sides": "r"})
	_in("hall")
	# 건물 안쪽의 벽. 시험실의 지붕 위로만 보이고, 골목의 끝은 _alleys 가 짓는다
	k.block(Vector3(LEFT, UP, DEEP - 40.0), Vector3(5800.0, 150.0, DEEP), Kit.M.CONCRETE, _conc(0.62, 300.0, 35))
	k.solid(Vector3(-400.0, UP, DEEP), Vector3(5800.0, ROOF, EDGE), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.42, "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": false}, {"sides": "b"})
	for z in [-430.0, -800.0]:
		c.steel(Vector3(LEFT, ROOF + 17.0, float(z)), Vector3(5800.0, ROOF + 17.0, float(z)), 17.0, 9.0, Cool.MACHINE)
	_in("near")

# ── 시험실 일곱 ────────────────────────────────────────────

func _bays() -> void:
	for i in BAYS.size():
		var e: Array = BAYS[i]
		var x0: float = float(e[0])
		var x1: float = float(e[1])
		var f: float = float(e[2])
		var top: float = float(e[3])
		var skin: Dictionary = _skin(i)
		var gaps: Array = []
		if i == 2:
			gaps = [PANES[2]]
		if i == 0 or i == 6:
			gaps = [Rect2(float(DOORS[i][0]), float(DOORS[i][2]), float(DOORS[i][1]) - float(DOORS[i][0]), gy - float(DOORS[i][2]))]
		var m: int = c.wall_with(x0, x1, top, gy, f, Kit.M.CONCRETE, skin, gaps, SKIN)
		k.masses[m]["sides"] = ""
		bay.append(m)
		k.reopen(m)
		k.block(Vector3(x0, top, DEEP), Vector3(x1, top + 26.0, f - SKIN), Kit.M.CONCRETE, skin)      # 지붕
		if i != 0:
			k.block(Vector3(x0, top + 26.0, DEEP if i != 2 else -300.0), Vector3(x0 + 34.0, gy, f - SKIN), Kit.M.CONCRETE, skin)
		if i != 1:
			k.block(Vector3(x1 - 34.0, top + 26.0, DEEP), Vector3(x1, gy, f - SKIN), Kit.M.CONCRETE, skin)
		k.close()
		k.face(m, "t", Vector3(x0, top, DEEP), Vector3(x1, top + 26.0, f))
		if i != 0:
			k.face(m, "l", Vector3(x0, top, DEEP if i != 2 else -300.0), Vector3(x0 + 34.0, gy, f), {"tol": 15.0})
		if i == 1:      # 이웃한 3번 시험실의 지붕보다 높은 만큼만 옆이 드러난다
			k.face(m, "r", Vector3(x1 - 34.0, top, DEEP), Vector3(x1, top + 26.0, f))
		elif i != 6:
			k.face(m, "r", Vector3(x1 - 34.0, top, DEEP), Vector3(x1, gy, f), {"tol": 15.0})
		# 지붕 끝의 턱. 앞으로 조금 나와 벽에 그늘을 드리운다
		k.solid(Vector3(x0 - (0.0 if i == 0 else 5.0), top - 13.0, f - 70.0), Vector3(x1 + (5.0 if i != 1 else 0.0), top + 6.0, f + 9.0), Kit.M.CONCRETE, _conc(float(e[4]) * 0.92, 1000.0, 90 + i), {"sides": "lrt"})
		for g in gaps:      # 뚫린 데의 두 옆면과 아랫면
			var h: Rect2 = g
			k.face(m, "r", Vector3(h.position.x - 34.0, h.position.y, f - SKIN), Vector3(h.position.x, h.end.y, f))
			k.face(m, "l", Vector3(h.end.x, h.position.y, f - SKIN), Vector3(h.end.x + 34.0, h.end.y, f))
			if h.end.y < gy - 1.0:
				k.face(m, "t", Vector3(h.position.x, h.end.y, f - SKIN), Vector3(h.end.x, h.end.y + 30.0, f))

# ── 골목 ──────────────────────────────────────────────────

func _alleys() -> void:
	for i in ALLEYS.size():
		var a: Vector2 = ALLEYS[i]
		_in("hall")
		k.solid(Vector3(a.x - 30.0, gy - 0.3, DEEP), Vector3(a.y + 30.0, gy + 30.0, BACK + 6.0), Kit.M.FLOOR, {"tint": Parts.CONC * 1.0, "b": Vector4(196.0, 0.34, 0.0, 0.0), "wear": 0.7, "r": 0.0}, {"sides": "t", "look": "floor", "with": ground})
		k.block(Vector3(a.x - 30.0, 150.0, DEEP - 40.0), Vector3(a.y + 30.0, gy, DEEP), Kit.M.CONCRETE, _conc(0.70, 300.0, 35))
		_in("near")
	var pipe: Color = Cool.SHEET * 0.46
	# 첫 골목. 왼쪽 벽을 타고 온 관 셋이 어귀에 선 관에 물린다. 끝에는 옆 통로로 나가는 철문이 있다
	k.reopen(int(bay[0]))
	for j in 3:
		var y: float = 344.0 + 21.0 * float(j)
		var z: float = -330.0 - 21.0 * float(2 - j)
		c.rod(Vector3(756.0, y, DEEP), Vector3(756.0, y, z), 5.0, pipe, Kit.M.PAINT, {"wear": 0.3})
	for z in [-420.0, -610.0, -860.0]:
		p.plate(Vector3(748.0, 334.0, float(z) - 3.0), Vector3(763.0, 396.0, float(z) + 3.0), Cool.MACHINE * 1.3, 0.5)
	k.close()
	for j in 3:      # 바닥에서 천장까지 선 관. 옆벽의 그림에 담으면 정면에서 사라지므로 따로 담는다
		var z: float = -330.0 - 21.0 * float(2 - j)
		k.card(z + 3.0)
		c.rod(Vector3(756.0, ROOF, z), Vector3(756.0, gy - 1.0, z), 5.0, pipe, Kit.M.PAINT, {"wear": 0.3})
		k.uncard()
	_in("hall")
	k.card(DEEP + 3.0)
	k.block(Vector3(786.0, gy - 96.0, DEEP), Vector3(842.0, gy, DEEP + 3.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.6, "wear": 0.4, "r": 0.6})
	k.block(Vector3(791.0, gy - 90.0, DEEP + 2.0), Vector3(837.0, gy - 2.0, DEEP + 4.0), Kit.M.PAINT, {"tint": Cool.PANEL * 1.2, "wear": 0.4, "r": 0.4})
	k.uncard()
	_in("near")
	# 둘째 골목. 오른쪽 벽의 관 둘이 어귀에 선 관에 물린다
	k.reopen(int(bay[3]))
	for j in 2:
		var y: float = 262.0 + 26.0 * float(j)
		var z: float = -352.0 - 24.0 * float(1 - j)
		c.rod(Vector3(2036.0, y, DEEP), Vector3(2036.0, y, z), 6.4, pipe, Kit.M.PAINT, {"wear": 0.3})
	for z in [-470.0, -720.0]:
		p.plate(Vector3(2027.0, 252.0, float(z) - 3.0), Vector3(2044.0, 300.0, float(z) + 3.0), Cool.MACHINE * 1.3, 0.5)
	k.close()
	for j in 2:
		var z: float = -352.0 - 24.0 * float(1 - j)
		k.card(z + 4.0)
		c.rod(Vector3(2036.0, ROOF, z), Vector3(2036.0, gy - 1.0, z), 6.4, pipe, Kit.M.PAINT, {"wear": 0.3})
		k.uncard()
	_wide_alley()
	# 끝의 골목. 천장에서 내려온 굵은 관 하나가 7번의 옆벽으로 들어간다
	k.card(-470.0)
	c.rod(Vector3(4862.0, ROOF, -480.0), Vector3(4862.0, gy, -480.0), 13.0, pipe, Kit.M.PAINT, {"wear": 0.3})
	for y in [300.0, 470.0]:
		c.rod(Vector3(4862.0, float(y) - 5.0, -480.0), Vector3(4862.0, float(y) + 5.0, -480.0), 17.0, pipe * 1.2, Kit.M.PAINT, {"wear": 0.4})
	k.uncard()

# 넷째 골목. 봉인하던 사람들이 쓰던 지게차가 서 있고, 쓰고 남은 강판과 형강이 옆에 쌓여 있다. 끝에는 짐이 드나들던 넓은 문이 닫혀 있다
func _wide_alley() -> void:
	_in("hall")
	k.card(DEEP + 3.0)
	k.block(Vector3(3606.0, gy - 170.0, DEEP), Vector3(3754.0, gy, DEEP + 3.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.6, "wear": 0.4, "r": 0.6})
	for i in 7:
		k.block(Vector3(3614.0, gy - 162.0 + 23.0 * float(i), DEEP + 2.0), Vector3(3746.0, gy - 141.0 + 23.0 * float(i), DEEP + 5.0), Kit.M.PAINT, {"tint": Cool.PANEL * 1.3, "wear": 0.4, "r": 0.8})
	k.uncard()
	_in("near")
	c.forklift(3708.0, gy, -520.0, -1.0, {"tint": Cool.MACHINE * 2.0})
	# 받침목 위에 쌓은 강판과, 벽에 기대 둔 형강
	for x in [3584.0, 3640.0]:
		p.chunk(Vector3(float(x) - 4.0, gy - 8.0, -470.0), Vector3(float(x) + 4.0, gy - 0.4, -384.0), Color(0.10, 0.082, 0.060), 0.6, 1.0, "lrt")
	for i in 5:
		k.solid(Vector3(3572.0 + 3.0 * float(i % 3), gy - 12.4 - 4.4 * float(i), -466.0 + 5.0 * float(i % 2)), Vector3(3652.0 - 4.0 * float(i % 2), gy - 8.2 - 4.4 * float(i), -388.0), Kit.M.PAINT, {"tint": Seal.IRON * [1.1, 1.4, 1.2, 1.5, 1.3][i], "wear": 0.6, "r": 0.4, "b": Vector4(1.0, 0.0, 0.0, 1.0)}, {"sides": "lrt"})
	c.steel(Vector3(3775.0, gy - 2.0, -330.0), Vector3(3790.0, 404.0, -338.0), 8.0, 9.0, Seal.IRON * 1.4, 0.5)
	c.steel(Vector3(3758.0, gy - 2.0, -346.0), Vector3(3788.0, 432.0, -350.0), 8.0, 9.0, Seal.IRON * 1.2, 0.5)

# ── 1번 시험실. 문틈으로 빛만 새어 나온다 ───────────────────────────

func _first() -> void:
	var f: float = float(BAYS[0][2]) - SKIN
	_in("mid")
	k.block(Vector3(80.0, 380.0, f - 170.0), Vector3(340.0, gy, f - 150.0), Kit.M.PLAIN, {"tint": Color(0.32, 0.35, 0.33), "takes": false})
	k.solid(Vector3(80.0, gy - 0.3, f - 152.0), Vector3(340.0, gy + 30.0, BACK + 6.0), Kit.M.FLOOR, {"tint": Parts.CONC, "b": Vector4(1000.0, 0.1, 0.0, 0.0), "wear": 0.5, "r": 0.0}, {"sides": "t", "look": "floor", "with": ground})
	k.unseen()
	for e in [[Vector3(60.0, 370.0, f - 170.0), Vector3(80.0, gy, f)], [Vector3(340.0, 370.0, f - 170.0), Vector3(360.0, gy, f)], [Vector3(60.0, 360.0, f - 170.0), Vector3(360.0, 380.0, f)]]:
		k.block(e[0], e[1], Kit.M.PLAIN, {"tint": Color(0.20, 0.22, 0.21), "takes": false})
	k.unfold()
	_in("near")

# ── 3번 시험실. 칠하다 만 창으로 보이는 실험대 ───────────────────────

func _lab() -> void:
	const WALL: Color = Color(0.300, 0.335, 0.312)
	var f: float = float(BAYS[2][2]) - SKIN
	_in("mid")
	k.block(Vector3(LAB.x - 40.0, 200.0, LAB_BACK - 40.0), Vector3(LAB.y + 40.0, gy, LAB_BACK), Kit.M.PLAIN, {"tint": WALL, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": 71})
	k.solid(Vector3(LAB.x - 4.0, 200.0, LAB_BACK), Vector3(LAB.x, gy, f), Kit.M.PLAIN, {"tint": WALL * 0.9, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": 72}, {"sides": "r"})
	k.solid(Vector3(LAB.y, 200.0, LAB_BACK), Vector3(LAB.y + 4.0, gy, f), Kit.M.PLAIN, {"tint": WALL * 0.9, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": 73}, {"sides": "l"})
	k.unseen()
	k.block(Vector3(LAB.x, gy - 2.0, LAB_BACK), Vector3(LAB.y, gy - 0.6, f), Kit.M.PLAIN, {"tint": Color(0.16, 0.17, 0.165), "takes": false})      # 복도의 바닥보다 위에 얇게 깐다. 바닥을 품게 두면 벽 밑으로 이어진 바닥이 시험실의 등을 받아 벽의 발치에 밝은 줄이 샌다
	k.block(Vector3(LAB.x, 190.0, LAB_BACK), Vector3(LAB.y, 226.0, f), Kit.M.PLAIN, {"tint": Color(0.20, 0.22, 0.21), "takes": false})
	k.unfold()
	_bench()

# 실험대. 총알 자국이 난 방패 한 장이 죔틀에 물려 있고, 그 앞으로 관절 팔이 내려와 있다. 팔 끝은 비어 있다
func _bench() -> void:
	var x: float = BENCH.x
	var y: float = BENCH.y
	var z: float = BENCH.z
	var iron: Color = Cool.MACHINE * 1.1
	k.solid(Vector3(x - 84.0, y, z - 46.0), Vector3(x + 84.0, y + 13.0, z + 36.0), Kit.M.PAINT, {"tint": Cool.SHEET * 0.26, "wear": 0.5, "r": 1.2, "b": Vector4(0.6, 0.0, 0.0, 1.0), "takes": true}, {"sides": "lrt"})
	k.solid(Vector3(x - 60.0, y + 13.0, z - 34.0), Vector3(x + 60.0, gy, z + 22.0), Kit.M.PAINT, {"tint": iron, "wear": 0.5, "r": 1.0}, {"sides": "lr"})
	# 방패와 죔틀
	var sx: float = x + 44.0
	k.card(z)
	k.put(Kit.S.BOX, Vector3(sx, y - 41.0, z), Vector3(20.0, 38.0, 1.8), Kit.M.PAINT, {"rot": Vector3(0.0, 24.0, 0.0), "tint": Color(0.135, 0.156, 0.152), "wear": 0.72, "r": 6.0, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.put(Kit.S.BOX, Vector3(sx, y - 62.0, z + 1.6), Vector3(12.0, 4.4, 1.4), Kit.M.PLAIN, {"rot": Vector3(0.0, 24.0, 0.0), "tint": Color(0.012, 0.014, 0.014), "r": 1.0, "takes": false})
	for e in [[-6.0, -30.0], [3.0, -36.0], [8.0, -22.0], [-2.0, -14.0], [-10.0, -44.0], [11.0, -48.0]]:      # 맞은 자리
		c.disc(Vector3(sx + float(e[0]), y + float(e[1]), z + 3.4 - float(e[0]) * 0.44), 2.2, 0.8, Kit.M.PLAIN, {"tint": Color(0.014, 0.015, 0.015), "takes": false})
	for s in [-1.0, 1.0]:
		k.block(Vector3(sx + 22.0 * float(s) - 3.0, y - 26.0, z - 10.0), Vector3(sx + 22.0 * float(s) + 3.0, y, z + 6.0), Kit.M.PAINT, {"tint": iron * 1.2, "wear": 0.5, "r": 0.6})
	k.block(Vector3(sx - 30.0, y - 5.0, z - 12.0), Vector3(sx + 30.0, y, z + 10.0), Kit.M.PAINT, {"tint": iron, "wear": 0.5, "r": 0.6})
	k.uncard()
	# 천장에서 내려온 관절 팔
	k.card(z - 14.0)
	var tint: Color = Cool.SHEET * 0.52
	var a := Vector3(x - 66.0, 226.0, z - 14.0)
	var b := Vector3(x - 62.0, 344.0, z - 14.0)
	var e_ := Vector3(x - 18.0, 378.0, z - 14.0)
	var w := Vector3(x - 12.0, 418.0, z - 14.0)
	c.rod(a, b, 7.0, tint, Kit.M.PLAIN)
	c.rod(b, e_, 5.4, tint, Kit.M.PLAIN)
	c.rod(e_, w, 3.6, tint, Kit.M.PLAIN)
	for q in [[b, 10.5], [e_, 7.6]]:
		k.put(Kit.S.BALL, q[0] as Vector3, Vector3.ONE * float(q[1]), Kit.M.PLAIN, {"tint": iron * 1.3, "takes": false})
	for s in [-1.0, 1.0]:      # 빈 집게
		c.bar(w + Vector3(2.0 * float(s), -2.0, 0.0), w + Vector3(9.0 * float(s), 9.0, 0.0), 1.5, 2.0, iron * 1.2)
		c.bar(w + Vector3(9.0 * float(s), 8.0, 0.0), w + Vector3(4.0 * float(s), 21.0, 0.0), 1.5, 2.0, iron * 1.2)
	k.uncard()

# ── 7번 시험실. 비어 있다 ──────────────────────────────────

func _cell() -> void:
	const WALL: Color = Color(0.290, 0.322, 0.300)
	var f: float = float(BAYS[6][2]) - SKIN
	_in("mid")
	k.block(Vector3(CELL.x - 40.0, 300.0, CELL_BACK - 40.0), Vector3(CELL.y + 40.0, gy, CELL_BACK), Kit.M.CONCRETE, _conc(0.86, 190.0, 77))
	k.solid(Vector3(CELL.x - 4.0, 300.0, CELL_BACK), Vector3(CELL.x, gy, f), Kit.M.PLAIN, {"tint": WALL, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": 78}, {"sides": "r"})
	k.solid(Vector3(CELL.y, 300.0, CELL_BACK), Vector3(CELL.y + 4.0, gy, f), Kit.M.PLAIN, {"tint": WALL, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": 79}, {"sides": "l"})
	k.solid(Vector3(CELL.x - 20.0, gy - 0.3, CELL_BACK - 6.0), Vector3(CELL.y + 20.0, gy + 30.0, BACK + 6.0), Kit.M.FLOOR, {"tint": Parts.CONC * 1.08, "b": Vector4(196.0, 0.10, 0.0, 0.0), "wear": 0.7, "r": 0.0}, {"sides": "t", "look": "floor", "with": ground})
	var bed: int = k.masses.size() - 1
	k.unseen()
	k.block(Vector3(CELL.x, 290.0, CELL_BACK), Vector3(CELL.y, 326.0, f), Kit.M.PLAIN, {"tint": Color(0.20, 0.22, 0.21), "takes": false})
	k.unfold()
	# 바닥에 박은 낮은 받침과 비어 있는 죔쇠 넷. 여기 물려 있던 것은 끌려 나갔다
	var x: float = 5276.0
	var z: float = -556.0
	k.solid(Vector3(x - 62.0, gy - 15.0, z - 44.0), Vector3(x + 62.0, gy - Cool.SOLE, z + 44.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 0.8, "wear": 0.6, "r": 1.4, "b": Vector4(0.7, 0.0, 0.0, 1.0), "takes": true}, {"sides": "lrt"})
	k.mark(Kit.K.SOOT, Vector3(x - 8.0, 500.0, CELL_BACK), Vector2(96.0, 92.0), Kit.F.WALL, Color(0.020, 0.021, 0.020), 0.9)
	k.mark(Kit.K.CRACK, Vector3(x + 40.0, 470.0, CELL_BACK), Vector2(84.0, 40.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 24.0)
	c.dragged(TRAIL.slice(0, 3), 58.0, gy - 0.3, bed)
	for s in [-1.0, 1.0]:
		for q in [-30.0, 30.0]:
			var at := Vector3(x + 44.0 * float(s), gy - 15.0, z + float(q))
			k.card(at.z)
			k.block(at + Vector3(-5.0, -21.0, -4.0), at + Vector3(5.0, 0.0, 4.0), Kit.M.PAINT, {"tint": Seal.IRON * 0.8, "wear": 0.5, "r": 0.8})
			c.bar(at + Vector3(0.0, -19.0, 0.0), at + Vector3(-13.0 * float(s), -30.0, 0.0), 2.4, 3.0, Seal.IRON * 0.9)
			k.uncard()

# ── 문과 봉인 ──────────────────────────────────────────────

func _doors() -> void:
	for i in DOORS.size():
		if i == 5:      # 6번의 문은 _sixth 가 짓는다
			continue
		var e: Array = DOORS[i]
		var z: float = float(BAYS[i][2])
		var a: float = float(e[3])
		var b: float = float(e[4])
		var y0: float = float(e[2]) - 8.0
		var f: float = c.shield_door(a, b, y0, gy, z, Vector2(float(e[5]), float(e[6])), {"tint": Seal.LEAF * [1.0, 0.92, 1.04, 0.9, 0.96, 1.0, 1.1][i]})
		k.reopen(ground)      # 문짝의 밑을 잡아 주는 바닥의 홈
		k.block(Vector3(float(e[5]), gy - 0.5, z + 12.0), Vector3(float(e[6]), gy + 1.0, z + 28.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.033, 0.031), "takes": false})
		k.block(Vector3(float(e[5]), gy - 0.7, z + 11.0), Vector3(float(e[6]), gy + 1.0, z + 13.0), Kit.M.PLAIN, {"tint": Cool.SHEET * 0.5, "takes": false})
		k.block(Vector3(float(e[5]), gy - 0.7, z + 27.0), Vector3(float(e[6]), gy + 1.0, z + 29.0), Kit.M.PLAIN, {"tint": Cool.SHEET * 0.5, "takes": false})
		k.close()
		if i == 0:
			c.barred(a, b, 508.0, z, f)
		elif i == 1:
			c.strapped(a, b, [446.0, 506.0, 562.0], z, f)
		elif i == 2:
			c.braced(a, b, y0, gy, z, f)
		elif i == 3:
			c.plugged(a - 14.0, b + 14.0, y0 + 16.0, gy, z, Vector2(44.0, 128.0))

# 5번의 봉인. 문보다 훨씬 넓게 부은 콘크리트를 벽에 박은 형강 셋이 가로질러 누른다.
func _fifth() -> void:
	var z: float = float(BAYS[4][2])
	const A: float = 3232.0
	const B: float = 3468.0
	const TOP: float = 398.0
	c.plugged(A, B, TOP, gy, z, Vector2(52.0, 140.0))
	for y in [446.0, 502.0, 556.0]:
		var f: float = z + lerpf(52.0, 140.0, (float(y) - TOP) / (gy - TOP))
		# 콘크리트의 옆면을 넘어 뻗거나 바싹 다가가면 옆면의 그림과 엇갈려 형강이 끊겨 보인다. 그래서 옆면에서 26px 안에서 끝낸다
		c.steel(Vector3(A + 26.0, float(y), f + 13.0), Vector3(B - 26.0, float(y), f + 13.0), 11.0, 11.0, Seal.IRON * 1.35, 0.55)
	for x in [3292.0, 3408.0]:      # 형강 셋을 하나로 묶은 두꺼운 강판
		k.card(z + 162.0)
		k.put(Kit.S.BOX, Vector3(float(x), 502.0, z + 134.0), Vector3(9.0, 72.0, 2.0), Kit.M.PAINT, {"rot": Vector3(-21.0, 0.0, 0.0), "tint": Seal.IRON * 1.5, "wear": 0.6, "r": 0.5, "b": Vector4(1.0, 0.0, 0.0, 1.0), "takes": true})
		k.uncard()

# 6번의 문. 금고처럼 두꺼운 두 짝의 철문이고, 가운데의 바퀴를 돌리면 빗장 여섯이 문틀 속으로 들어간다. 감시 카메라 둘이 문을 본다.
func _sixth() -> void:
	var z: float = float(BAYS[5][2])
	const X: float = 4420.0
	const Y0: float = 372.0
	var frame: Dictionary = {"tint": Cool.MACHINE * 1.25, "wear": 0.4, "r": 1.6, "b": Vector4(0.6, 0.0, 0.0, 1.0), "takes": true}
	for s in [-1.0, 1.0]:
		k.solid(Vector3(X + (131.0 if float(s) > 0.0 else -145.0), Y0, z), Vector3(X + (145.0 if float(s) > 0.0 else -131.0), gy, z + 40.0), Kit.M.PAINT, frame, {"sides": "lr"})
	k.solid(Vector3(X - 145.0, Y0 - 28.0, z), Vector3(X + 145.0, Y0, z + 40.0), Kit.M.PAINT, frame, {"sides": "lrtb"})
	k.card(z + 42.0)
	for i in 9:      # 문틀을 벽에 박은 굵은 볼트
		c.disc(Vector3(X - 128.0 + 32.0 * float(i), Y0 - 14.0, z + 41.0), 4.0, 2.0, Kit.M.PAINT, {"tint": Seal.IRON * 1.5, "wear": 0.6})
	k.uncard()
	var f: float = z + 27.0
	for s in [-1.0, 1.0]:
		var a: float = X + (1.5 if float(s) > 0.0 else -131.0)
		var b: float = X + (131.0 if float(s) > 0.0 else -1.5)
		k.mass(Vector3(a, Y0, z), Vector3(b, gy - 3.0, f), {"sides": ""})
		k.block(Vector3(a, Y0, z), Vector3(b, gy - 3.0, f - 3.0), Kit.M.PAINT, {"tint": Seal.LEAF * 0.96, "wear": 0.34, "r": 1.4, "b": Vector4(0.5, 0.0, 0.0, 1.0), "takes": true, "seed": 51 + int(s)})
		for e in [[a, b, Y0, Y0 + 15.0], [a, b, gy - 20.0, gy - 3.0], [a, a + 13.0, Y0, gy - 3.0], [b - 13.0, b, Y0, gy - 3.0]]:
			k.block(Vector3(float(e[0]), float(e[2]), f - 4.0), Vector3(float(e[1]), float(e[3]), f), Kit.M.PAINT, {"tint": Seal.LEAF * 0.78, "wear": 0.45, "r": 0.5, "b": Vector4(0.6, 0.0, 0.0, 1.0), "takes": true, "seed": 43})
		k.close()
		k.card(f + 16.0)
		for y in [424.0, 486.0, 548.0]:      # 빗장과 그것을 잡아 주는 쇠
			c.rod(Vector3(X + 20.0 * float(s), float(y), f + 8.0), Vector3(X + 143.0 * float(s), float(y), f + 8.0), 6.4, Cool.SHEET * 0.56, Kit.M.PAINT, {"wear": 0.5})
			for q in [44.0, 100.0]:
				p.plate(Vector3(X + float(q) * float(s) - 7.0, float(y) - 11.0, f), Vector3(X + float(q) * float(s) + 7.0, float(y) + 11.0, f + 16.0), Cool.MACHINE * 1.5, 0.5)
		k.uncard()
	# 가운데의 바퀴
	k.card(f + 34.0)
	c.disc(Vector3(X, 486.0, f + 15.0), 27.0, 9.0, Kit.M.PAINT, {"tint": Cool.MACHINE * 1.4, "wear": 0.5})
	k.put(Kit.S.TUBE, Vector3(X, 486.0, f + 32.0), Vector3(39.0, 3.0, 39.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Cool.SHEET * 0.62, "wear": 0.55, "a": Vector4(5.0, 0.0, 0.0, 0.0)})
	for t in [12.0, 72.0, 132.0]:
		k.put(Kit.S.BOX, Vector3(X, 486.0, f + 31.0), Vector3(36.0, 2.6, 1.8), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, float(t)), "tint": Cool.SHEET * 0.56, "wear": 0.55})
	c.disc(Vector3(X, 486.0, f + 33.0), 8.0, 4.0, Kit.M.PAINT, {"tint": Cool.SHEET * 0.5, "wear": 0.5})
	k.uncard()
	# 안쪽의 압력을 재던 계기 둘과 거기서 벽으로 들어가는 관
	k.card(z + 9.0)
	p.plate(Vector3(4584.0, 420.0, z), Vector3(4634.0, 506.0, z + 7.0), Cool.MACHINE * 1.3, 0.4)
	c.gauge(Vector3(4609.0, 442.0, z + 8.0), 15.0, -118.0)
	c.gauge(Vector3(4609.0, 480.0, z + 8.0), 15.0, -118.0)
	c.rod(Vector3(4609.0, 506.0, z + 6.0), Vector3(4609.0, 566.0, z + 6.0), 3.0, Cool.SHEET * 0.5, Kit.M.PAINT, {"wear": 0.4})
	c.disc(Vector3(4609.0, 566.0, z + 5.0), 8.0, 4.0, Kit.M.PAINT, {"tint": Cool.MACHINE * 1.2, "wear": 0.5})
	k.uncard()
	c.cctv(Vector3(4240.0, 326.0, z + 9.0), 1.0)
	c.cctv(Vector3(4600.0, 326.0, z + 9.0), -1.0)
	_frame_of_straps(4694.0, z)

# 사람을 세워 묶던 시험대. 2.5 m 의 판에 굵은 띠 넷이 달렸고, 둘은 안쪽에서 뜯겨 늘어져 있다.
func _frame_of_straps(x: float, wall: float) -> void:
	var z: float = wall + 46.0
	const STRAP: Color = Color(0.150, 0.122, 0.080)
	const HIGH: float = 158.0
	k.card(z + 14.0)
	for s in [-1.0, 1.0]:      # 양옆의 기둥과 바닥에 볼트로 박은 발, 뒤로 버틴 다리
		c.bar(Vector3(x + 35.0 * float(s), gy - 1.0, z + 2.0), Vector3(x + 35.0 * float(s), gy - HIGH, z - 8.0), 4.4, 4.4, Cool.SHEET * 0.62)
		c.bar(Vector3(x + 35.0 * float(s), gy - 1.0, z - 34.0), Vector3(x + 35.0 * float(s), gy - 96.0, z - 6.0), 3.0, 3.0, Cool.SHEET * 0.42)
		p.plate(Vector3(x + 35.0 * float(s) - 11.0, gy - 5.0, z - 38.0), Vector3(x + 35.0 * float(s) + 11.0, gy - 0.4, z + 14.0), Cool.SHEET * 0.5, 0.5)
	c.bar(Vector3(x - 37.0, gy - HIGH, z - 8.0), Vector3(x + 37.0, gy - HIGH, z - 8.0), 4.4, 4.4, Cool.SHEET * 0.62)
	c.bar(Vector3(x - 37.0, gy - 15.0, z + 1.0), Vector3(x + 37.0, gy - 15.0, z + 1.0), 3.6, 3.6, Cool.SHEET * 0.55)
	# 사람이 기대서는 긴 등판과 그 위의 머리 받침. 어깨와 허리와 발목 자리에 띠가 감겨 있다
	for e in [[142.0, 12.0, 10.0], [74.0, 25.0, 52.0]]:
		k.put(Kit.S.BOX, Vector3(x, gy - float(e[0]), z + 2.0), Vector3(float(e[1]), float(e[2]), 3.6), Kit.M.PLAIN, {"tint": Cool.SHEET * 0.80, "r": 3.0, "b": Vector4(0.45, 0.0, 0.0, 1.0), "takes": true, "seed": 91})
	for y in [110.0, 74.0, 36.0]:
		k.put(Kit.S.BOX, Vector3(x, gy - float(y), z + 8.0), Vector3(26.0, 3.6, 2.4), Kit.M.PLAIN, {"tint": STRAP * 0.8, "r": 0.8, "takes": false})
		p.plate(Vector3(x - 5.0, gy - float(y) - 5.0, z + 9.0), Vector3(x + 5.0, gy - float(y) + 5.0, z + 11.6), Cool.SHEET * 0.9, 0.5)
	k.uncard()

# ── 관측창 ─────────────────────────────────────────────────

func _panes() -> void:
	for i in PANES.size():
		var w: Rect2 = PANES[i]
		var z: float = float(BAYS[i][2])
		if i == 2:      # 칠하다 만 창. 왼쪽 위에서 시작해 반쯤 밀다가 그만두었다
			c.blackout(w, z - 8.0, {"open": true, "reach": [0.86, 0.74, 0.80, 0.58, 0.62, 0.40, 0.46, 0.30, 0.22, 0.34], "drips": 9})
			_frame(w, z)
			continue
		c.blackout(w, z + 1.0, {"glow": 0.80 if i == 0 else 0.0, "thin": 0.45 if i == 0 else 0.0})
		c.sash(w.position.x, w.end.x, w.position.y, w.end.y, z + 4.0, [lerpf(w.position.x, w.end.x, [0.62, 0.36, 0.0, 0.5, 0.44, 0.56][i])], [], {"wide": 8.0, "deep": 8.0})
	# 4번의 창은 칠한 위에 강판까지 덧대고 용접했다. 판이 조금 작아서 왼쪽에 칠한 유리가 남아 보인다
	_plated()
	var w4: Rect2 = PANES[3]
	var z4: float = float(BAYS[3][2]) + 8.0
	k.card(z4 + 3.0)
	k.put(Kit.S.BOX, Vector3(w4.get_center().x + 21.0, w4.get_center().y + 1.0, z4 + 2.0), Vector3(w4.size.x * 0.5 - 6.0, w4.size.y * 0.5 + 7.0, 1.4), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 1.1), "tint": Seal.IRON * 1.30, "wear": 0.58, "r": 0.5, "b": Vector4(1.0, 0.0, 0.0, 1.0), "takes": true, "seed": 33})
	for e in [[-0.9, -0.82], [0.9, -0.82], [-0.9, 0.86], [0.9, 0.86], [0.02, -0.86], [0.0, 0.88]]:
		c.disc(Vector3(w4.get_center().x + 21.0 + float(e[0]) * (w4.size.x * 0.5 - 6.0), w4.get_center().y + 1.0 + float(e[1]) * (w4.size.y * 0.5 + 7.0) + float(e[0]) * 2.0, z4 + 4.0), 3.0, 1.2, Kit.M.PAINT, {"tint": Seal.IRON * 0.9, "wear": 0.7})
	k.uncard()

# 5번과 6번의 창. 번호가 오를수록 덧댄 것이 두꺼워진다. 5번은 강판 한 장에 형강 하나, 6번은 겹쳐 댄 강판 세 장에 형강 둘이다
func _plated() -> void:
	for i in [4, 5]:
		var w: Rect2 = PANES[i]
		var z: float = float(BAYS[i][2]) + 8.0
		var many: int = 1 if int(i) == 4 else 3
		k.card(z + 4.0)
		for j in many:
			var half: float = w.size.x * 0.5 / float(many) + 7.0
			var x: float = w.position.x + w.size.x * (float(j) + 0.5) / float(many)
			k.put(Kit.S.BOX, Vector3(x, w.get_center().y + [0.0, -3.0, 4.0][j], z + 1.6 + 1.4 * float(j % 2)), Vector3(half, w.size.y * 0.5 + 9.0, 1.5), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, [-0.9, 0.7, -0.5][j]), "tint": Seal.IRON * [1.25, 1.45, 1.15][j], "wear": 0.58, "r": 0.5, "b": Vector4(1.0, 0.0, 0.0, 1.0), "takes": true, "seed": 61 + j * 5 + int(i)})
			for e in [[-0.86, -0.86], [0.86, -0.86], [-0.86, 0.86], [0.86, 0.86]]:
				c.disc(Vector3(x + float(e[0]) * half, w.get_center().y + float(e[1]) * (w.size.y * 0.5 + 9.0), z + 5.0), 3.0, 1.2, Kit.M.PAINT, {"tint": Seal.IRON * 0.9, "wear": 0.7})
		k.uncard()
		for t in ([0.5] if int(i) == 4 else [0.26, 0.76]):
			var y: float = w.position.y + w.size.y * float(t)
			c.steel(Vector3(w.position.x - 26.0, y, z + 15.0), Vector3(w.end.x + 26.0, y, z + 15.0), 9.0, 9.0, Seal.IRON * 1.3, 0.55)
			for x in [w.position.x - 17.0, w.end.x + 17.0]:
				p.chunk(Vector3(float(x) - 8.0, y - 8.0, z - 8.0), Vector3(float(x) + 8.0, y + 8.0, z + 5.0), Seal.IRON * 0.85, 0.6, 1.0, "lrt")

# 불 켜진 방으로 난 창의 틀. 벽에 덧댄 테와 구멍에 끼운 테를 따로 놓는다. 벽 속에 묻힌 면은 뒷방의 등을 그대로 받아 하얗게 구워지고, 그 빛이 틀의 가장자리로 새어 가는 줄이 된다
func _frame(w: Rect2, z: float) -> void:
	k.card(z + 3.0)
	var tint: Color = Cool.MACHINE * 1.1
	var a: Vector2 = w.position
	var b: Vector2 = w.end
	for e in [[a - Vector2(3.0, 3.0), Vector2(b.x + 3.0, a.y + 5.0)], [Vector2(a.x - 3.0, b.y - 5.0), b + Vector2(3.0, 3.0)], [Vector2(a.x - 3.0, a.y + 5.0), Vector2(a.x + 5.0, b.y - 5.0)], [Vector2(b.x - 5.0, a.y + 5.0), Vector2(b.x + 3.0, b.y - 5.0)]]:
		p.plate(Vector3((e[0] as Vector2).x, (e[0] as Vector2).y, z + 0.1), Vector3((e[1] as Vector2).x, (e[1] as Vector2).y, z + 3.0), tint, 0.3)
	for e in [[a, Vector2(b.x, a.y + 5.0)], [Vector2(a.x, b.y - 5.0), b], [Vector2(a.x, a.y + 5.0), Vector2(a.x + 5.0, b.y - 5.0)], [Vector2(b.x - 5.0, a.y + 5.0), Vector2(b.x, b.y - 5.0)]]:
		p.plate(Vector3((e[0] as Vector2).x + 0.2, (e[0] as Vector2).y + 0.2, z - 9.0), Vector3((e[1] as Vector2).x - 0.2, (e[1] as Vector2).y - 0.2, z + 0.6), tint, 0.3)
	k.uncard()

# ── 덕트 ──────────────────────────────────────────────────

func _ducts() -> void:
	const Y: float = 56.0
	const Z: float = -184.0
	const R: float = 30.0
	c.duct([Vector3(LEFT, Y, Z), Vector3(5046.0, Y, Z), Vector3(5046.0, 176.0, Z)], R, {"tint": Cool.SHEET * 0.72, "hang": [150.0, 612.0, 980.0, 1480.0, 1876.0, 2410.0, 2756.0, 3190.0, 3520.0, 3960.0, 4270.0, 4640.0, 4880.0], "top": ROOF, "wall0": true})
	c.intake_box(5046.0, 33.0, 172.0, 232.0, float(BAYS[6][2]), Z + 30.0, {"tint": Cool.SHEET * 0.66})
	for i in 6:
		c.blanked(float(BAYS[i][6]), 178.0, float(BAYS[i][2]), 23.0, Y + R, Z)

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	var at: Array[Vector3] = c.decks(map)
	c.balcony(at[0].x, at[0].y, at[0].z, gy, float(BAYS[0][2]))
	c.balcony(at[1].x, at[1].y, at[1].z, gy, float(BAYS[1][2]), 262.0)
	c.paint_tower(at[2].x, at[2].y, at[2].z, gy)
	c.stub_rack(at[3].x, at[3].y, at[3].z, gy, [[472.0, -74.0, 11.0], [468.0, -46.0, 7.0], [500.0, -58.0, 8.0]])
	c.balcony(at[4].x, at[4].y, at[4].z, gy, float(BAYS[3][2]))
	c.scissor(at[5].x, at[5].y, at[5].z, gy)      # 창에 강판을 댈 때 쓰던 가위식 작업대
	c.balcony(at[6].x, at[6].y, at[6].z, gy, float(BAYS[4][2]), 262.0)
	# 7번 시험실로 들어가는 배관의 선반. 이 관들만 살아 있어서 골목에서 나와 벽 속으로 들어간다
	c.arm_deck(at[7].x, at[7].y, at[7].z, [at[7].x + 26.0, at[7].y - 26.0], float(BAYS[6][2]), -74.0, 104.0)

func _exit() -> void:
	k.solid(Vector3(SIDE, UP, float(BAYS[6][2])), Vector3(SIDE + 6.0, gy, -16.0), Kit.M.CONCRETE, _conc(0.92, 150.0), {"sides": "l", "hollow": true})
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = ground
	dev.mount(map, NAME, -170.0, Kit.M.CONCRETE, _conc(0.92, 150.0))
	placed = dev.place(map, NAME)

# ── 번호와, 지운 이름 ────────────────────────────────────────

func _names() -> void:
	const PAINT_W: Color = Color(0.500, 0.540, 0.510)
	# 번호의 가운데 x, 지운 줄마다 [왼쪽, 오른쪽]
	for e in [[0, 172.0, [[222.0, 338.0], [222.0, 300.0], [222.0, 322.0]]], [1, 1226.0, [[1272.0, 1362.0], [1272.0, 1378.0], [1272.0, 1330.0]]], [2, 1744.0, [[1792.0, 1896.0], [1792.0, 1868.0]]],
			[3, 2126.0, [[2174.0, 2286.0], [2174.0, 2262.0], [2174.0, 2300.0]]],
			[4, 3284.0, [[3332.0, 3448.0], [3332.0, 3404.0], [3332.0, 3462.0]]], [5, 4326.0, [[4374.0, 4500.0], [4374.0, 4462.0]]], [6, 5158.0, [[5204.0, 5296.0], [5204.0, 5270.0]]]]:
		var i: int = int(e[0])
		var z: float = float(BAYS[i][2])
		var up: float = 28.0 if i == 5 else (10.0 if i == 4 else 0.0)      # 문틀이 높은 두 방의 번호는 그만큼 위에 적었다
		k.letters(str(i + 1), Vector3(float(e[1]), 316.0 - up, z), 88.0, Kit.F.WALL, PAINT_W, 0.84)
		for j in (e[2] as Array).size():
			var l: Array = e[2][j]
			c.censor(float(l[0]), float(l[1]), 286.0 - up + 28.0 * float(j), 17.0, z, [24.0, 0.0, 30.0][j])
	k.letters("zone", Vector3(552.0, 170.0, float(BAYS[0][2])), 50.0, Kit.F.WALL, PAINT_W, 0.80)
	# 관측창마다 붙은 이름. 칠하던 사람이 손을 멈춘 3번 창의 것만 남아 있다
	for i in PANES.size():
		var w: Rect2 = PANES[i]
		var at := Vector3(w.get_center().x, w.position.y - 26.0, float(BAYS[i][2]))
		if i == 2:
			k.letters("watch", at, 24.0, Kit.F.WALL, PAINT_W * 1.1, 0.88)
		else:
			c.censor(at.x - 30.0, at.x + 28.0, at.y, 18.0, at.z, 0.0)

# ── 얼룩 ──────────────────────────────────────────────────

func _stains() -> void:
	c.dragged(TRAIL.slice(2), 58.0, gy, ground)
	k.reopen(ground)      # 복도의 바닥판과 골목이나 시험실의 바닥판이 만나는 틈을 덮은 쇠판
	for e in ALLEYS + [Vector2(float(DOORS[6][0]), float(DOORS[6][1]))]:
		var x: Vector2 = e
		k.block(Vector3(x.x, gy - 0.8, BACK - 6.0), Vector3(x.y, gy + 1.0, BACK + 12.0), Kit.M.PLAIN, {"tint": Cool.SHEET * 0.12, "takes": false, "r": 0.0, "b": Vector4(0.0, 0.0, 0.0, 1.0)})
	k.close()
	const RUST: Color = Color(0.105, 0.072, 0.046)
	for i in 6:      # 막은 판에서 흘러내린 녹물
		k.mark(Kit.K.RUN, Vector3(float(BAYS[i][6]), 178.0 + 56.0, float(BAYS[i][2])), Vector2(20.0, 32.0 + 6.0 * float(i % 3)), Kit.F.WALL, RUST, 0.55, Vector4(4.0, 0.0, 0.0, 0.0))
	for e in [[1276.0, 604.0 - 40.0, 1, 80.0], [2470.0, 470.0, 3, 90.0], [3080.0, 452.0, 4, 84.0], [4060.0, 486.0, 5, 96.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), float(BAYS[int(e[2])][2])), Vector2(float(e[3]), 34.0), Kit.F.WALL, RUST, 0.4, Vector4(5.0, 0.0, 0.0, 0.0))
	for e in [[690.0, 0, 60.0], [902.0, 1, 44.0], [1880.0, 2, 40.0], [2626.0, 3, 50.0], [2830.0, 4, 40.0], [3870.0, 5, 56.0], [4742.0, 5, 30.0]]:
		k.mark(Kit.K.DAMP, Vector3(float(e[0]), gy - 34.0, float(BAYS[int(e[1])][2])), Vector2(float(e[2]), 36.0), Kit.F.WALL, Color.BLACK, 0.8)
	k.mark(Kit.K.CRACK, Vector3(2300.0, 236.0, float(BAYS[3][2])), Vector2(110.0, 46.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 32.0)
	k.mark(Kit.K.CRACK, Vector3(4080.0, 206.0, float(BAYS[5][2])), Vector2(120.0, 50.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 14.0)
	k.mark(Kit.K.CRACK, Vector3(340.0, 430.0, float(BAYS[0][2])), Vector2(80.0, 30.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 62.0)
	# 칠하던 사람이 두고 간 것. 통 둘과 장대에 끼운 롤러, 엎지른 칠
	var wall: float = float(BAYS[2][2])
	k.reopen(ground)
	for e in [[1492.0, -196.0, 40.0, 15.0], [1532.0, -180.0, 26.0, 9.0], [1462.0, -186.0, 13.0, 6.0]]:
		k.put(Kit.S.BALL, Vector3(float(e[0]), gy, float(e[1])), Vector3(float(e[2]), 0.8, float(e[3])), Kit.M.PLAIN, {"tint": Seal.TAR, "r": 0.2, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)})
	k.close()
	k.card(-204.0)
	for e in [[1476.0, -206.0, 9.0, 21.0], [1504.0, -200.0, 7.6, 17.0]]:
		c.post(float(e[0]), gy - float(e[3]), gy - 0.5, float(e[1]), float(e[2]), Cool.SHEET * 0.34, Kit.M.PAINT, {"wear": 0.5, "b": Vector4(0.5, 0.0, 0.0, 1.0)})
		c.post(float(e[0]), gy - float(e[3]) - 1.0, gy - float(e[3]) + 1.0, float(e[1]), float(e[2]) + 0.8, Seal.TAR, Kit.M.PLAIN)
	k.uncard()
	k.card(wall + 9.0)
	c.rod(Vector3(1689.0, gy - 1.0, wall + 16.0), Vector3(1677.0, 492.0, wall + 5.0), 1.5, Cool.SHEET * 0.7, Kit.M.PLAIN)
	c.rod(Vector3(1666.0, 488.0, wall + 5.0), Vector3(1687.0, 490.0, wall + 5.0), 4.2, Seal.TAR * 1.4, Kit.M.PLAIN)
	k.uncard()

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	c.fill(-200.0, 5700.0, 96.0, 0.25, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
	# 첫 시험실 속의 등. 덜 닫힌 문틈 6px 로만 나와 바닥에 가는 줄로 깔린다
	k.rect_light(Vector3(256.0, 476.0, float(BAYS[0][2]) - 176.0), Vector3(5.0, 0.0, 0.0), Vector3(0.0, 60.0, 0.0), Vector3(0.0, 0.22, 1.0), Cool.WHITE, 900.0, 60.0, 84.0, G.SLIT)
	# 3번 시험실. 실험대 위에 매단 등과, 창 바로 뒤의 천장등
	_in("mid")
	c.batten(Vector3(BENCH.x + 26.0, 328.0, BENCH.z + 56.0), 42.0, 100.0, Vector3(0.0, 1.0, 0.0), 226.0, {"group": G.LAB, "inner": 50.0, "outer": 80.0})
	k.rect_light(SPILL, Vector3(11.0, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 0.80, 0.60), Cool.WHITE, 4600.0, 40.0, 62.0, G.LAB)      # 작은 등이라 붓질의 가장자리가 바닥에 그대로 비친다
	# 7번 시험실
	k.rect_light(Vector3(5230.0, 334.0, -470.0), Vector3(110.0, 0.0, 0.0), Vector3(0.0, 0.0, 16.0), Vector3(-0.10, 0.80, 0.58), Cool.WHITE, 128.0, 62.0, 86.0, G.CELL)
	_in("near")
	# 복도의 형광등. 아홉 가운데 넷만 켜져 있다
	for e in [[586.0, 44.0], [1130.0, 0.0], [1838.0, 0.0], [2316.0, 50.0], [2850.0, 0.0], [3362.0, 48.0], [3930.0, 0.0], [4452.0, 54.0], [4960.0, 0.0]]:
		c.batten(Vector3(float(e[0]), 96.0, -112.0), 62.0, float(e[1]), Vector3(0.0, 0.90, -0.44), ROOF, {"group": G.TUBE, "inner": 56.0, "outer": 84.0})
	# 건물 안쪽의 높은 등. 시험실의 지붕 뒤에서 켜져 골목으로 빛이 내려온다
	_in("hall")
	for e in [[806.0, -760.0, 240.0], [1980.0, -900.0, 170.0], [2724.0, -700.0, 260.0], [3672.0, -800.0, 330.0], [4822.0, -760.0, 230.0]]:
		c.highbay(Vector3(float(e[0]), -52.0, float(e[1])), 22.0, float(e[2]), ROOF, {"group": G.HALL})
	_in("near")
	# 들어온 문 위의 등
	k.kind = Kit.LENS
	k.solid(Vector3(LEFT + 4.0, 486.0, -192.0), Vector3(LEFT + 7.0, 491.0, -168.0), Kit.M.LAMP, {"tint": Cool.TUBE, "b": Vector4(4.0, 0.0, 0.0, 0.0)}, {"sides": "r"})
	k.kind = Kit.SOLID
	k.rect_light(Vector3(LEFT + 13.0, 492.0, -180.0), Vector3(0.0, 0.0, 11.0), Vector3(2.4, 0.0, 0.0), Vector3(0.30, 0.95, 0.06), Cool.WHITE, 150.0, 66.0, 88.0, G.ENTRY)
