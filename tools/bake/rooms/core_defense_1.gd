extends RefCounted

# 냉각수 배관 통로(5막). 코어를 식히고 온 더운물이 이 통로의 열교환기에서 열을 내려놓고, 식은 물이 되돌아간다.
# 굵은 관 두 줄이 천장 밑을 끝에서 끝까지 지난다. 위의 관은 가운데의 열교환기로 내려갔다가 다시 올라오고, 아래의 관은 그 뒤를 지나 오른쪽에서 한 번 꺾인다.
#   왼쪽    앞 방의 두꺼운 문이 열려 있고 복도의 빛이 바닥에 떨어진다. 넓은 차폐창 너머로 앞 방에서 보이던 압력 용기의 홀이 보인다
#   가운데  누운 열교환기 하나. 이 방에서 가장 밝은 등이 그 위에 달려 있다
#   오른쪽  차폐창이 한 번 더 나 있고, 그 옆의 벽에 보관실의 둥글고 두꺼운 철문이 닫혀 있다
# 증기와 전기와 배전함은 게임이 그린다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsHazard._core_defense_pipes)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.
#     python tools/bake/bake.py shoot core_defense_1 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view core_defense_1 <그림.jpg> --cam "640,360;1500,360;2360,360"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Core: GDScript = preload("res://tools/bake/parts/Core.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")
const Exit: GDScript = preload("res://tools/bake/parts/Exit.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const BACK: float = -400.0          # 뒷벽의 앞면
const TOP: float = 30.0             # 천장의 아랫면
const CEIL: float = 0.6             # 벽은 천장에서 이만큼 밑에서 끝낸다
const UP: float = -300.0            # 짓는 가장 높은 곳
const LEFT: float = 40.0            # 들어온 문이 달린 끝 벽의 면
const DOOR := Vector2(-300.0, -92.0)         # 들어온 문의 뒤와 앞
const LINTEL: float = 392.0         # 들어온 문의 위 끝

const AXIS: float = -236.0          # 열교환기의 가운데 줄이 지나는 깊이
const HOT: float = -248.0           # 위의 관이 지나는 깊이. 통의 가운데 줄에 두면 관이 통으로 들어가는 자리에서 서로를 가린다
const COLD: float = -338.0          # 아래의 관이 지나는 깊이
const E: Array = [1092.0, 1650.0, 372.0, 76.0]      # 열교환기의 왼쪽 끝, 오른쪽 끝, 높이, 반지름
const HIGH: float = 104.0           # 위의 관의 높이
const LOW: Vector2 = Vector2(182.0, 286.0)          # 아래의 관이 꺾이기 전과 뒤의 높이
const TURN: float = 1812.0          # 아래의 관이 꺾이는 자리
const R: float = 22.0               # 관의 반지름. 지름이 1.4 m 다
const PANE: Array = [Rect2(452.0, 138.0, 420.0, 214.0), Rect2(2004.0, 122.0, 262.0, 250.0)]      # 차폐창 둘
const VAULT: Vector3 = Vector3(2496.0, 490.0, 74.0) # 둥근 철문의 가운데와 반지름

# 빛 묶음(비트)
enum G { HALL = 1, ENTRY = 2, HERO = 4, REST = 8, VAULT = 16, DOOR = 32, LOW = 64, FILL = 128 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var w: RefCounted = null
var core: RefCounted = null
var ex: RefCounted = null
var map: Dictionary = MapData.room("route_core_defense", 1)
var gy: float = MapData.ground_y(map)
var foot: float = gy - Cool.SOLE
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.HERO | G.ENTRY | G.VAULT | G.LOW,
		"fog": 0.00060, "fog_g": 0.42, "amb": Vector4(0.0032, 0.0035, 0.0046, 0.024),
		"fog_tint": Vector4(0.92, 0.95, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.3, "spp": 80, "lens": 0.6, "focus": -900.0, "far": 6000.0, "together": 0.010, "fog": 0.0007, "fog_lights": G.HALL, "lights": G.HALL},
		"mid": {"scale": 1.0, "spp": 72},
		"near": {"scale": 1.45, "spp": 80},
		"low": {"scale": 1.0, "spp": 72},
		"lit": {"scale": 1.8, "spp": 64},
	}

# 문으로 새어 드는 복도의 빛
func beams() -> Array:
	return [
		{"name": "entry", "from": Vector3(-150.0, 410.0, -250.0), "to": Vector3(390.0, 640.0, -170.0), "wide": 20.0, "fog_lights": G.ENTRY, "fog": 0.0010, "behind": -308.0, "stop": BACK, "soft": [40.0, 30.0, 80.0], "order": [[-70.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Cool.new(kit)
	w = Water.new(kit)
	core = Core.new(kit)
	core.hue = Color(0.93, 0.955, 1.07)
	ex = Exit.new(kit)
	_hall()
	k.zone = "near"
	_floor()
	_walls()
	_pipes()
	_exchanger()
	_decks()
	_vault()
	c.culvert(map, G.LOW, G.FILL, {
		"piers": [-70.0, 430.0, 700.0, 1620.0, 1790.0, 2640.0, 3080.0],
		"lamps": [[210.0, 30.0], [980.0, 46.0], [1420.0, 24.0], [2210.0, 40.0], [2850.0, 26.0]],
		"wet": [[719.0, 1601.0]], "drains": [330.0, 1128.0, 1980.0], "tints": [[1790.0, Cool.COLD_TINT], [wide + 200.0, Cool.COLD_TINT * 0.8]]})
	_stains()
	ex.chill()
	placed = c.finish(map, "core_defense_1", ground, G.DOOR, BACK, TOP, _stone(0.54))
	_lights()

func _stone(tone: float) -> Dictionary:
	return core.skin(core._dye(Core.STONE * tone), Vector4(262.0, 148.0, 0.7, 0.4), 63)

# ── 차폐창 너머 ──────────────────────────────────────────────

# 앞 방의 창으로 보이던 홀이다. 코어가 데운 물을 받는 용기들이 어두운 데에 서 있다
func _hall() -> void:
	k.zone = "far"
	k.block(Vector3(-1900.0, -900.0, -2340.0), Vector3(4700.0, 1100.0, -2300.0), Kit.M.CONCRETE, core.skin(core._dye(Core.STONE * 0.12), Vector4(420.0, 260.0, 0.7, 0.5), 73))
	for e in [[560.0, -960.0, 96.0, 176.0], [70.0, -1290.0, 92.0, 120.0], [1010.0, -1240.0, 88.0, 150.0], [2190.0, -930.0, 92.0, 168.0], [1760.0, -1300.0, 96.0, 110.0], [2620.0, -1240.0, 86.0, 140.0]]:
		core.vessel(float(e[0]), float(e[1]), float(e[2]), float(e[3]), 1000.0)
	# 홀의 등은 왼쪽 위 한 곳에 있다. 통의 한쪽만 밝아서 둥글게 보이고 뒤는 어둡게 남는다
	for e in [[190.0, 0.9], [1850.0, 1.0]]:
		k.rect_light(Vector3(float(e[0]), -330.0, -720.0), Vector3(120.0, 0.0, 0.0), Vector3(0.0, 0.0, 60.0), Vector3(0.42, 0.80, -0.42).normalized(), Core.GLARE, 42.0 * float(e[1]), 50.0, 86.0, G.HALL)

# ── 껍데기 ──────────────────────────────────────────────────

func _floor() -> void:
	ground = p.ground(map, BACK, EDGE, {"drain": false, "top": {"b": Vector4(232.0, 0.24, 0.0, 0.0), "seed": 19}})

func _walls() -> void:
	core.blast_wall(LEFT, 1.0, TOP + CEIL, foot, BACK, DOOR.x, DOOR.y, LINTEL, 97.0, "", 0.0)
	k.zone = "mid"
	var o: Dictionary = _stone(0.56)
	# 뒷벽. 창이 난 자리를 비우고 토막으로 쌓는다
	var a: Rect2 = PANE[0]
	var b: Rect2 = PANE[1]
	const DEEP: float = 64.0
	k.solid(Vector3(LEFT, TOP + CEIL, BACK - DEEP), Vector3(a.position.x, gy, BACK), Kit.M.CONCRETE, o, {"sides": "r"})
	k.solid(Vector3(a.end.x, TOP + CEIL, BACK - DEEP), Vector3(b.position.x, gy, BACK), Kit.M.CONCRETE, o, {"sides": "lr"})
	k.solid(Vector3(b.end.x, TOP + CEIL, BACK - DEEP), Vector3(wide + 260.0, gy, BACK), Kit.M.CONCRETE, o, {"sides": "l"})
	for r: Rect2 in PANE:
		k.solid(Vector3(r.position.x, TOP + CEIL, BACK - DEEP), Vector3(r.end.x, r.position.y, BACK), Kit.M.CONCRETE, o, {"sides": "b"})
		k.solid(Vector3(r.position.x, r.end.y, BACK - DEEP), Vector3(r.end.x, gy, BACK), Kit.M.CONCRETE, o, {"sides": "t"})
	var roof: Dictionary = core.skin(core._dye(Core.STONE * 0.34), Vector4(300.0, 220.0, 0.6, 0.0), 43)
	k.solid(Vector3(-400.0, TOP - 26.0, BACK - DEEP), Vector3(wide + 260.0, TOP, EDGE), Kit.M.CONCRETE, roof, {"sides": "b"})
	c._core(Vector3(-400.0, UP, BACK - DEEP), Vector3(wide + 260.0, TOP - 22.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": core._dye(Core.STONE * 0.11), "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})
	k.zone = "near"
	c.sash(a.position.x, a.end.x, a.position.y, a.end.y, BACK, [604.0, 748.0], [], {"tint": Core.IRON * 1.5, "wide": 11.0, "deep": 16.0})
	c.sash(b.position.x, b.end.x, b.position.y, b.end.y, BACK, [2172.0], [], {"tint": Core.IRON * 1.5, "wide": 11.0, "deep": 16.0})
	# 벽을 따라가는 짙은 띠와 손잡이 난간. 사람이 다니던 높이를 알려 준다
	k.card(BACK + 8.0)
	for e in [[290.0, 1040.0], [1700.0, 2404.0]]:
		c.rod(Vector3(float(e[0]), gy - 34.0, BACK + 7.0), Vector3(float(e[1]), gy - 34.0, BACK + 7.0), 1.6, Core.IRON * 1.6)
		var x: float = float(e[0]) + 26.0
		while x < float(e[1]):
			k.block(Vector3(x - 1.4, gy - 34.0, BACK), Vector3(x + 1.4, gy - 28.0, BACK + 7.0), Kit.M.PAINT, core.iron(1.4))
			x += 118.0
	k.uncard()

# ── 천장 밑의 굵은 관 두 줄 ─────────────────────────────────────

func _pipe(pts: Array, tint: Color, o: Dictionary = {}) -> void:
	w.main_pipe(pts, R, gy, {"tint": tint * 0.78, "saddle": false, "joint": 230.0, "wear": 0.16, "hang": TOP + Cool.SOLE}.merged(o, true))

func _pipes() -> void:
	var hot: Color = Cool.MILD_TINT * 1.05
	var cold: Color = Cool.COLD_TINT * 1.05
	var end: float = Devices.exit_at(map).x - 62.0
	# 위의 관. 교환기의 왼쪽 위로 들어가고 오른쪽 위로 나와 제 높이로 돌아간다
	_pipe([Vector3(LEFT + 0.7, HIGH, HOT), Vector3(1160.0, HIGH, HOT), Vector3(1160.0, float(E[2]) - float(E[3]) + 4.0, HOT)], hot)
	_pipe([Vector3(1566.0, float(E[2]) - float(E[3]) + 4.0, HOT), Vector3(1566.0, HIGH, HOT), Vector3(end - 0.7, HIGH, HOT)], hot * 0.9)
	# 아래의 관. 교환기의 뒤를 지나 오른쪽에서 한 번 꺾이고, 보관실의 문 위를 지나 끝까지 간다
	_pipe([Vector3(LEFT + 0.7, LOW.x, COLD), Vector3(TURN, LOW.x, COLD), Vector3(TURN, LOW.y, COLD), Vector3(end - 0.7, LOW.y, COLD)], cold)
	for e in [[LEFT + 3.0, HIGH, HOT], [end - 3.0, HIGH, HOT], [LEFT + 3.0, LOW.x, COLD], [end - 3.0, LOW.y, COLD]]:      # 끝 벽을 뚫고 나가는 자리의 테
		c.collar(Vector3(float(e[0]), float(e[1]), float(e[2])), R, Vector3.RIGHT, Cool.DARK, 12)
	c.hand_valve(Vector3(1160.0, 206.0, HOT), R, Vector3.UP, {"tint": hot * 0.8, "turn": 11.0})
	c.hand_valve(Vector3(2392.0, LOW.y, COLD), R, Vector3.RIGHT, {"tint": cold * 0.8, "turn": 34.0})
	c.hand_valve(Vector3(338.0, LOW.x, COLD), R, Vector3.RIGHT, {"tint": cold * 0.8, "turn": -20.0})

# ── 열교환기 ────────────────────────────────────────────────

func _exchanger() -> void:
	var t: Color = Cool.COLD_TINT * 1.15
	c.exchanger(E[0], E[1], E[2], AXIS, E[3], {"tint": t, "ends": ["flat", "dome"], "head": [96.0, 8.0], "seams": [1330.0, 1476.0], "straps": [1408.0], "beds": [[1262.0, 18.0, Cool.MACHINE], [1526.0, 18.0, Cool.MACHINE]]})
	for x in [1262.0, 1526.0]:
		c.cradle(float(x), E[2], AXIS, E[3], 486.0, foot, 18.0, Cool.MACHINE)
	var up: float = float(E[3]) * 0.24      # 통의 배에 꽂은 압력계
	var z: float = AXIS + sqrt(float(E[3]) * float(E[3]) - up * up)
	k.card(z + 9.0)
	c.rod(Vector3(1392.0, float(E[2]) - up, z - 3.0), Vector3(1392.0, float(E[2]) - up, z + 8.0), 4.0, Cool.MACHINE * 1.4)
	c.gauge(Vector3(1392.0, float(E[2]) - up, z + 9.0), 13.0, 32.0)
	k.uncard()
	# 왼쪽 덮개 밑에 받쳐 둔 물받이. 관 다발을 뽑을 때 남은 물을 받는다
	k.solid(Vector3(1094.0, gy - 15.0, -282.0), Vector3(1190.0, foot, -190.0), Kit.M.PAINT, core.iron(1.5, {"takes": true}), {"sides": "tr"})

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	var at: Array[Vector3] = c.decks(map)
	c.stand(at[0].x, at[0].y, at[0].z, foot, -84.0, 6.4, {"rail": 33.0})
	c.mast_deck(1836.0, at[1].x, at[1].y, at[1].z, foot, TOP + Cool.SOLE)
	c.hung(at[2].x, at[2].y, at[2].z, TOP + Cool.SOLE, [at[2].x + 18.0, at[2].y - 18.0])

# ── 보관실의 문 ──────────────────────────────────────────────

func _vault() -> void:
	# 문이 난 벽은 둘레보다 두껍다. 문의 테가 거기에 박혀 있다
	k.solid(Vector3(VAULT.x - 116.0, 398.0, BACK), Vector3(VAULT.x + 116.0, foot, BACK + 26.0), Kit.M.CONCRETE, _stone(0.38), {"sides": "lrt"})
	ex.round_door(VAULT, BACK + 26.0, foot)
	k.zone = "mid"
	k.letters("keep", Vector3(VAULT.x + 196.0, 456.0, BACK), 29.0, Kit.F.WALL, core._dye(Core.PALE * 0.9), 0.82)
	k.zone = "near"
	p.cabinet(Vector3(VAULT.x + 146.0, 512.0, BACK), Vector3(VAULT.x + 198.0, foot, BACK + 28.0), Cool.MACHINE * 1.6)

# ── 얼룩 ──────────────────────────────────────────────────

func _stains() -> void:
	const WET: Color = Color(0.050, 0.053, 0.058)
	Devices.new(k).stains(map, BACK, EDGE)
	# 찬 통의 밑과 관의 이음매 밑이 젖어 있다. 물은 분출구 쪽으로 번진다
	for e in [[1240.0, -214.0, 150.0, 44.0], [1470.0, -190.0, 120.0, 30.0], [1142.0, -120.0, 64.0, 20.0], [1812.0, -330.0, 70.0, 26.0], [338.0, -336.0, 52.0, 20.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	for e in [[1262.0, 520.0, 14.0, 66.0], [1526.0, 530.0, 11.0, 58.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), AXIS + float(E[3]) * 0.74 + 16.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, WET, 0.8, Vector4(5.0, 0.4, 0.0, 0.0))
	k.zone = "mid"
	for e in [[1790.0, 400.0, 15.0, 170.0], [1010.0, 330.0, 11.0, 120.0], [1706.0, 300.0, 9.0, 90.0], [2380.0, 420.0, 10.0, 110.0], [2716.0, 380.0, 13.0, 140.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, WET, 0.7, Vector4(6.0, 0.4, 0.0, 0.0))
	for e in [[1300.0, 566.0, 220.0, 36.0], [1800.0, 560.0, 90.0, 44.0]]:
		k.mark(Kit.K.DAMP, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 0.8)
	k.zone = "near"
	# 문을 여닫던 자리와 보관실 앞에 선 발자취
	k.mark(Kit.K.SCUFF, Vector3(VAULT.x, gy, -330.0), Vector2(96.0, 26.0), Kit.F.TOP, Color(0.10, 0.10, 0.11), 0.5)
	k.mark(Kit.K.SCUFF, Vector3(150.0, gy, -200.0), Vector2(110.0, 60.0), Kit.F.TOP, Color(0.10, 0.10, 0.11), 0.5)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	k.zone = "near"
	# 들어온 문 너머의 복도
	k.rect_light(Vector3(LEFT - 190.0, LINTEL + 16.0, -226.0), Vector3(70.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.42, 0.9, 0.10).normalized(), Core.GLARE, 24.0, 50.0, 86.0, G.ENTRY)
	k.rect_light(Vector3(LEFT - 40.0, LINTEL + 10.0, -196.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 60.0), Vector3(0.62, 0.78, 0.0).normalized(), Core.GLARE, 15.0, 44.0, 80.0, G.ENTRY)
	# 열교환기 위의 등이 가장 밝다. 나머지는 저마다 세기와 길이가 다르고, 하나는 꺼져 있다
	var way := Vector3(0.0, 0.88, -0.40)
	for e in [[1364.0, 66.0, 84.0, 210.0, G.HERO], [664.0, 58.0, 52.0, 74.0, G.REST], [986.0, 58.0, 40.0, 0.0, G.REST], [1912.0, 58.0, 46.0, 88.0, G.REST], [2716.0, 58.0, 44.0, 52.0, G.REST]]:
		c.batten(Vector3(float(e[0]), float(e[1]), -168.0), float(e[2]), float(e[3]), way, TOP + Cool.SOLE, {"group": int(e[4]), "col": Core.GLARE, "tint": Core.IRON * 1.6, "shine": 5.0})
	ex.door_lamp(Vector3(VAULT.x, 384.0, BACK + 4.0), 46.0, 34.0, G.VAULT, 92.0)
	c.fill(-200.0, wide + 300.0, 150.0, 0.34, {"group": G.FILL, "col": Color(0.90, 0.94, 1.0)})
