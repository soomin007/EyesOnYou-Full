class_name LastLine
extends RefCounted

# 무너지는 터널와 저지선(막4 색: 잿빛과 투광 백). 색과 바닥은 Relay.gd 와 같다.
# 쫓아오는 붕괴, 넘어야 하는 잔해, 부서지는 엄폐물은 게임 장치가 그린다.

const FLOOD: Color = Color(0.945, 0.937, 0.902)
const STEEL: Color = Color(0.205, 0.207, 0.210)
const ROCK: Color = Color(0.148, 0.148, 0.146)
const PANEL: Color = Color(0.156, 0.158, 0.161)
const AIR: Color = Color(0.106, 0.110, 0.118)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_collapse:0":
			shaft_run(c)
		"route_holdout:0":
			control_ring(c)
		_:
			return false
	return true

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# ── 무너지는 터널 ─────────────────────────────────────────────
# 버팀틀이 왼쪽에서는 휘고 꺾여 있다가 오른쪽으로 갈수록 곧아지고, 끝에서 다시 금이 간다.

# 그 자리가 얼마나 무너졌는지(0~1)
static func _ruin(x: float, w: float) -> float:
	return clampf(maxf(1.0 - x / (w * 0.46), (x - w * 0.84) / (w * 0.20)), 0.0, 1.0)

