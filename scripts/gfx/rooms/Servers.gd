class_name Servers
extends RefCounted

# 서버 복도 세 방(열람실, 본실, 스위치룸). 막3 색: 군청 공기와 얼음 백(색상 224도).
# 2026-08-23 결정: 높이가 같은 랙을 붙여 긴 가로 덩어리로 세운다. 높이가 제각각이면 밤 빌딩으로 읽힌다.
# 표시등은 같은 높이에 짧은 가로줄로 찍고, 랙 사이의 밝은 통로는 화면마다 한 곳만 둔다.
# 데이터 센터, 도면에 없는 층, 격납고는 Vaults.gd 에 있다.

const ICE: Color = Color(0.812, 0.851, 0.961)
const AIR: Color = Color(0.074, 0.106, 0.188)
const STEEL: Color = Color(0.170, 0.193, 0.250)
const PANEL: Color = Color(0.124, 0.143, 0.192)
const RACK: Color = Color(0.092, 0.107, 0.148)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_server_hall:0":
			reading_room(c)
		"route_server_hall:1":
			main_hall(c)
		"route_server_hall:2":
			switch_room(c)
		_:
			return Vaults.build(c)
	return true

static func skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.268, 0.296, 0.356), Color(0.118, 0.134, 0.174), Color(0.90, 0.94, 1.0), MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.10))

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# ── 함께 쓰는 물건 ────────────────────────────────────────

# 붙어 선 랙의 긴 묶음. 이음과 표시등이 묶음 전체에서 같은 높이에 온다.
static func rack_wall(p: MeshPainter, x: float, top: float, w: float, base_y: float, col: Color, power: float, rng: RandomNumberGenerator) -> void:
	var h: float = base_y - top
	p.rect_v(x, top, w, h, col.lightened(0.02), col.darkened(0.40))
	p.rect_v(x - 3.0, top - 9.0, w + 6.0, 10.0, col.lightened(0.16), col.darkened(0.34))
	# 유닛 이음. 묶음을 가로로 읽히게 하는 선이다.
	var rows: Array = []
	var y: float = top + 12.0
	var k: int = 0
	while y < base_y - 12.0:
		var uh: float = [20.0, 13.0, 27.0, 13.0, 20.0, 34.0][k % 6]
		p.rect_v(x, y, w, uh - 4.0, col.lightened(0.05 if k % 3 == 0 else 0.0).darkened(0.12), col.darkened(0.44))
		p.rect(x, y + uh - 4.0, w, 4.0, Color(0.010, 0.013, 0.021, 0.86))
		if k % 6 in [1, 3, 4]:
			rows.append(y + (uh - 4.0) * 0.5)
		y += uh
		k += 1
	# 랙 한 대의 폭. 이음은 어둡게만 넣는다.
	var ux: float = x
	while ux < x + w - 24.0:
		var uw: float = minf([48.0, 56.0, 48.0, 62.0][rng.randi_range(0, 3)], x + w - ux)
		p.rect(ux + uw - 3.0, top, 3.0, h, Color(0.008, 0.010, 0.017, 0.78))
		for ry in rows:
			if rng.randf() < 0.42:
				var n: int = rng.randi_range(2, 5)
				p.begin_light(MeshPainter.LED if rng.randf() < 0.30 else MeshPainter.STEADY, rng.randf())
				for q in n:
					p.rect(ux + 9.0 + q * 5.5, float(ry) - 1.2, 3.0, 2.4, _a(ICE, (0.30 + 0.55 * rng.randf()) * power))
				p.end_light()
		ux += uw

