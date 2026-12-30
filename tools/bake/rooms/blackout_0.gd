extends RefCounted

# 통신 두절 구역(2막). 시설의 통신 장비가 들어찬 높은 홀이다. 두 벌로 굽는다. 하나는 천장의 등 여섯 묶음과 장비가 모두 켜진 모습이고,
# 하나는 전기가 끊겨 모두 꺼진 모습이다. 게임이 구역마다 둘 사이를 오간다(scripts/stage/StageOutage.gd).
# 왼쪽에는 문이 반쯤 벌어진 채 층 사이에 멈춘 화물 승강기가 있고, 옆의 벽에는 수화기가 줄 끝에 늘어진 전화가 걸려 있다.
# 그다음은 회선을 보여 주는 상황판이다. 그 앞에 고치다 만 작업대가 그대로 서 있다. 이어서 시설의 회선이 모두 모이는 세 층짜리 분배대(FRAMES),
# 유리벽 너머의 기계실(VIEW), 천장의 케이블 선반이 한쪽 떨어져 비스듬히 걸린 자리(BROKEN)를 지난다. 어둠마다 보이는 것이 다르다.
#
# 꺼졌을 때의 빛은 거의 방 밖에서 온다. 승강기 카의 비상등이 문틈으로 새어 바닥에 눕고, 창과 기계실 너머로 마당의 빛이 들고, 나가는 문 뒤의
# 계단참이 밝다. 분배대의 통로에 달린 비상등 하나만 제 축전지로 켜져 있어서, 그 밑에 선 경비가 검은 그림자로 보인다.
# 그 위에 어둠이 한 겹 더 덮이므로(assets/shaders/blackout.gdshader) 벽을 장비보다 밝게 두었다.
#     python tools/bake/bake.py shoot blackout_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view blackout_0 <그림.jpg> --cam "640,360;1700,360;2230,360;2960,360;3700,360;4480,360"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const CommsParts: GDScript = preload("res://tools/bake/parts/Comms.gd")

const ROOM: String = "blackout_0"
const LEFT: float = -320.0          # 짓는 양 끝
const RIGHT: float = 5500.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const SIDE: float = -8.0            # 왼쪽 벽의 안쪽 면. 요원이 들어온 문이 있다
const BACK: float = -190.0          # 뒷벽의 앞면
const CEIL: float = 36.0            # 천장의 아랫면
const TRAY: float = 100.0           # 천장 밑 케이블 선반의 밑면. 등보다 위에 있어야 등 밑의 벽에 그늘이 지지 않는다
const WEST := Rect2(1004.0, 300.0, 372.0, 140.0)       # 마당을 내다보는 높은 창 둘
const EAST := Rect2(4084.0, 300.0, 442.0, 140.0)
const YARD := Rect2(3344.0, 300.0, 318.0, 140.0)       # 선반이 떨어진 자리의 창
const BOARD := Rect2(1446.0, 236.0, 352.0, 204.0)      # 꺼진 상황판
const FRAMES := Vector2(1880.0, 2504.0)                # 회선 분배대의 양 끝
const VIEW := Rect2(2716.0, 250.0, 524.0, 350.0)       # 기계실의 유리벽. 바닥까지 뚫려 있다
const DEEP_IN: float = -640.0                          # 기계실의 안쪽 벽
const BROKEN := [Vector2(3706.0, 101.0), Vector2(3896.0, 262.0), Vector2(4010.0, 101.0)]      # 떨어진 선반이 걸린 끝, 처진 끝, 그다음 선반이 시작하는 자리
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
const BULBS: int = G.L0 | G.L1 | G.L2 | G.L3 | G.L4 | G.L5      # 게임이 켜고 끄는 천장의 등 여섯 묶음(LAMPS, TUBES)

var k: RefCounted = null
var p: RefCounted = null
var w: RefCounted = null
var map: Dictionary = MapData.room("route_blackout", 0)
var LAMPS: Array = map["outage"]["lamps"]       # 묶음의 가운데
var TUBES: Array = map["outage"]["tubes"]       # 묶음마다 등이 달린 자리
var LAMP_Y: float = map["outage"]["y"]
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF & ~(G.LOW | G.OUT | BULBS), "fog_lights": 0,
		"again": {"x": [LEFT, RIGHT], "lights": BULBS, "scale": 0.62, "zones": ["near"]},
		"fog": 0.00046, "fog_g": 0.42, "amb": Vector4(0.0036, 0.0043, 0.0040, 0.026),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 1.0, "spp": 72, "far": 9000.0, "together": 0.006, "lights": G.OUT | G.CAR},
		"near": {"scale": 1.2, "spp": 72},      # 너비 5120 에 켜진 모습까지 두 벌이라, 1.5 로 구우면 3,400만 화소가 된다
		"lit": {"scale": 1.2, "spp": 72, "lights": 0xFFFF & ~(G.LOW | G.OUT), "lit": true},      # 켜진 등의 유리와 상황판의 불빛. 등이 켜진 모습에만 있다
		"low": {"scale": 1.0, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}

