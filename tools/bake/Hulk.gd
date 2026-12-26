extends RefCounted

# 막 3의 보스 SENTINEL 의 몸을 3D 로 짓는다. 한 장짜리 장면(StoryScene.gd 의 20번)과 게임이 움직이는 조각(Devices.gd 의 hulk)이 함께 쓴다.
#
# 어깨가 머리보다 높고 눈은 가는 틈 하나뿐인 무쇠 덩어리다. 다리 없이 허리 밑의 분사구로 뜨고, 두 팔 끝이 말뚝을 박는 망치다.
# 둥근 몸에 둥근 눈을 달았던 예전 모습은 장난감처럼 보여서 위압감이 없었다(2026-12-25 사용자). 그래서 네 가지를 지킨다.
#   둥근 덩어리를 쓰지 않는다, 눈은 작고 깊게 묻는다, 무기는 몸보다 크게 보인다, 무거운 것은 아래로 늘어진다.
#
# 단위는 게임의 1px, 원점은 몸이 떠 있을 때의 바닥이고 앞이 -x, y 는 아래가 + 다. 몸의 한가운데(맞는 자리의 가운데)가 MID 다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")

const MID := Vector3(8.0, -122.0, 0.0)
const NECK := Vector3(-42.0, -128.0, 0.0)
const SHOULDER := Vector3(-8.0, -160.0, 70.0)       # 앞팔의 어깨. 뒷팔은 z 의 부호가 반대다
const UPPER: float = 68.0                           # 어깨에서 팔꿈치까지

const REST: float = 0.296706                       # 늘 보이는 옆모습의 각도(17도)

const GUN := Color(0.062, 0.066, 0.077)
const WORN := Color(0.122, 0.129, 0.146)
const OCHRE := Color(0.260, 0.135, 0.018)
const SOOT := Color(0.010, 0.010, 0.012)
const HOT := Color(1.0, 0.34, 0.06)
const RED := Color(1.0, 0.045, 0.02)
# 때의 정도. 보스는 두 배 크기로 굽고 반으로 줄여 그려서, 벗겨진 칠의 무늬도 다른 그림의 절반 굵기로 줄어든다. 아래 숫자를
# 곱하지 않으면 보스만 겉면이 자글거려 다른 게임의 그림처럼 보인다(docs/design/art_style.md 의 '잔점'과 '얼룩').
const CARE: float = 0.26
const RUSTY: float = 0.20
const BARE := Vector4(-0.40, 0.0, 0.0, 0.0)          # 맨 쇠의 녹 점

var k: RefCounted
var org := Vector3.ZERO
var turn := Basis.IDENTITY
var big: float = 1.0
var eye_tint: Color = RED                           # 조각으로 찍을 때는 흰빛으로 두고 게임이 물들인다
var fire_tint: Color = HOT
var glow_mat: int = Kit.M.LAMP
# 옆모습에서는 보이지 않아 짓지 않은 안쪽 면까지 짓는다. 몸을 돌려 정면에 가깝게 찍을 때 켠다. 좌우가 같아야 정면에서 그림을 뒤집어도
# 이어져 보인다(HulkRig 는 왼쪽을 보는 각도만 굽고 오른쪽은 뒤집어 쓴다)
var both: bool = false

func _init(kit: RefCounted) -> void:
	k = kit

func _to(v: Vector3) -> Vector3:
	return org + turn * (v * big)

func _box(lo: Vector3, hi: Vector3, mat: int, o: Dictionary) -> void:
	var e: Dictionary = o.duplicate()
	e["quat"] = turn.get_rotation_quaternion()
	e["r"] = float(o.get("r", 0.6)) * big
	k.put(Kit.S.BOX, _to((lo + hi) * 0.5), (hi - lo).abs() * 0.5 * big, mat, e)

func _iron(lo: Vector3, hi: Vector3, round_: float, tint: Color = GUN, wear: float = 0.55) -> void:
	_box(lo, hi, Kit.M.PAINT, {"tint": tint, "wear": wear * CARE, "r": round_, "b": Vector4(RUSTY, 0.0, 0.0, 0.0), "seed": int(absf(lo.x * 7.0 + lo.y * 3.0 + lo.z)) % 97})

