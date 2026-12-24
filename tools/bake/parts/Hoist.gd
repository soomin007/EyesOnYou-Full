extends "res://tools/bake/parts/Cool.gd"

# 막 4(화물 리프트와 감시 회랑)의 부품. 깊은 갱과 맞은편 층들, 갱의 입에 걸친 가시 틀, 층 표시등, 갠트리 크레인, 천장 레일이다.
#     var h: RefCounted = Hoist.new(kit)
#
# 잿빛의 막이다. 비추는 빛은 투광 백 하나(FLOOD)이고, 콘크리트는 ASH, 철골은 IRON 이다. 푸른 역광도 호박색 작업등도 쓰지 않는다. 방은 빛의 자리와 재질의 밝기로 가른다.
# 치수의 근거(1 m 는 32px): 갱의 한 층은 5.5 m(176px)다. 갱은 콘크리트로 벽을 두르고, 세로로 선 안내 레일을 층마다 가로보가 잡는다. 천장 크레인은 벽을 따라 난
# 두 레일 위를 큰 거더가 구르고, 거더 위를 대차가 구르고, 운전실은 거더에 매달린다. 거더의 끝에는 완충기가 있고, 전선은 거더를 따라 늘어진 고리에 걸려 있다.

const FLOOD: Color = Color(1.0, 0.982, 0.920)          # 투광 백(#f1efe6)
const ASH: Color = Color(0.300, 0.298, 0.292)          # 갱의 콘크리트
const INKED: Color = Color(0.040, 0.040, 0.041)      # 벽에 찍은 층 번호의 검은 칠
const IRON: Color = Color(0.112, 0.112, 0.112)         # 철골의 칠

# 물건의 빛깔에서 물을 뺀다. 컨테이너와 방수포처럼 저마다 색이 있던 것을 잿빛의 막에 맞춘다
static func ash(c: Color, left: float = 0.30) -> Color:
	var g: float = c.r * 0.30 + c.g * 0.59 + c.b * 0.11
	return Color(lerpf(g, c.r, left), lerpf(g, c.g, left), lerpf(g, c.b, left))

# ── 갱의 입 ───────────────────────────────────────────────

# 바닥판 밑이 벽이 아니라 갱으로 이어지는 방에 쓴다. 판의 무게는 양옆의 기초 벽과 판 밑에 선 기둥이 받고, 그 사이로 갱의 아래층이 들여다보인다. 가로로 지나는 관은 없다.
# lamp 는 등의 빛 묶음, fill_ 은 고인 빛의 묶음이다.
# o: thick(바닥판의 두께 66), walls([왼쪽, 오른쪽]들), posts([x, 반너비, 윗면]들. 윗면을 적지 않으면 바닥판의 밑이다), lamps([x, 세기]들. 기초 벽 앞에만 단다), drains(바닥의 배수구에서 곧게 내려가는 관의 x 들),
#    back(기초 벽이 갱 쪽으로 들어간 깊이 -264), dim(고인 빛의 세기 0.32)
func well(map: Dictionary, lamp: int, fill_: int, o: Dictionary = {}) -> void:
	var gy: float = MapData.ground_y(map)
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = gy + float(o.get("thick", 66.0))
	var deep: float = gy + 520.0
	var back: float = float(o.get("back", -264.0))
	var was: String = k.zone
	k.zone = "low"
	for e in o.get("walls", []):
		var w: Array = e
		k.solid(Vector3(float(w[0]), foot - 5.0, back), Vector3(float(w[1]), deep, -34.0), Kit.M.CONCRETE, {"tint": ASH * 0.36, "b": Vector4(146.0, 96.0, 1.0, 1.0), "wear": 0.6, "r": 1.2, "seed": 61}, {"sides": "lr"})
	for e in o.get("posts", []):
		var at: Array = e
		var r: float = float(at[1])
		k.solid(Vector3(float(at[0]) - r, float(at[2]) if at.size() > 2 else foot - 5.0, -150.0), Vector3(float(at[0]) + r, deep, -90.0), Kit.M.CONCRETE, {"tint": ASH * 0.40, "b": Vector4(1000.0, 118.0, 0.7, 0.6), "wear": 0.7, "r": 2.4, "seed": 63}, {"sides": "lr"})
	for x in o.get("drains", []):
		p.pipe(Vector3(float(x), foot - 5.0, -25.0), Vector3(float(x), deep, -25.0), 6.0, IRON * 1.2, 118.0, 0.4)
		for y in [foot + 30.0, foot + 148.0]:
			p.plate(Vector3(float(x) - 9.0, float(y) - 1.8, -34.0), Vector3(float(x) + 9.0, float(y) + 1.8, -17.0), IRON, 0.5)
		k.mark(Kit.K.DAMP, Vector3(float(x) + 2.0, foot + 96.0, -34.0), Vector2(20.0, 90.0), Kit.F.WALL, Color.BLACK, 0.7)
	for e in o.get("lamps", []):
		var one: Array = e
		p.tube(Vector3(float(one[0]), foot + 4.6, -14.0), 17.0, float(one[1]), lamp, FLOOD)
	var dim: float = float(o.get("dim", 0.32))
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:      # 긴 등 하나로 두면 표본이 흩어져 반점이 남으므로 잘라 잇는다(Parts.under 와 같다)
		k.rect_light(Vector3(-460.0 + 293.4 * float(i), foot + 18.0, 64.0), Vector3(146.7, 0.0, 0.0), Vector3(0.0, 9.4, 3.5), Vector3(0.0, 0.35, -0.94), Color(1.0, 0.99, 0.97), dim, 46.0, 64.0, fill_)
	k.zone = was

