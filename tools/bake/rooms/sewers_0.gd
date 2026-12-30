extends RefCounted

# 하수도의 첫 방(1막). 도시의 빗물을 모으던 옛 배수 간선이다. 왼쪽은 나중에 콘크리트로 속을 덧댄 구간이고, 덧댄 것이 끝나는 자리부터 옛 벽돌이 드러난다.
# 이 방의 빛은 길가의 빗물받이로 드는 가로등빛이다. 비스듬히 떨어져 뒷벽의 밑동과 물을 비추고, 물에 되비쳐 다시 한 번 보인다.
# 가운데의 둥근 굴에서는 옆 간선의 물이 턱을 넘어 흘러든다. 굴의 끝은 모퉁이를 돌아 든 빛으로 밝다.
#
# 둥근 굴을 지나면 천장이 내려앉아 나무로 받쳐 둔 수리 구간이 나오고, 그 다음에 물을 막던 수문과 널로 막은 옛 굴이 있다. 굴은 콘크리트 벽에서 끝난다.
# 2026-12-30에 너비를 2200에서 3900으로 늘렸다. 배율은 3200px 보다 긴 방의 규칙(docs/design/baked_rooms.md)대로 낮췄다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsWater 의 _sewers_inflow)에서 읽는다. 걷는 턱은 y = 600 이고, 앞의 낮은 물길은 물이 다 빠졌을 때의 수면(700)이다.
#     python tools/bake/bake.py shoot sewers_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view sewers_0 <그림.jpg> --cam "640,440;1260,440;1900,440;2420,440;2900,440;3260,440" --zoom 0.625

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")
const Drill: GDScript = preload("res://tools/bake/parts/Drill.gd")

const X0: float = -360.0
const X1: float = 4320.0
const GROUND: float = 600.0       # 걷는 턱의 윗면
const WALK: float = 6.4           # 턱의 앞 끝
const BANK: float = -60.0         # 턱의 뒤 끝. 그 뒤로 물길이 있다
const CEIL: float = 20.0          # 굽은 천장의 꼭대기
const CUT: float = 10.0           # 천장을 자른 단면

const UPPER: float = 612.0        # 뒤 물길의 수면
const LOWER: float = 700.0        # 앞 물길의 수면. 배치 자료의 low_y 와 같다
const BED: float = 760.0          # 물속까지 내려간 벽의 끝

const JOIN: float = 700.0         # 덧댄 콘크리트가 끝나고 벽돌이 시작하는 자리
const AXIS: Vector2 = Vector2(310.0, -70.0)      # 굴의 가운데(y, z)
const BORE: float = 290.0         # 굴의 반지름
const WALL: float = -360.0        # 굴의 뒷벽. AXIS 에서 BORE 만큼 뒤다
const LINED: float = 262.0        # 콘크리트를 덧댄 구간의 반지름
const ROOM: float = -332.0        # 덧댄 구간의 뒷벽. AXIS 에서 LINED 만큼 뒤다
const BLOCK: float = 3648.0       # 굴을 막은 콘크리트 벽의 왼쪽 끝
const BLOCK_Z: float = -16.0

const INLET: Vector3 = Vector3(236.0, 430.0, 100.0)      # 유입관의 가운데와 반지름
const MOUTH: Vector3 = Vector3(1320.0, 572.0, 164.0)    # 둥근 굴의 가운데와 바닥과 반지름
const LEG: float = 74.0
const DEEP: float = -820.0        # 둥근 굴이 끝나는 자리
const BEND: Vector3 = Vector3(1604.0, 448.0, -820.0)      # 굴이 오른쪽으로 꺾이는 가운데(x, z)와 바깥 벽의 반지름(y)

const PROPPED: Vector2 = Vector2(2314.0, 2542.0)      # 나무로 받친 구간의 왼쪽과 오른쪽
const GATE: float = 3024.0        # 수문의 가운데
const SEALED: Vector3 = Vector3(3474.0, 598.0, 78.0)      # 널로 막은 옛 굴의 가운데와 바닥과 반지름
const RIBS: Array = [1104.0, 1560.0, 2072.0, 2930.0, 3318.0]      # 벽돌 갈비의 자리

const GRATES: Array = [      # 빗물받이. 구멍의 왼쪽과 오른쪽, 앞과 뒤, 빛의 세기, 빛의 묶음
	[736.0, 890.0, -188.0, -300.0, 1.0, 1],
	[1598.0, 1702.0, -200.0, -290.0, 0.34, 2],
]

const MOSS: Color = Color(0.040, 0.050, 0.024)

enum G { STREET = 1, SIDE = 2, BEND = 4, FILL = 8, NICHE = 16, INLET = 32, GLOW = 64, WORK = 128, LAST = 256 }

var k: RefCounted = null
var p: RefCounted = null
var wt: RefCounted = null
var dev: RefCounted = null
var map: Dictionary = MapData.room("route_sewers", 0)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.BEND | G.INLET,
		"fog": 0.00042, "fog_g": 0.42, "amb": Vector4(0.0030, 0.0046, 0.0074, 0.022),
		"fog_tint": Vector4(0.86, 0.94, 1.0, 0.0), "fog_room": Vector4(420.0, 700.0, 0.35, 0.6),
	}

