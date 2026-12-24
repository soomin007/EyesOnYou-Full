extends RefCounted

# 폐쇄 지하철의 둘째 방(1막). 무인 화물 열차가 아직 다니는 선로다. 카메라는 선로 건너편에서 벽 쪽을 본다.
# 앞에서 뒤로 선로를 걷어 낸 웅덩이, 열차가 달리는 선로, 요원이 걷는 보수 통로, 벽이 차례로 놓인다. 닳아서 빛나는 레일은 그 선로 하나뿐이다.
#
# 4600px 를 셋으로 나눈다. 승강장이 헐린 역(x 1640 까지), 등이 거의 죽은 굴(3040 까지), 환승홀로 트이는 갈림목이다.
# 대피 칸 다섯은 벽보다 앞으로 나온 굵은 기둥을 파낸 것이다. 기둥과 기둥 사이가 뒤로 깊이 열려 있어, 파란 칸과 깊은 공간이 번갈아 지나간다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsSubway 의 둘째 토막)에서 읽는다. 바닥은 y = 420 이다.
#     python tools/bake/bake.py shoot subway_1 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view subway_1 <그림.jpg> --cam "640,260;1200,260;1850,260;2500,260;3200,260;3960,260" --zoom 0.625

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Rail: GDScript = preload("res://tools/bake/parts/Rail.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")

const X0: float = -200.0
const X1: float = 4820.0
const GROUND: float = 420.0       # 보수 통로의 윗면
const CEIL: float = -120.0        # 천장의 아랫면
const NEAR: float = 840.0         # 천장의 앞 끝
const WALK: float = 3.0           # 보수 통로의 앞 끝
const TRACK_Z: float = 39.0       # 선로의 가운데. 레일 둘이 15 와 63 에 놓인다
const BED: float = 112.0          # 자갈이 끝나고 턱이 시작하는 자리
const CURB: float = 126.0         # 턱의 앞면
const PIT: float = 452.0          # 선로를 걷어 낸 자리의 바닥. 물이 고여 있다
const HITHER: float = 500.0       # 앞쪽 바닥의 끝. 화면 아래로 벗어난 자리다
const FACE: float = -15.0         # 대피 칸을 품은 기둥의 앞면(Devices.mounts)
const HALF: float = 114.0         # 그 기둥의 반 폭
const NOOK: float = 149.0         # 기둥에 칸을 파낸 높이. 위 끝은 문틀의 인방이 가린다
const FILL_Y: float = -30.0

const STATION: float = -176.0     # 역의 타일 벽
const COVE: float = 74.0
const BEAD: float = 66.0          # 타일이 끝나고 콘크리트가 시작하는 높이
const PLAT: float = 385.0         # 승강장의 윗면
const PLAT_Z: float = -96.0       # 승강장의 앞 끝
const PLAT_X: float = 316.0       # 승강장이 끝나는 자리

const MOUTH: float = 1640.0       # 굴의 입구
const BORE: float = -62.0         # 굴의 벽
const RIBS: Array = [[1638.0, 22.0, 26.0, -1], [2034.0, 11.0, 14.0, 0], [2352.0, 11.0, 14.0, 0], [3044.0, 22.0, 26.0, 1]]      # 굴의 뼈대. 가운데 x, 반 폭, 두께, 굽은 천장이 끝나는 쪽
const FAN: Vector3 = Vector3(1868.0, 226.0, 90.0)      # 굴의 벽에 난 환풍기의 가운데와 반지름
const ROUND: float = 200.0        # 굴의 벽이 천장으로 굽는 반지름
const ARCHES: Array = [[2526.0, 126.0], [2812.0, 112.0]]      # 옆 굴로 뚫린 아치의 가운데와 반지름. 두 벽 조각이 x 2676 에서 맞닿는다
const LEG: float = 186.0          # 아치의 곧은 부분
const SIDE_BACK: float = -300.0   # 옆 굴의 벽
const SECOND: float = -200.0      # 옆 굴과 홀을 지나는 녹슨 선로의 가운데

const OPEN: float = 3040.0        # 굴이 끝나고 홀이 시작하는 자리
const HALL: float = -640.0        # 홀의 끝
const OVER: float = -262.0        # 건너편 승강장의 앞 끝
const ROW: Array = [3372.0, 3652.0, 3872.0, 4212.0]      # 건너편 승강장의 기둥과 천장 보

const TILE_TINT: Color = Color(0.46, 0.45, 0.40)
const NAVY: Color = Color(0.060, 0.110, 0.150)
const ENAMEL: Color = Color(0.36, 0.355, 0.33)

# 빛 묶음(비트)
enum G { LAMP = 1, SIDE = 2, CAR = 4, FILL = 8, NICHE = 16, DIM = 32, VENT = 64, HALL = 128 }

