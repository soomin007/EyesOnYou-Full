class_name Outskirts
extends RefCounted

# 막1 바깥 맵(외곽 진입로, 외벽 옥상). 밤공기의 남청색과 나트륨등의 주황 두 색으로만 간다.

const AIR: Color = Color(0.085, 0.130, 0.175)
const SODIUM: Color = Color(1.0, 0.72, 0.40)
const COLD: Color = Color(0.62, 0.82, 1.0)
const STEEL: Color = Color(0.205, 0.240, 0.285)
const CONCRETE: Color = Color(0.170, 0.192, 0.215)
const RUST: Color = Color(0.36, 0.20, 0.14)

# 등록된 방이면 그리고 true 를 돌려준다.
static func build(c: RoomCtx) -> bool:
	match c.rid:
		"route_back_alley":
			back_alley(c)
		"route_rooftops":
			rooftops(c)
		_:
			return false
	return true

static func _skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.33, 0.38, 0.43), Color(0.150, 0.175, 0.205), Color(0.78, 0.90, 1.0), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.22))

# ── 외곽 진입로 ───────────────────────────────────────────
# 울타리가 뜯긴 자리에서 시작해 SILO-7 외벽을 따라 정비문까지 간다.
# 왼쪽은 하늘과 단지가 열려 있고, 벽이 시작되면 빛은 등 네 개와 문 하나뿐이다.
static func back_alley(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy

	# 하늘과 먼 풍경
	var sky: MeshPainter = SkyKit.night(c, Color(0.020, 0.034, 0.062), Color(0.040, 0.072, 0.112), Color(0.128, 0.165, 0.190), gy - 40.0)
	var sr: Rect2 = c.span(1.0, 40.0)
	SkyKit.stars(sky, Rect2(sr.position, Vector2(sr.size.x, sr.size.y * 0.5)), 70, Color(0.80, 0.90, 1.0), rng)
	sky.begin_light()
	sky.glow(Vector2(sr.position.x + sr.size.x * 0.30, gy - 60.0), 760.0, 210.0, Color(0.46, 0.30, 0.16, 0.42), 1.5)
	sky.end_light()
	SkyKit.clouds(sky, Rect2(sr.position.x, 130.0, sr.size.x, 190.0), 9, Color(0.050, 0.078, 0.112, 0.55), Color(0.24, 0.20, 0.17, 0.16), rng)
	sky.depth = 0.90
	var s9: Rect2 = c.span(0.90)
	SkyKit.city(sky, s9.position.x, s9.end.x, gy + 20.0, 70.0, 175.0, Color(0.088, 0.126, 0.160), Color(1.0, 0.80, 0.52, 0.55), rng, 0.20, 0.62)
	sky.depth = 0.78
	sky.fog(AIR, 0.42)
	SkyKit.silo(sky, Vector2(560.0, gy + 6.0), 0.94, Color(0.115, 0.150, 0.185), Color(1.0, 0.78, 0.48), rng)
	SkyKit.silo(sky, Vector2(1410.0, gy + 6.0), 0.70, Color(0.105, 0.140, 0.172), Color(1.0, 0.78, 0.48), rng)
	sky.depth = 0.62
	sky.fog(AIR, 0.20)
	var s6: Rect2 = c.span(0.62)
	SkyKit.city(sky, s6.position.x, s6.end.x, gy + 20.0, 36.0, 120.0, Color(0.062, 0.086, 0.112), Color(1.0, 0.78, 0.48, 0.75), rng, 0.10, 0.95)
	sky.fog(AIR, 0.0)
	sky.depth = 0.5
	sky.rect_v(c.span(0.5).position.x, gy - 170.0, c.span(0.5).size.x, 190.0, Color(AIR.r, AIR.g, AIR.b, 0.0), Color(AIR.r * 1.2, AIR.g * 1.2, AIR.b * 1.2, 0.75))
	sky.commit(c.host, -20, "ArtSky")

	# 벽과 물건(월드에 고정)
	var p: MeshPainter = c.layer(0.0)
	_alley_fence(p, gy, rng)
	_alley_wall(p, 640.0, 1560.0, 150.0, gy, [[690.0, 250.0, 36.0], [1352.0, 208.0, 22.0]], rng)
	_alley_wall(p, 1900.0, c.w + 80.0, 134.0, gy, [[2046.0, 420.0, 42.0]], rng)
	_alley_gap(p, 1560.0, 1900.0, gy, rng)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.30)
	BackdropProps.wall_end(p, 626.0, 130.0, gy, 36.0, CONCRETE, -1.0)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.30)
	p.text(Vector2(1210.0, 190.0), "SILO-7", 138.0, Color(0.232, 0.260, 0.284), 0.5, 14.0, 7.0, 0.75)
	for cut in [232.0, 268.0]:
		p.rect(930.0, float(cut), 580.0, 3.5, CONCRETE.darkened(0.06))
	p.text(Vector2(2240.0, 176.0), "정비 통로 07", 40.0, Color(0.290, 0.280, 0.250), 0.5, 3.0, 1.4, 0.55)
	_alley_props(p, gy, rng)
	p.commit(c.host, -12, "ArtWall")

	# 밟는 것
	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -260.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -260.0, gy + 200.0, 1.0)
	sk.street(t, -220.0, c.w + 220.0, gy, rng, 1.0)
	for e in [[352.0, 0.45], [1036.0, 1.0], [1782.0, 0.55], [2452.0, 1.0]]:
		BackdropProps.wet_glint(t, float(e[0]), gy, 230.0, SODIUM, float(e[1]))
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		var on_wall: bool = (pos.x > 700.0 and pos.x < 1540.0) or pos.x > 1960.0
		if not on_wall or pos.y > 500.0:
			BackdropProps.scaffold(t, pos.x - w * 0.5, pos.y + 10.0, w, gy, Color(0.190, 0.215, 0.245))
		sk.deck(t, pos.x, pos.y, w, on_wall and pos.y <= 500.0)
	t.commit(c.host, 0, "ArtGround")

	# 앞쪽 실루엣. 화면 맨 아래에만 둔다.
	var f: MeshPainter = c.layer(-0.22)
	var fs: Rect2 = c.span(-0.22)
	var fx: float = fs.position.x
	while fx < fs.end.x:
		BackdropProps.weeds(f, fx, gy + 214.0, rng.randf_range(60.0, 170.0), rng.randf_range(26.0, 58.0), Color(0.012, 0.018, 0.026), rng)
		fx += rng.randf_range(110.0, 420.0)
	f.commit(c.host, 12, "ArtFront")