# 비스듬히 놓인 판. a 와 b 를 잇는 축으로 길고 w 와 d 가 반너비다.
# Kit.bar 는 화면을 기준으로 판을 세우므로 몸을 돌려도 판은 따라 돌지 않는다. 옆모습에서는 판이 그만큼(17도) 틀어져 있어도 보이지 않지만
# 정면에서는 투구의 챙이 비뚤어져 보인다. 몸을 돌려 찍을 때는 판도 함께 돌리고, 틀어진 것은 54도까지 차츰 바로잡는다.
func _plank(a: Vector3, b: Vector3, w: float, d: float, tint: Color = GUN, wear: float = 0.55, r: float = 1.4) -> void:
	var rest := Basis(Vector3.UP, REST * clampf((deg_to_rad(54.0) - turn.get_euler().y) / (deg_to_rad(54.0) - REST), 0.0, 1.0)) if both else turn
	var dir: Vector3 = rest * (b - a).normalized()
	var q := Quaternion(Vector3.UP, dir) if dir.dot(Vector3.UP) > -0.9999 else Quaternion(Vector3.RIGHT, PI)
	k.put(Kit.S.BOX, _to((a + b) * 0.5), Vector3(w, (b - a).length() * 0.5, d) * big, Kit.M.PAINT, {"quat": (turn * rest.inverse()).get_rotation_quaternion() * q if both else q, "tint": tint, "wear": wear * CARE, "r": r * big, "b": Vector4(RUSTY, 0.0, 0.0, 0.0), "seed": int(absf(a.x + b.y * 3.0 + a.z)) % 91})

func _rod(a: Vector3, b: Vector3, r: float, tint: Color = Color(0.30, 0.31, 0.33), mat: int = Kit.M.STEEL, wear: float = 0.3) -> void:
	k.bar(Kit.S.CYL, _to(a), _to(b), r * big, r * big, mat, {"tint": tint, "wear": wear * CARE, "b": BARE if mat == Kit.M.STEEL else Vector4.ZERO})

func _knob(at_: Vector3, r: float, tint: Color = WORN) -> void:
	k.put(Kit.S.BALL, _to(at_), Vector3(r, r, r) * big, Kit.M.STEEL, {"tint": tint, "wear": 0.5, "b": BARE})

# 네 점을 따라 부드럽게 휘는 굵은 호스
func _hose(a: Vector3, b: Vector3, c: Vector3, d: Vector3, r: float) -> void:
	var o: Dictionary = {"tint": Color(0.016, 0.016, 0.019), "b": Vector4(0.0, 1.0, 0.0, 0.0)}
	var was: Vector3 = a
	for i in range(1, 17):
		var now: Vector3 = a.bezier_interpolate(b, c, d, float(i) / 16.0)
		k.bar(Kit.S.CYL, _to(was), _to(now), r * big, r * big, Kit.M.PLAIN, o)
		k.put(Kit.S.BALL, _to(now), Vector3(r, r, r) * big, Kit.M.PLAIN, o)
		was = now

# 스스로 빛나는 것. 그늘을 만들지 않는다
func _slot(lo: Vector3, hi: Vector3, col: Color, power: float) -> void:
	var keep: int = k.kind
	k.kind = Kit.LENS
	_box(lo, hi, glow_mat, {"tint": col, "b": Vector4(power, 0.0, 0.0, 0.0), "r": 0.3})
	k.kind = keep

func _disc(a: Vector3, b: Vector3, r: float, col: Color, power: float) -> void:
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.bar(Kit.S.CYL, _to(a), _to(b), r * big, r * big, glow_mat, {"tint": col, "b": Vector4(power, 0.0, 0.0, 0.0)})
	k.kind = keep

# 몸 바깥에 붙은 것을 반대쪽에도 붙인다. make 는 z 의 부호를 받아 짓는다
func _sides(make: Callable) -> void:
	make.call(1.0)
	if both:
		make.call(-1.0)

