extends "res://tools/bake/parts/Common.gd"

# 막 4(육교 밑의 길, 정비 야드, 무너지는 갱도, 저지선)의 부품.
#     var m: RefCounted = Motor.new(kit)
#     m.overpass(Vector2(1664.0, 2456.0), Vector2(1856.0, 2264.0), [40.0, 72.0, 92.0, 150.0], [9.0, -350.0, -930.0])
#     m.ashen()                      # 방을 다 지은 뒤, 게임의 장치를 놓기 전에 한 번
#
# 막 4 는 잿빛이다. 방을 가르는 것은 색이 아니라 등의 자리와 재질의 밝기다. 앞 막에서 빌려 온 부품은 녹색이나 갈색이 돌므로 ashen() 이 물기를 뺀다.

const WHITE: Color = Color(1.0, 0.958, 0.886)         # 비추는 빛(#f1efe6)
const STONE: Color = Color(0.300, 0.299, 0.296)       # 콘크리트
const ASH: Color = Color(0.118, 0.118, 0.118)         # 칠한 철골
const SOOT: Color = Color(0.040, 0.040, 0.040)        # 뒤로 물러나야 하는 것
const PIT: Color = Color(0.006, 0.006, 0.006)         # 빛이 들지 않는 속

# ── 빛깔 ──────────────────────────────────────────────────

# 지금까지 지은 것의 물기를 뺀다. 안전 노랑과 가시의 붉은 테처럼 뜻이 있는 색과 발판의 바랜 흰 칠은 그대로 둔다.
# from, lamps, marks 는 그보다 먼저 지은 도형과 등과 얼룩을 빼고 싶을 때 적는다.
func ashen(from: int = 0, lamps: int = 0, marks: int = 0) -> void:
	for i in range(from, k._p.size()):
		var e: Dictionary = k._p[i]
		e["tint"] = grey(e["tint"])
	for i in range(lamps, k._l.size()):
		var l: Array = k._l[i]
		var c: Color = l[8]
		var v: float = lum(c)
		l[8] = Color(v * 0.980, v * 1.0, v * 1.030) if c.b > c.r * 1.02 else WHITE * (v / lum(WHITE))
	for i in range(marks, k._k.size()):
		var q: Dictionary = k._k[i]
		q["col"] = grey(q["col"])

static func lum(c: Color) -> float:
	return c.r * 0.30 + c.g * 0.59 + c.b * 0.11

static func grey(t: Color) -> Color:
	var hi: float = maxf(t.r, maxf(t.g, t.b))
	if hi < 0.0001:
		return t
	for c in [Parts.SAFETY, Parts.DANGER, Parts.TIP, Parts.LIP]:
		var u: Color = c
		var top: float = maxf(u.r, maxf(u.g, u.b))
		if absf(t.r / hi - u.r / top) < 0.02 and absf(t.g / hi - u.g / top) < 0.02 and absf(t.b / hi - u.b / top) < 0.02:
			return t
	var v: float = lum(t)
	return Color(v, v, v, t.a).lerp(t, 0.10)