# 울타리 구간. 뜯긴 구멍으로 들어온 자리에서 시작한다.
static func _alley_fence(p: MeshPainter, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.25)
	p.rect_v(-220.0, gy - 26.0, 880.0, 30.0, Color(0.075, 0.095, 0.115), Color(0.045, 0.058, 0.072))
	p.grain = 0.0
	BackdropProps.weeds(p, -200.0, gy - 18.0, 840.0, 22.0, Color(0.050, 0.072, 0.074), rng)
	BackdropProps.fence(p, -200.0, gy - 6.0, 300.0, 190.0, Color(0.235, 0.275, 0.315), 150.0)
	BackdropProps.fence(p, 236.0, gy - 6.0, 420.0, 190.0, Color(0.235, 0.275, 0.315), 140.0)
	# 뜯겨 말려 올라간 철망
	for k in 9:
		var a: Vector2 = Vector2(102.0 + k * 4.0, gy - 190.0 + k * 9.0)
		p.path(PackedVector2Array([a, a + Vector2(26.0 - k, 34.0 + k * 5.0), a + Vector2(20.0 - k * 2.5, 92.0 + k * 3.0)]), 1.2, Color(0.26, 0.31, 0.35, 0.65))
	p.rect(100.0, gy - 196.0, 138.0, 2.5, Color(0.25, 0.29, 0.33))
	BackdropProps.street_lamp(p, 292.0, gy, 262.0, 1.0, SODIUM, STEEL, 0.5)

