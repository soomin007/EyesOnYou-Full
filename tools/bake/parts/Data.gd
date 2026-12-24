extends "res://tools/bake/parts/Comms.gd"

# 막 3 서버실의 부품. 층층이 쌓은 랙과 그 사이의 통로, 유리 칸막이, 열람대, 케이블이 지나는 이중 바닥이다.
#     const DataParts: GDScript = preload("res://tools/bake/parts/Data.gd")
#     var w: RefCounted = DataParts.new(kit)
#
# 이 막의 빛은 얼음 백(색상 224도) 하나다. 청록으로 기울면 VEIL 의 색과 겹치므로 칠도 모두 푸른 회색으로 적었다. 위의 막에서 물려받은 부품은 녹색 기가 있어서 검게 쓰는 데에만 부른다.
#
# 치수의 근거: 랙은 너비 600 mm(19px)에 키 7피트(68px)이다. 이 시설은 랙을 네 층으로 쌓고 층마다 난간 달린 복도를 냈으므로 한 층이 92px(2.9 m)이다.
# 이중 바닥의 판은 600 mm 이고 밑의 빈 데가 1.6 m 쯤이다. 열람대는 서서 쓰는 높이 1.1 m(36px)다. 케이블은 머리 위의 선반으로 모여 와서 랙이 있는 자리에서만 내려간다.

const ICE: Color = Color(0.683, 0.760, 1.0)          # 비추는 빛(#cfd9f5)
const LIT: Color = Color(0.80, 0.87, 1.0)            # 켜진 유리와 화면
const CAB: Color = Color(0.050, 0.058, 0.080)        # 랙과 기둥의 칠
const SHELL: Color = Color(0.150, 0.172, 0.226)      # 벽판
const FRAME: Color = Color(0.060, 0.069, 0.094)      # 창틀과 문틀
const TOPS: Color = Color(0.300, 0.330, 0.400)       # 열람대의 윗판
const DARK3: Color = Color(0.016, 0.019, 0.027)
const CORD: Color = Color(0.034, 0.039, 0.053)       # 케이블
const HIGH: float = 92.0                             # 쌓은 랙의 한 층
const RACK: float = 19.0
const WALK: float = 22.0                             # 층마다 낸 복도의 깊이

func flat(tint: Color, o: Dictionary = {}) -> Dictionary:
	return {"tint": tint, "r": 0.3, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 0.0)}.merged(o, true)

func black(o: Dictionary = {}) -> Dictionary:
	return {"tint": DARK3 * 0.4, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)}.merged(o, true)

# x0~x1 에서 gaps([왼쪽, 오른쪽]들)를 뺀 나머지
func _spans(x0: float, x1: float, gaps: Array) -> Array:
	var out: Array = [[x0, x1]]
	for e in gaps:
		var last: Array = out.pop_back()
		if float(e[0]) > float(last[0]) + 1.0:
			out.append([last[0], e[0]])
		out.append([e[1], last[1]])
	return out.filter(func(s: Array) -> bool: return float(s[1]) - float(s[0]) > 2.0)

# ── 쌓은 랙 ────────────────────────────────────────────────

