class_name Sealed
extends RefCounted

# 닫힌 곳. 격리 병동, 블랙아웃 런, 실험 구역(막2 색: 녹회와 형광 백).
# 무너지는 터널와 저지선은 막4 색이라 LastLine.gd 에 있다.

const FLUO: Color = Color(0.863, 0.922, 0.867)
const AIR: Color = Color(0.086, 0.118, 0.106)
const STEEL: Color = Color(0.186, 0.216, 0.206)
const PANEL: Color = Color(0.146, 0.172, 0.162)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_ward:0":
			ward(c)
		"route_blackout:0":
			blackout(c)
		"route_testing_grounds:0":
			test_bays(c)
		_:
			return LastLine.build(c)
	return true

static func _skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.296, 0.322, 0.304), Color(0.136, 0.152, 0.143), Color(0.92, 0.98, 0.93), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.20))

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

static func _ceiling(p: MeshPainter, c: RoomCtx, y: float) -> void:
	p.rect_v(-260.0, -400.0, c.w + 520.0, y + 400.0, Color(0.028, 0.034, 0.032), Color(0.064, 0.076, 0.071))
	p.rect_v(-260.0, y, c.w + 520.0, 13.0, STEEL.darkened(0.10), STEEL.darkened(0.54))

static func _front(c: RoomCtx, hang_y: float, gloss: float, under: int) -> void:
	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	Cooling._ground(t, sk, c, gloss, under)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		t.grain = _metal()
		for k in [0.10, 0.90]:
			var x: float = pos.x - w * 0.5 + w * float(k) - 2.0
			if pos.y > c.gy - 130.0:
				t.rect_h(x, pos.y + 12.0, 6.0, c.gy - pos.y - 12.0, STEEL.darkened(0.30), STEEL.darkened(0.60))
			elif pos.y > hang_y + 30.0:
				t.rect_h(x, hang_y, 4.0, pos.y - 10.0 - hang_y, STEEL.darkened(0.18), STEEL.darkened(0.56))
		sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 방 하나를 들여다보는 창틀
static func _frame(p: MeshPainter, x: float, y: float, w: float, h: float) -> void:
	p.grain = _metal()
	p.rect_v(x - 12.0, y - 12.0, w + 24.0, 13.0, STEEL.lightened(0.10), STEEL.darkened(0.42))
	p.rect_v(x - 12.0, y + h - 1.0, w + 24.0, 15.0, STEEL.lightened(0.05), STEEL.darkened(0.44))
	p.rect_h(x - 12.0, y, 13.0, h, STEEL.lightened(0.04), STEEL.darkened(0.46))
	p.rect_h(x + w - 1.0, y, 13.0, h, STEEL.darkened(0.04), STEEL.darkened(0.52))
	p.grain = 0.0

# 벽 한 줄을 창 자리만 남기고 채운다. holes = [[x0, x1, y0, y1], ...]
static func _wall(p: MeshPainter, x0: float, x1: float, top: float, gy: float, holes: Array, col: Color, rng: RandomNumberGenerator) -> void:
	var x: float = x0
	for h in holes:
		BackdropProps.panel_wall(p, x, top, float(h[0]) - x, gy - top, col, rng, 3)
		BackdropProps.panel_wall(p, float(h[0]), top, float(h[1]) - float(h[0]), float(h[2]) - top, col, rng, 1)
		if float(h[3]) < gy - 4.0:
			BackdropProps.panel_wall(p, float(h[0]), float(h[3]), float(h[1]) - float(h[0]), gy - float(h[3]), col.darkened(0.12), rng, 1)
		x = float(h[1])
	BackdropProps.panel_wall(p, x, top, x1 - x, gy - top, col, rng, 3)

