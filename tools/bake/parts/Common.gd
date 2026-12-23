extends RefCounted

# 야외와 지하의 부품이 함께 쓰는 것. Street.gd, Rail.gd, Water.gd, Ruin.gd 가 이 파일을 물려받는다.
#
# 자리는 월드 좌표다. x 와 y 는 게임의 자리와 같고(y 는 아래가 +), z 는 보는 사람 쪽이 +, 요원은 z = 0 에 선다.
# 부품마다 땅이나 벽에 어떻게 붙어 있는지까지 만든다. 그래서 y 는 물건이 선 땅이고, z 는 물건이 붙은 벽면인 것이 많다.
# 1 m 는 32px 다.
#
# 카메라가 지나갈 때 원근이 맞으려면 도형마다 어느 깊이의 그림에 담을지를 정해야 한다(Kit.gd 머리말). 부품은 짓고 난 도형을 settle 로 알아서 나누므로
# 부르는 쪽은 card 나 mass 로 다시 감싸지 않는다. 방에서 k 로 따로 짓는 것만 스스로 묶는다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")

const GLASS: Color = Color(1.0, 0.479, 0.133)         # 나트륨등의 유리(#ffb866)
const AMBER: Color = Color(1.0, 0.60, 0.33)           # 나트륨등이 비추는 빛. 유리색 그대로 비추면 벽의 채도가 0.45 를 넘으므로 물을 뺐다
const COLD: Color = Color(0.56, 0.76, 1.0)            # 막 1 의 찬 등
const LIP: Color = Color(0.56, 0.545, 0.505)          # 바랜 흰 칠. 움직이지 않는 바닥과 발판의 앞 모서리에만 칠한다
const DARK: Color = Color(0.070, 0.076, 0.077)        # 바깥에 오래 선 철물의 칠
const DEEP: Color = Color(0.040, 0.043, 0.044)        # 발판 아래처럼 뒤로 물러나야 하는 철물
const WOOD: Color = Color(0.165, 0.136, 0.102)
const RUSTY: Color = Color(0.135, 0.094, 0.066)
const DULL: Dictionary = {"tint": Color(0.028, 0.028, 0.029), "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)}      # 빛을 먹는 검은 것. M.PLAIN 에 쓴다
const SOOTY: Dictionary = {"tint": Color(0.058, 0.055, 0.050), "wear": 0.0, "r": 0.3, "b": Vector4(0.0, 0.0, 1.0, 0.8)}      # 기름때와 물때로 검어진 콘크리트의 윗면. 밟지 못하는 넓은 윗면에 덮는다. M.CONCRETE 에 쓴다
const HOLE: Dictionary = {"tint": Color(0.004, 0.004, 0.005), "takes": false, "r": 0.1, "b": Vector4(0.0, 0.0, 0.0, 1.0)}      # 속이 들여다보이지 않는 구멍

var k: RefCounted = null
var p: RefCounted = null

func _init(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)

# 자리에서 씨앗을 뽑는 주사위. 같은 부품도 놓는 자리마다 다르게 낡고, 다른 부품을 더해도 이미 놓은 것이 바뀌지 않는다.
func dice(at: Vector3) -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = hash(Vector3i(at.round()))
	return out

# ── 깊이로 나누기 ─────────────────────────────────────────

# 덩어리를 열고 닫는다. k.mass 와 달리 다른 덩어리 속에서 불러도 닫으면 바깥 것으로 돌아간다.
var _outer: Array[int] = []

func _open(lo: Vector3, hi: Vector3, o: Dictionary = {}) -> int:
	_outer.append(k._own)
	return k.mass(lo, hi, o)

func _shut() -> void:
	k._own = _outer.pop_back()

# 부품 하나를 짓고 난 뒤, from 번째부터의 도형을 그림에 나눠 담는다. 이미 묶인 도형은 건드리지 않으므로 부품이 다른 부품을 불러도 된다.
#   앞뒤로 뻗은 가는 것(까치발, 벽에서 나온 팔, 비스듬한 판)은 접힌 면으로 놓는다. x 가 같은 것끼리 한 장에 모은다.
#   옆면이나 윗면이 눈에 띄게 보이는 상자는 덩어리로 만든다. 그 윗면에 납작하게 놓인 것도 그 덩어리에 든다.
#   나머지에서 넓은 것은 제 깊이를 갖고, 작은 것은 맞닿은 넓은 것의 깊이를 따른다. 그래서 문짝에 달린 손잡이가 문에서 미끄러지지 않는다.
# 벽을 뚫는 부품은 hole(벽에 난 구멍의 네모), z(벽의 앞면), deep(굴의 깊이)도 적는다. 굽은 안쪽 벽은 면으로 나눌 수 없으므로,
# 앞뒤로 40px 넘게 이어지거나 벽보다 뒤에 있는 것을 바로 앞에서 본 원근 그림 한 장에 담아 벽보다 조금 뒤에 둔다. 그림은 구멍보다 사방으로 넓어서 카메라가 비켜서도 테두리에 틈이 나지 않는다.
func settle(from: int, hole: Rect2 = Rect2(), z: float = 0.0, deep: float = 0.0) -> void:
	var cave: Array[int] = []
	var seats: Array = []      # 그림의 깊이들. [깊이, 화면에서 차지하는 네모]
	var tops: Array = []       # 윗면을 굽는 덩어리들. [번호, 상자]
	var arms: Array = []
	var rest: Array = []
	var loose: Array = []
	for i in range(from, k._p.size()):
		var e: Dictionary = k._p[i]
		if int(e["own"]) >= 0 or int(e["fold"]) >= 0 or not is_nan(float(e["z"])):
			continue
		var b: AABB = k._bounds(e)
		if hole.size.x > 0.0 and (b.size.z >= 40.0 or b.end.z < z - 3.0):
			cave.append(i)
			continue
		var sides: String = _sides(e, b)
		if sides == "":
			loose.append([i, b])
			continue
		var soft: bool = int(e["s"]) in [Kit.S.HBEAM, Kit.S.CHANNEL, Kit.S.ANGLE, Kit.S.WAVE, Kit.S.RAGGED, Kit.S.ROCK]
		var m: int = _open(b.position + Vector3.ONE * 0.05, b.end - Vector3.ONE * 0.05, {"sides": sides, "tol": 8.0 if soft else 3.0, "hollow": int(e["s"]) == Kit.S.GRATE})
		_shut()
		e["own"] = m
		e["z"] = b.end.z - 0.05
		seats.append([b.end.z - 0.05, Rect2(b.position.x, b.position.y, b.size.x, b.size.y)])
		if sides.contains("t"):
			tops.append([m, b])
	for one in loose:
		var i: int = one[0]
		var b: AABB = one[1]
		var e: Dictionary = k._p[i]
		var on: int = _lying(b, tops)
		if on >= 0:
			e["own"] = int(tops[on][0])
			e["z"] = (tops[on][1] as AABB).end.z - 0.05
			continue
		var arm: Array = _arm(e, b)
		if not arm.is_empty():
			arm.append(i)
			arms.append(arm)
			continue
		# 둥근 것은 테두리가 가운데에, 배가 앞 끝에 있다. 보이는 면의 평균 깊이로 놓는다
		rest.append([lerpf((e["at"] as Vector3).z, b.end.z, 0.6) if Kit.ROUND.has(int(e["s"])) else b.end.z, Rect2(b.position.x, b.position.y, b.size.x, b.size.y), i])
	_stack(_ringed(rest, _lean(arms)), seats)
	if not cave.is_empty():
		var back: float = z - clampf(deep * 0.3, 12.0, 60.0)
		var wide: Rect2 = hole.grow(26.0)
		k.fold(Vector2(wide.position.x, back), Vector2(wide.end.x, back), wide.position.y, wide.end.y)
		for i in cave:
			k._p[i]["fold"] = k.folds.size() - 1
		k.unfold()

# 접힌 면을 연다. k.unfold() 로 닫는다. 앞 끝이 옆으로 기운 면은 기운 쪽의 반대편에서 보아야 넓게 보인다.
# 도구는 눈자리를 적지 않으면 늘 오른쪽에서 보므로, 오른쪽으로 기운 팔은 몇 px 너비로 구워졌다가 늘어나 뭉개진다.
func _plane(a: Vector2, b: Vector2, y0: float, y1: float) -> void:
	var tilt: float = (a.x - b.x) * (1.0 if a.y >= b.y else -1.0)
	var eye: float = NAN
	if absf(tilt) > 2.0 and absf(tilt) < absf(a.y - b.y) * 1.05:
		eye = clampf((a.x + b.x) * 0.5 - signf(tilt) * (k.half.x - 20.0), float(k.view[0]), float(k.view[1]))
	k.fold(a, b, y0, y1, eye)

# 앞뒤로 뻗은 가늘거나 얇은 것이면 [앞 끝(x, z), 뒤 끝(x, z), 위, 아래] 를, 아니면 빈 배열을 돌려준다.
func _arm(e: Dictionary, b: AABB) -> Array:
	const REACH: float = 14.0      # 앞뒤로 이보다 길어야 한다
	if b.size.z < REACH:
		return []
	var q := Basis(e["q"] as Quaternion)
	var h: Vector3 = e["h"]
	# 옆으로 지나는 관에 끼운 테와 띠. 보이는 것은 옆면이 아니라 앞에서 본 도톰한 띠이므로 관과 한 장에 담는다. 옆면으로 접으면 실금만 남는다
	if int(e["s"]) == Kit.S.CYL and h.y <= 4.0 and h.x > h.y * 2.0 and h.x < 44.0 and absf(q.y.x) > 0.7:
		return []
	var ax: Array = [q.x, q.y, q.z]
	var half: Array = [h.x, h.y, h.z]
	var run_ := Vector3.ZERO
	for i in 3:
		var other: float = maxf(float(half[(i + 1) % 3]), float(half[(i + 2) % 3]))
		if (other <= 4.0 and float(half[i]) > 2.2 * other) or (other <= 9.0 and float(half[i]) > 3.0 * other and int(e["s"]) in [Kit.S.CYL, Kit.S.PIPE]):      # 막대와 관
			run_ = (ax[i] as Vector3) * float(half[i])
	if run_ == Vector3.ZERO:
		for i in 3:
			var n: Vector3 = ax[i]
			if float(half[i]) <= 4.0 and absf(n.y) < 0.1:      # 세워 둔 얇은 판
				var d: Vector3 = n.cross(Vector3.UP).normalized()
				run_ = d * (absf(d.dot(q.x)) * h.x + absf(d.dot(q.y)) * h.y + absf(d.dot(q.z)) * h.z)
	var dz: float = absf(run_.z) * 2.0
	if dz < REACH or (dz < 40.0 and 0.46 * dz * b.size.y < 200.0) or absf(run_.x) > 6.0 * absf(run_.z):      # 짧고 작은 것과 화면에 거의 나란한 전선은 한 장으로 놓아도 어긋남이 보이지 않는다
		return []
	if run_.z < 0.0:
		run_ = -run_
	var at: Vector3 = e["at"]
	return [Vector2(at.x + run_.x, at.z + run_.z), Vector2(at.x - run_.x, at.z - run_.z), b.position.y, b.end.y]

# 따로 구울 만큼 넓게 보이는 면. 화면 끝에서 옆면은 깊이의 0.46 배, 윗면과 아랫면은 0.23 배까지 드러난다.
func _sides(e: Dictionary, b: AABB) -> String:
	const SEEN: float = 300.0      # 화면에서 이만큼(제곱 px) 안 되면 굽지 않는다
	const EDGE: float = 170.0      # 옆면은 더 작아도 굽는다. 화면 끝에 놓이면 그 자리가 뚫려 뒤가 비친다
	if not int(e["s"]) in [Kit.S.BOX, Kit.S.HBEAM, Kit.S.CHANNEL, Kit.S.ANGLE, Kit.S.WAVE, Kit.S.GRATE, Kit.S.RAGGED, Kit.S.ROCK] or b.size.z < (100.0 if int(e["s"]) == Kit.S.ROCK else 16.0):
		return ""
	var q := Basis(e["q"] as Quaternion)
	for v in [q.x, q.y, q.z]:
		var a: Vector3 = (v as Vector3).abs()
		if maxf(a.x, maxf(a.y, a.z)) < 0.9995:
			return ""
	var out: String = ""
	if b.size.y > 5.0 and 0.46 * b.size.z * b.size.y > EDGE:
		out += "lr"
	if 0.23 * b.size.z * b.size.x > SEEN:
		out += "bt"
	return out

# 덩어리의 윗면에 납작하게 놓인 것이면 tops 에서 몇 번째인지, 아니면 -1 을 돌려준다.
func _lying(b: AABB, tops: Array) -> int:
	for i in tops.size():
		var t: AABB = tops[i][1]
		var y: float = t.position.y
		if b.position.y > y - 9.0 and b.end.y > y - 1.5 and b.end.y < y + 9.0 and b.position.x > t.position.x - 2.0 and b.end.x < t.end.x + 2.0 and b.position.z > t.position.z - 2.0 and b.end.z < t.end.z + 1.0:
			return i
	return -1

# 넓은 것부터 자리를 잡고, 작은 것은 맞닿은 넓은 것의 깊이를 따른다. seats 에는 덩어리의 앞면들이 먼저 들어 있다.
func _stack(rest: Array, seats: Array) -> void:
	const WIDE: float = 1600.0     # 화면에서 이보다 넓으면 제 깊이를 갖는다(제곱 px)
	const NEXT: float = 14.0       # 맞닿은 것끼리 이만큼 안이면 한 깊이로 친다
	const SAME: float = 4.0        # 이만큼 안이면 떨어져 있어도 한 깊이로 친다. 도구가 어차피 한 장에 담는다
	rest.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as Rect2).get_area() > (b[1] as Rect2).get_area())
	for e in rest:
		var z: float = e[0]
		var r: Rect2 = e[1]
		var wide: bool = r.get_area() > WIDE
		var gap: float = 1e9
		var to: float = z
		for q in seats:
			var d: float = absf(float(q[0]) - z)
			if d < gap and d < (SAME if wide or not (q[1] as Rect2).grow(5.0).intersects(r) else NEXT):
				gap = d
				to = float(q[0])
		k._p[int(e[2])]["z"] = to
		if gap > 1e8:
			seats.append([z, r])

