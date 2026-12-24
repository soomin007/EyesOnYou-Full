extends RefCounted

# 격리 병동(2막). 두 병동 사이의 높은 빛마당에 지붕을 얹어 복도로 쓰던 곳이다. 왼쪽 접수대에서 시작해 병실들을 지나 오른쪽 끝의 불 켜진 방까지 간다.
# 병실마다 배기 덕트가 따로 있어 옆방의 공기와 섞이지 않는다. 요원이 밟고 다니는 위쪽의 발판이 그 덕트의 등이다. 그래서 발판이 다섯 토막으로 끊겨 있다.
# 첫 방에는 유리관 침상 넷이 가지런히 비어 있다. 오른쪽으로 갈수록 문에 봉인 띠가 늘고 명판을 떼어 낸 자국이 남는다. 떼어 낸 명판은 버리지 않고 출구 옆의 손수레에 차곡차곡 쌓아 두었다.
#
# 빛은 한 화면에 하나씩만 주인이다. 왼쪽은 마당의 투광등이 천창으로 비껴 들어 회벽에 창살 무늬를 눕히고, 오른쪽으로 가면 천창이 막혀 어두워지다가,
# 끝의 한 방에서 진료등 하나가 새어 나온다. 복도에 켜진 등은 없다.
#     python tools/bake/bake.py shoot ward_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view ward_0 <그림.jpg> --cam "640,440;1680,440;2720,440;3760,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const WardParts: GDScript = preload("res://tools/bake/parts/Ward.gd")

const ROOM: String = "ward_0"
const LEFT: float = -320.0          # 짓는 양 끝
const RIGHT: float = 4780.0
const GROUND: float = 600.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const SIDE: float = 40.0            # 왼쪽 벽의 안쪽 면
const BACK: float = -170.0          # 복도 벽의 앞면
const REAR: float = BACK - 20.0     # 그 벽의 뒷면
const ROOF: float = -104.0          # 지붕의 아랫면. 필터함의 윗면에서 뛰어도 닿지 않는다
const DADO: float = 452.0           # 타일이 끝나는 높이
const HEAD: float = 466.0           # 관찰창의 윗변
const SILL: float = 582.0           # 관찰창의 아랫변
const DESK := Rect2(150.0, HEAD, 254.0, 100.0)       # 접수 창구
const ROW := Rect2(548.0, HEAD, 572.0, SILL - HEAD)       # 유리관 침상 넷이 놓인 방
const VEIL := Rect2(1290.0, HEAD, 190.0, SILL - HEAD)     # 커튼을 친 방
const IRON := Rect2(2200.0, HEAD, 400.0, SILL - HEAD)     # 쇠침대가 놓인 방
const LAST := Rect2(3420.0, HEAD, 420.0, SILL - HEAD)     # 불이 켜진 방
const SKIES: Array[Rect2] = [Rect2(356.0, -152.0, 208.0, 130.0), Rect2(1566.0, -152.0, 104.0, 130.0)]      # 막히지 않은 천창(x, z, 너비, 깊이). 둘째는 반을 막았다
const HIGH: Dictionary = {236.0: "open", 936.0: "shut", 2316.0: "shut", 2870.0: "plate", 3244.0: "plate", 3530.0: "shut", 3986.0: "plate"}      # 위층의 창(왼쪽 끝의 x: 모습)
const SUN := Vector3(0.38, 1.0, -0.31)      # 마당의 투광등이 천창으로 드는 쪽

# 빛 묶음(비트)
enum G { SUN = 1, ROW = 2, VEIL = 4, FILL = 8, DOOR = 16, LOW = 32, IRON = 64, LAST = 128, DESK = 256 }

var k: RefCounted = null
var p: RefCounted = null
var w: RefCounted = null
var map: Dictionary = MapData.room("route_ward", 0)
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.LOW, "fog_lights": 0,
		"fog": 0.00042, "fog_g": 0.42, "amb": Vector4(0.0040, 0.0047, 0.0043, 0.026),
		"fog_tint": Vector4(0.90, 1.0, 0.95, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 1.4, "spp": 72, "together": 0.005},
		"near": {"scale": 1.63, "spp": 72},
		"low": {"scale": 1.0, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}