# 층층이 쌓은 랙을 앞에서 본 면. 층마다 앞에 난간 달린 복도가 있다. z 는 복도의 앞 끝이고 랙의 문은 WALK 만큼 뒤에 있다. gaps 는 통로가 뚫린 [왼쪽, 오른쪽] 들이다.
# o: lit(켜진 표시등의 밝기 0.5), few(표시등이 켜진 랙의 몫 0.3), tone(칠의 밝기), high(한 층의 높이), rail(난간을 그릴지)
func stack_front(x0: float, x1: float, foot: float, n: int, z: float, gaps: Array = [], o: Dictionary = {}) -> void:
	var high: float = float(o.get("high", HIGH))
	var tone: float = float(o.get("tone", 1.0))
	var lit: float = float(o.get("lit", 0.5))
	var few: float = float(o.get("few", 0.3))
	var top: float = foot - high * float(n)
	for s in _spans(x0, x1, gaps):
		var a: float = float(s[0])
		var b: float = float(s[1])
		k.card(z - WALK)
		k.block(Vector3(a, top, z - WALK - 60.0), Vector3(b, foot, z - WALK - 3.0), Kit.M.PLAIN, black({"tint": CAB * 0.22, "b": Vector4.ZERO}))
		for j in n:
			var y: float = foot - high * float(j)
			var d: RandomNumberGenerator = dice(Vector3(a, y, z))
			var x: float = a
			var shade: float = 1.0
			while x < b - 4.0:
				var e: float = minf(b, x + RACK)
				if d.randf() < 0.22:
					shade = d.randf_range(0.78, 1.18)
				if d.randf() < 0.05:      # 장비를 빼 간 자리. 문이 없고 속이 검다
					k.block(Vector3(x + 0.6, y - 70.0, z - WALK - 4.0), Vector3(e - 0.6, y - 66.0, z - WALK), Kit.M.PLAIN, flat(CAB * tone))
					x = e
					continue
				k.block(Vector3(x + 0.5, y - 70.0, z - WALK - 4.0), Vector3(e - 0.5, y - 2.0, z - WALK), Kit.M.PLAIN, flat(CAB * tone * shade))
				k.block(Vector3(x + 2.6, y - 64.0, z - WALK - 0.4), Vector3(e - 2.6, y - 8.0, z - WALK + 0.3), Kit.M.PLAIN, flat(CAB * tone * shade * 0.62))
				if d.randf() < few and e - x > 12.0:      # 표시등은 어느 랙이나 같은 높이에 짧은 가로줄로 켜진다
					var h: float = [y - 60.0, y - 60.0, y - 38.0][d.randi() % 3]
					k.put(Kit.S.BOX, Vector3(x + 6.0 + d.randf_range(0.0, 6.0), h, z - WALK + 0.6), Vector3(d.randf_range(1.6, 3.6), 0.8, 0.5), Kit.M.GLOW, {"tint": LIT, "b": Vector4(lit * d.randf_range(0.6, 1.2), 0.0, 0.0, 0.0), "takes": false})
				x = e
		k.uncard()
		k.card(z)
		for j in range(1, n + 1):
			var y: float = foot - high * float(j)
			k.block(Vector3(a, y, z - WALK), Vector3(b, y + 6.0, z), Kit.M.PLAIN, flat(CAB * tone * 1.5))
			if j == n or not bool(o.get("rail", true)):
				continue
			for q in [y - 34.0, y - 18.0]:
				k.block(Vector3(a, float(q) - 0.9, z - 1.8), Vector3(b, float(q) + 0.9, z), Kit.M.PLAIN, flat(CAB * tone * 1.3))
			var x: float = a + 14.0
			var d: RandomNumberGenerator = dice(Vector3(b, y, z))
			while x < b:
				k.block(Vector3(x - 0.9, y - 34.0, z - 1.8), Vector3(x + 0.9, y, z), Kit.M.PLAIN, flat(CAB * tone * 1.3))
				x += 58.0
		k.uncard()

# 통로의 한쪽 옆면. 앞뒤로 늘어선 랙이다. dir 이 1 이면 왼쪽에 서서 오른쪽을 보는 줄이고, -1 이면 오른쪽에 서서 왼쪽을 보는 줄이다. x 는 복도의 끝이 이루는 면, z1 과 z0 은 앞 끝과 뒤 끝이다.
func stack_side(x: float, dir: float, foot: float, n: int, z1: float, z0: float, o: Dictionary = {}) -> void:
	var high: float = float(o.get("high", HIGH))
	var tone: float = float(o.get("tone", 1.0))
	var lit: float = float(o.get("lit", 0.5))
	var few: float = float(o.get("few", 0.3))
	var deep: float = 44.0
	var top: float = foot - high * float(n)
	var at := func(q: float) -> float: return x - dir * q      # 면에서 안으로 q 만큼 들어간 x
	var box := func(q0: float, y0: float, za: float, q1: float, y1: float, zb: float, mat: int, opt: Dictionary) -> void:
		k.block(Vector3(minf(at.call(q0), at.call(q1)), y0, za), Vector3(maxf(at.call(q0), at.call(q1)), y1, zb), mat, opt)
	k.mass(Vector3(minf(at.call(0.0), at.call(deep)), top, z0), Vector3(maxf(at.call(0.0), at.call(deep)), foot, z1), {"sides": "r" if dir > 0.0 else "l", "tol": 5.0, "hollow": true})
	box.call(deep, top, z0, 5.0, foot, z1, Kit.M.PLAIN, flat(CAB * 0.3))
	for j in n:
		var y: float = foot - high * float(j)
		var d: RandomNumberGenerator = dice(Vector3(x, y, z0))
		var z: float = z0
		var shade: float = 1.0
		while z < z1 - 4.0:
			var e: float = minf(z1, z + RACK)
			if d.randf() < 0.22:
				shade = d.randf_range(0.78, 1.18)
			box.call(5.4, y - 70.0, z + 0.7, 3.4, y - 2.0, e - 0.7, Kit.M.PLAIN, flat(CAB * tone * shade))
			if d.randf() < few:
				var h: float = [y - 60.0, y - 60.0, y - 38.0][d.randi() % 3]
				k.put(Kit.S.BOX, Vector3(at.call(3.0), h, z + 6.0 + d.randf_range(0.0, 6.0)), Vector3(0.5, 0.8, d.randf_range(2.0, 4.0)), Kit.M.GLOW, {"tint": LIT, "b": Vector4(lit * d.randf_range(0.6, 1.2), 0.0, 0.0, 0.0), "takes": false})
			z = e
		if j > 0:
			box.call(5.4, y, z0, 0.0, y + 6.0, z1, Kit.M.PLAIN, flat(CAB * tone * 1.5))
			for q in [y - 34.0, y - 18.0]:
				box.call(1.8, float(q) - 0.9, z0, 0.0, float(q) + 0.9, z1, Kit.M.PLAIN, flat(CAB * tone * 1.3))
			var u: float = z0 + 20.0
			while u < z1:
				box.call(1.8, y - 34.0, u - 0.9, 0.0, y, u + 0.9, Kit.M.PLAIN, flat(CAB * tone * 1.3))
				u += 64.0
	box.call(5.4, top, z0, 0.0, top + 6.0, z1, Kit.M.PLAIN, flat(CAB * tone * 1.5))
	k.close()

