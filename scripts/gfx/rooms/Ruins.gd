class_name Ruins
extends RefCounted

# 붕괴 회랑 세 방. 아래에서 잉걸불빛이 올라오고 바닥이 꺼진다.
# 무너지는 승강로를 올라, 꺼진 복도를 지나, 야경으로 열리는 터널로 나간다.

const EMBER: Color = Color(1.0, 0.50, 0.23)
const CORE: Color = Escapes.CORE
const AIR: Color = Escapes.AIR
const STEEL: Color = Escapes.STEEL
const CONC: Color = Color(0.150, 0.152, 0.164)
const SODIUM: Color = Color(1.0, 0.72, 0.40)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_escape_destroy:0":
			lift_shaft(c)
		"route_escape_destroy:1":
			sunken_hall(c)
		"route_escape_destroy:2":
			tunnel_mouth(c)
		_:
			return false
	return true

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# ── 무너지는 승강로 ───────────────────────────────────────
# 아래는 불빛과 연기이고 오를수록 차갑고 어둡다. 층 문틈마다 연기 찬 층이 보인다.
static func lift_shaft(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	# 층 문: 가운데 x, 문턱 y, 벌어진 폭, 층 번호
	var floors: Array = [[960.0, 1850.0, 110.0, "B6"], [250.0, 1560.0, 60.0, "B5"], [980.0, 1230.0, 140.0, "B4"], [230.0, 900.0, 84.0, "B3"], [1010.0, 520.0, 50.0, "B2"]]
	var b: MeshPainter = c.layer(0.06)
	for e in floors:
		var fy: float = float(e[1])
		var heat: float = clampf((fy - 400.0) / (gy - 400.0), 0.0, 1.0)
		var at: Vector2 = Vector2(c.par(0.06, float(e[0])), fy + (c.anchor.y - clampf(fy - 90.0, c.cam_lo.y, c.cam_hi.y)) * 0.06)
		var lit: Color = Color(0.070, 0.074, 0.092).lerp(Color(0.330, 0.170, 0.086), heat)
		b.rect_v(at.x - 130.0, at.y - 220.0, 260.0, 260.0, lit.darkened(0.5), lit)
		b.begin_light()
		b.glow(at + Vector2(20.0, -40.0), 130.0, 120.0, _a(CORE.lerp(EMBER, clampf(heat * 1.8, 0.0, 1.0)), 0.16 + 0.30 * heat))
		for k in 3:
			b.wisp(at + Vector2(-60.0 + 60.0 * k, -110.0 - 20.0 * k), 90.0, 44.0, _a(CORE.lerp(EMBER, heat), 0.10 + 0.08 * heat), rng.randf())
		b.end_light()
		for k in 3:
			b.rect_v(at.x - 100.0 + 74.0 * k, at.y - rng.randf_range(60.0, 130.0), 40.0, 150.0, Color(0.026, 0.026, 0.032), Color(0.040, 0.036, 0.038))
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	# 벽. 층마다 칸을 나눠 문 자리를 비운다.
	var y1: float = gy + 260.0
	for e in floors + [[0.0, -300.0, 0.0, ""]]:
		var sill: float = float(e[1])
		var top: float = sill - 176.0
		_wall_band(p, -120.0, 1400.0, sill, y1, c)
		if float(e[2]) > 0.0:
			var x0: float = float(e[0]) - 75.0
			_wall_band(p, -120.0, x0, top, sill, c)
			_wall_band(p, x0 + 150.0, 1400.0, top, sill, c)
		y1 = top
	_shaft_marks(p, c, rng)
	for e in floors:
		_landing(p, float(e[0]), float(e[1]), float(e[2]), str(e[3]), rng)
	# 안내 레일과 균형추 레일
	for e in [[118.0, 13.0], [1162.0, 13.0], [1086.0, 7.0]]:
		var rx: float = float(e[0])
		var rw: float = float(e[1])
		var y: float = -300.0
		while y < gy:
			var h: float = 236.0
			var off: float = 0.0
			if y > 1500.0:
				off = 13.0 * sin(y * 0.021 + rx)
			p.quad(Vector2(rx - rw + off * 0.4, y), Vector2(rx + rw + off * 0.4, y), Vector2(rx + rw + off, y + h - 3.0), Vector2(rx - rw + off, y + h - 3.0), STEEL.darkened(0.20), STEEL.darkened(0.56), STEEL.darkened(0.60), STEEL.darkened(0.26))
			p.rect_v(rx - rw - 11.0 + off, y + h - 20.0, rw * 2.0 + 22.0, 16.0, STEEL.darkened(0.30), STEEL.darkened(0.62))
			y += h
	p.rect_v(1066.0, 1010.0, 40.0, 150.0, STEEL.darkened(0.24), STEEL.darkened(0.60))
	for k in 4:
		p.rect(1066.0, 1040.0 + 30.0 * k, 40.0, 3.0, Color(0, 0, 0, 0.5))
	_stalled_car(p, 906.0, 758.0, rng)
	# 끊어진 케이블
	for e in [[430.0, 700.0, 30.0], [462.0, 560.0, -26.0], [500.0, 1010.0, 44.0], [770.0, 330.0, -20.0]]:
		_snapped(p, float(e[0]), float(e[1]), float(e[2]), rng)
	# 아래에서 올라오는 잉걸불빛과 연기
	p.begin_light()
	p.glow(Vector2(640.0, gy + 60.0), 980.0, 620.0, _a(EMBER, 0.34), 1.5)
	p.glow(Vector2(420.0, gy + 30.0), 360.0, 240.0, _a(EMBER, 0.24), 1.4)
	for k in 16:
		var t: float = k / 16.0
		p.wisp(Vector2(rng.randf_range(140.0, 1140.0), gy - 60.0 - 1100.0 * t), rng.randf_range(170.0, 300.0), rng.randf_range(70.0, 130.0), _a(EMBER.lerp(CORE, t), 0.15 * (1.0 - t) + 0.03), rng.randf())
	p.end_light()
	p.begin_light(MeshPainter.SPARK, 0.4)
	for k in 26:
		var q: float = rng.randf()
		p.rect(rng.randf_range(100.0, 1180.0), gy - 40.0 - 760.0 * q * q, 3.0, 5.0, _a(EMBER, 0.55 * (1.0 - q)))
	p.end_light()
	# 위쪽 출구에서 내려오는 차가운 빛
	p.begin_light()
	p.glow(Vector2(640.0, 40.0), 560.0, 330.0, _a(CORE, 0.17), 1.4)
	p.shaft(Vector2(640.0, -420.0), PI * 0.5, 1200.0, 170.0, 600.0, _a(CORE, 0.10), 1.5, 1.2)
	p.end_light()
	p.grain = _conc(0.26)
	p.text(Vector2(262.0, 1668.0), "격리 구획 승강로", 30.0, Color(0.350, 0.272, 0.228), 0.5, 1.0, 1.4, 0.45)
	p.text(Vector2(262.0, 1708.0), "B7", 32.0, Color(0.350, 0.272, 0.228), 0.5, 1.0, 1.8, 0.45)
	p.text(Vector2(330.0, 366.0), "지상 방면", 30.0, Color(0.262, 0.268, 0.296), 0.5, 1.0, 1.2, 0.4)
	p.grain = 0.0
	p.poly(PackedVector2Array([Vector2(330.0, 296.0), Vector2(352.0, 320.0), Vector2(338.0, 320.0), Vector2(338.0, 344.0), Vector2(322.0, 344.0), Vector2(322.0, 320.0), Vector2(308.0, 320.0)]), Color(0.262, 0.268, 0.296), 1.0)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = Escapes.skin()
	var t2: MeshPainter = c.layer(0.0)
	sk.end_wall(t2, -40.0, -400.0, gy + 300.0, -1.0)
	sk.end_wall(t2, c.w + 40.0, -400.0, gy + 300.0, 1.0)
	t2.grain = _conc(0.40)
	t2.rect_v(-200.0, gy, c.w + 400.0, 30.0, Color(0.250, 0.196, 0.160), Color(0.120, 0.090, 0.076))
	t2.rect_v(-200.0, gy + 30.0, c.w + 400.0, 260.0, Color(0.090, 0.064, 0.052), Color(0.024, 0.018, 0.016))
	t2.grain = 0.0
	BackdropProps.rubble(t2, 180.0, gy, 250.0, 60.0, Color(0.150, 0.124, 0.108), rng)
	BackdropProps.rubble(t2, 1080.0, gy, 300.0, 84.0, Color(0.150, 0.124, 0.108), rng)
	var n: int = 0
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 200.0))
		if pos.y > 1500.0 or n % 3 == 1:
			sk.slab(t2, pos.x, pos.y, w, rng)
		else:
			sk.deck(t2, pos.x, pos.y, w, true)
		n += 1
	sk.lip(t2, -200.0, gy, c.w + 400.0)
	t2.commit(c.host, 0, "ArtGround")

