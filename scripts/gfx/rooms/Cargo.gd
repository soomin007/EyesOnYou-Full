class_name Cargo
extends RefCounted

# 짐이 오가는 곳. 이 파일은 물류 창고 세 방: 도크, 고단 랙, 출하 게이트.
# 막2 색(녹회색 강재, 창백한 형광 백색). 가로의 방이다: 랙의 가로 빔과 컨베이어가 화면을 채우고 기둥은 뒤로 물린다.
# 짐은 부술 수 있는 물건으로 읽히지 않게 칙칙한 색으로 빽빽하게 겹쳐 둔다.
# 화물 리프트와 차량 엄폐 통로는 Hauling.gd 에 있다.

const FLUO: Color = Color(0.863, 0.922, 0.867)
const AIR: Color = Color(0.086, 0.118, 0.106)
const STEEL: Color = Color(0.180, 0.212, 0.202)
const WALL: Color = Color(0.132, 0.156, 0.146)
const RACK: Color = Color(0.236, 0.182, 0.136)
const DARK: Color = Color(0.016, 0.020, 0.019)

static func build(c: RoomCtx) -> bool:
	match "%s:%d" % [c.rid, c.seg]:
		"route_warehouse:0":
			dock(c)
		"route_warehouse:1":
			high_racks(c)
		"route_warehouse:2":
			shipping(c)
		_:
			return Hauling.build(c)
	return true

static func _skin() -> TerrainSkin:
	return TerrainSkin.of(Color(0.300, 0.324, 0.306), Color(0.136, 0.152, 0.143), Color(0.92, 0.98, 0.93), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.28))

static func _metal(a: float = 0.16) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _conc(a: float = 0.30) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, a)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

# ── 함께 쓰는 물건 ────────────────────────────────────────

# 가로 골이 진 벽. holes = [[x, 너비, 윗변 y], ...] 는 바닥까지 뚫린 자리다(왼쪽부터 순서대로).
static func _siding(p: MeshPainter, x0: float, x1: float, gy: float, holes: Array) -> void:
	var parts: Array = []
	var x: float = x0
	for e in holes:
		var hx: float = float(e[0])
		parts.append([x, 104.0, hx - x, gy])
		parts.append([hx, 104.0, float(e[1]), float(e[2])])
		x = hx + float(e[1])
	parts.append([x, 104.0, x1 - x, gy])
	for e in parts:
		var bx: float = float(e[0])
		var w: float = float(e[2])
		var y1: float = float(e[3])
		if w <= 0.0:
			continue
		p.grain = _metal(0.14)
		var t: float = (y1 - 104.0) / (gy - 104.0)
		p.rect_v(bx, 104.0, w, y1 - 104.0, WALL, WALL.darkened(0.36 * t))
		p.grain = 0.0
		var y: float = 158.0
		while y < y1 - 6.0:
			p.rect(bx, y, w, 1.6, Color(0, 0, 0, 0.36))
			p.rect(bx, y + 1.6, w, 1.0, Color(1.0, 1.0, 1.0, 0.030))
			y += 54.0

# 지붕. 긴 트러스와 도리, 소화 배관이 가로로 지나간다.
static func _roof(p: MeshPainter, x0: float, x1: float) -> void:
	var w: float = x1 - x0
	p.rect_v(x0, -400.0, w, 506.0, Color(0.030, 0.037, 0.035), Color(0.056, 0.067, 0.063))
	p.grain = _metal()
	BackdropProps.truss_h(p, x0, 52.0, w, 40.0, 84.0, 5.0, STEEL.darkened(0.22))
	p.rect_v(x0, 98.0, w, 9.0, STEEL.darkened(0.10), STEEL.darkened(0.52))
	p.grain = 0.0
	BackdropProps.tube_h(p, x0, 118.0, w, 4.5, Color(0.150, 0.128, 0.108))

