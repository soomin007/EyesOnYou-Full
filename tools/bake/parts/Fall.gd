extends "res://tools/bake/parts/Motor.gd"

# 무너지는 방(4막의 무너지는 터널, 5막의 파기 탈출 세 방)의 부품.
#     var f: RefCounted = Fall.new(kit)
#     f.lagging([96.0, 312.0, 790.0], 0.6)      # 버팀틀 사이에 널을 끼운 벽과 어깨
#     f.steel_set(790.0)                        # 강재 버팀틀 하나
#     f.tray(372.0, 716.0, ...)                 # 앞으로 기울어 내려온 위층 바닥
#
# 갱도는 게임 면(z = 9)에서 잘린 단면이다. 뒷벽이 위에서 앞으로 기울어 어깨가 되고, 어깨가 천장이 되어 이쪽으로 나온다.
# 벽과 어깨와 천장은 저마다 한 평면이라 k.slope 에 담으면 카메라가 어디에 있어도 어긋나지 않는다. 그 평면에서 솟은 것만 따로 담는다.

var wall: Vector2 = Vector2(340.0, -300.0)      # 벽이 어깨로 꺾이는 자리 (y, z)
var crown: Vector2 = Vector2(132.0, -120.0)     # 어깨가 천장으로 꺾이는 자리 (y, z)
var kerb: Vector2 = Vector2(476.0, -280.0)      # 버팀틀이 딛고 선 밑단의 윗면과 앞면 (y, z)
var foot: float = 600.0                         # 바닥
var brow: float = 9.0                           # 단면이 잘린 앞 끝
var boards: Color = Color(0.132, 0.131, 0.129)  # 흙막이 널
var rock: Color = Color(0.062, 0.062, 0.061)    # 암반
var steel: Color = Color(0.205, 0.204, 0.202)   # 버팀틀

# ── 갱도 ──────────────────────────────────────────────────