# ── 격리 병동 ─────────────────────────────────────────────
# 왼쪽 접수대는 정돈돼 있다. 오른쪽으로 갈수록 봉인 띠와 명판을 뗀 자국이 늘고, 켜진 방은 하나뿐이다.
static func ward(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var wins: Array = [[640.0, 900.0, 470.0, 560.0], [1130.0, 1470.0, 236.0, 400.0], [1700.0, 1880.0, 236.0, 400.0], [2250.0, 2600.0, 236.0, 400.0], [2960.0, 3130.0, 236.0, 400.0], [3420.0, 3820.0, 220.0, 420.0]]
	wins.pop_front()
	var b: MeshPainter = c.layer(0.26, AIR, 0.10)
	for i in wins.size():
		_sickroom(b, c, float(wins[i][0]), float(wins[i][1]), 1.0 if i == 4 else 0.0, rng)
	b.commit(c.host, -20, "ArtFar")
	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, c, 96.0)
	p.grain = _metal(0.10)
	_wall(p, -260.0, c.w + 260.0, 108.0, gy, wins, PANEL, rng)
	p.grain = 0.0
	# 허리 높이의 안내 띠와 손잡이 레일. 손잡이는 군데군데 떨어져 나갔다.
	p.rect_v(-260.0, 446.0, c.w + 520.0, 16.0, Color(0.190, 0.214, 0.200), Color(0.120, 0.138, 0.129))
	var hx: float = -200.0
	while hx < c.w + 200.0:
		var hw: float = rng.randf_range(170.0, 420.0)
		if rng.randf() < 0.80 - 0.34 * clampf(hx / c.w, 0.0, 1.0):
			BackdropProps.tube_h(p, hx, 487.0, hw, 5.0, STEEL.darkened(0.04))
			for q in [hx + 14.0, hx + hw - 20.0]:
				p.rect(float(q), 487.0, 6.0, 14.0, STEEL.darkened(0.34))
		hx += hw + rng.randf_range(20.0, 60.0)
	for i in wins.size():
		var e: Array = wins[i]
		_frame(p, float(e[0]), float(e[2]), float(e[1]) - float(e[0]), float(e[3]) - float(e[2]))
		p.begin_light()
		p.poly(PackedVector2Array([Vector2(float(e[0]) + 40.0, float(e[2])), Vector2(float(e[0]) + 84.0, float(e[2])), Vector2(float(e[0]) + 30.0, float(e[3])), Vector2(float(e[0]), float(e[3])), Vector2(float(e[0]), float(e[2]) + 90.0)]), _a(FLUO, 0.030), 2.0)
		p.end_light()
	# 켜진 방 하나. 창과 열린 문에서 빛이 샌다.
	p.begin_light()
	p.glow(Vector2(3620.0, 330.0), 420.0, 260.0, _a(FLUO, 0.30), 1.3)
	p.quad(Vector2(3430.0, 436.0), Vector2(3810.0, 436.0), Vector2(3930.0, gy), Vector2(3310.0, gy), _a(FLUO, 0.05), _a(FLUO, 0.05), _a(FLUO, 0.20), _a(FLUO, 0.20))
	p.glow(Vector2(3620.0, gy - 4.0), 460.0, 26.0, _a(FLUO, 0.36))
	p.end_light()
	_reception(p, 110.0, gy, rng)
	for e in [[560.0, 0], [980.0, 0], [1560.0, 1], [2720.0, 2], [3240.0, 3], [3960.0, 3]]:
		_ward_door(p, float(e[0]), gy, int(e[1]), rng)
	for e in [[1160.0, 0.0], [2330.0, 1.0], [3480.0, 2.0]]:
		_capsule(p, float(e[0]), gy, float(e[1]), rng)
	for e in [[330.0, 110.0, 0.42], [1010.0, 96.0, 0.0], [2050.0, 110.0, 0.0], [2800.0, 96.0, 0.20]]:
		if float(e[2]) > 0.0:
			BackdropProps.tube_lamp(p, float(e[0]), 112.0, float(e[1]), FLUO, STEEL, gy, float(e[2]), 0.0, -1.0 if float(e[2]) > 0.3 else 0.6)
		else:
			p.rect_v(float(e[0]) - 7.0, 103.0, float(e[1]) + 14.0, 11.0, STEEL.darkened(0.12), STEEL.darkened(0.62))
			p.rect_v(float(e[0]), 114.0, float(e[1]), 5.0, Color(0.130, 0.146, 0.138), Color(0.080, 0.092, 0.086))
	p.commit(c.host, -12, "ArtWall")
	_front(c, 108.0, 1.0, 0)