const GRIT: Color = Color(0.128, 0.114, 0.098)      # 자갈

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var rl: RefCounted = null
var ru: RefCounted = null
var dev: RefCounted = null
var map: Dictionary = MapData.room("route_subway", 1)
var placed: Array[String] = []
var floors: Array[int] = []      # 역, 굴, 홀의 바닥

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.SIDE | G.CAR,
		"fog": 0.00042, "fog_g": 0.42, "amb": Vector4(0.0030, 0.0046, 0.0074, 0.022),
		"fog_tint": Vector4(0.86, 0.94, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.35, 0.6),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.2, "spp": 96, "lens": 2.0, "focus": -400.0},
		"mid": {"scale": 1.25, "spp": 96, "lens": 1.0, "focus": -160.0},
		"near": {"scale": 1.32, "spp": 80},
		"low": {"scale": 1.0, "spp": 80, "near": 300.0},
		"roof": {"scale": 0.26, "spp": 64, "near": 940.0},
		"hither": {"scale": 0.5, "spp": 64, "near": 600.0, "lens": 3.0, "focus": 0.0},
	}

# 매단 등. 자리, 갓의 반지름, 세기, 빛의 묶음, 빛줄기의 너비
const LAMPS: Array = [
	[Vector3(300.0, 74.0, -84.0), 12.0, 1100.0, G.LAMP, 60.0],
	[Vector3(1130.0, 62.0, -84.0), 12.0, 520.0, G.LAMP, 60.0],
	[Vector3(3716.0, 120.0, -60.0), 12.0, 380.0, G.LAMP, 56.0],
	[Vector3(3506.0, 126.0, -500.0), 13.0, 2000.0, G.HALL, 84.0],
	[Vector3(3806.0, 150.0, -500.0), 13.0, 1100.0, G.HALL, 76.0],
]

func beams() -> Array:
	var out: Array = [{"name": "vent", "from": Vector3(FAN.x, FAN.y - 60.0, BORE - 30.0), "to": Vector3(FAN.x + 20.0, GROUND, 40.0), "wide": 92.0, "fog_lights": G.VENT, "behind": BORE + 24.0, "eye": FAN.x, "order": [[BORE + 24.0, 1.0]]}]
	for i in LAMPS.size():
		var at: Vector3 = LAMPS[i][0]
		out.append({"name": "lamp_%d" % i, "from": at, "to": Vector3(at.x, GROUND, at.z), "wide": float(LAMPS[i][4]), "fog_lights": int(LAMPS[i][3]), "behind": at.z, "eye": at.x, "order": [[at.z, 1.0]]})
	return out

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 12.0, WALK], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	rl = Rail.new(kit)
	ru = Ruin.new(kit)
	dev = Devices.new(kit)
	_floor()
	_roof()
	_station()
	_platform()
	_tunnel()
	_side()
	_hall()
	k.zone = "near"
	_piers()
	var d: Array[Vector3] = st.decks(map)
	_concourse(d[0])
	_gallery(d[1])
	_relay(d[2])
	_steps(d)
	_exit()
	_signs()
	_wear()
	_lights()

func tile(gone: float, tone: float = 1.0) -> Dictionary:
	return rl.skin(TILE_TINT * tone, Vector4(0.0, 0.0, 0.9, gone))

func rough(tint: float = 1.0) -> Dictionary:
	return rl.skin(Parts.CONC_DARK * tint, Vector4(130.0, 96.0, 0.9, 0.7), 41)

# 굴의 콘크리트 벽
func seg(tint: float = 1.0) -> Dictionary:
	return rl.skin(Parts.CONC_DARK * 0.8 * tint, Vector4(212.0, 118.0, 0.9, 0.6), 43)

# 화면에는 보이지 않고 빛만 막는 벽
func dark(lo: Vector3, hi: Vector3) -> void:
	k.unseen()
	k.block(lo, hi, Kit.M.CONCRETE, rough(0.8))
	k.unfold()

# ── 바닥과 선로 ───────────────────────────────────────────

