class_name Training
extends RefCounted

# 훈련장. 격납고 안에 합판으로 세운 모의 시가지. 새 플레이어가 맨 처음 움직여 보는 곳이다.
# 색은 막1의 남색 그늘에 합판의 마른 갈색을 얹는다. 합판은 이 방에만 있다.
# 합판 한 장은 가로 38, 세로 76 이다(사람 키 56 을 1.8 m 로 볼 때 실제 규격과 같다).
# 위쪽 관찰실의 창으로 누군가 내려다본다. 창 하나에만 VEIL 의 눈빛이 비친다.

const LAMP: Color = Color(0.86, 0.91, 1.0)
const AIR: Color = Color(0.070, 0.090, 0.125)
const STEEL: Color = Color(0.180, 0.204, 0.240)
const WALL: Color = Color(0.112, 0.130, 0.160)
const PLY: Color = Color(0.215, 0.178, 0.132)
const VEIL: Color = Color(0.40, 0.86, 1.0)
const SHEET: Vector2 = Vector2(38.0, 76.0)
const PIPE_Y: float = 250.0   # 등과 조작 표지를 매다는 관

static func build(host: Node2D, world: Vector2, gy: float, platforms: Array) -> void:
	var c: RoomCtx = RoomCtx.make(host, {"platforms": platforms, "player_start": Vector2(160.0, 540.0)}, world, gy, "HORIZONTAL")
	c.rid = "training"
	c.seg = 0
	RoomPages.arrive("tutorial", 0)
	if BakedRoom.build(c):      # 3D 로 지어 구운 그림. 스위치가 꺼져 있으면 늘 거짓이라 아래의 그림이 나온다
		return
	c.rng.seed = 5150
	_hall(c)

static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)

static func _metal(a: float = 0.15) -> float:
	return MeshPainter.grain_of(MeshPainter.GRAIN_METAL, a)

