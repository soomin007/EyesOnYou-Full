class_name MachineProps
extends RefCounted

# 설비와 탈것 소품. 두 계열 이상이 쓰는 큰 물건을 모았다. 음영 규칙은 BackdropProps 와 같다(빛은 위, 윗변에 얇은 밝은 선).
# 어떻게 생겼는지는 tools/gfx_sheet.tscn 이 찍어 주는 목록 그림에서 본다.

const CLEAR: Color = Color(0, 0, 0, 0)

static func _a(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

# ── 바람과 김 ─────────────────────────────────────────────

# 벽에 박힌 대형 환풍기. 날개는 셰이더가 돌린다. speed 0 이면 멈춘 날개. back 은 날개 뒤로 보이는 색(밖이 밝으면 밝게).
static func big_fan(p: MeshPainter, at: Vector2, r: float, col: Color, speed: float = 0.5, back: Color = Color(0.01, 0.014, 0.02)) -> void:
	var m: float = r * 1.22
	p.rect_v(at.x - m, at.y - m, m * 2.0, m * 2.0, col.lightened(0.10), col.darkened(0.38))
	p.rect(at.x - m, at.y - m, m * 2.0, 2.0, col.lightened(0.34))
	p.rect(at.x - m, at.y + m - 2.0, m * 2.0, 2.0, Color(0, 0, 0, 0.5))
	for k in 4:
		var c: Vector2 = at + Vector2(-1.0 if k % 2 == 0 else 1.0, -1.0 if k < 2 else 1.0) * m * 0.88
		p.disc(c, r * 0.05, col.lightened(0.28))
	p.disc(at, r * 1.10, col.darkened(0.30))
	p.disc(at + Vector2(0.0, r * 0.03), r * 1.03, col.darkened(0.72))
	var keep: float = p.grain
	p.grain = 0.0
	p.disc(at, r, back)
	p.fan(at, r * 0.97, col.lightened(0.02), speed)
	# 앞쪽 보호망
	for k in 3:
		p.ring(at, r * (0.36 + 0.28 * k) - 0.8, r * (0.36 + 0.28 * k) + 0.8, col.darkened(0.28), 30, 0.6)
	p.line(at + Vector2(-r, 0.0), at + Vector2(r, 0.0), 2.4, col.darkened(0.18))
	p.line(at + Vector2(0.0, -r), at + Vector2(0.0, r), 2.4, col.darkened(0.18))
	p.disc(at, r * 0.13, col.lightened(0.16))
	p.grain = keep

# 바닥 틈이나 관에서 새어 나와 위로 흐르는 김. h 는 올라가는 높이.
static func steam(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color, phase: float = 0.0) -> void:
	p.wisp(Vector2(x, base_y - h * 0.28), w * 0.62, h * 0.40, col, phase)
	p.wisp(Vector2(x + w * 0.10, base_y - h * 0.62), w, h * 0.46, _a(col, col.a * 0.62), fposmod(phase + 0.37, 1.0))

# ── 회전기와 전기 설비 ────────────────────────────────────

# 전동기와 펌프 한 벌. s 는 크기(1 이면 폭 약 190). 물이나 기름을 다루는 방에 둔다.
static func pump_motor(p: MeshPainter, x: float, base_y: float, s: float, col: Color, accent: Color) -> void:
	p.push(Vector2(x, base_y), Vector2(s, s))
	p.rect_v(-6.0, -12.0, 196.0, 12.0, Color(0.20, 0.21, 0.22).lerp(col, 0.4), Color(0.10, 0.11, 0.12))
	# 전동기 몸통과 냉각 날
	BackdropProps.tube_h(p, 12.0, -44.0, 84.0, 27.0, accent)
	for k in 9:
		p.rect(20.0 + k * 7.6, -70.0, 2.4, 52.0, _a(accent.darkened(0.55), 0.8))
	p.rect_v(40.0, -80.0, 28.0, 12.0, accent.lightened(0.14), accent.darkened(0.3))
	BackdropProps.tube_h(p, 4.0, -44.0, 9.0, 23.0, accent.darkened(0.2))
	# 축과 덮개
	BackdropProps.tube_h(p, 96.0, -42.0, 26.0, 9.0, col.lightened(0.1))
	p.rect_v(101.0, -56.0, 16.0, 44.0, _a(accent.lightened(0.05), 1.0), accent.darkened(0.45))
	# 소용돌이 모양 펌프 몸통
	p.disc(Vector2(150.0, -44.0), 33.0, col.darkened(0.25))
	p.disc(Vector2(149.0, -46.0), 29.0, col.lightened(0.06))
	p.disc(Vector2(149.0, -46.0), 17.0, col.darkened(0.35))
	p.disc(Vector2(149.0, -46.0), 9.0, col.lightened(0.18))
	for k in 6:
		p.disc(Vector2(149.0, -46.0) + Vector2.from_angle(TAU * k / 6.0) * 23.0, 2.0, col.lightened(0.32))
	BackdropProps.tube_v(p, 172.0, -96.0, 52.0, 11.0, col)
	BackdropProps.flange_v(p, 172.0, -94.0, 11.0, col)
	p.pop()

# 애자 기둥(전기를 막는 갓을 쌓은 모양). n 은 갓 수.
static func insulator(p: MeshPainter, x: float, y_top: float, n: int, r: float, col: Color) -> void:
	p.rect_h(x - r * 0.3, y_top - 6.0, r * 0.6, n * 7.0 + 12.0, col.lightened(0.05), col.darkened(0.5))
	for k in n:
		var y: float = y_top + k * 7.0
		var rr: float = r * (0.78 + 0.22 * float(k % 2))
		p.quad(Vector2(x - rr * 0.55, y), Vector2(x + rr * 0.55, y), Vector2(x + rr, y + 5.0), Vector2(x - rr, y + 5.0), col.lightened(0.30), col.lightened(0.10), col.darkened(0.42), col.darkened(0.12))

# 유입 변압기. 방열판과 부싱이 달린 큰 통.
static func transformer(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color, porcelain: Color) -> void:
	var y: float = base_y - h
	p.rect_v(x - 8.0, base_y - 12.0, w + 16.0, 12.0, col.darkened(0.25), col.darkened(0.6))
	p.rect_v(x, y, w, h - 12.0, col.lightened(0.12), col.darkened(0.35))
	p.rect(x, y, w, 2.0, col.lightened(0.36))
	p.rect_v(x - 5.0, y + 6.0, w + 10.0, 7.0, col.lightened(0.20), col.darkened(0.2))
	# 방열판 묶음(폭을 섞어 등간격 줄무늬를 피한다)
	var gx: float = x + w * 0.10
	var widths: Array[float] = [0.30, 0.17, 0.26]
	for g in 3:
		var gw: float = w * widths[g]
		p.rect_v(gx, y + 24.0, gw, h - 52.0, col.darkened(0.42), col.darkened(0.60))
		var n: int = maxi(2, int(gw / 9.0))
		for k in n:
			p.rect_h(gx + gw * k / n, y + 24.0, gw / n * 0.55, h - 52.0, col.lightened(0.18), col.darkened(0.30))
		p.rect(gx - 2.0, y + 21.0, gw + 4.0, 5.0, col.lightened(0.10))
		p.rect(gx - 2.0, base_y - 31.0, gw + 4.0, 5.0, col.darkened(0.10))
		gx += gw + w * 0.05
	# 기름통과 부싱
	BackdropProps.tube_h(p, x + w * 0.52, y - 26.0, w * 0.40, 13.0, col)
	p.rect(x + w * 0.60, y - 14.0, 6.0, 16.0, col.darkened(0.3))
	p.rect(x + w * 0.82, y - 14.0, 6.0, 16.0, col.darkened(0.3))
	for k in 3:
		var bx: float = x + w * (0.10 + 0.14 * k)
		insulator(p, bx, y - 42.0, 6, 9.0, porcelain)
		p.rect(bx - 1.5, y - 56.0, 3.0, 12.0, col.lightened(0.4))

# 배전반. 계기와 손잡이, 표시등이 달린 철제 캐비닛 여러 칸.
static func switchgear(p: MeshPainter, x: float, base_y: float, cells: int, cw: float, h: float, col: Color, lamps: Array, rng: RandomNumberGenerator, power: float = 1.0) -> void:
	var y: float = base_y - h
	p.rect_v(x - 3.0, y - 6.0, cells * cw + 6.0, 7.0, col.lightened(0.20), col.darkened(0.2))
	for k in cells:
		var cx: float = x + k * cw
		p.rect_v(cx + 1.0, y, cw - 2.0, h, col.lightened(0.08), col.darkened(0.32))
		p.rect(cx + 1.0, y, cw - 2.0, 1.5, col.lightened(0.28))
		p.rect(cx + cw - 1.0, y, 2.0, h, Color(0, 0, 0, 0.5))
		var kind: int = rng.randi_range(0, 2)
		if kind != 1:
			for j in 2:
				var g: Vector2 = Vector2(cx + cw * (0.32 + 0.36 * j), y + h * 0.17)
				p.disc(g, cw * 0.13, col.darkened(0.6))
				p.disc(g, cw * 0.105, Color(0.62, 0.64, 0.60).darkened(0.25))
				p.line(g, g + Vector2.from_angle(rng.randf_range(-2.6, -0.5)) * cw * 0.09, 1.2, Color(0.06, 0.06, 0.07))
		else:
			p.rect_v(cx + cw * 0.18, y + h * 0.10, cw * 0.64, h * 0.15, col.darkened(0.5), col.darkened(0.62))
		p.rect(cx + cw * 0.16, y + h * 0.31, cw * 0.68, 1.2, Color(0, 0, 0, 0.45))
		for j in 5:
			p.rect(cx + cw * 0.24, y + h * 0.80 + j * 4.0, cw * 0.52, 1.6, Color(0, 0, 0, 0.5))
		p.rect_v(cx + cw * 0.76, y + h * 0.46, 4.0, 18.0, col.lightened(0.5), col.lightened(0.1))
		p.begin_light(MeshPainter.LED if rng.randf() < 0.35 else MeshPainter.STEADY, rng.randf())
		for j in rng.randi_range(1, 3):
			var lc: Color = lamps[rng.randi_range(0, lamps.size() - 1)]
			var at: Vector2 = Vector2(cx + cw * (0.26 + 0.17 * j), y + h * 0.365)
			p.rect(at.x - 1.8, at.y - 1.8, 3.6, 3.6, _a(lc.lerp(Color.WHITE, 0.25), 0.95 * power))
			p.glint(at, 9.0, _a(lc, 0.40 * power))
		p.end_light()

# 조작대. 비스듬한 윗판에 단추와 작은 화면이 있다. 벽 쪽(뒤)에 큰 화면을 두면 관제실이 된다.
static func console(p: MeshPainter, x: float, base_y: float, w: float, col: Color, screen: Color, rng: RandomNumberGenerator, power: float = 1.0) -> void:
	var h: float = 58.0
	var y: float = base_y - h
	p.rect_v(x + 4.0, y + 14.0, w - 8.0, h - 14.0, col.darkened(0.18), col.darkened(0.55))
	var top: Color = col.lightened(0.20)
	p.quad(Vector2(x + 12.0, y - 8.0), Vector2(x + w - 12.0, y - 8.0), Vector2(x + w, y + 16.0), Vector2(x, y + 16.0), top.darkened(0.25), top.darkened(0.25), top, top)
	p.rect(x, y + 16.0, w, 3.0, col.lightened(0.38))
	p.rect(x, y + 19.0, w, 6.0, Color(0, 0, 0, 0.4))
	var kx: float = x + 24.0
	while kx < x + w - 40.0:
		var pw: float = rng.randf_range(24.0, 54.0)
		p.rect_v(kx, y + 28.0, pw, h - 36.0, col.darkened(0.30), col.darkened(0.62))
		kx += pw + rng.randf_range(5.0, 16.0)
	p.begin_light()
	kx = x + 20.0
	while kx < x + w - 30.0:
		if rng.randf() < 0.30:
			var sw: float = rng.randf_range(20.0, 34.0)
			p.quad(Vector2(kx + 2.0, y - 4.0), Vector2(kx + sw, y - 4.0), Vector2(kx + sw + 2.0, y + 9.0), Vector2(kx, y + 9.0), _a(screen, 0.45 * power), _a(screen, 0.45 * power), _a(screen, 0.24 * power), _a(screen, 0.24 * power))
			kx += sw + 8.0
		else:
			var lc: Color = [screen, Color(1.0, 0.72, 0.34), Color(0.80, 0.86, 0.90)][rng.randi_range(0, 2)]
			p.rect(kx, y + rng.randf_range(-2.0, 8.0), 3.0, 2.2, _a(lc, 0.75 * power))
			kx += rng.randf_range(6.0, 13.0)
	p.glow(Vector2(x + w * 0.5, y), w * 0.55, 34.0, _a(screen, 0.16 * power))
	p.end_light()

# 벽면 화면 묶음. 크기가 다른 화면을 섞어 붙인다.
static func monitor_wall(p: MeshPainter, x: float, y: float, w: float, h: float, screen: Color, frame: Color, rng: RandomNumberGenerator, power: float = 1.0) -> void:
	p.rect_v(x - 8.0, y - 8.0, w + 16.0, h + 16.0, frame.darkened(0.2), frame.darkened(0.55))
	p.rect(x - 8.0, y - 8.0, w + 16.0, 2.0, frame.lightened(0.25))
	var main_w: float = w * 0.52
	var left: bool = rng.randf() < 0.5
	var mx: float = x if left else x + w - main_w
	BackdropProps.monitor(p, mx + 3.0, y + 3.0, main_w - 6.0, h - 6.0, screen, frame, rng, power)
	var sx: float = x + main_w if left else x
	var cw: float = (w - main_w) / 2.0
	for r in 2:
		for k in 2:
			if rng.randf() < 0.12:
				p.rect(sx + k * cw + 3.0, y + r * h * 0.5 + 3.0, cw - 6.0, h * 0.5 - 6.0, Color(0.012, 0.016, 0.022))
			else:
				BackdropProps.monitor(p, sx + k * cw + 3.0, y + r * h * 0.5 + 3.0, cw - 6.0, h * 0.5 - 6.0, screen, frame, rng, power * rng.randf_range(0.55, 1.0))

# ── 높은 곳 ───────────────────────────────────────────────

# 뒤쪽 통로. 밟을 수 없으므로 윗변을 밝게 그리지 않는다. 천장에서 매단 막대 hang 과 난간이 있다.
static func catwalk(p: MeshPainter, x: float, y: float, w: float, col: Color, hang: float = 0.0, rail: bool = true) -> void:
	if rail:
		p.rect(x, y - 40.0, w, 2.6, col.darkened(0.10))
		p.rect(x, y - 22.0, w, 1.8, col.darkened(0.25))
	var px: float = x + 6.0
	var k: int = 0
	while px < x + w:
		if rail:
			p.rect(px, y - 40.0, 2.6, 40.0, col.darkened(0.20))
		if hang > 0.0 and k % 3 == 0:
			p.rect(px, y - hang, 1.8, hang - 40.0, col.darkened(0.40))
		px += 58.0 if k % 2 == 0 else 71.0
		k += 1
	p.rect_v(x, y, w, 9.0, col.darkened(0.12), col.darkened(0.45))
	p.rect_v(x, y + 9.0, w, 3.0, Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.0))
	var gx: float = x + 5.0
	while gx < x + w - 6.0:
		p.rect(gx, y + 3.0, 5.0, 3.0, Color(0, 0, 0, 0.42))
		gx += 9.0

