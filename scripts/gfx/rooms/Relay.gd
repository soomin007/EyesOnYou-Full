class_name Relay
extends RefCounted

# 전파를 다루는 곳(통신 중계소 세 방). 변전소가 선이 처지는 방이라면 여기는 선이 곧은 방이다: 접시의 축, 도파관, 지선.
# 막4 색(채도를 뺀 잿빛, 투광 백). 색이 있는 빛은 쓰지 않는다. 항공 장애등도 그리지 않는다.

const FLOOD: Color = Color(0.945, 0.937, 0.902)
const STEEL: Color = Color(0.205, 0.207, 0.210)
const PANEL: Color = Color(0.158, 0.160, 0.163)
const CONC: Color = Color(0.166, 0.166, 0.163)
const DISH: Color = Color(0.300, 0.300, 0.296)
const AIR: Color = Color(0.106, 0.110, 0.118)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_relay_station:0":
			dish_yard(c)
		"route_relay_station:1":
			transmitter_hall(c)
		"route_relay_station:2":
			mast_base(c)
		_:
			return false
	return true

static func skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.318, 0.318, 0.312), Color(0.150, 0.150, 0.148), Color(0.97, 0.96, 0.93), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.26))

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# ── 함께 쓰는 물건 ────────────────────────────────────────

# 구름이 낮게 깔린 잿빛 밤. 막4 바깥 방이 함께 쓴다.
static func night(c: RoomCtx, horizon_y: float, rng: RandomNumberGenerator, city_h: float = 40.0) -> void:
	var p: MeshPainter = SkyKit.night(c, Color(0.060, 0.064, 0.072), Color(0.122, 0.126, 0.135), Color(0.244, 0.243, 0.234), horizon_y)
	var r: Rect2 = c.span(1.0, 40.0)
	SkyKit.clouds(p, Rect2(r.position.x, horizon_y - 430.0, r.size.x, 300.0), 9, Color(0.142, 0.146, 0.155, 0.55), Color(0.280, 0.279, 0.268, 0.24), rng)
	p.commit(c.host, -22, "ArtSky")
	if city_h <= 0.0:
		return
	var b: MeshPainter = c.layer(0.88, Color(0.122, 0.125, 0.132), 0.36)
	var s: Rect2 = c.span(0.88, 40.0)
	SkyKit.city(b, s.position.x, s.end.x, horizon_y + 18.0, city_h * 0.3, city_h, Color(0.084, 0.087, 0.093), Color(0.90, 0.89, 0.84, 0.7), rng, 0.12, 0.42)
	b.commit(c.host, -21, "ArtFar")

# 접시 안테나. at 은 접시 가운데, rot 은 바라보는 방향. 급전부의 작업등이 접시 속을 비춘다.
static func _dish(p: MeshPainter, at: Vector2, r: float, rot: float, col: Color, power: float) -> void:
	p.push(at, Vector2.ONE, rot)
	# 뒤통과 뼈대
	var back: PackedVector2Array = PackedVector2Array()
	for k in 17:
		var a: float = PI * 0.5 + PI * float(k) / 16.0
		back.append(Vector2(cos(a) * r * 0.40, sin(a) * r))
	p.poly_v(back, -r, col.darkened(0.18), r, col.darkened(0.66), 1.2)
	for k in 5:
		var v: float = -0.66 + 0.33 * k
		p.path(PackedVector2Array([Vector2(-r * 0.40, 0.0), Vector2(-r * 0.30, v * r * 0.62), Vector2(-r * 0.02, v * r)]), maxf(1.2, r * 0.014), col.darkened(0.34))
	# 앞면
	p.oval(Vector2.ZERO, r * 0.36, r, col.lightened(0.16))
	p.oval(Vector2(r * 0.012, 0.0), r * 0.335, r * 0.965, col.darkened(0.34))
	p.oval(Vector2(-r * 0.03, r * 0.05), r * 0.25, r * 0.78, col.darkened(0.44))
	p.oval(Vector2(-r * 0.06, r * 0.08), r * 0.13, r * 0.44, col.darkened(0.52))
	for k in 12:
		var a: float = TAU * (float(k) + 0.5) / 12.0
		p.line(Vector2(-r * 0.06 + cos(a) * r * 0.02, r * 0.04 + sin(a) * r * 0.08), Vector2(r * 0.012 + cos(a) * r * 0.33, sin(a) * r * 0.95), maxf(0.8, r * 0.007), Color(0, 0, 0, 0.30))
	if power > 0.0:
		p.begin_light()
		p.glow(Vector2(r * 0.02, 0.0), r * 0.36, r * 0.86, _a(FLOOD, 0.52 * power), 1.1)
		p.glow(Vector2(-r * 0.02, -r * 0.10), r * 0.20, r * 0.46, _a(FLOOD, 0.34 * power), 1.2)
		p.end_light()
	# 급전부와 버팀대
	var f: Vector2 = Vector2(r * 0.80, 0.0)
	for e in [Vector2(r * 0.10, -r * 0.92), Vector2(r * 0.10, r * 0.92), Vector2(r * 0.30, r * 0.20)]:
		p.line(e, f, maxf(1.6, r * 0.020), col.darkened(0.10))
	p.rect_v(f.x - r * 0.05, -r * 0.055, r * 0.13, r * 0.11, col.lightened(0.10), col.darkened(0.45))
	if power > 0.0:
		p.begin_light()
		p.glint(f + Vector2(-r * 0.05, 0.0), r * 0.20, _a(FLOOD, 0.95 * power))
		p.glow(f, r * 0.55, r * 0.55, _a(FLOOD, 0.24 * power))
		p.end_light()
	p.pop()

