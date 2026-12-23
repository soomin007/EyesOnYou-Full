extends RefCounted

# 방을 짓는 부품 상자. 도형, 빛, 얼룩을 모아 굽는 셰이더가 읽는 꼴로 싼다.
# 좌표는 게임과 같다(x 오른쪽, y 아래, 1 = 게임 1px). z 는 보는 사람 쪽이 + 이고 z = 0 이 게임 면이다.
# 요원의 키 56px 를 1.75 m 로 보면 1 m 는 32px 이다. 난간은 35, 문은 70, 사다리 단은 10 이 알맞다.
# 색은 선형 반사율로 적는다. 콘크리트 0.3, 어두운 칠 0.05~0.1, 눈 0.8 이 기준이다.

enum S { BOX = 0, CYL = 1, BALL = 2, HBEAM = 8, CHANNEL = 9, ANGLE = 10, TUBE = 11, WAVE = 12, GRATE = 13, LADDER = 14, RAILING = 15, TRUSS = 16,
	CONES = 17, CABLE = 18, CHAIN = 19, SHEAVE = 20, ROCK = 21, BOLTS = 22, ELBOW = 23, PLATES = 24, PIPE = 25, PERF = 26, CLOTH = 27, MESHWIRE = 28, STAIR = 29,
	ARCH = 40, HOLED, TAPER, CONE, VOLUTE, HEAP, BLADES, BUSH, COIL, BARBED, HELIX, CAR, NET, SLATS, RAGGED, TREAD, PRISM, RINGS, FAN, BREACH }      # 야외와 지하(gl/shape_street.comp)
enum M { CONCRETE = 1, FLOOR, PAINT, STEEL, GALV, RUST, RUBBER, ROPE, LAMP, GLOW, WOOD, TARP, PLAIN, HOT,
	BRICK = 20, TILE, ASPHALT, GRAVEL, WATER, TIN, IRON, BOARD, LEAF, PANE, FAR, SKY, CAR }      # 야외와 지하(gl/matter_street.comp)
enum K { RUN = 0, SOOT, CRACK, STRIPE, HAZARD, GLYPH, POOL, SCUFF, OIL, DAMP, SPLASH, TYRE, PATCH, BLEACH,
	WET = 20, MOSS, SALT, TIDE, POSTER, SPRAY, MOSAIC, FOAM, STREAM }      # 야외와 지하(gl/matter_street.comp)
enum F { WALL = 0, TOP = 1, SIDE = 2 }     # 얼룩이 붙는 면: 보는 쪽을 향한 면, 위를 보는 면, 옆을 보는 면

const SOLID: int = 1 << 16      # 빛을 막고 되비추는 것
const LENS: int = 1 << 17       # 등의 유리. 그림자를 만들지 않고 거울 같은 면에만 비친다
const MOVER: int = 1 << 18      # 움직이는 것. 붙박이 그림에는 그림자를 남기지 않는다
const GHOST: int = 1 << 19      # 눈에만 보이고 빛에는 없는 것(앞쪽 실루엣)
const HOLD: int = 1 << 20       # 가림판. 층의 hold 에 적으면 첫 광선을 막되 그려지지 않는다
const STREET: int = 20          # 재질과 얼룩은 이 번호부터, 도형은 이 두 배부터 야외와 지하의 셰이더가 맡는다
const TAKES: Array[int] = [M.CONCRETE, M.FLOOR, M.PLAIN, M.BRICK, M.TILE, M.ASPHALT, M.GRAVEL, M.TIN, M.IRON]      # 따로 적지 않아도 얼룩을 받는 재질

var layer: int = 1              # 지금 짓는 층(비트). 첫 광선은 굽는 층의 비트가 있는 것만 본다
var kind: int = SOLID
var _p: Array = []
var _l: Array = []
var _k: Array = []
var glyphs: Image = null
var _glyph_at: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
# 하늘의 색. 먼 풍경과 하늘 재질이 읽는다. parts/Night.gd 가 채운다(gl/matter_street.comp 의 SKY_ 참고).
var sky: Array[Vector4] = [Vector4(0.0033, 0.0056, 0.0091, 0.55), Vector4(0.0104, 0.0156, 0.0220, 470.0), Vector4(0.0172, 0.0084, 0.0029, 95.0), Vector4.ZERO]

func _init() -> void:
	rng.seed = 20261223
	glyphs = Image.create(1024, 512, false, Image.FORMAT_R8)

