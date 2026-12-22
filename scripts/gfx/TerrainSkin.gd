class_name TerrainSkin
extends RefCounted

# 밟는 것들의 겉모습(바닥, 발판, 벽). 판정은 Stage 가 만들고 여기서는 그림만 그린다.
# 약속: 밟는 윗면에는 어느 맵에서나 같은 밝기의 얇은 선(LIP)이 있다. 배경에는 이 밝기의 가로선을 쓰지 않는다.
# 발판 판정은 높이 24, 윗면이 y - 12 다. 그림이 이 밖으로 나가는 부분(받침, 매달린 줄)은 어둡게 둔다.

const LIP: float = 0.74          # 밟는 윗면 선의 밝기

var top: Color = Color(0.42, 0.47, 0.52)       # 윗면
var body: Color = Color(0.18, 0.21, 0.25)      # 몸체
var under: Color = Color(0.05, 0.06, 0.08)     # 아래쪽 그늘
var tint: Color = Color(0.80, 0.90, 1.0)       # 윗면 선에 섞는 빛 색
var grain: float = 0.0

static func of(top_c: Color, body_c: Color, tint_c: Color, grain_v: float = 0.0) -> TerrainSkin:
	var s := TerrainSkin.new()
	s.top = top_c
	s.body = body_c
	s.under = body_c.darkened(0.72)
	s.tint = tint_c
	s.grain = grain_v
	return s

func lip_color(a: float = 1.0) -> Color:
	var v: float = maxf(tint.r, maxf(tint.g, tint.b))
	return Color(tint.r / v * LIP, tint.g / v * LIP, tint.b / v * LIP, a)

func lip(p: MeshPainter, x: float, y: float, w: float) -> void:
	var keep: float = p.grain
	p.grain = 0.0
	p.rect(x, y, w, 2.5, lip_color())
	p.rect_v(x, y + 2.5, w, 3.0, lip_color(0.45), lip_color(0.0))
	p.grain = keep

# ── 발판 ──────────────────────────────────────────────────

# 철제 통로. 격자 바닥판과 옆 보. wall = true 면 뒤 벽에서 받쳐 주는 까치발을 그린다.
func deck(p: MeshPainter, cx: float, cy: float, w: float, wall: bool = true) -> void:
	var x: float = cx - w * 0.5
	var y: float = cy - 12.0
	p.grain = grain
	if wall:
		for k in [0.14, 0.86]:
			var bx: float = x + w * float(k)
			var dir: float = 1.0 if float(k) < 0.5 else -1.0
			p.line(Vector2(bx, y + 22.0), Vector2(bx + dir * 24.0, y + 50.0), 5.0, body.darkened(0.45))
			p.rect_v(bx + dir * 24.0 - 3.0, y + 20.0, 6.0, 40.0, body.darkened(0.25), body.darkened(0.55))
	BackdropProps.shade_below(p, x + 4.0, y + 22.0, w - 8.0, 26.0, 0.42)
	p.rect_v(x, y, w, 8.0, top, top.darkened(0.30))
	p.rect_v(x, y + 8.0, w, 11.0, body.darkened(0.30), body.darkened(0.55))
	var sx: float = x + 10.0
	while sx < x + w - 14.0:
		p.rect_v(sx, y + 9.0, 9.0, 8.0, Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.25))
		sx += 15.0
	p.rect_v(x, y + 18.0, w, 6.0, body.lightened(0.10), body.darkened(0.45))
	for ex in [x, x + w - 6.0]:
		p.rect_v(float(ex), y + 2.0, 6.0, 22.0, body.lightened(0.16), body.darkened(0.35))
	lip(p, x, y, w)