# 갱 앞의 턱. 바닥판 한 토막이다. 갱과 맞닿은 끝(cut 에 적은 "l" 이나 "r")에는 가시 도랑과 같은 검붉은 쇠 모서리를 두르고 앞면에 흰 빗금을 칠한다.
# 돌려주는 것은 덩어리 번호다. 장치를 놓을 때 dev.base 에 적고, 바닥에 납작하게 붙는 것은 k.reopen(번호)로 열고 짓는다.
func landing(x0: float, x1: float, gy: float, back: float, edge: float, cut: String, thick: float = 66.0, seed_: int = 71) -> int:
	var m: int = k.mass(Vector3(x0, gy, back), Vector3(x1, gy + thick, edge), {"sides": "t" + cut, "look": "floor"})
	k.block(Vector3(x0, gy, back), Vector3(x1, gy + 12.0, edge), Kit.M.FLOOR, {"tint": Parts.CONC * 1.05, "b": Vector4(176.0, 0.40, 0.0, 0.0), "wear": 0.7, "r": 0.8, "takes": true, "seed": seed_})
	k.block(Vector3(x0, gy + 11.0, back), Vector3(x1, gy + thick, edge - 1.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.95, "b": Vector4(232.0, 400.0, 0.9, 0.9), "wear": 0.9, "r": 1.6, "takes": true, "seed": seed_ + 1})
	lip(x0 + (4.5 if cut.contains("l") else 0.0), x1 - (4.5 if cut.contains("r") else 0.0), gy, 3.4, edge + 0.3, 0.14)
	var trim: Dictionary = {"tint": Parts.DANGER, "wear": 0.55, "r": 0.5, "b": Vector4(0.8, 0.0, 0.06, 0.0)}
	for c in cut:
		var x: float = x0 if c == "l" else x1
		var d: float = 1.0 if c == "l" else -1.0
		k.block(Vector3(minf(x, x + 4.5 * d), gy - 0.3, back), Vector3(maxf(x, x + 4.5 * d), gy + 15.0, edge + 0.6), Kit.M.PAINT, trim)
		k.mark(Kit.K.HAZARD, Vector3(x + 51.0 * d, gy + 14.0, edge - 1.0), Vector2(42.0, 6.0), Kit.F.WALL, Color(0.34, 0.33, 0.30), 0.60, Vector4(15.0, 1.0, 0.0, 0.0))
	k.close()
	return m

