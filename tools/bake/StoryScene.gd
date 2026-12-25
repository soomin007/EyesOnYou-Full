extends "res://tools/bake/ActsScene.gd"

# 이야기 화면의 3D 장면. tools/bake/story.py 가 TitleBake.gd 로 굽는다. 무엇이 어디에 있는지는 예전 그림(DisposalArt.gd, EndingArt.gd)을 따른다.
#
#   0        브리핑의 목표 카드에 놓인 드라이브
#   1 ~ 4    드라이브를 처리하는 화면(extract, destroy, conceal, leave)
#   10 ~ 18  결말(extract, destroy, conceal, leave 의 hi 와 lo 를 차례로, 끝이 truth)
#   19       옛 VEIL(최종 보스)
#   20       SENTINEL(막 3의 보스)의 새 모습
#
# 드라이브는 어느 화면에서나 _drive 하나로 짓는다. 앞판(z 0)이 화면과 나란하면 눈이 어디에 있어도 같은 자리에 같은 크기로 보이므로,
# 처리 화면은 장마다 눈을 달리 두어도 드라이브의 앞판이 어긋나지 않는다.

const SEEN: Array[Vector2] = [Vector2(464.0, 264.0), Vector2(900.0, 232.0), Vector2(640.0, 226.0), Vector2(600.0, 196.0), Vector2(560.0, 300.0)]
const LAST_SEEN: Array[Vector2] = [Vector2(700.0, 424.0), Vector2(700.0, 424.0), Vector2(700.0, 420.0), Vector2(700.0, 420.0), Vector2(850.0, 398.0), Vector2(780.0, 404.0),
	Vector2(700.0, 360.0), Vector2(700.0, 360.0), Vector2(720.0, 432.0), Vector2(720.0, 432.0), Vector2(640.0, 400.0)]      # 결말의 눈
const CYAN := Color(0.13, 0.76, 1.0)
const AMBER := Color(1.0, 0.50, 0.12)

var page: int = 0

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	eye = SEEN[page] if page < 10 else LAST_SEEN[page - 10]
	s = Night.new(kit, 600.0 + eye.y - Kit.REST.y)
	match page:
		0: _card()
		1: _case()
		2: _furnace()
		3: _pocket()
		4: _pedestal()
		10, 11: _road(page == 10)
		12, 13: _ashes(page == 12)
		14: _way_out()
		15: _bus_stop()
		16, 17: _last_hall(page == 16)
		18: _the_veil()
		19: _the_old()
		20: _hulk_page()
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

# ── 요원의 자세 ───────────────────────────────────────────
# 다리와 팔은 [기운 각도, 굽힘(라디안), 발바닥의 각도 또는 벌어진 각도]로 적고 오른쪽을 먼저 적는다. 기운 각도는 양수가 뒤쪽이다.

const WALK: Dictionary = {"legs": [[25.0, 0.44, 38.0], [-15.0, 0.16, -7.0]], "trunk": 4.0, "nod": 4.0, "arms": [[-13.0, 0.30, 9.0], [17.0, 0.30, 9.0]]}
const CARRY: Dictionary = {"legs": [[25.0, 0.44, 38.0], [-15.0, 0.16, -7.0]], "trunk": 4.0, "nod": 4.0, "arms": [[3.0, 0.06, 12.0], [17.0, 0.30, 9.0]], "fist": true}
const OFFER: Dictionary = {"legs": [[22.0, 0.40, 34.0], [-15.0, 0.16, -7.0]], "trunk": 3.0, "nod": 1.0, "arms": [[-40.0, 0.40, 3.0], [16.0, 0.30, 9.0]], "fist": true}
const STAND: Dictionary = {"legs": [[3.0, 0.10, 0.0], [-4.0, 0.18, 0.0]], "trunk": 1.0, "nod": 3.0, "arms": [[3.0, 0.20, 8.0], [6.0, 0.26, 8.0]]}
const SIT: Dictionary = {"legs": [[-45.0, 1.50, 0.0], [-41.0, 1.42, 0.0]], "trunk": 13.0, "nod": 20.0, "arms": [[-17.0, 1.05, 7.0], [-14.0, 1.15, 7.0]], "bench": true}

# 오른손의 자리. 드라이브를 든 자세에서 손잡이를 여기에 맞춘다
var hand := Vector3.ZERO

# at_ 은 두 발 사이의 땅, tall 은 선 키, turn_ 은 왼쪽으로 돌아선 각도, head 는 고개가 거기서 더 돌아간 각도다.
func _pose(at_: Vector3, tall: float, turn_: float, how: Dictionary, head: float = 0.0) -> void:
	var q: float = tall / TALL
	feet = at_
	size_ = 3.62 * q
	look = turn_
	head_turn = head
	body_mid = at_ + Vector3(0.0, -100.0, 0.0) * q
	body_half = Vector3(66.0, 108.0, 66.0) * q
	_as("who", _figure.bind(how))

func _tread(at_: Vector3, tall: float, turn_: float, _shift: float = 0.0) -> void:
	_pose(at_, tall, turn_, WALK)

func _figure(how: Dictionary) -> void:
	_body(0.0)
	var low: float = 0.0
	var legs: Array = []
	for i in 2:
		var side: float = 1.0 if i == 0 else -1.0
		var e: Array = how["legs"][i]
		var b: float = float(e[1])
		var t: Basis = _lean(float(e[0]), 2.0 * side, 4.0 * side)
		var thigh := Vector3(0.0, 0.2, 2.35 * side)
		var knee: Vector3 = thigh + t * Vector3(12.4 * sin(b * 0.5), 12.4 * cos(b * 0.5), 0.0)
		var ankle: Vector3 = knee + t * Vector3(-11.4 * sin(b * 0.5), 11.4 * cos(b * 0.5), 0.0)
		var foot: Basis = _lean(float(e[2]), 0.0, 6.0 * side)
		legs.append([knee, t, b, ankle, foot, side < 0.0])
		low = maxf(low, maxf((ankle + foot * Vector3(6.0, 2.45, 0.0)).y, (ankle + foot * Vector3(-3.6, 2.45, 0.0)).y))
	var hip := Vector3(0.0, -low, 0.0)
	for e in legs:
		_part("LEG", hip + (e[0] as Vector3), e[1], Vector3(-6.4, -16.6, -4.4), Vector3(6.4, 11.0, 5.0), float(e[2]), bool(e[5]))
		_part("BOOT", hip + (e[3] as Vector3), e[4], Vector3(-4.2, -7.0, -3.4), Vector3(6.4, 2.6, 3.4), 0.0, bool(e[5]))
	var lean: float = float(how["trunk"])
	var trunk: Basis = _lean(lean, 0.0, 3.0)
	_part("TORSO", hip, trunk, Vector3(-6.4, -19.6, -6.2), Vector3(6.2, 4.4, 6.2))
	_part("BELT", hip, _lean(lean * 0.5, 0.0, -2.0), Vector3(-6.2, -6.6, -6.4), Vector3(6.2, 3.8, 6.6))
	_part("PACK", hip + trunk * Vector3(-0.35, 0.0, 0.0), trunk, Vector3(-8.0, -15.6, -5.4), Vector3(-1.6, -4.4, 5.8))
	_part("COWL", hip, trunk, Vector3(-7.4, -19.4, -7.6), Vector3(7.4, -9.4, 7.6))
	if not bool(how.get("bench", false)):
		_part("TAIL", hip + Vector3(-4.7, 6.0, -0.4), _lean(6.0) * Basis(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0)), Vector3(-4.4, -8.0, -2.4), Vector3(4.4, 10.2, 2.4))
	_part("HEAD", hip + trunk * Vector3(0.45, -17.0, 0.0), _lean(float(how["nod"]), 0.0, -head_turn), Vector3(-7.0, -13.0, -5.6), Vector3(6.6, 3.8, 5.6))
	for i in 2:
		var left: bool = i == 1
		var side: float = -1.0 if left else 1.0
		var e: Array = how["arms"][i]
		var swing: float = float(e[0])
		var b: float = float(e[1])
		var fist: bool = bool(how.get("fist", false)) and not left
		var arm: Basis = _lean(swing, float(e[2]) * side, -10.0 * side)
		var shoulder: Vector3 = hip + trunk * Vector3(-0.2, -14.2, 5.9 * side)
		var elbow: Vector3 = shoulder + arm * Vector3(-7.8 * sin(b * 0.5), 7.8 * cos(b * 0.5), 0.0)
		var wrist: Vector3 = elbow + arm * Vector3(7.4 * sin(b * 0.5), 7.4 * cos(b * 0.5), 0.0)
		_part("PAULDRON", shoulder, _lean(swing * 0.5, 11.0 * side, -12.0 * side), Vector3(-4.0, -4.2, -4.0), Vector3(4.0, 5.2, 4.4), 0.0, left)
		_part("SLEEVE", elbow, arm, Vector3(-6.0, -11.0, -3.6), Vector3(6.6, 9.4, 3.6), -b, left)
		_part("HAND", wrist, _lean(swing - rad_to_deg(b * 0.5) - 3.5, 0.0, -8.0 * side), Vector3(-3.6, -4.4, -3.2), Vector3(4.6, 5.4, 3.4), 0.5 if fist else 0.3, left)
		if not left:
			hand = feet + _yaw(-look) * (wrist + Vector3(0.6, 2.6, 0.0)) * size_

# ── 결말 ──────────────────────────────────────────────────
# 1m 가 32 이고 요원의 키는 56 이다(방과 같다. 차와 전봇대와 등을 방의 부품에서 그대로 가져온다). 요원은 눈 앞 11m 쯤에 세운다.
# 자리는 _spot(화면의 x, 눈에서의 거리)로 적는다. 땅은 눈보다 land - eye.y 만큼 아래에 있고, 지평선은 언제나 화면의 eye.y 다.

const TALL_M: float = 56.0
const HEAD: int = 256            # 전조등(G.DOOR0). 빛줄기를 따로 굽는다
const TAIL: int = 512            # 후미등(G.DOOR1)

var land: float = 0.0

func _spot(x: float, d: float, up: float = 0.0) -> Vector3:
	var z: float = Kit.EYE_D - d
	return Vector3(_x(x, z), land - up, z)

# 하늘이나 천장이 고르게 비추는 옅은 빛. 카메라 뒤 위쪽의 넓은 등이라 이쪽을 보는 면에 닿는다
func _fill(e: float, col: Color, from: Vector3 = Vector3(-0.30, -0.80, 0.90)) -> void:
	var aim := Vector3(eye.x, land - 20.0, 860.0)
	_soft(aim + from.normalized() * 1500.0, aim, 520.0, e, col, G.SKY)

# 몸에 붙은 자리. v 는 부품의 좌표(앞이 +x, 위가 -y)이고 원점은 두 발 사이의 땅이다
func _on_body(v: Vector3) -> Vector3:
	return feet + _yaw(-look) * v * size_

# 손에 든 드라이브. yaw 는 앞판이 보는 쪽(0 이면 보는 사람 쪽)
func _carried(yaw: float, seen: float) -> void:
	big = 9.6 / 192.0
	turn = Basis(Vector3.UP, deg_to_rad(yaw))
	org = hand + turn * Vector3(0.0, 70.0 * big, 10.0 * big)
	_as("near", _drive.bind(seen, 0.0))

