extends "res://tools/bake/TitleScene.gd"

# 막의 첫 그림 다섯 장의 3D 장면. tools/bake/acts.py 가 TitleBake.gd 로 굽고, 게임에서는 scripts/ui/BakedSheet.gd 가 그린다.
# 무엇이 어디에 있는지는 예전 그림(scripts/ui/ActScene.gd)을 따른다. 요원과 저장고는 타이틀의 것을 그대로 가져다 쓴다.
#
# z 가 0 인 면의 좌표가 곧 화면(1280x720)의 자리다. 요원이 그 면에 서고, 눈은 거기서 1300 떨어져 있다. 그 면에서 1m 는 117 이다.
# 눈의 자리(VIEW)는 막마다 다르다. 지평선과 소실점이 거기에 온다.

const VIEW: Array[Vector2] = [Vector2(640.0, 500.0), Vector2(720.0, 430.0), Vector2(760.0, 400.0), Vector2(956.0, 430.0), Vector2(900.0, 452.0)]

const MACHINE := Color(0.062, 0.068, 0.066)

var act: int = 0
var phase: int = -1              # 환풍기 날개가 선 각도. 음수면 날개가 없다
var who: int = 1                 # 0 아무도 없음, 1 요원, 2 라이벌. 1 과 0 을 따로 구워 그림자의 몫을 뽑는다

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	eye = VIEW[act]
	s = Night.new(kit, 600.0 + eye.y - Kit.REST.y)
	match act:
		0: _alley()
		1: _fan_room()
		2: _light_well()
		3: _tunnel()
		_: _face_off()

# 사람을 세운다. at_ 은 두 발 사이의 땅, tall 은 키(px), turn 은 몸이 왼쪽으로 돌아선 각도, head 는 고개가 거기서 더 돌아간 각도다.
func _person(at_: Vector3, tall: float, turn: float, head: float, glow: float = 3.4) -> void:
	var q: float = tall / TALL
	feet = at_
	size_ = 3.62 * q
	grip = Vector2(-10.0, 40.0)      # 총구를 앞쪽 바닥으로 내린 채 선다
	look = turn
	head_turn = head
	body_mid = at_ + Vector3(0.0, -100.0, -10.0) * q
	body_half = Vector3(58.0, 108.0, 56.0) * q
	_as("who", _agent)

const TALL: float = 197.0        # 배율이 3.62 일 때 요원의 키

func _body(glow: float = 3.4) -> void:
	if who != 0:
		super(glow)

# 한 화면 안에서 위치를 화면의 자리로 적을 때 쓴다
func _x(x: float, z: float) -> float:
	return at(x, 0.0, z).x

func _y(y: float, z: float) -> float:
	return at(0.0, y, z).y

func _paint(tint: Color, wear: float = 0.5, sheen: float = 0.0) -> Dictionary:
	return {"tint": tint, "wear": wear, "b": Vector4(sheen, 0.0, 0.0, 0.0), "r": 1.0}

# ── 1막. 담장 앞 골목 ─────────────────────────────────────
# 저장고 단지의 담 밖이다. 담 너머로 저장고가 올려다보이고, 길가의 등 하나가 담과 쪽문과 젖은 길을 비춘다.

const WALL: float = -400.0       # 담의 앞면
const PAVE: float = 650.0        # 담 밑의 보도
const ROAD: float = 662.0
const KERB: float = -236.0

func _alley() -> void:
	yard = 545.0                 # 눈보다 1.4m 아래. 단지는 1m 가 32 다
	tank = Vector3(_x(1046.0, -3700.0), 0.0, -3700.0)
	tank_top = yard - 1406.0
	beacon_up = 352.0
	decks = [tank_top, yard - 985.0, yard - 594.0, yard - 202.0]
	_as("sky", _alley_sky)
	_as("yard", _alley_works)
	_as("yard", _tank)
	_as("near", _alley_wall)
	_as("near", _alley_gate)
	_as("near", _alley_pipes)
	_as("near", _alley_road)
	_as("near", _alley_lamp)
	_person(Vector3(808.0, ROAD, 0.0), 205.0, -10.0, -34.0)
	st.skylight(-2300.0, 3200.0, 300.0, 0.10, {"group": G.SKY})
	k.rect_light(Vector3(tank.x, -4200.0, -1500.0), Vector3(2600.0, 0.0, 0.0), Vector3(0.0, 500.0, 1200.0), Vector3(0.0, 0.92, -0.39), Color(0.52, 0.70, 1.0), 1.3, 70.0, 89.0, G.SWEEP)
	s.moonlight(Vector3(640.0, 560.0, 0.0), Vector3(-0.74, -0.46, -0.50), 1.0, G.MOON)
	s.moonlight(Vector3(808.0, 560.0, 0.0), Vector3(-0.80, -0.34, -0.66), 3.0, G.RIM)
	s.moonlight(Vector3(808.0, 560.0, 0.0), Vector3(0.74, -0.34, -0.62), 8.0, G.RIM, SODIUM)
	s.moonlight(Vector3(tank.x, 0.0, tank.z), Vector3(-0.86, -0.46, 0.24), 0.30, G.SWEEP)

func _alley_sky() -> void:
	s.sky({"horizon": 500.0, "clouds": 0.62, "reach": 150.0, "x0": -80.0, "x1": 1360.0, "y0": -120.0, "y1": 620.0,
		"top": Color(0.0028, 0.0058, 0.0108), "low": Color(0.0105, 0.0190, 0.0300), "glow": Color(0.0210, 0.0120, 0.0050)})
	s.city(-60.0, 1340.0, 512.0, 96.0, 226.0, 0.955, {"seed": 31, "lit": 0.10, "power": 0.16, "haze": 0.56})
	s.works(300.0, 820.0, 512.0, 210.0, 0.90, {"seed": 703, "haze": 0.42})

func _alley_works() -> void:
	k.block(Vector3(-9000.0, yard, -9000.0), Vector3(12000.0, yard + 20.0, -520.0), Kit.M.ASPHALT, {"tint": Color(0.080, 0.080, 0.082), "b": Vector4(0.9, 0.5, 0.6, 0.5), "seed": 12, "takes": true})
	_chimney(_x(845.0, -3500.0), _y(120.0, -3500.0), -3500.0, 32.0)
	_chimney(_x(879.0, -3900.0), _y(158.0, -3900.0), -3900.0, 34.0)
	# 담 위로 머리만 보이는 건물. [화면의 왼쪽, 오른쪽, 지붕의 화면 y, 깊이, 콘크리트인가]
	for e in [[704.0, 806.0, 314.0, -3150.0, 0], [806.0, 868.0, 352.0, -2700.0, 1], [894.0, 916.0, 246.0, -4300.0, 0], [560.0, 676.0, 362.0, -3600.0, 1], [1196.0, 1330.0, 336.0, -2850.0, 0]]:
		_shed(e)
	_high_pipes()
	# 단지 안의 가로등. 담 위로 머리와 빛무리만 보인다
	for e in [[776.0, 366.0, -1950.0, 1.0], [1216.0, 372.0, -2050.0, -1.0], [610.0, 380.0, -2600.0, 1.0]]:
		var z: float = float(e[2])
		st.lamp_post(_x(float(e[0]), z), yard, z, float(e[3]), {"power": 5200.0, "group": G.YARD, "col": SODIUM, "h": yard - _y(float(e[1]), z)})
	for e in [[-368.0, 850.0, -330.0, 760.0, 9000.0], [-61.0, 940.0, 20.0, 560.0, 11000.0], [247.0, 850.0, 330.0, 760.0, 9000.0]]:
		var v := Vector3(tank.x + float(e[0]), yard - 20.0, tank.z + float(e[1]))
		p.flood(v, Vector3(tank.x + float(e[2]), tank_top + float(e[3]), tank.z + 300.0), Vector2(26.0, 18.0), float(e[4]), 22.0, 62.0, G.YARD, SODIUM)

func _shed(e: Array) -> void:
	var z: float = float(e[3])
	var x0: float = _x(float(e[0]), z)
	var x1: float = _x(float(e[1]), z)
	var top: float = _y(float(e[2]), z)
	var hard: bool = int(e[4]) == 0
	k.block(Vector3(x0, top, z - 260.0), Vector3(x1, yard, z), Kit.M.CONCRETE if hard else Kit.M.TIN, {"tint": CONC * 0.62 if hard else Color(0.075, 0.084, 0.086), "b": Vector4(0.0, 0.0, 0.8, 0.6) if hard else Vector4(60.0, 90.0, 0.6, 0.8), "wear": 0.6})
	k.block(Vector3(x0 - 5.0, top - 6.0, z - 264.0), Vector3(x1 + 5.0, top, z + 6.0), Kit.M.PAINT, {"tint": Color(0.06, 0.064, 0.068)})
	var d: RandomNumberGenerator = st.dice(Vector3(x0, top, z))
	if x1 - x0 > 160.0:
		st.roof_unit(lerpf(x0, x1, d.randf_range(0.3, 0.7)), top - 6.0, z - 150.0, {"w": 70.0, "h": 38.0, "fans": 1})
	var x: float = x0 + 22.0
	while x < x1 - 30.0:
		if d.randf() < 0.74:
			var on_: bool = d.randf() < 0.30
			k.block(Vector3(x, top + 26.0, z - 2.0), Vector3(x + 20.0, top + 52.0, z + 1.0), Kit.M.GLOW if on_ else Kit.M.PANE, {"tint": Color(1.0, 0.56, 0.22), "b": Vector4(0.30, 0.0, 0.0, 0.0)} if on_ else {"tint": Color(0.03, 0.035, 0.04), "b": Vector4(0.0, 0.0, 0.6, 1.0)})
		x += d.randf_range(32.0, 66.0)

# 저장고의 옆구리에서 나와 오른쪽 건물로 건너가는 관다리
func _high_pipes() -> void:
	var z: float = tank.z + 230.0
	var y: float = yard - 850.0
	var x0: float = tank.x + 470.0
	var dark := Color(0.075, 0.080, 0.084)
	for e in [[0.0, 15.0], [34.0, 10.0]]:
		k.bar(Kit.S.CYL, Vector3(x0, y - float(e[1]), z + float(e[0])), Vector3(x0 + 1500.0, y - float(e[1]), z + float(e[0])), float(e[1]), float(e[1]), Kit.M.PAINT, {"tint": Color(0.120, 0.118, 0.110), "wear": 0.6, "b": Vector4(1.0, 0.0, 0.0, 1.0)})
	for y1 in [y + 5.0, y + 76.0]:
		p.beam(Vector3(x0 + 40.0, y1, z + 46.0), Vector3(x0 + 1500.0, y1, z + 46.0), 6.0, 7.0, dark)
	for i in 10:
		var x: float = x0 + 40.0 + 140.0 * float(i)
		k.bar(Kit.S.BOX, Vector3(x, y + 7.0, z + 46.0), Vector3(x + 70.0, y + 74.0, z + 46.0), 4.0, 3.0, Kit.M.PAINT, {"tint": dark})
		k.bar(Kit.S.BOX, Vector3(x + 70.0, y + 74.0, z + 46.0), Vector3(x + 140.0, y + 7.0, z + 46.0), 4.0, 3.0, Kit.M.PAINT, {"tint": dark})
	p.lattice(x0 + 360.0, y + 80.0, yard, z - 10.0, z + 46.0, 28.0, 60.0, dark)