# 랙 사이로 끝없이 이어지는 통로(소실점 하나). 이 층의 주광원이다.
static func aisle(b: MeshPainter, cx: float, half: float, top: float, base_y: float, power: float) -> void:
	var vp: Vector2 = Vector2(cx, lerpf(top, base_y, 0.46))
	b.rect_v(cx - half, top - 9.0, half * 2.0, base_y - top + 9.0, Color(0.150, 0.172, 0.228), Color(0.080, 0.092, 0.126))
	var n: int = 7
	var prev: float = 1.0
	for k in n:
		var s: float = 1.0 / (1.0 + 0.62 * (k + 1))
		if k == n - 1:
			s = 0.10
		var t: float = float(k) / float(n)
		var near: Color = RACK.lightened(0.05 + 0.20 * t)
		var far: Color = RACK.lightened(0.10 + 0.26 * t)
		for side in [-1.0, 1.0]:
			var sd: float = float(side)
			var a: Vector2 = vp + (Vector2(cx + sd * half, top) - vp) * prev
			var d: Vector2 = vp + (Vector2(cx + sd * half, base_y) - vp) * prev
			var e: Vector2 = vp + (Vector2(cx + sd * half, top) - vp) * s
			var f: Vector2 = vp + (Vector2(cx + sd * half, base_y) - vp) * s
			b.quad(a, e, f, d, near, far, far.darkened(0.30), near.darkened(0.45))
			b.line(e, f, maxf(1.0, 3.0 * s), Color(0.012, 0.015, 0.024, 0.66))
			b.begin_light()
			for r in [0.24, 0.50, 0.70]:
				b.line(a.lerp(d, float(r)), e.lerp(f, float(r)), 2.0 * prev, _a(ICE, 0.32 * power), _a(ICE, 0.50 * power))
			b.end_light()
		# 바닥과 천장 등. 안쪽으로 갈수록 촘촘해진다.
		var y0: float = vp.y + (base_y - vp.y) * prev
		var y1: float = vp.y + (base_y - vp.y) * s
		b.quad(Vector2(cx - half * prev, y0), Vector2(cx + half * prev, y0), Vector2(cx + half * s, y1), Vector2(cx - half * s, y1), Color(0.070, 0.081, 0.112), Color(0.070, 0.081, 0.112), Color(0.150, 0.172, 0.228), Color(0.150, 0.172, 0.228))
		var u0: float = vp.y + (top - vp.y) * lerpf(prev, s, 0.30)
		var u1: float = vp.y + (top - vp.y) * lerpf(prev, s, 0.62)
		var h0: float = half * 0.42 * lerpf(prev, s, 0.30)
		var h1: float = half * 0.42 * lerpf(prev, s, 0.62)
		b.begin_light()
		b.quad(Vector2(cx - h0, u0), Vector2(cx + h0, u0), Vector2(cx + h1, u1), Vector2(cx - h1, u1), _a(ICE, 0.80 * power), _a(ICE, 0.80 * power), _a(ICE, 0.80 * power), _a(ICE, 0.80 * power))
		b.end_light()
		prev = s
	b.begin_light()
	b.glow(vp, half * 0.42, (base_y - top) * 0.16, _a(ICE, 0.95 * power), 1.2)
	b.glow(vp, half * 1.9, (base_y - top) * 0.62, _a(ICE, 0.30 * power), 1.4)
	b.end_light()

# 유리벽 너머의 큰 랙실. 위는 전선 받침과 천장으로 닫혀 있다. aisles = 통로 자리(이 층의 x)
static func far_hall(c: RoomCtx, x0: float, x1: float, aisles: Array, rack_top: float, rng: RandomNumberGenerator) -> void:
	var base_y: float = c.gy - 40.0
	var b: MeshPainter = c.layer(0.42, AIR, 0.10)
	b.sky(x0, 60.0, x1 - x0, base_y - 60.0, [[0.0, Color(0.026, 0.031, 0.047)], [0.30, Color(0.066, 0.077, 0.108)], [0.50, Color(0.134, 0.154, 0.206)], [1.0, Color(0.058, 0.067, 0.094)]])
	# 천장 구조와 전선 받침
	b.rect_v(x0, 118.0, x1 - x0, 12.0, Color(0.078, 0.090, 0.124), Color(0.030, 0.035, 0.050))
	BackdropProps.truss_h(b, x0, 140.0, x1 - x0, 22.0, 46.0, 3.4, Color(0.060, 0.070, 0.098))
	for k in 3:
		b.rect_v(x0, rack_top - 74.0 + 17.0 * k, x1 - x0, 7.0 - k, Color(0.046, 0.054, 0.077), Color(0.027, 0.032, 0.046))
	b.rect_v(x0, rack_top - 26.0, x1 - x0, 5.0, Color(0.120, 0.138, 0.184), Color(0.050, 0.058, 0.082))
	var hx: float = x0 + rng.randf_range(20.0, 90.0)
	while hx < x1:
		b.rect(hx, 130.0, 3.0, rack_top - 150.0, Color(0.044, 0.052, 0.074))
		hx += rng.randf_range(110.0, 290.0)
	var x: float = x0
	for e in aisles + [x1 + 200.0]:
		var end: float = float(e) - 78.0
		rack_wall(b, x, rack_top, end - x, base_y, RACK.lightened(0.05), 0.75, rng)
		if float(e) < x1:
			aisle(b, float(e), 78.0, rack_top, base_y, 0.92)
			b.begin_light()
			b.glow(Vector2(float(e), rack_top - 16.0), 330.0, 60.0, _a(ICE, 0.22))
			b.end_light()
		x = float(e) + 78.0
	b.commit(c.host, -20, "ArtFar")