# 앞뒤로 뻗은 관의 이음 고리나 볼트처럼 접힌 면에 든 것에 감긴 작은 것은 그 면에 함께 담는다. 나머지를 돌려준다.
func _ringed(rest: Array, made: Array) -> Array:
	var out: Array = []
	for e in rest:
		var r: Rect2 = e[1]
		var z: float = e[0]
		var at: int = -1
		var ring: bool = r.get_area() < 700.0 and r.size.x < 30.0 and r.size.x < r.size.y * 3.0 + 4.0      # 비계의 가로대처럼 옆으로 긴 것은 접힌 면에 넣으면 실금이 되어 사라진다
		for g in made:
			var a: Vector2 = g[0]
			var b: Vector2 = g[1]
			if ring and absf(a.x - b.x) < 2.0 and absf(r.get_center().x - a.x) < 4.0 and z < a.y - 3.0 and z > b.y - 1.0 and r.position.y > float(g[2]) - 5.0 and r.end.y < float(g[3]) + 5.0:
				at = int(g[5])
		if at >= 0:
			k._p[int(e[2])]["fold"] = at
		else:
			out.append(e)
	return out

# 앞뒤로 뻗은 것들을 접힌 면에 담는다. 같은 x 에서 이어지는 것(까치발의 가로대와 빗살과 벽판)은 한 장이다. 만든 면들을 돌려준다.
func _lean(arms: Array) -> Array:
	arms.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).x < (b[0] as Vector2).x)
	var made: Array = []      # [앞, 뒤, 위, 아래, 번호들, 면의 번호]
	for e in arms:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var into: int = -1
		if absf(a.x - b.x) < 2.0:
			for i in made.size():
				var g: Array = made[i]
				var ga: Vector2 = g[0]
				var gb: Vector2 = g[1]
				if absf(ga.x - gb.x) < 2.0 and absf(ga.x - a.x) < 4.0 and float(e[2]) < float(g[3]) + 60.0 and float(e[3]) > float(g[2]) - 60.0 and a.y > gb.y - 40.0 and b.y < ga.y + 40.0:
					into = i
		if into < 0:
			made.append([a, b, float(e[2]), float(e[3]), [int(e[4])]])
			continue
		var g: Array = made[into]
		g[0] = Vector2((g[0] as Vector2).x, maxf((g[0] as Vector2).y, a.y))
		g[1] = Vector2((g[1] as Vector2).x, minf((g[1] as Vector2).y, b.y))
		g[2] = minf(float(g[2]), float(e[2]))
		g[3] = maxf(float(g[3]), float(e[3]))
		(g[4] as Array).append(int(e[4]))
	for g in made:
		_plane(g[0], g[1], float(g[2]) - 1.0, float(g[3]) + 1.0)
		var n: int = k.folds.size() - 1
		k.unfold()
		g.append(n)
		for i in g[4]:
			k._p[int(i)]["fold"] = n
	return made