func _floor() -> void:
	k.zone = "near"
	# 바닥은 세 덩어리다. 4600px 를 한 장으로 두면 어느 한 곳에 선 물건의 깊이마다 끝에서 끝까지 잘려 조각이 1,400개가 된다
	for e in [[X0, MOUTH, 0.80, 150.0, 14], [MOUTH, OPEN, 0.66, 190.0, 15], [OPEN, X1, 0.76, 150.0, 16]]:
		var a: float = float(e[0])
		var b: float = float(e[1])
		floors.append(k.mass(Vector3(a, GROUND, STATION - 6.0), Vector3(b, GROUND + 10.0, WALK), {"sides": "t", "look": "floor", "with": floors[-1] if not floors.is_empty() else -1}))
		k.block(Vector3(a, GROUND, STATION - 6.0), Vector3(b, GROUND + 10.0, WALK - 1.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * float(e[2]), "b": Vector4(float(e[3]), 0.0, 0.9, 0.7), "seed": int(e[4]), "takes": true})
		rl.lip(a, b, GROUND, 3.6, WALK, 0.15)
		k.close()
	k.zone = "low"
	rl.track(X0, X1, GROUND + 5.6, TRACK_Z, {"wide": BED - TRACK_Z, "bed": 8.0, "worn": true, "wood": false, "tie": Parts.CONC * 0.60, "tint": GRIT})
	var m: int = k.solid(Vector3(X0, GROUND + 2.0, BED), Vector3(X1, PIT + 6.0, CURB), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "wear": 0.8, "r": 1.6, "b": Vector4(118.0, 0.0, 0.2, 0.9), "seed": 21, "takes": true}, {"sides": "t"})
	k.reopen(m)
	for e in [[64.0, 26.0], [402.0, 34.0], [838.0, 22.0], [1094.0, 40.0], [1522.0, 30.0], [1986.0, 44.0], [2310.0, 24.0], [2744.0, 36.0], [3098.0, 28.0], [3462.0, 42.0], [3820.0, 24.0], [4236.0, 36.0]]:      # 자갈에서 스며 나온 물 자국
		k.mark(Kit.K.RUN, Vector3(float(e[0]), GROUND + 20.0, CURB), Vector2(float(e[1]), 18.0), Kit.F.WALL, Color(0.046, 0.040, 0.030), 0.8, Vector4(5.0, 0.4, 0.0, 0.0))
	k.close()
	k.zone = "hither"
	k.solid(Vector3(X0, PIT, CURB - 4.0), Vector3(X1, PIT + 6.0, HITHER), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.34, "b": Vector4(170.0, 0.0, 0.9, 0.8), "seed": 19, "takes": true}, {"sides": "t", "look": "across"})
	for e in [[210.0, 210.0, 330.0, 40.0], [900.0, 250.0, 420.0, 52.0], [1700.0, 204.0, 300.0, 36.0], [2480.0, 240.0, 460.0, 50.0], [3260.0, 212.0, 280.0, 40.0], [4060.0, 236.0, 480.0, 48.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), PIT, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	k.zone = "near"

# ── 천장 ──────────────────────────────────────────────────

func _roof() -> void:
	k.zone = "roof"
	k.solid(Vector3(X0, CEIL - 5.0, STATION + COVE), Vector3(MOUTH, CEIL, NEAR), Kit.M.CONCRETE, rough(0.8), {"sides": "b"})
	k.solid(Vector3(MOUTH, CEIL - 5.0, BORE + ROUND), Vector3(OPEN, CEIL, NEAR), Kit.M.CONCRETE, seg(0.8), {"sides": "b"})
	k.solid(Vector3(OPEN, CEIL - 5.0, HALL - 40.0), Vector3(X1, CEIL, NEAR), Kit.M.CONCRETE, rough(0.7), {"sides": "b"})
	for e in [-40.0, 300.0, 842.0, 1190.0]:
		k.solid(Vector3(float(e) - 13.0, CEIL, STATION), Vector3(float(e) + 13.0, CEIL + 25.0, NEAR), Kit.M.CONCRETE, rough(0.7), {"sides": "lrb"})
	for e in RIBS:      # 굴의 뼈대는 천장에서도 보로 이어진다
		k.solid(Vector3(float(e[0]) - float(e[1]), CEIL, BORE + ROUND), Vector3(float(e[0]) + float(e[1]), CEIL + float(e[2]), NEAR), Kit.M.CONCRETE, rough(0.7), {"sides": "lrb"})
	for x in ROW:
		k.solid(Vector3(float(x) - 17.0, CEIL, HALL), Vector3(float(x) + 17.0, CEIL + 30.0, NEAR), Kit.M.CONCRETE, rough(0.7), {"sides": "lrb"})
	k.zone = "near"
	rl.haunch(X0, MOUTH, CEIL, STATION, COVE, {"tint": Parts.CONC_DARK * 0.72})
	rl.haunch(float(RIBS[0][0]), float(RIBS[-1][0]), CEIL, BORE, ROUND, seg(0.9))

# ── 역 ────────────────────────────────────────────────────

func _station() -> void:
	k.zone = "near"
	var m: int = k.mass(Vector3(X0, BEAD, STATION - 40.0), Vector3(MOUTH, GROUND, STATION), {"sides": "", "hollow": true})
	k.block(Vector3(X0, BEAD, STATION - 40.0), Vector3(620.0, GROUND, STATION), Kit.M.TILE, tile(0.30, 0.94))
	k.block(Vector3(620.0, BEAD, STATION - 40.0), Vector3(MOUTH, PLAT, STATION), Kit.M.TILE, tile(0.62, 0.84))
	k.block(Vector3(620.0, PLAT, STATION - 40.0), Vector3(MOUTH, GROUND, STATION), Kit.M.CONCRETE, rough(0.7))      # 헐린 승강장이 붙어 있던 자리
	k.close()
	rl.wall_with(X0, MOUTH, CEIL - 20.0, BEAD, STATION, Kit.M.CONCRETE, rough(0.8), [], 40.0)
	rl.roundel(132.0, 214.0, STATION, 58.0, {"tint": NAVY, "gone": 0.10, "core": 1.55})
	k.letters("seven", Vector3(132.0, 215.0, STATION + 1.2), 56.0, Kit.F.WALL, Color(0.050, 0.085, 0.115), 0.86)
	rl.rebars(Vector3(780.0, PLAT + 6.0, STATION), Vector3(1376.0, PLAT + 6.0, STATION), Vector3(0.0, 0.25, 1.0), 13.0, 15)
	k.solid(Vector3(X0, BEAD - 10.0, STATION), Vector3(MOUTH, BEAD + 2.0, STATION + 9.0), Kit.M.CONCRETE, {"tint": Color(0.090, 0.086, 0.078), "wear": 0.6, "r": 1.6, "b": Vector4(0.0, 0.0, 1.0, 0.8), "takes": true})

# 승강장의 오른쪽 끝. 요원이 여기서 선로로 내려왔다
func _platform() -> void:
	k.zone = "near"
	rl.platform(X0, PLAT_X, PLAT, GROUND, STATION, PLAT_Z, {"lip": false, "warn": false, "holes": []})
	rl.bench(232.0, PLAT, STATION + 24.0, 72.0)
	for i in 2:
		var x: float = PLAT_X + 15.0 * float(i)
		var y: float = PLAT + 11.7 * float(i + 1)
		k.solid(Vector3(x, y, STATION), Vector3(x + 15.0, GROUND, PLAT_Z - 12.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "wear": 0.8, "r": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.5)}, {"sides": "tr"})

