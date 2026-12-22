class_name Grounds
extends RefCounted

# 막1 바깥 맵 둘째 묶음(외곽 순찰로, 철거 구역 두 방, 감시탑). 외곽 진입로와 같은 밤이지만 저마다 넓이와 높이가 다르다.
# 순찰로는 옆으로 트인 길, 철거 구역은 속을 드러낸 건물, 감시탑은 바람 부는 철골이다.

const AIR: Color = Color(0.080, 0.122, 0.165)
const DUST: Color = Color(0.150, 0.150, 0.150)
const SODIUM: Color = Color(1.0, 0.72, 0.40)
const FLOOD: Color = Color(1.0, 0.89, 0.72)
const STEEL: Color = Color(0.205, 0.240, 0.285)
const CONCRETE: Color = Color(0.170, 0.192, 0.215)

# 등록된 방이면 그리고 true 를 돌려준다.
static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_perimeter:0":
			perimeter(c)
		"route_demolition_zone:0":
			demo_street(c)
		"route_demolition_zone:1":
			demo_yard(c)
		"route_watchtower:0":
			watchtower(c)
		_:
			return false
	return true

static func _skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.33, 0.38, 0.43), Color(0.150, 0.175, 0.205), Color(0.78, 0.90, 1.0), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.22))

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

# ── 외곽 순찰로 ───────────────────────────────────────────
# 외벽 바깥을 도는 순찰 도로. 하늘이 넓게 트이고, 벽 안쪽에 단지가 서 있다. 가까운 물건은 초소와 차고뿐이라 몸을 숨길 곳이 적다.
static func perimeter(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var sky: MeshPainter = SkyKit.night(c, Color(0.014, 0.026, 0.050), Color(0.034, 0.064, 0.102), Color(0.120, 0.156, 0.176), gy - 70.0)
	var sr: Rect2 = c.span(1.0, 40.0)
	SkyKit.stars(sky, Rect2(sr.position, Vector2(sr.size.x, sr.size.y * 0.6)), 130, Color(0.80, 0.90, 1.0), rng)
	sky.begin_light()
	sky.glow(Vector2(sr.position.x + sr.size.x * 0.72, gy - 70.0), 700.0, 170.0, Color(0.44, 0.31, 0.19, 0.40), 1.5)
	sky.end_light()
	SkyKit.clouds(sky, Rect2(sr.position.x, 40.0, sr.size.x, 230.0), 8, Color(0.058, 0.090, 0.128, 0.50), Color(0.22, 0.20, 0.19, 0.12), rng)
	# 먼 언덕과 그 위의 불빛 몇 개
	sky.depth = 0.95
	_hills(sky, c.span(0.95), gy + 10.0, 96.0, Color(0.074, 0.106, 0.134), rng, 10)
	sky.depth = 0.88
	_hills(sky, c.span(0.88), gy + 10.0, 58.0, Color(0.056, 0.082, 0.106), rng, 5)
	# 담장 안쪽의 단지. 굴뚝에서 김이 오른다.
	sky.depth = 0.76
	sky.fog(AIR, 0.34)
	SkyKit.silo(sky, Vector2(430.0, gy + 4.0), 1.18, Color(0.112, 0.146, 0.180), Color(1.0, 0.78, 0.48), rng)
	SkyKit.silo(sky, Vector2(1500.0, gy + 4.0), 0.66, Color(0.100, 0.134, 0.166), Color(1.0, 0.78, 0.48), rng)
	sky.fog(AIR, 0.0)
	for e in [[199.0, 150.0, 0.1], [234.0, 178.0, 0.6], [720.0, 172.0, 0.35]]:
		sky.wisp(Vector2(float(e[0]) + 34.0, float(e[1]) - 62.0), 92.0, 74.0, Color(0.30, 0.34, 0.38, 0.42), float(e[2]))
	# 길게 이어진 외벽과 망루
	sky.depth = 0.50
	sky.fog(AIR, 0.16)
	var s5: Rect2 = c.span(0.50)
	sky.grain = _conc(0.22)
	sky.rect_v(s5.position.x, gy - 126.0, s5.size.x, 150.0, Color(0.120, 0.146, 0.170), Color(0.052, 0.066, 0.080))
	sky.rect(s5.position.x, gy - 130.0, s5.size.x, 4.0, Color(0.190, 0.222, 0.250))
	var jx: float = s5.position.x + 30.0
	while jx < s5.end.x:
		sky.rect(jx, gy - 124.0, 1.6, 140.0, Color(0, 0, 0, 0.32))
		jx += rng.randf_range(58.0, 132.0)
	sky.grain = 0.0
	for k in 2:
		sky.rect(s5.position.x, gy - 142.0 - k * 7.0, s5.size.x, 1.0, Color(0.16, 0.19, 0.22, 0.8))
	for e in [[330.0, 0.20], [1010.0, 0.72], [1760.0, 0.42]]:
		_guard_tower(sky, float(e[0]), gy + 4.0, 1.0, float(e[1]))
	sky.fog(AIR, 0.0)
	# 벽 앞의 빈터에 깔린 안개
	sky.depth = 0.36
	var s3: Rect2 = c.span(0.36)
	sky.rect_v(s3.position.x, gy - 64.0, s3.size.x, 84.0, Color(0.05, 0.068, 0.084, 0.0), Color(0.052, 0.070, 0.086, 1.0))
	var mx: float = s3.position.x
	while mx < s3.end.x:
		sky.wisp(Vector2(mx, gy - 40.0), rng.randf_range(210.0, 330.0), 46.0, Color(0.26, 0.33, 0.39, 0.34), rng.randf())
		mx += rng.randf_range(240.0, 420.0)
	sky.commit(c.host, -20, "ArtSky")

	var p: MeshPainter = c.layer(0.0)
	# 도로 안쪽 철조망. 초소와 차고 자리에서 끊긴다.
	for e in [[-200.0, 640.0], [704.0, 250.0], [1470.0, 960.0], [2500.0, 170.0], [2960.0, 330.0]]:
		BackdropProps.fence(p, float(e[0]), gy - 4.0, float(e[1]), 176.0, Color(0.170, 0.202, 0.236), rng.randf_range(132.0, 168.0))
	BackdropProps.weeds(p, -200.0, gy + 2.0, c.w + 200.0, 17.0, Color(0.040, 0.058, 0.062), rng)
	p.grain = _metal()
	BackdropProps.sign_plate(p, 214.0, gy - 146.0, 118.0, 56.0, Color(0.33, 0.29, 0.20), [["SILO-7", 21.0, Color(0.10, 0.09, 0.07)], ["07", 11.0, Color(0.14, 0.12, 0.09)]])
	_guard_booth(p, 1020.0, 472.0, 160.0, gy, rng)
	_barrier_arm(p, 1252.0, gy, 210.0, -1.12)
	_car_shed(p, 2700.0, 472.0, 200.0, gy)
	# 끝의 경비동
	p.grain = _conc()
	BackdropProps.concrete_wall(p, 3290.0, 96.0, 420.0, gy - 96.0, CONCRETE, rng)
	p.rect_v(3278.0, 82.0, 440.0, 18.0, CONCRETE.lightened(0.20), CONCRETE.darkened(0.10))
	BackdropProps.shade_below(p, 3290.0, 98.0, 420.0, 60.0, 0.5)
	BackdropProps.wall_end(p, 3274.0, 92.0, gy, 34.0, CONCRETE, -1.0)
	p.grain = 0.0
	BackdropProps.window_lit(p, 3346.0, 214.0, 78.0, 42.0, Color(1.0, 0.78, 0.48), Color(0.10, 0.12, 0.14), 3, 1, 0.8)
	BackdropProps.window_dark(p, 3540.0, 214.0, 78.0, 42.0, Color(0.06, 0.09, 0.13), Color(0.10, 0.12, 0.14), 3, 1)
	p.grain = _metal()
	BackdropProps.tube_v(p, 3330.0, 300.0, gy - 300.0, 6.0, STEEL)
	MachineProps.speaker(p, 3300.0, 180.0, -1.0, STEEL)
	BackdropProps.street_lamp(p, 566.0, gy, 236.0, -1.0, SODIUM, STEEL, 0.85)
	BackdropProps.street_lamp(p, 2150.0, gy, 236.0, 1.0, SODIUM, STEEL, 0.85)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	sk.top = Color(0.25, 0.285, 0.325)
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -260.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -260.0, gy + 200.0, 1.0)
	sk.street(t, -220.0, c.w + 220.0, gy, rng, 1.0)
	# 차선. 순찰차가 다니는 길이다.
	t.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.5)
	var dx: float = 60.0
	while dx < c.w:
		var dw: float = rng.randf_range(58.0, 74.0)
		t.quad(Vector2(dx, gy + 12.0), Vector2(dx + dw, gy + 12.0), Vector2(dx + dw - 3.0, gy + 17.0), Vector2(dx - 3.0, gy + 17.0), Color(0.52, 0.53, 0.50, 0.5), Color(0.52, 0.53, 0.50, 0.5), Color(0.46, 0.47, 0.45, 0.5), Color(0.46, 0.47, 0.45, 0.5))
		dx += 148.0
	for lx in [506.0, 1098.0, 2210.0, 2800.0]:
		BackdropProps.wet_glint(t, float(lx), gy, 220.0, SODIUM, 0.8)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		var housed: bool = absf(pos.x - 1100.0) < 5.0 or absf(pos.x - 2800.0) < 5.0
		if not housed:
			BackdropProps.scaffold(t, pos.x - w * 0.5, pos.y + 10.0, w, gy, Color(0.190, 0.215, 0.245))
			if w >= 150.0:
				BackdropProps.ladder(t, pos.x + w * 0.5 - 34.0, pos.y + 10.0, gy - pos.y - 10.0, 22.0, Color(0.170, 0.196, 0.226))
		sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")
	_front_weeds(c, rng)

