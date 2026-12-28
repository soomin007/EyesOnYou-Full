class_name Waterworks
extends RefCounted

# 막1의 물길(옛 배수로 두 방, 배수 펌프장). 거리의 등빛이 격자 틈으로 떨어지고, 벽에는 어디까지 잠겼는지 물때가 남아 있다.

const SODIUM: Color = Color(1.0, 0.72, 0.40)
const AIR: Color = Color(0.066, 0.090, 0.092)
const BRICK: Color = Color(0.172, 0.146, 0.122)
const CONCRETE: Color = Color(0.150, 0.168, 0.166)
const STEEL: Color = Color(0.178, 0.206, 0.216)
const RUST: Color = Color(0.300, 0.184, 0.128)
const SLIME: Color = Color(0.070, 0.092, 0.072)
const WATER: Color = Color(0.030, 0.048, 0.054)

# 등록된 방이면 그리고 true 를 돌려준다.
static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_sewers:0":
			sewer_inflow(c)
		"route_sewers:1":
			sewer_junction(c)
		"route_pump_station:0":
			pump_station(c)
		_:
			return Cooling.build(c)   # 냉각 시설과 냉각 배관 구역은 따로 둔다
	return true

static func _skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.32, 0.35, 0.33), Color(0.150, 0.166, 0.158), Color(1.0, 0.95, 0.84), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.28))

static func _metal(a: float = 0.18) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _grime(a: float = 0.40) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, a)

static func _par(c: RoomCtx, depth: float, x: float) -> float:
	return x - (x - c.anchor.x) * depth

# ── 함께 쓰는 물건 ────────────────────────────────────────

# 벽돌면. 낱장을 다 그리지 않고 줄눈과, 색이 다른 벽돌 몇 장으로 결을 만든다(낱장을 다 그리면 무거워진다).
static func _bricks(p: MeshPainter, x: float, y: float, w: float, h: float, col: Color, rng: RandomNumberGenerator, bw: float = 44.0, bh: float = 15.0) -> void:
	p.grain = _conc(0.36)
	p.rect_v(x, y, w, h, col, col.darkened(0.22))
	var yy: float = y
	while yy < y + h:
		p.rect(x, yy, w, 1.6, Color(0, 0, 0, 0.34))
		yy += bh
	var rows: int = int(h / bh)
	for k in int(w * h / (bw * bh) * 0.34):
		var r: int = rng.randi_range(0, rows - 1)
		var bx: float = x + floorf(rng.randf() * (w - bw) / bw) * bw + (bw * 0.5 if r % 2 == 1 else 0.0)
		if bx + bw > x + w:
			continue
		var t: float = rng.randf()
		var c1: Color = col.darkened(0.50) if t < 0.05 else (col.lightened(0.02 + 0.045 * t) if t > 0.55 else col.darkened(0.10 + 0.24 * t))
		p.rect(bx + 1.0, y + r * bh + 2.0, bw - 2.0, bh - 2.6, c1)
	for r in rows:
		var jx: float = x + (bw * 0.5 if r % 2 == 1 else bw)
		while jx < x + w:
			if rng.randf() < 0.72:
				p.rect(jx - 0.8, y + r * bh + 1.6, 1.6, bh - 1.6, Color(0, 0, 0, 0.30))
			jx += bw
	p.grain = 0.0

# 벽돌 아치. rings 겹의 쐐기 벽돌이 a0 에서 a1 까지 두른다.
static func _arch(p: MeshPainter, at: Vector2, r0: float, rings: int, t: float, a0: float, a1: float, col: Color, rng: RandomNumberGenerator) -> void:
	p.grain = _conc(0.32)
	for ring in rings:
		var ri: float = r0 + ring * (t + 2.0)
		var n: int = maxi(6, int(absf(a1 - a0) * ri / 21.0))
		var step: float = (a1 - a0) / n
		for k in n:
			var b0: float = a0 + step * k + 0.8 / ri
			var b1: float = a0 + step * (k + 1) - 0.8 / ri
			var lit: float = 0.5 - 0.5 * sin((b0 + b1) * 0.5)
			var cc: Color = col.lightened(0.10 * lit).darkened(rng.randf_range(0.0, 0.26) + 0.10 * ring)
			var d0: Vector2 = Vector2.from_angle(b0)
			var d1: Vector2 = Vector2.from_angle(b1)
			p.quad(at + d0 * (ri + t), at + d1 * (ri + t), at + d1 * ri, at + d0 * ri, cc, cc, cc.darkened(0.25), cc.darkened(0.25))
	p.grain = 0.0

# 세로로 흘러내린 자국. 양옆과 아래로 갈수록 옅어져 네모난 티가 나지 않는다.
static func _streak(p: MeshPainter, cx: float, y: float, w: float, h: float, col: Color) -> void:
	var off: Color = Color(col.r, col.g, col.b, 0.0)
	p.quad(Vector2(cx - w * 0.5, y), Vector2(cx, y), Vector2(cx, y + h), Vector2(cx - w * 0.32, y + h * 0.8), off, col, off, off)
	p.quad(Vector2(cx, y), Vector2(cx + w * 0.5, y), Vector2(cx + w * 0.32, y + h * 0.8), Vector2(cx, y + h), col, off, off, off)

# 잠겼던 자국. y 는 만수위. 그 아래로 물이끼가 내려오고 선은 고르지 않다.
static func _water_mark(p: MeshPainter, x0: float, x1: float, y: float, depth: float, rng: RandomNumberGenerator, a: float = 1.0) -> void:
	p.grain = _grime(0.50)
	p.rect_v(x0, y, x1 - x0, depth, Color(SLIME.r, SLIME.g, SLIME.b, 0.62 * a), Color(SLIME.r * 0.6, SLIME.g * 0.6, SLIME.b * 0.6, 0.30 * a))
	p.grain = 0.0
	var x: float = x0
	while x < x1:
		var w: float = rng.randf_range(60.0, 190.0)
		p.rect(x, y + rng.randf_range(-3.0, 2.0), minf(w, x1 - x), 2.0, Color(0.250, 0.262, 0.214, 0.55 * a))
		if rng.randf() < 0.4:
			p.rect_v(x + w * 0.4, y + 2.0, rng.randf_range(3.0, 8.0), rng.randf_range(16.0, 60.0), Color(SLIME.r, SLIME.g, SLIME.b, 0.7 * a), Color(SLIME.r, SLIME.g, SLIME.b, 0.0))
		x += w