# 통로의 끝. 빛나는 유리벽이다. 틀이 유리를 세 칸으로 나눈다. power 는 통로로 나오는 빛, glow 는 유리의 밝기다.
func aisle_end(x0: float, x1: float, top: float, foot: float, z: float, power: float, glow: float, group: int, o: Dictionary = {}) -> void:
	var was: String = k.zone
	k.zone = "lane"
	k.card(z)
	k.block(Vector3(x0 - 60.0, top - 60.0, z - 10.0), Vector3(x1 + 60.0, foot, z - 2.0), Kit.M.PLAIN, flat(CAB * 0.8))
	k.block(Vector3(x0, top, z - 2.0), Vector3(x1, foot, z), Kit.M.GLOW, {"tint": LIT, "b": Vector4(glow, 0.0, 0.0, 0.0), "takes": false})
	for q in [0.38, 0.70]:
		var y: float = lerpf(top, foot, float(q))
		k.block(Vector3(x0, y - 3.0, z - 1.0), Vector3(x1, y + 3.0, z + 2.0), Kit.M.PLAIN, flat(CAB))
	k.uncard()
	k.zone = was
	k.rect_light(Vector3((x0 + x1) * 0.5, (top + foot) * 0.5, z + 6.0), Vector3((x1 - x0) * 0.48, 0.0, 0.0), Vector3(0.0, (foot - top) * 0.48, 0.0), Vector3(0.0, float(o.get("dip", 0.06)), 1.0).normalized(), ICE, power, 62.0, 88.0, group)

# ── 유리 칸막이 ─────────────────────────────────────────────

# 벽에 낸 큰 창. 벽의 두께와 틀을 짓는다. of 는 벽의 덩어리 번호, r 은 구멍, posts 는 세로 틀의 x, bars 는 가로 틀의 y 다. 가로 틀이 세로 틀보다 굵다.
# o: thick(벽의 두께 40), wide(세로 틀의 반 너비 3.2), tall(가로 틀의 반 높이 5), sill(false 면 바닥까지 뚫려 있어 창턱이 없다)
func glazing(of: int, r: Rect2, z: float, posts: Array, bars: Array, o: Dictionary = {}) -> void:
	var thick: float = float(o.get("thick", 40.0))
	var a: Vector2 = r.position
	var b: Vector2 = r.end
	var w: float = float(o.get("wide", 3.2))
	var h: float = float(o.get("tall", 5.0))
	k.face(of, "r", Vector3(a.x - 6.0, a.y, z - thick), Vector3(a.x, b.y, z - 1.6))
	k.face(of, "l", Vector3(b.x, a.y, z - thick), Vector3(b.x + 6.0, b.y, z - 1.6))
	if bool(o.get("sill", true)):
		k.face(of, "t", Vector3(a.x, b.y, z - thick), Vector3(b.x, b.y + 6.0, z - 1.6))
	k.card(z + 2.0)
	var skin_: Dictionary = {"tint": FRAME, "wear": 0.12, "r": 0.4, "b": Vector4(0.4, 0.0, 0.0, 0.6)}
	for e in [[a.x - 3.0, a.x + w * 2.0], [b.x - w * 2.0, b.x + 3.0]]:
		k.block(Vector3(float(e[0]), a.y - 3.0, z - 8.0), Vector3(float(e[1]), b.y + 3.0, z + 2.0), Kit.M.PAINT, skin_)
	for x in posts:
		k.block(Vector3(float(x) - w, a.y, z - 8.0), Vector3(float(x) + w, b.y, z + 1.0), Kit.M.PAINT, skin_)
	k.block(Vector3(a.x, a.y - 3.0, z - 8.0), Vector3(b.x, a.y + h, z + 2.0), Kit.M.PAINT, skin_)
	if bool(o.get("sill", true)):
		k.block(Vector3(a.x, b.y - h, z - 8.0), Vector3(b.x, b.y + 3.0, z + 2.0), Kit.M.PAINT, skin_)
	for y in bars:
		k.block(Vector3(a.x, float(y) - h, z - 8.0), Vector3(b.x, float(y) + h, z + 1.6), Kit.M.PAINT, skin_)
	k.uncard()

