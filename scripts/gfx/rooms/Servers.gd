class_name Servers
extends RefCounted

# 서버 계열 실내(서버 열람실, 서버 본실, 스위치룸, 데이터센터). 찬 청록 표시등과 어두운 통로가 바탕이고,
# 사람이 쓰는 자리(문, 단말)에만 따뜻한 빛이 있다.
# 2026-08-23 결정: 높이가 같은 서버를 서너 대씩 붙여 한 묶음으로 세운다. 높이가 제각각이면 밤 빌딩으로 읽힌다.

const COLD: Color = Color(0.52, 0.90, 1.0)
const AMBER: Color = Color(1.0, 0.70, 0.34)
const GREEN: Color = Color(0.36, 1.0, 0.68)
const STEEL: Color = Color(0.165, 0.200, 0.240)
const WALL: Color = Color(0.088, 0.112, 0.138)
const RACK: Color = Color(0.092, 0.114, 0.142)

# 등록된 방이면 그리고 true 를 돌려준다.
static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_server_hall:1":
			main_hall(c)
		_:
			return false
	return true

static func _skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.235, 0.290, 0.340), Color(0.118, 0.145, 0.175), Color(0.66, 0.93, 1.0), MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.10))

# 붙어 선 서버 한 묶음. 위에 전선 받침이 지나간다.
static func bank(p: MeshPainter, x: float, base_y: float, n: int, w: float, h: float, rng: RandomNumberGenerator, power: float = 1.0) -> float:
	for k in n:
		BackdropProps.server_rack(p, x + k * (w + 2.0), base_y, w, h, RACK, [COLD, COLD, GREEN, AMBER], rng, power)
	var tw: float = n * (w + 2.0) - 2.0
	p.rect_v(x - 3.0, base_y - 7.0, tw + 6.0, 7.0, STEEL.darkened(0.1), STEEL.darkened(0.55))
	return tw

