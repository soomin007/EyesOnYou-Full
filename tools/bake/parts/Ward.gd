extends "res://tools/bake/parts/Cool.gd"

# 막 2 격리 병동의 부품. 사람이 누워 지내던 곳이라 기계실과 달리 벽이 매끈하고 희다. 아래는 유약 바른 타일이고 그 위는 회칠이다.
#     const WardParts: GDScript = preload("res://tools/bake/parts/Ward.gd")
#     var w: RefCounted = WardParts.new(kit)      # Cool.gd 의 함수도 그대로 쓸 수 있다
#
# 치수의 근거: 유리관 침상은 한 사람이 눕는 고압 산소 치료통을 본떴다. 속지름 85 cm, 길이 2.7 m 안팎이고 두 끝의 쇠 모자를 긴 봉이 당겨 문다.
# 격리 병실은 문이 넓고(1.4 m), 복도 쪽으로 관찰창이 나 있고, 방마다 배기 덕트가 따로 있어 옆방의 공기와 섞이지 않는다. 커튼 레일은 바닥에서 2.1 m 다.
# 유리는 비치게 구울 수 없다. 유리관은 위아래의 어두운 테와 그 안쪽의 가는 빛 한 줄로 그린다. 뒤가 밝아야 유리로 보인다.

const TILES: Color = Color(0.372, 0.424, 0.396)       # 흰 유약 타일
const LIME: Color = Color(0.318, 0.356, 0.334)        # 타일 위의 회칠
const BAND: Color = Color(0.048, 0.094, 0.076)        # 타일 맨 윗줄의 짙은 녹색 띠
const LEAF: Color = Color(0.205, 0.250, 0.226)        # 병실 문짝
const TRIM: Color = Color(0.070, 0.090, 0.082)        # 문틀과 창틀
const ENAMEL: Color = Color(0.330, 0.352, 0.336)      # 흰 법랑을 입힌 쇠
const LINEN: Color = Color(0.450, 0.474, 0.448)       # 홑청
const PAPER: Color = Color(0.700, 0.715, 0.640)       # 봉인 띠

# ── 벽 ────────────────────────────────────────────────────

# 네모 하나에서 구멍들을 뺀 나머지를 작은 네모로 나눈다.
func _cells(x0: float, x1: float, y0: float, y1: float, gaps: Array) -> Array[Rect2]:
	var xs: Array[float] = [x0, x1]
	for e in gaps:
		var g: Rect2 = e
		for q in [g.position.x, g.end.x]:
			if float(q) > x0 and float(q) < x1 and not xs.has(float(q)):
				xs.append(float(q))
	xs.sort()
	var out: Array[Rect2] = []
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
				out.append(Rect2(xs[i], y, xs[i + 1] - xs[i], minf(g.position.y, y1) - y))
			y = maxf(y, g.end.y)
		if y1 > y + 0.01:
			out.append(Rect2(xs[i], y, xs[i + 1] - xs[i], y1 - y))
	return out

func glazed(tone: float = 1.0, dirt: float = 0.16) -> Dictionary:
	return {"tint": TILES * tone, "b": Vector4(16.0, 16.0, dirt, -1.0), "seed": 61, "wear": 0.0, "r": 0.0, "takes": true}

func limed(tone: float = 1.0, drip: float = 0.18) -> Dictionary:
	return {"tint": LIME * tone, "b": Vector4(drip, 0.74, 0.0, 0.0), "seed": 62, "r": 0.0, "takes": true}

# 병동의 벽 한 면. dado 아래는 타일이고 위는 회칠이며, 둘 사이를 짙은 띠 한 줄이 지난다. gaps 는 창과 문을 낼 네모들, z 는 벽의 앞면이다.
# 돌려주는 것은 덩어리의 번호다. 구멍의 옆벽은 창을 다는 opening 이 굽는다.
func clad(x0: float, x1: float, up: float, foot: float, z: float, dado: float, gaps: Array, thick: float = 20.0) -> int:
	var out: int = _open(Vector3(x0, up, z - thick), Vector3(x1, foot, z), {"sides": "", "hollow": true})
	for c in _cells(x0, x1, up, dado, gaps):
		k.block(Vector3(c.position.x, c.position.y, z - thick), Vector3(c.end.x, c.end.y, z), Kit.M.PLAIN, limed())
	for c in _cells(x0, x1, dado, foot, gaps):
		k.block(Vector3(c.position.x, c.position.y, z - thick), Vector3(c.end.x, c.end.y, z), Kit.M.TILE, glazed())
	for c in _cells(x0, x1, dado - 1.0, dado + 5.0, gaps):
		k.block(Vector3(c.position.x, c.position.y, z - 1.0), Vector3(c.end.x, c.end.y, z + 1.2), Kit.M.PLAIN, {"tint": BAND, "b": Vector4(0.0, 0.0, 0.0, 1.0), "r": 0.3, "takes": false})
	for c in _cells(x0, x1, foot - 13.0, foot - 5.0, gaps):      # 걸레받이. 바닥의 비닐이 벽을 타고 올라온 것이다
		k.block(Vector3(c.position.x, foot - 9.0, z - 1.0), Vector3(c.end.x, foot + 1.0, z + 1.0), Kit.M.PLAIN, {"tint": Color(0.074, 0.092, 0.084), "r": 0.4, "takes": false})
	_shut()
	return out

# 벽에 낸 창 하나. 벽의 두께와 창틀을 짓는다. of 는 벽의 덩어리 번호, r 은 구멍, posts 는 세로 살의 x 들이다.
func opening(of: int, r: Rect2, z: float, posts: Array, thick: float = 20.0) -> void:
	k.face(of, "r", Vector3(r.position.x - 6.0, r.position.y, z - thick), Vector3(r.position.x, r.end.y, z))
	k.face(of, "l", Vector3(r.end.x, r.position.y, z - thick), Vector3(r.end.x + 6.0, r.end.y, z))
	sash(r.position.x, r.end.x, r.position.y, r.end.y, z - 2.0, posts, [], {"tint": TRIM, "wide": 6.0, "deep": 5.0})