# 콘크리트의 재질값
static func stone(gain: float, o: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {"tint": STONE * gain, "wear": 0.6, "r": 1.0, "b": Vector4(0.0, 0.0, 0.9, 0.6), "takes": true}
	out.merge(o, true)
	return out

static func iron(gain: float, wear: float = 0.55) -> Dictionary:
	return {"tint": ASH * gain, "wear": wear, "r": 0.6, "b": Vector4(0.7, 0.0, 0.0, 0.4)}

# ── 육교 ──────────────────────────────────────────────────

# 상자형 육교. 게임 면에서 잘린 단면이 앞에 보이고, 몸은 뒤로 곧게 물러난다. 아래에서 올려다보므로 밑면과 옆면이 원근으로 모인다.
# wing 은 바닥판의 왼쪽 끝과 오른쪽 끝, box 는 그 밑에 달린 상자의 양 끝이다. y 는 [난간의 윗변, 바닥판의 윗면, 날개의 밑면, 상자의 밑면],
# zs 는 몸을 나누는 깊이들이고 앞에서 뒤로 적는다. 다른 물건이 상자를 가로지르면 그 자리에서 나누어야 그리는 차례가 맞는다. o: cut(앞 끝을 단면으로 볼 것인가. true)
func overpass(wing: Vector2, box: Vector2, y: Array, zs: Array, o: Dictionary = {}) -> void:
	var up: float = float(y[0])
	var road_: float = float(y[1])
	var under: float = float(y[2])
	var low: float = float(y[3])
	var last: Vector2i = Vector2i(-1, -1)
	for i in zs.size() - 1:
		var a: float = float(zs[i])
		var b: float = float(zs[i + 1])
		var cut: bool = i == 0 and bool(o.get("cut", true))
		var skin: Dictionary = stone(0.74, {"seed": 61 + i, "b": Vector4(0.0, 150.0, 0.9, 0.7)})
		var one: int = k.mass(Vector3(wing.x, up, b), Vector3(wing.y, under, a), {"sides": "lrb", "tol": 7.0, "with": last.x})
		k.block(Vector3(wing.x + 3.0, road_, b), Vector3(wing.y - 3.0, under, a), Kit.M.CONCRETE, skin)
		for s in [wing.x, wing.y - 11.0]:      # 난간벽. 바닥판보다 3px 나와 물을 끊는다
			k.block(Vector3(float(s), up, b), Vector3(float(s) + 11.0, under, a), Kit.M.CONCRETE, stone(0.80, {"seed": 71 + i}))
		k.block(Vector3(wing.x + 11.0, road_ - 1.0, b), Vector3(wing.y - 11.0, road_ + 1.0, a), Kit.M.ASPHALT, {"tint": Color(0.070, 0.070, 0.070), "b": Vector4(0.30, 0.20, 0.0, 0.0), "r": 0.0, "takes": true})
		k.close()
		k.face(one, "t", Vector3(wing.x + 11.0, road_ - 1.0, b), Vector3(wing.y - 11.0, road_ + 5.0, a))
		var two: int = k.mass(Vector3(box.x, under - 1.0, b), Vector3(box.y, low, a), {"sides": "lrb", "tol": 7.0, "with": last.y})
		k.block(Vector3(box.x, under - 1.0, b), Vector3(box.y, low, a), Kit.M.CONCRETE, stone(0.70, {"seed": 81 + i, "b": Vector4(0.0, 0.0, 0.9, 0.7)}))
		k.close()
		last = Vector2i(one, two)
		if cut:      # 단면. 상자의 속은 비어 있다
			var mid: float = (box.x + box.y) * 0.5
			k.card(a)
			for e in [[box.x + 17.0, mid - 9.0], [mid + 9.0, box.y - 17.0]]:
				_cell(Vector2(float(e[0]), under + 9.0), Vector2(float(e[1]), low - 13.0), a)
			k.block(Vector3(wing.x + 11.0, road_ - 5.0, a - 6.0), Vector3(wing.y - 11.0, road_ + 0.5, a + 0.3), Kit.M.ASPHALT, {"tint": Color(0.060, 0.060, 0.060), "r": 0.4})      # 포장
			# 길을 막아 둔 콘크리트 방호벽. 요원이 뛰어올라 카메라가 올라가도 그 뒤의 난간 안쪽이 보이지 않게 하는 몫도 한다.
			# 옆면 그림은 눈높이 250 에서 굽는데, 그 자리에서는 바닥판에 가려 난간의 안쪽이 담기지 않기 때문이다
			var n: int = maxi(1, int(round((wing.y - wing.x - 22.0) / 97.0)))
			var one_: float = (wing.y - wing.x - 22.0) / float(n)
			k.block(Vector3(wing.x + 10.0, up + 5.0, a - 25.0), Vector3(wing.y - 10.0, road_, a - 15.0), Kit.M.PLAIN, {"tint": SOOT * 0.6, "takes": false})
			for c in n:
				var x0: float = wing.x + 11.0 + one_ * float(c)
				k.put(Kit.S.TAPER, Vector3(x0 + one_ * 0.5, (up + 2.0 + road_ - 5.0) * 0.5, a - 17.0), Vector3(9.0, (road_ - 5.0 - up - 2.0) * 0.5, one_ * 0.5 - 0.8), Kit.M.CONCRETE, stone(0.52, {"rot": Vector3(0.0, 90.0, 0.0), "a": Vector4(0.50, 0.92, 0.0, 1.0), "seed": 101 + c % 3, "wear": 0.9}))
				k.block(Vector3(x0 + 0.8, road_ - 5.0, a - 26.0), Vector3(x0 + one_ - 0.8, road_, a - 8.0), Kit.M.CONCRETE, stone(0.52, {"seed": 104, "wear": 0.9}))
			k.uncard()

# 상자의 단면에 드러난 빈 속. 네 귀에 살을 붙여 지으므로 여덟모로 뚫려 있고, 위쪽 귀의 살이 더 두껍다.
func _cell(a: Vector2, b: Vector2, z: float) -> void:
	const TOP: float = 15.0
	const LOW: float = 8.0
	var mid: float = (a.x + b.x) * 0.5
	var half: float = (b.x - a.x) * 0.5
	var dark: Dictionary = {"tint": PIT, "takes": false, "r": 0.0, "b": Vector4(0.0, 0.0, 0.0, 1.0)}
	k.block(Vector3(a.x, a.y + TOP - 0.2, z - 14.0), Vector3(b.x, b.y - LOW + 0.2, z + 0.5), Kit.M.PLAIN, dark)
	k.put(Kit.S.TAPER, Vector3(mid, a.y + TOP * 0.5, z - 6.75), Vector3(half, TOP * 0.5, 7.25), Kit.M.PLAIN, dark.merged({"a": Vector4((half - TOP * 1.5) / half, 1.0, 0.0, 1.0)}))
	k.put(Kit.S.TAPER, Vector3(mid, b.y - LOW * 0.5, z - 6.75), Vector3(half, LOW * 0.5, 7.25), Kit.M.PLAIN, dark.merged({"a": Vector4(1.0, (half - LOW * 1.3) / half, 0.0, 1.0)}))

# 육교를 받친 기둥 한 줄. 두 기둥 위에 가로보가 얹히고 그 위에 육교의 상자가 앉는다. xs 는 기둥의 가운데, z 는 줄의 가운데, top 은 가로보의 윗면이다.
# 기둥 옆으로 육교의 빗물을 내리는 관이 내려온다. o: half(기둥의 반 폭 32), deep(반 두께 34), cap(가로보의 높이 36), over(가로보가 기둥보다 나온 길이 14), word(기둥에 적은 번호), guard(발치의 방호벽. true)
func bent(xs: Vector2, z: float, top: float, foot: float, o: Dictionary = {}) -> void:
	var half: float = float(o.get("half", 32.0))
	var deep: float = float(o.get("deep", 34.0))
	var cap: float = float(o.get("cap", 36.0))
	var over: float = float(o.get("over", 14.0))
	for x in [xs.x, xs.y]:
		p.pillar(Vector3(float(x) - half, top + cap - 1.0, z - deep), Vector3(float(x) + half, foot, z + deep), 9.0, STONE * 0.86, {"seed": 91 + int(float(x)) % 7, "b": Vector4(0.0, 118.0, 0.9, 0.6), "takes": true})
		k.mark(Kit.K.DAMP, Vector3(float(x), foot - 16.0, z + deep), Vector2(half, 22.0), Kit.F.WALL, Color.BLACK, 0.55)
		k.mark(Kit.K.RUN, Vector3(float(x) + 6.0, top + cap + 48.0, z + deep), Vector2(half - 6.0, 48.0), Kit.F.WALL, Color(0.050, 0.050, 0.050), 0.6, Vector4(6.0, 0.4, 0.0, 0.0))
	k.mass(Vector3(xs.x - half - over, top, z - deep - 3.0), Vector3(xs.y + half + over, top + cap, z + deep + 3.0), {"sides": "lrb"})
	k.block(Vector3(xs.x - half - over, top, z - deep - 3.0), Vector3(xs.y + half + over, top + cap, z + deep + 3.0), Kit.M.CONCRETE, stone(0.82, {"seed": 97, "b": Vector4(0.0, 0.0, 0.9, 0.7)}))
	k.close()
	if bool(o.get("drain", true)):
		var px: float = xs.x - half - 7.0
		k.card(z + 8.0)
		run([Vector3(px, top - 10.0, z + 8.0), Vector3(px, foot - 9.0, z + 8.0), Vector3(px - 12.0, foot - 4.0, z + 20.0)], 4.4, {"tint": ASH * 0.8, "wear": 0.6, "bend": 8.0, "ring": 96.0})
		k.uncard()
	if o.has("word"):
		k.letters(str(o["word"]), Vector3(xs.y, foot - 150.0, z + deep), 44.0, Kit.F.WALL, Color(0.034, 0.034, 0.034), 0.8)

# ── 멀리 보이는 정비 단지 ──────────────────────────────────

# 톱니 지붕을 인 긴 차고. 하늘빛만 받는 먼 것이라 재질 M.FAR 로 짓는다. air 는 공기에 묻힌 정도(0~1)다. wins 는 켜진 창의 [x, y, 반 폭, 반 높이, 밝기]
func shed(x0: float, x1: float, top: float, foot: float, z: float, teeth: int, high: float, air: float, tone: float, wins: Array = []) -> void:
	var keep: int = k.kind
	k.kind = 1 << 19      # 눈에만 보이고 빛에는 없는 것(Night.GHOST)
	var o: Dictionary = {"tint": Color(tone, tone, tone), "b": Vector4(air, 1.0, 0.0, 0.0), "r": 0.1}
	k.card(z)
	k.block(Vector3(x0, top, z - 300.0), Vector3(x1, foot, z), Kit.M.FAR, o)
	var w: float = (x1 - x0) / float(maxi(1, teeth))
	var turn: float = atan2(high, w)
	for i in teeth:
		var mid := Vector3(x0 + w * (float(i) + 0.5), top - high * 0.5, z - 150.0)
		var n := Vector3(sin(turn), cos(turn), 0.0)      # 지붕의 비탈은 왼쪽이 높고 오른쪽이 낮다
		k.put(Kit.S.BOX, mid + Vector3(-n.x, n.y, 0.0) * 26.0, Vector3(sqrt(w * w + high * high) * 0.5, 26.0, 150.0), Kit.M.FAR, o.merged({"rot": Vector3(0.0, 0.0, rad_to_deg(turn))}))
		k.block(Vector3(x0 + w * float(i), top - high * 0.44, z - 300.0), Vector3(x0 + w * (float(i) + 0.5), top + 1.0, z), Kit.M.FAR, o)      # 높은 쪽은 지붕 밑으로 하늘이 비치므로 채운다
	for e in wins:      # 창은 살로 나뉜 띠다. 한 장으로 밝히면 벽에 뜬 네모로 보인다
		var many: int = maxi(2, int(round(float(e[2]) / 13.0)))
		var one: float = float(e[2]) * 2.0 / float(many)
		for i in many:
			var a: float = float(e[0]) - float(e[2]) + one * float(i)
			k.block(Vector3(a, float(e[1]) - float(e[3]), z), Vector3(a + one - 4.4, float(e[1]) + float(e[3]), z + 3.0), Kit.M.GLOW, {"tint": WHITE, "b": Vector4(float(e[4]) * (0.72 if i % 3 == 1 else 1.0), 0.0, 0.0, 0.0)})
	k.uncard()
	k.kind = keep

# ── 차고 ──────────────────────────────────────────────────

# 부품 선반. 기둥 둘과 층판 사이에 상자와 통이 들쭉날쭉 놓인다. 층의 높이를 다르게 하고, 빈 칸을 남긴다. levels 는 층판의 윗면들이다.
func bins(x0: float, x1: float, foot: float, z: float, levels: Array, seed_: int, o: Dictionary = {}) -> void:
	var d := RandomNumberGenerator.new()
	d.seed = seed_ * 7919 + 5
	var deep: float = float(o.get("deep", 34.0))
	var dim: float = float(o.get("dim", 1.0))
	k.card(z)
	var top: float = float(levels[0]) - 30.0
	for x in [x0, x1]:
		for q in [z - deep, z]:
			k.block(Vector3(float(x) - 1.8, top, float(q) - 1.8), Vector3(float(x) + 1.8, foot, float(q) + 1.8), Kit.M.PAINT, iron(0.9 * dim))
	for y in levels:
		k.block(Vector3(x0, float(y), z - deep), Vector3(x1, float(y) + 3.2, z + 1.0), Kit.M.PAINT, iron(1.1 * dim))
	for i in levels.size():
		var y: float = float(levels[i])
		var room: float = (y - top) if i == 0 else (y - float(levels[i - 1]) - 4.0)
		var x: float = x0 + 4.0
		while x < x1 - 12.0:
			var w: float = d.randf_range(13.0, 34.0)
			w = minf(w, x1 - 4.0 - x)
			var h: float = room * d.randf_range(0.36, 0.86)
			var g: float = d.randf_range(0.10, 0.34) * dim
			match d.randi() % 5:
				0:
					pass      # 빈 자리
				1:      # 눕혀 놓은 통
					var r: float = minf(w * 0.5, h * 0.5)
					k.put(Kit.S.CYL, Vector3(x + r, y - r, z - deep * 0.4), Vector3(r, deep * 0.4, r), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(g, g, g), "wear": 0.5, "r": 1.0})
				_:
					k.block(Vector3(x, y - h, z - deep + 5.0), Vector3(x + w, y, z - 3.0 - d.randf_range(0.0, 7.0)), Kit.M.PLAIN if d.randf() < 0.6 else Kit.M.PAINT, {"tint": Color(g, g, g), "wear": 0.4, "r": 0.8, "takes": false, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
			x += w + d.randf_range(1.0, 7.0)
	k.uncard()

# 눕혀 쌓은 바퀴. n 은 쌓은 수, r 은 바퀴의 반지름이다.
func tyres(x: float, foot: float, z: float, n: int, r: float = 15.0) -> void:
	k.card(z + r)
	for i in n:
		k.put(Kit.S.TUBE, Vector3(x + (1.4 if i % 2 == 0 else -1.1), foot - 5.4 - 10.6 * float(i), z), Vector3(r, 5.2, r), Kit.M.RUBBER, {"tint": Color(0.030, 0.030, 0.030), "a": Vector4(r * 0.46, 0.0, 0.0, 0.0), "r": 2.4})
	k.uncard()

# 천장의 레일에 매단 사슬 도르래. at 은 갈고리, top 은 레일의 밑면이다.
func hoist(at: Vector3, top: float) -> void:
	k.card(at.z)
	k.block(Vector3(at.x - 9.0, top, at.z - 7.0), Vector3(at.x + 9.0, top + 17.0, at.z + 7.0), Kit.M.PAINT, iron(1.5))
	for e in [-2.4, 1.6]:      # 두 가닥으로 내려오는 사슬
		rod(Vector3(at.x + float(e), top + 14.0, at.z), Vector3(at.x + float(e) * 0.7, at.y - 16.0, at.z), 0.9, Color(0.20, 0.20, 0.20), Kit.M.STEEL)
	k.block(Vector3(at.x - 5.0, at.y - 20.0, at.z - 3.0), Vector3(at.x + 4.0, at.y - 8.0, at.z + 3.0), Kit.M.PAINT, iron(1.2))
	k.put(Kit.S.TUBE, Vector3(at.x, at.y - 3.0, at.z), Vector3(5.4, 1.5, 5.4), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.16, 0.16, 0.16), "a": Vector4(1.8, 0.0, 0.0, 0.0)})
	k.uncard()

