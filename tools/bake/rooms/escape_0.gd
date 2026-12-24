extends RefCounted

# 비상 탈출로(5막, 이야기 모드의 마지막 방). 핵심부를 돌아 산 밖으로 나가는 둥근 갱도다.
# 벽에는 출구까지 남은 거리가 25m 마다 적혀 있다. 숫자마다 바닥에 유도등이 하나씩 박혀 있어서, 어두운 굴에 숫자만 차례로 떠오른다.
# 숫자의 자리는 실제 거리와 맞는다. 1m 가 32px 이고, 문 뒤의 계단까지 친 바깥이 x 3800 이므로 100 은 x 600 에 있다.
#
# 숫자 사이의 점검창으로는 지나온 핵심부의 외벽이 보인다. 첫 창에는 외벽이 가득 차 있고, 둘째 창에서는 끝이 휘어 물러난다.
# 25 를 지나면 산 밖으로 뚫린 옆 갱도에서 푸른 밤공기가 들어온다. 이 방에서 코어 백이 아닌 빛은 이것과 나가는 문뿐이다.
#     python tools/bake/bake.py shoot escape_0 --res 0.5 --spp 0.12
#     python tools/bake/bake.py view escape_0 <그림.jpg> --cam "640,440;1500,440;2360,440;3160,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Watch: GDScript = preload("res://tools/bake/parts/Watch.gd")
const Seal: GDScript = preload("res://tools/bake/parts/Seal.gd")
const Exit: GDScript = preload("res://tools/bake/parts/Exit.gd")

const ROOM: String = "escape_0"
const LEFT: float = -320.0
const RIGHT: float = 4120.0
const GROUND: float = 600.0
const EDGE: float = 9.0
const BACK: float = -150.0          # 갱도의 벽
const CROWN: float = 130.0          # 천장에서 가장 높은 자리
const BEND: float = 158.0           # 벽이 천장으로 굽는 반지름. 굽은 천장이 단면(z 8)에서 끝난다
const SPRING: float = 288.0         # 벽이 굽기 시작하는 높이
const COATED: float = 424.0         # 벽의 발치를 두른 짙은 칠의 윗선
const CORBEL: float = 306.0         # 천장의 테가 내려와 얹히는 까치발의 윗면
const RIBS: Array = [322.0, 838.0, 1176.0, 1946.0, 2436.0, 2770.0]      # 천장의 테. 벽에서 내민 까치발에 얹혀 있어 발판 뒤까지 내려오지 않는다

# 숫자 [글자, x, 등의 x, 세기, 빛 묶음]
const MARKS: Array = [["m100", 600.0, 606.0, 1.0, 1], ["m75", 1400.0, 1392.0, 0.55, 2], ["m50", 2200.0, 2210.0, 0.9, 4], ["m25", 3000.0, 2992.0, 0.6, 1]]
const LAMP: float = -74.0                               # 유도등이 박힌 깊이. 벽에서 떨어져 있어야 숫자가 고르게 밝고, 달리는 자리의 뒤는 어둡게 남는다
const PANE_A := Rect2(908.0, 298.0, 184.0, 100.0)       # 점검창 둘
const PANE_B := Rect2(1736.0, 306.0, 136.0, 86.0)
const ADIT := Vector3(3360.0, 92.0, 180.0)              # 바깥으로 난 옆 갱도의 가운데 x, 아치의 반지름, 곧은 부분의 높이
const MOUTH: float = -470.0                             # 옆 갱도가 산 밖으로 열리는 깊이

# 빛 묶음(비트)
enum G { ONE = 1, TWO = 2, THREE = 4, HULL = 8, OUT = 16, DOOR = 32, FILL = 64, FOUR = 128 }

var k: RefCounted = null
var p: RefCounted = null
var e: RefCounted = null
var wt: RefCounted = null
var sl: RefCounted = null
var map: Dictionary = MapData.room("route_escape", 0)
var D: Array[Vector3] = []
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": 0,
		"fog": 0.00042, "fog_g": 0.42, "amb": Vector4(0.0036, 0.0038, 0.0050, 0.027),
		"fog_tint": Vector4(0.93, 0.96, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.30, 0.6),
	}

func zones() -> Dictionary:
	return {
		"sky": {"scale": 1.0, "spp": 24, "far": 90000.0, "fog": 0.0, "together": 1.0},
		"far": {"scale": 1.6, "spp": 80, "far": 9000.0, "together": 0.01},
		"mid": {"scale": 1.7, "spp": 80},
		"near": {"scale": 1.8, "spp": 64},
		"lit": {"scale": 1.8, "spp": 64},
		"low": {"scale": 1.0, "spp": 48},
	}

