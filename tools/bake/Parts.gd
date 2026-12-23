extends RefCounted

# 여러 방이 함께 쓰는 부품. Kit 의 도형을 엮어 기둥, 난간, 등, 관, 컨테이너 같은 물건을 만든다.
# 물건마다 만들어진 까닭이 보이게 한다. 무게를 받는 것은 굵고, 붙은 것은 볼트와 받침이 있고, 물이 새는 곳 아래에는 자국이 있다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")

const CONC: Color = Color(0.330, 0.326, 0.318)
const CONC_DARK: Color = Color(0.215, 0.213, 0.208)
const STEEL: Color = Color(0.150, 0.156, 0.154)       # 어두운 회색 칠을 한 철골
const STEEL_L: Color = Color(0.250, 0.252, 0.244)
const BARE: Color = Color(0.50, 0.49, 0.47)
const ZINC: Color = Color(0.52, 0.53, 0.53)
const RUST: Color = Color(0.170, 0.122, 0.090)
const BLACK: Color = Color(0.030, 0.030, 0.031)
const FLOOD: Color = Color(1.0, 0.955, 0.875)         # 투광등의 흰빛

var k: RefCounted = null

func _init(kit: RefCounted) -> void:
	k = kit

# 앞쪽 두 모서리를 깎은 기둥. 바로 앞에서 보면 상자는 한 면만 보이므로, 깎은 면이 있어야 둥근 맛과 두께가 산다.
func pillar(lo: Vector3, hi: Vector3, cut: float, tint: Color, o: Dictionary = {}) -> void:
	var opt: Dictionary = {"tint": tint, "r": 1.2, "b": Vector4(0.0, 0.0, 0.8, 0.5), "wear": 0.7}
	opt.merge(o, true)
	k.block(Vector3(lo.x + cut, lo.y, lo.z), Vector3(hi.x - cut, hi.y, hi.z), Kit.M.CONCRETE, opt)
	k.block(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, hi.y, hi.z - cut), Kit.M.CONCRETE, opt)
	var half: float = cut / sqrt(2.0)
	for x in [lo.x + cut, hi.x - cut]:
		var e: Dictionary = opt.duplicate()
		e["rot"] = Vector3(0.0, 45.0, 0.0)
		k.put(Kit.S.BOX, Vector3(float(x), (lo.y + hi.y) * 0.5, hi.z - cut), Vector3(half, (hi.y - lo.y) * 0.5, half), Kit.M.CONCRETE, e)

# 철골 기둥이나 보. 길이 방향으로 뻗은 H 형강.
func beam(a: Vector3, b: Vector3, w: float, d: float, tint: Color = STEEL, wear: float = 0.42, roll: float = 0.0, web: float = 1.6, flange: float = 1.8, stiff: float = 0.0, grease: float = 0.0) -> void:
	k.bar(Kit.S.HBEAM, a, b, w, d, Kit.M.PAINT, {"tint": tint, "wear": wear, "r": 0.35, "a": Vector4(flange, web, stiff, 0.0), "b": Vector4(0.8, 0.5, 0.0, grease)}, roll)

func plate(lo: Vector3, hi: Vector3, tint: Color = STEEL, wear: float = 0.45, grease: float = 0.0) -> void:
	k.block(lo, hi, Kit.M.PAINT, {"tint": tint, "wear": wear, "r": 0.4, "b": Vector4(0.8, 0.5, 0.0, grease)})

