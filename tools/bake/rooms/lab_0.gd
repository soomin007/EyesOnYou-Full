extends RefCounted

# 연구소의 격납고(3막). SENTINEL 을 매달아 두던 자리이고, 여기서 SENTINEL 과 싸운다. 카메라는 배율 0.85 로 요원을 따라 위아래와 옆으로 다니고, 싸움이 번지면 0.76 까지 물러난다.
# 한가운데의 높은 칸이 벽 뒤로 깊이 물러나 있다. 그 천장의 광창에서 빛 한 줄기가 곧게 내려와 빈 요람과 맨 위의 발판을 비추고, 바닥으로 갈수록 어두워진다.
# 요람은 두 기둥 사이에 걸린 두꺼운 고리다. 병기는 게임이 그리므로 여기서는 비워 둔다. 앞을 막던 덧문 두 짝은 양옆으로 밀려나 레일에 걸려 있다. 등장 장면에 갈라지는 덧문도 같은 문짝을 구운 것이다(_leaves).
# 발판은 모두 요람 둘레의 정비탑에 달렸다. 왼쪽에는 불이 켜진 관측실이 있고, 오른쪽 관측실은 블라인드를 내렸다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsFacility)에서 읽는다. 증기 분출구 둘(x 480 과 1720)은 싸움의 둘째 고비에 게임이 놓는다(SentinelDirector). 그 자리의 해치와 바닥 밑의 증기관을 여기서 짓는다.
#     python tools/bake/bake.py shoot lab_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view lab_0 <그림.jpg> --cam "753,877;1100,650;1400,474,0.76"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Hangar: GDScript = preload("res://tools/bake/parts/Hangar.gd")
const Store: GDScript = preload("res://tools/bake/parts/Store.gd")
const Seal: GDScript = preload("res://tools/bake/parts/Seal.gd")

const EDGE: float = 9.0                          # 바닥 앞 끝이 게임 면보다 나온 길이
const BACK: float = -300.0                       # 뒷벽의 앞면
const DEEP: float = -760.0                       # 가운데 칸의 안쪽 벽
const TOP: float = -30.0                         # 천장의 아랫면. 카메라가 가장 높이 올라가면 먼 끝이 화면에 띠로 든다
const BAY: Vector2 = Vector2(800.0, 1400.0)      # 가운데 칸의 두 옆벽
const POST: float = -92.0                        # 정비탑 기둥의 앞면
const MASTS: Array = [890.0, 1310.0]             # 요람을 문 두 기둥
const MAST_Z: float = -112.0
const RING: Vector3 = Vector3(1100.0, 478.0, -190.0)      # 요람의 고리
const VENTS: Array = [480.0, 1720.0]             # 게임이 증기 분출구를 놓는 x
const LOOK_IN: Rect2 = Rect2(250.0, 384.0, 310.0, 168.0)      # 불이 켜진 관측실의 창
const SHUT: Rect2 = Rect2(1660.0, 384.0, 240.0, 168.0)        # 블라인드를 내린 창
const GATE_Y: float = 36.0                       # 덧문의 윗변
const GALLERY: float = 604.0                     # 관측실 앞을 지나는 벽 통로
const STAGE: Vector2 = Vector2(1100.0, 2600.0)   # 등장 장면에 쓸 덧문을 굽는 자리. 방에서 멀리 떨어진 빈 곳이다

# 빛 묶음(비트)
enum G { SKY = 1, GLOW = 2, WASH = 4, LAMP = 8, ROOM = 16, LOW = 32, FILL = 64, LEAF = 128 }

var k: RefCounted = null
var p: RefCounted = null
var h: RefCounted = null
var st: RefCounted = null
var se: RefCounted = null
var map: Dictionary = MapData.room("route_lab", 0)
var gy: float = MapData.ground_y(map)      # 바닥의 높이
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF & ~G.LEAF, "fog_lights": G.LOW | G.GLOW,
		"fog": 0.00040, "fog_g": 0.42, "amb": Vector4(0.0024, 0.0029, 0.0041, 0.024),
		"fog_tint": Vector4(0.86, 0.94, 1.12, 0.0), "fog_room": Vector4(-30.0, 1220.0, 0.4, 0.7),
	}