# ── 바탕 ──────────────────────────────────────────────────

# 도형 하나. o 에 적을 수 있는 것: rot(도, Vector3), r(모서리 둥글기), a와 b(치수, Vector4), tint(Color), wear(0~1), seed, takes(얼룩을 받는가)
func put(shape: int, at: Vector3, half: Vector3, mat: int, o: Dictionary = {}) -> int:
	var q := Quaternion.IDENTITY
	if o.has("rot"):
		var e: Vector3 = o["rot"]
		q = Quaternion.from_euler(Vector3(deg_to_rad(e.x), deg_to_rad(e.y), deg_to_rad(e.z)))
	if o.has("quat"):
		q = o["quat"]
	_p.append({
		"s": shape, "at": at, "h": half, "q": q, "r": float(o.get("r", 0.7)), "a": o.get("a", Vector4.ZERO), "b": o.get("b", Vector4.ZERO),
		"tint": o.get("tint", Color(0.3, 0.3, 0.3)), "wear": float(o.get("wear", 0.4)), "seed": int(o.get("seed", rng.randi() & 1023)),
		"m": mat, "bits": layer | kind, "takes": bool(o.get("takes", TAKES.has(mat))),
	})
	return _p.size() - 1

# 두 모서리로 적는 상자
func block(lo: Vector3, hi: Vector3, mat: int, o: Dictionary = {}) -> int:
	return put(int(o.get("shape", S.BOX)), (lo + hi) * 0.5, (hi - lo).abs() * 0.5, mat, o)

# 두 점을 잇는 긴 재료. half 의 y 는 길이로 채운다. roll 은 길이 축 둘레로 돌리는 각도(도)다.
func bar(shape: int, a: Vector3, b: Vector3, w: float, d: float, mat: int, o: Dictionary = {}, roll: float = 0.0) -> int:
	var dir: Vector3 = (b - a).normalized()
	var q := Quaternion(Vector3.UP, dir) if dir.dot(Vector3.UP) > -0.9999 else Quaternion(Vector3.RIGHT, PI)
	q = q * Quaternion(Vector3.UP, deg_to_rad(roll))
	var opt: Dictionary = o.duplicate()
	opt["quat"] = q
	return put(shape, (a + b) * 0.5, Vector3(w, (b - a).length() * 0.5, d), mat, opt)

# 네모난 등. u 와 v 는 반 크기 벡터이고, 빛은 dir 쪽으로 나간다. inner 와 outer 는 빛이 퍼지는 각도(도)다.
func rect_light(at: Vector3, u: Vector3, v: Vector3, dir: Vector3, col: Color, power: float, inner: float, outer: float, group: int = 1) -> void:
	_l.append([at, 0.0, u, cos(deg_to_rad(inner)), v, cos(deg_to_rad(outer)), dir.normalized(), float(group), col, power, 0.0])

func ball_light(at: Vector3, radius: float, col: Color, power: float, group: int = 1) -> void:
	_l.append([at, 1.0, Vector3.ZERO, 0.0, Vector3.ZERO, 0.0, Vector3.DOWN, float(group), col, power, radius])

# 얼룩이나 칠. plane 은 F, k 는 종류마다 다른 치수(gl/matter.comp 의 marks 참고).
func mark(kind_: int, at: Vector3, half: Vector2, plane: int, col: Color, power: float, k: Vector4 = Vector4.ZERO, angle: float = 0.0) -> void:
	_k.append({"kind": kind_, "at": at, "half": half, "plane": plane, "col": col, "power": power, "k": k, "angle": deg_to_rad(angle), "bits": layer & 0xFFFF})

# 벽에 칠한 글자. 그림은 bake.py 가 만들어 넘긴 판에서 읽는다.
func letters(word: String, at: Vector3, height: float, plane: int, col: Color, left: float) -> void:
	if not _glyph_at.has(word):
		return
	var r: Rect2 = _glyph_at[word]
	var w: float = height * r.size.x / r.size.y
	mark(K.GLYPH, at, Vector2(w * 0.5, height * 0.5), plane, col, left, Vector4(r.position.x / 1024.0, r.position.y / 512.0, r.end.x / 1024.0, r.end.y / 512.0))

func load_glyphs(png: String, table: Dictionary) -> void:
	var im: Image = Image.load_from_file(png)
	if im != null:
		im.convert(Image.FORMAT_R8)
		glyphs = im
	for key in table:
		var a: Array = table[key]
		_glyph_at[str(key)] = Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))