# 유리문 한 짝의 틀과 손잡이. dir 이 1 이면 손잡이가 오른쪽에 있다.
func leaf(x0: float, x1: float, top: float, foot: float, z: float, dir: float) -> void:
	k.card(z)
	var skin_: Dictionary = {"tint": FRAME * 1.2, "wear": 0.12, "r": 0.3, "b": Vector4(0.4, 0.0, 0.0, 0.6)}
	for e in [[x0, x0 + 3.2], [x1 - 3.2, x1]]:
		k.block(Vector3(float(e[0]), top, z - 3.0), Vector3(float(e[1]), foot, z), Kit.M.PAINT, skin_)
	for e in [[top, top + 4.0], [foot - 9.0, foot - SOLE]]:
		k.block(Vector3(x0, float(e[0]), z - 3.0), Vector3(x1, float(e[1]), z), Kit.M.PAINT, skin_)
	var x: float = x1 - 8.0 if dir > 0.0 else x0 + 8.0
	rod(Vector3(x, foot - 52.0, z + 3.0), Vector3(x, foot - 24.0, z + 3.0), 1.3, FRAME * 4.0)
	k.uncard()

# ── 열람대 ─────────────────────────────────────────────────

# 서서 쓰는 긴 열람대. 윗판이 앞으로 조금 나와 있고 밑은 어두운 함이다. seams 는 함의 이음매 x 다. 앞에 발을 올리는 봉이 지난다.
func counter(x0: float, x1: float, top: float, foot: float, z1: float, z0: float, seams: Array) -> void:
	k.mass(Vector3(x0, top, z0), Vector3(x1, foot, z1), {"sides": "tlr", "tol": 6.0})
	k.block(Vector3(x0, top, z0), Vector3(x1, top + 3.2, z1), Kit.M.PLAIN, {"tint": TOPS, "r": 0.8, "takes": true, "b": Vector4(0.0, 0.7, 0.0, 0.0)})
	k.block(Vector3(x0 + 3.0, top + 3.0, z0 + 3.0), Vector3(x1 - 3.0, foot - 5.0, z1 - 2.6), Kit.M.PLAIN, {"tint": CAB * 1.2, "r": 0.5, "takes": true, "b": Vector4(0.0, 0.5, 0.0, 0.0)})
	k.block(Vector3(x0 + 6.0, foot - 5.4, z0 + 6.0), Vector3(x1 - 6.0, foot + 0.4, z1 - 6.0), Kit.M.PLAIN, black())
	for e in seams:
		k.block(Vector3(float(e) - 0.6, top + 3.0, z1 - 4.0), Vector3(float(e) + 0.6, foot - 5.0, z1 - 2.3), Kit.M.PLAIN, black())
	k.close()