static func _hall(c: RoomCtx) -> void:
	var rng: RandomNumberGenerator = c.rng
	var gy: float = c.gy
	# 관찰실 창. 뒤 층이 비쳐 보인다.
	var wins: Array = [[330.0, 800.0, 98.0, 222.0], [1660.0, 2130.0, 98.0, 222.0], [2740.0, 3110.0, 98.0, 222.0]]
	var b: MeshPainter = c.layer(0.22, AIR, 0.10)
	for i in wins.size():
		_booth(b, c, float(wins[i][0]), float(wins[i][1]), i == 1, rng)
	b.commit(c.host, -20, "ArtFar")

	var p: MeshPainter = c.layer(0.0)
	# 천장의 어둠과 큰 트러스
	p.rect_v(-260.0, -420.0, c.w + 520.0, 470.0, Color(0.018, 0.023, 0.032), Color(0.040, 0.049, 0.064))
	p.grain = _metal()
	BackdropProps.truss_h(p, -260.0, -96.0, c.w + 520.0, 74.0, 118.0, 6.0, STEEL.darkened(0.42))
	p.rect_v(-260.0, -20.0, c.w + 520.0, 16.0, STEEL.darkened(0.18), STEEL.darkened(0.58))
	p.grain = _metal(0.10)
	Sealed._wall(p, -260.0, c.w + 260.0, -4.0, gy, wins, WALL, rng)
	p.grain = 0.0
	for e in wins:
		_window(p, float(e[0]), float(e[2]), float(e[1]) - float(e[0]), float(e[3]) - float(e[2]))
	# 창 하나에 비친 눈. 정면으로 이쪽을 본다.
	_eye(p, Vector2(1895.0, 158.0))
	# 벽을 따라가는 굵은 관과 전선 받침
	BackdropProps.tube_h(p, -260.0, PIPE_Y, c.w + 520.0, 8.0, STEEL.darkened(0.24))
	BackdropProps.cable_tray(p, 840.0, 30.0, 780.0, STEEL.darkened(0.28), rng, 4)
	BackdropProps.cable_tray(p, 2170.0, 30.0, 540.0, STEEL.darkened(0.28), rng, 3)
	p.commit(c.host, -13, "ArtWall")

	var q: MeshPainter = c.layer(0.0)
	# 1 이동: 장비 벽과 출발선
	MachineProps.lockers(q, 28.0, gy, 3, STEEL.darkened(0.10), rng)
	_ply_wall(q, 236.0, gy, 9, 2, [[2, "door"], [6, "window"]], rng)
	_number(q, "1", Vector2(262.0, gy - 142.0))
	# 2 점프: 비계. 발판마다 받침대가 있어 어디를 밟는지 알 수 있다.
	_ply_wall(q, 760.0, gy, 5, 2, [[2, "window"]], rng)
	_number(q, "2", Vector2(786.0, gy - 142.0))
	for e in c.platforms():
		var d: Dictionary = e
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		_scaffold(q, pos.x, pos.y, float(d.get("w", 160.0)), gy)
	# 3 사격: 천장 레일에 매달린 종이 표적과 총알받이 모래주머니
	_ply_wall(q, 1690.0, gy, 10, 2, [[7, "window"]], rng)
	_number(q, "3", Vector2(1716.0, gy - 142.0))
	q.grain = _metal()
	q.rect_v(1852.0, 288.0, 270.0, 7.0, STEEL.darkened(0.05), STEEL.darkened(0.50))
	q.grain = 0.0
	for e in [[1886.0, 0.86, 0], [1976.0, 1.0, 1], [2070.0, 0.78, 2]]:
		_paper_target(q, float(e[0]), 295.0, float(e[1]), int(e[2]), rng)
	_sandbags(q, 1958.0, gy, 5, 3, rng)
	# 4 레벨업: 모의 거리. 창 너머가 비어 있다.
	_ply_wall(q, 2196.0, gy, 12, 3, [[1, "window"], [4, "door"], [8, "window"], [10, "window"]], rng)
	_number(q, "4", Vector2(2222.0, gy - 218.0))
	# 5 폭발물: 강판을 세운 폭파 칸. 그을음과 움푹 팬 자국이 있다.
	_blast_bay(q, 2716.0, gy, 340.0, rng)
	_number(q, "5", Vector2(2742.0, gy - 160.0))
	# 6 대시
	_ply_wall(q, 3110.0, gy, 6, 2, [[4, "window"]], rng)
	_number(q, "6", Vector2(3136.0, gy - 142.0))
	_sandbags(q, 3470.0, gy, 4, 2, rng)
	# 등. 할 일이 있는 자리마다 하나씩 켜 눈이 다음 칸으로 간다.
	for e in [[420.0, 0.85], [1290.0, 0.80], [1850.0, 1.0], [2430.0, 0.95], [2880.0, 1.0], [3290.0, 0.85]]:
		BackdropProps.pendant_lamp(q, float(e[0]), PIPE_Y + 6.0, 26.0, LAMP, STEEL.darkened(0.10), gy, float(e[1]), 380.0)
	q.commit(c.host, -12, "ArtProps")

	# 바닥. 합판 칸마다 테이프를 붙여 구역을 나눴다.
	var sk: TerrainSkin = TerrainSkin.of(Color(0.300, 0.330, 0.372), Color(0.138, 0.156, 0.184), Color(0.86, 0.93, 1.0), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.20))
	var t: MeshPainter = c.layer(0.0)
	Cooling._ground(t, sk, c, 1.0, 0)
	for x in [700.0, 1650.0, 2168.0, 2690.0, 3080.0, 3420.0]:
		t.quad(Vector2(float(x), gy + 3.0), Vector2(float(x) + 9.0, gy + 3.0), Vector2(float(x) - 3.0, gy + 33.0), Vector2(float(x) - 12.0, gy + 33.0), Color(0.66, 0.52, 0.24), Color(0.66, 0.52, 0.24), Color(0.44, 0.34, 0.16), Color(0.44, 0.34, 0.16))
	for e in c.platforms():
		var d2: Dictionary = e
		var at: Vector2 = d2.get("pos", Vector2.ZERO)
		sk.deck(t, at.x, at.y, float(d2.get("w", 160.0)), false)
	t.commit(c.host, 0, "ArtGround")

