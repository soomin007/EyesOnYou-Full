extends RefCounted

# 하수도의 둘째 방(1막). 여러 관의 물이 모여 아래로 떨어지는 옛 합류 우물이다. 요원은 꼭대기에서 바닥의 물가까지 내려간다.
# 오른쪽 3분의 2가 벽돌로 쌓은 둥근 우물이고, 왼쪽의 평평한 벽에는 관이 들어오던 자리마다 돌 턱이 남아 있다. 윗부분은 나중에 콘크리트로 속을 덧대었다.
# 2026-12-30에 높이를 2400에서 3400으로 늘렸다. 덧댄 콘크리트 바로 밑에 옛 수문 구간이 들어갔다. 콘크리트로 막은 방류구와 녹슨 수문이 왼쪽 벽에 있고, 철탑이 거기까지 올라온다.
# 빛은 꼭대기의 격자 뚜껑으로 떨어지는 가로등빛 한 줄기다. 우물을 끝까지 내려가 물에 닿고, 되비친 빛이 아래쪽 벽에서 어른거린다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWater 의 _sewers_junction)에서 읽는다. 바닥은 y = 3280 이고, 물은 2520 까지 차오른다.
#     python tools/bake/bake.py shoot sewers_1 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view sewers_1 <그림.jpg> --cam "640,160;640,700;640,1000;640,1320;640,1700;640,2200;640,2650;640,3040" --zoom 0.5

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")

const X0: float = -220.0
const X1: float = 1500.0
const GROUND: float = 3280.0      # 물가의 걷는 바닥
const WALK: float = 6.4           # 바닥과 발판의 앞 끝
const BANK: float = -60.0         # 바닥과 발판의 뒤 끝
const POOL: float = 3292.0        # 우물 바닥에 고인 물의 수면
const LOWER: float = 3370.0       # 앞 물길의 수면
const BED: float = 3470.0         # 걷는 바닥의 앞면이 물속까지 내려간 끝
const FOOT: float = POOL + 3.0    # 물 뒤의 벽은 수면에서 끝낸다. 물속까지 지으면 벽의 그림이 수면을 덮는다

const CEIL: float = -205.0        # 뚜껑 판의 아랫면. 카메라가 가장 높이 올라가도 앞의 잘린 면은 화면에 들지 않는다
const CUT: float = 10.0
const HATCH: Vector3 = Vector3(800.0, -130.0, 64.0)      # 격자 뚜껑의 가운데(x, z)와 반지름
const LAMP: float = 6000.0        # 뚜껑에서 가로등까지의 높이. 빛줄기가 끝까지 거의 같은 굵기로 내려가도록 멀리 두었다
const LEAN: float = -0.10         # 1px 내려갈 때 빛이 뒷벽 쪽으로 가는 양. 바닥에 가까워질수록 뒷벽을 스쳐 방류구의 고리를 드러낸다

const LINE: float = 556.0         # 덧댄 콘크리트가 끝나고 벽돌이 드러나는 높이
const LINED_Z: float = -70.0      # 덧댄 벽의 앞면
const FACE: float = -84.0         # 벽돌 벽의 앞면
const WELL: Vector3 = Vector3(800.0, -70.0, 400.0)       # 우물의 가운데(x, z)와 반지름
const LINED: float = 372.0        # 덧댄 구간의 반지름

const OUTFALL: Vector3 = Vector3(800.0, 2762.0, 146.0)   # 동심원 벽돌의 가운데와 바깥 반지름
const COLLAR: float = -430.0      # 바깥 고리의 앞면. 양옆은 굽은 벽과 만나고 위아래는 40px 쯤 나와 테가 된다

const POST: Vector2 = Vector2(470.0, 645.0)      # 철탑의 두 기둥
const SPUR: float = 812.0         # 첫째 넓은 발판의 오른쪽을 받치는 짧은 기둥
const PLUG: Vector3 = Vector3(104.0, 902.0, 60.0)        # 콘크리트로 막은 옛 방류구의 가운데와 반지름
const OLDGATE: Vector2 = Vector2(96.0, 1420.0)           # 녹슨 수문의 가운데와 바닥
const PIPE: Vector3 = Vector3(960.0, -92.0, 20.0)        # 물받이 관의 자리(x, z)와 반지름
const HOUSE: Vector4 = Vector4(572.0, 708.0, 3064.0, -126.0)      # 계단실의 왼쪽과 오른쪽, 지붕, 뒷면
const HOUSE_Z: float = -16.0

const MOSS: Color = Color(0.040, 0.050, 0.024)
const DIRT: Color = Color(0.060, 0.050, 0.036)
const LIME: Color = Color(0.300, 0.280, 0.236)

enum G { STREET = 1, SKY = 2, FILL = 4, NICHE = 8, GLOW = 16, SIDE = 32 }