# 열람 단말. 받침 위에 화면이 서 있고 앞에 자판이 놓인다. at 은 받침이 놓인 자리, power 가 0 이면 꺼져 있다. 화면의 빛이 판과 바닥에 떨어진다.
func reader(at: Vector3, power: float, group: int, o: Dictionary = {}) -> void:
	var w: float = float(o.get("w", 21.0))
	var h: float = float(o.get("h", 27.0))
	var y1: float = at.y - 6.0
	var y0: float = y1 - h
	var d: RandomNumberGenerator = dice(at)
	var was: String = k.zone
	k.zone = "lit"      # 뒤의 것은 가라앉아 그려져서 화면이 종이처럼 보인다. 자리를 따로 두어 둘레에 번지는 빛을 얹는다(look.json 의 lit)
	k.card(at.z)
	k.block(Vector3(at.x - 8.0, at.y - 1.4, at.z - 6.0), Vector3(at.x + 8.0, at.y, at.z + 4.0), Kit.M.PLAIN, flat(CAB))
	k.block(Vector3(at.x - 1.6, y1 - 4.0, at.z - 5.0), Vector3(at.x + 1.6, at.y, at.z - 3.0), Kit.M.PLAIN, flat(CAB))
	k.block(Vector3(at.x - w, y0, at.z - 3.0), Vector3(at.x + w, y1, at.z), Kit.M.PLAIN, flat(CAB * 0.7, {"r": 0.8}))
	if power <= 0.0:
		k.block(Vector3(at.x - w + 1.3, y0 + 1.3, at.z - 1.0), Vector3(at.x + w - 1.3, y1 - 1.3, at.z + 0.4), Kit.M.PLAIN, flat(DARK3 * 1.3))
	else:
		k.block(Vector3(at.x - w + 1.3, y0 + 1.3, at.z - 1.0), Vector3(at.x + w - 1.3, y1 - 1.3, at.z + 0.4), Kit.M.GLOW, {"tint": LIT, "b": Vector4(0.06 * power, 0.0, 0.0, 0.0), "takes": false})
		var y: float = y0 + 4.6
		while y < y1 - 3.0:
			var a: float = at.x - w + 4.0 + (5.0 if d.randf() < 0.3 else 0.0)
			k.block(Vector3(a, y - 0.7, at.z), Vector3(minf(a + d.randf_range(8.0, 31.0), at.x + w - 4.0), y + 0.8, at.z + 0.7), Kit.M.GLOW, {"tint": LIT, "b": Vector4(0.52 * power, 0.0, 0.0, 0.0), "takes": false})
			y += 4.0
	k.uncard()
	k.zone = was
	k.block(Vector3(at.x - 11.0, at.y - 1.2, at.z + 9.0), Vector3(at.x + 11.0, at.y, at.z + 17.0), Kit.M.PLAIN, flat(CAB * 0.8))
	if power > 0.0:
		k.rect_light(Vector3(at.x, (y0 + y1) * 0.5, at.z + 2.4), Vector3(w - 2.0, 0.0, 0.0), Vector3(0.0, h * 0.42, 0.0), Vector3(0.0, 0.50, 0.87), ICE, float(o.get("cast", 26.0)) * power, 60.0, 88.0, group)

# 서서 쓰는 자리의 높은 의자
func stool(x: float, foot: float, z: float, high: float = 27.0) -> void:
	k.card(z)
	disc_flat(Vector3(x, foot - 0.8, z), 8.0, 0.8, CAB * 0.8)
	k.bar(Kit.S.CYL, Vector3(x, foot - 1.0, z), Vector3(x, foot - high, z), 1.2, 1.2, Kit.M.PLAIN, flat(CAB))
	disc_flat(Vector3(x, foot - high - 1.4, z), 8.4, 1.6, CAB * 0.9)
	disc_flat(Vector3(x, foot - 11.0, z), 5.6, 0.6, CAB)
	k.uncard()

# 위를 보는 둥근 판
func disc_flat(at: Vector3, r: float, half: float, tint: Color) -> void:
	k.put(Kit.S.CYL, at, Vector3(r, half, r), Kit.M.PLAIN, flat(tint))

# ── 발판 ───────────────────────────────────────────────────

