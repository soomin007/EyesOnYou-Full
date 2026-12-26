extends RefCounted

# 냉각동의 둘째 방(2막). 원통 열교환기 셋이 차례로 누워 있는 긴 홀이다. 물은 한 줄의 굵은 관을 타고 왼쪽에서 들어와 교환기를 하나 지날 때마다 더워진다.
# 그래서 관의 빛깔이 청회색에서 녹갈색으로 바뀌고 김도 짙어진다. 그 관을 눈으로 따라가면 방의 차례가 된다.
#   찬 쪽(왼쪽)    벽이 천장까지 트여 깊은 홀이 보인다. 높은 천장에 줄지어 매단 등이 김에 번진다
#   가운데         가장 큰 교환기가 긴 창을 등지고 있다. 빛은 허리 높이에서 온다. 통의 배에 난 점검창 속에서 바람개비가 물살에 돈다
#   뜨거운 쪽      창이 없고 천장이 낮다. 바닥에 뚫린 기기 반입구에서 아래층의 빛과 김이 올라온다. 교환기는 두 단으로 포개져 그 위에 걸려 있다
#
# 게임과 맞물리는 자리는 배치 자료(MapsWater._cooling_core)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const BACK: float = -430.0          # 뒷벽의 앞면
const AXIS: float = -250.0          # 교환기와 굵은 관의 가운데 줄이 지나는 깊이
const PIER: float = -130.0           # 구역을 가르는 기둥의 앞면
const CEIL: float = 0.6              # 벽은 천장에서 이만큼 밑에서 끝낸다. 꼭 맞추면 두 그림의 가장자리가 한 화소씩 번져 서로를 가린다
const RUN: float = AXIS - 12.0      # 통으로 드나드는 관. 통의 가운데에 두면 관의 앞면이 통의 배보다 앞에 놓여, 관이 통 속으로 들어가는 자리에서 서로를 가린다
const UP: float = -300.0            # 짓는 가장 높은 곳. 요원이 뛰어오르면 카메라도 오르므로 천장 위까지 채운다
const TOPS: Array = [-70.0, -120.0, 60.0]      # 세 구역의 천장
const LINE: float = 96.0            # 굵은 관이 천장 밑을 지나는 높이

const GATE: Vector2 = Vector2(100.0, 650.0)                    # 왼쪽 벽이 트인 데의 두 끝
const BAND: Rect2 = Rect2(1500.0, 205.0, 1560.0, 265.0)        # 가운데의 긴 창
const PIT: Rect2 = Rect2(3476.0, BACK, 560.0, 294.0)           # 바닥의 기기 반입구. x 와 z 로 적는다
const PIERS: Array = [1470.0, 3090.0]                          # 구역을 나누는 벽기둥의 가운데
const END: float = 4418.0                                      # 나가는 문이 달린 끝 벽의 왼쪽 면

const E1: Array = [700.0, 1384.0, 300.0, 82.0]                 # 교환기의 왼쪽 끝, 오른쪽 끝, 높이, 반지름
const E2: Array = [1950.0, 2850.0, 290.0, 110.0]
const E3: Array = [3420.0, 4080.0, 214.0, 56.0, 344.0]         # 포갠 두 통. 마지막 수는 아래 통의 높이다
const PORT: Vector3 = Vector3(2310.0, 300.0, 40.0)             # 점검창의 가운데와 유리의 반지름

const SPOTS: Array = [[Vector3(1070.0, -10.0, -170.0), 330.0], [Vector3(2380.0, -60.0, -180.0), 190.0]]      # 두 교환기의 위에 매단 등과 그 세기
const AISLE: Array = [Vector2(560.0, -700.0), Vector2(560.0, -1130.0), Vector2(-60.0, -1130.0), Vector2(560.0, -1640.0), Vector2(-60.0, -1750.0)]      # 홀의 통로에 매단 등의 x 와 z. 앞의 것들
const HANG: float = 108.0           # 홀에 매단 등의 높이

# 빛 묶음(비트)
enum G { HALL = 1, BAY = 2, TOP = 4, PIT = 8, DOOR = 16, LOW = 32, FILL = 64, PORT = 128, PLAIN = 256, ENTRY = 512, AISLE = 1024 }      # AISLE 부터는 등마다 하나씩 쓴다(빛줄기를 따로 굽기 때문이다)

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var w: RefCounted = null
var map: Dictionary = MapData.room("route_cooling", 1)
var gy: float = MapData.ground_y(map)
var foot: float = gy - Cool.SOLE      # 바닥에 선 것의 발. 바닥에 박지 않는다
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.PLAIN, "fog_lights": G.PIT | G.LOW,
		"fog": 0.00080, "fog_g": 0.40, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.45, "spp": 96, "lens": 1.6, "focus": -700.0, "far": 6000.0, "together": 0.010, "fog": 0.0011, "fog_lights": G.HALL | G.BAY, "lights": G.HALL | G.BAY | G.AISLE * 31},
		"mid": {"scale": 0.95, "spp": 72},
		"near": {"scale": 1.28, "spp": 72},
		"wall": {"scale": 1.28, "spp": 72},
		"low": {"scale": 0.94, "spp": 64},
		"rotor": {"spp": 160, "lights": G.PLAIN},      # 도는 그림이라 고른 빛 아래에서 굽는다
	}

