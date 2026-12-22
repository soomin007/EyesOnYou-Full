class_name Security
extends RefCounted

# 드나드는 것을 걸러 내는 곳. 이 파일은 보안 검문소와 함정 통로 세 방(막2 색).
# 검문소는 넓고, 바닥 구역 띠와 검문 부스로 구역이 나뉜다. 함정 통로는 좁고 낮다: 천장이 내려오고 벽이 장갑판이다.
# 통제실 복도와 감시 회랑은 Watch.gd 에 있다. 레이저, 포탑, 스캔 빔은 게임 장치가 그린다.

const FLUO: Color = Color(0.863, 0.922, 0.867)
const AIR: Color = Color(0.086, 0.118, 0.106)
const STEEL: Color = Color(0.186, 0.216, 0.206)
const PANEL: Color = Color(0.142, 0.168, 0.158)
const ARMOR: Color = Color(0.150, 0.174, 0.164)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_checkpoint:0":
			checkpoint(c)
		"route_gauntlet:0":
			gauntlet_entry(c)
		"route_gauntlet:1":
			gauntlet_rail(c)
		"route_gauntlet:2":
			gauntlet_range(c)
		_:
			return Watch.build(c)
	return true

static func _skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.296, 0.322, 0.304), Color(0.136, 0.152, 0.143), Color(0.92, 0.98, 0.93), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.24))

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# 두 끝에서 매단 발판
static func _hung(t: MeshPainter, sk: TerrainSkin, c: RoomCtx, top: Callable) -> void:
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		var y: float = float(top.call(pos.x))
		t.grain = _metal()
		for k in [0.09, 0.91]:
			t.rect_h(pos.x - w * 0.5 + w * float(k) - 2.0, y, 4.0, pos.y - 10.0 - y, STEEL.darkened(0.16), STEEL.darkened(0.54))
		sk.deck(t, pos.x, pos.y, w, false)

