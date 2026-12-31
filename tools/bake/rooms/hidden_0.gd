extends RefCounted

# 도면에 없는 층(3막). 서버 홀의 바닥 밑에 콘크리트만 부어 놓고 공사를 멈춘 층이다. 덮개를 씌운 장비들이 서 있고, 누가 켜 두고 간 작업등 하나가 빛난다.
# 누군가 천장의 슬래브를 세 군데 뜯어 위층 바닥 밑의 배선을 끌어 내렸다. 첫째와 둘째 구멍에서 내려온 다발이 옛 단말 두 대로 가고, 셋째 구멍에는 사다리가 걸려 있다.
# 왼쪽은 거푸집을 떼어 낸 벽이고, 오른쪽으로 갈수록 시공 표시, 비계, 세우다 만 벽체, 떼지 않은 거푸집이 나온다. 오른쪽 끝은 콘크리트로 먼저 부어 둔
# 계단실이고, 나가는 철문이 거기에 달려 있다. 문은 처음에 닫혀 있고 불도 꺼져 있다. 기록을 다 보면 VEIL 이 열고 켠다(BakedRoom.bolt).
# 그래서 문의 불빛만 따로 묶어(G.DOOR) 켜진 모습을 한 벌 더 굽고, 문짝은 움직이는 그림으로 굽는다.
#
# 적도 발판도 없는 방이라 배치 자료에는 크기만 있다. 단말 두 대의 자리는 StageHiddenArchive.SPOTS 이고, 몸체는 여기서 함께 굽고 켜진 화면과 상태 글자는 게임이 얹는다.
# 주된 빛은 작업등 하나다. 이 막에서 하나뿐인 따뜻한 빛이고, 장비들의 왼쪽 면을 차례로 비추며 멀어진다. 나머지는 천장의 뜯긴 틈으로 새는 얼음빛이다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Hangar: GDScript = preload("res://tools/bake/parts/Hangar.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")

const NAME: String = "hidden_0"
const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const BACK: float = -300.0          # 뒷벽의 앞면
const DEEP: float = -860.0          # 벽을 세우다 만 자리 너머, 안쪽 칸의 끝
const UP: float = -340.0            # 짓는 가장 높은 곳
const CEIL: float = 206.0           # 천장 슬래브의 아랫면
const LID: float = 166.0            # 천장 슬래브의 윗면
const RAISE: float = 74.0           # 위층 바닥판의 밑면
const VOID: float = -430.0          # 위층 바닥 밑의 뒤 끝
const TORN: float = -252.0          # 뜯긴 구멍의 뒤 끝
const WIDE: float = 4400.0
const HOLES: Array = [Vector2(940.0, 1260.0), Vector2(2080.0, 2330.0), Vector2(3180.0, 3560.0)]      # 옛 그림에서 천장이 뜯긴 자리
const GAP: Rect2 = Rect2(3060.0, 252.0, 440.0, 348.0)      # 벽체를 세우다 만 자리
const TEAR: Vector3 = Vector3(1748.0, 306.0, 46.0)          # 벽 틈의 가운데와 반지름. 벽 속으로 위층의 배선이 지나간다
const CORES: Array = [Vector3(3976.0, -112.0, 15.0), Vector3(4076.0, -206.0, 19.0)]      # 천장에 둥글게 뚫어 둔 구멍의 x, z, 반지름
const DOOR: float = StageHiddenArchive.DOOR
const STAIR: float = DOOR - 142.0      # 계단실의 왼쪽 벽. 열린 문짝이 이 벽 속으로 들어간다
const SHELL: float = -16.0             # 계단실 벽의 앞면. 문틀이 여기에 맞춰 선다
const HEAD: Vector3 = Vector3(648.0, 467.0, -118.0)        # 작업등의 유리 한가운데
const WARM: Color = Color(1.24, 1.0, 0.62)                 # 비추는 빛(#f0d8b0)
const CYAN: Color = Color(0.34, 1.0, 1.12)                 # 첫 단말의 화면이 둘레에 번진 빛

# 덮개를 씌운 장비마다 [왼쪽, 너비, 높이, 모양, 뒤 끝, 앞 끝, 천의 빛깔(0 은 먼지 앉은 회색, 1 은 남색)]
const COVERED: Array = [
	[96.0, 232.0, 176.0, 0, -262.0, -152.0, 0], [820.0, 150.0, 262.0, 1, -297.0, -184.0, 0], [1036.0, 284.0, 206.0, 0, -256.0, -146.0, 0], [1788.0, 312.0, 226.0, 2, -272.0, -150.0, 0],
	[2134.0, 142.0, 284.0, 1, -258.0, -162.0, 1], [2868.0, 170.0, 188.0, 0, -246.0, -146.0, 0], [3356.0, 126.0, 246.0, 1, -226.0, -132.0, 0], [3620.0, 318.0, 212.0, 2, -270.0, -150.0, 1]]