# ── 굴 ────────────────────────────────────────────────────

func _tunnel() -> void:
	k.zone = "near"
	var s: Dictionary = seg()
	var fan: Rect2 = rl.ventilator(FAN.x, FAN.y, BORE, FAN.z, {"skin": s})
	var gaps: Array = [fan, Rect2(2200.0 - 92.0, GROUND - NOOK, 184.0, NOOK)]
	for a in ARCHES:
		gaps.append(rl.portal(float(a[0]), GROUND, BORE, float(a[1]), LEG, 40.0, {"skin": s}))
	rl.wall_with(MOUTH - 30.0, OPEN, CEIL + ROUND, GROUND, BORE, Kit.M.CONCRETE, s, gaps, 40.0)
	for i in RIBS.size():
		var e: Array = RIBS[i]
		rl.rib(float(e[0]), CEIL, GROUND, BORE, {"half": float(e[1]), "thick": float(e[2]), "r": ROUND - float(e[2]), "z1": BORE + ROUND + 6.0, "tint": Parts.CONC_DARK * 0.8, "cap": int(e[3]), "from": FACE, "leg": float(e[1]) if i < 3 else 10.0})      # 마지막 뼈대는 대피 칸을 품은 기둥에 묻힌다
	rl.cables(MOUTH + 40.0, 2092.0, 92.0, BORE, {"n": 4, "ends": [false, false]})
	# 환풍기 뒤의 환기 갱. 위가 땅으로 뚫려 있어 가로등빛이 내려온다. 눈에 보이는 것은 날개 사이의 뒷벽뿐이다
	k.zone = "mid"
	k.solid(Vector3(FAN.x - 130.0, 118.0, -310.0), Vector3(FAN.x + 130.0, 376.0, -290.0), Kit.M.CONCRETE, rough(0.9), {"sides": ""})
	dark(Vector3(FAN.x - 150.0, -560.0, -320.0), Vector3(FAN.x + 150.0, 118.0, -290.0))
	dark(Vector3(FAN.x - 150.0, -560.0, -300.0), Vector3(FAN.x - 130.0, 400.0, BORE - 40.0))
	dark(Vector3(FAN.x + 130.0, -560.0, -300.0), Vector3(FAN.x + 150.0, 400.0, BORE - 40.0))
	dark(Vector3(FAN.x - 150.0, -560.0, BORE - 44.0), Vector3(FAN.x + 150.0, CEIL + ROUND, BORE - 38.0))
	dark(Vector3(FAN.x - 150.0, 380.0, -300.0), Vector3(FAN.x + 150.0, 400.0, BORE - 40.0))

# 옆 굴. 오른쪽 어딘가에 있는 다음 역의 불빛이 벽을 스친다. 레일은 녹슬어 빛나지 않는다
func _side() -> void:
	k.zone = "mid"
	k.solid(Vector3(2180.0, GROUND, SIDE_BACK - 40.0), Vector3(3140.0, GROUND + 10.0, STATION - 6.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "b": Vector4(150.0, 0.0, 0.9, 0.7), "seed": 17, "takes": true}, {"sides": "t"})
	k.solid(Vector3(2180.0, 40.0, SIDE_BACK - 40.0), Vector3(3140.0, GROUND, SIDE_BACK), Kit.M.CONCRETE, seg(1.1), {"sides": ""})
	rl.track(2180.0, 3140.0, GROUND, SECOND, {"bed": 0.0})
	for e in [[2452.0, 9.0], [2624.0, 14.0], [2716.0, 9.0], [2894.0, 14.0]]:      # 빛이 스치면 긴 그늘을 끄는 벽기둥
		k.solid(Vector3(float(e[0]) - float(e[1]), 40.0, SIDE_BACK), Vector3(float(e[0]) + float(e[1]), GROUND, SIDE_BACK + 16.0), Kit.M.CONCRETE, seg(1.0), {"sides": "r"})
	rl.cables(2180.0, 3140.0, 212.0, SIDE_BACK + 16.0, {"n": 3, "ends": [false, false]})
	dark(Vector3(2180.0, 30.0, SIDE_BACK), Vector3(3240.0, 90.0, BORE - 40.0))
	dark(Vector3(2180.0, 30.0, SIDE_BACK), Vector3(2190.0, GROUND, Devices.NICHE_BACK - 8.0))      # x 2200 의 대피 칸이 굴의 벽보다 깊어서 그 뒤에서 멈춘다

