extends RefCounted

# 폐쇄 지하철의 첫 방(1막). SILO-7 을 지으면서 묻어 버린 역의 승강장이다.
# 카메라는 건너편 선로 쪽에서 승강장을 본다. 앞에서 뒤로 선로, 승강장, 아치가 뚫린 타일 벽, 벽 너머의 홀, 땅 위로 올라가는 계단이 차례로 놓인다.
#
# 빛은 하나가 주인공이다. 봉쇄한 계단의 널 틈으로 땅 위의 가로등빛이 새어 들어와 계단과 홀과 승강장 바닥에 떨어진다. 천장에 임시로 건 작업등은 다섯에 둘만 켜져 있고 그 절반 세기다.
# 왼쪽 끝은 타일이 멀쩡하고 역 이름과 노선도가 남아 있다. 오른쪽으로 갈수록 타일이 떨어지고 SILO-7 의 배관이 벽을 뚫고 나온다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsSubway._subway_platform)에서 읽는다. 바닥은 y = 420, 첫 발판은 문 닫은 매점의 지붕, 둘째 발판은 배관을 걸던 비계다.
#     python tools/bake/bake.py shoot subway_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view subway_0 <그림.jpg> --cam "640,260;880,260;1120,260;1360,260" --zoom 0.625

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Rail: GDScript = preload("res://tools/bake/parts/Rail.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")

const X0: float = -200.0
const X1: float = 2200.0
const GROUND: float = 420.0       # 승강장의 윗면
const FOOT: float = 455.0         # 선로 바닥
const CEIL: float = -120.0        # 천장의 아랫면. 카메라가 가장 높이 올라갔을 때(눈이 y = -30)에도 눈보다 90px 높다
const BACK: float = -176.0        # 타일 벽의 앞면
const THICK: float = 60.0         # 타일 벽의 두께
const DEEP: float = -640.0        # 벽 너머 홀의 끝
const SHAFT_Z: float = -316.0     # 배관이 나오는 뒷방의 벽. 구멍 바로 뒤를 막는 벽이라 가까운 자리(z -325 앞)에 둔다
const ACROSS: float = 249.0       # 건너편 승강장의 끝
const EDGE: float = 9.0           # 승강장 끝이 게임 면보다 나온 길이
const NEAR: float = 840.0         # 천장의 앞 끝. 여기까지 나와야 카메라가 가장 높이 올라가도 천장이 잘린 끝이 보이지 않는다
const HITHER: float = 500.0       # 건너편 승강장이 앞으로 뻗은 끝. 화면 아래로 벗어난 자리다
const FILL_Y: float = -30.0       # 방 전체를 옅게 받치는 빛의 높이
const COVE: float = 74.0          # 벽과 천장이 만나는 둥근 귀퉁이의 반지름. 천장은 이 귀퉁이가 끝나는 데서 시작한다
const BEAD: float = 66.0          # 타일이 끝나고 콘크리트가 시작하는 높이

# 천장에 임시로 건 작업등의 줄. 고리의 자리와, 거기서 내려온 길이와 세기다. 다섯에 둘만 켜져 있다.
# 넷째 등은 비계에서 일하던 사람들이 배관 아래까지 낮게 내려 걸었다. 배관 위에 걸면 관의 윗면이 밝은 줄이 되어 발판으로 보인다
const HOOKS: Array = [Vector3(-40.0, 66.0, -68.0), Vector3(432.0, 76.0, -68.0), Vector3(806.0, 70.0, -68.0), Vector3(1238.0, 82.0, -68.0), Vector3(1498.0, 74.0, -68.0), Vector3(1802.0, 82.0, -68.0), Vector3(1850.0, 78.0, -68.0)]
const HANG: Array = [[0.0, 0.0], [28.0, 1080.0], [33.0, 0.0], [24.0, 0.0], [171.0, 640.0], [30.0, 0.0], [0.0, 0.0]]

const TILE_TINT: Color = Color(0.46, 0.45, 0.40)
const NAVY: Color = Color(0.060, 0.110, 0.150)      # 역의 색. 모자이크와 띠에 쓴다
const ENAMEL: Color = Color(0.36, 0.355, 0.33)      # 법랑 표지판의 바탕

# 벽에 난 자리. 아치는 [가운데 x, 반지름, 곧은 기둥의 높이]다.
const PASSAGE: Vector3 = Vector3(145.0, 78.0, 150.0)      # 환승 통로
const ARCH_A: Vector3 = Vector3(727.0, 150.0, 168.0)      # 매점 뒤
const ARCH_B: Vector3 = Vector3(1075.0, 150.0, 168.0)     # 계단
const DUCT: Rect2 = Rect2(1556.0, 246.0, 156.0, 174.0)    # SILO-7 접근 통로
const WALL_X1: float = 1846.0                             # 타일 벽의 오른쪽 끝. 나가는 문이 난 벽 속으로 들어간다
const BREAK: Rect2 = Rect2(1249.0, 96.0, 150.0, 190.0)    # 배관을 넣으려고 벽을 깬 자리
const BREAK_AT: Vector3 = Vector3(1318.0, 192.0, 44.0)    # 그 구멍의 가운데와 반지름

# 계단. 보는 쪽에서 멀어지며 올라간다
const STAIR_X0: float = 955.0
const STAIR_X1: float = 1195.0
const STAIR_Z: float = -300.0
const STEPS: int = 30
const TREAD: float = 11.7
const RISE: float = 7.0
const BOARD_Z: float = -664.0

# 빛 묶음(비트)
enum G { LAMP = 1, LEAK = 2, PASS = 4, FILL = 8, SKY = 16 }

const HOLE_AT: Vector3 = Vector3(1090.0, 128.0, BOARD_Z)      # 널이 빠진 자리
const STREET_LAMP: Vector3 = Vector3(1230.0, -382.0, -1700.0)      # 땅 위의 가로등

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var rl: RefCounted = null
var wt: RefCounted = null
var ru: RefCounted = null
var map: Dictionary = MapData.room("route_subway_old", 0)
var placed: Array[String] = []
var floor_: int = -1             # 바닥의 덩어리 번호

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.PASS,
		"fog": 0.00042, "fog_g": 0.42, "amb": Vector4(0.0030, 0.0046, 0.0074, 0.022),
		"fog_tint": Vector4(0.86, 0.94, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.35, 0.6),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.6, "spp": 96, "lens": 3.0, "focus": -400.0, "far": 5000.0, "together": 0.009},
		"mid": {"scale": 1.5, "spp": 112, "lens": 1.2, "focus": -200.0},
		"near": {"scale": 1.6, "spp": 80},
		"low": {"scale": 1.2, "spp": 80, "near": 300.0},      # 선로는 게임 면보다 앞까지 나와 있다
		"roof": {"scale": 0.42, "spp": 64, "near": 940.0},      # 배율은 가장 가까운 앞 끝을 기준으로 잰다. 화면에 드는 데서는 1px 에 1.4 화소쯤이다
		"hither": {"scale": 0.8, "spp": 64, "near": 600.0, "lens": 3.0, "focus": 0.0},
		"front": {"scale": 1.0, "spp": 48, "lens": 4.0, "focus": 0.0, "together": 0.02},
	}

