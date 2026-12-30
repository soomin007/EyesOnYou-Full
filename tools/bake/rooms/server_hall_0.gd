extends RefCounted

# 서버 열람실(3막). 데이터를 창고에서 꺼내 읽던 방이다. 왼쪽의 출입 통제문을 지나면 긴 열람대가 유리벽을 따라 놓여 있고, 오른쪽 끝에 본실로 가는 유리문이 있다.
# 유리벽이 끝나면(1744) 기록을 나르던 뒤쪽 통로가 이어진다. 레일 위의 이동 서가가 벽에 붙어 있고, 유리 너머에서는 기록을 꺼내는 기계가 카트리지 선반 앞에 멈춰 있다.
# 유리 너머는 랙을 네 층으로 쌓은 서고다. 랙과 랙 사이의 통로 하나만 끝이 밝다.
#
# 이 방의 빛은 책상 높이에 있다. 켜진 단말 화면들이 열람대와 바닥을 비추고, 위로 갈수록 어둡다. 유리 너머 통로 끝의 빛이 가장 먼 데서 하나 보인다.
#     python tools/bake/bake.py shoot server_hall_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view server_hall_0 <그림.jpg> --cam "640,440;1040,440;1440,440;1960,440;2400,440;3060,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const DataParts: GDScript = preload("res://tools/bake/parts/Data.gd")

const ROOM: String = "server_hall_0"
const LEFT: float = -320.0          # 짓는 양 끝
const RIGHT: float = 4020.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const SIDE: float = -8.0            # 왼쪽 벽의 안쪽 면
const BACK: float = -190.0          # 뒷벽의 앞면
const CEIL: float = 104.0           # 천장의 아랫면
const GATE := Rect2(256.0, 476.0, 176.0, 132.0)       # 출입 통제문
const VIEW := Rect2(570.0, 196.0, 1160.0, 349.0)      # 서고를 내다보는 유리벽
const PICK := Rect2(2236.0, 232.0, 356.0, 313.0)      # 기록을 꺼내는 기계가 보이는 창
const PICK_Z: float = -470.0        # 그 뒤 카트리지 선반의 앞면
const NEXT := Rect2(3260.0, 330.0, 166.0, 278.0)      # 본실로 가는 유리문
const ROW: float = -430.0           # 서고 첫 줄의 복도 끝
const LANE := Vector2(1120.0, 1250.0)      # 끝이 밝은 통로의 양옆
const FAR_: float = -1500.0         # 그 통로의 끝

# 빛 묶음(비트)
enum G { READ = 1, LANE = 2, FILL = 8, DOOR = 16, LOW = 32, HALL = 64, NEXT = 128, ENTRY = 256, PICK = 512 }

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
		"mid": {"scale": 1.25, "spp": 72, "far": 9000.0, "together": 0.006, "lights": G.LANE | G.HALL | G.FILL | G.PICK},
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
	_shelves()
	_picker()
	_pipe()
	_back_aisle()
	_next()
	_decks()
	_exit()
	_lights()

# ── 방의 껍데기 ─────────────────────────────────────────────