static func _front_weeds(c: RoomCtx, rng: RandomNumberGenerator) -> void:
	var f: MeshPainter = c.layer(-0.22)
	var fs: Rect2 = c.span(-0.22)
	var fx: float = fs.position.x
	while fx < fs.end.x:
		BackdropProps.weeds(f, fx, c.gy + 214.0, rng.randf_range(60.0, 170.0), rng.randf_range(26.0, 58.0), Color(0.012, 0.018, 0.026), rng)
		fx += rng.randf_range(150.0, 520.0)
	f.commit(c.host, 12, "ArtFront")

# 완만한 산등성이. n 개의 작은 불빛이 능선 아래에 박힌다.
static func _hills(p: MeshPainter, r: Rect2, base_y: float, h: float, col: Color, rng: RandomNumberGenerator, n: int) -> void:
	var pts: PackedVector2Array = PackedVector2Array([Vector2(r.position.x, base_y + 40.0)])
	var a: float = rng.randf_range(0.0, TAU)
	var b: float = rng.randf_range(0.0, TAU)
	var steps: int = 40
	for k in steps + 1:
		var x: float = r.position.x + r.size.x * k / steps
		var v: float = 0.55 + 0.30 * sin(x * 0.0036 + a) + 0.15 * sin(x * 0.011 + b)
		pts.append(Vector2(x, base_y - h * v))
	pts.append(Vector2(r.end.x, base_y + 40.0))
	p.poly_v(pts, base_y - h, col.lightened(0.05), base_y, col.darkened(0.20), 1.2)
	for k in n:
		p.rect(r.position.x + rng.randf() * r.size.x, base_y - h * rng.randf_range(0.1, 0.42), 2.0, 1.6, Color(1.0, 0.82, 0.56, rng.randf_range(0.4, 0.8)))

# 담장 위 망루. 창에 불이 켜져 있고 작은 등이 벽 바깥을 비춘다.
static func _guard_tower(p: MeshPainter, x: float, base_y: float, s: float, phase: float) -> void:
	var col: Color = Color(0.100, 0.124, 0.148)
	p.push(Vector2(x, base_y), Vector2(s, s))
	for k in 2:
		p.line(Vector2(-26.0 + k * 52.0, 0.0), Vector2(-19.0 + k * 38.0, -188.0), 6.0, col.darkened(0.12 * k))
	p.line(Vector2(-25.0, -20.0), Vector2(20.0, -104.0), 3.0, col.darkened(0.2))
	p.line(Vector2(25.0, -20.0), Vector2(-20.0, -104.0), 3.0, col.darkened(0.2))
	p.line(Vector2(-22.0, -104.0), Vector2(19.0, -184.0), 3.0, col.darkened(0.2))
	p.rect_v(-44.0, -196.0, 88.0, 9.0, col.lightened(0.16), col.darkened(0.2))
	p.rect_v(-34.0, -240.0, 68.0, 46.0, col.lightened(0.06), col.darkened(0.25))
	p.rect(-30.0, -234.0, 60.0, 17.0, Color(0.95, 0.72, 0.42, 0.95))
	for k in 3:
		p.rect(-16.0 + k * 16.0, -234.0, 2.0, 17.0, col.darkened(0.4))
	p.poly(PackedVector2Array([Vector2(-46.0, -240.0), Vector2(-30.0, -254.0), Vector2(30.0, -254.0), Vector2(46.0, -240.0)]), col.lightened(0.10), 1.0)
	p.begin_light()
	p.glow(Vector2(0.0, -226.0), 76.0, 40.0, Color(1.0, 0.72, 0.40, 0.30))
	p.shaft(Vector2(38.0, -198.0), 1.05, 230.0, 8.0, 104.0, Color(1.0, 0.86, 0.62, 0.20), 1.5, 1.2)
	p.glint(Vector2(38.0, -198.0), 15.0, Color(1.0, 0.92, 0.76, 0.9))
	p.end_light()
	BackdropProps.beacon(p, 0.0, -254.0, BackdropProps.WARN, col, 0.35, phase)
	p.pop()

# 초소. 지붕이 곧 발판이다. 안에 불이 켜져 있고 문은 열려 있다.
static func _guard_booth(p: MeshPainter, x: float, y: float, w: float, gy: float, rng: RandomNumberGenerator) -> void:
	var col: Color = Color(0.180, 0.214, 0.236)
	p.grain = _metal()
	p.rect_v(x, y, w, gy - y, col, col.darkened(0.42))
	p.rect(x + w - 44.0, y + 14.0, 34.0, gy - y - 14.0, Color(0.06, 0.07, 0.08))
	p.grain = 0.0
	BackdropProps.window_lit(p, x + 14.0, y + 20.0, 84.0, 42.0, Color(1.0, 0.76, 0.46), Color(0.10, 0.12, 0.14), 2, 1, 0.75)
	p.rect(x + 44.0, y + 44.0, 24.0, 18.0, Color(0.16, 0.10, 0.06, 0.9))
	p.disc(Vector2(x + 34.0, y + 47.0), 6.0, Color(0.16, 0.10, 0.06, 0.9))
	p.begin_light()
	p.rect_v(x + w - 44.0, y + 14.0, 34.0, gy - y - 14.0, Color(1.0, 0.72, 0.40, 0.42), Color(1.0, 0.72, 0.40, 0.16))
	p.glow(Vector2(x + w - 27.0, gy + 2.0), 66.0, 10.0, Color(1.0, 0.72, 0.40, 0.36))
	p.end_light()
	p.grain = _metal()
	p.rect(x + 8.0, y + 78.0, 96.0, 2.0, Color(0, 0, 0, 0.35))
	BackdropProps.hazard_band(p, x, gy - 16.0, w - 46.0, 9.0, Color(0.46, 0.36, 0.12), Color(0.06, 0.06, 0.06), 12.0)
	for k in 2:
		p.rect_v(x - 12.0 + k * (w + 14.0), y - 2.0, 10.0, gy - y + 2.0, col.lightened(0.10), col.darkened(0.4))
	p.rect(x + rng.randf_range(20.0, 40.0), y + 96.0, 40.0, 12.0, col.darkened(0.35))

# 차단봉. ang 은 봉이 서 있는 각도(위로 들려 있으면 길을 막지 않는다).
static func _barrier_arm(p: MeshPainter, x: float, gy: float, length: float, ang: float) -> void:
	p.grain = _metal()
	p.rect_v(x - 11.0, gy - 62.0, 22.0, 62.0, Color(0.30, 0.27, 0.16), Color(0.13, 0.12, 0.09))
	p.push(Vector2(x, gy - 54.0), Vector2.ONE, ang)
	var n: int = 7
	for k in n:
		p.rect_v(length * k / n, -4.0, length / n, 8.0, (Color(0.56, 0.17, 0.13) if k % 2 == 0 else Color(0.56, 0.58, 0.58)), (Color(0.28, 0.08, 0.07) if k % 2 == 0 else Color(0.28, 0.30, 0.31)))
	p.rect_v(-40.0, -9.0, 34.0, 18.0, Color(0.20, 0.23, 0.26), Color(0.09, 0.10, 0.12))
	p.pop()
	p.disc(Vector2(x, gy - 54.0), 6.0, Color(0.36, 0.40, 0.44))

# 순찰차 차고. 지붕이 발판이고 그 아래 승합차가 서 있다.
static func _car_shed(p: MeshPainter, x: float, y: float, w: float, gy: float) -> void:
	p.grain = _metal()
	p.rect_v(x + 6.0, y, w - 12.0, gy - y, Color(0.060, 0.076, 0.092), Color(0.040, 0.050, 0.060))
	for k in 5:
		p.rect(x + 14.0 + k * 41.0 + float(k % 2) * 6.0, y, 1.5, gy - y, Color(0, 0, 0, 0.35))
	p.push(Vector2(x + 11.0, gy), Vector2(0.80, 0.80))
	MachineProps.vehicle(p, 0.0, 0.0, 1, Color(0.225, 0.262, 0.270), 1.0)
	p.pop()
	p.grain = 0.0
	p.begin_light()
	p.rect(x + 60.0, y + 13.0, 70.0, 3.0, Color(1.0, 0.86, 0.62, 0.9))
	p.shaft(Vector2(x + 95.0, y + 14.0), PI * 0.5, gy - y, 70.0, 210.0, Color(1.0, 0.74, 0.44, 0.24), 1.3, 0.9)
	p.end_light()
	p.grain = _metal()
	for px in [x - 2.0, x + w - 8.0]:
		p.rect_h(float(px), y, 10.0, gy - y, STEEL.lightened(0.08), STEEL.darkened(0.45))