func zones() -> Dictionary:
	return {
		"far": {"scale": 1.1, "spp": 96, "lens": 2.0, "focus": -400.0},
		"mid": {"scale": 1.35, "spp": 96, "lens": 1.0, "focus": -200.0},
		"near": {"scale": 1.5, "spp": 96},
		"wave": {"scale": 1.1, "spp": 128},
		"fall": {"scale": 1.2, "spp": 96},
		"surf": {"scale": 0.6, "spp": 80, "near": 620.0},
	}

func beams() -> Array:
	var out: Array = []
	for i in GRATES.size():
		var g: Array = GRATES[i]
		var a := _hole(g)
		out.append({"name": "street_%d" % i, "from": a, "to": a + _way() * 560.0, "eye": a.x + 90.0, "wide": 9.0, "fog_lights": int(g[5]), "fog": 0.0030, "behind": -300.0, "order": [[-300.0, 1.0]]})
	return out

func rig() -> Dictionary:
	# 빛이 물에 닿는 자리마다 되비친 빛이 벽과 천장에서 어른거린다. [x, 수면, z, 번지는 거리, 빨강, 초록, 파랑]
	var glim: Array = [
		[1000.0, UPPER, -330.0, 330.0, 0.40, 0.255, 0.130],
		[1786.0, UPPER, -344.0, 190.0, 0.15, 0.096, 0.050],
		[MOUTH.x + 30.0, MOUTH.y - 8.0, -640.0, 300.0, 0.22, 0.140, 0.074],
	]
	var flood: Dictionary = {"from": LOWER, "parts": [[X0, JOIN, 0.0, ROOM], [JOIN, BLOCK, 0.0, WALL], [BLOCK, X1, 0.0, BLOCK_Z], [MOUTH.x - MOUTH.z, MOUTH.x + MOUTH.z, WALL, DEEP]]}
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
	_inflow()
	_vault()
	_branch()
	_block()
	_decks()
	_repair()
	_sluice()
	_signs()
	_wear()
	_lights()

# 가로등빛이 떨어지는 쪽. 오른쪽으로 기울고 뒷벽 쪽으로 조금 물러난다
func _way() -> Vector3:
	return Vector3(0.34, 1.0, -0.20).normalized()

# 빗물받이가 천장에 뚫린 자리의 가운데
func _hole(g: Array) -> Vector3:
	var z: float = (float(g[2]) + float(g[3])) * 0.5
	return Vector3((float(g[0]) + float(g[1])) * 0.5, _arch_y(z), z)

# 굽은 천장의 그 깊이에서의 높이
func _arch_y(z: float, inner: float = 0.0) -> float:
	return AXIS.x - sqrt((BORE - inner) * (BORE - inner) - (z - AXIS.y) * (z - AXIS.y))

func brick(tone: float = 1.0) -> Dictionary:
	return wt.skin(Color(0.182, 0.140, 0.118) * tone, Vector4(0.0, 0.0, 0.9, 0.0), 37)

func rough(tone: float = 1.0) -> Dictionary:
	return wt.skin(Parts.CONC_DARK * tone, Vector4(188.0, 132.0, 0.9, 0.75), 41)

# ── 걷는 턱 ───────────────────────────────────────────────

func _quay() -> void:
	k.zone = "near"
	floor_ = k.mass(Vector3(X0, GROUND, BANK), Vector3(X1, BED, WALK), {"sides": "t", "look": "floor"})
	k.block(Vector3(X0, GROUND, BANK), Vector3(X1, GROUND + 13.0, WALK - 1.0), Kit.M.FLOOR, {"tint": Color(0.135, 0.130, 0.116), "b": Vector4(76.0, 0.10, 0.0, 0.0), "seed": 14, "takes": true})
	k.block(Vector3(X0, GROUND + 13.0, BANK), Vector3(X1, BED, WALK - 3.0), Kit.M.BRICK, brick(0.56))
	wt.lip(X0, X1, GROUND, 3.6, WALK, 0.15)
	k.close()
	for e in [[424.0, 16.0, 0.0], [1010.0, 21.0, 9.0], [1716.0, 16.0, 3.0], [2468.0, 16.0, 0.0], [3052.0, 21.0, 7.0]]:      # 뒤 물길이 넘칠 때 앞 물길로 흘려 보내는 구멍
		wt.pipe_mouth(float(e[0]), 650.0, WALK - 3.0, float(e[1]), {"out": 7.0})
		if float(e[2]) > 0.0:
			wt.gush(float(e[0]), 650.0 + float(e[1]) * 0.9, LOWER, WALK + 7.0, float(e[2]), "surf")

# ── 물 ────────────────────────────────────────────────────