# 관찰창 너머의 병실. 침대와 커튼 레일이 있고 사람은 없다.
static func _sickroom(b: MeshPainter, c: RoomCtx, x0: float, x1: float, power: float, rng: RandomNumberGenerator) -> void:
	var v: Vector2 = c.behind(0.26, x0, x1)
	var hi: Color = Color(0.110, 0.130, 0.121) if power <= 0.0 else Color(0.238, 0.266, 0.249)
	b.rect_v(v.x, 210.0, v.y, 150.0, hi.darkened(0.10), hi)
	b.rect_v(v.x, 360.0, v.y, 70.0, hi.darkened(0.36), hi.darkened(0.56))
	var mid: float = c.par(0.26, (x0 + x1) * 0.5)
	var dk: Color = hi.darkened(0.62)
	# 커튼 레일과 반쯤 걷힌 커튼
	b.rect(v.x, 246.0, v.y, 3.0, dk)
	for k in 7:
		var cx: float = mid - 150.0 + k * 12.0 + rng.randf_range(-2.0, 2.0)
		b.rect_v(cx, 249.0, 10.0, 118.0 + 4.0 * sin(k * 1.7), hi.darkened(0.12 + 0.12 * (k % 2)), hi.darkened(0.34))
	# 침대
	b.rect_v(mid - 34.0, 352.0, 132.0, 15.0, hi.lightened(0.10), hi.darkened(0.30))
	b.poly(PackedVector2Array([Vector2(mid + 62.0, 352.0), Vector2(mid + 98.0, 322.0), Vector2(mid + 104.0, 330.0), Vector2(mid + 78.0, 354.0)]), hi.darkened(0.06), 1.0)
	b.rect(mid - 38.0, 338.0, 5.0, 58.0, dk)
	b.rect(mid + 98.0, 326.0, 5.0, 70.0, dk)
	b.rect(mid - 34.0, 367.0, 132.0, 4.0, dk)
	# 수액 걸이
	b.rect(mid + 122.0, 276.0, 3.0, 120.0, dk)
	b.rect(mid + 112.0, 276.0, 22.0, 3.0, dk)
	b.rect(mid + 114.0, 280.0, 8.0, 18.0, hi.darkened(0.20))
	if power > 0.0:
		b.begin_light()
		b.oval(Vector2(mid + 10.0, 226.0), 58.0, 9.0, _a(FLUO, 0.95))
		b.glow(Vector2(mid + 10.0, 240.0), 240.0, 120.0, _a(FLUO, 0.40), 1.3)
		b.end_light()

# 접수대. 이 방에서 유일하게 정돈된 자리다.
static func _reception(p: MeshPainter, x: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.12)
	p.rect_v(x, gy - 84.0, 300.0, 84.0, STEEL.darkened(0.10), STEEL.darkened(0.48))
	p.rect_v(x - 12.0, gy - 94.0, 324.0, 12.0, STEEL.lightened(0.14), STEEL.darkened(0.34))
	p.grain = 0.0
	for k in 3:
		p.rect(x + 74.0 + 78.0 * k, gy - 76.0, 1.8, 70.0, Color(0, 0, 0, 0.34))
	p.rect_v(x + 30.0, gy - 142.0, 62.0, 44.0, STEEL.darkened(0.44), STEEL.darkened(0.70))
	p.rect_v(x + 56.0, gy - 100.0, 10.0, 8.0, STEEL.darkened(0.30), STEEL.darkened(0.60))
	p.rect_v(x + 150.0, gy - 106.0, 92.0, 12.0, Color(0.210, 0.236, 0.220), Color(0.150, 0.170, 0.158))
	p.rect_v(x + 158.0, gy - 113.0, 70.0, 8.0, Color(0.236, 0.262, 0.246), Color(0.170, 0.192, 0.179))
	# 뒤쪽 서류 칸
	p.rect_v(x + 8.0, 214.0, 284.0, 150.0, Color(0.062, 0.074, 0.069), Color(0.082, 0.097, 0.091))
	for r in 3:
		var q: float = x + 16.0
		while q < x + 280.0:
			var w: float = rng.randf_range(7.0, 18.0)
			p.rect_v(q, 222.0 + 48.0 * r + rng.randf_range(0.0, 8.0), w - 2.0, 34.0 - rng.randf_range(0.0, 6.0), STEEL.lightened(rng.randf_range(-0.0, 0.10)).darkened(rng.randf_range(0.1, 0.4)), STEEL.darkened(0.5))
			q += w
		p.rect_v(x + 8.0, 258.0 + 48.0 * r, 284.0, 5.0, STEEL, STEEL.darkened(0.44))

