extends RefCounted

# 격리 병동(2막). 두 병동 사이의 높은 빛마당에 지붕을 얹어 복도로 쓰던 곳이다. 왼쪽 접수대에서 시작해 병실들을 지나 오른쪽 끝의 불 켜진 방까지 간다.
# 병실마다 배기 덕트가 따로 있어 옆방의 공기와 섞이지 않는다. 요원이 밟고 다니는 위쪽의 발판이 그 덕트의 등이다. 그래서 발판이 다섯 토막으로 끊겨 있다.
# 첫 방에는 유리관 침상 넷이 가지런히 비어 있다. 오른쪽으로 갈수록 문에 봉인 띠가 늘고 명판을 떼어 낸 자국이 남는다. 떼어 낸 명판은 버리지 않고 출구 옆의 손수레에 차곡차곡 쌓아 두었다.
# 가운데에는 병동을 돌리던 방들이 있다. 처치실에는 불 꺼진 무영등이 수술대를 굽어보고, 세탁실에는 크기가 다른 세탁기 셋이 서 있고, 천장의 레일에 빨래 자루가 그대로 걸려 있다.
# 그다음은 배식구가 난 복도다. 식판을 나르던 수레가 서 있고, 벽에는 누가 날짜를 세며 그은 금이 남아 있다.
#
# 빛은 한 화면에 하나씩만 주인이다. 왼쪽은 마당의 투광등이 천창으로 비껴 들어 회벽에 창살 무늬를 눕히고, 오른쪽으로 가면 천창이 막혀 어두워진다.
# 처치실은 뒤의 젖빛 유리가 무영등과 수술대를 검게 떠올리고, 세탁실은 높은 창으로 든 빛 한 조각이 세탁기 앞에 떨어지고, 배식 복도에서 천창이 한 번 더 열린다.
# 끝의 한 방에서 진료등 하나가 새어 나온다. 복도에 켜진 등은 없다.
#     python tools/bake/bake.py shoot ward_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view ward_0 <그림.jpg> --cam "640,440;1680,440;2720,440;3720,440;4900,440;5880,440;6760,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const WardParts: GDScript = preload("res://tools/bake/parts/Ward.gd")

const ROOM: String = "ward_0"
const LEFT: float = -320.0          # 짓는 양 끝
const RIGHT: float = 7780.0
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
const CURE := Rect2(3560.0, HEAD, 520.0, SILL - HEAD)     # 처치실
const WASH := Rect2(4716.0, HEAD, 600.0, SILL - HEAD)     # 세탁실
const HATCH := Rect2(5764.0, 488.0, 152.0, 58.0)          # 배식구
const LAST := Rect2(6420.0, HEAD, 420.0, SILL - HEAD)     # 불이 켜진 방
const SKIES: Array[Rect2] = [Rect2(356.0, -152.0, 208.0, 130.0), Rect2(1566.0, -152.0, 104.0, 130.0), Rect2(5548.0, -152.0, 156.0, 130.0)]      # 막히지 않은 천창(x, z, 너비, 깊이). 둘째는 반을 막았다
const HIGH: Dictionary = {236.0: "open", 936.0: "shut", 2316.0: "shut", 2870.0: "plate", 3360.0: "shut", 3796.0: "plate", 4268.0: "open", 4540.0: "plate", 5150.0: "shut", 5474.0: "shut", 5930.0: "open", 6244.0: "plate", 6530.0: "shut", 6986.0: "plate"}      # 위층의 창(왼쪽 끝의 x: 모습)
const SUN := Vector3(0.38, 1.0, -0.31)      # 마당의 투광등이 천창으로 드는 쪽

# 빛 묶음(비트)
enum G { SUN = 1, ROW = 2, VEIL = 4, FILL = 8, DOOR = 16, LOW = 32, IRON = 64, LAST = 128, DESK = 256, CURE = 512, WASH = 1024, MEAL = 2048 }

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
		"near": {"scale": 1.12, "spp": 72},
		"low": {"scale": 1.0, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}

