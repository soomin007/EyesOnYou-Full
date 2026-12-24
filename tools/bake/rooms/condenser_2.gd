extends RefCounted

# 응축실의 셋째 방(2막). 코일에서 받은 물이 모이는 넓은 집수조가 방의 뒤를 가득 채운다. 등은 물속에 있다. 빛이 수면을 지나 천장과 벽으로 올라가 물결 무늬로 어른거린다.
#   왼쪽    벽을 지나온 관이 수조에 물을 쏟는다. 물속의 관과 등이 유리벽 너머로 보인다
#   가운데  수조를 가로질러 뒷벽의 문까지 가는 점검 다리. 뒷벽은 물에 반쯤 잠긴 채 뚫려 있고 그 너머에도 물과 등이 있다
#   오른쪽  넘침 턱. 넘친 물이 장막처럼 떨어져 바닥의 긴 구멍으로 들어간다. 그 오른쪽은 바닥이 흠뻑 젖어 벽과 배수 밸브가 비친다. 레버와 잠긴 문이 있다
# 이 방의 빛은 아래에서 위로 간다. 천장을 다른 방보다 낮게 내려 물빛이 화면에 들게 했다.
# 바닥 밑은 저수조다. 넘친 물이 떨어지는 자리만 밝고, 둥근 기둥이 거울 같은 물에 비쳐 두 배로 길어 보인다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWater._condenser_basin)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const BACK: float = -700.0          # 뒷벽의 앞면
const TOP: float = 96.0             # 천장. 물빛이 어른거리는 면이라 화면에 들도록 낮췄다
const CEIL: float = 0.6
const UP: float = -300.0            # 짓는 가장 높은 곳
const END: float = 2818.0           # 나가는 문이 달린 끝 벽의 왼쪽 면
const LEFT: float = 436.0           # 수조 속의 왼쪽 끝과 오른쪽 끝
const RIGHT: float = 2064.0
const LEVEL: float = 484.0          # 수면
const RIM: float = 466.0            # 유리벽의 위 끝
const GLASS: float = -114.0         # 유리면
const BED: float = 596.0            # 수조의 바닥
const WEIR: float = 1868.0          # 넘침 턱의 왼쪽 끝
const LIP: float = -104.0           # 넘침 턱의 앞면
const FEED: float = -430.0          # 물을 대는 관의 깊이
const OPEN := Rect2(1300.0, 372.0, 268.0, 112.0)      # 뒷벽에 뚫린 자리
const DRAIN: float = -230.0         # 배수관의 깊이
const PAINT: Color = Color(0.158, 0.186, 0.176)      # 앞 방들의 관과 같은 칠

# 물속의 등. [x, y, z, 세기]
const LAMPS: Array = [[612.0, 562.0, -300.0, 380.0], [948.0, 566.0, -500.0, 230.0], [1262.0, 560.0, -280.0, 560.0], [1486.0, 566.0, -560.0, 330.0], [1764.0, 562.0, -330.0, 300.0]]

# 빛 묶음(비트)
enum G { WATER = 1, WEIR = 2, REST = 4, DOOR = 8, LOW = 16, FILL = 32, ENTRY = 64, BEYOND = 128, GLOW = 256 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var w: RefCounted = null
var map: Dictionary = MapData.room("route_condenser", 2)
var gy: float = MapData.ground_y(map)
var foot: float = gy - Cool.SOLE
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.LOW | G.WATER | G.WEIR,
		"fog": 0.00070, "fog_g": 0.40, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.0, "spp": 96, "together": 0.010},
		"mid": {"scale": 1.0, "spp": 80, "together": 0.008},
		"near": {"scale": 1.55, "spp": 90},
		"deep": {"scale": 1.2, "spp": 128, "fog": 0.0030, "fog_lights": G.WATER, "fog_tint": Vector4(0.89, 1.0, 0.95, 0.0), "fog_room": Vector4(104.0, 130.0, 0.0, 0.5)},
		"low": {"scale": 1.0, "spp": 80},
		"wave": {"scale": 1.0, "spp": 128},
		"fall": {"scale": 1.3, "spp": 64},
	}

