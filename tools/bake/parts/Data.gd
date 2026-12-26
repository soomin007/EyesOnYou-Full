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
const SIGN: Color = Color(0.80, 0.86, 0.98)          # 벽 글씨. 벽판의 네 배쯤 밝아야 어두운 복도에서 읽힌다
const TOPS: Color = Color(0.300, 0.330, 0.400)       # 열람대의 윗판
const DARK3: Color = Color(0.016, 0.019, 0.027)
const CORD: Color = Color(0.034, 0.039, 0.053)       # 케이블
const HIGH: float = 92.0                             # 쌓은 랙의 한 층
const RACK: float = 19.0
const WIDE: float = 25.6                             # 장비가 앞으로 보이는 랙 한 대의 너비(800 mm)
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

# 장비를 채운 랙 한 대의 앞면. 문틀 속에 장비가 층층이 누워 있고, 켜진 장비마다 작은 등이 한 줄씩 있다.
# 세로 골만 늘어선 면은 책꽂이로 읽힌다. 가로로 누운 장비와 등이 보여야 서버로 읽힌다. 다만 골이 진하면 앞에 선 인물이 묻히므로 장비와 골의 밝기를 가깝게 둔다.
# a 와 e 는 랙의 양옆, y 는 그 층의 바닥, z 는 문틀의 앞면이다. on 은 등이 켜진 장비의 몫, lit 은 등의 밝기다.
func servers(a: float, e: float, y: float, z: float, tint: Color, on: float, lit: float, d: RandomNumberGenerator) -> void:
	k.block(Vector3(a + 0.35, y - 70.0, z - 4.0), Vector3(e - 0.35, y - 2.0, z), Kit.M.PLAIN, flat(tint))
	k.block(Vector3(a + 2.4, y - 66.0, z - 3.0), Vector3(e - 2.4, y - 6.0, z + 0.2), Kit.M.PLAIN, flat(tint * 0.72))
	var u: float = y - 65.0
	var dy: float = d.randf_range(0.0, 3.0)      # 장비의 줄이 옆 랙과 나란하면 방을 가로지르는 줄로 보인다
	var most: int = d.randi() % 4      # 한 랙에는 같은 장비가 몰려 있다
	while u < y - 10.0:
		var h: float = minf(float([7.2, 7.2, 10.4, 14.0][d.randi() % 4]) + dy, y - 6.6 - u)
		dy = 0.0
		k.block(Vector3(a + 2.8, u, z - 2.0), Vector3(e - 2.8, u + h, z + 0.6), Kit.M.PLAIN, flat(tint * d.randf_range(0.90, 1.06)))
		if d.randf() < on:
			var at: float = u + minf(h * 0.5, 4.4)
			var m: float = lit * d.randf_range(0.35, 1.15)
			match most if d.randf() < 0.75 else d.randi() % 4:      # 왼쪽 끝의 등, 오른쪽 끝의 등, 저장 장치에 늘어선 등, 가운데의 짧은 등
				0:
					_led(a + 5.0, at, z, d.randf_range(0.9, 2.6), m)
				1:
					_led(e - 9.6, at, z, d.randf_range(0.9, 2.0), m)
				2:
					for i in 5:
						if d.randf() < 0.8:
							_led(a + 5.0 + (e - a - 12.0) * 0.25 * float(i), at, z, 0.7, m * 0.62)
				_:
					_led(lerpf(a, e, d.randf_range(0.35, 0.6)), at, z, d.randf_range(0.9, 2.4), m)
		u += h + 1.3

func _led(x: float, y: float, z: float, r: float, m: float) -> void:
	k.put(Kit.S.BOX, Vector3(x + r, y, z + 0.9), Vector3(r, 0.7, 0.4), Kit.M.GLOW, {"tint": LIT, "b": Vector4(m, 0.0, 0.0, 0.0), "takes": false})