# ── 보안 검문소 ───────────────────────────────────────────
# 구역이 바뀔 때마다 천장이 낮아지고 벽이 두꺼워진다. 빛은 검문 부스의 창에서 나온다.
static func checkpoint(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	# 구역: [왼쪽, 오른쪽, 천장 높이, 벽 색 어둡기]
	var zones: Array = [[-260.0, 1180.0, 128.0, 0.0], [1180.0, 2560.0, 152.0, 0.05], [2560.0, 3420.0, 178.0, 0.10], [3420.0, 4500.0, 200.0, 0.14], [4500.0, 5720.0, 222.0, 0.18], [5720.0, c.w + 260.0, 246.0, 0.22]]
	var windows: Array = [[250.0, 470.0], [1330.0, 1550.0], [3760.0, 4040.0], [5250.0, 5440.0]]
	var b: MeshPainter = c.layer(0.44, AIR, 0.16)
	for e in windows:
		_next_hall(b, c, float(e[0]), float(e[1]), rng)
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	for e in zones:
		var x0: float = float(e[0])
		var x1: float = float(e[1])
		var top: float = float(e[2])
		var col: Color = PANEL.darkened(float(e[3]))
		var x: float = x0
		var cuts: Array = []
		for w in windows:
			if float(w[0]) > x0 and float(w[1]) < x1:
				cuts.append(w)
		cuts.append([x1, x1])
		for w in cuts:
			p.grain = _metal(0.13)
			BackdropProps.panel_wall(p, x, top, float(w[0]) - x, gy - top, col.darkened(0.06), rng, 3)
			if float(w[1]) > float(w[0]):
				BackdropProps.panel_wall(p, float(w[0]), top, float(w[1]) - float(w[0]), 262.0 - top, col.darkened(0.06), rng, 1)
				BackdropProps.panel_wall(p, float(w[0]), 426.0, float(w[1]) - float(w[0]), gy - 426.0, col.darkened(0.20), rng, 1)
			x = float(w[1])
		# 천장. 구역마다 한 단씩 내려온다.
		p.rect_v(x0, -400.0, x1 - x0, top + 400.0, Color(0.030, 0.036, 0.034), Color(0.066, 0.079, 0.074))
		p.rect_v(x0, top - 12.0, x1 - x0, 13.0, STEEL.darkened(0.08), STEEL.darkened(0.52))
		if x0 > 0.0:
			p.rect_h(x0, -400.0, 10.0, top + 400.0, Color(0.110, 0.128, 0.120), Color(0.050, 0.060, 0.056))
		p.grain = 0.0
		# 벽 아래의 구역 띠
		p.rect_v(x0, 566.0, x1 - x0, 11.0, Color(0.210, 0.226, 0.206).darkened(float(e[3])), Color(0.140, 0.152, 0.139).darkened(float(e[3])))
	for e in windows:
		_wall_window(p, float(e[0]), float(e[1]) - float(e[0]))
	# 구역 경계의 두꺼운 문틀
	for i in range(1, zones.size()):
		_portal(p, float(zones[i][0]), float(zones[i][2]), 46.0 + 9.0 * i, gy)
	for e in [[792.0, 1.0, 1.0], [1948.0, 0.55, -1.0], [2872.0, 0.80, 1.0], [4186.0, 0.95, -1.0], [5000.0, 0.42, 1.0], [5806.0, 0.74, -1.0]]:
		_booth(p, float(e[0]), gy, float(e[1]), float(e[2]), rng)
	p.grain = _conc(0.24)
	p.text(Vector2(590.0, 250.0), "보안 검문", 38.0, Color(0.262, 0.294, 0.276), 0.5, 2.0, 1.6, 0.45)
	p.text(Vector2(590.0, 300.0), "신원 확인", 24.0, Color(0.250, 0.281, 0.264), 0.5, 1.0, 0.9, 0.4)
	var k: int = 1
	for e in zones:
		if float(e[0]) > 0.0:
			p.text(Vector2(float(e[0]) + 128.0, float(e[2]) + 34.0), str(k), 62.0, Color(0.246, 0.275, 0.258), 0.5, 0.0, 2.8, 0.4)
			k += 1
	p.grain = 0.0
	for e in [[300.0, 128.0, 0.42], [1640.0, 152.0, 0.60], [2620.0, 178.0, 0.34], [3560.0, 200.0, 0.56], [4720.0, 222.0, 0.46], [6060.0, 246.0, 0.66]]:
		BackdropProps.tube_lamp(p, float(e[0]), float(e[1]) + 2.0, 128.0, FLUO, STEEL, gy, float(e[2]))
	for e in [[1108.0, 178.0, -1.0], [2476.0, 200.0, -1.0], [4430.0, 246.0, -1.0], [5650.0, 268.0, -1.0]]:
		MachineProps.cctv(p, float(e[0]), float(e[1]), float(e[2]), STEEL, false)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	Cooling._ground(t, sk, c, 0.9)
	# 바닥의 구역 띠. 경계마다 넓은 사선 띠가 깔려 있다.
	for i in range(1, zones.size()):
		var zx: float = float(zones[i][0])
		for q in 5:
			var qx: float = zx - 70.0 + q * 30.0
			t.quad(Vector2(qx, gy + 4.0), Vector2(qx + 15.0, gy + 4.0), Vector2(qx + 3.0, gy + 30.0), Vector2(qx - 12.0, gy + 30.0), Color(0.300, 0.316, 0.286, 0.6), Color(0.300, 0.316, 0.286, 0.6), Color(0.160, 0.170, 0.154, 0.6), Color(0.160, 0.170, 0.154, 0.6))
	_hung(t, sk, c, func(x: float) -> float: return _zone_top(zones, x))
	t.commit(c.host, 0, "ArtGround")

static func _zone_top(zones: Array, x: float) -> float:
	for e in zones:
		if x < float(e[1]):
			return float(e[2])
	return 128.0

# 벽 창 너머로 이어지는 다음 구역의 복도
static func _next_hall(b: MeshPainter, c: RoomCtx, x0: float, x1: float, rng: RandomNumberGenerator) -> void:
	var v: Vector2 = c.behind(0.44, x0, x1)
	b.rect_v(v.x, 250.0, v.y, 100.0, Color(0.076, 0.092, 0.086), Color(0.116, 0.137, 0.128))
	b.rect_v(v.x, 350.0, v.y, 90.0, Color(0.150, 0.172, 0.161), Color(0.086, 0.101, 0.094))
	var x: float = v.x + rng.randf_range(20.0, 90.0)
	while x < v.x + v.y:
		var w: float = rng.randf_range(36.0, 70.0)
		b.rect_v(x, 292.0, w, 66.0, Color(0.060, 0.074, 0.069), Color(0.078, 0.094, 0.088))
		x += w + rng.randf_range(90.0, 220.0)
	b.begin_light()
	var mid: float = c.par(0.44, (x0 + x1) * 0.5)
	b.rect(mid - 52.0, 262.0, 104.0, 3.0, _a(FLUO, 0.80))
	b.glow(Vector2(mid, 300.0), 230.0, 90.0, _a(FLUO, 0.34))
	b.end_light()

static func _wall_window(p: MeshPainter, x: float, w: float) -> void:
	p.grain = _metal()
	p.rect_v(x - 13.0, 249.0, w + 26.0, 14.0, STEEL.lightened(0.10), STEEL.darkened(0.40))
	p.rect_v(x - 13.0, 425.0, w + 26.0, 15.0, STEEL.lightened(0.05), STEEL.darkened(0.44))
	p.rect_h(x - 13.0, 262.0, 14.0, 164.0, STEEL.lightened(0.04), STEEL.darkened(0.46))
	p.rect_h(x + w - 1.0, 262.0, 14.0, 164.0, STEEL.darkened(0.04), STEEL.darkened(0.52))
	p.rect_h(x + w * 0.58, 262.0, 7.0, 164.0, STEEL.darkened(0.10), STEEL.darkened(0.50))
	p.grain = 0.0
	p.begin_light()
	p.poly(PackedVector2Array([Vector2(x + w * 0.10, 262.0), Vector2(x + w * 0.32, 262.0), Vector2(x + w * 0.16, 425.0), Vector2(x - 0.0, 425.0), Vector2(x, 360.0)]), _a(FLUO, 0.022), 2.0)
	p.end_light()

# 구역 경계의 문틀. 두께가 갈수록 커진다.
static func _portal(p: MeshPainter, x: float, top: float, w: float, gy: float) -> void:
	p.grain = _metal(0.18)
	p.rect_h(x - w * 0.5, top - 4.0, w, gy - top + 4.0, ARMOR.lightened(0.12), ARMOR.darkened(0.42))
	p.rect_h(x - w * 0.5 + 8.0, top + 12.0, w - 16.0, gy - top - 12.0, ARMOR.darkened(0.12), ARMOR.darkened(0.50))
	p.grain = 0.0
	for y in [top + 34.0, top + 128.0, gy - 40.0]:
		for q in [x - w * 0.5 + 5.0, x + w * 0.5 - 5.0]:
			p.disc(Vector2(float(q), float(y)), 2.6, ARMOR.lightened(0.24))
	p.begin_light(MeshPainter.STEADY)
	p.rect(x - 3.0, top + 58.0, 6.0, 26.0, _a(FLUO, 0.62))
	p.glow(Vector2(x, top + 71.0), 40.0, 44.0, _a(FLUO, 0.22))
	p.end_light()
	p.rect_h(x + w * 0.5, top, 26.0, gy - top, Color(0, 0, 0, 0.34), Color(0, 0, 0, 0.0))

# 방탄 유리 검문 부스. 안에는 빈 의자와 조작대가 있다. dir 은 창구가 보는 쪽.
static func _booth(p: MeshPainter, x: float, gy: float, power: float, dir: float, rng: RandomNumberGenerator) -> void:
	var w: float = 198.0
	var y: float = 368.0
	BackdropProps.shade_below(p, x - 10.0, gy - 6.0, w + 20.0, 14.0, 0.4)
	p.grain = _metal(0.14)
	p.rect_v(x, y, w, gy - y, STEEL.darkened(0.16), STEEL.darkened(0.48))
	p.rect_v(x - 12.0, y - 16.0, w + 24.0, 18.0, STEEL.lightened(0.10), STEEL.darkened(0.42))
	p.grain = 0.0
	var gx: float = x + 14.0
	var gw: float = w - 28.0
	p.rect_v(gx, y + 20.0, gw, 108.0, Color(0.096, 0.114, 0.106), Color(0.140, 0.162, 0.151))
	# 안쪽 벽의 보관함
	for k in rng.randi_range(2, 3):
		p.rect_v(gx + 14.0 + k * 31.0, y + 34.0, 25.0, 31.0, Color(0.076, 0.091, 0.085), Color(0.060, 0.072, 0.067))
	p.begin_light()
	p.glow(Vector2(x + w * 0.5, y + 54.0), gw * 0.60, 82.0, _a(FLUO, 0.62 * power), 1.1)
	p.rect(x + w * 0.5 - 34.0, y + 23.0, 68.0, 3.0, _a(FLUO, 0.90 * power))
	p.end_light()
	# 빈 의자와 조작대
	var cx: float = x + w * 0.5 + dir * 26.0
	p.rect_v(cx - 14.0, y + 70.0, 28.0, 38.0, Color(0.032, 0.039, 0.036), Color(0.024, 0.029, 0.027))
	p.rect(cx - 18.0, y + 106.0, 36.0, 6.0, Color(0.028, 0.034, 0.032))
	p.rect(cx - 2.0, y + 110.0, 4.0, 18.0, Color(0.026, 0.032, 0.030))
	var dx: float = x + w * 0.5 - dir * 34.0
	p.rect_v(dx - 40.0, y + 102.0, 80.0, 26.0, Color(0.046, 0.056, 0.052), Color(0.032, 0.039, 0.036))
	p.rect_v(dx - 16.0, y + 78.0, 30.0, 22.0, Color(0.040, 0.049, 0.046), Color(0.030, 0.037, 0.034))
	# 유리의 결과 창틀, 아래 몸통
	p.begin_light()
	p.poly(PackedVector2Array([Vector2(gx + 18.0, y + 20.0), Vector2(gx + 58.0, y + 20.0), Vector2(gx + 26.0, y + 128.0), Vector2(gx, y + 128.0), Vector2(gx, y + 84.0)]), _a(FLUO, 0.045), 2.0)
	p.end_light()
	p.grain = _metal(0.14)
	for q in [gx - 4.0, x + w * 0.5 - 2.0, gx + gw - 2.0]:
		p.rect_h(float(q), y + 16.0, 6.0, 116.0, STEEL.lightened(0.04), STEEL.darkened(0.44))
	p.rect_v(x - 6.0, y + 128.0, w + 12.0, 12.0, STEEL.lightened(0.16), STEEL.darkened(0.36))
	p.rect_v(x + w * 0.5 - 26.0, y + 142.0, 52.0, 9.0, Color(0.020, 0.025, 0.023), Color(0.034, 0.042, 0.039))
	p.grain = 0.0
	p.rect(x + w * 0.24, y + 162.0, 1.8, gy - y - 168.0, Color(0, 0, 0, 0.36))
	p.rect(x + w * 0.72, y + 162.0, 1.8, gy - y - 168.0, Color(0, 0, 0, 0.36))

# ── 함정 통로 ─────────────────────────────────────────────

# 장갑판 벽. 두 겹으로 겹치고 모서리를 깎았다. 오른쪽으로 갈수록 폭이 w0 에서 w1 로 바뀐다. holes = [[x0, x1, y0, y1], ...]
static func _plates(p: MeshPainter, x0: float, x1: float, y0: float, y1: float, w0: float, w1: float, holes: Array, rng: RandomNumberGenerator, base: Color = ARMOR) -> void:
	var x: float = x0
	while x < x1 - 1.0:
		var t: float = clampf((x - x0) / (x1 - x0), 0.0, 1.0)
		var w: float = minf(lerpf(w0, w1, t) * rng.randf_range(0.80, 1.22), x1 - x)
		if x1 - x - w < 40.0:
			w = x1 - x
		var a: float = y0
		for part in 2:
			var b: float = lerpf(y0, y1, rng.randf_range(0.42, 0.58)) if part == 0 else y1
			for h in holes:
				if part == 0 and x < float(h[1]) and x + w > float(h[0]):
					b = float(h[3]) + 14.0
			var cc: Color = base.darkened(rng.randf_range(0.0, 0.12) + 0.12 * part)
			var e: float = lerpf(6.0, 13.0, t)
			var open: bool = false
			for h in holes:
				if x < float(h[1]) and x + w > float(h[0]) and a < float(h[3]) and b > float(h[2]):
					open = true
			if not open:
				p.grain = _metal(0.16)
				p.rect_v(x, a, w - 2.0, b - a - 2.0, cc.darkened(0.26), cc.darkened(0.52))
				p.quad(Vector2(x, a), Vector2(x + w - 2.0, a), Vector2(x + w - 2.0 - e, a + e), Vector2(x + e, a + e), cc.lightened(0.14), cc.lightened(0.08), cc.lightened(0.03), cc.lightened(0.08))
				p.quad(Vector2(x, a), Vector2(x + e, a + e), Vector2(x + e, b - 2.0 - e), Vector2(x, b - 2.0), cc.lightened(0.10), cc.lightened(0.05), cc.darkened(0.16), cc.darkened(0.22))
				p.rect_v(x + e, a + e, w - 2.0 - e * 2.0, b - a - 2.0 - e * 2.0, cc.darkened(0.02), cc.darkened(0.32))
				p.grain = 0.0
				for q in [x + e + 8.0, x + w - e - 10.0]:
					for r in [a + e + 8.0, b - e - 10.0]:
						p.disc(Vector2(float(q), float(r)), 3.0, cc.lightened(0.20))
						p.disc(Vector2(float(q) + 0.8, float(r) + 1.0), 1.8, cc.darkened(0.40))
			a = b
		x += w

# 낮은 천장. 옆에서 본 아랫면이 profile(x) 를 따라간다.
static func _low_ceiling(p: MeshPainter, x0: float, x1: float, profile: Callable, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.14)
	var x: float = x0
	while x < x1:
		var w: float = minf(rng.randf_range(120.0, 230.0), x1 - x)
		var ya: float = float(profile.call(x))
		var yb: float = float(profile.call(x + w))
		p.quad(Vector2(x, -400.0), Vector2(x + w, -400.0), Vector2(x + w, yb), Vector2(x, ya), Color(0.030, 0.036, 0.034), Color(0.030, 0.036, 0.034), Color(0.092, 0.109, 0.102), Color(0.092, 0.109, 0.102))
		p.quad(Vector2(x, ya), Vector2(x + w, yb), Vector2(x + w, yb + 17.0), Vector2(x, ya + 17.0), ARMOR.lightened(0.06), ARMOR.lightened(0.02), ARMOR.darkened(0.50), ARMOR.darkened(0.46))
		p.line(Vector2(x, -400.0), Vector2(x, ya + 17.0), 2.4, Color(0, 0, 0, 0.42))
		p.quad(Vector2(x, ya + 17.0), Vector2(x + w, yb + 17.0), Vector2(x + w, yb + 58.0), Vector2(x, ya + 58.0), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0))
		x += w
	p.grain = 0.0

