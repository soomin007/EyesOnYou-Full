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
		1: _case()
		2: _furnace()
		3: _pocket()
		4: _pedestal()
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

# ── 1. 반출 ───────────────────────────────────────────────
# 운반 상자에 담긴 드라이브. 뒤로 열 걸음쯤 떨어진 벽에 짐이 드나드는 문이 열려 있고 아침 해가 그 문으로 낮게 들어온다.
# 문 너머의 하늘과 산은 story.py 가 그려 넣는다. 드라이브의 너비를 30cm 로 보아 1m 가 640 이다.

const SUN := Color(1.0, 0.72, 0.42)
const BENCH: float = 430.0       # 작업대의 윗면
const GATE_Z: float = -6500.0    # 문이 난 벽
const GROUND: float = 910.0

func _gate_hole() -> Rect2:
	var a := Vector2(_x(978.0, GATE_Z), _y(150.0, GATE_Z))
	return Rect2(a, Vector2(_x(1156.0, GATE_Z) - a.x, GROUND - a.y))

func _case() -> void:
	org = Vector3(640.0, 304.0, 0.0)
	_as("room", _dock)
	_as("bench", _bench)
	_as("case", _carry_box)
	_as("drive", _drive.bind(1.0, 0.0))
	# 문으로 든 아침 해. 바닥과 작업대를 낮게 스친다
	var g: Rect2 = _gate_hole()
	var from := Vector3(g.get_center().x + 700.0, g.position.y - 900.0, GATE_Z - 6000.0)
	_soft(from, Vector3(760.0, BENCH, 40.0), 420.0, 4.0, SUN, G.LAMP)
	_soft(Vector3(2500.0, -260.0, -520.0), Vector3(640.0, 304.0, 0.0), 200.0, 13.0, SUN, G.LAMP)      # 문빛이 옆벽에 튕겨 상자의 오른쪽에 닿는 몫
	_soft(Vector3(1700.0, -500.0, 1200.0), Vector3(640.0, 330.0, 0.0), 300.0, 0.62, Color(1.0, 0.84, 0.66), G.SKY)
	_soft(Vector3(-900.0, -300.0, 900.0), Vector3(640.0, 330.0, 0.0), 300.0, 0.52, Color(0.60, 0.77, 1.0), G.SKY)
	_soft(Vector3(-600.0, -2300.0, -2600.0), Vector3(-900.0, 200.0, GATE_Z), 900.0, 0.17, Color(0.66, 0.80, 1.0), G.SKY)      # 뒷벽에 닿는 옅은 빛
	_soft(Vector3(4300.0, -1500.0, -3300.0), Vector3(2600.0, 200.0, GATE_Z), 700.0, 0.20, Color(1.0, 0.86, 0.68), G.SKY)
	k.rect_light(Vector3(g.get_center().x, g.get_center().y, GATE_Z + 40.0), Vector3(g.size.x * 0.5, 0.0, 0.0), Vector3(0.0, g.size.y * 0.5, 0.0), Vector3(0.0, 0.0, 1.0), Color(0.92, 0.92, 0.94), 3.4, 80.0, 89.0, G.MOON)      # 문밖의 하늘빛

func _dock() -> void:
	var g: Rect2 = _gate_hole()
	var steel: Dictionary = {"tint": COLD * 0.9, "wear": 0.34, "r": 6.0, "b": Vector4(0.55, 0.0, 0.0, 0.0), "takes": true}
	st.wall_with(-6500.0, 5200.0, -2600.0, GROUND + 60.0, GATE_Z, Kit.M.CONCRETE, {"tint": CONC * 0.62, "b": Vector4(1280.0, 860.0, 0.6, 0.5), "wear": 0.6, "r": 6.0, "seed": 5, "takes": true}, [g], 320.0)
	# 벽에 댄 쇠판. 줄마다 이음매가 어긋난다
	var d: RandomNumberGenerator = st.dice(Vector3(3.0, 7.0, 1.0))
	for row in [[-1500.0, -700.0], [-690.0, -20.0], [-10.0, 560.0]]:
		var x: float = -6400.0 + d.randf_range(0.0, 700.0)
		while x < 5000.0:
			var w: float = d.randf_range(760.0, 1500.0)
			if x + w < g.position.x - 120.0 or x > g.end.x + 120.0:
				k.block(Vector3(x, float(row[0]), GATE_Z), Vector3(x + w - 26.0, float(row[1]) - 14.0, GATE_Z + 26.0), Kit.M.PAINT, steel.merged({"tint": COLD * d.randf_range(0.62, 0.92), "seed": d.randi() % 90}, true))
			x += w
	# 문틀과 옆으로 밀어 연 문짝, 그것이 매달린 레일
	var frame: Dictionary = {"tint": Color(0.110, 0.116, 0.128), "wear": 0.5, "r": 5.0}
	for x in [g.position.x - 46.0, g.end.x]:
		k.block(Vector3(float(x), g.position.y - 60.0, GATE_Z - 40.0), Vector3(float(x) + 46.0, GROUND, GATE_Z + 60.0), Kit.M.PAINT, frame)
	k.block(Vector3(g.position.x - 46.0, g.position.y - 60.0, GATE_Z - 40.0), Vector3(g.end.x + 46.0, g.position.y, GATE_Z + 60.0), Kit.M.PAINT, frame)
	k.block(Vector3(g.position.x - 1260.0, g.position.y - 130.0, GATE_Z + 50.0), Vector3(g.end.x + 160.0, g.position.y - 90.0, GATE_Z + 110.0), Kit.M.PAINT, frame)
	k.block(Vector3(g.position.x - 1180.0, g.position.y - 80.0, GATE_Z + 66.0), Vector3(g.position.x - 60.0, GROUND - 26.0, GATE_Z + 104.0), Kit.M.PAINT, {"tint": Color(0.086, 0.098, 0.108), "wear": 0.6, "r": 5.0, "seed": 8, "takes": true})
	for i in 4:
		k.block(Vector3(g.position.x - 1130.0, g.position.y + 40.0 + 260.0 * float(i), GATE_Z + 104.0), Vector3(g.position.x - 110.0, g.position.y + 66.0 + 260.0 * float(i), GATE_Z + 124.0), Kit.M.PAINT, {"tint": Color(0.070, 0.080, 0.090), "wear": 0.6, "r": 4.0})
	k.block(Vector3(-6500.0, GROUND, GATE_Z - 60.0), Vector3(5200.0, GROUND + 60.0, 900.0), Kit.M.CONCRETE, {"tint": CONC * 0.70, "b": Vector4(1900.0, 0.0, 0.5, 0.5), "wear": 0.6, "r": 0.0, "seed": 3, "takes": true})
	# 기둥 둘과 벽 앞에 쌓아 둔 짐
	for e in [[-1900.0, -4300.0], [-4100.0, -4300.0], [3300.0, -4300.0]]:
		for q in [[-120.0, 120.0, 0.0, 34.0], [-22.0, 22.0, 34.0, 206.0], [-120.0, 120.0, 206.0, 240.0]]:
			k.block(Vector3(float(e[0]) + float(q[0]), -2600.0, float(e[1]) + float(q[2])), Vector3(float(e[0]) + float(q[1]), GROUND, float(e[1]) + float(q[3])), Kit.M.PAINT, steel.merged({"tint": COLD * 0.66}, true))
	for e in [[-3300.0, 560.0, 470.0, 0.0, 0], [-2700.0, 470.0, 430.0, 4.0, 1], [-3080.0, 430.0, 380.0, -7.0, 2], [2700.0, 520.0, 520.0, 3.0, 0]]:
		var base_: float = GROUND if int(e[4]) != 2 else GROUND - 474.0
		k.put(Kit.S.BOX, Vector3(float(e[0]), base_ - float(e[2]) * 0.5, -5700.0), Vector3(float(e[1]) * 0.5, float(e[2]) * 0.5, 230.0), Kit.M.WOOD if int(e[4]) != 1 else Kit.M.PAINT, {"rot": Vector3(0.0, float(e[3]), 0.0), "tint": Color(0.150, 0.118, 0.080) if int(e[4]) != 1 else Color(0.070, 0.082, 0.086), "wear": 0.7, "r": 5.0, "seed": 40 + int(e[4]), "takes": true})