# ── 반출. 새벽 도로의 인계 ────────────────────────────────

func _road(warm: bool) -> void:
	land = eye.y + 20.0
	_as("far", _road_sky.bind(warm))
	_as("near", _roadside)
	var dawn := Color(1.0, 0.60, 0.34) if warm else Color(0.60, 0.76, 1.0)
	s.moonlight(Vector3(700.0, land - 30.0, 900.0), Vector3(0.62, -0.13, -0.77), 1.5 if warm else 0.55, G.MOON, dawn)
	st.skylight(-2300.0, 3200.0, land, 0.13 if warm else 0.10, {"group": G.SKY, "col": Color(0.60, 0.75, 1.0)})
	if warm:
		_as("near", _van.bind(_x(856.0, 860.0) + 82.4, 860.0, -1.0, true))
		_as("near", _client.bind(_spot(800.0, 412.0), 58.0, 48.0))
		_pose(_spot(552.0, 362.0), TALL_M, -84.0, OFFER)
		_carried(14.0, 1.0)
		_fill(0.27, Color(0.58, 0.72, 1.0))
	else:
		_as("near", _van.bind(_x(968.0, 640.0) + 82.4, 640.0, 1.0, false))
		for z in [662.0, 618.0]:      # 바퀴 자국
			k.mark(Kit.K.TYRE, Vector3(700.0, land, float(z)), Vector2(300.0, 4.4), Kit.F.TOP, Color(0.010, 0.010, 0.011), 0.85, Vector4(8.0, 0.0, 0.0, 0.0))
		_pose(_spot(552.0, 356.0), TALL_M, -76.0, STAND, -4.0)
		_fill(0.24, Color(0.58, 0.72, 1.0))

# 하늘과 먼 도시(Night)는 화면 가운데의 눈을 기준으로 자리를 잡는다. 우리 눈이 비켜선 만큼 빼고 적어야 화면의 그 자리에 온다
func _n(x: float) -> float:
	return x - (eye.x - Kit.REST.x) * 0.955

func _road_sky(warm: bool) -> void:
	s.sky({"horizon": eye.y, "clouds": 0.70, "reach": 74.0 if warm else 96.0, "x0": -500.0, "x1": 1800.0, "y0": -120.0, "y1": 560.0,
		"top": Color(0.0040, 0.0072, 0.0140), "low": Color(0.0250, 0.0310, 0.0420) if warm else Color(0.0270, 0.0350, 0.0470),
		"glow": Color(0.1050, 0.0480, 0.0190) if warm else Color(0.0150, 0.0165, 0.0190)})
	s.city(_n(520.0), _n(1340.0), eye.y + 12.0, 16.0, 92.0, 0.955, {"seed": 47, "lit": 0.12, "power": 0.22, "haze": 0.50})
	s.works(_n(150.0), _n(520.0), eye.y + 12.0, 46.0, 0.95, {"seed": 703, "haze": 0.48})
	s.silo(_n(326.0), eye.y + 10.0, 92.0, 0.93, {"haze": 0.34, "lit": 0.10, "sparks": 6})

func _roadside() -> void:
	k.block(Vector3(-9000.0, land + 1.0, -16000.0), Vector3(12000.0, land + 20.0, 525.0), Kit.M.GRAVEL, {"tint": Color(0.070, 0.074, 0.066), "seed": 4, "takes": true})
	k.block(Vector3(-5000.0, land, 516.0), Vector3(7000.0, land + 20.0, 1298.0), Kit.M.ASPHALT, {"tint": Color(0.074, 0.075, 0.078), "b": Vector4(0.9, 0.5, 0.5, 0.45), "seed": 12, "takes": true})
	k.block(Vector3(-5000.0, land - 0.12, 560.0), Vector3(7000.0, land + 1.0, 563.6), Kit.M.PAINT, {"tint": Color(0.30, 0.30, 0.29), "wear": 0.9, "r": 0.0})
	var d: RandomNumberGenerator = st.dice(Vector3(4.0, 9.0, 2.0))
	# 가드레일. 도로를 따라 끊긴 자리가 있고, 받은 자리의 끝은 휘어 있다. [화면에서 시작하는 x, 끝나는 x]
	var zinc: Dictionary = {"tint": Color(0.200, 0.210, 0.220), "wear": 0.5, "r": 0.5, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	for e in [[-60.0, 352.0], [470.0, 742.0], [1012.0, 1400.0]]:
		var a: Vector3 = _spot(float(e[0]), 800.0, 20.0)
		var b: Vector3 = _spot(float(e[1]), 800.0, 20.0)
		k.block(a + Vector3(0.0, -5.0, -0.7), b + Vector3(0.0, 5.0, 0.2), Kit.M.PAINT, zinc)
		for dy in [-3.1, 3.1]:
			k.bar(Kit.S.CYL, a + Vector3(0.0, float(dy), 0.6), b + Vector3(0.0, float(dy), 0.6), 1.9, 1.5, Kit.M.PAINT, zinc, 90.0)
		var x: float = a.x + 10.0
		while x < b.x - 4.0:
			k.block(Vector3(x - 1.8, land - 24.0, a.z - 6.0), Vector3(x + 1.8, land + 2.0, a.z - 1.0), Kit.M.PAINT, zinc)
			x += d.randf_range(98.0, 142.0)
	var bent: Vector3 = _spot(352.0, 800.0, 20.0)
	k.bar(Kit.S.BOX, bent, bent + Vector3(23.0, 9.0, 13.0), 0.5, 5.0, Kit.M.PAINT, zinc)
	_grass(-40.0, 1320.0, 790.0, 830.0, 150, 10.0, 3)
	_grass(-40.0, 1320.0, 830.0, 1000.0, 130, 16.0, 7)

# 승합차. dir 은 앞이 향하는 쪽. on 이면 전조등을, 아니면 후미등을 키운다
func _van(x: float, z: float, dir: float, on: bool) -> void:
	st.car(x, land, z, dir, 1, {"on": not on, "tint": Color(0.120, 0.132, 0.146), "dust": 0.25, "rust": 0.06})
	for sz in [-23.0, 23.0]:
		var nose := Vector3(x + 83.4 * dir, land - 25.0, z + float(sz))
		k.rect_light(nose + Vector3(1.5 * dir, 0.0, 0.0), Vector3(0.0, 0.0, 3.4), Vector3(0.0, 2.6, 0.0), Vector3(dir, 0.050, 0.10 if on else 0.0), Color(1.0, 0.90, 0.74), 3000.0 if on else 1500.0, 7.0, 34.0, HEAD)
		var back := Vector3(x - 83.0 * dir, land - 30.0, z + float(sz) * 1.08)
		k.ball_light(back - Vector3(2.5 * dir, 0.0, 0.0), 2.2, Color(1.0, 0.055, 0.030), 26.0 if on else 60.0, TAIL)
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.block(nose - Vector3(0.6, 2.8, 3.6), nose + Vector3(0.6, 2.8, 3.6), Kit.M.LAMP, {"tint": Color(1.0, 0.92, 0.78), "b": Vector4(9.0, 0.0, 0.0, 0.0)})
		k.block(back - Vector3(0.9, 5.0, 1.9), back + Vector3(0.9, 5.0, 1.9), Kit.M.LAMP, {"tint": Color(1.0, 0.060, 0.030), "b": Vector4(4.0, 0.0, 0.0, 0.0)})
		k.kind = keep

# 의뢰인. 긴 외투를 입고 차 앞에서 기다린다. 전조등을 등져 얼굴은 보이지 않는다. at_ 은 발밑, tall 은 키, yaw 는 왼쪽에서 보는 사람 쪽으로 돌아선 각도다
func _client(at_: Vector3, tall: float, yaw: float) -> void:
	var q: float = tall / 58.0
	var way := Basis(Vector3.UP, deg_to_rad(yaw))
	var coat: Dictionary = {"tint": Color(0.040, 0.042, 0.050), "seed": 15}
	var v := func(x: float, y: float, z: float) -> Vector3: return at_ + way * (Vector3(-x, -y, z) * q)
	var ball := func(c: Vector3, half: Vector3, mat: int, o: Dictionary) -> void: k.put(Kit.S.BALL, c, half * q, mat, o.merged({"quat": way.get_rotation_quaternion()}))
	for sz in [-1.0, 1.0]:
		k.bar(Kit.S.CONE, v.call(0.2, 26.0, 2.8 * float(sz)), v.call(0.9 * float(sz), 2.4, 3.3 * float(sz)), 2.6 * q, 2.6 * q, Kit.M.TARP, coat.merged({"a": Vector4(2.6, 2.0, 0.0, 0.0) * q}))
		ball.call(v.call(1.4 + 0.9 * float(sz), 1.5, 3.4 * float(sz)), Vector3(4.2, 1.6, 1.8), Kit.M.RUBBER, {"tint": Color(0.020, 0.020, 0.022)})
		# 팔. 두 손을 외투 주머니에 넣었다
		ball.call(v.call(0.0, 46.4, 6.8 * float(sz)), Vector3(3.3, 3.3, 3.2), Kit.M.TARP, coat)
		k.bar(Kit.S.CONE, v.call(0.0, 46.4, 7.2 * float(sz)), v.call(-1.6, 35.4, 9.8 * float(sz)), 2.7 * q, 2.7 * q, Kit.M.TARP, coat.merged({"a": Vector4(2.7, 2.3, 0.0, 0.0) * q}))
		k.bar(Kit.S.CONE, v.call(-1.6, 35.4, 9.8 * float(sz)), v.call(2.2, 27.4, 7.2 * float(sz)), 2.3 * q, 2.3 * q, Kit.M.TARP, coat.merged({"a": Vector4(2.3, 1.9, 0.0, 0.0) * q}))
		ball.call(v.call(-1.6, 35.4, 9.8 * float(sz)), Vector3(2.4, 2.4, 2.4), Kit.M.TARP, coat)
		k.bar(Kit.S.BOX, v.call(1.2, 48.6, 3.4 * float(sz)), v.call(-0.8, 53.4, 3.0 * float(sz)), 2.6 * q, 0.6 * q, Kit.M.TARP, coat.merged({"r": 0.4 * q}), yaw)      # 세운 깃
	ball.call(v.call(0.0, 41.6, 0.0), Vector3(5.0, 9.4, 7.6), Kit.M.TARP, coat)
	ball.call(v.call(-0.2, 47.0, 0.0), Vector3(4.0, 3.6, 8.2), Kit.M.TARP, coat)
	# 외투 자락. 허리에서 무릎 아래까지 벌어지고 앞이 조금 열려 있다
	for e in [[0.0, 0.0, 5.4, 6.6], [-0.4, 3.0, 5.0, 6.4], [-0.4, -3.0, 5.0, 6.4], [-1.6, 0.6, 5.0, 7.0]]:
		k.bar(Kit.S.CONE, v.call(float(e[0]), 40.0, float(e[1]) * 0.8), v.call(float(e[0]) * 1.4, 11.0, float(e[1]) * 1.5), 5.0 * q, 5.0 * q, Kit.M.TARP, coat.merged({"a": Vector4(float(e[2]), float(e[3]), 0.0, 0.0) * q}))
	k.bar(Kit.S.CYL, v.call(0.0, 49.0, 0.0), v.call(0.3, 53.0, 0.0), 2.0 * q, 2.0 * q, Kit.M.PLAIN, {"tint": Color(0.16, 0.11, 0.085)})
	ball.call(v.call(0.6, 55.0, 0.0), Vector3(3.3, 4.0, 2.8), Kit.M.PLAIN, {"tint": Color(0.17, 0.12, 0.090), "b": Vector4(0.0, 0.6, 0.0, 0.0)})
	ball.call(v.call(-0.4, 56.3, 0.0), Vector3(3.4, 3.2, 3.1), Kit.M.TARP, {"tint": Color(0.022, 0.020, 0.020)})      # 짧은 머리

# 키 작은 풀. [화면의 왼쪽, 오른쪽, 가까운 거리, 먼 거리]에 n 포기를 흩는다
func _grass(x0: float, x1: float, d0: float, d1: float, n: int, high: float, seed_: int) -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(float(seed_), 3.0, 8.0))
	for i in n:
		var foot: Vector3 = _spot(d.randf_range(x0, x1), d.randf_range(d0, d1))
		for j in 5:
			var tip := Vector3(d.randf_range(-0.55, 0.55), -1.0, d.randf_range(-0.5, 0.5)) * high * d.randf_range(0.4, 1.1)
			k.bar(Kit.S.CONE, foot + tip + Vector3(d.randf_range(-3.0, 3.0), 0.0, 0.0), foot, 0.42, 0.42, Kit.M.PLAIN, {"tint": Color(0.066, 0.068, 0.046) * d.randf_range(0.6, 1.3), "a": Vector4(0.10, 0.42, 0.0, 0.0), "b": Vector4(0.0, 1.0, 0.0, 0.0)})