func beams() -> Array:
	var out: Array = [{"name": "leak", "from": Vector3(1080.0, 150.0, BOARD_Z), "to": Vector3(1000.0, GROUND, -62.0), "wide": 11.0, "fog_lights": G.LEAK, "behind": BACK - 40.0, "eye": 1040.0, "order": [[BACK - 40.0, 1.0]]}]
	# 작업등의 빛줄기는 등과 같은 깊이에 둔다. 안개의 빛으로 벽 그림에 함께 구우면 빛줄기만 벽의 깊이로 밀려 등 밑에서 벗어난다
	for i in range(1, HOOKS.size() - 1):
		var at: Vector3 = _lamp(i)
		if float(HANG[i][1]) > 0.0:
			out.append({"name": "work_%d" % i, "from": at, "to": Vector3(at.x, GROUND, at.z), "wide": 60.0, "fog_lights": G.LAMP, "behind": at.z, "eye": at.x, "order": [[at.z, 1.0]]})
	return out

# 줄에서 내려온 작업등이 있는 자리
func _lamp(i: int) -> Vector3:
	return (HOOKS[i] as Vector3) + Vector3(0.0, float(HANG[i][0]), 0.0)

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, FOOT, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	rl = Rail.new(kit)
	wt = Water.new(kit)
	ru = Ruin.new(kit)
	_floor()
	_roof()
	_walls()
	_passage()
	_hall()
	_stairs()
	_duct()
	k.zone = "near"
	_left()
	_kiosk(st.decks(map)[0])
	_pipes()
	_scaffold(st.decks(map)[1])
	_signs()
	_exit()
	_wear()
	_lights()

# 타일 벽의 재질값. gone 은 떨어진 정도, tone 은 때가 낀 정도에 따른 밝기다. 오른쪽으로 갈수록 많이 떨어지고 어둡다
func tile(gone: float, tone: float = 1.0) -> Dictionary:
	return rl.skin(TILE_TINT * tone, Vector4(0.0, 0.0, 0.9, gone))

func rough(tint: float = 1.0) -> Dictionary:
	return rl.skin(Parts.CONC_DARK * tint, Vector4(130.0, 96.0, 0.9, 0.7), 41)

# 화면에는 보이지 않고 빛만 막는 벽
func dark(lo: Vector3, hi: Vector3) -> void:
	k.unseen()
	k.block(lo, hi, Kit.M.CONCRETE, rough(0.8))
	k.unfold()

# ── 바닥과 선로 ───────────────────────────────────────────

func _floor() -> void:
	k.zone = "near"
	floor_ = k.masses.size()
	rl.platform(X0, X1, GROUND, FOOT, DEEP - 40.0, EDGE, {"holes": [206.0, 1132.0, 1716.0]})
	k.zone = "low"
	rl.track(X0, X1, FOOT, 62.0, {"wide": 113.0, "bed": 4.0, "worn": true, "wet": 0.88})      # z = 175 까지만 보인다. 그 앞은 건너편 승강장에 가려진다
	# 건너편 승강장. 카메라가 선 자리다. 요원이 갈 수 없는 곳이라 윗면을 어둡게 가라앉혔다
	k.zone = "hither"
	k.solid(Vector3(X0, GROUND, ACROSS), Vector3(X1, GROUND + 4.0, HITHER), Kit.M.FLOOR, {"tint": Color(0.052, 0.050, 0.046), "b": Vector4(64.0, 0.3, 0.0, 0.0), "seed": 14, "takes": true}, {"sides": "t", "look": "across"})
	_across()