# 승강로 벽 한 칸. 아래로 갈수록 불빛을 받아 따뜻하다.
static func _wall_band(p: MeshPainter, x0: float, x1: float, y0: float, y1: float, c: RoomCtx) -> void:
	p.grain = _conc(0.40)
	var y: float = y0
	while y < y1:
		var e: float = minf(y1, y + 260.0)
		p.rect_v(x0, y, x1 - x0, e - y, _heat(y, c), _heat(e, c))
		y = e
	p.grain = 0.0

static func _heat(y: float, c: RoomCtx) -> Color:
	var t: float = clampf((y - 300.0) / (c.gy - 300.0), 0.0, 1.0)
	return Color(0.098, 0.102, 0.120).lerp(Color(0.206, 0.150, 0.122), t * t)

static func _shaft_marks(p: MeshPainter, c: RoomCtx, rng: RandomNumberGenerator) -> void:
	# 거푸집 줄과 층 보. 아래쪽은 금이 가 있다.
	var y: float = -160.0
	while y < c.gy:
		p.rect(-120.0, y, 1520.0, 2.4, Color(0, 0, 0, 0.30))
		y += rng.randf_range(110.0, 190.0)
	for k in 20:
		var at: Vector2 = Vector2(rng.randf_range(150.0, 1120.0), rng.randf_range(900.0, c.gy - 60.0))
		var pts: PackedVector2Array = PackedVector2Array([at])
		for q in 6:
			at += Vector2(rng.randf_range(-44.0, 44.0), rng.randf_range(16.0, 58.0))
			pts.append(at)
		p.path(pts, rng.randf_range(2.0, 5.0), Color(0.014, 0.012, 0.012, 0.80))

