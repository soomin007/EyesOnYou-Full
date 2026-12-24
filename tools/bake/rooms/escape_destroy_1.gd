extends RefCounted

# 꺼진 통로(5막, 파기 탈출의 둘째 방). 중층 정비 통로의 바닥판이 세 군데 내려앉아, 불이 난 아래층의 잉걸불빛이 그 틈으로 올라온다.
# 왼쪽의 판은 깊이 꺼지고 많이 기울었고 연기가 짙다. 오른쪽으로 갈수록 덜 기울고 옅어지다가, 끝에서는 바닥도 등도 성하다.
# 꺼진 자리에는 격자 바닥만 남아 요원이 그 위를 달린다. 화면 아래의 잘린 자리로 아래층이 그대로 들여다보인다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsEscape 의 route_escape_destroy)에서 읽는다. 바닥은 y = 600 이다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Fall: GDScript = preload("res://tools/bake/parts/Fall.gd")
const Hangar: GDScript = preload("res://tools/bake/parts/Hangar.gd")
const Seal: GDScript = preload("res://tools/bake/parts/Seal.gd")

const NAME: String = "escape_destroy_1"
const WIDE: float = 2400.0
const GROUND: float = 600.0
const EDGE: float = 9.0
const X0: float = -260.0
const X1: float = 2700.0
const CEIL: float = 134.0
const BACK: float = -300.0                       # 강판을 댄 뒷벽
const KERB: Vector2 = Vector2(470.0, -284.0)     # 벽 아래쪽 콘크리트의 윗면과 앞면. 아래층의 벽까지 이어진다
const THICK: float = 34.0                        # 바닥판의 두께
const LOW: float = 905.0                         # 아래층의 바닥
const LEFT: float = 18.0                         # 왼쪽 끝 벽의 안쪽 면
const HEAD: float = 2172.0                       # 출구가 난 격벽의 왼쪽 면
const WALKWAY: float = -46.0                     # 남은 통로의 뒤 끝
# 꺼진 자리 [왼쪽, 오른쪽, 불빛의 세기, 내려앉은 판의 왼쪽, 오른쪽, 앞 끝의 높이, 앞 끝의 깊이]
const PITS: Array = [[330.0, 660.0, 1.0, 392.0, 596.0, 712.0, -98.0], [900.0, 1180.0, 0.52, 946.0, 1118.0, 668.0, -84.0], [1500.0, 1700.0, 0.26, 1530.0, 1672.0, 632.0, -76.0]]
const POSTS: Array = [212.0, 786.0, 1246.0, 1776.0]

enum G { ONE = 1, TWO = 2, THREE = 4, LAMP = 8, LAST = 16, FILL = 32, DOOR = 64 }

var k: RefCounted = null
var p: RefCounted = null
var f: RefCounted = null
var h: RefCounted = null
var map: Dictionary = MapData.room("route_escape_destroy", 1)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.LAMP | G.LAST,
		"fog": 0.00048, "fog_g": 0.42, "amb": Vector4(0.0050, 0.0054, 0.0068, 0.024),
		"fog_tint": Vector4(0.98, 0.99, 1.0, 0.0),
	}

func zones() -> Dictionary:
	return {
		"wall": {"scale": 1.3, "spp": 80},
		"near": {"scale": 1.6, "spp": 80},
		"low": {"scale": 1.3, "spp": 80},
	}

func beams() -> Array:
	var out: Array = []
	for i in PITS.size():
		var mid: float = (float(PITS[i][0]) + float(PITS[i][1])) * 0.5
		out.append({"name": "pit%d" % i, "from": Vector3(mid, 860.0, -180.0), "to": Vector3(mid, 250.0, -180.0), "wide": 24.0, "fog_lights": 1 << i, "fog": 0.0008, "behind": -180.0, "floor": 540.0, "soft": [120.0, 20.0, 40.0], "order": [[-180.0, 1.0]]})
	return out

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	f = Fall.new(kit)
	h = Hangar.new(kit)
	_shell()
	_floor()
	_posts()
	_sunken()
	_over()
	_ends()
	_lights()
	f.chill()
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, NAME)

# ── 통로의 몸 ────────────────────────────────────────────────

