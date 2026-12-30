extends RefCounted

# 통제 회랑의 셋째 방(3막). 핵심부로 들어가는 검증 게이트 앞이다. 복도의 천장이 게이트로 갈수록 낮아지다가, 게이트 앞에서 트인다.
#   왼쪽    어두운 복도. 드나드는 사람을 대조하던 책상 둘이 벽에 붙어 있다
#   검사 줄  천장이 트이고, 짐을 통째로 지나가게 하던 터널형 검사기와 소독 증기를 대던 물탱크 둘, 천장에서 내려온 판독 팔이 차례로 서 있다
#   목      벽이 앞으로 나와 좁아진다
#   게이트  둥근 게이트에서 문짝을 빼냈지만 구멍은 쇠창살이 막고 있다. 안쪽은 불이 꺼져 어둡다. 갈 수 있는 문은 오른쪽 끝의 것 하나다
#   오른쪽  빼낸 문짝이 레일을 따라 옆으로 굴러가 서 있다. 노란 선이 그어진 바닥을 천장등이 비추고, 오른쪽 끝의 문으로 갈수록 밝다
# 바닥 밑에는 문짝을 굴리는 긴 축과 전동기가 있다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsFacility._control_checkgate)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const WatchParts: GDScript = preload("res://tools/bake/parts/Watch.gd")
const SealParts: GDScript = preload("res://tools/bake/parts/Seal.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const THICK: float = 58.0           # 바닥판의 두께
const UP: float = -300.0            # 짓는 가장 높은 곳
const WALL: float = -330.0          # 뒷벽
const NECK: float = -214.0          # 앞으로 나온 목의 앞면
const END: float = 3818.0           # 나가는 문이 달린 끝 벽의 왼쪽 면
const GATE: Vector3 = Vector3(3190.0, 368.0, 200.0)      # 둥근 게이트의 가운데와 앞테의 안쪽 반지름
# 천장 [왼쪽, 오른쪽, 아랫면]. 안으로 갈수록 낮아지다가 검사 줄에서 트이고, 목에서 가장 낮아졌다가 게이트 앞에서 다시 트인다
const LIDS: Array = [[-400.0, 480.0, 104.0], [480.0, 960.0, 124.0], [960.0, 1400.0, 148.0], [1400.0, 2600.0, 96.0], [2600.0, 2900.0, 172.0], [2900.0, 4280.0, 88.0]]

# 빛 묶음(비트)
enum G { HALL = 1, LAMP = 4, DOOR = 8, LOW = 16, FILL = 32 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var s: RefCounted = null            # 검문소의 부품(Seal.gd)
var map: Dictionary = MapData.room("route_control_corridor", 2)
var gy: float = MapData.ground_y(map)
var foot: float = gy - WatchParts.SOLE
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.LAMP | G.LOW,
		"fog": 0.00015, "fog_g": 0.35, "amb": Vector4(0.0026, 0.0030, 0.0043, 0.024),
		"fog_tint": Vector4(0.92, 1.0, 1.22, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.2, "spp": 80, "together": 0.0050},
		"mid": {"scale": 1.2, "spp": 80, "together": 0.0035},
		"near": {"scale": 1.5, "spp": 90},
		"low": {"scale": 1.0, "spp": 80},
	}

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + THICK, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = WatchParts.new(kit)
	s = SealParts.new(kit)
	_in("near")
	ground = p.ground(map, WALL - 4.0, EDGE, {"drain": false, "thick": THICK, "top": {"mat": Kit.M.STEEL, "tint": Color(0.215, 0.228, 0.274), "b": Vector4(-0.9, 0.0, 0.0, 0.0), "seed": 29, "takes": true}, "face": {"tint": WatchParts.NAVY}})
	c.tiles(ground, map, WALL, EDGE, [118.0, 402.0, 812.0, 1090.0, 1398.0, 1650.0, 1936.0, 2214.0, 2598.0, 2902.0, 3446.0, 3720.0], [-168.0])
	_wall()
	_gate()
	_desks()
	_check()
	_roof()
	_decks()
	_in("near")
	placed = c.close_end(map, "control_corridor_2", ground, G.DOOR, WALL, 88.0, WatchParts.SLATE)
	_lights()
	c.gearway(map, G.LOW, G.FILL, {"thick": THICK, "motor": [2530.0, 2760.0], "shaft": 3680.0, "rests": [2890.0, 3210.0, 3490.0], "gears": [[3596.0, 44.0, 22], [3666.0, 26.0, 13]],
		"piers": [-60.0, 330.0, 905.0, 1235.0, 1590.0, 2010.0, 2390.0, 3050.0, 3770.0], "lamps": [[180.0, 60.0], [760.0, 80.0], [1420.0, 80.0], [2010.0, 80.0], [2620.0, 80.0], [3360.0, 110.0], [3640.0, 130.0]]})
	_feed()

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _hide(tint: float = 1.0, seed_: int = 21) -> Dictionary:
	return {"tint": WatchParts.NAVY * tint, "r": 0.6, "seed": seed_, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true}

# 그 x 의 천장 높이
func _lid(x: float) -> float:
	for e in LIDS:
		if x < float(e[1]):
			return float(e[2])
	return 88.0

# ── 벽 ────────────────────────────────────────────────────

func _wall() -> void:
	_in("mid")
	c.sheath(34.0, 2620.0, WALL - 6.0, [
		[96.0, 300.0, [232.0, 560.0, 786.0, 1074.0, 1330.0, 1486.0, 1846.0, 2130.0, 2404.0]],
		[300.0, 456.0, [330.0, 640.0, 930.0, 1240.0, 1580.0, 1960.0, 2230.0, 2492.0]],
		[456.0, foot, [180.0, 520.0, 850.0, 1150.0, 1440.0, 1880.0, 2190.0, 2430.0]]], WatchParts.SLATE, 6.0)
	k.letters("name", Vector3(1196.0, 236.0, WALL), 40.0, Kit.F.WALL, Color(0.520, 0.560, 0.660), 0.86)
	k.letters("check", Vector3(1196.0, 284.0, WALL), 27.0, Kit.F.WALL, Color(0.450, 0.484, 0.572), 0.84)
	# 앞으로 나온 목
	k.solid(Vector3(2600.0, 172.0 + WatchParts.SOLE, WALL - 2.0), Vector3(2900.0, foot, NECK - 8.0), Kit.M.PLAIN, {"tint": WatchParts.SLATE * 0.9, "r": 0.8, "seed": 25, "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": true}, {"sides": "lr"})
	c.sheath(2606.0, 2894.0, NECK - 8.0, [[180.0, 330.0, [2740.0]], [330.0, 500.0, [2692.0, 2820.0]], [500.0, foot, [2760.0]]], WatchParts.SLATE, 6.0)
	# 게이트 오른쪽의 벽
	c.sheath(3500.0, END + 40.0, WALL - 6.0, [[90.0, 330.0, [3670.0]], [330.0, foot, [3600.0, 3760.0]]], WatchParts.SLATE, 6.0)
	_in("near")
	k.solid(Vector3(-400.0, 104.0 + WatchParts.SOLE, WALL - 40.0), Vector3(40.0, foot, -60.0), Kit.M.PLAIN, _hide(1.8), {"sides": "r"})

# ── 게이트와 빼낸 문짝 ────────────────────────────────────

func _gate() -> void:
	_in("far")
	c.iris(GATE.x, GATE.y, WALL, GATE.z, [2896.0, 3502.0, 88.0 + WatchParts.SOLE, foot], {"core": 0.0, "glow": 0.0, "line": 0.0, "rams": [-154.0, -128.0, -52.0, -26.0]})
	c.grille(GATE.x, GATE.y, WALL + 8.0, GATE.z)
	_in("mid")
	for i in 3:      # 문턱으로 오르는 계단
		k.solid(Vector3(3086.0, 568.0 + 10.6 * float(i), WALL + 20.0), Vector3(3294.0, foot, -276.0 + 26.0 * float(i)), Kit.M.PLAIN, {"tint": WatchParts.SLATE * 1.1, "r": 1.0, "takes": false}, {"sides": "tlr"})
	c.plug(3604.0, foot - 7.0 - 211.0, -286.0, 211.0, WatchParts.SLATE * 0.7)      # 이 문짝도 문으로 보이지 않게 어둡게 칠했다
	k.card(-240.0)      # 문짝이 굴러온 레일
	k.block(Vector3(3310.0, foot - 5.0, -250.0), Vector3(END, foot, -240.0), Kit.M.PLAIN, {"tint": WatchParts.SLATE * 1.3, "r": 0.8, "takes": false})
	k.uncard()

# ── 대조 책상 ─────────────────────────────────────────────

func _desks() -> void:
	_in("mid")
	c.console(452.0, 676.0, foot, -186.0, {"group": G.LAMP, "legs": [[458.0, 36.0], [636.0, 34.0]], "sets": [[528.0, 24.0, 0.45, 6], [596.0, 21.0, 0.0, 0]], "keys": [[620.0, 5]]})
	c.console(1108.0, 1322.0, foot, -186.0, {"group": G.LAMP, "legs": [[1114.0, 34.0], [1282.0, 34.0]], "sets": [[1182.0, 22.0, 0.0, 0], [1246.0, 25.0, 0.5, 1]], "keys": [[1124.0, 5]]})
	c.seat(556.0, foot, -140.0, -22.0)
	c.seat(1222.0, foot, -132.0, 150.0)

# ── 검사 줄 ───────────────────────────────────────────────

func _check() -> void:
	_in("mid")
	_tunnel(1660.0, 1884.0)
	_tanks()
	_arm(2338.0)
	s.queue_rail([2218.0, 2262.0, 2322.0, 2410.0], foot, -156.0)
	# 접어서 벽에 기대 둔 가림막. 세 폭이 엇갈려 접혀 있다
	for i in 3:
		var x: float = 2462.0 + 37.0 * float(i)
		var way: float = 26.0 if i % 2 == 0 else -26.0
		k.put(Kit.S.BOX, Vector3(x, foot - 62.0, -268.0), Vector3(20.0, 56.0, 1.2), Kit.M.PLAIN, {"rot": Vector3(0.0, way, 0.0), "tint": WatchParts.SLATE * 1.35, "r": 0.4, "takes": false})
		for q in [foot - 118.0, foot - 7.0]:
			k.put(Kit.S.BOX, Vector3(x, float(q), -268.0), Vector3(21.0, 1.6, 2.0), Kit.M.PLAIN, {"rot": Vector3(0.0, way, 0.0), "tint": WatchParts.DUSK * 2.0, "r": 0.4, "takes": false})

# 짐을 통째로 지나가게 하던 검사기. 굴림대가 통의 두 입을 드나들고, 입에는 납을 넣은 고무 발이 늘어져 있다. 상자 하나가 들어가다 만 채로 멎어 있다.
func _tunnel(a: float, b: float) -> void:
	const Z0: float = -300.0
	const Z1: float = -186.0
	var belt: float = foot - 34.0
	var top: float = foot - 172.0
	var iron: Dictionary = {"tint": WatchParts.SLATE * 0.95, "r": 5.0, "b": Vector4(0.25, 0.0, 0.0, 0.0), "takes": true, "seed": 57}
	s.rollers(a - 104.0, a, belt, Z0 + 14.0, Z1 - 14.0, {"foot": foot, "legs": [a - 92.0, a - 30.0], "tint": WatchParts.NAVY * 1.8, "pins": true})
	s.rollers(b, b + 92.0, belt, Z0 + 14.0, Z1 - 14.0, {"foot": foot, "legs": [b + 26.0, b + 80.0], "tint": WatchParts.NAVY * 1.8, "pins": true})
	k.mass(Vector3(a, top, Z0), Vector3(b, foot - WatchParts.SOLE, Z1), {"sides": "lrt", "tol": 8.0})
	k.block(Vector3(a, top, Z0), Vector3(b, foot - WatchParts.SOLE, Z1), Kit.M.PLAIN, iron)
	for q in [[a - 0.8, a + 1.0], [b - 1.0, b + 0.8]]:      # 통의 두 입과 고무 발
		k.block(Vector3(float(q[0]), top + 26.0, Z0 + 12.0), Vector3(float(q[1]), belt, Z1 - 12.0), Kit.M.PLAIN, {"tint": WatchParts.DUSK * 0.3, "takes": false})
		for i in 8:
			var t: float = lerpf(Z0 + 14.0, Z1 - 14.0, (float(i) + 0.5) / 8.0)
			k.block(Vector3(float(q[0]) - 1.0, top + 26.0, t - 5.2), Vector3(float(q[1]) + 1.0, belt - 4.0, t + 5.2), Kit.M.PLAIN, {"tint": WatchParts.DUSK * 1.1, "takes": false})
	# 앞면. 두꺼운 테 둘 사이에 점검 문짝 둘과 바람구멍이 있다
	for q in [[a + 4.0, a + 30.0], [b - 30.0, b - 4.0]]:
		k.block(Vector3(float(q[0]), top - 5.0, Z1 - 4.0), Vector3(float(q[1]), foot - WatchParts.SOLE, Z1 + 5.0), Kit.M.PLAIN, {"tint": WatchParts.SLATE * 1.35, "r": 2.0, "takes": false})
	k.block(Vector3(a + 38.0, top + 16.0, Z1 - 1.0), Vector3(a + 118.0, belt - 10.0, Z1 + 1.8), Kit.M.PLAIN, {"tint": WatchParts.SLATE * 1.12, "r": 1.6, "takes": false})
	k.block(Vector3(a + 124.0, top + 16.0, Z1 - 1.0), Vector3(b - 38.0, belt - 10.0, Z1 + 1.8), Kit.M.PLAIN, {"tint": WatchParts.SLATE * 1.05, "r": 1.6, "takes": false})
	for e in [[a + 106.0, 9.0], [a + 130.0, 9.0]]:
		k.block(Vector3(float(e[0]), top + 58.0, Z1 + 1.0), Vector3(float(e[0]) + 3.4, top + 82.0, Z1 + 4.4), Kit.M.PLAIN, {"tint": WatchParts.DUSK * 0.8, "r": 0.8, "takes": false})
	for i in 6:
		k.block(Vector3(a + 44.0, belt - 2.0 + 4.6 * float(i), Z1 - 1.0), Vector3(b - 44.0, belt + 0.4 + 4.6 * float(i), Z1 + 0.8), Kit.M.PLAIN, {"tint": WatchParts.DUSK * 0.35, "takes": false})
	k.close()
	# 들어가다 만 상자와, 나온 쪽에 쌓인 바구니
	c._open(Vector3(a - 58.0, belt - 62.0, Z0 + 24.0), Vector3(a - 1.0, belt - 0.6, Z1 - 24.0), {"sides": "lt"})
	k.block(Vector3(a - 58.0, belt - 62.0, Z0 + 24.0), Vector3(a - 1.0, belt - 0.6, Z1 - 24.0), Kit.M.PLAIN, {"tint": WatchParts.SLATE * 0.62, "r": 2.0, "takes": false})
	for q in [belt - 46.0, belt - 18.0]:
		k.block(Vector3(a - 58.6, float(q), Z0 + 23.4), Vector3(a - 1.0, float(q) + 3.0, Z1 - 23.4), Kit.M.PLAIN, {"tint": WatchParts.SLATE * 1.2, "r": 0.4, "takes": false})
	c._shut()
	c._open(Vector3(b + 34.0, belt - 27.0, Z0 + 34.0), Vector3(b + 78.0, belt - 0.6, Z1 - 34.0), {"sides": "lrt"})
	for i in 5:
		k.block(Vector3(b + 34.0 + 1.4 * float(i % 2), belt - 5.0 - 5.2 * float(i), Z0 + 34.0), Vector3(b + 76.0 + 1.4 * float(i % 2), belt - 0.8 - 5.2 * float(i), Z1 - 34.0), Kit.M.PLAIN, {"tint": WatchParts.SLATE * [1.5, 1.25, 1.4, 1.2, 1.45][i], "r": 1.0, "takes": false})
	c._shut()
	# 통 위의 판독 화면. 꺼지지 않고 켜져 있다
	c.monitor(Rect2(a + 70.0, top - 64.0, 74.0, 50.0), Z1 - 30.0, 1, 0.8, 7.0, G.LAMP, G.LAMP)
	k.card(Z1 - 40.0)
	k.block(Vector3(a + 102.0, top - 16.0, Z1 - 46.0), Vector3(a + 112.0, top + 1.0, Z1 - 40.0), Kit.M.PLAIN, {"tint": WatchParts.DUSK * 1.4, "takes": false})
	k.uncard()

# 소독 증기를 대던 물탱크 둘과 배관. 바닥에서 솟는 김은 여기에서 온다. 한 줄은 바닥 밑으로 내려가고 한 줄은 벽을 타고 판독 팔 쪽으로 간다.
func _tanks() -> void:
	var skin: Color = WatchParts.SLATE * 0.95
	c.receiver(2040.0, 336.0, foot, -256.0, 46.0, {"tint": skin, "to": 214.0})
	c.receiver(2150.0, 372.0, foot, -256.0, 40.0, {"tint": skin * 0.9, "to": 214.0})
	var pipe: Dictionary = {"tint": WatchParts.SLATE * 1.15, "mat": Kit.M.PLAIN, "bend": 22.0, "ring": 0.0}
	k.card(-256.0)
	c.run([Vector3(2040.0, 300.0, -256.0), Vector3(2040.0, 196.0, -256.0), Vector3(2262.0, 196.0, -256.0), Vector3(2262.0, foot - 1.0, -256.0)], 8.0, pipe)
	c.collar(Vector3(2262.0, foot - 5.0, -256.0), 9.0, Vector3.UP, WatchParts.SLATE * 1.2, 6)
	c.collar(Vector3(2150.0, 203.0, -256.0), 9.0, Vector3.UP, WatchParts.SLATE * 1.2, 6)
	k.uncard()
	k.card(-240.0)      # 잠그는 바퀴
	k.put(Kit.S.TUBE, Vector3(2262.0, 430.0, -240.0), Vector3(17.0, 2.0, 17.0), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": WatchParts.SLATE * 1.8, "a": Vector4(3.6, 0.0, 0.0, 0.0), "r": 1.0, "takes": false})
	for i in 3:
		var t: float = TAU * (float(i) + 0.2) / 3.0
		k.bar(Kit.S.BOX, Vector3(2262.0, 430.0, -240.0), Vector3(2262.0 + cos(t) * 15.0, 430.0 + sin(t) * 15.0, -240.0), 1.6, 1.4, Kit.M.PLAIN, {"tint": WatchParts.SLATE * 1.7, "takes": false})
	k.uncard()

# 천장에서 내려온 판독 팔. 굵은 어깨에서 두 마디가 꺾여 내려오고, 끝의 둥근 고리로 사람의 얼굴을 훑었다. 지금은 고개를 떨군 채 멎어 있다.
func _arm(x: float) -> void:
	const Z: float = -196.0
	var dark: Dictionary = {"tint": WatchParts.SLATE * 1.05, "r": 2.4, "takes": false, "b": Vector4(0.15, 0.0, 0.0, 0.0)}
	k.solid(Vector3(x - 34.0, 96.0 + WatchParts.SOLE, Z - 30.0), Vector3(x + 34.0, 112.0, Z + 22.0), Kit.M.PLAIN, dark.merged({"tint": WatchParts.NAVY * 1.8}, true), {"sides": "blr"})
	k.card(Z)
	k.bar(Kit.S.CYL, Vector3(x, 110.0, Z), Vector3(x, 176.0, Z), 17.0, 17.0, Kit.M.PLAIN, dark)
	c.disc(Vector3(x, 186.0, Z), 25.0, 15.0, Kit.M.PLAIN, dark.merged({"tint": WatchParts.SLATE * 1.3}, true))
	k.bar(Kit.S.BOX, Vector3(x, 186.0, Z - 4.0), Vector3(x + 76.0, 256.0, Z - 4.0), 13.0, 10.0, Kit.M.PLAIN, dark)
	c.disc(Vector3(x + 76.0, 256.0, Z), 20.0, 14.0, Kit.M.PLAIN, dark.merged({"tint": WatchParts.SLATE * 1.3}, true))
	k.bar(Kit.S.BOX, Vector3(x + 76.0, 256.0, Z + 3.0), Vector3(x + 22.0, 334.0, Z + 3.0), 9.0, 8.0, Kit.M.PLAIN, dark)
	c.disc(Vector3(x + 22.0, 334.0, Z + 3.0), 13.0, 11.0, Kit.M.PLAIN, dark.merged({"tint": WatchParts.SLATE * 1.3}, true))
	for e in [[x, 186.0, 9.0], [x + 76.0, 256.0, 7.0], [x + 22.0, 334.0, 5.0]]:
		c.disc(Vector3(float(e[0]), float(e[1]), Z + 16.0), float(e[2]), 1.6, Kit.M.PLAIN, {"tint": WatchParts.DUSK * 0.9, "r": 0.4, "takes": false})
	k.uncard()
	p.sag(Vector3(x + 14.0, 180.0, Z + 15.0), Vector3(x + 70.0, 262.0, Z + 15.0), 34.0, 2.2, WatchParts.DUSK)
	c.hoop(x + 14.0, 376.0, Z + 6.0, 33.0, 24.0, 6.0, WatchParts.SLATE * 1.5, {"r": 1.4})
	c.hoop(x + 14.0, 376.0, Z + 11.0, 24.0, 21.0, 2.0, WatchParts.DUSK * 0.6)

# 바닥 밑으로 지나가는 증기관. 물탱크 밑에서 내려와 두 구멍으로 올라간다.
func _feed() -> void:
	_in("low")
	var y: float = gy + THICK + 40.0
	var pipe: Dictionary = {"tint": WatchParts.SLATE * 1.1, "mat": Kit.M.PLAIN, "bend": 18.0, "ring": 0.0}
	for e in [[2040.0, 2120.0, 7.0, 0.0], [2150.0, 2300.0, 6.0, 18.0]]:
		var z: float = -96.0 - float(e[3])
		k.card(z)
		c.run([Vector3(float(e[0]), gy + THICK - 6.0, z), Vector3(float(e[0]), y + float(e[3]), z), Vector3(float(e[1]), y + float(e[3]), z), Vector3(float(e[1]), gy + THICK - 6.0, z)], float(e[2]), pipe)
		k.uncard()

# ── 천장과 발판 ───────────────────────────────────────────

func _roof() -> void:
	_in("near")
	for i in LIDS.size():
		var e: Array = LIDS[i]
		k.solid(Vector3(float(e[0]), 80.0, WALL - 44.0), Vector3(float(e[1]), float(e[2]), EDGE), Kit.M.PLAIN, _hide(1.3 + 0.1 * float(i % 2), 31 + i), {"sides": "b" + ("l" if i > 0 and float(LIDS[i - 1][2]) < float(e[2]) else "") + ("r" if i < LIDS.size() - 1 and float(LIDS[i + 1][2]) < float(e[2]) else "")})
	c._core(Vector3(-400.0, UP, WALL - 44.0), Vector3(wide + 260.0, 84.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": WatchParts.NAVY * 1.6, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 51})
	for e in [[3830.0, 3990.0, 96.0, 300.0], [3994.0, 4180.0, 96.0, 392.0], [3934.0, 3990.0, 304.0, foot]]:      # 나가는 문이 달린 끝 벽의 판
		c.armor(Vector3(float(e[0]), float(e[2]), -17.0), Vector3(float(e[1]), float(e[3]), -8.0), {"tint": WatchParts.SLATE * 0.8, "sides": "", "cut": 3.0})

func _decks() -> void:
	_in("near")
	for e in c.decks(map):
		var at: Vector3 = e
		c.drive_deck(at.x, at.y, at.z, [_lid(at.x + 24.0), _lid(at.y - 24.0)])

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	p.tube(Vector3(286.0, 111.0, -230.0), 56.0, 66.0, G.LAMP, WatchParts.ICE)
	p.tube(Vector3(1052.0, 155.0, -230.0), 44.0, 56.0, G.LAMP, WatchParts.ICE)
	p.tube(Vector3(1712.0, 103.0, -230.0), 56.0, 78.0, G.LAMP, WatchParts.ICE)
	p.tube(Vector3(2108.0, 103.0, -200.0), 48.0, 70.0, G.LAMP, WatchParts.ICE)
	p.tube(Vector3(2470.0, 103.0, -230.0), 44.0, 52.0, G.LAMP, WatchParts.ICE)
	p.tube(Vector3(2748.0, 179.0, -130.0), 48.0, 46.0, G.LAMP, WatchParts.ICE)
	# 게이트 앞의 천장등 셋. 하나는 창살을 비스듬히 비추고, 둘은 싸움이 벌어지는 바닥만 비춘다. 나가는 문 쪽으로 갈수록 세다
	for e in [[3022.0, 130.0, Vector3(0.30, 1.0, -0.66), 50.0], [3376.0, 700.0, Vector3(0.0, 1.0, 0.0), 43.0], [3674.0, 860.0, Vector3(0.0, 1.0, 0.0), 43.0]]:
		p.plate(Vector3(float(e[0]) - 46.0, 87.0, -84.0), Vector3(float(e[0]) + 46.0, 93.0, -58.0), WatchParts.DUSK * 2.0, 0.3)
		c.lens(Vector3(float(e[0]), 94.0, -71.0), Vector3(42.0, 0.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(0.0, 1.0, 0.0), 1.0, {"group": G.HALL, "col": WatchParts.ICE})
		k.rect_light(Vector3(float(e[0]), 96.0, -71.0), Vector3(40.0, 0.0, 0.0), Vector3(0.0, 0.0, 9.0), e[2], WatchParts.ICE, float(e[1]), 14.0, float(e[3]), G.HALL)
	c.fill(-200.0, wide + 300.0, 170.0, 0.58, {"group": G.FILL, "col": Color(0.88, 1.0, 1.36)})