# 버팀틀 사이를 막은 흙막이 널. xs 는 널이 끊기는 자리(버팀틀의 가운데)들이고, 뒷벽과 어깨를 함께 세운다.
# hurt 는 무너진 정도(0~1)를 그 칸의 가운데 x 로 돌려주는 함수다. 클수록 널이 빠지고 처진다.
func lagging(xs: Array, hurt: Callable, o: Dictionary = {}) -> void:
	var a: float = float(xs[0])
	var b: float = float(xs[xs.size() - 1])
	var d: RandomNumberGenerator = dice(Vector3(a, b, 3.0))
	var skip: Array = o.get("skip", [])      # 뒷벽을 비워 둘 자리 [x0, x1]
	k.mass(Vector3(a, wall.x - 6.0, wall.y - 30.0), Vector3(b, kerb.x + 8.0, wall.y), {"sides": "", "tol": 26.0})
	for s in _clear(a, b, skip):
		k.block(Vector3(s.x, wall.x - 30.0, wall.y - 34.0), Vector3(s.y, kerb.x + 8.0, wall.y - 16.0), Kit.M.CONCRETE, {"tint": rock * 0.55, "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8)})
	for i in xs.size() - 1:
		var x0: float = float(xs[i])
		var x1: float = float(xs[i + 1])
		if _in(skip, (x0 + x1) * 0.5):
			continue
		var r: float = float(hurt.call((x0 + x1) * 0.5))
		var y: float = wall.x + 1.0
		while y < kerb.x + 2.0:
			var h: float = minf(d.randf_range(24.0, 32.0), kerb.x + 6.0 - y)
			_plank(Vector3((x0 + x1) * 0.5, y + h * 0.5, wall.y - 3.0), Vector3((x1 - x0) * 0.5, h * 0.5 - 1.2, 2.6), 0.0, r, d)
			y += h
	k.close()
	# 어깨
	var long_: float = (wall - crown).length()
	var tilt: float = rad_to_deg(atan2(wall.y - crown.y, wall.x - crown.x))
	k.slope(a, b, [[crown.x, crown.y], [wall.x, wall.y]])
	var n := Vector3(0.0, -(wall.y - crown.y), wall.x - crown.x).normalized()      # 갱도 속을 보는 쪽
	var mid := Vector3((a + b) * 0.5, (wall.x + crown.x) * 0.5, (wall.y + crown.y) * 0.5)
	k.put(Kit.S.BOX, mid - n * 26.0, Vector3((b - a) * 0.5, long_ * 0.5 + 8.0, 10.0), Kit.M.CONCRETE, {"rot": Vector3(tilt, 0.0, 0.0), "tint": rock * 0.5, "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8)})
	for i in xs.size() - 1:
		var x0: float = float(xs[i])
		var x1: float = float(xs[i + 1])
		var r: float = float(hurt.call((x0 + x1) * 0.5))
		var t: float = 0.0
		while t < long_ - 4.0:
			var h: float = minf(d.randf_range(24.0, 33.0), long_ - t)
			var at: Vector2 = crown.lerp(wall, (t + h * 0.5) / long_)
			_plank(Vector3((x0 + x1) * 0.5, at.x, at.y) - n * 3.0, Vector3((x1 - x0) * 0.5, h * 0.5 - 1.2, 2.6), tilt, r, d)
			t += h
	k.unfold()

# 널 한 장. 무너진 데서는 빠지거나 한쪽이 처진다
func _plank(at: Vector3, half: Vector3, tilt: float, r: float, d: RandomNumberGenerator) -> void:
	var tone: float = d.randf_range(0.74, 1.06)
	var sag: float = d.randf_range(-1.0, 1.0) * r
	var pick: float = d.randf()
	var key: int = d.randi() & 1023
	if pick < r * 0.34:
		return
	k.put(Kit.S.BOX, at, half, Kit.M.BOARD, {"rot": Vector3(tilt, 0.0, rad_to_deg(sag * 7.0 / maxf(half.x, 40.0))), "tint": boards * tone, "r": 0.8, "wear": 0.6, "b": Vector4(0.0, 1.0, 0.5, 0.3), "seed": key, "takes": true})

func _in(spans: Array, x: float) -> bool:
	for e in spans:
		if x > float(e[0]) and x < float(e[1]):
			return true
	return false

func _clear(a: float, b: float, spans: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var x: float = a
	for e in spans:
		if float(e[1]) <= a or float(e[0]) >= b:
			continue
		if float(e[0]) > x:
			out.append(Vector2(x, float(e[0])))
		x = float(e[1])
	if x < b:
		out.append(Vector2(x, b))
	return out

# 버팀틀의 발을 받치는 콘크리트 밑단. 요원과 잔해의 뒤가 되는 자리라 무늬를 두지 않는다.
func footing(x0: float, x1: float, o: Dictionary = {}) -> int:
	var m: int = k.mass(Vector3(x0, kerb.x, wall.y - 30.0), Vector3(x1, foot, kerb.y), {"sides": str(o.get("sides", "t"))})
	k.block(Vector3(x0, kerb.x, wall.y - 30.0), Vector3(x1, foot, kerb.y), Kit.M.CONCRETE, stone(float(o.get("gain", 0.62)), {"seed": 61, "wear": 0.8, "b": Vector4(360.0, 0.0, 0.9, 0.7)}))
	k.close()
	return m

# 천장의 한 토막. 밑면에는 널을 깔고, 그 위의 암반은 단면으로 보인다. 앞 끝을 따라 띠장 하나가 지나간다.
func roof(x0: float, x1: float, o: Dictionary = {}) -> int:
	var d: RandomNumberGenerator = dice(Vector3(x0, x1, 9.0))
	var up: float = float(o.get("up", -520.0))
	var m: int = k.mass(Vector3(x0, up, wall.y - 40.0), Vector3(x1, crown.x, brow - 3.0), {"sides": str(o.get("sides", "lrb")), "tol": 16.0, "hollow": true})
	k.block(Vector3(x0 + 1.0, up, wall.y - 40.0), Vector3(x1 - 1.0, crown.x - 4.0, brow - 4.6), Kit.M.CONCRETE, {"tint": rock * 0.20, "wear": 0.9, "r": 3.0, "b": Vector4(0.0, 0.0, 1.0, 0.9), "takes": true, "seed": 64})
	var z: float = crown.y - 8.0
	while z < brow - 6.0:
		var w: float = minf(d.randf_range(24.0, 32.0), brow - 4.0 - z)
		k.block(Vector3(x0, crown.x - 5.4 + d.randf_range(-0.8, 0.8), z + 1.0), Vector3(x1, crown.x, z + w - 1.0), Kit.M.BOARD, {"tint": boards * d.randf_range(0.6, 0.86), "wear": 0.6, "r": 0.8, "b": Vector4(0.0, 1.0, 0.5, 0.3), "takes": true})
		z += w
	k.close()
	k.card(brow)
	p.beam(Vector3(x0 + 3.0, crown.x - 7.0, brow - 5.0), Vector3(x1 - 3.0, crown.x - 7.0, brow - 5.0), 7.0, 5.0, steel * 0.72, 0.8, 90.0, 1.4, 1.6)
	k.uncard()
	return m

# 암반의 잘린 앞면. 켜가 비스듬히 누웠다. (x0, y0)~(x1, y1) 을 채우고 z 는 앞면의 깊이다. o: tone(1), lean(켜가 기운 각도 -7), light(빛의 세기 0.7), group, way(빛이 오는 쪽 1 이면 아래에서)
func rockface(x0: float, x1: float, y0: float, y1: float, z: float, o: Dictionary = {}) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x0, y0, x1))
	var tone: float = float(o.get("tone", 1.0))
	var lean: float = float(o.get("lean", -7.0))
	k.card(z - 1.0)
	k.block(Vector3(x0, y0, z - 34.0), Vector3(x1, y1, z - 5.0), Kit.M.CONCRETE, {"tint": rock * 0.62 * tone, "wear": 0.9, "r": 0.6, "b": Vector4(0.0, 0.0, 1.0, 0.9), "takes": true, "seed": 63})
	var y: float = y0 - 10.0
	var row: int = 0
	while y < y1 + 20.0:
		var h: float = d.randf_range(34.0, 62.0)
		var x: float = x0 - d.randf_range(40.0, 200.0)
		while x < x1:
			var w: float = d.randf_range(150.0, 330.0)
			var c := Vector2(x + w * 0.5, y + h * 0.5 + (x - x0) * 0.0)
			var half := Vector2(w * 0.5 + 5.0, h * 0.5 + 4.0)
			var reach: float = half.y + half.x * sin(deg_to_rad(absf(lean) + 2.0))
			if c.x - half.x > x0 - 2.0 and c.x + half.x < x1 + 2.0 and c.y - reach > y0 - 4.0 and c.y + reach < y1 + 1.0 and d.randf() < 0.80:
				k.put(Kit.S.ROCK, Vector3(c.x, c.y, z - 9.0 + d.randf_range(-1.6, 1.6)), Vector3(half.x, half.y, 7.4), Kit.M.CONCRETE, {"rot": Vector3(0.0, 0.0, lean + d.randf_range(-2.0, 2.0)), "tint": rock * tone * d.randf_range(0.62, 1.12), "a": Vector4(4.0, 17.0, 0.0, 0.0), "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.5), "takes": true})
			x += w
		y += h * 0.92
		row += 1
	k.uncard()
	if float(o.get("light", 0.7)) > 0.0:
		var many: int = maxi(1, int(ceil((x1 - x0) / 1300.0)))
		var way: float = float(o.get("way", -1.0))
		for i in many:
			k.rect_light(Vector3(x0 + (x1 - x0) * (float(i) + 0.5) / float(many), (y1 + 60.0) if way > 0.0 else (y0 - 60.0), 520.0), Vector3(700.0, 0.0, 0.0), Vector3(0.0, 60.0, 30.0), Vector3(0.0, -0.40 * way, -0.92), WHITE, float(o.get("light", 0.7)), 70.0, 89.0, int(o.get("group", 256)))

# ── 버팀틀 ────────────────────────────────────────────────

# 성한 버팀틀의 가운데 줄. 밑단에서 어깨를 지나 천장의 앞 끝까지 간다
func set_line(thick: float = 7.0) -> Array:
	var n: Vector2 = Vector2(-(wall.y - crown.y), wall.x - crown.x).normalized() * thick      # (y, z)
	var way: Vector2 = (wall - crown).normalized()
	var on: Vector2 = crown + n
	var top: Vector2 = on + way * ((crown.x + thick - on.x) / way.x)
	var low: Vector2 = on + way * ((wall.y + thick - on.y) / way.y)
	return [Vector3(0.0, kerb.x, wall.y + thick), Vector3(0.0, low.x, low.y), Vector3(0.0, top.x, top.y), Vector3(0.0, crown.x + thick, brow - 0.4)]

# 강재 버팀틀 하나. H형강 세 토막을 이음판으로 이었다. x 는 가운데이고, line 은 가운데 줄의 꺾이는 점들(x 의 어긋남, y, z)을 밑에서부터 적은 것이다.
# 비우면 성한 틀이다. 앞에서 보이는 안쪽 플랜지는 꺾인 면 한 장에, 양 옆은 저마다 한 장에 담는다.
# o: w(플랜지의 반 폭 9), d(형강 높이의 반 7), tint, apart(천장의 보를 기둥과 다른 깊이에 둔다), log(강재 대신 통나무로 짠 동발. 토막의 끝을 쐐기로 조였다)
func steel_set(x: float, line: Array = [], o: Dictionary = {}) -> void:
	var w: float = float(o.get("w", 9.0))
	var d: float = float(o.get("d", 7.0))
	var tint: Color = o.get("tint", steel)
	var log_: bool = bool(o.get("log", false))
	var pts: Array = line if not line.is_empty() else set_line(d)
	var knots: Array = []      # 안쪽 플랜지의 줄을 위에서부터
	var lo: float = 0.0
	var hi: float = 0.0
	for i in pts.size():
		var q: Vector3 = pts[i]
		var n := Vector2.ZERO
		if i > 0:
			n += _inside(pts[i - 1], q)
		if i < pts.size() - 1:
			n += _inside(q, pts[i + 1])
		n = n.normalized()
		var one: Vector2 = _inside(q, pts[i + 1]) if i < pts.size() - 1 else _inside(pts[i - 1], q)
		var far: float = d / maxf(0.5, n.dot(one))
		knots.push_front([q.y + n.x * far, q.z + n.y * far])
		lo = minf(lo, q.x)
		hi = maxf(hi, q.x)
	var tip: Vector3 = pts[pts.size() - 1]
	if tip.z > -20.0:      # 단면에서 잘린 끝
		knots.push_front([tip.y - d, tip.z])
		knots[1][1] = tip.z
	var of: int = k.slope(x + lo - w - 5.0, x + hi + w + 5.0, knots)
	if bool(o.get("apart", false)):      # 천장의 보는 앞으로 나와 있고 기둥은 벽에 붙어 있다. 그 사이로 빛줄기가 지나가면 둘을 나눠 담아야 빛이 기둥 앞에 그려진다
		var whole: Dictionary = k.folds[of]
		var part: Dictionary = whole.duplicate(true)
		whole["knots"] = knots.slice(2)
		whole["sees"] = (whole["sees"] as Array).slice(2)
		part["knots"] = knots.slice(0, 3)
		part["sees"] = (part["sees"] as Array).slice(0, 2)
		part["of"] = of
		k.folds.append(part)
	for i in pts.size() - 1:
		var a: Vector3 = Vector3(x, 0.0, 0.0) + (pts[i] as Vector3)
		var b: Vector3 = Vector3(x, 0.0, 0.0) + (pts[i + 1] as Vector3)
		if log_:
			k.bar(Kit.S.CYL, a, b + (b - a).normalized() * 3.0, w, d, Kit.M.BOARD, timber(0.92 + 0.10 * float(i % 2), 90 + i))
			continue
		p.beam(a, b, w, d, tint, 0.78, 0.0, 1.4, 1.8, 0.0, 0.3)
	for i in range(1, pts.size() - 1):      # 이음판과 볼트
		var a: Vector3 = pts[i - 1]
		var q: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var u: Vector2 = (Vector2(q.y - a.y, q.z - a.z).normalized() + Vector2(b.y - q.y, b.z - q.z).normalized()).normalized()
		var turn: float = rad_to_deg(atan2(u.y, u.x))
		if log_:
			k.put(Kit.S.BOX, Vector3(x + q.x, q.y, q.z), Vector3(w + 3.0, 2.6, d + 1.6), Kit.M.BOARD, timber(0.66, 95).merged({"rot": Vector3(turn, 0.0, 0.0)}))
			continue
		k.put(Kit.S.BOX, Vector3(x + q.x, q.y, q.z), Vector3(w + 2.4, 1.6, d + 3.0), Kit.M.PAINT, {"rot": Vector3(turn, 0.0, 0.0), "tint": tint * 0.80, "wear": 0.8, "r": 0.4, "b": Vector4(0.7, 0.0, 0.0, 0.3)})
	k.unfold()
	var zs: Array = pts.map(func(e: Vector3) -> float: return e.z)
	var ys: Array = pts.map(func(e: Vector3) -> float: return e.y)
	for s in [-1.0, 1.0]:
		var at: float = x + (lo + hi) * 0.5 + w * float(s)
		var eye: float = clampf(at + 620.0 * float(s), float(k.view[0]) - 40.0, float(k.view[1]) + 40.0)
		if (eye - at) * float(s) < 60.0:
			continue
		k.fold(Vector2(at, float(zs.min()) - d), Vector2(at, float(zs.max())), float(ys.min()) - d - 2.0, float(ys.max()), eye, float(s))
		k.folds[k.folds.size() - 1]["of"] = of
		k.unfold()
	var base_: Vector3 = pts[0]      # 밑판은 옆면의 평면보다 넓어서 따로 담는다
	k.card(base_.z + d)
	if log_:
		k.put(Kit.S.BOX, Vector3(x + base_.x, base_.y - 2.6, base_.z), Vector3(w + 9.0, 2.8, d + 4.0), Kit.M.BOARD, timber(0.7, 96))
	else:
		k.put(Kit.S.BOX, Vector3(x + base_.x, base_.y - 1.6, base_.z), Vector3(w + 6.0, 1.8, d + 5.0), Kit.M.PAINT, {"tint": tint * 0.84, "wear": 0.8, "r": 0.4, "b": Vector4(0.7, 0.0, 0.0, 0.3)})
	k.uncard()

# 껍질을 벗긴 통나무의 재질값. 흙막이 널보다 밝다
func timber(gain: float, seed_: int = 0) -> Dictionary:
	return {"tint": boards * 1.55 * gain, "wear": 0.6, "r": 1.4, "b": Vector4(0.0, 1.0, 0.5, 0.3), "seed": seed_}

# 갱도 한가운데에 세운 통나무 동발. 바닥에서 top 까지이고, 머리에는 널을 괴고 발치에는 쐐기를 박았다. lean 은 머리가 비켜난 만큼, r 은 반지름이다.
func prop(x: float, z: float, top: float, lean: float = 0.0, r: float = 8.0) -> void:
	k.card(z)
	k.bar(Kit.S.CYL, Vector3(x, foot - 1.0, z), Vector3(x + lean, top + 9.0, z), r, r, Kit.M.BOARD, timber(dice(Vector3(x, top, z)).randf_range(0.80, 1.10), int(absf(x)) % 251))
	k.put(Kit.S.BOX, Vector3(x + lean, top + 4.6, z), Vector3(r * 2.3, 4.4, r * 1.2), Kit.M.BOARD, timber(0.74, 97))
	k.put(Kit.S.BOX, Vector3(x + r * 1.1, foot - 3.0, z + 2.0), Vector3(r * 1.1, 2.6, r * 0.9), Kit.M.BOARD, timber(0.66, 98).merged({"rot": Vector3(0.0, 0.0, -13.0)}))
	k.uncard()

# 밑에서 위로 가는 토막이 갱도 속을 보는 쪽 (y, z)
static func _inside(a: Vector3, b: Vector3) -> Vector2:
	return Vector2(b.z - a.z, a.y - b.y).normalized()

# 서둘러 세운 받침틀. 기둥 둘에 보를 얹고 귀잡이를 댔다. 기둥은 xs, 보의 윗면은 top, 앞뒤의 자리는 z 다. lean 은 기둥 머리가 비켜난 만큼이다.
func shore(x0: float, x1: float, top: float, z: float, xs: Array, lean: Array = []) -> void:
	for i in xs.size():
		var x: float = float(xs[i])
		var dx: float = float(lean[i]) if i < lean.size() else 0.0
		k.mass(Vector3(minf(x, x + dx) - 9.0, top + 18.0, z - 8.0), Vector3(maxf(x, x + dx) + 9.0, foot, z + 8.0), {"sides": "lr", "hollow": true, "tol": 18.0})
		p.beam(Vector3(x, foot - 13.0, z), Vector3(x + dx, top + 18.0, z), 8.0, 8.0, steel, 0.78, 0.0, 1.5, 2.0, 0.0, 0.3)
		k.block(Vector3(x - 14.0, foot - 15.0, z - 12.0), Vector3(x + 14.0, foot - 12.0, z + 8.0), Kit.M.PAINT, iron(1.0, 0.8))
		k.close()
		k.solid(Vector3(x - 23.0, foot - 12.0, z - 20.0), Vector3(x + 23.0, foot, z + 14.0), Kit.M.BOARD, {"tint": boards * 0.7, "wear": 0.6, "r": 1.0, "b": Vector4(0.0, 1.0, 0.6, 0.3)}, {"sides": "lrt"})      # 밑에 괸 침목
		k.card(z + 6.0)
		for s in [-1.0, 1.0]:      # 귀잡이
			var end: float = x + dx + 44.0 * float(s)
			if end > x0 + 4.0 and end < x1 - 4.0:
				p.beam(Vector3(x + dx * 0.8 + 6.0 * float(s), top + 66.0, z), Vector3(end, top + 19.0, z), 4.4, 4.4, steel * 0.86, 0.78, 0.0, 1.0, 1.4)
		k.uncard()
	k.mass(Vector3(x0, top, z - 9.0), Vector3(x1, top + 18.0, z + 9.0), {"sides": "lrb", "hollow": true, "tol": 9.0})
	p.beam(Vector3(x0, top + 9.0, z), Vector3(x1, top + 9.0, z), 9.0, 9.0, steel * 1.05, 0.78, 90.0, 1.6, 2.2, 66.0, 0.3)
	k.close()

# ── 내려앉은 위층 ─────────────────────────────────────────

# 앞으로 기울어 내려온 위층 바닥. back 은 아직 붙어 있는 뒤 끝, lip_ 은 내려온 앞 끝의 (y, z)다. 바닥의 윗면이 이쪽을 보므로 실린 설비가 그대로 보인다. o: thick(두께 20), skin(윗면의 빛깔)
# 돌려주는 것은 그 평면이다. at() 으로 평면 위의 자리를, 그 위에 설비를 놓을 때는 ride() 를 쓴다.
func tray(x0: float, x1: float, back: Vector2, lip_: Vector2, o: Dictionary = {}) -> Dictionary:
	var t: float = float(o.get("thick", 20.0))
	var long_: float = (lip_ - back).length()
	var plane: Dictionary = {"back": back, "lip": lip_, "long": long_, "tilt": rad_to_deg(atan2(lip_.y - back.y, lip_.x - back.x)),
		"n": Vector3(0.0, -(lip_.y - back.y), lip_.x - back.x).normalized()}
	var n: Vector3 = plane["n"]
	var turn := Vector3(float(plane["tilt"]), 0.0, 0.0)
	var mid := Vector3((x0 + x1) * 0.5, (back.x + lip_.x) * 0.5, (back.y + lip_.y) * 0.5)
	var d: RandomNumberGenerator = dice(mid)
	k.slope(x0 - 30.0, x1 + 30.0, [[back.x, back.y], [lip_.x, lip_.y], [lip_.x + t * 1.0, lip_.y - t * 0.73]])
	k.put(Kit.S.RAGGED, mid - n * (t * 0.5), Vector3((x1 - x0) * 0.5, long_ * 0.5, t * 0.5), Kit.M.CONCRETE, stone(0.62, {"rot": turn, "a": Vector4(18.0, 27.0, 1.0, 0.0), "wear": 0.8, "seed": 71}))
	k.put(Kit.S.BOX, mid + n * 0.2, Vector3((x1 - x0) * 0.5 - 15.0, long_ * 0.5 + 3.0, 0.8), Kit.M.CONCRETE, {"rot": turn, "tint": o.get("skin", Color(0.150, 0.150, 0.149)), "wear": 0.7, "r": 0.3, "b": Vector4(0.0, 0.0, 0.8, 0.5), "takes": true, "seed": 72})      # 닳은 바닥
	for i in 9:      # 떨어져 나간 앞 끝
		var u: float = lerpf(x0 + 12.0, x1 - 12.0, (float(i) + d.randf()) / 9.0)
		var r: float = d.randf_range(7.0, 17.0)
		k.put(Kit.S.ROCK, Vector3(u, lip_.x + 2.0, lip_.y - 4.0) - n * d.randf_range(5.0, 12.0), Vector3(r * 1.4, r * 0.7, r * 0.7), Kit.M.CONCRETE, stone(d.randf_range(0.42, 0.66), {"rot": Vector3(d.randf_range(0.0, 60.0), d.randf_range(-20.0, 20.0), d.randf_range(-30.0, 30.0)), "a": Vector4(5.0, 9.0, 0.0, 0.0), "takes": false}))
	k.unfold()
	return plane

# 기운 바닥 위의 한 점. down 은 뒤 끝에서 내려온 거리, up 은 바닥에서 솟은 높이다.
static func at(plane: Dictionary, x: float, down: float, up: float = 0.0) -> Vector3:
	var q: Vector2 = (plane["back"] as Vector2).lerp(plane["lip"], down / float(plane["long"]))
	return Vector3(x, q.x, q.y) + (plane["n"] as Vector3) * up

# 기운 바닥에 실린 네모난 설비 하나. 바닥과 함께 기울었다. x0~x1 이 폭, d0 과 d1 은 뒤 끝에서 내려온 거리, high 는 높이다.
# 윗면과 앞면은 꺾인 면 한 장에, 양 옆은 저마다 한 장에 담는다. 문짝을 doors 장으로 나누고 손잡이를 단다.
func ride(plane: Dictionary, x0: float, x1: float, d0: float, d1: float, high: float, tint: Color, doors: int = 1) -> void:
	var turn := Vector3(float(plane["tilt"]), 0.0, 0.0)
	var n: Vector3 = plane["n"]
	var a: Vector3 = at(plane, 0.0, d0, high)
	var b: Vector3 = at(plane, 0.0, d1, high)
	var c: Vector3 = at(plane, 0.0, d1, 0.0)
	var way: Vector3 = (b - a).normalized()
	var of: int = k.slope(x0 - 2.0, x1 + 2.0, [[a.y, a.z], [b.y, b.z], [c.y, c.z]])
	var body: Dictionary = {"rot": turn, "tint": tint, "wear": 0.6, "r": 1.2, "b": Vector4(0.8, 0.0, 0.0, 0.3), "takes": true}
	k.put(Kit.S.BOX, at(plane, (x0 + x1) * 0.5, (d0 + d1) * 0.5, high * 0.5), Vector3((x1 - x0) * 0.5, (d1 - d0) * 0.5, high * 0.5), Kit.M.PAINT, body)
	var wide: float = (x1 - x0) / float(doors)
	for i in doors:
		var x: float = x0 + wide * (float(i) + 0.5)
		k.put(Kit.S.BOX, at(plane, x, d1 + 0.8, high * 0.5), Vector3(wide * 0.5 - 1.6, 1.0, high * 0.5 - 3.0), Kit.M.PAINT, body.merged({"tint": tint * 1.12, "r": 0.8}, true))
		k.put(Kit.S.BOX, at(plane, x + wide * 0.30, d1 + 2.6, high * 0.46), Vector3(1.2, 1.2, 5.0), Kit.M.STEEL, {"rot": turn, "tint": Parts.BARE * 0.7})
		k.put(Kit.S.BOX, at(plane, x - wide * 0.06, d1 + 1.9, high * 0.76), Vector3(wide * 0.22, 0.5, 3.4), Kit.M.PLAIN, {"rot": turn, "tint": PIT})
	k.unfold()
	for s in [-1.0, 1.0]:
		var side: float = x0 if float(s) < 0.0 else x1
		var eye: float = clampf(side + 620.0 * float(s), float(k.view[0]) - 40.0, float(k.view[1]) + 40.0)
		if (eye - side) * float(s) < 60.0:
			continue
		var low: Vector3 = at(plane, 0.0, d0, 0.0)
		k.fold(Vector2(side, minf(low.z, a.z)), Vector2(side, maxf(b.z, c.z)), minf(a.y, low.y), maxf(b.y, c.y), eye, float(s))
		k.folds[k.folds.size() - 1]["of"] = of
		k.unfold()

# 기운 바닥에 실린 전동기. 방열 핀을 두른 둥근 몸이 받침대에 볼트로 물려 있다. x 는 가운데, half 는 반 길이, r 은 반지름이다.
func motor(plane: Dictionary, x: float, down: float, half: float, r: float, tint: Color) -> void:
	var c: Vector3 = at(plane, x, down, r + 12.0)
	ride(plane, x - half * 0.86, x + half * 0.86, down - r * 0.72, down + r * 0.72, 15.0, tint * 0.72, 1)
	k.barrel(x - half, x + half, c.y, c.z, r)
	var skin_: Dictionary = {"rot": Vector3(0.0, 0.0, 90.0), "tint": tint, "wear": 0.6, "r": 1.4, "b": Vector4(0.8, 0.0, 0.0, 0.3), "takes": true}
	k.put(Kit.S.CYL, c, Vector3(r * 0.90, half * 0.96, r * 0.90), Kit.M.PAINT, skin_)
	for e in [[-1.0, -0.80], [0.80, 1.0], [-0.10, 0.10]]:      # 양 끝과 가운데의 굵은 테
		k.put(Kit.S.CYL, c + Vector3(half * (float(e[0]) + float(e[1])) * 0.5, 0.0, 0.0), Vector3(r * 0.985, half * (float(e[1]) - float(e[0])) * 0.5, r * 0.985), Kit.M.PAINT, skin_.merged({"tint": tint * 0.86}, true))
	var q: float = -half * 0.76
	while q < half * 0.77:      # 방열 핀
		if absf(q) > half * 0.13:
			k.put(Kit.S.CYL, c + Vector3(q, 0.0, 0.0), Vector3(r * 0.965, 1.1, r * 0.965), Kit.M.PAINT, skin_.merged({"tint": tint * 0.92, "r": 0.3}, true))
		q += 7.5
	k.unfold()
	for s in [-1.0, 1.0]:      # 양 끝의 둥근 마구리
		var side: float = x + half * float(s)
		var eye: float = clampf(side + 620.0 * float(s), float(k.view[0]) - 40.0, float(k.view[1]) + 40.0)
		if (eye - side) * float(s) < 60.0:
			continue
		k.fold(Vector2(side, c.z - r), Vector2(side, c.z + r), c.y - r, c.y + r, eye, float(s))
		k.put(Kit.S.CYL, Vector3(side - 1.0 * float(s), c.y, c.z), Vector3(r * 0.985, 1.2, r * 0.985), Kit.M.PAINT, skin_.merged({"tint": tint * 0.7}, true))
		k.put(Kit.S.CYL, Vector3(side + 1.0 * float(s), c.y, c.z), Vector3(r * 0.42, 2.4, r * 0.42), Kit.M.PAINT, skin_.merged({"tint": tint * 0.5}, true))
		k.unfold()

# ── 잔해 ──────────────────────────────────────────────────

# 쏟아진 돌무더기. 디딜 자리로 보이지 않게 위가 뾰족하고, 어둡고, 벽 쪽에 붙는다. x 는 가운데, half 는 반 너비, high 는 높이다.
# o: deep(앞뒤 반 너비 46), tone(1), seed, bars(철근 3)
func spill(x: float, z: float, half: float, high: float, o: Dictionary = {}) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x, half, high))
	var deep: float = float(o.get("deep", 46.0))
	var tone: float = float(o.get("tone", 1.0))
	var ground: float = float(o.get("foot", foot))
	k.card(z + deep * 0.80)
	for e in [[0.0, 0.80, 1.0, 1.0], [-0.44, 0.52, 0.56, 1.1], [0.50, 0.46, 0.44, 1.14]]:
		k.put(Kit.S.HEAP, Vector3(x + half * float(e[0]), ground - high * float(e[2]) * 0.5 + 1.0, z + deep * (float(e[3]) - 1.0)), Vector3(half * float(e[1]), high * float(e[2]) * 0.5 + 1.0, deep * 0.94), Kit.M.CONCRETE, {"tint": rock * 0.92 * tone, "a": Vector4(0.06, 0.10, high * 0.30, 8.0), "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8), "takes": false})
	var n: int = maxi(7, int(half / 5.0))
	for i in n:
		var u: float = lerpf(-0.96, 0.96, (float(i) + d.randf()) / float(n))
		var up: float = high * pow(1.0 - absf(u), 0.9) * d.randf_range(0.10, 0.90)
		var big: float = lerpf(17.0, 6.0, up / maxf(high, 1.0)) * d.randf_range(0.6, 1.3)
		k.put(Kit.S.ROCK, Vector3(x + half * u, ground - up - big * 0.12, z + deep * (0.74 - up / maxf(high, 1.0) * 0.86) * d.randf_range(0.6, 1.0)), Vector3(big * d.randf_range(1.0, 1.5), big * d.randf_range(0.6, 0.9), big), Kit.M.CONCRETE, {"rot": Vector3(d.randf_range(-22.0, 22.0), d.randf_range(-50.0, 50.0), d.randf_range(12.0, 34.0) * (1.0 if d.randf() > 0.5 else -1.0)), "tint": rock * tone * d.randf_range(0.80, 1.60), "a": Vector4(big * 0.5, clampf(big * 0.7, 5.0, 14.0), 0.0, 0.0), "r": 0.8, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.7, 0.4), "takes": false})
	for i in int(o.get("bars", 3)):
		var u: float = d.randf_range(-0.6, 0.6)
		rebar(Vector3(x + half * u, ground - high * (1.0 - absf(u)) * 0.6, z + deep * 0.4), Vector3(u + d.randf_range(-0.6, 0.6), -1.0, 0.3), d.randf_range(20.0, 40.0), 0.9, 0.5)
	k.uncard()

# 쇠줄에 매달린 작업등의 줄. at_ 은 등의 자리와 세기 [x, y, 세기]들이고 세기가 0 이면 깨진 등이다. z 는 줄의 깊이, hang 은 줄이 걸린 높이다.
# cut 은 줄이 끊긴 자리 [x0, x1]들이다. 벽에서 떨어져 매달린 등이라, 번진 빛은 glow 에 모아 등의 깊이에 따로 얹는다(Common.shade_lamp).
func festoon(at_: Array, hang: float, z: float, glow: Array, cut: Array = []) -> void:
	for i in at_.size():
		var x: float = float(at_[i][0])
		var y: float = float(at_[i][1])
		var power: float = float(at_[i][2])
		if i > 0 and not _in(cut, (x + float(at_[i - 1][0])) * 0.5):
			k.card(z)
			p.sag(Vector3(float(at_[i - 1][0]), hang, z), Vector3(x, hang, z), 16.0, 1.2, SOOT * 0.7)
			k.uncard()
		var o: Dictionary = {"col": WHITE, "glass": Color(1.0, 0.975, 0.93), "shine": 9.0, "tint": ASH * 0.9, "rope": true, "inner": 50.0, "outer": 78.0}
		if power > 0.0:
			o["glow"] = glow
		shade_lamp(Vector3(x, y, z), 13.0, power, y - hang - 6.0, o)
		k.card(z)
		globe(Vector3(x, y + 4.4, z), 4.8, power > 0.0, o)      # 갓 밑으로 나온 알. 눈이 등과 같은 높이에 있어 갓 속은 보이지 않는다
		for s in [-1.0, 0.0, 1.0]:      # 알을 싼 쇠망
			k.bar(Kit.S.CYL, Vector3(x + 7.0 * float(s), y - 1.0, z + 3.0), Vector3(x + 2.4 * float(s), y + 12.0, z + 2.0), 0.5, 0.5, Kit.M.PAINT, {"tint": ASH * 0.8})
		k.uncard()

# 천장 밑으로 지나가는 굵은 풍관. 고리마다 조금씩 잘록하고, 매단 띠가 천장 쪽으로 올라간다. from 은 뜯긴 왼쪽 끝, to 는 오른쪽 끝, c 는 가운데 줄의 (y, z)다.
func duct(from: float, to: float, c: Vector2, r: float, straps: Array) -> void:
	var d: RandomNumberGenerator = dice(Vector3(from, c.x, to))
	var skin_: Dictionary = {"rot": Vector3(0.0, 0.0, 90.0), "tint": ASH * 1.15, "wear": 0.45, "r": 2.0, "b": Vector4(0.6, 0.0, 0.0, 0.5), "takes": true}
	k.barrel(from, to, c.x, c.y, r)
	var x: float = from
	while x < to - 6.0:
		var w: float = minf(d.randf_range(150.0, 210.0), to - x)
		k.put(Kit.S.CYL, Vector3(x + w * 0.5, c.x, c.y), Vector3(r * 0.95, w * 0.5 - 1.0, r * 0.95), Kit.M.PAINT, skin_.merged({"tint": ASH * d.randf_range(1.0, 1.25)}, true))
		k.put(Kit.S.CYL, Vector3(x + w, c.x, c.y), Vector3(r, 3.4, r), Kit.M.PAINT, skin_.merged({"tint": ASH * 0.8}, true))
		var q: float = x + 17.0
		while q < x + w - 10.0:
			k.put(Kit.S.CYL, Vector3(q, c.x, c.y), Vector3(r * 0.972, 1.0, r * 0.972), Kit.M.PAINT, skin_)
			q += 17.0
		x += w
	k.unfold()
	k.fold(Vector2(from, c.y - r), Vector2(from, c.y + r), c.x - r, c.x + r, float(k.view[0]) if from - 700.0 < float(k.view[0]) else from - 700.0, -1.0)      # 뜯긴 끝의 검은 속
	k.put(Kit.S.CYL, Vector3(from + 1.2, c.x, c.y), Vector3(r * 0.96, 1.2, r * 0.96), Kit.M.PAINT, skin_)
	k.put(Kit.S.CYL, Vector3(from - 0.4, c.x, c.y), Vector3(r * 0.86, 0.8, r * 0.86), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 90.0), "tint": PIT, "takes": false})
	k.unfold()
	for e in straps:
		k.card(c.y + r * 0.4)
		p.plate(Vector3(float(e) - 2.6, crown.x, c.y + r * 0.30), Vector3(float(e) + 2.6, c.x - r * 0.70, c.y + r * 0.44), ASH * 0.7, 0.6)
		k.uncard()

# 레일 위에 세워 둔 광차. 앞을 이쪽으로 두었다. x 는 가운데, y 는 레일의 윗면, z 는 앞면이다.
func tub(x: float, y: float, z: float, tint: Color) -> void:
	k.mass(Vector3(x - 34.0, y - 56.0, z - 84.0), Vector3(x + 34.0, y - 12.0, z), {"sides": "lrt", "hollow": true, "tol": 10.0})
	k.put(Kit.S.TAPER, Vector3(x, y - 34.0, z - 42.0), Vector3(34.0, 22.0, 42.0), Kit.M.PAINT, {"tint": tint, "wear": 0.75, "r": 1.6, "a": Vector4(1.0, 0.74, 0.0, 0.92), "b": Vector4(0.8, 0.0, 0.0, 0.3)})
	k.block(Vector3(x - 35.0, y - 58.0, z - 85.0), Vector3(x + 35.0, y - 53.0, z + 1.0), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.75, "r": 1.0})
	k.block(Vector3(x - 29.0, y - 55.4, z - 79.0), Vector3(x + 29.0, y - 57.4, z - 6.0), Kit.M.PLAIN, {"tint": PIT * 2.0, "takes": false})
	k.close()
	k.card(z - 1.0)
	k.block(Vector3(x - 25.0, y - 15.0, z - 12.0), Vector3(x + 25.0, y - 9.0, z - 2.0), Kit.M.PAINT, iron(0.7))
	for s in [-1.0, 1.0]:
		k.put(Kit.S.CYL, Vector3(x + 20.0 * float(s), y - 7.0, z - 14.0), Vector3(8.0, 2.6, 8.0), Kit.M.STEEL, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.BARE * 0.5})
	k.uncard()