func _bench() -> void:
	k.block(Vector3(-900.0, BENCH, -430.0), Vector3(2200.0, BENCH + 20.0, 340.0), Kit.M.PAINT, {"tint": Color(0.046, 0.050, 0.057), "wear": 0.36, "r": 3.0, "seed": 27, "takes": true, "b": Vector4(0.4, 0.0, 0.16, 0.0)})
	k.block(Vector3(-900.0, BENCH + 20.0, -410.0), Vector3(2200.0, BENCH + 90.0, 322.0), Kit.M.PAINT, _paint(DARK, 0.6))
	k.mark(Kit.K.SCUFF, Vector3(980.0, BENCH, 120.0), Vector2(240.0, 90.0), Kit.F.TOP, Color(0.04, 0.042, 0.045), 0.5, Vector4(9.0, 0.0, 0.0, 0.0))

# 운반 상자. 드라이브 모양으로 파낸 완충재가 들어 있고 뚜껑은 뒤로 젖혀져 있다
func _carry_box() -> void:
	var shell := Color(0.100, 0.108, 0.120)
	var a := Vector3(416.0, 350.0, -192.0)
	var b := Vector3(864.0, BENCH, 44.0)
	var hard: Dictionary = {"tint": shell, "wear": 0.42, "r": 3.0, "seed": 14}
	k.block(Vector3(a.x, a.y, b.z - 11.0), b, Kit.M.PAINT, hard)
	k.block(a, Vector3(b.x, b.y, a.z + 11.0), Kit.M.PAINT, hard)
	k.block(a, Vector3(a.x + 11.0, b.y, b.z), Kit.M.PAINT, hard)
	k.block(Vector3(b.x - 11.0, a.y, a.z), b, Kit.M.PAINT, hard)
	k.block(Vector3(a.x - 3.0, a.y - 3.0, b.z - 14.0), Vector3(b.x + 3.0, a.y + 7.0, b.z + 4.0), Kit.M.STEEL, {"tint": Color(0.24, 0.25, 0.26), "wear": 0.3, "r": 2.0, "b": Vector4(-0.8, 0.0, 0.0, 0.0)})      # 아가리에 두른 쇠테
	for x in [a.x - 3.0, b.x - 8.0]:
		k.block(Vector3(float(x), a.y - 3.0, a.z), Vector3(float(x) + 11.0, a.y + 7.0, b.z), Kit.M.STEEL, {"tint": Color(0.24, 0.25, 0.26), "wear": 0.3, "r": 2.0, "b": Vector4(-0.8, 0.0, 0.0, 0.0)})
	# 완충재. 드라이브의 둘레는 울퉁불퉁한 스펀지다
	var foam: Dictionary = {"tint": Color(0.050, 0.054, 0.060), "r": 1.0}
	k.block(Vector3(a.x + 11.0, 366.0, a.z + 11.0), Vector3(b.x - 11.0, b.y - 4.0, b.z - 11.0), Kit.M.PLAIN, foam)
	for e in [[a.x + 11.0, 538.0], [742.0, b.x - 11.0]]:
		k.block(Vector3(float(e[0]), 357.0, a.z + 11.0), Vector3(float(e[1]), 368.0, b.z - 11.0), Kit.M.PLAIN, foam)
		var x: float = float(e[0]) + 13.0
		while x < float(e[1]) - 6.0:
			for i in 9:
				k.put(Kit.S.BALL, Vector3(x + (6.0 if i % 2 == 1 else 0.0), 359.0, a.z + 24.0 + 24.0 * float(i)), Vector3(11.0, 9.0, 11.0), Kit.M.PLAIN, foam)
			x += 25.0
	# 뚜껑. 뒤 모서리의 경첩에 걸려 서른 도쯤 뒤로 누웠다
	var hinge := Vector3(640.0, a.y - 1.0, a.z - 4.0)
	var lean := Basis(Vector3.RIGHT, deg_to_rad(33.0))
	var long_: float = 226.0
	var lid := func(lo: Vector3, hi: Vector3, mat: int, o: Dictionary) -> void:
		k.put(Kit.S.BOX, hinge + lean * ((lo + hi) * 0.5), (hi - lo) * 0.5, mat, o.merged({"quat": lean.get_rotation_quaternion()}))
	lid.call(Vector3(-224.0, -long_, -34.0), Vector3(224.0, 0.0, -24.0), Kit.M.PAINT, hard)
	for e in [[Vector3(-224.0, -long_, -34.0), Vector3(224.0, -long_ + 12.0, 0.0)], [Vector3(-224.0, -12.0, -34.0), Vector3(224.0, 0.0, 0.0)], [Vector3(-224.0, -long_, -34.0), Vector3(-212.0, 0.0, 0.0)], [Vector3(212.0, -long_, -34.0), Vector3(224.0, 0.0, 0.0)]]:
		lid.call(e[0], e[1], Kit.M.PAINT, hard)
	lid.call(Vector3(-212.0, -long_ + 12.0, -25.0), Vector3(212.0, -12.0, -16.0), Kit.M.PLAIN, foam)
	for r in 7:
		for c in 15:
			var x: float = -196.0 + 28.0 * float(c) + (14.0 if r % 2 == 1 else 0.0)
			if x < 204.0:
				k.put(Kit.S.BALL, hinge + lean * Vector3(x, -long_ + 28.0 + 28.0 * float(r), -15.0), Vector3(13.0, 13.0, 9.0), Kit.M.PLAIN, foam.merged({"quat": lean.get_rotation_quaternion()}))
	for x in [-150.0, 0.0, 150.0]:
		k.bar(Kit.S.CYL, hinge + Vector3(float(x) - 26.0, 0.0, 0.0), hinge + Vector3(float(x) + 26.0, 0.0, 0.0), 5.0, 5.0, Kit.M.STEEL, {"tint": Color(0.22, 0.23, 0.24)})
	# 앞의 걸쇠 둘과 손잡이
	var bright: Dictionary = {"tint": Color(0.36, 0.37, 0.38), "wear": 0.3, "r": 1.6, "b": Vector4(-0.8, 0.0, 0.0, 0.0)}
	for x in [507.0, 773.0]:
		k.block(Vector3(float(x) - 21.0, 356.0, b.z), Vector3(float(x) + 21.0, 392.0, b.z + 5.0), Kit.M.STEEL, bright)
		k.block(Vector3(float(x) - 15.0, 366.0, b.z + 4.0), Vector3(float(x) + 15.0, 388.0, b.z + 9.0), Kit.M.STEEL, bright)
		k.bar(Kit.S.CYL, Vector3(float(x) - 21.0, 361.0, b.z + 6.0), Vector3(float(x) + 21.0, 361.0, b.z + 6.0), 3.6, 3.6, Kit.M.STEEL, bright)
	for x in [596.0, 684.0]:
		k.block(Vector3(float(x) - 9.0, 382.0, b.z), Vector3(float(x) + 9.0, 402.0, b.z + 9.0), Kit.M.PAINT, _paint(shell * 0.6, 0.5))
	st.run([Vector3(596.0, 392.0, b.z + 8.0), Vector3(596.0, 410.0, b.z + 10.0), Vector3(684.0, 410.0, b.z + 10.0), Vector3(684.0, 392.0, b.z + 8.0)], 3.6, {"bend": 8.0, "mat": Kit.M.STEEL, "tint": Color(0.26, 0.27, 0.28), "b": Vector4(-0.8, 0.0, 0.0, 0.0)})
	k.bar(Kit.S.CYL, Vector3(612.0, 410.0, b.z + 10.0), Vector3(668.0, 410.0, b.z + 10.0), 6.4, 6.4, Kit.M.RUBBER, {"tint": Color(0.035, 0.037, 0.040)})
	for sx in [-1.0, 1.0]:      # 앞의 두 모서리를 감싼 고무
		var x: float = 640.0 + 217.0 * float(sx)
		k.put(Kit.S.PLATES, Vector3(x, 392.0, b.z - 6.0), Vector3(13.0, 38.0, 15.0), Kit.M.PAINT, {"tint": Color(0.030, 0.033, 0.038), "r": 7.0, "a": Vector4(76.1, 0.0, 0.0, 0.0), "wear": 0.0, "b": Vector4(0.0, 0.0, 0.1, 0.0)})

