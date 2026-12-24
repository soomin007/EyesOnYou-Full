extends "res://tools/bake/ActsScene.gd"

# 이야기 화면의 3D 장면. tools/bake/story.py 가 TitleBake.gd 로 굽는다. 무엇이 어디에 있는지는 예전 그림(DisposalArt.gd, EndingArt.gd)을 따른다.
#
#   0        브리핑의 목표 카드에 놓인 드라이브
#   1 ~ 4    드라이브를 처리하는 화면(extract, destroy, conceal, leave)
#
# 드라이브는 어느 화면에서나 _drive 하나로 짓는다. 앞판(z 0)이 화면과 나란하면 눈이 어디에 있어도 같은 자리에 같은 크기로 보이므로,
# 처리 화면은 장마다 눈을 달리 두어도 드라이브의 앞판이 어긋나지 않는다.

const SEEN: Array[Vector2] = [Vector2(464.0, 264.0), Vector2(900.0, 232.0), Vector2(640.0, 226.0), Vector2(600.0, 196.0), Vector2(560.0, 300.0)]
const CYAN := Color(0.13, 0.76, 1.0)
const AMBER := Color(1.0, 0.50, 0.12)

var page: int = 0

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	eye = SEEN[page]
	s = Night.new(kit, 600.0 + eye.y - Kit.REST.y)
	match page:
		0: _card()
	if body.is_empty():            # 격자에는 몸이 하나 있어야 한다. 아무도 없는 화면에서는 담기만 하고 세우지 않는다
		who = 0
		_person(Vector3(0.0, 2000.0, 0.0), 200.0, 0.0, 0.0)

# to 를 비추는 네모난 등. from 에서 이만한 세기(e)가 닿는다. wide 는 등의 반 크기다
func _soft(from: Vector3, to: Vector3, wide: float, e: float, col: Color, group: int) -> void:
	var d: Vector3 = (to - from).normalized()
	var u: Vector3 = Vector3.UP.cross(d).normalized()
	k.rect_light(from, u * wide, d.cross(u).normalized() * wide, d, col, e * from.distance_squared_to(to) / (4.0 * wide * wide), 50.0, 84.0, group)

# ── 드라이브 ──────────────────────────────────────────────
# 서버에서 뽑아 손에 들고 나올 수 있게 만든 튼튼한 상자다. 단위는 처리 화면의 1px 이고 너비 192, 높이 116, 깊이 140 이다. 원점은 앞판의 가운데다.
# 앞판의 어두운 유리 너머에 VEIL 의 두 눈이 켜진다. 아래에는 서버에 꽂히던 금빛 단자와 작은 상태등이 있다.

var org := Vector3.ZERO
var turn := Basis.IDENTITY
var big: float = 1.0

const SHELL := Color(0.088, 0.098, 0.114)

func _to(v: Vector3) -> Vector3:
	return org + turn * (v * big)

# 드라이브의 좌표로 적는 상자. round 를 적으면 모서리가 진짜로 둥글다
func _db(lo: Vector3, hi: Vector3, mat: int, o: Dictionary = {}) -> void:
	var e: Dictionary = o.duplicate()
	var half: Vector3 = (hi - lo) * 0.5 * big
	e["quat"] = turn.get_rotation_quaternion()
	e["r"] = float(o.get("round", o.get("r", 0.6))) * big
	if o.has("round"):
		e["a"] = Vector4(half.y * 2.002, 0.0, 0.0, 0.0)
	k.put(Kit.S.PLATES if o.has("round") else Kit.S.BOX, _to((lo + hi) * 0.5), half, mat, e)

func _dr(a: Vector3, b: Vector3, r: float, mat: int, o: Dictionary = {}) -> void:
	k.bar(Kit.S.CYL, _to(a), _to(b), r * big, r * big, mat, o)

# 스스로 빛나는 유리. 빛은 부르는 쪽이 따로 단다
func _dglow(at_: Vector3, half: Vector3, col: Color, power: float) -> void:
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BALL, _to(at_), half * big, Kit.M.LAMP, {"quat": turn.get_rotation_quaternion(), "tint": col, "b": Vector4(power, 0.0, 0.0, 0.0)})
	k.kind = keep