# ── 파기. 담장 뒤의 불 ────────────────────────────────────
# 단지의 담 밖 구석이다. 담 너머로 저장고가 보인다. 불은 게임이 그리고(fire.gdshader) 여기에는 불이 비춘 빛만 담는다.

const YARD_WALL: float = 780.0

func _ashes(warm: bool) -> void:
	land = eye.y + 22.0
	yard = land
	tank = Vector3(_x(1092.0, -4200.0), 0.0, -4200.0)
	tank_top = yard - 1406.0
	beacon_up = 352.0
	decks = [tank_top, yard - 985.0, yard - 594.0, yard - 202.0]
	_as("far", _ashes_sky.bind(warm))
	_as("far", _tank)
	_as("near", _back_wall.bind(warm))
	var at_: Vector3 = _spot(760.0, 400.0)
	_as("drum", _firebin.bind(at_, warm))
	for e in [[-368.0, 850.0, -330.0, 760.0, 9000.0], [-61.0, 940.0, 20.0, 560.0, 11000.0], [247.0, 850.0, 330.0, 760.0, 9000.0]]:
		p.flood(Vector3(tank.x + float(e[0]), yard - 20.0, tank.z + float(e[1])), Vector3(tank.x + float(e[2]), tank_top + float(e[3]), tank.z + 300.0), Vector2(26.0, 18.0), float(e[4]), 22.0, 62.0, G.YARD, SODIUM)
	s.moonlight(Vector3(tank.x, 0.0, tank.z), Vector3(-0.86, -0.46, 0.24), 0.30 if warm else 0.9, G.SWEEP, Color(0.62, 0.78, 1.0))
	_fill(0.05 if warm else 0.46, Color(0.66, 0.80, 1.0))
	if warm:
		k.ball_light(at_ + Vector3(0.0, -41.0, 3.0), 7.0, FIRE.lerp(Color(1.0, 0.56, 0.20), 0.35), 52.0, G.LAMP)
		k.ball_light(at_ + Vector3(2.0, -62.0, 0.0), 6.0, FIRE, 26.0, G.LAMP)
		big = 9.6 / 192.0
		turn = Basis(Vector3.BACK, deg_to_rad(-11.0)) * Basis(Vector3.UP, deg_to_rad(9.0))
		org = at_ + Vector3(0.6, -30.6, 1.0)
		_as("drive", _drive.bind(0.95, 0.0))
		_pose(_spot(604.0, 392.0), TALL_M, -80.0, STAND.merged({"nod": 11.0}, true), 0.0)
	else:
		k.ball_light(at_ + Vector3(0.0, -26.0, 0.0), 5.0, Color(1.0, 0.16, 0.040), 1.6, G.LAMP)
		_pose(_spot(1072.0, 462.0), TALL_M, -3.0, WALK)
		var door: Rect2 = _gap()
		k.rect_light(Vector3(door.get_center().x, door.get_center().y, YARD_WALL - 60.0), Vector3(door.size.x * 0.5, 0.0, 0.0), Vector3(0.0, door.size.y * 0.5, 0.0), Vector3(0.0, 0.10, 1.0), Color(0.72, 0.85, 1.0), 6.0, 50.0, 86.0, G.MOON)
		var mist: int = k.kind      # 셔터 밖은 안개 낀 새벽이라 아무것도 보이지 않는다
		k.kind = Kit.LENS
		_as("near", func() -> void: k.block(Vector3(door.position.x - 300.0, door.position.y - 34.0, 560.0), Vector3(door.end.x + 300.0, land + 1.0, 562.0), Kit.M.LAMP, {"tint": Color(0.66, 0.78, 0.94), "b": Vector4(0.24, 0.0, 0.0, 0.0)}))
		k.kind = mist

func _ashes_sky(warm: bool) -> void:
	s.sky({"horizon": 300.0, "clouds": 0.66, "reach": 150.0, "x0": -500.0, "x1": 1800.0, "y0": -120.0, "y1": 560.0,
		"top": Color(0.0022, 0.0042, 0.0080) if warm else Color(0.0150, 0.0200, 0.0280), "low": Color(0.0080, 0.0140, 0.0220) if warm else Color(0.0620, 0.0740, 0.0900),
		"glow": Color(0.0130, 0.0070, 0.0030) if warm else Color(0.0220, 0.0200, 0.0180)})
	s.works(_n(700.0), _n(1010.0), 330.0, 120.0, 0.93, {"seed": 703, "haze": 0.40 if warm else 0.62})

# 셔터가 달린 자리
func _gap() -> Rect2:
	var a: float = _x(1000.0, YARD_WALL)
	return Rect2(a, land - 68.0, _x(1172.0, YARD_WALL) - a, 68.0)