# 층층이 쌓은 랙을 앞에서 본 면. 층마다 앞에 난간 달린 복도가 있다. z 는 복도의 앞 끝이고 랙의 문은 WALK 만큼 뒤에 있다. gaps 는 통로가 뚫린 [왼쪽, 오른쪽] 들이다.
# o: lit(켜진 표시등의 밝기 0.5), few(등이 켜진 장비의 몫 0.85), tone(칠의 밝기), high(한 층의 높이), rail(난간을 그릴지)
func stack_front(x0: float, x1: float, foot: float, n: int, z: float, gaps: Array = [], o: Dictionary = {}) -> void:
	var high: float = float(o.get("high", HIGH))
	var tone: float = float(o.get("tone", 1.0))
	var lit: float = float(o.get("lit", 0.5))
	var few: float = float(o.get("few", 0.85))
	var top: float = foot - high * float(n)
	for s in _spans(x0, x1, gaps):
		var a: float = float(s[0])
		var b: float = float(s[1])
		k.card(z - WALK)
		k.block(Vector3(a, top, z - WALK - 60.0), Vector3(b, foot, z - WALK - 3.0), Kit.M.PLAIN, black({"tint": CAB * tone * 0.40, "b": Vector4.ZERO}))
		for j in n:
			var y: float = foot - high * float(j)
			var d: RandomNumberGenerator = dice(Vector3(a, y, z))
			var x: float = a
			var shade: float = 1.0
			while x < b - 4.0:
				var e: float = x + WIDE
				if b - e < WIDE * 0.6:      # 끝에 남은 자투리는 마지막 랙에 붙인다
					e = b
				if d.randf() < 0.22:
					shade = d.randf_range(0.88, 1.10)
				servers(x, e, y, z - WALK, CAB * tone * shade, few, lit, d)
				x = e
		k.uncard()
		k.card(z)
		for j in range(1, n + 1):
			var y: float = foot - high * float(j)
			k.block(Vector3(a, y, z - WALK), Vector3(b, y + 6.0, z), Kit.M.PLAIN, flat(CAB * tone * 1.15))
			if j == n or not bool(o.get("rail", true)):
				continue
			k.block(Vector3(a, y - 34.9, z - 1.8), Vector3(b, y - 33.1, z), Kit.M.PLAIN, flat(CAB * tone * 0.85))      # 난간은 한 줄만 두고 문과 비슷한 빛깔로 칠한다. 뒤의 것에 자잘한 줄이 많으면 인물이 묻힌다
			var x: float = a + 14.0
			var d: RandomNumberGenerator = dice(Vector3(b, y, z))
			while x < b:
				k.block(Vector3(x - 0.9, y - 34.0, z - 1.8), Vector3(x + 0.9, y, z), Kit.M.PLAIN, flat(CAB * tone * 0.85))
				x += 78.0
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
				shade = d.randf_range(0.88, 1.10)
			box.call(5.4, y - 70.0, z + 0.7, 3.4, y - 2.0, e - 0.7, Kit.M.PLAIN, flat(CAB * tone * shade))
			for h in [62.0, 49.0, 36.0, 22.0]:      # 켜진 장비의 등
				if d.randf() < few:
					k.put(Kit.S.BOX, Vector3(at.call(3.0), y - float(h) + d.randf_range(-4.0, 4.0), z + 4.0 + d.randf_range(0.0, 8.0)), Vector3(0.5, 0.8, d.randf_range(1.2, 3.4)), Kit.M.GLOW, {"tint": LIT, "b": Vector4(lit * d.randf_range(0.4, 1.2), 0.0, 0.0, 0.0), "takes": false})
			z = e
		if j > 0:
			box.call(5.4, y, z0, 0.0, y + 6.0, z1, Kit.M.PLAIN, flat(CAB * tone * 1.5))
			box.call(1.8, y - 34.9, z0, 0.0, y - 33.1, z1, Kit.M.PLAIN, flat(CAB * tone * 0.9))
			var u: float = z0 + 20.0
			while u < z1:
				box.call(1.8, y - 34.0, u - 0.9, 0.0, y, u + 0.9, Kit.M.PLAIN, flat(CAB * tone * 0.9))
				u += 78.0
	box.call(5.4, top, z0, 0.0, top + 6.0, z1, Kit.M.PLAIN, flat(CAB * tone * 1.5))
	k.close()

# 통로의 끝. 위에 묻힌 등이 벽을 훑어 내리는 밝은 벽이다. 벽은 세 칸으로 나뉘고 위가 가장 밝다. power 는 통로로 나오는 빛, glow 는 벽을 훑는 빛이다.
func aisle_end(x0: float, x1: float, top: float, foot: float, z: float, power: float, glow: float, group: int, o: Dictionary = {}) -> void:
	var was: String = k.zone
	k.zone = "lane"
	k.card(z)
	k.block(Vector3(x0 - 60.0, top - 60.0, z - 10.0), Vector3(x1 + 60.0, foot, z - 2.0), Kit.M.PLAIN, flat(CAB * 0.8))
	k.block(Vector3(x0, top, z - 2.0), Vector3(x1, foot, z), Kit.M.PLAIN, {"tint": Color(0.46, 0.51, 0.62), "r": 0.0, "takes": false, "b": Vector4(0.0, 0.7, 0.0, 0.0)})
	for q in [0.38, 0.70]:
		var y: float = lerpf(top, foot, float(q))
		k.block(Vector3(x0, y - 3.0, z - 1.0), Vector3(x1, y + 3.0, z + 2.0), Kit.M.PLAIN, flat(CAB))
	k.uncard()
	k.zone = was
	k.rect_light(Vector3((x0 + x1) * 0.5, top + 4.0, z + 74.0), Vector3((x1 - x0) * 0.46, 0.0, 0.0), Vector3(0.0, 0.0, 12.0), Vector3(0.0, 0.72, -0.69).normalized(), ICE, glow, 60.0, 88.0, group)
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
		k.block(Vector3(a.x, b.y - h - 5.0, z - 8.0), Vector3(b.x, b.y + 3.0, z + 2.0), Kit.M.PAINT, skin_)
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
	k.solid(Vector3(x0, y, back), Vector3(x1, y + 12.0, edge), Kit.M.PLAIN, {"tint": CAB * 0.9, "r": 0.0, "takes": false, "b": Vector4(0.0, 0.6, 0.0, 0.0)}, {"sides": "t", "lip": false})
	k.block(Vector3(x0, y - 48.0, back - 6.0), Vector3(x1, y + 4.0, back), Kit.M.PLAIN, flat(CAB * 0.4))      # 바닥판 밑에서 멈춘다. 더 높이 세우면 바닥 위로 검은 턱이 솟는다
	_core(Vector3(x0, y, edge - 3.0), Vector3(x1, y1, edge), Kit.M.CONCRETE, {"tint": Color(0.030, 0.034, 0.045), "b": Vector4(236.0, 128.0, 0.8, 0.8), "seed": 45})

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