# 병실 문. seal 이 클수록 봉인이 두껍고, 명판을 뗀 자국이 남아 있다.
static func _ward_door(p: MeshPainter, x: float, gy: float, seal: int, rng: RandomNumberGenerator) -> void:
	BackdropProps.door_steel(p, x, gy, 92.0, 172.0, STEEL.darkened(0.10))
	p.rect_v(x + 24.0, gy - 146.0, 44.0, 42.0, Color(0.034, 0.041, 0.038), Color(0.060, 0.071, 0.066))
	# 명판 자리. 봉인된 방은 명판이 없고 나사 구멍만 있다.
	if seal == 0:
		p.rect_v(x + 20.0, gy - 206.0, 52.0, 16.0, Color(0.230, 0.254, 0.238), Color(0.156, 0.174, 0.163))
	else:
		p.rect(x + 20.0, gy - 206.0, 52.0, 16.0, Color(0.186, 0.210, 0.198, 0.8))
		for q in [x + 24.0, x + 67.0]:
			p.disc(Vector2(float(q), gy - 198.0), 1.8, Color(0.020, 0.025, 0.023))
	for k in seal:
		var y: float = gy - 128.0 + 34.0 * k + rng.randf_range(-6.0, 6.0)
		var tilt: float = rng.randf_range(-16.0, 16.0)
		p.quad(Vector2(x - 12.0, y - tilt), Vector2(x + 104.0, y + tilt), Vector2(x + 104.0, y + tilt + 12.0), Vector2(x - 12.0, y - tilt + 12.0), Color(0.330, 0.350, 0.324), Color(0.300, 0.318, 0.295), Color(0.220, 0.234, 0.217), Color(0.236, 0.250, 0.232))
		for m in 6:
			var u: float = (m + 0.3) / 6.0
			var at: Vector2 = Vector2(x - 12.0 + 116.0 * u, y + tilt * (2.0 * u - 1.0))
			p.quad(at, at + Vector2(8.0, 0.0), at + Vector2(2.0, 12.0), at + Vector2(-6.0, 12.0), Color(0.110, 0.120, 0.111), Color(0.110, 0.120, 0.111), Color(0.090, 0.098, 0.091), Color(0.090, 0.098, 0.091))

# 누운 원통형 유리 격리 캡슐. kind 0 닫힘, 1 뚜껑이 열린 것, 2 켜진 방 앞의 것
static func _capsule(p: MeshPainter, x: float, gy: float, kind: float, rng: RandomNumberGenerator) -> void:
	var w: float = 246.0
	var cy: float = gy - 66.0
	var r: float = 34.0
	BackdropProps.shade_below(p, x - 12.0, gy - 6.0, w + 24.0, 12.0, 0.5)
	p.grain = _metal(0.14)
	p.rect_v(x + 22.0, gy - 26.0, w - 44.0, 26.0, STEEL.darkened(0.24), STEEL.darkened(0.60))
	for q in [x + 32.0, x + w - 58.0]:
		p.rect_v(float(q), gy - 40.0, 26.0, 18.0, STEEL.darkened(0.06), STEEL.darkened(0.50))
	p.grain = 0.0
	# 안쪽 침상
	p.rect_v(x + 24.0, cy - r, w - 48.0, r * 2.0, Color(0.058, 0.070, 0.065), Color(0.088, 0.104, 0.097))
	p.rect_v(x + 34.0, cy + 10.0, w - 68.0, 12.0, Color(0.236, 0.262, 0.246), Color(0.130, 0.146, 0.137))
	p.rect_v(x + 36.0, cy + 1.0, 36.0, 10.0, Color(0.260, 0.288, 0.270), Color(0.170, 0.190, 0.178))
	# 유리
	p.rect_v(x + 24.0, cy - r, w - 48.0, 16.0, _a(FLUO, 0.20), _a(FLUO, 0.03))
	p.rect_v(x + 24.0, cy + r - 14.0, w - 48.0, 14.0, _a(FLUO, 0.02), _a(FLUO, 0.10))
	p.begin_light()
	p.rect(x + 30.0, cy - r + 6.0, w - 60.0, 2.4, _a(FLUO, 0.40 + 0.20 * float(kind == 2.0)))
	p.end_light()
	# 양 끝 금속 마개와 띠
	for e in [[x, -1.0], [x + w - 26.0, 1.0]]:
		p.rect_v(float(e[0]), cy - r - 4.0, 26.0, r * 2.0 + 8.0, STEEL.lightened(0.14), STEEL.darkened(0.46))
		BackdropProps.dome_h(p, float(e[0]) + (0.0 if float(e[1]) < 0.0 else 26.0), cy, r + 4.0, 15.0, float(e[1]), STEEL.lightened(0.02))
	p.rect_v(x + w * 0.46, cy - r - 2.0, 9.0, r * 2.0 + 4.0, STEEL.lightened(0.06), STEEL.darkened(0.46))
	if kind == 1.0:
		p.push(Vector2(x + 26.0, cy - r), Vector2.ONE, -0.46)
		p.rect_v(0.0, -13.0, w - 60.0, 13.0, _a(FLUO, 0.24), _a(FLUO, 0.08))
		p.rect(0.0, -15.0, w - 60.0, 3.0, STEEL.lightened(0.10))
		p.pop()
	for k in 3:
		p.path(PackedVector2Array([Vector2(x + 40.0 + 9.0 * k, gy - 22.0), Vector2(x + 14.0 - 6.0 * k, gy - 12.0), Vector2(x - 26.0 - 9.0 * k, gy - 5.0)]), 4.0, Color(0.050, 0.060, 0.056))
	p.rect(x + w - 18.0, cy - 4.0, 10.0, 6.0, Color(0.020, 0.025, 0.023))
	rng.randf()

