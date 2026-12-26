extends RefCounted

# 무인 회랑(5막, 드라이브를 두고 나가는 길). 모두 비우고 떠난 시설의 회랑이다. 문은 전부 열려 있고, 문마다 그 방의 창으로 든 새벽빛이 바닥까지 뻗는다.
# 마지막의 큰 문은 바깥으로 나지만 쇠창살이 내려져 있다. 바깥이 보이는 환한 문이 그냥 열려 있으면 그 앞을 지나갈 수밖에 없는 사람이 그것을 출구로 읽는다. 나가는 문은 그 옆의 것이다.
# 바닥은 왼쪽에서 오른쪽으로 다섯 번 낮아지고 천장은 그만큼 높아진다. 새벽빛은 옅은 청백에서 살구색으로 바뀌며 끝으로 갈수록 밝아진다.
# 벽에는 아무것도 걸려 있지 않다. 떼어 낸 자리의 자국과, 빈 방에 남은 책상 하나와 의자 둘이 전부다. 머리 위의 관 한 줄은 바닥이 낮아져도 수평을 지키며 끝까지 간다.
# 감시병처럼 보이는 그림자와 가시처럼 보이는 바닥은 게임이 그린다(VEIL 이 거짓이라고 알려 주는 것들). 방 그림에는 넣지 않는다.
#     python tools/bake/bake.py shoot escape_leave_0 --res 0.5 --spp 0.12
#     python tools/bake/bake.py view escape_leave_0 <그림.jpg> --cam "640,440;1600,504;2400,536;3160,600"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Exit: GDScript = preload("res://tools/bake/parts/Exit.gd")

const ROOM: String = "escape_leave_0"
const LEFT: float = -320.0
const RIGHT: float = 4120.0
const GROUND: float = 760.0
const EDGE: float = 9.0
const BACK: float = -210.0          # 회랑의 뒷벽
const THICK: float = 34.0           # 뒷벽의 두께
const FAR: float = -640.0           # 빈 방들의 창이 난 벽
const LEVEL: float = 268.0          # 머리 위로 지나는 관의 높이
const END: float = 3618.0           # 나가는 문이 달린 벽의 왼쪽 끝
# 단마다 [왼쪽 끝, 오른쪽 끝, 바닥, 천장]
const RUNS: Array = [[LEFT, 680.0, 600.0, 250.0], [680.0, 1300.0, 632.0, 212.0], [1300.0, 1920.0, 664.0, 174.0], [1920.0, 2540.0, 696.0, 136.0], [2540.0, 3160.0, 728.0, 98.0], [3160.0, RIGHT, 760.0, 60.0]]
# 열린 문 [가운데 x, 폭, 높이, 단, 창의 가운데가 문에서 비킨 거리, 빛의 세기]
const DOORS: Array = [[262.0, 116.0, 236.0, 0, 30.0, 0.50], [1000.0, 128.0, 250.0, 1, -40.0, 0.58], [1500.0, 190.0, 286.0, 2, 24.0, 0.80], [2110.0, 132.0, 262.0, 3, -30.0, 0.66], [2742.0, 212.0, 320.0, 4, 20.0, 0.92], [3392.0, 250.0, 372.0, 5, 0.0, 1.20]]

# 빛 묶음(비트)
enum G { DAWN = 1, DOOR = 2, FILL = 4, SKY = 8 }

var k: RefCounted = null
var p: RefCounted = null
var e: RefCounted = null
var map: Dictionary = MapData.room("route_escape_leave", 0)
var placed: Array[String] = []
var floors: Array[int] = []

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": 0,
		"fog": 0.00042, "fog_g": 0.42, "amb": Vector4(0.0040, 0.0042, 0.0052, 0.030),
		"fog_tint": Vector4(0.95, 0.97, 1.0, 0.0), "fog_room": Vector4(240.0, 1000.0, 0.30, 0.6),
	}

func zones() -> Dictionary:
	return {
		"sky": {"scale": 1.0, "spp": 24, "far": 90000.0, "fog": 0.0, "together": 1.0},
		"far": {"scale": 1.4, "spp": 64, "far": 9000.0, "together": 0.01},
		"mid": {"scale": 1.5, "spp": 80},
		"bars": {"scale": 1.5, "spp": 48, "lights": 0xFFFF ^ G.DAWN},      # 바깥으로 난 문의 창살. 등진 빛 앞의 검은 윤곽으로 남는다
		"near": {"scale": 1.5, "spp": 64},
		"lit": {"scale": 1.5, "spp": 48},
		"low": {"scale": 0.8, "spp": 48},
	}

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 26.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	e = Exit.new(kit)
	_outside()
	k.zone = "near"
	_shell()
	_ribs()
	_services()
	_marks()
	_doors()
	_lamps()
	e.chill()
	_exit()
	_lights()