# 열람대 위를 건너는 배선 다리. 바닥에서 올라온 납작한 함 둘이 판을 떠받치고, 케이블은 그 함 속으로 올라와 판 밑의 홈을 지난다. y 는 밟는 윗면이다.
# o: drop(판 밑에서 열람대로 내려가는 선 [x, 끝의 y, 끝의 z] 들), feed([케이블이 천장에서 내려오는 x, 천장의 높이]. 넓적한 사다리를 타고 내려와 판의 뒤쪽 홈으로 들어간다)
func bridge(x0: float, x1: float, y: float, foot: float, o: Dictionary = {}) -> void:
	const Z0: float = -62.0
	const Z1: float = 6.4
	var was: int = k._p.size()
	_deck(x0, x1, y, Z0, Z1, {"solid": true})
	settle(was)
	k.solid(Vector3(x0 + 5.0, y + 5.0, Z0 + 3.0), Vector3(x1 - 5.0, y + 17.0, Z1 - 6.0), Kit.M.PLAIN, {"tint": CAB * 0.8, "r": 0.6, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 0.5)}, {"sides": "lrb"})
	for e in [[x0 + 12.0, 1.0], [x1 - 28.0, -1.0]]:
		var a: float = float(e[0])
		k.mass(Vector3(a, y + 16.0, Z0 + 8.0), Vector3(a + 16.0, foot, Z1 - 12.0), {"sides": "lr", "tol": 4.0})
		k.block(Vector3(a, y + 16.0, Z0 + 8.0), Vector3(a + 16.0, foot - 5.0, Z1 - 12.6), Kit.M.PLAIN, {"tint": CAB, "r": 1.0, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 0.0)})
		k.block(Vector3(a + 1.6, foot - 5.4, Z0 + 10.0), Vector3(a + 14.4, foot + 0.4, Z1 - 15.0), Kit.M.PLAIN, black())
		k.block(Vector3(a + 2.0, y + 24.0, Z1 - 13.0), Vector3(a + 14.0, foot - 12.0, Z1 - 12.0), Kit.M.PLAIN, flat(CAB * 1.24, {"r": 0.6}))      # 점검 문
		k.block(Vector3(a + 11.0, y + 74.0, Z1 - 12.4), Vector3(a + 12.4, y + 84.0, Z1 - 11.2), Kit.M.PLAIN, flat(CAB * 2.6))
		k.close()
		var inner: float = a + 16.0 if float(e[1]) > 0.0 else a      # 다리와 판이 만나는 모서리를 받치는 빗살
		for z in [Z0 + 12.0, Z1 - 16.0]:
			k.card(float(z))
			bar(Vector3(inner - 2.0 * float(e[1]), y + 42.0, float(z)), Vector3(inner + 24.0 * float(e[1]), y + 15.0, float(z)), 2.2, 2.6, CAB * 1.1)
			k.uncard()
	for e in o.get("drop", []):      # 판 밑에서 열람대로 내려가는 선 [x, 끝의 y, 끝의 z]
		for i in 3:
			var from := Vector3(float(e[0]) + 4.0 * (float(i) - 1.0), y + 16.0, Z0 + 1.0)
			var to := Vector3(float(e[0]) + 14.0 + 2.0 * float(i), float(e[1]), float(e[2]))
			k.card(Z0 - 1.0)
			p.sag(from, Vector3(to.x, to.y, Z0 - 1.0), 6.0 + 3.0 * float(i), 0.8, CORD * 0.7)
			k.uncard()
	p.railing(x0 + 1.0, x1 - 1.0, y, Z0 + 3.0, 33.0, 62.0, Color(0.024, 0.028, 0.038), 1.2, true)
	if o.has("feed"):
		var q: float = float(o["feed"][0])
		var up: float = float(o["feed"][1])
		var d: RandomNumberGenerator = dice(Vector3(q, y, up))
		k.card(Z0 - 3.0)
		for s in [-1.0, 1.0]:
			k.block(Vector3(q + 6.4 * float(s) - 0.9, up, Z0 - 6.0), Vector3(q + 6.4 * float(s) + 0.9, y + 8.0, Z0 - 3.0), Kit.M.PLAIN, flat(CAB * 1.2))
		var v: float = up + 14.0
		while v < y:
			k.block(Vector3(q - 5.6, v - 0.8, Z0 - 6.0), Vector3(q + 5.6, v + 0.8, Z0 - 4.6), Kit.M.PLAIN, flat(CAB * 1.2))
			v += 23.0
		for i in 4:
			var c: float = q - 4.0 + 2.5 * float(i)
			k.bar(Kit.S.CYL, Vector3(c, up, Z0 - 3.0), Vector3(c + d.randf_range(-0.8, 0.8), y + 6.0, Z0 - 3.0), 1.0, 1.0, Kit.M.RUBBER, {"tint": CORD * d.randf_range(0.7, 1.8)})
		k.uncard()

# ── 이중 바닥과 천장 ─────────────────────────────────────────

