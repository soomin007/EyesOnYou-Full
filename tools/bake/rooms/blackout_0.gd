extends RefCounted

# 통신 두절 구역(2막). 시설의 통신 장비가 들어찬 높은 홀이다. 두 벌로 굽는다. 하나는 천장의 등 여섯과 장비가 모두 켜진 모습이고,
# 하나는 전기가 끊겨 모두 꺼진 모습이다. 게임이 구역마다 둘 사이를 오간다(scripts/stage/StageOutage.gd).
# 왼쪽에는 문이 반쯤 벌어진 채 층 사이에 멈춘 화물 승강기가 있고, 옆의 벽에는 수화기가 줄 끝에 늘어진 전화가 걸려 있다.
# 가운데에는 회선을 보여 주는 상황판이 있고 그 앞에 고치다 만 작업대가 그대로 서 있다.
#
# 꺼졌을 때의 빛은 모두 방 밖에서 온다. 승강기 카의 비상등이 문틈으로 새어 바닥에 눕고, 높은 창으로 마당의 빛이 들고, 나가는 문 뒤의
# 계단참이 밝다. 그 위에 어둠이 한 겹 더 덮이므로(assets/shaders/blackout.gdshader) 벽을 장비보다 밝게 두었다.
#     python tools/bake/bake.py shoot blackout_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view blackout_0 <그림.jpg> --cam "640,440;1130,440;1630,440;2120,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const CommsParts: GDScript = preload("res://tools/bake/parts/Comms.gd")

const ROOM: String = "blackout_0"
const LEFT: float = -320.0          # 짓는 양 끝
const RIGHT: float = 3140.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const SIDE: float = -8.0            # 왼쪽 벽의 안쪽 면. 요원이 들어온 문이 있다
const BACK: float = -190.0          # 뒷벽의 앞면
const CEIL: float = 36.0            # 천장의 아랫면
const TRAY: float = 100.0           # 천장 밑 케이블 선반의 밑면. 등보다 위에 있어야 등 밑의 벽에 그늘이 지지 않는다
const WEST := Rect2(1004.0, 300.0, 372.0, 140.0)       # 마당을 내다보는 높은 창 둘
const EAST := Rect2(1884.0, 300.0, 442.0, 140.0)
const BOARD := Rect2(1446.0, 236.0, 352.0, 204.0)      # 꺼진 상황판
const LIFT: float = 402.0           # 승강기 문의 가운데
const WING: float = -1500.0         # 마당 건너 건물의 앞면
const PALE := Color(0.88, 1.0, 0.92)        # 막 2의 형광등
const CYAN := Color(0.30, 0.86, 1.0)        # VEIL 이 켠 상황판
const POWER: float = 210.0          # 천장의 등 하나의 세기
const LINES: Array = [              # 상황판에 그려진 회선
	[Vector2(0.03, 0.10), Vector2(0.38, 0.10), Vector2(0.38, 0.30), Vector2(0.97, 0.30)],
	[Vector2(0.52, 0.08), Vector2(0.90, 0.08)],
	[Vector2(0.06, 0.24), Vector2(0.22, 0.24), Vector2(0.22, 0.48), Vector2(0.70, 0.48)],
	[Vector2(0.30, 0.62), Vector2(0.86, 0.62), Vector2(0.86, 0.46)],
	[Vector2(0.44, 0.62), Vector2(0.44, 0.88), Vector2(0.95, 0.88)],
	[Vector2(0.62, 0.76), Vector2(0.62, 0.88)]]

# 빛 묶음(비트)
enum G { CAR = 1, WIN = 2, FILL = 8, DOOR = 16, LOW = 32, OUT = 64, LIVE = 128, L0 = 256, L1 = 512, L2 = 1024, L3 = 2048, L4 = 4096, L5 = 8192 }
const BULBS: int = G.L0 | G.L1 | G.L2 | G.L3 | G.L4 | G.L5      # 게임이 켜고 끄는 천장의 등 여섯(LAMPS)