# ── 2. 파기 ───────────────────────────────────────────────
# 소각로의 아가리를 바로 앞에서 본다. 벽(z 150)에 뚫린 둥근 아가리 속은 벽돌을 두른 굴이고, 드라이브는 쇠살대 위에 놓여 있다.
# 불꽃은 게임이 그린다(fire.gdshader). 여기서는 불이 비춘 빛만 담는다.

const FIRE := Color(1.0, 0.30, 0.060)
const MOUTH_Z: float = 150.0
const MOUTH_R: float = 232.0
const MOUTH_Y: float = 410.0     # 둥근 천장의 가운데
const RAKE: float = 366.0        # 쇠살대의 윗면

func _furnace() -> void:
	org = Vector3(640.0, 304.0, 0.0)
	_as("inside", _vault)
	_as("drive", _drive.bind(0.62, 0.0))
	_as("front", _mouth)
	# 살대 밑의 불과 드라이브 뒤의 불, 아가리 바로 안쪽의 불
	k.rect_light(Vector3(640.0, RAKE + 70.0, -120.0), Vector3(215.0, 0.0, 0.0), Vector3(0.0, 0.0, 200.0), Vector3(0.0, -1.0, 0.0), FIRE, 5.0, 70.0, 89.0, G.LAMP)
	k.ball_light(Vector3(500.0, 340.0, -250.0), 44.0, FIRE, 26.0, G.LAMP)
	k.ball_light(Vector3(790.0, 344.0, -260.0), 44.0, FIRE, 26.0, G.LAMP)
	k.ball_light(Vector3(560.0, 410.0, 96.0), 26.0, FIRE, 40.0, G.LAMP)
	k.ball_light(Vector3(724.0, 412.0, 92.0), 26.0, FIRE, 40.0, G.LAMP)
	k.ball_light(Vector3(640.0, 330.0, 330.0), 60.0, FIRE, 9.0, G.GLOW)      # 아가리 밖으로 새어 벽과 테에 닿는 몫
	_soft(Vector3(200.0, -900.0, 1100.0), Vector3(640.0, 300.0, 150.0), 320.0, 0.16, Color(0.62, 0.76, 1.0), G.SKY)

func _vault() -> void:
	var brick: Dictionary = {"tint": Color(0.340, 0.170, 0.095), "b": Vector4(30.0, 13.0, 0.6, 0.5), "wear": 0.7, "r": 0.0, "seed": 9, "takes": true}
	var deep: float = -430.0
	var r: float = MOUTH_R + 22.0
	k.put(Kit.S.ARCH, Vector3(640.0, MOUTH_Y - (r + 30.0) * 0.5, (MOUTH_Z + deep) * 0.5), Vector3(r + 30.0, (r + 30.0) * 0.5, (MOUTH_Z - deep) * 0.5), Kit.M.BRICK, brick.merged({"a": Vector4(30.0, r + 30.0, 0.0, 0.0)}, true))
	for sx in [-1.0, 1.0]:
		var x: float = 640.0 + (r + 15.0) * float(sx)
		k.block(Vector3(x - 15.0, MOUTH_Y, deep), Vector3(x + 15.0, 560.0, MOUTH_Z), Kit.M.BRICK, brick)
	k.block(Vector3(300.0, 100.0, deep - 40.0), Vector3(980.0, 560.0, deep), Kit.M.BRICK, brick.merged({"seed": 21}, true))
	k.block(Vector3(300.0, 520.0, deep), Vector3(980.0, 560.0, MOUTH_Z), Kit.M.GRAVEL, {"tint": Color(0.10, 0.09, 0.085), "seed": 6})
	# 쇠살대. 앞뒤로 놓인 살을 가로보 셋이 받친다. 불에 닿은 살은 붉게 달았다
	for i in 16:
		var x: float = 640.0 + (float(i) - 7.5) * 31.0
		k.block(Vector3(x - 4.4, RAKE, deep + 6.0), Vector3(x + 4.4, RAKE + 12.0, 128.0), Kit.M.PAINT, {"tint": Color(0.56, 0.120, 0.030), "wear": 0.0, "r": 1.4, "b": Vector4(0.0, 0.0, 0.30 + 0.09 * absf(sin(float(i) * 2.3)), 0.0), "seed": i})
	for z in [106.0, -150.0, -380.0]:
		k.block(Vector3(392.0, RAKE + 12.0, float(z) - 8.0), Vector3(888.0, RAKE + 26.0, float(z) + 8.0), Kit.M.PAINT, {"tint": Color(0.40, 0.085, 0.024), "wear": 0.0, "r": 1.4, "b": Vector4(0.0, 0.0, 0.26, 0.0)})

