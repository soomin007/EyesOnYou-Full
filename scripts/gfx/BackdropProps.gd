class_name BackdropProps
extends RefCounted

# 배경 소품 모음. MeshPainter 위에 그린다. 여러 맵 계열이 함께 쓰는 것만 여기 두고, 한 계열만 쓰는 소품은 그 계열 파일에 둔다.
#
# 음영 규칙(모든 소품 공통): 빛은 위에서 온다. 윗변에 얇은 밝은 선, 아래로 갈수록 어둡게, 겹치는 자리 아래에 그늘.
# 색은 부르는 쪽이 준다. 안개와 시차는 MeshPainter 상태(p.fog, p.depth)를 따른다.
# 난수가 필요한 소품은 rng 를 받는다(전역 난수 금지).

const CLEAR: Color = Color(0, 0, 0, 0)

# 높은 물건 꼭대기의 표시등. 붉은색과 주황은 위험 신호라서 배경에 쓰지 않는다.
const WARN: Color = Color(1.0, 0.76, 0.46)

static func _a(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

# 질감을 잠깐 바꿔 그린다. 창문, 등, 전선처럼 매끈해야 하는 것은 0 으로.
static func _with_grain(p: MeshPainter, g: float, body: Callable) -> void:
	var keep: float = p.grain
	p.grain = g
	body.call()
	p.grain = keep

# 아래로 옅어지는 그늘. 처마, 발판, 상자 밑에 깐다.
static func shade_below(p: MeshPainter, x: float, y: float, w: float, h: float, a: float = 0.45) -> void:
	p.rect_v(x, y, w, h, Color(0, 0, 0, a), CLEAR)

# ── 배관과 설비 ───────────────────────────────────────────

# 가로 배관. y 는 중심선, r 은 반지름.
static func tube_h(p: MeshPainter, x: float, y: float, w: float, r: float, col: Color) -> void:
	var hi: Color = col.lightened(0.24)
	p.rect_v(x, y - r, w, r * 0.5, col.darkened(0.22), hi)
	p.rect_v(x, y - r * 0.5, w, r * 0.55, hi, col)
	p.rect_v(x, y + r * 0.05, w, r * 0.95, col, col.darkened(0.62))

static func tube_v(p: MeshPainter, x: float, y: float, h: float, r: float, col: Color) -> void:
	var hi: Color = col.lightened(0.22)
	p.rect_h(x - r, y, r * 0.5, h, col.darkened(0.30), hi)
	p.rect_h(x - r * 0.5, y, r * 0.55, h, hi, col)
	p.rect_h(x + r * 0.05, y, r * 0.95, h, col, col.darkened(0.58))

# 누운 원통의 끝을 막는 접시 모양 마감. x 는 원통 끝, bulge 는 불룩한 길이, side = +1 이면 오른쪽 끝.
static func dome_h(p: MeshPainter, x: float, y: float, r: float, bulge: float, side: float, col: Color) -> void:
	var stops: Array = [[-1.0, col.darkened(0.22)], [-0.5, col.lightened(0.24)], [0.05, col], [1.0, col.darkened(0.62)]]
	var n: int = 18
	var px: float = 0.0
	var py: float = y - r
	var pc: Color = col.darkened(0.22)
	for k in n:
		var v: float = -cos(PI * float(k + 1) / float(n))
		var cc: Color = pc
		for j in 3:
			var s0: Array = stops[j]
			var s1: Array = stops[j + 1]
			if v <= float(s1[0]):
				cc = (s0[1] as Color).lerp(s1[1], (v - float(s0[0])) / (float(s1[0]) - float(s0[0])))
				break
		var nx: float = side * bulge * sqrt(maxf(0.0, 1.0 - v * v))
		var ny: float = y + v * r
		p.quad(Vector2(x, py), Vector2(x + px, py), Vector2(x + nx, ny), Vector2(x, ny), pc, pc.darkened(0.30), cc.darkened(0.30), cc)
		px = nx
		py = ny
		pc = cc

# 배관 이음매(볼트 달린 원반을 옆에서 본 모습)
static func flange_h(p: MeshPainter, x: float, y: float, r: float, col: Color) -> void:
	tube_h(p, x - 4.0, y, 3.0, r * 1.32, col.lightened(0.05))
	tube_h(p, x + 1.0, y, 3.0, r * 1.32, col.lightened(0.05))
	p.rect(x - 1.0, y - r * 1.2, 2.0, r * 2.4, Color(0, 0, 0, 0.55))

static func flange_v(p: MeshPainter, x: float, y: float, r: float, col: Color) -> void:
	tube_v(p, x, y - 4.0, 3.0, r * 1.32, col.lightened(0.05))
	tube_v(p, x, y + 1.0, 3.0, r * 1.32, col.lightened(0.05))
	p.rect(x - r * 1.2, y - 1.0, r * 2.4, 2.0, Color(0, 0, 0, 0.55))

# 90도 꺾임. from 쪽(가로)에서 들어와 dir_y(+1 아래, -1 위)로 나간다. side = +1 이면 오른쪽 끝에서 꺾인다.
static func elbow(p: MeshPainter, at: Vector2, r: float, bend: float, side: float, dir_y: float, col: Color) -> void:
	var c: Vector2 = at + Vector2(0.0, dir_y * bend)
	var n: int = 9
	for k in n:
		var t0: float = float(k) / n
		var t1: float = float(k + 1) / n
		var a0: float = -dir_y * PI * 0.5 + side * dir_y * t0 * PI * 0.5
		var a1: float = -dir_y * PI * 0.5 + side * dir_y * t1 * PI * 0.5
		var d0: Vector2 = Vector2.from_angle(a0)
		var d1: Vector2 = Vector2.from_angle(a1)
		for j in 3:
			var o0: float = [-1.0, -0.35, 0.25][j] * r
			var o1: float = [-0.35, 0.25, 1.0][j] * r
			var c0: Color = [col.darkened(0.45), col, col.lightened(0.22)][j]
			var c1: Color = [col, col.lightened(0.22), col.darkened(0.25)][j]
			p.quad(c + d0 * (bend + o0), c + d1 * (bend + o0), c + d1 * (bend + o1), c + d0 * (bend + o1), c0, c0, c1, c1)

static func valve(p: MeshPainter, x: float, y: float, r: float, col: Color) -> void:
	p.rect_h(x - 2.0, y - r * 1.9, 4.0, r * 1.9, col.lightened(0.1), col.darkened(0.4))
	p.ring(Vector2(x, y - r * 2.0), r * 0.72, r, col.lightened(0.12), 20)
	for k in 3:
		var d: Vector2 = Vector2.from_angle(PI * float(k) / 3.0 + 0.3) * r * 0.8
		p.line(Vector2(x, y - r * 2.0) - d, Vector2(x, y - r * 2.0) + d, r * 0.16, col)
	p.disc(Vector2(x, y - r * 2.0), r * 0.2, col.lightened(0.3))

# 네모난 환기 덕트
static func duct_h(p: MeshPainter, x: float, y: float, w: float, h: float, col: Color, seam: float = 96.0) -> void:
	p.rect_v(x, y, w, h, col.lightened(0.10), col.darkened(0.42))
	p.rect(x, y, w, 2.0, col.lightened(0.32))
	p.rect(x, y + h - 2.0, w, 2.0, Color(0, 0, 0, 0.45))
	var sx: float = x + seam * 0.6
	while sx < x + w - 6.0:
		p.rect_v(sx - 3.0, y - 3.0, 6.0, h + 6.0, col.lightened(0.20), col.darkened(0.30))
		p.rect(sx + 3.0, y, 2.0, h, Color(0, 0, 0, 0.35))
		sx += seam
	shade_below(p, x, y + h, w, h * 0.5, 0.30)

# 천장 전선 받침과 늘어진 전선 다발
static func cable_tray(p: MeshPainter, x: float, y: float, w: float, col: Color, rng: RandomNumberGenerator, drops: int = 3) -> void:
	for k in 4:
		p.cable(Vector2(x, y - 3.0 - k * 2.2), Vector2(x + w, y - 2.0 - k * 2.0), rng.randf_range(1.0, 5.0), 2.0, col.darkened(0.55 - 0.08 * k), 10)
	p.rect_v(x, y, w, 5.0, col.lightened(0.18), col.darkened(0.35))
	var rx: float = x + 14.0
	while rx < x + w:
		p.rect(rx, y - 9.0, 2.0, 11.0, col.darkened(0.25))
		rx += 46.0
	for k in drops:
		var dx: float = rng.randf_range(x + 20.0, x + w - 60.0)
		p.cable(Vector2(dx, y + 3.0), Vector2(dx + rng.randf_range(26.0, 70.0), y + 2.0), rng.randf_range(10.0, 34.0), 1.8, col.darkened(0.60), 12)

# ── 뼈대 ──────────────────────────────────────────────────

# H 형강 기둥. 등간격으로 세우지 말 것(간격과 굵기를 섞는다).
static func beam_v(p: MeshPainter, x: float, y: float, w: float, h: float, col: Color) -> void:
	p.rect_h(x, y, w * 0.22, h, col.lightened(0.16), col.darkened(0.05))
	p.rect_h(x + w * 0.22, y, w * 0.56, h, col.darkened(0.48), col.darkened(0.30))
	p.rect_h(x + w * 0.78, y, w * 0.22, h, col.lightened(0.04), col.darkened(0.35))
	p.rect_v(x - w * 0.22, y + h - 10.0, w * 1.44, 10.0, col.lightened(0.08), col.darkened(0.4))
	for k in 2:
		p.disc(Vector2(x - w * 0.06 + k * w * 1.12, y + h - 13.0), 2.2, col.lightened(0.22))

static func beam_h(p: MeshPainter, x: float, y: float, w: float, h: float, col: Color) -> void:
	p.rect_v(x, y, w, h * 0.24, col.lightened(0.22), col)
	p.rect_v(x, y + h * 0.24, w, h * 0.50, col.darkened(0.42), col.darkened(0.30))
	p.rect_v(x, y + h * 0.74, w, h * 0.26, col.darkened(0.02), col.darkened(0.45))

# 삼각 트러스(지붕, 다리, 크레인)
static func truss_h(p: MeshPainter, x: float, y: float, w: float, h: float, bay: float, t: float, col: Color) -> void:
	var n: int = maxi(1, int(round(w / bay)))
	var b: float = w / float(n)
	for k in n:
		var x0: float = x + k * b
		var up: bool = k % 2 == 0
		p.line(Vector2(x0, y + (h if up else 0.0)), Vector2(x0 + b, y + (0.0 if up else h)), t * 0.62, col.darkened(0.18))
		p.rect(x0 - t * 0.25, y, t * 0.5, h, col.darkened(0.28))
	beam_h(p, x, y - t * 0.5, w, t, col)
	beam_h(p, x, y + h - t * 0.5, w, t, col)
	for k in n + 1:
		p.rect(x + k * b - t * 0.7, y - t * 0.7, t * 1.4, t * 1.4, col.darkened(0.08))
		p.rect(x + k * b - t * 0.7, y + h - t * 0.7, t * 1.4, t * 1.4, col.darkened(0.12))

static func railing(p: MeshPainter, x: float, y: float, w: float, h: float, col: Color, gap: float = 74.0) -> void:
	var px: float = x
	while px <= x + w:
		p.rect_h(px, y - h, 3.0, h, col.lightened(0.10), col.darkened(0.3))
		px += gap
	p.rect_v(x, y - h, w, 4.0, col.lightened(0.30), col.darkened(0.15))
	p.rect_v(x, y - h * 0.52, w, 2.5, col.lightened(0.08), col.darkened(0.3))

static func ladder(p: MeshPainter, x: float, y: float, h: float, w: float, col: Color) -> void:
	p.rect_h(x, y, 3.0, h, col.lightened(0.18), col.darkened(0.3))
	p.rect_h(x + w - 3.0, y, 3.0, h, col.lightened(0.05), col.darkened(0.4))
	var ry: float = y + 8.0
	while ry < y + h:
		p.rect_v(x + 3.0, ry, w - 6.0, 2.5, col.lightened(0.14), col.darkened(0.35))
		ry += 14.0

# 철망 울타리
static func fence(p: MeshPainter, x: float, y: float, w: float, h: float, col: Color, post_gap: float = 150.0, barbed: bool = true) -> void:
	var s: float = 13.0
	var k: float = -h
	while k < w:
		var a: Vector2 = Vector2(x + maxf(0.0, k), y - h + maxf(0.0, -k))
		var b: Vector2 = Vector2(x + minf(w, k + h), y - h + minf(h, w - k))
		p.line(a, b, 1.0, _a(col, 0.42))
		p.line(Vector2(x + minf(w, k + h), y - h + maxf(0.0, k + h - w)), Vector2(x + maxf(0.0, k), y - maxf(0.0, -k) ), 1.0, _a(col, 0.30))
		k += s
	p.rect(x, y - h, w, 2.5, col.lightened(0.15))
	# 기둥 간격을 섞는다. 고르면 세로줄 무늬로 읽힌다.
	var px: float = x
	var n: int = int(absf(x) * 0.37)
	while px <= x + w + 1.0:
		tube_v(p, px, y - h - 6.0, h + 6.0, 2.6, col)
		if barbed:
			p.line(Vector2(px, y - h - 4.0), Vector2(px + 13.0, y - h - 22.0), 2.6, col.darkened(0.1))
		n += 1
		px += post_gap * [1.0, 1.34, 0.78, 1.16, 0.90][n % 5]
	if px - x - w < post_gap * 0.7:
		tube_v(p, x + w, y - h - 6.0, h + 6.0, 2.6, col)
	if barbed:
		for j in 3:
			p.line(Vector2(x + 4.0 + j * 4.0, y - h - 10.0 - j * 5.5), Vector2(x + w + 4.0 + j * 4.0, y - h - 10.0 - j * 5.5), 1.0, _a(col, 0.55))

# ── 벽 ────────────────────────────────────────────────────

# 크기가 다른 철판을 이어 붙인 벽. 폭과 단을 섞어 등간격 세로줄이 생기지 않게 한다.
static func panel_wall(p: MeshPainter, x: float, y: float, w: float, h: float, col: Color, rng: RandomNumberGenerator, rows: int = 2) -> void:
	p.rect_v(x, y, w, h, col.lightened(0.05), col.darkened(0.30))
	var ry: float = y
	for r in rows:
		var rh: float = h / float(rows) * (rng.randf_range(0.85, 1.15) if r < rows - 1 else 1.0)
		if r == rows - 1:
			rh = y + h - ry
		var px: float = x - rng.randf_range(0.0, 120.0)
		while px < x + w:
			var pw: float = rng.randf_range(110.0, 260.0)
			var x0: float = maxf(x, px)
			var x1: float = minf(x + w, px + pw)
			if x1 - x0 > 4.0:
				var tone: float = rng.randf_range(-0.05, 0.05)
				var c: Color = col.lightened(tone) if tone > 0.0 else col.darkened(-tone)
				p.rect_v(x0 + 1.0, ry + 1.0, x1 - x0 - 2.0, rh - 2.0, _a(c.lightened(0.05), 0.75), _a(c.darkened(0.16), 0.75))
				p.rect(x0 + 1.0, ry + 1.0, x1 - x0 - 2.0, 1.5, _a(col.lightened(0.24), 0.55))
				p.rect(x1 - 1.0, ry, 2.0, rh, Color(0, 0, 0, 0.42))
				if x1 - x0 > 60.0:
					for q in [Vector2(x0 + 7.0, ry + 8.0), Vector2(x1 - 8.0, ry + 8.0), Vector2(x0 + 7.0, ry + rh - 8.0), Vector2(x1 - 8.0, ry + rh - 8.0)]:
						var bp: Vector2 = q
						p.disc(bp, 1.5, _a(col.lightened(0.28), 0.6))
			px += pw
		p.rect(x, ry + rh - 1.0, w, 2.0, Color(0, 0, 0, 0.46))
		ry += rh

# 거푸집 자국이 남은 콘크리트 벽
static func concrete_wall(p: MeshPainter, x: float, y: float, w: float, h: float, col: Color, rng: RandomNumberGenerator) -> void:
	p.rect_v(x, y, w, h, col.lightened(0.04), col.darkened(0.34))
	var ph: float = 118.0
	var row: int = 0
	var cy: float = y
	while cy < y + h:
		var hh: float = minf(ph, y + h - cy)
		var cx: float = x - rng.randf_range(20.0, 180.0)
		while cx < x + w:
			var cw: float = rng.randf_range(190.0, 330.0)
			var x0: float = maxf(x, cx)
			var x1: float = minf(x + w, cx + cw)
			if x1 > x0:
				var t: float = rng.randf_range(-0.045, 0.045)
				p.rect(x0, cy, x1 - x0, hh, _a(col.lightened(t) if t > 0.0 else col.darkened(-t), 0.5))
				p.rect(x1 - 0.75, cy, 1.5, hh, Color(0, 0, 0, 0.30))
				if hh > 60.0:
					for u in [0.18, 0.82]:
						for v in [0.28, 0.76]:
							var q: Vector2 = Vector2(lerpf(cx, cx + cw, u), cy + hh * v)
							if q.x > x0 + 4.0 and q.x < x1 - 4.0:
								p.disc(q, 2.6, Color(0, 0, 0, 0.42))
								p.rect(q.x - 1.5, q.y + 2.0, 3.0, rng.randf_range(4.0, 26.0), Color(0, 0, 0, 0.10))
			cx += cw
		p.rect(x, cy + hh - 1.0, w, 1.5, Color(0, 0, 0, 0.34))
		p.rect(x, cy + hh + 0.5, w, 1.0, _a(col.lightened(0.20), 0.22))
		cy += ph
		row += 1

# 칠이 벗겨져 벽돌이 드러난 자국
static func brick_patch(p: MeshPainter, x: float, y: float, cols: int, rows: int, col: Color, rng: RandomNumberGenerator) -> void:
	for r in rows:
		var edge: int = int(rng.randf_range(0.0, float(cols) * 0.35))
		var edge2: int = int(rng.randf_range(0.0, float(cols) * 0.35))
		for c in range(edge, cols - edge2):
			var bx: float = x + c * 23.0 + (11.5 if r % 2 == 1 else 0.0)
			var t: float = rng.randf_range(-0.16, 0.10)
			var bc: Color = col.lightened(t) if t > 0.0 else col.darkened(-t)
			p.rect_v(bx, y + r * 10.0, 21.0, 8.0, bc.lightened(0.06), bc.darkened(0.18))

static func tile_wall(p: MeshPainter, x: float, y: float, w: float, h: float, tw: float, th: float, col: Color, rng: RandomNumberGenerator, broken: float = 0.05) -> void:
	p.rect_v(x, y, w, h, col.darkened(0.30), col.darkened(0.45))
	var r: int = 0
	var ty: float = y
	while ty < y + h - 1.0:
		var hh: float = minf(th, y + h - ty)
		var tx: float = x - (tw * 0.5 if r % 2 == 1 else 0.0)
		while tx < x + w:
			var x0: float = maxf(x, tx + 1.0)
			var x1: float = minf(x + w, tx + tw - 1.0)
			if x1 - x0 > 2.0 and rng.randf() >= broken:
				var t: float = rng.randf_range(-0.07, 0.05)
				var c: Color = col.lightened(t) if t > 0.0 else col.darkened(-t)
				var k: float = (ty - y) / maxf(1.0, h)
				p.rect_v(x0, ty + 1.0, x1 - x0, hh - 2.0, c.darkened(k * 0.22), c.darkened(0.10 + k * 0.26))
				if rng.randf() < 0.16:
					p.rect(x0 + 2.0, ty + 2.0, (x1 - x0) * 0.4, 1.0, _a(Color.WHITE, 0.10))
			tx += tw
		ty += th
		r += 1

# ── 문과 창 ───────────────────────────────────────────────

# 불 켜진 창. 유리, 창틀, 바깥으로 번지는 빛까지.
static func window_lit(p: MeshPainter, x: float, y: float, w: float, h: float, light: Color, frame: Color, cols: int = 2, rows: int = 1, power: float = 1.0) -> void:
	_with_grain(p, 0.0, func() -> void:
		p.rect(x - 4.0, y - 4.0, w + 8.0, h + 8.0, frame.darkened(0.35))
		p.rect_v(x, y, w, h, light.lerp(Color.WHITE, 0.18), light.darkened(0.28))
		for c in range(1, cols):
			p.rect(x + w * c / cols - 1.5, y, 3.0, h, frame.darkened(0.2))
		for r in range(1, rows):
			p.rect(x, y + h * r / rows - 1.5, w, 3.0, frame.darkened(0.2))
		p.rect(x - 6.0, y + h + 3.0, w + 12.0, 4.0, frame.lightened(0.2))
		p.begin_light()
		p.glow(Vector2(x + w * 0.5, y + h * 0.5), w * 1.25 + 26.0, h * 1.1 + 30.0, _a(light, 0.22 * power))
		p.end_light())

static func window_dark(p: MeshPainter, x: float, y: float, w: float, h: float, sky: Color, frame: Color, cols: int = 2, rows: int = 1) -> void:
	_with_grain(p, 0.0, func() -> void:
		p.rect(x - 4.0, y - 4.0, w + 8.0, h + 8.0, frame.darkened(0.35))
		p.rect_v(x, y, w, h, sky.darkened(0.25), sky.darkened(0.6))
		if int(absf(x) * 0.61 + absf(y) * 0.29) % 3 == 0:
			p.quad(Vector2(x + w * 0.10, y + h), Vector2(x + w * 0.42, y), Vector2(x + w * 0.60, y), Vector2(x + w * 0.28, y + h), _a(Color.WHITE, 0.03), _a(Color.WHITE, 0.08), _a(Color.WHITE, 0.08), _a(Color.WHITE, 0.02))
		for c in range(1, cols):
			p.rect(x + w * c / cols - 1.5, y, 3.0, h, frame.darkened(0.2))
		for r in range(1, rows):
			p.rect(x, y + h * r / rows - 1.5, w, 3.0, frame.darkened(0.2))
		p.rect(x - 6.0, y + h + 3.0, w + 12.0, 4.0, frame.lightened(0.15)))

static func door_steel(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color, lamp: Color = CLEAR) -> void:
	var y: float = base_y - h
	p.rect(x - 7.0, y - 7.0, w + 14.0, h + 7.0, col.darkened(0.45))
	p.rect(x - 7.0, y - 7.0, w + 14.0, 2.0, col.lightened(0.24))
	p.rect_v(x, y, w, h, col.lightened(0.10), col.darkened(0.22))
	p.rect_v(x + 6.0, y + 8.0, w - 12.0, h * 0.34, col.darkened(0.12), col.darkened(0.28))
	p.rect_v(x + 6.0, y + h * 0.50, w - 12.0, h * 0.42, col.darkened(0.12), col.darkened(0.30))
	p.rect(x + 6.0, y + h * 0.50, w - 12.0, 1.5, Color(0, 0, 0, 0.4))
	p.rect(x + w - 13.0, y + h * 0.43, 7.0, 3.0, col.lightened(0.45))
	if lamp.a > 0.0:
		p.rect(x + w * 0.5 - 11.0, y - 20.0, 22.0, 6.0, col.darkened(0.2))
		p.begin_light()
		p.rect(x + w * 0.5 - 9.0, y - 15.0, 18.0, 3.0, _a(lamp, 0.95))
		p.glow(Vector2(x + w * 0.5, y - 12.0), 40.0, 22.0, _a(lamp, 0.55))
		p.shaft(Vector2(x + w * 0.5, y - 14.0), PI * 0.5, h + 14.0, 20.0, w * 2.1, _a(lamp, 0.20))
		p.glow(Vector2(x + w * 0.5, base_y + 2.0), w * 1.2, 12.0, _a(lamp, 0.24))
		p.end_light()

# 골판 셔터
static func shutter(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color, open_h: float = 0.0) -> void:
	var y: float = base_y - h
	p.rect(x - 10.0, y - 20.0, w + 20.0, h + 20.0, col.darkened(0.5))
	p.rect_v(x - 10.0, y - 20.0, w + 20.0, 20.0, col.lightened(0.12), col.darkened(0.3))
	p.rect(x, y, w, h, Color(0.01, 0.012, 0.018))
	var sy: float = y
	while sy < base_y - open_h - 1.0:
		var sh: float = minf(9.0, base_y - open_h - sy)
		p.rect_v(x, sy, w, sh * 0.45, col.lightened(0.14), col.darkened(0.05))
		p.rect_v(x, sy + sh * 0.45, w, sh * 0.55, col.darkened(0.12), col.darkened(0.45))
		sy += 9.0
	p.rect_v(x, base_y - open_h - 7.0, w, 7.0, col.lightened(0.26), col.darkened(0.3))

# ── 등 ────────────────────────────────────────────────────

# 천장 형광등. pool_y 는 빛이 고이는 바닥 높이, faulty 에 0~1 을 주면 가끔 어두워지는 낡은 등이 된다.
static func tube_lamp(p: MeshPainter, x: float, y: float, w: float, light: Color, housing: Color, pool_y: float, power: float = 1.0, hang: float = 0.0, faulty: float = -1.0) -> void:
	if hang > 0.0:
		p.rect(x + w * 0.18, y - hang, 1.5, hang, housing.darkened(0.3))
		p.rect(x + w * 0.82, y - hang, 1.5, hang, housing.darkened(0.3))
	p.rect_v(x - 7.0, y - 9.0, w + 14.0, 11.0, housing.darkened(0.12), housing.darkened(0.62))
	p.rect_v(x - 7.0, y + 1.0, 7.0, 6.0, housing.darkened(0.30), housing.darkened(0.66))
	p.rect_v(x + w, y + 1.0, 7.0, 6.0, housing.darkened(0.30), housing.darkened(0.66))
	p.begin_light(MeshPainter.FAULTY if faulty >= 0.0 else MeshPainter.STEADY, maxf(0.0, faulty))
	p.rect_v(x, y, w, 6.0, _a(light.lerp(Color.WHITE, 0.40), 0.92 * minf(1.0, power)), _a(light, 0.66 * minf(1.0, power)))
	p.glow(Vector2(x + w * 0.5, y + 3.0), w * 0.85 + 20.0, 30.0, _a(light, 0.42 * power))
	p.shaft(Vector2(x + w * 0.5, y + 3.0), PI * 0.5, maxf(40.0, pool_y - y), w * 1.05, w * 2.7, _a(light, 0.17 * power), 1.3, 0.9)
	p.glow(Vector2(x + w * 0.5, pool_y + 3.0), w * 1.45, 16.0, _a(light, 0.30 * power))
	p.end_light()

# 갓 달린 매달린 등(공장, 창고)
static func pendant_lamp(p: MeshPainter, x: float, y_top: float, drop: float, light: Color, col: Color, pool_y: float, power: float = 1.0, spread: float = 330.0) -> void:
	var y: float = y_top + drop
	p.rect(x - 1.0, y_top, 2.0, drop, col.darkened(0.45))
	p.poly_v(PackedVector2Array([Vector2(x - 7.0, y - 8.0), Vector2(x + 7.0, y - 8.0), Vector2(x + 24.0, y + 8.0), Vector2(x - 24.0, y + 8.0)]), y - 8.0, col.lightened(0.20), y + 8.0, col.darkened(0.25), 1.0)
	p.begin_light()
	p.glow(Vector2(x, y + 9.0), 20.0, 7.0, _a(light.lerp(Color.WHITE, 0.6), 0.95), 1.2)
	p.glow(Vector2(x, y + 10.0), 74.0, 44.0, _a(light, 0.40 * power))
	p.shaft(Vector2(x, y + 8.0), PI * 0.5, maxf(40.0, pool_y - y), 40.0, spread, _a(light, 0.24 * power), 1.5, 1.0)
	p.glow(Vector2(x, pool_y + 4.0), spread * 0.62, 20.0, _a(light, 0.36 * power))
	p.end_light()

static func street_lamp(p: MeshPainter, x: float, base_y: float, h: float, dir: float, light: Color, col: Color, power: float = 1.0) -> void:
	tube_v(p, x, base_y - h, h, 3.6, col)
	p.rect_v(x - 8.0, base_y - 26.0, 16.0, 26.0, col.lightened(0.06), col.darkened(0.4))
	p.path(PackedVector2Array([Vector2(x, base_y - h), Vector2(x + dir * 9.0, base_y - h - 15.0), Vector2(x + dir * 28.0, base_y - h - 21.0), Vector2(x + dir * 52.0, base_y - h - 21.0)]), 4.5, col)
	var hx: float = x + dir * 60.0
	var hy: float = base_y - h - 19.0
	p.poly(PackedVector2Array([Vector2(hx - 18.0, hy - 5.0), Vector2(hx + 18.0, hy - 4.0), Vector2(hx + 15.0, hy + 3.0), Vector2(hx - 15.0, hy + 3.0)]), col.lightened(0.10), 1.0)
	p.begin_light()
	p.glow(Vector2(hx, hy + 4.0), 17.0, 5.0, _a(light.lerp(Color.WHITE, 0.6), 1.0), 1.1)
	p.glow(Vector2(hx, hy + 5.0), 70.0, 44.0, _a(light, 0.45 * power))
	p.shaft(Vector2(hx, hy + 3.0), PI * 0.5, base_y - hy, 28.0, 330.0, _a(light, 0.26 * power), 1.5, 1.0)
	p.glow(Vector2(hx, base_y + 5.0), 220.0, 22.0, _a(light, 0.40 * power))
	p.end_light()

# 경고등. 셰이더가 천천히 맥동시킨다. 여러 개를 두면 phase 를 다르게 준다.
static func beacon(p: MeshPainter, x: float, y: float, light: Color, col: Color, power: float = 1.0, phase: float = 0.0) -> void:
	p.rect_v(x - 7.0, y - 3.0, 14.0, 5.0, col.lightened(0.1), col.darkened(0.4))
	p.poly(PackedVector2Array([Vector2(x - 5.0, y - 3.0), Vector2(x - 4.0, y - 11.0), Vector2(x + 4.0, y - 11.0), Vector2(x + 5.0, y - 3.0)]), light.darkened(0.25), 1.0)
	p.begin_light(MeshPainter.PULSE, phase)
	p.glow(Vector2(x, y - 7.0), 8.0, 7.0, _a(light.lerp(Color.WHITE, 0.4), 0.9), 1.2)
	p.glow(Vector2(x, y - 7.0), 58.0, 46.0, _a(light, 0.42 * power))
	p.end_light()

# 바닥이나 벽에 떨어지는 비스듬한 창빛
static func window_beam(p: MeshPainter, x: float, y: float, w: float, h: float, slant: float, light: Color, power: float = 1.0) -> void:
	p.begin_light()
	p.quad(Vector2(x, y), Vector2(x + w, y), Vector2(x + w + slant, y + h), Vector2(x + slant, y + h), _a(light, 0.20 * power), _a(light, 0.20 * power), _a(light, 0.0), _a(light, 0.0))
	p.end_light()

# ── 물건 ──────────────────────────────────────────────────

static func crate(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color) -> void:
	var y: float = base_y - h
	p.rect_v(x, y, w, h, col.lightened(0.08), col.darkened(0.30))
	var n: int = maxi(2, int(h / 15.0))
	for k in range(1, n):
		p.rect(x, y + h * k / n, w, 1.5, Color(0, 0, 0, 0.35))
	for bx in [x, x + w - 6.0]:
		p.rect_h(float(bx), y, 6.0, h, col.lightened(0.18), col.darkened(0.12))
	p.rect(x, y, w, 2.0, col.lightened(0.32))
	p.rect(x, base_y - 2.0, w, 2.0, Color(0, 0, 0, 0.5))

static func barrel(p: MeshPainter, x: float, base_y: float, col: Color, s: float = 1.0) -> void:
	var w: float = 30.0 * s
	var h: float = 42.0 * s
	tube_v(p, x + w * 0.5, base_y - h, h, w * 0.5, col)
	for v in [0.02, 0.34, 0.66, 0.95]:
		p.rect(x - 1.0, base_y - h + h * float(v), w + 2.0, 2.5 * s, _a(col.lightened(0.22), 0.8))
		p.rect(x - 1.0, base_y - h + h * float(v) + 2.5 * s, w + 2.0, 1.5 * s, Color(0, 0, 0, 0.35))

# 화물 컨테이너(골판 옆면)
static func container(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color) -> void:
	var y: float = base_y - h
	p.rect_v(x, y, w, h, col, col.darkened(0.35))
	var gx: float = x + 9.0
	while gx < x + w - 12.0:
		p.rect_h(gx, y + 7.0, 5.0, h - 14.0, _a(col.lightened(0.20), 0.75), _a(col.darkened(0.1), 0.2))
		p.rect_h(gx + 5.0, y + 7.0, 6.0, h - 14.0, Color(0, 0, 0, 0.30), Color(0, 0, 0, 0.05))
		gx += 14.0
	p.rect_v(x, y, w, 7.0, col.lightened(0.26), col.darkened(0.10))
	p.rect_v(x, base_y - 7.0, w, 7.0, col.darkened(0.15), col.darkened(0.55))
	for bx in [x, x + w - 8.0]:
		p.rect_h(float(bx), y, 8.0, h, col.lightened(0.16), col.darkened(0.20))
		p.rect(float(bx), y, 8.0, 8.0, col.lightened(0.05))
		p.rect(float(bx), base_y - 8.0, 8.0, 8.0, col.darkened(0.3))

# 짐이 놓인 창고 선반
static func shelf_rack(p: MeshPainter, x: float, base_y: float, w: float, h: float, levels: int, steel: Color, goods: Array, rng: RandomNumberGenerator, fill: float = 0.8) -> void:
	p.rect(x, base_y - h, w, h, Color(0, 0, 0, 0.42))
	var lh: float = h / float(levels)
	for l in levels:
		var fy: float = base_y - lh * l - (6.0 if l > 0 else 0.0)
		var gx: float = x + rng.randf_range(8.0, 20.0)
		while gx < x + w - 34.0:
			var gw: float = rng.randf_range(26.0, 74.0)
			gw = minf(gw, x + w - 10.0 - gx)
			if rng.randf() < fill and gw > 18.0:
				var gc: Color = goods[rng.randi_range(0, goods.size() - 1)]
				crate(p, gx, fy, gw, rng.randf_range(lh * 0.36, lh * 0.78), gc)
			gx += gw + rng.randf_range(3.0, 14.0)
		shade_below(p, x, base_y - lh * (l + 1) + 2.0, w, lh * 0.5, 0.55)
		if l > 0:
			p.rect_v(x, fy, w, 7.0, steel.lightened(0.16), steel.darkened(0.30))
	for ux in [x - 3.0, x + w * 0.5 - 3.0, x + w - 4.0]:
		p.rect_h(float(ux), base_y - h - 10.0, 7.0, h + 10.0, steel.lightened(0.10), steel.darkened(0.40))

# 서버 랙 한 대. 표시등은 셰이더가 하나씩 따로 깜빡인다.
static func server_rack(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color, leds: Array, rng: RandomNumberGenerator, power: float = 1.0) -> void:
	var y: float = base_y - h
	p.rect_h(x, y, w, h, col.lightened(0.05), col.darkened(0.22))
	p.rect(x, y, w, 3.0, col.lightened(0.26))
	p.rect(x + 4.0, y + 7.0, w - 8.0, h - 14.0, Color(0.008, 0.012, 0.018, 0.92))
	var uy: float = y + 10.0
	while uy < base_y - 16.0:
		var uh: float = [8.0, 8.0, 12.0, 18.0][rng.randi_range(0, 3)]
		if uy + uh > base_y - 9.0:
			break
		var uc: Color = col.darkened(rng.randf_range(0.18, 0.45))
		p.rect_v(x + 6.0, uy, w - 12.0, uh - 2.0, uc.lightened(0.08), uc.darkened(0.25))
		p.rect(x + 6.0, uy, w - 12.0, 1.0, _a(col.lightened(0.3), 0.35))
		if rng.randf() < 0.75:
			var n: int = rng.randi_range(1, 5)
			for k in n:
				var lc: Color = leds[rng.randi_range(0, leds.size() - 1)]
				var lx: float = x + 10.0 + k * 5.0
				if lx < x + w - 10.0:
					p.begin_light(MeshPainter.LED if rng.randf() < 0.55 else MeshPainter.STEADY, rng.randf())
					p.rect(lx, uy + uh * 0.5 - 2.0, 2.4, 2.4, _a(lc, 0.95 * power))
					p.glint(Vector2(lx + 1.2, uy + uh * 0.5 - 0.8), 6.0, _a(lc, 0.34 * power))
			p.end_light()
		uy += uh + 1.0
	p.rect(x + w - 1.5, y, 1.5, h, Color(0, 0, 0, 0.5))

static func monitor(p: MeshPainter, x: float, y: float, w: float, h: float, screen: Color, frame: Color, rng: RandomNumberGenerator, power: float = 1.0) -> void:
	var keep: float = p.grain
	p.grain = 0.0
	p.rect(x - 3.0, y - 3.0, w + 6.0, h + 6.0, frame.darkened(0.3))
	p.rect(x - 3.0, y - 3.0, w + 6.0, 1.0, frame.lightened(0.3))
	p.rect_v(x, y, w, h, screen.darkened(0.66), screen.darkened(0.82))
	p.begin_light()
	var m: float = minf(w, h) * 0.12
	var ix: float = x + m
	var iy: float = y + m
	var iw: float = w - m * 2.0
	var ih: float = h - m * 2.0
	match rng.randi_range(0, 4):
		0:   # 기록이 흐르는 화면
			var ly: float = iy
			while ly < iy + ih - 2.0:
				p.rect(ix + (iw * 0.08 if rng.randf() < 0.4 else 0.0), ly, iw * rng.randf_range(0.15, 0.80), 1.5, _a(screen, rng.randf_range(0.25, 0.60) * power))
				ly += 5.0
		1:   # 막대 그래프
			var n: int = maxi(5, int(iw / 9.0))
			for k in n:
				var bh: float = ih * rng.randf_range(0.12, 0.92)
				p.rect(ix + iw * k / n, iy + ih - bh, iw / n * 0.62, bh, _a(screen, 0.42 * power))
			p.rect(ix, iy + ih, iw, 1.0, _a(screen, 0.7 * power))
		2:   # 파형 두 줄
			for row in 2:
				var pts: PackedVector2Array = PackedVector2Array()
				var n2: int = maxi(8, int(iw / 7.0))
				for k in n2 + 1:
					var spike: float = rng.randf_range(-1.0, 1.0) * (0.42 if rng.randf() < 0.22 else 0.08)
					pts.append(Vector2(ix + iw * k / n2, iy + ih * (0.28 + 0.46 * row + spike * 0.5)))
				p.path(pts, 1.5, _a(screen, (0.75 - 0.35 * row) * power))
		3:   # 시설 평면도
			var cx: float = ix
			while cx < ix + iw - 8.0:
				var rw: float = rng.randf_range(0.14, 0.30) * iw
				var rh: float = rng.randf_range(0.30, 0.85) * ih
				rw = minf(rw, ix + iw - cx)
				for e in [[cx, iy + ih - rh, rw, 1.2], [cx, iy + ih - rh, 1.2, rh], [cx + rw - 1.2, iy + ih - rh, 1.2, rh], [cx, iy + ih - 1.2, rw, 1.2]]:
					p.rect(float(e[0]), float(e[1]), float(e[2]), float(e[3]), _a(screen, 0.55 * power))
				if rng.randf() < 0.45:
					p.rect(cx + 2.0, iy + ih - rh + 2.0, rw - 4.0, rh - 4.0, _a(screen, 0.16 * power))
				cx += rw
			p.rect(ix + iw * rng.randf_range(0.2, 0.8), iy + ih * 0.7, 3.0, 3.0, Color(1.0, 0.72, 0.34, 0.9 * power))
		_:   # 감시 카메라 화면. 복도가 어둡게 비친다.
			var g: Color = screen.lerp(Color(0.6, 0.66, 0.68), 0.6)
			p.rect_v(x, y, w, h, _a(g, 0.05 * power), _a(g, 0.20 * power))
			var v: Vector2 = Vector2(x + w * rng.randf_range(0.35, 0.65), y + h * 0.42)
			for corner in [Vector2(x, y), Vector2(x + w, y), Vector2(x, y + h), Vector2(x + w, y + h)]:
				p.line(corner, v, 1.2, _a(g, 0.34 * power), _a(g, 0.05 * power))
			p.rect(v.x - w * 0.06, v.y - h * 0.09, w * 0.12, h * 0.18, _a(g, 0.42 * power))
	p.glow(Vector2(x + w * 0.5, y + h * 0.5), w * 0.95, h * 0.95, _a(screen, 0.15 * power))
	p.end_light()
	p.grain = keep

# 세로 탱크
static func tank(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color) -> void:
	var y: float = base_y - h
	var dome: PackedVector2Array = PackedVector2Array()
	for k in 13:
		var a: float = PI + PI * float(k) / 12.0
		dome.append(Vector2(x + w * 0.5 + cos(a) * w * 0.5, y + sin(a) * w * 0.16))
	p.poly_v(dome, y - w * 0.16, col.lightened(0.30), y, col.darkened(0.05), 1.0)
	tube_v(p, x + w * 0.5, y, h, w * 0.5, col)
	for v in [0.22, 0.55, 0.86]:
		p.rect_v(x - 1.0, y + h * float(v), w + 2.0, 5.0, _a(col.lightened(0.20), 0.7), _a(col.darkened(0.4), 0.7))
	p.rect_v(x - 6.0, base_y - 9.0, w + 12.0, 9.0, col.darkened(0.2), col.darkened(0.6))

# 부서진 콘크리트 더미
static func rubble(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color, rng: RandomNumberGenerator, rebar: bool = true) -> void:
	# 더미의 등고선. 가운데가 높고 양끝으로 흩어진다.
	var peak: float = rng.randf_range(0.36, 0.64)
	var mound: PackedVector2Array = PackedVector2Array([Vector2(x, base_y)])
	for k in 9:
		var t: float = float(k + 1) / 10.0
		var d: float = (t / peak) if t < peak else ((1.0 - t) / (1.0 - peak))
		mound.append(Vector2(x + w * t, base_y - h * pow(d, 1.25) * rng.randf_range(0.74, 0.94)))
	mound.append(Vector2(x + w, base_y))
	if rebar:
		for k in maxi(2, int(w / 70.0)):
			var at: Vector2 = mound[rng.randi_range(3, 7)]
			var tip: Vector2 = at + Vector2(rng.randf_range(-26.0, 26.0), -rng.randf_range(16.0, 40.0))
			p.path(PackedVector2Array([at + Vector2(0.0, 12.0), at.lerp(tip, 0.55) + Vector2(4.0, 0.0), tip]), 1.8, Color(0.24, 0.15, 0.11))
	p.poly_v(mound, base_y - h, col.darkened(0.30), base_y, col.darkened(0.66), 1.0)
	var n: int = maxi(7, int(w / 11.0))
	for k in n:
		var t: float = (float(k) + rng.randf()) / float(n)
		var d: float = (t / peak) if t < peak else ((1.0 - t) / (1.0 - peak))
		var s: float = rng.randf_range(8.0, 22.0)
		var c0: Vector2 = Vector2(x + w * t, base_y - maxf(s * 0.3, h * pow(d, 1.25) * rng.randf_range(0.15, 0.92)))
		var pts: PackedVector2Array = PackedVector2Array()
		var m: int = rng.randi_range(5, 7)
		var a0: float = rng.randf_range(0.0, TAU)
		for j in m:
			pts.append(c0 + Vector2.from_angle(a0 + TAU * float(j) / float(m)) * s * rng.randf_range(0.65, 1.0) * Vector2(1.0, 0.72))
		var c: Color = col.darkened(rng.randf_range(0.0, 0.25))
		p.poly_v(pts, c0.y - s * 0.6, c.lightened(0.16), c0.y + s * 0.6, c.darkened(0.42), 0.8)

# 사선 경고 띠
static func hazard_band(p: MeshPainter, x: float, y: float, w: float, h: float, a: Color, b: Color, step: float = 14.0) -> void:
	p.rect(x, y, w, h, b)
	var k: float = x - h
	while k < x + w:
		var q: PackedVector2Array = PackedVector2Array([Vector2(k, y + h), Vector2(k + h, y), Vector2(k + h + step * 0.5, y), Vector2(k + step * 0.5, y + h)])
		var clip: Array[PackedVector2Array] = Geometry2D.intersect_polygons(q, PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]))
		for c in clip:
			p.poly(c, a)
		k += step