# 계단. dir = +1 이면 오른쪽으로 올라간다. (x, base_y)는 아래쪽 끝.
static func stairs(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color, dir: float = 1.0) -> void:
	var n: int = maxi(4, int(h / 15.0))
	var sw: float = w / n
	var sh: float = h / n
	for k in n:
		var sx: float = x + dir * sw * k
		var ty: float = base_y - sh * (k + 1)
		p.rect(minf(sx, sx + dir * sw), ty, sw + 3.0, 4.0, col.lightened(0.04))
		p.rect(minf(sx, sx + dir * sw), ty + 4.0, sw + 3.0, 2.0, Color(0, 0, 0, 0.4))
	var a: Vector2 = Vector2(x, base_y)
	var b: Vector2 = Vector2(x + dir * w, base_y - h)
	p.line(a + Vector2(0.0, 2.0), b + Vector2(0.0, 6.0), 8.0, col.darkened(0.30))
	p.line(a + Vector2(0.0, -44.0), b + Vector2(0.0, -44.0), 3.0, col.darkened(0.05))
	for k in 5:
		var c: Vector2 = a.lerp(b, float(k) / 4.0)
		p.rect(c.x - 1.3, c.y - 44.0, 2.6, 44.0, col.darkened(0.22))

# 천장 크레인. 가로 거더와 도르래, 갈고리. hook_len 은 갈고리가 내려온 길이.
static func gantry(p: MeshPainter, x: float, y: float, w: float, col: Color, trolley: float = 0.5, hook_len: float = 90.0) -> void:
	BackdropProps.truss_h(p, x, y, w, 34.0, 52.0, 6.0, col)
	var tx: float = x + w * trolley
	p.rect_v(tx - 26.0, y + 32.0, 52.0, 18.0, col.lightened(0.16), col.darkened(0.3))
	for k in 2:
		p.disc(Vector2(tx - 16.0 + k * 32.0, y + 33.0), 6.0, col.darkened(0.45))
	for k in 2:
		p.rect(tx - 5.0 + k * 9.0, y + 50.0, 1.6, hook_len, Color(0.03, 0.035, 0.04))
	var hy: float = y + 50.0 + hook_len
	p.rect_v(tx - 9.0, hy, 18.0, 15.0, col.lightened(0.20), col.darkened(0.25))
	p.path(PackedVector2Array([Vector2(tx, hy + 15.0), Vector2(tx, hy + 22.0), Vector2(tx + 8.0, hy + 29.0), Vector2(tx + 6.0, hy + 38.0), Vector2(tx - 2.0, hy + 41.0), Vector2(tx - 8.0, hy + 35.0)]), 3.6, col.lightened(0.12))