func _mouth() -> void:
	var soot := Color(0.070, 0.062, 0.060)
	var plate_: Dictionary = {"tint": soot, "wear": 0.5, "r": 2.0, "b": Vector4(0.8, 0.0, 0.0, 0.0), "takes": true}
	k.put(Kit.S.HOLED, Vector3(640.0, 300.0, MOUTH_Z - 16.0), Vector3(1000.0, 500.0, 14.0), Kit.M.PAINT, plate_.merged({"a": Vector4(0.0, MOUTH_Y - 300.0, MOUTH_R + 14.0, 40.0), "r": 0.5, "seed": 31}, true))
	# 벽에 덧댄 쇠판. 아가리를 비켜 간다
	for e in [[-500.0, -60.0, 262.0, 214.0], [-500.0, 226.0, 176.0, 640.0], [188.0, 226.0, 352.0, 640.0], [928.0, 236.0, 1130.0, 640.0], [1142.0, 236.0, 1800.0, 640.0], [1004.0, -60.0, 1800.0, 224.0], [274.0, -60.0, 640.0, 128.0], [652.0, -60.0, 992.0, 128.0]]:
		k.block(Vector3(float(e[0]), float(e[1]), MOUTH_Z - 4.0), Vector3(float(e[2]), float(e[3]), MOUTH_Z + 4.0), Kit.M.PAINT, plate_.merged({"tint": soot * (0.84 + 0.05 * float(int(e[0]) % 7)), "seed": int(e[0] + e[1]) & 63}, true))
		for bx in [float(e[0]) + 14.0, float(e[2]) - 14.0]:
			for by in [float(e[1]) + 14.0, float(e[3]) - 14.0]:
				k.put(Kit.S.BALL, Vector3(bx, by, MOUTH_Z + 4.0), Vector3(4.6, 4.6, 3.0), Kit.M.STEEL, {"tint": Color(0.14, 0.13, 0.125)})
	# 두꺼운 무쇠 테와 대갈못, 아래의 문턱
	var iron: Dictionary = {"tint": Color(0.100, 0.086, 0.080), "wear": 0.5, "r": 2.0, "b": Vector4(0.6, 0.0, 0.0, 0.0)}
	var out: float = MOUTH_R + 40.0
	k.put(Kit.S.ARCH, Vector3(640.0, MOUTH_Y - out * 0.5, MOUTH_Z + 8.0), Vector3(out, out * 0.5, 24.0), Kit.M.IRON, iron.merged({"a": Vector4(40.0, out, 0.0, 0.0)}, true))
	k.put(Kit.S.ARCH, Vector3(640.0, MOUTH_Y - (MOUTH_R + 9.0) * 0.5, MOUTH_Z + 14.0), Vector3(MOUTH_R + 9.0, (MOUTH_R + 9.0) * 0.5, 26.0), Kit.M.IRON, iron.merged({"a": Vector4(9.0, MOUTH_R + 9.0, 0.0, 0.0), "tint": Color(0.13, 0.108, 0.098)}, true))
	for i in 13:
		var a: float = PI + PI * (float(i) + 0.0) / 12.0
		k.put(Kit.S.BALL, Vector3(640.0 + cos(a) * (MOUTH_R + 25.0), MOUTH_Y + sin(a) * (MOUTH_R + 25.0), MOUTH_Z + 32.0), Vector3(6.4, 6.4, 5.0), Kit.M.IRON, {"tint": Color(0.150, 0.128, 0.118), "wear": 0.6})
	for sx in [-1.0, 1.0]:
		var x: float = 640.0 + (MOUTH_R + 20.0) * float(sx)
		k.block(Vector3(x - 20.0, MOUTH_Y, MOUTH_Z - 16.0), Vector3(x + 20.0, 640.0, MOUTH_Z + 32.0), Kit.M.IRON, iron)
	k.block(Vector3(640.0 - MOUTH_R - 48.0, 420.0, MOUTH_Z - 40.0), Vector3(640.0 + MOUTH_R + 48.0, 446.0, MOUTH_Z + 62.0), Kit.M.IRON, iron.merged({"r": 3.0}, true))
	k.block(Vector3(640.0 - MOUTH_R, 446.0, MOUTH_Z - 20.0), Vector3(640.0 + MOUTH_R, 640.0, MOUTH_Z + 6.0), Kit.M.IRON, iron)
	# 왼쪽으로 젖혀 연 문짝의 경첩과 문짝
	for y in [250.0, 372.0]:
		k.bar(Kit.S.CYL, Vector3(358.0, float(y) - 18.0, MOUTH_Z + 40.0), Vector3(358.0, float(y) + 18.0, MOUTH_Z + 40.0), 9.0, 9.0, Kit.M.IRON, iron)
		k.block(Vector3(358.0, float(y) - 9.0, MOUTH_Z + 30.0), Vector3(420.0, float(y) + 9.0, MOUTH_Z + 40.0), Kit.M.IRON, iron)
	var leaf := Color(0.050, 0.044, 0.042)
	k.block(Vector3(342.0, 196.0, MOUTH_Z + 40.0), Vector3(356.0, 420.0, MOUTH_Z + 400.0), Kit.M.IRON, iron.merged({"tint": leaf}, true))
	for e in [[196.0, 212.0, 40.0, 400.0], [404.0, 420.0, 40.0, 400.0], [212.0, 404.0, 40.0, 58.0], [212.0, 404.0, 382.0, 400.0], [300.0, 314.0, 58.0, 382.0]]:
		k.block(Vector3(356.0, float(e[0]), MOUTH_Z + float(e[2])), Vector3(366.0, float(e[1]), MOUTH_Z + float(e[3])), Kit.M.IRON, iron.merged({"tint": leaf * 1.5}, true))
	for y in [204.0, 412.0]:
		for i in 5:
			k.put(Kit.S.BALL, Vector3(366.0, float(y), MOUTH_Z + 60.0 + 78.0 * float(i)), Vector3(3.0, 5.0, 5.0), Kit.M.IRON, {"tint": Color(0.11, 0.095, 0.088)})
	# 벽을 타고 오르는 관 둘. 하나에는 이음 고리가 있다
	for e in [[262.0, 19.0], [1004.0, 28.0]]:
		k.bar(Kit.S.CYL, Vector3(float(e[0]), -300.0, MOUTH_Z + 34.0), Vector3(float(e[0]), 640.0, MOUTH_Z + 34.0), float(e[1]), float(e[1]), Kit.M.PAINT, {"tint": Color(0.090, 0.076, 0.070), "wear": 0.6, "b": Vector4(1.0, 0.0, 0.0, 1.0)})
		for y in [208.0, 402.0]:
			k.block(Vector3(float(e[0]) - float(e[1]) - 12.0, float(y) - 6.0, MOUTH_Z), Vector3(float(e[0]) + float(e[1]) + 12.0, float(y) + 6.0, MOUTH_Z + 10.0), Kit.M.PAINT, _paint(soot * 1.2, 0.6))
			k.put(Kit.S.TUBE, Vector3(float(e[0]), float(y), MOUTH_Z + 34.0), Vector3(float(e[1]) + 4.0, 6.0, float(e[1]) + 4.0), Kit.M.PAINT, {"tint": soot * 1.3, "a": Vector4(4.0, 0.0, 0.0, 0.0), "wear": 0.6})
	st.collar(Vector3(1004.0, 300.0, MOUTH_Z + 34.0), 28.0, Vector3.UP, Color(0.10, 0.086, 0.080), 8)
	k.mark(Kit.K.SOOT, Vector3(640.0, 150.0, MOUTH_Z + 4.0), Vector2(300.0, 160.0), Kit.F.WALL, Color(0.008, 0.007, 0.007), 0.9)