func beams() -> Array:
	var out: Array = []
	for e in [["sky1", SKIES[0], 0.0012, 26.0], ["sky2", SKIES[1], 0.0011, 18.0], ["sky3", SKIES[2], 0.0011, 22.0]]:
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
	var gaps: Array = [DESK, ROW, VEIL, IRON, CURE, WASH, HATCH, LAST]
	for x in HIGH:
		gaps.append(Rect2(float(x), 186.0, 92.0, 110.0))
	var wall: int = w.clad(LEFT, RIGHT, ROOF - 34.0, GROUND + 8.0, BACK, DADO, gaps)
	for x in HIGH:
		w.high_window(wall, Rect2(float(x), 186.0, 92.0, 110.0), BACK, str(HIGH[x]))
	w.opening(wall, DESK, BACK, [232.0, 318.0])
	w.opening(wall, ROW, BACK, [690.0, 838.0, 984.0])
	w.opening(wall, VEIL, BACK, [1388.0])
	w.opening(wall, IRON, BACK, [2338.0, 2470.0])
	w.opening(wall, CURE, BACK, [3704.0, 3934.0])
	w.opening(wall, WASH, BACK, [4902.0, 5068.0, 5206.0])
	w.opening(wall, HATCH, BACK, [])
	w.opening(wall, LAST, BACK, [6562.0, 6706.0])
	# 왼쪽 벽과 들어온 문
	k.mass(Vector3(LEFT, ROOF - 4.0, BACK), Vector3(SIDE, GROUND, -30.0), {"sides": "r"})
	k.block(Vector3(LEFT, ROOF - 4.0, BACK), Vector3(SIDE, DADO, -30.0), Kit.M.PLAIN, w.limed(0.94))
	k.block(Vector3(LEFT, DADO, BACK), Vector3(SIDE, GROUND, -30.0), Kit.M.TILE, w.glazed(0.94))
	k.block(Vector3(LEFT, DADO - 1.0, BACK), Vector3(SIDE + 1.0, DADO + 5.0, -30.0), Kit.M.PLAIN, {"tint": WardParts.BAND, "takes": false})
	k.close()
	k.solid(Vector3(SIDE, GROUND - 94.0, -132.0), Vector3(SIDE + 4.0, GROUND, -78.0), Kit.M.PAINT, {"tint": WardParts.TRIM, "wear": 0.1, "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(SIDE + 4.0, GROUND - 88.0, -127.0), Vector3(SIDE + 6.0, GROUND - 2.0, -83.0), Kit.M.PAINT, {"tint": WardParts.LEAF, "wear": 0.1, "r": 0.4}, {"sides": "r"})
	w.roof(LEFT, RIGHT, ROOF, BACK, EDGE, SKIES, [4, 2, 5])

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
	_cure()
	_laundry()
	_kitchen()
	# 불이 켜진 방. 유리관이 열려 있고 의자 하나가 그 옆에 놓여 있다
	w.cell(6390.0, 6868.0, GROUND, REAR, -404.0, {"floor": floor_})
	w.tube_bed(6546.0, GROUND, -316.0, {"open": true, "shine": 0.10})
	_tray(6600.0, 6700.0, -316.0)
	_chair(6752.0, -306.0)
	w.curtain(6404.0, 6530.0, GROUND - 74.0, GROUND, -356.0, GROUND - 186.0, [[6412.0, 6434.0, "tied"]])
	w.exam_lamp(Vector3(6664.0, 506.0, -338.0), Vector3(-0.06, 0.92, 0.36), 95.0, GROUND - 186.0, {"group": G.LAST, "inner": 40.0, "outer": 74.0})
	k.zone = "near"

# 처치실. 뒤의 젖빛 유리 앞에 수술대와 무영등이 검은 모양으로 서 있다. 무영등은 꺼져 있다.
func _cure() -> void:
	w.cell(3530.0, 4110.0, GROUND, REAR, -424.0, {"floor": floor_, "rear": false})
	_milk(3530.0, 4110.0, -424.0, [3626.0, 3768.0, 3862.0, 4008.0])
	_table(3764.0, -322.0)
	_shadowless(Vector3(3806.0, 503.0, -330.0), Vector3(0.10, 0.97, 0.22), 23.0, 3850.0)
	_shadowless(Vector3(3884.0, 520.0, -326.0), Vector3(-0.46, 0.86, 0.20), 14.0, 3916.0)
	_drip(3728.0, -306.0)
	_trolley(3890.0, 3926.0, -300.0)
	_chart_shelf(4024.0, 4096.0, 524.0, -400.0, false)
	w.curtain(3546.0, 3690.0, GROUND - 74.0, GROUND, -372.0, GROUND - 186.0, [[3560.0, 3585.0, "tied"]])

# 세탁실. 크기가 다른 세탁기 셋 가운데 큰 것의 문이 열려 있다. 천장의 레일에는 빨래 자루가 걸린 채로 있다.
func _laundry() -> void:
	w.cell(4686.0, 5346.0, GROUND, REAR, -404.0, {"floor": floor_, "holes": Rect2(-298.0, 424.0, 46.0, 38.0)})
	_washer(4732.0, 50.0, 52.0, -330.0, false)
	_washer(4792.0, 70.0, 68.0, -330.0, true)
	_washer(4874.0, 46.0, 46.0, -330.0, false)
	k.card(-330.0)
	w.run([Vector3(4757.0, 548.0, -372.0), Vector3(4757.0, 494.0, -372.0), Vector3(4980.0, 494.0, -372.0), Vector3(4980.0, 414.0, -372.0)], 3.4, {"tint": WardParts.ENAMEL * 0.30, "wear": 0.1})
	k.uncard()
	# 빨래를 개던 상과 개어 둔 홑청
	k.card(-300.0)
	k.block(Vector3(5082.0, GROUND - 30.0, -330.0), Vector3(5194.0, GROUND - 27.0, -294.0), Kit.M.PLAIN, {"tint": WardParts.ENAMEL * 0.52, "r": 0.6, "takes": false})
	for x in [5087.0, 5189.0]:
		for z in [-326.0, -298.0]:
			w.post(float(x), GROUND - 27.0, GROUND - 1.0, float(z), 1.2, WardParts.ENAMEL * 0.42, Kit.M.PAINT, {"wear": 0.1})
	for e in [[5090.0, 5], [5117.0, 8], [5161.0, 3]]:
		for j in int(e[1]):
			var x: float = float(e[0]) + 1.2 * float((j * 5) % 3 - 1)
			k.block(Vector3(x, GROUND - 32.4 - 2.6 * float(j), -324.0), Vector3(x + 23.0, GROUND - 30.0 - 2.6 * float(j), -301.0), Kit.M.PLAIN, {"tint": WardParts.LINEN * (0.62 + 0.07 * float((j * 7) % 4)), "r": 1.1, "takes": false})
	k.uncard()
	# 빨래 자루가 걸린 레일
	k.card(-352.0)
	k.bar(Kit.S.CHANNEL, Vector3(4692.0, 482.0, -356.0), Vector3(5340.0, 482.0, -356.0), 2.6, 1.8, Kit.M.PAINT, {"tint": WardParts.ENAMEL * 0.44, "wear": 0.1, "a": Vector4(0.8, 0.0, 0.0, 0.0)})
	for x in [4712.0, 4946.0, 5108.0, 5326.0]:
		w.dull(Vector3(float(x), GROUND - 186.0, -356.0), Vector3(float(x), 481.0, -356.0), 0.9)
	k.uncard()
	for e in [[4972.0, 41.0, 12.0], [5005.0, 36.0, 10.5], [5222.0, 44.0, 12.5], [5262.0, 34.0, 10.0], [5289.0, 40.0, 11.5]]:
		_sack(float(e[0]), 486.0, -350.0, float(e[1]), float(e[2]))
	_basket(5226.0, 5286.0, -296.0)

# 배식구 너머의 주방. 선반에 식판이 쌓여 있다.
func _kitchen() -> void:
	w.cell(5736.0, 5944.0, GROUND, REAR, -300.0, {"floor": floor_, "tone": 0.8})
	k.card(-276.0)
	for y in [506.0, 527.0, 549.0]:
		k.block(Vector3(5752.0, float(y), -298.0), Vector3(5930.0, float(y) + 1.8, -270.0), Kit.M.PLAIN, {"tint": WardParts.ENAMEL * 0.50, "takes": false})
	for e in [[5760.0, 506.0, 5], [5806.0, 506.0, 3], [5882.0, 506.0, 6], [5776.0, 527.0, 6], [5822.0, 527.0, 7], [5758.0, 549.0, 7], [5848.0, 549.0, 4], [5890.0, 549.0, 6]]:
		_trays(float(e[0]), float(e[1]), -296.0, -274.0, int(e[2]))
	k.uncard()

# 쌓아 둔 식판 한 무더기. y 는 놓인 자리의 윗면이다.
func _trays(x: float, y: float, z0: float, z1: float, n: int) -> void:
	for j in n:
		var q: float = x + 0.9 * float((j * 5) % 3 - 1)
		k.block(Vector3(q, y - 1.5 - 1.9 * float(j), z0), Vector3(q + 33.0, y - 0.3 - 1.9 * float(j), z1), Kit.M.PLAIN, {"tint": WardParts.LINEN * (0.52 if j % 2 == 0 else 0.40), "r": 0.5, "takes": false})

# 수술대. 가운데 기둥 하나가 세 토막으로 나뉜 판을 받친다. 머리 쪽 토막이 조금 들려 있다.
func _table(x: float, z: float) -> void:
	var iron: Color = WardParts.ENAMEL * 0.42
	const PAD := Color(0.030, 0.038, 0.035)
	k.card(z + 8.0)
	k.block(Vector3(x + 20.0, GROUND - 5.0, z - 10.0), Vector3(x + 62.0, GROUND - 0.5, z + 10.0), Kit.M.PAINT, {"tint": iron, "wear": 0.05, "r": 1.6})
	k.block(Vector3(x + 33.0, GROUND - 25.0, z - 6.0), Vector3(x + 49.0, GROUND - 4.0, z + 6.0), Kit.M.PAINT, {"tint": iron * 1.2, "wear": 0.05, "r": 1.0})
	k.block(Vector3(x + 18.0, GROUND - 29.0, z - 9.0), Vector3(x + 72.0, GROUND - 25.0, z + 9.0), Kit.M.PAINT, {"tint": iron, "wear": 0.05, "r": 0.8})
	k.block(Vector3(x + 19.0, GROUND - 34.0, z - 9.0), Vector3(x + 52.0, GROUND - 29.0, z + 9.0), Kit.M.PLAIN, {"tint": PAD, "r": 1.6, "takes": false})
	k.block(Vector3(x + 53.0, GROUND - 34.0, z - 9.0), Vector3(x + 78.0, GROUND - 29.0, z + 9.0), Kit.M.PLAIN, {"tint": PAD, "r": 1.6, "takes": false})
	k.put(Kit.S.BOX, Vector3(x + 10.0, GROUND - 34.6, z), Vector3(10.0, 2.4, 8.0), Kit.M.PLAIN, {"tint": PAD, "rot": Vector3(0.0, 0.0, 18.0), "r": 1.4, "takes": false})
	w.bar(Vector3(x + 40.0, GROUND - 31.0, z + 8.0), Vector3(x + 40.0, GROUND - 31.0, z + 27.0), 4.4, 1.4, PAD, Kit.M.PLAIN, {"takes": false})      # 옆으로 뻗은 팔 받침
	k.uncard()

# 불 꺼진 무영등. 접시에 박힌 등알이 모두 어둡다. px 는 팔이 천장에 달린 x 다.
func _shadowless(at: Vector3, dir: Vector3, r: float, px: float) -> void:
	var d: Vector3 = dir.normalized()
	var a: Vector3 = Vector3.RIGHT
	var b: Vector3 = d.cross(a).normalized()
	var iron: Color = WardParts.ENAMEL * 0.34
	k.card(at.z)
	k.bar(Kit.S.CYL, at - d * 6.8, at - d * 0.4, r, r, Kit.M.PAINT, {"tint": iron, "wear": 0.05, "r": 1.6})
	k.bar(Kit.S.CYL, at - d * 11.0, at - d * 6.2, r * 0.55, r * 0.55, Kit.M.PAINT, {"tint": iron * 0.9, "wear": 0.05, "r": 1.4})
	for i in 7:
		var u: float = TAU * float(i) / 6.0
		var c: Vector3 = at + (a * cos(u) + b * sin(u)) * (r * 0.64 if i < 6 else 0.0)
		k.bar(Kit.S.CYL, c - d * 0.6, c + d * 0.5, r * 0.22, r * 0.22, Kit.M.PLAIN, {"tint": Color(0.020, 0.024, 0.023), "takes": false})
	var hold: Vector3 = at - d * 11.0
	var knee := Vector3(px, hold.y - 13.0, hold.z - 3.0)
	w.rod(hold, knee, 1.9, iron, Kit.M.PAINT, {"wear": 0.05})
	w.rod(knee, Vector3(px, GROUND - 186.0, knee.z), 2.1, iron, Kit.M.PAINT, {"wear": 0.05})
	k.put(Kit.S.BALL, knee, Vector3(3.4, 3.4, 3.4), Kit.M.PAINT, {"tint": iron, "wear": 0.05})
	k.uncard()

# 링거대. 빈 자루 하나가 걸려 있고 줄이 늘어져 있다.
func _drip(x: float, z: float, tone: float = 1.0) -> void:
	var iron: Color = WardParts.ENAMEL * 0.52 * tone
	k.card(z + 4.0)
	w.post(x, GROUND - 66.0, GROUND - 3.0, z, 0.9, iron, Kit.M.PAINT, {"wear": 0.05})
	w.rod(Vector3(x - 6.0, GROUND - 65.0, z), Vector3(x + 6.0, GROUND - 65.0, z), 0.8, iron, Kit.M.PAINT, {"wear": 0.05})
	for q in [-7.5, 7.5]:
		w.rod(Vector3(x, GROUND - 4.6, z), Vector3(x + float(q), GROUND - 2.4, z + float(q) * 0.5), 0.9, iron * 0.9, Kit.M.PAINT, {"wear": 0.05})
		w.disc(Vector3(x + float(q), GROUND - 1.8, z + float(q) * 0.5), 1.8, 0.8, Kit.M.RUBBER, {"tint": Parts.BLACK})
	k.block(Vector3(x + 2.8, GROUND - 63.0, z - 1.0), Vector3(x + 10.0, GROUND - 50.0, z + 1.0), Kit.M.PLAIN, {"tint": WardParts.LINEN * 0.52 * tone, "r": 0.9, "takes": false})
	w.run([Vector3(x + 6.4, GROUND - 50.0, z), Vector3(x + 7.4, GROUND - 32.0, z), Vector3(x + 3.0, GROUND - 24.0, z)], 0.45, {"mat": Kit.M.PLAIN, "tint": WardParts.LINEN * 0.36, "bend": 1.0})
	k.uncard()

# 기구를 얹던 두 단짜리 밀차
func _trolley(x0: float, x1: float, z: float) -> void:
	k.card(z + 8.0)
	for x in [x0 + 1.6, x1 - 1.6]:
		for q in [-8.0, 8.0]:
			w.post(float(x), GROUND - 32.0, GROUND - 4.4, z + float(q), 0.9, WardParts.ENAMEL * 0.55, Kit.M.PAINT, {"wear": 0.05})
			w.disc(Vector3(float(x), GROUND - 2.3, z + float(q)), 2.3, 0.9, Kit.M.RUBBER, {"tint": Parts.BLACK})
	for y in [GROUND - 28.0, GROUND - 11.0]:
		k.block(Vector3(x0, float(y), z - 9.0), Vector3(x1, float(y) + 1.4, z + 9.0), Kit.M.PAINT, {"tint": WardParts.ENAMEL * 0.48, "wear": 0.05, "r": 0.5})
	k.block(Vector3(x0 + 5.0, GROUND - 31.4, z - 5.0), Vector3(x0 + 20.0, GROUND - 28.0, z + 5.0), Kit.M.STEEL, {"tint": Color(0.16, 0.17, 0.165), "r": 1.0})
	k.uncard()

# 앞에서 빨래를 넣는 큰 세탁기. 둥근 문이 가운데 있고 그 위에 조작판이 있다. open 이면 문이 옆으로 젖혀져 속의 통이 보인다.
func _washer(x: float, wide: float, tall: float, z: float, open: bool) -> void:
	var iron: Color = WardParts.ENAMEL * 0.50
	var front: float = z + 20.0
	var at := Vector3(x + wide * 0.5, GROUND - tall * 0.45, front)
	var r: float = wide * 0.33
	k.solid(Vector3(x, GROUND - tall, z - 22.0), Vector3(x + wide, GROUND - 2.0, front), Kit.M.PAINT, {"tint": iron, "wear": 0.08, "r": 1.2, "takes": true}, {"sides": "tlr"})
	k.card(front + 1.6)
	k.block(Vector3(x + 3.0, GROUND - tall + 3.0, front - 1.0), Vector3(x + wide - 3.0, GROUND - tall + 9.0, front + 1.2), Kit.M.PLAIN, {"tint": WardParts.TRIM * 1.3, "r": 0.5, "takes": false})
	for q in [0.70, 0.82]:
		w.disc(Vector3(x + wide * float(q), GROUND - tall + 6.0, front + 1.6), 1.5, 0.7, Kit.M.PLAIN, {"tint": WardParts.LINEN * 0.55, "takes": false})
	w.disc(at + Vector3(0.0, 0.0, 0.8), r + 3.0, 1.0, Kit.M.STEEL, {"tint": Color(0.19, 0.20, 0.195)})
	w.disc(at + Vector3(0.0, 0.0, 1.6), r, 0.9, Kit.M.PLAIN, {"tint": Color(0.010, 0.013, 0.012), "takes": false})
	if open:
		k.put(Kit.S.TUBE, at + Vector3(0.0, 0.0, 2.2), Vector3(r * 0.82, 0.5, r * 0.82), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.10, 0.11, 0.105), "a": Vector4(0.8, 0.0, 0.0, 0.0)})
		k.put(Kit.S.BALL, at + Vector3(-r * 0.05, r * 0.52, 2.0), Vector3(r * 0.58, r * 0.30, 4.0), Kit.M.PLAIN, {"tint": WardParts.LINEN * 0.70, "takes": false})
		k.put(Kit.S.TAPER, at + Vector3(-r * 0.02, r * 0.98, 3.4), Vector3(r * 0.50, r * 0.50, 2.4), Kit.M.PLAIN, {"tint": WardParts.LINEN * 0.66, "a": Vector4(1.0, 0.44, 0.0, 0.5), "r": 1.6, "takes": false})      # 꺼내다 만 홑청
		k.put(Kit.S.CYL, Vector3(at.x - r - 4.0, at.y, front + r * 0.86), Vector3(r + 1.6, 1.8, r + 1.6), Kit.M.STEEL, {"rot": Vector3(90.0, 76.0, 0.0), "tint": Color(0.19, 0.20, 0.195)})
	else:
		w.rod(at + Vector3(r * 0.86, -4.0, 3.4), at + Vector3(r * 0.86, 4.0, 3.4), 1.1, Color(0.24, 0.26, 0.25), Kit.M.STEEL)
	k.uncard()