# ── 서버 본실 ─────────────────────────────────────────────
static func main_hall(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var top: float = -210.0

	# 유리벽 너머의 큰 전산실. 하늘로 읽히지 않게 뒷벽을 밝게 두고, 높이가 같은 서버 벽이 천장 밑까지 찬다.
	var b: MeshPainter = c.layer(0.62)
	var s6: Rect2 = c.span(0.62)
	b.sky(s6.position.x, s6.position.y, s6.size.x, s6.size.y, [[0.0, Color(0.016, 0.026, 0.036)], [0.40, Color(0.040, 0.076, 0.098)], [0.70, Color(0.060, 0.112, 0.138)], [1.0, Color(0.020, 0.036, 0.048)]])
	for k in 4:
		b.rect_v(s6.position.x, gy - 420.0 + k * 92.0, s6.size.x, 3.0, Color(0.10, 0.17, 0.20), Color(0.03, 0.06, 0.08))
	b.depth = 0.42
	var s4: Rect2 = c.span(0.42)
	var rack_top: float = gy - 316.0
	# 천장 쪽 전선 다리와 등
	b.rect_v(s4.position.x, rack_top - 128.0, s4.size.x, 16.0, Color(0.050, 0.082, 0.100), Color(0.022, 0.038, 0.050))
	BackdropProps.truss_h(b, s4.position.x, rack_top - 64.0, s4.size.x, 18.0, 30.0, 3.5, Color(0.052, 0.088, 0.108))
	b.fog(Color(0.044, 0.086, 0.110), 0.34)
	var x: float = s4.position.x - 40.0
	while x < s4.end.x:
		var bw: float = bank(b, x, gy - 10.0, rng.randi_range(4, 7), 46.0, 306.0, rng, 0.62)
		b.rect_v(x - 4.0, rack_top - 8.0, bw + 8.0, 10.0, Color(0.090, 0.130, 0.152), Color(0.040, 0.064, 0.080))
		# 통로. 안쪽에서 찬 빛이 샌다.
		var gap: float = rng.randf_range(54.0, 92.0)
		b.begin_light()
		b.rect_v(x + bw + 4.0, rack_top + 20.0, gap - 8.0, 300.0, Color(0.20, 0.52, 0.64, 0.10), Color(0.30, 0.74, 0.88, 0.40))
		b.glow(Vector2(x + bw + gap * 0.5, gy - 60.0), gap * 0.9, 120.0, Color(0.26, 0.66, 0.80, 0.26), 1.5)
		b.end_light()
		x += bw + gap
	b.fog(Color.BLACK, 0.0)
	b.begin_light()
	x = s4.position.x + 90.0
	while x < s4.end.x:
		b.rect(x, rack_top - 40.0, 150.0, 3.0, Color(0.66, 0.94, 1.0, 0.75))
		b.shaft(Vector2(x + 75.0, rack_top - 38.0), PI * 0.5, 330.0, 150.0, 330.0, Color(0.42, 0.80, 0.95, 0.10), 1.2, 0.9)
		x += rng.randf_range(300.0, 430.0)
	b.end_light()
	b.commit(c.host, -20, "ArtFar")

	# 가까운 벽. 유리창 구간과 막힌 구간을 번갈아 둔다.
	var p: MeshPainter = c.layer(0.0)
	var solid: Array = [[-220.0, 330.0], [980.0, 1240.0], [1760.0, 1930.0], [2660.0, 3080.0], [3800.0, 3960.0], [4420.0, c.w + 220.0]]
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.12)
	# 천장
	p.rect_v(-220.0, top - 60.0, c.w + 440.0, 330.0, Color(0.020, 0.027, 0.036), Color(0.040, 0.054, 0.068))
	p.rect_v(-220.0, top + 270.0, c.w + 440.0, 34.0, STEEL.darkened(0.12), STEEL.darkened(0.58))
	p.rect(-220.0, top + 302.0, c.w + 440.0, 2.0, STEEL.lightened(0.10))
	# 창 아래 허리벽
	p.rect_v(-220.0, gy - 74.0, c.w + 440.0, 76.0, WALL.lightened(0.06), WALL.darkened(0.36))
	p.rect_v(-220.0, gy - 82.0, c.w + 440.0, 9.0, STEEL.lightened(0.16), STEEL.darkened(0.30))
	for e in solid:
		var x0: float = e[0]
		var x1: float = e[1]
		p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.16)
		BackdropProps.panel_wall(p, x0, 92.0, x1 - x0, gy - 92.0, WALL, rng, 3)
		p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.12)
		p.rect_h(x0 - 8.0, 92.0, 8.0, gy - 92.0, STEEL.lightened(0.12), STEEL.darkened(0.2))
		p.rect_h(x1, 92.0, 8.0, gy - 92.0, STEEL.lightened(0.02), STEEL.darkened(0.45))
	# 창틀
	var prev: float = -220.0
	for e in solid:
		if float(e[0]) > prev + 20.0:
			_glass(p, prev + 8.0, float(e[0]) - 8.0, 92.0, gy - 82.0, rng)
		prev = e[1]
	p.commit(c.host, -13, "ArtWall")

	# 천장 배선과 등, 벽 앞 물건
	var q: MeshPainter = c.layer(0.0)
	q.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.14)
	BackdropProps.duct_h(q, -220.0, 100.0, c.w + 440.0, 30.0, STEEL.darkened(0.22), 132.0)
	BackdropProps.cable_tray(q, -220.0, 158.0, c.w + 440.0, STEEL, rng, 17)
	for e in [[470.0, 150.0, -1.0], [860.0, 120.0, -1.0], [1330.0, 150.0, 0.3], [2140.0, 170.0, -1.0], [2440.0, 120.0, -1.0], [3230.0, 150.0, -1.0], [3640.0, 130.0, 0.7], [4180.0, 160.0, -1.0], [4540.0, 110.0, -1.0]]:
		BackdropProps.tube_lamp(q, float(e[0]), 176.0, float(e[1]), Color(0.70, 0.93, 1.0), STEEL, gy, 0.80, 18.0, float(e[2]))
	_doorway(q, 1068.0, gy, rng)
	_terminal(q, 2790.0, gy, rng)
	q.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.20)
	q.text(Vector2(120.0, 250.0), "서버실 07", 44.0, Color(0.170, 0.225, 0.262), 0.5, 2.0, 1.2, 0.35)
	q.text(Vector2(120.0, 312.0), "코어 접근", 24.0, Color(0.160, 0.212, 0.248), 0.5, 1.0, 0.6, 0.35)
	q.text(Vector2(2870.0, 232.0), "C 구역", 60.0, Color(0.160, 0.212, 0.248), 0.5, 2.0, 1.6, 0.35)
	q.text(Vector2(4600.0, 250.0), "코어", 66.0, Color(0.182, 0.232, 0.262), 0.5, 4.0, 1.8, 0.35)
	q.commit(c.host, -11, "ArtProps")

	# 밟는 것. 발판은 서버 묶음의 윗면이다.
	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	sk.end_wall(t, -50.0, -260.0, gy + 200.0, -1.0)
	sk.end_wall(t, c.w + 50.0, -260.0, gy + 200.0, 1.0)
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d["pos"]
		var w: float = float(d["w"])
		if pos.y > 540.0:
			_partition(t, pos.x, pos.y, w, gy)
		else:
			t.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.10)
			t.rect(pos.x - w * 0.5 + 8.0, pos.y + 8.0, w - 16.0, gy - pos.y - 8.0, Color(0.012, 0.018, 0.025))
			var n: int = int((w - 16.0) / 50.0)
			bank(t, pos.x - w * 0.5 + 9.0, gy, n, (w - 18.0) / float(n) - 2.0, gy - pos.y - 10.0, rng, 1.0)
			BackdropProps.shade_below(t, pos.x - w * 0.5 + 8.0, pos.y + 10.0, w - 16.0, 34.0, 0.62)
		sk.deck(t, pos.x, pos.y, w, false)
	sk.hall_floor(t, -220.0, c.w + 220.0, gy, rng, 1.0)
	# 바닥 틈으로 새는 냉기 빛
	t.begin_light()
	x = 60.0
	while x < c.w:
		var lw: float = rng.randf_range(120.0, 300.0)
		t.rect(x, gy + 41.0, lw, 2.0, Color(0.30, 0.82, 1.0, 0.55))
		t.glow(Vector2(x + lw * 0.5, gy + 44.0), lw * 0.62, 26.0, Color(0.22, 0.66, 0.86, 0.26), 1.5)
		x += lw + rng.randf_range(90.0, 420.0)
	t.end_light()
	t.commit(c.host, 0, "ArtGround")