func _water() -> void:
	k.zone = "wave"
	var look: Dictionary = {"tint": Color(0.010, 0.014, 0.013), "takes": true, "b": Vector4(0.7, 0.25, 0.0, 0.40)}
	k.solid(Vector3(X0, UPPER, WALL), Vector3(X1, UPPER + 4.0, BANK), Kit.M.WATER, look, {"sides": "t"})
	k.zone = "surf"
	k.solid(Vector3(X0, LOWER, WALK - 3.0), Vector3(X1, LOWER + 4.0, 520.0), Kit.M.WATER, look, {"sides": "t"})

# ── 콘크리트를 덧댄 구간 ────────────────────────────────────

func _inflow() -> void:
	k.zone = "near"
	var gap: Rect2 = wt.bore(INLET.x, INLET.y, ROOM, INLET.z, {"deep": 300.0, "skin": rough(), "wet": 0.30, "sliced": true})
	k.put(Kit.S.TUBE, Vector3(INLET.x, INLET.y, ROOM + 12.0), Vector3(INLET.z + 13.0, 14.0, INLET.z + 13.0), Kit.M.CONCRETE, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.CONC_DARK, "r": 1.4, "wear": 0.8, "a": Vector4(13.0, 0.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.9, 0.8), "takes": true})      # 벽에서 나온 관의 끝
	wt.wall_with(X0, JOIN, AXIS.x, UPPER + 20.0, ROOM, Kit.M.CONCRETE, rough(), [gap], AXIS.y - BORE - ROOM + 60.0)
	k.block(Vector3(X0, AXIS.x - 8.0, ROOM - 30.0), Vector3(JOIN, AXIS.x, ROOM - 1.0), Kit.M.CONCRETE, rough())
	wt.gush(INLET.x, INLET.y + INLET.z * 0.80, UPPER, ROOM + 30.0, 52.0)
	k.zone = "mid"
	wt.vault(X0, JOIN, AXIS.x, AXIS.y, LINED, {"skin": rough(), "mat": Kit.M.CONCRETE, "thick": 58.0})
	wt.crescent(JOIN, 1.0, AXIS.x, AXIS.y, BORE, BORE - LINED, Kit.M.CONCRETE, rough(1.1))
	k.solid(Vector3(X0, CEIL - 260.0, AXIS.y), Vector3(JOIN, AXIS.x - LINED, CUT), Kit.M.PLAIN, {"tint": Color(0.020, 0.019, 0.018), "takes": false}, {"sides": "br"})

# ── 벽돌 굴 ───────────────────────────────────────────────

func _vault() -> void:
	k.zone = "mid"
	var gaps: Array = []
	for g in GRATES:
		gaps.append(Rect2(float(g[0]) - 12.0, float(g[3]) - 12.0, float(g[1]) - float(g[0]) + 24.0, float(g[2]) - float(g[3]) + 24.0))
	wt.vault(JOIN, X1, AXIS.x, AXIS.y, BORE, {"skin": brick(), "thick": 30.0, "gaps": gaps})
	var arc: int = k.folds.size() - 1
	k.solid(Vector3(JOIN, CEIL - 260.0, AXIS.y), Vector3(X1, CEIL, CUT), Kit.M.PLAIN, {"tint": Color(0.020, 0.019, 0.018), "takes": false}, {"sides": "b"})
	for x in RIBS:
		wt.ringed(float(x), AXIS.x, AXIS.y, BORE, UPPER + 20.0, {"skin": brick(1.05), "front": CUT})
	var holes: Array = []
	for g in GRATES:
		_throat(g, arc)
		holes.append(Rect2(float(g[0]) - 12.0, float(g[3]) - 14.0, float(g[1]) - float(g[0]) + 24.0, float(g[2]) - float(g[3]) + 26.0))
	k.unseen()      # 길의 바닥. 굽은 천장은 제 몸이 드리우는 그늘을 셈하지 못하므로, 가로등빛이 목으로만 들게 하는 판을 따로 얹는다
	for e in Water._around(JOIN, X1, WALL - 60.0, AXIS.y, holes):
		var v: Vector4 = e
		k.block(Vector3(v.x, CEIL - 46.0, v.z), Vector3(v.y, CEIL - 32.0, v.w), Kit.M.PLAIN, {"tint": Color(0.02, 0.02, 0.02)})
	k.unfold()