# 감시 카메라. dir = -1 왼쪽, +1 오른쪽을 본다. 붉은 점은 켜져 있다는 표시다.
static func cctv(p: MeshPainter, x: float, y: float, dir: float, col: Color, live: bool = true) -> void:
	p.rect_v(x - 5.0, y - 8.0, 10.0, 16.0, col.darkened(0.1), col.darkened(0.45))
	p.line(Vector2(x, y), Vector2(x + dir * 14.0, y + 8.0), 4.0, col.darkened(0.2))
	p.push(Vector2(x + dir * 14.0, y + 8.0), Vector2(dir, 1.0), 0.22)
	p.rect_v(-6.0, -7.0, 32.0, 13.0, col.lightened(0.16), col.darkened(0.28))
	p.rect(-6.0, -9.0, 36.0, 2.5, col.lightened(0.30))
	p.rect(26.0, -5.0, 4.0, 9.0, Color(0.02, 0.03, 0.04))
	p.pop()
	if live:
		p.begin_light(MeshPainter.LED, 0.31)
		p.glint(Vector2(x + dir * 14.0, y + 16.0), 8.0, Color(1.0, 0.24, 0.18, 0.75))
		p.end_light()

static func speaker(p: MeshPainter, x: float, y: float, dir: float, col: Color) -> void:
	p.rect(x - 3.0, y - 4.0, 6.0, 16.0, col.darkened(0.35))
	p.quad(Vector2(x, y), Vector2(x + dir * 24.0, y - 9.0), Vector2(x + dir * 24.0, y + 17.0), Vector2(x, y + 8.0), col.darkened(0.2), col.lightened(0.18), col.darkened(0.25), col.darkened(0.5))
	p.oval(Vector2(x + dir * 24.0, y + 4.0), 4.0, 13.0, col.darkened(0.55))