# ── 홀 ────────────────────────────────────────────────────

# 환승하던 넓은 홀. 옆 굴에서 나온 녹슨 선로 너머에 건너편 승강장이 있고, 그 벽만 등이 비춘다. 앞의 기둥은 그 빛을 등져 검게 보인다.
func _hall() -> void:
	k.zone = "mid"
	var x0: float = OPEN - 40.0
	k.solid(Vector3(x0, GROUND, OVER - 20.0), Vector3(X1, GROUND + 10.0, STATION - 6.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "b": Vector4(150.0, 0.0, 0.9, 0.7), "seed": 18, "takes": true}, {"sides": "t"})
	rl.track(x0, X1, GROUND, SECOND, {"bed": 0.0})
	rl.platform(x0, X1, PLAT, GROUND, HALL, OVER, {"lip": false, "holes": [3330.0, 4290.0]})
	k.solid(Vector3(x0, BEAD, HALL - 40.0), Vector3(X1, PLAT, HALL), Kit.M.TILE, tile(0.35, 1.0), {"sides": ""})
	k.solid(Vector3(x0, CEIL - 20.0, HALL - 40.0), Vector3(X1, BEAD, HALL), Kit.M.CONCRETE, rough(0.8), {"sides": ""})
	k.solid(Vector3(3150.0, CEIL, HALL), Vector3(3170.0, PLAT, SIDE_BACK), Kit.M.CONCRETE, rough(0.8), {"sides": "r"})      # 홀의 왼쪽 벽. 옆 굴의 입구만 비어 있다
	k.solid(Vector3(3150.0, CEIL, SIDE_BACK), Vector3(3170.0, 90.0, STATION + 6.0), Kit.M.CONCRETE, rough(0.8), {"sides": "r"})
	rl.roundel(3530.0, 236.0, HALL, 60.0, {"tint": NAVY * 0.6, "gone": 0.12, "core": 1.55})
	k.letters("seven", Vector3(3530.0, 237.0, HALL + 1.2), 58.0, Kit.F.WALL, Color(0.024, 0.042, 0.058), 0.95)
	for x in [3430.0, 3646.0, 4330.0]:
		rl.bench(float(x), PLAT, HALL + 24.0, 72.0)
	for x in ROW:
		rl.column(float(x), CEIL, PLAT, OVER - 66.0, 17.0, {"b": Vector4(0.0, 0.0, 0.9, 0.35)})
	rl.carriage(4548.0, GROUND - rl.RAIL_TOP, SECOND + 55.0, {"group": G.CAR, "lip": false, "power": 60.0})

# ── 대피 칸을 품은 기둥 ───────────────────────────────────

func _piers() -> void:
	var looks: Array = [[STATION, Kit.M.TILE, tile(0.45, 0.80)], [STATION, Kit.M.TILE, tile(0.72, 0.70)], [BORE, Kit.M.CONCRETE, seg(0.95)], [-170.0, Kit.M.CONCRETE, seg(0.95)], [-170.0, Kit.M.CONCRETE, rough(0.9)]]
	var xs: Array = map["cover_niches"]
	for i in xs.size():
		_pier(float(xs[i]), float(looks[i][0]), int(looks[i][1]), looks[i][2])

func _pier(x: float, back: float, mat: int, look: Dictionary) -> void:
	var h: float = GROUND - NOOK
	k.mass(Vector3(x - HALF, CEIL, back), Vector3(x + HALF, GROUND, FACE), {"sides": "lr", "hollow": true})
	k.block(Vector3(x - HALF, CEIL, back), Vector3(x - 92.0, GROUND, FACE), mat, look)
	k.block(Vector3(x + 92.0, CEIL, back), Vector3(x + HALF, GROUND, FACE), mat, look)
	k.block(Vector3(x - 92.0, CEIL, back), Vector3(x + 92.0, h, FACE), mat, look)
	k.close()

# ── 발판 ──────────────────────────────────────────────────