# seen 은 두 눈의 밝기(0 이면 유리가 꺼져 있다), led 는 상태등의 밝기
func _drive(seen: float, led: float) -> void:
	var rubber: Dictionary = {"tint": Color(0.030, 0.033, 0.038), "wear": 0.0, "round": 7.0, "b": Vector4(0.0, 0.0, 0.1, 0.0)}      # b 의 셋째 값이 0.1 이면 윗면에 먼지가 앉지 않는다
	var iron: Dictionary = {"tint": Color(0.30, 0.31, 0.32), "wear": 0.3, "b": Vector4(-0.8, 0.0, 0.0, 0.0)}      # 녹슬지 않은 쇠
	_db(Vector3(-90.0, -53.0, -137.0), Vector3(90.0, 53.0, -3.0), Kit.M.PLAIN, {"tint": Color(0.012, 0.013, 0.015)})
	_db(Vector3(-96.0, -58.0, -26.0), Vector3(96.0, 58.0, 0.0), Kit.M.PAINT, {"tint": SHELL * 1.12, "wear": 0.34, "round": 9.0, "seed": 11})
	_db(Vector3(-95.0, -57.0, -140.0), Vector3(95.0, 57.0, -29.0), Kit.M.PAINT, {"tint": SHELL, "wear": 0.34, "round": 9.0, "seed": 12})
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var c := Vector3(84.0 * float(sx), 46.0 * float(sy), 0.0)
			for e in [[-35.0, 3.5], [-143.0, -112.0]]:      # 앞뒤의 네 귀를 감싼 고무
				_db(c + Vector3(-15.0, -15.0, float(e[0])), c + Vector3(15.0, 15.0, float(e[1])), Kit.M.PAINT, rubber)
			_dr(c + Vector3(0.0, 0.0, 2.0), c + Vector3(0.0, 0.0, 5.0), 4.2, Kit.M.STEEL, iron)
			_dr(c + Vector3(0.0, 0.0, 4.6), c + Vector3(0.0, 0.0, 5.3), 2.0, Kit.M.PLAIN, {"tint": Color(0.01, 0.01, 0.012)})
	# 유리와 둘레의 테
	var rim: Dictionary = {"tint": Color(0.050, 0.055, 0.064), "wear": 0.25, "r": 1.6}
	_db(Vector3(-71.0, -34.0, -2.0), Vector3(71.0, -27.0, 5.0), Kit.M.PAINT, rim)
	_db(Vector3(-71.0, 27.0, -2.0), Vector3(71.0, 34.0, 5.0), Kit.M.PAINT, rim)
	_db(Vector3(-71.0, -27.0, -2.0), Vector3(-64.0, 27.0, 5.0), Kit.M.PAINT, rim)
	_db(Vector3(64.0, -27.0, -2.0), Vector3(71.0, 27.0, 5.0), Kit.M.PAINT, rim)
	_db(Vector3(-64.0, -27.0, -2.0), Vector3(64.0, 27.0, 1.0), Kit.M.PANE, {"tint": Color(0.02, 0.022, 0.026), "b": Vector4(0.0, 0.0, 0.10, 1.0), "r": 0.1})
	if seen > 0.0:
		for sx in [-1.0, 1.0]:
			_dglow(Vector3(17.0 * float(sx), 0.0, 1.0), Vector3(6.4, 10.6, 1.8), CYAN, 1.9 * seen)
			_dglow(Vector3(17.0 * float(sx), 0.0, 2.0), Vector3(3.6, 7.4, 1.8), Color(0.62, 0.95, 1.0), 2.6 * seen)
			k.ball_light(_to(Vector3(17.0 * float(sx), 0.0, 9.0)), 6.0 * big, CYAN, 11.0 * seen, G.EYE)
	# 단자와 상태등
	_db(Vector3(-43.0, 38.5, -2.0), Vector3(43.0, 54.0, 0.8), Kit.M.PLAIN, {"tint": Color(0.010, 0.011, 0.013)})
	for i in 9:
		var x: float = -38.0 + 8.8 * float(i)
		_db(Vector3(x, 41.0, 0.0), Vector3(x + 4.8, 51.0, 2.2), Kit.M.STEEL, {"tint": Color(0.80, 0.54, 0.22), "r": 0.5})
	_dr(Vector3(57.0, 45.0, -1.0), Vector3(57.0, 45.0, 1.6), 5.0, Kit.M.STEEL, {"tint": Color(0.16, 0.165, 0.17)})
	if led > 0.0:
		_dglow(Vector3(57.0, 45.0, 1.6), Vector3(3.4, 3.4, 2.0), AMBER, 5.0 * led)
		k.ball_light(_to(Vector3(57.0, 45.0, 8.0)), 3.0 * big, AMBER, 26.0 * led, G.EYE2)
	else:
		k.put(Kit.S.BALL, _to(Vector3(57.0, 45.0, 1.6)), Vector3(3.4, 3.4, 2.0) * big, Kit.M.PLAIN, {"tint": Color(0.10, 0.052, 0.018)})
	# 윗면. 접히는 손잡이와 열을 내보내는 살, 글을 지운 이름표
	var z: float = -74.0
	for sx in [-1.0, 1.0]:
		_db(Vector3(46.0 * float(sx) - 8.0, -65.0, z - 10.0), Vector3(46.0 * float(sx) + 8.0, -56.0, z + 10.0), Kit.M.PAINT, {"tint": SHELL * 0.7, "wear": 0.4, "r": 1.6})
		_dr(Vector3(46.0 * float(sx) - 10.0, -61.5, z), Vector3(46.0 * float(sx) + 10.0, -61.5, z), 2.6, Kit.M.STEEL, iron)
		for i in 5:
			var x: float = 60.0 * float(sx) + 6.4 * float(i) * float(sx)
			_db(Vector3(x - 1.5, -62.0, -132.0), Vector3(x + 1.5, -56.0, -38.0), Kit.M.PAINT, {"tint": SHELL * 0.8, "wear": 0.4, "r": 0.8, "seed": 20 + i})
		for i in 6:
			_db(Vector3(minf(94.0 * float(sx), 99.0 * float(sx)), -30.0 + 11.0 * float(i), -106.0), Vector3(maxf(94.0 * float(sx), 99.0 * float(sx)), -27.0 + 11.0 * float(i), -40.0), Kit.M.PAINT, {"tint": SHELL * 0.8, "wear": 0.4, "r": 0.8, "seed": 30 + i})
	st.run([_to(Vector3(-46.0, -58.0, z)), _to(Vector3(-46.0, -71.0, z)), _to(Vector3(46.0, -71.0, z)), _to(Vector3(46.0, -58.0, z))], 3.8 * big, {"bend": 9.0 * big, "mat": Kit.M.STEEL, "tint": Color(0.26, 0.27, 0.28), "wear": 0.3, "b": Vector4(-0.8, 0.0, 0.0, 0.0)})
	_dr(Vector3(-27.0, -71.0, z), Vector3(27.0, -71.0, z), 5.8, Kit.M.RUBBER, {"tint": Color(0.032, 0.035, 0.040)})
	_db(Vector3(-38.0, -57.8, -56.0), Vector3(38.0, -56.4, -34.0), Kit.M.PLAIN, {"tint": Color(0.36, 0.37, 0.36), "r": 0.3})
	for e in [[-33.0, -51.0, 26.0], [-33.0, -45.0, 44.0], [-33.0, -39.0, 18.0]]:
		_db(Vector3(float(e[0]), -58.1, float(e[1]) - 1.4), Vector3(float(e[0]) + float(e[2]), -57.4, float(e[1]) + 1.4), Kit.M.PLAIN, {"tint": Color(0.07, 0.075, 0.08), "r": 0.1})
	_db(Vector3(18.0, -58.1, -52.0), Vector3(33.0, -57.4, -38.0), Kit.M.PLAIN, {"tint": Color(0.09, 0.095, 0.10), "r": 0.1})