# 외벽. 콘크리트 판과 가로 이음, 위에는 가시철조망. steps 는 벽 위 턱 [왼쪽 x, 너비, 높이].
static func _alley_wall(p: MeshPainter, x0: float, x1: float, top: float, gy: float, steps: Array, rng: RandomNumberGenerator) -> void:
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.30)
	BackdropProps.concrete_wall(p, x0, top, x1 - x0, gy - top, CONCRETE, rng)
	p.rect_v(x0 - 8.0, top - 14.0, x1 - x0 + 16.0, 16.0, CONCRETE.lightened(0.20), CONCRETE.darkened(0.10))
	BackdropProps.shade_below(p, x0, top + 2.0, x1 - x0, 46.0, 0.50)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.42)
	p.rect_v(x0, top + 2.0, x1 - x0, 210.0, Color(0.05, 0.06, 0.07, 0.42), Color(0.05, 0.06, 0.07, 0.0))
	p.rect_v(x0, gy - 120.0, x1 - x0, 120.0, Color(0.03, 0.04, 0.05, 0.0), Color(0.02, 0.026, 0.034, 0.72))
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.30)
	# 벽 위 턱. 높이가 달라져 윗변이 한 줄로 이어지지 않는다.
	for e in steps:
		var s: Array = e
		var sx: float = s[0]
		var sw: float = s[1]
		var sh: float = s[2]
		p.rect_v(sx, top - sh, sw, sh + 4.0, CONCRETE.lightened(0.07), CONCRETE.lightened(0.02))
		p.rect_v(sx - 8.0, top - sh - 12.0, sw + 16.0, 13.0, CONCRETE.lightened(0.20), CONCRETE.darkened(0.10))
		p.rect_h(sx + sw, top - 14.0, 26.0, 60.0, Color(0, 0, 0, 0.34), Color(0, 0, 0, 0.0))
	# 허리 높이를 지나는 이음 띠. 벽의 결은 가로로 간다.
	p.rect_v(x0, top + (gy - top) * 0.44, x1 - x0, 7.0, CONCRETE.lightened(0.07), CONCRETE.darkened(0.32))
	p.rect_v(x0, top + (gy - top) * 0.44 + 7.0, x1 - x0, 18.0, Color(0, 0, 0, 0.30), Color(0, 0, 0, 0.0))
	p.grain = 0.0
	var segs: Array = []
	var at: float = x0
	for e in steps:
		var s: Array = e
		segs.append([at, float(s[0]) - 8.0, top])
		segs.append([float(s[0]) - 8.0, float(s[0]) + float(s[1]) + 8.0, top - float(s[2])])
		at = float(s[0]) + float(s[1]) + 8.0
	segs.append([at, x1, top])
	for e in segs:
		var g: Array = e
		for j in 3:
			var wy: float = float(g[2]) - 22.0 - j * 9.0
			p.line(Vector2(float(g[0]), wy), Vector2(float(g[1]), wy), 1.1, Color(0.22, 0.26, 0.30, 0.8))
		var px: float = float(g[0]) + 10.0
		while px < float(g[1]):
			p.line(Vector2(px, float(g[2]) - 12.0), Vector2(px - 8.0, float(g[2]) - 44.0), 2.4, Color(0.20, 0.235, 0.27))
			px += rng.randf_range(84.0, 168.0)