func beams() -> Array:
	var out: Array = []
	for e in [["sky1", SKIES[0], 0.0012, 26.0], ["sky2", SKIES[1], 0.0011, 18.0]]:
		var r: Rect2 = e[1]
		var top := Vector3(r.get_center().x, ROOF, r.get_center().y)
		out.append({"name": str(e[0]), "from": top, "to": top + SUN * 330.0, "wide": float(e[3]), "fog_lights": G.SUN, "fog": float(e[2]), "behind": BACK - 1.0, "stop": BACK, "soft": [60.0, 60.0, 60.0], "order": [[-150.0, 0.5], [-92.0, 0.5]]})
	return out

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	w = WardParts.new(kit)
	D = w.decks(map)
	k.zone = "near"
	_shell()
	_cells()
	_doors()
	_ducts()
	_decks()
	_exit()
	_below()
	_wear()
	_lights()

# ── 방의 껍데기 ─────────────────────────────────────────────

func _shell() -> void:
	floor_ = k.mass(Vector3(LEFT, GROUND, BACK - 2.0), Vector3(RIGHT, GROUND + 26.0, EDGE), {"sides": "t", "look": "floor"})
	k.block(Vector3(LEFT, GROUND, BACK - 2.0), Vector3(RIGHT, GROUND + 7.0, EDGE), Kit.M.TILE, w.vinyl())
	k.block(Vector3(LEFT, GROUND + 6.0, BACK - 2.0), Vector3(RIGHT, GROUND + 26.0, EDGE - 1.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.62, "b": Vector4(228.0, 400.0, 0.7, 0.6), "wear": 0.5, "r": 0.8})
	w.lip(LEFT, RIGHT, GROUND - 0.15, 3.0, EDGE + 0.25, 0.14)
	k.close()
	var gaps: Array = [DESK, ROW, VEIL, IRON, LAST]
	for x in HIGH:
		gaps.append(Rect2(float(x), 186.0, 92.0, 110.0))
	var wall: int = w.clad(LEFT, RIGHT, ROOF - 34.0, GROUND + 8.0, BACK, DADO, gaps)
	k.reopen(wall)      # 구역 숫자를 덧칠해 지운 네모. 새 칠이 둘레보다 조금 밝다
	k.block(Vector3(3736.0, 176.0, BACK - 2.0), Vector3(3878.0, 342.0, BACK + 0.2), Kit.M.PLAIN, {"tint": WardParts.LIME * 1.13, "b": Vector4(0.0, 0.92, 0.0, 0.0), "r": 0.0, "takes": true})
	k.close()
	for x in HIGH:
		w.high_window(wall, Rect2(float(x), 186.0, 92.0, 110.0), BACK, str(HIGH[x]))
	w.opening(wall, DESK, BACK, [232.0, 318.0])
	w.opening(wall, ROW, BACK, [690.0, 838.0, 984.0])
	w.opening(wall, VEIL, BACK, [1388.0])
	w.opening(wall, IRON, BACK, [2338.0, 2470.0])
	w.opening(wall, LAST, BACK, [3562.0, 3706.0])
	# 왼쪽 벽과 들어온 문
	k.mass(Vector3(LEFT, ROOF - 4.0, BACK), Vector3(SIDE, GROUND, -30.0), {"sides": "r"})
	k.block(Vector3(LEFT, ROOF - 4.0, BACK), Vector3(SIDE, DADO, -30.0), Kit.M.PLAIN, w.limed(0.94))
	k.block(Vector3(LEFT, DADO, BACK), Vector3(SIDE, GROUND, -30.0), Kit.M.TILE, w.glazed(0.94))
	k.block(Vector3(LEFT, DADO - 1.0, BACK), Vector3(SIDE + 1.0, DADO + 5.0, -30.0), Kit.M.PLAIN, {"tint": WardParts.BAND, "takes": false})
	k.close()
	k.solid(Vector3(SIDE, GROUND - 94.0, -132.0), Vector3(SIDE + 4.0, GROUND, -78.0), Kit.M.PAINT, {"tint": WardParts.TRIM, "wear": 0.1, "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(SIDE + 4.0, GROUND - 88.0, -127.0), Vector3(SIDE + 6.0, GROUND - 2.0, -83.0), Kit.M.PAINT, {"tint": WardParts.LEAF, "wear": 0.1, "r": 0.4}, {"sides": "r"})
	w.roof(LEFT, RIGHT, ROOF, BACK, EDGE, SKIES, [4, 2])

# ── 창 너머의 방들 ──────────────────────────────────────────

func _cells() -> void:
	k.zone = "mid"
	# 접수실. 빈 차트 선반과 책상 밑으로 밀어 넣은 의자 둘
	w.cell(130.0, 424.0, GROUND, REAR, -304.0, {"floor": floor_, "tone": 0.8})
	_chart_shelf(176.0, 372.0, 478.0, -304.0)
	for x in [236.0, 310.0]:
		k.card(-222.0)
		k.block(Vector3(float(x) - 9.0, GROUND - 42.0, -224.0), Vector3(float(x) + 9.0, GROUND - 24.0, -221.0), Kit.M.PLAIN, {"tint": Color(0.026, 0.034, 0.030), "r": 2.4, "takes": false})
		k.uncard()
	# 유리관 침상 넷. 뒤의 젖빛 유리벽으로 마당의 빛이 배어든다
	w.cell(520.0, 1150.0, GROUND, REAR, -400.0, {"floor": floor_, "rear": false})
	_milk(520.0, 1150.0, -400.0, [636.0, 752.0, 858.0, 972.0, 1070.0])
	for i in 4:
		w.tube_bed(574.0 + 136.0 * float(i), GROUND, -312.0)
	# 커튼을 친 방. 침대 하나가 커튼 앞에 놓여 있다
	w.cell(1268.0, 1504.0, GROUND, REAR, -392.0, {"floor": floor_})
	w.curtain(1270.0, 1502.0, GROUND - 74.0, GROUND, -368.0, GROUND - 186.0, [[1276.0, 1498.0, "drawn"]])
	w.iron_bed(1346.0, GROUND, -296.0, {"made": true})
	# 쇠침대 셋이 접혀 있는 방
	w.cell(2170.0, 2630.0, GROUND, REAR, -404.0, {"floor": floor_, "holes": Rect2(-298.0, 424.0, 46.0, 38.0)})
	w.iron_bed(2228.0, GROUND, -316.0)
	w.iron_bed(2370.0, GROUND, -316.0)
	w.iron_bed(2510.0, GROUND, -316.0)
	w.curtain(2190.0, 2342.0, GROUND - 74.0, GROUND, -352.0, GROUND - 186.0, [[2318.0, 2336.0, "tied"]])
	w.curtain(2352.0, 2612.0, GROUND - 74.0, GROUND, -352.0, GROUND - 186.0, [[2458.0, 2477.0, "tied"], [2588.0, 2606.0, "tied"]])
	# 불이 켜진 방. 유리관이 열려 있고 의자 하나가 그 옆에 놓여 있다
	w.cell(3390.0, 3868.0, GROUND, REAR, -404.0, {"floor": floor_})
	w.tube_bed(3546.0, GROUND, -316.0, {"open": true, "shine": 0.10})
	_tray(3600.0, 3700.0, -316.0)
	_chair(3752.0, -306.0)
	w.curtain(3404.0, 3530.0, GROUND - 74.0, GROUND, -356.0, GROUND - 186.0, [[3412.0, 3434.0, "tied"]])
	w.exam_lamp(Vector3(3664.0, 506.0, -338.0), Vector3(-0.06, 0.92, 0.36), 95.0, GROUND - 186.0, {"group": G.LAST, "inner": 40.0, "outer": 74.0})
	k.zone = "near"

# 젖빛 유리벽. 마당의 투광등이 밖에서 비춘다. seams 는 세로 살의 x 들이다.
func _milk(x0: float, x1: float, z: float, seams: Array) -> void:
	var at: Array = [x0] + seams + [x1]
	for i in at.size() - 1:
		k.block(Vector3(float(at[i]) + 2.0, GROUND - 180.0, z), Vector3(float(at[i + 1]) - 2.0, GROUND - 13.0, z + 1.0), Kit.M.PLAIN, {"tint": WardParts.LINEN * 1.2 * [1.0, 0.94, 1.04, 0.97, 1.02, 0.95][i % 6], "b": Vector4(0.0, 0.86, 0.0, 0.0), "r": 0.1, "takes": false})
	k.card(z + 3.0)
	for x in seams:
		p.plate(Vector3(float(x) - 2.4, GROUND - 180.0, z), Vector3(float(x) + 2.4, GROUND, z + 4.0), WardParts.TRIM, 0.1)
	p.plate(Vector3(x0, GROUND - 14.0, z), Vector3(x1, GROUND, z + 4.0), WardParts.TRIM, 0.1)
	k.uncard()

# 차트를 꽂던 선반. 칸마다 비어 있고 한 칸에만 서류철이 가지런히 남아 있다.
func _chart_shelf(x0: float, x1: float, y0: float, z: float) -> void:
	k.card(z + 18.0)
	k.block(Vector3(x0, y0, z), Vector3(x1, GROUND - 8.0, z + 3.0), Kit.M.PLAIN, {"tint": WardParts.ENAMEL * 0.30, "takes": false})
	for i in 8:
		var x: float = lerpf(x0, x1, float(i) / 7.0)
		k.block(Vector3(x - 1.0, y0, z), Vector3(x + 1.0, GROUND - 8.0, z + 18.0), Kit.M.PLAIN, {"tint": WardParts.ENAMEL * 0.62, "takes": false})
	for j in 5:
		var y: float = lerpf(y0, GROUND - 9.0, float(j) / 4.0)
		k.block(Vector3(x0 - 1.0, y - 1.0, z), Vector3(x1 + 1.0, y + 1.0, z + 18.0), Kit.M.PLAIN, {"tint": WardParts.ENAMEL * 0.62, "takes": false})
	for i in 7:
		var q: float = x0 + (x1 - x0) / 7.0 * 5.0 + 3.0 + 3.2 * float(i)
		k.block(Vector3(q, y0 + 32.0, z + 3.0), Vector3(q + 2.5, y0 + 57.0, z + 16.0), Kit.M.PLAIN, {"tint": WardParts.LINEN * (0.62 if i % 3 == 0 else 0.72), "takes": false})
	k.uncard()

# 유리관에서 빼낸 침상. 홑청이 깔려 있고 끝에 담요가 개어져 있다.
func _tray(x0: float, x1: float, z: float) -> void:
	var y: float = GROUND - 36.0 + 6.3
	k.card(z + 8.0)
	k.block(Vector3(x0, y + 3.4, z - 9.6), Vector3(x1, y + 5.4, z + 9.6), Kit.M.PAINT, {"tint": WardParts.ENAMEL * 0.6, "wear": 0.05, "r": 0.6})
	k.block(Vector3(x0, y, z - 9.0), Vector3(x1 - 1.0, y + 3.4, z + 9.0), Kit.M.PLAIN, {"tint": WardParts.LINEN * 0.40, "r": 1.3, "takes": false})
	for j in 3:
		k.block(Vector3(x1 - 25.0, y - 2.6 - 2.6 * float(j), z - 7.6), Vector3(x1 - 5.0, y - 0.1 - 2.6 * float(j), z + 7.6), Kit.M.PLAIN, {"tint": Color(0.118, 0.158, 0.140) * (1.0 + 0.12 * float(j)), "r": 1.1, "takes": false})
	w.post(x1 - 9.0, y + 5.0, GROUND - 4.0, z, 1.3, WardParts.TRIM * 1.1, Kit.M.PAINT, {"wear": 0.1})
	w.disc(Vector3(x1 - 9.0, GROUND - 2.9, z), 2.9, 1.1, Kit.M.RUBBER, {"tint": Parts.BLACK})
	k.uncard()

# 침상 옆의 의자 하나. 침상 쪽을 보고 있다.
func _chair(x: float, z: float) -> void:
	k.card(z + 6.0)
	for e in [[-6.4, 0.0], [6.4, 17.0]]:
		for q in [-6.0, 6.0]:
			w.post(x + float(e[0]), GROUND - 15.0 - float(e[1]), GROUND - 0.7, z + float(q), 0.9, WardParts.ENAMEL * 0.7, Kit.M.PAINT, {"wear": 0.05})
	k.block(Vector3(x - 7.6, GROUND - 16.6, z - 7.0), Vector3(x + 7.6, GROUND - 14.6, z + 7.0), Kit.M.PLAIN, {"tint": Color(0.090, 0.112, 0.101), "r": 0.8, "takes": false})
	k.block(Vector3(x + 5.6, GROUND - 32.6, z - 7.0), Vector3(x + 7.4, GROUND - 22.0, z + 7.0), Kit.M.PLAIN, {"tint": Color(0.090, 0.112, 0.101), "r": 0.8, "takes": false})
	k.uncard()

# ── 문과 벽에 붙은 것 ────────────────────────────────────────

func _doors() -> void:
	# 접수 창구의 판. 장부 하나와 종 하나가 반듯하게 놓여 있다
	k.solid(Vector3(DESK.position.x - 8.0, DESK.end.y - 4.0, REAR - 14.0), Vector3(DESK.end.x + 8.0, DESK.end.y + 1.0, BACK + 14.0), Kit.M.PLAIN, {"tint": Color(0.120, 0.140, 0.130), "r": 1.0, "b": Vector4(0.0, 0.0, 0.0, 0.0), "takes": false}, {"sides": "t"})
	k.card(BACK + 6.0)
	k.block(Vector3(196.0, DESK.end.y - 7.4, BACK - 8.0), Vector3(222.0, DESK.end.y - 4.0, BACK + 9.0), Kit.M.PLAIN, {"tint": Color(0.060, 0.092, 0.078), "r": 0.5, "takes": false})
	k.put(Kit.S.BALL, Vector3(352.0, DESK.end.y - 5.0, BACK + 3.0), Vector3(4.4, 4.0, 4.4), Kit.M.STEEL, {"tint": Color(0.30, 0.31, 0.29)})
	k.uncard()
	w.door(476.0, GROUND, BACK)
	w.door(1205.0, GROUND, BACK, {"flip": true})
	w.door(1610.0, GROUND, BACK, {"seals": 1})
	w.door(2139.0, GROUND, BACK, {"seals": 1, "plate": false, "flip": true})
	w.door(2690.0, GROUND, BACK, {"seals": 2, "plate": false})
	w.door(3255.0, GROUND, BACK, {"seals": 2, "plate": false})
	w.door(3900.0, GROUND, BACK, {"plate": false, "lit": 2.4, "group": G.LAST})
	w.door(4090.0, GROUND, BACK, {"seals": 3, "plate": false})
	for e in [[1666.0, 1908.0], [2742.0, 3204.0], [3298.0, 3408.0], [3950.0, 4040.0]]:
		w.handrail(float(e[0]), float(e[1]), GROUND - 28.0, BACK)
	# 레버의 함에서 잠긴 문까지 벽을 타고 가는 전선관
	k.card(BACK + 3.0)
	p.conduit(Vector3(2079.0, 441.0, BACK + 3.4), Vector3(2814.0, 441.0, BACK + 3.4), 1.7)
	p.plate(Vector3(2812.0, 430.0, BACK), Vector3(2846.0, 482.0, BACK + 11.0), WardParts.TRIM * 1.5, 0.1)
	p.plate(Vector3(2815.0, 433.0, BACK + 10.0), Vector3(2843.0, 479.0, BACK + 12.2), WardParts.TRIM * 1.9, 0.1)
	k.uncard()
	w.clock(Vector3(3142.0, 494.0, BACK), 11.0, 4.0, 12.0)
	# 떼어 낸 명판을 쌓아 둔 손수레
	_cart(4176.0, 4236.0, -132.0)

func _cart(x0: float, x1: float, z: float) -> void:
	k.card(z + 10.0)
	for x in [x0 + 2.0, x1 - 2.0]:
		for q in [-11.0, 11.0]:
			w.post(float(x), GROUND - 34.0, GROUND - 5.0, z + float(q), 1.0, WardParts.ENAMEL * 0.6, Kit.M.PAINT, {"wear": 0.05})
			w.disc(Vector3(float(x), GROUND - 2.7, z + float(q)), 2.7, 1.0, Kit.M.RUBBER, {"tint": Parts.BLACK})
	for y in [GROUND - 28.0, GROUND - 11.0]:
		k.block(Vector3(x0, float(y), z - 12.0), Vector3(x1, float(y) + 1.6, z + 12.0), Kit.M.PAINT, {"tint": WardParts.ENAMEL * 0.5, "wear": 0.05, "r": 0.5})
	for i in 3:
		for j in [7, 7, 4][i]:
			k.block(Vector3(x0 + 5.0 + 18.0 * float(i), GROUND - 30.0 - 1.7 * float(j), z - 5.0), Vector3(x0 + 20.0 + 18.0 * float(i), GROUND - 28.5 - 1.7 * float(j), z + 5.0), Kit.M.PLAIN, {"tint": WardParts.LINEN * (0.80 if j % 2 == 0 else 0.62), "r": 0.2, "takes": false})
	k.uncard()

# ── 배기 덕트 ───────────────────────────────────────────────

func _ducts() -> void:
	w.exhaust(D[1].x, D[2].y, D[1].z, BACK, {"arms": [872.0, 1046.0], "rings": [928.0, 998.0]})
	w.exhaust(D[3].x, D[3].y, D[3].z, BACK, {"arms": [1282.0, 1480.0], "rings": [1322.0, 1440.0]})
	w.exhaust(D[4].x, D[4].y, D[4].z, BACK, {"arms": [1664.0, 1850.0], "rings": [1732.0, 1808.0]})
	w.exhaust(D[5].x, D[5].y, D[5].z, BACK, {"arms": [2112.0, 2250.0], "rings": [2168.0], "body": [2086.0, D[5].y - 5.0]})
	w.exhaust(D[6].x, D[6].y, D[6].z, BACK, {"arms": [2426.0, 2616.0], "rings": [2494.0, 2560.0]})
	k.card(-24.0)
	for x in [2014.0, 2062.0]:      # 잠긴 문의 콘크리트 턱에 얹힌 받침
		p.plate(Vector3(float(x) - 5.0, D[5].z + 6.0, -58.0), Vector3(float(x) + 5.0, 427.0, -24.0), WardParts.TRIM * 1.2, 0.2)
	k.uncard()
	w.riser(1094.0, 20.0, ROOF - 2.0, D[1].z, BACK, -62.0, {"rings": [126.0, 246.0, 352.0]})
	w.riser(1380.0, 20.0, ROOF - 2.0, D[3].z, BACK, -62.0, {"rings": [100.0, 290.0, 380.0]})
	w.riser(2238.0, 18.0, ROOF - 2.0, D[5].z, BACK, -62.0, {"rings": [148.0, 268.0, 384.0]})
	w.riser(2452.0, 24.0, ROOF - 2.0, D[6].z, BACK, -62.0, {"rings": [110.0, 222.0, 340.0]})
	# 셋째 덕트는 떼어 냈다. 벽에는 막음판만 남았다
	k.card(BACK + 3.0)
	p.bolted(Vector3(1776.0, 392.0, BACK + 1.6), Vector2(27.0, 18.0), 1.8, WardParts.TRIM * 1.5, Vector2(13.0, 12.0))
	k.uncard()
	w.filter_house(D[12].x, D[12].y, D[12].z, BACK, {"arms": [1352.0, 1410.0]})

# ── 나머지 발판 ─────────────────────────────────────────────

func _decks() -> void:
	# 덕트로 오르는 두 단. 병실의 공기를 처음 거르는 함이다
	w.exhaust(D[0].x, D[0].y, D[0].z, BACK, {"arms": [778.0, 824.0], "arm": 9.0, "tie": 88.0, "deep": 36.0, "tint": WardParts.ENAMEL * 0.62})
	w.exhaust(D[8].x, D[8].y, D[8].z, BACK, {"arms": [2998.0, 3044.0], "arm": 9.0, "tie": 104.0, "deep": 36.0, "tint": WardParts.ENAMEL * 0.62})
	w.arm_deck(D[7].x, D[7].y, D[7].z, [D[7].x + 34.0, D[7].y - 30.0], BACK, -70.0, 66.0)
	w.pod(D[9].x, D[9].y, D[9].z, GROUND)
	w.pod(D[11].x, D[11].y, D[11].z, GROUND, {"pad": false})
	# 잠긴 문 앞을 가로막아 세운 좁은 대
	var a: float = D[10].x
	var b: float = D[10].y
	var y: float = D[10].z
	w._deck(a, b, y, -4.2, 6.4, {"solid": true})
	k.card(4.0)
	for x in [a + 8.0, b - 8.0]:
		w.post(float(x), y + 6.0, GROUND - 1.0, 1.0, 1.7, WardParts.DEEP * 1.3)
		p.plate(Vector3(float(x) - 5.0, GROUND - 1.8, -4.0), Vector3(float(x) + 5.0, GROUND, 6.0), WardParts.DEEP * 1.3, 0.4)
	w.rod(Vector3(a + 8.0, y + 34.0, 1.0), Vector3(b - 8.0, y + 34.0, 1.0), 1.3, WardParts.DEEP * 1.2)
	k.uncard()

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = floor_
	dev.mount(map, ROOM, BACK, Kit.M.PLAIN, w.limed(0.80), ["sealed"])
	# 끝 벽의 아래쪽에도 타일이 이어진다. 문의 자리만 비운다
	var at: Vector2 = Devices.exit_at(map)
	k.reopen(k.masses.size() - 1)
	for c in w._cells(at.x - 62.0, RIGHT, DADO, GROUND, [Rect2(at.x - 40.0, GROUND - 170.0, 80.0, 170.0)]):
		k.block(Vector3(c.position.x, c.position.y, -30.0), Vector3(c.end.x, c.end.y, -15.7), Kit.M.TILE, w.glazed(0.86))
	k.close()
	dev.mount(map, ROOM, BACK, Kit.M.CONCRETE, {"tint": Parts.CONC * 0.66, "b": Vector4(78.0, 58.0, 0.9, 0.7), "wear": 0.6, "r": 1.2, "takes": true}, ["exit"])
	placed = dev.place(map, ROOM)

# ── 바닥 밑 ────────────────────────────────────────────────

func _below() -> void:
	k.zone = "low"
	w.drains(LEFT, RIGHT, GROUND + 26.0, EDGE, [298.0, 742.0, 1388.0, 2398.0, 3610.0])
	for e in [[1010.0, 16.0], [2960.0, 22.0]]:
		w.bulb(Vector3(float(e[0]), GROUND + 34.0, -30.0), 3.2, float(e[1]), {"group": G.LOW, "col": WardParts.WHITE, "glass": WardParts.TUBE, "shine": 1.6})
	k.rect_light(Vector3(2200.0, 340.0, 760.0), Vector3(2700.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), WardParts.WHITE, 0.22, 70.0, 89.0, G.LOW)
	k.zone = "near"

# ── 때와 글자 ───────────────────────────────────────────────

func _wear() -> void:
	const INK := Color(0.048, 0.094, 0.076)
	for e in [["n1", 432.0], ["n2", 1249.0], ["n3", 1566.0]]:
		k.letters(str(e[0]), Vector3(float(e[1]), GROUND - 62.0, BACK), 24.0, Kit.F.WALL, INK, 0.9)
	# 빛마당의 구역 숫자. 오른쪽의 것은 덧칠해 지웠다
	k.letters("zone", Vector3(1186.0, 300.0, BACK), 128.0, Kit.F.WALL, Color(0.150, 0.196, 0.174), 0.8)
	const GRIME := Color(0.090, 0.098, 0.088)
	for e in [[1628.0, -20.0, 26.0, 150.0], [2076.0, 60.0, 14.0, 120.0], [2980.0, 40.0, 30.0, 170.0], [3308.0, 70.0, 12.0, 110.0], [4010.0, 50.0, 24.0, 150.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + float(e[3]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, GRIME, 0.5, Vector4(7.0, 0.0, 0.0, 0.0))

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	# 천창으로 드는 마당의 투광등
	w.ray(Vector3(960.0, ROOF, -86.0), SUN, 2.0, 22.0, 22.0, G.SUN)
	# 젖빛 유리벽에서 배어드는 빛
	k.rect_light(Vector3(835.0, 506.0, -394.0), Vector3(306.0, 0.0, 0.0), Vector3(0.0, 74.0, 0.0), Vector3(0.0, 0.28, 0.96), WardParts.WHITE, 0.38, 62.0, 89.0, G.ROW)
	k.rect_light(Vector3(835.0, 428.0, -366.0), Vector3(312.0, 0.0, 0.0), Vector3(0.0, 0.0, 8.0), Vector3(0.0, 0.86, -0.50).normalized(), WardParts.WHITE, 14.0, 30.0, 52.0, G.ROW)      # 유리판 자체를 밝히는 몫
	# 커튼 너머에서 드는 빛. 커튼의 윗부분을 쓸어내린다
	k.rect_light(Vector3(1386.0, 512.0, -334.0), Vector3(104.0, 0.0, 0.0), Vector3(0.0, 44.0, 0.0), Vector3(-0.30, 0.10, -0.94).normalized(), WardParts.WHITE, 0.42, 50.0, 80.0, G.VEIL)
	k.rect_light(Vector3(1386.0, 520.0, -362.0), Vector3(104.0, 0.0, 0.0), Vector3(0.0, 50.0, 0.0), Vector3(0.0, 0.30, 0.95).normalized(), WardParts.WHITE, 0.10, 62.0, 89.0, G.VEIL)      # 커튼을 지나 방으로 번진 빛
	# 쇠침대 방의 높은 창으로 든 빛 한 조각
	w.ray(Vector3(2392.0, 590.0, -300.0), Vector3(700.0, 460.0, -75.0), 3.0, 9.0, 8.0, G.IRON, 841.0)
	# 불 켜진 방의 천장으로 번진 빛
	k.rect_light(Vector3(3630.0, GROUND - 184.0, -300.0), Vector3(180.0, 0.0, 0.0), Vector3(0.0, 0.0, 70.0), Vector3(0.0, 1.0, 0.12).normalized(), WardParts.WHITE, 1.15, 66.0, 88.0, G.LAST)
	k.rect_light(Vector3(277.0, GROUND - 180.0, -250.0), Vector3(110.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, 1.0, 0.0), WardParts.WHITE, 1.3, 66.0, 88.0, G.DESK)
	k.rect_light(Vector3(2400.0, GROUND - 180.0, -290.0), Vector3(200.0, 0.0, 0.0), Vector3(0.0, 0.0, 60.0), Vector3(0.0, 1.0, -0.2).normalized(), WardParts.WHITE, 0.20, 66.0, 88.0, G.IRON)
	# 천창에 비친 하늘빛. 천창 둘레의 벽 위쪽만 부옇게 밝힌다
	for i in 2:
		var g: Rect2 = SKIES[i]
		k.rect_light(Vector3(g.get_center().x, ROOF + 2.0, g.get_center().y), Vector3(g.size.x * 0.5, 0.0, 0.0), Vector3(0.0, 0.0, g.size.y * 0.5), Vector3(0.0, 1.0, -0.15).normalized(), WardParts.WHITE, 1.2, 70.0, 88.0, G.SUN)
	for e in [[-200.0, 1100.0, 0.17], [1100.0, 2100.0, 0.15], [2100.0, 3300.0, 0.138], [3300.0, 4640.0, 0.145]]:      # 화면 쪽에서 드는 아주 약한 빛. 오른쪽으로 갈수록 여리다
		w.fill(float(e[0]), float(e[1]), 150.0, float(e[2]), {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
