class_name Power
extends RefCounted

# 전기를 다루는 곳(변전소 세 방). 전기가 흐르는 길을 따라간다: 송전선 인입, 변압기 마당, 배전 제어실.
# 막2 색(녹회색 강재, 창백한 형광 백색). 불꽃과 방전은 게임 장치가 그리므로 배경에는 넣지 않는다.
# 통신 중계소 세 방은 Relay.gd 에 있다.

const FLUO: Color = Color(0.863, 0.922, 0.867)
const STEEL: Color = Color(0.186, 0.218, 0.208)
const PANEL: Color = Color(0.146, 0.174, 0.164)
const CONC: Color = Color(0.150, 0.170, 0.160)
const PORCELAIN: Color = Color(0.250, 0.172, 0.128)
const WIRE: Color = Color(0.022, 0.028, 0.028)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_substation:0":
			switchyard(c)
		"route_substation:1":
			transformer_yard(c)
		"route_substation:2":
			control_room(c)
		_:
			return Relay.build(c)
	return true

static func _skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.300, 0.330, 0.310), Color(0.138, 0.156, 0.146), Color(0.92, 0.98, 0.93), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.28))

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# ── 바깥 풍경 ─────────────────────────────────────────────

# 옅은 구름이 낀 밤하늘과 지평선으로 멀어지는 송전탑. towers = [[x, 높이], ...] 가까운 것부터.
static func _night(c: RoomCtx, towers: Array, rng: RandomNumberGenerator) -> void:
	var p: MeshPainter = SkyKit.night(c, Color(0.036, 0.050, 0.060), Color(0.074, 0.096, 0.104), Color(0.168, 0.190, 0.172), 548.0)
	var r: Rect2 = c.span(1.0, 40.0)
	SkyKit.stars(p, Rect2(r.position, Vector2(r.size.x, 300.0)), 70, Color(0.82, 0.90, 0.88), rng)
	SkyKit.clouds(p, Rect2(r.position.x, 170.0, r.size.x, 230.0), 5, Color(0.092, 0.114, 0.118, 0.5), Color(0.210, 0.234, 0.210, 0.22), rng)
	p.commit(c.host, -22, "ArtSky")
	var b: MeshPainter = c.layer(0.82, Color(0.100, 0.124, 0.122), 0.30)
	var s: Rect2 = c.span(0.82, 40.0)
	SkyKit.city(b, s.position.x, s.end.x, 566.0, 12.0, 46.0, Color(0.066, 0.084, 0.084), Color(0.84, 0.88, 0.76, 0.7), rng, 0.14, 0.42)
	var prev: Vector2 = Vector2.ZERO
	for e in towers:
		var tx: float = float(e[0])
		var th: float = float(e[1])
		var by: float = 552.0 + th * 0.07
		var k: float = th / 330.0
		MachineProps.lattice_tower(b, tx, by, 74.0 * k, 13.0 * k, th, Color(0.080, 0.100, 0.100), 3.4 * k + 0.6)
		for arm in [0.02, 0.16]:
			var ay: float = by - th * (1.0 - float(arm))
			b.rect(tx - 54.0 * k, ay, 108.0 * k, 3.0 * k + 0.8, Color(0.080, 0.100, 0.100))
		var tip: Vector2 = Vector2(tx, by - th * 0.98)
		if prev != Vector2.ZERO:
			for off in [-46.0, 46.0]:
				b.cable(Vector2(prev.x + float(off) * k * 1.3, prev.y), Vector2(tip.x + float(off) * k, tip.y), 16.0 + 22.0 * k, 1.1, Color(0.052, 0.066, 0.067), 12)
		prev = tip
	b.commit(c.host, -21, "ArtFar")

