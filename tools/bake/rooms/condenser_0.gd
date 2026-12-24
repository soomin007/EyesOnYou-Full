extends RefCounted

# 응축실의 첫 방(2막). 냉각동에서 온 굵은 관 하나가 여기서 세 갈래로, 여섯으로, 열둘로 갈라져 다음 방의 코일로 간다. 오른쪽으로 갈수록 관은 가늘어지고 벽은 트인다.
#   왼쪽    굵은 본관이 벽에서 나와 수실로 들어간다. 빛이 적고 무겁다
#   가운데  등이 관의 뒤에 달려 있다. 벽이 환하고 관은 검은 윤곽으로 서서, 하나가 셋이 되고 셋이 여섯이 되는 것이 그림자 그림처럼 읽힌다
#   오른쪽  벽이 트여 아래층의 둥근 물탱크가 내려다보인다. 열두 줄의 가는 관이 그 앞을 나란히 지나 다음 방으로 간다
# 바닥 밑도 같은 물탱크실이다. 검은 바닥에 물이 원반으로 고여 있고, 뒤에 달린 등이 물에 흰 줄로 비친다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWater._condenser_manifold)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const BACK: float = -430.0          # 뒷벽의 앞면
const TOP: float = 26.0             # 천장
const CEIL: float = 0.6             # 벽은 천장에서 이만큼 밑에서 끝낸다
const UP: float = -300.0            # 짓는 가장 높은 곳
const END: float = 2418.0           # 나가는 문이 달린 끝 벽의 왼쪽 면
const OPEN: Vector2 = Vector2(1902.0, 72.0)       # 벽이 트인 데의 왼쪽 끝과 위 끝. 오른쪽은 끝 벽까지, 아래는 바닥까지 트였다

const MAIN: Vector3 = Vector3(288.0, -250.0, 70.0)      # 본관의 높이와 깊이와 반지름
const BOX: Array = [Vector3(640.0, 112.0, -346.0), Vector3(806.0, 512.0, -156.0)]      # 수실
const TRUNKS: Array = [[190.0, -276.0, 1290.0, [1596.0, 1652.0]], [312.0, -258.0, 1500.0, [1700.0, 1622.0]], [434.0, -240.0, 1386.0, [1566.0, 1682.0]]]      # 갈래마다 높이와 깊이, 둘로 갈라지는 x, 두 관이 끝나는 x
const THICK: float = 34.0
const LOW: float = 760.0            # 아래층의 바닥
const TANK: Vector4 = Vector4(2196.0, -806.0, 232.0, 596.0)      # 아래층 물탱크의 가운데(x, z)와 반지름과 테의 높이
const POOL: float = 612.0           # 그 탱크의 수면

# 빛 묶음(비트)
enum G { BACKLIT = 1, SIDE = 2, NOTE = 4, DOOR = 8, LOW = 16, FILL = 32, TANK = 64, ENTRY = 128, HALL = 256 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_condenser", 0)
var gy: float = MapData.ground_y(map)
var foot: float = gy - Cool.SOLE      # 바닥에 선 것의 발. 바닥에 박지 않는다
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.LOW | G.BACKLIT | G.HALL,
		"fog": 0.00080, "fog_g": 0.40, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.3, "spp": 96, "together": 0.010, "far": 6000.0, "fog": 0.00022},
		"mid": {"scale": 0.95, "spp": 72},
		"near": {"scale": 1.7, "spp": 100},
		"low": {"scale": 1.0, "spp": 96},
		"wave": {"scale": 1.2, "spp": 128},
		"surf": {"scale": 1.1, "spp": 160},
		"fall": {"scale": 1.2, "spp": 64},
	}