# 문이 난 자리
func _gate() -> Rect2:
	var x: float = _x(1046.0, WALL)
	return Rect2(x, PAVE - 238.0, 114.0, 238.0)

func _alley_wall() -> void:
	var top: float = _y(396.0, WALL)
	var d: RandomNumberGenerator = st.dice(Vector3(41.0, top, WALL))
	st.wall_with(-1500.0, 3000.0, top, ROAD + 40.0, WALL, Kit.M.CONCRETE, {"tint": CONC * 0.94, "b": Vector4(268.0, 150.0, 0.62, 0.42), "wear": 0.7, "r": 1.6, "seed": 17, "takes": true}, [_gate()], 46.0)
	k.block(Vector3(-1500.0, top - 15.0, WALL - 56.0), Vector3(3000.0, top, WALL + 10.0), Kit.M.CONCRETE, {"tint": CONC * 0.66, "b": Vector4(536.0, 0.0, 0.9, 0.6), "wear": 0.8, "r": 2.0, "takes": true})
	# 담을 붙드는 벽기둥. 사이가 고르지 않다
	for x in [-330.0, 214.0, 612.0, 1010.0, 1562.0, 1890.0]:
		k.block(Vector3(float(x) - 19.0, top, WALL), Vector3(float(x) + 19.0, PAVE, WALL + 13.0), Kit.M.CONCRETE, {"tint": CONC * 0.80, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.7, "r": 2.0, "seed": 5, "takes": true})
	k.block(Vector3(-1500.0, PAVE - 22.0, WALL), Vector3(_gate().position.x - 10.0, PAVE, WALL + 7.0), Kit.M.CONCRETE, {"tint": CONC * 0.70, "b": Vector4(536.0, 0.0, 0.9, 0.7), "wear": 0.8, "takes": true})
	k.block(Vector3(_gate().end.x + 10.0, PAVE - 22.0, WALL), Vector3(3000.0, PAVE, WALL + 7.0), Kit.M.CONCRETE, {"tint": CONC * 0.70, "b": Vector4(536.0, 0.0, 0.9, 0.7), "wear": 0.8, "takes": true})
	for e in [[470.0, 420.0, 60.0, 110.0], [752.0, 420.0, 44.0, 90.0], [1108.0, 410.0, 40.0, 120.0], [1470.0, 420.0, 60.0, 130.0], [84.0, 420.0, 70.0, 120.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]) + 40.0, WALL), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.055, 0.052, 0.046), 0.6, Vector4(9.0, 0.0, 0.0, 0.0))
	for e in [[560.0, 560.0, 90.0, 80.0, 0.4], [1424.0, 540.0, 80.0, 90.0, 0.7]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), float(e[1]), WALL), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.04, 0.04, 0.04), 0.8, Vector4(float(e[4]), 0.0, 0.0, 0.0))
	k.mark(Kit.K.DAMP, Vector3(900.0, PAVE - 40.0, WALL), Vector2(1400.0, 70.0), Kit.F.WALL, Color(0.05, 0.05, 0.045), 0.6)
	# 감긴 철조망. 비스듬히 기운 고리를 하나씩 겹쳐 놓고, 말뚝과 철선이 붙든다
	var wire: Dictionary = {"tint": Color(0.150, 0.155, 0.158), "b": Vector4(0.3, 0.0, 0.0, 0.0)}
	var mid: float = WALL - 24.0
	var x: float = -700.0
	while x < 2300.0:
		var r: float = d.randf_range(30.0, 36.0)
		var lean: float = d.randf_range(22.0, 46.0) * (1.0 if d.randf() > 0.22 else -1.0)
		k.put(Kit.S.TUBE, Vector3(x, top - 19.0 - r, mid), Vector3(r, 1.3, r), Kit.M.GALV, wire.merged({"quat": Quaternion(Vector3.UP, deg_to_rad(lean)) * Quaternion(Vector3.FORWARD, PI * 0.5 + d.randf_range(-0.10, 0.10)), "a": Vector4(2.6, 0.0, 0.0, 0.0)}))
		x += d.randf_range(17.0, 31.0)
	for y in [top - 34.0, top - 72.0]:
		k.bar(Kit.S.CYL, Vector3(-700.0, y, mid), Vector3(2300.0, y, mid), 1.2, 1.2, Kit.M.GALV, wire)
	for e in [-420.0, -150.0, 170.0, 402.0, 700.0, 934.0, 1220.0, 1455.0, 1716.0, 2020.0]:
		k.bar(Kit.S.BOX, Vector3(float(e), top - 96.0, mid), Vector3(float(e), top - 10.0, mid), 3.4, 3.4, Kit.M.PAINT, _paint(Color(0.075, 0.080, 0.082), 0.7))

# 담에 난 쇠문. 문틀과 차양이 있고, 위쪽 창에 살이 있다
func _alley_gate() -> void:
	var g: Rect2 = _gate()
	var x0: float = g.position.x
	var x1: float = g.end.x
	var y0: float = g.position.y
	var frame := Color(0.070, 0.078, 0.078)
	var leaf := Color(0.098, 0.112, 0.108)
	for e in [[x0 - 9.0, x0 + 7.0], [x1 - 7.0, x1 + 9.0]]:
		k.block(Vector3(float(e[0]), y0 - 9.0, WALL - 24.0), Vector3(float(e[1]), PAVE, WALL + 6.0), Kit.M.PAINT, _paint(frame, 0.6))
	k.block(Vector3(x0 - 9.0, y0 - 9.0, WALL - 24.0), Vector3(x1 + 9.0, y0 + 7.0, WALL + 6.0), Kit.M.PAINT, _paint(frame, 0.6))
	var z: float = WALL - 14.0
	k.block(Vector3(x0 + 7.0, y0 + 7.0, z - 8.0), Vector3(x1 - 7.0, PAVE - 3.0, z), Kit.M.PAINT, {"tint": leaf, "wear": 0.66, "seed": 9, "r": 1.0, "takes": true})
	k.block(Vector3(x0 + 20.0, y0 + 26.0, z), Vector3(x1 - 20.0, y0 + 86.0, z + 2.0), Kit.M.PAINT, _paint(frame, 0.6))
	k.block(Vector3(x0 + 26.0, y0 + 32.0, z), Vector3(x1 - 26.0, y0 + 80.0, z + 2.6), Kit.M.PANE, {"tint": Color(0.030, 0.034, 0.036), "b": Vector4(0.0, 0.0, 0.5, 1.0)})
	for i in 3:
		k.bar(Kit.S.CYL, Vector3(x0 + 41.0 + 16.0 * float(i), y0 + 28.0, z + 5.0), Vector3(x0 + 41.0 + 16.0 * float(i), y0 + 84.0, z + 5.0), 1.7, 1.7, Kit.M.PAINT, _paint(frame * 0.9, 0.6))
	k.block(Vector3(x0 + 10.0, PAVE - 44.0, z), Vector3(x1 - 10.0, PAVE - 6.0, z + 1.6), Kit.M.STEEL, {"tint": Color(0.13, 0.135, 0.135), "wear": 0.8, "r": 0.6, "takes": true})
	k.block(Vector3(x0 + 12.0, y0 + 126.0, z), Vector3(x0 + 26.0, y0 + 168.0, z + 3.4), Kit.M.STEEL, {"tint": Color(0.17, 0.175, 0.17), "wear": 0.6, "r": 1.2})
	k.bar(Kit.S.CYL, Vector3(x0 + 19.0, y0 + 140.0, z + 11.0), Vector3(x0 + 40.0, y0 + 140.0, z + 11.0), 2.6, 2.6, Kit.M.STEEL, {"tint": Color(0.24, 0.245, 0.24), "wear": 0.4})
	k.bar(Kit.S.CYL, Vector3(x0 + 19.0, y0 + 140.0, z), Vector3(x0 + 19.0, y0 + 140.0, z + 13.0), 2.8, 2.8, Kit.M.STEEL, {"tint": Color(0.24, 0.245, 0.24)})
	for y in [y0 + 30.0, y0 + 116.0, y0 + 202.0]:
		k.bar(Kit.S.CYL, Vector3(x1 - 5.0, float(y) - 9.0, z + 4.0), Vector3(x1 - 5.0, float(y) + 9.0, z + 4.0), 3.6, 3.6, Kit.M.PAINT, _paint(frame * 1.2, 0.8))
	# 차양. 까치발 둘이 담에서 받친다
	k.put(Kit.S.BOX, Vector3((x0 + x1) * 0.5, y0 - 27.0, WALL + 30.0), Vector3(76.0, 2.2, 32.0), Kit.M.PAINT, {"rot": Vector3(7.0, 0.0, 0.0), "tint": frame, "wear": 0.7, "r": 0.8, "takes": true})
	for x in [x0 - 6.0, x1 + 6.0]:
		k.bar(Kit.S.BOX, Vector3(float(x), y0 - 2.0, WALL + 2.0), Vector3(float(x), y0 - 24.0, WALL + 46.0), 2.4, 2.0, Kit.M.PAINT, _paint(frame * 0.9, 0.7))
	k.block(Vector3(x0 - 22.0, PAVE - 8.0, WALL), Vector3(x1 + 22.0, PAVE, WALL + 44.0), Kit.M.CONCRETE, {"tint": CONC * 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.7), "wear": 0.8, "r": 2.0, "takes": true})