# 벽 글씨를 비추는 등. 벽에서 팔로 내민 가는 통이 아래의 글씨를 본다. x 와 y 는 통의 가운데, half 는 반 길이, z 는 벽의 앞면이다.
# 게임이 뒷벽을 가라앉히므로 칠만으로는 글씨가 벽보다 40쯤 밝을 뿐이다. 등을 달면 두 배로 벌어져 지나가며 읽힌다.
func sign_lamp(x: float, y: float, half: float, z: float, power: float, group: int) -> void:
	k.card(z + 26.0)
	for s in [-0.62, 0.62]:
		k.block(Vector3(x + half * float(s) - 1.0, y - 1.2, z), Vector3(x + half * float(s) + 1.0, y + 0.8, z + 22.0), Kit.M.PLAIN, flat(CAB))
	k.block(Vector3(x - half, y - 2.4, z + 20.0), Vector3(x + half, y + 1.6, z + 26.0), Kit.M.PLAIN, flat(CAB * 1.3))
	k.uncard()
	k.rect_light(Vector3(x, y + 2.6, z + 22.0), Vector3(half * 0.94, 0.0, 0.0), Vector3(0.0, 1.2, 1.8), Vector3(0.0, 0.83, -0.56).normalized(), ICE, power, 46.0, 78.0, group)

# ── 본실: 통로와 간선 ─────────────────────────────────────────

# 유리 너머로 곧게 들어가는 랙 통로. 양쪽이 층층이 쌓은 랙이고, 꼭대기 높이에 매단 등이 깊이마다 빛을 떨군다. x0 과 x1 은 통로의 양옆, z1 은 어귀, z0 은 끝이다. lamps 는 등마다 [z, 세기] 다.
# 바닥은 어둡고 무광이다. 밝거나 번들거리면 유리의 살과 랙의 모서리가 그것을 비스듬히 잘라, 흰 종이를 오린 세모로 보인다.
# o: tone(랙의 밝기 1.8), few, lit, end([통로로 나오는 빛, 끝 벽을 훑는 빛])
func canyon(x0: float, x1: float, foot: float, n: int, z1: float, z0: float, lamps: Array, group: int, o: Dictionary = {}) -> void:
	var side: Dictionary = {"few": float(o.get("few", 0.34)), "lit": float(o.get("lit", 0.45)), "tone": float(o.get("tone", 1.8))}
	var top: float = foot - HIGH * float(n)
	var end_: Array = o.get("end", [3.0, 6.0])
	stack_side(x0, 1.0, foot, n, z1, z0, side)
	stack_side(x1, -1.0, foot, n, z1, z0, side)
	aisle_end(x0 + 6.0, x1 - 6.0, top + 70.0, foot, z0, float(end_[0]), float(end_[1]), group)
	lane_floor(x0, x1, foot, z1, z0)
	var was: String = k.zone
	k.zone = "lane"
	for e in lamps:
		var z: float = float(e[0])
		var half: float = (x1 - x0) * 0.32
		var c: float = (x0 + x1) * 0.5
		k.card(z)
		k.block(Vector3(c - half - 3.0, top - 24.0, z - 14.0), Vector3(c + half + 3.0, top - 19.0, z), Kit.M.PLAIN, flat(CAB))
		k.block(Vector3(c - half, top - 19.0, z - 13.0), Vector3(c + half, top - 16.4, z - 1.0), Kit.M.GLOW, {"tint": LIT, "b": Vector4(0.30, 0.0, 0.0, 0.0), "takes": false})
		k.uncard()
		k.rect_light(Vector3(c, top - 14.0, z - 7.0), Vector3(half, 0.0, 0.0), Vector3(0.0, 0.0, 7.0), Vector3(0.0, 1.0, 0.10).normalized(), ICE, float(e[1]), 58.0, 86.0, group)
	k.zone = was

# 통로의 바닥. 판마다 줄눈만 옅게 보인다.
func lane_floor(x0: float, x1: float, foot: float, z1: float, z0: float) -> void:
	k.solid(Vector3(x0, foot, z0 - 4.0), Vector3(x1, foot + 8.0, z1), Kit.M.PLAIN, {"tint": CAB * 0.62, "r": 0.0, "takes": false, "b": Vector4(0.0, 0.8, 0.0, 0.0)}, {"sides": "t", "look": "floor"})

# 통로와 통로 사이에 선 랙 묶음. 복도 쪽으로 장비가 든 앞면이 층층이 보인다. on 은 등이 켜진 장비의 몫, lit 은 등의 밝기다.
func pod(x0: float, x1: float, foot: float, n: int, z: float, tone: float = 1.8, on: float = 0.8, lit: float = 0.42) -> void:
	var top: float = foot - HIGH * float(n)
	var d: RandomNumberGenerator = dice(Vector3(x0, top, z))
	k.card(z)
	k.block(Vector3(x0, top, z - 10.0), Vector3(x1, foot, z - 3.0), Kit.M.PLAIN, flat(CAB * tone * 0.45))
	for j in n:
		var y: float = foot - HIGH * float(j)
		k.block(Vector3(x0, y - HIGH + 5.0, z - 3.0), Vector3(x1, y - 71.0, z - 0.6), Kit.M.PLAIN, flat(CAB * tone * 0.86))      # 층과 층 사이의 케이블 통
	var x: float = x0
	while x < x1 - 4.0:
		var e: float = x + WIDE
		if x1 - e < WIDE * 0.6:
			e = x1
		for j in n:
			servers(x, e, foot - HIGH * float(j), z, CAB * tone * d.randf_range(0.92, 1.08), on, lit, d)
		x = e
	k.block(Vector3(x0 - 1.0, top - 2.0, z - 4.0), Vector3(x1 + 1.0, top + 5.0, z + 1.0), Kit.M.PLAIN, flat(CAB * tone * 1.1))
	k.uncard()