static func shaft_run(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var holes: Array = [[330.0, 760.0], [1290.0, 1500.0], [3650.0, 3990.0]]
	# 무너진 천장 틈으로 보이는, 기울어진 위층 설비
	var b: MeshPainter = c.layer(0.30, AIR, 0.18)
	for e in holes:
		var v: Vector2 = c.behind(0.30, float(e[0]), float(e[1]))
		b.rect_v(v.x, 40.0, v.y, 260.0, Color(0.030, 0.031, 0.033), Color(0.090, 0.091, 0.094))
		var mid: float = c.par(0.30, (float(e[0]) + float(e[1])) * 0.5)
		b.push(Vector2(mid, 170.0), Vector2.ONE, rng.randf_range(0.16, 0.34) * (1.0 if rng.randf() < 0.5 else -1.0))
		b.rect_v(-190.0, 0.0, 380.0, 16.0, Color(0.150, 0.151, 0.154), Color(0.070, 0.071, 0.073))
		for k in 5:
			var ex: float = -170.0 + 72.0 * k
			var eh: float = rng.randf_range(34.0, 86.0)
			b.rect_v(ex, -eh, 58.0, eh, Color(0.112, 0.113, 0.116).darkened(rng.randf_range(0.0, 0.3)), Color(0.062, 0.063, 0.065))
			b.rect(ex + 8.0, -eh + 9.0, 42.0, 3.0, Color(0.030, 0.031, 0.032))
		b.pop()
		for k in 5:
			var wx: float = mid + rng.randf_range(-130.0, 130.0)
			b.path(PackedVector2Array([Vector2(wx, 60.0), Vector2(wx + rng.randf_range(-20.0, 20.0), 150.0), Vector2(wx + rng.randf_range(-40.0, 40.0), rng.randf_range(210.0, 280.0))]), 3.6, Color(0.040, 0.041, 0.043))
		b.begin_light()
		b.glow(Vector2(mid + 60.0, 110.0), 190.0, 90.0, _a(FLOOD, 0.26))
		b.end_light()
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	# 암반을 두른 갱도 벽
	p.grain = _conc(0.46)
	p.rect_v(-260.0, 226.0, c.w + 520.0, gy - 226.0, ROCK.lightened(0.02), ROCK.darkened(0.34))
	var x: float = -260.0
	for e in holes + [[c.w + 260.0, c.w + 260.0]]:
		p.rect_v(x, -400.0, float(e[0]) - x, 470.0, Color(0.030, 0.030, 0.031), Color(0.072, 0.072, 0.072))
		p.rect_v(x, 70.0, float(e[0]) - x, 158.0, ROCK.darkened(0.38), ROCK.darkened(0.04))
		x = float(e[1])
	p.grain = 0.0
	# 흙막이 널. 버팀틀 사이를 가로로 막는다.
	var ribs: Array = []
	x = -190.0
	while x < c.w + 200.0:
		ribs.append(x)
		x += rng.randf_range(236.0, 430.0)
	for i in ribs.size() - 1:
		var x0: float = float(ribs[i])
		var x1: float = float(ribs[i + 1])
		var r: float = _ruin((x0 + x1) * 0.5, c.w)
		var y: float = 262.0
		while y < gy - 30.0:
			var h: float = rng.randf_range(22.0, 34.0)
			if rng.randf() > r * 0.42:
				var sag: float = rng.randf_range(-1.0, 1.0) * 13.0 * r
				var col: Color = Color(0.170, 0.166, 0.158).darkened(rng.randf_range(0.0, 0.26))
				p.quad(Vector2(x0, y), Vector2(x1, y + sag), Vector2(x1, y + sag + h - 3.0), Vector2(x0, y + h - 3.0), col.lightened(0.05), col.lightened(0.02), col.darkened(0.40), col.darkened(0.36))
			else:
				p.rect_v(x0, y, x1 - x0, h - 3.0, Color(0.040, 0.040, 0.041), Color(0.062, 0.062, 0.062))
			y += h
	_cracks(p, c, rng)
	for i in ribs.size():
		_rib(p, float(ribs[i]), gy, _ruin(float(ribs[i]), c.w), rng, i)
	for e in holes:
		_break(p, float(e[0]), float(e[1]), rng)
	for e in [[420.0, 330.0, 96.0], [1330.0, 190.0, 70.0], [3700.0, 300.0, 84.0]]:
		BackdropProps.rubble(p, float(e[0]), gy, float(e[1]), float(e[2]), ROCK.lightened(0.02), rng)
	# 작업등 줄. 전선이 처져 있고 몇 개는 깨졌다.
	var lamps: Array = [[120.0, 0.0], [560.0, 0.30], [980.0, 0.0], [1240.0, 0.62], [1760.0, 0.86], [2080.0, 0.0], [2540.0, 1.0], [3010.0, 0.70], [3380.0, 0.0], [3860.0, 0.46]]
	for i in lamps.size():
		var lx: float = float(lamps[i][0])
		if i > 0:
			p.cable(Vector2(float(lamps[i - 1][0]), 238.0), Vector2(lx, 238.0), 30.0, 3.0, Color(0.036, 0.036, 0.037), 16)
		_mine_lamp(p, Vector2(lx, 244.0), float(lamps[i][1]), gy)
	p.grain = _conc(0.24)
	p.text(Vector2(2258.0, 316.0), "붕괴 진행", 34.0, Color(0.300, 0.298, 0.288), 0.5, 1.0, 1.4, 0.55)
	p.text(Vector2(2258.0, 360.0), "대피", 24.0, Color(0.290, 0.288, 0.278), 0.5, 2.0, 0.9, 0.5)
	p.grain = 0.0
	# 왼쪽에 자욱한 먼지
	p.begin_light()
	for k in 9:
		p.wisp(Vector2(-60.0 + 150.0 * k, rng.randf_range(330.0, 560.0)), 260.0, 90.0, _a(FLOOD, 0.060 * (1.0 - k / 10.0)), rng.randf())
	p.end_light()
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = Relay.skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	t.grain = _conc(0.44)
	t.rect_v(-220.0, gy, c.w + 440.0, 30.0, sk.top.darkened(0.28), sk.top.darkened(0.58))
	t.rect_v(-220.0, gy + 30.0, c.w + 440.0, 240.0, Color(0.074, 0.073, 0.071), Color(0.024, 0.024, 0.024))
	t.grain = 0.0
	# 바닥 밑 암반의 층과 갈라진 틈
	for k in 7:
		var pts: PackedVector2Array = PackedVector2Array()
		var sx: float = -220.0
		while sx < c.w + 440.0:
			pts.append(Vector2(sx, gy + 52.0 + 22.0 * k + rng.randf_range(-8.0, 8.0)))
			sx += rng.randf_range(110.0, 260.0)
		t.path(pts, rng.randf_range(2.0, 5.0), Color(0.020, 0.020, 0.020, 0.55) if k % 2 == 0 else Color(0.110, 0.108, 0.104, 0.40))
	x = -120.0
	while x < c.w:
		if rng.randf() < 0.25 + 0.6 * _ruin(x, c.w):
			var cr: PackedVector2Array = PackedVector2Array([Vector2(x, gy + 3.0)])
			for q in 4:
				cr.append(cr[q] + Vector2(rng.randf_range(-16.0, 16.0), rng.randf_range(14.0, 34.0)))
			t.path(cr, 3.0, Color(0.010, 0.010, 0.010, 0.8))
		x += rng.randf_range(90.0, 260.0)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 130.0))
		t.line(Vector2(pos.x - w * 0.36, pos.y + 14.0), Vector2(pos.x - w * 0.36 - 26.0, gy), 9.0, STEEL.darkened(0.34))
		t.line(Vector2(pos.x + w * 0.30, pos.y + 14.0), Vector2(pos.x + w * 0.30 + 12.0, gy), 9.0, STEEL.darkened(0.42))
		sk.slab(t, pos.x, pos.y, w, rng)
	sk.lip(t, -220.0, gy, c.w + 440.0)
	t.commit(c.host, 0, "ArtGround")