# 빛 묶음(비트)
enum G { WORK = 1, LEAK = 2, TERM = 4, INNER = 8, LOW = 16, FILL = 32, CORE = 64, DOOR = 128 }

var k: RefCounted = null
var p: RefCounted = null
var h: RefCounted = null
var s: RefCounted = null
var ruin: RefCounted = null
var map: Dictionary = MapData.room("route_hidden", 0)
var gy: float = MapData.ground_y(map)
var ground: int = -1
var placed: Array = []

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF & ~G.DOOR, "fog_lights": G.LOW,
		"again": {"x": [3800.0, WIDE + 90.0], "lights": G.DOOR, "zones": ["near", "wall"]},      # 문이 열리고 불이 켜진 모습
		"fog": 0.00042, "fog_g": 0.45, "amb": Vector4(0.0027, 0.0030, 0.0036, 0.024),
		"fog_tint": Vector4(0.94, 0.98, 1.06, 0.0), "fog_room": Vector4(200.0, 900.0, 0.3, 0.7),
	}

func zones() -> Dictionary:
	return {
		"deep": {"scale": 1.10, "spp": 80, "far": 4000.0},
		"wall": {"scale": 1.28, "spp": 80},
		"near": {"scale": 1.44, "spp": 72},
		"go": {"scale": 1.44, "spp": 72, "lit": true},      # 문이 열렸을 때 켜지는 등의 유리
		"low": {"scale": 0.96, "spp": 64},
	}

func beams() -> Array:
	var out: Array = []
	for i in HOLES.size():      # 뜯긴 틈마다 한 줄기
		var x: float = (HOLES[i] as Vector2).lerp(Vector2.ONE * (HOLES[i] as Vector2).y, 0.5).x
		out.append({"name": "leak%d" % (i + 1), "from": Vector3(x, RAISE + 8.0, -160.0), "to": Vector3(x, gy, -160.0), "wide": 17.0, "fog": 0.0015, "fog_lights": G.LEAK, "behind": -92.0, "near": -92.0, "stop": BACK + 4.0, "eye": x, "order": [[-92.0, 1.0]], "soft": [30.0, 50.0, 70.0]})
	for i in CORES.size():
		var c: Vector3 = CORES[i]
		out.append({"name": "core%d" % (i + 1), "from": Vector3(c.x, CEIL, c.y), "to": Vector3(c.x, gy, c.y), "wide": 9.0, "fog": 0.0030, "fog_lights": G.CORE, "behind": c.y + 40.0, "near": c.y + 40.0, "stop": BACK + 4.0, "eye": c.x, "order": [[c.y + 40.0, 1.0]], "soft": [16.0, 40.0, 30.0]})
	# 작업등의 유리에서 나오는 빛. 방의 안개에 맡기면 벽의 그림에 담겨서, 카메라가 옆으로 가면 벽에 두 번째 등이 켜진 것처럼 보인다. 그래서 등의 깊이에 따로 굽는다
	out.append({"name": "work", "from": Vector3(900.0, 330.0, HEAD.z), "to": Vector3(900.0, gy, HEAD.z), "wide": 38.0, "fog": 0.0046, "fog_lights": G.WORK, "behind": -96.0, "near": -96.0, "stop": -182.0, "eye": 760.0, "order": [[-96.0, 1.0]], "soft": [40.0, 40.0, 8.0]})
	return out

func rig() -> Dictionary:
	# 문이 여닫히는 초와, 문이 열릴 때 불이 켜지는 데 걸리는 초. 불이 먼저 다 켜지면 닫힌 문 앞에 빛이 번진다
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE],
		"gates": [0.6, 1.2, 1.0], "bulbs": {"x": [DOOR], "from": 3800.0, "ramp": 160.0, "reach": 4000.0},
		"moves": [{"sprite": "leaf", "at": [DOOR, gy], "lift": [-Devices.EXIT_SLIDE, 0.0]}]}

func spots() -> Dictionary:
	return {"leaf": {"at": [DOOR, gy], "moves": [[0.0, 0.0], [-Devices.EXIT_SLIDE * 0.5, 0.0], [-Devices.EXIT_SLIDE, 0.0]]}}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	h = Hangar.new(kit)
	s = Street.new(kit)
	ruin = Ruin.new(kit)
	_in("near")
	ground = p.ground(map, BACK, EDGE, {"drain": false, "top": {"tint": Hangar.RAW * 1.20, "b": Vector4(236.0, 0.24, 0.0, 0.0)}, "face": {"tint": Hangar.RAW * 0.92}})
	_roof()
	_walls()
	_inner()
	_ends()
	_cells()
	_covers()
	_works()
	_lamp()
	_feeds()
	_marks()
	_lights()
	_under()
	h.frost()

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