func beams() -> Array:
	# 매단 등의 빛줄기는 등과 같은 깊이에 하나씩 둔다. 뒤의 벽에 함께 구우면 카메라가 움직일 때 등과 빛줄기가 어긋난다
	# 김은 두 통의 뒤에서 짙고 앞에서 옅다. 뒤의 것은 통을 보지 않고 구워서, 카메라가 움직여도 김에 통 모양의 구멍이 나지 않는다
	var steam: Dictionary = {"from": Vector3(3756.0, gy + 296.0, -280.0), "to": Vector3(3756.0, 120.0, -280.0), "wide": 25.0, "floor": gy + 90.0, "stop": BACK, "fog_lights": G.PIT, "soft": [40.0, 26.0, 120.0]}
	var out: Array = [
		steam.merged({"name": "steam_a", "fog": 0.0028, "behind": -345.0, "order": [[-345.0, 1.0]]}),
		steam.merged({"name": "steam_b", "fog": 0.0012, "behind": -150.0, "order": [[-150.0, 1.0]]}),
	]
	for i in SPOTS.size():
		var at: Vector3 = SPOTS[i][0]
		out.append({"name": "spot%d" % i, "from": at + Vector3(0.0, 8.0, 0.0), "to": Vector3(at.x, gy, at.z), "wide": 40.0, "stop": BACK, "fog": 0.0011, "fog_lights": G.TOP, "behind": at.z + 24.0, "eye": at.x, "order": [[at.z + 24.0, 1.0]]})
	for i in AISLE.size():
		var e: Vector2 = AISLE[i]
		out.append({"name": "aisle%d" % i, "from": Vector3(e.x, HANG + 8.0, e.y), "to": Vector3(e.x, gy, e.y), "wide": 50.0, "fog": 0.0011, "fog_lights": G.AISLE << i, "behind": e.y + 34.0, "order": [[e.y + 34.0, 1.0]]})
	return out

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": [{"sprite": "rotor", "at": [PORT.x, PORT.y], "spin": 1.3}]}

func spots() -> Dictionary:
	return {"rotor": {"at": [PORT.x, PORT.y], "moves": [[0.0, 0.0]]}}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Cool.new(kit)
	w = Water.new(kit)
	_hall()
	_bay()
	_in("near")
	_floor()
	_walls()
	_pit()
	_cold()
	_mild()
	_hot()
	_drip()
	_decks()
	_exit()
	_stains()
	_lights()
	c.culvert(map, G.LOW, G.FILL, {
		"piers": [-60.0, 470.0, 1130.0, 1470.0, 2010.0, 2760.0, 3090.0, 3690.0, 4180.0, 4720.0],
		"lamps": [[250.0, 40.0], [1280.0, 26.0], [1730.0, 46.0], [2560.0, 34.0], [3300.0, 44.0], [4030.0, 30.0]],
		"wet": [[1489.0, 1991.0], [2029.0, 2741.0]], "drains": [330.0, 860.0, 1640.0, 2230.0, 2510.0, 3480.0],
		"tints": [[1470.0, Cool.COLD_TINT], [3090.0, Cool.MILD_TINT], [wide + 200.0, Cool.HOT_TINT]]})
	_wheels()

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 0.95, side: float = 124.0) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(side, 96.0, 0.9, 0.7), "wear": 0.6, "r": 1.2, "seed": 37}

func _flat(tint: Color) -> Dictionary:
	return {"tint": tint, "takes": false}

# ── 찬 쪽의 벽 너머. 천장이 높은 홀이 깊이 이어진다 ──────────────────

const NAVE: float = -3000.0      # 홀의 끝
const HIGH: float = -170.0       # 홀의 천장

func _hall() -> void:
	_in("far")
	k.solid(Vector3(-1700.0, gy, NAVE), Vector3(690.0, gy + 40.0, BACK - 40.0), Kit.M.ASPHALT, {"tint": Color(0.050, 0.054, 0.052), "b": Vector4(0.6, 0.4, 0.34, 0.20), "r": 0.6}, {"sides": "t", "look": "wet"})
	k.solid(Vector3(-1700.0, HIGH - 40.0, NAVE), Vector3(690.0, HIGH, BACK - 40.0), Kit.M.PLAIN, _flat(Color(0.060, 0.066, 0.063)), {"sides": "b"})
	k.block(Vector3(-1700.0, HIGH, NAVE - 20.0), Vector3(690.0, gy, NAVE), Kit.M.PLAIN, _flat(Color(0.110, 0.122, 0.116)))
	k.block(Vector3(486.0, gy - 200.0, NAVE), Vector3(614.0, gy, NAVE + 6.0), Kit.M.GLOW, {"tint": Cool.TUBE, "b": Vector4(1.1, 0.0, 0.0, 0.0)})      # 홀의 끝에 열린 큰 문. 젖은 바닥에 비쳐 통로가 어디까지 이어지는지 보인다
	k.block(Vector3(690.0, HIGH - 40.0, NAVE), Vector3(720.0, gy, BACK - 40.0), Kit.M.PLAIN, _flat(Color(0.080, 0.088, 0.084)))
	k.block(Vector3(-1720.0, HIGH - 40.0, NAVE), Vector3(-1700.0, gy, BACK - 40.0), Kit.M.PLAIN, _flat(Color(0.080, 0.088, 0.084)))
	var dark: Dictionary = _flat(Color(0.050, 0.060, 0.062))
	# 같은 교환기가 홀 안쪽까지 여러 줄로 누워 있다. 오른쪽은 사람이 다니는 통로라서 비어 있다
	for e in [[-420.0, 330.0, 416.0, 78.0, -900.0], [-760.0, 372.0, 416.0, 78.0, -1420.0], [-1300.0, 300.0, 416.0, 78.0, -2080.0]]:
		c.far_shell(float(e[0]), float(e[1]), float(e[2]), float(e[4]), float(e[3]), gy, [float(e[1]) - 130.0, float(e[1]) - 470.0], dark)
	# 통로를 따라 매단 등. 뒤로 갈수록 눈높이로 모인다
	for i in AISLE.size():
		c.highbay(Vector3(AISLE[i].x, HANG, AISLE[i].y), 30.0, 210.0, HIGH, {"group": G.AISLE << i})
	for e in [[560.0, -2260.0], [-60.0, -2500.0], [-620.0, -1750.0], [-620.0, -2500.0]]:
		c.highbay(Vector3(float(e[0]), HANG, float(e[1])), 30.0, 210.0, HIGH, {"group": G.HALL})
	# 등을 매단 보와 관
	for z in [-1130.0, -1750.0, -2500.0]:
		k.block(Vector3(-1700.0, -96.0, float(z) - 10.0), Vector3(690.0, -66.0, float(z) + 10.0), Kit.M.PLAIN, dark)
	for e in [[96.0, 17.0, -1040.0], [142.0, 9.0, -1040.0], [612.0, 20.0, -1980.0]]:
		k.bar(Kit.S.CYL, Vector3(float(e[0]), HIGH, float(e[2])), Vector3(float(e[0]), gy, float(e[2])), float(e[1]), float(e[1]), Kit.M.PLAIN, dark)