func _shell() -> void:
	floor_ = w.data_floor(LEFT, RIGHT, GROUND, BACK, EDGE, [[LEFT, RIGHT, 34.0, EDGE - 14.0, 8, 8], [700.0, RIGHT, 53.0, EDGE - 34.0, 4, 9]])
	w.bed(LEFT, RIGHT, GROUND + 58.0, GROUND + 290.0, -90.0, EDGE)
	var wall: int = w.panels([LEFT, 36.0, 238.0, 450.0, 556.0, 846.0, 1040.0, 1430.0, 1744.0, 2196.0, 2632.0, 3002.0, 3246.0, 3440.0, 3720.0, RIGHT], CEIL - 34.0, GROUND + 8.0, BACK, [GATE, VIEW, PICK, NEXT],
		{"tint": DataParts.SHELL, "foot": 12.0, "b": Vector4(0.10, 0.70, 0.0, 0.0)})
	w.glazing(wall, VIEW, BACK, [846.0, 1040.0, 1430.0], [304.0], {"wide": 3.6, "tall": 6.0})
	w.glazing(wall, GATE, BACK, [], [], {"sill": false})
	w.glazing(wall, PICK, BACK, [2468.0], [], {"wide": 3.6, "tall": 6.0})
	w.glazing(wall, NEXT, BACK, [3343.0], [508.0], {"sill": false, "tall": 4.0})
	# 왼쪽 벽과 들어온 문
	var skin_: Dictionary = {"tint": DataParts.SHELL * 0.8, "r": 0.0, "takes": true, "b": Vector4(0.0, 0.6, 0.0, 0.0)}
	k.solid(Vector3(LEFT, CEIL - 4.0, BACK), Vector3(SIDE, GROUND, -20.0), Kit.M.PLAIN, skin_, {"sides": "r"})
	k.solid(Vector3(SIDE, GROUND - 94.0, -136.0), Vector3(SIDE + 4.0, GROUND, -76.0), Kit.M.PAINT, {"tint": DataParts.CAB * 1.3, "wear": 0.1, "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(SIDE + 4.0, GROUND - 88.0, -130.0), Vector3(SIDE + 6.0, GROUND - 2.0, -82.0), Kit.M.PAINT, {"tint": DataParts.CAB * 2.6, "wear": 0.1, "r": 0.4}, {"sides": "r"})
	w.ceiling(LEFT, RIGHT, CEIL, BACK, EDGE)
	k.letters("name", Vector3(122.0, 222.0, BACK), 34.0, Kit.F.WALL, DataParts.SIGN, 1.0)
	k.letters("log", Vector3(122.0, 264.0, BACK), 23.0, Kit.F.WALL, DataParts.SIGN * 0.9, 1.0)
	w.sign_lamp(122.0, 192.0, 78.0, BACK, 7.5, G.ENTRY)
	k.letters("keep", Vector3(2008.0, 262.0, BACK), 30.0, Kit.F.WALL, DataParts.SIGN, 1.0)
	w.sign_lamp(2008.0, 228.0, 70.0, BACK, 7.5, G.ENTRY)

# ── 유리 너머의 서고 ─────────────────────────────────────────

func _stacks() -> void:
	k.zone = "mid"
	w.stack_front(520.0, 1790.0, GROUND, 4, ROW, [[LANE.x, LANE.y]], {"few": 0.7, "lit": 0.46, "tone": 1.9})
	w.stack_side(LANE.x, 1.0, GROUND, 4, ROW - 2.0, FAR_, {"few": 0.34, "lit": 0.42, "tone": 1.8})
	w.stack_side(LANE.y, -1.0, GROUND, 4, ROW - 2.0, FAR_, {"few": 0.34, "lit": 0.42, "tone": 1.8})
	w.aisle_end(LANE.x + 6.0, LANE.y - 6.0, GROUND - 276.0, GROUND, FAR_, 9.0, 20.0, G.LANE)
	# 서고의 먼 벽. 랙의 머리 위로만 보인다
	k.block(Vector3(-400.0, -260.0, -1760.0), Vector3(3000.0, GROUND, -1740.0), Kit.M.PLAIN, {"tint": DataParts.SHELL * 1.1, "r": 0.0, "takes": false, "b": Vector4(0.0, 0.5, 0.0, 0.0)})
	k.rect_light(Vector3(1160.0, 210.0, -1560.0), Vector3(1100.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, -0.45, -0.9).normalized(), DataParts.ICE, 2.6, 60.0, 88.0, G.HALL)
	k.rect_light(Vector3(1160.0, 128.0, BACK - 62.0), Vector3(640.0, 0.0, 0.0), Vector3(0.0, 0.0, 18.0), Vector3(0.0, 0.66, -0.75).normalized(), DataParts.ICE, 3.0, 62.0, 88.0, G.HALL)      # 유리벽 위에서 서고를 비추는 약한 등
	for e in [[-560.0, 196.0], [-900.0, 170.0]]:      # 랙의 머리 위를 지나는 케이블 선반
		k.block(Vector3(300.0, float(e[1]), float(e[0]) - 34.0), Vector3(2100.0, float(e[1]) + 13.0, float(e[0])), Kit.M.PLAIN, w.flat(DataParts.CAB * 0.7))
	w.lane_floor(500.0, 1920.0, GROUND, BACK - 40.0, FAR_ - 36.0)      # 양옆의 두 문 너머까지 깔면 그 방의 바닥과 한 높이에서 겹쳐, 밝은 바닥이 비스듬히 잘려 보인다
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
	for e in [[664.0, 1.0], [772.0, 0.75], [936.0, 0.0], [1040.0, 1.0], [1292.0, 0.0], [1436.0, 1.0], [1522.0, 0.8]]:
		w.reader(Vector3(float(e[0]), TOP, -120.0), float(e[1]), G.READ)
	for e in [[704.0, -66.0], [996.0, -60.0], [1604.0, -58.0]]:
		w.stool(float(e[0]), GROUND, float(e[1]))

# ── 기록을 나르는 뒤쪽 통로 ─────────────────────────────────────

# 레일 위에서 옆으로 미는 이동 서가. 앞을 보는 것은 저마다 폭이 다른 옆판이고, 한 자리가 벌어져 속의 카트리지가 보인다. 벽에 붙어 있어서 길 앞으로는 나오지 않는다.
func _shelves() -> void:
	const TOP: float = 514.0
	const FRONT: float = -112.0
	const REAR: float = -186.0
	for z in [FRONT - 12.0, REAR + 14.0]:      # 바닥에 묻힌 레일
		k.block(Vector3(1766.0, GROUND - 1.2, float(z) - 2.0), Vector3(2150.0, GROUND + 0.4, float(z) + 2.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.2))
	var d: RandomNumberGenerator = w.dice(Vector3(1776.0, TOP, FRONT))
	var x: float = 1776.0
	for wide in [36.0, 44.0, 30.0, 52.0, -58.0, 40.0, 34.0, 46.0]:      # 음수는 벌어진 자리다
		if float(wide) < 0.0:
			_open_aisle(x, x - float(wide), TOP, REAR)
			x -= float(wide)
			continue
		var a: float = x + 0.8
		var b: float = x + float(wide) - 0.8
		var tint: Color = DataParts.SHELL * d.randf_range(0.42, 0.56)
		k.mass(Vector3(a, TOP, REAR), Vector3(b, GROUND, FRONT), {"sides": "tlr", "tol": 5.0})
		k.block(Vector3(a, TOP, REAR), Vector3(b, GROUND - 4.0, FRONT), Kit.M.PLAIN, {"tint": tint, "r": 0.8, "takes": true, "b": Vector4(0.0, 0.5, 0.0, 0.0)})
		k.block(Vector3(a + 2.0, GROUND - 4.4, REAR + 4.0), Vector3(b - 2.0, GROUND + 0.2, FRONT - 5.0), Kit.M.PLAIN, w.black())
		k.block(Vector3(a + 4.0, TOP + 8.0, FRONT), Vector3(b - 4.0, TOP + 17.0, FRONT + 0.8), Kit.M.PLAIN, w.flat(DataParts.SHELL * 1.1))      # 무엇이 들었는지 적는 이름표
		k.close()
		k.card(FRONT + 4.0)      # 서가를 미는 손잡이 바퀴
		var c := Vector3((a + b) * 0.5, 562.0, FRONT + 4.0)
		w.disc(c, 9.4, 0.9, Kit.M.PLAIN, w.flat(DataParts.CAB * 1.7))
		w.disc(c + Vector3(0.0, 0.0, 0.8), 7.6, 0.6, Kit.M.PLAIN, w.flat(tint * 0.8))
		var turn: float = d.randf_range(0.0, TAU)
		for i in 3:
			var t: float = turn + TAU * float(i) / 3.0
			w.bar(c + Vector3(0.0, 0.0, 1.6), c + Vector3(8.4 * cos(t), 8.4 * sin(t), 1.6), 0.9, 0.7, DataParts.CAB * 1.9, Kit.M.PLAIN)
		k.uncard()
		x += float(wide)

# 벌어진 자리. 양옆 서가의 속에 칸마다 카트리지가 꽂혀 있고 몇 칸은 비었다.
func _open_aisle(x0: float, x1: float, top: float, rear: float) -> void:
	k.card(rear + 3.0)
	k.block(Vector3(x0, top, rear), Vector3(x1, GROUND, rear + 2.0), Kit.M.PLAIN, w.black())
	var d: RandomNumberGenerator = w.dice(Vector3(x0, top, rear))
	for i in 5:
		var y: float = top + 16.0 + 16.0 * float(i)
		k.block(Vector3(x0 + 2.0, y, rear + 1.0), Vector3(x1 - 2.0, y + 1.6, rear + 5.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.6))
		_tapes(x0 + 4.0, x1 - 4.0, y, rear + 4.0, 11.0, 0.72, d)
	k.uncard()

# 칸 하나에 꽂힌 카트리지. 한 덩어리로 꽂힌 것이 폭이 저마다 다르고 사이가 빈다. full 은 칸이 찬 몫이다.
func _tapes(x0: float, x1: float, foot: float, z: float, high: float, full: float, d: RandomNumberGenerator) -> void:
	var x: float = x0 + d.randf_range(0.0, 5.0)
	while x < x1 - 4.0:
		var e: float = minf(x + d.randf_range(6.0, 26.0), x1)
		if d.randf() < full:
			k.block(Vector3(x, foot - high * d.randf_range(0.80, 1.0), z - 3.0), Vector3(e, foot, z), Kit.M.PLAIN, w.flat(DataParts.SHELL * d.randf_range(0.34, 0.82)))
			k.block(Vector3(x + 0.8, foot - high * 0.52, z - 0.4), Vector3(e - 0.8, foot - high * 0.36, z + 0.4), Kit.M.PLAIN, w.flat(DataParts.SHELL * d.randf_range(0.9, 1.5)))
		x = e + d.randf_range(0.8, 3.0)

# 유리 너머의 기록실. 바닥에서 천장까지 카트리지가 꽂혀 있고, 레일에 선 기계가 선반 앞에 멈춰 있다. 기계에 달린 등 하나가 그 앞의 칸만 비춘다.
func _picker() -> void:
	const A: float = 2196.0
	const B: float = 2640.0
	const AT: float = 2404.0      # 기계가 선 자리
	const HAND: float = 372.0     # 집게의 높이
	k.zone = "mid"
	w.annex(A, B, GROUND, 420.0, BACK - 40.0, PICK_Z - 12.0, 0.5)
	k.card(PICK_Z)
	k.block(Vector3(A, 180.0, PICK_Z - 12.0), Vector3(B, GROUND, PICK_Z - 8.0), Kit.M.PLAIN, w.black())
	var d: RandomNumberGenerator = w.dice(Vector3(A, HAND, PICK_Z))
	var y: float = 206.0
	while y < GROUND - 6.0:
		k.block(Vector3(A, y, PICK_Z - 8.0), Vector3(B, y + 1.8, PICK_Z), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.5))
		_tapes(A + 4.0, B - 4.0, y, PICK_Z - 1.0, 13.0, 0.78, d)
		y += 19.0
	for x in [2262.0, 2371.0, 2516.0, 2588.0]:      # 선반의 기둥. 간격이 저마다 다르다
		k.block(Vector3(float(x) - 1.6, 180.0, PICK_Z - 6.0), Vector3(float(x) + 1.6, GROUND, PICK_Z + 1.4), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.7))
	k.uncard()
	var z: float = PICK_Z + 74.0
	k.card(z)
	for r in [[190.0, 198.0], [GROUND - 7.0, GROUND - 1.0]]:      # 기계가 달리는 위아래의 레일
		k.block(Vector3(A, float(r[0]), z - 8.0), Vector3(B, float(r[1]), z - 2.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.4))
	k.block(Vector3(AT - 7.0, 196.0, z - 10.0), Vector3(AT + 7.0, GROUND - 6.0, z), Kit.M.PLAIN, w.flat(DataParts.SHELL * 0.62))
	k.block(Vector3(AT - 2.2, 200.0, z), Vector3(AT + 2.2, GROUND - 18.0, z + 1.0), Kit.M.PLAIN, w.black())
	k.block(Vector3(AT - 30.0, GROUND - 26.0, z - 14.0), Vector3(AT + 26.0, GROUND - 7.0, z + 3.0), Kit.M.PLAIN, w.flat(DataParts.SHELL * 0.5))      # 레일을 무는 대차
	k.block(Vector3(AT - 16.0, HAND - 19.0, z - 6.0), Vector3(AT + 34.0, HAND + 17.0, z + 5.0), Kit.M.PLAIN, w.flat(DataParts.SHELL * 0.86))      # 오르내리는 상자
	k.block(Vector3(AT - 10.0, HAND - 13.0, z + 4.0), Vector3(AT + 12.0, HAND + 3.0, z + 5.8), Kit.M.PLAIN, w.black())
	k.block(Vector3(AT + 30.0, HAND - 6.0, z - 20.0), Vector3(AT + 58.0, HAND, z - 14.0), Kit.M.PLAIN, w.flat(DataParts.SHELL * 1.0))      # 선반으로 뻗은 집게와 반쯤 나온 카트리지
	k.block(Vector3(AT + 52.0, HAND - 10.0, z - 26.0), Vector3(AT + 72.0, HAND + 3.0, z - 12.0), Kit.M.PLAIN, w.flat(DataParts.SHELL * 1.7))
	k.block(Vector3(AT + 16.0, HAND - 12.0, z + 4.0), Vector3(AT + 28.0, HAND - 9.4, z + 6.0), Kit.M.GLOW, {"tint": DataParts.LIT, "b": Vector4(0.42, 0.0, 0.0, 0.0), "takes": false})
	k.uncard()
	k.rect_light(Vector3(AT + 24.0, HAND - 24.0, z - 8.0), Vector3(16.0, 0.0, 0.0), Vector3(0.0, 5.0, 0.0), Vector3(0.24, 0.16, -0.95).normalized(), DataParts.ICE, 30.0, 52.0, 84.0, G.PICK)
	k.rect_light(Vector3((A + B) * 0.5, 190.0, PICK_Z + 130.0), Vector3(170.0, 0.0, 0.0), Vector3(0.0, 0.0, 14.0), Vector3(0.0, 0.80, -0.60).normalized(), DataParts.ICE, 3.2, 60.0, 88.0, G.PICK)
	k.zone = "near"
	# 창 앞의 좁은 받는 자리. 화면 하나는 꺼져 있다
	const TOP: float = 564.0
	w.counter(2262.0, 2446.0, TOP, GROUND, -96.0, -140.0, [2352.0])
	w.reader(Vector3(2300.0, TOP, -126.0), 0.0, G.READ)
	w.reader(Vector3(2398.0, TOP, -126.0), 0.8, G.READ)