# ── 재료 ──────────────────────────────────────────────────

# 두 점을 잇는 둥근 막대
func rod(a: Vector3, b: Vector3, r: float, tint: Color = DARK, mat: int = Kit.M.PAINT, o: Dictionary = {}) -> void:
	var opt: Dictionary = {"tint": tint, "wear": 0.5, "r": 0.2, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	opt.merge(o, true)
	k.bar(Kit.S.CYL, a, b, r, r, mat, opt)

# 두 점을 잇는 네모 막대. w 와 d 는 반 두께, roll 은 길이 축 둘레로 돌리는 각도다.
func bar(a: Vector3, b: Vector3, w: float, d: float, tint: Color = DARK, mat: int = Kit.M.PAINT, o: Dictionary = {}, roll: float = 0.0) -> void:
	var opt: Dictionary = {"tint": tint, "wear": 0.5, "r": 0.3, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	opt.merge(o, true)
	k.bar(Kit.S.BOX, a, b, w, d, mat, opt, roll)

# 빛을 먹는 검은 막대. 밟을 수 없는 난간이나 매단 줄처럼 윗면이 밝으면 안 되는 것
func dull(a: Vector3, b: Vector3, r: float = 1.2) -> void:
	k.bar(Kit.S.CYL, a, b, r, r, Kit.M.PLAIN, DULL)

# 세운 원기둥 하나
func post(x: float, y0: float, y1: float, z: float, r: float, tint: Color = DARK, mat: int = Kit.M.PAINT, o: Dictionary = {}) -> void:
	rod(Vector3(x, y0, z), Vector3(x, y1, z), r, tint, mat, o)

# 앞을 보는 둥근 판
func disc(at: Vector3, r: float, half: float, mat: int, o: Dictionary) -> void:
	var opt: Dictionary = {"rot": Vector3(90.0, 0.0, 0.0)}
	opt.merge(o, true)
	k.put(Kit.S.CYL, at, Vector3(r, half, r), mat, opt)

# 꺾이는 관. pts 는 지나는 점의 배열이다. 직각으로 꺾이는 데는 굽은 관을, 비스듬히 꺾이는 데는 둥근 이음을 넣으므로 가다가 끊기지 않는다.
# o: bend(굽는 반지름), mat, tint, wear, ring(이음 고리 간격. 0 이면 없음)
func run(pts: Array, r: float, o: Dictionary = {}) -> void:
	var bend: float = float(o.get("bend", r * 2.4))
	var mat: int = int(o.get("mat", Kit.M.PAINT))
	var tint: Color = o.get("tint", DARK)
	var ring: float = float(o.get("ring", 0.0))
	var opt: Dictionary = {"tint": tint, "wear": float(o.get("wear", 0.5)), "b": o.get("b", Vector4(0.8, 0.0, 0.0, 0.0)), "r": 0.2}
	var n: int = pts.size()
	for i in n - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d: Vector3 = (b - a).normalized()
		if i > 0 and _square(pts, i):
			a += d * bend
		if i < n - 2:
			if _square(pts, i + 1):
				b -= d * bend
				var e: Vector3 = ((pts[i + 2] as Vector3) - (pts[i + 1] as Vector3)).normalized()
				var u: Vector3 = -e
				var v: Vector3 = (d - e * d.dot(e)).normalized()
				var h: float = (bend + r) * 0.5
				var bo: Dictionary = opt.duplicate()
				bo["quat"] = Basis(u, v, u.cross(v)).get_rotation_quaternion()
				bo["a"] = Vector4(bend, r, 0.0, 0.0)
				k.put(Kit.S.ELBOW, (pts[i + 1] as Vector3) + (e - d) * bend + (u + v) * h, Vector3(h, h, r), mat, bo)
			else:
				k.put(Kit.S.BALL, b, Vector3(r, r, r), mat, opt)
		if (b - a).length() < 0.5:
			continue
		if ring > 0.0:
			p.pipe(a, b, r, tint, ring, float(o.get("wear", 0.5)))
		else:
			k.bar(Kit.S.CYL, a, b, r, r, mat, opt)

func _square(pts: Array, i: int) -> bool:
	var d: Vector3 = ((pts[i] as Vector3) - (pts[i - 1] as Vector3)).normalized()
	var e: Vector3 = ((pts[i + 1] as Vector3) - (pts[i] as Vector3)).normalized()
	return absf(d.dot(e)) < 0.13

# 관이 벽으로 들어가는 자리의 덮개, 관 끝의 플랜지. dir 은 관이 뻗는 방향이다.
func collar(at: Vector3, r: float, dir: Vector3, tint: Color = DARK, bolts: int = 0) -> void:
	var d: Vector3 = dir.normalized()
	rod(at - d * 1.3, at + d * 1.3, r * 1.32 + 1.6, tint, Kit.M.PAINT, {"wear": 0.62, "r": 0.4})
	if bolts <= 0:
		return
	var u: Vector3 = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v: Vector3 = d.cross(u)
	for i in bolts:
		var a: float = TAU * (float(i) + 0.5) / float(bolts)
		var c: Vector3 = at + (u * cos(a) + v * sin(a)) * (r * 1.16 + 0.8)
		rod(c - d * 2.4, c + d * 2.4, 0.85, tint * 0.8, Kit.M.PAINT, {"wear": 0.7})

# 땅에 박은 밑판과 네 볼트. foot 은 땅 위의 자리다.
func base(foot: Vector3, half: float, tint: Color = DARK) -> void:
	p.plate(foot - Vector3(half, 1.8, half), foot + Vector3(half, 0.0, half), tint, 0.7, 1.0)
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			post(foot.x + (half - 2.0) * float(s), foot.y - 4.0, foot.y - 1.0, foot.z + (half - 2.0) * float(t), 0.9, tint * 0.8)

# 격자 발판의 판. 살은 앞뒤로 뻗고, 네 가장자리에 테가 있다.
func grating(x0: float, x1: float, y: float, z0: float, z1: float, thick: float = 3.4, tint: Color = DARK) -> void:
	k.put(Kit.S.GRATE, Vector3((x0 + x1) * 0.5, y + thick * 0.5, (z0 + z1) * 0.5), Vector3((x1 - x0) * 0.5, thick * 0.5, (z1 - z0) * 0.5), Kit.M.PAINT,
		{"tint": tint, "wear": 0.7, "a": Vector4(5.2, 0.75, 17.0, 0.7), "b": Vector4(0.8, 0.0, 0.0, 0.4)})

# 밟는 앞 모서리의 바랜 흰 칠. 긴 것은 여러 장으로 나뉜다. 움직이지 않는 바닥과 발판에만 쓴다.
func lip(x0: float, x1: float, y: float, thick: float = 4.0, z: float = 6.4, shine: float = 0.18) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x0, y, x1))
	var x: float = x0
	while x < x1 - 1.0:
		var to: float = minf(x + d.randf_range(150.0, 260.0), x1)
		if x1 - to < 60.0:
			to = x1
		k.block(Vector3(x, y - 0.1, z - 6.4), Vector3(to, y + thick, z), Kit.M.PAINT, {"tint": LIP, "wear": 0.46, "r": 0.9, "b": Vector4(0.5, 0.0, shine, 0.0)})
		x = to + 0.7

# ── 벽 ────────────────────────────────────────────────────

# 벽 한 면의 재질값. 같은 값을 wall_with 와 벽을 뚫는 부품의 o["skin"] 에 함께 주면 무늬가 이어져 이음매가 보이지 않는다.
# 벽의 무늬는 방의 좌표로 정해지므로 씨앗과 색과 b 만 같으면 상자를 여럿으로 나누어도 한 장으로 보인다.
func skin(tint: Color, b: Vector4, seed_: int = 37) -> Dictionary:
	return {"tint": tint, "b": b, "seed": seed_, "wear": 0.0, "r": 0.0, "takes": true}