# ── 땅속 ──────────────────────────────────────────────────

# 땅의 잘린 앞면. 자갈의 재질(M.GRAVEL)은 돌마다 갈색과 푸른색이 섞여 있어 이 막에 쓰지 못하므로, 다진 흙은 콘크리트의 얼룩으로 칠하고 돌은 하나씩 박는다.
# y 는 바닥의 윗면, z 는 앞면의 깊이, low 는 아래 끝이다. o: seed, tone(흙의 밝기 0.085), stones(1000px 에 박을 돌의 수 90), power(이 면만 비추는 빛 0.74), group
func soil(x0: float, x1: float, y: float, z: float, o: Dictionary = {}) -> void:
	var low: float = float(o.get("low", 870.0))
	var tone: float = float(o.get("tone", 0.085))
	var d := RandomNumberGenerator.new()
	d.seed = int(o.get("seed", 3)) * 7919 + 71
	k.card(z - 1.0)
	k.block(Vector3(x0, y + 31.0, z - 30.0), Vector3(x1, low, z - 3.4), Kit.M.CONCRETE, {"tint": Color(tone, tone, tone), "wear": 0.9, "r": 0.6, "b": Vector4(0.0, 0.0, 1.0, 0.9), "takes": true, "seed": 23})
	var x: float = x0      # 아래의 단단한 켜. 윗면이 들쭉날쭉하다
	while x < x1:
		var w: float = d.randf_range(190.0, 380.0)
		k.put(Kit.S.ROCK, Vector3(x + w * 0.5, y + 196.0 + d.randf_range(-9.0, 9.0), z - 9.0), Vector3(w * 0.62, d.randf_range(78.0, 92.0), 7.4), Kit.M.CONCRETE, {"rot": Vector3(0.0, 0.0, d.randf_range(-1.6, 1.6)), "tint": Color(tone, tone, tone) * d.randf_range(0.60, 0.72), "a": Vector4(5.0, 30.0, 0.0, 0.0), "r": 1.0, "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8), "takes": true})
		x += w
	for i in int((x1 - x0) * 0.001 * float(o.get("stones", 90))):      # 둥글게 닳은 자갈. 깊을수록 드물다
		var r: float = lerpf(1.6, 7.0, pow(d.randf(), 2.6))
		var g: float = tone * d.randf_range(0.72, 1.45)
		k.put(Kit.S.BALL, Vector3(d.randf_range(x0, x1), y + 36.0 + d.randf_range(0.0, low - y - 40.0) * d.randf(), z - 3.6), Vector3(r * d.randf_range(1.1, 1.8), r, r * 0.42), Kit.M.CONCRETE, {"rot": Vector3(0.0, 0.0, d.randf_range(-24.0, 24.0)), "tint": Color(g, g, g), "wear": 0.4, "takes": false})
	k.uncard()
	var many: int = maxi(1, int(ceil((x1 - x0) / 1300.0)))
	for i in many:
		k.rect_light(Vector3(x0 + (x1 - x0) * (float(i) + 0.5) / float(many), y - 40.0, 520.0), Vector3(700.0, 0.0, 0.0), Vector3(0.0, 60.0, 30.0), Vector3(0.0, 0.40, -0.92), WHITE, float(o.get("power", 0.74)), 70.0, 89.0, int(o.get("group", 128)))