# 서고를 식히는 굵은 관. 천장에서 내려와 창 위를 지나고, 벽을 비스듬히 타고 내려가 바닥 밑으로 들어간다.
func _pipe() -> void:
	const Z: float = BACK + 15.0
	const R: float = 8.0
	var tint: Color = Color(0.190, 0.214, 0.276)
	var was: int = k._p.size()
	w.run([Vector3(1806.0, CEIL - 6.0, Z), Vector3(1806.0, 178.0, Z), Vector3(2764.0, 178.0, Z), Vector3(2974.0, 326.0, Z), Vector3(3222.0, 326.0, Z), Vector3(3222.0, GROUND + 4.0, Z)],
		R, {"bend": 22.0, "tint": tint, "wear": 0.12, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
	w.settle(was)
	k.card(Z + R + 1.0)
	for e in [[Vector3(1806.0, 130.0, Z), Vector3.UP], [Vector3(2070.0, 178.0, Z), Vector3.RIGHT], [Vector3(2618.0, 178.0, Z), Vector3.RIGHT], [Vector3(2884.0, 262.6, Z), Vector3(210.0, 148.0, 0.0)], [Vector3(3026.0, 326.0, Z), Vector3.RIGHT], [Vector3(3222.0, 470.0, Z), Vector3.UP]]:
		w.collar(e[0], R, e[1], DataParts.CAB * 1.9)
	k.uncard()
	for x in [1932.0, 2212.0, 2548.0, 3132.0]:      # 벽에 붙든 받침
		var y: float = 178.0 if float(x) < 2764.0 else 326.0
		k.solid(Vector3(float(x) - 3.0, y + R, BACK), Vector3(float(x) + 3.0, y + R + 5.0, Z + R), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.6), {"sides": "bl"})

# 통로의 끝. 낮은 서랍장의 한 칸이 열려 있고, 디스크 상자를 실은 카트가 서 있다. 바닥에는 기록지가 흩어져 있다.
func _back_aisle() -> void:
	const TOP: float = 548.0
	k.mass(Vector3(2762.0, TOP, -186.0), Vector3(2946.0, GROUND, -138.0), {"sides": "tlr", "tol": 5.0})
	k.block(Vector3(2762.0, TOP, -186.0), Vector3(2946.0, GROUND - 4.0, -138.0), Kit.M.PLAIN, {"tint": DataParts.SHELL * 0.46, "r": 0.8, "takes": true, "b": Vector4(0.0, 0.5, 0.0, 0.0)})
	k.block(Vector3(2766.0, GROUND - 4.4, -182.0), Vector3(2942.0, GROUND + 0.2, -143.0), Kit.M.PLAIN, w.black())
	var x: float = 2765.0
	for wide in [52.0, 70.0, 56.0]:
		for i in 3:
			if float(wide) == 70.0 and i == 1:
				continue      # 열린 칸
			var y: float = TOP + 5.0 + 14.6 * float(i)
			k.block(Vector3(x + 1.2, y, -139.0), Vector3(x + float(wide) - 1.2, y + 12.6, -137.0), Kit.M.PLAIN, w.flat(DataParts.SHELL * 0.58, {"r": 0.6}))
			k.block(Vector3(x + float(wide) * 0.5 - 8.0, y + 3.0, -137.4), Vector3(x + float(wide) * 0.5 + 8.0, y + 4.8, -135.4), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.4))
		x += float(wide) + 1.0
	k.close()
	k.solid(Vector3(2820.0, TOP + 20.0, -138.0), Vector3(2886.0, TOP + 32.0, -112.0), Kit.M.PLAIN, w.flat(DataParts.SHELL * 0.62, {"r": 0.6}), {"sides": "tlr"})
	k.block(Vector3(2823.0, TOP + 18.6, -135.0), Vector3(2883.0, TOP + 21.0, -115.0), Kit.M.PLAIN, w.black())
	var d: RandomNumberGenerator = w.dice(Vector3(2820.0, TOP, -112.0))
	for i in 5:
		k.block(Vector3(2827.0 + 11.0 * float(i), TOP + 13.0 + d.randf_range(0.0, 4.0), -128.0), Vector3(2833.0 + 11.0 * float(i), TOP + 22.0, -120.0), Kit.M.PLAIN, w.flat(DataParts.SHELL * d.randf_range(0.8, 1.4)))
	# 카트
	const CX: float = 3034.0
	k.card(-104.0)
	for y in [GROUND - 9.0, GROUND - 33.0]:
		k.block(Vector3(CX, float(y), -132.0), Vector3(CX + 58.0, float(y) + 2.4, -104.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.2, {"r": 0.6}))
	for x1 in [CX + 1.0, CX + 55.4]:
		k.block(Vector3(float(x1), GROUND - 46.0, -106.4), Vector3(float(x1) + 1.6, GROUND - 5.0, -104.8), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.2))
	k.block(Vector3(CX - 3.0, GROUND - 47.0, -106.6), Vector3(CX + 3.0, GROUND - 45.0, -104.6), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.6))
	for x1 in [CX + 7.0, CX + 50.0]:
		w.disc(Vector3(float(x1), GROUND - 3.2, -105.4), 3.2, 1.0, Kit.M.PLAIN, w.black())
	k.uncard()
	for e in [[CX + 5.0, 24.0, 15.0, GROUND - 33.0, 0.62], [CX + 31.0, 21.0, 19.0, GROUND - 33.0, 0.50], [CX + 8.0, 19.0, 11.0, GROUND - 48.0, 0.74], [CX + 12.0, 34.0, 14.0, GROUND - 9.0, 0.44]]:      # 디스크 상자
		k.solid(Vector3(float(e[0]), float(e[3]) - float(e[2]), -128.0), Vector3(float(e[0]) + float(e[1]), float(e[3]), -109.0), Kit.M.PLAIN, w.flat(DataParts.SHELL * float(e[4]), {"r": 0.7}), {"sides": "tlr"})
		k.block(Vector3(float(e[0]) + 3.0, float(e[3]) - float(e[2]) * 0.62, -109.4), Vector3(float(e[0]) + 13.0, float(e[3]) - float(e[2]) * 0.30, -108.6), Kit.M.PLAIN, w.flat(DataParts.SHELL * 1.3))
	# 소화기함
	k.solid(Vector3(3162.0, 486.0, BACK), Vector3(3188.0, 536.0, BACK + 13.0), Kit.M.PAINT, {"tint": DataParts.SHELL * 0.7, "wear": 0.16, "r": 1.0}, {"sides": "tlr"})
	k.block(Vector3(3166.0, 491.0, BACK + 12.4), Vector3(3184.0, 526.0, BACK + 13.6), Kit.M.PLAIN, w.black())
	k.bar(Kit.S.CYL, Vector3(3175.0, 499.0, BACK + 13.8), Vector3(3175.0, 525.0, BACK + 13.8), 4.2, 4.2, Kit.M.PLAIN, w.flat(DataParts.SHELL * 0.9))
	# 흩어진 기록지
	for i in 9:
		var at := Vector3(2906.0 + 27.0 * float(i) + d.randf_range(-12.0, 12.0), GROUND - 0.5 - 0.06 * float(i), d.randf_range(-104.0, -44.0))
		k.put(Kit.S.BOX, at, Vector3(5.0, 0.25, 7.0), Kit.M.PLAIN, {"tint": DataParts.SHELL * d.randf_range(1.0, 1.7), "r": 0.0, "takes": false, "b": Vector4.ZERO, "rot": Vector3(0.0, d.randf_range(0.0, 180.0), 0.0)})