# 위층의 창. 벽에 뚫은 구멍 속에 창틀과 유리가 들어앉아 있다. of 는 벽의 덩어리 번호, r 은 구멍이다.
# look: "open"(커튼을 걷었다), "shut"(커튼을 쳤다), "plate"(안쪽에서 철판으로 막고 볼트를 죄었다)
func high_window(of: int, r: Rect2, z: float, look: String, thick: float = 20.0) -> void:
	var a: Vector2 = r.position
	var b: Vector2 = r.end
	k.face(of, "r", Vector3(a.x - 6.0, a.y, z - thick), Vector3(a.x, b.y, z))
	k.face(of, "l", Vector3(b.x, a.y, z - thick), Vector3(b.x + 6.0, b.y, z))
	k.face(of, "b", Vector3(a.x, a.y - 6.0, z - thick), Vector3(b.x, a.y, z))
	k.solid(Vector3(a.x - 5.0, b.y - 1.0, z - thick), Vector3(b.x + 5.0, b.y + 4.0, z + 5.0), Kit.M.PLAIN, {"tint": TRIM, "r": 0.8, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 0.7)}, {"sides": "t"})
	k.card(z - thick + 6.0)
	var mid: float = (a.x + b.x) * 0.5
	if look == "plate":
		k.block(Vector3(a.x + 1.0, a.y + 1.0, z - thick), Vector3(b.x - 1.0, b.y - 1.0, z - thick + 4.0), Kit.M.PAINT, {"tint": TRIM * 1.5, "wear": 0.22, "r": 0.8, "takes": true})
		p.bolted(Vector3(mid, (a.y + b.y) * 0.5, z - thick + 4.6), Vector2(b.x - a.x - 10.0, b.y - a.y - 10.0) * 0.5, 0.8, TRIM * 1.5, Vector2(20.0, 23.0))
	else:
		k.block(Vector3(a.x, a.y, z - thick - 1.0), Vector3(b.x, b.y, z - thick), Kit.M.PLAIN, {"tint": Color(0.012, 0.015, 0.014), "takes": false})
		for s in [-1.0, 1.0]:
			var edge: float = a.x + 3.0 if float(s) < 0.0 else b.x - 3.0
			var to: float = mid + 1.0 * float(s) if look == "shut" else edge - 15.0 * float(s)
			k.put(Kit.S.WAVE, Vector3((edge + to) * 0.5, (a.y + b.y) * 0.5, z - thick + 1.6), Vector3(absf(to - edge) * 0.5, (b.y - a.y) * 0.5 - 1.0, 1.8), Kit.M.PLAIN, {"tint": LINEN * 0.34, "a": Vector4(7.4 if look == "shut" else 4.6, 0.9, 0.0, 0.0), "takes": false})
		for e in [[a.x, a.x + 4.0], [b.x - 4.0, b.x], [mid - 2.0, mid + 2.0]]:
			p.plate(Vector3(float(e[0]), a.y, z - thick + 3.0), Vector3(float(e[1]), b.y, z - thick + 8.0), TRIM * 1.3, 0.1)
		for e in [[a.y, a.y + 4.0], [b.y - 5.0, b.y - 1.0], [a.y + (b.y - a.y) * 0.36, a.y + (b.y - a.y) * 0.36 + 3.0]]:
			p.plate(Vector3(a.x, float(e[0]), z - thick + 3.0), Vector3(b.x, float(e[1]), z - thick + 8.0), TRIM * 1.3, 0.1)
	k.uncard()

# 창 너머의 방. 뒷벽과 옆벽과 바닥을 세우고, 보이지 않는 천장으로 빛을 가둔다. front 는 벽의 뒷면, back 은 뒷벽의 z 다.
# o: rear(false 면 뒷벽을 짓지 않는다), tone(벽의 밝기), floor(복도 바닥의 덩어리 번호), tall(방의 높이 186), holes(왼쪽 옆벽에 낼 구멍 Rect2(z, y, 깊이, 높이))
func cell(x0: float, x1: float, foot: float, front: float, back: float, o: Dictionary = {}) -> void:
	var tall: float = float(o.get("tall", 186.0))
	var wall: Dictionary = limed(float(o.get("tone", 0.9)), 0.1)
	var up: float = foot - tall
	if bool(o.get("rear", true)):
		k.block(Vector3(x0 - 10.0, up, back - 6.0), Vector3(x1 + 10.0, foot + 2.0, back), Kit.M.PLAIN, wall)
	if o.has("holes"):
		var h: Rect2 = o["holes"]
		_open(Vector3(x0 - 8.0, up, back), Vector3(x0, foot, front), {"sides": "r", "hollow": true})
		for c in _cells(back, front, up, foot, [h]):
			k.block(Vector3(x0 - 8.0, c.position.y, c.position.x), Vector3(x0, c.end.y, c.end.x), Kit.M.PLAIN, wall)
		_shut()
	else:
		k.solid(Vector3(x0 - 8.0, up, back), Vector3(x0, foot, front), Kit.M.PLAIN, wall, {"sides": "r"})
	k.solid(Vector3(x1, up, back), Vector3(x1 + 8.0, foot, front), Kit.M.PLAIN, wall, {"sides": "l"})
	k.unseen()
	k.block(Vector3(x0 - 8.0, up - 8.0, back - 6.0), Vector3(x1 + 8.0, up, front), Kit.M.PLAIN, wall)
	k.unfold()
	k.solid(Vector3(x0, foot, back), Vector3(x1, foot + 10.0, front + 1.0), Kit.M.TILE, vinyl(), {"sides": "t", "look": "floor", "with": int(o.get("floor", -1))})

# 왁스를 먹인 비닐 바닥. 두 걸음마다 이음매가 있고 창의 빛이 비친다.
func vinyl(tone: float = 1.0) -> Dictionary:
	return {"tint": Color(0.128, 0.152, 0.140) * tone, "b": Vector4(78.0, 78.0, 0.24, -1.0), "seed": 63, "wear": 0.0, "r": 0.0, "takes": true}

# 벽을 따라가는 손잡이. 두 끝은 벽으로 굽어 들어간다.
func handrail(x0: float, x1: float, y: float, z: float) -> void:
	k.card(z + 3.0)
	rod(Vector3(x0, y, z + 5.0), Vector3(x1, y, z + 5.0), 1.5, Color(0.060, 0.074, 0.067), Kit.M.PAINT, {"wear": 0.1})
	var x: float = x0 + 5.0
	while x < x1:
		rod(Vector3(x, y + 0.6, z), Vector3(x, y + 0.6, z + 5.0), 0.9, Color(0.050, 0.060, 0.056))
		x += 41.0
	k.uncard()

