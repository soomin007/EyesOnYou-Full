class_name CoreRooms
extends RefCounted

# 코어를 마주하는 방(막5 색). 반응로 제어실은 유리 원통 속 노출 코어다.
# 지켜야 하는 코어 장치와 방어막은 게임 쪽이 그린다. 그 앞의 배경은 탄이 묻히지 않게 어둡게 둔다.

const CORE: Color = Escapes.CORE
const AIR: Color = Escapes.AIR
const STEEL: Color = Escapes.STEEL
const PANEL: Color = Escapes.PANEL
const CYAN: Color = Color(0.42, 0.86, 1.0)
const VIOLET: Color = Color(0.70, 0.46, 1.0)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_core_defense:0":
			reactor(c)
		_:
			return false
	return true

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# ── 반응로 제어실 ─────────────────────────────────────────
# 유리 원통 속 코어가 화면 가운데에서 느리게 뛴다. 바깥으로 갈수록 어둡다.
static func reactor(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var cx: float = 960.0
	var p: MeshPainter = c.layer(0.0)
	# 차폐 유리 너머 코어실의 안벽
	p.sky(-300.0, -300.0, c.w + 600.0, gy + 300.0, [[0.0, Color(0.026, 0.027, 0.036)], [0.55, Color(0.076, 0.079, 0.098)], [0.86, Color(0.092, 0.095, 0.116)], [1.0, Color(0.040, 0.042, 0.054)]])
	for k in 9:
		var r: float = 250.0 + 74.0 * k
		p.ring(Vector2(cx, 372.0), r, r + 9.0 - 0.6 * k, Color(0.110, 0.114, 0.138).darkened(0.07 * k), 64)
	for k in 14:
		var a: float = -0.12 + (PI + 0.24) * k / 13.0
		var dir: Vector2 = Vector2(-cos(a), -sin(a))
		p.line(Vector2(cx, 372.0) + dir * 246.0, Vector2(cx, 372.0) + dir * 860.0, 7.0, Color(0.104, 0.108, 0.130), Color(0.050, 0.052, 0.066))
	p.begin_light(MeshPainter.PULSE, 0.0)
	p.glow(Vector2(cx, 372.0), 760.0, 420.0, _a(CORE, 0.20), 1.5)
	p.end_light()
	p.begin_light()
	p.glow(Vector2(cx, 372.0), 620.0, 360.0, _a(CORE, 0.17), 1.4)
	p.end_light()
	# 제어실 벽. 가운데를 넓은 차폐 유리로 비워 둔다.
	var skinw: Color = PANEL.darkened(0.16)
	p.grain = _metal(0.13)
	BackdropProps.panel_wall(p, -300.0, 96.0, 640.0, gy - 96.0, skinw, rng, 4)
	BackdropProps.panel_wall(p, 1580.0, 96.0, 640.0, gy - 96.0, skinw, rng, 4)
	BackdropProps.panel_wall(p, 340.0, 610.0, 1240.0, gy - 610.0, skinw.darkened(0.06), rng, 1)
	p.grain = 0.0
	# 유리창의 살과 틀
	for e in [[340.0, 452.0], [1580.0, 1468.0]]:
		var ex: float = float(e[0])
		var ix: float = float(e[1])
		p.quad(Vector2(minf(ex, ix), 96.0), Vector2(maxf(ex, ix), 96.0), Vector2(ex if ex > ix else maxf(ex, ex + 2.0), 612.0), Vector2(ex if ex < ix else minf(ex, ex - 2.0), 612.0), skinw.darkened(0.10), skinw.darkened(0.10), skinw.darkened(0.24), skinw.darkened(0.24))
		p.line(Vector2(ix, 96.0), Vector2(ex, 612.0), 13.0, STEEL.lightened(0.02), STEEL.darkened(0.30))
	for e in [[636.0, 700.0], [1284.0, 1220.0]]:
		p.line(Vector2(float(e[1]), 96.0), Vector2(float(e[0]), 612.0), 8.0, STEEL.darkened(0.16), STEEL.darkened(0.36))
	p.rect_v(330.0, 600.0, 1260.0, 18.0, STEEL.lightened(0.06), STEEL.darkened(0.46))
	for e in [[470.0, 560.0], [760.0, 830.0], [1330.0, 1400.0]]:
		p.quad(Vector2(float(e[0]) + 60.0, 100.0), Vector2(float(e[1]) + 60.0, 100.0), Vector2(float(e[1]) - 120.0, 600.0), Vector2(float(e[0]) - 120.0, 600.0), _a(CORE, 0.026), _a(CORE, 0.026), _a(CORE, 0.008), _a(CORE, 0.008))
	_vessel(p, cx, gy)
	# 꺼져 가는 제어 단말 줄. 바깥쪽은 어둡다.
	for e in [[40.0, 0.0], [330.0, 0.5], [1380.0, 0.5], [1690.0, 0.0]]:
		MachineProps.console(p, float(e[0]) + 95.0, gy, 190.0, STEEL.darkened(0.22), CORE, rng, float(e[1]) * 0.6)
	MachineProps.monitor_wall(p, 96.0, 236.0, 196.0, 150.0, CORE, STEEL.darkened(0.12), rng, 0.24)
	MachineProps.monitor_wall(p, 1628.0, 236.0, 196.0, 150.0, CORE, STEEL.darkened(0.12), rng, 0.24)
	p.grain = _conc(0.22)
	p.text(Vector2(194.0, 188.0), "반응로 제어실", 32.0, Color(0.272, 0.278, 0.308), 0.5, 1.0, 1.4, 0.4)
	p.text(Vector2(1726.0, 188.0), "코어 방어", 32.0, Color(0.272, 0.278, 0.308), 0.5, 1.0, 1.4, 0.4)
	p.grain = 0.0
	# 천장
	p.rect_v(-300.0, -400.0, c.w + 600.0, 480.0, Color(0.018, 0.019, 0.025), Color(0.042, 0.044, 0.055))
	p.rect_v(-300.0, 78.0, c.w + 600.0, 20.0, STEEL.darkened(0.12), STEEL.darkened(0.56))
	for e in [[-300.0, 0.10], [360.0, 0.16], [1120.0, 0.12], [1640.0, 0.18]]:
		p.cable(Vector2(float(e[0]), 92.0), Vector2(float(e[0]) + 440.0, 92.0), 420.0 * float(e[1]), 5.0, Color(0.030, 0.031, 0.040), 18)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = Escapes.skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 260.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 260.0, 1.0)
	sk.hall_floor(t, -260.0, c.w + 260.0, gy, rng, 1.3)
	t.begin_light(MeshPainter.PULSE, 0.0)
	t.glow(Vector2(cx, gy + 18.0), 420.0, 16.0, _a(CORE, 0.30))
	t.end_light()
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 150.0))
		# 제어 콘솔 단. 받침 기둥 위에 올라앉아 있다.
		t.grain = _metal()
		t.poly_v(PackedVector2Array([Vector2(pos.x - w * 0.30, pos.y + 14.0), Vector2(pos.x + w * 0.30, pos.y + 14.0), Vector2(pos.x + w * 0.16, pos.y + 66.0), Vector2(pos.x - w * 0.16, pos.y + 66.0)]), pos.y + 14.0, STEEL.darkened(0.36), pos.y + 66.0, STEEL.darkened(0.58), 1.0)
		t.rect_h(pos.x - w * 0.13, pos.y + 64.0, w * 0.26, gy - pos.y - 64.0, STEEL.darkened(0.40), STEEL.darkened(0.66))
		t.rect_v(pos.x - w * 0.24, gy - 12.0, w * 0.48, 12.0, STEEL.darkened(0.34), STEEL.darkened(0.62))
		sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 유리 원통과 그 속의 코어
