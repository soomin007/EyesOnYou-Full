extends "res://tools/bake/parts/Common.gd"

# 훈련장의 부품. 격납고 안에 합판으로 세운 모의 시가지에 쓴다.
#     var dr: RefCounted = Drill.new(kit)
#     dr.ply_wall(236.0, 600.0, -190.0, 9, 2, [[2, "door"], [6, "window"]])
#
# 합판 한 장은 가로 38, 세로 76 이다(1.2 x 2.4 m). 합판 벽은 뒤의 각목 뼈대에 못으로 박혀 있고, 비스듬한 버팀목이 모래주머니에 눌려 선다.

const PLY: Color = Color(0.215, 0.178, 0.132)          # 합판의 마른 갈색. 이 방에만 있는 색이다
const SACK: Color = Color(0.128, 0.112, 0.084)         # 모래주머니
const SHEET: Vector2 = Vector2(38.0, 76.0)

# 합판 벽. x0 은 왼쪽 끝, y 는 바닥, z 는 합판의 앞면이고, cols 장씩 rows 줄을 쌓는다. 문과 창은 정말로 뚫려 있어 뒤가 보인다.
# holes: [[몇 번째 장, "door" 또는 "window"], ...]. 문은 34 x 70, 창은 44 x 30(바닥에서 40 위)이다. 크기를 따로 정하려면 Rect2(왼쪽 끝에서 잰 x, 바닥에서 잰 높이, 너비, 키)로 적는다.
# o: tint, shots(탄흔의 수. 없으면 폭에 맞춘다), prop(뒤 버팀목이 나오는 거리 44. 0 이면 세우지 않는다), seed
func ply_wall(x0: float, y: float, z: float, cols: int, rows: int, holes: Array = [], o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x0, y, float(o.get("seed", 3))))
	var tint: Color = o.get("tint", PLY)
	var w: float = SHEET.x * float(cols)
	var top: float = y - SHEET.y * float(rows)
	var gaps: Array = []
	for e in holes:
		if e is Rect2:      # 벽의 왼쪽 끝과 바닥에서 잰 네모
			var own: Rect2 = e
			gaps.append(Rect2(x0 + own.position.x, y - own.end.y, own.size.x, own.size.y))
			continue
		var hx: float = x0 + SHEET.x * float(e[0])
		gaps.append(Rect2(hx, y - 70.0, 44.0, 30.0) if str(e[1]) == "window" else Rect2(hx, y - 70.0, 34.0, 70.0))
	var batten: Color = tint * 0.52
	for r in rows:
		for c in cols:      # 장마다 결과 색이 다르고, 붙인 높이도 조금씩 어긋난다
			var sx: float = x0 + SHEET.x * float(c)
			var sy: float = top + SHEET.y * float(r)
			var tone: float = d.randf_range(0.82, 1.10)
			wall_with(sx + 0.35, sx + SHEET.x - 0.35, sy + 0.4, sy + SHEET.y - 0.4, z - d.randf_range(0.0, 0.5), Kit.M.BOARD, {"tint": tint * tone, "wear": 0.35, "r": 0.3, "seed": d.randi() & 1023, "b": Vector4(0.0, 0.25, 0.10, 0.08 + 0.10 * float(r)), "takes": true}, gaps, 1.3)
			for e in [Vector2(3.0, 4.0), Vector2(SHEET.x - 3.0, 4.0), Vector2(3.0, SHEET.y - 4.0), Vector2(SHEET.x - 3.0, SHEET.y - 4.0)]:
				var q := Vector2(sx, sy) + Vector2(e)
				if not _in(gaps, q, 2.0):
					disc(Vector3(q.x, q.y, z + 0.1), 0.95, 0.4, Kit.M.STEEL, {"tint": Parts.BARE * 0.30, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	# 뒤의 뼈대. 이음매마다 기둥이 서고, 문과 창 자리에서는 끊긴다
	for c in cols + 1:
		var px: float = clampf(x0 + SHEET.x * float(c), x0 + 1.6, x0 + w - 1.6)
		var from: float = top
		for e in gaps:
			var g: Rect2 = e
			if g.position.x < px and g.end.x > px:
				bar(Vector3(px, from, z - 4.4), Vector3(px, g.position.y, z - 4.4), 1.5, 3.0, batten, Kit.M.BOARD)
				from = g.end.y
		if from < y - 1.0:
			bar(Vector3(px, from, z - 4.4), Vector3(px, y, z - 4.4), 1.5, 3.0, batten, Kit.M.BOARD)
	bar(Vector3(x0 - 1.0, top - 1.2, z - 3.0), Vector3(x0 + w + 1.0, top - 1.2, z - 3.0), 1.6, 3.6, batten * 0.6, Kit.M.BOARD, {"b": Vector4(0.0, 0.4, 0.3, 0.5)})      # 맨 위의 각목. 밟는 선으로 보이지 않게 어둡다
	for e in gaps:      # 문틀과 창틀
		var g: Rect2 = e
		for s in [g.position.x - 1.4, g.end.x + 1.4]:
			bar(Vector3(float(s), g.position.y - 2.8, z + 1.0), Vector3(float(s), g.end.y + (0.0 if g.end.y > y - 1.0 else 2.8), z + 1.0), 1.5, 1.3, tint * 0.72, Kit.M.BOARD)
		bar(Vector3(g.position.x, g.position.y - 1.4, z + 1.0), Vector3(g.end.x, g.position.y - 1.4, z + 1.0), 1.5, 1.3, tint * 0.72, Kit.M.BOARD)
		if g.end.y < y - 1.0:
			bar(Vector3(g.position.x, g.end.y + 1.4, z + 1.0), Vector3(g.end.x, g.end.y + 1.4, z + 1.0), 1.5, 1.3, tint * 0.60, Kit.M.BOARD)
	var out: float = float(o.get("prop", 44.0))
	if out > 0.0:      # 뒤에서 버티는 각목과 그 발을 누르는 모래주머니. 벽의 양 끝에서 비어져 나와 보인다
		for s in [-1.0, 1.0]:
			var ex: float = x0 + (w if float(s) > 0.0 else 0.0)
			bar(Vector3(ex - 3.0 * float(s), top + 22.0, z - 7.0), Vector3(ex + out * float(s), y - 1.0, z - 26.0), 1.6, 2.8, batten * 0.8, Kit.M.BOARD)
			bar(Vector3(ex - 3.0 * float(s), y - 3.0, z - 7.0), Vector3(ex + out * float(s), y - 2.0, z - 26.0), 1.6, 2.8, batten * 0.7, Kit.M.BOARD)
			sandbags(ex + (out - 8.0) * float(s) - 13.0, y, z - 24.0, 1, 1, {"deep": 1})
	var shots: int = int(o.get("shots", cols + d.randi_range(5, 9)))
	for i in shots:
		var q := Vector2(x0 + d.randf_range(8.0, w - 8.0), y - d.randf_range(16.0, SHEET.y * float(rows) - 14.0))
		if not _in(gaps, q, 6.0):
			disc(Vector3(q.x, q.y, z + 0.05), d.randf_range(1.7, 2.6), 0.32, Kit.M.PLAIN, {"tint": tint * 1.25, "takes": false})      # 찢겨 나온 속살
			disc(Vector3(q.x, q.y, z + 0.2), 1.25, 0.4, Kit.M.PLAIN, HOLE)
	settle(was)

func _in(gaps: Array, q: Vector2, pad: float) -> bool:
	for e in gaps:
		var g: Rect2 = e
		if g.grow(pad).has_point(q):
			return true
	return false

# 모래주머니 더미. x 는 왼쪽 끝, y 는 바닥, z 는 앞줄의 가운데다. 한 줄 올라갈 때마다 하나씩 줄고 반 칸씩 어긋난다. 자루 하나는 28 x 13 이다.
# o: deep(앞뒤로 놓은 줄의 수 2), tint
func sandbags(x: float, y: float, z: float, n: int, rows: int, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x, y, z))
	var tint: Color = o.get("tint", SACK)
	for t in int(o.get("deep", 2)):
		for r in rows:
			for i in n - r:
				if r == rows - 1 and rows > 2 and d.randf() < 0.34:      # 맨 윗줄은 군데군데 빠졌다
					continue
				var c := Vector3(x + 13.0 + (float(i) + float(r) * 0.5 + (0.5 if t % 2 == 1 else 0.0)) * 23.0 + d.randf_range(-3.0, 3.0), y - 6.0 - 9.8 * float(r) + d.randf_range(-0.9, 0.9), z - 14.0 * float(t) + d.randf_range(-2.6, 2.6))
				var turn := Vector3(d.randf_range(-7.0, 7.0), d.randf_range(-16.0, 16.0), d.randf_range(-7.5, 7.5))
				var cloth: Color = tint * d.randf_range(0.62, 1.12)
				var fat: float = d.randf_range(0.92, 1.08)
				k.put(Kit.S.BALL, c, Vector3(14.6 * fat, 7.3 / fat, 9.8), Kit.M.TARP, {"rot": turn, "tint": cloth, "seed": d.randi() & 1023})
				k.put(Kit.S.BOX, c + Vector3(0.0, 1.5, 0.0), Vector3(10.2, 4.4, 7.4), Kit.M.TARP, {"rot": turn, "tint": cloth, "r": 4.2, "seed": d.randi() & 1023})      # 밑은 눌려 평평하다
				if t == 0:      # 묶은 주둥이
					var s: float = 1.0 if d.randf() > 0.5 else -1.0
					k.put(Kit.S.BOX, c + Vector3(13.6 * s, d.randf_range(-1.6, 1.0), 3.0), Vector3(3.0, 1.9, 3.4), Kit.M.TARP, {"rot": Vector3(0.0, 0.0, d.randf_range(-34.0, 34.0)), "tint": tint * 0.60, "r": 1.2})
	settle(was)

# 표적을 매다는 레일. 천장이나 보(top)에서 내려온 봉 두 줄에 달려 있다. y 는 레일의 가운데다.
func target_rail(x0: float, x1: float, y: float, z: float, top: float) -> void:
	var was: int = k._p.size()
	k.bar(Kit.S.CHANNEL, Vector3(x0, y, z), Vector3(x1, y, z), 3.6, 4.6, Kit.M.PAINT, {"tint": DARK, "wear": 0.6, "a": Vector4(1.0, 0.0, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	for e in [0.10, 0.88]:
		var hx: float = lerpf(x0, x1, float(e))
		post(hx, top, y - 3.0, z, 1.2, DARK)
		p.plate(Vector3(hx - 4.0, y - 5.0, z - 5.0), Vector3(hx + 4.0, y - 2.6, z + 5.0), DARK, 0.5, 1.0)
	settle(was)

# 레일에 매달린 종이 표적. 동심원만 있어 사람으로 보이지 않는다. y 는 레일의 가운데, s 는 크기(1 이면 46 x 62)다.
# o: shots(뚫린 자리의 수 5), turn(돌아간 각도), tint
func paper_target(x: float, y: float, z: float, s: float = 1.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x, y, z))
	var turn: float = float(o.get("turn", d.randf_range(-9.0, 9.0)))
	var q := Quaternion(Vector3.UP, deg_to_rad(turn))
	var paper: Color = o.get("tint", Color(0.300, 0.290, 0.262))
	var half := Vector2(23.0, 31.0) * s
	var hung: float = y + 18.0 * s
	k.block(Vector3(x - 4.0, y - 2.0, z - 3.4), Vector3(x + 4.0, y + 5.0, z + 3.4), Kit.M.PAINT, {"tint": DARK, "wear": 0.5})
	post(x, y + 4.0, hung + 1.0, z, 0.9, DARK)
	k.put(Kit.S.BOX, Vector3(x, hung + 0.6, z), Vector3(half.x * 0.62, 1.7, 1.5), Kit.M.PAINT, {"quat": q, "tint": DARK, "wear": 0.5})
	_paper(Vector3(x, hung + half.y, z), s, q, paper, int(o.get("shots", 5)), d)
	settle(was)

# 동심원을 찍은 종이 한 장. c 는 종이의 가운데다.
func _paper(c: Vector3, s: float, q: Quaternion, paper: Color, shots: int, d: RandomNumberGenerator) -> void:
	var half := Vector2(23.0, 31.0) * s
	k.put(Kit.S.BOX, c, Vector3(half.x, half.y, 0.5), Kit.M.PLAIN, {"quat": q, "tint": paper, "r": 0.2, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true})
	var ink := Color(0.040, 0.044, 0.050)
	var on: Vector3 = c + q * Vector3(0.0, half.y * 0.06, 0.0)
	var i: int = 0
	for e in [[19.0, ink], [17.4, paper], [13.0, ink], [11.4, paper], [7.0, ink], [5.4, paper], [2.8, Color(0.180, 0.060, 0.048)]]:
		k.put(Kit.S.CYL, on + q * Vector3(0.0, 0.0, 0.30 + 0.22 * float(i)), Vector3(float(e[0]) * s, 0.4, float(e[0]) * s), Kit.M.PLAIN, {"quat": q * Quaternion(Vector3.RIGHT, PI * 0.5), "tint": e[1], "takes": false, "r": 0.05})
		i += 1
	for j in shots:
		var u := Vector2(d.randfn(0.0, 6.5), d.randfn(0.0, 8.0)) * s
		if absf(u.x) < half.x - 3.0 and absf(u.y) < half.y - 4.0:
			k.put(Kit.S.CYL, on + q * Vector3(u.x, u.y, 1.0), Vector3(1.5, 1.1, 1.5), Kit.M.PLAIN, HOLE.merged({"quat": q * Quaternion(Vector3.RIGHT, PI * 0.5)}))

# 폭파 칸. 두꺼운 강판 여러 장을 형강 받침에 볼트로 세웠고, 터진 자리마다 그을음이 앉아 있다. x0 부터 x1 까지, y 는 바닥, z 는 강판의 앞면이다.
# o: h(강판의 높이 172), tint, burns(그을린 자리 [[가로 비율, 높이 비율, 반지름], ...])
func blast_bay(x0: float, x1: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z))
	var h: float = float(o.get("h", 172.0))
	var tint: Color = o.get("tint", Color(0.104, 0.112, 0.116))
	var w: float = x1 - x0
	var at: float = x0
	var n: int = maxi(2, int(w / 112.0))
	var seams: Array[float] = []
	for i in n:
		var to: float = x1 if i == n - 1 else x0 + w * (float(i + 1) + d.randf_range(-0.12, 0.12)) / float(n)
		var hh: float = h - d.randf_range(0.0, 7.0)
		k.block(Vector3(at + 0.8, y - hh, z - 5.0), Vector3(to - 0.8, y, z), Kit.M.IRON, {"tint": tint * d.randf_range(0.88, 1.08), "wear": 0.5, "r": 0.8, "b": Vector4(to - at - 1.6, hh, 0.10, 0.82), "takes": true})
		at = to
		if i < n - 1:      # 이음매를 덮은 덧판
			seams.append(to)
			k.block(Vector3(to - 6.0, y - h + 14.0, z), Vector3(to + 6.0, y - 8.0, z + 1.8), Kit.M.IRON, {"tint": tint * 0.84, "wear": 0.5, "r": 0.5, "b": Vector4(12.0, 48.0, 0.10, 0.80), "takes": true})
	for s in [-1.0, 1.0]:      # 양 끝의 받침. 뒤로 비스듬히 버틴다
		var ex: float = x0 if float(s) < 0.0 else x1
		p.beam(Vector3(ex + 4.0 * float(s), y - h - 4.0, z - 8.0), Vector3(ex + 4.0 * float(s), y, z - 8.0), 6.0, 7.0, DARK, 0.6)
		bar(Vector3(ex + 4.0 * float(s), y - h * 0.70, z - 14.0), Vector3(ex + 30.0 * float(s), y - 2.0, z - 34.0), 2.6, 3.6, DEEP)
		k.block(Vector3(ex + 4.0 * float(s) - 9.0, y - 2.2, z - 18.0), Vector3(ex + 4.0 * float(s) + 9.0, y, z + 3.0), Kit.M.PAINT, {"tint": DEEP, "wear": 0.6})
	p.beam(Vector3(x0 - 2.0, y - h - 3.0, z - 4.0), Vector3(x1 + 2.0, y - h - 3.0, z - 4.0), 4.0, 5.0, DEEP, 0.6, 90.0, 1.2, 1.4, 0.0, 1.0)      # 위를 묶는 형강
	for e in o.get("burns", [[0.30, 0.42, 58.0], [0.66, 0.30, 74.0], [0.86, 0.62, 40.0]]):
		var c := Vector3(x0 + w * float(e[0]), y - h * float(e[1]), z)
		var r: float = float(e[2])
		k.mark(Kit.K.SOOT, c, Vector2(r * 1.2, r), Kit.F.WALL, Color(0.010, 0.010, 0.011), 0.95)
		for m in 16:      # 파편이 박혔던 자국. 가운데로 갈수록 촘촘하고 크다
			var far: float = absf(d.randfn(0.0, 0.42))
			var a: float = d.randf_range(0.0, TAU)
			var at_ := c + Vector3(cos(a) * r * far * 1.15, sin(a) * r * far, 0.0)
			if at_.y < y - 4.0 and at_.y > y - h + 6.0 and at_.x > x0 + 4.0 and at_.x < x1 - 4.0:
				var q: float = lerpf(2.6, 0.9, clampf(far, 0.0, 1.0)) * d.randf_range(0.7, 1.2)
				var lift: float = 0.0      # 덧판 위에 난 자국은 그 두께만큼 앞에 놓는다
				for e2 in seams:
					if absf(at_.x - e2) < 6.0 + q + 1.0:
						lift = 1.8 if absf(at_.x - e2) < 6.0 - q - 0.8 else -1.0
				if lift < 0.0:
					continue
				disc(at_ + Vector3(0.0, 0.0, lift), q + 0.7, 0.25, Kit.M.STEEL, {"tint": Parts.BARE * 0.30, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
				disc(at_ + Vector3(0.0, 0.0, lift + 0.12), q, 0.25, Kit.M.PLAIN, HOLE)
	k.mark(Kit.K.SOOT, Vector3((x0 + x1) * 0.5, y, z + 40.0), Vector2(w * 0.6, 44.0), Kit.F.TOP, Color(0.012, 0.012, 0.013), 0.85)
	settle(was)

# 옷장 n 칸. 칸 하나는 16 x 60 이다. x 는 왼쪽 끝, y 는 바닥, z 는 등을 댄 벽면이다.
# o: tint, ajar(문이 열린 칸의 차례. -1 이면 없음)
func lockers(x: float, y: float, z: float, n: int, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.086, 0.098, 0.104))
	var d: RandomNumberGenerator = dice(Vector3(x, y, z))
	var f: float = z + 15.0
	k.block(Vector3(x, y - 60.0, z), Vector3(x + 16.0 * float(n), y - 3.0, f - 1.0), Kit.M.PAINT, {"tint": tint * 0.6, "wear": 0.5, "r": 0.5, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
	k.block(Vector3(x + 1.0, y - 3.0, z + 2.0), Vector3(x + 16.0 * float(n) - 1.0, y, f - 3.0), Kit.M.PAINT, {"tint": DEEP, "wear": 0.5})
	for i in n:
		var q: float = x + 16.0 * float(i)
		var open: bool = i == int(o.get("ajar", -1))
		if open:
			k.block(Vector3(q + 1.4, y - 58.0, f - 12.0), Vector3(q + 14.6, y - 5.0, f - 0.6), Kit.M.PLAIN, HOLE)
			k.put(Kit.S.BOX, Vector3(q + 0.6, y - 31.0, f + 6.0), Vector3(0.6, 27.0, 7.0), Kit.M.PAINT, {"rot": Vector3(0.0, -18.0, 0.0), "tint": tint, "wear": 0.55})
			continue
		var lid: Color = tint * d.randf_range(0.92, 1.10)
		p.plate(Vector3(q + 0.7, y - 59.0, f - 1.4), Vector3(q + 15.3, y - 4.2, f), lid, 0.55)
		for t in [y - 54.0, y - 51.4, y - 48.8, y - 13.0, y - 10.4]:      # 바람구멍
			k.block(Vector3(q + 4.0, float(t), f - 0.4), Vector3(q + 12.0, float(t) + 1.1, f + 0.5), Kit.M.PLAIN, DULL)
		k.block(Vector3(q + 11.6, y - 36.0, f - 0.2), Vector3(q + 13.4, y - 29.0, f + 1.8), Kit.M.STEEL, {"tint": Parts.BARE * 0.45, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
	settle(was)

# 격납고 벽에 난 관찰실의 긴 창. 벽이 정말로 뚫려 있고 뒤에 방이 있다. x0~x1 과 y0~y1 은 창의 네 끝, z 는 벽의 앞면이다.
# 대신한 네모를 돌려주므로 wall_with 의 gaps 에 넘긴다.
# o: power(방 천장등의 세기 260. 0 이면 어둠), col(등의 색), door(복도로 열린 문의 가로 비율 0.30. -1 이면 없음), desks(화면의 수 4), group, thick(벽의 두께 40)
func observation(x0: float, x1: float, y0: float, y1: float, z: float, o: Dictionary = {}) -> Rect2:
	var was: int = k._p.size()
	var thick: float = float(o.get("thick", 40.0))
	var g: int = int(o.get("group", 1))
	var col: Color = o.get("col", COLD)
	var w: float = x1 - x0
	var back: float = z - thick - 120.0
	var room := Color(0.070, 0.078, 0.086)
	k.block(Vector3(x0 - 60.0, y0 - 40.0, back - 6.0), Vector3(x1 + 60.0, y1 + 60.0, back), Kit.M.PLAIN, {"tint": room})
	k.block(Vector3(x0 - 60.0, y0 - 46.0, back), Vector3(x1 + 60.0, y0 - 40.0, z - thick), Kit.M.PLAIN, {"tint": room * 0.8})
	k.block(Vector3(x0 - 60.0, y1 + 24.0, back), Vector3(x1 + 60.0, y1 + 30.0, z - thick), Kit.M.PLAIN, {"tint": room * 0.6})
	for s in [x0 - 66.0, x1 + 60.0]:
		k.block(Vector3(float(s), y0 - 46.0, back), Vector3(float(s) + 6.0, y1 + 30.0, z - thick), Kit.M.PLAIN, {"tint": room * 0.8})
	for e in [[x0 - 5.0, x0, "r"], [x1, x1 + 5.0, "l"]]:      # 창이 난 벽의 두께. 카메라가 옆에 서면 방의 불빛을 받은 옆면이 드러난다
		k.solid(Vector3(float(e[0]), y0, z - thick), Vector3(float(e[1]), y1, z - 6.0), Kit.M.CONCRETE, skin(Parts.CONC, Vector4(0.0, 0.0, 0.6, 0.4), 53), {"sides": str(e[2])})
	# 창틀과 세로살. 살의 간격은 고르지 않다
	for e in [[Vector3(x0 - 5.0, y0 - 5.0, z - 6.0), Vector3(x1 + 5.0, y0, z + 3.0), 1.0], [Vector3(x0 - 5.0, y1, z - 6.0), Vector3(x1 + 5.0, y1 + 4.0, z + 4.0), 1.0], [Vector3(x0 - 5.0, y0 - 5.0, z - 6.0), Vector3(x0, y1 + 4.0, z + 3.0), 0.0], [Vector3(x1, y0 - 5.0, z - 6.0), Vector3(x1 + 5.0, y1 + 4.0, z + 3.0), 0.0]]:
		p.plate(e[0], e[1], DARK, 0.55, float(e[2]))
	for e in [0.31, 0.68]:
		var mx: float = x0 + w * float(e)
		p.plate(Vector3(mx - 3.0, y0, z - 6.0), Vector3(mx + 3.0, y1, z + 1.0), DARK, 0.5)
	# 창가의 긴 책상과 화면. 윗선을 맞춰 밤 도시처럼 보이지 않게 한다
	var dz: float = z - thick - 26.0
	k.block(Vector3(x0 - 50.0, y1 - 22.0, dz - 14.0), Vector3(x1 + 50.0, y1 - 18.0, dz + 14.0), Kit.M.PLAIN, {"tint": room * 0.55})
	k.block(Vector3(x0 - 50.0, y1 - 18.0, dz + 8.0), Vector3(x1 + 50.0, y1 + 24.0, dz + 12.0), Kit.M.PLAIN, {"tint": room * 0.4})
	var n: int = int(o.get("desks", 4))
	for i in n:
		var mx: float = lerpf(x0 + w * 0.10, x1 - w * 0.10, (float(i) + 0.22 * float(i % 2)) / maxf(float(n) - 0.8, 1.0))
		k.block(Vector3(mx - 17.0, y1 - 48.0, dz - 3.0), Vector3(mx + 17.0, y1 - 26.0, dz + 1.0), Kit.M.PAINT, {"tint": Color(0.022, 0.025, 0.028), "wear": 0.2, "r": 1.2})
		post(mx, y1 - 27.0, y1 - 22.0, dz - 1.0, 2.0, Color(0.022, 0.025, 0.028))
	var door_at: float = float(o.get("door", 0.30))
	if door_at >= 0.0:      # 복도로 열린 문. 복도의 불빛이 새어 든다
		var dx: float = x0 + w * door_at
		k.block(Vector3(dx - 19.0, y1 - 64.0, back), Vector3(dx + 19.0, y1 + 24.0, back + 1.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.4})
		k.block(Vector3(dx - 16.0, y1 - 61.0, back + 0.6), Vector3(dx + 16.0, y1 + 24.0, back + 1.6), Kit.M.GLOW, {"tint": col, "b": Vector4(float(o.get("hall", 0.22 if float(o.get("power", 260.0)) > 0.0 else 0.0)), 0.0, 0.0, 0.0)})
	var power: float = float(o.get("power", 260.0))
	if power > 0.0:
		for e in [0.26, 0.74]:
			var lx: float = x0 + w * float(e)
			lens(Vector3(lx, y0 - 39.0, z - thick - 70.0), Vector3(minf(w * 0.12, 48.0), 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 1.0, 0.0), power, {"group": g, "col": col, "glass": col, "shine": 3.0, "inner": 60.0, "outer": 86.0})
	settle(was)
	return Rect2(x0, y0, w, y1 - y0)

# ── 합판으로 지은 집 ────────────────────────────────────────

# 앞뒤로 뻗은 합판 벽. x 는 벽의 가운데, y 는 바닥, z0 은 뒤 끝, z1 은 앞 끝이고, 합판을 rows 줄 쌓는다. 한쪽은 합판이고 다른 쪽은 각목 뼈대가 드러나 있다.
# o: face(합판을 댄 쪽. 1 이면 오른쪽, -1 이면 왼쪽), holes(뚫린 자리 [뒤 z, 앞 z, 아래 높이, 위 높이]. 높이는 바닥에서 잰다), tint, seed
func ply_side(x: float, y: float, z0: float, z1: float, rows: int, o: Dictionary = {}) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x, y, z1 + float(o.get("seed", 5))))
	var tint: Color = o.get("tint", PLY)
	var batten: Color = tint * 0.52
	var s: float = float(o.get("face", 1.0))
	var top: float = y - SHEET.y * float(rows)
	var gaps: Array = []
	for e in o.get("holes", []):
		gaps.append(Rect2(float(e[0]), y - float(e[3]), float(e[1]) - float(e[0]), float(e[3]) - float(e[2])))
	# 각목 쪽의 면은 각목의 겉과 합판의 가운데에 둔다. 각목의 겉에 두면 그보다 안에 있는 합판이 카메라를 따라 미끄러진다
	_open(Vector3(x - (3.6 if s < 0.0 else 0.8), top - 1.8, z0), Vector3(x + (3.6 if s > 0.0 else 0.8), y, z1), {"sides": "lrt", "tol": 7.2, "hollow": not gaps.is_empty()})
	var cols: int = maxi(1, int(round((z1 - z0) / SHEET.x)))
	var w: float = (z1 - z0) / float(cols)
	for r in rows:
		for c in cols:
			var one := Rect2(z0 + w * float(c) + 0.35, top + SHEET.y * float(r) + 0.4, w - 0.7, SHEET.y - 0.8)
			var look: Dictionary = {"tint": tint * d.randf_range(0.80, 1.10), "wear": 0.35, "r": 0.3, "seed": d.randi() & 1023, "b": Vector4(0.0, 0.25, 0.10, 0.08 + 0.10 * float(r)), "takes": true}
			for q in _less(one, gaps):
				var g: Rect2 = q
				k.block(Vector3(x + 2.8 * s - 0.8, g.position.y, g.position.x), Vector3(x + 2.8 * s + 0.8, g.end.y, g.end.x), Kit.M.BOARD, look)
	for c in cols + 1:      # 이음매마다 선 각목. 뚫린 자리에서는 끊긴다
		var pz: float = clampf(z0 + w * float(c), z0 + 1.5, z1 - 1.5)
		for q in _less(Rect2(pz - 1.5, top, 3.0, y - top), gaps):
			var g: Rect2 = q
			k.block(Vector3(x - 3.6 * s, g.position.y, g.position.x), Vector3(x + 2.0 * s, g.end.y, g.end.x), Kit.M.BOARD, {"tint": batten, "wear": 0.5, "r": 0.3})
	for e in gaps:      # 문과 창의 위아래에 댄 각목
		var g: Rect2 = e
		for q in [g.position.y - 3.0, g.end.y]:
			if float(q) < y - 1.0:
				k.block(Vector3(x - 3.6, float(q), g.position.x), Vector3(x + 3.6, float(q) + 3.0, g.end.x), Kit.M.BOARD, {"tint": batten * 1.2, "wear": 0.5, "r": 0.3})
	k.block(Vector3(x - 3.6, top - 1.8, z0), Vector3(x + 3.6, top + 0.6, z1), Kit.M.BOARD, {"tint": batten * 0.6, "wear": 0.5, "r": 0.3, "b": Vector4(0.0, 0.4, 0.3, 0.5)})
	_shut()

# 네모에서 구멍들을 뺀 나머지를 네모로 나눈다.
static func _less(one: Rect2, holes: Array) -> Array[Rect2]:
	var out: Array[Rect2] = [one]
	for e in holes:
		var h: Rect2 = e
		var next: Array[Rect2] = []
		for q in out:
			if not q.intersects(h):
				next.append(q)
				continue
			var c: Rect2 = q.intersection(h)
			for v in [Rect2(q.position, Vector2(c.position.x - q.position.x, q.size.y)), Rect2(Vector2(c.end.x, q.position.y), Vector2(q.end.x - c.end.x, q.size.y)),
					Rect2(Vector2(c.position.x, q.position.y), Vector2(c.size.x, c.position.y - q.position.y)), Rect2(Vector2(c.position.x, c.end.y), Vector2(c.size.x, q.end.y - c.end.y))]:
				var u: Rect2 = v
				if u.size.x > 0.6 and u.size.y > 0.6:
					next.append(u)
		out = next
	return out

# 천장에서 쇠줄로 늘어뜨린 봉. 무대에서 등과 막을 거는 봉과 같다. 게임의 안내판이 여기에 걸린다. ropes 는 쇠줄을 맨 자리의 x 들, top 은 줄이 올라가는 높이다.
func batten(x0: float, x1: float, y: float, z: float, top: float, ropes: Array) -> void:
	var was: int = k._p.size()
	k.card(z)
	k.bar(Kit.S.CYL, Vector3(x0, y, z), Vector3(x1, y, z), 2.6, 2.6, Kit.M.PAINT, {"tint": DARK, "wear": 0.4, "r": 0.3, "b": Vector4(0.7, 0.0, 0.0, 0.8)})
	for x in [x0, x1]:
		k.put(Kit.S.CYL, Vector3(float(x), y, z), Vector3(3.3, 1.6, 3.3), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, 90.0), "tint": DEEP, "r": 0.8})
	for x in ropes:
		p.plate(Vector3(float(x) - 2.2, y - 6.0, z - 3.2), Vector3(float(x) + 2.2, y + 3.6, z + 3.2), DEEP, 0.5)
		p.rope(Vector3(float(x), top, z), Vector3(float(x), y - 5.0, z), 0.9, Parts.BLACK)
	k.uncard()
	settle(was)

# 각목 받침에 세운 종이 표적. 집의 속이나 골목에 둔다. 레일의 것과 같은 동심원이라 사람으로 보이지 않는다. y 는 바닥이다.
# o: turn(돌아간 각도), tint, shots(구멍의 수 4), s(종이의 크기 0.56), high(종이 가운데의 높이 42)
func stand_target(x: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x, y, z))
	var q := Quaternion(Vector3.UP, deg_to_rad(float(o.get("turn", d.randf_range(-14.0, 14.0)))))
	var at := Vector3(x, y, z)
	var s: float = float(o.get("s", 0.56))
	var high: float = float(o.get("high", 42.0))
	var wood: Dictionary = {"quat": q, "tint": PLY * 0.55, "wear": 0.4}
	for e in [-8.5 * s / 0.56, 8.5 * s / 0.56]:      # 기둥 둘과 앞뒤로 놓은 발
		k.put(Kit.S.BOX, at + q * Vector3(float(e), -(high + 14.0) * 0.5, -1.0), Vector3(0.9, (high + 14.0) * 0.5, 0.7), Kit.M.BOARD, wood)
		k.put(Kit.S.BOX, at + q * Vector3(float(e), -1.0, 0.0), Vector3(0.9, 1.0, 10.0), Kit.M.BOARD, wood)
	k.put(Kit.S.BOX, at + q * Vector3(0.0, -3.0, -6.0), Vector3(9.0 * s / 0.56, 0.9, 0.8), Kit.M.BOARD, wood)
	_paper(at + q * Vector3(0.0, -high, 0.0), s, q, o.get("tint", Color(0.300, 0.290, 0.262)), int(o.get("shots", 4)), d)
	settle(was)

# 쌓아 둔 헌 타이어. 총알을 받는 둑으로 쓴다. n 은 단의 수다.
func tyres(x: float, y: float, z: float, n: int, r: float = 11.0) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x, y, z))
	for i in n:
		var c := Vector3(x + d.randf_range(-1.6, 1.6), y - 3.6 - 6.9 * float(i), z + d.randf_range(-1.6, 1.6))
		k.put(Kit.S.TUBE, c, Vector3(r, 3.4, r), Kit.M.RUBBER, {"tint": Color(0.026, 0.026, 0.027) * d.randf_range(0.8, 1.3), "a": Vector4(r * 0.44, 0.0, 0.0, 0.0), "r": 2.2, "seed": d.randi() & 1023})
	settle(was)