# ── 본실로 가는 유리문 ────────────────────────────────────────

func _next() -> void:
	w.annex(NEXT.position.x - 30.0, NEXT.end.x + 30.0, GROUND, 330.0, BACK - 40.0, BACK - 420.0, 0.8, true, floor_)
	w.leaf(3268.0, 3341.0, 514.0, GROUND, BACK - 4.0, 1.0)
	w.leaf(3345.0, 3418.0, 514.0, GROUND, BACK - 4.0, -1.0)
	k.rect_light(Vector3(3343.0, 292.0, BACK - 200.0), Vector3(80.0, 0.0, 0.0), Vector3(0.0, 0.0, 90.0), Vector3(0.0, 1.0, 0.24).normalized(), DataParts.ICE, 3.0, 60.0, 86.0, G.NEXT)
	k.card(BACK - 418.0)      # 복도 끝에 닫힌 두 짝 문
	k.block(Vector3(3284.0, GROUND - 104.0, BACK - 424.0), Vector3(3402.0, GROUND, BACK - 418.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.4))
	for e in [[3287.0, 3341.0], [3345.0, 3399.0]]:
		k.block(Vector3(float(e[0]), GROUND - 101.0, BACK - 419.0), Vector3(float(e[1]), GROUND - 2.0, BACK - 417.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.4))
		k.block(Vector3(float(e[0]) + 18.0, GROUND - 82.0, BACK - 418.0), Vector3(float(e[0]) + 34.0, GROUND - 44.0, BACK - 416.6), Kit.M.PLAIN, w.black())
	k.uncard()
	k.solid(Vector3(3232.0, 396.0, BACK - 128.0), Vector3(3454.0, 406.0, BACK - 98.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.1), {"sides": "tb"})      # 본실로 이어지는 케이블 선반이 복도 위를 지난다
	k.solid(Vector3(3232.0, 390.0, BACK - 250.0), Vector3(3454.0, 402.0, BACK - 212.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 0.9), {"sides": "tb"})