func beams() -> Array:
	return [
		{"name": "rise", "from": Vector3(1262.0, 480.0, -290.0), "to": Vector3(1262.0, 100.0, -290.0), "wide": 30.0, "stop": BACK, "fog": 0.0020, "fog_lights": G.WATER, "behind": -180.0, "order": [[-200.0, 0.5], [-90.0, 0.5]], "soft": [60.0, 20.0, 160.0]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": [],
		"glim": [[640.0, LEVEL, -380.0, 600.0, 0.24, 0.28, 0.26, 1.0], [1290.0, LEVEL, -360.0, 740.0, 0.38, 0.45, 0.41, 1.0], [1850.0, LEVEL, -380.0, 600.0, 0.24, 0.28, 0.26, 1.0], [2440.0, gy, -330.0, 480.0, 0.13, 0.155, 0.142, 1.0]]}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Cool.new(kit)
	w = Water.new(kit)
	_in("near")
	_floor()
	_walls()
	_beyond()
	_basin()
	_sunk()
	_feeds()
	_weir()
	_drain()
	_decks()
	placed = c.finish(map, "condenser_2", ground, G.DOOR, BACK, TOP, _conc(0.9))
	_stains()
	_lights()
	c.cistern(map, G.LOW, G.FILL, {
		"columns": [[118.0, -70.0], [330.0, -220.0], [548.0, -66.0], [838.0, -230.0], [1004.0, -72.0], [1166.0, -236.0], [1392.0, -66.0], [1590.0, -226.0], [1806.0, -70.0], [2136.0, -70.0], [2352.0, -210.0], [2474.0, -68.0], [2716.0, -72.0], [2960.0, -220.0]],
		"falls": [[(WEIR + RIGHT) * 0.5, 84.0, -82.0]], "pipes": [[2590.0, DRAIN, 24.0]],
		"wells": [[(WEIR + RIGHT) * 0.5, 96.0, -110.0, 40.0, 72.0], [676.0, 26.0, -150.0, 26.0, 26.0], [2590.0, 40.0, DRAIN, 30.0, 26.0]]})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 0.95, side: float = 206.0) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(side, 118.0, 0.9, 0.9), "wear": 0.6, "r": 1.2, "seed": 59}

func _steel(tint: float = 1.0) -> Dictionary:
	return {"tint": Cool.MACHINE * tint, "wear": 0.4, "r": 0.8, "b": Vector4(0.8, 0.0, 0.0, 0.6)}

# ── 껍데기 ────────────────────────────────────────────────

func _floor() -> void:
	ground = p.ground(map, BACK, EDGE, {"drain": false, "top": {"b": Vector4(206.0, 0.50, 0.0, 0.0), "seed": 9}})