# 땅에서 올라와 담을 따라 오른쪽으로 꺾이는 관, 담에 붙은 배전함과 거기서 땅으로 들어가는 전선관
func _alley_pipes() -> void:
	var x: float = _x(1218.0, WALL)
	var y: float = _y(452.0, WALL)
	var rust: Dictionary = {"tint": Color(0.135, 0.098, 0.072), "wear": 0.7, "bend": 30.0, "mat": Kit.M.PAINT, "b": Vector4(0.8, 0.0, 0.0, 1.0)}
	st.run([Vector3(x, PAVE, WALL + 20.0), Vector3(x, y, WALL + 20.0), Vector3(2600.0, y, WALL + 20.0)], 12.0, rust)
	st.run([Vector3(x - 32.0, PAVE, WALL + 13.0), Vector3(x - 32.0, y - 34.0, WALL + 13.0), Vector3(2600.0, y - 34.0, WALL + 13.0)], 6.0, {"tint": Color(0.150, 0.156, 0.160), "bend": 18.0, "mat": Kit.M.GALV})
	st.collar(Vector3(x, PAVE - 3.0, WALL + 20.0), 12.0, Vector3.UP, Color(0.085, 0.080, 0.074), 6)
	for y1 in [PAVE - 92.0, y + 58.0]:
		k.block(Vector3(x - 42.0, float(y1) - 5.0, WALL), Vector3(x + 18.0, float(y1) + 5.0, WALL + 5.0), Kit.M.PAINT, _paint(DARK, 0.7))
		k.block(Vector3(x - 15.0, float(y1) - 5.0, WALL + 4.0), Vector3(x + 15.0, float(y1) + 5.0, WALL + 34.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.7, "r": 4.0})
	for x1 in [x + 96.0, x + 330.0]:
		k.block(Vector3(float(x1) - 5.0, y - 46.0, WALL), Vector3(float(x1) + 5.0, y + 22.0, WALL + 5.0), Kit.M.PAINT, _paint(DARK, 0.7))
		k.block(Vector3(float(x1) - 5.0, y - 15.0, WALL + 4.0), Vector3(float(x1) + 5.0, y + 15.0, WALL + 34.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.7, "r": 4.0})
	# 배전함
	var a := Vector3(_x(700.0, WALL), _y(498.0, WALL), WALL)
	var b := Vector3(_x(756.0, WALL), _y(574.0, WALL), WALL + 30.0)
	var box := Color(0.110, 0.122, 0.122)
	k.block(a, b, Kit.M.PAINT, {"tint": box, "wear": 0.62, "r": 2.4, "seed": 3, "takes": true})
	k.block(Vector3(a.x - 4.0, a.y - 5.0, WALL), Vector3(b.x + 4.0, a.y, b.z + 6.0), Kit.M.PAINT, _paint(box * 0.8, 0.7))
	k.block(Vector3(a.x + 6.0, a.y + 8.0, b.z), Vector3(b.x - 6.0, b.y - 7.0, b.z + 2.2), Kit.M.PAINT, {"tint": box * 1.12, "wear": 0.6, "r": 1.6, "takes": true})
	for i in 4:
		k.put(Kit.S.BOX, Vector3((a.x + b.x) * 0.5, a.y + 20.0 + 5.4 * float(i), b.z + 3.0), Vector3(17.0, 1.1, 1.6), Kit.M.PAINT, {"rot": Vector3(-26.0, 0.0, 0.0), "tint": box * 0.7, "r": 0.3})
	k.bar(Kit.S.CYL, Vector3(b.x - 13.0, (a.y + b.y) * 0.5 + 6.0, b.z), Vector3(b.x - 13.0, (a.y + b.y) * 0.5 + 6.0, b.z + 6.0), 3.6, 3.6, Kit.M.STEEL, {"tint": Color(0.22, 0.225, 0.22)})
	for e in [[a.x + 16.0, 4.6], [a.x + 34.0, 3.2]]:
		k.bar(Kit.S.CYL, Vector3(float(e[0]), b.y, WALL + 10.0), Vector3(float(e[0]), PAVE, WALL + 10.0), float(e[1]), float(e[1]), Kit.M.GALV, _paint(Color(0.150, 0.156, 0.160), 0.5))
		k.block(Vector3(float(e[0]) - 10.0, PAVE - 40.0, WALL), Vector3(float(e[0]) + 10.0, PAVE - 34.0, WALL + 16.0), Kit.M.PAINT, _paint(DARK, 0.6))