# ── 병실의 문 ──────────────────────────────────────────────

# 병실 문. 넓은 문짝에 좁고 긴 유리가 나 있다. x 는 문의 가운데, foot 은 바닥, z 는 벽의 앞면이다.
# o: seals(봉인 띠의 수), plate(명판이 있는가. 거짓이면 떼어 낸 자국만 남는다), lit(머리 위 알림등의 세기), flip(손잡이를 왼쪽에 단다), group
func door(x: float, foot: float, z: float, o: Dictionary = {}) -> void:
	const W: float = 24.0
	const H: float = 86.0
	var s: float = -1.0 if bool(o.get("flip", false)) else 1.0
	var d: RandomNumberGenerator = dice(Vector3(x, foot, 7.0))
	k.card(z + 3.0)
	for q in [-1.0, 1.0]:
		var at: float = x + (W + 2.8) * float(q)
		p.plate(Vector3(at - 2.8, foot - H - 5.6, z - 1.0), Vector3(at + 2.8, foot, z + 4.6), TRIM, 0.12)
	p.plate(Vector3(x - W - 5.6, foot - H - 5.6, z - 1.0), Vector3(x + W + 5.6, foot - H, z + 4.6), TRIM, 0.12)
	k.block(Vector3(x - W, foot - H, z - 1.0), Vector3(x + W, foot - 1.2, z + 1.8), Kit.M.PAINT, {"tint": LEAF * d.randf_range(0.94, 1.04), "wear": 0.06, "r": 0.5, "takes": true})
	# 세로로 긴 유리
	var gx: float = x + 9.0 * s
	k.block(Vector3(gx - 5.4, foot - 75.0, z + 1.4), Vector3(gx + 5.4, foot - 36.0, z + 2.6), Kit.M.PLAIN, {"tint": TRIM * 0.8, "takes": false, "r": 0.4})
	k.block(Vector3(gx - 3.8, foot - 73.4, z + 1.6), Vector3(gx + 3.8, foot - 37.6, z + 2.8), Kit.M.PANE, {"tint": Color(0.02, 0.02, 0.02), "b": Vector4(0.0, 0.0, 0.25, 1.0), "r": 0.1})
	# 아래의 발판과 세로 손잡이
	k.block(Vector3(x - W + 2.0, foot - 15.0, z + 1.6), Vector3(x + W - 2.0, foot - 3.0, z + 2.4), Kit.M.STEEL, {"tint": Color(0.150, 0.162, 0.155), "r": 0.2})
	rod(Vector3(x + (W - 5.0) * s, foot - 52.0, z + 6.0), Vector3(x + (W - 5.0) * s, foot - 32.0, z + 6.0), 1.1, Color(0.24, 0.26, 0.25), Kit.M.STEEL)
	# 머리 위의 알림등. 문 안에서 부르면 켜진다
	var on: float = float(o.get("lit", 0.0))
	p.plate(Vector3(x - 5.0, foot - H - 20.0, z), Vector3(x + 5.0, foot - H - 11.0, z + 2.4), TRIM, 0.1)
	globe(Vector3(x, foot - H - 15.5, z + 2.6), 3.0, on > 0.0, {"glass": TUBE, "shine": 2.6})
	if on > 0.0:
		k.ball_light(Vector3(x, foot - H - 15.5, z + 7.0), 3.0, WHITE, on, int(o.get("group", 1)))
	# 문 옆의 명판
	var px: float = x + (W + 19.0) * s
	var py: float = foot - 58.0
	if bool(o.get("plate", true)):
		k.block(Vector3(px - 9.6, py - 5.4, z - 0.5), Vector3(px + 9.6, py + 5.4, z + 1.2), Kit.M.PLAIN, {"tint": TRIM, "takes": false, "r": 0.4})
		k.block(Vector3(px - 8.4, py - 4.2, z + 0.6), Vector3(px + 8.4, py + 4.2, z + 1.5), Kit.M.PLAIN, {"tint": LINEN * 1.05, "takes": false, "r": 0.2})
	else:      # 떼어 낸 자리만 타일이 바래지 않았고 나사 구멍 둘이 남았다
		k.block(Vector3(px - 9.6, py - 5.4, z - 0.5), Vector3(px + 9.6, py + 5.4, z + 0.12), Kit.M.PLAIN, {"tint": TILES * 1.24, "takes": false, "r": 0.0})
		for q in [-1.0, 1.0]:
			disc(Vector3(px + 7.0 * float(q), py, z + 0.2), 0.95, 0.2, Kit.M.PLAIN, HOLE)
	# 봉인 띠. 문짝을 가로질러 양쪽 문틀에 붙인 긴 종이띠다. 문을 열려면 찢어야 한다
	var count: int = int(o.get("seals", 0))
	for i in count:
		var up: float = lerpf(66.0, 26.0, (float(i) + 0.5) / float(count))
		var at := Vector3(x + d.randf_range(-1.5, 1.5), foot - up + d.randf_range(-2.0, 2.0), z + 5.0)
		k.put(Kit.S.BOX, at, Vector3(33.0, 2.5, 0.2), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, d.randf_range(-3.6, 3.6)), "tint": PAPER * d.randf_range(0.90, 1.0), "takes": false, "r": 0.1, "b": Vector4(0.0, 0.8, 0.0, 0.0)})
	k.uncard()

# ── 침상 ──────────────────────────────────────────────────