# ── 가운데 창 너머. 허리 높이에 등이 줄지은 순환 펌프실 ────────────────

const DEEP: float = -1540.0

func _bay() -> void:
	_in("far")
	k.block(Vector3(760.0, 100.0, DEEP - 20.0), Vector3(3900.0, gy, DEEP), Kit.M.PLAIN, _flat(Color(0.120, 0.132, 0.126)))
	k.solid(Vector3(760.0, gy, DEEP), Vector3(3900.0, gy + 40.0, BACK - 40.0), Kit.M.PLAIN, _flat(Color(0.026, 0.029, 0.028)), {"sides": "t"})
	k.solid(Vector3(760.0, 100.0, DEEP), Vector3(3900.0, 150.0, BACK - 40.0), Kit.M.PLAIN, _flat(Color(0.070, 0.076, 0.073)), {"sides": "b"})
	for x in [740.0, 3900.0]:
		k.block(Vector3(float(x), 100.0, DEEP), Vector3(float(x) + 20.0, gy, BACK - 40.0), Kit.M.PLAIN, _flat(Color(0.080, 0.088, 0.084)))
	var dark: Dictionary = _flat(Color(0.052, 0.058, 0.054))
	for e in [[1838.0, 30.0, -1080.0], [2470.0, 20.0, -760.0], [2524.0, 20.0, -760.0], [3160.0, 34.0, -960.0]]:
		k.bar(Kit.S.CYL, Vector3(float(e[0]), 150.0, float(e[2])), Vector3(float(e[0]), gy, float(e[2])), float(e[1]), float(e[1]), Kit.M.PLAIN, dark)
	k.bar(Kit.S.CYL, Vector3(760.0, 418.0, -900.0), Vector3(3900.0, 418.0, -900.0), 34.0, 34.0, Kit.M.PLAIN, dark)
	k.bar(Kit.S.CYL, Vector3(760.0, 336.0, -1240.0), Vector3(3900.0, 336.0, -1240.0), 17.0, 17.0, Kit.M.PLAIN, dark)
	for e in [[1690.0, -1410.0, 104.0], [2060.0, -1450.0, 84.0], [2430.0, -1400.0, 112.0], [2830.0, -1455.0, 90.0], [3170.0, -1410.0, 98.0]]:
		c.batten(Vector3(float(e[0]), 232.0, float(e[1])), float(e[2]), 330.0, Vector3(0.0, 0.92, 0.38), 150.0, {"group": G.BAY, "tint": Color(0.05, 0.055, 0.052)})
	for e in [[1640.0, 340.0, -700.0], [1816.0, 340.0, -700.0], [2908.0, 340.0, -720.0], [3096.0, 340.0, -720.0]]:      # 세워 놓은 펌프의 전동기
		var at := Vector3(float(e[0]), float(e[1]), float(e[2]))
		k.put(Kit.S.CYL, at + Vector3(0.0, 118.0, 0.0), Vector3(40.0, 96.0, 40.0), Kit.M.PLAIN, dark)
		k.put(Kit.S.CONE, at + Vector3(0.0, 10.0, 0.0), Vector3(43.0, 13.0, 43.0), Kit.M.PLAIN, dark.merged({"a": Vector4(27.0, 43.0, 0.0, 0.0)}))
		k.put(Kit.S.CYL, at + Vector3(0.0, 126.0, 0.0), Vector3(47.0, 4.0, 47.0), Kit.M.PLAIN, dark)
		k.block(at + Vector3(36.0, 60.0, -14.0), at + Vector3(62.0, 98.0, 14.0), Kit.M.PLAIN, dark)
		k.put(Kit.S.TUBE, at + Vector3(0.0, -8.0, 0.0), Vector3(7.0, 1.6, 7.0), Kit.M.PLAIN, dark.merged({"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(2.4, 0.0, 0.0, 0.0)}))
	# 창 바로 너머의 점검 통로. 난간이 사람의 크기를 알려 준다
	k.block(Vector3(760.0, 452.0, -604.0), Vector3(3900.0, 458.0, -560.0), Kit.M.PLAIN, dark)
	p.railing(1200.0, 3500.0, 452.0, -562.0, 35.0, 62.0, Color(0.030, 0.034, 0.032), 1.5, true)

# ── 홀의 껍데기 ────────────────────────────────────────────

func _floor() -> void:
	# 게임 면의 바닥은 반입구의 앞까지만 깔고, 그 뒤는 구멍을 비워 두고 두 토막으로 잇는다
	var top: Dictionary = {"b": Vector4(176.0, 0.22, 0.0, 0.0), "seed": 5}
	ground = p.ground(map, PIT.end.y, EDGE, {"drain": false, "top": top})
	k.reopen(ground)
	var skin_: Dictionary = {"tint": Parts.CONC * 1.05, "wear": 0.7, "r": 0.8}.merged(top)
	for e in [[-400.0, PIT.position.x], [PIT.end.x, wide + 200.0]]:
		k.block(Vector3(float(e[0]), gy, BACK - 44.0), Vector3(float(e[1]), gy + 60.0, PIT.end.y - 3.0), Kit.M.FLOOR, skin_)
	k.close()
	(k.masses[ground] as Dictionary)["lo"] = Vector3(-400.0, gy, BACK - 44.0)

func _roof(x0: float, x1: float, y: float, back: float, step: String = "", over: float = 0.0) -> void:
	var o: Dictionary = _conc(0.62)
	o["b"] = Vector4(124.0, 96.0, 0.3, 0.0)      # 천장 밑면은 비를 맞지 않아 젖은 자리가 없다
	k.solid(Vector3(x0, y - 26.0, back), Vector3(x1, y, EDGE), Kit.M.CONCRETE, o, {"sides": "b" + (step if step != "" else "lr")})
	var deep: Dictionary = {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43}
	var top: float = UP
	if step != "":      # 더 높은 천장(over)과 만나는 끝. 두 천장 사이로 드러나는 마구리를 굽는다. 기둥보다 앞의 몫만 보인다
		top = over + CEIL
		k.solid(Vector3(x0, top, PIER - 1.0), Vector3(x1, y - 22.0, EDGE - 30.0), Kit.M.CONCRETE, deep, {"sides": step})
		c._core(Vector3(x0, UP, back), Vector3(x1, top, EDGE - 30.0), Kit.M.CONCRETE, deep)
		c._core(Vector3(x0, top, back), Vector3(x1, y - 22.0, PIER - 1.0), Kit.M.CONCRETE, deep)
	else:
		c._core(Vector3(x0, top, back), Vector3(x1, y - 22.0, EDGE - 30.0), Kit.M.CONCRETE, deep)

# 벽 한 덩이. 옆면이 있는 벽은 천장의 밑면에서 끝낸다. 천장을 뚫고 올라간 벽의 옆면은 천장의 밑면과 서로 꿰뚫어 둘 다 잘게 나뉜다.
# sides 는 [어느 쪽, 그쪽 천장의 높이] 들이다. 두 쪽의 천장 높이가 다르면 낮은 천장의 높이에서 두 덩이로 나누어 쌓는다.
func _wall(lo: Vector3, hi: Vector3, skin_: Dictionary, sides: Array) -> void:
	var low: float = -INF
	var high: float = INF
	for e in sides:
		low = maxf(low, float(e[1]))
		high = minf(high, float(e[1]))
	var all: String = ""
	var upper: String = ""
	for e in sides:
		all += str(e[0])
		if float(e[1]) < low - 1.0:
			upper += str(e[0])
	k.solid(Vector3(lo.x, low + CEIL, lo.z), hi, Kit.M.CONCRETE, skin_, {"sides": all})
	if upper != "":
		k.solid(Vector3(lo.x, high + CEIL, lo.z), Vector3(hi.x, low + CEIL, hi.z), Kit.M.CONCRETE, skin_, {"sides": upper})

func _walls() -> void:
	var o: Dictionary = _conc()
	_wall(Vector3(-400.0, 0.0, BACK - 50.0), Vector3(40.0, gy - Cool.SOLE, -60.0), _conc(0.9), [["r", TOPS[0]]])
	_wall(Vector3(40.0, 0.0, BACK - 40.0), Vector3(GATE.x, gy, BACK), o, [["r", TOPS[0]]])
	_wall(Vector3(GATE.y, 0.0, BACK - 40.0), Vector3(PIERS[0] - 30.0, gy, BACK), o, [["l", TOPS[0]]])
	for i in 2:
		var x: float = PIERS[i]
		_wall(Vector3(x - 30.0, 0.0, BACK - 50.0), Vector3(x + 30.0, gy - Cool.SOLE, PIER), _conc(1.0, 1000.0), [["l", TOPS[i]], ["r", TOPS[i + 1]]])
	# 가운데는 칠한 강판 벽이다. 긴 창이 구역의 이 끝에서 저 끝까지 나 있다
	c.panels([BAND.position.x, 1716.0, 1862.0, 2090.0, 2296.0, 2470.0, 2702.0, 2880.0, BAND.end.x], BAND.end.y, gy, BACK, [], {"foot": 26.0})
	c.panels([BAND.position.x, 1790.0, 2010.0, 2380.0, 2610.0, 2840.0, BAND.end.x], UP, BAND.position.y, BACK, [], {"foot": 15.0})
	k.solid(Vector3(BAND.position.x, BAND.end.y - 3.0, BACK - 42.0), Vector3(BAND.end.x, BAND.end.y + 1.0, BACK + 1.5), Kit.M.PLAIN, Cool.DULL, {"sides": "t"})
	for x in [1868.0]:
		c.steel(Vector3(float(x), BAND.position.y - 2.0, BACK - 22.0), Vector3(float(x), BAND.end.y + 2.0, BACK - 22.0), 11.0, 12.0)
	_in("wall")      # 반입구의 빛을 바로 받는 벽. 밝은 데를 따로 눌러, 앞에서 솟는 김이 벽에 묻히지 않게 한다
	k.solid(Vector3(PIERS[1] + 30.0, UP, BACK - 40.0), Vector3(wide + 260.0, gy, BACK), Kit.M.TILE, {"tint": Color(0.150, 0.158, 0.143), "b": Vector4(24.0, 12.0, 0.8, 0.14), "wear": 0.5, "seed": 61}, {"sides": ""})
	_in("mid")      # 천장은 넓고 어두운 한 가지 면이라 성기게 굽는다
	_roof(-400.0, PIERS[0], TOPS[0], BACK - 40.0, "r", TOPS[1])
	_roof(PIERS[0], PIERS[1], TOPS[1], BACK - 40.0)
	_roof(PIERS[1], wide + 260.0, TOPS[2], BACK - 40.0, "l", TOPS[1])
	_in("near")
	# 요원이 들어온 철문. 왼쪽 끝 벽에 있다
	k.solid(Vector3(40.0, gy - 92.0, -352.0), Vector3(44.0, gy, -304.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.5, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(44.0, gy - 86.0, -347.0), Vector3(46.0, gy - 2.0, -309.0), Kit.M.PAINT, {"tint": Cool.PANEL * 1.1, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4}, {"sides": "r"})

# 바닥의 기기 반입구. 아래층은 서버가 있는 층이고, 뜨거운 물은 거기서 올라온다.
func _pit() -> void:
	var a: float = PIT.position.x
	var b: float = PIT.end.x
	var z0: float = PIT.position.y
	var z1: float = PIT.end.y
	var o: Dictionary = {"tint": Parts.CONC * 0.9, "b": Vector4(1000.0, 400.0, 0.8, 0.8), "wear": 0.8, "seed": 39}
	k.solid(Vector3(a - 24.0, gy + 1.0, z0 - 40.0), Vector3(a, gy + 330.0, z1), Kit.M.CONCRETE, o, {"sides": "r"})
	k.solid(Vector3(b, gy + 1.0, z0 - 40.0), Vector3(b + 24.0, gy + 330.0, z1), Kit.M.CONCRETE, o, {"sides": "l"})
	_in("wall")
	k.block(Vector3(a - 24.0, gy - 0.5, z0 - 40.0), Vector3(b + 24.0, gy + 330.0, z0), Kit.M.CONCRETE, o)
	_in("near")
	k.block(Vector3(a - 24.0, gy + 62.0, z1 - 4.0), Vector3(b + 24.0, gy + 330.0, z1 + 8.0), Kit.M.PLAIN, Cool.DULL)
	# 둘레의 쇠 모서리와 발막이판과 난간
	p.plate(Vector3(a, gy - 0.6, z1 - 5.0), Vector3(b, gy + 9.0, z1), Cool.MACHINE, 0.5)
	p.plate(Vector3(a, gy - 8.0, z1 + 5.0), Vector3(b, gy - 1.0, z1 + 6.4), Color(0.040, 0.044, 0.042), 0.3)
	p.railing(a, b, foot, z1 + 6.0, 35.0, 56.0, Color(0.030, 0.033, 0.032), 1.5, true)
	for x in [a - 3.0, b + 3.0]:
		k.fold(Vector2(float(x), z1 + 6.0), Vector2(float(x), z0 + 4.0), gy - 37.0, gy)
		k.put(Kit.S.RAILING, Vector3(float(x), gy - 18.0, (z0 + z1) * 0.5 + 5.0), Vector3((z1 - z0) * 0.5, 18.0, 1.5), Kit.M.PLAIN, {"rot": Vector3(0.0, 90.0, 0.0), "tint": Color(0.030, 0.033, 0.032), "a": Vector4(146.0, 1.5, 1.0, 0.0), "takes": false})
		k.unfold()
	for e in [[z0 + 72.0, 58.0], [z1 - 38.0, 30.0]]:      # 아래층의 빛. 깊은 데서 올라오므로 벽을 타고 고르게 번진다. 두 통을 받친 보의 뒤와 앞에서 따로 온다
		k.rect_light(Vector3((a + b) * 0.5, gy + 300.0, float(e[0])), Vector3((b - a) * 0.42, 0.0, 0.0), Vector3(0.0, 0.0, float(e[1])), Vector3(0.0, -1.0, 0.0), Color(0.95, 1.0, 0.87), 8.6, 60.0, 88.0, G.PIT)

# ── 찬 쪽. 첫 교환기 ─────────────────────────────────────────

func _pipe(pts: Array, r: float, tint: Color, o: Dictionary = {}) -> void:
	w.main_pipe(pts, r, gy, {"tint": tint * 0.72, "saddle": false, "joint": 210.0, "wear": 0.45}.merged(o))

func _cold() -> void:
	var t: Color = Cool.COLD_TINT
	c.exchanger(E1[0], E1[1], E1[2], AXIS, E1[3], {"tint": t, "ends": ["flat", "dome"], "head": [74.0, 7.0], "seams": [936.0, 1128.0], "straps": [1042.0], "beds": [[862.0, 17.0, Cool.MACHINE], [1200.0, 17.0, Cool.MACHINE]]})
	for x in [862.0, 1200.0]:
		c.cradle(float(x), E1[2], AXIS, E1[3], 420.0, foot, 17.0, Cool.MACHINE)
	# 왼쪽 끝 벽에서 나온 관이 수실의 위로 들어가고, 반대쪽 위로 나와 다음 교환기로 간다
	_pipe([Vector3(30.0, LINE, RUN), Vector3(738.0, LINE, RUN), Vector3(738.0, E1[2] - E1[3] + 3.0, RUN)], 19.0, t, {"hang": TOPS[0] + Cool.SOLE})
	c.collar(Vector3(42.0, LINE, RUN), 19.0, Vector3.RIGHT, Cool.DARK, 10)
	c.hand_valve(Vector3(738.0, 168.0, RUN), 19.0, Vector3.UP, {"tint": t * 0.8, "turn": 8.0})
	_pipe([Vector3(738.0, E1[2] + E1[3] - 2.4, RUN), Vector3(738.0, gy - 2.4, RUN)], 15.0, t)
	c.collar(Vector3(738.0, gy - 9.0, RUN), 15.0, Vector3.UP, Cool.DARK, 8)
	_pipe([Vector3(1254.0, E1[2] - E1[3] + 3.0, RUN), Vector3(1254.0, LINE, RUN), Vector3(PIERS[0], LINE, RUN)], 19.0, Cool.MILD_TINT, {"hang": TOPS[0] + Cool.SOLE})
	c.collar(Vector3(PIERS[0] - 32.0, LINE, RUN), 19.0, Vector3.RIGHT, Cool.DARK, 10)
	_dial(1136.0, E1, -66.0)

func _mild() -> void:
	var t: Color = Cool.MILD_TINT
	_pipe([Vector3(PIERS[0], LINE, RUN), Vector3(2120.0, LINE, RUN), Vector3(2120.0, E2[2] - E2[3] + 2.4, RUN)], 19.0, t, {"hang": TOPS[1] + Cool.SOLE})
	c.collar(Vector3(PIERS[0] + 32.0, LINE, RUN), 19.0, Vector3.RIGHT, Cool.DARK, 10)
	c.exchanger(E2[0], E2[1], E2[2], AXIS, E2[3], {"tint": t, "ends": ["flat", "dome"], "head": [98.0, 7.0], "seams": [2236.0, 2452.0], "straps": [2404.0], "beds": [[2124.0, 21.0, Cool.MACHINE * 0.9], [2590.0, 21.0, Cool.MACHINE * 0.9]]})
	for x in [2124.0, 2590.0]:
		c.cradle(float(x), E2[2], AXIS, E2[3], 438.0, foot, 21.0, Cool.MACHINE)
	c.sight(PORT.x, PORT.y, AXIS + E2[3], PORT.z, {"group": G.PORT})
	_pipe([Vector3(1998.0, E2[2] + E2[3] - 2.0, RUN), Vector3(1998.0, gy - 2.4, RUN)], 17.0, t)
	c.collar(Vector3(1998.0, gy - 9.0, RUN), 17.0, Vector3.UP, Cool.DARK, 8)
	_pipe([Vector3(2700.0, E2[2] - E2[3] + 2.4, RUN), Vector3(2700.0, LINE, RUN), Vector3(PIERS[1], LINE, RUN)], 19.0, Cool.HOT_TINT, {"hang": TOPS[1] + Cool.SOLE})
	c.collar(Vector3(PIERS[1] - 32.0, LINE, RUN), 19.0, Vector3.RIGHT, Cool.DARK, 10)
	_dial(2196.0, E2, -14.0)
	# 창 밑에 선 제어반. 문짝 위에 불이 켜져 있고, 전선관이 창턱을 따라간다
	p.cabinet(Vector3(2284.0, 516.0, BACK), Vector3(2350.0, foot, BACK + 30.0), Cool.MACHINE * 1.7)
	p.cabinet(Vector3(2354.0, 528.0, BACK), Vector3(2402.0, foot, BACK + 26.0), Cool.MACHINE * 1.45)
	k.card(BACK + 31.0)
	for e in [[2296.0, true], [2303.0, true], [2310.0, false], [2317.0, true]]:
		c.pilot(Vector3(float(e[0]), 526.0, BACK + 31.0), bool(e[1]))
	k.uncard()
	k.card(BACK + 27.0)
	c.gauge(Vector3(2370.0, 544.0, BACK + 27.0), 5.6, 22.0)
	c.pilot(Vector3(2386.0, 541.0, BACK + 27.0), true)
	k.uncard()
	k.card(BACK + 2.0)
	p.conduit(Vector3(2330.0, 516.0, BACK + 2.0), Vector3(2330.0, 486.0, BACK + 2.0), 1.7)
	p.conduit(Vector3(1960.0, 486.0, BACK + 2.0), Vector3(2560.0, 486.0, BACK + 2.0), 1.7)
	k.uncard()

func _hot() -> void:
	var t: Color = Cool.HOT_TINT
	_pipe([Vector3(PIERS[1], LINE, RUN), Vector3(3560.0, LINE, RUN), Vector3(3560.0, E3[2] - E3[3] + 4.0, RUN)], 19.0, t, {"hang": TOPS[2] + Cool.SOLE})
	c.collar(Vector3(PIERS[1] + 32.0, LINE, RUN), 19.0, Vector3.RIGHT, Cool.DARK, 10)
	for y in [E3[2], E3[4]]:
		c.exchanger(E3[0], E3[1], float(y), AXIS, E3[3], {"tint": t, "ends": ["flat", "dome"], "head": [58.0, 7.0], "seams": [3700.0], "straps": [3610.0, 3790.0], "beds": [[3542.0, 13.0, t * 0.62], [3946.0, 13.0, t * 0.62]]})
	for x in [3542.0, 3946.0]:
		c.stack(float(x), E3[2], E3[4], AXIS, E3[3], 13.0, t * 0.62)
		c.cradle(float(x), E3[4], AXIS, E3[3], 426.0, 0.0, 13.0, t * 0.62)
	_dial(3652.0, [E3[0], E3[1], E3[4], E3[3]], 48.0)
	_dial(3652.0, E3, 70.0)
	# 반입구를 가로질러 두 통을 이고 있는 보와 다리
	c.steel(Vector3(3420.0, 440.0, AXIS + 40.0), Vector3(4092.0, 440.0, AXIS + 40.0), 14.0, 10.0)
	for x in [3446.0, 4066.0]:
		c.steel(Vector3(float(x), 454.0, AXIS + 40.0), Vector3(float(x), foot, AXIS + 40.0), 15.0, 10.0)
		c.base(Vector3(float(x), foot, AXIS + 40.0), 22.0, Cool.MACHINE)
	# 두 통 위의 후드가 김을 모으고, 덕트가 그것을 끝 벽 너머의 배기 스택으로 보낸다
	c.hood(3636.0, 4040.0, 74.0, 124.0, -392.0, -132.0, TOPS[2] + Cool.SOLE, [3712.0, 3830.0, 3904.0, 3985.0])
	c.duct([Vector3(4030.0, 112.0, AXIS), Vector3(END, 112.0, AXIS)], 42.0, {"hang": [4210.0], "top": TOPS[2] + Cool.SOLE, "wall": true, "tint": Cool.SHEET * 0.8})
	# 아래층에서 올라온 뜨거운 관
	for e in [[3604.0, 516.0, 26.0], [3890.0, 492.0, -9.0]]:
		_pipe([Vector3(float(e[0]), gy + 320.0, RUN), Vector3(float(e[0]), E3[4] + E3[3] - 2.8, RUN)], 16.0, t)
		c.hand_valve(Vector3(float(e[0]), float(e[1]), RUN), 16.0, Vector3.UP, {"tint": t * 0.7, "turn": float(e[2])})

# 통의 배에 꽂은 온도계. 바늘이 구역마다 더 돌아가 있어 물이 더워지는 것을 알린다.
func _dial(x: float, e: Array, turn: float) -> void:
	var up: float = float(e[3]) * 0.30
	var z: float = AXIS + sqrt(float(e[3]) * float(e[3]) - up * up)
	k.card(z + 9.0)
	c.rod(Vector3(x, float(e[2]) - up, z - 3.0), Vector3(x, float(e[2]) - up, z + 8.0), 3.4, Cool.MACHINE * 1.4)
	c.gauge(Vector3(x, float(e[2]) - up, z + 9.0), 10.5, turn)
	k.uncard()

# 벽을 따라가는 가는 응축수관. 굵은 관과 나란히 방의 이 끝에서 뜨거운 쪽까지 가서 반입구로 내려간다
func _drip() -> void:
	const Z: float = -330.0
	for e in [[30.0, PIERS[0], TOPS[0], Cool.COLD_TINT], [PIERS[0], PIERS[1], TOPS[1], Cool.MILD_TINT]]:
		_pipe([Vector3(float(e[0]), LINE + 42.0, Z), Vector3(float(e[1]), LINE + 42.0, Z)], 7.0, e[3], {"hang": float(e[2]) + Cool.SOLE, "joint": 330.0})
	_pipe([Vector3(PIERS[1], LINE + 42.0, Z), Vector3(3508.0, LINE + 42.0, Z), Vector3(3508.0, gy + 320.0, Z)], 7.0, Cool.HOT_TINT, {"hang": TOPS[2] + Cool.SOLE, "joint": 330.0})

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	var at: Array[Vector3] = c.decks(map)
	c.stand(at[0].x, at[0].y, at[0].z, foot, -78.0, 6.4, {"rail": 33.0})
	c.arm_deck(at[1].x, at[1].y, at[1].z, [1184.0, 1216.0], -174.0)
	w.pipe_bridge(at[2].x, at[2].y, at[2].z, gy, BACK, {"r": 21.0, "z": -72.0, "out": 34.0, "left": "ceil", "ceil": TOPS[0] + 4.0, "right": "floor", "tint": Cool.MILD_TINT * 0.72})
	w.pipe_bridge(at[3].x, at[3].y, at[3].z, gy, BACK, {"r": 16.0, "z": -72.0, "out": 26.0, "tint": Cool.MILD_TINT * 0.72})
	c.arm_deck(at[4].x, at[4].y, at[4].z, [2106.0, 2142.0], -153.0, -74.0, 92.0)
	c.hung(at[5].x, at[5].y, at[5].z, TOPS[1] + 1.8, [at[5].x + 16.0, at[5].y - 16.0])
	c.arm_deck(at[6].x, at[6].y, at[6].z, [2572.0, 2608.0], -153.0, -74.0, 92.0)
	c.mast_deck(2966.0, at[7].x, at[7].y, at[7].z, foot, TOPS[1] + Cool.SOLE)
	w.pipe_bridge(at[8].x, at[8].y, at[8].z, gy, BACK, {"r": 16.0, "z": -72.0, "out": 30.0, "left": "ceil", "ceil": TOPS[2] + 2.2, "right": "floor", "tint": Cool.HOT_TINT * 0.72})
	_portal(at[9])
	w.pipe_bridge(at[10].x, at[10].y, at[10].z, gy, BACK, {"r": 16.0, "z": -72.0, "out": 26.0, "left": "ceil", "right": "ceil", "ceil": TOPS[2] + 2.2, "tint": Cool.HOT_TINT * 0.72})
	# 교환기의 위를 손보는 점검 통로 셋. 이어받은 김을 타고 오른다
	c.hung(at[11].x, at[11].y, at[11].z, TOPS[0] + 1.8, [at[11].x + 18.0, 1012.0, 1168.0, at[11].y - 18.0])
	c.hung(at[12].x, at[12].y, at[12].z, TOPS[1] + 1.8, [at[12].x + 18.0, at[12].y - 18.0])
	c.hung(at[13].x, at[13].y, at[13].z, TOPS[1] + 1.8, [at[13].x + 18.0, 2540.0, at[13].y - 18.0])

# 반입구 앞에 선 문틀 모양의 철골. 매단 등과 도르래를 다는 자리이면서 두 통의 아래를 살피는 발판이다.
func _portal(e: Vector3) -> void:
	var was: int = k._p.size()
	c._deck(e.x, e.y, e.z, -84.0, 6.4, {})
	for x in [e.x + 20.0, e.y - 20.0]:
		c.steel(Vector3(float(x), e.z + 24.0, -92.0), Vector3(float(x), foot, -92.0), 11.0, 10.0)
		c.base(Vector3(float(x), foot, -92.0), 17.0, Cool.MACHINE)
		c.bar(Vector3(float(x), e.z + 13.0, -84.0), Vector3(float(x), e.z + 13.0, -5.0), 2.4, 3.4, Cool.DEEP * 1.2)
		c.bar(Vector3(float(x), e.z + 74.0, -80.0), Vector3(float(x), e.z + 17.0, -24.0), 2.2, 2.6, Cool.DEEP * 1.3)
	c.steel(Vector3(e.x + 6.0, e.z + 16.0, -92.0), Vector3(e.y - 6.0, e.z + 16.0, -92.0), 9.0, 9.0)
	p.railing(e.x + 1.0, e.y - 1.0, e.z, -80.0, 33.0, 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	c.settle(was)

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = ground
	var from: int = k.masses.size()
	dev.mount(map, "cooling_1", BACK - 2.0, Kit.M.CONCRETE, _conc(0.9))
	for i in range(from, k.masses.size()):      # 끝 벽도 천장 밑에서 끝낸다. 이 천장은 카메라가 오르내리는 눈높이에 있어서, 벽이 조금만 천장 속으로 올라가도 둘 다 잘게 나뉜다
		var m: Dictionary = k.masses[i]
		if absf((m["lo"] as Vector3).x - END) > 1.0 or (m["hi"] as Vector3).y < gy - 100.0:
			continue
		m["lo"] = Vector3(END, TOPS[2] + CEIL, (m["lo"] as Vector3).z)
		for e in k._p:
			var at: Vector3 = e["at"]
			var h: Vector3 = e["h"]
			if int(e["own"]) == i and at.y - h.y < TOPS[2] + CEIL:
				var lo: float = minf(TOPS[2] + CEIL, at.y + h.y - 0.5)
				e["h"] = Vector3(h.x, (at.y + h.y - lo) * 0.5, h.z)
				e["at"] = Vector3(at.x, (at.y + h.y + lo) * 0.5, at.z)
	placed = dev.place(map, "cooling_1")

# ── 얼룩과 글자 ─────────────────────────────────────────────

func _stains() -> void:
	const WET: Color = Color(0.050, 0.055, 0.050)
	const LIME: Color = Color(0.215, 0.215, 0.190)
	# 찬 통과 찬 관에는 물방울이 맺힌다. 그 밑의 바닥과 받침과 벽 아래가 젖어 있다. 더워질수록 마른다
	for e in [[806.0, -196.0, 92.0, 30.0], [1010.0, -238.0, 128.0, 40.0], [1262.0, -180.0, 74.0, 24.0], [742.0, -276.0, 58.0, 26.0], [2002.0, -214.0, 60.0, 22.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	for e in [[760.0, 566.0, 110.0, 40.0], [980.0, 578.0, 150.0, 30.0], [1330.0, 560.0, 86.0, 46.0]]:
		k.mark(Kit.K.DAMP, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 0.8)
	for e in [[852.0, 470.0, 12.0, 50.0], [880.0, 452.0, 9.0, 32.0], [1194.0, 520.0, 13.0, 78.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), AXIS + E1[3] * 0.74 + 16.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, WET, 0.85, Vector4(5.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(2136.0, 496.0, AXIS + E2[3] * 0.74 + 16.0), Vector2(12.0, 54.0), Kit.F.WALL, WET, 0.7, Vector4(5.0, 0.4, 0.0, 0.0))
	# 관이 벽을 뚫고 나온 자리에서 흘러내린 물
	for e in [[1418.0, 206.0, 13.0, 86.0], [672.0, 244.0, 10.0, 60.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, WET, 0.6, Vector4(6.0, 0.4, 0.0, 0.0))
	# 증기가 식어 떨어진 물. 분출구마다 치우친 쪽이 다르다
	for e in [[380.0, 36.0, 50.0], [900.0, -28.0, 42.0], [1380.0, 30.0, 36.0], [1760.0, -40.0, 54.0], [2360.0, 26.0, 40.0], [2820.0, -22.0, 34.0], [3250.0, 34.0, 44.0], [3700.0, -30.0, 38.0], [4100.0, 24.0, 48.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]) + float(e[1]), gy, -54.0), Vector2(float(e[2]), 15.0), Kit.F.TOP, Color.BLACK, 0.9)
	# 홀로 드나든 수레의 바퀴 자국과 제어반 앞에 선 발자취
	for e in [[262.0, -250.0, 170.0], [262.0, -208.0, 170.0]]:
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), 7.0), Kit.F.TOP, Color.BLACK, 0.6, Vector4(3.6, 0.0, 0.0, 0.0), 52.0)
	k.mark(Kit.K.SCUFF, Vector3(2330.0, gy, -372.0), Vector2(70.0, 20.0), Kit.F.TOP, Color(0.10, 0.105, 0.10), 0.5)
	k.mark(Kit.K.OIL, Vector3(2966.0, gy, -186.0), Vector2(40.0, 15.0), Kit.F.TOP, Color.BLACK, 0.6)
	# 뜨거운 쪽은 김이 마르면서 남긴 흰 물때가 앉는다. 타일 벽의 김이 닿는 높이와 관이 드나드는 자리에 몰려 있다
	_in("wall")
	for e in [[3540.0, 330.0, 70.0, 60.0], [4030.0, 380.0, 84.0, 52.0], [3820.0, 500.0, 120.0, 34.0]]:
		k.mark(Kit.K.SALT, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, LIME, 0.7)
	for e in [[3648.0, 250.0, 12.0, 124.0], [3776.0, 210.0, 10.0, 84.0], [4022.0, 268.0, 14.0, 142.0], [3300.0, 260.0, 12.0, 100.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, WET, 0.7, Vector4(5.0, 0.4, 0.0, 0.0))
	_in("near")
	k.mark(Kit.K.RUN, Vector3(4412.0 + 60.0, 240.0, -16.0), Vector2(14.0, 110.0), Kit.F.WALL, WET, 0.5, Vector4(6.0, 0.4, 0.0, 0.0))
	k.letters("e1", Vector3(1000.0, E1[2], AXIS + E1[3]), 34.0, Kit.F.WALL, Color(0.19, 0.225, 0.235), 0.78)
	k.letters("e2", Vector3(2510.0, E2[2], AXIS + E2[3]), 40.0, Kit.F.WALL, Color(0.235, 0.232, 0.205), 0.78)
	k.letters("e3", Vector3(3740.0, E3[2], AXIS + E3[3]), 28.0, Kit.F.WALL, Color(0.245, 0.205, 0.145), 0.78)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	for i in SPOTS.size():
		c.highbay(SPOTS[i][0], 26.0, float(SPOTS[i][1]), TOPS[i] + Cool.SOLE, {"group": G.TOP, "inner": 34.0, "outer": 60.0})
	c.fill(-200.0, 4800.0, 150.0, 0.32, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
	# 둘째 교환기의 덮개를 비추는 작업등. 덮개를 열고 관 다발을 빼내는 자리다
	c.bulkhead(Vector3(1786.0, 166.0, BACK), 6.0, 90.0, 40.0, {"group": G.ENTRY, "col": Cool.WHITE})
	# 들어온 문 위의 등
	k.kind = Kit.LENS
	k.solid(Vector3(44.0, 488.0, -340.0), Vector3(47.0, 493.0, -316.0), Kit.M.LAMP, {"tint": Cool.TUBE, "b": Vector4(5.0, 0.0, 0.0, 0.0)}, {"sides": "r"})
	k.kind = Kit.SOLID
	k.rect_light(Vector3(53.0, 494.0, -328.0), Vector3(0.0, 0.0, 11.0), Vector3(2.4, 0.0, 0.0), Vector3(0.30, 0.95, 0.06), Cool.WHITE, 60.0, 66.0, 88.0, G.ENTRY)

func _wheels() -> void:
	_in("near", "rotor", Kit.MOVER)
	c.vanes(PORT.x, PORT.y, AXIS + E2[3] + 15.0, PORT.z)
	k.rect_light(Vector3(PORT.x, PORT.y - 200.0, 300.0), Vector3(300.0, 0.0, 0.0), Vector3(0.0, 300.0, 0.0), Vector3(0.0, 0.2, -1.0), Color.WHITE, 0.6, 88.0, 89.0, G.PLAIN)
	_in("near")
