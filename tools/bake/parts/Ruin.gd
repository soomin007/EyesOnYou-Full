extends "res://tools/bake/parts/Common.gd"

# 철거 현장의 부품. 뜯긴 벽과 층의 단면, 잔해, 파쇄기와 컨베이어, 캐노피
#     var rn: RefCounted = Ruin.new(kit)
#     rn.cutaway(200.0, 620.0, 600.0, -240.0, -110.0)
#
# 콘크리트는 층지며 깨지고, 깨진 자리마다 휜 철근이 나온다. 벽돌은 낱장을 따라 이가 빠진다. 떨어져 나간 것은 그 아래 땅에 잔해로 있어야 한다.
# 치수의 근거: 한 층 3 m 는 96px, 이동식 조 파쇄기는 길이 약 15 m, 호퍼까지의 높이 약 3.4 m, 벨트 폭 약 1 m 다(Metso LT106, RM MXJ1100).

const TONES: Array = [Color(0.172, 0.216, 0.176), Color(0.244, 0.192, 0.170), Color(0.146, 0.180, 0.216), Color(0.244, 0.228, 0.172), Color(0.190, 0.166, 0.152)]      # 층마다 다른 벽의 칠
const MACHINE: Color = Color(0.088, 0.108, 0.112)      # 중장비의 바랜 회청색 칠
const DUST: Color = Color(0.150, 0.142, 0.128)         # 부순 콘크리트의 가루

# ── 뜯긴 벽 ───────────────────────────────────────────────

# 구멍이 뚫린 벽 한 칸. 구멍으로 뒤의 하늘과 먼 풍경이 그대로 보인다. x0~x1 과 y0~y1 은 벽의 네 끝, z 는 앞면, (hx, hy) 와 r 은 구멍의 가운데와 반지름이다.
# 구멍의 둘레는 r 의 0.6~1.45배 사이에서 들쭉날쭉하므로 벽의 끝까지 r 의 절반 넘게 남겨 둔다.
# o: thick(22), brick(false. 켜면 벽돌 벽), tint, b, bars(콘크리트에서 나온 철근의 수 9), seed, skin(벽의 재질값. 주면 구멍의 모양도 그 씨앗을 따른다)
# 네 끝을 그대로 돌려주므로 wall_with 의 gaps 에 넘길 수 있다.
func torn_wall(x0: float, x1: float, y0: float, y1: float, z: float, hx: float, hy: float, r: float, o: Dictionary = {}) -> Rect2:
	var was: int = k._p.size()
	var thick: float = float(o.get("thick", 22.0))
	var brick: bool = bool(o.get("brick", false))
	var c := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z - thick * 0.5)
	if brick:      # 벽돌의 무늬와 이가 빠진 자리를 맞춘다
		c.x = roundf(c.x / 15.0) * 15.0
		c.y = roundf(c.y / 11.2) * 11.2
	var half := Vector3(maxf(x1 - c.x, c.x - x0), maxf(y1 - c.y, c.y - y0), thick * 0.5)
	k.put(Kit.S.BREACH, c, half, Kit.M.BRICK if brick else Kit.M.CONCRETE, {"tint": o.get("tint", Color(0.140, 0.093, 0.076) if brick else Parts.CONC_DARK),
		"a": Vector4(hx - c.x, hy - c.y, r, -5.6 if brick else 10.0), "b": o.get("b", Vector4(0.0, 0.0, 0.8, 0.7) if brick else Vector4(130.0, 90.0, 0.8, 0.5)), "takes": true, "seed": int(o.get("seed", 45)), "r": 0.4}.merged(o.get("skin", {}), true))
	if brick:
		settle(was)
		return Rect2(x0, y0, x1 - x0, y1 - y0)
	var d: RandomNumberGenerator = dice(Vector3(hx, hy, z))
	var n: int = int(o.get("bars", 9))
	var out: float = r * 1.5
	for i in n:      # 벽 속의 철근은 가로세로로 놓여 있었다. 위에서 늘어진 것이 많다
		var t: float = d.randf_range(-0.72, 0.72)
		var from: float = sqrt(out * out - t * t * r * r)
		var to: float = sqrt(1.0 - t * t) * r * d.randf_range(0.45, 0.92)
		var side: int = [0, 1, 0, 2, 0, 1, 3, 2, 0][i % 9]
		var zz: float = z - thick * d.randf_range(0.35, 0.65)
		match side:
			0: rebar(Vector3(hx + t * r, hy - from, zz), Vector3(0.0, 1.0, 0.06), from - to, 0.9, 0.2)
			1: rebar(Vector3(hx - from, hy + t * r, zz), Vector3(1.0, 0.05, 0.06), from - to, 0.9, 0.35)
			2: rebar(Vector3(hx + from, hy + t * r, zz), Vector3(-1.0, 0.05, 0.06), from - to, 0.9, 0.35)
			3: rebar(Vector3(hx + t * r, hy + from, zz), Vector3(0.0, -1.0, 0.06), from - to, 0.9, 0.1)
	settle(was)
	return Rect2(x0, y0, x1 - x0, y1 - y0)

# 한쪽 끝이 뜯겨 나간 벽. cut 은 뜯긴 쪽(1 오른쪽, -1 왼쪽)이고 위도 함께 무너져 있다.
# o: thick(16), mat, tint, b, bite(뜯긴 깊이 46), top(위가 무너진 정도 0.7. 0 이면 멀쩡함), bars(7), seed
func stub_wall(x0: float, x1: float, y0: float, y1: float, z: float, cut: int = 1, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var thick: float = float(o.get("thick", 16.0))
	var bite: float = float(o.get("bite", 46.0))
	var mat: int = int(o.get("mat", Kit.M.CONCRETE))
	k.put(Kit.S.RAGGED, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z - thick * 0.5), Vector3((x1 - x0) * 0.5, (y1 - y0) * 0.5, thick * 0.5), mat, {"rot": Vector3(0.0, 180.0 if cut < 0 else 0.0, 0.0),
		"tint": o.get("tint", Parts.CONC_DARK), "a": Vector4(bite, float(o.get("lump", 26.0)), 0.0, float(o.get("top", 0.7))), "b": o.get("b", Vector4(130.0, 90.0, 0.8, 0.5)), "r": 0.5, "wear": 0.8, "takes": true, "seed": int(o.get("seed", 45))})
	var n: int = int(o.get("bars", 7))
	if n > 0:
		var ex: float = x1 - bite if cut > 0 else x0 + bite
		rebars(Vector3(ex, y0 + bite, z - thick * 0.5), Vector3(ex, y1 - 12.0, z - thick * 0.5), Vector3(float(cut), 0.0, 0.05), bite * 0.9 + 10.0, n, 0.9, 0.4)
	settle(was)