# 레일의 고리에 걸린 빨래 자루. 목을 끈으로 죄었고 아래가 불룩하다. y 는 레일의 밑이다.
func _sack(x: float, y: float, z: float, long_: float, r: float) -> void:
	var cloth: Color = WardParts.LINEN * 0.50
	k.card(z + 4.0)
	w.dull(Vector3(x, y - 2.0, z), Vector3(x, y + 9.0, z), 0.8)
	k.put(Kit.S.TAPER, Vector3(x, y + 9.0 + long_ * 0.30, z), Vector3(r, long_ * 0.30, r * 0.72), Kit.M.PLAIN, {"tint": cloth, "a": Vector4(0.24, 1.0, 0.0, 0.5), "r": 1.6, "takes": false})
	k.put(Kit.S.BALL, Vector3(x, y + 9.0 + long_ * 0.62, z), Vector3(r * 1.04, long_ * 0.38, r * 0.80), Kit.M.PLAIN, {"tint": cloth * 0.94, "takes": false})
	k.block(Vector3(x - 3.4, y + 9.4, z - 3.0), Vector3(x + 3.4, y + 11.8, z + 3.4), Kit.M.PLAIN, {"tint": WardParts.TRIM * 0.9, "r": 0.8, "takes": false})
	k.uncard()

