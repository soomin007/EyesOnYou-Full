extends RefCounted

# 서버 열람실(3막). 데이터를 창고에서 꺼내 읽던 방이다. 왼쪽의 출입 통제문을 지나면 긴 열람대가 유리벽을 따라 놓여 있고, 오른쪽 끝에 본실로 가는 유리문이 있다.
# 유리 너머는 랙을 네 층으로 쌓은 서고다. 랙과 랙 사이의 통로 하나만 끝이 밝다.
#
# 이 방의 빛은 책상 높이에 있다. 켜진 단말 화면들이 열람대와 바닥을 비추고, 위로 갈수록 어둡다. 유리 너머 통로 끝의 빛이 가장 먼 데서 하나 보인다.
#     python tools/bake/bake.py shoot server_hall_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view server_hall_0 <그림.jpg> --cam "640,440;1040,440;1440,440;1760,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const DataParts: GDScript = preload("res://tools/bake/parts/Data.gd")

const ROOM: String = "server_hall_0"
const LEFT: float = -320.0          # 짓는 양 끝
const RIGHT: float = 2720.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const SIDE: float = -8.0            # 왼쪽 벽의 안쪽 면
const BACK: float = -190.0          # 뒷벽의 앞면
const CEIL: float = 104.0           # 천장의 아랫면
const GATE := Rect2(256.0, 476.0, 176.0, 132.0)       # 출입 통제문
const VIEW := Rect2(570.0, 196.0, 1160.0, 349.0)      # 서고를 내다보는 유리벽
const NEXT := Rect2(1960.0, 330.0, 166.0, 278.0)      # 본실로 가는 유리문
const ROW: float = -430.0           # 서고 첫 줄의 복도 끝
const LANE := Vector2(1120.0, 1250.0)      # 끝이 밝은 통로의 양옆
const FAR_: float = -1500.0         # 그 통로의 끝

# 빛 묶음(비트)
enum G { READ = 1, LANE = 2, FILL = 8, DOOR = 16, LOW = 32, HALL = 64, NEXT = 128, ENTRY = 256 }

var k: RefCounted = null
var p: RefCounted = null
var w: RefCounted = null
var map: Dictionary = MapData.room("route_server_hall", 0)
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.LOW, "fog_lights": 0,
		"fog": 0.00040, "fog_g": 0.42, "amb": Vector4(0.0030, 0.0036, 0.0054, 0.026),
		"fog_tint": Vector4(0.74, 0.84, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 1.25, "spp": 72, "far": 9000.0, "together": 0.006, "lights": G.LANE | G.HALL | G.FILL},
		"lane": {"scale": 1.25, "spp": 72, "far": 9000.0, "lights": G.LANE | G.HALL | G.FILL},
		"near": {"scale": 1.7, "spp": 72},
		"lit": {"scale": 1.7, "spp": 72},
		"low": {"scale": 1.0, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}