# ── 철거 구역, 거리 ───────────────────────────────────────
# 벽이 뜯겨 방들이 그대로 드러난 건물 사이를 지난다. 위에는 깨진 바닥판이 걸려 있어 조각이 떨어진다.
# 1500~1800 은 건물이 없는 빈터라 하늘이 열리고 멀리 크레인이 보인다.
static func demo_street(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	_demo_sky(c, rng, Vector2(960.0, gy))
	var b: MeshPainter = c.layer(0.13, DUST, 0.20)
	_ruin(b, 60.0, 1330.0, gy + 6.0, [236.0, 170.0, 262.0, 204.0, 232.0, 166.0], 5, 0.30, rng)
	_ruin(b, 1640.0, 2800.0, gy + 6.0, [210.0, 268.0, 176.0, 246.0, 260.0], 5, 0.45, rng)
	_tarp(b, 556.0, -220.0, 250.0, 560.0, Color(0.120, 0.170, 0.185), rng)
	b.commit(c.host, -16, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_broken_ceiling(p, 640.0, 1500.0, 74.0, rng)
	_broken_ceiling(p, 1800.0, 2850.0, 66.0, rng)
	p.grain = _conc()
	for e in [[196.0, 170.0, 44.0], [700.0, 260.0, 62.0], [1390.0, 210.0, 54.0], [1960.0, 180.0, 40.0], [2380.0, 300.0, 74.0], [2900.0, 120.0, 34.0]]:
		BackdropProps.rubble(p, float(e[0]), gy + 2.0, float(e[1]), float(e[2]), Color(0.176, 0.180, 0.182), rng)
	_work_light(p, 458.0, gy, 1.0, SODIUM, 0.95)
	_work_light(p, 1600.0, gy, -1.0, SODIUM, 1.0)
	_work_light(p, 2690.0, gy, -1.0, SODIUM, 0.95)
	_hoarding(p, 2960.0, 3260.0, gy, rng)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _dust_skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -260.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -260.0, gy + 200.0, 1.0)
	sk.street(t, -220.0, c.w + 220.0, gy, rng, 0.25)
	_grit(t, -200.0, c.w + 200.0, gy, rng)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		_shored_slab(t, sk, pos, float(d.get("w", 160.0)), gy, rng)
	t.commit(c.host, 0, "ArtGround")
	_front_rubble(c, rng)

# 하늘과 먼 도시. 먼지가 떠 있어 바깥 맵 가운데 가장 뿌옇다.
static func _demo_sky(c: RoomCtx, rng: RandomNumberGenerator, crane: Vector2) -> void:
	var gy: float = c.gy
	var sky: MeshPainter = SkyKit.night(c, Color(0.022, 0.034, 0.054), Color(0.056, 0.076, 0.098), Color(0.172, 0.164, 0.148), gy - 30.0)
	var sr: Rect2 = c.span(1.0, 40.0)
	SkyKit.stars(sky, Rect2(sr.position, Vector2(sr.size.x, sr.size.y * 0.4)), 40, Color(0.80, 0.88, 1.0), rng)
	sky.begin_light()
	sky.glow(Vector2(sr.position.x + sr.size.x * 0.52, gy - 40.0), 760.0, 240.0, Color(0.46, 0.34, 0.21, 0.36), 1.4)
	sky.end_light()
	SkyKit.clouds(sky, Rect2(sr.position.x, 90.0, sr.size.x, 220.0), 7, Color(0.088, 0.104, 0.122, 0.50), Color(0.30, 0.25, 0.19, 0.16), rng)
	sky.depth = 0.92
	var s9: Rect2 = c.span(0.92)
	SkyKit.city(sky, s9.position.x, s9.end.x, gy + 20.0, 50.0, 140.0, Color(0.112, 0.130, 0.146), Color(1.0, 0.80, 0.52, 0.5), rng, 0.14, 0.62)
	sky.depth = 0.62
	sky.fog(DUST, 0.42)
	_tower_crane(sky, crane.x, gy + 10.0, 520.0, 360.0)
	sky.depth = 0.56
	var s5: Rect2 = c.span(0.56)
	var x: float = s5.position.x
	while x < s5.end.x:
		var w: float = rng.randf_range(150.0, 260.0)
		_stump(sky, x, gy + 16.0, w, rng.randf_range(90.0, 260.0), rng)
		x += w + rng.randf_range(10.0, 90.0)
	sky.fog(DUST, 0.0)
	sky.depth = 0.44
	var s4: Rect2 = c.span(0.44)
	sky.rect_v(s4.position.x, gy - 190.0, s4.size.x, 210.0, Color(0.150, 0.146, 0.138, 0.0), Color(0.132, 0.130, 0.126, 0.66))
	sky.commit(c.host, -20, "ArtSky")

# 멀리 보이는 헐린 건물. 윗변이 들쭉날쭉하고 층마다 뚫린 창이 있다.
static func _stump(p: MeshPainter, x: float, base_y: float, w: float, h: float, rng: RandomNumberGenerator) -> void:
	var col: Color = Color(0.092, 0.104, 0.114)
	var pts: PackedVector2Array = PackedVector2Array([Vector2(x, base_y)])
	var n: int = 6
	for k in n + 1:
		var t: float = float(k) / n
		pts.append(Vector2(x + w * t, base_y - h * (1.0 - 0.45 * t) - rng.randf_range(-16.0, 22.0)))
	pts.append(Vector2(x + w, base_y))
	p.poly_v(pts, base_y - h, col.lightened(0.05), base_y, col.darkened(0.12), 1.0)
	var yy: float = base_y - 30.0
	while yy > base_y - h * 0.62:
		var xx: float = x + 14.0
		while xx < x + w - 24.0:
			if rng.randf() < 0.55:
				p.rect(xx, yy - 16.0, 13.0, 16.0, Color(0.060, 0.070, 0.080))
			xx += rng.randf_range(20.0, 34.0)
		yy -= 34.0

# 탑형 크레인. 하늘에 하나만 세워 랜드마크로 쓴다.
static func _tower_crane(p: MeshPainter, x: float, base_y: float, h: float, jib: float) -> void:
	var col: Color = Color(0.130, 0.122, 0.096)
	MachineProps.lattice_tower(p, x, base_y, 30.0, 26.0, h, col, 4.0)
	var y: float = base_y - h
	p.rect_v(x - 16.0, y - 26.0, 30.0, 24.0, col.lightened(0.12), col.darkened(0.2))
	BackdropProps.truss_h(p, x - 110.0, y - 34.0, jib + 110.0, 16.0, 22.0, 3.0, col)
	p.line(Vector2(x, y - 74.0), Vector2(x, y - 26.0), 5.0, col)
	p.line(Vector2(x, y - 74.0), Vector2(x + jib * 0.72, y - 34.0), 1.6, col)
	p.line(Vector2(x, y - 74.0), Vector2(x - 100.0, y - 34.0), 1.6, col)
	p.rect_v(x - 118.0, y - 22.0, 44.0, 30.0, col.darkened(0.05), col.darkened(0.35))
	p.rect(x + jib * 0.60, y - 18.0, 1.4, 150.0, col.darkened(0.2))
	p.rect_v(x + jib * 0.60 - 12.0, y + 132.0, 26.0, 10.0, col.lightened(0.05), col.darkened(0.3))
	BackdropProps.beacon(p, x, y - 74.0, BackdropProps.WARN, col, 0.5, 0.2)

# 앞면이 뜯겨 방이 드러난 건물. widths 는 칸 너비(왼쪽부터 되풀이), gone 은 칸이 통째로 비어 있을 확률.
# 바닥판 윗변을 밝게 그리지 않는다(발판으로 보이지 않게). 방마다 벽지와 타일, 문틀이 남아 있다.
static func _ruin(p: MeshPainter, x0: float, x1: float, base_y: float, widths: Array, floors: int, gone: float, rng: RandomNumberGenerator) -> void:
	var fh: float = 150.0
	var frame: Color = Color(0.176, 0.180, 0.182)
	var papers: Array[Color] = [Color(0.140, 0.182, 0.176), Color(0.196, 0.168, 0.124), Color(0.178, 0.140, 0.126), Color(0.146, 0.160, 0.180), Color(0.186, 0.184, 0.160)]
	var x: float = x0
	var col_i: int = 0
	while x < x1:
		var w: float = float(widths[col_i % widths.size()])
		var top_f: int = clampi(floors - (1 if col_i % 3 == 1 else 0) - (2 if x + w >= x1 else 0), 2, floors)
		for f in top_f:
			var fy: float = base_y - fh * (f + 1)
			var missing: bool = rng.randf() < gone and f > 0
			if not missing:
				var paper: Color = papers[rng.randi_range(0, papers.size() - 1)]
				p.grain = _conc(0.34)
				p.rect_v(x + 8.0, fy + 12.0, w - 8.0, fh - 12.0, paper.lightened(0.05), paper.darkened(0.20))
				p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.36)
				p.rect_v(x + 8.0, fy + 12.0, w - 8.0, 74.0, Color(0.03, 0.03, 0.03, 0.40), Color(0.03, 0.03, 0.03, 0.0))
				p.grain = _conc(0.20)
				_room_left(p, x + 8.0, fy + 12.0, w - 8.0, fh - 12.0, paper, rng)
				p.grain = 0.0
				p.rect_v(x + 8.0, fy + 12.0, w - 8.0, 36.0, Color(0, 0, 0, 0.44), Color(0, 0, 0, 0.0))
				p.rect_h(x + 8.0, fy + 12.0, 30.0, fh - 12.0, Color(0, 0, 0, 0.40), Color(0, 0, 0, 0.0))
			# 바닥판. 끝이 깨져 철근이 드러난다.
			p.grain = _conc(0.26)
			var jag: float = rng.randf_range(8.0, 30.0) if missing else 0.0
			p.poly_v(PackedVector2Array([Vector2(x - 2.0, fy), Vector2(x + w + 2.0 - jag, fy), Vector2(x + w - 6.0 - jag * 1.4, fy + 7.0), Vector2(x + w - jag, fy + 13.0), Vector2(x - 2.0, fy + 13.0)]), fy, frame.lightened(0.02), fy + 13.0, frame.darkened(0.45), 0.8)
			if missing or rng.randf() < 0.25:
				_rebar_hang(p, x + w * rng.randf_range(0.3, 0.8), fy + 12.0, rng)
			p.rect_h(x - 7.0, fy + 13.0, 15.0, fh - 13.0, frame.lightened(0.05), frame.darkened(0.42))
		x += w
		col_i += 1
	p.grain = 0.0