func _back_wall(warm: bool) -> void:
	var door: Rect2 = _gap()
	var top: float = land - 90.0
	var conc: Dictionary = {"tint": CONC * 0.86, "b": Vector4(150.0, 45.0, 0.6, 0.6), "wear": 0.7, "seed": 14, "takes": true}
	k.block(Vector3(-5000.0, land, YARD_WALL - 60.0), Vector3(7000.0, land + 20.0, 1298.0), Kit.M.ASPHALT, {"tint": Color(0.080, 0.080, 0.082), "b": Vector4(0.6, 0.5, 0.6, 0.5), "seed": 22, "takes": true})
	st.wall_with(-1500.0, 2900.0, top, land + 4.0, YARD_WALL, Kit.M.CONCRETE, conc, [door], 12.0)
	k.block(Vector3(-1500.0, top - 4.0, YARD_WALL - 15.0), Vector3(2900.0, top + 1.0, YARD_WALL + 3.0), Kit.M.CONCRETE, conc.merged({"tint": CONC, "r": 0.8}, true))
	k.block(Vector3(-1500.0, land - 4.0, YARD_WALL), Vector3(door.position.x - 4.0, land + 2.0, YARD_WALL + 3.0), Kit.M.CONCRETE, conc.merged({"tint": CONC * 0.7, "r": 0.8}, true))
	for x in [150.0, 338.0, 505.0, 700.0, 985.0, 1180.0]:      # 담을 받치는 기둥
		var wx: float = _x(float(x), YARD_WALL) if float(x) != 985.0 else door.position.x - 16.0
		if wx > door.position.x - 20.0 and wx < door.end.x + 6.0 and float(x) != 985.0:
			continue
		k.block(Vector3(wx, top - 1.0, YARD_WALL), Vector3(wx + 9.0, land, YARD_WALL + 3.4), Kit.M.CONCRETE, conc.merged({"tint": CONC * 0.78, "r": 0.8, "seed": int(x) & 63}, true))
	# 셔터. 위의 통에 감긴다. 떠난 사람이 있을 때는 걷혀 있고 새벽빛이 든다
	var zinc: Dictionary = {"tint": Color(0.150, 0.156, 0.162), "wear": 0.6, "r": 0.4, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	for x in [door.position.x - 3.0, door.end.x]:
		k.block(Vector3(float(x), door.position.y, YARD_WALL - 4.0), Vector3(float(x) + 3.0, land, YARD_WALL + 3.0), Kit.M.PAINT, zinc)
	k.block(Vector3(door.position.x - 5.0, door.position.y - 9.0, YARD_WALL - 2.0), Vector3(door.end.x + 5.0, door.position.y + 1.0, YARD_WALL + 9.0), Kit.M.PAINT, zinc)
	var y: float = door.position.y + 1.0
	while y < (land - 1.0 if warm else door.position.y + 9.0):
		k.bar(Kit.S.CYL, Vector3(door.position.x, y, YARD_WALL - 3.0), Vector3(door.end.x, y, YARD_WALL - 3.0), 1.5, 0.9, Kit.M.PAINT, zinc, 90.0)
		y += 2.8
	# 물받이 관, 상자 둘, 벽을 타고 내린 물자국
	st.downpipe(_x(906.0, YARD_WALL), top + 2.0, land, YARD_WALL, 2.6)
	for e in [[424.0, 500.0, 0.0, 23.0, 5.0], [450.0, 498.0, 23.0, 16.0, -9.0]]:
		var a: Vector3 = _spot(float(e[0]), 496.0)
		var b: Vector3 = _spot(float(e[1]), 496.0)
		k.put(Kit.S.BOX, Vector3((a.x + b.x) * 0.5, land - float(e[2]) - float(e[3]) * 0.5, a.z), Vector3((b.x - a.x) * 0.5, float(e[3]) * 0.5, 9.0), Kit.M.WOOD, {"rot": Vector3(0.0, float(e[4]), 0.0), "tint": Color(0.130, 0.104, 0.074), "wear": 0.8, "r": 0.6, "seed": int(e[0])})
	for e in [[230.0, 40.0], [590.0, 62.0], [812.0, 34.0], [1230.0, 52.0]]:
		k.mark(Kit.K.RUN, Vector3(_x(float(e[0]), YARD_WALL), top + 34.0, YARD_WALL), Vector2(float(e[1]) * 0.4, 34.0), Kit.F.WALL, Color(0.020, 0.022, 0.022), 0.6)
	_grass(-30.0, 420.0, 505.0, 519.0, 60, 7.0, 5)
	_grass(520.0, 900.0, 508.0, 519.0, 34, 5.0, 6)

# 구멍을 뚫은 드럼통. at_ 은 바닥의 가운데
func _firebin(at_: Vector3, warm: bool) -> void:
	var skin: Dictionary = {"tint": Color(0.150, 0.092, 0.062), "wear": 0.9, "r": 0.2, "b": Vector4(1.0, 0.0, 0.0, 1.0), "seed": 9}
	k.put(Kit.S.TUBE, at_ + Vector3(0.0, -14.0, 0.0), Vector3(9.3, 14.0, 9.3), Kit.M.RUST, skin.merged({"a": Vector4(0.6, 0.0, 0.0, 0.0)}))
	k.put(Kit.S.CYL, at_ + Vector3(0.0, -8.0, 0.0), Vector3(9.0, 7.6, 9.0), Kit.M.PLAIN, {"tint": Color(0.010, 0.009, 0.009)})
	for y in [0.7, 9.6, 18.8, 27.4]:
		k.put(Kit.S.TUBE, at_ + Vector3(0.0, -float(y), 0.0), Vector3(9.9, 0.7, 9.9), Kit.M.RUST, skin.merged({"a": Vector4(1.1, 0.0, 0.0, 0.0), "tint": Color(0.120, 0.076, 0.054)}, true))
	var keep: int = k.kind
	k.kind = Kit.LENS
	for e in [[-34.0, 14.4], [-9.0, 15.4], [19.0, 14.2], [-21.0, 5.4], [8.0, 5.0], [41.0, 5.8]]:      # 옆구리의 바람구멍
		var a: float = deg_to_rad(float(e[0]))
		k.put(Kit.S.BALL, at_ + Vector3(sin(a) * 9.2, -float(e[1]), cos(a) * 9.2), Vector3(1.25, 1.5, 0.5), Kit.M.LAMP if warm else Kit.M.PLAIN, {"rot": Vector3(0.0, float(e[0]), 0.0), "tint": Color(1.0, 0.44, 0.10) if warm else Color(0.006, 0.006, 0.006), "b": Vector4(2.6, 0.0, 0.0, 0.0) if warm else Vector4.ZERO})
	k.kind = keep
	if not warm:      # 꺼져 가는 재. 통 위로 조금 솟아 있다
		var d: RandomNumberGenerator = st.dice(at_)
		for i in 26:
			var a: float = d.randf_range(0.0, TAU)
			var r: float = sqrt(d.randf()) * 7.6
			var hot: bool = i % 4 == 0
			k.put(Kit.S.ROCK, at_ + Vector3(cos(a) * r, -27.6 - (7.6 - r) * 0.34, sin(a) * r), Vector3(d.randf_range(1.2, 2.4), d.randf_range(0.8, 1.6), d.randf_range(1.2, 2.2)), Kit.M.LAMP if hot else Kit.M.GRAVEL,
				{"tint": Color(1.0, 0.13, 0.030) if hot else Color(0.045, 0.043, 0.042), "b": Vector4(0.8, 0.0, 0.0, 0.0) if hot else Vector4.ZERO, "seed": i})

# ── 은닉. 새벽으로 난 길 ──────────────────────────────────
# 곧은 길의 한가운데에서 소실점을 본다. 산 너머로 해가 막 올라오려 한다. 요원의 그림자가 이쪽으로 길게 늘어진다.

func _way_out() -> void:
	land = eye.y + 27.5
	_as("far", _morning_hills)
	_as("near", _long_road)
	_as("near", _wire_line)
	# 해. s.moonlight 의 등은 3400 밖에 있어 그 너머의 들이 검게 남는다. 훨씬 먼 데 둔다
	var sun: Vector3 = Vector3(0.13, -0.115, -1.0).normalized()
	var su: Vector3 = Vector3.UP.cross(sun).normalized()
	k.rect_light(Vector3(eye.x - 20.0, land - 20.0, 930.0) + sun * 21000.0, su * 370.0, sun.cross(su).normalized() * 370.0, -sun, Color(1.0, 0.62, 0.36), 3.4 * 21000.0 * 21000.0 / (4.0 * 370.0 * 370.0), 40.0, 54.0, G.MOON)
	_fill(0.11, Color(0.56, 0.72, 1.0))
	_pose(_spot(772.0, 366.0), TALL_M, -4.0, CARRY)
	_carried(20.0, 1.0)

func _morning_hills() -> void:
	s.sky({"horizon": eye.y, "clouds": 0.74, "reach": 50.0, "x0": -700.0, "x1": 1900.0, "y0": -120.0, "y1": 560.0,
		"top": Color(0.0040, 0.0078, 0.0165), "low": Color(0.0300, 0.0340, 0.0440), "glow": Color(0.2100, 0.0920, 0.0340)})
	s.ridge(_n(-80.0), _n(1360.0), eye.y + 10.0, 84.0, 0.970, {"seed": 300, "haze": 0.44})
	s.ridge(_n(-80.0), _n(1360.0), eye.y + 12.0, 46.0, 0.950, {"seed": 317, "haze": 0.22})

func _long_road() -> void:
	var a: float = eye.x - 124.0
	var b: float = eye.x + 100.0
	k.block(Vector3(-16000.0, land + 1.4, -24000.0), Vector3(18000.0, land + 20.0, 1298.0), Kit.M.GRAVEL, {"tint": Color(0.080, 0.078, 0.060), "seed": 4, "takes": true})
	k.block(Vector3(a, land, -24000.0), Vector3(b, land + 20.0, 1298.0), Kit.M.ASPHALT, {"tint": Color(0.080, 0.080, 0.082), "b": Vector4(0.55, 0.5, 0.6, 0.5), "seed": 31, "takes": true})
	var paint: Dictionary = {"tint": Color(0.36, 0.35, 0.32), "wear": 0.85, "r": 0.0}
	for x in [a + 6.0, b - 6.0]:
		k.block(Vector3(float(x) - 1.8, land - 0.12, -24000.0), Vector3(float(x) + 1.8, land + 1.0, 1290.0), Kit.M.PAINT, paint)
	var z: float = 1282.0
	while z > -9000.0:
		k.block(Vector3(eye.x - 13.8, land - 0.12, z - 96.0), Vector3(eye.x - 10.2, land + 1.0, z), Kit.M.PAINT, paint)
		z -= 256.0
	# 길섶의 풀. 가까울수록 촘촘하다
	var d: RandomNumberGenerator = st.dice(Vector3(5.0, 1.0, 4.0))
	for i in 900:
		var far_: float = 150.0 + 1500.0 * pow(d.randf(), 1.7)
		var side: bool = d.randf() < 0.55
		var x: float = a - 4.0 - 760.0 * pow(d.randf(), 2.0) * (0.3 + far_ / 1200.0) if side else b + 4.0 + 640.0 * pow(d.randf(), 2.0) * (0.3 + far_ / 1200.0)
		var foot := Vector3(x, land + 2.0, Kit.EYE_D - far_)
		var high: float = d.randf_range(5.0, 15.0)
		for j in 3:
			k.bar(Kit.S.CONE, foot + Vector3(d.randf_range(-0.5, 0.5), -1.0, d.randf_range(-0.5, 0.5)) * high + Vector3(d.randf_range(-3.0, 3.0), 0.0, 0.0), foot, 0.4, 0.4, Kit.M.PLAIN, {"tint": Color(0.080, 0.074, 0.044) * d.randf_range(0.6, 1.3), "a": Vector4(0.10, 0.4, 0.0, 0.0), "b": Vector4(0.0, 1.0, 0.0, 0.0)})

# 길을 따라 멀어지는 전봇대. 사이가 조금씩 다르다
func _wire_line() -> void:
	var was: Array = []
	for far_ in [150.0, 660.0, 1120.0, 1650.0, 2240.0, 3000.0, 3950.0, 5300.0, 7300.0]:
		var now: Array = st.pole(eye.x + 206.0, land + 2.0, Kit.EYE_D - float(far_), {"h": 288.0, "can": float(far_) == 1120.0, "lean": 2.0 if int(far_) % 20 == 0 else -3.0})
		if not was.is_empty():
			st.wires(was, now, 20.0)
		was = now

# 불 하나 켜진 정류장. 요원은 빈 의자에 혼자 앉아 있고 가슴 주머니에서 두 눈이 내다본다.
func _bus_stop() -> void:
	land = eye.y + 28.0
	_as("far", _stop_sky)
	_as("near", _shelter)
	var x: float = _x(752.0, 846.0)
	_pose(Vector3(x, land, 843.0), TALL_M, -142.0, SIT, 0.0)
	# 가슴 주머니와 그 속의 드라이브
	var way: Vector3 = _yaw(-look) * Vector3(1.0, 0.0, 0.0)
	turn = Basis(Vector3.UP.cross(way), Vector3.UP, way) * Basis(Vector3.RIGHT, deg_to_rad(10.0))
	big = 9.6 / 192.0
	org = _on_body(Vector3(10.0, -28.5, 0.0))
	_as("near", _drive.bind(0.9, 0.0))
	k.ball_light(org + turn * Vector3(0.0, -1.0, 9.0), 1.6, CYAN, 90.0, G.EYE)
	_as("near", func() -> void: k.put(Kit.S.PLATES, org + turn * Vector3(0.0, 4.1, -1.2), Vector3(5.6, 2.4, 1.9), Kit.M.TARP, {"quat": turn.get_rotation_quaternion(), "tint": WEAVE * 0.42, "r": 1.5, "a": Vector4(4.805, 0.0, 0.0, 0.0)}))
	k.rect_light(Vector3(794.0, land - 79.6, 852.0), Vector3(40.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.6), Vector3(0.0, 1.0, 0.12), Color(0.84, 0.94, 1.0), 26.0, 62.0, 88.0, G.LAMP)
	_fill(0.045, Color(0.58, 0.74, 1.0))

func _stop_sky() -> void:
	s.sky({"horizon": eye.y, "clouds": 0.60, "reach": 120.0, "x0": -600.0, "x1": 1900.0, "y0": -120.0, "y1": 560.0,
		"top": Color(0.0022, 0.0042, 0.0080), "low": Color(0.0090, 0.0145, 0.0225), "glow": Color(0.0150, 0.0080, 0.0034)})
	s.city(_n(-60.0), _n(1340.0), eye.y + 12.0, 60.0, 190.0, 0.950, {"seed": 61, "lit": 0.13, "power": 0.20, "haze": 0.46})

func _shelter() -> void:
	k.block(Vector3(-9000.0, land + 5.0, -9000.0), Vector3(11000.0, land + 20.0, 700.0), Kit.M.ASPHALT, {"tint": Color(0.060, 0.060, 0.063), "b": Vector4(0.8, 0.5, 0.6, 0.5), "seed": 8, "takes": true})
	k.block(Vector3(-3000.0, land, 760.0), Vector3(5000.0, land + 20.0, 905.0), Kit.M.TILE, {"tint": Color(0.150, 0.152, 0.158), "b": Vector4(16.0, 16.0, 0.5, 0.3), "r": 0.0, "seed": 5, "takes": true})
	k.block(Vector3(-3000.0, land - 0.2, 903.0), Vector3(5000.0, land + 20.0, 909.0), Kit.M.CONCRETE, {"tint": CONC * 0.9, "r": 0.8, "seed": 6, "takes": true})
	k.block(Vector3(-3000.0, land + 4.6, 700.0), Vector3(5000.0, land + 20.0, 1298.0), Kit.M.ASPHALT, {"tint": Color(0.070, 0.070, 0.073), "b": Vector4(1.0, 0.5, 0.5, 0.45), "seed": 19, "takes": true})
	# 길 건너의 낮은 담
	k.block(Vector3(-3000.0, land - 26.0, 440.0), Vector3(5000.0, land + 6.0, 446.0), Kit.M.CONCRETE, {"tint": CONC * 0.5, "b": Vector4(190.0, 60.0, 0.6, 0.6), "wear": 0.7, "seed": 44, "takes": true})
	var steel: Dictionary = {"tint": Color(0.120, 0.128, 0.138), "wear": 0.10, "r": 0.6, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	for x in [722.0, 860.0]:
		for z in [830.0, 888.0]:
			k.block(Vector3(float(x) - 1.5, land - 84.0, float(z) - 1.5), Vector3(float(x) + 1.5, land, float(z) + 1.5), Kit.M.PAINT, steel)
			k.block(Vector3(float(x) - 3.2, land - 1.0, float(z) - 3.2), Vector3(float(x) + 3.2, land, float(z) + 3.2), Kit.M.PAINT, steel)
	# 지붕. 앞쪽으로 조금 더 나왔고 가장자리에 물막이가 있다
	k.block(Vector3(710.0, land - 89.0, 820.0), Vector3(872.0, land - 84.0, 902.0), Kit.M.PAINT, steel.merged({"tint": Color(0.105, 0.112, 0.122), "seed": 7, "takes": true}, true))
	k.block(Vector3(709.0, land - 91.0, 901.0), Vector3(873.0, land - 83.4, 904.0), Kit.M.PAINT, steel.merged({"tint": Color(0.150, 0.158, 0.170)}, true))
	k.block(Vector3(750.0, land - 84.0, 845.0), Vector3(838.0, land - 81.0, 859.0), Kit.M.PAINT, steel.merged({"tint": Color(0.30, 0.31, 0.32)}, true))
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.block(Vector3(753.0, land - 81.0, 847.0), Vector3(835.0, land - 80.2, 857.0), Kit.M.LAMP, {"tint": Color(0.88, 0.96, 1.0), "b": Vector4(5.0, 0.0, 0.0, 0.0)})
	k.kind = keep
	# 뒷면의 유리틀. 유리는 story.py 가 옅은 빛으로 얹는다
	for y in [land - 80.0, land - 8.0]:
		k.block(Vector3(722.0, float(y) - 1.0, 829.0), Vector3(860.0, float(y) + 1.0, 831.0), Kit.M.PAINT, steel)
	for x in [768.0, 814.0]:
		k.block(Vector3(float(x) - 1.0, land - 80.0, 829.0), Vector3(float(x) + 1.0, land - 8.0, 831.0), Kit.M.PAINT, steel)
	# 의자
	for i in 3:
		k.block(Vector3(734.0, land - 11.8, 834.0 + 4.6 * float(i)), Vector3(846.0, land - 10.2, 838.0 + 4.6 * float(i)), Kit.M.BOARD, {"tint": Color(0.150, 0.110, 0.074), "b": Vector4(1.0, 0.0, 0.0, 0.3), "wear": 0.5, "r": 0.4, "seed": 50 + i})
	for x in [742.0, 792.0, 838.0]:
		k.block(Vector3(float(x) - 1.0, land - 10.2, 834.0), Vector3(float(x) + 1.0, land - 8.6, 848.0), Kit.M.PAINT, steel)
		for z in [836.0, 846.0]:
			k.block(Vector3(float(x) - 0.9, land - 9.0, float(z) - 0.9), Vector3(float(x) + 0.9, land, float(z) + 0.9), Kit.M.PAINT, steel)
	# 노선 기둥과 쓰레기통. 글은 적혀 있지 않다
	var post_: float = _x(1062.0, 893.0)
	k.bar(Kit.S.CYL, Vector3(post_, land - 92.0, 893.0), Vector3(post_, land, 893.0), 1.2, 1.2, Kit.M.PAINT, steel)
	st.disc(Vector3(post_, land - 86.0, 895.0), 9.0, 0.7, Kit.M.PAINT, {"tint": Color(0.090, 0.120, 0.150), "wear": 0.4, "r": 0.4})
	k.put(Kit.S.TUBE, Vector3(post_, land - 86.0, 895.8), Vector3(9.4, 0.7, 9.4), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.40, 0.42, 0.44), "a": Vector4(1.2, 0.0, 0.0, 0.0), "wear": 0.4})
	k.block(Vector3(post_ - 6.0, land - 60.0, 893.6), Vector3(post_ + 6.0, land - 42.0, 895.2), Kit.M.PAINT, {"tint": Color(0.240, 0.250, 0.260), "wear": 0.6, "r": 0.4})
	var bin := Vector3(_x(556.0, 872.0), land, 872.0)
	k.put(Kit.S.CYL, bin - Vector3(0.0, 11.0, 0.0), Vector3(5.4, 11.0, 5.4), Kit.M.PAINT, steel.merged({"tint": Color(0.070, 0.086, 0.080)}, true))
	k.put(Kit.S.TUBE, bin - Vector3(0.0, 21.6, 0.0), Vector3(6.0, 1.0, 6.0), Kit.M.PAINT, steel.merged({"a": Vector4(1.4, 0.0, 0.0, 0.0)}))