# 투광등. rot 은 비추는 방향(라디안, 아래 = PI/2), length 는 빛이 닿는 길이.
static func floodlight(p: MeshPainter, x: float, y: float, rot: float, light: Color, col: Color, length: float = 420.0, power: float = 1.0) -> void:
	p.push(Vector2(x, y), Vector2.ONE, rot - PI * 0.5)
	p.rect_v(-17.0, -15.0, 34.0, 16.0, col.lightened(0.14), col.darkened(0.3))
	p.rect(-19.0, 1.0, 38.0, 3.0, col.lightened(0.26))
	p.pop()
	var f: Vector2 = Vector2.from_angle(rot)
	p.begin_light()
	p.glow(Vector2(x, y) + f * 5.0, 22.0, 13.0, _a(light.lerp(Color.WHITE, 0.65), 1.0), 1.1)
	p.glow(Vector2(x, y) + f * 6.0, 90.0, 74.0, _a(light, 0.38 * power))
	p.shaft(Vector2(x, y) + f * 4.0, rot, length, 34.0, length * 0.72, _a(light, 0.20 * power), 1.5, 1.1)
	p.end_light()

# 접시 안테나. rot 은 바라보는 방향(라디안, 위 = -PI/2).
static func dish(p: MeshPainter, at: Vector2, r: float, rot: float, col: Color) -> void:
	p.push(at, Vector2.ONE, rot)
	var pts: PackedVector2Array = PackedVector2Array()
	for k in 13:
		var a: float = PI * 0.5 + PI * float(k) / 12.0
		pts.append(Vector2(cos(a) * r * 0.34, sin(a) * r))
	p.poly_v(pts, -r, col.lightened(0.10), r, col.darkened(0.42), 1.0)
	p.oval(Vector2(0.0, 0.0), r * 0.13, r, col.lightened(0.26))
	p.oval(Vector2(r * 0.02, 0.0), r * 0.10, r * 0.93, col.darkened(0.18))
	p.line(Vector2(0.0, -r * 0.8), Vector2(r * 0.62, 0.0), 2.0, col.darkened(0.15))
	p.line(Vector2(0.0, r * 0.8), Vector2(r * 0.62, 0.0), 2.0, col.darkened(0.30))
	p.disc(Vector2(r * 0.62, 0.0), r * 0.07, col.lightened(0.2))
	p.pop()

