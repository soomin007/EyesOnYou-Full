extends RefCounted

# 통제 회랑의 첫 방(3막). 모니터 전실이다. 벽 한 면에 감시 화면이 걸려 있고, 화면에서 나온 빛이 앞의 조작대와 바닥을 비춘다.
#   왼쪽    화면이 모두 켜져 있다. 지나온 방들이 흐릿하게 비친다. 의자는 모두 비었다
#   가운데  화면이 하나씩 꺼져 간다. 가장 큰 벌이 여기 있다
#   오른쪽  꺼진 화면과 떼어 낸 자리만 남고, 나가는 문의 불빛이 바닥에 깔린다
# 빛은 화면에서만 온다. 천장의 등은 끝의 하나만 약하게 살아 있다. 바닥은 매끈한 판이라 화면의 빛이 길게 비친다.
# 바닥판의 밑은 전선이 지나는 낮은 틈이다(이중 바닥). 전선은 조작대마다 하나씩 위로 올라가서, 오른쪽으로 갈수록 준다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsFacility._control_anteroom)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const WatchParts: GDScript = preload("res://tools/bake/parts/Watch.gd")

const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const THICK: float = 16.0           # 바닥판의 두께
const TOP: float = 112.0            # 천장의 아랫면
const UP: float = -300.0            # 짓는 가장 높은 곳
const BACK: float = -432.0          # 뒷벽
const HIGH: float = 142.0           # 화면의 윗변
const LOW: float = 452.0            # 화면의 아랫변
const DESK: float = -252.0          # 조작대의 이쪽 끝
const END: float = 2218.0           # 나가는 문이 달린 끝 벽의 왼쪽 면

# 화면 여섯 벌 [왼쪽 x, 너비, 앞면의 z, 큰 화면의 몫, 큰 화면이 오른쪽인가, 밝기 여섯, 비치는 방 여섯]
const BANKS: Array = [
	[236.0, 404.0, -392.0, 0.58, false, [1.0, 0.9, 0.85, 0.9, 1.0, 0.8], [0, 5, 2, 4, 1, 3]],
	[692.0, 316.0, -392.0, 0.60, true, [0.95, 0.9, 0.75, 0.8, 0.9, 0.85], [6, 13, 11, 10, 12, 4]],
	[1056.0, 452.0, -354.0, 0.54, false, [0.9, 0.0, 0.7, 0.0, 0.75, 0.0], [12, 4, 15, 0, 1, 7]],
	[1562.0, 352.0, -392.0, 0.55, true, [0.0, 0.0, 0.0, 0.0, 0.62, 0.0], [1, 0, 2, 3, 3, 5]],
	[1950.0, 186.0, -392.0, 0.62, false, [0.0, -1.0, 0.0, -1.0, 0.0, 0.0], [0, 0, 0, 0, 0, 0]],
]