# 층 문. 문짝이 벌어져 있고 그 틈으로 연기 찬 층이 보인다.
static func _landing(p: MeshPainter, x: float, sill: float, gap: float, tag: String, rng: RandomNumberGenerator) -> void:
	var top: float = sill - 176.0
	p.grain = _metal(0.16)
	p.rect_h(x - 75.0, top, 75.0 - gap * 0.5, 176.0, STEEL.darkened(0.16), STEEL.darkened(0.46))
	p.rect_h(x + gap * 0.5, top, 75.0 - gap * 0.5, 176.0, STEEL.darkened(0.30), STEEL.darkened(0.54))
	p.rect_v(x - 92.0, top - 26.0, 184.0, 28.0, STEEL.lightened(0.05), STEEL.darkened(0.48))
	p.rect_h(x - 92.0, top, 18.0, 176.0, STEEL.darkened(0.04), STEEL.darkened(0.48))
	p.rect_h(x + 74.0, top, 18.0, 176.0, STEEL.darkened(0.14), STEEL.darkened(0.54))
	p.rect_v(x - 98.0, sill, 196.0, 22.0, STEEL.darkened(0.22), STEEL.darkened(0.62))
	p.grain = 0.0
	p.text(Vector2(x, top - 58.0), tag, 34.0, Color(0.280, 0.276, 0.290), 0.5, 1.0, 1.7, 0.4)
	rng.randf()

