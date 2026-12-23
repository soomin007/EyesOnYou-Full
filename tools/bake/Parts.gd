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

# 뜻이 있는 색. 방마다 같아야 플레이어가 배운 것이 이어진다.
const SAFETY: Color = Color(0.80, 0.38, 0.014)        # 안전 노랑. 움직이는 발판과 그 레일의 끝에만 칠한다
const LIP: Color = Color(0.56, 0.545, 0.505)          # 바랜 흰 칠. 움직이지 않는 바닥과 발판의 앞 모서리에만 칠한다
const DANGER: Color = Color(0.27, 0.060, 0.022)       # 가시를 심은 홈의 검붉은 테두리
const TIP: Color = Color(1.0, 0.235, 0.022)           # 가시 끝의 주황
const INK: Color = Color(0.022, 0.022, 0.023)
const DULL: Dictionary = {"tint": Color(0.028, 0.028, 0.029), "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)}      # 빛을 먹는 검은 것. 윗면이 밝으면 안 되는 물건에 쓴다

var k: RefCounted = null

func _init(kit: RefCounted) -> void:
	k = kit

# 앞쪽 두 모서리를 깎은 기둥. 바로 앞에서 보면 상자는 한 면만 보이므로, 깎은 면이 있어야 둥근 맛과 두께가 산다.
func pillar(lo: Vector3, hi: Vector3, cut: float, tint: Color, o: Dictionary = {}) -> int:
	var m: int = k.mass(lo, hi, {"cut": cut, "sides": "lrb"})
	var opt: Dictionary = {"tint": tint, "r": 1.2, "b": Vector4(0.0, 0.0, 0.8, 0.5), "wear": 0.7}
	opt.merge(o, true)
	k.block(Vector3(lo.x + cut, lo.y, lo.z), Vector3(hi.x - cut, hi.y, hi.z), Kit.M.CONCRETE, opt)
	k.block(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, hi.y, hi.z - cut), Kit.M.CONCRETE, opt)
	var half: float = cut / sqrt(2.0)
	for x in [lo.x + cut, hi.x - cut]:
		var e: Dictionary = opt.duplicate()
		e["rot"] = Vector3(0.0, 45.0, 0.0)
		k.put(Kit.S.BOX, Vector3(float(x), (lo.y + hi.y) * 0.5, hi.z - cut), Vector3(half, (hi.y - lo.y) * 0.5, half), Kit.M.CONCRETE, e)
	k.close()
	return m

# 철골 기둥이나 보. 길이 방향으로 뻗은 H 형강.
func beam(a: Vector3, b: Vector3, w: float, d: float, tint: Color = STEEL, wear: float = 0.42, roll: float = 0.0, web: float = 1.6, flange: float = 1.8, stiff: float = 0.0, grease: float = 0.0) -> void:
	k.bar(Kit.S.HBEAM, a, b, w, d, Kit.M.PAINT, {"tint": tint, "wear": wear, "r": 0.35, "a": Vector4(flange, web, stiff, 0.0), "b": Vector4(0.8, 0.5, 0.0, grease)}, roll)

func plate(lo: Vector3, hi: Vector3, tint: Color = STEEL, wear: float = 0.45, grease: float = 0.0) -> void:
	k.block(lo, hi, Kit.M.PAINT, {"tint": tint, "wear": wear, "r": 0.4, "b": Vector4(0.8, 0.5, 0.0, grease)})

# 옆면과 윗면까지 제 원근으로 보이는 쇳덩이
func chunk(lo: Vector3, hi: Vector3, tint: Color = STEEL, wear: float = 0.45, grease: float = 0.0, sides: String = "lrtb") -> void:
	k.mass(lo, hi, {"sides": sides})
	plate(lo, hi, tint, wear, grease)
	k.close()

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
	var deep: bool = absf(d.z) > 4.0          # 양 끝의 깊이가 다르면 비스듬한 면에 놓는다. 그래야 두 끝이 저마다 매인 자리를 따라간다
	if deep:
		k.fold(Vector2(a.x, a.z), Vector2(b.x, b.z), (a.y + b.y) * 0.5 + drop * 0.5 - hy - 3.0, (a.y + b.y) * 0.5 + drop * 0.5 + hy + 3.0)
	k.put(Kit.S.CABLE, Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5 + drop * 0.5, (a.z + b.z) * 0.5), Vector3(half, hy, r + 0.2), Kit.M.RUBBER,
		{"rot": Vector3(0.0, turn, 0.0), "tint": tint, "a": Vector4(r, rise, 0.0, 0.0), "r": 0.1})
	if deep:
		k.unfold()

# 난간. 관을 용접한 것이고 발끝 판이 있다.
# r 은 관의 반지름이다. dull 을 켜면 번들거리지 않는 검은 난간이 된다. 뒤에서 빛이 들어도 윗줄이 빛나지 않는다.
func railing(x0: float, x1: float, y: float, z: float, h: float = 35.0, step: float = 48.0, tint: Color = STEEL, r: float = 1.5, dull: bool = false) -> void:
	var w: float = x1 - x0
	var n: float = maxf(1.0, roundf((w - 3.0) / step))
	k.put(Kit.S.RAILING, Vector3((x0 + x1) * 0.5, y - h * 0.5, z), Vector3(w * 0.5, h * 0.5, r + 0.1), Kit.M.PLAIN if dull else Kit.M.PAINT,
		{"tint": tint, "wear": 0.55, "takes": false, "a": Vector4((w - 3.0) / n, r, 1.0, 4.0), "b": Vector4(0.0, 0.0, 0.0, 1.0) if dull else Vector4(0.7, 0.0, 0.0, 0.0)})

# 투광등 하나. aim 쪽을 비춘다. power 는 유리의 밝기다.
# hang 을 적으면 거기서 내려온 자루와 멍에가 등을 문다.
func flood(at: Vector3, aim: Vector3, size: Vector2, power: float, inner: float, outer: float, group: int = 1, col: Color = FLOOD, tint: Color = STEEL, hang: Vector3 = Vector3.INF) -> void:
	k.card(at.z)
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
	if hang.is_finite():
		var mid: Vector3 = at - d * depth * 0.6
		var top: Vector3 = Vector3(mid.x, mid.y - hy - 8.0, mid.z)
		for s in [-1.0, 1.0]:
			k.bar(Kit.S.BOX, mid + u * float(s) * (hx + 3.0), Vector3(mid.x + (hx + 3.0) * float(s) * signf(u.x), top.y, mid.z), 0.8, 2.2, Kit.M.PAINT, body)
		k.block(Vector3(mid.x - hx - 4.0, top.y - 1.6, mid.z - 2.4), Vector3(mid.x + hx + 4.0, top.y, mid.z + 2.4), Kit.M.PAINT, body)
		k.bar(Kit.S.CYL, top, Vector3(mid.x, hang.y, mid.z), 1.7, 1.7, Kit.M.PAINT, body)
	k.uncard()

