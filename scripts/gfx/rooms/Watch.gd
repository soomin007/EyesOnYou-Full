class_name Watch
extends RefCounted

# 보는 자리. 통제실 복도 세 방(막3 색: 군청과 얼음 백)과 감시 회랑(막4 색: 잿빛과 투광 백).
# 얼음 백은 색상 224도로 둔다. 청록 쪽으로 가면 VEIL 표시와 섞인다.

const ICE: Color = Color(0.812, 0.851, 0.961)
const AIR: Color = Color(0.074, 0.106, 0.188)
const STEEL: Color = Color(0.176, 0.200, 0.258)
const PANEL: Color = Color(0.130, 0.150, 0.202)
const CONC: Color = Color(0.128, 0.146, 0.192)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_control_corridor:0":
			anteroom(c)
		"route_control_corridor:1":
			corridor(c)
		"route_control_corridor:2":
			vault(c)
		"route_scanner_sweep:0":
			sweep_hall(c)
		_:
			return false
	return true

static func _skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.284, 0.312, 0.372), Color(0.126, 0.142, 0.182), Color(0.90, 0.94, 1.0), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.20))

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# ── 함께 쓰는 물건 ────────────────────────────────────────

static func _ceiling(p: MeshPainter, x0: float, x1: float, y: float, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	p.rect_v(x0, -400.0, w, y + 400.0, Color(0.024, 0.030, 0.046), Color(0.052, 0.062, 0.088))
	p.rect_v(x0, y, w, 13.0, STEEL.darkened(0.10), STEEL.darkened(0.54))
	BackdropProps.cable_tray(p, x0, y - 26.0, w, STEEL.darkened(0.30), rng, 2)

# 이중 바닥. 판 아래로 전선 다발이 지나간다.
static func _ground(t: MeshPainter, sk: TerrainSkin, c: RoomCtx) -> void:
	var gy: float = c.gy
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	Power._cable_floor(t, sk, -220.0, c.w + 220.0, gy, c.rng)
	t.rect(-220.0, gy + 23.0, c.w + 440.0, 280.0, Color(0.036, 0.050, 0.104, 0.34))
	t.rect_v(-220.0, gy + 3.0, c.w + 440.0, 12.0, _a(ICE, 0.06), _a(ICE, 0.0))

# 화면 하나. 켜져 있으면 지나온 방의 윤곽이 잿빛으로 보인다. kind 는 어느 방인지.
static func _screen(p: MeshPainter, r: Rect2, kind: int, power: float, rng: RandomNumberGenerator) -> void:
	p.rect_v(r.position.x, r.position.y, r.size.x, r.size.y, STEEL.darkened(0.30), STEEL.darkened(0.62))
	var s: Rect2 = r.grow(-4.0)
	if power <= 0.0:
		p.rect_v(s.position.x, s.position.y, s.size.x, s.size.y, Color(0.022, 0.027, 0.040), Color(0.034, 0.041, 0.060))
		p.poly(PackedVector2Array([s.position, Vector2(s.position.x + s.size.x * 0.34, s.position.y), Vector2(s.position.x + s.size.x * 0.10, s.end.y), Vector2(s.position.x, s.end.y)]), _a(ICE, 0.025), 0.0)
		return
	var hi: Color = Color(0.360, 0.392, 0.470)
	var lo: Color = Color(0.120, 0.138, 0.182)
	p.rect_v(s.position.x, s.position.y, s.size.x, s.size.y, lo.lightened(0.05), lo.darkened(0.16))
	var g: float = s.position.y + s.size.y * 0.72
	p.rect(s.position.x, g, s.size.x, 1.6, hi)
	p.rect_v(s.position.x, g + 1.6, s.size.x, s.end.y - g - 1.6, lo.darkened(0.30), lo.darkened(0.45))
	match kind % 6:
		0:
			for k in 3:
				p.rect_v(s.position.x + s.size.x * (0.10 + 0.30 * k), s.position.y + s.size.y * (0.22 + 0.08 * (k % 2)), s.size.x * 0.20, g - s.position.y - s.size.y * (0.22 + 0.08 * (k % 2)), hi.darkened(0.30), hi.darkened(0.55))
		1:
			for k in 3:
				p.rect_v(s.position.x, s.position.y + s.size.y * (0.16 + 0.18 * k), s.size.x, 2.4, hi.darkened(0.12), hi.darkened(0.4))
			p.rect_v(s.position.x + s.size.x * 0.58, s.position.y + s.size.y * 0.12, 3.0, s.size.y * 0.60, hi.darkened(0.2), hi.darkened(0.4))
		2:
			p.ring(Vector2(s.position.x + s.size.x * 0.56, s.position.y + s.size.y * 0.40), s.size.y * 0.17, s.size.y * 0.24, hi.darkened(0.10), 20)
			p.rect(s.position.x, s.position.y + s.size.y * 0.38, s.size.x * 0.40, 3.0, hi.darkened(0.25))
		3:
			p.quad(Vector2(s.position.x + s.size.x * 0.20, s.position.y), Vector2(s.position.x + s.size.x * 0.36, s.position.y), Vector2(s.position.x + s.size.x * 0.66, g), Vector2(s.position.x + s.size.x * 0.24, g), _a(hi, 0.50), _a(hi, 0.50), _a(hi, 0.10), _a(hi, 0.10))
			p.rect(s.position.x + s.size.x * 0.62, g - s.size.y * 0.30, s.size.x * 0.24, s.size.y * 0.30, hi.darkened(0.45))
		4:
			for k in 5:
				p.rect(s.position.x + s.size.x * (0.08 + 0.18 * k), s.position.y + s.size.y * (0.20 + 0.10 * float((k * 2) % 3)), s.size.x * 0.11, s.size.y * 0.16, hi.darkened(0.25))
		_:
			p.line(Vector2(s.position.x, s.position.y + s.size.y * 0.12), Vector2(s.position.x + s.size.x * 0.42, g), 2.0, hi.darkened(0.2))
			p.line(Vector2(s.end.x, s.position.y + s.size.y * 0.12), Vector2(s.position.x + s.size.x * 0.58, g), 2.0, hi.darkened(0.2))
			p.rect(s.position.x + s.size.x * 0.42, g - s.size.y * 0.24, s.size.x * 0.16, s.size.y * 0.24, hi.darkened(0.35))
	p.begin_light(MeshPainter.STEADY if rng.randf() < 0.84 else MeshPainter.FAULTY, rng.randf())
	p.rect_v(s.position.x, s.position.y, s.size.x, s.size.y, _a(ICE, 0.17 * power), _a(ICE, 0.10 * power))
	p.end_light()

# 조작대. 비스듬한 윗판과 작은 화면, 단추 줄.
static func _desk(p: MeshPainter, x: float, w: float, gy: float, h: float, power: float) -> void:
	p.grain = _metal(0.12)
	p.rect_v(x + 10.0, gy - h + 24.0, w - 20.0, h - 24.0, STEEL.darkened(0.40), STEEL.darkened(0.68))
	p.quad(Vector2(x + 14.0, gy - h), Vector2(x + w - 14.0, gy - h), Vector2(x + w, gy - h + 26.0), Vector2(x, gy - h + 26.0), STEEL.darkened(0.06), STEEL.darkened(0.14), STEEL.darkened(0.42), STEEL.darkened(0.34))
	p.rect_v(x, gy - h + 26.0, w, 6.0, STEEL.darkened(0.10), STEEL.darkened(0.50))
	p.grain = 0.0
	if power > 0.0:
		p.begin_light()
		var q: float = x + 30.0
		while q < x + w - 40.0:
			p.rect(q, gy - h + 9.0, 13.0, 3.0, _a(ICE, 0.44 * power))
			q += 27.0 + fmod(q * 0.71, 19.0)
		p.end_light()

static func _front(c: RoomCtx, hang_y: float) -> void:
	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	_ground(t, sk, c)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		t.grain = _metal()
		for k in [0.09, 0.91]:
			var x: float = pos.x - w * 0.5 + w * float(k) - 2.0
			if pos.y < 540.0:
				t.rect_h(x, hang_y, 4.0, pos.y - 10.0 - hang_y, STEEL.darkened(0.20), STEEL.darkened(0.56))
			else:
				t.rect_h(x, pos.y + 12.0, 5.0, c.gy - pos.y - 12.0, STEEL.darkened(0.30), STEEL.darkened(0.60))
		sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# ── 통제실 복도 1, 모니터 전실 ────────────────────────────
# 벽 한 면이 화면이다. 왼쪽은 켜져 있고 오른쪽으로 갈수록 꺼져 있다. 화면 속에는 지나온 방들이 있다.
static func anteroom(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, -260.0, c.w + 260.0, 104.0, rng)
	p.grain = _metal(0.12)
	BackdropProps.panel_wall(p, -260.0, 116.0, c.w + 520.0, gy - 116.0, PANEL.darkened(0.14), rng, 3)
	p.grain = 0.0
	var x: float = 286.0
	var kind: int = 0
	while x < 2010.0:
		var t: float = (x - 286.0) / 1724.0
		var w: float = rng.randf_range(250.0, 430.0)
		w = minf(w, 2030.0 - x)
		if w < 130.0:
			break
		p.rect_v(x - 10.0, 146.0, w + 20.0, 268.0, STEEL.darkened(0.34), STEEL.darkened(0.66))
		p.rect(x - 10.0, 146.0, w + 20.0, 2.0, STEEL.lightened(0.06))
		# 큰 화면 하나와 작은 화면들
		var big: float = w * rng.randf_range(0.46, 0.60)
		var left: bool = rng.randf() < 0.5
		var lit: float = clampf(1.15 - t * 1.35, 0.0, 1.0)
		var bx: float = x if left else x + w - big
		_screen(p, Rect2(bx, 154.0, big, 160.0), kind, lit if rng.randf() < 0.92 else 0.0, rng)
		_screen(p, Rect2(bx, 318.0, big * 0.5 - 2.0, 88.0), kind + 1, lit if rng.randf() < lit else 0.0, rng)
		_screen(p, Rect2(bx + big * 0.5 + 2.0, 318.0, big * 0.5 - 2.0, 88.0), kind + 2, lit if rng.randf() < lit else 0.0, rng)
		var sx: float = x + big + 4.0 if left else x
		for r in 3:
			_screen(p, Rect2(sx, 154.0 + 84.0 * r, w - big - 4.0, 80.0), kind + 3 + r, lit * 0.9 if rng.randf() < lit + 0.06 else 0.0, rng)
		if lit > 0.0:
			p.begin_light()
			p.glow(Vector2(x + w * 0.5, 280.0), w * 0.9, 230.0, _a(ICE, 0.17 * lit))
			p.glow(Vector2(x + w * 0.5, gy - 6.0), w * 0.8, 24.0, _a(ICE, 0.24 * lit))
			p.end_light()
		_desk(p, x + 16.0, w - 32.0, gy, 74.0, lit)
		kind += 2
		x += w + rng.randf_range(26.0, 54.0)
	p.grain = _conc(0.20)
	p.text(Vector2(136.0, 206.0), "모니터 전실", 27.0, Color(0.254, 0.282, 0.350), 0.5, 1.0, 1.1, 0.4)
	p.text(Vector2(136.0, 243.0), "무인 감시", 20.0, Color(0.244, 0.270, 0.336), 0.5, 1.0, 0.7, 0.35)
	p.grain = 0.0
	BackdropProps.tube_lamp(p, 2130.0, 122.0, 130.0, ICE, STEEL, gy, 0.62)
	p.commit(c.host, -12, "ArtWall")
	_front(c, 112.0)

# ── 통제실 복도 2, 긴 유리창 ──────────────────────────────
# 복도와 나란히 통제실 유리창이 이어지다 끊기고, 오른쪽은 장갑 구간이다. 창에서 나온 빛이 바닥에 창 모양으로 떨어진다.
static func corridor(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var panes: Array = [[250.0, 900.0, 1.0], [990.0, 1530.0, 0.76], [1680.0, 2270.0, 0.90], [2480.0, 2760.0, 0.42]]
	var b: MeshPainter = c.layer(0.34)
	var v: Vector2 = c.behind(0.34, 250.0, 2760.0)
	b.rect_v(v.x, 130.0, v.y, 200.0, Color(0.058, 0.070, 0.102), Color(0.108, 0.126, 0.170))
	b.rect_v(v.x, 330.0, v.y, 140.0, Color(0.108, 0.126, 0.170), Color(0.066, 0.078, 0.110))
	var x: float = v.x + 30.0
	var kind: int = 1
	while x < v.x + v.y - 60.0:
		var w: float = rng.randf_range(150.0, 270.0)
		_screen(b, Rect2(x, 178.0, w, 96.0), kind, 0.9 if rng.randf() < 0.7 else 0.0, rng)
		# 조작대와 빈 의자
		b.rect_v(x - 8.0, 386.0, w + 16.0, 90.0, Color(0.050, 0.060, 0.086), Color(0.034, 0.041, 0.060))
		b.rect(x - 8.0, 386.0, w + 16.0, 2.4, Color(0.190, 0.214, 0.274))
		for q in rng.randi_range(1, 2):
			var cx: float = x + w * (0.28 + 0.44 * q) + rng.randf_range(-12.0, 12.0)
			b.rect_v(cx - 14.0, 342.0, 28.0, 46.0, Color(0.026, 0.032, 0.048), Color(0.022, 0.027, 0.040))
		b.begin_light()
		b.glow(Vector2(x + w * 0.5, 270.0), w * 0.8, 130.0, _a(ICE, 0.24))
		b.end_light()
		kind += 1
		x += w + rng.randf_range(44.0, 150.0)
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_ceiling(p, -260.0, c.w + 260.0, 112.0, rng)
	p.grain = _metal(0.12)
	var wall: Color = PANEL.darkened(0.10)
	var wx: float = -260.0
	for e in panes:
		BackdropProps.panel_wall(p, wx, 124.0, float(e[0]) - wx, gy - 124.0, wall, rng, 3)
		BackdropProps.panel_wall(p, float(e[0]), 124.0, float(e[1]) - float(e[0]), 52.0, wall, rng, 1)
		BackdropProps.panel_wall(p, float(e[0]), 442.0, float(e[1]) - float(e[0]), gy - 442.0, wall.darkened(0.16), rng, 1)
		wx = float(e[1])
	p.grain = 0.0
	Security._plates(p, wx, c.w + 260.0, 124.0, gy, 250.0, 150.0, [], rng, Color(0.136, 0.156, 0.206))
	for e in panes:
		_long_pane(p, float(e[0]), float(e[1]) - float(e[0]), float(e[2]), gy, rng)
	p.grain = _conc(0.20)
	p.text(Vector2(122.0, 218.0), "통제실", 34.0, Color(0.254, 0.282, 0.350), 0.5, 1.0, 1.4, 0.4)
	p.text(Vector2(122.0, 262.0), "감시망", 23.0, Color(0.244, 0.270, 0.336), 0.5, 1.0, 0.9, 0.35)
	p.grain = 0.0
	for e in [[3180.0, 0.50], [3890.0, 0.74]]:
		BackdropProps.tube_lamp(p, float(e[0]), 130.0, 130.0, ICE, STEEL, gy, float(e[1]))
	p.commit(c.host, -12, "ArtWall")
	_front(c, 120.0)

# 긴 유리창 한 칸과 바닥에 떨어진 빛
static func _long_pane(p: MeshPainter, x: float, w: float, power: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal()
	p.rect_v(x - 12.0, 164.0, w + 24.0, 13.0, STEEL.lightened(0.06), STEEL.darkened(0.42))
	p.rect_v(x - 12.0, 441.0, w + 24.0, 16.0, STEEL.lightened(0.04), STEEL.darkened(0.46))
	p.rect_h(x - 12.0, 176.0, 13.0, 266.0, STEEL.lightened(0.02), STEEL.darkened(0.48))
	p.rect_h(x + w - 1.0, 176.0, 13.0, 266.0, STEEL.darkened(0.04), STEEL.darkened(0.54))
	var mx: float = x + rng.randf_range(130.0, 230.0)
	while mx < x + w - 90.0:
		p.rect_h(mx, 176.0, 6.0, 266.0, STEEL.darkened(0.06), STEEL.darkened(0.52))
		mx += rng.randf_range(130.0, 260.0)
	p.grain = 0.0
	p.begin_light()
	for k in maxi(1, int(w / 260.0)):
		var gx: float = x + 40.0 + 230.0 * k + rng.randf_range(-20.0, 40.0)
		p.poly(PackedVector2Array([Vector2(gx + 60.0, 177.0), Vector2(gx + 96.0, 177.0), Vector2(gx + 30.0, 441.0), Vector2(gx - 20.0, 441.0)]), _a(ICE, 0.022), 2.0)
	# 바닥에 떨어진 창 모양의 빛
	p.quad(Vector2(x + 10.0, 500.0), Vector2(x + w - 10.0, 500.0), Vector2(x + w + 30.0, gy), Vector2(x - 30.0, gy), _a(ICE, 0.0), _a(ICE, 0.0), _a(ICE, 0.17 * power), _a(ICE, 0.17 * power))
	p.glow(Vector2(x + w * 0.5, gy - 4.0), w * 0.62, 20.0, _a(ICE, 0.24 * power))
	p.end_light()

# ── 통제실 복도 3, 검증 게이트 ────────────────────────────
# 통로가 원형 게이트를 향해 좁아진다. 게이트 틈으로 핵심부의 푸른 어둠이 보인다.
static func vault(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var at: Vector2 = Vector2(1990.0, 344.0)
	var r: float = 216.0
	var b: MeshPainter = c.layer(0.40)
	var v: Vector2 = c.behind(0.40, at.x - r, at.x + r)
	b.rect_v(v.x, 110.0, v.y, 480.0, Color(0.016, 0.021, 0.036), Color(0.044, 0.055, 0.086))
	var mid: float = c.par(0.40, at.x)
	for k in 6:
		var s: float = 1.0 / (1.0 + 0.5 * k)
		b.ring(Vector2(mid, at.y), (r * 1.04 - 16.0) * s, r * 1.04 * s, Color(0.128, 0.148, 0.204).darkened(0.10 * k), 48)
	b.begin_light()
	b.glow(Vector2(mid, at.y), 190.0, 190.0, _a(ICE, 0.34), 1.2)
	b.glow(Vector2(mid, at.y), 46.0, 46.0, _a(ICE, 0.62), 1.1)
	b.end_light()
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	# 벽. 게이트 둘레로 원이 뚫려 있다.
	p.grain = _metal(0.12)
	BackdropProps.panel_wall(p, -260.0, 100.0, at.x - 300.0 + 260.0, gy - 100.0, PANEL.darkened(0.12), rng, 3)
	BackdropProps.panel_wall(p, at.x + 300.0, 100.0, c.w + 260.0 - at.x - 300.0, gy - 100.0, PANEL.darkened(0.20), rng, 3)
	var n: int = 40
	for k in n:
		var a0: float = TAU * k / n
		var a1: float = TAU * (k + 1) / n
		var q0: Vector2 = Vector2(cos(a0), sin(a0))
		var q1: Vector2 = Vector2(cos(a1), sin(a1))
		var o0: Vector2 = _on_box(q0, 300.0, 256.0)
		var o1: Vector2 = _on_box(q1, 300.0, 256.0)
		p.quad(at + o0, at + o1, at + q1 * r, at + q0 * r, PANEL.darkened(0.14 + 0.10 * (q0.y + 1.0) * 0.5), PANEL.darkened(0.14 + 0.10 * (q1.y + 1.0) * 0.5), PANEL.darkened(0.34), PANEL.darkened(0.34))
	p.grain = 0.0
	# 좁아지는 천장. 단이 지며 내려온다.
	for e in [[-260.0, 480.0, 104.0], [480.0, 960.0, 124.0], [960.0, 1400.0, 148.0], [1400.0, 1700.0, 118.0], [1700.0, c.w + 260.0, 88.0]]:
		p.rect_v(float(e[0]), -400.0, float(e[1]) - float(e[0]), float(e[2]) + 400.0, Color(0.024, 0.030, 0.046), Color(0.058, 0.068, 0.096))
		p.rect_v(float(e[0]), float(e[2]) - 13.0, float(e[1]) - float(e[0]), 14.0, STEEL.darkened(0.06), STEEL.darkened(0.54))
	# 게이트 틀. 두꺼운 고리와 잠금 톱니.
	p.grain = _metal(0.16)
	p.ring(at, r - 4.0, r + 34.0, STEEL.darkened(0.24), 72)
	p.ring(at, r + 26.0, r + 35.0, STEEL.lightened(0.02), 72)
	p.ring(at, r - 5.0, r + 3.0, STEEL.lightened(0.10), 72)
	for k in 16:
		var a: float = TAU * (k + 0.5) / 16.0
		var d: Vector2 = Vector2.from_angle(a)
		p.line(at + d * (r + 5.0), at + d * (r + 25.0), 15.0, STEEL.darkened(0.40))
		p.disc(at + d * (r + 15.0), 3.4, STEEL.lightened(0.16))
	p.grain = 0.0
	# 고리 안쪽의 판독 빛
	p.begin_light(MeshPainter.PULSE, 0.2)
	p.ring(at, r - 11.0, r - 6.0, _a(ICE, 0.90), 72)
	p.end_light()
	p.begin_light()
	p.glow(at, r * 1.5, r * 1.5, _a(ICE, 0.16), 1.3)
	p.glow(Vector2(at.x, gy - 4.0), 380.0, 24.0, _a(ICE, 0.30))
	p.end_light()
	# 옆으로 굴러 들어간 둥근 문짝
	var leaf: Vector2 = at + Vector2(470.0, 6.0)
	p.grain = _metal(0.16)
	p.oval(leaf, 116.0, r - 4.0, STEEL.darkened(0.52))
	p.oval(leaf + Vector2(-16.0, 0.0), 108.0, r - 6.0, STEEL.darkened(0.22))
	p.oval(leaf + Vector2(-20.0, 0.0), 88.0, r - 40.0, STEEL.darkened(0.36))
	p.grain = 0.0
	for k in 10:
		var a: float = TAU * k / 10.0
		p.disc(leaf + Vector2(-18.0 + cos(a) * 97.0, sin(a) * (r - 23.0)), 5.0, STEEL.lightened(0.08))
	p.ring(leaf + Vector2(-20.0, 0.0), 26.0, 34.0, STEEL.darkened(0.04), 28)
	p.rect_v(at.x + 240.0, gy - 26.0, 460.0, 10.0, STEEL.darkened(0.26), STEEL.darkened(0.60))
	p.grain = _conc(0.20)
	p.text(Vector2(1150.0, 226.0), "검증 게이트", 33.0, Color(0.254, 0.282, 0.350), 0.5, 1.0, 1.4, 0.4)
	p.text(Vector2(1150.0, 270.0), "통행 대조", 22.0, Color(0.244, 0.270, 0.336), 0.5, 1.0, 0.8, 0.35)
	p.grain = 0.0
	for e in [[300.0, 106.0, 0.62], [1010.0, 150.0, 0.44]]:
		BackdropProps.tube_lamp(p, float(e[0]), float(e[1]), 140.0, ICE, STEEL, gy, float(e[2]))
	for e in [[520.0, 200.0], [1240.0, 180.0]]:
		_desk(p, float(e[0]), float(e[1]), gy, 70.0, 0.5)
	p.commit(c.host, -12, "ArtWall")
	_front(c, 116.0)

# 중심에서 d 방향으로 나가다 반폭 hw, 반높이 hh 인 상자에 닿는 점
static func _on_box(d: Vector2, hw: float, hh: float) -> Vector2:
	var s: float = minf(hw / maxf(absf(d.x), 0.001), hh / maxf(absf(d.y), 0.001))
	return d * s

# ── 감시 회랑 ─────────────────────────────────────────────
# 긴 회랑의 주인공은 천장의 스캔 레일이다. 레일은 오른쪽 끝의 격납고로 들어간다. 벽에는 몸을 숨기는 칸이 있다.
static func sweep_hall(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var flood: Color = Relay.FLOOD
	var steel: Color = Relay.STEEL
	var niches: Array = c.layout.get("cover_niches", [])
	var half: float = float(c.layout.get("niche_half", 90.0))
	var top: float = gy - 210.0
	# 칸 속. 벽 속 배선과 정비 도구가 보인다.
	var b: MeshPainter = c.layer(0.10)
	for e in niches:
		var nx: float = float(e)
		var v: Vector2 = c.behind(0.10, nx - half, nx + half)
		b.rect_v(v.x, top - 6.0, v.y, 220.0, Color(0.046, 0.046, 0.049), Color(0.074, 0.074, 0.077))
		var lx: float = c.par(0.10, nx)
		for k in rng.randi_range(3, 5):
			var wx: float = lx + rng.randf_range(-half * 0.9, half * 0.9)
			b.path(PackedVector2Array([Vector2(wx, top - 6.0), Vector2(wx + rng.randf_range(-9.0, 9.0), top + 70.0), Vector2(wx + rng.randf_range(-20.0, 20.0), top + 214.0)]), rng.randf_range(3.0, 7.0), Color(0.104, 0.104, 0.107).darkened(rng.randf_range(0.0, 0.4)))
		b.rect_v(lx - half * 0.62, top + 44.0, half * 0.52, 58.0, Color(0.130, 0.130, 0.132), Color(0.070, 0.070, 0.072))
		b.rect_v(lx + half * 0.14, top + 122.0, half * 0.56, 7.0, Color(0.150, 0.150, 0.152), Color(0.080, 0.080, 0.082))
		for k in 3:
			b.rect_v(lx + half * (0.18 + 0.17 * k), top + 128.0, 6.0, rng.randf_range(20.0, 44.0), Color(0.120, 0.120, 0.122), Color(0.066, 0.066, 0.068))
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	p.rect_v(-260.0, -400.0, c.w + 520.0, 502.0, Color(0.026, 0.026, 0.028), Color(0.062, 0.062, 0.065))
	# 벽. 구간마다 판의 결이 바뀐다.
	var marks: Array = [-260.0, 1120.0, 2440.0, 3700.0, 4970.0, c.w + 260.0]
	for i in marks.size() - 1:
		var x0: float = float(marks[i])
		var x1: float = float(marks[i + 1])
		var col: Color = Color(0.158, 0.159, 0.162).darkened([0.10, 0.18, 0.06, 0.20, 0.12][i])
		var x: float = x0
		var cuts: Array = []
		for e in niches:
			if float(e) > x0 and float(e) < x1:
				cuts.append(float(e))
		cuts.append(-1.0)
		for nx in cuts:
			var end: float = x1 if float(nx) < 0.0 else float(nx) - half
			if i % 2 == 0:
				p.grain = _metal(0.13)
				BackdropProps.panel_wall(p, x, 74.0, end - x, gy - 74.0, col, rng, 2 + i % 3)
			else:
				p.grain = _conc(0.32)
				BackdropProps.concrete_wall(p, x, 74.0, end - x, gy - 74.0, col, rng)
			if float(nx) >= 0.0:
				p.rect_v(float(nx) - half, 74.0, half * 2.0, top - 74.0, col, col.darkened(0.12))
				x = float(nx) + half
		p.grain = 0.0
		if i > 0:
			p.rect_h(x0 - 10.0, 74.0, 22.0, gy - 74.0, steel.lightened(0.04), steel.darkened(0.50))
			p.text(Vector2(x0 + 86.0, 232.0), str(i), 70.0, Color(0.300, 0.300, 0.294), 0.5, 0.0, 3.0, 0.4)
	for e in niches:
		_niche(p, float(e), half, top, gy)
	# 천장 스캔 레일
	p.grain = _metal()
	p.rect_v(-260.0, 102.0, 5960.0 + 260.0, 9.0, steel.lightened(0.10), steel.darkened(0.16))
	p.rect_v(-260.0, 111.0, 5960.0 + 260.0, 20.0, steel.darkened(0.26), steel.darkened(0.54))
	p.rect_v(-260.0, 131.0, 5960.0 + 260.0, 8.0, steel.lightened(0.02), steel.darkened(0.50))
	var tx: float = -200.0
	while tx < 5900.0:
		p.rect_h(tx, 84.0, 12.0, 50.0, steel.darkened(0.08), steel.darkened(0.56))
		tx += rng.randf_range(190.0, 380.0)
	# 레일이 들어가는 격납고
	p.rect_v(5960.0, 70.0, 560.0, 150.0, steel.lightened(0.02), steel.darkened(0.48))
	p.rect_v(5946.0, 60.0, 588.0, 14.0, steel.lightened(0.14), steel.darkened(0.30))
	p.grain = 0.0
	p.rect_v(5960.0, 92.0, 34.0, 96.0, Color(0.018, 0.018, 0.019), Color(0.030, 0.030, 0.031))
	for k in 5:
		p.rect(6040.0 + 86.0 * k, 96.0, 2.0, 112.0, Color(0, 0, 0, 0.4))
	BackdropProps.hazard_band(p, 6010.0, 202.0, 490.0, 14.0, Color(0.250, 0.250, 0.240), Color(0.050, 0.050, 0.051))
	# 레일 등
	p.begin_light()
	for e in [[330.0, 0.62], [1230.0, 1.0], [2010.0, 0.48], [2900.0, 0.86], [3930.0, 0.58], [4640.0, 0.94], [5560.0, 0.66]]:
		var x: float = float(e[0])
		var w: float = float(e[1])
		p.rect(x - 46.0, 139.0, 92.0, 5.0, _a(flood, 0.95 * w))
		p.glow(Vector2(x, 144.0), 150.0, 46.0, _a(flood, 0.42 * w))
		p.shaft(Vector2(x, 142.0), PI * 0.5, gy - 142.0, 92.0, 420.0, _a(flood, 0.20 * w), 1.3, 1.0)
		p.glow(Vector2(x, gy - 4.0), 250.0, 20.0, _a(flood, 0.22 * w))
	p.end_light()
	p.grain = _conc(0.22)
	p.text(Vector2(690.0, 246.0), "보안 스캔", 34.0, Color(0.292, 0.292, 0.286), 0.5, 1.0, 1.4, 0.45)
	p.text(Vector2(690.0, 291.0), "감시 활성", 22.0, Color(0.282, 0.282, 0.276), 0.5, 1.0, 0.8, 0.4)
	p.grain = 0.0
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = Relay.skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	sk.hall_floor(t, -220.0, c.w + 220.0, gy, rng, 1.0)
	t.commit(c.host, 0, "ArtGround")

# 대피 칸의 틀. 두꺼운 벽이 파인 것으로 보이게 안쪽 옆면을 그린다.
static func _niche(p: MeshPainter, x: float, half: float, top: float, gy: float) -> void:
	var steel: Color = Relay.STEEL
	var h: float = gy - top
	p.rect_h(x - half, top, 20.0, h, steel.darkened(0.50), steel.darkened(0.28))
	p.rect_h(x + half - 20.0, top, 20.0, h, steel.darkened(0.44), steel.darkened(0.64))
	p.quad(Vector2(x - half, top), Vector2(x + half, top), Vector2(x + half - 20.0, top + 14.0), Vector2(x - half + 20.0, top + 14.0), steel.darkened(0.66), steel.darkened(0.66), steel.darkened(0.46), steel.darkened(0.46))
	p.grain = _metal()
	p.rect_v(x - half - 14.0, top - 16.0, half * 2.0 + 28.0, 18.0, steel.lightened(0.12), steel.darkened(0.42))
	p.rect_h(x - half - 14.0, top, 16.0, h, steel.lightened(0.06), steel.darkened(0.46))
	p.rect_h(x + half - 2.0, top, 16.0, h, steel.darkened(0.04), steel.darkened(0.52))
	p.grain = 0.0