# 벽이 끊긴 자리. 철문 너머로 단지 안쪽이 보인다.
static func _alley_gap(p: MeshPainter, x0: float, x1: float, gy: float, _rng: RandomNumberGenerator) -> void:
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.16)
	for x in [x0 - 4.0, x1 - 22.0]:
		p.rect_h(float(x), 96.0, 26.0, gy - 96.0, STEEL.lightened(0.05), STEEL.darkened(0.45))
		p.rect(float(x) - 5.0, 90.0, 36.0, 8.0, STEEL.lightened(0.14))
	p.grain = 0.0
	# 옆으로 미는 철망 문. 살은 가로로 눕히고 간격을 섞는다.
	BackdropProps.fence(p, x0 + 22.0, gy - 8.0, x1 - x0 - 46.0, 250.0, STEEL.lightened(0.04), 400.0, false)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.16)
	for e in [[262.0, 9.0], [176.0, 5.0], [118.0, 5.0], [26.0, 10.0]]:
		p.rect_v(x0 + 22.0, gy - float(e[0]), x1 - x0 - 44.0, float(e[1]), STEEL.lightened(0.10), STEEL.darkened(0.35))
	p.rect_h(x0 + 190.0, gy - 262.0, 9.0, 246.0, STEEL.lightened(0.06), STEEL.darkened(0.4))
	p.line(Vector2(x0 + 26.0, gy - 24.0), Vector2(x0 + 190.0, gy - 256.0), 4.0, STEEL.darkened(0.25))
	p.rect_v(x0 + 10.0, gy - 7.0, x1 - x0 - 26.0, 7.0, STEEL.darkened(0.30), STEEL.darkened(0.6))
	for wx in [x0 + 48.0, x0 + 168.0, x0 + 286.0]:
		p.disc(Vector2(float(wx), gy - 8.0), 8.0, STEEL.darkened(0.35))
	# PROJECT VEIL 이 처음 눈에 띄는 자리. 등 바로 아래 걸린 경고판이다.
	BackdropProps.sign_plate(p, 1628.0, gy - 212.0, 146.0, 62.0, Color(0.36, 0.31, 0.20), [["PROJECT VEIL", 17.0, Color(0.10, 0.09, 0.07)], ["시험 단계", 13.0, Color(0.14, 0.12, 0.09)]])

static func _alley_props(p: MeshPainter, gy: float, rng: RandomNumberGenerator) -> void:
	var metal: float = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.18)
	p.grain = metal
	# 벽을 타는 배관. 문을 만나면 위로 돌아간다.
	BackdropProps.tube_h(p, 640.0, 348.0, 236.0, 7.0, RUST)
	BackdropProps.elbow(p, Vector2(876.0, 348.0), 7.0, 18.0, 1.0, 1.0, RUST)
	BackdropProps.tube_v(p, 894.0, 366.0, 62.0, 7.0, RUST)
	# 배관은 사람 키 위에서 벽 속 접속함으로 들어간다.
	p.rect_v(870.0, 424.0, 48.0, 38.0, STEEL.lightened(0.02), STEEL.darkened(0.45))
	p.rect(870.0, 424.0, 48.0, 1.5, STEEL.lightened(0.18))
	BackdropProps.shade_below(p, 868.0, 462.0, 52.0, 16.0, 0.4)
	for fx in [700.0, 812.0]:
		BackdropProps.flange_h(p, float(fx), 348.0, 7.0, RUST)
	BackdropProps.flange_v(p, 894.0, 416.0, 7.0, RUST)
	BackdropProps.valve(p, 762.0, 342.0, 10.0, Color(0.34, 0.37, 0.40))
	BackdropProps.tube_h(p, 1900.0, 330.0, 900.0, 9.0, STEEL.darkened(0.05))
	BackdropProps.tube_h(p, 1900.0, 352.0, 700.0, 5.0, RUST)
	for fx in [1990.0, 2160.0, 2370.0, 2520.0]:
		BackdropProps.flange_h(p, float(fx), 330.0, 9.0, STEEL.darkened(0.05))
	# 등
	BackdropProps.street_lamp(p, 976.0, gy, 250.0, 1.0, SODIUM, STEEL, 1.0)
	BackdropProps.street_lamp(p, 1842.0, gy, 270.0, -1.0, SODIUM, STEEL, 0.6)
	BackdropProps.street_lamp(p, 2392.0, gy, 250.0, 1.0, SODIUM, STEEL, 1.0)
	# 잠긴 정비문과 셔터
	p.grain = metal
	BackdropProps.door_steel(p, 1268.0, gy, 64.0, 128.0, Color(0.20, 0.235, 0.26), COLD)
	BackdropProps.shutter(p, 2040.0, gy, 190.0, 150.0, Color(0.215, 0.240, 0.262))
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.18)
	# 쌓아 둔 물건. 등에서 떨어진 벽 그늘에 무리 지어 붙인다. 하나씩 놓으면 엄폐물로 보인다.
	MachineProps.pallet_load(p, 1366.0, gy, 74.0, 62.0, Color(0.112, 0.138, 0.150), rng)
	MachineProps.pallet_load(p, 1446.0, gy, 58.0, 40.0, Color(0.128, 0.132, 0.128), rng)
	BackdropProps.barrel(p, 1518.0, gy, Color(0.106, 0.140, 0.160), 0.9)
	BackdropProps.barrel(p, 1542.0, gy, Color(0.120, 0.130, 0.140), 0.9)
	MachineProps.pallet_load(p, 2256.0, gy, 66.0, 48.0, Color(0.122, 0.134, 0.138), rng)
	MachineProps.gas_bottles(p, 2330.0, gy, 3, [Color(0.120, 0.150, 0.168), Color(0.134, 0.142, 0.146)], STEEL.darkened(0.2))
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.30)
	BackdropProps.rubble(p, 566.0, gy, 110.0, 34.0, Color(0.200, 0.222, 0.242), rng)
	# 벽과 등주 사이에 늘어진 전선
	p.grain = 0.0
	for e in [[Vector2(292.0, gy - 262.0), Vector2(646.0, 142.0), 34.0], [Vector2(640.0, 138.0), Vector2(976.0, gy - 250.0), 30.0], [Vector2(976.0, gy - 250.0), Vector2(1556.0, 128.0), 40.0], [Vector2(1842.0, gy - 270.0), Vector2(2392.0, gy - 250.0), 44.0]]:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		p.cable(a, b, float(e[2]), 1.8, Color(0.020, 0.028, 0.038), 18)