# 건너편 승강장에 놓인 것. 화면 맨 아래에 걸리는 검은 덩어리로만 보인다. 왼쪽은 역의 의자이고 오른쪽은 SILO-7 공사가 두고 간 관이다.
func _across() -> void:
	k.zone = "front"
	var ink: Dictionary = {"tint": Color(0.016, 0.017, 0.018), "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)}
	k.card(372.0)
	for i in 3:
		k.block(Vector3(388.0, GROUND - 32.0 + 7.0 * float(i), 370.0 + 1.6 * float(i)), Vector3(520.0, GROUND - 26.6 + 7.0 * float(i), 372.0 + 1.6 * float(i)), Kit.M.PLAIN, ink)
	for x in [402.0, 506.0]:
		k.block(Vector3(float(x) - 2.0, GROUND - 32.0, 366.0), Vector3(float(x) + 2.0, GROUND, 370.0), Kit.M.PLAIN, ink)
	k.uncard()
	k.zone = "near"

# ── 천장 ──────────────────────────────────────────────────

func _roof() -> void:
	k.zone = "roof"
	k.solid(Vector3(X0, CEIL - 5.0, BACK + COVE), Vector3(X1, CEIL, NEAR), Kit.M.CONCRETE, rough(0.8), {"sides": "b"})
	# 천장을 가로지르는 보. 뚫린 데와 뚫린 데 사이의 벽에 하나씩 얹힌다. 카메라가 멈추는 끝(640, 1360)의 바로 바깥이나 안쪽 150px 에는 두지 않는다.
	# 그런 보의 옆면은 스치듯 비스듬한 눈으로 굽게 되어 결이 빗자루 자국처럼 뭉갠다
	for e in [-6.0, 248.0, 565.0, 901.0, 1414.0, 1734.0]:
		var x: float = float(e)
		k.solid(Vector3(x - 13.0, CEIL, BACK), Vector3(x + 13.0, CEIL + 25.0, NEAR), Kit.M.CONCRETE, rough(0.7), {"sides": "lrb"})
	k.zone = "near"
	rl.haunch(X0, X1, CEIL, BACK, COVE, {"tint": Parts.CONC_DARK * 0.72})

# ── 타일 벽 ───────────────────────────────────────────────

func _walls() -> void:
	k.zone = "near"
	var a: Rect2 = rl.portal(PASSAGE.x, GROUND, BACK, PASSAGE.y, PASSAGE.z, THICK, {"mat": Kit.M.TILE, "skin": tile(0.10)})
	var b: Rect2 = rl.portal(ARCH_A.x, GROUND, BACK, ARCH_A.y, ARCH_A.z, THICK, {"mat": Kit.M.TILE, "skin": tile(0.24, 0.96)})
	var c: Rect2 = rl.portal(ARCH_B.x, GROUND, BACK, ARCH_B.y, ARCH_B.z, THICK, {"mat": Kit.M.TILE, "skin": tile(0.36, 0.91)})
	# 벽은 한 덩어리다. 토막마다 떨어진 타일의 양만 다르다: [왼쪽 x, 오른쪽 x, 위 y, 아래 y, 떨어진 정도]
	var m: int = k.mass(Vector3(X0, BEAD, BACK - THICK), Vector3(WALL_X1, GROUND, BACK), {"sides": "", "hollow": true})
	for e in [[X0, a.position.x, BEAD, GROUND, 0.10, 1.0], [a.position.x, a.end.x, BEAD, a.position.y, 0.10, 1.0], [a.end.x, b.position.x, BEAD, GROUND, 0.10, 1.0],
			[b.position.x, b.end.x, BEAD, b.position.y, 0.24, 0.96], [c.position.x, c.end.x, BEAD, c.position.y, 0.36, 0.91],
			[BREAK.position.x, BREAK.end.x, BEAD, BREAK.position.y, 0.60, 0.85], [BREAK.position.x, BREAK.end.x, BREAK.end.y, GROUND, 0.60, 0.85],
			[BREAK.end.x, DUCT.position.x, BEAD, GROUND, 0.65, 0.79], [DUCT.position.x, DUCT.end.x, BEAD, DUCT.position.y, 0.70, 0.74], [DUCT.end.x, WALL_X1, BEAD, GROUND, 0.76, 0.70]]:
		k.block(Vector3(float(e[0]), float(e[2]), BACK - THICK), Vector3(float(e[1]), float(e[3]), BACK), Kit.M.TILE, tile(float(e[4]), float(e[5])))
	var hole: Dictionary = tile(0.60, 0.85)      # 배관을 넣으려고 깬 자리
	var at := Vector3(BREAK.get_center().x, BREAK.get_center().y, BACK - THICK * 0.5)
	hole["a"] = Vector4(BREAK_AT.x - at.x, BREAK_AT.y - at.y, BREAK_AT.z, 10.0)
	k.put(Kit.S.BREACH, at, Vector3(BREAK.size.x * 0.5, BREAK.size.y * 0.5, THICK * 0.5), Kit.M.TILE, hole)
	k.close()
	k.face(m, "r", Vector3(DUCT.position.x - 40.0, DUCT.position.y, BACK - THICK), Vector3(DUCT.position.x, GROUND, BACK))
	k.face(m, "l", Vector3(DUCT.end.x, DUCT.position.y, BACK - THICK), Vector3(DUCT.end.x + 40.0, GROUND, BACK))
	rl.rebars(Vector3(BREAK_AT.x - 24.0, BREAK_AT.y - 58.0, BACK - 24.0), Vector3(BREAK_AT.x + 30.0, BREAK_AT.y - 56.0, BACK - 24.0), Vector3(0.0, 1.0, 0.3), 24.0, 4, 0.9, 0.5)
	rl.wall_with(X0, WALL_X1, CEIL - 20.0, BEAD, BACK, Kit.M.CONCRETE, rough(0.8), [], THICK)
	# 타일이 끝나는 자리의 돌림띠와 그 아래의 짙은 타일 띠
	k.solid(Vector3(X0, BEAD - 10.0, BACK), Vector3(WALL_X1, BEAD + 2.0, BACK + 9.0), Kit.M.CONCRETE, {"tint": Color(0.090, 0.086, 0.078), "wear": 0.6, "r": 1.6, "b": Vector4(0.0, 0.0, 1.0, 0.8), "takes": true})
	k.card(BACK)
	for e in [[X0, 560.0, 0.08], [560.0, 1250.0, 0.30], [1250.0, WALL_X1, 0.62]]:
		k.block(Vector3(float(e[0]), BEAD + 4.0, BACK - 1.0), Vector3(float(e[1]), BEAD + 18.0, BACK + 0.8), Kit.M.TILE, {"tint": NAVY * 1.5, "b": Vector4(7.6, 7.0, 0.8, float(e[2])), "r": 0.2, "seed": 53})
	k.uncard()
	# 승강장의 왼쪽 끝을 막은 벽
	k.solid(Vector3(-70.0, CEIL, BACK), Vector3(-24.0, GROUND, EDGE), Kit.M.TILE, tile(0.12), {"sides": "r"})

# ── 환승 통로. 요원이 걸어 나온 길이다 ─────────────────────

func _passage() -> void:
	k.zone = "mid"
	var x0: float = PASSAGE.x - PASSAGE.y - 6.0
	k.solid(Vector3(x0 - 40.0, 150.0, DEEP), Vector3(x0, GROUND, BACK - THICK), Kit.M.TILE, tile(0.20), {"sides": "r"})
	k.solid(Vector3(x0 - 40.0, 150.0, DEEP - 40.0), Vector3(330.0, GROUND, DEEP), Kit.M.TILE, tile(0.30), {"sides": ""})
	dark(Vector3(x0 - 40.0, 130.0, DEEP - 40.0), Vector3(330.0, 150.0, BACK - THICK))
	dark(Vector3(250.0, 150.0, DEEP), Vector3(262.0, GROUND, BACK - THICK))

# ── 벽 너머의 홀 ──────────────────────────────────────────

func _hall() -> void:
	k.zone = "mid"
	k.solid(Vector3(290.0, 40.0, DEEP - 40.0), Vector3(STAIR_X0 - 14.0, GROUND, DEEP), Kit.M.TILE, tile(0.42), {"sides": ""})
	rl.column(652.0, 44.0, GROUND, -438.0, 14.0, {"b": Vector4(0.0, 0.0, 0.9, 0.45)})
	rl.column(842.0, 44.0, GROUND, -474.0, 14.0, {"b": Vector4(0.0, 0.0, 0.9, 0.45)})
	rl.bulkhead(Vector3(474.0, 168.0, DEEP), 7.0, 300.0, 30.0, {"group": G.PASS})
	dark(Vector3(280.0, 30.0, DEEP - 40.0), Vector3(STAIR_X0, 44.0, BACK - THICK))
	dark(Vector3(280.0, 40.0, DEEP), Vector3(292.0, GROUND, BACK - THICK))
	# 계단 오른쪽의 뒷방. 배관을 넣은 구멍으로 들여다보인다. 관은 이 방의 콘크리트 벽을 뚫고 나와 타일 벽을 지난다
	k.zone = "near"
	k.solid(Vector3(STAIR_X1 + 14.0, 40.0, SHAFT_Z - 30.0), Vector3(1484.0, GROUND, SHAFT_Z), Kit.M.CONCRETE, rough(0.6), {"sides": ""})
	k.solid(Vector3(1470.0, 40.0, SHAFT_Z), Vector3(1484.0, GROUND, BACK - THICK), Kit.M.CONCRETE, rough(0.6), {"sides": "l"})
	k.zone = "mid"
	dark(Vector3(STAIR_X0, 30.0, -560.0), Vector3(1484.0, 44.0, BACK - THICK))

# 땅 위로 올라가는 계단. 끝은 널로 막혀 있고, 틈으로 가로등빛이 샌다.
func _stairs() -> void:
	k.zone = "mid"
	var wall: Dictionary = rl.skin(TILE_TINT * 0.9, Vector4(0.0, 0.0, 0.9, 0.38))
	k.solid(Vector3(STAIR_X0 - 14.0, 40.0, BOARD_Z - 6.0), Vector3(STAIR_X0, GROUND, STAIR_Z), Kit.M.TILE, wall, {"sides": "r"})
	# 왼쪽 벽의 바깥 면은 홀의 뒷벽에서 끝나야 한다. 덩어리의 끝까지 구우면 방의 왼쪽 끝에서 그 끝이 아치 옆으로 1px 새어 나와 금빛 실금이 된다
	k.face(k.masses.size() - 1, "l", Vector3(STAIR_X0 - 14.0, 40.0, DEEP + 3.0), Vector3(STAIR_X0, GROUND, STAIR_Z))
	k.solid(Vector3(STAIR_X1, 40.0, BOARD_Z - 6.0), Vector3(STAIR_X1 + 14.0, GROUND, STAIR_Z), Kit.M.TILE, wall, {"sides": "lr"})
	var mid: float = (STAIR_X0 + STAIR_X1) * 0.5
	for i in STEPS:
		var z: float = STAIR_Z - TREAD * float(i)
		var y: float = GROUND - RISE * float(i + 1)
		k.card(z)
		k.block(Vector3(STAIR_X0, y, z - TREAD * 1.6), Vector3(STAIR_X1, y + RISE + 2.0, z), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "r": 0.5, "wear": 0.7, "seed": 31 + i, "b": Vector4(0.0, 0.0, 0.8, 0.5)})
		k.block(Vector3(STAIR_X0, y - 0.3, z - 3.4), Vector3(STAIR_X1, y + 1.7, z + 0.5), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.85, "r": 0.5, "wear": 0.9, "seed": 71 + i, "b": Vector4(0.0, 0.0, 0.8, 0.7)})
		k.uncard()
	var top: float = GROUND - RISE * float(STEPS)
	var last: float = STAIR_Z - TREAD * float(STEPS)
	k.solid(Vector3(STAIR_X0, top, BOARD_Z - 60.0), Vector3(STAIR_X1, top + 30.0, last + 2.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.5)}, {"sides": "t"})
	k.block(Vector3(STAIR_X0 - 14.0, 30.0, BOARD_Z - 30.0), Vector3(STAIR_X1 + 14.0, 98.0, BOARD_Z), Kit.M.CONCRETE, rough(0.8))
	dark(Vector3(STAIR_X0 - 14.0, -420.0, BOARD_Z - 30.0), Vector3(STAIR_X1 + 14.0, 32.0, BOARD_Z - 4.0))
	dark(Vector3(STAIR_X0 - 14.0, 30.0, BOARD_Z), Vector3(STAIR_X1 + 14.0, 44.0, BACK - THICK))
	# 널. 가로로 댔고 틈이 고르지 않다. 위에서 셋째 줄은 가운데가 떨어져 나갔다
	k.card(BOARD_Z)
	var y: float = 96.0
	var rows: Array = [[17.0, 3.2], [16.0, 5.4], [18.0, 2.6], [15.0, 4.4], [17.0, 3.0], [16.0, 6.0], [15.0, 2.0]]
	for i in rows.size():
		var h: float = float(rows[i][0])
		var spans: Array = [[STAIR_X0 - 4.0, STAIR_X1 + 4.0]]
		if i == 1 or i == 2:
			spans = [[STAIR_X0 - 4.0, HOLE_AT.x - 34.0 + 9.0 * float(i)], [HOLE_AT.x + 36.0 - 6.0 * float(i), STAIR_X1 + 4.0]]
		for s in spans:
			k.block(Vector3(float(s[0]), y, BOARD_Z - 2.6), Vector3(float(s[1]), y + h, BOARD_Z), Kit.M.BOARD, {"tint": rl.WOOD * [0.8, 0.6, 0.95, 0.7, 0.85, 0.6, 0.75][i], "b": Vector4(0.0, 1.0, 0.0, 0.3), "r": 0.4, "wear": 0.5})
		y += h + float(rows[i][1])
	for x in [STAIR_X0 + 34.0, mid + 62.0, STAIR_X1 - 22.0]:      # 널을 받친 각목
		k.block(Vector3(float(x) - 4.0, 92.0, BOARD_Z - 8.0), Vector3(float(x) + 4.0, top, BOARD_Z - 2.6), Kit.M.BOARD, {"tint": rl.WOOD * 0.6, "b": Vector4(0.0, 1.0, 0.0, 0.3)})
	k.uncard()
	for x in [STAIR_X0 + 5.0, STAIR_X1 - 5.0]:      # 양쪽 벽의 손잡이
		k.fold(Vector2(float(x), STAIR_Z), Vector2(float(x), last), top - 40.0, GROUND)
		rl.dull(Vector3(float(x), GROUND - 30.0, STAIR_Z), Vector3(float(x), top - 30.0, last), 1.5)
		k.unfold()
	_folding_gate(930.0, 1221.0, 1084.0, GROUND, STAIR_Z + 38.0, 132.0)
	# 틈으로 보이는 땅 위의 밤
	k.zone = "far"
	for i in 5:      # 안개 낀 거리. 아래로 갈수록 밝다
		k.block(Vector3(560.0, 40.0 + 76.0 * float(i), -1960.0), Vector3(1700.0, 116.0 + 76.0 * float(i), -1950.0), Kit.M.GLOW, {"tint": Color(1.0, 0.56, 0.24), "b": Vector4(0.10 + 0.07 * float(i), 0.0, 0.0, 0.0), "r": 0.0})
	k.zone = "near"