# 빛 묶음(비트)
enum G { SCREEN = 1, HALO = 2, LAMP = 4, DOOR = 8, LOW = 16, FILL = 32, VIEW = 64 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_control_corridor", 0)
var gy: float = MapData.ground_y(map)
var foot: float = gy - WatchParts.SOLE
var wide: float = (map["world_size"] as Vector2).x
var placed: Array = []
var ground: int = -1
var screens: Array = []             # 켜진 화면들의 유리. 게임이 한 벌씩 끈다(scripts/night/NightScreen.gd)

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF, "fog_lights": G.SCREEN | G.LOW,
		"fog": 0.00013, "fog_g": 0.35, "amb": Vector4(0.0026, 0.0030, 0.0043, 0.024),
		"fog_tint": Vector4(0.92, 1.0, 1.22, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 1.2, "spp": 80, "together": 0.0035},
		"near": {"scale": 1.5, "spp": 90},
		"low": {"scale": 1.0, "spp": 80},
	}

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + THICK, EDGE], "moves": [], "screens": screens}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = WatchParts.new(kit)
	_in("near")
	ground = p.ground(map, BACK - 4.0, EDGE, {"drain": false, "thick": THICK, "top": {"mat": Kit.M.STEEL, "tint": Color(0.205, 0.218, 0.262), "b": Vector4(-0.9, 0.0, 0.0, 0.0), "seed": 23, "takes": true}, "face": {"tint": WatchParts.NAVY}})
	c.tiles(ground, map, BACK, EDGE, [92.0, 412.0, 668.0, 1018.0, 1330.0, 1540.0, 1902.0, 2166.0], [-118.0, -262.0], [[474.0, -190.0, 30.0, 20.0], [894.0, -150.0, 30.0, 20.0], [1216.0, -190.0, 30.0, 20.0], [1716.0, -160.0, 30.0, 20.0]])
	_wall()
	_screens()
	_desks()
	_roof()
	_decks()
	_in("near")
	placed = c.close_end(map, "control_corridor_0", ground, G.DOOR, BACK, TOP, WatchParts.SLATE)
	_lights()
	c.under_tiles(map, G.LOW, G.FILL, {"thick": THICK,
		"feet": [-60.0, 128.0, 352.0, 508.0, 748.0, 966.0, 1142.0, 1398.0, 1572.0, 1826.0, 2004.0, 2262.0, 2430.0],
		"tray": [-96.0, 62.0, 46.0, 1960.0],
		"lines": [[-52.0, 7.0, 560.0], [-74.0, 5.0, 1290.0], [-90.0, 3.6, 1720.0], [-104.0, 4.6, 830.0, 48.6], [-116.0, 3.4, 1310.0, 48.6], [-128.0, 5.2, 1740.0, 48.6], [-142.0, 3.8, 1080.0, 48.6], [-196.0, 6.0, 2030.0], [-220.0, 4.4, 1140.0]],
		"lamps": [[474.0, -190.0, 22.0], [894.0, -150.0, 20.0], [1216.0, -190.0, 14.0], [1716.0, -160.0, 7.0]], "dim": 0.5})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _hide(tint: float = 1.0, seed_: int = 21) -> Dictionary:
	return {"tint": WatchParts.NAVY * tint, "r": 0.6, "seed": seed_, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true}

# ── 벽과 화면 ─────────────────────────────────────────────

func _wall() -> void:
	_in("mid")
	c.lining(34.0, END + 60.0, BACK - 3.0, [
		[TOP + 5.0, 300.0, [206.0, 520.0, 860.0, 1240.0, 1530.0, 1930.0, 2160.0]],
		[300.0, 466.0, [206.0, 664.0, 1030.0, 1396.0, 1734.0, 2160.0]],
		[466.0, foot, [150.0, 470.0, 940.0, 1310.0, 1620.0, 2020.0]]])
	k.letters("name", Vector3(126.0, 232.0, BACK), 33.0, Kit.F.WALL, Color(0.300, 0.322, 0.380), 0.84)
	k.letters("bare", Vector3(126.0, 276.0, BACK), 24.0, Kit.F.WALL, Color(0.270, 0.290, 0.342), 0.82)
	_in("near")
	k.solid(Vector3(-400.0, TOP + WatchParts.SOLE, BACK - 40.0), Vector3(40.0, foot, -60.0), Kit.M.PLAIN, _hide(1.8), {"sides": "r"})

func _screens() -> void:
	_in("mid")
	# 화면들을 건 레일. 방의 끝에서 끝까지 이어진다
	k.card(BACK + 22.0)
	k.block(Vector3(40.0, HIGH - 14.0, BACK + 10.0), Vector3(END, HIGH - 6.0, BACK + 22.0), Kit.M.PLAIN, {"tint": WatchParts.NAVY * 1.3, "r": 0.8, "takes": false})
	k.uncard()
	var feeds: Array = [[300.0, 516.0], [778.0, 934.0], [1130.0, 1296.0, 1420.0], [1640.0, 1838.0], [2006.0]]
	for i in BANKS.size():
		var e: Array = BANKS[i]
		screens.append_array(c.bank(float(e[0]), float(e[1]), HIGH, LOW, float(e[2]), e[5], e[6], {"big": float(e[3]), "flip": bool(e[4]), "power": 9.5, "group": G.SCREEN, "halo": 0.8, "halo_group": G.HALO, "feeds": feeds[i], "top": TOP}))

# ── 조작대 ────────────────────────────────────────────────

