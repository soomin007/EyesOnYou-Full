extends "res://tools/bake/Carve.gd"

# 중앙 배선실의 천장에 달린 정비용 팔. 사일로의 덮개와 배관을 들던 기계이고, 최종 보스가 그것을 빼앗아 쓴다.
# 본받은 실물은 원자력 시설의 차폐실에서 쓰는 천장 매니퓰레이터다. 레일을 타는 대차, 서로 속으로 들어가는 네모난 기둥 셋,
# 큰 축통으로 이은 어깨와 팔꿈치, 갈아 끼우는 집게로 이루어지고, 기둥의 겉에 전선 다발이 마디마다 물려 있다.
# 케이블을 걷어 내면 낡은 기계로 보여야 하므로 몸은 시설의 녹회색 칠이고, 옛 VEIL 의 것은 검은 케이블과 이음매로 새는 빛뿐이다.
# 빛은 흰빛으로 찍고 게임이 물들인다(CraneArm). 부러지면 그 빛만 꺼져서 남의 몸이었다는 것이 보인다.
#
# 팔의 마디는 저마다 앞면 한 장이고, 게임이 그 윤곽을 앞뒤로 늘여 두께를 만든다(crane.py 가 윤곽을 셈한다). 위팔과 아래팔과 갈고리의 옆면은
# 위 끝에서 아래 끝까지 펼쳐 한 장으로 찍고(skin), 얇은 판의 옆면은 되풀이되는 띠(wall_dark)를 두른다. 기둥과 집게의 몸통은 상자라 면마다 찍는다.
# 마디의 원점은 위쪽 관절이고 아래로 늘어뜨린 자세로 짓는다.

const UPPER: float = 128.0                          # 어깨에서 팔꿈치까지
const FORE: float = 150.0                           # 팔꿈치에서 손목까지
const TUBES: Array[Vector3] = [Vector3(54.0, 132.0, 50.0), Vector3(43.0, 118.0, 40.0), Vector3(33.0, 118.0, 31.0)]
const PALM := Vector3(110.0, 27.0, 52.0)            # 집게의 몸통. 원점(집게 밑면의 가운데)에서 위로 64 까지다
const WRIST: float = -84.0                          # 손목의 축이 놓인 높이

const SAGE := Color(0.215, 0.246, 0.200)            # 시설의 칠
const GUNMETAL := Color(0.066, 0.070, 0.077)
const CORDS := Color(0.030, 0.031, 0.037)           # 옛 VEIL 의 케이블
const BRIGHT := Color(0.46, 0.46, 0.47)             # 닳아서 빛나는 쇠
const STRIPE := Color(0.50, 0.255, 0.018)           # 바랜 노랑. 움직이는 기계라는 표시다