# 빗물받이의 목. 굽은 천장을 뚫고 길까지 올라가고, 천장에 닿은 자리에는 돌 테와 쇠창살이 있다.
# 목의 네 벽은 천장(arc 번째 면)과 한 장에 담는다. 따로 구우면 천장의 그림에는 구멍 너머로 제 몸의 잘린 벽돌 면이 담겨서, 그것이 목을 덮는다.
func _throat(g: Array, arc: int) -> void:
	var a: float = float(g[0])
	var b: float = float(g[1])
	var z1: float = float(g[2])
	var z0: float = float(g[3])
	var look: Dictionary = wt.skin(Parts.CONC_DARK * 0.9, Vector4(0.0, 0.0, 1.0, 0.8), 43)
	var top: float = CEIL - 32.0
	k._fold = arc
	for e in [[z0 - 14.0, z0], [z1, z1 + 12.0]]:      # 뒤와 앞의 벽
		wt._hollowed(a - 12.0, b + 12.0, float(e[0]), float(e[1]), top, _arch_y(float(e[0]), 5.0), AXIS, BORE - 5.0, Kit.M.CONCRETE, look)
	for e in [a - 12.0, b]:      # 양옆의 벽
		wt._hollowed(float(e), float(e) + 12.0, z0, z1, top, _arch_y(z0, 5.0), AXIS, BORE - 5.0, Kit.M.CONCRETE, look)
	k.unfold()
	wt._arc(a - 2.0, b + 2.0, AXIS.x, AXIS.y, BORE - 3.0, rad_to_deg(asin((AXIS.y - z1 - 4.0) / BORE)), rad_to_deg(asin((AXIS.y - z0 + 2.0) / BORE)))
	var n: int = int(round((b - a) / 22.0))
	for i in n + 1:
		var x: float = lerpf(a, b, float(i) / float(n))
		for j in 6:
			var from: float = lerpf(z1 + 2.0, z0 - 2.0, float(j) / 6.0)
			var to: float = lerpf(z1 + 2.0, z0 - 2.0, float(j + 1) / 6.0)
			k.bar(Kit.S.BOX, Vector3(x, _arch_y(from, 5.0), from), Vector3(x, _arch_y(to, 5.0), to), 2.6, 1.8, Kit.M.IRON, {"tint": Color(0.050, 0.046, 0.042), "b": Vector4(0.0, 0.0, 0.0, 0.8), "wear": 0.6})
	k.unfold()

# ── 옆 간선에서 물이 넘어오는 굴 ────────────────────────────