# 바닥 바로 위의 유도등. 낮게 깔린 빛이 이 통로의 주광원이다.
static func _guide_light(p: MeshPainter, x: float, w: float, gy: float, power: float) -> void:
	p.rect_v(x - 7.0, gy - 58.0, w + 14.0, 24.0, STEEL.lightened(0.02), STEEL.darkened(0.48))
	p.rect(x, gy - 51.0, w, 9.0, Color(0.050, 0.060, 0.056))
	p.begin_light()
	p.rect_v(x, gy - 51.0, w, 9.0, _a(FLUO, 0.95 * power), _a(FLUO, 0.62 * power))
	p.glow(Vector2(x + w * 0.5, gy - 44.0), w * 1.5 + 60.0, 74.0, _a(FLUO, 0.36 * power))
	p.glow(Vector2(x + w * 0.5, gy - 8.0), w * 1.3 + 90.0, 26.0, _a(FLUO, 0.34 * power))
	p.end_light()

# 벽 속의 급탄 레일. 탄띠가 굽이치며 지나간다.
static func _feed_rail(b: MeshPainter, x0: float, w: float, y: float, h: float, rng: RandomNumberGenerator) -> void:
	b.rect_v(x0, y - 10.0, w, h + 20.0, Color(0.022, 0.027, 0.025), Color(0.040, 0.049, 0.046))
	b.grain = _metal(0.10)
	b.rect_v(x0, y + h * 0.20, w, 5.0, Color(0.140, 0.164, 0.154), Color(0.060, 0.071, 0.067))
	b.rect_v(x0, y + h * 0.80, w, 5.0, Color(0.124, 0.146, 0.137), Color(0.052, 0.062, 0.058))
	b.grain = 0.0
	var x: float = x0
	var ph: float = rng.randf() * TAU
	while x < x0 + w:
		var yy: float = y + h * 0.50 + sin(x * 0.018 + ph) * h * 0.07
		b.rect_v(x, yy - h * 0.17, 7.0, h * 0.34, Color(0.250, 0.212, 0.140), Color(0.110, 0.093, 0.062))
		b.rect(x, yy - h * 0.17, 7.0, 2.6, Color(0.360, 0.330, 0.250))
		x += 10.0
	b.begin_light()
	b.glow(Vector2(x0 + w * 0.5, y + h * 0.2), w * 0.5, h * 0.7, _a(FLUO, 0.20))
	b.end_light()