# ── 발판과 나가는 문 ─────────────────────────────────────────

func _decks() -> void:
	w.bridge(D[0].x, D[0].y, D[0].z, GROUND, {"feed": [D[0].x + 13.0, CEIL], "drop": [[640.0, 566.0, -100.0]]})
	w.bridge(D[1].x, D[1].y, D[1].z, GROUND, {"feed": [D[1].y - 16.0, CEIL], "drop": [[1262.0, 566.0, -100.0]]})
	w.bridge(D[2].x, D[2].y, D[2].z, GROUND, {"feed": [D[2].x + 30.0, CEIL]})
	w.bridge(D[3].x, D[3].y, D[3].z, GROUND)
	w.bridge(D[4].x, D[4].y, D[4].z, GROUND, {"feed": [D[4].y - 22.0, CEIL]})
	w.bridge(D[5].x, D[5].y, D[5].z, GROUND)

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
	w.recessed(Vector3(2008.0, CEIL, -110.0), 58.0, 7.0, G.ENTRY)
	w.recessed(Vector3(2800.0, CEIL, -110.0), 48.0, 0.0, G.ENTRY)
	w.recessed(Vector3(3052.0, CEIL, -110.0), 62.0, 8.0, G.ENTRY)
	w.recessed(Vector3(960.0, CEIL, -110.0), 60.0, 0.0, G.ENTRY)
	w.recessed(Vector3(1300.0, CEIL, -110.0), 46.0, 0.0, G.ENTRY)
	k.zone = "low"
	k.rect_light(Vector3(1800.0, 340.0, 760.0), Vector3(2300.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), DataParts.ICE, 0.20, 70.0, 89.0, G.LOW)
	k.zone = "near"
	w.fill(-200.0, 4000.0, 150.0, 0.38, {"group": G.FILL, "col": DataParts.ICE})