# 방 안에 남은 것 하나. 문틀, 떼어 낸 액자 자국, 타일 벽, 세면대 자국.
static func _room_left(p: MeshPainter, x: float, y: float, w: float, h: float, paper: Color, rng: RandomNumberGenerator) -> void:
	match rng.randi_range(0, 4):
		0:
			var dx: float = x + w * rng.randf_range(0.25, 0.65)
			p.rect(dx - 5.0, y + h - 104.0, 54.0, 104.0, paper.darkened(0.05))
			p.rect(dx, y + h - 99.0, 44.0, 99.0, Color(0.022, 0.026, 0.032))
		1:
			for k in rng.randi_range(2, 3):
				var fw: float = rng.randf_range(20.0, 44.0)
				p.rect(x + 34.0 + k * 54.0, y + 38.0 + rng.randf_range(-6.0, 10.0), fw, fw * rng.randf_range(0.7, 1.2), paper.lightened(0.03))
		2:
			var tw: float = minf(w - 40.0, 126.0)
			BackdropProps.tile_wall(p, x + 26.0, y + h - 76.0, tw, 76.0, 14.0, 14.0, Color(0.190, 0.214, 0.212), rng, 0.24)
			p.oval(Vector2(x + 26.0 + tw * 0.5, y + h - 48.0), 20.0, 8.0, Color(0.250, 0.272, 0.270))
			p.rect(x + 23.0 + tw * 0.5, y + h - 42.0, 6.0, 42.0, Color(0.190, 0.206, 0.206))
		3:
			var wx: float = x + w * rng.randf_range(0.2, 0.5)
			p.rect(wx - 5.0, y + 28.0, 76.0, 62.0, paper.darkened(0.02))
			p.rect_v(wx, y + 33.0, 66.0, 52.0, Color(0.124, 0.140, 0.156), Color(0.176, 0.170, 0.154))
			p.rect(wx + 32.0, y + 33.0, 3.0, 52.0, paper.darkened(0.3))
		_:
			p.rect(x + w * 0.5, y, 1.5, 30.0, Color(0.02, 0.02, 0.02))
			p.oval(Vector2(x + w * 0.5, y + 32.0), 11.0, 5.0, paper.lightened(0.05))
			p.rect(x + 20.0, y + h * 0.66, w - 44.0, 2.0, paper.lightened(0.05))

static func _rebar_hang(p: MeshPainter, x: float, y: float, rng: RandomNumberGenerator) -> void:
	for k in rng.randi_range(2, 4):
		var a: Vector2 = Vector2(x + k * rng.randf_range(6.0, 13.0), y)
		var l: float = rng.randf_range(18.0, 58.0)
		var s: float = rng.randf_range(-14.0, 14.0)
		p.path(PackedVector2Array([a, a + Vector2(s * 0.2, l * 0.5), a + Vector2(s, l)]), 1.7, Color(0.205, 0.140, 0.105))

# 화면 위쪽에 걸린 깨진 바닥판. 떨어지는 잔해가 여기서 나온다.
static func _broken_ceiling(p: MeshPainter, x0: float, x1: float, y: float, rng: RandomNumberGenerator) -> void:
	var col: Color = Color(0.108, 0.114, 0.120)
	p.grain = _conc(0.34)
	var x: float = x0
	while x < x1:
		var w: float = minf(rng.randf_range(120.0, 260.0), x1 - x)
		var pts: PackedVector2Array = PackedVector2Array([Vector2(x, y - 330.0), Vector2(x + w, y - 330.0)])
		var n: int = maxi(4, int(w / 24.0))
		var dip: float = rng.randf_range(0.0, 26.0)
		for k in n + 1:
			var t: float = 1.0 - float(k) / n
			pts.append(Vector2(x + w * t, y + dip * sin(t * PI) + rng.randf_range(-9.0, 9.0)))
		p.poly_v(pts, y - 120.0, col.darkened(0.45), y + 20.0, col, 1.0)
		for k in rng.randi_range(1, 2):
			_rebar_hang(p, x + w * rng.randf_range(0.1, 0.9), y - 2.0, rng)
		x += w + rng.randf_range(0.0, 26.0)
	p.grain = 0.0
	# 틈에서 새는 먼지
	var dx: float = x0 + 80.0
	while dx < x1:
		p.wisp(Vector2(dx, y + 78.0), rng.randf_range(60.0, 110.0), 92.0, Color(0.42, 0.39, 0.34, 0.26), rng.randf())
		dx += rng.randf_range(230.0, 420.0)

# 먼지막이 천. 건물 앞면에 늘어져 있다.
static func _tarp(p: MeshPainter, x: float, y: float, w: float, h: float, col: Color, rng: RandomNumberGenerator) -> void:
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.34)
	var fx: float = x
	while fx < x + w:
		var fw: float = minf(rng.randf_range(12.0, 40.0), x + w - fx)
		var dy: float = rng.randf_range(-10.0, 22.0)
		var mid: float = fw * rng.randf_range(0.3, 0.6)
		p.rect_h(fx, y, mid, h + dy, col.darkened(0.42), col.lightened(0.05))
		p.rect_h(fx + mid, y, fw - mid, h + dy, col.lightened(0.05), col.darkened(0.42))
		fx += fw
	p.rect_v(x, y + h * 0.55, w, h * 0.5, Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.45))
	p.grain = 0.0

# 삼각대에 세운 작업등. dir 쪽 위를 비춘다.
static func _work_light(p: MeshPainter, x: float, gy: float, dir: float, light: Color, power: float) -> void:
	var col: Color = Color(0.190, 0.200, 0.205)
	p.grain = 0.0
	for k in 3:
		p.line(Vector2(x, gy - 74.0), Vector2(x - 24.0 + k * 24.0, gy), 2.6, col.darkened(0.1 * k))
	p.rect(x - 1.6, gy - 128.0, 3.2, 60.0, col)
	p.rect(x - 30.0, gy - 130.0, 60.0, 4.0, col)
	for k in 2:
		MachineProps.floodlight(p, x - 20.0 + k * 40.0, gy - 140.0, -PI * 0.5 + dir * (0.82 + 0.22 * k), light, col, 330.0, 0.80 * power)
	p.begin_light()
	p.glow(Vector2(x + dir * 40.0, gy + 4.0), 210.0, 16.0, Color(light.r, light.g, light.b, 0.22 * power))
	p.end_light()