# ── 블랙아웃 런 ───────────────────────────────────────────
# 전기가 나간 구역. 왼쪽에 꺼져 가는 비상등이 있고, 가운데는 어둡고, 끝에서 전력이 산 구역의 빛이 문틈으로 샌다.
static func blackout(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var wins: Array = [[1180.0, 1330.0, 210.0, 330.0], [2060.0, 2290.0, 196.0, 330.0]]
	# 창 너머, 불이 켜진 다른 구역
	var b: MeshPainter = c.layer(0.40, AIR, 0.20)
	for e in wins:
		var v: Vector2 = c.behind(0.40, float(e[0]), float(e[1]))
		b.rect_v(v.x, 180.0, v.y, 170.0, Color(0.060, 0.072, 0.067), Color(0.096, 0.114, 0.106))
		var lx: float = c.par(0.40, (float(e[0]) + float(e[1])) * 0.5)
		for k in 3:
			b.rect_v(lx - 88.0 + 66.0 * k, 246.0 + 9.0 * (k % 2), 48.0, 100.0, Color(0.110, 0.128, 0.120), Color(0.070, 0.082, 0.077))
		b.begin_light()
		for k in 3:
			b.rect(lx - 80.0 + 66.0 * k, 258.0 + 9.0 * (k % 2), 30.0, 15.0, _a(FLUO, 0.60))
		b.glow(Vector2(lx, 268.0), 170.0, 90.0, _a(FLUO, 0.36))
		b.end_light()
	b.commit(c.host, -20, "ArtFar")
	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, c, 92.0)
	p.grain = _metal(0.12)
	_wall(p, -260.0, c.w + 260.0, 104.0, gy, wins, PANEL.darkened(0.10), rng)
	p.grain = 0.0
	for e in wins:
		_frame(p, float(e[0]), float(e[2]), float(e[1]) - float(e[0]), float(e[3]) - float(e[2]))
	_stuck_lift(p, 300.0, gy, rng)
	# 꺼진 장비 캐비닛 열
	for e in [[600.0, 3, 108.0], [1010.0, 4, 126.0], [1500.0, 5, 118.0], [1880.0, 3, 130.0], [2150.0, 4, 112.0]]:
		var n: int = int(e[1])
		for k in n:
			var cx: float = float(e[0]) + 62.0 * k
			var ch: float = float(e[2]) + 26.0
			p.rect_v(cx, gy - ch, 58.0, ch, STEEL.darkened(0.26), STEEL.darkened(0.62))
			p.rect(cx, gy - ch, 58.0, 2.4, STEEL.darkened(0.04))
			p.rect_v(cx + 9.0, gy - ch + 14.0, 40.0, 24.0, Color(0.026, 0.032, 0.030), Color(0.042, 0.051, 0.047))
			for q in 4:
				p.rect(cx + 12.0, gy - ch + 52.0 + 11.0 * q, 34.0, 3.0, Color(0.020, 0.025, 0.023))
	BackdropProps.duct_h(p, 520.0, 128.0, 1500.0, 40.0, STEEL.darkened(0.26), 170.0)
	# 배터리 비상등 하나
	p.rect_v(176.0, 214.0, 78.0, 34.0, STEEL.lightened(0.04), STEEL.darkened(0.44))
	for q in [196.0, 234.0]:
		p.disc(Vector2(float(q), 254.0), 13.0, STEEL.darkened(0.30))
	p.begin_light(MeshPainter.FAULTY, 0.4)
	for q in [196.0, 234.0]:
		p.disc(Vector2(float(q), 254.0), 9.0, _a(FLUO, 0.80))
		p.shaft(Vector2(float(q), 254.0), PI * 0.5 + (0.30 if float(q) < 215.0 else -0.30), 380.0, 18.0, 210.0, _a(FLUO, 0.17), 1.3, 1.2)
	p.glow(Vector2(215.0, 258.0), 150.0, 110.0, _a(FLUO, 0.30))
	p.end_light()
	# 끝의 문틈. 전력이 살아 있는 구역이다.
	p.grain = _metal(0.16)
	p.rect_v(2470.0, 250.0, 64.0, gy - 250.0, STEEL.darkened(0.04), STEEL.darkened(0.50))
	p.rect_v(2560.0, 250.0, 200.0, gy - 250.0, STEEL.darkened(0.12), STEEL.darkened(0.54))
	p.grain = 0.0
	p.begin_light()
	p.rect_v(2534.0, 250.0, 26.0, gy - 250.0, _a(FLUO, 0.66), _a(FLUO, 0.88))
	p.glow(Vector2(2547.0, 440.0), 190.0, 260.0, _a(FLUO, 0.34))
	p.quad(Vector2(2534.0, 540.0), Vector2(2560.0, 540.0), Vector2(2470.0, gy), Vector2(2230.0, gy), _a(FLUO, 0.10), _a(FLUO, 0.10), _a(FLUO, 0.30), _a(FLUO, 0.04))
	p.end_light()
	p.commit(c.host, -12, "ArtWall")
	_front(c, 330.0, 0.7, 0)