# 끊어진 대합실 바닥. 선로 위를 덮던 층이 이 조각만 남았다
func _concourse(d: Vector3) -> void:
	var y: float = d.z
	var pier: float = 650.0 + HALF
	k.mass(Vector3(d.x, y, STATION), Vector3(d.y, y + 14.0, 6.4), {"sides": "tbr", "hollow": true, "tol": 9.0})
	k.put(Kit.S.RAGGED, Vector3((pier + d.y) * 0.5, y + 7.0, (STATION + 6.4) * 0.5), Vector3((d.y - pier) * 0.5, 7.0, (6.4 - STATION) * 0.5), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "r": 0.6, "wear": 0.8, "a": Vector4(8.0, 9.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.6, 0.5)})
	k.block(Vector3(d.x, y, FACE + 5.0), Vector3(pier, y + 14.0, 6.4), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "r": 0.6, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.6, 0.5)})
	rl.lip(d.x, d.y, y, 3.6, 6.7)
	k.close()
	for x in [908.0, 1204.0]:
		rl.column(float(x), y + 14.0, GROUND, -58.0, 15.0, {"b": Vector4(0.0, 0.0, 0.9, 0.55)})
	rl.ad_frame(1060.0, 176.0, STATION, 176.0, 70.0, {"kind": 0.0, "tear": 0.42, "seed": 4.0, "lamps": 3})

# 옆 굴 앞을 지나는 철제 점검 통로
func _gallery(d: Vector3) -> void:
	rl.shelf(d.x, d.y, d.z, BORE, 6.4, {"feet": [2384.0, 2676.0, 2938.0], "rail": 30.0})

# 신호 기계실. 지붕이 발판이다
func _relay(d: Vector3) -> void:
	var y: float = d.z
	var pier: float = 4050.0 - HALF
	k.solid(Vector3(d.x + 14.0, y + 12.0, -150.0), Vector3(pier, GROUND, -24.0), Kit.M.CONCRETE, rough(0.9), {"sides": "lr"})
	k.mass(Vector3(d.x, y, -156.0), Vector3(d.y, y + 12.0, 6.4), {"sides": "tbl", "hollow": true})
	k.block(Vector3(d.x, y, -156.0), Vector3(pier, y + 12.0, 6.4), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.9, "r": 0.8, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.7, 0.6)})
	k.block(Vector3(pier, y, FACE + 5.0), Vector3(d.y, y + 12.0, 6.4), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.9, "r": 0.8, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.7, 0.6)})
	rl.lip(d.x, d.y, y, 3.6, 6.7)
	k.close()
	# 두 짝 쇠문과 통풍구. 기계를 들이는 문이라 사람 키보다 높다
	var z: float = -24.0
	var iron: Color = Color(0.062, 0.076, 0.078)
	var x: float = 3634.0
	p.plate(Vector3(x - 5.0, 336.0, z - 2.0), Vector3(x + 93.0, 341.0, z + 2.6), iron * 0.8, 0.6)
	for s in [x - 5.0, x + 88.0]:
		p.plate(Vector3(float(s), 341.0, z - 2.0), Vector3(float(s) + 5.0, GROUND, z + 2.6), iron * 0.8, 0.6)
	for i in 2:
		var a: float = x + 44.0 * float(i)
		p.plate(Vector3(a + 0.5, 341.0, z - 2.0), Vector3(a + 43.5, GROUND - 1.0, z + 1.2), iron, 0.6)
		_louvre(Vector3(a + 22.0, 362.0, z + 1.2), Vector2(15.0, 12.0), iron)
		p.plate(Vector3(a + (36.0 if i == 0 else 4.0), 380.0, z + 1.2), Vector3(a + (39.4 if i == 0 else 7.4), 392.0, z + 3.6), Parts.STEEL_L * 0.8, 0.4)
	_louvre(Vector3(3812.0, 316.0, z), Vector2(52.0, 20.0), iron)
	k.block(Vector3(d.x + 14.0, GROUND - 13.0, z), Vector3(pier, GROUND, z + 4.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "wear": 0.7, "r": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true})
	p.cabinet(Vector3(3876.0, 340.0, z), Vector3(3914.0, 398.0, z + 13.0), iron * 1.3)
	p.conduit(Vector3(3895.0, y + 12.0, z + 4.0), Vector3(3895.0, 340.0, z + 4.0), 2.0, Parts.ZINC * 0.3)

# 비스듬한 살이 든 통풍구. at 은 벽면의 가운데다
func _louvre(at: Vector3, half: Vector2, tint: Color) -> void:
	k.block(at - Vector3(half.x, half.y, 1.0), at + Vector3(half.x, half.y, 0.3), Kit.M.PLAIN, rl.HOLE)
	k.put(Kit.S.SLATS, at + Vector3(0.0, 0.0, 1.6), Vector3(half.x, half.y, 1.4), Kit.M.PAINT, {"tint": tint * 1.1, "wear": 0.5, "a": Vector4(5.0, 0.9, 0.8, 0.0)})
	for s in [-1.0, 1.0]:
		p.plate(at + Vector3(half.x * float(s) - 1.4, -half.y - 1.4, -0.5), at + Vector3(half.x * float(s) + 1.4, half.y + 1.4, 3.6), tint * 0.9, 0.6)
		p.plate(at + Vector3(-half.x, half.y * float(s) - 1.4, -0.5), at + Vector3(half.x, half.y * float(s) + 1.4, 3.6), tint * 0.9, 0.6)