# ── 천장과 그 위 ──────────────────────────────────────────

func _roof() -> void:
	_in("wall")
	var skin: Dictionary = {"tint": Hangar.RAW * 0.78, "r": 0.6, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.6, 0.5)}
	var from: float = -420.0
	for i in HOLES.size() + 1:
		var last: bool = i == HOLES.size()
		var to: float = WIDE + 420.0 if last else (HOLES[i] as Vector2).x + 26.0
		var c := Vector3((from + to) * 0.5, (LID + CEIL) * 0.5, (VOID + EDGE) * 0.5)
		var half := Vector3((to - from) * 0.5, (CEIL - LID) * 0.5, (EDGE - VOID) * 0.5)
		var m: int = k.mass(c - half, c + half, {"sides": "tb", "hollow": true})
		# 뜯긴 끝은 층지며 떨어져 나갔다. 마지막 것의 오른쪽 끝은 방 밖이라 함께 뜯겨도 보이지 않는다
		k.put(Kit.S.RAGGED, c, half, Kit.M.CONCRETE, skin.merged({"a": Vector4(17.0, 13.0, 1.0 if i > 0 else 0.0, 0.0), "seed": 51 + i}))
		k.close()
		if not last:
			k.face(m, "r", Vector3(to - 30.0, LID, TORN), Vector3(to - 6.0, CEIL, EDGE - 2.0), {"tol": 22.0})
			h.stubs(Vector2(to - 10.0, 186.0), 1.0, TORN + 10.0, -10.0, 4)
		if i > 0:
			k.face(m, "l", Vector3(from + 6.0, LID, TORN), Vector3(from + 30.0, CEIL, EDGE - 2.0), {"tol": 22.0})
			h.stubs(Vector2(from + 10.0, 186.0), -1.0, TORN + 10.0, -10.0, 4)
		# 위층 바닥 밑을 앞에서 가리는 단면
		_in("low")
		k.solid(Vector3(from + (34.0 if i > 0 else 0.0), RAISE - 4.0, -66.0), Vector3(to - (0.0 if last else 34.0), LID + 3.0, -24.0), Kit.M.CONCRETE, Hangar.raw_of(0.40, 1000.0, 58), {"sides": "lr"})
		_in("wall")
		if not last:
			from = (HOLES[i] as Vector2).y - 26.0
	for e in HOLES:
		var q: Vector2 = e
		k.solid(Vector3(q.x - 40.0, LID, VOID), Vector3(q.y + 40.0, CEIL, TORN), Kit.M.CONCRETE, skin.merged({"seed": 57}), {"sides": "tb"})
	_in("low")
	# 위층의 바닥판. 구멍마다 그 밑면이 올려다보인다
	k.solid(Vector3(-420.0, UP, VOID - 20.0), Vector3(WIDE + 420.0, RAISE, -24.0), Kit.M.PLAIN, {"tint": Hangar.DUSK * 0.8, "takes": false}, {"sides": "b"})
	k.block(Vector3(-420.0, RAISE - 6.0, VOID - 20.0), Vector3(WIDE + 420.0, LID + 4.0, VOID), Kit.M.PLAIN, {"tint": Hangar.DUSK * 0.9, "takes": false})
	_in("wall")
	h.wiring(HOLES[0], RAISE, LID, VOID, [[1010.0, -118.0, 262.0], [1034.0, -176.0, 236.0], [1196.0, -150.0, 296.0]])
	h.wiring(HOLES[1], RAISE, LID, VOID, [[2136.0, -140.0, 248.0], [2206.0, -190.0, 276.0]])
	h.wiring(HOLES[2], RAISE, LID, VOID, [[3252.0, -126.0, 288.0], [3290.0, -182.0, 244.0], [3424.0, -150.0, 270.0]])

# ── 벽 ────────────────────────────────────────────────────

