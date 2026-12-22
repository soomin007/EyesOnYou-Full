class_name SkyKit
extends RefCounted

# 바깥 맵이 함께 쓰는 먼 풍경. 밤하늘, 구름, 먼 도시, SILO-7 단지.
# 색은 부르는 쪽이 정한다. 같은 풍경이라도 맵마다 시각과 방향이 달라 보이게 색과 배치를 바꿔 쓴다.

static func night(c: RoomCtx, top: Color, mid: Color, horizon: Color, horizon_y: float) -> MeshPainter:
	var p: MeshPainter = c.layer(1.0)
	var r: Rect2 = c.span(1.0, 40.0)
	var k: float = clampf((horizon_y - r.position.y) / r.size.y, 0.1, 0.95)
	p.sky(r.position.x, r.position.y, r.size.x, r.size.y, [[0.0, top], [k * 0.55, mid], [k, horizon], [1.0, horizon.darkened(0.45)]])
	return p

static func stars(p: MeshPainter, r: Rect2, n: int, col: Color, rng: RandomNumberGenerator) -> void:
	for i in n:
		var t: float = rng.randf()
		var y: float = r.position.y + r.size.y * t * t
		var a: float = rng.randf_range(0.12, 0.65) * (1.0 - t * 0.8)
		var s: float = 1.0 if rng.randf() < 0.8 else 1.8
		p.rect(r.position.x + rng.randf() * r.size.x, y, s, s, Color(col.r, col.g, col.b, a))

# 낮게 깔린 구름. 아랫면이 도시 불빛을 받는다.
static func clouds(p: MeshPainter, r: Rect2, n: int, body: Color, under: Color, rng: RandomNumberGenerator) -> void:
	for i in n:
		var cx: float = r.position.x + rng.randf() * r.size.x
		var cy: float = r.position.y + rng.randf() * r.size.y
		var w: float = rng.randf_range(180.0, 420.0)
		for k in 4:
			var ox: float = rng.randf_range(-0.5, 0.5) * w
			var rw: float = w * rng.randf_range(0.35, 0.7)
			p.glow(Vector2(cx + ox, cy + rng.randf_range(-8.0, 8.0)), rw, rw * 0.12, Color(body.r, body.g, body.b, body.a), 1.3, 22, 4)
			p.glow(Vector2(cx + ox, cy + rw * 0.05), rw * 0.9, rw * 0.05, Color(under.r, under.g, under.b, under.a), 1.4, 20, 3)

# 먼 도시 한 줄. 폭과 높이, 지붕 모양을 섞고 건물끼리 겹쳐 세운다(간격이 일정하면 막대그래프로 보인다).
static func city(p: MeshPainter, x0: float, x1: float, base_y: float, h0: float, h1: float, col: Color, win: Color, rng: RandomNumberGenerator, lit: float = 0.22, px: float = 1.0) -> void:
	var x: float = x0 - rng.randf_range(0.0, 60.0)
	var swell: float = rng.randf_range(0.0, TAU)
	while x < x1:
		var w: float = rng.randf_range(34.0, 118.0) * px
		var hill: float = 0.5 + 0.5 * sin(x * 0.0042 / px + swell)
		var h: float = lerpf(h0, h1, clampf(hill * 0.65 + rng.randf_range(0.0, 0.42), 0.0, 1.0))
		_tower(p, x, base_y, w, h, col.darkened(rng.randf_range(0.0, 0.14)), win, rng, lit, px)
		x += w * rng.randf_range(0.62, 1.12)

static func _tower(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color, win: Color, rng: RandomNumberGenerator, lit: float, px: float) -> void:
	var y: float = base_y - h
	p.rect_v(x, y, w, h, col.lightened(0.03), col.darkened(0.10))
	p.rect(x, y, w, 1.2 * px, col.lightened(0.16))
	p.rect_h(x + w - 5.0 * px, y, 5.0 * px, h, Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.22))
	var kind: float = rng.randf()
	if kind < 0.30:
		var sw: float = w * rng.randf_range(0.35, 0.6)
		var sx: float = x + rng.randf_range(0.0, w - sw)
		var sh: float = rng.randf_range(10.0, 34.0) * px
		p.rect_v(sx, y - sh, sw, sh, col.lightened(0.05), col)
		p.rect(sx, y - sh, sw, 1.2 * px, col.lightened(0.18))
	elif kind < 0.46:
		var ax: float = x + w * rng.randf_range(0.25, 0.75)
		p.rect(ax, y - rng.randf_range(16.0, 46.0) * px, 1.4 * px, 46.0 * px, col)
	elif kind < 0.60:
		p.poly(PackedVector2Array([Vector2(x, y), Vector2(x + w * 0.5, y - 14.0 * px), Vector2(x + w, y)]), col, 0.8)
	var gx: float = 7.0 * px
	var gy: float = 11.0 * px
	var band: int = rng.randi_range(2, 5)
	var yy: float = y + 9.0 * px
	var row: int = 0
	while yy < base_y - 8.0 * px:
		var on_row: bool = rng.randf() < 0.6
		var xx: float = x + 6.0 * px
		while xx < x + w - 6.0 * px and on_row and row % band != 0:
			if rng.randf() < lit:
				p.rect(xx, yy, 2.6 * px, 3.4 * px, Color(win.r, win.g, win.b, win.a * rng.randf_range(0.35, 1.0)))
			xx += gx
		yy += gy
		row += 1