# 볼트로 죈 덧판
func bolted(at: Vector3, half: Vector2, thick: float, tint: Color = STEEL, step: Vector2 = Vector2(7.0, 7.0)) -> void:
	plate(at - Vector3(half.x, half.y, thick), at + Vector3(half.x, half.y, 0.0), tint, 0.5)
	var nx: float = maxf(1.0, roundf((half.x * 2.0 - 2.0) / step.x))
	var ny: float = maxf(1.0, roundf((half.y * 2.0 - 2.0) / step.y))
	k.put(Kit.S.BOLTS, at + Vector3(0.0, 0.0, 0.5), Vector3(half.x - 0.6, half.y - 0.6, 0.9), Kit.M.PAINT,
		{"tint": tint * 1.1, "wear": 0.7, "a": Vector4((half.x * 2.0 - 1.2) / nx, (half.y * 2.0 - 1.2) / ny, 1.15, 0.0), "b": Vector4(1.0, 0.0, 0.0, 0.0)})

func pipe(a: Vector3, b: Vector3, r: float, tint: Color = STEEL_L, ring: float = 90.0, wear: float = 0.42) -> void:
	k.bar(Kit.S.PIPE, a, b, r + 1.7, r + 1.7, Kit.M.PAINT, {"tint": tint, "wear": wear, "a": Vector4(r, ring, 1.5, 8.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})

# 굽은 관. at 은 굽은 원의 가운데, turn 은 z 축 둘레로 돌리는 각도(0 이면 오른쪽 아래 사분면)
func elbow(at: Vector3, bend: float, r: float, turn: float, tint: Color = STEEL_L) -> void:
	var h: float = (bend + r) * 0.5
	var q := Quaternion(Vector3(0.0, 0.0, 1.0), deg_to_rad(turn))
	k.put(Kit.S.ELBOW, at + q * Vector3(h, h, 0.0), Vector3(h, h, r), Kit.M.PAINT, {"quat": q, "tint": tint, "a": Vector4(bend, r, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})

func rope(a: Vector3, b: Vector3, r: float = 0.9, tint: Color = Color(0.11, 0.11, 0.11)) -> void:
	k.bar(Kit.S.CYL, a, b, r, r, Kit.M.ROPE, {"tint": tint, "r": 0.1})

# 양 끝이 걸려 늘어진 전선
func sag(a: Vector3, b: Vector3, drop: float, r: float = 0.9, tint: Color = BLACK) -> void:
	var d: Vector3 = b - a
	var flat := Vector3(d.x, 0.0, d.z)
	var half: float = flat.length() * 0.5
	var turn: float = -rad_to_deg(atan2(d.z, d.x))
	var rise: float = d.y * 0.5
	var hy: float = drop * 0.5 + absf(rise) + r
	k.put(Kit.S.CABLE, Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5 + drop * 0.5, (a.z + b.z) * 0.5), Vector3(half, hy, r + 0.2), Kit.M.RUBBER,
		{"rot": Vector3(0.0, turn, 0.0), "tint": tint, "a": Vector4(r, rise, 0.0, 0.0), "r": 0.1})

# 난간. 관을 용접한 것이고 발끝 판이 있다.
# r 은 관의 반지름이다. dull 을 켜면 번들거리지 않는 검은 난간이 된다. 뒤에서 빛이 들어도 윗줄이 빛나지 않는다.
func railing(x0: float, x1: float, y: float, z: float, h: float = 35.0, step: float = 48.0, tint: Color = STEEL, r: float = 1.5, dull: bool = false) -> void:
	var w: float = x1 - x0
	var n: float = maxf(1.0, roundf((w - 3.0) / step))
	k.put(Kit.S.RAILING, Vector3((x0 + x1) * 0.5, y - h * 0.5, z), Vector3(w * 0.5, h * 0.5, r + 0.1), Kit.M.PLAIN if dull else Kit.M.PAINT,
		{"tint": tint, "wear": 0.55, "takes": false, "a": Vector4((w - 3.0) / n, r, 1.0, 4.0), "b": Vector4(0.0, 0.0, 0.0, 1.0) if dull else Vector4(0.7, 0.0, 0.0, 0.0)})

# 투광등 하나. aim 쪽을 비춘다. power 는 유리의 밝기다.
func flood(at: Vector3, aim: Vector3, size: Vector2, power: float, inner: float, outer: float, group: int = 1, col: Color = FLOOD, tint: Color = STEEL) -> void:
	var d: Vector3 = (aim - at).normalized()
	var u: Vector3 = Vector3(0.0, 1.0, 0.0).cross(d).normalized()
	if u.length() < 0.5:
		u = Vector3.RIGHT
	var v: Vector3 = d.cross(u).normalized()
	var q := Basis(u, v, d).get_rotation_quaternion()
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var depth: float = size.y * 0.42
	var body: Dictionary = {"quat": q, "tint": tint, "wear": 0.35, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0)}
	# 뒤통과 네 벽. 유리는 안으로 조금 들어가 있다.
	k.put(Kit.S.BOX, at - d * (depth + 1.0), Vector3(hx + 1.0, hy + 1.0, depth * 0.5), Kit.M.PAINT, body)
	for s in [-1.0, 1.0]:
		k.put(Kit.S.BOX, at + u * float(s) * (hx + 1.0) - d * depth * 0.4, Vector3(1.0, hy + 2.0, depth * 0.6), Kit.M.PAINT, body)
		k.put(Kit.S.BOX, at + v * float(s) * (hy + 1.0) - d * depth * 0.4, Vector3(hx + 2.0, 1.0, depth * 0.6), Kit.M.PAINT, body)
	# 방열 핀
	for i in 5:
		k.put(Kit.S.BOX, at - d * (depth * 1.7) + u * (float(i) - 2.0) * hx * 0.42, Vector3(0.5, hy * 0.8, depth * 0.32), Kit.M.PAINT, body)
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BOX, at - d * 0.8, Vector3(hx, hy, 0.5), Kit.M.LAMP, {"quat": q, "tint": col, "b": Vector4(power, 0.0, 0.0, 0.0), "r": 0.1})
	# 볼록한 유리. 옆에서 보아도 켜져 있는 것이 보인다.
	var dome: float = minf(hx, hy) * 0.80
	k.put(Kit.S.BALL, at - d * dome * 0.40, Vector3(dome, dome, dome), Kit.M.LAMP, {"tint": col, "b": Vector4(power, 0.0, 0.0, 0.0)})
	k.kind = keep
	k.rect_light(at, u * hx * 0.94, v * hy * 0.94, d, col, power, inner, outer, group)