func _branch() -> void:
	k.zone = "mid"
	var gap: Rect2 = wt.tunnel(MOUTH.x, MOUTH.y, WALL, DEEP, MOUTH.z, LEG, {"skin": brick(), "stone": Color(0.200, 0.188, 0.166), "foot": MOUTH.y - 7.0})
	var sealed: Rect2 = wt.brick_arch(SEALED.x, SEALED.y, WALL, SEALED.z, 26.0, 120.0, {"skin": brick(), "wet": 0.0, "old": 0.4})
	wt.wall_with(JOIN - 40.0, X1, AXIS.x, UPPER + 20.0, WALL, Kit.M.BRICK, brick(), [gap, Rect2(gap.position.x, MOUTH.y, gap.size.x, 60.0), sealed], 40.0)
	k.block(Vector3(JOIN - 40.0, AXIS.x - 8.0, WALL - 40.0), Vector3(X1, AXIS.x, WALL - 1.0), Kit.M.BRICK, brick())      # 굽은 천장과 벽이 만나는 줄에 뒤가 비치지 않게 덧댄 것
	k.block(Vector3(gap.position.x, MOUTH.y, WALL - 60.0), Vector3(gap.end.x, UPPER + 20.0, WALL), Kit.M.CONCRETE, rough(0.6))      # 물이 넘는 턱
	var look: Dictionary = {"tint": Color(0.010, 0.014, 0.013), "takes": true, "b": Vector4(0.7, 0.3, 1.0, 0.40)}
	var top: float = MOUTH.y - 8.0
	k.zone = "wave"
	k.solid(Vector3(MOUTH.x - MOUTH.z + 1.0, top, DEEP), Vector3(MOUTH.x + MOUTH.z - 1.0, top + 4.0, WALL + 2.0), Kit.M.WATER, look, {"sides": "t"})
	k.solid(Vector3(BEND.x - BEND.y - 4.0, top + 0.4, BEND.z - BEND.y), Vector3(BEND.x + 300.0, top + 4.0, DEEP + 10.0), Kit.M.WATER, look, {"sides": "t"})      # 앞의 것 밑으로 조금 들어가 사이가 벌어지지 않는다
	k.mark(Kit.K.FOAM, Vector3(MOUTH.x, UPPER, WALL + 10.0), Vector2(MOUTH.z * 1.12, 26.0), Kit.F.TOP, Water.WHITE * 2.6, 1.0, Vector4(14.0, 0.0, 0.0, 0.0))
	k.zone = "fall"
	k.block(Vector3(MOUTH.x - MOUTH.z + 1.0, top + 0.4, WALL + 1.0), Vector3(MOUTH.x + MOUTH.z - 1.0, UPPER + 1.0, WALL + 3.4), Kit.M.WATER, {"tint": Color(0.10, 0.10, 0.10), "takes": false, "b": Vector4(0.7, 1.0, 1.0, 0.0)})
	# 오른쪽으로 꺾인 굴의 바깥 벽. 모퉁이 너머의 빗물받이에서 든 빛이 이 벽을 돌아 굴 속까지 번진다
	k.zone = "far"
	const TURN: int = 5
	var pale: Dictionary = wt.skin(Color(0.225, 0.194, 0.166), Vector4(0.0, 0.0, 0.9, 0.0), 37)
	for i in TURN:
		var a0: float = deg_to_rad(90.0 * float(i) / float(TURN))
		var a1: float = deg_to_rad(90.0 * float(i + 1) / float(TURN))
		var from := Vector2(BEND.x - BEND.y * cos(a0), BEND.z - BEND.y * sin(a0))
		var to := Vector2(BEND.x - BEND.y * cos(a1), BEND.z - BEND.y * sin(a1))
		var over: Vector2 = (to - from).normalized() * 3.0      # 이웃한 면과 조금씩 겹쳐야 사이로 뒤가 비치지 않는다
		k.fold(from - over, to + over, 300.0, top + 6.0)
		var lo := Vector3(from.x - 28.0, 290.0, to.y - 28.0)
		var hi := Vector3(to.x + 4.0, top + 8.0, from.y + 4.0)
		var at: Vector3 = (lo + hi) * 0.5
		k.put(Kit.S.HOLED, at, Vector3((hi.x - lo.x) * 0.5, (hi.z - lo.z) * 0.5, (hi.y - lo.y) * 0.5), Kit.M.BRICK, pale.merged({"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(BEND.x - at.x, BEND.z - at.z, BEND.y, 0.0)}, true))
		k.unfold()
	k.solid(Vector3(BEND.x, 290.0, BEND.z - BEND.y - 24.0), Vector3(BEND.x + 420.0, top + 8.0, BEND.z - BEND.y), Kit.M.BRICK, pale, {"sides": ""})

# ── 굴을 막은 벽과 나가는 문 ─────────────────────────────────

func _block() -> void:
	k.zone = "near"
	dev.base = floor_
	dev.group = G.NICHE
	var door: Rect2 = Rect2()
	for m in Devices.mounts(map, "sewers_0"):
		if str(m["what"]) == "exit":
			door = m["hole"]
	k.mass(Vector3(BLOCK, CEIL, WALL - 40.0), Vector3(X1, GROUND, BLOCK_Z), {"sides": "l", "hollow": true})
	for c in [[BLOCK, CEIL, door.position.x, GROUND + 3.0], [door.end.x, CEIL, X1, GROUND + 3.0], [door.position.x, CEIL, door.end.x, door.position.y]]:
		k.block(Vector3(float(c[0]), float(c[1]), WALL - 40.0), Vector3(float(c[2]), float(c[3]), BLOCK_Z), Kit.M.CONCRETE, rough(0.92))
	k.close()
	placed = dev.place(map, "sewers_0")

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	k.zone = "near"
	var d: Array[Vector3] = wt.decks(map)
	wt.stand(d[0].x, d[0].y, d[0].z, GROUND, BANK, WALK, {"feet": [d[0].x + 15.0, d[0].y - 15.0]})
	wt.stand(d[1].x, d[1].y, d[1].z, GROUND, BANK, WALK, {"feet": [d[1].x + 15.0, d[1].y - 15.0]})
	wt.shelf(d[2].x, d[2].y, d[2].z, BANK - 30.0, WALK, {"feet": []})
	for x in [d[2].x + 9.0, d[2].y - 9.0]:
		for z in [BANK - 20.0, -4.0]:
			wt.dull(Vector3(float(x), CEIL, float(z)), Vector3(float(x), d[2].z + 4.0, float(z)), 1.2)
	wt.shelf(d[3].x, d[3].y, d[3].z, BLOCK_Z, WALK, {"feet": [d[3].x + 24.0, 3722.0]})      # 오른쪽 끝은 문 앞이라 까치발이 붙을 벽이 없다
	for i in [4, 5, 6, 7, 8]:      # 수리하는 사람들이 세운 비계
		wt.stand(d[i].x, d[i].y, d[i].z, GROUND, BANK, WALK, {"feet": [d[i].x + 15.0, d[i].y - 15.0]})
	wt.dull(Vector3(2420.0, d[5].z + 6.0, -14.0), Vector3(2420.0, 410.0, -14.0), 1.2)      # 작업등을 매단 줄. 등은 게임이 그린다

# ── 나무로 받친 수리 구간 ─────────────────────────────────

func _wood(gain: float, seed_: int) -> Dictionary:
	return {"tint": Color(0.165, 0.136, 0.102) * gain, "wear": 0.6, "r": 1.0, "b": Vector4(0.0, 1.0, 0.5, 0.3), "seed": seed_}

func _repair() -> void:
	# 벽을 따라 선 기둥과, 굽은 천장이 내려앉지 않게 그 머리에 얹은 굵은 가로대. 기둥은 뒤의 물길에 서 있어 걷는 턱에는 닿지 않는다
	k.zone = "mid"
	const BACK: float = -326.0
	var sets: Array = [PROPPED.x, 2386.0, 2478.0, PROPPED.y]
	for i in sets.size():
		var x: float = float(sets[i])
		var foot := Vector3(x, UPPER + 12.0, BACK)
		var head := Vector3(x, _arch_y(BACK, 24.0) + 26.0, BACK)
		k.card(BACK + 8.0)
		k.bar(Kit.S.BOX, foot, head, 7.0, 7.0, Kit.M.BOARD, _wood(1.25, 11 + i))
		k.uncard()
	var cap: float = _arch_y(BACK, 24.0) + 20.0
	k.card(BACK + 12.0)
	k.bar(Kit.S.BOX, Vector3(PROPPED.x - 34.0, cap, BACK + 2.0), Vector3(PROPPED.y + 30.0, cap, BACK + 2.0), 9.0, 10.0, Kit.M.BOARD, _wood(1.2, 40))
	for x in [2352.0, 2430.0, 2512.0]:      # 가로대와 천장 사이에 박은 쐐기
		k.block(Vector3(float(x) - 9.0, cap - 19.0, BACK - 6.0), Vector3(float(x) + 9.0, cap - 7.0, BACK + 8.0), Kit.M.BOARD, _wood(0.9, int(x)))
	k.uncard()
	k.card(BACK + 14.0)      # 기둥을 엮은 가로대와 가새
	k.bar(Kit.S.BOX, Vector3(PROPPED.x - 14.0, 344.0, BACK + 11.0), Vector3(PROPPED.y + 12.0, 340.0, BACK + 11.0), 6.0, 3.4, Kit.M.BOARD, _wood(1.1, 41))
	k.bar(Kit.S.BOX, Vector3(PROPPED.x + 2.0, 566.0, BACK + 11.0), Vector3(2478.0, 350.0, BACK + 11.0), 5.0, 2.6, Kit.M.BOARD, _wood(0.95, 42))
	k.uncard()
	k.card(BACK - 16.0)      # 벽돌이 빠진 자리를 막은 널. 길이가 저마다 다르다
	for e in [[2322.0, 2470.0, 372.0, 0.9], [2330.0, 2536.0, 396.0, 1.15], [2318.0, 2512.0, 421.0, 1.0], [2350.0, 2538.0, 446.0, 1.25], [2322.0, 2490.0, 470.0, 0.85]]:
		k.block(Vector3(float(e[0]), float(e[2]), BACK - 20.0), Vector3(float(e[1]), float(e[2]) + 21.0, BACK - 15.0), Kit.M.BOARD, _wood(float(e[3]), int(e[2])))
	k.uncard()
	# 걷는 턱의 뒤쪽에 놓인 것들. 요원의 줄(z 0)보다 뒤이고 허리보다 낮다
	k.zone = "near"
	for e in [[2572.0, 46.0, -40.0], [2694.0, 40.0, -42.0]]:      # 새로 묻을 관 토막. 지름 1.2m
		k.card(float(e[2]) + 19.0)
		k.put(Kit.S.TUBE, Vector3(float(e[0]), GROUND - 19.0, float(e[2])), Vector3(19.0, float(e[1]), 19.0), Kit.M.CONCRETE, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.205, 0.200, 0.186), "a": Vector4(4.0, 0.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.5, 0.3), "wear": 0.4})
		k.put(Kit.S.TUBE, Vector3(float(e[0]) + float(e[1]) - 5.0, GROUND - 19.0, float(e[2])), Vector3(21.6, 6.0, 21.6), Kit.M.CONCRETE, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.190, 0.186, 0.172), "a": Vector4(5.0, 0.0, 0.0, 0.0), "wear": 0.4})
		k.uncard()
	k.put(Kit.S.BALL, Vector3(2590.0, GROUND - 42.0, -40.0), Vector3(6.4, 5.0, 7.4), Kit.M.PAINT, {"tint": Color(0.300, 0.205, 0.045), "wear": 0.5})      # 관 위에 벗어 둔 안전모
	k.put(Kit.S.CYL, Vector3(2590.0, GROUND - 40.4, -38.6), Vector3(8.0, 0.8, 9.2), Kit.M.PAINT, {"tint": Color(0.280, 0.190, 0.042), "wear": 0.5})
	var dr: RefCounted = Drill.new(k)
	dr.sandbags(2212.0, GROUND, -38.0, 3, 2, {"deep": 1})
	k.card(-46.0)      # 비계 다리에 기대 둔 삽
	wt.rod(Vector3(2304.0, GROUND - 13.0, -46.0), Vector3(2296.0, GROUND - 50.0, -50.0), 1.1, Color(0.150, 0.118, 0.080), Kit.M.WOOD)
	k.bar(Kit.S.BOX, Vector3(2307.0, GROUND - 0.6, -45.0), Vector3(2304.0, GROUND - 14.0, -46.0), 4.6, 0.8, Kit.M.RUST, {"tint": Color(0.095, 0.082, 0.070), "r": 0.6})
	k.uncard()
	var up: Vector3 = wt.pump(2836.0, GROUND - 4.0, -34.0, {"size": 0.34, "pad": 4.0, "up": 520.0, "suction": false})      # 고인 물을 퍼내는 펌프. 토출관은 뒤의 물길로 넘어간다
	wt.run([up + Vector3(0.0, 2.0, 0.0), Vector3(up.x, 500.0, up.z), Vector3(up.x + 34.0, 500.0, up.z), Vector3(up.x + 34.0, 500.0, -112.0), Vector3(up.x + 34.0, UPPER + 6.0, -112.0)], 6.6, {"bend": 12.0, "tint": Color(0.074, 0.096, 0.100), "wear": 0.6})
	for e in [[2376.0, 58.0], [2646.0, 44.0], [2800.0, 40.0]]:      # 물웅덩이
		k.mark(Kit.K.WET, Vector3(float(e[0]), GROUND, -22.0), Vector2(float(e[1]), 16.0), Kit.F.TOP, Color.BLACK, 0.85)
	# 수리 구간의 표지판
	wt.bar(Vector3(2018.0, GROUND, -48.0), Vector3(2018.0, 536.0, -48.0), 1.4, 1.4, Water.DEEP)
	wt.bar(Vector3(2068.0, GROUND, -48.0), Vector3(2068.0, 536.0, -48.0), 1.4, 1.4, Water.DEEP)
	k.block(Vector3(2010.0, 530.0, -46.0), Vector3(2076.0, 560.0, -44.0), Kit.M.PAINT, {"tint": Color(0.290, 0.212, 0.060), "wear": 0.6, "b": Vector4(0.8, 0.0, 0.0, 0.5), "takes": true})
	k.letters("works", Vector3(2043.0, 545.0, -44.0), 19.0, Kit.F.WALL, Color(0.022, 0.021, 0.020), 0.85)

