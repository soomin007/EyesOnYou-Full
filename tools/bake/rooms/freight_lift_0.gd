extends RefCounted

# 화물 승강기의 첫 방(4막). 깊은 승강로 곁에 난 하역장이다.
# 왼쪽은 컨테이너를 쌓아 둔 마당, 가운데는 짐을 올리던 승강탑, 오른쪽은 2번 하역문과 나가는 문이다.
# 벽이 두 군데 크게 트여 있고 그 너머가 승강로다. 여러 층짜리 회랑과 매달린 큰 승강대가 안개 속에 보인다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWarehouse._freight_yard)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.
# 빛은 모두 보이는 등에서 나온다. 승강탑 머리의 투광등 두 대가 주인공이고, 나머지는 자리를 알려 줄 만큼만 켠다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")

const GROUND: float = 600.0
const BACK: float = -260.0        # 뒷벽의 앞면
const PIT_BACK: float = -236.0    # 구덩이 안쪽 벽
const EDGE: float = 9.0           # 바닥 끝이 게임 면보다 나온 길이
const TOP: float = -360.0         # 짓는 가장 높은 곳
const SAFETY: Color = Color(0.80, 0.38, 0.014)      # 안전 노랑. 움직이는 발판과 그 레일의 끝에만 칠한다
const LIP: Color = Color(0.56, 0.545, 0.505)        # 바랜 흰 칠. 움직이지 않는 바닥과 발판의 앞 모서리에만 칠한다
const DANGER: Color = Color(0.27, 0.060, 0.022)     # 가시를 심은 틀의 검붉은 칠
const INK: Color = Color(0.022, 0.022, 0.023)
const DULL: Dictionary = {"tint": Color(0.028, 0.028, 0.029), "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)}      # 빛을 먹는 검은 것. 윗면이 밝으면 안 되는 물건에 쓴다
const PAINT_W: Color = Color(0.55, 0.54, 0.50)

const SICK_X: float = 560.0                      # 깜빡이는 형광등. 인물이 다니는 높이가 아니라 바닥 아래에 둔다
# 층(비트). 뒤에서 앞으로. PIT 은 구덩이 옆벽, DEEP 은 구덩이 안쪽 벽이다.
enum L { FAR = 1, MID = 2, WALL = 4, YARD = 8, PIER = 16, FLOOR = 32, FIX = 64, FRONT = 128, FERRY_A = 256, LIFT = 512, FERRY_B = 1024, WEIGHT = 2048, WHEEL = 4096, PIT = 8192, DEEP = 16384, GIANT = 32768 }
# 빛 묶음(비트)
enum G { KEY = 1, SECOND = 2, YARD = 4, CAGE = 8, DOOR = 16, HALL = 32, LOW = 64, FILL = 128, HOT = 256, PLAIN = 512, SKY = 1024, SICK = 2048 }

var k: RefCounted = null
var p: RefCounted = null
var map: Dictionary = {}

func setting() -> Dictionary:
	return {
		"eye_y": 250.0, "eye_d": 1300.0, "home_x": 1300.0, "sway": 420.0, "anchor_x": 640.0, "anchor_y": 440.0,
		"view": [640.0, 1960.0, 160.0, 440.0],      # 게임 카메라의 가운데가 움직이는 범위: 왼쪽, 오른쪽, 위, 아래
		"lights": 0xFFFF ^ G.PLAIN, "fog_lights": G.HALL | G.LOW | G.SICK,
		"fog": 0.00062, "fog_g": 0.42, "amb": Vector4(0.0030, 0.0031, 0.0034, 0.024),
		"fog_tint": Vector4(0.90, 0.95, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

# 굽는 그림. par 는 시차, box 는 층 좌표의 네모(카메라가 닿는 데까지), scale 은 1px 당 화소.
func layers() -> Array:
	var out: Array = [
		{"name": "far", "see": L.FAR, "par": 0.5, "box": _span(0.5, 660.0), "scale": 1.4, "spp": 64, "lens": 5.0, "focus": -500.0, "far": 9000.0},
		{"name": "mid", "see": L.MID, "par": 0.35, "box": _span(0.35, 640.0), "scale": 1.5, "spp": 64, "lens": 1.6, "focus": -260.0},
		{"name": "giant", "see": L.GIANT, "par": 0.35, "box": Rect2(700.0, -180.0, 440.0, 380.0), "scale": 1.5, "spp": 96, "lens": 1.6, "focus": -260.0},
		{"name": "wall", "see": L.WALL, "par": _par(BACK), "box": _span(_par(BACK), 824.0), "scale": 2.0, "spp": 64},
		{"name": "floor", "see": L.FLOOR | L.PIT | L.DEEP, "par": 0.0, "ground": GROUND, "box": Rect2(-24.0, 540.0, 2648.0, 61.0), "scale": 2.0, "spp": 128},
		{"name": "yard", "see": L.YARD, "par": _par(-150.0), "box": Rect2(-24.0, -224.0, 860.0, 830.0), "scale": 2.0, "spp": 64},
		{"name": "pier", "see": L.PIER, "par": _par(-84.0), "box": Rect2(1340.0, -210.0, 840.0, 830.0), "scale": 2.0, "spp": 64},
		# 벽 가까이에 달린 등의 빛줄기는 벽을 따라 움직여야 빛 웅덩이와 어긋나지 않는다.
		{"name": "beam_b", "see": 0x7FFF ^ (L.FERRY_A | L.FERRY_B | L.LIFT | L.WEIGHT | L.WHEEL | L.FIX), "par": _par(-180.0), "box": _span(_par(-180.0), 626.0), "scale": 0.5, "spp": 128, "beam": true, "fog_lights": G.SECOND | G.YARD | G.CAGE},
		{"name": "fix", "see": L.FIX | L.PIT, "hold": Kit.HOLD, "par": 0.0, "box": Rect2(-24.0, -224.0, 2648.0, 1048.0), "scale": 2.0, "spp": 64},
		# 고장 난 형광등이 꺼진 때의 그림. 등 하나만 빼고 같은 눈으로 구워 두고, 깜빡일 때만 위에 덮는다.
		{"name": "fix_off", "see": L.FIX | L.PIT, "hold": Kit.HOLD, "par": 0.0, "box": Rect2(SICK_X - 160.0, 640.0, 320.0, 184.0), "scale": 2.0, "spp": 64, "off": true,
			"lights": 0xFFFF ^ (G.PLAIN | G.SICK), "fog_lights": G.HALL | G.LOW},
		{"name": "beam", "see": 0x7FFF ^ (L.FERRY_A | L.FERRY_B | L.LIFT | L.WEIGHT | L.WHEEL), "par": 0.0, "box": Rect2(-24.0, -224.0, 2648.0, 850.0), "scale": 0.5, "spp": 128, "beam": true, "fog_lights": G.KEY | G.DOOR},
	]
	out.append({"name": "front", "see": L.FRONT, "par": _par(240.0), "box": _front_box(), "scale": 0.75, "spp": 96, "lens": 13.0, "focus": 0.0, "near": 330.0})
	# 움직이는 것. 게임이 노드에 붙여 옮긴다. at 은 그림의 원점이 되는 자리다.
	for e in [["ferry_a", L.FERRY_A, 0, 24.0], ["lift", L.LIFT, 1, 34.0], ["ferry_b", L.FERRY_B, 2, 24.0]]:
		var m: Dictionary = map["moving_platforms"][int(e[2])]
		var c: Vector2 = _middle(m)
		var w: float = float(m["w"]) * 0.5 + float(e[3])
		out.append({"name": e[0], "see": e[1], "also": Kit.MOVER, "par": 0.0, "box": Rect2(c.x - w, c.y - 40.0, w * 2.0, 90.0), "scale": 2.0, "spp": 160, "sprite": true, "at": c})
	out.append({"name": "weight", "see": L.WEIGHT, "also": Kit.MOVER, "par": 0.0, "box": Rect2(WEIGHT_X - 28.0, 350.0 - 80.0, 56.0, 150.0), "scale": 2.0, "spp": 160, "sprite": true, "at": _seen(Vector3(WEIGHT_X, 350.0, -62.0))})
	out.append({"name": "wheel", "see": L.WHEEL, "also": Kit.MOVER, "lights": G.PLAIN, "par": 0.0, "box": Rect2(WHEEL_A.x - 26.0, WHEEL_A.y - 26.0, 52.0, 52.0), "scale": 2.0, "spp": 160, "sprite": true, "at": _seen(Vector3(WHEEL_A.x, WHEEL_A.y, -63.0))})
	return out

# 게임이 움직이는 것을 엮을 때 쓰는 자리. 승강기가 내려가면 평형추가 오르고 도르래가 돈다.
func rig() -> Dictionary:
	var up: Dictionary = map["moving_platforms"][1]
	var a: Vector2 = _seen(Vector3(WHEEL_A.x, WHEEL_A.y, -63.0))
	var b: Vector2 = _seen(Vector3(WHEEL_B.x, WHEEL_B.y, -63.0))
	var w: Vector2 = _seen(Vector3(WEIGHT_X, 230.0, -62.0))
	return {"movers": ["ferry_a", "lift", "ferry_b"], "lift": 1, "low": (up["from"] as Vector2).y, "wheels": [[a.x, a.y], [b.x, b.y]],
		"wheel_r": WHEEL_R * 1300.0 / 1363.0, "weight": [w.x, w.y], "sway": {"layer": "giant", "by": 24.0, "secs": 64.0}, "shade": _shade(), "door": [(map["goal_pos"] as Vector2).x, 419.0]}

# 바닥판이 순간 빛을 가리는 자리: [바닥 윗면, 바닥판 아랫면, 바닥 끝의 z, 구덩이 둘의 왼쪽과 오른쪽]
func _shade() -> Array:
	var out: Array = [GROUND, GROUND + 66.0, EDGE]
	for e in _pits():
		out.append((e as Vector2).x)
		out.append((e as Vector2).y)
	return out

# 시차가 없는 층에서 그 점이 보이는 자리. 굽는 눈이 자리마다 조금씩 옮겨 다니므로(base.comp 의 eye_at) 몇 번 되풀이해 맞춘다.
func _seen(v: Vector3) -> Vector2:
	var o: Dictionary = setting()
	var f: float = float(o["eye_d"]) / (float(o["eye_d"]) - v.z)
	var home: float = o["home_x"]
	var sway: float = o["sway"]
	var x: float = v.x
	for i in 8:
		var eye: float = x - sway * tanh((x - home) / sway)
		x = eye + (v.x - eye) * f
	return Vector2(x, float(o["eye_y"]) + (v.y - float(o["eye_y"])) * f)

func _par(z: float) -> float:
	return 1.0 - 1300.0 / (1300.0 - z)

# 시차가 par 인 층에서 카메라가 닿는 범위. 카메라 가운데는 x 640~1960, y 160~440 이고 흔들림 몫으로 24px 를 더한다.
func _span(par: float, bottom: float) -> Rect2:
	var y: float = -224.0 + 280.0 * par
	return Rect2(-24.0, y, 2648.0 - 1320.0 * par, bottom - y)

# 앞쪽 실루엣이 놓이는 네모. 바닥보다 낮은 곳만 굽는다.
func _front_box() -> Rect2:
	var par: float = _par(240.0)
	return Rect2(-40.0, 664.0, 2680.0 - 1320.0 * par, 190.0)

func _middle(m: Dictionary) -> Vector2:
	return ((m["from"] as Vector2) + (m["to"] as Vector2)) * 0.5

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	map = MapsWarehouse._freight_yard()
	_hall()
	_giant()
	_walls()
	_quay()
	_yard()
	_pier()
	_tower()
	_tracks()
	_spikes()
	_right()
	_exit()
	_movers()
	_front()
	_lights()
	_lips()

func _on(layer: int, kind: int = Kit.SOLID) -> void:
	k.layer = layer
	k.kind = kind

# 구덩이의 [왼쪽, 오른쪽]. 가시의 폭에 양쪽 8px 를 더한 자리다.
func _pits() -> Array:
	var out: Array = []
	for s in map["spikes"]:
		out.append(Vector2(float(s["x"]) - float(s["w"]) * 0.5 - 8.0, float(s["x"]) + float(s["w"]) * 0.5 + 8.0))
	return out

# ── 승강로. 벽 너머의 깊은 홀 ──────────────────────────────

const STOREY: float = 176.0
const COLS: Array = [-700.0, -470.0, -210.0, 40.0, 230.0, 470.0, 640.0, 905.0, 1075.0, 1290.0, 1530.0, 1700.0, 1960.0, 2120.0, 2400.0, 2590.0, 2880.0, 3140.0, 3420.0]
# 불이 켜진 칸 [기둥 번호, 층 번호, 세기]. 위쪽은 밝게, 인물이 다니는 높이는 희미하게 둔다.
const LIT: Array = [[7, -4, 1.0], [6, -3, 0.62], [8, -5, 0.9], [5, -5, 0.6], [9, -2, 0.42], [6, -1, 0.20], [8, 0, 0.16], [4, -3, 0.5], [3, -1, 0.25],
	[11, -3, 0.75], [10, -4, 0.7], [12, -1, 0.26], [11, -5, 0.6], [13, -4, 0.6], [10, 1, 0.12], [14, -2, 0.4]]

func _hall() -> void:
	_on(L.FAR)
	var c: Dictionary = {"tint": Parts.CONC_DARK * 1.2, "b": Vector4(1.0, 0.0, 0.0, 0.0)}
	var dark: Dictionary = {"tint": Parts.STEEL * 0.8, "b": Vector4(0.0, 0.0, 0.0, 0.0)}
	k.block(Vector3(-1100.0, -1700.0, -1760.0), Vector3(3700.0, 2200.0, -1640.0), Kit.M.PLAIN, c)
	for i in range(-10, 10):
		var y: float = 560.0 + STOREY * float(i)
		k.block(Vector3(-1100.0, y, -1640.0), Vector3(3700.0, y + 26.0, -1290.0), Kit.M.PLAIN, c)
		k.block(Vector3(-1100.0, y + 26.0, -1330.0), Vector3(3700.0, y + 40.0, -1304.0), Kit.M.PLAIN, c)
	for j in COLS.size():
		var x: float = float(COLS[j])
		var w: float = 24.0 + float((j * 7) % 4) * 6.0
		k.block(Vector3(x - w, -1700.0, -1372.0), Vector3(x + w, 2200.0, -1312.0), Kit.M.PLAIN, c)
	# 칸마다 쓰임이 다르다. 막힌 칸, 반쯤 내린 셔터, 문, 난간만 있는 빈 칸.
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in range(-9, 10):
		var y: float = 560.0 + STOREY * float(i)
		for j in COLS.size() - 1:
			var a: float = float(COLS[j]) + 24.0
			var b: float = float(COLS[j + 1]) - 24.0
			var kind: float = rng.randf()
			var lit: bool = false
			for e in LIT:
				if int(e[0]) == j and int(e[1]) == i:
					lit = true
			if lit:
				kind = 0.9
			if kind < 0.24:
				k.block(Vector3(a, y - STOREY + 40.0, -1360.0), Vector3(b, y, -1340.0), Kit.M.PLAIN, c)
				if kind < 0.10:
					k.block(Vector3(a + (b - a) * 0.4, y - 72.0, -1342.0), Vector3(a + (b - a) * 0.4 + 36.0, y, -1337.0), Kit.M.PLAIN, dark)
			elif kind < 0.42:
				var drop: float = 40.0 + 80.0 * rng.randf()
				k.put(Kit.S.PLATES, Vector3((a + b) * 0.5, y - STOREY + 40.0 + drop * 0.5, -1345.0), Vector3((b - a) * 0.5, drop * 0.5, 4.0), Kit.M.PLAIN, {"tint": Parts.STEEL_L * 0.7, "a": Vector4(9.0, 0.5, 0.0, 0.0), "r": 0.6})
			if kind >= 0.24:
				k.put(Kit.S.RAILING, Vector3((a + b) * 0.5, y - 18.0, -1296.0), Vector3((b - a) * 0.5 + 24.0, 18.0, 2.0), Kit.M.PLAIN, {"tint": Parts.STEEL * 0.7, "a": Vector4(43.0, 1.4, 1.0, 4.0)})
				# 안쪽 벽의 문과 배전함
				if rng.randf() < 0.7:
					var dx: float = a + (b - a) * (0.2 + 0.5 * rng.randf())
					k.block(Vector3(dx, y - 74.0, -1642.0), Vector3(dx + 40.0, y, -1634.0), Kit.M.PLAIN, dark)
				if rng.randf() < 0.4:
					var bx: float = a + (b - a) * rng.randf() * 0.7
					k.block(Vector3(bx, y - 60.0, -1600.0), Vector3(bx + 50.0 + 40.0 * rng.randf(), y, -1540.0), Kit.M.PLAIN, {"tint": Parts.CONC_DARK * (0.5 + 0.7 * rng.randf())})
	for e in LIT:
		var j: int = int(e[0])
		var y: float = 560.0 + STOREY * float(int(e[1]) - 1) + 52.0
		var mid: float = (float(COLS[j]) + float(COLS[j + 1])) * 0.5
		p.tube(Vector3(mid + 14.0, y, -1500.0), 34.0, 420.0 * float(e[2]), G.HALL)
	# 승강로를 비스듬히 건너는 이송 다리
	var a := Vector3(380.0, -240.0, -1120.0)
	var b := Vector3(2000.0, 330.0, -1120.0)
	var turn: float = rad_to_deg(atan2(b.y - a.y, b.x - a.x))
	k.put(Kit.S.TRUSS, (a + b) * 0.5, Vector3((b - a).length() * 0.5, 40.0, 34.0), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, turn), "tint": Parts.STEEL * 0.8, "a": Vector4(80.0, 4.0, 2.6, 1.0), "r": 0.5})
	k.put(Kit.S.BOX, (a + b) * 0.5 + Vector3(0.0, 6.0, -10.0), Vector3((b - a).length() * 0.5, 24.0, 22.0), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, turn), "tint": Parts.STEEL * 0.9})
	# 회랑 앞을 지나는 굵은 환기관
	k.bar(Kit.S.PIPE, Vector3(1190.0, -1700.0, -1262.0), Vector3(1190.0, 2200.0, -1262.0), 34.0, 34.0, Kit.M.PLAIN, {"tint": Parts.STEEL_L * 0.55, "a": Vector4(30.0, 176.0, 4.0, 0.0)})