# 쇠망을 씌운 벽등. 벽에서 z 쪽으로 튀어나온다.
func caged(at: Vector3, r: float, power: float, group: int = 1, col: Color = FLOOD) -> void:
	k.card(at.z)
	k.put(Kit.S.CYL, at + Vector3(0.0, 0.0, -r * 0.7), Vector3(r * 1.25, 1.6, r * 1.25), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": STEEL, "wear": 0.4})
	for a in 3:
		k.put(Kit.S.TUBE, at + Vector3(0.0, 0.0, 0.0), Vector3(r * 1.18, 0.55, r * 1.18), Kit.M.PAINT, {"rot": Vector3(90.0 if a == 0 else 0.0, 0.0, 90.0 if a == 1 else 0.0), "tint": STEEL, "a": Vector4(1.1, 0.0, 0.0, 0.0)})
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BALL, at, Vector3(r * 0.8, r * 0.8, r * 0.8), Kit.M.LAMP, {"tint": col, "b": Vector4(power, 0.0, 0.0, 0.0)})
	k.kind = keep
	k.ball_light(at, r * 0.8, col, power, group)
	k.uncard()

# 긴 형광등. 갓이 있고 아래를 비춘다. power 가 0 이면 꺼진 등이다.
func tube(at: Vector3, half: float, power: float, group: int = 1, col: Color = FLOOD) -> void:
	k.card(at.z)
	plate(at + Vector3(-half - 2.0, -4.0, -3.4), at + Vector3(half + 2.0, -1.2, 3.4), STEEL_L, 0.3)
	if power <= 0.0:
		k.put(Kit.S.CYL, at + Vector3(0.0, 0.4, 0.0), Vector3(1.1, half, 1.1), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.150, 0.152, 0.148), "b": Vector4(0.2, 0.0, 0.0, 0.0)})
		k.uncard()
		return
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.CYL, at + Vector3(0.0, 0.4, 0.0), Vector3(1.1, half, 1.1), Kit.M.LAMP, {"rot": Vector3(0.0, 0.0, 90.0), "tint": col, "b": Vector4(power, 0.0, 0.0, 0.0)})
	k.kind = keep
	k.rect_light(at + Vector3(0.0, 1.6, 0.0), Vector3(half, 0.0, 0.0), Vector3(0.0, 0.0, 1.6), Vector3.DOWN * -1.0, col, power, 70.0, 89.0, group)
	k.uncard()

# 화물 컨테이너. 골이 진 옆면, 굵은 네 모서리, 위아래 틀.
func container(x0: float, x1: float, y1: float, h: float, z0: float, z1: float, tint: Color, wear: float = 0.5) -> void:
	var y0: float = y1 - h
	k.mass(Vector3(x0, y0, z0), Vector3(x1, y1, z1), {"tol": 6.0})
	# 양 끝 벽의 골
	for s in [-1.0, 1.0]:
		k.put(Kit.S.WAVE, Vector3((x0 + x1) * 0.5 + ((x1 - x0) * 0.5 - 5.0) * float(s), (y0 + y1) * 0.5 - 0.5, (z0 + z1) * 0.5), Vector3((z1 - z0) * 0.5 - 3.0, h * 0.5 - 3.5, 4.0), Kit.M.PAINT,
			{"rot": Vector3(0.0, 90.0 * float(s), 0.0), "tint": tint, "wear": wear, "r": 0.4, "a": Vector4(9.2, 1.35, 0.0, 0.0), "b": Vector4(0.9, 0.4, 0.0, 0.0)})
		plate(Vector3((x0 if float(s) < 0.0 else x1 - 5.0), y0, z0), Vector3((x0 + 5.0 if float(s) < 0.0 else x1), y1, z0 + 5.0), tint * 0.92, wear + 0.08)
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
	k.close()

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
	k.mass(lo, hi)
	plate(lo, hi, tint, 0.55)
	var w: float = hi.x - lo.x
	var mid: float = lo.x + w * 0.56
	for e in [[lo.x + 1.6, mid - 0.5], [mid + 0.5, hi.x - 1.6]]:
		plate(Vector3(float(e[0]), lo.y + 2.4, hi.z - 0.6), Vector3(float(e[1]), hi.y - 4.0, hi.z + 0.9), tint * 1.12, 0.6)
	k.put(Kit.S.CYL, Vector3(mid - 3.0, (lo.y + hi.y) * 0.5, hi.z + 1.4), Vector3(0.7, 3.4, 0.7), Kit.M.STEEL, {"tint": BARE})
	for i in 5:
		k.block(Vector3(mid + 3.0, hi.y - 16.0 + float(i) * 2.2, hi.z + 0.7), Vector3(hi.x - 4.0, hi.y - 15.1 + float(i) * 2.2, hi.z + 1.5), Kit.M.PAINT, {"tint": tint * 0.8, "r": 0.2})
	k.block(Vector3(lo.x + 5.0, lo.y + 6.0, hi.z + 0.7), Vector3(lo.x + 13.0, lo.y + 11.0, hi.z + 1.2), Kit.M.PAINT, {"tint": Color(0.46, 0.45, 0.40), "wear": 0.4, "r": 0.2})
	k.close()