# 유리벽 한 구간. 칸 폭이 고르지 않고 가로 틀이 굵다.
static func glass(p: MeshPainter, x0: float, x1: float, y0: float, y1: float, rng: RandomNumberGenerator) -> void:
	p.grain = 0.0
	p.rect_v(x0, y0, x1 - x0, y1 - y0, Color(0.120, 0.150, 0.230, 0.14), Color(0.080, 0.100, 0.160, 0.24))
	p.grain = _metal()
	p.rect_v(x0 - 10.0, y0 - 6.0, x1 - x0 + 20.0, 15.0, STEEL.lightened(0.06), STEEL.darkened(0.46))
	p.rect_v(x0 - 10.0, y1 - 8.0, x1 - x0 + 20.0, 18.0, STEEL.lightened(0.08), STEEL.darkened(0.46))
	p.rect_h(x0 - 10.0, y0, 12.0, y1 - y0, STEEL.lightened(0.04), STEEL.darkened(0.46))
	p.rect_h(x1 - 2.0, y0, 12.0, y1 - y0, STEEL.darkened(0.04), STEEL.darkened(0.52))
	var x: float = x0 + rng.randf_range(180.0, 420.0)
	while x < x1 - 150.0:
		p.rect_h(x, y0, 7.0, y1 - y0, STEEL.darkened(0.06), STEEL.darkened(0.52))
		x += rng.randf_range(180.0, 420.0)
	p.grain = 0.0
	p.begin_light()
	x = x0 + rng.randf_range(20.0, 160.0)
	while x < x1 - 130.0:
		p.quad(Vector2(x + 70.0, y0 + 8.0), Vector2(x + 112.0, y0 + 8.0), Vector2(x + 34.0, y1 - 8.0), Vector2(x - 24.0, y1 - 8.0), _a(ICE, 0.030), _a(ICE, 0.030), _a(ICE, 0.0), _a(ICE, 0.0))
		x += rng.randf_range(300.0, 620.0)
	p.end_light()

static func _ceiling(p: MeshPainter, c: RoomCtx, y: float) -> void:
	p.grain = _metal(0.12)
	p.rect_v(-260.0, -400.0, c.w + 520.0, y + 400.0, Color(0.022, 0.026, 0.040), Color(0.054, 0.062, 0.088))
	p.rect_v(-260.0, y, c.w + 520.0, 14.0, STEEL.darkened(0.08), STEEL.darkened(0.54))
	p.grain = 0.0

# 광케이블 간선 다발. 오른쪽으로 갈수록 굵어진다. 사이로 빛이 가늘게 샌다.
static func _trunk(p: MeshPainter, x0: float, x1: float, y: float, h0: float, h1: float, rng: RandomNumberGenerator) -> void:
	var n: int = 11
	for k in n:
		var t: float = (k + 0.5) / float(n)
		var pts: PackedVector2Array = PackedVector2Array()
		var x: float = x0
		var ph: float = rng.randf() * TAU
		while x < x1 + 200.0:
			var h: float = lerpf(h0, h1, clampf((x - x0) / (x1 - x0), 0.0, 1.0))
			pts.append(Vector2(x, y + (t - 0.5) * h + sin(x * 0.0045 + ph) * h * 0.055))
			x += 170.0
		var col: Color = Color(0.112, 0.129, 0.174).darkened(absf(t - 0.32) * 0.9)
		p.path(pts, lerpf(h0, h1, 0.5) / n * 1.55, col)
		if k % 4 == 1:
			p.begin_light()
			p.path(pts, 1.6, _a(ICE, 0.17))
			p.end_light()
	var sx: float = x0 + 90.0
	while sx < x1:
		var h: float = lerpf(h0, h1, clampf((sx - x0) / (x1 - x0), 0.0, 1.0))
		p.rect_v(sx, y - h * 0.5 - 6.0, 13.0, h + 12.0, STEEL.lightened(0.02), STEEL.darkened(0.54))
		p.rect(sx + 5.0, y - h * 0.5 - 60.0, 3.0, 56.0, STEEL.darkened(0.42))
		sx += rng.randf_range(210.0, 480.0)