# 울타리와 그 앞의 낮은 둔덕
static func _fence_line(c: RoomCtx, x0: float, x1: float, rng: RandomNumberGenerator) -> void:
	var m: MeshPainter = c.layer(0.26, Color(0.060, 0.076, 0.074), 0.22)
	var v: Vector2 = c.behind(0.26, x0, x1)
	m.grain = _conc(0.30)
	m.rect_v(v.x, 556.0, v.y, 60.0, Color(0.080, 0.096, 0.090), Color(0.042, 0.052, 0.049))
	m.grain = 0.0
	BackdropProps.fence(m, v.x, 560.0, v.y, 132.0, Color(0.120, 0.142, 0.136), 168.0, true)
	m.commit(c.host, -18, "ArtFence")

# 자갈 마당. 아래로 전선이 지나가는 홈의 단면이 보인다.
static func _yard_floor(p: MeshPainter, sk: TerrainSkin, c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var x0: float = -220.0
	var w: float = c.w + 440.0
	sk.end_wall(p, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(p, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	p.grain = _conc(0.46)
	p.rect_v(x0, gy, w, 46.0, Color(0.196, 0.216, 0.202), Color(0.086, 0.098, 0.092))
	p.grain = 0.0
	for k in int(w / 22.0):
		var at: Vector2 = Vector2(rng.randf_range(x0, x0 + w), gy + rng.randf_range(6.0, 40.0))
		p.oval(at, rng.randf_range(2.0, 5.0), rng.randf_range(1.4, 2.8), Color(0.30, 0.33, 0.31, 0.34) if rng.randf() < 0.4 else Color(0.03, 0.04, 0.04, 0.45))
	p.grain = _conc(0.30)
	p.rect_v(x0, gy + 46.0, w, 260.0, Color(0.058, 0.068, 0.064), Color(0.018, 0.022, 0.021))
	# 전선 홈
	var x: float = x0 + rng.randf_range(60.0, 200.0)
	while x < x0 + w:
		var gw: float = rng.randf_range(150.0, 340.0)
		p.grain = _conc(0.24)
		p.rect_v(x - 9.0, gy + 40.0, gw + 18.0, 86.0, Color(0.104, 0.120, 0.112), Color(0.060, 0.070, 0.066))
		p.rect_v(x, gy + 48.0, gw, 70.0, Color(0.014, 0.018, 0.017), Color(0.028, 0.035, 0.033))
		p.grain = 0.0
		for q in 3:
			BackdropProps.tube_h(p, x, gy + 66.0 + q * 19.0, gw, rng.randf_range(4.0, 7.0), Color(0.056, 0.068, 0.064))
		x += gw + rng.randf_range(260.0, 620.0)
	sk.lip(p, x0, gy, w)

# 철제 가대 위의 발판. 아래 다리는 가늘고 어둡다.
static func _stand(p: MeshPainter, sk: TerrainSkin, pos: Vector2, w: float, gy: float) -> void:
	p.grain = _metal()
	BackdropProps.scaffold(p, pos.x - w * 0.5 + 10.0, pos.y + 12.0, w - 20.0, gy, STEEL.darkened(0.30))
	sk.deck(p, pos.x, pos.y, w, false)

# 문형 철구. 두 다리 위에 트러스 보를 걸치고 애자 줄을 매단다.
static func _portal(p: MeshPainter, x0: float, x1: float, y: float, gy: float, strings: Array) -> void:
	p.grain = _metal()
	for x in [x0, x1]:
		MachineProps.lattice_tower(p, float(x), gy, 78.0, 34.0, gy - y, STEEL.darkened(0.22), 5.0)
	BackdropProps.truss_h(p, x0 - 46.0, y - 30.0, x1 - x0 + 92.0, 34.0, 46.0, 5.0, STEEL.darkened(0.12))
	for e in strings:
		var sx: float = float(e[0])
		var n: int = int(e[1])
		p.rect(sx - 1.0, y + 4.0, 2.0, 14.0, STEEL.darkened(0.3))
		p.grain = 0.0
		MachineProps.insulator(p, sx, y + 20.0, n, 11.0, PORCELAIN)
		p.grain = _metal()
		p.rect_v(sx - 5.0, y + 22.0 + n * 7.0, 10.0, 8.0, STEEL.lightened(0.10), STEEL.darkened(0.3))
	p.grain = 0.0

# 차단기 한 기. 받침 위에 도자기 기둥과 가로 통이 있다. s 는 크기.
static func _breaker(p: MeshPainter, x: float, gy: float, s: float) -> void:
	p.grain = _metal()
	p.rect_v(x - 34.0 * s, gy - 78.0 * s, 68.0 * s, 9.0 * s, STEEL.lightened(0.02), STEEL.darkened(0.40))
	for side in [-1.0, 1.0]:
		p.line(Vector2(x + float(side) * 22.0 * s, gy - 70.0 * s), Vector2(x + float(side) * 30.0 * s, gy), 5.0 * s, STEEL.darkened(0.34))
	p.rect_v(x - 18.0 * s, gy - 112.0 * s, 36.0 * s, 35.0 * s, STEEL.lightened(0.04), STEEL.darkened(0.45))
	p.grain = 0.0
	MachineProps.insulator(p, x, gy - 112.0 * s - 91.0 * s, int(13.0 * s), 14.0 * s, PORCELAIN)
	p.grain = _metal()
	BackdropProps.tube_h(p, x - 46.0 * s, gy - 218.0 * s, 92.0 * s, 13.0 * s, STEEL.darkened(0.06))
	for side in [-1.0, 1.0]:
		p.rect(x + float(side) * 48.0 * s - 4.0, gy - 228.0 * s, 8.0, 20.0 * s, STEEL.lightened(0.10))
	p.grain = 0.0

# 전등 기둥 없이 구조물에 붙는 투광등
static func _flood(p: MeshPainter, x: float, y: float, rot: float, power: float, length: float) -> void:
	MachineProps.floodlight(p, x, y, rot, FLUO, STEEL, length, power)

# ── 변전소 1, 인입 개폐소 ─────────────────────────────────
static func switchyard(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	_night(c, [[1180.0, 330.0], [842.0, 214.0], [636.0, 142.0], [500.0, 96.0], [404.0, 64.0]], rng)
	_fence_line(c, -260.0, 2330.0, rng)
	var p: MeshPainter = c.layer(0.0)
	# 하늘에서 들어오는 송전선
	for e in [[Vector2(-300.0, -60.0), Vector2(520.0, 250.0)], [Vector2(-300.0, -110.0), Vector2(676.0, 250.0)], [Vector2(-300.0, -150.0), Vector2(868.0, 264.0)]]:
		p.cable(e[0], e[1], 46.0, 2.6, WIRE, 22)
	_portal(p, 420.0, 1000.0, 150.0, gy, [[520.0, 11], [676.0, 11], [868.0, 13]])
	_portal(p, 1520.0, 2180.0, 106.0, gy, [[1640.0, 14], [1846.0, 14], [2052.0, 16]])
	# 철구 사이로 이어지는 선. 차단기 머리를 거친다.
	for e in [[Vector2(520.0, 256.0), Vector2(628.0, 418.0), 20.0], [Vector2(676.0, 256.0), Vector2(790.0, 418.0), 22.0], [Vector2(868.0, 270.0), Vector2(1152.0, 402.0), 30.0], [Vector2(1244.0, 400.0), Vector2(1640.0, 234.0), 54.0], [Vector2(852.0, 418.0), Vector2(1846.0, 232.0), 96.0], [Vector2(2052.0, 250.0), Vector2(2360.0, 330.0), 34.0], [Vector2(1846.0, 236.0), Vector2(2360.0, 306.0), 52.0]]:
		p.cable(e[0], e[1], float(e[2]), 2.2, WIRE, 18)
	for e in [[628.0, 0.80], [812.0, 0.84], [1198.0, 0.92], [1470.0, 1.04], [1760.0, 1.12]]:
		_breaker(p, float(e[0]), gy, float(e[1]))
	# 오른쪽 끝. 변압기 마당으로 들어가는 방화벽과 문
	p.grain = _conc(0.34)
	BackdropProps.concrete_wall(p, 2330.0, 250.0, 540.0, gy - 250.0, CONC, rng)
	p.rect_v(2318.0, 238.0, 560.0, 16.0, CONC.lightened(0.14), CONC.darkened(0.24))
	p.rect_h(2318.0, 250.0, 26.0, gy - 250.0, CONC.lightened(0.12), CONC.darkened(0.28))
	p.grain = 0.0
	BackdropProps.sign_plate(p, 214.0, 402.0, 128.0, 62.0, Color(0.250, 0.230, 0.140), [["고압 위험", 20.0, Color(0.050, 0.052, 0.044)], ["변전 구역", 14.0, Color(0.050, 0.052, 0.044)]])
	p.rect(274.0, 464.0, 5.0, gy - 464.0, STEEL.darkened(0.3))
	p.grain = _conc(0.24)
	p.text(Vector2(2478.0, 286.0), "인입 개폐소", 30.0, Color(0.262, 0.290, 0.272), 0.5, 2.0, 1.2, 0.5)
	p.text(Vector2(2478.0, 326.0), "활선 주의", 21.0, Color(0.250, 0.276, 0.258), 0.5, 1.0, 0.8, 0.45)
	p.grain = 0.0
	_flood(p, 1004.0, 104.0, PI * 0.5 + 0.30, 1.0, 640.0)
	_flood(p, 2176.0, 60.0, PI * 0.5 + 0.22, 0.72, 640.0)
	_flood(p, 424.0, 106.0, PI * 0.5 + 0.10, 0.34, 560.0)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	_yard_floor(t, sk, c)
	t.begin_light()
	t.glow(Vector2(820.0, gy + 6.0), 340.0, 17.0, _a(FLUO, 0.34))
	t.glow(Vector2(2030.0, gy + 6.0), 300.0, 16.0, _a(FLUO, 0.26))
	t.end_light()
	for e in c.platforms():
		var d: Dictionary = e
		_stand(t, sk, d.get("pos", Vector2.ZERO), float(d.get("w", 160.0)), gy)
	t.commit(c.host, 0, "ArtGround")

# ── 변전소 2, 변압기 마당 ─────────────────────────────────
# 변압기와 방화벽이 오른쪽으로 갈수록 커진다. 빛은 방화벽 위 투광등에서 온다.
static func transformer_yard(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	_night(c, [[1500.0, 300.0], [1240.0, 190.0], [1080.0, 122.0], [976.0, 80.0]], rng)
	# 방화벽 사이로 보이는 다음 줄의 변압기와 시설 본체
	var b: MeshPainter = c.layer(0.40, Color(0.060, 0.076, 0.074), 0.30)
	var v: Vector2 = c.behind(0.40, -260.0, c.w + 260.0)
	b.grain = _conc(0.30)
	b.rect_v(v.x, 536.0, v.y, 80.0, Color(0.076, 0.090, 0.085), Color(0.040, 0.050, 0.047))
	var fx: float = c.par(0.40, 3300.0)
	b.rect_v(fx - 420.0, 170.0, 1400.0, 380.0, Color(0.110, 0.130, 0.124), Color(0.066, 0.080, 0.076))
	b.rect_v(fx - 420.0, 164.0, 1400.0, 10.0, Color(0.150, 0.172, 0.164), Color(0.080, 0.096, 0.090))
	b.grain = _metal(0.12)
	for e in [[90.0, 200.0, 150.0], [760.0, 240.0, 170.0], [1290.0, 260.0, 190.0]]:
		MachineProps.transformer(b, float(e[0]), 560.0, float(e[1]), float(e[2]), STEEL.darkened(0.36), PORCELAIN.darkened(0.3))
	b.grain = 0.0
	b.begin_light()
	b.glow(Vector2(fx - 120.0, 270.0), 380.0, 190.0, _a(FLUO, 0.16))
	b.end_light()
	b.commit(c.host, -19, "ArtMid")

	var p: MeshPainter = c.layer(0.0)
	# 머리 위 모선
	for e in [[206.0, 5.0], [178.0, 5.0]]:
		p.grain = _metal()
		BackdropProps.tube_h(p, -260.0, float(e[0]), 3100.0, float(e[1]), STEEL.darkened(0.10))
	p.grain = 0.0
	for sx in [262.0, 1070.0, 1754.0, 2640.0]:
		MachineProps.insulator(p, float(sx), 122.0, 7, 9.0, PORCELAIN)
		p.rect(float(sx) - 1.0, -320.0, 2.0, 436.0, STEEL.darkened(0.42))
	# 변압기 셋
	p.grain = _metal()
	MachineProps.transformer(p, 420.0, gy, 330.0, 176.0, STEEL.darkened(0.08), PORCELAIN)
	MachineProps.transformer(p, 1196.0, gy, 440.0, 220.0, STEEL.darkened(0.06), PORCELAIN)
	MachineProps.transformer(p, 2030.0, gy, 580.0, 268.0, STEEL.darkened(0.04), PORCELAIN)
	p.grain = 0.0
	for e in [[Vector2(453.0, 368.0), Vector2(380.0, 206.0)], [Vector2(545.0, 368.0), Vector2(600.0, 206.0)], [Vector2(1240.0, 324.0), Vector2(1150.0, 206.0)], [Vector2(1363.0, 324.0), Vector2(1420.0, 206.0)], [Vector2(2088.0, 276.0), Vector2(1990.0, 206.0)], [Vector2(2250.0, 276.0), Vector2(2330.0, 206.0)]]:
		p.cable(e[0], e[1], 10.0, 2.2, WIRE, 10)
	# 방화벽. 오른쪽으로 갈수록 높다.
	for e in [[866.0, 58.0, 316.0], [1790.0, 74.0, 238.0], [2770.0, 96.0, 160.0]]:
		_firewall(p, float(e[0]), float(e[1]), float(e[2]), gy)
	# 오른쪽 건물. 배전 제어실 입구
	p.grain = _conc(0.32)
	BackdropProps.concrete_wall(p, 3200.0, 176.0, c.w + 260.0 - 3200.0, gy - 176.0, CONC, rng)
	p.rect_v(3188.0, 162.0, c.w + 280.0 - 3188.0, 18.0, CONC.lightened(0.14), CONC.darkened(0.24))
	p.rect_h(3188.0, 176.0, 24.0, gy - 176.0, CONC.lightened(0.12), CONC.darkened(0.26))
	p.grain = 0.0
	BackdropProps.window_lit(p, 3270.0, 262.0, 118.0, 52.0, FLUO, STEEL, 3, 1, 0.55)
	p.grain = _conc(0.24)
	for e in [["T1", 895.0, 366.0, 28.0], ["T2", 1827.0, 300.0, 34.0], ["T3", 2818.0, 236.0, 40.0]]:
		p.text(Vector2(float(e[1]), float(e[2])), str(e[0]), float(e[3]), Color(0.290, 0.322, 0.302), 0.5, 2.0, 1.6, 0.4)
	p.grain = 0.0
	_flood(p, 1828.0, 226.0, PI * 0.5 + 0.62, 1.0, 560.0)
	_flood(p, 2816.0, 148.0, PI * 0.5 + 0.56, 0.62, 620.0)
	_flood(p, 894.0, 304.0, PI * 0.5 + 0.52, 0.36, 420.0)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	_yard_floor(t, sk, c)
	t.begin_light()
	t.glow(Vector2(1560.0, gy + 6.0), 360.0, 17.0, _a(FLUO, 0.32))
	t.glow(Vector2(2520.0, gy + 6.0), 300.0, 16.0, _a(FLUO, 0.22))
	t.end_light()
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		if pos.y < 360.0:
			# 모선 아래 매단 점검 발판
			t.grain = _metal()
			for k in [0.10, 0.90]:
				t.rect_h(pos.x - w * 0.5 + w * float(k) - 1.5, 208.0, 3.0, pos.y - 218.0, STEEL.darkened(0.12), STEEL.darkened(0.5))
			sk.deck(t, pos.x, pos.y, w, false)
		else:
			_stand(t, sk, pos, w, gy)
	t.commit(c.host, 0, "ArtGround")

# 변압기 사이의 방화벽. 옆에서 본 두께와 그을음이 보인다.
static func _firewall(p: MeshPainter, x: float, w: float, top: float, gy: float) -> void:
	p.grain = _conc(0.36)
	p.rect_h(x, top, w, gy - top, CONC.lightened(0.10), CONC.darkened(0.30))
	p.rect_h(x + w, top + 8.0, 22.0, gy - top - 8.0, CONC.darkened(0.46), CONC.darkened(0.66))
	p.rect_v(x - 7.0, top - 12.0, w + 36.0, 14.0, CONC.lightened(0.16), CONC.darkened(0.26))
	var y: float = top + 92.0
	while y < gy - 30.0:
		p.rect(x, y, w, 2.0, Color(0, 0, 0, 0.34))
		y += 104.0
	p.glow(Vector2(x + w * 0.5, gy - 60.0), w * 0.9, 110.0, Color(0.020, 0.026, 0.024, 0.55), 1.2)
	p.grain = 0.0

# ── 변전소 3, 배전 제어실 ─────────────────────────────────
# 벽 길이의 계통도가 방을 채운다. 창 너머로 지나온 변압기 마당이 보이고, 오른쪽 끝에서 전선이 수직구로 내려간다.
static func control_room(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var b: MeshPainter = c.layer(0.55)
	var v: Vector2 = c.behind(0.55, 130.0, 560.0)
	b.sky(v.x, 150.0, v.y, 330.0, [[0.0, Color(0.030, 0.042, 0.048)], [0.7, Color(0.080, 0.098, 0.096)], [1.0, Color(0.120, 0.136, 0.124)]])
	b.grain = _metal(0.10)
	MachineProps.transformer(b, c.par(0.55, 250.0), 492.0, 240.0, 150.0, STEEL.darkened(0.42), PORCELAIN.darkened(0.4))
	MachineProps.lattice_tower(b, c.par(0.55, 470.0) + 90.0, 492.0, 60.0, 14.0, 290.0, Color(0.076, 0.094, 0.092), 3.0)
	b.grain = 0.0
	b.begin_light()
	b.glow(Vector2(c.par(0.55, 420.0), 250.0), 240.0, 150.0, _a(FLUO, 0.30))
	b.end_light()
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	Cooling._ceiling(p, -260.0, c.w + 260.0, 88.0, PANEL, rng)
	# 왼쪽 벽과 창(130~560, y 176~440)
	p.grain = _conc(0.28)
	var wall: Color = Color(0.140, 0.162, 0.152)
	p.rect_v(-260.0, 108.0, 390.0, gy - 108.0, wall, wall.darkened(0.34))
	p.rect_v(130.0, 108.0, 430.0, 68.0, wall, wall.darkened(0.08))
	p.rect_v(130.0, 440.0, 430.0, gy - 440.0, wall.darkened(0.20), wall.darkened(0.38))
	p.rect_v(560.0, 108.0, c.w + 260.0 - 560.0, gy - 108.0, wall, wall.darkened(0.36))
	p.grain = _metal()
	for e in [[122.0, 14.0], [296.0, 8.0], [456.0, 8.0], [552.0, 14.0]]:
		p.rect_h(float(e[0]), 170.0, float(e[1]), 278.0, STEEL.lightened(0.08), STEEL.darkened(0.46))
	p.rect_v(118.0, 166.0, 452.0, 12.0, STEEL.lightened(0.10), STEEL.darkened(0.36))
	p.rect_v(112.0, 438.0, 464.0, 14.0, STEEL.lightened(0.06), STEEL.darkened(0.40))
	_mimic(p, 660.0, 150.0, 1290.0, 226.0, rng)
	# 배전반 열. 묶음마다 높이가 같고 틈의 폭은 다르다.
	p.grain = _metal()
	var lamps: Array = [Color(0.78, 0.92, 0.80), Color(0.95, 0.78, 0.42)]
	for e in [[668.0, 5, 62.0], [1010.0, 4, 62.0], [1306.0, 6, 62.0], [1722.0, 3, 62.0]]:
		MachineProps.switchgear(p, float(e[0]), gy, int(e[1]), float(e[2]), 168.0, STEEL.darkened(0.16), lamps, rng, 0.75)
	# 전선 다발이 모여 바닥의 수직구로 내려간다
	p.grain = 0.0
	BackdropProps.cable_tray(p, 560.0, 128.0, 1700.0, STEEL.darkened(0.20), rng, 2)
	p.grain = _conc(0.24)
	p.rect_v(2176.0, 140.0, 236.0, gy - 140.0, Color(0.020, 0.025, 0.024), Color(0.034, 0.042, 0.040))
	p.grain = 0.0
	for k in 13:
		var cx: float = 2196.0 + k * 15.6 + rng.randf_range(-3.0, 3.0)
		var from: Vector2 = Vector2(2120.0 - k * 6.0, 118.0 + k * 1.2)
		p.path(PackedVector2Array([from, Vector2(cx - 26.0, 124.0 + k * 1.2), Vector2(cx - 6.0, 142.0), Vector2(cx, 176.0), Vector2(cx + rng.randf_range(-3.0, 3.0), 380.0), Vector2(cx, gy + 40.0)]), rng.randf_range(5.0, 9.0), Color(0.060, 0.074, 0.070).lightened(rng.randf_range(0.0, 0.10)))
	p.grain = _metal()
	for y in [214.0, 330.0, 470.0]:
		p.rect_v(2170.0, float(y), 248.0, 8.0, STEEL.lightened(0.06), STEEL.darkened(0.42))
	p.rect_h(2162.0, 132.0, 16.0, gy - 132.0, STEEL.lightened(0.08), STEEL.darkened(0.46))
	p.rect_h(2410.0, 132.0, 16.0, gy - 132.0, STEEL, STEEL.darkened(0.54))
	MachineProps.switchgear(p, 2478.0, gy, 1, 62.0, 168.0, STEEL.darkened(0.16), lamps, rng, 0.6)
	p.grain = _conc(0.24)
	p.text(Vector2(66.0, 236.0), "배전", 32.0, Color(0.268, 0.300, 0.282), 0.5, 2.0, 1.4, 0.45)
	p.text(Vector2(66.0, 278.0), "제어실", 32.0, Color(0.268, 0.300, 0.282), 0.5, 2.0, 1.4, 0.45)
	p.text(Vector2(66.0, 326.0), "차단기", 21.0, Color(0.256, 0.286, 0.268), 0.5, 1.0, 0.8, 0.4)
	p.grain = 0.0
	BackdropProps.tube_lamp(p, 836.0, 136.0, 150.0, FLUO, STEEL, gy, 0.60)
	BackdropProps.tube_lamp(p, 1420.0, 136.0, 180.0, FLUO, STEEL, gy, 0.95)
	BackdropProps.tube_lamp(p, 2540.0, 176.0, 110.0, FLUO, STEEL, gy, 0.42)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	_cable_floor(t, sk, -220.0, c.w + 220.0, gy, rng)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		t.grain = _metal()
		for k in [0.10, 0.90]:
			t.rect_h(pos.x - w * 0.5 + w * float(k) - 1.5, 132.0, 3.0, pos.y - 142.0, STEEL.darkened(0.12), STEEL.darkened(0.5))
		sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 계통도. 가로 모선에서 갈라진 선이 차단기 기호와 변압기 기호를 지나 아래로 내려간다. 살아 있는 줄만 밝다.
static func _mimic(p: MeshPainter, x: float, y: float, w: float, h: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.14)
	p.rect_v(x - 14.0, y - 14.0, w + 28.0, h + 28.0, STEEL.lightened(0.04), STEEL.darkened(0.48))
	var px: float = x
	while px < x + w - 1.0:
		var pw: float = minf(rng.randf_range(150.0, 260.0), x + w - px)
		p.rect_v(px, y, pw - 2.0, h, Color(0.092, 0.116, 0.108), Color(0.068, 0.086, 0.080))
		px += pw
	p.grain = 0.0
	var live: Color = Color(0.62, 0.74, 0.64, 0.62)
	var dead: Color = Color(0.25, 0.30, 0.27, 0.70)
	for e in [[y + 34.0, 0.02, 0.62, live], [y + 34.0, 0.66, 0.98, dead], [y + 128.0, 0.05, 0.40, dead], [y + 128.0, 0.44, 0.95, live]]:
		p.rect(x + w * float(e[1]), float(e[0]), w * (float(e[2]) - float(e[1])), 3.0, e[3])
	var bx: float = x + 46.0
	var k: int = 0
	while bx < x + w - 40.0:
		var top: float = y + (34.0 if k % 3 != 2 else 128.0)
		var len_y: float = 94.0 if k % 3 == 0 else rng.randf_range(56.0, 78.0)
		var col: Color = live if rng.randf() < 0.58 else dead
		p.rect(bx - 1.2, top, 2.4, len_y, col)
		# 차단기 기호. 네모가 차 있으면 닫힘, 비면 열림.
		p.rect(bx - 6.0, top + 18.0, 12.0, 12.0, col)
		if col == dead:
			p.rect(bx - 4.0, top + 20.0, 8.0, 8.0, Color(0.078, 0.098, 0.091))
		if k % 3 != 0:
			p.ring(Vector2(bx, top + len_y + 8.0), 7.0, 9.4, col, 18)
			p.ring(Vector2(bx, top + len_y + 19.0), 7.0, 9.4, col, 18)
		if rng.randf() < 0.55:
			p.begin_light(MeshPainter.STEADY if rng.randf() < 0.7 else MeshPainter.LED, rng.randf())
			p.glint(Vector2(bx + 15.0, top + 24.0), 8.0, Color(0.80, 0.94, 0.82, 0.60) if col == live else Color(0.95, 0.74, 0.40, 0.40))
			p.end_light()
		bx += rng.randf_range(52.0, 104.0)
		k += 1
	p.begin_light()
	p.glow(Vector2(x + w * 0.60, y + h * 0.5), w * 0.40, h * 0.9, Color(0.62, 0.78, 0.66, 0.10), 1.5)
	p.end_light()

# 뜬 바닥. 아래로 전선 다발이 층층이 지나간다.
static func _cable_floor(p: MeshPainter, sk: TerrainSkin, x0: float, x1: float, gy: float, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	p.grain = _conc(0.20)
	p.rect_v(x0, gy, w, 18.0, sk.top.darkened(0.20), sk.top.darkened(0.50))
	var jx: float = x0 + 20.0
	while jx < x1:
		p.rect(jx, gy + 3.0, 1.6, 15.0, Color(0, 0, 0, 0.42))
		jx += 88.0
	p.rect_v(x0, gy + 18.0, w, 5.0, sk.body.lightened(0.12), sk.body.darkened(0.30))
	p.rect_v(x0, gy + 23.0, w, 280.0, Color(0.016, 0.020, 0.019), Color(0.030, 0.037, 0.035))
	p.grain = 0.0
	var px: float = x0 + 64.0
	while px < x1:
		p.rect_h(px, gy + 23.0, 6.0, 118.0, sk.body.darkened(0.30), sk.body.darkened(0.62))
		p.rect_v(px - 9.0, gy + 134.0, 24.0, 7.0, sk.body.darkened(0.36), sk.body.darkened(0.62))
		px += rng.randf_range(170.0, 290.0)
	for k in 9:
		var y: float = gy + 46.0 + k * 10.0 + rng.randf_range(-2.0, 2.0)
		var pts: PackedVector2Array = PackedVector2Array()
		var x: float = x0
		while x < x1 + 160.0:
			pts.append(Vector2(x, y + rng.randf_range(-4.0, 4.0) + 5.0 * sin(x * 0.006 + k)))
			x += 150.0
		p.path(pts, rng.randf_range(4.0, 8.0), Color(0.060, 0.074, 0.069).darkened(0.05 * k))
	p.rect_v(x0, gy + 141.0, w, 160.0, Color(0.046, 0.056, 0.052), Color(0.016, 0.020, 0.019))
	sk.lip(p, x0, gy, w)