# 이중 바닥. 600 mm 판을 다리로 받쳐 띄우고, 밑의 빈 데로 케이블 바구니가 지난다. 화면 쪽에서는 판의 단면과 다리와 바구니가 보인다. 돌려주는 것은 바닥의 덩어리 번호다.
# lines 는 바구니마다 [왼쪽 x, 오른쪽 x, 바닥에서 내려온 깊이, z, 왼쪽 끝의 가닥 수, 오른쪽 끝의 가닥 수] 다.
# o: tone(판의 밝기), deep(빈 데의 깊이 58)
func data_floor(x0: float, x1: float, ground: float, back: float, edge: float, lines_: Array, o: Dictionary = {}) -> int:
	var deep: float = float(o.get("deep", 58.0))
	var tone: float = float(o.get("tone", 1.0))
	var top: Dictionary = {"tint": Color(0.168, 0.190, 0.242) * tone, "b": Vector4(38.0, 38.0, 0.30, -0.5), "r": 0.0, "takes": true, "seed": 71}
	var m: int = _open(Vector3(x0, ground, back - 2.0), Vector3(x1, ground + 7.0, edge), {"sides": "t", "look": "floor"})
	k.block(Vector3(x0, ground, back - 2.0), Vector3(x1, ground + 7.0, edge), Kit.M.TILE, top)
	lip(x0, x1, ground - 0.15, 3.0, edge + 0.3, 0.14)
	_shut()
	k.card(edge - 3.0)
	k.block(Vector3(x0, ground + 7.0, edge - 7.0), Vector3(x1, ground + 10.4, edge - 3.0), Kit.M.PLAIN, flat(CAB * 0.9))
	k.uncard()
	# 다리. 간격은 판 두 장이고 굵은 다리와 가는 다리가 섞여 있다
	var d: RandomNumberGenerator = dice(Vector3(x0, ground, edge))
	k.card(edge - 8.0)
	var x: float = x0 + 30.0
	while x < x1:
		k.block(Vector3(x - 1.3, ground + 10.0, edge - 10.0), Vector3(x + 1.3, ground + deep, edge - 7.6), Kit.M.PLAIN, flat(CAB * 1.1))
		k.block(Vector3(x - 4.0, ground + deep - 2.0, edge - 13.0), Vector3(x + 4.0, ground + deep, edge - 5.0), Kit.M.PLAIN, flat(CAB))
		x += 38.0 * float(2 + int(d.randi() % 3))
	k.uncard()
	for e in lines_:
		_basket(float(e[0]), float(e[1]), ground + float(e[2]), float(e[3]), int(e[4]), int(e[5]))
	return m

# 이중 바닥 밑을 지나는 케이블 바구니. y 는 바구니의 바닥, z 는 앞면이다. 가닥은 n0 에서 n1 로 늘거나 준다.
func _basket(x0: float, x1: float, y: float, z: float, n0: int, n1: int) -> void:
	k.card(z)
	k.block(Vector3(x0, y - 1.2, z - 24.0), Vector3(x1, y + 0.4, z), Kit.M.PLAIN, flat(CAB))
	k.block(Vector3(x0, y - 7.0, z - 1.4), Vector3(x1, y - 5.8, z), Kit.M.PLAIN, flat(CAB * 1.2))
	var x: float = x0 + 6.0
	while x < x1:
		k.block(Vector3(x - 0.6, y - 7.0, z - 1.4), Vector3(x + 0.6, y, z), Kit.M.PLAIN, flat(CAB * 1.2))
		x += 38.0
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z))
	var n: int = maxi(n0, n1)
	for i in n:
		var r: float = d.randf_range(1.3, 2.3)
		var t: float = (float(i) + 1.0 - float(mini(n0, n1))) / maxf(1.0, float(n - mini(n0, n1))) if i >= mini(n0, n1) else 0.0
		var a: float = x0
		var b: float = x1
		if t > 0.0 and n1 > n0:
			a = lerpf(x0, x1, t * 0.86)
		elif t > 0.0:
			b = lerpf(x1, x0, t * 0.86)
		var h: float = y - 2.0 - r - 3.2 * float(i / 3) - d.randf_range(0.0, 1.0)
		k.bar(Kit.S.CYL, Vector3(a, h, z - 4.0 - 6.0 * float(i % 3)), Vector3(b, h, z - 4.0 - 6.0 * float(i % 3)), r, r, Kit.M.RUBBER, {"tint": CORD * d.randf_range(0.6, 1.7)})
	k.uncard()