# ── 3. 은닉 ───────────────────────────────────────────────
# 요원의 가슴을 바로 앞에서 본다. 가슴에 두른 띠에 큰 주머니가 달려 있고 드라이브가 반쯤 들어가 있다. 입구에서 두 눈이 내다본다.

func _pocket() -> void:
	org = Vector3(640.0, 304.0, 0.0)
	_as("chest", _chest)
	_as("drive", _drive.bind(0.9, 0.0))
	_as("chest", _pouch)
	_soft(Vector3(-900.0, -900.0, 700.0), Vector3(600.0, 280.0, -100.0), 300.0, 2.0, Color(0.66, 0.80, 1.0), G.LAMP)
	_soft(Vector3(-1500.0, -200.0, -900.0), Vector3(420.0, 260.0, -200.0), 260.0, 4.4, Color(0.60, 0.78, 1.0), G.LAMP)
	_soft(Vector3(2100.0, -700.0, -700.0), Vector3(900.0, 260.0, -200.0), 260.0, 1.8, Color(0.60, 0.78, 1.0), G.LAMP)
	_soft(Vector3(900.0, 100.0, 1500.0), Vector3(640.0, 320.0, 0.0), 400.0, 0.10, Color(0.80, 0.88, 1.0), G.SKY)

const WEAVE := Color(0.060, 0.070, 0.088)      # 요원의 옷감

# 모서리가 둥근 두꺼운 천. 겹쳐 박은 나일론처럼 판판하다
func _pad(lo: Vector3, hi: Vector3, tint: Color, r: float, seed_: int, o: Dictionary = {}) -> void:
	k.put(Kit.S.PLATES, (lo + hi) * 0.5, (hi - lo) * 0.5, Kit.M.TARP, {"tint": tint, "r": r, "a": Vector4((hi.y - lo.y) * 1.001, 0.0, 0.0, 0.0), "seed": seed_}.merged(o, true))

# 조끼에 가로로 박은 띠. 일정한 자리마다 세로로 눌러 박았다
func _web(x0: float, x1: float, y: float, z: float, tint: Color) -> void:
	_pad(Vector3(x0, y - 9.0, z), Vector3(x1, y + 9.0, z + 5.0), tint, 2.0, int(x0 + y) & 63)
	var x: float = x0 + 6.0
	while x < x1 - 3.0:
		k.block(Vector3(x - 1.2, y - 9.0, z + 4.0), Vector3(x + 1.2, y + 9.0, z + 6.2), Kit.M.PLAIN, {"tint": tint * 0.45, "r": 0.4})
		x += 33.0

# 소매. 곧은 천에 비스듬한 주름 몇을 겹친다. 주름의 자리와 기울기가 고르지 않아야 천으로 보인다
func _sleeve_run(from: Vector3, to: Vector3, r0: float, r1: float, seed_: int, tint: Color) -> void:
	var d: RandomNumberGenerator = st.dice(from + Vector3(float(seed_), 0.0, 0.0))
	k.put(Kit.S.BALL, from, Vector3(r0, r0 * 0.94, r0), Kit.M.TARP, {"tint": tint, "seed": seed_})
	k.bar(Kit.S.CONE, from, to, r0, r0, Kit.M.TARP, {"tint": tint, "seed": seed_ + 1, "a": Vector4(r0 * 0.985, r1, 0.0, 0.0)})
	for e in [[0.10, 21.0], [0.235, -30.0], [0.33, 17.0], [0.42, -24.0], [0.475, 33.0], [0.56, -15.0], [0.72, 24.0]]:
		var u: float = float(e[0]) + d.randf_range(-0.02, 0.02)
		var r: float = lerpf(r0, r1, u) + d.randf_range(0.6, 3.4)
		k.put(Kit.S.BALL, from.lerp(to, u) + Vector3(d.randf_range(-2.0, 2.0), 0.0, 1.5), Vector3(r * 1.02, d.randf_range(17.0, 34.0), r), Kit.M.TARP, {"rot": Vector3(d.randf_range(-20.0, 20.0), 0.0, float(e[1]) + d.randf_range(-6.0, 6.0)), "tint": tint, "seed": seed_ + 2 + int(u * 40.0)})

