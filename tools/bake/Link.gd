extends RefCounted

# 설비의 회선을 잇는 것들. 접속함, 신호기의 기둥과 머리, 케이블, 기둥에 매달린 포탑을 3D 로 짓는다. Devices.gd 의 link 가 불러 한 조각씩 찍는다.
# 끊고 잇기 시험판(scripts/cut)이 먼저 쓰고 최종 보스의 무대도 같은 것을 쓰므로, 이름에 방이나 판의 이름을 넣지 않았다.
#
# 접속함은 게임에서 입체로 돌아간다(BakedDevice.block). 그래서 몸과 뚜껑의 여섯 면을 한 장씩 찍는다. 면마다 몸 전체를 그쪽으로 돌려 놓고 찍으므로
# 이웃한 면의 모서리와 볼트가 서로 맞는다. 면의 이름과 방향은 BakedDevice.block 과 같다(facing).
#
# 색에는 뜻이 있다. 보라와 하늘색은 누가 설비를 쥐고 있는지를 뜻하므로 여기서는 쓰지 않는다. 빛나는 자리는 흰빛으로 찍고 게임이 물들인다.
# 쏘아서 뜯는 것이라는 표시로 접속함의 윗단과 띠를 닳은 주황으로 칠했다. 부서지는 엄폐물과 같은 규칙이다(Devices.gd 의 cover).
# 단위는 게임의 1px 이고 x 는 오른쪽, y 는 아래, z 는 보는 쪽이 + 다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")

# 장치에만 있는 도형과 재질과 얼룩. Devices.gd 의 D, X, J 와 같은 번호다. 저쪽이 이 파일을 읽으므로 여기서 저쪽을 읽지 않는다.
const RBOX: int = 40
const RCYL: int = 41
const TORUS: int = 46
const SHEET: int = 47
const SPRING: int = 49
const PLASTIC: int = 43
const BULLET: int = 40
const DENT: int = 41
const SCRAPE: int = 43
const SCORCH: int = 44
const TAPE: int = 48

const BOX := Vector3(40.0, 46.0, 20.0)              # 접속함의 몸. 앞면은 열려 있고 뚜껑이 덮는다
const LID := Vector3(40.0, 46.0, 4.0)
const SLIT_Y: float = -11.5                         # 빛이 새는 틈의 높이(함의 가운데에서)
const CORD: float = 3.4                             # 케이블의 반 굵기
const RUN: float = 48.0                             # 케이블 무늬가 되풀이되는 길이
const LONG: float = 38.0                            # 포탑의 축에서 총구까지

const SHELL := Color(0.225, 0.232, 0.230)           # 함의 칠
const IRON := Color(0.150, 0.156, 0.158)
const DARK := Color(0.052, 0.054, 0.060)
const BREAK := Color(0.74, 0.190, 0.012)            # 부서지는 것의 주황
const BOARD := Color(0.360, 0.335, 0.270)           # 함 속의 절연판
const COPPER := Color(0.420, 0.205, 0.090)

var k: RefCounted
var org := Vector3.ZERO
var turn := Basis.IDENTITY

func _init(kit: RefCounted) -> void:
	k = kit

# 면의 이름을 받아, 그 면이 보는 쪽을 향하게 몸을 돌리는 방향을 준다.
static func facing(side: String) -> Basis:
	match side:
		"back":
			return Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0)).transposed()
		"left":
			return Basis(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0)).transposed()
		"right":
			return Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0)).transposed()
		"top":
			return Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, -1.0, 0.0)).transposed()
		"base":
			return Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0)).transposed()
	return Basis.IDENTITY

# ── 바탕 ──────────────────────────────────────────────────

func _to(v: Vector3) -> Vector3:
	return org + turn * v

func _put(shape: int, at: Vector3, half: Vector3, mat: int, o: Dictionary, rot: Vector3 = Vector3.ZERO) -> void:
	var e: Dictionary = o.duplicate()
	var own := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
	e["quat"] = (turn * own).get_rotation_quaternion()
	k.put(shape, _to(at), half, mat, e)

# 칠한 쇠. wear 는 0.35 를 넘기지 않는다. 작은 것에 크게 주면 벗겨진 자리가 몸보다 넓어진다
func _iron(lo: Vector3, hi: Vector3, tint: Color = IRON, wear: float = 0.26, r: float = 0.6, o: Dictionary = {}) -> void:
	var e: Dictionary = {"tint": tint, "wear": wear, "r": r, "b": Vector4(0.6, 0.0, 0.0, 0.0), "seed": int(absf(lo.x * 7.0 + lo.y * 3.0 + hi.z * 5.0)) % 97}
	e.merge(o, true)
	_put(Kit.S.BOX, (lo + hi) * 0.5, (hi - lo).abs() * 0.5, Kit.M.PAINT, e)

