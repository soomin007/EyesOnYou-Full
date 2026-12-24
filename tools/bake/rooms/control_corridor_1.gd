extends RefCounted

# 통제 회랑의 둘째 방(3막). 복도와 나란히 통제실의 긴 유리창이 이어진다. 통제실은 복도보다 바닥이 높아서 창으로 복도를 내려다본다.
#   왼쪽    창 넷. 통제실의 높은 천장에서 비스듬히 내려온 빛이 창으로 새어 나와, 창틀과 살의 그림자가 복도 바닥에 창 모양으로 떨어진다
#           유리 너머에는 조작대와 빈 의자가 있다. 의자 몇은 창 쪽으로 돌아앉아 있다
#   오른쪽  유리창이 끝나고 두꺼운 장갑판이 이어진다. 천장의 등은 하나만 살아 있다
# 바닥 밑은 통제실을 먹이는 축전지실이다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsFacility._control_main)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const WatchParts: GDScript = preload("res://tools/bake/parts/Watch.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const THICK: float = 44.0           # 바닥판의 두께
const TOP: float = 112.0            # 천장의 아랫면
const UP: float = -300.0            # 짓는 가장 높은 곳
const WALL: float = -290.0          # 창이 난 벽의 앞면
const DEEP: float = 36.0            # 그 벽의 두께
const HEAD: float = 166.0           # 창의 윗변
const SILL: float = 536.0           # 창턱
const RISE: float = 546.0           # 통제실의 바닥
const LID: float = 124.0            # 통제실의 벽이 끝나는 높이. 그 위는 트여 있고 복도에서는 보이지 않는다
const REAR: float = -770.0          # 통제실의 뒷벽
const LAST: float = 2806.0          # 통제실이 끝나는 x
const END: float = 4218.0           # 나가는 문이 달린 끝 벽의 왼쪽 면
# 창 [왼쪽, 오른쪽, 빛의 세기, 세로 살의 x 들]
const PANES: Array = [[250.0, 900.0, 1.0, [398.0, 566.0, 762.0]], [990.0, 1530.0, 0.78, [1190.0, 1338.0]], [1680.0, 2270.0, 0.92, [1816.0, 2060.0]], [2480.0, 2760.0, 0.46, [2630.0]]]
const BAR: float = 278.0            # 가로 살의 높이
# 통제실의 등은 아주 멀고 높은 데 있다. 가까운 등은 창 모양을 두 배로 벌려 놓아서 이웃한 창의 빛과 섞인다. 멀면 빛이 나란히 와서 창 모양이 그대로 떨어진다
const SLOPE: Vector3 = Vector3(0.26, 1.5, 1.0)      # 빛이 내려오는 방향. 창턱을 넘은 빛은 벽에서 43 앞에, 윗변을 지난 빛은 바닥 끝에 닿는다
const AWAY: float = 2300.0
const POWER: float = 25000.0
const LONE: Vector3 = Vector3(3420.0, 178.0, -150.0)   # 장갑판 구간에서 하나 남은 등

# 빛 묶음(비트)
enum G { PANE = 1, ROOM = 2, LONE = 4, DOOR = 8, LOW = 16, FILL = 32, VIEW = 64 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_control_corridor", 1)
var gy: float = MapData.ground_y(map)
var foot: float = gy - WatchParts.SOLE
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.ROOM | G.LOW,
		"fog": 0.00015, "fog_g": 0.35, "amb": Vector4(0.0026, 0.0030, 0.0043, 0.024),
		"fog_tint": Vector4(0.92, 1.0, 1.22, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.1, "spp": 80, "together": 0.0050},
		"mid": {"scale": 1.2, "spp": 80, "together": 0.0035},
		"near": {"scale": 1.5, "spp": 90},
		"low": {"scale": 1.0, "spp": 80},
	}