# 바퀴 달린 천 바구니. 빨랫감이 위로 넘친다.
func _basket(x0: float, x1: float, z: float) -> void:
	k.card(z + 8.0)
	for x in [x0 + 5.0, x1 - 5.0]:
		for q in [-9.0, 9.0]:
			w.disc(Vector3(float(x), GROUND - 2.6, z + float(q)), 2.6, 1.0, Kit.M.RUBBER, {"tint": Parts.BLACK})
	k.put(Kit.S.TAPER, Vector3((x0 + x1) * 0.5, GROUND - 17.0, z), Vector3((x1 - x0) * 0.5, 12.0, 13.0), Kit.M.PLAIN, {"tint": Color(0.118, 0.158, 0.140) * 0.8, "a": Vector4(1.0, 0.86, 0.0, 0.6), "r": 1.6, "takes": false})
	w.rod(Vector3(x0 + 0.5, GROUND - 29.0, z + 12.0), Vector3(x1 - 0.5, GROUND - 29.0, z + 12.0), 1.0, WardParts.ENAMEL * 0.55, Kit.M.PAINT, {"wear": 0.05})
	for e in [[14.0, 9.0, 4.4], [31.0, 12.0, 6.0], [46.0, 8.0, 3.6]]:
		k.put(Kit.S.BALL, Vector3(x0 + float(e[0]), GROUND - 29.0, z), Vector3(float(e[1]), float(e[2]), 9.0), Kit.M.PLAIN, {"tint": WardParts.LINEN * 0.66, "takes": false})
	k.uncard()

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
func _chart_shelf(x0: float, x1: float, y0: float, z: float, filed: bool = true) -> void:
	k.card(z + 18.0)
	k.block(Vector3(x0, y0, z), Vector3(x1, GROUND - 8.0, z + 3.0), Kit.M.PLAIN, {"tint": WardParts.ENAMEL * 0.30, "takes": false})
	for i in 8:
		var x: float = lerpf(x0, x1, float(i) / 7.0)
		k.block(Vector3(x - 1.0, y0, z), Vector3(x + 1.0, GROUND - 8.0, z + 18.0), Kit.M.PLAIN, {"tint": WardParts.ENAMEL * 0.62, "takes": false})
	for j in 5:
		var y: float = lerpf(y0, GROUND - 9.0, float(j) / 4.0)
		k.block(Vector3(x0 - 1.0, y - 1.0, z), Vector3(x1 + 1.0, y + 1.0, z + 18.0), Kit.M.PLAIN, {"tint": WardParts.ENAMEL * 0.62, "takes": false})
	for i in 7 if filed else 0:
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
	w.door(3262.0, GROUND, BACK, {"plate": false, "flip": true})      # 침대가 드나들던 처치실의 두 짝 문
	w.door(3321.0, GROUND, BACK, {"plate": false})
	w.door(4186.0, GROUND, BACK, {"seals": 2, "plate": false})
	w.door(4470.0, GROUND, BACK, {"plate": false, "flip": true})
	w.door(5404.0, GROUND, BACK, {"seals": 1, "plate": false})
	w.door(6255.0, GROUND, BACK, {"seals": 2, "plate": false})
	w.door(6900.0, GROUND, BACK, {"plate": false, "lit": 2.4, "group": G.LAST})
	w.door(7090.0, GROUND, BACK, {"seals": 3, "plate": false})
	for e in [[1666.0, 1908.0], [2742.0, 3204.0], [4228.0, 4424.0], [5450.0, 5716.0], [6298.0, 6408.0], [6950.0, 7040.0]]:
		w.handrail(float(e[0]), float(e[1]), GROUND - 28.0, BACK)
	# 레버의 함에서 잠긴 문까지 벽을 타고 가는 전선관
	k.card(BACK + 3.0)
	p.conduit(Vector3(2079.0, 441.0, BACK + 3.4), Vector3(2814.0, 441.0, BACK + 3.4), 1.7)
	p.plate(Vector3(2812.0, 430.0, BACK), Vector3(2846.0, 482.0, BACK + 11.0), WardParts.TRIM * 1.5, 0.1)
	p.plate(Vector3(2815.0, 433.0, BACK + 10.0), Vector3(2843.0, 479.0, BACK + 12.2), WardParts.TRIM * 1.9, 0.1)
	k.uncard()
	w.clock(Vector3(3142.0, 494.0, BACK), 11.0, 4.0, 12.0)
	# 떼어 낸 명판을 쌓아 둔 손수레
	_cart(7176.0, 7236.0, -132.0)
	_wheelchair(4322.0, -136.0)
	# 배식구의 턱. 내놓은 식판이 그대로 쌓여 있다
	k.solid(Vector3(HATCH.position.x - 8.0, HATCH.end.y - 3.0, REAR - 10.0), Vector3(HATCH.end.x + 8.0, HATCH.end.y + 1.0, BACK + 18.0), Kit.M.PLAIN, {"tint": Color(0.120, 0.140, 0.130), "r": 1.0, "b": Vector4(0.0, 0.0, 0.0, 0.0), "takes": false}, {"sides": "t"})
	k.card(BACK + 10.0)
	_trays(HATCH.position.x + 12.0, HATCH.end.y - 3.0, BACK - 12.0, BACK + 13.0, 9)
	_trays(HATCH.position.x + 52.0, HATCH.end.y - 3.0, BACK - 12.0, BACK + 13.0, 4)
	k.uncard()
	# 복도로 내다 놓은 침대와 링거대
	w.iron_bed(6004.0, GROUND, -136.0, {"tone": 1.3, "flip": true})
	_drip(5982.0, -140.0, 1.7)
	_days(6106.0, 536.0)