# ── 외벽 옥상 ─────────────────────────────────────────────
# 층층이 물러난 옥상을 타고 오른다. 넓은 발판은 건물 지붕이고, 높은 지붕일수록 뒤쪽 건물이라 밤공기에 묻힌다.
# 아래에서는 창과 배관이, 위로 갈수록 하늘과 단지 전체가 보인다.
static func rooftops(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var sky: MeshPainter = SkyKit.night(c, Color(0.022, 0.036, 0.074), Color(0.050, 0.086, 0.142), Color(0.165, 0.180, 0.205), c.anchor.y + 210.0)
	var sr: Rect2 = c.span(1.0, 40.0)
	SkyKit.stars(sky, Rect2(sr.position, Vector2(sr.size.x, sr.size.y * 0.62)), 130, Color(0.80, 0.90, 1.0), rng)
	# 구름 뒤의 달. 오른쪽 위 빈 하늘에 둔다.
	var moon: Vector2 = Vector2(sr.position.x + sr.size.x * 0.80, sr.position.y + sr.size.y * 0.24)
	sky.disc(moon, 25.0, Color(0.56, 0.64, 0.73))
	sky.disc(moon + Vector2(-7.0, -4.0), 5.0, Color(0.49, 0.57, 0.66))
	sky.disc(moon + Vector2(8.0, 7.0), 7.0, Color(0.50, 0.58, 0.67))
	sky.begin_light()
	sky.glow(moon, 190.0, 150.0, Color(0.42, 0.56, 0.74, 0.30), 1.8)
	sky.glow(Vector2(sr.position.x + sr.size.x * 0.34, c.anchor.y + 220.0), 820.0, 230.0, Color(0.50, 0.33, 0.18, 0.40), 1.5)
	sky.end_light()
	SkyKit.clouds(sky, Rect2(sr.position.x, sr.position.y + 90.0, sr.size.x, 260.0), 11, Color(0.070, 0.106, 0.156, 0.50), Color(0.30, 0.34, 0.42, 0.14), rng)
	# 도시와 단지. 오를수록 아래로 내려가 높이가 느껴진다.
	var hy: float = c.anchor.y + 236.0
	sky.depth = 0.93
	var s9: Rect2 = c.span(0.93)
	SkyKit.city(sky, s9.position.x, s9.end.x, hy + 14.0, 40.0, 120.0, Color(0.112, 0.146, 0.182), Color(1.0, 0.82, 0.56, 0.60), rng, 0.24, 0.55)
	sky.depth = 0.86
	sky.fog(Color(0.110, 0.146, 0.190), 0.40)
	SkyKit.silo(sky, Vector2(236.0, hy + 60.0), 0.80, Color(0.110, 0.146, 0.182), Color(1.0, 0.78, 0.48), rng)
	SkyKit.silo(sky, Vector2(1120.0, hy + 80.0), 0.56, Color(0.104, 0.138, 0.172), Color(1.0, 0.78, 0.48), rng)
	sky.fog(AIR, 0.0)
	sky.rect_v(s9.position.x, hy + 14.0, s9.size.x, 900.0, Color(0.086, 0.114, 0.146), Color(0.030, 0.042, 0.058))
	sky.depth = 0.74
	var s7: Rect2 = c.span(0.74)
	SkyKit.city(sky, s7.position.x, s7.end.x, hy + 260.0, 60.0, 170.0, Color(0.052, 0.074, 0.100), Color(1.0, 0.78, 0.48, 0.80), rng, 0.13, 1.0)
	sky.rect_v(s7.position.x, hy + 258.0, s7.size.x, 1200.0, Color(0.040, 0.057, 0.078), Color(0.018, 0.026, 0.036))
	sky.commit(c.host, -20, "ArtSky")

	# 건물. 높은 지붕(뒤쪽)부터 그려 낮은 지붕(앞쪽)이 덮게 한다.
	var p: MeshPainter = c.layer(0.0)
	var roofs: Array = []
	for e in c.platforms():
		var d: Dictionary = e
		if float(d.get("w", 0.0)) >= 350.0:
			roofs.append(d)
	roofs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector2).y < (b["pos"] as Vector2).y)
	var n: int = roofs.size()
	_penthouse(p, 640.0, 313.0, 455.0, rng)
	for k in n:
		var rd: Dictionary = roofs[k]
		var rp: Vector2 = rd["pos"]
		var far: float = 1.0 - float(k) / float(maxi(1, n - 1))   # 1 = 맨 위 = 가장 멂
		var next_y: float = (roofs[k + 1]["pos"] as Vector2).y if k < n - 1 else gy
		p.fog(Color(0.078, 0.110, 0.152), 0.46 * far)
		_roof_mass(p, rp.x, rp.y, float(rd["w"]), next_y + 40.0, gy, rng, k)
	p.fog(AIR, 0.0)
	# 양옆 건물. 갈림길 발판이 기대는 벽이다.
	_side_block(p, -60.0, 1477.0, 330.0, gy, 1.0, rng)
	_side_block(p, 1010.0, 1477.0, 330.0, gy, -1.0, rng)
	p.commit(c.host, -12, "ArtWall")

	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	sk.street(t, -220.0, c.w + 220.0, gy, rng, 0.8)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d["pos"]
		var w: float = float(d["w"])
		if w >= 350.0:
			sk.roof(t, pos.x, pos.y, w, rng)
			_roof_clutter(t, pos.x, pos.y - 12.0, w, rng)
		elif w <= 70.0:
			# 저격 둥지. 화면 밖 건물에서 뻗은 트러스 팔에 얹혀 있다.
			var edge: float = -40.0 if pos.x < 640.0 else c.w + 40.0
			var inner: float = pos.x + (w * 0.5 if pos.x < 640.0 else -w * 0.5)
			t.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.16)
			BackdropProps.truss_h(t, minf(edge, inner), pos.y + 14.0, absf(edge - inner), 26.0, 34.0, 5.0, STEEL.darkened(0.10))
			sk.deck(t, pos.x, pos.y, w, false)
		else:
			_step(t, sk, pos, w, _inside_mass(roofs, pos, w))
	t.commit(c.host, 0, "ArtGround")

