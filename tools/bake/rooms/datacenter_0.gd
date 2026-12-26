extends RefCounted

# 데이터 센터(3막). 둥근 서버 홀을 안에서 본 모습이다. 랙이 다섯 층으로 원을 그리며 서 있고, 천장의 둥근 광창 아래로 광섬유 줄기가 내려온다.
# 줄기는 층마다 가지를 내어 랙 위의 케이블 받침으로 간다. 발판은 철골 기둥 둘과 천장에서 내린 봉에 나눠 매달려 있다.
#
# 이 방의 빛은 천장의 광창 하나다. 가운데 줄기와 그 둘레의 바닥이 가장 밝고 양끝으로 갈수록 어두워진다. 랙 사이의 통로 한 곳에만 먼 랙실의 불빛이 남아 있다.
# 양끝 벽의 셔터는 적을 다 정리할 때까지 내려와 있고, 문틀을 두른 등이 붉다. 다 정리하면 등이 초록으로 바뀌고 셔터가 올라간다(BakedRoom.bolt).
#
# 카메라가 움직이지 않는 방이라 눈이 하나뿐이다. 그래서 뒤의 둥근 벽과 줄기를 저마다 그림 한 장에 담아도 원근이 어긋나지 않는다.
# 그림을 놓는 깊이(PLANE_…)는 그리는 차례를 정할 뿐이고, 물건의 진짜 깊이는 도형이 갖고 있다.
#     python tools/bake/bake.py shoot datacenter_0 --res 0.5 --spp 0.3
#     python tools/bake/bake.py view datacenter_0 <그림.jpg> --cam "960,450,0.6667"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const DataParts: GDScript = preload("res://tools/bake/parts/Data.gd")

const ROOM: String = "datacenter_0"
const LEFT: float = -260.0          # 짓는 양 끝
const RIGHT: float = 2180.0
const GROUND: float = 820.0
const EDGE: float = 9.0             # 바닥 앞 끝이 게임 면보다 나온 길이
const TOP: float = -64.0            # 천장의 아랫면
const CUT: float = -24.0            # 여기보다 앞의 바닥과 천장은 따로 굽는다
const WALL_L: float = 20.0          # 양끝 기둥벽의 안쪽 면. 포탑이 여기에 붙는다
const WALL_R: float = 1900.0

# 둥근 벽. 위에서 보면 앞이 열린 반 타원이다
const CX: float = 960.0
const WIDE: float = 972.0           # 가로 반지름
const DEEP: float = 430.0           # 깊이 반지름
const FRONT: float = -70.0          # 타원의 가운데가 놓인 깊이
const UNIT: float = 76.0            # 랙 네 대의 너비
const TIERS: Array = [820.0, 640.0, 460.0, 280.0, 100.0]      # 층마다 밟는 바닥의 높이
const TALL: float = 118.0           # 랙의 키
const AISLE: Array = [-6, -7]       # 통로가 난 자리(가운데에서 왼쪽으로 여섯째와 일곱째)
const FLOOR_AT: int = 2             # 통로가 난 층. 눈높이에 가까워 끝까지 들여다보이고, 발판 사이의 빈 데에 놓인다

# 가운데 줄기
const AXIS := Vector3(960.0, 0.0, -250.0)
const GLASS: float = 200.0          # 광창의 반지름
const RINGS: Array = [128.0, 312.0, 496.0]      # 줄기를 묶는 테의 높이

const PLANE_BACK: float = -300.0
const PLANE_LIT: float = -298.0
const PLANE_WIRE: float = -290.0
const PLANE_GLOW: float = -45.0      # 광창과 통로 끝의 빛. -90 보다 뒤에 놓으면 게임이 배경과 함께 가라앉혀 종이처럼 보인다
const PLANE_STEM: float = -44.0      # 줄기에서 가운데 발판의 뒤 끝보다 위에 보이는 데. 광창의 앞을 지나므로 광창보다 나중에 그린다
const PART: float = 600.0            # 거기까지의 높이. 이 자리는 가운데 발판의 뒤 끝에 가린다

# 양끝 벽의 셔터
const GATE := Vector2(-176.0, -30.0)      # 문이 난 데의 뒤 끝과 앞 끝(깊이)
const GATE_Y: float = 700.0               # 문의 위 끝
const RISE: float = 116.0                 # 풀렸을 때 셔터가 올라가는 높이. 아래 끝이 문 위에 조금 남는다
const RED := Color(1.0, 0.085, 0.050)     # 잠겼을 때와 풀렸을 때 문틀을 두르는 등
const GREEN := Color(0.10, 0.86, 0.30)

# 빛 묶음(비트)
enum G { KEY = 1, SPOT = 2, FILL = 8, LOW = 32, LANE = 64, LOCK = 128, OPEN = 256 }

var k: RefCounted = null
var p: RefCounted = null
var w: RefCounted = null
var map: Dictionary = MapData.room("route_datacenter", 0)
var D: Array[Vector3] = []          # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var units: Array = []               # 랙 한 묶음마다 [각도, 몇째 자리]

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF & ~(G.LOW | G.OPEN), "fog_lights": 0,
		"again": {"x": [LEFT, RIGHT], "lights": G.OPEN, "off": G.LOCK},      # 문이 풀린 모습
		"fog": 0.00036, "fog_g": 0.42, "amb": Vector4(0.0030, 0.0036, 0.0054, 0.026),
		"fog_tint": Vector4(0.74, 0.84, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 1.25, "spp": 72, "far": 9000.0},
		"lane": {"scale": 1.3, "spp": 72, "far": 9000.0},
		"lit": {"scale": 1.3, "spp": 72, "far": 9000.0},
		"go": {"scale": 1.3, "spp": 72, "far": 9000.0, "lights": 0xFFFF & ~(G.LOW | G.LOCK), "lit": true},      # 문이 풀렸을 때 켜지는 등의 유리
		"wire": {"scale": 1.4, "spp": 80, "far": 9000.0},
		"near": {"scale": 1.3, "spp": 72},
		"low": {"scale": 1.0, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}