# 벽에 그은 금. 하루에 하나씩, 다섯마다 비스듬히 하나를 그어 묶었다. 마지막 묶음은 셋에서 멈췄다.
func _days(x: float, y: float) -> void:
	var d: RandomNumberGenerator = w.dice(Vector3(x, y, 3.0))
	k.card(BACK + 0.6)
	for j in 3:
		for i in [4, 4, 2][j]:
			var at: float = x + 25.0 * float(i) + 3.0 * float(j)
			var top: float = y + 17.0 * float(j) + d.randf_range(-1.2, 1.2)
			var n: int = 3 if j == 2 and i == 1 else 4
			for q in n:
				k.put(Kit.S.BOX, Vector3(at + 4.4 * float(q), top, BACK + 0.2), Vector3(0.55, 5.4 + d.randf_range(-0.8, 0.8), 0.15), Kit.M.PLAIN, {"tint": WardParts.TRIM * 0.7, "rot": Vector3(0.0, 0.0, d.randf_range(-6.0, 6.0)), "takes": false})
			if n == 4:
				k.put(Kit.S.BOX, Vector3(at + 6.6, top, BACK + 0.3), Vector3(0.55, 9.6, 0.15), Kit.M.PLAIN, {"tint": WardParts.TRIM * 0.7, "rot": Vector3(0.0, 0.0, 62.0 + d.randf_range(-5.0, 5.0)), "takes": false})
	k.uncard()