# 이중 바닥이 놓인 콘크리트. 거의 검게 둔다.
func bed(x0: float, x1: float, y: float, y1: float, back: float, edge: float) -> void:
	k.solid(Vector3(x0, y, back), Vector3(x1, y + 12.0, edge), Kit.M.PLAIN, {"tint": CAB * 0.9, "r": 0.0, "takes": false, "b": Vector4(0.0, 0.6, 0.0, 0.0)}, {"sides": "t"})
	k.block(Vector3(x0, y - 80.0, back - 6.0), Vector3(x1, y + 4.0, back), Kit.M.PLAIN, flat(CAB * 0.4))
	_core(Vector3(x0, y + 3.0, back), Vector3(x1, y1, edge - 1.0), Kit.M.CONCRETE, {"tint": Color(0.030, 0.034, 0.045), "b": Vector4(236.0, 128.0, 0.8, 0.8), "seed": 45})

# 천장판. 어두운 흡음판이 길게 이어지고 판과 판 사이에 골이 있다. 단면 위는 어둠으로 채운다. y 는 아랫면이다.
func ceiling(x0: float, x1: float, y: float, back: float, edge: float, tone: float = 1.0) -> void:
	k.solid(Vector3(x0, y - 26.0, back - 30.0), Vector3(x1, y, edge), Kit.M.PLAIN, {"tint": SHELL * 0.55 * tone, "r": 0.0, "takes": true, "b": Vector4(0.0, 0.6, 0.0, 0.0)}, {"sides": "b"})
	_core(Vector3(x0, y - 270.0, back - 30.0), Vector3(x1, y - 22.0, edge - 5.0), Kit.M.CONCRETE, {"tint": Color(0.034, 0.039, 0.052), "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})

# 벽에 난 구멍 너머의 작은 방. 뒷벽과 옆벽과 바닥을 세우고 보이지 않는 천장으로 빛을 가둔다. front 는 앞 벽의 뒷면, back 은 뒷벽의 앞면이다. rear 가 거짓이면 뒷벽을 짓지 않는다.
func annex(x0: float, x1: float, foot: float, tall: float, front: float, back: float, tone: float, rear: bool = true, with_: int = -1) -> void:
	var skin_: Dictionary = {"tint": SHELL * tone, "r": 0.0, "takes": true, "b": Vector4(0.0, 0.6, 0.0, 0.0)}
	var up: float = foot - tall
	if rear:
		k.block(Vector3(x0 - 10.0, up, back - 6.0), Vector3(x1 + 10.0, foot + 2.0, back), Kit.M.PLAIN, skin_)
	k.solid(Vector3(x0 - 8.0, up, back), Vector3(x0, foot, front), Kit.M.PLAIN, skin_, {"sides": "r"})
	k.solid(Vector3(x1, up, back), Vector3(x1 + 8.0, foot, front), Kit.M.PLAIN, skin_, {"sides": "l"})
	k.unseen()
	k.block(Vector3(x0 - 8.0, up - 8.0, back - 6.0), Vector3(x1 + 8.0, up, front), Kit.M.PLAIN, skin_)
	k.unfold()
	k.solid(Vector3(x0, foot, back), Vector3(x1, foot + 7.0, front + 38.4), Kit.M.TILE, {"tint": Color(0.168, 0.190, 0.242), "b": Vector4(38.0, 38.0, 0.30, -0.5), "r": 0.0, "takes": true, "seed": 71}, {"sides": "t", "look": "floor", "with": with_})

# 천장에 묻힌 긴 등. at 은 유리의 가운데, half 는 반 길이다. power 가 0 이면 꺼진 유리만 남는다.
func recessed(at: Vector3, half: float, power: float, group: int, o: Dictionary = {}) -> void:
	k.card(at.z + 9.0)
	k.block(at - Vector3(half + 5.0, 3.0, 9.0), at + Vector3(half + 5.0, 4.0, 9.6), Kit.M.PLAIN, flat(CAB))
	k.block(at - Vector3(half, 1.0, 7.0), at + Vector3(half, 9.0, 9.0), Kit.M.GLOW if power > 0.0 else Kit.M.PLAIN, {"tint": LIT if power > 0.0 else CAB * 1.6, "b": Vector4(float(o.get("glass", 0.26)) if power > 0.0 else 0.0, 0.0, 0.0, 0.0), "takes": false})
	k.uncard()
	if power > 0.0:
		k.rect_light(at + Vector3(0.0, 11.0, 0.0), Vector3(half, 0.0, 0.0), Vector3(0.0, 0.0, 6.0), Vector3(0.0, 1.0, float(o.get("lean", -0.2))).normalized(), ICE, power, float(o.get("inner", 56.0)), float(o.get("outer", 82.0)), group)