func _shell() -> void:
	k.zone = "wall"
	var of: int = k.masses.size()
	h.plating(X0, HEAD + 40.0, BACK, [
		[CEIL - 4.0, 262.0, [96.0, 372.0, 560.0, 826.0, 1010.0, 1296.0, 1530.0, 1716.0, 1990.0]],
		[262.0, 398.0, [-40.0, 236.0, 486.0, 662.0, 930.0, 1168.0, 1410.0, 1620.0, 1880.0, 2090.0]],
		[398.0, KERB.x + 4.0, [150.0, 418.0, 716.0, 880.0, 1100.0, 1350.0, 1580.0, 1810.0, 2040.0]],
	], f.HULL * 1.25, [Rect2(486.0, 262.0, 176.0, 136.0), Rect2(96.0, 398.0, 54.0, 76.0)])
	# 판이 떨어진 자리의 속. 콘크리트 벽에 가는 배관 둘이 지나간다
	k.face(of, "r", Vector3(478.0, 262.0, BACK - 26.0), Vector3(486.0, 398.0, BACK))
	k.face(of, "l", Vector3(662.0, 262.0, BACK - 26.0), Vector3(670.0, 398.0, BACK))
	k.face(of, "t", Vector3(486.0, 398.0, BACK - 26.0), Vector3(662.0, 406.0, BACK))
	k.solid(Vector3(50.0, 236.0, BACK - 60.0), Vector3(720.0, 486.0, BACK - 25.5), Kit.M.CONCRETE, f.slag(0.50, {"wear": 0.9, "seed": 66}), {"sides": ""})
	k.card(BACK - 17.0)
	for y in [306.0, 324.0]:
		k.bar(Kit.S.CYL, Vector3(480.0, float(y), BACK - 20.0), Vector3(668.0, float(y), BACK - 20.0), 4.0, 4.0, Kit.M.PAINT, f.hull(1.6))
	k.uncard()
	k.mass(Vector3(X0, KERB.x, BACK - 20.0), Vector3(HEAD + 40.0, LOW + 4.0, KERB.y), {"sides": "t"})
	k.block(Vector3(X0, KERB.x, BACK - 20.0), Vector3(HEAD + 40.0, LOW + 4.0, KERB.y), Kit.M.CONCRETE, f.slag(0.95, {"b": Vector4(236.0, 0.0, 0.9, 0.6), "wear": 0.8, "seed": 61}))
	k.close()
	k.zone = "near"
	k.mass(Vector3(X0, -520.0, BACK - 30.0), Vector3(X1, CEIL, EDGE - 3.0), {"sides": "b", "hollow": true})
	k.block(Vector3(X0, -520.0, BACK - 30.0), Vector3(X1, CEIL, EDGE - 4.0), Kit.M.CONCRETE, f.slag(0.42, {"b": Vector4(0.0, 96.0, 1.0, 0.8), "wear": 0.9, "seed": 62}))
	k.close()
	k.card(EDGE - 1.0)      # 천장판의 앞 모서리를 따라가는 강재
	p.beam(Vector3(X0, CEIL - 9.0, EDGE - 5.0), Vector3(X1, CEIL - 9.0, EDGE - 5.0), 9.0, 5.0, f.HULL * 1.5, 0.6, 90.0, 1.4, 1.8)
	k.uncard()