# 멈춰 선 승강기 카. 지붕이 발판이다. 한쪽으로 기울어 매달려 있다.
static func _stalled_car(p: MeshPainter, x: float, y: float, rng: RandomNumberGenerator) -> void:
	for k in 4:
		p.line(Vector2(x - 24.0 + 16.0 * k, y), Vector2(x - 24.0 + 16.0 * k, -300.0), 3.0, Color(0.120, 0.122, 0.136))
	p.push(Vector2(x, y), Vector2.ONE, 0.055)
	p.grain = _metal(0.18)
	p.rect_v(-86.0, 6.0, 172.0, 206.0, STEEL.darkened(0.16), STEEL.darkened(0.58))
	p.rect_v(-96.0, 0.0, 192.0, 16.0, STEEL.darkened(0.10), STEEL.darkened(0.52))
	p.rect_v(-96.0, 206.0, 192.0, 16.0, STEEL.darkened(0.20), STEEL.darkened(0.62))
	p.grain = 0.0
	p.rect_v(-62.0, 34.0, 124.0, 166.0, Color(0.026, 0.026, 0.032), Color(0.066, 0.052, 0.050))
	p.rect_h(-62.0, 34.0, 44.0, 166.0, STEEL.darkened(0.28), STEEL.darkened(0.54))
	p.begin_light(MeshPainter.FAULTY, 0.7)
	p.rect(-10.0, 38.0, 60.0, 5.0, _a(CORE, 0.72))
	p.glow(Vector2(20.0, 60.0), 90.0, 70.0, _a(CORE, 0.26))
	p.end_light()
	p.pop()
	rng.randf()

# 끊어진 케이블. 끝이 풀려 말려 있다.
static func _snapped(p: MeshPainter, x: float, y: float, curl: float, rng: RandomNumberGenerator) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for k in 15:
		var t: float = k / 14.0
		pts.append(Vector2(x + curl * t * t + 7.0 * sin(t * 9.0), lerpf(-300.0, y, t)))
	p.path(pts, 6.0, Color(0.086, 0.088, 0.100))
	var end: Vector2 = pts[14]
	for k in 5:
		var a: float = PI * 0.5 + rng.randf_range(-1.2, 1.2)
		var m: Vector2 = end + Vector2.from_angle(a) * rng.randf_range(14.0, 26.0)
		p.path(PackedVector2Array([end, m, m + Vector2.from_angle(a + rng.randf_range(-1.5, 1.5)) * rng.randf_range(8.0, 20.0)]), 1.8, Color(0.130, 0.132, 0.148))