# 접시를 얹은 받침탑. 위로 갈수록 좁은 콘크리트 기둥과 축.
static func _pedestal(p: MeshPainter, at: Vector2, r: float, rot: float, gy: float, col: Color) -> void:
	var hub: Vector2 = at + Vector2.from_angle(rot) * (-r * 0.34)
	var w: float = r * 0.30
	p.grain = _conc(0.26)
	var pts: PackedVector2Array = PackedVector2Array([Vector2(hub.x - w * 0.62, hub.y + r * 0.10), Vector2(hub.x + w * 0.62, hub.y + r * 0.10), Vector2(hub.x + w * 1.15, gy), Vector2(hub.x - w * 1.15, gy)])
	p.poly_v(pts, hub.y, CONC.lightened(0.02), gy, CONC.darkened(0.50), 1.0)
	p.quad(Vector2(hub.x + w * 0.20, hub.y + r * 0.10), Vector2(hub.x + w * 0.62, hub.y + r * 0.10), Vector2(hub.x + w * 1.15, gy), Vector2(hub.x + w * 0.44, gy), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.32), Color(0, 0, 0, 0.36), Color(0, 0, 0, 0.0))
	p.grain = _metal()
	p.rect_v(hub.x - w * 0.90, hub.y + r * 0.04, w * 1.8, r * 0.09, col.darkened(0.12), col.darkened(0.56))
	p.disc(hub, r * 0.15, col.darkened(0.40))
	p.disc(hub, r * 0.095, col.darkened(0.10))
	p.line(hub, at, r * 0.16, col.darkened(0.36))
	p.grain = 0.0

# 사각 도파관. 가로와 세로로만 꺾인다. 꺾이는 곳은 바깥 모서리를 깎고, 이음매마다 판이 덧대어 있다.
static func guide(p: MeshPainter, pts: Array, t: float, col: Color) -> void:
	p.grain = _metal(0.16)
	var h: float = t * 0.5
	var n: int = pts.size()
	for i in n - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d: Vector2 = (b - a).normalized()
		if i > 0:
			a += d * h
		if i < n - 2:
			b -= d * h
		if absf(d.x) > 0.5:
			var x0: float = minf(a.x, b.x)
			var w: float = absf(b.x - a.x)
			p.rect_v(x0, a.y - h, w, t * 0.36, col.lightened(0.18), col.lightened(0.05))
			p.rect_v(x0, a.y - h + t * 0.36, w, t * 0.64, col.darkened(0.04), col.darkened(0.55))
			var fx: float = x0 + 26.0
			while fx < x0 + w - 10.0:
				p.rect_v(fx, a.y - h - 4.0, 5.0, t + 8.0, col.lightened(0.22), col.darkened(0.45))
				fx += 150.0 + fmod(absf(fx) * 0.37, 90.0)
		else:
			var y0: float = minf(a.y, b.y)
			var hh: float = absf(b.y - a.y)
			p.rect_h(a.x - h, y0, t * 0.36, hh, col.lightened(0.14), col.lightened(0.02))
			p.rect_h(a.x - h + t * 0.36, y0, t * 0.64, hh, col.darkened(0.06), col.darkened(0.58))
			if hh > 34.0:
				p.rect_h(a.x - h - 4.0, y0 + hh * 0.5 - 2.5, t + 8.0, 5.0, col.lightened(0.20), col.darkened(0.40))
	for i in range(1, n - 1):
		var q: Vector2 = pts[i]
		var d0: Vector2 = (q - (pts[i - 1] as Vector2)).normalized()
		var d1: Vector2 = ((pts[i + 1] as Vector2) - q).normalized()
		p.poly_v(PackedVector2Array([q - (d0 + d1) * h, q - d1 * h, q + d0 * h, q + (d0 + d1) * h, q + (d1 - d0) * h]), q.y - h, col.lightened(0.14), q.y + h, col.darkened(0.44), 0.8)
	p.grain = 0.0