# ── 막 5 의 빛깔 ───────────────────────────────────────────

# 막 5 는 검정에 가까운 남회색이다. 파기 탈출 세 방에만 아래에서 올라오는 잉걸불빛이 더해진다. 밝기는 0.45 를 넘지 않는다.
const CORE: Color = Color(0.815, 0.838, 1.0)          # 비추는 빛(#e9ecff)
const EMBER: Color = Color(1.0, 0.335, 0.085)         # 잉걸불빛
const SLAG: Color = Color(0.170, 0.172, 0.182)        # 콘크리트
const HULL: Color = Color(0.060, 0.062, 0.070)        # 강판과 철골
const PALE: Color = Color(0.60, 0.61, 0.65)           # 어두운 데에 칠한 글자

# 지금까지 지은 것의 물기를 빼고 푸른 기를 조금 남긴다. 불씨와 등의 유리, 발판의 바랜 흰 칠은 그대로 둔다.
func chill(from: int = 0, marks: int = 0) -> void:
	for i in range(from, k._p.size()):
		var e: Dictionary = k._p[i]
		if int(e["m"]) != Kit.M.GLOW and int(e["m"]) != Kit.M.LAMP:
			e["tint"] = cold(e["tint"])
	for i in range(marks, k._k.size()):
		var q: Dictionary = k._k[i]
		q["col"] = cold(q["col"])