# 관찰실 안쪽. 이어진 책상 하나와 같은 높이의 화면들, 열린 문으로 새는 복도 불빛.
# 높이가 제각각인 물건을 늘어놓으면 밤 도시로 보이므로 윗선을 맞춘다.
static func _booth(b: MeshPainter, c: RoomCtx, x0: float, x1: float, watched: bool, rng: RandomNumberGenerator) -> void:
	var v: Vector2 = c.behind(0.22, x0, x1)
	var mid: float = c.par(0.22, (x0 + x1) * 0.5)
	var wall: Color = Color(0.092, 0.112, 0.146)
	b.rect_v(v.x, 82.0, v.y, 156.0, wall.lightened(0.03), wall.darkened(0.16))
	b.rect_v(v.x, 82.0, v.y, 14.0, Color(0.030, 0.038, 0.052), Color(0.052, 0.064, 0.086))
	b.rect(v.x, 144.0, v.y, 1.5, Color(0, 0, 0, 0.35))
	# 복도로 열린 문
	var dx: float = mid + (150.0 if watched else -170.0)
	b.rect_v(dx - 21.0, 114.0, 42.0, 124.0, Color(0.040, 0.050, 0.068), Color(0.034, 0.043, 0.058))
	b.rect_v(dx - 17.0, 118.0, 34.0, 120.0, Color(0.250, 0.286, 0.340), Color(0.176, 0.204, 0.250))
	b.begin_light()
	b.glow(Vector2(dx, 172.0), 92.0, 74.0, _a(LAMP, 0.22), 1.4)
	b.end_light()
	# 천장등
	for k in 2:
		var lx: float = mid - 150.0 + 210.0 * float(k)
		b.begin_light()
		b.rect(lx, 96.0, 96.0, 3.0, _a(LAMP, 0.42 if not watched else 0.14))
		b.glow(Vector2(lx + 48.0, 104.0), 130.0, 34.0, _a(LAMP, 0.20 if not watched else 0.07), 1.3)
		b.end_light()
	# 책상과 화면
	b.rect_v(v.x, 198.0, v.y, 5.0, Color(0.120, 0.142, 0.178), Color(0.070, 0.085, 0.110))
	b.rect_v(v.x, 203.0, v.y, 40.0, Color(0.040, 0.050, 0.068), Color(0.028, 0.036, 0.050))
	for k in 4:
		var x: float = mid - 236.0 + 74.0 * float(k)
		if absf(x + 22.0 - dx) < 46.0:
			continue
		b.rect(x + 19.0, 190.0, 6.0, 9.0, Color(0.026, 0.033, 0.045))
		b.rect_v(x, 164.0, 44.0, 27.0, Color(0.030, 0.038, 0.052), Color(0.024, 0.031, 0.043))
		b.begin_light(MeshPainter.FAULTY if k == 2 else MeshPainter.STEADY, 0.7)
		b.rect_v(x + 3.0, 167.0, 38.0, 21.0, _a(VEIL, 0.11), _a(VEIL, 0.05))
		b.glow(Vector2(x + 22.0, 198.0), 40.0, 10.0, _a(VEIL, 0.16), 1.3)
		b.end_light()
	rng.randf()

static func _window(p: MeshPainter, x: float, y: float, w: float, h: float) -> void:
	Sealed._frame(p, x, y, w, h)
	p.grain = _metal()
	for k in [0.31, 0.68]:
		p.rect_h(x + w * float(k), y, 7.0, h, STEEL.darkened(0.10), STEEL.darkened(0.52))
	# 아래로 기운 유리에 비친 격납고 불빛
	p.grain = 0.0
	p.begin_light()
	for k in [0.06, 0.38, 0.74]:
		var gx: float = x + w * float(k)
		p.quad(Vector2(gx + 40.0, y), Vector2(gx + 62.0, y), Vector2(gx + 16.0, y + h), Vector2(gx - 8.0, y + h), _a(LAMP, 0.045), _a(LAMP, 0.045), _a(LAMP, 0.0), _a(LAMP, 0.0))
	p.end_light()

# 유리에 비친 VEIL 의 눈. 크기만큼 조용하게 그린다.
static func _eye(p: MeshPainter, at: Vector2) -> void:
	p.begin_light(MeshPainter.PULSE, 0.35)
	p.ring(at, 25.0, 27.0, _a(VEIL, 0.50), 40, 1.2)
	p.ring(at, 12.0, 15.5, _a(VEIL, 0.72), 32, 1.2)
	p.disc(at, 4.2, _a(VEIL.lightened(0.4), 0.95))
	p.glow(at, 92.0, 62.0, _a(VEIL, 0.26), 1.5)
	p.line(at + Vector2(-66.0, 0.0), at + Vector2(-33.0, 0.0), 1.4, _a(VEIL, 0.0), _a(VEIL, 0.55))
	p.line(at + Vector2(33.0, 0.0), at + Vector2(66.0, 0.0), 1.4, _a(VEIL, 0.55), _a(VEIL, 0.0))
	p.end_light()