# 천장의 빗물받이 격자. 거리의 등빛이 비스듬히 떨어진다.
static func _street_grate(p: MeshPainter, x: float, y: float, w: float, floor_y: float, power: float, slant: float = 0.34) -> void:
	p.grain = 0.0
	p.rect_v(x - 12.0, y - 74.0, w + 24.0, 74.0, Color(0.030, 0.034, 0.034), Color(0.070, 0.076, 0.072))
	p.rect_v(x, y - 66.0, w, 62.0, Color(0.500, 0.372, 0.224).darkened(1.0 - power), Color(0.330, 0.250, 0.158).darkened(1.0 - power))
	var bx: float = x + 6.0
	while bx < x + w - 4.0:
		p.rect(bx, y - 70.0, 5.0, 70.0, Color(0.020, 0.024, 0.024))
		bx += 14.0
	p.rect(x - 4.0, y - 40.0, w + 8.0, 5.0, Color(0.020, 0.024, 0.024))
	p.rect_v(x - 12.0, y - 5.0, w + 24.0, 7.0, Color(0.120, 0.128, 0.122), Color(0.060, 0.066, 0.062))
	p.begin_light()
	p.glow(Vector2(x + w * 0.5, y - 14.0), w * 1.0, 46.0, Color(1.0, 0.74, 0.44, 0.50 * power))
	var dir: float = PI * 0.5 - slant
	for k in 3:
		p.shaft(Vector2(x + w * (0.18 + 0.32 * k), y - 6.0), dir + 0.03 * (k - 1), (floor_y - y) / sin(dir), w * 0.17, w * 0.52, Color(1.0, 0.76, 0.46, 0.115 * power), 1.3, 0.9)
	p.glow(Vector2(x + w * 0.5 + (floor_y - y) / tan(dir), floor_y + 5.0), w * 1.4, 14.0, Color(1.0, 0.74, 0.44, 0.42 * power))
	p.end_light()

# 벽에 뚫린 둥근 관 입구. 안쪽은 어둡고 아래로 물이 샌다.
static func _pipe_mouth(p: MeshPainter, at: Vector2, r: float, brick: bool, drip: float, rng: RandomNumberGenerator) -> void:
	if brick:
		_arch(p, at, r, 2, maxf(9.0, r * 0.15), 0.0, TAU, BRICK.lightened(0.06), rng)
	else:
		p.grain = _conc(0.26)
		p.ring(at, r, r + maxf(10.0, r * 0.18), CONCRETE.lightened(0.06), 36)
		p.ring(at, r + maxf(7.0, r * 0.13), r + maxf(10.0, r * 0.18), CONCRETE.darkened(0.30), 36)
	p.grain = 0.0
	p.disc(at, r + 1.0, Color(0.024, 0.029, 0.030))
	p.oval(at + Vector2(0.0, r * 0.18), r * 0.66, r * 0.60, Color(0.012, 0.015, 0.016))
	p.ring(at + Vector2(0.0, r * 0.06), r * 0.80, r * 0.84, Color(0.062, 0.070, 0.068), 30)
	p.poly_v(PackedVector2Array([at + Vector2(-r * 0.55, r * 0.72), at + Vector2(r * 0.55, r * 0.72), at + Vector2(r * 0.42, r * 0.96), at + Vector2(-r * 0.42, r * 0.96)]), at.y + r * 0.72, Color(0.110, 0.130, 0.122), at.y + r, Color(0.050, 0.064, 0.062), 1.0)
	if drip > 0.0:
		var top_y: float = at.y + r * 0.92
		p.grain = _grime(0.50)
		_streak(p, at.x, top_y - 4.0, r * 1.9, drip * 1.15, Color(SLIME.r, SLIME.g, SLIME.b, 0.85))
		p.grain = 0.0
		_streak(p, at.x - r * 0.05, top_y - 2.0, r * 0.62, drip, Color(0.210, 0.240, 0.226, 0.62))
		_streak(p, at.x + r * 0.02, top_y - 2.0, r * 0.20, drip * 0.8, Color(0.330, 0.360, 0.336, 0.45))

# 물길 옆 보도의 앞면. 벽돌 턱 아래로 물이 고인 수로가 이어진다.
static func _quay(p: MeshPainter, sk: TerrainSkin, x0: float, x1: float, gy: float, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	p.grain = _conc(0.32)
	p.rect_v(x0, gy, w, 20.0, sk.top.darkened(0.14), sk.top.darkened(0.42))
	var jx: float = x0 + 30.0
	while jx < x1:
		p.rect(jx, gy + 3.0, 1.8, 17.0, Color(0, 0, 0, 0.42))
		jx += rng.randf_range(70.0, 150.0)
	p.rect_v(x0, gy + 20.0, w, 4.0, Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.3))
	_bricks(p, x0, gy + 24.0, w, 76.0, BRICK.darkened(0.42), rng, 48.0, 15.0)
	p.grain = _grime(0.50)
	p.rect_v(x0, gy + 40.0, w, 60.0, Color(SLIME.r, SLIME.g, SLIME.b, 0.0), Color(SLIME.r * 0.7, SLIME.g * 0.7, SLIME.b * 0.7, 0.9))
	p.grain = 0.0
	var ox: float = x0 + rng.randf_range(200.0, 420.0)
	while ox < x1:
		_pipe_mouth(p, Vector2(ox, gy + 58.0), rng.randf_range(11.0, 17.0), false, 26.0, rng)
		ox += rng.randf_range(430.0, 900.0)
	p.rect_v(x0, gy + 100.0, w, 200.0, WATER.lightened(0.05), WATER.darkened(0.55))
	for k in int(w / 150.0):
		p.glow(Vector2(rng.randf_range(x0, x1), gy + rng.randf_range(106.0, 170.0)), rng.randf_range(50.0, 150.0), rng.randf_range(2.5, 6.0), Color(0.30, 0.27, 0.20, 0.22), 1.3)
	sk.lip(p, x0, gy, w)

# 벽에서 내민 돌 턱. 밑을 벽돌 받침이 층층이 받친다.
static func _ledge(p: MeshPainter, sk: TerrainSkin, pos: Vector2, w: float, rng: RandomNumberGenerator, moss: bool = true) -> void:
	p.grain = _conc(0.30)
	for k in 3:
		var hw: float = w * 0.5 - 14.0 - k * 15.0
		if hw > 8.0:
			p.rect_v(pos.x - hw, pos.y + 10.0 + k * 11.0, hw * 2.0, 12.0, BRICK.darkened(0.30 + 0.14 * k), BRICK.darkened(0.55 + 0.10 * k))
	sk.slab(p, pos.x, pos.y, w, rng)
	if moss:
		for k in int(w / 34.0):
			var mx: float = pos.x - w * 0.5 + rng.randf_range(4.0, w - 14.0)
			p.rect_v(mx, pos.y + 6.0, rng.randf_range(4.0, 11.0), rng.randf_range(12.0, 30.0), Color(0.112, 0.140, 0.092, 0.75), Color(0.080, 0.100, 0.070, 0.0))