# 유리관 하나. 두 끝의 두꺼운 쇠 모자를 위아래의 긴 봉이 당겨 문다. 속에는 얇은 매트와 베개만 있다. y 와 z 는 관의 가운데 줄이다. 그림의 깊이는 부르는 쪽이 card 로 정한다.
# o: shine(유리에 맺힌 빛의 밝기 0.05), open(오른쪽 모자를 떼어 냈다), pad(매트를 놓는가), dim(쇠의 밝기)
func glass_tube(x0: float, x1: float, y: float, z: float, r: float, o: Dictionary = {}) -> void:
	var tone: float = float(o.get("dim", 1.0))
	var iron: Color = ENAMEL * 0.62 * tone
	var caps: Array = [[x0, 1.0]] if bool(o.get("open", false)) else [[x0, 1.0], [x1, -1.0]]
	for e in caps:
		var x: float = float(e[0])
		var s: float = float(e[1])
		rod(Vector3(x, y, z), Vector3(x + 8.0 * s, y, z), r + 2.4, iron, Kit.M.PAINT, {"wear": 0.05, "r": 1.6})
		rod(Vector3(x - 3.0 * s, y, z), Vector3(x + 1.0 * s, y, z), r * 0.80, iron * 0.86, Kit.M.PAINT, {"wear": 0.05, "r": 1.4})
	if bool(o.get("ends", true)):      # 모자의 둥근 바깥 면과 안쪽 면. 비스듬히 볼 때만 보이므로 앞뒤로 선 면에 따로 담는다
		for e in caps:
			var s: float = float(e[1])
			for q in [[float(e[0]), -s], [float(e[0]) + 8.0 * s, s]]:
				k.fold(Vector2(float(q[0]), z + r + 2.4), Vector2(float(q[0]), z - r - 2.4), y - r - 2.4, y + r + 2.4, NAN, float(q[1]))
				rod(Vector3(float(q[0]) - 0.5 * float(q[1]), y, z), Vector3(float(q[0]), y, z), r + 2.4, iron * 0.9, Kit.M.PAINT, {"wear": 0.05, "r": 0.3})
				k.unfold()
	if bool(o.get("open", false)):      # 열린 끝에는 테만 남아 있다
		k.put(Kit.S.TUBE, Vector3(x1 - 2.0, y, z), Vector3(r + 2.4, 2.0, r + 2.4), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": iron, "wear": 0.08, "a": Vector4(2.6, 0.0, 0.0, 0.0)})
	for a in [-90.0, 90.0]:      # 두 모자를 당기는 봉. 위아래의 둘이 유리의 테가 된다
		var u: float = deg_to_rad(float(a))
		rod(Vector3(x0 + 2.0, y + sin(u) * (r + 0.8), z + cos(u) * (r + 0.8)), Vector3(x1 - 2.0, y + sin(u) * (r + 0.8), z + cos(u) * (r + 0.8)), 0.75, TRIM * tone, Kit.M.PAINT, {"wear": 0.0})
	var keep: int = k.kind
	k.kind = Kit.LENS
	for e in [[-60.0, 1.0, 0.11, 0.90], [-40.0, 0.40, 0.13, 0.46]]:      # 유리에 길게 맺힌 빛
		var u: float = deg_to_rad(float(e[0]))
		var c := Vector3(0.0, y + sin(u) * r, z + cos(u) * r)
		k.bar(Kit.S.CYL, c + Vector3(lerpf(x0, x1, float(e[2])), 0.0, 0.0), c + Vector3(lerpf(x0, x1, float(e[3])), 0.0, 0.0), 0.55, 0.55, Kit.M.GLOW, {"tint": TUBE, "b": Vector4(float(o.get("shine", 0.05)) * float(e[1]), 0.0, 0.0, 0.0)})
	k.kind = keep
	if bool(o.get("pad", true)):
		k.block(Vector3(x0 + 8.0, y + r * 0.42, z - r * 0.62), Vector3(x1 - 8.0, y + r * 0.42 + 3.6, z + r * 0.62), Kit.M.PLAIN, {"tint": LINEN, "r": 1.4, "takes": false})
		k.block(Vector3(x0 + 11.0, y + r * 0.42 - 3.6, z - r * 0.46), Vector3(x0 + 24.0, y + r * 0.42 + 0.4, z + r * 0.46), Kit.M.PLAIN, {"tint": LINEN * 1.06, "r": 1.7, "takes": false})

# 병실에 놓인 유리관 침상. 바퀴 달린 낮은 함이 관을 받친다. 받침을 다리로만 세우면 긴 의자처럼 보인다. x0 은 머리 쪽 끝, z 는 가운데다. 길이는 92 다.
func tube_bed(x0: float, foot: float, z: float, o: Dictionary = {}) -> void:
	const R: float = 15.0
	const LONG: float = 92.0
	var y: float = foot - 21.0 - R
	k.card(z + R * 0.5)
	k.block(Vector3(x0 + 12.0, foot - 19.0, z - 11.0), Vector3(x0 + LONG - 12.0, foot - 6.0, z + 11.0), Kit.M.PAINT, {"tint": ENAMEL * 0.44, "wear": 0.05, "r": 1.4, "takes": false})
	for x in [x0 + 17.0, x0 + LONG - 17.0]:
		for q in [-8.0, 8.0]:
			disc(Vector3(float(x), foot - 3.0, z + float(q)), 3.0, 1.2, Kit.M.RUBBER, {"tint": Parts.BLACK})
	for x in [x0 + 18.0, x0 + LONG - 18.0]:      # 관을 받치는 안장
		k.block(Vector3(float(x) - 3.0, foot - 25.0, z - 10.0), Vector3(float(x) + 3.0, foot - 18.0, z + 10.0), Kit.M.PAINT, {"tint": ENAMEL * 0.36, "wear": 0.05, "r": 0.8, "takes": false})
	glass_tube(x0, x0 + LONG, y, z, R, o)
	k.uncard()

# 옮기다 만 유리관. 바퀴 달린 틀의 네 기둥이 납작한 송풍 상자를 이고 있고 그 윗면을 밟는다. 관은 틀 속에 있다. y 는 밟는 윗면, foot 은 바닥이다.
func pod(x0: float, x1: float, y: float, foot: float, o: Dictionary = {}) -> void:
	const Z0: float = -58.0
	const Z1: float = 6.4
	var was: int = k._p.size()
	_deck(x0, x1, y, Z0, Z1, {"solid": true})
	k.block(Vector3(x0 + 9.0, y + 6.0, Z0 + 5.0), Vector3(x1 - 9.0, y + 12.0, Z1 - 7.0), Kit.M.PAINT, {"tint": ENAMEL * 0.40, "wear": 0.1, "r": 1.2})
	for z in [Z0 + 7.0, Z1 - 9.0]:
		for x in [x0 + 9.0, x1 - 9.0]:
			post(float(x), y + 6.0, foot - 6.0, float(z), 1.7, DEEP * 1.3)
			disc(Vector3(float(x), foot - 3.4, float(z)), 3.4, 1.5, Kit.M.RUBBER, {"tint": Parts.BLACK})
		bar(Vector3(x0 + 7.0, foot - 10.6, float(z)), Vector3(x1 - 7.0, foot - 10.6, float(z)), 1.9, 1.5, DEEP * 1.3)
	for x in [x0 + 9.0, x1 - 9.0]:
		rod(Vector3(float(x), foot - 10.6, Z0 + 7.0), Vector3(float(x), foot - 10.6, Z1 - 9.0), 1.2, DEEP * 1.2)
	settle(was)
	k.card((Z0 + Z1) * 0.5 + 6.0)
	glass_tube(x0 + 16.0, x1 - 16.0, foot - 28.4, (Z0 + Z1) * 0.5, 14.6, o)
	k.uncard()

# 병실의 쇠침대. 발치와 머리맡의 둥근 테가 있고, 매트리스는 반으로 접혀 머리맡에 놓여 있다. x0 이 머리맡이다. flip 이면 뒤집는다.
# o: made(접지 않고 깔아 두었다), flip, tone
func iron_bed(x0: float, foot: float, z: float, o: Dictionary = {}) -> void:
	const LONG: float = 66.0
	const DEEP_: float = 14.0
	var tone: float = float(o.get("tone", 1.0))
	var iron: Color = ENAMEL * 0.8 * tone
	var s: float = -1.0 if bool(o.get("flip", false)) else 1.0
	var a: float = x0 if s > 0.0 else x0 + LONG
	k.card(z + DEEP_ * 0.6)
	for e in [[a, 35.0], [a + LONG * s, 25.0]]:
		var x: float = float(e[0])
		var h: float = float(e[1])
		for q in [-1.0, 1.0]:
			post(x, foot - h + 3.0, foot - 2.6, z + DEEP_ * float(q), 1.1, iron, Kit.M.PAINT, {"wear": 0.1})
			disc(Vector3(x, foot - 1.9, z + DEEP_ * float(q)), 1.9, 0.9, Kit.M.RUBBER, {"tint": Parts.BLACK})
		for y in [foot - h + 1.6, foot - h * 0.62]:
			rod(Vector3(x, float(y), z - DEEP_), Vector3(x, float(y), z + DEEP_), 1.1, iron, Kit.M.PAINT, {"wear": 0.1})
	for q in [-1.0, 1.0]:
		bar(Vector3(x0, foot - 14.4, z + DEEP_ * 0.94 * float(q)), Vector3(x0 + LONG, foot - 14.4, z + DEEP_ * 0.94 * float(q)), 1.5, 0.8, iron * 0.8, Kit.M.PAINT, {"wear": 0.1})
	k.put(Kit.S.GRATE, Vector3(x0 + LONG * 0.5, foot - 15.0, z), Vector3(LONG * 0.5 - 1.0, 0.7, DEEP_ - 1.0), Kit.M.PAINT, {"tint": iron * 0.5, "a": Vector4(3.4, 0.5, 6.0, 0.4)})
	if bool(o.get("made", false)):
		k.block(Vector3(x0 + 2.0, foot - 22.0, z - DEEP_ + 1.0), Vector3(x0 + LONG - 2.0, foot - 15.4, z + DEEP_ - 1.0), Kit.M.PLAIN, {"tint": LINEN * tone, "r": 2.0, "takes": false})
		k.block(Vector3(a + 4.0 * s, foot - 26.0, z - 8.0), Vector3(a + 17.0 * s, foot - 21.4, z + 8.0), Kit.M.PLAIN, {"tint": LINEN * 1.08 * tone, "r": 2.0, "takes": false})
	else:      # 반으로 접은 매트리스. 접힌 등이 발치를 본다
		for j in 2:
			k.block(Vector3(a + 2.0 * s, foot - 22.0 - 6.8 * float(j), z - DEEP_ + 1.6), Vector3(a + (31.0 - 1.4 * float(j)) * s, foot - 15.6 - 6.8 * float(j), z + DEEP_ - 1.6), Kit.M.PLAIN, {"tint": LINEN * (0.86 - 0.05 * float(j)) * tone, "r": 1.7, "takes": false})
		k.put(Kit.S.CYL, Vector3(a + 29.6 * s, foot - 22.2, z), Vector3(6.6, DEEP_ - 1.8, 6.6), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": LINEN * 0.80 * tone, "takes": false, "r": 1.0})
	k.uncard()

# ── 커튼 ──────────────────────────────────────────────────

# 천장에 매단 커튼 레일과 거기 걸린 커튼들. y 는 레일의 높이, foot 은 바닥이다.
# cloths 는 [왼쪽 x, 오른쪽 x, 모양] 들이고, 모양이 "tied" 면 한쪽으로 모아 끈으로 묶은 것, "drawn" 이면 펼친 것이다. up 은 레일을 매단 천장의 높이다.
func curtain(x0: float, x1: float, y: float, foot: float, z: float, up: float, cloths: Array, tone: float = 1.0) -> void:
	k.card(z)
	rod(Vector3(x0, y, z), Vector3(x1, y, z), 1.1, ENAMEL * 0.5, Kit.M.PAINT, {"wear": 0.05})
	for x in [lerpf(x0, x1, 0.12), lerpf(x0, x1, 0.83)]:
		dull(Vector3(float(x), up, z), Vector3(float(x), y, z), 0.8)
	k.uncard()
	for e in cloths:
		var a: float = float(e[0])
		var b: float = float(e[1])
		var tint: Color = LINEN * 0.86 * tone
		k.card(z + 1.0)
		if str(e[2]) == "drawn":
			for i in 3:      # 천 세 폭을 이어 달았다. 폭마다 주름의 간격과 밑단의 높이가 조금씩 다르다
				var u: float = lerpf(a, b, [0.0, 0.31, 0.66][i])
				var v: float = lerpf(a, b, [0.32, 0.67, 1.0][i])
				var low: float = foot - [9.0, 7.6, 9.8][i]
				k.put(Kit.S.WAVE, Vector3((u + v) * 0.5, (y + low) * 0.5 + 1.0, z - 0.6 * float(i % 2)), Vector3((v - u) * 0.5, (low - y) * 0.5 - 1.0, 2.6), Kit.M.PLAIN, {"tint": tint * [1.0, 0.93, 1.03][i], "a": Vector4([10.6, 7.9, 12.4][i], [1.3, 0.9, 1.5][i], 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.0, 0.0), "takes": false})
		else:
			var tie: float = lerpf(y, foot, 0.56)
			var mid: float = (a + b) * 0.5
			var half: float = (b - a) * 0.5
			k.put(Kit.S.TAPER, Vector3(mid, (y + tie) * 0.5, z), Vector3(half, (tie - y) * 0.5 + 0.6, 4.0), Kit.M.PLAIN, {"tint": tint, "a": Vector4(1.0, 0.52, 0.0, 0.4), "r": 1.2, "takes": false})
			k.put(Kit.S.TAPER, Vector3(mid, (tie + foot - 8.0) * 0.5, z), Vector3(half * 0.94, (foot - 8.0 - tie) * 0.5 + 0.6, 4.0), Kit.M.PLAIN, {"tint": tint * 0.95, "a": Vector4(0.55, 1.0, 0.0, 0.4), "r": 1.2, "takes": false})
			k.block(Vector3(mid - half * 0.60, tie - 1.8, z - 3.4), Vector3(mid + half * 0.60, tie + 1.8, z + 3.8), Kit.M.PLAIN, {"tint": tint * 0.62, "r": 1.0, "takes": false})
			var q: float = a + 2.4
			while q < b - 1.0:      # 주름의 골
				k.bar(Kit.S.CYL, Vector3(q, y + 2.0, z + 4.0), Vector3(lerpf(mid, q, 0.54), tie, z + 3.6), 0.5, 0.5, Kit.M.PLAIN, {"tint": tint * 0.40, "takes": false})
				k.bar(Kit.S.CYL, Vector3(lerpf(mid, q, 0.54), tie, z + 3.6), Vector3(lerpf(mid, q, 0.94), foot - 9.0, z + 4.0), 0.5, 0.5, Kit.M.PLAIN, {"tint": tint * 0.40, "takes": false})
				q += 4.6
		k.uncard()

# ── 배기 ──────────────────────────────────────────────────

# 방 하나의 공기만 빼는 납작한 배기 덕트. 윗면에 점검판이 깔려 있어 밟고 다닌다. 벽에서 나온 팔이 밑에서 받치고, 앞 모서리는 벽 위쪽에서 내려온 봉이 당긴다.
# y 는 밟는 윗면, wall 은 벽면의 z 다.
# o: arms(팔이 나온 x 들), rings(이음 테의 x 들), body([왼쪽, 오른쪽] 통이 있는 자리. 적지 않으면 판보다 5px 씩 짧다), tie(봉이 벽에 박힌 높이. 윗면에서 96 위), arm(팔의 높이. 윗면에서 28.4 아래), deep(통의 높이 25), tint
func exhaust(x0: float, x1: float, y: float, wall: float, o: Dictionary = {}) -> void:
	const Z0: float = -62.0
	const Z1: float = 6.4
	var was: int = k._p.size()
	var body: Array = o.get("body", [x0 + 5.0, x1 - 5.0])
	var low: float = y + float(o.get("deep", 25.0))
	var tint: Color = o.get("tint", ENAMEL * 0.62)
	var arm: float = y + float(o.get("arm", 28.4))
	_deck(x0, x1, y, Z0, Z1, {"solid": true})
	k.solid(Vector3(float(body[0]), y + 6.0, Z0 + 3.0), Vector3(float(body[1]), low, Z1 - 4.0), Kit.M.PAINT, {"tint": tint, "wear": 0.08, "r": 0.8}, {"sides": "lr"})
	k.card(Z1 - 2.0)
	for e in o.get("rings", []):
		p.plate(Vector3(float(e) - 1.5, y + 7.0, Z1 - 5.0), Vector3(float(e) + 1.5, low + 1.4, Z1 - 2.0), tint * 0.62, 0.1)
	for e in body:
		p.plate(Vector3(float(e) - 1.8, y + 7.0, Z1 - 5.0), Vector3(float(e) + 1.8, low + 1.8, Z1 - 2.0), tint * 0.55, 0.1)
	k.uncard()
	for e in o.get("arms", []):
		var x: float = float(e)
		var top: float = y - float(o.get("tie", 96.0))
		bar(Vector3(x, arm, wall), Vector3(x, arm, Z1 - 9.0), 2.0, 2.8, DEEP * 1.2)
		_tie(x, top, wall + 1.0, y - 0.4, Z1 - 7.0)
		k.card(wall + 1.6)
		p.bolted(Vector3(x, top, wall + 1.4), Vector2(4.6, 6.0), 1.4, TRIM * 1.2, Vector2(6.0, 8.0))
		k.uncard()
	settle(was)

# 벽에서 앞으로 내려와 판의 앞 모서리를 당기는 봉 하나. 앞뒤로 선 면에 담으면 바로 앞을 지날 때 종이를 옆에서 보듯 사라지므로, 너비를 가진 비탈에 담는다.
func _tie(x: float, y0: float, z0: float, y1: float, z1: float) -> void:
	k.slope(x - 2.6, x + 2.6, [[y0, z0], [y1, z1]])
	rod(Vector3(x, y0, z0), Vector3(x, y1, z1), 0.95, Color(0.030, 0.036, 0.033), Kit.M.PLAIN, {"takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)})
	k.unfold()

# 벽을 타고 지붕으로 올라가는 배기관. 네모난 통이고 벽에 띠쇠로 물려 있다. 밑동은 앞으로 꺾여 밟는 덕트의 등에 물린다. y 는 물리는 덕트의 윗면, front 는 그 덕트의 뒤 끝이다.
func riser(x: float, half: float, up: float, y: float, wall: float, front: float, o: Dictionary = {}) -> void:
	const DEEP_: float = 30.0
	var tint: Color = o.get("tint", ENAMEL * 0.72)
	var skin_: Dictionary = {"tint": tint, "wear": 0.06, "r": 1.0, "seed": 71, "takes": true}
	var z: float = wall + 4.0 + DEEP_
	k.solid(Vector3(x - half, up, wall + 4.0), Vector3(x + half, y + 24.0, z), Kit.M.PAINT, skin_, {"sides": "lr"})
	k.solid(Vector3(x - half, y + 3.0, z - 1.0), Vector3(x + half, y + 23.0, front + 4.0), Kit.M.PAINT, skin_, {"sides": "tlr"})
	k.card(z + 1.6)
	for e in o.get("rings", []):
		p.plate(Vector3(x - half - 1.8, float(e) - 1.6, z - 2.0), Vector3(x + half + 1.8, float(e) + 1.6, z + 1.6), tint * 0.62, 0.1)
	k.uncard()

# 배기관 중간의 필터함. 윗면을 밟는다. 앞에 필터를 꺼내는 문이 있다. y 는 밟는 윗면이다.
func filter_house(x0: float, x1: float, y: float, wall: float, o: Dictionary = {}) -> void:
	const Z1: float = 6.4
	const Z0: float = -70.0
	var was: int = k._p.size()
	var low: float = y + 58.0
	_deck(x0, x1, y, Z0, Z1, {"solid": true})
	k.solid(Vector3(x0 + 5.0, y + 6.0, wall + 30.0), Vector3(x1 - 5.0, low, Z1 - 5.0), Kit.M.PAINT, {"tint": ENAMEL * 0.44, "wear": 0.1, "r": 1.4, "takes": true}, {"sides": "lr"})
	k.card(Z1 - 3.0)
	p.plate(Vector3(x0 + 13.0, y + 14.0, Z1 - 6.0), Vector3(x1 - 13.0, low - 6.0, Z1 - 3.4), ENAMEL * 0.50, 0.1)
	for q in [x0 + 16.0, x1 - 16.0]:
		for h in [y + 21.0, low - 13.0]:
			p.plate(Vector3(float(q) - 2.2, float(h) - 3.0, Z1 - 4.0), Vector3(float(q) + 2.2, float(h) + 3.0, Z1 - 1.6), TRIM * 1.4, 0.2)
	k.uncard()
	for e in o.get("arms", []):
		bar(Vector3(float(e), low + 3.0, wall), Vector3(float(e), low + 3.0, Z1 - 12.0), 2.0, 2.8, DEEP * 1.2)
		_tie(float(e), y - 84.0, wall + 1.0, y - 0.4, Z1 - 7.0)
	settle(was)

# ── 진료등 ─────────────────────────────────────────────────

# 천장의 팔에 매달린 진료등. 넓은 접시에 등알이 여럿 박혀 있어 그림자가 엷다. at 은 접시의 앞면 가운데, dir 은 비추는 쪽, up 은 팔이 매달린 천장의 높이다.
# o: group, r(접시의 반지름 19), inner, outer, shine
func exam_lamp(at: Vector3, dir: Vector3, power: float, up: float, o: Dictionary = {}) -> void:
	var d: Vector3 = dir.normalized()
	var r: float = float(o.get("r", 19.0))
	var a: Vector3 = Vector3.RIGHT
	var b: Vector3 = d.cross(a).normalized()
	var hold: Vector3 = at - d * 9.0
	k.card(at.z)
	k.bar(Kit.S.CYL, at - d * 6.4, at - d * 0.4, r, r, Kit.M.PAINT, {"tint": ENAMEL * 0.8, "wear": 0.05, "r": 1.6})
	k.bar(Kit.S.CYL, at - d * 9.4, at - d * 6.0, r * 0.62, r * 0.62, Kit.M.PAINT, {"tint": ENAMEL * 0.7, "wear": 0.05, "r": 1.4})
	rod(hold, hold + Vector3(30.0, -8.0, -4.0), 1.9, ENAMEL * 0.6, Kit.M.PAINT, {"wear": 0.05})
	rod(hold + Vector3(30.0, -8.0, -4.0), Vector3(at.x + 30.0, up, hold.z - 4.0), 1.9, ENAMEL * 0.6, Kit.M.PAINT, {"wear": 0.05})
	k.put(Kit.S.BALL, hold + Vector3(30.0, -8.0, -4.0), Vector3(3.0, 3.0, 3.0), Kit.M.PAINT, {"tint": ENAMEL * 0.6, "wear": 0.05})
	var keep: int = k.kind
	k.kind = Kit.LENS
	for i in 6:
		var u: float = TAU * float(i) / 5.0
		var c: Vector3 = at + (a * cos(u) + b * sin(u)) * (r * 0.62 if i < 5 else 0.0)
		k.bar(Kit.S.CYL, c - d * 0.6, c + d * 0.4, r * 0.24, r * 0.24, Kit.M.LAMP, {"tint": TUBE, "b": Vector4(float(o.get("shine", 7.0)), 0.0, 0.0, 0.0)})
	k.kind = keep
	k.uncard()
	k.rect_light(at + d * 1.2, a * r * 0.74, b * r * 0.74, d, WHITE, power, float(o.get("inner", 34.0)), float(o.get("outer", 62.0)), int(o.get("group", 1)))

# ── 지붕 ──────────────────────────────────────────────────

# 천창이 난 지붕. y 는 지붕의 아랫면이다. gaps 는 천창의 네모 Rect2(x, z, 너비, 깊이), panes 는 창마다 가른 칸의 수다. 화면 앞쪽으로도 보이지 않는 지붕이 이어져 천창으로 든 빛만 남는다.
func roof(x0: float, x1: float, y: float, back: float, edge: float, gaps: Array, panes: Array) -> void:
	var slab: Dictionary = {"tint": Parts.CONC_DARK * 0.8, "b": Vector4(150.0, 100.0, 0.6, 0.4), "seed": 41}
	_open(Vector3(x0, y - 26.0, back - 30.0), Vector3(x1, y, edge), {"sides": "b", "hollow": true})
	for e in _around(x0, x1, back - 30.0, edge, gaps):
		var c: Vector4 = e
		k.block(Vector3(c.x, y - 26.0, c.z), Vector3(c.y, y, c.w), Kit.M.CONCRETE, slab)
	_shut()
	k.unseen()
	k.block(Vector3(x0 - 500.0, y - 26.0, edge), Vector3(x1 + 300.0, y, edge + 640.0), Kit.M.PLAIN, DULL)
	k.block(Vector3(x0 - 500.0, y - 26.0, back - 900.0), Vector3(x1 + 300.0, y, back - 30.0), Kit.M.PLAIN, DULL)
	for i in gaps.size():
		var g: Rect2 = gaps[i]
		var n: int = int(panes[i])
		for j in range(1, n):
			var x: float = lerpf(g.position.x, g.end.x, float(j) / float(n))
			k.block(Vector3(x - 3.0, y - 14.0, g.position.y), Vector3(x + 3.0, y - 6.0, g.end.y), Kit.M.PLAIN, DULL)
		var z: float = lerpf(g.position.y, g.end.y, 0.46)
		k.block(Vector3(g.position.x, y - 14.0, z - 2.4), Vector3(g.end.x, y - 6.0, z + 2.4), Kit.M.PLAIN, DULL)
	k.unfold()
	# 지붕의 단면 위를 채우는 어둠. 빛은 막지 않는다
	var keep: int = k.kind
	k.kind = Kit.LENS
	_core(Vector3(x0, y - 260.0, back - 30.0), Vector3(x1, y - 22.0, edge - 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.34, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})
	k.kind = keep

# 아주 먼 데서 곧게 드는 빛. aim 을 지나 dir 쪽으로 나아간다. e 는 빛을 바로 받는 면의 세기, half 는 등의 반 크기로 작을수록 그림자가 또렷하다.
func ray(aim: Vector3, dir: Vector3, e: float, half: float, reach: float, group: int, far: float = 3400.0) -> void:
	var d: Vector3 = dir.normalized()
	var u: Vector3 = d.cross(Vector3.UP).normalized()
	var v: Vector3 = d.cross(u).normalized()
	k.rect_light(aim - d * far, u * half, v * half, d, WHITE, e * far * far / (4.0 * half * half), reach, reach + 3.0, group)

# ── 바닥 밑 ────────────────────────────────────────────────

# 바닥 밑의 배수관. 병실마다 따로 내려온 물이 한 줄로 모여 오른쪽으로 흐른다. 관은 흐르는 쪽으로 조금씩 낮아진다. at 은 가지가 내려오는 x 들이다.
# y 는 바닥판의 밑면, z 는 바닥의 앞 끝이다.
func drains(x0: float, x1: float, y: float, z: float, at: Array) -> void:
	const R: float = 7.4
	const SLOPE: float = 0.0085
	var back: float = z - 52.0
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z))
	k.solid(Vector3(x0, y - 6.0, back - 12.0), Vector3(x1, y + 420.0, back), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(188.0, 96.0, 0.9, 0.7), "wear": 0.4, "seed": 72, "takes": true}, {"sides": ""})
	var iron: Color = Color(0.056, 0.066, 0.061)
	k.card(z - 24.0)
	var x: float = x0
	while x < x1:      # 주철관 토막. 토막마다 끝이 앞 토막의 나팔에 꽂혀 있다
		var to: float = minf(x + 96.0, x1)
		var ya: float = y + 38.0 + (x - x0) * SLOPE
		var yb: float = y + 38.0 + (to - x0) * SLOPE
		rod(Vector3(x, ya, z - 28.0), Vector3(to, yb, z - 28.0), R, iron, Kit.M.PAINT, {"wear": 0.3})
		rod(Vector3(x - 1.0, ya, z - 28.0), Vector3(x + 8.0, ya + 0.1, z - 28.0), R + 2.4, iron * 0.9, Kit.M.PAINT, {"wear": 0.3})
		if d.randf() < 0.52:
			var hx: float = x + d.randf_range(30.0, 74.0)
			var hy: float = y + 38.0 + (hx - x0) * SLOPE
			dull(Vector3(hx, y, z - 28.0), Vector3(hx, hy - R, z - 28.0), 0.9)
			k.put(Kit.S.TUBE, Vector3(hx, hy, z - 28.0), Vector3(R + 1.4, 1.6, R + 1.4), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": iron * 0.8, "a": Vector4(1.4, 0.0, 0.0, 0.0)})
		x = to
	for e in at:
		var q: float = float(e)
		var h: float = y + 38.0 + (q - x0) * SLOPE
		post(q, y - 2.0, h, z - 28.0, 4.4, iron)
		post(q, y - 1.0, y + 5.0, z - 28.0, 6.4, iron * 0.9)
		rod(Vector3(q - 9.0, h, z - 28.0), Vector3(q + 9.0, h, z - 28.0), R + 1.8, iron * 0.95)
	k.uncard()

# 벽에 걸린 둥근 시계. 바늘은 멈춘 채다. hour 와 minute 은 가리키는 때다.
func clock(at: Vector3, r: float, hour: float, minute: float) -> void:
	k.card(at.z + 2.0)
	disc(at + Vector3(0.0, 0.0, 1.2), r, 1.6, Kit.M.PAINT, {"tint": TRIM * 1.3, "wear": 0.05, "r": 0.6})
	disc(at + Vector3(0.0, 0.0, 2.9), r * 0.86, 0.2, Kit.M.PLAIN, {"tint": LINEN * 0.92, "takes": false})
	for i in 12:
		var u: float = TAU * float(i) / 12.0
		k.put(Kit.S.BOX, at + Vector3(sin(u) * r * 0.72, -cos(u) * r * 0.72, 3.2), Vector3(0.42, 1.1, 0.1), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, rad_to_deg(u)), "tint": Parts.BLACK, "takes": false})
	for e in [[TAU * (hour + minute / 60.0) / 12.0, 0.44, 0.75], [TAU * minute / 60.0, 0.66, 0.55]]:
		var u: float = float(e[0])
		k.put(Kit.S.BOX, at + Vector3(sin(u), -cos(u), 0.0) * r * float(e[1]) * 0.5 + Vector3(0.0, 0.0, 3.5), Vector3(float(e[2]), r * float(e[1]) * 0.5, 0.1), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, rad_to_deg(u)), "tint": Parts.BLACK, "takes": false})
	k.uncard()
