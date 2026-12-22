class_name Underground
extends RefCounted

# 막1 지하 맵(폐쇄 지하철 세 방, 지하 주차장). 전기가 끊긴 도시 시설에 누군가 호박빛 작업등만 걸어 두었다.
# 원래 있던 형광등은 꺼진 모습으로만 그린다. 차가운 흰빛은 막2의 색으로 남겨 둔다.

const SODIUM: Color = Color(1.0, 0.72, 0.40)
const AIR: Color = Color(0.070, 0.098, 0.118)
const TILE: Color = Color(0.150, 0.178, 0.178)
const CONCRETE: Color = Color(0.150, 0.166, 0.178)
const STEEL: Color = Color(0.190, 0.218, 0.245)
const RUST: Color = Color(0.300, 0.180, 0.130)

# 등록된 방이면 그리고 true 를 돌려준다.
static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_subway:0":
			subway_platform(c)
		"route_subway:1":
			subway_tracks(c)
		"route_subway:2":
			subway_transfer(c)
		"route_parking_lot:0":
			parking_lot(c)
		_:
			return false
	return true

static func _skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.32, 0.36, 0.38), Color(0.145, 0.166, 0.182), Color(1.0, 0.94, 0.84), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.24))

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _grime(a: float = 0.36) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, a)

# 뒤 층에서, 카메라가 월드 x 를 가운데 두었을 때 그 자리에 보이려면 놓아야 할 x
static func _par(c: RoomCtx, depth: float, x: float) -> float:
	return x - (x - c.anchor.x) * depth

# ── 함께 쓰는 물건 ────────────────────────────────────────

# 굽은 천장. 위로 갈수록 이음매가 촘촘해져 안으로 말린 것처럼 보인다. y 는 벽과 만나는 높이.
static func _vault(p: MeshPainter, x0: float, x1: float, y: float, col: Color, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	p.grain = _conc(0.28)
	p.rect_v(x0, y - 460.0, w, 330.0, col.darkened(0.80), col.darkened(0.70))
	p.rect_v(x0, y - 130.0, w, 130.0, col.darkened(0.70), col.darkened(0.10))
	for e in [[118.0, 0.30], [104.0, 0.34], [84.0, 0.38], [56.0, 0.42], [20.0, 0.46]]:
		p.rect(x0, y - float(e[0]), w, 1.5, Color(0, 0, 0, float(e[1])))
	# 번진 물 얼룩
	p.grain = _conc(0.20)
	var sx: float = x0 + rng.randf_range(40.0, 240.0)
	while sx < x1:
		p.glow(Vector2(sx, y - rng.randf_range(20.0, 80.0)), rng.randf_range(70.0, 170.0), rng.randf_range(40.0, 90.0), Color(0.012, 0.016, 0.018, 0.55), 1.3)
		sx += rng.randf_range(260.0, 620.0)
	p.grain = 0.0

# 철망을 씌운 작업등. 전선에 매달려 있고 아래 벽에 빛이 고인다. power 0 이면 꺼진 등이다.
static func _work_lamp(p: MeshPainter, at: Vector2, floor_y: float, power: float, spread: float = 200.0) -> void:
	p.rect(at.x - 1.0, at.y - 16.0, 2.0, 12.0, Color(0.03, 0.035, 0.04))
	p.rect_v(at.x - 6.0, at.y - 6.0, 12.0, 8.0, Color(0.16, 0.17, 0.18), Color(0.07, 0.075, 0.08))
	p.disc(at + Vector2(0.0, 8.0), 7.0, Color(0.20, 0.17, 0.13) if power <= 0.0 else SODIUM.lerp(Color.WHITE, 0.45))
	for k in 3:
		p.rect(at.x - 7.0 + k * 6.6, at.y + 1.0, 1.0, 15.0, Color(0.05, 0.055, 0.06, 0.8))
	p.rect(at.x - 8.0, at.y + 9.0, 16.0, 1.0, Color(0.05, 0.055, 0.06, 0.8))
	if power <= 0.0:
		return
	p.begin_light()
	p.glint(at + Vector2(0.0, 8.0), 26.0 * (0.6 + 0.4 * power), Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.85))
	p.glow(at + Vector2(0.0, 44.0), spread * 0.95, spread * 0.72, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.34 * power), 1.5)
	p.shaft(at + Vector2(0.0, 12.0), PI * 0.5, floor_y - at.y, 10.0, spread * 1.25, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.15 * power), 1.6, 1.1)
	p.glow(Vector2(at.x, floor_y + 5.0), spread * 0.8, 13.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.30 * power))
	p.end_light()

# 전선 하나에 걸린 작업등 줄. lamps 는 [x, y, 세기].
static func _lamp_string(p: MeshPainter, lamps: Array, floor_y: float, x0: float, x1: float, y_end: float) -> void:
	var prev: Vector2 = Vector2(x0, y_end)
	for e in lamps:
		var at: Vector2 = Vector2(float(e[0]), float(e[1]))
		p.cable(prev, at - Vector2(0.0, 15.0), clampf((at.x - prev.x) * 0.07, 8.0, 34.0), 1.8, Color(0.018, 0.022, 0.026), 16)
		prev = at - Vector2(0.0, 15.0)
	p.cable(prev, Vector2(x1, y_end), 26.0, 1.8, Color(0.018, 0.022, 0.026), 16)
	for e in lamps:
		_work_lamp(p, Vector2(float(e[0]), float(e[1])), floor_y, float(e[2]))

# 꺼진 형광등 기구. tilt 가 있으면 한쪽 줄이 끊겨 기울어 있다.
static func _dead_tube(p: MeshPainter, x: float, y: float, w: float, top_y: float, tilt: float = 0.0) -> void:
	p.grain = 0.0
	p.line(Vector2(x + 12.0, top_y), Vector2(x + 12.0, y), 1.4, Color(0.04, 0.05, 0.055))
	if tilt == 0.0:
		p.line(Vector2(x + w - 12.0, top_y), Vector2(x + w - 12.0, y), 1.4, Color(0.04, 0.05, 0.055))
	p.push(Vector2(x, y), Vector2.ONE, tilt)
	p.rect_v(0.0, 0.0, w, 9.0, Color(0.150, 0.168, 0.176), Color(0.075, 0.084, 0.090))
	p.rect_v(5.0, 9.0, w - 10.0, 4.0, Color(0.110, 0.122, 0.126), Color(0.070, 0.078, 0.082))
	p.pop()

# 벽에 붙은 안내판. lines 는 [글자, 크기]. arrow 가 0이 아니면 그 방향 화살표를 그린다.
static func _way_sign(p: MeshPainter, x: float, y: float, w: float, h: float, lines: Array, arrow: float = 0.0) -> void:
	p.grain = _conc(0.30)
	p.rect_v(x - 3.0, y - 3.0, w + 6.0, h + 6.0, Color(0.10, 0.115, 0.12), Color(0.06, 0.07, 0.074))
	p.rect_v(x, y, w, h, Color(0.115, 0.165, 0.180), Color(0.080, 0.118, 0.130))
	var ink: Color = Color(0.46, 0.50, 0.49)
	var cx: float = x + w * 0.5 - (12.0 if arrow > 0.0 else 0.0) + (12.0 if arrow < 0.0 else 0.0)
	var ty: float = y + 6.0
	for e in lines:
		p.text(Vector2(cx, ty), str(e[0]), float(e[1]), ink, 0.5, 1.0, 1.0)
		ty += float(e[1]) * 1.28
	if arrow != 0.0:
		var ax: float = x + (w - 24.0 if arrow > 0.0 else 24.0)
		var ay: float = y + h * 0.5
		p.rect(ax - 11.0 if arrow > 0.0 else ax, ay - 2.5, 11.0, 5.0, ink)
		p.poly(PackedVector2Array([Vector2(ax + arrow * 12.0, ay), Vector2(ax - arrow * 1.0, ay - 9.0), Vector2(ax - arrow * 1.0, ay + 9.0)]), ink, 0.8)
	p.grain = 0.0

static func _bench(p: MeshPainter, x: float, gy: float, w: float) -> void:
	p.grain = 0.0
	var col: Color = Color(0.094, 0.108, 0.114)
	p.rect_v(x, gy - 58.0, w, 15.0, col.lightened(0.05), col.darkened(0.25))
	p.rect_v(x, gy - 29.0, w, 6.0, col.lightened(0.07), col.darkened(0.35))
	for lx in [x + 10.0, x + w - 16.0]:
		p.rect(float(lx), gy - 48.0, 5.0, 48.0, col.darkened(0.30))