func beams() -> Array:
	var out: Array = []
	for i in PANES.size():
		var e: Array = PANES[i]
		var mid: float = (float(e[0]) + float(e[1])) * 0.5
		out.append({"name": "pane%d" % i, "from": Vector3(mid, HEAD + 30.0, WALL + 4.0), "to": Vector3(mid + SLOPE.x * 200.0, gy, -90.0), "wide": rad_to_deg(atan((float(e[1]) - float(e[0])) * 0.56 / 450.0)), "stop": WALL + 1.0, "near": -8.0, "behind": -90.0, "eye": clampf(mid, 640.0, wide - 640.0),
			"fog": 0.0026, "fog_lights": G.PANE, "order": [[-90.0, 1.0]], "soft": [40.0, 60.0, 60.0]})
	out.append({"name": "lone", "from": LONE + Vector3(0.0, 14.0, 0.0), "to": Vector3(LONE.x, gy, LONE.z), "wide": 30.0, "stop": LONE.z - 110.0, "near": LONE.z + 80.0, "behind": -90.0, "eye": LONE.x, "fog": 0.0020, "fog_lights": G.LONE, "order": [[-90.0, 1.0]], "soft": [20.0, 90.0, 60.0]})
	return out

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + THICK, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = WatchParts.new(kit)
	_in("near")
	ground = p.ground(map, WALL - 4.0, EDGE, {"drain": false, "thick": THICK, "top": {"mat": Kit.M.STEEL, "tint": Color(0.215, 0.228, 0.274), "b": Vector4(-0.9, 0.0, 0.0, 0.0), "seed": 27, "takes": true}, "face": {"tint": WatchParts.NAVY}})
	c.tiles(ground, map, WALL, EDGE, [166.0, 944.0, 1606.0, 2374.0, 2822.0, 3290.0, 3734.0], [-196.0])
	_wall()
	_room()
	_plates()
	_roof()
	_decks()
	_in("near")
	placed = c.close_end(map, "control_corridor_1", ground, G.DOOR, WALL, TOP, WatchParts.SLATE)
	_lights()
	c.batteries(map, G.LOW, G.FILL, {"thick": THICK,
		"racks": [[-120.0, 262.0, 2], [330.0, 640.0, 2], [672.0, 1140.0, 2], [1246.0, 1560.0, 1], [1620.0, 2080.0, 2], [2190.0, 2500.0, 2], [2540.0, 2850.0, 1], [2990.0, 3450.0, 2], [3560.0, 3870.0, 2], [3960.0, 4420.0, 2]],
		"piers": [296.0, 1196.0, 2136.0, 2920.0, 3506.0, 4290.0], "lamps": [[210.0, 90.0], [1196.0, 130.0], [2136.0, 110.0], [2920.0, 60.0], [3506.0, 95.0], [4180.0, 70.0]]})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _hide(tint: float = 1.0, seed_: int = 21) -> Dictionary:
	return {"tint": WatchParts.NAVY * tint, "r": 0.6, "seed": seed_, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true}

# ── 창이 난 벽 ────────────────────────────────────────────

func _wall() -> void:
	_in("mid")
	var gaps: Array = []
	for e in PANES:
		gaps.append(c.casement(float(e[0]), float(e[1]), HEAD, SILL, WALL, e[3], [BAR], DEEP))
	c.panels([-60.0, 176.0, 566.0, 945.0, 1264.0, 1606.0, 1975.0, 2374.0, 2620.0, LAST + 40.0], TOP + WatchParts.SOLE, foot, WALL, gaps, {"tint": WatchParts.SLATE, "thick": DEEP, "foot": 20.0})
	k.letters("name", Vector3(146.0, 236.0, WALL), 40.0, Kit.F.WALL, Color(0.520, 0.560, 0.660), 0.86)
	k.letters("net", Vector3(146.0, 286.0, WALL), 27.0, Kit.F.WALL, Color(0.450, 0.484, 0.572), 0.84)
	_in("near")
	k.solid(Vector3(-400.0, TOP + WatchParts.SOLE, WALL - 40.0), Vector3(40.0, foot, -60.0), Kit.M.PLAIN, _hide(1.8), {"sides": "r"})

# ── 유리 너머의 통제실 ────────────────────────────────────