func beams() -> Array:
	return [
		{"name": "key", "from": Vector3(CX, TOP + 4.0, AXIS.z), "to": Vector3(CX, GROUND, AXIS.z), "wide": 15.0, "fog_lights": G.SPOT, "fog": 0.0016, "behind": -480.0, "stop": -520.0, "near": -110.0, "soft": [30.0, 40.0, 60.0], "order": [[-112.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 10.0, EDGE],
		"gates": [0.45, 0.9], "bulbs": {"x": [WALL_L, WALL_R], "from": LEFT - 100.0, "ramp": 1.0, "reach": 300.0},
		"moves": [{"sprite": "gate", "at": [CX, GROUND], "lift": [0.0, -RISE]}]}

func spots() -> Dictionary:
	return {"gate": {"at": [CX, GROUND], "moves": [[0.0, 0.0], [0.0, -RISE * 0.5], [0.0, -RISE]]}}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	w = DataParts.new(kit)
	D = w.decks(map)
	_count()
	k.zone = "near"
	_shell()
	_drum()
	_aisle()
	_window()
	_stem()
	k.zone = "near"
	_towers()
	_steps()
	var dev: RefCounted = Devices.new(k)
	placed = dev.place(map, ROOM)
	_lights()

# ── 둥근 벽의 자리 ──────────────────────────────────────────

# 가운데에서 양쪽으로 랙 네 대의 너비만큼씩 나아가며 자리를 잡는다
func _count() -> void:
	units.append([0.0, 0])
	for side in [-1, 1]:
		var a: float = 0.0
		for i in range(1, 30):
			a += UNIT / Vector2(WIDE * cos(a), DEEP * sin(a)).length()
			if a > 1.22:
				break
			units.append([a * float(side), i * int(side)])

# 벽에서 안쪽으로 off 만큼 들어온 자리
func _rim(a: float, off: float, y: float) -> Vector3:
	return Vector3(CX + (WIDE - off) * sin(a), y, FRONT - (DEEP - off) * cos(a))

# 벽을 따라 돌려 세운 상자의 방향. x 는 벽을 따라, z 는 방의 안쪽으로 향한다
func _turn(a: float) -> Quaternion:
	var t: Vector3 = Vector3(WIDE * cos(a), 0.0, DEEP * sin(a)).normalized()
	return Basis(t, Vector3.UP, Vector3(-t.z, 0.0, t.x)).get_rotation_quaternion()

func _slab(a: float, off: float, y: float, half: Vector3, tint: Color, o: Dictionary = {}) -> void:
	var opt: Dictionary = w.flat(tint)
	opt.merge(o, true)
	opt["quat"] = _turn(a)
	k.put(Kit.S.BOX, _rim(a, off, y), half, Kit.M.PLAIN, opt)

# ── 방의 껍데기 ─────────────────────────────────────────────

func _shell() -> void:
	w.data_floor(LEFT, RIGHT, GROUND, CUT, EDGE, [[LEFT, RIGHT, 34.0, EDGE - 14.0, 8, 8], [LEFT, RIGHT, 53.0, EDGE - 34.0, 9, 9]])
	w.bed(LEFT, RIGHT, GROUND + 58.0, GROUND + 330.0, CUT, EDGE)
	w.ceiling(LEFT, RIGHT, TOP, CUT + 30.0, EDGE)
	var skin_: Dictionary = {"tint": DataParts.SHELL * 0.62, "r": 0.0, "takes": true, "b": Vector4(0.0, 0.6, 0.0, 0.0)}
	for e in [[LEFT, WALL_L, "r"], [WALL_R, RIGHT, "l"]]:      # 문의 위와 뒤와 앞
		for b in [[TOP, GATE_Y, -210.0, -6.0], [GATE_Y, GROUND, -210.0, GATE.x], [GATE_Y, GROUND, GATE.y, -6.0]]:
			k.solid(Vector3(float(e[0]), float(b[0]), float(b[2])), Vector3(float(e[1]), float(b[1]), float(b[3])), Kit.M.PLAIN, skin_, {"sides": str(e[2])})
	# 포탑을 다는 철판
	k.solid(Vector3(WALL_L, 508.0, -52.0), Vector3(WALL_L + 5.0, 592.0, -8.0), Kit.M.PAINT, {"tint": DataParts.CAB * 1.9, "wear": 0.3, "r": 0.6}, {"sides": "r"})
	k.solid(Vector3(WALL_R - 5.0, 508.0, -52.0), Vector3(WALL_R, 592.0, -8.0), Kit.M.PAINT, {"tint": DataParts.CAB * 1.9, "wear": 0.3, "r": 0.6}, {"sides": "l"})
	_gate(WALL_L, 1.0)
	_gate(WALL_R, -1.0)

# 양끝 벽의 셔터. VEIL 이 "문이 잠겼습니다"라고 말하는 그 문이다. 왼쪽은 들어온 문이고 오른쪽은 경비를 다 정리하면 나갈 문이다.
# 문틀을 두른 등은 두 벌이다. 붉은 띠는 제 몸이 빛나지 않고 앞에 놓인 등(LOCK)이 비춰서 밝으므로, 문이 풀린 모습에서는 그 등과 함께 꺼진다.
# 초록 띠는 문이 풀린 모습에만 있고 붉은 띠의 바로 앞에 겹친다.
func _gate(x: float, dir: float) -> void:
	var side: String = "r" if dir > 0.0 else "l"
	# 셔터. 벽 속의 홈을 타고 오르내린다
	k.sprite = "gate"
	k.kind = Kit.MOVER
	k.mass(_near(x, dir, -12.0, -6.0, GATE_Y - 4.0, GATE.x + 0.4), _far(x, dir, -12.0, -6.0, GROUND, GATE.y + 3.0), {"sides": side, "tol": 5.0})
	k.block(_near(x, dir, -12.0, -8.4, GATE_Y - 4.0, GATE.x + 0.4), _far(x, dir, -12.0, -8.4, GROUND, GATE.y + 3.0), Kit.M.PLAIN, w.black())
	var y: float = GATE_Y - 4.0
	while y < GROUND - 16.0:
		k.block(_near(x, dir, -9.0, -6.6, y, GATE.x + 0.4), _far(x, dir, -9.0, -6.6, y + 8.4, GATE.y + 3.0), Kit.M.PAINT, {"tint": DataParts.CAB * 2.3, "wear": 0.12, "r": 0.5})
		y += 10.0
	k.block(_near(x, dir, -9.0, -6.0, GROUND - 14.0, GATE.x + 0.4), _far(x, dir, -9.0, -6.0, GROUND - 3.0, GATE.y + 3.0), Kit.M.PAINT, {"tint": Devices.SAFETY * 0.55, "wear": 0.2, "r": 0.5, "takes": true})
	k.mark(Kit.K.HAZARD, Vector3(x - 6.0 * dir, GROUND - 8.5, (GATE.x + GATE.y) * 0.5), Vector2((GATE.y - GATE.x) * 0.5 + 4.0, 6.0), Kit.F.SIDE, Devices.INK, 1.0, Vector4(16.0, 1.0, 0.0, 0.0))
	k.block(_near(x, dir, -9.0, -6.4, GROUND - 3.0, GATE.x + 0.4), _far(x, dir, -9.0, -6.4, GROUND, GATE.y + 3.0), Kit.M.PLAIN, w.black())
	k.close()
	k.sprite = ""
	k.kind = Kit.SOLID
	# 문틀을 두른 등
	for e in [[GATE_Y - 5.0, GROUND - 2.0, GATE.x - 6.0, GATE.x - 2.0], [GATE_Y - 5.0, GROUND - 2.0, GATE.y + 2.0, GATE.y + 6.0], [GATE_Y - 5.0, GATE_Y - 1.4, GATE.x - 6.0, GATE.y + 6.0]]:
		var lo := Vector2(float(e[0]), float(e[2]))      # 높이와 깊이
		var hi := Vector2(float(e[1]), float(e[3]))
		k.zone = "lit"
		k.card(hi.y)
		k.block(_near(x, dir, 0.0, 2.0, lo.x, lo.y), _far(x, dir, 0.0, 2.0, hi.x, hi.y), Kit.M.PLAIN, {"tint": Color(0.90, 0.16, 0.12), "r": 0.6, "takes": false, "b": Vector4.ZERO})
		k.uncard()
		k.zone = "go"
		k.kind = Kit.MOVER      # 잠긴 모습의 바닥에 비치지 않게 한다
		k.card(hi.y + 0.5)
		k.block(_near(x, dir, 0.0, 2.6, lo.x - 0.3, lo.y - 0.3), _far(x, dir, 0.0, 2.6, hi.x + 0.3, hi.y + 0.3), Kit.M.GLOW, {"tint": GREEN, "b": Vector4(0.62, 0.0, 0.0, 0.0), "takes": false})
		k.uncard()
		k.kind = Kit.SOLID
		k.zone = "near"
		var mid: Vector2 = (lo + hi) * 0.5
		var half: Vector2 = (hi - lo) * 0.5
		k.rect_light(Vector3(x + 7.0 * dir, mid.x, mid.y), Vector3(0.0, half.x, 0.0), Vector3(0.0, 0.0, half.y), Vector3(-dir, 0.0, 0.0), RED, 2.6, 70.0, 89.0, G.LOCK)
		k.rect_light(Vector3(x + 7.0 * dir, mid.x, mid.y), Vector3(0.0, half.x, 0.0), Vector3(0.0, 0.0, half.y), Vector3(-dir, 0.0, 0.0), GREEN, 1.6, 70.0, 89.0, G.OPEN)
	# 문 위의 띠가 문 앞의 바닥에 던지는 빛
	for e in [[RED, 22.0, G.LOCK], [GREEN, 15.0, G.OPEN]]:
		k.rect_light(Vector3(x + 9.0 * dir, GATE_Y - 3.0, (GATE.x + GATE.y) * 0.5), Vector3(0.0, 0.0, (GATE.y - GATE.x) * 0.5), Vector3(2.0, 0.0, 0.0), Vector3(0.50 * dir, 0.87, 0.0).normalized(), e[0], float(e[1]), 40.0, 86.0, int(e[2]))
	# 셔터 너머의 복도. 문이 풀린 모습에서만 불이 들어온다
	k.rect_light(Vector3(x - 70.0 * dir, GATE_Y + 6.0, (GATE.x + GATE.y) * 0.5), Vector3(44.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, 1.0, 0.0), DataParts.ICE, 5.0, 60.0, 88.0, G.OPEN)
	k.rect_light(Vector3(x - 14.0 * dir, GATE_Y + 8.0, (GATE.x + GATE.y) * 0.5), Vector3(0.0, 0.0, 60.0), Vector3(3.0, 0.0, 0.0), Vector3(0.70 * dir, 0.71, 0.0).normalized(), DataParts.ICE, 26.0, 40.0, 84.0, G.OPEN)

# 벽 x 에서 방의 안쪽으로 a 부터 b 까지 나온 상자의 두 모서리
func _near(x: float, dir: float, a: float, b: float, y: float, z: float) -> Vector3:
	return Vector3(minf(x + a * dir, x + b * dir), y, z)

func _far(x: float, dir: float, a: float, b: float, y: float, z: float) -> Vector3:
	return Vector3(maxf(x + a * dir, x + b * dir), y, z)

# ── 층층이 원을 그린 랙 ───────────────────────────────────────

func _drum() -> void:
	var d: RandomNumberGenerator = w.dice(Vector3(WIDE, DEEP, UNIT))
	k.zone = "mid"
	k.card(PLANE_BACK)
	k.block(Vector3(LEFT, GROUND, -560.0), Vector3(RIGHT, GROUND + 7.0, CUT - 2.0), Kit.M.TILE, {"tint": Color(0.168, 0.190, 0.242), "b": Vector4(38.0, 38.0, 0.30, -0.5), "r": 0.0, "takes": true, "seed": 71})
	k.block(Vector3(LEFT, TOP - 30.0, -560.0), Vector3(RIGHT, TOP, CUT + 28.0), Kit.M.PLAIN, {"tint": DataParts.SHELL * 0.55, "r": 0.0, "takes": true, "b": Vector4(0.0, 0.6, 0.0, 0.0)})
	for u in units:
		var a: float = float(u[0])
		var hall: bool = AISLE.has(int(u[1]))
		var h: float = UNIT * 0.5
		var sill: float = float(TIERS[FLOOR_AT])
		for e in ([[TOP - 20.0, sill - TALL], [sill, GROUND + 4.0]] if hall else [[TOP - 20.0, GROUND + 4.0]]):
			_slab(a, -6.0, (float(e[0]) + float(e[1])) * 0.5, Vector3(h + 3.0, (float(e[1]) - float(e[0])) * 0.5, 6.0), DataParts.SHELL * 0.40)
		for t in TIERS.size():
			var y: float = float(TIERS[t])
			var tone: float = 2.0 * d.randf_range(0.88, 1.12)
			var gone: bool = d.randf() < 0.07
			if not (hall and t == FLOOR_AT):
				if gone:      # 랙을 뺀 빈자리
					_slab(a, 4.0, y - TALL * 0.5, Vector3(h - 1.0, TALL * 0.5, 4.0), DataParts.CAB * 0.7)
				else:
					_slab(a, 17.0, y - TALL * 0.5, Vector3(h - 0.8, TALL * 0.5 - 1.0, 15.0), DataParts.CAB * tone)
					_slab(a, 32.4, y - TALL * 0.5, Vector3(1.0, TALL * 0.5 - 3.0, 0.8), DataParts.CAB * tone * 0.7)
					_slab(a, 32.4, y - TALL * 0.62, Vector3(h - 3.0, 1.0, 0.8), DataParts.CAB * tone * 0.7)
			_slab(a, 22.0, y - TALL - 15.0, Vector3(h + 2.0, 5.0, 11.0), DataParts.CORD * 1.6)      # 랙 위의 케이블 받침
			if t == 0:
				continue
			_slab(a, 38.0, y + 6.0, Vector3(h + 4.0, 6.0, 40.0), DataParts.CAB * 1.3)      # 층의 바닥과 앞 테
			_slab(a, 78.0, y + 7.0, Vector3(h + 1.0, 9.0, 2.0), DataParts.CAB * 3.0)
			var q: Vector3 = _rim(a, 76.0, 0.0)
			_slab(a, 76.0, y - 33.0, Vector3(h, 1.1, 1.1), DataParts.CAB * 1.7)      # 난간
			k.block(Vector3(q.x - 1.0, y - 33.0, q.z - 1.0), Vector3(q.x + 1.0, y, q.z + 1.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.7))
	for side in [-1.0, 1.0]:      # 둥근 벽이 양끝의 벽과 만나는 데의 기둥
		var x: float = WALL_L if float(side) < 0.0 else WALL_R
		k.block(Vector3(x - 60.0, TOP, -262.0), Vector3(x + 60.0, GROUND, -211.0), Kit.M.PLAIN, w.flat(DataParts.SHELL * 0.5))
	k.uncard()
	# 켜진 랙의 표시등
	k.zone = "lit"
	k.card(PLANE_LIT)
	for u in units:
		for t in TIERS.size():
			if absf(float(u[0])) > 1.15 or d.randf() > 0.36 or (AISLE.has(int(u[1])) and t == FLOOR_AT):
				continue
			var a: float = float(u[0])
			var at: Vector3 = _rim(a, 33.6, float(TIERS[t]) - TALL * [0.30, 0.50, 0.78][d.randi() % 3])
			var along: Vector3 = Vector3(WIDE * cos(a), 0.0, DEEP * sin(a)).normalized()
			var from: float = d.randf_range(-26.0, 4.0)
			for i in 2 + int(d.randi() % 3):
				k.put(Kit.S.BOX, at + along * (from + 8.0 * float(i)), Vector3(2.6, 0.9, 0.4), Kit.M.GLOW, {"quat": _turn(a), "tint": DataParts.LIT, "b": Vector4(d.randf_range(0.3, 0.8), 0.0, 0.0, 0.0), "takes": false})
	k.uncard()

# ── 랙 사이의 통로 하나 ───────────────────────────────────────

func _aisle() -> void:
	const HALF: float = 72.0
	const LONG: float = 840.0
	var a: float = 0.0
	for u in units:
		if AISLE.has(int(u[1])):
			a += float(u[0]) / float(AISLE.size())
	var t: Vector3 = Vector3(WIDE * cos(a), 0.0, DEEP * sin(a)).normalized()
	var from: Vector3 = _rim(a, -4.0, 0.0)
	var out: Vector3 = Vector3(from.x - CX, 0.0, from.z - 1300.0).normalized()      # 눈에서 멀어지는 쪽으로 곧게 뻗어 끝이 들여다보인다
	var q: Quaternion = Basis(Vector3(-out.z, 0.0, out.x), Vector3.UP, -out).get_rotation_quaternion()
	var side_: Vector3 = Vector3(-out.z, 0.0, out.x)
	var foot: float = float(TIERS[FLOOR_AT])
	var top: float = foot - TALL
	var mid: float = foot - TALL * 0.5
	var d: RandomNumberGenerator = w.dice(from)
	k.zone = "mid"
	k.card(PLANE_BACK)
	k.put(Kit.S.BOX, from + out * LONG * 0.5 + Vector3(0.0, foot + 3.0, 0.0), Vector3(HALF + 60.0, 3.0, LONG * 0.5), Kit.M.PLAIN, w.flat(DataParts.CAB * 3.4, {"quat": q}))
	k.put(Kit.S.BOX, from + out * LONG * 0.5 + Vector3(0.0, top - 6.0, 0.0), Vector3(HALF + 60.0, 5.0, LONG * 0.5), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.2, {"quat": q}))
	for side in [-1.0, 1.0]:
		for i in 9:
			var one: float = LONG / 9.0
			k.put(Kit.S.BOX, from + out * one * (float(i) + 0.5) + side_ * float(side) * (HALF + 5.0) + Vector3(0.0, foot - TALL * 0.44, 0.0), Vector3(30.0, TALL * 0.44, one * 0.5 - 2.0), Kit.M.PLAIN, w.flat(DataParts.CAB * d.randf_range(1.7, 2.6), {"quat": q}))
	k.uncard()
	# 통로 끝의 유리벽과 그 너머
	k.zone = "lane"
	k.card(PLANE_GLOW)
	var end: Vector3 = from + out * LONG
	k.put(Kit.S.BOX, end + Vector3(0.0, mid, 0.0), Vector3(HALF - 25.0, TALL * 0.5, 2.0), Kit.M.PLAIN, w.flat(Color(0.46, 0.51, 0.64), {"quat": q}))
	for x in [-20.0, 7.0]:
		k.put(Kit.S.BOX, end - out * 6.0 + side_ * float(x) + Vector3(0.0, mid, 0.0), Vector3(1.7, TALL * 0.5, 1.4), Kit.M.PLAIN, w.black({"quat": q}))
	k.put(Kit.S.BOX, end - out * 6.0 + Vector3(0.0, foot - TALL * 0.40, 0.0), Vector3(HALF - 25.0, 1.7, 1.4), Kit.M.PLAIN, w.black({"quat": q}))
	k.uncard()
	k.rect_light(end - out * 60.0 + Vector3(0.0, top + 4.0, 0.0), side_ * 40.0, out * 20.0, (Vector3(0.0, 0.8, 0.0) + out * 0.6).normalized(), DataParts.ICE, 4.0, 50.0, 80.0, G.LANE)
	for i in 3:
		k.rect_light(from + out * (150.0 + 230.0 * float(i)) + Vector3(0.0, top + 4.0, 0.0), side_ * 20.0, out * 40.0, Vector3.UP, DataParts.ICE, [3.0, 5.0, 6.0][i], 50.0, 82.0, G.LANE)

# ── 천장의 둥근 광창 ─────────────────────────────────────────

func _window() -> void:
	k.zone = "lit"
	k.card(PLANE_GLOW)
	k.put(Kit.S.CYL, Vector3(CX, TOP + 5.0, AXIS.z), Vector3(GLASS, 1.0, GLASS), Kit.M.GLOW, {"tint": DataParts.LIT, "b": Vector4(1.15, 0.0, 0.0, 0.0), "takes": false})
	for e in [[GLASS + 16.0, 16.0, 9.0], [118.0, 4.0, 5.0]]:      # 바깥 테와 가운데 테
		k.put(Kit.S.TUBE, Vector3(CX, TOP + 9.0, AXIS.z), Vector3(float(e[0]), float(e[2]), float(e[0])), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.5, {"a": Vector4(float(e[1]), 0.0, 0.0, 0.0)}))
	for i in 14:      # 살
		var t: float = TAU * (float(i) + 0.5) / 14.0
		var dir := Vector3(cos(t), 0.0, sin(t))
		k.bar(Kit.S.BOX, Vector3(CX, TOP + 9.0, AXIS.z) + dir * 40.0, Vector3(CX, TOP + 9.0, AXIS.z) + dir * (GLASS + 4.0), 2.2, 2.6, Kit.M.PLAIN, w.black())
	k.put(Kit.S.CYL, Vector3(CX, TOP + 14.0, AXIS.z), Vector3(56.0, 14.0, 56.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.2))      # 줄기가 매달린 가운데 통
	k.uncard()