# 철탑. 아래 폭 w0, 위 폭 w1. 층마다 엇갈린 가새가 들어간다.
static func lattice_tower(p: MeshPainter, x: float, base_y: float, w0: float, w1: float, h: float, col: Color, t: float = 4.0) -> void:
	var n: int = maxi(3, int(h / maxf(26.0, w0 * 0.75)))
	for k in n:
		var v0: float = float(k) / n
		var v1: float = float(k + 1) / n
		var a0: float = lerpf(w0, w1, v0) * 0.5
		var a1: float = lerpf(w0, w1, v1) * 0.5
		var y0: float = base_y - h * v0
		var y1: float = base_y - h * v1
		p.line(Vector2(x - a0, y0), Vector2(x + a1, y1), t * 0.5, col.darkened(0.25))
		p.line(Vector2(x + a0, y0), Vector2(x - a1, y1), t * 0.5, col.darkened(0.15))
		p.rect(x - a1, y1 - t * 0.3, a1 * 2.0, t * 0.6, col.darkened(0.10))
	p.line(Vector2(x - w0 * 0.5, base_y), Vector2(x - w1 * 0.5, base_y - h), t, col.lightened(0.10))
	p.line(Vector2(x + w0 * 0.5, base_y), Vector2(x + w1 * 0.5, base_y - h), t, col.darkened(0.25))