func _room() -> void:
	_in("far")
	var a: float = 170.0
	c.lining(a - 60.0, LAST + 60.0, REAR - 3.0, [[LID, 344.0, [430.0, 806.0, 1120.0, 1580.0, 1880.0, 2330.0]], [344.0, RISE, [300.0, 690.0, 1010.0, 1420.0, 1760.0, 2160.0, 2560.0]]], WatchParts.SLATE * 1.1)
	k.solid(Vector3(a - 60.0, RISE, REAR), Vector3(LAST + 60.0, RISE + 30.0, WALL - DEEP), Kit.M.PLAIN, {"tint": WatchParts.DUSK * 0.55, "r": 0.4, "seed": 41, "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": true}, {"sides": "t"})      # 짙은 깔개
	for e in [[a - 60.0, a, "r"], [LAST, LAST + 60.0, "l"]]:
		k.solid(Vector3(float(e[0]), LID, REAR), Vector3(float(e[1]), RISE, WALL - DEEP), Kit.M.PLAIN, _hide(2.0), {"sides": str(e[2])})
	# 뒷벽의 화면. 꺼진 것도 있다
	for e in [[262.0, 190.0, 0.0, 0], [560.0, 168.0, 0.9, 3], [784.0, 128.0, 0.8, 11], [1004.0, 128.0, 0.0, 0], [1196.0, 196.0, 0.9, 10], [1470.0, 150.0, 0.85, 5], [1700.0, 168.0, 0.8, 6], [1960.0, 176.0, 0.9, 12], [2190.0, 140.0, 0.0, 0], [2496.0, 150.0, 0.7, 4], [2690.0, 110.0, 0.0, 0]]:
		c.monitor(Rect2(float(e[0]), 214.0, float(e[1]), 104.0), REAR + 16.0, int(e[3]), float(e[2]) * 1.7, 3.0, G.ROOM)
	# 조작대와 빈 의자. 의자 셋은 창 쪽으로 돌아앉아 있다
	c.console(296.0, 548.0, RISE, -560.0, {"group": G.ROOM, "legs": [[302.0, 34.0], [508.0, 34.0]], "sets": [[372.0, 24.0, 0.6, 1], [456.0, 21.0, 0.0, 0]], "keys": [[486.0, 5]]})
	c.console(600.0, 872.0, RISE, -560.0, {"group": G.ROOM, "legs": [[606.0, 34.0], [832.0, 34.0]], "sets": [[680.0, 22.0, 0.5, 5], [776.0, 25.0, 0.55, 1]], "keys": [[618.0, 5]]})
	c.console(1016.0, 1240.0, RISE, -560.0, {"group": G.ROOM, "legs": [[1022.0, 34.0], [1200.0, 34.0]], "sets": [[1120.0, 26.0, 0.0, 0]], "keys": [[1040.0, 6]]})
	c.console(1300.0, 1530.0, RISE, -560.0, {"group": G.ROOM, "legs": [[1306.0, 34.0], [1490.0, 34.0]], "sets": [[1376.0, 22.0, 0.5, 6], [1450.0, 22.0, 0.55, 4]]})
	c.console(1710.0, 1990.0, RISE, -560.0, {"group": G.ROOM, "legs": [[1716.0, 34.0], [1950.0, 34.0]], "sets": [[1796.0, 25.0, 0.55, 4], [1886.0, 22.0, 0.0, 0]], "keys": [[1910.0, 5]]})
	c.console(2050.0, 2286.0, RISE, -560.0, {"group": G.ROOM, "legs": [[2056.0, 34.0], [2246.0, 34.0]], "sets": [[2140.0, 24.0, 0.5, 0]], "keys": [[2176.0, 5]]})
	c.console(2500.0, 2760.0, RISE, -560.0, {"group": G.ROOM, "legs": [[2506.0, 34.0], [2720.0, 34.0]], "sets": [[2590.0, 24.0, 0.0, 0], [2670.0, 22.0, 0.0, 0]]})
	for e in [[368.0, -500.0, 10.0], [474.0, -470.0, 168.0], [690.0, -496.0, -26.0], [796.0, -506.0, 6.0], [1122.0, -474.0, 196.0], [1384.0, -500.0, 18.0], [1458.0, -492.0, -34.0], [1800.0, -502.0, -12.0], [1906.0, -466.0, 158.0], [2146.0, -498.0, 24.0], [2610.0, -478.0, -148.0]]:
		c.seat(float(e[0]), RISE, float(e[1]), float(e[2]))

# ── 장갑판 구간 ───────────────────────────────────────────