# ── 가운데 줄기와 가지 ────────────────────────────────────────

# 줄기의 반지름. 가운데가 조여 있다
func _girth(y: float) -> float:
	return 31.0 + 40.0 * pow(absf(y - 400.0) / 430.0, 2.0)

func _stem() -> void:
	var d: RandomNumberGenerator = w.dice(AXIS)
	var shift: Array = []      # 가닥마다 조금씩 어긋난 자리. 위아래 그림이 같은 값을 쓴다
	for i in 34:
		shift.append(d.randf_range(-0.18, 0.18))
	k.zone = "wire"
	k.card(PLANE_WIRE)
	for e in [[PLANE_STEM, TOP + 20.0, PART, 13], [PLANE_WIRE, PART - 12.0, GROUND - 22.0, 6]]:
		k.card(float(e[0]))
		k.bar(Kit.S.CYL, Vector3(CX, float(e[1]), AXIS.z), Vector3(CX, float(e[2]), AXIS.z), 24.0, 24.0, Kit.M.PLAIN, w.black())
		for i in 34:
			var turn: float = TAU * (float(i) + float(shift[i])) / 34.0
			var tint: Color = Color(0.225, 0.252, 0.316) * [0.5, 0.95, 0.65, 1.35, 0.55, 1.1, 0.75, 1.7][i % 8]
			var was: Vector3 = Vector3.ZERO
			for j in int(e[3]) + 1:
				var y: float = lerpf(float(e[1]), float(e[2]), float(j) / float(int(e[3])))
				var t: float = turn + y * 0.0021      # 조금씩 꼬여 내려온다
				var at := Vector3(CX + _girth(y) * cos(t), y, AXIS.z + _girth(y) * sin(t))
				if j > 0:
					k.bar(Kit.S.CYL, was, at, 4.7, 4.7, Kit.M.PLAIN, {"tint": tint, "r": 0.0, "takes": false, "b": Vector4.ZERO})
				was = at
		k.uncard()
	k.card(PLANE_STEM)
	for y in RINGS:      # 줄기를 묶는 테
		var r: float = _girth(float(y)) + 9.0
		k.put(Kit.S.CYL, Vector3(CX, float(y), AXIS.z), Vector3(r, 11.0, r), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.6))
		k.put(Kit.S.CYL, Vector3(CX, float(y) + 13.0, AXIS.z), Vector3(r - 4.0, 3.0, r - 4.0), Kit.M.PLAIN, w.black())
	k.uncard()
	for e in [[132.0, 7.0, 1.5], [106.0, 20.0, 2.1]]:      # 바닥의 받침
		k.put(Kit.S.CYL, Vector3(CX, GROUND - float(e[1]) * 0.5, AXIS.z), Vector3(float(e[0]), float(e[1]) * 0.5, float(e[0])), Kit.M.PLAIN, w.flat(DataParts.CAB * float(e[2])))
	# 층마다 랙 위의 케이블 받침으로 가는 가지
	for t in 3:
		var y: float = float(RINGS[t])
		var to: float = float(TIERS[3 - t]) - TALL - 14.0
		var many: int = [7, 5, 4][t]
		for side in [-1.0, 1.0]:
			for i in many:
				var span: Vector2 = Vector2(0.20, 0.37) if t == 1 and float(side) < 0.0 else Vector2(0.34, 1.16)      # 왼쪽 가운데 층의 가지는 통로에 닿기 전에 받침에 오른다
				if t == 1 and float(side) < 0.0 and i > 2:
					continue
				var a: float = float(side) * lerpf(span.x, span.y, (float(i) + d.randf_range(0.1, 0.9)) / float(3 if span.y < 0.5 else many))
				var b: Vector3 = _rim(a, 28.0, to)
				var dir: Vector3 = Vector3(b.x - AXIS.x, 0.0, b.z - AXIS.z).normalized()
				var from: Vector3 = Vector3(AXIS.x, y + d.randf_range(-6.0, 6.0), AXIS.z) + dir * (_girth(y) + 6.0)
				var drop: float = d.randf_range(46.0, 96.0)
				var r: float = d.randf_range(1.5, 2.5)
				var tint: Color = Color(0.225, 0.252, 0.316) * d.randf_range(0.5, 1.4)
				var was: Vector3 = from
				for j in range(1, 15):
					var f: float = float(j) / 14.0
					var at: Vector3 = from.lerp(b, f) + Vector3(0.0, 4.0 * drop * f * (1.0 - f), 0.0)
					k.bar(Kit.S.CYL, was, at, r, r, Kit.M.PLAIN, {"tint": tint, "r": 0.0, "takes": false, "b": Vector4.ZERO})
					was = at
	k.uncard()