# 문이 반쯤 열린 채 멈춘 승강기. 칸이 층과 어긋나 있다.
static func _stuck_lift(p: MeshPainter, x: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.16)
	p.rect_v(x - 22.0, 278.0, 246.0, gy - 278.0, STEEL.lightened(0.02), STEEL.darkened(0.46))
	p.grain = 0.0
	p.rect_v(x, 300.0, 202.0, gy - 300.0, Color(0.014, 0.018, 0.016), Color(0.028, 0.034, 0.032))
	# 층보다 높이 걸린 칸
	p.rect_v(x + 8.0, 300.0, 186.0, 214.0, Color(0.090, 0.106, 0.099), Color(0.126, 0.146, 0.137))
	p.rect_v(x + 8.0, 508.0, 186.0, 12.0, STEEL.lightened(0.04), STEEL.darkened(0.44))
	for k in 4:
		p.path(PackedVector2Array([Vector2(x + 40.0 + 34.0 * k, 520.0), Vector2(x + 48.0 + 30.0 * k, 552.0), Vector2(x + 36.0 + 36.0 * k, gy)]), 4.0, Color(0.050, 0.060, 0.056))
	p.grain = _metal(0.14)
	p.rect_h(x, 300.0, 54.0, gy - 300.0, STEEL.darkened(0.06), STEEL.darkened(0.44))
	p.rect_h(x + 136.0, 300.0, 66.0, gy - 300.0, STEEL.darkened(0.14), STEEL.darkened(0.50))
	p.grain = 0.0
	p.rect(x + 212.0, 420.0, 12.0, 42.0, Color(0.040, 0.048, 0.045))
	rng.randf()