# ── 꺼진 복도 ─────────────────────────────────────────────
# 바닥판이 군데군데 내려앉아 아래층의 불빛이 올라온다. 오른쪽으로 갈수록 덜 기울고 연기가 옅다.
static func sunken_hall(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var pits: Array = [[330.0, 660.0, 1.0], [900.0, 1180.0, 0.72], [1500.0, 1700.0, 0.42]]
	var b: MeshPainter = c.layer(0.10)
	for e in pits:
		var v: Vector2 = c.behind(0.10, float(e[0]), float(e[1]))
		var pw: float = float(e[2])
		b.rect_v(v.x, gy + 10.0, v.y, 220.0, Color(0.250 * pw + 0.02, 0.128 * pw + 0.02, 0.066 * pw + 0.02), Color(0.430 * pw, 0.206 * pw, 0.094 * pw))
		for k in 4:
			var q: float = v.x + v.y * (0.12 + 0.24 * k)
			b.push(Vector2(q, gy + rng.randf_range(80.0, 150.0)), Vector2.ONE, rng.randf_range(-0.5, 0.5))
			b.rect_v(-60.0, 0.0, 110.0, 16.0, Color(0.052, 0.036, 0.032), Color(0.024, 0.018, 0.017))
			b.pop()
		b.begin_light()
		b.glow(Vector2(v.x + v.y * 0.5, gy + 190.0), v.y * 0.6, 120.0, _a(EMBER, 0.48 * pw))
		b.end_light()
	b.commit(c.host, -8, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	p.rect_v(-260.0, -400.0, c.w + 520.0, gy + 420.0, Color(0.022, 0.022, 0.028), Color(0.044, 0.040, 0.042))
	# 기울어진 벽 토막들
	var x: float = -240.0
	while x < c.w + 200.0:
		var w: float = rng.randf_range(270.0, 420.0)
		var r: float = clampf(1.0 - x / (c.w * 0.86), 0.0, 1.0)
		p.push(Vector2(x + w * 0.5, gy), Vector2.ONE, rng.randf_range(-1.0, 1.0) * 0.052 * r)
		p.grain = _metal(0.12)
		BackdropProps.panel_wall(p, -w * 0.5 + 3.0, 146.0 - gy + rng.randf_range(0.0, 26.0) * r, w - 6.0, gy - 146.0, Color(0.140, 0.140, 0.152).lerp(Color(0.156, 0.140, 0.136), r), rng, 3)
		p.grain = 0.0
		p.pop()
		x += w
	# 꺼진 자리 위의 벽은 불빛을 받는다.
	p.begin_light()
	for e in pits:
		var mid: float = (float(e[0]) + float(e[1])) * 0.5
		var half: float = (float(e[1]) - float(e[0])) * 0.5
		var pw: float = float(e[2])
		p.shaft(Vector2(mid, gy + 6.0), -PI * 0.5, 470.0, half * 1.7, half * 2.7, _a(EMBER, 0.27 * pw), 1.4, 1.3)
		p.glow(Vector2(mid, gy), half * 1.5, 150.0, _a(EMBER, 0.32 * pw))
		for k in 4:
			p.wisp(Vector2(mid + rng.randf_range(-half, half), gy - 90.0 - 90.0 * k), 170.0, 60.0, _a(EMBER.lerp(CORE, 0.3 + 0.15 * k), 0.13 * pw), rng.randf())
	p.end_light()
	p.begin_light(MeshPainter.SPARK, 0.2)
	for e in pits:
		for k in 8:
			p.rect(rng.randf_range(float(e[0]), float(e[1])), gy - rng.randf_range(20.0, 330.0), 3.0, 4.0, _a(EMBER, 0.50 * float(e[2])))
	p.end_light()
	# 천장. 왼쪽은 배선 통로가 떨어져 매달려 있다.
	p.rect_v(-260.0, -400.0, c.w + 520.0, 530.0, Color(0.018, 0.018, 0.023), Color(0.044, 0.044, 0.053))
	p.rect_v(-260.0, 128.0, c.w + 520.0, 10.0, STEEL.darkened(0.22), STEEL.darkened(0.62))
	for e in [[160.0, 380.0, 0.20], [700.0, 340.0, -0.15], [1290.0, 360.0, 0.08], [1800.0, 520.0, 0.0]]:
		p.push(Vector2(float(e[0]), 168.0), Vector2.ONE, float(e[2]))
		BackdropProps.cable_tray(p, 0.0, 0.0, float(e[1]), STEEL.darkened(0.14), rng, 4)
		p.pop()
		p.rect(float(e[0]) + 10.0, 136.0, 3.0, 36.0, STEEL.darkened(0.30))
		p.rect(float(e[0]) + float(e[1]) * cos(float(e[2])) - 16.0, 136.0, 3.0, maxf(20.0, 34.0 + float(e[1]) * sin(float(e[2]))), STEEL.darkened(0.30))
	for k in 9:
		var from: Vector2 = Vector2(rng.randf_range(60.0, 1500.0), 136.0)
		p.path(PackedVector2Array([from, from + Vector2(rng.randf_range(-16.0, 16.0), rng.randf_range(50.0, 90.0)), from + Vector2(rng.randf_range(-34.0, 34.0), rng.randf_range(110.0, 210.0))]), rng.randf_range(2.4, 4.6), Color(0.040, 0.040, 0.047))
	for e in [[480.0, 0.0], [1320.0, 0.36], [2060.0, 0.62]]:
		BackdropProps.tube_lamp(p, float(e[0]), 140.0, 104.0, CORE, STEEL, gy, float(e[1]), 0.0, 0.5 if float(e[1]) < 0.5 else -1.0)
	p.grain = _conc(0.24)
	p.text(Vector2(210.0, 330.0), "중층 정비 통로", 30.0, Color(0.310, 0.282, 0.268), 0.5, 1.0, 1.3, 0.5)
	p.text(Vector2(210.0, 374.0), "B2", 32.0, Color(0.310, 0.282, 0.268), 0.5, 1.0, 1.7, 0.45)
	p.text(Vector2(1960.0, 330.0), "지상 출구", 32.0, Color(0.280, 0.286, 0.312), 0.5, 1.0, 1.4, 0.4)
	p.grain = 0.0
	p.poly(PackedVector2Array([Vector2(2050.0, 311.0), Vector2(2080.0, 311.0), Vector2(2080.0, 300.0), Vector2(2104.0, 318.0), Vector2(2080.0, 336.0), Vector2(2080.0, 325.0), Vector2(2050.0, 325.0)]), Color(0.280, 0.286, 0.312), 1.0)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = Escapes.skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	# 온전한 바닥 토막. 꺼진 자리에는 얇은 격자 바닥만 남아 있다.
	x = -220.0
	for e in pits + [[c.w + 220.0, c.w + 220.0, 0.0]]:
		var a: float = float(e[0])
		t.grain = _conc(0.36)
		t.rect_v(x, gy, a - x, 34.0, sk.top.darkened(0.28), sk.top.darkened(0.58))
		t.rect_v(x, gy + 34.0, a - x, 26.0, sk.body.darkened(0.22), sk.body.darkened(0.60))
		t.rect_v(x, gy + 60.0, a - x, 200.0, Color(0.040, 0.038, 0.042), Color(0.014, 0.014, 0.017))
		t.grain = 0.0
		if float(e[2]) > 0.0:
			var z: float = float(e[1])
			t.rect_v(a - 4.0, gy, z - a + 8.0, 7.0, sk.top.darkened(0.20), sk.top.darkened(0.50))
			t.rect_v(a - 4.0, gy + 7.0, z - a + 8.0, 9.0, Color(0.060, 0.052, 0.052), Color(0.026, 0.023, 0.024))
			var gx: float = a + 14.0
			while gx < z:
				t.rect(gx, gy + 7.0, 4.0, 9.0, Color(0.170, 0.120, 0.094))
				gx += 21.0
			# 내려앉은 바닥판과 휜 철근
			for s in [[a, 1.0], [z, -1.0]]:
				var o: Vector2 = Vector2(float(s[0]), gy + 22.0)
				var dir: float = float(s[1])
				var len: float = (z - a) * rng.randf_range(0.26, 0.36)
				t.poly_v(PackedVector2Array([o, o + Vector2(dir * len, len * 0.86), o + Vector2(dir * (len - 20.0), len * 0.86 + 24.0), o + Vector2(0.0, 44.0)]), gy + 20.0, Color(0.116, 0.100, 0.096), gy + 170.0, Color(0.040, 0.032, 0.032), 1.0)
				t.line(o + Vector2(0.0, 1.0), o + Vector2(dir * len, len * 0.86), 2.0, Color(0.360, 0.206, 0.132, 0.70))
				for k in 4:
					var r0: Vector2 = o + Vector2(dir * (len - 4.0 - 5.0 * k), len * 0.86 + 4.0 + 5.0 * k)
					t.path(PackedVector2Array([r0, r0 + Vector2(dir * rng.randf_range(10.0, 26.0), rng.randf_range(2.0, 16.0)), r0 + Vector2(dir * rng.randf_range(20.0, 40.0), rng.randf_range(16.0, 38.0))]), 2.2, Color(0.150, 0.100, 0.080))
			x = z
	sk.lip(t, -220.0, gy, c.w + 440.0)
	t.commit(c.host, 0, "ArtGround")

# ── 야경으로 열리는 터널 ──────────────────────────────────
# 터널의 어둠을 지나 막 1의 밤 도시로 나온다.
const MOUTH: float = 1560.0

static func tunnel_mouth(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var sky: MeshPainter = SkyKit.night(c, Color(0.020, 0.034, 0.062), Color(0.044, 0.078, 0.120), Color(0.150, 0.176, 0.196), gy - 40.0)
	var sr: Rect2 = c.span(1.0, 40.0)
	SkyKit.stars(sky, Rect2(sr.position, Vector2(sr.size.x, sr.size.y * 0.5)), 80, Color(0.80, 0.90, 1.0), rng)
	sky.begin_light()
	sky.glow(Vector2(sr.position.x + sr.size.x * 0.62, gy - 60.0), 900.0, 230.0, Color(0.50, 0.32, 0.17, 0.44), 1.5)
	sky.end_light()
	SkyKit.clouds(sky, Rect2(sr.position.x, 110.0, sr.size.x, 210.0), 10, Color(0.050, 0.078, 0.112, 0.55), Color(0.26, 0.20, 0.16, 0.18), rng)
	sky.depth = 0.90
	var s9: Rect2 = c.span(0.90)
	SkyKit.city(sky, s9.position.x, s9.end.x, gy + 20.0, 80.0, 215.0, Color(0.088, 0.126, 0.160), Color(1.0, 0.80, 0.52, 0.60), rng, 0.24, 0.62)
	sky.depth = 0.72
	var s7: Rect2 = c.span(0.72)
	SkyKit.city(sky, s7.position.x, s7.end.x, gy + 20.0, 44.0, 140.0, Color(0.060, 0.084, 0.110), Color(1.0, 0.78, 0.48, 0.75), rng, 0.12, 0.90)
	sky.commit(c.host, -22, "ArtSky")
	# 비탈과 도로 난간. 바깥 앞쪽 풍경.
	var h: MeshPainter = c.layer(0.40, Color(0.085, 0.130, 0.175), 0.18)
	var s4: Rect2 = c.span(0.40)
	var pts: PackedVector2Array = PackedVector2Array()
	var hx: float = s4.position.x
	while hx < s4.end.x + 120.0:
		pts.append(Vector2(hx, gy - 26.0 - 22.0 * sin(hx * 0.0041) - rng.randf_range(0.0, 8.0)))
		hx += 90.0
	pts.append(Vector2(s4.end.x + 120.0, gy + 40.0))
	pts.append(Vector2(s4.position.x, gy + 40.0))
	h.poly_v(pts, gy - 60.0, Color(0.052, 0.072, 0.094), gy + 30.0, Color(0.026, 0.036, 0.048), 1.0)
	h.commit(c.host, -18, "ArtHill")

	var p: MeshPainter = c.layer(0.0)
	_tunnel(p, c, rng)
	# 바깥. 옹벽과 가로등, 난간
	p.grain = _conc(0.34)
	p.poly_v(PackedVector2Array([Vector2(MOUTH - 4.0, gy - 214.0), Vector2(MOUTH + 210.0, gy - 196.0), Vector2(MOUTH + 520.0, gy - 78.0), Vector2(MOUTH + 640.0, gy - 58.0), Vector2(MOUTH + 640.0, gy), Vector2(MOUTH - 4.0, gy)]), gy - 210.0, Color(0.150, 0.170, 0.190), gy, Color(0.090, 0.104, 0.118), 1.0)
	p.grain = 0.0
	p.path(PackedVector2Array([Vector2(MOUTH - 4.0, gy - 214.0), Vector2(MOUTH + 210.0, gy - 196.0), Vector2(MOUTH + 520.0, gy - 78.0), Vector2(MOUTH + 640.0, gy - 58.0)]), 5.0, Color(0.210, 0.234, 0.256))
	for k in 4:
		p.rect(MOUTH + 150.0 + 128.0 * k + rng.randf_range(-14.0, 14.0), gy - 46.0, 9.0, 5.0, Color(0.030, 0.036, 0.042))
	p.rect_v(MOUTH + 640.0, gy - 46.0, c.w + 300.0 - MOUTH - 640.0, 9.0, Color(0.170, 0.196, 0.220), Color(0.086, 0.100, 0.116))
	p.rect_v(MOUTH + 640.0, gy - 24.0, c.w + 300.0 - MOUTH - 640.0, 6.0, Color(0.130, 0.152, 0.172), Color(0.070, 0.082, 0.096))
	var px: float = MOUTH + 670.0
	while px < c.w + 260.0:
		p.rect_v(px, gy - 50.0, 9.0, 50.0, Color(0.150, 0.174, 0.196), Color(0.070, 0.082, 0.096))
		px += rng.randf_range(110.0, 190.0)
	BackdropProps.street_lamp(p, 2420.0, gy, 292.0, 1.0, SODIUM, Color(0.150, 0.176, 0.206), 0.85)
	BackdropProps.weeds(p, MOUTH + 330.0, gy, 150.0, 17.0, Color(0.066, 0.090, 0.094), rng)
	BackdropProps.weeds(p, 2700.0, gy, 210.0, 15.0, Color(0.066, 0.090, 0.094), rng)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = Escapes.skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.hall_floor(t, -220.0, MOUTH + 40.0, gy, rng, 0.6)
	var so: TerrainSkin = TerrainSkin.of(Color(0.262, 0.286, 0.306), Color(0.130, 0.148, 0.164), Color(0.86, 0.94, 1.0), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.26))
	so.street(t, MOUTH + 40.0, c.w + 240.0, gy, rng, 0.8)
	t.commit(c.host, 0, "ArtGround")

# 터널 안. 콘크리트 고리가 이어지고 입구 쪽으로 갈수록 바깥빛을 받는다.
static func _tunnel(p: MeshPainter, c: RoomCtx, rng: RandomNumberGenerator) -> void:
	var gy: float = c.gy
	p.grain = _conc(0.30)
	var x: float = -260.0
	while x < MOUTH - 170.0:
		var w: float = minf(rng.randf_range(210.0, 300.0), MOUTH - 170.0 - x)
		var t: float = clampf((x + w) / MOUTH, 0.0, 1.0)
		var col: Color = Color(0.106, 0.108, 0.122).lerp(Color(0.156, 0.176, 0.204), t * t)
		p.rect_v(x, -400.0, w, 520.0, Color(0.016, 0.016, 0.021), Color(0.042, 0.043, 0.053))
		p.rect_v(x, 118.0, w, 96.0, col.darkened(0.66), col.darkened(0.16))
		p.rect_v(x, 214.0, w, gy - 214.0, col, col.darkened(0.32))
		p.rect(x, 118.0, 4.0, gy - 118.0, Color(0, 0, 0, 0.44))
		p.rect(x + 4.0, 200.0, 2.0, gy - 200.0, col.lightened(0.12))
		x += w
	# 입구 아치. 둥근 천장선이 바닥까지 내려온다.
	var arch: PackedVector2Array = PackedVector2Array([Vector2(MOUTH - 170.0, -400.0), Vector2(MOUTH + 150.0, -400.0), Vector2(MOUTH + 150.0, 40.0)])
	for k in 11:
		var a: float = PI * 0.5 * k / 10.0
		arch.append(Vector2(MOUTH + 150.0 - 150.0 * sin(a), 40.0 + 190.0 * (1.0 - cos(a))))
	arch.append(Vector2(MOUTH, gy))
	arch.append(Vector2(MOUTH - 170.0, gy))
	p.poly_v(arch, -200.0, Color(0.060, 0.066, 0.080), gy, Color(0.146, 0.166, 0.194), 1.0)
	p.grain = 0.0
	var rim: PackedVector2Array = PackedVector2Array()
	for k in 11:
		var a: float = PI * 0.5 * k / 10.0
		rim.append(Vector2(MOUTH + 147.0 - 150.0 * sin(a), 40.0 + 190.0 * (1.0 - cos(a))))
	rim.append(Vector2(MOUTH - 3.0, gy))
	p.path(rim, 4.5, Color(0.250, 0.300, 0.360))
	for e in [[196.0, 11.0], [470.0, 13.0]]:
		BackdropProps.tube_h(p, -260.0, float(e[0]), MOUTH + 190.0, float(e[1]), STEEL.darkened(0.30))
	BackdropProps.cable_tray(p, -260.0, 244.0, MOUTH + 120.0, STEEL.darkened(0.24), rng, 6)
	# 뒤쪽(왼쪽)에서 아직 따라오는 불빛
	p.begin_light()
	p.glow(Vector2(-80.0, 440.0), 520.0, 290.0, _a(EMBER, 0.32), 1.3)
	for k in 7:
		p.wisp(Vector2(40.0 + 190.0 * k, 190.0 + rng.randf_range(-20.0, 40.0)), 230.0, 64.0, _a(EMBER.lerp(CORE, k / 7.0), 0.12 * (1.0 - k / 9.0)), rng.randf())
	# 입구로 드는 밤빛
	p.glow(Vector2(MOUTH - 10.0, 420.0), 470.0, 330.0, Color(0.50, 0.68, 0.96, 0.22), 1.3)
	p.quad(Vector2(MOUTH - 70.0, gy - 30.0), Vector2(MOUTH, gy - 30.0), Vector2(MOUTH, gy), Vector2(MOUTH - 560.0, gy), Color(0.50, 0.68, 0.96, 0.10), Color(0.50, 0.68, 0.96, 0.16), Color(0.50, 0.68, 0.96, 0.30), Color(0.50, 0.68, 0.96, 0.0))
	p.end_light()
	for e in [[420.0, 0.30], [980.0, 0.0]]:
		BackdropProps.tube_lamp(p, float(e[0]), 122.0, 96.0, CORE, STEEL, gy, float(e[1]), 0.0, 0.8)