# 옛 지하철 입구를 닫는 접이식 쇠살 문. 양쪽에서 당겨 와 가운데에서 쇠사슬로 묶었다. 마름모로 엇갈린 살이 계단의 빛을 등지고 서서,
# 올라갈 수 없는 계단임을 멀리서도 알 수 있게 한다. 당겨진 정도가 자리마다 달라 살의 사이가 고르지 않다.
func _folding_gate(x0: float, x1: float, meet: float, y: float, z: float, h: float) -> void:
	var iron := Color(0.100, 0.116, 0.106)
	var o: Dictionary = {"tint": iron, "wear": 0.7, "r": 0.3, "b": Vector4(0.30, 0.0, 0.0, 0.0)}
	var was: int = k._p.size()
	k.block(Vector3(x0 - 3.0, y - h - 5.0, z - 2.4), Vector3(x1 + 3.0, y - h, z + 2.4), Kit.M.PAINT, o)      # 위의 레일
	k.block(Vector3(x0 - 3.0, y - 1.6, z - 2.4), Vector3(x1 + 3.0, y, z + 2.4), Kit.M.PAINT, o)
	for x: float in [x0, x1]:
		k.block(Vector3(x - 3.0, y - h - 5.0, z - 3.0), Vector3(x + 3.0, y, z + 3.0), Kit.M.PAINT, o)
	for leaf: Array in [[x0 + 4.0, meet - 1.6, [0.0, 0.10, 0.23, 0.38, 0.54, 0.70, 0.85, 1.0]], [x1 - 4.0, meet + 1.6, [0.0, 0.08, 0.17, 0.30, 0.46, 0.64, 0.83, 1.0]]]:
		var at: Array = []
		for t: float in leaf[2]:
			at.append(lerpf(float(leaf[0]), float(leaf[1]), t))
		for i in at.size():
			var x: float = float(at[i])
			var thick: float = 2.2 if i == at.size() - 1 else 1.1
			k.block(Vector3(x - thick, y - h, z - 1.2), Vector3(x + thick, y - 1.6, z + 0.2), Kit.M.PAINT, o)
			if i == 0:
				continue
			var a: float = float(at[i - 1])
			for j in 4:                          # 세로살 사이의 마름모. 위아래 넷이고, 많이 당겨진 자리일수록 납작하다
				var top: float = y - h + 3.0 + (h - 8.0) * float(j) / 4.0
				var low: float = y - h + 3.0 + (h - 8.0) * float(j + 1) / 4.0
				rl.dull(Vector3(a, top, z + 1.4), Vector3(x, low, z + 1.4), 0.95)
				rl.dull(Vector3(a, low, z + 0.6), Vector3(x, top, z + 0.6), 0.95)
	for i in 5:                                  # 두 짝을 묶은 쇠사슬
		rl.dull(Vector3(meet - 7.0 + float(i) * 3.4, y - 62.0 + (3.0 if i % 2 == 0 else 0.0), z + 3.4), Vector3(meet - 3.6 + float(i) * 3.4, y - 62.0 + (0.0 if i % 2 == 0 else 3.0), z + 3.4), 1.3)
	st.settle(was)