# 팔레트 위의 짐 한 줄. 상자 더미, 비닐을 감은 짐, 통, 플라스틱 상자가 겹쳐 놓인다.
static func _goods(p: MeshPainter, x0: float, x1: float, base_y: float, room: float, fill: float, tone: float, rng: RandomNumberGenerator) -> void:
	var x: float = x0 + rng.randf_range(2.0, 16.0)
	while x < x1 - 34.0:
		var w: float = minf(rng.randf_range(46.0, 98.0), x1 - x - 4.0)
		if rng.randf() > fill:
			x += w * rng.randf_range(0.8, 1.3)
			continue
		var h: float = room * rng.randf_range(0.50, 0.90)
		var y: float = base_y - 5.0 - h
		p.rect(x - 1.0, base_y - 5.0, w + 2.0, 5.0, Color(0.050, 0.044, 0.036))
		match rng.randi_range(0, 4):
			0, 1:
				# 상자 더미
				var col: Color = Color(0.158, 0.143, 0.114).darkened(tone + rng.randf_range(0.0, 0.22))
				var rows: int = maxi(1, int(h / 26.0))
				var cols: int = maxi(1, int(w / 30.0))
				for r in rows:
					var rh: float = h / rows
					var shift: float = 4.0 if r % 2 == 1 else 0.0
					p.rect_v(x + shift, y + r * rh, w - 4.0, rh - 1.0, col.lightened(0.07), col.darkened(0.24))
					for q in range(1, cols):
						p.rect(x + shift + (w - 4.0) * q / cols, y + r * rh, 1.2, rh, Color(0, 0, 0, 0.34))
			2:
				# 비닐을 감은 짐
				var col: Color = Color(0.136, 0.156, 0.147).darkened(tone + rng.randf_range(0.0, 0.18))
				p.rect_v(x, y, w, h, col.lightened(0.10), col.darkened(0.30))
				p.rect_h(x, y, w * 0.30, h, Color(1, 1, 1, 0.045), Color(1, 1, 1, 0.0))
				for q in 3:
					p.rect(x, y + h * (0.22 + 0.26 * q), w, 1.0, Color(1, 1, 1, 0.035))
			3:
				# 드럼통
				var n: int = maxi(2, int(w / 27.0))
				var dh: float = minf(h, 42.0)
				for q in n:
					BackdropProps.tube_v(p, x + w * (float(q) + 0.5) / n, base_y - 5.0 - dh, dh, w / n * 0.47, Color(0.112, 0.134, 0.130).darkened(tone + 0.06 * float(q % 2)))
			_:
				# 플라스틱 상자
				var rows: int = maxi(1, int(h / 17.0))
				var col: Color = Color(0.104, 0.124, 0.120).darkened(tone)
				for r in rows:
					p.rect_v(x + 2.0, y + r * h / rows, w - 6.0, h / rows - 2.0, col.lightened(0.10), col.darkened(0.30))
		x += w * rng.randf_range(0.92, 1.10)

# 팔레트 랙 한 줄. ys 는 가로 빔 윗면들(위에서부터). 빔이 앞에 오고 기둥은 짐 뒤에 있다.
static func _rack(p: MeshPainter, x0: float, x1: float, ys: Array, gy: float, bay: float, fill: float, tone: float, rng: RandomNumberGenerator) -> void:
	var w: float = x1 - x0
	var top: float = float(ys[0]) - 74.0
	p.grain = 0.0
	p.rect_v(x0, top + 20.0, w, gy - top - 20.0, Color(0.062, 0.075, 0.070, 0.94), Color(0.044, 0.054, 0.050, 0.96))
	var ux: float = x0
	while ux < x1 - 30.0:
		p.rect_h(ux, top, 8.0, gy - top, RACK.darkened(0.40 + tone), RACK.darkened(0.68 + tone * 0.5))
		var next: float = ux + bay * rng.randf_range(0.90, 1.12)
		for i in ys.size():
			var ly: float = float(ys[i])
			p.line(Vector2(ux + 8.0, ly - 8.0), Vector2(minf(next, x1), ly - 60.0), 1.4, RACK.darkened(0.66))
		ux = next
	for i in ys.size() + 1:
		var y: float = gy if i == ys.size() else float(ys[i])
		var above: float = top if i == 0 else float(ys[i - 1]) + 10.0
		_goods(p, x0 + 6.0, x1 - 6.0, y, y - above, fill * (0.72 if i == 0 else 1.0), tone, rng)
		p.rect_v(x0, above, w, minf(30.0, (y - above) * 0.5), Color(0, 0, 0, 0.36), Color(0, 0, 0, 0.0))
		if i < ys.size():
			p.grain = _metal(0.12)
			p.rect_v(x0 - 5.0, y, w + 10.0, 10.0, RACK.lightened(0.10).darkened(tone), RACK.darkened(0.42 + tone))
			p.grain = 0.0
			p.rect(x0 - 5.0, y, w + 10.0, 1.4, Color(1.0, 0.95, 0.86, 0.10))
	for x in [x0 - 5.0, x1 - 5.0]:
		p.rect_h(float(x), top - 4.0, 10.0, gy - top + 4.0, RACK.darkened(0.16 + tone), RACK.darkened(0.58 + tone * 0.5))

# 매달린 컨베이어. a 에서 b 로 기울 수 있다. load 는 위에 놓인 짐의 촘촘한 정도.
static func _belt(p: MeshPainter, a: Vector2, b: Vector2, t: float, load: float, hang_y: float, rng: RandomNumberGenerator) -> void:
	var dir: Vector2 = (b - a).normalized()
	var length: float = a.distance_to(b)
	if hang_y > -9000.0:
		var hx: float = rng.randf_range(30.0, 90.0)
		while hx < length - 10.0:
			var q: Vector2 = a + dir * hx
			p.rect_h(q.x - 2.0, hang_y, 4.0, q.y - hang_y, STEEL.darkened(0.22), STEEL.darkened(0.58))
			hx += rng.randf_range(150.0, 330.0)
	p.push(a, Vector2.ONE, dir.angle())
	var x: float = rng.randf_range(6.0, 60.0)
	while x < length - 60.0:
		if rng.randf() < load:
			var bw: float = rng.randf_range(26.0, 54.0)
			var bh: float = rng.randf_range(16.0, 32.0)
			var col: Color = Color(0.158, 0.143, 0.114).darkened(rng.randf_range(0.02, 0.26)) if rng.randf() < 0.7 else Color(0.120, 0.142, 0.136)
			p.rect_v(x, -t * 0.5 - bh, bw, bh, col.lightened(0.10), col.darkened(0.26))
			p.rect(x + bw * 0.44, -t * 0.5 - bh, 2.4, bh, Color(1, 1, 1, 0.045))
			x += bw
		x += rng.randf_range(16.0, 90.0)
	p.grain = _metal()
	p.rect_v(0.0, -t * 0.5, length, t, STEEL.lightened(0.05), STEEL.darkened(0.50))
	p.rect(0.0, -t * 0.5, length, 1.6, STEEL.lightened(0.20))
	p.grain = 0.0
	var rx: float = 12.0
	while rx < length - 6.0:
		p.disc(Vector2(rx, t * 0.5 + 1.0), 3.4, STEEL.darkened(0.42))
		rx += 26.0
	p.pop()