# 벽에 붙여 세워 둔 휠체어. 오른쪽을 보고 있다.
func _wheelchair(x: float, z: float) -> void:
	var iron: Color = WardParts.ENAMEL * 0.95
	k.card(z + 8.0)
	for q in [-8.0, 8.0]:
		k.put(Kit.S.TUBE, Vector3(x, GROUND - 9.6, z + float(q)), Vector3(9.6, 0.8, 9.6), Kit.M.RUBBER, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BLACK, "a": Vector4(1.5, 0.0, 0.0, 0.0)})
		w.disc(Vector3(x, GROUND - 9.6, z + float(q)), 1.6, 1.0, Kit.M.PAINT, {"tint": iron})
		for u in 4:
			var a: float = PI * float(u) / 4.0 + 0.2
			w.rod(Vector3(x + 8.4 * cos(a), GROUND - 9.6 + 8.4 * sin(a), z + float(q)), Vector3(x - 8.4 * cos(a), GROUND - 9.6 - 8.4 * sin(a), z + float(q)), 0.35, iron)
		w.disc(Vector3(x + 17.0, GROUND - 3.0, z + float(q)), 3.0, 0.9, Kit.M.RUBBER, {"tint": Parts.BLACK})
		w.post(x - 5.0, GROUND - 36.0, GROUND - 12.0, z + float(q), 0.9, iron)
		w.post(x + 14.0, GROUND - 24.0, GROUND - 5.0, z + float(q), 0.8, iron)
		w.rod(Vector3(x - 5.0, GROUND - 24.6, z + float(q)), Vector3(x + 13.0, GROUND - 24.6, z + float(q)), 0.9, iron)
		w.rod(Vector3(x - 5.0, GROUND - 36.0, z + float(q)), Vector3(x - 11.0, GROUND - 37.0, z + float(q)), 1.0, Parts.BLACK, Kit.M.RUBBER)
		w.rod(Vector3(x + 14.0, GROUND - 15.0, z + float(q)), Vector3(x + 20.0, GROUND - 5.0, z + float(q)), 0.8, iron)
	k.block(Vector3(x - 5.0, GROUND - 17.4, z - 8.0), Vector3(x + 14.0, GROUND - 15.2, z + 8.0), Kit.M.PLAIN, {"tint": Color(0.086, 0.112, 0.100), "r": 0.8, "takes": false})
	k.block(Vector3(x - 6.2, GROUND - 34.0, z - 8.0), Vector3(x - 4.4, GROUND - 17.0, z + 8.0), Kit.M.PLAIN, {"tint": Color(0.086, 0.112, 0.100), "r": 0.8, "takes": false})
	k.block(Vector3(x + 17.0, GROUND - 5.4, z - 7.0), Vector3(x + 25.0, GROUND - 4.2, z + 7.0), Kit.M.PAINT, {"tint": iron * 0.8, "r": 0.4})
	k.uncard()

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
	w.exhaust(D[14].x, D[14].y, D[14].z, BACK, {"arms": [3530.0, 3744.0], "rings": [3590.0, 3672.0]})
	w.exhaust(D[15].x, D[15].y, D[15].z, BACK, {"arms": [3922.0, 4108.0], "rings": [4042.0]})
	w.exhaust(D[17].x, D[17].y, D[17].z, BACK, {"arms": [4752.0, 4968.0], "rings": [4836.0, 4900.0]})
	w.exhaust(D[18].x, D[18].y, D[18].z, BACK, {"arms": [5140.0, 5330.0], "rings": [5196.0, 5272.0]})
	k.card(-24.0)
	for x in [2014.0, 2062.0]:      # 잠긴 문의 콘크리트 턱에 얹힌 받침
		p.plate(Vector3(float(x) - 5.0, D[5].z + 6.0, -58.0), Vector3(float(x) + 5.0, 427.0, -24.0), WardParts.TRIM * 1.2, 0.2)
	k.uncard()
	w.riser(1094.0, 20.0, ROOF - 2.0, D[1].z, BACK, -62.0, {"rings": [126.0, 246.0, 352.0]})
	w.riser(1380.0, 20.0, ROOF - 2.0, D[3].z, BACK, -62.0, {"rings": [100.0, 290.0, 380.0]})
	w.riser(2238.0, 18.0, ROOF - 2.0, D[5].z, BACK, -62.0, {"rings": [148.0, 268.0, 384.0]})
	w.riser(2452.0, 24.0, ROOF - 2.0, D[6].z, BACK, -62.0, {"rings": [110.0, 222.0, 340.0]})
	w.riser(3706.0, 20.0, ROOF - 2.0, D[14].z, BACK, -62.0, {"rings": [84.0, 236.0, 368.0]})
	w.riser(3972.0, 24.0, ROOF - 2.0, D[15].z, BACK, -62.0, {"rings": [132.0, 312.0]})
	w.riser(4796.0, 18.0, ROOF - 2.0, D[17].z, BACK, -62.0, {"rings": [62.0, 196.0, 344.0]})
	w.riser(5292.0, 22.0, ROOF - 2.0, D[18].z, BACK, -62.0, {"rings": [118.0, 260.0, 380.0]})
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
	w.exhaust(D[13].x, D[13].y, D[13].z, BACK, {"arms": [3398.0, 3444.0], "arm": 9.0, "tie": 104.0, "deep": 36.0, "tint": WardParts.ENAMEL * 0.62})
	w.exhaust(D[16].x, D[16].y, D[16].z, BACK, {"arms": [4640.0, 4684.0], "arm": 9.0, "tie": 92.0, "deep": 36.0, "tint": WardParts.ENAMEL * 0.62})
	_meal_cart(D[19].x, D[19].y, D[19].z)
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