# 콘크리트 턱. 모서리가 깨져 있다.
func slab(p: MeshPainter, cx: float, cy: float, w: float, rng: RandomNumberGenerator) -> void:
	var x: float = cx - w * 0.5
	var y: float = cy - 12.0
	p.grain = grain
	BackdropProps.shade_below(p, x + 6.0, y + 22.0, w - 12.0, 30.0, 0.45)
	var pts: PackedVector2Array = PackedVector2Array([Vector2(x, y), Vector2(x + w, y)])
	pts.append(Vector2(x + w - rng.randf_range(0.0, 4.0), y + 13.0))
	var n: int = maxi(3, int(w / 34.0))
	for k in n + 1:
		var t: float = 1.0 - float(k) / float(n)
		pts.append(Vector2(x + 3.0 + (w - 6.0) * t, y + rng.randf_range(20.0, 25.0)))
	pts.append(Vector2(x + rng.randf_range(0.0, 4.0), y + 13.0))
	p.poly_v(pts, y, top.lerp(body, 0.35), y + 24.0, body.darkened(0.55), 0.8)
	p.rect_v(x, y, w, 7.0, top, top.lerp(body, 0.5))
	for k in maxi(1, int(w / 90.0)):
		var cx2: float = x + rng.randf_range(12.0, w - 12.0)
		p.path(PackedVector2Array([Vector2(cx2, y + 6.0), Vector2(cx2 + rng.randf_range(-6.0, 6.0), y + 13.0), Vector2(cx2 + rng.randf_range(-9.0, 9.0), y + 21.0)]), 1.2, Color(0, 0, 0, 0.45))
	lip(p, x, y, w)

# 옥상 난간벽이 있는 두꺼운 지붕판
func roof(p: MeshPainter, cx: float, cy: float, w: float, rng: RandomNumberGenerator) -> void:
	var x: float = cx - w * 0.5
	var y: float = cy - 12.0
	p.grain = grain
	p.rect_v(x + 8.0, y + 20.0, w - 16.0, 74.0, body.darkened(0.22), Color(body.r * 0.25, body.g * 0.25, body.b * 0.25, 0.0))
	BackdropProps.shade_below(p, x + 8.0, y + 22.0, w - 16.0, 26.0, 0.55)
	p.rect_v(x, y, w, 9.0, top, top.darkened(0.25))
	p.rect_v(x, y + 9.0, w, 11.0, body.lightened(0.05), body.darkened(0.30))
	p.rect_v(x - 5.0, y + 18.0, w + 10.0, 6.0, body.lightened(0.20), body.darkened(0.35))
	var sx: float = x + rng.randf_range(20.0, 60.0)
	while sx < x + w - 10.0:
		p.rect(sx, y + 9.0, 1.5, 10.0, Color(0, 0, 0, 0.42))
		sx += rng.randf_range(46.0, 96.0)
	lip(p, x, y, w)

# ── 바닥 ──────────────────────────────────────────────────

# 보도와 도로. 바닥이 화면 앞쪽으로 이어진다. 빛 웅덩이는 방 그림이 이 위에 얹는다.
func street(p: MeshPainter, x0: float, x1: float, gy: float, rng: RandomNumberGenerator, wet: float = 0.6) -> void:
	var w: float = x1 - x0
	p.grain = grain
	p.rect_v(x0, gy, w, 30.0, top.darkened(0.18), top.darkened(0.42))
	var jx: float = x0 + 40.0
	while jx < x1:
		p.line(Vector2(jx, gy + 3.0), Vector2(jx - 9.0, gy + 30.0), 1.4, Color(0, 0, 0, 0.35))
		jx += rng.randf_range(86.0, 150.0)
	p.rect_v(x0, gy + 30.0, w, 3.0, top.lightened(0.10), top.darkened(0.10))
	p.rect_v(x0, gy + 33.0, w, 13.0, body.darkened(0.15), body.darkened(0.55))
	p.rect_v(x0, gy + 46.0, w, 240.0, body.darkened(0.48), body.darkened(0.86))
	# 젖은 자국. 가로로 긴 옅은 얼룩만 쓴다.
	for k in int(w / 150.0):
		var px: float = rng.randf_range(x0, x1)
		p.glow(Vector2(px, gy + rng.randf_range(60.0, 150.0)), rng.randf_range(60.0, 170.0), rng.randf_range(4.0, 10.0), Color(tint.r * 0.5, tint.g * 0.55, tint.b * 0.6, 0.16 * wet), 1.3, 18, 3)
	lip(p, x0, gy, w)