# ── 잔류. 있던 자리 ───────────────────────────────────────
# 받침대에 놓인 드라이브와 바깥으로 난 문. 신뢰가 남았으면 문이 열려 있고 벽의 카메라가 떠나는 요원을 배웅한다. 아니면 문이 닫혀 있다.

const DOOR_Z: float = 840.0

func _way() -> Rect2:
	var a: float = _x(880.0, DOOR_Z)
	var top: float = _y(168.0, DOOR_Z)
	return Rect2(a, top, _x(1056.0, DOOR_Z) - a, land - top)

func _last_hall(open: bool) -> void:
	land = eye.y + 37.0
	var door: Rect2 = _way()
	_as("near", _hall_wall.bind(open))
	_as("near", _hall_things.bind(open))
	var foot: Vector3 = _spot(486.0, 330.0)
	big = 9.6 / 192.0
	turn = Basis(Vector3.UP, deg_to_rad(12.0))
	org = foot + Vector3(0.0, -33.4 - 58.0 * big, 3.5)
	_as("near", _drive.bind(1.0 if open else 0.75, 1.0 if phase == 1 else 0.0))      # phase 가 1이면 상태등이 켜진 순간이다. 깜박이는 몫만 따로 굽는다
	k.ball_light(org + turn * Vector3(0.0, -1.5, 15.0), 2.4, CYAN, 340.0, G.EYE)      # 두 눈의 빛이 받침대와 앞의 바닥에 닿는다
	_as("near", func() -> void: k.block(Vector3(-1000.0, land - 214.0, DOOR_Z - 30.0), Vector3(2400.0, land - 190.0, 3200.0), Kit.M.PLAIN, {"tint": COLD * 0.3, "r": 0.0}))      # 천장. 화면에는 들지 않지만 지붕 위로 넘어오는 빛을 막는다
	_fill(0.24 if open else 0.78, Color(0.62, 0.76, 1.0), Vector3(-0.30, -0.08 if open else -0.22, 1.0))
	if open:
		s.moonlight(Vector3(door.get_center().x, land, DOOR_Z + 60.0), Vector3(0.44, -0.40, -0.82), 11.0, G.LAMP, SUN)
		k.rect_light(Vector3(door.get_center().x, door.get_center().y, DOOR_Z + 1.0), Vector3(door.size.x * 0.5, 0.0, 0.0), Vector3(0.0, door.size.y * 0.5, 0.0), Vector3(0.0, 0.05, 1.0), Color(1.0, 0.86, 0.70), 1.7, 80.0, 89.0, G.LAMP)
		_pose(_spot(972.0, 446.0), TALL_M, -3.0, WALK)
	else:
		k.rect_light(Vector3(door.get_center().x, land - 0.8, DOOR_Z + 1.0), Vector3(door.size.x * 0.46, 0.0, 0.0), Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.16, 1.0), Color(0.80, 0.89, 1.0), 26.0, 78.0, 89.0, G.LAMP)

func _hall_wall(open: bool) -> void:
	var door: Rect2 = _way()
	var steel: Dictionary = {"tint": COLD * 0.9, "wear": 0.34, "r": 0.8, "b": Vector4(0.55, 0.0, 0.0, 0.0), "takes": true}
	st.wall_with(-900.0, 2300.0, land - 190.0, land + 4.0, DOOR_Z, Kit.M.PLAIN, {"tint": COLD * 0.2, "r": 0.0}, [door], 22.0)
	var d: RandomNumberGenerator = st.dice(Vector3(6.0, 5.0, 2.0))
	for row in [[-190.0, -116.0], [-115.0, -52.0], [-51.0, -5.0]]:
		var x: float = -880.0 + d.randf_range(0.0, 60.0)
		while x < 2280.0:
			var w: float = d.randf_range(62.0, 118.0)
			var over: bool = land + float(row[1]) < door.position.y - 5.0      # 문보다 위에 있는 줄은 문을 비켜 가지 않는다
			for part in ([[x, x + w]] if over else [[x, minf(x + w, door.position.x - 5.0)], [maxf(x, door.end.x + 5.0), x + w]]):
				var a: float = float(part[0])
				var b: float = float(part[1]) - 1.8
				if b - a > 6.0 and (over or b < door.position.x or a > door.end.x):
					k.block(Vector3(a, land + float(row[0]), DOOR_Z), Vector3(b, land + float(row[1]), DOOR_Z + 2.2), Kit.M.PAINT, steel.merged({"tint": COLD * d.randf_range(0.76, 1.02), "seed": d.randi() % 90}, true))
			x += w
	k.block(Vector3(-900.0, land - 5.0, DOOR_Z), Vector3(door.position.x - 5.0, land, DOOR_Z + 3.4), Kit.M.PAINT, steel.merged({"tint": COLD * 0.5}, true))
	k.block(Vector3(door.end.x + 5.0, land - 5.0, DOOR_Z), Vector3(2300.0, land, DOOR_Z + 3.4), Kit.M.PAINT, steel.merged({"tint": COLD * 0.5}, true))
	for x in [door.position.x - 5.0, door.end.x]:
		k.block(Vector3(float(x), door.position.y - 6.0, DOOR_Z - 10.0), Vector3(float(x) + 5.0, land, DOOR_Z + 6.0), Kit.M.PAINT, steel.merged({"tint": COLD * 1.25}, true))
	k.block(Vector3(door.position.x - 5.0, door.position.y - 6.0, DOOR_Z - 10.0), Vector3(door.end.x + 5.0, door.position.y, DOOR_Z + 6.0), Kit.M.PAINT, steel.merged({"tint": COLD * 1.25}, true))
	k.block(Vector3(-900.0, land, DOOR_Z - 24.0), Vector3(2300.0, land + 20.0, 1298.0), Kit.M.TILE, {"tint": Color(0.130, 0.136, 0.156), "b": Vector4(40.0, 40.0, 0.0, -1.0), "r": 0.0, "takes": true, "seed": 17})      # 낮은 데서 보는 바닥이라 결이 조금만 있어도 문의 빛이 모래처럼 부서진다
	if not open:
		for i in 2:
			var a: float = door.position.x + door.size.x * 0.5 * float(i)
			k.block(Vector3(a + 0.35, door.position.y, DOOR_Z - 7.0), Vector3(a + door.size.x * 0.5 - 0.35, land - 1.1, DOOR_Z - 3.0), Kit.M.PAINT, steel.merged({"tint": COLD * 0.72, "seed": 60 + i}, true))
			for y in [18.0, 58.0]:
				k.block(Vector3(a + 4.0, land - float(y) - 24.0, DOOR_Z - 3.0), Vector3(a + door.size.x * 0.5 - 4.0, land - float(y), DOOR_Z - 2.2), Kit.M.PAINT, steel.merged({"tint": COLD * 0.60, "seed": 64 + i}, true))
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.block(Vector3(door.position.x + 0.5, land - 1.1, DOOR_Z - 6.0), Vector3(door.end.x - 0.5, land, DOOR_Z - 5.0), Kit.M.LAMP, {"tint": Color(0.84, 0.92, 1.0), "b": Vector4(1.8, 0.0, 0.0, 0.0)})
		k.kind = keep

