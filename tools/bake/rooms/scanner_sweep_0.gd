extends RefCounted

# 감시 회랑(4막). 길고 곧은 복도의 천장을 스캔 레일이 지나고, 벽에는 몸을 숨기는 대피 칸이 줄지어 있다.
# 구간이 바뀔 때마다 벽의 판과 번호가 바뀐다. 1구간은 강판, 2구간은 콘크리트, 3구간은 두꺼운 강판, 4구간은 다시 콘크리트다. 오른쪽 끝에서 레일이 격납고로 들어간다.
# 천장에 바짝 붙은 긴 등이 군데군데 끊기며 이어지고, 등이 없는 데서는 대피 칸 속만 밝다.
#
# 레일과 스캐너와 훑는 빛은 게임이 그린다(SweepBeam.gd). 레일은 y = 120 이고 매단 쇠가 y = 84 까지 올라오므로 천장의 아랫면을 거기에 맞췄다.
# 게임과 맞물리는 자리는 배치 자료(MapsHazard._scanner_sweep)에서 읽는다. 바닥은 y = 600 이다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Hoist: GDScript = preload("res://tools/bake/parts/Hoist.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")

const NAME: String = "scanner_sweep_0"
const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const THICK: float = 62.0           # 바닥판의 두께
const LID: float = 84.0             # 천장의 아랫면
const BACK: float = -212.0          # 뒷벽
const RAIL_END: float = 6320.0
# 구간의 경계. 셋째 경계(3700)에는 빔에 맞춰 열리는 관문이 선다
const CUTS: Array = [-400.0, 1120.0, 2440.0, 3700.0, 4970.0, 6424.0]
# 천장의 긴 등 [왼쪽, 오른쪽, 꺼진 등기구의 차례들]. 간격과 길이가 저마다 다르다
const RUNS: Array = [[96.0, 570.0, []], [1016.0, 1494.0, [3]], [1880.0, 2120.0, []], [2700.0, 3180.0, [0]], [3800.0, 4100.0, []], [4400.0, 4880.0, [2]], [5310.0, 5670.0, []]]

# 빛 묶음(비트)
enum G { RUN = 1, NICHE = 2, HANGAR = 4, DOOR = 8, LOW = 16, FILL = 32, SAFE = 64 }

var k: RefCounted = null
var p: RefCounted = null
var h: RefCounted = null
var map: Dictionary = MapData.room("route_scanner_sweep", 0)
var gy: float = MapData.ground_y(map)
var foot: float = gy - 0.7
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.RUN | G.LOW,
		"fog": 0.00012, "fog_g": 0.35, "amb": Vector4(0.0030, 0.0030, 0.0031, 0.024),
		"fog_tint": Vector4(0.985, 0.99, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.0, "spp": 80},
		"mid": {"scale": 1.15, "spp": 80, "together": 0.0035},
		"near": {"scale": 1.4, "spp": 80},
		"low": {"scale": 0.9, "spp": 64},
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
	h = Hoist.new(kit)
	_in("near")
	var ground: int = p.ground(map, BACK - 4.0, EDGE, {"drain": false, "thick": THICK})
	_wall()
	_roof()
	_words()
	_niches()
	_in("near")
	h.hangar(5966.0, 6424.0, LID, 208.0, -150.0, G.HANGAR)
	placed = _devices(ground)
	_lights()
	var feet: Array = (map["cover_niches"] as Array).map(func(x: float) -> Array: return [x - 108.0, x + 108.0])
	h.crawl(map, G.LOW, G.FILL, {"thick": THICK, "feet": feet, "rods": [90.0, 700.0, 1118.0, 1562.0, 2010.0, 2432.0, 2884.0, 3310.0, 3830.0, 4412.0, 5066.0, 5702.0, 6260.0],
		"lamps": [[262.0, 54.0], [1130.0, 70.0], [2450.0, 60.0], [3780.0, 76.0], [5020.0, 56.0], [6300.0, 70.0]]})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float, seed_: int, form: Vector4 = Vector4(118.0, 96.0, 0.9, 0.7)) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": form, "wear": 0.6, "r": 1.0, "seed": seed_, "takes": true}

# ── 벽 ────────────────────────────────────────────────────