# 강재 버팀틀 하나. r 이 클수록 휘고 꺾였다.
static func _rib(p: MeshPainter, x: float, gy: float, r: float, rng: RandomNumberGenerator, idx: int) -> void:
	var col: Color = STEEL.lightened(0.02)
	var lean: float = rng.randf_range(-1.0, 1.0) * 46.0 * r
	var kink: float = rng.randf_range(-1.0, 1.0) * 44.0 * r
	var foot: Vector2 = Vector2(x, gy)
	var knee: Vector2 = Vector2(x + kink, lerpf(gy, 236.0, rng.randf_range(0.42, 0.62)))
	var head: Vector2 = Vector2(x + lean, 246.0)
	var crown: Vector2 = Vector2(x + lean + (70.0 if idx % 2 == 0 else -70.0), 150.0)
	for seg in [[foot, knee], [knee, head], [head, crown]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		p.line(a + Vector2(4.0, 2.0), b + Vector2(4.0, 2.0), 25.0, Color(0, 0, 0, 0.34))
		p.line(a, b, 21.0, col.darkened(0.30))
		p.line(a + Vector2(-7.5, 0.0), b + Vector2(-7.5, 0.0), 5.0, col.lightened(0.12))
		p.line(a + Vector2(8.0, 0.0), b + Vector2(8.0, 0.0), 4.0, col.darkened(0.56))
	p.disc(knee, 11.0, col.darkened(0.20))
	p.rect_v(head.x - 21.0, head.y - 12.0, 42.0, 22.0, col.lightened(0.05), col.darkened(0.42))
	for q in [-12.0, 12.0]:
		p.disc(Vector2(head.x + float(q), head.y - 1.0), 2.8, col.lightened(0.24))
	p.rect_v(x - 24.0, gy - 12.0, 48.0, 12.0, col.darkened(0.16), col.darkened(0.56))
	# 덧댄 사재
	if idx % 3 != 1:
		var s: float = 1.0 if idx % 2 == 0 else -1.0
		p.line(Vector2(x + s * 12.0, gy - 30.0), Vector2(knee.x + s * 118.0, knee.y - 40.0), 9.0, col.darkened(0.42))

static func _cracks(p: MeshPainter, c: RoomCtx, rng: RandomNumberGenerator) -> void:
	for k in 26:
		var x: float = rng.randf_range(-100.0, c.w)
		if rng.randf() > _ruin(x, c.w) + 0.06:
			continue
		var at: Vector2 = Vector2(x, rng.randf_range(236.0, 380.0))
		var pts: PackedVector2Array = PackedVector2Array([at])
		for q in 6:
			at += Vector2(rng.randf_range(-34.0, 34.0), rng.randf_range(18.0, 46.0))
			pts.append(at)
		p.path(pts, rng.randf_range(2.0, 4.6), Color(0.014, 0.014, 0.014, 0.85))

# 천장이 무너진 자리의 가장자리
static func _break(p: MeshPainter, x0: float, x1: float, rng: RandomNumberGenerator) -> void:
	for side in [0, 1]:
		var s: float = 1.0 if side == 0 else -1.0
		var ex: float = x0 if side == 0 else x1
		var pts: PackedVector2Array = PackedVector2Array([Vector2(ex - s * 6.0, 20.0)])
		for k in 6:
			pts.append(Vector2(ex + s * (rng.randf_range(4.0, 26.0) + 9.0 * k), 50.0 + 34.0 * k))
		pts.append(Vector2(ex - s * 6.0, 250.0))
		p.poly_v(pts, 20.0, ROCK.darkened(0.50), 250.0, ROCK.lightened(0.05), 1.0)
		for k in 3:
			var from: Vector2 = Vector2(ex + s * (20.0 + 14.0 * k), 110.0 + 42.0 * k)
			p.path(PackedVector2Array([from, from + Vector2(s * rng.randf_range(24.0, 50.0), rng.randf_range(0.0, 16.0)), from + Vector2(s * rng.randf_range(40.0, 84.0), rng.randf_range(26.0, 60.0))]), 3.4, Color(0.150, 0.146, 0.140))
	# 벽 윗단이 뜯긴 자국
	var x: float = x0
	while x < x1:
		var w: float = rng.randf_range(34.0, 80.0)
		p.poly(PackedVector2Array([Vector2(x, 228.0), Vector2(minf(x + w, x1), 228.0), Vector2(minf(x + w * 0.8, x1), 228.0 + rng.randf_range(8.0, 34.0)), Vector2(x + w * 0.2, 228.0 + rng.randf_range(4.0, 26.0))]), Color(0.052, 0.052, 0.053), 1.0)
		x += w

static func _mine_lamp(p: MeshPainter, at: Vector2, power: float, gy: float) -> void:
	p.rect(at.x - 1.5, at.y - 8.0, 3.0, 14.0, Color(0.040, 0.040, 0.041))
	p.rect_v(at.x - 13.0, at.y + 4.0, 26.0, 9.0, STEEL.lightened(0.06), STEEL.darkened(0.40))
	if power > 0.0:
		p.begin_light(MeshPainter.STEADY if power > 0.5 else MeshPainter.FAULTY, fmod(at.x * 0.0017, 1.0))
		p.oval(at + Vector2(0.0, 21.0), 8.0, 10.0, _a(FLOOD, 0.95 * minf(1.0, power + 0.2)))
		p.glow(at + Vector2(0.0, 24.0), 120.0, 100.0, _a(FLOOD, 0.48 * power))
		p.shaft(at + Vector2(0.0, 26.0), PI * 0.5, gy - at.y - 26.0, 24.0, 380.0, _a(FLOOD, 0.17 * power), 1.4, 1.1)
		p.glow(Vector2(at.x, gy - 4.0), 230.0, 20.0, _a(FLOOD, 0.26 * power))
		p.end_light()
	else:
		p.oval(at + Vector2(0.0, 20.0), 7.0, 8.0, Color(0.090, 0.090, 0.088))
	for q in [-9.0, 0.0, 9.0]:
		p.line(at + Vector2(float(q) * 0.8, 12.0), at + Vector2(float(q), 32.0), 1.6, Color(0.070, 0.070, 0.071))
	p.rect(at.x - 10.0, at.y + 31.0, 20.0, 2.4, Color(0.080, 0.080, 0.081))

# ── 저지선 ────────────────────────────────────────────────
# 둥근 통제 데스크가 가운데에 있고 그 위에 비상 투광등 하나가 켜져 있다. 양쪽 출입구가 밝다. 적은 그쪽에서 온다.
static func control_ring(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var cx: float = 960.0
	var p: MeshPainter = c.layer(0.0)
	p.sky(-300.0, -300.0, c.w + 600.0, gy + 300.0, [[0.0, Color(0.034, 0.034, 0.036)], [0.42, Color(0.092, 0.093, 0.096)], [0.78, Color(0.124, 0.125, 0.127)], [1.0, Color(0.066, 0.066, 0.068)]])
	p.grain = _metal(0.12)
	BackdropProps.panel_wall(p, 200.0, 140.0, 1520.0, gy - 140.0, PANEL.darkened(0.16), rng, 4)
	BackdropProps.panel_wall(p, -300.0, 140.0, 500.0, 330.0, PANEL.darkened(0.20), rng, 2)
	BackdropProps.panel_wall(p, 1720.0, 140.0, 500.0, 330.0, PANEL.darkened(0.20), rng, 2)
	p.grain = 0.0
	_status_board(p, cx, 300.0, rng)
	# 양쪽 출입구
	for side in [-1.0, 1.0]:
		_breach(p, cx + float(side) * 868.0, gy, float(side), rng)
	# 중층 난간 통로. 발판보다 어둡고 높이도 다르다.
	for e in [[200.0, 560.0], [1160.0, 560.0]]:
		p.rect_v(float(e[0]), 598.0, float(e[1]), 12.0, STEEL.darkened(0.28), STEEL.darkened(0.64))
		p.rect_v(float(e[0]), 610.0, float(e[1]), 40.0, Color(0, 0, 0, 0.34), Color(0, 0, 0, 0.0))
		p.rect(float(e[0]), 562.0, float(e[1]), 3.0, STEEL.darkened(0.22))
		p.rect(float(e[0]), 580.0, float(e[1]), 2.0, STEEL.darkened(0.36))
		var q: float = float(e[0]) + 26.0
		while q < float(e[0]) + float(e[1]):
			p.rect(q, 562.0, 3.0, 36.0, STEEL.darkened(0.30))
			q += rng.randf_range(72.0, 140.0)
	_ring_desk(p, cx, gy, rng)
	# 천장
	p.rect_v(-300.0, -400.0, c.w + 600.0, 470.0, Color(0.024, 0.024, 0.025), Color(0.056, 0.056, 0.058))
	p.rect_v(-300.0, 68.0, c.w + 600.0, 15.0, STEEL.darkened(0.10), STEEL.darkened(0.56))
	BackdropProps.truss_h(p, -300.0, 84.0, c.w + 600.0, 40.0, 74.0, 5.0, STEEL.darkened(0.40))
	# 비상 투광등
	p.rect(cx - 2.5, 84.0, 5.0, 60.0, STEEL.darkened(0.40))
	p.rect_v(cx - 92.0, 140.0, 184.0, 16.0, STEEL.lightened(0.08), STEEL.darkened(0.44))
	for k in 4:
		var lx: float = cx - 69.0 + 46.0 * k
		p.poly(PackedVector2Array([Vector2(lx - 11.0, 156.0), Vector2(lx + 11.0, 156.0), Vector2(lx + 18.0, 176.0), Vector2(lx - 18.0, 176.0)]), STEEL.darkened(0.20), 1.0)
	p.begin_light()
	for k in 4:
		var lx: float = cx - 69.0 + 46.0 * k
		p.oval(Vector2(lx, 177.0), 15.0, 5.0, _a(FLOOD, 0.95))
	p.glow(Vector2(cx, 182.0), 230.0, 90.0, _a(FLOOD, 0.52))
	p.shaft(Vector2(cx, 176.0), PI * 0.5, gy - 176.0, 150.0, 760.0, _a(FLOOD, 0.24), 1.4, 1.0)
	p.glow(Vector2(cx, gy - 4.0), 470.0, 34.0, _a(FLOOD, 0.34))
	p.end_light()
	p.grain = _conc(0.22)
	p.text(Vector2(406.0, 214.0), "통제 구역 봉쇄", 33.0, Color(0.292, 0.292, 0.286), 0.5, 1.0, 1.4, 0.45)
	p.text(Vector2(1516.0, 214.0), "저지선", 36.0, Color(0.292, 0.292, 0.286), 0.5, 2.0, 1.5, 0.45)
	p.grain = 0.0
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = Relay.skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 260.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 260.0, 1.0)
	sk.hall_floor(t, -260.0, c.w + 260.0, gy, rng, 1.0)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 120.0))
		t.grain = _metal()
		for k in [0.12, 0.88]:
			var x: float = pos.x - w * 0.5 + w * float(k) - 3.0
			t.rect_h(x, pos.y + 12.0, 6.0, gy - pos.y - 12.0, STEEL.darkened(0.32), STEEL.darkened(0.62))
		t.line(Vector2(pos.x - w * 0.38, pos.y + 16.0), Vector2(pos.x + w * 0.38, minf(gy - 6.0, pos.y + 130.0)), 4.0, STEEL.darkened(0.46))
		sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 부서진 출입구. 바깥에서 몰려오는 불빛이 바닥을 타고 들어온다.