var k: RefCounted = null
var p: RefCounted = null
var w: RefCounted = null
var map: Dictionary = MapData.room("route_blackout", 0)
var LAMPS: Array = map["outage"]["lamps"]
var LAMP_Y: float = map["outage"]["y"]
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF & ~(G.LOW | G.OUT | BULBS), "fog_lights": 0,
		"again": {"x": [LEFT, RIGHT], "lights": BULBS, "scale": 0.8, "zones": ["near"]},
		"fog": 0.00046, "fog_g": 0.42, "amb": Vector4(0.0036, 0.0043, 0.0040, 0.026),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 1.2, "spp": 72, "far": 9000.0, "together": 0.006, "lights": G.OUT | G.CAR},
		"near": {"scale": 1.7, "spp": 72},
		"lit": {"scale": 1.7, "spp": 72, "lights": 0xFFFF & ~(G.LOW | G.OUT), "lit": true},      # 켜진 등의 유리와 상황판의 불빛. 등이 켜진 모습에만 있다
		"low": {"scale": 1.0, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}

func beams() -> Array:
	return LAMPS.map(func(x: float) -> Dictionary:
		var at := Vector3(x, LAMP_Y + 6.0, -50.0)
		return {"name": "bulb%d" % int(x), "from": at, "to": at + Vector3(0.0, 330.0, 0.0), "wide": 44.0, "fog_lights": G.L0 << LAMPS.find(x), "order": [[0.0, 1.0]], "lit": true}) + [
		# 높은 창으로 비스듬히 드는 빛
		{"name": "west", "from": Vector3(WEST.get_center().x + 8.0, 310.0, BACK), "to": Vector3(WEST.get_center().x - 26.0, 600.0, -40.0), "wide": 32.0, "fog_lights": G.WIN, "fog": 0.0012, "behind": -6000.0, "stop": BACK, "soft": [40.0, 60.0, 80.0], "order": [[-150.0, 0.5], [-92.0, 0.5]]},
		{"name": "east", "from": Vector3(EAST.get_center().x + 8.0, 310.0, BACK), "to": Vector3(EAST.get_center().x - 26.0, 600.0, -40.0), "wide": 36.0, "fog_lights": G.WIN, "fog": 0.0012, "behind": -6000.0, "stop": BACK, "soft": [40.0, 60.0, 80.0], "order": [[-150.0, 0.5], [-92.0, 0.5]]},
		# 마당에 낀 안개가 불 켜진 창 둘레에서 빛난다. 먼 그림은 가라앉아 그려지지만 더해지는 빛은 그대로라서, 어둠이 덮여도 창의 불이 남는다
		{"name": "yard", "from": Vector3(1720.0, 330.0, WING + 30.0), "to": Vector3(1720.0, 570.0, WING + 30.0), "wide": 72.0, "fog_lights": G.OUT, "fog": 0.0040, "behind": BACK - 60.0, "stop": WING, "near": WING + 220.0, "soft": [20.0, 20.0, 40.0], "order": [[WING + 20.0, 1.0]]},
		# 승강기 카 속에 고인 비상등의 빛. 문짝과 탑이 그 위에 그려지므로 벌어진 틈으로만 보인다
		{"name": "car", "from": Vector3(LIFT + 4.0, 506.0, -206.0), "to": Vector3(LIFT + 2.0, 566.0, -190.0), "wide": 34.0, "fog_lights": G.CAR, "fog": 0.0100, "behind": -6000.0, "near": -168.0, "stop": -246.0, "eye": 640.0, "soft": [4.0, 4.0, 10.0], "order": [[-166.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE], "moves": [],
		"bulbs": {"x": LAMPS, "from": -9000.0, "ramp": 1.0, "reach": 230.0, "rest": 1.0}}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	w = CommsParts.new(kit)
	D = w.decks(map)
	k.zone = "near"
	_shell()
	_outside()
	_lift()
	_wall()
	_decks()
	_exit()
	_below()
	_wear()
	_lights()

# ── 방의 껍데기 ─────────────────────────────────────────────

func _shell() -> void:
	floor_ = w.access_floor(LEFT, RIGHT, GROUND, BACK, EDGE, map["spikes"], {"top": {"tint": Color(0.150, 0.174, 0.162), "b": Vector4(38.0, 38.0, 0.35, -0.6), "r": 0.0, "takes": true, "seed": 71}})
	var wall: int = w.panels([LEFT, 132.0, 330.0, 494.0, 706.0, 982.0, 1190.0, 1400.0, 1622.0, 1840.0, 2106.0, 2372.0, 2760.0, RIGHT], CEIL - 34.0, GROUND + 8.0, BACK, [WEST, EAST, Rect2(332.0, 420.0, 160.0, 188.0)],
		{"tint": Color(0.214, 0.246, 0.229), "foot": 15.0, "b": Vector4(0.22, 0.62, 0.0, 0.0)})
	for e in [WEST, EAST]:      # 창이 뚫린 벽의 두께
		var h: Rect2 = e
		k.face(wall, "r", Vector3(h.position.x - 6.0, h.position.y, BACK - 41.6), Vector3(h.position.x, h.end.y, BACK - 1.6))
		k.face(wall, "l", Vector3(h.end.x, h.position.y, BACK - 41.6), Vector3(h.end.x + 6.0, h.end.y, BACK - 1.6))
		k.face(wall, "t", Vector3(h.position.x, h.end.y, BACK - 41.6), Vector3(h.end.x, h.end.y + 6.0, BACK - 1.6))
	# 왼쪽 벽과 들어온 문
	k.mass(Vector3(LEFT, CEIL - 4.0, BACK), Vector3(SIDE, GROUND, -20.0), {"sides": "r"})
	k.block(Vector3(LEFT, CEIL - 4.0, BACK), Vector3(SIDE, GROUND, -20.0), Kit.M.PLAIN, {"tint": Color(0.176, 0.203, 0.189), "b": Vector4(0.2, 0.3, 0.0, 0.0), "takes": true})
	k.close()
	k.solid(Vector3(SIDE, GROUND - 94.0, -136.0), Vector3(SIDE + 4.0, GROUND, -76.0), Kit.M.PAINT, {"tint": CommsParts.CASE * 1.3, "wear": 0.1, "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(SIDE + 4.0, GROUND - 88.0, -130.0), Vector3(SIDE + 6.0, GROUND - 2.0, -82.0), Kit.M.PAINT, {"tint": CommsParts.CASE * 2.6, "wear": 0.1, "r": 0.4}, {"sides": "r"})
	w.lid(LEFT, RIGHT, CEIL, BACK, EDGE)

# ── 마당 건너 ───────────────────────────────────────────────

func _outside() -> void:
	k.zone = "mid"
	w.far_wing(120.0, 3420.0, GROUND, WING, BACK - 40.0,
		[[690.0, 2, 0.50, 3, 0], [1180.0, 4, 0.64, 1, 0], [1690.0, 1, 0.46, 2, 0], [2016.0, 3, 0.70, 4, 0], [2640.0, 2, 0.54, 1, 0], [946.0, 1, 0.34, 3, 1], [2250.0, 2, 0.52, 2, 1]],
		[[144.0, 7, 0], [846.0, 4, 0], [1492.0, 2, 0], [1768.0, 3, 0], [2250.0, 5, 0], [2796.0, 7, 0], [144.0, 10, 1], [1024.0, 15, 1], [2406.0, 12, 1]], G.OUT)
	k.zone = "near"

# ── 승강기와 벽에 붙은 것 ─────────────────────────────────────

func _lift() -> void:
	w.lift(LIFT, [300.0, 512.0], CEIL - 8.0, GROUND, -150.0, BACK, {"power": 26.0, "group": G.CAR})

func _wall() -> void:
	w.phone(572.0, 518.0, BACK)
	for r in [[WEST, [1096.0, 1238.0]], [EAST, [2012.0, 2098.0, 2232.0]]]:
		var h: Rect2 = r[0]
		w.sash(h.position.x, h.end.x, h.position.y, h.end.y, BACK, r[1], [], {"tint": CommsParts.CASE * 1.3})
	k.card(BACK - 8.0)
	w.blind(1239.0, 1374.0, WEST.position.y, 392.0, BACK - 12.0)
	w.blind(2013.0, 2097.0, EAST.position.y, 426.0, BACK - 12.0)
	k.uncard()
	w.dead_board(BOARD, BACK, 4, 3, [[0, 2]], LINES)
	# 천장 밑을 지나는 케이블 선반
	w.ladder_tray(514.0, 2576.0, TRAY, -92.0, -112.0, [[2576.0, 540.0, -96.3, 1.8], [2576.0, 1212.0, -100.5, 2.4], [2576.0, 1740.0, -104.9, 2.0], [2576.0, 700.0, -108.2, 1.4]], [600.0, 1010.0, 1420.0, 1830.0, 2240.0], CEIL)
	for i in LAMPS.size():
		_lamp(LAMPS[i], G.L0 << i)
	_alive()

# 천장에 매단 형광등. 꺼진 모습은 평소의 그림에 있고, 켜진 유리와 거기서 나오는 빛은 켜진 그림에만 있다.
func _lamp(x: float, group: int) -> void:
	const HALF: float = 58.0
	var y: float = LAMP_Y
	w.dead_lamp(x, HALF, y, -60.0, CEIL)
	k.zone = "lit"
	k.card(-54.0)
	k.kind = Kit.LENS
	k.bar(Kit.S.CYL, Vector3(x - HALF + 4.0, y + 3.8, -60.0), Vector3(x + HALF - 4.0, y + 3.8, -60.0), 1.9, 1.9, Kit.M.LAMP, {"tint": PALE, "b": Vector4(5.0, 0.0, 0.0, 0.0), "takes": false})
	k.kind = Kit.SOLID
	k.uncard()
	k.zone = "near"
	k.rect_light(Vector3(x, y + 6.0, -58.0), Vector3(HALF, 0.0, 0.0), Vector3(0.0, 0.0, 3.0), Vector3(0.0, 1.0, 0.06).normalized(), PALE, POWER, 74.0, 89.0, group)

# 전기가 들어온 장비. 상황판의 회선이 하늘색으로 켜지고 랙마다 작은 불이 들어온다.
func _alive() -> void:
	k.zone = "lit"
	k.card(BACK + 12.0)
	k.kind = Kit.LENS
	for e in LINES:
		var pts: Array = (e as Array).map(func(q: Vector2) -> Vector2: return BOARD.position + Vector2(12.0, 12.0) + q * (BOARD.size - Vector2(24.0, 24.0)))
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			k.block(Vector3(minf(a.x, b.x) - 1.0, minf(a.y, b.y) - 1.0, BACK + 9.0), Vector3(maxf(a.x, b.x) + 1.0, maxf(a.y, b.y) + 1.0, BACK + 10.4), Kit.M.GLOW, {"tint": CYAN, "b": Vector4(2.2, 0.0, 0.0, 0.0), "takes": false})
		for q in [pts[0], pts[-1]]:
			k.put(Kit.S.BOX, Vector3((q as Vector2).x, (q as Vector2).y, BACK + 10.4), Vector3(3.2, 3.2, 0.5), Kit.M.GLOW, {"tint": CYAN, "b": Vector4(3.6, 0.0, 0.0, 0.0), "takes": false})
	k.uncard()
	k.card(-9.0)
	var d := RandomNumberGenerator.new()
	d.seed = 28
	for e in [[621.0, 739.0, 566.0], [1141.0, 1221.0, 566.0], [2191.0, 2329.0, 566.0], [2472.0, 2572.0, 566.0]]:      # 랙의 양 끝과 불이 켜지는 높이
		var x: float = float(e[0]) + 5.0
		while x < float(e[1]) - 4.0:
			for n in 1 + d.randi() % 3:
				k.put(Kit.S.BOX, Vector3(x + 2.8 * float(n), float(e[2]) + 7.0 * float(d.randi() % 3), -9.4), Vector3(0.8, 0.8, 0.4), Kit.M.GLOW, {"tint": CYAN if d.randf() < 0.55 else PALE, "b": Vector4(d.randf_range(1.6, 3.2), 0.0, 0.0, 0.0), "takes": false})
			x += 20.0
	k.kind = Kit.SOLID
	k.uncard()
	k.zone = "near"
	k.rect_light(Vector3(BOARD.get_center().x, BOARD.get_center().y, BACK + 14.0), Vector3(BOARD.size.x * 0.44, 0.0, 0.0), Vector3(0.0, BOARD.size.y * 0.40, 0.0), Vector3(0.0, 0.18, 0.98).normalized(), CYAN, 7.0, 60.0, 88.0, G.L3)

# ── 발판 ───────────────────────────────────────────────────

func _decks() -> void:
	# 장비 랙 여섯 대. 머리를 덮은 케이블 통이 곧 발판이다
	w.trough(D[0].x, D[0].y, D[0].z, D[0].z + 9.0)
	w.racks([621.0, 641.0, 661.0, 681.0, 700.0, 719.0, 739.0], D[0].z + 8.0, GROUND, "omoome")
	w.cooler(902.0, 957.0, D[1].z, GROUND, [D[1].x, D[1].y])
	w.runway(D[2].x, D[2].y, D[2].z, D[2].z + 26.0, [1160.0, 1206.0])
	w.racks([1141.0, 1161.0, 1181.0, 1201.0, 1221.0], D[2].z + 26.0, GROUND, "moom", -10.0, -46.0, {"top": true})
	w.work_stand(D[3].x, D[3].y, D[3].z, GROUND)
	w.trough(D[4].x, D[4].y, D[4].z, D[4].z + 12.0)
	w.battery([1653.0, 1684.0, 1715.0, 1747.0], D[4].z + 11.0, GROUND)
	w.cooler(1937.0, 2023.0, D[5].z, GROUND, [D[5].x, D[5].y])
	w.trough(D[6].x, D[6].y, D[6].z, D[6].z + 9.0)
	w.racks([2191.0, 2211.0, 2230.0, 2250.0, 2270.0, 2290.0, 2309.0, 2329.0], D[6].z + 8.0, GROUND, "moemoom")
	w.runway(D[7].x, D[7].y, D[7].z, D[7].z + 26.0, [2494.0, 2548.0])
	w.racks([2472.0, 2492.0, 2512.0, 2532.0, 2552.0, 2572.0], D[7].z + 26.0, GROUND, "mooom", -10.0, -46.0, {"lit": 2.4, "top": true})

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = floor_
	dev.mount(map, ROOM, BACK, Kit.M.PLAIN, {"tint": Color(0.150, 0.172, 0.160), "b": Vector4(0.2, 0.4, 0.0, 0.0), "r": 1.0, "takes": true})
	placed = dev.place(map, ROOM)
	w.side_leak(Devices.exit_at(map).x - 62.0, GROUND, -168.0, -82.0, 134.0, 13.0, 11.0, G.LIVE)

# ── 바닥 밑 ────────────────────────────────────────────────

func _below() -> void:
	k.zone = "low"
	w.cellar(LEFT, RIGHT, GROUND + 40.0, GROUND + 290.0, EDGE)
	k.rect_light(Vector3(1380.0, 340.0, 760.0), Vector3(1900.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), CommsParts.WHITE, 0.20, 70.0, 89.0, G.LOW)
	k.zone = "near"

# ── 때와 글자 ───────────────────────────────────────────────

func _wear() -> void:
	k.letters("floor", Vector3(332.0, GROUND - 84.0, -150.0), 38.0, Kit.F.WALL, Color(0.045, 0.056, 0.051), 0.85)
	const GRIME := Color(0.070, 0.080, 0.074)
	for e in [[1030.0, 442.0, 18.0, 54.0], [1352.0, 442.0, 10.0, 40.0], [2296.0, 442.0, 22.0, 60.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + float(e[3]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, GRIME, 0.5, Vector4(7.0, 0.0, 0.0, 0.0))

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	# 높은 창으로 드는 바깥의 빛. 넓고 부드러워 창살의 그림자가 서지 않는다
	for e in [[WEST, 1.0], [EAST, 1.15]]:
		var h: Rect2 = e[0]
		k.rect_light(Vector3(h.get_center().x + 60.0, 40.0, BACK - 330.0), Vector3(h.size.x * 0.62, 0.0, 0.0), Vector3(0.0, 90.0, -60.0), Vector3(-0.10, 0.66, 0.74).normalized(), CommsParts.WHITE, 5.0 * float(e[1]), 50.0, 76.0, G.WIN)
	# 마당 건너 건물의 벽을 어렴풋이 드러내는 보안등
	for e in [[760.0, 340.0], [1610.0, 300.0], [2480.0, 420.0]]:
		k.rect_light(Vector3(float(e[0]), GROUND - 230.0, WING + 210.0), Vector3(float(e[1]), 0.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(0.0, 0.62, -0.78).normalized(), CommsParts.WHITE, 0.75, 60.0, 86.0, G.OUT)
	for e in [[-200.0, 900.0, 0.20], [900.0, 1500.0, 0.20], [1500.0, 1860.0, 0.155], [1860.0, 3000.0, 0.19]]:      # 화면 쪽에서 드는 아주 약한 빛
		w.fill(float(e[0]), float(e[1]), 150.0, float(e[2]), {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