static func _glass(p: MeshPainter, x0: float, x1: float, y0: float, y1: float, rng: RandomNumberGenerator) -> void:
	p.grain = 0.0
	p.rect_v(x0, y0, x1 - x0, y1 - y0, Color(0.10, 0.22, 0.28, 0.10), Color(0.08, 0.18, 0.23, 0.24))
	var x: float = x0
	while x < x1 - 40.0:
		var w: float = minf(rng.randf_range(170.0, 290.0), x1 - x)
		if x > x0 + 10.0:
			p.rect_h(x - 4.0, y0, 8.0, y1 - y0, STEEL.lightened(0.10), STEEL.darkened(0.40))
		var r: float = x + w * rng.randf_range(0.1, 0.6)
		p.quad(Vector2(r, y1), Vector2(r + 90.0, y0), Vector2(r + 128.0, y0), Vector2(r + 38.0, y1), Color(0.7, 0.95, 1.0, 0.0), Color(0.7, 0.95, 1.0, 0.055), Color(0.7, 0.95, 1.0, 0.055), Color(0.7, 0.95, 1.0, 0.0))
		x += w

static func _doorway(p: MeshPainter, x: float, gy: float, rng: RandomNumberGenerator) -> void:
	BackdropProps.door_steel(p, x, gy, 84.0, 150.0, Color(0.150, 0.180, 0.205), COLD)
	BackdropProps.monitor(p, x + 104.0, gy - 112.0, 26.0, 34.0, GREEN, STEEL, rng, 0.9)

# 유지보수 단말. 이 방에서 사람이 앉던 유일한 자리라 따뜻한 빛을 준다.
static func _terminal(p: MeshPainter, x: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.14)
	p.rect_v(x, gy - 50.0, 170.0, 8.0, STEEL.lightened(0.18), STEEL.darkened(0.2))
	p.rect_v(x + 8.0, gy - 42.0, 10.0, 42.0, STEEL.darkened(0.15), STEEL.darkened(0.5))
	p.rect_v(x + 150.0, gy - 42.0, 10.0, 42.0, STEEL.darkened(0.15), STEEL.darkened(0.5))
	p.rect_v(x + 96.0, gy - 42.0, 46.0, 38.0, STEEL.darkened(0.05), STEEL.darkened(0.45))
	BackdropProps.monitor(p, x + 14.0, gy - 98.0, 58.0, 38.0, AMBER, STEEL, rng)
	BackdropProps.monitor(p, x + 82.0, gy - 98.0, 58.0, 38.0, COLD, STEEL, rng)
	p.rect(x + 40.0, gy - 58.0, 6.0, 10.0, STEEL.darkened(0.3))
	p.rect(x + 108.0, gy - 58.0, 6.0, 10.0, STEEL.darkened(0.3))
	p.begin_light()
	p.glow(Vector2(x + 60.0, gy - 60.0), 150.0, 84.0, Color(1.0, 0.62, 0.28, 0.20), 1.6)
	p.end_light()

# 낮은 칸막이. 발판이자 무릎 높이 가림막이라 속이 비어 보이게 그린다.
static func _partition(t: MeshPainter, cx: float, cy: float, w: float, gy: float) -> void:
	var x: float = cx - w * 0.5
	t.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.14)
	for k in 3:
		t.rect_h(x + 8.0 + k * (w - 22.0) * 0.5, cy + 8.0, 6.0, gy - cy - 8.0, STEEL.lightened(0.05), STEEL.darkened(0.5))
	t.rect_v(x + 8.0, gy - 16.0, w - 16.0, 5.0, STEEL.darkened(0.1), STEEL.darkened(0.5))