# 야외와 지하의 재질이나 도형이나 얼룩을 하나라도 썼는가. 쓰지 않은 방은 셰이더에 그 조각을 끼우지 않아 예전과 같은 속도로 굽는다.
func street() -> bool:
	for e in _p:
		if int(e["m"]) >= STREET or int(e["s"]) >= STREET * 2:
			return true
	for e in _k:
		if int(e["kind"]) >= STREET:
			return true
	return false

# ── 싸기 ──────────────────────────────────────────────────

func _bounds(e: Dictionary) -> AABB:
	var b := Basis(e["q"] as Quaternion)
	var h: Vector3 = e["h"]
	var r := Vector3(absf(b.x.x) * h.x + absf(b.y.x) * h.y + absf(b.z.x) * h.z, absf(b.x.y) * h.x + absf(b.y.y) * h.y + absf(b.z.y) * h.z,
		absf(b.x.z) * h.x + absf(b.y.z) * h.y + absf(b.z.z) * h.z) + Vector3(0.05, 0.05, 0.05)
	return AABB((e["at"] as Vector3) - r, r * 2.0)

func pack() -> Dictionary:
	var n: int = _p.size()
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	for e in _p:
		var box: AABB = _bounds(e)
		lo.append(box.position)
		hi.append(box.end)
	var tree: Dictionary = _tree(lo, hi)
	var order: PackedInt32Array = tree["order"]
	var prims := PackedByteArray()
	prims.resize(n * 112)
	var marks := PackedFloat32Array()
	var many: int = 0
	for i in n:
		var e: Dictionary = _p[order[i]]
		var from: int = many
		if bool(e["takes"]):
			for k in _k:
				if _touches(k, e, lo[order[i]], hi[order[i]]):
					var at: Vector3 = k["at"]
					var h: Vector2 = k["half"]
					var c: Color = k["col"]
					var q: Vector4 = k["k"]
					marks.append_array([at.x, at.y, at.z, float(k["kind"]), float(k["plane"]), float(k["angle"]), h.x, h.y, c.r, c.g, c.b, float(k["power"]), q.x, q.y, q.z, q.w])
					many += 1
		var o: int = i * 112
		var f := PackedFloat32Array()
		var p: Vector3 = e["at"]
		var qt: Quaternion = e["q"]
		var hf: Vector3 = e["h"]
		var a: Vector4 = e["a"]
		var b: Vector4 = e["b"]
		var t: Color = e["tint"]
		f.append_array([p.x, p.y, p.z, float(e["s"]), qt.x, qt.y, qt.z, qt.w, hf.x, hf.y, hf.z, float(e["r"]), a.x, a.y, a.z, a.w, b.x, b.y, b.z, b.w, t.r, t.g, t.b, float(e["wear"])])
		var fb: PackedByteArray = f.to_byte_array()
		for j in 96:
			prims[o + j] = fb[j]
		prims.encode_u32(o + 96, int(e["m"]))
		prims.encode_u32(o + 100, int(e["bits"]))
		prims.encode_u32(o + 104, int(e["seed"]))
		prims.encode_u32(o + 108, (from << 8) | mini(many - from, 255))
	var lamps := PackedFloat32Array()
	for e in _l:
		var c: Color = e[8]
		var w: float = float(e[9])
		lamps.append_array([e[0].x, e[0].y, e[0].z, e[1], e[2].x, e[2].y, e[2].z, e[3], e[4].x, e[4].y, e[4].z, e[5], e[6].x, e[6].y, e[6].z, e[7], c.r * w, c.g * w, c.b * w, e[10]])
	return {"prims": prims, "nodes": tree["nodes"], "lamps": lamps.to_byte_array(), "marks": marks.to_byte_array(), "n_lamp": _l.size(), "n": n, "n_mark": many}