func beams() -> Array:
	var out: Array = []
	for i in MARKS.size():
		var q: Array = MARKS[i]
		out.append({"name": "mark_%d" % i, "from": Vector3(float(q[2]), GROUND - 2.0, LAMP), "to": Vector3(float(q[2]), 200.0, -126.0), "wide": 28.0, "fog_lights": int(q[4]), "behind": LAMP - 14.0, "eye": clampf(float(q[2]), 640.0, 3160.0), "order": [[LAMP - 20.0, 1.0]], "soft": [40.0, 110.0, 40.0]})
	return out

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 26.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	e = Exit.new(kit)
	wt = Watch.new(kit)
	sl = Seal.new(kit)
	D = e.decks(map)
	_core()
	_outside()
	k.zone = "near"
	_shell()
	_start()
	_decks()
	_marks()
	_overhead()
	_wear()
	e.chill()
	_exit()
	_lights()

# ── 핵심부의 외벽 ───────────────────────────────────────────

# 외벽의 가로줄 [위, 아래, 두께, 밝기]. 창으로 보이는 높이에 굵은 띠가 하나 지난다
const ROWS: Array = [[60.0, 318.0, 12.0, 1.0], [318.0, 356.0, 30.0, 1.25], [356.0, 640.0, 12.0, 0.95], [640.0, 900.0, 12.0, 0.8]]

func _core() -> void:
	k.zone = "far"
	e.hull(990.0, -420.0, 760.0, -30.0, 30.0, 8, ROWS, 1000.0)
	e.hull(1310.0, -900.0, 520.0, 6.0, 87.0, 8, ROWS, 1800.0)
	# 외벽을 도는 점검 통로. 밝은 외벽 앞에 검게 떠서 창 너머가 얼마나 큰 곳인지 보여 준다
	e.catwalk(760.0, 1330.0, 392.0, -292.0, [812.0, 926.0, 1034.0, 1156.0, 1262.0])
	e.catwalk(1560.0, 2060.0, 400.0, -640.0, [1604.0, 1748.0, 1902.0, 2030.0])
	# 외벽 너머의 어둠과 멀리 켜진 작은 등 몇 개
	k.card(-2600.0)
	k.block(Vector3(-400.0, -900.0, -2640.0), Vector3(3000.0, 1700.0, -2604.0), Kit.M.PLAIN, {"tint": Color(0.012, 0.012, 0.016), "takes": false})
	for q in [[1660.0, 474.0, 0.22], [1760.0, 474.0, 0.15], [1925.0, 474.0, 0.24], [2050.0, 474.0, 0.13], [2205.0, 474.0, 0.26], [2290.0, 474.0, 0.16], [2440.0, 474.0, 0.22], [1850.0, 566.0, 0.12], [2120.0, 566.0, 0.18], [2370.0, 566.0, 0.12]]:
		k.block(Vector3(float(q[0]) - 9.0, float(q[1]) - 5.0, -2604.0), Vector3(float(q[0]) + 9.0, float(q[1]) + 5.0, -2600.0), Kit.M.GLOW, {"tint": Exit.CORE, "b": Vector4(float(q[2]), 0.0, 0.0, 0.0)})
	k.uncard()

# ── 산 밖으로 난 옆 갱도 ─────────────────────────────────────