# 구멍 난 벽. 벽을 뚫는 부품(bore, brick_arch, confluence, portal, adit, bored, torn_wall)은 제가 대신한 네모(Rect2)를 돌려준다.
# 그것을 gaps 에 모아 넘기면 나머지 자리를 같은 벽으로 채운다. 네모끼리는 겹치지 않게 놓는다. z 는 벽의 앞면이다.
# 돌려주는 것은 덩어리 번호다. 구멍의 옆벽이나 옥상을 k.face 로 더 구울 때 쓴다.
#     var brick: Dictionary = wt.skin(Color(0.140, 0.093, 0.076), Vector4(0.0, 0.0, 0.9, 0.7))
#     wt.wall_with(0.0, 900.0, 40.0, 600.0, BACK, Kit.M.BRICK, brick, [wt.brick_arch(500.0, 600.0, BACK, 64.0, 18.0, 170.0, {"skin": brick})])
func wall_with(x0: float, x1: float, y0: float, y1: float, z: float, mat: int, o: Dictionary, gaps: Array = [], thick: float = 40.0) -> int:
	var xs: Array[float] = [x0, x1]
	for e in gaps:
		var g: Rect2 = e
		for q in [g.position.x, g.end.x]:
			if float(q) > x0 and float(q) < x1 and not xs.has(float(q)):
				xs.append(float(q))
	xs.sort()
	var out: int = _open(Vector3(x0, y0, z - thick), Vector3(x1, y1, z), {"sides": "lr", "hollow": true})
	for i in xs.size() - 1:
		var mid: float = (xs[i] + xs[i + 1]) * 0.5
		var cuts: Array[Rect2] = []
		for e in gaps:
			var g: Rect2 = e
			if g.position.x < mid and g.end.x > mid:
				cuts.append(g)
		cuts.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y < b.position.y)
		var y: float = y0
		for g in cuts:
			if g.position.y > y + 0.01:
				k.block(Vector3(xs[i], y, z - thick), Vector3(xs[i + 1], minf(g.position.y, y1), z), mat, o)
			y = maxf(y, g.end.y)
		if y1 > y + 0.01:
			k.block(Vector3(xs[i], y, z - thick), Vector3(xs[i + 1], y1, z), mat, o)
	_shut()
	return out

# ── 실내의 껍데기 ──────────────────────────────────────────

# 실내의 천장과 바닥. 보는 쪽의 면은 건물을 자른 단면이고, 화면 밖까지 채우므로 검은 틈이 남지 않는다. 뒷벽은 wall_with 로 따로 세운다.
# top 은 천장의 아랫면, ground 는 바닥의 윗면, back 은 뒷벽의 z 다. x0 과 x1 은 방의 양 끝보다 160 넘게 더 나가야 카메라가 끝에 붙었을 때 모서리가 보이지 않는다.
# o: z1(앞 끝 9), roof_z(천장의 앞 끝. 적지 않으면 z1), deep(뒷벽 밑으로 더 들어가는 깊이 4. 벽 너머가 훤히 보이는 방만 늘린다), up(천장 위를 채우는 높이 460), down(바닥 아래를 채우는 깊이 280), slab(단면에 보이는 판의 두께 26),
#    earth(판 너머가 흙인가. false 면 물러난 콘크리트. true), mat(바닥의 재질 M.FLOOR), floor(바닥의 재질값), roof(천장의 재질값), lip(true),
#    gaps(천장에 뚫을 네모의 배열. Rect2(x, z, 너비, 깊이)이고 격자나 맨홀 자리다. 앞의 단면은 뚫리지 않는다), pits(바닥에 낼 물길이나 구덩이의 네모. gaps 와 같은 꼴), spikes(배치 자료의 가시들. 바닥에 난 것만 골라 도랑을 내고 가시를 세운다), pit(그 깊이 60)
#    ground(배치 자료 map. 주면 바닥은 p.ground 가 깐다. 컨베이어가 있는 방에서 쓴다. 그때는 pits, spikes, lip 을 보지 않고, rig() 의 slab 둘째 수는 바닥 + 66 이다)
# 돌려주는 것은 바닥의 덩어리 번호다. 장치를 놓을 때 dev.base 에 적고, 바닥에 납작하게 붙는 것은 k.reopen(번호) 로 열고 짓는다.
func hall(x0: float, x1: float, top: float, ground: float, back: float, o: Dictionary = {}) -> int:
	var z1: float = float(o.get("z1", 9.0))
	var zr: float = float(o.get("roof_z", z1))
	var zb: float = back - float(o.get("deep", 4.0))      # 벽 밑으로 더 들어가면 벽에 난 굴과 아치의 제 바닥을 이 판이 덮어 그린다
	var t: float = float(o.get("slab", 26.0))
	var up: float = top - float(o.get("up", 460.0))
	var down: float = ground + float(o.get("down", 280.0))
	var earth: bool = bool(o.get("earth", true))
	var fill: Dictionary = {"tint": Color(0.074, 0.060, 0.047), "b": Vector4(0.16, 6.2, 0.15, 0.0), "seed": 23} if earth else skin(Parts.CONC_DARK * 0.42, Vector4(140.0, 96.0, 1.0, 1.0), 43)
	var fill_mat: int = Kit.M.GRAVEL if earth else Kit.M.CONCRETE
	var inset: float = 5.0 if earth else 30.0
	var roof: Dictionary = o.get("roof", skin(Parts.CONC_DARK * 0.72, Vector4(150.0, 100.0, 0.9, 0.8), 41))
	# 천장판. 구멍 자리에는 위까지 뚫린 굴을 남긴다. 구멍의 옆벽은 면으로, 뒷벽은 얇은 판으로 따로 놓는다
	var gaps: Array = o.get("gaps", [])
	var over: int = _open(Vector3(x0, top - t, zb), Vector3(x1, top, zr), {"sides": "b", "hollow": true})
	for e in _around(x0, x1, zb, zr, gaps):
		var c: Vector4 = e
		k.block(Vector3(c.x, top - t, c.z), Vector3(c.y, top, c.w), Kit.M.CONCRETE, roof)
	_shut()
	for e in _around(x0, x1, zb, zr, gaps):
		var c: Vector4 = e
		_core(Vector3(c.x, up, c.z), Vector3(c.y, top - t + 4.0, c.w - (inset if c.w > zr - 0.1 else 0.0)), fill_mat, fill)      # 판의 단면 뒤로 4px 물려 두면 카메라가 오르내려도 틈이 서지 않는다
	for e in gaps:
		_hole(over, e, top - t, top, zr, Kit.M.CONCRETE, roof)
	# 바닥판. 물길 자리에는 바닥이 낮은 도랑을 남긴다
	var tiles: Dictionary = {"tint": Color(0.170, 0.168, 0.162), "b": Vector4(120.0, 0.35, 0.0, 0.0), "takes": true}
	tiles.merge(o.get("floor", {}), true)
	if o.has("ground"):      # 컨베이어 구덩이는 장치가 채울 모양 그대로 나야 하므로 p.ground 에 맡긴다. 판의 두께는 66 이다
		var whole: int = p.ground(o["ground"], back, z1, {"top": tiles.merged({"mat": int(o.get("mat", Kit.M.FLOOR))}), "drain": false})
		_core(Vector3(x0, ground + 62.0, zb), Vector3(x1, down, z1 - inset), fill_mat, fill)
		return whole
	var pits: Array = o.get("pits", [])
	var bare: Array = pits.map(func(e: Rect2) -> Rect2: return Rect2(e.position.x, zb, e.size.x, e.end.y - zb) if e.position.y < back + 1.0 else e)      # 벽에 닿는 물길은 벽 밑까지 비운다
	var teeth: Array = teeth_on(o.get("spikes", []), x0, x1, ground - 6.0)
	var grooves: Array = teeth.map(func(e: Dictionary) -> Rect2: return _groove(e, x0, x1, back, z1))
	var under: int = _open(Vector3(x0, ground, zb), Vector3(x1, ground + t, z1), {"sides": "t", "look": "floor", "hollow": true})
	for e in _notched(_around(x0, x1, zb, z1, bare), grooves):
		var c: Vector4 = e
		k.block(Vector3(c.x, ground, c.z), Vector3(c.y, ground + t, c.w), int(o.get("mat", Kit.M.FLOOR)), tiles)
	for e in grooves:      # 도랑 밑의 콘크리트와 양옆의 흰 빗금
		var h: Rect2 = e
		k.block(Vector3(h.position.x, ground + GROOVE + 3.2, h.position.y), Vector3(h.end.x, ground + t, z1), int(o.get("mat", Kit.M.FLOOR)), tiles)
		for x in [h.position.x - 47.0, h.end.x + 47.0]:
			k.mark(Kit.K.HAZARD, Vector3(float(x), ground + 14.0, z1), Vector2(42.0, 6.0), Kit.F.WALL, Color(0.34, 0.33, 0.30), 0.60, Vector4(15.0, 1.0, 0.0, 0.0))
	if bool(o.get("lip", true)):
		_lips(x0, x1, grooves, ground, 3.4, z1 + 0.3, 0.14)
	_shut()
	for i in teeth.size():
		_teeth(teeth[i], grooves[i], ground, under)
	for e in _around(x0, x1, zb, z1, bare):
		var c: Vector4 = e
		_core(Vector3(c.x, ground + t - 4.0, c.z), Vector3(c.y, down, c.w - (inset if c.w > z1 - 0.1 else 0.0)), fill_mat, fill)
	var bed: float = ground + float(o.get("pit", 60.0))
	var side: Dictionary = skin(Parts.CONC_DARK * 0.5, Vector4(0.0, 0.0, 1.0, 1.0), 45)
	for e in pits:
		var h: Rect2 = e
		k.solid(Vector3(h.position.x, bed, h.position.y), Vector3(h.end.x, down, h.end.y), Kit.M.CONCRETE, side, {"sides": "t"})
		_hole(under, h, ground, bed, z1, Kit.M.CONCRETE, side)
	return under