func _hall_things(open: bool) -> void:
	var steel: Dictionary = {"tint": COLD * 0.8, "wear": 0.4, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0)}
	# 벽 위를 지나는 덕트. 이음 고리마다 벽에 건 받침이 있다
	k.block(Vector3(-900.0, land - 122.0, DOOR_Z + 6.0), Vector3(2300.0, land - 107.0, DOOR_Z + 26.0), Kit.M.PAINT, steel.merged({"tint": COLD * 0.95, "seed": 23, "takes": true}, true))
	for x in [402.0, 505.0, 636.0, 733.0, 846.0, 968.0]:
		k.block(Vector3(float(x) - 1.4, land - 123.2, DOOR_Z + 5.0), Vector3(float(x) + 1.4, land - 105.8, DOOR_Z + 27.2), Kit.M.PAINT, steel.merged({"tint": COLD * 0.7}, true))
		k.block(Vector3(float(x) - 1.0, land - 105.8, DOOR_Z), Vector3(float(x) + 1.0, land - 104.4, DOOR_Z + 24.0), Kit.M.PAINT, steel.merged({"tint": COLD * 0.6}, true))
	# 왼쪽 벽 밑을 달리다 벽으로 들어가는 관 셋
	for e in [[4.0, 3.0, 628.0, 0.030], [10.8, 2.6, 611.0, 0.036], [17.0, 2.2, 596.0, 0.026]]:
		var y: float = land - float(e[0]) - 1.0
		var c: float = DOOR_Z + 7.0
		st.run([Vector3(-900.0, y, c), Vector3(float(e[2]), y, c), Vector3(float(e[2]), y, DOOR_Z - 4.0)], float(e[1]), {"bend": 7.0, "tint": Color(float(e[3]), float(e[3]) * 1.05, float(e[3]) * 1.2) * 2.4, "wear": 0.4})
		for x in [430.0, 560.0]:
			k.block(Vector3(float(x) - 1.0, y - float(e[1]) - 0.8, DOOR_Z), Vector3(float(x) + 1.0, y + float(e[1]) + 0.8, c + float(e[1]) + 0.8), Kit.M.PAINT, steel.merged({"tint": COLD * 0.55}, true))
	# 받침대
	var foot: Vector3 = _spot(486.0, 330.0)
	k.put(Kit.S.TAPER, foot - Vector3(0.0, 15.4, 0.0), Vector3(8.6, 15.4, 7.4), Kit.M.PAINT, steel.merged({"a": Vector4(0.74, 1.0, 0.0, 0.0), "tint": Color(0.150, 0.160, 0.186), "seed": 6}, true))
	k.block(foot + Vector3(-9.6, -33.4, -7.0), foot + Vector3(9.6, -30.8, 7.4), Kit.M.PAINT, steel.merged({"tint": Color(0.205, 0.216, 0.246), "r": 0.4, "takes": true}, true))
	k.block(foot + Vector3(-10.0, -1.4, -8.6), foot + Vector3(10.0, 0.0, 8.8), Kit.M.PAINT, steel.merged({"tint": Color(0.110, 0.118, 0.136)}, true))
	_curve([foot + Vector3(-5.2, -37.0, -2.0), foot + Vector3(-13.0, -40.0, -3.0), foot + Vector3(-15.0, -22.0, -2.0), foot + Vector3(-7.4, -14.0, -1.0)], 0.55, Color(0.024, 0.026, 0.031))
	# 벽의 감시 카메라. 열려 있으면 문을, 닫혀 있으면 받침대를 본다
	var at_ := Vector3(_x(704.0, DOOR_Z + 12.0), _y(180.0, DOOR_Z + 12.0), DOOR_Z + 12.0)
	var aim: Vector3 = (Vector3(_way().get_center().x, land - 40.0, DOOR_Z + 40.0) if open else foot + Vector3(0.0, -30.0, 0.0)) - at_
	var f: Vector3 = aim.normalized()
	var q := Basis(Vector3.UP.cross(f).normalized(), f.cross(Vector3.UP.cross(f).normalized()), f)
	k.bar(Kit.S.CYL, Vector3(at_.x - 1.0, at_.y - 3.0, DOOR_Z), Vector3(at_.x - 1.0, at_.y - 3.0, at_.z), 0.9, 0.9, Kit.M.PAINT, steel)
	k.put(Kit.S.CYL, Vector3(at_.x - 1.0, at_.y - 3.0, DOOR_Z + 2.6), Vector3(3.0, 0.8, 3.0), Kit.M.PAINT, steel.merged({"rot": Vector3(90.0, 0.0, 0.0)}))
	k.put(Kit.S.BALL, Vector3(at_.x - 1.0, at_.y - 2.6, at_.z), Vector3(1.6, 1.6, 1.6), Kit.M.PAINT, steel)
	k.put(Kit.S.BOX, at_, Vector3(2.3, 2.1, 5.2), Kit.M.PAINT, {"quat": q.get_rotation_quaternion(), "tint": Color(0.30, 0.315, 0.34), "wear": 0.3, "r": 0.5})
	k.put(Kit.S.BOX, at_ + q * Vector3(0.0, -2.4, 0.9), Vector3(2.7, 0.35, 5.6), Kit.M.PAINT, {"quat": q.get_rotation_quaternion(), "tint": Color(0.22, 0.235, 0.255), "wear": 0.3, "r": 0.2})
	k.put(Kit.S.CYL, at_ + q * Vector3(0.0, 0.0, 5.4), Vector3(1.6, 0.4, 1.6), Kit.M.PANE, {"quat": (q * Basis(Vector3.RIGHT, PI * 0.5)).get_rotation_quaternion(), "tint": Color(0.02, 0.02, 0.02), "b": Vector4(0.0, 0.0, 0.1, 1.0), "r": 0.1})
	if open:
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.put(Kit.S.BALL, at_ + q * Vector3(1.7, 1.2, 5.3), Vector3(0.62, 0.62, 0.5), Kit.M.LAMP, {"tint": CYAN, "b": Vector4(7.0, 0.0, 0.0, 0.0)})
		k.kind = keep
		k.ball_light(at_ + q * Vector3(1.7, 1.2, 7.2), 0.6, CYAN, 30.0, G.EYE2)

# ── 진실. 장막 ────────────────────────────────────────────
# 천장에서 내려온 수백 가닥의 광섬유가 가운데로 모여 두건의 꼴이 되고, 그 속의 어둠에서 세로로 긴 두 눈이 내려다본다.
# 가닥의 끝에서 빛이 새고, 바깥의 가닥은 끊어져 늘어져 있다. 요원은 그 앞에 작게 서서 올려다본다.

const AXIS: float = 720.0
const FACE_Y: float = 288.0      # 얼굴이 열린 자리의 가운데
const FACE := Vector2(104.0, 124.0)

# 두건의 굵기. [높이, 반지름]
const HOOD: Array[Vector2] = [Vector2(40.0, 66.0), Vector2(66.0, 92.0), Vector2(100.0, 128.0), Vector2(146.0, 160.0), Vector2(204.0, 180.0), Vector2(270.0, 186.0), Vector2(334.0, 178.0), Vector2(386.0, 164.0),
	Vector2(420.0, 170.0), Vector2(446.0, 194.0), Vector2(464.0, 226.0)]
const CROWN: float = 48.0      # 천장에서 온 가닥이 두건에 닿는 높이

func _hood_r(y: float) -> float:
	for i in HOOD.size() - 1:
		if y <= HOOD[i + 1].x:
			var u: float = clampf(inverse_lerp(HOOD[i].x, HOOD[i + 1].x, y), 0.0, 1.0)
			var a: float = HOOD[maxi(i - 1, 0)].y
			var d: float = HOOD[mini(i + 2, HOOD.size() - 1)].y
			return cubic_interpolate(HOOD[i].y, HOOD[i + 1].y, a, d, u)
	return HOOD[-1].y

# 가닥이 얼굴이 열린 자리를 비켜 흐른다. 물이 둥근 돌을 돌아 흐르는 길과 같은 식이라 어디에서도 꺾이지 않는다.
# u 는 두건의 한가운데(0)에서 옆끝(1)까지의 몫, r 은 그 높이의 굵기, h 는 얼굴의 가운데에서 잰 높이(열린 자리의 반높이가 1)다. 얼굴의 반너비가 1 인 자리를 돌려준다
func _veer(u: float, r: float, h: float) -> float:
	var side: float = r / FACE.x
	var goal: float = u * side * (1.0 - 1.0 / (side * side + h * h))
	var a: float = sqrt(maxf(1.0 - h * h, 0.0))
	var b: float = side
	for i in 22:
		var m: float = (a + b) * 0.5
		if m * (1.0 - 1.0 / maxf(m * m + h * h, 0.0001)) < goal:
			a = m
		else:
			b = m
	return (a + b) * 0.5

# 두건의 겉면. a 는 앞에서 잰 각도이고 way 는 그 가닥이 흐르는 쪽(-1 이나 1)이다. 열린 자리의 테두리는 조금 도톰하다
func _hood(a: float, y: float, off: float, way: float) -> Vector3:
	var r: float = _hood_r(y) + off
	var x: float = r * absf(sin(a))
	var front: bool = cos(a) > 0.0
	var h: float = (y - FACE_Y) / FACE.y
	var rim: float = 0.0
	if front:
		x = _veer(absf(sin(a)), r, h) * FACE.x
		var w: float = FACE.x * sqrt(maxf(1.0 - h * h, 0.0))
		rim = 15.0 * exp(-pow((x - w) / 17.0, 2.0)) * smoothstep(1.30, 0.92, absf(h))
	return Vector3(AXIS + x * way, y, 0.80 * sqrt(maxf(r * r - x * x, 0.0)) * (1.0 if front else -1.0) + rim)