# 가설 비계. 발판 아래 다리와 가새. 뒤가 비쳐 보여 지나갈 수 있는 것으로 읽힌다.
static func scaffold(p: MeshPainter, x: float, y: float, w: float, base_y: float, col: Color) -> void:
	var h: float = base_y - y
	p.line(Vector2(x + 7.0, y), Vector2(x + w - 7.0, base_y - 6.0), 2.0, col.darkened(0.42))
	p.line(Vector2(x + w - 7.0, y), Vector2(x + 7.0, base_y - 6.0), 2.0, col.darkened(0.42))
	p.rect_v(x + 4.0, y + h * 0.52, w - 8.0, 2.5, col.lightened(0.02), col.darkened(0.45))
	for lx in [x + 4.0, x + w - 8.0]:
		p.rect_h(float(lx), y, 4.0, h, col.lightened(0.06), col.darkened(0.45))
		p.rect_v(float(lx) - 4.0, base_y - 4.0, 12.0, 4.0, col.darkened(0.1), col.darkened(0.6))

# 바닥 앞쪽에 번지는 등불 반사(젖은 바닥)
static func wet_glint(p: MeshPainter, x: float, gy: float, w: float, light: Color, power: float = 1.0) -> void:
	p.begin_light()
	p.glow(Vector2(x, gy + 62.0), w * 0.42, 70.0, Color(light.r, light.g, light.b, 0.17 * power), 1.4)
	p.glow(Vector2(x, gy + 24.0), w, 26.0, Color(light.r, light.g, light.b, 0.22 * power), 1.6)
	p.end_light()