# 공사장 가림막. 끝에 출구가 있다.
static func _hoarding(p: MeshPainter, x0: float, x1: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.20)
	var x: float = x0
	while x < x1:
		var w: float = rng.randf_range(44.0, 62.0)
		var col: Color = Color(0.180, 0.196, 0.200).darkened(rng.randf_range(0.0, 0.16))
		p.rect_v(x, gy - 236.0, w, 236.0, col.lightened(0.05), col.darkened(0.48))
		p.rect(x + w - 1.5, gy - 236.0, 1.5, 236.0, Color(0, 0, 0, 0.45))
		x += w
	p.rect_v(x0 - 4.0, gy - 242.0, x1 - x0 + 8.0, 9.0, Color(0.250, 0.268, 0.270), Color(0.130, 0.140, 0.146))
	BackdropProps.hazard_band(p, x0, gy - 206.0, x1 - x0, 15.0, Color(0.52, 0.41, 0.14), Color(0.07, 0.07, 0.07))
	BackdropProps.wall_end(p, x0 - 14.0, gy - 246.0, gy, 20.0, Color(0.170, 0.184, 0.190), -1.0)

static func _dust_skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.36, 0.375, 0.385), Color(0.168, 0.176, 0.184), Color(0.88, 0.90, 0.92), _conc(0.34))

