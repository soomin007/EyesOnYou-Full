extends RefCounted

# 냉각동의 셋째 방(2막). 데워진 공기를 하늘로 내보내는 배기 스택의 밑동이다. 앞의 두 방을 지나온 덕트가 여기서 끝난다.
#   덕트실(왼쪽)   천장이 낮고 덕트가 머리 위를 덮는다. 켜진 등이 없고, 오른쪽의 트인 데에서 빛이 넘어온다
#   스택(가운데)   여덟 모로 꺾인 콘크리트 굴뚝의 속. 꼭대기의 구멍에서 빛 한 줄기가 떨어져 젖은 바닥에 닿는다. 안쪽 벽에는 사람 키의 일곱 배인 배기 팬이 돌고,
#                  날개 사이로 밤하늘과 올라가는 김이 보인다
#   밸브실(오른쪽) 다시 천장이 낮다. 배기구 문을 여는 압축 공기가 공기통에서 위쪽 배관을 타고 밸브를 지나 문으로 간다
#
# 게임과 맞물리는 자리는 배치 자료(MapsWater._cooling_exhaust)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const BACK: float = -430.0          # 덕트실과 밸브실의 뒷벽
const PIER: float = -130.0          # 스택의 옆벽이 앞에서 잘린 자리
const SIDE: float = -330.0          # 옆벽이 비스듬히 꺾이는 깊이
const DEEP: float = -690.0          # 스택의 안쪽 벽
const CEIL: float = 0.6             # 벽은 천장에서 이만큼 밑에서 끝낸다
const UP: float = -300.0            # 짓는 가장 높은 곳
const TOPS: Array = [30.0, 14.0]    # 덕트실과 밸브실의 천장
const LEFT: Vector2 = Vector2(1006.0, 1064.0)        # 스택의 왼쪽 벽. 바깥 면과 안쪽 면의 x
const RIGHT: Vector2 = Vector2(2206.0, 2264.0)       # 오른쪽 벽. 안쪽 면과 바깥 면의 x
const FLAT: Vector2 = Vector2(1336.0, 1966.0)        # 안쪽 벽의 두 끝

const FAN: Vector3 = Vector3(1700.0, 205.0, 190.0)   # 배기 팬의 가운데와 날개의 반지름
const SUN: Vector2 = Vector2(1420.0, -300.0)         # 빛줄기가 떨어지는 자리의 x 와 z
const RING: float = 428.0                            # 스택의 안쪽을 한 바퀴 도는 점검 링의 윗면
const RINGS: Array = [Vector2(1108.0, -130.0), Vector2(1108.0, -315.0), Vector2(1358.0, -646.0), Vector2(1944.0, -646.0), Vector2(2162.0, -316.0), Vector2(2162.0, -130.0)]      # 링의 안쪽 가장자리가 지나는 x 와 z
const GRATE: Rect2 = Rect2(1294.0, -410.0, 252.0, 216.0)      # 빗물이 빠지는 바닥 그레이팅. x 와 z 로 적는다
const PIT: Array = [1216.0, 1650.0, -480.0]          # 그 밑의 집수 구덩이. 왼쪽과 오른쪽 벽의 x 와 뒷벽의 z
const LINE: Vector3 = Vector3(212.0, -262.0, 22.0)   # 위쪽 배관의 높이와 깊이와 반지름
const GATE: Vector2 = Vector2(2806.0, 2874.0)        # 배기구 문이 달린 벽의 두 면
const END: float = 3018.0                            # 나가는 문이 달린 끝 벽의 왼쪽 면