# ── 몸통 ──────────────────────────────────────────────────

# broken 이 1 이면 옆판 한 장이 뜯겨 속이 비치고, 2 면 앞가슴까지 뜯겨 화로가 드러난다
func body(broken: int = 0) -> void:
	_iron(Vector3(-40.0, -160.0, -30.0 if both and broken > 1 else -44.0), Vector3(50.0, -112.0, 44.0 if broken < 2 else 30.0), 3.0)
	_iron(Vector3(-28.0, -114.0, -35.0), Vector3(40.0, -84.0, 35.0), 3.0, GUN * 0.7)
	if broken < 2:
		_plank(Vector3(-34.0, -158.0, 0.0), Vector3(-50.0, -118.0, 0.0), 7.0, 32.0, WORN, 0.75)
		_plank(Vector3(-50.0, -120.0, 0.0), Vector3(-26.0, -92.0, 0.0), 6.0, 27.0, WORN * 0.8, 0.75)
		_sides(_flank.bind(broken))
	else:
		_sides(_open_chest)
		_open_front()
	_sides(_grate)
	_back()

func _flank(s: float, broken: int) -> void:
	if broken == 0:
		_plank(Vector3(-20.0, -156.0, 44.0 * s), Vector3(-26.0, -120.0, 44.0 * s), 15.0, 3.0, WORN, 0.75)
	else:
		_torn_side(s)
	_plank(Vector3(20.0, -156.0, 44.0 * s), Vector3(16.0, -118.0, 44.0 * s), 17.0, 3.0, WORN * 0.85, 0.75)
	for y in [-150.0, -126.0]:
		for x in [6.0, 32.0]:
			_knob(Vector3(float(x), float(y), 47.5 * s), 2.4, Color(0.17, 0.175, 0.19))

# 옆구리의 화로. 살 사이로 속불이 보인다
func _grate(s: float) -> void:
	_iron(Vector3(-14.0, -112.0, 35.5 * s - 2.5), Vector3(32.0, -88.0, 35.5 * s + 2.5), 1.0, Color(0.008, 0.007, 0.007), 0.0)
	for i in 6:
		_slot(Vector3(-10.0 + 7.0 * float(i), -108.0, 38.0 * s - 0.6), Vector3(-6.6 + 7.0 * float(i), -92.0, 38.0 * s + 0.6), fire_tint, 2.6)

# 앞쪽 옆판이 뜯겨 나간 자리. 그을린 구멍 속으로 속불이 새고 판의 귀퉁이만 남는다
func _torn_side(s: float) -> void:
	_iron(Vector3(-37.0, -154.0, 44.0 * s - 1.0), Vector3(-8.0, -121.0, 44.0 * s + 1.0), 1.0, SOOT, 0.0)
	for e in [[-32.0, -150.0, -29.0, -127.0], [-24.0, -152.0, -22.0, -138.0], [-15.0, -141.0, -14.0, -125.0]]:
		_slot(Vector3(float(e[0]), float(e[1]), 45.4 * s - 0.4), Vector3(float(e[2]), float(e[3]), 45.4 * s + 0.4), fire_tint, 2.0)
	_plank(Vector3(-20.0, -158.0, 46.0 * s), Vector3(-24.0, -149.0, 47.0 * s), 13.0, 2.2, WORN, 0.95, 0.6)
	_plank(Vector3(-36.0, -140.0, 47.0 * s), Vector3(-10.0, -131.0, 48.0 * s), 1.8, 1.8, WORN * 0.8, 0.95, 0.4)
	_hose(Vector3(-13.0, -132.0, 46.0 * s), Vector3(-20.0, -118.0, 55.0 * s), Vector3(-10.0, -106.0, 56.0 * s), Vector3(-15.0, -92.0, 52.0 * s), 1.8)

