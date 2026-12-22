class_name Escapes
extends RefCounted

# 비상 탈출로와 탈출 갈래(막5 색: 거의 검은 남색과 코어 백).
# 갈래마다 빛이 오는 방향이 다르다. 비상 탈출로는 바닥에서, 봉쇄 게이트는 뒤에서, 정비 갱도는 거의 없고, 무인 회랑은 앞에서 온다.
# 붕괴 회랑 세 방은 Ruins.gd 에 있다.

const CORE: Color = Color(0.914, 0.925, 1.0)
const AIR: Color = Color(0.055, 0.059, 0.082)
const STEEL: Color = Color(0.182, 0.188, 0.214)
const PANEL: Color = Color(0.136, 0.141, 0.162)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_escape:0":
			way_out(c)
		"route_escape_extract:0":
			lockdown(c)
		"route_escape_conceal:0":
			crawlway(c)
		"route_escape_leave:0":
			open_doors(c)
		_:
			return Ruins.build(c)
	return true

static func skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.290, 0.296, 0.330), Color(0.132, 0.136, 0.158), Color(0.94, 0.95, 1.0), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.20))

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# 바닥과 발판. bracket 이 참이면 발판을 벽에서 받친다.
static func front(c: RoomCtx, gloss: float, bracket: bool = true) -> void:
	var sk: TerrainSkin = skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, c.gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, c.gy + 200.0, 1.0)
	sk.hall_floor(t, -220.0, c.w + 220.0, c.gy, c.rng, gloss)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		sk.deck(t, pos.x, pos.y, float(d.get("w", 200.0)), bracket)
	t.commit(c.host, 0, "ArtGround")

# 조립식 갱도 벽. 조각마다 폭이 다르고 이음매에 볼트 홈이 있다. holes = [[x0, x1, y0, y1], ...]
static func lining(p: MeshPainter, x0: float, x1: float, top: float, gy: float, holes: Array, col: Color, rng: RandomNumberGenerator) -> void:
	p.grain = _conc(0.30)
	var x: float = x0
	for h in holes + [[x1, x1, gy, gy]]:
		p.rect_v(x, top + 84.0, float(h[0]) - x, gy - top - 84.0, col.lightened(0.02), col.darkened(0.30))
		if float(h[1]) > float(h[0]):
			p.rect_v(float(h[0]), top + 84.0, float(h[1]) - float(h[0]), float(h[2]) - top - 84.0, col.lightened(0.02), col.darkened(0.06))
			p.rect_v(float(h[0]), float(h[3]), float(h[1]) - float(h[0]), gy - float(h[3]), col.darkened(0.16), col.darkened(0.30))
		x = float(h[1])
	# 위쪽 모따기. 갱도가 둥글게 감긴 느낌을 준다.
	p.rect_v(x0, top, x1 - x0, 84.0, col.darkened(0.62), col.darkened(0.14))
	p.grain = 0.0
	x = x0
	while x < x1:
		p.line(Vector2(x + 16.0, top), Vector2(x, top + 84.0), 4.0, Color(0, 0, 0, 0.42))
		var hit: bool = false
		for h in holes:
			if x > float(h[0]) - 26.0 and x < float(h[1]) + 26.0:
				hit = true
		if not hit:
			p.rect(x - 2.0, top + 84.0, 4.0, gy - top - 84.0, Color(0, 0, 0, 0.40))
			p.rect(x + 2.0, top + 84.0, 1.6, gy - top - 84.0, col.lightened(0.10))
			for k in 3:
				var y: float = top + 130.0 + (gy - top - 200.0) * k / 2.0
				p.rect_v(x + 9.0, y, 20.0, 13.0, col.darkened(0.62), col.darkened(0.34))
				p.disc(Vector2(x + 19.0, y + 7.0), 3.0, col.lightened(0.06))
		x += rng.randf_range(250.0, 440.0)

static func ceiling(p: MeshPainter, c: RoomCtx, y: float) -> void:
	p.rect_v(-260.0, -400.0, c.w + 520.0, y + 400.0, Color(0.020, 0.021, 0.028), Color(0.048, 0.050, 0.062))
	p.rect_v(-260.0, y, c.w + 520.0, 11.0, STEEL.darkened(0.14), STEEL.darkened(0.58))