static func cold(t: Color) -> Color:
	var hi: float = maxf(t.r, maxf(t.g, t.b))
	for c in [Parts.SAFETY, Parts.DANGER, Parts.TIP, Parts.LIP]:      # 뜻이 있는 색
		var u: Color = c
		var top: float = maxf(u.r, maxf(u.g, u.b))
		if hi > 0.0001 and absf(t.r / hi - u.r / top) < 0.02 and absf(t.g / hi - u.g / top) < 0.02 and absf(t.b / hi - u.b / top) < 0.02:
			return t
	var v: float = lum(t)
	return Color(v * 0.985, v * 0.995, v * 1.055, t.a)

static func slag(gain: float, o: Dictionary = {}) -> Dictionary:
	return stone(1.0, o.merged({"tint": SLAG * gain}))

static func hull(gain: float, o: Dictionary = {}) -> Dictionary:
	return {"tint": HULL * gain, "wear": 0.55, "r": 0.8, "b": Vector4(0.7, 0.0, 0.0, 0.3), "takes": true}.merged(o, true)

# ── 승강로 ────────────────────────────────────────────────

# 층 문. 벽에 난 네모 구멍 너머로 그 층의 승강장이 깊이 들어가고, 두 문짝이 벌어진 채 멈춰 있다. x 는 가운데, sill 은 문턱, gap 은 문짝 사이의 폭, z 는 벽의 앞면이다.
# 돌려주는 네모를 벽의 gaps 에 넘긴다. 문턱은 벽에서 나오지 않는다. 나오면 디딜 자리로 보인다. gap 이 0 이면 닫힌 문이고, 구멍을 내지 않으므로 빈 네모를 돌려준다.
# o: room(승강장의 왼쪽과 오른쪽. 눈에서 구멍을 지나 보이는 데까지 넓어야 한다), deep(깊이 430), wreck(내려앉은 것. 0 없음, 1 천장 보, 2 천장 판과 잔해), tint(0.6)
const GATE: Vector2 = Vector2(75.0, 176.0)      # 구멍의 반 폭과 높이
func lift_gate(x: float, sill: float, gap: float, z: float, o: Dictionary = {}) -> Rect2:
	var a: float = x - GATE.x
	var b: float = x + GATE.x
	var top: float = sill - GATE.y
	var open: bool = gap > 0.5
	if open:
		var back: float = z - float(o.get("deep", 430.0))
		var room: Array = o.get("room", [a - 24.0, b + 24.0])
		var r0: float = float(room[0])
		var r1: float = float(room[1])
		var c: Dictionary = slag(float(o.get("tint", 0.6)), {"seed": 81})
		k.solid(Vector3(r0, sill, back), Vector3(r1, sill + 16.0, z - 1.0), Kit.M.CONCRETE, c, {"sides": "t"})
		k.solid(Vector3(r0, top - 46.0, back), Vector3(r1, top - 30.0, z - 39.0), Kit.M.CONCRETE, c, {"sides": "b"})
		k.solid(Vector3(a - 4.0, top - 8.0, z - 40.0), Vector3(b + 4.0, top, z - 2.0), Kit.M.CONCRETE, c, {"sides": "b"})
		k.solid(Vector3(r0 - 10.0, top - 60.0, back - 16.0), Vector3(r1 + 10.0, sill + 30.0, back), Kit.M.CONCRETE, c, {"sides": ""})
		var kind: int = int(o.get("wreck", 0))
		if kind > 0:      # 불빛 앞에서 검은 윤곽으로 보인다
			var way: float = -1.0 if x < 640.0 else 1.0
			var far: float = z - (z - back) * 0.55
			var mid: float = 640.0 + (x - 640.0) * (1300.0 - far) / (1300.0 - z)
			k.card(far)
			if kind == 1:      # 한쪽이 내려앉은 천장 보와 배선
				p.beam(Vector3(mid - 96.0 * way, sill + 4.0, far), Vector3(mid + 70.0 * way, top - 34.0, far), 6.0, 5.0, HULL * 0.6, 0.6, 0.0, 1.2, 1.5)
				p.rope(Vector3(mid - 10.0 * way, top - 34.0, far), Vector3(mid - 26.0 * way, sill - 74.0, far), 1.4, HULL * 0.5)
			elif kind == 2:      # 줄 하나에 매달려 기운 천장 판과 바닥의 잔해
				p.rope(Vector3(mid + 34.0 * way, top - 34.0, far), Vector3(mid + 40.0 * way, top + 22.0, far), 1.4, HULL * 0.5)
				k.put(Kit.S.BOX, Vector3(mid + 6.0 * way, top + 34.0, far), Vector3(52.0, 3.0, 3.0), Kit.M.PAINT, hull(0.6, {"rot": Vector3(0.0, 0.0, -17.0 * way)}))
				for q in [[-52.0, 15.0, 30.0, 14.0], [-14.0, 9.0, 24.0, -9.0], [30.0, 12.0, 34.0, 6.0]]:
					k.put(Kit.S.ROCK, Vector3(mid + float(q[0]) * way, sill - float(q[1]) * 0.6, far), Vector3(float(q[2]), float(q[1]), 8.0), Kit.M.CONCRETE, slag(0.4, {"rot": Vector3(0.0, 0.0, float(q[3])), "a": Vector4(5.0, 10.0, 0.0, 0.0)}))
			k.uncard()
	# 벌어진 문짝
	for s in [-1.0, 1.0]:
		var in_: float = x + gap * 0.5 * float(s)
		var out: float = x + GATE.x * float(s)
		if absf(out - in_) < 3.0:
			continue
		var c0: float = minf(in_, out)
		var c1: float = maxf(in_, out)
		var f0: float = z - 18.0 if open else z - 1.0
		k.mass(Vector3(c0, top, f0), Vector3(c1, sill, f0 + 7.0), {"sides": ("r" if float(s) < 0.0 else "l") if open else "", "hollow": true})
		k.block(Vector3(c0, top, f0), Vector3(c1, sill, f0 + 6.0), Kit.M.PAINT, hull(1.6, {"seed": 83}))
		if c1 - c0 > 16.0:
			k.block(Vector3(c0 + 5.0, top + 12.0, f0 + 5.0), Vector3(c1 - 5.0, sill - 90.0, f0 + 7.0), Kit.M.PAINT, hull(1.35, {"r": 1.6, "seed": 84}))
			k.block(Vector3(c0 + 5.0, sill - 82.0, f0 + 5.0), Vector3(c1 - 5.0, sill - 10.0, f0 + 7.0), Kit.M.PAINT, hull(1.35, {"r": 1.6, "seed": 85}))
		k.close()
	# 문틀
	k.card(z + 6.0)
	k.block(Vector3(a - 17.0, top - 25.0, z - 4.0), Vector3(b + 17.0, top + 1.0, z + 8.0), Kit.M.PAINT, hull(1.5, {"seed": 86}))
	for e in [[a - 17.0, a + 1.0], [b - 1.0, b + 17.0]]:
		k.block(Vector3(float(e[0]), top, z - 4.0), Vector3(float(e[1]), sill + 8.0, z + 7.0), Kit.M.PAINT, hull(1.3, {"seed": 87}))
	k.uncard()
	return Rect2(a, top, GATE.x * 2.0, GATE.y) if open else Rect2()

