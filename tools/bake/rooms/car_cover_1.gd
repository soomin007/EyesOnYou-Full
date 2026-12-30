extends RefCounted

# 차량 엄폐 통로의 둘째 방(4막). 옹벽 사이로 곧던 길이 정비동을 지나며 넓은 야드로 열린다.
# 볼거리는 네 기둥 리프트에 들린 탱크차 한 대다. 게임이 세우는 차와 컨테이너보다 높이 떠 있어서 그 너머로 늘 보인다.
# 세게 켜진 것은 조명탑 하나다. 왼쪽에 치우쳐 서 있으므로 갠트리와 리프트의 그림자가 오른쪽으로 길게 눕는다.
# 정비동의 열린 칸에는 등 하나가 남아 있고, 그 속에 바퀴와 부품을 얹은 선반이 보인다.
# 2026-12-31 에 4800 으로 늘렸다. 탱크차 다음은 바퀴를 떼고 엔진을 들어내는 장갑차(2110~2420), 그다음은 다리를 편 기중기 차(2960~3560), 떼어 낸 탱크를 쌓은 더미(3900~4100)다.
# 둘째 등은 기중기의 팔 끝에 매단 작업등이다. 조명탑에서 멀어진 뒤에도 땅이 읽힌다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsGarage._carcover_yard)에서 읽는다. 바닥은 y = 600 이다. 길에 늘어선 차와 컨테이너와 포탑은 게임이 그린다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")
const Yard: GDScript = preload("res://tools/bake/parts/Yard.gd")

const NAME: String = "car_cover_1"
const WIDE: float = 4800.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const REAR: float = -1500.0         # 야드의 뒤 담
const FACE: float = -16.0           # 정비동의 옆벽. 요원이 나온 쪽이다
const HALL: float = -330.0          # 정비동의 앞벽
const TOP: float = 196.0            # 정비동의 처마
const CORNER: float = 884.0         # 정비동이 끝나는 모서리. 여기서 야드가 열린다
const BAY: Rect2 = Rect2(392.0, 404.0, 206.0, 196.0)        # 열린 칸
const SHUT: Rect2 = Rect2(660.0, 404.0, 176.0, 196.0)       # 셔터가 내려온 칸
const HUT: float = 4556.0           # 오른쪽 끝 건물의 왼쪽 면
const HEAD := Vector3(1236.0, 116.0, -120.0)       # 조명탑의 등이 달린 높이
const LIFT := Vector2(1590.0, 2020.0)              # 리프트의 양 끝 기둥
const ROWS := Vector2(-292.0, -188.0)              # 그 뒷줄과 앞줄
const DECK: float = 488.0           # 바퀴길의 윗면
const TIP := Vector3(3560.0, 92.0, -330.0)         # 기중기의 팔 끝
const WORK := Vector3(2650.0, 600.0, -196.0)       # 장갑차를 비추는 삼각대 등
const SEWER: Rect2 = Rect2(1476.0, 640.0, 96.0, 58.0)       # 땅속의 배수로

enum G { KEY = 1, BACK = 2, SHOP = 4, DOOR = 8, SKY = 16, FILL = 32, EARTH = 64, CRANE = 128, WORK = 256 }

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var ru: RefCounted = null
var y: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_car_cover", 1)
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": 0,
		"fog": 0.00040, "fog_g": 0.42, "amb": Vector4(0.0058, 0.0060, 0.0063, 0.026),
		"fog_tint": Vector4(0.97, 0.985, 1.0, 0.0), "fog_room": Vector4(240.0, 1700.0, 0.30, 0.6),
	}

func zones() -> Dictionary:
	var on: int = 0xFFFF ^ G.EARTH
	return {
		"land": {"scale": 2.6, "spp": 16, "fog": 0.0, "fog_lights": 0, "far": 60000.0, "together": 0.004, "clean": []},      # 단지의 먼 건물
		"back": {"scale": 1.6, "spp": 80, "far": 26000.0, "lights": on},      # 정비동과 야드의 끝
		"near": {"scale": 1.5, "spp": 64, "lights": on},
		"earth": {"scale": 0.8, "spp": 64, "lights": G.EARTH},
	}.merged(Night.zones())