# 바닥에 흩어진 부스러기
static func _grit(p: MeshPainter, x0: float, x1: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = 0.0
	for k in int((x1 - x0) / 13.0):
		var s: float = rng.randf_range(1.5, 6.0)
		var x: float = rng.randf_range(x0, x1)
		var y: float = gy + rng.randf_range(4.0, 28.0)
		p.quad(Vector2(x, y), Vector2(x + s * 0.8, y - s * 0.6), Vector2(x + s * 1.6, y), Vector2(x + s * 0.7, y + s * 0.4), Color(0.30, 0.31, 0.32, 0.8), Color(0.36, 0.37, 0.38, 0.8), Color(0.20, 0.21, 0.22, 0.8), Color(0.12, 0.13, 0.14, 0.8))

# 임시 받침대로 괴어 둔 바닥판 조각
static func _shored_slab(p: MeshPainter, sk: TerrainSkin, pos: Vector2, w: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal()
	var steel: Color = Color(0.215, 0.180, 0.140)
	var n: int = 2 if w < 150.0 else 3
	for k in n:
		var px: float = pos.x - w * 0.5 + 16.0 + (w - 32.0) * float(k) / float(n - 1) + rng.randf_range(-5.0, 5.0)
		var y0: float = pos.y + 10.0
		BackdropProps.tube_v(p, px, y0, (gy - y0) * 0.55, 2.4, steel)
		BackdropProps.tube_v(p, px, y0 + (gy - y0) * 0.52, (gy - y0) * 0.48, 3.6, steel.darkened(0.2))
		p.rect(px - 9.0, y0, 18.0, 4.0, steel.lightened(0.1))
		p.rect(px - 9.0, gy - 4.0, 18.0, 4.0, steel.darkened(0.2))
	p.line(Vector2(pos.x - w * 0.5 + 16.0, gy - 12.0), Vector2(pos.x + w * 0.5 - 16.0, pos.y + 26.0), 1.8, steel.darkened(0.4))
	sk.slab(p, pos.x, pos.y, w, rng)
	for side in [-1.0, 1.0]:
		for k in 2:
			var a: Vector2 = Vector2(pos.x + float(side) * (w * 0.5 - 2.0), pos.y - 2.0 + k * 7.0)
			p.path(PackedVector2Array([a, a + Vector2(float(side) * rng.randf_range(8.0, 15.0), rng.randf_range(-3.0, 3.0)), a + Vector2(float(side) * rng.randf_range(16.0, 26.0), rng.randf_range(2.0, 12.0))]), 1.8, Color(0.30, 0.195, 0.140))

static func _front_rubble(c: RoomCtx, rng: RandomNumberGenerator) -> void:
	var f: MeshPainter = c.layer(-0.22)
	var fs: Rect2 = c.span(-0.22)
	var fx: float = fs.position.x + 120.0
	while fx < fs.end.x:
		BackdropProps.rubble(f, fx, c.gy + 216.0, rng.randf_range(150.0, 300.0), rng.randf_range(26.0, 48.0), Color(0.020, 0.024, 0.029), rng)
		fx += rng.randf_range(420.0, 860.0)
	f.commit(c.host, 12, "ArtFront")

# ── 철거 구역, 파쇄 마당 ──────────────────────────────────
# 부순 건물을 실어 나르는 고가 컨베이어 아래의 마당. 벨트에서 덩어리가 떨어진다.
# 가운데 1240~1480 은 벨트가 끊기고 양철 지붕이 있어 쉴 수 있다.
static func demo_yard(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	_demo_sky(c, rng, Vector2(1720.0, gy))
	var b: MeshPainter = c.layer(0.30, DUST, 0.26)
	var sb: Rect2 = c.span(0.30)
	b.grain = _conc()
	var hx: float = sb.position.x
	while hx < sb.end.x:
		var hw: float = rng.randf_range(420.0, 760.0)
		BackdropProps.rubble(b, hx, gy + 12.0, hw, rng.randf_range(110.0, 210.0), Color(0.118, 0.122, 0.126), rng)
		hx += hw * rng.randf_range(0.55, 0.85)
	b.depth = 0.14
	b.fog(DUST, 0.14)
	_wrecking_crane(b, 236.0, gy + 6.0)
	_ruin(b, 1900.0, 2620.0, gy + 6.0, [236.0, 190.0, 262.0], 4, 0.55, rng)
	_excavator(b, 1610.0, gy + 4.0)
	b.commit(c.host, -16, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_overhead_belt(p, 420.0, 1236.0, 96.0, gy, rng)
	_overhead_belt(p, 1486.0, 2660.0, 84.0, gy, rng)
	_canopy(p, 1226.0, 1494.0, 238.0, gy)
	p.grain = _conc()
	for e in [[330.0, 200.0, 52.0], [820.0, 280.0, 78.0], [1540.0, 180.0, 46.0], [1850.0, 320.0, 92.0], [2440.0, 170.0, 44.0]]:
		BackdropProps.rubble(p, float(e[0]), gy + 2.0, float(e[1]), float(e[2]), Color(0.172, 0.176, 0.180), rng)
	_light_tower(p, 92.0, gy, 1.0)
	_light_tower(p, 2560.0, gy, -1.0)
	_hoarding(p, 2610.0, 2860.0, gy, rng)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _dust_skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -260.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -260.0, gy + 200.0, 1.0)
	sk.street(t, -220.0, c.w + 220.0, gy, rng, 0.2)
	_grit(t, -200.0, c.w + 200.0, gy, rng)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		if absf(pos.x - 1360.0) < 5.0:
			BackdropProps.scaffold(t, pos.x - w * 0.5, pos.y + 10.0, w, gy, Color(0.205, 0.218, 0.226))
			sk.deck(t, pos.x, pos.y, w, false)
		else:
			_shored_slab(t, sk, pos, w, gy, rng)
	t.commit(c.host, 0, "ArtGround")
	_front_rubble(c, rng)

# 철구를 매단 이동식 크레인. 이 마당의 얼굴이다.
static func _wrecking_crane(p: MeshPainter, x: float, gy: float) -> void:
	var col: Color = Color(0.250, 0.200, 0.100)
	p.grain = _metal()
	p.rect_v(x - 96.0, gy - 40.0, 220.0, 34.0, Color(0.085, 0.092, 0.098), Color(0.045, 0.050, 0.055))
	for k in 6:
		p.disc(Vector2(x - 78.0 + k * 37.0, gy - 20.0), 13.0, Color(0.120, 0.128, 0.134))
		p.disc(Vector2(x - 78.0 + k * 37.0, gy - 20.0), 5.0, Color(0.060, 0.066, 0.070))
	p.rect_v(x - 104.0, gy - 122.0, 176.0, 78.0, col.lightened(0.05), col.darkened(0.45))
	p.rect_v(x - 118.0, gy - 112.0, 26.0, 62.0, col.darkened(0.35), col.darkened(0.6))
	p.rect_v(x + 52.0, gy - 140.0, 58.0, 92.0, col.lightened(0.10), col.darkened(0.35))
	p.poly_v(PackedVector2Array([Vector2(x + 64.0, gy - 130.0), Vector2(x + 104.0, gy - 130.0), Vector2(x + 104.0, gy - 92.0), Vector2(x + 64.0, gy - 92.0)]), gy - 130.0, Color(0.110, 0.140, 0.160), gy - 92.0, Color(0.050, 0.064, 0.076), 0.6)
	# 격자 붐
	var a: Vector2 = Vector2(x + 34.0, gy - 112.0)
	var b: Vector2 = Vector2(x + 456.0, gy - 742.0)
	var dir: Vector2 = (b - a).normalized()
	var side: Vector2 = dir.orthogonal() * 13.0
	p.line(a + side, b + side * 0.5, 4.0, col.lightened(0.08))
	p.line(a - side, b - side * 0.5, 4.0, col.darkened(0.25))
	var n: int = 24
	for k in n:
		var p0: Vector2 = a.lerp(b, float(k) / n)
		var p1: Vector2 = a.lerp(b, float(k + 1) / n)
		var s0: Vector2 = side * lerpf(1.0, 0.5, float(k) / n)
		var s1: Vector2 = side * lerpf(1.0, 0.5, float(k + 1) / n)
		p.line(p0 + (s0 if k % 2 == 0 else -s0), p1 + (-s1 if k % 2 == 0 else s1), 2.2, col.darkened(0.18))
	p.line(Vector2(x - 84.0, gy - 122.0), b, 1.6, Color(0.05, 0.055, 0.06))
	# 철구
	var bx: float = b.x + 6.0
	p.rect(bx - 1.2, b.y, 2.4, 372.0, Color(0.045, 0.050, 0.055))
	var ball: Vector2 = Vector2(bx, b.y + 404.0)
	p.disc(ball, 35.0, Color(0.105, 0.112, 0.120))
	p.glow(ball + Vector2(-11.0, -13.0), 27.0, 23.0, Color(0.44, 0.44, 0.42, 0.55), 1.4)
	p.rect(bx - 7.0, ball.y - 44.0, 14.0, 13.0, Color(0.150, 0.156, 0.162))
	p.grain = 0.0

static func _excavator(p: MeshPainter, x: float, gy: float) -> void:
	var col: Color = Color(0.240, 0.176, 0.090)
	p.grain = _metal()
	p.rect_v(x - 66.0, gy - 32.0, 150.0, 28.0, Color(0.080, 0.086, 0.092), Color(0.042, 0.046, 0.050))
	for k in 5:
		p.disc(Vector2(x - 50.0 + k * 29.0, gy - 17.0), 9.0, Color(0.120, 0.126, 0.132))
	p.rect_v(x - 72.0, gy - 90.0, 132.0, 56.0, col.lightened(0.04), col.darkened(0.45))
	p.rect_v(x + 6.0, gy - 122.0, 50.0, 78.0, col.lightened(0.10), col.darkened(0.32))
	p.rect_v(x + 14.0, gy - 114.0, 36.0, 34.0, Color(0.110, 0.138, 0.156), Color(0.050, 0.062, 0.072))
	p.poly_v(PackedVector2Array([Vector2(x + 44.0, gy - 82.0), Vector2(x + 58.0, gy - 96.0), Vector2(x + 152.0, gy - 206.0), Vector2(x + 172.0, gy - 200.0), Vector2(x + 74.0, gy - 66.0)]), gy - 206.0, col.lightened(0.08), gy - 66.0, col.darkened(0.3), 1.0)
	p.poly_v(PackedVector2Array([Vector2(x + 152.0, gy - 208.0), Vector2(x + 174.0, gy - 206.0), Vector2(x + 214.0, gy - 86.0), Vector2(x + 200.0, gy - 82.0)]), gy - 206.0, col.lightened(0.04), gy - 82.0, col.darkened(0.35), 1.0)
	# 집게
	p.poly(PackedVector2Array([Vector2(x + 196.0, gy - 88.0), Vector2(x + 218.0, gy - 90.0), Vector2(x + 240.0, gy - 52.0), Vector2(x + 214.0, gy - 30.0), Vector2(x + 222.0, gy - 56.0)]), Color(0.120, 0.126, 0.132), 1.0)
	p.poly(PackedVector2Array([Vector2(x + 196.0, gy - 88.0), Vector2(x + 206.0, gy - 60.0), Vector2(x + 196.0, gy - 30.0), Vector2(x + 180.0, gy - 58.0)]), Color(0.105, 0.110, 0.116), 1.0)
	p.grain = 0.0

# 고가 컨베이어. 트러스 위 벨트에 부순 덩어리가 실려 있다.
static func _overhead_belt(p: MeshPainter, x0: float, x1: float, y: float, gy: float, rng: RandomNumberGenerator) -> void:
	var col: Color = Color(0.165, 0.150, 0.122)
	p.grain = _metal(0.20)
	var px: float = x0 + 40.0
	while px < x1 - 20.0:
		p.line(Vector2(px - 20.0, gy), Vector2(px, y + 40.0), 7.0, col.darkened(0.34))
		p.line(Vector2(px + 26.0, gy), Vector2(px + 8.0, y + 40.0), 7.0, col.darkened(0.46))
		p.line(Vector2(px - 13.0, gy - 150.0), Vector2(px + 20.0, gy - 150.0), 4.0, col.darkened(0.42))
		px += rng.randf_range(330.0, 470.0)
	BackdropProps.truss_h(p, x0, y + 8.0, x1 - x0, 34.0, 44.0, 6.0, col)
	p.rect_v(x0 - 10.0, y - 3.0, x1 - x0 + 20.0, 9.0, Color(0.085, 0.088, 0.092), Color(0.040, 0.042, 0.046))
	for k in 2:
		p.disc(Vector2(x0 - 8.0 + k * (x1 - x0 + 16.0), y + 4.0), 13.0, col.darkened(0.2))
		p.disc(Vector2(x0 - 8.0 + k * (x1 - x0 + 16.0), y + 4.0), 5.0, col.darkened(0.6))
	p.grain = _conc()
	var rx: float = x0 + rng.randf_range(10.0, 60.0)
	while rx < x1 - 60.0:
		var rw: float = rng.randf_range(90.0, 230.0)
		BackdropProps.rubble(p, rx, y - 2.0, minf(rw, x1 - rx), rng.randf_range(18.0, 34.0), Color(0.178, 0.180, 0.182), rng, false)
		rx += rw + rng.randf_range(20.0, 110.0)
	p.grain = 0.0
	var dx: float = x0 + 120.0
	while dx < x1:
		p.wisp(Vector2(dx, y + 110.0), rng.randf_range(60.0, 100.0), 84.0, Color(0.42, 0.39, 0.34, 0.24), rng.randf())
		dx += rng.randf_range(260.0, 460.0)

# 양철 지붕과 매달린 등. 떨어지는 것이 없는 쉼터.
static func _canopy(p: MeshPainter, x0: float, x1: float, y: float, gy: float) -> void:
	p.grain = _metal(0.24)
	var steel: Color = Color(0.200, 0.212, 0.220)
	for px in [x0 + 16.0, x1 - 26.0]:
		p.rect_h(float(px), y + 10.0, 9.0, gy - y - 10.0, steel, steel.darkened(0.5))
	p.line(Vector2(x0 + 24.0, y + 66.0), Vector2(x0 + 74.0, y + 14.0), 4.0, steel.darkened(0.3))
	p.line(Vector2(x1 - 24.0, y + 66.0), Vector2(x1 - 74.0, y + 14.0), 4.0, steel.darkened(0.3))
	var n: int = 22
	for k in n:
		var ax: float = x0 - 14.0 + (x1 - x0 + 28.0) * k / n
		var aw: float = (x1 - x0 + 28.0) / n
		var ay: float = y - 12.0 * sin(PI * (float(k) + 0.5) / n)
		p.rect_h(ax, ay, aw, 13.0, steel.lightened(0.16), steel.darkened(0.30))
	p.rect_v(x0 - 14.0, y + 9.0, x1 - x0 + 28.0, 4.0, steel.darkened(0.35), steel.darkened(0.6))
	BackdropProps.pendant_lamp(p, (x0 + x1) * 0.5, y + 10.0, 30.0, SODIUM, STEEL, gy, 0.95, 290.0)

# 이동식 조명탑. 막 1의 빛은 모두 따뜻한 쪽이라 투광등도 누런 흰빛으로 둔다.
static func _light_tower(p: MeshPainter, x: float, gy: float, dir: float) -> void:
	p.grain = _metal()
	p.rect_v(x - 34.0, gy - 50.0, 68.0, 40.0, Color(0.260, 0.205, 0.095), Color(0.120, 0.095, 0.050))
	p.disc(Vector2(x - 18.0, gy - 9.0), 9.0, Color(0.05, 0.055, 0.06))
	p.disc(Vector2(x + 18.0, gy - 9.0), 9.0, Color(0.05, 0.055, 0.06))
	MachineProps.lattice_tower(p, x, gy - 50.0, 16.0, 12.0, 262.0, STEEL, 3.0)
	for k in 2:
		MachineProps.floodlight(p, x - 16.0 + k * 32.0, gy - 322.0, PI * 0.5 - dir * (0.72 + 0.20 * k), FLOOD, STEEL, 520.0, 0.72)
	p.begin_light()
	p.glow(Vector2(x + dir * 250.0, gy + 3.0), 330.0, 18.0, Color(FLOOD.r, FLOOD.g, FLOOD.b, 0.20))
	p.end_light()

# ── 감시탑 ────────────────────────────────────────────────
# 바람이 지나가는 철골 탑을 오른다. 가운데 계단실에는 불이 켜져 있고, 양옆 기둥 위에 저격수 둥지가 매달려 있다.
# 오를수록 단지가 발아래로 내려가고, 꼭대기에는 유리창에 불이 켜진 관제실이 있다.
static func watchtower(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var sky: MeshPainter = SkyKit.night(c, Color(0.016, 0.026, 0.050), Color(0.042, 0.068, 0.106), Color(0.128, 0.146, 0.164), c.anchor.y + 190.0)
	var sr: Rect2 = c.span(1.0, 40.0)
	SkyKit.stars(sky, Rect2(sr.position, Vector2(sr.size.x, sr.size.y * 0.42)), 60, Color(0.80, 0.88, 1.0), rng)
	sky.begin_light()
	sky.glow(Vector2(sr.position.x + sr.size.x * 0.74, c.anchor.y + 210.0), 760.0, 190.0, Color(0.42, 0.30, 0.20, 0.36), 1.5)
	sky.end_light()
	SkyKit.clouds(sky, Rect2(sr.position.x, sr.position.y + 40.0, sr.size.x, 420.0), 16, Color(0.078, 0.104, 0.140, 0.62), Color(0.20, 0.22, 0.26, 0.16), rng)
	var hy: float = c.anchor.y + 214.0
	sky.depth = 0.93
	_hills(sky, c.span(0.93), hy + 30.0, 74.0, Color(0.084, 0.114, 0.142), rng, 8)
	sky.rect_v(c.span(0.93).position.x, hy + 60.0, c.span(0.93).size.x, 900.0, Color(0.066, 0.092, 0.116), Color(0.024, 0.034, 0.046))
	sky.depth = 0.84
	sky.fog(AIR, 0.36)
	SkyKit.silo(sky, Vector2(1010.0, hy + 96.0), 0.92, Color(0.110, 0.146, 0.182), Color(1.0, 0.78, 0.48), rng)
	SkyKit.silo(sky, Vector2(250.0, hy + 76.0), 0.52, Color(0.104, 0.138, 0.172), Color(1.0, 0.78, 0.48), rng)
	sky.fog(AIR, 0.0)
	sky.rect_v(c.span(0.84).position.x, hy + 94.0, c.span(0.84).size.x, 1100.0, Color(0.058, 0.082, 0.104), Color(0.020, 0.029, 0.040))
	# 위에서 내려다본 단지 안쪽 길의 등
	sky.depth = 0.72
	var s7: Rect2 = c.span(0.72)
	for k in 26:
		var at: Vector2 = Vector2(s7.position.x + rng.randf() * s7.size.x, hy + 240.0 + rng.randf() * 420.0)
		sky.begin_light()
		sky.glint(at, 11.0, Color(1.0, 0.74, 0.42, 0.55))
		sky.end_light()
		sky.rect(at.x - 1.0, at.y - 1.0, 2.0, 2.0, Color(1.0, 0.86, 0.62))
	sky.commit(c.host, -20, "ArtSky")

	var p: MeshPainter = c.layer(0.0)
	# 둥지 기둥
	_nest_mast(p, 120.0, 1000.0, gy, [1000.0, 1470.0], 1.0)
	_nest_mast(p, 1150.0, 700.0, gy, [700.0, 1900.0], -1.0)
	_tower_frame(p, 398.0, 872.0, 330.0, gy, rng)
	_outer_scaffold(p, 96.0, 416.0, 1650.0, 2010.0)
	_control_room(p, 372.0, 908.0, 40.0, 322.0)
	for e in [[1240.0, 1760.0, 1.0], [40.0, 1100.0, -1.0], [1240.0, 380.0, 1.0]]:
		_light_arm(p, float(e[0]), float(e[1]), float(e[2]))
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -400.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -400.0, gy + 200.0, 1.0)
	sk.street(t, -220.0, c.w + 220.0, gy, rng, 0.8)
	BackdropProps.wet_glint(t, 640.0, gy, 260.0, SODIUM, 0.8)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		if w >= 300.0 and pos.y > 400.0:
			BackdropProps.railing(t, pos.x - w * 0.5 + 6.0, pos.y - 12.0, w - 12.0, 34.0, Color(0.150, 0.178, 0.208), 78.0)
		sk.deck(t, pos.x, pos.y, w, w >= 100.0)
	t.commit(c.host, 0, "ArtGround")

# 저격수 둥지가 달린 기둥. ys 는 둥지 발판 높이들.
static func _nest_mast(p: MeshPainter, x: float, top: float, gy: float, ys: Array, dir: float) -> void:
	var col: Color = Color(0.128, 0.156, 0.188)
	p.grain = _metal()
	MachineProps.lattice_tower(p, x, gy, 66.0, 40.0, gy - top - 14.0, col, 5.0)
	for e in ys:
		var y: float = float(e) - 12.0
		# 지붕과 등판이 있는 작은 초소
		p.rect_v(x - 34.0, y - 66.0, 68.0, 66.0, col.darkened(0.25), col.darkened(0.52))
		p.rect_v(x - 34.0, y - 26.0, 68.0, 26.0, col.lightened(0.08), col.darkened(0.30))
		p.poly(PackedVector2Array([Vector2(x - 48.0, y - 64.0), Vector2(x - 36.0, y - 78.0), Vector2(x + 36.0, y - 78.0), Vector2(x + 48.0, y - 64.0)]), col.lightened(0.14), 1.0)
		p.line(Vector2(x - 30.0, y + 24.0), Vector2(x - 14.0, y + 62.0), 5.0, col.darkened(0.2))
		p.line(Vector2(x + 30.0, y + 24.0), Vector2(x + 14.0, y + 62.0), 5.0, col.darkened(0.3))
		p.begin_light()
		p.glow(Vector2(x + dir * 20.0, y - 58.0), 46.0, 30.0, Color(1.0, 0.66, 0.36, 0.34))
		p.rect(x + dir * 20.0 - 5.0, y - 62.0, 10.0, 2.5, Color(1.0, 0.86, 0.66, 0.9))
		p.end_light()

# 탑의 뼈대. 다리 네 개 가운데 앞쪽 둘과 가운데 계단실이 보인다.
static func _tower_frame(p: MeshPainter, x0: float, x1: float, top: float, gy: float, rng: RandomNumberGenerator) -> void:
	var col: Color = Color(0.150, 0.180, 0.214)
	var back: Color = Color(0.086, 0.108, 0.132)
	var cx0: float = x0 + 158.0
	var cx1: float = x0 + 306.0
	p.grain = _metal()
	# 뒤쪽 다리와 가새
	p.rect_h(x0 + 62.0, top, 12.0, gy - top, back.lightened(0.06), back.darkened(0.3))
	p.rect_h(x1 - 82.0, top, 12.0, gy - top, back.lightened(0.04), back.darkened(0.3))
	var y: float = top
	var k: int = 0
	while y < gy:
		var h: float = [262.0, 318.0, 286.0][k % 3]
		var y1: float = minf(y + h, gy)
		p.line(Vector2(x0 + 68.0, y), Vector2(x1 - 76.0, y1), 4.0, back)
		p.line(Vector2(x1 - 76.0, y), Vector2(x0 + 68.0, y1), 4.0, back.darkened(0.12))
		y = y1
		k += 1
	# 계단실
	p.grain = _conc()
	p.rect_h(cx0, top, cx1 - cx0, gy - top, CONCRETE.darkened(0.20), CONCRETE.darkened(0.52))
	p.rect(cx0, top, 2.0, gy - top, CONCRETE.lightened(0.10))
	var fy: float = top + 96.0
	k = 0
	while fy < gy - 60.0:
		p.rect(cx0, fy + 78.0, cx1 - cx0, 2.0, Color(0, 0, 0, 0.36))
		var lit: bool = rng.randf() < 0.62
		var wx: float = cx0 + (30.0 if k % 2 == 0 else 78.0)
		p.rect(wx - 3.0, fy - 3.0, 46.0, 28.0, CONCRETE.darkened(0.55))
		if lit:
			p.rect_v(wx, fy, 40.0, 22.0, Color(0.95, 0.70, 0.40), Color(0.72, 0.48, 0.26))
			p.line(Vector2(wx, fy + (22.0 if k % 2 == 0 else 4.0)), Vector2(wx + 40.0, fy + (4.0 if k % 2 == 0 else 22.0)), 3.0, Color(0.20, 0.13, 0.08))
			p.begin_light(MeshPainter.FAULTY if rng.randf() < 0.25 else MeshPainter.STEADY, rng.randf())
			p.glow(Vector2(wx + 20.0, fy + 11.0), 64.0, 44.0, Color(1.0, 0.70, 0.38, 0.30))
			p.end_light()
		else:
			p.rect_v(wx, fy, 40.0, 22.0, Color(0.050, 0.070, 0.092), Color(0.030, 0.040, 0.054))
		fy += [146.0, 118.0, 164.0][k % 3]
		k += 1
	# 앞쪽 다리와 가새
	p.grain = _metal()
	y = top
	k = 0
	while y < gy:
		var h2: float = [356.0, 404.0, 330.0][k % 3]
		var y2: float = minf(y + h2, gy)
		p.line(Vector2(x0 + 14.0, y), Vector2(x1 - 14.0, y2), 6.0, col.darkened(0.30))
		p.line(Vector2(x1 - 14.0, y), Vector2(x0 + 14.0, y2), 6.0, col.darkened(0.38))
		p.rect_v(x0 + 220.0, (y + y2) * 0.5 - 13.0, 34.0, 26.0, col.darkened(0.12), col.darkened(0.45))
		p.rect_v(x0, y2 - 7.0, x1 - x0, 13.0, col.darkened(0.30), col.darkened(0.55))
		y = y2
		k += 1
	for e in [x0, x1 - 26.0]:
		BackdropProps.beam_v(p, float(e), top, 26.0, gy - top, col)
	# 밑동의 발전기와 방호 자루
	BackdropProps.container(p, 170.0, gy, 190.0, 88.0, Color(0.120, 0.176, 0.180))
	BackdropProps.barrel(p, 372.0, gy, Color(0.30, 0.165, 0.105), 0.95)
	BackdropProps.street_lamp(p, 980.0, gy, 236.0, -1.0, SODIUM, STEEL, 0.9)
	BackdropProps.fence(p, 900.0, gy, 420.0, 150.0, Color(0.190, 0.225, 0.262), 140.0)

# 왼쪽 바깥 비계. 탑에서 뻗어 나온 보에 매달려 있다.
static func _outer_scaffold(p: MeshPainter, x0: float, x1: float, y0: float, y1: float) -> void:
	var col: Color = Color(0.160, 0.186, 0.216)
	p.grain = _metal()
	for e in [y0 + 60.0, y1 - 40.0]:
		BackdropProps.truss_h(p, x0, float(e), x1 - x0, 22.0, 34.0, 4.0, col.darkened(0.30))
	for px in [x0 + 8.0, x0 + 118.0, x1 - 118.0, x1 - 16.0]:
		p.rect_h(float(px), y0, 5.0, y1 - y0 + 60.0, col, col.darkened(0.4))
	p.line(Vector2(x0 + 10.0, y1), Vector2(x0 + 120.0, y0 + 80.0), 2.6, col.darkened(0.30))
	p.line(Vector2(x1 - 116.0, y1), Vector2(x1 - 14.0, y0 + 80.0), 2.6, col.darkened(0.30))

# 꼭대기 관제실. 위가 넓은 팔각 상자에 띠창이 둘려 있고, 지붕에 안테나와 표시등이 있다. 이 탑에서 가장 밝은 곳이다.
static func _control_room(p: MeshPainter, x0: float, x1: float, y0: float, y1: float) -> void:
	var col: Color = Color(0.180, 0.212, 0.242)
	var w: float = x1 - x0
	var cx: float = (x0 + x1) * 0.5
	var ys: float = y0 + 158.0   # 창턱
	var yt: float = y0 + 50.0    # 창 윗변
	p.grain = _metal()
	# 아래 몸통. 바닥으로 갈수록 좁아진다.
	p.poly_v(PackedVector2Array([Vector2(x0 - 6.0, ys), Vector2(x1 + 6.0, ys), Vector2(x1 - 44.0, y1), Vector2(x0 + 44.0, y1)]), ys, col.lightened(0.02), y1, col.darkened(0.46), 1.0)
	p.poly_v(PackedVector2Array([Vector2(x0 - 6.0, ys), Vector2(x0 + 84.0, ys), Vector2(x0 + 112.0, y1), Vector2(x0 + 44.0, y1)]), ys, col.darkened(0.16), y1, col.darkened(0.58), 1.0)
	p.poly_v(PackedVector2Array([Vector2(x1 - 84.0, ys), Vector2(x1 + 6.0, ys), Vector2(x1 - 44.0, y1), Vector2(x1 - 112.0, y1)]), ys, col.darkened(0.22), y1, col.darkened(0.62), 1.0)
	p.rect(x0 + 30.0, ys + 74.0, w - 60.0, 1.5, Color(0, 0, 0, 0.4))
	# 띠창. 양옆 면은 비스듬히 꺾여 조금 어둡다.
	p.poly_v(PackedVector2Array([Vector2(x0 - 22.0, yt), Vector2(x1 + 22.0, yt), Vector2(x1 + 6.0, ys), Vector2(x0 - 6.0, ys)]), yt, Color(0.080, 0.096, 0.112), ys, Color(0.060, 0.072, 0.086), 1.0)
	p.grain = 0.0
	var warm: Color = Color(1.0, 0.77, 0.48)
	for e in [[x0 + 88.0, cx - 58.0, 1.0], [cx + 58.0, x1 - 88.0, 0.94]]:
		var a: float = float(e[0])
		var b: float = float(e[1])
		var c1: Color = warm.darkened(0.10 + 0.08 * (1.0 - float(e[2])))
		p.rect_v(a, yt + 9.0, b - a, ys - yt - 18.0, c1, warm.darkened(0.42))
		p.rect(a + (b - a) * 0.58, yt + 8.0, 4.0, ys - yt - 16.0, Color(0.09, 0.11, 0.13))
		# 책상과 화면, 자리에 앉은 사람 하나
		p.rect(a, ys - 30.0, b - a, 21.0, Color(0.19, 0.125, 0.075))
		p.rect(a + 14.0, ys - 47.0, 24.0, 17.0, Color(0.16, 0.105, 0.065))
	p.oval(Vector2(cx + 112.0, ys - 49.0), 6.5, 8.0, Color(0.15, 0.10, 0.06))
	p.poly(PackedVector2Array([Vector2(cx + 99.0, ys - 28.0), Vector2(cx + 103.0, ys - 41.0), Vector2(cx + 121.0, ys - 41.0), Vector2(cx + 126.0, ys - 28.0)]), Color(0.15, 0.10, 0.06), 1.0)
	p.poly_v(PackedVector2Array([Vector2(x0 - 9.0, yt + 9.0), Vector2(x0 + 78.0, yt + 9.0), Vector2(x0 + 78.0, ys - 9.0), Vector2(x0 + 6.0, ys - 9.0)]), yt, warm.darkened(0.34), ys, warm.darkened(0.62), 1.0)
	p.poly_v(PackedVector2Array([Vector2(x1 - 78.0, yt + 9.0), Vector2(x1 + 9.0, yt + 9.0), Vector2(x1 - 6.0, ys - 9.0), Vector2(x1 - 78.0, ys - 9.0)]), yt, warm.darkened(0.42), ys, warm.darkened(0.66), 1.0)
	p.begin_light()
	p.glow(Vector2(cx - 118.0, (yt + ys) * 0.5), 200.0, 108.0, Color(1.0, 0.72, 0.40, 0.26))
	p.glow(Vector2(cx + 118.0, (yt + ys) * 0.5), 200.0, 108.0, Color(1.0, 0.72, 0.40, 0.22))
	p.end_light()
	p.grain = _metal()
	# 문틀이 앉는 가운데 기둥
	p.rect_h(cx - 56.0, yt, 112.0, y1 - yt, col.darkened(0.06), col.darkened(0.20))
	# 지붕. 양 끝이 깎여 있다.
	p.poly_v(PackedVector2Array([Vector2(x0 - 40.0, yt), Vector2(x0 - 34.0, yt - 13.0), Vector2(x0 + 34.0, yt - 30.0), Vector2(x1 - 34.0, yt - 30.0), Vector2(x1 + 34.0, yt - 13.0), Vector2(x1 + 40.0, yt)]), yt - 30.0, col.lightened(0.16), yt, col.darkened(0.12), 1.0)
	BackdropProps.shade_below(p, x0 - 20.0, yt, w + 40.0, 18.0, 0.5)
	p.rect_v(x0 + 30.0, y1 - 6.0, w - 60.0, 14.0, col.lightened(0.04), col.darkened(0.45))
	MachineProps.dish(p, Vector2(x0 + 96.0, yt - 62.0), 34.0, -2.4, Color(0.250, 0.284, 0.312))
	p.rect(x0 + 92.0, yt - 56.0, 6.0, 28.0, col.darkened(0.2))
	for e in [[x1 - 90.0, 128.0], [x1 - 64.0, 78.0], [x1 - 150.0, 54.0]]:
		p.rect(float(e[0]), yt - 28.0 - float(e[1]), 2.4, float(e[1]), col.darkened(0.1))
	BackdropProps.beacon(p, x1 - 89.0, yt - 155.0, BackdropProps.WARN, col, 0.7, 0.1)
	p.grain = 0.0

# 탐조등을 바깥 벽에 매단 팔
static func _light_arm(p: MeshPainter, x: float, y: float, side: float) -> void:
	p.grain = _metal()
	var edge: float = x + side * 90.0
	p.line(Vector2(edge, y - 26.0), Vector2(x, y - 4.0), 6.0, STEEL)
	p.line(Vector2(edge, y + 34.0), Vector2(x, y + 4.0), 5.0, STEEL.darkened(0.3))
	p.disc(Vector2(x, y), 17.0, STEEL.darkened(0.15))
	p.disc(Vector2(x, y), 12.0, STEEL.darkened(0.6))