# 멈춰 선 승강기 카. 지붕이 밟는 자리다. 문은 다 닫히지 못하고 gap 만큼 벌어져 있고, 그 틈으로 불 꺼진 속이 보인다. 매단 줄은 지붕의 뒤쪽 보에서 위로 간다.
# 문이 활짝 열린 환한 칸으로 두면 타고 나가는 출구로 보인다. 속의 등은 power 로 켜고, 0 이면 꺼진 등이다.
# x0 x1 은 지붕의 양 끝이고 몸통은 eave 만큼 안에 있다. roof_ 는 지붕의 윗면, low 는 바닥의 아랫면, up 은 줄이 올라가는 높이, see 는 보이는 쪽 옆면("l" 이나 "r")이다.
func lift_car(x0: float, x1: float, roof_: float, low: float, z0: float, z1: float, up: float, see: String, power: float, group: int, gap: float = 26.0, eave: float = 15.0) -> void:
	var a: float = x0 + eave
	var b: float = x1 - eave
	var mid: float = (x0 + x1) * 0.5
	k.mass(Vector3(x0, roof_, z0), Vector3(x1, roof_ + 13.0, z1), {"sides": "tb" + see})
	k.block(Vector3(x0, roof_, z0), Vector3(x1, roof_ + 13.0, z1 - 1.0), Kit.M.PAINT, hull(1.9, {"seed": 91}))
	lip(x0 + 1.0, x1 - 1.0, roof_, 3.6, z1)
	k.close()
	k.solid(Vector3(a, low - 13.0, z0), Vector3(b, low, z1 - 6.0), Kit.M.PAINT, hull(1.5, {"seed": 92}), {"sides": "tb" + see})
	k.mass(Vector3(a, roof_ + 13.0, z0 - 6.0), Vector3(b, low - 13.0, z0 + 4.0), {"sides": ""})      # 뒷벽. 세 쪽의 판과 손잡이
	k.block(Vector3(a, roof_ + 13.0, z0 - 6.0), Vector3(b, low - 13.0, z0), Kit.M.PAINT, hull(1.7, {"seed": 94}))
	var third: float = (b - a - 20.0) / 3.0
	for i in 3:
		k.block(Vector3(a + 10.0 + third * float(i) + 2.0, roof_ + 40.0, z0 - 0.4), Vector3(a + 10.0 + third * float(i + 1) - 2.0, low - 26.0, z0 + 1.6), Kit.M.PAINT, hull(2.0, {"r": 1.6, "seed": 95 + i}))
	k.bar(Kit.S.CYL, Vector3(a + 16.0, low - 74.0, z0 + 3.0), Vector3(b - 16.0, low - 74.0, z0 + 3.0), 1.8, 1.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.7})
	k.close()
	for e in [[a, a + 8.0], [b - 8.0, b]]:      # 옆벽
		k.solid(Vector3(float(e[0]), roof_ + 13.0, z0), Vector3(float(e[1]), low - 13.0, z1 - 8.0), Kit.M.PAINT, hull(2.0, {"seed": 93}), {"sides": "lr"})
	k.card(z1 - 8.0)      # 앞쪽 문 두 짝. 오른쪽 짝은 레일에서 빠져 조금 기울었다
	for e in [[a, mid - gap * 0.5, 0.0], [mid + gap * 0.5, b, -1.1]]:
		var c := Vector3((float(e[0]) + float(e[1])) * 0.5, (roof_ + low + 10.0) * 0.5, z1 - 11.0)
		var half := Vector2((float(e[1]) - float(e[0])) * 0.5, (low - roof_ - 34.0) * 0.5)
		var turn := Vector3(0.0, 0.0, float(e[2]))
		k.put(Kit.S.BOX, c, Vector3(half.x, half.y, 3.0), Kit.M.PAINT, hull(1.25, {"seed": 96, "rot": turn}))
		for q in [[-0.5, 0.42], [0.47, 0.40]]:      # 문짝에 눌러 새긴 판
			k.put(Kit.S.BOX, c + Vector3(0.0, half.y * float(q[0]), 3.0), Vector3(half.x - 6.0, half.y * float(q[1]), 0.8), Kit.M.PAINT, hull(1.05, {"r": 1.6, "seed": 98, "rot": turn}))
	k.block(Vector3(a, roof_ + 13.0, z1 - 14.0), Vector3(b, roof_ + 25.0, z1 - 7.0), Kit.M.PAINT, hull(1.7, {"seed": 97}))
	k.uncard()
	k.card(z0 + 3.0)      # 조작반
	k.block(Vector3(b - 34.0, low - 118.0, z0 + 1.0), Vector3(b - 18.0, low - 72.0, z0 + 4.0), Kit.M.PAINT, hull(1.2))
	k.uncard()
	k.card(-60.0)      # 바닥 밑에 늘어진 이동 전선. 카를 따라 오르내리던 것이다
	p.sag(Vector3(a + 34.0, low + 1.0, -62.0), Vector3(a + 78.0, low + 1.0, -62.0), 176.0, 2.2, HULL * 0.9)
	k.uncard()
	# 매다는 틀. 양옆의 기둥과 지붕 뒤쪽의 보, 거기서 올라가는 줄 넷
	var zc: float = z0 + 30.0
	k.card(zc + 6.0)
	for e in [a - 7.0, b + 7.0]:
		p.beam(Vector3(float(e), low + 8.0, zc), Vector3(float(e), roof_ - 20.0, zc), 6.0, 5.0, HULL * 1.5, 0.6, 0.0, 1.4, 1.8)
	p.beam(Vector3(a - 14.0, roof_ - 18.0, zc), Vector3(b + 14.0, roof_ - 18.0, zc), 8.0, 6.0, HULL * 1.6, 0.6, 90.0, 1.4, 1.8)
	for i in 4:
		var rx: float = mid + (float(i) - 1.5) * 11.0
		p.rope(Vector3(rx, up, zc), Vector3(rx, roof_ - 26.0, zc), 1.7, Parts.BARE * 0.34)
		k.block(Vector3(rx - 3.0, roof_ - 34.0, zc - 3.0), Vector3(rx + 3.0, roof_ - 24.0, zc + 3.0), Kit.M.PAINT, hull(2.0))
	k.uncard()
	if power > 0.0:
		k.card(z0 + 74.0)
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.block(Vector3(mid - 34.0, roof_ + 13.0, z0 + 54.0), Vector3(mid + 34.0, roof_ + 17.0, z0 + 74.0), Kit.M.LAMP, {"tint": Color(0.93, 0.95, 1.0), "b": Vector4(minf(power * 0.06, 6.0), 0.0, 0.0, 0.0)})
		k.kind = keep
		k.uncard()
		k.rect_light(Vector3(mid, roof_ + 18.0, z0 + 64.0), Vector3(32.0, 0.0, 0.0), Vector3(0.0, 0.0, 9.0), Vector3(0.0, 1.0, 0.0), CORE, power, 62.0, 88.0, group)