# 큰 발판으로 올라서는 작은 발판 셋
func _steps(d: Array[Vector3]) -> void:
	for i in [3, 4]:
		var s: Vector3 = d[i]
		k.mass(Vector3(s.x, s.z, -9.0), Vector3(s.y, s.z + 4.0, 6.4), {"sides": "tb"})
		k.block(Vector3(s.x, s.z, -9.0), Vector3(s.y, s.z + 3.4, 6.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.6, "wear": 0.6})
		rl.lip(s.x, s.y, s.z, 3.6, 6.4)
		k.close()
		# 대피 칸의 인방에 매달았다. 문틀보다 바깥으로 나간 끝은 문설주에 붙인 봉이 든다
		var post: float = float(map["cover_niches"][0 if i == 3 else 2]) + 95.5
		for x in [s.x + 7.0, minf(s.y - 7.0, post)]:
			p.plate(Vector3(float(x) - 4.0, GROUND - 152.0, -9.6), Vector3(float(x) + 4.0, GROUND - 144.0, -6.6), rl.DARK, 0.5)
			rl.bar(Vector3(float(x), GROUND - 148.0, -5.6), Vector3(float(x), s.z + 3.0, -5.6), 1.4, 1.4, rl.DARK)
	var c: Vector3 = d[5]
	rl.stand(c.x, c.y, c.z, GROUND, -52.0, 6.4)
	for e in [[c.x, "l"], [c.y, "r"]]:      # 발판 양 끝의 옆판. 비스듬히 볼 때 그 자리로 뒤의 벽이 비치지 않게 한다
		k.solid(Vector3(float(e[0]) - 1.0, c.z + 0.4, -51.0), Vector3(float(e[0]) + 1.0, c.z + 7.0, 4.8), Kit.M.PAINT, {"tint": rl.DARK, "wear": 0.6}, {"sides": str(e[1])})

# ── 장치 ──────────────────────────────────────────────────

func _exit() -> void:
	dev.group = G.NICHE
	# 대피 칸의 문턱은 저마다 선 자리의 바닥에 붙인다. 나머지 장치는 모두 마지막 바닥에 있다
	for x in map["cover_niches"]:
		dev.base = floors[0 if float(x) < MOUTH else (1 if float(x) < OPEN else 2)]
		dev.niche(float(x), GROUND, float(map.get("niche_half", 90.0)), {"sign": ["refuge", "refuge_en"], "wall": rl.skin(Color(0.200, 0.158, 0.134), Vector4(0.0, 0.0, 0.6, 0.45), 47).merged({"mat": Kit.M.BRICK})})
	dev.base = floors[-1]
	var rest: Dictionary = map.duplicate()
	rest["cover_niches"] = []
	# 나가는 문이 달린 끝 벽. dev.mount 의 벽은 천장을 뚫고 올라가 그리는 차례가 어긋나므로, 천장에서 멈추는 벽을 따로 세운다
	var door: Rect2 = Rect2()
	for m in Devices.mounts(rest, "subway_1"):
		if str(m["what"]) == "exit":
			door = m["hole"]
			var wall: Rect2 = m["area"]
			var front: float = m["z"]
			k.mass(Vector3(wall.position.x, CEIL, STATION), Vector3(wall.end.x, GROUND, front), {"sides": "l", "hollow": true})
			for c in [[wall.position.x, CEIL, door.position.x, GROUND], [door.end.x, CEIL, wall.end.x, GROUND], [door.position.x, CEIL, door.end.x, door.position.y]]:
				k.block(Vector3(float(c[0]), float(c[1]), STATION), Vector3(float(c[2]), float(c[3]), front), Kit.M.CONCRETE, rough(0.8))
			k.close()
	dev.mount(rest, "subway_1", STATION, Kit.M.CONCRETE, rough(0.8), ["exit"])
	placed = dev.place(rest, "subway_1")
	placed.append("niche")

# ── 글씨 ──────────────────────────────────────────────────

func _signs() -> void:
	k.zone = "near"
	_plate("no_entry", Vector3(380.0, 212.0, STATION + 2.6), Vector2(70.0, 15.0), 18.0, NAVY * 0.9, Color(0.46, 0.45, 0.41))
	_plate("unmanned", Vector3(380.0, 242.0, STATION + 2.6), Vector2(56.0, 11.0), 13.0, ENAMEL, Color(0.10, 0.030, 0.022))
	_plate("km140", Vector3(2200.0, 146.0, FACE + 2.4), Vector2(38.0, 9.0), 12.0, ENAMEL * 0.8, Color(0.030, 0.034, 0.036))
	_plate("km320", Vector3(4050.0, 146.0, FACE + 2.4), Vector2(38.0, 9.0), 12.0, ENAMEL * 0.8, Color(0.030, 0.034, 0.036))
	_plate("silo", Vector3(3150.0, 132.0, FACE + 2.4), Vector2(82.0, 14.0), 17.0, NAVY * 0.9, Color(0.46, 0.45, 0.41), true)
	_plate("owner", Vector3(3796.0, 372.0, -21.6), Vector2(50.0, 9.5), 11.0, ENAMEL * 0.6, Color(0.030, 0.034, 0.036))