# 판 너머를 채우는 덩어리. 보이는 것은 앞면뿐이다. 그냥 놓으면 판에 가려야 할 윗면까지 앞면의 그림에 담겨 바닥을 덮는다.
# 어둡고 볼 것이 적은 자리라서 "low" 자리에 담는다. 방 파일의 zones() 에 low 의 배율을 낮게 적으면 판의 화소가 실내에서 2할에서 4할까지 준다.
func _core(lo: Vector3, hi: Vector3, mat: int, o: Dictionary) -> void:
	var was: String = k.zone
	if was == "near":
		k.zone = "low"
	_open(lo, hi, {"sides": ""})
	k.block(lo, hi, mat, o)
	_shut()
	k.zone = was

# 판에 뚫은 네모 구멍의 옆벽과 뒷벽. of 는 판의 덩어리 번호, front 는 판의 앞 끝이다.
func _hole(of: int, h: Rect2, y0: float, y1: float, front: float, mat: int, o: Dictionary) -> void:
	k.face(of, "r", Vector3(h.position.x - 40.0, y0, h.position.y), Vector3(h.position.x, y1, minf(h.end.y, front - 8.0)))
	k.face(of, "l", Vector3(h.end.x, y0, h.position.y), Vector3(h.end.x + 40.0, y1, minf(h.end.y, front - 8.0)))
	k.block(Vector3(h.position.x, y0, h.position.y - 2.0), Vector3(h.end.x, y1, h.position.y + 0.2), mat, o)

# ── 가시 도랑 ─────────────────────────────────────────────

const GROOVE: float = 12.0      # 도랑의 깊이. 견본 방의 바닥(Parts.ground)과 같다

# 배치 자료의 가시 가운데 높이 y 의 판(x0~x1)에 난 것만 고른다. y 를 적지 않은 가시는 높이를 보지 않는다.
func teeth_on(all: Array, x0: float, x1: float, y: float) -> Array:
	return all.filter(func(e: Dictionary) -> bool: return absf(float(e.get("y", y)) - y) < 1.0 and float(e["x"]) > x0 and float(e["x"]) < x1)

# 가시 하나({"x": 가운데, "w": 판정의 너비})가 차지하는 도랑. Rect2(x, z, 너비, 깊이)이고 앞은 판의 앞 끝까지 트여 있다.
static func _groove(e: Dictionary, x0: float, x1: float, back: float, z1: float) -> Rect2:
	var half: float = float(e["w"]) * 0.5 + 8.0
	var a: float = maxf(float(e["x"]) - half, x0 + 6.0)
	var b: float = minf(float(e["x"]) + half, x1 - 6.0)
	return Rect2(a, back + 48.0, b - a, z1 - back - 48.0)

# 판의 조각들에서 도랑의 자리를 비운다.
static func _notched(all: Array[Vector4], grooves: Array) -> Array[Vector4]:
	var out: Array[Vector4] = all
	for g in grooves:
		var h: Rect2 = g
		var next: Array[Vector4] = []
		for c in out:
			if c.y <= h.position.x or c.x >= h.end.x or c.w <= h.position.y:
				next.append(c)
				continue
			for e in [Vector4(c.x, h.position.x, c.z, c.w), Vector4(h.end.x, c.y, c.z, c.w), Vector4(maxf(c.x, h.position.x), minf(c.y, h.end.x), c.z, h.position.y)]:
				var one: Vector4 = e
				if one.y - one.x > 0.1 and one.w - one.z > 0.1:
					next.append(one)
		out = next
	return out

# 앞 모서리의 흰 칠을 도랑의 자리만 빼고 두른다.
func _lips(x0: float, x1: float, grooves: Array, y: float, thick: float, z: float, shine: float) -> void:
	var rest: Array = grooves.duplicate()
	rest.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	var x: float = x0
	for g in rest:
		var h: Rect2 = g
		if h.position.x - 4.5 > x + 1.0:
			lip(x, h.position.x - 4.5, y, thick, z, shine)
		x = h.end.x + 4.5
	if x1 > x + 1.0:
		lip(x, x1, y, thick, z, shine)

# 도랑에 쇠 상자를 앉히고 가시를 세운다. y 는 둘레의 윗면, of 는 도랑이 난 판의 덩어리 번호다. 가시의 x 와 높이는 판정에서 나온다(Parts.ground 와 같은 셈이다).
func _teeth(e: Dictionary, h: Rect2, y: float, of: int) -> void:
	var half: float = float(e["w"]) * 0.5
	var first: float = float(e["x"]) - floorf(half) + 18.0
	var xs: Array = []
	for j in int((float(e["x"]) + half - 12.0 - (first - 6.0)) / 24.0) + 1:
		xs.append(first + 24.0 * float(j))
	p.trench(h.position.x, h.end.x, y, GROOVE, h.position.y, h.end.y, y - 30.0, xs, of)

# 네모난 판에서 구멍을 뺀 나머지를 상자로 나눈다. 하나가 Vector4(x0, x1, z0, z1)다. 구멍의 앞에는 판의 앞면이 8px 넘게 남는다.
static func _around(x0: float, x1: float, z0: float, z1: float, holes: Array) -> Array[Vector4]:
	var cut: Array = holes.duplicate()
	cut.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	var all: Array[Vector4] = []
	var x: float = x0
	for e in cut:
		var h: Rect2 = e
		all.append(Vector4(x, h.position.x, z0, z1))
		all.append(Vector4(h.position.x, h.end.x, z0, h.position.y))
		all.append(Vector4(h.position.x, h.end.x, minf(h.end.y, z1 - 8.0), z1))
		x = h.end.x
	all.append(Vector4(x, x1, z0, z1))
	var out: Array[Vector4] = []
	for c in all:
		if c.y - c.x > 0.1 and c.w - c.z > 0.1:
			out.append(c)
	return out

# ── 발판 ──────────────────────────────────────────────────