func _floor() -> void:
	k.zone = "near"
	var from: float = X0
	for i in PITS.size() + 1:
		var to: float = float(PITS[i][0]) if i < PITS.size() else X1
		var m: int = k.mass(Vector3(from, GROUND, KERB.y - 6.0), Vector3(to, GROUND + THICK, EDGE), {"sides": "tlr", "look": "floor", "hollow": true})
		k.block(Vector3(from + 1.0, GROUND, KERB.y - 6.0), Vector3(to - 1.0, GROUND + 14.0, EDGE), Kit.M.FLOOR, {"tint": Color(0.105, 0.106, 0.112), "b": Vector4(150.0, 0.35, 0.0, 0.0), "takes": true, "seed": 67 + i})
		k.block(Vector3(from + 4.0, GROUND + 13.0, KERB.y - 6.0), Vector3(to - 4.0, GROUND + THICK, EDGE - 2.0), Kit.M.CONCRETE, f.slag(0.62, {"wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8), "seed": 71 + i}))
		if i > 0:
			f.torn_edge(from, -1.0, GROUND, THICK, KERB.y, WALKWAY - 8.0)
		if i < PITS.size():
			f.torn_edge(to, 1.0, GROUND, THICK, KERB.y, WALKWAY - 8.0)
		f._lips(from, to, [], GROUND, 3.6, EDGE + 0.3, 0.14)
		k.close()
		if i == PITS.size():
			floor_ = m
		else:
			f.catwalk(to, float(PITS[i][1]), GROUND, WALKWAY, EDGE + 0.3)
			from = float(PITS[i][1])
	k.zone = "low"
	k.solid(Vector3(X0, LOW, KERB.y - 6.0), Vector3(X1, LOW + 20.0, EDGE), Kit.M.CONCRETE, f.slag(0.5, {"seed": 75}), {"sides": "t"})

# 기둥과 천장 보. 아래층의 기둥이 바닥판을 받치고, 그 위에 이 층의 기둥이 선다
func _posts() -> void:
	const FRONT: float = -238.0
	var c: Dictionary = f.slag(1.1, {"wear": 0.8, "b": Vector4(0.0, 150.0, 0.8, 0.6), "seed": 64})
	for x in POSTS:
		var a: float = float(x) - 24.0
		var b: float = float(x) + 24.0
		k.zone = "near"
		k.solid(Vector3(a, CEIL + 38.0, KERB.y - 2.0), Vector3(b, GROUND, FRONT), Kit.M.CONCRETE, c, {"sides": "lr"})
		k.solid(Vector3(a, CEIL - 2.0, KERB.y - 14.0), Vector3(b, CEIL + 38.0, EDGE - 6.0), Kit.M.CONCRETE, c, {"sides": "blr"})
		k.zone = "low"
		k.solid(Vector3(a, GROUND + THICK, KERB.y - 2.0), Vector3(b, LOW, FRONT), Kit.M.CONCRETE, c, {"sides": "lr"})

# ── 내려앉은 판과 아래층의 불 ─────────────────────────────────

func _sunken() -> void:
	for i in PITS.size():
		var e: Array = PITS[i]
		var mid: float = (float(e[3]) + float(e[4])) * 0.5
		var half: float = (float(e[4]) - float(e[3])) * 0.5
		k.zone = "near"
		f.tray(float(e[3]), float(e[4]), Vector2(GROUND + 3.0, KERB.y - 2.0), Vector2(float(e[5]), float(e[6])), {"thick": 26.0, "skin": Color(0.080, 0.080, 0.084)})
		k.zone = "low"
		var rise: float = LOW - float(e[5]) - 14.0
		var wide: float = maxf(half * 1.8, rise * 1.15)      # 깨진 콘크리트는 마흔 도보다 가파르게 쌓이지 않는다
		f.spill(mid - half * 0.7, float(e[6]) - 92.0, wide, rise * 0.72, {"foot": LOW, "deep": 42.0, "bars": 4, "tone": 0.7})      # 판의 앞 끝이 이 더미에 얹혔다
		f.spill(mid + half * 0.3, float(e[6]) - 56.0, wide, rise, {"foot": LOW, "deep": 46.0, "bars": 6, "tone": 0.8})
		var bits: Array = [
			[[mid - half * 1.15, LOW - rise * 0.52, 62.0, 24.0], [mid + half * 1.12, LOW - rise * 0.60, 54.0, -33.0], [mid + half * 0.10, LOW - rise * 0.34, 74.0, -9.0]],
			[[mid - half * 0.70, LOW - rise * 0.62, 66.0, -21.0], [mid + half * 1.35, LOW - rise * 0.30, 58.0, 12.0]],
			[[mid + half * 1.05, LOW - rise * 0.46, 60.0, 31.0], [mid - half * 0.85, LOW - rise * 0.28, 48.0, -7.0]],
		][i]
		f.shards(bits, float(e[6]) - 2.0)
		f.embers(mid, float(e[6]) - 60.0, half * 1.35, (LOW - float(e[5])) * 0.8, 0.0, G.ONE, {"foot": LOW, "deep": 50.0})
		for q in [[float(e[0]), 1.0], [float(e[1]), -1.0]]:      # 끝에서 삐져나와 휜 철근
			f.rebars(Vector3(float(q[0]), GROUND + 20.0, KERB.y + 14.0), Vector3(float(q[0]), GROUND + 20.0, WALKWAY - 14.0), Vector3(float(q[1]), 0.35, 0.0), 26.0, 3, 0.9, 0.6)

# ── 천장에 매달린 것 ─────────────────────────────────────────

func _over() -> void:
	k.zone = "near"
	f.hung_tray(Vector2(80.0, 176.0), Vector2(548.0, 288.0), -150.0, [[110.0, CEIL]], 150.0)
	f.hung_tray(Vector2(690.0, 238.0), Vector2(1080.0, 180.0), -150.0, [[1050.0, CEIL], [860.0, CEIL]], 110.0)
	f.hung_tray(Vector2(1300.0, 184.0), Vector2(HEAD + 4.0, 176.0), -150.0, [[1340.0, CEIL], [1590.0, CEIL], [1890.0, CEIL], [2120.0, CEIL]], 0.0)
	f.tube_lamp(500.0, CEIL, -96.0, 52.0, 0.0, G.LAMP, 66.0)
	f.tube_lamp(1100.0, CEIL, -96.0, 52.0, 0.0, G.LAMP)
	f.tube_lamp(1420.0, CEIL, -96.0, 52.0, 78.0, G.LAMP)
	f.tube_lamp(2010.0, CEIL, -96.0, 52.0, 104.0, G.LAST)

# ── 양 끝 ───────────────────────────────────────────────────

func _ends() -> void:
	const Z: float = -16.0
	var door: float = (map["goal_pos"] as Vector2).x
	var c: Dictionary = f.slag(1.05, {"b": Vector4(150.0, 118.0, 0.9, 0.6), "wear": 0.8, "seed": 64})
	k.zone = "near"
	for e in [[CEIL - 2.0, GROUND], [GROUND + THICK, LOW]]:
		k.solid(Vector3(X0, float(e[0]), BACK - 24.0), Vector3(LEFT, float(e[1]), EDGE - 1.0), Kit.M.CONCRETE, f.slag(0.8, {"b": Vector4(150.0, 118.0, 0.9, 0.6), "wear": 0.8, "seed": 63}), {"sides": "r"})
	k.mass(Vector3(HEAD, CEIL - 2.0, BACK - 24.0), Vector3(X1, GROUND, Z), {"sides": "l", "hollow": true})
	k.block(Vector3(HEAD, CEIL - 2.0, BACK - 24.0), Vector3(door - 34.0, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door + 34.0, CEIL - 2.0, BACK - 24.0), Vector3(X1, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door - 34.0, CEIL - 2.0, BACK - 24.0), Vector3(door + 34.0, GROUND - 162.0, Z), Kit.M.CONCRETE, c)
	k.close()
	k.solid(Vector3(HEAD, GROUND + THICK, BACK - 24.0), Vector3(X1, LOW, EDGE - 2.0), Kit.M.CONCRETE, f.slag(0.5, {"seed": 65}), {"sides": "l"})
	Seal.new(k).steel_door(104.0, GROUND, KERB.y, 30.0, 122.0, f.HULL * 1.5)      # 들어온 문. 뒤에서 닫혔다
	# 벽에 건 이름판
	k.zone = "wall"
	k.block(Vector3(252.0, 296.0, BACK + 4.0), Vector3(454.0, 384.0, BACK + 8.0), Kit.M.PLAIN, {"tint": f.HULL * 0.9, "r": 1.0, "wear": 0.6, "takes": true})
	k.letters("hall", Vector3(353.0, 324.0, BACK + 8.0), 26.0, Kit.F.WALL, f.PALE, 0.8)
	k.letters("b2", Vector3(353.0, 360.0, BACK + 8.0), 24.0, Kit.F.WALL, f.PALE, 0.8)
	k.block(Vector3(1898.0, 296.0, BACK + 4.0), Vector3(2084.0, 352.0, BACK + 8.0), Kit.M.PLAIN, {"tint": f.HULL * 0.9, "r": 1.0, "wear": 0.6, "takes": true})
	k.letters("out", Vector3(1970.0, 324.0, BACK + 8.0), 28.0, Kit.F.WALL, f.PALE, 0.9)
	k.letters("way", Vector3(2056.0, 325.0, BACK + 8.0), 20.0, Kit.F.WALL, f.PALE, 0.9)

# ── 빛 ───────────────────────────────────────────────────────

func _lights() -> void:
	k.zone = "near"
	for i in PITS.size():
		var e: Array = PITS[i]
		var mid: float = (float(e[0]) + float(e[1])) * 0.5
		var half: float = (float(e[1]) - float(e[0])) * 0.5
		var pw: float = float(e[2])
		var g: int = 1 << i
		k.rect_light(Vector3(mid, LOW - 40.0, -214.0), Vector3(half * 0.86, 0.0, 0.0), Vector3(0.0, 0.0, 22.0), Vector3(0.0, -1.0, -0.12), f.EMBER, 15.0 * pw, 60.0, 88.0, g)      # 아래층의 불
		for q in [[float(e[0]), float(e[3])], [float(e[4]), float(e[1])]]:      # 내려앉은 판의 양옆 틈으로 올라와 벽을 핥는 빛
			var wide: float = float(q[1]) - float(q[0])
			k.rect_light(Vector3((float(q[0]) + float(q[1])) * 0.5, GROUND + 82.0, -176.0), Vector3(wide * 0.40, 0.0, 0.0), Vector3(0.0, 0.0, 44.0), Vector3(0.0, -1.0, -0.30), f.EMBER, 3800.0 / wide * pw, 14.0, 89.0, g)
	f.fill(-160.0, WIDE + 160.0, 60.0, 0.86, {"group": G.FILL})