# 잎이 가는 풀. 어두운 앞쪽 실루엣이나 울타리 밑에 쓴다.
static func weeds(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color, rng: RandomNumberGenerator) -> void:
	for k in maxi(3, int(w / 5.0)):
		var bx: float = x + rng.randf() * w
		var bh: float = h * rng.randf_range(0.35, 1.0)
		var lean: float = rng.randf_range(-0.5, 0.5) * bh
		p.poly(PackedVector2Array([Vector2(bx - 1.6, base_y), Vector2(bx + lean * 0.4, base_y - bh * 0.6), Vector2(bx + lean, base_y - bh), Vector2(bx + 1.6, base_y)]), col.darkened(rng.randf_range(0.0, 0.3)), 0.6)

# 벽 표지판. 테두리와 볼트가 있는 판에 글씨를 칠한다. lines = [[글, 크기, 색], ...]
static func sign_plate(p: MeshPainter, x: float, y: float, w: float, h: float, plate: Color, lines: Array, lamp: Color = CLEAR) -> void:
	var keep: float = p.grain
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.16)
	p.rect(x + 3.0, y + 4.0, w, h, Color(0, 0, 0, 0.40))
	p.rect_v(x, y, w, h, plate.lightened(0.06), plate.darkened(0.16))
	for e in [[x, y, w, 2.0], [x, y + h - 2.0, w, 2.0], [x, y, 2.0, h], [x + w - 2.0, y, 2.0, h]]:
		p.rect(float(e[0]), float(e[1]), float(e[2]), float(e[3]), plate.lightened(0.20))
	for q in [Vector2(x + 7.0, y + 7.0), Vector2(x + w - 7.0, y + 7.0), Vector2(x + 7.0, y + h - 7.0), Vector2(x + w - 7.0, y + h - 7.0)]:
		p.disc(q, 1.8, plate.darkened(0.55))
	var ty: float = y + 9.0
	for e in lines:
		var row: Array = e
		p.text(Vector2(x + w * 0.5, ty), str(row[0]), float(row[1]), row[2], 0.5, 1.0)
		ty += float(row[1]) * 1.42
	p.grain = keep
	if lamp.a > 0.0:
		p.begin_light()
		p.shaft(Vector2(x + w * 0.5, y - 14.0), PI * 0.5, h + 60.0, w * 0.7, w * 1.6, Color(lamp.r, lamp.g, lamp.b, 0.22), 1.3, 1.0)
		p.end_light()