# 판이 뜯긴 앞가슴. 부러진 갈빗대 사이로 화로가 타고, 끊어진 호스가 늘어진다
func _open_chest(s: float) -> void:
	_iron(Vector3(-36.0, -156.0, 31.0 * s - 2.0), Vector3(46.0, -116.0, 31.0 * s + 2.0), 1.0, SOOT, 0.0)
	_disc(Vector3(6.0, -136.0, 31.0 * s), Vector3(6.0, -136.0, 34.0 * s), 15.0, fire_tint, 3.4)
	for i in 7:      # 화로 앞의 날개. 불빛을 잘라 주어 하얀 동그라미로 보이지 않는다
		var a: float = TAU * float(i) / 7.0 + 0.2
		_plank(Vector3(6.0, -136.0, 36.0 * s) + Vector3(cos(a), sin(a), 0.0) * 4.0, Vector3(6.0, -136.0, 36.0 * s) + Vector3(cos(a + 0.35), sin(a + 0.35), 0.0) * 17.0, 1.5, 0.8, GUN * 0.7, 0.3, 0.3)
	k.bar(Kit.S.CYL, _to(Vector3(6.0, -136.0, 34.0 * s)), _to(Vector3(6.0, -136.0, 39.0 * s)), 5.0 * big, 5.0 * big, Kit.M.STEEL, {"tint": Color(0.10, 0.09, 0.085), "wear": 0.6})
	k.bar(Kit.S.TUBE, _to(Vector3(6.0, -136.0, 32.0 * s)), _to(Vector3(6.0, -136.0, 40.0 * s)), 20.0 * big, 20.0 * big, Kit.M.STEEL, {"tint": Color(0.12, 0.10, 0.095), "wear": 0.6, "a": Vector4(4.4 * big, 0.0, 0.0, 0.0)})
	for e in [[-30.0, -159.0, -25.0, -112.0, 4.0], [-15.0, -160.0, -13.0, -131.0, 3.6], [27.0, -160.0, 25.0, -112.0, 4.0], [41.0, -160.0, 40.0, -140.0, 3.6]]:
		_plank(Vector3(float(e[0]), float(e[1]), 41.0 * s), Vector3(float(e[2]), float(e[3]), 41.0 * s), float(e[4]), 2.6, WORN * 0.8, 0.95, 0.8)
	_hose(Vector3(-22.0, -128.0, 40.0 * s), Vector3(-30.0, -112.0, 50.0 * s), Vector3(-20.0, -96.0, 52.0 * s), Vector3(-26.0, -80.0, 48.0 * s), 2.0)
	_hose(Vector3(34.0, -138.0, 40.0 * s), Vector3(40.0, -120.0, 50.0 * s), Vector3(28.0, -106.0, 52.0 * s), Vector3(34.0, -86.0, 48.0 * s), 2.4)

func _open_front() -> void:
	_plank(Vector3(-40.0, -158.0, 0.0 if both else 6.0), Vector3(-45.0, -141.0, 0.0 if both else 4.0), 5.0, 25.0, WORN * 0.8, 0.95)      # 남은 앞판의 뿌리
	_plank(Vector3(-41.0, -106.0, 0.0), Vector3(-28.0, -92.0, 0.0), 5.0, 22.0, WORN * 0.7, 0.95)
	_slot(Vector3(-41.4, -134.0, -20.0), Vector3(-40.2, -112.0, 20.0), fire_tint, 1.5)
	if both:      # 정면에서는 통째로 빛나는 판으로 보이므로 살로 가른다
		for i in 6:
			_plank(Vector3(-42.4, -135.0, -17.5 + 7.0 * float(i)), Vector3(-42.4, -111.0, -17.5 + 7.0 * float(i)), 0.8, 1.7, GUN * 0.7, 0.3, 0.3)