static func _breach(p: MeshPainter, x: float, gy: float, side: float, rng: RandomNumberGenerator) -> void:
	p.rect_v(x - 130.0, 470.0, 260.0, gy - 470.0, Color(0.190, 0.189, 0.183), Color(0.250, 0.248, 0.239))
	# 문밖에 어른거리는 구조물
	for k in 3:
		p.rect_v(x - 96.0 + 64.0 * k, 560.0 + 22.0 * k, 34.0, gy - 560.0 - 22.0 * k, Color(0.130, 0.130, 0.128), Color(0.170, 0.169, 0.164))
	p.begin_light()
	p.glow(Vector2(x + side * 60.0, 690.0), 190.0, 190.0, _a(FLOOD, 0.62), 1.2)
	p.glow(Vector2(x - side * 90.0, gy - 4.0), 420.0, 36.0, _a(FLOOD, 0.46))
	p.shaft(Vector2(x + side * 60.0, 700.0), PI if side > 0.0 else 0.0, 620.0, 90.0, 260.0, _a(FLOOD, 0.20), 1.4, 1.5)
	p.end_light()
	p.grain = _metal(0.16)
	p.rect_v(x - 158.0, 440.0, 316.0, 34.0, STEEL.lightened(0.06), STEEL.darkened(0.46))
	var jx: float = x - side * 134.0
	p.rect_h(jx - 17.0, 470.0, 34.0, gy - 470.0, STEEL.lightened(0.02), STEEL.darkened(0.50))
	p.grain = 0.0
	BackdropProps.hazard_band(p, x - 158.0, 474.0, 316.0, 13.0, Color(0.260, 0.260, 0.250), Color(0.050, 0.050, 0.051))
	# 찢겨 말린 셔터 조각
	var pts: PackedVector2Array = PackedVector2Array([Vector2(x - side * 118.0, 487.0), Vector2(x + side * 40.0, 487.0), Vector2(x + side * 18.0, 530.0), Vector2(x - side * 46.0, 552.0), Vector2(x - side * 82.0, 612.0), Vector2(x - side * 118.0, 640.0)])
	p.poly_v(pts, 487.0, STEEL.darkened(0.14), 640.0, STEEL.darkened(0.50), 1.0)
	for k in 5:
		p.line(Vector2(x - side * 116.0, 506.0 + 25.0 * k), Vector2(x - side * lerpf(0.0, 100.0, k / 5.0), 506.0 + 19.0 * k), 2.0, Color(0.020, 0.020, 0.021, 0.7))
	rng.randf()