# ── 옛 배수로 1, 유입부 ───────────────────────────────────
# 콘크리트 유입관을 지나 벽돌로 쌓은 옛 수로로 들어간다. 빛은 머리 위 빗물받이에서만 온다.
static func sewer_inflow(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var spring: float = 262.0   # 둥근 천장이 벽과 만나는 높이
	var b: MeshPainter = c.layer(0.36, AIR, 0.18)
	_far_channel(b, _par(c, 0.36, 1590.0), gy, rng)
	b.commit(c.host, -16, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	# 왼쪽 콘크리트 구간
	p.grain = _conc(0.34)
	p.rect_v(-260.0, -320.0, 900.0, gy + 330.0, CONCRETE.darkened(0.36), CONCRETE.darkened(0.30))
	for e in [[-20.0, 0.62], [250.0, 0.30], [540.0, 0.46]]:
		p.rect_h(float(e[0]) - 26.0, -320.0, 26.0, gy + 330.0, Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.34))
		p.rect_h(float(e[0]), -320.0, 16.0, gy + 330.0, CONCRETE.lightened(0.02), CONCRETE.darkened(0.24))
	# 벽돌 벽. 방류구 자리(1378~1802)는 뒤가 보인다.
	var hole: Vector2 = Vector2(1590.0, gy - 6.0)
	var hr: float = 212.0
	_bricks(p, 610.0, spring, hole.x - hr - 610.0, gy - spring, BRICK, rng)
	_bricks(p, hole.x + hr, spring, c.w + 260.0 - hole.x - hr, gy - spring, BRICK, rng)
	_bricks(p, hole.x - hr, spring, hr * 2.0, gy - spring - hr, BRICK, rng)
	_arch_fill(p, hole, hr, BRICK.darkened(0.10))
	_arch(p, hole, hr, 3, 17.0, PI, TAU, BRICK.lightened(0.10), rng)
	# 둥근 천장. 벽돌 줄이 위로 갈수록 촘촘해진다.
	p.grain = _conc(0.32)
	p.rect_v(580.0, spring - 190.0, c.w - 320.0, 190.0, BRICK.darkened(0.74), BRICK.darkened(0.10))
	p.rect_v(580.0, spring - 560.0, c.w - 320.0, 372.0, BRICK.darkened(0.88), BRICK.darkened(0.74))
	var yy: float = 0.0
	var gap: float = 14.0
	while yy < 186.0:
		p.rect(580.0, spring - yy, c.w - 320.0, 1.5, Color(0, 0, 0, 0.36))
		yy += gap
		gap = maxf(6.0, gap * 0.95)
	p.rect_v(580.0, spring - 3.0, c.w - 320.0, 10.0, BRICK.lightened(0.10), BRICK.darkened(0.30))
	BackdropProps.shade_below(p, 580.0, spring + 7.0, c.w - 320.0, 18.0, 0.45)
	# 유입관 끝. 콘크리트가 벽돌을 물고 있다.
	p.grain = _conc(0.30)
	p.rect_h(566.0, -320.0, 60.0, gy + 320.0, CONCRETE.lightened(0.13), CONCRETE.darkened(0.44))
	p.rect_h(626.0, spring - 190.0, 34.0, gy - spring + 190.0, Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.0))
	_pipe_mouth(p, Vector2(330.0, 350.0), 74.0, false, 190.0, rng)
	_pipe_mouth(p, Vector2(1020.0, 356.0), 44.0, true, 150.0, rng)
	_pipe_mouth(p, Vector2(2010.0, 346.0), 34.0, true, 110.0, rng)
	# 물이 차오르는 높이(530)와 중간 수위(566)
	_water_mark(p, -260.0, hole.x - hr, 530.0, gy - 530.0, rng)
	_water_mark(p, hole.x + hr, c.w + 260.0, 530.0, gy - 530.0, rng)
	_water_mark(p, -260.0, hole.x - hr, 566.0, gy - 566.0, rng, 0.7)
	_water_mark(p, hole.x + hr, c.w + 260.0, 566.0, gy - 566.0, rng, 0.7)
	p.grain = _metal()
	BackdropProps.tube_h(p, -260.0, 300.0, 830.0, 10.0, RUST.darkened(0.10))
	for fx in [40.0, 210.0, 470.0]:
		BackdropProps.flange_h(p, float(fx), 300.0, 10.0, RUST.darkened(0.10))
	BackdropProps.ladder(p, 816.0, spring - 150.0, gy - spring + 60.0, 26.0, STEEL.darkened(0.12))
	p.grain = _conc(0.40)
	p.text(Vector2(178.0, 128.0), "구 배수 간선", 34.0, Color(0.262, 0.272, 0.252), 0.0, 2.0, 1.4, 0.55)
	p.text(Vector2(180.0, 176.0), "펌프 가동 중", 21.0, Color(0.250, 0.258, 0.240), 0.0, 1.0, 1.0, 0.55)
	p.grain = 0.0
	_street_grate(p, 420.0, 176.0, 104.0, gy, 0.55)
	_street_grate(p, 1110.0, 122.0, 150.0, gy, 1.0)
	_street_grate(p, 1948.0, 134.0, 96.0, gy, 0.50, 0.26)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	_quay(t, sk, -220.0, c.w + 220.0, gy, rng)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		if absf(pos.x - 1580.0) < 5.0 or pos.x < 560.0:
			t.grain = _metal()
			for k in [0.10, 0.90]:
				t.rect_h(pos.x - w * 0.5 + w * float(k) - 1.5, 180.0, 3.0, pos.y - 190.0, STEEL.darkened(0.15), STEEL.darkened(0.5))
			sk.deck(t, pos.x, pos.y, w, false)
		else:
			_ledge(t, sk, pos, w, rng)
	t.commit(c.host, 0, "ArtGround")