# 등의 기관과 배기관
func _back() -> void:
	_iron(Vector3(24.0, -190.0, -34.0), Vector3(82.0, -126.0, 34.0), 4.0, GUN * 0.85)
	_sides(_louver)
	for i in 3:
		var z: float = -22.0 + 22.0 * float(i)
		_rod(Vector3(58.0, -184.0, z), Vector3(86.0, -232.0, z), 7.0, Color(0.075, 0.046, 0.032), Kit.M.RUST, 0.8)
		_rod(Vector3(80.0, -221.0, z), Vector3(87.5, -234.0, z), 8.6, Color(0.10, 0.10, 0.11), Kit.M.STEEL, 0.7)
		_disc(Vector3(87.0, -233.6, z), Vector3(87.8, -234.8, z), 6.4, fire_tint, 1.6)

func _louver(s: float) -> void:
	_iron(Vector3(30.0, -184.0, 35.5 * s - 2.5), Vector3(76.0, -132.0, 35.5 * s + 2.5), 1.6, WORN * 0.8, 0.7)
	for i in 6:
		_iron(Vector3(35.0 + 6.4 * float(i), -178.0, 38.5 * s - 1.5), Vector3(37.6 + 6.4 * float(i), -140.0, 38.5 * s + 1.5), 0.5, GUN * 0.6, 0.3)

# 허리 밑의 분사구. 다리 없이 이것으로 뜬다. 바닥에 내려앉을 때는 몸통 뒤로 접혀 들어간다(HulkRig)
func skirt() -> void:
	_rod(Vector3(8.0, -88.0, 0.0), Vector3(8.0, -66.0, 0.0), 24.0, Color(0.075, 0.078, 0.086), Kit.M.STEEL, 0.5)
	for i in 3:
		_rod(Vector3(8.0, -80.0 + 7.0 * float(i), 0.0), Vector3(8.0, -77.0 + 7.0 * float(i), 0.0), 26.5, Color(0.14, 0.145, 0.155), Kit.M.STEEL, 0.6)
	_rod(Vector3(8.0, -62.0, 0.0), Vector3(8.0, -46.0, 0.0), 31.0, Color(0.105, 0.108, 0.117), Kit.M.STEEL, 0.7)
	_disc(Vector3(8.0, -46.0, 0.0), Vector3(8.0, -44.6, 0.0), 27.0, fire_tint, 2.2)

# ── 머리 ──────────────────────────────────────────────────

# 어깨 사이에 파묻힌 작은 덩어리. 투구의 챙 밑에 가는 틈이 있고 그 속이 빛난다. broken 이 1 이면 챙과 턱이 뜯겨 눈이 그대로 드러난다
func head(broken: int = 0) -> void:
	_iron(Vector3(-84.0, -140.0, -19.0), Vector3(-40.0, -108.0, 19.0), 2.4, WORN * 0.7, 0.6)
	_iron(Vector3(-85.4, -133.0, -20.0), Vector3(-58.0, -124.6, 20.0), 0.6, Color(0.006, 0.005, 0.005), 0.0)
	_slot(Vector3(-86.2, -130.6, -17.0), Vector3(-85.2, -127.4, 17.0), eye_tint, 7.0)
	_sides(_temple)
	if broken == 0:
		_plank(Vector3(-36.0, -153.0, 0.0), Vector3(-96.0, -138.0, 0.0), 5.5, 24.0, WORN, 0.8)
		_plank(Vector3(-90.0, -124.0, 0.0), Vector3(-72.0, -100.0, 0.0), 5.0, 17.0, WORN * 0.9, 0.8)
		return
	_plank(Vector3(-36.0, -153.0, 0.0 if both else -4.0), Vector3(-62.0, -146.0, 0.0 if both else -4.0), 5.0, 19.0, WORN * 0.8, 0.95)
	_iron(Vector3(-80.0, -146.0, -12.0), Vector3(-52.0, -139.0, 12.0), 1.0, GUN * 0.7, 0.8)
	for e in [[-74.0, 8.0], [-66.0, -4.0], [-58.0, 10.0]]:
		_rod(Vector3(float(e[0]), -146.0, float(e[1])), Vector3(float(e[0]) + 3.0, -157.0, float(e[1]) + 2.0), 1.4, Color(0.12, 0.10, 0.09), Kit.M.RUST, 0.8)
	_sides(_loose)

