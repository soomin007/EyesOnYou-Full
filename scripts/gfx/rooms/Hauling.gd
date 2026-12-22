class_name Hauling
extends RefCounted

# 무거운 것을 옮기는 곳: 화물 리프트 세 방과 차량 엄폐 통로 두 방.
# 막4 색(잿빛, 투광 백). 화물 리프트는 세로와 깊이의 방이다: 벽이 뚫려 맞은편 층들의 단면이 보이고 발밑이 비어 있다.
# 움직이는 리프트와 부서지는 차량은 게임 장치가 그린다. 배경은 그것이 타고 다니는 궤도와 줄을 그린다.

const FLOOD: Color = Color(0.945, 0.937, 0.902)
const STEEL: Color = Color(0.205, 0.207, 0.210)
const CONC: Color = Color(0.162, 0.162, 0.160)
const AIR: Color = Color(0.106, 0.110, 0.118)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_freight_lift:0":
			lift_yard(c)
		"route_freight_lift:1":
			lift_relay(c)
		"route_freight_lift:2":
			lift_gantry(c)
		"route_car_cover:0":
			road(c)
		"route_car_cover:1":
			motor_yard(c)
		_:
			return false
	return true

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# ── 리프트 갱 ─────────────────────────────────────────────

# 가시가 깔린 구간이 갱이다. [[왼쪽, 오른쪽], ...]
static func _pits(c: RoomCtx) -> Array:
	var out: Array = []
	for e in c.layout.get("spikes", []):
		var d: Dictionary = e
		var x: float = float(d.get("x", 0.0))
		var w: float = float(d.get("w", 0.0))
		out.append([x - w * 0.5 - 8.0, x + w * 0.5 + 8.0])
	return out

# 갱 맞은편 층들의 단면. 아래로 갈수록 어두워진다. gap 은 층 높이.
static func _far_floors(c: RoomCtx, x0: float, x1: float, gap: float, power: float, rng: RandomNumberGenerator) -> void:
	var p: MeshPainter = c.layer(0.46, AIR, 0.10)
	var v: Vector2 = c.behind(0.46, x0, x1)
	p.grain = _conc(0.20)
	p.rect_v(v.x, -420.0, v.y, 660.0, Color(0.122, 0.123, 0.127), Color(0.142, 0.143, 0.146))
	p.rect_v(v.x, 240.0, v.y, 620.0, Color(0.142, 0.143, 0.146), Color(0.026, 0.026, 0.027))
	p.grain = 0.0
	var fy: float = 600.0 + 118.0 - gap * 6.0
	while fy < 860.0:
		var deep: float = clampf((fy - 260.0) / 520.0, 0.0, 1.0)
		var tone: float = 0.74 * deep
		var x: float = v.x - rng.randf_range(0.0, 160.0)
		while x < v.x + v.y:
			var w: float = rng.randf_range(150.0, 360.0)
			var h: float = gap * 0.66
			p.rect_v(x, fy - h, w, h, Color(0.056, 0.057, 0.060).darkened(tone), Color(0.084, 0.085, 0.087).darkened(tone))
			if rng.randf() < 0.24:
				p.begin_light()
				p.glow(Vector2(x + w * 0.5, fy - h * 0.55), w * 0.60, h * 0.72, _a(FLOOD, 0.36 * power * (1.0 - 0.55 * deep)), 1.2)
				p.rect(x + w * 0.30, fy - h + 5.0, w * 0.40, 3.0, _a(FLOOD, 0.82 * power * (1.0 - 0.5 * deep)))
				p.end_light()
				p.rect_v(x + w * rng.randf_range(0.16, 0.66), fy - h * 0.72, 30.0, h * 0.72, Color(0.040, 0.040, 0.042), Color(0.026, 0.026, 0.027))
			p.rect(x, fy - 26.0, w, 2.0, Color(0.150, 0.151, 0.153).darkened(tone))
			x += w + rng.randf_range(26.0, 130.0)
		p.rect_v(v.x, fy, v.y, 15.0, Color(0.226, 0.227, 0.226).darkened(tone), Color(0.110, 0.110, 0.110).darkened(tone))
		fy += gap
	# 맞은편 벽의 안내 궤도
	p.grain = _metal(0.10)
	var gx: float = v.x + rng.randf_range(120.0, 260.0)
	while gx < v.x + v.y:
		p.rect_h(gx, -420.0, 9.0, 1280.0, Color(0.104, 0.105, 0.107), Color(0.050, 0.050, 0.052))
		if rng.randf() < 0.6:
			p.rect_h(gx + 74.0, -420.0, 9.0, 1280.0, Color(0.092, 0.093, 0.095), Color(0.044, 0.044, 0.046))
		gx += rng.randf_range(380.0, 760.0)
	p.grain = 0.0
	p.rect_v(v.x, 520.0, v.y, 340.0, Color(0.016, 0.016, 0.017, 0.0), Color(0.016, 0.016, 0.017, 0.74))
	p.commit(c.host, -20, "ArtShaft")