# 아치 바깥을 네모 벽과 잇는 면(구멍 위쪽 모서리)
static func _arch_fill(p: MeshPainter, at: Vector2, r: float, col: Color) -> void:
	p.grain = _conc(0.34)
	var n: int = 18
	for side in [-1.0, 1.0]:
		for k in n:
			var a0: float = PI * 0.5 * k / n
			var a1: float = PI * 0.5 * (k + 1) / n
			var x0: float = at.x + float(side) * sin(a0) * r
			var x1: float = at.x + float(side) * sin(a1) * r
			p.quad(Vector2(x0, at.y - r - 1.0), Vector2(x1, at.y - r - 1.0), Vector2(x1, at.y - cos(a1) * r), Vector2(x0, at.y - cos(a0) * r), col, col, col.darkened(0.06), col.darkened(0.06))
	p.grain = 0.0

# 아치 너머로 멀어지는 수로. 끝에 빛 한 점이 물에 비친다.
static func _far_channel(p: MeshPainter, cx: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _conc(0.22)
	p.rect_v(cx - 420.0, 120.0, 840.0, gy - 60.0, Color(0.030, 0.036, 0.036), Color(0.020, 0.025, 0.026))
	var hub: Vector2 = Vector2(cx + 24.0, gy - 92.0)
	for k in 5:
		var s: float = pow(0.68, k)
		var at: Vector2 = Vector2(cx, gy - 6.0).lerp(hub, 1.0 - s)
		_arch(p, at, 206.0 * s, 1, 26.0 * s, PI, TAU, BRICK.darkened(0.12 + 0.13 * k), rng)
	p.grain = 0.0
	p.poly_v(PackedVector2Array([hub + Vector2(-26.0, 30.0), hub + Vector2(26.0, 30.0), Vector2(cx + 230.0, gy + 20.0), Vector2(cx - 230.0, gy + 20.0)]), hub.y + 30.0, Color(0.088, 0.086, 0.070), gy + 20.0, Color(0.026, 0.036, 0.040), 1.0)
	p.begin_light()
	p.glow(hub + Vector2(0.0, -4.0), 128.0, 92.0, Color(1.0, 0.74, 0.42, 0.52), 1.6)
	p.glint(hub, 30.0, Color(1.0, 0.86, 0.62, 0.95))
	for k in 6:
		p.glow(Vector2(cx + 10.0 + (k % 2) * 16.0, hub.y + 40.0 + k * 9.0), 26.0 + k * 11.0, 2.6, Color(1.0, 0.76, 0.46, 0.46))
	p.end_light()

# ── 옛 배수로 2, 합류부 ───────────────────────────────────
# 맨홀 아래 원형 우물을 내려간다. 빛은 위에서 한 줄기만 떨어지고 바닥의 고인 물이 그 빛을 되비춘다.
# 1520 이 만수위다. 그 아래는 늘 젖어 있어 이끼가 짙다.
static func sewer_junction(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var full: float = 1520.0
	var p: MeshPainter = c.layer(0.0)
	# 위쪽 콘크리트 목
	p.grain = _conc(0.34)
	p.rect_v(-240.0, -420.0, c.w + 480.0, 1000.0, CONCRETE.darkened(0.46), CONCRETE.darkened(0.14))
	for y in [-60.0, 96.0, 262.0, 430.0]:
		p.rect(-240.0, float(y), c.w + 480.0, 2.0, Color(0, 0, 0, 0.42))
		p.rect(-240.0, float(y) + 2.0, c.w + 480.0, 1.2, Color(0.25, 0.27, 0.26, 0.30))
	# 벽돌 우물. 아래로 갈수록 이끼 색이 짙다.
	_bricks(p, -240.0, 560.0, c.w + 480.0, full - 560.0, BRICK.darkened(0.04), rng, 52.0, 17.0)
	_bricks(p, -240.0, full, c.w + 480.0, gy - full + 10.0, BRICK.lerp(SLIME, 0.42).lightened(0.05), rng, 52.0, 17.0)
	p.grain = _conc(0.30)
	p.rect_v(-240.0, 548.0, c.w + 480.0, 20.0, CONCRETE.lightened(0.10), CONCRETE.darkened(0.36))
	BackdropProps.shade_below(p, -240.0, 568.0, c.w + 480.0, 34.0, 0.5)
	# 합류구 넷과 가운데 큰 눈
	_eye(p, Vector2(676.0, 1150.0), 150.0, rng)
	for e in [[Vector2(250.0, 340.0), 82.0, false, 210.0], [Vector2(1010.0, 196.0), 58.0, false, 160.0], [Vector2(1010.0, 610.0), 66.0, true, 130.0], [Vector2(150.0, 704.0), 54.0, true, 80.0], [Vector2(1060.0, 1690.0), 104.0, true, 320.0], [Vector2(196.0, 1846.0), 78.0, true, 260.0], [Vector2(960.0, 2060.0), 46.0, true, 130.0]]:
		_pipe_mouth(p, e[0], float(e[1]), bool(e[2]), float(e[3]), rng)
	# 만수위
	_water_mark(p, -240.0, c.w + 240.0, full, 190.0, rng, 1.0)
	_water_mark(p, -240.0, c.w + 240.0, full + 118.0, 120.0, rng, 0.6)
	# 둥근 벽의 그늘. 가운데가 밝고 양옆이 어둡다.
	p.grain = 0.0
	p.rect_h(-240.0, -420.0, 520.0, gy + 430.0, Color(0.006, 0.009, 0.010, 0.90), Color(0.006, 0.009, 0.010, 0.0))
	p.rect_h(c.w - 280.0, -420.0, 520.0, gy + 430.0, Color(0.006, 0.009, 0.010, 0.0), Color(0.006, 0.009, 0.010, 0.90))
	# 사다리와 배관
	p.grain = _metal()
	BackdropProps.ladder(p, 960.0, 700.0, 610.0, 30.0, STEEL)
	BackdropProps.ladder(p, 700.0, -300.0, 560.0, 30.0, STEEL.darkened(0.08))
	BackdropProps.tube_v(p, 1108.0, -300.0, 1900.0, 13.0, RUST.darkened(0.12))
	for y in [120.0, 520.0, 840.0, 1240.0, 1500.0]:
		BackdropProps.flange_v(p, 1108.0, float(y), 13.0, RUST.darkened(0.12))
	BackdropProps.elbow(p, Vector2(1108.0, 1600.0), 13.0, 28.0, 1.0, 1.0, RUST.darkened(0.16))
	# 바닥의 펌프. 물이 차면 이것이 빼낸다.
	MachineProps.pump_motor(p, 206.0, gy, 1.5, STEEL.darkened(0.16), RUST.darkened(0.2))
	BackdropProps.tube_v(p, 250.0, full + 120.0, gy - full - 190.0, 10.0, STEEL.darkened(0.14))
	p.grain = _conc(0.40)
	p.text(Vector2(356.0, 1462.0), "정션 P-3", 34.0, Color(0.300, 0.308, 0.276), 0.5, 2.0, 1.4, 0.55)
	p.text(Vector2(356.0, 1534.0), "만수위 주의", 22.0, Color(0.286, 0.294, 0.262), 0.5, 1.0, 1.0, 0.55)
	p.grain = 0.0
	# 맨홀에서 떨어지는 빛
	p.begin_light()
	p.glow(Vector2(640.0, -130.0), 330.0, 190.0, Color(1.0, 0.76, 0.48, 0.66), 1.3)
	p.shaft(Vector2(640.0, -160.0), PI * 0.5 + 0.02, 1500.0, 130.0, 380.0, Color(1.0, 0.78, 0.50, 0.24), 2.0, 1.4)
	p.shaft(Vector2(630.0, -160.0), PI * 0.5 + 0.004, 2500.0, 80.0, 330.0, Color(1.0, 0.80, 0.54, 0.13), 2.0, 0.55)
	p.glow(Vector2(626.0, gy - 90.0), 420.0, 330.0, Color(1.0, 0.76, 0.46, 0.13), 1.5)
	p.end_light()
	BackdropProps.caged_lamp(p, 396.0, 1956.0, gy, SODIUM, 0.75)
	BackdropProps.caged_lamp(p, 1110.0, 1990.0, gy, SODIUM, 0.42)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -420.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -420.0, gy + 200.0, 1.0)
	_quay(t, sk, -220.0, c.w + 220.0, gy, rng)
	t.begin_light()
	t.glow(Vector2(640.0, gy + 4.0), 300.0, 16.0, Color(1.0, 0.78, 0.50, 0.42))
	for k in 5:
		t.glow(Vector2(640.0 + (k % 2) * 24.0 - 12.0, gy + 106.0 + k * 10.0), 170.0 - k * 22.0, 3.6, Color(1.0, 0.80, 0.54, 0.40))
	t.end_light()
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		if w <= 125.0 or absf(pos.x - 640.0) < 5.0:
			sk.deck(t, pos.x, pos.y, w, true)
		else:
			_ledge(t, sk, pos, w, rng, pos.y > 1400.0)
	t.commit(c.host, 0, "ArtGround")

# 큰 합류구. 벽돌을 다섯 겹으로 둘러 눈동자처럼 보인다. 안쪽 물이 위의 빛을 받아 반짝인다.
static func _eye(p: MeshPainter, at: Vector2, r: float, rng: RandomNumberGenerator) -> void:
	p.grain = _conc(0.28)
	p.disc(at, r + 74.0, BRICK.darkened(0.55))
	_arch(p, at, r, 4, 15.0, 0.0, TAU, BRICK.lightened(0.10), rng)
	p.disc(at, r + 1.0, Color(0.018, 0.022, 0.023))
	for k in 3:
		var s: float = pow(0.70, k + 1)
		p.ring(at + Vector2(0.0, 7.0 * (k + 1)), r * s, r * s + 9.0, Color(0.078, 0.080, 0.070).darkened(0.18 * k), 34)
	p.oval(at + Vector2(0.0, r * 0.64), r * 0.66, r * 0.17, Color(0.052, 0.066, 0.066))
	p.begin_light()
	p.glow(at + Vector2(-8.0, r * 0.62), r * 0.52, 7.0, Color(1.0, 0.80, 0.54, 0.44))
	p.end_light()
	p.grain = _grime(0.50)
	_streak(p, at.x, at.y + r * 0.86, 190.0, 380.0, Color(SLIME.r, SLIME.g, SLIME.b, 0.95))
	p.grain = 0.0
	_streak(p, at.x - 3.0, at.y + r * 0.80, 56.0, 360.0, Color(0.230, 0.256, 0.240, 0.70))
	_streak(p, at.x + 2.0, at.y + r * 0.80, 18.0, 300.0, Color(0.360, 0.390, 0.360, 0.50))

# ── 배수 펌프장 ───────────────────────────────────────────
# 물길을 따라 걸름망, 펌프 홀, 방류 수문 순서로 지난다. 저격수는 머리 위를 지나는 굵은 관 위에 앉아 있다.
static func pump_station(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var ceil_y: float = 138.0
	var b: MeshPainter = c.layer(0.62)
	_river_view(b, c, gy, rng)
	b.commit(c.host, -20, "ArtSky")

	var p: MeshPainter = c.layer(0.0)
	# 벽. 취수구(150~470)와 방류구(5640~5960) 자리가 뚫려 있다.
	for e in [[-260.0, 150.0], [470.0, 5640.0], [5960.0, c.w + 260.0]]:
		p.grain = _conc(0.32)
		BackdropProps.concrete_wall(p, float(e[0]), ceil_y, float(e[1]) - float(e[0]), gy - ceil_y, CONCRETE, rng)
	for e in [[150.0, 470.0, 292.0], [5640.0, 5960.0, 262.0]]:
		p.rect_v(float(e[0]), ceil_y, float(e[1]) - float(e[0]), float(e[2]) - ceil_y, CONCRETE, CONCRETE.darkened(0.10))
	p.grain = _conc(0.28)
	p.rect_v(-260.0, -320.0, c.w + 520.0, ceil_y + 320.0 - 26.0, Color(0.018, 0.023, 0.024), Color(0.044, 0.054, 0.055))
	p.rect_v(-260.0, ceil_y - 26.0, c.w + 520.0, 28.0, CONCRETE.lightened(0.02), CONCRETE.darkened(0.42))
	BackdropProps.shade_below(p, -260.0, ceil_y + 2.0, c.w + 520.0, 60.0, 0.55)
	p.grain = _grime(0.44)
	p.rect_v(-260.0, ceil_y, c.w + 520.0, 170.0, Color(0.014, 0.020, 0.020, 0.46), Color(0.014, 0.020, 0.020, 0.0))
	p.rect_v(-260.0, gy - 130.0, c.w + 520.0, 130.0, Color(0.012, 0.016, 0.017, 0.0), Color(0.012, 0.016, 0.017, 0.55))
	p.grain = 0.0
	# 허리 높이의 도색 경계. 벽돌 대신 칠이 벗겨진 옛 설비실 벽이다.
	p.grain = _conc(0.40)
	for e in [[470.0, 3190.0], [3230.0, 5640.0]]:
		p.rect_v(float(e[0]), gy - 176.0, float(e[1]) - float(e[0]), 176.0, Color(0.104, 0.138, 0.132, 0.72), Color(0.060, 0.082, 0.080, 0.82))
		p.rect(float(e[0]), gy - 178.0, float(e[1]) - float(e[0]), 3.0, Color(0.170, 0.196, 0.184, 0.8))
	p.grain = 0.0
	_intake(p, 150.0, 470.0, 292.0, gy)
	_sluice(p, 5640.0, 5960.0, 262.0, gy)
	# 머리 위 굵은 관. 저격수 발판이 이 위에 얹힌다.
	_main_pipe(p, 1000.0, 2520.0, 380.0, gy, rng)
	_main_pipe(p, 3560.0, 5180.0, 380.0, gy, rng)
	# 펌프. 크기가 저마다 다르고 가운데 것이 가장 크다.
	_volute(p, Vector2(1690.0, gy - 124.0), 116.0, 380.0, gy, 1.0)
	_volute(p, Vector2(2468.0, gy - 86.0), 78.0, 380.0, gy, -1.0)
	_volute(p, Vector2(4330.0, gy - 146.0), 138.0, 380.0, gy, 1.0)
	_volute(p, Vector2(5260.0, gy - 84.0), 76.0, 380.0, gy, -1.0)
	p.grain = _metal()
	MachineProps.pump_motor(p, 1240.0, gy, 1.2, STEEL.darkened(0.05), Color(0.20, 0.17, 0.10))
	MachineProps.pump_motor(p, 3420.0, gy, 1.35, STEEL.darkened(0.08), Color(0.20, 0.17, 0.10))
	_gauge_panel(p, 700.0, gy, 178.0, rng)
	_gauge_panel(p, 2060.0, gy, 212.0, rng)
	_gauge_panel(p, 3010.0, gy, 120.0, rng)
	_gauge_panel(p, 4680.0, gy, 190.0, rng)
	BackdropProps.cable_tray(p, 470.0, 214.0, 5170.0, Color(0.100, 0.116, 0.116), rng, 3)
	p.grain = 0.0
	p.text(Vector2(1016.0, 236.0), "배수 펌프", 40.0, Color(0.262, 0.280, 0.262), 0.5, 3.0, 1.6, 0.55)
	p.text(Vector2(1016.0, 288.0), "B2", 30.0, Color(0.250, 0.266, 0.248), 0.5, 2.0, 1.4, 0.55)
	p.text(Vector2(3800.0, 226.0), "B2", 88.0, Color(0.222, 0.238, 0.226), 0.5, 4.0, 4.0, 0.55)
	for e in [[789.0, 0.60, 126.0], [1690.0, 1.0, 104.0], [2166.0, 0.0, 126.0], [3070.0, 0.70, 112.0], [3680.0, 0.0, 104.0], [4330.0, 1.0, 92.0], [4776.0, 0.45, 126.0], [5440.0, 0.55, 118.0]]:
		if float(e[1]) > 0.0:
			BackdropProps.pendant_lamp(p, float(e[0]), ceil_y, float(e[2]), SODIUM, STEEL, gy, float(e[1]), 250.0)
		else:
			BackdropProps.pendant_lamp(p, float(e[0]), ceil_y, float(e[2]), Color(0.10, 0.10, 0.09), STEEL.darkened(0.15), gy, 0.0, 10.0)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	_sump_floor(t, sk, -220.0, c.w + 220.0, gy, rng)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		t.grain = _metal()
		if pos.y < 360.0 and pos.x > 1400.0 and absf(pos.x - 3060.0) > 5.0:
			# 관 위에 얹은 안장
			for side in [-1.0, 1.0]:
				t.rect_v(pos.x + float(side) * (w * 0.5 - 16.0) - 6.0, pos.y + 10.0, 12.0, 22.0, STEEL.lightened(0.05), STEEL.darkened(0.4))
			sk.deck(t, pos.x, pos.y, w, false)
		elif pos.y < 440.0:
			for k in [0.10, 0.90]:
				t.rect_h(pos.x - w * 0.5 + w * float(k) - 1.5, ceil_y, 3.0, pos.y - ceil_y - 10.0, STEEL.darkened(0.12), STEEL.darkened(0.5))
			sk.deck(t, pos.x, pos.y, w, false)
		else:
			_valve_stand(t, pos, w, gy)
			sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 뚫린 자리 너머의 강과 도시 불빛. 불빛이 물에 길게 비친다.
static func _river_view(p: MeshPainter, c: RoomCtx, gy: float, rng: RandomNumberGenerator) -> void:
	for wx in [310.0, 5800.0]:
		var cx: float = _par(c, 0.62, float(wx))
		p.fog(Color.BLACK, 0.0)
		p.grain = 0.0
		p.sky(cx - 460.0, 60.0, 920.0, 640.0, [[0.0, Color(0.020, 0.034, 0.060)], [0.52, Color(0.052, 0.076, 0.104)], [0.70, Color(0.150, 0.150, 0.140)], [1.0, Color(0.150, 0.150, 0.140)]])
		p.begin_light()
		p.glow(Vector2(cx + 60.0, 470.0), 420.0, 110.0, Color(0.55, 0.38, 0.22, 0.42), 1.5)
		p.end_light()
		SkyKit.city(p, cx - 460.0, cx + 460.0, 486.0, 34.0, 118.0, Color(0.076, 0.098, 0.116), Color(1.0, 0.80, 0.52, 0.8), rng, 0.24, 0.62)
		p.rect_v(cx - 460.0, 484.0, 920.0, gy - 400.0, Color(0.090, 0.104, 0.112), Color(0.024, 0.032, 0.040))
		p.begin_light()
		for k in 16:
			var lx: float = cx + rng.randf_range(-400.0, 400.0)
			var l: float = rng.randf_range(16.0, 60.0)
			p.glow(Vector2(lx, 492.0 + l * 0.5), 5.0, l, Color(1.0, 0.76, 0.46, rng.randf_range(0.14, 0.40)), 1.2)
		p.end_light()

# 취수구의 걸름망과 긁개
static func _intake(p: MeshPainter, x0: float, x1: float, y0: float, gy: float) -> void:
	p.grain = _metal()
	p.rect_h(x0 - 14.0, y0 - 14.0, 24.0, gy - y0 + 14.0, STEEL.lightened(0.08), STEEL.darkened(0.45))
	p.rect_h(x1 - 10.0, y0 - 14.0, 24.0, gy - y0 + 14.0, STEEL.lightened(0.02), STEEL.darkened(0.55))
	p.rect_v(x0 - 14.0, y0 - 22.0, x1 - x0 + 28.0, 22.0, STEEL.lightened(0.12), STEEL.darkened(0.35))
	p.grain = 0.0
	# 비스듬한 살. 세로 창살로 보이지 않게 눕혀 놓았다.
	var k: float = -260.0
	while k < x1 - x0:
		var a: Vector2 = Vector2(x0 + maxf(0.0, k), gy + minf(0.0, k))
		var top: float = minf(x1 - x0, k + (gy - y0) * 0.62)
		if top > maxf(0.0, k):
			p.line(Vector2(x0 + maxf(0.0, k), gy - (maxf(0.0, k) - k) / 0.62), Vector2(x0 + top, gy - (top - k) / 0.62), 3.0, Color(0.050, 0.060, 0.062))
		k += 23.0 if a.x > 0.0 else 23.0
	for y in [y0 + 74.0, y0 + 190.0]:
		p.rect_v(x0, float(y), x1 - x0, 9.0, STEEL.darkened(0.10), STEEL.darkened(0.55))
	p.rect_v(x0 + 46.0, y0 + 58.0, 160.0, 26.0, Color(0.230, 0.196, 0.110), Color(0.110, 0.092, 0.056))
	for e in [x0 + 70.0, x0 + 178.0]:
		p.rect(float(e), y0, 3.0, 58.0, STEEL.darkened(0.2))

# 방류 수문. 나사 기둥 둘로 들어 올린 철문 아래로 강이 보인다.
static func _sluice(p: MeshPainter, x0: float, x1: float, y0: float, gy: float) -> void:
	p.grain = _metal()
	p.rect_v(x0, y0, x1 - x0, 112.0, Color(0.150, 0.172, 0.172), Color(0.086, 0.100, 0.102))
	for k in 3:
		p.rect_v(x0, y0 + 14.0 + k * 34.0, x1 - x0, 10.0, Color(0.190, 0.214, 0.212), Color(0.084, 0.098, 0.100))
	p.rect_v(x0, y0 + 106.0, x1 - x0, 8.0, Color(0.110, 0.126, 0.126), Color(0.040, 0.048, 0.050))
	for sx in [x0 + 78.0, x1 - 92.0]:
		p.rect_h(float(sx), 146.0, 14.0, y0 - 140.0, STEEL.lightened(0.18), STEEL.darkened(0.40))
		var y: float = 152.0
		while y < y0:
			p.rect(float(sx), y, 14.0, 1.6, Color(0, 0, 0, 0.36))
			y += 7.0
		p.rect_v(float(sx) - 16.0, 176.0, 46.0, 24.0, STEEL.lightened(0.10), STEEL.darkened(0.42))
	p.rect_h(x0 - 16.0, y0 - 20.0, 26.0, gy - y0 + 20.0, STEEL.lightened(0.08), STEEL.darkened(0.45))
	p.rect_h(x1 - 10.0, y0 - 20.0, 26.0, gy - y0 + 20.0, STEEL.lightened(0.02), STEEL.darkened(0.55))
	p.rect_v(x0 - 16.0, y0 - 26.0, x1 - x0 + 32.0, 20.0, STEEL.lightened(0.12), STEEL.darkened(0.35))
	BackdropProps.railing(p, x0 + 10.0, gy, x1 - x0 - 20.0, 60.0, STEEL.darkened(0.10), 82.0)
	p.grain = 0.0

static func _main_pipe(p: MeshPainter, x0: float, x1: float, y: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.22)
	var col: Color = Color(0.150, 0.180, 0.178)
	BackdropProps.shade_below(p, x0, y + 22.0, x1 - x0, 40.0, 0.42)
	BackdropProps.tube_h(p, x0, y, x1 - x0, 25.0, col)
	var fx: float = x0 + rng.randf_range(90.0, 200.0)
	while fx < x1 - 60.0:
		BackdropProps.flange_h(p, fx, y, 25.0, col)
		p.rect_h(fx + 40.0, 138.0, 4.0, y - 160.0, STEEL.darkened(0.2), STEEL.darkened(0.55))
		fx += rng.randf_range(230.0, 460.0)
	for e in [[x0, -1.0], [x1, 1.0]]:
		BackdropProps.elbow(p, Vector2(float(e[0]), y), 25.0, 44.0, float(e[1]), 1.0, col)
		BackdropProps.tube_v(p, float(e[0]) + float(e[1]) * 44.0, y + 44.0, gy - y - 44.0, 25.0, col.darkened(0.08))
		BackdropProps.flange_v(p, float(e[0]) + float(e[1]) * 44.0, gy - 74.0, 25.0, col)

# 달팽이 모양 펌프. 위로 빠지는 관이 머리 위 굵은 관에 물린다.
static func _volute(p: MeshPainter, at: Vector2, r: float, pipe_y: float, gy: float, dir: float) -> void:
	var col: Color = Color(0.168, 0.200, 0.196)
	p.grain = _metal(0.20)
	var ox: float = at.x + dir * r * 0.86
	BackdropProps.tube_v(p, ox, pipe_y + 14.0, at.y - pipe_y - 4.0, r * 0.24, col.darkened(0.05))
	BackdropProps.flange_v(p, ox, pipe_y + 40.0, r * 0.24, col)
	# 받침
	p.poly_v(PackedVector2Array([Vector2(at.x - r * 0.72, gy - 14.0), Vector2(at.x - r * 0.40, at.y + r * 0.5), Vector2(at.x + r * 0.40, at.y + r * 0.5), Vector2(at.x + r * 0.72, gy - 14.0)]), at.y, col.darkened(0.30), gy, col.darkened(0.62), 1.0)
	p.rect_v(at.x - r * 0.98, gy - 15.0, r * 1.96, 15.0, CONCRETE.lightened(0.05), CONCRETE.darkened(0.45))
	# 소용돌이 몸통. 바깥 반지름이 돌수록 커진다.
	var n: int = 40
	var outer: PackedVector2Array = PackedVector2Array()
	for k in n + 1:
		var a: float = TAU * k / n
		var rr: float = r * (0.80 + 0.30 * float(k) / n)
		outer.append(at + Vector2(cos(a) * dir, sin(a)) * rr)
	p.poly_v(outer, at.y - r, col.lightened(0.13), at.y + r, col.darkened(0.50), 1.2)
	for ring in [[0.86, 0.10], [0.70, 0.05]]:
		var arc: PackedVector2Array = PackedVector2Array()
		for k in 25:
			var a: float = PI * 1.02 + PI * 0.86 * k / 24.0
			arc.append(at + Vector2(cos(a), sin(a)) * r * float(ring[0]))
		p.path(arc, 3.0, Color(col.r * 1.9, col.g * 1.9, col.b * 1.9, 0.30))
	# 가운데 덮개와 볼트. 축이 눈동자처럼 보인다.
	p.ring(at, r * 0.50, r * 0.62, col.darkened(0.30), 40)
	p.ring(at, r * 0.58, r * 0.62, col.lightened(0.16), 40)
	p.disc(at, r * 0.50, col.darkened(0.12))
	for k in 12:
		p.disc(at + Vector2.from_angle(TAU * k / 12.0 + 0.13) * r * 0.56, maxf(2.2, r * 0.026), col.lightened(0.26))
	p.disc(at, r * 0.26, col.darkened(0.50))
	p.disc(at, r * 0.19, col.lightened(0.10))
	p.disc(at, r * 0.08, Color(0.030, 0.036, 0.037))
	p.grain = 0.0
	p.glow(at + Vector2(-r * 0.30, -r * 0.56), r * 0.46, r * 0.26, Color(0.80, 0.70, 0.52, 0.15), 1.4)

# 계기반. 바늘 계기 몇 개만 있고 화면은 없다.
static func _gauge_panel(p: MeshPainter, x: float, gy: float, w: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.20)
	var col: Color = Color(0.150, 0.176, 0.172)
	p.rect_v(x, gy - 214.0, w, 210.0, col.lightened(0.06), col.darkened(0.46))
	p.rect_v(x - 4.0, gy - 219.0, w + 8.0, 8.0, col.lightened(0.18), col.darkened(0.20))
	p.rect(x + w * 0.62, gy - 128.0, 1.5, 120.0, Color(0, 0, 0, 0.5))
	p.grain = 0.0
	var gx: float = x + 26.0
	while gx < x + w - 18.0:
		var r: float = rng.randf_range(12.0, 18.0)
		var at: Vector2 = Vector2(gx + r * 0.4, gy - 178.0 + rng.randf_range(-5.0, 9.0))
		p.disc(at, r + 3.0, col.darkened(0.45))
		p.disc(at, r, Color(0.420, 0.392, 0.320))
		p.line(at, at + Vector2.from_angle(rng.randf_range(-2.6, -0.5)) * r * 0.78, 1.8, Color(0.06, 0.07, 0.07))
		gx += r * 2.0 + rng.randf_range(14.0, 26.0)
	for k in int(w / 34.0):
		p.rect(x + 14.0 + k * 32.0, gy - 126.0, 16.0, 6.0, col.lightened(0.10).darkened(rng.randf_range(0.0, 0.4)))

# 발판을 받치는 밸브 단. 굵은 밸브 몸통과 손잡이가 아래에 있다.
static func _valve_stand(p: MeshPainter, pos: Vector2, w: float, gy: float) -> void:
	p.grain = _metal()
	for side in [-1.0, 1.0]:
		p.line(Vector2(pos.x + float(side) * (w * 0.5 - 10.0), pos.y + 10.0), Vector2(pos.x + float(side) * (w * 0.5 - 2.0), gy), 5.0, STEEL.darkened(0.22))
	var cx: float = pos.x + 8.0
	BackdropProps.tube_v(p, cx, pos.y + 12.0, gy - pos.y - 12.0, 12.0, STEEL.darkened(0.34))
	BackdropProps.flange_v(p, cx, gy - 44.0, 12.0, STEEL.darkened(0.30))
	p.ring(Vector2(cx - 34.0, gy - 58.0), 12.0, 16.0, STEEL.darkened(0.10), 24)
	for k in 3:
		var d: Vector2 = Vector2.from_angle(PI * k / 3.0 + 0.3) * 13.0
		p.line(Vector2(cx - 34.0, gy - 58.0) - d, Vector2(cx - 34.0, gy - 58.0) + d, 2.4, STEEL.darkened(0.16))
	p.rect(cx - 34.0, gy - 60.0, 26.0, 4.0, STEEL.darkened(0.24))
	p.grain = 0.0

# 바닥판과 그 아래 집수조. 관이 물속으로 내려가고 등빛이 물에 번진다.
static func _sump_floor(p: MeshPainter, sk: TerrainSkin, x0: float, x1: float, gy: float, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	p.grain = _conc(0.30)
	p.rect_v(x0, gy, w, 34.0, sk.top.darkened(0.22), sk.top.darkened(0.52))
	var jx: float = x0 + 60.0
	while jx < x1:
		if rng.randf() < 0.36:
			# 배수 격자
			p.rect(jx, gy + 7.0, 74.0, 9.0, Color(0.018, 0.022, 0.023))
			for k in 9:
				p.rect(jx + 3.0 + k * 8.0, gy + 7.0, 3.0, 9.0, sk.top.darkened(0.40))
		else:
			p.line(Vector2(jx, gy + 3.0), Vector2(jx - 11.0, gy + 34.0), 1.4, Color(0, 0, 0, 0.36))
		jx += rng.randf_range(130.0, 260.0)
	p.rect_v(x0, gy + 34.0, w, 6.0, sk.body.lightened(0.10), sk.body.darkened(0.35))
	p.rect_v(x0, gy + 40.0, w, 66.0, Color(0.012, 0.016, 0.017), Color(0.034, 0.044, 0.046))
	p.grain = _metal()
	var px: float = x0 + rng.randf_range(80.0, 240.0)
	while px < x1:
		var r: float = rng.randf_range(9.0, 17.0)
		BackdropProps.tube_v(p, px, gy + 40.0, 96.0, r, Color(0.074, 0.088, 0.090))
		BackdropProps.flange_v(p, px, gy + 58.0, r, Color(0.074, 0.088, 0.090))
		p.grain = 0.0
		p.oval(Vector2(px, gy + 108.0), r * 2.6, 3.0, Color(0.110, 0.126, 0.122, 0.55))
		p.grain = _metal()
		px += rng.randf_range(240.0, 560.0)
	p.grain = 0.0
	p.rect_v(x0, gy + 106.0, w, 190.0, Color(0.040, 0.060, 0.064, 0.80), Color(0.010, 0.015, 0.018, 1.0))
	p.rect(x0, gy + 106.0, w, 1.6, Color(0.150, 0.170, 0.162, 0.75))
	for k in int(w / 170.0):
		p.glow(Vector2(rng.randf_range(x0, x1), gy + rng.randf_range(114.0, 176.0)), rng.randf_range(50.0, 150.0), rng.randf_range(2.5, 6.0), Color(0.40, 0.32, 0.20, 0.22), 1.3)
	sk.lip(p, x0, gy, w)