# 지붕 아래 건물 몸통. 창 띠와 외벽 설비.
static func _roof_mass(p: MeshPainter, cx: float, y: float, w: float, base_y: float, foot_y: float, rng: RandomNumberGenerator, idx: int) -> void:
	var hw: float = w * 0.5 + 26.0
	var x: float = cx - hw
	var col: Color = Color(0.118, 0.142, 0.172).darkened(0.05 * float(idx % 3))
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.24)
	p.rect_v(x, y + 6.0, hw * 2.0, base_y - y, col.lightened(0.06), col.darkened(0.34))
	p.rect_v(x, base_y + 6.0, hw * 2.0, maxf(0.0, foot_y - base_y), col.darkened(0.34), col.darkened(0.55))
	p.rect_h(x, y + 6.0, 16.0, foot_y - y, Color(col.r * 1.35, col.g * 1.35, col.b * 1.35, 0.55), Color(col.r, col.g, col.b, 0.0))
	p.rect_h(x + hw * 2.0 - 34.0, y + 6.0, 34.0, foot_y - y, Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.42))
	BackdropProps.shade_below(p, x, y + 12.0, hw * 2.0, 34.0, 0.62)
	# 창 띠. 칸 수를 층마다 다르게 묶어 격자무늬가 되지 않게 한다.
	p.grain = 0.0
	var lit: int = 1 if idx % 3 != 1 else 0   # 불 켜진 창은 한 덩어리에 하나까지
	var wy: float = y + 66.0
	while wy < base_y - 30.0:
		var wx: float = x + rng.randf_range(26.0, 60.0)
		p.rect_v(x + 10.0, wy + 38.0, hw * 2.0 - 20.0, 5.0, col.lightened(0.10), col.darkened(0.30))
		while wx < x + hw * 2.0 - 70.0:
			var ww: float = [38.0, 52.0, 74.0][rng.randi_range(0, 2)]
			if lit > 0 and rng.randf() < 0.16:
				lit -= 1
				BackdropProps.window_lit(p, wx, wy, ww, 30.0, Color(0.96, 0.70, 0.40).darkened(0.18), col, 2 if ww < 60.0 else 3, 1, 0.7)
			else:
				BackdropProps.window_dark(p, wx, wy, ww, 30.0, Color(0.095, 0.140, 0.190), col, 2 if ww < 60.0 else 3, 1)
			wx += ww + [16.0, 16.0, 54.0][rng.randi_range(0, 2)]
		wy += 74.0
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.16)
	if base_y - y > 120.0:
		BackdropProps.tube_v(p, x + hw * 2.0 - 46.0, y + 10.0, base_y - y, 5.0, STEEL.darkened(0.12))
		BackdropProps.tube_v(p, x + hw * 2.0 - 60.0, y + 10.0, base_y - y, 3.5, RUST.darkened(0.15))