func _the_veil() -> void:
	land = eye.y + 36.0
	_as("near", _dark_hall)
	_as("near", _strands)
	_as("near", _torn)
	_as("eyes", _two_eyes)
	# 두 옆 뒤의 높은 데서 오는 좁은 빛과 앞 위의 옅은 빛이 올의 결을 드러낸다. 넓게 비추면 벽과 바닥까지 파랗게 떠서 장막이 묻힌다
	_spotlight(Vector3(1600.0, -1300.0, -700.0), Vector3(AXIS + 120.0, 230.0, 0.0), 170.0, 5.0, Color(0.26, 0.72, 1.0), Vector2(8.0, 15.0))
	_spotlight(Vector3(-160.0, -1300.0, -700.0), Vector3(AXIS - 120.0, 230.0, 0.0), 170.0, 3.6, Color(0.26, 0.72, 1.0), Vector2(8.0, 15.0))
	_spotlight(Vector3(400.0, -900.0, 1100.0), Vector3(AXIS, 210.0, 90.0), 150.0, 1.1, Color(0.42, 0.80, 0.96), Vector2(7.0, 16.0))
	_soft(Vector3(330.0, -1100.0, 900.0), Vector3(AXIS, 230.0, -600.0), 170.0, 0.30, Color(0.42, 0.72, 0.96), G.LAMP)
	_fill(0.13, Color(0.50, 0.76, 1.0))
	for sx in [-1.0, 1.0]:
		k.ball_light(Vector3(AXIS + EYES_X * float(sx), EYES_Y, 76.0), 13.0, CYAN.lerp(Color(0.7, 0.95, 1.0), 0.2), 34.0, G.EYE)
	_pose(_spot(AXIS + 1.0, 706.0), TALL_M, 0.0, STAND.merged({"nod": -15.0}, true))

# 한 곳만 비추는 등. cone 은 고르게 밝은 안쪽 각과 빛이 끝나는 바깥 각이다
func _spotlight(from: Vector3, to: Vector3, wide: float, e: float, col: Color, cone: Vector2) -> void:
	var d: Vector3 = (to - from).normalized()
	var u: Vector3 = Vector3.UP.cross(d).normalized()
	k.rect_light(from, u * wide, d.cross(u).normalized() * wide, d, col, e * from.distance_squared_to(to) / (4.0 * wide * wide), cone.x, cone.y, G.LAMP)

const EYES_X: float = 43.0
const EYES_Y: float = 294.0

func _dark_hall() -> void:
	k.block(Vector3(-5000.0, land, -2600.0), Vector3(6500.0, land + 20.0, 1298.0), Kit.M.TILE, {"tint": Color(0.034, 0.039, 0.048), "b": Vector4(72.0, 72.0, 0.0, -0.62), "r": 0.0, "takes": true, "seed": 17})
	k.block(Vector3(-5000.0, -1600.0, -1300.0), Vector3(6500.0, land + 2.0, -1280.0), Kit.M.PLAIN, {"tint": COLD * 0.20, "r": 0.0})
	var d: RandomNumberGenerator = st.dice(Vector3(7.0, 5.0, 2.0))
	for row in [[-900.0, -300.0], [-294.0, 170.0], [176.0, land]]:
		var x: float = -4200.0 + d.randf_range(0.0, 200.0)
		while x < 5600.0:
			var w: float = d.randf_range(260.0, 480.0)
			k.block(Vector3(x, float(row[0]), -1280.0), Vector3(x + w - 7.0, float(row[1]) - 6.0, -1270.0), Kit.M.PAINT, {"tint": COLD * d.randf_range(0.26, 0.38), "wear": 0.3, "r": 1.6, "seed": d.randi() % 90, "takes": true})
			x += w

# 한 가닥. 점들을 잇는다
func _strand(pts: PackedVector3Array, r: float, tint: Color, lit: float) -> void:
	var mat: int = Kit.M.LAMP if lit > 0.0 else Kit.M.PLAIN
	var o: Dictionary = {"tint": tint, "b": Vector4(lit, 0.0, 0.0, 0.0) if lit > 0.0 else Vector4(0.0, 0.8, 0.0, 0.0)}
	for i in pts.size() - 1:
		k.bar(Kit.S.CYL, pts[i], pts[i + 1], r, r, mat, o)

func _strands() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(9.0, 2.0, 6.0))
	var n: int = 380
	var keep: int = k.kind
	for i in n:
		var a: float = lerpf(-1.86, 1.86, (float(i) + d.randf_range(0.0, 1.0)) / float(n))
		var way: float = -1.0 if a < 0.0 else 1.0
		var off: float = d.randf_range(-5.0, 3.5)
		var pts := PackedVector3Array()
		# 천장에서 정수리로. 멀리서 온 가닥일수록 완만하게 휘어 들고, 두건에 닿을 때는 겉면의 기울기를 따른다
		var far_: float = 190.0 + 980.0 * pow(d.randf(), 1.4)
		var from := Vector3(AXIS + sin(a) * far_ * d.randf_range(0.8, 1.2), -210.0, cos(a) * far_ * 0.55 - 120.0)
		var crown: Vector3 = _hood(a, CROWN, off, way)
		var lead: Vector3 = crown - (_hood(a, CROWN + 9.0, off, way) - crown).normalized() * lerpf(70.0, 210.0, clampf((far_ - 190.0) / 700.0, 0.0, 1.0))
		var high: Vector3 = from.lerp(Vector3(from.x, crown.y, from.z), 0.42)
		for j in 11:
			var u: float = float(j) / 11.0
			pts.append(from.bezier_interpolate(high, lead, crown, u))
		var y: float = CROWN
		while y < 464.0:
			pts.append(_hood(a + 0.010 * sin(y * 0.021 + float(i)) * minf(absf(a) * 6.0, 1.0), y, off, way))
			y += 13.0 if y > 130.0 and y < 400.0 else 8.0
		# 바닥에 끌린 끝. 저마다 다른 데까지 흘러간다
		var foot: Vector3 = _hood(a, 464.0, off, way)
		var out := Vector3(foot.x - AXIS, 0.0, foot.z * 1.25).normalized()
		var long_: float = d.randf_range(18.0, 190.0)
		pts.append(foot + out * 7.0 + Vector3(0.0, land - 464.0 - 2.4, 0.0))
		pts.append(foot + out * (7.0 + long_ * 0.5) + Vector3(d.randf_range(-9.0, 9.0), land - 464.0 - 1.6, 0.0))
		pts.append(foot + out * (7.0 + long_) + Vector3(d.randf_range(-24.0, 24.0), land - 464.0 - 1.6, 0.0))
		var bright: bool = i % 9 == 4
		if bright:
			k.kind = Kit.LENS
		_strand(pts, d.randf_range(1.15, 1.95) if not bright else 0.9, Color(0.030, 0.100, 0.120) * d.randf_range(0.7, 1.35) if not bright else CYAN, 0.30 if bright else 0.0)
		k.kind = Kit.LENS
		k.put(Kit.S.BALL, pts[pts.size() - 1], Vector3(2.1, 2.1, 2.1), Kit.M.LAMP, {"tint": Color(0.22, 0.82, 1.0), "b": Vector4(d.randf_range(0.45, 1.5), 0.0, 0.0, 0.0)})
		k.kind = keep
		if i % 11 == 5:
			k.ball_light(pts[pts.size() - 1] - Vector3(0.0, 3.0, 0.0), 3.0, CYAN, 34.0, G.LAMP)
	# 두건 속의 어둠
	k.put(Kit.S.BALL, Vector3(AXIS, 282.0, -14.0), Vector3(158.0, 190.0, 92.0), Kit.M.PLAIN, {"tint": Color(0.006, 0.009, 0.012), "b": Vector4(0.0, 1.0, 0.0, 0.6)})

# 끊어진 가닥. 바깥으로 갈수록 짧고 성기다. 끝에서 빛이 샌다
func _torn() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(1.0, 8.0, 3.0))
	var keep: int = k.kind
	for i in 190:
		var side: float = -1.0 if d.randf() < 0.5 else 1.0
		var away: float = 220.0 + 900.0 * pow(d.randf(), 0.8)
		var top := Vector3(AXIS + side * away, -200.0, d.randf_range(-620.0, 260.0))
		var end_: float = lerpf(330.0, 20.0, clampf((away - 220.0) / 760.0, 0.0, 1.0)) * d.randf_range(0.45, 1.12)
		var lean: float = -side * d.randf_range(0.0, 46.0)
		var pts := PackedVector3Array()
		for j in 9:
			var u: float = float(j) / 8.0
			pts.append(top + Vector3(lean * u * u + 5.0 * sin(u * 5.0 + float(i)), (end_ + 200.0) * u, 0.0))
		var bright: bool = i % 8 == 3
		if bright:
			k.kind = Kit.LENS
		_strand(pts, d.randf_range(0.9, 1.7) if not bright else 0.8, Color(0.026, 0.086, 0.104) * d.randf_range(0.6, 1.2) if not bright else CYAN, 0.16 if bright else 0.0)
		k.kind = Kit.LENS
		if d.randf() < 0.7:
			k.put(Kit.S.BALL, pts[8], Vector3(1.9, 1.9, 1.9), Kit.M.LAMP, {"tint": Color(0.22, 0.82, 1.0), "b": Vector4(d.randf_range(0.35, 1.3), 0.0, 0.0, 0.0)})
		k.kind = keep

func _two_eyes() -> void:
	var keep: int = k.kind
	k.kind = Kit.LENS
	for sx in [-1.0, 1.0]:      # 세로로 길고 모서리가 둥글다. 가운데로 갈수록 밝다
		var at_ := Vector3(AXIS + EYES_X * float(sx), EYES_Y, 78.0)
		for e in [[1.0, 0.0, 0.95, 0.0], [0.80, 1.6, 0.85, 0.30], [0.56, 3.0, 1.0, 0.62]]:
			k.put(Kit.S.BALL, at_ + Vector3(0.0, 0.0, float(e[1])), Vector3(15.6, 28.0, 4.0) * float(e[0]), Kit.M.LAMP, {"tint": Color(0.20, 0.76, 1.0).lerp(Color(0.86, 0.98, 1.0), float(e[3])), "b": Vector4(float(e[2]), 0.0, 0.0, 0.0)})
	k.kind = keep

# ── 옛 VEIL. 최종 보스 ────────────────────────────────────
# 결말의 장막과 같은 식으로 지었지만 버려진 지 오래다. 올은 바래고 성기며, 머리가 커서 정수리가 화면 위로 나간다.
# 고개를 기울여 요원을 내려다보고, 한쪽 눈은 꺼져 가고 다른 눈만 보라로 탄다. 빛깔은 눈과 몇 가닥의 끝에만 있다.

const OLD_BIG: float = 1.34
const OLD_ROLL: float = 0.13
const PURPLE := Color(0.55, 0.20, 1.0)
const BONE := Color(0.40, 0.365, 0.33)

func _old_to(v: Vector3) -> Vector3:
	var big_ := Vector3(AXIS + (v.x - AXIS) * OLD_BIG, 464.0 + (v.y - 464.0) * OLD_BIG, v.z * OLD_BIG)
	var hinge := Vector3(AXIS, -92.0, 0.0)
	return hinge + Basis(Vector3(0.0, 0.0, 1.0), OLD_ROLL) * (big_ - hinge)