func _black(lo: Vector3, hi: Vector3) -> void:
	_put(Kit.S.BOX, (lo + hi) * 0.5, (hi - lo).abs() * 0.5, Kit.M.PLAIN, {"tint": Color(0.020, 0.020, 0.021), "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0), "r": 0.2})

# 두 점을 잇는 둥근 봉
func _rod(a: Vector3, b: Vector3, r: float, tint: Color = Parts.BARE, mat: int = Kit.M.STEEL, o: Dictionary = {}) -> void:
	var e: Dictionary = {"tint": tint, "r": 0.2, "wear": 0.2, "b": Vector4(0.2, 0.0, 0.0, 0.0) if mat == Kit.M.STEEL else Vector4.ZERO}
	e.merge(o, true)
	k.bar(Kit.S.CYL, _to(a), _to(b), r, r, mat, e)

# 여러 점을 지나는 전선
func _wire(pts: Array, r: float, tint: Color) -> void:
	for i in range(1, pts.size()):
		_rod(pts[i - 1], pts[i], r, tint, Kit.M.RUBBER)
		if i < pts.size() - 1:
			_put(Kit.S.BALL, pts[i], Vector3(r, r, r), Kit.M.RUBBER, {"tint": tint})

# 축이 z 인 짧은 원기둥. 볼트와 단추에 쓴다
func _peg(at: Vector3, r: float, half: float, mat: int = Kit.M.PAINT, o: Dictionary = {}) -> void:
	var e: Dictionary = {"tint": Parts.STEEL_L * 0.9, "wear": 0.3, "r": 0.3, "b": Vector4(0.5, 0.0, 0.0, 0.0)}
	e.merge(o, true)
	_put(Kit.S.CYL, at, Vector3(r, half, r), mat, e, Vector3(90.0, 0.0, 0.0))

# 축이 x 인 짧은 원기둥
func _roll(at: Vector3, r: float, half: float, mat: int = Kit.M.PAINT, o: Dictionary = {}) -> void:
	var e: Dictionary = {"tint": IRON, "wear": 0.26, "r": 0.5, "b": Vector4(0.5, 0.0, 0.0, 0.0)}
	e.merge(o, true)
	_put(RCYL, at, Vector3(r, half, r), mat, e, Vector3(0.0, 0.0, 90.0))

# 물들일 수 있는 흰빛. power 는 0.8 이 켜진 유리, 1.9 가 가장 밝은 속이다
func _glow(shape: int, at: Vector3, half: Vector3, power: float, o: Dictionary = {}, rot: Vector3 = Vector3.ZERO) -> void:
	var e: Dictionary = {"tint": Color.WHITE, "b": Vector4(power, 0.0, 0.0, 0.0), "r": 0.8}
	e.merge(o, true)
	_put(shape, at, half, Kit.M.GLOW, e, rot)

# ── 접속함 ─────────────────────────────────────────────────

# 함의 몸. 앞이 열린 쇠 상자이고 속에 빛나는 관과 단자가 있다.
func box(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var h: Vector3 = BOX * 0.5
	var skin: Color = SHELL * 0.86
	_iron(Vector3(-h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z + 2.0), skin * 0.8, 0.24, 1.4)
	for s in [-1.0, 1.0]:
		_iron(Vector3(h.x * s - 2.0 * maxf(s, 0.0), -h.y, -h.z), Vector3(h.x * s + 2.0 * maxf(-s, 0.0), h.y, h.z), skin, 0.28, 1.3, {"seed": 11 + int(s), "takes": true})
		_iron(Vector3(-h.x, h.y * s - 2.0 * maxf(s, 0.0), -h.z), Vector3(h.x, h.y * s + 2.0 * maxf(-s, 0.0), h.z), skin, 0.28, 1.3, {"seed": 21 + int(s), "takes": true})
		# 옆면을 가로지르는 눌린 골 둘과 접지 볼트
		for y in [-9.0, 9.0]:
			_iron(Vector3(h.x * s - 0.5, float(y) - 1.4, -h.z + 3.4), Vector3(h.x * s + 0.5, float(y) + 1.4, h.z - 3.4), skin * 1.16, 0.3, 0.5)
		_put(Kit.S.CYL, Vector3(h.x * s + 0.4, 17.0, -4.0), Vector3(1.5, 0.8, 1.5), Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.3, "r": 0.3}, Vector3(0.0, 0.0, 90.0))
	# 부서지는 것이라는 표시. 윗단의 앞쪽 모서리를 주황으로 칠했다
	_iron(Vector3(-h.x - 0.3, -h.y - 0.5, h.z - 5.0), Vector3(h.x + 0.3, -h.y + 2.6, h.z), BREAK, 0.34, 0.8, {"b": Vector4(0.6, 0.0, 0.20, 0.0), "takes": true, "seed": 31})
	# 뒤에서 기둥에 물리는 레일 둘
	for x in [-11.0, 11.0]:
		_iron(Vector3(float(x) - 2.6, -h.y + 4.0, -h.z - 1.6), Vector3(float(x) + 2.6, h.y - 4.0, -h.z), IRON * 0.8, 0.24, 0.5)
	# 바닥의 물 빼는 마개
	_put(Kit.S.CYL, Vector3(-9.0, h.y + 0.6, 0.0), Vector3(2.8, 1.0, 2.8), Kit.M.PAINT, {"tint": IRON * 1.3, "wear": 0.3, "r": 0.4})
	_inside(h)

func _inside(h: Vector3) -> void:
	var z: float = -h.z + 2.0
	_iron(Vector3(-16.6, -19.6, z), Vector3(16.6, 19.6, z + 1.0), BOARD, 0.10, 0.4, {"b": Vector4(0.0, 0.0, 0.0, 0.3)})
	# 빛이 흐르는 유리관. 뚜껑의 틈과 같은 높이에 있어 닫혀 있을 때 그 틈으로 샌다
	_glow(Kit.S.CYL, Vector3(0.0, SLIT_Y, z + 5.4), Vector3(2.9, 11.6, 2.9), 0.85, {}, Vector3(0.0, 0.0, 90.0))
	_glow(Kit.S.CYL, Vector3(0.0, SLIT_Y, z + 7.2), Vector3(1.5, 10.0, 1.5), 1.9, {}, Vector3(0.0, 0.0, 90.0))
	for s in [-1.0, 1.0]:
		_iron(Vector3(12.8 * s - 2.0, SLIT_Y - 4.2, z), Vector3(12.8 * s + 2.0, SLIT_Y + 4.2, z + 8.6), DARK, 0.16, 0.8)
		_peg(Vector3(12.8 * s, SLIT_Y, z + 9.0), 1.2, 0.5, Kit.M.STEEL, {"tint": COPPER * 1.3})
	for x in [-8.0, 0.0, 8.0]:
		k.ball_light(_to(Vector3(float(x), SLIT_Y, z + 9.6)), 0.7, Color.WHITE, 16.0)
	# 단자 줄
	_iron(Vector3(-15.0, 0.2, z), Vector3(15.0, 2.2, z + 2.4), Parts.STEEL_L * 0.8, 0.2, 0.3)
	for i in 6:
		var x: float = -12.4 + 4.96 * float(i)
		_put(RBOX, Vector3(x, 1.2, z + 3.4), Vector3(2.1, 4.0, 2.4), PLASTIC, {"tint": Color(0.060, 0.062, 0.068) if i % 3 != 2 else Color(0.20, 0.19, 0.16), "r": 0.5})
		for y in [-1.4, 3.8]:
			_peg(Vector3(x, float(y), z + 5.9), 1.0, 0.4, Kit.M.STEEL, {"tint": COPPER * 1.2})
	# 접촉기와 휴즈 둘
	_put(RBOX, Vector3(-7.4, 13.4, z + 4.0), Vector3(7.4, 5.0, 4.0), PLASTIC, {"tint": Color(0.075, 0.078, 0.084), "r": 0.9})
	_iron(Vector3(-11.4, 11.2, z + 8.0), Vector3(-3.4, 15.6, z + 8.8), Parts.STEEL_L * 0.7, 0.2, 0.4)
	for i in 2:
		_roll(Vector3(8.8, 10.8 + 5.4 * float(i), z + 3.4), 1.9, 5.4, PLASTIC, {"tint": Color(0.34, 0.32, 0.27)})
		for s in [-1.0, 1.0]:
			_roll(Vector3(8.8 + 5.0 * s, 10.8 + 5.4 * float(i), z + 3.4), 2.2, 1.2, Kit.M.STEEL, {"tint": COPPER * 1.4})
	# 전선. 위에서 내려온 굵은 것이 유리관으로 들어가고, 가는 것들이 단자에서 아래로 내려간다
	_wire([Vector3(4.0, -22.0, z + 4.0), Vector3(4.4, -18.4, z + 5.4), Vector3(9.0, -16.8, z + 6.2), Vector3(12.8, -14.0, z + 6.4)], 1.5, Color(0.045, 0.047, 0.053))
	for i in 5:
		var x: float = -12.4 + 4.96 * float(i)
		var low: float = 6.6 + 0.7 * float(i % 3)
		_wire([Vector3(x, 4.6, z + 5.0), Vector3(x, low, z + 6.4), Vector3(x + 2.4 - 1.6 * float(i % 2), low + 2.0, z + 6.0)], 0.75, [Color(0.05, 0.05, 0.055), Color(0.16, 0.035, 0.025), Color(0.24, 0.23, 0.21)][i % 3])
	_wire([Vector3(-12.8, SLIT_Y + 3.6, z + 6.0), Vector3(-15.4, -4.0, z + 5.4), Vector3(-14.6, 4.0, z + 5.0)], 1.0, Color(0.05, 0.05, 0.055))

# 함의 뚜껑. 왼쪽에 경첩, 오른쪽에 걸쇠가 있다. hurt 는 맞은 횟수다.
func lid(side: String, hurt: int, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var h: Vector3 = LID * 0.5
	var front: float = h.z
	_put(RBOX, Vector3(0.0, 0.0, -0.4), Vector3(h.x, h.y, h.z - 0.4), Kit.M.PAINT, {"tint": SHELL * 0.92, "wear": 0.30, "r": 1.5, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 41})
	# 안쪽 면의 고무 띠와 보강 살
	for s in [-1.0, 1.0]:
		_put(RBOX, Vector3(17.4 * s, 0.0, -h.z), Vector3(1.1, 20.6, 0.6), Kit.M.RUBBER, {"tint": Color(0.030, 0.030, 0.032), "r": 0.4})
		_put(RBOX, Vector3(0.0, 20.4 * s, -h.z), Vector3(17.6, 1.1, 0.6), Kit.M.RUBBER, {"tint": Color(0.030, 0.030, 0.032), "r": 0.4})
	_iron(Vector3(-13.0, 5.0, -h.z - 0.5), Vector3(13.0, 8.0, -h.z + 0.4), SHELL * 0.7, 0.24, 0.4)
	# 볼록하게 눌러 찍은 가운데 판
	_put(RBOX, Vector3(0.6, 0.0, front - 0.9), Vector3(15.4, 19.0, 0.9), Kit.M.PAINT, {"tint": SHELL, "wear": 0.28, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 42})
	# 윗단의 주황
	_put(RBOX, Vector3(0.0, -h.y + 2.0, front - 0.7), Vector3(h.x - 0.4, 1.9, 1.1), Kit.M.PAINT, {"tint": BREAK, "wear": 0.34, "r": 0.6, "b": Vector4(0.6, 0.0, 0.20, 0.0), "takes": true, "seed": 43})
	# 빛이 새는 틈. 두꺼운 검은 테가 깊은 자리에 유리를 물고 있다
	_put(RBOX, Vector3(0.0, SLIT_Y, front - 0.2), Vector3(14.4, 4.9, 1.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.16, "r": 0.9, "b": Vector4(0.3, 0.0, 0.0, 0.0), "seed": 44})
	_glow(RBOX, Vector3(0.0, SLIT_Y, front + 0.6), Vector3(12.0, 2.5, 0.5), 0.85, {"r": 0.4})
	_glow(RBOX, Vector3(0.0, SLIT_Y, front + 0.9), Vector3(10.4, 1.2, 0.4), 1.9, {"r": 0.3})
	for x in [-8.0, 0.0, 8.0]:
		k.ball_light(_to(Vector3(float(x), SLIT_Y, front + 3.0)), 0.7, Color.WHITE, 10.0)
	# 바람 드는 틈 셋
	for i in 3:
		var y: float = -2.6 + 4.0 * float(i)
		_black(Vector3(-9.6, y, front - 0.4), Vector3(8.0, y + 1.8, front + 0.08))
		_iron(Vector3(-10.0, y - 0.9, front - 0.6), Vector3(8.4, y + 0.4, front + 0.9), SHELL * 1.04, 0.3, 0.4)
	# 경첩의 마디와 걸쇠
	for y in [-14.0, 14.0]:
		_put(Kit.S.CYL, Vector3(-h.x + 0.6, float(y), front - 0.8), Vector3(1.7, 4.2, 1.7), Kit.M.PAINT, {"tint": IRON * 1.2, "wear": 0.3, "r": 0.4})
		_iron(Vector3(-h.x + 0.6, float(y) - 3.4, front - 0.8), Vector3(-h.x + 6.0, float(y) + 3.4, front + 0.5), IRON * 1.3, 0.3, 0.4)
	for y in [-1.0, 13.0]:
		_peg(Vector3(14.6, float(y), front + 0.2), 2.7, 0.8, Kit.M.PAINT, {"tint": IRON * 0.9})
		_iron(Vector3(13.7, float(y) - 2.2, front + 0.6), Vector3(15.5, float(y) + 2.2, front + 1.7), Parts.STEEL_L * 1.1, 0.32, 0.4)
	for x in [-17.0, 17.0]:
		_peg(Vector3(float(x), 20.0, front - 0.2), 1.1, 0.6)
	if side == "front":
		k.mark(TAPE, _to(Vector3(0.6, 15.6, front)), Vector2(12.0, 2.9), Kit.F.WALL, BREAK, 0.92, Vector4(8.0, 1.0, 0.18, 0.0))
		if hurt > 0:
			k.mark(BULLET, _to(Vector3(4.6, 3.4, front)), Vector2(7.4, 7.4), Kit.F.WALL, Color.WHITE, 1.0, Vector4.ZERO, 20.0)
			k.mark(DENT, _to(Vector3(4.6, 3.4, front)), Vector2(9.0, 9.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4(1.6, 0.4, 0.0, 0.0))
			k.mark(SCORCH, _to(Vector3(4.6, 3.4, front)), Vector2(8.0, 8.0), Kit.F.WALL, Color(0.02, 0.02, 0.02), 0.5)
		if hurt > 1:
			k.mark(BULLET, _to(Vector3(-6.4, 9.0, front)), Vector2(8.0, 8.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4.ZERO, 71.0)
			k.mark(DENT, _to(Vector3(-6.0, 7.0, front)), Vector2(14.0, 12.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4(2.6, 0.7, 0.0, 0.0))
			k.mark(SCRAPE, _to(Vector3(8.0, -4.0, front)), Vector2(8.0, 3.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4(1.6, 0.0, 0.0, 0.0), -24.0)

# 함의 위와 기둥을 잇는 두 줄의 쇠띠. 함이 뜯기면 함과 함께 떨어진다. 원점은 함의 윗면이다.
func strap(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	for s in [-1.0, 1.0]:
		_iron(Vector3(13.4 * s - 2.0, -23.0, -5.0), Vector3(13.4 * s + 2.0, 1.4, 5.0), IRON * 1.1, 0.28, 0.7)
		_iron(Vector3(13.4 * s - 4.0, -1.6, -6.6), Vector3(13.4 * s + 4.0, 0.6, 6.6), IRON * 0.9, 0.28, 0.6)
		_peg(Vector3(13.4 * s, -18.6, 5.2), 1.3, 0.6)
	_iron(Vector3(-17.0, -23.4, -5.6), Vector3(17.0, -20.6, 5.6), IRON * 1.16, 0.28, 0.7)
	_iron(Vector3(-13.4, -11.6, -1.2), Vector3(13.4, -9.4, 1.2), IRON * 0.8, 0.28, 0.5)

# 케이블이 함으로 들어가는 조임쇠. 원점은 함의 윗면이고 위로 솟는다.
func gland(at: Vector3) -> void:
	org = at
	_put(Kit.S.CYL, Vector3(0.0, -0.8, 0.0), Vector3(5.6, 1.4, 5.6), Kit.M.PAINT, {"tint": IRON * 1.0, "wear": 0.26, "r": 0.4})
	_put(Kit.S.CYL, Vector3(0.0, -3.8, 0.0), Vector3(4.6, 2.2, 4.6), Kit.M.STEEL, {"tint": COPPER * 0.95, "wear": 0.2, "r": 0.5, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	for x in [-2.8, 0.0, 2.8]:
		_iron(Vector3(float(x) - 0.3, -5.6, 3.6), Vector3(float(x) + 0.3, -1.9, 4.8), COPPER * 0.6, 0.2, 0.2)
	_put(RCYL, Vector3(0.0, -6.8, 0.0), Vector3(4.0, 1.4, 4.0), Kit.M.RUBBER, {"tint": Color(0.032, 0.032, 0.035), "r": 0.9})

# ── 기둥과 신호 머리 ─────────────────────────────────────────

# 천장에서 내려온 기둥. y0 에서 y1 까지 짓는다. 64 마다 이음 고리가 있고 오른쪽에 가는 전선관이 붙어 있다.
func pole(x: float, y0: float, y1: float) -> void:
	org = Vector3.ZERO
	k.put(Kit.S.CYL, Vector3(x, (y0 + y1) * 0.5, 0.0), Vector3(5.4, (y1 - y0) * 0.5, 5.4), Kit.M.PAINT, {"tint": IRON * 1.12, "wear": 0.22, "r": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 51})
	k.put(Kit.S.CYL, Vector3(x - 5.2, (y0 + y1) * 0.5, 3.4), Vector3(1.3, (y1 - y0) * 0.5, 1.3), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.8, "wear": 0.24, "r": 0.2})
	var y: float = y0 + 22.0
	while y < y1:
		k.put(Kit.S.CYL, Vector3(x, y, 0.0), Vector3(7.0, 2.6, 7.0), Kit.M.PAINT, {"tint": IRON * 1.3, "wear": 0.30, "r": 0.6, "b": Vector4(0.8, 0.0, 0.0, 0.0), "seed": 52})
		_iron(Vector3(x + 5.0, y - 2.6, -2.4), Vector3(x + 8.4, y + 2.6, 2.4), IRON * 1.2, 0.3, 0.5)
		_peg(Vector3(x + 7.0, y, 2.6), 0.9, 0.5)
		_iron(Vector3(x - 7.4, y - 1.6, 2.2), Vector3(x - 3.4, y + 1.6, 5.4), Parts.STEEL_L * 0.7, 0.3, 0.4)
		y += 64.0

# 기둥의 아래 끝. 쇠띠가 물리는 받침이다. 원점은 받침의 밑면이고 함이 뜯긴 뒤에도 남는다.
func pole_end(at: Vector3) -> void:
	org = at
	pole(at.x, at.y - 226.0, at.y - 3.0)
	org = at
	for s in [-1.0, 1.0]:
		_iron(Vector3(5.0 * s - 1.0, -12.0, -1.4), Vector3(12.4 * s, -4.0, 1.4), IRON * 0.9, 0.26, 0.6)      # 받침을 버티는 삼각판
	_iron(Vector3(-15.0, -4.6, -7.0), Vector3(15.0, -0.4, 7.0), IRON * 1.24, 0.30, 0.8, {"takes": true})
	for x in [-11.0, -4.0, 4.0, 11.0]:
		_put(Kit.S.CYL, Vector3(float(x), -5.4, 4.0), Vector3(1.5, 1.2, 1.5), Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.3, "r": 0.3})

# 등 하나가 든 신호 머리. 원점은 등의 가운데다.
func head(at: Vector3) -> void:
	org = at
	for y in [-19.0, 19.0]:
		_iron(Vector3(-8.6, float(y) - 2.2, -9.0), Vector3(8.6, float(y) + 2.2, -3.0), IRON * 1.2, 0.28, 0.6)
	_put(RBOX, Vector3(0.0, 0.0, -2.6), Vector3(17.0, 26.0, 0.9), Kit.M.PAINT, {"tint": Color(0.040, 0.041, 0.045), "wear": 0.14, "r": 7.0, "b": Vector4(0.4, 0.0, 0.0, 0.2), "seed": 61})
	_put(TORUS, Vector3(0.0, 0.0, 0.0), Vector3(12.6, 12.6, 1.0), Kit.M.PAINT, {"tint": IRON * 0.9, "wear": 0.2, "a": Vector4(1.0, 0.0, 0.0, 0.0)})
	_put(RBOX, Vector3(0.0, 0.0, 1.0), Vector3(13.4, 22.4, 3.6), Kit.M.PAINT, {"tint": IRON * 1.05, "wear": 0.24, "r": 3.6, "b": Vector4(0.6, 0.0, 0.0, 0.2), "takes": true, "seed": 62})
	_iron(Vector3(-8.0, 15.4, 4.4), Vector3(8.0, 19.4, 5.2), Parts.STEEL_L * 0.8, 0.26, 0.5)          # 이름판
	for x in [-6.6, 6.6]:
		_peg(Vector3(float(x), 17.4, 5.4), 0.7, 0.3)
	for i in 4:
		_black(Vector3(-6.0, -19.6 + 1.9 * float(i), 4.0), Vector3(6.0, -18.8 + 1.9 * float(i), 4.68))   # 바람 드는 틈
	# 렌즈. 동심원으로 깎은 유리가 어두운 테에 물려 있다
	_peg(Vector3(0.0, 0.0, 4.6), 11.4, 0.7, Kit.M.PAINT, {"tint": DARK * 0.7, "wear": 0.1})
	_glow(Kit.S.CYL, Vector3(0.0, 0.0, 5.2), Vector3(9.4, 0.8, 9.4), 0.66, {}, Vector3(90.0, 0.0, 0.0))
	for r in [8.4, 6.2]:
		_glow(TORUS, Vector3(0.0, 0.0, 6.0), Vector3(float(r), float(r), 0.9), 1.15, {"a": Vector4(0.7, 0.0, 0.0, 0.0)})
	_glow(Kit.S.BALL, Vector3(0.0, 0.0, 5.6), Vector3(4.4, 4.4, 1.6), 1.9)
	# 차양. 렌즈의 위쪽 반을 두른다
	for i in 11:
		var a: float = deg_to_rad(-198.0 + 21.6 * float(i))
		_put(RBOX, Vector3(cos(a) * 11.6, sin(a) * 11.6, 10.6), Vector3(0.7, 2.5, 6.6), Kit.M.PAINT, {"tint": IRON * 0.86, "wear": 0.22, "r": 0.5, "b": Vector4(0.3, 0.0, 0.0, 0.0)}, Vector3(0.0, 0.0, rad_to_deg(a)))
	k.ball_light(_to(Vector3(0.0, 0.0, 9.0)), 3.0, Color.WHITE, 9.0)

# 케이블 둘을 벌려 잡는 팔. 원점은 기둥의 가운데이고 두 끝(x ±30)에서 아래로 18 내려온 고리가 케이블을 문다.
func arm(at: Vector3) -> void:
	org = at
	var lie := Basis(Vector3(0.0, 0.0, 1.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0))      # 길이를 x 로 눕히고 두 날개를 위아래로 둔다
	k.put(Kit.S.HBEAM, at, Vector3(5.0, 36.0, 4.2), Kit.M.PAINT, {"quat": lie.get_rotation_quaternion(), "tint": IRON * 1.2, "wear": 0.26, "r": 0.3, "a": Vector4(1.8, 1.4, 0.0, 0.0), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	_iron(Vector3(-10.0, -7.0, -7.6), Vector3(10.0, 7.0, 7.6), IRON * 1.0, 0.28, 1.0, {"takes": true, "seed": 71})
	for x in [-6.6, 6.6]:
		for y in [-4.0, 4.0]:
			_peg(Vector3(float(x), float(y), 7.8), 1.4, 0.7)
	for s in [-1.0, 1.0]:
		_iron(Vector3(30.0 * s - 5.0, -5.4, -5.6), Vector3(30.0 * s + 5.0, 5.4, 5.6), IRON * 1.3, 0.30, 0.8)
		_iron(Vector3(30.0 * s - 1.6, 5.0, -1.4), Vector3(30.0 * s + 1.6, 14.4, 1.4), IRON * 1.1, 0.28, 0.4)
		_iron(Vector3(30.0 * s - 5.6, 14.2, -4.6), Vector3(30.0 * s + 5.6, 22.0, 5.2), IRON * 1.36, 0.30, 1.4, {"seed": 73 + int(s)})
		_peg(Vector3(30.0 * s, 18.1, 5.6), 1.5, 0.7)
		for z in [-3.0, 3.0]:
			_rod(Vector3(8.0 * s, 6.0, float(z)), Vector3(24.0 * s, 1.0, float(z)), 1.0, IRON * 1.1, Kit.M.PAINT)

# ── 케이블 ─────────────────────────────────────────────────

# 케이블의 겉. x 를 따라 놓이고 RUN 마다 되풀이된다. 굵은 고무 띠가 나선으로 감겨 있고 그 사이로 속의 유리심이 비친다.
# 유리심은 스스로 빛나는 것으로 찍는다. 빛이 없을 때는 게임이 검게 물들이고, 빛알이 지나가면 그 자리만 밝힌다(CutCable).
func cable(y: float) -> void:
	const STEP: float = 6.0
	var far: float = RUN * 2.0
	k.bar(Kit.S.CYL, Vector3(-far, y, 0.0), Vector3(far * 1.5, y, 0.0), 1.9, 1.9, Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.25, 0.0, 0.0, 0.0)})
	var mid: float = RUN * 0.5
	k.put(SPRING, Vector3(mid, y, 0.0), Vector3(CORD, RUN * 1.5, CORD), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.046, 0.048, 0.054), "a": Vector4(STEP, 1.75, 0.0, 0.0), "r": 0.2})
	for i in range(-3, 12):
		k.ball_light(Vector3(STEP * float(i) + 1.5, y, 2.9), 0.4, Color.WHITE, 5.0)

# 케이블을 두른 조임쇠. 원점은 케이블의 가운데이고 케이블은 x 쪽으로 지나간다. 위의 귀에 매다는 봉이나 브래킷이 물린다.
func ring(at: Vector3) -> void:
	org = at
	_roll(Vector3.ZERO, CORD + 1.5, 3.4, Kit.M.PAINT, {"tint": IRON * 1.34, "wear": 0.30, "r": 0.7})
	for x in [-2.4, 2.4]:
		_roll(Vector3(float(x), 0.0, 0.0), CORD + 1.9, 0.6, Kit.M.PAINT, {"tint": IRON * 1.1, "wear": 0.3})
	_iron(Vector3(-2.6, -9.0, -1.6), Vector3(2.6, -3.6, 1.6), IRON * 1.2, 0.30, 0.5)
	_peg(Vector3(0.0, -6.8, 1.8), 1.2, 0.6)

# 천장에서 케이블을 매단 봉. 세로로 되풀이해 쓴다
func hanger(x: float, y0: float, y1: float) -> void:
	k.put(Kit.S.CYL, Vector3(x, (y0 + y1) * 0.5, 0.0), Vector3(1.1, (y1 - y0) * 0.5, 1.1), Kit.M.PAINT, {"tint": IRON * 1.2, "wear": 0.2, "r": 0.2})

# 뜯긴 케이블의 끝. 원점은 케이블이 끝나는 자리이고 +x 쪽으로 구리 가닥이 풀려 있다.
func tip(at: Vector3) -> void:
	org = at
	k.bar(Kit.S.CYL, _to(Vector3(-20.0, 0.0, 0.0)), _to(Vector3(1.0, 0.0, 0.0)), 1.9, 1.9, Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.25, 0.0, 0.0, 0.0)})
	_put(SPRING, Vector3(-9.0, 0.0, 0.0), Vector3(CORD, 9.0, CORD), Kit.M.RUBBER, {"tint": Color(0.046, 0.048, 0.054), "a": Vector4(6.0, 1.75, 0.0, 0.0), "r": 0.2}, Vector3(0.0, 0.0, 90.0))
	_roll(Vector3(-6.0, 0.0, 0.0), CORD + 1.2, 2.6, Kit.M.STEEL, {"tint": COPPER * 0.95, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	var d := RandomNumberGenerator.new()
	d.seed = 7
	for i in 9:
		var a: float = TAU * float(i) / 9.0 + d.randf_range(-0.3, 0.3)
		var out := Vector3(0.0, cos(a), sin(a))
		var long_: float = d.randf_range(5.0, 10.5)
		var p: Vector3 = Vector3(-0.5, 0.0, 0.0) + out * 1.5
		var q: Vector3 = p + Vector3(long_ * 0.5, 0.0, 0.0) + out * d.randf_range(0.4, 1.6)
		var e: Vector3 = q + Vector3(long_ * 0.5, 0.0, 0.0) + out * d.randf_range(0.6, 3.2)
		_rod(p, q, 0.55, COPPER * d.randf_range(1.0, 1.7))
		_rod(q, e, 0.5, COPPER * d.randf_range(1.0, 1.7))

# ── 매달린 포탑 ─────────────────────────────────────────────
# 기둥에 붙은 둥근 받침(gun_base)은 가만히 있고, 총열(gun_tube)과 총몸(gun_body)이 축을 가운데로 돈다. 총열은 쏠 때 뒤로 물러난다.
# 총구가 왼쪽에서 아래를 지나 오른쪽까지 돌아서, 도는 것은 위아래가 같게 지었다. 원점은 모두 축이고 총구는 +x 쪽 38 이다.

func gun_base(at: Vector3) -> void:
	org = at
	_iron(Vector3(-9.0, -24.0, -10.0), Vector3(9.0, 24.0, -5.0), IRON * 0.9, 0.24, 1.6)
	for y in [-20.0, 20.0]:
		_iron(Vector3(-8.0, float(y) - 2.4, -6.0), Vector3(8.0, float(y) + 2.4, 5.8), IRON * 1.25, 0.28, 0.8)
		for x in [-5.6, 5.6]:
			_peg(Vector3(float(x), float(y), 6.0), 1.2, 0.6)
	_peg(Vector3(0.0, 0.0, -4.0), 19.0, 3.4, Kit.M.PAINT, {"tint": IRON * 1.05, "wear": 0.22, "r": 1.2, "takes": true, "seed": 81})
	_put(TORUS, Vector3(0.0, 0.0, 0.0), Vector3(18.4, 18.4, 1.4), Kit.M.PAINT, {"tint": IRON * 1.35, "wear": 0.30, "a": Vector4(1.4, 0.0, 0.0, 0.0)})
	for i in 10:
		var a: float = TAU * (float(i) + 0.5) / 10.0
		_peg(Vector3(cos(a) * 15.2, sin(a) * 15.2, -0.2), 1.2, 0.6)
	_peg(Vector3(0.0, 0.0, -0.4), 12.8, 0.8, Kit.M.PLAIN, {"tint": Color(0.020, 0.020, 0.021), "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)})

func gun_tube(at: Vector3) -> void:
	org = at
	_roll(Vector3(17.0, 0.0, 0.0), 3.4, 20.6, Kit.M.STEEL, {"tint": Color(0.200, 0.205, 0.215), "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	_roll(Vector3(20.0, 0.0, 0.0), 5.2, 7.4, Kit.M.PAINT, {"tint": IRON * 1.15, "wear": 0.26})
	for i in 4:
		for y in [-2.6, 2.6]:
			_black(Vector3(14.4 + 3.6 * float(i), float(y) - 0.9, 3.0), Vector3(16.4 + 3.6 * float(i), float(y) + 0.9, 5.4))
	_roll(Vector3(35.2, 0.0, 0.0), 5.0, 2.8, Kit.M.PAINT, {"tint": IRON * 1.0, "wear": 0.30, "r": 0.9})
	_roll(Vector3(31.4, 0.0, 0.0), 4.4, 0.8, Kit.M.PAINT, {"tint": IRON * 1.5, "wear": 0.3})
	for y in [-1.0, 1.0]:
		_black(Vector3(33.8, 2.6 * float(y) - 0.8, 3.6), Vector3(36.4, 2.6 * float(y) + 0.8, 5.2))

func gun_body(at: Vector3) -> void:
	org = at
	_put(RBOX, Vector3(-1.0, 0.0, 4.0), Vector3(15.0, 9.4, 5.6), Kit.M.PAINT, {"tint": IRON * 1.22, "wear": 0.26, "r": 2.2, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 84})
	_put(RBOX, Vector3(-14.6, 0.0, 4.0), Vector3(3.6, 7.0, 4.8), Kit.M.PAINT, {"tint": IRON * 0.86, "wear": 0.26, "r": 1.4})
	for i in 3:
		_black(Vector3(-17.0 + 1.9 * float(i), -5.0, 8.0), Vector3(-16.1 + 1.9 * float(i), 5.0, 8.9))
	for s in [-1.0, 1.0]:
		_roll(Vector3(8.0, 8.2 * s, 4.0), 2.3, 11.0, Kit.M.STEEL, {"tint": Color(0.34, 0.345, 0.35)})          # 반동을 받는 관
		_roll(Vector3(-1.0, 8.2 * s, 4.0), 3.1, 5.6, Kit.M.PAINT, {"tint": IRON * 1.0})
		_iron(Vector3(13.0, 8.2 * s - 3.0, 0.4), Vector3(15.6, 8.2 * s + 3.0, 8.0), IRON * 1.3, 0.3, 0.6)
		_peg(Vector3(-8.4, 5.6 * s, 9.8), 1.0, 0.5)
	# 눈. 어두운 테에 깊이 박힌 작은 유리다
	_peg(Vector3(6.4, 0.0, 9.6), 5.6, 0.9, Kit.M.PAINT, {"tint": DARK, "wear": 0.12, "r": 0.5})
	_glow(Kit.S.CYL, Vector3(6.4, 0.0, 10.2), Vector3(3.9, 0.7, 3.9), 0.8, {}, Vector3(90.0, 0.0, 0.0))
	_glow(Kit.S.BALL, Vector3(6.4, 0.0, 10.6), Vector3(2.2, 2.2, 1.0), 1.9)
	k.ball_light(_to(Vector3(6.4, 0.0, 13.0)), 1.0, Color.WHITE, 7.0)
	_peg(Vector3(-5.0, 0.0, 9.8), 3.6, 0.8, Kit.M.PAINT, {"tint": IRON * 1.5, "wear": 0.3})                    # 축의 볼트
	_peg(Vector3(-5.0, 0.0, 10.8), 1.8, 0.5, Kit.M.STEEL, {"tint": Parts.BARE * 0.7})

# ── 찍을 조각의 목록 ─────────────────────────────────────────

const HERE := Vector3(0.0, 400.0, 0.0)

# 입체로 쓰는 면. 둘레에 1px 를 비워 두고 찍는다(BakedDevice.RIM)
static func _face(name: String, make: String, args: Array, w: float, h: float, more: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"name": name, "make": "link", "args": [make, args], "at": Vector2(HERE.x, HERE.y), "box": Rect2(-w * 0.5 - 1.0, -h * 0.5 - 1.0, w + 2.0, h + 2.0), "dots": 3.0, "page": "link", "eye": HERE.y}
	row.merge(more, true)
	return row

static func _part(name: String, make: String, args: Array, box_: Rect2, more: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"name": name, "make": "link", "args": [make, args], "at": Vector2(HERE.x, HERE.y), "box": box_, "dots": 3.0, "page": "link", "eye": HERE.y}
	row.merge(more, true)
	return row

static func rows() -> Array:
	var out: Array = []
	var lit: Dictionary = {"own": true, "peak": 1.9}
	out.append(_face("case_front", "box", ["front", HERE], BOX.x, BOX.y, lit))
	out.append(_face("case_back", "box", ["back", HERE], BOX.x, BOX.y))
	out.append(_face("case_side", "box", ["left", HERE], BOX.z, BOX.y))
	out.append(_face("case_top", "box", ["top", HERE], BOX.x, BOX.z))
	out.append(_face("case_base", "box", ["base", HERE], BOX.x, BOX.z))
	for i in 3:
		out.append(_face("lid_%d" % i, "lid", ["front", i, HERE], LID.x, LID.y, lit))
	out.append(_face("lid_back", "lid", ["back", 0, HERE], LID.x, LID.y))
	out.append(_face("lid_side", "lid", ["left", 0, HERE], LID.z, LID.y))
	out.append(_face("lid_top", "lid", ["top", 0, HERE], LID.x, LID.z))
	out.append(_part("strap", "strap", ["front", HERE], Rect2(-19.0, -25.0, 38.0, 28.0)))
	out.append(_part("strap_side", "strap", ["left", HERE], Rect2(-8.0, -25.0, 16.0, 28.0)))
	out.append(_part("gland", "gland", [HERE], Rect2(-7.0, -9.0, 14.0, 11.0)))
	out.append(_part("pole", "pole", [0.0, HERE.y - 224.0, HERE.y + 288.0], Rect2(-10.0, 0.0, 20.0, 64.0), {"eye": HERE.y + 32.0}))
	out.append(_part("pole_end", "pole_end", [HERE], Rect2(-17.0, -16.0, 34.0, 18.0)))
	out.append(_part("head", "head", [HERE], Rect2(-19.0, -28.0, 38.0, 56.0), lit))
	out.append(_part("arm", "arm", [HERE], Rect2(-39.0, -11.0, 78.0, 36.0)))
	out.append(_part("cable", "cable", [HERE.y], Rect2(0.0, -6.0, RUN, 12.0), {"dots": 4.0, "own": true, "peak": 1.9}))
	out.append(_part("cable_ring", "ring", [HERE], Rect2(-6.0, -11.0, 12.0, 18.0)))
	out.append(_part("cable_rod", "hanger", [0.0, HERE.y - 200.0, HERE.y + 200.0], Rect2(-2.0, 0.0, 4.0, 32.0)))
	out.append(_part("cable_tip", "tip", [HERE], Rect2(-13.0, -8.0, 26.0, 16.0), {"dots": 4.0, "own": true, "peak": 1.9}))
	out.append(_part("gun_base", "gun_base", [HERE], Rect2(-22.0, -26.0, 44.0, 52.0)))
	out.append(_part("gun_tube", "gun_tube", [HERE], Rect2(-6.0, -8.0, 47.0, 16.0)))
	out.append(_part("gun_body", "gun_body", [HERE], Rect2(-21.0, -14.0, 43.0, 28.0), lit))
	return out