# 머리 옆으로 이어지는 눈틈
func _temple(s: float) -> void:
	_slot(Vector3(-84.6, -130.6, 20.3 * s - 0.5), Vector3(-66.0, -127.4, 20.3 * s + 0.5), eye_tint, 7.0)
	for i in 3:
		_slot(Vector3(-63.0 + 4.4 * float(i), -129.8, 20.2 * s - 0.4), Vector3(-60.6 + 4.4 * float(i), -128.2, 20.2 * s + 0.4), eye_tint, 3.0)

func _loose(s: float) -> void:
	_hose(Vector3(-70.0, -110.0, 14.0 * s), Vector3(-78.0, -98.0, 22.0 * s), Vector3(-66.0, -88.0, 24.0 * s), Vector3(-72.0, -76.0, 20.0 * s), 1.6)

# ── 어깨와 팔 ─────────────────────────────────────────────

# 머리보다 높은 어깨. 겹친 판의 끝이 앞으로 내려온다. side 는 앞이 1, 뒤가 -1 이다
func shoulder(side: float) -> void:
	var z: float = 64.0 * side
	_iron(Vector3(-36.0, -196.0, z - 24.0), Vector3(32.0, -142.0, z + 24.0), 4.0, GUN * 1.1, 0.65)
	_plank(Vector3(30.0, -199.0, z), Vector3(-46.0, -190.0, z), 5.0, 27.0, WORN, 0.8)
	_plank(Vector3(-42.0, -192.0, z), Vector3(-56.0, -150.0, z), 5.0, 26.0, WORN, 0.85)
	_plank(Vector3(-47.0, -178.0, z), Vector3(-50.5, -167.0, z), 6.4, 26.6, OCHRE, 0.95)
	_sides(_boss_plate.bind(z))

func _boss_plate(s: float, z: float) -> void:
	_iron(Vector3(-24.0, -186.0, z + 25.0 * s - 2.0), Vector3(22.0, -154.0, z + 25.0 * s + 2.0), 1.2, WORN * 0.9, 0.8)
	for x in [-18.0, 16.0]:
		for y in [-180.0, -160.0]:
			_knob(Vector3(float(x), float(y), z + 27.5 * s), 2.2, Color(0.17, 0.175, 0.19))

# 판이 뜯겨 나간 어깨. 관절을 물고 있던 틀과 끊어진 볼트만 남는다
func stump() -> void:
	_iron(Vector3(-24.0, -184.0, 46.0), Vector3(20.0, -146.0, 82.0), 3.0, GUN * 0.8, 0.5)
	_plank(Vector3(-22.0, -186.0, 64.0), Vector3(-34.0, -170.0, 64.0), 3.0, 15.0, WORN * 0.7, 0.95, 0.8)
	_plank(Vector3(4.0, -190.0, 60.0), Vector3(24.0, -186.0, 60.0), 2.6, 13.0, WORN * 0.7, 0.95, 0.8)
	for e in [[-16.0, 56.0], [-4.0, 74.0], [12.0, 66.0]]:
		_rod(Vector3(float(e[0]), -184.0, float(e[1])), Vector3(float(e[0]) - 2.0, -194.0, float(e[1])), 1.6, Color(0.13, 0.10, 0.085), Kit.M.RUST, 0.8)
	_sides(_socket)

func _socket(s: float) -> void:
	_slot(Vector3(-14.0, -170.0, 64.0 + 18.4 * s - 0.4), Vector3(-2.0, -166.8, 64.0 + 18.4 * s + 0.4), fire_tint, 1.6)
	_slot(Vector3(4.0, -162.0, 64.0 + 18.4 * s - 0.4), Vector3(11.0, -159.4, 64.0 + 18.4 * s + 0.4), fire_tint, 1.4)
	_hose(Vector3(16.0, -176.0, 64.0 + 14.0 * s), Vector3(30.0, -168.0, 64.0 + 24.0 * s), Vector3(22.0, -150.0, 64.0 + 26.0 * s), Vector3(28.0, -136.0, 64.0 + 22.0 * s), 2.0)