func _the_old() -> void:
	land = eye.y + 36.0
	_as("near", _dark_hall)
	_as("near", _old_strands)
	_as("near", _old_rags)
	_as("eyes", _old_eyes)
	# 뒤 위에서 오는 흰 빛이 바랜 올의 결을 세우고, 보라는 눈에서만 나온다
	_spotlight(Vector3(1700.0, -1300.0, -800.0), Vector3(AXIS + 140.0, 150.0, 0.0), 170.0, 7.0, Color(0.86, 0.90, 1.0), Vector2(9.0, 18.0))
	_spotlight(Vector3(-260.0, -1300.0, -800.0), Vector3(AXIS - 160.0, 150.0, 0.0), 170.0, 4.6, Color(0.80, 0.84, 1.0), Vector2(9.0, 18.0))
	_spotlight(Vector3(300.0, -900.0, 1200.0), Vector3(AXIS, 160.0, 90.0), 150.0, 1.5, Color(0.90, 0.90, 0.96), Vector2(8.0, 18.0))
	_fill(0.10, Color(0.66, 0.66, 0.86))
	for sx in [-1.0, 1.0]:
		k.ball_light(_old_to(Vector3(AXIS + EYES_X * float(sx), EYES_Y, 92.0)), 15.0, PURPLE, 44.0 if sx < 0.0 else 3.0, G.EYE)
	_pose(_spot(AXIS - 150.0, 706.0), TALL_M, 0.25, STAND.merged({"nod": -20.0}, true))

func _old_strands() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(4.0, 7.0, 1.0))
	var n: int = 1150
	var keep: int = k.kind
	for i in n:
		var a: float = lerpf(-1.9, 1.9, (float(i) + d.randf_range(0.0, 1.0)) / float(n))
		# 올이 뭉텅이로 빠진 자리. 그 틈으로 속의 어둠이 보인다
		if sin(a * 13.0 + 1.3) * sin(a * 5.3 + 0.4) > 0.62:
			continue
		var way: float = -1.0 if a < 0.0 else 1.0
		var off: float = d.randf_range(-9.0, 6.0)
		var pts := PackedVector3Array()
		var top: Vector3 = _old_to(_hood(a, CROWN, off, way))
		var from := Vector3(AXIS + sin(a) * d.randf_range(60.0, 420.0), -620.0, cos(a) * 120.0 - 100.0)
		for j in 5:
			pts.append(from.lerp(top, float(j) / 5.0))
		var y: float = CROWN
		# 가닥마다 다른 데서 끊긴다. 절반은 두건의 끝단까지도 못 간다
		var stop: float = 470.0 if d.randf() < 0.52 else d.randf_range(300.0, 460.0)
		while y < minf(stop, 464.0):
			pts.append(_old_to(_hood(a + 0.022 * sin(y * 0.024 + float(i) * 1.7) * minf(absf(a) * 6.0, 1.0), y, off + 3.0 * sin(y * 0.05 + float(i)), way)))
			y += 13.0 if y > 130.0 and y < 400.0 else 8.0
		var tail: Vector3 = pts[pts.size() - 1]
		if stop >= 470.0:
			var out := Vector3(tail.x - AXIS, 0.0, tail.z * 1.3).normalized()
			var far_: float = 24.0 + 430.0 * pow(d.randf(), 2.6)
			var low: float = land - 1.2
			var way_: float = atan2(out.z, out.x)
			var at_ := Vector3(tail.x, minf(tail.y + 8.0, low), tail.z) + out * 5.0
			var bend: float = d.randf_range(-0.16, 0.16)
			for j in 9:
				pts.append(at_)
				way_ += bend + d.randf_range(-0.16, 0.16)
				at_ = Vector3(at_.x, lerpf(at_.y, low, 0.7), at_.z) + Vector3(cos(way_), 0.0, sin(way_)) * far_ / 9.0
		else:
			var sway: float = d.randf_range(-9.0, 9.0)
			var more: float = d.randf_range(14.0, 80.0)
			for j in range(1, 5):
				var u: float = float(j) / 4.0
				pts.append(tail + Vector3(sway * u * u, more * u, 6.0 * u))
		_strand(pts, d.randf_range(0.65, 1.45), BONE * d.randf_range(0.22, 1.05), 0.0)
		if i % 29 == 6:
			k.kind = Kit.LENS
			k.put(Kit.S.BALL, pts[pts.size() - 1], Vector3(2.4, 2.4, 2.4), Kit.M.LAMP, {"tint": PURPLE, "b": Vector4(d.randf_range(0.5, 1.6), 0.0, 0.0, 0.0)})
			k.kind = keep
	k.put(Kit.S.BALL, _old_to(Vector3(AXIS, 282.0, -20.0)), Vector3(158.0, 190.0, 92.0) * OLD_BIG, Kit.M.PLAIN, {"tint": Color(0.005, 0.004, 0.007), "b": Vector4(0.0, 1.0, 0.0, 0.6)})
	# 얼굴 앞으로 흘러내린 몇 가닥
	for i in 46:
		var u: float = d.randf_range(-0.96, 0.96)
		if absf(u + 0.40) < 0.20 and d.randf() < 0.8:      # 타고 있는 눈은 가리지 않는다
			continue
		var hang := PackedVector3Array()
		var y0: float = FACE_Y - FACE.y * sqrt(1.0 - u * u) - 4.0
		var y1: float = y0 + 34.0 + 190.0 * pow(d.randf(), 1.8)
		for j in 7:
			var t: float = float(j) / 6.0
			hang.append(_old_to(Vector3(AXIS + (u * FACE.x) + 6.0 * sin(t * 4.0 + float(i)), lerpf(y0, y1, t), 116.0 + 16.0 * sin(t * PI))))
		_strand(hang, d.randf_range(0.6, 1.2), BONE * d.randf_range(0.3, 0.9), 0.0)

# 천장에 늘어진 해진 다발. 가운데로 갈수록 길어서 온 방이 이 몸의 일부로 보인다
func _old_rags() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(6.0, 1.0, 8.0))
	var keep: int = k.kind
	for i in 620:
		var side: float = -1.0 if d.randf() < 0.5 else 1.0
		var away: float = 300.0 + 900.0 * pow(d.randf(), 0.8)
		var knot: float = floorf(away / 74.0) * 74.0 + 30.0
		away = lerpf(away, knot, 0.62)
		var top := Vector3(AXIS + side * away, -240.0, d.randf_range(-560.0, 180.0))
		var end_: float = lerpf(360.0, 40.0, clampf((away - 300.0) / 800.0, 0.0, 1.0)) * d.randf_range(0.35, 1.1)
		var pts := PackedVector3Array()
		for j in 9:
			var u: float = float(j) / 8.0
			pts.append(top + Vector3(-side * 40.0 * u * u + 7.0 * sin(u * 5.0 + float(i)), (end_ + 240.0) * u, 0.0))
		_strand(pts, d.randf_range(0.6, 1.4), BONE * d.randf_range(0.18, 0.70), 0.0)
		if i % 41 == 3:
			k.kind = Kit.LENS
			k.put(Kit.S.BALL, pts[8], Vector3(2.0, 2.0, 2.0), Kit.M.LAMP, {"tint": PURPLE, "b": Vector4(d.randf_range(0.4, 1.2), 0.0, 0.0, 0.0)})
			k.kind = keep

func _old_eyes() -> void:
	var keep: int = k.kind
	for sx in [-1.0, 1.0]:
		var live: float = 1.0 if sx < 0.0 else 0.20
		k.kind = Kit.LENS
		var at_ := Vector3(AXIS + EYES_X * float(sx), EYES_Y, 84.0)
		# 꺼져 가는 눈은 아래쪽만 가늘게 남는다
		var tall: float = 27.0 if sx < 0.0 else 11.0
		at_.y += 27.0 - tall
		for e in [[1.0, 0.0, 0.70, 0.0], [0.90, 0.7, 0.75, 0.10], [0.79, 1.3, 0.80, 0.22], [0.67, 1.9, 0.86, 0.36], [0.54, 2.5, 0.92, 0.50], [0.40, 3.0, 1.0, 0.62]]:
			k.put(Kit.S.BALL, _old_to(at_ + Vector3(0.0, 0.0, float(e[1]))), Vector3(13.6, tall, 4.0) * float(e[0]) * OLD_BIG, Kit.M.LAMP,
				{"tint": PURPLE.lerp(Color(0.94, 0.84, 1.0), float(e[3])), "b": Vector4(float(e[2]) * live, 0.0, 0.0, 0.0), "quat": Quaternion(Vector3(0.0, 0.0, 1.0), OLD_ROLL)})
		k.kind = keep
	k.kind = keep

# ── SENTINEL. 막 3의 보스 ─────────────────────────────────
# 몸은 Hulk.gd 가 짓는다. 게임에서 움직이는 조각(Devices.gd)과 같은 몸이다.

const Hulk: GDScript = preload("res://tools/bake/Hulk.gd")

func _hulk_page() -> void:
	land = eye.y + 60.0
	_as("near", _dark_hall)
	var h: RefCounted = Hulk.new(k)
	h.org = Vector3(760.0, land, 0.0)
	h.turn = Basis(Vector3.UP, deg_to_rad(17.0))
	h.big = 1.60
	_as("near", func() -> void:
		h.body()
		h.skirt()
		h.head()
		h.shoulder(1.0)
		h.shoulder(-1.0)
		h.arm(Vector3(-8.0, -160.0, 70.0), Vector3(-56.0, -112.0, 90.0), Vector3(-98.0, -32.0, 88.0))
		h.arm(Vector3(-8.0, -168.0, -70.0), Vector3(-52.0, -222.0, -90.0), Vector3(-136.0, -248.0, -86.0)))
	# 뒤 위에서 오는 두 빛이 어깨와 망치의 가장자리를 세운다. 앞은 일부러 어둡게 두어 덩어리로 보이게 한다
	_spotlight(Vector3(1900.0, -1200.0, -900.0), Vector3(800.0, 200.0, 0.0), 200.0, 15.0, Color(0.66, 0.80, 1.0), Vector2(10.0, 20.0))
	_spotlight(Vector3(-500.0, -1200.0, -800.0), Vector3(680.0, 200.0, 0.0), 200.0, 11.0, Color(0.62, 0.78, 1.0), Vector2(10.0, 20.0))
	_spotlight(Vector3(260.0, -1000.0, 1200.0), Vector3(720.0, 180.0, 60.0), 200.0, 2.6, Color(0.90, 0.94, 1.0), Vector2(9.0, 20.0))
	_fill(0.13, Color(0.62, 0.72, 0.95))
	k.ball_light(h._to(Vector3(8.0, -30.0, 0.0)), 14.0, Hulk.HOT, 70.0, G.EYE)
	k.ball_light(h._to(Vector3(8.0, -100.0, 48.0)), 6.0, Hulk.HOT, 14.0, G.EYE)
	k.ball_light(h._to(Vector3(-98.0, -126.0, 14.0)), 4.0, Hulk.RED, 26.0, G.EYE)
	_pose(_spot(292.0, 706.0), TALL_M, 1.15, STAND.merged({"nod": -14.0}, true))