# 바닥. 컨베이어가 있는 곳은 아래로 롤러와 되돌아오는 벨트가 보이고, 나머지는 콘크리트 기초다.
static func _ground(p: MeshPainter, sk: TerrainSkin, c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var x0: float = -220.0
	var w: float = c.w + 440.0
	sk.end_wall(p, -50.0, -300.0, gy + 200.0, -1.0)
	sk.end_wall(p, c.w + 50.0, -300.0, gy + 200.0, 1.0)
	p.grain = sk.grain
	p.rect_v(x0, gy, w, 30.0, sk.top.darkened(0.22), sk.top.darkened(0.54))
	p.rect_v(x0, gy + 30.0, w, 270.0, Color(0.060, 0.070, 0.066), Color(0.020, 0.024, 0.023))
	var jx: float = x0 + 40.0
	while jx < x0 + w:
		p.line(Vector2(jx, gy + 3.0), Vector2(jx - 11.0, gy + 30.0), 1.3, Color(0, 0, 0, 0.34))
		jx += rng.randf_range(150.0, 300.0)
	p.rect(x0, gy + 30.0, w, 1.6, Color(0, 0, 0, 0.5))
	p.grain = 0.0
	for e in c.layout.get("conveyors", []):
		var d: Dictionary = e
		var a: float = float(d.get("x1", 0.0))
		var b: float = float(d.get("x2", 0.0))
		p.rect_v(a - 14.0, gy + 6.0, b - a + 28.0, 98.0, Color(0.120, 0.136, 0.128), Color(0.062, 0.072, 0.068))
		p.rect_v(a - 6.0, gy + 10.0, b - a + 12.0, 86.0, Color(0.012, 0.015, 0.014), Color(0.030, 0.037, 0.034))
		p.rect_v(a, gy + 62.0, b - a, 5.0, Color(0.076, 0.088, 0.083), Color(0.040, 0.047, 0.044))
		for q in [a + 16.0, b - 16.0]:
			p.disc(Vector2(float(q), gy + 40.0), 24.0, Color(0.104, 0.122, 0.115))
			p.disc(Vector2(float(q), gy + 40.0), 17.0, Color(0.058, 0.069, 0.065))
			p.disc(Vector2(float(q), gy + 40.0), 5.0, Color(0.140, 0.160, 0.151))
		var rx: float = a + 62.0
		while rx < b - 50.0:
			p.disc(Vector2(rx, gy + 24.0), 7.0, Color(0.110, 0.128, 0.121))
			p.disc(Vector2(rx, gy + 24.0), 3.0, Color(0.050, 0.060, 0.056))
			rx += rng.randf_range(44.0, 62.0)
		var mx: float = lerpf(a, b, rng.randf_range(0.25, 0.7))
		p.rect_v(mx, gy + 68.0, 62.0, 26.0, Color(0.110, 0.128, 0.121), Color(0.052, 0.061, 0.057))
		for q in 5:
			p.rect(mx + 8.0 + q * 10.0, gy + 71.0, 3.0, 20.0, Color(0, 0, 0, 0.40))
	sk.lip(p, x0, gy, w)

# 발판의 다리. 낮은 것은 바닥에서 받치고 높은 것은 지붕에서 매단다.
static func _decks(p: MeshPainter, sk: TerrainSkin, c: RoomCtx) -> void:
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 160.0))
		p.grain = _metal()
		for k in [0.0, 1.0]:
			var x: float = lerpf(pos.x - w * 0.5 + 14.0, pos.x + w * 0.5 - 20.0, float(k))
			if pos.y < 400.0:
				p.rect_h(x, 96.0, 6.0, pos.y - 106.0, RACK.darkened(0.30), RACK.darkened(0.66))
			else:
				p.rect_h(x, pos.y + 12.0, 6.0, c.gy - pos.y - 12.0, RACK.darkened(0.36), RACK.darkened(0.70))
		if pos.y >= 400.0 and pos.y < 540.0:
			p.line(Vector2(pos.x - w * 0.5 + 18.0, pos.y + 26.0), Vector2(pos.x + w * 0.5 - 18.0, c.gy - 14.0), 2.4, RACK.darkened(0.60))
		sk.deck(p, pos.x, pos.y, w, false)

