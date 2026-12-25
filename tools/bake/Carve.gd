extends RefCounted

# 게임에서 입체로 놓이는 장치를 짓는 바탕. Link.gd(접속함과 케이블)와 Barrier.gd(셔터와 문과 들보)가 물려받는다.
#
# 입체로 놓이는 것은 상자의 여섯 면을 한 장씩 찍는다(BakedDevice.block). 면마다 몸 전체를 그쪽으로 돌려 놓고 찍으므로(turn) 이웃한 면의
# 모서리와 볼트가 서로 맞는다. 몸은 늘 같은 좌표로 짓고, 돌리는 일은 _to 와 _put 이 맡는다.
# 얼룩(k.mark)은 보는 쪽을 향한 면에만 칠할 수 있으므로, 칠은 그 면을 찍을 때만 부른다.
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

const IRON := Color(0.150, 0.156, 0.158)
const DARK := Color(0.052, 0.054, 0.060)
const HERE := Vector3(0.0, 400.0, 0.0)              # 조각을 찍는 자리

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

# ── 찍을 조각의 목록 ─────────────────────────────────────────

# 입체로 쓰는 면. 둘레에 1px 를 비워 두고 찍는다(BakedDevice.RIM)
static func face(page: String, name: String, make: String, args: Array, w: float, h: float, more: Dictionary = {}) -> Dictionary:
	return part(page, name, make, args, Rect2(-w * 0.5 - 1.0, -h * 0.5 - 1.0, w + 2.0, h + 2.0), more)

# 조각 하나를 찍는 줄. page 는 판의 이름이자 Devices.gd 에서 부를 함수의 이름이다
static func part(page: String, name: String, make: String, args: Array, box: Rect2, more: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"name": name, "make": page, "args": [make, args], "at": Vector2(HERE.x, HERE.y), "box": box, "dots": 3.0, "page": page, "eye": HERE.y, "dark": BakedDevice.DIM.get(page, 1.0)}
	row.merge(more, true)
	return row