# 천장을 따라 모여 가는 케이블 간선. 오른쪽으로 갈수록 가닥이 늘어 굵어진다. x1 은 간선이 끝나는 x, y 는 맨 윗줄의 윗면, top 은 천장의 아랫면이다.
# layers 는 앞뒤로 나란한 묶음마다 [z, 가닥들] 이고, 가닥은 [나타나는 x, 온 곳, 굵기, 벽을 타고 오른 가닥이면 바닥의 높이] 다. 온 곳은 "s"(왼쪽 방에서 이어져 온 것), "c"(천장의 구멍), "w"(벽을 타고 오른 것) 가운데 하나다.
# at 은 간선을 받치는 걸이의 x 다. 걸이는 천장에서 내려온 봉과 간선 밑을 가로지르는 찬넬이다.
func trunk_line(x0: float, x1: float, y: float, top: float, layers: Array, at: Array) -> void:
	var rows: Array = []      # [나타나는 x, 그 가닥의 아랫면]
	for e in layers:
		var z: float = float(e[0])
		var d: RandomNumberGenerator = dice(Vector3(x1, y, z))
		var h: float = y
		var laid: Array = []
		for s in e[1]:
			var r: float = float(s[2])
			var q: float = h + r
			var o: Dictionary = {"tint": CORD * d.randf_range(1.8, 5.6), "r": 0.1}
			var bend: float = d.randf_range(24.0, 40.0)
			var x: float = x0 if str(s[1]) == "s" else float(s[0])
			laid.append([x, q, r, o, bend, str(s[1]), float(s[3]) if s.size() > 3 else 0.0])
			rows.append([x, q + r])
			h = q + r + d.randf_range(0.2, 0.9)
		k.card(z)
		for s in laid:
			k.bar(Kit.S.CYL, Vector3(float(s[0]) + (0.0 if s[5] == "s" else float(s[4])), float(s[1]), z), Vector3(x1, float(s[1]), z), float(s[2]), float(s[2]), Kit.M.RUBBER, s[3])
		k.uncard()
		for s in laid:      # 천장에서 내려오거나 벽을 타고 올라와 옆으로 눕는 데
			if s[5] == "s":
				continue
			var from: float = top - 6.0 if s[5] == "c" else float(s[6])
			var to: float = float(s[1])
			var way: float = 1.0 if from < to else -1.0
			k.card(z + 0.6)
			k.bar(Kit.S.CYL, Vector3(float(s[0]), from, z), Vector3(float(s[0]), to - way * float(s[4]), z), float(s[2]), float(s[2]), Kit.M.RUBBER, s[3])
			_elbow(Vector3(float(s[0]), to, z), way, float(s[4]), float(s[2]), s[3])
			k.uncard()
	var front: float = -INF
	var back: float = INF
	for e in layers:
		front = maxf(front, float(e[0]) + 10.0)
		back = minf(back, float(e[0]) - 8.0)
	for x in at:
		var low: float = y
		for r in rows:
			if float(r[0]) < float(x):
				low = maxf(low, float(r[1]))
		k.solid(Vector3(float(x) - 2.6, low + 0.6, back), Vector3(float(x) + 2.6, low + 5.6, front), Kit.M.PLAIN, flat(CAB * 1.3), {"sides": "b"})
		k.card(front)
		k.block(Vector3(float(x) - 1.0, top, front - 3.0), Vector3(float(x) + 1.0, low + 7.0, front - 1.0), Kit.M.PLAIN, flat(CAB * 1.1))
		k.block(Vector3(float(x) - 4.0, top, front - 6.0), Vector3(float(x) + 4.0, top + 2.0, front), Kit.M.PLAIN, flat(CAB))
		k.uncard()

# 위(way 1)나 아래(way -1)에서 온 가닥이 오른쪽으로 휘는 굽이. at 은 꺾이는 모서리다.
func _elbow(at: Vector3, way: float, bend: float, r: float, o: Dictionary) -> void:
	var d := Vector3(0.0, way, 0.0)
	var e := Vector3(1.0, 0.0, 0.0)
	var u: Vector3 = -e
	var v: Vector3 = d
	var h: float = (bend + r) * 0.5
	var opt: Dictionary = o.duplicate()
	opt["quat"] = Basis(u, v, u.cross(v)).get_rotation_quaternion()
	opt["a"] = Vector4(bend, r, 0.0, 0.0)
	k.put(Kit.S.ELBOW, at + (e - d) * bend + (u + v) * h, Vector3(h, h, r), Kit.M.RUBBER, opt)

# 바닥의 구멍에서 올라온 케이블이 타는 벽 사다리. x 는 가운데, half 는 반 너비, y 는 위 끝, z 는 가닥의 자리다.
func climb(x: float, half: float, y: float, foot: float, z: float) -> void:
	k.card(z - 4.0)
	for s in [-1.0, 1.0]:
		k.block(Vector3(x + half * float(s) - 1.2, y, z - 7.0), Vector3(x + half * float(s) + 1.2, foot, z - 4.0), Kit.M.PLAIN, flat(CAB * 1.4))
	var v: float = foot - 16.0
	while v > y:
		k.block(Vector3(x - half, v - 1.0, z - 7.0), Vector3(x + half, v + 1.0, z - 5.0), Kit.M.PLAIN, flat(CAB * 1.4))
		v -= 31.0
	k.uncard()
	k.solid(Vector3(x - half - 5.0, foot - 3.0, z - 10.0), Vector3(x + half + 5.0, foot, z + 8.0), Kit.M.PLAIN, flat(CAB * 0.9), {"sides": "t"})      # 바닥 구멍의 테