# ── 실험 구역 ─────────────────────────────────────────────
# 관측창은 검게 칠해 지웠다. 덜 지워진 창 하나로 실험대가 보인다. 베이 번호가 오를수록 봉인이 두꺼워지고 마지막 베이만 열려 있다.
static func test_bays(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var open_win: Array = [1690.0, 1900.0, 210.0, 372.0]
	var last: Array = [2990.0, 3170.0, 300.0, gy]
	var b: MeshPainter = c.layer(0.24, AIR, 0.08)
	var v: Vector2 = c.behind(0.24, float(open_win[0]), float(open_win[1]))
	b.rect_v(v.x, 190.0, v.y, 200.0, Color(0.128, 0.148, 0.138), Color(0.074, 0.088, 0.082))
	_test_table(b, c.par(0.24, 1795.0), 352.0, rng)
	v = c.behind(0.24, float(last[0]), float(last[1]))
	b.rect_v(v.x, 280.0, v.y, 330.0, Color(0.226, 0.252, 0.236), Color(0.142, 0.162, 0.151))
	var lx: float = c.par(0.24, 3080.0)
	b.begin_light()
	b.rect(lx - 60.0, 306.0, 120.0, 6.0, _a(FLUO, 0.95))
	b.glow(Vector2(lx, 350.0), 190.0, 160.0, _a(FLUO, 0.40), 1.2)
	b.end_light()
	b.rect_v(lx - 24.0, 470.0, 76.0, 130.0, Color(0.120, 0.138, 0.129), Color(0.080, 0.092, 0.086))
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, c, 100.0)
	p.grain = _metal(0.12)
	_wall(p, -260.0, c.w + 260.0, 112.0, gy, [open_win, last], PANEL.darkened(0.04), rng)
	p.grain = 0.0
	# 베이: 문 자리, 지운 창 자리, 봉인 두께, 문틈 빛
	var bays: Array = [[250.0, 420.0, 230.0, 0, 0.55], [860.0, 1040.0, 260.0, 1, 0.0], [1470.0, 1690.0, 210.0, 2, 0.32], [2090.0, 2260.0, 290.0, 3, 0.0], [2650.0, 0.0, 0.0, 4, 0.20]]
	for i in bays.size():
		var e: Array = bays[i]
		_bay_door(p, float(e[0]), gy, int(e[3]), float(e[4]), i + 1)
		if float(e[1]) > 0.0 and i != 2:
			_blacked_window(p, float(e[1]), 210.0, float(e[2]), 162.0, rng)
	_frame(p, float(open_win[0]), float(open_win[2]), 210.0, 162.0)
	_smear(p, float(open_win[0]), float(open_win[2]), 210.0, 162.0, rng, 9)
	p.begin_light()
	p.glow(Vector2(1795.0, 300.0), 240.0, 160.0, _a(FLUO, 0.17))
	p.end_light()
	# 열린 마지막 베이
	_frame(p, float(last[0]), float(last[2]), 180.0, gy - float(last[2]) + 20.0)
	p.grain = _metal(0.16)
	p.rect_h(2918.0, 300.0, 62.0, gy - 300.0, STEEL.lightened(0.06), STEEL.darkened(0.44))
	p.grain = 0.0
	for k in 4:
		p.rect_v(2926.0, 326.0 + 66.0 * k, 46.0, 50.0, STEEL.darkened(0.10), STEEL.darkened(0.40))
	p.begin_light()
	p.quad(Vector2(2990.0, 470.0), Vector2(3170.0, 470.0), Vector2(3150.0, gy), Vector2(2680.0, gy), _a(FLUO, 0.03), _a(FLUO, 0.03), _a(FLUO, 0.26), _a(FLUO, 0.05))
	p.glow(Vector2(3060.0, gy - 4.0), 330.0, 24.0, _a(FLUO, 0.40))
	p.glow(Vector2(3080.0, 430.0), 260.0, 230.0, _a(FLUO, 0.26))
	p.end_light()
	BackdropProps.tube_h(p, -260.0, 150.0, c.w + 520.0, 11.0, STEEL.darkened(0.18))
	BackdropProps.tube_h(p, -260.0, 178.0, 2100.0, 7.0, STEEL.darkened(0.24))
	for e in [[640.0, 0], [1250.0, 1], [1420.0, 0], [2010.0, 1], [2560.0, 0]]:
		BackdropProps.tube_v(p, float(e[0]), 150.0, 60.0 + 90.0 * float(e[1]), 7.0, STEEL.darkened(0.14))
	p.grain = _conc(0.22)
	p.text(Vector2(112.0, 246.0), "실험 구역", 33.0, Color(0.262, 0.294, 0.276), 0.5, 1.0, 1.4, 0.45)
	p.text(Vector2(112.0, 289.0), "관측", 22.0, Color(0.250, 0.281, 0.264), 0.5, 2.0, 0.8, 0.4)
	p.grain = 0.0
	for e in [[560.0, 0.42], [1330.0, 0.30], [2420.0, 0.40]]:
		BackdropProps.tube_lamp(p, float(e[0]), 112.0, 104.0, FLUO, STEEL, gy, float(e[1]))
	p.commit(c.host, -12, "ArtWall")
	_front(c, 112.0, 1.0, 0)

# 실험대. 고정 틀과 관절 팔, 빈 받침
static func _test_table(b: MeshPainter, x: float, y: float, rng: RandomNumberGenerator) -> void:
	var dk: Color = Color(0.040, 0.049, 0.045)
	b.rect_v(x - 78.0, y - 16.0, 156.0, 12.0, Color(0.190, 0.214, 0.200), Color(0.090, 0.104, 0.097))
	b.rect(x - 60.0, y - 4.0, 12.0, 44.0, dk)
	b.rect(x + 48.0, y - 4.0, 12.0, 44.0, dk)
	b.ring(Vector2(x, y - 58.0), 26.0, 33.0, Color(0.170, 0.194, 0.182), 28)
	b.rect(x - 4.0, y - 26.0, 8.0, 12.0, dk)
	b.line(Vector2(x + 72.0, y - 130.0), Vector2(x + 58.0, y - 84.0), 8.0, dk)
	b.line(Vector2(x + 58.0, y - 84.0), Vector2(x + 26.0, y - 66.0), 6.0, dk)
	b.disc(Vector2(x + 58.0, y - 84.0), 7.0, Color(0.110, 0.128, 0.120))
	b.begin_light()
	b.rect(x - 46.0, y - 146.0, 92.0, 5.0, _a(FLUO, 0.90))
	b.glow(Vector2(x, y - 110.0), 170.0, 100.0, _a(FLUO, 0.50))
	b.end_light()
	rng.randf()