func _walls() -> void:
	k.solid(Vector3(-400.0, TOP + CEIL, BACK - 50.0), Vector3(40.0, foot, -60.0), Kit.M.CONCRETE, _conc(0.9), {"sides": "r"})
	_in("mid")
	var back: int = c.wall_with(40.0, wide + 260.0, TOP + CEIL, gy, BACK, Kit.M.CONCRETE, _conc(0.74), [OPEN], 44.0)
	k.face(back, "r", Vector3(OPEN.position.x - 10.0, OPEN.position.y, BACK - 44.0), Vector3(OPEN.position.x, LEVEL + 2.0, BACK))      # 뚫린 자리의 두 옆면
	k.face(back, "l", Vector3(OPEN.end.x, OPEN.position.y, BACK - 44.0), Vector3(OPEN.end.x + 10.0, LEVEL + 2.0, BACK))
	var roof: Dictionary = _conc(0.92)
	roof["b"] = Vector4(206.0, 118.0, 0.3, 0.0)
	k.solid(Vector3(-400.0, TOP - 26.0, BACK - 44.0), Vector3(wide + 260.0, TOP, EDGE), Kit.M.CONCRETE, roof, {"sides": "b"})
	for e in [[284.0, 15.0], [836.0, 13.0], [1430.0, 18.0], [1958.0, 13.0], [2508.0, 15.0]]:      # 천장을 가로지르는 보. 아래에서 온 빛에 배가 밝다
		k.solid(Vector3(float(e[0]) - float(e[1]), TOP + Cool.SOLE, BACK + 1.0), Vector3(float(e[0]) + float(e[1]), TOP + 24.0, -34.0), Kit.M.CONCRETE, _conc(0.84), {"sides": "lrb"})
	c._core(Vector3(-400.0, UP, BACK - 44.0), Vector3(wide + 260.0, TOP - 22.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})
	_in("near")
	k.solid(Vector3(40.0, gy - 92.0, -352.0), Vector3(44.0, gy, -304.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.5, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(44.0, gy - 86.0, -347.0), Vector3(46.0, gy - 2.0, -309.0), Kit.M.PAINT, {"tint": Cool.PANEL * 1.1, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4}, {"sides": "r"})

# 뒷벽에 뚫린 자리 너머의 방. 물이 그쪽까지 이어지고 등 하나가 켜져 있다
func _beyond() -> void:
	const FAR: float = -1260.0
	_in("mid")
	k.solid(Vector3(OPEN.position.x - 16.0, OPEN.position.y - 15.0, BACK - 6.0), Vector3(OPEN.end.x + 16.0, OPEN.position.y, BACK + 5.0), Kit.M.PAINT, _steel(1.2), {"sides": "b"})
	_in("far")
	k.solid(Vector3(700.0, 200.0, FAR - 30.0), Vector3(2200.0, 640.0, FAR), Kit.M.CONCRETE, _conc(0.8))
	k.solid(Vector3(700.0, 300.0, FAR), Vector3(2200.0, 330.0, BACK - 46.0), Kit.M.CONCRETE, _conc(0.6), {"sides": "b"})
	for e in [[1240.0, -900.0], [1476.0, -1040.0], [1690.0, -880.0]]:
		k.card(float(e[1]) + 10.0)
		c.post(float(e[0]), 330.7, LEVEL + 2.0, float(e[1]), 17.0, Parts.CONC * 0.9, Kit.M.CONCRETE, _conc(0.9))
		k.uncard()
	_in("wave")
	k.kind = Kit.LENS
	k.solid(Vector3(700.0, LEVEL, FAR), Vector3(2200.0, LEVEL + 3.0, BACK - 0.5), Kit.M.WATER, {"tint": Color(0.010, 0.015, 0.014), "takes": true, "b": Vector4(0.4, 0.0, 0.0, 0.56)}, {"sides": "t"})
	_in("far")
	c.strip_lamp(1580.0, 366.0, 448.0, FAR, 230.0, {"group": G.BEYOND, "r": 3.0, "shine": 5.0})

# ── 집수조 ─────────────────────────────────────────────────

func _basin() -> void:
	_in("deep")
	k.solid(Vector3(LEFT, BED, BACK), Vector3(RIGHT, BED + 3.6, GLASS + 2.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.32, "b": Vector4(206.0, 118.0, 0.8, 0.9), "wear": 0.6, "seed": 71}, {"sides": "t"})
	k.solid(Vector3(LEFT, LEVEL + 1.0, BACK - 20.0), Vector3(RIGHT, BED, BACK + 1.4), Kit.M.CONCRETE, _conc(0.45))
	for x in [LEFT - 18.0, RIGHT]:
		k.solid(Vector3(float(x), LEVEL, BACK), Vector3(float(x) + 18.0, foot, LIP - 8.0), Kit.M.CONCRETE, _conc(0.5), {"sides": "lr"})
	_in("wave")
	k.kind = Kit.LENS
	k.solid(Vector3(LEFT, LEVEL, BACK), Vector3(RIGHT, LEVEL + 3.0, GLASS), Kit.M.WATER, {"tint": Color(0.008, 0.012, 0.011), "takes": true, "b": Vector4(1.1, 0.05, 0.0, 0.62)}, {"sides": "t"})
	_in("near")
	for x in [LEFT - 18.0, RIGHT]:      # 물 위로 나온 테두리와 앞의 기둥
		k.solid(Vector3(float(x), RIM, BACK), Vector3(float(x) + 18.0, LEVEL, LIP + 4.0), Kit.M.CONCRETE, _conc(0.9), {"sides": "lrt"})
		k.solid(Vector3(float(x) - 1.0, RIM - 0.6, LIP - 8.0), Vector3(float(x) + 19.0, foot, LIP + 5.0), Kit.M.CONCRETE, _conc(0.9), {"sides": "lrt"})
	# 유리벽. 콘크리트 턱 위에 유리를 세우고 가는 쇠기둥과 테로 눌렀다
	k.solid(Vector3(LEFT, 576.0, GLASS - 2.0), Vector3(WEIR, foot, GLASS + 22.0), Kit.M.CONCRETE, _conc(0.8), {"sides": "t"})
	k.solid(Vector3(LEFT, RIM - 7.0, GLASS - 5.0), Vector3(WEIR, RIM, GLASS + 11.0), Kit.M.PAINT, _steel(1.1), {"sides": "t"})
	for x in [690.0, 962.0, 1096.0, 1204.0, 1478.0, 1640.0, 1760.0]:
		c.steel(Vector3(float(x), RIM, GLASS + 6.0), Vector3(float(x), 575.4, GLASS + 6.0), 4.6, 5.0, Cool.MACHINE * 1.1)
	k.card(GLASS + 1.0)      # 유리에 닿은 물의 가장자리
	k.block(Vector3(LEFT, LEVEL - 0.7, GLASS), Vector3(WEIR, LEVEL + 0.7, GLASS + 1.0), Kit.M.GLOW, {"tint": Cool.TUBE, "takes": false, "b": Vector4(0.085, 0.0, 0.0, 0.0)})
	k.uncard()

# 물속의 관과 등
func _sunk() -> void:
	_in("deep")
	for e in LAMPS:
		c.sunk_lamp(Vector3(e[0], e[1], e[2]), BED - Cool.SOLE, float(e[3]), {"group": G.WATER, "shine": 6.0})
	var skin_: Dictionary = {"tint": Cool.MACHINE * 1.6, "bend": 30.0, "wear": 0.6, "b": Vector4(0.9, 0.0, 0.0, 0.8)}
	# 배수관. 수조의 바닥을 따라가 오른쪽 벽을 뚫고 나간다. 왼쪽 끝에는 거름통을 씌웠다
	k.card(DRAIN + 13.0)
	c.run([Vector3(1392.0, 548.0, DRAIN), Vector3(RIGHT, 548.0, DRAIN)], 22.0, skin_)
	for x in [1420.0, 1610.0, 1846.0]:
		c.collar(Vector3(float(x), 548.0, DRAIN), 22.0, Vector3.RIGHT, Cool.MACHINE * 1.4, 8)
	c.rod(Vector3(1330.0, 548.0, DRAIN), Vector3(1392.0, 548.0, DRAIN), 28.0, Cool.MACHINE * 1.3)
	for i in 7:
		c.rod(Vector3(1336.0 + 8.0 * float(i), 548.0, DRAIN), Vector3(1339.0 + 8.0 * float(i), 548.0, DRAIN), 29.4, Cool.DEEP * 0.7)
	for x in [1470.0, 1700.0, 1950.0]:
		p.plate(Vector3(float(x) - 9.0, 566.0, DRAIN - 12.0), Vector3(float(x) + 9.0, BED - Cool.SOLE, DRAIN + 8.0), Cool.MACHINE, 0.5)
	k.uncard()
	# 바닥을 고루 젓는 가는 관들
	for e in [[486.0, 1060.0, -400.0], [700.0, 1190.0, -540.0]]:
		k.card(float(e[2]) + 4.0)
		c.run([Vector3(float(e[0]), LEVEL + 2.0, float(e[2])), Vector3(float(e[0]), 580.0, float(e[2])), Vector3(float(e[1]), 580.0, float(e[2]))], 8.0, {"tint": Cool.MACHINE * 1.5, "bend": 18.0, "wear": 0.6})
		k.uncard()

# 물을 대는 관. 왼쪽 벽에서 나와 천장 밑을 지나고, 두 군데에서 수조로 내려온다
func _feeds() -> void:
	_in("near")
	var y: float = 208.0
	var leg: Array = [770.0, 1016.0]
	var o: Dictionary = {"tint": PAINT, "bend": 34.0, "wear": 0.4, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	k.card(FEED + 12.0)
	c.run([Vector3(40.7, y, FEED), Vector3(float(leg[1]), y, FEED), Vector3(float(leg[1]), 436.0, FEED)], 20.0, o)
	c.run([Vector3(float(leg[0]), y, FEED), Vector3(float(leg[0]), 418.0, FEED)], 20.0, o)
	c.rod(Vector3(40.7, y, FEED), Vector3(48.0, y, FEED), 30.0, Cool.DEEP * 1.4)
	for x in [214.0, 470.0, 730.0, 810.0, 930.0]:
		c.collar(Vector3(float(x), y, FEED), 20.0, Vector3.RIGHT, PAINT * 0.8, 8)
	for e in [[leg[0], 262.0], [leg[1], 262.0], [leg[0], 416.0], [leg[1], 434.0]]:
		c.collar(Vector3(float(e[0]), float(e[1]), FEED), 20.0, Vector3.UP, PAINT * 0.8, 8)
	k.uncard()
	for x in [160.0, 420.0, 700.0, 940.0]:
		c.hold(float(x), y, FEED, 20.0, TOP + Cool.SOLE, Cool.MACHINE)
	w.gush(float(leg[0]), 418.0, LEVEL, FEED, 15.0, "wave")
	w.gush(float(leg[1]), 436.0, LEVEL, FEED, 4.0, "wave")

# ── 넘침 턱 ───────────────────────────────────────────────

func _weir() -> void:
	_in("near")
	var mid: float = (WEIR + RIGHT) * 0.5
	k.solid(Vector3(WEIR, LEVEL + 3.0, GLASS - 16.0), Vector3(RIGHT, foot, LIP), Kit.M.CONCRETE, _conc(0.7), {"sides": "l"})
	_in("wave")
	k.kind = Kit.LENS
	k.solid(Vector3(WEIR, LEVEL, GLASS - 1.0), Vector3(RIGHT - 1.0, LEVEL + 3.0, LIP + 1.0), Kit.M.WATER, {"tint": Color(0.016, 0.023, 0.021), "takes": true, "b": Vector4(0.62, 0.3, 1.0, 0.58)}, {"sides": "t"})
	# 턱의 앞면을 타고 흐르는 물의 막과, 그 앞으로 뛰어내린 몇 올
	_in("fall")
	k.solid(Vector3(WEIR + 1.0, LEVEL + 2.0, LIP), Vector3(RIGHT - 1.0, foot, LIP + 1.4), Kit.M.CONCRETE, _conc(0.46))
	for e in [[mid - 50.0, 54.0, 5.2], [mid + 48.0, 56.0, 4.2], [mid - 4.0, 60.0, 6.4]]:
		k.mark(Kit.K.STREAM, Vector3(float(e[0]), (LEVEL + gy) * 0.5, LIP + 1.4), Vector2(float(e[1]), (gy - LEVEL) * 0.5), Kit.F.WALL, Color(0.60, 0.60, 0.61), 0.85, Vector4(1.0, float(e[2]), 0.0, 0.0))
	k.mark(Kit.K.FOAM, Vector3(mid, gy - 6.0, LIP + 1.4), Vector2(100.0, 11.0), Kit.F.WALL, Color(0.92, 0.92, 0.94), 0.8, Vector4(9.0, 0.0, 0.0, 0.0))
	c._curtain(mid, 92.0, LEVEL + 1.0, foot, LIP + 5.0, 0.62, 0.045)
	# 떨어진 물이 들어가는 바닥의 긴 구멍. 쇠격자를 덮었다
	_in("near")
	k.solid(Vector3(WEIR - 2.0, gy - 1.6, LIP + 5.0), Vector3(RIGHT + 8.0, gy + 1.0, -58.0), Kit.M.PLAIN, Cool.DULL, {"sides": "t"})
	k.mass(Vector3(WEIR - 2.0, gy - 2.6, LIP + 5.0), Vector3(RIGHT + 8.0, gy, -58.0), {"sides": "t", "hollow": true})
	c.grating(WEIR - 2.0, RIGHT + 8.0, gy - 2.6, LIP + 5.0, -58.0, 2.0, Cool.MACHINE * 1.2)
	k.close()

# ── 배수 밸브 ──────────────────────────────────────────────

func _drain() -> void:
	_in("near")
	const Y: float = 548.0
	k.card(DRAIN + 13.0)
	c.run([Vector3(RIGHT + 18.7, Y, DRAIN), Vector3(2590.0, Y, DRAIN), Vector3(2590.0, foot, DRAIN)], 22.0, {"tint": PAINT, "bend": 40.0, "wear": 0.5, "b": Vector4(0.8, 0.0, 0.0, 0.2)})
	c.rod(Vector3(RIGHT + 18.7, Y, DRAIN), Vector3(RIGHT + 24.0, Y, DRAIN), 32.0, Cool.DEEP * 1.4)
	c.post(2590.0, foot - 4.0, foot, DRAIN, 34.0, Cool.DEEP * 1.4)
	for x in [2170.0, 2374.0, 2500.0]:
		c.collar(Vector3(float(x), Y, DRAIN), 22.0, Vector3.RIGHT, PAINT * 0.8, 10)
	w.gate_valve(Vector3(2262.0, Y, DRAIN), 22.0, {"tint": PAINT * 0.9, "wheel": Cool.MACHINE * 1.6})
	k.uncard()
	for x in [2144.0, 2344.0, 2476.0]:
		w.saddle(Vector3(float(x), Y, DRAIN), 22.0, foot)

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	_in("near")
	var at: Array[Vector3] = c.decks(map)
	var from: float = GLASS + 13.0
	c.hung(at[0].x, at[0].y, at[0].z, TOP + Cool.SOLE, [at[0].x + 18.0, at[0].y - 18.0])
	c.arm_deck(at[1].x, at[1].y, at[1].z, [1096.0, 1204.0], from, -84.0, 60.0)
	c.arm_deck(at[2].x, at[2].y, at[2].z, [1640.0, 1760.0], from, -84.0, 56.0)
	c.stand(at[3].x, at[3].y, at[3].z, foot, -84.0, 6.4, {"rail": 33.0})
	c.crossing(1122.0, 1178.0, at[1].z, BACK + 2.0, -84.0, Cool.MACHINE * 1.2, [-300.0, -520.0], LEVEL)
	c.crossing(1672.0, 1728.0, at[2].z, -436.0, -84.0, Cool.MACHINE * 1.2, [-420.0], LEVEL)
	# 다리가 닿는 뒷벽의 문
	_in("mid")
	k.card(BACK + 6.0)
	p.plate(Vector3(1120.0, at[1].z - 84.0, BACK), Vector3(1180.0, at[1].z + 3.0, BACK + 5.0), Cool.MACHINE * 1.5, 0.4)
	p.plate(Vector3(1126.0, at[1].z - 78.0, BACK + 4.0), Vector3(1174.0, at[1].z, BACK + 7.0), Cool.PANEL * 1.0, 0.5)
	c.rod(Vector3(1166.0, at[1].z - 40.0, BACK + 7.0), Vector3(1166.0, at[1].z - 40.0, BACK + 12.0), 2.6, Cool.MACHINE)
	k.uncard()
	_in("near")

# ── 얼룩 ──────────────────────────────────────────────────

func _stains() -> void:
	const WET: Color = Color(0.034, 0.039, 0.035)
	const LIME: Color = Color(0.235, 0.240, 0.215)
	Devices.new(k).stains(map, BACK, EDGE)
	# 물이 차 있던 높이와 그 위로 번진 물때
	_in("mid")
	k.mark(Kit.K.TIDE, Vector3((LEFT + RIGHT) * 0.5, LEVEL - 12.0, BACK), Vector2((RIGHT - LEFT) * 0.5, 15.0), Kit.F.WALL, Color(0.20, 0.20, 0.17), 0.8)
	k.mark(Kit.K.TIDE, Vector3((LEFT + RIGHT) * 0.5, LEVEL - 50.0, BACK), Vector2((RIGHT - LEFT) * 0.5, 9.0), Kit.F.WALL, Color(0.16, 0.165, 0.145), 0.5)
	for e in [[580.0, 360.0, 20.0, 120.0], [1064.0, 330.0, 26.0, 150.0], [1244.0, 390.0, 14.0, 90.0], [1642.0, 350.0, 22.0, 130.0], [1930.0, 300.0, 18.0, 180.0], [2320.0, 330.0, 24.0, 230.0], [2580.0, 280.0, 16.0, 180.0], [270.0, 300.0, 20.0, 200.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, WET, 1.0, Vector4(7.0, 0.35, 0.0, 0.0))
	for e in [[1070.0, 440.0, 50.0, 40.0], [1650.0, 440.0, 46.0, 38.0], [2330.0, 540.0, 60.0, 50.0]]:
		k.mark(Kit.K.SALT, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, LIME, 0.8)
	k.letters("tank", Vector3(318.0, 344.0, BACK), 50.0, Kit.F.WALL, Color(0.42, 0.44, 0.41), 0.78)
	k.letters("valve", Vector3(2262.0, 356.0, BACK), 46.0, Kit.F.WALL, Color(0.42, 0.44, 0.41), 0.78)
	_in("near")
	# 바닥의 물. 오른쪽으로 갈수록 넓어져 마지막에는 바닥을 거의 덮는다
	for e in [[620.0, -52.0, 70.0, 20.0], [1010.0, -48.0, 96.0, 24.0], [1420.0, -50.0, 150.0, 30.0], [1790.0, -40.0, 190.0, 40.0], [2240.0, -240.0, 230.0, 200.0], [2540.0, -330.0, 300.0, 300.0]]:
		k.mark(Kit.K.WET, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]) * 1.2, float(e[3]) * 1.3), Kit.F.TOP, Color.BLACK, 0.95)
		k.mark(Kit.K.POOL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)

	# 배수 밸브가 잠겨 있어 오른쪽 바닥에 물이 찼다. 둥근 물판을 겹쳐 가장자리가 들쭉날쭉하다
	_in("wave")
	for e in [[2176.0, -318.0, 78.0, 40.0], [2270.0, -236.0, 118.0, 76.0], [2372.0, -400.0, 170.0, 130.0], [2486.0, -226.0, 150.0, 112.0], [2560.0, -420.0, 150.0, 200.0], [2606.0, -190.0, 92.0, 116.0]]:
		k.solid(Vector3(float(e[0]) - float(e[2]), gy - 0.9, float(e[1]) - float(e[3])), Vector3(float(e[0]) + float(e[2]), gy + 1.0, float(e[1]) + float(e[3])), Kit.M.WATER, {"shape": Kit.S.CYL, "tint": Color(0.010, 0.015, 0.014), "takes": true, "b": Vector4(0.35, 0.0, 0.0, 0.52)}, {"sides": "t"})
	_in("near")

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	# 넘침 턱을 비추는 등
	c.batten(Vector3((WEIR + RIGHT) * 0.5, 156.0, -36.0), 46.0, 150.0, Vector3(0.0, 0.97, -0.24), TOP + Cool.SOLE, {"group": G.WEIR, "shine": 6.0, "inner": 26.0, "outer": 60.0})
	k.rect_light(Vector3((WEIR + RIGHT) * 0.5, 240.0, 150.0), Vector3(50.0, 0.0, 0.0), Vector3(0.0, 10.0, 10.0), Vector3(0.0, 0.74, -0.67), Cool.WHITE, 44.0, 14.0, 34.0, G.WEIR)      # 떨어지는 물을 앞에서 비추는, 보이지 않는 빛
	# 배수 밸브 위에 매단 갓등. 젖은 바닥에 비친다
	c.highbay(Vector3(2262.0, 268.0, DRAIN - 30.0), 24.0, 520.0, TOP + Cool.SOLE, {"group": G.REST})
	# 다리 끝의 문 위에 달린 등
	p.tube(Vector3(1150.0, 334.0, BACK + 9.0), 17.0, 70.0, G.REST, Cool.WHITE)
	# 물에서 올라오는 빛. 물속의 등만으로는 유리 너머가 먼저 하얗게 타므로 수면에서 한 번 더 올려 보낸다
	for e in [[660.0, 210.0, 1.0], [1262.0, 330.0, 1.6], [1780.0, 200.0, 1.0]]:
		k.rect_light(Vector3(float(e[0]), LEVEL - 3.0, -400.0), Vector3(float(e[1]), 0.0, 0.0), Vector3(0.0, 0.0, 220.0), Vector3(0.0, -1.0, 0.0), Cool.WHITE, float(e[2]), 30.0, 88.0, G.GLOW)
	c.fill(-200.0, 3200.0, 170.0, 0.24, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
	k.kind = Kit.LENS
	k.solid(Vector3(44.0, 488.0, -340.0), Vector3(47.0, 493.0, -316.0), Kit.M.LAMP, {"tint": Cool.TUBE, "b": Vector4(5.0, 0.0, 0.0, 0.0)}, {"sides": "r"})
	k.kind = Kit.SOLID
	k.rect_light(Vector3(53.0, 494.0, -328.0), Vector3(0.0, 0.0, 11.0), Vector3(2.4, 0.0, 0.0), Vector3(0.30, 0.95, 0.06), Cool.WHITE, 60.0, 66.0, 88.0, G.ENTRY)