# 합판 벽. holes = [[몇 번째 장, "door" 또는 "window"], ...]. 뒤에 각목을 대고 모래주머니로 눌러 세웠다.
static func _ply_wall(p: MeshPainter, x: float, gy: float, sheets: int, rows: int, holes: Array, rng: RandomNumberGenerator) -> void:
	var w: float = SHEET.x * float(sheets)
	var top: float = gy - SHEET.y * float(rows)
	# 뒤에서 받치는 각목
	for side in [-1.0, 1.0]:
		var ex: float = x if float(side) < 0.0 else x + w
		p.line(Vector2(ex, top + 26.0), Vector2(ex + 40.0 * float(side), gy), 5.0, PLY.darkened(0.58), PLY.darkened(0.70))
	p.rect(x + 7.0, top + 8.0, w, gy - top - 8.0, Color(0, 0, 0, 0.34))
	for r in rows:
		for k in sheets:
			var sx: float = x + SHEET.x * float(k)
			var sy: float = top + SHEET.y * float(r)
			var tone: float = rng.randf_range(-0.13, 0.10)
			var col: Color = PLY.lightened(tone) if tone > 0.0 else PLY.darkened(-tone)
			var fall: float = 0.10 + 0.20 * float(r) / float(maxi(1, rows - 1))
			p.grain = _metal(0.30)
			p.rect_v(sx, sy, SHEET.x, SHEET.y, col.darkened(fall * 0.5), col.darkened(fall))
			p.grain = 0.0
			p.rect(sx + SHEET.x - 1.2, sy, 1.2, SHEET.y, Color(0, 0, 0, 0.44))
			p.rect(sx, sy + SHEET.y - 1.4, SHEET.x, 1.4, Color(0, 0, 0, 0.40))
			for e in [Vector2(4.0, 5.0), Vector2(SHEET.x - 6.0, 5.0), Vector2(4.0, SHEET.y - 7.0), Vector2(SHEET.x - 6.0, SHEET.y - 7.0)]:
				var s: Vector2 = e
				p.rect(sx + s.x, sy + s.y, 1.6, 1.6, Color(0, 0, 0, 0.55))
	# 위 가장자리의 각목. 밟는 선으로 보이지 않게 어둡게 둔다.
	p.rect_v(x - 3.0, top - 5.0, w + 6.0, 6.0, PLY.darkened(0.22), PLY.darkened(0.56))
	for e in holes:
		var hx: float = x + SHEET.x * float(e[0])
		var y0: float = gy - 70.0
		var y1: float = gy
		var hw: float = 34.0
		if str(e[1]) == "window":
			y0 = gy - 70.0
			y1 = gy - 40.0
			hw = 44.0
		p.rect_v(hx - 4.0, y0 - 4.0, hw + 8.0, y1 - y0 + (4.0 if y1 >= gy else 8.0), PLY.darkened(0.08), PLY.darkened(0.44))
		p.rect_v(hx, y0, hw, y1 - y0, Color(0.010, 0.013, 0.018), Color(0.026, 0.031, 0.040))
	# 탄흔
	for k in rng.randi_range(5, 9) + sheets:
		var bx: float = x + rng.randf_range(8.0, w - 8.0)
		var by: float = gy - rng.randf_range(16.0, SHEET.y * float(rows) - 14.0)
		p.disc(Vector2(bx, by), 2.6, _a(PLY.lightened(0.24), 0.8))
		p.disc(Vector2(bx, by), 1.5, Color(0.012, 0.012, 0.014))

# 스프레이로 뿌린 번호
static func _number(p: MeshPainter, body: String, at: Vector2) -> void:
	p.text(at, body, 62.0, Color(0.74, 0.70, 0.60, 0.52), 0.0, 0.0, 1.6, 0.42)

static func _scaffold(p: MeshPainter, cx: float, cy: float, w: float, gy: float) -> void:
	var x: float = cx - w * 0.5
	var col: Color = STEEL.darkened(0.30)
	p.grain = _metal()
	for k in [0.09, 0.91]:
		p.rect_h(x + w * float(k) - 3.0, cy + 10.0, 6.0, gy - cy - 10.0, col.lightened(0.12), col.darkened(0.45))
	var y: float = cy + 30.0
	var n: int = 0
	while y < gy - 34.0:
		var y1: float = minf(y + 86.0, gy - 8.0)
		var a: float = 0.09 if n % 2 == 0 else 0.91
		p.line(Vector2(x + w * a, y), Vector2(x + w * (1.0 - a), y1), 3.0, col.darkened(0.12))
		p.rect(x + w * 0.09, y1, w * 0.82, 3.0, col.darkened(0.05))
		y = y1 + 3.0
		n += 1
	p.grain = 0.0