# ── 바닥 물건 ─────────────────────────────────────────────

# 서 있는 가스통 묶음. cols 는 몸통 색들.
static func gas_bottles(p: MeshPainter, x: float, base_y: float, n: int, cols: Array, frame: Color) -> void:
	for k in n:
		var c: Color = cols[k % cols.size()]
		var bx: float = x + 9.0 + k * 19.0
		BackdropProps.tube_v(p, bx, base_y - 74.0, 74.0, 8.0, c)
		p.oval(Vector2(bx, base_y - 74.0), 8.0, 9.0, c.lightened(0.06))
		p.rect(bx - 3.0, base_y - 92.0, 6.0, 12.0, frame.lightened(0.2))
		p.rect(bx - 8.0, base_y - 62.0, 16.0, 7.0, _a(c.lightened(0.35), 0.7))
	p.rect(x - 2.0, base_y - 48.0, n * 19.0 + 4.0, 3.0, frame.lightened(0.05))
	p.rect(x - 2.0, base_y - 45.0, n * 19.0 + 4.0, 2.0, Color(0, 0, 0, 0.4))

static func lockers(p: MeshPainter, x: float, base_y: float, n: int, col: Color, rng: RandomNumberGenerator) -> void:
	for k in n:
		var lx: float = x + k * 31.0
		var c: Color = col.darkened(rng.randf_range(0.0, 0.12))
		p.rect_v(lx, base_y - 128.0, 30.0, 124.0, c.lightened(0.10), c.darkened(0.32))
		p.rect(lx, base_y - 128.0, 30.0, 1.5, c.lightened(0.34))
		for j in 3:
			p.rect(lx + 7.0, base_y - 116.0 + j * 5.0, 16.0, 1.8, Color(0, 0, 0, 0.5))
		p.rect(lx + 23.0, base_y - 70.0, 3.0, 10.0, c.lightened(0.45))
		p.rect(lx + 29.0, base_y - 128.0, 1.5, 124.0, Color(0, 0, 0, 0.5))
	p.rect(x, base_y - 4.0, n * 31.0, 4.0, col.darkened(0.7))