func _chest() -> void:
	# 몸통과 팔. 왼쪽 위에서 든 찬 빛이 어깨와 팔의 가장자리를 긋는다
	k.put(Kit.S.BALL, Vector3(640.0, 620.0, -330.0), Vector3(208.0, 520.0, 170.0), Kit.M.TARP, {"tint": WEAVE, "seed": 3})
	for sx in [-1.0, 1.0]:
		var top := Vector3(640.0 + 222.0 * float(sx), 268.0, -330.0)
		k.put(Kit.S.BALL, Vector3(640.0 + 150.0 * float(sx), 236.0, -340.0), Vector3(110.0, 62.0, 84.0), Kit.M.TARP, {"rot": Vector3(0.0, 0.0, 17.0 * float(sx)), "tint": WEAVE, "seed": 4})
		_sleeve_run(top, Vector3(640.0 + 274.0 * float(sx), 640.0, -300.0), 70.0, 58.0, 5 if sx < 0.0 else 25, WEAVE)
		_pad(Vector3(640.0 + 246.0 * float(sx) - 50.0, 300.0, -282.0), Vector3(640.0 + 246.0 * float(sx) + 50.0, 366.0, -244.0), WEAVE * 1.2, 16.0, 8, {"rot": Vector3(0.0, 20.0 * float(sx), -9.0 * float(sx))})      # 팔 위의 덧댄 천
	# 목을 감싼 두건의 주름
	for e in [[178.0, 128.0, 36.0, 104.0, 3.0], [150.0, 112.0, 34.0, 100.0, -5.0], [120.0, 98.0, 36.0, 92.0, 4.0], [84.0, 92.0, 40.0, 84.0, -2.0]]:
		k.put(Kit.S.BALL, Vector3(640.0, float(e[0]), -270.0), Vector3(float(e[1]), float(e[2]), float(e[3])), Kit.M.TARP, {"rot": Vector3(12.0, 0.0, float(e[4])), "tint": WEAVE * 0.8, "seed": 12})
	# 방탄 조끼의 앞판과 어깨끈
	var vest: Color = WEAVE * 1.10
	_pad(Vector3(462.0, 214.0, -196.0), Vector3(818.0, 900.0, -156.0), vest, 18.0, 21)
	for sx in [-1.0, 1.0]:
		var x: float = 640.0 + 138.0 * float(sx)
		k.bar(Kit.S.BOX, Vector3(x + 4.0 * float(sx), 92.0, -310.0), Vector3(x, 236.0, -152.0), 34.0, 6.0, Kit.M.TARP, {"tint": vest, "r": 4.0, "seed": 25})
		k.bar(Kit.S.BOX, Vector3(x + 4.0 * float(sx), 92.0, -300.0), Vector3(x, 230.0, -146.0), 17.0, 5.0, Kit.M.TARP, {"tint": Color(0.080, 0.088, 0.104), "r": 2.0, "seed": 26})
		k.put(Kit.S.PLATES, Vector3(x, 238.0, -146.0), Vector3(26.0, 13.0, 8.0), Kit.M.PAINT, {"tint": Color(0.110, 0.118, 0.132), "wear": 0.2, "r": 4.0, "a": Vector4(26.1, 0.0, 0.0, 0.0)})
		k.block(Vector3(x - 19.0, 234.0, -140.0), Vector3(x + 19.0, 241.0, -136.0), Kit.M.PAINT, {"tint": Color(0.030, 0.034, 0.040), "wear": 0.2, "r": 1.0})
		for y in [272.0, 302.0]:
			_web(640.0 + (-172.0 if sx < 0.0 else 124.0), 640.0 + (-124.0 if sx < 0.0 else 172.0), float(y), -158.0, vest * 1.16)
		# 옆에 달린 작은 주머니. 덮개를 똑딱이로 잠갔다
		var c: float = 640.0 + 150.0 * float(sx)
		_pad(Vector3(c - 30.0, 338.0, -156.0), Vector3(c + 30.0, 520.0, -100.0), WEAVE * 1.24, 8.0, 33)
		_pad(Vector3(c - 33.0, 328.0, -156.0), Vector3(c + 33.0, 376.0, -92.0), WEAVE * 1.34, 7.0, 34)
		k.put(Kit.S.BALL, Vector3(c + 10.0 * float(sx), 366.0, -92.0), Vector3(5.0, 5.0, 4.0), Kit.M.STEEL, {"tint": Color(0.26, 0.27, 0.29), "b": Vector4(-0.8, 0.0, 0.0, 0.0)})

func _pouch() -> void:
	var skin: Color = WEAVE * 1.30
	# 뒤판과 뒤로 젖힌 덮개, 옆판
	_pad(Vector3(520.0, 256.0, -160.0), Vector3(760.0, 520.0, -146.0), skin * 0.8, 6.0, 14)
	_pad(Vector3(524.0, 200.0, -172.0), Vector3(756.0, 270.0, -156.0), skin * 0.92, 7.0, 17, {"rot": Vector3(14.0, 0.0, 0.0)})
	for sx in [-1.0, 1.0]:
		_pad(Vector3(640.0 + 114.0 * float(sx) - 8.0, 300.0, -152.0), Vector3(640.0 + 114.0 * float(sx) + 8.0, 520.0, 40.0), skin * 0.9, 7.0, 23)
	# 앞판. 위 끝은 두 겹으로 접어 박았고 무게에 가운데가 조금 처졌다
	_pad(Vector3(516.0, 326.0, 18.0), Vector3(764.0, 560.0, 52.0), skin, 14.0, 19)
	var was := Vector3(520.0, 319.0, 36.0)
	for i in range(1, 25):
		var u: float = float(i) / 24.0
		var now := Vector3(lerpf(520.0, 760.0, u), 319.0 + 9.0 * sin(PI * u), 36.0 + 5.0 * sin(PI * u))
		k.bar(Kit.S.CYL, was, now, 10.0, 10.0, Kit.M.TARP, {"tint": skin * 1.12, "seed": 41})
		k.put(Kit.S.BALL, now, Vector3(10.0, 10.0, 10.0), Kit.M.TARP, {"tint": skin * 1.12, "seed": 41})
		was = now
	for i in 29:      # 박음질
		var u: float = (float(i) + 0.5) / 29.0
		k.put(Kit.S.BOX, Vector3(lerpf(528.0, 752.0, u), 337.0 + 9.0 * sin(PI * u), 53.0 + 4.0 * sin(PI * u)), Vector3(3.0, 0.8, 1.4), Kit.M.PLAIN, {"tint": Color(0.17, 0.185, 0.21)})
	for x in [534.0, 746.0]:
		for i in 14:
			k.put(Kit.S.BOX, Vector3(float(x), 356.0 + 10.0 * float(i), 51.0), Vector3(0.8, 3.0, 1.4), Kit.M.PLAIN, {"tint": Color(0.17, 0.185, 0.21)})
	# 앞판 가운데의 잠금쇠
	_pad(Vector3(615.0, 368.0, 48.0), Vector3(665.0, 480.0, 60.0), Color(0.080, 0.088, 0.104), 3.0, 44)
	k.put(Kit.S.PLATES, Vector3(640.0, 394.0, 64.0), Vector3(33.0, 18.0, 8.0), Kit.M.PAINT, {"tint": Color(0.110, 0.118, 0.132), "wear": 0.2, "r": 5.0, "a": Vector4(36.1, 0.0, 0.0, 0.0)})
	k.block(Vector3(618.0, 389.0, 71.0), Vector3(662.0, 399.0, 74.0), Kit.M.PAINT, {"tint": Color(0.034, 0.038, 0.046), "wear": 0.1, "r": 1.0})

# ── 4. 잔류 ───────────────────────────────────────────────
# 있던 받침대에 그대로 꽂힌 드라이브. 천장의 등 하나가 받침대만 비추고, 요원은 저 멀리 왼쪽 문으로 나간다.

const LAST := Color(0.90, 0.94, 1.0)
const HALL_Z: float = -8400.0    # 문이 난 벽
const HALL: float = 1090.0       # 바닥

func _pedestal() -> void:
	org = Vector3(640.0, 304.0, 0.0)
	_as("hall", _long_hall)
	_as("stand", _stand)
	_as("lamp", _hall_lamp)
	_as("drive", _drive.bind(0.95, 0.0))
	feet = Vector3(_x(262.0, HALL_Z + 500.0), HALL, HALL_Z + 500.0)
	_tread(feet, 690.0, 6.0)
	k.rect_light(Vector3(640.0, 116.0, -40.0), Vector3(74.0, 0.0, 0.0), Vector3(0.0, 0.0, 30.0), Vector3(0.0, 1.0, 0.0), LAST, 34.0, 26.0, 52.0, G.LAMP)
	var door: Rect2 = _exit_hole()
	k.rect_light(Vector3(door.get_center().x, door.get_center().y, HALL_Z - 300.0), Vector3(door.size.x * 0.5, 0.0, 0.0), Vector3(0.0, door.size.y * 0.5, 0.0), Vector3(0.0, 0.10, 1.0).normalized(), Color(0.80, 0.89, 1.0), 12.0, 60.0, 86.0, G.MOON)
	_soft(Vector3(1700.0, -900.0, 700.0), Vector3(640.0, 320.0, 0.0), 300.0, 0.16, Color(0.72, 0.82, 1.0), G.SKY)
	_soft(Vector3(600.0, -2400.0, -3800.0), Vector3(-300.0, 300.0, HALL_Z), 900.0, 0.15, Color(0.78, 0.86, 1.0), G.SKY)