func _desks() -> void:
	_in("mid")
	c.console(256.0, 632.0, foot, DESK, {"group": G.SCREEN, "legs": [[262.0, 38.0], [402.0, 34.0], [588.0, 38.0]], "sets": [[336.0, 22.0, 0.55, 4], [388.0, 22.0, 0.0, 0], [520.0, 27.0, 0.6, 1]], "keys": [[424.0, 8], [566.0, 5]]})
	c.console(716.0, 988.0, foot, DESK, {"group": G.SCREEN, "legs": [[722.0, 34.0], [944.0, 38.0]], "sets": [[804.0, 24.0, 0.5, 6], [886.0, 20.0, 0.45, 1]], "keys": [[730.0, 6], [916.0, 6]]})
	c.console(1070.0, 1474.0, foot, DESK + 12.0, {"group": G.SCREEN, "legs": [[1076.0, 38.0], [1226.0, 34.0], [1434.0, 34.0]], "sets": [[1150.0, 25.0, 0.45, 4], [1308.0, 22.0, 0.0, 0], [1360.0, 22.0, 0.4, 0]], "keys": [[1194.0, 7], [1398.0, 5]]})
	c.console(1580.0, 1896.0, foot, DESK, {"group": G.SCREEN, "legs": [[1586.0, 38.0], [1730.0, 34.0], [1856.0, 34.0]], "sets": [[1662.0, 24.0, 0.0, 0], [1796.0, 24.0, 0.0, 0]], "keys": [[1690.0, 4]]})
	c.console(1962.0, 2130.0, foot, DESK, {"group": G.SCREEN, "legs": [[1968.0, 34.0], [2090.0, 34.0]]})
	for e in [[346.0, -208.0, 12.0], [532.0, -196.0, -24.0], [672.0, -176.0, 58.0], [846.0, -204.0, 8.0], [1168.0, -190.0, -14.0], [1346.0, -186.0, 30.0], [1524.0, -206.0, -118.0], [1700.0, -200.0, -30.0]]:
		c.seat(float(e[0]), foot, float(e[1]), float(e[2]))

# ── 천장과 발판 ───────────────────────────────────────────

func _roof() -> void:
	_in("near")
	for e in [[2230.0, 2390.0, TOP + 8.0, 300.0], [2394.0, 2580.0, TOP + 8.0, 392.0], [2334.0, 2390.0, 304.0, foot]]:      # 나가는 문이 달린 끝 벽의 판
		c.armor(Vector3(float(e[0]), float(e[2]), -17.0), Vector3(float(e[1]), float(e[3]), -8.0), {"tint": WatchParts.SLATE * 0.8, "sides": "", "cut": 3.0})
	k.solid(Vector3(-400.0, TOP - 26.0, BACK - 44.0), Vector3(wide + 260.0, TOP, EDGE), Kit.M.PLAIN, _hide(1.3), {"sides": "b"})
	c._core(Vector3(-400.0, UP, BACK - 44.0), Vector3(wide + 260.0, TOP - 22.0, EDGE - 30.0), Kit.M.CONCRETE, {"tint": WatchParts.NAVY * 1.6, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 51})
	for e in [[60.0, 34.0], [654.0, 40.0], [1022.0, 30.0], [1536.0, 40.0], [1920.0, 30.0]]:      # 앞뒤로 뻗은 보
		k.solid(Vector3(float(e[0]), TOP + 0.5, BACK - 2.0), Vector3(float(e[0]) + float(e[1]), TOP + 22.0, -20.0), Kit.M.PLAIN, _hide(1.6, 33), {"sides": "lrb"})

func _decks() -> void:
	_in("near")
	for e in c.decks(map):
		var at: Vector3 = e
		c.gondola(at.x, at.y, at.z, TOP + 0.5, [at.x + 18.0, at.y - 18.0])

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	p.tube(Vector3(2146.0, TOP + 7.0, -190.0), 62.0, 30.0, G.LAMP, WatchParts.ICE)
	c.fill(-200.0, wide + 300.0, 170.0, 0.32, {"group": G.FILL, "col": Color(0.88, 1.0, 1.36)})
	c.fill(1580.0, 2200.0, 170.0, 0.60, {"group": G.FILL, "col": Color(0.88, 1.0, 1.36)})      # 화면이 꺼진 데는 스스로 밝아질 것이 없어서 조금 더 받쳐 준다