# 화물 받침대에 쌓아 비닐로 감은 짐. 부술 수 있는 상자로 보이지 않게 낮은 채도와 둥근 모서리로 그린다.
static func pallet_load(p: MeshPainter, x: float, base_y: float, w: float, h: float, col: Color, rng: RandomNumberGenerator) -> void:
	p.rect_v(x - 3.0, base_y - 5.0, w + 6.0, 3.0, Color(0.23, 0.18, 0.13), Color(0.12, 0.09, 0.07))
	for k in 3:
		p.rect(x + k * (w - 10.0) * 0.5, base_y - 3.0, 10.0, 3.0, Color(0.13, 0.10, 0.08))
	var y: float = base_y - 5.0 - h
	p.rect_v(x + 1.0, y, w - 2.0, h, col.lightened(0.07), col.darkened(0.36))
	var n: int = maxi(2, int(h / 24.0))
	for k in range(1, n):
		p.rect(x + 1.0, y + h * k / n, w - 2.0, 1.2, Color(0, 0, 0, 0.30))
	p.rect(x + w * rng.randf_range(0.35, 0.6), y, 1.2, h, Color(0, 0, 0, 0.25))
	# 비닐에 비친 빛
	p.quad(Vector2(x + w * 0.12, y + 2.0), Vector2(x + w * 0.26, y + 2.0), Vector2(x + w * 0.18, y + h - 2.0), Vector2(x + w * 0.05, y + h - 2.0), Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.01), Color(1, 1, 1, 0.05))
	p.rect(x + 2.0, y, w - 4.0, 1.6, _a(col.lightened(0.4), 0.7))

