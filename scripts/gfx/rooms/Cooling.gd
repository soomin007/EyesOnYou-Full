class_name Cooling
extends RefCounted

# 막2의 물과 공기(냉각 시설 세 방, 냉각 배관 구역 세 방). 녹회색 강재와 창백한 형광 백색.
# 냉각 시설은 바람이 지나는 길을 따라간다: 흡기 루버, 열교환 홀, 배기 스택.
# 냉각 배관 구역은 물이 모이는 길을 따라간다: 매니폴드, 코일 홀, 집수조.

const FLUO: Color = Color(0.863, 0.922, 0.867)
const AIR: Color = Color(0.074, 0.096, 0.090)
const PANEL: Color = Color(0.146, 0.174, 0.164)
const STEEL: Color = Color(0.186, 0.218, 0.208)
const COLD: Color = Color(0.150, 0.190, 0.202)
const HOT: Color = Color(0.276, 0.196, 0.140)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_cooling:0":
			cooling_intake(c)
		"route_cooling:1":
			cooling_core(c)
		"route_cooling:2":
			cooling_exhaust(c)
		"route_condenser:0":
			condenser_inlet(c)
		"route_condenser:1":
			condenser_hall(c)
		"route_condenser:2":
			condenser_basin(c)
		_:
			return false
	return true

static func _skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.300, 0.340, 0.324), Color(0.140, 0.162, 0.154), Color(0.92, 0.98, 0.93), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.24))

static func _metal(a: float = 0.18) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.28) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# ── 함께 쓰는 물건 ────────────────────────────────────────