# 갱의 입에 걸친 가시 틀. 갱으로 내려가지 못하게 질러 둔 것이다. 앞의 엇살 보와 뒤의 보가 양쪽 턱에 걸리고, 가로지른 보 위로 가시 줄이 나란히 간다.
# 바닥이 없으므로 줄 사이로 갱의 아래층이 내려다보인다. 가시의 x 와 높이는 바닥에 판 가시 도랑(Parts.trench)과 같다.
#   e  배치 자료의 가시 하나({"x", "w"})     x0 x1  두 턱의 끝     cross  앞뒤로 가로지른 보의 x 들     piers  가시 줄이 비켜 가는 벽([왼쪽, 오른쪽, 앞면 z]들)
func spike_bed(e: Dictionary, x0: float, x1: float, gy: float, back: float, edge: float, cross: Array, piers: Array = []) -> void:
	var low: float = gy + 12.0
	var tips: float = gy - 30.0
	var half: float = float(e["w"]) * 0.5
	var first: float = float(e["x"]) - floorf(half) + 18.0
	var many: int = int((float(e["x"]) + half - 12.0 - (first - 6.0)) / 24.0) + 1
	var h: float = low - 2.6 - tips
	var rust: Dictionary = {"tint": Color(0.062, 0.050, 0.042), "wear": 0.3, "r": 0.4, "b": Vector4(1.0, 0.6, 0.0, 0.0)}
	for i in maxi(1, int(floorf((edge - back - 40.0) / 63.0)) + 1):      # 도랑(42)보다 성글어야 줄 사이로 갱이 보이고 덜 어지럽다
		var z: float = edge - 10.0 - 63.0 * float(i)
		var gaps: Array = piers.filter(func(g: Array) -> bool: return z - 8.0 < float(g[2]))
		var stops: Array = [x0]
		for g in gaps:
			stops.append_array([float(g[0]), float(g[1])])
		stops.append(x1)
		k.card(z + 5.0)
		for j in range(0, stops.size(), 2):
			k.block(Vector3(float(stops[j]), low - 2.6, z - 5.0), Vector3(float(stops[j + 1]), low + 5.0, z + 5.0), Kit.M.PAINT, rust)
		var half_step: bool = i % 2 == 1
		for j in many - (1 if half_step else 0):
			var x: float = first + 24.0 * (float(j) + (0.5 if half_step else 0.0))
			if gaps.any(func(g: Array) -> bool: return x > float(g[0]) - 9.0 and x < float(g[1]) + 9.0):
				continue
			k.put(Kit.S.CONES, Vector3(x, tips + h * 0.5, z), Vector3(3.6, h * 0.5, 3.6), Kit.M.SPIKE,
				{"rot": Vector3(0.0, 45.0, 0.0), "tint": Parts.TIP, "wear": 0.8, "a": Vector4(8.0, 3.4, 1.0, 0.0), "b": Vector4(0.62 if i == 0 else 0.16, 0.62, 0.0, 0.0)})
			k.put(Kit.S.BOX, Vector3(x, low - 3.0, z), Vector3(4.0, 0.8, 4.0), Kit.M.STEEL, {"rot": Vector3(0.0, 45.0, 0.0), "tint": Color(0.20, 0.17, 0.145), "r": 0.85, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
		k.uncard()
	for x in cross:      # 줄을 받치는 보. 뒤쪽 끝에서 앞의 엇살 보까지 간다
		k.solid(Vector3(float(x) - 4.5, low + 5.2, back), Vector3(float(x) + 4.5, low + 21.0, edge - 12.0), Kit.M.PAINT, {"tint": IRON * 0.55, "wear": 0.3, "r": 0.6, "b": Vector4(0.6, 0.0, 0.0, 1.0)}, {"sides": "tlr"})
	# 앞의 엇살 보. 턱의 앞면과 두께가 같고 윗줄에 검붉은 띠를 둘렀다
	k.card(edge)
	k.put(Kit.S.TRUSS, Vector3((x0 + x1) * 0.5, low + 29.0, edge - 5.0), Vector3((x1 - x0) * 0.5, 24.0, 3.6), Kit.M.PAINT, {"tint": IRON * 0.8, "wear": 0.4, "a": Vector4(58.0, 3.6, 2.0, 1.0), "b": Vector4(0.7, 0.0, 0.0, 0.0)})
	k.block(Vector3(x0, low - 1.6, edge - 4.0), Vector3(x1, low + 5.6, edge), Kit.M.PAINT, {"tint": Parts.DANGER * 0.9, "wear": 0.55, "r": 0.5, "b": Vector4(0.8, 0.0, 0.05, 0.0)})
	k.uncard()

# ── 갱 ────────────────────────────────────────────────────

# 갱 맞은편에 보이는 층들의 단면. 층마다 바닥판이 갱 쪽으로 나와 있고 그 사이가 방이다. 불 켜진 칸과 꺼진 칸, 벽으로 막은 칸이 섞여 깊이와 크기를 알린다.
# 밟는 자리로 읽히지 않도록 판의 앞면은 어둡고 앞에 난간이 선다. 카메라가 오르내려도 끝이 보이지 않을 만큼 위아래로 짓는다.
#   cols  기둥의 x 들. 처음과 끝이 층의 양 끝이다     z  판의 앞 끝     deep  방의 깊이     lit  불 켜진 칸 [왼쪽 기둥의 차례, 층, 세기]들. 0 층의 바닥이 base 다
# o: step(층의 높이 176), base(560), group(1), shut(벽으로 막은 칸의 몫 0.28), seed, tint, post(기둥의 반너비 20)
func storeys(cols: Array, z: float, deep: float, lit: Array, o: Dictionary = {}) -> void:
	var step: float = float(o.get("step", 176.0))
	var base: float = float(o.get("base", 560.0))
	var s: float = (1300.0 - z) / 1300.0
	var top: float = -30.0 - 215.0 * s
	var low: float = 250.0 + 600.0 * s
	var x0: float = float(cols[0])
	var x1: float = float(cols[-1])
	var back: float = z - deep
	var post_: float = float(o.get("post", 20.0))
	var tint: Color = o.get("tint", ASH * 0.80)
	var c: Dictionary = {"tint": tint, "b": Vector4(1.0, 0.0, 0.0, 0.0)}
	var dark: Dictionary = {"tint": IRON * 1.0, "b": Vector4(0.0, 0.0, 0.0, 0.0)}
	var d := RandomNumberGenerator.new()
	d.seed = int(o.get("seed", 41))
	k.block(Vector3(x0, top, back - 40.0), Vector3(x1, low, back), Kit.M.PLAIN, c)
	for i in range(int(ceilf((top - base) / step)), int(floorf((low - base) / step)) + 1):
		var y: float = base + step * float(i)
		k.solid(Vector3(x0, y, back), Vector3(x1, y + 22.0, z), Kit.M.PLAIN, c, {"sides": "tb"})
		k.block(Vector3(x0, y + 22.0, z - 40.0), Vector3(x1, y + 36.0, z - 14.0), Kit.M.PLAIN, c)
		for j in cols.size() - 1:
			var a: float = float(cols[j]) + post_
			var b: float = float(cols[j + 1]) - post_
			var on: Array = lit.filter(func(e: Array) -> bool: return int(e[0]) == j and int(e[1]) == i)
			var kind: float = d.randf() if on.is_empty() else 0.9
			var side: float = d.randf()
			var ceiling: float = y - step + 36.0
			if kind < float(o.get("shut", 0.28)):      # 벽으로 막은 칸. 더러 문이 하나 있다
				k.block(Vector3(a, ceiling, z - 70.0), Vector3(b, y, z - 50.0), Kit.M.PLAIN, c)
				if side < 0.5:
					k.block(Vector3(lerpf(a, b, 0.42), y - 74.0, z - 52.0), Vector3(lerpf(a, b, 0.42) + 38.0, y, z - 46.0), Kit.M.PLAIN, dark)
				continue
			if kind < 0.46:      # 반쯤 내린 셔터
				var drop: float = 34.0 + 70.0 * side
				k.put(Kit.S.PLATES, Vector3((a + b) * 0.5, ceiling + drop * 0.5, z - 55.0), Vector3((b - a) * 0.5, drop * 0.5, 4.0), Kit.M.PLAIN, {"tint": IRON * 1.4, "a": Vector4(9.0, 0.5, 0.0, 0.0), "r": 0.6})
			k.put(Kit.S.RAILING, Vector3((a + b) * 0.5, y - 18.0, z - 8.0), Vector3((b - a) * 0.5 + post_, 18.0, 2.0), Kit.M.PLAIN, {"tint": IRON * 0.9, "a": Vector4(43.0, 1.4, 1.0, 4.0)})
			if side < 0.72:      # 안쪽 벽의 문
				var dx: float = lerpf(a, b, 0.16 + 0.55 * side)
				k.block(Vector3(dx, y - 74.0, back - 2.0), Vector3(dx + 40.0, y, back + 6.0), Kit.M.PLAIN, dark)
			if side > 0.45:      # 안쪽에 세워 둔 함
				var bx: float = lerpf(a, b, 0.08 + 0.6 * (1.0 - side))
				k.block(Vector3(bx, y - 62.0, back + 40.0), Vector3(bx + 56.0, y, back + 96.0), Kit.M.PLAIN, {"tint": ASH * (0.35 + 0.5 * side)})
			for e in on:
				p.tube(Vector3(lerpf(a, b, 0.55), ceiling + 14.0, z - deep * 0.55), minf(34.0, (b - a) * 0.3), 420.0 * float((e as Array)[2]), int(o.get("group", 1)), FLOOD)
	for j in range(1, cols.size() - 1):
		var x: float = float(cols[j])
		var w: float = post_ + float((j * 7) % 3) * 5.0
		k.block(Vector3(x - w, top, z - 44.0), Vector3(x + w, low, z - 20.0), Kit.M.PLAIN, c)

# 층 표시등. 콘크리트에 칠한 층 번호를 위에서 비추는 긴 갓등이다. 벽에서 나온 두 팔이 갓을 들고, 빛은 번호를 쓸고 발치까지 내려간다. 전선관은 위의 보로 올라간다.
#   word 번호   at 번호의 가운데(z 는 벽의 앞면)   size 글자의 높이   power 벽에 닿는 빛의 세기   left 칠이 남은 정도
# o: group, up(전선관이 올라가는 높이의 y), floor_(바닥으로 내려가는 빛의 세기. 벽에 닿는 빛의 몇 배인가 0.8), reach(갓이 벽에서 나온 길이 64), wide(갓의 반너비 38)
func level_mark(word: String, at: Vector3, size: float, power: float, left: float, o: Dictionary = {}) -> void:
	k.letters(word, at, size, Kit.F.WALL, INKED, left)      # 등 밑이라 흰 칠은 벽과 함께 하얗게 바랜다. 검은 칠이라야 읽힌다
	var reach: float = float(o.get("reach", 92.0))
	var half: float = float(o.get("wide", 38.0))
	var group: int = int(o.get("group", 1))
	var g := Vector3(at.x, at.y - size * 0.5 - 52.0, at.z + reach)
	var dir: Vector3 = Vector3(0.0, 0.80, -0.60).normalized()
	var was: int = k._p.size()
	for s in [-1.0, 1.0]:      # 벽판에서 나온 두 팔
		var x: float = at.x + half * 0.62 * float(s)
		p.plate(Vector3(x - 4.0, g.y - 13.0, at.z), Vector3(x + 4.0, g.y + 3.0, at.z + 2.4), IRON, 0.5)
		rod(Vector3(x, g.y - 6.0, at.z + 2.0), Vector3(x, g.y - 6.0, g.z - 4.0), 1.5, IRON)
	p.conduit(Vector3(at.x, float(o.get("up", -300.0)), at.z + 2.0), Vector3(at.x, g.y - 14.0, at.z + 2.0), 1.6)
	p.plate(Vector3(at.x - 5.0, g.y - 18.0, at.z), Vector3(at.x + 5.0, g.y - 4.0, at.z + 5.0), IRON, 0.5)
	settle(was)
	k.card(g.z + 6.0)      # 접은 철판 갓. 앞이 조금 더 내려와 눈부심을 가린다
	var q := Basis(Vector3.RIGHT, dir.cross(Vector3.RIGHT), dir).get_rotation_quaternion()
	k.put(Kit.S.BOX, g - dir * 4.0, Vector3(half + 3.0, 8.0, 3.0), Kit.M.PAINT, {"quat": q, "tint": IRON * 1.3, "wear": 0.4, "r": 1.4, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.uncard()
	lens(g, Vector3(half, 0.0, 0.0), dir.cross(Vector3.RIGHT) * 5.0, dir, power, {"group": group, "col": FLOOD, "glass": FLOOD, "shine": 7.0, "inner": 46.0, "outer": 80.0, "throw": 0.0})
	k.rect_light(g + Vector3(0.0, 4.0, 4.0), Vector3(half, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 1.0, 0.10).normalized(), FLOOD, power * float(o.get("floor_", 0.8)), 26.0, 60.0, group)

# 환승 궤도. 방을 가로지르는 큰 보 하나에서 내려온 매단 쇠가 레일의 두 봉을 뒤에서 잡는다. 발판은 매단 쇠의 앞을 지나간다.
#   x0 x1  보의 양 끝     y  보의 윗면     z  보의 가운데     hangs  [x, 레일의 높이]들     rests  보를 떠받치는 받침쇠 [x, 벽의 앞면 z]들
func transfer(x0: float, x1: float, y: float, z: float, hangs: Array, rests: Array) -> void:
	k.mass(Vector3(x0, y, z - 10.0), Vector3(x1, y + 30.0, z + 10.0), {"sides": "tb"})
	p.beam(Vector3(x0, y + 15.0, z), Vector3(x1, y + 15.0, z), 10.0, 15.0, IRON * 1.1, 0.3, 90.0, 2.4, 2.8, 0.0, 1.0)
	k.close()
	for e in rests:      # 벽에서 나온 까치발이 보의 밑을 받친다
		var r: Array = e
		var x: float = float(r[0])
		k.solid(Vector3(x - 7.0, y + 30.6, float(r[1])), Vector3(x + 7.0, y + 40.0, z + 13.0), Kit.M.PAINT, {"tint": IRON * 0.9, "wear": 0.4, "r": 0.6, "b": Vector4(0.6, 0.0, 0.0, 0.0)}, {"sides": "lrb"})
		k.card(float(r[1]) + 2.0)
		p.bolted(Vector3(x, y + 48.0, float(r[1])), Vector2(12.0, 22.0), 2.0, IRON, Vector2(8.0, 9.0))
		k.uncard()
	for e in hangs:
		hanger_rod(float((e as Array)[0]), y + 30.0, float((e as Array)[1]) + 4.6, z)

# 보의 아랫날개(top)에서 내려와 레일의 두 봉(높이 y)을 뒤에서 잡는 매단 쇠. 발판의 뒤 끝(z -34)보다 뒤에 있어서 발판이 앞을 지나간다
func hanger_rod(x: float, top: float, y: float, z: float) -> void:
	k.card(z + 6.0)
	p.plate(Vector3(x - 7.0, top, z - 6.0), Vector3(x + 7.0, top + 4.0, z + 6.0), IRON, 0.5)
	k.bar(Kit.S.CYL, Vector3(x, top + 3.0, z), Vector3(x, y + 6.0, z), 1.5, 1.5, Kit.M.PLAIN, DULL)
	k.uncard()
	k.solid(Vector3(x - 2.0, y - 6.5, z - 2.0), Vector3(x + 2.0, y + 6.5, -24.4), Kit.M.PLAIN, DULL, {"sides": "lrt"})

# ── 천장 크레인 ───────────────────────────────────────────

# 매달린 크레인. 다리 보가 앞뒤 두 레일의 밑날개를 물고 옆으로 구른다. 앞 끝 밑에 운전실이 달렸고, 다리 보를 따라 대차가 구르며 갈고리를 내린다.
#   x  다리 보의 가운데     y  레일 보의 아랫면     z0 z1  먼 레일과 가까운 레일의 깊이     tow  대차의 깊이     hook  갈고리 덩이의 높이
func crane_bridge(x: float, y: float, z0: float, z1: float, tow: float, hook: float) -> void:
	const HALF: float = 46.0
	var tint: Color = IRON * 1.35
	for s in [-1.0, 1.0]:      # 두 줄 다리 보
		var bx: float = x + (HALF - 9.0) * float(s)
		k.solid(Vector3(bx - 9.0, y + 14.0, z0 - 20.0), Vector3(bx + 9.0, y + 52.0, z1 + 8.0), Kit.M.PAINT, {"tint": tint, "wear": 0.36, "r": 1.0, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 81}, {"sides": "lrb"})
	for z in [z0, z1]:      # 레일을 무는 대차. 바퀴 둘이 밑날개 위를 구른다
		k.mass(Vector3(x - 74.0, y - 9.0, float(z) - 15.0), Vector3(x + 74.0, y + 15.0, float(z) + 15.0), {"sides": "lrb"})
		p.plate(Vector3(x - 74.0, y + 2.0, float(z) - 14.0), Vector3(x + 74.0, y + 15.0, float(z) + 14.0), tint * 0.9, 0.4)
		for wx in [-58.0, -26.0, 26.0, 58.0]:
			k.put(Kit.S.CYL, Vector3(x + float(wx), y - 1.0, float(z) + 12.6), Vector3(7.0, 2.0, 7.0), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.5, "r": 0.8, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
		for s in [-1.0, 1.0]:      # 끝의 고무 완충기
			k.put(Kit.S.CYL, Vector3(x + 78.0 * float(s), y + 8.0, float(z)), Vector3(4.6, 4.0, 4.6), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.BLACK, "r": 1.0})
		k.close()
	k.solid(Vector3(x - HALF - 6.0, y + 4.0, tow - 34.0), Vector3(x + HALF + 6.0, y + 20.0, tow + 34.0), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.4, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0)}, {"sides": "lrb"})
	for s in [-1.0, 1.0]:
		k.card(tow)
		for d in [0.0, 5.0]:
			p.rope(Vector3(x + (17.0 + float(d)) * float(s), y + 18.0, tow), Vector3(x + (17.0 + float(d)) * float(s), hook - 30.0, tow), 1.3)
		k.uncard()
	k.mass(Vector3(x - 31.0, hook - 40.0, tow - 14.0), Vector3(x + 31.0, hook + 18.0, tow + 14.0), {"sides": "lrb"})
	p.plate(Vector3(x - 30.0, hook - 38.0, tow - 13.0), Vector3(x + 30.0, hook + 4.0, tow + 13.0), tint * 1.1, 0.5)
	p.plate(Vector3(x - 15.0, hook + 4.0, tow - 11.0), Vector3(x + 15.0, hook + 17.0, tow + 11.0), tint * 0.9, 0.5)
	for s in [-1.0, 1.0]:      # 옆판 너머로 보이는 도르래의 축
		k.put(Kit.S.CYL, Vector3(x + 15.0 * float(s), hook - 17.0, tow + 13.2), Vector3(5.0, 0.8, 5.0), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.5, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	k.close()
	k.card(tow)      # 갈고리. 목과 굽은 쇠
	rod(Vector3(x, hook + 16.0, tow), Vector3(x, hook + 34.0, tow), 5.0, Parts.BARE * 0.30, Kit.M.STEEL, {"b": Vector4(0.3, 0.0, 0.0, 0.0)})
	k.put(Kit.S.TUBE, Vector3(x, hook + 54.0, tow), Vector3(24.0, 5.0, 24.0), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.30, "a": Vector4(9.0, 0.0, 0.0, 0.0), "r": 2.0, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	k.uncard()

# 크레인의 운전실. 다리 보의 앞 끝에 두 기둥으로 매달린 상자다. 아래 절반은 철판이고 위는 유리창이다. 속에는 의자와 조종대가 있고 천장등 하나가 약하게 켜져 있다.
#   x  가운데     y0 y1  지붕과 바닥     z  앞면     up  매단 기둥이 닿는 높이
func crane_cab(x: float, y0: float, y1: float, z: float, up: float, group: int) -> void:
	const HALF: float = 60.0
	const DEEP_: float = 84.0
	var tint: Color = IRON * 1.6
	var sill: float = lerpf(y0, y1, 0.60)
	var back: float = z - DEEP_
	for s in [-1.0, 1.0]:      # 매단 기둥
		k.solid(Vector3(x + 38.0 * float(s) - 5.0, up, z - 46.0), Vector3(x + 38.0 * float(s) + 5.0, y0 + 1.0, z - 34.0), Kit.M.PAINT, {"tint": tint * 0.7, "wear": 0.4, "r": 0.5, "b": Vector4(0.6, 0.0, 0.0, 0.0)}, {"sides": "lr"})
	k.card(back)      # 뒷벽과 문
	k.block(Vector3(x - HALF, y0 + 2.0, back - 3.0), Vector3(x + HALF, y1, back), Kit.M.PLAIN, {"tint": ASH * 0.8, "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": true})
	k.block(Vector3(x - 46.0, y0 + 10.0, back), Vector3(x - 18.0, y1, back + 1.4), Kit.M.PLAIN, {"tint": ASH * 0.5, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
	k.uncard()
	for s in [-1.0, 1.0]:      # 옆벽의 아래 절반
		k.solid(Vector3(x + HALF * float(s) - 1.6, sill, back), Vector3(x + HALF * float(s) + 1.6, y1, z - 2.0), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.35, "b": Vector4(0.5, 0.0, 0.0, 0.0)}, {"sides": "lr"})
	k.card(z - 40.0)      # 의자와 조종대
	k.block(Vector3(x - 6.0, y1 - 34.0, z - 52.0), Vector3(x + 18.0, y1 - 28.0, z - 30.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.030, 0.030), "r": 2.0})
	k.block(Vector3(x - 8.0, sill - 22.0, z - 52.0), Vector3(x - 2.0, y1 - 28.0, z - 30.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.030, 0.030), "r": 2.0})
	rod(Vector3(x + 6.0, y1 - 28.0, z - 40.0), Vector3(x + 6.0, y1 - 2.0, z - 40.0), 2.4, IRON * 0.5)
	k.block(Vector3(x + 28.0, sill - 10.0, z - 50.0), Vector3(x + 44.0, y1 - 1.0, z - 26.0), Kit.M.PLAIN, {"tint": IRON * 0.8, "r": 1.5})
	for e in [31.0, 39.0]:
		rod(Vector3(x + float(e), sill - 10.0, z - 38.0), Vector3(x + float(e) - 3.0, sill - 20.0, z - 38.0), 0.9, IRON * 0.8)
	k.uncard()
	k.mass(Vector3(x - HALF - 6.0, y1 - 1.0, back - 4.0), Vector3(x + HALF + 6.0, y1 + 7.0, z + 4.0))      # 바닥
	p.plate(Vector3(x - HALF - 6.0, y1, back - 4.0), Vector3(x + HALF + 6.0, y1 + 7.0, z + 4.0), tint * 0.7, 0.5)
	k.close()
	k.mass(Vector3(x - HALF - 4.0, y0 - 6.0, back - 4.0), Vector3(x + HALF + 4.0, y0 + 3.0, z + 5.0), {"sides": "lrb"})      # 지붕
	p.plate(Vector3(x - HALF - 4.0, y0 - 6.0, back - 4.0), Vector3(x + HALF + 4.0, y0 + 3.0, z + 5.0), tint * 0.8, 0.4, 1.0)
	k.close()
	k.card(z)      # 앞면. 철판과 창살
	k.block(Vector3(x - HALF, sill, z - 3.0), Vector3(x + HALF, y1, z), Kit.M.PAINT, {"tint": tint, "wear": 0.40, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 86})
	for e in [-HALF + 2.0, 12.0, HALF - 2.0]:
		k.block(Vector3(x + float(e) - 2.2, y0 + 3.0, z - 3.0), Vector3(x + float(e) + 2.2, sill, z), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.4, "r": 0.4})
	k.block(Vector3(x - HALF, sill - 3.0, z - 3.0), Vector3(x + HALF, sill + 1.0, z + 2.0), Kit.M.PAINT, {"tint": tint * 0.9, "wear": 0.5, "r": 0.4})
	k.uncard()
	k.card(z - 44.0)
	p.tube(Vector3(x - 8.0, y0 + 8.0, z - 44.0), 17.0, 26.0, group, FLOOD)
	k.uncard()

# 크레인 레일에 매단 고정 화물대. 레일 보 밑에 가로 멍에 둘을 걸고 거기서 봉 넷이 내려와 판을 든다. rail 은 레일 보의 아랫면이다.
func slung_deck(at: Vector3, rail: float, z: float) -> void:
	var xs: Array = [at.x + 13.0, at.y - 13.0]
	hung(at.x, at.y, at.z, rail + 7.0, xs)
	for x in xs:
		k.solid(Vector3(float(x) - 5.0, rail - 0.4, minf(-72.0, z - 12.0)), Vector3(float(x) + 5.0, rail + 8.0, 6.0), Kit.M.PAINT, {"tint": IRON, "wear": 0.4, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0)}, {"sides": "lrb"})

# 하역장으로 열린 화물문. 문짝은 위의 통에 감겨 있고 아랫자락만 조금 내려와 있다. 벽에 뚫은 네모 [x0, x1] x [y0, foot] 의 앞에 붙는다. z 는 벽의 앞면이다.
func cargo_door(x0: float, x1: float, y0: float, foot: float, z: float, low: float) -> void:
	for s in [[x0 - 7.0, x0 + 3.0], [x1 - 3.0, x1 + 7.0]]:      # 문짝이 타는 홈통
		k.solid(Vector3(float(s[0]), y0 - 6.0, z), Vector3(float(s[1]), foot, z + 11.0), Kit.M.PAINT, {"tint": IRON * 1.2, "wear": 0.5, "r": 0.8, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true}, {"sides": "lr"})
		k.solid(Vector3(float(s[0]) - 6.0, foot - 46.0, z), Vector3(float(s[1]) + 6.0, foot, z + 16.0), Kit.M.PAINT, {"tint": Color(0.30, 0.295, 0.28), "wear": 0.8, "r": 1.0, "b": Vector4(0.8, 0.0, 0.0, 0.0)}, {"sides": "lrt"})
	k.solid(Vector3(x0 - 14.0, y0 - 40.0, z), Vector3(x1 + 14.0, y0 - 2.0, z + 40.0), Kit.M.PAINT, {"tint": IRON * 1.4, "wear": 0.4, "r": 2.0, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true}, {"sides": "lrb"})
	k.card(z + 6.0)
	k.put(Kit.S.PLATES, Vector3((x0 + x1) * 0.5, (y0 + low) * 0.5 - 4.0, z + 5.0), Vector3((x1 - x0) * 0.5, (low - y0) * 0.5 + 4.0, 2.4), Kit.M.PAINT, {"tint": ASH * 0.8, "wear": 0.4, "a": Vector4(9.0, 0.6, 0.0, 0.0), "r": 0.6, "b": Vector4(0.7, 0.0, 0.0, 0.0)})
	k.block(Vector3(x0, low - 2.0, z + 2.0), Vector3(x1, low + 5.0, z + 9.0), Kit.M.RUBBER, {"tint": Parts.BLACK, "r": 1.4})
	k.uncard()

# ── 감시 회랑 ─────────────────────────────────────────────

# 천장에 바짝 붙은 긴 등. 같은 길이의 등기구를 이어 달아 한 줄로 보인다. x0~x1 을 채우고, off 에 적은 차례의 것은 꺼져 있다. y 는 천장의 아랫면이다.
func light_run(x0: float, x1: float, y: float, z: float, power: float, group: int, off: Array = []) -> void:
	var many: int = maxi(1, int(round((x1 - x0) / 118.0)))
	var step: float = (x1 - x0) / float(many)
	k.mass(Vector3(x0, y + SOLE, z - 11.0), Vector3(x1, y + 9.0, z + 11.0), {"sides": "b", "tol": 3.0})
	k.block(Vector3(x0, y + SOLE, z - 5.0), Vector3(x1, y + 4.0, z + 5.0), Kit.M.PAINT, {"tint": IRON * 1.2, "wear": 0.3, "r": 0.4, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	for i in many:
		var a: float = x0 + step * float(i) + 3.0
		k.block(Vector3(a, y + 3.0, z - 10.0), Vector3(a + step - 6.0, y + 8.0, z + 10.0), Kit.M.PAINT, {"tint": ASH * 0.9, "wear": 0.3, "r": 0.8, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
	k.close()
	for i in many:
		var mid: float = x0 + step * (float(i) + 0.5)
		var half: float = step * 0.5 - 8.0
		var on: bool = not off.has(i)
		var keep: int = k.kind
		k.card(z + 6.0)
		k.kind = Kit.LENS if on else keep
		k.put(Kit.S.BOX, Vector3(mid, y + 9.0, z), Vector3(half, 1.6, 6.0), Kit.M.LAMP if on else Kit.M.PLAIN, {"tint": FLOOD if on else Color(0.10, 0.10, 0.10), "b": Vector4(5.0 if on else 0.2, 0.0, 0.0, 0.0), "r": 0.6})
		k.kind = keep
		k.uncard()
		if on:
			k.rect_light(Vector3(mid, y + 11.0, z), Vector3(half, 0.0, 0.0), Vector3(0.0, 0.0, 6.0), Vector3(0.0, 1.0, 0.0), FLOOD, power, 58.0, 84.0, group)

# 구간이 바뀌는 자리의 틀. 벽에서 나온 기둥과 천장을 건너는 보가 한 테를 이룬다. 회랑을 비스듬히 볼 때 깊이를 알려 준다.
func portal(x: float, lid: float, foot: float, back: float, half: float = 15.0) -> void:
	var o: Dictionary = {"tint": IRON * 1.25, "wear": 0.42, "r": 1.4, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true, "seed": 91}
	k.solid(Vector3(x - half, lid + SOLE, back), Vector3(x + half, foot, back + 34.0), Kit.M.PAINT, o, {"sides": "lr"})
	k.solid(Vector3(x - half, lid - 4.0, back + 30.0), Vector3(x + half, lid + 20.0, -46.0), Kit.M.PAINT, o, {"sides": "lrb"})
	k.card(back + 35.0)
	for y in [lid + 52.0, lid + 214.0, foot - 150.0, foot - 34.0]:
		p.bolted(Vector3(x, float(y), back + 34.0), Vector2(half - 3.0, 13.0), 1.6, IRON * 1.1, Vector2(9.0, 9.0))
	k.uncard()

# 대피 칸의 속. 흰 등 하나가 칸을 밝히고, 뒷벽에는 열린 배선함이나 정비 도구가 걸려 있다. 칸의 벽과 표지와 하늘색 띠는 Devices.niche 가 짓는다.
# x 는 칸의 가운데, foot 은 바닥, half 는 반너비다. kind: 0 배선함, 1 공구판, 2 소화기와 비상 전화
func niche_fit(x: float, foot: float, half: float, kind: int, power: float, group: int) -> void:
	const WALL: float = -86.0
	var top: float = foot - 210.0
	p.tube(Vector3(x + half * 0.10, top + 9.0, -66.0), half * 0.46, power, group, FLOOD)
	k.card(WALL + 3.0)
	match kind:
		0:      # 문을 떼어 낸 배선함. 굵은 전선이 위에서 들어와 아래로 나간다
			k.block(Vector3(x - 66.0, top + 40.0, WALL), Vector3(x - 14.0, top + 118.0, WALL + 3.0), Kit.M.PAINT, {"tint": IRON * 1.2, "wear": 0.4, "r": 0.6})
			k.block(Vector3(x - 62.0, top + 44.0, WALL + 3.0), Vector3(x - 18.0, top + 114.0, WALL + 3.4), Kit.M.PLAIN, {"tint": Color(0.018, 0.018, 0.018), "takes": false})
			var d: RandomNumberGenerator = dice(Vector3(x, foot, half))
			for i in 5:
				var a: float = x - 57.0 + 8.6 * float(i)
				p.sag(Vector3(a, top + 46.0, WALL + 5.0), Vector3(a + d.randf_range(-5.0, 5.0), top + 111.0, WALL + 5.0), d.randf_range(-3.0, 3.0), 1.5, Parts.ZINC * d.randf_range(0.20, 0.75))
			for y in [66.0, 92.0]:
				k.block(Vector3(x - 60.0, top + float(y), WALL + 6.0), Vector3(x - 20.0, top + float(y) + 5.0, WALL + 8.0), Kit.M.PAINT, {"tint": ASH * 0.5, "wear": 0.3, "r": 0.5})
			p.conduit(Vector3(x - 48.0, top, WALL + 2.0), Vector3(x - 48.0, top + 40.0, WALL + 2.0), 2.0)
			p.conduit(Vector3(x - 30.0, top + 118.0, WALL + 2.0), Vector3(x - 30.0, foot - 10.0, WALL + 2.0), 2.0)
		1:      # 공구판. 스패너 셋과 줄자, 접어 둔 멜빵
			k.block(Vector3(x - 8.0, top + 42.0, WALL), Vector3(x + 68.0, top + 112.0, WALL + 2.4), Kit.M.PAINT, {"tint": ASH * 0.46, "wear": 0.4, "r": 0.6})
			for i in 3:
				var a: float = x + 4.0 + 14.0 * float(i)
				var long_: float = 40.0 - 9.0 * float(i)
				k.block(Vector3(a - 1.7, top + 54.0, WALL + 2.4), Vector3(a + 1.7, top + 54.0 + long_, WALL + 4.4), Kit.M.STEEL, {"tint": Parts.BARE * 0.30, "r": 0.4, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
				k.put(Kit.S.TUBE, Vector3(a, top + 51.0, WALL + 3.6), Vector3(4.4, 1.2, 4.4), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.30, "a": Vector4(2.0, 0.0, 0.0, 0.0), "b": Vector4(0.2, 0.0, 0.0, 0.0)})
			k.put(Kit.S.TUBE, Vector3(x + 55.0, top + 68.0, WALL + 4.0), Vector3(9.0, 2.0, 9.0), Kit.M.RUBBER, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BLACK, "a": Vector4(3.4, 0.0, 0.0, 0.0)})
			k.block(Vector3(x - 8.0, top + 112.0, WALL), Vector3(x + 68.0, top + 116.0, WALL + 9.0), Kit.M.PAINT, {"tint": ASH * 0.8, "wear": 0.4, "r": 0.6})
		_:      # 벽 전화와 소화기
			k.block(Vector3(x - 56.0, top + 60.0, WALL), Vector3(x - 30.0, top + 96.0, WALL + 8.0), Kit.M.PAINT, {"tint": IRON * 1.7, "wear": 0.3, "r": 1.4})
			k.block(Vector3(x - 53.0, top + 63.0, WALL + 8.0), Vector3(x - 46.0, top + 90.0, WALL + 12.0), Kit.M.RUBBER, {"tint": Parts.BLACK, "r": 1.8})
			p.conduit(Vector3(x - 43.0, top, WALL + 2.0), Vector3(x - 43.0, top + 60.0, WALL + 2.0), 1.6)
			k.put(Kit.S.CYL, Vector3(x + 50.0, foot - 118.0, WALL + 9.0), Vector3(7.0, 20.0, 7.0), Kit.M.PAINT, {"tint": ASH * 0.8, "wear": 0.3, "r": 1.0})
			k.block(Vector3(x + 42.0, foot - 116.0, WALL), Vector3(x + 58.0, foot - 112.0, WALL + 17.0), Kit.M.PAINT, {"tint": IRON, "wear": 0.4, "r": 0.4})
			k.put(Kit.S.CYL, Vector3(x + 50.0, foot - 142.0, WALL + 9.0), Vector3(2.6, 4.0, 2.6), Kit.M.RUBBER, {"tint": Parts.BLACK})
	k.uncard()

# 벽을 따라 가는 전선 받침. 사다리 꼴 받침에 굵은 전선 셋이 얹혀 있고, 벽에서 나온 팔이 든다. hangs 는 팔의 x 들이다
func tray(x0: float, x1: float, y: float, wall: float, hangs: Array) -> void:
	k.mass(Vector3(x0, y - 9.0, wall + 5.0), Vector3(x1, y + 3.0, wall + 31.0), {"sides": "b", "tol": 4.0})
	for z in [wall + 6.0, wall + 29.0]:
		k.block(Vector3(x0, y - 5.0, float(z)), Vector3(x1, y + 3.0, float(z) + 1.8), Kit.M.PAINT, {"tint": IRON * 1.3, "wear": 0.4, "r": 0.3, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.block(Vector3(x0, y + 1.4, wall + 7.0), Vector3(x1, y + 2.6, wall + 29.0), Kit.M.PLAIN, {"tint": IRON * 0.5})
	for i in 3:
		k.bar(Kit.S.CYL, Vector3(x0, y - 4.0, wall + 12.0 + 6.5 * float(i)), Vector3(x1, y - 4.0, wall + 12.0 + 6.5 * float(i)), 3.0, 3.0, Kit.M.RUBBER, {"tint": Color(0.026, 0.026, 0.027), "r": 0.6})
	k.close()
	for x in hangs:
		k.solid(Vector3(float(x) - 2.6, y + 3.4, wall), Vector3(float(x) + 2.6, y + 8.0, wall + 31.0), Kit.M.PAINT, {"tint": IRON, "wear": 0.4, "r": 0.4}, {"sides": "lrb"})

# 레일이 들어가 서는 격납고. 천장에 매달린 두꺼운 쇠 상자의 앞이 트여 있고, 왼쪽 끝으로 레일이 들어온다. 문턱에는 바랜 흰 빗금을 둘렀다.
#   x0 x1  상자의 양 끝     lid  천장     sill  문턱의 아랫면     back  안쪽 벽의 z
func hangar(x0: float, x1: float, lid: float, sill: float, back: float, group: int) -> void:
	var o: Dictionary = {"tint": IRON * 1.35, "wear": 0.4, "r": 1.6, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true, "seed": 95}
	k.card(back)      # 안쪽 벽의 판과 이음매
	k.block(Vector3(x0, lid + SOLE, back - 6.0), Vector3(x1, sill, back), Kit.M.PLAIN, {"tint": ASH * 0.62, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true, "seed": 96})
	for x in [lerpf(x0, x1, 0.22), lerpf(x0, x1, 0.55), lerpf(x0, x1, 0.80)]:
		k.block(Vector3(float(x) - 1.2, lid + SOLE, back), Vector3(float(x) + 1.2, sill, back + 0.6), Kit.M.PLAIN, {"tint": Color(0.02, 0.02, 0.02), "takes": false})
	k.uncard()
	for x in [x0, x1 - 26.0]:      # 양 끝의 두꺼운 틀
		k.solid(Vector3(float(x), lid + SOLE, back), Vector3(float(x) + 26.0, sill + 16.0, -20.0), Kit.M.PAINT, o, {"sides": "lr"})
	k.solid(Vector3(x0 + 26.0, sill, back), Vector3(x1 - 26.0, sill + 16.0, -20.0), Kit.M.PAINT, o, {"sides": "tb"})
	k.mark(Kit.K.HAZARD, Vector3((x0 + x1) * 0.5, sill + 8.0, -20.0), Vector2((x1 - x0) * 0.5 - 34.0, 5.4), Kit.F.WALL, Color(0.34, 0.335, 0.31), 0.55, Vector4(15.0, 1.0, 0.0, 0.0))
	p.tube(Vector3(lerpf(x0, x1, 0.40), lid + 9.0, back + 40.0), 44.0, 40.0, group, FLOOD)

# 회랑의 바닥 밑. 대피 칸마다 두꺼운 벽이 서므로 그 밑에 굵은 기초가 있고, 기초 앞을 전선 받침 두 줄이 방의 끝에서 끝까지 지나간다. 바닥판에 박은 봉이 받침을 든다.
# o: thick(66), feet([왼쪽, 오른쪽]들. 기초), rods(봉의 x 들), lamps([x, 세기]들)
func crawl(map: Dictionary, lamp: int, fill_: int, o: Dictionary = {}) -> void:
	var gy: float = MapData.ground_y(map)
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = gy + float(o.get("thick", 66.0))
	var deep: float = gy + 420.0
	var was: String = k.zone
	k.zone = "low"
	k.block(Vector3(-400.0, foot - 5.0, -190.0), Vector3(wide + 260.0, deep, -150.0), Kit.M.CONCRETE, {"tint": ASH * 0.40, "b": Vector4(146.0, 96.0, 1.0, 1.0), "wear": 0.6, "seed": 98})
	for e in o.get("feet", []):
		k.solid(Vector3(float((e as Array)[0]), foot - 5.0, -152.0), Vector3(float((e as Array)[1]), deep, -84.0), Kit.M.CONCRETE, {"tint": ASH * 0.56, "b": Vector4(1000.0, 118.0, 0.7, 0.6), "wear": 0.8, "r": 2.0, "seed": 99, "takes": true}, {"sides": "lr"})
	for e in [[42.0, -40.0], [74.0, -44.0]]:
		var y: float = foot + float((e as Array)[0])
		var z: float = float((e as Array)[1])
		k.mass(Vector3(-400.0, y - 9.0, z - 13.0), Vector3(wide + 260.0, y + 4.0, z + 13.0), {"sides": "t", "tol": 4.0})
		k.block(Vector3(-400.0, y - 5.0, z + 11.0), Vector3(wide + 260.0, y + 3.6, z + 13.0), Kit.M.PAINT, {"tint": IRON * 1.5, "wear": 0.4, "r": 0.3, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
		k.block(Vector3(-400.0, y + 1.6, z - 13.0), Vector3(wide + 260.0, y + 3.0, z + 11.0), Kit.M.PLAIN, {"tint": IRON * 0.5})
		for i in 3:
			k.bar(Kit.S.CYL, Vector3(-400.0, y - 3.4, z - 8.0 + 7.0 * float(i)), Vector3(wide + 260.0, y - 3.4, z - 8.0 + 7.0 * float(i)), 3.2, 3.2, Kit.M.RUBBER, {"tint": Color(0.034, 0.034, 0.035) * (1.0 + 0.5 * float(i % 2)), "r": 0.6})
		k.close()
	for x in o.get("rods", []):
		k.card(-26.0)
		k.bar(Kit.S.CYL, Vector3(float(x), foot - 2.0, -28.0), Vector3(float(x), foot + 80.0, -28.0), 1.2, 1.2, Kit.M.PAINT, {"tint": IRON * 1.2, "wear": 0.4})
		for y in [46.0, 78.0]:
			k.block(Vector3(float(x) - 3.0, foot + float(y), -31.0), Vector3(float(x) + 3.0, foot + float(y) + 2.6, -25.0), Kit.M.PAINT, {"tint": IRON * 1.4, "wear": 0.5, "r": 0.4})
		k.uncard()
	for e in o.get("lamps", []):
		p.tube(Vector3(float((e as Array)[0]), foot + 4.6, -70.0), 17.0, float((e as Array)[1]), lamp, FLOOD)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * float(i), foot + 18.0, 64.0), Vector3(146.7, 0.0, 0.0), Vector3(0.0, 9.4, 3.5), Vector3(0.0, 0.35, -0.94), Color(1.0, 0.99, 0.97), float(o.get("dim", 0.34)), 46.0, 64.0, fill_)
	k.zone = was