# 깨끗한 방이므로 철골에 녹을 입히지 않는다
func _bar(a: Vector3, b: Vector3, x: float, z: float, tint: Color) -> void:
	k.bar(Kit.S.BOX, a, b, x, z, Kit.M.PLAIN, w.flat(tint))

func _rod(a: Vector3, b: Vector3, r: float, tint: Color) -> void:
	k.bar(Kit.S.CYL, a, b, r, r, Kit.M.PLAIN, w.flat(tint))

# ── 발판을 받치는 것들 ────────────────────────────────────────

const Z0: float = -86.0      # 발판의 뒤 끝과 앞 끝
const Z1: float = 6.4

func _towers() -> void:
	var was: int = k._p.size()
	for i in range(6, 16):
		w._deck(D[i].x, D[i].y, D[i].z, Z0, Z1, {"solid": true})
	w.settle(was)
	for i in range(6, 16):      # 판 밑의 보. 발판마다 앞에서 물러나 두 줄로 지난다
		k.solid(Vector3(D[i].x + 6.0, D[i].z + 6.0, Z0 + 10.0), Vector3(D[i].y - 6.0, D[i].z + 19.0, -14.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.2), {"sides": "lr", "lip": false})
	# 왼쪽의 철골 기둥. 네 다리로 서서 케이블을 위로 올린다
	was = k._p.size()
	for x in [356.0, 444.0]:
		for z in [-78.0, -20.0]:
			_bar(Vector3(float(x), D[13].z + 10.0, float(z)), Vector3(float(x), GROUND, float(z)), 4.2, 4.2, DataParts.CAB * (2.0 if float(z) > -40.0 else 1.3))
		k.block(Vector3(float(x) - 9.0, GROUND - 4.0, -86.0), Vector3(float(x) + 9.0, GROUND, -12.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.6))
	for z in [-78.0, -20.0]:      # 기둥과 양옆 발판을 잇는 짧은 보
		_bar(Vector3(D[6].y - 14.0, D[6].z + 14.0, float(z)), Vector3(356.0, D[6].z + 14.0, float(z)), 3.4, 3.4, DataParts.CAB * 1.7)
		_bar(Vector3(444.0, D[7].z + 14.0, float(z)), Vector3(D[7].x + 14.0, D[7].z + 14.0, float(z)), 3.4, 3.4, DataParts.CAB * 1.7)
	for y in [668.0, 520.0]:
		_bar(Vector3(356.0, float(y), -78.0), Vector3(444.0, float(y), -78.0), 2.8, 2.8, DataParts.CAB * 1.2)
	for e in [[812.0, 672.0], [664.0, 524.0]]:
		_bar(Vector3(358.0, float(e[0]), -78.0), Vector3(442.0, float(e[1]), -78.0), 1.8, 1.8, DataParts.CAB * 1.1)
	w.settle(was)
	k.card(-58.0)
	for i in 6:
		_rod(Vector3(383.0 + 6.6 * float(i), D[13].z + 20.0, -60.0), Vector3(383.0 + 6.6 * float(i), GROUND, -60.0), 2.7, DataParts.CORD * [1.6, 2.6, 2.0, 3.0, 1.8, 2.4][i])
	k.uncard()
	# 오른쪽의 외기둥. 팔을 양쪽으로 뻗는다
	k.solid(Vector3(1186.0, D[15].z + 18.0, -60.0), Vector3(1214.0, GROUND, -32.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.7, {"r": 0.8}), {"sides": "lr"})
	k.solid(Vector3(1172.0, GROUND - 5.0, -74.0), Vector3(1228.0, GROUND, -18.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.5), {"sides": "tlr"})
	was = k._p.size()
	for e in [[D[15].z, 62.0], [D[12].z, 44.0], [D[8].z, 66.0]]:
		for side in [-1.0, 1.0]:
			_bar(Vector3(1200.0 + 14.0 * float(side), float(e[0]) + 62.0, -46.0), Vector3(1200.0 + float(e[1]) * float(side), float(e[0]) + 22.0, -46.0), 3.0, 3.0, DataParts.CAB * 1.6)
	_bar(Vector3(1120.0, D[8].z + 23.0, -46.0), Vector3(1290.0, D[8].z + 23.0, -46.0), 4.0, 4.0, DataParts.CAB * 1.5)
	# 맨 오른쪽 발판의 끝을 받치는 홀기둥
	_bar(Vector3(1524.0, D[9].z + 18.0, -46.0), Vector3(1524.0, GROUND, -46.0), 5.0, 5.0, DataParts.CAB * 1.5)
	k.block(Vector3(1510.0, GROUND - 4.0, -60.0), Vector3(1538.0, GROUND, -32.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.5))
	_bar(Vector3(1524.0, D[9].z + 74.0, -46.0), Vector3(1476.0, D[9].z + 22.0, -46.0), 2.6, 2.6, DataParts.CAB * 1.4)
	# 왼쪽 벽에서 나온 까치발
	for z in [-70.0, -22.0]:
		_bar(Vector3(WALL_L, D[6].z + 23.0, float(z)), Vector3(D[6].x + 30.0, D[6].z + 23.0, float(z)), 3.2, 3.2, DataParts.CAB * 1.6)
		_bar(Vector3(WALL_L, D[6].z + 92.0, float(z)), Vector3(D[6].x + 22.0, D[6].z + 26.0, float(z)), 2.6, 2.6, DataParts.CAB * 1.5)
	# 천장에서 내린 봉. 가운데의 세 층이 여기에 매달린다
	for x in [735.0, 865.0]:
		_rod(Vector3(float(x), TOP, -12.0), Vector3(float(x), D[7].z + 22.0, -12.0), 1.7, DataParts.CAB * 2.4)
		_rod(Vector3(float(x), D[14].z + 8.0, -74.0), Vector3(float(x), D[7].z + 22.0, -74.0), 1.7, DataParts.CAB * 2.4)
		k.card(-16.0)      # 광창보다 나중에 그려야 봉이 광창 앞을 지난다
		_rod(Vector3(float(x), TOP, -74.0), Vector3(float(x), D[14].z, -74.0), 1.7, DataParts.CAB * 2.4)
		k.uncard()
	for x in [757.0, 843.0]:
		_rod(Vector3(float(x), D[14].z + 8.0, -12.0), Vector3(float(x), D[11].z + 14.0, -12.0), 1.4, DataParts.CAB * 2.2)
	w.settle(was)