static func _slot_frame(p: MeshPainter, x: float, y: float, w: float, h: float) -> void:
	p.grain = _metal()
	for e in [[x - 11.0, y - 11.0, w + 22.0, 12.0, 0.12], [x - 11.0, y + h - 1.0, w + 22.0, 13.0, 0.02], [x - 11.0, y, 12.0, h, 0.06], [x + w - 1.0, y, 12.0, h, -0.10]]:
		var col: Color = STEEL.lightened(float(e[4])) if float(e[4]) > 0.0 else STEEL.darkened(-float(e[4]))
		p.rect_v(float(e[0]), float(e[1]), float(e[2]), float(e[3]), col, STEEL.darkened(0.44))
	p.grain = 0.0

static func _gauntlet_front(c: RoomCtx, profile: Callable, under: int) -> void:
	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	if under == 9:
		_casing_floor(t, sk, c)
	else:
		Cooling._ground(t, sk, c, 0.8, under)
	_hung(t, sk, c, func(x: float) -> float: return float(profile.call(x)) + 14.0)
	t.commit(c.host, 0, "ArtGround")

# 함정 통로 1. 두꺼운 방폭문을 지나 들어선다.
static func gauntlet_entry(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var profile: Callable = func(x: float) -> float: return 196.0 + clampf(x / 2600.0, 0.0, 1.0) * 40.0
	var slots: Array = [[884.0, 1100.0, 326.0, 392.0], [1486.0, 1740.0, 326.0, 392.0], [2128.0, 2290.0, 326.0, 392.0]]
	var b: MeshPainter = c.layer(0.16)
	for e in slots:
		var v: Vector2 = c.behind(0.16, float(e[0]), float(e[1]))
		_feed_rail(b, v.x, v.y, float(e[2]), 66.0, rng)
	b.commit(c.host, -20, "ArtFar")
	var p: MeshPainter = c.layer(0.0)
	var x: float = -260.0
	for e in slots + [[c.w + 260.0, c.w + 260.0, 0.0, 0.0]]:
		var t0: float = clampf((x + 260.0) / (c.w + 520.0), 0.0, 1.0)
		var t1: float = clampf((float(e[0]) + 260.0) / (c.w + 520.0), 0.0, 1.0)
		_plates(p, x, float(e[0]), 190.0, gy, lerpf(260.0, 124.0, t0), lerpf(260.0, 124.0, t1), [], rng)
		if float(e[1]) > float(e[0]):
			var w: float = float(e[1]) - float(e[0])
			_plates(p, float(e[0]), float(e[1]), 190.0, float(e[2]), w, w, [], rng)
			_plates(p, float(e[0]), float(e[1]), float(e[3]), gy, w, w, [], rng)
			_slot_frame(p, float(e[0]), float(e[2]), w, 66.0)
		x = float(e[1])
	_low_ceiling(p, -260.0, c.w + 260.0, profile, rng)
	_blast_door(p, 392.0, 196.0, gy)
	p.grain = _conc(0.24)
	p.text(Vector2(690.0, 256.0), "사로 진입", 31.0, Color(0.262, 0.294, 0.276), 0.5, 1.0, 1.3, 0.45)
	p.text(Vector2(690.0, 298.0), "통제 구역", 22.0, Color(0.250, 0.281, 0.264), 0.5, 1.0, 0.8, 0.4)
	p.grain = 0.0
	for e in [[190.0, 74.0, 0.50], [806.0, 58.0, 0.72], [1184.0, 74.0, 1.0], [1662.0, 58.0, 0.58], [2010.0, 74.0, 0.86], [2330.0, 48.0, 0.44]]:
		_guide_light(p, float(e[0]), float(e[1]), gy, float(e[2]))
	p.commit(c.host, -12, "ArtWall")
	_gauntlet_front(c, profile, 0)

# 열어 둔 방폭문. 문짝의 두께와 잠금 봉이 보인다.
static func _blast_door(p: MeshPainter, x: float, top: float, gy: float) -> void:
	p.grain = _metal(0.18)
	p.rect_h(x - 150.0, top, 120.0, gy - top, ARMOR.lightened(0.10), ARMOR.darkened(0.26))
	p.rect_h(x - 30.0, top + 4.0, 58.0, gy - top - 4.0, ARMOR.darkened(0.30), ARMOR.darkened(0.56))
	p.rect_h(x + 28.0, top + 10.0, 30.0, gy - top, Color(0, 0, 0, 0.46), Color(0, 0, 0, 0.0))
	p.rect_v(x - 134.0, top + 26.0, 88.0, gy - top - 60.0, ARMOR.darkened(0.06), ARMOR.darkened(0.38))
	for y in [top + 62.0, top + 176.0, top + 300.0]:
		BackdropProps.tube_h(p, x - 26.0, float(y), 76.0, 12.0, STEEL.lightened(0.04))
		p.rect_v(x - 34.0, float(y) - 19.0, 16.0, 38.0, STEEL.darkened(0.06), STEEL.darkened(0.50))
	p.grain = 0.0
	var at: Vector2 = Vector2(x - 90.0, top + 176.0)
	p.ring(at, 27.0, 34.0, STEEL.lightened(0.10), 32)
	for k in 4:
		p.line(at, at + Vector2.from_angle(PI * 0.25 + PI * 0.5 * k) * 28.0, 5.0, STEEL.darkened(0.06))
	p.disc(at, 9.0, STEEL.lightened(0.04))
	for y in [top + 38.0, gy - 52.0]:
		for q in [x - 142.0, x - 40.0]:
			p.disc(Vector2(float(q), float(y)), 4.0, ARMOR.lightened(0.22))

# 함정 통로 2. 천장 레일에 포탑 격납 포드가 매달려 있다. 가운데에서 천장이 가장 낮다.
static func gauntlet_rail(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var profile: Callable = func(x: float) -> float: return 176.0 + 78.0 * exp(-pow((x - 1700.0) / 760.0, 2.0))
	var p: MeshPainter = c.layer(0.0)
	_plates(p, -260.0, 1700.0, 170.0, gy, 250.0, 132.0, [], rng)
	_plates(p, 1700.0, c.w + 260.0, 170.0, gy, 132.0, 250.0, [], rng)
	_low_ceiling(p, -260.0, c.w + 260.0, profile, rng)
	# 천장 슬릿 조명
	p.begin_light()
	for e in [[330.0, 120.0, 0.55], [930.0, 90.0, 0.85], [1300.0, 60.0, 0.40], [1640.0, 130.0, 1.0], [2160.0, 70.0, 0.42], [2380.0, 110.0, 0.80], [3040.0, 120.0, 0.60]]:
		var x: float = float(e[0])
		var w: float = float(e[1])
		var y: float = float(profile.call(x + w * 0.5)) + 17.0
		p.rect(x, y, w, 4.0, _a(FLUO, 0.95 * float(e[2])))
		p.glow(Vector2(x + w * 0.5, y + 4.0), w * 0.9, 42.0, _a(FLUO, 0.40 * float(e[2])))
		p.shaft(Vector2(x + w * 0.5, y + 2.0), PI * 0.5, gy - y, w * 0.9, w * 2.3, _a(FLUO, 0.15 * float(e[2])), 1.3, 1.0)
	p.end_light()
	# 레일과 포드
	var pts: PackedVector2Array = PackedVector2Array()
	for k in 40:
		var x: float = -260.0 + (c.w + 520.0) * k / 39.0
		pts.append(Vector2(x, float(profile.call(x)) + 44.0))
	p.path(pts, 13.0, STEEL.darkened(0.30))
	var hi: PackedVector2Array = PackedVector2Array()
	for q in pts:
		hi.append(q + Vector2(0.0, -4.0))
	p.path(hi, 3.0, STEEL.lightened(0.06))
	for e in [[430.0, 0.92], [1312.0, 1.0], [1868.0, 1.06], [2820.0, 0.95]]:
		_pod(p, Vector2(float(e[0]), float(profile.call(float(e[0]))) + 50.0), float(e[1]), rng)
	p.grain = _conc(0.24)
	p.text(Vector2(790.0, 262.0), "함정 통로", 32.0, Color(0.262, 0.294, 0.276), 0.5, 1.0, 1.3, 0.45)
	p.text(Vector2(790.0, 304.0), "경고", 23.0, Color(0.250, 0.281, 0.264), 0.5, 2.0, 0.9, 0.4)
	p.grain = 0.0
	p.commit(c.host, -12, "ArtWall")
	_gauntlet_front(c, profile, 1)

# 포탑이 접혀 들어간 격납 포드. 문틈으로 기계 속이 보인다.
static func _pod(p: MeshPainter, at: Vector2, s: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.18)
	p.rect_v(at.x - 20.0 * s, at.y - 12.0, 40.0 * s, 22.0, STEEL.lightened(0.06), STEEL.darkened(0.44))
	var pts: PackedVector2Array = PackedVector2Array([Vector2(at.x - 44.0 * s, at.y + 10.0), Vector2(at.x + 44.0 * s, at.y + 10.0), Vector2(at.x + 58.0 * s, at.y + 34.0 * s), Vector2(at.x + 52.0 * s, at.y + 92.0 * s), Vector2(at.x + 26.0 * s, at.y + 118.0 * s), Vector2(at.x - 26.0 * s, at.y + 118.0 * s), Vector2(at.x - 52.0 * s, at.y + 92.0 * s), Vector2(at.x - 58.0 * s, at.y + 34.0 * s)])
	p.poly_v(pts, at.y + 10.0, ARMOR.lightened(0.16), at.y + 118.0 * s, ARMOR.darkened(0.52), 1.0)
	p.grain = 0.0
	var gap: float = 9.0 * s
	p.rect_v(at.x - gap, at.y + 28.0 * s, gap * 2.0, 84.0 * s, Color(0.018, 0.022, 0.020), Color(0.036, 0.044, 0.041))
	p.begin_light()
	p.rect_v(at.x - gap, at.y + 28.0 * s, gap * 2.0, 84.0 * s, _a(FLUO, 0.08), _a(FLUO, 0.30))
	p.end_light()
	for k in 4:
		p.rect(at.x - gap, at.y + (40.0 + 17.0 * k) * s, gap * 2.0, 3.0, Color(0.060, 0.072, 0.067))
	p.disc(Vector2(at.x, at.y + 96.0 * s), 7.0 * s, Color(0.012, 0.015, 0.014))
	for q in [-1.0, 1.0]:
		p.line(Vector2(at.x + float(q) * 15.0 * s, at.y + 22.0 * s), Vector2(at.x + float(q) * 15.0 * s, at.y + 112.0 * s), 1.6, Color(0, 0, 0, 0.4))
		p.disc(Vector2(at.x + float(q) * 40.0 * s, at.y + 46.0 * s), 3.0, ARMOR.lightened(0.24))
		p.disc(Vector2(at.x + float(q) * 38.0 * s, at.y + 84.0 * s), 3.0, ARMOR.lightened(0.10))

# 함정 통로 3. 벽에 사격 표적 격자가 그려져 있다. 눈금이 오른쪽으로 갈수록 커지고 빛도 그쪽에서 온다.
static func gauntlet_range(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var profile: Callable = func(_x: float) -> float: return 214.0
	var p: MeshPainter = c.layer(0.0)
	p.grain = _conc(0.32)
	BackdropProps.concrete_wall(p, -260.0, 200.0, c.w + 520.0, gy - 200.0, PANEL.darkened(0.06), rng)
	p.grain = 0.0
	_low_ceiling(p, -260.0, c.w + 260.0, profile, rng)
	# 눈금
	var x: float = -40.0
	var k: int = 0
	while x < c.w - 120.0:
		var t: float = clampf(x / c.w, 0.0, 1.0)
		var step: float = lerpf(46.0, 128.0, t)
		var major: bool = k % 5 == 0
		p.rect(x, 262.0, 2.4 if major else 1.2, 300.0, Color(0.330, 0.366, 0.342, 0.34 if major else 0.17))
		if major and x > 60.0:
			p.text(Vector2(x + 7.0, 266.0), str(k), 17.0, Color(0.330, 0.366, 0.342, 0.62), 0.0, 0.0, 0.5, 0.3)
		x += step
		k += 1
	for y in [262.0, 322.0, 382.0, 442.0, 502.0, 562.0]:
		p.rect(-40.0, float(y), c.w - 80.0, 1.4, Color(0.330, 0.366, 0.342, 0.20))
	for e in [[330.0, 402.0, 0.70], [842.0, 414.0, 0.84], [1448.0, 396.0, 1.0], [2036.0, 404.0, 1.18]]:
		_target(p, Vector2(float(e[0]), float(e[1])), float(e[2]), rng)
	# 오른쪽 끝에서 오는 표적 조명
	p.grain = _metal()
	p.rect_v(2760.0, 222.0, 66.0, 40.0, STEEL.lightened(0.06), STEEL.darkened(0.44))
	p.grain = 0.0
	p.begin_light()
	p.rect(2756.0, 232.0, 6.0, 26.0, _a(FLUO, 0.95))
	p.glow(Vector2(2752.0, 246.0), 120.0, 90.0, _a(FLUO, 0.60))
	p.shaft(Vector2(2758.0, 246.0), PI - 0.13, 1500.0, 30.0, 420.0, _a(FLUO, 0.36), 1.2, 1.3)
	p.shaft(Vector2(2758.0, 246.0), PI - 0.05, 2300.0, 24.0, 280.0, _a(FLUO, 0.16), 1.3, 1.1)
	p.end_light()
	p.commit(c.host, -12, "ArtWall")
	_gauntlet_front(c, profile, 9)

# 사람 모양 표적판과 탄흔
static func _target(p: MeshPainter, at: Vector2, s: float, rng: RandomNumberGenerator) -> void:
	p.rect_v(at.x - 52.0 * s, at.y - 74.0 * s, 104.0 * s, 156.0 * s, Color(0.232, 0.254, 0.238), Color(0.150, 0.166, 0.155))
	p.rect(at.x - 52.0 * s, at.y - 74.0 * s, 104.0 * s, 1.6, Color(0.330, 0.360, 0.340))
	var col: Color = Color(0.070, 0.082, 0.077)
	p.oval(Vector2(at.x, at.y - 40.0 * s), 14.0 * s, 17.0 * s, col)
	p.poly(PackedVector2Array([Vector2(at.x - 34.0 * s, at.y - 8.0 * s), Vector2(at.x - 12.0 * s, at.y - 22.0 * s), Vector2(at.x + 12.0 * s, at.y - 22.0 * s), Vector2(at.x + 34.0 * s, at.y - 8.0 * s), Vector2(at.x + 36.0 * s, at.y + 76.0 * s), Vector2(at.x - 36.0 * s, at.y + 76.0 * s)]), col, 1.0)
	for r in [27.0, 17.0, 7.0]:
		p.ring(Vector2(at.x, at.y + 18.0 * s), (float(r) - 1.2) * s, float(r) * s, Color(0.290, 0.320, 0.300, 0.8), 28)
	for k in rng.randi_range(6, 11):
		var q: Vector2 = Vector2(at.x + rng.randfn(0.0, 20.0) * s, at.y + 14.0 * s + rng.randfn(0.0, 26.0) * s)
		p.disc(q, rng.randf_range(1.8, 3.2), Color(0.010, 0.012, 0.011))
		p.ring(q, 3.2, 4.6, Color(0.250, 0.274, 0.258, 0.5), 10)
	p.rect(at.x - 1.5, at.y - 200.0 * s, 3.0, 128.0 * s, Color(0.060, 0.071, 0.066))

# 격자 바닥. 아래 통로에 탄피가 쌓여 있다.
static func _casing_floor(p: MeshPainter, sk: TerrainSkin, c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var x0: float = -220.0
	var w: float = c.w + 440.0
	sk.end_wall(p, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(p, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	p.rect_v(x0, gy, w, 20.0, Color(0.150, 0.170, 0.160), Color(0.066, 0.077, 0.072))
	var gx: float = x0 + 6.0
	while gx < x0 + w:
		p.rect(gx, gy + 5.0, 13.0, 9.0, Color(0.012, 0.015, 0.014))
		gx += 20.0
	p.rect_v(x0, gy + 20.0, w, 96.0, Color(0.020, 0.025, 0.023), Color(0.044, 0.053, 0.049))
	p.rect_v(x0, gy + 116.0, w, 200.0, Color(0.074, 0.087, 0.081), Color(0.018, 0.022, 0.020))
	var bx: float = x0 + rng.randf_range(60.0, 200.0)
	while bx < x0 + w:
		p.rect_h(bx, gy + 20.0, 16.0, 98.0, Color(0.090, 0.105, 0.098), Color(0.038, 0.045, 0.042))
		bx += rng.randf_range(260.0, 520.0)
	for k in int(w / 5.0):
		var at: Vector2 = Vector2(x0 + rng.randf() * w, 0.0)
		var pile: float = 4.0 + 10.0 * maxf(0.0, sin(at.x * 0.0071) + 0.45 * sin(at.x * 0.019))
		at.y = gy + 117.0 - rng.randf() * pile
		p.line(at, at + Vector2.from_angle(rng.randf_range(-0.7, 0.7)) * 8.0, 2.6, Color(0.250, 0.214, 0.142).darkened(rng.randf_range(0.10, 0.55)))
	sk.lip(p, x0, gy, w)