func beams() -> Array:
	return [
		{"name": "key", "from": HEAD + Vector3(30.0, 0.0, 14.0), "to": Vector3(1800.0, GROUND, -190.0), "wide": 24.0, "fog_lights": G.KEY, "behind": -160.0, "eye": 1400.0, "soft": [10.0, 420.0, 120.0], "fog": 0.00031, "order": [[-160.0, 1.0]]},
		# 유리 앞의 공기가 가장 밝다. 등이 저쪽을 보고 있어도 켜져 있는 것이 보인다
		{"name": "glare", "from": HEAD + Vector3(24.0, 2.0, 15.0), "to": HEAD + Vector3(108.0, 74.0, 2.0), "wide": 42.0, "fog_lights": G.KEY, "fog": 0.00030, "behind": -150.0, "eye": HEAD.x, "soft": [2.0, 104.0, 84.0], "order": [[-104.0, 1.0]]},
		{"name": "glare_back", "from": HEAD + Vector3(-24.0, -14.0, 15.0), "to": HEAD + Vector3(-108.0, 48.0, 4.0), "wide": 42.0, "fog_lights": G.BACK, "fog": 0.00044, "behind": -150.0, "eye": HEAD.x, "soft": [2.0, 104.0, 84.0], "order": [[-104.0, 1.0]]},
		{"name": "crane", "from": TIP + Vector3(0.0, 44.0, 20.0), "to": Vector3(3640.0, GROUND, -190.0), "wide": 26.0, "fog_lights": G.CRANE, "behind": -330.0, "eye": 3600.0, "soft": [10.0, 380.0, 120.0], "fog": 0.00030, "order": [[-330.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	ru = Ruin.new(kit)
	y = Yard.new(kit)
	s = Night.new(kit, GROUND)
	D = st.decks(map)
	_sky()
	_land()
	_ground()
	_left()
	_shop()
	_far()
	_lifted()
	_carrier()
	_crane()
	_tanks()
	_decks()
	_right()
	_wear()
	_lights()
	y.ashen()
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, NAME)
	dev.stains(map, -240.0)

# ── 하늘과 단지 ──────────────────────────────────────────────

func _sky() -> void:
	s.sky({"top": Color(0.0060, 0.0062, 0.0066), "low": Color(0.0235, 0.0238, 0.0244), "glow": Color(0.0150, 0.0150, 0.0148), "reach": 120.0, "clouds": 0.85, "horizon": 300.0, "seed": 59})
	s.city(-60.0, 1660.0, 322.0, 24.0, 66.0, 0.93, {"lit": 0.0, "seed": 87, "mist": 60.0, "big": 0.55, "gap": 0.34})

func _land() -> void:
	k.zone = "land"
	k.kind = Night.GHOST
	for e in [[REAR - 60.0, -2400.0, 0.14, 0.044], [-2400.0, -3500.0, 0.30, 0.050], [-3500.0, -5200.0, 0.50, 0.056]]:      # 멀수록 공기에 묻힌다
		k.solid(Vector3(-4200.0, GROUND + 2.0, float(e[1])), Vector3(8000.0, GROUND + 40.0, float(e[0])), Kit.M.FAR, {"tint": Color(float(e[3]), float(e[3]), float(e[3])), "b": Vector4(float(e[2]), 1.0, 0.0, 0.0)}, {"sides": "t"})
	k.kind = Kit.SOLID
	# 톱니 지붕을 인 차고들. 첫 방에서 보이던 것과 같은 단지다
	y.shed(-900.0, 700.0, 262.0, GROUND + 30.0, -2700.0, 5, 66.0, 0.50, 0.085)
	y.shed(1500.0, 2700.0, 230.0, GROUND + 30.0, -2700.0, 4, 70.0, 0.52, 0.085)
	y.shed(520.0, 1780.0, 356.0, GROUND + 30.0, -1960.0, 5, 58.0, 0.30, 0.080, [[1010.0, 430.0, 52.0, 13.0, 0.080]])
	y.shed(2140.0, 3200.0, 326.0, GROUND + 30.0, -1860.0, 4, 60.0, 0.27, 0.078, [[2390.0, 424.0, 64.0, 13.0, 0.085], [2830.0, 424.0, 40.0, 13.0, 0.045]])
	y.shed(3560.0, 4500.0, 350.0, GROUND + 30.0, -1960.0, 4, 56.0, 0.30, 0.080, [[3930.0, 430.0, 50.0, 13.0, 0.080]])
	y.shed(3300.0, 5000.0, 236.0, GROUND + 30.0, -2700.0, 6, 70.0, 0.52, 0.085)
	y.shed(4860.0, 6100.0, 318.0, GROUND + 30.0, -1860.0, 4, 60.0, 0.27, 0.078, [[5180.0, 424.0, 58.0, 13.0, 0.070]])

# ── 땅 ──────────────────────────────────────────────────────

func _ground() -> void:
	k.zone = "near"
	floor_ = st.road(-260.0, WIDE + 560.0, GROUND, REAR - 20.0, EDGE, {"tint": Color(0.105, 0.105, 0.105), "b": Vector4(0.40, 0.30, 0.16, 0.0), "deep": 40.0, "seed": 61})
	k.reopen(floor_)
	# 무거운 것을 받치는 콘크리트 판. 리프트 밑과 정비동의 문 앞에 깔았다
	k.block(Vector3(LIFT.x - 46.0, GROUND - 0.7, ROWS.x - 44.0), Vector3(LIFT.y + 52.0, GROUND + 6.0, ROWS.y + 50.0), Kit.M.CONCRETE, y.stone(0.50, {"seed": 63, "b": Vector4(158.0, 0.0, 0.9, 1.0), "wear": 0.8}))
	k.block(Vector3(348.0, GROUND - 0.7, HALL - 40.0), Vector3(CORNER, GROUND + 6.0, HALL + 96.0), Kit.M.CONCRETE, y.stone(0.46, {"seed": 64, "b": Vector4(179.0, 0.0, 0.9, 1.0), "wear": 0.8}))
	k.close()
	k.zone = "earth"
	y.soil(-260.0, SEWER.position.x - 9.0, GROUND, EDGE, {"group": G.EARTH, "seed": 15, "power": 0.52})
	y.soil(SEWER.end.x + 9.0, WIDE + 560.0, GROUND, EDGE, {"group": G.EARTH, "seed": 16, "power": 0.52})
	k.block(Vector3(SEWER.position.x - 12.0, SEWER.end.y + 8.0, -30.0), Vector3(SEWER.end.x + 12.0, 870.0, EDGE - 3.4), Kit.M.CONCRETE, {"tint": Color(0.080, 0.080, 0.080), "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.9), "seed": 23})
	y.culvert(SEWER.position.x, SEWER.end.x, SEWER.position.y, SEWER.end.y, EDGE - 1.0, -420.0)
	k.card(EDGE - 1.0)      # 빗물을 단지 밖으로 보내는 관. 첫 방의 것과 같다
	ru.drain(Vector3(498.0, 708.0, EDGE), 31.0, false)
	k.uncard()
	k.zone = "near"

# ── 왼쪽 끝과 정비동 ──────────────────────────────────────────

func _left() -> void:
	k.zone = "near"
	k.solid(Vector3(-300.0, TOP, HALL - 20.0), Vector3(FACE, GROUND, -14.0), Kit.M.CONCRETE, y.stone(0.70, {"seed": 31, "b": Vector4(176.0, 118.0, 0.9, 0.7)}), {"sides": "rt", "tol": 12.0})
	k.solid(Vector3(FACE - 4.0, 497.0, -186.0), Vector3(FACE + 3.0, GROUND, -132.0), Kit.M.PAINT, y.iron(0.8), {"sides": "r"})      # 요원이 나온 문
	k.solid(Vector3(FACE - 4.0, 502.0, -182.0), Vector3(FACE + 4.0, GROUND, -136.0), Kit.M.PAINT, y.iron(1.5), {"sides": "r"})
	k.solid(Vector3(-300.0, TOP - 12.0, HALL - 30.0), Vector3(FACE + 10.0, TOP + 2.0, -4.0), Kit.M.CONCRETE, y.stone(0.58, {"seed": 32}), {"sides": "rt"})

func _shop() -> void:
	const IN: float = -640.0
	k.zone = "back"
	var skin: Dictionary = y.stone(0.76, {"seed": 53, "b": Vector4(186.0, 122.0, 0.9, 0.7), "wear": 0.8})
	var wall: int = st.wall_with(FACE - 10.0, CORNER, TOP, GROUND, HALL, Kit.M.CONCRETE, skin, [BAY], 24.0)
	k.face(wall, "r", Vector3(BAY.position.x - 6.0, BAY.position.y, HALL - 24.0), Vector3(BAY.position.x, GROUND, HALL))      # 뚫린 자리에 보이는 벽의 두께
	k.face(wall, "l", Vector3(BAY.end.x, BAY.position.y, HALL - 24.0), Vector3(BAY.end.x + 6.0, GROUND, HALL))
	k.solid(Vector3(FACE - 10.0, TOP - 12.0, HALL - 900.0), Vector3(CORNER + 10.0, TOP + 2.0, HALL + 10.0), Kit.M.CONCRETE, y.stone(0.58, {"seed": 54}), {"sides": "rt"})      # 처마
	k.solid(Vector3(CORNER - 30.0, TOP, HALL - 880.0), Vector3(CORNER, GROUND, HALL - 22.0), Kit.M.CONCRETE, skin.merged({"seed": 55, "tint": y.STONE * 0.50}, true), {"sides": "r", "tol": 5.0})      # 야드를 보는 옆벽
	# 열린 칸의 속
	k.solid(Vector3(BAY.position.x - 80.0, BAY.position.y - 40.0, IN - 16.0), Vector3(BAY.end.x + 80.0, GROUND, IN), Kit.M.PLAIN, {"tint": y.STONE * 0.70, "takes": true, "b": Vector4(0.5, 0.0, 0.0, 0.0)}, {"sides": ""})
	for e in [[BAY.position.x - 80.0, BAY.position.x - 66.0], [BAY.end.x + 66.0, BAY.end.x + 80.0]]:
		k.solid(Vector3(float(e[0]), BAY.position.y - 40.0, IN), Vector3(float(e[1]), GROUND, HALL - 24.0), Kit.M.CONCRETE, y.stone(0.60, {"seed": 56}), {"sides": "lr"})
	k.solid(Vector3(BAY.position.x - 80.0, BAY.position.y - 52.0, IN), Vector3(BAY.end.x + 80.0, BAY.position.y - 40.0, HALL - 24.0), Kit.M.CONCRETE, y.stone(0.5), {"sides": ""})
	y.tyre_rack(338.0, 470.0, GROUND, IN + 46.0, [444.0, 496.0, 550.0], 19.0)
	y.bins(500.0, 646.0, GROUND, IN + 44.0, [426.0, 470.0, 512.0, 558.0], 5, {"dim": 0.62})
	# 두 칸의 셔터 상자와 문틀. 오른쪽 칸은 셔터가 끝까지 내려와 있다
	for r in [BAY, SHUT]:
		var b: Rect2 = r
		p.chunk(Vector3(b.position.x - 9.0, b.position.y - 27.0, HALL - 6.0), Vector3(b.end.x + 9.0, b.position.y + 2.0, HALL + 15.0), y.ASH * 1.25, 0.5, 1.0)
		k.card(HALL + 4.0)
		for x in [b.position.x - 8.0, b.end.x + 1.0]:
			k.block(Vector3(float(x), b.position.y, HALL - 2.0), Vector3(float(x) + 7.0, GROUND, HALL + 4.0), Kit.M.PAINT, y.iron(1.2))
		k.uncard()
	k.card(HALL - 8.0)
	k.put(Kit.S.PLATES, Vector3(BAY.get_center().x, BAY.position.y + 13.0, HALL - 10.0), Vector3(BAY.size.x * 0.5, 15.0, 2.4), Kit.M.PAINT, {"tint": y.ASH * 1.5, "wear": 0.6, "a": Vector4(6.6, 0.25, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	k.uncard()
	k.card(HALL + 1.0)
	k.put(Kit.S.PLATES, Vector3(SHUT.get_center().x, SHUT.get_center().y, HALL + 0.4), Vector3(SHUT.size.x * 0.5, SHUT.size.y * 0.5, 2.6), Kit.M.PAINT, {"tint": y.ASH * 1.7, "wear": 0.6, "a": Vector4(7.4, 0.25, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
	k.uncard()
	# 위층의 창. 불이 꺼져 있다
	for e in [[78.0, 262.0], [312.0, 598.0], [648.0, 834.0]]:
		_strip(float(e[0]), float(e[1]), 262.0, 306.0)
	k.letters("two", Vector3(494.0, 346.0, HALL), 42.0, Kit.F.WALL, Color(0.42, 0.417, 0.405), 0.55)
	k.letters("three", Vector3(676.0, 346.0, HALL), 42.0, Kit.F.WALL, Color(0.42, 0.417, 0.405), 0.55)
	k.letters("wait", Vector3(764.0, 347.0, HALL), 25.0, Kit.F.WALL, Color(0.42, 0.417, 0.405), 0.55)
	st.downpipe(CORNER - 22.0, TOP, GROUND, HALL, 4.0)

# 위층의 띠창. 살로 나뉜 유리이고 속은 어둡다
func _strip(x0: float, x1: float, y0: float, y1: float) -> void:
	k.card(HALL + 1.0)
	k.block(Vector3(x0, y0, HALL - 1.0), Vector3(x1, y1, HALL + 0.4), Kit.M.PANE, {"tint": Color(0.030, 0.030, 0.030), "b": Vector4(0.0, 0.0, 0.7, 1.0)})
	for e in [y0 - 3.0, y1]:
		k.block(Vector3(x0 - 3.0, float(e), HALL - 1.0), Vector3(x1 + 3.0, float(e) + 3.0, HALL + 3.0), Kit.M.PAINT, y.iron(1.0))
	var n: int = maxi(2, int(round((x1 - x0) / 47.0)))
	for i in n + 1:
		var x: float = lerpf(x0 - 1.4, x1 - 1.4, float(i) / float(n))
		k.block(Vector3(x, y0, HALL - 1.0), Vector3(x + 2.8, y1, HALL + 2.4), Kit.M.PAINT, y.iron(1.0))
	k.uncard()

# ── 야드의 끝 ────────────────────────────────────────────────

func _far() -> void:
	k.zone = "back"
	const LID: float = 492.0
	k.solid(Vector3(CORNER - 40.0, LID, REAR - 26.0), Vector3(7000.0, GROUND, REAR), Kit.M.CONCRETE, y.stone(0.84, {"seed": 43, "b": Vector4(262.0, 0.0, 0.9, 0.8), "wear": 0.8}), {"sides": ""})
	k.solid(Vector3(CORNER - 40.0, LID - 8.0, REAR - 30.0), Vector3(7000.0, LID + 3.0, REAR + 4.0), Kit.M.CONCRETE, y.stone(0.62, {"seed": 44, "wear": 0.8}), {"sides": "t"})
	# 세워 둔 지 오래된 차 둘. 오른쪽 것은 바퀴를 떼이고 벽돌에 괴여 있다
	st.truck(1060.0, GROUND, -1080.0, -1.0, {"long": 236.0, "tint": y.ASH * 0.9, "box": Color(0.125, 0.125, 0.124), "dust": 0.8, "rust": 0.2})
	st.truck(2560.0, GROUND, -900.0, 1.0, {"long": 210.0, "tint": y.ASH * 0.8, "box": Color(0.105, 0.105, 0.104), "dust": 0.8, "rust": 0.2})
	st.car(4440.0, GROUND, -700.0, -1.0, 1, {"tint": y.ASH * 0.8, "dust": 0.8, "rust": 0.2, "blocks": true})

# ── 들린 탱크차 ──────────────────────────────────────────────

func _lifted() -> void:
	k.zone = "near"
	y.four_post(LIFT, ROWS, GROUND, DECK, 438.0)
	y.tanker((LIFT.x + LIFT.y) * 0.5 + 3.0, DECK, (ROWS.x + ROWS.y) * 0.5, 1.0, {"long": 368.0, "tint": Color(0.150, 0.150, 0.149), "tank": Color(0.150, 0.149, 0.148)})
	y.tyres(1542.0, GROUND, -226.0, 3, 15.0)

# ── 바퀴를 떼고 엔진을 들어내는 장갑차 ─────────────────────────

func _carrier() -> void:
	k.zone = "near"
	const X: float = 2262.0
	const Z: float = -200.0
	var skin: Dictionary = {"tint": Color(0.128, 0.128, 0.127), "wear": 0.55, "r": 2.0, "b": Vector4(0.7, 0.0, 0.0, 0.5), "takes": true}
	# 차체. 아래는 곧고 위는 안으로 기울었다
	k.mass(Vector3(X - 136.0, 484.0, Z - 92.0), Vector3(X + 136.0, 556.0, Z), {"sides": "lrt", "tol": 8.0})
	k.block(Vector3(X - 128.0, 520.0, Z - 90.0), Vector3(X + 128.0, 554.0, Z - 4.0), Kit.M.PAINT, skin)
	k.put(Kit.S.TAPER, Vector3(X, 503.0, Z - 47.0), Vector3(134.0, 18.0, 44.0), Kit.M.PAINT, skin.merged({"a": Vector4(0.88, 1.0, 0.0, 0.0)}))
	k.close()
	k.card(Z - 2.0)
	for e in [[X - 96.0, 26.0], [X - 34.0, 20.0], [X + 26.0, 20.0]]:      # 옆면의 점검 뚜껑
		p.plate(Vector3(float(e[0]) - float(e[1]), 524.0, Z - 5.0), Vector3(float(e[0]) + float(e[1]), 542.0, Z - 2.4), y.ASH * 1.3, 0.6)
	for i in 4:      # 바퀴를 떼어 낸 축
		var x: float = X - 96.0 + 64.0 * float(i)
		k.put(Kit.S.CYL, Vector3(x, 556.0, Z - 4.0), Vector3(12.0, 6.0, 12.0), Kit.M.PAINT, y.iron(0.8).merged({"rot": Vector3(90.0, 0.0, 0.0)}))
		k.put(Kit.S.CYL, Vector3(x, 556.0, Z + 3.0), Vector3(5.0, 4.0, 5.0), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.16, 0.16, 0.16)})
	k.uncard()
	for x in [X - 112.0, X - 4.0, X + 108.0]:      # 차체를 받친 괴목
		for i in 3:
			k.block(Vector3(float(x) - 20.0 + 2.0 * float(i), 600.0 - 15.0 * float(i + 1), Z - 70.0), Vector3(float(x) + 20.0 - 2.0 * float(i), 600.4 - 15.0 * float(i), Z - 22.0), Kit.M.BOARD, {"tint": Color(0.092, 0.092, 0.090), "b": Vector4(0.0, 1.0, 0.0, 0.5)})
	# 엔진실의 뚜껑이 뒤로 젖혀져 있다
	k.card(Z - 60.0)
	k.bar(Kit.S.BOX, Vector3(X + 40.0, 486.0, Z - 78.0), Vector3(X + 22.0, 432.0, Z - 84.0), 3.0, 30.0, Kit.M.PAINT, skin)
	k.uncard()
	# 두 다리를 벌린 이동 틀. 가로보에 걸린 사슬이 엔진을 들고 있다
	const TOPY: float = 352.0
	for s in [-1.0, 1.0]:
		var bx: float = X + 78.0 + 92.0 * float(s)
		for q in [-1.0, 1.0]:
			p.beam(Vector3(bx, TOPY + 8.0, Z - 40.0), Vector3(bx, GROUND - 13.0, Z - 40.0 + 58.0 * float(q)), 5.6, 5.6, y.ASH * 1.25, 0.6)
			k.put(Kit.S.CYL, Vector3(bx, GROUND - 6.0, Z - 40.0 + 58.0 * float(q)), Vector3(6.0, 2.6, 6.0), Kit.M.RUBBER, {"rot": Vector3(90.0, 0.0, 0.0), "tint": y.SOOT})
		st.rod(Vector3(bx, 520.0, Z - 40.0 - 38.0), Vector3(bx, 520.0, Z - 40.0 + 38.0), 1.6, y.ASH)
	p.beam(Vector3(X - 26.0, TOPY, Z - 40.0), Vector3(X + 182.0, TOPY, Z - 40.0), 13.0, 9.0, y.ASH * 1.35, 0.6)
	y.hoist(Vector3(X + 78.0, 424.0, Z - 40.0), TOPY + 6.0)
	_engine(Vector3(X + 78.0, 452.0, Z - 40.0))
	y.tyres(2136.0, GROUND, Z - 112.0, 5, 17.0)
	y.tyres(2106.0, GROUND, Z - 40.0, 4, 17.0)
	k.zone = "near"

# 사슬에 매단 엔진 한 덩이. at 은 가운데다
func _engine(at: Vector3) -> void:
	k.card(at.z)
	k.block(at + Vector3(-34.0, -14.0, -17.0), at + Vector3(30.0, 18.0, 17.0), Kit.M.PAINT, y.iron(1.25).merged({"r": 2.4}))
	k.block(at + Vector3(-28.0, -23.0, -11.0), at + Vector3(24.0, -13.0, 11.0), Kit.M.PAINT, y.iron(1.6).merged({"r": 2.0}))
	for i in 5:
		k.block(at + Vector3(-25.0 + 10.0 * float(i), -27.0, -7.0), at + Vector3(-19.0 + 10.0 * float(i), -22.0, 7.0), Kit.M.PAINT, y.iron(1.0))
		k.put(Kit.S.CYL, at + Vector3(-23.0 + 11.0 * float(i), 2.0, 17.0), Vector3(3.6, 3.0, 3.6), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.13, 0.13, 0.13)})
	k.put(Kit.S.CYL, at + Vector3(36.0, 4.0, 0.0), Vector3(15.0, 3.0, 15.0), Kit.M.STEEL, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.12, 0.12, 0.12)})
	k.put(Kit.S.TUBE, at + Vector3(-39.0, 3.0, 0.0), Vector3(12.0, 3.0, 12.0), Kit.M.PAINT, y.iron(0.9).merged({"rot": Vector3(0.0, 0.0, 90.0), "a": Vector4(3.0, 0.0, 0.0, 0.0)}))
	for s in [-1.0, 1.0]:
		st.rod(at + Vector3(24.0 * float(s), -20.0, 0.0), at + Vector3(0.0, -46.0, 0.0), 0.9, Color(0.20, 0.20, 0.20), Kit.M.STEEL)
	k.uncard()

# ── 기중기 차 ───────────────────────────────────────────────

func _crane() -> void:
	k.zone = "near"
	const X0: float = 2972.0
	const X1: float = 3330.0
	var z: float = TIP.z
	var skin: Dictionary = {"tint": Color(0.142, 0.142, 0.140), "wear": 0.5, "r": 1.8, "b": Vector4(0.7, 0.0, 0.0, 0.5), "takes": true}
	# 차대와 바퀴, 앞의 운전석
	k.solid(Vector3(X0, 538.0, z - 42.0), Vector3(X1, 566.0, z + 42.0), Kit.M.PAINT, y.iron(1.0).merged({"r": 1.4}), {"sides": "lrt", "tol": 6.0})
	for x in [3012.0, 3054.0, 3236.0, 3278.0]:
		for s in [-1.0, 1.0]:
			k.put(Kit.S.CYL, Vector3(float(x), 582.0, z + 34.0 * float(s)), Vector3(18.0, 8.0, 18.0), Kit.M.RUBBER, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.026, 0.026, 0.026), "r": 2.4})
		k.put(Kit.S.CYL, Vector3(float(x), 582.0, z + 42.4), Vector3(8.0, 1.6, 8.0), Kit.M.PAINT, y.iron(1.3).merged({"rot": Vector3(90.0, 0.0, 0.0)}))
	k.solid(Vector3(X0 - 6.0, 492.0, z - 40.0), Vector3(X0 + 58.0, 546.0, z + 40.0), Kit.M.PAINT, skin, {"sides": "lrt", "tol": 6.0})
	k.card(z + 41.0)
	k.block(Vector3(X0 + 2.0, 498.0, z + 39.0), Vector3(X0 + 40.0, 518.0, z + 41.0), Kit.M.PANE, {"tint": Color(0.020, 0.020, 0.020), "b": Vector4(0.0, 0.0, 0.7, 1.0)})
	k.block(Vector3(X0 + 46.0, 500.0, z + 39.4), Vector3(X0 + 48.0, 540.0, z + 41.4), Kit.M.PAINT, y.iron(0.6))
	k.uncard()
	# 땅을 짚은 네 다리
	for x in [3112.0, 3316.0]:
		for s in [-1.0, 1.0]:
			var fz: float = z + 78.0 * float(s)
			st.bar(Vector3(float(x), 554.0, z + 30.0 * float(s)), Vector3(float(x), 554.0, fz), 9.0, 9.0, y.ASH * 1.2)
			st.post(float(x), 550.0, GROUND - 5.0, fz, 4.0, y.ASH * 1.5)
			k.block(Vector3(float(x) - 17.0, GROUND - 6.0, fz - 13.0), Vector3(float(x) + 17.0, GROUND, fz + 13.0), Kit.M.BOARD, {"tint": Color(0.092, 0.092, 0.090), "b": Vector4(0.0, 1.0, 0.0, 0.5)})
	# 도는 윗몸. 뒤에는 무게추, 앞에는 조종석
	k.solid(Vector3(3112.0, 476.0, z - 38.0), Vector3(3268.0, 536.0, z + 20.0), Kit.M.PAINT, skin.merged({"seed": 9}), {"sides": "lrt", "tol": 6.0})
	k.solid(Vector3(3084.0, 468.0, z - 40.0), Vector3(3132.0, 534.0, z + 34.0), Kit.M.PAINT, y.iron(1.5).merged({"r": 2.0}), {"sides": "lrt", "tol": 6.0})
	k.solid(Vector3(3214.0, 462.0, z + 18.0), Vector3(3268.0, 532.0, z + 46.0), Kit.M.PAINT, skin.merged({"seed": 10}), {"sides": "lrt", "tol": 6.0})
	k.card(z + 47.0)
	k.block(Vector3(3220.0, 468.0, z + 45.0), Vector3(3264.0, 502.0, z + 47.0), Kit.M.PANE, {"tint": Color(0.020, 0.020, 0.020), "b": Vector4(0.0, 0.0, 0.7, 1.0)})
	k.uncard()
	# 세 마디로 뽑은 팔과 그것을 미는 유압 실린더
	var foot := Vector3(3160.0, 474.0, z - 6.0)
	var tip := TIP + Vector3(0.0, 0.0, -6.0)
	k.card(z)
	for e in [[0.0, 0.46, 15.0], [0.40, 0.76, 12.0], [0.70, 1.0, 9.0]]:
		k.bar(Kit.S.BOX, foot.lerp(tip, float(e[0])), foot.lerp(tip, float(e[1])), float(e[2]) * 1.0, float(e[2]) * 1.0, Kit.M.PAINT, skin.merged({"tint": Color(0.150, 0.150, 0.148) * (1.0 - 0.10 * float(e[0]))}, true))
	for q in [0.46, 0.76]:      # 마디 끝의 테
		var a: Vector3 = foot.lerp(tip, float(q) - 0.012)
		var b: Vector3 = foot.lerp(tip, float(q) + 0.006)
		k.bar(Kit.S.BOX, a, b, 18.0, 18.0, Kit.M.PAINT, y.iron(0.8))
	st.rod(Vector3(3226.0, 510.0, z + 4.0), foot.lerp(tip, 0.34) + Vector3(0.0, 10.0, 6.0), 5.4, y.ASH * 1.6)
	st.rod(foot.lerp(tip, 0.24) + Vector3(-8.0, 26.0, 6.0), foot.lerp(tip, 0.36) + Vector3(0.0, 8.0, 6.0), 3.4, Color(0.24, 0.24, 0.24), Kit.M.STEEL)
	k.put(Kit.S.CYL, tip + Vector3(4.0, 3.0, 0.0), Vector3(13.0, 5.0, 13.0), Kit.M.PAINT, y.iron(1.2).merged({"rot": Vector3(90.0, 0.0, 0.0)}))
	# 고리에 걸린 것은 덮개를 씌운 엔진이다. 밑에는 내려놓을 괴목이 있다
	for e in [-3.0, 3.0]:
		st.rod(tip + Vector3(14.0 + float(e), 4.0, 0.0), Vector3(TIP.x + 14.0 + float(e) * 0.6, 392.0, z - 6.0), 0.9, Color(0.18, 0.18, 0.18), Kit.M.STEEL)
	k.block(Vector3(TIP.x + 5.0, 388.0, z - 12.0), Vector3(TIP.x + 23.0, 412.0, z), Kit.M.PAINT, y.iron(1.3).merged({"r": 2.0}))
	k.uncard()
	_engine(Vector3(TIP.x + 14.0, 470.0, z - 6.0))
	for s in [-1.0, 1.0]:
		k.block(Vector3(TIP.x + 14.0 + 26.0 * float(s) - 9.0, GROUND - 16.0, z - 34.0), Vector3(TIP.x + 14.0 + 26.0 * float(s) + 9.0, GROUND, z + 22.0), Kit.M.BOARD, {"tint": Color(0.092, 0.092, 0.090), "b": Vector4(0.0, 1.0, 0.0, 0.5)})
	y.tyre_rack(2660.0, 2800.0, GROUND, -316.0, [444.0, 496.0, 550.0], 19.0)
	for e in [[3690.0, -300.0, 9.0, 58.0], [3711.0, -304.0, 9.0, 58.0], [3732.0, -300.0, 9.0, 52.0]]:      # 용접에 쓰는 가스통
		k.put(Kit.S.CYL, Vector3(float(e[0]), GROUND - float(e[3]) * 0.5, float(e[1])), Vector3(float(e[2]), float(e[3]) * 0.5, float(e[2])), Kit.M.PAINT, y.iron(1.35).merged({"r": 3.0}))
		k.put(Kit.S.CYL, Vector3(float(e[0]), GROUND - float(e[3]) - 3.0, float(e[1])), Vector3(3.0, 5.0, 3.0), Kit.M.STEEL, {"tint": Color(0.16, 0.16, 0.16)})
	st.rod(Vector3(3678.0, GROUND - 34.0, -290.0), Vector3(3744.0, GROUND - 34.0, -290.0), 1.2, y.ASH * 1.4)

# ── 떼어 내 쌓은 탱크 ────────────────────────────────────────

func _tanks() -> void:
	k.zone = "near"
	const Z0: float = -470.0
	const Z1: float = -270.0
	var was: int = k._p.size()
	for e in [[3946.0, 546.0, 53.0, 0.150], [4056.0, 546.0, 53.0, 0.128], [4001.0, 453.0, 53.0, 0.140]]:
		var c := Color(float(e[3]), float(e[3]), float(e[3]) * 0.99)
		var r: float = float(e[2])
		var at := Vector3(float(e[0]), float(e[1]), (Z0 + Z1) * 0.5)
		k.put(Kit.S.CYL, at, Vector3(r, (Z1 - Z0) * 0.5, r), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": c, "wear": 0.6, "r": 7.0, "b": Vector4(0.6, 0.0, 0.0, 0.5), "takes": true})
		k.put(Kit.S.TUBE, Vector3(at.x, at.y, Z1 - 4.0), Vector3(r + 1.6, 3.0, r + 1.6), Kit.M.PAINT, y.iron(1.0).merged({"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(3.4, 0.0, 0.0, 0.0)}))
		k.put(Kit.S.TUBE, Vector3(at.x, at.y + 6.0, Z1 + 1.0), Vector3(13.0, 2.0, 13.0), Kit.M.PAINT, y.iron(1.3).merged({"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(4.0, 0.0, 0.0, 0.0)}))
	for x in [3886.0, 4001.0, 4116.0]:      # 구르지 않게 받친 괴목
		k.block(Vector3(float(x) - 12.0, GROUND - 22.0, Z1 - 60.0), Vector3(float(x) + 12.0, GROUND, Z1 - 6.0), Kit.M.BOARD, {"tint": Color(0.092, 0.092, 0.090), "b": Vector4(0.0, 1.0, 0.0, 0.5)})
	st.settle(was)

# ── 발판 ────────────────────────────────────────────────────

func _decks() -> void:
	k.zone = "near"
	var a: Vector3 = D[0]      # 조명탑에 전기를 대는 발전기. 지붕을 디딘다
	y.genset(a.x, a.y, a.z, GROUND, -78.0)
	var b: Vector3 = D[1]
	y.gantry(b.x, b.y, b.z, GROUND, -128.0)
	st.scaffold(D[2].x, D[2].y, GROUND, [D[2].z], -92.0, 6.4, {"tint": y.ASH * 0.9})      # 장갑차 곁에 세운 비계와, 그보다 높은 둘째 비계
	st.scaffold(D[3].x, D[3].y, GROUND, [D[3].z], -92.0, 6.4, {"tint": y.ASH * 0.9})
	var c: Vector3 = D[4]
	y.scissor(c.x, c.y, c.z, GROUND, -84.0)
	y.mast(HEAD, GROUND)
	var was: int = k._p.size()      # 발전기에서 조명탑으로 가는 전선
	st.run([Vector3(a.y - 6.0, GROUND - 1.6, -58.0), Vector3(a.y + 40.0, GROUND - 1.6, -74.0), Vector3(HEAD.x - 24.0, GROUND - 1.6, HEAD.z + 8.0)], 1.7, {"mat": Kit.M.RUBBER, "tint": y.SOOT * 0.6})
	st.settle(was)

# ── 오른쪽 끝. 다음 동의 옆벽 ─────────────────────────────────

func _right() -> void:
	const LID: float = 252.0
	const Z: float = -16.0
	var door: float = (map["goal_pos"] as Vector2).x
	var c: Dictionary = y.stone(0.66, {"seed": 143, "b": Vector4(196.0, 112.0, 0.9, 0.7), "wear": 0.8})
	k.zone = "near"
	k.mass(Vector3(HUT, LID, HALL - 420.0), Vector3(WIDE + 560.0, GROUND, Z), {"sides": "l", "hollow": true})
	k.block(Vector3(HUT, LID, HALL - 420.0), Vector3(HUT + 20.0, GROUND, Z - 20.0), Kit.M.CONCRETE, c.merged({"tint": y.STONE * 0.50}, true))      # 조명탑을 마주 보는 옆벽. 앞벽과 같은 칠이면 이 벽이 화면에서 가장 밝다
	k.block(Vector3(HUT, LID, Z - 20.0), Vector3(door - 34.0, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door + 34.0, LID, HALL - 420.0), Vector3(WIDE + 560.0, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door - 34.0, LID, HALL - 420.0), Vector3(door + 34.0, GROUND - 162.0, Z), Kit.M.CONCRETE, c)
	k.close()
	k.solid(Vector3(HUT - 12.0, LID - 14.0, HALL - 430.0), Vector3(WIDE + 560.0, LID + 2.0, Z + 12.0), Kit.M.CONCRETE, y.stone(0.62, {"seed": 151}), {"sides": "tl"})
	st.downpipe(HUT + 18.0, LID, GROUND, Z, 4.0)
	k.letters("four", Vector3(HUT + 86.0, 336.0, Z), 52.0, Kit.F.WALL, Color(0.42, 0.417, 0.405), 0.55)

# ── 땅의 자국 ────────────────────────────────────────────────

func _wear() -> void:
	k.zone = "near"
	const LINE: Color = Color(0.33, 0.33, 0.32)
	for e in [[1000.0, -430.0], [1130.0, -430.0], [1262.0, -430.0], [2470.0, -560.0], [2600.0, -560.0], [4200.0, -470.0], [4332.0, -470.0], [4464.0, -470.0]]:      # 차를 세우던 칸. 줄은 뒤로 물러나며 모인다
		k.mark(Kit.K.STRIPE, Vector3(float(e[0]), GROUND, float(e[1]) - 100.0), Vector2(2.4, 118.0), Kit.F.TOP, LINE, 0.42)
	k.mark(Kit.K.STRIPE, Vector3(1240.0, GROUND, -168.0), Vector2(330.0, 2.6), Kit.F.TOP, LINE, 0.36)      # 길과 야드를 가르는 줄. 리프트에 닿기 전에 끊긴다
	for e in [[300.0, -100.0, 88.0], [1180.0, -210.0, 74.0], [2860.0, -260.0, 78.0], [3440.0, -170.0, 86.0], [4230.0, -150.0, 91.0]]:      # 바퀴 자국
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(13.0, 300.0), Kit.F.TOP, Color(0.030, 0.030, 0.030), 0.45, Vector4.ZERO, float(e[2]))
	for e in [[1700.0, -238.0, 26.0, 20.0], [1880.0, -226.0, 40.0, 24.0], [560.0, -260.0, 34.0, 18.0], [2330.0, -236.0, 44.0, 24.0], [2210.0, -160.0, 26.0, 12.0], [3574.0, -300.0, 40.0, 20.0], [3180.0, -230.0, 30.0, 16.0]]:      # 차에서 새어 고인 기름
		k.mark(Kit.K.OIL, Vector3(float(e[0]), GROUND - 0.7, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.018, 0.018, 0.018), 0.8)
	for e in [[812.0, -120.0, 96.0, 18.0], [2520.0, -300.0, 110.0, 30.0], [3806.0, -210.0, 92.0, 22.0], [4150.0, -330.0, 120.0, 34.0]]:      # 고인 물
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.024, 0.024, 0.024), 0.6)
	k.mark(Kit.K.RUN, Vector3(214.0, TOP + 118.0, HALL), Vector2(26.0, 60.0), Kit.F.WALL, Color(0.040, 0.040, 0.040), 0.7, Vector4(5.0, 0.5, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(4640.0, 330.0, -16.0), Vector2(22.0, 64.0), Kit.F.WALL, Color(0.045, 0.045, 0.045), 0.6, Vector4(6.0, 0.4, 0.0, 0.0))

# ── 빛 ───────────────────────────────────────────────────────

func _lights() -> void:
	k.zone = "near"
	# 조명탑. 등 넷 가운데 셋이 켜져 있다
	y.lamp(HEAD + Vector3(31.0, -12.0, 15.0), Vector3(1800.0, GROUND, -200.0), 2600.0, {"group": G.KEY, "shine": 14.0})
	y.lamp(HEAD + Vector3(31.0, 17.0, 15.0), Vector3(2300.0, GROUND, -150.0), 1700.0, {"group": G.KEY, "inner": 18.0, "outer": 36.0, "shine": 14.0})
	y.lamp(HEAD + Vector3(-31.0, -12.0, 15.0), Vector3(620.0, 560.0, -250.0), 1000.0, {"group": G.BACK, "inner": 20.0, "outer": 44.0, "shine": 12.0})
	y.lamp(HEAD + Vector3(-31.0, 17.0, 15.0), Vector3(980.0, GROUND, -60.0), 0.0)
	# 장갑차를 비추는 삼각대 등과, 기중기의 팔 끝에 매단 작업등
	st.tripod_lamp(WORK.x, WORK.y, WORK.z, Vector3(2320.0, 500.0, -230.0), {"power": 2600.0, "group": G.WORK, "col": y.WHITE, "glass": y.WHITE, "tint": y.ASH * 0.7})
	st.rod(TIP + Vector3(-10.0, 6.0, 8.0), TIP + Vector3(-10.0, 32.0, 14.0), 1.2, y.ASH * 1.2)
	y.lamp(TIP + Vector3(-10.0, 44.0, 16.0), Vector3(3680.0, GROUND, -150.0), 2400.0, {"group": G.CRANE, "inner": 30.0, "outer": 58.0, "shine": 13.0})
	st.rod(Vector3(3112.0, 470.0, TIP.z + 26.0), Vector3(3112.0, 436.0, TIP.z + 26.0), 1.6, y.ASH * 1.2)      # 윗몸의 뒤쪽에 달린 등. 비계가 선 쪽을 비춘다
	y.lamp(Vector3(3108.0, 428.0, TIP.z + 28.0), Vector3(2820.0, GROUND, -130.0), 1500.0, {"group": G.CRANE, "size": Vector2(12.0, 8.0), "inner": 28.0, "outer": 56.0, "shine": 9.0})
	# 열린 칸에 남은 등
	k.zone = "back"
	k.card(-480.0)
	k.block(Vector3(430.0, 418.0, -486.0), Vector3(560.0, 424.0, -476.0), Kit.M.PAINT, y.iron(1.2))
	st.lens(Vector3(495.0, 426.0, -481.0), Vector3(60.0, 0.0, 0.0), Vector3(0.0, 0.0, 3.4), Vector3(0.0, 1.0, -0.15), 46.0, {"group": G.SHOP, "col": y.WHITE, "glass": y.WHITE, "shine": 1.6, "inner": 60.0, "outer": 84.0})
	k.uncard()
	k.zone = "near"
	st.skylight(0.0, WIDE, 400.0, 0.34, {"group": G.SKY})
	st.fill(-160.0, WIDE + 160.0, 60.0, 0.46, {"group": G.FILL})