# 바닥 가까이의 낮은 발판 여섯. 장비함, 까치발, 바퀴 달린 작업대가 섞여 있다
func _steps() -> void:
	_cabinet(D[0], 3, 1.5)
	_bracket(D[1], 444.0)
	w.trolley(D[2].x, D[2].y, D[2].z, GROUND)
	_cabinet(D[3], 5, 1.7)
	_bench(D[4])
	_cabinet(D[5], 2, 1.4)

# 윗면을 밟는 장비함. doors 는 문짝의 수다
func _cabinet(e: Vector3, doors: int, tone: float) -> void:
	var was: int = k._p.size()
	w._deck(e.x, e.y, e.z, -74.0, Z1, {"solid": true})
	w.settle(was)
	var d: RandomNumberGenerator = w.dice(e)
	k.mass(Vector3(e.x + 5.0, e.z + 4.0, -70.0), Vector3(e.y - 5.0, GROUND, -8.0), {"sides": "lr", "tol": 6.0})
	k.block(Vector3(e.x + 5.0, e.z + 4.0, -70.0), Vector3(e.y - 5.0, GROUND - 7.0, -11.0), Kit.M.PLAIN, w.flat(DataParts.CAB * tone * 0.6))
	k.block(Vector3(e.x + 9.0, GROUND - 8.0, -66.0), Vector3(e.y - 9.0, GROUND, -14.0), Kit.M.PLAIN, w.black())
	var one: float = (e.y - e.x - 12.0) / float(doors)
	for i in doors:
		var x: float = e.x + 6.0 + one * float(i)
		k.block(Vector3(x + 0.8, e.z + 10.0, -12.0), Vector3(x + one - 0.8, GROUND - 9.0, -8.2), Kit.M.PLAIN, w.flat(DataParts.CAB * tone * d.randf_range(0.94, 1.08)))
		if one > 26.0:
			k.block(Vector3(x + one - 7.0, e.z + 50.0, -9.0), Vector3(x + one - 5.0, e.z + 66.0, -7.4), Kit.M.PLAIN, w.flat(DataParts.CAB * tone * 1.7))
	k.close()