# ── 비상 탈출로 ───────────────────────────────────────────
# 바닥 유도등이 아래에서 위로 비춘다. 벽의 숫자는 출구까지 남은 거리다. 끝에서 바깥 공기의 푸른빛이 든다.
static func way_out(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var wins: Array = [[1060.0, 1290.0, 262.0, 372.0], [2070.0, 2380.0, 262.0, 372.0]]
	var b: MeshPainter = c.layer(0.34, AIR, 0.14)
	for e in wins:
		_core_hull(b, c.behind(0.34, float(e[0]), float(e[1])), rng)
	b.commit(c.host, -20, "ArtFar")
	var p: MeshPainter = c.layer(0.0)
	ceiling(p, c, 118.0)
	lining(p, -260.0, c.w + 260.0, 128.0, gy, wins, PANEL, rng)
	for e in wins:
		var x: float = float(e[0])
		var w: float = float(e[1]) - x
		p.rect_v(x - 11.0, 251.0, w + 22.0, 12.0, STEEL.lightened(0.08), STEEL.darkened(0.44))
		p.rect_v(x - 11.0, 371.0, w + 22.0, 13.0, STEEL.lightened(0.04), STEEL.darkened(0.46))
		p.rect_h(x - 11.0, 262.0, 12.0, 110.0, STEEL, STEEL.darkened(0.46))
		p.rect_h(x + w - 1.0, 262.0, 12.0, 110.0, STEEL.darkened(0.06), STEEL.darkened(0.50))
		p.rect(x + w * 0.44, 262.0, 6.0, 110.0, STEEL.darkened(0.36))
	# 배관 다발. 발판을 받치는 관이 벽 아래쪽을 지난다.
	BackdropProps.tube_h(p, -260.0, 224.0, c.w + 520.0, 9.0, STEEL.darkened(0.24))
	BackdropProps.tube_h(p, -260.0, 548.0, c.w + 520.0, 11.0, STEEL.darkened(0.30))
	for e in [[330.0, 1.0], [980.0, 0.0], [1560.0, 1.0], [2480.0, 0.0], [3060.0, 1.0]]:
		BackdropProps.flange_h(p, float(e[0]), 548.0, 15.0, STEEL.darkened(0.12))
		if float(e[1]) > 0.0:
			BackdropProps.tube_v(p, float(e[0]) + 40.0, 233.0, 306.0, 7.0, STEEL.darkened(0.26))
	BackdropProps.cable_tray(p, -260.0, 168.0, c.w + 520.0, STEEL.darkened(0.26), rng, 5)
	# 남은 거리
	p.grain = _conc(0.24)
	for e in [[680.0, "300"], [1680.0, "200"], [2680.0, "100"]]:
		var nx: float = float(e[0])
		p.text(Vector2(nx, 340.0), str(e[1]), 112.0, Color(0.272, 0.278, 0.306), 0.5, 2.0, 5.0, 0.35)
		for k in 2:
			var ax: float = nx + 138.0 + 30.0 * k
			p.poly(PackedVector2Array([Vector2(ax, 306.0), Vector2(ax + 13.0, 306.0), Vector2(ax + 33.0, 332.0), Vector2(ax + 13.0, 358.0), Vector2(ax, 358.0), Vector2(ax + 20.0, 332.0)]), Color(0.246, 0.252, 0.278), 1.0)
	p.grain = 0.0
	# 바닥에서 위로 비추는 유도등
	for e in [[150.0, 0.8], [560.0, 1.0], [930.0, 0.5], [1420.0, 1.0], [1860.0, 0.7], [2240.0, 0.9], [2760.0, 1.0], [3120.0, 0.6], [3430.0, 0.9]]:
		_floor_light(p, float(e[0]), gy, float(e[1]))
	# 진행 방향으로 흐르는 작은 등
	var x: float = 40.0
	while x < c.w - 100.0:
		p.begin_light(MeshPainter.PULSE, fmod(1.0 - x * 0.0011 + 4.0, 1.0))
		p.rect(x, gy - 13.0, 15.0, 4.0, _a(CORE, 0.50))
		p.end_light()
		x += rng.randf_range(58.0, 84.0)
	# 바깥 공기
	p.begin_light()
	p.glow(Vector2(c.w - 40.0, 420.0), 620.0, 330.0, Color(0.42, 0.58, 0.95, 0.26), 1.3)
	p.glow(Vector2(c.w - 60.0, gy - 4.0), 520.0, 26.0, Color(0.52, 0.66, 1.0, 0.34))
	p.end_light()
	p.commit(c.host, -12, "ArtWall")
	front(c, 1.0)

static func _floor_light(p: MeshPainter, x: float, gy: float, power: float) -> void:
	p.rect_v(x - 32.0, gy - 22.0, 64.0, 18.0, STEEL.lightened(0.04), STEEL.darkened(0.46))
	p.begin_light()
	p.rect(x - 24.0, gy - 20.0, 48.0, 5.0, _a(CORE, 0.92 * minf(1.0, power + 0.2)))
	p.shaft(Vector2(x, gy - 18.0), -PI * 0.5, 440.0, 46.0, 300.0, _a(CORE, 0.23 * power), 1.4, 1.5)
	p.glow(Vector2(x, gy - 22.0), 130.0, 60.0, _a(CORE, 0.40 * power))
	p.end_light()

# 점검창 너머로 휘어 올라가는 핵심부 외벽
static func _core_hull(b: MeshPainter, v: Vector2, rng: RandomNumberGenerator) -> void:
	b.rect_v(v.x, 230.0, v.y, 180.0, Color(0.040, 0.042, 0.056), Color(0.150, 0.156, 0.186))
	for k in 5:
		b.rect_v(v.x, 262.0 + 34.0 * k, v.y, 3.0, Color(0.018, 0.019, 0.025), Color(0.050, 0.052, 0.064))
	var x: float = v.x + 24.0
	while x < v.x + v.y:
		b.line(Vector2(x, 230.0), Vector2(x - 26.0, 410.0), 3.0, Color(0.022, 0.023, 0.030))
		x += rng.randf_range(70.0, 150.0)
	b.begin_light()
	b.glow(Vector2(v.x + v.y * 0.5, 384.0), v.y * 0.55, 120.0, _a(CORE, 0.52))
	b.end_light()

# ── 봉쇄 게이트 ───────────────────────────────────────────
# 위아래에서 톱니 모양 격문이 맞물려 온다. 오른쪽으로 갈수록 틈이 좁고, 왼쪽 뒤에서 쫓아오는 빛은 세진다.
static func lockdown(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var gates: Array = [[590.0, 330.0, 196.0], [1290.0, 350.0, 142.0], [2010.0, 330.0, 96.0], [2680.0, 370.0, 54.0], [3290.0, 340.0, 18.0]]
	var b: MeshPainter = c.layer(0.17, AIR, 0.16)
	for i in gates.size():
		var gx: float = float(gates[i][0])
		var gw: float = float(gates[i][1])
		var v: Vector2 = c.behind(0.17, gx - gw * 0.5, gx + gw * 0.5)
		var lit: float = 0.10 + 0.045 * i
		b.rect_v(v.x, 160.0, v.y, 450.0, Color(lit, lit * 1.02, lit * 1.16), Color(lit * 0.5, lit * 0.51, lit * 0.60))
		# 한 겹 더 안쪽의 격문
		var mid: float = c.par(0.17, gx)
		_jaws(b, mid, gw * 0.72, 210.0, 560.0, 386.0, float(gates[i][2]) * 0.62, Color(0.078, 0.081, 0.098))
	b.commit(c.host, -20, "ArtFar")
	var p: MeshPainter = c.layer(0.0)
	ceiling(p, c, 104.0)
	p.grain = _metal(0.14)
	var x: float = -260.0
	for e in gates:
		var gx0: float = float(e[0]) - float(e[1]) * 0.5
		BackdropProps.panel_wall(p, x, 115.0, gx0 - x, gy - 115.0, PANEL.darkened(0.08), rng, 3)
		BackdropProps.panel_wall(p, gx0, 115.0, float(e[1]), 60.0, PANEL.darkened(0.14), rng, 1)
		x = gx0 + float(e[1])
	BackdropProps.panel_wall(p, x, 115.0, c.w + 260.0 - x, gy - 115.0, PANEL.darkened(0.08), rng, 3)
	p.grain = 0.0
	for i in gates.size():
		_gate(p, float(gates[i][0]), float(gates[i][1]), float(gates[i][2]), gy, i, rng)
	BackdropProps.duct_h(p, -260.0, 128.0, c.w + 520.0, 26.0, STEEL.darkened(0.30), 210.0)
	# 뒤에서 쫓아오는 빛
	p.begin_light()
	p.glow(Vector2(-60.0, 360.0), 560.0, 330.0, _a(CORE, 0.42), 1.2)
	p.shaft(Vector2(-200.0, 300.0), 0.10, 1500.0, 130.0, 430.0, _a(CORE, 0.20), 1.3, 1.2)
	p.end_light()
	p.commit(c.host, -12, "ArtWall")
	front(c, 0.8)

# 톱니 격문 두 장. gap 은 사이에 남은 틈이다.
static func _jaws(p: MeshPainter, x: float, w: float, y0: float, y1: float, cy: float, gap: float, col: Color) -> void:
	var n: int = 5
	var step: float = w / n
	var depth: float = 42.0
	var up: PackedVector2Array = PackedVector2Array([Vector2(x - w * 0.5, y0), Vector2(x + w * 0.5, y0)])
	var dn: PackedVector2Array = PackedVector2Array([Vector2(x + w * 0.5, y1), Vector2(x - w * 0.5, y1)])
	for k in n:
		var a: float = x + w * 0.5 - step * k
		up.append_array(PackedVector2Array([Vector2(a, cy - gap * 0.5 - depth), Vector2(a - step * 0.30, cy - gap * 0.5), Vector2(a - step * 0.70, cy - gap * 0.5), Vector2(a - step, cy - gap * 0.5 - depth)]))
		var q: float = x - w * 0.5 + step * k
		dn.append_array(PackedVector2Array([Vector2(q, cy + gap * 0.5), Vector2(q + step * 0.20, cy + gap * 0.5), Vector2(q + step * 0.42, cy + gap * 0.5 + depth), Vector2(q + step * 0.58, cy + gap * 0.5 + depth), Vector2(q + step * 0.80, cy + gap * 0.5), Vector2(q + step, cy + gap * 0.5)]))
	p.poly_v(up, y0, col.darkened(0.30), cy, col.lightened(0.10), 1.0)
	p.poly_v(dn, cy, col.lightened(0.05), y1, col.darkened(0.46), 1.0)

static func _gate(p: MeshPainter, x: float, w: float, gap: float, gy: float, idx: int, rng: RandomNumberGenerator) -> void:
	var cy: float = 366.0
	var force: float = 0.34 + 0.16 * idx
	p.grain = _metal(0.20)
	_jaws(p, x, w, 170.0, gy, cy, gap, STEEL.darkened(0.06))
	p.grain = 0.0
	# 틈 가장자리로 새는 빛
	p.begin_light()
	p.glow(Vector2(x, cy), w * 0.62, gap * 0.5 + 60.0, _a(CORE, 0.22 * force))
	p.quad(Vector2(x - w * 0.42, cy + 40.0), Vector2(x + w * 0.42, cy + 40.0), Vector2(x + w * 0.42 + 300.0, gy), Vector2(x - w * 0.42 + 190.0, gy), _a(CORE, 0.05 * force), _a(CORE, 0.05 * force), _a(CORE, 0.34 * force), _a(CORE, 0.22 * force))
	p.glow(Vector2(x + 210.0, gy - 4.0), 330.0, 20.0, _a(CORE, 0.60 * force))
	p.end_light()
	# 잠금 표시 띠
	BackdropProps.hazard_band(p, x - w * 0.5 + 8.0, 226.0, w - 16.0, 14.0, Color(0.250, 0.256, 0.282), Color(0.060, 0.062, 0.076))
	BackdropProps.hazard_band(p, x - w * 0.5 + 8.0, 512.0, w - 16.0, 14.0, Color(0.220, 0.226, 0.250), Color(0.052, 0.054, 0.066))
	# 양쪽 문설주와 유압 실린더. 왼쪽 모서리가 뒤쪽 빛을 받는다.
	for side in [-1.0, 1.0]:
		var jx: float = x + float(side) * (w * 0.5 + 19.0)
		p.grain = _metal(0.18)
		p.rect_h(jx - 22.0, 150.0, 44.0, gy - 150.0, STEEL.lightened(0.08), STEEL.darkened(0.52))
		p.grain = 0.0
		p.rect(jx - 22.0, 150.0, 2.4, gy - 150.0, _a(CORE, 0.20 + 0.10 * force))
		BackdropProps.tube_v(p, jx, 196.0, 130.0, 9.0, STEEL.darkened(0.16))
		BackdropProps.tube_v(p, jx, 326.0, 74.0 + 14.0 * idx, 5.0, STEEL.lightened(0.12))
		p.rect_v(jx - 15.0, 316.0, 30.0, 14.0, STEEL.darkened(0.10), STEEL.darkened(0.56))
	p.grain = _metal(0.18)
	p.rect_v(x - w * 0.5 - 44.0, 146.0, w + 88.0, 30.0, STEEL.lightened(0.06), STEEL.darkened(0.46))
	p.grain = 0.0
	p.text(Vector2(x, 290.0), str(5 - idx), 46.0, Color(0.300, 0.306, 0.336), 0.5, 0.0, 2.2, 0.35)
	rng.randf()

# ── 정비 갱도 ─────────────────────────────────────────────
# 거의 어둡다. 작업등이 오른쪽으로 갈수록 드물고, 끝에 조리개 모양 해치만 눈처럼 남는다.
static func crawlway(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var vents: Array = [[1610.0, 1780.0, 246.0, 330.0], [2660.0, 2800.0, 246.0, 330.0]]
	var dim: Color = Color(0.074, 0.077, 0.092)
	var b: MeshPainter = c.layer(0.30, AIR, 0.10)
	for e in vents:
		var v: Vector2 = c.behind(0.30, float(e[0]), float(e[1]))
		b.rect_v(v.x, 230.0, v.y, 120.0, Color(0.030, 0.032, 0.042), Color(0.064, 0.067, 0.082))
		b.begin_light(MeshPainter.LED, 0.3)
		for k in 9:
			b.rect(v.x + rng.randf_range(0.0, v.y), rng.randf_range(262.0, 322.0), 5.0, 2.4, _a(CORE, 0.55))
		b.end_light()
		b.begin_light()
		b.glow(Vector2(v.x + v.y * 0.5, 330.0), v.y * 0.5, 60.0, _a(CORE, 0.12))
		b.end_light()
	b.commit(c.host, -20, "ArtFar")
	var p: MeshPainter = c.layer(0.0)
	p.rect_v(-260.0, -400.0, c.w + 520.0, 534.0, Color(0.014, 0.015, 0.020), Color(0.030, 0.031, 0.040))
	lining(p, -260.0, c.w + 260.0, 134.0, gy, vents, dim, rng)
	# 벽을 덮은 배관 다발. 굵기가 제각각이고 군데군데 꺾인다.
	for e in [[196.0, 15.0], [231.0, 9.0], [404.0, 19.0], [446.0, 12.0], [474.0, 7.0], [530.0, 15.0]]:
		var y: float = float(e[0])
		var r: float = float(e[1])
		if y == 231.0:
			BackdropProps.tube_h(p, -260.0, y, 1820.0, r, STEEL.darkened(0.52))
			BackdropProps.tube_h(p, 1830.0, y, 780.0, r, STEEL.darkened(0.54))
			BackdropProps.tube_h(p, 2850.0, y, 1300.0, r, STEEL.darkened(0.56))
		else:
			BackdropProps.tube_h(p, -260.0, y, c.w + 520.0, r, STEEL.darkened(0.50))
		var fx: float = rng.randf_range(60.0, 400.0)
		while fx < c.w:
			BackdropProps.flange_h(p, fx, y, r + 4.0, STEEL.darkened(0.42))
			fx += rng.randf_range(420.0, 900.0)
	for e in vents:
		var x: float = float(e[0])
		var w: float = float(e[1]) - x
		p.rect_v(x - 9.0, 237.0, w + 18.0, 10.0, STEEL.darkened(0.30), STEEL.darkened(0.62))
		p.rect_v(x - 9.0, 329.0, w + 18.0, 10.0, STEEL.darkened(0.34), STEEL.darkened(0.66))
		for k in 6:
			p.rect_v(x, 250.0 + 14.0 * k, w, 6.0, STEEL.darkened(0.44), STEEL.darkened(0.70))
	for e in [[240.0, 0.55], [1180.0, 0.46], [2290.0, 0.36]]:
		_work_lamp(p, Vector2(float(e[0]), 166.0), gy, float(e[1]))
	_iris(p, Vector2(3200.0, 296.0), 118.0, gy)
	p.commit(c.host, -12, "ArtWall")
	front(c, 0.4)

static func _work_lamp(p: MeshPainter, at: Vector2, gy: float, power: float) -> void:
	p.rect_v(at.x - 34.0, at.y - 12.0, 68.0, 13.0, STEEL.darkened(0.10), STEEL.darkened(0.56))
	p.begin_light()
	p.rect_v(at.x - 27.0, at.y + 1.0, 54.0, 9.0, _a(CORE, 0.80 * minf(1.0, power + 0.3)), _a(CORE, 0.60))
	p.glow(at + Vector2(0.0, 12.0), 150.0, 90.0, _a(CORE, 0.50 * power))
	p.shaft(at + Vector2(0.0, 10.0), PI * 0.5, gy - at.y - 10.0, 70.0, 420.0, _a(CORE, 0.30 * power), 1.4, 1.2)
	p.glow(Vector2(at.x, gy - 4.0), 260.0, 20.0, _a(CORE, 0.42 * power))
	p.end_light()
	for k in 5:
		p.rect(at.x - 27.0 + 13.0 * k, at.y, 1.8, 13.0, STEEL.darkened(0.50))
	p.rect(at.x - 30.0, at.y + 12.0, 60.0, 2.0, STEEL.darkened(0.40))

# 조리개 모양 해치. 날개 여덟 장이 가운데에 작은 틈을 남긴다.
static func _iris(p: MeshPainter, at: Vector2, r: float, gy: float) -> void:
	p.begin_light()
	p.glow(at, r * 2.3, r * 1.9, _a(CORE, 0.20), 1.4)
	p.end_light()
	p.disc(at, r + 26.0, STEEL.darkened(0.40))
	p.ring(at, r + 4.0, r + 26.0, STEEL.darkened(0.16), 48)
	p.disc(at, r + 4.0, Color(0.020, 0.021, 0.027))
	p.begin_light(MeshPainter.PULSE, 0.0)
	p.disc(at, r * 0.40, _a(CORE, 0.62))
	p.end_light()
	for k in 8:
		var a: float = TAU * k / 8.0
		var hub: Vector2 = Vector2.from_angle(a + 0.62) * r * 0.30
		var o0: Vector2 = Vector2.from_angle(a) * r
		var o1: Vector2 = Vector2.from_angle(a + TAU / 8.0) * r
		var hub2: Vector2 = Vector2.from_angle(a + 0.62 + TAU / 8.0) * r * 0.30
		var lit: Color = STEEL.darkened(0.30 + 0.16 * sin(a + 0.8))
		p.quad(at + o0, at + o1, at + hub2, at + hub, lit.darkened(0.30), lit.darkened(0.20), lit.lightened(0.16), lit.lightened(0.06))
		p.line(at + o1, at + hub2, 2.4, Color(0.010, 0.011, 0.014))
	for k in 12:
		p.disc(at + Vector2.from_angle(TAU * k / 12.0) * (r + 15.0), 4.4, STEEL.darkened(0.50))
	p.begin_light()
	p.shaft(at, PI * 0.62, 330.0, 50.0, 260.0, _a(CORE, 0.12), 1.4, 1.4)
	p.glow(Vector2(at.x - 110.0, gy - 4.0), 220.0, 16.0, _a(CORE, 0.22))
	p.end_light()

# ── 무인 회랑 ─────────────────────────────────────────────
# 문이 전부 열려 있다. 빈 방마다 새벽빛이 들고, 앞으로 갈수록 밝고 따뜻해진다.
static func open_doors(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var doors: Array = [[250.0, 140.0, 330.0], [600.0, 170.0, 300.0], [1010.0, 140.0, 330.0], [1410.0, 250.0, 280.0], [2000.0, 160.0, 320.0], [2290.0, 150.0, 330.0], [2640.0, 300.0, 270.0], [3030.0, 170.0, 310.0], [3400.0, 330.0, 236.0]]
	var b: MeshPainter = c.layer(0.07)
	for i in doors.size():
		var dx: float = float(doors[i][0])
		var dw: float = float(doors[i][1])
		_empty_room(b, c, dx, dw, float(doors[i][2]), dx / c.w, i, rng)
	b.commit(c.host, -20, "ArtFar")
	var p: MeshPainter = c.layer(0.0)
	ceiling(p, c, 122.0)
	var wall: Color = PANEL.lightened(0.02)
	var x: float = -260.0
	p.grain = _conc(0.16)
	for e in doors + [[c.w + 260.0, 0.0, gy]]:
		var x0: float = float(e[0]) - float(e[1]) * 0.5
		p.rect_v(x, 132.0, x0 - x, gy - 132.0, wall.darkened(0.16), wall)
		if float(e[1]) > 0.0:
			p.rect_v(x0, 132.0, float(e[1]), float(e[2]) - 132.0, wall.darkened(0.16), wall.darkened(0.06))
		x = x0 + float(e[1])
	p.grain = 0.0
	# 매끈한 벽의 가로 줄눈과 걸레받이. 이 방은 정돈돼 있다.
	x = -260.0
	for e in doors + [[c.w + 260.0, 0.0, gy]]:
		var x1: float = float(e[0]) - float(e[1]) * 0.5 - 10.0
		p.rect(x, 372.0, x1 - x, 2.0, Color(0, 0, 0, 0.30))
		p.rect_v(x, gy - 22.0, x1 - x, 22.0, STEEL.darkened(0.16), STEEL.darkened(0.54))
		x = x1 + float(e[1]) + 20.0
	for i in doors.size():
		_open_door(p, float(doors[i][0]), float(doors[i][1]), float(doors[i][2]), gy, float(doors[i][0]) / c.w, i)
	for e in [[430.0, 90.0], [1190.0, 120.0], [1770.0, 90.0], [2470.0, 80.0]]:
		p.rect_v(float(e[0]), 132.0, float(e[1]), 7.0, Color(0.120, 0.124, 0.140), Color(0.080, 0.083, 0.095))
	p.commit(c.host, -12, "ArtWall")
	front(c, 1.4)

static func _dawn(t: float) -> Color:
	return Color(0.800, 0.880, 1.0).lerp(Color(1.0, 0.925, 0.735), clampf(t * 1.15 - 0.10, 0.0, 1.0))

static func _empty_room(b: MeshPainter, c: RoomCtx, x: float, w: float, top: float, t: float, idx: int, rng: RandomNumberGenerator) -> void:
	var v: Vector2 = c.behind(0.07, x - w * 0.5, x + w * 0.5)
	var day: Color = _dawn(t)
	var lit: float = 0.13 + 0.20 * t * t
	b.rect_v(v.x, top - 30.0, v.y, gy_of(c) - top + 40.0, Color(day.r * lit, day.g * lit, day.b * lit), Color(day.r * lit * 0.62, day.g * lit * 0.62, day.b * lit * 0.64))
	var mid: float = c.par(0.07, x)
	# 방 안쪽 창으로 새벽이 보인다.
	var ww: float = minf(w * 0.52, 130.0)
	var wx: float = mid - ww * (0.5 if idx % 2 == 0 else 0.2)
	b.rect(wx - 6.0, top + 28.0, ww + 12.0, 104.0, Color(day.r * lit * 0.4, day.g * lit * 0.4, day.b * lit * 0.42))
	b.begin_light()
	b.rect_v(wx, top + 34.0, ww, 92.0, _a(day, 0.26 + 0.30 * t), _a(day, 0.38 + 0.36 * t))
	b.glow(Vector2(wx + ww * 0.5, top + 100.0), w * 0.8, 170.0, _a(day, 0.14 + 0.30 * t), 1.2)
	b.end_light()
	b.rect(wx + ww * 0.5 - 1.5, top + 34.0, 3.0, 92.0, Color(day.r * lit * 0.4, day.g * lit * 0.4, day.b * lit * 0.42))
	# 빈 책상이나 의자
	var dk: Color = Color(day.r * lit * 0.34, day.g * lit * 0.34, day.b * lit * 0.38)
	var fy: float = gy_of(c)
	if idx % 3 == 0:
		b.rect(mid - 40.0, fy - 62.0, 84.0, 6.0, dk)
		b.rect(mid - 34.0, fy - 56.0, 5.0, 56.0, dk)
		b.rect(mid + 34.0, fy - 56.0, 5.0, 56.0, dk)
	elif idx % 3 == 1:
		b.rect(mid + 4.0, fy - 44.0, 36.0, 6.0, dk)
		b.rect(mid + 36.0, fy - 88.0, 5.0, 48.0, dk)
		b.rect(mid + 8.0, fy - 38.0, 4.0, 38.0, dk)
		b.rect(mid + 34.0, fy - 38.0, 4.0, 38.0, dk)
	else:
		b.rect(mid - 60.0, fy - 150.0, 40.0, 150.0, dk)
	rng.randf()

static func gy_of(c: RoomCtx) -> float:
	return c.gy

static func _open_door(p: MeshPainter, x: float, w: float, top: float, gy: float, t: float, idx: int) -> void:
	var day: Color = _dawn(t)
	var x0: float = x - w * 0.5
	var x1: float = x + w * 0.5
	# 바닥으로 드는 빛. 앞쪽에서 오므로 왼쪽으로 눕는다.
	p.begin_light()
	p.glow(Vector2(x - 30.0, gy - 4.0), w * 1.1, 20.0, _a(day, 0.30 + 0.34 * t))
	p.glow(Vector2(x, (top + gy) * 0.5), w * 1.15, (gy - top) * 0.72, _a(day, 0.07 + 0.17 * t), 1.3)
	p.end_light()
	p.grain = _metal(0.12)
	p.rect_v(x0 - 12.0, top - 13.0, w + 24.0, 14.0, STEEL.lightened(0.08), STEEL.darkened(0.42))
	p.rect_h(x0 - 12.0, top, 13.0, gy - top, STEEL.darkened(0.12), STEEL.darkened(0.50))
	p.rect_h(x1 - 1.0, top, 13.0, gy - top, STEEL.lightened(0.10), STEEL.darkened(0.44))
	# 벽으로 젖혀 둔 문짝
	var s: float = -1.0 if idx % 2 == 0 else 1.0
	var hx: float = x0 - 12.0 if s < 0.0 else x1 + 12.0
	var leaf: float = minf(w * 0.40, 74.0) * s
	var a: Color = Color(0.156 + 0.05 * t, 0.162 + 0.05 * t, 0.186 + 0.04 * t)
	p.poly_v(PackedVector2Array([Vector2(hx, top + 3.0), Vector2(hx + leaf, top + 13.0), Vector2(hx + leaf, gy - 5.0), Vector2(hx, gy)]), top, a.darkened(0.06), gy, a.darkened(0.34), 1.0)
	p.grain = 0.0
	p.rect(hx + leaf * 0.80 - 2.0, (top + gy) * 0.5 + 18.0, 4.0, 26.0, STEEL.lightened(0.14))
	p.begin_light()
	p.rect(hx - (3.0 if s < 0.0 else 0.0), top + 6.0, 3.0, gy - top - 8.0, _a(day, 0.24 + 0.34 * t))
	p.end_light()