# 밟는 것과 바닥. 발판은 천장에서 매단 전선 받침 보도다.
static func front(c: RoomCtx, hang_y: float) -> void:
	var sk: TerrainSkin = skin()
	var t: MeshPainter = c.layer(0.0)
	Watch._ground(t, sk, c)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		t.grain = _metal()
		for k in [0.10, 0.90]:
			var x: float = pos.x - w * 0.5 + w * float(k) - 2.0
			if pos.y < 540.0:
				t.rect_h(x, hang_y, 4.0, pos.y - 10.0 - hang_y, STEEL.darkened(0.18), STEEL.darkened(0.56))
			else:
				t.rect_h(x, pos.y + 12.0, 6.0, c.gy - pos.y - 12.0, STEEL.darkened(0.26), STEEL.darkened(0.60))
		t.grain = 0.0
		if pos.y < 540.0:
			for q in 4:
				t.cable(Vector2(pos.x - w * 0.5 + 16.0 + q * 5.0, pos.y + 11.0), Vector2(pos.x + w * 0.5 - 22.0 - q * 9.0, pos.y + 11.0), 6.0 + 4.0 * q, 2.6, Color(0.066, 0.077, 0.108).darkened(0.12 * q), 10)
		sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# ── 서버 열람실 ───────────────────────────────────────────
# 출입 통제문, 긴 열람대, 본실로 가는 유리문 순으로 이어진다. 빛은 열람 단말의 화면에서 나온다.
static func reading_room(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var v: Vector2 = c.behind(0.42, 560.0, 2140.0)
	far_hall(c, v.x, v.x + v.y, [c.par(0.42, 1010.0), c.par(0.42, 2040.0)], 286.0, rng)
	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, c, 108.0)
	p.grain = _metal(0.12)
	BackdropProps.panel_wall(p, -260.0, 122.0, 820.0, gy - 122.0, PANEL.darkened(0.08), rng, 3)
	BackdropProps.panel_wall(p, 560.0, 122.0, 1180.0, 44.0, PANEL.darkened(0.08), rng, 1)
	BackdropProps.panel_wall(p, 560.0, 418.0, 1180.0, gy - 418.0, PANEL.darkened(0.18), rng, 1)
	BackdropProps.panel_wall(p, 1740.0, 122.0, 210.0, gy - 122.0, PANEL.darkened(0.08), rng, 3)
	BackdropProps.panel_wall(p, 1950.0, 122.0, 184.0, 200.0, PANEL.darkened(0.08), rng, 1)
	BackdropProps.panel_wall(p, 2134.0, 122.0, c.w + 260.0 - 2134.0, gy - 122.0, PANEL.darkened(0.12), rng, 3)
	p.grain = 0.0
	glass(p, 570.0, 1730.0, 166.0, 420.0, rng)
	_access_gate(p, 232.0, gy)
	# 열람대. 낮은 랙이 받치고 단말이 줄지어 있다.
	p.grain = _metal(0.12)
	p.rect_v(596.0, 506.0, 1108.0, 10.0, STEEL.lightened(0.06), STEEL.darkened(0.44))
	p.grain = 0.0
	rack_wall(p, 612.0, 526.0, 520.0, gy, RACK.darkened(0.10), 0.34, rng)
	rack_wall(p, 1240.0, 526.0, 448.0, gy, RACK.darkened(0.10), 0.34, rng)
	p.rect_v(1132.0, 516.0, 108.0, gy - 516.0, Color(0.030, 0.035, 0.050), Color(0.022, 0.026, 0.038))
	for e in [[664.0, 1.0], [772.0, 0.75], [936.0, 0.0], [1040.0, 1.0], [1282.0, 0.55], [1398.0, 1.0], [1568.0, 0.0], [1640.0, 0.62]]:
		_reader(p, float(e[0]), 506.0, float(e[1]), rng)
	for e in [716.0, 992.0, 1176.0, 1340.0, 1604.0]:
		_chair(p, float(e), gy)
	# 본실로 가는 유리문
	glass(p, 1960.0, 2124.0, 330.0, gy + 4.0, rng)
	p.rect_h(2038.0, 336.0, 9.0, gy - 336.0, STEEL.lightened(0.02), STEEL.darkened(0.50))
	for q in [2026.0, 2054.0]:
		p.rect_h(float(q), 452.0, 4.0, 62.0, STEEL.lightened(0.20), STEEL.darkened(0.20))
	p.begin_light()
	p.quad(Vector2(1966.0, gy - 60.0), Vector2(2120.0, gy - 60.0), Vector2(2150.0, gy), Vector2(1920.0, gy), _a(ICE, 0.0), _a(ICE, 0.0), _a(ICE, 0.20), _a(ICE, 0.20))
	p.end_light()
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.20)
	p.text(Vector2(112.0, 216.0), "서버 열람실", 34.0, Color(0.240, 0.268, 0.334), 0.5, 1.0, 1.4, 0.4)
	p.text(Vector2(112.0, 260.0), "접근 기록", 22.0, Color(0.230, 0.256, 0.320), 0.5, 1.0, 0.8, 0.35)
	p.grain = 0.0
	BackdropProps.tube_lamp(p, 400.0, 130.0, 118.0, ICE, STEEL, gy, 0.56)
	BackdropProps.tube_lamp(p, 1786.0, 130.0, 108.0, ICE, STEEL, gy, 0.40)
	p.commit(c.host, -12, "ArtWall")
	front(c, 120.0)