# ── SILO-7 접근 통로 ───────────────────────────────────────

func _duct() -> void:
	k.zone = "mid"
	var c: Dictionary = rough(0.9)
	k.solid(Vector3(DUCT.end.x, 200.0, DEEP), Vector3(DUCT.end.x + 40.0, GROUND, BACK - THICK), Kit.M.CONCRETE, c, {"sides": "l"})
	k.solid(Vector3(1486.0, 200.0, DEEP - 40.0), Vector3(DUCT.end.x + 40.0, GROUND, DEEP), Kit.M.CONCRETE, c, {"sides": ""})
	dark(Vector3(1486.0, 190.0, DEEP - 40.0), Vector3(DUCT.end.x + 40.0, 204.0, BACK - THICK))
	dark(Vector3(1486.0, 200.0, DEEP), Vector3(1498.0, GROUND, BACK - THICK))
	st.fence(DUCT.position.x + 3.0, DUCT.end.x - 3.0, GROUND, BACK - 34.0, {"h": 104.0, "coil": false, "barb": false, "posts": [DUCT.position.x + 3.0, DUCT.position.x + 88.0, DUCT.end.x - 3.0]})

# ── 왼쪽. 역 이름과 노선도 ─────────────────────────────────

func _left() -> void:
	rl.roundel(470.0, 194.0, BACK, 66.0, {"tint": NAVY, "gone": 0.06, "core": 1.55})
	k.letters("seven", Vector3(470.0, 195.0, BACK + 1.2), 64.0, Kit.F.WALL, Color(0.050, 0.085, 0.115), 0.86)
	_route_map(Vector3(312.0, 214.0, BACK), Vector2(64.0, 38.0))
	rl.bench(322.0, GROUND, BACK + 26.0, 84.0)
	rl.dead_tube(262.0, 58.0, -66.0, CEIL, 46.0)
	rl.dead_tube(860.0, 50.0, -58.0, CEIL, 46.0, true)

