class_name Vaults
extends RefCounted

# 데이터 센터(고정 화면), 도면에 없는 층, SENTINEL 격납고(보스, 따라가는 화면). 막3 색은 Servers.gd 와 같다.
# 도면에 없는 층의 작업등 하나만 따뜻한 백색이다. 이 막에서 따뜻한 빛은 이것뿐이다.

const ICE: Color = Color(0.812, 0.851, 0.961)
const AIR: Color = Color(0.074, 0.106, 0.188)
const STEEL: Color = Color(0.170, 0.193, 0.250)
const PANEL: Color = Color(0.124, 0.143, 0.192)
const RACK: Color = Color(0.092, 0.107, 0.148)
const WARM: Color = Color(0.941, 0.847, 0.690)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_datacenter:0":
			datacenter(c)
		"route_hidden:0":
			unlisted_floor(c)
		"route_lab:0":
			hangar(c)
		_:
			return false
	return true

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# 매단 발판. 줄은 위로 가며 어둠에 묻힌다(발판이 많은 방에서 세로줄이 화면을 가르지 않게).
static func _hung(t: MeshPainter, sk: TerrainSkin, c: RoomCtx, fade: float) -> void:
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		if pos.y > c.gy - 8.0:
			continue
		for k in [0.10, 0.90]:
			var x: float = pos.x - w * 0.5 + w * float(k) - 2.0
			if pos.y > c.gy - 130.0:
				t.rect_h(x, pos.y + 12.0, 6.0, c.gy - pos.y - 12.0, STEEL.darkened(0.30), STEEL.darkened(0.60))
			else:
				t.rect_v(x, pos.y - fade, 3.0, fade - 8.0, _a(STEEL.darkened(0.24), 0.0), _a(STEEL.darkened(0.24), 0.95))
		sk.deck(t, pos.x, pos.y, w, false)

# ── 데이터 센터 ───────────────────────────────────────────
# 둥근 방을 안에서 본 모습. 랙이 층층이 원을 그리며 서 있고, 가운데 천장 광창 아래로 광섬유 줄기가 내려온다.

# 원통 안쪽 벽의 한 점(각도, 높이)이 화면에서 놓이는 자리. 가운데가 가장 멀다.
static func _cyl(a: float, h: float) -> Vector2:
	var s: float = 1350.0 / (1.35 + cos(a))
	return Vector2(960.0 + sin(a) * s, 430.0 + h * s)