func _paint(lo: Vector3, hi: Vector3, tint: Color = SAGE, r: float = 1.6, wear: float = 0.30, o: Dictionary = {}) -> void:
	var e: Dictionary = {"tint": tint, "wear": wear, "r": r, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": int(absf(lo.x * 7.0 + lo.y * 3.0 + hi.z * 5.0)) % 97}
	e.merge(o, true)
	_put(RBOX, (lo + hi) * 0.5, (hi - lo).abs() * 0.5, Kit.M.PAINT, e)

# 두 점을 잇는 납작한 판. w 는 화면에서의 반너비, d 는 앞뒤의 반두께다
func _slat(a: Vector3, b: Vector3, w: float, d: float, tint: Color = SAGE, r: float = 1.2, wear: float = 0.30) -> void:
	k.bar(RBOX, _to(a), _to(b), w, d, Kit.M.PAINT, {"tint": tint, "wear": wear, "r": r, "b": Vector4(0.5, 0.0, 0.0, 0.0), "seed": int(absf(a.x * 5.0 + b.y * 3.0 + a.z)) % 91})

# 축이 z 인 둥근 통
func _drum(at: Vector3, r: float, half: float, tint: Color = SAGE, round_: float = 2.0, wear: float = 0.30, o: Dictionary = {}) -> void:
	var e: Dictionary = {"tint": tint, "wear": wear, "r": round_, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": int(absf(at.x * 3.0 + at.y * 7.0 + r)) % 97}
	e.merge(o, true)
	_put(RCYL, at, Vector3(r, half, r), Kit.M.PAINT, e, Vector3(90.0, 0.0, 0.0))

func _ringed(at: Vector3, r: float, fat: float, tint: Color = GUNMETAL, mat: int = Kit.M.PAINT) -> void:
	_put(TORUS, at, Vector3(r, r, fat), mat, {"tint": tint, "wear": 0.24, "a": Vector4(fat, 0.0, 0.0, 0.0), "b": Vector4(0.4, 0.0, 0.0, 0.0)})

# 둥글게 박은 볼트
func _bolts(at: Vector3, r: float, n: int, size: float, off: float = 0.0) -> void:
	for i in n:
		var a: float = TAU * (float(i) + off) / float(n)
		_peg(at + Vector3(cos(a) * r, sin(a) * r, 0.0), size, 1.1, Kit.M.PAINT, {"tint": GUNMETAL * 2.3, "wear": 0.34, "r": 0.4})

# 매끈하게 휘는 케이블. 점들을 지나는 곡선으로 잇는다
func _cable(pts: Array, r: float, tint: Color = CORDS) -> void:
	var o: Dictionary = {"tint": tint, "r": 0.2}
	var was: Vector3 = pts[0]
	for i in range(1, pts.size()):
		var a: Vector3 = pts[maxi(i - 2, 0)]
		var b: Vector3 = pts[i - 1]
		var c: Vector3 = pts[i]
		var d: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		for j in range(1, 9):
			var now: Vector3 = b.cubic_interpolate(c, a, d, float(j) / 8.0)
			k.bar(Kit.S.CYL, _to(was), _to(now), r, r, Kit.M.RUBBER, o)
			_put(Kit.S.BALL, now, Vector3(r, r, r), Kit.M.RUBBER, o)
			was = now

# 몸을 감은 케이블 한 바퀴. 보이는 앞쪽 반만 짓는다. hw 와 hz 는 감긴 몸의 반너비와 반두께, dive 는 감기며 내려가는 거리다
func _wrap(y: float, dive: float, hw: float, hz: float, r: float) -> void:
	_cable([Vector3(-hw - r * 0.7, y, -hz * 0.5), Vector3(-hw - r * 0.4, y + dive * 0.10, hz * 0.55), Vector3(-hw * 0.62, y + dive * 0.30, hz + r * 0.80), Vector3(0.0, y + dive * 0.52, hz + r),
		Vector3(hw * 0.62, y + dive * 0.74, hz + r * 0.80), Vector3(hw + r * 0.4, y + dive * 0.92, hz * 0.55), Vector3(hw + r * 0.7, y + dive, -hz * 0.5)], r)

# 이음매로 새는 빛. 틈 속에 놓인 유리이고 둘레의 쇠를 함께 비춘다
func _leak(at: Vector3, half: Vector3, tilt: float, power: float = 1.6, spill: float = 26.0) -> void:
	_glow(RBOX, at, half, power, {"r": minf(half.x, half.y) * 0.8}, Vector3(0.0, 0.0, tilt))
	k.ball_light(_to(at + Vector3(0.0, 0.0, 3.0)), 0.8, Color.WHITE, spill)

# ── 레일 ──────────────────────────────────────────────────

# 천장의 레일. 가로 128 마다 되풀이된다. side 가 front 면 앞, base 면 밑에서 본 모습이다
func rail(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var far: float = 384.0
	_iron(Vector3(-far, -13.0, -11.0), Vector3(far, -10.0, 11.0), GUNMETAL * 1.5, 0.24, 0.6)
	_iron(Vector3(-far, -11.0, -2.0), Vector3(far, 9.0, 2.0), GUNMETAL * 1.15, 0.18, 0.4)
	_iron(Vector3(-far, 8.6, -13.0), Vector3(far, 13.0, 13.0), GUNMETAL * 1.7, 0.30, 0.8)
	# 바퀴가 지나다녀 닳은 자리
	for z in [-7.4, 7.4]:
		_put(Kit.S.BOX, Vector3(0.0, 8.5, float(z)), Vector3(far, 0.35, 3.4), Kit.M.STEEL, {"tint": BRIGHT * 0.8, "wear": 0.2, "r": 0.1, "b": Vector4(-0.3, 0.0, 0.0, 0.0)})
	for i in range(-3, 4):
		var x: float = 128.0 * float(i)
		_iron(Vector3(x - 1.4, -10.4, -9.0), Vector3(x + 1.4, 9.0, 9.0), GUNMETAL * 1.4, 0.26, 0.4)
		_iron(Vector3(x + 62.6, -10.4, -9.0), Vector3(x + 65.4, 9.0, 9.0), GUNMETAL * 1.4, 0.26, 0.4)
		_iron(Vector3(x + 20.0, -6.4, 1.6), Vector3(x + 44.0, 5.4, 3.4), GUNMETAL * 1.6, 0.26, 0.5)      # 이어 붙인 판
		for dx in [24.0, 32.0, 40.0]:
			for y in [-3.4, 2.6]:
				_peg(Vector3(x + float(dx), float(y), 3.6), 1.3, 0.7)
		# 대차에 전기를 주는 가는 홈 레일
		_iron(Vector3(x - 64.0, -4.0, 5.6), Vector3(x + 64.0, -0.6, 8.0), GUNMETAL * 0.8, 0.12, 0.5)
		_peg(Vector3(x, -2.2, 8.4), 2.0, 1.0)

# 레일을 천장에 매단 받침. 원점은 레일의 윗면이고 위로 솟는다
func hang(at: Vector3) -> void:
	org = at
	for s in [-1.0, 1.0]:
		_slat(Vector3(15.0 * s, 1.0, 0.0), Vector3(7.0 * s, -70.0, -4.0), 2.6, 4.0, GUNMETAL * 1.3, 0.8, 0.22)
		_peg(Vector3(15.0 * s, -2.0, 4.2), 2.0, 1.0)
	_iron(Vector3(-20.0, -2.6, -9.0), Vector3(20.0, 1.0, 9.0), GUNMETAL * 1.5, 0.26, 0.8)
	_iron(Vector3(-12.0, -31.0, -3.0), Vector3(12.0, -27.4, 3.0), GUNMETAL * 1.2, 0.22, 0.6)

# ── 대차와 기둥 ─────────────────────────────────────────────

# 레일에 매달려 구르는 대차. 원점은 레일의 아랫면이고 바퀴는 그 위, 몸은 그 아래다
func cart(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	for s in [-1.0, 1.0]:
		# 바퀴 틀. 레일의 아래 날개를 앞에서 물고 있다
		_paint(Vector3(66.0 * s, -20.0, 14.0), Vector3(30.0 * s, 8.0, 20.0), SAGE * 0.86, 2.4, 0.32)
		for x in [39.0, 57.0]:
			_drum(Vector3(float(x) * s, -11.0, 20.6), 7.4, 2.0, GUNMETAL * 1.7, 1.0, 0.36)
			_peg(Vector3(float(x) * s, -11.0, 23.0), 2.6, 1.0, Kit.M.STEEL, {"tint": BRIGHT * 0.7})
		_paint(Vector3(70.0 * s, -8.0, 4.0), Vector3(64.0 * s, 4.0, 22.0), Color(0.040, 0.038, 0.036), 1.6, 0.10)          # 고무 완충재
	_paint(Vector3(-60.0, 4.0, -22.0), Vector3(60.0, 26.0, 20.0), SAGE * 0.94, 2.2, 0.28)
	_iron(Vector3(-62.0, 22.0, -23.0), Vector3(62.0, 28.0, 21.0), GUNMETAL * 1.5, 0.30, 1.0)
	# 구동 모터와 감속기
	_roll(Vector3(45.0, 15.0, 24.0), 8.0, 13.0, Kit.M.PAINT, {"tint": GUNMETAL * 1.5, "wear": 0.26, "r": 1.6})
	for i in 5:
		_roll(Vector3(36.0 + 4.4 * float(i), 15.0, 24.0), 8.8, 0.7, Kit.M.PAINT, {"tint": GUNMETAL * 1.2, "wear": 0.3})
	_paint(Vector3(-56.0, 8.0, 19.0), Vector3(-34.0, 20.0, 23.0), GUNMETAL * 1.4, 1.2, 0.24)
	for x in [-52.0, -38.0]:
		for y in [10.6, 17.4]:
			_peg(Vector3(float(x), float(y), 23.4), 1.2, 0.6)
	_cable([Vector3(-30.0, 28.0, 18.0), Vector3(-34.0, 12.0, 27.0), Vector3(-29.0, -4.0, 26.0), Vector3(-32.0, -24.0, 20.0)], 3.0)
	_cable([Vector3(31.0, 28.0, 18.0), Vector3(33.0, 10.0, 26.0), Vector3(28.0, -6.0, 25.0), Vector3(30.0, -24.0, 20.0)], 2.6)

# 서로 속으로 들어가는 네모난 기둥의 한 토막. 원점은 아래 끝의 가운데이고 위로 솟는다. i 는 바깥 것부터 0, 1, 2 다
func tube(i: int, side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var s: Vector3 = TUBES[i]
	var hx: float = s.x * 0.5
	var hz: float = s.z * 0.5
	var skin: Color = SAGE * [0.92, 1.06, 1.16][i]
	_paint(Vector3(-hx + 1.0, -s.y, -hz + 1.0), Vector3(hx - 1.0, -2.0, hz - 1.0), skin, 1.0, 0.26)
	# 네 모서리의 앵글과 미끄러지며 닳은 줄
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_iron(Vector3(x * hx, -s.y, z * hz), Vector3(x * (hx - 5.5), -2.0, z * (hz - 5.5)), skin * 0.84, 0.30, 0.9)
		_put(Kit.S.BOX, Vector3(x * (hx - 9.4), -s.y * 0.5, 0.0), Vector3(1.0, s.y * 0.5, hz - 0.5), Kit.M.STEEL, {"tint": BRIGHT * 0.66, "wear": 0.2, "b": Vector4(-0.3, 0.0, 0.0, 0.0)})
		_put(Kit.S.BOX, Vector3(0.0, -s.y * 0.5, x * (hz - 9.0)), Vector3(hx - 0.5, s.y * 0.5, 1.0), Kit.M.STEEL, {"tint": BRIGHT * 0.66, "wear": 0.2, "b": Vector4(-0.3, 0.0, 0.0, 0.0)})
	# 아래 끝의 깃. 안의 토막을 물고 있는 미끄럼 베어링이다
	_iron(Vector3(-hx - 2.4, -12.0, -hz - 2.4), Vector3(hx + 2.4, -1.0, hz + 2.4), GUNMETAL * 1.5, 0.30, 1.2)
	_iron(Vector3(-hx - 1.0, -15.4, -hz - 1.0), Vector3(hx + 1.0, -12.0, hz + 1.0), GUNMETAL * 1.0, 0.24, 0.6)
	for x in [-0.72, 0.0, 0.72]:
		_peg(Vector3(hx * float(x), -6.4, hz + 2.6), 1.7, 0.9)
		_put(Kit.S.CYL, Vector3(hx + 2.6, -6.4, hz * float(x)), Vector3(1.7, 0.9, 1.7), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.9, "wear": 0.3, "r": 0.3}, Vector3(0.0, 0.0, 90.0))
		_put(Kit.S.CYL, Vector3(-hx - 2.6, -6.4, hz * float(x)), Vector3(1.7, 0.9, 1.7), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.9, "wear": 0.3, "r": 0.3}, Vector3(0.0, 0.0, 90.0))
	if i == 0:
		_iron(Vector3(-14.0, -66.0, hz - 0.4), Vector3(14.0, -38.0, hz + 1.2), skin * 1.05, 0.24, 0.8)      # 점검 뚜껑
		for e in [[-11.0, -63.0], [11.0, -63.0], [-11.0, -41.0], [11.0, -41.0]]:
			_peg(Vector3(float(e[0]), float(e[1]), hz + 1.4), 1.3, 0.6)
	# 겉에 물린 전선 다발. 마디마다 조임쇠가 있고 옛 VEIL 의 굵은 케이블이 그 위로 지나간다
	if side == "front":
		var n: int = [2, 1, 1][i]
		for j in n:
			var x: float = [[-0.52, 0.50], [0.34], [-0.30]][i][j] * s.x * 0.5
			var pts: Array = []
			for q in 8:
				pts.append(Vector3(x + 1.6 * sin(float(q) * 1.9 + float(i + j) * 2.0), lerpf(-s.y - 6.0, 2.0, float(q) / 7.0), hz + 3.4))
			_cable(pts, [3.4, 3.2, 2.9][i])
			for y in ([-104.0, -76.0, -26.0] if i == 0 else [-90.0, -56.0, -26.0]):
				_iron(Vector3(x - 6.0, float(y) - 2.0, hz - 0.4), Vector3(x + 6.0, float(y) + 2.0, hz + 7.0), GUNMETAL * 1.7, 0.26, 1.0)

# ── 팔의 마디 ─────────────────────────────────────────────

# 어깨를 문 앞쪽 볼. 원점은 어깨의 축이고 기둥의 아래 끝에 붙어 있다
func yoke(at: Vector3) -> void:
	org = at
	_paint(Vector3(-19.0, -44.0, -3.0), Vector3(19.0, 0.0, 3.0), SAGE * 0.98, 2.4, 0.30)
	_drum(Vector3.ZERO, 29.0, 3.0, SAGE * 0.98, 1.6, 0.30)
	_iron(Vector3(-21.0, -47.0, -5.0), Vector3(21.0, -37.0, 5.0), GUNMETAL * 1.5, 0.30, 1.0)
	for x in [-14.0, 0.0, 14.0]:
		_peg(Vector3(float(x), -42.0, 5.4), 2.0, 1.0)
	_bolts(Vector3(0.0, 0.0, 3.4), 23.6, 10, 2.0, 0.5)
	_axle(Vector3(0.0, 0.0, 3.0), 16.0)

# 축의 머리. 겹친 원판과 가운데의 너트다
func _axle(at: Vector3, r: float) -> void:
	_drum(at + Vector3(0.0, 0.0, 1.4), r, 2.0, GUNMETAL * 1.6, 1.0, 0.32)
	_ringed(at + Vector3(0.0, 0.0, 3.4), r - 2.6, 0.9, BRIGHT * 0.6, Kit.M.STEEL)
	_drum(at + Vector3(0.0, 0.0, 4.4), r * 0.52, 2.0, GUNMETAL * 2.2, 1.0, 0.36)
	_put(Kit.S.CYL, at + Vector3(0.0, 0.0, 7.0), Vector3(r * 0.27, 1.2, r * 0.27), Kit.M.STEEL, {"tint": BRIGHT * 0.8, "r": 0.4, "b": Vector4(-0.2, 0.0, 0.0, 0.0)}, Vector3(90.0, 0.0, 0.0))

# 끝으로 갈수록 가늘어지는 들보. y0 과 y1 에서의 반너비가 w0 과 w1 이다. 두 날개와 우묵한 속판과 엇살로 이루어진다
func _beam(y0: float, y1: float, w0: float, w1: float, hz: float, ribs: Array) -> void:
	_slat(Vector3(0.0, y0, 0.0), Vector3(0.0, y1, 0.0), (w0 + w1) * 0.5 - 3.0, hz - 3.4, SAGE * 0.60, 0.8, 0.18)
	for s in [-1.0, 1.0]:
		_slat(Vector3((w0 - 3.6) * s, y0, 0.0), Vector3((w1 - 3.6) * s, y1, 0.0), 3.6, hz, SAGE, 1.4, 0.32)
	for i in ribs.size():
		var y: float = float(ribs[i])
		var w: float = lerpf(w0, w1, (y - y0) / (y1 - y0)) - 3.0
		_slat(Vector3(-w, y, 0.0), Vector3(w, y, 0.0), 2.4, hz - 0.8, SAGE * 0.92, 0.9, 0.30)
		if i > 0:
			var up: float = float(ribs[i - 1])
			var flip: float = 1.0 if i % 2 == 0 else -1.0
			_slat(Vector3(-w * flip * 0.92, up, 0.0), Vector3(w * flip * 0.92, y, 0.0), 2.0, hz - 1.8, SAGE * 0.88, 0.8, 0.28)

# 위팔. 어깨의 통과 팔꿈치의 통을 들보로 잇는다. 팔꿈치 쪽에 케이블이 감겨 들어간다
func upper(at: Vector3) -> void:
	org = at
	const HZ: float = 20.0
	_drum(Vector3.ZERO, 28.0, HZ, SAGE * 0.90, 2.6, 0.28)
	_ringed(Vector3(0.0, 0.0, HZ), 20.0, 1.4, GUNMETAL * 1.4)
	_beam(14.0, UPPER - 8.0, 23.0, 18.0, HZ - 1.0, [30.0, 58.0, 86.0])
	_drum(Vector3(0.0, UPPER, 0.0), 24.0, HZ, SAGE * 0.90, 2.4, 0.28)
	# 굽히는 힘을 내는 나사 잭
	_rod(Vector3(-5.0, 22.0, HZ - 2.0), Vector3(-5.0, 64.0, HZ - 2.0), 5.0, GUNMETAL * 1.7, Kit.M.PAINT, {"wear": 0.26, "r": 0.8})
	_rod(Vector3(-5.0, 60.0, HZ - 2.0), Vector3(-5.0, 100.0, HZ - 2.0), 2.4, BRIGHT)
	_paint(Vector3(-11.0, 96.0, HZ - 7.0), Vector3(1.0, 106.0, HZ + 3.0), GUNMETAL * 1.7, 1.4, 0.28)
	for e in [[66.0, 13.0, 3.6], [76.0, 14.0, 3.2], [88.0, 12.0, 3.8]]:
		_wrap(float(e[0]), float(e[1]), 20.0, HZ, float(e[2]))
	_cable([Vector3(25.0, 60.0, 6.0), Vector3(22.0, 40.0, 17.0), Vector3(11.0, 24.0, HZ + 3.0), Vector3(12.0, 4.0, HZ + 3.4), Vector3(4.0, -12.0, HZ + 3.0), Vector3(-6.0, -22.0, HZ - 2.0)], 3.4)
	_leak(Vector3(19.0, UPPER - 17.0, HZ - 1.0), Vector3(1.4, 6.4, 1.0), 38.0)
	_leak(Vector3(-20.6, UPPER - 14.0, HZ - 1.0), Vector3(1.2, 5.0, 1.0), -44.0)
	_leak(Vector3(14.0, 23.0, HZ + 0.4), Vector3(1.2, 4.6, 0.8), -20.0, 1.3, 18.0)

# 팔꿈치를 문 앞쪽 볼. 위팔에 붙어 아래팔의 앞을 덮는다. 원점은 팔꿈치의 축이다
func fork(at: Vector3) -> void:
	org = at
	_paint(Vector3(-15.0, -46.0, -3.0), Vector3(15.0, 0.0, 3.0), SAGE, 2.4, 0.30)
	_drum(Vector3.ZERO, 25.0, 3.0, SAGE, 1.6, 0.30)
	_iron(Vector3(-16.4, -50.0, -4.0), Vector3(16.4, -41.0, 4.4), GUNMETAL * 1.5, 0.30, 1.0)
	for x in [-10.0, 10.0]:
		_peg(Vector3(float(x), -45.6, 4.8), 1.8, 0.9)
	_bolts(Vector3(0.0, 0.0, 3.4), 20.2, 8, 1.8, 0.5)
	_axle(Vector3(0.0, 0.0, 3.0), 13.4)
	_cable([Vector3(17.0, -52.0, 1.0), Vector3(12.0, -36.0, 6.0), Vector3(13.0, -20.0, 6.4), Vector3(20.0, -8.0, 4.0), Vector3(25.0, 2.0, -3.0)], 3.2)
	_leak(Vector3(10.6, -13.0, 3.4), Vector3(1.0, 3.6, 0.8), -36.0, 1.5, 16.0)

# 아래팔. 원점은 팔꿈치이고 아래 끝이 손목이다
func fore(at: Vector3) -> void:
	org = at
	const HZ: float = 18.0
	_drum(Vector3.ZERO, 22.0, HZ, SAGE * 0.86, 2.2, 0.28)
	_beam(12.0, FORE - 8.0, 20.0, 14.0, HZ - 1.0, [30.0, 56.0, 112.0])
	# 가운데의 몸통. 손목을 돌리는 모터가 들었다
	_paint(Vector3(-20.0, 58.0, -HZ - 1.0), Vector3(20.0, 96.0, HZ + 1.6), SAGE * 1.04, 2.6, 0.30)
	_iron(Vector3(-21.4, 56.0, -HZ - 1.4), Vector3(21.4, 61.0, HZ + 2.2), GUNMETAL * 1.5, 0.30, 1.0)
	_iron(Vector3(-21.0, 93.0, -HZ - 1.4), Vector3(21.0, 98.0, HZ + 2.2), GUNMETAL * 1.5, 0.30, 1.0)
	for x in [-16.0, 16.0]:
		for y in [65.0, 89.0]:
			_peg(Vector3(float(x), float(y), HZ + 2.0), 1.5, 0.7)
	_rod(Vector3(6.0, 98.0, HZ - 3.0), Vector3(4.0, FORE - 10.0, HZ - 3.0), 2.2, BRIGHT)
	_drum(Vector3(0.0, FORE, 0.0), 17.0, HZ, SAGE * 0.92, 2.0, 0.30)
	_bolts(Vector3(0.0, FORE, HZ + 0.4), 12.6, 6, 1.6)
	_axle(Vector3(0.0, FORE, HZ), 8.6)
	for e in [[20.0, 12.0, 3.4], [31.0, 14.0, 3.0], [100.0, 11.0, 3.2], [110.0, 13.0, 3.6], [122.0, 10.0, 2.8]]:
		_wrap(float(e[0]), float(e[1]), lerpf(20.0, 15.0, float(e[0]) / FORE), HZ, float(e[2]))
	_cable([Vector3(-23.0, 40.0, 2.0), Vector3(-24.0, 56.0, 13.0), Vector3(-22.0, 78.0, HZ + 1.0), Vector3(-23.0, 96.0, 12.0), Vector3(-18.0, 108.0, 2.0)], 3.2)
	_leak(Vector3(0.0, 54.4, HZ + 0.8), Vector3(11.0, 1.1, 0.8), 0.0, 1.5, 22.0)
	_leak(Vector3(3.0, 99.6, HZ + 0.8), Vector3(9.0, 1.1, 0.8), 0.0, 1.5, 20.0)
	_leak(Vector3(-13.0, FORE - 18.0, HZ), Vector3(1.0, 4.0, 0.8), -30.0, 1.4, 14.0)

# ── 집게 ──────────────────────────────────────────────────

# 집게의 몸통. 원점은 집게 밑면의 가운데이고 윗면이 -64 다. 윗면에는 요원이 올라선다
func palm(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var y0: float = -64.0
	var y1: float = y0 + PALM.y
	var hz: float = PALM.z * 0.5
	_paint(Vector3(-54.0, y0 + 2.0, -hz + 1.0), Vector3(54.0, y1, hz - 1.0), SAGE, 2.8, 0.30)
	# 딛는 윗판. 앞 모서리에 바랜 흰 칠을 둘렀다. 밟을 수 있는 끝이라는 뜻이다
	_iron(Vector3(-55.0, y0, -hz), Vector3(55.0, y0 + 4.4, hz), GUNMETAL * 1.8, 0.30, 1.0)
	_iron(Vector3(-54.6, y0 - 0.1, hz - 3.6), Vector3(54.6, y0 + 3.4, hz + 0.3), Parts.LIP, 0.42, 0.8)
	if side == "top":
		for i in 9:
			for j in 4:
				_put(RBOX, Vector3(-44.0 + 11.0 * float(i) + 5.0 * float(j % 2), y0 - 0.2, -17.0 + 9.4 * float(j)), Vector3(3.4, 0.7, 0.9), Kit.M.PAINT, {"tint": GUNMETAL * 2.4, "wear": 0.4, "r": 0.3}, Vector3(0.0, 40.0 if (i + j) % 2 == 0 else -40.0, 0.0))
	# 두 갈고리의 축
	for s in [-1.0, 1.0]:
		_paint(Vector3(55.0 * s, y0 + 5.0, -hz), Vector3(27.0 * s, y1 + 1.0, hz + 0.6), SAGE * 1.03, 2.4, 0.32)
		_drum(Vector3(41.0 * s, y1 - 9.0, hz + 0.4), 9.6, 1.8, GUNMETAL * 1.7, 1.0, 0.34)
		_drum(Vector3(41.0 * s, y1 - 9.0, hz + 2.2), 5.0, 1.6, GUNMETAL * 2.4, 0.8, 0.36)
		_iron(Vector3(24.0 * s, y0 + 5.6, hz - 1.0), Vector3(20.4 * s, y1 - 0.6, hz + 1.8), GUNMETAL * 1.4, 0.28, 0.6)
	# 가운데의 우묵한 판과 빛이 새는 틈
	_iron(Vector3(-19.0, y0 + 7.0, hz - 1.4), Vector3(19.0, y1 - 2.4, hz + 0.2), SAGE * 0.72, 0.20, 0.8)
	_iron(Vector3(-11.6, y1 - 9.4, hz - 0.6), Vector3(11.6, y1 - 3.8, hz + 0.8), GUNMETAL * 0.6, 0.12, 0.8)
	_leak(Vector3(0.0, y1 - 6.6, hz + 0.9), Vector3(9.4, 1.3, 0.6), 0.0, 1.6, 20.0)
	if side == "front":
		k.mark(TAPE, _to(Vector3(0.0, y0 + 10.4, hz + 0.2)), Vector2(17.6, 2.6), Kit.F.WALL, STRIPE, 0.86, Vector4(7.0, 1.0, 0.3, 0.0))
		_cable([Vector3(-19.0, y0 - 6.0, 6.0), Vector3(-24.0, y0 - 1.0, hz - 6.0), Vector3(-28.0, y0 + 6.0, hz + 3.0), Vector3(-27.0, y0 + 14.0, hz + 4.0), Vector3(-30.0, y1 + 3.0, hz - 2.0)], 2.8)
		_cable([Vector3(-13.0, y0 - 6.0, 6.0), Vector3(-15.0, y0 - 0.6, hz - 4.0), Vector3(-20.0, y0 + 8.0, hz + 3.2), Vector3(-21.0, y0 + 17.0, hz + 3.4), Vector3(-15.0, y1 + 3.0, hz - 2.0)], 2.4)
	if side in ["left", "right"]:                         # 갈고리를 여닫는 모터의 점검 뚜껑과, 앞면으로 돌아 나가는 배관
		var s: float = -1.0 if side == "left" else 1.0
		_iron(Vector3(54.0 * s, y0 + 7.6, -18.0), Vector3(56.0 * s, y1 - 3.0, 8.0), SAGE * 0.86, 0.30, 0.8)
		for z in [-14.6, 4.6]:
			for y in [y0 + 10.8, y1 - 6.2]:
				_put(Kit.S.CYL, Vector3(56.2 * s, float(y), float(z)), Vector3(1.4, 0.7, 1.4), Kit.M.PAINT, {"tint": GUNMETAL * 2.0, "wear": 0.3, "r": 0.3}, Vector3(0.0, 0.0, 90.0))
		for i in 3:
			_iron(Vector3(55.6 * s, y0 + 11.4 + 3.6 * float(i), -10.0), Vector3(56.6 * s, y0 + 13.2 + 3.6 * float(i), 0.0), GUNMETAL * 0.9, 0.16, 0.4)
		_cable([Vector3(56.4 * s, y0 + 5.0, 16.0), Vector3(57.0 * s, y0 + 12.0, 15.0), Vector3(57.0 * s, y1 - 7.0, 17.0), Vector3(55.6 * s, y1 + 2.0, 20.0)], 2.2)
	if side == "base":
		_iron(Vector3(-24.0, y1 - 1.0, -hz + 6.0), Vector3(24.0, y1 + 0.8, hz - 6.0), GUNMETAL * 0.8, 0.16, 1.0)
		_leak(Vector3(0.0, y1 + 1.0, 0.0), Vector3(13.0, 0.6, 2.0), 0.0, 1.6, 30.0)

# 집게와 손목 사이의 목. 원점은 집게 밑면의 가운데다
func neck(at: Vector3) -> void:
	org = at
	_put(Kit.S.CYL, Vector3(0.0, -66.6, 0.0), Vector3(23.0, 2.8, 17.0), Kit.M.PAINT, {"tint": GUNMETAL * 1.7, "wear": 0.30, "r": 0.8})
	_put(Kit.S.CYL, Vector3(0.0, -70.4, 0.0), Vector3(18.0, 1.8, 14.0), Kit.M.STEEL, {"tint": BRIGHT * 0.7, "r": 0.5, "b": Vector4(-0.2, 0.0, 0.0, 0.0)})
	_paint(Vector3(-14.0, -92.0, -11.0), Vector3(14.0, -70.0, 11.0), SAGE * 0.92, 2.4, 0.30)
	_leak(Vector3(0.0, -72.4, 11.6), Vector3(10.0, 0.9, 0.8), 0.0, 1.5, 16.0)

# 옆의 갈고리. s 가 1 이면 오른쪽이다. 원점은 집게 밑면의 가운데이고, 오므렸을 때의 모습이다
func claw(s: float, at: Vector3) -> void:
	org = at
	const HZ: float = 18.0
	var skin: Color = SAGE * 0.96
	_drum(Vector3(41.0 * s, -46.0, 0.0), 12.6, HZ, skin, 1.8, 0.30)
	_slat(Vector3(42.0 * s, -46.0, 0.0), Vector3(45.0 * s, -22.0, 0.0), 10.0, HZ, skin, 1.8, 0.32)
	_drum(Vector3(44.6 * s, -23.0, 0.0), 10.2, HZ, skin, 1.8, 0.32)
	_paint(Vector3(54.8 * s, -24.0, -HZ), Vector3(33.0 * s, -5.0, HZ), skin, 2.6, 0.32)
	_slat(Vector3(38.0 * s, -10.6, 0.0), Vector3(23.0 * s, -8.6, 0.0), 7.4, HZ, skin, 1.8, 0.32)
	# 바닥을 짚는 닳은 쇠 이빨
	_put(RBOX, Vector3(36.0 * s, -3.4, 0.0), Vector3(17.6, 3.4, HZ + 0.8), Kit.M.STEEL, {"tint": BRIGHT * 0.50, "wear": 0.3, "r": 1.4, "b": Vector4(-0.1, 0.0, 0.0, 0.0)})
	k.bar(RBOX, _to(Vector3(27.0 * s, -4.4, 0.0)), _to(Vector3(13.6 * s, -5.6, 0.0)), 4.4, HZ + 0.4, Kit.M.STEEL, {"tint": BRIGHT * 0.56, "wear": 0.3, "r": 1.8, "b": Vector4(-0.1, 0.0, 0.0, 0.0)})
	for e in [[47.0, -14.0], [38.0, -14.0]]:
		_peg(Vector3(float(e[0]) * s, float(e[1]), HZ + 0.2), 2.2, 1.0)
	# 갈고리를 여닫는 밀대
	_rod(Vector3(30.0 * s, -42.0, HZ - 4.0), Vector3(36.0 * s, -24.0, HZ - 4.0), 2.6, BRIGHT)
	_cable([Vector3(50.0 * s, -50.0, HZ - 4.0), Vector3(53.0 * s, -38.0, HZ + 1.0), Vector3(48.0 * s, -28.0, HZ + 2.6), Vector3(40.0 * s, -21.0, HZ + 2.4), Vector3(33.0 * s, -17.0, HZ - 3.0)], 2.4)
	_leak(Vector3(38.6 * s, -34.0, HZ + 0.2), Vector3(0.9, 4.0, 0.7), 14.0 * s, 1.4, 14.0)

# 가운데 앞의 갈고리. 앞뒤로 여닫힌다. 원점은 축이고 아래로 늘어뜨린 모습이다. side 로 뒷면과 끝도 찍는다
func thumb(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	const HZ: float = 6.6
	_roll(Vector3.ZERO, 8.4, 15.0, Kit.M.PAINT, {"tint": GUNMETAL * 1.7, "wear": 0.32, "r": 1.0})
	_paint(Vector3(-13.0, 2.0, -HZ), Vector3(13.0, 30.0, HZ), SAGE * 1.02, 2.2, 0.32)
	_slat(Vector3(0.0, 26.0, 0.0), Vector3(0.0, 38.0, 0.0), 10.4, HZ - 0.4, SAGE * 1.02, 1.8, 0.32)
	_put(RBOX, Vector3(0.0, 37.0, 0.0), Vector3(9.4, 5.0, HZ + 0.6), Kit.M.STEEL, {"tint": BRIGHT * 0.54, "wear": 0.3, "r": 1.8, "b": Vector4(-0.1, 0.0, 0.0, 0.0)})
	if side == "front":
		_iron(Vector3(-7.6, 8.0, HZ - 1.0), Vector3(7.6, 24.0, HZ + 0.8), SAGE * 0.74, 0.22, 0.8)
		_leak(Vector3(0.0, 16.0, HZ + 1.0), Vector3(1.2, 5.6, 0.6), 0.0, 1.4, 14.0)
		for x in [-9.6, 9.6]:
			_peg(Vector3(float(x), 27.4, HZ + 0.2), 1.6, 0.8)
	else:
		for y in [12.0, 20.0, 28.0]:                      # 잡은 것이 미끄러지지 않게 낸 이
			_iron(Vector3(-10.0, float(y) - 1.4, -HZ - 1.0), Vector3(10.0, float(y) + 1.4, -HZ + 1.0), GUNMETAL * 1.6, 0.3, 0.5)

# ── 옆에 두르는 띠 ───────────────────────────────────────────

# 마디의 옆면을 위 끝에서 아래 끝까지 펼친 그림. 가로가 마디를 따라가고(0 이 위쪽 관절이다) 위가 앞 모서리다. 게임은 이 한 장을 앞뒤로 뒤집어
# 양쪽에 두른다(CraneArm._around). 앞면에서 몸을 감은 케이블과 띠쇠와 빛이 새는 틈은 여기서도 같은 자리를 지나서, 앞에서 옆으로 돌아가 보인다.
# 처음에는 앞뒤의 두꺼운 판 사이가 우묵한 띠 하나를 되풀이해 둘렀는데, 밝고 어두운 줄무늬만 보여서 골판지 상자 같았다
func skin(who: String, at: Vector3) -> void:
	org = at
	match who:
		"upper":
			_skin_upper()
		"fore":
			_skin_fore()
		"claw":
			_skin_claw()

# 펼친 옆면에 깔린 판. a 와 b 는 마디를 따라 잰 자리, hz 는 반두께, up 은 솟은 높이다
func _sheet(a: float, b: float, hz: float, up: float, tint: Color, r: float = 1.6, wear: float = 0.30) -> void:
	_paint(Vector3(a, -hz, -4.0), Vector3(b, hz, up), tint, r, wear)

# 두 쪽을 맞대어 볼트로 조인 통의 겉. 관절마다 있다
func _casing(a: float, b: float, bolts: Array) -> void:
	_iron(Vector3(a, -3.4, -1.0), Vector3(b, 3.4, 1.0), SAGE * 0.84, 0.30, 0.9)
	for x in bolts:
		_peg(Vector3(float(x), 0.0, 1.3), 1.7, 0.8, Kit.M.PAINT, {"tint": GUNMETAL * 2.1, "wear": 0.3})

# 앞면의 _wrap 이 감은 케이블이 옆을 지나가는 토막
func _cross(y: float, dive: float, hz: float, r: float) -> void:
	_cable([Vector3(y + dive * 0.12, -hz - 5.0, r * 0.1), Vector3(y + dive * 0.18, -hz, r * 0.62), Vector3(y + dive * 0.36, -hz * 0.45, r * 0.92), Vector3(y + dive * 0.67, hz * 0.45, r * 0.92),
		Vector3(y + dive * 0.85, hz, r * 0.62), Vector3(y + dive * 0.91, hz + 5.0, r * 0.1)], r)

func _corners(lo: Vector2, hi: Vector2, z: float, size: float = 1.4) -> void:
	for x in [lo.x, hi.x]:
		for y in [lo.y, hi.y]:
			_peg(Vector3(float(x), float(y), z), size, 0.7, Kit.M.PAINT, {"tint": GUNMETAL * 2.1, "wear": 0.3})

func _skin_upper() -> void:
	const HZ: float = 20.0
	_sheet(-70.0, 15.0, HZ, 0.0, SAGE * 0.90, 2.6, 0.28)
	_sheet(13.0, UPPER - 11.0, HZ - 0.6, -0.5, SAGE, 1.4, 0.32)
	_sheet(UPPER - 13.0, UPPER + 70.0, HZ, 0.0, SAGE * 0.90, 2.4, 0.28)
	_casing(-70.0, 10.0, [-36.0, -23.0, -10.0, 3.0])
	_casing(UPPER - 7.0, UPPER + 70.0, [UPPER, UPPER + 12.0, UPPER + 24.0, UPPER + 36.0])
	# 손잡이가 달린 점검 뚜껑과, 뒤를 따라 내려가는 배관
	_iron(Vector3(22.0, -14.0, -1.0), Vector3(54.0, 7.0, 0.9), SAGE * 1.05, 0.30, 1.0)
	_corners(Vector2(25.0, -11.0), Vector2(51.0, 4.0), 1.2)
	_rod(Vector3(33.0, -3.5, 3.2), Vector3(43.0, -3.5, 3.2), 1.1, BRIGHT * 0.8)
	for x in [33.0, 43.0]:
		_peg(Vector3(float(x), -3.5, 1.6), 1.3, 1.6, Kit.M.STEEL, {"tint": BRIGHT * 0.7})
	_rod(Vector3(14.0, 12.8, 1.6), Vector3(UPPER - 12.0, 12.8, 1.6), 2.0, GUNMETAL * 1.9, Kit.M.PAINT, {"wear": 0.26})
	for x in [19.0, 58.0, 106.0]:
		_iron(Vector3(float(x) - 1.8, 9.4, -1.0), Vector3(float(x) + 1.8, 16.2, 4.2), GUNMETAL * 1.6, 0.28, 0.8)
	for e in [[66.0, 13.0, 3.6], [76.0, 14.0, 3.2], [88.0, 12.0, 3.8]]:
		_cross(float(e[0]), float(e[1]), HZ, float(e[2]))
	_leak(Vector3(UPPER - 15.6, 0.0, 0.5), Vector3(1.2, 9.0, 0.8), 0.0, 1.5, 20.0)

func _skin_fore() -> void:
	const HZ: float = 18.0
	_sheet(-70.0, 13.0, HZ, 0.0, SAGE * 0.86, 2.2, 0.28)
	_sheet(11.0, FORE - 9.0, HZ - 0.6, -0.5, SAGE, 1.4, 0.32)
	_sheet(FORE - 11.0, FORE + 70.0, HZ, 0.0, SAGE * 0.92, 2.0, 0.30)
	_casing(-70.0, 9.0, [-28.0, -16.0, -4.0])
	_casing(FORE - 6.0, FORE + 70.0, [FORE + 1.0, FORE + 12.0, FORE + 23.0])
	# 손목을 돌리는 모터가 든 몸통과 바람구멍
	_sheet(58.0, 96.0, HZ, 0.8, SAGE * 1.04, 1.6, 0.30)
	for x in [56.0, 93.0]:
		_iron(Vector3(float(x), -HZ, -2.0), Vector3(float(x) + 5.0, HZ, 1.9), GUNMETAL * 1.5, 0.30, 1.0)
	_iron(Vector3(65.5, -10.0, 0.0), Vector3(88.5, 10.0, 1.7), SAGE * 0.86, 0.28, 0.8)
	for i in 4:
		_iron(Vector3(68.4 + 5.0 * float(i), -7.0, 1.0), Vector3(71.0 + 5.0 * float(i), 7.0, 2.5), GUNMETAL * 1.0, 0.16, 0.5)
	_corners(Vector2(64.0, -13.6), Vector2(90.0, 13.6), 1.2, 1.5)
	for e in [[20.0, 12.0, 3.4], [31.0, 14.0, 3.0], [100.0, 11.0, 3.2], [110.0, 13.0, 3.6], [122.0, 10.0, 2.8]]:
		_cross(float(e[0]), float(e[1]), HZ, float(e[2]))
	_cable([Vector3(33.0, 7.0, 0.6), Vector3(40.0, -2.0, 4.2), Vector3(56.0, -13.0, 4.8), Vector3(78.0, -16.0, 3.6), Vector3(96.0, -12.0, 4.8), Vector3(107.0, -2.0, 4.2), Vector3(113.0, 6.0, 0.6)], 3.2)
	_leak(Vector3(54.4, 0.0, 0.5), Vector3(1.1, 9.0, 0.8), 0.0, 1.5, 20.0)
	_leak(Vector3(99.6, 0.0, 0.5), Vector3(1.1, 8.0, 0.8), 0.0, 1.5, 18.0)

# 갈고리는 축의 꼭대기에서 바깥쪽으로 돌아 이빨을 지나 안쪽으로 올라온다. 자리는 crane.py 가 적어 주는 윤곽의 길이다
func _skin_claw() -> void:
	const HZ: float = 18.0
	_sheet(-20.0, 63.0, HZ, 0.0, SAGE * 0.84, 2.0, 0.32)
	_sheet(123.0, 215.0, HZ, 0.0, SAGE * 0.84, 2.0, 0.32)
	# 닳은 쇠 이빨. 모서리를 깎으면 그 반짝이는 선이 비스듬히 보일 때 점점이 끊겨 깜박인다
	_put(RBOX, Vector3(93.4, 0.0, -2.0), Vector3(31.4, HZ, 2.6), Kit.M.STEEL, {"tint": BRIGHT * 0.42, "wear": 0.16, "r": 0.3, "b": Vector4(-0.1, 0.0, 0.0, 0.0)})
	# 바깥쪽에 볼트로 박은 덧판. 길이를 따라가는 힘살을 세우면 팔이 누웠을 때 골판지의 골처럼 보인다
	_iron(Vector3(28.0, -11.0, -1.0), Vector3(58.0, 11.0, 0.8), SAGE * 0.92, 0.32, 1.4)
	_corners(Vector2(32.0, -7.4), Vector2(54.0, 7.4), 1.1, 1.7)
	_casing(-20.0, 18.0, [2.0, 12.0])
	_casing(174.0, 215.0, [180.0, 189.0])
	# 안쪽의 미끄럼막이 고무
	_iron(Vector3(131.0, -14.0, -1.0), Vector3(163.0, 14.0, 0.8), Color(0.040, 0.040, 0.042), 0.12, 0.8)
	for i in 6:
		_iron(Vector3(133.4 + 5.0 * float(i), -13.0, 0.2), Vector3(135.8 + 5.0 * float(i), 13.0, 1.8), Color(0.055, 0.055, 0.058), 0.14, 0.5)

# 이음쇠와 손목처럼 얇은 판의 옆면. 가로로 되풀이되고, 모서리만 닳은 민판이다
func wall_dark(at: Vector3) -> void:
	org = at
	const FAR: float = 200.0
	_iron(Vector3(-FAR, -12.0, -4.0), Vector3(FAR, 12.0, 0.0), SAGE * 0.88, 0.30, 1.4)

# ── 찍을 조각의 목록 ─────────────────────────────────────────

static func rows() -> Array:
	var out: Array = []
	var lit: Dictionary = {"own": true, "peak": 1.9, "dots": 2.0}
	var dull: Dictionary = {"dots": 2.0}
	out.append(part("crane", "arm_rail", "rail", ["front", HERE], Rect2(0.0, -15.0, 128.0, 30.0), dull))
	out.append(part("crane", "arm_rail_base", "rail", ["base", HERE], Rect2(0.0, -14.0, 128.0, 28.0), dull))
	out.append(part("crane", "arm_hang", "hang", [HERE], Rect2(-22.0, -72.0, 44.0, 74.0), dull))
	out.append(part("crane", "arm_cart", "cart", ["front", HERE], Rect2(-72.0, -22.0, 144.0, 52.0), dull))
	out.append(part("crane", "arm_cart_base", "cart", ["base", HERE], Rect2(-64.0, -24.0, 128.0, 48.0), dull))
	for i in TUBES.size():
		var s: Vector3 = TUBES[i]
		out.append(part("crane", "arm_tube_%d" % i, "tube", [i, "front", HERE], Rect2(-s.x * 0.5 - 4.0, -s.y, s.x + 8.0, s.y + 1.0), dull))
		out.append(part("crane", "arm_tube_%d_side" % i, "tube", [i, "left", HERE], Rect2(-s.z * 0.5 - 4.0, -s.y, s.z + 8.0, s.y + 1.0), dull))
	out.append(part("crane", "arm_yoke", "yoke", [HERE], Rect2(-31.0, -49.0, 62.0, 80.0), dull))
	out.append(part("crane", "arm_upper", "upper", [HERE], Rect2(-31.0, -31.0, 62.0, UPPER + 58.0), lit))
	out.append(part("crane", "arm_fork", "fork", [HERE], Rect2(-29.0, -56.0, 58.0, 83.0), lit))
	out.append(part("crane", "arm_fore", "fore", [HERE], Rect2(-29.0, -25.0, 58.0, FORE + 44.0), lit))
	for e in [["front", PALM.x, PALM.y], ["top", PALM.x, PALM.z], ["base", PALM.x, PALM.z], ["left", PALM.z, PALM.y], ["right", PALM.z, PALM.y]]:
		var side: String = e[0]
		var w: float = e[1]
		var h: float = e[2]
		# 면의 가운데가 조각의 원점에 오게 옮겨 찍는다
		var shift: Vector3 = facing(side) * Vector3(0.0, 64.0 - PALM.y * 0.5, 0.0)
		out.append(face("crane", "arm_palm_" + side, "palm", [side, HERE + shift], w, h, lit if side in ["front", "base"] else dull))
	out.append(part("crane", "arm_neck", "neck", [HERE], Rect2(-25.0, -94.0, 50.0, 31.0), lit))
	out.append(part("crane", "arm_claw_l", "claw", [-1.0, HERE], Rect2(-58.0, -61.0, 48.0, 62.0), lit))
	out.append(part("crane", "arm_claw_r", "claw", [1.0, HERE], Rect2(10.0, -61.0, 48.0, 62.0), lit))
	out.append(part("crane", "arm_thumb", "thumb", ["front", HERE], Rect2(-17.0, -10.0, 34.0, 54.0), lit))
	out.append(part("crane", "arm_thumb_back", "thumb", ["back", HERE], Rect2(-17.0, -10.0, 34.0, 54.0), dull))
	out.append(part("crane", "arm_upper_skin", "skin", ["upper", HERE], Rect2(-44.0, -21.0, 210.0, 42.0), lit))
	out.append(part("crane", "arm_fore_skin", "skin", ["fore", HERE], Rect2(-35.0, -19.0, 212.0, 38.0), lit))
	out.append(part("crane", "arm_claw_skin", "skin", ["claw", HERE], Rect2(0.0, -19.0, 192.5, 38.0), dull))
	out.append(part("crane", "arm_wall_dark", "wall_dark", [HERE], Rect2(0.0, -13.0, 60.0, 26.0), dull))
	return out