# 쇠망을 씌운 벽등. 벽에서 z 쪽으로 튀어나온다.
func caged(at: Vector3, r: float, power: float, group: int = 1, col: Color = FLOOD) -> void:
	k.put(Kit.S.CYL, at + Vector3(0.0, 0.0, -r * 0.7), Vector3(r * 1.25, 1.6, r * 1.25), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": STEEL, "wear": 0.4})
	for a in 3:
		k.put(Kit.S.TUBE, at + Vector3(0.0, 0.0, 0.0), Vector3(r * 1.18, 0.55, r * 1.18), Kit.M.PAINT, {"rot": Vector3(90.0 if a == 0 else 0.0, 0.0, 90.0 if a == 1 else 0.0), "tint": STEEL, "a": Vector4(1.1, 0.0, 0.0, 0.0)})
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BALL, at, Vector3(r * 0.8, r * 0.8, r * 0.8), Kit.M.LAMP, {"tint": col, "b": Vector4(power, 0.0, 0.0, 0.0)})
	k.kind = keep
	k.ball_light(at, r * 0.8, col, power, group)

# 긴 형광등. 갓이 있고 아래를 비춘다.
func tube(at: Vector3, half: float, power: float, group: int = 1, col: Color = FLOOD) -> void:
	plate(at + Vector3(-half - 2.0, -4.0, -3.4), at + Vector3(half + 2.0, -1.2, 3.4), STEEL_L, 0.3)
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.CYL, at + Vector3(0.0, 0.4, 0.0), Vector3(1.1, half, 1.1), Kit.M.LAMP, {"rot": Vector3(0.0, 0.0, 90.0), "tint": col, "b": Vector4(power, 0.0, 0.0, 0.0)})
	k.kind = keep
	k.rect_light(at + Vector3(0.0, 1.6, 0.0), Vector3(half, 0.0, 0.0), Vector3(0.0, 0.0, 1.6), Vector3.DOWN * -1.0, col, power, 70.0, 89.0, group)