# 갱이 뚫린 벽. holes = [[왼쪽, 오른쪽], ...]
static func _wall(p: MeshPainter, c: RoomCtx, holes: Array, rng: RandomNumberGenerator) -> void:
	var x: float = -260.0
	var ends: Array = holes.duplicate()
	ends.append([c.w + 260.0, c.w + 260.0])
	for e in ends:
		var a: float = float(e[0])
		if a - x > 4.0:
			p.grain = _conc(0.36)
			BackdropProps.concrete_wall(p, x, -200.0, a - x, c.gy + 200.0, CONC.darkened(0.10), rng)
			# 벽의 잘린 두께
			if x > -200.0:
				p.rect_h(x, -200.0, 20.0, c.gy + 200.0, CONC.lightened(0.10), CONC.darkened(0.20))
			if a < c.w:
				p.rect_h(a - 22.0, -200.0, 22.0, c.gy + 200.0, CONC.darkened(0.34), CONC.darkened(0.62))
			p.grain = 0.0
		x = float(e[1])

# 세로 궤도. 두 줄의 형강과 가로대, 줄과 균형추.
static func _rails(p: MeshPainter, x: float, half: float, y0: float, y1: float, weight_y: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal()
	for s in [-1.0, 1.0]:
		p.rect_h(x + float(s) * half - 7.0, y0, 14.0, y1 - y0, STEEL.darkened(0.06), STEEL.darkened(0.56))
		p.rect(x + float(s) * half - 1.0, y0, 2.0, y1 - y0, STEEL.lightened(0.14))
	var y: float = y0 + 60.0
	while y < y1 - 20.0:
		p.rect_v(x - half, y, half * 2.0, 7.0, STEEL.darkened(0.24), STEEL.darkened(0.58))
		y += rng.randf_range(96.0, 170.0)
	p.grain = 0.0
	for off in [-16.0, 14.0]:
		p.rect(x + float(off), y0, 1.8, y1 - y0, Color(0.070, 0.070, 0.072))
	# 균형추. 철판을 쌓은 덩어리.
	var cx: float = x + half + 40.0
	p.rect(cx - 1.0, y0, 2.0, weight_y - y0, Color(0.070, 0.070, 0.072))
	for k in 9:
		p.rect_v(cx - 20.0, weight_y + k * 13.0, 40.0, 11.0, STEEL.darkened(0.12 + 0.03 * k), STEEL.darkened(0.52))
	# 머리의 도르래
	p.rect_v(x - half - 26.0, y0 - 14.0, half * 2.0 + 116.0, 16.0, STEEL.lightened(0.06), STEEL.darkened(0.46))
	for q in [x - 2.0, cx]:
		p.disc(Vector2(float(q), y0 + 4.0), 17.0, STEEL.darkened(0.30))
		p.disc(Vector2(float(q), y0 + 4.0), 11.0, STEEL.darkened(0.56))
		p.disc(Vector2(float(q), y0 + 4.0), 4.0, STEEL.lightened(0.10))

# 갱을 건너는 가로 궤도. 리프트가 지나는 길 바로 아래로 어두운 트러스가 놓인다.
static func _track(p: MeshPainter, d: Dictionary, hang_y: float, rng: RandomNumberGenerator) -> void:
	var a: Vector2 = d.get("from", Vector2.ZERO)
	var b: Vector2 = d.get("to", Vector2.ZERO)
	var half: float = float(d.get("w", 170.0)) * 0.5
	var x0: float = minf(a.x, b.x) - half - 20.0
	var x1: float = maxf(a.x, b.x) + half + 20.0
	var y: float = a.y + 20.0
	p.grain = _metal()
	BackdropProps.truss_h(p, x0, y, x1 - x0, 20.0, 38.0, 4.0, STEEL.darkened(0.34))
	for x in [x0 + 6.0, lerpf(x0, x1, 0.46), x1 - 12.0]:
		p.rect_h(float(x), hang_y, 6.0, y - hang_y, STEEL.darkened(0.30), STEEL.darkened(0.62))
	for x in [x0 - 8.0, x1 - 2.0]:
		p.rect_v(float(x), y - 22.0, 10.0, 46.0, STEEL.darkened(0.10), STEEL.darkened(0.50))
	p.grain = 0.0

# 바닥. 갱 위는 격자 덮개만 있고 그 아래로 어둠과 아래층 불빛이 보인다.
static func _ground(c: RoomCtx, pits: Array, rng: RandomNumberGenerator) -> void:
	var sk: TerrainSkin = Relay.skin()
	var t: MeshPainter = c.layer(0.0)
	var gy: float = c.gy
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	var x: float = -220.0
	var ends: Array = pits.duplicate()
	ends.append([c.w + 220.0, c.w + 220.0])
	for e in ends:
		var a: float = float(e[0])
		var w: float = a - x
		t.grain = sk.grain
		t.rect_v(x, gy, w, 40.0, sk.top.darkened(0.20), sk.top.darkened(0.52))
		t.rect_v(x, gy + 40.0, w, 260.0, Color(0.076, 0.076, 0.076), Color(0.020, 0.020, 0.021))
		var jx: float = x + rng.randf_range(30.0, 90.0)
		while jx < a - 10.0:
			t.line(Vector2(jx, gy + 3.0), Vector2(jx - 14.0, gy + 40.0), 1.3, Color(0, 0, 0, 0.34))
			jx += rng.randf_range(130.0, 260.0)
		t.rect(x, gy + 40.0, w, 1.6, Color(0, 0, 0, 0.5))
		if x > 0.0:
			t.rect_h(x, gy + 6.0, 16.0, 290.0, sk.top.darkened(0.30), sk.top.darkened(0.62))
		if a < c.w:
			t.rect_h(a - 16.0, gy + 6.0, 16.0, 290.0, sk.top.darkened(0.58), sk.top.darkened(0.80))
		t.grain = 0.0
		sk.lip(t, x, gy, w)
		x = float(e[1])
	for e in pits:
		var a: float = float(e[0])
		var b: float = float(e[1])
		t.rect_v(a, gy, b - a, 13.0, STEEL.darkened(0.30), STEEL.darkened(0.66))
		var gx: float = a + 10.0
		while gx < b - 6.0:
			t.rect(gx, gy + 3.0, 7.0, 7.0, Color(0.010, 0.010, 0.011))
			gx += 14.0
		var bx: float = a + rng.randf_range(80.0, 150.0)
		while bx < b - 50.0:
			t.rect_h(bx, gy + 13.0, 12.0, 190.0, Color(0.090, 0.090, 0.092, 0.9), Color(0.036, 0.036, 0.037, 0.9))
			bx += rng.randf_range(210.0, 420.0)
	for e in c.platforms():
		var d: Dictionary = e
		sk.deck(t, (d.get("pos", Vector2.ZERO) as Vector2).x, (d.get("pos", Vector2.ZERO) as Vector2).y, float(d.get("w", 160.0)), false)
	t.commit(c.host, 0, "ArtGround")

static func _floor_mark(p: MeshPainter, x: float, y: float, body: String, power: float) -> void:
	p.grain = _conc(0.22)
	p.text(Vector2(x, y), body, 44.0, Color(0.300, 0.300, 0.294), 0.5, 0.0, 2.0, 0.4)
	p.grain = 0.0
	if power > 0.0:
		BackdropProps.caged_lamp(p, x, y - 26.0, 600.0, FLOOD, power)

# ── 화물 리프트 1, 야적장에서 첫 갱으로 ───────────────────
static func lift_yard(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var holes: Array = [[770.0, 1512.0], [1640.0, 2064.0]]
	_far_floors(c, 770.0, 2064.0, 172.0, 0.80, rng)
	var p: MeshPainter = c.layer(0.0)
	_wall(p, c, holes, rng)
	# 야적 구역. 벽에 붙여 쌓은 컨테이너.
	p.grain = _metal(0.12)
	for e in [[-40.0, 0.0, 0.10], [-40.0, 104.0, 0.0], [214.0, 0.0, 0.02], [470.0, 0.0, 0.14], [214.0, 104.0, 0.16], [190.0, 208.0, 0.06]]:
		BackdropProps.container(p, float(e[0]), gy - float(e[1]), 246.0, 104.0, Color(0.132, 0.133, 0.135).darkened(float(e[2])))
	p.grain = 0.0
	_rails(p, 1330.0, 92.0, 96.0, gy, 392.0, rng)
	for e in c.layout.get("moving_platforms", []):
		var d: Dictionary = e
		if absf((d.get("from", Vector2.ZERO) as Vector2).x - (d.get("to", Vector2.ZERO) as Vector2).x) > 10.0:
			_track(p, d, -200.0, rng)
	MachineProps.floodlight(p, 1218.0, 92.0, PI * 0.5 + 0.30, FLOOD, STEEL, 620.0, 1.0)
	MachineProps.floodlight(p, 1850.0, 60.0, PI * 0.5 - 0.10, FLOOD, STEEL, 520.0, 0.42)
	_floor_mark(p, 2240.0, 252.0, "2", 0.66)
	_floor_mark(p, 1576.0, 232.0, "1", 0.0)
	p.commit(c.host, -12, "ArtWall")
	_ground(c, _pits(c), rng)

# ── 화물 리프트 2, 환승 갱 ────────────────────────────────
static func lift_relay(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var holes: Array = [[636.0, 2064.0], [2356.0, 2724.0]]
	_far_floors(c, 636.0, 2724.0, 150.0, 1.0, rng)
	var p: MeshPainter = c.layer(0.0)
	_wall(p, c, holes, rng)
	# 갱을 가로지르는 큰 보. 뒤쪽으로 물려 어둡다.
	p.grain = _metal()
	BackdropProps.truss_h(p, 636.0, 128.0, 1428.0, 58.0, 118.0, 8.0, STEEL.darkened(0.30))
	BackdropProps.truss_h(p, 2356.0, 172.0, 368.0, 46.0, 92.0, 7.0, STEEL.darkened(0.30))
	p.grain = 0.0
	for e in c.layout.get("moving_platforms", []):
		var d: Dictionary = e
		_track(p, d, 186.0 if (d.get("from", Vector2.ZERO) as Vector2).x < 2100.0 else 218.0, rng)
	# 매달린 줄과 갈고리
	for e in [[812.0, 330.0], [1300.0, 288.0], [1836.0, 316.0], [2620.0, 330.0]]:
		p.rect(float(e[0]), -200.0, 2.4, float(e[1]) + 200.0, Color(0.076, 0.076, 0.078))
		p.rect_v(float(e[0]) - 8.0, float(e[1]), 18.0, 20.0, STEEL.darkened(0.10), STEEL.darkened(0.50))
		p.ring(Vector2(float(e[0]) + 1.0, float(e[1]) + 28.0), 6.0, 9.4, STEEL.darkened(0.20), 14)
	_floor_mark(p, 480.0, 236.0, "3", 1.0)
	_floor_mark(p, 2204.0, 208.0, "4", 0.62)
	_floor_mark(p, 2822.0, 236.0, "5", 0.40)
	MachineProps.floodlight(p, 1180.0, 118.0, PI * 0.5 + 0.12, FLOOD, STEEL, 560.0, 0.50)
	p.commit(c.host, -12, "ArtWall")
	_ground(c, _pits(c), rng)

# ── 화물 리프트 3, 갠트리 ─────────────────────────────────
static func lift_gantry(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	_far_floors(c, 470.0, 2632.0, 196.0, 0.62, rng)
	# 화물문 너머 하역장
	var door: Rect2 = Rect2(2706.0, 316.0, 262.0, gy - 316.0)
	var b: MeshPainter = c.layer(0.14, AIR, 0.08)
	var v: Vector2 = c.behind(0.14, door.position.x, door.end.x)
	b.rect_v(v.x, 300.0, v.y, 260.0, Color(0.120, 0.121, 0.123), Color(0.190, 0.190, 0.188))
	b.rect_v(v.x, 556.0, v.y, 50.0, Color(0.230, 0.229, 0.224), Color(0.140, 0.140, 0.138))
	b.grain = _metal(0.10)
	for e in [[-150.0, 0.0], [-150.0, 78.0], [40.0, 0.0]]:
		BackdropProps.container(b, c.par(0.14, 2836.0) + float(e[0]), 558.0 - float(e[1]), 168.0, 78.0, Color(0.128, 0.129, 0.131))
	b.grain = 0.0
	b.begin_light()
	b.glow(Vector2(c.par(0.14, 2850.0), 360.0), 230.0, 150.0, _a(FLOOD, 0.42))
	b.end_light()
	b.commit(c.host, -19, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_wall(p, c, [[470.0, 2632.0], [door.position.x, door.end.x]], rng)
	p.grain = _conc(0.36)
	p.rect_v(door.position.x, -200.0, door.size.x, door.position.y + 200.0, CONC.darkened(0.12), CONC.darkened(0.24))
	p.grain = _metal()
	p.rect_v(door.position.x - 18.0, door.position.y - 18.0, door.size.x + 36.0, 20.0, STEEL.lightened(0.10), STEEL.darkened(0.42))
	p.rect_h(door.position.x - 18.0, door.position.y, 20.0, door.size.y, STEEL.lightened(0.04), STEEL.darkened(0.48))
	p.rect_h(door.end.x - 2.0, door.position.y, 20.0, door.size.y, STEEL.darkened(0.06), STEEL.darkened(0.56))
	# 크레인이 다니는 큰 거더와 그 위의 대차
	p.rect_v(-260.0, 150.0, c.w + 520.0, 9.0, STEEL.lightened(0.10), STEEL.darkened(0.20))
	p.rect_v(-260.0, 159.0, c.w + 520.0, 34.0, STEEL.darkened(0.20), STEEL.darkened(0.50))
	p.rect_v(-260.0, 193.0, c.w + 520.0, 8.0, STEEL.darkened(0.02), STEEL.darkened(0.54))
	var sx: float = -200.0
	while sx < c.w + 200.0:
		p.rect_h(sx, 159.0, 6.0, 34.0, STEEL.darkened(0.06), STEEL.darkened(0.56))
		sx += rng.randf_range(110.0, 210.0)
	p.grain = 0.0
	for e in c.platforms():
		var d: Dictionary = e
		_hung_deck(p, d.get("pos", Vector2.ZERO), float(d.get("w", 120.0)))
	for e in c.layout.get("moving_platforms", []):
		_track(p, e, 201.0, rng)
	_crane_cab(p, 1778.0, 201.0)
	# 큰 갈고리
	p.rect(858.0, 201.0, 3.0, 128.0, Color(0.076, 0.076, 0.078))
	p.rect(884.0, 201.0, 3.0, 128.0, Color(0.076, 0.076, 0.078))
	p.rect_v(846.0, 326.0, 52.0, 34.0, STEEL.lightened(0.02), STEEL.darkened(0.50))
	p.ring(Vector2(872.0, 378.0), 12.0, 19.0, STEEL.darkened(0.14), 20)
	_floor_mark(p, 300.0, 268.0, "6", 0.55)
	MachineProps.floodlight(p, 2560.0, 148.0, PI * 0.5 - 0.42, FLOOD, STEEL, 520.0, 0.40)
	p.commit(c.host, -12, "ArtWall")
	_ground(c, _pits(c), rng)

# 크레인에 매단 화물대. 줄 네 가닥이 대차로 모인다.
static func _hung_deck(p: MeshPainter, pos: Vector2, w: float) -> void:
	var top: Vector2 = Vector2(pos.x, 214.0)
	p.grain = _metal()
	p.rect_v(pos.x - 58.0, 134.0, 116.0, 20.0, STEEL.lightened(0.08), STEEL.darkened(0.46))
	for q in [-40.0, 40.0]:
		p.disc(Vector2(pos.x + float(q), 148.0), 9.0, STEEL.darkened(0.34))
	p.rect_v(pos.x - 26.0, 198.0, 52.0, 22.0, STEEL.darkened(0.02), STEEL.darkened(0.50))
	p.grain = 0.0
	for q in [-0.46, -0.18, 0.18, 0.46]:
		p.line(top, Vector2(pos.x + w * float(q), pos.y - 10.0), 2.0, Color(0.110, 0.110, 0.112))

# 크레인 운전실. 창에서 나오는 빛이 이 방에서 가장 밝다.
static func _crane_cab(p: MeshPainter, x: float, y: float) -> void:
	p.grain = _metal(0.12)
	p.rect_v(x - 12.0, y, 24.0, 14.0, STEEL.darkened(0.10), STEEL.darkened(0.50))
	p.poly_v(PackedVector2Array([Vector2(x - 66.0, y + 14.0), Vector2(x + 66.0, y + 14.0), Vector2(x + 66.0, y + 104.0), Vector2(x - 36.0, y + 104.0), Vector2(x - 66.0, y + 74.0)]), y + 14.0, STEEL.lightened(0.10), y + 104.0, STEEL.darkened(0.42))
	p.grain = 0.0
	p.poly_v(PackedVector2Array([Vector2(x - 58.0, y + 26.0), Vector2(x + 22.0, y + 26.0), Vector2(x + 22.0, y + 76.0), Vector2(x - 46.0, y + 76.0), Vector2(x - 58.0, y + 64.0)]), y + 26.0, Color(0.060, 0.060, 0.062), y + 76.0, Color(0.090, 0.090, 0.090))
	p.begin_light()
	p.poly_v(PackedVector2Array([Vector2(x - 58.0, y + 26.0), Vector2(x + 22.0, y + 26.0), Vector2(x + 22.0, y + 76.0), Vector2(x - 46.0, y + 76.0), Vector2(x - 58.0, y + 64.0)]), y + 26.0, _a(FLOOD, 0.62), y + 76.0, _a(FLOOD, 0.28))
	p.glow(Vector2(x - 20.0, y + 52.0), 170.0, 110.0, _a(FLOOD, 0.26))
	p.shaft(Vector2(x - 24.0, y + 104.0), PI * 0.5 + 0.10, 360.0, 60.0, 260.0, _a(FLOOD, 0.20), 1.3, 1.0)
	p.end_light()
	p.oval(Vector2(x + 2.0, y + 78.0), 12.0, 14.0, Color(0.036, 0.036, 0.037))
	p.rect(x - 20.0, y + 26.0, 3.0, 50.0, STEEL.darkened(0.40))

# ── 차량 엄폐 통로 ────────────────────────────────────────

# 멀리 늘어선 정비 단지. 지붕이 낮고 길다.
static func _depot_line(c: RoomCtx, rng: RandomNumberGenerator) -> void:
	Relay.night(c, 540.0, rng, 46.0)
	var b: MeshPainter = c.layer(0.60, AIR, 0.26)
	var v: Vector2 = c.behind(0.60, -260.0, c.w + 260.0)
	var x: float = v.x
	while x < v.x + v.y:
		var w: float = rng.randf_range(260.0, 520.0)
		var h: float = rng.randf_range(96.0, 168.0)
		var col: Color = Color(0.128, 0.130, 0.135).darkened(rng.randf_range(0.0, 0.16))
		b.grain = _conc(0.14)
		b.rect_v(x, 562.0 - h, w, h + 40.0, col, col.darkened(0.44))
		b.grain = 0.0
		# 톱니 지붕
		var n: int = maxi(2, int(w / 92.0))
		for k in n:
			var tx: float = x + w * k / n
			var tw: float = w / n
			b.poly_v(PackedVector2Array([Vector2(tx, 562.0 - h), Vector2(tx + tw * 0.16, 536.0 - h), Vector2(tx + tw, 562.0 - h)]), 536.0 - h, col.lightened(0.08), 562.0 - h, col)
		b.rect(x, 561.0 - h, w, 2.0, col.lightened(0.16))
		for k in rng.randi_range(1, 2):
			var gx: float = x + w * rng.randf_range(0.08, 0.66)
			if rng.randf() < 0.30:
				BackdropProps.window_lit(b, gx, 600.0 - h, 62.0, 15.0, FLOOD, col.darkened(0.4), 3, 1, 0.42)
			else:
				b.rect_v(gx, 612.0 - h, rng.randf_range(60.0, 104.0), h, col.darkened(0.46), col.darkened(0.62))
		x += w + rng.randf_range(0.0, 60.0)
	b.commit(c.host, -20, "ArtMid")

# 젖은 차도. 차선과 웅덩이가 투광등빛을 되비춘다.
static func _road(t: MeshPainter, sk: TerrainSkin, c: RoomCtx, lights: Array) -> void:
	var gy: float = c.gy
	sk.end_wall(t, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	sk.street(t, -220.0, c.w + 220.0, gy, c.rng, 1.2)
	var x: float = -160.0
	while x < c.w + 200.0:
		t.quad(Vector2(x, gy + 100.0), Vector2(x + 92.0, gy + 100.0), Vector2(x + 84.0, gy + 106.0), Vector2(x - 8.0, gy + 106.0), Color(0.200, 0.199, 0.190, 0.6), Color(0.200, 0.199, 0.190, 0.4), Color(0.150, 0.149, 0.143, 0.4), Color(0.150, 0.149, 0.143, 0.6))
		x += c.rng.randf_range(190.0, 300.0)
	t.begin_light()
	for e in lights:
		t.glow(Vector2(float(e[0]), gy + 5.0), float(e[1]), 15.0, _a(FLOOD, 0.30 * float(e[2])))
		t.glow(Vector2(float(e[0]), gy + 78.0), float(e[1]) * 0.55, 9.0, _a(FLOOD, 0.16 * float(e[2])))
	t.end_light()

# 곧은 길 위로 육교가 지나간다. 육교 밑면의 등이 이 방에서 가장 밝다.
static func road(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	_depot_line(c, rng)
	var p: MeshPainter = c.layer(0.0)
	# 길가의 낮은 옹벽과 가드레일
	p.grain = _conc(0.34)
	p.rect_v(-260.0, 520.0, c.w + 520.0, 80.0, Color(0.104, 0.104, 0.103), Color(0.066, 0.066, 0.066))
	p.rect_v(-260.0, 513.0, c.w + 520.0, 9.0, Color(0.170, 0.170, 0.167), Color(0.100, 0.100, 0.099))
	p.grain = 0.0
	var jx: float = -200.0
	while jx < c.w + 200.0:
		p.rect(jx, 522.0, 2.0, 78.0, Color(0, 0, 0, 0.40))
		jx += rng.randf_range(170.0, 340.0)
	# 멀리 있는 육교와 가까운 육교
	_overpass(p, 1010.0, 250.0, 292.0, 0.52, 0.42, gy, rng)
	_overpass(p, 2130.0, 520.0, 150.0, 1.0, 1.0, gy, rng)
	for e in [[300.0, 262.0], [1560.0, 300.0]]:
		BackdropProps.street_lamp(p, float(e[0]), gy, float(e[1]), 1.0, FLOOD, STEEL.darkened(0.25), 0.0)
	p.commit(c.host, -12, "ArtWall")
	var sk: TerrainSkin = Relay.skin()
	var t: MeshPainter = c.layer(0.0)
	_road(t, sk, c, [[1010.0, 190.0, 0.5], [2130.0, 420.0, 1.0]])
	t.commit(c.host, 0, "ArtGround")

# 길을 가로지르는 육교를 정면에서 본 모습. half 는 반폭, y 는 상판 아랫면, s 는 크기, power 는 밑면 등의 세기.
static func _overpass(p: MeshPainter, x: float, half: float, y: float, s: float, power: float, gy: float, rng: RandomNumberGenerator) -> void:
	var ih: float = half * 0.62
	var iy: float = y + 118.0 * s
	var ib: float = lerpf(gy, 520.0, 0.72)
	# 안쪽 끝. 불 켜진 정비 차고가 보인다.
	p.rect_v(x - ih, iy, ih * 2.0, ib - iy, Color(0.082, 0.083, 0.086), Color(0.120, 0.120, 0.120))
	var bay: float = ih * 0.58
	p.rect_v(x - bay, ib - 128.0 * s, bay * 1.5, 128.0 * s, Color(0.150, 0.150, 0.149), Color(0.230, 0.229, 0.224))
	p.grain = 0.0
	for k in 3:
		p.rect(x - bay + 10.0 * s, ib - (112.0 - 34.0 * k) * s, bay * 0.7, 3.0 * s, Color(0.060, 0.060, 0.062))
		var gx: float = x - bay + 14.0 * s
		while gx < x - bay * 0.34:
			var gw: float = rng.randf_range(10.0, 26.0) * s
			p.rect_v(gx, ib - (112.0 - 34.0 * k + 18.0) * s, gw, 18.0 * s, Color(0.110, 0.110, 0.110), Color(0.076, 0.076, 0.077))
			gx += gw + 4.0 * s
	p.begin_light()
	p.glow(Vector2(x - bay * 0.2, ib - 88.0 * s), bay * 1.1, 78.0 * s, _a(FLOOD, 0.42 * power))
	p.rect(x - bay * 0.55, ib - 122.0 * s, bay * 0.8, 3.0 * s, _a(FLOOD, 0.85 * power))
	p.end_light()
	# 옆벽과 밑면
	p.grain = _conc(0.30)
	var wall: Color = Color(0.150, 0.150, 0.148)
	p.quad(Vector2(x - half, y), Vector2(x - ih, iy), Vector2(x - ih, ib), Vector2(x - half, gy), wall.darkened(0.20), wall.lightened(0.04), wall.darkened(0.20), wall.darkened(0.52))
	p.quad(Vector2(x + ih, iy), Vector2(x + half, y), Vector2(x + half, gy), Vector2(x + ih, ib), wall.darkened(0.04), wall.darkened(0.34), wall.darkened(0.62), wall.darkened(0.30))
	p.quad(Vector2(x - half, y), Vector2(x + half, y), Vector2(x + ih, iy), Vector2(x - ih, iy), wall.darkened(0.44), wall.darkened(0.50), wall.darkened(0.12), wall.darkened(0.08))
	p.quad(Vector2(x - ih, ib), Vector2(x + ih, ib), Vector2(x + half, gy), Vector2(x - half, gy), Color(0.190, 0.190, 0.186), Color(0.176, 0.176, 0.172), Color(0.104, 0.104, 0.103), Color(0.112, 0.112, 0.111))
	p.grain = 0.0
	# 밑면의 보
	for k in 4:
		var t: float = pow(float(k + 1) / 5.0, 0.76)
		var bw: float = lerpf(half, ih, t)
		var by: float = lerpf(y, iy, t)
		p.rect_v(x - bw, by, bw * 2.0, lerpf(15.0, 5.0, t) * s, wall.lightened(0.06), wall.darkened(0.52))
	# 밑면 투광등
	p.begin_light()
	for e in [[-0.42, 0.34, 1.0], [0.30, 0.52, 0.7]]:
		var lx: float = x + half * float(e[0])
		var ly: float = lerpf(y, iy, float(e[1])) + 9.0 * s
		p.rect(lx - 24.0 * s, ly, 48.0 * s, 4.0 * s, _a(FLOOD, 0.95 * power * float(e[2])))
		p.glow(Vector2(lx, ly + 6.0 * s), 150.0 * s, 70.0 * s, _a(FLOOD, 0.46 * power * float(e[2])))
		p.shaft(Vector2(lx, ly), PI * 0.5, (gy - ly) * 0.96, 60.0 * s, 330.0 * s, _a(FLOOD, 0.24 * power * float(e[2])), 1.3, 1.0)
	p.end_light()
	# 상판의 앞면과 난간
	p.grain = _conc(0.34)
	var th: float = 62.0 * s
	p.rect_v(x - half - 54.0 * s, y - th, half * 2.0 + 108.0 * s, th, CONC.lightened(0.10), CONC.darkened(0.42))
	p.rect_v(x - half - 60.0 * s, y - th - 9.0 * s, half * 2.0 + 120.0 * s, 10.0 * s, CONC.lightened(0.24), CONC.darkened(0.10))
	p.rect_h(x - half - 34.0 * s, y, 36.0 * s, gy - y, CONC.lightened(0.10), CONC.darkened(0.30))
	p.rect_h(x + half - 2.0, y, 36.0 * s, gy - y, CONC.darkened(0.10), CONC.darkened(0.52))
	p.grain = 0.0
	BackdropProps.railing(p, x - half - 54.0 * s, y - th - 9.0 * s, half * 2.0 + 108.0 * s, 30.0 * s, STEEL.darkened(0.10), 92.0 * s)

# 길이 넓어진 정비 야드. 조명탑 하나가 비추고, 차 한 대가 리프트에 올려져 있다.
static func motor_yard(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	_depot_line(c, rng)
	var p: MeshPainter = c.layer(0.0)
	# 왼쪽 차고. 셔터 하나는 올라가 부품 선반이 보인다.
	p.grain = _conc(0.34)
	BackdropProps.concrete_wall(p, -260.0, 258.0, 1110.0, gy - 258.0, CONC.darkened(0.08), rng)
	p.rect_v(-260.0, 244.0, 1122.0, 16.0, CONC.lightened(0.16), CONC.darkened(0.26))
	p.rect_h(850.0, 258.0, 20.0, gy - 258.0, CONC.darkened(0.40), CONC.darkened(0.64))
	p.grain = 0.0
	p.rect_v(210.0, 366.0, 250.0, gy - 366.0, Color(0.060, 0.060, 0.062), Color(0.104, 0.104, 0.104))
	BackdropProps.shelf_rack(p, 236.0, gy, 196.0, 190.0, 4, STEEL.darkened(0.20), [Color(0.112, 0.112, 0.112), Color(0.094, 0.094, 0.095), Color(0.128, 0.126, 0.120)], rng, 0.9)
	p.begin_light()
	p.glow(Vector2(330.0, 420.0), 170.0, 110.0, _a(FLOOD, 0.30))
	p.rect(276.0, 374.0, 110.0, 3.0, _a(FLOOD, 0.80))
	p.end_light()
	p.rect_v(200.0, 344.0, 270.0, 24.0, STEEL.lightened(0.02), STEEL.darkened(0.44))
	BackdropProps.shutter(p, 556.0, gy, 230.0, gy - 366.0, STEEL.darkened(0.24))
	p.grain = _conc(0.24)
	p.text(Vector2(336.0, 286.0), "차량 야적장", 29.0, Color(0.292, 0.292, 0.286), 0.5, 1.0, 1.2, 0.45)
	p.text(Vector2(672.0, 292.0), "검수 대기", 23.0, Color(0.284, 0.284, 0.278), 0.5, 1.0, 0.9, 0.4)
	p.grain = 0.0
	# 조명탑
	MachineProps.lattice_tower(p, 1130.0, gy, 54.0, 26.0, 474.0, STEEL.darkened(0.16), 4.5)
	p.rect_v(1076.0, 118.0, 108.0, 9.0, STEEL.lightened(0.06), STEEL.darkened(0.44))
	MachineProps.floodlight(p, 1096.0, 142.0, PI * 0.5 + 0.44, FLOOD, STEEL, 620.0, 0.72)
	MachineProps.floodlight(p, 1166.0, 142.0, PI * 0.5 - 0.52, FLOOD, STEEL, 700.0, 1.0)
	# 두 기둥 리프트에 올린 차
	_raised_car(p, 1640.0, gy, 352.0)
	# 오른쪽 정비동
	p.grain = _conc(0.34)
	BackdropProps.concrete_wall(p, 2180.0, 210.0, c.w + 260.0 - 2180.0, gy - 210.0, CONC.darkened(0.10), rng)
	p.rect_v(2168.0, 196.0, c.w + 280.0 - 2168.0, 16.0, CONC.lightened(0.16), CONC.darkened(0.26))
	p.rect_h(2168.0, 210.0, 24.0, gy - 210.0, CONC.lightened(0.12), CONC.darkened(0.26))
	p.grain = 0.0
	BackdropProps.shutter(p, 2262.0, gy, 262.0, gy - 330.0, STEEL.darkened(0.22), 62.0)
	p.begin_light()
	p.rect_v(2262.0, gy - 62.0, 262.0, 62.0, _a(FLOOD, 0.04), _a(FLOOD, 0.20))
	p.end_light()
	p.commit(c.host, -12, "ArtWall")
	var sk: TerrainSkin = Relay.skin()
	var t: MeshPainter = c.layer(0.0)
	_road(t, sk, c, [[930.0, 280.0, 0.6], [1500.0, 380.0, 1.0]])
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 140.0))
		t.grain = _metal()
		# 정비 갠트리. 바퀴 달린 두 다리 위에 상판이 얹힌다.
		for s in [-1.0, 1.0]:
			var lx: float = pos.x + float(s) * (w * 0.5 - 17.0)
			t.rect_h(lx - 4.0, pos.y + 12.0, 8.0, gy - pos.y - 22.0, STEEL.darkened(0.34), STEEL.darkened(0.64))
			t.rect_v(lx - 20.0, gy - 14.0, 40.0, 6.0, STEEL.darkened(0.26), STEEL.darkened(0.58))
			t.disc(Vector2(lx - 14.0, gy - 5.0), 5.0, STEEL.darkened(0.54))
			t.disc(Vector2(lx + 14.0, gy - 5.0), 5.0, STEEL.darkened(0.54))
		if gy - pos.y > 130.0:
			t.rect_v(pos.x - w * 0.5 + 18.0, pos.y + (gy - pos.y) * 0.54, w - 36.0, 5.0, STEEL.darkened(0.42), STEEL.darkened(0.64))
		sk.deck(t, pos.x, pos.y, w, false)
	t.commit(c.host, 0, "ArtGround")

# 두 기둥 리프트와 그 위의 차. y 는 차 바닥 높이.
static func _raised_car(p: MeshPainter, x: float, gy: float, y: float) -> void:
	p.grain = _metal()
	for q in [x - 14.0, x + 238.0]:
		p.rect_h(float(q), 176.0, 26.0, gy - 176.0, STEEL.darkened(0.02), STEEL.darkened(0.56))
		p.rect(float(q) + 11.0, 182.0, 3.0, gy - 188.0, Color(0.030, 0.030, 0.031))
		p.rect_v(float(q) - 12.0, gy - 10.0, 50.0, 10.0, STEEL.darkened(0.20), STEEL.darkened(0.56))
	p.rect_v(x - 14.0, 168.0, 278.0, 12.0, STEEL.lightened(0.08), STEEL.darkened(0.44))
	p.rect_v(x + 4.0, y + 6.0, 242.0, 9.0, STEEL.lightened(0.02), STEEL.darkened(0.52))
	p.grain = 0.0
	MachineProps.vehicle(p, x + 12.0, y + 4.0, 1, Color(0.148, 0.149, 0.152), 1.0)
	p.begin_light()
	p.glow(Vector2(x + 126.0, y + 40.0), 120.0, 60.0, _a(FLOOD, 0.13))
	p.end_light()