# 뒷벽. 콘크리트를 부은 날이 달라서 토막마다 빛깔과 거푸집의 너비가 다르다
func _walls() -> void:
	_in("wall")
	for e in [[-30.0, 742.0, 0.98, 188.0, 31], [742.0, 1356.0, 0.90, 236.0, 32], [1356.0, 2064.0, 1.02, 172.0, 33], [2064.0, GAP.position.x, 0.91, 214.0, 34], [GAP.end.x, 3986.0, 0.97, 196.0, 35], [3986.0, WIDE + 30.0, 0.86, 240.0, 36]]:
		var gaps: Array = []
		if float(e[0]) < TEAR.x and float(e[1]) > TEAR.x:
			gaps.append(ruin.torn_wall(TEAR.x - 90.0, TEAR.x + 90.0, TEAR.y - 84.0, TEAR.y + 84.0, BACK, TEAR.x, TEAR.y, TEAR.z, {"thick": 22.0, "bars": 7, "skin": Hangar.raw_of(float(e[2]), float(e[3]), int(e[4]))}))
		var m: int = h.wall_with(float(e[0]), float(e[1]), CEIL, gy, BACK, Kit.M.CONCRETE, Hangar.raw_of(float(e[2]), float(e[3]), int(e[4])), gaps)
		k.masses[m]["sides"] = ""
		if float(e[1]) == GAP.position.x:
			k.face(m, "r", Vector3(GAP.position.x - 30.0, GAP.position.y, BACK - 40.0), Vector3(GAP.position.x, gy, BACK))
		if float(e[0]) == GAP.end.x:
			k.face(m, "l", Vector3(GAP.end.x, GAP.position.y, BACK - 40.0), Vector3(GAP.end.x + 30.0, gy, BACK))
	k.solid(Vector3(GAP.position.x, CEIL, BACK - 40.0), Vector3(GAP.end.x, GAP.position.y, BACK), Kit.M.CONCRETE, Hangar.raw_of(0.9, 214.0, 34), {"sides": "b"})
	h.cavity(Rect2(TEAR.x - 86.0, CEIL + 4.0, 172.0, TEAR.y + 80.0 - CEIL), BACK - 23.0, 6.0, G.LEAK)
	for x in [742.0, 1356.0, 2064.0, 3986.0]:      # 이어 부은 금
		k.block(Vector3(float(x) - 1.1, CEIL, BACK), Vector3(float(x) + 1.1, gy - 0.7, BACK + 0.5), Kit.M.PLAIN, {"tint": Hangar.DUSK * 0.6, "takes": false})

# 벽체를 세우다 만 자리 너머의 칸. 슬래브를 받친 동바리가 그대로 서 있고, 덮개를 씌운 키 큰 장비 넷이 줄지어 있다
func _inner() -> void:
	_in("deep")
	k.solid(Vector3(2680.0, gy - 0.3, DEEP), Vector3(4080.0, gy + 30.0, BACK + 6.0), Kit.M.FLOOR, {"tint": Hangar.RAW * 1.05, "b": Vector4(236.0, 0.12, 0.0, 0.0), "wear": 0.6, "r": 0.0}, {"sides": "t", "look": "floor", "with": ground})
	k.block(Vector3(2680.0, CEIL, DEEP - 40.0), Vector3(4080.0, gy, DEEP), Kit.M.CONCRETE, Hangar.raw_of(0.84, 262.0, 77))
	k.solid(Vector3(2680.0, CEIL, DEEP), Vector3(2740.0, gy, BACK - 40.0), Kit.M.CONCRETE, Hangar.raw_of(0.7, 200.0, 78), {"sides": "r"})
	k.solid(Vector3(3960.0, CEIL, DEEP), Vector3(4080.0, gy, BACK - 40.0), Kit.M.CONCRETE, Hangar.raw_of(0.7, 200.0, 79), {"sides": "l"})
	k.solid(Vector3(2680.0, CEIL - 20.0, DEEP), Vector3(4080.0, CEIL, VOID), Kit.M.CONCRETE, Hangar.raw_of(0.6, 1000.0, 80), {"sides": "b"})
	for e in [[2912.0, 98.0, 0.86], [3088.0, 92.0, 0.92], [3290.0, 104.0, 0.84], [3498.0, 96.0, 0.9]]:
		h.draped(float(e[0]), float(e[0]) + float(e[1]), gy - 236.0, gy - 0.7, DEEP + 62.0, DEEP + 146.0, 1, {"dim": float(e[2]), "tail": false, "flat": true})
	for e in [[2986.0, -486.0, 9.0], [3174.0, -610.0, -6.0], [3246.0, -470.0, 0.0], [3442.0, -560.0, 12.0], [3582.0, -500.0, 0.0]]:
		k.card(float(e[1]))
		h.strut(float(e[0]), CEIL + 0.7, gy - 0.7, float(e[1]), float(e[2]))
		k.uncard()
	_in("wall")
	h.studs([3066.0, 3124.0, 3212.0, 3268.0, 3392.0, 3452.0, 3494.0], GAP.position.y, gy - 0.7, BACK - 22.0)
	# 뼈대에 댄 석고판 두 장. 한 장은 붙였고 한 장은 기대만 놓았다
	k.card(BACK - 12.0)
	k.block(Vector3(3392.0, GAP.position.y + 6.0, BACK - 16.0), Vector3(3494.0, gy - 0.7, BACK - 12.0), Kit.M.PLAIN, {"tint": Color(0.215, 0.222, 0.226), "r": 0.4, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true, "seed": 83})
	k.uncard()

# ── 양 끝 ─────────────────────────────────────────────────