# 얼룩이 그 도형의 면에 닿는가. 같은 층이고, 네모가 겹치고, 면의 깊이가 8px 안에 있어야 한다.
func _touches(k: Dictionary, e: Dictionary, lo: Vector3, hi: Vector3) -> bool:
	if (int(k["bits"]) & int(e["bits"])) == 0:
		return false
	var at: Vector3 = k["at"]
	var h: Vector2 = k["half"]
	var r: float = maxf(h.x, h.y) if float(k["angle"]) != 0.0 else 0.0
	var hx: float = maxf(h.x, r)
	var hy: float = maxf(h.y, r)
	match int(k["plane"]):
		F.WALL:
			return at.x + hx > lo.x and at.x - hx < hi.x and at.y + hy > lo.y and at.y - hy < hi.y and absf(hi.z - at.z) < 8.0
		F.TOP:
			return at.x + hx > lo.x and at.x - hx < hi.x and at.z + hy > lo.z and at.z - hy < hi.z and absf(lo.y - at.y) < 8.0
	return at.z + hx > lo.z and at.z - hx < hi.z and at.y + hy > lo.y and at.y - hy < hi.y and minf(absf(hi.x - at.x), absf(lo.x - at.x)) < 8.0

# 감싸는 상자의 나무(BVH). 넓이로 견주어 가르는 자리를 고른다.
func _tree(lo: PackedVector3Array, hi: PackedVector3Array) -> Dictionary:
	var n: int = lo.size()
	var order := PackedInt32Array(range(n))
	var mid := PackedVector3Array()
	for i in n:
		mid.append((lo[i] + hi[i]) * 0.5)
	var bytes := PackedByteArray()
	bytes.resize(maxi(1, n * 2) * 32)
	var used: int = 1
	var todo: Array = [[0, 0, n]]
	const BINS: int = 12
	while not todo.is_empty():
		var job: Array = todo.pop_back()
		var at: int = job[0]
		var a: int = job[1]
		var b: int = job[2]
		var bl := Vector3(1e9, 1e9, 1e9)
		var bh := -bl
		var cl := bl
		var ch := bh
		for i in range(a, b):
			var k: int = order[i]
			bl = bl.min(lo[k])
			bh = bh.max(hi[k])
			cl = cl.min(mid[k])
			ch = ch.max(mid[k])
		var o: int = at * 32
		for j in 3:
			bytes.encode_float(o + j * 4, bl[j])
			bytes.encode_float(o + 16 + j * 4, bh[j])
		var best: float = float(b - a) * _area(bh - bl) * 1.2
		var axis: int = -1
		var cut: float = 0.0
		if b - a > 2:
			for ax in 3:
				var w: float = ch[ax] - cl[ax]
				if w < 0.01:
					continue
				var cnt := PackedInt32Array()
				cnt.resize(BINS)
				var blo: Array = []
				var bhi: Array = []
				for j in BINS:
					blo.append(Vector3(1e9, 1e9, 1e9))
					bhi.append(Vector3(-1e9, -1e9, -1e9))
				for i in range(a, b):
					var k: int = order[i]
					var j: int = mini(BINS - 1, int((mid[k][ax] - cl[ax]) / w * BINS))
					cnt[j] += 1
					blo[j] = (blo[j] as Vector3).min(lo[k])
					bhi[j] = (bhi[j] as Vector3).max(hi[k])
				var left: Array = []
				var l := Vector3(1e9, 1e9, 1e9)
				var h := -l
				var c: int = 0
				for j in BINS - 1:
					l = l.min(blo[j])
					h = h.max(bhi[j])
					c += cnt[j]
					left.append(float(c) * _area(h - l) if c > 0 else 0.0)
				l = Vector3(1e9, 1e9, 1e9)
				h = -l
				c = 0
				for j in range(BINS - 1, 0, -1):
					l = l.min(blo[j])
					h = h.max(bhi[j])
					c += cnt[j]
					if c == 0 or c == b - a:
						continue
					var cost: float = float(left[j - 1]) + float(c) * _area(h - l) + _area(bh - bl) * 0.6
					if cost < best:
						best = cost
						axis = ax
						cut = cl[ax] + w * float(j) / float(BINS)
		var m: int = a
		if axis >= 0:
			var z: int = b - 1
			while m <= z:
				if mid[order[m]][axis] < cut:
					m += 1
				else:
					var t: int = order[m]
					order[m] = order[z]
					order[z] = t
					z -= 1
		if axis < 0 or m == a or m == b:
			bytes.encode_u32(o + 12, a)
			bytes.encode_u32(o + 28, b - a)
			continue
		bytes.encode_u32(o + 12, used)
		bytes.encode_u32(o + 28, 0)
		todo.append([used, a, m])
		todo.append([used + 1, m, b])
		used += 2
	return {"nodes": bytes.slice(0, used * 32), "order": order}

func _area(d: Vector3) -> float:
	return maxf(0.0, d.x * d.y + d.y * d.z + d.z * d.x)