func _alley_road() -> void:
	k.block(Vector3(-1700.0, PAVE, WALL - 40.0), Vector3(3200.0, PAVE + 40.0, KERB - 22.0), Kit.M.CONCRETE, {"tint": CONC * 0.84, "b": Vector4(150.0, 82.0, 0.6, 0.75), "wear": 0.8, "r": 1.6, "seed": 9, "takes": true})
	k.block(Vector3(-1700.0, PAVE, KERB - 22.0), Vector3(3200.0, PAVE + 40.0, KERB), Kit.M.CONCRETE, {"tint": CONC * 0.98, "b": Vector4(190.0, 0.0, 0.8, 0.7), "wear": 0.8, "r": 4.0, "seed": 4, "takes": true})
	k.block(Vector3(-1700.0, ROAD, KERB), Vector3(3200.0, ROAD + 40.0, 1290.0), Kit.M.ASPHALT, {"tint": Color(0.060, 0.061, 0.064), "b": Vector4(0.85, 0.4, 0.40, 0.45), "seed": 23, "takes": true})
	# 등 밑에 고인 물
	for e in [[1010.0, -96.0, 210.0, 46.0], [700.0, 60.0, 190.0, 40.0], [1190.0, 80.0, 170.0, 44.0]]:
		k.mark(Kit.K.WET, Vector3(float(e[0]), ROAD, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	# 빗물받이
	k.block(Vector3(1100.0, ROAD - 0.6, KERB + 4.0), Vector3(1176.0, ROAD + 1.0, KERB + 44.0), Kit.M.PAINT, _paint(Color(0.045, 0.047, 0.048), 0.7))
	for i in 7:
		k.block(Vector3(1105.0 + 10.0 * float(i), ROAD - 1.8, KERB + 6.0), Vector3(1110.0 + 10.0 * float(i), ROAD, KERB + 42.0), Kit.M.STEEL, {"tint": Color(0.10, 0.105, 0.105), "wear": 0.8, "r": 0.6})
	# 담 밑의 풀
	var d: RandomNumberGenerator = st.dice(Vector3(7.0, PAVE, WALL))
	for e in [[_x(806.0, WALL), 130.0, 1.0], [_x(1146.0, WALL), 62.0, 0.8], [_x(1240.0, WALL), 150.0, 1.2], [_x(560.0, WALL), 180.0, 0.9], [_x(330.0, WALL), 120.0, 1.0]]:
		var x: float = float(e[0])
		while x < float(e[0]) + float(e[1]):
			var w: float = d.randf_range(18.0, 44.0)
			var h: float = 34.0 * float(e[2]) * d.randf_range(0.5, 1.2)
			k.put(Kit.S.BLADES, Vector3(x + w * 0.5, PAVE - h * 0.5, WALL + 12.0), Vector3(w * 0.5, h * 0.5, 7.0), Kit.M.LEAF, {"tint": Color(0.060, 0.080, 0.036) * d.randf_range(0.7, 1.2), "a": Vector4(d.randf_range(7.0, 10.0), 1.5, d.randf_range(5.0, 14.0), 0.65)})
			x += w * d.randf_range(0.8, 1.2)

# 길가의 등. 쇠기둥에서 굽은 팔이 나오고 끝에 법랑 갓이 달려 있다
func _alley_lamp() -> void:
	var z: float = -318.0
	var x: float = _x(884.0, z)
	var top: float = PAVE - 452.0
	var tint := Color(0.066, 0.074, 0.074)
	var post: Dictionary = {"tint": tint, "wear": 0.6, "b": Vector4(0.8, 0.0, 0.0, 0.0)}
	k.bar(Kit.S.CONE, Vector3(x, top, z), Vector3(x, PAVE, z), 8.4, 8.4, Kit.M.PAINT, post.merged({"a": Vector4(5.4, 8.4, 0.0, 0.0)}))
	k.put(Kit.S.CYL, Vector3(x, PAVE - 34.0, z), Vector3(12.0, 34.0, 12.0), Kit.M.PAINT, post)
	k.put(Kit.S.CYL, Vector3(x, PAVE - 69.0, z), Vector3(13.4, 2.4, 13.4), Kit.M.PAINT, post)
	k.block(Vector3(x - 6.0, PAVE - 58.0, z + 10.0), Vector3(x + 6.0, PAVE - 22.0, z + 13.0), Kit.M.PAINT, _paint(tint * 1.2, 0.7))
	st.base(Vector3(x, PAVE, z), 19.0, tint)
	var end := Vector3(_x(974.0, z), top + 26.0, z)
	st.run([Vector3(x, top + 8.0, z), Vector3(x, top - 38.0, z), Vector3(end.x, top - 38.0, z), end], 4.4, {"bend": 34.0, "tint": tint})
	st.collar(Vector3(x, top + 2.0, z), 5.4, Vector3.UP, tint)
	st.rod(Vector3(x, top + 34.0, z), Vector3(x + 58.0, top - 34.0, z), 2.2, tint)
	st.shade_lamp(end + Vector3(0.0, 27.0, 0.0), 36.0, 1500.0, 0.0, {"group": G.LAMP, "col": SODIUM, "tint": tint, "shine": 9.0, "inner": 40.0, "outer": 80.0})

# ── 2막. 환풍기 뒤 ────────────────────────────────────────
# 저장고 단지의 속으로 들어가는 바람길이다. 벽 너머에서 도는 큰 환풍기의 날개 사이로 창백한 빛이 새고, 요원이 점검대에 서서 그 너머를 본다.
# 날개는 따로 구워 게임이 돌린다. 날개 사이로 새는 빛줄기도 날개가 선 각도 둘에서 따로 굽고 게임이 번갈아 밝힌다.

const PLATE: float = -260.0      # 환풍기가 달린 벽
const PALE := Color(0.86, 1.0, 0.90)
const GREEN := Color(0.158, 0.178, 0.166)
const FAN_R: float = 244.8       # 화면에서 204
const BLADES_N: int = 7
const DECK: float = 584.0

func _hub() -> Vector3:
	return at(968.0, 326.0, PLATE)

func _fan_room() -> void:
	_as("back", _bore)
	if phase >= 0:
		_as("blades", _blades)
	_as("wall", _fan_wall)
	_as("wall", _fan_guard)
	_as("wall", _fan_pipes)
	_as("deck", _fan_deck)
	_person(Vector3(866.0, DECK, -30.0), 203.0, -16.0, -14.0)
	var c: Vector3 = _hub()
	k.rect_light(Vector3(c.x, c.y, PLATE - 860.0), Vector3(FAN_R * 0.86, 0.0, 0.0), Vector3(0.0, FAN_R * 0.86, 0.0), Vector3(0.0, 0.0, 1.0), PALE, 2.4, 50.0, 84.0, G.LAMP)
	# 통 끝의 오른쪽 위에 달린 투광등. 날개 사이로 나온 빛이 왼쪽 아래로 뻗는다
	k.ball_light(Vector3(c.x + 118.0, c.y - 126.0, PLATE - 700.0), 34.0, PALE, 110.0, G.SWEEP)
	k.ball_light(Vector3(c.x + 150.0, c.y - 150.0, PLATE - 440.0), 20.0, PALE, 2600.0, G.GLOW)      # 빛줄기만 굽는 데 쓴다
	st.skylight(-1200.0, 2400.0, 420.0, 0.20, {"group": G.SKY, "col": Color(0.80, 0.96, 0.87)})
	# 요원의 테두리에 닿는 빛. 벽 너머의 등이 그대로 비추면 윤곽이 서지 않아 벽 앞에 따로 둔다
	k.ball_light(Vector3(1130.0, 250.0, -190.0), 60.0, PALE, 30.0, G.RIM)
	k.ball_light(Vector3(690.0, 330.0, -230.0), 60.0, PALE, 9.0, G.RIM)

# 날개 뒤로 보이는 둥근 바람길. 철판을 이어 붙인 통이고 끝에 불 켜진 방이 있다
func _bore() -> void:
	var c: Vector3 = _hub()
	var lie := Vector3(90.0, 0.0, 0.0)
	k.put(Kit.S.TUBE, Vector3(c.x, c.y, PLATE - 480.0), Vector3(FAN_R + 12.0, 440.0, FAN_R + 12.0), Kit.M.IRON, {"rot": lie, "tint": Color(0.200, 0.220, 0.208), "a": Vector4(9.0, 0.0, 0.0, 0.0), "b": Vector4(150.0, 210.0, 0.4, 0.5), "wear": 0.4})
	for z in [-150.0, -330.0, -470.0, -650.0, -800.0]:
		k.put(Kit.S.TUBE, Vector3(c.x, c.y, PLATE + float(z)), Vector3(FAN_R + 4.0, 7.0, FAN_R + 4.0), Kit.M.PAINT, {"rot": lie, "tint": GREEN * 0.7, "a": Vector4(13.0, 0.0, 0.0, 0.0)})
	k.block(Vector3(c.x - 900.0, c.y - 900.0, PLATE - 1010.0), Vector3(c.x + 900.0, c.y + 900.0, PLATE - 1000.0), Kit.M.GLOW, {"tint": PALE, "b": Vector4(0.105, 0.0, 0.0, 0.0)})
	st.disc(Vector3(c.x + 118.0, c.y - 126.0, PLATE - 740.0), 46.0, 3.0, Kit.M.GLOW, {"tint": PALE, "b": Vector4(2.2, 0.0, 0.0, 0.0)})
	k.bar(Kit.S.CYL, Vector3(c.x + 118.0, c.y - 126.0, PLATE - 744.0), Vector3(c.x + 176.0, c.y - 196.0, PLATE - 744.0), 7.0, 7.0, Kit.M.PAINT, _paint(GREEN * 0.4))
	# 끝에 가로지른 살창
	for i in 9:
		k.block(Vector3(c.x - 320.0, c.y - 236.0 + 58.0 * float(i), PLATE - 940.0), Vector3(c.x + 320.0, c.y - 226.0 + 58.0 * float(i), PLATE - 920.0), Kit.M.PAINT, _paint(GREEN * 0.4))

func _blades() -> void:
	var c: Vector3 = _hub()
	k.put(Kit.S.FAN, Vector3(c.x, c.y, PLATE - 40.0), Vector3(FAN_R * 0.965, FAN_R * 0.965, 14.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 11.0 + 360.0 / float(BLADES_N) * 0.5 * float(phase)), "tint": GREEN * 0.62, "wear": 0.5, "a": Vector4(float(BLADES_N), FAN_R * 0.33, FAN_R * 0.19, 0.56), "b": Vector4(0.6, 0.0, 0.0, 0.6), "seed": 0})
	k.put(Kit.S.BALL, Vector3(c.x, c.y, PLATE - 28.0), Vector3(FAN_R * 0.17, FAN_R * 0.17, 22.0), Kit.M.PAINT, {"tint": GREEN * 0.75, "wear": 0.5, "b": Vector4(0.6, 0.0, 0.0, 0.0)})

func _fan_wall() -> void:
	var c: Vector3 = _hub()
	var w: float = FAN_R + 62.0
	var skin: Dictionary = {"tint": GREEN, "b": Vector4(290.0, 180.0, 0.62, 0.42), "wear": 0.6, "r": 1.6, "seed": 27, "takes": true}
	st.wall_with(-1200.0, 2600.0, -500.0, 1500.0, PLATE, Kit.M.CONCRETE, skin, [Rect2(c.x - w + 8.0, c.y - w + 8.0, w * 2.0 - 16.0, w * 2.0 - 16.0)], 60.0)
	# 환풍기를 물린 철판과 둥근 테
	k.put(Kit.S.HOLED, Vector3(c.x, c.y, PLATE - 24.0), Vector3(w, w, 32.0), Kit.M.PAINT, {"tint": GREEN * 0.58, "wear": 0.55, "r": 2.0, "seed": 4, "a": Vector4(0.0, 0.0, FAN_R + 6.0, 0.0), "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true})
	var lie := Vector3(90.0, 0.0, 0.0)
	k.put(Kit.S.TUBE, Vector3(c.x, c.y, PLATE + 14.0), Vector3(FAN_R + 24.0, 10.0, FAN_R + 24.0), Kit.M.PAINT, {"rot": lie, "tint": GREEN * 0.74, "wear": 0.6, "r": 1.6, "a": Vector4(20.0, 0.0, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.0), "takes": true})
	for i in 20:
		var a: float = TAU * (float(i) + 0.5) / 20.0
		st.disc(Vector3(c.x + cos(a) * (FAN_R + 14.0), c.y + sin(a) * (FAN_R + 14.0), PLATE + 26.0), 5.0, 3.0, Kit.M.STEEL, {"tint": Color(0.17, 0.18, 0.175), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			st.disc(Vector3(c.x + (w - 22.0) * float(sx), c.y + (w - 22.0) * float(sy), PLATE + 10.0), 9.0, 3.0, Kit.M.STEEL, {"tint": Color(0.17, 0.18, 0.175), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	# 벽기둥과 물때
	for x in [-520.0, 60.0, 566.0, 1482.0]:
		k.block(Vector3(float(x) - 26.0, -500.0, PLATE), Vector3(float(x) + 26.0, 1500.0, PLATE + 20.0), Kit.M.CONCRETE, {"tint": GREEN * 0.82, "b": Vector4(0.0, 180.0, 0.9, 0.7), "wear": 0.6, "r": 2.4, "seed": 8, "takes": true})
	for e in [[-260.0, 330.0, 80.0, 190.0], [330.0, 260.0, 60.0, 220.0], [640.0, 420.0, 40.0, 170.0], [1420.0, 520.0, 44.0, 160.0], [980.0, 640.0, 90.0, 60.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), PLATE), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.050, 0.056, 0.050), 0.6, Vector4(11.0, 0.0, 0.0, 0.0))

# 앞의 보호망. 날개보다 앞에 있어 벽과 한 장에 담는다
func _fan_guard() -> void:
	var c: Vector3 = _hub()
	k.put(Kit.S.RINGS, Vector3(c.x, c.y, PLATE + 16.0), Vector3(FAN_R + 4.0, FAN_R + 4.0, 3.4), Kit.M.PAINT, {"tint": GREEN * 0.30, "wear": 0.6, "a": Vector4(FAN_R * 0.205, 1.7, 8.0, FAN_R * 0.16)})

func _fan_pipes() -> void:
	# 천장 밑을 지나는 네모난 덕트. 이음테가 고르지 않은 사이로 붙어 있고 봉이 위에서 잡는다
	var z0: float = -214.0
	var z1: float = -96.0
	var y0: float = _y(26.0, z1)
	var y1: float = _y(102.0, z1)
	k.block(Vector3(-1200.0, y0, z0), Vector3(2600.0, y1, z1), Kit.M.IRON, {"tint": Color(0.190, 0.204, 0.196), "b": Vector4(260.0, 0.0, 0.3, 0.5), "wear": 0.22, "r": 3.0, "seed": 14, "takes": true})
	for x in [-420.0, -212.0, 36.0, 262.0, 520.0, 742.0, 1010.0, 1236.0, 1502.0]:
		k.block(Vector3(float(x) - 5.0, y0 - 9.0, z0 - 8.0), Vector3(float(x) + 5.0, y1 + 9.0, z1 + 9.0), Kit.M.PAINT, _paint(GREEN * 0.62, 0.6))
	for x in [-120.0, 160.0, 640.0, 1120.0, 1400.0]:
		for z in [z0 + 6.0, z1 - 6.0]:
			k.bar(Kit.S.CYL, Vector3(float(x), y0 - 400.0, float(z)), Vector3(float(x), y1 + 6.0, float(z)), 2.6, 2.6, Kit.M.STEEL, {"tint": Color(0.12, 0.13, 0.125)})
		k.block(Vector3(float(x) - 7.0, y1 + 2.0, z0), Vector3(float(x) + 7.0, y1 + 9.0, z1), Kit.M.PAINT, _paint(GREEN * 0.5, 0.6))
	# 그 밑의 전선관 셋과 늘어진 전선
	for e in [[122.0, 5.0], [134.0, 3.6], [143.0, 3.6]]:
		k.bar(Kit.S.CYL, Vector3(-1200.0, _y(float(e[0]), PLATE), PLATE + 12.0), Vector3(2600.0, _y(float(e[0]), PLATE), PLATE + 12.0), float(e[1]), float(e[1]), Kit.M.GALV, _paint(Color(0.150, 0.160, 0.155), 0.5))
	for x in [-310.0, 170.0, 480.0, 1390.0]:
		k.block(Vector3(float(x) - 6.0, _y(114.0, PLATE), PLATE), Vector3(float(x) + 6.0, _y(150.0, PLATE), PLATE + 18.0), Kit.M.PAINT, _paint(GREEN * 0.5, 0.6))
	p.sag(Vector3(170.0, _y(143.0, PLATE), PLATE + 14.0), Vector3(388.0, _y(143.0, PLATE), PLATE + 14.0), 44.0, 2.2, Color(0.030, 0.032, 0.031))
	p.sag(Vector3(480.0, _y(143.0, PLATE), PLATE + 14.0), Vector3(660.0, _y(143.0, PLATE), PLATE + 14.0), 30.0, 2.2, Color(0.030, 0.032, 0.031))
	# 오른쪽의 굵은 세로관. 이음테 둘과 붉은 밸브가 있다
	var z: float = -176.0
	var x: float = _x(1224.0, z)
	k.bar(Kit.S.CYL, Vector3(x, -400.0, z), Vector3(x, 1400.0, z), 26.0, 26.0, Kit.M.PAINT, {"tint": GREEN * 0.92, "wear": 0.6, "b": Vector4(0.7, 0.0, 0.0, 1.0), "seed": 6, "takes": true})
	for y in [_y(236.0, z), _y(470.0, z)]:
		for d in [-7.0, 7.0]:
			k.put(Kit.S.CYL, Vector3(x, float(y) + float(d), z), Vector3(38.0, 5.6, 38.0), Kit.M.PAINT, {"tint": GREEN * 0.7, "wear": 0.7, "r": 1.0, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true})
		for i in 8:
			var a: float = TAU * (float(i) + 0.3) / 8.0
			k.put(Kit.S.CYL, Vector3(x + cos(a) * 32.0, float(y), z + sin(a) * 32.0), Vector3(3.6, 17.0, 3.6), Kit.M.STEEL, {"tint": Color(0.15, 0.16, 0.155)})
	for y in [_y(330.0, z), _y(546.0, z)]:
		k.block(Vector3(x - 34.0, float(y) - 7.0, PLATE), Vector3(x + 34.0, float(y) + 7.0, z + 2.0), Kit.M.PAINT, _paint(GREEN * 0.5, 0.7))
		k.put(Kit.S.CYL, Vector3(x, float(y), z), Vector3(30.0, 6.0, 30.0), Kit.M.PAINT, _paint(GREEN * 0.5, 0.7))
	var v := Vector3(x, _y(420.0, z), z + 46.0)
	k.bar(Kit.S.CYL, Vector3(x, v.y, z + 10.0), Vector3(x, v.y, v.z), 13.0, 9.0, Kit.M.PAINT, _paint(GREEN * 0.8, 0.6))
	p.valve(v + Vector3(0.0, 0.0, 6.0), 30.0)

# 요원이 선 점검대. 벽에서 내민 까치발이 받치고, 벽 쪽 틈에 난간이 있다
func _fan_deck() -> void:
	var x0: float = 500.0
	var x1: float = 1500.0
	var z0: float = -150.0
	var z1: float = 58.0
	var steel: Color = GREEN * 0.55
	k.put(Kit.S.GRATE, Vector3((x0 + x1) * 0.5, DECK + 4.0, (z0 + z1) * 0.5), Vector3((x1 - x0) * 0.5, 4.0, (z1 - z0) * 0.5), Kit.M.PAINT, {"tint": GREEN * 0.9, "wear": 0.8, "a": Vector4(10.0, 1.5, 50.0, 1.4), "b": Vector4(0.9, 0.0, 0.0, 0.4)})
	for z in [z0, z1]:
		p.beam(Vector3(x0, DECK + 14.0, float(z)), Vector3(x1, DECK + 14.0, float(z)), 9.0, 15.0, steel)
	k.block(Vector3(x0, DECK - 1.0, z1 - 3.0), Vector3(x1, DECK + 3.0, z1 + 9.0), Kit.M.STEEL, {"tint": Color(0.20, 0.215, 0.205), "wear": 0.7, "r": 1.2, "takes": true})
	k.block(Vector3(x0 - 4.0, DECK, z0), Vector3(x0 + 4.0, DECK + 28.0, z1 + 8.0), Kit.M.PAINT, _paint(steel, 0.6))
	for x in [560.0, 742.0, 1010.0, 1218.0, 1430.0]:
		k.bar(Kit.S.BOX, Vector3(float(x), DECK + 26.0, PLATE), Vector3(float(x), DECK + 26.0, z1), 6.0, 6.0, Kit.M.PAINT, _paint(steel, 0.6))
		k.bar(Kit.S.BOX, Vector3(float(x), DECK + 190.0, PLATE + 4.0), Vector3(float(x), DECK + 30.0, z1 - 24.0), 6.0, 5.0, Kit.M.PAINT, _paint(steel, 0.6))
	for y in [DECK - 118.0, DECK - 60.0]:
		k.bar(Kit.S.CYL, Vector3(x0, float(y), z0), Vector3(x1, float(y), z0), 3.6, 3.6, Kit.M.PAINT, _paint(steel * 1.3, 0.6))
	for x in [x0 + 3.0, 640.0, 803.0, 938.0, 1096.0, 1241.0, 1398.0]:
		k.bar(Kit.S.CYL, Vector3(float(x), DECK - 118.0, z0), Vector3(float(x), DECK + 10.0, z0), 3.8, 3.8, Kit.M.PAINT, _paint(steel * 1.3, 0.6))
	k.block(Vector3(x0, DECK - 12.0, z0 - 2.0), Vector3(x1, DECK, z0 + 2.0), Kit.M.PAINT, _paint(steel, 0.6))
	# 발밑의 기계실. 굵은 관 하나가 앞을 가로지르고 그 뒤로 가는 관들이 어둠 속에 있다
	k.bar(Kit.S.CYL, Vector3(-900.0, 662.0, 96.0), Vector3(2400.0, 662.0, 96.0), 27.0, 27.0, Kit.M.PAINT, {"tint": GREEN * 0.8, "wear": 0.6, "b": Vector4(0.7, 0.0, 0.0, 1.0), "seed": 16, "takes": true})
	for x in [214.0, 702.0, 1174.0]:
		for d in [-7.0, 7.0]:
			k.put(Kit.S.CYL, Vector3(float(x) + float(d), 662.0, 96.0), Vector3(38.0, 5.6, 38.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": GREEN * 0.62, "wear": 0.7, "r": 1.0, "takes": true})
	for e in [[760.0, -90.0, 18.0], [830.0, -190.0, 24.0]]:
		k.bar(Kit.S.CYL, Vector3(-900.0, float(e[0]), float(e[1])), Vector3(2400.0, float(e[0]), float(e[1])), float(e[2]), float(e[2]), Kit.M.PAINT, _paint(GREEN * 0.6, 0.6))

# ── 3막. 서버 홀의 가운데 ────────────────────────────────────
# 데이터 센터 방(datacenter_0)과 같은 둥근 홀이다. 랙이 층층이 원을 그리고, 천장에서 내려온 광섬유 줄기가 빛을 머금은 채 홀을 꿰뚫고 지난다.
# 요원은 벽에서 벽으로 건너지른 트러스 다리 위에 서서 그 줄기를 본다. 랙의 표시등은 두 벌로 따로 구워 게임이 깜빡인다.

const DataParts: GDScript = preload("res://tools/bake/parts/Data.gd")
const CORE := Vector3(1144.6, 0.0, -700.0)      # 줄기의 축. 화면에서 x 1010
const HALL_W: float = 1700.0                    # 둥근 벽의 가로 반지름과 깊이 반지름
const HALL_D: float = 900.0
const LEVELS: Array[float] = [1463.0, 1070.0, 677.0, 284.0, -109.0, -502.0]      # 층마다 밟는 바닥의 높이
const RACK: float = 262.0
const BAY: float = 178.0                        # 랙 네 대의 너비
const HOOPS: Array[float] = [-126.0, 169.0, 440.0, 794.0]
const SPAN: float = 552.0

func _rim(a: float, off: float, y: float) -> Vector3:
	return Vector3(CORE.x + (HALL_W - off) * sin(a), y, CORE.z - (HALL_D - off) * cos(a))

func _turned(a: float) -> Quaternion:
	var t: Vector3 = Vector3(HALL_W * cos(a), 0.0, HALL_D * sin(a)).normalized()
	return Basis(t, Vector3.UP, Vector3(-t.z, 0.0, t.x)).get_rotation_quaternion()

func _slab(w: RefCounted, a: float, off: float, y: float, half: Vector3, tint: Color) -> void:
	k.put(Kit.S.BOX, _rim(a, off, y), half, Kit.M.PLAIN, w.flat(tint, {"quat": _turned(a)}))

func _light_well() -> void:
	_as("hall", _hall)
	_as("led0", _leds.bind(0))
	_as("led1", _leds.bind(1))
	_as("core", _core)
	_as("cable", _core_cables)
	_as("bridge", _bridge)
	_person(Vector3(850.0, SPAN, 6.0), 143.0, -34.0, -20.0)
	for i in 11:      # 줄기를 따라 고르게 늘어놓아 빛이 뭉친 자리가 보이지 않게 한다
		k.ball_light(Vector3(CORE.x, -900.0 + 210.0 * float(i), CORE.z), 62.0, DataParts.ICE, 34.0, G.LAMP)
	s.moonlight(Vector3(850.0, 500.0, 0.0), Vector3(-0.46, -0.62, 0.64), 0.34, G.MOON, DataParts.ICE)
	st.skylight(-1400.0, 3000.0, -700.0, 0.055, {"group": G.SKY, "col": DataParts.ICE})
	k.ball_light(Vector3(1130.0, 380.0, -250.0), 50.0, DataParts.ICE, 170.0, G.RIM)
	k.ball_light(Vector3(640.0, 330.0, -200.0), 50.0, DataParts.ICE, 14.0, G.RIM)

func _bays() -> Array:
	var out: Array = [[0.0, 0]]
	for side in [-1, 1]:
		var a: float = 0.0
		for i in range(1, 40):
			a += BAY / Vector2(HALL_W * cos(a), HALL_D * sin(a)).length()
			if a > 1.72:
				break
			out.append([a * float(side), i * int(side)])
	return out

func _hall() -> void:
	var w: RefCounted = DataParts.new(k)
	var d: RandomNumberGenerator = st.dice(Vector3(HALL_W, HALL_D, BAY))
	var h: float = BAY * 0.5
	for u in _bays():
		var a: float = float(u[0])
		_slab(w, a, -14.0, 400.0, Vector3(h + 7.0, 1500.0, 14.0), DataParts.SHELL * 0.40)
		for y in LEVELS:
			var tone: float = 2.0 * d.randf_range(0.86, 1.14)
			if d.randf() < 0.08:      # 랙을 뺀 빈자리
				_slab(w, a, 9.0, y - RACK * 0.5, Vector3(h - 2.0, RACK * 0.5, 9.0), DataParts.CAB * 0.7)
			else:
				_slab(w, a, 38.0, y - RACK * 0.5, Vector3(h - 2.0, RACK * 0.5 - 2.0, 34.0), DataParts.CAB * tone)
				for m in [-0.5, 0.0, 0.5]:      # 문짝의 틈
					k.put(Kit.S.BOX, _rim(a, 72.4, y - RACK * 0.5) + _along(a) * BAY * 0.5 * float(m), Vector3(1.5, RACK * 0.5 - 7.0, 1.4), Kit.M.PLAIN, w.flat(DataParts.CAB * tone * 0.35, {"quat": _turned(a)}))
				_slab(w, a, 72.4, y - RACK * d.randf_range(0.54, 0.66), Vector3(h - 6.0, 2.2, 1.4), DataParts.CAB * tone * 0.5)
			_slab(w, a, 46.0, y - RACK - 33.0, Vector3(h + 4.0, 11.0, 24.0), DataParts.CORD * 1.6)      # 랙 위의 케이블 받침
			_slab(w, a, 86.0, y + 13.0, Vector3(h + 9.0, 13.0, 88.0), DataParts.CAB * 1.3)      # 층의 바닥과 앞 테
			_slab(w, a, 173.0, y + 15.0, Vector3(h + 3.0, 19.0, 4.0), DataParts.CAB * 3.0)
			for rail in [40.0, 76.0]:
				_slab(w, a, 170.0, y - float(rail), Vector3(h + 1.0, 2.2, 2.2), DataParts.CAB * 2.0)
			var q: Vector3 = _rim(a, 170.0, 0.0)
			k.block(Vector3(q.x - 2.2, y - 76.0, q.z - 2.2), Vector3(q.x + 2.2, y, q.z + 2.2), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.0))

func _along(a: float) -> Vector3:
	return Vector3(HALL_W * cos(a), 0.0, HALL_D * sin(a)).normalized()

# 켜진 랙의 표시등. 두 벌이 번갈아 깜빡인다
func _leds(set_: int) -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(HALL_W, HALL_D, 7.0))
	for u in _bays():
		var a: float = float(u[0])
		for y in LEVELS:
			var on: bool = d.randf() < 0.60
			var mine: bool = int(d.randi() % 2) == set_
			var high: float = [0.24, 0.40, 0.56, 0.78][d.randi() % 4]
			var from: float = d.randf_range(-64.0, 24.0)
			var many: int = 2 + int(d.randi() % 4)
			var lit: float = d.randf_range(0.20, 0.60)
			if not on or not mine:
				continue
			for i in many:
				k.put(Kit.S.BOX, _rim(a, 74.6, y - RACK * high) + _along(a) * (from + 13.0 * float(i)), Vector3(3.6, 1.9, 1.0), Kit.M.GLOW, {"quat": _turned(a), "tint": DataParts.LIT, "b": Vector4(lit, 0.0, 0.0, 0.0), "takes": false})

func _core_r(y: float) -> float:
	return 74.0 + 26.0 * pow(absf(y - 300.0) / 700.0, 2.0)

# 빛을 머금은 광섬유 줄기. 가닥이 조금씩 꼬이며 내려가고 쇠테가 층마다 묶는다. 양옆의 레일은 점검대가 오르내리는 길이다
func _core() -> void:
	var w: RefCounted = DataParts.new(k)
	var d: RandomNumberGenerator = st.dice(CORE)
	k.bar(Kit.S.CYL, Vector3(CORE.x, -900.0, CORE.z), Vector3(CORE.x, 1500.0, CORE.z), 58.0, 58.0, Kit.M.GLOW, {"tint": DataParts.LIT, "b": Vector4(0.10, 0.0, 0.0, 0.0)})
	for i in 40:
		var turn: float = TAU * (float(i) + d.randf_range(-0.2, 0.2)) / 40.0
		var lit: float = [0.06, 0.26, 0.11, 0.50, 0.08, 0.34, 0.15, 1.7, 0.10, 0.20][i % 10]
		var was: Vector3 = Vector3.ZERO
		for j in 17:
			var y: float = lerpf(-900.0, 1500.0, float(j) / 16.0)
			var t: float = turn + y * 0.00085
			var at_ := Vector3(CORE.x + _core_r(y) * cos(t), y, CORE.z + _core_r(y) * sin(t))
			if j > 0:
				k.bar(Kit.S.CYL, was, at_, 6.4, 6.4, Kit.M.GLOW, {"tint": DataParts.LIT, "r": 0.0, "takes": false, "b": Vector4(lit, 0.0, 0.0, 0.0)})
			was = at_
	for y in HOOPS:
		var r: float = _core_r(y) + 20.0
		k.put(Kit.S.TUBE, Vector3(CORE.x, y, CORE.z), Vector3(r, 17.0, r), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.4, {"a": Vector4(12.0, 0.0, 0.0, 0.0)}))
		k.put(Kit.S.TUBE, Vector3(CORE.x, y - 22.0, CORE.z), Vector3(r - 5.0, 4.0, r - 5.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.4, {"a": Vector4(8.0, 0.0, 0.0, 0.0)}))
		for side in [-1.0, 1.0]:
			k.block(Vector3(CORE.x + minf(float(side) * r, float(side) * 140.0), y - 7.0, CORE.z - 9.0), Vector3(CORE.x + maxf(float(side) * r, float(side) * 140.0), y + 7.0, CORE.z + 9.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.2))
	for side in [-1.0, 1.0]:
		var x: float = CORE.x + 140.0 * float(side)
		k.block(Vector3(x - 7.0, -900.0, CORE.z - 10.0), Vector3(x + 7.0, 1500.0, CORE.z + 10.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.0))

# 테에서 층의 케이블 받침으로 늘어진 가지
func _core_cables() -> void:
	var w: RefCounted = DataParts.new(k)
	var d: RandomNumberGenerator = st.dice(CORE + Vector3(3.0, 0.0, 0.0))
	for t in 4:
		var y: float = HOOPS[t]
		var to: float = LEVELS[4 - t] - RACK - 24.0
		for side in [-1.0, 1.0]:
			for i in 6:
				var a: float = float(side) * lerpf(0.16, 1.30, (float(i) + d.randf_range(0.1, 0.9)) / 6.0)
				var b: Vector3 = _rim(a, 62.0, to)
				var dir: Vector3 = Vector3(b.x - CORE.x, 0.0, b.z - CORE.z).normalized()
				var from: Vector3 = Vector3(CORE.x, y + d.randf_range(-12.0, 12.0), CORE.z) + dir * (_core_r(y) + 20.0)
				var drop: float = d.randf_range(110.0, 220.0)
				var r: float = d.randf_range(2.8, 4.8)
				var tint: Color = Color(0.225, 0.252, 0.316) * d.randf_range(0.4, 1.1)
				var was: Vector3 = from
				for j in range(1, 13):
					var f: float = float(j) / 12.0
					var at_: Vector3 = from.lerp(b, f) + Vector3(0.0, 4.0 * drop * f * (1.0 - f), 0.0)
					k.bar(Kit.S.CYL, was, at_, r, r, Kit.M.PLAIN, w.flat(tint, {"takes": false}))
					was = at_

func _bridge() -> void:
	var w: RefCounted = DataParts.new(k)
	var x0: float = -700.0
	var x1: float = 2200.0
	var z0: float = -50.0
	var z1: float = 50.0
	k.block(Vector3(x0, SPAN, z0), Vector3(x1, SPAN + 7.0, z1), Kit.M.TILE, {"tint": Color(0.168, 0.190, 0.242), "b": Vector4(75.0, 100.0, 0.5, -0.5), "r": 0.0, "takes": true, "seed": 71})
	k.block(Vector3(x0, SPAN - 1.0, z1 - 2.0), Vector3(x1, SPAN + 13.0, z1 + 5.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 3.4))
	for z in [z0 + 5.0, z1 - 5.0]:
		k.put(Kit.S.TRUSS, Vector3((x0 + x1) * 0.5, SPAN + 38.0, float(z)), Vector3((x1 - x0) * 0.5, 27.0, 4.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 2.2, {"a": Vector4(94.0, 4.2, 2.6, 1.0)}))
	for x in range(int(x0) + 41, int(x1), 94):
		k.block(Vector3(float(x) - 3.0, SPAN + 8.0, z0 + 6.0), Vector3(float(x) + 3.0, SPAN + 14.0, z1 - 6.0), Kit.M.PLAIN, w.flat(DataParts.CAB * 1.6))
	p.railing(x0, x1, SPAN, z0 + 3.0, 74.0, 141.0, DataParts.CAB * 2.6, 2.6)

# ── 4막. 갱도 ────────────────────────────────────────────
# 저장고를 나와 선로가 놓인 갱도를 달린다. 등은 모두 꺼졌고, 빛은 뒤에서 따라오는 선로차의 전조등 둘뿐이다.
# 벽과 천장은 콘크리트로 둥글게 두르고 쇠 버팀테가 고르지 않은 사이로 받친다. 전선은 왼쪽 벽을, 물을 빼는 관은 오른쪽 벽을 버팀테에 걸려 지난다.

const FLOOD := Color(1.0, 0.982, 0.920)
const ASH := Color(0.300, 0.298, 0.292)
const IRONS := Color(0.112, 0.112, 0.112)
const MID: float = 956.0         # 갱도의 가운데
const BED: float = 646.0         # 갱도의 바닥
const SPRING: float = 330.0      # 둥근 천장이 시작되는 높이
const BORE: float = 300.0
const CAR_Z: float = -2300.0     # 따라오는 선로차의 앞면

func _tunnel() -> void:
	_as("bore", _shell)
	_as("bore", _ribs)
	_as("bore", _tunnel_lines)
	_as("bore", _rails)
	_as("bore", _chaser)
	feet = Vector3(962.0, BED + 7.0, 10.0)
	size_ = 3.62 * 226.0 / TALL
	look = 164.0
	head_turn = -10.0
	body_mid = feet + Vector3(0.0, -108.0, 0.0)
	body_half = Vector3(84.0, 124.0, 104.0)
	_as("who", _runner)
	for side in [-1.0, 1.0]:
		k.rect_light(Vector3(MID + 112.0 * float(side), 470.0, CAR_Z + 40.0), Vector3(44.0, 0.0, 0.0), Vector3(0.0, 44.0, 0.0), Vector3(0.0, 0.03, 1.0).normalized(), FLOOD, 260.0, 16.0, 40.0, G.LAMP)
	st.skylight(-600.0, 2600.0, 60.0, 0.022, {"group": G.SKY, "col": Color(0.95, 0.97, 1.0)})
	k.ball_light(Vector3(1230.0, 260.0, -860.0), 60.0, FLOOD, 420.0, G.RIM)
	k.ball_light(Vector3(690.0, 250.0, -860.0), 60.0, FLOOD, 460.0, G.RIM)
	s.moonlight(Vector3(962.0, 540.0, 0.0), Vector3(-0.50, -0.55, 0.67), 0.07, G.RIM, FLOOD)

func _shell() -> void:
	var skin: Dictionary = {"tint": ASH * 0.8, "b": Vector4(330.0, 0.0, 0.8, 0.6), "wear": 0.6, "r": 0.0, "seed": 5, "takes": true}
	var z0: float = -3200.0
	var z1: float = 1150.0
	var mid: float = (z0 + z1) * 0.5
	var half: float = (z1 - z0) * 0.5
	k.put(Kit.S.ARCH, Vector3(MID, SPRING - (BORE + 30.0) * 0.5, mid), Vector3(BORE + 30.0, (BORE + 30.0) * 0.5, half), Kit.M.CONCRETE, skin.merged({"a": Vector4(30.0, BORE + 30.0, 0.0, 0.0)}, true))
	for side in [-1.0, 1.0]:
		var a: float = MID + BORE * float(side)
		var b: float = MID + (BORE + 30.0) * float(side)
		k.block(Vector3(minf(a, b), SPRING, z0), Vector3(maxf(a, b), BED + 40.0, z1), Kit.M.CONCRETE, skin)
	k.block(Vector3(MID - BORE, BED + 8.0, z0), Vector3(MID + BORE, BED + 40.0, z1), Kit.M.GRAVEL, {"tint": ASH * 0.55, "r": 0.0, "wear": 0.8, "takes": true})
	k.block(Vector3(MID - BORE, BED - 30.0, z0), Vector3(MID - BORE + 58.0, BED + 9.0, z1), Kit.M.CONCRETE, skin.merged({"tint": ASH * 0.7, "r": 2.0}, true))      # 왼쪽의 턱. 사람이 비켜서는 길이다
	k.block(Vector3(MID - BORE, 0.0, z0 - 20.0), Vector3(MID + BORE, BED, z0), Kit.M.PLAIN, {"tint": Color(0.01, 0.01, 0.01), "r": 0.0})

func _ribs() -> void:
	var steel: Dictionary = {"tint": IRONS * 1.1, "wear": 0.3, "r": 0.8, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	for z in [880.0, 560.0, 262.0, -52.0, -330.0, -640.0, -930.0, -1240.0, -1560.0, -1890.0, -2220.0, -2600.0]:
		for e in [[BORE, 20.0, 4.0], [BORE - 18.0, 6.0, 17.0]]:      # 복부판과 안쪽 플랜지
			var r: float = float(e[0])
			k.put(Kit.S.ARCH, Vector3(MID, SPRING - r * 0.5, float(z)), Vector3(r, r * 0.5, float(e[2])), Kit.M.IRON, steel.merged({"a": Vector4(float(e[1]), r, 0.0, 0.0)}, true))
			for side in [-1.0, 1.0]:
				var a: float = MID + r * float(side)
				var b: float = MID + (r - float(e[1])) * float(side)
				k.block(Vector3(minf(a, b), SPRING, float(z) - float(e[2])), Vector3(maxf(a, b), BED + 8.0, float(z) + float(e[2])), Kit.M.IRON, steel)
		for side in [-1.0, 1.0]:      # 이음판과 볼트
			var x: float = MID + (BORE - 14.0) * float(side)
			k.block(Vector3(x - 15.0, SPRING - 26.0, float(z) + 3.0), Vector3(x + 15.0, SPRING + 26.0, float(z) + 8.0), Kit.M.IRON, steel)
			for y in [-16.0, 16.0]:
				k.put(Kit.S.BALL, Vector3(x, SPRING + float(y), float(z) + 9.0), Vector3(5.0, 5.0, 4.0), Kit.M.STEEL, {"tint": Color(0.17, 0.17, 0.17)})
			k.block(Vector3(MID + (BORE - 34.0) * float(side) - 16.0, BED + 2.0, float(z) - 24.0), Vector3(MID + (BORE - 34.0) * float(side) + 16.0, BED + 9.0, float(z) + 24.0), Kit.M.IRON, steel)
	for t in [38.0, 90.0, 142.0]:      # 버팀테를 서로 잡아 주는 긴 봉
		var at_ := Vector3(MID + (BORE - 9.0) * cos(deg_to_rad(float(t))), SPRING - (BORE - 9.0) * sin(deg_to_rad(float(t))), 0.0)
		k.bar(Kit.S.CYL, at_ + Vector3(0.0, 0.0, -2600.0), at_ + Vector3(0.0, 0.0, 900.0), 4.0, 4.0, Kit.M.IRON, steel)

func _tunnel_lines() -> void:
	var at_z: Array = [1150.0, 880.0, 560.0, 262.0, -52.0, -330.0, -640.0, -930.0, -1240.0, -1560.0, -1890.0, -2220.0]
	var drops: Array = [34.0, 26.0, 40.0, 22.0, 31.0, 38.0, 24.0, 33.0, 28.0, 36.0, 30.0]
	for i in at_z.size() - 1:
		var z0: float = float(at_z[i])
		var z1: float = float(at_z[i + 1])
		for j in 3:
			var y: float = 356.0 + 21.0 * float(j)
			p.sag(Vector3(MID - BORE + 32.0, y, z0), Vector3(MID - BORE + 32.0, y, z1), float(drops[(i + j * 3) % drops.size()]) * (1.0 - 0.18 * float(j)), 5.6 - 0.8 * float(j), Color(0.034, 0.034, 0.035))
		k.block(Vector3(MID - BORE + 16.0, 346.0, z1 - 4.0), Vector3(MID - BORE + 40.0, 410.0, z1 + 4.0), Kit.M.IRON, _paint(IRONS, 0.7))
	var x: float = MID + BORE - 46.0
	k.bar(Kit.S.CYL, Vector3(x, 398.0, -2600.0), Vector3(x, 398.0, 1150.0), 25.0, 25.0, Kit.M.IRON, {"tint": Color(0.190, 0.188, 0.184), "wear": 0.7, "b": Vector4(0.8, 0.0, 0.0, 1.0), "seed": 9})
	for z in [1010.0, 420.0, 130.0, -470.0, -1080.0, -1700.0]:
		for d in [-7.0, 7.0]:
			k.put(Kit.S.CYL, Vector3(x, 398.0, float(z) + float(d)), Vector3(35.0, 5.0, 35.0), Kit.M.IRON, {"rot": Vector3(90.0, 0.0, 0.0), "tint": IRONS * 1.2, "wear": 0.7, "r": 1.0})
	for z in at_z.slice(1):
		k.block(Vector3(x - 30.0, 424.0, float(z) - 6.0), Vector3(MID + BORE - 16.0, 431.0, float(z) + 6.0), Kit.M.IRON, _paint(IRONS, 0.7))
	for z in [700.0, -200.0, -1090.0]:      # 꺼진 등
		k.block(Vector3(MID - 30.0, SPRING - BORE - 2.0, float(z) - 60.0), Vector3(MID + 30.0, SPRING - BORE + 16.0, float(z) + 60.0), Kit.M.IRON, _paint(IRONS * 0.9, 0.6))
		k.block(Vector3(MID - 20.0, SPRING - BORE + 14.0, float(z) - 50.0), Vector3(MID + 20.0, SPRING - BORE + 24.0, float(z) + 50.0), Kit.M.PLAIN, {"tint": Color(0.10, 0.10, 0.10), "r": 5.0, "b": Vector4(0.0, 0.7, 0.0, 0.0)})

func _rails() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(MID, BED, 4.0))
	var z: float = 1120.0
	while z > -2900.0:      # 침목
		var tilt: float = d.randf_range(-1.6, 1.6)
		var wide: float = d.randf_range(126.0, 138.0)
		k.put(Kit.S.BOX, Vector3(MID + d.randf_range(-4.0, 4.0), BED + 6.0, z), Vector3(wide, 7.0, 13.0), Kit.M.WOOD, {"rot": Vector3(0.0, tilt, 0.0), "tint": Color(0.110, 0.104, 0.098) * d.randf_range(0.7, 1.1), "wear": 0.8, "r": 1.4, "seed": d.randi() % 90})
		for side in [-1.0, 1.0]:
			k.block(Vector3(MID + 72.0 * float(side) - 15.0, BED - 3.0, z - 8.0), Vector3(MID + 72.0 * float(side) + 15.0, BED + 1.0, z + 8.0), Kit.M.IRON, _paint(IRONS, 0.8))
		z -= d.randf_range(66.0, 78.0)
	for side in [-1.0, 1.0]:
		var x: float = MID + 72.0 * float(side)
		k.block(Vector3(x - 11.0, BED - 5.0, -2900.0), Vector3(x + 11.0, BED - 2.0, 1150.0), Kit.M.IRON, _paint(IRONS * 0.9, 0.8))
		k.block(Vector3(x - 2.4, BED - 17.0, -2900.0), Vector3(x + 2.4, BED - 4.0, 1150.0), Kit.M.IRON, _paint(IRONS * 0.8, 0.8))
		k.block(Vector3(x - 5.6, BED - 22.0, -2900.0), Vector3(x + 5.6, BED - 15.0, 1150.0), Kit.M.STEEL, {"tint": Color(0.42, 0.42, 0.41), "wear": 0.3, "r": 1.6})

# 따라오는 선로차. 전조등 뒤로 몸이 검게 보인다
func _chaser() -> void:
	var dark: Dictionary = _paint(Color(0.030, 0.030, 0.031), 0.4)
	k.block(Vector3(MID - 172.0, 392.0, CAR_Z - 500.0), Vector3(MID + 172.0, 590.0, CAR_Z), Kit.M.PAINT, dark)
	k.block(Vector3(MID - 146.0, 236.0, CAR_Z - 460.0), Vector3(MID + 146.0, 396.0, CAR_Z - 60.0), Kit.M.PAINT, dark)
	k.block(Vector3(MID - 160.0, 590.0, CAR_Z - 14.0), Vector3(MID + 160.0, 618.0, CAR_Z + 6.0), Kit.M.PAINT, dark)
	for side in [-1.0, 1.0]:
		var at_ := Vector3(MID + 112.0 * float(side), 470.0, CAR_Z)
		k.put(Kit.S.CYL, at_ + Vector3(0.0, 0.0, 10.0), Vector3(62.0, 14.0, 62.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.05, 0.05, 0.05), "wear": 0.4})
		k.put(Kit.S.CYL, at_ + Vector3(0.0, 0.0, 25.0), Vector3(50.0, 3.0, 50.0), Kit.M.GLOW, {"rot": Vector3(90.0, 0.0, 0.0), "tint": FLOOD, "b": Vector4(9.0, 0.0, 0.0, 0.0)})

# 이쪽으로 달려오는 요원. 오른쪽 무릎을 들고 왼발로 바닥을 민다. 팔은 다리와 반대로 흔들고 총은 오른손에 쥐었다
func _runner() -> void:
	_body(1.7)
	var bends: Array = [1.66, 0.38]      # 오른다리, 왼다리
	var leans: Array = [-27.0, 30.0]
	var soles: Array = [14.0, 50.0]
	var low: float = 0.0
	var legs: Array = []
	for i in 2:
		var side: float = 1.0 if i == 0 else -1.0
		var b: float = float(bends[i])
		var turn: Basis = _lean(float(leans[i]), 3.0 * side, 4.0 * side)
		var thigh := Vector3(0.0, 0.2, 2.35 * side)
		var knee: Vector3 = thigh + turn * Vector3(12.4 * sin(b * 0.5), 12.4 * LEG_TALL * cos(b * 0.5), 0.0)
		var ankle: Vector3 = knee + turn * Vector3(-11.4 * sin(b * 0.5), 11.4 * LEG_TALL * cos(b * 0.5), 0.0)
		var foot: Basis = _lean(float(soles[i]), 0.0, 5.0 * side)
		legs.append([knee, turn, b, ankle, foot, side < 0.0])
		low = maxf(low, maxf((ankle + foot * Vector3(6.0, 2.45, 0.0)).y, (ankle + foot * Vector3(-3.6, 2.45, 0.0)).y))
	var hip := Vector3(0.0, -low, 0.0)
	for e in legs:
		_part("LEG", hip + (e[0] as Vector3), e[1], Vector3(-6.4, -16.6, -4.4), Vector3(6.4, 11.0, 5.0), float(e[2]), bool(e[5]))
		_part("BOOT", hip + (e[3] as Vector3), e[4], Vector3(-4.2, -7.0, -3.4), Vector3(6.4, 2.6, 3.4), 0.0, bool(e[5]))
	var trunk: Basis = _lean(15.0, 0.0, 7.0)
	_part("TORSO", hip, trunk, Vector3(-6.4, -19.6, -6.2), Vector3(6.2, 4.4, 6.2))
	_part("BELT", hip, _lean(8.0, 0.0, -4.0), Vector3(-6.2, -6.6, -6.4), Vector3(6.2, 3.8, 6.6))
	_part("PACK", hip + trunk * Vector3(-0.35, 0.0, 0.0), trunk, Vector3(-8.0, -15.6, -5.4), Vector3(-1.6, -4.4, 5.8))
	_part("COWL", hip, trunk, Vector3(-7.4, -19.4, -7.6), Vector3(7.4, -9.4, 7.6))
	_part("TAIL", hip + Vector3(-4.7, 5.0, -0.4), _lean(34.0) * Basis(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0)), Vector3(-4.4, -8.0, -2.4), Vector3(4.4, 10.2, 2.4))
	_part("HEAD", hip + trunk * Vector3(0.45, -17.0, 0.0), _lean(5.0, 0.0, -head_turn), Vector3(-7.0, -13.0, -5.6), Vector3(6.6, 3.8, 5.6))
	for left in [false, true]:
		var side: float = -1.0 if left else 1.0
		var b: float = 1.40
		var arm: Basis = _lean(-60.0 if left else 8.0, 9.0 * side, -10.0 * side)
		var shoulder: Vector3 = hip + trunk * Vector3(-0.2, -14.2, 5.9 * side)
		var elbow: Vector3 = shoulder + arm * Vector3(-7.8 * sin(b * 0.5), 7.8 * cos(b * 0.5), 0.0)
		var wrist: Vector3 = elbow + arm * Vector3(7.4 * sin(b * 0.5), 7.4 * cos(b * 0.5), 0.0)
		var fore: float = (-60.0 if left else 8.0) - 40.0      # 아래팔이 선 각도
		_part("PAULDRON", shoulder, _lean(-24.0 if left else 20.0, 11.0 * side, -12.0 * side), Vector3(-4.0, -4.2, -4.0), Vector3(4.0, 5.2, 4.4), 0.0, left)
		_part("SLEEVE", elbow, arm, Vector3(-6.0, -11.0, -3.6), Vector3(6.6, 9.4, 3.6), -b, left)
		_part("HAND", wrist, _lean(fore, 0.0, -8.0 * side), Vector3(-3.6, -4.4, -3.2), Vector3(4.6, 5.4, 3.4), 0.5 if left else 0.0, left)
		if not left:
			_part("GUN", wrist + Vector3(0.6, 0.3, 0.2), _lean(-76.0, 3.0, -9.0), Vector3(-9.4, -5.8, -2.0), Vector3(16.6, 6.0, 2.0))

# ── 5막. 마주 선 방 ─────────────────────────────────────────
# 쇠판을 겹쳐 댄 큰 방이다. 천장에서 줄로 내린 갓등 둘 가운데 하나만 켜져 있고 그 밑에 요원이 섰다. 꺼진 등 밑에는 라이벌이 이쪽을 보고 서 있다.
# 빛은 켜진 등 하나에서만 온다. 색이 있는 빛은 두 사람의 얼굴가리개뿐이다(요원의 청록, 라이벌의 보라).

const CORE_WHITE := Color(0.91, 0.925, 1.0)
const COLD := Color(0.150, 0.156, 0.186)
const FAR_WALL: float = -470.0
const STAGE: float = 636.0

func _face_off() -> void:
	_as("wall", _cold_wall)
	_as("floor", _cold_floor)
	_as("lamps", _two_lamps)
	if who == 2:
		_person(Vector3(1148.0, STAGE, 0.0), 212.0, 116.0, 4.0)
	else:
		_person(Vector3(792.0, STAGE, 0.0), 212.0, -62.0, -6.0)
	st.skylight(-1200.0, 3000.0, -200.0, 0.085, {"group": G.SKY, "col": Color(0.80, 0.86, 1.0)})
	k.ball_light(Vector3(960.0, 300.0, -190.0), 40.0, CORE_WHITE, 32.0, G.RIM)      # 켜진 등에서 라이벌의 옆모습에 닿는 만큼

func _cold_wall() -> void:
	var y0: float = -420.0
	var steel: Dictionary = {"tint": COLD, "wear": 0.34, "r": 2.2, "b": Vector4(0.55, 0.0, 0.0, 0.0), "takes": true}
	k.block(Vector3(-1500.0, y0, FAR_WALL - 60.0), Vector3(3300.0, STAGE + 6.0, FAR_WALL - 12.0), Kit.M.PLAIN, {"tint": COLD * 0.18, "r": 0.0})
	# 겹쳐 댄 쇠판. 줄마다 이음매의 자리가 어긋나고 너비도 고르지 않다
	var d: RandomNumberGenerator = st.dice(Vector3(5.0, 1.0, 9.0))
	var rows: Array = [[-420.0, -96.0], [-90.0, 148.0], [154.0, 402.0], [408.0, 566.0]]
	for i in rows.size():
		var x: float = -1500.0 + d.randf_range(0.0, 260.0)
		while x < 3300.0:
			var w: float = d.randf_range(250.0, 520.0)
			var out: float = d.randf_range(-4.0, 5.0)
			var tone: float = d.randf_range(0.84, 1.14)
			k.block(Vector3(x, float(rows[i][0]), FAR_WALL - 16.0), Vector3(x + w - 6.0, float(rows[i][1]), FAR_WALL + out), Kit.M.PAINT, steel.merged({"tint": COLD * tone, "seed": d.randi() % 90}, true))
			for bx in [18.0, w - 24.0]:      # 모서리마다 박은 볼트
				for by in [float(rows[i][0]) + 18.0, float(rows[i][1]) - 18.0]:
					st.disc(Vector3(x + float(bx), float(by), FAR_WALL + out + 1.0), 5.0, 2.0, Kit.M.STEEL, {"tint": Color(0.13, 0.135, 0.15), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
			x += w
	k.block(Vector3(-1500.0, 572.0, FAR_WALL - 16.0), Vector3(3300.0, STAGE + 4.0, FAR_WALL + 26.0), Kit.M.PAINT, steel.merged({"tint": COLD * 0.62}, true))      # 밑단
	# 벽 앞으로 나온 쇠기둥. 천장의 보를 받는다
	for x in [-560.0, 214.0, 1010.0, 1790.0]:
		for e in [[-46.0, 46.0, 4.0, 16.0], [-9.0, 9.0, 16.0, 74.0], [-46.0, 46.0, 74.0, 86.0]]:
			k.block(Vector3(float(x) + float(e[0]), y0, FAR_WALL + float(e[2])), Vector3(float(x) + float(e[1]), STAGE + 4.0, FAR_WALL + float(e[3])), Kit.M.PAINT, steel.merged({"tint": COLD * 0.74, "seed": 3}, true))
		k.block(Vector3(float(x) - 60.0, STAGE - 14.0, FAR_WALL), Vector3(float(x) + 60.0, STAGE + 4.0, FAR_WALL + 100.0), Kit.M.PAINT, steel.merged({"tint": COLD * 0.60}, true))
	for e in [[-60.0, 7.0], [-42.0, 5.0]]:      # 기둥에 걸려 지나는 전선관
		k.bar(Kit.S.CYL, Vector3(-1500.0, float(e[0]), FAR_WALL + 94.0), Vector3(3300.0, float(e[0]), FAR_WALL + 94.0), float(e[1]), float(e[1]), Kit.M.GALV, _paint(Color(0.12, 0.125, 0.14), 0.4))

func _cold_floor() -> void:
	k.block(Vector3(-1500.0, STAGE + 4.0, FAR_WALL - 60.0), Vector3(3300.0, STAGE + 30.0, 1150.0), Kit.M.TILE, {"tint": Color(0.150, 0.156, 0.178), "b": Vector4(351.0, 351.0, 0.42, -0.5), "r": 0.0, "takes": true, "seed": 17})
	for e in [[560.0, -160.0, 150.0, 60.0], [1010.0, 60.0, 190.0, 80.0], [1330.0, -220.0, 160.0, 70.0]]:      # 닳은 자리
		k.mark(Kit.K.SCUFF, Vector3(float(e[0]), STAGE + 4.0, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.05, 0.052, 0.060), 0.5, Vector4(9.0, 0.0, 0.0, 0.0))

func _two_lamps() -> void:
	var look_: Dictionary = {"group": G.LAMP, "col": CORE_WHITE, "tint": Color(0.230, 0.240, 0.290), "shine": 3.2, "inner": 30.0, "outer": 46.0}
	st.shade_lamp(Vector3(792.0, 200.0, 0.0), 40.0, 430.0, 700.0, look_)
	st.shade_lamp(Vector3(1148.0, 193.0, 0.0), 40.0, 0.0, 700.0, look_)