func beams() -> Array:
	var out: Array = []
	for i in TUBES.size():
		for x: float in TUBES[i]:
			var at := Vector3(x, LAMP_Y + 6.0, -50.0)
			out.append({"name": "bulb%d" % int(x), "from": at, "to": at + Vector3(0.0, 330.0, 0.0), "wide": 44.0, "fog_lights": G.L0 << i, "order": [[0.0, 1.0]], "lit": true})
	return out + [
		# 높은 창으로 비스듬히 드는 빛
		{"name": "west", "from": Vector3(WEST.get_center().x + 8.0, 310.0, BACK), "to": Vector3(WEST.get_center().x - 26.0, 600.0, -40.0), "wide": 32.0, "fog_lights": G.WIN, "fog": 0.0012, "behind": -6000.0, "stop": BACK, "soft": [40.0, 60.0, 80.0], "order": [[-150.0, 0.5], [-92.0, 0.5]]},
		{"name": "court", "from": Vector3(YARD.get_center().x + 8.0, 310.0, BACK), "to": Vector3(YARD.get_center().x - 26.0, 600.0, -40.0), "wide": 36.0, "fog_lights": G.WIN, "fog": 0.0012, "behind": -6000.0, "stop": BACK, "soft": [40.0, 60.0, 80.0], "order": [[-150.0, 0.5], [-92.0, 0.5]]},
		{"name": "east", "from": Vector3(EAST.get_center().x + 8.0, 310.0, BACK), "to": Vector3(EAST.get_center().x - 26.0, 600.0, -40.0), "wide": 36.0, "fog_lights": G.WIN, "fog": 0.0012, "behind": -6000.0, "stop": BACK, "soft": [40.0, 60.0, 80.0], "order": [[-150.0, 0.5], [-92.0, 0.5]]},
		# 마당에 낀 안개가 불 켜진 창 둘레에서 빛난다. 먼 그림은 가라앉아 그려지지만 더해지는 빛은 그대로라서, 어둠이 덮여도 창의 불이 남는다
		{"name": "yard", "from": Vector3(1720.0, 330.0, WING + 30.0), "to": Vector3(1720.0, 570.0, WING + 30.0), "wide": 72.0, "fog_lights": G.OUT, "fog": 0.0040, "behind": BACK - 60.0, "stop": WING, "near": WING + 220.0, "soft": [20.0, 20.0, 40.0], "order": [[WING + 20.0, 1.0]]},
		{"name": "yard3", "from": Vector3(4180.0, 330.0, WING + 30.0), "to": Vector3(4180.0, 570.0, WING + 30.0), "wide": 72.0, "fog_lights": G.OUT, "fog": 0.0040, "behind": BACK - 60.0, "stop": WING, "near": WING + 220.0, "soft": [20.0, 20.0, 40.0], "order": [[WING + 20.0, 1.0]]},
		{"name": "yard2", "from": Vector3(2980.0, 330.0, WING + 30.0), "to": Vector3(2980.0, 570.0, WING + 30.0), "wide": 72.0, "fog_lights": G.OUT, "fog": 0.0040, "behind": BACK - 60.0, "stop": WING, "near": WING + 220.0, "soft": [20.0, 20.0, 40.0], "order": [[WING + 20.0, 1.0]]},
		# 승강기 카 속에 고인 비상등의 빛. 문짝과 탑이 그 위에 그려지므로 벌어진 틈으로만 보인다
		{"name": "car", "from": Vector3(LIFT + 4.0, 506.0, -206.0), "to": Vector3(LIFT + 2.0, 566.0, -190.0), "wide": 34.0, "fog_lights": G.CAR, "fog": 0.0100, "behind": -6000.0, "near": -168.0, "stop": -246.0, "eye": 640.0, "soft": [4.0, 4.0, 10.0], "order": [[-166.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE], "moves": [],
		"bulbs": {"x": LAMPS, "from": -9000.0, "ramp": 1.0, "reach": 300.0, "rest": 1.0}}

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
	_frames()
	_machines()
	_broken()
	_decks()
	_exit()
	_below()
	_wear()
	_lights()

# ── 방의 껍데기 ─────────────────────────────────────────────

func _shell() -> void:
	floor_ = w.access_floor(LEFT, RIGHT, GROUND, BACK, EDGE, map["spikes"], {"top": {"tint": Color(0.150, 0.174, 0.162), "b": Vector4(38.0, 38.0, 0.35, -0.6), "r": 0.0, "takes": true, "seed": 71}})
	var wall: int = w.panels([LEFT, 132.0, 330.0, 494.0, 706.0, 982.0, 1190.0, 1400.0, 1622.0, 1840.0, 2184.0, 2560.0, 2972.0, 3300.0, 3520.0, 3760.0, 4040.0, 4306.0, 4572.0, 4960.0, RIGHT], CEIL - 34.0, GROUND + 8.0, BACK, [WEST, EAST, YARD, VIEW.grow_side(SIDE_BOTTOM, 8.0), Rect2(332.0, 420.0, 160.0, 188.0)],
		{"tint": Color(0.214, 0.246, 0.229), "foot": 15.0, "b": Vector4(0.22, 0.62, 0.0, 0.0)})
	k.face(wall, "r", Vector3(VIEW.position.x - 6.0, VIEW.position.y, BACK - 41.6), Vector3(VIEW.position.x, GROUND, BACK - 1.6))
	k.face(wall, "l", Vector3(VIEW.end.x, VIEW.position.y, BACK - 41.6), Vector3(VIEW.end.x + 6.0, GROUND, BACK - 1.6))
	for e in [WEST, EAST, YARD]:      # 창이 뚫린 벽의 두께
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
	w.far_wing(120.0, 5800.0, GROUND, WING, BACK - 40.0,
		[[690.0, 2, 0.50, 3, 0], [1180.0, 4, 0.64, 1, 0], [1690.0, 1, 0.46, 2, 0], [2590.0, 3, 0.62, 1, 0], [3058.0, 2, 0.50, 3, 0], [3526.0, 2, 0.60, 4, 0], [3890.0, 1, 0.46, 2, 0], [4216.0, 3, 0.70, 4, 0], [4840.0, 2, 0.54, 1, 0],
			[946.0, 1, 0.34, 3, 1], [2824.0, 1, 0.44, 2, 1], [3370.0, 2, 0.40, 3, 1], [4450.0, 2, 0.52, 2, 1]],
		[[144.0, 7, 0], [846.0, 4, 0], [1492.0, 2, 0], [1768.0, 10, 0], [2824.0, 3, 0], [3214.0, 4, 0], [3682.0, 2, 0], [3968.0, 3, 0], [4450.0, 5, 0], [4996.0, 7, 0],
			[144.0, 10, 1], [1024.0, 23, 1], [2902.0, 6, 1], [3526.0, 11, 1], [4606.0, 12, 1]], G.OUT)
	k.zone = "near"

# ── 승강기와 벽에 붙은 것 ─────────────────────────────────────

func _lift() -> void:
	w.lift(LIFT, [300.0, 512.0], CEIL - 8.0, GROUND, -150.0, BACK, {"power": 26.0, "group": G.CAR})

func _wall() -> void:
	w.phone(572.0, 518.0, BACK)
	for r in [[WEST, [1096.0, 1238.0]], [YARD, [3450.0, 3556.0]], [EAST, [4212.0, 4298.0, 4432.0]]]:
		var h: Rect2 = r[0]
		w.sash(h.position.x, h.end.x, h.position.y, h.end.y, BACK, r[1], [], {"tint": CommsParts.CASE * 1.3})
	k.card(BACK - 8.0)
	w.blind(1239.0, 1374.0, WEST.position.y, 392.0, BACK - 12.0)
	w.blind(3557.0, 3660.0, YARD.position.y, 352.0, BACK - 12.0)
	w.blind(4213.0, 4297.0, EAST.position.y, 426.0, BACK - 12.0)
	k.uncard()
	w.dead_board(BOARD, BACK, 4, 3, [[0, 2]], LINES)
	# 천장 밑을 지나는 케이블 선반
	w.ladder_tray(514.0, BROKEN[0].x, TRAY, -92.0, -112.0, [[BROKEN[0].x, 540.0, -96.3, 1.8], [BROKEN[0].x, 1212.0, -100.5, 2.4], [2470.0, 1740.0, -104.9, 2.0], [BROKEN[0].x, 700.0, -108.2, 1.4]], [600.0, 1010.0, 1420.0, 1830.0, 2240.0, 2610.0, 3040.0, 3450.0, 3694.0], CEIL)
	w.ladder_tray(BROKEN[2].x, 4776.0, TRAY, -92.0, -112.0, [[4776.0, BROKEN[2].x, -96.3, 1.8], [4776.0, BROKEN[2].x, -100.5, 2.4], [4776.0, BROKEN[2].x, -108.2, 1.4]], [4022.0, 4440.0, 4760.0], CEIL)
	for i in TUBES.size():
		for x: float in TUBES[i]:
			_lamp(x, G.L0 << i)
	_alive()

# ── 회선 분배대 ─────────────────────────────────────────────

# 시설의 모든 회선이 모이는 벽. 세 층이고 층마다 좁은 철제 통로가 있다. 칸마다 든 것이 달라서 같은 무늬가 되풀이되지 않는다.
# b 는 단자판이 세로로 늘어선 칸, p 는 가로로 층층이 꽂힌 칸, d 는 문이 닫힌 칸, e 는 떼어 내고 케이블만 남은 칸이다.
func _frames() -> void:
	const WIDE: float = 104.0
	const HIGH: float = 92.0
	const FACE: float = BACK + 26.0
	const KINDS: Array = ["bbpbeb", "pbbdbp", "dbbpbb"]      # 위층부터
	const PALE_IN := Color(0.250, 0.286, 0.264)               # 단자판. 벽보다 밝아서 어두울 때도 희미하게 떠오른다
	var steel: Dictionary = {"tint": CommsParts.CASE * 1.5, "wear": 0.16, "r": 0.4}
	var top: float = GROUND - HIGH * 3.0
	var d := RandomNumberGenerator.new()
	d.seed = 61
	k.mass(Vector3(FRAMES.x, top, BACK), Vector3(FRAMES.y, GROUND, FACE), {"sides": "lr", "tol": 16.0, "hollow": true})
	k.block(Vector3(FRAMES.x, top, BACK), Vector3(FRAMES.y, GROUND, FACE - 15.0), Kit.M.PLAIN, {"tint": CommsParts.CASE * 1.1, "b": Vector4(0.0, 0.4, 0.0, 0.0), "takes": false})
	for i in 7:
		var x: float = FRAMES.x + WIDE * float(i)
		k.block(Vector3(x - 2.4, top, BACK), Vector3(x + 2.4, GROUND, FACE), Kit.M.PAINT, steel)
	for j in 3:
		var y: float = top + HIGH * float(j)
		k.block(Vector3(FRAMES.x, y, BACK), Vector3(FRAMES.y, y + 4.0, FACE), Kit.M.PAINT, steel)
		for i in 6:
			var a: float = FRAMES.x + WIDE * float(i) + 5.0
			var b: float = a + WIDE - 10.0
			match (KINDS[j] as String)[i]:
				"b":
					for n in 5:
						if d.randf() < 0.12:
							continue
						var x: float = a + 9.0 + 19.0 * float(n)
						k.put(Kit.S.PLATES, Vector3(x, y + 47.0, FACE - 9.0), Vector3(5.2, 35.0 - 3.0 * float(d.randi() % 3), 2.4), Kit.M.PLAIN, {"tint": PALE_IN * d.randf_range(0.62, 1.12), "a": Vector4(4.6, 0.62, 0.0, 0.0), "takes": false})
				"p":
					for n in 7:
						k.block(Vector3(a + 3.0, y + 10.0 + 11.0 * float(n), FACE - 13.0), Vector3(b - 3.0, y + 17.4 + 11.0 * float(n), FACE - 6.0), Kit.M.PLAIN, {"tint": CommsParts.UNIT * d.randf_range(1.5, 3.0), "r": 0.3, "takes": false})
				"d":
					k.block(Vector3(a, y + 6.0, FACE - 10.0), Vector3(b, y + HIGH - 3.0, FACE - 5.0), Kit.M.PAINT, {"tint": CommsParts.CASE * 1.9, "wear": 0.12, "r": 0.8})
					k.block(Vector3(b - 9.0, y + 42.0, FACE - 5.4), Vector3(b - 7.0, y + 56.0, FACE - 3.6), Kit.M.PAINT, {"tint": CommsParts.CASE * 3.0, "wear": 0.2})
	k.close()
	k.card(FACE + 1.0)      # 단자판 사이를 잇는 가는 선. 떼어 낸 칸에서는 길게 늘어진다
	for e in [[1902.0, 352.0, 1962.0, 366.0, 20.0], [1948.0, 344.0, 2052.0, 372.0, 34.0], [2064.0, 440.0, 2130.0, 452.0, 22.0], [2012.0, 452.0, 2108.0, 436.0, 30.0], [2204.0, 350.0, 2262.0, 362.0, 18.0], [2222.0, 548.0, 2160.0, 540.0, 24.0],
			[2306.0, 338.0, 2372.0, 340.0, 46.0], [2318.0, 338.0, 2360.0, 342.0, 30.0], [2310.0, 436.0, 2392.0, 446.0, 24.0], [2416.0, 352.0, 2486.0, 364.0, 26.0], [1912.0, 548.0, 1990.0, 540.0, 22.0]]:
		p.sag(Vector3(float(e[0]), float(e[1]), FACE + 1.0), Vector3(float(e[2]), float(e[3]), FACE + 1.0), float(e[4]), 0.9, Color(0.060, 0.068, 0.064) * d.randf_range(0.6, 2.2))
	k.uncard()
	for e in [[1996.0, 1934.0, 3], [2470.0, 2398.0, 4]]:      # 천장 선반에서 내려와 분배대로 들어가는 다발
		for n in int(e[2]):
			var q: float = 5.0 * float(n)
			w.run([Vector3(float(e[0]) - q, TRAY + 1.0, -103.0), Vector3(float(e[0]) - q, 196.0 + q, -103.0), Vector3(float(e[1]) - q, 196.0 + q, -103.0), Vector3(float(e[1]) - q, top + 3.0, -103.0)], 1.9, {"bend": 26.0, "mat": Kit.M.RUBBER, "tint": Color(0.012, 0.014, 0.013) * (1.0 + 0.3 * float(n % 2)), "ring": 0.0})      # 등 바로 밑이라 어둡게 칠해야 검은 케이블로 보인다
	for j in [1, 2]:      # 층마다 낸 좁은 통로와 난간
		var y: float = top + HIGH * float(j)
		k.solid(Vector3(FRAMES.x - 4.0, y - 1.0, FACE), Vector3(FRAMES.y + 4.0, y + 3.0, FACE + 24.0), Kit.M.PAINT, {"tint": CommsParts.CASE * 1.2, "wear": 0.2, "r": 0.4}, {"sides": "b"})
		k.card(FACE + 24.0)
		for h in [18.0, 36.0]:
			w.dull(Vector3(FRAMES.x - 2.0, y - float(h), FACE + 24.0), Vector3(FRAMES.y + 2.0, y - float(h), FACE + 24.0), 0.9)
		for x in [FRAMES.x, 1990.0, 2116.0, 2224.0, 2362.0, FRAMES.y]:
			w.dull(Vector3(float(x), y - 37.0, FACE + 24.0), Vector3(float(x), y, FACE + 24.0), 0.9)
		k.uncard()
	# 통로 밑에 달린 비상등. 제 축전지로 켜진다
	k.card(FACE + 28.0)
	k.block(Vector3(2126.0, top + HIGH * 2.0 + 4.0, FACE + 14.0), Vector3(2150.0, top + HIGH * 2.0 + 12.0, FACE + 24.0), Kit.M.PAINT, {"tint": CommsParts.CASE * 2.6, "wear": 0.1, "r": 0.8})
	k.kind = Kit.LENS
	for x in [2131.0, 2145.0]:
		k.put(Kit.S.BALL, Vector3(float(x), top + HIGH * 2.0 + 15.0, FACE + 22.0), Vector3(3.6, 3.0, 3.6), Kit.M.LAMP, {"tint": CommsParts.LANDING, "b": Vector4(4.0, 0.0, 0.0, 0.0), "takes": false})
	k.kind = Kit.SOLID
	k.uncard()
	k.rect_light(Vector3(2138.0, top + HIGH * 2.0 + 19.0, FACE + 24.0), Vector3(12.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.0), Vector3(0.0, 0.94, 0.34).normalized(), CommsParts.LANDING, 30.0, 46.0, 80.0, G.CAR)

# ── 유리벽 너머의 기계실 ─────────────────────────────────────

# 유리벽 뒤에 기계가 두 줄로 서 있고, 그 뒤의 창으로 마당이 보인다. 불이 꺼지면 마당의 빛을 등진 검은 줄만 남는다.
func _machines() -> void:
	var a: float = VIEW.position.x - 26.0
	var b: float = VIEW.end.x + 26.0
	var skin_: Dictionary = {"tint": Color(0.196, 0.226, 0.210), "r": 0.0, "takes": true, "b": Vector4(0.0, 0.5, 0.0, 0.0)}
	k.solid(Vector3(a - 8.0, 200.0, DEEP_IN), Vector3(a, GROUND, BACK - 40.0), Kit.M.PLAIN, skin_, {"sides": "r"})
	k.solid(Vector3(b, 200.0, DEEP_IN), Vector3(b + 8.0, GROUND, BACK - 40.0), Kit.M.PLAIN, skin_, {"sides": "lr"})      # 바깥쪽은 옆 창으로 보인다
	k.solid(Vector3(a, 194.0, DEEP_IN), Vector3(b, 204.0, BACK - 40.0), Kit.M.PLAIN, skin_.merged({"tint": Color(0.110, 0.126, 0.118)}, true), {"sides": "b"})
	k.solid(Vector3(a, GROUND - 1.0, DEEP_IN), Vector3(b, GROUND + 6.0, BACK - 40.0), Kit.M.TILE, {"tint": Color(0.140, 0.162, 0.150), "b": Vector4(38.0, 38.0, 0.35, -0.6), "r": 0.0, "takes": true, "seed": 71}, {"sides": "t", "look": "floor"})
	k.card(DEEP_IN)
	for e in [[a - 8.0, 204.0, b + 8.0, 300.0], [a - 8.0, 452.0, b + 8.0, GROUND], [a - 8.0, 300.0, 2700.0, 452.0], [2934.0, 300.0, 2962.0, 452.0], [3240.0, 300.0, b + 8.0, 452.0]]:      # 안쪽 벽과 창 두 개
		k.block(Vector3(float(e[0]), float(e[1]), DEEP_IN - 8.0), Vector3(float(e[2]), float(e[3]), DEEP_IN), Kit.M.PLAIN, skin_)
	for x in [2818.0, 3106.0]:
		k.block(Vector3(float(x) - 3.0, 300.0, DEEP_IN - 6.0), Vector3(float(x) + 3.0, 452.0, DEEP_IN - 1.0), Kit.M.PAINT, {"tint": CommsParts.CASE * 1.3})
	k.uncard()
	w.racks([2736.0, 2758.0, 2780.0, 2802.0, 2824.0, 2846.0], GROUND - 88.0, GROUND, "omomm", -470.0, -510.0)
	w.racks([2972.0, 2994.0, 3016.0, 3038.0, 3060.0, 3082.0, 3104.0, 3126.0], GROUND - 88.0, GROUND, "mommoom", -470.0, -510.0)
	w.racks([2790.0, 2811.0, 2832.0, 2853.0, 2874.0, 2895.0], GROUND - 74.0, GROUND, "moomo", -290.0, -330.0)
	w.battery([3034.0, 3072.0, 3110.0, 3148.0], GROUND - 104.0, GROUND, -286.0, -330.0)
	k.card(-388.0)      # 줄 사이의 위를 지나는 선반
	k.block(Vector3(a, 316.0, -404.0), Vector3(b, 326.0, -388.0), Kit.M.PLAIN, {"tint": CommsParts.CASE * 0.9, "takes": false})
	k.uncard()
	w.sash(VIEW.position.x, VIEW.end.x, VIEW.position.y, GROUND + 1.0, BACK, [2884.0, 3062.0], [[VIEW.position.x, VIEW.end.x, 330.0]], {"tint": CommsParts.CASE * 1.5, "wide": 8.0})
	for e in [[2822.0, G.L2], [3080.0, G.L3]]:      # 기계실의 등. 바깥 홀의 등과 함께 켜진다
		for z in [-300.0, -500.0]:
			k.zone = "lit"
			k.card(float(z) + 8.0)
			k.kind = Kit.LENS
			k.block(Vector3(float(e[0]) - 74.0, 205.0, float(z) - 6.0), Vector3(float(e[0]) + 74.0, 208.0, float(z) + 6.0), Kit.M.GLOW, {"tint": PALE, "b": Vector4(2.6, 0.0, 0.0, 0.0), "takes": false})
			k.kind = Kit.SOLID
			k.uncard()
			k.zone = "near"
			k.rect_light(Vector3(float(e[0]), 212.0, float(z)), Vector3(74.0, 0.0, 0.0), Vector3(0.0, 0.0, 7.0), Vector3(0.0, 1.0, 0.0), PALE, 60.0, 74.0, 89.0, int(e[1]))

# ── 떨어진 선반 ─────────────────────────────────────────────

# 천장의 케이블 선반이 한 토막 떨어져 비스듬히 걸려 있다. 케이블은 끊기지 않고 다음 선반까지 늘어져 있다. 뛰어도 머리가 닿지 않는 높이다.
func _broken() -> void:
	var a := Vector3(BROKEN[0].x, BROKEN[0].y - 3.0, -102.0)
	var b := Vector3(BROKEN[1].x, BROKEN[1].y, -102.0)
	k.card(-92.0)
	for q in [-9.0, 9.0]:
		k.bar(Kit.S.BOX, a + Vector3(0.0, 0.0, float(q)), b + Vector3(0.0, 0.0, float(q)), 5.0, 1.2, Kit.M.PLAIN, {"tint": CommsParts.CASE * 0.5, "r": 0.4, "takes": false})
	for i in 9:
		var c: Vector3 = a.lerp(b, (float(i) + 0.6) / 9.4)
		k.block(c - Vector3(1.4, 1.4, 9.0), c + Vector3(1.4, 1.4, 9.0), Kit.M.PAINT, {"tint": CommsParts.CASE * 1.2, "wear": 0.2})
	for e in [[0.0, 176.0, 1.9], [9.0, 158.0, 2.4], [17.0, 190.0, 1.5]]:
		p.sag(Vector3(BROKEN[0].x + float(e[0]), 96.0, -96.0), Vector3(BROKEN[2].x + float(e[0]) * 0.6, 96.0, -96.0), float(e[1]), float(e[2]), Color(0.012, 0.014, 0.013) * (0.8 + 0.05 * float(e[0])))
	w.dull(Vector3(BROKEN[1].x - 22.0, CEIL, -93.0), Vector3(BROKEN[1].x - 20.0, 178.0, -93.0), 1.0)      # 끊어진 매단 줄
	k.uncard()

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
	for e in [[621.0, 739.0, 566.0], [2014.0, 2106.0, 566.0], [2206.0, 2354.0, 566.0], [2410.0, 2510.0, 566.0], [3434.0, 3526.0, 566.0], [3880.0, 3980.0, 566.0], [4391.0, 4529.0, 566.0], [4672.0, 4772.0, 566.0]]:      # 랙의 양 끝과 불이 켜지는 높이
		var x: float = float(e[0]) + 5.0
		while x < float(e[1]) - 4.0:
			for n in 1 + d.randi() % 3:
				k.put(Kit.S.BOX, Vector3(x + 2.8 * float(n), float(e[2]) + 7.0 * float(d.randi() % 3), -9.4), Vector3(0.8, 0.8, 0.4), Kit.M.GLOW, {"tint": CYAN if d.randf() < 0.55 else PALE, "b": Vector4(d.randf_range(1.6, 3.2), 0.0, 0.0, 0.0), "takes": false})
			x += 20.0
	k.uncard()
	k.card(BACK + 22.0)      # 분배대의 통화 표시등
	for i in 46:
		var at := Vector3(FRAMES.x + 14.0 + d.randf() * (FRAMES.y - FRAMES.x - 28.0), 338.0 + 92.0 * float(d.randi() % 3) + 7.0 * float(d.randi() % 9), BACK + 21.0)
		k.put(Kit.S.BOX, at, Vector3(1.0, 1.0, 0.4), Kit.M.GLOW, {"tint": CYAN if d.randf() < 0.4 else PALE, "b": Vector4(d.randf_range(1.2, 2.8), 0.0, 0.0, 0.0), "takes": false})
	k.uncard()
	for e in [[2790.0, 2895.0, -289.0], [2736.0, 2846.0, -469.0], [2972.0, 3126.0, -469.0]]:      # 기계실의 랙
		k.card(float(e[2]))
		for i in 16:
			k.put(Kit.S.BOX, Vector3(d.randf_range(float(e[0]) + 4.0, float(e[1]) - 4.0), GROUND - 66.0 + 5.0 * float(d.randi() % 10), float(e[2]) + 0.4), Vector3(1.0, 1.0, 0.4), Kit.M.GLOW, {"tint": CYAN if d.randf() < 0.5 else PALE, "b": Vector4(d.randf_range(1.4, 3.0), 0.0, 0.0, 0.0), "takes": false})
		k.uncard()
	k.kind = Kit.SOLID
	k.zone = "near"
	k.rect_light(Vector3(BOARD.get_center().x, BOARD.get_center().y, BACK + 14.0), Vector3(BOARD.size.x * 0.44, 0.0, 0.0), Vector3(0.0, BOARD.size.y * 0.40, 0.0), Vector3(0.0, 0.18, 0.98).normalized(), CYAN, 7.0, 60.0, 88.0, G.L1)

# ── 발판 ───────────────────────────────────────────────────

func _decks() -> void:
	# 장비 랙 여섯 대. 머리를 덮은 케이블 통이 곧 발판이다
	w.trough(D[0].x, D[0].y, D[0].z, D[0].z + 9.0)
	w.racks([621.0, 641.0, 661.0, 681.0, 700.0, 719.0, 739.0], D[0].z + 8.0, GROUND, "omoome")
	w.work_stand(D[1].x, D[1].y, D[1].z, GROUND)
	w.trough(D[2].x, D[2].y, D[2].z, D[2].z + 12.0)
	w.battery([1653.0, 1684.0, 1715.0, 1747.0], D[2].z + 11.0, GROUND)
	# 분배대 앞. 가운데의 높은 것은 랙의 머리에서 한참 올려 세운 선반이다
	w.runway(D[3].x, D[3].y, D[3].z, D[3].z + 26.0, [2036.0, 2082.0])
	w.racks([2014.0, 2032.5, 2051.0, 2069.5, 2088.0, 2106.0], D[3].z + 26.0, GROUND, "omoem", -10.0, -46.0, {"top": true})
	w.runway(D[4].x, D[4].y, D[4].z, 528.0, [2232.0, 2286.0, 2330.0])
	w.racks([2206.0, 2224.5, 2243.0, 2261.5, 2280.0, 2298.5, 2317.0, 2335.5, 2354.0], 528.0, GROUND, "moomeomo", -10.0, -46.0, {"top": true})
	w.trough(D[5].x, D[5].y, D[5].z, D[5].z + 9.0)
	w.racks([2410.0, 2430.0, 2450.0, 2470.0, 2490.0, 2510.0], D[5].z + 8.0, GROUND, "ommoo")
	# 기계실 앞
	w.work_stand(D[6].x, D[6].y, D[6].z, GROUND)
	w.trough(D[7].x, D[7].y, D[7].z, D[7].z + 12.0)
	w.battery([2853.0, 2884.0, 2915.0, 2947.0], D[7].z + 11.0, GROUND)
	w.cooler(3137.0, 3223.0, D[8].z, GROUND, [D[8].x, D[8].y])
	# 선반이 떨어진 자리. 천장을 고치려고 세운 넓은 작업대가 남아 있다
	w.runway(D[9].x, D[9].y, D[9].z, D[9].z + 26.0, [3452.0, 3506.0])
	w.racks([3434.0, 3452.0, 3471.0, 3489.0, 3508.0, 3526.0], D[9].z + 26.0, GROUND, "moemo", -10.0, -46.0, {"top": true})
	w.work_stand(D[10].x, D[10].y, D[10].z, GROUND)
	w.trough(D[11].x, D[11].y, D[11].z, D[11].z + 9.0)
	w.racks([3880.0, 3900.0, 3920.0, 3940.0, 3960.0, 3980.0], D[11].z + 8.0, GROUND, "eomoo")
	w.cooler(4137.0, 4223.0, D[12].z, GROUND, [D[12].x, D[12].y])
	w.trough(D[13].x, D[13].y, D[13].z, D[13].z + 9.0)
	w.racks([4391.0, 4411.0, 4430.0, 4450.0, 4470.0, 4490.0, 4509.0, 4529.0], D[13].z + 8.0, GROUND, "moemoom")
	w.runway(D[14].x, D[14].y, D[14].z, D[14].z + 26.0, [4694.0, 4748.0])
	w.racks([4672.0, 4692.0, 4712.0, 4732.0, 4752.0, 4772.0], D[14].z + 26.0, GROUND, "mooom", -10.0, -46.0, {"lit": 2.4, "top": true})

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
	k.rect_light(Vector3(2560.0, 340.0, 760.0), Vector3(3080.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), CommsParts.WHITE, 0.20, 70.0, 89.0, G.LOW)
	k.zone = "near"

# ── 때와 글자 ───────────────────────────────────────────────

func _wear() -> void:
	k.letters("floor", Vector3(332.0, GROUND - 84.0, -150.0), 38.0, Kit.F.WALL, Color(0.045, 0.056, 0.051), 0.85)
	const GRIME := Color(0.070, 0.080, 0.074)
	for e in [[1030.0, 442.0, 18.0, 54.0], [1352.0, 442.0, 10.0, 40.0], [3380.0, 442.0, 14.0, 46.0], [3812.0, 130.0, 30.0, 90.0], [4496.0, 442.0, 22.0, 60.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + float(e[3]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, GRIME, 0.5, Vector4(7.0, 0.0, 0.0, 0.0))

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	# 높은 창으로 드는 바깥의 빛. 넓고 부드러워 창살의 그림자가 서지 않는다
	for e in [[WEST, 1.0], [YARD, 1.1], [EAST, 1.15]]:
		var h: Rect2 = e[0]
		k.rect_light(Vector3(h.get_center().x + 60.0, 40.0, BACK - 330.0), Vector3(h.size.x * 0.62, 0.0, 0.0), Vector3(0.0, 90.0, -60.0), Vector3(-0.10, 0.66, 0.74).normalized(), CommsParts.WHITE, 5.0 * float(e[1]), 50.0, 76.0, G.WIN)
	k.rect_light(Vector3(2976.0, 330.0, DEEP_IN - 60.0), Vector3(270.0, 0.0, 0.0), Vector3(0.0, 70.0, -20.0), Vector3(0.0, 0.40, 0.92).normalized(), CommsParts.WHITE, 7.0, 50.0, 80.0, G.WIN)      # 기계실의 창
	# 마당 건너 건물의 벽을 어렴풋이 드러내는 보안등
	for e in [[760.0, 340.0], [1610.0, 300.0], [2600.0, 420.0], [3500.0, 380.0], [4680.0, 420.0]]:
		k.rect_light(Vector3(float(e[0]), GROUND - 230.0, WING + 210.0), Vector3(float(e[1]), 0.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(0.0, 0.62, -0.78).normalized(), CommsParts.WHITE, 0.75, 60.0, 86.0, G.OUT)
	for e in [[-200.0, 900.0, 0.20], [900.0, 1500.0, 0.20], [1500.0, 1860.0, 0.155], [1860.0, 2680.0, 0.20], [2680.0, 3300.0, 0.16], [3300.0, 5360.0, 0.19]]:      # 화면 쪽에서 드는 아주 약한 빛
		w.fill(float(e[0]), float(e[1]), 150.0, float(e[2]), {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