# 철망을 씌운 타원 등. 벽에 바로 붙는다. power 0 은 꺼진 등, 0.35 아래는 가끔 깜빡인다.
static func caged_lamp(p: MeshPainter, x: float, y: float, gy: float, light: Color, power: float) -> void:
	p.grain = 0.0
	p.oval(Vector2(x, y), 20.0, 12.0, Color(0.090, 0.100, 0.106))
	p.oval(Vector2(x, y), 15.0, 8.0, light.darkened(0.84) if power <= 0.0 else light.lerp(Color.WHITE, 0.40).darkened(0.25 * (1.0 - power)))
	for k in 3:
		p.rect(x - 9.0 + k * 8.0, y - 9.0, 1.4, 18.0, Color(0.05, 0.055, 0.06, 0.85))
	if power <= 0.0:
		return
	p.begin_light(MeshPainter.FAULTY if power < 0.35 else MeshPainter.STEADY, x * 0.01)
	p.glow(Vector2(x, y), 46.0, 34.0, _a(light.lerp(Color.WHITE, 0.26), 0.60 * power))
	p.glow(Vector2(x, y + 58.0), 240.0, 170.0, _a(light, 0.36 * power), 1.5)
	p.glow(Vector2(x, gy + 5.0), 200.0, 13.0, _a(light, 0.30 * power))
	p.end_light()

# 벽 끝단. 두께가 보이는 콘크리트 기둥 마감. side = +1 이면 오른쪽으로 두께가 보인다.
static func wall_end(p: MeshPainter, x: float, y0: float, y1: float, w: float, col: Color, side: float) -> void:
	p.rect_h(x, y0, w, y1 - y0, col.lightened(0.16 if side < 0.0 else 0.02), col.darkened(0.42) if side > 0.0 else col.lightened(0.02))
	p.rect(x if side < 0.0 else x + w - 2.0, y0, 2.0, y1 - y0, col.lightened(0.26))
	p.rect_v(x - 6.0, y0 - 10.0, w + 12.0, 12.0, col.lightened(0.24), col.darkened(0.08))
	shade_below(p, x, y0 + 2.0, w, 20.0, 0.45)