# 떨어져 부서진 승강기 카. 한쪽으로 기울었고 지붕이 가운데로 주저앉았다. 벌어진 문틈으로 속에서 타는 불씨가 보인다. x 는 가운데, half 는 반 폭, high 는 남은 높이다.
# 지붕이 꺾이고 그 위에 보가 가로누워 있어서 디딜 자리로 보이지 않는다. 불빛은 부르는 쪽이 지붕 앞에 따로 놓는다.
func car_wreck(x: float, ground: float, half: float, high: float, z: float, lean: float = -5.0) -> void:
	var a: float = deg_to_rad(lean)
	var on := func(u: float, v: float, d: float) -> Vector3:      # 카의 가로와 높이로 적은 자리
		return Vector3(x + half * u * cos(a) + high * v * sin(a), ground - high * v * cos(a) + half * u * sin(a), d)
	k.card(z - 34.0)
	k.put(Kit.S.BOX, on.call(0.0, 0.48, z - 36.0), Vector3(half * 0.95, high * 0.50, 1.6), Kit.M.PAINT, hull(1.5, {"rot": Vector3(0.0, 0.0, lean), "seed": 98}))
	k.uncard()
	k.card(z + 4.0)
	for e in [[-0.70, 0.48, 0.29, 0.50, -1.5, 1.7], [0.66, 0.42, 0.33, 0.46, 4.0, 1.5]]:      # 앞판 두 쪽
		k.put(Kit.S.BOX, on.call(float(e[0]), float(e[1]), z), Vector3(half * float(e[2]), high * float(e[3]), 2.4), Kit.M.PAINT, hull(float(e[5]), {"rot": Vector3(0.0, 0.0, lean + float(e[4])), "r": 1.2, "seed": 99}))
		k.put(Kit.S.BOX, on.call(float(e[0]), float(e[1]) + 0.02, z + 2.6), Vector3(half * float(e[2]) - 7.0, high * float(e[3]) - 14.0, 1.2), Kit.M.PAINT, hull(float(e[5]) * 0.8, {"rot": Vector3(0.0, 0.0, lean + float(e[4])), "r": 1.6, "seed": 100}))
	k.put(Kit.S.BOX, on.call(-0.17, 0.40, z - 3.0), Vector3(half * 0.16, high * 0.44, 1.6), Kit.M.PAINT, hull(1.3, {"rot": Vector3(0.0, 0.0, lean + 10.0), "seed": 101}))      # 틀에서 빠진 문짝
	k.uncard()
	k.card(z + 8.0)      # 주저앉은 지붕과 그 위에 가로누운 보
	k.put(Kit.S.BOX, on.call(-0.52, 0.97, z - 6.0), Vector3(half * 0.58, 5.0, 13.0), Kit.M.PAINT, hull(1.9, {"rot": Vector3(0.0, 0.0, lean + 8.0), "r": 1.4, "seed": 102}))
	k.put(Kit.S.BOX, on.call(0.52, 0.90, z - 6.0), Vector3(half * 0.60, 5.0, 13.0), Kit.M.PAINT, hull(1.7, {"rot": Vector3(0.0, 0.0, lean - 9.0), "r": 1.4, "seed": 103}))
	p.beam(on.call(-0.86, 1.30, z), on.call(0.62, 1.02, z), 7.0, 5.0, HULL * 1.5, 0.6, 90.0, 1.4, 1.8)
	k.uncard()