# SILO-7 단지. 가운데 큰 원통 저장고가 이 시설의 얼굴이다. at 은 저장고 밑면 가운데.
static func silo(p: MeshPainter, at: Vector2, s: float, col: Color, lamp: Color, rng: RandomNumberGenerator) -> void:
	p.push(at, Vector2(s, s))
	# 뒤쪽 부속 건물과 굴뚝
	for e in [[-330.0, 120.0, 190.0], [-236.0, 88.0, 250.0], [196.0, 150.0, 215.0], [318.0, 96.0, 160.0]]:
		var bx: float = e[0]
		var bw: float = e[1]
		var bh: float = e[2]
		p.rect_v(bx, -bh, bw, bh, col.darkened(0.10), col.darkened(0.30))
		p.rect(bx, -bh, bw, 2.0, col.lightened(0.14))
		for k in int(bh / 26.0):
			if rng.randf() < 0.45:
				p.rect(bx + rng.randf_range(8.0, bw - 26.0), -bh + 14.0 + k * 26.0, rng.randf_range(8.0, 22.0), 3.0, Color(lamp.r, lamp.g, lamp.b, rng.randf_range(0.25, 0.7)))
	for e in [[-196.0, 13.0, 372.0], [-166.0, 10.0, 330.0], [246.0, 12.0, 340.0]]:
		var sx: float = e[0]
		var sr: float = e[1]
		var sh: float = e[2]
		BackdropProps.tube_v(p, sx, -sh, sh, sr, col.darkened(0.08))
		p.rect(sx - sr - 2.0, -sh, sr * 2.0 + 4.0, 6.0, col.lightened(0.10))
		BackdropProps.beacon(p, sx, -sh, Color(1.0, 0.30, 0.22), col, 0.8, rng.randf())
	# 저장고 몸통
	var r: float = 128.0
	var h: float = 360.0
	var dome: PackedVector2Array = PackedVector2Array()
	for k in 25:
		var a: float = PI + PI * float(k) / 24.0
		dome.append(Vector2(cos(a) * r, -h + sin(a) * 58.0))
	p.poly_v(dome, -h - 58.0, col.lightened(0.16), -h, col, 1.0)
	BackdropProps.tube_v(p, 0.0, -h, h, r, col)
	for v in [0.0, 0.26, 0.56, 0.86]:
		var ry: float = -h + h * float(v)
		p.rect_v(-r - 7.0, ry - 3.0, r * 2.0 + 14.0, 5.0, col.lightened(0.18), col.darkened(0.35))
		p.rect(-r - 6.0, ry - 17.0, r * 2.0 + 12.0, 1.4, col.lightened(0.06))
		p.rect_v(-r, ry + 2.0, r * 2.0, 18.0, Color(0, 0, 0, 0.30), Color(0, 0, 0, 0.0))
		for k in 9:
			p.rect(-r - 6.0 + k * (r * 2.0 + 11.0) / 8.0, ry - 17.0, 1.4, 15.0, col.lightened(0.02))
	for k in 5:
		p.rect(rng.randf_range(-r * 0.8, r * 0.7), -h * rng.randf_range(0.1, 0.9), 7.0, 3.0, Color(lamp.r, lamp.g, lamp.b, 0.75))
	BackdropProps.beacon(p, 0.0, -h - 57.0, Color(1.0, 0.30, 0.22), col, 1.1, 0.0)
	BackdropProps.truss_h(p, 128.0, -252.0, 120.0, 20.0, 24.0, 4.0, col.darkened(0.05))
	BackdropProps.truss_h(p, -246.0, -196.0, 120.0, 20.0, 24.0, 4.0, col.darkened(0.05))
	p.pop()
