extends RefCounted

# 핵심 회수(5막의 마지막 싸움터). 시설의 심장이 선 수직 갱의 한 층이다. 여기서 라이벌과 싸운다. 카메라는 배율 0.85 로 요원을 따라 위아래와 옆으로 다닌다.
# 바닥은 갱의 가장자리에 걸친 얕은 단이고, 그 뒤는 끝이 보이지 않는 구덩이다. 한가운데에 지름 25 m 의 기둥이 서 있고, 두꺼운 테와 굵은 관이 그것을 벽에 잇는다.
# 빛은 갱의 밑에서 올라온다. 배경의 물건은 배가 밝고 등이 어두우며, 밟는 것만 윗선이 밝다. 라이벌이 떠다니는 가운데 위쪽은 기둥의 매끈한 몸통이라 어둡고 단순하다.
# 3막의 핵심부(lab_0)는 천장의 광창 밑에 고리를 매단 네모난 칸이다. 두 방이 헷갈리지 않게 빛의 방향과 둘레의 모양을 거꾸로 잡았다.
#
# 게임이 그리는 것: 안테나 둘(위쪽 데크), 제어 코어 둘(x 350 과 2050 의 발판), 거기서 바닥으로 내려가 양 끝으로 가는 전력선, 양 끝의 포탑, 지워지는 발판, 싸움이 끝난 뒤의 출구(x 2280).
#     python tools/bake/bake.py shoot core_recovery_0 --res 0.5 --spp 0.3
#     python tools/bake/bake.py view core_recovery_0 <그림.jpg> --cam "753,877;1200,877;1647,696"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Heart: GDScript = preload("res://tools/bake/parts/Heart.gd")
const Core: GDScript = preload("res://tools/bake/parts/Core.gd")

const EDGE: float = 6.4                          # 바닥 앞 끝이 게임 면보다 나온 길이. 발판의 앞 끝과 같아야 한 장에 담겨도 어긋나지 않는다
const RIM: float = -250.0                        # 바닥이 끝나고 구덩이가 열리는 자리
const TOP: float = -30.0                         # 앞쪽 단을 덮은 천장의 아랫면
const HUB := Vector2(1200.0, -1000.0)            # 갱과 심장의 가운데 축(x, z)
const SHAFT: float = 1000.0                      # 갱의 반지름
const BODY: float = 400.0                        # 심장 몸통의 반지름
const PIT: float = 2700.0                        # 갱의 밑바닥
const PIER: float = -30.0                        # 양 끝 벽의 앞면
const RIBS: Array = [[-60.0, 46.0], [286.0, 40.0], [612.0, 46.0], [934.0, 40.0], [1262.0, 52.0], [1590.0, 44.0], [1950.0, 60.0]]      # 갱의 벽을 두른 띠의 [윗변, 두께]

# 빛 묶음(비트)
enum G { PIT = 1, SLOT = 2, FILL = 4, LOW = 8, RIM = 16 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_core_recovery", 0)
var gy: float = MapData.ground_y(map)            # 바닥의 높이
var left: float = HUB.x - SHAFT                  # 양 끝 벽의 안쪽 모서리
var right: float = HUB.x + SHAFT

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF & ~G.LOW, "fog_lights": G.PIT,
		"fog": 0.00050, "fog_g": 0.30, "amb": Vector4(0.0022, 0.0025, 0.0036, 0.022),
		"fog_tint": Vector4(0.90, 0.94, 1.06, 0.0), "fog_room": Vector4(240.0, 1100.0, 0.10, 0.5),
	}