# ── 창고 1, 하역 도크 ─────────────────────────────────────
static func dock(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	# 셋째 문 너머의 야적장
	var b: MeshPainter = c.layer(0.52, AIR, 0.12)
	var v: Vector2 = c.behind(0.52, 960.0, 1180.0)
	b.sky(v.x, 260.0, v.y, 300.0, [[0.0, Color(0.040, 0.056, 0.062)], [0.75, Color(0.100, 0.122, 0.118)], [1.0, Color(0.140, 0.160, 0.146)]])
	b.rect_v(v.x, 552.0, v.y, 60.0, Color(0.110, 0.126, 0.118), Color(0.066, 0.078, 0.073))
	var mid: float = c.par(0.52, 1070.0)
	b.grain = _metal(0.10)
	for e in [[-420.0, 0.0, 0.10], [-230.0, 0.0, 0.0], [-300.0, 74.0, 0.16], [60.0, 0.0, 0.06], [250.0, 0.0, 0.14], [190.0, 74.0, 0.02]]:
		BackdropProps.container(b, mid + float(e[0]), 556.0 - float(e[1]), 176.0, 74.0, Color(0.092, 0.112, 0.107).darkened(float(e[2])))
	b.grain = 0.0
	BackdropProps.street_lamp(b, mid - 30.0, 556.0, 190.0, 1.0, FLUO, Color(0.060, 0.072, 0.069), 0.8)
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_roof(p, -260.0, c.w + 260.0)
	_trailer(p, Rect2(246.0, 322.0, 214.0, gy - 322.0), gy)
	_siding(p, -260.0, c.w + 260.0, gy, [[246.0, 214.0, 322.0], [960.0, 220.0, 322.0]])
	for e in [[246.0, 214.0, "1", 1.0], [610.0, 206.0, "2", 0.0], [960.0, 220.0, "3", 0.62], [1318.0, 206.0, "4", 0.30]]:
		var x: float = float(e[0])
		var w: float = float(e[1])
		if str(e[2]) == "2":
			BackdropProps.shutter(p, x, gy, w, gy - 322.0, STEEL.darkened(0.22))
		elif str(e[2]) == "4":
			BackdropProps.shutter(p, x, gy, w, gy - 322.0, STEEL.darkened(0.22), 74.0)
			p.begin_light()
			p.rect_v(x, gy - 74.0, w, 74.0, _a(FLUO, 0.05), _a(FLUO, 0.26))
			p.end_light()
		_dock_frame(p, x, w, 322.0, gy)
		p.grain = _conc(0.24)
		p.text(Vector2(x + w + 52.0, 304.0), str(e[2]), 54.0, Color(0.246, 0.276, 0.260), 0.5, 0.0, 2.4, 0.45)
		p.grain = 0.0
		if float(e[3]) > 0.0:
			BackdropProps.tube_lamp(p, x + w * 0.5 - 56.0, 262.0, 112.0, FLUO, STEEL, gy, 0.95 * float(e[3]))
	# 분류 구역. 위로 지나는 컨베이어에서 슈트가 갈라져 내려온다.
	_belt(p, Vector2(1590.0, 226.0), Vector2(c.w + 260.0, 226.0), 15.0, 0.52, 104.0, rng)
	for e in [[1668.0, 1858.0, 392.0], [1930.0, 2088.0, 364.0], [2136.0, 2300.0, 408.0]]:
		_belt(p, Vector2(float(e[0]), 238.0), Vector2(float(e[1]), float(e[2])), 13.0, 0.34, -9999.0, rng)
		var foot: float = float(e[1])
		p.rect_v(foot - 6.0, float(e[2]) - 4.0, 112.0, 12.0, STEEL.lightened(0.02), STEEL.darkened(0.48))
		for q in [foot + 6.0, foot + 90.0]:
			p.rect_h(float(q), float(e[2]) + 8.0, 5.0, gy - float(e[2]) - 8.0, STEEL.darkened(0.34), STEEL.darkened(0.64))
		_goods(p, foot - 2.0, foot + 100.0, float(e[2]) - 4.0, 44.0, 1.0, 0.10, rng)
	_rack(p, 2452.0, 2760.0, [324.0, 416.0, 508.0], gy, 118.0, 0.90, 0.06, rng)
	p.grain = _conc(0.24)
	p.text(Vector2(112.0, 196.0), "하역 도크", 31.0, Color(0.250, 0.282, 0.265), 0.5, 1.0, 1.2, 0.45)
	p.text(Vector2(112.0, 238.0), "반입 관리", 21.0, Color(0.240, 0.270, 0.254), 0.5, 1.0, 0.8, 0.4)
	p.grain = 0.0
	BackdropProps.tube_lamp(p, 1900.0, 150.0, 150.0, FLUO, STEEL, gy, 0.55)
	BackdropProps.tube_lamp(p, 2800.0, 172.0, 130.0, FLUO, STEEL, gy, 0.80)
	p.commit(c.host, -12, "ArtWall")
	_front(c)

# 바닥과 발판
static func _front(c: RoomCtx) -> void:
	var sk: TerrainSkin = _skin()
	var t: MeshPainter = c.layer(0.0)
	_ground(t, sk, c)
	_decks(t, sk, c)
	t.commit(c.host, 0, "ArtGround")

# 도크 문틀. 두꺼운 완충 막과 바닥의 고무 완충대.
static func _dock_frame(p: MeshPainter, x: float, w: float, y: float, gy: float) -> void:
	p.grain = _metal(0.10)
	p.rect_v(x - 22.0, y - 30.0, w + 44.0, 32.0, Color(0.074, 0.088, 0.083), Color(0.034, 0.041, 0.039))
	p.rect_h(x - 22.0, y, 24.0, gy - y, Color(0.070, 0.084, 0.079), Color(0.032, 0.039, 0.037))
	p.rect_h(x + w - 2.0, y, 24.0, gy - y, Color(0.054, 0.065, 0.061), Color(0.024, 0.029, 0.028))
	p.rect(x - 22.0, y - 30.0, w + 44.0, 1.6, STEEL.lightened(0.12))
	p.grain = 0.0
	for q in [x - 14.0, x + w + 2.0]:
		p.rect_v(float(q), gy - 46.0, 12.0, 40.0, Color(0.150, 0.146, 0.110), Color(0.060, 0.058, 0.046))

# 문에 꽁무니를 댄 트레일러. 열린 뒷문과 속이 원근으로 보인다.
static func _trailer(p: MeshPainter, r: Rect2, gy: float) -> void:
	var a: Rect2 = Rect2(r.position.x + 10.0, r.position.y + 16.0, r.size.x - 20.0, r.size.y - 34.0)
	var f: Rect2 = Rect2(a.position.x + 56.0, a.position.y + 44.0, a.size.x - 104.0, a.size.y - 84.0)
	p.rect(r.position.x, r.position.y, r.size.x, r.size.y, DARK)
	var side: Color = Color(0.170, 0.196, 0.184)
	p.quad(a.position, Vector2(a.end.x, a.position.y), Vector2(f.end.x, f.position.y), f.position, side.darkened(0.46), side.darkened(0.46), side.darkened(0.16), side.darkened(0.16))
	p.quad(a.position, f.position, Vector2(f.position.x, f.end.y), Vector2(a.position.x, a.end.y), side.darkened(0.34), side.lightened(0.04), side.darkened(0.12), side.darkened(0.50))
	p.quad(Vector2(f.end.x, f.position.y), Vector2(a.end.x, a.position.y), a.end, f.end, side.darkened(0.02), side.darkened(0.42), side.darkened(0.58), side.darkened(0.20))
	p.quad(Vector2(f.position.x, f.end.y), f.end, a.end, Vector2(a.position.x, a.end.y), Color(0.176, 0.162, 0.130), Color(0.166, 0.152, 0.122), Color(0.074, 0.068, 0.055), Color(0.084, 0.077, 0.062))
	p.rect_v(f.position.x, f.position.y, f.size.x, f.size.y, side.lightened(0.10), side.darkened(0.22))
	# 옆벽의 골
	for k in 6:
		var t: float = pow(float(k + 1) / 7.0, 0.72)
		for s in 2:
			var ax: float = a.position.x if s == 0 else a.end.x
			var fx: float = f.position.x if s == 0 else f.end.x
			var x: float = lerpf(ax, fx, t)
			p.rect(x, lerpf(a.position.y, f.position.y, t), 1.8, lerpf(a.end.y, f.end.y, t) - lerpf(a.position.y, f.position.y, t), Color(0, 0, 0, 0.22))
	# 안쪽에 남은 짐
	p.rect_v(f.position.x + 4.0, f.end.y - 62.0, 50.0, 66.0, Color(0.150, 0.136, 0.108), Color(0.090, 0.082, 0.066))
	p.rect_v(f.position.x + 46.0, f.end.y - 40.0, 40.0, 46.0, Color(0.136, 0.156, 0.147), Color(0.076, 0.088, 0.083))
	p.rect_v(a.position.x + 22.0, a.end.y - 92.0, 58.0, 82.0, Color(0.132, 0.120, 0.096), Color(0.066, 0.060, 0.049))
	p.rect(a.position.x + 22.0, a.end.y - 52.0, 58.0, 1.4, Color(0, 0, 0, 0.4))
	p.begin_light()
	p.glow(Vector2(f.get_center().x, f.position.y + 14.0), 78.0, 60.0, _a(FLUO, 0.46))
	p.rect(f.get_center().x - 22.0, f.position.y + 4.0, 44.0, 3.0, _a(FLUO, 0.85))
	p.end_light()
	# 활짝 열어 벽에 붙인 뒷문
	for e in [[r.position.x - 4.0, 1.0], [r.end.x - 12.0, -1.0]]:
		var x: float = float(e[0])
		p.rect_h(x, a.position.y, 16.0, a.size.y, Color(0.230, 0.258, 0.244), Color(0.110, 0.126, 0.118))
		p.rect(x + 6.0, a.position.y + 6.0, 2.4, a.size.y - 12.0, Color(0.050, 0.060, 0.056))
	# 도크 이음판
	p.rect_v(r.position.x + 4.0, gy - 20.0, r.size.x - 8.0, 20.0, STEEL.lightened(0.04), STEEL.darkened(0.42))

# ── 창고 2, 고단 랙 ───────────────────────────────────────
# 랙이 갈수록 높아지고 빈 칸이 늘어난다. 랙 사이 통로가 멀리까지 이어지고 그 끝에 등이 켜져 있다.
static func high_racks(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var holes: Array = [[652.0, 236.0, 104.0], [1684.0, 262.0, 104.0], [2872.0, 306.0, 104.0], [4070.0, 210.0, 104.0]]
	var powers: Array = [0.62, 0.40, 1.0, 0.30]
	var b: MeshPainter = c.layer(0.30)
	for i in holes.size():
		var h: Array = holes[i]
		var v: Vector2 = c.behind(0.30, float(h[0]), float(h[0]) + float(h[1]))
		_aisle(b, c.par(0.30, float(h[0]) + float(h[1]) * 0.5), float(h[1]) * 0.60, v, float(powers[i]), gy, rng)
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_roof(p, -260.0, c.w + 260.0)
	_siding(p, -260.0, c.w + 260.0, gy, holes)
	_rack(p, 176.0, 640.0, [322.0, 416.0, 508.0], gy, 116.0, 0.95, 0.02, rng)
	_rack(p, 900.0, 1672.0, [246.0, 338.0, 430.0, 516.0], gy, 132.0, 0.90, 0.06, rng)
	_rack(p, 1958.0, 2860.0, [190.0, 276.0, 362.0, 446.0, 526.0], gy, 124.0, 0.78, 0.10, rng)
	_rack(p, 3190.0, 4058.0, [176.0, 262.0, 350.0, 436.0, 522.0], gy, 140.0, 0.52, 0.12, rng)
	# 스태커 크레인. 통로 한가운데 선 기둥을 따라 운전실이 오르내린다.
	_stacker(p, 1814.0, 316.0, gy, rng)
	for e in [[420.0, "A", 0.02], [1286.0, "B", 0.04], [2410.0, "C", 0.0], [3640.0, "D", 0.0]]:
		p.rect_v(float(e[0]) - 24.0, 126.0, 48.0, 40.0, Color(0.150, 0.172, 0.161), Color(0.106, 0.123, 0.115))
		p.text(Vector2(float(e[0]), 129.0), str(e[1]), 32.0, Color(0.330, 0.366, 0.344), 0.5, 0.0, 1.2, 0.15)
	for e in [[330.0, 0.42], [1180.0, 0.70], [2220.0, 0.50], [3480.0, 0.80], [4330.0, 0.46]]:
		BackdropProps.pendant_lamp(p, float(e[0]), 96.0, 34.0, FLUO, STEEL, gy, float(e[1]), 1.5)
	p.commit(c.host, -12, "ArtWall")
	_front(c)

# 랙 사이 통로를 한 점 원근으로 본 모습. 끝으로 갈수록 등빛에 바랜다.
static func _aisle(p: MeshPainter, cx: float, hw: float, v: Vector2, power: float, gy: float, rng: RandomNumberGenerator) -> void:
	var vp: Vector2 = Vector2(cx, 432.0)
	var top: float = 96.0
	var bottom: float = 604.0
	p.rect_v(v.x, top, v.y, vp.y - top, Color(0.026, 0.033, 0.031), Color(0.070, 0.085, 0.079))
	p.rect_v(v.x, vp.y, v.y, bottom + 10.0 - vp.y, Color(0.150, 0.170, 0.158), Color(0.056, 0.066, 0.062))
	var steps: int = 9
	var levels: Array = [0.0, 0.22, 0.44, 0.66, 0.88]
	for k in range(steps - 1, -1, -1):
		var s0: float = 1.0 / (1.0 + 0.62 * k)
		var s1: float = 1.0 / (1.0 + 0.62 * (k + 1))
		var haze: float = float(k) / steps
		for side in [-1.0, 1.0]:
			var x0: float = vp.x + float(side) * hw * s0
			var x1: float = vp.x + float(side) * hw * s1
			# 짐의 옆면
			for l in levels.size() - 1:
				var ya: float = lerpf(bottom, top, float(levels[l]))
				var yb: float = lerpf(bottom, top, float(levels[l + 1]))
				var tall: float = rng.randf_range(0.45, 0.88)
				var yt: float = lerpf(ya, yb, tall)
				var col: Color = Color(0.112, 0.112, 0.094).darkened(rng.randf_range(0.0, 0.32)).lerp(Color(0.300, 0.332, 0.308), haze * 0.62)
				if rng.randf() < 0.16:
					col = Color(0.030, 0.036, 0.034).lerp(Color(0.240, 0.268, 0.250), haze * 0.6)
				p.quad(Vector2(x0, _toward(yt, vp.y, s0)), Vector2(x1, _toward(yt, vp.y, s1)), Vector2(x1, _toward(ya, vp.y, s1)), Vector2(x0, _toward(ya, vp.y, s0)), col.lightened(0.05), col.lightened(0.10), col.darkened(0.18), col.darkened(0.32))
			# 가로 빔이 소실점으로 모인다
			for l in range(1, levels.size()):
				var y: float = lerpf(bottom, top, float(levels[l]))
				var bc: Color = RACK.darkened(0.22).lerp(Color(0.300, 0.332, 0.308), haze * 0.55)
				p.quad(Vector2(x0, _toward(y, vp.y, s0) - 7.0 * s0), Vector2(x1, _toward(y, vp.y, s1) - 7.0 * s1), Vector2(x1, _toward(y, vp.y, s1)), Vector2(x0, _toward(y, vp.y, s0)), bc.lightened(0.10), bc.lightened(0.10), bc.darkened(0.30), bc.darkened(0.30))
			var uc: Color = RACK.darkened(0.44).lerp(Color(0.270, 0.300, 0.280), haze * 0.6)
			p.rect(x0 - 5.0 * s0, _toward(top, vp.y, s0), 10.0 * s0, (bottom - top) * s0, uc)
	var se: float = 1.0 / (1.0 + 0.62 * steps)
	p.rect_v(vp.x - hw * se, _toward(top, vp.y, se), hw * se * 2.0, (bottom - top) * se, Color(0.250, 0.278, 0.258), Color(0.190, 0.212, 0.197))
	# 통로 양옆은 앞줄 랙의 앞면이다. 화면이 움직이면 이쪽이 드러난다.
	_rack(p, v.x, vp.x - hw, [206.0, 312.0, 418.0, 512.0], gy, 126.0, 0.86, 0.16, rng)
	_rack(p, vp.x + hw, v.x + v.y, [206.0, 312.0, 418.0, 512.0], gy, 126.0, 0.86, 0.16, rng)
	p.begin_light()
	for k in steps:
		var s: float = 1.0 / (1.0 + 0.62 * (k + 0.5))
		p.rect(vp.x - 40.0 * s, _toward(top + 26.0, vp.y, s), 80.0 * s, 5.0 * s + 0.6, _a(FLUO, 0.80 * power))
	p.glow(Vector2(vp.x, vp.y - 26.0), hw * 1.05, 210.0, _a(FLUO, 0.50 * power), 1.3)
	p.glow(Vector2(vp.x, vp.y - 10.0), hw * 0.30, 46.0, _a(FLUO, 0.62 * power), 1.1)
	p.glow(Vector2(vp.x, vp.y + 40.0), hw * 0.5, 30.0, _a(FLUO, 0.34 * power), 1.2)
	p.end_light()

static func _toward(y: float, vy: float, s: float) -> float:
	return vy + (y - vy) * s

static func _stacker(p: MeshPainter, x: float, y: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal()
	for q in [x - 34.0, x + 20.0]:
		p.rect_h(float(q), 100.0, 14.0, gy - 112.0, Color(0.236, 0.222, 0.146), Color(0.092, 0.087, 0.059))
	p.rect_v(x - 62.0, gy - 26.0, 124.0, 20.0, STEEL.lightened(0.05), STEEL.darkened(0.46))
	for q in [x - 46.0, x + 46.0]:
		p.disc(Vector2(float(q), gy - 9.0), 9.0, STEEL.darkened(0.30))
	p.rect_v(x - 56.0, 98.0, 112.0, 14.0, STEEL.lightened(0.05), STEEL.darkened(0.46))
	# 운전실과 포크
	p.rect_v(x - 52.0, y, 104.0, 78.0, Color(0.220, 0.208, 0.138), Color(0.110, 0.104, 0.070))
	p.rect_v(x - 42.0, y + 10.0, 58.0, 36.0, Color(0.040, 0.050, 0.047), Color(0.070, 0.084, 0.078))
	p.grain = 0.0
	p.begin_light()
	p.rect_v(x - 42.0, y + 10.0, 58.0, 36.0, _a(FLUO, 0.46), _a(FLUO, 0.20))
	p.glow(Vector2(x - 13.0, y + 30.0), 96.0, 70.0, _a(FLUO, 0.22))
	p.end_light()
	p.oval(Vector2(x - 12.0, y + 46.0), 11.0, 12.0, Color(0.040, 0.048, 0.045))
	p.rect_v(x - 82.0, y + 78.0, 170.0, 8.0, STEEL.lightened(0.10), STEEL.darkened(0.42))
	_goods(p, x - 80.0, x - 10.0, y + 78.0, 50.0, 1.0, 0.0, rng)

# ── 창고 3, 출하장 ────────────────────────────────────────
# 높이가 다른 컨베이어 세 줄이 기울어 내려와 한 줄로 모이고 큰 롤업 게이트 앞에서 끝난다.
static func shipping(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	var g: Rect2 = Rect2(2262.0, 168.0, 612.0, gy - 168.0)
	var b: MeshPainter = c.layer(0.56, AIR, 0.10)
	var v: Vector2 = c.behind(0.56, g.position.x, g.end.x)
	b.sky(v.x, 150.0, v.y, 400.0, [[0.0, Color(0.034, 0.048, 0.054)], [0.70, Color(0.092, 0.112, 0.109)], [1.0, Color(0.150, 0.170, 0.156)]])
	var mid: float = c.par(0.56, g.get_center().x)
	b.grain = _conc(0.14)
	for e in [[-560.0, 330.0, 246.0], [-250.0, 210.0, 172.0], [-60.0, 300.0, 224.0], [230.0, 380.0, 190.0]]:
		var col: Color = Color(0.112, 0.132, 0.125)
		b.rect_v(mid + float(e[0]), 552.0 - float(e[2]), float(e[1]), float(e[2]), col, col.darkened(0.30))
		b.rect(mid + float(e[0]), 552.0 - float(e[2]), float(e[1]), 3.0, col.lightened(0.16))
	b.grain = 0.0
	b.rect_v(v.x, 550.0, v.y, 60.0, Color(0.142, 0.160, 0.149), Color(0.080, 0.092, 0.086))
	BackdropProps.window_lit(b, mid - 210.0, 412.0, 70.0, 18.0, FLUO, STEEL.darkened(0.4), 3, 1, 0.5)
	BackdropProps.street_lamp(b, mid - 330.0, 552.0, 178.0, 1.0, FLUO, Color(0.056, 0.067, 0.064), 0.9)
	BackdropProps.street_lamp(b, mid + 196.0, 552.0, 206.0, -1.0, FLUO, Color(0.056, 0.067, 0.064), 0.6)
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	_roof(p, -260.0, c.w + 260.0)
	_siding(p, -260.0, c.w + 260.0, gy, [[g.position.x, g.size.x, g.position.y]])
	# 게이트. 막이 삼분의 일쯤 내려와 있다.
	var y: float = g.position.y
	var stop: float = 306.0
	p.grain = _metal(0.12)
	while y < stop:
		p.rect_v(g.position.x, y, g.size.x, 9.0, STEEL.darkened(0.04), STEEL.darkened(0.30))
		p.rect_v(g.position.x, y + 9.0, g.size.x, 10.0, STEEL.darkened(0.34), STEEL.darkened(0.56))
		y += 19.0
	p.rect_v(g.position.x, stop, g.size.x, 15.0, STEEL.lightened(0.14), STEEL.darkened(0.40))
	p.rect_v(g.position.x - 34.0, g.position.y - 46.0, g.size.x + 68.0, 48.0, STEEL.lightened(0.02), STEEL.darkened(0.44))
	p.rect_h(g.position.x - 34.0, g.position.y, 36.0, gy - g.position.y, STEEL.lightened(0.02), STEEL.darkened(0.46))
	p.rect_h(g.end.x - 2.0, g.position.y, 36.0, gy - g.position.y, STEEL.darkened(0.08), STEEL.darkened(0.54))
	p.grain = 0.0
	for q in [g.position.x - 28.0, g.end.x + 6.0]:
		BackdropProps.hazard_band(p, float(q), gy - 132.0, 22.0, 112.0, Color(0.300, 0.270, 0.130), Color(0.052, 0.056, 0.050))
	BackdropProps.tube_lamp(p, 2352.0, 138.0, 170.0, FLUO, STEEL, gy, 1.0)
	BackdropProps.tube_lamp(p, 2640.0, 138.0, 150.0, FLUO, STEEL, gy, 0.55)
	# 컨베이어 세 줄
	_belt(p, Vector2(-260.0, 172.0), Vector2(1180.0, 172.0), 13.0, 0.44, 104.0, rng)
	_belt(p, Vector2(1180.0, 172.0), Vector2(1850.0, 340.0), 13.0, 0.26, 104.0, rng)
	_belt(p, Vector2(-260.0, 254.0), Vector2(1330.0, 254.0), 13.0, 0.50, 104.0, rng)
	_belt(p, Vector2(1330.0, 254.0), Vector2(1850.0, 352.0), 13.0, 0.26, 104.0, rng)
	_belt(p, Vector2(560.0, 340.0), Vector2(1430.0, 340.0), 13.0, 0.40, 104.0, rng)
	_belt(p, Vector2(1430.0, 340.0), Vector2(1850.0, 364.0), 13.0, 0.26, -9999.0, rng)
	_belt(p, Vector2(1840.0, 360.0), Vector2(2330.0, 360.0), 21.0, 0.66, 104.0, rng)
	# 검수대와 계근 표시반
	_booth(p, 1986.0, gy, rng)
	_rack(p, 40.0, 470.0, [424.0, 512.0], gy, 122.0, 0.92, 0.05, rng)
	p.grain = _conc(0.24)
	p.text(Vector2(254.0, 276.0), "출하 구역", 30.0, Color(0.250, 0.282, 0.265), 0.5, 1.0, 1.2, 0.45)
	p.text(Vector2(254.0, 317.0), "검수 대기", 20.0, Color(0.240, 0.270, 0.254), 0.5, 1.0, 0.8, 0.4)
	p.grain = 0.0
	for e in [[860.0, 0.62], [1560.0, 0.50]]:
		BackdropProps.pendant_lamp(p, float(e[0]), 96.0, 300.0, FLUO, STEEL, gy, float(e[1]), 1.3)
	p.commit(c.host, -12, "ArtWall")
	_front(c)

# 출하 검수실. 창 너머가 밝고 그 옆에 계근 숫자판이 있다.
static func _booth(p: MeshPainter, x: float, gy: float, rng: RandomNumberGenerator) -> void:
	p.grain = _metal(0.12)
	p.rect_v(x, 424.0, 216.0, gy - 424.0, STEEL.darkened(0.10), STEEL.darkened(0.46))
	p.rect_v(x - 8.0, 414.0, 232.0, 12.0, STEEL.lightened(0.12), STEEL.darkened(0.30))
	p.grain = 0.0
	BackdropProps.window_lit(p, x + 18.0, 446.0, 112.0, 54.0, FLUO.darkened(0.42), STEEL.darkened(0.3), 2, 1, 0.38)
	p.rect_v(x + 146.0, 446.0, 54.0, 30.0, Color(0.026, 0.032, 0.030), Color(0.042, 0.050, 0.047))
	p.begin_light()
	for k in 4:
		p.rect(x + 152.0 + k * 11.0, 454.0, 7.0, 14.0, _a(FLUO, 0.30 + 0.10 * float(rng.randi_range(0, 2))))
	p.end_light()
	p.rect(x + 146.0, 500.0, 54.0, gy - 500.0, Color(0, 0, 0, 0.26))