# 노선도. 유리를 씌운 틀 속에 바랜 종이가 있고, 이 역의 자리는 검은 띠로 가려 놓았다
func _route_map(at: Vector3, half: Vector2) -> void:
	k.card(at.z + 3.0)
	k.block(at + Vector3(-half.x - 5.0, -half.y - 5.0, 0.0), at + Vector3(half.x + 5.0, half.y + 5.0, 3.0), Kit.M.PAINT, {"tint": Color(0.070, 0.082, 0.084), "wear": 0.6, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.6)})
	k.block(at + Vector3(-half.x, -half.y, 0.0), at + Vector3(half.x, half.y, 3.6), Kit.M.PLAIN, {"tint": Color(0.33, 0.315, 0.265), "b": Vector4(0.5, 0.0, 0.0, 0.0), "r": 0.2, "takes": true})
	var z: float = at.z + 3.6
	for e in [[Vector2(-0.90, -0.42), Vector2(-0.30, -0.42), 0], [Vector2(-0.30, -0.42), Vector2(0.16, 0.36), 0], [Vector2(0.16, 0.36), Vector2(0.88, 0.36), 0],
			[Vector2(-0.84, 0.52), Vector2(-0.10, 0.52), 1], [Vector2(-0.10, 0.52), Vector2(0.40, -0.34), 1], [Vector2(0.40, -0.34), Vector2(0.90, -0.34), 1],
			[Vector2(-0.62, -0.80), Vector2(-0.62, 0.84), 2], [Vector2(-0.86, 0.06), Vector2(0.70, 0.06), 3], [Vector2(0.70, 0.06), Vector2(0.70, 0.80), 3]]:
		var a: Vector2 = (e[0] as Vector2) * half
		var b: Vector2 = (e[1] as Vector2) * half
		var ink: Color = [Color(0.050, 0.095, 0.150), Color(0.170, 0.075, 0.045), Color(0.080, 0.110, 0.070), Color(0.150, 0.115, 0.050)][int(e[2])]
		k.mark(Kit.K.STRIPE, Vector3(at.x + (a.x + b.x) * 0.5, at.y + (a.y + b.y) * 0.5, z), Vector2((b - a).length() * 0.5 + 0.9, 1.5), Kit.F.WALL, ink, 0.96, Vector4.ZERO, rad_to_deg((b - a).angle()))
		var n: int = maxi(2, int((b - a).length() / 13.0))
		for i in n:
			var c: Vector2 = a.lerp(b, (float(i) + 0.5) / float(n))
			k.mark(Kit.K.STRIPE, Vector3(at.x + c.x, at.y + c.y, z), Vector2(1.7, 1.7), Kit.F.WALL, Color(0.42, 0.40, 0.35), 1.0)
	k.mark(Kit.K.STRIPE, Vector3(at.x - 9.0, at.y + 3.0, z), Vector2(8.0, 5.0), Kit.F.WALL, Color(0.016, 0.016, 0.017), 1.0, Vector4.ZERO, 3.0)
	k.mark(Kit.K.RUN, Vector3(at.x + half.x * 0.5, at.y, z), Vector2(half.x * 0.4, half.y), Kit.F.WALL, Color(0.110, 0.090, 0.060), 0.6, Vector4(8.0, 0.0, 0.0, 0.0))
	k.uncard()

# ── 문 닫은 매점. 지붕이 첫 발판이다 ───────────────────────

func _kiosk(d: Vector3) -> void:
	var a: float = d.x + 14.0
	var b: float = d.y - 14.0
	var y: float = d.z
	var skin: Dictionary = {"tint": Color(0.084, 0.090, 0.082), "wear": 0.55, "r": 1.0, "b": Vector4(0.8, 0.0, 0.0, 0.8), "takes": true}
	k.mass(Vector3(a, y + 7.0, -116.0), Vector3(b, GROUND, -18.0), {"sides": "lr"})
	k.block(Vector3(a, y + 7.0, -116.0), Vector3(b, GROUND, -18.0), Kit.M.PAINT, skin)
	k.close()
	k.card(-18.0)
	p.shutter(a + 14.0, a + 104.0, y + 32.0, GROUND - 7.0, -15.0, Color(0.094, 0.104, 0.102))
	p.shutter(a + 122.0, a + 176.0, y + 32.0, GROUND - 7.0, -15.0, Color(0.100, 0.096, 0.086))
	p.plate(Vector3(a + 190.0, y + 18.0, -18.0), Vector3(b - 8.0, GROUND - 3.0, -15.4), Color(0.050, 0.060, 0.062), 0.6, 0.8)
	k.block(Vector3(a + 6.0, y + 11.0, -18.0), Vector3(b - 6.0, y + 24.0, -13.0), Kit.M.PAINT, {"tint": NAVY * 0.8, "wear": 0.72, "r": 0.5, "b": Vector4(0.4, 0.0, 0.0, 0.8), "takes": true})
	k.mark(Kit.K.POSTER, Vector3(a + 204.0, y + 52.0, -15.4), Vector2(9.0, 13.0), Kit.F.WALL, Color(0.24, 0.225, 0.19), 0.7, Vector4(2.0, 0.42, 0.8, 7.0))
	k.block(Vector3(a - 1.0, GROUND - 7.0, -20.0), Vector3(b + 1.0, GROUND, -12.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.4, "wear": 0.8, "r": 0.8, "b": Vector4(0.0, 0.0, 1.0, 0.6)})
	k.uncard()
	k.mass(Vector3(d.x, y, -122.0), Vector3(d.y, y + 9.0, 6.0))
	k.block(Vector3(d.x, y, -122.0), Vector3(d.y, y + 9.0, 6.0), Kit.M.PAINT, {"tint": Color(0.110, 0.112, 0.106), "wear": 0.6, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 1.0), "takes": true})
	rl.lip(d.x, d.y, y, 3.4, 6.4)
	k.close()

# ── 오른쪽. SILO-7 의 배관과 비계 ──────────────────────────