# ── 물을 막던 수문과 널로 막은 옛 굴 ─────────────────────────

func _sluice() -> void:
	k.zone = "mid"
	wt.sluice(GATE, UPPER + 8.0, WALL + 34.0, 92.0, 80.0, {"open": 0.16, "water": UPPER, "power_box": false, "leaf": Color(0.086, 0.062, 0.046)})
	k.card(WALL + 10.0)
	for e in [[-6.0, 482.0, 5.0], [4.0, 516.0, -7.0], [-3.0, 556.0, 3.0]]:
		k.put(Kit.S.BOX, Vector3(SEALED.x + float(e[0]), float(e[1]), WALL + 8.0), Vector3(SEALED.z + 24.0, 10.0, 2.6), Kit.M.BOARD, _wood(1.15, int(e[1])).merged({"rot": Vector3(0.0, 0.0, float(e[2]))}, true))
	k.uncard()

# ── 글씨 ──────────────────────────────────────────────────

func _signs() -> void:
	k.zone = "near"
	k.letters("main", Vector3(520.0, 356.0, ROOM), 34.0, Kit.F.WALL, Color(0.40, 0.40, 0.36), 0.7)
	k.letters("pump", Vector3(520.0, 396.0, ROOM), 21.0, Kit.F.WALL, Color(0.40, 0.40, 0.36), 0.7)