# 새벽하늘의 빛깔. 왼쪽은 옅은 청백이고 오른쪽 끝은 살구색이다
static func dawn(x: float) -> Color:
	return Color(0.700, 0.830, 1.0).lerp(Color(1.0, 0.800, 0.560), clampf(x / 3800.0 * 1.15 - 0.10, 0.0, 1.0))

func plaster(tone: float, seed_: int) -> Dictionary:
	return e.skin(Color(0.165, 0.167, 0.176) * tone, Vector4(0.0, 0.0, 0.35, 0.15), seed_)

func _shell() -> void:
	var tile: Dictionary = e.skin(Color(0.180, 0.182, 0.192), Vector4(118.0, 0.25, 0.0, 0.0), 71).merged({"mat": Kit.M.FLOOR})
	floors = e.climb(RUNS, BACK, EDGE, {"floor": tile, "riser": e.stone(0.9, 56), "roof": e.stone(0.75, 53), "fill": e.skin(Color(0.040, 0.041, 0.046), Vector4(140.0, 96.0, 0.5, 0.55), 43)})
	for i in RUNS.size():
		var r: Array = RUNS[i]
		var y: float = float(r[2])
		var gaps: Array = []
		for d in DOORS:
			if int(d[3]) == i:
				gaps.append(e.door_frame(float(d[0]), float(d[1]) * 0.5, y - float(d[2]), y, BACK, THICK, Exit.IRON * 2.0))
		e.wall_with(float(r[0]), float(r[1]), float(r[3]), y, BACK, Kit.M.CONCRETE, plaster(1.0, 63 + i), gaps, THICK)
		_trim(i, gaps)

# 벽널의 이음매와 허리 아래의 짙은 칠과 걸레받이. 문이 난 데는 비운다
func _trim(i: int, gaps: Array) -> void:
	var r: Array = RUNS[i]
	var y: float = float(r[2])
	var spans: Array = [[float(r[0]), float(r[1])]]
	for g in gaps:
		var h: Rect2 = (g as Rect2).grow_individual(5.0, 0.0, 5.0, 0.0)
		spans = [[float(r[0]), h.position.x], [h.end.x, float(r[1])]]
	k.card(BACK + 1.0)
	for s in spans:
		var a: float = float(s[0])
		var b: float = float(s[1])
		k.block(Vector3(a, y - 100.0, BACK), Vector3(b, y - 13.0, BACK + 0.5), Kit.M.PAINT, {"tint": Exit.COAT * 1.25, "wear": 0.12, "r": 0.0, "b": Vector4.ZERO, "takes": true, "seed": 64 + i})
		k.block(Vector3(a, y - 13.0, BACK), Vector3(b, y, BACK + 2.2), Kit.M.PAINT, e.iron(1.1, {"wear": 0.12, "b": Vector4.ZERO}))
		k.block(Vector3(a, y - 262.0, BACK), Vector3(b, y - 260.4, BACK + 0.6), Kit.M.PLAIN, {"tint": Color(0.05, 0.05, 0.055), "takes": false})
	k.uncard()

# 떼어 낸 자리의 자국. 게시판과 액자가 걸려 있던 네모만 벽보다 덜 바랬고, 나사 구멍이 네 귀에 남았다
func _marks() -> void:
	k.card(BACK + 1.0)
	for q in [[60.0, 414.0, 44.0, 30.0, 0], [604.0, 430.0, 26.0, 34.0, 0], [1196.0, 452.0, 48.0, 32.0, 1], [1786.0, 478.0, 62.0, 36.0, 2], [2408.0, 510.0, 30.0, 40.0, 3], [3040.0, 538.0, 54.0, 34.0, 4]]:
		var x: float = float(q[0])
		var y: float = float(q[1])
		k.block(Vector3(x - float(q[2]), y - float(q[3]), BACK), Vector3(x + float(q[2]), y + float(q[3]), BACK + 0.4), Kit.M.CONCRETE, plaster(1.32, 70 + int(q[4])))
		for s in [[-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0], [1.0, 1.0]]:
			e.disc(Vector3(x + (float(q[2]) - 5.0) * float(s[0]), y + (float(q[3]) - 5.0) * float(s[1]), BACK + 0.5), 1.3, 0.3, Kit.M.PLAIN, {"tint": Color(0.01, 0.01, 0.012), "takes": false})
	k.uncard()