# 벽의 커다란 상황판. 꺼져 있고 가운데 원과 구역 선만 남았다.
static func _status_board(p: MeshPainter, x: float, y: float, rng: RandomNumberGenerator) -> void:
	p.rect_v(x - 330.0, y - 74.0, 660.0, 238.0, STEEL.darkened(0.22), STEEL.darkened(0.56))
	p.rect_v(x - 314.0, y - 60.0, 628.0, 210.0, Color(0.040, 0.040, 0.042), Color(0.064, 0.064, 0.066))
	for r in [38.0, 72.0, 104.0]:
		p.ring(Vector2(x, y + 46.0), float(r) - 1.6, float(r), Color(0.176, 0.176, 0.176), 48)
	for k in 9:
		var a: float = rng.randf() * TAU
		p.line(Vector2(x, y + 46.0) + Vector2.from_angle(a) * 38.0, Vector2(x, y + 46.0) + Vector2.from_angle(a) * 104.0, 1.6, Color(0.150, 0.150, 0.150))
	for side in [-1.0, 1.0]:
		for k in 7:
			p.rect(x + float(side) * 214.0 - 74.0, y - 42.0 + 26.0 * k, rng.randf_range(44.0, 148.0), 7.0, Color(0.120, 0.120, 0.121))
	p.poly(PackedVector2Array([Vector2(x - 314.0, y - 60.0), Vector2(x - 120.0, y - 60.0), Vector2(x - 236.0, y + 150.0), Vector2(x - 314.0, y + 150.0)]), Color(1.0, 0.99, 0.95, 0.016), 0.0)
	p.path(PackedVector2Array([Vector2(x + 150.0, y - 60.0), Vector2(x + 176.0, y - 4.0), Vector2(x + 146.0, y + 40.0), Vector2(x + 196.0, y + 96.0), Vector2(x + 184.0, y + 150.0)]), 2.4, Color(0.200, 0.200, 0.200))