# ── 폐쇄 지하철 1, 승강장 ─────────────────────────────────
# 카메라가 선로 쪽에서 승강장을 본다. 바닥 앞면 아래로 선로가 지나간다.
# 왼쪽은 도시가 쓰던 타일 벽 그대로이고, 계단이 막힌 자리부터 SILO-7 의 배관이 타일을 덮어 간다.
static func subway_platform(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var top: float = 74.0
	var b: MeshPainter = c.layer(0.30, AIR, 0.10)
	_stairwell(b, _par(c, 0.30, 1176.0), gy, rng)
	b.commit(c.host, -16, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_vault(p, -260.0, c.w + 260.0, top, CONCRETE, rng)
	# 타일 벽. 계단 자리(1070~1282)는 뚫려 있다.
	for e in [[-240.0, 1310.0, 0.05], [1282.0, 960.0, 0.17]]:
		p.grain = _conc(0.22)
		p.rect_v(float(e[0]), top, float(e[1]), gy - top, TILE.darkened(0.30), TILE.darkened(0.42))
		BackdropProps.tile_wall(p, float(e[0]), top + 26.0, float(e[1]), gy - top - 26.0, 30.0, 15.0, TILE, rng, float(e[2]))
	p.grain = _conc(0.22)
	p.rect_v(1066.0, top, 220.0, 52.0, TILE.darkened(0.26), TILE.darkened(0.44))
	# 타일 벽의 색 띠
	p.rect_v(-240.0, top + 4.0, c.w + 480.0, 22.0, Color(0.110, 0.176, 0.184), Color(0.080, 0.130, 0.138))
	p.rect(-240.0, top + 26.0, c.w + 480.0, 2.0, Color(0, 0, 0, 0.4))
	p.rect_v(-240.0, gy - 30.0, c.w + 480.0, 30.0, Color(0.082, 0.096, 0.100), Color(0.052, 0.062, 0.066))
	for x in [1062.0, 1280.0]:
		p.rect_h(float(x), top + 44.0, 9.0, gy - top - 44.0, Color(0.215, 0.240, 0.244), Color(0.090, 0.104, 0.108))
	p.rect_v(1058.0, top + 40.0, 236.0, 12.0, Color(0.230, 0.256, 0.258), Color(0.100, 0.114, 0.118))
	# 때와 물 자국
	p.grain = _grime(0.44)
	p.rect_v(-240.0, top + 26.0, c.w + 480.0, 120.0, Color(0.02, 0.028, 0.030, 0.46), Color(0.02, 0.028, 0.030, 0.0))
	p.rect_v(-240.0, gy - 130.0, c.w + 480.0, 130.0, Color(0.02, 0.026, 0.030, 0.0), Color(0.016, 0.020, 0.024, 0.58))
	p.grain = 0.0
	_route_map(p, 236.0, 196.0)
	_station_mosaic(p, Vector2(566.0, 218.0), 78.0, rng)
	_way_sign(p, 800.0, 168.0, 172.0, 58.0, [["SILO-7 접근 통로", 17.0], ["폐쇄: 2025.11", 13.0]])
	_way_sign(p, 1500.0, 160.0, 150.0, 40.0, [["선로 방면", 20.0]], 1.0)
	_bench(p, 816.0, gy, 128.0)
	_bench(p, 1566.0, gy, 110.0)
	_silo_pipes(p, 1296.0, c.w + 240.0, 118.0, gy, rng)
	_stair_block(p, 1072.0, 1280.0, gy, rng)
	# 선로로 나가는 뚫린 자리
	p.grain = _conc(0.30)
	p.rect_h(1830.0, 150.0, 260.0, gy - 150.0, Color(0.030, 0.038, 0.044), Color(0.012, 0.016, 0.020))
	p.poly(PackedVector2Array([Vector2(1822.0, gy), Vector2(1822.0, 146.0), Vector2(1834.0, 138.0), Vector2(1840.0, 164.0), Vector2(1834.0, 230.0), Vector2(1842.0, 300.0), Vector2(1834.0, gy)]), CONCRETE.lightened(0.10), 1.0)
	for e in [[84.0, 30.0, 128.0, 0.0], [430.0, 34.0, 128.0, 0.0], [930.0, 30.0, 128.0, 0.16], [1404.0, 34.0, 128.0, 0.0], [1716.0, 30.0, 110.0, 0.0]]:
		_dead_tube(p, float(e[0]), top + float(e[1]) - 14.0, float(e[2]), top - 30.0, float(e[3]))
	_lamp_string(p, [[338.0, 132.0, 0.9], [742.0, 118.0, 0.38], [1010.0, 126.0, 0.0], [1452.0, 128.0, 0.95], [1756.0, 122.0, 0.40]], gy, -260.0, c.w + 200.0, 96.0)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	_platform_edge(t, sk, -220.0, c.w + 220.0, gy, rng)
	# 닫힌 매점의 지붕과 배관 공사 비계
	_kiosk(t, 588.0, 352.0, 224.0, gy)
	sk.deck(t, 700.0, 340.0, 260.0, false)
	BackdropProps.scaffold(t, 1226.0, 350.0, 248.0, gy, Color(0.165, 0.186, 0.204))
	sk.deck(t, 1350.0, 340.0, 260.0, false)
	t.commit(c.host, 0, "ArtGround")

# 막힌 계단. 위에서 거리의 등빛이 새어 든다. 단은 오른쪽으로 오른다.
static func _stairwell(p: MeshPainter, cx: float, gy: float, _rng: RandomNumberGenerator) -> void:
	p.grain = _conc(0.24)
	p.rect_v(cx - 260.0, 40.0, 520.0, gy - 40.0, Color(0.105, 0.112, 0.110), Color(0.052, 0.060, 0.064))
	var n: int = 13
	for k in n:
		var sx: float = cx - 150.0 + k * 24.0
		var sy: float = gy - (k + 1) * 22.0
		p.rect_v(sx, sy, 330.0 - k * 10.0, 22.0, Color(0.150, 0.150, 0.138), Color(0.066, 0.070, 0.070))
		p.rect(sx, sy, 330.0 - k * 10.0, 1.6, Color(0.30, 0.27, 0.21, 0.8))
	p.line(Vector2(cx - 156.0, gy - 58.0), Vector2(cx + 160.0, gy - 348.0), 5.0, Color(0.085, 0.092, 0.094))
	p.grain = 0.0
	p.begin_light()
	p.glow(Vector2(cx + 120.0, 70.0), 260.0, 210.0, Color(1.0, 0.74, 0.44, 0.62), 1.4)
	p.shaft(Vector2(cx + 176.0, 30.0), 2.20, 470.0, 40.0, 190.0, Color(1.0, 0.76, 0.46, 0.30), 1.4, 1.0)
	p.end_light()

# 계단을 막은 철망과 판자
static func _stair_block(p: MeshPainter, x0: float, x1: float, gy: float, rng: RandomNumberGenerator) -> void:
	BackdropProps.fence(p, x0 + 2.0, gy, x1 - x0 - 4.0, 216.0, Color(0.150, 0.162, 0.166), 400.0, false)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.40)
	for e in [[gy - 176.0, -0.05, 0.0], [gy - 120.0, 0.07, 6.0], [gy - 52.0, -0.03, -4.0]]:
		p.push(Vector2((x0 + x1) * 0.5 + float(e[2]), float(e[0])), Vector2.ONE, float(e[1]))
		var hw: float = (x1 - x0) * 0.5 + rng.randf_range(4.0, 12.0)
		p.rect_v(-hw, -11.0, hw * 2.0, 22.0, Color(0.145, 0.120, 0.090), Color(0.078, 0.064, 0.050))
		p.pop()
	p.grain = 0.0

# 노선도. 두 노선이 만나는 도시의 흔적.
static func _route_map(p: MeshPainter, x: float, y: float) -> void:
	p.grain = _conc(0.34)
	p.rect_v(x - 5.0, y - 5.0, 164.0, 100.0, Color(0.140, 0.156, 0.162), Color(0.074, 0.084, 0.090))
	p.rect_v(x, y, 154.0, 90.0, Color(0.370, 0.360, 0.325), Color(0.255, 0.250, 0.230))
	var blue: Color = Color(0.150, 0.225, 0.290)
	var ochre: Color = Color(0.330, 0.215, 0.120)
	p.path(PackedVector2Array([Vector2(x + 10.0, y + 26.0), Vector2(x + 58.0, y + 26.0), Vector2(x + 86.0, y + 54.0), Vector2(x + 144.0, y + 54.0)]), 4.0, blue)
	p.path(PackedVector2Array([Vector2(x + 14.0, y + 70.0), Vector2(x + 58.0, y + 70.0), Vector2(x + 98.0, y + 30.0), Vector2(x + 142.0, y + 30.0)]), 4.0, ochre)
	for e in [[24.0, 26.0], [46.0, 26.0], [78.0, 48.0], [112.0, 54.0], [134.0, 54.0], [30.0, 70.0], [120.0, 30.0]]:
		p.disc(Vector2(x + float(e[0]), y + float(e[1])), 3.4, Color(0.430, 0.420, 0.385))
	p.poly(PackedVector2Array([Vector2(x + 154.0, y + 90.0), Vector2(x + 118.0, y + 90.0), Vector2(x + 128.0, y + 78.0), Vector2(x + 140.0, y + 76.0), Vector2(x + 154.0, y + 62.0)]), Color(0.130, 0.146, 0.150), 1.0)
	p.grain = 0.0

# 원형 역 표지. 쐐기 타일을 두 겹으로 둘렀고 몇 조각이 떨어져 나갔다.
static func _station_mosaic(p: MeshPainter, at: Vector2, r: float, rng: RandomNumberGenerator) -> void:
	p.grain = _conc(0.26)
	p.disc(at, r + 7.0, Color(0.080, 0.094, 0.098))
	var n: int = 26
	for ring in 2:
		var r1: float = r - ring * r * 0.27
		var r0: float = r1 - r * 0.24
		var base: Color = Color(0.128, 0.205, 0.215) if ring == 0 else Color(0.265, 0.258, 0.225)
		for k in n:
			if rng.randf() < 0.10:
				continue
			var a0: float = TAU * k / n + 0.012
			var a1: float = TAU * (k + 1) / n - 0.012
			var col: Color = base.darkened(rng.randf_range(0.0, 0.22))
			var d0: Vector2 = Vector2.from_angle(a0)
			var d1: Vector2 = Vector2.from_angle(a1)
			p.quad(at + d0 * r1, at + d1 * r1, at + d1 * r0, at + d0 * r0, col.lightened(0.05), col.lightened(0.05), col, col)
	p.disc(at, r * 0.47, Color(0.118, 0.140, 0.144))
	p.disc(at, r * 0.40, Color(0.300, 0.292, 0.256))
	p.text(at - Vector2(0.0, r * 0.34), "7", r * 0.56, Color(0.120, 0.146, 0.150), 0.5, 0.0, 2.0)
	p.grain = 0.0

# 나중에 덧댄 SILO-7 배관. 타일 위를 그냥 지나간다.
static func _silo_pipes(p: MeshPainter, x0: float, x1: float, y: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal()
	p.rect_v(x0 - 12.0, y - 24.0, 40.0, 86.0, STEEL.darkened(0.10), STEEL.darkened(0.55))
	for e in [[0.0, 13.0, STEEL], [27.0, 8.0, RUST], [49.0, 6.0, STEEL.darkened(0.15)]]:
		var r: float = float(e[1])
		var col: Color = e[2]
		BackdropProps.tube_h(p, x0, y + float(e[0]), x1 - x0, r, col)
		var fx: float = x0 + rng.randf_range(60.0, 150.0)
		while fx < x1:
			BackdropProps.flange_h(p, fx, y + float(e[0]), r, col)
			fx += rng.randf_range(170.0, 390.0)
	BackdropProps.shade_below(p, x0, y + 56.0, x1 - x0, 22.0, 0.42)
	# 벽을 내려가다 사람 키 위에서 접속함으로 들어가는 가지
	BackdropProps.tube_v(p, 1700.0, y + 8.0, 132.0, 8.0, STEEL.darkened(0.08))
	p.rect_v(1668.0, y + 138.0, 64.0, 50.0, STEEL.lightened(0.04), STEEL.darkened(0.50))
	p.rect(1672.0, y + 162.0, 56.0, 1.5, Color(0, 0, 0, 0.5))
	BackdropProps.valve(p, 1590.0, y - 11.0, 11.0, Color(0.40, 0.43, 0.45))
	BackdropProps.cable_tray(p, x0, y - 40.0, x1 - x0, Color(0.110, 0.124, 0.134), rng, 3)
	p.text(Vector2(1396.0, gy - 124.0), "07", 58.0, Color(0.235, 0.250, 0.244), 0.5, 2.0, 2.0)
	p.grain = 0.0

# 승강장 앞면과 그 아래 선로. 자막이 얹히는 자리라 어둡게 둔다.
static func _platform_edge(p: MeshPainter, sk: TerrainSkin, x0: float, x1: float, gy: float, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	p.grain = _conc(0.26)
	p.rect_v(x0, gy, w, 28.0, sk.top.darkened(0.16), sk.top.darkened(0.42))
	var jx: float = x0 + 40.0
	while jx < x1:
		p.rect(jx, gy + 3.0, 1.6, 25.0, Color(0, 0, 0, 0.36))
		jx += rng.randf_range(110.0, 210.0)
	# 닳은 안전선
	var dx: float = x0
	while dx < x1:
		var dw: float = rng.randf_range(26.0, 40.0)
		if rng.randf() < 0.86:
			p.rect(dx, gy + 8.0, dw, 5.0, Color(0.46, 0.40, 0.20, rng.randf_range(0.45, 0.85)))
		dx += dw + 14.0
	p.rect_v(x0, gy + 28.0, w, 4.0, Color(0.10, 0.115, 0.12), Color(0.04, 0.05, 0.055))
	p.rect_v(x0, gy + 32.0, w, 92.0, Color(0.012, 0.016, 0.020), Color(0.046, 0.055, 0.060))
	# 앞면 밑의 받침과 전선 받이
	var bx: float = x0 + rng.randf_range(50.0, 140.0)
	while bx < x1:
		p.poly_v(PackedVector2Array([Vector2(bx, gy + 32.0), Vector2(bx + 30.0, gy + 32.0), Vector2(bx + 20.0, gy + 92.0), Vector2(bx + 8.0, gy + 92.0)]), gy + 32.0, Color(0.030, 0.037, 0.042), gy + 92.0, Color(0.072, 0.084, 0.090), 1.0)
		bx += rng.randf_range(190.0, 420.0)
	BackdropProps.tube_h(p, x0, gy + 84.0, w, 4.0, Color(0.060, 0.070, 0.076))
	BackdropProps.tube_h(p, x0, gy + 95.0, w, 3.0, Color(0.050, 0.058, 0.064))
	# 자갈과 침목과 레일
	p.grain = _conc(0.55)
	p.rect_v(x0, gy + 124.0, w, 130.0, Color(0.074, 0.076, 0.074), Color(0.018, 0.020, 0.021))
	var tx: float = x0
	while tx < x1:
		p.rect_v(tx, gy + 134.0, 40.0, 11.0, Color(0.076, 0.066, 0.054), Color(0.034, 0.030, 0.026))
		tx += 66.0
	p.grain = 0.0
	p.rect_v(x0, gy + 126.0, w, 9.0, Color(0.190, 0.190, 0.182), Color(0.050, 0.050, 0.050))
	sk.lip(p, x0, gy, w)

# 셔터를 내린 매점. 지붕이 발판이다.
static func _kiosk(p: MeshPainter, x: float, y: float, w: float, gy: float) -> void:
	p.grain = _metal(0.20)
	var col: Color = Color(0.108, 0.140, 0.142)
	p.rect_v(x, y, w, gy - y, col.darkened(0.12), col.darkened(0.48))
	var yy: float = y + 12.0
	while yy < gy - 16.0:
		p.rect_v(x + 12.0, yy, w - 74.0, 4.5, col.lightened(0.05), col.darkened(0.36))
		yy += 6.0
	p.rect_v(x + w - 54.0, y + 10.0, 42.0, gy - y - 10.0, col.darkened(0.30), col.darkened(0.58))
	p.rect(x + w - 20.0, y + 38.0, 4.0, 2.0, col.lightened(0.3))
	p.rect(x + 8.0, gy - 15.0, w - 68.0, 2.0, Color(0, 0, 0, 0.5))
	p.grain = 0.0

# ── 폐쇄 지하철 2, 선로 ───────────────────────────────────
# 열차가 아직 다니는 터널. 천장이 낮고 옆으로 길다. 가운데 구간은 등이 거의 죽어 있다.
static func subway_tracks(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var top: float = 96.0
	# 연결 통로 너머 옆 선로와 먼 역의 불빛
	var b: MeshPainter = c.layer(0.34, AIR, 0.16)
	_side_track(b, _par(c, 0.34, 2440.0), gy, rng)
	_hall_glimpse(b, _par(c, 0.34, 4440.0), gy)
	b.commit(c.host, -16, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_vault(p, -260.0, c.w + 260.0, top, CONCRETE.darkened(0.12), rng)
	# 첫 구간은 아직 타일이 남아 있고, 이어서 맨 콘크리트가 된다.
	p.grain = _conc(0.34)
	for e in [[-240.0, 2580.0], [2560.0, 1700.0]]:
		p.rect_v(float(e[0]), top, float(e[1]), gy - top, CONCRETE.darkened(0.06), CONCRETE.darkened(0.34))
	p.rect_v(2340.0, top, 220.0, 66.0, CONCRETE.darkened(0.06), CONCRETE.darkened(0.16))
	p.rect_v(4260.0, top, 620.0, 40.0, CONCRETE.darkened(0.06), CONCRETE.darkened(0.16))
	BackdropProps.tile_wall(p, -240.0, top + 20.0, 700.0, gy - top - 20.0, 30.0, 15.0, TILE.darkened(0.06), rng, 0.22)
	p.grain = _conc(0.40)
	p.poly(PackedVector2Array([Vector2(420.0, top + 18.0), Vector2(520.0, top + 18.0), Vector2(520.0, gy), Vector2(404.0, gy), Vector2(446.0, 330.0), Vector2(418.0, 260.0), Vector2(452.0, 190.0)]), CONCRETE.darkened(0.16), 1.0)
	_segment_lines(p, 470.0, 2340.0, top, gy, rng)
	_segment_lines(p, 2560.0, 4260.0, top, gy, rng)
	for e in [[2334.0, 2566.0, 66.0], [4254.0, 4900.0, 40.0]]:
		p.rect_h(float(e[0]) - 10.0, top + float(e[2]) - 8.0, 14.0, gy - top - float(e[2]) + 8.0, CONCRETE.lightened(0.16), CONCRETE.darkened(0.30))
		p.rect_v(float(e[0]) - 10.0, top + float(e[2]) - 8.0, float(e[1]) - float(e[0]) + 20.0, 10.0, CONCRETE.lightened(0.18), CONCRETE.darkened(0.25))
	p.rect_h(2558.0, top + 58.0, 12.0, gy - top - 58.0, CONCRETE.darkened(0.30), CONCRETE.darkened(0.55))
	# 때, 물 자국
	p.grain = _grime(0.50)
	p.rect_v(-240.0, top, c.w + 480.0, 130.0, Color(0.014, 0.018, 0.022, 0.50), Color(0.014, 0.018, 0.022, 0.0))
	p.rect_v(-240.0, gy - 150.0, c.w + 480.0, 150.0, Color(0.012, 0.015, 0.018, 0.0), Color(0.012, 0.015, 0.018, 0.62))
	p.grain = 0.0
	_torn_billboard(p, 1690.0, 150.0, 420.0, 178.0, rng)
	_way_sign(p, 176.0, 158.0, 168.0, 58.0, [["선로 진입 금지", 18.0], ["무인 운행 중", 13.0]])
	_way_sign(p, 3860.0, 146.0, 176.0, 56.0, [["MAINTENANCE ONLY", 15.0], ["ARCTURUS 발주", 13.0]])
	_wall_cables(p, 470.0, 2330.0, 148.0, rng)
	_wall_cables(p, 2572.0, 4250.0, 138.0, rng)
	for e in [[430.0, 0.95], [1290.0, 0.42], [1960.0, 0.0], [2700.0, 0.30], [3330.0, 0.0], [3700.0, 0.85], [4170.0, 0.40]]:
		_bulkhead(p, float(e[0]), 196.0, gy, float(e[1]))
	p.text(Vector2(1180.0, 206.0), "K 2+140", 26.0, Color(0.200, 0.212, 0.216), 0.5, 2.0, 1.0)
	p.text(Vector2(3060.0, 196.0), "K 2+320", 26.0, Color(0.200, 0.212, 0.216), 0.5, 2.0, 1.0)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	_track_floor(t, sk, -220.0, c.w + 220.0, gy, rng)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		if w > 300.0:
			_broken_platform(t, sk, pos, w, gy, rng)
		else:
			# 선로 옆 접속함 위의 점검 단
			t.grain = _metal(0.18)
			t.rect_v(pos.x - w * 0.5 + 16.0, pos.y + 10.0, w - 32.0, gy - pos.y - 10.0, STEEL.darkened(0.42), STEEL.darkened(0.70))
			t.rect(pos.x - 1.0, pos.y + 14.0, 1.5, gy - pos.y - 16.0, Color(0, 0, 0, 0.5))
			t.rect(pos.x + 8.0, pos.y + 34.0, 8.0, 3.0, STEEL.lightened(0.05))
			sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 터널 세그먼트의 이음. 가로 이음이 길게 가고 세로 이음은 줄마다 어긋난다.
static func _segment_lines(p: MeshPainter, x0: float, x1: float, top: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = 0.0
	var rows: Array[float] = [top + 62.0, top + 142.0, top + 236.0]
	var y0: float = top
	for r in rows.size() + 1:
		var y1: float = rows[r] if r < rows.size() else gy
		if r < rows.size():
			p.rect(x0, y1, x1 - x0, 2.0, Color(0, 0, 0, 0.44))
			p.rect(x0, y1 + 2.0, x1 - x0, 1.0, Color(CONCRETE.r * 1.6, CONCRETE.g * 1.6, CONCRETE.b * 1.6, 0.35))
		var x: float = x0 + rng.randf_range(30.0, 240.0)
		while x < x1:
			p.rect(x, y0, 1.8, y1 - y0, Color(0, 0, 0, 0.38))
			for q in 2:
				p.rect(x - 16.0 + q * 24.0, (y0 + y1) * 0.5 - 4.0, 9.0, 8.0, Color(0, 0, 0, 0.34))
			x += rng.randf_range(190.0, 380.0)
		y0 = y1

# 벽 받침에 얹혀 처진 굵은 전선 네 가닥
static func _wall_cables(p: MeshPainter, x0: float, x1: float, y: float, rng: RandomNumberGenerator) -> void:
	var x: float = x0
	while x < x1 - 20.0:
		var w: float = minf(rng.randf_range(130.0, 270.0), x1 - x)
		for k in 4:
			var cy: float = y + k * 9.0
			p.cable(Vector2(x, cy), Vector2(x + w, cy), rng.randf_range(5.0, 13.0), 4.0 if k < 2 else 2.6, Color(0.052 + 0.012 * (k % 2), 0.060 + 0.012 * (k % 2), 0.066 + 0.012 * (k % 2)), 7)
		p.rect_h(x - 3.0, y - 9.0, 6.0, 50.0, STEEL.darkened(0.22), STEEL.darkened(0.55))
		x += w

# 벽부등. 철망 뒤의 타원 유리. power 0 이면 꺼져 있다.
static func _bulkhead(p: MeshPainter, x: float, y: float, gy: float, power: float) -> void:
	p.grain = 0.0
	p.oval(Vector2(x, y), 20.0, 12.0, Color(0.090, 0.100, 0.106))
	p.oval(Vector2(x, y), 15.0, 8.0, Color(0.170, 0.156, 0.130) if power <= 0.0 else SODIUM.lerp(Color.WHITE, 0.40).darkened(0.25 * (1.0 - power)))
	for k in 3:
		p.rect(x - 9.0 + k * 8.0, y - 9.0, 1.4, 18.0, Color(0.05, 0.055, 0.06, 0.85))
	if power <= 0.0:
		return
	p.begin_light(MeshPainter.FAULTY if power < 0.35 else MeshPainter.STEADY, x * 0.01)
	p.glow(Vector2(x, y), 46.0, 34.0, Color(1.0, 0.80, 0.54, 0.60 * power))
	p.glow(Vector2(x, y + 58.0), 240.0, 170.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.36 * power), 1.5)
	p.glow(Vector2(x, gy + 5.0), 200.0, 13.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.30 * power))
	p.end_light()

# 찢어진 대형 광고판. 웃는 얼굴 반쪽만 남았다. 액자와 벽지 아래 옛 광고가 드러난다.
static func _torn_billboard(p: MeshPainter, x: float, y: float, w: float, h: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.18)
	p.rect_v(x - 9.0, y - 9.0, w + 18.0, h + 18.0, Color(0.150, 0.162, 0.168), Color(0.072, 0.080, 0.086))
	p.grain = _conc(0.44)
	p.rect_v(x, y, w, h, Color(0.250, 0.236, 0.202), Color(0.168, 0.160, 0.140))
	# 옆얼굴 하나와 눈
	var ink: Color = Color(0.120, 0.128, 0.128)
	p.disc(Vector2(x + 128.0, y + 84.0), 62.0, Color(0.178, 0.166, 0.144))
	p.poly(PackedVector2Array([Vector2(x + 74.0, y + h), Vector2(x + 96.0, y + 134.0), Vector2(x + 158.0, y + 134.0), Vector2(x + 196.0, y + h)]), Color(0.178, 0.166, 0.144), 1.0)
	p.oval(Vector2(x + 150.0, y + 74.0), 15.0, 8.0, ink)
	p.disc(Vector2(x + 150.0, y + 74.0), 4.0, Color(0.260, 0.246, 0.212))
	p.poly(PackedVector2Array([Vector2(x + 70.0, y + 60.0), Vector2(x + 96.0, y + 20.0), Vector2(x + 150.0, y + 16.0), Vector2(x + 184.0, y + 44.0), Vector2(x + 140.0, y + 46.0), Vector2(x + 96.0, y + 92.0)]), ink, 1.0)
	for k in 3:
		p.rect(x + 236.0, y + 40.0 + k * 26.0, [120.0, 154.0, 86.0][k], 12.0, Color(0.150, 0.150, 0.138))
	# 찢겨 나간 자리
	var pts: PackedVector2Array = PackedVector2Array([Vector2(x + w, y), Vector2(x + w, y + h)])
	var n: int = 9
	for k in n + 1:
		var t: float = float(k) / n
		pts.append(Vector2(x + w - 40.0 - 180.0 * (1.0 - t) * 0.4 - rng.randf_range(0.0, 60.0) - 70.0 * sin(t * PI), y + h * (1.0 - t)))
	p.poly(pts, Color(0.118, 0.126, 0.130), 1.0)
	p.poly(PackedVector2Array([Vector2(x + w * 0.58, y), Vector2(x + w * 0.72, y), Vector2(x + w * 0.70, y + 30.0), Vector2(x + w * 0.62, y + 62.0)]), Color(0.300, 0.284, 0.244), 1.0)
	p.grain = 0.0

# 자갈과 레일. 레일 윗면이 곧 밟는 선이다.
static func _track_floor(p: MeshPainter, sk: TerrainSkin, x0: float, x1: float, gy: float, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	p.grain = _metal(0.18)
	p.rect_v(x0, gy, w, 7.0, Color(0.330, 0.340, 0.345), Color(0.170, 0.176, 0.182))
	p.rect_v(x0, gy + 7.0, w, 6.0, Color(0.075, 0.080, 0.086), Color(0.110, 0.115, 0.120))
	p.rect_v(x0, gy + 13.0, w, 3.0, Color(0.200, 0.180, 0.160), Color(0.120, 0.108, 0.098))
	p.grain = _conc(0.62)
	p.rect_v(x0, gy + 16.0, w, 58.0, Color(0.130, 0.132, 0.128), Color(0.056, 0.058, 0.058))
	p.grain = _grime(0.40)
	var tx: float = x0
	while tx < x1:
		p.rect_v(tx, gy + 15.0, 42.0, 15.0, Color(0.150, 0.124, 0.098), Color(0.066, 0.055, 0.045))
		p.rect(tx + 14.0, gy + 10.0, 14.0, 5.0, Color(0.180, 0.184, 0.186))
		tx += 78.0
	p.grain = 0.0
	for k in int(w / 24.0):
		var s: float = rng.randf_range(3.0, 7.0)
		var sx: float = rng.randf_range(x0, x1)
		var sy: float = gy + rng.randf_range(26.0, 66.0)
		var v: float = rng.randf_range(0.08, 0.20)
		p.quad(Vector2(sx, sy), Vector2(sx + s * 0.7, sy - s * 0.6), Vector2(sx + s * 1.5, sy), Vector2(sx + s * 0.8, sy + s * 0.5), Color(v, v, v * 0.98), Color(v * 1.2, v * 1.2, v * 1.16), Color(v * 0.7, v * 0.7, v * 0.7), Color(v * 0.5, v * 0.5, v * 0.5))
	# 배수 홈에 고인 물
	p.grain = _conc(0.28)
	p.rect_v(x0, gy + 74.0, w, 8.0, Color(0.110, 0.118, 0.122), Color(0.050, 0.055, 0.058))
	p.rect_v(x0, gy + 82.0, w, 34.0, Color(0.018, 0.024, 0.028), Color(0.032, 0.042, 0.048))
	p.rect_v(x0, gy + 116.0, w, 140.0, Color(0.060, 0.066, 0.070), Color(0.016, 0.018, 0.020))
	p.grain = 0.0
	for k in int(w / 260.0):
		p.glow(Vector2(rng.randf_range(x0, x1), gy + 104.0), rng.randf_range(60.0, 150.0), 5.0, Color(0.42, 0.34, 0.24, 0.20), 1.3)
	sk.lip(p, x0, gy, w)

# 끊어진 승강장 조각. 뒤 벽에 남은 받침과 천장에서 내린 철봉이 붙들고 있다.
static func _broken_platform(p: MeshPainter, sk: TerrainSkin, pos: Vector2, w: float, _gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal()
	var x0: float = pos.x - w * 0.5
	for k in [0.07, 0.39, 0.90]:
		var bx: float = x0 + w * float(k)
		p.rect_h(bx, 60.0, 4.0, pos.y - 70.0, STEEL.darkened(0.10), STEEL.darkened(0.5))
		p.rect(bx - 6.0, pos.y - 26.0, 16.0, 5.0, STEEL.darkened(0.05))
	p.grain = _conc(0.30)
	for k in [0.18, 0.55, 0.80]:
		var hx: float = x0 + w * float(k)
		p.poly_v(PackedVector2Array([Vector2(hx, pos.y + 10.0), Vector2(hx + 44.0, pos.y + 10.0), Vector2(hx + 30.0, pos.y + 44.0), Vector2(hx + 14.0, pos.y + 44.0)]), pos.y + 10.0, CONCRETE.darkened(0.45), pos.y + 44.0, CONCRETE.darkened(0.70), 1.0)
	sk.slab(p, pos.x, pos.y, w, rng)
	for side in [-1.0, 1.0]:
		for k in 3:
			var a: Vector2 = Vector2(pos.x + float(side) * (w * 0.5 - 2.0), pos.y - 4.0 + k * 6.0)
			p.path(PackedVector2Array([a, a + Vector2(float(side) * rng.randf_range(8.0, 16.0), rng.randf_range(-3.0, 4.0)), a + Vector2(float(side) * rng.randf_range(16.0, 30.0), rng.randf_range(4.0, 18.0))]), 1.8, Color(0.260, 0.176, 0.128))

# 연결 통로 너머. 어두운 옆 선로 끝에 다음 역의 불빛이 작게 보인다.
static func _side_track(p: MeshPainter, cx: float, gy: float, _rng: RandomNumberGenerator) -> void:
	p.grain = _conc(0.20)
	p.rect_v(cx - 300.0, 60.0, 600.0, gy - 60.0, Color(0.040, 0.050, 0.058), Color(0.026, 0.032, 0.038))
	var hub: Vector2 = Vector2(cx + 30.0, 286.0)
	for k in 5:
		var s: float = pow(0.62, k)
		p.ring(hub, 190.0 * s, 206.0 * s, Color(0.086, 0.098, 0.104).darkened(0.10 * k), 32)
	p.grain = 0.0
	for side in [-1.0, 1.0]:
		p.line(hub + Vector2(float(side) * 6.0, 14.0), Vector2(cx + 30.0 + float(side) * 130.0, gy), 3.0, Color(0.150, 0.146, 0.134))
	p.begin_light()
	p.glow(hub + Vector2(0.0, 6.0), 118.0, 88.0, Color(1.0, 0.74, 0.42, 0.55), 1.6)
	p.glint(hub + Vector2(0.0, 4.0), 30.0, Color(1.0, 0.86, 0.62, 1.0))
	p.end_light()

# 터널 끝. 환승홀에 세워 둔 객차의 창빛이 보인다.
static func _hall_glimpse(p: MeshPainter, cx: float, gy: float) -> void:
	p.grain = _conc(0.20)
	p.rect_v(cx - 380.0, 60.0, 900.0, gy - 60.0, Color(0.070, 0.078, 0.080), Color(0.046, 0.052, 0.056))
	p.grain = _metal(0.16)
	p.rect_v(cx - 120.0, 214.0, 560.0, 176.0, Color(0.150, 0.170, 0.176), Color(0.070, 0.082, 0.088))
	p.grain = 0.0
	for k in 4:
		p.rect_v(cx - 90.0 + [0.0, 92.0, 224.0, 316.0][k], 248.0, 74.0, 46.0, Color(0.86, 0.64, 0.38), Color(0.58, 0.42, 0.25))
	p.begin_light()
	p.glow(Vector2(cx + 60.0, 276.0), 360.0, 150.0, Color(1.0, 0.72, 0.42, 0.34), 1.5)
	p.end_light()

# ── 폐쇄 지하철 3, 환승홀 ─────────────────────────────────
# 마지막 열차 두 량이 불을 켠 채 서 있다. 지붕이 길이 된다. 끝에는 SILO-7 이 뚫고 들어온 둥근 갱구가 있다.
static func subway_transfer(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var b: MeshPainter = c.layer(0.40, AIR, 0.26)
	_far_platform(b, c.span(0.40), gy, rng)
	b.commit(c.host, -16, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_vault(p, -260.0, c.w + 260.0, 26.0, CONCRETE, rng)
	p.grain = _conc(0.26)
	p.rect_v(-240.0, 26.0, c.w + 480.0, 26.0, CONCRETE.lightened(0.05), CONCRETE.darkened(0.40))
	BackdropProps.shade_below(p, -240.0, 52.0, c.w + 480.0, 40.0, 0.62)
	# 매달린 안내판
	for e in [[470.0, 172.0, ["환승", "지상"]], [1070.0, 196.0, ["개찰 구역", "통행 기록 없음"]]]:
		var sw: float = float(e[1])
		for k in 2:
			p.rect(float(e[0]) + 18.0 + k * (sw - 38.0), 52.0, 2.0, 36.0, Color(0.05, 0.06, 0.065))
		var ln: Array = e[2]
		_way_sign(p, float(e[0]), 86.0, sw, 56.0, [[ln[0], 18.0], [ln[1], 13.0]], 1.0 if str(ln[0]) == "환승" else 0.0)
	_train_car(p, 250.0, 232.0, 700.0, gy, 0.95, rng)
	_train_car(p, 1350.0, 232.0, 700.0, gy, 0.60, rng)
	_ticket_gates(p, 1040.0, gy, rng)
	_bored_mouth(p, Vector2(2484.0, 268.0), 238.0, gy, rng)
	for e in [[60.0, 74.0, 140.0, 0.0], [1130.0, 78.0, 140.0, 0.12], [2150.0, 74.0, 140.0, 0.0]]:
		_dead_tube(p, float(e[0]), float(e[1]), float(e[2]), 40.0, float(e[3]))
	_work_lamp(p, Vector2(1148.0, 152.0), gy, 0.55, 210.0)
	p.cable(Vector2(980.0, 46.0), Vector2(1148.0, 137.0), 6.0, 1.8, Color(0.018, 0.022, 0.026), 10)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	sk.hall_floor(t, -220.0, c.w + 220.0, gy, rng, 0.8)
	for e in [[600.0, 0.9], [1700.0, 0.6]]:
		for k in 4:
			BackdropProps.wet_glint(t, float(e[0]) - 250.0 + k * [0.0, 156.0, 170.0, 164.0][k], gy, 92.0, SODIUM, 0.75 * float(e[1]))
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		if w > 300.0:
			_car_roof(t, sk, pos, w, rng)
		elif w < 80.0:
			sk.deck(t, pos.x, pos.y, w, true)
		else:
			t.grain = _metal()
			for lx in [pos.x - w * 0.5 + 8.0, pos.x + w * 0.5 - 14.0]:
				t.rect_v(float(lx), pos.y + 10.0, 6.0, gy - pos.y - 10.0, STEEL.darkened(0.2), STEEL.darkened(0.5))
			sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 맞은편 승강장. 타일 벽과 닫힌 가게, 꺼진 등이 흐리게 보인다.
static func _far_platform(p: MeshPainter, r: Rect2, gy: float, rng: RandomNumberGenerator) -> void:
	var x0: float = r.position.x
	var w: float = r.size.x
	p.grain = _conc(0.18)
	p.rect_v(x0, -160.0, w, gy + 160.0, Color(0.112, 0.130, 0.134), Color(0.078, 0.092, 0.096))
	p.rect_v(x0, 86.0, w, 18.0, Color(0.120, 0.188, 0.196), Color(0.092, 0.146, 0.152))
	for y in [140.0, 176.0, 212.0, 248.0, 284.0]:
		p.rect(x0, float(y), w, 1.2, Color(0, 0, 0, 0.20))
	p.rect_v(x0, 336.0, w, 12.0, Color(0.180, 0.196, 0.196), Color(0.096, 0.108, 0.110))
	p.rect_v(x0, 348.0, w, gy - 340.0, Color(0.022, 0.027, 0.031), Color(0.036, 0.043, 0.048))
	var x: float = x0 + 30.0
	while x < x0 + w - 200.0:
		match rng.randi_range(0, 3):
			0:
				p.rect_v(x, 178.0, 190.0, 158.0, Color(0.090, 0.104, 0.108), Color(0.060, 0.070, 0.074))
				var yy: float = 190.0
				while yy < 330.0:
					p.rect(x + 8.0, yy, 174.0, 2.0, Color(0, 0, 0, 0.26))
					yy += 9.0
				p.rect_v(x - 6.0, 160.0, 202.0, 18.0, Color(0.150, 0.166, 0.160), Color(0.096, 0.108, 0.106))
			1:
				p.rect_v(x, 164.0, 110.0, 76.0, Color(0.210, 0.206, 0.186), Color(0.140, 0.138, 0.128))
				p.rect(x + 12.0, 190.0, 86.0, 5.0, Color(0.130, 0.150, 0.158))
				p.rect(x + 12.0, 208.0, 60.0, 5.0, Color(0.170, 0.140, 0.110))
			2:
				_bench(p, x + 10.0, 336.0, 130.0)
			_:
				p.disc(Vector2(x + 60.0, 214.0), 36.0, Color(0.130, 0.176, 0.182))
				p.disc(Vector2(x + 60.0, 214.0), 24.0, Color(0.178, 0.186, 0.172))
				p.disc(Vector2(x + 60.0, 214.0), 11.0, Color(0.104, 0.124, 0.128))
		x += rng.randf_range(230.0, 460.0)
	p.grain = 0.0
	p.begin_light()
	p.glow(Vector2(x0 + w * 0.42, 200.0), 420.0, 180.0, Color(1.0, 0.72, 0.42, 0.20), 1.5)
	p.end_light()

# 불 켜진 객차. 창으로 빈 좌석과 손잡이가 보인다. 지붕은 발판이 따로 그린다.
static func _train_car(p: MeshPainter, x: float, y: float, w: float, gy: float, power: float, rng: RandomNumberGenerator) -> void:
	var col: Color = Color(0.128, 0.152, 0.160)
	p.grain = _metal(0.22)
	p.rect_v(x + 6.0, y - 12.0, w - 12.0, gy - y - 14.0, col.lightened(0.04), col.darkened(0.46))
	p.rect_v(x + 6.0, y + 92.0, w - 12.0, 15.0, Color(0.112, 0.176, 0.186), Color(0.076, 0.120, 0.128))
	p.rect_v(x + 14.0, gy - 26.0, w - 28.0, 13.0, Color(0.040, 0.046, 0.050), Color(0.022, 0.026, 0.028))
	for e in [70.0, 128.0, w - 170.0, w - 112.0]:
		p.disc(Vector2(x + float(e), gy - 14.0), 14.0, Color(0.070, 0.076, 0.080))
		p.disc(Vector2(x + float(e), gy - 14.0), 6.0, Color(0.110, 0.118, 0.122))
	BackdropProps.shade_below(p, x + 6.0, y - 8.0, w - 12.0, 24.0, 0.45)
	# 문 두 짝씩 두 곳, 사이마다 창
	var doors: Array[float] = [w * 0.245, w * 0.735]
	for dx in doors:
		p.grain = _metal(0.20)
		p.rect_v(x + dx - 40.0, y + 8.0, 80.0, gy - y - 36.0, col.darkened(0.16), col.darkened(0.52))
		p.rect(x + dx - 1.0, y + 8.0, 2.0, gy - y - 36.0, Color(0, 0, 0, 0.6))
		p.grain = 0.0
		for k in 2:
			_car_window(p, x + dx - 33.0 + k * 38.0, y + 22.0, 28.0, 56.0, power * 0.8, false, rng)
	p.grain = 0.0
	for e in [[24.0, 98.0], [w * 0.245 + 52.0, 108.0], [w * 0.245 + 176.0, 108.0], [w - 126.0, 98.0]]:
		_car_window(p, x + float(e[0]), y + 22.0, float(e[1]), 58.0, power, true, rng)
	p.begin_light()
	p.glow(Vector2(x + w * 0.5, y + 56.0), w * 0.62, 118.0, Color(1.0, 0.74, 0.44, 0.17 * power), 1.3)
	p.glow(Vector2(x + w * 0.5, gy + 4.0), w * 0.55, 14.0, Color(1.0, 0.74, 0.44, 0.24 * power))
	p.end_light()

static func _car_window(p: MeshPainter, x: float, y: float, w: float, h: float, power: float, seats: bool, rng: RandomNumberGenerator) -> void:
	p.rect(x - 4.0, y - 4.0, w + 8.0, h + 8.0, Color(0.055, 0.064, 0.068))
	var warm: Color = Color(0.94, 0.70, 0.42)
	p.rect_v(x, y, w, h, warm.darkened(1.0 - 0.92 * power), warm.darkened(1.0 - 0.62 * power))
	if seats:
		var shade: Color = warm.darkened(1.0 - 0.24 * power)
		p.rect(x, y + h - 17.0, w, 17.0, shade)
		var sx: float = x + 6.0
		while sx < x + w - 16.0:
			p.rect(sx, y + h - 28.0, 20.0, 12.0, shade)
			sx += 25.0
		p.rect(x, y + 6.0, w, 1.6, shade)
		for k in int(w / 20.0):
			var hx: float = x + 9.0 + k * 20.0 + rng.randf_range(-1.5, 1.5)
			p.rect(hx, y + 7.0, 1.2, 9.0, shade)
			p.ring(Vector2(hx + 0.6, y + 19.0), 2.2, 3.6, shade, 10)
	p.quad(Vector2(x + w * 0.10, y + h), Vector2(x + w * 0.36, y), Vector2(x + w * 0.50, y), Vector2(x + w * 0.24, y + h), Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.01))

# 객차 지붕. 양 끝이 둥글고 환기구가 얹혀 있다.
static func _car_roof(p: MeshPainter, sk: TerrainSkin, pos: Vector2, w: float, rng: RandomNumberGenerator) -> void:
	var x: float = pos.x - w * 0.5
	var y: float = pos.y - 12.0
	p.grain = _metal(0.20)
	p.poly_v(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + 14.0), Vector2(x + w - 5.0, y + 24.0), Vector2(x + 5.0, y + 24.0), Vector2(x, y + 14.0)]), y, sk.top.darkened(0.06), y + 24.0, sk.body.darkened(0.30), 1.0)
	p.rect_v(x + 4.0, y + 16.0, w - 8.0, 3.0, Color(0, 0, 0, 0.40), Color(0, 0, 0, 0.10))
	var rx: float = x + rng.randf_range(40.0, 90.0)
	while rx < x + w - 60.0:
		p.rect(rx, y + 5.0, 1.4, 11.0, Color(0, 0, 0, 0.36))
		rx += rng.randf_range(80.0, 150.0)
	sk.lip(p, x, y, w)

# 쓰러지고 남은 개찰기
static func _ticket_gates(p: MeshPainter, x: float, gy: float, _rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.20)
	var col: Color = Color(0.116, 0.134, 0.140)
	for e in [[0.0, 0.0], [62.0, 0.0], [150.0, 0.20]]:
		p.push(Vector2(x + float(e[0]), gy), Vector2.ONE, float(e[1]))
		p.rect_v(0.0, -58.0, 18.0, 58.0, col.lightened(0.05), col.darkened(0.42))
		p.rect_v(-4.0, -64.0, 46.0, 9.0, col.lightened(0.10), col.darkened(0.30))
		p.rect(18.0, -40.0, 30.0, 3.0, col.darkened(0.2))
		p.pop()
	p.grain = 0.0

# SILO-7 이 뚫은 둥근 갱구. 강재 테가 겹겹이 들어가 눈동자처럼 보인다.
static func _bored_mouth(p: MeshPainter, at: Vector2, r: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _conc(0.36)
	p.rect_v(at.x - r - 130.0, 52.0, r * 2.0 + 420.0, gy - 52.0, CONCRETE.darkened(0.05), CONCRETE.darkened(0.36))
	var edge: PackedVector2Array = PackedVector2Array()
	for k in 40:
		edge.append(at + Vector2.from_angle(TAU * k / 40.0) * (r + 16.0 + rng.randf_range(-9.0, 9.0)))
	p.poly(edge, CONCRETE.lightened(0.10), 1.0)
	p.disc(at, r + 6.0, Color(0.040, 0.047, 0.052))
	p.grain = _metal(0.20)
	for e in [[0.0, 20.0, 0.0], [44.0, 15.0, 0.18], [82.0, 12.0, 0.36], [114.0, 9.0, 0.52]]:
		var rr: float = r - float(e[0])
		p.ring(at + Vector2(float(e[0]) * 0.10, float(e[0]) * 0.16), rr - float(e[1]), rr, STEEL.darkened(float(e[2])), 48)
		p.ring(at + Vector2(float(e[0]) * 0.10, float(e[0]) * 0.16), rr - 2.0, rr, STEEL.lightened(0.16).darkened(float(e[2])), 48)
	p.disc(at + Vector2(14.0, 20.0), r - 128.0, Color(0.018, 0.022, 0.026))
	for k in 18:
		var a: Vector2 = Vector2.from_angle(TAU * k / 18.0 + 0.1)
		p.disc(at + a * (r - 10.0), 3.2, STEEL.lightened(0.22))
	p.grain = 0.0
	p.rect_v(at.x - r - 130.0, gy - 60.0, r * 2.0 + 420.0, 60.0, Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.45))

# ── 지하 주차장 ───────────────────────────────────────────
# 낮은 천장 아래 비어 있는 주차장. 안쪽은 어둠이고 벽부등 몇 개만 켜져 있다. 오른쪽에 지상으로 오르는 나선 경사로가 있다.
static func parking_lot(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var ceil_y: float = 214.0
	var b: MeshPainter = c.layer(0.42, AIR, 0.22)
	_deep_garage(b, c.span(0.42), gy, rng)
	b.depth = 0.26
	b.fog(AIR, 0.10)
	_spiral_ramp(b, _par(c, 0.26, 2330.0), gy, rng)
	b.commit(c.host, -16, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	# 들어온 경사로. 위로 밤하늘이 조금 보인다.
	_entry_ramp(p, gy)
	# 천장 보와 설비
	p.grain = _conc(0.32)
	p.rect_v(-260.0, -300.0, c.w + 520.0, ceil_y + 236.0, Color(0.020, 0.025, 0.030), Color(0.040, 0.048, 0.054))
	p.rect_v(-260.0, ceil_y - 64.0, c.w + 520.0, 64.0, CONCRETE.darkened(0.48), CONCRETE.darkened(0.16))
	p.rect_v(-260.0, ceil_y - 6.0, c.w + 520.0, 7.0, CONCRETE.lightened(0.05), CONCRETE.darkened(0.20))
	BackdropProps.shade_below(p, -260.0, ceil_y, c.w + 520.0, 46.0, 0.55)
	for e in [[312.0, 74.0], [1064.0, 92.0], [1648.0, 74.0], [2660.0, 86.0]]:
		p.rect_v(float(e[0]), ceil_y - 4.0, float(e[1]), 34.0, CONCRETE.darkened(0.10), CONCRETE.darkened(0.44))
		p.rect(float(e[0]), ceil_y + 28.0, float(e[1]), 2.0, CONCRETE.lightened(0.02))
	p.grain = _metal(0.18)
	BackdropProps.duct_h(p, 380.0, ceil_y + 6.0, 720.0, 46.0, Color(0.142, 0.160, 0.170), 118.0)
	BackdropProps.duct_h(p, 1750.0, ceil_y + 6.0, 860.0, 42.0, Color(0.136, 0.154, 0.164), 132.0)
	BackdropProps.tube_h(p, -200.0, ceil_y + 66.0, c.w + 400.0, 5.0, Color(0.170, 0.150, 0.136))
	BackdropProps.tube_h(p, 900.0, ceil_y + 80.0, 1500.0, 7.0, STEEL.darkened(0.10))
	var fx: float = 40.0
	while fx < c.w:
		BackdropProps.flange_h(p, fx, ceil_y + 66.0, 5.0, Color(0.170, 0.150, 0.136))
		p.rect(fx + 30.0, ceil_y + 71.0, 3.0, 9.0, Color(0.150, 0.160, 0.166))
		fx += rng.randf_range(150.0, 330.0)
	# 벽. 가운데는 안쪽이 들여다보이게 트여 있고 양끝만 막혀 있다.
	_bay_wall(p, 330.0, 700.0, ceil_y, gy, "B2", "주차 구역", rng)
	_bay_wall(p, 1430.0, 1930.0, ceil_y, gy, "C", "", rng)
	_bay_wall(p, 2700.0, 3260.0, ceil_y, gy, "", "", rng)
	_curb(p, 700.0, 1430.0, gy)
	_curb(p, 1930.0, 2700.0, gy)
	for e in [[404.0, 1.0], [1010.0, 0.0], [1856.0, 0.50], [2070.0, 0.0], [2790.0, 0.95]]:
		_wall_sodium(p, float(e[0]), ceil_y + 116.0, gy, float(e[1]))
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	_garage_floor(t, sk, -220.0, c.w + 220.0, gy, rng)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		if pos.y > 540.0:
			# 낮은 콘크리트 방호턱
			t.grain = _conc(0.30)
			t.poly_v(PackedVector2Array([Vector2(pos.x - w * 0.5 + 8.0, pos.y + 8.0), Vector2(pos.x + w * 0.5 - 8.0, pos.y + 8.0), Vector2(pos.x + w * 0.5 - 2.0, gy), Vector2(pos.x - w * 0.5 + 2.0, gy)]), pos.y, CONCRETE.lightened(0.02), gy, CONCRETE.darkened(0.45), 1.0)
			sk.slab(t, pos.x, pos.y, w, rng)
		else:
			t.grain = _metal()
			for k in [0.12, 0.88]:
				var hx: float = pos.x - w * 0.5 + w * float(k)
				t.rect_h(hx - 2.0, ceil_y - 10.0, 4.0, pos.y - ceil_y, STEEL.darkened(0.15), STEEL.darkened(0.5))
			sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 안쪽으로 이어지는 빈 주차장. 보와 바닥선이 한 점으로 모이고 기둥은 몇 개만 불규칙하게 선다.
static func _deep_garage(p: MeshPainter, r: Rect2, gy: float, rng: RandomNumberGenerator) -> void:
	var x0: float = r.position.x
	var w: float = r.size.x
	p.grain = _conc(0.18)
	p.rect_v(x0, 150.0, w, 210.0, Color(0.030, 0.038, 0.044), Color(0.062, 0.074, 0.080))
	p.rect_v(x0, 360.0, w, gy - 300.0, Color(0.064, 0.076, 0.082), Color(0.094, 0.106, 0.110))
	for e in [[236.0, 7.0, 0.050], [270.0, 9.0, 0.064], [306.0, 6.0, 0.046]]:
		p.rect_v(x0, float(e[0]), w, float(e[1]), Color(float(e[2]) * 1.7, float(e[2]) * 1.9, float(e[2]) * 2.0), Color(float(e[2]), float(e[2]), float(e[2])))
	# 먼 벽에 켜진 등 두엇
	var x: float = x0 + 180.0
	var k: int = 0
	while x < x0 + w:
		if k % 3 == 0:
			p.begin_light()
			p.glow(Vector2(x, 378.0), 190.0, 96.0, Color(1.0, 0.70, 0.38, 0.30), 1.5)
			p.glint(Vector2(x, 356.0), 13.0, Color(1.0, 0.82, 0.55, 0.9))
			p.end_light()
		x += rng.randf_range(300.0, 520.0)
		k += 1
	# 기둥은 폭과 간격이 저마다 다르다
	x = x0 + 90.0
	while x < x0 + w:
		var cw: float = rng.randf_range(34.0, 58.0)
		p.rect_h(x, 236.0, cw, 300.0, Color(0.118, 0.132, 0.138), Color(0.056, 0.066, 0.072))
		p.rect_v(x - 2.0, 462.0, cw + 4.0, 42.0, Color(0.170, 0.150, 0.088), Color(0.100, 0.090, 0.058))
		p.rect(x - 10.0, 528.0, cw + 20.0, 5.0, Color(0, 0, 0, 0.35))
		x += rng.randf_range(330.0, 640.0)
	# 덮개를 씌운 차
	x = x0 + 260.0
	while x < x0 + w:
		_covered_car(p, x, 540.0, rng.randf_range(0.80, 0.95), rng)
		x += rng.randf_range(380.0, 760.0)

static func _covered_car(p: MeshPainter, x: float, base_y: float, s: float, rng: RandomNumberGenerator) -> void:
	p.push(Vector2(x, base_y), Vector2(s, s))
	var col: Color = Color(0.128, 0.140, 0.144).darkened(rng.randf_range(0.0, 0.15))
	p.oval(Vector2(98.0, 2.0), 108.0, 7.0, Color(0, 0, 0, 0.45))
	p.poly_v(PackedVector2Array([Vector2(2.0, 0.0), Vector2(6.0, -34.0), Vector2(34.0, -42.0), Vector2(62.0, -68.0), Vector2(132.0, -70.0), Vector2(162.0, -42.0), Vector2(192.0, -36.0), Vector2(197.0, 0.0)]), -70.0, col.lightened(0.10), 0.0, col.darkened(0.50), 1.5)
	for e in [[36.0, -40.0, 28.0, 0.0], [66.0, -66.0, 74.0, 0.0], [130.0, -68.0, 122.0, 0.0], [160.0, -40.0, 172.0, 0.0]]:
		p.line(Vector2(float(e[0]), float(e[1])), Vector2(float(e[2]), float(e[3])), 2.0, Color(0, 0, 0, 0.20))
	p.pop()

# 지상으로 오르는 나선 경사로. 둥근 통 벽을 난간 띠가 비스듬히 감아 오르고 그 사이로 불빛이 샌다.
static func _spiral_ramp(p: MeshPainter, cx: float, gy: float, _rng: RandomNumberGenerator) -> void:
	var r: float = 262.0
	p.grain = _conc(0.26)
	p.rect_h(cx - r, 120.0, r, gy - 100.0, Color(0.060, 0.068, 0.072), Color(0.180, 0.186, 0.180))
	p.rect_h(cx, 120.0, r, gy - 100.0, Color(0.180, 0.186, 0.180), Color(0.050, 0.058, 0.064))
	for turn in 4:
		var y0: float = gy - 34.0 - turn * 118.0
		var hi: PackedVector2Array = PackedVector2Array()
		var lo: PackedVector2Array = PackedVector2Array()
		var n: int = 22
		for k in n + 1:
			var a: float = -PI * 0.5 + PI * k / n
			var y: float = y0 - 118.0 * float(k) / n + 34.0 * cos(a)
			hi.append(Vector2(cx + sin(a) * r, y - 52.0))
			lo.append(Vector2(cx + sin(a) * r, y))
		for k in n:
			var v: float = 0.45 + 0.55 * cos(-PI * 0.5 + PI * (float(k) + 0.5) / n)
			# 난간 위로 뚫린 틈
			p.quad(hi[k], hi[k + 1], lo[k + 1], lo[k], Color(0.020, 0.024, 0.028), Color(0.020, 0.024, 0.028), Color(0.030, 0.032, 0.034), Color(0.030, 0.032, 0.034))
			var c1: Color = Color(0.235 * v, 0.232 * v, 0.215 * v)
			p.quad(lo[k] - Vector2(0.0, 6.0), lo[k + 1] - Vector2(0.0, 6.0), lo[k + 1] + Vector2(0.0, 24.0), lo[k] + Vector2(0.0, 24.0), c1, c1, c1.darkened(0.45), c1.darkened(0.45))
		p.begin_light()
		p.glow(Vector2(cx - 60.0 + 40.0 * (turn % 2), y0 - 70.0), 190.0, 40.0, Color(1.0, 0.72, 0.40, 0.46 if turn < 3 else 0.2), 1.4)
		p.end_light()
	p.grain = 0.0
	p.begin_light()
	p.glow(Vector2(cx, 330.0), 420.0, 300.0, Color(1.0, 0.72, 0.42, 0.13), 1.4)
	p.end_light()

# 왼쪽 끝의 진입 경사로. 천장과 벽 사이로 밤하늘이 비친다.
static func _entry_ramp(p: MeshPainter, gy: float) -> void:
	p.grain = _conc(0.30)
	p.rect_v(-260.0, 150.0, 600.0, gy - 150.0, Color(0.056, 0.082, 0.112), Color(0.090, 0.106, 0.118))
	p.poly_v(PackedVector2Array([Vector2(-260.0, 360.0), Vector2(330.0, gy - 6.0), Vector2(330.0, gy + 4.0), Vector2(-260.0, gy + 4.0)]), 360.0, CONCRETE.lightened(0.04), gy, CONCRETE.darkened(0.35), 1.0)
	p.poly_v(PackedVector2Array([Vector2(-260.0, 330.0), Vector2(330.0, gy - 40.0), Vector2(330.0, gy - 26.0), Vector2(-260.0, 344.0)]), 330.0, CONCRETE.lightened(0.16), gy - 26.0, CONCRETE.darkened(0.10), 1.0)
	p.grain = 0.0
	for k in 6:
		p.rect(-180.0 + k * 74.0 + float(k % 3) * 9.0, 300.0 + k * 34.0, 4.0, 44.0, STEEL.darkened(0.25))
	p.begin_light()
	p.glow(Vector2(-60.0, 250.0), 330.0, 130.0, Color(0.30, 0.42, 0.56, 0.30), 1.4)
	p.end_light()

# 번호가 칠해진 주차 벽. 등간격을 피하려고 구획 폭을 달리한다.
static func _bay_wall(p: MeshPainter, x0: float, x1: float, y0: float, gy: float, zone: String, sub: String, rng: RandomNumberGenerator) -> void:
	p.grain = _conc(0.34)
	BackdropProps.concrete_wall(p, x0, y0, x1 - x0, gy - y0, CONCRETE, rng)
	p.rect_v(x0, gy - 132.0, x1 - x0, 24.0, Color(0.155, 0.150, 0.120), Color(0.118, 0.114, 0.094))
	p.rect_v(x0, gy - 108.0, x1 - x0, 108.0, Color(0.104, 0.118, 0.126), Color(0.060, 0.070, 0.076))
	p.grain = _grime(0.44)
	p.rect_v(x0, y0, x1 - x0, 150.0, Color(0.016, 0.020, 0.024, 0.50), Color(0.016, 0.020, 0.024, 0.0))
	p.rect_v(x0, gy - 90.0, x1 - x0, 90.0, Color(0.012, 0.014, 0.018, 0.0), Color(0.012, 0.014, 0.018, 0.55))
	if zone != "":
		p.text(Vector2((x0 + x1) * 0.5 - (50.0 if sub != "" else 0.0), y0 + 92.0), zone, 104.0, Color(0.262, 0.268, 0.252), 0.5, 4.0, 5.0)
	if sub != "":
		p.text(Vector2((x0 + x1) * 0.5 + 78.0, y0 + 158.0), sub, 24.0, Color(0.290, 0.296, 0.280), 0.5, 1.0, 1.0)
	p.grain = _conc(0.20)
	BackdropProps.wall_end(p, x0 - 16.0, y0, gy, 20.0, CONCRETE, -1.0)
	BackdropProps.wall_end(p, x1 - 4.0, y0, gy, 20.0, CONCRETE, 1.0)
	p.grain = 0.0

# 트인 구간의 낮은 턱. 안쪽 바닥과 이쪽 바닥을 가른다.
static func _curb(p: MeshPainter, x0: float, x1: float, gy: float) -> void:
	p.grain = _conc(0.26)
	p.rect_v(x0, gy - 24.0, x1 - x0, 24.0, CONCRETE.darkened(0.20), CONCRETE.darkened(0.55))
	p.grain = 0.0

# 벽부 나트륨등
static func _wall_sodium(p: MeshPainter, x: float, y: float, gy: float, power: float) -> void:
	p.grain = _metal()
	p.rect_v(x - 22.0, y - 8.0, 44.0, 14.0, STEEL.lightened(0.02), STEEL.darkened(0.5))
	p.grain = 0.0
	p.rect(x - 17.0, y + 6.0, 34.0, 6.0, Color(0.150, 0.136, 0.110) if power <= 0.0 else SODIUM.lerp(Color.WHITE, 0.42))
	if power <= 0.0:
		return
	p.begin_light()
	p.glow(Vector2(x, y + 10.0), 58.0, 30.0, Color(1.0, 0.80, 0.52, 0.65 * power))
	p.shaft(Vector2(x, y + 8.0), PI * 0.5, gy - y, 40.0, 360.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.26 * power), 1.5, 1.0)
	p.glow(Vector2(x, y + 60.0), 210.0, 120.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.26 * power), 1.5)
	p.glow(Vector2(x, gy + 5.0), 220.0, 14.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.36 * power))
	p.end_light()

# 닳은 주차선과 기름 자국이 있는 바닥. 아래로 배수로와 기초가 보인다.
static func _garage_floor(p: MeshPainter, sk: TerrainSkin, x0: float, x1: float, gy: float, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	p.grain = _conc(0.28)
	p.rect_v(x0, gy, w, 40.0, sk.top.darkened(0.25), sk.top.darkened(0.55))
	p.rect_v(x0, gy + 3.0, w, 12.0, Color(1.0, 0.94, 0.84, 0.03), Color(1.0, 0.94, 0.84, 0.0))
	p.rect_v(x0, gy + 40.0, w, 7.0, sk.body.lightened(0.08), sk.body.darkened(0.40))
	_lower_level(p, x0, x1, gy + 47.0, rng)
	p.grain = _grime(0.46)
	var x: float = x0 + 120.0
	while x < x1:
		p.quad(Vector2(x, gy + 5.0), Vector2(x + 9.0, gy + 5.0), Vector2(x - 9.0, gy + 38.0), Vector2(x - 20.0, gy + 38.0), Color(0.48, 0.47, 0.42, 0.62), Color(0.48, 0.47, 0.42, 0.62), Color(0.40, 0.39, 0.35, 0.50), Color(0.40, 0.39, 0.35, 0.50))
		x += rng.randf_range(148.0, 252.0)
	p.grain = 0.0
	for k in int((x1 - x0) / 420.0):
		p.oval(Vector2(rng.randf_range(x0, x1), gy + rng.randf_range(16.0, 28.0)), rng.randf_range(26.0, 60.0), rng.randf_range(3.0, 6.0), Color(0.02, 0.024, 0.028, 0.45))
	sk.lip(p, x0, gy, x1 - x0)

# 바닥판이 잘린 면 아래로 보이는 한 층 아래 주차장. 자막이 얹히는 자리라 밝기 차를 작게 둔다.
static func _lower_level(p: MeshPainter, x0: float, x1: float, y: float, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	p.grain = _conc(0.22)
	p.rect_v(x0, y, w, 118.0, Color(0.010, 0.013, 0.016), Color(0.036, 0.044, 0.049))
	p.rect_v(x0, y + 118.0, w, 14.0, Color(0.072, 0.082, 0.088), Color(0.040, 0.047, 0.052))
	p.rect_v(x0, y + 132.0, w, 120.0, Color(0.026, 0.031, 0.035), Color(0.012, 0.014, 0.016))
	var x: float = x0 + rng.randf_range(80.0, 300.0)
	var k: int = 0
	while x < x1:
		var bw: float = rng.randf_range(38.0, 66.0)
		p.rect_v(x, y, bw + 130.0, 15.0, Color(0.034, 0.041, 0.046), Color(0.020, 0.025, 0.029))
		p.rect_h(x + 60.0, y + 15.0, bw, 103.0, Color(0.052, 0.061, 0.066), Color(0.022, 0.027, 0.031))
		if k % 2 == 0:
			p.begin_light()
			p.glow(Vector2(x + 260.0, y + 34.0), 180.0, 62.0, Color(1.0, 0.70, 0.38, 0.13), 1.5)
			p.end_light()
			p.rect(x + 246.0, y + 18.0, 28.0, 4.0, Color(0.42, 0.30, 0.18))
		x += rng.randf_range(420.0, 860.0)
		k += 1
	p.grain = _metal()
	BackdropProps.tube_h(p, x0, y + 24.0, w, 4.0, Color(0.050, 0.058, 0.063))
	p.grain = 0.0