# 배치 자료의 발판들. 하나가 Vector3(왼쪽 끝, 오른쪽 끝, 밟는 윗면)이고 차례는 자료와 같다. 자리를 손으로 옮겨 적으면 맵을 고칠 때 그림이 어긋난다.
func decks(map: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for e in map.get("platforms", []):
		var one: Dictionary = e
		var at: Vector2 = one["pos"]
		var half: float = float(one.get("w", 160.0)) * 0.5
		out.append(Vector3(at.x - half, at.x + half, at.y - 12.0))
	return out

# 벽에 까치발로 붙인 격자 발판. y 는 밟는 윗면, z0 은 벽면, z1 은 앞 끝이다. 까치발은 어둡고 발판보다 양쪽이 12px 넘게 좁다.
# 까치발의 빗살은 발판의 깊이에 맞춰 아래로 내려온다. 짧으면 앞 모서리에 가려 판이 떠 보인다.
# o: feet(까치발 자리의 배열), on(까치발이 붙을 벽들의 네모 Rect2. 적으면 벽이 있는 데에만 까치발을 둔다. terrace 가 돌려준다), drop(까치발의 높이), solid(true 면 격자 대신 철판), lip(true), rail(뒤쪽 난간의 높이. 0)
func shelf(x0: float, x1: float, y: float, z0: float, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, z0 + 1.0, z1, o)      # 판을 벽에서 1px 떼고 벽판을 벽면에 둔다. 까치발이 판보다 뒤에서 시작해야 판을 내려다볼 때 까치발이 판 위로 그려지지 않는다
	var drop: float = float(o.get("drop", maxf(34.0, (z1 - z0) * 0.46)))
	for e in _feet(x0, x1, y, 88.0, o):
		var x: float = float(e)
		bar(Vector3(x, y + 5.4, z0), Vector3(x, y + 5.4, z1 - 6.0), 1.6, 1.9, DEEP)
		bar(Vector3(x, y + drop, z0 + 1.0), Vector3(x, y + 7.0, z1 - 14.0), 1.5, 1.7, DEEP * 1.15)
		k.card(z0)
		p.bolted(Vector3(x, y + 4.0 + drop * 0.5, z0 + 1.8), Vector2(4.4, drop * 0.5 + 4.0), 1.8, DEEP, Vector2(5.2, maxf(drop * 0.5, 16.0)))
		k.uncard()
	if float(o.get("rail", 0.0)) > 0.0:
		p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 3.0, float(o["rail"]), 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	settle(was)

# 제 다리로 선 철제 발판. foot 은 다리가 닿는 땅의 y 다. 다리는 발판보다 14px 안쪽에 있고, 밑판을 땅에 볼트로 박고, 엇갈린 가새로 버틴다.
# o: feet, solid, lip, rail(뒤쪽 난간), brace(앞뒤 줄의 가새. true), leg(다리의 반 굵기 1.9)
func stand(x0: float, x1: float, y: float, foot: float, z0: float, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, z0, z1, o)
	var leg: float = float(o.get("leg", 1.9))
	var at: Array = _feet(x0, x1, y, 104.0, o)
	var rows: Array = [z0 + 6.0, z1 - 10.0]
	for z in rows:
		k.bar(Kit.S.CHANNEL, Vector3(x0 + 8.0, y + 6.4, float(z)), Vector3(x1 - 8.0, y + 6.4, float(z)), 2.8, 1.6, Kit.M.PAINT, {"tint": DEEP, "wear": 0.5, "a": Vector4(0.8, 0.0, 0.0, 0.0)})
		for e in at:
			post(float(e), y + 7.0, foot - 1.0, float(z), leg, DEEP * 1.15)
			base(Vector3(float(e), foot, float(z)), 5.0, DEEP)
	for e in at:
		rod(Vector3(float(e), y + 11.0, float(rows[0])), Vector3(float(e), y + 11.0, float(rows[1])), 1.1, DEEP)
		if foot - y > 60.0:
			rod(Vector3(float(e), foot - 12.0, float(rows[0])), Vector3(float(e), y + 14.0, float(rows[1])), 1.0, DEEP)
	if bool(o.get("brace", true)):
		for i in at.size() - 1:
			var a: float = float(at[i])
			var b: float = float(at[i + 1])
			if i % 2 == 0:
				rod(Vector3(a, foot - 10.0, float(rows[0]) - 1.6), Vector3(b, y + 12.0, float(rows[0]) - 1.6), 1.0, DEEP)
				rod(Vector3(b, foot - 10.0, float(rows[0]) + 1.6), Vector3(a, y + 12.0, float(rows[0]) + 1.6), 1.0, DEEP)
	if float(o.get("rail", 0.0)) > 0.0:
		p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 3.0, float(o["rail"]), 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	settle(was)

# 발판의 판과 앞테와 앞 모서리의 칠. 아랫면을 윗면보다 먼저 적는다. 격자는 성겨서 묶는 도구가 까치발과의 앞뒤를 가리지 못하는데, 그럴 때는 적은 차례대로
# 아랫면, 까치발, 윗면이 되어야 어느 높이에서 보아도 맞는다.
func _deck(x0: float, x1: float, y: float, z0: float, z1: float, o: Dictionary) -> void:
	var m: int = _open(Vector3(x0, y, z0), Vector3(x1, y + (2.4 if bool(o.get("solid", false)) else 3.4), z1), {"sides": "bt", "hollow": not bool(o.get("solid", false))})
	if bool(o.get("solid", false)):
		k.block(Vector3(x0, y, z0), Vector3(x1, y + 2.4, z1 - 1.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.72, "b": Vector4(0.8, 0.0, 0.0, 0.5)})
	else:
		grating(x0, x1, y, z0, z1 - 1.0)
	p.plate(Vector3(x0, y, z1 - 2.6), Vector3(x1, y + 7.0, z1 - 1.0), DARK, 0.6)
	for x in [x0, x1 - 1.6]:
		p.plate(Vector3(float(x), y, z0), Vector3(float(x) + 1.6, y + 6.0, z1 - 1.0), DARK, 0.6)
	if bool(o.get("lip", true)):
		lip(x0, x1, y, 3.6, z1)
	_shut()
	if (z1 - z0) * 0.46 * 6.0 > 140.0:      # 깊은 판은 옆테가 눈에 들어온다. 굽지 않으면 판의 귀퉁이가 뚫려 뒤가 비친다
		for side in ["l", "r"]:
			k.face(m, str(side), Vector3(x0, y, z0), Vector3(x1, y + 6.0, z1))

# 받침의 자리. 고르게 나누되 가운데 것들은 조금씩 어긋나게 한다.
func _feet(x0: float, x1: float, y: float, step: float, o: Dictionary) -> Array:
	if o.has("feet"):
		return o["feet"]
	var from: float = x0 + 18.0
	var to: float = x1 - 18.0
	var wide: float = 0.0
	for q in o.get("on", []):      # 가장 넓게 겹치는 벽의 앞에만 세운다
		var r: Rect2 = q
		var a: float = maxf(x0, r.position.x)
		var b: float = minf(x1, r.end.x)
		if b - a > wide and y >= r.position.y - 1.0 and y + 30.0 <= r.end.y:
			wide = b - a
			from = a + minf(18.0, wide * 0.25)
			to = b - minf(18.0, wide * 0.25)
	if o.has("on") and wide <= 0.0:
		print("[BAKE] 받침이 붙을 벽이 없다: x %d~%d, y %d" % [x0, x1, y])
	var d: RandomNumberGenerator = dice(Vector3(x0, y, x1))
	var out: Array = []
	var n: int = maxi(2, int(ceil((to - from) / step)) + 1)
	for i in n:
		out.append(lerpf(from, to, float(i) / float(n - 1)) + (d.randf_range(-9.0, 9.0) if i > 0 and i < n - 1 else 0.0))
	return out

# ── 부서진 자리 ───────────────────────────────────────────

# 콘크리트에서 빠져나온 철근 한 가닥. at 에서 dir 쪽으로 나와 두 번 꺾인다.
func rebar(at: Vector3, dir: Vector3, long_: float, r: float = 0.9, droop: float = 0.5) -> void:
	var d: RandomNumberGenerator = dice(at + dir * 7.0)
	var v: Vector3 = dir.normalized()
	var a: Vector3 = at - v * 3.0
	for i in 3:
		var b: Vector3 = a + v * (long_ * (0.40 if i < 2 else 0.24) + 1.0)
		rod(a, b, r, RUSTY, Kit.M.RUST)
		k.put(Kit.S.BALL, b, Vector3(r, r, r), Kit.M.RUST, {"tint": RUSTY})
		a = b
		v = (v + Vector3(d.randf_range(-0.35, 0.35), d.randf_range(-0.10, 0.9) * droop, d.randf_range(-0.35, 0.35))).normalized()

# 뜯긴 끝에 늘어선 철근들. from 에서 to 까지 고르지 않게 놓는다.
func rebars(from: Vector3, to: Vector3, dir: Vector3, long_: float, n: int, r: float = 0.9, droop: float = 0.5) -> void:
	var d: RandomNumberGenerator = dice(from + to)
	for i in n:
		var t: float = (float(i) + 0.5 + d.randf_range(-0.32, 0.32)) / float(n)
		rebar(from.lerp(to, t), dir + Vector3(d.randf_range(-0.12, 0.12), d.randf_range(-0.10, 0.14), d.randf_range(-0.12, 0.12)), long_ * d.randf_range(0.45, 1.15), r, droop)

# 끝이 뜯겨 나간 바닥판. y 는 밟는 윗면이다. cut 은 뜯긴 쪽(1 오른쪽, -1 왼쪽, 0 둘 다)이고, 그 끝에서 철근이 나온다.
# o: thick(12), tint, bars(철근의 수 5), lip(true), bite(뜯긴 깊이 16)
func slab(x0: float, x1: float, y: float, z0: float, z1: float = 6.4, cut: int = 1, o: Dictionary = {}) -> void:
	var t: float = float(o.get("thick", 12.0))
	var bite: float = float(o.get("bite", 16.0))
	var tint: Color = o.get("tint", Parts.CONC_DARK)
	var half := Vector3((x1 - x0) * 0.5, t * 0.5, (z1 - z0) * 0.5)
	var turn: float = 180.0 if cut < 0 else 0.0
	var was: int = k._p.size()
	_open(Vector3(x0, y, z0), Vector3(x1, y + t, z1), {"sides": "tb"})
	k.put(Kit.S.RAGGED, Vector3((x0 + x1) * 0.5, y + t * 0.5, (z0 + z1) * 0.5), half, Kit.M.CONCRETE,
		{"rot": Vector3(0.0, turn, 0.0), "tint": tint, "r": 0.6, "wear": 0.8, "a": Vector4(bite, 9.0, 1.0 if cut == 0 else 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.6, 0.5)})
	var n: int = int(o.get("bars", 5))
	var a: float = x0 + (bite if cut <= 0 else 0.0)
	var b: float = x1 - (bite if cut >= 0 else 0.0)
	if bool(o.get("lip", true)):
		lip(a + 2.0, b - 2.0, y, 3.6, z1 + 0.3)
	_shut()
	if n > 0 and cut >= 0:
		rebars(Vector3(b + 2.0, y + t * 0.55, z0 + 6.0), Vector3(b + 2.0, y + t * 0.55, z1 - 5.0), Vector3(1.0, 0.1, 0.0), bite + 15.0, n)
	if n > 0 and cut <= 0:
		rebars(Vector3(a - 2.0, y + t * 0.55, z0 + 6.0), Vector3(a - 2.0, y + t * 0.55, z1 - 5.0), Vector3(-1.0, 0.1, 0.0), bite + 15.0, n)
	settle(was)

# ── 땅 ────────────────────────────────────────────────────

# 잘린 앞면까지 갖춘 땅. 위에서부터 포장, 깬 자갈, 흙이다. 앞 모서리에는 경계석을 놓고 그 위에 밟는 자리의 흰 칠을 한다.
# y 는 밟는 윗면, z0 은 뒤 끝, z1 은 앞 끝이다.
# 돌려주는 것은 땅의 덩어리 번호다. 장치를 놓을 때 dev.base 에 적고, 바닥에 납작하게 붙는 것은 k.reopen(번호) 로 열고 짓는다.
# o: mat(포장의 재질. M.ASPHALT), tint 와 b(포장의 재질값), thick(포장의 두께 9), base(자갈의 두께 22), deep(아래로 내려가는 깊이 260), curb(true), lip(true), seed
func road(x0: float, x1: float, y: float, z0: float, z1: float = 9.0, o: Dictionary = {}) -> int:
	var mat: int = int(o.get("mat", Kit.M.ASPHALT))
	var thick: float = float(o.get("thick", 9.0))
	var under: float = float(o.get("base", 22.0))
	var curb: bool = bool(o.get("curb", true))
	var seed_: int = int(o.get("seed", 21))
	_core(Vector3(x0, y + thick + under - 4.0, z0), Vector3(x1, y + float(o.get("deep", 260.0)), z1 - 4.0), Kit.M.GRAVEL, {"tint": Color(0.074, 0.060, 0.047), "b": Vector4(0.16, 6.2, 0.15, 0.0), "seed": seed_ + 2})      # 흙
	var out: int = _open(Vector3(x0, y, z0), Vector3(x1, y + thick + under, z1), {"sides": "t", "look": "floor"})
	k.block(Vector3(x0, y, z0), Vector3(x1, y + thick, z1 - (7.0 if curb else 0.0)), mat, {"tint": o.get("tint", Color(0.074, 0.074, 0.076)), "b": o.get("b", Vector4(0.6, 0.6, 0.45, 0.0)), "seed": seed_, "r": 0.6})
	k.block(Vector3(x0, y + thick, z0), Vector3(x1, y + thick + under, z1 - 3.0), Kit.M.GRAVEL, {"tint": Color(0.096, 0.086, 0.074), "b": Vector4(0.95, 4.6, 0.10, 0.0), "seed": seed_ + 1})
	if curb:      # 1 m 짜리 돌을 이어 놓은 경계석. 돌마다 높이와 빛깔이 조금씩 다르다
		var d: RandomNumberGenerator = dice(Vector3(x0, y, z1))
		var x: float = x0
		while x < x1 - 1.0:
			var to: float = minf(x + d.randf_range(30.0, 36.0), x1)
			if x1 - to < 14.0:
				to = x1
			k.block(Vector3(x + 0.35, y + d.randf_range(0.0, 0.5), z1 - 7.0), Vector3(to - 0.35, y + 13.0, z1), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * d.randf_range(0.70, 0.95), "r": 1.2, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.6, 0.7)})
			x = to
	if bool(o.get("lip", true)):
		lip(x0, x1, y - 0.15, 3.0, z1 + 0.25, 0.14)
	_shut()
	return out