func _exit_hole() -> Rect2:
	var a := Vector2(_x(212.0, HALL_Z), _y(206.0, HALL_Z))
	return Rect2(a, Vector2(_x(318.0, HALL_Z) - a.x, HALL - a.y))

func _long_hall() -> void:
	var door: Rect2 = _exit_hole()
	var steel: Dictionary = {"tint": COLD * 0.86, "wear": 0.34, "r": 7.0, "b": Vector4(0.55, 0.0, 0.0, 0.0), "takes": true}
	st.wall_with(-9000.0, 9000.0, -2600.0, HALL + 40.0, HALL_Z, Kit.M.PLAIN, {"tint": COLD * 0.22, "r": 0.0}, [door], 420.0)
	var d: RandomNumberGenerator = st.dice(Vector3(2.0, 5.0, 11.0))
	for row in [[-1500.0, -420.0], [-410.0, 340.0], [350.0, 860.0], [870.0, HALL]]:
		var x: float = -8600.0 + d.randf_range(0.0, 900.0)
		while x < 8800.0:
			var w: float = d.randf_range(1000.0, 2000.0)
			if x + w < door.position.x - 90.0 or x > door.end.x + 90.0:
				k.block(Vector3(x, float(row[0]), HALL_Z), Vector3(x + w - 36.0, float(row[1]) - 20.0, HALL_Z + 40.0), Kit.M.PAINT, steel.merged({"tint": COLD * d.randf_range(0.7, 1.0), "seed": d.randi() % 90}, true))
			x += w
	for x in [door.position.x - 80.0, door.end.x]:
		k.block(Vector3(float(x), door.position.y - 90.0, HALL_Z - 60.0), Vector3(float(x) + 80.0, HALL, HALL_Z + 100.0), Kit.M.PAINT, steel.merged({"tint": COLD * 1.1}, true))
	k.block(Vector3(door.position.x - 80.0, door.position.y - 90.0, HALL_Z - 60.0), Vector3(door.end.x + 80.0, door.position.y, HALL_Z + 100.0), Kit.M.PAINT, steel.merged({"tint": COLD * 1.1}, true))
	k.block(Vector3(-9000.0, HALL, HALL_Z - 420.0), Vector3(9000.0, HALL + 40.0, 1000.0), Kit.M.TILE, {"tint": Color(0.150, 0.156, 0.178), "b": Vector4(800.0, 800.0, 0.42, -0.5), "r": 0.0, "takes": true, "seed": 17})
	# 방의 두 옆에 줄지어 선 기둥
	for e in [[-2900.0, -6000.0], [2300.0, -7000.0], [2300.0, -4700.0]]:
		for q in [[-150.0, 150.0, 0.0, 40.0], [-26.0, 26.0, 40.0, 260.0], [-150.0, 150.0, 260.0, 300.0]]:
			k.block(Vector3(float(e[0]) + float(q[0]), -2600.0, float(e[1]) + float(q[2])), Vector3(float(e[0]) + float(q[1]), HALL, float(e[1]) + float(q[3])), Kit.M.PAINT, steel.merged({"tint": COLD * 0.34}, true))
		k.block(Vector3(float(e[0]) - 200.0, HALL - 40.0, float(e[1]) - 40.0), Vector3(float(e[0]) + 200.0, HALL, float(e[1]) + 340.0), Kit.M.PAINT, steel.merged({"tint": COLD * 0.6}, true))

func _stand() -> void:
	var y: float = 365.0
	var steel: Dictionary = {"tint": Color(0.205, 0.216, 0.246), "wear": 0.3, "r": 2.6, "b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": true}
	k.block(Vector3(506.0, y, -196.0), Vector3(774.0, y + 9.0, 66.0), Kit.M.PAINT, steel)
	k.block(Vector3(514.0, y + 9.0, -188.0), Vector3(766.0, y + 30.0, 58.0), Kit.M.PAINT, steel.merged({"tint": Color(0.120, 0.128, 0.148)}, true))
	k.put(Kit.S.TAPER, Vector3(640.0, y + 30.0 + 330.0, -66.0), Vector3(150.0, 330.0, 130.0), Kit.M.PAINT, steel.merged({"a": Vector4(0.72, 1.0, 0.0, 0.0), "tint": Color(0.150, 0.160, 0.186), "seed": 6}, true))
	k.block(Vector3(586.0, y + 48.0, 20.0), Vector3(694.0, y + 90.0, 40.0), Kit.M.PAINT, steel.merged({"tint": Color(0.090, 0.097, 0.114)}, true))
	for sx in [-1.0, 1.0]:
		# 드라이브를 양옆에서 문 집게
		var x: float = 640.0 + 112.0 * float(sx)
		k.block(Vector3(x - 11.0, 312.0, -50.0), Vector3(x + 11.0, y, 6.0), Kit.M.PAINT, steel.merged({"tint": Color(0.150, 0.160, 0.186)}, true))
		k.block(Vector3(x - 14.0, 306.0, -46.0), Vector3(x + 14.0, 322.0, 10.0), Kit.M.STEEL, {"tint": Color(0.34, 0.35, 0.37), "wear": 0.3, "r": 2.0, "b": Vector4(-0.8, 0.0, 0.0, 0.0)})
		st.disc(Vector3(x, 344.0, 7.0), 6.0, 2.0, Kit.M.STEEL, {"tint": Color(0.30, 0.31, 0.33)})
		# 아직 꽂혀 있는 전선. 받침대의 옆구리로 들어간다
		for e in [[-70.0, 4.6, 46.0, 8.0], [-104.0, 3.4, 36.0, 34.0]]:
			var a := Vector3(640.0 + 97.0 * float(sx), 330.0, float(e[0]))
			var b := Vector3(640.0 + 108.0 * float(sx), y + 70.0 + float(e[3]), float(e[0]) + 20.0)
			_curve([a, a + Vector3((70.0 + float(e[3])) * float(sx), -10.0, 0.0), b + Vector3((92.0 + float(e[3])) * float(sx), 24.0, 0.0), b], float(e[1]), Color(0.030, 0.032, 0.038))
			k.put(Kit.S.CYL, b + Vector3(4.0 * float(sx), 0.0, 0.0), Vector3(float(e[1]) * 1.7, 7.0, float(e[1]) * 1.7), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.10, 0.105, 0.12)})
			k.put(Kit.S.CYL, a, Vector3(float(e[1]) * 1.6, 6.0, float(e[1]) * 1.6), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.10, 0.105, 0.12)})