# 벽에 붙인 법랑 표지판. at 은 앞면의 가운데다. arrow 를 켜면 오른쪽을 가리키는 화살을 끝에 그린다
func _plate(word: String, at: Vector3, half: Vector2, high: float, ground: Color, ink: Color, arrow: bool = false) -> void:
	k.card(at.z)
	k.block(at - Vector3(half.x, half.y, 2.4), at + Vector3(half.x, half.y, 0.0), Kit.M.PAINT, {"tint": ground, "wear": 0.42, "r": 0.6, "b": Vector4(0.5, 0.0, 0.0, 0.3), "takes": true})
	k.letters(word, at - Vector3(13.0 if arrow else 0.0, 0.0, 0.0), high, Kit.F.WALL, ink, 0.88)
	if arrow:
		var c := Vector3(at.x + half.x - 17.0, at.y, at.z)
		k.mark(Kit.K.STRIPE, c - Vector3(2.0, 0.0, 0.0), Vector2(8.0, 1.5), Kit.F.WALL, ink, 0.95)
		for s in [-1.0, 1.0]:
			k.mark(Kit.K.STRIPE, c + Vector3(3.4, 2.9 * float(s), 0.0), Vector2(5.2, 1.5), Kit.F.WALL, ink, 0.95, Vector4.ZERO, -42.0 * float(s))
	k.uncard()

# ── 낡은 자국 ─────────────────────────────────────────────

func _wear() -> void:
	k.zone = "near"
	# 이음매로 물이 새어 벽을 타고 내린 자리. 가운데 x, y, 반 폭, 반 높이, 벽의 깊이
	for e in [[430.0, 330.0, 30.0, 80.0, STATION], [820.0, 150.0, 30.0, 90.0, STATION], [1340.0, 190.0, 24.0, 116.0, STATION], [1716.0, 200.0, 26.0, 110.0, BORE], [2010.0, 240.0, 20.0, 120.0, BORE], [2682.0, 200.0, 20.0, 110.0, BORE], [2990.0, 190.0, 34.0, 100.0, BORE]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + 10.0, float(e[4])), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.060, 0.050, 0.036), 0.75, Vector4(8.0, 0.35, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(FAN.x + 8.0, 366.0, BORE), Vector2(64.0, 50.0), Kit.F.WALL, Color(0.052, 0.036, 0.024), 0.9, Vector4(6.0, 0.4, 0.0, 0.0))      # 환풍기의 녹물
	k.mark(Kit.K.SOOT, Vector3(FAN.x, FAN.y, BORE), Vector2(168.0, 150.0), Kit.F.WALL, Color.BLACK, 0.45)
	for e in [[430.0, -120.0, 60.0, 22.0], [1720.0, -34.0, 52.0, 16.0], [2560.0, -36.0, 90.0, 18.0], [3400.0, -110.0, 86.0, 26.0], [4270.0, -100.0, 64.0, 24.0]]:
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	k.mark(Kit.K.SCUFF, Vector3(2300.0, GROUND, -30.0), Vector2(2300.0, 26.0), Kit.F.TOP, Color(0.10, 0.095, 0.085), 0.35)

# ── 빛 ────────────────────────────────────────────────────

func _lights() -> void:
	for i in LAMPS.size():
		var at: Vector3 = LAMPS[i][0]
		k.zone = "mid" if at.z < -200.0 else "near"
		rl.shade_lamp(at, float(LAMPS[i][1]), float(LAMPS[i][2]), at.y - CEIL - (25.0 if i < 2 else 0.0), {"group": int(LAMPS[i][3]), "rope": true, "inner": 46.0, "outer": 80.0})
	k.zone = "near"
	# 땅 위의 가로등빛이 환기 갱으로 내려와 날개 사이로 빠져나온다. 날개의 그림자가 통로와 선로에 진다
	var aim: Vector3 = (Vector3(FAN.x + 10.0, GROUND, 24.0) - Vector3(FAN.x, FAN.y - 20.0, BORE - 30.0)).normalized()
	var src: Vector3 = Vector3(FAN.x, FAN.y - 20.0, BORE - 30.0) - aim * 330.0
	k.rect_light(src, Vector3(9.0, 0.0, 0.0), Vector3(9.0, 0.0, 0.0).cross(aim).normalized() * 9.0, aim, rl.AMBER, 2600.0, 18.0, 26.0, G.VENT)
	k.rect_light(Vector3(FAN.x, -200.0, -180.0), Vector3(70.0, 0.0, 0.0), Vector3(0.0, 0.0, 60.0), Vector3(0.0, 1.0, -0.35).normalized(), rl.AMBER, 14.0, 60.0, 80.0, G.VENT)
	k.rect_light(Vector3(3120.0, 210.0, -200.0), Vector3(0.0, 0.0, 34.0), Vector3(0.0, 34.0, 0.0), Vector3(-1.0, 0.08, 0.16).normalized(), rl.AMBER, 62.0, 60.0, 88.0, G.SIDE)
	rl.fill(X0, X1, FILL_Y, 0.36, {"group": G.FILL, "z": 1000.0})