func zones() -> Dictionary:
	return {
		"deep": {"scale": 1.25, "spp": 120, "far": 5600.0},
		"near": {"scale": 1.60, "spp": 96, "far": 5600.0},
		"low": {"scale": 0.90, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}

# 갱의 밑에서 솟는 빛과 발치의 틈에서 번지는 빛. 둘 다 공기에 어린 빛이라 배경을 가라앉히는 셈을 타지 않는다. 그래서 게임에서도 빛이 살아 있다
func beams() -> Array:
	return [
		{"name": "rise", "from": Vector3(HUB.x, 2050.0, -1330.0), "to": Vector3(HUB.x, 720.0, -1330.0), "wide": 38.0, "fog": 0.00056, "fog_lights": G.PIT, "behind": -1250.0, "near": -1150.0, "stop": -2000.0, "eye": HUB.x, "floor": 2060.0,
			"soft": [420.0, 30.0, 200.0], "order": [[-1240.0, 1.0]]},
		{"name": "leak", "from": Vector3(HUB.x, 1420.0, -470.0), "to": Vector3(HUB.x, 1040.0, -470.0), "wide": 58.0, "fog": 0.00050, "fog_lights": G.SLOT, "behind": -470.0, "near": -330.0, "stop": -760.0, "eye": HUB.x, "floor": 1420.0,
			"soft": [130.0, 20.0, 180.0], "order": [[-440.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": [], "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Heart.new(kit)
	c.hue = Color(0.93, 0.955, 1.07)
	_shaft()
	_heart()
	_shell()
	_decks()
	_below()
	_lights()

# ── 갱과 심장 ───────────────────────────────────────────────

func _shaft() -> void:
	k.zone = "deep"
	c.shaft(HUB, SHAFT, RIM, -420.0, PIT, RIBS,
		[612.0, 1262.0], [[1, 0.42, 612.0], [2, -0.36, 1262.0], [4, 0.30, 612.0], [5, -0.22, 1262.0]], 0.60)

func _heart() -> void:
	k.zone = "deep"
	for e in [[161.0, 1058.0, 60.0, [0.34, 0.70]], [152.0, 470.0, 40.0, [0.5]], [22.0, 1010.0, 44.0, [0.42]], [31.0, 560.0, 54.0, [0.30, 0.66]]]:
		c.artery(HUB, BODY, SHAFT, float(e[0]), float(e[1]), float(e[2]), e[3], 1.7)
	c.trunk(HUB, BODY, -420.0, PIT, Vector2(1140.0, 1330.0), 1546.0, [-100.0, 300.0, 706.0, 1060.0], 1.35)
	c.risers(HUB, BODY, [52.0, 55.0, 59.0], 230.0, 1140.0, 8.0, [350.0, 520.0, 690.0, 900.0, 1050.0], 1.7)
	c.hatch(HUB, BODY, 126.0, 1036.0, 1118.0, 25.0, 1.5)
	c.hoop(HUB, BODY, 480.0, 96.0, 196.0, 74.0, 17, 1.5)
	c.fins(HUB, 520.0, 1140.0, 1330.0, [[29.0, 3], [57.0, 2], [107.0, 4], [146.0, 2]], 7.0, 1.6)
	c.ring_rail(HUB, 508.0, 1140.0, 15, 1.4)
	c.wings(HUB, SHAFT, RIM, PIER + 1.0, -420.0, gy, RIBS, 0.60)      # 끝 벽의 앞면보다 1 더 나와야 모서리에 뒤가 비치지 않는다

# ── 바닥과 양 끝 벽 ───────────────────────────────────────────

func _shell() -> void:
	k.zone = "near"
	var floor_: int = p.ground(map, RIM, EDGE, {"drain": false, "top": {"mat": Kit.M.FLOOR, "tint": c._dye(Core.STONE * 0.46), "b": Vector4(328.0, 0.05, 0.0, 0.0), "wear": 0.6, "r": 0.8, "takes": true}, "face": {"tint": c._dye(Core.STONE * 0.30)}})
	# 윗면을 셋으로 나눈다. 한 장으로 두면 벽 속으로 이어진 바닥이 벽의 발치를 덮는다
	k.masses[floor_].merge({"sides": "", "drop": "t"}, true)
	k.face(floor_, "t", Vector3(left, gy, RIM - 4.0), Vector3(right, gy + 4.0, EDGE), {"look": "floor"})
	k.face(floor_, "t", Vector3(-400.0, gy, PIER - 2.0), Vector3(left, gy + 4.0, EDGE), {"look": "floor"})
	k.face(floor_, "t", Vector3(right, gy, PIER - 2.0), Vector3(2600.0, gy + 4.0, EDGE), {"look": "floor"})
	p.railing(left, right, gy, RIM + 9.0, 35.0, 104.0, Color(0.036, 0.037, 0.040), 1.7, true)
	var stone: Dictionary = c.skin(c._dye(Core.STONE * 0.50), Vector4(236.0, 172.0, 0.7, 0.4), 57)
	k.solid(Vector3(-400.0, TOP - 60.0, RIM), Vector3(left, gy, PIER), Kit.M.CONCRETE, stone, {"sides": ""})
	k.solid(Vector3(right, TOP - 60.0, RIM), Vector3(2800.0, gy, PIER), Kit.M.CONCRETE, stone, {"sides": ""})
	k.solid(Vector3(left, TOP - 60.0, RIM), Vector3(right, TOP, EDGE), Kit.M.CONCRETE, c.skin(c._dye(Core.STONE * 0.30), Vector4(300.0, 220.0, 0.6, 0.6), 43), {"sides": "b"})
	var paint: Color = Core.PALE * 0.62
	k.letters("hall", Vector3(104.0, 604.0, PIER + 1.0), 25.0, Kit.F.WALL, paint, 0.74)
	k.letters("zone", Vector3(104.0, 640.0, PIER + 1.0), 18.0, Kit.F.WALL, paint, 0.70)
	k.letters("deck", Vector3(2302.0, 640.0, PIER + 1.0), 13.0, Kit.F.WALL, paint, 0.72)

# ── 발판 ──────────────────────────────────────────────────

# 자료의 발판 하나를 자리로 찾는다. 돌려주는 것은 [왼쪽, 오른쪽, 윗면]
func _at(x: float, y: float) -> Vector3:
	for e in map["platforms"]:
		var m: Vector2 = e["pos"]
		if absf(m.x - x) < 1.0 and absf(m.y - y) < 1.0:
			var half: float = float(e["w"]) * 0.5
			return Vector3(m.x - half, m.x + half, m.y - 12.0)
	push_error("발판이 자료에 없다: %s, %s" % [x, y])
	return Vector3.ZERO

func _plank(x: float, y: float, z0: float, ribs: Array) -> Vector3:
	var d: Vector3 = _at(x, y)
	c.plank(d.x, d.y, d.z, z0, ribs, 0.9)
	return d

func _decks() -> void:
	k.zone = "near"
	# 가운데의 승강기 탑. 두 발판이 이 탑을 두른다
	c.lift(1200.0, 62.0, 872.0, gy, -150.0, -44.0, [1040.0], 2.0)
	p.conduit(Vector3(1156.0, 1012.0, -40.0), Vector3(1156.0, 1110.0, -40.0), 2.2)
	_plank(1200.0, 1000.0, -62.0, [1138.0, 1262.0])
	_plank(1200.0, 860.0, -62.0, [1200.0])
	# 천장에서 매단 작업대 둘
	for x in [700.0, 1700.0]:
		var d: Vector3 = _plank(x, 892.0, -62.0, [x])
		c.slings(d.x + 9.0, d.y - 9.0, d.z, TOP, -54.0, -8.0, 1.2)
	# 제어함 둘. 게임이 그 위에 제어 코어를 놓는다
	for x in [350.0, 2050.0]:
		var d: Vector3 = _plank(x, 1052.0, -62.0, [x - 58.0, x + 58.0])
		c.cabinet(d.x + 28.0, d.y - 28.0, d.z + 24.0, gy, -140.0, -38.0, 1.4)
	# 양 끝 벽에서 뻗은 위쪽 데크. 게임이 그 위에 안테나를 세운다
	var a: Vector3 = _plank(450.0, 736.0, -70.0, [380.0, 520.0])
	c.cantilever(left, a.y - 24.0, a.x, a.z + 26.0, 152.0, 14.0, -66.0, -26.0, 1.4)
	var b: Vector3 = _plank(1950.0, 736.0, -70.0, [1880.0, 2020.0])
	c.cantilever(right, b.x + 24.0, b.y, b.z + 26.0, 152.0, 14.0, -66.0, -26.0, 1.4)

# ── 바닥 밑 ─────────────────────────────────────────────────

func _below() -> void:
	k.zone = "low"
	k.solid(Vector3(-400.0, gy + 60.0, -60.0), Vector3(2800.0, gy + 240.0, EDGE - 3.0), Kit.M.CONCRETE, c.skin(c._dye(Core.STONE * 0.26), Vector4(312.0, 176.0, 0.7, 0.7), 45), {"sides": ""})

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	k.zone = "deep"
	# 갱의 밑에서 올라오는 빛. 왼쪽 뒤가 세고 오른쪽 앞이 약하다. 고르게 비추면 둥근 몸이 판처럼 납작해 보인다
	k.rect_light(Vector3(HUB.x - 620.0, PIT - 60.0, HUB.y - 260.0), Vector3(300.0, 0.0, 0.0), Vector3(0.0, 0.0, 640.0), Vector3(0.0, -1.0, 0.0), Core.GLARE, 5.8, 70.0, 89.0, G.PIT)
	k.rect_light(Vector3(HUB.x + 620.0, PIT - 60.0, HUB.y - 260.0), Vector3(300.0, 0.0, 0.0), Vector3(0.0, 0.0, 640.0), Vector3(0.0, -1.0, 0.0), Core.GLARE, 3.2, 70.0, 89.0, G.PIT)
	# 갱의 벽에서 되비쳐 기둥의 옆구리를 훑는 빛. 왼쪽이 더 밝다
	k.rect_light(Vector3(left + 40.0, 1240.0, HUB.y + 60.0), Vector3(0.0, 0.0, 320.0), Vector3(0.0, 420.0, 0.0), Vector3(0.88, -0.47, 0.0).normalized(), Core.GLARE, 0.55, 70.0, 89.0, G.RIM)
	k.rect_light(Vector3(right - 40.0, 1240.0, HUB.y - 120.0), Vector3(0.0, 0.0, 260.0), Vector3(0.0, 420.0, 0.0), Vector3(-0.88, -0.47, 0.0).normalized(), Core.GLARE, 0.30, 70.0, 89.0, G.RIM)
	# 발치의 틈에서 새어 바닥을 스치는 빛
	for e in [[35.0, 60.0], [60.0, 46.0], [116.0, 80.0], [149.0, 46.0]]:
		var a: float = deg_to_rad(float(e[0]))
		var out := Vector3(cos(a), 0.0, sin(a))
		k.rect_light(Vector3(HUB.x, 1206.0, HUB.y) + out * 532.0, Vector3(-out.z, 0.0, out.x) * float(e[1]), Vector3(0.0, 40.0, 0.0), out, Core.GLARE, 26.0, 70.0, 89.0, G.SLOT)
	k.zone = "near"
	c.fill(-200.0, 2600.0, 60.0, 0.48, {"group": G.FILL, "col": Color(0.90, 0.94, 1.0)})
	k.zone = "low"
	k.rect_light(Vector3(1200.0, 860.0, 760.0), Vector3(1500.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), Core.GLARE, 1.60, 70.0, 89.0, G.LOW)
	k.zone = "near"