# ── 중계소 1, 접시 마당 ───────────────────────────────────
# 왼쪽의 큰 접시 하나에서 오른쪽의 작은 접시 여럿으로 바뀐다. 모두 같은 하늘을 본다.
static func dish_yard(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	night(c, 556.0, rng)
	var b: MeshPainter = c.layer(0.55, AIR, 0.30)
	var v: Vector2 = c.behind(0.55, -260.0, c.w + 260.0)
	_outer_wall(b, v.x, v.x + v.y, 566.0, rng)
	b.commit(c.host, -20, "ArtMid")
	var m: MeshPainter = c.layer(0.24, AIR, 0.18)
	var f: Vector2 = c.behind(0.24, -260.0, c.w + 260.0)
	m.grain = _conc(0.30)
	m.rect_v(f.x, 560.0, f.y, 60.0, Color(0.094, 0.095, 0.096), Color(0.048, 0.049, 0.050))
	m.grain = 0.0
	BackdropProps.fence(m, f.x, 564.0, f.y, 112.0, Color(0.140, 0.142, 0.145), 176.0, true)
	m.commit(c.host, -18, "ArtFence")

	var p: MeshPainter = c.layer(0.0)
	var axis: float = -0.62
	for e in [[330.0, 280.0, 196.0, 1.0], [1385.0, 308.0, 126.0, 0.52], [2220.0, 372.0, 82.0, 0.0], [2408.0, 402.0, 62.0, 0.26], [2820.0, 384.0, 72.0, 0.36], [2964.0, 424.0, 48.0, 0.0]]:
		var at: Vector2 = Vector2(float(e[0]), float(e[1]))
		_pedestal(p, at, float(e[2]), axis, gy, STEEL)
		_dish(p, at, float(e[2]), axis, DISH, float(e[3]))
	# 접시 사이를 잇는 도파관 다리
	for e in [[430.0, 1318.0, 556.0, 15.0], [1436.0, 2196.0, 560.0, 12.0], [2446.0, 2790.0, 564.0, 9.0]]:
		var x0: float = float(e[0])
		var x1: float = float(e[1])
		guide(p, [Vector2(x0, float(e[2])), Vector2(x1, float(e[2]))], float(e[3]), STEEL.darkened(0.30))
		var lx: float = x0 + 40.0
		while lx < x1:
			p.rect_h(lx, float(e[2]) + float(e[3]) * 0.5, 4.0, gy - float(e[2]), STEEL.darkened(0.36), STEEL.darkened(0.62))
			lx += rng.randf_range(120.0, 230.0)
	BackdropProps.sign_plate(p, 1152.0, 398.0, 138.0, 62.0, Color(0.212, 0.212, 0.206), [["중계 설비", 20.0, Color(0.052, 0.052, 0.050)], ["출력 점검 중", 14.0, Color(0.052, 0.052, 0.050)]])
	p.rect(1218.0, 460.0, 5.0, gy - 460.0, STEEL.darkened(0.3))
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	sk.street(t, -220.0, c.w + 220.0, gy, rng, 1.1)
	t.begin_light()
	t.glow(Vector2(470.0, gy + 5.0), 330.0, 15.0, _a(FLOOD, 0.26))
	t.glow(Vector2(1470.0, gy + 5.0), 230.0, 13.0, _a(FLOOD, 0.14))
	t.glow(Vector2(450.0, gy + 92.0), 210.0, 12.0, _a(FLOOD, 0.10))
	t.end_light()
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		t.grain = _metal()
		if pos.y < 500.0:
			BackdropProps.scaffold(t, pos.x - w * 0.5 + 12.0, pos.y + 12.0, w - 24.0, gy, STEEL.darkened(0.34))
		sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 시설의 긴 외벽. 지붕 높이가 다른 덩어리가 겹쳐 서 있고 불 켜진 창은 드물다.
static func _outer_wall(p: MeshPainter, x0: float, x1: float, base_y: float, rng: RandomNumberGenerator) -> void:
	var x: float = x0
	var since: int = 1
	while x < x1:
		var w: float = rng.randf_range(210.0, 460.0)
		var h: float = rng.randf_range(120.0, 236.0)
		var tone: float = rng.randf_range(0.0, 0.14)
		var col: Color = Color(0.136, 0.138, 0.143).darkened(tone)
		p.grain = _conc(0.16)
		p.rect_v(x, base_y - h, w + 2.0, h, col, col.darkened(0.42))
		p.rect_v(x - 3.0, base_y - h - 5.0, w + 8.0, 7.0, col.lightened(0.14), col.darkened(0.2))
		p.grain = 0.0
		for k in rng.randi_range(1, 2):
			var ux: float = x + rng.randf_range(20.0, w - 70.0)
			p.rect_v(ux, base_y - h - rng.randf_range(18.0, 34.0), rng.randf_range(26.0, 58.0), 36.0, col.lightened(0.02), col.darkened(0.3))
		since += 1
		if since >= 2 and rng.randf() < 0.7:
			since = 0
			BackdropProps.window_lit(p, x + w * rng.randf_range(0.2, 0.6), base_y - h + rng.randf_range(34.0, 58.0), rng.randf_range(38.0, 64.0), 15.0, FLOOD, col.darkened(0.4), 3, 1, 0.42)
		else:
			p.rect_v(x + w * 0.24, base_y - h + 46.0, w * 0.44, 13.0, col.darkened(0.52), col.darkened(0.40))
		x += w * rng.randf_range(0.86, 1.0)

# ── 중계소 2, 송신기 홀 ───────────────────────────────────
# 캐비닛에서 나온 사각 도파관이 천장을 굽이친다. 오른쪽으로 갈수록 캐비닛이 커지고 도파관이 굵어진다.
static func transmitter_hall(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	# 가장 큰 송신기의 속
	var hole: Rect2 = Rect2(1968.0, 262.0, 380.0, 176.0)
	var b: MeshPainter = c.layer(0.20)
	var v: Vector2 = c.behind(0.20, hole.position.x, hole.end.x)
	b.rect_v(v.x, hole.position.y - 10.0, v.y, hole.size.y + 20.0, Color(0.026, 0.026, 0.028), Color(0.046, 0.046, 0.048))
	b.begin_light()
	b.glow(Vector2(c.par(0.20, hole.get_center().x), hole.get_center().y), 270.0, 130.0, _a(FLOOD, 0.62), 1.2)
	b.end_light()
	for k in 6:
		_coil(b, v.x + v.y * (0.09 + 0.165 * k) + (14.0 if k % 2 == 1 else 0.0), hole.position.y - 4.0, hole.size.y + 12.0, 40.0)
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	Cooling._ceiling(p, -260.0, c.w + 260.0, 88.0, PANEL, rng)
	p.grain = _metal(0.14)
	BackdropProps.panel_wall(p, -260.0, 108.0, hole.position.x + 260.0, gy - 108.0, PANEL.darkened(0.16), rng, 3)
	BackdropProps.panel_wall(p, hole.end.x, 108.0, c.w + 260.0 - hole.end.x, gy - 108.0, PANEL.darkened(0.16), rng, 3)
	p.rect_v(hole.position.x, 108.0, hole.size.x, 100.0, PANEL.darkened(0.12), PANEL.darkened(0.26))
	# 도파관. 캐비닛마다 위에서 나와 천장 아래를 꺾어 돌다가 오른쪽 벽으로 나간다.
	guide(p, [Vector2(352.0, 360.0), Vector2(352.0, 172.0), Vector2(820.0, 172.0), Vector2(820.0, 236.0), Vector2(1080.0, 236.0), Vector2(1080.0, 150.0), Vector2(1980.0, 150.0)], 14.0, STEEL.lightened(0.06))
	guide(p, [Vector2(1010.0, 340.0), Vector2(1010.0, 266.0), Vector2(1470.0, 266.0), Vector2(1470.0, 186.0), Vector2(1880.0, 186.0), Vector2(1880.0, 150.0), Vector2(2520.0, 150.0)], 20.0, STEEL.lightened(0.04))
	guide(p, [Vector2(2150.0, 200.0), Vector2(2150.0, 184.0), Vector2(2660.0, 184.0), Vector2(2660.0, 262.0), Vector2(2990.0, 262.0), Vector2(2990.0, 158.0), Vector2(c.w + 260.0, 158.0)], 30.0, STEEL.lightened(0.02))
	guide(p, [Vector2(3230.0, 240.0), Vector2(3230.0, 212.0), Vector2(3560.0, 212.0), Vector2(3560.0, 262.0), Vector2(c.w + 260.0, 262.0)], 36.0, STEEL)
	# 송신기 캐비닛
	for e in [[250.0, 220.0, 240.0, 0.42], [884.0, 262.0, 264.0, 0.62], [1448.0, 190.0, 270.0, 0.36], [1908.0, 500.0, 400.0, 0.0], [2696.0, 176.0, 286.0, 0.40], [3098.0, 288.0, 360.0, 0.86]]:
		_transmitter(p, float(e[0]), gy, float(e[1]), float(e[2]), STEEL.darkened(0.14), rng, float(e[3]), hole if float(e[1]) > 400.0 else Rect2())
	p.grain = _conc(0.24)
	p.text(Vector2(126.0, 246.0), "중계 홀", 34.0, Color(0.292, 0.292, 0.286), 0.5, 2.0, 1.4, 0.45)
	p.text(Vector2(126.0, 294.0), "회선 점검", 22.0, Color(0.280, 0.280, 0.274), 0.5, 1.0, 0.8, 0.4)
	p.grain = 0.0
	BackdropProps.tube_lamp(p, 620.0, 124.0, 150.0, FLOOD, STEEL, gy, 0.55)
	BackdropProps.tube_lamp(p, 1280.0, 124.0, 150.0, FLOOD, STEEL, gy, 0.86)
	BackdropProps.tube_lamp(p, 2470.0, 124.0, 160.0, FLOOD, STEEL, gy, 0.48)
	BackdropProps.tube_lamp(p, 3440.0, 124.0, 150.0, FLOOD, STEEL, gy, 0.70)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	sk.hall_floor(t, -220.0, c.w + 220.0, gy, rng, 0.8)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		# 작은 캐비닛 윗면. 몸통은 벽보다 어둡고 발판보다 좁다.
		t.grain = _metal(0.12)
		var bx: float = pos.x - w * 0.5 + 16.0
		var bw: float = w - 32.0
		t.rect_v(bx, pos.y + 12.0, bw, gy - pos.y - 12.0, Color(0.088, 0.089, 0.091), Color(0.056, 0.057, 0.058))
		t.grain = 0.0
		var k: int = 0
		var cx: float = bx
		while cx < bx + bw - 20.0:
			var cw: float = bw / (3.0 if bw > 170.0 else 2.0)
			t.rect(cx, pos.y + 14.0, 2.0, gy - pos.y - 14.0, Color(0, 0, 0, 0.45))
			for j in 4:
				t.rect(cx + cw * 0.22, pos.y + 34.0 + j * 7.0, cw * 0.56, 2.4, Color(0, 0, 0, 0.42))
			t.rect_v(cx + cw * 0.78, gy - (gy - pos.y) * 0.46, 4.0, 16.0, Color(0.170, 0.171, 0.173), Color(0.100, 0.100, 0.102))
			cx += cw
			k += 1
		sk.deck(t, pos.x, pos.y, w, false)
	for e in c.layout.get("hurdles", []):          # 방해 장치를 가린 상자. 캐비닛 앞에 놓여 있어서 캐비닛보다 나중에 그린다
		var h: Dictionary = e
		BackdropProps.crate(t, float(h["x"]) - float(h["w"]) * 0.5, gy, float(h["w"]), float(h["h"]), Color(0.21, 0.21, 0.215))
	t.commit(c.host, 0, "ArtGround")

# 세워 둔 큰 코일. 납작한 고리를 쌓은 모양.
static func _coil(p: MeshPainter, x: float, y: float, h: float, r: float) -> void:
	p.rect_h(x - r * 0.30, y, r * 0.60, h, Color(0.070, 0.070, 0.073), Color(0.034, 0.034, 0.036))
	var n: int = int(h / 13.0)
	for k in n:
		var cy: float = y + 8.0 + k * 13.0
		p.oval(Vector2(x, cy + 2.0), r, 5.4, Color(0.052, 0.052, 0.055))
		p.oval(Vector2(x, cy), r, 4.6, Color(0.168, 0.168, 0.170))
		p.oval(Vector2(x - r * 0.18, cy - 1.0), r * 0.62, 2.2, Color(0.290, 0.289, 0.284))

# 송신기 캐비닛. 위에 계기, 가운데에 냉각 그릴 창, 아래에 문이 있다. open 이 있으면 그 자리는 뚫어 두어 뒤 층이 보인다.
static func _transmitter(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color, rng: RandomNumberGenerator, power: float, open: Rect2) -> void:
	var y: float = base_y - h
	var g: Rect2 = open
	if open.size.x <= 0.0:
		g = Rect2(x + 22.0, y + 62.0, w - 44.0, h * 0.36)
	p.glow(Vector2(x + w * 0.5, base_y - h * 0.4), w * 0.72, h * 0.72, Color(0, 0, 0, 0.30), 1.4)
	p.grain = _metal(0.14)
	var mid: Color = col.lerp(col.darkened(0.34), (g.position.y - y) / h)
	var low: Color = col.lerp(col.darkened(0.34), (g.end.y - y) / h)
	p.rect_v(x, y, w, g.position.y - y, col.lightened(0.05), mid)
	p.rect_v(x, g.position.y, g.position.x - x, g.size.y, mid, low)
	p.rect_v(g.end.x, g.position.y, x + w - g.end.x, g.size.y, mid, low)
	p.rect_v(x, g.end.y, w, base_y - g.end.y, low, col.darkened(0.36))
	p.rect_v(x - 5.0, y - 9.0, w + 10.0, 10.0, col.lightened(0.18), col.darkened(0.20))
	p.rect_h(x + w - 16.0, y, 16.0, h, Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.36))
	p.grain = 0.0
	if open.size.x <= 0.0:
		p.rect_v(g.position.x, g.position.y, g.size.x, g.size.y, Color(0.022, 0.022, 0.024), Color(0.036, 0.036, 0.038))
		p.begin_light()
		p.glow(g.get_center(), g.size.x * 0.62, g.size.y * 0.78, _a(FLOOD, 0.62 * power), 1.2)
		p.end_light()
		var cn: int = maxi(1, int(g.size.x / 92.0))
		for k in cn:
			_coil(p, g.position.x + g.size.x * (float(k) + 0.5) / float(cn), g.position.y + 2.0, g.size.y - 6.0, 27.0)
	# 그릴 살과 테두리
	var ly: float = g.position.y + 9.0
	while ly < g.end.y - 4.0:
		p.rect(g.position.x, ly, g.size.x, 2.4, col.darkened(0.36))
		ly += 15.0
	for e in [[g.position.x - 5.0, g.position.y - 5.0, g.size.x + 10.0, 5.0], [g.position.x - 5.0, g.end.y, g.size.x + 10.0, 5.0]]:
		p.rect_v(float(e[0]), float(e[1]), float(e[2]), float(e[3]), col.lightened(0.18), col.darkened(0.25))
	p.rect(g.position.x - 5.0, g.position.y, 5.0, g.size.y, col.lightened(0.08))
	p.rect(g.end.x, g.position.y, 5.0, g.size.y, col.darkened(0.20))
	# 계기 줄
	var lit: float = maxf(power, 0.55 if open.size.x > 0.0 else 0.0)
	var n: int = maxi(2, int(w / 74.0))
	for k in n:
		var at: Vector2 = Vector2(x + w * (float(k) + 0.5) / float(n), y + 32.0)
		p.disc(at, 14.0, col.darkened(0.62))
		p.disc(at, 11.0, Color(0.30, 0.30, 0.295).darkened(0.25))
		p.begin_light()
		p.disc(at, 11.0, _a(FLOOD, 0.26 * lit))
		p.glow(at, 24.0, 24.0, _a(FLOOD, 0.16 * lit))
		p.end_light()
		p.line(at, at + Vector2.from_angle(rng.randf_range(-2.6, -0.5)) * 9.5, 1.5, Color(0.05, 0.05, 0.05))
	# 아래 문
	var dw: float = w / float(maxi(2, int(w / 96.0)))
	var dx: float = x
	while dx < x + w - 4.0:
		p.rect(dx - 1.0, g.end.y + 16.0, 2.0, base_y - g.end.y - 22.0, Color(0, 0, 0, 0.42))
		p.rect_v(dx + dw * 0.80, g.end.y + (base_y - g.end.y) * 0.40, 5.0, 22.0, col.lightened(0.40), col.lightened(0.02))
		dx += dw
	p.rect(x, g.end.y + 15.0, w, 1.6, Color(0, 0, 0, 0.42))
	p.rect_v(x, base_y - 12.0, w, 12.0, col.darkened(0.46), col.darkened(0.66))

# ── 중계소 3, 송신탑 기단 ─────────────────────────────────
# 지선이 왼쪽 아래 앵커에서 오른쪽 위 탑까지 화면을 가로지른다. 빛은 기단 위에서 탑을 올려 비춘다.
static func mast_base(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	night(c, 560.0, rng, 34.0)
	var tower_x: float = 2790.0
	_far_masts(c, rng)
	var b: MeshPainter = c.layer(0.14)
	var tx: float = c.par(0.14, 1920.0) + (tower_x - 1920.0)
	b.grain = _metal(0.12)
	MachineProps.lattice_tower(b, tx + 34.0, 420.0, 330.0, 250.0, 900.0, STEEL.darkened(0.46), 11.0)
	b.rect_h(tx - 24.0, -500.0, 48.0, 920.0, STEEL.darkened(0.30), STEEL.darkened(0.62))
	BackdropProps.ladder(b, tx - 9.0, -500.0, 920.0, 18.0, STEEL.darkened(0.12))
	MachineProps.lattice_tower(b, tx, 420.0, 410.0, 300.0, 900.0, STEEL.darkened(0.10), 17.0)
	for y in [250.0, 10.0]:
		b.rect_v(tx - 210.0, float(y), 420.0, 13.0, STEEL.darkened(0.06), STEEL.darkened(0.55))
		b.rect(tx - 214.0, float(y) - 26.0, 428.0, 2.4, STEEL.darkened(0.16))
	b.grain = 0.0
	b.begin_light()
	for e in [[-150.0, 0.06, 0.34], [120.0, -0.10, 0.22]]:
		b.shaft(Vector2(tx + float(e[0]), 410.0), -PI * 0.5 + float(e[1]), 620.0, 40.0, 300.0, _a(FLOOD, float(e[2])), 1.2, 1.1)
	b.end_light()
	b.commit(c.host, -20, "ArtMid")

	var p: MeshPainter = c.layer(0.0)
	# 기단. 사람 키의 네 배쯤 되는 콘크리트 덩어리라 밟는 단으로 읽히지 않는다.
	p.grain = _conc(0.36)
	BackdropProps.concrete_wall(p, 2506.0, 388.0, c.w + 260.0 - 2506.0, gy - 388.0, CONC.darkened(0.06), rng)
	p.quad(Vector2(2506.0, 388.0), Vector2(2506.0, 388.0), Vector2(2506.0, gy), Vector2(2434.0, gy), CONC.darkened(0.12), CONC.darkened(0.12), CONC.darkened(0.44), CONC.darkened(0.50))
	p.rect_v(2494.0, 376.0, c.w + 280.0 - 2494.0, 15.0, CONC.lightened(0.16), CONC.darkened(0.28))
	p.grain = 0.0
	for e in [[2584.0, 0.05, 0.85], [2960.0, -0.10, 0.60]]:
		MachineProps.floodlight(p, float(e[0]), 362.0, -PI * 0.5 + float(e[1]), FLOOD, STEEL, 120.0, float(e[2]))
	# 지선. 앵커 블록의 고리에서 곧게 뻗는다.
	for e in [[Vector2(664.0, 500.0), Vector2(tower_x - 120.0, -640.0), 4.6], [Vector2(668.0, 526.0), Vector2(tower_x - 130.0, -150.0), 3.6], [Vector2(1580.0, 476.0), Vector2(tower_x - 150.0, -520.0), 4.6], [Vector2(1586.0, 504.0), Vector2(tower_x - 160.0, 60.0), 3.6], [Vector2(2000.0, 556.0), Vector2(tower_x - 170.0, -80.0), 3.6]]:
		var from: Vector2 = e[0]
		var to: Vector2 = e[1]
		var dir: Vector2 = (to - from).normalized()
		p.line(from, to, float(e[2]), Color(0.176, 0.177, 0.180))
		p.line(from + dir * 16.0, from + dir * 60.0, float(e[2]) + 5.0, STEEL.darkened(0.16))
		p.line(from + dir * 22.0, from + dir * 54.0, 2.0, STEEL.lightened(0.22))
	p.grain = _conc(0.24)
	p.text(Vector2(2744.0, 418.0), "송신탑 기단", 23.0, Color(0.288, 0.288, 0.282), 0.5, 1.0, 1.0, 0.45)
	p.text(Vector2(2744.0, 448.0), "출입 통제", 17.0, Color(0.280, 0.280, 0.274), 0.5, 1.0, 0.6, 0.4)
	p.grain = 0.0
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	_field(t, sk, c)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		_anchor_block(t, sk, pos, float(d.get("w", 160.0)), gy)
	t.commit(c.host, 0, "ArtGround")

# 멀리 선 작은 탑들과 기계실. 탑마다 지선이 곧게 내려온다.
static func _far_masts(c: RoomCtx, rng: RandomNumberGenerator) -> void:
	var m: MeshPainter = c.layer(0.62, Color(0.130, 0.133, 0.140), 0.26)
	var v: Vector2 = c.behind(0.62, -260.0, c.w + 260.0)
	var col: Color = Color(0.110, 0.113, 0.120)
	m.grain = _conc(0.16)
	m.poly_v(PackedVector2Array([Vector2(v.x, 556.0), Vector2(v.x + v.y * 0.22, 541.0), Vector2(v.x + v.y * 0.46, 552.0), Vector2(v.x + v.y * 0.70, 538.0), Vector2(v.x + v.y, 549.0), Vector2(v.x + v.y, 640.0), Vector2(v.x, 640.0)]), 538.0, Color(0.094, 0.095, 0.097), 610.0, Color(0.050, 0.051, 0.052))
	m.grain = 0.0
	for e in [[300.0, 366.0, 0.9], [884.0, 262.0, 0.6], [1392.0, 318.0, 0.75]]:
		var x: float = c.par(0.62, float(e[0]))
		var h: float = float(e[1])
		MachineProps.lattice_tower(m, x, 548.0, 20.0, 13.0, h, col, 2.2)
		m.rect(x - 0.8, 548.0 - h - 34.0, 1.6, 36.0, col)
		for k in 3:
			var side: float = -1.0 if k == 1 else 1.0
			var reach: float = h * (0.46 + 0.20 * k)
			m.line(Vector2(x + side * 5.0, 548.0 - h * (0.94 - 0.24 * k)), Vector2(x + side * reach, 548.0), 1.0, col.darkened(0.1))
		for k in 2:
			m.oval(Vector2(x + 9.0, 548.0 - h * (0.60 + 0.16 * k)), 4.0, 9.0 * float(e[2]), col.lightened(0.16))
	for e in [[96.0, 74.0, 44.0, 1.0], [610.0, 118.0, 56.0, 0.0], [1130.0, 88.0, 40.0, 0.7], [1700.0, 140.0, 62.0, 0.0]]:
		var x: float = c.par(0.62, float(e[0]))
		var w: float = float(e[1])
		var h: float = float(e[2])
		m.rect_v(x, 550.0 - h, w, h + 6.0, col.lightened(0.04), col.darkened(0.36))
		m.rect_v(x - 4.0, 546.0 - h, w + 8.0, 6.0, col.lightened(0.18), col.darkened(0.1))
		if float(e[3]) > 0.0:
			BackdropProps.window_lit(m, x + w * 0.30, 566.0 - h, 22.0, 11.0, FLOOD, col.darkened(0.4), 2, 1, 0.5 * float(e[3]))
	m.commit(c.host, -21, "ArtMasts")

# 지선을 붙드는 앵커 블록. 윗면이 발판이 된다.
static func _anchor_block(p: MeshPainter, sk: TerrainSkin, pos: Vector2, w: float, gy: float) -> void:
	var y: float = pos.y + 12.0
	var x0: float = pos.x - w * 0.5 + 14.0
	var x1: float = pos.x + w * 0.5 - 14.0
	p.grain = _conc(0.34)
	p.quad(Vector2(x0 + 10.0, y), Vector2(x1, y), Vector2(x1, gy), Vector2(x0 - 2.0, gy), Color(0.108, 0.108, 0.107), Color(0.090, 0.090, 0.089), Color(0.052, 0.052, 0.052), Color(0.062, 0.062, 0.062))
	p.grain = _metal()
	p.rect_h(x1 - 26.0, y + 12.0, 26.0, minf(66.0, gy - y - 20.0), STEEL.darkened(0.34), STEEL.darkened(0.58))
	for k in 3:
		p.disc(Vector2(x1 - 13.0, y + 22.0 + k * 20.0), 3.0, STEEL.darkened(0.08))
	p.grain = 0.0
	sk.deck(p, pos.x, pos.y, w, false)

# 마른 풀이 난 자갈밭. 아래로 앵커가 박힌 흙이 보인다.
static func _field(p: MeshPainter, sk: TerrainSkin, c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var x0: float = -220.0
	var w: float = c.w + 440.0
	p.grain = _conc(0.46)
	p.rect_v(x0, gy, w, 40.0, Color(0.200, 0.200, 0.194), Color(0.094, 0.094, 0.092))
	p.rect_v(x0, gy + 40.0, w, 260.0, Color(0.070, 0.070, 0.069), Color(0.020, 0.020, 0.021))
	p.grain = 0.0
	for k in int(w / 24.0):
		var at: Vector2 = Vector2(rng.randf_range(x0, x0 + w), gy + rng.randf_range(6.0, 36.0))
		p.oval(at, rng.randf_range(2.0, 5.0), rng.randf_range(1.4, 2.8), Color(0.31, 0.31, 0.30, 0.34) if rng.randf() < 0.4 else Color(0.03, 0.03, 0.03, 0.45))
	# 땅속의 앵커 뿌리와 돌
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var pw: float = float(d.get("w", 160.0))
		p.quad(Vector2(pos.x - pw * 0.36, gy + 40.0), Vector2(pos.x + pw * 0.36, gy + 40.0), Vector2(pos.x + pw * 0.62, gy + 128.0), Vector2(pos.x - pw * 0.62, gy + 128.0), Color(0.098, 0.098, 0.097), Color(0.088, 0.088, 0.087), Color(0.050, 0.050, 0.050), Color(0.058, 0.058, 0.058))
	for k in int(w / 130.0):
		var at: Vector2 = Vector2(rng.randf_range(x0, x0 + w), gy + rng.randf_range(56.0, 116.0))
		p.oval(at, rng.randf_range(7.0, 20.0), rng.randf_range(4.0, 9.0), Color(0.092, 0.092, 0.091, 0.8))
	var gx: float = x0 + rng.randf_range(20.0, 120.0)
	while gx < x0 + w:
		var gw: float = rng.randf_range(24.0, 90.0)
		BackdropProps.weeds(p, gx, gy + 1.0, gw, rng.randf_range(8.0, 17.0), Color(0.118, 0.118, 0.112), rng)
		gx += gw + rng.randf_range(70.0, 330.0)
	sk.lip(p, x0, gy, w)