# 레일에 매달린 종이 표적. 동심원만 그려 사람으로 보이지 않게 한다.
static func _paper_target(p: MeshPainter, x: float, y: float, s: float, key: int, rng: RandomNumberGenerator) -> void:
	p.rect(x - 1.0, y, 2.0, 16.0 * s, STEEL.darkened(0.40))
	var w: float = 46.0 * s
	var h: float = 62.0 * s
	var ty: float = y + 16.0 * s
	p.rect(x - w * 0.5 + 3.0, ty + 4.0, w, h, Color(0, 0, 0, 0.35))
	p.rect_v(x - w * 0.5, ty, w, h, Color(0.44, 0.43, 0.39), Color(0.33, 0.32, 0.30))
	var c: Vector2 = Vector2(x, ty + h * 0.52)
	for r in [19.0, 13.0, 7.0]:
		p.ring(c, float(r) * s - 1.4, float(r) * s, Color(0.12, 0.13, 0.15, 0.85), 26, 0.5)
	p.disc(c, 3.0 * s, Color(0.56, 0.17, 0.13))
	for k in 3 + key * 2:
		p.disc(c + Vector2(rng.randf_range(-15.0, 15.0), rng.randf_range(-17.0, 17.0)) * s, 1.7, Color(0.030, 0.034, 0.042))

static func _sandbags(p: MeshPainter, x: float, gy: float, n: int, rows: int, rng: RandomNumberGenerator) -> void:
	for r in rows:
		var m: int = n - r
		for k in m:
			var bx: float = x + (float(k) + float(r) * 0.5) * 25.0 + rng.randf_range(-1.5, 1.5)
			var by: float = gy - 10.0 * float(r) - 10.0
			var t: float = rng.randf_range(0.42, 0.58)
			p.oval(Vector2(bx + 12.0, by + 5.0), 14.0, 6.4, Color(0.27, 0.24, 0.18).darkened(t))
			p.oval(Vector2(bx + 11.0, by + 3.4), 11.0, 3.4, Color(0.27, 0.24, 0.18).darkened(t - 0.16))

# 폭파 칸. 두꺼운 강판을 비스듬히 세우고 바닥에 그을음이 앉았다.
static func _blast_bay(p: MeshPainter, x: float, gy: float, w: float, rng: RandomNumberGenerator) -> void:
	var steel: Color = Color(0.165, 0.180, 0.205)
	var h: float = 178.0
	p.rect(x + 6.0, gy - h + 8.0, w, h - 8.0, Color(0, 0, 0, 0.36))
	p.grain = _metal(0.20)
	var px: float = x
	for pw in [96.0, 128.0, 116.0]:
		p.rect_v(px, gy - h, float(pw), h, steel.lightened(rng.randf_range(0.02, 0.08)), steel.darkened(0.34))
		p.rect(px, gy - h, float(pw), 2.0, steel.lightened(0.14))
		p.rect(px + float(pw) - 2.0, gy - h, 2.0, h, Color(0, 0, 0, 0.5))
		for by in [gy - h + 12.0, gy - h * 0.5, gy - 14.0]:
			p.disc(Vector2(px + 8.0, float(by)), 2.0, steel.lightened(0.20))
			p.disc(Vector2(px + float(pw) - 10.0, float(by)), 2.0, steel.lightened(0.20))
		px += float(pw)
	p.grain = 0.0
	for e in [[0.30, 0.42, 58.0], [0.66, 0.30, 74.0], [0.86, 0.62, 40.0]]:
		var at: Vector2 = Vector2(x + w * float(e[0]), gy - h * float(e[1]))
		p.glow(at, float(e[2]) * 1.5, float(e[2]), Color(0.010, 0.010, 0.012, 0.86), 1.2)
		p.oval(at, 11.0, 8.0, steel.darkened(0.62))
		p.oval(at + Vector2(-1.5, -2.0), 9.0, 5.0, steel.lightened(0.05))
	BackdropProps.hazard_band(p, x, gy - h - 14.0, w, 12.0, Color(0.40, 0.31, 0.13), Color(0.050, 0.050, 0.052), 15.0)
	p.glow(Vector2(x + w * 0.5, gy), w * 0.62, 13.0, Color(0.0, 0.0, 0.0, 0.65), 1.1)