# 출입 통제문. 유리 날개가 열려 있다.
static func _access_gate(p: MeshPainter, x: float, gy: float) -> void:
	p.grain = _metal(0.16)
	p.rect_h(x, 316.0, 26.0, gy - 316.0, STEEL.lightened(0.05), STEEL.darkened(0.44))
	p.rect_h(x + 196.0, 316.0, 26.0, gy - 316.0, STEEL.lightened(0.02), STEEL.darkened(0.48))
	p.rect_v(x - 12.0, 292.0, 246.0, 28.0, STEEL.lightened(0.08), STEEL.darkened(0.42))
	p.rect_h(x + 26.0, 320.0, 170.0, gy - 320.0, PANEL.darkened(0.44), PANEL.darkened(0.30))
	p.grain = 0.0
	for e in [[x + 30.0, 46.0], [x + 146.0, 46.0]]:
		p.rect_v(float(e[0]), 392.0, float(e[1]), gy - 392.0, Color(0.170, 0.200, 0.276, 0.55), Color(0.090, 0.106, 0.150, 0.55))
		p.rect(float(e[0]), 392.0, float(e[1]), 2.4, Color(0.420, 0.460, 0.560))
	p.rect_v(x + 236.0, 470.0, 24.0, gy - 470.0, STEEL.darkened(0.10), STEEL.darkened(0.52))
	p.quad(Vector2(x + 230.0, 470.0), Vector2(x + 262.0, 452.0), Vector2(x + 268.0, 462.0), Vector2(x + 236.0, 482.0), STEEL.lightened(0.16), STEEL.lightened(0.10), STEEL.darkened(0.30), STEEL.darkened(0.20))
	p.begin_light()
	p.rect(x + 40.0, 303.0, 142.0, 6.0, _a(ICE, 0.60))
	p.glow(Vector2(x + 111.0, 330.0), 130.0, 60.0, _a(ICE, 0.24))
	p.line(Vector2(x + 240.0, 470.0), Vector2(x + 260.0, 459.0), 3.0, _a(ICE, 0.70))
	p.end_light()

# 열람 단말 하나. power 가 0이면 꺼져 있다.
static func _reader(p: MeshPainter, x: float, y: float, power: float, rng: RandomNumberGenerator) -> void:
	p.rect_v(x + 26.0, y - 16.0, 8.0, 16.0, STEEL.darkened(0.30), STEEL.darkened(0.60))
	p.rect_v(x + 14.0, y - 4.0, 32.0, 4.0, STEEL.darkened(0.10), STEEL.darkened(0.50))
	p.rect_v(x - 3.0, y - 60.0, 66.0, 46.0, STEEL.darkened(0.30), STEEL.darkened(0.66))
	if power <= 0.0:
		p.rect_v(x, y - 57.0, 60.0, 40.0, Color(0.020, 0.024, 0.036), Color(0.032, 0.038, 0.054))
		return
	p.rect_v(x, y - 57.0, 60.0, 40.0, Color(0.150, 0.172, 0.230), Color(0.110, 0.127, 0.172))
	p.begin_light(MeshPainter.STEADY if rng.randf() < 0.8 else MeshPainter.FAULTY, rng.randf())
	p.rect_v(x, y - 57.0, 60.0, 40.0, _a(ICE, 0.22 * power), _a(ICE, 0.13 * power))
	var ly: float = y - 51.0
	while ly < y - 22.0:
		p.rect(x + 6.0, ly, rng.randf_range(16.0, 46.0), 2.0, _a(ICE, rng.randf_range(0.30, 0.62) * power))
		ly += 5.0
	p.glow(Vector2(x + 30.0, y - 36.0), 92.0, 70.0, _a(ICE, 0.30 * power))
	p.glow(Vector2(x + 30.0, y + 1.0), 70.0, 9.0, _a(ICE, 0.42 * power))
	p.end_light()