# ── 0. 목표 카드 ──────────────────────────────────────────
# 어두운 작업대에 놓인 드라이브를 비스듬히 위에서 본다. 유리는 꺼져 있고 상태등만 켜져 있다. 카드(232x132)의 네 배로 짓는다.

func _card() -> void:
	var tip := Basis(Vector3.RIGHT, deg_to_rad(-30.0))
	org = Vector3(438.0, 314.0, 0.0)
	big = 2.62
	turn = tip
	_as("table", func() -> void:
		_db(Vector3(-900.0, 61.0, -900.0), Vector3(900.0, 80.0, 400.0), Kit.M.PLAIN, {"tint": Color(0.018, 0.021, 0.026), "seed": 4, "b": Vector4(0.0, 1.0, 0.0, 0.5)}))
	turn = tip * Basis(Vector3.UP, deg_to_rad(-26.0))
	_as("drive", _drive.bind(0.0, 1.0))
	_soft(Vector3(-260.0, -900.0, 700.0), Vector3(464.0, 264.0, 0.0), 260.0, 2.5, Color(0.86, 0.93, 1.0), G.LAMP)
	_soft(Vector3(-300.0, 60.0, 1200.0), Vector3(464.0, 264.0, 0.0), 200.0, 1.3, Color(1.0, 0.90, 0.78), G.LAMP)
	_soft(Vector3(1500.0, -500.0, -500.0), Vector3(464.0, 264.0, 0.0), 160.0, 3.6, Color(0.46, 0.76, 1.0), G.LAMP)
	st.skylight(-400.0, 1400.0, 200.0, 0.10, {"group": G.SKY})