# 식판을 나르던 수레. 윗판을 밟는다. 네 기둥 사이의 선반마다 식판이 꽂혀 있고, 오른쪽에 미는 손잡이가 있다.
func _meal_cart(x0: float, x1: float, y: float) -> void:
	const Z0: float = -58.0
	const Z1: float = 6.4
	var was: int = k._p.size()
	w._deck(x0, x1, y, Z0, Z1, {"solid": true})
	for z in [Z0 + 7.0, Z1 - 9.0]:
		for x in [x0 + 8.0, x1 - 8.0]:
			w.post(float(x), y + 6.0, GROUND - 6.0, float(z), 1.7, WardParts.DEEP * 1.3)
			w.disc(Vector3(float(x), GROUND - 3.6, float(z)), 3.6, 1.5, Kit.M.RUBBER, {"tint": Parts.BLACK})
	k.block(Vector3(x0 + 9.0, y + 6.0, Z0 + 5.0), Vector3(x1 - 9.0, GROUND - 9.0, Z0 + 7.0), Kit.M.PLAIN, {"tint": WardParts.ENAMEL * 0.16, "takes": false})
	for j in 4:
		var at: float = y + 19.0 + 11.2 * float(j)
		k.block(Vector3(x0 + 8.0, at, Z0 + 6.0), Vector3(x1 - 8.0, at + 1.6, Z1 - 9.0), Kit.M.PAINT, {"tint": WardParts.ENAMEL * 0.40, "wear": 0.1, "r": 0.4})
		for i in 3:
			if (i + j * 2) % 5 != 3:      # 두 자리는 비어 있다
				_trays(x0 + 11.0 + 33.4 * float(i), at, Z0 + 12.0, Z1 - 11.0, [2, 1, 3, 2][(i * 2 + j) % 4])
	for z in [Z0 + 9.0, Z1 - 11.0]:
		w.rod(Vector3(x1 - 8.0, y + 13.0, float(z)), Vector3(x1 + 3.0, y + 13.0, float(z)), 1.1, WardParts.DEEP * 1.3)
	w.rod(Vector3(x1 + 3.0, y + 13.0, Z0 + 8.0), Vector3(x1 + 3.0, y + 13.0, Z1 - 10.0), 1.4, WardParts.DEEP * 1.4)
	w.settle(was)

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
	w.drains(LEFT, RIGHT, GROUND + 26.0, EDGE, [298.0, 742.0, 1388.0, 2398.0, 3790.0, 4840.0, 5250.0, 6610.0])
	for e in [[1010.0, 16.0], [2960.0, 22.0], [4420.0, 17.0], [6180.0, 20.0]]:
		w.bulb(Vector3(float(e[0]), GROUND + 34.0, -30.0), 3.2, float(e[1]), {"group": G.LOW, "col": WardParts.WHITE, "glass": WardParts.TUBE, "shine": 1.6})
	k.rect_light(Vector3(3700.0, 340.0, 760.0), Vector3(4200.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), WardParts.WHITE, 0.22, 70.0, 89.0, G.LOW)
	k.zone = "near"

# ── 때와 글자 ───────────────────────────────────────────────