# 위가 부서진 콘크리트 기둥. 위 끝에서 철근과 그것을 묶은 띠철근이 드러나 있다. y0 은 부서진 위 끝, y1 은 아래다.
# o: tint, bite(20), bars(6), bar(철근의 길이 34)
func stump(x: float, y0: float, y1: float, z: float, half: float = 13.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x, y0, z))
	var bite: float = float(o.get("bite", 20.0))
	k.put(Kit.S.RAGGED, Vector3(x, (y0 + y1) * 0.5, z), Vector3((y1 - y0) * 0.5, half, half), Kit.M.CONCRETE, {"rot": Vector3(0.0, 0.0, -90.0), "tint": o.get("tint", Parts.CONC_DARK * 0.8), "a": Vector4(bite, 8.0, 0.0, 0.0), "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.5)})
	var n: int = int(o.get("bars", 6))
	var long_: float = float(o.get("bar", 34.0))
	for i in n:
		var a: float = TAU * (float(i) + 0.5) / float(n)
		var c := Vector3(x + cos(a) * half * 0.66, y0 + bite, z + sin(a) * half * 0.66)
		rebar(c, Vector3(cos(a) * 0.14 + d.randf_range(-0.12, 0.12), -1.0, sin(a) * 0.14), bite + long_ * d.randf_range(0.5, 1.2), 1.0, 0.12)
	if n > 0:      # 띠철근 두 줄
		for j in 2:
			var q: float = half * 0.74
			var hy: float = y0 + bite * 0.30 - 11.0 * float(j)
			var tilt: float = d.randf_range(-2.0, 2.0)
			for e in [[-1.0, -1.0, 1.0, -1.0], [1.0, -1.0, 1.0, 1.0], [1.0, 1.0, -1.0, 1.0], [-1.0, 1.0, -1.0, -1.0]]:
				rod(Vector3(x + q * float(e[0]), hy + tilt * float(e[0]), z + q * float(e[1])), Vector3(x + q * float(e[2]), hy + tilt * float(e[2]), z + q * float(e[3])), 0.75, RUSTY, Kit.M.RUST)
	settle(was)

# 남은 층바닥 조각. 콘크리트 보와 기둥이 떠받친다. 밟는 면은 y 이고, 기둥은 땅(foot)까지 내려간다. 받치는 것은 바닥판보다 어둡고 양쪽이 16px 넘게 좁다.
# o: feet(기둥의 x 배열), cut(뜯긴 쪽 0 둘 다, 1 오른쪽, -1 왼쪽), half(기둥의 반 굵기 12), 그 밖은 slab() 과 같다
func remnant(x0: float, x1: float, y: float, foot: float, z0: float, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	slab(x0, x1, y, z0, z1, int(o.get("cut", 0)), o)
	var half: float = float(o.get("half", 12.0))
	var thick: float = float(o.get("thick", 12.0))
	var mid: float = clampf((z0 + z1) * 0.5, z0 + half + 2.0, z1 - half - 12.0)
	var at: Array = o.get("feet", [lerpf(x0, x1, 0.5)] if x1 - x0 < 150.0 else [lerpf(x0, x1, 0.24), lerpf(x0, x1, 0.74)])
	k.put(Kit.S.RAGGED, Vector3((x0 + x1) * 0.5, y + thick + 8.0, mid), Vector3((x1 - x0) * 0.5 - 18.0, 9.0, half * 0.8), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.78, "a": Vector4(10.0, 7.0, 1.0, 0.0), "r": 0.6, "wear": 0.8, "b": Vector4(0.0, 0.0, 1.0, 0.5)})
	for e in at:
		_open(Vector3(float(e) - half, y + thick, mid - half), Vector3(float(e) + half, foot, mid + half), {"sides": "lr", "tol": 7.0})      # 비켜서면 기둥의 옆면이 드러난다
		k.put(Kit.S.ROCK, Vector3(float(e), (y + thick + foot) * 0.5, mid), Vector3(half, (foot - y - thick) * 0.5, half), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.56, "a": Vector4(5.0, 14.0, 0.0, 0.0), "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 1.0, 0.5)})
		_shut()
	settle(was)

# 앞벽이 떨어져 나가 층마다 방의 속이 드러난 건물. 인형의 집처럼 앞에서 들여다보인다. 왼쪽은 서 있고, 위로 갈수록 오른쪽이 더 떨어져 나갔다.
# 방의 속은 앞에서 드는 빛이 있어야 보인다. 옆에서 비추는 투광등만으로는 칸막이가 다 가리므로, 보이지 않는 약한 등을 앞에서 하나 더 비춘다(세기 0.4 안팎).
# x0~x1 은 1층의 폭, y 는 땅, z0 은 뒷벽의 면, z1 은 바닥판이 뜯긴 앞 끝이다. 방마다 벽의 칠이 달라 몇 층 몇 칸이 있었는지 읽힌다. 층 바닥의 y 를 아래부터 담은 배열을 돌려준다.
# o: floors(4), high(96), step(한 층마다 오른쪽이 줄어드는 길이 52), rooms(한 층의 칸 수 3), tones, seed
func cutaway(x0: float, x1: float, y: float, z0: float, z1: float, o: Dictionary = {}) -> Array:
	var was: int = k._p.size()
	var floors: int = int(o.get("floors", 4))
	var high: float = float(o.get("high", 96.0))
	var tones: Array = o.get("tones", TONES)
	var d: RandomNumberGenerator = dice(Vector3(x0, y, float(o.get("seed", 3))))
	var many: int = int(o.get("rooms", 3))
	var levels: Array = []
	var first: Array = []      # 1층의 칸막이 자리. 위층도 같은 줄에 선다
	for j in range(1, many):
		first.append(lerpf(x0, x1, (float(j) + d.randf_range(-0.10, 0.10)) / float(many)))
	for i in floors:
		var fy: float = y - high * float(i)
		levels.append(fy)
		var right: float = x1 - float(o.get("step", 52.0)) * float(i) - (d.randf_range(0.0, 22.0) if i > 0 else 0.0)
		var top: float = fy - high + (11.0 if i < floors - 1 else 24.0)
		var open_: bool = i == floors - 1      # 맨 위층은 지붕이 없다
		if i > 0:      # 바닥판. 뜯긴 앞 끝이 조각마다 들쭉날쭉하다
			var a: float = x0 - 8.0
			while a < right - 30.0:
				var b: float = minf(a + d.randf_range(46.0, 92.0), right)
				if right - b < 34.0:
					b = right
				var last: bool = b >= right - 0.5
				var front: float = z1 + d.randf_range(-14.0, 8.0)
				k.put(Kit.S.RAGGED if last else Kit.S.ROCK, Vector3((a + b) * 0.5, fy + 5.5, (z0 + front) * 0.5 - 4.0), Vector3((b - a) * 0.5 + 0.4, 5.5, (front - z0) * 0.5 + 4.0), Kit.M.CONCRETE,
					{"tint": Parts.CONC_DARK * d.randf_range(0.86, 1.04), "a": Vector4(22.0, 11.0, 0.0, 0.0) if last else Vector4(5.0, 12.0, 0.0, 0.0), "r": 0.5, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.6, 0.4)})
				if d.randf() < 0.7:
					rebar(Vector3(d.randf_range(a + 8.0, b - 14.0), fy + 6.0, front - 7.0), Vector3(d.randf_range(-0.3, 0.3), 0.5, 1.0), d.randf_range(14.0, 26.0), 0.9, 0.9)
				a = b
			rebars(Vector3(right - 24.0, fy + 6.0, z0 + 8.0), Vector3(right - 24.0, fy + 6.0, z1 - 20.0), Vector3(1.0, 0.2, 0.0), 40.0, 4)
		# 뒷벽과 칸막이
		var walls: Array = [x0]
		for e in first:
			if float(e) < right - 34.0:
				walls.append(float(e))
		walls.append(right - d.randf_range(6.0, 26.0))
		for j in walls.size() - 1:
			var a: float = float(walls[j])
			var b: float = float(walls[j + 1])
			var end: bool = j == walls.size() - 2
			var tone: Color = tones[(i * 2 + j * 3 + int(o.get("seed", 3))) % tones.size()]
			var tiled: bool = d.randf() < 0.22
			k.put(Kit.S.RAGGED if end or open_ else Kit.S.BOX, Vector3((a + b) * 0.5, (top + fy) * 0.5, z0 - 5.0), Vector3((b - a) * 0.5, (fy - top) * 0.5, 5.0), Kit.M.TILE if tiled else Kit.M.PLAIN,
				{"tint": Color(0.30, 0.30, 0.275) if tiled else tone, "a": Vector4(24.0 if end else 0.5, 15.0, 0.0, (0.9 if end else 38.0) if open_ else 0.0), "b": Vector4(0.0, 0.0, 0.8, 0.45) if tiled else Vector4(0.8, 0.0, 0.0, 0.0), "takes": true, "seed": 60 + i * 5 + j})
			if not tiled and not end:      # 허리 아래의 짙은 칠
				k.block(Vector3(a, fy - 31.0, z0 - 1.0), Vector3(b, fy, z0 + 0.4), Kit.M.PLAIN, {"tint": tone * 0.52, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": 60 + i * 5 + j})
			_leftover(a, b, fy, top, z0, d, end)
			k.mark(Kit.K.CRACK, Vector3(lerpf(a, b, d.randf_range(0.3, 0.7)), fy - high * 0.55, z0), Vector2(d.randf_range(22.0, 40.0), 24.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, d.randf_range(30.0, 80.0))
			if j > 0:      # 칸막이벽. 앞 끝이 뜯겨 단면이 보인다
				var back: float = z0
				var front: float = z1 - d.randf_range(14.0, 46.0)
				k.put(Kit.S.RAGGED, Vector3(a, (top + fy) * 0.5, (back + front) * 0.5), Vector3((front - back) * 0.5, (fy - top) * 0.5, 3.4), Kit.M.CONCRETE, {"rot": Vector3(0.0, -90.0, 0.0), "tint": Parts.CONC_DARK * 0.86, "a": Vector4(26.0, 14.0, 0.0, 0.8 if open_ else 0.0), "r": 0.3, "wear": 0.7, "b": Vector4(0.0, 0.0, 0.7, 0.4), "seed": 80 + i * 7 + j})
	# 왼쪽 끝의 바깥벽. 단면이 앞을 본다
	k.put(Kit.S.RAGGED, Vector3(x0 - 7.0, y - high * float(floors) * 0.5 + 8.0, (z0 + z1) * 0.5 + 2.0), Vector3((z1 - z0) * 0.5 + 12.0, high * float(floors) * 0.5 - 4.0, 7.0), Kit.M.BRICK, {"rot": Vector3(0.0, -90.0, 0.0), "tint": Color(0.140, 0.093, 0.076), "a": Vector4(14.0, 10.0, 0.0, 1.5), "r": 0.3, "b": Vector4(0.0, 0.0, 0.7, 0.7), "seed": 91})
	# 층을 꿰뚫고 땅까지 내려가는 배수관
	if not first.is_empty():
		var px: float = float(first[0]) + 11.0
		p.pipe(Vector3(px, y - high * float(floors - 1) - 38.0, z0 + 6.0), Vector3(px, y, z0 + 6.0), 3.2, Color(0.115, 0.112, 0.104), 48.0, 0.6)
	settle(was)
	return levels

# 방에 남아 있는 것 하나. 문틀, 창, 방열기, 벽에 걸렸던 것의 자국 가운데서 고른다.
func _leftover(a: float, b: float, y: float, top: float, z: float, d: RandomNumberGenerator, end: bool) -> void:
	var c: float = lerpf(a, b, d.randf_range(0.35, 0.65))
	if b - a < 50.0:
		return
	var pick: int = d.randi_range(0, 3)
	if pick == 0 and not end:      # 문이 떨어져 나간 문틀
		k.block(Vector3(c - 13.0, y - 64.0, z), Vector3(c + 13.0, y, z + 0.8), Kit.M.PLAIN, HOLE)
		for e in [[c - 15.0, c - 13.0, y - 66.0, y], [c + 13.0, c + 15.0, y - 66.0, y], [c - 15.0, c + 15.0, y - 66.0, y - 64.0]]:
			k.block(Vector3(float(e[0]), float(e[2]), z), Vector3(float(e[1]), float(e[3]), z + 2.4), Kit.M.BOARD, {"tint": WOOD * 0.6, "b": Vector4(0.0, 0.6, 0.0, 0.2)})
	elif pick == 1:      # 밤하늘이 비치는 창. 유리가 깨져 있다
		k.block(Vector3(c - 16.0, y - 68.0, z), Vector3(c + 16.0, y - 34.0, z + 0.8), Kit.M.PANE, {"tint": Color(0.10, 0.14, 0.20), "b": Vector4(0.0, 0.5, 0.6, 1.0)})
		for e in [[c - 18.0, c - 16.0, y - 70.0, y - 32.0], [c + 16.0, c + 18.0, y - 70.0, y - 32.0], [c - 18.0, c + 18.0, y - 70.0, y - 68.0], [c - 19.0, c + 19.0, y - 34.0, y - 31.6], [c - 0.9, c + 0.9, y - 68.0, y - 34.0]]:
			k.block(Vector3(float(e[0]), float(e[2]), z), Vector3(float(e[1]), float(e[3]), z + 2.6), Kit.M.PAINT, {"tint": Color(0.20, 0.196, 0.18), "wear": 0.6})
	elif pick == 2:      # 방열기
		for i in 7:
			k.block(Vector3(c - 16.0 + float(i) * 4.6, y - 24.0, z + 2.0), Vector3(c - 12.6 + float(i) * 4.6, y - 5.0, z + 6.6), Kit.M.PAINT, {"tint": Color(0.23, 0.225, 0.205), "wear": 0.7, "r": 1.2, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
		rod(Vector3(c - 20.0, y - 8.0, z + 4.0), Vector3(c + 20.0, y - 8.0, z + 4.0), 1.0, Color(0.20, 0.195, 0.18))
		rod(Vector3(c + 20.0, y - 8.0, z + 4.0), Vector3(c + 20.0, y, z + 4.0), 1.0, Color(0.20, 0.195, 0.18))
	else:      # 액자와 가구가 있던 자리만 바래지 않고 남았다
		k.mark(Kit.K.BLEACH, Vector3(c, y - 56.0, z), Vector2(11.0, 14.0), Kit.F.WALL, Color(0.27, 0.26, 0.23), 0.55)
		k.mark(Kit.K.BLEACH, Vector3(c + 24.0, y - 22.0, z + 0.4), Vector2(17.0, 22.0), Kit.F.WALL, Color(0.25, 0.24, 0.21), 0.45)
	if d.randf() < 0.5:      # 천장에서 늘어진 전선
		var w: float = d.randf_range(a + 10.0, b - 10.0)
		p.rope(Vector3(w, top + 1.0, z + 40.0), Vector3(w + 3.0, top + d.randf_range(18.0, 40.0), z + 42.0), 0.8, Parts.BLACK)

# ── 잔해 ──────────────────────────────────────────────────

# 부서진 콘크리트 한 덩이. at 은 덩이의 가운데가 놓일 땅의 자리, size 는 반 크기다. 기울어져 있어 디딜 자리로 보이지 않는다.
# o: rot, tint, bars(휘어 나온 철근의 수 1)
func chunk(at: Vector3, size: Vector3, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(at)
	var rot: Vector3 = o.get("rot", Vector3(d.randf_range(-16.0, 16.0), d.randf_range(-40.0, 40.0), d.randf_range(8.0, 24.0) * (1.0 if d.randf() > 0.5 else -1.0)))
	var c: Vector3 = at - Vector3(0.0, size.y * 0.84, 0.0)
	k.put(Kit.S.ROCK, c, size, Kit.M.CONCRETE, {"rot": rot, "tint": o.get("tint", Parts.CONC_DARK * d.randf_range(0.55, 0.85)), "a": Vector4(minf(size.y, size.x) * 0.62, clampf(size.x * 0.62, 5.0, 16.0), 0.0, 0.0), "r": 0.8, "wear": 0.9, "b": Vector4(0.0, 0.0, 0.6, 0.3), "takes": false})
	for i in int(o.get("bars", 1)):
		var s: float = 1.0 if d.randf() > 0.5 else -1.0
		rebar(c + Vector3(size.x * 0.5 * s, d.randf_range(-0.2, 0.3) * size.y, d.randf_range(-0.3, 0.5) * size.z), Vector3(s, d.randf_range(-0.8, -0.1), 0.2), size.x * 0.5 + d.randf_range(9.0, 20.0), 0.9, 0.5)
	settle(was)

# 잔해 더미. x 는 가운데, y 는 땅, half 는 반 너비, high 는 높이다. 잔 부스러기의 비탈에 덩이와 벽돌과 널과 철근이 박혀 있다.
# o: deep(앞뒤 반 너비 44), brick(벽돌이 섞인 정도 0.5), bars(5), planks(2), tint, seed
func rubble(x: float, y: float, z: float, half: float, high: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x, y, float(o.get("seed", 5))))
	var deep: float = float(o.get("deep", 44.0))
	var much: float = float(o.get("brick", 0.5))
	var tint: Color = o.get("tint", Color(0.074, 0.068, 0.060).lerp(Color(0.092, 0.056, 0.043), clampf(much - 0.3, 0.0, 0.9)))
	var lean: float = d.randf_range(-0.25, 0.25)
	var opt: Dictionary = {"tint": tint, "a": Vector4(0.06, 0.10, high * 0.34, 9.0), "b": Vector4(1.0, 6.2, 0.0, 0.0), "takes": false}
	k.put(Kit.S.HEAP, Vector3(x + half * lean * 0.4, y - high * 0.5 + 1.0, z), Vector3(half * 0.86, high * 0.5 + 1.0, deep), Kit.M.GRAVEL, opt)
	k.put(Kit.S.HEAP, Vector3(x - half * (0.42 if lean > 0.0 else -0.42), y - high * 0.30 + 1.0, z + deep * 0.18), Vector3(half * 0.58, high * 0.30 + 1.0, deep * 0.9), Kit.M.GRAVEL, opt)
	var n: int = maxi(5, int(half / 7.0))
	for i in n:      # 덩이. 아래로 갈수록 크다
		var u: float = lerpf(-0.94, 0.94, (float(i) + d.randf()) / float(n))
		var up: float = high * pow(1.0 - absf(u), 0.9) * d.randf_range(0.25, 0.92)
		var big: float = lerpf(13.0, 5.5, up / maxf(high, 1.0)) * d.randf_range(0.65, 1.25) * clampf(high / 46.0, 0.6, 1.4)
		chunk(Vector3(x + half * u, y - up + big * 0.30, z + deep * (0.72 - up / maxf(high, 1.0) * 0.9) * d.randf_range(0.6, 1.0)), Vector3(big, big * d.randf_range(0.42, 0.72), big * d.randf_range(0.6, 1.0)), {"bars": 1 if d.randf() < 0.25 else 0})
	var m: int = int(half * 0.42 * much)
	for i in m:      # 흩어진 벽돌
		var u: float = d.randf_range(-1.02, 1.02)
		var up: float = high * pow(maxf(1.0 - absf(u), 0.0), 0.9) * d.randf_range(0.1, 0.9)
		k.put(Kit.S.BOX, Vector3(x + half * u, y - up - 1.2, z + deep * (0.86 - up / maxf(high, 1.0) * 0.8) * d.randf_range(0.7, 1.05)), Vector3(4.4, 1.7, 2.4), Kit.M.PLAIN, {"rot": Vector3(d.randf_range(-30.0, 30.0), d.randf_range(0.0, 180.0), d.randf_range(-30.0, 30.0)), "tint": Color(0.150, 0.096, 0.077) * d.randf_range(0.6, 1.1), "r": 0.5, "takes": false})
	for i in int(o.get("planks", 2)):
		var u: float = d.randf_range(-0.7, 0.5)
		var s: float = 1.0 if d.randf() > 0.5 else -1.0
		var from := Vector3(x + half * u, y - high * (1.0 - absf(u)) * 0.45, z + deep * 0.5)
		bar(from - Vector3(s * 16.0, -6.0, 6.0), from + Vector3(s * d.randf_range(20.0, 40.0), -d.randf_range(9.0, 26.0), 8.0), 1.0, 4.0, WOOD * d.randf_range(0.5, 0.8), Kit.M.BOARD, {"b": Vector4(0.0, 1.0, 0.6, 0.2)})
	for i in int(o.get("bars", 5)):
		var u: float = d.randf_range(-0.8, 0.8)
		rebar(Vector3(x + half * u, y - high * (1.0 - absf(u)) * 0.6, z + deep * 0.3), Vector3(u + d.randf_range(-0.5, 0.5), -1.0, 0.4), d.randf_range(18.0, 40.0), 0.9, 0.5)
	settle(was)

# 잔해 위에 걸쳐 놓은 두꺼운 철판. y 는 밟는 윗면이다. 양 끝을 콘크리트 덩이를 쌓은 더미가 받친다. 받침은 철판보다 어둡고 18px 넘게 좁다.
# o: feet(받침의 x 배열), tint, lip(true)
func plate_bridge(x0: float, x1: float, y: float, foot: float, z0: float, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x0, y, x1))
	k.block(Vector3(x0, y, z0), Vector3(x1, y + 3.4, z1 - 0.6), Kit.M.PAINT, {"tint": o.get("tint", Color(0.080, 0.082, 0.080)), "wear": 0.86, "r": 0.4, "b": Vector4(0.9, 0.0, 0.0, 0.45), "takes": true})
	k.mark(Kit.K.SCUFF, Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5), Vector2((x1 - x0) * 0.4, (z1 - z0) * 0.4), Kit.F.TOP, Color(0.18, 0.17, 0.155), 0.6)
	if bool(o.get("lip", true)):
		lip(x0, x1, y, 3.4, z1)
	var mid: float = clampf((z0 + z1) * 0.5 + 6.0, z0 + 14.0, z1 - 20.0)
	for e in o.get("feet", [x0 + 34.0, x1 - 34.0]):
		var at: float = foot
		var i: int = 0
		while at > y + 4.0:      # 밑의 덩이가 크고 위로 갈수록 작다
			var h: float = minf(d.randf_range(11.0, 17.0), (at - y - 3.0) * 0.5)
			if at - h * 2.0 - y < 9.0:
				h = (at - y - 3.0) * 0.5
			var w: float = clampf(20.0 - float(i) * 1.5, 13.0, 20.0) * d.randf_range(0.86, 1.0)
			k.put(Kit.S.ROCK, Vector3(float(e) + d.randf_range(-3.0, 3.0), at - h, mid), Vector3(w, h + 0.5, minf((z1 - z0) * 0.5 - 10.0, w * 1.1)), Kit.M.CONCRETE, {"rot": Vector3(0.0, d.randf_range(-16.0, 16.0), 0.0), "tint": Parts.CONC_DARK * d.randf_range(0.42, 0.60), "a": Vector4(4.2, 24.0, 0.0, 0.0), "r": 1.2, "wear": 0.9, "b": Vector4(0.0, 0.0, 0.8, 0.3)})
			at -= h * 2.0
			i += 1
	settle(was)

# ── 기계 ──────────────────────────────────────────────────

# x 축을 따라 놓는 도형(트러스, 비늘판)을 두 점 사이에 놓는다. half 는 그 도형의 y 와 z 반 크기다.
func _along(shape: int, a: Vector3, b: Vector3, half: Vector2, mat: int, o: Dictionary) -> void:
	var opt: Dictionary = {"quat": Quaternion(Vector3.RIGHT, (b - a).normalized())}
	opt.merge(o, true)
	k.put(shape, (a + b) * 0.5, Vector3((b - a).length() * 0.5, half.x, half.y), mat, opt)

# 벨트 컨베이어. a 는 꼬리 드럼, b 는 머리 드럼의 가운데다. 트러스 두 줄 사이로 벨트가 지나가고, 부순 돌이 얹혀 있다.
# o: half(벨트의 반 폭 16), tint, load(돌이 얹힌 정도 1), deep(트러스의 높이 반 8), legs(다리를 세울 자리의 배열. 1 이하면 a 에서 b 까지의 비율이고 1보다 크면 x 다), foot(다리가 닿는 y 600)
# 다리는 높을수록 발을 벌리고 가로대와 가새로 묶는다. 길게 뻗은 붐은 260px 마다 하나쯤 세워야 떠 보이지 않는다.
func conveyor(a: Vector3, b: Vector3, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var w: float = float(o.get("half", 16.0))
	var tint: Color = o.get("tint", MACHINE)
	var deep: float = float(o.get("deep", 8.0))
	var v: Vector3 = (b - a).normalized()
	var n: Vector3 = Vector3(v.y, -v.x, 0.0) * (1.0 if v.x > 0.0 else -1.0)      # 벨트에서 위로 나가는 방향
	var l: float = (b - a).length()
	for s in [-1.0, 1.0]:
		var off: Vector3 = Vector3(0.0, 0.0, (w + 3.4) * float(s)) - n * (deep - 1.0)
		_along(Kit.S.TRUSS, a + off, b + off, Vector2(deep, 1.8), Kit.M.PAINT, {"tint": tint, "wear": 0.6, "a": Vector4(17.0, 1.3, 0.9, 1.0), "b": Vector4(0.8, 0.0, 0.0, 0.8)})
	_along(Kit.S.BOX, a + n * 3.0, b + n * 3.0, Vector2(0.8, w * 0.56), Kit.M.RUBBER, {"tint": Color(0.030, 0.029, 0.028)})
	for s in [-1.0, 1.0]:      # 양옆이 들린 벨트
		var e: Vector3 = n * 5.6 + Vector3(0.0, 0.0, w * 0.80 * float(s))
		k.put(Kit.S.BOX, (a + b) * 0.5 + e, Vector3(l * 0.5, 0.8, w * 0.30), Kit.M.RUBBER, {"quat": Quaternion(Vector3.RIGHT, v) * Quaternion(Vector3.RIGHT, deg_to_rad(-32.0 * float(s))), "tint": Color(0.030, 0.029, 0.028)})
	_along(Kit.S.BOX, a - n * 5.0, b - n * 5.0, Vector2(0.8, w), Kit.M.RUBBER, {"tint": Color(0.030, 0.029, 0.028)})
	var many: int = int(l / 21.0)
	for i in many:      # 벨트를 받치는 굴림대와 그 다리
		var at: Vector3 = a.lerp(b, (float(i) + 0.6) / float(many))
		rod(at + n * 1.0 + Vector3(0.0, 0.0, -w - 1.0), at + n * 1.0 + Vector3(0.0, 0.0, w + 5.8), 1.6, Parts.BARE * 0.4, Kit.M.STEEL)
		rod(at + n * 7.0 + Vector3(0.0, 0.0, w + 4.6), at - n * 1.0 + Vector3(0.0, 0.0, w + 4.6), 1.0, tint * 0.8)
	for e in [a, b]:      # 드럼
		var c: Vector3 = e
		rod(c - n * 1.0 + Vector3(0.0, 0.0, -w - 1.0), c - n * 1.0 + Vector3(0.0, 0.0, w + 1.0), 5.0, Color(0.040, 0.038, 0.036), Kit.M.RUBBER)
		p.plate(c - n * 1.0 + Vector3(-5.0, -5.0, w + 3.0), c - n * 1.0 + Vector3(5.0, 5.0, w + 7.0), tint * 0.8, 0.7, 1.0)
		disc(c - n * 1.0 + Vector3(0.0, 0.0, w + 7.6), 2.6, 1.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.5})
	if float(o.get("load", 1.0)) > 0.0:
		_along(Kit.S.HEAP, a + n * 6.0 + v * 8.0, b + n * 6.0 - v * 4.0, Vector2(4.2, w * 0.66), Kit.M.GRAVEL, {"tint": DUST * 0.62, "a": Vector4(0.94, 0.15, 3.4, 5.0), "b": Vector4(1.0, 4.6, 0.0, 0.0), "takes": false})
	for t in o.get("legs", []):
		var at: Vector3 = a.lerp(b, float(t) if float(t) <= 1.0 else (float(t) - a.x) / (b.x - a.x)) - n * (deep * 2.0 - 1.0)
		var foot: float = float(o.get("foot", 600.0))
		if foot - at.y > 130.0:
			_trestle(at, foot, w, tint * 0.72)
			continue
		for s in [-1.0, 1.0]:
			rod(at + Vector3(0.0, 0.0, (w + 2.0) * float(s)), Vector3(at.x - 5.0, foot, at.z + (w + 7.0) * float(s)), 2.0, tint * 0.72)
			base(Vector3(at.x - 5.0, foot, at.z + (w + 7.0) * float(s)), 5.0)
		rod(Vector3(at.x - 3.0, lerpf(at.y, foot, 0.6), at.z - w - 4.0), Vector3(at.x - 3.0, lerpf(at.y, foot, 0.6), at.z + w + 4.0), 1.3, tint * 0.72)
	settle(was)

# 붐을 높이 받치는 버팀탑. 다리 넷이 아래로 벌어지고, 칸마다 가로대와 엇갈린 가새가 묶는다. at 은 붐의 아랫면이다.
func _trestle(at: Vector3, foot: float, w: float, tint: Color) -> void:
	var tall: float = foot - at.y
	var top := Vector2(5.0, w + 2.0)
	var low := Vector2(7.0 + tall * 0.060, w + 6.0 + tall * 0.022)
	var corner := func(sx: float, sz: float, t: float) -> Vector3:
		var h: Vector2 = top.lerp(low, t)
		return Vector3(at.x + h.x * sx, lerpf(at.y, foot, t), at.z + h.y * sz)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bar(corner.call(float(sx), float(sz), 0.0), corner.call(float(sx), float(sz), 1.0), 1.9, 1.9, tint)
			base(corner.call(float(sx), float(sz), 1.0), 6.0)
	var many: int = maxi(2, int(tall / 96.0))
	for i in many:
		var t0: float = float(i) / float(many)
		var t1: float = float(i + 1) / float(many)
		for sz in [-1.0, 1.0]:
			var turn: float = 1.0 if (i + (0 if float(sz) > 0.0 else 1)) % 2 == 0 else -1.0
			rod(corner.call(-turn, float(sz), t0), corner.call(turn, float(sz), t1), 0.95, tint * 0.85)
			if i > 0:
				rod(corner.call(-1.0, float(sz), t0), corner.call(1.0, float(sz), t0), 1.15, tint * 0.9)
		if i > 0:
			for sx in [-1.0, 1.0]:
				rod(corner.call(float(sx), -1.0, t0), corner.call(float(sx), 1.0, t0), 1.15, tint * 0.9)

# 무한궤도로 다니는 콘크리트 파쇄기. 왼쪽의 호퍼로 덩이를 받아 가운데의 턱으로 부수고, 오른쪽의 긴 컨베이어로 내보낸다(dir 이 -1 이면 반대쪽).
# x 는 몸의 가운데, y 는 땅, z 는 몸의 가운데다. 왼쪽으로 224, 오른쪽으로 290, 위로 136, 앞뒤로 44 를 차지한다. 컨베이어 끝(돌이 떨어지는 자리)을 돌려준다.
# o: tint, pile(쏟아진 돌무더기의 높이 56. 0 이면 없음), load(호퍼와 벨트에 돌이 있는가. true)
func crusher(x: float, y: float, z: float, dir: float = 1.0, o: Dictionary = {}) -> Vector3:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", MACHINE)
	var dark: Color = tint * 0.62
	var paint: Dictionary = {"tint": tint, "wear": 0.62, "r": 0.8, "b": Vector4(0.9, 0.0, 0.0, 1.0)}
	# 무한궤도와 그 틀
	for s in [-1.0, 1.0]:
		var tz: float = z + 34.0 * float(s)
		k.put(Kit.S.TREAD, Vector3(x - 8.0 * dir, y - 15.0, tz), Vector3(62.0, 15.0, 8.5), Kit.M.RUST, {"tint": Color(0.070, 0.062, 0.054), "a": Vector4(7.6, 2.4, 0.0, 0.0)})
		_box(x, dir, -56.0, 40.0, y, 8.5, 21.5, tz - 5.0, tz + 6.6, {"tint": dark, "wear": 0.6, "r": 3.0, "b": Vector4(0.9, 0.0, 0.0, 1.0)})
		for e in [[-58.0, 10.6, 5.0], [42.0, 11.4, 9.0]]:
			k.put(Kit.S.SHEAVE, Vector3(x + float(e[0]) * dir, y - 15.0, tz + 5.4), Vector3(float(e[1]), float(e[1]), 3.6), Kit.M.PAINT, {"tint": dark * 0.9, "wear": 0.8, "a": Vector4(2.6, 1.0, 3.4, float(e[2]))})
		for i in 5:
			disc(Vector3(x + (-40.0 + 16.0 * float(i)) * dir, y - 6.0, tz + 5.6), 4.0, 2.2, Kit.M.RUST, {"tint": Color(0.062, 0.056, 0.050)})
	_box(x, dir, -30.0, 16.0, y, 18.0, 34.0, z - 30.0, z + 30.0, {"tint": DEEP, "wear": 0.5})
	# 차대
	for s in [-1.0, 1.0]:
		p.beam(Vector3(x - 206.0 * dir, y - 41.0, z + 24.0 * float(s)), Vector3(x + 122.0 * dir, y - 41.0, z + 24.0 * float(s)), 7.0, 4.6, dark, 0.65, 90.0, 1.4, 1.6, 44.0, 1.0)
	for e in [-196.0, -90.0, 30.0, 112.0]:
		_box(x, dir, float(e) - 4.0, float(e) + 4.0, y, 36.0, 47.0, z - 22.0, z + 22.0, {"tint": dark, "wear": 0.6, "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	# 호퍼. 위로 벌어진 쇠통이고 바깥에 갈빗대를 붙였다
	var hc := Vector3(x - 150.0 * dir, y - 86.0, z)
	k.put(Kit.S.TAPER, hc, Vector3(74.0, 24.0, 43.0), Kit.M.PAINT, paint.merged({"a": Vector4(1.0, 0.60, 2.4, 0.35), "takes": true}))
	for s in [-1.0, 1.0]:
		bar(Vector3(hc.x - 75.0, hc.y - 24.0, z + 43.0 * float(s)), Vector3(hc.x + 75.0, hc.y - 24.0, z + 43.0 * float(s)), 2.4, 2.4, tint * 0.9, Kit.M.PAINT, {"wear": 0.8, "b": Vector4(0.9, 0.0, 0.0, 1.0)})
		bar(Vector3(hc.x + 74.0 * float(s), hc.y - 24.0, z - 43.0), Vector3(hc.x + 74.0 * float(s), hc.y - 24.0, z + 43.0), 2.4, 2.4, tint * 0.9, Kit.M.PAINT, {"wear": 0.8, "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	for e in [-0.80, -0.46, -0.06, 0.40, 0.78]:
		var t: float = float(e)
		bar(Vector3(hc.x + 73.0 * t, hc.y - 22.0, z + 43.6), Vector3(hc.x + 73.0 * t * 0.62, hc.y + 23.0, z + 43.6 * 0.76), 1.7, 2.6, tint * 0.86, Kit.M.PAINT, {"wear": 0.75, "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	bar(Vector3(hc.x - 62.0, hc.y - 1.0, z + 39.4), Vector3(hc.x + 62.0, hc.y - 1.0, z + 39.4), 2.0, 2.0, tint * 0.86, Kit.M.PAINT, {"wear": 0.75, "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	for e in [-192.0, -112.0]:      # 호퍼를 차대에 받친 다리
		for s in [-1.0, 1.0]:
			rod(Vector3(x + float(e) * dir, y - 46.0, z + 24.0 * float(s)), Vector3(x + (float(e) * 0.96 - 6.0) * dir, y - 66.0, z + 28.0 * float(s)), 3.0, dark)
	var load_: bool = bool(o.get("load", true))
	if load_:
		k.put(Kit.S.HEAP, Vector3(hc.x, hc.y - 9.0, z), Vector3(66.0, 11.0, 36.0), Kit.M.GRAVEL, {"tint": DUST * 0.55, "a": Vector4(0.45, 0.4, 8.0, 10.0), "b": Vector4(1.0, 6.0, 0.0, 0.0), "takes": false})
		var d: RandomNumberGenerator = dice(hc)
		for i in 7:
			chunk(Vector3(hc.x + lerpf(-54.0, 54.0, (float(i) + d.randf_range(0.2, 0.8)) / 7.0), hc.y - 14.0, z + d.randf_range(-22.0, 26.0)), Vector3(d.randf_range(8.0, 14.0), d.randf_range(5.0, 8.0), 9.0), {"bars": 1 if i % 3 == 0 else 0, "tint": DUST * d.randf_range(0.55, 0.85)})
	# 떠는 먹임판과 턱의 몸통. 두꺼운 판에 가로세로 갈빗대가 튀어나와 있다
	_box(x, dir, -104.0, -56.0, y, 53.0, 66.0, z - 25.0, z + 25.0, paint.merged({"tint": dark}))
	k.put(Kit.S.TAPER, Vector3(x - 28.0 * dir, y - 78.0, z), Vector3(36.0, 31.0, 28.0), Kit.M.PAINT, paint.merged({"a": Vector4(0.90, 1.0, 0.0, 0.8), "takes": true}))
	for e in [-58.0, -40.0, 2.0]:
		_box(x, dir, float(e) - 1.6, float(e) + 1.6, y, 50.0, 107.0, z + 20.0, z + 33.0, paint)
	for e in [54.0, 80.0, 104.0]:
		_box(x, dir, -62.0, 6.0, y, float(e) - 1.7, float(e) + 1.7, z + 20.0, z + 32.0, paint)
	# 속도를 고르는 바퀴와, 그것을 돌리는 벨트
	var fw := Vector3(x - 18.0 * dir, y - 82.0, z + 41.0)
	k.put(Kit.S.SHEAVE, fw, Vector3(27.0, 27.0, 5.0), Kit.M.PAINT, {"tint": dark * 0.9, "wear": 0.7, "a": Vector4(5.4, 1.6, 5.0, 4.0), "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	disc(fw + Vector3(0.0, 0.0, 6.0), 4.6, 1.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.5, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
	var mw := Vector3(x + 40.0 * dir, y - 70.0, z + 41.0)
	k.put(Kit.S.SHEAVE, mw, Vector3(9.0, 9.0, 4.4), Kit.M.PAINT, {"tint": dark * 0.8, "wear": 0.7, "a": Vector4(2.0, 1.0, 2.4, 0.0)})
	for e in [[-26.6, -8.6], [26.6, 8.6]]:
		bar(fw + Vector3(5.0 * dir, float(e[0]), 0.0), mw + Vector3(2.0 * dir, float(e[1]), 0.0), 0.9, 3.8, Color(0.026, 0.025, 0.024), Kit.M.RUBBER)
	# 엔진실. 문짝과 비늘창과 배기관
	_box(x, dir, 20.0, 122.0, y, 48.0, 104.0, z - 30.0, z + 30.0, paint.merged({"takes": true}))
	for e in [[52.0, 76.0], [78.0, 99.0]]:
		_box(x, dir, float(e[0]), float(e[1]), y, 54.0, 98.0, z + 30.0, z + 31.4, paint.merged({"tint": tint * 1.08}))
		rod(Vector3(x + (float(e[1]) - 3.0) * dir, y - 79.0, z + 32.4), Vector3(x + (float(e[1]) - 3.0) * dir, y - 72.0, z + 32.4), 0.8, Parts.BARE * 0.5, Kit.M.STEEL)
	k.put(Kit.S.SLATS, Vector3(x + 111.0 * dir, y - 78.0, z + 30.6), Vector3(8.6, 18.0, 1.6), Kit.M.PAINT, {"tint": dark, "wear": 0.5, "a": Vector4(4.0, 0.7, 0.9, 0.0)})
	k.put(Kit.S.SLATS, Vector3(x + 64.0 * dir, y - 88.0, z + 31.6), Vector3(9.0, 6.0, 1.4), Kit.M.PAINT, {"tint": dark, "wear": 0.5, "a": Vector4(3.4, 0.7, 0.9, 0.0)})
	_box(x, dir, 22.0, 120.0, y, 103.4, 104.8, z - 28.0, z + 28.0, {"tint": Color(0.050, 0.050, 0.048), "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 1.0)})
	run([Vector3(x + 70.0 * dir, y - 103.0, z - 6.0), Vector3(x + 70.0 * dir, y - 134.0, z - 6.0), Vector3(x + 60.0 * dir, y - 138.0, z - 6.0)], 3.4, {"mat": Kit.M.RUST, "tint": RUSTY})
	k.put(Kit.S.CYL, Vector3(x + 94.0 * dir, y - 110.0, z - 4.0), Vector3(9.0, 6.0, 9.0), Kit.M.PAINT, {"tint": dark, "wear": 0.6, "r": 2.0, "b": Vector4(0.8, 0.0, 0.0, 1.0)})      # 공기 거르개
	# 점검 사다리
	p.ladder(x + 12.0 * dir, y - 104.0, y - 30.0, z + 38.0, 6.0, DARK)
	# 컨베이어와 그것을 드는 가새
	var tail := Vector3(x + 2.0 * dir, y - 21.0, z)
	var head := Vector3(x + 278.0 * dir, y - 122.0, z)
	conveyor(tail, head, {"tint": tint * 0.92, "load": 1.0 if load_ else 0.0})
	for s in [-1.0, 1.0]:
		var hold: Vector3 = tail.lerp(head, 0.70) + Vector3(0.0, 6.0, 19.4 * float(s))
		rod(Vector3(x + 116.0 * dir, y - 44.0, z + 24.0 * float(s)), hold, 2.6, dark)
		rod(hold.lerp(Vector3(x + 116.0 * dir, y - 44.0, z + 24.0 * float(s)), 0.02), hold.lerp(Vector3(x + 116.0 * dir, y - 44.0, z + 24.0 * float(s)), 0.46), 3.8, dark * 0.9)      # 밀어 올리는 유압통
		post(x + 108.0 * dir, y - 132.0, y - 102.0, z + 20.0 * float(s), 2.4, dark)
		rod(Vector3(x + 108.0 * dir, y - 131.0, z + 20.0 * float(s)), tail.lerp(head, 0.88) + Vector3(0.0, -2.0, 19.4 * float(s)), 1.2, dark * 0.8)
	rod(Vector3(x + 108.0 * dir, y - 131.0, z - 20.0), Vector3(x + 108.0 * dir, y - 131.0, z + 20.0), 2.0, dark)
	# 앉은 가루와 흐른 자국
	k.mark(Kit.K.BLEACH, Vector3(hc.x, hc.y + 4.0, z + 40.0), Vector2(70.0, 26.0), Kit.F.WALL, DUST, 0.5)
	k.mark(Kit.K.BLEACH, Vector3(x - 28.0 * dir, y - 70.0, z + 28.0), Vector2(36.0, 30.0), Kit.F.WALL, DUST, 0.55)
	k.mark(Kit.K.RUN, Vector3(x + 74.0 * dir, y - 78.0, z + 30.0), Vector2(46.0, 26.0), Kit.F.WALL, Color(0.050, 0.040, 0.032), 0.5, Vector4(6.0, 0.6, 0.0, 0.0))
	var pile: float = float(o.get("pile", 56.0))
	if pile > 0.0:      # 벨트 끝에서 쏟아진 돌무더기
		k.put(Kit.S.HEAP, Vector3(head.x + 12.0 * dir, y - pile * 0.5 + 1.0, z), Vector3(pile * 1.30, pile * 0.5 + 1.0, minf(pile * 1.1, 60.0)), Kit.M.GRAVEL, {"tint": DUST * 0.66, "a": Vector4(0.03, 0.03, 7.0, 5.0), "b": Vector4(0.70, 3.4, 0.0, 0.0), "takes": false})
	settle(was)
	return head

# 몸의 가운데에서 잰 왼쪽과 오른쪽(dx)과 땅에서 잰 높이로 칠한 상자를 놓는다. dir 이 -1 이면 좌우를 뒤집는다.
func _box(x: float, dir: float, dx0: float, dx1: float, y: float, h0: float, h1: float, z0: float, z1: float, o: Dictionary) -> void:
	var a: float = x + dx0 * dir
	var b: float = x + dx1 * dir
	k.block(Vector3(minf(a, b), y - h1, z0), Vector3(maxf(a, b), y - h0, z1), Kit.M.PAINT, o)

# ── 캐노피와 가림막 ───────────────────────────────────────

# 마당 가운데를 덮은 캐노피. H형강 기둥 네 개 위에 트러스를 걸고 골함석을 얹었다. 함석 몇 장은 떨어져 나가 하늘이 보인다.
# x0~x1 은 기둥의 자리, y 는 트러스의 아래 끝, foot 은 땅, z0 과 z1 은 뒷줄과 앞줄 기둥의 자리다. 등은 트러스에 매단다(shade_lamp 의 stem 을 늘인다). 트러스 아래 끝의 y 를 돌려준다.
# o: high(트러스의 높이 34), over(지붕이 기둥 밖으로 나간 길이 34), tint, tin(함석의 색), gone(빠진 함석의 차례 배열. 적지 않으면 고른다)
func canopy(x0: float, x1: float, y: float, foot: float, z0: float, z1: float, o: Dictionary = {}) -> float:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x0, y, x1))
	var high: float = float(o.get("high", 34.0))
	var over: float = float(o.get("over", 34.0))
	var tint: Color = o.get("tint", DARK * 1.05)
	var tin: Color = o.get("tin", Color(0.150, 0.158, 0.156))
	var top: float = y - high
	for x in [x0, x1]:
		var s: float = 1.0 if float(x) == x0 else -1.0
		for z in [z0, z1]:
			p.beam(Vector3(float(x), top, float(z)), Vector3(float(x), foot, float(z)), 6.4, 6.4, tint, 0.62, 90.0, 1.4, 1.7)
			base(Vector3(float(x), foot, float(z)), 11.0, DEEP)
			for t in [-1.0, 1.0]:      # 밑판과 기둥을 잇는 세모판 대신 짧은 가새
				bar(Vector3(float(x) + 7.0 * float(t), foot - 1.0, float(z)), Vector3(float(x) + 4.0 * float(t), foot - 13.0, float(z)), 1.0, 1.0, DEEP)
			bar(Vector3(float(x), y + 34.0, float(z)), Vector3(float(x) + 34.0 * s, y + 1.0, float(z)), 2.0, 2.4, tint)      # 기둥과 트러스를 잇는 빗대
		p.beam(Vector3(float(x), top + 5.0, z0), Vector3(float(x), top + 5.0, z1), 5.0, 5.0, tint, 0.6, 0.0, 1.2, 1.4)
	for z in [z0, z1]:
		k.put(Kit.S.TRUSS, Vector3((x0 + x1) * 0.5, y - high * 0.5, float(z)), Vector3((x1 - x0) * 0.5 + over * 0.7, high * 0.5, 3.0), Kit.M.PAINT, {"tint": tint, "wear": 0.62, "a": Vector4(high * 1.12, 2.4, 1.5, 1.0), "b": Vector4(0.9, 0.0, 0.0, 1.0), "takes": false})
	# 중도리와 함석. 뒤가 높아 빗물이 앞으로 흐른다
	var a: float = x0 - over
	var b: float = x1 + over
	var fall_: float = 9.0
	for t in [0.03, 0.34, 0.66, 0.97]:
		var pz: float = lerpf(z0 - 14.0, z1 + 14.0, float(t))
		k.bar(Kit.S.CHANNEL, Vector3(a + 3.0, top - 3.0 - fall_ * (1.0 - float(t)), pz), Vector3(b - 3.0, top - 3.0 - fall_ * (1.0 - float(t)), pz), 3.0, 2.0, Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.6, "a": Vector4(0.9, 0.0, 0.0, 0.0)})
	var n: int = maxi(2, int((b - a) / 33.0))
	var gone: Array = o.get("gone", [d.randi_range(1, maxi(1, n / 3)), d.randi_range(n / 2, n - 2)])
	var long_: float = z1 - z0 + 36.0
	var slope: float = rad_to_deg(atan(fall_ / (z1 - z0 + 28.0)))
	for i in n:
		if gone.has(i):
			continue
		var cx: float = a + (b - a) * (float(i) + 0.5) / float(n)
		var loose: bool = d.randf() < 0.12
		k.put(Kit.S.WAVE, Vector3(cx, top - 8.0 - fall_ * 0.5 - (2.0 if loose else 0.0), (z0 + z1) * 0.5), Vector3((b - a) / float(n) * 0.5 + 1.2, long_ * 0.5, 1.6), Kit.M.TIN, {"rot": Vector3(90.0 + slope + (2.0 if loose else 0.0), 0.0, d.randf_range(-0.6, 0.6)), "tint": tin * d.randf_range(0.8, 1.15), "a": Vector4(7.6, 1.5, 0.0, 0.0), "b": Vector4((b - a) / float(n) + 2.0, long_, d.randf_range(0.35, 0.8), 0.0), "seed": 100 + i, "takes": false})
	# 앞 처마의 물받이와 내림관
	k.bar(Kit.S.CHANNEL, Vector3(a - 2.0, top - 1.0, z1 + 19.0), Vector3(b + 2.0, top - 1.0, z1 + 19.0), 3.4, 3.4, Kit.M.PAINT, {"tint": DEEP * 1.2, "wear": 0.6, "a": Vector4(0.8, 0.0, 0.0, 0.0)}, 90.0)
	run([Vector3(x1 + 9.0, top + 1.0, z1 + 18.0), Vector3(x1 + 9.0, top + 16.0, z1 + 18.0), Vector3(x1 + 9.0, top + 30.0, z1 + 4.0), Vector3(x1 + 9.0, foot - 4.0, z1 + 4.0)], 2.4, {"tint": DEEP * 1.2})
	settle(was)
	return y

# 트러스 위에 놓은 발판. y 는 밟는 윗면이다. hang 을 적으면 그 높이(위 구조물의 아래 끝)에서 쇠막대로 매달고, foot 을 적으면 H형강 다리가 땅까지 내려간다.
# o: hang, foot, high(트러스의 높이 22), solid, rail, lip, tint
func truss_walk(x0: float, x1: float, y: float, z0: float, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var high: float = float(o.get("high", 22.0))
	var tint: Color = o.get("tint", DEEP * 1.1)
	_deck(x0, x1, y, z0, z1, o)
	for z in [z0 + 5.0, z1 - 9.0]:
		k.put(Kit.S.TRUSS, Vector3((x0 + x1) * 0.5, y + 4.0 + high * 0.5, float(z)), Vector3((x1 - x0) * 0.5 - 14.0, high * 0.5, 2.0), Kit.M.PAINT, {"tint": tint, "wear": 0.6, "a": Vector4(high * 1.2, 1.6, 1.0, 1.0), "b": Vector4(0.8, 0.0, 0.0, 1.0), "takes": false})
	var at: Array = _feet(x0 + 8.0, x1 - 8.0, y, 118.0, o)
	for e in at:
		var x: float = float(e)
		rod(Vector3(x, y + 4.0 + high, z0 + 5.0), Vector3(x, y + 4.0 + high, z1 - 9.0), 1.6, tint)
		if o.has("hang"):
			for z in [z0 + 5.0, z1 - 9.0]:
				rod(Vector3(x, float(o["hang"]), float(z)), Vector3(x, y + 6.0, float(z)), 1.1, tint * 1.2)
				k.put(Kit.S.BOX, Vector3(x, float(o["hang"]) + 2.0, float(z)), Vector3(3.0, 2.6, 3.0), Kit.M.PAINT, {"tint": tint, "wear": 0.7, "r": 0.5})
	if o.has("foot"):
		var foot: float = float(o["foot"])
		for e in [x0 + 26.0, x1 - 26.0]:
			for z in [z0 + 5.0, z1 - 9.0]:
				p.beam(Vector3(float(e), y + 4.0 + high, float(z)), Vector3(float(e), foot, float(z)), 3.6, 3.6, tint, 0.6, 90.0, 0.9, 1.0)
				base(Vector3(float(e), foot, float(z)), 7.0)
			rod(Vector3(float(e), foot - 14.0, z0 + 5.0), Vector3(float(e), y + 10.0 + high, z1 - 9.0), 1.1, tint)
	if float(o.get("rail", 0.0)) > 0.0:
		p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 3.0, float(o["rail"]), 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	settle(was)

# 공사장을 둘러친 골함석 가림막. 뒤에 비계관 기둥과 가로대가 있고 콘크리트 덩이가 밑을 누른다. y 는 땅, z 는 함석의 앞면이다.
# o: h(88), tint, gone(빠진 장의 차례 배열), bent(앞으로 들뜬 장의 차례 배열), rust(0.45)
func hoarding(x0: float, x1: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z))
	var h: float = float(o.get("h", 88.0))
	var tint: Color = o.get("tint", Color(0.092, 0.118, 0.122))
	var gone: Array = o.get("gone", [])
	var bent: Array = o.get("bent", [])
	var x: float = x0
	var i: int = 0
	while x < x1 - 4.0:
		var w: float = minf(d.randf_range(28.0, 36.0), x1 - x)
		if not gone.has(i):
			var up: float = d.randf_range(-2.0, 2.0)
			var out: float = 9.0 if bent.has(i) else 0.0
			k.put(Kit.S.WAVE, Vector3(x + w * 0.5, y - h * 0.5 + up - 1.0, z - 1.6 + sin(deg_to_rad(out)) * h * 0.5), Vector3(w * 0.5 + 1.4, h * 0.5, 1.6), Kit.M.TIN, {"rot": Vector3(-out, 0.0, d.randf_range(-0.7, 0.7) + out * 0.2), "tint": tint * d.randf_range(0.80, 1.16), "a": Vector4(7.6, 1.5, 0.0, 0.0), "b": Vector4(w + 3.0, h + 4.0, float(o.get("rust", 0.45)) * d.randf_range(0.6, 1.3), 1.0), "seed": 120 + i, "takes": true})
		x += w
		i += 1
	for t in [0.20, 0.80]:
		rod(Vector3(x0, y - h * float(t), z - 5.0), Vector3(x1, y - h * float(t), z - 5.0), 1.3, DEEP * 1.2)
	var q: float = x0 + 12.0
	while q < x1:
		post(q, y - h - 4.0, y, z - 7.6, 1.5, DEEP * 1.2)
		rod(Vector3(q, y - h * 0.72, z - 8.0), Vector3(q, y - 3.0, z - 44.0), 1.3, DEEP * 1.2)
		k.put(Kit.S.ROCK, Vector3(q, y - 5.0, z - 42.0), Vector3(12.0, 6.0, 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "a": Vector4(2.0, 9.0, 0.0, 0.0), "r": 1.0, "wear": 0.8})
		q += d.randf_range(58.0, 78.0)
	settle(was)