func _plates() -> void:
	_in("mid")
	c.sheath(LAST + 40.0, END + 60.0, WALL, [
		[TOP + 7.0, 306.0, [3126.0, 3402.0, 3640.0, 3930.0]],
		[306.0, 470.0, [2990.0, 3246.0, 3560.0, 3780.0, 4096.0]],
		[470.0, foot, [3126.0, 3420.0, 3700.0, 3930.0]]], WatchParts.SLATE, 7.0)
	_in("near")
	c.rib(LAST - 14.0, LAST + 44.0, WALL, -96.0, TOP, {"tint": WatchParts.SLATE * 0.85})
	c.rib(3866.0, 3918.0, WALL, -120.0, TOP, {"tint": WatchParts.SLATE * 0.8})
	for e in [[4230.0, 4390.0, TOP + 8.0, 300.0], [4394.0, 4580.0, TOP + 8.0, 392.0], [4334.0, 4390.0, 304.0, foot]]:      # 나가는 문이 달린 끝 벽의 판
		c.armor(Vector3(float(e[0]), float(e[2]), -17.0), Vector3(float(e[1]), float(e[3]), -8.0), {"tint": WatchParts.SLATE * 0.8, "sides": "", "cut": 3.0, "bolts": c.corners(float(e[0]), float(e[1]), float(e[2]), float(e[3]), 17.0, 210.0)})

# ── 천장과 발판 ───────────────────────────────────────────

func _roof() -> void:
	_in("near")
	k.solid(Vector3(-400.0, TOP - 26.0, WALL - 44.0), Vector3(wide + 260.0, TOP, EDGE), Kit.M.PLAIN, _hide(1.3), {"sides": "b"})
	c._core(Vector3(-400.0, UP, WALL - 44.0), Vector3(wide + 260.0, TOP - 22.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": WatchParts.NAVY * 1.6, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 51})
	# 천장을 따라 방의 끝에서 끝까지 가는 배선 덕트. 발판은 이 덕트를 손보는 자리다
	k.solid(Vector3(40.5, TOP + 3.0, -196.0), Vector3(END - 0.5, TOP + 27.0, -138.0), Kit.M.PLAIN, _hide(2.0, 36), {"sides": "b"})
	k.card(-136.0)
	for x in [212.0, 690.0, 1130.0, 1642.0, 2196.0, 2660.0, 3070.0, 3598.0, 4030.0]:
		k.block(Vector3(float(x) - 3.0, TOP + 1.0, -139.0), Vector3(float(x) + 3.0, TOP + 30.0, -136.0), Kit.M.PLAIN, {"tint": WatchParts.NAVY * 1.4, "r": 0.6, "takes": false})
	k.uncard()

func _decks() -> void:
	_in("near")
	for e in c.decks(map):
		var at: Vector3 = e
		if at.z > 500.0:
			c.stand(at.x, at.y, at.z, foot, -60.0, 6.4, {"solid": true})
		else:
			c.hooks(at.x, at.y, at.z, TOP)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("far")
	for e in PANES:
		var at := Vector3((float(e[0]) + float(e[1])) * 0.5, (HEAD + SILL) * 0.5, WALL)
		var half: float = rad_to_deg(atan(((float(e[1]) - float(e[0])) * 0.5 + 40.0) / (AWAY * SLOPE.length())))
		k.rect_light(at - SLOPE * AWAY, Vector3(30.0, 0.0, 0.0), Vector3(0.0, 16.6, -24.9), SLOPE, WatchParts.ICE, POWER * float(e[2]), half, half + 3.5, G.PANE)
		k.rect_light(Vector3(at.x, LID + 4.0, -560.0), Vector3((float(e[1]) - float(e[0])) * 0.44, 0.0, 0.0), Vector3(0.0, 0.0, 90.0), Vector3(0.0, 1.0, -0.75), WatchParts.ICE, 1.9 * float(e[2]), 60.0, 88.0, G.ROOM)
	_in("near")
	c.highbay(LONE, 22.0, 560.0, TOP, {"col": WatchParts.ICE, "tint": WatchParts.DUSK * 1.4, "group": G.LONE, "inner": 34.0, "outer": 64.0})
	for x in [3040.0, 4020.0]:      # 죽은 등
		p.tube(Vector3(float(x), TOP + 7.0, -170.0), 58.0, 0.0, G.LONE, WatchParts.ICE)
	c.fill(-200.0, wide + 300.0, 170.0, 0.34, {"group": G.FILL, "col": Color(0.88, 1.0, 1.36)})