# 검게 칠해 지운 관측창. 붓질 자국과 가장자리의 덜 칠해진 틈이 남아 있다.
static func _blacked_window(p: MeshPainter, x: float, y: float, w: float, h: float, rng: RandomNumberGenerator) -> void:
	p.rect_v(x, y, w, h, Color(0.110, 0.128, 0.119), Color(0.080, 0.094, 0.088))
	_smear(p, x, y, w, h, rng, 26)
	_frame(p, x, y, w, h)

# 검은 칠. n 이 클수록 빽빽하다. 칠이 흘러내린 자국이 있다.
static func _smear(p: MeshPainter, x: float, y: float, w: float, h: float, rng: RandomNumberGenerator, n: int) -> void:
	for k in n:
		var sx: float = x + rng.randf_range(0.0, w * 0.62)
		var sw: float = minf(rng.randf_range(w * 0.28, w * 0.62), x + w - sx)
		var sy: float = y + (k + 0.5) / n * h + rng.randf_range(-7.0, 7.0)
		var sh: float = rng.randf_range(12.0, 22.0)
		sy = clampf(sy, y + sh * 0.5 + 5.0, y + h - sh * 0.5 - 5.0)
		var col: Color = Color(0.030, 0.036, 0.034, 0.90).lightened(rng.randf_range(0.0, 0.03))
		var t: float = clampf(rng.randf_range(-5.0, 5.0), y + sh * 0.5 + 3.0 - sy, y + h - sh * 0.5 - 3.0 - sy)
		p.quad(Vector2(sx, sy - sh * 0.5), Vector2(sx + sw, sy - sh * 0.5 + t), Vector2(sx + sw, sy + sh * 0.5 + t), Vector2(sx, sy + sh * 0.5), _a(col, 0.55), col, col, _a(col, 0.70))
	for k in int(n / 3.0):
		var dx: float = x + rng.randf_range(10.0, w - 10.0)
		var dy: float = y + rng.randf_range(h * 0.4, h * 0.8)
		p.rect_v(dx, dy, 3.0, minf(rng.randf_range(20.0, 60.0), y + h - 4.0 - dy), Color(0.028, 0.034, 0.032, 0.85), Color(0.028, 0.034, 0.032, 0.2))

# 실험 베이 문. seal 만큼 가로 잠금대가 덧대져 있다.
static func _bay_door(p: MeshPainter, x: float, gy: float, seal: int, leak: float, num: int) -> void:
	p.grain = _metal(0.16)
	p.rect_v(x - 16.0, 306.0, 182.0, gy - 306.0, STEEL.lightened(0.05), STEEL.darkened(0.46))
	p.rect_v(x, 324.0, 150.0, gy - 324.0, STEEL.darkened(0.16), STEEL.darkened(0.44))
	p.grain = 0.0
	p.rect(x + 74.0, 324.0, 3.0, gy - 324.0, Color(0.012, 0.015, 0.014))
	if leak > 0.0:
		p.begin_light()
		p.rect_v(x + 73.0, 330.0, 5.0, gy - 330.0, _a(FLUO, 0.80 * leak), _a(FLUO, leak))
		p.glow(Vector2(x + 75.0, 470.0), 90.0, 170.0, _a(FLUO, 0.36 * leak))
		p.glow(Vector2(x + 75.0, gy - 4.0), 170.0, 18.0, _a(FLUO, 0.62 * leak))
		p.end_light()
	for k in seal:
		var y: float = 372.0 + 50.0 * k
		p.rect_v(x - 26.0, y, 202.0, 16.0 + 3.0 * seal, STEEL.lightened(0.10), STEEL.darkened(0.44))
		for q in [x - 16.0, x + 162.0]:
			p.disc(Vector2(float(q), y + 8.0 + 1.5 * seal), 4.4, STEEL.darkened(0.40))
	p.text(Vector2(x + 75.0, 236.0), str(num), 58.0, Color(0.250, 0.281, 0.264), 0.5, 0.0, 2.6, 0.4)