# ── 낡은 자국 ─────────────────────────────────────────────

func _wear() -> void:
	k.zone = "near"
	_soaked(X0, JOIN, ROOM, UPPER)
	_soaked(BLOCK, X1, BLOCK_Z, GROUND, 0.8)
	k.zone = "mid"
	_soaked(JOIN, BLOCK, WALL, UPPER)
	for x in RIBS:      # 갈비는 벽에서 나와 있어 따로 묻힌다
		_soaked(float(x) - 40.0, float(x) + 40.0, WALL + 14.0, UPPER)
	const DIRT := Color(0.060, 0.050, 0.036)
	const LIME := Color(0.300, 0.280, 0.236)
	for e in [[1006.0, 408.0, 92.0, 60.0, 0.55], [1702.0, 372.0, 66.0, 74.0, 0.40], [1238.0, 366.0, 54.0, 34.0, 0.35], [2236.0, 390.0, 70.0, 60.0, 0.40], [2742.0, 356.0, 88.0, 54.0, 0.45], [3228.0, 398.0, 60.0, 66.0, 0.40]]:      # 땅의 물이 벽돌을 타고 나와 마른 자리
		k.mark(Kit.K.SALT, Vector3(float(e[0]), float(e[1]), WALL), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, LIME, float(e[4]))
	for e in [[884.0, 330.0, 30.0, 110.0, 0.7], [1652.0, 360.0, 34.0, 90.0, 0.8], [1880.0, 330.0, 24.0, 130.0, 0.6], [2168.0, 350.0, 30.0, 110.0, 0.7], [2650.0, 330.0, 26.0, 120.0, 0.6], [3010.0, 370.0, 34.0, 90.0, 0.7], [3590.0, 340.0, 26.0, 120.0, 0.6]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), WALL), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, DIRT, float(e[4]), Vector4(8.0, 0.35, 0.0, 0.0))
	k.zone = "near"
	for e in [[INLET.x - 66.0, 560.0, 26.0, 50.0, 0.9], [INLET.x + 70.0, 566.0, 20.0, 44.0, 0.8], [648.0, 390.0, 34.0, 80.0, 0.7], [-40.0, 410.0, 40.0, 100.0, 0.7]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), ROOM), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, DIRT, float(e[4]), Vector4(8.0, 0.4, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(3936.0, 280.0, BLOCK_Z), Vector2(28.0, 150.0), Kit.F.WALL, DIRT, 0.6, Vector4(8.0, 0.35, 0.0, 0.0))
	# 걷는 턱의 앞면. 늘 물이 닿는 아래쪽에 이끼가 끼고, 넘침 구멍 둘레가 유난히 젖어 있다
	k.mark(Kit.K.MOSS, Vector3((X0 + X1) * 0.5, 684.0, WALK - 3.0), Vector2((X1 - X0) * 0.62, 30.0), Kit.F.WALL, MOSS, 0.9, Vector4(1.0, 0.6, 0.0, 0.0))
	for e in [[424.0, 40.0], [1010.0, 58.0], [1716.0, 44.0], [2468.0, 42.0], [3052.0, 56.0]]:
		k.mark(Kit.K.WET, Vector3(float(e[0]), 676.0, WALK - 3.0), Vector2(float(e[1]), 34.0), Kit.F.WALL, Color.BLACK, 0.8)