# 천장에서 봉으로 매단 케이블 선반에 판을 얹은 발판. y 는 밟는 윗면, top 은 천장의 아랫면, at 은 봉의 x 다. drop 은 간선에서 가닥이 내려오는 [x, 들어가는 쪽, 간선의 높이] 다.
func tray_deck(x0: float, x1: float, y: float, top: float, at: Array, drop: Array = []) -> void:
	const Z0: float = -66.0
	const Z1: float = 6.4
	var was: int = k._p.size()
	_deck(x0, x1, y, Z0, Z1, {"solid": true})
	settle(was)
	var d: RandomNumberGenerator = dice(Vector3(x0, y, x1))
	k.card(Z1 - 9.0)      # 선반의 앞 옆판과 그 밑으로 처진 가닥
	k.block(Vector3(x0 + 4.0, y + 6.0, Z1 - 12.0), Vector3(x1 - 4.0, y + 15.0, Z1 - 9.6), Kit.M.PLAIN, flat(CAB * 1.25, {"r": 0.6}))
	k.block(Vector3(x0 + 4.0, y + 14.0, Z1 - 12.0), Vector3(x1 - 4.0, y + 16.2, Z1 - 9.0), Kit.M.PLAIN, flat(CAB * 1.7))
	k.uncard()
	k.card(-30.0)
	k.block(Vector3(x0 + 4.0, y + 5.0, -34.0), Vector3(x1 - 4.0, y + 17.0, -32.0), Kit.M.PLAIN, black())
	for i in 5:
		var r: float = d.randf_range(1.5, 2.4)
		var a: float = x0 + d.randf_range(6.0, 16.0)
		var b: float = x1 - d.randf_range(6.0, 16.0)
		k.bar(Kit.S.CYL, Vector3(a, y + 17.4 + d.randf_range(0.0, 3.6), -30.0 - 2.0 * float(i)), Vector3(b, y + 17.4 + d.randf_range(0.0, 3.6), -30.0 - 2.0 * float(i)), r, r, Kit.M.RUBBER, {"tint": CORD * d.randf_range(0.7, 1.7)})
	k.uncard()
	for x in at:
		k.solid(Vector3(float(x) - 2.4, y + 21.6, Z0 - 4.0), Vector3(float(x) + 2.4, y + 26.0, Z1 - 3.0), Kit.M.PLAIN, flat(CAB * 1.4), {"sides": "lr"})
		for z in [Z0 - 2.0, Z1 - 5.0]:
			k.card(float(z))
			k.block(Vector3(float(x) - 1.1, top, float(z) - 1.1), Vector3(float(x) + 1.1, y + 28.0, float(z) + 1.1), Kit.M.PLAIN, flat(CAB * 0.9))
			k.block(Vector3(float(x) - 3.4, top, float(z) - 3.0), Vector3(float(x) + 3.4, top + 2.0, float(z) + 3.0), Kit.M.PLAIN, flat(CAB))
			k.uncard()
	p.railing(x0 + 1.0, x1 - 1.0, y, Z0 + 3.0, 33.0, 58.0, Color(0.024, 0.028, 0.038), 1.2, true)
	if not drop.is_empty():
		var c: float = float(drop[0])
		var way: float = float(drop[1])
		var from: float = float(drop[2])
		k.card(Z0 - 8.0)
		for i in 4:
			var r: float = d.randf_range(1.3, 2.1)
			var x: float = c + 5.2 * float(i)
			var q: float = Z0 - 8.0
			run([Vector3(x - way * 90.0, from + 4.6 * float(i), q), Vector3(x, from + 4.6 * float(i), q), Vector3(x, y + 13.0, q), Vector3(x + way * 60.0, y + 13.0, q)], r, {"bend": 26.0 + 3.0 * float(i), "mat": Kit.M.RUBBER, "tint": CORD * d.randf_range(0.7, 1.8), "b": Vector4.ZERO})
		k.uncard()

# 바퀴 달린 작업대. 높은 칸의 장비를 갈 때 통로로 밀고 들어가던 것을 복도에 세워 두었다. 밑의 선반에 빼 온 장비가 얹혀 있다. y 는 밟는 윗면이다.
func trolley(x0: float, x1: float, y: float, foot: float) -> void:
	const Z0: float = -58.0
	const Z1: float = 6.4
	var was: int = k._p.size()
	_deck(x0, x1, y, Z0, Z1, {"solid": true})
	for x in [x0 + 7.0, x1 - 7.0]:
		for z in [Z0 + 6.0, Z1 - 10.0]:
			k.block(Vector3(float(x) - 1.7, y + 5.0, float(z) - 1.7), Vector3(float(x) + 1.7, foot - 7.0, float(z) + 1.7), Kit.M.PLAIN, flat(CAB * 1.5))
			disc(Vector3(float(x), foot - 4.0, float(z)), 4.0, 1.6, Kit.M.RUBBER, {"tint": CORD * 0.6})
	for z in [Z0 + 6.0, Z1 - 10.0]:
		k.block(Vector3(x0 + 7.0, foot - 16.0, float(z) - 1.2), Vector3(x1 - 7.0, foot - 13.0, float(z) + 1.2), Kit.M.PLAIN, flat(CAB * 1.4))
	bar(Vector3(x0 + 8.0, foot - 16.0, Z0 + 6.0), Vector3(x1 - 8.0, y + 8.0, Z0 + 6.0), 1.6, 1.2, CAB * 1.2)
	settle(was)
	k.solid(Vector3(x0 + 9.0, foot - 15.0, Z0 + 8.0), Vector3(x1 - 9.0, foot - 13.4, Z1 - 12.0), Kit.M.PLAIN, flat(CAB * 1.1), {"sides": "t"})
	k.solid(Vector3(x0 + 26.0, foot - 27.0, -44.0), Vector3(x0 + 84.0, foot - 15.0, -14.0), Kit.M.PLAIN, flat(CAB * 1.8, {"r": 0.8}), {"sides": "tlr"})