func _ends() -> void:
	_in("wall")
	# 왼쪽은 요원이 들어온 철문이 난 벽이다
	k.solid(Vector3(-420.0, CEIL, BACK), Vector3(0.0, gy, 6.0), Kit.M.CONCRETE, Hangar.raw_of(0.86, 150.0, 41), {"sides": "r", "hollow": true})
	h.side_door(0.0, gy, -214.0, -148.0, 1.0)
	# 오른쪽은 계단실이다. 뒷벽에서 게임 면까지 나온 덩어리에 문이 설 구멍만 내었다. 문과 계단참은 Devices.exit_door 가 짓는다
	var wide: float = WIDE + 420.0
	var hole := Rect2(DOOR - 34.0, gy - 162.0, 68.0, 162.0)
	k.mass(Vector3(STAIR, CEIL, BACK), Vector3(wide, gy, SHELL), {"sides": "l", "hollow": true})
	for e in [[STAIR, CEIL, hole.position.x, gy], [hole.end.x, CEIL, wide, gy], [hole.position.x - 6.0, CEIL, hole.end.x + 6.0, hole.position.y]]:      # 위의 것은 양옆과 조금 겹친다. 끝을 맞대면 둥근 모서리가 가는 줄로 보인다
		k.block(Vector3(float(e[0]), float(e[1]), BACK), Vector3(float(e[2]), float(e[3]), SHELL), Kit.M.CONCRETE, Hangar.raw_of(0.96, 156.0, 42))
	k.close()

# ── 단말이 선 칸 ──────────────────────────────────────────

func _cells() -> void:
	_in("near")
	for i in StageHiddenArchive.SPOTS.size():
		h.cell(StageHiddenArchive.SPOTS[i], 128.0, 334.0, gy - 0.7, BACK, -76.0, 0.86, 210 + 20 * i)
	var dev: RefCounted = Devices.new(k)
	dev.group = G.TERM
	dev.shut = {"zone": "go", "sprite": "leaf", "group": G.DOOR}
	dev.base = ground
	placed = dev.place(map, NAME)

# ── 덮개를 씌운 장비 ───────────────────────────────────────

func _covers() -> void:
	_in("near")
	for e in COVERED:
		h.draped(float(e[0]), float(e[0]) + float(e[1]), gy - float(e[2]), gy - 0.7, float(e[4]), float(e[5]), int(e[3]), {"tint": Color(0.094, 0.106, 0.142) if int(e[6]) == 1 else Hangar.DUST})

# ── 공사하던 자리 ──────────────────────────────────────────