# 벽에서 나온 받침보. 벽에 밑판을 볼트로 박은 H 형강이 앞으로 나오고, 비스듬한 버팀대가 밑에서 받친다. 그 위에 무너진 판이 얹힌다.
func perch(xs: Array, top: float, wall_: float, front: float, drop: float = 74.0) -> void:
	for e in xs:
		var x: float = float(e)
		var was: int = k._p.size()
		bar(Vector3(x, top + 7.0, wall_), Vector3(x, top + 7.0, front), 4.0, 6.0, HULL * 1.5)
		bar(Vector3(x, top + drop, wall_ + 1.0), Vector3(x, top + 12.0, front - 34.0), 2.6, 3.4, HULL * 1.4)
		settle(was)
		k.card(wall_ + 4.0)
		k.block(Vector3(x - 9.0, top - 2.0, wall_ - 1.0), Vector3(x + 9.0, top + drop + 10.0, wall_ + 3.0), Kit.M.PAINT, hull(1.3))
		k.uncard()

# 안내 레일. 벽에서 나온 받침이 T 자 쇠를 붙들고 승강로의 끝에서 끝까지 간다. warp 아래로는 열에 휘었다.
func guide(x: float, top: float, low: float, wall_: float, z: float, holds: Array, warp: float = 1e9, r: float = 5.0) -> void:
	k.card(z)
	var y: float = top
	var from := Vector3(x, top, z)
	while y < low - 0.5:
		var to_y: float = minf(y + (240.0 if y < warp else 74.0), low)
		if y < warp:
			to_y = minf(to_y, maxf(warp, y + 1.0)) if warp < low else to_y
		var off: float = 0.0 if to_y <= warp else 7.0 * sin((to_y - warp) * 0.019 + x)
		var to := Vector3(x + off, to_y, z)
		p.beam(from, to + (to - from).normalized() * 1.0, r, r * 0.9, HULL * 1.5, 0.6, 0.0, 1.8, 1.8)
		from = to
		y = to_y
	k.uncard()
	var was: int = k._p.size()
	for e in holds:
		bar(Vector3(x - 9.0, float(e), wall_), Vector3(x - 9.0, float(e), z), 1.6, 5.0, HULL * 1.1)
		bar(Vector3(x + 9.0, float(e), wall_), Vector3(x + 9.0, float(e), z), 1.6, 5.0, HULL * 1.1)
	settle(was)
	k.card(z + 2.0)
	for e in holds:
		k.block(Vector3(x - 13.0, float(e) - 5.0, z - 4.0), Vector3(x + 13.0, float(e) + 5.0, z + 1.0), Kit.M.PAINT, hull(1.3))
	k.uncard()

# 끊어진 굵은 줄. 위에서 곧게 내려와 끝에서 말리고 가닥이 풀렸다.
func snapped(x: float, top: float, low: float, z: float, curl: float) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x, low, z))
	k.card(z)
	var at_ := Vector3(x, low - 170.0, z)
	p.rope(Vector3(x, top, z), at_, 2.4, HULL * 1.0)
	var way: float = PI * 0.5
	for i in 9:
		way += curl * 0.012 * (float(i) * 0.55 + 0.3)
		var to: Vector3 = at_ + Vector3(cos(way), sin(way), 0.0) * 21.0
		p.rope(at_, to, 2.4, HULL * 1.0)
		k.put(Kit.S.BALL, to, Vector3(2.4, 2.4, 2.4), Kit.M.ROPE, {"tint": HULL})
		at_ = to
	for i in 6:
		var a: float = way + d.randf_range(-0.9, 0.9)
		var to: Vector3 = at_ + Vector3(cos(a), sin(a), d.randf_range(-0.3, 0.3)) * d.randf_range(12.0, 26.0)
		p.rope(at_, to, 0.6, HULL * 1.6)
	k.uncard()