# 실내 바닥. 밟는 면 아래로 바닥판 두께, 설비가 지나가는 틈, 콘크리트 기초가 잘린 면처럼 보인다.
# 화면 아래 28% 를 차지하고 자막이 얹히는 자리라 밝기 차를 작게 둔다.
func hall_floor(p: MeshPainter, x0: float, x1: float, gy: float, rng: RandomNumberGenerator, gloss: float = 0.5) -> void:
	var w: float = x1 - x0
	p.grain = grain
	p.rect_v(x0, gy, w, 40.0, top.darkened(0.25), top.darkened(0.52))
	var jx: float = x0 + 30.0
	while jx < x1:
		p.line(Vector2(jx, gy + 3.0), Vector2(jx - 14.0, gy + 40.0), 1.3, Color(0, 0, 0, 0.34))
		jx += rng.randf_range(120.0, 230.0)
	p.rect_v(x0, gy + 3.0, w, 14.0, Color(tint.r, tint.g, tint.b, 0.07 * gloss), Color(tint.r, tint.g, tint.b, 0.0))
	p.rect_v(x0, gy + 40.0, w, 6.0, body.lightened(0.16), body.darkened(0.25))
	underfloor(p, x0, x1, gy + 46.0, rng)
	lip(p, x0, gy, w)

# 바닥 아래 단면. 전선 다발과 배관이 지나가고 받침 보가 띄엄띄엄 선다.
func underfloor(p: MeshPainter, x0: float, x1: float, y: float, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	var dark: Color = Color(body.r * 0.16, body.g * 0.16, body.b * 0.17)
	var pipe: Color = body.darkened(0.42)
	p.rect_v(x0, y, w, 92.0, dark.darkened(0.45), dark)
	BackdropProps.tube_h(p, x0, y + 22.0, w, 6.0, pipe)
	BackdropProps.tube_h(p, x0, y + 38.0, w, 4.0, pipe.darkened(0.15))
	BackdropProps.tube_h(p, x0, y + 66.0, w, 13.0, pipe.darkened(0.10))
	var fx: float = x0 + rng.randf_range(60.0, 200.0)
	while fx < x1:
		BackdropProps.flange_h(p, fx, y + 66.0, 13.0, pipe)
		if rng.randf() < 0.5:
			BackdropProps.flange_h(p, fx + rng.randf_range(40.0, 120.0), y + 22.0, 6.0, pipe)
		fx += rng.randf_range(260.0, 520.0)
	var bx: float = x0 + rng.randf_range(90.0, 240.0)
	while bx < x1:
		p.rect_h(bx, y, 7.0, 92.0, body.darkened(0.36), body.darkened(0.66))
		p.rect_h(bx + 7.0, y, 12.0, 92.0, dark.darkened(0.3), dark.darkened(0.1))
		p.rect_h(bx + 19.0, y, 7.0, 92.0, body.darkened(0.46), body.darkened(0.72))
		bx += rng.randf_range(210.0, 470.0)
	p.rect_v(x0, y, w, 30.0, Color(0, 0, 0, 0.72), Color(0, 0, 0, 0.0))
	p.rect_v(x0, y + 92.0, w, 5.0, body.darkened(0.30), body.darkened(0.62))
	p.rect_v(x0, y + 97.0, w, 170.0, body.darkened(0.60), body.darkened(0.88))
	var sx: float = x0
	while sx < x1:
		p.rect(sx, y + 97.0, 1.5, 170.0, Color(0, 0, 0, 0.30))
		sx += rng.randf_range(180.0, 380.0)

# 월드 끝의 벽. side = -1 왼쪽 끝, +1 오른쪽 끝.
func end_wall(p: MeshPainter, x: float, y0: float, y1: float, side: float) -> void:
	p.grain = grain
	var face: float = x - side * 30.0
	p.rect(minf(x, x + side * 400.0) - 30.0, y0, 460.0, y1 - y0, under)
	if side > 0.0:
		p.rect_h(face, y0, 34.0, y1 - y0, body.lightened(0.04), body.darkened(0.6))
	else:
		p.rect_h(face - 34.0, y0, 34.0, y1 - y0, body.darkened(0.6), body.lightened(0.04))
	p.rect(face - (0.0 if side > 0.0 else 2.0), y0, 2.0, y1 - y0, Color(top.r, top.g, top.b, 0.7))
	var yy: float = y0 + 60.0
	while yy < y1:
		p.rect(minf(face, face - side * -34.0) - (34.0 if side < 0.0 else 0.0), yy, 34.0, 1.5, Color(0, 0, 0, 0.5))
		yy += 124.0
