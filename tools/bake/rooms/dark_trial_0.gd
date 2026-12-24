extends RefCounted

# 어두운 방 시험판(docs/design/dark_trial.md). 전기가 끊긴 관제층을 옆에서 자른 모습이다. 아래층과 위층 회랑이 한 화면에 들어온다.
#   왼쪽    반쯤 열린 채 멈춘 승강기로 들어온다. 계단을 오르면 사무실 문이 늘어선 회랑이 있고, 그 밑은 사물함과 배전함이 붙은 낮은 복도다
#   가운데  두 층이 뚫린 관제실. 뒷벽을 통째로 차지한 상황판이 꺼져 있고, 등 하나가 그 앞의 빈 의자를 비춘다
#   오른쪽  기계실. 회랑은 굵은 벽기둥에서 끝나고, 그 뒤로 천장까지 닿는 압력 용기와 송풍기가 서 있다
#
# 게임이 방을 어둡게 그리고 등 밑과 손전등이 닿은 자리만 구운 색으로 드러낸다(assets/shaders/baked.gdshader 의 relit). 그래서 불을 다 켠 방처럼 밝고 고르게 굽는다.
# 등 셋의 빛과 그 그림자만 제자리에 넣는다. 게임과 맞물리는 자리는 배치 자료(MapsTrial)에서 읽는다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Unlit: GDScript = preload("res://tools/bake/parts/Unlit.gd")
const Comms: GDScript = preload("res://tools/bake/parts/Comms.gd")
const Ward: GDScript = preload("res://tools/bake/parts/Ward.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const THICK: float = 44.0           # 바닥판의 두께
const UP: float = -92.0             # 벽이 끝나는 높이. 가장 높이 뛰어도 그 위는 보이지 않는다
const HIGH: float = 440.0           # 위층의 윗면
const SLAB: float = 464.0           # 위층 바닥판의 밑면
const PACE: float = 520.0           # 계단참의 윗면
const OFFICE: float = -300.0        # 회랑 뒤 사무실의 벽
const BLOCK: float = -170.0         # 회랑 밑 복도의 벽
const HALL: float = -420.0          # 관제실의 뒷벽
const PLANT: float = -400.0         # 기계실의 뒷벽
const BOARD: Rect2 = Rect2(1500.0, 40.0, 840.0, 480.0)
const FACE: float = -392.0          # 상황판의 앞면

# 빛 묶음(비트)
enum G { LAMP = 1, SKY = 2, FILL = 4, DOOR = 8, LOW = 16 }

var k: RefCounted = null
var p: RefCounted = null
var h: RefCounted = null
var map: Dictionary = MapData.room("route_dark_trial", 0)
var gy: float = MapData.ground_y(map)
var foot: float = gy - Unlit.SOLE
var high: float = HIGH - Unlit.SOLE
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": [457.0, wide - 457.0, 217.0, 503.0, 1.4], "lights": 0xFFFF, "fog_lights": G.SKY,
		"fog": 0.00004, "fog_g": 0.2, "amb": Vector4(0.060, 0.062, 0.066, 0.10),
		"fog_tint": Vector4(1.0, 1.0, 1.0, 0.0), "fog_room": Vector4(200.0, 900.0, 0.3, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.3, "spp": 80, "together": 0.0045},
		"mid": {"scale": 1.5, "spp": 80, "together": 0.0035},
		"near": {"scale": 1.9, "spp": 80},
		"low": {"scale": 1.0, "spp": 60},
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
	h = Unlit.new(kit)
	_in("near")
	ground = p.ground(map, HALL - 4.0, EDGE, {"drain": false, "thick": THICK, "top": {"tint": Unlit.CAST * 0.98, "b": Vector4(224.0, 0.34, 0.0, 0.0), "wear": 0.6, "seed": 27, "takes": true}, "face": {"tint": Unlit.CAST * 0.46}})
	_walls()
	_decks()
	_lobby()
	_corridor()
	_offices()
	_hall()
	_plant()
	_in("near")
	var kinds: Array[int] = [0, 1, 2, 3]
	for i in (map["hurdles"] as Array).size():
		var e: Dictionary = map["hurdles"][i]
		h.crate(float(e["x"]), gy, float(e["w"]), float(e["h"]), kinds[i % 4])
	var rest: Dictionary = map.duplicate()
	rest.erase("hurdles")      # 상자는 위에서 지었다. 게임이 다시 그리지 않게 장치의 이름만 올린다
	placed = h.finish(rest, "dark_trial_0", ground, G.DOOR, PLANT, UP, h.cast_(0.92, 77))
	placed.append("hurdle")
	_lights()
	h.crawlway(map, THICK, [-210.0, 236.0, 598.0, 1016.0, 1366.0, 1742.0, 2120.0, 2416.0, 2858.0, 3214.0, 3590.0, 3960.0], G.LOW)

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

# ── 벽과 벽기둥 ───────────────────────────────────────────

func _walls() -> void:
	_in("mid")
	h.wall_with(20.0, 1344.0, UP, foot, OFFICE, Kit.M.CONCRETE, h.cast_(1.0, 41), [Rect2(82.0, 516.0, 80.0, 90.0)], 30.0)
	k.solid(Vector3(-460.0, UP, OFFICE - 34.0), Vector3(36.0, foot, -52.0), Kit.M.CONCRETE, h.cast_(0.86, 15), {"sides": "r"})      # 층의 왼쪽 끝을 막은 벽
	_in("far")
	h.wall_with(1380.0, 2392.0, UP, foot, HALL, Kit.M.CONCRETE, h.cast_(0.84, 53, Vector2(236.0, 150.0)), [], 26.0)
	h.wall_with(2440.0, 3560.0, UP, foot, PLANT, Kit.M.CONCRETE, h.cast_(0.84, 67, Vector2(208.0, 132.0)), [], 26.0)
	# 방과 방을 가르는 벽기둥 셋. 위층 바닥판의 오른쪽 끝이 저마다 여기에 물린다
	_in("mid")
	for e in [[1330.0, 1398.0, HALL - 6.0, -150.0], [2370.0, 2456.0, HALL - 6.0, -150.0], [2900.0, 2950.0, PLANT - 6.0, -60.0]]:
		k.solid(Vector3(float(e[0]), UP, float(e[2])), Vector3(float(e[1]), foot, float(e[3])), Kit.M.CONCRETE, h.cast_(1.06, int(e[0]) % 89, Vector2(1000.0, 118.0)), {"sides": "lr"})

# ── 위층 바닥판과 계단 ───────────────────────────────────────

func _decks() -> void:
	_in("near")
	h.gallery(640.0, 1330.0, HIGH, OFFICE + 0.6, [[640.0, 712.0, -141.0, -77.0]], [668.0, 792.0, 1012.0, 1146.0, 1302.0], 61)
	h.gallery(1540.0, 1860.0, HIGH, -220.0, [[1540.0, 1632.0, -141.0, -77.0]], [1570.0, 1716.0, 1832.0], 64)
	h.gallery(2010.0, 2370.0, HIGH, -220.0, [], [2038.0, 2164.0, 2342.0], 67)
	h.gallery(2680.0, 2900.0, HIGH, -220.0, [[2680.0, 2772.0, -141.0, -77.0]], [2708.0, 2866.0], 70)
	# 곧게 오르는 계단. 바닥에서 참까지 한 줄, 참의 뒷줄에서 위층까지 한 줄이다
	for e in [[520.0, 600.0], [1420.0, 1520.0], [2570.0, 2660.0]]:
		var a: float = float(e[0])
		var b: float = float(e[1])
		h.half_pace(a, b, PACE, gy, -142.0)
		h.flight(a - 112.0, gy, a, PACE, -72.0, -16.0)
		h.flight(b, PACE, b + 112.0, HIGH, -140.0, -78.0)
		h.rail(a, b, PACE, -141.0)
		var well: float = [640.0, 1540.0, 2680.0][[520.0, 1420.0, 2570.0].find(a)]
		h.rail(well, b + 112.0, HIGH, -74.0)
	# 뒤쪽 난간. 관제실과 기계실로 트인 데에만 있다
	h.rail(1540.0, 1860.0, HIGH, -217.0)
	h.rail(2010.0, 2368.0, HIGH, -217.0)
	h.rail(2680.0, 2898.0, HIGH, -217.0)
	# 바닥판을 받치는 기둥
	for e in [[776.0, -72.0, 12.0], [1098.0, -72.0, 12.0], [1662.0, -152.0, 11.0], [1838.0, -152.0, 11.0], [2032.0, -152.0, 11.0], [2246.0, -152.0, 11.0], [2806.0, -152.0, 11.0]]:
		h.prop(float(e[0]), SLAB, gy, float(e[1]), float(e[2]), int(e[0]) % 61)

# ── ① 들어온 자리 ─────────────────────────────────────────

func _lobby() -> void:
	_in("mid")
	var lift: RefCounted = Comms.new(k)
	lift.lift(122.0, [56.0, 190.0], UP, foot, -262.0, OFFICE, {"half": 40.0, "stop": 24.0, "gap": 20.0, "skin": h.cast_(0.94, 33), "power": 16.0, "group": G.FILL})
	h.duct([Vector3(190.0, 268.0, -262.0), Vector3(1330.0, 268.0, -262.0)], 25.0, {"tint": Unlit.COAT * 1.5, "wall": true, "wall0": true, "hang": [286.0, 512.0, 744.0, 1016.0, 1240.0], "top": UP})
	# 벽에 붙은 긴 의자와 소화전함, 계단 뒤의 배전함
	_bench(246.0, 344.0, foot, OFFICE + 26.0)
	_hydrant(222.0, 548.0, OFFICE)
	_boards([[430.0, 470.0, 506.0, 566.0], [478.0, 506.0, 520.0, 560.0], [516.0, 578.0, 498.0, 572.0]], OFFICE, 268.0 + 25.0)
	var ward: RefCounted = Ward.new(k)
	ward.clock(Vector3(296.0, 488.0, OFFICE + 1.0), 13.0, 4.0, 41.0)

# 벽에 붙은 배전함들과 거기서 덕트 쪽으로 올라가는 전선관. 함마다 [왼쪽, 오른쪽, 위, 아래] 다
func _boards(all: Array, z: float, top: float) -> void:
	for e in all:
		var a: float = float(e[0])
		var b: float = float(e[1])
		var y0: float = float(e[2])
		var y1: float = float(e[3])
		h._open(Vector3(a, y0, z - 2.0), Vector3(b, y1, z + 14.0), {"sides": "lrt", "tol": 5.0})
		k.block(Vector3(a, y0, z - 2.0), Vector3(b, y1, z + 12.0), Kit.M.PAINT, {"tint": Unlit.COAT * 1.5, "wear": 0.3, "r": 0.8, "b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": true})
		k.block(Vector3(a + 2.4, y0 + 2.4, z + 10.0), Vector3(b - 2.4, y1 - 2.4, z + 13.4), Kit.M.PAINT, {"tint": Unlit.COAT * 1.85, "wear": 0.26, "r": 0.6, "b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": true})
		k.block(Vector3(b - 7.0, (y0 + y1) * 0.5 - 5.0, z + 12.0), Vector3(b - 5.0, (y0 + y1) * 0.5 + 5.0, z + 14.0), Kit.M.PLAIN, h.plain(Unlit.FRAME * 0.5))
		h._shut()
		k.card(z + 4.0)
		for q in [0.3, 0.62]:
			var x: float = lerpf(a, b, float(q))
			p.conduit(Vector3(x, top, z + 4.0), Vector3(x, y0, z + 4.0), 1.7, Unlit.ALUM * 0.8)
		k.uncard()

# 벽에 붙은 긴 의자. 등받이와 앉는 판, 쇠다리다
func _bench(x0: float, x1: float, y: float, z: float) -> void:
	k.solid(Vector3(x0, y - 15.0, z - 14.0), Vector3(x1, y - 12.0, z), Kit.M.WOOD, {"tint": Color(0.150, 0.128, 0.100), "r": 0.6, "seed": 8}, {"sides": "t"})
	k.card(z - 14.0)
	k.block(Vector3(x0, y - 30.0, z - 16.0), Vector3(x1, y - 20.0, z - 14.0), Kit.M.WOOD, {"tint": Color(0.150, 0.128, 0.100), "r": 0.6, "seed": 9})
	k.uncard()
	k.card(z - 2.0)
	for q in [x0 + 9.0, lerpf(x0, x1, 0.55), x1 - 9.0]:
		h.rod(Vector3(float(q), y - 12.0, z - 2.0), Vector3(float(q), y, z - 2.0), 1.3, Unlit.FRAME * 1.3, Kit.M.PLAIN, {"takes": false})
	k.uncard()

# 벽에 박힌 소화전함. 유리문 뒤로 감아 둔 호스가 보인다
func _hydrant(x: float, y: float, z: float) -> void:
	k.card(z + 1.4)
	k.block(Vector3(x - 17.0, y - 22.0, z - 1.0), Vector3(x + 17.0, y + 22.0, z + 1.4), Kit.M.PLAIN, h.plain(Unlit.ALUM * 0.5))
	k.block(Vector3(x - 14.0, y - 19.0, z - 0.6), Vector3(x + 14.0, y + 19.0, z + 1.8), Kit.M.PLAIN, h.plain(Unlit.FRAME * 0.7))
	for r in [11.0, 8.4, 5.8]:
		k.put(Kit.S.TUBE, Vector3(x, y - 4.0, z + 2.6), Vector3(float(r), 1.0, float(r)), Kit.M.PLAIN, h.plain(Unlit.NOSE * 0.7, {"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(1.8, 0.0, 0.0, 0.0)}))
	k.uncard()

# ── ① 회랑 밑의 낮은 복도 ───────────────────────────────────

func _corridor() -> void:
	_in("mid")
	k.solid(Vector3(655.0, SLAB - 1.0, OFFICE + 1.0), Vector3(1331.0, foot, BLOCK), Kit.M.PLAIN, {"tint": Unlit.LIME * 0.78, "r": 0.6, "b": Vector4(0.3, 0.2, 0.0, 0.0), "seed": 23, "takes": true}, {"sides": "l"})
	k.card(BLOCK + 1.0)
	k.block(Vector3(655.0, 556.0, BLOCK - 1.0), Vector3(1331.0, foot, BLOCK + 0.8), Kit.M.PLAIN, {"tint": Unlit.COAT * 1.05, "r": 0.2, "b": Vector4(0.4, 0.3, 0.0, 0.0), "seed": 24, "takes": true})      # 허리 높이까지 칠한 짙은 띠
	k.block(Vector3(655.0, 594.0, BLOCK - 1.0), Vector3(1331.0, foot, BLOCK + 2.0), Kit.M.PLAIN, h.plain(Unlit.FRAME * 0.9))
	k.uncard()
	# 관 두 줄. 왼쪽 끝에서 바닥으로 내려가고 오른쪽은 벽기둥 속으로 들어간다
	h.run([Vector3(742.0, foot, BLOCK + 13.0), Vector3(742.0, 503.0, BLOCK + 13.0), Vector3(1331.0, 503.0, BLOCK + 13.0)], 5.2, {"tint": Unlit.COAT * 1.5, "wear": 0.3, "ring": 128.0})
	h.run([Vector3(758.0, foot, BLOCK + 10.0), Vector3(758.0, 516.0, BLOCK + 10.0), Vector3(1331.0, 516.0, BLOCK + 10.0)], 3.2, {"tint": Unlit.COAT * 0.9, "wear": 0.3, "ring": 174.0})
	_cupboards([806.0, 827.0, 848.0, 869.0, 890.0, 911.0], 534.0, foot, BLOCK + 25.0, 24.0, Unlit.COAT * 1.45, [3])
	_cupboards([923.0, 951.0, 979.0], 526.0, foot, BLOCK + 27.0, 26.0, Unlit.COAT * 1.8, [])
	h.office_door(1050.0, foot, BLOCK, Unlit.COAT * 1.7)
	_boards([[1136.0, 1172.0, 536.0, 578.0], [1180.0, 1226.0, 530.0, 586.0]], BLOCK, 519.0)
	h.files(1246.0, 3, foot, BLOCK + 25.0, Unlit.COAT * 1.5, [[1, 2]])

# 철제 사물함. xs 는 칸의 경계, ajar 는 문이 열린 칸이다
func _cupboards(xs: Array, top: float, y: float, z: float, deep: float, tint: Color, ajar: Array) -> void:
	var a0: float = float(xs[0])
	var b0: float = float(xs[-1])
	h._open(Vector3(a0, top, z - deep), Vector3(b0, y, z), {"sides": "lrt", "tol": 8.0})
	k.block(Vector3(a0, top, z - deep), Vector3(b0, y, z - 2.0), Kit.M.PLAIN, h.plain(tint * 0.55, {"r": 0.8}))
	for i in xs.size() - 1:
		var a: float = float(xs[i]) + 0.9
		var b: float = float(xs[i + 1]) - 0.9
		if ajar.has(i):
			k.block(Vector3(a, top + 2.0, z - 3.0), Vector3(b, y - 5.0, z - 1.6), Kit.M.PLAIN, h.plain(Unlit.FRAME * 0.14))
			k.block(Vector3(a, top + 2.0, z - 2.0), Vector3(a + 5.0, y - 5.0, z + 3.0), Kit.M.PLAIN, h.plain(tint * 1.1))
			k.block(Vector3(a + 5.0, top + 15.0, z - 3.0), Vector3(b, top + 16.6, z - 1.2), Kit.M.PLAIN, h.plain(tint * 0.8))
			continue
		k.block(Vector3(a, top + 2.0, z - 2.4), Vector3(b, y - 5.0, z), Kit.M.PLAIN, h.plain(tint * (1.0 + 0.09 * sin(a * 1.7)), {"r": 0.6, "takes": true}))
		for j in 3:
			k.block(Vector3(a + 4.0, top + 8.0 + 4.0 * float(j), z - 0.4), Vector3(b - 4.0, top + 9.6 + 4.0 * float(j), z + 0.3), Kit.M.PLAIN, h.plain(tint * 0.2))
		k.block(Vector3(b - 4.4, lerpf(top, y, 0.46), z), Vector3(b - 2.8, lerpf(top, y, 0.58), z + 1.8), Kit.M.PLAIN, h.plain(Unlit.ALUM * 0.9))
	h._shut()

# ── ① 위층의 사무실 앞 ─────────────────────────────────────

func _offices() -> void:
	_in("mid")
	var comms: RefCounted = Comms.new(k)
	h.office_door(806.0, high, OFFICE, Unlit.COAT * 1.8)
	h.office_door(1236.0, high, OFFICE, Unlit.COAT * 1.8, true)
	for e in [[866.0, 984.0, 398.0], [996.0, 1090.0, 368.0]]:      # 블라인드를 내린 사무실 창. 뒤는 깜깜하다
		var a: float = float(e[0])
		var b: float = float(e[1])
		k.card(OFFICE + 1.2)
		k.block(Vector3(a - 5.0, 341.0, OFFICE - 1.0), Vector3(b + 5.0, 409.0, OFFICE + 1.2), Kit.M.PLAIN, h.plain(Unlit.FRAME * 1.6))
		k.block(Vector3(a, 346.0, OFFICE - 1.0), Vector3(b, 404.0, OFFICE + 1.6), Kit.M.PLAIN, h.plain(Unlit.FRAME * 0.12, {"r": 0.1}))
		k.uncard()
		comms.blind(a, b, 346.0, float(e[2]), OFFICE + 3.0)
	h.files(1116.0, 4, high, OFFICE + 27.0, Unlit.COAT * 1.45, [[2, 1]])
	_bench(674.0, 760.0, high, OFFICE + 26.0)
	# 덕트 위의 높은 벽. 막아 둔 바람구멍 셋
	for e in [[402.0, 520.0, 120.0, 176.0], [840.0, 990.0, 104.0, 176.0], [1118.0, 1204.0, 120.0, 176.0]]:
		k.card(OFFICE + 1.4)
		k.block(Vector3(float(e[0]) - 5.0, float(e[2]) - 5.0, OFFICE - 1.0), Vector3(float(e[1]) + 5.0, float(e[3]) + 5.0, OFFICE + 1.4), Kit.M.PLAIN, h.plain(Unlit.FRAME * 1.5))
		k.block(Vector3(float(e[0]), float(e[2]), OFFICE - 1.0), Vector3(float(e[1]), float(e[3]), OFFICE + 1.6), Kit.M.PLAIN, h.plain(Unlit.FRAME * 0.16))
		k.put(Kit.S.SLATS, Vector3((float(e[0]) + float(e[1])) * 0.5, (float(e[2]) + float(e[3])) * 0.5, OFFICE + 3.0), Vector3((float(e[1]) - float(e[0])) * 0.5, (float(e[3]) - float(e[2])) * 0.5, 2.4), Kit.M.PLAIN, h.plain(Unlit.COAT * 1.5, {"a": Vector4(8.0, 1.1, 0.9, 0.0)}))
		k.uncard()

# ── ② 관제실 ─────────────────────────────────────────────

func _hall() -> void:
	_in("far")
	h.mimic(BOARD, FACE, [[3.0, 8.0], [4.0, 8.0], [12.0, 2.0], [17.0, 9.0], [18.0, 9.0], [18.0, 10.0]])
	var ink: Color = Unlit.FRAME * 0.9
	var pale: Color = Unlit.COAT * 1.9
	# 계통도는 이 층을 옆에서 자른 모습이다. 맨 위의 굵은 줄에서 갈래가 내려와 방 셋을 먹인다
	h.trace(BOARD, FACE, [Vector2(1.0, 1.0), Vector2(20.0, 1.0)], ink, 4.6)
	h.trace(BOARD, FACE, [Vector2(2.5, 1.0), Vector2(2.5, 4.5), Vector2(6.5, 4.5), Vector2(6.5, 9.5), Vector2(1.5, 9.5)], ink)
	h.trace(BOARD, FACE, [Vector2(6.5, 6.5), Vector2(9.5, 6.5), Vector2(9.5, 10.5)], pale)
	h.trace(BOARD, FACE, [Vector2(10.5, 1.0), Vector2(10.5, 3.5)], ink, 3.6)
	h.trace(BOARD, FACE, [Vector2(10.5, 7.5), Vector2(10.5, 10.5), Vector2(14.5, 10.5)], ink)
	h.trace(BOARD, FACE, [Vector2(12.5, 5.5), Vector2(15.5, 5.5), Vector2(15.5, 1.0)], pale)
	h.trace(BOARD, FACE, [Vector2(18.5, 1.0), Vector2(18.5, 7.5), Vector2(14.5, 7.5), Vector2(14.5, 10.5)], ink)
	for e in [[2.5, 4.5, 0, 25.0], [4.5, 9.5, 0, 25.0], [10.5, 5.5, 2, 72.0], [18.5, 4.5, 0, 25.0], [16.5, 7.5, 0, 25.0], [12.5, 10.5, 0, 25.0]]:
		h.symbol(BOARD, FACE, Vector2(float(e[0]), float(e[1])), int(e[2]), float(e[3]), ink)
	for e in [[4.5, 1.0], [8.5, 1.0], [13.5, 1.0], [2.5, 2.5], [6.5, 7.5], [9.5, 8.5], [15.5, 3.5], [18.5, 2.5], [18.5, 6.5], [10.5, 9.5], [1.5, 9.5]]:
		h.symbol(BOARD, FACE, Vector2(float(e[0]), float(e[1])), 1, 9.0, ink)
	for e in [[8.5, 3.5], [13.5, 3.5], [7.5, 9.5], [12.5, 8.5], [16.5, 9.5], [4.5, 7.0]]:
		h.symbol(BOARD, FACE, Vector2(float(e[0]), float(e[1])), 3, 15.0, ink)
	# 상황판 밑의 긴 조작대. 위로 비스듬한 판에 손잡이가 늘어섰다
	k.solid(Vector3(1530.0, 566.0, FACE - 4.0), Vector3(2310.0, foot, -350.0), Kit.M.PLAIN, h.plain(Unlit.COAT * 1.2, {"takes": true, "seed": 13}), {"sides": "lrt"})
	k.slope(1530.0, 2310.0, [[540.0, FACE + 4.0], [566.0, -350.0]])
	k.put(Kit.S.BOX, Vector3(1920.0, 554.0, -369.0), Vector3(390.0, 1.6, 23.0), Kit.M.PLAIN, h.plain(Unlit.COAT * 1.75, {"rot": Vector3(34.4, 0.0, 0.0), "takes": true, "seed": 14}))
	k.unfold()
	# 등 밑의 자리 하나와 회랑 밑의 자리 넷. 의자는 모두 비었다
	_in("mid")
	_station(1866.0, 2004.0, -176.0, [[1908.0, 20.0], [1960.0, 20.0]])
	h.seat(1938.0, foot, -128.0, -24.0, Unlit.COAT * 1.1)
	_station(1690.0, 1818.0, -206.0, [[1752.0, 22.0]])
	h.seat(1742.0, foot, -166.0, 14.0, Unlit.COAT * 1.1)
	_station(2058.0, 2222.0, -206.0, [[2104.0, 20.0], [2164.0, 24.0]])
	h.seat(2126.0, foot, -168.0, 64.0, Unlit.COAT * 1.1)
	h.seat(2188.0, foot, -158.0, -8.0, Unlit.COAT * 1.1)

func _station(x0: float, x1: float, z: float, sets: Array) -> void:
	var on: Array = []
	for e in sets:
		on.append([float(e[0]), float(e[1]), 0.0, 0])
	h.console(x0, x1, foot, z, {"deep": 54.0, "high": 40.0, "tint": Unlit.COAT * 1.25, "legs": [[x0 + 6.0, 30.0], [x1 - 36.0, 30.0]], "sets": on})

# ── ③ 기계실 ─────────────────────────────────────────────

func _plant() -> void:
	_in("far")
	_boards([[2486.0, 2552.0, 496.0, foot], [2560.0, 2604.0, 512.0, foot], [2612.0, 2668.0, 496.0, foot]], PLANT + 22.0, 396.0)
	p.pipe(Vector3(2456.0, 392.0, PLANT + 26.0), Vector3(2901.0, 392.0, PLANT + 26.0), 9.0, Unlit.COAT * 1.1, 148.0, 0.3)
	# 회랑 밑의 펌프 둘. 뽑아 올린 물은 벽기둥을 지나 압력 용기로 간다
	_in("mid")
	var water: RefCounted = Water.new(k)
	for x in [2716.0, 2838.0]:
		var to: Vector3 = water.pump(x, foot - 8.0, -250.0, {"size": 0.56, "pad": 8.0, "up": 508.0, "tint": Unlit.COAT * 1.2, "suction": false})
		h.run([Vector3(to.x, 512.0, to.z), Vector3(to.x, 494.0, to.z), Vector3(2901.0, 494.0, to.z)], 8.0, {"tint": Unlit.COAT * 1.2, "wear": 0.3, "ring": 80.0})
	# 천장까지 닿는 압력 용기 둘과 위에서 잇는 관
	_in("mid")
	h.vessel(3084.0, -256.0, 66.0, 132.0, 500.0, foot, Unlit.COAT * 1.7, [212.0, 338.0, 442.0])
	h.vessel(3246.0, -312.0, 48.0, 72.0, 520.0, foot, Unlit.COAT * 1.35, [180.0, 392.0])
	h.run([Vector3(2949.0, 494.0, -250.0), Vector3(3030.0, 494.0, -250.0)], 8.0, {"tint": Unlit.COAT * 1.2, "wear": 0.3})
	h.run([Vector3(3084.0, 102.0, -256.0), Vector3(3084.0, UP, -256.0)], 13.0, {"tint": Unlit.COAT * 1.2, "wear": 0.3, "ring": 90.0})
	h.run([Vector3(3246.0, 50.0, -312.0), Vector3(3246.0, UP, -312.0)], 10.0, {"tint": Unlit.COAT * 1.1, "wear": 0.3, "ring": 90.0})
	h.gauge(Vector3(3084.0, 408.0, -188.0), 11.0, -58.0)
	h.scroll(3372.0, 530.0, -196.0, 46.0, 52.0, UP, foot, {"tint": Unlit.COAT * 1.6})

# ── 빛 ────────────────────────────────────────────────────

func _lights() -> void:
	var lamps: Array = map["night"]["lamps"]
	var from: Array = [SLAB, UP, UP]
	var full: Array = [1.9, 2.1, 2.1]
	_in("near")
	for i in lamps.size():
		var e: Dictionary = lamps[i]
		h.hang_lamp(e["pos"], float(from[i]))
		h.shine(e["pos"], gy, float(e["reach"]), float(full[i]), G.LAMP)
	# 고루 도는 빛. 천장 가득한 넓은 면과 앞에서 받쳐 주는 면, 회랑 밑의 낮은 면이다. 토막을 내지 않으면 가운데만 밝아진다
	for i in 14:
		var x: float = -150.0 + 300.0 * float(i)
		k.rect_light(Vector3(x, -170.0, 20.0), Vector3(150.0, 0.0, 0.0), Vector3(0.0, 0.0, 230.0), Vector3(0.0, 0.96, -0.28), Unlit.EVEN, 1.9, 74.0, 89.0, G.SKY)
		k.rect_light(Vector3(x, 250.0, 620.0), Vector3(150.0, 0.0, 0.0), Vector3(0.0, 180.0, 0.0), Vector3(0.0, 0.16, -0.99), Unlit.EVEN, 0.75, 74.0, 89.0, G.FILL)
	for e in [[640.0, 1330.0, -60.0], [1540.0, 1860.0, -110.0], [2010.0, 2370.0, -110.0], [2680.0, 2900.0, -110.0]]:
		var n: int = maxi(1, int(roundf((float(e[1]) - float(e[0])) / 170.0)))
		var half: float = (float(e[1]) - float(e[0])) * 0.5 / float(n)
		for i in n:
			k.rect_light(Vector3(float(e[0]) + half * (2.0 * float(i) + 1.0), SLAB + 3.0, float(e[2])), Vector3(half, 0.0, 0.0), Vector3(0.0, 0.0, 34.0), Vector3(0.0, 0.90, -0.44), Unlit.EVEN, 0.50, 74.0, 89.0, G.FILL)