# 네 점을 지나 부드럽게 휘는 전선
func _curve(pts: Array, r: float, tint: Color) -> void:
	var was: Vector3 = pts[0]
	for i in range(1, 19):
		var t: float = float(i) / 18.0
		var u: float = 1.0 - t
		var now: Vector3 = (pts[0] as Vector3) * u * u * u + (pts[1] as Vector3) * 3.0 * u * u * t + (pts[2] as Vector3) * 3.0 * u * t * t + (pts[3] as Vector3) * t * t * t
		k.bar(Kit.S.CYL, was, now, r, r, Kit.M.PLAIN, {"tint": tint, "b": Vector4(0.0, 1.0, 0.0, 0.0)})
		k.put(Kit.S.BALL, now, Vector3(r, r, r), Kit.M.PLAIN, {"tint": tint, "b": Vector4(0.0, 1.0, 0.0, 0.0)})
		was = now

func _hall_lamp() -> void:
	k.block(Vector3(552.0, 88.0, -84.0), Vector3(728.0, 112.0, 4.0), Kit.M.PAINT, {"tint": Color(0.16, 0.17, 0.19), "wear": 0.3, "r": 3.0})
	for x in [580.0, 700.0]:
		k.bar(Kit.S.CYL, Vector3(float(x), -700.0, -40.0), Vector3(float(x), 90.0, -40.0), 3.0, 3.0, Kit.M.STEEL, {"tint": Color(0.2, 0.2, 0.21)})
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.block(Vector3(562.0, 112.0, -74.0), Vector3(718.0, 115.0, -6.0), Kit.M.LAMP, {"tint": LAST, "b": Vector4(6.0, 0.0, 0.0, 0.0)})
	k.kind = keep

# 등을 보이고 걸어가는 요원. at_ 은 두 발 사이의 땅, tall 은 키, turn 은 왼쪽으로 돌아선 각도다. 왼발이 앞에 있고 오른발 뒤꿈치가 들린다.
# 오른손에 드라이브를 들었으면(load_) 그 팔은 흔들지 않는다. hand 에 손의 자리가 남는다.
var hand := Vector3.ZERO

func _tread(at_: Vector3, tall: float, turn_: float, load_: bool = false, head: float = 0.0) -> void:
	var q: float = tall / TALL
	feet = at_
	size_ = 3.62 * q
	look = turn_
	head_turn = head
	body_mid = at_ + Vector3(0.0, -100.0, 0.0) * q
	body_half = Vector3(66.0, 108.0, 66.0) * q
	_as("who", _walker.bind(load_))

func _walker(load_: bool) -> void:
	_body(0.0)
	var bends: Array = [0.44, 0.16]      # 오른다리, 왼다리
	var leans: Array = [25.0, -15.0]
	var soles: Array = [38.0, -7.0]
	var low: float = 0.0
	var legs: Array = []
	for i in 2:
		var side: float = 1.0 if i == 0 else -1.0
		var b: float = float(bends[i])
		var t: Basis = _lean(float(leans[i]), 2.0 * side, 4.0 * side)
		var thigh := Vector3(0.0, 0.2, 2.35 * side)
		var knee: Vector3 = thigh + t * Vector3(12.4 * sin(b * 0.5), 12.4 * cos(b * 0.5), 0.0)
		var ankle: Vector3 = knee + t * Vector3(-11.4 * sin(b * 0.5), 11.4 * cos(b * 0.5), 0.0)
		var foot: Basis = _lean(float(soles[i]), 0.0, 6.0 * side)
		legs.append([knee, t, b, ankle, foot, side < 0.0])
		low = maxf(low, maxf((ankle + foot * Vector3(6.0, 2.45, 0.0)).y, (ankle + foot * Vector3(-3.6, 2.45, 0.0)).y))
	var hip := Vector3(0.0, -low, 0.0)
	for e in legs:
		_part("LEG", hip + (e[0] as Vector3), e[1], Vector3(-6.4, -16.6, -4.4), Vector3(6.4, 11.0, 5.0), float(e[2]), bool(e[5]))
		_part("BOOT", hip + (e[3] as Vector3), e[4], Vector3(-4.2, -7.0, -3.4), Vector3(6.4, 2.6, 3.4), 0.0, bool(e[5]))
	var trunk: Basis = _lean(4.0, 0.0, 3.0)
	_part("TORSO", hip, trunk, Vector3(-6.4, -19.6, -6.2), Vector3(6.2, 4.4, 6.2))
	_part("BELT", hip, _lean(2.0, 0.0, -2.0), Vector3(-6.2, -6.6, -6.4), Vector3(6.2, 3.8, 6.6))
	_part("PACK", hip + trunk * Vector3(-0.35, 0.0, 0.0), trunk, Vector3(-8.0, -15.6, -5.4), Vector3(-1.6, -4.4, 5.8))
	_part("COWL", hip, trunk, Vector3(-7.4, -19.4, -7.6), Vector3(7.4, -9.4, 7.6))
	_part("TAIL", hip + Vector3(-4.7, 6.0, -0.4), _lean(6.0) * Basis(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0)), Vector3(-4.4, -8.0, -2.4), Vector3(4.4, 10.2, 2.4))
	_part("HEAD", hip + trunk * Vector3(0.45, -17.0, 0.0), _lean(4.0, 0.0, -head_turn), Vector3(-7.0, -13.0, -5.6), Vector3(6.6, 3.8, 5.6))
	for left in [false, true]:
		var side: float = -1.0 if left else 1.0
		var b: float = 0.30 if left or not load_ else 0.06
		var swing: float = 17.0 if left else (3.0 if load_ else -13.0)
		var arm: Basis = _lean(swing, 9.0 * side if not (load_ and not left) else 12.0, -10.0 * side)
		var shoulder: Vector3 = hip + trunk * Vector3(-0.2, -14.2, 5.9 * side)
		var elbow: Vector3 = shoulder + arm * Vector3(-7.8 * sin(b * 0.5), 7.8 * cos(b * 0.5), 0.0)
		var wrist: Vector3 = elbow + arm * Vector3(7.4 * sin(b * 0.5), 7.4 * cos(b * 0.5), 0.0)
		_part("PAULDRON", shoulder, _lean(swing * 0.5, 11.0 * side, -12.0 * side), Vector3(-4.0, -4.2, -4.0), Vector3(4.0, 5.2, 4.4), 0.0, left)
		_part("SLEEVE", elbow, arm, Vector3(-6.0, -11.0, -3.6), Vector3(6.6, 9.4, 3.6), -b, left)
		_part("HAND", wrist, _lean(swing - 12.0, 0.0, -8.0 * side), Vector3(-3.6, -4.4, -3.2), Vector3(4.6, 5.4, 3.4), 0.5 if load_ and not left else 0.3, left)
		if not left:
			hand = feet + _yaw(-look) * (wrist + Vector3(0.6, 2.6, 0.0)) * size_