# 둥근 통제 데스크. 고리 모양이라 앞면이 휘어 보이고 안쪽에 빈 의자가 있다.
static func _ring_desk(p: MeshPainter, x: float, gy: float, rng: RandomNumberGenerator) -> void:
	var rx: float = 330.0
	BackdropProps.shade_below(p, x - rx, gy - 8.0, rx * 2.0, 14.0, 0.5)
	# 뒤쪽 고리와 화면
	p.oval(Vector2(x, 712.0), rx * 0.92, 34.0, STEEL.darkened(0.44))
	p.oval(Vector2(x, 716.0), rx * 0.74, 23.0, Color(0.030, 0.030, 0.031))
	for k in 5:
		var a: float = PI + PI * (0.14 + 0.18 * k)
		var at: Vector2 = Vector2(x + cos(a) * rx * 0.84, 712.0 + sin(a) * 30.0)
		p.rect_v(at.x - 27.0, at.y - 46.0, 54.0, 38.0, STEEL.darkened(0.44), STEEL.darkened(0.70))
		p.rect_v(at.x - 23.0, at.y - 42.0, 46.0, 30.0, Color(0.044, 0.044, 0.046), Color(0.070, 0.070, 0.072))
	for q in [-104.0, 58.0]:
		p.rect_v(x + float(q), 664.0, 34.0, 50.0, Color(0.050, 0.050, 0.051), Color(0.036, 0.036, 0.037))
	# 앞면. 가운데가 가장 밝다.
	var n: int = 18
	for k in n:
		var a0: float = PI * float(k) / n
		var a1: float = PI * float(k + 1) / n
		var p0: Vector2 = Vector2(x - cos(a0) * rx, 716.0 + sin(a0) * 30.0)
		var p1: Vector2 = Vector2(x - cos(a1) * rx, 716.0 + sin(a1) * 30.0)
		var lit: float = 0.42 + 0.58 * sin((a0 + a1) * 0.5)
		var col: Color = STEEL * lit
		col.a = 1.0
		p.quad(p0, p1, Vector2(p1.x, minf(gy, p1.y + 92.0)), Vector2(p0.x, minf(gy, p0.y + 92.0)), col.darkened(0.12), col.darkened(0.12), col.darkened(0.58), col.darkened(0.58))
		p.line(p0, p1, 8.0, col.lightened(0.10))
		if k % 3 == 1:
			p.line(p0 + Vector2(0.0, 8.0), Vector2(p0.x, minf(gy, p0.y + 90.0)), 2.0, Color(0, 0, 0, 0.40))
	p.begin_light(MeshPainter.LED, 0.2)
	for k in 5:
		p.rect(x - 150.0 + 74.0 * k + rng.randf_range(-8.0, 8.0), 768.0, 9.0, 4.0, _a(FLOOD, 0.50))
	p.end_light()