func beams() -> Array:
	return [
		# 통로 끝의 빛이 안개에 번진 것. 먼 그림은 가라앉아 그려지지만 더해지는 빛은 그대로다
		{"name": "lane", "from": Vector3(1185.0, 430.0, FAR_ + 10.0), "to": Vector3(1185.0, 540.0, ROW - 40.0), "wide": 24.0, "fog_lights": G.LANE, "fog": 0.0100, "behind": -6000.0, "stop": FAR_, "near": ROW - 30.0, "soft": [40.0, 40.0, 40.0], "order": [[FAR_ + 14.0, 0.7], [-760.0, 0.3]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	w = DataParts.new(kit)
	D = w.decks(map)
	k.zone = "near"
	_shell()
	_stacks()
	_gate()
	_desk()
	_next()
	_decks()
	_exit()
	_lights()

# ── 방의 껍데기 ─────────────────────────────────────────────

func _shell() -> void:
	floor_ = w.data_floor(LEFT, RIGHT, GROUND, BACK, EDGE, [[LEFT, RIGHT, 34.0, EDGE - 14.0, 8, 8], [700.0, RIGHT, 53.0, EDGE - 34.0, 4, 9]])
	w.bed(LEFT, RIGHT, GROUND + 58.0, GROUND + 290.0, -90.0, EDGE)
	var wall: int = w.panels([LEFT, 36.0, 238.0, 450.0, 556.0, 846.0, 1040.0, 1430.0, 1744.0, 1946.0, 2140.0, 2420.0, RIGHT], CEIL - 34.0, GROUND + 8.0, BACK, [GATE, VIEW, NEXT],
		{"tint": DataParts.SHELL, "foot": 12.0, "b": Vector4(0.10, 0.70, 0.0, 0.0)})
	w.glazing(wall, VIEW, BACK, [846.0, 1040.0, 1430.0], [304.0], {"wide": 3.6, "tall": 6.0})
	w.glazing(wall, GATE, BACK, [], [], {"sill": false})
	w.glazing(wall, NEXT, BACK, [2043.0], [508.0], {"sill": false, "tall": 4.0})
	# 왼쪽 벽과 들어온 문
	var skin_: Dictionary = {"tint": DataParts.SHELL * 0.8, "r": 0.0, "takes": true, "b": Vector4(0.0, 0.6, 0.0, 0.0)}
	k.solid(Vector3(LEFT, CEIL - 4.0, BACK), Vector3(SIDE, GROUND, -20.0), Kit.M.PLAIN, skin_, {"sides": "r"})
	k.solid(Vector3(SIDE, GROUND - 94.0, -136.0), Vector3(SIDE + 4.0, GROUND, -76.0), Kit.M.PAINT, {"tint": DataParts.CAB * 1.3, "wear": 0.1, "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(SIDE + 4.0, GROUND - 88.0, -130.0), Vector3(SIDE + 6.0, GROUND - 2.0, -82.0), Kit.M.PAINT, {"tint": DataParts.CAB * 2.6, "wear": 0.1, "r": 0.4}, {"sides": "r"})
	w.ceiling(LEFT, RIGHT, CEIL, BACK, EDGE)
	k.letters("name", Vector3(116.0, 222.0, BACK), 32.0, Kit.F.WALL, Color(0.46, 0.51, 0.63), 1.0)
	k.letters("log", Vector3(116.0, 264.0, BACK), 20.0, Kit.F.WALL, Color(0.42, 0.46, 0.57), 1.0)

# ── 유리 너머의 서고 ─────────────────────────────────────────

func _stacks() -> void:
	k.zone = "mid"
	w.stack_front(520.0, 1790.0, GROUND, 4, ROW, [[LANE.x, LANE.y]], {"few": 0.10, "lit": 0.42, "tone": 1.9})
	w.stack_side(LANE.x, 1.0, GROUND, 4, ROW - 2.0, FAR_, {"few": 0.2, "lit": 0.5, "tone": 1.8})
	w.stack_side(LANE.y, -1.0, GROUND, 4, ROW - 2.0, FAR_, {"few": 0.2, "lit": 0.5, "tone": 1.8})
	w.aisle_end(LANE.x + 6.0, LANE.y - 6.0, GROUND - 276.0, GROUND, FAR_, 9.0, 20.0, G.LANE)
	# 서고의 먼 벽. 랙의 머리 위로만 보인다
	k.block(Vector3(-400.0, -260.0, -1760.0), Vector3(2900.0, GROUND, -1740.0), Kit.M.PLAIN, {"tint": DataParts.SHELL * 1.1, "r": 0.0, "takes": false, "b": Vector4(0.0, 0.5, 0.0, 0.0)})
	k.rect_light(Vector3(1160.0, 210.0, -1560.0), Vector3(1100.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, -0.45, -0.9).normalized(), DataParts.ICE, 2.6, 60.0, 88.0, G.HALL)
	k.rect_light(Vector3(1160.0, 128.0, BACK - 62.0), Vector3(640.0, 0.0, 0.0), Vector3(0.0, 0.0, 18.0), Vector3(0.0, 0.66, -0.75).normalized(), DataParts.ICE, 3.0, 62.0, 88.0, G.HALL)      # 유리벽 위에서 서고를 비추는 약한 등
	p.ladder(904.0, GROUND - 184.0 - 40.0, GROUND - 92.0, ROW - 6.0, 8.0, DataParts.CAB * 1.6)      # 복도와 복도를 잇는 사다리
	for e in [[-560.0, 196.0], [-900.0, 170.0]]:      # 랙의 머리 위를 지나는 케이블 선반
		k.block(Vector3(300.0, float(e[1]), float(e[0]) - 34.0), Vector3(2100.0, float(e[1]) + 13.0, float(e[0])), Kit.M.PLAIN, w.flat(DataParts.CAB * 0.7))
	k.solid(Vector3(300.0, GROUND, FAR_ - 40.0), Vector3(2100.0, GROUND + 8.0, BACK - 40.0), Kit.M.TILE, {"tint": Color(0.150, 0.170, 0.216), "b": Vector4(38.0, 38.0, 0.25, -0.5), "r": 0.0, "takes": true, "seed": 72}, {"sides": "t", "look": "floor"})
	k.zone = "near"

# ── 출입 통제문 ─────────────────────────────────────────────

func _gate() -> void:
	w.annex(GATE.position.x - 14.0, GATE.end.x + 14.0, GROUND, 160.0, BACK - 40.0, BACK - 190.0, 0.8, true, floor_)
	w.leaf(300.0, 341.0, GROUND - 96.0, GROUND, BACK - 184.0, 1.0)      # 안쪽의 닫힌 문
	w.leaf(343.0, 384.0, GROUND - 96.0, GROUND, BACK - 184.0, -1.0)
	for e in [[GATE.position.x + 5.0, GATE.position.x + 45.0, 1.0], [GATE.end.x - 45.0, GATE.end.x - 5.0, -1.0]]:      # 옆으로 열린 유리 날개
		w.leaf(float(e[0]), float(e[1]), GROUND - 92.0, GROUND, BACK - 22.0, float(e[2]))
	k.card(BACK + 4.0)
	k.block(Vector3(GATE.position.x - 8.0, GATE.position.y - 22.0, BACK - 1.0), Vector3(GATE.end.x + 8.0, GATE.position.y - 2.0, BACK + 5.0), Kit.M.PAINT, {"tint": DataParts.FRAME, "wear": 0.12, "r": 0.8})
	k.block(Vector3(GATE.position.x + 24.0, GATE.position.y - 14.0, BACK + 4.0), Vector3(GATE.end.x - 24.0, GATE.position.y - 9.0, BACK + 5.6), Kit.M.GLOW, {"tint": DataParts.LIT, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": false})
	k.uncard()
	k.rect_light(Vector3(GATE.get_center().x, GATE.position.y - 6.0, BACK + 7.0), Vector3(62.0, 0.0, 0.0), Vector3(0.0, 0.0, 3.0), Vector3(0.0, 0.94, 0.34).normalized(), DataParts.ICE, 20.0, 50.0, 82.0, G.ENTRY)
	k.rect_light(Vector3(GATE.get_center().x, GROUND - 152.0, BACK - 110.0), Vector3(60.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, 1.0, -0.3).normalized(), DataParts.ICE, 4.0, 56.0, 84.0, G.ENTRY)
	# 카드를 대는 기둥
	k.solid(Vector3(456.0, GROUND - 40.0, BACK + 14.0), Vector3(468.0, GROUND, BACK + 30.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.2, {"r": 1.0}), {"sides": "tl"})
	k.block(Vector3(458.0, GROUND - 37.0, BACK + 30.0), Vector3(466.0, GROUND - 29.0, BACK + 30.8), Kit.M.GLOW, {"tint": DataParts.LIT, "b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": false})

# ── 열람대 ─────────────────────────────────────────────────

func _desk() -> void:
	const TOP: float = 564.0
	w.counter(606.0, 1108.0, TOP, GROUND, -84.0, -134.0, [716.0, 850.0, 942.0])
	w.counter(1238.0, 1702.0, TOP, GROUND, -84.0, -134.0, [1330.0, 1486.0, 1570.0])
	for e in [[664.0, 1.0], [772.0, 0.75], [936.0, 0.0], [1040.0, 1.0], [1286.0, 0.6], [1398.0, 1.0], [1562.0, 0.0], [1640.0, 0.7]]:
		w.reader(Vector3(float(e[0]), TOP, -120.0), float(e[1]), G.READ)
	for e in [[704.0, -66.0], [996.0, -60.0], [1352.0, -64.0]]:
		w.stool(float(e[0]), GROUND, float(e[1]))

# ── 본실로 가는 유리문 ────────────────────────────────────────

func _next() -> void:
	w.annex(NEXT.position.x - 30.0, NEXT.end.x + 30.0, GROUND, 330.0, BACK - 40.0, BACK - 420.0, 0.8, true, floor_)
	w.leaf(1968.0, 2041.0, 514.0, GROUND, BACK - 4.0, 1.0)
	w.leaf(2045.0, 2118.0, 514.0, GROUND, BACK - 4.0, -1.0)
	k.rect_light(Vector3(2043.0, 292.0, BACK - 200.0), Vector3(80.0, 0.0, 0.0), Vector3(0.0, 0.0, 90.0), Vector3(0.0, 1.0, 0.24).normalized(), DataParts.ICE, 3.0, 60.0, 86.0, G.NEXT)
	k.card(BACK - 418.0)      # 복도 끝에 닫힌 두 짝 문
	k.block(Vector3(1984.0, GROUND - 104.0, BACK - 424.0), Vector3(2102.0, GROUND, BACK - 418.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.4))
	for e in [[1987.0, 2041.0], [2045.0, 2099.0]]:
		k.block(Vector3(float(e[0]), GROUND - 101.0, BACK - 419.0), Vector3(float(e[1]), GROUND - 2.0, BACK - 417.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.4))
		k.block(Vector3(float(e[0]) + 18.0, GROUND - 82.0, BACK - 418.0), Vector3(float(e[0]) + 34.0, GROUND - 44.0, BACK - 416.6), Kit.M.PLAIN, w.black())
	k.uncard()
	k.solid(Vector3(1932.0, 396.0, BACK - 128.0), Vector3(2154.0, 406.0, BACK - 98.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.1), {"sides": "tb"})      # 본실로 이어지는 케이블 선반이 복도 위를 지난다
	k.solid(Vector3(1932.0, 390.0, BACK - 250.0), Vector3(2154.0, 402.0, BACK - 212.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 0.9), {"sides": "tb"})

# ── 발판과 나가는 문 ─────────────────────────────────────────

func _decks() -> void:
	w.bridge(D[0].x, D[0].y, D[0].z, GROUND, {"feed": [D[0].x + 13.0, CEIL], "drop": [[640.0, 566.0, -100.0]]})
	w.bridge(D[1].x, D[1].y, D[1].z, GROUND, {"feed": [D[1].y - 16.0, CEIL], "drop": [[1262.0, 566.0, -100.0]]})
	w.bridge(D[2].x, D[2].y, D[2].z, GROUND)

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = floor_
	dev.mount(map, ROOM, BACK, Kit.M.PLAIN, {"tint": DataParts.SHELL * 0.8, "b": Vector4(0.0, 0.6, 0.0, 0.0), "r": 1.0, "takes": true})
	placed = dev.place(map, ROOM)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	w.recessed(Vector3(330.0, CEIL, -110.0), 64.0, 9.0, G.ENTRY)
	w.recessed(Vector3(1790.0, CEIL, -110.0), 54.0, 5.0, G.ENTRY)
	w.recessed(Vector3(960.0, CEIL, -110.0), 60.0, 0.0, G.ENTRY)
	w.recessed(Vector3(1300.0, CEIL, -110.0), 46.0, 0.0, G.ENTRY)
	k.zone = "low"
	k.rect_light(Vector3(1200.0, 340.0, 760.0), Vector3(1700.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), DataParts.ICE, 0.20, 70.0, 89.0, G.LOW)
	k.zone = "near"
	w.fill(-200.0, 2700.0, 150.0, 0.38, {"group": G.FILL, "col": DataParts.ICE})