# 세워 둔 차. kind: 0 승용차, 1 승합차, 2 짐차. (x, base_y)는 왼쪽 아래, dir = +1 이면 오른쪽을 본다.
# lights 의 알파가 0 보다 크면 전조등을 켠다.
static func vehicle(p: MeshPainter, x: float, base_y: float, kind: int, col: Color, dir: float = 1.0, lights: Color = CLEAR) -> void:
	var w: float = [196.0, 226.0, 330.0][kind]
	p.push(Vector2(x if dir > 0.0 else x + w, base_y), Vector2(dir, 1.0))
	p.glow(Vector2(w * 0.5, 0.0), w * 0.56, 9.0, Color(0, 0, 0, 0.75), 1.0)
	var glass: Color = Color(0.035, 0.05, 0.065)
	var wheels: Array[float] = []
	match kind:
		0:
			p.poly_v(PackedVector2Array([Vector2(4, -20), Vector2(4, -38), Vector2(14, -45), Vector2(44, -47), Vector2(66, -66), Vector2(122, -67), Vector2(148, -47), Vector2(184, -42), Vector2(193, -32), Vector2(193, -16), Vector2(8, -14)]), -67.0, col.lightened(0.22), -14.0, col.darkened(0.45), 1.0)
			p.poly_v(PackedVector2Array([Vector2(53, -47), Vector2(70, -62), Vector2(94, -63), Vector2(94, -47)]), -63.0, glass.lightened(0.16), -47.0, glass, 0.6)
			p.poly_v(PackedVector2Array([Vector2(99, -47), Vector2(99, -63), Vector2(120, -63), Vector2(139, -47)]), -63.0, glass.lightened(0.16), -47.0, glass, 0.6)
			p.rect(8.0, -46.0, 178.0, 1.4, col.lightened(0.42))
			p.rect(96.0, -46.0, 1.4, 28.0, Color(0, 0, 0, 0.45))
			wheels = [40.0, 158.0]
		1:
			p.poly_v(PackedVector2Array([Vector2(3, -16), Vector2(3, -94), Vector2(10, -100), Vector2(168, -100), Vector2(204, -56), Vector2(222, -48), Vector2(224, -16)]), -100.0, col.lightened(0.20), -14.0, col.darkened(0.45), 1.0)
			p.poly_v(PackedVector2Array([Vector2(150, -58), Vector2(150, -90), Vector2(168, -90), Vector2(194, -58)]), -90.0, glass.lightened(0.16), -58.0, glass, 0.6)
			p.rect(3.0, -52.0, 218.0, 1.4, col.lightened(0.34))
			p.rect(144.0, -96.0, 1.4, 78.0, Color(0, 0, 0, 0.45))
			p.rect(62.0, -96.0, 1.4, 78.0, Color(0, 0, 0, 0.35))
			wheels = [44.0, 184.0]
		_:
			p.rect_v(0.0, -128.0, 236.0, 106.0, col.lightened(0.10), col.darkened(0.42))
			p.rect(0.0, -128.0, 236.0, 2.0, col.lightened(0.36))
			for k in 7:
				p.rect(18.0 + k * 31.0 + float(k % 3) * 4.0, -122.0, 1.6, 94.0, Color(0, 0, 0, 0.26))
			p.rect(0.0, -22.0, 312.0, 7.0, col.darkened(0.65))
			p.poly_v(PackedVector2Array([Vector2(244, -18), Vector2(244, -104), Vector2(290, -104), Vector2(312, -60), Vector2(326, -52), Vector2(328, -18)]), -104.0, col.lightened(0.26), -18.0, col.darkened(0.40), 1.0)
			p.poly_v(PackedVector2Array([Vector2(262, -62), Vector2(262, -94), Vector2(287, -94), Vector2(303, -62)]), -94.0, glass.lightened(0.16), -62.0, glass, 0.6)
			wheels = [44.0, 88.0, 284.0]
	for wx in wheels:
		p.disc(Vector2(wx, -16.0), 18.5, Color(0, 0, 0, 0.55))
		p.disc(Vector2(wx, -15.0), 15.5, Color(0.035, 0.038, 0.042))
		p.disc(Vector2(wx, -15.0), 8.5, Color(0.30, 0.32, 0.34).lerp(col, 0.2))
		p.disc(Vector2(wx, -15.0), 3.2, Color(0.08, 0.09, 0.10))
	var fy: float = [-36.0, -40.0, -44.0][kind]
	p.rect(w - 9.0, fy, 7.0, 6.0, Color(0.55, 0.58, 0.58))
	p.rect(3.0, fy - 2.0, 4.0, 8.0, Color(0.36, 0.05, 0.04))
	if lights.a > 0.0:
		p.begin_light()
		p.glow(Vector2(w - 5.0, fy + 3.0), 34.0, 24.0, _a(lights, 0.85 * lights.a), 1.6)
		p.shaft(Vector2(w - 4.0, fy + 3.0), 0.06, 420.0, 10.0, 150.0, _a(lights, 0.26 * lights.a), 1.4, 1.1)
		p.glow(Vector2(5.0, fy + 2.0), 26.0, 18.0, Color(1.0, 0.16, 0.10, 0.45 * lights.a), 1.7)
		p.end_light()
	p.pop()