const FRONT := Vector3(0.0, 0.0, 1.0)

# 위팔. sh 에서 el 까지 이어지고 뒤에 유압 통이 붙는다
func upper(sh: Vector3, el: Vector3) -> void:
	var up: Vector3 = (el - sh).normalized()
	_knob(sh, 19.0)
	_plank(sh, el, 11.5, 11.0, GUN * 0.9)
	_sides(func(s: float) -> void: _plank(sh + up * 16.0 + FRONT * 9.0 * s, el - up * 15.0 + FRONT * 9.0 * s, 8.0, 5.0, WORN, 0.7))
	var side: Vector3 = Vector3(-up.y, up.x, 0.0) * 14.0 + FRONT * (0.0 if both else 4.0)
	_rod(sh + side + up * 6.0, el + side - up * 4.0, 3.6)
	_rod(sh + side + up * 6.0, (sh + el) * 0.5 + side, 5.4, Color(0.085, 0.09, 0.10))
	_knob(el, 16.0)
	k.bar(Kit.S.CYL, _to(el - FRONT * 19.0), _to(el + FRONT * 19.0), 8.5 * big, 8.5 * big, Kit.M.STEEL, {"tint": Color(0.20, 0.205, 0.22), "wear": 0.5, "b": BARE})

# 아래팔의 통. 말뚝 박는 기계처럼 속에서 굵은 쇠봉이 나온다. el 에서 along 쪽으로 long_ 만큼이다
func barrel(el: Vector3, along: Vector3, long_: float) -> void:
	var off := Vector3(-along.y, along.x, 0.0)
	var mid: Vector3 = el + along * long_
	_plank(el - along * 26.0, mid, 24.0, 21.0, GUN, 0.6, 2.4)
	_plank(el - along * 29.0 + off * 5.0, el + along * 8.0 + off * 5.0, 27.0, 23.0, WORN, 0.75, 2.4)
	_plank(mid - along * 11.0, mid, 27.0, 24.0, WORN * 0.8, 0.8)
	_plank(mid - along * 19.0, mid - along * 13.0, 25.0, 22.0, OCHRE, 0.85)
	for i in 4:
		var a: Vector3 = el.lerp(mid, 0.26 + 0.13 * float(i))
		_plank(a, a + along * 2.8, 15.0, 22.2, SOOT, 0.2, 0.3)

# 통에서 나온 쇠봉과 그 옆의 가는 봉 둘
func piston(from: Vector3, along: Vector3, long_: float) -> void:
	var off := Vector3(-along.y, along.x, 0.0)
	for side in [-1.0, 1.0]:
		var o: Vector3 = off * 19.0 * float(side) + FRONT * (0.0 if both else 13.0)
		_rod(from + o, from + along * long_ + o * 0.92, 3.4)
	_rod(from, from + along * long_, 13.0, Color(0.34, 0.35, 0.37))

# 망치. 앞면은 닳아 번들거리고 옆에 노란 줄이 남아 있다
func hammer(at_: Vector3, along: Vector3) -> void:
	var off := Vector3(-along.y, along.x, 0.0)
	_plank(at_ - along * 18.0, at_ + along * 14.0, 35.0, 30.0, GUN * 1.15, 0.8, 2.6)
	_plank(at_ - along * 11.0, at_ - along * 1.0, 36.2, 31.2, OCHRE, 0.95)
	_plank(at_ + along * 14.0, at_ + along * 24.0, 38.5, 33.5, Color(0.19, 0.195, 0.21), 0.95, 1.8)
	for i in 5:
		var o: Vector3 = off * (-30.0 + 15.0 * float(i))
		_plank(at_ + along * 24.0 + o, at_ + along * 29.0 + o, 5.2, 31.0, Color(0.23, 0.235, 0.25), 0.9)