# 벽에 붙은 단말. at 은 화면의 가운데, z 는 벽의 앞면이다.
func wall_screen(at: Vector3, w: float, h: float, power: float, group: int) -> void:
	var was: String = k.zone
	k.zone = "lit"
	k.card(at.z + 7.0)
	k.block(at + Vector3(-w - 3.0, -h - 3.0, 0.0), at + Vector3(w + 3.0, h + 3.0, 6.4), Kit.M.PLAIN, flat(CAB * 0.9, {"r": 0.8}))
	k.block(at + Vector3(-w, -h, 5.0), at + Vector3(w, h, 7.0), Kit.M.GLOW, {"tint": LIT, "b": Vector4(0.06 * power, 0.0, 0.0, 0.0), "takes": false})
	var d: RandomNumberGenerator = dice(at)
	var y: float = at.y - h + 4.0
	while y < at.y + h - 2.0:
		k.block(Vector3(at.x - w + 3.0, y - 0.8, at.z + 7.0), Vector3(at.x - w + 3.0 + d.randf_range(0.3, 0.92) * (w * 2.0 - 6.0), y + 0.8, at.z + 7.6), Kit.M.GLOW, {"tint": LIT, "b": Vector4(0.52 * power, 0.0, 0.0, 0.0), "takes": false})
		y += 4.0
	k.uncard()
	k.zone = was
	k.rect_light(at + Vector3(0.0, 0.0, 9.0), Vector3(w - 1.0, 0.0, 0.0), Vector3(0.0, h - 1.0, 0.0), Vector3(0.0, 0.40, 0.92), ICE, 22.0 * power, 60.0, 88.0, group)

# 닫힌 철문. 틀과 문짝과 좁은 창과 손잡이가 있다. z 는 벽의 앞면이다.
func steel_door(x0: float, x1: float, top: float, foot: float, z: float) -> void:
	k.card(z + 3.0)
	k.block(Vector3(x0 - 6.0, top - 6.0, z - 1.0), Vector3(x1 + 6.0, foot, z + 2.0), Kit.M.PLAIN, flat(FRAME * 1.1))
	k.block(Vector3(x0 - 0.8, top - 0.8, z + 1.6), Vector3(x1 + 0.8, foot, z + 2.2), Kit.M.PLAIN, black())
	k.block(Vector3(x0, top, z + 1.0), Vector3(x1, foot - 2.0, z + 3.0), Kit.M.PAINT, {"tint": SHELL * 0.72, "wear": 0.12, "r": 0.6, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true})
	k.block(Vector3(x0 + 12.0, top + 14.0, z + 2.6), Vector3(x0 + 22.0, top + 44.0, z + 3.4), Kit.M.PLAIN, black())
	k.block(Vector3(x1 - 12.0, foot - 48.0, z + 3.0), Vector3(x1 - 7.0, foot - 40.0, z + 4.4), Kit.M.PLAIN, flat(CAB * 2.2))
	k.block(Vector3(x1 - 20.0, foot - 45.4, z + 4.0), Vector3(x1 - 8.0, foot - 43.0, z + 5.6), Kit.M.PLAIN, flat(CAB * 3.2))
	k.uncard()

# ── 스위치룸: 패치 패널과 광섬유 ───────────────────────────────