func _outside() -> void:
	k.zone = "sky"
	e.mist(Vector2(2600.0, 5200.0), 420.0, 1180.0, -3000.0, Color(0.42, 0.60, 1.0), 0.30, 0.10)
	k.zone = "far"
	for q in [[3080.0, 780.0, 250.0, -1250.0, 0.55], [3170.0, 780.0, 190.0, -1180.0, 0.60], [3262.0, 790.0, 292.0, -1280.0, 0.52], [3352.0, 780.0, 200.0, -1200.0, 0.58], [3430.0, 790.0, 262.0, -1260.0, 0.50], [3530.0, 780.0, 210.0, -1190.0, 0.58],
			[3215.0, 700.0, 176.0, -880.0, 0.12], [3308.0, 706.0, 120.0, -850.0, 0.12], [3478.0, 700.0, 214.0, -900.0, 0.10]]:
		e.fir(float(q[0]), float(q[1]), float(q[2]), float(q[3]), Color(0.030, 0.044, 0.078) * float(q[4]))
	k.card(-800.0)
	for q in [[3180.0, 712.0, 150.0, 70.0], [3345.0, 722.0, 130.0, 60.0], [3500.0, 714.0, 160.0, 76.0]]:
		k.put(Kit.S.BUSH, Vector3(float(q[0]), float(q[1]), -800.0), Vector3(float(q[2]), float(q[3]), 40.0), Kit.M.PLAIN, {"tint": Color(0.004, 0.005, 0.008), "a": Vector4(26.0, 16.0, 0.25, 0.0), "takes": false})
	k.uncard()
	k.zone = "mid"
	var x0: float = ADIT.x - ADIT.y - 12.0
	var x1: float = ADIT.x + ADIT.y + 12.0
	var top: float = GROUND - ADIT.y - ADIT.z - 12.0
	var wall: Dictionary = e.stone(0.9, 57)
	k.solid(Vector3(x0 - 30.0, top, MOUTH), Vector3(x0, GROUND, BACK - 58.0), Kit.M.CONCRETE, wall, {"sides": "r"})
	k.solid(Vector3(x1, top, MOUTH), Vector3(x1 + 30.0, GROUND, BACK - 58.0), Kit.M.CONCRETE, wall, {"sides": "l"})
	k.solid(Vector3(x0 - 30.0, top - 30.0, MOUTH), Vector3(x1 + 30.0, top, BACK - 58.0), Kit.M.CONCRETE, wall, {"sides": "b"})
	k.solid(Vector3(x0 - 30.0, GROUND, MOUTH - 40.0), Vector3(x1 + 30.0, GROUND + 20.0, BACK - 3.0), Kit.M.CONCRETE, e.stone(0.8, 58), {"sides": "t"})
	# 짐승과 사람을 막는 쇠창살문
	k.card(BACK - 74.0)
	for i in 8:
		e.post(ADIT.x - ADIT.y + 13.0 + 22.6 * float(i), top, GROUND, BACK - 74.0, 1.9, Exit.IRON * 0.7)
	for y in [GROUND - 20.0, GROUND - 128.0, GROUND - 226.0]:
		e.bar(Vector3(x0, float(y), BACK - 74.0), Vector3(x1, float(y), BACK - 74.0), 3.0, 2.4, Exit.IRON * 0.7)
	k.uncard()

# ── 갱도 ────────────────────────────────────────────────────

func _shell() -> void:
	var look: Dictionary = e.stone(1.0)
	floor_ = e.hall(LEFT, RIGHT, CROWN, GROUND, BACK, {"earth": false, "z1": EDGE, "mat": Kit.M.CONCRETE, "roof": e.stone(0.62, 53), "down": 300.0, "floor": e.stone(0.86, 55, Vector2(236.0, 0.0))})
	e.haunch(LEFT, RIGHT, CROWN, BACK, BEND, look)
	var hole: Rect2 = e.portal(ADIT.x, GROUND, BACK, ADIT.y, ADIT.z, 58.0, {"skin": look})
	e.wall_with(LEFT, RIGHT, SPRING, GROUND, BACK, Kit.M.CONCRETE, look, [
		wt.casement(PANE_A.position.x, PANE_A.end.x, PANE_A.position.y, PANE_A.end.y, BACK, [], [], 44.0, Exit.IRON * 1.7),
		wt.casement(PANE_B.position.x, PANE_B.end.x, PANE_B.position.y, PANE_B.end.y, BACK, [], [], 44.0, Exit.IRON * 1.7), hole], 44.0)
	for x in RIBS:
		e.rib(float(x), CROWN, CORBEL, BACK, {"half": 9.0, "thick": 8.0, "r": BEND - 8.0, "z1": 6.0, "tint": Exit.STONE * 0.92})
		e.corbel(float(x), CORBEL, BACK, 13.0, 15.0, 22.0, Exit.STONE * 0.85)
	# 벽의 발치를 두른 짙은 칠. 바닥 가까이의 빛을 눌러 요원의 뒤가 고르게 어둡다
	for c in [[LEFT, hole.position.x], [hole.end.x, RIGHT]]:
		k.block(Vector3(float(c[0]), COATED, BACK - 1.0), Vector3(float(c[1]), GROUND, BACK + 0.4), Kit.M.PAINT, {"tint": Exit.COAT, "wear": 0.30, "r": 0.0, "b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": true, "seed": 59})

# 방금 나온 시설의 문. 닫혀 있다
func _start() -> void:
	sl.steel_door(150.0, GROUND, BACK, 37.0, 146.0, Exit.IRON * 2.2)
	e.door_lamp(Vector3(150.0, 428.0, BACK), 15.0, 14.0, G.FOUR)

func _decks() -> void:
	for i in D.size():
		var d: Vector3 = D[i]
		var feet: Array = [d.x + 34.0, d.y - 34.0]
		if i == 7:
			feet = [d.x + 26.0, 3222.0]
		elif i == 8:
			feet = [3500.0, d.y - 24.0]
		e.shelf(d.x, d.y, d.z, BACK + 0.8, 6.4, {"solid": true, "feet": feet, "drop": 64.0})