# 휘어지는 굵은 관. 점들을 부드럽게 이은 뒤 단면 밝기가 다른 띠 여섯 줄로 둥글게 보이게 한다.
static func _hose(p: MeshPainter, knots: Array, r: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for k in knots.size() - 1:
		var a: Vector2 = knots[k]
		var b: Vector2 = knots[k + 1]
		var n: int = 1 if absf(a.y - b.y) < 1.0 else 12
		for j in n:
			var t: float = float(j) / float(n)
			var s: float = t * t * (3.0 - 2.0 * t)
			pts.append(Vector2(lerpf(a.x, b.x, t), lerpf(a.y, b.y, s)))
	pts.append(knots[knots.size() - 1])
	var shade: Array = [col.darkened(0.10), col.lightened(0.20), col.lightened(0.07), col.darkened(0.16), col.darkened(0.42), col.darkened(0.64)]
	var bw: float = r * 2.0 / 6.0
	for k in 6:
		var off: float = -r + bw * (float(k) + 0.5)
		var row: PackedVector2Array = PackedVector2Array()
		for j in pts.size():
			var d: Vector2 = (pts[mini(j + 1, pts.size() - 1)] - pts[maxi(j - 1, 0)]).normalized()
			row.append(pts[j] + d.orthogonal() * -off)
		p.path(row, bw + 0.8, shade[k])

# 바닥과 그 아래. 방마다 바닥 밑이 다르다: 0 배관, 1 바람길, 2 배수로, 3 물이 찬 격자 바닥. 자막이 얹히는 자리라 밝기 차를 작게 둔다.
static func _ground(p: MeshPainter, sk: TerrainSkin, c: RoomCtx, gloss: float, under: int = 0) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var x0: float = -220.0
	var x1: float = c.w + 220.0
	var w: float = x1 - x0
	sk.end_wall(p, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(p, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	if under == 0:
		sk.hall_floor(p, x0, x1, gy, rng, gloss)
		return
	p.grain = sk.grain
	var slab: float = 24.0 if under == 3 else 34.0
	p.rect_v(x0, gy, w, slab, sk.top.darkened(0.25), sk.top.darkened(0.54))
	p.rect_v(x0, gy + 3.0, w, 12.0, _a(FLUO, 0.06 * gloss), _a(FLUO, 0.0))
	var jx: float = x0 + rng.randf_range(30.0, 120.0)
	while jx < x1:
		p.line(Vector2(jx, gy + 3.0), Vector2(jx - slab * 0.36, gy + slab), 1.3, Color(0, 0, 0, 0.34))
		jx += rng.randf_range(130.0, 280.0)
	p.rect_v(x0, gy + slab, w, 6.0, sk.body.lightened(0.10), sk.body.darkened(0.35))
	var y: float = gy + slab + 6.0
	match under:
		1:
			# 바람이 지나는 넓은 덕트. 안에 바람을 나누는 날개가 비스듬히 서 있다.
			p.rect_v(x0, y, w, 300.0, Color(0.014, 0.018, 0.017), Color(0.030, 0.037, 0.035))
			p.rect_v(x0, y + 104.0, w, 200.0, Color(0.052, 0.062, 0.058), Color(0.018, 0.022, 0.021))
			var vx: float = x0 + rng.randf_range(40.0, 160.0)
			while vx < x1:
				for k in rng.randi_range(2, 4):
					var q: float = vx + k * 34.0
					p.quad(Vector2(q, y + 8.0), Vector2(q + 12.0, y + 8.0), Vector2(q - 40.0, y + 100.0), Vector2(q - 52.0, y + 100.0), Color(0.042, 0.051, 0.048), Color(0.030, 0.037, 0.035), Color(0.060, 0.071, 0.066), Color(0.076, 0.089, 0.083))
				vx += rng.randf_range(330.0, 620.0)
		2:
			# 배수로. 물이 얕게 고여 위의 빛을 되비춘다.
			p.rect_v(x0, y, w, 70.0, Color(0.016, 0.020, 0.019), Color(0.050, 0.060, 0.056))
			var ax: float = x0 + rng.randf_range(80.0, 260.0)
			while ax < x1:
				var aw: float = rng.randf_range(16.0, 30.0)
				p.rect_h(ax, y, aw, 72.0, sk.body.darkened(0.42), sk.body.darkened(0.70))
				ax += rng.randf_range(300.0, 640.0)
			p.rect_v(x0, y + 70.0, w, 240.0, Color(0.046, 0.060, 0.057), Color(0.012, 0.016, 0.015))
			p.rect(x0, y + 70.0, w, 1.5, Color(0.150, 0.172, 0.162, 0.7))
			for k in int(w / 190.0):
				p.glow(Vector2(rng.randf_range(x0, x1), y + rng.randf_range(78.0, 140.0)), rng.randf_range(50.0, 150.0), rng.randf_range(2.5, 6.0), _a(FLUO, 0.10), 1.3)
		3:
			# 격자 바닥 바로 밑까지 찬 물. 물속 관이 흐릿하게 보인다.
			p.rect_v(x0, y, w, 26.0, Color(0.018, 0.023, 0.022), Color(0.036, 0.045, 0.043))
			p.rect_v(x0, y + 26.0, w, 260.0, Color(0.058, 0.082, 0.078), Color(0.014, 0.020, 0.020))
			p.rect(x0, y + 26.0, w, 1.6, Color(0.200, 0.232, 0.218, 0.8))
			BackdropProps.tube_h(p, x0, y + 86.0, w, 15.0, Color(0.050, 0.070, 0.067))
			var px: float = x0 + rng.randf_range(120.0, 300.0)
			while px < x1:
				BackdropProps.tube_v(p, px, y + 28.0, 140.0, rng.randf_range(7.0, 13.0), Color(0.046, 0.065, 0.062))
				px += rng.randf_range(300.0, 640.0)
			for k in int(w / 120.0):
				p.glow(Vector2(rng.randf_range(x0, x1), y + rng.randf_range(32.0, 120.0)), rng.randf_range(50.0, 170.0), rng.randf_range(2.5, 6.0), _a(FLUO, 0.13), 1.3)
	sk.lip(p, x0, gy, w)

static func _hang(p: MeshPainter, pos: Vector2, w: float, top: float) -> void:
	p.grain = _metal()
	for k in [0.09, 0.91]:
		p.rect_h(pos.x - w * 0.5 + w * float(k) - 1.5, top, 3.0, pos.y - top - 10.0, STEEL.darkened(0.12), STEEL.darkened(0.5))

# 천장 보와 그 위의 어둠
static func _ceiling(p: MeshPainter, x0: float, x1: float, y: float, col: Color, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	p.grain = _conc(0.24)
	p.rect_v(x0, -340.0, w, y + 340.0, col.darkened(0.90), col.darkened(0.72))
	p.rect_v(x0, y, w, 20.0, col.lightened(0.02), col.darkened(0.42))
	p.grain = _metal()
	var bx: float = x0 + rng.randf_range(90.0, 260.0)
	while bx < x1:
		var bw: float = rng.randf_range(20.0, 34.0)
		p.rect_h(bx, y - 150.0, bw, 150.0, col.darkened(0.40), col.darkened(0.70))
		bx += rng.randf_range(260.0, 620.0)
	BackdropProps.shade_below(p, x0, y + 20.0, w, 54.0, 0.5)

# ── 냉각 시설 1, 흡기 회랑 ────────────────────────────────
# 벽 전체가 바람을 들이는 루버다. 바깥 투광등이 날개 틈으로 가로 줄무늬를 그린다. 바람은 필터를 지나 굵은 덕트로 모인다.
static func cooling_intake(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var hot: Vector2 = Vector2(452.0, 318.0)   # 바깥 투광등이 비치는 자리
	var b: MeshPainter = c.layer(0.60)
	var v: Vector2 = c.behind(0.60, -260.0, 1130.0)
	b.sky(v.x, 90.0, v.y, 460.0, [[0.0, Color(0.030, 0.044, 0.060)], [0.6, Color(0.074, 0.096, 0.104)], [1.0, Color(0.130, 0.146, 0.138)]])
	SkyKit.city(b, v.x, v.x + v.y, 512.0, 26.0, 104.0, Color(0.070, 0.088, 0.092), Color(0.80, 0.86, 0.78, 0.5), rng, 0.14, 0.6)
	b.begin_light()
	b.glow(Vector2(c.par(0.60, hot.x), hot.y), 500.0, 290.0, _a(FLUO, 0.44), 1.5)
	b.end_light()
	# 오른쪽 틈으로 다음 홀의 열교환기가 보인다
	v = c.behind(0.60, 2230.0, 2470.0)
	b.rect_v(v.x, 130.0, v.y, 400.0, Color(0.030, 0.038, 0.037), Color(0.066, 0.078, 0.074))
	b.begin_light()
	b.glow(Vector2(c.par(0.60, 2350.0), 200.0), 240.0, 150.0, _a(FLUO, 0.24))
	b.end_light()
	BackdropProps.tube_h(b, v.x, 352.0, v.y, 58.0, Color(0.076, 0.094, 0.094))
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, -260.0, c.w + 260.0, 92.0, PANEL, rng)
	_louver_wall(p, -260.0, 1130.0, 150.0, 506.0, hot, rng)
	# 오른쪽 벽. 구멍(2230~2470, y 176~470)을 비워 둔다.
	p.grain = _metal(0.14)
	BackdropProps.panel_wall(p, 1130.0, 112.0, 1100.0, gy - 112.0, PANEL.darkened(0.10), rng, 3)
	BackdropProps.panel_wall(p, 2470.0, 112.0, c.w + 260.0 - 2470.0, gy - 112.0, PANEL.darkened(0.06), rng, 3)
	p.rect_v(2230.0, 112.0, 240.0, 64.0, PANEL.darkened(0.06), PANEL.darkened(0.16))
	p.rect_v(2230.0, 470.0, 240.0, gy - 470.0, PANEL.darkened(0.20), PANEL.darkened(0.36))
	for e in [[2222.0, 168.0, 256.0, 10.0], [2222.0, 466.0, 256.0, 12.0], [2222.0, 168.0, 10.0, 308.0], [2468.0, 168.0, 10.0, 308.0], [2372.0, 172.0, 7.0, 300.0]]:
		p.rect_v(float(e[0]), float(e[1]), float(e[2]), float(e[3]), STEEL.lightened(0.06), STEEL.darkened(0.45))
	_filter_bank(p, 1192.0, 184.0, rng)
	# 덕트가 오른쪽으로 갈수록 굵어진다
	p.grain = _metal(0.16)
	BackdropProps.duct_h(p, 1130.0, 116.0, 830.0, 50.0, STEEL.darkened(0.16), 110.0)
	_duct_step(p, 1960.0, 2010.0, 116.0, 50.0, 90.0)
	BackdropProps.duct_h(p, 2010.0, 116.0, 470.0, 90.0, STEEL.darkened(0.12), 134.0)
	_duct_step(p, 2480.0, 2540.0, 116.0, 90.0, 140.0)
	BackdropProps.duct_h(p, 2540.0, 116.0, 560.0, 140.0, STEEL.darkened(0.10), 158.0)
	BackdropProps.shade_below(p, 1130.0, 166.0, 830.0, 24.0, 0.4)
	BackdropProps.shade_below(p, 2010.0, 206.0, 470.0, 26.0, 0.4)
	BackdropProps.shade_below(p, 2540.0, 256.0, 560.0, 30.0, 0.4)
	p.grain = _conc(0.24)
	p.text(Vector2(2100.0, 262.0), "흡기 라인", 34.0, Color(0.262, 0.300, 0.284), 0.5, 2.0, 1.2, 0.5)
	p.text(Vector2(2100.0, 308.0), "필터 구역", 24.0, Color(0.250, 0.286, 0.270), 0.5, 1.0, 0.8, 0.45)
	p.grain = 0.0
	BackdropProps.tube_lamp(p, 1488.0, 182.0, 128.0, FLUO, STEEL, gy, 0.62)
	BackdropProps.tube_lamp(p, 2596.0, 280.0, 110.0, FLUO, STEEL, gy, 0.44)
	p.rect_v(2070.0, 224.0, 104.0, 7.0, STEEL.lightened(0.06), STEEL.darkened(0.3))
	p.rect(2074.0, 231.0, 96.0, 3.0, Color(0.120, 0.134, 0.126))
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	_ground(t, sk, c, 0.7, 1)
	# 루버 빛이 바닥에 줄무늬로 떨어진다
	t.begin_light()
	for k in 4:
		t.glow(Vector2(hot.x + 30.0 * k, gy + 6.0 + 9.0 * k), 620.0 - 70.0 * k, 3.6, _a(FLUO, 0.34 - 0.05 * k), 1.6)
	t.end_light()
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		if pos.x > 1900.0:
			# 바닥에서 올라온 사각 덕트의 윗면
			t.grain = _metal()
			t.rect_h(pos.x - 58.0, pos.y + 10.0, 116.0, gy - pos.y - 10.0, STEEL.darkened(0.34), STEEL.darkened(0.62))
			for y in [pos.y + 40.0, pos.y + 98.0]:
				t.rect_v(pos.x - 63.0, float(y), 126.0, 6.0, STEEL.darkened(0.18), STEEL.darkened(0.55))
			sk.deck(t, pos.x, pos.y, w, false)
		elif pos.x < 1000.0:
			_hang(t, pos, w, 150.0)
			sk.deck(t, pos.x, pos.y, w, false)
		else:
			_hang(t, pos, w, 166.0)
			sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 덕트 굵기가 바뀌는 이음매
static func _duct_step(p: MeshPainter, x0: float, x1: float, y: float, h0: float, h1: float) -> void:
	var col: Color = STEEL.darkened(0.12)
	p.poly_v(PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1, y + h1), Vector2(x0, y + h0)]), y, col.lightened(0.12), y + h1, col.darkened(0.45))
	p.rect_v(x0 - 4.0, y - 3.0, 8.0, h0 + 6.0, col.lightened(0.16), col.darkened(0.34))
	p.rect_v(x1 - 4.0, y - 3.0, 8.0, h1 + 6.0, col.lightened(0.16), col.darkened(0.34))

# 루버 벽. 날개 사이의 틈은 비워 두어 뒤 층의 밤하늘과 투광등이 비친다.
static func _louver_wall(p: MeshPainter, x0: float, x1: float, y0: float, y1: float, hot: Vector2, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	p.grain = _metal(0.16)
	p.rect_v(x0, 112.0, w, y0 - 112.0, PANEL.darkened(0.12), PANEL.darkened(0.34))
	var y: float = y0
	while y < y1:
		var near: float = clampf(1.0 - absf(y - hot.y) / 230.0, 0.0, 1.0)
		p.rect_v(x0, y, w, 18.0, PANEL.darkened(0.30 - 0.14 * near), PANEL.darkened(0.62))
		p.rect(x0, y + 16.5, w, 1.6, _a(FLUO, 0.05 + 0.10 * near))
		y += 26.0
	# 세로 틀. 간격과 굵기를 섞는다.
	for e in [[-96.0, 20.0], [214.0, 14.0], [596.0, 26.0], [842.0, 14.0], [1112.0, 30.0]]:
		var mx: float = float(e[0])
		p.rect_h(mx, y0 - 6.0, float(e[1]), y1 - y0 + 12.0, STEEL.lightened(0.04), STEEL.darkened(0.52))
		p.rect(mx - 1.5, y0, 1.5, y1 - y0, _a(FLUO, 0.10))
	p.rect_v(x0, y0 - 14.0, w, 16.0, STEEL.lightened(0.10), STEEL.darkened(0.40))
	p.rect_v(x0, y1 - 2.0, w, 20.0, STEEL.lightened(0.04), STEEL.darkened(0.48))
	# 여닫는 구동축
	BackdropProps.tube_v(p, 634.0, y0 + 10.0, y1 - y0 - 24.0, 5.0, STEEL.darkened(0.16))
	for k in 5:
		p.rect(616.0, y0 + 34.0 + k * 66.0 + rng.randf_range(-6.0, 6.0), 20.0, 5.0, STEEL.darkened(0.28))
	# 아래 벽
	p.grain = _conc(0.30)
	p.rect_v(x0, y1 + 18.0, w, 600.0 - y1 - 18.0, Color(0.112, 0.130, 0.122), Color(0.064, 0.076, 0.071))
	p.grain = 0.0
	p.begin_light()
	p.glow(hot, 460.0, 270.0, _a(FLUO, 0.17), 1.6)
	p.glow(Vector2(hot.x + 20.0, 566.0), 560.0, 100.0, _a(FLUO, 0.10), 1.4)
	p.end_light()

# 필터 뱅크. 깨끗한 것과 새까매진 것이 섞여 있고 한 칸은 비어 있다.
static func _filter_bank(p: MeshPainter, x: float, y: float, rng: RandomNumberGenerator) -> void:
	var cell: float = 80.0
	var cx: float = x
	var hole: int = 5
	var idx: int = 0
	for group in [3, 2, 4]:
		var gw: float = float(group) * cell
		p.grain = _metal(0.16)
		p.rect_v(cx - 9.0, y - 9.0, gw + 18.0, cell * 4.0 + 18.0, STEEL.lightened(0.02), STEEL.darkened(0.50))
		for col_i in int(group):
			for r in 4:
				var fx: float = cx + col_i * cell
				var fy: float = y + r * cell
				idx += 1
				if idx == hole * 3:
					p.grain = 0.0
					p.rect(fx + 4.0, fy + 4.0, cell - 8.0, cell - 8.0, Color(0.012, 0.016, 0.015))
					p.rect_v(fx + 4.0, fy + 4.0, 5.0, cell - 8.0, Color(0.075, 0.088, 0.083), Color(0.038, 0.046, 0.043))
					continue
				var dirt: float = clampf(rng.randf_range(-0.1, 0.8) + (0.18 if r == 3 else 0.0), 0.0, 1.0)
				var cloth: Color = Color(0.212, 0.232, 0.212).lerp(Color(0.092, 0.092, 0.078), dirt)
				p.grain = _conc(0.40)
				p.rect_v(fx + 4.0, fy + 4.0, cell - 8.0, cell - 8.0, cloth, cloth.darkened(0.26))
				p.grain = 0.0
				for k in 5:
					p.rect_v(fx + 8.0, fy + 12.0 + k * 13.0, cell - 16.0, 5.0, _a(Color.BLACK, 0.26), _a(Color.BLACK, 0.02))
				p.rect(fx + 4.0, fy + 4.0, cell - 8.0, 1.6, cloth.lightened(0.18))
		cx += gw + 26.0
	p.grain = 0.0

# ── 냉각 시설 2, 열교환 홀 ────────────────────────────────
# 높은 홀에 누운 원통 셋. 왼쪽은 차가운 청회색이고 오른쪽으로 갈수록 데워져 녹갈색이 되며 김이 짙어진다.
static func cooling_core(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var gaps: Array = [[1512.0, 1846.0], [2896.0, 3236.0]]
	var b: MeshPainter = c.layer(0.42, AIR, 0.30)
	for g in gaps:
		var v: Vector2 = c.behind(0.42, float(g[0]), float(g[1]))
		var mid: float = c.par(0.42, (float(g[0]) + float(g[1])) * 0.5)
		b.rect_v(v.x, 90.0, v.y, 470.0, Color(0.034, 0.044, 0.042), Color(0.090, 0.108, 0.100))
		b.begin_light()
		b.glow(Vector2(mid + 40.0, 176.0), 330.0, 200.0, _a(FLUO, 0.34))
		b.end_light()
		b.grain = _metal(0.12)
		BackdropProps.tube_h(b, v.x, 330.0, v.y, 66.0, Color(0.096, 0.116, 0.114))
		BackdropProps.flange_h(b, mid - 60.0, 330.0, 66.0, Color(0.096, 0.116, 0.114))
		BackdropProps.tube_h(b, v.x, 208.0, v.y, 15.0, Color(0.088, 0.106, 0.104))
		b.rect_h(mid + 120.0, 90.0, 26.0, 480.0, Color(0.088, 0.106, 0.102), Color(0.050, 0.062, 0.060))
		b.grain = 0.0
		b.begin_light()
		b.wisp(Vector2(mid - 20.0, 430.0), 260.0, 130.0, _a(FLUO, 0.16), 0.3)
		b.end_light()
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, -260.0, c.w + 260.0, 30.0, PANEL, rng)
	p.grain = _metal(0.14)
	var wx: float = -260.0
	for g in gaps:
		BackdropProps.panel_wall(p, wx, 50.0, float(g[0]) - wx, gy - 50.0, PANEL.darkened(0.16), rng, 3)
		var x0: float = float(g[0])
		var gw: float = float(g[1]) - x0
		p.rect_v(x0, 50.0, gw, 82.0, PANEL.darkened(0.22), PANEL.darkened(0.32))
		p.rect_v(x0, 500.0, gw, gy - 500.0, PANEL.darkened(0.28), PANEL.darkened(0.44))
		p.rect_h(x0 - 12.0, 122.0, 18.0, 392.0, STEEL.lightened(0.08), STEEL.darkened(0.44))
		p.rect_h(x0 + gw - 6.0, 122.0, 18.0, 392.0, STEEL.lightened(0.02), STEEL.darkened(0.54))
		p.rect_v(x0 - 12.0, 120.0, gw + 24.0, 16.0, STEEL.lightened(0.08), STEEL.darkened(0.42))
		p.rect_v(x0 - 12.0, 496.0, gw + 24.0, 14.0, STEEL.lightened(0.04), STEEL.darkened(0.46))
		wx = float(g[1])
	BackdropProps.panel_wall(p, wx, 50.0, c.w + 260.0 - wx, gy - 50.0, PANEL.darkened(0.16).lerp(HOT.darkened(0.45), 0.22), rng, 3)
	# 천장 가까이의 주관. 오른쪽으로 갈수록 데워진다.
	p.grain = _metal(0.20)
	var cuts: Array = [[-260.0, 1500.0, COLD], [1500.0, 3080.0, COLD.lerp(HOT, 0.45)], [3080.0, 4860.0, HOT]]
	for e in cuts:
		BackdropProps.tube_h(p, float(e[0]), 104.0, float(e[1]) - float(e[0]), 17.0, (e[2] as Color).darkened(0.12))
		BackdropProps.tube_h(p, float(e[0]), 146.0, float(e[1]) - float(e[0]), 10.0, (e[2] as Color).darkened(0.20))
		BackdropProps.flange_h(p, float(e[0]), 104.0, 17.0, e[2])
	# 열교환기 셋
	_exchanger(p, 660.0, 1400.0, 300.0, 82.0, COLD, 1210.0, "E-1", rng)
	_exchanger(p, 1950.0, 2790.0, 286.0, 98.0, COLD.lerp(HOT, 0.42), 2290.0, "E-2", rng)
	_exchanger(p, 3340.0, 4180.0, 304.0, 90.0, HOT, 3960.0, "E-3", rng)
	# 관 묶음. 원통에서 바닥으로 내려간다.
	for e in [[588.0, COLD, 12.0], [618.0, COLD, 8.0], [1470.0, COLD, 10.0], [1890.0, COLD.lerp(HOT, 0.4), 13.0], [2862.0, COLD.lerp(HOT, 0.6), 9.0], [3272.0, HOT, 13.0], [3300.0, HOT, 8.0], [4252.0, HOT, 11.0]]:
		var tx: float = float(e[0])
		p.grain = _metal(0.20)
		BackdropProps.tube_v(p, tx, 104.0, gy - 104.0, float(e[2]), (e[1] as Color).darkened(0.24))
		BackdropProps.flange_v(p, tx, 236.0 + fmod(tx, 90.0), float(e[2]), (e[1] as Color).darkened(0.16))
		BackdropProps.flange_v(p, tx, gy - 46.0, float(e[2]), (e[1] as Color).darkened(0.22))
	p.grain = 0.0
	# 높은 천장 등. 김에 번진다.
	for e in [[316.0, 0.55, 300.0], [1090.0, 0.95, 420.0], [2150.0, 0.0, 10.0], [2560.0, 0.85, 420.0], [3700.0, 1.0, 460.0], [4430.0, 0.40, 300.0]]:
		var lx: float = float(e[0])
		var pw: float = float(e[1])
		if pw <= 0.0:
			BackdropProps.pendant_lamp(p, lx, 50.0, 40.0, Color(0.09, 0.10, 0.095), STEEL.darkened(0.2), gy, 0.0, 10.0)
			continue
		BackdropProps.pendant_lamp(p, lx, 50.0, 40.0, FLUO, STEEL, gy, pw * 0.8, float(e[2]))
		p.begin_light()
		p.glow(Vector2(lx, 150.0), 320.0, 190.0, _a(FLUO, 0.15 * pw), 1.5)
		p.wisp(Vector2(lx + 40.0, 190.0), 280.0, 120.0, _a(FLUO, 0.10 * pw + 0.05 * (lx / c.w)), fmod(lx * 0.013, 1.0))
		p.end_light()
	p.begin_light()
	for e in [[2700.0, 440.0, 220.0, 0.08], [3420.0, 420.0, 260.0, 0.12], [3980.0, 440.0, 300.0, 0.14], [4400.0, 400.0, 220.0, 0.10]]:
		p.wisp(Vector2(float(e[0]), float(e[1])), float(e[2]), 170.0, Color(0.92, 0.90, 0.82, float(e[3])), fmod(float(e[0]) * 0.007, 1.0))
	p.end_light()
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	_ground(t, sk, c, 0.55)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		if pos.y < 200.0:
			sk.deck(t, pos.x, pos.y, w, false)
			continue
		_hang(t, pos, w, 104.0 if absf(pos.x - 1560.0) < 80.0 or pos.x < 640.0 or pos.x > 4200.0 else 380.0)
		sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 누운 원통 열교환기. 양 끝은 접시 모양이고 몸통에 둥근 점검창이 하나 있다.
static func _exchanger(p: MeshPainter, x0: float, x1: float, y: float, r: float, col: Color, eye_x: float, tag: String, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.20)
	# 천장에서 내려온 걸이와 받침 띠
	for k in [0.16, 0.80]:
		var hx: float = lerpf(x0, x1, float(k))
		p.rect_h(hx - r * 0.10, 50.0, r * 0.20, y - 50.0, col.darkened(0.34), col.darkened(0.66))
	BackdropProps.shade_below(p, x0 - 10.0, y + r - 4.0, x1 - x0 + 20.0, 46.0, 0.42)
	BackdropProps.dome_h(p, x0, y, r, r * 0.52, -1.0, col)
	BackdropProps.dome_h(p, x1, y, r, r * 0.52, 1.0, col)
	BackdropProps.tube_h(p, x0, y, x1 - x0, r, col)
	for k in [0.0, 1.0]:
		var fx: float = lerpf(x0, x1, float(k))
		BackdropProps.tube_h(p, fx - 9.0, y, 8.0, r + 9.0, col.lightened(0.06))
		BackdropProps.tube_h(p, fx + 2.0, y, 8.0, r + 9.0, col.darkened(0.06))
		for q in 6:
			var by: float = y - r + 6.0 + q * (r * 2.0 - 12.0) / 5.0
			p.rect(fx - 12.0, by - 2.0, 25.0, 4.0, col.lightened(0.10).darkened(0.12 * q))
	# 몸통 이음 띠와 받침
	var sx: float = x0 + rng.randf_range(90.0, 150.0)
	while sx < x1 - 60.0:
		p.rect_v(sx, y - r, 3.0, r * 2.0, _a(Color.BLACK, 0.10), _a(Color.BLACK, 0.40))
		sx += rng.randf_range(130.0, 260.0)
	for k in [0.16, 0.80]:
		var hx: float = lerpf(x0, x1, float(k))
		BackdropProps.tube_h(p, hx - r * 0.14, y, r * 0.28, r + 5.0, col.darkened(0.30))
	# 위아래로 드나드는 관
	BackdropProps.tube_v(p, x0 + r * 1.2, 104.0, y - r - 100.0, r * 0.20, col.darkened(0.10))
	BackdropProps.flange_v(p, x0 + r * 1.2, y - r - 6.0, r * 0.20, col)
	BackdropProps.tube_v(p, x1 - r * 1.0, y + r - 4.0, 600.0 - y - r, r * 0.17, col.darkened(0.34))
	BackdropProps.flange_v(p, x1 - r * 1.0, y + r + 10.0, r * 0.17, col.darkened(0.14))
	# 점검창. 안에서 물이 돈다.
	var at: Vector2 = Vector2(eye_x, y - r * 0.06)
	p.disc(at, r * 0.47, col.darkened(0.34))
	p.ring(at, r * 0.36, r * 0.45, col.lightened(0.18), 34)
	for k in 10:
		p.disc(at + Vector2.from_angle(TAU * k / 10.0 + 0.2) * r * 0.405, 2.2, col.darkened(0.45))
	p.grain = 0.0
	p.disc(at, r * 0.36, Color(0.066, 0.096, 0.092))
	p.begin_light(MeshPainter.PULSE, fmod(eye_x * 0.003, 1.0))
	p.glow(at + Vector2(0.0, r * 0.05), r * 0.36, r * 0.32, Color(0.46, 0.64, 0.58, 0.62), 1.2)
	p.glow(at, r * 1.2, r * 1.0, Color(0.46, 0.64, 0.58, 0.12), 1.6)
	p.end_light()
	p.oval(at + Vector2(-r * 0.12, -r * 0.15), r * 0.09, r * 0.05, _a(Color.WHITE, 0.22))
	p.grain = _conc(0.24)
	p.text(Vector2(lerpf(x0, x1, 0.52) if absf(lerpf(x0, x1, 0.52) - eye_x) > 90.0 else lerpf(x0, x1, 0.70), y - r * 0.40), tag, r * 0.50, col.lightened(0.20), 0.5, 2.0, 1.6, 0.5)
	p.grain = 0.0

# ── 냉각 시설 3, 배기 스택 ────────────────────────────────
# 닫힌 덕트를 지나면 하늘로 뚫린 굵은 굴뚝 밑이 나온다. 위에서 빛 한 줄기가 떨어지고 큰 날개가 천천히 돈다.
static func cooling_exhaust(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var s0: float = 1010.0   # 굴뚝 안쪽 벽
	var s1: float = 2180.0
	var mid: float = (s0 + s1) * 0.5
	var p: MeshPainter = c.layer(0.0)
	# 양옆의 낮은 방
	_ceiling(p, -260.0, s0, 118.0, PANEL, rng)
	_ceiling(p, s1, c.w + 260.0, 118.0, PANEL, rng)
	p.grain = _metal(0.14)
	BackdropProps.panel_wall(p, -260.0, 138.0, s0 + 260.0, gy - 138.0, PANEL.darkened(0.16), rng, 2)
	BackdropProps.panel_wall(p, s1, 138.0, c.w + 260.0 - s1, gy - 138.0, PANEL.darkened(0.14), rng, 2)
	# 굴뚝 안벽. 가운데가 밝고 양옆이 어두운 둥근 면에 이음매가 휘어 지나간다.
	p.grain = _conc(0.34)
	var wall: Color = Color(0.152, 0.176, 0.168)
	p.quad(Vector2(s0, -340.0), Vector2(mid - 60.0, -340.0), Vector2(mid - 60.0, gy), Vector2(s0, gy), wall.darkened(0.52), wall.lightened(0.10), wall.darkened(0.16), wall.darkened(0.70))
	p.quad(Vector2(mid - 60.0, -340.0), Vector2(s1, -340.0), Vector2(s1, gy), Vector2(mid - 60.0, gy), wall.lightened(0.10), wall.darkened(0.46), wall.darkened(0.66), wall.darkened(0.16))
	p.grain = 0.0
	for e in [[-190.0, 40.0], [-60.0, 34.0], [66.0, 28.0], [196.0, 20.0], [338.0, 12.0], [476.0, 5.0]]:
		var pts: PackedVector2Array = PackedVector2Array()
		var up: PackedVector2Array = PackedVector2Array()
		for k in 25:
			var u: float = float(k) / 24.0 * 2.0 - 1.0
			var yy: float = float(e[0]) - float(e[1]) * sqrt(maxf(0.0, 1.0 - u * u))
			pts.append(Vector2(lerpf(s0, s1, float(k) / 24.0), yy))
			up.append(Vector2(lerpf(s0, s1, float(k) / 24.0), yy + 3.0))
		p.path(pts, 3.4, Color(0, 0, 0, 0.42))
		p.path(up, 1.4, _a(FLUO, 0.07))
	_soot(p, 1230.0, 80.0, 300.0, 460.0)
	_soot(p, 1790.0, 40.0, 260.0, 500.0)
	# 굴뚝 테두리 기둥
	p.grain = _metal()
	p.rect_h(s0 - 26.0, -340.0, 40.0, gy + 340.0, STEEL.lightened(0.10), STEEL.darkened(0.46))
	p.rect_h(s1 - 14.0, -340.0, 40.0, gy + 340.0, STEEL.lightened(0.02), STEEL.darkened(0.56))
	BackdropProps.shade_below(p, s0 + 14.0, -340.0, 10.0, 10.0, 0.0)
	p.grain = 0.0
	p.rect_h(s0 + 14.0, -340.0, 60.0, gy + 340.0, Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.0))
	# 큰 배기 팬. 뒤에서 빛이 비쳐 날개가 그림자로 보인다.
	var hub: Vector2 = Vector2(1484.0, 268.0)
	p.grain = _metal(0.16)
	MachineProps.big_fan(p, hub, 164.0, Color(0.150, 0.176, 0.168), 0.10, Color(0.300, 0.336, 0.314))
	p.grain = 0.0
	p.begin_light()
	p.glow(hub, 200.0, 200.0, _a(FLUO, 0.20), 1.5)
	p.shaft(Vector2(1640.0, -330.0), PI * 0.5 + 0.03, gy + 330.0, 320.0, 640.0, _a(FLUO, 0.20), 1.4, 0.55)
	p.shaft(Vector2(1700.0, -330.0), PI * 0.5 + 0.02, gy + 330.0, 110.0, 230.0, _a(FLUO, 0.10), 1.4, 0.5)
	p.end_light()
	p.grain = _metal(0.16)
	MachineProps.big_fan(p, Vector2(1950.0, 232.0), 78.0, Color(0.128, 0.150, 0.144), 0.0, Color(0.016, 0.020, 0.019))
	# 닫힌 덕트들
	BackdropProps.duct_h(p, -260.0, 156.0, s0 + 236.0, 96.0, STEEL.darkened(0.18), 150.0)
	BackdropProps.shade_below(p, -260.0, 252.0, s0 + 236.0, 34.0, 0.45)
	BackdropProps.duct_h(p, 210.0, 278.0, 560.0, 60.0, STEEL.darkened(0.26), 118.0)
	BackdropProps.shade_below(p, 210.0, 338.0, 560.0, 26.0, 0.45)
	_damper(p, 72.0, 286.0, 104.0, 168.0)
	_damper(p, 838.0, 276.0, 122.0, 190.0)
	BackdropProps.duct_h(p, s1 + 26.0, 152.0, c.w - s1 + 240.0, 74.0, STEEL.darkened(0.18), 140.0)
	BackdropProps.shade_below(p, s1 + 26.0, 226.0, c.w - s1 + 240.0, 30.0, 0.45)
	# 밸브 배관. 레버(2560)가 여는 것이 이 줄이다.
	BackdropProps.tube_h(p, s1 + 26.0, 300.0, 640.0, 15.0, HOT.darkened(0.05))
	for fx in [2262.0, 2476.0, 2706.0]:
		BackdropProps.flange_h(p, float(fx), 300.0, 15.0, HOT.darkened(0.05))
	BackdropProps.valve(p, 2372.0, 278.0, 17.0, HOT.lightened(0.06))
	BackdropProps.valve(p, 2630.0, 280.0, 13.0, STEEL.lightened(0.04))
	p.grain = _conc(0.24)
	p.text(Vector2(2452.0, 340.0), "배기 스택", 30.0, Color(0.262, 0.300, 0.284), 0.5, 2.0, 1.2, 0.5)
	p.text(Vector2(2452.0, 380.0), "밸브 제어", 22.0, Color(0.250, 0.286, 0.270), 0.5, 1.0, 0.8, 0.45)
	p.grain = 0.0
	BackdropProps.tube_lamp(p, 330.0, 372.0, 120.0, FLUO, STEEL, gy, 0.46)
	BackdropProps.tube_lamp(p, 2584.0, 244.0, 96.0, FLUO, STEEL, gy, 0.40)
	# 바닥에서 피어 굴뚝으로 빨려 올라가는 김
	p.begin_light()
	for e in [[1240.0, 420.0, 230.0, 210.0, 0.13], [1600.0, 300.0, 270.0, 260.0, 0.15], [1900.0, 400.0, 220.0, 220.0, 0.12], [1660.0, 40.0, 340.0, 220.0, 0.12], [700.0, 470.0, 200.0, 120.0, 0.06]]:
		p.wisp(Vector2(float(e[0]), float(e[1])), float(e[2]), float(e[3]), Color(0.94, 0.95, 0.88, float(e[4])), fmod(float(e[0]) * 0.0071, 1.0))
	p.end_light()
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	_ground(t, sk, c, 0.6, 2)
	t.begin_light()
	t.glow(Vector2(mid - 10.0, gy + 5.0), 430.0, 18.0, _a(FLUO, 0.34))
	t.end_light()
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		if pos.x > s0 and pos.x < s1:
			sk.deck(t, pos.x, pos.y, w, true)
		elif pos.x > s1:
			_hang(t, pos, w, 314.0)
			sk.deck(t, pos.x, pos.y, w, false)
		else:
			_hang(t, pos, w, 338.0)
			sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 그을음. 가운데가 짙고 가장자리로 사라진다.
static func _soot(p: MeshPainter, cx: float, y: float, w: float, h: float) -> void:
	p.grain = _conc(0.44)
	p.glow(Vector2(cx, y + h * 0.5), w * 0.5, h * 0.6, Color(0.020, 0.024, 0.022, 0.42), 1.2)
	p.grain = 0.0

# 닫힌 배기 댐퍼. 비스듬한 날개가 맞물려 있다.
static func _damper(p: MeshPainter, x: float, y: float, w: float, h: float) -> void:
	p.grain = _metal(0.16)
	p.rect_v(x - 9.0, y - 9.0, w + 18.0, h + 18.0, STEEL.lightened(0.05), STEEL.darkened(0.50))
	var n: int = 5
	for k in n:
		var yy: float = y + h * k / n
		p.quad(Vector2(x, yy), Vector2(x + w, yy), Vector2(x + w, yy + h / n - 3.0), Vector2(x, yy + h / n - 3.0), PANEL.darkened(0.06), PANEL.darkened(0.16), PANEL.darkened(0.54), PANEL.darkened(0.50))
		p.rect(x, yy + h / n - 3.0, w, 3.0, Color(0.014, 0.018, 0.017))
	p.grain = 0.0

# ── 냉각 배관 구역 1, 인입 매니폴드 ──────────────────────────
# 굵은 관 하나가 오른쪽으로 가며 셋, 여섯, 여러 줄로 갈라진다. 관 사이의 벽등이 빛을 흘린다.
static func condenser_inlet(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var b: MeshPainter = c.layer(0.50, AIR, 0.20)
	var v: Vector2 = c.behind(0.50, 2070.0, 2380.0)
	var mid: float = c.par(0.50, 2225.0)
	b.rect_v(v.x, 160.0, v.y, 340.0, Color(0.026, 0.034, 0.032), Color(0.070, 0.086, 0.081))
	b.grain = _metal(0.16)
	BackdropProps.tank(b, mid - 170.0, 520.0, 330.0, 270.0, Color(0.110, 0.134, 0.128))
	b.grain = 0.0
	b.begin_light()
	b.glow(Vector2(mid + 60.0, 236.0), 260.0, 170.0, _a(FLUO, 0.30))
	b.end_light()
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, -260.0, c.w + 260.0, 96.0, PANEL, rng)
	p.grain = _metal(0.14)
	BackdropProps.panel_wall(p, -260.0, 116.0, 2330.0, gy - 116.0, PANEL.darkened(0.20), rng, 3)
	BackdropProps.panel_wall(p, 2380.0, 116.0, c.w + 260.0 - 2380.0, gy - 116.0, PANEL.darkened(0.14), rng, 3)
	p.rect_v(2070.0, 116.0, 310.0, 72.0, PANEL.darkened(0.18), PANEL.darkened(0.28))
	p.rect_v(2070.0, 478.0, 310.0, gy - 478.0, PANEL.darkened(0.30), PANEL.darkened(0.46))
	for e in [[2060.0, 180.0, 330.0, 12.0], [2060.0, 474.0, 330.0, 12.0], [2060.0, 180.0, 12.0, 306.0], [2378.0, 180.0, 12.0, 306.0]]:
		p.rect_v(float(e[0]), float(e[1]), float(e[2]), float(e[3]), STEEL.lightened(0.06), STEEL.darkened(0.45))
	# 관 사이의 벽등. 관보다 먼저 그려 뒤에서 새는 빛이 된다.
	for e in [[430.0, 196.0, 0.55], [1030.0, 252.0, 1.0], [1610.0, 254.0, 0.0], [1846.0, 300.0, 0.72], [2486.0, 246.0, 0.50]]:
		BackdropProps.caged_lamp(p, float(e[0]), float(e[1]), gy, FLUO, float(e[2]))
	# 굵은 관 하나
	p.grain = _metal(0.20)
	BackdropProps.shade_below(p, -260.0, 366.0, 900.0, 44.0, 0.42)
	BackdropProps.tube_h(p, -260.0, 304.0, 900.0, 66.0, COLD)
	for fx in [36.0, 372.0]:
		BackdropProps.flange_h(p, float(fx), 304.0, 66.0, COLD)
	# 첫 갈래. 세로 통에서 셋이 나간다.
	_header(p, 690.0, 176.0, 432.0, 50.0, COLD)
	BackdropProps.flange_h(p, 632.0, 304.0, 66.0, COLD)
	var mids: Array = [[212.0, 1236.0], [304.0, 1366.0], [398.0, 1170.0]]
	for e in mids:
		var y: float = float(e[0])
		BackdropProps.shade_below(p, 736.0, y + 28.0, float(e[1]) - 736.0, 24.0, 0.40)
		BackdropProps.tube_h(p, 736.0, y, float(e[1]) - 736.0, 31.0, COLD.darkened(0.06))
		BackdropProps.flange_h(p, 752.0, y, 31.0, COLD)
	BackdropProps.valve(p, 930.0, 262.0, 18.0, HOT.lightened(0.04))
	# 둘째 갈래. 셋이 여섯이 된다.
	var six: Array = []
	for e in mids:
		var y: float = float(e[0])
		var hx: float = float(e[1])
		for side in [-1.0, 1.0]:
			var ty: float = y + float(side) * 24.0
			var ex: float = hx + 380.0 + rng.randf_range(-40.0, 90.0)
			BackdropProps.tube_h(p, hx, ty, ex - hx, 15.0, COLD.darkened(0.10))
			six.append([ty, ex])
		_header(p, hx, y - 46.0, y + 46.0, 25.0, COLD.lightened(0.02))
	# 셋째 갈래. 가는 관들이 서로 다른 높이로 흩어져 오른쪽 끝까지 간다.
	var slot: float = 172.0
	for e in six:
		var y: float = float(e[0])
		var ex: float = float(e[1])
		for k in 2:
			_hose(p, [Vector2(ex, y), Vector2(ex + 90.0 + 24.0 * k, slot), Vector2(c.w + 260.0, slot)], 7.0, COLD.darkened(0.16 + 0.05 * k))
			slot += 21.0 + (9.0 if k == 1 else 0.0)
		_header(p, ex, y - 13.0, y + 13.0, 14.0, COLD.lightened(0.04))
	for e in [[2030.0, 166.0, 330.0, 9.0], [2402.0, 166.0, 330.0, 9.0]]:
		p.rect_h(float(e[0]), float(e[1]), float(e[3]), float(e[2]), STEEL.lightened(0.02), STEEL.darkened(0.5))
	_drip_pipes(p, c, COLD)
	p.grain = _conc(0.24)
	p.text(Vector2(250.0, 410.0), "응축 인입", 36.0, Color(0.262, 0.300, 0.288), 0.5, 2.0, 1.4, 0.5)
	p.text(Vector2(250.0, 456.0), "매니폴드", 24.0, Color(0.250, 0.286, 0.274), 0.5, 1.0, 1.0, 0.45)
	p.grain = 0.0
	p.commit(c.host, -12, "ArtWall")
	_condenser_front(c, 0.6, 2, 430.0)

# 관이 갈라지는 세로 통. 위아래가 둥글게 막혀 있다.
static func _header(p: MeshPainter, x: float, y0: float, y1: float, r: float, col: Color) -> void:
	BackdropProps.tube_v(p, x, y0, y1 - y0, r, col)
	p.rect_v(x - r, y0 - 5.0, r * 2.0, 8.0, col.lightened(0.16), col.darkened(0.30))
	p.rect_v(x - r, y1 - 3.0, r * 2.0, 8.0, col.darkened(0.16), col.darkened(0.60))

# 낙수 장치의 물이 어디서 오는지 보여 주는 세로 관. 끝(y 200)에 장치의 꼭지가 이어진다.
static func _drip_pipes(p: MeshPainter, c: RoomCtx, col: Color) -> void:
	p.grain = _metal(0.20)
	for e in c.layout.get("drips", []):
		var d: Dictionary = e
		var x: float = float(d.get("x", 0.0))
		var y: float = float(d.get("src_y", 210.0)) - 10.0
		BackdropProps.tube_v(p, x, -60.0, y + 60.0, 12.0, col.darkened(0.04))
		BackdropProps.flange_v(p, x, y - 34.0, 12.0, col)
		BackdropProps.tube_v(p, x, y - 9.0, 9.0, 15.0, col.lightened(0.04))

# 응축기 방들의 바닥과 발판. 발판은 위의 관에 매단 점검 보도다.
static func _condenser_front(c: RoomCtx, gloss: float, under: int, hang_from: float) -> void:
	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	_ground(t, sk, c, gloss, under)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		_hang(t, pos, w, minf(hang_from, pos.y - 60.0))
		sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# ── 냉각 배관 구역 2, 코일 홀 ────────────────────────────────
# 굽이치는 코일이 층층이 쌓여 있고 그 사이로 뒤의 빛이 샌다. 가운데로 갈수록 김이 서리고 바닥이 젖는다.
static func condenser_hall(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, -260.0, c.w + 260.0, 84.0, PANEL, rng)
	p.grain = _conc(0.32)
	BackdropProps.concrete_wall(p, -260.0, 104.0, c.w + 520.0, gy - 104.0, Color(0.116, 0.138, 0.130), rng)
	_soot(p, 1040.0, 130.0, 260.0, 440.0)
	_soot(p, 2090.0, 110.0, 320.0, 470.0)
	_soot(p, 2860.0, 130.0, 240.0, 430.0)
	p.grain = _metal(0.20)
	BackdropProps.tube_h(p, -260.0, 122.0, c.w + 520.0, 13.0, COLD.darkened(0.10))
	var fx: float = 60.0
	while fx < c.w:
		BackdropProps.flange_h(p, fx, 122.0, 13.0, COLD)
		fx += rng.randf_range(260.0, 520.0)
	_coil_bank(p, 250.0, 936.0, 158.0, 8, 27.0, 0.50, rng)
	_coil_bank(p, 1160.0, 1960.0, 152.0, 10, 28.0, 1.0, rng)
	_coil_bank(p, 2210.0, 2700.0, 170.0, 8, 26.0, 0.62, rng)
	_coil_bank(p, 2920.0, 3170.0, 186.0, 7, 27.0, 0.30, rng)
	_drip_pipes(p, c, COLD)
	p.begin_light()
	for e in [[760.0, 470.0, 220.0, 130.0, 0.07], [1290.0, 500.0, 260.0, 150.0, 0.13], [1700.0, 480.0, 320.0, 170.0, 0.16], [2140.0, 490.0, 260.0, 150.0, 0.11], [2620.0, 500.0, 220.0, 130.0, 0.07]]:
		p.wisp(Vector2(float(e[0]), float(e[1])), float(e[2]), float(e[3]), _a(FLUO, float(e[4])), fmod(float(e[0]) * 0.0063, 1.0))
	p.end_light()
	p.commit(c.host, -12, "ArtWall")
	_condenser_front(c, 1.0, 0, 380.0)

# 코일 뱅크. 가로관이 양 끝에서 번갈아 굽이쳐 한 줄로 이어진다. 뒤에서 새는 빛이 관을 그림자로 띄운다.
static func _coil_bank(p: MeshPainter, x0: float, x1: float, y0: float, rows: int, pitch: float, power: float, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	var h: float = float(rows) * pitch + 24.0
	p.grain = 0.0
	BackdropProps.shade_below(p, x0 - 20.0, y0 + h, w + 40.0, 50.0, 0.40)
	p.rect_v(x0, y0, w, h, Color(0.026, 0.034, 0.032), Color(0.018, 0.024, 0.023))
	p.begin_light()
	p.glow(Vector2(x0 + w * 0.46, y0 + h * 0.46), w * 0.60, h * 0.72, _a(FLUO, 0.40 * power), 1.3)
	p.end_light()
	p.grain = _metal(0.18)
	var col: Color = Color(0.134, 0.164, 0.158)
	for k in rows:
		var y: float = y0 + 22.0 + k * pitch
		BackdropProps.tube_h(p, x0 + 34.0, y, w - 68.0, 8.6, col.darkened(0.02 * k))
		if k < rows - 1:
			var side: float = 1.0 if k % 2 == 0 else -1.0
			var bx: float = x1 - 34.0 if side > 0.0 else x0 + 34.0
			var arc: Array[PackedVector2Array] = []
			for ring in 3:
				var pts: PackedVector2Array = PackedVector2Array()
				var rr: float = pitch * 0.5 + 5.8 - 5.8 * ring
				for j in 11:
					var a: float = -PI * 0.5 + PI * j / 10.0
					pts.append(Vector2(bx + side * cos(a) * rr, y + pitch * 0.5 + sin(a) * rr))
				arc.append(pts)
			p.path(arc[0], 6.4, col.darkened(0.34))
			p.path(arc[2], 6.4, col.darkened(0.44))
			p.path(arc[1], 6.4, col.lightened(0.10))
	# 받침 틀. 간격이 고르지 않다.
	var sx: float = x0 - 10.0
	p.rect_h(sx, y0 - 14.0, 20.0, h + 28.0, STEEL.lightened(0.04), STEEL.darkened(0.52))
	p.rect_h(x1 - 10.0, y0 - 14.0, 20.0, h + 28.0, STEEL, STEEL.darkened(0.56))
	var at: float = x0 + rng.randf_range(150.0, 230.0)
	while at < x1 - 110.0:
		p.rect_h(at, y0 - 6.0, 9.0, h + 12.0, STEEL.darkened(0.14), STEEL.darkened(0.58))
		at += rng.randf_range(170.0, 330.0)
	p.rect_v(x0 - 14.0, y0 - 18.0, w + 28.0, 14.0, STEEL.lightened(0.08), STEEL.darkened(0.42))
	p.rect_v(x0 - 14.0, y0 + h + 4.0, w + 28.0, 12.0, STEEL.lightened(0.02), STEEL.darkened(0.50))
	p.grain = 0.0
	# 관에 맺힌 물방울
	for k in int(w / 26.0):
		var dy: float = y0 + 22.0 + rng.randi_range(0, rows - 1) * pitch + 9.0
		var dx: float = x0 + rng.randf_range(40.0, w - 40.0)
		p.oval(Vector2(dx, dy + 1.5), 1.7, 2.6, Color(0.52, 0.62, 0.58, 0.55 + 0.3 * power))
	p.begin_light()
	for k in int(w * power / 70.0):
		p.glint(Vector2(x0 + rng.randf_range(60.0, w - 60.0), y0 + 22.0 + rng.randi_range(0, rows - 1) * pitch + 9.0), rng.randf_range(5.0, 9.0), _a(FLUO, 0.42))
	p.end_light()

# ── 냉각 배관 구역 3, 집수조 ─────────────────────────────────
# 유리벽 너머가 온통 물이다. 위에서 든 빛이 물결을 지나 천장과 벽에 어른거린다. 넘친 물은 오른쪽 턱으로 떨어진다.
static func condenser_basin(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var x0: float = 770.0
	var x1: float = 2050.0
	var top: float = 210.0     # 수면
	var low: float = 520.0
	var b: MeshPainter = c.layer(0.30)
	var v: Vector2 = c.behind(0.30, x0, x1)
	b.rect_v(v.x, 120.0, v.y, top - 116.0, Color(0.046, 0.058, 0.055), Color(0.096, 0.116, 0.108))
	b.rect_v(v.x, top, v.y, low - top + 20.0, Color(0.112, 0.156, 0.146), Color(0.026, 0.038, 0.037))
	# 물속 배관
	b.grain = _metal(0.10)
	for e in [[0.10, 22.0], [0.27, 12.0], [0.33, 9.0], [0.58, 26.0], [0.80, 14.0]]:
		BackdropProps.tube_v(b, v.x + v.y * float(e[0]), top + 6.0, low - top + 10.0, float(e[1]), Color(0.066, 0.094, 0.090))
	BackdropProps.tube_h(b, v.x, 398.0, v.y, 24.0, Color(0.060, 0.086, 0.082))
	BackdropProps.tube_h(b, v.x, 462.0, v.y, 12.0, Color(0.050, 0.072, 0.069))
	b.grain = 0.0
	b.begin_light()
	for k in 7:
		var sx: float = v.x + v.y * (0.06 + 0.14 * k) + rng.randf_range(-30.0, 30.0)
		b.shaft(Vector2(sx, top), PI * 0.5 + rng.randf_range(-0.16, 0.10), low - top, 26.0, 130.0, Color(0.66, 0.86, 0.78, rng.randf_range(0.10, 0.24)), 1.4, 0.9)
	b.glow(Vector2(c.par(0.30, 1330.0), top + 20.0), 520.0, 150.0, Color(0.66, 0.86, 0.78, 0.24), 1.4)
	b.end_light()
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, -260.0, c.w + 260.0, 92.0, PANEL, rng)
	p.grain = _conc(0.30)
	var wall: Color = Color(0.128, 0.152, 0.143)
	BackdropProps.concrete_wall(p, -260.0, 112.0, x0 + 260.0, gy - 112.0, wall, rng)
	BackdropProps.concrete_wall(p, x1, 112.0, c.w + 260.0 - x1, gy - 112.0, wall, rng)
	p.rect_v(x0, 112.0, x1 - x0, 40.0, wall.darkened(0.10), wall.darkened(0.30))
	p.rect_v(x0, low, x1 - x0, gy - low, wall.darkened(0.22), wall.darkened(0.46))
	p.grain = 0.0
	# 수면과 유리
	p.rect(x0, top - 1.0, x1 - x0, 2.0, Color(0.34, 0.42, 0.39, 0.55))
	p.rect_v(x0, 152.0, x1 - x0, low - 152.0, Color(0.70, 0.86, 0.80, 0.030), Color(0.70, 0.86, 0.80, 0.0))
	p.begin_light()
	for k in 5:
		var gx: float = x0 + 90.0 + k * 262.0 + rng.randf_range(-60.0, 60.0)
		p.poly(PackedVector2Array([Vector2(gx, 152.0), Vector2(gx + rng.randf_range(26.0, 70.0), 152.0), Vector2(gx - 60.0, low), Vector2(gx - 110.0, low)]), _a(FLUO, 0.020), 2.0)
	p.end_light()
	# 유리벽 틀
	p.grain = _metal()
	for e in [[x0 - 14.0, 26.0], [1016.0, 14.0], [1472.0, 22.0], [1786.0, 14.0], [x1 - 12.0, 26.0]]:
		p.rect_h(float(e[0]), 142.0, float(e[1]), low - 130.0, STEEL.lightened(0.06), STEEL.darkened(0.50))
	p.rect_v(x0 - 14.0, 140.0, x1 - x0 + 28.0, 15.0, STEEL.lightened(0.10), STEEL.darkened(0.42))
	p.rect_v(x0 - 14.0, low - 4.0, x1 - x0 + 28.0, 18.0, STEEL.lightened(0.06), STEEL.darkened(0.46))
	for k in 22:
		p.disc(Vector2(x0 + 24.0 + k * 58.6, low + 5.0), 2.2, STEEL.lightened(0.18))
	# 넘침 턱과 떨어지는 물
	p.rect_v(x1 + 14.0, top - 14.0, 74.0, 16.0, wall.lightened(0.14), wall.darkened(0.30))
	Waterworks._streak(p, x1 + 58.0, top - 4.0, 74.0, gy - top + 4.0, Color(0.300, 0.370, 0.344, 0.56))
	Waterworks._streak(p, x1 + 50.0, top - 4.0, 26.0, gy - top - 40.0, Color(0.470, 0.560, 0.524, 0.44))
	p.begin_light()
	p.wisp(Vector2(x1 + 60.0, gy - 40.0), 130.0, 80.0, _a(FLUO, 0.17), 0.4)
	p.end_light()
	# 배수 밸브 줄. 레버(2380)가 여는 것이 이 관이다.
	p.grain = _metal(0.20)
	BackdropProps.tube_h(p, 2190.0, 296.0, c.w - 1930.0, 22.0, COLD)
	for fx in [2236.0, 2470.0, 2816.0]:
		BackdropProps.flange_h(p, float(fx), 296.0, 22.0, COLD)
	BackdropProps.valve(p, 2330.0, 262.0, 21.0, HOT.lightened(0.06))
	BackdropProps.tube_h(p, -260.0, 236.0, 900.0, 15.0, COLD.darkened(0.08))
	BackdropProps.elbow(p, Vector2(640.0, 236.0), 15.0, 26.0, 1.0, 1.0, COLD.darkened(0.08))
	BackdropProps.tube_v(p, 666.0, 262.0, gy - 262.0, 15.0, COLD.darkened(0.16))
	_drip_pipes(p, c, COLD)
	p.grain = _conc(0.24)
	p.text(Vector2(356.0, 296.0), "집수조", 42.0, Color(0.270, 0.310, 0.294), 0.5, 3.0, 1.6, 0.5)
	p.text(Vector2(356.0, 350.0), "배수 밸브", 25.0, Color(0.258, 0.296, 0.280), 0.5, 1.0, 1.0, 0.45)
	p.grain = 0.0
	_caustics(p, 300.0, 2500.0, 118.0, 200.0, rng)
	BackdropProps.tube_lamp(p, 118.0, 190.0, 116.0, FLUO, STEEL, gy, 0.36)
	BackdropProps.tube_lamp(p, 2790.0, 214.0, 104.0, FLUO, STEEL, gy, 0.42)
	p.commit(c.host, -12, "ArtWall")
	_condenser_front(c, 1.0, 3, 340.0)

# 물결을 지난 빛. 그물처럼 얽힌 가는 선이 느리게 밝아졌다 어두워진다.
static func _caustics(p: MeshPainter, x0: float, x1: float, y0: float, y1: float, rng: RandomNumberGenerator) -> void:
	for k in 26:
		var x: float = rng.randf_range(x0, x1)
		var near: float = 1.0 - clampf(absf(x - 1410.0) / 1200.0, 0.0, 0.9)
		p.begin_light(MeshPainter.PULSE, rng.randf())
		var pts: PackedVector2Array = PackedVector2Array()
		var y: float = rng.randf_range(y0, y1)
		var amp: float = rng.randf_range(5.0, 13.0)
		var ph: float = rng.randf() * TAU
		for j in 15:
			pts.append(Vector2(x + j * 15.0, y + sin(ph + j * 0.9) * amp + sin(ph * 2.0 + j * 0.37) * amp * 0.7))
		p.path(pts, rng.randf_range(1.6, 3.4), Color(0.66, 0.86, 0.78, 0.13 * near))
		p.end_light()