# 감아올리는 철문. 홈통 두 줄 사이에 살이 층층이 걸려 있다.
func shutter(x0: float, x1: float, y0: float, y1: float, z: float, tint: Color) -> void:
	k.put(Kit.S.PLATES, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z - 3.0), Vector3((x1 - x0) * 0.5, (y1 - y0) * 0.5, 2.6), Kit.M.PAINT,
		{"tint": tint, "wear": 0.62, "r": 1.3, "a": Vector4(6.2, 0.25, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
	for x in [x0, x1]:
		plate(Vector3(float(x) - 4.0, y0, z - 5.0), Vector3(float(x) + 4.0, y1, z + 2.0), STEEL, 0.65)
	chunk(Vector3(x0 - 6.0, y0 - 17.0, z - 8.0), Vector3(x1 + 6.0, y0 + 1.0, z + 9.0), STEEL, 0.5, 1.0)      # 상자의 윗면은 때로 검다. 바로 위의 등을 받아 밝아지면 디딜 턱으로 보인다
	plate(Vector3(x0 + 4.0, y1 - 6.0, z - 6.0), Vector3(x1 - 4.0, y1 - 1.0, z + 1.4), STEEL * 0.8, 0.75)

# 갈고리와 도르래 덩이. at 은 갈고리 끝, top 은 사슬이 매달린 높이다.
func hook(at: Vector3, top: float) -> void:
	k.card(at.z)
	for d in [-3.2, 3.2]:
		rope(Vector3(at.x + float(d), top, at.z), Vector3(at.x + float(d), at.y - 34.0, at.z), 0.8)
	plate(Vector3(at.x - 8.0, at.y - 40.0, at.z - 4.0), Vector3(at.x + 8.0, at.y - 20.0, at.z + 4.0), Color(0.30, 0.175, 0.045), 0.7)
	k.put(Kit.S.SHEAVE, Vector3(at.x, at.y - 32.0, at.z), Vector3(6.4, 6.4, 5.0), Kit.M.PAINT, {"tint": STEEL, "a": Vector4(1.8, 0.8, 1.8, 0.0)})
	k.put(Kit.S.CYL, Vector3(at.x, at.y - 16.0, at.z), Vector3(1.5, 5.0, 1.5), Kit.M.STEEL, {"tint": BARE * 0.7})
	# 갈고리. 자루에서 오른쪽으로 돌아 아래를 지나 왼쪽 위에서 끝난다.
	for turn in [-90.0, 0.0, 90.0]:
		var q := Quaternion(Vector3(0.0, 0.0, 1.0), deg_to_rad(float(turn)))
		k.put(Kit.S.ELBOW, Vector3(at.x, at.y - 6.0, at.z) + q * Vector3(3.1, 3.1, 0.0), Vector3(3.1, 3.1, 1.4), Kit.M.STEEL, {"quat": q, "tint": BARE * 0.6, "a": Vector4(4.8, 1.4, 0.0, 0.0)})
	k.uncard()

# 나무 깔판
func pallet(x: float, y: float, z: float, tint: Color = Color(0.170, 0.140, 0.105)) -> void:
	for i in 3:
		k.block(Vector3(x - 19.0 + 15.6 * float(i), y - 4.0, z - 15.0), Vector3(x - 19.0 + 15.6 * float(i) + 7.0, y - 0.8, z + 15.0), Kit.M.WOOD, {"tint": tint * 0.8, "r": 0.4})
	for i in 5:
		var pz: float = z + 14.0 - 7.0 * float(i)
		k.block(Vector3(x - 19.0, y - 5.0, pz - 2.4), Vector3(x + 19.4, y - 4.0, pz + 2.4), Kit.M.WOOD, {"tint": tint, "r": 0.3})
	k.block(Vector3(x - 19.0, y - 0.8, z + 11.0), Vector3(x + 19.4, y, z + 15.0), Kit.M.WOOD, {"tint": tint * 0.9, "r": 0.3})

# 벽에 볼트로 박은 팔이 관을 떠받친다. at 은 관의 가운데, wall 은 벽의 z 이다.
func saddle(at: Vector3, r: float, wall: float) -> void:
	var y: float = at.y + r
	k.put(Kit.S.TUBE, at, Vector3(r + 1.4, 1.1, r + 1.4), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, 90.0), "tint": ZINC * 0.5, "a": Vector4(1.2, 0.0, 0.0, 0.0)})
	k.mass(Vector3(at.x - 2.6, y, wall), Vector3(at.x + 2.6, y + 3.4, at.z + r * 0.7), {"sides": "lr"})
	plate(Vector3(at.x - 2.6, y, wall), Vector3(at.x + 2.6, y + 3.4, at.z + r * 0.7), STEEL * 0.8, 0.5)
	k.close()
	plate(Vector3(at.x - 5.0, y - 5.0, wall), Vector3(at.x + 5.0, y + 9.0, wall + 1.4), STEEL * 0.8, 0.5)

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
	k.card(z)
	k.put(Kit.S.CYL, Vector3(x, y - h * 0.5, z), Vector3(r, h * 0.5, r), Kit.M.PAINT, {"tint": tint, "wear": 0.72, "r": 1.6, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, Vector3(x, y - h * 0.62, z), Vector3(r + 0.15, h * 0.13, r + 0.15), Kit.M.PAINT, {"tint": Color(0.40, 0.39, 0.36), "wear": 0.70, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	plate(Vector3(x - r - 3.0, y - 1.4, z - r - 3.0), Vector3(x + r + 3.0, y, z + r + 3.0), STEEL, 0.7)
	k.uncard()

# 네 귀에 ㄱ자 강을 세우고 엇살로 엮은 기둥. 앞 틀과 뒤 틀은 저마다의 깊이에, 양옆의 엇살은 접힌 면으로 놓아서
# 카메라가 지나갈 때 속이 들여다보인다.
func lattice(x: float, y0: float, y1: float, z0: float, z1: float, half: float, step: float = 27.0, tint: Color = STEEL) -> void:
	var look: Dictionary = {"tint": tint, "wear": 0.5, "r": 0.2, "b": Vector4(0.9, 0.0, 0.0, 0.0)}
	for z in [z0, z1]:
		k.card(float(z))
		for sx in [-1.0, 1.0]:
			var e: Dictionary = look.duplicate()
			e["a"] = Vector4(1.3, 0.0, 0.0, 0.0)
			k.bar(Kit.S.ANGLE, Vector3(x + half * float(sx), y0, float(z)), Vector3(x + half * float(sx), y1, float(z)), 3.4, 3.4, Kit.M.PAINT, e,
				(180.0 if float(sx) > 0.0 else 0.0) + (90.0 if (1.0 if float(z) == z1 else -1.0) == float(sx) else 0.0))
		var f: Dictionary = look.duplicate()
		f.merge({"rot": Vector3(0.0, 0.0, 90.0), "a": Vector4(step, 0.9, 1.1, 0.0)}, true)
		k.put(Kit.S.TRUSS, Vector3(x, (y0 + y1) * 0.5, float(z)), Vector3((y1 - y0) * 0.5, half, 1.2), Kit.M.PAINT, f)
		k.uncard()
	for sx in [-1.0, 1.0]:
		var g: Dictionary = look.duplicate()
		g.merge({"quat": Basis(Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(1.0, 0.0, 0.0)).get_rotation_quaternion(), "a": Vector4(step, 0.9, 1.1, 0.0)}, true)
		k.fold(Vector2(x + half * float(sx), z1), Vector2(x + half * float(sx), z0), y0, y1)
		k.put(Kit.S.TRUSS, Vector3(x + half * float(sx), (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3((y1 - y0) * 0.5, (z1 - z0) * 0.5, 1.2), Kit.M.PAINT, g)
		k.unfold()

# ── 밟는 자리와 위험한 자리. 방마다 같은 부품을 쓴다 ─────────────

# 움직이지 않는 바닥과 발판의 앞 모서리에 두른 바랜 흰 칠. 화면에서 옅은 윗선이 있으면 설 수 있는 자리다.
func lip(x0: float, x1: float, y: float, thick: float, z: float, shine: float) -> void:
	k.block(Vector3(x0, y - 0.1, 0.0), Vector3(x1, y + thick, z), Kit.M.PAINT, {"tint": LIP, "wear": 0.46, "r": 0.9, "b": Vector4(0.5, 0.0, shine, 0.0)})

# 이동 발판의 상판. 밟는 면은 가운데에서 12 위, 두께는 24 다.
# 앞 모서리 전체에 안전 노랑을 두르고 양 끝에 빗금판을 단다. 노란 윗선과 빗금은 움직이는 발판에만 있다.
# rail 은 레일의 z 이다. 양 끝 판에 레일이 드나드는 검은 구멍을 낸다. 없으면 NAN.
func deck(c: Vector2, half: float, rail: float = NAN, drop: float = 4.6) -> void:
	var y: float = c.y - 12.0
	var x0: float = c.x - half
	var x1: float = c.x + half
	var steel: Dictionary = {"tint": STEEL * 0.75, "wear": 0.45, "r": 0.5, "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true}
	k.mass(Vector3(x0, y, -34.0), Vector3(x1, y + 24.0, 6.5))
	# 미끄럼을 막는 검은 깔판. 앞의 노란 띠보다 밝거나 넓으면 회색 널빤지로 보인다
	k.block(Vector3(x0 + 2.0, y + 0.3, -32.0), Vector3(x1 - 2.0, y + 3.0, 0.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.030, 0.030), "r": 0.6, "b": Vector4(0.0, 0.0, 0.0, 1.0), "takes": true})
	k.mark(Kit.K.SCUFF, Vector3(c.x, y + 0.3, -22.0), Vector2(half - 6.0, 10.0), Kit.F.TOP, Color(0.060, 0.058, 0.055), 0.5)
	# 앞 보와 뒤 보. 위아래 날개가 있는 홈강이다.
	k.block(Vector3(x0, y + 2.0, 0.0), Vector3(x1, y + 21.0, 3.0), Kit.M.PAINT, steel)
	k.block(Vector3(x0, y + 2.0, -34.0), Vector3(x1, y + 22.0, -31.0), Kit.M.PAINT, steel)
	k.block(Vector3(x0, y, -12.0), Vector3(x1, y + 4.6, 6.5), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.46, "r": 0.9, "b": Vector4(0.5, 0.0, 0.22, 0.0), "takes": true})
	k.mark(Kit.K.SCUFF, Vector3(c.x, y, -3.0), Vector2(half * 0.7, 7.0), Kit.F.TOP, Color(0.060, 0.052, 0.040), 0.45)
	k.block(Vector3(x0, y + 20.6, 1.0), Vector3(x1, y + 24.0, 6.0), Kit.M.PAINT, {"tint": STEEL * 0.8, "wear": 0.5, "r": 0.7, "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	for s in [-1.0, 1.0]:
		# 끝 판. 옆에서 보면 상판의 두께가 여기서 드러난다
		var bx: float = x0 if float(s) < 0.0 else x1 - 2.4
		k.block(Vector3(bx, y + 1.0, -34.0), Vector3(bx + 2.4, y + 23.0, 2.5), Kit.M.PAINT, {"tint": STEEL * 0.95, "wear": 0.5, "r": 0.5, "b": Vector4(0.9, 0.0, 0.0, 0.0)})
		k.block(Vector3(bx, y, -34.0), Vector3(bx + 2.4, y + 4.0, -11.0), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.55, "r": 0.6, "b": Vector4(0.5, 0.0, 0.20, 0.0)})
		if not is_nan(rail):
			for dy in [-4.6, 4.6]:
				k.put(Kit.S.CYL, Vector3(bx + 1.2, c.y + drop + float(dy), rail), Vector3(3.0, 1.45, 3.0), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.012, 0.012, 0.012), "r": 0.3})
		var ex: float = c.x + (half - 12.0) * float(s)
		k.block(Vector3(ex - 12.0, y + 4.6, 2.0), Vector3(ex + 12.0, y + 24.0, 6.2), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.45, "r": 0.6, "b": Vector4(0.6, 0.0, 0.22, 0.0), "takes": true})
		k.mark(Kit.K.HAZARD, Vector3(ex, y + 14.6, 6.2), Vector2(13.0, 10.0), Kit.F.WALL, INK, 1.0, Vector4(11.0, float(s), 0.0, 0.0))
		# 봉을 무는 바퀴의 굴대집. 움직이는 물건이라는 것을 가운데에서 한 번 더 알린다
		for ring in [[6.8, 5.0, BARE * 0.9, 0.05], [4.9, 5.4, BLACK, 0.0], [2.3, 6.6, BARE * 0.9, 0.06]]:
			k.put(Kit.S.CYL, Vector3(c.x + 15.0 * float(s), y + 13.0, float(ring[1]) - 1.0), Vector3(float(ring[0]), 1.0, float(ring[0])), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": ring[2], "wear": 0.4, "r": 0.5, "b": Vector4(0.5, 0.0, float(ring[3]), 0.0)})
	# 보강판
	for dx in [-52.0, -34.0, 34.0, 52.0]:
		if absf(float(dx)) < half - 26.0:
			k.block(Vector3(c.x + float(dx) - 0.8, y + 4.0, 2.5), Vector3(c.x + float(dx) + 0.8, y + 21.0, 5.0), Kit.M.PAINT, {"tint": STEEL * 0.8, "wear": 0.5, "r": 0.3, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	k.close()

# 이동 발판이 타는 레일. 밟는 자리가 아니다. 형강으로 지으면 평평한 윗면이 발판으로 보여 플레이어가 뛰어내리므로, 가는 봉 두 줄만 건너지른다.
# 봉은 빛을 먹는 검은색이라 위에 밝은 줄이 서지 않는다. 양 끝의 노란 멈춤쇠는 발판 끝이 거기까지 간다는 표시다. 멈춤쇠를 받칠 것은 부르는 쪽이 짓는다.
# 돌려주는 것은 두 멈춤쇠의 가운데이다.
func track(m: Dictionary, z: float, ties: Array) -> Array:
	var y: float = (m["from"] as Vector2).y + 4.6       # 뒤로 물러난 만큼 낮춰야 화면에서 발판 두께의 가운데를 지난다
	var half: float = float(m["w"]) * 0.5
	var x0: float = (m["from"] as Vector2).x - half - 1.0
	var x1: float = (m["to"] as Vector2).x + half + 1.0
	for dy in [-4.6, 4.6]:
		k.bar(Kit.S.CYL, Vector3(x0 - 8.0, y + float(dy), z), Vector3(x1 + 8.0, y + float(dy), z), 1.6, 1.6, Kit.M.PLAIN, DULL)
	# 두 봉을 묶는 짧은 쇠
	for x in ties:
		k.block(Vector3(float(x) - 1.5, y - 7.0, z - 2.4), Vector3(float(x) + 1.5, y + 7.0, z + 1.0), Kit.M.PLAIN, DULL)
	# 발판이 닿아 서는 멈춤쇠. 검은 고무를 물린 노란 쇳덩이다
	var out: Array = []
	for e in [[x0, -1.0], [x1, 1.0]]:
		var x: float = e[0]
		var d: float = e[1]
		var at := Vector3(x + 10.5 * d, y, z)
		k.put(Kit.S.CYL, Vector3(x + 2.4 * d, y, z), Vector3(5.0, 2.4, 5.0), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.030, 0.030, 0.031), "r": 1.4})
		k.mass(at - Vector3(6.0, 8.5, 7.0), at + Vector3(6.0, 8.5, 7.0))
		k.block(at - Vector3(6.0, 8.5, 7.0), at + Vector3(6.0, 8.5, 7.0), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.38, "r": 1.2, "b": Vector4(0.6, 0.0, 0.20, 0.0)})
		k.put(Kit.S.CYL, at + Vector3(0.0, 0.0, 7.4), Vector3(2.4, 0.9, 2.4), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": BLACK, "wear": 0.2, "r": 0.4})
		k.close()
		out.append(at)
	return out

# 바닥에서 올라온 받침대. 멈춤쇠 at 의 바로 아래를 떠받친다. 밑판을 볼트로 조이고 뒤로 버팀대를 하나 댔다.
func stand(at: Vector3, ground: float) -> void:
	var y: float = at.y + 8.0
	k.mass(Vector3(at.x - 4.0, y, at.z - 4.0), Vector3(at.x + 4.0, ground, at.z + 4.0), {"sides": "lr"})
	k.bar(Kit.S.HBEAM, Vector3(at.x, y, at.z), Vector3(at.x, ground, at.z), 4.0, 4.0, Kit.M.PAINT, {"tint": STEEL * 0.85, "wear": 0.45, "r": 0.3, "a": Vector4(1.3, 1.2, 0.0, 0.0), "b": Vector4(0.8, 0.5, 0.0, 0.0)}, 90.0)
	k.close()
	plate(Vector3(at.x - 5.0, y - 1.0, at.z - 6.0), Vector3(at.x + 5.0, y + 1.4, at.z + 5.0), STEEL * 0.85, 0.5)
	k.card(at.z + 9.0)
	plate(Vector3(at.x - 9.0, ground - 1.8, at.z - 9.0), Vector3(at.x + 9.0, ground, at.z + 9.0), STEEL, 0.6)
	for sx in [-1.0, 1.0]:
		k.put(Kit.S.CYL, Vector3(at.x + 6.6 * float(sx), ground - 2.4, at.z + 6.0), Vector3(1.3, 0.9, 1.3), Kit.M.STEEL, {"tint": BARE * 0.6, "r": 0.2})
	k.uncard()
	k.fold(Vector2(at.x, at.z - 4.0), Vector2(at.x, at.z - 34.0), y + 14.0, ground)
	k.bar(Kit.S.BOX, Vector3(at.x, y + 18.0, at.z - 3.0), Vector3(at.x, ground - 1.0, at.z - 33.0), 1.3, 1.3, Kit.M.PAINT, {"tint": STEEL * 0.85, "wear": 0.45, "r": 0.3, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	k.unfold()

# 가시 도랑. 바닥을 앞 끝에서 뒤까지 가로질러 얕게 파고 쇠 상자를 앉힌 다음, 줄마다 쇠띠를 볼트로 조이고 그 위에 벼린 가시를 용접해 세웠다.
# 길에 묻는 차량 저지 가시와 같은 짜임이다. 앞은 트여 있어서 바닥이 거기서 낮아지는 것이 옆에서 보인다.
#   x0 x1    도랑의 양 끝         ground  둘레 바닥의 높이        deep   파낸 깊이
#   z0 z1    도랑의 뒤와 앞       tips    가시 끝의 높이(판정의 윗끝)
#   xs       앞줄 가시의 x 들. 뒷줄은 반 칸 어긋나게 선다. 몇 줄이 서는지는 도랑의 깊이가 정한다
# ground_mass 는 이 도랑이 난 바닥의 덩어리 번호이다. 양 옆벽은 그 바닥의 면이라서 거기 붙여 굽는다.
func trench(x0: float, x1: float, ground: float, deep: float, z0: float, z1: float, tips: float, xs: Array, ground_mass: int) -> void:
	var low: float = ground + deep
	var rust: Dictionary = {"tint": Color(0.058, 0.047, 0.040), "wear": 0.25, "r": 0.5, "takes": true, "b": Vector4(1.0, 0.9, 0.0, 0.0)}
	k.mass(Vector3(x0, low, z0), Vector3(x1, low + 3.0, z1), {"sides": "t", "look": "pit"})
	k.block(Vector3(x0, low, z0), Vector3(x1, low + 3.0, z1), Kit.M.PAINT, rust)
	k.close()
	k.face(ground_mass, "r", Vector3(x0 - 30.0, ground, z0), Vector3(x0, low, z1))
	k.face(ground_mass, "l", Vector3(x1, ground, z0), Vector3(x1 + 30.0, low, z1))
	# 테두리에 박은 쇠 모서리. 양옆과 뒤를 두른다. 뒤 모서리의 앞면은 바닥의 앞 끝보다 한참 뒤라서 따로 한 장이 된다
	var trim: Dictionary = {"tint": DANGER, "wear": 0.55, "r": 0.5, "b": Vector4(0.8, 0.0, 0.06, 0.0)}
	k.reopen(ground_mass)
	for e in [x0 - 4.5, x1]:
		k.block(Vector3(float(e), ground - 0.3, z0 - 4.5), Vector3(float(e) + 4.5, low, z1 + 0.6), Kit.M.PAINT, trim)
	k.block(Vector3(x0, ground - 0.3, z0 - 4.5), Vector3(x1, low, z0), Kit.M.PAINT, trim)
	k.close()
	k.block(Vector3(x0, ground, z0 - 1.0), Vector3(x1, low, z0 + 0.4), Kit.M.PAINT, trim)
	var pitch: float = float(xs[1]) - float(xs[0]) if xs.size() > 1 else 24.0
	var rows: int = maxi(1, int(floorf((z1 - z0 - 20.0) / 42.0)) + 1)
	for i in rows:
		var z: float = z1 - 10.0 - 42.0 * float(i)
		k.card(z + 1.0)
		# 쇠띠와 볼트
		k.block(Vector3(x0 + 18.0, low - 2.6, z - 7.0), Vector3(x1 - 18.0, low, z + 7.0), Kit.M.PAINT, {"tint": Color(0.062, 0.049, 0.040), "wear": 0.3, "r": 0.4, "b": Vector4(1.0, 0.8, 0.0, 0.0)})
		var half_step: bool = i % 2 == 1
		for j in xs.size() - (1 if half_step else 0):
			var x: float = float(xs[j]) + (pitch * 0.5 if half_step else 0.0)
			var h: float = low - 2.6 - tips
			k.put(Kit.S.CONES, Vector3(x, tips + h * 0.5, z), Vector3(3.6, h * 0.5, 3.6), Kit.M.SPIKE,
				{"rot": Vector3(0.0, 45.0, 0.0), "tint": TIP, "wear": 0.8, "a": Vector4(8.0, 3.4, 1.0, 0.0), "b": Vector4(0.62 if i == 0 else 0.16, 0.62, 0.0, 0.0)})
			# 용접 살
			k.put(Kit.S.BOX, Vector3(x, low - 3.0, z), Vector3(4.0, 0.8, 4.0), Kit.M.STEEL, {"rot": Vector3(0.0, 45.0, 0.0), "tint": Color(0.20, 0.17, 0.145), "r": 0.85, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
			if j % 2 == 0 and j < xs.size() - 1:
				k.put(Kit.S.CYL, Vector3(x + pitch * 0.5, low - 3.4, z + 3.0), Vector3(1.9, 0.9, 1.9), Kit.M.STEEL, {"tint": BARE * 0.62, "r": 0.3, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
		k.uncard()

# 컨베이어가 앉는 구덩이. 벨트의 끝에서 옆으로 남는 너비, 깊이, 뒷벽의 앞면 z. 바닥판(두께 66) 속에 들어가는 깊이라야 밑이 막혀 있다.
# 너비는 게임이 그리는 끝 덮개의 반(19)보다 5 작다. 바닥의 앞 끝은 카메라에 따라 4px 남짓 밀리므로, 이만큼 겹쳐야 덮개 옆에 검은 틈이 서지 않는다
const WELL := Vector3(14.0, 54.0, -78.0)

# 방의 바닥을 한 번에 깐다. 배치 자료에서 바닥의 높이와 가시의 자리를 읽어, 가시마다 도랑을 파고 가시를 세운다.
# 컨베이어(conveyors)가 있으면 그 자리에 구덩이도 파 둔다. 속은 Devices.place 가 채운다.
# 앞 모서리의 쇠와 바랜 흰 칠, 도랑 양옆의 흰 빗금, 뒷벽 밑의 배수구도 함께 놓는다. 물과 기름과 바퀴 자국은 방마다 까닭이 다르므로 부르는 쪽이 칠한다.
#   back   뒷벽의 앞면 z        edge   바닥 앞 끝의 z. rig() 의 slab 에 적는 셋째 수와 같아야 한다
# o 에 적을 수 있는 것
#   top    윗면의 설정(Kit.put 의 o)이다. mat 을 넣으면 재질도 바뀐다
#   face   앞면 콘크리트의 설정
#   thick  바닥판의 두께. 기본은 66 이고, rig() 의 slab 에 적는 둘째 수와 맞춘다
#   drain  거짓이면 배수구를 놓지 않는다. 벽이 없는 야외에 쓴다
# 돌려주는 것은 바닥의 덩어리 번호다. 바닥에 납작하게 붙는 것은 k.reopen(번호) 로 열고 짓고, 장치를 놓을 때는 dev.base 에 적는다.
func ground(map: Dictionary, back: float, edge: float = 9.0, o: Dictionary = {}) -> int:
	const DEEP: float = 12.0          # 가시 도랑의 깊이
	var wide: float = (map["world_size"] as Vector2).x
	var y: float = float(map.get("ground_y", (map["world_size"] as Vector2).y - 120.0))
	var thick: float = float(o.get("thick", 66.0))
	var behind: float = back + 48.0   # 가시 도랑의 뒤 끝. 그 뒤로는 바닥이 이어진다
	var drain: float = back + 22.0 if bool(o.get("drain", true)) else back - 4.0
	var top: Dictionary = {"tint": CONC * 1.05, "b": Vector4(176.0, 0.40, 0.0, 0.0), "wear": 0.7, "r": 0.8}
	var face: Dictionary = {"tint": CONC * 0.95, "b": Vector4(232.0, 400.0, 0.9, 0.9), "wear": 0.9, "r": 1.6}
	top.merge(o.get("top", {}) as Dictionary, true)
	face.merge(o.get("face", {}) as Dictionary, true)
	var skin: int = int(top.get("mat", Kit.M.FLOOR))
	var iron: Dictionary = {"tint": STEEL, "wear": 0.6, "r": 1.1, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	# 이 바닥에 난 가시만 고른다. 다른 높이의 단에 난 것은 그 단을 짓는 쪽이 trench 로 놓는다
	var teeth: Array = (map.get("spikes", []) as Array).filter(func(e: Dictionary) -> bool: return absf(float(e.get("y", y - 6.0)) + 6.0 - y) < 1.0)
	teeth.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["x"]) < float(b["x"]))
	var pits: Array = teeth.map(func(e: Dictionary) -> Vector2: return Vector2(float(e["x"]) - float(e["w"]) * 0.5 - 8.0, float(e["x"]) + float(e["w"]) * 0.5 + 8.0))
	var wells: Array = (map.get("conveyors", []) as Array).map(func(e: Dictionary) -> Vector2: return Vector2(float(e["x1"]) - WELL.x, float(e["x2"]) + WELL.x))
	var cuts: Array = pits + wells
	cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var spans: Array = []
	var from: float = -400.0
	for e in cuts:
		spans.append(Vector2(from, (e as Vector2).x))
		from = (e as Vector2).y
	spans.append(Vector2(from, wide + 200.0))
	var mass: int = k.mass(Vector3(-400.0, y, back - 4.0), Vector3(wide + 200.0, y + thick, edge), {"sides": "t", "look": "floor", "hollow": true})
	for e in spans:
		var s: Vector2 = e
		k.block(Vector3(s.x, y, drain), Vector3(s.y, y + 6.0, edge - 3.0), skin, top)
		k.block(Vector3(s.x, y + 5.0, back), Vector3(s.y, y + thick, edge - 2.0), Kit.M.CONCRETE, face)
		# 바닥 끝에 박은 쇠 모서리
		k.block(Vector3(s.x, y + 0.6, edge - 4.0), Vector3(s.y, y + 13.0, edge), Kit.M.PAINT, iron)
	for e in pits:
		var s: Vector2 = e
		k.block(Vector3(s.x, y, drain), Vector3(s.y, y + 6.0, behind), skin, top)
		k.block(Vector3(s.x, y + DEEP + 2.0, back), Vector3(s.y, y + thick, edge - 2.0), Kit.M.CONCRETE, face)
		k.block(Vector3(s.x, y + DEEP + 0.6, edge - 4.0), Vector3(s.y, y + DEEP + 9.0, edge), Kit.M.PAINT, iron)
	for e in wells:
		var s: Vector2 = e
		k.block(Vector3(s.x, y, drain), Vector3(s.y, y + 6.0, WELL.z - 4.0), skin, top)
		k.block(Vector3(s.x, y + WELL.y + 2.0, back), Vector3(s.y, y + thick, edge - 2.0), Kit.M.CONCRETE, face)
		k.block(Vector3(s.x, y + WELL.y + 0.6, edge - 4.0), Vector3(s.y, y + WELL.y + 9.0, edge), Kit.M.PAINT, iron)
	if bool(o.get("drain", true)):
		# 배수구. 물때로 검어서 바닥 저쪽 끝에 밝은 줄이 서지 않는다
		k.block(Vector3(-400.0, y, back - 4.0), Vector3(wide + 200.0, y + 6.0, drain), Kit.M.FLOOR, {"tint": CONC * 0.36, "b": Vector4(176.0, 0.40, 0.0, 0.0), "wear": 0.7, "r": 0.8})
	# 앞 모서리의 바랜 흰 칠. 한 번에 칠한 것이 아니라 토막마다 닳은 모양이 다르다. 가시 도랑과 구덩이에는 칠하지 않는다
	for i in spans.size():
		var s: Vector2 = spans[i]
		var x: float = s.x + 4.5 if i > 0 else -60.0
		var end: float = s.y - 4.5 if i < cuts.size() else wide + 60.0
		var n: int = 0
		while x < end - 1.0:
			var to: float = minf(x + [212.0, 268.0, 178.0, 244.0, 231.0][n % 5], end)
			if end - to < 70.0:
				to = end
			lip(x, to, y, 3.0, edge + 0.6, 0.14)
			x = to + 0.7
			n += 1
	k.close()
	# 가시의 x 는 판정이 정한 폭에서 게임의 예전 그림과 같은 셈으로 나온다. 끝의 높이는 판정의 윗끝이다
	for i in pits.size():
		var mid: float = float(teeth[i]["x"])
		var half: float = float(teeth[i]["w"]) * 0.5
		var first: float = mid - floorf(half) + 18.0
		var xs: Array = []
		for j in int((mid + half - 12.0 - (first - 6.0)) / 24.0) + 1:
			xs.append(first + 24.0 * float(j))
		trench((pits[i] as Vector2).x, (pits[i] as Vector2).y, y, DEEP, behind, edge, y - 30.0, xs, mass)
	# 가시 도랑이 가까워지는 자리에만 칠한 흰 빗금. 노랑은 움직이는 것의 색이라 바닥에는 쓰지 않는다
	for e in pits:
		for x in [(e as Vector2).x - 47.0, (e as Vector2).y + 47.0]:
			if float(x) > -60.0 and float(x) < wide + 60.0:
				k.mark(Kit.K.HAZARD, Vector3(float(x), y + 24.0, edge - 2.0), Vector2(46.0, 7.0), Kit.F.WALL, Color(0.34, 0.33, 0.30), 0.60, Vector4(15.0, 1.0, 0.0, 0.0))
	return mass

# 바닥 밑 통로의 등을 받침 사이마다 많아야 하나씩 놓는다. 환한 등, 약한 등, 꺼진 등, 등이 없는 칸이 섞인다. [x, 세기] 의 목록을 돌려준다.
# 배치 자료에서 뽑은 수로 고르므로 같은 방은 언제나 같고 방마다 다르다(정답 그림은 방을 다른 이름으로 굽기 때문에 방 이름을 쓰지 않는다).
# 마음에 들지 않으면 again 에 다른 수를 적는다. 어두운 칸은 둘까지만, 환한 칸도 둘까지만 이어진다.
static func under_lamps(map: Dictionary, again: int = 0) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str([map.get("world_size"), map.get("goal_pos"), map.get("platforms"), again]))
	var out: Array = []
	var lit: int = 0      # 0 보다 크면 환한 칸이, 작으면 어두운 칸이 이어진 수
	for i in int(ceilf(((map["world_size"] as Vector2).x + 480.0) / 440.0)) + 1:
		var x: float = snappedf(-60.0 + 440.0 * float(i) + rng.randf_range(74.0, 366.0), 1.0)
		var r: float = rng.randf()
		if (r < 0.44 and lit < 2) or lit <= -2:
			out.append([x, snappedf(rng.randf_range(30.0, 52.0), 1.0)])
			lit = maxi(lit, 0) + 1
			continue
		lit = mini(lit, 0) - 1
		if r < 0.70:
			out.append([x, snappedf(rng.randf_range(7.0, 17.0), 1.0)])
		elif r < 0.86:
			out.append([x, 0.0])
	return out

# 바닥 아래를 한 번에 짓는다. 앞으로 내민 바닥판을 콘크리트 받침이 떠받치고, 그 밑으로 급수관과 전선관이 방의 이 끝에서 저 끝까지 지난다.
# 관은 벽에 박은 쇠 팔이 같은 간격으로 받친다. 등은 바닥판 밑에 띄엄띄엄 달려 있고, 등과 등 사이는 고인 약한 빛이 비춘다.
# 그 빛이 없으면 관이 등 밑에서만 보여서 가다가 끊긴 토막으로 읽힌다.
#   lamp    등의 빛 묶음. 다른 등과 섞이지 않게 아래만 비추는 것을 하나 준다
#   fill    고인 빛의 묶음. 화면에 나오지 않는 빛이므로 setting() 의 fog_lights 에는 넣지 않는다
# o 에 적을 수 있는 것
#   thick   바닥판의 두께. ground 에 준 것과 같아야 한다
#   wall    뒷벽의 설정(Kit.put 의 o)이다. mat 을 넣으면 재질도 바뀐다
#   lamps   등의 목록. 하나는 x 이거나 [x, 세기] 이거나 [x, 세기, 색] 이다. 세기는 적지 않으면 40 이고 0 은 꺼진 등이다. 빈 목록이면 등이 없다
#           적지 않으면 under_lamps 가 방마다 다르게, 간격과 밝기가 고르지 않게 놓는다
#   valves  밸브를 달 x 의 목록
#   pipes   거짓이면 관을 놓지 않는다. 흙이나 돌뿐인 야외에 쓴다
func under(map: Dictionary, lamp: int, fill: int, o: Dictionary = {}) -> void:
	const BAY: float = 440.0          # 받침과 등의 간격
	const STEP: float = 146.67        # 관을 받치는 쇠 팔의 간격
	const WALL: float = -34.0         # 뒷벽의 앞면 z
	var wide: float = (map["world_size"] as Vector2).x
	var ground_y: float = float(map.get("ground_y", (map["world_size"] as Vector2).y - 120.0))
	var foot: float = ground_y + float(o.get("thick", 66.0))
	var deep: float = ground_y + 500.0
	var was: String = k.zone
	k.zone = "low"
	var back: Dictionary = {"tint": CONC * 0.8, "b": Vector4(146.0, 96.0, 1.0, 1.0), "wear": 0.5}
	back.merge(o.get("wall", {}) as Dictionary, true)
	var lamps: Array = o["lamps"] if o.has("lamps") else under_lamps(map)
	k.block(Vector3(-400.0, foot - 6.0, -80.0), Vector3(wide + 200.0, deep, WALL), int(back.get("mat", Kit.M.CONCRETE)), back)
	for i in int(ceilf((wide + 480.0) / BAY)) + 1:
		var x: float = -60.0 + BAY * float(i)
		var c: Dictionary = {"tint": CONC * 0.9, "b": Vector4(1000.0, 400.0, 0.4, 0.6), "wear": 0.9, "r": 1.6}
		k.mass(Vector3(x - 15.0, foot, WALL), Vector3(x + 15.0, foot + 18.0, -2.0), {"sides": "lr"})
		k.block(Vector3(x - 15.0, foot, WALL), Vector3(x + 15.0, foot + 18.0, -2.0), Kit.M.CONCRETE, c)
		k.close()
		# 받침 밑의 기둥. 벽에서 조금 나와 짐을 땅으로 내린다. 관은 이 기둥 앞을 지난다
		k.mass(Vector3(x - 15.0, foot + 18.0, WALL), Vector3(x + 15.0, deep, -31.0), {"sides": "lr"})
		k.block(Vector3(x - 15.0, foot + 18.0, WALL), Vector3(x + 15.0, deep, -31.0), Kit.M.CONCRETE, c)
		k.close()
		k.mark(Kit.K.RUN, Vector3(x, foot + 64.0, -31.0), Vector2(13.0, 44.0), Kit.F.WALL, Color(0.075, 0.068, 0.058), 0.8, Vector4(6.0, 0.4, 0.0, 0.0))
		for e in lamps:
			var one: Array = e if e is Array else [e]
			var at: float = float(one[0])
			if at >= x and at < x + BAY:
				tube(Vector3(at, foot + 4.6, -8.0), 17.0, float(one[1]) if one.size() > 1 else 40.0, lamp, one[2] if one.size() > 2 else Color(1.0, 0.90, 0.74))
	if bool(o.get("pipes", true)):
		# 굵은 급수관 하나와 가는 전선관 둘. 방의 끝에서 끝까지 한 번에 놓아 끊긴 데가 없다
		var y: float = foot + 64.0
		pipe(Vector3(-400.0, y, -17.0), Vector3(wide + 200.0, y, -17.0), 8.0, Color(0.190, 0.190, 0.178), STEP, 0.45)
		for d in [22.0, 29.0]:
			k.bar(Kit.S.CYL, Vector3(-400.0, y + float(d), -21.0), Vector3(wide + 200.0, y + float(d), -21.0), 2.4, 2.4, Kit.M.GALV, {"tint": ZINC * 0.7, "r": 0.2, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
		for i in int(ceilf((wide + 480.0) / STEP)) + 1:
			var x: float = -60.0 + 73.3 + STEP * float(i)
			saddle(Vector3(x, y, -17.0), 8.0, WALL)
			plate(Vector3(x - 1.6, y + 16.0, -24.0), Vector3(x + 1.6, y + 33.0, -17.6), STEEL * 0.8, 0.5)
		for x in o.get("valves", []):
			valve(Vector3(float(x), y, -17.0), 8.0)
	# 고인 빛. 등처럼 관보다 높은 데 두어야 관의 그림자가 등이 지운 것과 같은 쪽, 곧 관의 아래에 진다.
	# 벽에 가까운 긴 등 하나로 두면 표본이 먼 데로 흩어져 반점이 남으므로 잘라 잇는다
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * float(i), foot + 18.0, 64.0), Vector3(146.7, 0.0, 0.0), Vector3(0.0, 9.4, 3.5), Vector3(0.0, 0.35, -0.94), Color(0.94, 0.97, 1.0), 0.40, 46.0, 64.0, fill)
	k.zone = was