func _marks() -> void:
	for q in MARKS:
		e.uplight(float(q[2]), GROUND, LAMP, 62.0, Vector2(12.5, 6.0), 18.5, 6400.0 * float(q[3]), int(q[4]), floor_)
		e.distance(str(q[0]), Vector3(float(q[1]), 346.0, BACK), 100.0)

func _overhead() -> void:
	e.cables(LEFT, 3618.0, 259.0, BACK + 2.4, {"n": 3, "ends": [false, false], "gap": 6.0, "r": 2.0})      # 왼쪽 시설에서 와서 천장의 테를 꿰고, 오른쪽 끝의 벽 속으로 들어간다
	e.jet_fan(2604.0, 84.0, 204.0, -76.0, 25.0, 152.0)

func _wear() -> void:
	var damp := Color(0.030, 0.031, 0.036)
	for q in [[352.0, 350.0, 24.0, 70.0], [806.0, 356.0, 20.0, 64.0], [1206.0, 350.0, 22.0, 70.0], [1640.0, 352.0, 26.0, 78.0], [1980.0, 346.0, 30.0, 76.0], [2470.0, 352.0, 22.0, 70.0], [2838.0, 350.0, 20.0, 72.0], [3560.0, 360.0, 26.0, 92.0]]:
		k.mark(Kit.K.RUN, Vector3(float(q[0]), float(q[1]), BACK), Vector2(float(q[2]), float(q[3])), Kit.F.WALL, damp, 0.62, Vector4(8.0, 0.35, 0.0, 0.0))
	# 이음매에서 배어 나온 물과, 물이 마르며 남긴 흰 가루
	for q in [[240.0, 350.0, 90.0, 56.0], [1690.0, 330.0, 70.0, 60.0], [2560.0, 352.0, 110.0, 52.0], [3180.0, 372.0, 60.0, 44.0]]:
		k.mark(Kit.K.DAMP, Vector3(float(q[0]), float(q[1]), BACK), Vector2(float(q[2]), float(q[3])), Kit.F.WALL, damp, 0.55)
	for q in [[260.0, 368.0, 40.0, 44.0], [1662.0, 352.0, 30.0, 58.0], [2596.0, 366.0, 46.0, 46.0], [2742.0, 342.0, 22.0, 60.0]]:
		k.mark(Kit.K.SALT, Vector3(float(q[0]), float(q[1]), BACK), Vector2(float(q[2]), float(q[3])), Kit.F.WALL, Color(0.42, 0.43, 0.46), 0.42)
	for q in [[1118.0, 322.0, 44.0, 26.0, 24.0], [1708.0, 402.0, 40.0, 20.0, -20.0], [3216.0, 330.0, 52.0, 30.0, 40.0]]:      # 구멍의 귀퉁이에서 뻗은 금
		k.mark(Kit.K.CRACK, Vector3(float(q[0]), float(q[1]), BACK), Vector2(float(q[2]), float(q[3])), Kit.F.WALL, Color(0.016, 0.016, 0.019), 0.8, Vector4.ZERO, float(q[4]))
	k.mark(Kit.K.SCUFF, Vector3(1900.0, GROUND, -40.0), Vector2(2200.0, 36.0), Kit.F.TOP, Color(0.060, 0.062, 0.070), 0.35)

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = e.way_out(dev, map, ROOM, CROWN, BACK, e.stone(0.92, 61))

func _lights() -> void:
	# 핵심부의 빛은 외벽 아래에서 올라온다
	k.rect_light(Vector3(1000.0, 760.0, -300.0), Vector3(420.0, 0.0, 0.0), Vector3(0.0, 0.0, 50.0), Vector3(0.0, -1.0, -0.30), Exit.CORE, 17.0, 70.0, 89.0, G.HULL)
	k.rect_light(Vector3(1900.0, 900.0, -860.0), Vector3(300.0, 0.0, 0.0), Vector3(0.0, 0.0, 200.0), Vector3(-0.5, -1.0, -0.3), Exit.CORE, 20.0, 70.0, 89.0, G.HULL)
	# 산 밖의 푸른 밤
	k.rect_light(Vector3(ADIT.x, GROUND - 150.0, MOUTH - 30.0), Vector3(96.0, 0.0, 0.0), Vector3(0.0, 120.0, 0.0), Vector3(0.0, 0.16, 1.0), Exit.OUTSIDE, 20.0, 66.0, 89.0, G.OUT)
	e.fill(LEFT, RIGHT, -60.0, 0.36, {"group": G.FILL, "col": Exit.CORE, "z": 900.0})