func _wear() -> void:
	const INK := Color(0.048, 0.094, 0.076)
	for e in [["n1", 432.0], ["n2", 1249.0], ["n3", 1566.0]]:
		k.letters(str(e[0]), Vector3(float(e[1]), GROUND - 62.0, BACK), 24.0, Kit.F.WALL, INK, 0.9)
	for e in [["cure", 3456.0], ["wash", 4532.0], ["meal", 5722.0]]:
		k.letters(str(e[0]), Vector3(float(e[1]), GROUND - 62.0, BACK), 17.0, Kit.F.WALL, INK, 0.9)
	# 빛마당의 구역 숫자
	k.letters("zone", Vector3(1186.0, 300.0, BACK), 128.0, Kit.F.WALL, Color(0.150, 0.196, 0.174), 0.8)
	const GRIME := Color(0.090, 0.098, 0.088)
	for e in [[1628.0, -20.0, 26.0, 150.0], [2076.0, 60.0, 14.0, 120.0], [2980.0, 40.0, 30.0, 170.0], [3486.0, 60.0, 18.0, 130.0], [4150.0, 80.0, 12.0, 100.0], [4414.0, 30.0, 28.0, 170.0], [5060.0, 50.0, 16.0, 140.0], [5640.0, 70.0, 22.0, 120.0], [6308.0, 70.0, 12.0, 110.0], [7010.0, 50.0, 24.0, 150.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + float(e[3]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, GRIME, 0.5, Vector4(7.0, 0.0, 0.0, 0.0))

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	# 천창으로 드는 마당의 투광등
	w.ray(Vector3(960.0, ROOF, -86.0), SUN, 2.0, 22.0, 22.0, G.SUN)
	w.ray(Vector3(5626.0, ROOF, -86.0), SUN, 1.7, 22.0, 6.0, G.SUN)      # 배식 복도에 한 번 더 열린 천창
	# 젖빛 유리벽에서 배어드는 빛
	k.rect_light(Vector3(835.0, 506.0, -394.0), Vector3(306.0, 0.0, 0.0), Vector3(0.0, 74.0, 0.0), Vector3(0.0, 0.28, 0.96), WardParts.WHITE, 0.38, 62.0, 89.0, G.ROW)
	k.rect_light(Vector3(835.0, 428.0, -366.0), Vector3(312.0, 0.0, 0.0), Vector3(0.0, 0.0, 8.0), Vector3(0.0, 0.86, -0.50).normalized(), WardParts.WHITE, 14.0, 30.0, 52.0, G.ROW)      # 유리판 자체를 밝히는 몫
	# 커튼 너머에서 드는 빛. 커튼의 윗부분을 쓸어내린다
	k.rect_light(Vector3(1386.0, 512.0, -334.0), Vector3(104.0, 0.0, 0.0), Vector3(0.0, 44.0, 0.0), Vector3(-0.30, 0.10, -0.94).normalized(), WardParts.WHITE, 0.42, 50.0, 80.0, G.VEIL)
	k.rect_light(Vector3(1386.0, 520.0, -362.0), Vector3(104.0, 0.0, 0.0), Vector3(0.0, 50.0, 0.0), Vector3(0.0, 0.30, 0.95).normalized(), WardParts.WHITE, 0.10, 62.0, 89.0, G.VEIL)      # 커튼을 지나 방으로 번진 빛
	# 쇠침대 방의 높은 창으로 든 빛 한 조각
	w.ray(Vector3(2392.0, 590.0, -300.0), Vector3(700.0, 460.0, -75.0), 3.0, 9.0, 8.0, G.IRON, 841.0)
	# 불 켜진 방의 천장으로 번진 빛
	k.rect_light(Vector3(6630.0, GROUND - 184.0, -300.0), Vector3(180.0, 0.0, 0.0), Vector3(0.0, 0.0, 70.0), Vector3(0.0, 1.0, 0.12).normalized(), WardParts.WHITE, 1.15, 66.0, 88.0, G.LAST)
	k.rect_light(Vector3(277.0, GROUND - 180.0, -250.0), Vector3(110.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, 1.0, 0.0), WardParts.WHITE, 1.3, 66.0, 88.0, G.DESK)
	k.rect_light(Vector3(2400.0, GROUND - 180.0, -290.0), Vector3(200.0, 0.0, 0.0), Vector3(0.0, 0.0, 60.0), Vector3(0.0, 1.0, -0.2).normalized(), WardParts.WHITE, 0.20, 66.0, 88.0, G.IRON)
	# 처치실의 젖빛 유리. 앞에 선 것들이 검은 모양으로 떠오르게 한다. 첫 방의 유리보다 어둡다
	k.rect_light(Vector3(3820.0, 506.0, -418.0), Vector3(284.0, 0.0, 0.0), Vector3(0.0, 74.0, 0.0), Vector3(0.0, 0.28, 0.96), WardParts.WHITE, 0.24, 62.0, 89.0, G.CURE)
	k.rect_light(Vector3(3820.0, 428.0, -390.0), Vector3(290.0, 0.0, 0.0), Vector3(0.0, 0.0, 8.0), Vector3(0.0, 0.86, -0.50).normalized(), WardParts.WHITE, 9.0, 30.0, 52.0, G.CURE)
	# 세탁실의 높은 창으로 든 빛 한 조각과, 그 빛이 번진 몫
	w.ray(Vector3(4908.0, 590.0, -300.0), Vector3(700.0, 460.0, -75.0), 3.0, 9.0, 8.0, G.WASH, 841.0)
	k.rect_light(Vector3(5010.0, GROUND - 180.0, -290.0), Vector3(300.0, 0.0, 0.0), Vector3(0.0, 0.0, 60.0), Vector3(0.0, 1.0, -0.2).normalized(), WardParts.WHITE, 0.75, 66.0, 88.0, G.WASH)
	# 배식구 너머
	k.rect_light(Vector3(5840.0, GROUND - 180.0, -250.0), Vector3(90.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, 1.0, 0.0), WardParts.WHITE, 0.7, 66.0, 88.0, G.MEAL)
	# 천창에 비친 하늘빛. 천창 둘레의 벽 위쪽만 부옇게 밝힌다
	for i in SKIES.size():
		var g: Rect2 = SKIES[i]
		k.rect_light(Vector3(g.get_center().x, ROOF + 2.0, g.get_center().y), Vector3(g.size.x * 0.5, 0.0, 0.0), Vector3(0.0, 0.0, g.size.y * 0.5), Vector3(0.0, 1.0, -0.15).normalized(), WardParts.WHITE, 1.2, 70.0, 88.0, G.SUN)
	for e in [[-200.0, 1100.0, 0.17], [1100.0, 2100.0, 0.15], [2100.0, 3300.0, 0.138], [3300.0, 4400.0, 0.140], [4400.0, 5450.0, 0.138], [5450.0, 6300.0, 0.138], [6300.0, 7640.0, 0.145]]:      # 화면 쪽에서 드는 아주 약한 빛. 오른쪽으로 갈수록 여리다
		w.fill(float(e[0]), float(e[1]), 150.0, float(e[2]), {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