func beams() -> Array:
	return [
		{"name": "tank", "from": Vector3(2230.0, -90.0, -1180.0), "to": Vector3(2230.0, LOW, -1180.0), "wide": 34.0, "floor": LOW, "stop": -1500.0, "fog": 0.0005, "fog_lights": G.TANK, "behind": TANK.y + TANK.z + 10.0, "order": [[TANK.y + TANK.z, 1.0]], "soft": [4.0, 60.0, 90.0]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": [],
		"glim": [[TANK.x, POOL, TANK.y, 900.0, 0.26, 0.31, 0.28, 1.0]]}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Cool.new(kit)
	_hall()
	_in("near")
	_floor()
	_walls()
	_main()
	_branches()
	_lines()
	_decks()
	placed = c.finish(map, "condenser_0", ground, G.DOOR, BACK, TOP, _conc(0.9))
	_stains()
	_lights()
	c.tank_room(map, G.LOW, G.FILL, {
		"tanks": [[352.0, -132.0, 112.0, 13.0], [902.0, -108.0, 72.0, 13.0], [1176.0, -140.0, 104.0, 13.0], [1500.0, -112.0, 72.0, 13.0], [2052.0, -106.0, 72.0, 13.0], [2404.0, -140.0, 112.0, 13.0]],
		"lids": [[1762.0, -134.0, 84.0]], "piers": [118.0, 640.0, 1330.0, 1912.0, 2560.0], "pumps": [[300.0, -196.0, 11.0], [1236.0, -204.0, 11.0], [2352.0, -204.0, 11.0]],
		"drains": [[902.0, -84.0, 13.0], [1500.0, -88.0, 13.0], [2052.0, -82.0, 13.0]], "lamps": [[400.0, 130.0], [640.0, 60.0, -120.0], [1160.0, 80.0], [1330.0, 40.0, -120.0], [1540.0, 90.0], [2040.0, 50.0, -120.0], [2370.0, 130.0]], "dim": 0.6})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 0.95, side: float = 184.0) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(side, 124.0, 0.9, 0.7), "wear": 0.6, "r": 1.2, "seed": 37}

func _flat(tint: Color) -> Dictionary:
	return {"tint": tint, "takes": false}

# ── 트인 데의 너머. 한 층 아래의 물탱크실 ─────────────────────────

const FAR: float = -1560.0
const HIGH: float = -330.0      # 그 방의 천장. 등은 트인 데의 위 끝에 가려 보이지 않는다

func _hall() -> void:
	_in("far")
	var wall: Dictionary = {"tint": Color(0.168, 0.182, 0.174), "b": Vector4(240.0, 160.0, 0.6, 0.6), "wear": 0.5, "seed": 71, "takes": true}
	k.solid(Vector3(1500.0, LOW, FAR), Vector3(3300.0, LOW + 40.0, BACK - 40.0), Kit.M.FLOOR, {"tint": Color(0.120, 0.130, 0.124), "b": Vector4(260.0, 0.6, 0.0, 0.0), "wear": 0.6, "seed": 72}, {"sides": "t"})
	k.block(Vector3(1500.0, HIGH, FAR - 20.0), Vector3(3300.0, LOW, FAR), Kit.M.CONCRETE, wall)
	k.solid(Vector3(1500.0, HIGH - 40.0, FAR), Vector3(3300.0, HIGH, BACK - 40.0), Kit.M.PLAIN, _flat(Color(0.070, 0.076, 0.073)), {"sides": "b"})
	for x in [1500.0, 3300.0]:
		k.block(Vector3(float(x) - 10.0, HIGH, FAR), Vector3(float(x) + 10.0, LOW, BACK - 40.0), Kit.M.PLAIN, _flat(Color(0.100, 0.110, 0.104)))
	c.open_tank(TANK.x, TANK.y, TANK.z, TANK.w, POOL, LOW, {"tint": Color(0.110, 0.128, 0.120)})
	c.open_tank(2760.0, -1200.0, 190.0, 560.0, 576.0, LOW, {"tint": Color(0.110, 0.128, 0.120)})
	for e in [[1880.0, -1300.0, 36.0], [2440.0, -1300.0, 36.0], [3000.0, -1300.0, 36.0]]:
		k.bar(Kit.S.CYL, Vector3(float(e[0]), HIGH, float(e[1])), Vector3(float(e[0]), LOW, float(e[1])), float(e[2]), float(e[2]), Kit.M.CONCRETE, {"tint": Color(0.190, 0.206, 0.197), "b": Vector4(1000.0, 160.0, 0.5, 0.5), "takes": false})
	# 천장의 등은 트인 데의 위 끝에 가린다. 벽이 위에서부터 환해서 가는 관들이 그 앞에 검은 줄로 선다
	c.highbay(Vector3(2230.0, -90.0, -1180.0), 34.0, 760.0, HIGH, {"group": G.TANK, "inner": 50.0, "outer": 82.0})
	c.highbay(Vector3(2800.0, -90.0, -1240.0), 34.0, 340.0, HIGH, {"group": G.HALL, "inner": 50.0, "outer": 82.0})
	# 물에 비치는 등. 사람 키보다 조금 높은 데 달렸고, 아래로 빛의 자락을 드리운다
	c.arm_lamp(Vector3(2292.0, 470.0, FAR + 46.0), FAR, 15.0, 90.0, {"group": G.HALL, "feed": 180.0})