static func _chair(p: MeshPainter, x: float, gy: float) -> void:
	var col: Color = Color(0.040, 0.047, 0.066)
	p.rect_v(x - 13.0, gy - 82.0, 26.0, 36.0, col.lightened(0.04), col)
	p.rect(x - 17.0, gy - 44.0, 34.0, 7.0, col)
	p.rect(x - 2.0, gy - 38.0, 4.0, 28.0, col.darkened(0.2))
	p.rect(x - 15.0, gy - 11.0, 30.0, 4.0, col.darkened(0.2))

# ── 서버 본실 ─────────────────────────────────────────────
# 유리벽 너머로 랙이 끝없이 이어지고, 천장의 광케이블 간선이 오른쪽으로 갈수록 굵어진다.
static func main_hall(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var s: Rect2 = c.span(0.42)
	var spots: Array = []
	for e in [700.0, 1560.0, 2500.0, 3420.0, 4250.0]:
		spots.append(c.par(0.42, float(e)))
	far_hall(c, s.position.x, s.end.x, spots, 306.0, rng)
	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, c, 78.0)
	var solid: Array = [[-260.0, 330.0], [980.0, 1240.0], [1800.0, 1960.0], [2690.0, 3080.0], [3820.0, 3960.0], [4430.0, c.w + 260.0]]
	p.grain = _metal(0.12)
	BackdropProps.panel_wall(p, -260.0, gy - 84.0, c.w + 520.0, 86.0, PANEL.darkened(0.14), rng, 1)
	var prev: float = -260.0
	for e in solid:
		var x0: float = float(e[0])
		var x1: float = float(e[1])
		p.grain = _metal(0.12)
		BackdropProps.panel_wall(p, x0, 92.0, x1 - x0, gy - 176.0, PANEL.darkened(0.06), rng, 3)
		if x0 > prev + 20.0:
			glass(p, prev + 10.0, x0 - 10.0, 176.0, gy - 90.0, rng)
			p.grain = _metal(0.12)
			BackdropProps.panel_wall(p, prev, 92.0, x0 - prev, 80.0, PANEL.darkened(0.10), rng, 1)
		prev = x1
	p.grain = 0.0
	_trunk(p, -260.0, c.w + 260.0, 132.0, 30.0, 74.0, rng)
	for e in [[90.0, 112.0, 0.40], [1052.0, 118.0, 0.72], [2790.0, 150.0, 0.86], [4560.0, 110.0, 0.50]]:
		BackdropProps.tube_lamp(p, float(e[0]), 196.0, float(e[1]), ICE, STEEL, gy, float(e[2]), 26.0)
	BackdropProps.door_steel(p, 1068.0, gy, 88.0, 152.0, STEEL.darkened(0.12), ICE)
	_desk_corner(p, 2806.0, gy, rng)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.20)
	p.text(Vector2(140.0, 262.0), "서버실 07", 42.0, Color(0.240, 0.268, 0.334), 0.5, 2.0, 1.4, 0.35)
	p.text(Vector2(140.0, 318.0), "코어 접근", 23.0, Color(0.230, 0.256, 0.320), 0.5, 1.0, 0.7, 0.35)
	p.text(Vector2(2885.0, 262.0), "C 구역", 56.0, Color(0.240, 0.268, 0.334), 0.5, 2.0, 1.8, 0.35)
	p.text(Vector2(4620.0, 262.0), "코어", 62.0, Color(0.240, 0.268, 0.334), 0.5, 4.0, 2.0, 0.35)
	p.grain = 0.0
	p.commit(c.host, -12, "ArtWall")
	front(c, 160.0)