# 훈련 길을 그린 도면판. 종이에 칸마다의 벽을 줄로 그렸다. x, y 는 판의 왼쪽 위, z 는 벽면이다. rooms: 종이 위의 네모들(비율)
func plan_board(x: float, y: float, z: float, w: float, h: float, rooms: Array) -> void:
	var was: int = k._p.size()
	k.block(Vector3(x, y, z), Vector3(x + w, y + h, z + 1.6), Kit.M.BOARD, {"tint": PLY * 0.6, "wear": 0.5, "r": 0.4})
	var a := Vector2(x + 3.0, y + 3.0)
	var s := Vector2(w - 6.0, h - 6.0)
	k.block(Vector3(a.x, a.y, z + 1.6), Vector3(a.x + s.x, a.y + s.y, z + 1.9), Kit.M.PLAIN, {"tint": Color(0.300, 0.290, 0.255), "b": Vector4(0.2, 0.0, 0.0, 0.0)})
	for e in rooms:
		var r: Rect2 = e
		var q := Rect2(a + r.position * s, r.size * s)
		for v in [Rect2(q.position, Vector2(q.size.x, 0.0)), Rect2(q.position + Vector2(0.0, q.size.y), Vector2(q.size.x, 0.0)), Rect2(q.position, Vector2(0.0, q.size.y)), Rect2(q.position + Vector2(q.size.x, 0.0), Vector2(0.0, q.size.y))]:
			var u: Rect2 = v
			k.block(Vector3(u.position.x - 0.45, u.position.y - 0.45, z + 1.9), Vector3(u.end.x + 0.45, u.end.y + 0.45, z + 2.1), Kit.M.PLAIN, {"tint": Color(0.050, 0.055, 0.065), "takes": false})
	settle(was)

# 바닥에 흩어진 빈 탄피.
func brass(x0: float, x1: float, y: float, z0: float, z1: float, n: int) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z0))
	for i in n:
		k.put(Kit.S.CYL, Vector3(lerpf(x0, x1, pow(d.randf(), 1.6)), y - 0.55, d.randf_range(z0, z1)), Vector3(0.55, 1.5, 0.55), Kit.M.STEEL, {"rot": Vector3(90.0, d.randf_range(0.0, 180.0), 0.0), "tint": Color(0.46, 0.33, 0.13), "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": false})
	settle(was)