# ── 등 ────────────────────────────────────────────────────

# 보는 쪽에서 비스듬히 드는 약한 빛. 등이 닿지 않는 벽과 발판의 앞면이 검게 뭉개지지 않게 받친다. 화면에는 나오지 않는다.
# y 는 빛이 드는 높이다. 천장이 있는 방은 천장의 아랫면보다 조금 아래로 잡아야 천장에 막히지 않는다. e 는 뒷벽(z -240)이 받는 세기다.
# 구워서 잰 인물 띠의 가운뎃값(막 1의 목표는 34 이상)은 콘크리트와 타일 방이 0.24 에서 24~28, 0.38 에서 36 안팎이고, 벽돌처럼 어두운 벽은 0.60 에서 28~37 이다.
# 그보다 올리면 등이 만드는 밝고 어두운 모양이 묻힌다. 등이 여럿인 방은 낮게 잡는다.
func fill(x0: float, x1: float, y: float, e: float, o: Dictionary = {}) -> void:
	var z: float = float(o.get("z", 620.0))
	var v := Vector3(0.0, 70.0, 56.0)
	var many: int = maxi(1, int(ceil((x1 - x0) / 1700.0)))      # 한 줄로 길면 거칠어지므로 나눈다
	var half: float = (x1 - x0) * 0.5 / float(many)
	for i in many:
		k.rect_light(Vector3(x0 + half * (2.0 * float(i) + 1.0), y, z), Vector3(half, 0.0, 0.0), v, Vector3(0.0, 0.62, -0.78), o.get("col", COLD), e * (z + 240.0) / 230.0, 70.0, 89.0, int(o.get("group", 8)))

# 유리 한 장과 거기서 나오는 빛. u 와 v 는 반 크기 벡터, dir 은 빛이 나가는 쪽이다. power 가 0 이면 꺼진 유리만 남는다.
# o: group(1), col(비추는 색), glass(유리의 색), shine(유리가 화면에 보이는 밝기. 6), inner 와 outer(빛이 퍼지는 각도)
func lens(at: Vector3, u: Vector3, v: Vector3, dir: Vector3, power: float, o: Dictionary = {}) -> void:
	var d: Vector3 = dir.normalized()
	var a: Vector3 = u.normalized()
	var q := Basis(a, d.cross(a), d).get_rotation_quaternion()
	var half := Vector3(u.length(), v.length(), 0.6)
	if power <= 0.0:
		k.put(Kit.S.BOX, at, half, Kit.M.PANE, {"quat": q, "tint": Color(0.02, 0.02, 0.02), "b": Vector4(0.0, 0.0, 0.8, 1.0), "r": 0.1})
		return
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BOX, at, half, Kit.M.LAMP, {"quat": q, "tint": _glass(o), "b": Vector4(float(o.get("shine", 6.0)), 0.0, 0.0, 0.0), "r": 0.1})
	k.kind = keep
	k.rect_light(at + d * 0.7, u * 0.94, v * 0.94, d, o.get("col", AMBER), power, float(o.get("inner", 40.0)), float(o.get("outer", 76.0)), _own(o))
	_airy(at, d * float(o.get("throw", 200.0)), minf(float(o.get("outer", 76.0)), 44.0), o)