# 패치 패널을 채운 열린 랙 한 칸. 위쪽은 같은 높이로 늘어선 패널이고, 요원이 걷는 높이의 아래쪽은 민 문짝이다. z 는 앞면, low 는 패널이 끝나고 문짝이 시작하는 높이다.
# lit 는 밝게 켜진 포트의 무리마다 [몇째 단, 왼쪽에서 잰 몫 0~1, 몇 개] 다. hum 은 그 밖에 어둑하게 켜진 무리가 있는 단의 몫(0~1)이다. 돌려주는 것은 광섬유가 꽂힐 수 있는 단의 높이들이다.
func patch_frame(x0: float, x1: float, top: float, foot: float, z: float, low: float, lit: Array = [], tone: float = 1.9, hum: float = 0.0) -> Array:
	const PITCH: float = 29.0
	var d: RandomNumberGenerator = dice(Vector3(x0, top, z))
	var rows: Array = []
	k.mass(Vector3(x0, top, z - 40.0), Vector3(x1, foot, z), {"sides": "lr", "tol": 14.0, "hollow": true})
	k.block(Vector3(x0 + 1.0, top + 1.0, z - 40.0), Vector3(x1 - 1.0, foot, z - 11.0), Kit.M.PLAIN, flat(CAB * tone * 0.74))
	for e in [[x0, x0 + 7.0], [x1 - 7.0, x1]]:
		k.block(Vector3(float(e[0]), top, z - 40.0), Vector3(float(e[1]), foot, z), Kit.M.PLAIN, flat(CAB * tone * 1.12))
	k.block(Vector3(x0, top, z - 40.0), Vector3(x1, top + 6.0, z), Kit.M.PLAIN, flat(CAB * tone * 1.12))
	var y: float = top + 13.0
	var shade: float = 1.0
	var i: int = 0
	while y + 23.0 < low:
		if d.randf() < 0.3:
			shade = d.randf_range(0.88, 1.10)
		if i > 0 and i % 5 == 3 + int(x0) % 2:      # 케이블을 눕히는 빈 단
			k.block(Vector3(x0 + 8.0, y + 17.0, z - 11.0), Vector3(x1 - 8.0, y + 21.0, z - 3.0), Kit.M.PLAIN, flat(CAB * tone * 0.7))
		else:
			k.block(Vector3(x0 + 7.6, y, z - 11.0), Vector3(x1 - 7.6, y + 24.0, z - 3.0), Kit.M.PLAIN, flat(CAB * tone * shade))
			k.block(Vector3(x0 + 15.0, y + 9.6, z - 5.0), Vector3(x1 - 15.0, y + 13.4, z - 2.6), Kit.M.PLAIN, flat(CAB * tone * 0.78))      # 포트가 늘어선 줄
			rows.append(y + 11.5)
		y += PITCH
		i += 1
	var lamps: Array = []
	for e in lit:
		if int(e[0]) >= rows.size():
			continue
		var a: float = lerpf(x0 + 20.0, x1 - 60.0, float(e[1]))
		for n in int(e[2]):
			if d.randf() < 0.2:
				continue
			lamps.append([Vector3(a + 6.6 * float(n), float(rows[int(e[0])]), z + 1.4), d.randf_range(0.5, 1.0)])
	var g: RandomNumberGenerator = dice(Vector3(x1, low, z))
	for y_ in rows:
		var a: float = x0 + 20.0
		while hum > 0.0 and a < x1 - 40.0:
			var many: int = g.randi_range(2, 7)
			if g.randf() < hum * 0.55:
				for n in many:
					if g.randf() < 0.8 and a + 6.6 * float(n) < x1 - 18.0:
						lamps.append([Vector3(a + 6.6 * float(n), float(y_), z + 1.4), g.randf_range(0.10, 0.34)])
			a += 6.6 * float(many) + g.randf_range(14.0, 60.0)
	var mid: float = (x0 + x1) * 0.5 if x1 - x0 > 190.0 else x1 - 7.6
	for e in [[x0 + 7.6, mid - 0.8], [mid + 0.8, x1 - 7.6]]:
		if float(e[1]) - float(e[0]) < 20.0:
			continue
		k.block(Vector3(float(e[0]), low, z - 11.0), Vector3(float(e[1]), foot - 12.0, z - 2.6), Kit.M.PLAIN, flat(CAB * tone * 0.96))
		k.block(Vector3(float(e[1]) - 10.0, low + 46.0, z - 3.0), Vector3(float(e[1]) - 7.6, low + 72.0, z - 1.4), Kit.M.PLAIN, flat(CAB * tone * 1.7))
	k.block(Vector3(x0, foot - 11.0, z - 30.0), Vector3(x1, foot + 0.4, z - 5.0), Kit.M.PLAIN, black())
	k.close()
	if not lamps.is_empty():      # 켜진 포트. 뒤의 것은 가라앉아 그려지므로 자리를 따로 두어 번지는 빛을 얹는다(look.json 의 lit)
		var was: String = k.zone
		k.zone = "lit"
		k.card(z + 1.4)      # 랙의 앞면보다 앞에 두어야 랙에 덮이지 않는다
		for e in lamps:
			k.put(Kit.S.BOX, e[0], Vector3(1.8, 1.3, 0.5), Kit.M.GLOW, {"tint": LIT, "b": Vector4(float(e[1]), 0.0, 0.0, 0.0), "takes": false})
		k.uncard()
		k.zone = was
	return rows

# 광섬유 가닥들. 패널에서 나와 처지면서 한 자리로 모인다. from 은 [x, y] 들, to 는 모이는 자리, spread 는 모인 다발의 반 높이, layers 는 가닥을 나눠 담는 깊이들이다.
func strands(from: Array, to: Vector2, spread: float, layers: Array, o: Dictionary = {}) -> void:
	var list: Array = from.duplicate()
	list.sort_custom(func(a: Array, b: Array) -> bool: return (float(a[1]) - to.y) / maxf(60.0, to.x - float(a[0])) < (float(b[1]) - to.y) / maxf(60.0, to.x - float(b[0])))      # 위에서 온 가닥은 위로, 아래에서 온 가닥은 아래로 들어가 서로 얽히지 않는다
	var d: RandomNumberGenerator = dice(Vector3(to.x, to.y, float(list.size())))
	for q in layers.size():
		var z: float = float(layers[q])
		k.card(z)
		for i in list.size():
			if i % layers.size() != q:
				continue
			var e: Array = list[i]
			var a := Vector3(float(e[0]), float(e[1]), z)
			var b := Vector3(to.x, to.y + lerpf(-spread, spread, (float(i) + 0.5) / float(list.size())), z)
			var long_: float = b.x - a.x
			var near_: float = clampf(1.6 - long_ / 1250.0, 0.55, 1.25)      # 멀리서 온 가닥일수록 흐리다. 모두 같은 밝기면 방 전체가 줄무늬로 덮인다
			p.sag(a, b, 8.0 + long_ * d.randf_range(0.014, 0.036), d.randf_range(0.85, 1.75), Color(0.330, 0.368, 0.460) * d.randf_range(0.7, 1.5) * near_)
			if bool(o.get("plug", true)):
				k.block(a - Vector3(2.0, 3.4, 1.0), a + Vector3(1.6, 3.4, 1.0), Kit.M.PLAIN, flat(TOPS * 0.7))
		k.uncard()