# 물이 차올랐던 높이까지 남은 물때와 이끼. 위험한 물이 차는 높이(배치 자료의 high_y)와 같아서, 여기까지 잠긴다는 것을 벽이 먼저 말해 준다.
func _soaked(x0: float, x1: float, z: float, foot: float, much: float = 1.0) -> void:
	var high: float = float((map["water_level"] as Dictionary)["high_y"])
	var h: float = (foot - high) * 0.64
	var at := Vector3((x0 + x1) * 0.5, high + h * 0.62, z)
	var w: float = (x1 - x0) * 0.60
	k.mark(Kit.K.TIDE, at, Vector2(w, h), Kit.F.WALL, Color(0.200, 0.180, 0.140), 0.8 * much)
	k.mark(Kit.K.MOSS, Vector3(at.x, foot - 18.0, z), Vector2(w, 32.0), Kit.F.WALL, MOSS, 0.85 * much, Vector4(1.0, 0.5, 0.0, 0.0))

# ── 빛 ────────────────────────────────────────────────────

func _lights() -> void:
	for g in GRATES:
		k.rect_light(_hole(g) - _way() * 620.0, Vector3(5.0, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), _way(), wt.AMBER, 60000.0 * float(g[4]), 10.0, 14.0, int(g[5]))
	k.rect_light(Vector3(1004.0, UPPER - 5.0, -322.0), Vector3(66.0, 0.0, 0.0), Vector3(0.0, 0.0, 34.0), Vector3(0.12, -1.0, -0.1), wt.AMBER, 5.0, 60.0, 88.0, G.GLOW)      # 물에 되비친 빛
	k.rect_light(Vector3(1880.0, 400.0, -1050.0), Vector3(0.0, 40.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(-1.0, 0.06, -0.12), wt.AMBER, 78.0, 60.0, 88.0, G.BEND)      # 모퉁이 너머의 빛. 먼 쪽 벽부터 밝고 굴 쪽으로 돌아 들수록 잦아든다
	k.rect_light(Vector3(INLET.x, INLET.y - INLET.z + 4.0, ROOM - 190.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, 1.0, 0.0), wt.AMBER, 7.0, 50.0, 84.0, G.INLET)
	k.rect_light(Vector3(MOUTH.x, MOUTH.y - 34.0, WALL + 34.0), Vector3(150.0, 0.0, 0.0), Vector3(0.0, 10.0, 0.0), Vector3(0.0, 0.7, -0.7), wt.AMBER, 0.9, 60.0, 88.0, G.GLOW)      # 굴 속의 물에서 턱까지 번져 나온 빛
	# 수리 구간과 수문을 앞에서 비추는 약한 빛. 작업등은 게임이 켜고 끄므로 굽지 않는다. 이 빛은 벽의 생김새가 읽힐 만큼만 준다
	k.rect_light(Vector3(2424.0, 236.0, -70.0), Vector3(84.0, 0.0, 0.0), Vector3(0.0, 0.0, 12.0), Vector3(0.0, 0.62, -0.78), wt.AMBER, 5.0, 56.0, 86.0, G.WORK)
	k.rect_light(Vector3(GATE + 20.0, 250.0, -70.0), Vector3(60.0, 0.0, 0.0), Vector3(0.0, 0.0, 12.0), Vector3(0.06, 0.62, -0.78), wt.AMBER, 3.6, 56.0, 86.0, G.LAST)
	k.rect_light(Vector3(SEALED.x + 30.0, SEALED.y - 60.0, WALL - 104.0), Vector3(20.0, 0.0, 0.0), Vector3(0.0, 24.0, 0.0), Vector3(-0.3, 0.0, 1.0), wt.AMBER, 3.0, 60.0, 88.0, G.LAST)      # 막은 널의 틈으로 새는 빛
	wt.fill(X0, X1, 210.0, 0.40, {"group": G.FILL, "z": 1000.0})