func _works() -> void:
	_in("near")
	# 둘째 구멍 곁의 비계. 위층의 배선을 끌어 내리던 자리다
	s.scaffold(2362.0, 2534.0, gy - 0.7, [[322.0, 2362.0, 2534.0], [462.0, 2362.0, 2534.0]], BACK + 4.0, -196.0, {"lip": false, "tint": Hangar.NAVY * 1.5, "posts": [2378.0, 2442.0, 2518.0]})
	# 셋째 구멍에 걸친 사다리. 발은 앞으로 나와 있고 머리는 뜯긴 끝에 기댔다
	var a := Vector3(3524.0, 118.0, TORN - 4.0)
	var b := Vector3(3524.0, gy - 0.7, -146.0)
	k.slope(3508.0, 3540.0, [[a.y, a.z], [b.y, b.z]])
	k.put(Kit.S.LADDER, (a + b) * 0.5, Vector3(12.0, (b - a).length() * 0.5, 1.9), Kit.M.PAINT, {"rot": Vector3(rad_to_deg(atan2(b.z - a.z, b.y - a.y)), 0.0, 0.0), "tint": Hangar.ZINCED * 1.1, "wear": 0.4, "a": Vector4(13.0, 1.4, 1.1, 0.0), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.unfold()
	# 떼지 않은 거푸집
	_in("wall")
	h.forms([3966.0, 4048.0, STAIR - 10.0], 262.0, gy, BACK, [306.0, 404.0, 520.0])
	# 묶어 둔 철근. 바닥에 눕혀 놓아 발에 걸릴 높이가 아니다
	_in("near")
	k.card(-104.0)
	var d: RandomNumberGenerator = h.dice(Vector3(3960.0, gy, -100.0))
	for i in 9:
		var y: float = gy - 1.8 - (3.0 if i > 5 else 0.0)
		var x0: float = 3700.0 + d.randf_range(-22.0, 22.0)
		h.rod(Vector3(x0, y, -118.0 + 4.0 * float(i % 6)), Vector3(x0 + d.randf_range(286.0, 330.0), y, -118.0 + 4.0 * float(i % 6)), 1.5, Color(0.120, 0.070, 0.044), Kit.M.RUST)
	k.uncard()

# ── 주인 없는 작업등 ───────────────────────────────────────

func _lamp() -> void:
	_in("near")
	var was: int = k._p.size()
	h.flood(HEAD, gy - 0.7, Vector3(0.90, -0.05, 0.42), Vector3(28.0, 34.0, 18.0), Color(1.0, 0.86, 0.60), 9.0)
	var aim: Vector3 = (Vector3(1020.0, 436.0, -196.0) - HEAD).normalized()      # 빛은 벽 쪽으로 조금 비껴 간다
	var wide: Vector3 = Vector3.UP.cross(aim).normalized()
	k.rect_light(HEAD + Vector3(9.0, 0.0, 3.0), wide * 6.6, aim.cross(wide) * 4.5, aim, WARM, 1950.0, 12.0, 86.0, G.WORK)
	s._ground_cable(Vector3(HEAD.x + 4.0, gy - 1.7, HEAD.z + 9.0), Vector3(388.0, gy - 1.7, -150.0), 1.1)
	h.settle(was)
	# 전선을 감은 틀. 작업등의 전선이 여기서 나와 벽의 배전함으로 간다
	k.card(-150.0)
	for z in [-160.0, -144.0]:
		h.disc(Vector3(372.0, gy - 18.0, float(z)), 16.0, 1.3, Kit.M.PLAIN, {"tint": Hangar.NAVY * 1.5, "takes": false})
	h.disc(Vector3(372.0, gy - 18.0, -152.0), 11.0, 7.0, Kit.M.RUBBER, {"tint": Hangar.DUSK})
	k.block(Vector3(352.0, gy - 3.0, -164.0), Vector3(392.0, gy - 0.7, -140.0), Kit.M.PLAIN, {"tint": Hangar.NAVY * 1.2, "takes": false})
	k.uncard()
	# 앉아 있던 나무 상자와, 그 위에 두고 간 보온병
	k.solid(Vector3(548.0, gy - 31.0, -176.0), Vector3(592.0, gy - 0.7, -142.0), Kit.M.BOARD, {"tint": Color(0.130, 0.098, 0.062), "wear": 0.5, "r": 0.6, "seed": 91}, {"sides": "lrt"})
	k.card(-156.0)
	h.post(561.0, gy - 47.0, gy - 31.4, -158.0, 3.4, Hangar.SLATE * 1.5, Kit.M.PAINT, {"wear": 0.3})
	h.post(561.0, gy - 52.0, gy - 47.0, -158.0, 2.9, Hangar.NAVY * 1.4, Kit.M.PLAIN)
	k.uncard()

# 구멍에서 단말로 내려오는 다발. 벽의 받침쇠에 걸려 처지며 간다
func _feeds() -> void:
	_in("wall")
	for e in [[1240.0, 1370.0, 243.0, 1466.0], [2312.0, 2486.0, 239.0, 2664.0]]:
		k.card(BACK + 20.0)
		for j in 3:
			var r: float = [4.6, 2.8, 3.6][j]
			var tint: Color = [Hangar.DUSK * 1.2, Hangar.SLATE * 0.62, Hangar.NAVY * 1.2][j]
			var hook := Vector3(float(e[1]) + [0.0, 9.0, -7.0][j], float(e[2]) + [0.0, 5.0, 3.0][j], BACK + 16.0)
			p.sag(Vector3(float(e[0]) - 17.0 * float(j), LID + 20.0, BACK + 16.0), hook, [5.0, 44.0, 22.0][j], r, tint)
			p.sag(hook, Vector3(float(e[3]) + 29.0 * float(j), 311.0, BACK + 16.0), [22.0, 5.0, 40.0][j], r, tint)
		k.block(Vector3(float(e[1]) - 13.0, float(e[2]) + 3.0, BACK), Vector3(float(e[1]) + 15.0, float(e[2]) + 9.0, BACK + 25.0), Kit.M.PLAIN, {"tint": Hangar.NAVY * 1.7, "r": 0.6, "takes": false})
		k.block(Vector3(float(e[1]) - 13.0, float(e[2]) - 9.0, BACK + 22.0), Vector3(float(e[1]) - 9.0, float(e[2]) + 9.0, BACK + 25.0), Kit.M.PLAIN, {"tint": Hangar.NAVY * 1.7, "r": 0.6, "takes": false})
		k.uncard()
	# 벽 틈에서 끌려 나와 늘어진 두 가닥
	k.card(BACK + 8.0)
	p.sag(Vector3(TEAR.x - 24.0, TEAR.y + 26.0, BACK + 4.0), Vector3(TEAR.x + 17.0, TEAR.y + 31.0, BACK + 4.0), 74.0, 2.6, Hangar.DUSK * 1.3)
	p.sag(Vector3(TEAR.x + 2.0, TEAR.y + 30.0, BACK + 5.0), Vector3(TEAR.x + 31.0, TEAR.y + 20.0, BACK + 5.0), 47.0, 2.0, Hangar.SLATE * 0.6)
	k.uncard()
	# 칸 속으로 들어와 단말의 등 뒤로 내려간다
	_in("near")
	for x in StageHiddenArchive.SPOTS:
		k.card(-118.0)
		for j in 4:
			p.sag(Vector3(float(x) - 26.0 + 16.0 * float(j), 335.0, -118.0), Vector3(float(x) - 20.0 + 12.0 * float(j), 470.0, -118.0), 3.0, 3.0 + 0.7 * float(j % 2), Hangar.DUSK * (1.2 + 0.2 * float(j % 3)))
			h.rod(Vector3(float(x) - 20.0 + 12.0 * float(j), 468.0, -118.0), Vector3(float(x) - 20.0 + 12.0 * float(j), gy - 1.0, -118.0), 3.0 + 0.7 * float(j % 2), Hangar.DUSK * (1.2 + 0.2 * float(j % 3)), Kit.M.RUBBER)
		k.uncard()

# 벽을 따라간 전선관과 시공 표시. 오른쪽으로 갈수록 늘어난다
func _marks() -> void:
	_in("wall")
	for e in [[1804.0, 3052.0, 300.0], [2480.0, 3052.0, 316.0], [3506.0, 3982.0, 276.0], [3506.0, 3982.0, 292.0]]:
		p.conduit(Vector3(float(e[0]), float(e[2]), BACK + 5.0), Vector3(float(e[1]), float(e[2]), BACK + 5.0), 2.6, Hangar.ZINCED * 1.1)
	h.chalked(430.0, 402.0, BACK, 58.0, [])
	h.chalked(1958.0, 340.0, BACK, 74.0, [Vector2(38.0, -20.0), Vector2(-52.0, 24.0)])
	h.chalked(2936.0, 352.0, BACK, 66.0, [Vector2(-30.0, 24.0), Vector2(20.0, 32.0), Vector2(50.0, 22.0)])
	h.chalked(3812.0, 344.0, BACK, 82.0, [Vector2(-60.0, 26.0), Vector2(-14.0, 38.0), Vector2(26.0, 26.0), Vector2(62.0, 40.0)])
	for e in [[300.0, 470.0, 90.0, 60.0, 0.6], [1660.0, 520.0, 70.0, 76.0, 0.7], [2010.0, 440.0, 46.0, 120.0, 0.6], [3900.0, 480.0, 80.0, 90.0, 0.7]]:      # 배어 나온 물 자국
		k.mark(Kit.K.DAMP, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.050, 0.052, 0.056), float(e[4]))

# ── 빛 ────────────────────────────────────────────────────

func _lights() -> void:
	# 작업등에서 오른쪽으로 멀리 가는 빛. 장비들의 왼쪽 면을 차례로 스친다
	k.rect_light(HEAD + Vector3(12.0, 5.0, 0.0), Vector3(0.0, 0.0, 6.0), Vector3(0.0, 5.0, 0.0), Vector3(1.0, 0.02, 0.0), WARM, 6500.0, 5.0, 15.0, G.WORK)
	_in("low")
	for i in HOLES.size():
		var e: Vector2 = HOLES[i]
		var mid: float = (e.x + e.y) * 0.5
		var half: float = (e.y - e.x) * 0.5
		k.kind = Kit.LENS
		for q in [[-0.44, -186.0], [0.22, -132.0]]:      # 위층 바닥의 구멍 뚫린 판. 그 너머의 불빛이 샌다
			var at := Vector3(mid + half * float(q[0]), RAISE, float(q[1]))
			k.solid(at, at + Vector3(44.0, 2.0, 44.0), Kit.M.LAMP, {"tint": Hangar.LIT, "b": Vector4(3.6, 0.0, 0.0, 0.0), "r": 0.1}, {"sides": "b"})
		k.kind = Kit.SOLID
		var power: float = [15.0, 27.0, 22.0][i]
		k.rect_light(Vector3(mid, RAISE + 6.0, -150.0), Vector3(half * 0.62, 0.0, 0.0), Vector3(0.0, 0.0, 74.0), Vector3(0.0, 1.0, 0.0), Hangar.ICE, power, 7.0, 19.0, G.LEAK)
		k.rect_light(Vector3(mid, RAISE + 6.0, -150.0), Vector3(half * 0.62, 0.0, 0.0), Vector3(0.0, 0.0, 74.0), Vector3(0.0, 1.0, 0.0), Hangar.ICE, power * 0.10, 60.0, 88.0, G.LEAK)
	_in("near")
	# 첫 단말의 화면이 내는 빛. 들어올 때부터 켜져 있어서 함께 굽는다. 앞의 바닥에 떨어진 것과, 거기서 되비쳐 칸의 기둥을 밑에서 물들이는 것 둘이다
	var lit: float = StageHiddenArchive.SPOTS[0]
	k.rect_light(Vector3(lit, 452.0, 8.0), Vector3(34.0, 0.0, 0.0), Vector3(0.0, 40.0, 0.0), Vector3(0.0, 0.34, 1.0), CYAN, 3.6, 60.0, 89.0, G.TERM)
	k.rect_light(Vector3(lit, gy - 3.0, 4.0), Vector3(120.0, 0.0, 0.0), Vector3(0.0, 0.0, 9.0), Vector3(0.0, -1.0, -0.8), CYAN, 0.34, 60.0, 88.0, G.TERM)
	for i in CORES.size():      # 천장에 뚫어 둔 둥근 구멍
		var c: Vector3 = CORES[i]
		k.zone = "wall"
		k.card(c.y)
		k.put(Kit.S.TUBE, Vector3(c.x, CEIL + 2.0, c.y), Vector3(c.z + 5.0, 3.0, c.z + 5.0), Kit.M.STEEL, {"tint": Hangar.NAVY * 1.6, "a": Vector4(5.0, 0.0, 0.0, 0.0)})
		k.kind = Kit.LENS
		k.put(Kit.S.CYL, Vector3(c.x, CEIL + 0.8, c.y), Vector3(c.z, 0.5, c.z), Kit.M.LAMP, {"tint": Hangar.LIT, "b": Vector4(3.0, 0.0, 0.0, 0.0)})
		k.kind = Kit.SOLID
		k.uncard()
		k.rect_light(Vector3(c.x, CEIL + 5.0, c.y), Vector3(c.z * 0.8, 0.0, 0.0), Vector3(0.0, 0.0, c.z * 0.8), Vector3(0.05, 1.0, 0.02), Hangar.ICE, 620.0, 3.0, 8.5, G.CORE)
		k.rect_light(Vector3(c.x, CEIL + 5.0, c.y), Vector3(c.z * 0.8, 0.0, 0.0), Vector3(0.0, 0.0, c.z * 0.8), Vector3(0.05, 1.0, 0.02), Hangar.ICE, 46.0, 40.0, 84.0, G.FILL)
	# 안쪽 칸의 천장 틈으로 드는 빛
	k.rect_light(Vector3(3250.0, CEIL + 3.0, -660.0), Vector3(210.0, 0.0, 0.0), Vector3(0.0, 0.0, 56.0), Vector3(0.05, 1.0, -0.26), Hangar.ICE, 3.4, 40.0, 78.0, G.INNER)
	h.fill(-200.0, WIDE + 200.0, 240.0, 0.30, {"group": G.FILL, "col": Color(0.96, 1.0, 1.12)})
	for i in 11:      # 천장에서 되비친 빛. 덮개의 윗면과 바닥을 옅게 밝힌다. 양 끝의 벽에 바싹 붙이면 벽의 위쪽에 흰 점이 튄다
		var half: float = 180.0 if i < 10 else 66.0      # 마지막 것은 계단실의 벽 앞에서 끝난다
		k.rect_light(Vector3(250.0 + 390.0 * float(i) if i < 10 else 4024.0, CEIL + 9.0, -140.0), Vector3(half, 0.0, 0.0), Vector3(0.0, 0.0, 100.0), Vector3(0.0, 1.0, -0.1), Color(0.96, 1.0, 1.14), 0.16, 60.0, 88.0, G.FILL)

	# 문에만 드는 옅은 빛. 문은 늘 화면의 오른쪽에 있어서 오른쪽 문틀의 안쪽 면이 보이는데, 거기가 새까마면 문이 조금 열린 것처럼 보인다
	k.rect_light(Vector3(DOOR - 230.0, gy - 200.0, 130.0), Vector3(20.0, 0.0, 12.0), Vector3(0.0, 20.0, 0.0), Vector3(256.0, 120.0, -150.0).normalized(), Color(0.96, 1.0, 1.12), 22.0, 4.0, 15.0, G.FILL)

# ── 바닥 밑 ───────────────────────────────────────────────

func _under() -> void:
	h.shored(map, G.LOW, G.FILL,
		[[-20.0, 96.0], [382.0, 118.0], [866.0, 104.0], [1150.0, 122.0], [1702.0, 98.0], [2094.0, 126.0], [2560.0, 104.0], [3018.0, 120.0], [3300.0, 96.0], [3846.0, 122.0], [4214.0, 108.0]],
		[[196.0, 88.0], [640.0, 96.0], [1420.0, 90.0], [1920.0, 84.0], [2342.0, 98.0], [2806.0, 90.0], [3568.0, 92.0], [4060.0, 86.0]],
		{"leaks": [[330.0, 1.6], [1060.0, 2.4], [2210.0, 2.2], [3360.0, 2.6]]})