# 트인 하늘에서 내려오는 고른 빛. 그림자가 흐려서 달빛이 닿지 않는 앞면과 땅도 읽힌다. 야외 방의 바탕이고, 또렷한 그림자는 Night 의 moonlight 가 만든다.
# y 는 재는 높이고 e 는 그 높이의 뒷벽(z -240)이 받는 세기다. 땅과 발판의 윗면은 그 두 배쯤 받는다. 세로로 긴 방은 아래로 갈수록 저절로 어두워진다.
# 0.20 에 달빛 0.22 를 더하면 콘크리트 외벽이 회색 36~42, 하늘이 28~31 로 나온다.
func skylight(x0: float, x1: float, y: float, e: float, o: Dictionary = {}) -> void:
	var many: int = maxi(1, int(ceil((x1 - x0 + 800.0) / 1700.0)))
	var half: float = ((x1 - x0) * 0.5 + 400.0) / float(many)
	for i in many:
		k.rect_light(Vector3(x0 - 400.0 + half * (2.0 * float(i) + 1.0), y - 1100.0, 300.0), Vector3(half, 0.0, 0.0), Vector3(0.0, 200.0, 420.0), Vector3(0.0, 0.91, -0.41), o.get("col", COLD), e * 1.9, 70.0, 89.0, int(o.get("group", 8)))

# 유리의 빛깔. 따로 적지 않으면 빛의 색을 따라간다.
func _glass(o: Dictionary) -> Color:
	if o.has("glass"):
		return o["glass"]
	return (o["col"] as Color).lerp(Color.WHITE, 0.30) if o.has("col") else GLASS

# 알전구의 유리. 켜져 있어도 빛은 내지 않는다. 빛은 부르는 쪽이 따로 단다.
func globe(at: Vector3, r: float, on: bool, o: Dictionary = {}) -> void:
	if not on:
		k.put(Kit.S.BALL, at, Vector3(r, r * 1.15, r), Kit.M.PLAIN, {"tint": Color(0.10, 0.10, 0.095), "takes": false})
		return
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BALL, at, Vector3(r, r * 1.15, r), Kit.M.LAMP, {"tint": _glass(o), "b": Vector4(float(o.get("shine", 7.0)), 0.0, 0.0, 0.0)})
	k.kind = keep

# 알전구 하나와 둘레로 고루 나가는 빛. r 은 유리의 반지름이다. power 가 0 이면 꺼진 전구다.
func bulb(at: Vector3, r: float, power: float, o: Dictionary = {}) -> void:
	globe(at, r, power > 0.0, o)
	if power > 0.0:
		k.ball_light(at, r, o.get("col", AMBER), power, _own(o))
		_airy(at - Vector3(0.0, 30.0, 0.0), Vector3(0.0, 96.0, 0.0), 42.0, o)

# 갓등. at 은 갓의 아래 테 가운데, r 은 갓의 반지름, stem 은 갓에서 위로 올라가는 대의 길이다. 갓이 위로 가는 빛을 막아 아래에만 원이 생긴다.
# o: group, col, glass, shine, tint, rope(true 면 대가 아니라 전선으로 매단다)
func shade_lamp(at: Vector3, r: float, power: float, stem: float = 20.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.052, 0.066, 0.062))
	var h: float = r * 0.62
	k.put(Kit.S.CONE, at - Vector3(0.0, h * 0.5, 0.0), Vector3(r, h * 0.5, r), Kit.M.PAINT, {"tint": tint, "wear": 0.55, "a": Vector4(r * 0.24, r, 0.7, 0.0), "b": Vector4(0.7, 0.0, 0.0, 1.0)})
	k.put(Kit.S.TUBE, at - Vector3(0.0, 0.6, 0.0), Vector3(r + 0.5, 0.7, r + 0.5), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.6, "a": Vector4(1.0, 0.0, 0.0, 0.0)})
	post(at.x, at.y - h - 5.0, at.y - h + 0.6, at.z, r * 0.24, tint * 0.8)
	if bool(o.get("rope", false)):
		p.rope(Vector3(at.x, at.y - h - stem, at.z), Vector3(at.x, at.y - h - 4.0, at.z), 0.8, Parts.BLACK)
	else:
		post(at.x, at.y - h - stem, at.y - h - 4.0, at.z, 1.1, tint * 0.9)
	globe(at - Vector3(0.0, r * 0.12, 0.0), r * 0.27, power > 0.0, o)
	if power > 0.0:
		k.rect_light(at + Vector3(0.0, 0.6, 0.0), Vector3(r * 0.42, 0.0, 0.0), Vector3(0.0, 0.0, r * 0.42), Vector3(0.0, 1.0, 0.0), o.get("col", AMBER), power, float(o.get("inner", 48.0)), float(o.get("outer", 72.0)), _own(o))
		_airy(at, Vector3(0.0, 200.0, 0.0), 44.0, o)
	settle(was)

# 등이 쓰는 빛 묶음. 번진 빛을 따로 굽는 등(o 의 glow)은 저마다 한 묶음을 쓴다. 벽의 그림이나 옆 등의 빛줄기에 같은 빛이 또 담기지 않게 하려는 것이다.
func _own(o: Dictionary) -> int:
	return int(o.get("group", 16 << ((o["glow"] as Array).size() % 4) if o.has("glow") else 1))

# 등 둘레의 안개에 번진 빛을 따로 구워 등의 깊이에 얹는다. 안개의 빛은 그 뒤에 있는 벽의 그림에 함께 담기므로, 벽에서 떨어져 매달린 등은
# 카메라가 옆에 섰을 때 번진 빛만 등에서 30~60px 벌어진다. 그런 등에는 o 에 "glow": glow 를 적는다. glow 는 방 파일의 beams() 가 돌려주는 배열이다.
# from 은 빛줄기의 위 끝, way 는 뻗는 쪽과 길이, wide 는 퍼지는 각도의 반이다.
func _airy(from: Vector3, way: Vector3, wide: float, o: Dictionary) -> void:
	if not o.has("glow"):
		return
	var list: Array = o["glow"]
	var to: Vector3 = from + way
	if absf(way.y) < 24.0:      # 빛줄기의 깊이는 높이를 따라 바뀐다. 거의 가로로 뻗는 것은 한 깊이에 놓는다
		to = Vector3(to.x, from.y + (24.0 if way.y >= 0.0 else -24.0), from.z)
	list.append({"name": "lamp%d" % list.size(), "from": from, "to": to, "wide": wide, "fog_lights": _own(o), "order": [[minf(from.z, to.z), 1.0]]})

# 벽에 붙은 둥근 작업등. 쇠망이 유리를 싸고, 전선관이 위로 올라가 feed 높이에서 벽으로 들어간다.
func bulkhead(at: Vector3, r: float, power: float, feed: float = 40.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	disc(at + Vector3(0.0, 0.0, 1.2), r * 1.25, 1.3, Kit.M.PAINT, {"tint": DARK, "wear": 0.5})
	bulb(at + Vector3(0.0, 0.0, r * 0.7), r * 0.8, power, o)
	for e in [Vector3(90.0, 0.0, 0.0), Vector3(0.0, 0.0, 90.0), Vector3.ZERO]:
		k.put(Kit.S.TUBE, at + Vector3(0.0, 0.0, r * 0.7), Vector3(r * 1.1, 0.55, r * 1.1), Kit.M.PAINT, {"rot": e, "tint": DARK, "a": Vector4(1.1, 0.0, 0.0, 0.0)})
	if feed > 0.0:
		p.conduit(at + Vector3(0.0, -feed, 1.6), at + Vector3(0.0, -r * 1.2, 1.6), 1.2)
		p.plate(at + Vector3(-3.4, -feed - 5.0, 0.0), at + Vector3(3.4, -feed + 2.0, 3.6), DARK, 0.5)
	settle(was)