# 화물 컨테이너. 골이 진 옆면, 굵은 네 모서리, 위아래 틀.
func container(x0: float, x1: float, y1: float, h: float, z0: float, z1: float, tint: Color, wear: float = 0.5) -> void:
	var y0: float = y1 - h
	k.block(Vector3(x0 + 3.0, y0 + 3.0, z0), Vector3(x1 - 3.0, y1 - 4.0, z1 - 0.8), Kit.M.PAINT,
		{"shape": Kit.S.WAVE, "tint": tint, "wear": wear, "r": 0.4, "a": Vector4(8.6, 1.35, 0.0, 0.0), "b": Vector4(0.9, 0.4, 0.0, 0.0), "takes": true})
	for x in [x0, x1 - 5.0]:
		plate(Vector3(float(x), y0, z1 - 5.0), Vector3(float(x) + 5.0, y1, z1), tint * 0.92, wear + 0.08)
		for y in [y0 - 0.4, y1 - 5.6]:
			plate(Vector3(float(x) - 0.5, float(y), z1 - 5.0), Vector3(float(x) + 5.5, float(y) + 6.0, z1 + 0.7), tint * 0.7, 0.75)
			k.put(Kit.S.CYL, Vector3(float(x) + 2.5, float(y) + 3.0, z1 + 0.7), Vector3(1.3, 0.4, 1.3), Kit.M.RUBBER, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.01, 0.01, 0.01)})
	plate(Vector3(x0, y0, z1 - 4.0), Vector3(x1, y0 + 3.4, z1 - 0.2), tint * 0.95, wear + 0.05)
	plate(Vector3(x0, y1 - 5.0, z1 - 4.0), Vector3(x1, y1 - 0.6, z1), tint * 0.85, wear + 0.14)
	k.block(Vector3(x0 + 1.0, y0 + 0.6, z0), Vector3(x1 - 1.0, y0 + 3.0, z1 - 3.0), Kit.M.PAINT, {"tint": tint * 0.9, "wear": wear, "b": Vector4(0.9, 1.0, 0.0, 0.0)})