static func _side_block(p: MeshPainter, x: float, y: float, w: float, base_y: float, lit_side: float, rng: RandomNumberGenerator) -> void:
	var col: Color = Color(0.098, 0.118, 0.142)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.26)
	BackdropProps.concrete_wall(p, x, y, w, base_y - y, col, rng)
	p.rect_v(x - 6.0, y - 8.0, w + 12.0, 12.0, col.lightened(0.18), col.darkened(0.10))
	if lit_side > 0.0:
		p.rect_h(x + w - 20.0, y, 20.0, base_y - y, col, col.lightened(0.20))
	else:
		p.rect_h(x, y, 20.0, base_y - y, col.lightened(0.20), col)
	p.rect_v(x, y + 4.0, w, 120.0, Color(0, 0, 0, 0.34), Color(0, 0, 0, 0.0))
	p.rect_v(x, base_y - 260.0, w, 260.0, Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.45))
	p.grain = 0.0
	for k in int((base_y - y) / 150.0):
		var wy: float = y + 90.0 + k * 150.0 + rng.randf_range(-20.0, 20.0)
		var wx: float = x + rng.randf_range(80.0, w - 130.0)
		if k == 2 and lit_side > 0.0:
			BackdropProps.window_lit(p, wx, wy, 60.0, 34.0, Color(0.96, 0.70, 0.40).darkened(0.10), col, 2, 1, 0.8)
		else:
			BackdropProps.window_dark(p, wx, wy, 60.0, 34.0, Color(0.085, 0.125, 0.170), col, 2, 1)