# ── 껍데기 ────────────────────────────────────────────────

func _floor() -> void:
	ground = p.ground(map, BACK, EDGE, {"drain": false, "top": {"b": Vector4(184.0, 0.34, 0.0, 0.0), "seed": 5}})

func _walls() -> void:
	var o: Dictionary = _conc()
	k.solid(Vector3(-400.0, TOP + CEIL, BACK - 50.0), Vector3(40.0, foot, -60.0), Kit.M.CONCRETE, _conc(0.9), {"sides": "r"})
	k.solid(Vector3(40.0, TOP + CEIL, BACK - 40.0), Vector3(OPEN.x, gy, BACK), Kit.M.CONCRETE, o, {"sides": "r"})
	k.solid(Vector3(OPEN.x, TOP + CEIL, BACK - 40.0), Vector3(wide + 260.0, OPEN.y, BACK), Kit.M.CONCRETE, o, {"sides": "b"})
	_in("mid")
	var roof: Dictionary = _conc(0.62)
	roof["b"] = Vector4(184.0, 124.0, 0.3, 0.0)      # 천장 밑면은 비를 맞지 않아 젖은 자리가 없다
	k.solid(Vector3(-400.0, TOP - 26.0, BACK - 40.0), Vector3(wide + 260.0, TOP, EDGE), Kit.M.CONCRETE, roof, {"sides": "b"})
	c._core(Vector3(-400.0, UP, BACK - 40.0), Vector3(wide + 260.0, TOP - 22.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})
	_in("near")
	# 요원이 들어온 철문
	k.solid(Vector3(40.0, gy - 92.0, -352.0), Vector3(44.0, gy, -304.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.5, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(44.0, gy - 86.0, -347.0), Vector3(46.0, gy - 2.0, -309.0), Kit.M.PAINT, {"tint": Cool.PANEL * 1.1, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4}, {"sides": "r"})
	# 트인 데의 바닥 끝과 난간
	k.card(BACK + 6.0)
	p.plate(Vector3(OPEN.x + 1.0, gy - 9.0, BACK + 2.0), Vector3(END - 1.0, gy - SOLE_, BACK + 4.0), Cool.MACHINE, 0.3)
	k.uncard()
	p.railing(OPEN.x + 4.0, END - 4.0, foot, BACK + 5.0, 35.0, 64.0, Color(0.030, 0.034, 0.032), 1.5, true)

const SOLE_: float = 0.7

# ── 매니폴드 ───────────────────────────────────────────────

const PAINT: Color = Color(0.158, 0.186, 0.176)      # 관의 칠

func _main() -> void:
	c.exchanger(40.0, (BOX[0] as Vector3).x - 0.7, MAIN.x, MAIN.y, MAIN.z, {"tint": PAINT, "ends": ["none", "none"], "head": 0.0, "seams": [118.0, 262.0, 420.0, 552.0], "beds": [[204.0, 15.0, Cool.MACHINE], [500.0, 15.0, Cool.MACHINE]]})
	c.flanged(334.0, MAIN.x, MAIN.y, MAIN.z, PAINT)
	c.flanged(54.0, MAIN.x, MAIN.y, MAIN.z, PAINT)
	c.flanged(618.0, MAIN.x, MAIN.y, MAIN.z, PAINT)
	for x in [204.0, 500.0]:
		c.cradle(float(x), MAIN.x, MAIN.y, MAIN.z, 408.0, foot, 15.0, Cool.MACHINE)
	c.water_box(BOX[0], BOX[1], foot, {"tint": PAINT * 0.94, "cols": [692.0, 750.0], "rows": [214.0, 346.0, 446.0], "split": 280.0, "door": [722.0, 398.0, 27.0]})

func _branches() -> void:
	var from: float = (BOX[1] as Vector3).x + 0.7
	for e in TRUNKS:
		c.trunk(from, float(e[0]), float(e[1]), THICK, float(e[2]), e[3], {"tint": PAINT, "joints": [1046.0] if float(e[0]) != 312.0 else [980.0, 1262.0]})
	for e in [[880.0, 0], [1236.0, 0], [1012.0, 1], [1420.0, 1]]:
		var t: Array = TRUNKS[int(e[1])]
		c.hold(float(e[0]), float(t[0]), float(t[1]), THICK, TOP + Cool.SOLE, PAINT * 0.7)
	for x in [902.0, 1306.0]:
		c.hold(float(x), float(TRUNKS[2][0]), float(TRUNKS[2][1]), THICK, foot, PAINT * 0.7)

func _lines() -> void:
	var a: Array = []
	var b: Array = []
	for i in TRUNKS.size():
		for j in 2:
			var y: float = float(TRUNKS[i][0]) + 32.0 * (-1.0 if j == 0 else 1.0)
			var x: float = float((TRUNKS[i][3] as Array)[j])
			var n: float = float(i * 2 + j)
			a.append([x - 20.0, y - 9.0, 1762.0 + 25.0 * n, 122.0 + 30.0 * n])      # 시작은 작은 수실의 뒤에 깊이 숨긴다. 카메라가 지나가며 어긋나도 끊긴 데가 드러나지 않는다
			b.append([x - 20.0, y + 9.0, 1774.0 + 25.0 * n, 126.0 + 30.0 * n])
	c.lines(a, -296.0, 6.0, END + 0.0 - 0.7, {"tint": PAINT, "holds": [2024.0, 2312.0], "top": TOP + Cool.SOLE})
	c.lines(b, -334.0, 6.0, END + 0.0 - 0.7, {"tint": PAINT, "holds": [2040.0, 2330.0], "top": TOP + Cool.SOLE})

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	var at: Array[Vector3] = c.decks(map)
	c.stand(at[0].x, at[0].y, at[0].z, foot, -84.0, 6.4, {"rail": 33.0})
	c.mast_deck(1180.0, at[1].x, at[1].y, at[1].z, foot, TOP + Cool.SOLE)
	c.riser_deck(1744.0, at[2].x, at[2].y, at[2].z, foot, TOP + Cool.SOLE, -138.0, 17.0, PAINT)
	c.hung(at[3].x, at[3].y, at[3].z, TOP + Cool.SOLE, [at[3].x + 18.0, at[3].y - 18.0])

# ── 얼룩과 글자 ─────────────────────────────────────────────

func _stains() -> void:
	Devices.new(k).stains(map, BACK, EDGE)
	k.letters("intake", Vector3(286.0, 474.0, BACK), 38.0, Kit.F.WALL, Color(0.300, 0.330, 0.310), 0.86)
	var face: float = (BOX[1] as Vector3).z
	k.block(Vector3(664.0, 150.0, face - 0.5), Vector3(782.0, 190.0, face + 2.0), Kit.M.PAINT, {"tint": Cool.PANEL * 0.62, "wear": 0.5, "r": 1.0, "takes": true})
	k.letters("manifold", Vector3(723.0, 170.0, face + 2.0), 23.0, Kit.F.WALL, Color(0.300, 0.330, 0.310), 0.90)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	c.arm_lamp(Vector3(946.0, 252.0, -326.0), BACK, 10.0, 560.0, {"group": G.BACKLIT})
	c.arm_lamp(Vector3(1454.0, 374.0, -326.0), BACK, 9.0, 260.0, {"group": G.BACKLIT})
	c.arm_lamp(Vector3(1640.0, 520.0, -344.0), BACK, 9.0, 240.0, {"group": G.BACKLIT})
	c.arm_lamp(Vector3(286.0, 398.0, -372.0), BACK, 8.0, 70.0, {"group": G.NOTE})
	c.highbay(Vector3(600.0, 70.0, -100.0), 21.0, 150.0, TOP + Cool.SOLE, {"group": G.SIDE, "inner": 30.0, "outer": 64.0})
	c.fill(-200.0, 2800.0, 150.0, 0.26, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
	# 들어온 문 위의 등
	k.kind = Kit.LENS
	k.solid(Vector3(44.0, 488.0, -340.0), Vector3(47.0, 493.0, -316.0), Kit.M.LAMP, {"tint": Cool.TUBE, "b": Vector4(5.0, 0.0, 0.0, 0.0)}, {"sides": "r"})
	k.kind = Kit.SOLID
	k.rect_light(Vector3(53.0, 494.0, -328.0), Vector3(0.0, 0.0, 11.0), Vector3(2.4, 0.0, 0.0), Vector3(0.30, 0.95, 0.06), Cool.WHITE, 60.0, 66.0, 88.0, G.ENTRY)