func _wall() -> void:
	_in("mid")
	k.solid(Vector3(CUTS[0], LID, BACK - 40.0), Vector3(CUTS[1], foot, BACK), Kit.M.CONCRETE, _conc(0.92, 31), {"sides": ""})
	h.panels([1120.0, 1300.0, 1556.0, 1800.0, 1986.0, 2236.0, 2440.0], LID, foot, BACK, [], {"tint": Hoist.ASH * 0.62})
	k.solid(Vector3(CUTS[2], LID, BACK - 40.0), Vector3(CUTS[3], foot, BACK), Kit.M.CONCRETE, _conc(0.78, 33, Vector4(196.0, 128.0, 0.9, 0.7)), {"sides": ""})
	h.panels([3700.0, 3816.0, 3932.0, 4168.0, 4284.0, 4400.0, 4634.0, 4752.0, 4970.0], LID, foot, BACK, [], {"tint": Hoist.ASH * 0.54, "foot": 74.0})
	k.solid(Vector3(CUTS[4], LID, BACK - 40.0), Vector3(wide + 260.0, foot, BACK), Kit.M.CONCRETE, _conc(0.88, 35), {"sides": ""})
	for x in CUTS.slice(1, 5):
		h.portal(float(x), LID, foot, BACK)
	# 레일로 가는 전선. 왼쪽 끝에서 들어와 격납고의 틀 속으로 들어간다
	h.tray(-400.0, 5968.0, 176.0, BACK, [40.0, 330.0, 640.0, 1010.0, 1390.0, 1700.0, 2090.0, 2560.0, 2900.0, 3290.0, 3560.0, 3960.0, 4330.0, 4800.0, 5160.0, 5470.0, 5790.0])

func _words() -> void:
	_in("mid")
	k.letters("scan", Vector3(690.0, 252.0, BACK), 40.0, Kit.F.WALL, Color(0.60, 0.595, 0.57), 0.84)
	k.letters("watch", Vector3(690.0, 298.0, BACK), 26.0, Kit.F.WALL, Color(0.56, 0.555, 0.53), 0.82)
	var at: Array = [1206.0, 2532.0, 3800.0, 5064.0]
	for i in 4:
		k.letters(str(i + 1), Vector3(float(at[i]), 262.0, BACK), 84.0, Kit.F.WALL, Color(0.60, 0.595, 0.57), 0.84 - 0.04 * float(i))

func _roof() -> void:
	_in("near")
	k.solid(Vector3(-400.0, -220.0, BACK - 40.0), Vector3(wide + 260.0, LID, EDGE), Kit.M.CONCRETE, _conc(0.62, 37, Vector4(236.0, 120.0, 0.8, 0.4)), {"sides": "b"})
	for e in RUNS:
		h.light_run(float((e as Array)[0]), float((e as Array)[1]), LID, -96.0, 26.0, G.RUN, (e as Array)[2])

# ── 대피 칸 ───────────────────────────────────────────────

func _niches() -> void:
	_in("near")
	var kinds: Array = [0, 2, 1, 0, 1, 2, 0, 1, 0, 2, 1, 0]
	var xs: Array = map["cover_niches"]
	for i in xs.size():
		h.niche_fit(float(xs[i]), gy, float(map["niche_half"]), int(kinds[i]), 34.0 + 8.0 * float(i % 3), G.NICHE)

func _devices(ground: int) -> Array:
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = ground
	dev.mount(map, NAME, BACK - 2.0, Kit.M.CONCRETE, _conc(0.80, 41, Vector4(1000.0, 118.0, 0.8, 0.5)), ["exit"])
	# 나가는 문이 달린 끝 벽. 천장 밑에서 끝낸다
	var door: Vector2 = Devices.exit_at(map)
	var hole := Rect2(door.x - 34.0, door.y - 162.0, 68.0, 162.0)
	k.mass(Vector3(door.x - 62.0, LID + 0.7, BACK - 2.0), Vector3(wide + 90.0, foot, -16.0), {"sides": "l", "hollow": true})
	for r in [[Vector2(door.x - 62.0, LID + 0.7), Vector2(hole.position.x, foot)], [Vector2(hole.end.x, LID + 0.7), Vector2(wide + 90.0, foot)], [Vector2(hole.position.x, LID + 0.7), Vector2(hole.end.x, hole.position.y)]]:
		var a: Vector2 = (r as Array)[0]
		var b: Vector2 = (r as Array)[1]
		k.block(Vector3(a.x, a.y, BACK - 2.0), Vector3(b.x, b.y, -16.0), Kit.M.CONCRETE, _conc(0.86, 43))
	k.close()
	return dev.place(map, NAME)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	h.fill(-200.0, wide + 300.0, 150.0, 0.24, {"group": G.FILL, "col": Color(1.0, 0.99, 0.97)})