# 빛 묶음(비트)
enum G { SUN = 1, SKY = 2, SPILL = 4, DOOR = 8, LOW = 16, FILL = 32, VALVE = 64, ENTRY = 128, PLAIN = 256, PLUME = 512 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var w: RefCounted = null
var map: Dictionary = MapData.room("route_cooling", 2)
var gy: float = MapData.ground_y(map)
var foot: float = gy - Cool.SOLE      # 바닥에 선 것의 발. 바닥에 박지 않는다
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ G.PLAIN, "fog_lights": G.LOW,
		"fog": 0.00080, "fog_g": 0.40, "amb": Vector4(0.0029, 0.0034, 0.0031, 0.024),
		"fog_tint": Vector4(0.88, 1.0, 0.94, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"sky": {"scale": 2.0, "spp": 16, "fog": 0.0, "fog_lights": 0, "clean": [], "far": 110000.0, "together": 1.0},
		"far": {"scale": 2.2, "spp": 64, "fog": 0.0, "fog_lights": 0, "far": 40000.0, "together": 0.05},
		"mid": {"scale": 1.0, "spp": 72},
		"near": {"scale": 1.7, "spp": 100},
		"low": {"scale": 1.0, "spp": 260},
		"fan": {"spp": 160, "lights": G.PLAIN},      # 도는 그림이라 고른 빛 아래에서 굽는다
	}

func beams() -> Array:
	# 스택의 꼭대기에서 떨어지는 빛줄기 하나. 뒤의 벽 쪽과 앞쪽에 나누어 얹어, 그 사이에 선 것이 빛 속에 반쯤 잠기게 한다
	return [
		{"name": "sun", "from": Vector3(SUN.x, -900.0, SUN.y), "to": Vector3(SUN.x, gy, SUN.y), "wide": 8.0, "stop": DEEP, "fog": 0.0056, "fog_lights": G.SUN, "behind": -120.0, "order": [[-560.0, 0.45], [-120.0, 0.55]], "soft": [4.0, 20.0, 60.0]},
		{"name": "drain", "from": Vector3(SUN.x, gy + 6.0, SUN.y), "to": Vector3(SUN.x, gy + 242.0, SUN.y), "wide": 28.0, "floor": gy + 242.0, "stop": float(PIT[2]), "fog": 0.0030, "fog_lights": G.SUN, "order": [[-100.0, 1.0]], "soft": [2.0, 130.0, 40.0]},
		{"name": "plume", "from": Vector3(1610.0, 780.0, -1500.0), "to": Vector3(1740.0, -560.0, -1500.0), "wide": 9.0, "floor": 760.0, "stop": -2100.0, "fog": 0.0020, "fog_lights": G.PLUME, "behind": -900.0, "order": [[-1400.0, 1.0]], "soft": [60.0, 60.0, 90.0]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": [{"sprite": "fan", "at": [FAN.x, FAN.y], "spin": 0.55}]}

func spots() -> Dictionary:
	return {"fan": {"at": [FAN.x, FAN.y], "moves": [[0.0, 0.0]]}}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Cool.new(kit)
	w = Water.new(kit)
	_outside()
	_in("near")
	_floor()
	_walls()
	_stack()
	_ring()
	_fan()
	_ducts()
	_valves()
	_decks()
	_exit()
	_stains()
	_lights()
	c.sump(map, G.LOW, G.FILL, PIT, {"piers": [-60.0, 470.0, 2210.0, 2640.0, 3180.0], "hang": [96.0, 330.0, 640.0, 930.0], "lamps": [[250.0, 40.0], [860.0, 22.0], [2020.0, 30.0], [2480.0, 40.0], [2960.0, 24.0]], "valves": [2400.0], "tint": 0.14, "pools": [[1262.0, -300.0, 74.0, 120.0], [1530.0, -214.0, 150.0, 58.0], [1600.0, -400.0, 70.0, 60.0], [1400.0, -440.0, 90.0, 30.0]]})
	_wheel()

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 0.95, side: float = 124.0) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(side, 96.0, 0.9, 0.7), "wear": 0.6, "r": 1.2, "seed": 37}

# ── 팬의 날개 사이로 보이는 밖 ─────────────────────────────────

func _outside() -> void:
	const FAR: float = 372.0      # 먼 것들의 밑동. 팬의 아래 테에 가린다
	var night: RefCounted = Night.new(k, gy)
	night.sky({"top": Color(0.0050, 0.0080, 0.0070), "low": Color(0.0200, 0.0268, 0.0232), "glow": Color(0.0200, 0.0190, 0.0140), "reach": 90.0, "clouds": 0.7, "horizon": 316.0})
	night.works(-40.0, 1300.0, FAR, 270.0, 0.86, {"tanks": 3, "stacks": 4, "columns": 4, "sparks": 12, "seed": 11, "mist": 40.0})

# ── 껍데기 ────────────────────────────────────────────────

func _floor() -> void:
	# 게임 면의 바닥은 그레이팅의 앞까지만 깔고, 그 뒤는 구멍을 비워 두고 세 토막으로 잇는다
	var top: Dictionary = {"b": Vector4(176.0, 0.18, 0.0, 0.0), "seed": 5}
	var z1: float = GRATE.end.y
	ground = p.ground(map, z1, EDGE, {"drain": false, "top": top})
	k.reopen(ground)
	var skin_: Dictionary = {"tint": Parts.CONC * 1.05, "wear": 0.7, "r": 0.8}.merged(top)
	for e in [[-400.0, DEEP - 44.0, LEFT.x + 20.0, z1 - 3.0], [RIGHT.y - 20.0, DEEP - 44.0, wide + 200.0, z1 - 3.0]]:
		k.block(Vector3(float(e[0]), gy, float(e[1])), Vector3(float(e[2]), gy + 60.0, float(e[3])), Kit.M.FLOOR, skin_)
	# 스택의 바닥은 비를 맞아 젖어 있다
	skin_ = skin_.merged({"tint": Parts.CONC * 0.86, "b": Vector4(176.0, 0.62, 0.0, 0.0)}, true)
	for e in [[LEFT.x + 20.0, DEEP - 44.0, GRATE.position.x, z1 - 3.0], [GRATE.end.x, DEEP - 44.0, RIGHT.y - 20.0, z1 - 3.0], [GRATE.position.x, DEEP - 44.0, GRATE.end.x, GRATE.position.y]]:
		k.block(Vector3(float(e[0]), gy, float(e[1])), Vector3(float(e[2]), gy + 60.0, float(e[3])), Kit.M.FLOOR, skin_)
	k.block(Vector3(LEFT.y, gy - 0.3, z1 - 3.0), Vector3(RIGHT.x, gy + 20.0, 3.0), Kit.M.FLOOR, skin_)
	# 빗물이 빠지는 그레이팅. 빛줄기의 한가운데에 있어서 빛이 바닥 밑의 물까지 내려간다
	var mid := Vector3(GRATE.get_center().x, gy + 3.0, GRATE.get_center().y)
	k.put(Kit.S.GRATE, mid, Vector3(GRATE.size.x * 0.5, 3.6, GRATE.size.y * 0.5), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.1, "wear": 0.5, "takes": false, "a": Vector4(14.0, 1.7, 55.0, 1.5), "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	for e in [[GRATE.position.x - 5.0, GRATE.position.y - 5.0, GRATE.end.x + 5.0, GRATE.position.y], [GRATE.position.x - 5.0, z1, GRATE.end.x + 5.0, z1 + 5.0], [GRATE.position.x - 5.0, GRATE.position.y, GRATE.position.x, z1], [GRATE.end.x, GRATE.position.y, GRATE.end.x + 5.0, z1]]:
		p.plate(Vector3(float(e[0]), gy - 0.8, float(e[1])), Vector3(float(e[2]), gy + 6.0, float(e[3])), Cool.MACHINE * 1.2, 0.5)
	k.close()
	(k.masses[ground] as Dictionary)["lo"] = Vector3(-400.0, gy, DEEP - 44.0)
	# 그레이팅의 살 사이로 보이는 구멍의 안쪽 벽. 바닥 덩어리는 윗면과 앞면만 구우므로 따로 세운다
	var cut: Dictionary = {"tint": Parts.CONC * 0.5, "b": Vector4(1000.0, 400.0, 1.0, 1.0), "wear": 0.4, "seed": 63}
	var r: Rect2 = GRATE
	k.solid(Vector3(r.position.x, gy + 7.4, r.position.y - 8.0), Vector3(r.end.x, gy + 68.0, r.position.y + 0.6), Kit.M.CONCRETE, cut, {"sides": ""})
	k.solid(Vector3(r.position.x - 8.0, gy + 7.4, r.position.y), Vector3(r.position.x + 0.6, gy + 68.0, z1), Kit.M.CONCRETE, cut, {"sides": "r"})
	k.solid(Vector3(r.end.x - 0.6, gy + 7.4, r.position.y), Vector3(r.end.x + 8.0, gy + 68.0, z1), Kit.M.CONCRETE, cut, {"sides": "l"})

func _roof(x0: float, x1: float, y: float, step: String) -> void:
	var o: Dictionary = _conc(0.62)
	o["b"] = Vector4(124.0, 96.0, 0.3, 0.0)      # 천장 밑면은 비를 맞지 않아 젖은 자리가 없다
	k.solid(Vector3(x0, y - 26.0, BACK - 40.0), Vector3(x1, y, EDGE), Kit.M.CONCRETE, o, {"sides": "b" + step})
	k.solid(Vector3(x0, UP, PIER - 1.0), Vector3(x1, y - 22.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43}, {"sides": step})
	c._core(Vector3(x0, UP, BACK - 40.0), Vector3(x1, y - 22.0, PIER - 1.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})

func _walls() -> void:
	var o: Dictionary = _conc()
	k.solid(Vector3(-400.0, TOPS[0] + CEIL, BACK - 50.0), Vector3(40.0, foot, -60.0), Kit.M.CONCRETE, _conc(0.9), {"sides": "r"})
	k.solid(Vector3(40.0, TOPS[0] + CEIL, BACK - 40.0), Vector3(LEFT.x, gy, BACK), Kit.M.CONCRETE, o, {"sides": ""})
	k.solid(Vector3(RIGHT.y, TOPS[1] + CEIL, BACK - 40.0), Vector3(wide + 260.0, gy, BACK), Kit.M.CONCRETE, o, {"sides": ""})
	# 스택의 두 옆벽. 안쪽 면은 하늘까지 이어지고 바깥 면은 천장에서 끝난다
	k.solid(Vector3(LEFT.x, UP, SIDE), Vector3(LEFT.y, foot, PIER), Kit.M.CONCRETE, _conc(1.0, 1000.0), {"sides": "r"})
	k.solid(Vector3(LEFT.x - 1.0, TOPS[0] + CEIL, BACK - 40.0), Vector3(LEFT.x + 20.0, foot, PIER - 0.5), Kit.M.CONCRETE, _conc(1.0, 1000.0), {"sides": "l"})
	k.solid(Vector3(RIGHT.x, UP, SIDE), Vector3(RIGHT.y, foot, PIER), Kit.M.CONCRETE, _conc(1.0, 1000.0), {"sides": "l"})
	k.solid(Vector3(RIGHT.y - 20.0, TOPS[1] + CEIL, BACK - 40.0), Vector3(RIGHT.y + 1.0, foot, PIER - 0.5), Kit.M.CONCRETE, _conc(1.0, 1000.0), {"sides": "r"})
	# 배기구 문이 달린 벽
	k.solid(Vector3(GATE.x, TOPS[1] + CEIL, BACK - 40.0), Vector3(GATE.y, foot, -66.0), Kit.M.CONCRETE, _conc(0.95, 1000.0), {"sides": "lr"})
	_in("mid")
	_roof(-400.0, LEFT.x, TOPS[0], "r")
	_roof(RIGHT.y, wide + 260.0, TOPS[1], "l")
	_in("near")
	# 요원이 들어온 철문
	k.solid(Vector3(40.0, gy - 92.0, -352.0), Vector3(44.0, gy, -304.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.5, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(44.0, gy - 86.0, -347.0), Vector3(46.0, gy - 2.0, -309.0), Kit.M.PAINT, {"tint": Cool.PANEL * 1.1, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4}, {"sides": "r"})

# 여덟 모로 꺾인 굴뚝의 안쪽. 비스듬한 두 면과 팬이 달린 안쪽 면이다.
func _stack() -> void:
	var o: Dictionary = {"tint": Parts.CONC * 0.56, "b": Vector4(150.0, 96.0, 1.0, 0.9), "wear": 0.7, "r": 0.4, "seed": 51}
	c.slant(Vector2(LEFT.y, SIDE), Vector2(FLAT.x, DEEP), UP, foot, Kit.M.CONCRETE, o)
	c.slant(Vector2(FLAT.y, DEEP), Vector2(RIGHT.x, SIDE), UP, foot, Kit.M.CONCRETE, o)
	var a: float = FLAT.x - 34.0
	var b: float = FLAT.y + 34.0
	k.card(DEEP)
	k.put(Kit.S.HOLED, Vector3((a + b) * 0.5, (UP + gy) * 0.5, DEEP - 20.0), Vector3((b - a) * 0.5, (gy - UP) * 0.5, 20.0), Kit.M.CONCRETE, o.merged({"a": Vector4(FAN.x - (a + b) * 0.5, FAN.y - (UP + gy) * 0.5, FAN.z + 6.0, 0.0)}))
	k.uncard()

# 스택의 안쪽을 도는 점검 링. 벽에 박은 까치발 위에 놓여 팬의 밑을 지나고, 왼쪽 끝이 앞의 넓은 발판으로 이어진다.
func _ring() -> void:
	p.ladder(1941.0, UP, RING - 2.0, DEEP + 16.0, 9.0, Cool.MACHINE)
	# 벽을 타고 내려온 빗물을 모아 바닥으로 내리는 홈통
	k.card(-494.0)
	k.bar(Kit.S.CYL, Vector3(2072.0, UP, -494.0), Vector3(2072.0, foot - 12.0, -494.0), 8.0, 8.0, Kit.M.PAINT, {"tint": Cool.MACHINE, "wear": 0.5})
	for y in [-210.0, -40.0, 96.0, 262.0, 540.0]:
		k.block(Vector3(2062.0, float(y) - 3.0, -506.0), Vector3(2082.0, float(y) + 3.0, -485.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.4, "wear": 0.5})
	k.uncard()
	var rail := Color(0.030, 0.034, 0.032)
	for i in RINGS.size() - 1:
		var a: Vector2 = RINGS[i]
		var b: Vector2 = RINGS[i + 1]
		if absf(a.y - b.y) < 1.0:
			k.solid(Vector3(FLAT.x - 4.0, RING, DEEP), Vector3(FLAT.y + 4.0, RING + 6.0, a.y), Kit.M.PLAIN, Cool.DULL, {"sides": "t"})
			p.railing(a.x, b.x, RING, a.y - 1.0, 35.0, 66.0, rail, 1.5, true)
			k.card(DEEP + 6.0)
			for x in [1404.0, 1548.0, 1700.0, 1846.0]:
				c.dull(Vector3(float(x), RING + 40.0, DEEP + 2.0), Vector3(float(x), RING + 6.0, a.y + 0.0), 2.0)
			k.uncard()
		else:
			c.walk(a, b, RING, rail)

func _fan() -> void:
	# 바람길. 안쪽으로 들어간 테들이 겹쳐 보여 둥근 굴처럼 읽힌다
	for z in [DEEP - 56.0, DEEP - 112.0, DEEP - 170.0]:
		k.card(float(z))
		k.put(Kit.S.HOLED, Vector3(FAN.x, FAN.y, float(z) - 3.0), Vector3(FAN.z + 110.0, FAN.z + 110.0, 3.0), Kit.M.PLAIN, {"tint": Color(0.040, 0.046, 0.043), "takes": false, "a": Vector4(0.0, 0.0, FAN.z + 1.0, 0.0)})
		k.uncard()
	# 바람을 모으는 앞 테. 둘레를 볼트로 벽에 물렸다
	k.card(DEEP + 12.0)
	k.put(Kit.S.TUBE, Vector3(FAN.x, FAN.y, DEEP + 4.0), Vector3(FAN.z + 22.0, 9.0, FAN.z + 22.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Cool.MACHINE * 1.3, "wear": 0.5, "r": 2.0, "a": Vector4(20.0, 0.0, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	for i in 28:
		var t: float = TAU * (float(i) + 0.5) / 28.0
		k.put(Kit.S.CYL, Vector3(FAN.x + cos(t) * (FAN.z + 14.0), FAN.y + sin(t) * (FAN.z + 14.0), DEEP + 14.0), Vector3(3.0, 1.6, 3.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Cool.MACHINE * 1.6, "wear": 0.5})
	k.uncard()
	# 축받이와 그것을 붙든 세 팔
	k.card(DEEP + 20.0)
	for t in [90.0, 214.0, 326.0]:
		var d := Vector3(cos(deg_to_rad(float(t))), sin(deg_to_rad(float(t))), 0.0)
		var at := Vector3(FAN.x, FAN.y, DEEP + 10.0)
		k.bar(Kit.S.BOX, at + d * 30.0, at + d * (FAN.z + 8.0), 8.0, 6.0, Kit.M.PAINT, {"tint": Cool.MACHINE * 0.9, "wear": 0.4, "r": 0.6})
	k.put(Kit.S.CYL, Vector3(FAN.x, FAN.y, DEEP + 8.0), Vector3(40.0, 14.0, 40.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Cool.MACHINE * 1.1, "wear": 0.4, "r": 4.0, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, Vector3(FAN.x, FAN.y, DEEP + 24.0), Vector3(17.0, 4.0, 17.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Cool.MACHINE * 1.4, "wear": 0.5, "r": 2.0})
	k.uncard()

# ── 덕트실 ────────────────────────────────────────────────

const AXIS: float = -250.0

func _ducts() -> void:
	var top: float = TOPS[0] + Cool.SOLE
	# 앞 방의 후드에서 온 덕트가 여기서 다른 가지와 모여 굵어진 뒤 스택으로 들어간다
	c.duct([Vector3(40.0, 112.0, AXIS), Vector3(290.0, 112.0, AXIS)], 42.0, {"hang": [150.0], "top": top, "wall0": true, "tint": Cool.SHEET * 0.8})
	c.reducer(290.0, 350.0, 112.0, AXIS, 42.0, 64.0, {"tint": Cool.SHEET * 0.8})
	c.duct([Vector3(350.0, 112.0, AXIS), Vector3(LEFT.x, 112.0, AXIS)], 64.0, {"hang": [470.0, 800.0], "top": top, "wall": true, "tint": Cool.SHEET * 0.8})
	c.scroll(640.0, 520.0, AXIS + 1.0, 62.0, 30.0, 112.0 + 64.0 + Cool.SOLE, foot, {"tint": Cool.SHEET * 0.62})
	# 쓰지 않아 철판으로 막아 놓은 덕트 구멍과 닫힌 댐퍼
	c.louver(112.0, 330.0, 236.0, 452.0, BACK + 16.0, 74.0, {"pitch": 36.0, "chord": 38.0, "posts": [220.0], "tint": Cool.MACHINE * 1.5, "stuck": {3: 52.0}})
	c.blank(866.0, 336.0, BACK, 70.0, Cool.MACHINE)
	# 송풍기의 제어반. 전선관이 천장에서 내려와 반을 지나 전동기로 간다
	p.cabinet(Vector3(730.0, 392.0, BACK), Vector3(778.0, 470.0, BACK + 26.0), Cool.MACHINE * 1.6)
	k.card(BACK + 27.0)
	c.pilot(Vector3(744.0, 404.0, BACK + 27.0), true)
	c.pilot(Vector3(753.0, 404.0, BACK + 27.0), false)
	c.gauge(Vector3(765.0, 410.0, BACK + 27.0), 6.0, -30.0)
	k.uncard()
	k.card(BACK + 2.0)
	p.conduit(Vector3(746.0, TOPS[0] + Cool.SOLE, BACK + 2.0), Vector3(746.0, 392.0, BACK + 2.0), 1.7)
	p.conduit(Vector3(762.0, 470.0, BACK + 2.0), Vector3(762.0, foot, BACK + 2.0), 1.7)
	p.conduit(Vector3(120.0, 494.0, BACK + 2.0), Vector3(762.0, 494.0, BACK + 2.0), 1.7)
	k.uncard()

# ── 밸브실 ────────────────────────────────────────────────

func _valves() -> void:
	var t: Color = Cool.HOT_TINT
	w.main_pipe([Vector3(RIGHT.y - 2.0, LINE.x, LINE.y), Vector3(GATE.x + 2.0, LINE.x, LINE.y)], LINE.z, gy, {"tint": t * 0.72, "saddle": false, "joint": 200.0, "wear": 0.45, "hang": TOPS[1] + Cool.SOLE})
	c.collar(Vector3(RIGHT.y + 2.0, LINE.x, LINE.y), LINE.z, Vector3.RIGHT, Cool.DARK, 10)
	c.collar(Vector3(GATE.x - 2.0, LINE.x, LINE.y), LINE.z, Vector3.RIGHT, Cool.DARK, 10)
	c.hand_valve(Vector3(2560.0, LINE.x, LINE.y), LINE.z, Vector3.RIGHT, {"tint": t * 0.8, "turn": 14.0})
	_air()
	k.solid(Vector3(2300.0, foot - 9.0, -360.0), Vector3(2420.0, foot, -240.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.9, "b": Vector4(1000.0, 400.0, 0.6, 0.6), "wear": 0.8, "r": 2.0, "seed": 61}, {"sides": "tlr"})
	c.receiver(2360.0, 292.0, foot - 9.0 - Cool.SOLE, -300.0, 46.0, {"tint": Cool.MACHINE * 1.1, "to": LINE.x + LINE.z - 3.0})

# 밸브를 지난 공기가 문을 들어 올리는 통으로 가는 가는 관. 굵은 배관에서 갈라져 올라간 뒤 앞으로 나와 문틀의 머리에 꽂힌다.
func _air() -> void:
	const X: float = 2752.0
	const TOP: float = 108.0
	const NEAR: float = -36.0
	const R: float = 5.0
	var t: Color = Cool.HOT_TINT * 0.62
	var o: Dictionary = {"wear": 0.5, "b": Vector4(0.8, 0.0, 0.0, 0.5)}
	k.card(LINE.y)
	c.rod(Vector3(X, TOP, LINE.y), Vector3(X, LINE.x - LINE.z + 3.0, LINE.y), R, t, Kit.M.PAINT, o)
	c.collar(Vector3(X, LINE.x - LINE.z - 7.0, LINE.y), R, Vector3.UP, t * 0.9)
	k.put(Kit.S.BALL, Vector3(X, TOP, LINE.y), Vector3.ONE * (R * 1.35), Kit.M.PAINT, {"tint": t}.merged(o))
	k.uncard()
	k.fold(Vector2(X, LINE.y), Vector2(X, NEAR), TOP - R * 1.6, TOP + R * 1.6)
	c.rod(Vector3(X, TOP, LINE.y), Vector3(X, TOP, NEAR), R, t, Kit.M.PAINT, o)
	k.unfold()
	k.card(NEAR)
	k.put(Kit.S.BALL, Vector3(X, TOP, NEAR), Vector3.ONE * (R * 1.35), Kit.M.PAINT, {"tint": t}.merged(o))
	c.rod(Vector3(X, TOP, NEAR), Vector3(2781.0, TOP, NEAR), R, t, Kit.M.PAINT, o)
	c.collar(Vector3(2777.0, TOP, NEAR), R, Vector3.RIGHT, t * 0.9)
	k.uncard()

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	var at: Array[Vector3] = c.decks(map)
	c.hung(at[0].x, at[0].y, at[0].z, TOPS[0] + Cool.SOLE, [at[0].x + 18.0, at[0].y - 18.0])
	_landing(at[1])
	_carriage(at[2])
	c.arm_deck(at[3].x, at[3].y, at[3].z, [2344.0, 2376.0], -255.0, -74.0, 70.0, 6.4, Cool.MACHINE * 1.3)
	c.stand(at[4].x, at[4].y, at[4].z, foot, -78.0, 6.4, {"rail": 33.0})

# 점검 링의 끝에 붙은 넓은 발판. 뒤쪽 보는 스택의 옆벽에 박은 까치발이 들고, 앞 귀퉁이는 위에서 내려온 봉이 붙든다.
func _landing(e: Vector3) -> void:
	var was: int = k._p.size()
	c._deck(e.x, e.y, e.z, -130.0, 6.4, {})
	c.steel(Vector3(LEFT.y + 1.0, e.z + 13.0, -136.0), Vector3(e.y - 4.0, e.z + 13.0, -136.0), 8.0, 6.0)
	c.bar(Vector3(LEFT.y + 2.0, e.z + 96.0, -136.0), Vector3(e.y - 40.0, e.z + 20.0, -136.0), 3.4, 4.0, Cool.DEEP * 1.3)
	for x in [e.x + 40.0, e.y - 16.0]:
		c.bar(Vector3(float(x), e.z + 8.0, -130.0), Vector3(float(x), e.z + 8.0, -4.0), 2.4, 4.0, Cool.DEEP * 1.2)
	for z in [-120.0, 1.0]:
		c.dull(Vector3(e.y - 16.0, UP, float(z)), Vector3(e.y - 16.0, e.z + 6.0, float(z)), 1.4)
	p.railing(e.x + 46.0, e.y - 1.0, e.z, -127.0, 33.0, 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	c.settle(was)

# 팬을 손볼 때 레일을 타고 오가는 대차. 판 밑에 갈아 끼울 날개 바퀴 하나를 싣고 있다. 레일은 두 분출구 사이에만 깔려 있고 양 끝에 멈춤쇠가 있다.
func _carriage(e: Vector3) -> void:
	c.stand(e.x, e.y, e.z, foot - 11.0, -92.0, 6.4, {"rail": 33.0, "brace": false})
	for z in [-86.0, -3.6]:
		k.card(float(z) + 4.0)
		k.block(Vector3(1708.0, foot - 2.4, float(z) - 3.0), Vector3(2012.0, foot, float(z) + 3.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.5, "takes": false, "r": 0.4})
		for x in [1711.0, 2009.0]:
			k.block(Vector3(float(x) - 3.0, foot - 11.0, float(z) - 4.0), Vector3(float(x) + 3.0, foot - 2.0, float(z) + 4.0), Kit.M.PAINT, {"tint": Cool.DEEP * 1.4, "wear": 0.6, "r": 0.6})
		for x in c._feet(e.x, e.y, e.z, 104.0, {}):
			k.put(Kit.S.CYL, Vector3(float(x), foot - 7.6, float(z)), Vector3(5.2, 2.6, 5.2), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.34, "takes": false})
		k.uncard()
	k.card(-88.0)
	c.wheel((e.x + e.y) * 0.5, 522.0, 60.0, -92.0, 7, Cool.MACHINE * 0.9)
	k.put(Kit.S.TUBE, Vector3((e.x + e.y) * 0.5, 522.0, -92.0), Vector3(63.0, 5.0, 63.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Cool.MACHINE, "wear": 0.5, "a": Vector4(3.0, 0.0, 0.0, 0.0)})
	k.uncard()

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = ground
	var from: int = k.masses.size()
	dev.mount(map, "cooling_2", BACK - 2.0, Kit.M.CONCRETE, _conc(0.9))
	for i in range(from, k.masses.size()):      # 끝 벽도 천장 밑에서 끝낸다. 벽이 조금만 천장 속으로 올라가도 둘 다 잘게 나뉜다
		var m: Dictionary = k.masses[i]
		if absf((m["lo"] as Vector3).x - END) > 1.0 or (m["hi"] as Vector3).y < gy - 100.0:
			continue
		m["lo"] = Vector3(END, TOPS[1] + CEIL, (m["lo"] as Vector3).z)
		for e in k._p:
			var at: Vector3 = e["at"]
			var h: Vector3 = e["h"]
			if int(e["own"]) == i and at.y - h.y < TOPS[1] + CEIL:
				var lo: float = minf(TOPS[1] + CEIL, at.y + h.y - 0.5)
				e["h"] = Vector3(h.x, (at.y + h.y - lo) * 0.5, h.z)
				e["at"] = Vector3(at.x, (at.y + h.y + lo) * 0.5, at.z)
	placed = dev.place(map, "cooling_2")

# ── 얼룩과 글자 ─────────────────────────────────────────────

func _stains() -> void:
	for e in [[1196.0, -236.0, 92.0, 46.0], [1650.0, -486.0, 150.0, 60.0], [1960.0, -262.0, 130.0, 44.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), gy, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	# 팬의 테와 까치발에서 흘러내린 물 자국, 바닥에 물이 고였던 높이
	for e in [[1548.0, 500.0, 34.0, 66.0], [1694.0, 512.0, 84.0, 78.0], [1846.0, 492.0, 30.0, 58.0], [1396.0, -20.0, 52.0, 230.0], [1846.0, 330.0, 44.0, 60.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), DEEP), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.030, 0.034, 0.030), 0.62, Vector4(17.0, 0.5, 0.0, 0.0))
	k.mark(Kit.K.TIDE, Vector3((FLAT.x + FLAT.y) * 0.5, gy - 15.0, DEEP), Vector2((FLAT.y - FLAT.x) * 0.5, 20.0), Kit.F.WALL, Color(0.17, 0.165, 0.135), 0.55)
	k.letters("stack", Vector3(1430.0, 342.0, DEEP), 44.0, Kit.F.WALL, Color(0.300, 0.330, 0.310), 0.86)
	k.letters("valve", Vector3(2532.0, 314.0, BACK), 34.0, Kit.F.WALL, Color(0.322, 0.355, 0.334), 0.96)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	# 스택의 꼭대기에서 떨어지는 빛. 아득히 위에 있어 거의 나란한 줄기로 내려온다
	k.rect_light(Vector3(SUN.x, -2600.0, SUN.y), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, 1.0, 0.0), Cool.WHITE, 80000.0, 1.9, 3.7, G.SUN)
	# 구멍을 덮은 댐퍼의 살. 화면에는 나오지 않고, 빛줄기 속에 옅은 그늘 몇 가닥으로만 보인다. 간격이 고르면 무늬가 되므로 살의 굵기와 기울기를 다르게 둔다
	k.unseen()
	for e in [[-64.0, 7.0, 12.0], [-8.0, 13.0, -9.0], [38.0, 5.0, 4.0], [74.0, 9.0, 17.0]]:
		k.put(Kit.S.BOX, Vector3(SUN.x + float(e[0]), -760.0, SUN.y), Vector3(float(e[1]), 3.0, 190.0), Kit.M.PLAIN, {"rot": Vector3(0.0, float(e[2]), 0.0), "tint": Color(0.01, 0.01, 0.01), "takes": false})
	k.unfold()
	# 밖에서 올라가는 김을 밑에서 비추는 등
	k.rect_light(Vector3(1600.0, 960.0, -1500.0), Vector3(60.0, 0.0, 0.0), Vector3(0.0, 0.0, 60.0), Vector3(0.10, -1.0, 0.0).normalized(), Cool.WHITE, 300.0, 7.0, 11.0, G.PLUME)
	# 위에서부터 벽을 타고 내려오며 스러지는 옅은 빛
	k.rect_light(Vector3(1640.0, -900.0, -380.0), Vector3(420.0, 0.0, 0.0), Vector3(0.0, 0.0, 240.0), Vector3(0.0, 1.0, 0.0), Cool.WHITE, 1.5, 30.0, 60.0, G.SKY)
	# 빛 웅덩이에서 옆방으로 넘어가는 빛. 옆벽이 앞에서 끊긴 자리로 들어와 덕트와 관의 배를 스친다
	for e in [[LEFT.x - 4.0, -1.0, 2.5], [RIGHT.y + 4.0, 1.0, 2.7]]:
		k.rect_light(Vector3(float(e[0]), 372.0, -30.0), Vector3(0.0, 0.0, 84.0), Vector3(0.0, 170.0, 0.0), Vector3(float(e[1]), -0.06, -0.30).normalized(), Cool.WHITE, float(e[2]), 60.0, 88.0, G.SPILL)
	c.bulkhead(Vector3(2640.0, 150.0, BACK), 6.0, 70.0, 40.0, {"group": G.VALVE, "col": Cool.WHITE})
	c.fill(-200.0, 3400.0, 150.0, 0.24, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
	# 들어온 문 위의 등
	k.kind = Kit.LENS
	k.solid(Vector3(44.0, 488.0, -340.0), Vector3(47.0, 493.0, -316.0), Kit.M.LAMP, {"tint": Cool.TUBE, "b": Vector4(5.0, 0.0, 0.0, 0.0)}, {"sides": "r"})
	k.kind = Kit.SOLID
	k.rect_light(Vector3(53.0, 494.0, -328.0), Vector3(0.0, 0.0, 11.0), Vector3(2.4, 0.0, 0.0), Vector3(0.30, 0.95, 0.06), Cool.WHITE, 60.0, 66.0, 88.0, G.ENTRY)

func _wheel() -> void:
	_in("near", "fan", Kit.MOVER)
	c.wheel(FAN.x, FAN.y, FAN.z, DEEP - 16.0, 7, Cool.MACHINE * 0.40)
	k.rect_light(Vector3(FAN.x, FAN.y - 200.0, 200.0), Vector3(300.0, 0.0, 0.0), Vector3(0.0, 300.0, 0.0), Vector3(0.0, 0.2, -1.0), Color.WHITE, 0.6, 88.0, 89.0, G.PLAIN)
	_in("near")