static func datacenter(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var p: MeshPainter = c.layer(0.0)
	p.sky(-260.0, -260.0, c.w + 520.0, 1300.0, [[0.0, Color(0.030, 0.035, 0.054)], [0.4, Color(0.052, 0.061, 0.088)], [0.8, Color(0.044, 0.052, 0.076)], [1.0, Color(0.020, 0.024, 0.036)]])
	var tiers: Array = [[-0.94, -0.53], [-0.50, -0.15], [-0.12, 0.21], [0.24, 0.575]]
	var n: int = 30
	# 바닥과 천장의 둥근 면
	for k in n:
		var a0: float = lerpf(-1.62, 1.62, float(k) / n)
		var a1: float = lerpf(-1.62, 1.62, float(k + 1) / n)
		var f0: Vector2 = _cyl(a0, 0.575)
		var f1: Vector2 = _cyl(a1, 0.575)
		var lit: float = 0.30 + 0.70 * pow(cos((a0 + a1) * 0.25), 3.0)
		p.quad(f0, f1, Vector2(lerpf(f1.x, 960.0, -0.16), gy + 60.0), Vector2(lerpf(f0.x, 960.0, -0.16), gy + 60.0), Color(0.150, 0.171, 0.226) * lit, Color(0.150, 0.171, 0.226) * lit, Color(0.080, 0.092, 0.126) * lit, Color(0.080, 0.092, 0.126) * lit)
	for ti in tiers.size():
		var h0: float = float(tiers[ti][0])
		var h1: float = float(tiers[ti][1])
		for k in n:
			var a0: float = lerpf(-1.62, 1.62, float(k) / n)
			var a1: float = lerpf(-1.62, 1.62, float(k + 1) / n)
			var am: float = (a0 + a1) * 0.5
			var lit: float = 0.34 + 0.86 * pow(maxf(0.0, cos(am * 0.86)), 2.4)
			var q0: Vector2 = _cyl(a0, h0 + 0.05)
			var q1: Vector2 = _cyl(a1, h0 + 0.05)
			var q2: Vector2 = _cyl(a1, h1)
			var q3: Vector2 = _cyl(a0, h1)
			var col: Color = RACK.lightened(0.10) * lit
			col.a = 1.0
			p.quad(q0, q1, q2, q3, col.lightened(0.05), col.lightened(0.05), col.darkened(0.42), col.darkened(0.42))
			# 랙 문의 단. 층마다 같은 높이에서 이어져 원을 그린다.
			for r in [0.22, 0.44, 0.60, 0.82]:
				p.line(q0.lerp(q3, float(r)), q1.lerp(q2, float(r)), 3.2, Color(0.010, 0.013, 0.021, 0.62))
			p.line(q1, q2, 2.6, Color(0.010, 0.013, 0.021, 0.66))
			for r in [0.33, 0.52, 0.71]:
				if rng.randf() < 0.46:
					var u0: float = rng.randf_range(0.10, 0.45)
					var u1: float = u0 + rng.randf_range(0.14, 0.40)
					var l0: Vector2 = q0.lerp(q3, float(r))
					var l1: Vector2 = q1.lerp(q2, float(r))
					p.begin_light(MeshPainter.LED if rng.randf() < 0.24 else MeshPainter.STEADY, rng.randf())
					p.line(l0.lerp(l1, u0), l0.lerp(l1, u1), 2.4, _a(ICE, 0.62 * lit * rng.randf_range(0.5, 1.0)))
					p.end_light()
			# 층 바닥 판과 난간
			var g0: Vector2 = _cyl(a0, h1)
			var g1: Vector2 = _cyl(a1, h1)
			if ti < 3:
				var d0: Vector2 = _cyl(a0, h1 + 0.032)
				var d1: Vector2 = _cyl(a1, h1 + 0.032)
				var sc: Color = STEEL * (0.42 + 0.62 * lit)
				sc.a = 1.0
				p.quad(g0, g1, d1, d0, sc.darkened(0.20), sc.darkened(0.20), sc.darkened(0.62), sc.darkened(0.62))
				p.line(_cyl(a0, h1 - 0.055), _cyl(a1, h1 - 0.055), 2.0, _a(sc.darkened(0.06), 0.9))
	# 랙 사이 통로 하나. 유리벽 너머로 다른 랙실이 이어진다.
	Servers.aisle(p, 688.0, 54.0, 604.0, 770.0, 0.80)
	# 천장 광창
	p.oval(Vector2(960.0, -76.0), 452.0, 84.0, Color(0.026, 0.031, 0.047))
	p.oval(Vector2(960.0, -80.0), 408.0, 68.0, STEEL.darkened(0.30))
	_skylight(p, Vector2(960.0, -82.0), 372.0, 56.0)
	p.begin_light()
	p.glow(Vector2(960.0, -60.0), 760.0, 250.0, _a(ICE, 0.42), 1.5)
	p.shaft(Vector2(960.0, -70.0), PI * 0.5, gy + 60.0, 560.0, 1050.0, _a(ICE, 0.23), 1.4, 0.9)
	p.shaft(Vector2(960.0, -70.0), PI * 0.5, gy + 20.0, 260.0, 420.0, _a(ICE, 0.15), 1.4, 0.8)
	p.glow(Vector2(960.0, gy - 6.0), 620.0, 54.0, _a(ICE, 0.34), 1.2)
	p.end_light()
	_fiber_stem(p, rng)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = Servers.skin()
	var t: MeshPainter = c.layer(0.0)
	Watch._ground(t, sk, c)
	_hung(t, sk, c, 150.0)
	t.commit(c.host, 0, "ArtGround")

# 천장의 둥근 광창. 유리는 살로 나뉘고 둘레에 등이 박혀 있다.
static func _skylight(p: MeshPainter, at: Vector2, rx: float, ry: float) -> void:
	p.oval(at, rx, ry, Color(0.250, 0.282, 0.362))
	p.begin_light()
	p.oval(at, rx * 0.98, ry * 0.96, _a(ICE, 0.16))
	p.glow(at + Vector2(0.0, ry * 0.3), rx * 0.9, ry * 1.1, _a(ICE, 0.22), 1.2)
	p.end_light()
	for k in 7:
		var u: float = -0.84 + 0.28 * k
		var hh: float = ry * sqrt(1.0 - u * u)
		p.line(at + Vector2(u * rx, -hh), at + Vector2(u * rx * 1.03, hh), 4.0, Color(0.050, 0.058, 0.082))
	p.rect(at.x - rx, at.y - 2.0, rx * 2.0, 4.0, Color(0.050, 0.058, 0.082))
	p.begin_light()
	for k in 18:
		var a: float = TAU * (k + 0.5) / 18.0
		if sin(a) < -0.35:
			continue
		var q: Vector2 = at + Vector2(cos(a) * rx * 1.06, sin(a) * ry * 1.12)
		p.oval(q, 9.0, 3.6, _a(ICE, 0.90))
		p.glow(q, 34.0, 16.0, _a(ICE, 0.40))
	p.end_light()

# 광섬유 줄기. 가운데가 조여 있고 층마다 가지가 갈라져 랙으로 들어간다.
static func _fiber_stem(p: MeshPainter, rng: RandomNumberGenerator) -> void:
	var cx: float = 960.0
	# 층으로 갈라지는 가지
	for e in [[128.0, -0.53, 7], [340.0, -0.15, 6], [546.0, 0.21, 5]]:
		var y: float = float(e[0])
		for side in [-1.0, 1.0]:
			for k in int(e[2]):
				var a: float = float(side) * lerpf(0.26, 1.30, (k + rng.randf_range(0.1, 0.9)) / float(e[2]))
				var to: Vector2 = _cyl(a, float(e[1]) + 0.018)
				var from: Vector2 = Vector2(cx + float(side) * 24.0, y - rng.randf_range(0.0, 34.0))
				var pts: PackedVector2Array = PackedVector2Array()
				var c0: Vector2 = from + Vector2(float(side) * absf(to.x - from.x) * 0.34, 70.0)
				var c1: Vector2 = to + Vector2(-float(side) * absf(to.x - from.x) * 0.30, 74.0)
				for q in 15:
					pts.append(from.bezier_interpolate(c0, c1, to, q / 14.0))
				p.path(pts, rng.randf_range(2.0, 3.8), Color(0.070, 0.082, 0.114))
				p.begin_light()
				p.path(pts, 1.0, _a(ICE, rng.randf_range(0.12, 0.34)))
				p.end_light()
	var strands: int = 20
	for k in strands:
		var u: float = (k + 0.5) / strands * 2.0 - 1.0
		var ph: float = rng.randf() * TAU
		var pts: PackedVector2Array = PackedVector2Array()
		for q in 25:
			var y: float = lerpf(-90.0, 792.0, q / 24.0)
			var tight: float = 34.0 + 40.0 * pow(absf(y - 400.0) / 480.0, 2.0)
			pts.append(Vector2(cx + sin(u * PI * 0.5 + 0.16 * sin(y * 0.008 + ph)) * tight, y))
		var shade: float = 1.0 - 0.55 * absf(u - 0.10)
		p.path(pts, 7.4, Color(0.150, 0.172, 0.230) * shade + Color(0, 0, 0, 1.0))
		if k % 3 == 0:
			p.begin_light()
			p.path(pts, 1.4, _a(ICE, 0.46 * shade))
			p.end_light()
	# 바닥 받침
	p.oval(Vector2(cx, 800.0), 150.0, 22.0, STEEL.darkened(0.52))
	p.oval(Vector2(cx, 794.0), 132.0, 18.0, STEEL.darkened(0.22))
	p.oval(Vector2(cx, 792.0), 104.0, 12.0, STEEL.darkened(0.60))
	for y in [128.0, 340.0, 546.0]:
		var hw: float = 41.0 + 40.0 * pow(absf(float(y) - 400.0) / 480.0, 2.0)
		p.rect_v(cx - hw, float(y) - 13.0, hw * 2.0, 26.0, STEEL.lightened(0.10), STEEL.darkened(0.50))
		p.rect(cx - hw, float(y) - 13.0, hw * 2.0, 2.0, STEEL.lightened(0.26))
		p.begin_light()
		p.rect(cx - 15.0, float(y) - 3.0, 30.0, 5.0, _a(ICE, 0.62))
		p.end_light()

# ── 도면에 없는 층 ────────────────────────────────────────
# 마감하다 만 콘크리트 층. 덮개를 씌운 장비들이 서 있고, 누가 켜 두고 간 작업등 하나가 있다.
static func unlisted_floor(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var raw: Color = Color(0.122, 0.130, 0.152)
	# 천장 틈 너머, 위층 서버실의 바닥 밑 배선
	var b: MeshPainter = c.layer(0.20)
	var holes: Array = [[940.0, 1260.0], [2080.0, 2330.0], [3180.0, 3560.0]]
	for e in holes:
		var v: Vector2 = c.behind(0.20, float(e[0]), float(e[1]))
		b.rect_v(v.x, 60.0, v.y, 170.0, Color(0.018, 0.021, 0.032), Color(0.052, 0.060, 0.084))
		for k in 8:
			b.cable(Vector2(v.x, 92.0 + k * 10.0), Vector2(v.x + v.y, 96.0 + k * 10.0), rng.randf_range(8.0, 30.0), rng.randf_range(4.0, 8.0), Color(0.092, 0.106, 0.146).darkened(rng.randf_range(0.0, 0.4)), 14)
		b.begin_light()
		b.glow(Vector2(c.par(0.20, (float(e[0]) + float(e[1])) * 0.5), 110.0), 170.0, 60.0, _a(ICE, 0.30))
		b.end_light()
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	p.grain = _conc(0.40)
	BackdropProps.concrete_wall(p, -260.0, 210.0, c.w + 520.0, gy - 210.0, raw, rng)
	var x: float = -260.0
	for e in holes + [[c.w + 260.0, c.w + 260.0]]:
		p.rect_v(x, -400.0, float(e[0]) - x, 612.0, Color(0.028, 0.030, 0.037), raw.darkened(0.42))
		x = float(e[1])
	p.grain = 0.0
	for e in holes:
		_broken_slab(p, float(e[0]), float(e[1]), 210.0, raw, rng)
	# 거푸집 이음과 고정 구멍
	for y in [330.0, 452.0]:
		p.rect(-260.0, float(y), c.w + 520.0, 2.0, Color(0, 0, 0, 0.30))
	x = 40.0
	while x < c.w:
		for y in [268.0, 392.0, 520.0]:
			p.disc(Vector2(x, float(y)), 4.6, Color(0.050, 0.054, 0.066))
			p.ring(Vector2(x, float(y)), 4.6, 6.4, Color(0.176, 0.186, 0.212, 0.6), 12)
		x += rng.randf_range(150.0, 250.0)
	# 왼쪽은 맨 벽이다. 오른쪽으로 갈수록 배선과 틀, 표시가 늘어난다.
	for e in [[1120.0, 1900.0, 236.0], [1760.0, 3000.0, 254.0], [2480.0, 4500.0, 240.0], [3040.0, 4500.0, 272.0]]:
		BackdropProps.tube_h(p, float(e[0]), float(e[2]), float(e[1]) - float(e[0]), 6.0, Color(0.150, 0.162, 0.196))
	for e in [[1500.0, 236.0], [2700.0, 254.0]]:
		BackdropProps.tube_v(p, float(e[0]) + 62.0, float(e[1]), gy - float(e[1]), 5.0, Color(0.136, 0.148, 0.182))
	for e in [[1840.0, 3.0], [2920.0, 4.0], [3330.0, 5.0], [3900.0, 5.0]]:
		_chalk(p, Vector2(float(e[0]), 366.0), int(e[1]), rng)
	_stud_frame(p, 3000.0, 300.0, 330.0, gy)
	_stud_frame(p, 3760.0, 280.0, 460.0, gy)
	BackdropProps.scaffold(p, 2330.0, 330.0, 210.0, gy, Color(0.150, 0.162, 0.194))
	BackdropProps.ladder(p, 3540.0, 214.0, gy - 214.0, 40.0, Color(0.140, 0.152, 0.184))
	# 덮개를 씌운 장비. 모양이 저마다 다르다.
	for e in [[96.0, 232.0, 176.0, 0], [820.0, 150.0, 262.0, 1], [1034.0, 300.0, 208.0, 0], [1770.0, 340.0, 230.0, 2], [2150.0, 140.0, 286.0, 1], [2880.0, 270.0, 190.0, 0], [3380.0, 130.0, 250.0, 1], [3610.0, 330.0, 214.0, 2], [4130.0, 260.0, 260.0, 0]]:
		_tarp(p, float(e[0]), gy, float(e[1]), float(e[2]), int(e[3]), rng)
	_work_light(p, 640.0, gy)
	for e in [[1500.0, 0.0], [2700.0, 0.0]]:
		_alcove(p, float(e[0]), gy)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = TerrainSkin.of(Color(0.236, 0.250, 0.286), Color(0.104, 0.112, 0.134), Color(0.90, 0.94, 1.0), _conc(0.34))
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	t.grain = _conc(0.40)
	t.rect_v(-220.0, gy, c.w + 440.0, 34.0, sk.top.darkened(0.30), sk.top.darkened(0.60))
	t.rect_v(-220.0, gy + 34.0, c.w + 440.0, 170.0, Color(0.050, 0.054, 0.066), Color(0.016, 0.018, 0.024))
	t.grain = 0.0
	# 슬래브 밑으로 삐져나온 철근과 거푸집 받침
	x = -180.0
	while x < c.w + 160.0:
		var rw: float = rng.randf_range(60.0, 190.0)
		t.rect_v(x, gy + 34.0, rw, 9.0, Color(0.130, 0.128, 0.128), Color(0.050, 0.050, 0.052))
		for k in rng.randi_range(2, 5):
			t.line(Vector2(x + rw * rng.randf(), gy + 43.0), Vector2(x + rw * rng.randf(), gy + 43.0 + rng.randf_range(14.0, 40.0)), 2.4, Color(0.110, 0.104, 0.102))
		x += rw + rng.randf_range(110.0, 420.0)
	# 바닥에 풀어 놓은 전선
	for k in 7:
		var cx: float = 1240.0 + k * 440.0 + rng.randf_range(-90.0, 90.0)
		t.cable(Vector2(cx, gy + 5.0), Vector2(cx + rng.randf_range(160.0, 380.0), gy + 6.0), rng.randf_range(4.0, 11.0), 3.4, Color(0.050, 0.055, 0.070), 12)
	sk.lip(t, -220.0, gy, c.w + 440.0)
	t.commit(c.host, 0, "ArtGround")

# 뜯긴 슬래브 가장자리와 드러난 철근
static func _broken_slab(p: MeshPainter, x0: float, x1: float, y: float, col: Color, rng: RandomNumberGenerator) -> void:
	for side in [0, 1]:
		var pts: PackedVector2Array = PackedVector2Array()
		var ex: float = x0 if side == 0 else x1
		var s: float = 1.0 if side == 0 else -1.0
		pts.append(Vector2(ex - s * 4.0, 40.0))
		for k in 7:
			pts.append(Vector2(ex + s * rng.randf_range(6.0, 40.0), 60.0 + 26.0 * k))
		pts.append(Vector2(ex - s * 4.0, y + 12.0))
		p.poly(pts, col.darkened(0.36), 1.0)
		for k in 5:
			var from: Vector2 = Vector2(ex + s * 18.0, 78.0 + 28.0 * k)
			p.path(PackedVector2Array([from, from + Vector2(s * rng.randf_range(30.0, 60.0), rng.randf_range(-6.0, 10.0)), from + Vector2(s * rng.randf_range(62.0, 110.0), rng.randf_range(4.0, 46.0))]), 3.0, Color(0.140, 0.136, 0.138))
	p.rect_v(x0, y - 4.0, x1 - x0, 16.0, col.lightened(0.08), col.darkened(0.40))

# 천장 가까이에 분필로 남긴 시공 표시. 글자가 아니라 선과 화살표다.
static func _chalk(p: MeshPainter, at: Vector2, n: int, rng: RandomNumberGenerator) -> void:
	var col: Color = Color(0.330, 0.342, 0.372, 0.42)
	p.line(at + Vector2(-70.0, 0.0), at + Vector2(74.0, rng.randf_range(-4.0, 4.0)), 2.0, col)
	p.line(at + Vector2(-70.0, -9.0), at + Vector2(-70.0, 9.0), 2.0, col)
	p.line(at + Vector2(74.0, -9.0), at + Vector2(74.0, 9.0), 2.0, col)
	for k in n:
		var q: Vector2 = at + Vector2(rng.randf_range(-60.0, 60.0), rng.randf_range(18.0, 70.0))
		p.line(q + Vector2(-9.0, -9.0), q + Vector2(9.0, 9.0), 2.0, col)
		p.line(q + Vector2(9.0, -9.0), q + Vector2(-9.0, 9.0), 2.0, col)

# 벽체를 세우다 만 금속 틀. 간격이 고르지 않다.
static func _stud_frame(p: MeshPainter, x: float, y: float, w: float, gy: float) -> void:
	var col: Color = Color(0.176, 0.190, 0.226)
	p.rect_v(x, y, w, 8.0, col, col.darkened(0.44))
	p.rect_v(x, gy - 10.0, w, 10.0, col.darkened(0.16), col.darkened(0.52))
	var q: float = x
	var k: int = 0
	while q < x + w:
		p.rect_h(q, y, 7.0, gy - y, col.darkened(0.10), col.darkened(0.52))
		q += [64.0, 92.0, 58.0, 118.0][k % 4]
		k += 1

# 덮개를 씌운 장비. kind 0 넓은 랙 묶음, 1 키 큰 것 하나, 2 둥근 등을 가진 것
static func _tarp(p: MeshPainter, x: float, gy: float, w: float, h: float, kind: int, rng: RandomNumberGenerator) -> void:
	var col: Color = Color(0.196, 0.206, 0.236).darkened(rng.randf_range(0.0, 0.16))
	var y: float = gy - h
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(Vector2(x - 12.0, gy - 6.0))
	pts.append(Vector2(x - 4.0, y + h * 0.42))
	match kind:
		0:
			for q in [[0.0, 10.0], [0.10, 0.0], [0.34, 7.0], [0.62, 2.0], [0.90, 0.0], [1.0, 12.0]]:
				pts.append(Vector2(x + w * float(q[0]), y + float(q[1])))
		1:
			for q in [[0.02, 26.0], [0.20, 4.0], [0.50, 0.0], [0.82, 6.0], [0.98, 30.0]]:
				pts.append(Vector2(x + w * float(q[0]), y + float(q[1])))
		_:
			for k in 9:
				var a: float = PI + PI * k / 8.0
				pts.append(Vector2(x + w * 0.5 + cos(a) * w * 0.5, y + h * 0.46 + sin(a) * h * 0.46))
	pts.append(Vector2(x + w + 4.0, y + h * 0.42))
	pts.append(Vector2(x + w + 14.0, gy - 4.0))
	BackdropProps.shade_below(p, x - 20.0, gy - 6.0, w + 42.0, 12.0, 0.5)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.16)
	p.poly_v(pts, y, col.lightened(0.10), gy, col.darkened(0.56), 1.2)
	p.grain = 0.0
	# 주름. 아래로 갈수록 벌어진다.
	var n: int = int(w / 26.0)
	for k in n:
		var u: float = (k + rng.randf_range(0.2, 0.8)) / n
		var top_x: float = x + w * (0.06 + 0.88 * u)
		var low_x: float = x - 8.0 + (w + 18.0) * u + rng.randf_range(-8.0, 8.0)
		var y0: float = y + h * rng.randf_range(0.10, 0.42) + (h * 0.22 if kind == 2 else 0.0)
		var dark: bool = k % 2 == 0
		var fc: Color = Color(0, 0, 0, 0.30) if dark else Color(0.60, 0.64, 0.74, 0.11)
		p.quad(Vector2(top_x, y0), Vector2(top_x + 2.0, y0), Vector2(low_x + 11.0, gy - 6.0), Vector2(low_x - 5.0, gy - 6.0), _a(fc, 0.0), _a(fc, 0.0), fc, fc)
	# 묶은 끈
	var ry: float = y + h * 0.60
	p.line(Vector2(x - 6.0, ry), Vector2(x + w + 6.0, ry + rng.randf_range(-6.0, 6.0)), 3.0, Color(0.070, 0.074, 0.090))
	p.line(Vector2(x - 6.0, ry - 2.0), Vector2(x + w + 6.0, ry - 2.0), 1.0, Color(0.300, 0.312, 0.346, 0.6))

# 삼각대 작업등. 벽과 가까운 덮개를 비춘다.
static func _work_light(p: MeshPainter, x: float, gy: float) -> void:
	var col: Color = Color(0.140, 0.146, 0.166)
	p.begin_light()
	p.glow(Vector2(x + 180.0, 392.0), 330.0, 210.0, _a(WARM, 0.36), 1.25)
	p.shaft(Vector2(x + 14.0, 408.0), -0.12, 460.0, 34.0, 330.0, _a(WARM, 0.24), 1.3, 1.5)
	p.glow(Vector2(x + 130.0, gy - 4.0), 380.0, 26.0, _a(WARM, 0.34))
	p.end_light()
	for q in [-34.0, 4.0, 36.0]:
		p.line(Vector2(x, 456.0), Vector2(x + float(q), gy), 4.0, col.darkened(0.10))
	p.rect_h(x - 2.5, 404.0, 5.0, 56.0, col.lightened(0.10), col.darkened(0.40))
	p.push(Vector2(x, 402.0), Vector2.ONE, -0.12)
	p.rect_v(-20.0, -20.0, 30.0, 40.0, col.lightened(0.08), col.darkened(0.44))
	p.rect_v(8.0, -24.0, 7.0, 48.0, col.lightened(0.14), col.darkened(0.30))
	p.pop()
	p.begin_light()
	p.quad(Vector2(x + 13.0, 378.0), Vector2(x + 19.0, 378.0), Vector2(x + 25.0, 422.0), Vector2(x + 19.0, 422.0), _a(WARM, 0.95), _a(WARM, 0.95), _a(WARM, 0.95), _a(WARM, 0.95))
	p.glow(Vector2(x + 20.0, 400.0), 64.0, 60.0, _a(WARM, 0.60))
	p.end_light()
	p.cable(Vector2(x - 4.0, gy - 8.0), Vector2(x - 330.0, gy - 3.0), 5.0, 3.0, Color(0.040, 0.043, 0.054), 12)

# 단말이 놓인 우묵한 벽. 단말 자체는 게임 장치가 그린다.
static func _alcove(p: MeshPainter, x: float, gy: float) -> void:
	p.grain = _conc(0.30)
	p.rect_v(x - 128.0, 330.0, 256.0, gy - 330.0, Color(0.046, 0.050, 0.062), Color(0.072, 0.078, 0.096))
	p.rect_v(x - 142.0, 314.0, 284.0, 18.0, Color(0.170, 0.180, 0.208), Color(0.074, 0.080, 0.098))
	p.rect_h(x - 142.0, 332.0, 15.0, gy - 332.0, Color(0.156, 0.166, 0.194), Color(0.070, 0.076, 0.094))
	p.rect_h(x + 127.0, 332.0, 15.0, gy - 332.0, Color(0.128, 0.136, 0.162), Color(0.060, 0.066, 0.082))
	p.grain = 0.0
	for k in 4:
		p.path(PackedVector2Array([Vector2(x - 24.0 + 15.0 * k, 332.0), Vector2(x - 30.0 + 18.0 * k, 372.0), Vector2(x - 20.0 + 11.0 * k, 412.0)]), 5.0, Color(0.098, 0.108, 0.134).darkened(0.1 * k))

# ── SENTINEL 격납고 ───────────────────────────────────────
# 위쪽의 큰 이중 셔터(인트로의 셔터 개방), 그 앞에 비어 있는 격납 요람, 천장 원형 광창에서 내려오는 빛 한 줄기.
# 아래 격납 바닥은 어둡고 위 정비 데크로 갈수록 밝다.
static func hangar(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var mid: float = 1100.0
	# 관측창 너머 빈 관측실
	var b: MeshPainter = c.layer(0.24, AIR, 0.10)
	for e in [[250.0, 560.0], [1660.0, 1900.0]]:
		var v: Vector2 = c.behind(0.24, float(e[0]), float(e[1]))
		b.rect_v(v.x, 330.0, v.y, 440.0, Color(0.112, 0.129, 0.174), Color(0.060, 0.070, 0.098))
		var lx: float = c.par(0.24, (float(e[0]) + float(e[1])) * 0.5)
		b.rect_v(lx - 110.0, 566.0, 220.0, 90.0, Color(0.044, 0.052, 0.074), Color(0.030, 0.036, 0.052))
		for k in 3:
			b.rect_v(lx - 84.0 + 62.0 * k, 526.0, 24.0, 44.0, Color(0.026, 0.031, 0.047), Color(0.022, 0.026, 0.040))
		b.begin_light()
		b.rect(lx - 60.0, 470.0, 120.0, 6.0, _a(ICE, 0.72))
		b.glow(Vector2(lx, 496.0), 230.0, 110.0, _a(ICE, 0.44))
		b.end_light()
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	# 벽. 위로 갈수록 밝다.
	p.sky(-300.0, -300.0, c.w + 600.0, gy + 320.0, [[0.0, Color(0.040, 0.047, 0.070)], [0.36, Color(0.098, 0.113, 0.154)], [0.60, Color(0.084, 0.097, 0.134)], [1.0, Color(0.040, 0.047, 0.068)]])
	p.grain = _metal(0.12)
	for e in [[-300.0, 250.0], [560.0, 760.0], [1440.0, 1660.0], [1900.0, c.w + 300.0]]:
		BackdropProps.panel_wall(p, float(e[0]), 40.0, float(e[1]) - float(e[0]), 640.0, PANEL.darkened(0.12), rng, 3)
	for e in [[250.0, 560.0], [1660.0, 1900.0]]:
		BackdropProps.panel_wall(p, float(e[0]), 40.0, float(e[1]) - float(e[0]), 340.0, PANEL.darkened(0.12), rng, 2)
		BackdropProps.panel_wall(p, float(e[0]), 556.0, float(e[1]) - float(e[0]), 124.0, PANEL.darkened(0.18), rng, 1)
	BackdropProps.panel_wall(p, -300.0, 680.0, c.w + 600.0, gy - 680.0, PANEL.darkened(0.36), rng, 3)
	p.grain = 0.0
	p.rect_v(-300.0, 680.0, c.w + 600.0, gy - 680.0, Color(0.020, 0.026, 0.046, 0.0), Color(0.012, 0.016, 0.030, 0.46))
	for e in [[250.0, 560.0], [1660.0, 1900.0]]:
		Servers.glass(p, float(e[0]) + 8.0, float(e[1]) - 8.0, 384.0, 552.0, rng)
	_big_shutter(p, rng)
	# 뒤쪽 정비 데크 두 단. 밟는 발판보다 어둡다.
	for e in [[-300.0, 706.0, 648.0], [1494.0, 2500.0, 648.0], [-300.0, 640.0, 890.0], [1560.0, 2500.0, 890.0]]:
		_back_deck(p, float(e[0]), float(e[2]), float(e[1]) - float(e[0]))
	_cradle(p, mid, rng)
	# 천장 광창과 빛 한 줄기
	p.rect_v(-300.0, -300.0, c.w + 600.0, 330.0, Color(0.020, 0.024, 0.037), Color(0.054, 0.062, 0.088))
	p.rect_v(-300.0, 28.0, c.w + 600.0, 16.0, STEEL.darkened(0.10), STEEL.darkened(0.56))
	p.oval(Vector2(mid, 22.0), 330.0, 46.0, STEEL.darkened(0.20))
	p.oval(Vector2(mid, 20.0), 300.0, 37.0, Color(0.026, 0.031, 0.047))
	_skylight(p, Vector2(mid, 18.0), 274.0, 30.0)
	p.begin_light()
	p.glow(Vector2(mid, 40.0), 560.0, 190.0, _a(ICE, 0.42), 1.4)
	p.shaft(Vector2(mid, 24.0), PI * 0.5, gy - 30.0, 500.0, 860.0, _a(ICE, 0.27), 1.4, 1.05)
	p.shaft(Vector2(mid, 24.0), PI * 0.5, 620.0, 300.0, 420.0, _a(ICE, 0.13), 1.5, 1.0)
	p.glow(Vector2(mid, gy - 6.0), 520.0, 40.0, _a(ICE, 0.26))
	p.end_light()
	# 아래 격납 바닥의 벽 설비
	for e in [[60.0, 1000.0, 300.0], [1330.0, 1016.0, 250.0], [1800.0, 992.0, 340.0]]:
		_locker_bay(p, float(e[0]), float(e[1]), float(e[2]), gy, rng)
	p.grain = _conc(0.22)
	p.text(Vector2(104.0, 214.0), "제7 격납고", 46.0, Color(0.250, 0.278, 0.346), 0.5, 2.0, 1.8, 0.4)
	p.text(Vector2(104.0, 274.0), "출입 통제", 27.0, Color(0.240, 0.266, 0.332), 0.5, 1.0, 1.0, 0.35)
	p.text(Vector2(1780.0, 806.0), "7", 150.0, Color(0.150, 0.168, 0.216), 0.5, 0.0, 7.0, 0.5)
	p.grain = 0.0
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = Servers.skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	sk.hall_floor(t, -260.0, c.w + 260.0, gy, rng, 1.0)
	# 바닥 분출구 두 곳. 격자와 바랜 주의 띠
	for e in [480.0, 1720.0]:
		var x: float = float(e)
		t.rect_v(x - 74.0, gy + 5.0, 148.0, 20.0, STEEL.darkened(0.40), STEEL.darkened(0.70))
		for k in 13:
			t.rect(x - 66.0 + k * 10.4, gy + 8.0, 6.0, 13.0, Color(0.010, 0.013, 0.021))
		for side in [-1.0, 1.0]:
			BackdropProps.hazard_band(t, x + float(side) * 98.0 - 24.0, gy + 6.0, 48.0, 13.0, Color(0.400, 0.360, 0.240), Color(0.060, 0.062, 0.074))
	_hung(t, sk, c, 120.0)
	t.commit(c.host, 0, "ArtGround")

# 보스가 나오는 큰 이중 셔터. 가운데 이음에서 찬 빛이 샌다.
static func _big_shutter(p: MeshPainter, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.14)
	p.rect_v(728.0, 40.0, 744.0, 342.0, STEEL.darkened(0.20), STEEL.darkened(0.50))
	for side in [0.0, 1.0]:
		var x: float = 760.0 + 344.0 * float(side)
		var y: float = 60.0
		var k: int = 0
		while y < 360.0:
			var h: float = minf([46.0, 60.0, 46.0, 74.0][k % 4], 360.0 - y)
			var col: Color = PANEL.lightened(0.03).darkened(rng.randf_range(0.0, 0.10))
			p.rect_v(x, y, 336.0, h - 4.0, col.lightened(0.08), col.darkened(0.36))
			p.rect_v(x, y + h - 4.0, 336.0, 4.0, Color(0.014, 0.017, 0.027), Color(0.030, 0.035, 0.050))
			for q in [18.0, 318.0]:
				p.disc(Vector2(x + float(q), y + h * 0.5 - 2.0), 4.0, STEEL.lightened(0.10))
			y += h
			k += 1
	p.grain = 0.0
	p.begin_light(MeshPainter.PULSE, 0.1)
	p.rect(1097.0, 60.0, 6.0, 300.0, _a(ICE, 0.86))
	p.glow(Vector2(1100.0, 210.0), 90.0, 210.0, _a(ICE, 0.34))
	p.end_light()
	BackdropProps.hazard_band(p, 760.0, 362.0, 680.0, 14.0, Color(0.250, 0.262, 0.296), Color(0.050, 0.055, 0.074))

# 뒤쪽 정비 데크와 난간. 가장자리 점등은 이 방에 남겨 둔 호박색 경고등이다.
static func _back_deck(p: MeshPainter, x: float, y: float, w: float) -> void:
	p.rect_v(x, y, w, 13.0, STEEL.darkened(0.26), STEEL.darkened(0.64))
	p.rect_v(x, y + 13.0, w, 46.0, Color(0, 0, 0, 0.36), Color(0, 0, 0, 0.0))
	p.rect(x, y - 38.0, w, 3.0, STEEL.darkened(0.24))
	p.rect(x, y - 20.0, w, 2.0, STEEL.darkened(0.36))
	var q: float = x + 20.0
	var k: int = 0
	while q < x + w:
		p.rect(q, y - 38.0, 3.0, 38.0, STEEL.darkened(0.30))
		q += [88.0, 132.0, 74.0, 110.0][k % 4]
		k += 1
	p.begin_light(MeshPainter.PULSE, fmod(absf(x) * 0.0013, 1.0))
	for e in [x + w - 14.0, x + 14.0]:
		if float(e) > 0.0 and float(e) < 2200.0:
			p.rect(float(e) - 4.0, y + 3.0, 8.0, 5.0, Color(0.95, 0.72, 0.36, 0.80))
			p.glow(Vector2(float(e), y + 6.0), 26.0, 18.0, Color(0.95, 0.72, 0.36, 0.30))
	p.end_light()

# 비어 있는 격납 요람. 양쪽 팔이 벌어져 있고 위에서 급전선이 늘어져 있다.
static func _cradle(p: MeshPainter, x: float, rng: RandomNumberGenerator) -> void:
	var col: Color = STEEL.darkened(0.04)
	# 요람 뒤 둥근 받침
	var at: Vector2 = Vector2(x, 452.0)
	p.grain = _metal(0.16)
	p.ring(at, 128.0, 168.0, col.darkened(0.34), 48)
	p.ring(at, 158.0, 169.0, col.darkened(0.06), 48)
	p.ring(at, 126.0, 134.0, col.darkened(0.14), 48)
	p.grain = 0.0
	for k in 12:
		var a: float = TAU * (k + 0.5) / 12.0
		p.disc(at + Vector2.from_angle(a) * 146.0, 5.0, col.lightened(0.10))
	for side in [-1.0, 1.0]:
		var s: float = float(side)
		# 기둥과 팔
		p.grain = _metal(0.16)
		p.rect_h(x + s * 330.0 - 24.0, 376.0, 48.0, 844.0, col.darkened(0.16 if s < 0.0 else 0.28), col.darkened(0.56))
		p.rect_v(x + s * 330.0 - 40.0, 398.0, 80.0, 62.0, col.lightened(0.06), col.darkened(0.44))
		var arm: PackedVector2Array = PackedVector2Array([Vector2(x + s * 330.0, 410.0), Vector2(x + s * 232.0, 392.0), Vector2(x + s * 176.0, 424.0), Vector2(x + s * 162.0, 466.0), Vector2(x + s * 186.0, 474.0), Vector2(x + s * 204.0, 438.0), Vector2(x + s * 244.0, 420.0), Vector2(x + s * 330.0, 446.0)])
		p.poly_v(arm, 392.0, col.lightened(0.14), 474.0, col.darkened(0.40), 1.0)
		p.grain = 0.0
		p.disc(Vector2(x + s * 234.0, 407.0), 13.0, col.darkened(0.42))
		p.disc(Vector2(x + s * 234.0, 407.0), 7.0, col.lightened(0.16))
		p.disc(Vector2(x + s * 330.0, 428.0), 19.0, col.darkened(0.44))
		p.ring(Vector2(x + s * 330.0, 428.0), 12.0, 18.0, col.lightened(0.10), 24)
		# 급전선
		for k in 4:
			p.cable(Vector2(x + s * (300.0 - 34.0 * k), 376.0), Vector2(x + s * (150.0 - 18.0 * k), 520.0), 40.0 + 22.0 * k, 5.0 - 0.6 * k, Color(0.050, 0.058, 0.082).lightened(0.03 * k), 14)
	p.begin_light(MeshPainter.LED, 0.3)
	for k in 6:
		var a: float = PI * (0.16 + 0.68 * k / 5.0)
		p.rect(at.x + cos(a) * 146.0 - 3.0, at.y + sin(a) * 146.0 - 3.0, 6.0, 6.0, _a(ICE, 0.80))
	p.end_light()

# 벽에 붙은 정비 설비. 공구 벽과 부품 선반이 어둠 속에 있다.
static func _locker_bay(p: MeshPainter, x: float, y: float, w: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.rect_v(x, y, w, gy - y, Color(0.040, 0.047, 0.068), Color(0.056, 0.065, 0.092))
	p.rect_v(x - 8.0, y - 12.0, w + 16.0, 14.0, STEEL.darkened(0.24), STEEL.darkened(0.62))
	var q: float = x + 12.0
	while q < x + w - 30.0:
		var iw: float = rng.randf_range(34.0, 80.0)
		var ih: float = rng.randf_range(46.0, gy - y - 24.0)
		iw = minf(iw, x + w - 10.0 - q)
		p.rect_v(q, gy - ih - 6.0, iw, ih, Color(0.092, 0.106, 0.144).darkened(rng.randf_range(0.0, 0.3)), Color(0.040, 0.047, 0.068))
		p.rect(q + 5.0, gy - ih + 8.0, iw - 10.0, 3.0, Color(0.020, 0.024, 0.036))
		q += iw + rng.randf_range(8.0, 24.0)
	p.begin_light()
	p.rect(x + 20.0, y + 6.0, 44.0, 6.0, _a(ICE, 0.42))
	p.glow(Vector2(x + 42.0, y + 20.0), 90.0, 60.0, _a(ICE, 0.18))
	p.end_light()