func ladder(x: float, y0: float, y1: float, z: float, w: float = 8.0, tint: Color = STEEL_L) -> void:
	k.put(Kit.S.LADDER, Vector3(x, (y0 + y1) * 0.5, z), Vector3(w, (y1 - y0) * 0.5, 1.8), Kit.M.PAINT, {"tint": tint, "wear": 0.6, "a": Vector4(10.0, 1.0, 0.8, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})

# 벽을 타고 가는 전선관과 받침쇠
func conduit(a: Vector3, b: Vector3, r: float = 1.6, tint: Color = ZINC) -> void:
	k.bar(Kit.S.CYL, a, b, r, r, Kit.M.GALV, {"tint": tint * 0.6, "r": 0.2, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	var d: Vector3 = b - a
	var n: int = maxi(1, int(d.length() / 58.0))
	for i in n:
		var p: Vector3 = a + d * ((float(i) + 0.5) / float(n))
		var across: Vector3 = Vector3(r + 2.4, 1.4, 0.7) if absf(d.y) > absf(d.x) else Vector3(1.4, r + 2.4, 0.7)
		k.put(Kit.S.BOX, p + Vector3(0.0, 0.0, r * 0.5), across, Kit.M.GALV, {"tint": tint * 0.5, "r": 0.3, "b": Vector4(0.4, 0.0, 0.0, 0.0)})

# 전기함. 문짝, 손잡이, 통풍구, 아래로 나가는 관. 둘레의 그을음은 부르는 쪽이 mark 로 얹는다.
func cabinet(lo: Vector3, hi: Vector3, tint: Color) -> void:
	plate(lo, hi, tint, 0.55)
	var w: float = hi.x - lo.x
	var mid: float = lo.x + w * 0.56
	for e in [[lo.x + 1.6, mid - 0.5], [mid + 0.5, hi.x - 1.6]]:
		plate(Vector3(float(e[0]), lo.y + 2.4, hi.z - 0.6), Vector3(float(e[1]), hi.y - 4.0, hi.z + 0.9), tint * 1.12, 0.6)
	k.put(Kit.S.CYL, Vector3(mid - 3.0, (lo.y + hi.y) * 0.5, hi.z + 1.4), Vector3(0.7, 3.4, 0.7), Kit.M.STEEL, {"tint": BARE})
	for i in 5:
		k.block(Vector3(mid + 3.0, hi.y - 16.0 + float(i) * 2.2, hi.z + 0.7), Vector3(hi.x - 4.0, hi.y - 15.1 + float(i) * 2.2, hi.z + 1.5), Kit.M.PAINT, {"tint": tint * 0.8, "r": 0.2})
	k.block(Vector3(lo.x + 5.0, lo.y + 6.0, hi.z + 0.7), Vector3(lo.x + 13.0, lo.y + 11.0, hi.z + 1.2), Kit.M.PAINT, {"tint": Color(0.46, 0.45, 0.40), "wear": 0.4, "r": 0.2})

# 감아올리는 철문. 홈통 두 줄 사이에 살이 층층이 걸려 있다.
func shutter(x0: float, x1: float, y0: float, y1: float, z: float, tint: Color) -> void:
	k.put(Kit.S.PLATES, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z - 3.0), Vector3((x1 - x0) * 0.5, (y1 - y0) * 0.5, 2.6), Kit.M.PAINT,
		{"tint": tint, "wear": 0.62, "r": 1.3, "a": Vector4(6.2, 0.25, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
	for x in [x0, x1]:
		plate(Vector3(float(x) - 4.0, y0, z - 5.0), Vector3(float(x) + 4.0, y1, z + 2.0), STEEL, 0.65)
	plate(Vector3(x0 - 6.0, y0 - 17.0, z - 8.0), Vector3(x1 + 6.0, y0 + 1.0, z + 9.0), STEEL, 0.5, 1.0)      # 상자의 윗면은 때로 검다. 바로 위의 등을 받아 밝아지면 디딜 턱으로 보인다
	plate(Vector3(x0 + 4.0, y1 - 6.0, z - 6.0), Vector3(x1 - 4.0, y1 - 1.0, z + 1.4), STEEL * 0.8, 0.75)

# 갈고리와 도르래 덩이. at 은 갈고리 끝, top 은 사슬이 매달린 높이다.
func hook(at: Vector3, top: float) -> void:
	for d in [-3.2, 3.2]:
		rope(Vector3(at.x + float(d), top, at.z), Vector3(at.x + float(d), at.y - 34.0, at.z), 0.8)
	plate(Vector3(at.x - 8.0, at.y - 40.0, at.z - 4.0), Vector3(at.x + 8.0, at.y - 20.0, at.z + 4.0), Color(0.30, 0.175, 0.045), 0.7)
	k.put(Kit.S.SHEAVE, Vector3(at.x, at.y - 32.0, at.z), Vector3(6.4, 6.4, 5.0), Kit.M.PAINT, {"tint": STEEL, "a": Vector4(1.8, 0.8, 1.8, 0.0)})
	k.put(Kit.S.CYL, Vector3(at.x, at.y - 16.0, at.z), Vector3(1.5, 5.0, 1.5), Kit.M.STEEL, {"tint": BARE * 0.7})
	# 갈고리. 자루에서 오른쪽으로 돌아 아래를 지나 왼쪽 위에서 끝난다.
	for turn in [-90.0, 0.0, 90.0]:
		var q := Quaternion(Vector3(0.0, 0.0, 1.0), deg_to_rad(float(turn)))
		k.put(Kit.S.ELBOW, Vector3(at.x, at.y - 6.0, at.z) + q * Vector3(3.1, 3.1, 0.0), Vector3(3.1, 3.1, 1.4), Kit.M.STEEL, {"quat": q, "tint": BARE * 0.6, "a": Vector4(4.8, 1.4, 0.0, 0.0)})

# 나무 깔판
func pallet(x: float, y: float, z: float, tint: Color = Color(0.170, 0.140, 0.105)) -> void:
	for i in 3:
		k.block(Vector3(x - 19.0 + 15.6 * float(i), y - 4.0, z - 15.0), Vector3(x - 19.0 + 15.6 * float(i) + 7.0, y - 0.8, z + 15.0), Kit.M.WOOD, {"tint": tint * 0.8, "r": 0.4})
	for i in 5:
		var pz: float = z + 14.0 - 7.0 * float(i)
		k.block(Vector3(x - 19.0, y - 5.0, pz - 2.4), Vector3(x + 19.4, y - 4.0, pz + 2.4), Kit.M.WOOD, {"tint": tint, "r": 0.3})
	k.block(Vector3(x - 19.0, y - 0.8, z + 11.0), Vector3(x + 19.4, y, z + 15.0), Kit.M.WOOD, {"tint": tint * 0.9, "r": 0.3})

# 벽이나 천장에 걸어 둔 관을 잡는 고리
func hanger(at: Vector3, r: float, up: float) -> void:
	k.put(Kit.S.TUBE, at, Vector3(r + 1.4, 1.1, r + 1.4), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, 90.0), "tint": ZINC * 0.5, "a": Vector4(1.2, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, at + Vector3(0.0, -(r + up) * 0.5 - 1.0, 0.0), Vector3(0.7, (up - r) * 0.5, 0.7), Kit.M.GALV, {"tint": ZINC * 0.5})

# 손잡이 바퀴가 달린 밸브. 관은 x 를 따라 간다.
func valve(at: Vector3, r: float, tint: Color = Color(0.230, 0.062, 0.040)) -> void:
	k.put(Kit.S.CYL, at, Vector3(r + 2.6, 5.0, r + 2.6), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": STEEL_L * 0.8, "wear": 0.6, "r": 1.2})
	for s in [-1.0, 1.0]:
		k.put(Kit.S.CYL, at + Vector3(7.0 * float(s), 0.0, 0.0), Vector3(r + 4.0, 1.2, r + 4.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": STEEL_L * 0.8, "wear": 0.7, "r": 0.4})
	k.put(Kit.S.CYL, at + Vector3(0.0, 0.0, r + 5.0), Vector3(1.4, 5.0, 1.4), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": BARE * 0.7})
	k.put(Kit.S.SHEAVE, at + Vector3(0.0, 0.0, r + 10.0), Vector3(8.0, 8.0, 1.0), Kit.M.PAINT, {"tint": tint, "wear": 0.6, "a": Vector4(1.8, 0.6, 1.8, 4.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})

# 짧은 말뚝. 차가 문틀을 들이받지 못하게 세운다.
func bollard(x: float, y: float, z: float, h: float, r: float, tint: Color) -> void:
	k.put(Kit.S.CYL, Vector3(x, y - h * 0.5, z), Vector3(r, h * 0.5, r), Kit.M.PAINT, {"tint": tint, "wear": 0.72, "r": 1.6, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, Vector3(x, y - h * 0.62, z), Vector3(r + 0.15, h * 0.13, r + 0.15), Kit.M.PAINT, {"tint": Color(0.40, 0.39, 0.36), "wear": 0.70, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	plate(Vector3(x - r - 3.0, y - 1.4, z - r - 3.0), Vector3(x + r + 3.0, y, z + r + 3.0), STEEL, 0.7)