# 한 팔 전체(장면용). 게임에서는 조각이 따로 움직인다
func arm(sh: Vector3, el: Vector3, fist: Vector3) -> void:
	var along: Vector3 = (fist - el).normalized()
	upper(sh, el)
	barrel(el, along, el.distance_to(fist) * 0.62)
	piston(el.lerp(fist, 0.62) - along * 14.0, along, el.distance_to(fist) * 0.38 + 8.0)
	hammer(fist, along)
	_hose(sh + Vector3(18.0, 6.0, 12.0), sh + Vector3(30.0, 50.0, 20.0), el + Vector3(32.0, 0.0, 16.0), el + Vector3(6.0, 4.0, 18.0), 2.6)
	_hose(sh + Vector3(14.0, 10.0, 16.0), sh + Vector3(20.0, 58.0, 26.0), el + Vector3(22.0, -6.0, 22.0), el + Vector3(2.0, 2.0, 20.0), 2.0)

# ── 게임의 조각 ───────────────────────────────────────────

const DOWN := Vector3(0.0, 1.0, 0.0)
const WAIST := Vector3(8.0, -88.0, 0.0)

# 조각의 원점(관절)이 at_ 에 오게 놓고 짓는다. 팔은 모두 곧게 아래로 늘어뜨린 채 찍고 게임이 돌린다
func piece(what: String, broken: int, at_: Vector3) -> void:
	eye_tint = Color.WHITE
	fire_tint = Color.WHITE
	glow_mat = Kit.M.GLOW
	both = absf(turn.get_euler().y) > deg_to_rad(20.0)
	var joint: Vector3 = {"body": MID, "head": NECK, "skirt": WAIST, "shoulder": Vector3(SHOULDER.x, SHOULDER.y, 64.0) if both else SHOULDER, "stump": Vector3(SHOULDER.x, SHOULDER.y, 64.0) if both else SHOULDER, "shoulder_b": SHOULDER * Vector3(1.0, 1.0, -1.0)}.get(what, Vector3.ZERO)
	org = at_ - turn * joint * big
	match what:
		"body":
			body(broken)
			k.ball_light(_to(Vector3(8.0, -66.0, 0.0)), 16.0 * big, Color.WHITE, 26.0)
			_sides(func(s: float) -> void:
				k.ball_light(_to(Vector3(8.0, -100.0, 50.0 * s)), 6.0 * big, Color.WHITE, 16.0)
				if broken == 1:
					k.ball_light(_to(Vector3(-22.0, -138.0, 54.0 * s)), 6.0 * big, Color.WHITE, 16.0)
				elif broken > 1:
					k.ball_light(_to(Vector3(6.0, -136.0, 50.0 * s)), 10.0 * big, Color.WHITE, 28.0))
			if broken > 1:
				k.ball_light(_to(Vector3(-52.0, -124.0, 0.0)), 7.0 * big, Color.WHITE, 14.0)
		"skirt":
			skirt()
			k.ball_light(_to(Vector3(8.0, -36.0, 0.0)), 16.0 * big, Color.WHITE, 40.0)
			k.ball_light(_to(Vector3(-20.0, -40.0, 30.0)), 8.0 * big, Color.WHITE, 16.0)
		"stump":
			stump()
			_sides(func(s: float) -> void: k.ball_light(_to(Vector3(-4.0, -164.0, 64.0 + 26.0 * s)), 5.0 * big, Color.WHITE, 12.0))
		"head":
			head(broken)
			k.ball_light(_to(Vector3(-94.0, -128.0, 0.0 if both else 8.0)), 4.0 * big, Color.WHITE, 16.0)
			_sides(func(s: float) -> void: k.ball_light(_to(Vector3(-75.0, -128.0, 27.0 * s)), 3.0 * big, Color.WHITE, 8.0))
		"shoulder":
			shoulder(1.0)
		"shoulder_b":
			shoulder(-1.0)
		"upper":
			upper(Vector3.ZERO, DOWN * UPPER)
		"barrel":
			barrel(Vector3.ZERO, DOWN, 56.0)
		"piston":
			piston(Vector3.ZERO, DOWN, 60.0)
		"hammer":
			hammer(Vector3.ZERO, DOWN)