var k: RefCounted = null
var p: RefCounted = null
var wt: RefCounted = null
var dev: RefCounted = null
var map: Dictionary = MapData.room("route_sewers", 1)
var placed: Array[String] = []
var floor_: int = -1
var fronts: Array[float] = []      # 둥근 벽 조각들의 앞면 z. 벽을 도는 얼룩을 여기에 하나씩 묻힌다

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.GLOW | G.SKY,
		"fog": 0.00042, "fog_g": 0.42, "amb": Vector4(0.0030, 0.0046, 0.0074, 0.022),
		"fog_tint": Vector4(0.86, 0.94, 1.0, 0.0),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 1.2, "spp": 96, "lens": 1.0, "focus": -200.0},
		"near": {"scale": 1.45, "spp": 96},
		"wave": {"scale": 1.3, "spp": 128},
		"fall": {"scale": 1.4, "spp": 96},
		"surf": {"scale": 0.7, "spp": 80, "near": 620.0},
	}

func beams() -> Array:
	var a := Vector3(HATCH.x, CEIL - 1500.0, HATCH.y - LEAN * 1500.0)      # 그림에 담을 자리만 정한다. 빛의 모양은 등과 뚜껑의 구멍이 만든다
	return [{"name": "street", "from": a, "to": a + Vector3(0.0, 1.0, LEAN) * (1500.0 + POOL - CEIL), "wide": 2.35, "fog_lights": G.STREET, "fog": 0.0010, "order": [[-190.0, 1.0]]}]

func rig() -> Dictionary:
	# 빛이 물에 닿는 자리마다 되비친 빛이 벽에서 어른거린다. [x, 수면, z, 번지는 거리, 빨강, 초록, 파랑]
	var glim: Array = [[HATCH.x, POOL, -430.0, 560.0, 0.34, 0.217, 0.112]]
	var back: Array = []
	for i in 25:      # 둥근 벽을 따라가는 물의 뒤 끝
		var dx: float = lerpf(-WELL.z, WELL.z, float(i) / 24.0)
		back.append(minf(FACE, WELL.y - sqrt(maxf(WELL.z * WELL.z - dx * dx, 0.0))))
	var stand: Array = [      # 물이 차오를 때 그 위로 솟아 뒤의 물을 가리는 것
		[HOUSE.x, HOUSE.y, HOUSE.z - 9.0, GROUND, HOUSE.w, HOUSE_Z],
		[PIPE.x - PIPE.z, PIPE.x + PIPE.z, CEIL, GROUND, PIPE.y - PIPE.z, PIPE.y + PIPE.z],
	]
	for d in wt.decks(map):
		var e: Vector3 = d
		if e.y > HOUSE.y and e.x < HOUSE.x and e.z > HOUSE.z:      # 계단집의 앞을 지나는 발판. 집에 막힌 오른쪽은 깊이가 얕다
			stand.append([e.x, HOUSE.x, e.z, e.z + 9.0, BANK, WALK])
			stand.append([HOUSE.x, e.y, e.z, e.z + 9.0, HOUSE_Z, WALK])
		elif e.z > float(map["water_level"]["high_y"]) - 170.0:
			stand.append([e.x, e.y, e.z, e.z + 9.0, BANK, WALK])
	var flood: Dictionary = {"from": LOWER, "stand": stand, "parts": [[X0, WELL.x - WELL.z, 0.0, FACE], [WELL.x - WELL.z, WELL.x + WELL.z, 0.0, back], [WELL.x + WELL.z, X1, 0.0, FACE]]}
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 12.0, WALK], "moves": [], "glim": glim, "flood": flood}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	wt = Water.new(kit)
	dev = Devices.new(kit)
	_quay()
	_water()
	_cap()
	_well()
	_walls()
	_sealed()
	_outfall()
	_house()
	_ledges()
	_hung()
	_tower()
	_downpipe()
	_signs()
	_wear()
	_lights()

func brick(tone: float = 1.0) -> Dictionary:
	return wt.skin(Color(0.182, 0.140, 0.118) * tone, Vector4(0.0, 0.0, 0.9, 0.0), 37)

func rough(tone: float = 1.0) -> Dictionary:
	return wt.skin(Parts.CONC_DARK * tone, Vector4(188.0, 132.0, 0.9, 0.75), 41)

func stone(tone: float = 1.0) -> Dictionary:
	return wt.skin(Color(0.150, 0.141, 0.125) * tone, Vector4(62.0, 3000.0, 0.6, 0.6), 29)

# ── 물가의 바닥 ────────────────────────────────────────────

func _quay() -> void:
	k.zone = "near"
	floor_ = k.mass(Vector3(X0, GROUND, BANK), Vector3(X1, BED, WALK), {"sides": "t", "look": "floor"})
	k.block(Vector3(X0, GROUND, BANK), Vector3(X1, GROUND + 13.0, WALK - 1.0), Kit.M.FLOOR, {"tint": Color(0.135, 0.130, 0.116), "b": Vector4(76.0, 0.16, 0.0, 0.0), "seed": 14, "takes": true})
	k.block(Vector3(X0, GROUND + 13.0, BANK), Vector3(X1, BED, WALK - 3.0), Kit.M.BRICK, brick(0.56))
	wt.lip(X0, X1, GROUND, 3.6, WALK, 0.15)
	k.close()
	wt.pipe_mouth(286.0, 3326.0, WALK - 3.0, 17.0, {"out": 7.0})
	wt.pipe_mouth(1112.0, 3324.0, WALK - 3.0, 14.0, {"out": 7.0})