# 벽의 둥근 인입구. 벽에 낸 네모난 구멍(반 크기 half)을 둥근 구멍이 난 판으로 메우고, 속으로 들어가며 좁아지는 테를 두 겹 더 둔다. c 는 가운데, r 은 구멍의 반지름, z 는 벽의 앞면이다.
func round_port(c: Vector2, r: float, half: float, z: float, tint: Color) -> void:
	var at := Vector3(c.x, c.y, z)
	k.card(z + 5.0)
	k.put(Kit.S.TUBE, at + Vector3(0.0, 0.0, 2.0), Vector3(r + 17.0, 5.0, r + 17.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint * 1.25, "wear": 0.2, "r": 0.8, "a": Vector4(17.0, 0.0, 0.0, 0.0), "b": Vector4(0.4, 0.0, 0.0, 0.0)})
	for i in 12:
		var t: float = TAU * (float(i) + 0.5) / 12.0
		disc_front(at + Vector3((r + 8.5) * cos(t), (r + 8.5) * sin(t), 7.4), 2.6, 1.2, tint * 0.6)
	k.uncard()
	var rings: Array = [[z, r + 1.0, 0.9], [z - 18.0, r - 2.0, 0.7], [z - 38.0, r - 6.0, 0.9]]
	for e in rings:
		k.card(float(e[0]))
		k.put(Kit.S.HOLED, Vector3(c.x, c.y, float(e[0]) - 4.0), Vector3(half + 3.0, half + 3.0, 4.0), Kit.M.PLAIN, {"tint": tint * float(e[2]), "r": 0.4, "takes": true, "a": Vector4(0.0, 0.0, float(e[1]), 0.0), "b": Vector4(0.0, 0.6, 0.0, 0.0)})
		k.uncard()

# 앞을 보는 작은 원판
func disc_front(at: Vector3, r: float, half: float, tint: Color) -> void:
	k.put(Kit.S.CYL, at, Vector3(r, half, r), Kit.M.PLAIN, flat(tint, {"rot": Vector3(90.0, 0.0, 0.0)}))

# 랙의 기둥에서 뻗은 두 팔에 얹은 스위치 섀시. 넓은 몸통의 윗면이 발판이다. y 는 밟는 윗면, wall 은 팔이 박힌 면의 z, at 은 팔의 x 다.
func chassis(x0: float, x1: float, y: float, wall: float, at: Array) -> void:
	const Z0: float = -60.0
	const Z1: float = 6.4
	var was: int = k._p.size()
	_deck(x0, x1, y, Z0, Z1, {"solid": true})
	settle(was)
	var d: RandomNumberGenerator = dice(Vector3(x0, y, x1))
	k.mass(Vector3(x0 + 5.0, y + 4.0, Z0 + 3.0), Vector3(x1 - 5.0, y + 48.0, Z1 - 6.0), {"sides": "lr", "tol": 7.0})
	k.block(Vector3(x0 + 5.0, y + 4.0, Z0 + 3.0), Vector3(x1 - 5.0, y + 48.0, Z1 - 9.0), Kit.M.PLAIN, flat(CAB * 0.9, {"r": 0.8}))
	for j in 2:
		var h: float = y + 9.0 + 19.0 * float(j)
		var x: float = x0 + 10.0
		while x < x1 - 14.0:
			var e: float = minf(x1 - 10.0, x + [38.0, 57.0, 76.0][d.randi() % 3])
			if x1 - 10.0 - e < 24.0:
				e = x1 - 10.0
			k.block(Vector3(x + 0.7, h, Z1 - 10.0), Vector3(e - 0.7, h + 16.6, Z1 - 7.0), Kit.M.PLAIN, flat(CAB * d.randf_range(1.45, 1.8)))
			k.block(Vector3(x + 5.0, h + 6.0, Z1 - 8.0), Vector3(e - 5.0, h + 9.6, Z1 - 6.6), Kit.M.PLAIN, black())
			x = e
	k.close()
	was = k._p.size()
	for e in at:
		var x: float = float(e)
		bar(Vector3(x, y + 51.0, wall), Vector3(x, y + 51.0, Z1 - 12.0), 3.0, 3.2, CAB * 1.7)
		bar(Vector3(x, y + 104.0, wall + 2.0), Vector3(x, y + 54.0, Z0 + 16.0), 2.6, 2.8, CAB * 1.5)
		k.card(wall + 1.6)
		k.block(Vector3(x - 6.0, y + 42.0, wall), Vector3(x + 6.0, y + 60.0, wall + 2.4), Kit.M.PLAIN, flat(CAB * 1.4))
		k.block(Vector3(x - 6.0, y + 94.0, wall), Vector3(x + 6.0, y + 112.0, wall + 2.4), Kit.M.PLAIN, flat(CAB * 1.4))
		k.uncard()
	settle(was)
	p.railing(x0 + 1.0, x1 - 1.0, y, Z0 + 3.0, 33.0, 58.0, Color(0.024, 0.028, 0.038), 1.2, true)