func _pipes() -> void:
	var to: float = 1842.0
	# 뒷방의 벽에서 타일 벽까지 오는 토막. 앞뒤로 뻗은 것이라 접힌 면에 담는다. 관은 뒷벽 속까지 들어가 있다
	k.fold(Vector2(1304.0, BACK - 1.0), Vector2(1304.0, SHAFT_Z), 158.0, 202.0)
	k.bar(Kit.S.CYL, Vector3(1318.0, 180.0, SHAFT_Z - 8.0), Vector3(1318.0, 180.0, BACK - 2.0), 17.0, 17.0, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.30, "wear": 0.5, "r": 0.2, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	k.unfold()
	k.fold(Vector2(1289.0, BACK + 1.0), Vector2(1289.0, SHAFT_Z), 206.0, 230.0)
	k.bar(Kit.S.CYL, Vector3(1296.0, 218.0, SHAFT_Z - 8.0), Vector3(1296.0, 218.0, BACK), 9.0, 9.0, Kit.M.PAINT, {"tint": Color(0.050, 0.057, 0.055), "wear": 0.5, "r": 0.2, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	k.unfold()
	# 굽은 관은 곧은 관보다 30px 깊은 데서 시작한다. 깊이를 따로 주고, 이음 고리로 맞댄 자리를 덮는다
	var big: Dictionary = {"tint": Parts.STEEL_L * 0.8, "wear": 0.5}
	var thin: Dictionary = {"tint": Color(0.150, 0.170, 0.165), "wear": 0.5}
	k.card(BACK + 11.0)
	rl.run([Vector3(1318.0, 180.0, BACK - 2.2), Vector3(1318.0, 180.0, BACK + 30.0), Vector3(1351.0, 180.0, BACK + 30.0)], 17.0, big.merged({"bend": 32.0}))
	k.uncard()
	k.card(BACK + 8.0)
	rl.run([Vector3(1296.0, 218.0, BACK - 0.2), Vector3(1296.0, 218.0, BACK + 20.0), Vector3(1317.0, 218.0, BACK + 20.0)], 9.0, thin.merged({"bend": 20.0}))
	k.uncard()
	k.card(BACK + 40.0)
	rl.run([Vector3(1332.0, 180.0, BACK + 30.0), Vector3(to, 180.0, BACK + 30.0)], 17.0, big.merged({"ring": 118.0}))
	rl.collar(Vector3(1333.0, 180.0, BACK + 30.0), 17.0, Vector3.RIGHT, Parts.STEEL, 8)
	rl.collar(Vector3(1836.6, 180.0, BACK + 30.0), 17.0, Vector3.RIGHT, Parts.STEEL, 8)
	for x in [1402.0, 1530.0, 1604.0, 1758.0]:
		p.saddle(Vector3(float(x), 180.0, BACK + 30.0), 17.0, BACK)
	k.uncard()
	k.card(BACK + 25.0)
	rl.run([Vector3(1306.0, 218.0, BACK + 20.0), Vector3(to, 218.0, BACK + 20.0)], 9.0, thin.merged({"ring": 86.0}))
	rl.collar(Vector3(1307.0, 218.0, BACK + 20.0), 9.0, Vector3.RIGHT, Parts.STEEL, 0)
	rl.collar(Vector3(1836.6, 218.0, BACK + 20.0), 9.0, Vector3.RIGHT, Parts.STEEL, 0)
	k.uncard()
	rl.run([Vector3(1776.0, 218.0, BACK + 20.0), Vector3(1776.0, GROUND, BACK + 20.0)], 6.0, {"tint": Color(0.150, 0.170, 0.165), "wear": 0.5})
	rl.collar(Vector3(1776.0, GROUND - 1.4, BACK + 20.0), 6.0, Vector3.UP, Parts.STEEL)
	p.valve(Vector3(1436.0, 218.0, BACK + 20.0), 9.0, Color(0.150, 0.066, 0.042))

func _scaffold(d: Vector3) -> void:
	rl.cables(1408.0, WALL_X1 + 30.0, 142.0, BACK, {"n": 3, "gap": 5.0, "ends": [true, false]})
	const HIND: float = -37.6      # 뒷기둥의 깊이
	var posts: Array = [d.x + 16.0, d.x + 92.0, d.x + 190.0, d.y - 16.0]
	var was: int = k._p.size()
	st.scaffold(d.x, d.y, GROUND, [d.z], BACK, 6.4, {"posts": posts, "boards": false, "top": -13.5, "tie": false})
	# 널 바로 밑 뒤쪽의 가로대와 죔쇠는 널에 가려 어느 자리에서도 보이지 않는다. 가는 것은 앞뒤를 가리는 셈에서 빠져 널 위에 검은 줄로 그려지므로, 그늘만 드리우게 한다
	for i in range(was, k._p.size()):
		var b: AABB = k._bounds(k._p[i])
		if b.end.z < HIND + 8.0 and b.position.y > d.z and b.end.y < d.z + 8.0:
			k._p[i]["fold"] = Kit.UNSEEN
	# 밟는 널. 한 장의 폭이 8px 이라 저절로 나누게 두면 윗면이 구워지지 않고 검은 줄 두 가닥만 남는다. 한 덩어리로 묶어 윗면까지 굽는다
	k.mass(Vector3(d.x, d.z, HIND - 3.0), Vector3(d.y, d.z + 2.4, 6.0), {"sides": "tl"})
	st._boards(d.x, d.y, d.z, HIND - 3.0, 6.0, st.dice(Vector3(d.x, GROUND, 6.4)))
	st.lip(d.x, d.y, d.z, 3.2, 6.4)
	k.close()
	# 널 위로 솟은 뒷기둥과 난간. 널 밑의 기둥과 한 장이면 널에 가려야 할 데까지 널 위에 그려지므로 따로 담는다
	k.fold(Vector2(d.x + 8.0, HIND), Vector2(d.y - 8.0, HIND), d.z - 40.0, d.z, 1320.0)
	for x in posts:
		st.post(float(x), d.z - 36.0, d.z, HIND, 1.3, st.DEEP * 1.25)
	for up in [33.0, 17.2]:
		st.dull(Vector3(d.x + 11.0, d.z - float(up), HIND), Vector3(d.y - 11.0, d.z - float(up), HIND), 1.15)
	k.unfold()

# ── 표지판 ────────────────────────────────────────────────

func _signs() -> void:
	_plate("transfer", Vector3(145.0, 150.0, BACK + 2.4), Vector2(36.0, 12.0), 17.0)
	_plate("silo", Vector3(1634.0, 122.0, BACK + 2.4), Vector2(68.0, 13.0), 15.0)
	_hung("ground", Vector3(1075.0, 74.0, -60.0), Vector2(40.0, 13.0), 17.0)
	_hung("track", Vector3(1738.0, 92.0, -60.0), Vector2(62.0, 14.0), 17.0, true)
	k.zone = "mid"
	_hung("gate", Vector3(744.0, 156.0, -400.0), Vector2(62.0, 15.0), 18.0)
	k.zone = "near"
	k.card(STAIR_Z + 44.0)      # 울타리에 건 판. 철망의 앞에 걸려 있다
	k.block(Vector3(1018.0, 316.0, STAIR_Z + 42.6), Vector3(1150.0, 347.0, STAIR_Z + 44.0), Kit.M.PAINT, {"tint": Color(0.62, 0.60, 0.53), "wear": 0.4, "r": 0.4, "b": Vector4(0.5, 0.0, 0.0, 0.3), "takes": true})
	k.letters("shut", Vector3(1084.0, 332.0, STAIR_Z + 44.0), 19.0, Kit.F.WALL, Color(0.20, 0.022, 0.016), 0.94)
	k.uncard()

# 벽에 붙인 법랑 표지판. at 은 앞면의 가운데다
func _plate(word: String, at: Vector3, half: Vector2, high: float) -> void:
	k.card(at.z)
	k.block(at - Vector3(half.x, half.y, 2.4), at + Vector3(half.x, half.y, 0.0), Kit.M.PAINT, {"tint": NAVY * 0.9, "wear": 0.42, "r": 0.6, "b": Vector4(0.5, 0.0, 0.0, 0.3), "takes": true})
	k.letters(word, at, high, Kit.F.WALL, Color(0.46, 0.45, 0.41), 0.88)
	k.uncard()

# 천장에 두 줄로 매단 표지판. 속의 등은 꺼져 있다
func _hung(word: String, at: Vector3, half: Vector2, high: float, arrow: bool = false) -> void:
	k.card(at.z)
	k.block(at - Vector3(half.x + 2.0, half.y + 2.0, 9.0), at + Vector3(half.x + 2.0, half.y + 2.0, -1.0), Kit.M.PAINT, {"tint": Color(0.050, 0.056, 0.058), "wear": 0.5, "r": 1.0, "b": Vector4(0.7, 0.0, 0.0, 0.6)})
	k.block(at - Vector3(half.x, half.y, 8.0), at + Vector3(half.x, half.y, 0.0), Kit.M.PAINT, {"tint": NAVY * 0.9, "wear": 0.30, "r": 0.4, "b": Vector4(0.3, 0.0, 0.0, 0.3), "takes": true})
	for s in [-0.72, 0.72]:
		rl.dull(Vector3(at.x + half.x * float(s), CEIL if k.zone == "near" else 44.0, at.z - 5.0), Vector3(at.x + half.x * float(s), at.y - half.y, at.z - 5.0), 0.9)
	var ink := Color(0.46, 0.45, 0.41)
	k.letters(word, at - Vector3(13.0 if arrow else 0.0, 0.0, 0.0), high, Kit.F.WALL, ink, 0.88)
	if arrow:
		var c := Vector3(at.x + half.x - 17.0, at.y, at.z)
		k.mark(Kit.K.STRIPE, c - Vector3(2.0, 0.0, 0.0), Vector2(8.0, 1.5), Kit.F.WALL, ink, 0.95)
		for s in [-1.0, 1.0]:
			k.mark(Kit.K.STRIPE, c + Vector3(3.4, 2.9 * float(s), 0.0), Vector2(5.2, 1.5), Kit.F.WALL, ink, 0.95, Vector4.ZERO, -42.0 * float(s))
	k.uncard()

# ── 나가는 문 ──────────────────────────────────────────────

func _exit() -> void:
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.mount(map, "subway_0", BACK, Kit.M.TILE, tile(0.80, 0.52))
	placed = dev.place(map, "subway_0")

# ── 낡은 자국 ─────────────────────────────────────────────

func _wear() -> void:
	# 천장의 이음매로 물이 새어 벽을 타고 내린 자리
	for e in [[566.0, 150.0, 26.0, 84.0], [904.0, 170.0, 24.0, 104.0], [1452.0, 300.0, 46.0, 96.0], [28.0, 160.0, 30.0, 94.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + 10.0, BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.060, 0.050, 0.036), 0.75, Vector4(8.0, 0.35, 0.0, 0.0))
	for e in [[574.0, 170.0, 12.0, 90.0], [1262.0, 330.0, 14.0, 70.0]]:
		k.mark(Kit.K.BLEACH, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.40, 0.39, 0.35), 0.5, Vector4(6.0, 0.0, 0.0, 0.0))
	# 바닥에 고인 물. 계단에서 드는 빛이 비친다
	k.reopen(floor_)
	for e in [[1046.0, -118.0, 74.0, 26.0], [560.0, -132.0, 56.0, 20.0], [1504.0, -118.0, 66.0, 20.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	k.mark(Kit.K.SCUFF, Vector3(760.0, GROUND, -60.0), Vector2(700.0, 40.0), Kit.F.TOP, Color(0.10, 0.095, 0.085), 0.4)
	k.close()
	# 떨어진 타일 조각. 벽 밑에만 있다
	var d := RandomNumberGenerator.new()
	d.seed = 7
	for i in 46:
		var x: float = lerpf(1236.0, 1826.0, sqrt(d.randf()))
		if x > DUCT.position.x - 4.0 and x < DUCT.end.x + 4.0:
			continue
		var h := Vector3(d.randf_range(1.6, 4.6), d.randf_range(0.5, 1.1), d.randf_range(1.4, 2.6))
		k.put(Kit.S.BOX, Vector3(x, GROUND - h.y, BACK + 4.0 + 34.0 * pow(d.randf(), 2.0)), h, Kit.M.PLAIN, {"rot": Vector3(d.randf_range(-9.0, 9.0), d.randf_range(0.0, 180.0), d.randf_range(-9.0, 9.0)), "tint": (Color(0.30, 0.29, 0.255) if d.randf() < 0.6 else Color(0.12, 0.115, 0.10)) * d.randf_range(0.6, 1.0), "r": 0.2, "takes": false})

# ── 빛 ────────────────────────────────────────────────────

func _lights() -> void:
	# 땅 위의 가로등. 널 틈으로만 들어오므로 빛의 뿔을 계단 입구에 맞춰 좁혔다
	var aim: Vector3 = (Vector3(1075.0, 154.0, BOARD_Z) - STREET_LAMP).normalized()
	var u: Vector3 = Vector3.UP.cross(aim).normalized() * 10.0
	k.rect_light(STREET_LAMP, u, aim.cross(u.normalized()) * 10.0, aim, rl.AMBER, 74000.0, 8.0, 9.6, G.LEAK)
	# 같은 빛이 널 틈에서 흩어져 계단을 위에서 쓸어내린다. 디딤판은 밝고 챌판은 어두워 계단의 단이 읽힌다
	k.rect_light(Vector3((STAIR_X0 + STAIR_X1) * 0.5, 146.0, BOARD_Z + 8.0), Vector3(108.0, 0.0, 0.0), Vector3(0.0, 40.0, 0.0), Vector3(0.0, 0.55, 0.835), rl.AMBER, 1.0, 70.0, 89.0, G.SKY)
	# 천장에 임시로 건 작업등. 줄의 두 끝은 양쪽 벽 속으로 들어간다
	for i in HOOKS.size():
		var at: Vector3 = HOOKS[i]
		if i < HOOKS.size() - 1:
			p.sag(at, HOOKS[i + 1], (float((HOOKS[i + 1] as Vector3).x) - at.x) * 0.055, 0.95, Parts.BLACK)
		if i > 0 and i < HOOKS.size() - 1:
			rl.dull(Vector3(at.x, CEIL, at.z), at + Vector3(0.0, 1.0, 0.0), 0.8)
			rl.shade_lamp(_lamp(i), 12.0, float(HANG[i][1]), float(HANG[i][0]) - 8.5, {"group": G.LAMP, "rope": true, "inner": 44.0, "outer": 78.0})
	# 두 통로의 끝에 남은 등
	k.zone = "mid"
	rl.bulkhead(Vector3(PASSAGE.x - PASSAGE.y + 4.0, 262.0, -470.0), 6.0, 60.0, 0.0, {"group": G.PASS})
	rl.bulkhead(Vector3(DUCT.end.x - 44.0, 306.0, DEEP + 4.0), 6.0, 60.0, 0.0, {"group": G.PASS})
	k.zone = "near"
	rl.fill(X0, X1, FILL_Y, 0.36, {"group": G.FILL, "z": 1000.0})