func _water() -> void:
	var look: Dictionary = {"tint": Color(0.010, 0.014, 0.013), "takes": true, "b": Vector4(0.7, 0.25, 0.0, 0.40)}
	k.zone = "wave"
	k.solid(Vector3(X0, POOL, WELL.y - WELL.z - 6.0), Vector3(X1, POOL + 4.0, BANK), Kit.M.WATER, look, {"sides": "t"})
	k.zone = "surf"
	k.solid(Vector3(X0, LOWER, WALK - 3.0), Vector3(X1, LOWER + 4.0, 420.0), Kit.M.WATER, look, {"sides": "t"})

# ── 꼭대기의 뚜껑 ──────────────────────────────────────────

func _cap() -> void:
	k.zone = "mid"
	var r: float = HATCH.z
	var w: float = r + 26.0
	var z0: float = WELL.y - WELL.z - 40.0
	k.mass(Vector3(X0, CEIL - 60.0, z0), Vector3(X1, CEIL, CUT), {"sides": "b", "hollow": true})
	for e in Water._around(X0, X1, z0, CUT, [Rect2(HATCH.x - w, HATCH.y - w, w * 2.0, w * 2.0)]):
		var v: Vector4 = e
		k.block(Vector3(v.x, CEIL - 60.0, v.z), Vector3(v.y, CEIL, v.w), Kit.M.CONCRETE, rough(0.8))
	k.put(Kit.S.HOLED, Vector3(HATCH.x, CEIL - 30.0, HATCH.y), Vector3(w, w, 30.0), Kit.M.CONCRETE, rough(0.8).merged({"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(0.0, 0.0, r + 5.0, 0.0)}, true))
	k.put(Kit.S.TUBE, Vector3(HATCH.x, CEIL - 1.0, HATCH.y), Vector3(r + 5.0, 3.6, r + 5.0), Kit.M.IRON, {"tint": Color(0.060, 0.058, 0.054), "a": Vector4(6.0, 0.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.0, 0.8)})
	for i in 6:      # 뚜껑의 살. 가운데로 갈수록 길다
		var dx: float = r * (2.0 * (float(i) + 0.5) / 6.0 - 1.0)
		var h: float = sqrt(r * r - dx * dx)
		k.block(Vector3(HATCH.x + dx - 2.4, CEIL - 3.0, HATCH.y - h), Vector3(HATCH.x + dx + 2.4, CEIL + 1.6, HATCH.y + h), Kit.M.IRON, {"tint": Color(0.050, 0.047, 0.043), "b": Vector4(0.0, 0.0, 0.0, 0.8)})
	k.close()
	# 뚜껑 위로 길까지 올라간 목. 뒤쪽 안벽이 가로등빛을 받아 밝다
	k.card(HATCH.y - r)
	k.put(Kit.S.TUBE, Vector3(HATCH.x, CEIL - 90.0, HATCH.y), Vector3(r + 12.0, 86.0, r + 12.0), Kit.M.BRICK, brick(1.2).merged({"a": Vector4(9.0, 0.0, 0.0, 0.0)}, true))
	k.uncard()
	k.unseen()
	for e in Water._around(X0, X1, z0 - 60.0, CUT, [Rect2(HATCH.x - r - 6.0, HATCH.y - r - 6.0, r * 2.0 + 12.0, r * 2.0 + 12.0)]):
		var v: Vector4 = e
		k.block(Vector3(v.x, CEIL - 74.0, v.z), Vector3(v.y, CEIL - 62.0, v.w), Kit.M.PLAIN, {"tint": Color(0.02, 0.02, 0.02)})
	k.unfold()

# ── 둥근 우물 ──────────────────────────────────────────────

func _well() -> void:
	k.zone = "mid"
	wt.well(WELL.x, WELL.y, LINED, LINE, LINED_Z, [[CEIL - 1.5, Kit.M.CONCRETE, rough()]], 11, 30.0)
	fronts = wt.well(WELL.x, WELL.y, WELL.z, FOOT, FACE, [
		[LINE - 30.0, Kit.M.BRICK, brick()], [1206.0, Kit.M.CONCRETE, stone()], [1220.0, Kit.M.BRICK, brick()], [2010.0, Kit.M.CONCRETE, stone()], [2024.0, Kit.M.BRICK, brick()], [2334.0, Kit.M.CONCRETE, stone()], [2348.0, Kit.M.BRICK, brick()]], 12, 30.0,
		Vector3(OUTFALL.x, OUTFALL.y, OUTFALL.z - 16.0))

# ── 왼쪽과 오른쪽의 벽 ─────────────────────────────────────

func _walls() -> void:
	k.zone = "near"
	var a: float = WELL.x - LINED
	var b: float = WELL.x - WELL.z
	wt.pipe_mouth(176.0, 340.0, LINED_Z, 40.0, {"out": 12.0, "grille": true})
	wt.wall_with(X0, a, CEIL - 1.5, LINE, LINED_Z, Kit.M.CONCRETE, rough(), [], 40.0)
	var gaps: Array = []
	gaps.append(_culvert(Rect2(204.0, 1646.0, 124.0, 104.0)))
	gaps.append(wt.tunnel(196.0, POOL + 3.0, FACE, -460.0, 62.0, 52.0, {"skin": brick(), "rings": 3, "foot": POOL + 4.0}))
	wt.pipe_mouth(352.0, 2046.0, FACE, 15.0, {"out": 9.0})
	wt.pipe_mouth(66.0, 2158.0, FACE, 27.0, {"out": 12.0, "flap": 14.0, "mat": Kit.M.IRON})
	k.zone = "fall"
	wt.fall(352.0, 2058.0, 2108.0, FACE + 11.0, 2.2)      # 새는 물이 아래의 돌 턱에 떨어진다
	k.zone = "near"
	wt.wall_with(X0, b, LINE, FOOT, FACE, Kit.M.BRICK, brick(), gaps, 40.0)
	wt.wall_with(WELL.x + LINED, X1, CEIL - 1.5, LINE, LINED_Z, Kit.M.CONCRETE, rough(), [], 40.0)
	wt.wall_with(WELL.x + WELL.z, X1, LINE, FOOT, FACE, Kit.M.BRICK, brick(), [], 40.0)
	k.zone = "wave"
	var look: Dictionary = {"tint": Color(0.010, 0.014, 0.013), "takes": true, "b": Vector4(0.7, 0.3, 1.0, 0.40)}
	k.solid(Vector3(135.0, POOL - 0.4, -460.0), Vector3(257.0, POOL + 4.0, FACE + 2.0), Kit.M.WATER, look, {"sides": "t"})
	k.zone = "near"
	k.block(Vector3(120.0, 3130.0, -474.0), Vector3(272.0, POOL + 6.0, -462.0), Kit.M.PLAIN, Water.HOLE)

# 네모난 암거. 네 안쪽 면을 따로 구우므로 오르내리며 보아도 속이 깊다. r 은 구멍의 네모이고, 벽에서 대신한 네모를 돌려준다.
func _culvert(r: Rect2) -> Rect2:
	const RIM: float = 13.0
	const DEEP: float = 260.0
	var out: Rect2 = r.grow(RIM)
	var lo := Vector2(out.position.x, out.position.y)
	var hi := Vector2(out.end.x, out.end.y)
	var z0: float = FACE - DEEP
	var z1: float = FACE + 9.0
	var look: Dictionary = wt.skin(Parts.CONC_DARK * 1.1, Vector4(0.0, 0.0, 0.9, 0.7), 43)
	# 네 쪽을 저마다 한 덩어리로 짓는다. 한 덩어리로 지으면 옆면의 그림에 윗돌의 앞면이 끼어들어, 구멍 속에 판자가 걸린 것처럼 보인다
	k.solid(Vector3(lo.x, lo.y, z0), Vector3(r.position.x, hi.y, z1), Kit.M.CONCRETE, look, {"sides": "r"})
	k.solid(Vector3(r.end.x, lo.y, z0), Vector3(hi.x, hi.y, z1), Kit.M.CONCRETE, look, {"sides": ""})
	k.solid(Vector3(r.position.x, lo.y, z0), Vector3(r.end.x, r.position.y, z1), Kit.M.CONCRETE, look, {"sides": "b"})
	k.solid(Vector3(r.position.x, r.end.y, z0), Vector3(r.end.x, hi.y, z1), Kit.M.CONCRETE, look, {"sides": "t"})
	k.block(Vector3(lo.x, lo.y, z0 - 8.0), Vector3(hi.x, hi.y, z0), Kit.M.PLAIN, Water.HOLE)
	return out

# ── 막은 방류구와 녹슨 수문 ─────────────────────────────────

func _sealed() -> void:
	k.zone = "near"
	k.card(FACE + 14.0)
	k.put(Kit.S.TUBE, Vector3(PLUG.x, PLUG.y, FACE + 5.0), Vector3(PLUG.z, 8.0, PLUG.z), Kit.M.BRICK, brick(1.25).merged({"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(12.0, 0.0, 0.0, 0.0)}, true))
	wt.disc(Vector3(PLUG.x, PLUG.y, FACE + 3.0), PLUG.z - 11.0, 5.0, Kit.M.CONCRETE, wt.skin(Parts.CONC_DARK * 1.35, Vector4(24.0, 300.0, 0.9, 0.7), 47))      # 거푸집 널의 자국이 남은 마개
	k.uncard()
	wt.pipe_mouth(PLUG.x + 6.0, PLUG.y + 30.0, FACE + 8.0, 7.0, {"out": 8.0, "mat": Kit.M.IRON, "stain": false})      # 뒤에 고인 물을 빼는 가는 관
	wt.sluice(OLDGATE.x, OLDGATE.y, FACE + 30.0, 74.0, 66.0, {"open": 0.0, "power_box": false, "leaf": Color(0.098, 0.062, 0.042)})
	k.block(Vector3(1224.0, 1070.0, FACE), Vector3(1262.0, 1116.0, FACE + 15.0), Kit.M.PAINT, {"tint": Water.DEEP * 1.6, "wear": 0.6, "r": 1.2, "b": Vector4(0.8, 0.0, 0.0, 0.6)})      # 위 포탑의 케이블이 나오는 함

# ── 물이 들어오는 벽 ───────────────────────────────────────

func _outfall() -> void:
	k.zone = "mid"
	wt.confluence(OUTFALL.x, OUTFALL.y, COLLAR, OUTFALL.z, {"rings": 6, "thick": 16.0, "step": 16.0, "skin": brick(), "fall": POOL, "flow": true, "collar": 62.0})

# ── 계단실과 나가는 문 ─────────────────────────────────────

func _house() -> void:
	k.zone = "near"
	dev.base = floor_
	dev.group = G.NICHE
	var door: Rect2 = Rect2()
	for m in Devices.mounts(map, "sewers_1"):
		if str(m["what"]) == "exit":
			door = m["hole"]
	k.mass(Vector3(HOUSE.x, HOUSE.z, HOUSE.w), Vector3(HOUSE.y, GROUND, HOUSE_Z), {"sides": "t", "hollow": true})
	for c in [[HOUSE.x, HOUSE.z, door.position.x, GROUND + 3.0], [door.end.x, HOUSE.z, HOUSE.y, GROUND + 3.0], [door.position.x, HOUSE.z, door.end.x, door.position.y]]:
		k.block(Vector3(float(c[0]), float(c[1]), HOUSE.w), Vector3(float(c[2]), float(c[3]), HOUSE_Z), Kit.M.CONCRETE, rough(0.92))
	k.close()
	k.solid(Vector3(HOUSE.x - 5.0, HOUSE.z - 9.0, HOUSE.w - 5.0), Vector3(HOUSE.y + 5.0, HOUSE.z, HOUSE_Z + 5.0), Kit.M.CONCRETE, Water.SOOTY, {"sides": "tb"})
	placed = dev.place(map, "sewers_1")

# ── 돌 턱과 발판 ───────────────────────────────────────────

func _ledges() -> void:
	k.zone = "near"
	var d: Array[Vector3] = wt.decks(map)
	for i in [5, 6, 12, 13, 14, 15]:
		wt.ledge(d[i].x, d[i].y, d[i].z, FACE, WALK, {"spikes": map["spikes"]})
	wt.rungs(252.0, d[5].z + 14.0, d[6].z - 6.0, FACE)      # 새로 들어간 위의 두 턱
	wt.rungs(236.0, d[6].z + 14.0, d[6].z + 86.0, FACE)
	# 턱에서 턱으로 오르내리던 디딤쇠. 마지막 턱 아래로는 삭아 떨어지고 몇 개만 남았다
	wt.rungs(222.0, d[12].z + 14.0, d[13].z - 6.0, FACE)
	wt.rungs(272.0, d[13].z + 14.0, d[14].z - 6.0, FACE)
	wt.rungs(252.0, d[14].z + 14.0, d[15].z - 6.0, FACE)
	wt.rungs(286.0, d[15].z + 28.0, d[15].z + 72.0, FACE)

# 뚜껑 판에 쇠막대로 매단 세 발판. 앞의 막대는 발판마다 끊어 짓는다. 한 줄로 이으면 발판의 윗면을 뚫고 보인다
func _hung() -> void:
	k.zone = "near"
	var d: Array[Vector3] = wt.decks(map)
	wt.shelf(d[0].x, d[0].y, d[0].z, BANK, WALK, {"feet": [], "solid": true})
	wt.shelf(d[1].x, d[1].y, d[1].z, BANK, WALK, {"feet": [], "solid": true})
	wt.spiked(d[2].x, d[2].y, d[2].z, BANK, WALK, map["spikes"])
	for x in [490.0, 592.0]:
		wt.dull(Vector3(float(x), CEIL, BANK - 5.0), Vector3(float(x), d[2].z + 9.0, BANK - 5.0), 1.5)
		var y: float = CEIL
		for i in 3:
			wt.dull(Vector3(float(x), y, -3.0), Vector3(float(x), d[i].z + 3.0, -3.0), 1.4)
			y = d[i].z + 8.0
	p.ladder(638.0, CEIL, d[0].z + 2.0, BANK - 4.0, 9.0, Water.DEEP * 1.2)      # 요원이 내려온 사다리. 위 끝은 뚜껑 판 속으로 들어간다
	for z in [BANK - 5.0, -3.0]:      # 왼쪽으로 길게 나온 끝을 당기는 막대
		wt.dull(Vector3(490.0, d[2].z - 92.0, float(z)), Vector3(d[2].x + 7.0, d[2].z + 3.0, float(z)), 1.2)

# 우물 가운데에 선 철탑. 기둥은 모두 발판의 뒤에 있고, 발판은 앞으로 내민 까치발에 얹혔다
func _tower() -> void:
	k.zone = "near"
	var d: Array[Vector3] = wt.decks(map)
	wt.shelf(d[20].x, d[20].y, d[20].z, BANK, WALK, {"feet": [], "solid": true})
	wt.shelf(d[21].x, d[21].y, d[21].z, BANK, WALK, {"feet": [], "solid": true})
	wt.spiked(d[22].x, d[22].y, d[22].z, BANK, WALK, map["spikes"])
	wt.shelf(d[23].x, d[23].y, d[23].z, BANK, WALK, {"feet": [], "solid": true})
	wt.spiked(d[24].x, d[24].y, d[24].z, BANK, WALK, map["spikes"])
	wt.shelf(d[25].x, d[25].y, d[25].z, BANK, WALK, {"feet": [], "solid": true})
	wt.spiked(d[26].x, HOUSE.x - 2.0, d[26].z, BANK, WALK, map["spikes"])
	wt.shelf(HOUSE.x - 2.0, d[26].y, d[26].z, HOUSE_Z + 1.0, WALK, {"feet": [], "solid": true})
	const ROWS: Array = [-66.0, -106.0]
	# 옛 수문 구간의 발판들. 두 기둥이 여기까지 올라오고, 첫째 넓은 발판의 오른쪽은 둘째 넓은 발판을 딛고 선 짧은 기둥이 받친다
	for i in [3, 4, 9, 10, 11]:
		wt.shelf(d[i].x, d[i].y, d[i].z, BANK, WALK, {"feet": [], "solid": true})
	for z in ROWS:
		_leg(POST.x, d[4].z + 6.0, POOL + 30.0, float(z))
		_leg(POST.y, d[3].z + 6.0, HOUSE.z - 8.0, float(z))
		_leg(SPUR, d[4].z + 6.0, d[9].z - 2.0, float(z))
	_brace(POST.y, d[3].x + 10.0, d[3].z)
	_brace(POST.y, d[3].y - 10.0, d[3].z)
	_tie(POST.x, SPUR, d[4].z + 9.0)
	_brace(SPUR, d[4].y - 12.0, d[4].z)
	_tie(POST.x, PIPE.x, d[9].z + 9.0)      # 둘째 넓은 발판의 오른쪽은 물받이 관에 건다
	_brace(POST.y, SPUR - 20.0, d[9].z)
	for i in [4, 9]:
		_brace(POST.x, d[i].x + 12.0, d[i].z)
	for i in [10, 11]:
		_brace(POST.y, d[i].x + 10.0, d[i].z)
		_brace(POST.y, d[i].y - 10.0, d[i].z)
	_cross(POST.x, POST.y, d[4].z + 16.0, d[9].z)
	_cross(POST.x, POST.y, d[9].z + 16.0, d[11].z + 20.0)
	_cross(POST.x, POST.y, d[11].z + 20.0, d[20].z + 40.0)
	_cross(POST.x, POST.y, d[20].z + 40.0, d[22].z)
	for i in [20, 21]:
		_brace(POST.y, d[i].x + 12.0, d[i].z)
		_brace(POST.y, d[i].y - 12.0, d[i].z)
	for i in [23, 25]:      # 기둥 하나를 가운데에 둔 발판
		_brace(POST.x, d[i].x + 12.0, d[i].z)
		_brace(POST.x, d[i].y - 12.0, d[i].z)
	for i in [22, 24]:
		_tie(POST.x, POST.y, d[i].z + 9.0)
		_brace(POST.y, d[i].y - 10.0, d[i].z)
	_cross(POST.x, POST.y, d[22].z + 16.0, d[24].z)
	_cross(POST.x, POST.y, d[24].z + 16.0, HOUSE.z)

func _leg(x: float, y0: float, y1: float, z: float) -> void:
	k.bar(Kit.S.BOX, Vector3(x, y0, z), Vector3(x, y1, z), 3.0, 3.0, Kit.M.PAINT, {"tint": Water.DEEP * 1.15, "wear": 0.5, "b": Vector4(0.7, 0.0, 0.0, 0.0)})

# 기둥에서 발판의 끝을 받치는 버팀대와 발판 밑의 띠장. 앞뒤 두 줄에 하나씩 있다
func _brace(post: float, end: float, y: float) -> void:
	for z in [-58.0, -8.0]:
		wt.bar(Vector3(post, y + 8.6, float(z)), Vector3(end, y + 8.6, float(z)), 2.0, 1.8, Water.DEEP)
	wt.bar(Vector3(post, y + 88.0, -62.0), Vector3(end, y + 10.0, -62.0), 1.6, 1.6, Water.DEEP)
	wt.bar(Vector3(post, y + 58.0, -62.0), Vector3(post, y + 10.0, -8.0), 1.6, 1.8, Water.DEEP)

func _tie(a: float, b: float, y: float) -> void:
	for z in [-58.0, -8.0]:
		wt.bar(Vector3(a - 8.0, y, float(z)), Vector3(b + 8.0, y, float(z)), 2.0, 1.8, Water.DEEP)
	for x in [a, b]:
		wt.bar(Vector3(float(x), y + 50.0, -62.0), Vector3(float(x), y + 2.0, -8.0), 1.6, 1.8, Water.DEEP)

func _cross(a: float, b: float, y0: float, y1: float) -> void:
	wt.rod(Vector3(a, y0, -108.0), Vector3(b, y1, -108.0), 1.1, Water.DEEP)
	wt.rod(Vector3(b, y0, -104.0), Vector3(a, y1, -104.0), 1.1, Water.DEEP)

# ── 물받이 관과 그 둘레의 발판 ─────────────────────────────

func _downpipe() -> void:
	k.zone = "near"
	var d: Array[Vector3] = wt.decks(map)
	wt.main_pipe([Vector3(PIPE.x, CEIL - 10.0, PIPE.y), Vector3(PIPE.x, POOL + 20.0, PIPE.y)], PIPE.z, GROUND, {"saddle": false, "joint": 212.0, "tint": Color(0.088, 0.074, 0.062)})
	wt.shelf(d[8].x, d[8].y, d[8].z, BANK, WALK, {"feet": [], "solid": true})      # 포탑을 매다는 턱. 짧은 기둥과 물받이 관이 양쪽에서 받친다
	for z in [-58.0, -8.0]:
		wt.bar(Vector3(d[8].x + 8.0, d[8].z + 9.0, float(z)), Vector3(PIPE.x, d[8].z + 9.0, float(z)), 2.0, 1.8, Water.DEEP)
	for i in [7, 16, 17, 18, 19]:
		wt.shelf(d[i].x, d[i].y, d[i].z, BANK, WALK, {"feet": [], "solid": true})
		for s in [-1.0, 1.0]:      # 관을 문 띠와 앞으로 뻗은 두 팔
			wt.bar(Vector3(PIPE.x + 15.0 * float(s), d[i].z + 54.0, PIPE.y + 14.0), Vector3(PIPE.x + 24.0 * float(s), d[i].z + 8.0, -8.0), 1.5, 1.8, Water.DEEP)
		k.card(PIPE.y + 12.0)
		wt.rod(Vector3(PIPE.x, d[i].z + 49.0, PIPE.y), Vector3(PIPE.x, d[i].z + 58.0, PIPE.y), PIPE.z + 2.2, Water.DEEP)
		wt.rod(Vector3(PIPE.x, d[i].z + 5.0, PIPE.y), Vector3(PIPE.x, d[i].z + 12.0, PIPE.y), PIPE.z + 2.2, Water.DEEP)
		k.uncard()

# ── 글씨 ──────────────────────────────────────────────────

func _signs() -> void:
	k.zone = "near"
	k.letters("junction", Vector3(196.0, 2440.0, FACE), 38.0, Kit.F.WALL, Color(0.40, 0.40, 0.36), 0.7)
	k.letters("level", Vector3(196.0, 2486.0, FACE), 23.0, Kit.F.WALL, Color(0.40, 0.40, 0.36), 0.7)
	var high: float = float((map["water_level"] as Dictionary)["high_y"])
	k.mark(Kit.K.STRIPE, Vector3(228.0, high, FACE), Vector2(84.0, 1.6), Kit.F.WALL, Color(0.40, 0.40, 0.36), 0.6)      # 물이 가장 높이 차는 줄. 물높이를 읽는 자가 여기서 바닥까지 내려간다
	_staff(326.0, high, GROUND - 6.0)

# 물높이를 읽는 자. 흰 칠판을 이어 붙이고 검은 눈금을 엇갈려 칠했다. 물에 잠기는 아래쪽일수록 때가 짙다
func _staff(x: float, y0: float, y1: float) -> void:
	const TALL: float = 126.0
	const HALF: float = 7.0
	k.card(FACE + 2.0)
	var y: float = y0
	while y < y1 - 1.0:
		var end: float = minf(y + TALL, y1)
		var age: float = (y - y0) / (y1 - y0)
		k.block(Vector3(x - HALF, y + 0.8, FACE), Vector3(x + HALF, end - 0.8, FACE + 2.0), Kit.M.PAINT, {"tint": Color(0.300, 0.295, 0.262) * lerpf(1.0, 0.42, age), "wear": 0.8, "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
		var i: int = 0
		while y + 6.0 + 6.0 * float(i) < end - 4.0:
			if i % 2 == 0:
				var side: float = -1.0 if (i / 10) % 2 == 0 else 1.0
				var a: float = minf(0.0, side * (HALF - 1.0))
				k.block(Vector3(x + a, y + 6.0 + 6.0 * float(i), FACE + 1.0), Vector3(x + a + HALF - 1.0, y + 9.0 + 6.0 * float(i), FACE + 2.4), Kit.M.PLAIN, {"tint": Color(0.020, 0.021, 0.022), "takes": false})
			i += 1
		y += TALL
	k.uncard()

# ── 낡은 자국 ─────────────────────────────────────────────

func _wear() -> void:
	k.zone = "near"
	_soaked(X0, WELL.x - WELL.z, [FACE])
	_soaked(WELL.x + WELL.z, X1, [FACE])
	k.zone = "mid"
	_soaked(WELL.x - WELL.z - 40.0, WELL.x + WELL.z + 40.0, fronts)
	k.zone = "near"
	for e in [[PLUG.x + 8.0, 1010.0, 26.0, 96.0, 0.9], [OLDGATE.x, 1500.0, 60.0, 90.0, 0.8], [330.0, 760.0, 30.0, 120.0, 0.6], [-70.0, 1240.0, 40.0, 200.0, 0.6], [266.0, 1820.0, 46.0, 60.0, 0.8], [352.0, 2120.0, 18.0, 66.0, 0.9], [66.0, 2250.0, 30.0, 70.0, 0.9], [-60.0, 2040.0, 34.0, 190.0, 0.6]]:      # 관마다 그 아래로 흘러내린 자국
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), FACE), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, DIRT, float(e[4]), Vector4(8.0, 0.35, 0.0, 0.0))
	for e in [[176.0, 420.0, 34.0, 84.0, 0.8], [-20.0, 60.0, 44.0, 200.0, 0.5], [394.0, 120.0, 26.0, 160.0, 0.45]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), LINED_Z), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, DIRT, float(e[4]), Vector4(8.0, 0.35, 0.0, 0.0))
	for e in [[120.0, 610.0, 150.0, 44.0, 0.5], [330.0, 2330.0, 60.0, 70.0, 0.4], [300.0, 1330.0, 70.0, 60.0, 0.4]]:      # 덧댄 콘크리트 밑으로 배어 나온 석회
		k.mark(Kit.K.SALT, Vector3(float(e[0]), float(e[1]), FACE), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, LIME, float(e[4]))
	k.mark(Kit.K.MOSS, Vector3((X0 + X1) * 0.5, 3354.0, WALK - 3.0), Vector2((X1 - X0) * 0.62, 30.0), Kit.F.WALL, MOSS, 0.9, Vector4(1.0, 0.6, 0.0, 0.0))

# 물이 차올랐던 높이까지 남은 물때와 이끼. 위험한 물이 차는 높이(배치 자료의 high_y)와 같아서, 여기까지 잠긴다는 것을 벽이 먼저 말해 준다.
func _soaked(x0: float, x1: float, at: Array) -> void:
	var high: float = float((map["water_level"] as Dictionary)["high_y"])
	var h: float = (POOL - high) * 0.64
	var x: float = (x0 + x1) * 0.5
	var w: float = (x1 - x0) * 0.60
	for z in at:
		k.mark(Kit.K.TIDE, Vector3(x, high + h * 0.62, float(z)), Vector2(w, h), Kit.F.WALL, Color(0.200, 0.180, 0.140), 0.6)
		k.mark(Kit.K.MOSS, Vector3(x, POOL - 60.0, float(z)), Vector2(w, 90.0), Kit.F.WALL, MOSS, 0.85, Vector4(1.0, 0.5, 0.0, 0.0))

# ── 빛 ────────────────────────────────────────────────────

func _lights() -> void:
	var way := Vector3(0.0, 1.0, LEAN).normalized()
	k.rect_light(Vector3(HATCH.x, CEIL - LAMP, HATCH.y - LEAN * LAMP), Vector3(46.0, 0.0, 0.0), Vector3(0.0, 0.0, 46.0), way, wt.AMBER, 152000.0, 0.9, 1.25, G.STREET)
	k.rect_light(Vector3(HATCH.x, CEIL + 3.0, HATCH.y), Vector3(56.0, 0.0, 0.0), Vector3(0.0, 0.0, 56.0), Vector3(0.0, 1.0, 0.0), wt.AMBER, 30.0, 66.0, 89.0, G.SKY)      # 뚜껑 밑에 번진 빛
	k.rect_light(Vector3(HATCH.x, POOL - 4.0, -392.0), Vector3(110.0, 0.0, 0.0), Vector3(0.0, 0.0, 64.0), Vector3(0.0, -1.0, 0.10), wt.AMBER, 2.8, 62.0, 88.0, G.GLOW)      # 물에 되비친 빛
	k.rect_light(Vector3(246.0, 3204.0, -436.0), Vector3(0.0, 12.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(-0.8, 0.12, 0.58), wt.AMBER, 26.0, 60.0, 86.0, G.SIDE)      # 굴의 모퉁이 너머에서 든 빛
	for e in [[-60.0, 0.24], [760.0, 0.25], [1660.0, 0.27], [2560.0, 0.31], [3260.0, 0.24]]:
		wt.fill(X0, X1, float(e[0]), float(e[1]), {"group": G.FILL, "z": 1000.0})