# 깊은 홀 가운데 매달린 큰 승강대. 덮개를 씌운 짐이 실려 있다.
func _giant() -> void:
	_on(L.GIANT)
	var y: float = 118.0
	var x0: float = 690.0
	var x1: float = 1120.0
	var tint: Color = Parts.STEEL * 0.9
	for z in [-860.0, -640.0]:
		k.put(Kit.S.TRUSS, Vector3((x0 + x1) * 0.5, y + 20.0, float(z)), Vector3((x1 - x0) * 0.5, 20.0, 5.0), Kit.M.PAINT, {"tint": tint, "wear": 0.4, "a": Vector4(43.0, 3.0, 1.9, 1.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	p.plate(Vector3(x0, y - 3.0, -866.0), Vector3(x1, y, -634.0), tint)
	for i in 6:
		var x: float = x0 + 12.0 + float(i) * (x1 - x0 - 24.0) / 5.0
		p.beam(Vector3(x, y + 14.0, -860.0), Vector3(x, y + 14.0, -640.0), 5.0, 11.0, tint, 0.4, 0.0)
	p.railing(x0 + 4.0, x1 - 4.0, y - 3.0, -862.0, 35.0, 52.0, tint)
	p.railing(x0 + 4.0, x0 + 150.0, y - 3.0, -638.0, 35.0, 47.0, tint)
	# 짐
	k.put(Kit.S.CLOTH, Vector3(832.0, y - 58.0, -750.0), Vector3(84.0, 56.0, 66.0), Kit.M.TARP, {"tint": Color(0.135, 0.132, 0.120), "a": Vector4(15.0, 3.2, 0.0, 0.0), "r": 6.0})
	k.put(Kit.S.CLOTH, Vector3(1006.0, y - 38.0, -742.0), Vector3(66.0, 36.0, 60.0), Kit.M.TARP, {"tint": Color(0.090, 0.092, 0.088), "a": Vector4(13.0, 2.6, 0.0, 0.0), "r": 5.0})
	for e in [[790.0, 832.0], [874.0, 832.0], [1006.0, 1006.0]]:
		var big: bool = float(e[1]) < 900.0
		k.put(Kit.S.BOX, Vector3(float(e[0]), y - (58.0 if big else 38.0), -750.0 if big else -742.0), Vector3(1.6, 55.0 if big else 35.0, 64.0 if big else 58.0), Kit.M.RUBBER, {"tint": Color(0.20, 0.19, 0.17), "r": 5.0})
	# 네 귀의 밧줄과 도르래 덩이
	for x in [x0 + 16.0, x1 - 16.0]:
		for z in [-852.0, -648.0]:
			for d in [-3.0, 3.0]:
				p.rope(Vector3(float(x) + float(d), -1200.0, float(z)), Vector3(float(x) + float(d), y - 60.0, float(z)), 1.5)
			p.plate(Vector3(float(x) - 8.0, y - 66.0, float(z) - 4.0), Vector3(float(x) + 8.0, y - 40.0, float(z) + 4.0), tint)
			p.beam(Vector3(float(x), y - 44.0, float(z)), Vector3(float(x), y, float(z)), 5.0, 5.0, tint)
	# 오른쪽 트인 곳 너머의 건널 다리
	_on(L.MID)
	p.beam(Vector3(1500.0, 352.0, -700.0), Vector3(2620.0, 352.0, -700.0), 9.0, 15.0, tint, 0.4, 90.0, 2.4, 2.8, 70.0)
	p.plate(Vector3(1500.0, 332.0, -800.0), Vector3(2620.0, 336.0, -684.0), tint)
	p.railing(1500.0, 2620.0, 332.0, -688.0, 35.0, 56.0, tint * 0.5, 1.3, true)

# ── 뒷벽. 두 군데가 트여 있다 ──────────────────────────────

func _walls() -> void:
	_on(L.WALL)
	var c: Dictionary = {"tint": Parts.CONC, "b": Vector4(92.0, 124.0, 0.85, 0.7), "wear": 0.6, "r": 1.2}
	k.block(Vector3(-400.0, TOP, -420.0), Vector3(760.0, 700.0, BACK), Kit.M.CONCRETE, c)
	k.block(Vector3(2060.0, TOP, -420.0), Vector3(2800.0, 700.0, BACK), Kit.M.CONCRETE, c)
	# 트인 곳의 가장자리 기둥. 벽보다 앞으로 나온다.
	p.pillar(Vector3(704.0, TOP, -430.0), Vector3(786.0, 700.0, -226.0), 13.0, Parts.CONC, {"b": Vector4(1000.0, 124.0, 1.0, 0.6)})
	p.pillar(Vector3(2050.0, TOP, -430.0), Vector3(2124.0, 700.0, -226.0), 13.0, Parts.CONC, {"b": Vector4(1000.0, 124.0, 1.0, 0.6)})
	p.pillar(Vector3(296.0, TOP, -300.0), Vector3(362.0, 700.0, -238.0), 9.0, Parts.CONC, {"b": Vector4(1000.0, 124.0, 1.0, 0.6)})
	# 전선을 거는 받침쇠
	p.plate(Vector3(738.0, 30.0, -227.0), Vector3(752.0, 56.0, -222.0), Parts.STEEL, 0.6)
	p.plate(Vector3(2058.0, 8.0, -227.0), Vector3(2070.0, 28.0, -222.0), Parts.STEEL, 0.6)
	# 기중기 레일을 받치는 턱
	for e in [Vector2(-400.0, 704.0), Vector2(2124.0, 2800.0)]:
		var s: Vector2 = e
		k.block(Vector3(s.x, 118.0, -262.0), Vector3(s.y, 142.0, -222.0), Kit.M.CONCRETE, {"tint": Parts.CONC, "b": Vector4(184.0, 200.0, 0.7, 0.5), "wear": 0.8, "r": 1.4})
		k.block(Vector3(s.x, 142.0, -262.0), Vector3(s.y, 156.0, -240.0), Kit.M.CONCRETE, {"tint": Parts.CONC, "b": Vector4(184.0, 200.0, 0.7, 0.5), "wear": 0.8, "r": 1.4})
		p.beam(Vector3(s.x, 111.0, -238.0), Vector3(s.y, 111.0, -238.0), 5.0, 7.0, Parts.STEEL, 0.6, 90.0)
	_left_wall()
	# 트인 곳 위의 큰 보와 트러스
	k.block(Vector3(760.0, TOP, -420.0), Vector3(2060.0, -186.0, -270.0), Kit.M.CONCRETE, c)
	k.put(Kit.S.TRUSS, Vector3(1410.0, -120.0, -330.0), Vector3(650.0, 44.0, 7.0), Kit.M.PAINT, {"tint": Parts.STEEL, "wear": 0.4, "a": Vector4(100.0, 5.0, 3.0, 1.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	# 승강로 쪽 난간. 뒤에서 오는 빛에 윗줄이 빛나면 밟는 선처럼 보이므로 번들거리지 않는 검은 칠을 했다.
	p.railing(788.0, 1520.0, GROUND, -250.0, 35.0, 52.0, Parts.BLACK, 1.1, true)
	p.railing(1630.0, 2048.0, GROUND, -250.0, 35.0, 52.0, Parts.BLACK, 1.1, true)

# 전기함과 거기로 내려오는 전선관. 전기함 둘레의 벽은 그을었고, 턱의 이음매 아래로는 물이 흘렀다.
func _left_wall() -> void:
	var z: float = BACK
	for i in 3:
		var y: float = 176.0 + 7.0 * float(i)
		var x: float = 676.0 - 7.0 * float(i)
		p.conduit(Vector3(362.0, y, z + 3.0), Vector3(x, y, z + 3.0), 1.7)
		p.conduit(Vector3(x, y, z + 3.0), Vector3(x, 452.0, z + 3.0), 1.7)
	p.cabinet(Vector3(640.0, 452.0, z - 2.0), Vector3(690.0, 566.0, z + 17.0), Color(0.205, 0.212, 0.200))
	k.block(Vector3(636.0, 566.0, z), Vector3(694.0, 600.0, z + 20.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.9, "b": Vector4(0.0, 0.0, 0.0, 0.0), "wear": 1.0, "r": 1.6})
	k.mark(Kit.K.SOOT, Vector3(664.0, 440.0, z), Vector2(58.0, 74.0), Kit.F.WALL, Color(0.030, 0.028, 0.026), 0.86)
	k.mark(Kit.K.RUN, Vector3(484.0, 250.0, z), Vector2(34.0, 108.0), Kit.F.WALL, Color(0.095, 0.088, 0.078), 0.85, Vector4(9.0, 0.45, 0.0, 0.0))
	k.mark(Kit.K.BLEACH, Vector3(470.0, 226.0, z), Vector2(20.0, 80.0), Kit.F.WALL, Color(0.46, 0.45, 0.43), 0.45, Vector4(6.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(120.0, 270.0, z), Vector2(46.0, 128.0), Kit.F.WALL, Color(0.090, 0.084, 0.076), 0.75, Vector4(11.0, 0.45, 0.0, 0.0))

# ── 하역장 바닥과 그 단면 ──────────────────────────────────

func _quay() -> void:
	var pits: Array = _pits()
	var a: Vector2 = pits[0]
	var b: Vector2 = pits[1]
	var spans: Array = [Vector2(-400.0, a.x), Vector2(a.y, b.x), Vector2(b.y, 2800.0)]
	var f: Dictionary = {"tint": Parts.CONC * 1.05, "b": Vector4(176.0, 0.40, 0.0, 0.0), "wear": 0.7, "r": 0.8}
	_on(L.FLOOR | Kit.HOLD)
	for e in spans:
		var s: Vector2 = e
		k.block(Vector3(s.x, GROUND, PIT_BACK), Vector3(s.y, GROUND + 6.0, EDGE - 3.0), Kit.M.FLOOR, f)
	# 벽과 난간 밑을 따라 난 도랑. 물때로 검어서 바닥 저쪽 끝에 밝은 줄이 서지 않는다
	k.block(Vector3(-400.0, GROUND, BACK - 4.0), Vector3(2800.0, GROUND + 6.0, PIT_BACK), Kit.M.FLOOR, {"tint": Parts.CONC * 0.36, "b": Vector4(176.0, 0.40, 0.0, 0.0), "wear": 0.7, "r": 0.8})
	# 물이 고인 자리. 낮은 곳과 관 아래다. 승강로의 빛과 등이 비친다.
	for e in [[1306.0, -112.0, 92.0, 40.0], [1586.0, -36.0, 74.0, 22.0], [742.0, -96.0, 52.0, 34.0], [1176.0, -190.0, 46.0, 30.0], [2370.0, -196.0, 64.0, 40.0], [2150.0, -60.0, 70.0, 24.0], [250.0, -58.0, 84.0, 26.0], [520.0, -118.0, 60.0, 30.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	# 지게차가 다닌 자국과 기름
	for e in [[330.0, -118.0, 420.0, 26.0], [340.0, -70.0, 400.0, 24.0], [1330.0, -210.0, 200.0, 20.0], [2300.0, -120.0, 250.0, 26.0]]:
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 0.9, Vector4(6.0, 0.0, 0.0, 0.0))
	for e in [[1344.0, -40.0, 60.0, 26.0], [1482.0, -62.0, 34.0, 26.0], [700.0, -64.0, 40.0, 20.0], [2196.0, -70.0, 40.0, 22.0]]:
		k.mark(Kit.K.OIL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 0.9)
	# 구덩이를 덮은 쇠살
	_on(L.FLOOR)
	for e in pits:
		var s: Vector2 = e
		k.put(Kit.S.GRATE, Vector3((s.x + s.y) * 0.5, GROUND + 3.0, (PIT_BACK + EDGE) * 0.5 - 2.0), Vector3((s.y - s.x) * 0.5, 3.0, (EDGE - PIT_BACK) * 0.5 - 2.0), Kit.M.STEEL,
			{"tint": Parts.BARE * 0.28, "a": Vector4(6.4, 0.7, 26.0, 0.8), "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	_on(Kit.HOLD, 0)
	for e in pits:
		var s: Vector2 = e
		k.block(Vector3(s.x, GROUND - 0.6, PIT_BACK), Vector3(s.y, GROUND, EDGE), Kit.M.PLAIN)
	_on(L.FIX)
	var c: Dictionary = {"tint": Parts.CONC * 0.95, "b": Vector4(232.0, 400.0, 0.9, 0.9), "wear": 0.9, "r": 1.6}
	for e in spans:
		var s: Vector2 = e
		# 두꺼운 바닥판의 앞면, 그 아래로 물러난 기초벽
		k.block(Vector3(s.x, GROUND + 5.0, -60.0), Vector3(s.y, GROUND + 66.0, EDGE - 2.0), Kit.M.CONCRETE, c)
		k.block(Vector3(s.x + 10.0, GROUND + 60.0, -80.0), Vector3(s.y - 10.0, 1100.0, -34.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.8, "b": Vector4(140.0, 96.0, 1.0, 1.0), "wear": 0.5})
		# 바닥 끝에 박은 쇠 모서리
		k.block(Vector3(s.x, GROUND + 0.6, EDGE - 4.0), Vector3(s.y, GROUND + 13.0, EDGE), Kit.M.PAINT, {"tint": Parts.STEEL, "wear": 0.6, "r": 1.1, "b": Vector4(0.7, 0.0, 0.0, 0.0)})
	_under(spans)
	# 구덩이의 옆벽과 안쪽 벽
	_on(L.PIT)
	for e in spans:
		var s: Vector2 = e
		k.block(Vector3(s.x, GROUND + 5.0, PIT_BACK), Vector3(s.y, 1100.0, -36.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.85, "b": Vector4(104.0, 80.0, 1.0, 1.0), "wear": 0.8})
	_on(L.WALL | L.DEEP)
	k.block(Vector3(-400.0, GROUND + 4.0, PIT_BACK - 22.0), Vector3(2800.0, 1100.0, PIT_BACK), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.8, "b": Vector4(104.0, 80.0, 1.0, 1.0)})

# 바닥판 앞면의 자국과, 그 아래 움푹한 곳을 지나는 관
func _under(spans: Array) -> void:
	var z: float = EDGE - 2.0
	for e in spans:
		var s: Vector2 = e
		# 구덩이가 가까워지는 자리에만 칠한 흰 빗금. 노랑은 움직이는 것의 색이라 바닥에는 쓰지 않는다
		for x in [s.x + 47.0, s.y - 47.0]:
			if float(x) > -60.0 and float(x) < 2660.0:
				k.mark(Kit.K.HAZARD, Vector3(float(x), GROUND + 22.0, z), Vector2(46.0, 7.0), Kit.F.WALL, Color(0.34, 0.33, 0.30), 0.60, Vector4(15.0, 1.0, 0.0, 0.0))
	for e in [[92.0, 30.0], [418.0, 44.0], [640.0, 26.0], [1192.0, 34.0], [1410.0, 40.0], [1560.0, 28.0], [2170.0, 36.0], [2372.0, 46.0], [2540.0, 26.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), GROUND + 42.0, z), Vector2(float(e[1]), 32.0), Kit.F.WALL, Color(0.085, 0.075, 0.064), 0.80, Vector4(8.0, 0.5, 0.0, 0.0))
	for e in [[250.0, 60.0], [1300.0, 70.0], [2440.0, 60.0]]:
		k.mark(Kit.K.BLEACH, Vector3(float(e[0]), GROUND + 44.0, z), Vector2(float(e[1]), 30.0), Kit.F.WALL, Color(0.44, 0.43, 0.41), 0.40, Vector4(9.0, 0.0, 0.0, 0.0))
	var w: float = -20.0
	for e in [Vector2(-400.0, 792.0), Vector2(1128.0, 1662.0), Vector2(2038.0, 2800.0)]:
		var s: Vector2 = e
		p.pipe(Vector3(s.x + 54.0, 690.0, w), Vector3(s.y - 54.0, 690.0, w), 8.0, Parts.STEEL_L * 0.9, 120.0, 0.55)
		p.pipe(Vector3(s.x + 54.0, 712.0, w - 4.0), Vector3(s.y - 54.0, 712.0, w - 4.0), 4.0, Parts.STEEL_L * 0.8, 88.0, 0.5)
		var n: int = int((s.y - s.x) / 132.0)
		for i in n:
			p.hanger(Vector3(s.x + 70.0 + 132.0 * float(i), 690.0, w), 8.0, 22.0)
	p.valve(Vector3(1236.0, 690.0, w), 8.0)
	p.valve(Vector3(2262.0, 690.0, w), 8.0)
	p.valve(Vector3(318.0, 690.0, w), 8.0)

# ── 왼쪽 마당. 쌓아 둔 컨테이너 ────────────────────────────

func _yard() -> void:
	_on(L.YARD)
	var h: float = 83.0
	var g: float = GROUND
	p.container(-34.0, 161.0, g, h, -246.0, -166.0, Color(0.052, 0.078, 0.080))
	p.container(176.0, 371.0, g, h, -250.0, -160.0, Color(0.128, 0.104, 0.070))
	p.container(398.0, 593.0, g, h, -244.0, -164.0, Color(0.056, 0.066, 0.082))
	p.container(-20.0, 175.0, g - h - 2.0, h, -248.0, -164.0, Color(0.130, 0.127, 0.112))
	p.container(190.0, 385.0, g - h - 2.0, h, -246.0, -170.0, Color(0.062, 0.080, 0.074))
	p.container(158.0, 353.0, g - (h + 2.0) * 2.0, h, -248.0, -166.0, Color(0.150, 0.168, 0.164))
	# 부려 놓은 짐. 깔판 더미와 덮개를 씌운 상자, 벽에 기대 둔 철판
	for i in 4:
		p.pallet(628.0 + [0.0, 2.0, -1.5, 3.0][i], g - 5.2 * float(i), -176.0 + [0.0, 1.0, -1.0, 2.0][i])
	k.put(Kit.S.CLOTH, Vector3(448.0, g - h - 22.0, -206.0), Vector3(40.0, 20.0, 30.0), Kit.M.TARP, {"tint": Color(0.115, 0.108, 0.090), "a": Vector4(9.0, 2.2, 0.0, 0.0), "r": 4.0})
	for x in [430.0, 468.0]:
		k.put(Kit.S.BOX, Vector3(float(x), g - h - 21.0, -206.0), Vector3(1.3, 19.4, 28.6), Kit.M.RUBBER, {"tint": Color(0.17, 0.16, 0.14), "r": 3.0})
	# 천장 기중기에서 내려온 갈고리
	p.hook(Vector3(560.0, 312.0, -170.0), -700.0)

# ── 1번 기둥 ───────────────────────────────────────────────

func _pier() -> void:
	_on(L.PIER)
	p.pillar(Vector3(1512.0, TOP, -250.0), Vector3(1640.0, 604.0, -84.0), 17.0, Parts.CONC, {"b": Vector4(1000.0, 118.0, 1.0, 0.6), "wear": 1.0})
	k.letters("1", Vector3(1576.0, 258.0, -84.0), 58.0, Kit.F.WALL, PAINT_W, 0.80)
	# 밑동의 보호대. 짐수레에 하도 받혀서 덧댔다.
	for x in [1529.0, 1623.0]:
		p.plate(Vector3(float(x) - 7.0, 492.0, -88.0), Vector3(float(x) + 7.0, 600.0, -81.6), Color(0.34, 0.33, 0.30), 0.86)
		for y in [502.0, 546.0, 590.0]:
			k.put(Kit.S.CYL, Vector3(float(x), float(y), -81.2), Vector3(1.7, 0.7, 1.7), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.6, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	k.mark(Kit.K.SCUFF, Vector3(1576.0, 566.0, -84.0), Vector2(52.0, 26.0), Kit.F.WALL, Color(0.075, 0.072, 0.070), 0.9)
	k.mark(Kit.K.SPLASH, Vector3(1576.0, 576.0, -84.0), Vector2(60.0, 26.0), Kit.F.WALL, Color(0.110, 0.102, 0.090), 0.7)
	k.mark(Kit.K.CRACK, Vector3(1588.0, 398.0, -84.0), Vector2(92.0, 42.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 62.0)
	k.mark(Kit.K.PATCH, Vector3(1562.0, 446.0, -84.0), Vector2(21.0, 27.0), Kit.F.WALL, Color(0.36, 0.355, 0.34), 0.55)
	k.mark(Kit.K.RUN, Vector3(1604.0, 176.0, -84.0), Vector2(24.0, 120.0), Kit.F.WALL, Color(0.085, 0.080, 0.072), 0.75, Vector4(8.0, 0.45, 0.0, 0.0))
	# 투광등으로 올라가는 전선관과 배선함
	p.conduit(Vector3(1537.0, -400.0, -81.0), Vector3(1537.0, 338.0, -81.0), 1.8)
	p.plate(Vector3(1528.0, 338.0, -86.0), Vector3(1546.0, 362.0, -75.0), Parts.STEEL_L, 0.5)
	p.conduit(Vector3(1537.0, 362.0, -81.0), Vector3(1537.0, 488.0, -81.0), 1.8)
	k.mark(Kit.K.RUN, Vector3(1537.0, 420.0, -84.0), Vector2(8.0, 58.0), Kit.F.WALL, Color(0.140, 0.092, 0.062), 0.7, Vector4(5.0, 0.0, 0.0, 0.0))

# ── 승강탑 ─────────────────────────────────────────────────

const WHEEL_A: Vector2 = Vector2(1351.0, 112.0)     # 승강기 쪽 도르래
const WHEEL_B: Vector2 = Vector2(1461.0, 112.0)     # 평형추 쪽 도르래
const WHEEL_R: float = 21.0
const WEIGHT_X: float = 1482.0

func _tower() -> void:
	_on(L.FIX)
	var up: Dictionary = map["platforms"][0]
	var x: float = (up["pos"] as Vector2).x
	var y: float = (up["pos"] as Vector2).y - 12.0
	var w: float = float(up["w"]) * 0.5
	for s in [-1.0, 1.0]:
		var lx: float = x + 92.0 * float(s)
		_lattice(lx, 62.0, GROUND, -64.0, -38.0, 12.0)
		p.plate(Vector3(lx - 19.0, GROUND - 4.0, -72.0), Vector3(lx + 19.0, GROUND, -30.0), Parts.STEEL, 0.6)
	# 머리 보와 도르래 받침
	p.beam(Vector3(1184.0, 72.0, -51.0), Vector3(1512.0, 72.0, -51.0), 13.0, 13.0, Parts.STEEL, 0.4, 90.0, 2.2, 2.4, 64.0)
	for e in [WHEEL_A, WHEEL_B]:
		var c: Vector2 = e
		for z in [-72.0, -54.0]:
			p.plate(Vector3(c.x - 7.0, 84.0, float(z) - 1.2), Vector3(c.x + 7.0, c.y + 7.0, float(z) + 1.2), Parts.STEEL, 0.5)
		k.put(Kit.S.CYL, Vector3(c.x, c.y, -63.0), Vector3(3.4, 12.0, 3.4), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE})
	p.rope(Vector3(WHEEL_A.x, WHEEL_A.y - WHEEL_R + 1.0, -63.0), Vector3(WHEEL_B.x, WHEEL_B.y - WHEEL_R + 1.0, -63.0), 1.2)
	# 평형추가 타는 두 줄
	for gx in [WEIGHT_X - 20.0, WEIGHT_X + 20.0]:
		k.bar(Kit.S.ANGLE, Vector3(float(gx), 84.0, -62.0), Vector3(float(gx), GROUND, -62.0), 2.4, 2.4, Kit.M.STEEL, {"tint": Parts.BARE * 0.7, "r": 0.2, "a": Vector4(1.1, 0.0, 0.0, 0.0), "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	# 머리 보 위의 권양기. 전동기, 감속기, 밧줄을 감는 통이 한 줄로 앉아 있다.
	p.plate(Vector3(1268.0, 55.0, -66.0), Vector3(1410.0, 59.0, -34.0), Parts.STEEL, 0.5)
	k.put(Kit.S.CYL, Vector3(1296.0, 41.0, -50.0), Vector3(12.5, 21.0, 12.5), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL_L, "wear": 0.5, "r": 2.0, "b": Vector4(0.7, 0.0, 0.0, 0.0)})
	for i in 6:
		k.put(Kit.S.CYL, Vector3(1283.0 + 5.0 * float(i), 41.0, -50.0), Vector3(14.0, 0.7, 14.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL_L * 0.9, "wear": 0.5, "r": 0.2})
	p.plate(Vector3(1322.0, 28.0, -62.0), Vector3(1342.0, 55.0, -38.0), Parts.STEEL_L * 0.9, 0.55)
	k.put(Kit.S.CYL, Vector3(1368.0, 40.0, -50.0), Vector3(12.0, 22.0, 12.0), Kit.M.ROPE, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.13, 0.13, 0.125)})
	for rx in [1346.0, 1391.0]:
		k.put(Kit.S.CYL, Vector3(float(rx), 40.0, -50.0), Vector3(16.0, 1.6, 16.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL, "wear": 0.7})
	p.plate(Vector3(1393.0, 36.0, -56.0), Vector3(1402.0, 55.0, -44.0), Parts.STEEL, 0.5)
	# 양쪽 기둥으로 늘어진 전선
	p.sag(Vector3(748.0, 40.0, -226.0), Vector3(1190.0, 60.0, -52.0), 66.0, 1.5)
	p.sag(Vector3(748.0, 48.0, -226.0), Vector3(1190.0, 66.0, -50.0), 84.0, 1.0)
	p.sag(Vector3(1508.0, 60.0, -52.0), Vector3(1540.0, 20.0, -82.0), 12.0, 1.3)
	p.sag(Vector3(1632.0, 28.0, -100.0), Vector3(2062.0, 16.0, -228.0), 78.0, 1.5)
	# 다리에 붙은 조작반
	p.plate(Vector3(1412.0, 512.0, -36.0), Vector3(1434.0, 546.0, -27.0), Parts.STEEL_L * 0.9, 0.6)
	k.put(Kit.S.CYL, Vector3(1423.0, 530.0, -26.4), Vector3(3.6, 1.0, 3.6), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.32, 0.31, 0.28), "wear": 0.7})
	k.put(Kit.S.CYL, Vector3(1423.0, 519.0, -26.4), Vector3(1.5, 0.8, 1.5), Kit.M.GLOW, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(1.0, 0.95, 0.85), "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	p.conduit(Vector3(1423.0, 92.0, -31.0), Vector3(1423.0, 512.0, -31.0), 1.5)
	# 고정 발판. 앞 모서리의 흰 칠은 _lips 가 두른다.
	p.plate(Vector3(x - w, y + 0.4, -56.0), Vector3(x + w, y + 4.0, 4.0), Parts.STEEL_L * 0.8, 0.6)
	p.beam(Vector3(x - w, y + 12.5, 0.5), Vector3(x + w, y + 12.5, 0.5), 4.0, 8.0, Parts.STEEL, 0.5, 90.0)
	p.beam(Vector3(x - 92.0, y + 14.0, -50.0), Vector3(x + 92.0, y + 14.0, -50.0), 5.0, 9.0, Parts.STEEL, 0.5, 90.0)
	for i in 4:
		var bx: float = x - w + 10.0 + float(i) * (w * 2.0 - 20.0) / 3.0
		p.beam(Vector3(bx, y + 11.0, -46.0), Vector3(bx, y + 11.0, 0.0), 4.0, 7.0, Parts.STEEL, 0.45)

# 네 귀에 ㄱ자 강을 세우고 엇살로 엮은 기둥
func _lattice(x: float, y0: float, y1: float, z0: float, z1: float, half: float) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [0.0, 1.0]:
			var z: float = z1 if float(sz) > 0.5 else z0
			k.bar(Kit.S.ANGLE, Vector3(x + half * float(sx), y0, z), Vector3(x + half * float(sx), y1, z), 3.4, 3.4, Kit.M.PAINT,
				{"tint": Parts.STEEL, "wear": 0.5, "r": 0.2, "a": Vector4(1.3, 0.0, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0)}, (180.0 if float(sx) > 0.0 else 0.0) + (90.0 if float(sz) * 2.0 - 1.0 == float(sx) else 0.0))
	for z in [z0, z1]:
		k.put(Kit.S.TRUSS, Vector3(x, (y0 + y1) * 0.5, float(z)), Vector3((y1 - y0) * 0.5, half, 1.2), Kit.M.PAINT,
			{"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL, "wear": 0.5, "a": Vector4(27.0, 0.9, 1.1, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0)})

# ── 구덩이를 건너는 레일 ────────────────────────────────────
# 밟는 자리가 아니다. 형강으로 지으면 평평한 윗면이 발판으로 보여 플레이어가 뛰어내리므로, 가는 봉 두 줄만 건너지른다.
# 봉은 빛을 먹는 검은색이라 위에 밝은 줄이 서지 않는다. 양 끝의 노란 멈춤쇠는 발판 끝이 거기까지 간다는 표시다.

const RAIL_Z: float = -22.0

func _tracks() -> void:
	_on(L.FIX)
	_track(map["moving_platforms"][0], [776.0, 884.0, 1013.0, 1118.0])
	_track(map["moving_platforms"][2], [1662.0, 1771.0, 1863.0, 1968.0, 2057.0])
	# 한쪽 끝은 승강탑의 다리와 1번 기둥이 잡고, 다른 쪽 끝만 가는 기둥이 뒤에서 받친다.
	# 1번 기둥은 시차가 다른 층이라 잇는 쇠를 그리면 카메라가 움직일 때 어긋난다. 멈춤쇠가 가려 주므로 그리지 않는다.
	var a: Vector2 = map["moving_platforms"][0]["from"]
	var b: Vector2 = map["moving_platforms"][2]["from"]
	p.plate(Vector3(1217.0, a.y + 6.0, -50.0), Vector3(1228.0, a.y + 14.0, -28.0), Parts.STEEL * 0.7, 0.4)
	for e in [Vector2(698.0, a.y), Vector2(2142.0, b.y)]:
		var v: Vector2 = e
		p.plate(Vector3(v.x - 1.4, v.y - 2.0, -60.0), Vector3(v.x + 1.4, GROUND, -56.0), Parts.STEEL * 0.7, 0.35)
		p.plate(Vector3(v.x - 1.4, v.y + 1.0, -58.0), Vector3(v.x + 1.4, v.y + 8.0, -28.0), Parts.STEEL * 0.7, 0.35)

func _track(m: Dictionary, ties: Array) -> void:
	var y: float = (m["from"] as Vector2).y + 4.6       # 뒤로 물러난 만큼 낮춰야 화면에서 발판 두께의 가운데를 지난다
	var half: float = float(m["w"]) * 0.5
	var x0: float = (m["from"] as Vector2).x - half - 1.0
	var x1: float = (m["to"] as Vector2).x + half + 1.0
	for dy in [-4.6, 4.6]:
		k.bar(Kit.S.CYL, Vector3(x0 - 8.0, y + float(dy), RAIL_Z), Vector3(x1 + 8.0, y + float(dy), RAIL_Z), 1.6, 1.6, Kit.M.PLAIN, DULL)
	# 두 봉을 묶는 짧은 쇠
	for x in ties:
		k.block(Vector3(float(x) - 1.5, y - 7.0, RAIL_Z - 2.4), Vector3(float(x) + 1.5, y + 7.0, RAIL_Z + 1.0), Kit.M.PLAIN, DULL)
	# 발판이 닿아 서는 멈춤쇠. 검은 고무를 물린 노란 쇳덩이다
	for e in [[x0, -1.0], [x1, 1.0]]:
		var x: float = e[0]
		var d: float = e[1]
		k.put(Kit.S.CYL, Vector3(x + 2.4 * d, y, RAIL_Z), Vector3(5.0, 2.4, 5.0), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.030, 0.030, 0.031), "r": 1.4})
		k.block(Vector3(x + 10.5 * d - 6.0, y - 8.5, RAIL_Z - 7.0), Vector3(x + 10.5 * d + 6.0, y + 8.5, RAIL_Z + 7.0), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.38, "r": 1.2, "b": Vector4(0.6, 0.0, 0.20, 0.0)})
		k.put(Kit.S.CYL, Vector3(x + 10.5 * d, y, RAIL_Z + 7.4), Vector3(2.4, 0.9, 2.4), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BLACK, "wear": 0.2, "r": 0.4})

# ── 가시 ───────────────────────────────────────────────────
# 앞줄의 끝은 판정과 같은 y = 570 이고 간격도 게임과 같다(24px). 뒷줄은 낮아서 화면에서 앞줄보다 솟지 않는다.

func _spikes() -> void:
	_on(L.FIX)
	for e in map["spikes"]:
		var s: Dictionary = e
		var c: float = float(s["x"])
		var half: float = float(s["w"]) * 0.5
		var first: float = c - floorf(half) + 18.0
		var n: int = int((c + half - 12.0 - (first - 6.0)) / 24.0) + 1
		var mid: float = first + float(n - 1) * 12.0
		for row in [[-1.0, 570.0, 0.0, 1.0], [-30.0, 578.0, 12.0, 0.55], [-62.0, 582.0, 0.0, 0.35]]:
			var z: float = float(row[0])
			var top: float = float(row[1])
			var many: int = n if float(row[2]) == 0.0 else n - 1
			for i in many:
				var x: float = mid + (float(i) - float(many - 1) * 0.5) * 24.0
				k.put(Kit.S.CONES, Vector3(x, (top + 594.0) * 0.5, z), Vector3(4.9, (594.0 - top) * 0.5, 4.9), Kit.M.HOT,
						{"rot": Vector3(0.0, 45.0, 0.0), "tint": Color(1.0, 0.20, 0.022), "a": Vector4(9.8, 4.7, 1.0, 0.0), "b": Vector4(1.7 * float(row[3]), 0.0, 0.0, 0.0)})
			k.block(Vector3(c - half - 3.0, 593.0, z - 7.0), Vector3(c + half + 3.0, 601.0, z + 7.0), Kit.M.PAINT, {"tint": DANGER if z > -10.0 else Parts.STEEL * 0.4, "wear": 0.42, "r": 0.5, "b": Vector4(0.8, 0.0, 0.0, 0.85)})
		for ex in [c - half - 1.0, c + half + 1.0]:
			k.block(Vector3(float(ex) - 3.0, 588.0, -70.0), Vector3(float(ex) + 3.0, 602.0, 7.0), Kit.M.PAINT, {"tint": DANGER, "wear": 0.42, "r": 0.5, "b": Vector4(0.8, 0.0, 0.0, 0.7)})
		k.rect_light(Vector3(c, 586.0, -16.0), Vector3(half - 10.0, 0.0, 0.0), Vector3(0.0, 0.0, 6.0), Vector3(0.0, -1.0, -0.4), Color(1.0, 0.33, 0.07), 0.55, 80.0, 90.0, G.HOT)
		k.rect_light(Vector3(c, 606.0, -40.0), Vector3(half - 10.0, 0.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(0.0, 1.0, -0.1), Color(1.0, 0.36, 0.09), 0.30, 80.0, 90.0, G.HOT)

# ── 오른쪽 벽과 2번 하역문 ─────────────────────────────────

func _right() -> void:
	_on(L.WALL)
	k.letters("2", Vector3(2240.0, 282.0, BACK), 58.0, Kit.F.WALL, PAINT_W, 0.75)
	p.beam(Vector3(2240.0, 170.0, BACK), Vector3(2240.0, 170.0, -224.0), 2.4, 2.4, Parts.STEEL, 0.5)
	p.flood(Vector3(2240.0, 180.0, -222.0), Vector3(2240.0, 420.0, -258.0), Vector2(26.0, 14.0), 330.0, 20.0, 44.0, G.CAGE)
	# 닫힌 하역문. 홈통, 받이 고무, 문턱 앞의 말뚝이 있다.
	p.shutter(2154.0, 2326.0, 352.0, 600.0, BACK + 8.0, Color(0.205, 0.206, 0.196))
	for x in [2141.0, 2339.0]:
		k.block(Vector3(float(x) - 6.0, 548.0, BACK), Vector3(float(x) + 6.0, 594.0, BACK + 14.0), Kit.M.RUBBER, {"tint": Parts.BLACK, "r": 2.0})
		p.bollard(float(x), GROUND, -190.0, 33.0, 5.0, Color(0.16, 0.16, 0.155))
	k.put(Kit.S.BOX, Vector3(2240.0, 599.0, BACK + 5.0), Vector3(80.0, 0.8, 0.8), Kit.M.GLOW, {"tint": Color(0.92, 0.96, 1.0), "b": Vector4(1.6, 0.0, 0.0, 0.0), "r": 0.1})
	k.mark(Kit.K.SCUFF, Vector3(2240.0, 560.0, BACK + 7.0), Vector2(80.0, 34.0), Kit.F.WALL, Color(0.060, 0.058, 0.056), 0.8)
	k.mark(Kit.K.RUN, Vector3(2240.0, 420.0, BACK + 7.0), Vector2(78.0, 70.0), Kit.F.WALL, Color(0.130, 0.092, 0.066), 0.55, Vector4(9.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(2240.0, 306.0, BACK), Vector2(26.0, 44.0), Kit.F.WALL, Color(0.090, 0.082, 0.072), 0.6, Vector4(8.0, 0.0, 0.0, 0.0))
	# 새는 배수관. 이음쇠 아래로 물때가 길게 남고 발치에 물이 고였다.
	p.pipe(Vector3(2372.0, -400.0, BACK + 14.0), Vector3(2372.0, 598.0, BACK + 14.0), 7.0, Parts.STEEL_L, 146.0, 0.6)
	for y in [60.0, 250.0, 440.0, 560.0]:
		p.plate(Vector3(2362.0, float(y) - 2.0, BACK), Vector3(2382.0, float(y) + 2.0, BACK + 23.0), Parts.STEEL, 0.6)
	k.mark(Kit.K.DAMP, Vector3(2374.0, 470.0, BACK), Vector2(34.0, 132.0), Kit.F.WALL, Color.BLACK, 0.9)
	k.mark(Kit.K.RUN, Vector3(2374.0, 440.0, BACK), Vector2(26.0, 160.0), Kit.F.WALL, Color(0.080, 0.076, 0.066), 0.85, Vector4(8.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.BLEACH, Vector3(2388.0, 420.0, BACK), Vector2(20.0, 130.0), Kit.F.WALL, Color(0.46, 0.45, 0.42), 0.55, Vector4(6.0, 0.0, 0.0, 0.0))

# ── 나가는 문이 있는 덩어리 ────────────────────────────────

func _exit() -> void:
	_on(L.FIX)
	var x: float = (map["goal_pos"] as Vector2).x
	var c: Dictionary = {"tint": Parts.CONC * 0.9, "b": Vector4(98.0, 124.0, 0.9, 0.6), "wear": 0.8, "r": 1.6}
	var z: float = -18.0
	k.block(Vector3(x - 86.0, TOP, -262.0), Vector3(x - 39.0, 604.0, z), Kit.M.CONCRETE, c)
	k.block(Vector3(x + 39.0, TOP, -262.0), Vector3(2800.0, 604.0, z), Kit.M.CONCRETE, c)
	k.block(Vector3(x - 40.0, TOP, -262.0), Vector3(x + 40.0, 450.0, z), Kit.M.CONCRETE, c)
	k.block(Vector3(x - 40.0, 440.0, -262.0), Vector3(x + 40.0, 604.0, -120.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 1.1, "b": Vector4(1000.0, 400.0, 0.3, 0.2)})
	for s in [-1.0, 1.0]:
		p.plate(Vector3(x + 39.0 * float(s) - 4.0, 448.0, -30.0), Vector3(x + 39.0 * float(s) + 4.0, 600.0, -13.0), Parts.STEEL_L, 0.6)
	p.plate(Vector3(x - 43.0, 443.0, -30.0), Vector3(x + 43.0, 451.0, -13.0), Parts.STEEL_L, 0.6)
	# 옆으로 밀려 들어간 문짝의 끝과 안쪽 벽의 손잡이
	p.plate(Vector3(x - 36.0, 452.0, -44.0), Vector3(x - 24.0, 600.0, -39.0), Color(0.27, 0.27, 0.255), 0.6)
	k.block(Vector3(x - 27.0, 512.0, -39.0), Vector3(x - 25.4, 540.0, -37.0), Kit.M.STEEL, {"tint": Parts.BARE})
	k.bar(Kit.S.CYL, Vector3(x - 34.0, 556.0, -116.0), Vector3(x + 34.0, 556.0, -116.0), 1.6, 1.6, Kit.M.STEEL, {"tint": Parts.BARE * 0.8})
	p.plate(Vector3(x + 50.0, 506.0, -18.0), Vector3(x + 62.0, 526.0, -14.0), Parts.STEEL_L, 0.5)
	k.put(Kit.S.BOX, Vector3(x + 56.0, 511.0, -13.8), Vector3(3.6, 1.6, 0.3), Kit.M.GLOW, {"tint": Color(1.0, 0.72, 0.34), "b": Vector4(1.4, 0.0, 0.0, 0.0), "r": 0.1})
	k.mark(Kit.K.SCUFF, Vector3(x - 62.0, 560.0, z), Vector2(22.0, 30.0), Kit.F.WALL, Color(0.08, 0.076, 0.072), 0.7)
	k.mark(Kit.K.RUN, Vector3(x - 62.0, 250.0, z), Vector2(20.0, 150.0), Kit.F.WALL, Color(0.085, 0.080, 0.072), 0.8, Vector4(8.0, 0.45, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(x + 96.0, 300.0, z), Vector2(30.0, 180.0), Kit.F.WALL, Color(0.085, 0.080, 0.072), 0.7, Vector4(9.0, 0.45, 0.0, 0.0))
	p.plate(Vector3(x - 37.0, 405.0, -18.0), Vector3(x + 37.0, 433.0, -8.0), Parts.STEEL, 0.4)
	k.put(Kit.S.BOX, Vector3(x, 419.0, -7.6), Vector3(33.0, 10.0, 0.6), Kit.M.GLOW, {"tint": Color(1.0, 0.68, 0.26), "b": Vector4(1.1, 0.0, 0.0, 0.0), "r": 0.3})

# ── 앞쪽 실루엣 ─────────────────────────────────────────────
# 보는 사람 바로 앞의 난간과 전선 더미. 초점이 맞지 않아 흐리고, 카메라가 움직이면 가장 빨리 지나간다.
# 바닥(600)보다 위로는 올라오지 않아 인물과 탄을 가리지 않는다.

func _front() -> void:
	_on(L.FRONT, Kit.GHOST)
	var z: float = 240.0
	for e in [Vector2(-260.0, 420.0), Vector2(700.0, 1080.0), Vector2(1480.0, 2060.0), Vector2(2360.0, 2900.0)]:
		var s: Vector2 = e
		k.put(Kit.S.RAILING, Vector3((s.x + s.y) * 0.5, 676.0, z), Vector3((s.y - s.x) * 0.5, 44.0, 2.6), Kit.M.PAINT, {"tint": Parts.STEEL * 0.8, "wear": 0.4, "a": Vector4(96.0, 2.6, 1.0, 5.0)})
	p.sag(Vector3(560.0, 628.0, z), Vector3(700.0, 634.0, z), 44.0, 3.0)
	p.sag(Vector3(1080.0, 634.0, z), Vector3(1480.0, 634.0, z), 70.0, 3.0)
	p.sag(Vector3(1086.0, 640.0, z), Vector3(1474.0, 640.0, z), 96.0, 2.0)
	p.sag(Vector3(2060.0, 634.0, z), Vector3(2360.0, 634.0, z), 62.0, 3.0)

# ── 움직이는 것 ────────────────────────────────────────────

func _movers() -> void:
	for e in [[L.FERRY_A, 0], [L.FERRY_B, 2]]:
		_on(int(e[0]), Kit.MOVER)
		var m: Dictionary = map["moving_platforms"][int(e[1])]
		_deck(_middle(m), float(m["w"]) * 0.5)
	_on(L.LIFT, Kit.MOVER)
	var up: Dictionary = map["moving_platforms"][1]
	var c: Vector2 = _middle(up)
	_deck(c, float(up["w"]) * 0.5)
	# 탑의 두 다리를 무는 안내 팔과 밧줄을 거는 멍에
	k.block(Vector3(c.x - 88.0, c.y + 1.0, -52.0), Vector3(c.x + 88.0, c.y + 10.0, -44.0), Kit.M.PLAIN, DULL)
	for s in [-1.0, 1.0]:
		for dy in [-9.0, 14.0]:
			k.put(Kit.S.CYL, Vector3(c.x + 77.0 * float(s), c.y + float(dy), -46.0), Vector3(4.6, 3.0, 4.6), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.8, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
		p.plate(Vector3(c.x + 79.0 * float(s) - 3.0, c.y - 16.0, -53.0), Vector3(c.x + 79.0 * float(s) + 3.0, c.y + 20.0, -49.0), Parts.STEEL, 0.5)
	k.block(Vector3(c.x - 9.0, c.y - 20.0, -66.0), Vector3(c.x + 9.0, c.y + 4.0, -58.0), Kit.M.PLAIN, DULL)
	k.put(Kit.S.CYL, Vector3(c.x, c.y - 23.0, -62.0), Vector3(3.4, 5.0, 3.4), Kit.M.PLAIN, DULL)
	# 평형추. 쇳덩이를 틀에 포개 넣었다.
	_on(L.WEIGHT, Kit.MOVER)
	var wy: float = 350.0
	k.put(Kit.S.PLATES, Vector3(WEIGHT_X, wy + 2.0, -62.0), Vector3(15.0, 50.0, 9.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.72, "wear": 0.48, "r": 0.8, "a": Vector4(10.0, 0.35, 0.7, 0.0), "b": Vector4(1.0, 0.0, 0.0, 0.0)})
	for s in [-1.0, 1.0]:
		p.plate(Vector3(WEIGHT_X + 16.0 * float(s) - 1.4, wy - 58.0, -70.0), Vector3(WEIGHT_X + 16.0 * float(s) + 1.4, wy + 56.0, -54.0), Parts.STEEL * 0.8, 0.45)
	p.plate(Vector3(WEIGHT_X - 17.0, wy - 60.0, -70.0), Vector3(WEIGHT_X + 17.0, wy - 54.0, -53.0), Parts.STEEL * 0.8, 0.45)
	p.plate(Vector3(WEIGHT_X - 17.0, wy + 52.0, -70.0), Vector3(WEIGHT_X + 17.0, wy + 57.0, -53.0), Parts.STEEL * 0.8, 0.45)
	k.put(Kit.S.CYL, Vector3(WEIGHT_X, wy - 64.0, -62.0), Vector3(3.4, 5.0, 3.4), Kit.M.STEEL, {"tint": Parts.BARE * 0.7})
	# 도르래. 도는 그림이라 고른 빛 아래에서 굽는다.
	_on(L.WHEEL, Kit.MOVER)
	k.put(Kit.S.SHEAVE, Vector3(WHEEL_A.x, WHEEL_A.y, -63.0), Vector3(WHEEL_R + 1.5, WHEEL_R + 1.5, 4.5), Kit.M.PAINT, {"tint": Parts.STEEL * 1.2, "wear": 0.7, "a": Vector4(4.2, 1.0, 5.0, 5.0), "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	k.rect_light(Vector3(WHEEL_A.x, WHEEL_A.y, 500.0), Vector3(300.0, 0.0, 0.0), Vector3(0.0, 300.0, 0.0), Vector3(0.0, 0.0, -1.0), Color(1.0, 1.0, 1.0), 0.35, 88.0, 89.0, G.PLAIN)

# 승강대의 상판. 밟는 면은 가운데에서 12 위, 두께는 24 다.
# 앞 모서리 전체에 안전 노랑을 두르고 양 끝에 빗금판을 단다. 노란 윗선과 빗금은 움직이는 발판에만 있다.
func _deck(c: Vector2, half: float) -> void:
	var y: float = c.y - 12.0
	var x0: float = c.x - half
	var x1: float = c.x + half
	# 미끄럼을 막는 검은 깔판. 앞의 노란 띠보다 밝거나 넓으면 회색 널빤지로 보인다
	k.block(Vector3(x0, y + 0.3, -34.0), Vector3(x1, y + 3.0, 0.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.030, 0.030), "r": 0.6, "b": Vector4(0.0, 0.0, 0.0, 1.0), "takes": true})
	k.mark(Kit.K.SCUFF, Vector3(c.x, y + 0.3, -22.0), Vector2(half - 6.0, 10.0), Kit.F.TOP, Color(0.060, 0.058, 0.055), 0.5)
	# 앞 보. 위아래 날개가 있는 홈강이다.
	k.block(Vector3(x0, y + 2.0, 0.0), Vector3(x1, y + 21.0, 3.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.75, "wear": 0.45, "r": 0.5, "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
	k.block(Vector3(x0, y, -12.0), Vector3(x1, y + 4.6, 6.5), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.46, "r": 0.9, "b": Vector4(0.5, 0.0, 0.22, 0.0), "takes": true})
	k.mark(Kit.K.SCUFF, Vector3(c.x, y, -3.0), Vector2(half * 0.7, 7.0), Kit.F.TOP, Color(0.060, 0.052, 0.040), 0.45)
	k.block(Vector3(x0, y + 20.6, 1.0), Vector3(x1, y + 24.0, 6.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.8, "wear": 0.5, "r": 0.7, "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	for s in [-1.0, 1.0]:
		var ex: float = c.x + (half - 12.0) * float(s)
		k.block(Vector3(ex - 12.0, y + 4.6, 2.0), Vector3(ex + 12.0, y + 24.0, 6.2), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.45, "r": 0.6, "b": Vector4(0.6, 0.0, 0.22, 0.0), "takes": true})
		k.mark(Kit.K.HAZARD, Vector3(ex, y + 14.6, 6.2), Vector2(13.0, 10.0), Kit.F.WALL, INK, 1.0, Vector4(11.0, float(s), 0.0, 0.0))
		# 봉을 무는 바퀴의 굴대집. 움직이는 물건이라는 것을 가운데에서 한 번 더 알린다
		for ring in [[6.8, 5.0, Parts.BARE * 0.9, 0.05], [4.9, 5.4, Parts.BLACK, 0.0], [2.3, 6.6, Parts.BARE * 0.9, 0.06]]:
			k.put(Kit.S.CYL, Vector3(c.x + 15.0 * float(s), y + 13.0, float(ring[1]) - 1.0), Vector3(float(ring[0]), 1.0, float(ring[0])), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": ring[2], "wear": 0.4, "r": 0.5, "b": Vector4(0.5, 0.0, float(ring[3]), 0.0)})
	# 보강판
	for dx in [-52.0, -34.0, 34.0, 52.0]:
		if absf(float(dx)) < half - 26.0:
			k.block(Vector3(c.x + float(dx) - 0.8, y + 4.0, 2.5), Vector3(c.x + float(dx) + 0.8, y + 21.0, 5.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.8, "wear": 0.5, "r": 0.3, "b": Vector4(0.8, 0.0, 0.0, 0.0)})

# ── 밟는 끝 ─────────────────────────────────────────────────
# 움직이지 않는 바닥과 발판의 앞 모서리에 바랜 흰 칠을 두른다. 화면에서 옅은 윗선이 있으면 설 수 있는 자리다.
# 한 번에 칠한 것이 아니라 토막마다 닳은 모양이 다르다.

func _lips() -> void:
	_on(L.FIX)
	var pits: Array = _pits()
	var a: Vector2 = pits[0]
	var b: Vector2 = pits[1]
	for e in [Vector2(-60.0, a.x), Vector2(a.y, b.x), Vector2(b.y, (map["goal_pos"] as Vector2).x + 180.0)]:
		var s: Vector2 = e
		var x: float = s.x
		var i: int = 0
		while x < s.y - 1.0:
			var to: float = minf(x + [212.0, 268.0, 178.0, 244.0, 231.0][i % 5], s.y)
			if s.y - to < 70.0:
				to = s.y
			_lip(x, to, GROUND, 3.0, EDGE + 0.6, 0.14)
			x = to + 0.7
			i += 1
	var up: Dictionary = map["platforms"][0]
	var c: Vector2 = up["pos"]
	_lip(c.x - float(up["w"]) * 0.5, c.x + float(up["w"]) * 0.5, c.y - 12.0, 4.0, 6.4, 0.18)

func _lip(x0: float, x1: float, y: float, thick: float, z: float, shine: float) -> void:
	k.block(Vector3(x0, y - 0.1, 0.0), Vector3(x1, y + thick, z), Kit.M.PAINT, {"tint": LIP, "wear": 0.46, "r": 0.9, "b": Vector4(0.5, 0.0, shine, 0.0)})

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_on(L.FIX)
	# 승강탑 머리의 투광등 두 대. 왼쪽 구덩이와 벽을 비춘다.
	p.flood(Vector3(1192.0, 98.0, -8.0), Vector3(860.0, 600.0, -130.0), Vector2(36.0, 24.0), 2100.0, 9.0, 18.0, G.KEY)
	p.flood(Vector3(1222.0, 104.0, 2.0), Vector3(1060.0, 600.0, -70.0), Vector2(30.0, 22.0), 1100.0, 7.0, 15.0, G.KEY)
	# 탑의 오른쪽 끝에서 1번 기둥을 스치는 등
	p.flood(Vector3(1452.0, 98.0, 34.0), Vector3(1600.0, 600.0, -84.0), Vector2(26.0, 18.0), 760.0, 12.0, 27.0, G.KEY)
	# 머리 보 밑의 작업등. 고정 발판과 승강대의 윗면을 위에서 밝혀 밟는 자리가 읽힌다.
	p.flood(Vector3(1392.0, 96.0, -16.0), Vector3(1322.0, 600.0, -24.0), Vector2(24.0, 16.0), 360.0, 12.0, 25.0, G.KEY)
	# 오른쪽 구덩이 위의 투광등
	_on(L.PIER)
	p.flood(Vector3(1846.0, 58.0, -150.0), Vector3(1890.0, 600.0, -100.0), Vector2(34.0, 24.0), 1300.0, 9.0, 19.0, G.SECOND)
	# 마당의 등
	_on(L.YARD)
	p.flood(Vector3(520.0, -6.0, -110.0), Vector3(330.0, 600.0, -190.0), Vector2(26.0, 20.0), 700.0, 14.0, 34.0, G.YARD)
	# 나가는 문의 안쪽
	_on(L.FIX)
	var x: float = (map["goal_pos"] as Vector2).x
	k.rect_light(Vector3(x, 456.0, -76.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, 1.0, 0.18), Color(1.0, 0.66, 0.30), 30.0, 70.0, 89.0, G.DOOR)
	# 바닥 아래의 벽등. 관이 지나는 곳을 알아볼 만큼만 켠다.
	for lx in [150.0, 560.0, 1420.0, 2180.0, 2480.0]:
		p.tube(Vector3(float(lx), 673.0, 0.0), 17.0, 46.0, G.SICK if float(lx) == SICK_X else G.LOW, Color(1.0, 0.90, 0.74))
	# 승강로 꼭대기의 천창. 회랑의 턱과 짐의 윗면에 빛이 걸리고 아래층은 어둠에 잠긴다.
	k.rect_light(Vector3(1250.0, -1250.0, -860.0), Vector3(1100.0, 0.0, 0.0), Vector3(0.0, 0.0, 260.0), Vector3(0.0, 1.0, 0.0), Color(0.84, 0.92, 1.0), 9.0, 60.0, 86.0, G.SKY)
	# 깊은 홀의 높은 등. 빛이 위에만 고이고 아래로는 잦아든다. 매달린 승강대의 뒤와 위를 비춰 윤곽이 산다.
	for e in [[905.0, -300.0, -1010.0, 1.0], [1960.0, -330.0, -1000.0, 0.7], [140.0, -330.0, -1000.0, 0.5]]:
		k.rect_light(Vector3(float(e[0]), float(e[1]), float(e[2])), Vector3(26.0, 0.0, 0.0), Vector3(0.0, 0.0, 26.0), Vector3(0.0, 1.0, 0.0), Color(0.88, 0.94, 1.0), 230.0 * float(e[3]), 12.0, 27.0, G.HALL)
	# 승강로 건너편에서 하역장 쪽을 비추는 등. 난간과 기둥의 그림자가 바닥을 타고 앞으로 길게 눕고, 젖은 바닥이 번득인다.
	_on(L.MID)
	p.flood(Vector3(1262.0, -196.0, -930.0), Vector3(1196.0, 600.0, -50.0), Vector2(44.0, 30.0), 1500.0, 7.0, 15.0, G.HALL, Color(0.90, 0.95, 1.0))
	p.flood(Vector3(1986.0, -196.0, -930.0), Vector3(1820.0, 600.0, -50.0), Vector2(40.0, 28.0), 1300.0, 7.0, 14.0, G.HALL, Color(0.90, 0.95, 1.0))
	_on(L.FIX)
	# 하역장 천장, 보는 쪽 머리 위의 큰 등 세 대. 앞면의 굴곡이 드러날 만큼만 비스듬히 스친다. 화면에는 나오지 않는다.
	for e in [[330.0, 1.0], [1230.0, 1.25], [2170.0, 0.9]]:
		k.rect_light(Vector3(float(e[0]), -620.0, 380.0), Vector3(120.0, 0.0, 0.0), Vector3(0.0, 0.0, 34.0), Vector3(0.0, 0.93, -0.36), Color(1.0, 0.97, 0.92), 14.0 * float(e[1]), 26.0, 52.0, G.FILL)
	k.rect_light(Vector3(1300.0, -640.0, 640.0), Vector3(1900.0, 0.0, 0.0), Vector3(0.0, 90.0, 90.0), Vector3(0.0, 0.72, -0.69), Color(0.90, 0.95, 1.0), 0.22, 70.0, 88.0, G.FILL)