# 유지보수 자리. 화면 두 개와 의자.
static func _desk_corner(p: MeshPainter, x: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.14)
	p.rect_v(x, gy - 74.0, 190.0, 9.0, STEEL.lightened(0.08), STEEL.darkened(0.40))
	p.rect_v(x + 10.0, gy - 65.0, 9.0, 65.0, STEEL.darkened(0.20), STEEL.darkened(0.56))
	p.rect_v(x + 122.0, gy - 65.0, 58.0, 62.0, STEEL.darkened(0.22), STEEL.darkened(0.58))
	p.grain = 0.0
	_reader(p, x + 22.0, gy - 74.0, 1.0, rng)
	_reader(p, x + 104.0, gy - 74.0, 0.55, rng)
	_chair(p, x + 74.0, gy)

# ── 코어 스위치룸 ─────────────────────────────────────────
# 벽 전체가 패치 패널이다. 광섬유가 쏟아져 오른쪽 한 점, 핵심부로 가는 인입구로 모인다.
static func switch_room(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var hub: Vector2 = Vector2(2230.0, 300.0)
	var r: float = 104.0
	# 인입구 너머의 수직 덕트
	var b: MeshPainter = c.layer(0.30)
	var v: Vector2 = c.behind(0.30, hub.x - r, hub.x + r)
	b.rect_v(v.x, hub.y - r - 20.0, v.y, r * 2.0 + 40.0, Color(0.120, 0.138, 0.186), Color(0.026, 0.031, 0.046))
	var mid: float = c.par(0.30, hub.x)
	for k in 7:
		var bx: float = mid - 84.0 + 28.0 * k
		BackdropProps.tube_v(b, bx, hub.y - r - 20.0, r * 2.0 + 40.0, 9.0 + 3.0 * float(k % 3), Color(0.100, 0.115, 0.156).darkened(0.08 * absf(k - 3.0)))
	b.begin_light()
	b.rect(mid - 3.0, hub.y - r - 20.0, 6.0, r * 2.0 + 40.0, _a(ICE, 0.62))
	b.glow(Vector2(mid, hub.y - 40.0), 110.0, 150.0, _a(ICE, 0.46), 1.3)
	b.end_light()
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, c, 100.0)
	p.grain = _metal(0.12)
	BackdropProps.panel_wall(p, -260.0, 114.0, 420.0, gy - 114.0, PANEL.darkened(0.08), rng, 3)
	p.rect_v(160.0, 114.0, 1880.0, gy - 114.0, PANEL.darkened(0.44), PANEL.darkened(0.58))
	# 인입구 둘레의 벽
	for k in 32:
		var q0: Vector2 = Vector2.from_angle(TAU * k / 32.0)
		var q1: Vector2 = Vector2.from_angle(TAU * (k + 1) / 32.0)
		p.quad(hub + Watch._on_box(q0, 190.0, 186.0), hub + Watch._on_box(q1, 190.0, 186.0), hub + q1 * r, hub + q0 * r, PANEL.darkened(0.12), PANEL.darkened(0.12), PANEL.darkened(0.34), PANEL.darkened(0.34))
	BackdropProps.panel_wall(p, 2040.0, 486.0, 380.0, gy - 486.0, PANEL.darkened(0.18), rng, 1)
	BackdropProps.panel_wall(p, 2420.0, 114.0, c.w + 260.0 - 2420.0, gy - 114.0, PANEL.darkened(0.10), rng, 3)
	p.grain = 0.0
	# 패치 패널. 폭이 다른 틀에 단자 줄이 빼곡하다.
	var ports: Array = []
	var x: float = 176.0
	while x < 2010.0:
		var w: float = minf(rng.randf_range(150.0, 300.0), 2028.0 - x)
		if w < 90.0:
			break
		_patch_frame(p, x, 128.0, w - 10.0, gy - 140.0, ports, rng)
		x += w
	# 쏟아지는 광섬유. 단자에서 나와 처졌다가 인입구로 모인다.
	for k in 96:
		var at: Vector2 = ports[rng.randi_range(0, ports.size() - 1)]
		_fiber(p, at, hub, rng, 0.16 + 0.34 * rng.randf())
	# 인입구 틀
	p.grain = _metal(0.16)
	p.ring(hub, r - 4.0, r + 24.0, STEEL.darkened(0.18), 56)
	p.ring(hub, r + 17.0, r + 25.0, STEEL.lightened(0.06), 56)
	p.ring(hub, r - 5.0, r + 2.0, STEEL.lightened(0.10), 56)
	for k in 12:
		p.disc(hub + Vector2.from_angle(TAU * (k + 0.5) / 12.0) * (r + 11.0), 3.2, STEEL.lightened(0.18))
	p.grain = 0.0
	p.begin_light()
	p.glow(hub + Vector2(-40.0, 0.0), 300.0, 210.0, _a(ICE, 0.26), 1.4)
	p.glow(Vector2(hub.x - 60.0, gy - 4.0), 420.0, 24.0, _a(ICE, 0.26))
	p.end_light()
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.20)
	p.text(Vector2(80.0, 230.0), "코어 스위치룸", 21.0, Color(0.250, 0.279, 0.347), 0.5, 0.0, 0.8, 0.3)
	p.text(Vector2(80.0, 262.0), "무전 끊김", 17.0, Color(0.230, 0.256, 0.320), 0.5, 1.0, 0.7, 0.35)
	p.grain = 0.0
	BackdropProps.tube_lamp(p, 2470.0, 122.0, 96.0, ICE, STEEL, gy, 0.44)
	p.commit(c.host, -12, "ArtWall")
	front(c, 112.0)