# 지붕 위 설비. 발판 폭 가운데는 비워 두고 양끝에만 낮게 둔다.
static func _roof_clutter(t: MeshPainter, cx: float, y: float, w: float, rng: RandomNumberGenerator) -> void:
	t.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.16)
	var hw: float = w * 0.5
	var left: bool = rng.randf() < 0.5
	var ex: float = cx - hw + 14.0 if left else cx + hw - 74.0
	var col: Color = Color(0.150, 0.178, 0.208)
	t.rect_v(ex, y - 34.0, 60.0, 34.0, col.lightened(0.10), col.darkened(0.35))
	t.rect(ex, y - 34.0, 60.0, 2.0, col.lightened(0.26))
	t.ring(Vector2(ex + 18.0, y - 17.0), 7.0, 11.0, col.darkened(0.45), 20)
	t.ring(Vector2(ex + 43.0, y - 17.0), 7.0, 11.0, col.darkened(0.45), 20)
	for k in 4:
		var d: Vector2 = Vector2.from_angle(PI * k / 4.0 + 0.4) * 8.0
		t.line(Vector2(ex + 18.0, y - 17.0) - d, Vector2(ex + 18.0, y - 17.0) + d, 1.5, col.lightened(0.06))
		t.line(Vector2(ex + 43.0, y - 17.0) - d, Vector2(ex + 43.0, y - 17.0) + d, 1.5, col.lightened(0.06))
	var ox: float = cx + hw - 26.0 if left else cx - hw + 26.0
	BackdropProps.tube_v(t, ox, y - 26.0, 26.0, 6.0, col)
	t.rect_v(ox - 10.0, y - 32.0, 20.0, 7.0, col.lightened(0.14), col.darkened(0.25))

# 좁은 발판. 뒤 건물에 붙은 환풍기 상자 위이거나 까치발 통로다.
static func _step(t: MeshPainter, sk: TerrainSkin, pos: Vector2, w: float, on_mass: bool) -> void:
	if on_mass and w <= 185.0:
		var x: float = pos.x - w * 0.5
		var y: float = pos.y + 6.0
		var col: Color = Color(0.140, 0.166, 0.194)
		t.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.18)
		t.rect_v(x + 6.0, y, w - 12.0, 58.0, col.lightened(0.06), col.darkened(0.40))
		for k in 7:
			t.rect_v(x + 18.0, y + 14.0 + k * 5.0, w - 36.0, 2.5, col.darkened(0.55), col.darkened(0.30))
		BackdropProps.shade_below(t, x + 6.0, y + 58.0, w - 12.0, 26.0, 0.42)
		sk.deck(t, pos.x, pos.y, w, false)
	else:
		sk.deck(t, pos.x, pos.y, w, true)

# 발판 뒤에 건물 몸통이 온전히 있는가. 걸친 자리면 상자 대신 까치발 통로로 그린다.
static func _inside_mass(roofs: Array, pos: Vector2, w: float) -> bool:
	for e in roofs:
		var d: Dictionary = e
		var rp: Vector2 = d["pos"]
		var hw: float = float(d["w"]) * 0.5 + 26.0
		if rp.y < pos.y and pos.x - w * 0.5 >= rp.x - hw and pos.x + w * 0.5 <= rp.x + hw:
			return true
	return false

# 맨 위 옥탑. 출구 문이 있는 작은 건물이다. foot_y 는 옥탑이 딛고 선 지붕.
static func _penthouse(p: MeshPainter, cx: float, base_y: float, foot_y: float, rng: RandomNumberGenerator) -> void:
	p.fog(Color(0.078, 0.110, 0.152), 0.30)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.24)
	BackdropProps.concrete_wall(p, cx - 150.0, base_y - 230.0, 280.0, foot_y - base_y + 230.0, Color(0.130, 0.152, 0.180), rng)
	p.rect_v(cx - 162.0, base_y - 242.0, 304.0, 14.0, Color(0.215, 0.245, 0.280), Color(0.110, 0.130, 0.155))
	BackdropProps.shade_below(p, cx - 150.0, base_y - 228.0, 280.0, 40.0, 0.55)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.16)
	BackdropProps.truss_h(p, cx - 118.0, base_y - 268.0, 96.0, 22.0, 24.0, 3.5, STEEL)
	p.fog(AIR, 0.0)