func zones() -> Dictionary:
	return {
		"deep": {"scale": 1.05, "spp": 80, "far": 3600.0},
		"wall": {"scale": 1.12, "spp": 80},
		"near": {"scale": 1.28, "spp": 72},
		"low": {"scale": 0.90, "spp": 64},
		"leaf": {"scale": 1.5, "spp": 96, "lights": G.LEAF, "fog": 0.0},
	}

func beams() -> Array:
	return [
		# 광창에서 내려오는 한 줄기. 요람과 기둥의 뒤에서 겹치므로 둘이 빛을 등지고 또렷이 선다
		{"name": "shaft", "from": Vector3(1100.0, TOP + 8.0, -470.0), "to": Vector3(1100.0, gy, -470.0), "wide": 15.0, "fog": 0.0022, "fog_lights": G.SKY, "behind": -240.0, "near": -240.0, "stop": -720.0, "eye": 1100.0, "order": [[-240.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": [], "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": [], "loose": ["leaf_l", "leaf_r"]}

# 덧문 두 짝은 방 밖에서 굽고 게임이 화면에 놓는다. moves 는 그림의 크기를 정할 때 화면에 드는 자리로 옮겨 보기 위한 것이다
func spots() -> Dictionary:
	return {"leaf_l": {"at": [STAGE.x, STAGE.y], "moves": [[0.0, -2100.0]]}, "leaf_r": {"at": [STAGE.x, STAGE.y], "moves": [[0.0, -2100.0]]}}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	h = Hangar.new(kit)
	st = Store.new(kit)
	se = Seal.new(kit)
	_in("near")
	_shell()
	_bay()
	_walls()
	_gates()
	_rooms()
	_sides()
	_masts()
	_towers()
	_steps()
	_props()
	_names()
	_lights()
	_under()
	_leaves()
	h.frost()
	h.keep_clean()

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

# ── 껍데기 ────────────────────────────────────────────────

func _shell() -> void:
	ground = p.ground(map, DEEP, EDGE, {"drain": false, "top": {"mat": Kit.M.PLAIN, "tint": Hangar.SLATE * 1.15, "b": Vector4(0.22, 0.0, 0.0, 0.0), "wear": 0.0, "r": 0.4, "takes": true}})
	h.deckplates(ground, map, DEEP, EDGE, [-60.0, 214.0, 398.0, 690.0, 846.0, 1032.0, 1168.0, 1354.0, 1606.0, 1838.0, 2010.0], [-74.0, -182.0, -300.0, -420.0, -590.0])
	h.rails(ground, 1100.0, 74.0, gy, DEEP + 6.0, -96.0)
	k.solid(Vector3(-400.0, TOP - 60.0, DEEP - 40.0), Vector3(2600.0, TOP, EDGE), Kit.M.PLAIN, {"tint": Hangar.DUSK * 1.7, "r": 0.4, "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": false}, {"sides": "b"})
	for x in [330.0, 700.0, 1500.0, 1880.0]:      # 천장의 보
		h.steel(Vector3(float(x), TOP + 15.0, BACK + 6.0), Vector3(float(x) + 0.01, TOP + 15.0, BACK + 7.0), 14.0, 1.0, Hangar.NAVY)

# 가운데의 깊은 칸. 두 옆벽을 따라 통로가 돌고, 안쪽 벽에는 요람과 이어졌던 둥근 받침판과 짐이 드나드는 문이 있다
func _bay() -> void:
	_in("deep")
	h.plating(BAY.x - 8.0, BAY.y + 8.0, DEEP, [[TOP + 6.0, 226.0, [1004.0, 1196.0]], [226.0, 770.0, [850.0, 1350.0]], [770.0, 930.0, [968.0, 1232.0]], [930.0, gy - 0.7, [900.0, 1300.0]]], Hangar.SLATE * 0.9)
	h.rosette(Vector3(1100.0, 500.0, DEEP + 5.0), 224.0)
	for e in [[Vector2(BAY.x, BACK), Vector2(BAY.x, DEEP)], [Vector2(BAY.y, DEEP), Vector2(BAY.y, BACK)]]:
		h.clad(e[0], e[1], TOP + SOLE_(), gy, [[TOP + 6.0, 150.0, [0.36, 0.72]], [150.0, 420.0, [0.5]], [420.0, 690.0, [0.28, 0.66]], [690.0, 960.0, [0.44]], [960.0, gy - 0.7, [0.32, 0.7]]], Hangar.SLATE * 0.92)
	# 칸을 도는 통로
	h.walk(Vector2(BAY.x + 44.0, BACK - 40.0), Vector2(BAY.x + 44.0, DEEP + 44.0), 772.0, Hangar.RAIL)
	h.walk(Vector2(BAY.y - 44.0, DEEP + 44.0), Vector2(BAY.y - 44.0, BACK - 40.0), 772.0, Hangar.RAIL)
	h.walk(Vector2(BAY.x + 44.0, DEEP + 44.0), Vector2(BAY.y - 44.0, DEEP + 44.0), 772.0, Hangar.RAIL)
	# 짐이 드나드는 문. 닫혀 있다
	h.freight(930.0, 1270.0, 930.0, gy, DEEP + 5.0)

func SOLE_() -> float:
	return 0.7

# 뒷벽. 가운데 칸의 양옆이고, 관측실의 창이 하나씩 났다
func _walls() -> void:
	_in("wall")
	h.plating(-6.0, BAY.x - 6.0, BACK, [
		[TOP + 6.0, 196.0, [250.0, 520.0]], [196.0, 384.0, [130.0, 420.0, 640.0]], [384.0, 552.0, [250.0, 560.0]], [552.0, 800.0, [190.0, 480.0]],
		[800.0, 1010.0, [330.0, 610.0]], [1010.0, gy - 0.7, [160.0, 420.0, 660.0]]], Hangar.SLATE, [LOOK_IN])
	h.plating(BAY.y + 6.0, 2206.0, BACK, [
		[TOP + 6.0, 196.0, [1690.0, 1960.0]], [196.0, 384.0, [1560.0, 1790.0, 2080.0]], [384.0, 552.0, [1660.0, 1900.0]], [552.0, 800.0, [1720.0, 2010.0]],
		[800.0, 1010.0, [1590.0, 1880.0]], [1010.0, gy - 0.7, [1540.0, 1780.0, 2040.0]]], Hangar.SLATE, [SHUT])
	h.jamb(738.0, 808.0, BACK, -226.0, TOP, gy, [214.0, 560.0, 846.0])
	h.jamb(1392.0, 1462.0, BACK, -226.0, TOP, gy, [214.0, 640.0, 930.0])
	# 관측실 앞의 벽 통로
	h.walk(Vector2(2.0, BACK + 50.0), Vector2(730.0, BACK + 50.0), GALLERY, Hangar.RAIL)
	h.walk(Vector2(1470.0, BACK + 50.0), Vector2(2198.0, BACK + 50.0), GALLERY, Hangar.RAIL)

# 열린 덧문. 칸의 위쪽을 가리던 두 짝이 레일을 따라 양옆으로 물러나 있다
func _gates() -> void:
	_in("wall")
	h.track(412.0, 1788.0, GATE_Y - 14.0, BACK, -200.0)
	h.gate(730.0, GATE_Y, -200.0, -1.0)
	h.gate(1470.0, GATE_Y, -200.0, 1.0)

# ── 관측실 ────────────────────────────────────────────────

func _rooms() -> void:
	_in("deep")
	var foot: float = 576.0
	var lid: float = 366.0
	var back: float = BACK - 150.0
	st.desk_room(LOOK_IN, BACK, foot, {"deep": 150.0, "power": 0.0, "group": G.ROOM, "left": 40.0, "right": 60.0})
	var wall: Dictionary = {"tint": Color(0.300, 0.335, 0.312), "takes": false}
	k.solid(Vector3(210.0, lid, back - 4.0), Vector3(620.0, foot - 129.0, back + 0.4), Kit.M.PLAIN, wall, {"sides": ""})
	k.solid(Vector3(210.0, lid - 6.0, back), Vector3(620.0, lid, BACK - 27.0), Kit.M.PLAIN, wall.merged({"tint": Color(0.20, 0.22, 0.21)}, true), {"sides": "b"})
	k.solid(Vector3(206.0, lid, back), Vector3(210.0, foot, BACK - 27.0), Kit.M.PLAIN, wall, {"sides": "r"})
	k.solid(Vector3(620.0, lid, back), Vector3(624.0, foot, BACK - 27.0), Kit.M.PLAIN, wall, {"sides": "l"})
	h.batten(Vector3(390.0, lid + 24.0, back + 74.0), 46.0, 44.0, Vector3(0.0, 1.0, 0.0), lid, {"group": G.ROOM, "inner": 62.0, "outer": 86.0, "shine": 5.0})
	for e in [[300.0, 1.0], [346.0, -1.0], [492.0, 1.0]]:      # 보던 사람들이 일어난 자리 그대로 비뚤게 남은 의자
		h.chair(float(e[0]), foot, back + 104.0, float(e[1]))
	# 오른쪽 관측실. 불이 꺼져 있고 블라인드가 삐딱하게 멈췄다
	k.solid(Vector3(1630.0, lid, BACK - 96.0), Vector3(1930.0, foot, BACK - 90.0), Kit.M.PLAIN, {"tint": Hangar.DUSK * 0.7, "takes": false}, {"sides": ""})
	_in("wall")
	k.card(BACK - 8.0)
	k.put(Kit.S.PLATES, Vector3(SHUT.get_center().x, 452.0, BACK - 9.0), Vector3(118.0, 64.0, 1.4), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 1.6), "tint": Hangar.SLATE * 1.5, "a": Vector4(4.6, 0.34, 0.8, 0.0), "takes": false})
	k.uncard()
	for e in [[LOOK_IN, 2], [SHUT, 1]]:
		_frame(e[0], int(e[1]))

# 관측창의 테와 세로 살
func _frame(w: Rect2, bars: int) -> void:
	var o: Dictionary = {"tint": Hangar.NAVY * 1.5, "r": 1.0, "takes": false}
	k.card(BACK + 9.0)
	for e in [[w.position.x - 9.0, w.position.y - 9.0, w.end.x + 9.0, w.position.y], [w.position.x - 9.0, w.end.y, w.end.x + 9.0, w.end.y + 9.0], [w.position.x - 9.0, w.position.y, w.position.x, w.end.y], [w.end.x, w.position.y, w.end.x + 9.0, w.end.y]]:
		k.block(Vector3(float(e[0]), float(e[1]), BACK - 4.0), Vector3(float(e[2]), float(e[3]), BACK + 9.0), Kit.M.PLAIN, o)
	k.uncard()
	k.card(BACK - 4.0)
	for i in bars:
		var x: float = lerpf(w.position.x, w.end.x, [0.31, 0.68][i] if bars == 2 else 0.58)
		k.block(Vector3(x - 3.0, w.position.y, BACK - 10.0), Vector3(x + 3.0, w.end.y, BACK - 3.0), Kit.M.PLAIN, o)
	k.uncard()

# ── 양 끝 벽 ──────────────────────────────────────────────

func _sides() -> void:
	_in("wall")
	k.solid(Vector3(-400.0, TOP - 60.0, BACK - 30.0), Vector3(-8.0, gy, 6.0), Kit.M.PLAIN, {"tint": Hangar.DUSK, "takes": false}, {"sides": ""})
	k.solid(Vector3(2208.0, TOP - 60.0, BACK - 30.0), Vector3(2600.0, gy, 6.0), Kit.M.PLAIN, {"tint": Hangar.DUSK, "takes": false}, {"sides": ""})
	h.clad(Vector2(0.0, 6.0), Vector2(0.0, BACK), TOP + SOLE_(), gy, [[TOP + 6.0, 250.0, [0.5]], [250.0, 520.0, [0.36]], [520.0, 790.0, [0.62]], [790.0, 1060.0, [0.4]], [1060.0, gy - 0.7, [0.3, 0.72]]], Hangar.SLATE * 0.86)
	h.clad(Vector2(2200.0, BACK), Vector2(2200.0, 6.0), TOP + SOLE_(), gy, [[TOP + 6.0, 210.0, [0.44]], [210.0, 480.0, [0.62]], [480.0, 760.0, [0.38]], [760.0, 1010.0, [0.56]], [1010.0, gy - 0.7, [0.34, 0.7]]], Hangar.SLATE * 0.86)

	# 요원이 들어온 문. 왼쪽 끝 벽의 발치에 있고 위에 등이 하나 켜져 있다
	h.side_door(0.0, gy, -214.0, -150.0, 1.0)
	k.kind = Kit.LENS
	k.solid(Vector3(0.0, gy - 118.0, -200.0), Vector3(4.0, gy - 112.0, -164.0), Kit.M.LAMP, {"tint": Hangar.LIT, "b": Vector4(5.0, 0.0, 0.0, 0.0)}, {"sides": "r"})
	k.kind = Kit.SOLID
	k.rect_light(Vector3(10.0, gy - 111.0, -182.0), Vector3(0.0, 0.0, 17.0), Vector3(2.4, 0.0, 0.0), Vector3(0.34, 0.94, 0.06), Hangar.ICE, 170.0, 66.0, 88.0, G.LAMP)
	# 오른쪽 끝 벽을 따라 오르내리는 굵은 관 셋. 바닥 밑의 기계실에서 올라와 천장으로 나간다
	for e in [[-236.0, 17.0], [-196.0, 11.0], [-150.0, 22.0]]:
		h.riser(2200.0 - float(e[1]) - 7.0, float(e[0]), float(e[1]), TOP, gy)

# ── 요람과 정비탑 ─────────────────────────────────────────

func _masts() -> void:
	_in("near")
	h.legs(MASTS, TOP + SOLE_(), gy, MAST_Z, [], 15.0)
	# 두 기둥의 머리를 잇는 보와, 요람을 끌어 올리는 줄
	h.steel(Vector3(float(MASTS[0]) - 40.0, 12.0, MAST_Z - 44.0), Vector3(float(MASTS[1]) + 40.0, 12.0, MAST_Z - 44.0), 17.0, 14.0, Hangar.NAVY * 1.2)
	k.card(RING.z + 2.0)
	for x in MASTS:
		for dx in [-6.0, 6.0]:
			p.rope(Vector3(float(x) + float(dx), 26.0, RING.z), Vector3(float(x) + float(dx), RING.y - 64.0, RING.z), 1.3)
	k.uncard()
	h.yoke(RING, 128.0, Vector2(float(MASTS[0]), float(MASTS[1])), TOP + SOLE_())
	h.lamp_rail(-60.0, 2260.0, 2.0, TOP, -34.0, [402.0, 838.0, 1346.0, 1812.0])

# 자료의 발판 하나를 자리로 찾는다. 돌려주는 것은 [왼쪽, 오른쪽, 윗면]
func _at(x: float, y: float) -> Vector3:
	for e in map["platforms"]:
		var c: Vector2 = e["pos"]
		if absf(c.x - x) < 1.0 and absf(c.y - y) < 1.0:
			var half: float = float(e["w"]) * 0.5
			return Vector3(c.x - half, c.x + half, c.y - 12.0)
	push_error("발판이 자료에 없다: %s, %s" % [x, y])
	return Vector3.ZERO

func _perch(x: float, y: float, cols: Array, z: float = POST, o: Dictionary = {}) -> void:
	var d: Vector3 = _at(x, y)
	h.perch(d.x, d.y, d.z, cols, z, o)

func _towers() -> void:
	_in("near")
	h.legs([250.0, 400.0], 664.0, gy, POST, [[700.0, 920.0], [980.0, 1196.0]])
	_perch(300.0, 668.0, [250.0, 400.0])
	_perch(340.0, 952.0, [250.0, 400.0])
	h.legs([655.0, 745.0], 596.0, gy, POST, [[640.0, 780.0], [780.0, 920.0]])
	_perch(700.0, 600.0, [655.0, 745.0])
	_perch(560.0, 812.0, [655.0])
	_perch(820.0, 940.0, [745.0])
	h.legs([1455.0, 1545.0], 596.0, gy, POST, [[640.0, 780.0], [930.0, 1070.0], [1070.0, 1200.0]])
	_perch(1500.0, 600.0, [1455.0, 1545.0])
	_perch(1640.0, 812.0, [1545.0])
	_perch(1290.0, 960.0, [1455.0], POST, {"drop": 176.0})
	h.legs([1790.0, 2010.0], 664.0, gy, POST, [[700.0, 900.0]])
	_perch(1900.0, 668.0, [1790.0, 2010.0])
	_perch(1760.0, 940.0, [1790.0])
	_perch(2060.0, 952.0, [2010.0])
	# 요람 앞의 두 발판은 요람을 문 기둥 사이에 걸렸다
	_perch(1100.0, 528.0, MASTS, MAST_Z)
	_perch(1100.0, 800.0, MASTS, MAST_Z)

# 바닥 가까이의 낮은 발판과 해치. 발판마다 다른 물건이 받친다
func _steps() -> void:
	_in("near")
	var a: Vector3 = _at(160.0, 1096.0)
	h.stand(a.x, a.y, a.z, gy - SOLE_(), -72.0, 6.4, {"solid": true, "rail": 33.0})
	_perch(620.0, 1096.0, [655.0])
	_perch(1580.0, 1096.0, [1545.0])
	for x in VENTS:
		var v: Vector3 = _at(float(x), 1220.0)
		h.hatch(v.x, v.y, gy)
	var m: Vector3 = _at(1100.0, 1220.0)
	h.hatch(m.x, m.y, gy, false)
	var b: Vector3 = _at(1100.0, 1096.0)
	h.scissor(b.x, b.y, b.z, gy - 12.0, -78.0)
	var c: Vector3 = _at(2040.0, 1096.0)
	st.rolling(c.x, c.y, c.z, gy - SOLE_(), -84.0, 6.4, 1.0)

# ── 벽가의 물건 ───────────────────────────────────────────

func _props() -> void:
	_in("wall")
	h.lockers([44.0, 96.0, 148.0, 200.0, 252.0], 1074.0, gy, BACK + 42.0, 36.0, [2])
	h.lockers([452.0, 520.0, 588.0], 1052.0, gy, BACK + 44.0, 38.0)
	h.spares([1846.0, 1944.0, 2042.0], gy, BACK + 44.0, 40.0, [1])
	h.lockers([1492.0, 1546.0, 1600.0], 1080.0, gy, BACK + 42.0, 36.0)

func _names() -> void:
	_in("wall")
	var paint := Color(0.42, 0.46, 0.56)
	k.letters("bay", Vector3(222.0, 214.0, BACK + 5.0), 46.0, Kit.F.WALL, paint, 0.72)
	k.letters("keep", Vector3(172.0, 274.0, BACK + 5.0), 27.0, Kit.F.WALL, paint * 0.9, 0.62)
	k.letters("7", Vector3(1780.0, 806.0, BACK + 5.0), 150.0, Kit.F.WALL, paint, 0.58)

# ── 빛 ────────────────────────────────────────────────────

func _lights() -> void:
	_in("deep")
	# 광창. 천장에 박은 유리를 살이 열두 칸으로 나눈다
	for i in 3:
		for j in 4:
			var a := Vector3(888.0 + 142.0 * float(i), TOP - 1.0, -690.0 + 150.0 * float(j))
			k.kind = Kit.LENS
			k.solid(a, a + Vector3(136.0, 3.0, 144.0), Kit.M.LAMP, {"tint": Hangar.LIT, "b": Vector4(5.0, 0.0, 0.0, 0.0), "r": 0.1}, {"sides": "b"})
			k.kind = Kit.SOLID
	k.solid(Vector3(872.0, TOP - 1.0, -706.0), Vector3(1328.0, TOP + 16.0, -696.0), Kit.M.PLAIN, {"tint": Hangar.NAVY, "takes": false}, {"sides": ""})
	k.rect_light(Vector3(1100.0, TOP + 7.0, -390.0), Vector3(212.0, 0.0, 0.0), Vector3(0.0, 0.0, 300.0), Vector3(0.0, 1.0, 0.0), Hangar.ICE, 44.0, 5.0, 10.0, G.SKY)
	k.rect_light(Vector3(1100.0, TOP + 7.0, -390.0), Vector3(212.0, 0.0, 0.0), Vector3(0.0, 0.0, 300.0), Vector3(0.0, 1.0, 0.0), Hangar.ICE, 2.2, 62.0, 88.0, G.GLOW)
	_in("wall")
	# 천장과 벽이 만나는 홈의 등. 벽의 위쪽이 밝고 아래로 갈수록 어두워진다
	se.cove(16.0, 726.0, TOP, BACK, 70.0, G.WASH)
	se.cove(1474.0, 2184.0, TOP, BACK, 58.0, G.WASH)
	# 벽 통로 밑의 형광등. 사물함과 걸이와 바닥의 안쪽을 비춘다
	for e in [[128.0, 104.0], [566.0, 88.0], [1640.0, 78.0], [2060.0, 106.0]]:
		p.tube(Vector3(float(e[0]), GALLERY + 12.0, BACK + 34.0), 40.0, float(e[1]), G.LAMP, Hangar.ICE)
	# 사물함과 걸이 사이의 벽등. 물건의 바로 위에 두면 그 윗면이 밝은 줄이 되어 디딜 턱으로 읽힌다
	for e in [[330.0, 1010.0, 92.0], [672.0, 990.0, 60.0], [1658.0, 1004.0, 76.0], [2120.0, 984.0, 86.0]]:
		h.hooded(Vector3(float(e[0]), float(e[1]), BACK + 5.0), 34.0, float(e[2]), G.LAMP)
	_in("near")
	for e in [[66.0, 0.17], [660.0, 0.27]]:
		h.fill(-200.0, 2400.0, float(e[0]), float(e[1]), {"group": G.FILL, "col": Hangar.ICE})

# ── 바닥 밑 ───────────────────────────────────────────────

func _under() -> void:
	var below: Dictionary = map.duplicate(true)
	below["steam_vents"] = VENTS.map(func(x: float) -> Dictionary: return {"x": x})
	h.undercroft(below, G.LOW, G.FILL, {"piers": [60.0, 330.0, 690.0, 880.0, 1320.0, 1500.0, 1850.0, 2140.0], "lamps": [[196.0, 46.0], [598.0, 52.0], [1100.0, 60.0], [1590.0, 40.0], [1990.0, 54.0]], "valves": [780.0, 1420.0]})

# ── 등장 장면의 덧문 ───────────────────────────────────────

# 게임 화면에 바로 얹는 그림이다. 깊이 0 에서 구워 카메라를 따라 밀리지 않게 한다. 원점은 두 짝이 맞물리는 변의 위 끝이다
func _leaves() -> void:
	for side in [-1.0, 1.0]:
		_in("leaf", "leaf_l" if float(side) < 0.0 else "leaf_r", Kit.MOVER)
		h.gate(STAGE.x, STAGE.y, 0.0, float(side), Hangar.SLATE, "")
	_in("leaf")
	k.rect_light(Vector3(STAGE.x, STAGE.y - 190.0, 250.0), Vector3(280.0, 0.0, 0.0), Vector3(0.0, 40.0, 40.0), Vector3(0.0, 0.74, -0.67), Hangar.ICE, 2.6, 52.0, 84.0, G.LEAF)
	_in("near")