# 기둥에 까치발로 붙은 발판
func _bracket(e: Vector3, post: float) -> void:
	var was: int = k._p.size()
	w._deck(e.x, e.y, e.z, Z0, Z1, {"solid": true})
	for z in [-78.0, -20.0]:
		_bar(Vector3(e.x + 5.0, e.z + 9.0, float(z)), Vector3(e.y - 5.0, e.z + 9.0, float(z)), 3.0, 3.0, DataParts.CAB * 1.6)
		for x in [e.x + 8.0, e.y - 8.0]:
			_bar(Vector3(post, e.z + 62.0, float(z)), Vector3(float(x), e.z + 12.0, float(z)), 2.4, 2.4, DataParts.CAB * 1.5)
	w.settle(was)

# 다리가 벌어진 작업대. 밑에 케이블 드럼이 있다
func _bench(e: Vector3) -> void:
	var was: int = k._p.size()
	w._deck(e.x, e.y, e.z, -70.0, Z1, {"solid": true})
	for z in [-62.0, -12.0]:
		for side in [-1.0, 1.0]:
			var x: float = (e.x + e.y) * 0.5 + 38.0 * float(side)
			_bar(Vector3(x, e.z + 6.0, float(z)), Vector3(x + 8.0 * float(side), GROUND, float(z)), 2.6, 2.6, DataParts.CAB * 1.7)
		_bar(Vector3(e.x + 10.0, e.z + 46.0, float(z)), Vector3(e.y - 10.0, e.z + 46.0, float(z)), 1.8, 1.8, DataParts.CAB * 1.4)
	w.settle(was)
	k.card(-22.0)
	w.disc_front(Vector3((e.x + e.y) * 0.5 - 6.0, GROUND - 27.0, -24.0), 27.0, 2.0, DataParts.CAB * 1.7)
	w.disc_front(Vector3((e.x + e.y) * 0.5 - 6.0, GROUND - 27.0, -21.0), 8.0, 1.6, DataParts.CAB * 0.8)
	k.uncard()

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	for i in 4:      # 광창의 유리. 가운데 통을 둘러 네 군데서 내려온다
		var t: float = TAU * (float(i) + 0.5) / 4.0
		var at := Vector3(CX + 122.0 * cos(t), TOP + 20.0, AXIS.z + 122.0 * sin(t))
		k.rect_light(at, Vector3(48.0, 0.0, 0.0), Vector3(0.0, 0.0, 48.0), Vector3(0.0, 1.0, 0.0), DataParts.ICE, 13.0, 40.0, 82.0, G.KEY)
		k.rect_light(at + Vector3(0.0, 1.0, 0.0), Vector3(40.0, 0.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(0.10 * cos(t), 0.99, 0.10 * sin(t)).normalized(), DataParts.ICE, 120.0, 7.0, 17.0, G.SPOT)
	k.zone = "low"
	k.rect_light(Vector3(CX, 560.0, 760.0), Vector3(1200.0, 0.0, 0.0), Vector3(0.0, 80.0, 60.0), Vector3(0.0, 0.42, -0.91).normalized(), DataParts.ICE, 0.20, 70.0, 89.0, G.LOW)
	k.zone = "near"
	w.fill(-200.0, 2120.0, 60.0, 0.62, {"group": G.FILL, "col": DataParts.ICE})