static func _vessel(p: MeshPainter, x: float, gy: float) -> void:
	var r: float = 118.0
	var top: float = 96.0
	var bot: float = 650.0
	p.rect_h(x - r, top, r, bot - top, Color(0.150, 0.155, 0.184), Color(0.062, 0.064, 0.080))
	p.rect_h(x, top, r, bot - top, Color(0.062, 0.064, 0.080), Color(0.150, 0.155, 0.184))
	# 코어를 붙드는 고리와 전극
	for e in [[206.0, 74.0], [262.0, 58.0], [486.0, 58.0], [542.0, 74.0]]:
		var ry: float = float(e[0])
		var rw: float = float(e[1])
		p.oval(Vector2(x, ry), rw, 13.0, STEEL.lightened(0.10))
		p.oval(Vector2(x, ry - 3.0), rw - 12.0, 8.0, Color(0.052, 0.054, 0.068))
	for e in [[top, 214.0], [534.0, bot]]:
		p.rect_h(x - 13.0, float(e[0]), 26.0, float(e[1]) - float(e[0]), STEEL.lightened(0.04), STEEL.darkened(0.44))
	for s in [-1.0, 1.0]:
		for k in 2:
			var y0: float = 206.0 if k == 0 else 542.0
			p.line(Vector2(x + float(s) * 70.0, y0), Vector2(x + float(s) * 54.0, y0 + (58.0 if k == 0 else -58.0)), 6.0, STEEL.darkened(0.10))
	# 코어
	p.begin_light()
	p.glow(Vector2(x, 374.0), 150.0, 190.0, _a(CORE, 0.52), 1.2)
	p.rect_v(x - 4.0, 266.0, 8.0, 76.0, _a(CORE, 0.10), _a(CORE, 0.75))
	p.rect_v(x - 4.0, 406.0, 8.0, 76.0, _a(CORE, 0.75), _a(CORE, 0.10))
	p.end_light()
	p.begin_light(MeshPainter.PULSE, 0.0)
	p.oval(Vector2(x, 374.0), 50.0, 54.0, _a(CORE, 0.55))
	p.glow(Vector2(x, 374.0), 104.0, 112.0, _a(CORE, 0.60))
	p.end_light()
	p.disc(Vector2(x, 374.0), 31.0, Color(0.96, 0.97, 1.0))
	for k in 5:
		var a: float = TAU * k / 5.0 + 0.4
		p.line(Vector2(x, 374.0) + Vector2.from_angle(a) * 8.0, Vector2(x, 374.0) + Vector2.from_angle(a + 0.5) * 30.0, 2.4, Color(0.62, 0.66, 0.80))
	# 유리의 반사와 위아래 마개
	p.begin_light()
	p.rect_h(x - r + 10.0, top, 17.0, bot - top, _a(CORE, 0.20), _a(CORE, 0.02))
	p.rect_h(x + r - 34.0, top, 24.0, bot - top, _a(CORE, 0.02), _a(CORE, 0.13))
	p.end_light()
	p.grain = _metal(0.16)
	for e in [[88.0, 44.0], [bot - 8.0, 46.0]]:
		p.rect_v(x - r - 20.0, float(e[0]), r * 2.0 + 40.0, float(e[1]), STEEL.lightened(0.10), STEEL.darkened(0.46))
	# 받침대. 앞에 지켜야 할 장치가 서므로 어둡고 밋밋하다.
	p.poly_v(PackedVector2Array([Vector2(x - r - 8.0, bot + 36.0), Vector2(x + r + 8.0, bot + 36.0), Vector2(x + r + 74.0, gy), Vector2(x - r - 74.0, gy)]), bot + 36.0, STEEL.darkened(0.40), gy, STEEL.darkened(0.68), 1.0)
	p.grain = 0.0
	for s in [-1.0, 1.0]:
		for k in 3:
			p.path(PackedVector2Array([Vector2(x + float(s) * (r + 6.0), bot + 14.0 + 9.0 * k), Vector2(x + float(s) * (r + 90.0 + 20.0 * k), bot + 60.0 + 12.0 * k), Vector2(x + float(s) * (r + 150.0 + 34.0 * k), gy)]), 7.0, Color(0.044, 0.046, 0.058))