# 층이 지는 자리마다 천장의 턱을 받치는 콘크리트 테
func _ribs() -> void:
	for i in range(1, RUNS.size()):
		var a: Array = RUNS[i - 1]
		var x: float = float(a[1])
		k.solid(Vector3(x - 26.0, float(a[3]), BACK), Vector3(x - 0.3, float(a[2]), BACK + 14.0), Kit.M.CONCRETE, e.stone(1.0, 52), {"sides": "lr"})

# 수평으로 끝까지 가는 관과 전선관 두 줄. 문마다 문을 붙들고 있는 함으로 전선관이 한 줄씩 내려온다. 모든 문이 열려 있는 것은 이 함들이 한꺼번에 문을 놓지 않기 때문이다
func _services() -> void:
	var z: float = BACK + 24.0
	k.card(z + 7.0)
	p.pipe(Vector3(LEFT, LEVEL, z), Vector3(END, LEVEL, z), 6.0, Exit.IRON * 2.6, 190.0, 0.12)
	for h in [15.0, 20.0]:
		k.bar(Kit.S.CYL, Vector3(LEFT, LEVEL + float(h), z), Vector3(END, LEVEL + float(h), z), 1.7, 1.7, Kit.M.GALV, {"tint": Exit.IRON * 2.0, "r": 0.2, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
	for x in [-150.0, 96.0, 372.0, 560.0, 805.0, 1130.0, 1370.0, 1668.0, 1836.0, 2010.0, 2262.0, 2470.0, 2618.0, 2905.0, 3066.0, 3240.0, 3530.0]:
		k.block(Vector3(float(x) - 2.6, LEVEL - 10.0, BACK), Vector3(float(x) + 2.6, LEVEL + 24.0, BACK + 3.0), Kit.M.PAINT, e.iron(1.5, {"wear": 0.12, "b": Vector4.ZERO}))
		for h in [-9.0, 8.0, 22.0]:
			k.block(Vector3(float(x) - 2.6, LEVEL + float(h) - 1.0, BACK), Vector3(float(x) + 2.6, LEVEL + float(h) + 1.0, z + 6.0), Kit.M.PAINT, e.iron(1.5, {"wear": 0.12, "b": Vector4.ZERO}))
	k.uncard()
	k.card(BACK + 9.0)
	for d in DOORS:
		var x: float = float(d[0]) + float(d[1]) * 0.5 + 34.0
		var top: float = float(RUNS[int(d[3])][2]) - float(d[2])
		k.block(Vector3(x - 9.0, top + 12.0, BACK), Vector3(x + 9.0, top + 38.0, BACK + 9.0), Kit.M.PAINT, e.iron(2.8, {"wear": 0.12, "r": 1.2, "b": Vector4.ZERO}))
		k.block(Vector3(x - 6.0, top + 16.0, BACK + 8.6), Vector3(x + 6.0, top + 34.0, BACK + 9.4), Kit.M.PAINT, e.iron(2.2, {"wear": 0.1, "b": Vector4.ZERO}))
		k.block(Vector3(x - 1.4, LEVEL + 20.0, BACK + 1.0), Vector3(x + 1.4, top + 13.0, BACK + 4.0), Kit.M.PAINT, e.iron(2.0, {"wear": 0.12, "b": Vector4.ZERO}))
		k.block(Vector3(x - 26.0, top + 23.6, BACK + 1.0), Vector3(x - 8.0, top + 26.4, BACK + 4.0), Kit.M.PAINT, e.iron(2.0, {"wear": 0.12, "b": Vector4.ZERO}))
	k.uncard()

func _doors() -> void:
	k.zone = "mid"
	for d in DOORS:
		var x: float = float(d[0])
		var half: float = float(d[1]) * 0.5
		var y: float = float(RUNS[int(d[3])][2])
		if int(d[3]) < 5:
			e.bare_room(x, half, y, BACK - THICK, FAR, dawn(x), float(d[5]), G.DAWN, str({2: "desk", 4: "chair"}.get(int(d[3]), "")))
	k.zone = "near"
	for d in DOORS:
		var x: float = float(d[0])
		var half: float = float(d[1]) * 0.5
		var y: float = float(RUNS[int(d[3])][2])
		var top: float = y - float(d[2])
		if half > 80.0:      # 넓은 문은 두 짝이다
			e.swung_door(x - half, -1.0, half - 2.0, top, y, BACK, Exit.IRON * 3.4)
			e.swung_door(x + half, 1.0, half - 2.0, top, y, BACK, Exit.IRON * 3.4)
		else:
			e.swung_door(x - half, -1.0, half * 2.0 - 4.0, top, y, BACK, Exit.IRON * 3.4)

func _lamps() -> void:
	for q in [[-40.0, 0], [470.0, 0], [856.0, 1], [1196.0, 1], [1730.0, 2], [2330.0, 3], [2990.0, 4]]:
		var r: Array = RUNS[int(q[1])]
		e.hung_lamp(float(q[0]), 58.0, maxf(float(r[3]) + 46.0, float(r[2]) - 330.0), -104.0, float(r[3]), 11.0, G.FILL)

# ── 바깥 ──────────────────────────────────────────────────

# 마지막 문은 산 밖으로 바로 난다. 내려진 창살 사이로, 안개 낀 골짜기 위로 날이 밝는 것이 보인다
func _outside() -> void:
	var d: Array = DOORS[-1]
	var x: float = float(d[0])
	var day: Color = dawn(x)
	k.zone = "sky"
	e.mist(Vector2(1800.0, 5200.0), 330.0, 1700.0, -3400.0, day, 0.34, 0.05, 26)
	k.zone = "far"
	for q in [[2860.0, 640.0, 520.0, 90.0, -2600.0, 0.145], [3560.0, 660.0, 640.0, 120.0, -2560.0, 0.13], [4300.0, 636.0, 520.0, 100.0, -2620.0, 0.14], [3120.0, 860.0, 460.0, 130.0, -1900.0, 0.066], [3900.0, 880.0, 520.0, 150.0, -1880.0, 0.060]]:
		k.card(float(q[4]))
		k.put(Kit.S.BALL, Vector3(float(q[0]), float(q[1]) + float(q[3]) * 0.5, float(q[4])), Vector3(float(q[2]), float(q[3]), 60.0), Kit.M.GLOW, {"tint": day, "b": Vector4(float(q[5]), 0.0, 0.0, 0.0), "takes": false})
		k.uncard()
	for q in [[3190.0, 980.0, 250.0, -1240.0, 0.10], [3290.0, 990.0, 190.0, -1200.0, 0.11], [3420.0, 1000.0, 300.0, -1260.0, 0.09], [3520.0, 990.0, 210.0, -1210.0, 0.11], [3640.0, 1000.0, 270.0, -1250.0, 0.10], [3760.0, 990.0, 220.0, -1230.0, 0.10]]:
		e.fir(float(q[0]), float(q[1]), float(q[2]), float(q[3]), Color(0.24, 0.22, 0.24) * float(q[4]))
	k.zone = "mid"
	# 문 앞의 바닥이 조금 이어지다 끊기고, 끝에 낮은 난간이 있다
	var y: float = GROUND
	k.solid(Vector3(x - 330.0, y, -470.0), Vector3(x + 330.0, y + 26.0, BACK - THICK), Kit.M.CONCRETE, e.stone(0.42, 58), {"sides": "t"})
	k.card(-462.0)
	for h in [44.0, 24.0]:
		k.block(Vector3(x - 330.0, y - float(h) - 1.6, -466.0), Vector3(x + 330.0, y - float(h) + 1.6, -462.0), Kit.M.PLAIN, {"tint": Exit.IRON * 0.5, "takes": false})
	for q in [-262.0, -118.0, 22.0, 176.0, 304.0]:
		k.block(Vector3(x + float(q) - 1.8, y - 46.0, -466.0), Vector3(x + float(q) + 1.8, y, -462.0), Kit.M.PLAIN, {"tint": Exit.IRON * 0.5, "takes": false})
	k.uncard()
	k.zone = "bars"
	e.bars_down(Rect2(x - float(d[1]) * 0.5, y - float(d[2]), float(d[1]), float(d[2])), BACK - 12.0, Exit.IRON * 0.8)

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.base = floors[-1]
	dev.group = G.DOOR
	placed = e.way_out(dev, map, ROOM, 60.0, BACK, plaster(0.9, 61))

func _lights() -> void:
	var d: Array = DOORS[-1]
	var x: float = float(d[0])
	var day: Color = dawn(x)
	e.sunbeam(Vector3(x, GROUND - 190.0, BACK), Vector3(-0.20, 0.30, 1.0), 236.0, day, 3.0, G.DAWN, 900.0)
	k.rect_light(Vector3(x - 40.0, GROUND - 3.0, -96.0), Vector3(110.0, 0.0, 0.0), Vector3(0.0, 0.0, 80.0), Vector3(0.0, -1.0, -0.3), day, 7.0, 60.0, 89.0, G.DAWN)
	e.slant_fill(Vector2(LEFT, 400.0), Vector2(RIGHT, 340.0), 900.0, 0.16, G.FILL)