# 잔해 더미 속에서 타는 불씨. spill 로 쌓은 더미 앞에 겹쳐 부른다. 빛은 위로 올라가 벽을 핥는다.
func embers(x: float, z: float, half: float, high: float, power: float, group: int, o: Dictionary = {}) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x, z, high))
	var ground: float = float(o.get("foot", foot))
	k.card(z + float(o.get("deep", 46.0)) * 0.80)
	var keep: int = k.kind
	k.kind = Kit.LENS
	for i in int(half * 0.16):
		var u: float = d.randf_range(-0.8, 0.8)
		var up: float = high * (1.0 - absf(u)) * d.randf_range(0.08, 0.62)
		var r: float = d.randf_range(1.2, 3.2)
		k.put(Kit.S.ROCK, Vector3(x + half * u, ground - up, z + float(o.get("deep", 46.0)) * 0.62), Vector3(r * d.randf_range(1.2, 2.6), r, r), Kit.M.LAMP, {"rot": Vector3(0.0, 0.0, d.randf_range(-40.0, 40.0)), "tint": Color(1.0, 0.26, 0.05), "a": Vector4(r * 0.4, 4.0, 0.0, 0.0), "b": Vector4(d.randf_range(0.10, 0.42), 0.0, 0.0, 0.0)})
	k.kind = keep
	k.uncard()
	if power > 0.0:
		k.rect_light(Vector3(x, ground - high * 0.55, z + float(o.get("deep", 46.0)) * 0.9), Vector3(half * 0.5, 0.0, 0.0), Vector3(0.0, 0.0, 16.0), Vector3(0.0, -0.95, -0.30), EMBER, power, 60.0, 88.0, group)

# ── 내려앉은 통로 ─────────────────────────────────────────

# 천장에서 내려온 봉에 매달린 배선 통로. a 와 b 는 두 끝의 (x, y)이고, 기울어 있으면 낮은 쪽의 봉이 끊긴 것이다. rods 는 봉이 달린 [x, 천장의 y]들이다.
# 전선 셋이 통로에 얹혀 가고, 끊긴 끝에서는 늘어진다. loose 는 늘어진 길이다(0 이면 늘어지지 않는다). 발판으로 보이지 않게 얇고 어둡게 둔다.
func hung_tray(a: Vector2, b: Vector2, z: float, rods: Array, loose: float = 0.0) -> void:
	var way: Vector2 = (b - a).normalized()
	var down := Vector2(-way.y, way.x)
	k.card(z + 14.0)
	for s in [-13.0, 13.0]:
		k.bar(Kit.S.BOX, Vector3(a.x, a.y, z + float(s)), Vector3(b.x, b.y, z + float(s)), 6.0, 1.4, Kit.M.PAINT, hull(2.6, {"seed": 111}))
	var n: int = int((b - a).length() / 30.0)
	for i in n + 1:
		var q: Vector2 = a.lerp(b, float(i) / float(n))
		k.block(Vector3(q.x - 1.6, q.y + 1.0, z - 13.0), Vector3(q.x + 1.6, q.y + 3.0, z + 13.0), Kit.M.PAINT, hull(1.4))
	for i in 3:
		var off: float = (float(i) - 1.0) * 7.0
		p.rope(Vector3(a.x, a.y - 2.6, z + off), Vector3(b.x, b.y - 2.6, z + off) + Vector3(0.0, -2.0, 0.0), 3.2, HULL * (0.7 + 0.3 * float(i)))
		if loose > 0.0:
			var end: Vector2 = b if b.y > a.y else a
			var out: float = 1.0 if b.y > a.y else -1.0
			var r0 := Vector3(end.x, end.y - 2.6, z + off)
			var r1 := r0 + Vector3(out * (15.0 + 6.0 * float(i)), loose * (0.34 + 0.08 * float(i)), 0.0)
			var r2 := r1 + Vector3(out * (3.0 - 4.0 * float(i)), loose * (0.60 - 0.13 * float(i)), 0.0)
			p.rope(r0, r1, 2.4, HULL * 0.8)
			p.rope(r1, r2, 2.4, HULL * 0.8)
	for e in rods:
		var x: float = float(e[0])
		var y: float = lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
		k.block(Vector3(x - 1.4, float(e[1]), z - 1.4), Vector3(x + 1.4, y + 5.0, z + 1.4), Kit.M.PAINT, hull(1.6))
		k.block(Vector3(x - 5.0, y + 3.0, z - 15.0), Vector3(x + 5.0, y + 6.0, z + 15.0), Kit.M.PAINT, hull(1.6))
	k.uncard()

# 천장에 붙은 긴 등. half 는 반 길이다. power 가 0 이면 꺼진 등이고, drop 을 적으면 한쪽 봉이 끊겨 그만큼 내려와 매달려 있다.
func tube_lamp(x: float, lid: float, z: float, half: float, power: float, group: int, drop: float = 0.0) -> void:
	var y: float = lid + 16.0
	k.card(z + 9.0)
	var a := Vector3(x - half, y, z)
	var b := Vector3(x + sqrt(maxf(half * half * 4.0 - drop * drop, 1.0)) - half, y + drop, z)
	k.block(Vector3(a.x + 9.0, lid - 1.0, z - 1.2), Vector3(a.x + 11.4, y, z + 1.2), Kit.M.PAINT, hull(1.6))
	if drop <= 0.0:
		k.block(Vector3(b.x - 11.4, lid - 1.0, z - 1.2), Vector3(b.x - 9.0, y, z + 1.2), Kit.M.PAINT, hull(1.6))
	k.bar(Kit.S.BOX, a, b, 4.0, 8.0, Kit.M.PAINT, hull(2.0))
	if power > 0.0:
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.block(Vector3(a.x + 4.0, y + 3.6, z - 5.0), Vector3(b.x - 4.0, y + 6.0, z + 5.0), Kit.M.LAMP, {"tint": Color(0.93, 0.95, 1.0), "b": Vector4(6.0, 0.0, 0.0, 0.0)})
		k.kind = keep
	k.uncard()
	if power > 0.0:
		k.rect_light(Vector3(x, y + 7.0, z), Vector3(half - 5.0, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 1.0, 0.0), CORE, power, 60.0, 86.0, group)

# 바닥판이 꺼진 자리에 남은 통로. 양쪽 바닥판의 끝에 걸친 두 보 위에 격자 바닥이 놓였다. 밑의 불빛이 격자 사이로 올라온다.
func catwalk(x0: float, x1: float, y: float, z0: float, z1: float) -> void:
	_deck(x0, x1, y, z0, z1, {})
	for z in [z1 - 11.0, z0 + 7.0]:
		k.card(float(z) + 5.0)
		p.beam(Vector3(x0 - 1.0, y + 15.0, float(z)), Vector3(x1 + 1.0, y + 15.0, float(z)), 8.0, 5.0, HULL * 1.7, 0.6, 90.0, 1.4, 1.8)
		k.uncard()

# 바닥판이 뜯겨 나간 끝. x 는 끝의 자리, way 는 빈 쪽(1 오른쪽, -1 왼쪽)이다. 부서진 콘크리트가 울퉁불퉁하고 철근이 삐져나온다. 바닥판의 덩어리가 열려 있을 때 부른다.
func torn_edge(x: float, way: float, y: float, thick: float, z0: float, z1: float) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x, y, way))
	var z: float = z0
	while z < z1 - 6.0:
		var w: float = d.randf_range(18.0, 34.0)
		k.put(Kit.S.ROCK, Vector3(x - 5.0 * way + d.randf_range(-3.0, 4.0) * way, y + thick * d.randf_range(0.50, 0.62), z + w * 0.5), Vector3(d.randf_range(8.0, 13.0), thick * 0.46, w * 0.56), Kit.M.CONCRETE, slag(d.randf_range(0.7, 1.0), {"rot": Vector3(0.0, d.randf_range(-12.0, 12.0), d.randf_range(-7.0, 7.0)), "a": Vector4(5.0, 11.0, 0.0, 0.0), "seed": int(d.randi() & 255)}))
		z += w

# 더미에 박힌 바닥판 조각들. 두꺼운 판이 저마다 다른 쪽으로 기울어 있고 부러진 데서 철근이 나왔다. bits 는 [x, y, 반 폭, 기운 각도]들, z 는 깊이다.
func shards(bits: Array, z: float, tone: float = 0.8) -> void:
	var d: RandomNumberGenerator = dice(Vector3(float(bits[0][0]), z, 5.0))
	k.card(z + 16.0)
	for e in bits:
		var w: float = float(e[2])
		var turn: float = float(e[3])
		var c := Vector3(float(e[0]), float(e[1]), z)
		k.put(Kit.S.RAGGED, c, Vector3(w, 9.0, 16.0), Kit.M.CONCRETE, slag(tone * d.randf_range(0.8, 1.15), {"rot": Vector3(0.0, 0.0, turn), "a": Vector4(9.0, 8.0, 1.0, 0.0), "wear": 0.8, "seed": int(d.randi() & 255)}))
		var a: float = deg_to_rad(turn)
		for s in [-1.0, 1.0]:
			if d.randf() < 0.7:
				var tip: Vector3 = c + Vector3(cos(a), sin(a), 0.0) * (w - 4.0) * float(s)
				rebars(tip + Vector3(0.0, -3.0, -10.0), tip + Vector3(0.0, 3.0, 12.0), Vector3(cos(a) * float(s), sin(a) * float(s) + 0.2, 0.0), 26.0, 3, 0.9, 0.7)
	k.uncard()