# 패치 패널 틀 하나. 단자 줄은 같은 높이에 맞고, 켜진 단자는 무리 지어 있다. 단자 자리를 ports 에 담는다.
static func _patch_frame(p: MeshPainter, x: float, y: float, w: float, h: float, ports: Array, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.10)
	p.rect_v(x, y, w, h, RACK.lightened(0.05), RACK.darkened(0.34))
	p.rect_h(x, y, 7.0, h, STEEL.darkened(0.12), STEEL.darkened(0.50))
	p.rect_h(x + w - 7.0, y, 7.0, h, STEEL.darkened(0.22), STEEL.darkened(0.56))
	p.grain = 0.0
	var lit: float = rng.randf_range(0.08, 0.36)
	var yy: float = y + 14.0
	var k: int = 0
	while yy < y + h - 26.0:
		if k % 4 == 3:
			# 전선 정리 칸
			p.rect_v(x + 10.0, yy, w - 20.0, 17.0, Color(0.020, 0.024, 0.036), Color(0.034, 0.040, 0.057))
			for q in 3:
				p.cable(Vector2(x + 12.0, yy + 4.0 + q * 3.0), Vector2(x + w - 12.0, yy + 5.0 + q * 3.0), rng.randf_range(2.0, 7.0), 2.2, Color(0.124, 0.142, 0.190).darkened(rng.randf_range(0.0, 0.4)), 8)
		else:
			p.rect_v(x + 10.0, yy, w - 20.0, 17.0, RACK.lightened(0.10), RACK.darkened(0.10))
			var px: float = x + 17.0
			var on: bool = rng.randf() < lit
			while px < x + w - 20.0:
				p.rect(px, yy + 5.0, 6.0, 7.0, Color(0.014, 0.017, 0.026))
				if on and rng.randf() < 0.75:
					p.begin_light(MeshPainter.STEADY if rng.randf() < 0.8 else MeshPainter.LED, rng.randf())
					p.rect(px + 1.0, yy + 6.0, 4.0, 5.0, _a(ICE, rng.randf_range(0.45, 0.95)))
					p.end_light()
				if rng.randf() < 0.10:
					on = not on and rng.randf() < lit * 1.6
				if rng.randf() < 0.18:
					ports.append(Vector2(px + 3.0, yy + 9.0))
				px += 11.0
		yy += 21.0
		k += 1

# 단자에서 나온 광섬유 한 가닥. 아래로 처졌다가 인입구 왼쪽으로 모여든다.
static func _fiber(p: MeshPainter, at: Vector2, hub: Vector2, rng: RandomNumberGenerator, a: float) -> void:
	var far: float = clampf((hub.x - at.x) / 2000.0, 0.0, 1.0)
	var into: Vector2 = hub + Vector2(-96.0, rng.randf_range(-34.0, 34.0))
	var dip: Vector2 = Vector2(lerpf(at.x, hub.x, 0.30), at.y + rng.randf_range(60.0, 210.0) * (0.5 + far))
	dip.y = minf(dip.y, 536.0)
	var pull: Vector2 = Vector2(lerpf(at.x, hub.x, 0.74), into.y + rng.randf_range(6.0, 90.0) * (0.4 + far))
	var pts: PackedVector2Array = PackedVector2Array()
	for k in 19:
		var t: float = k / 18.0
		pts.append(at.bezier_interpolate(dip, pull, into, t))
	p.path(pts, 1.8, Color(0.300, 0.338, 0.430, a))
	p.begin_light()
	p.path(pts, 0.9, _a(ICE, a * 0.62))
	p.end_light()
