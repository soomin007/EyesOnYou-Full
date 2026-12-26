extends "res://tools/bake/parts/Rail.gd"

# 막 5 의 탈출 네 방(비상 갱도, 봉쇄 게이트, 정비 갱도, 무인 회랑)의 부품.
#     var e: RefCounted = Exit.new(kit)
#     e.uplight(606.0, 600.0, -126.0, 346.0, -150.0, 900.0, G.ONE)
#     e.chill()                      # 방을 다 지은 뒤, 게임의 장치를 놓기 전에 한 번
#
# 막 5 는 검정에 가까운 남회색이고 빛은 코어 백 하나다. 앞 막에서 빌려 온 부품은 녹색이나 갈색이 돌므로 chill() 이 물기를 뺀다.

const CORE: Color = Color(0.815, 0.838, 1.0)          # 비추는 빛(#e9ecff)
const STONE: Color = Color(0.170, 0.172, 0.182)       # 콘크리트
const COAT: Color = Color(0.074, 0.076, 0.084)        # 벽 아래쪽에 두른 짙은 칠
const IRON: Color = Color(0.056, 0.057, 0.062)        # 칠한 철물
const PALE: Color = Color(0.62, 0.63, 0.66)           # 어두운 데에 칠한 글자
const INK: Color = Color(0.012, 0.012, 0.015)         # 밝은 데에 칠한 글자
const OUTSIDE: Color = Color(0.36, 0.56, 1.0)         # 바깥 공기의 푸른빛

# ── 빛깔 ──────────────────────────────────────────────────

# 지금까지 지은 것의 물기를 뺀다. 발판의 바랜 흰 칠과 푸른 바깥빛은 그대로 둔다.
func chill(from: int = 0, marks: int = 0) -> void:
	for i in range(from, k._p.size()):
		var e: Dictionary = k._p[i]
		if int(e["m"]) != Kit.M.GLOW and int(e["m"]) != Kit.M.LAMP:
			e["tint"] = cold(e["tint"])
	for i in range(marks, k._k.size()):
		var q: Dictionary = k._k[i]
		q["col"] = cold(q["col"])

static func cold(t: Color) -> Color:
	var v: float = t.r * 0.30 + t.g * 0.59 + t.b * 0.11
	return Color(v * 0.985, v * 0.995, v * 1.055, t.a)

func stone(tone: float = 1.0, seed_: int = 51, joint: Vector2 = Vector2.ZERO) -> Dictionary:
	return skin(STONE * tone, Vector4(joint.x, joint.y, 0.8, 0.55), seed_)

func iron(tone: float = 1.0, o: Dictionary = {}) -> Dictionary:
	return {"tint": IRON * tone, "wear": 0.42, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true}.merged(o, true)

# ── 갱도 ──────────────────────────────────────────────────

# 바닥에 묻은 긴 유도등. 강철 테를 두른 유리가 바닥과 나란하고, 빛은 벽을 아래에서 위로 훑는다.
# x 와 z 는 등의 자리, y 는 바닥, long 은 등의 반 길이다. aim 은 [빛의 가운데가 벽 쪽으로 기운 각도, 고르게 밝은 각도의 반], outer 는 빛이 사라지는 각도의 반(도)이다.
# 벽에서 d 만큼 떨어진 등은 aim.x + outer 보다 가파른 데까지만 비춘다. 그 아래의 벽, 곧 달리는 자리의 뒤는 어둡게 남는다. of 는 등을 박을 바닥의 덩어리 번호다.
func uplight(x: float, y: float, z: float, long: float, aim: Vector2, outer: float, power: float, group: int, of: int) -> void:
	k.reopen(of)
	k.block(Vector3(x - long - 5.0, y - 1.0, z - 9.0), Vector3(x + long + 5.0, y + 0.5, z + 9.0), Kit.M.STEEL, {"tint": IRON * 2.0, "r": 0.4, "b": Vector4(0.7, 0.0, 0.0, 0.0)})
	k.close()
	_lit(func() -> void: k.block(Vector3(x - long, y - 1.8, z - 5.0), Vector3(x + long, y - 1.1, z + 5.0), Kit.M.GLOW, {"tint": CORE, "b": Vector4(1.1, 0.0, 0.0, 0.0), "takes": false}), z)
	for i in 5:      # 다섯 토막이 부챗살처럼 벌어져, 등보다 넓은 숫자를 고르게 덮는다
		var side: float = (float(i) - 2.0) * 0.5
		k.rect_light(Vector3(x + side * long * 0.78, y - 3.0, z), Vector3(long * 0.19, 0.0, 0.0), Vector3(0.0, 0.0, 3.0), Vector3(side * 0.30, -cos(deg_to_rad(aim.x)), -sin(deg_to_rad(aim.x))).normalized(), CORE, power * 0.2, aim.y, outer, group)

# 켜진 유리를 담는 자리. 방의 뒤쪽은 게임에서 가라앉아 그려져 등이 종이처럼 보이므로, 자리(lit)를 따로 두고 둘레에 번지는 빛을 얹는다(look.json 의 lit).
func _lit(make: Callable, z: float) -> void:
	var was: String = k.zone
	k.zone = "lit"
	k.card(z)
	make.call()
	k.uncard()
	k.zone = was

# 문이나 갈림목 위에 다는 벽등. 쇠 갓이 위를 덮고 밑에 가로로 긴 유리가 있어, 빛이 벽을 타고 내려온다. at 은 유리의 가운데이자 벽면의 자리, half 는 갓의 반 너비, reach 는 빛이 벽에서 떨어져 나오는 거리다. 멀수록 벽에 넓고 고르게 번진다.
# 둥근 유리는 쓰지 않는다. 배경을 가라앉힐 때 유리만 잿빛이 되고 둘레에 번진 빛은 하얗게 남아서 눈알처럼 보인다.
func door_lamp(at: Vector3, half: float, power: float, group: int, reach: float = 40.0) -> void:
	k.card(at.z + 14.0)
	k.block(at + Vector3(-half, -9.0, 0.0), at + Vector3(half, -1.0, 14.0), Kit.M.PAINT, iron(1.9, {"wear": 0.14, "r": 1.6, "b": Vector4.ZERO}))
	k.block(at + Vector3(-half * 0.36, -15.0, 0.0), at + Vector3(half * 0.36, -8.0, 7.0), Kit.M.PAINT, iron(1.5, {"wear": 0.14, "b": Vector4.ZERO}))      # 벽에서 전선이 나오는 함
	k.uncard()
	# 유리는 얇은 판이다. 갓의 깊이만큼 두껍게 두면 위에서 내려다보는 자리에서 윗면까지 보여, 가라앉은 화면에서 잿빛 토막이 된다
	_lit(func() -> void: k.block(at + Vector3(-half + 2.0, -0.8, 10.0), at + Vector3(half - 2.0, 2.4, 13.6), Kit.M.GLOW, {"tint": CORE, "b": Vector4(0.85, 0.0, 0.0, 0.0), "takes": false}), at.z + 13.6)
	k.rect_light(at + Vector3(0.0, 5.0, reach), Vector3(half * 0.9, 0.0, 0.0), Vector3(0.0, 3.0, 4.0), Vector3(0.0, 0.80, -0.60), CORE, power, 48.0, 86.0, group)

# 벽에서 내민 까치발. 천장의 테가 여기에 얹힌다. y 는 윗면이고 아래는 비스듬히 벽으로 물러난다.
func corbel(x: float, y: float, z: float, half: float, out: float, high: float, tint: Color) -> void:
	k.card(z + out)
	k.block(Vector3(x - half, y, z - 1.0), Vector3(x + half, y + high * 0.45, z + out), Kit.M.CONCRETE, {"tint": tint, "r": 0.8, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true})
	k.put(Kit.S.TAPER, Vector3(x, y + high * 0.72, z + out * 0.5 - 0.5), Vector3(half - 1.0, high * 0.28, out * 0.5), Kit.M.CONCRETE, {"tint": tint * 0.9, "a": Vector4(1.0, 0.55, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true})
	k.uncard()

# 허공을 건너는 점검 통로. 창 너머의 밝은 벽 앞에 검게 떠서 크기를 알려 준다. y 는 밟는 면, at 은 난간 기둥의 x 들이다.
func catwalk(x0: float, x1: float, y: float, z: float, at: Array) -> void:
	var o: Dictionary = {"tint": Color(0.012, 0.012, 0.015), "takes": false}
	k.solid(Vector3(x0, y, z - 40.0), Vector3(x1, y + 5.0, z), Kit.M.PLAIN, o, {"sides": "t"})
	k.card(z)
	for h in [18.0, 34.0]:
		k.block(Vector3(x0, y - float(h) - 1.1, z - 2.2), Vector3(x1, y - float(h) + 1.1, z), Kit.M.PLAIN, o)
	for x in at:
		k.block(Vector3(float(x) - 1.2, y - 34.0, z - 2.4), Vector3(float(x) + 1.2, y, z), Kit.M.PLAIN, o)
	k.uncard()

# 출구까지 남은 거리. 밝은 자리에 흰 칠로 적으면 게임에서 벽에 묻히므로 검은 칠로 적는다. 벽에 칠한 큰 숫자이고 오른쪽을 가리키는 꺾쇠 둘이 뒤따른다. at 은 전체의 가운데, high 는 숫자의 높이다.
func distance(word: String, at: Vector3, high: float, tint: Color = INK, power: float = 0.92) -> void:
	var g: Rect2 = k._glyph_at.get(word, Rect2(0.0, 0.0, 2.0, 1.0))
	var wide: float = high * g.size.x / g.size.y
	var arrow: float = high * 0.40
	var gap: float = high * 0.20
	var from: float = at.x - (wide + gap + arrow * 1.55) * 0.5
	for dx in [-1.5, 1.5]:      # 두 번 겹쳐 칠해 획을 굵게 한다
		k.letters(word, Vector3(from + wide * 0.5 + float(dx), at.y, at.z), high, Kit.F.WALL, tint, power)
	for i in 2:
		chevron(Vector3(from + wide + gap + arrow * (0.5 + 0.72 * float(i)), at.y, at.z), arrow, high * 0.095, tint, power)

# 오른쪽을 가리키는 꺾쇠 하나. size 는 높이의 반쯤이다
func chevron(at: Vector3, size: float, thick: float, tint: Color, power: float) -> void:
	for s in [-1.0, 1.0]:
		k.mark(Kit.K.STRIPE, at + Vector3(0.0, size * 0.34 * float(s), 0.0), Vector2(size * 0.52, thick), Kit.F.WALL, tint, power, Vector4.ZERO, -45.0 * float(s))

# 천장에 매단 송풍기. 굴의 공기를 한쪽으로 밀어내는 짧은 원통이고, 양 끝은 소리를 줄이는 통이라 조금 굵다. y 는 가운데, top 은 매단 천장의 높이다.
func jet_fan(x: float, half: float, y: float, z: float, r: float, top: float) -> void:
	for s in [-1.0, 1.0]:
		var hx: float = x + half * 0.52 * float(s)
		k.card(z)
		bar(Vector3(hx, top - 4.0, z), Vector3(hx, y - r + 3.0, z), 4.0, 3.0, IRON * 0.8)
		k.uncard()
	k.barrel(x - half, x + half, y, z, r + 3.0)
	var lie := Vector3(0.0, 0.0, 90.0)
	k.put(Kit.S.CYL, Vector3(x, y, z), Vector3(r, half, r), Kit.M.PAINT, iron(1.5, {"rot": lie, "wear": 0.5}))
	for e in [[-0.80, 0.20, 3.0], [0.80, 0.20, 3.0], [0.0, 0.05, 3.0], [-0.30, 0.015, 2.2], [0.30, 0.015, 2.2]]:
		k.put(Kit.S.CYL, Vector3(x + half * float(e[0]), y, z), Vector3(r + float(e[2]), half * float(e[1]), r + float(e[2])), Kit.M.PAINT, iron(1.3, {"rot": lie, "wear": 0.5}))
	k.unfold()
	for s in [-1.0, 1.0]:      # 양 끝의 아가리. 옆에서 볼 때만 드러난다
		var at: float = x + half * float(s)
		k.fold(Vector2(at, z - r - 3.0), Vector2(at, z + r + 3.0), y - r - 3.0, y + r + 3.0, clampf(at + 640.0 * float(s), float(k.view[0]), float(k.view[1])))
		k.put(Kit.S.CYL, Vector3(at - 1.0 * float(s), y, z), Vector3(r + 3.0, 1.0, r + 3.0), Kit.M.PAINT, iron(1.3, {"rot": lie, "wear": 0.5}))
		k.put(Kit.S.CYL, Vector3(at, y, z), Vector3(r - 2.0, 0.6, r - 2.0), Kit.M.PLAIN, {"rot": lie, "tint": Color(0.008, 0.008, 0.010), "takes": false})
		k.unfold()

# 휘어 물러나는 강판 외벽. 위에서 내려다본 큰 원의 앞쪽 일부다. x 와 z 는 가장 앞으로 나온 자리, r 은 원의 반지름, a0 과 a1 은 그 자리에서 잰 각도(도)이고 n 조각으로 나눈다.
# rows 는 [위, 아래, 두께, 밝기] 다. 두께가 큰 줄은 외벽을 두른 띠로 보인다.
func hull(x: float, z: float, r: float, a0: float, a1: float, n: int, rows: Array, eye: float, tint: Color = IRON * 2.2) -> void:
	for i in n:
		var p0: Vector2 = _rim(x, z, r, lerpf(a0, a1, float(i) / float(n)))
		var p1: Vector2 = _rim(x, z, r, lerpf(a0, a1, float(i + 1) / float(n)))
		var way := Vector3(p1.x - p0.x, 0.0, p1.y - p0.y).normalized()
		var out := way.cross(Vector3(0.0, 1.0, 0.0))
		var q := Basis(way, Vector3(0.0, 1.0, 0.0), out).get_rotation_quaternion()
		var half: float = p0.distance_to(p1) * 0.5
		k.fold(p0, p1, float(rows[0][0]), float(rows[-1][1]), eye)
		for e in rows:
			var t: float = float(e[2])
			var at := Vector3((p0.x + p1.x) * 0.5, (float(e[0]) + float(e[1])) * 0.5, (p0.y + p1.y) * 0.5) + out * (t * 0.5 - 4.0)
			k.put(Kit.S.BOX, at, Vector3(half + (1.0 if t > 8.0 else -1.6), (float(e[1]) - float(e[0])) * 0.5 - 1.4, t * 0.5), Kit.M.PAINT, {"quat": q, "tint": tint * float(e[3]), "wear": 0.34, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 71 + i})
		k.put(Kit.S.BOX, Vector3((p0.x + p1.x) * 0.5, (float(rows[0][0]) + float(rows[-1][1])) * 0.5, (p0.y + p1.y) * 0.5) - out * 6.0, Vector3(half + 2.0, (float(rows[-1][1]) - float(rows[0][0])) * 0.5, 3.0), Kit.M.PLAIN, {"quat": q, "tint": Color(0.010, 0.010, 0.012), "takes": false})
		k.unfold()

static func _rim(x: float, z: float, r: float, deg: float) -> Vector2:
	return Vector2(x + r * sin(deg_to_rad(deg)), z - r + r * cos(deg_to_rad(deg)))

# ── 층층이 오르는 통로 ───────────────────────────────────────

# 단마다 바닥과 천장의 높이가 다른 통로의 바닥과 천장. runs 는 [x0, x1, 바닥, 천장, 뒷벽(적지 않으면 back)] 을 왼쪽부터 늘어놓은 것이고, 바닥은 MapData.terraces 의 윗면과 같아야 한다.
# 이웃한 단의 바닥이 낮으면 그쪽으로 턱의 옆면이, 이웃한 단의 천장이 높으면 그쪽으로 꺾인 천장의 옆면이 함께 선다. 바닥 덩어리의 번호들을 돌려준다.
# o: floor, roof(재질값. 배열로 적으면 단마다 다르다), riser(재질값), fill(단면 속을 채우는 재질값), up(천장 위로 채우는 높이 900), down(가장 낮은 바닥 밑으로 채우는 깊이 300)
#    cut(보는 쪽으로 잘린 면을 담을 자리의 이름. 통로를 비스듬히 훑는 센 빛이 단면까지 밝히지 않도록 그 자리의 lights 에서 그 빛을 뺀다), lips(참이면 앞 모서리의 바랜 칠. true)
func climb(runs: Array, back: float, z1: float, o: Dictionary) -> Array[int]:
	const T: float = 26.0      # 판의 두께
	const W: float = 22.0      # 턱과 꺾인 천장의 두께
	const SET: float = 2.4     # 속을 채운 면이 판의 앞면보다 물러난 깊이. 깊게 물리면 턱의 옆면이 드러나 뒤가 비친다
	var out: Array[int] = []
	var fill: Dictionary = o.get("fill", skin(Color(0.040, 0.041, 0.046), Vector4(140.0, 96.0, 1.0, 1.0), 43))
	var deep: float = -INF
	for e in runs:
		deep = maxf(deep, float(e[2]))
	deep += float(o.get("down", 300.0))
	var front: float = z1 - 1.6 if o.has("cut") else z1
	var n: int = runs.size()
	for i in n:
		var x0: float = float(runs[i][0])
		var x1: float = float(runs[i][1])
		var y: float = float(runs[i][2])
		var top: float = float(runs[i][3])
		var zb: float = (float(runs[i][4]) if (runs[i] as Array).size() > 4 else back) - 4.0
		var tread: Dictionary = o["floor"][i] if o["floor"] is Array else o["floor"]
		var lid: Dictionary = o["roof"][i] if o["roof"] is Array else o["roof"]
		var mat: int = int(tread.get("mat", Kit.M.CONCRETE))
		# 바닥. 이웃한 단이 낮은 쪽으로 턱의 옆면이 드러난다
		var low_l: float = maxf(y, float(runs[i - 1][2])) if i > 0 else y
		var low_r: float = maxf(y, float(runs[i + 1][2])) if i < n - 1 else y
		var sides: String = "t" + ("l" if low_l > y + 1.0 else "") + ("r" if low_r > y + 1.0 else "")
		out.append(_open(Vector3(x0, y, zb), Vector3(x1, maxf(low_l, low_r) + T, front), {"sides": sides, "look": "floor", "hollow": true}))
		k.block(Vector3(x0, y, zb), Vector3(x1, y + T, front), mat, tread)
		if low_l > y + 1.0:
			k.block(Vector3(x0, y + T, zb), Vector3(x0 + W, low_l + T, front), Kit.M.CONCRETE, o["riser"])
		if low_r > y + 1.0:
			k.block(Vector3(x1 - W, y + T, zb), Vector3(x1, low_r + T, front), Kit.M.CONCRETE, o["riser"])
		if bool(o.get("lips", true)):
			lip(x0, x1, y, 3.4, z1 + 0.3, 0.14)
		_shut()
		_core(Vector3(x0 + (W - 4.0 if low_l > y + 1.0 else 0.0), y + T - 4.0, zb), Vector3(x1 - (W - 4.0 if low_r > y + 1.0 else 0.0), deep, z1 - SET), Kit.M.CONCRETE, fill)
		if low_l > y + 1.0:      # 턱의 밑
			_core(Vector3(x0, low_l + T - 4.0, zb), Vector3(x0 + W, deep, z1 - SET), Kit.M.CONCRETE, fill)
		if low_r > y + 1.0:
			_core(Vector3(x1 - W, low_r + T - 4.0, zb), Vector3(x1, deep, z1 - SET), Kit.M.CONCRETE, fill)
		# 천장. 이웃한 단의 천장이 높은 쪽으로 꺾인 옆면이 드러난다
		var up_l: float = minf(top, float(runs[i - 1][3])) if i > 0 else top
		var up_r: float = minf(top, float(runs[i + 1][3])) if i < n - 1 else top
		var high: float = minf(up_l, up_r)
		_open(Vector3(x0, high - T, zb), Vector3(x1, top, front), {"sides": "b" + ("l" if up_l < top - 1.0 else "") + ("r" if up_r < top - 1.0 else ""), "hollow": true})
		k.block(Vector3(x0, top - T, zb), Vector3(x1, top, front), Kit.M.CONCRETE, lid)
		if up_l < top - 1.0:
			k.block(Vector3(x0, up_l - T, zb), Vector3(x0 + W, top - T, front), Kit.M.CONCRETE, lid)
		if up_r < top - 1.0:
			k.block(Vector3(x1 - W, up_r - T, zb), Vector3(x1, top - T, front), Kit.M.CONCRETE, lid)
		_shut()
		var peak: float = high - float(o.get("up", 900.0))
		_core(Vector3(x0 + (W - 4.0 if up_l < top - 1.0 else 0.0), peak, zb), Vector3(x1 - (W - 4.0 if up_r < top - 1.0 else 0.0), top - T + 4.0, z1 - SET), Kit.M.CONCRETE, fill)
		if up_l < top - 1.0:      # 꺾인 천장의 위
			_core(Vector3(x0, peak, zb), Vector3(x0 + W, up_l - T + 4.0, z1 - SET), Kit.M.CONCRETE, fill)
		if up_r < top - 1.0:
			_core(Vector3(x1 - W, peak, zb), Vector3(x1, up_r - T + 4.0, z1 - SET), Kit.M.CONCRETE, fill)
		if not o.has("cut"):
			continue
		var was: String = k.zone
		k.zone = str(o["cut"])
		k.card(z1)
		k.block(Vector3(x0, y + 3.4, front - 4.0), Vector3(x1, y + T, z1), mat, tread)
		if low_l > y + 1.0:
			k.block(Vector3(x0, y + T, front - 4.0), Vector3(x0 + W, low_l + T, z1), Kit.M.CONCRETE, o["riser"])
		if low_r > y + 1.0:
			k.block(Vector3(x1 - W, y + T, front - 4.0), Vector3(x1, low_r + T, z1), Kit.M.CONCRETE, o["riser"])
		k.block(Vector3(x0, top - T, front - 4.0), Vector3(x1, top, z1), Kit.M.CONCRETE, lid)
		if up_l < top - 1.0:
			k.block(Vector3(x0, up_l - T, front - 4.0), Vector3(x0 + W, top - T, z1), Kit.M.CONCRETE, lid)
		if up_r < top - 1.0:
			k.block(Vector3(x1 - W, up_r - T, front - 4.0), Vector3(x1, top - T, z1), Kit.M.CONCRETE, lid)
		k.uncard()
		k.zone = was
	return out

# 쇠판을 이어 댄 벽. rows 는 가로 이음매의 y 들이고, 줄마다 세로 이음매가 어긋나며 너비도 고르지 않다.
# hole 은 벽에 난 네모다. 위와 아래가 rows 의 어느 두 줄과 같아야 하고, 그 줄의 판이 네모의 양옆에서 끝난다.
func plated(x0: float, x1: float, rows: Array, z: float, tint: Color, seed_: int, hole: Rect2 = Rect2()) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 7919 + 11
	var m: int = _open(Vector3(x0, float(rows[0]), z - 34.0), Vector3(x1, float(rows[-1]), z), {"sides": "", "hollow": true})
	for i in rows.size() - 1:
		var y0: float = float(rows[i])
		var y1: float = float(rows[i + 1])
		var spans: Array = [[x0, x1]]
		if hole.has_area() and absf(hole.position.y - y0) < 0.5:
			spans = [[x0, hole.position.x], [hole.end.x, x1]]
		for q in spans:
			var end: float = float(q[1])
			var a: float = float(q[0])
			k.block(Vector3(a, y0, z - 34.0), Vector3(end, y1, z - 4.0), Kit.M.PLAIN, {"tint": tint * 0.16, "takes": false})
			var next: float = a + rng.randf_range(120.0, 460.0)
			while a < end - 1.0:
				if end - next < 110.0:
					next = end
				k.block(Vector3(a, y0 + 1.6, z - 12.0), Vector3(next - (3.2 if next < end else 0.0), y1 - 1.6, z - rng.randf_range(0.0, 1.8)), Kit.M.PAINT, {"tint": tint * rng.randf_range(0.90, 1.10), "wear": 0.10, "r": 1.4, "b": Vector4.ZERO, "takes": true, "seed": rng.randi() % 90})
				if y1 - y0 > 60.0:
					for bx in [a + 11.0, next - 14.0]:
						for by in [y0 + 12.6, y1 - 12.6]:
							disc(Vector3(float(bx), float(by), z + 0.2), 3.0, 1.2, Kit.M.STEEL, {"tint": tint * 1.1, "b": Vector4(-0.9, 0.0, 0.0, 0.0)})
				a = next
				next = a + rng.randf_range(280.0, 540.0)
	_shut()
	return m

# 천장에서 내려오다 멈춘 봉쇄 셔터. 통로를 가로막는 두꺼운 문짝이 천장의 머리에서 나와 뒷벽의 두 기둥 사이로 내려온다.
# x 는 가운데, half 는 두께의 반, foot 은 바닥, low 는 문짝의 아래 끝, top 은 천장, back 은 뒷벽, of 는 바닥 덩어리의 번호다. 앞 끝의 마구리에 번호를 칠한다.
# 문짝은 요원이 다니는 자리보다 18px 뒤에서 끝난다. 그 앞까지의 빛은 눈에 보이지 않는 덩어리가 막는다.
func shutter(x: float, half: float, foot: float, low: float, top: float, back: float, word: String, of: int, tint: Color = IRON * 1.9) -> void:
	const FRONT: float = -18.0
	var w: float = half + 26.0
	var frame: Dictionary = iron(1.25, {"r": 1.2, "wear": 0.14, "b": Vector4.ZERO})
	for s in [-1.0, 1.0]:
		var a: float = x + (half + 3.0) * float(s)
		var b: float = x + w * float(s)
		k.solid(Vector3(minf(a, b), top + 34.0, back + 0.4), Vector3(maxf(a, b), foot, back + 36.0), Kit.M.PAINT, frame, {"sides": "lr"})
	k.solid(Vector3(x - w, top, back + 0.4), Vector3(x + w, top + 34.0, FRONT + 8.0), Kit.M.PAINT, frame, {"sides": "lrb"})
	# 문짝. 옆면의 가로 뼈대는 거의 나오지 않는다. 깊게 파면 뼈대에 가린 자리가 비어 뒤가 비친다
	_open(Vector3(x - half, top + 34.0, back + 3.0), Vector3(x + half, low, FRONT), {"sides": "lrb", "hollow": true, "tol": 9.0})
	var skin_: Dictionary = {"tint": tint, "wear": 0.16, "r": 1.0, "b": Vector4.ZERO, "takes": true, "seed": int(absf(x)) % 91}
	k.block(Vector3(x - half + 0.5, top + 34.0, back + 3.0), Vector3(x + half - 0.5, low - 6.0, FRONT - 6.0), Kit.M.PAINT, skin_.merged({"tint": tint * 0.8}, true))
	var y: float = low - 15.0
	while y > top + 50.0:
		k.block(Vector3(x - half, y - 6.0, back + 3.0), Vector3(x + half, y + 6.0, FRONT - 5.0), Kit.M.PAINT, skin_)
		y -= 62.0
	for z in [back + 12.0, lerpf(back, FRONT, 0.34), lerpf(back, FRONT, 0.68)]:
		k.block(Vector3(x - half + 1.0, top + 34.0, float(z) - 5.0), Vector3(x + half - 1.0, low - 8.0, float(z) + 5.0), Kit.M.PAINT, skin_)
	k.block(Vector3(x - half, top + 34.0, FRONT - 6.0), Vector3(x + half, low - 9.0, FRONT), Kit.M.PAINT, skin_)      # 번호를 칠한 마구리
	k.block(Vector3(x - half, low - 9.0, back + 3.0), Vector3(x + half, low, FRONT - 1.0), Kit.M.RUBBER, {"tint": Color(0.016, 0.016, 0.018), "r": 2.0, "takes": false})
	for by in [low - 22.0, low - 150.0]:
		for s in [-1.0, 1.0]:
			disc(Vector3(x + (half - 9.0) * float(s), float(by), FRONT + 0.8), 3.2, 1.4, Kit.M.STEEL, {"tint": tint * 1.1, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	_shut()
	k.letters(word, Vector3(x, low - 86.0, FRONT), 84.0, Kit.F.WALL, PALE, 0.92)
	# 문짝이 내려앉을 문턱
	k.reopen(of)
	k.block(Vector3(x - half - 8.0, foot - 0.8, back), Vector3(x + half + 8.0, foot + 0.6, 2.0), Kit.M.STEEL, {"tint": IRON * 1.2, "r": 0.4, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true})
	k.close()
	k.unseen()
	k.block(Vector3(x - half, top, FRONT), Vector3(x + half, low, 460.0), Kit.M.PLAIN, {"tint": Color(0.01, 0.01, 0.01), "takes": false})
	k.unfold()

# 벽을 따라 도는 네모난 전선관. path 는 [x, y] 가 꺾이는 자리들이고, 꺾이는 데마다 상자가 하나 붙는다. 양 끝은 다른 물건 속으로 들어가게 잡는다.
func trunk(path: Array, z: float, half: float, tint: Color) -> void:
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y))
		var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y))
		var flat: bool = absf(a.y - b.y) < 0.5
		var way := Vector2(1.0, 0.0) if flat else Vector2(0.0, 1.0)
		var from_box: bool = (i > 0) if a.x + a.y <= b.x + b.y else (i < path.size() - 2)      # 작은 쪽 끝이 꺾이는 자리인가
		var to_box: bool = (i < path.size() - 2) if a.x + a.y <= b.x + b.y else (i > 0)
		lo += way * (half + 4.0 if from_box else 0.0)
		hi -= way * (half + 4.0 if to_box else 0.0)
		var across := Vector2(half, half) - way * half
		k.solid(Vector3(lo.x - across.x, lo.y - across.y, z), Vector3(hi.x + across.x, hi.y + across.y, z + half * 1.6), Kit.M.PAINT, {"tint": tint, "wear": 0.12, "r": 0.8, "b": Vector4.ZERO, "takes": true}, {"sides": "tb" if flat else "lr"})
	for i in range(1, path.size() - 1):
		var c: Vector2 = path[i]
		k.solid(Vector3(c.x - half - 4.0, c.y - half - 4.0, z), Vector3(c.x + half + 4.0, c.y + half + 4.0, z + half * 2.2), Kit.M.PAINT, {"tint": tint * 0.92, "wear": 0.12, "r": 1.4, "b": Vector4.ZERO, "takes": true})

# 셔터를 감아 올리는 구동부. 왼쪽의 네모난 감속기가 셔터의 머리에 붙고 오른쪽으로 모터가 눕는다. x 는 왼쪽 끝, y 는 모터의 가운데 높이, z 는 벽면이다. feed 는 전선관의 높이다.
func drive(x: float, y: float, z: float, feed: float, tint: Color) -> void:
	var o: Dictionary = {"tint": tint, "wear": 0.16, "r": 2.0, "b": Vector4.ZERO, "takes": true}
	k.solid(Vector3(x, y - 27.0, z), Vector3(x + 42.0, y + 27.0, z + 40.0), Kit.M.PAINT, o)
	var a: float = x + 42.0
	var b: float = x + 112.0
	var lie := Vector3(0.0, 0.0, 90.0)
	k.barrel(a, b, y, z + 21.0, 18.0)
	k.put(Kit.S.CYL, Vector3((a + b) * 0.5, y, z + 21.0), Vector3(16.0, (b - a) * 0.5, 16.0), Kit.M.PAINT, o.merged({"rot": lie, "tint": tint * 0.9}, true))
	for i in 6:
		k.put(Kit.S.CYL, Vector3(a + 12.0 + 8.6 * float(i), y, z + 21.0), Vector3(18.0, 1.3, 18.0), Kit.M.PAINT, o.merged({"rot": lie, "r": 0.4}, true))
	k.unfold()
	k.solid(Vector3(a + 18.0, y - 16.0 - 11.0, z + 8.0), Vector3(a + 46.0, y - 14.0, z + 30.0), Kit.M.PAINT, o.merged({"tint": tint * 0.8, "r": 1.2}, true))      # 전선을 받는 상자
	k.solid(Vector3(a + 28.0, feed + 5.0, z + 10.0), Vector3(a + 36.0, y - 27.0, z + 18.0), Kit.M.PAINT, o.merged({"tint": tint * 0.7, "r": 0.8}, true), {"sides": "lr"})

# 벽에 난 가로로 긴 틈 너머로 나란히 달리는 점검 통로가 보인다. r 은 틈의 네모, z 는 벽의 앞면, power 는 통로 천장등의 세기다. 벽에 뚫을 네모를 돌려준다.
func gallery(r: Rect2, z: float, power: float, group: int) -> Rect2:
	for q in [[r.position.x - 7.0, r.position.y - 7.0, r.end.x + 7.0, r.position.y, "b"], [r.position.x - 7.0, r.end.y, r.end.x + 7.0, r.end.y + 7.0, "t"], [r.position.x - 7.0, r.position.y, r.position.x, r.end.y, "r"], [r.end.x, r.position.y, r.end.x + 7.0, r.end.y, "l"]]:
		k.solid(Vector3(float(q[0]), float(q[1]), z - 40.0), Vector3(float(q[2]), float(q[3]), z + 4.0), Kit.M.PAINT, iron(1.3, {"wear": 0.12, "b": Vector4.ZERO}), {"sides": str(q[4])})
	k.card(z - 12.0)
	for t in [0.27, 0.52, 0.76]:      # 세로 살 셋과 가로 살 하나
		var x: float = lerpf(r.position.x, r.end.x, float(t))
		k.block(Vector3(x - 2.4, r.position.y, z - 18.0), Vector3(x + 2.4, r.end.y, z - 12.0), Kit.M.PLAIN, {"tint": IRON * 0.7, "takes": false})
	k.uncard()
	var x0: float = r.position.x - 260.0
	var x1: float = r.end.x + 260.0
	k.card(z - 210.0)
	k.block(Vector3(x0, r.position.y - 120.0, z - 220.0), Vector3(x1, r.end.y + 150.0, z - 210.0), Kit.M.PAINT, {"tint": IRON * 3.0, "wear": 0.08, "b": Vector4.ZERO, "takes": false})
	for t in [0.12, 0.66, 1.18]:      # 통로 벽을 받치는 기둥
		var x: float = lerpf(r.position.x, r.end.x, float(t))
		k.block(Vector3(x - 7.0, r.position.y - 120.0, z - 210.0), Vector3(x + 7.0, r.end.y + 150.0, z - 204.0), Kit.M.PAINT, iron(1.4, {"wear": 0.08, "b": Vector4.ZERO}))
	k.uncard()
	k.card(z - 118.0)
	for h in [0.0, 17.0]:      # 통로의 난간
		k.block(Vector3(x0, r.end.y - 20.0 + float(h) - 1.4, z - 121.0), Vector3(x1, r.end.y - 20.0 + float(h) + 1.4, z - 118.0), Kit.M.PLAIN, {"tint": IRON * 0.5, "takes": false})
	k.uncard()
	k.rect_light(Vector3(r.get_center().x - r.size.x * 0.2, r.position.y - 110.0, z - 150.0), Vector3(r.size.x * 0.32, 0.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(0.0, 1.0, -0.25), CORE, power, 62.0, 88.0, group)
	return r

# 천장이 단마다 오르는 방에 보는 쪽에서 드는 약한 빛. a 와 b 는 왼쪽과 오른쪽 끝의 [x, y] 이고, 빛의 띠가 그 사이를 비스듬히 잇는다. e 는 뒷벽이 받는 세기의 어림이다.
func slant_fill(a: Vector2, b: Vector2, z: float, e: float, group: int) -> void:
	const MANY: int = 3
	for i in MANY:
		var c: Vector2 = a.lerp(b, (float(i) + 0.5) / float(MANY))
		var u: Vector2 = (b - a) * 0.5 / float(MANY)
		k.rect_light(Vector3(c.x, c.y, z), Vector3(u.x, u.y, 0.0), Vector3(0.0, 70.0, 56.0), Vector3(0.0, 0.34, -0.94), CORE, e * (z + 420.0) / 230.0, 70.0, 89.0, group)

# ── 정비 갱도의 것들 ─────────────────────────────────────────

# 천장에 박은 네모난 등판. at 은 천장 아랫면의 자리, half 는 판의 반 크기(x, z)다. power 가 0 이면 꺼진 판이다.
func panel_lamp(at: Vector3, half: Vector2, power: float, group: int, col: Color = CORE) -> void:
	k.solid(Vector3(at.x - half.x - 5.0, at.y - 1.0, at.z - half.y - 5.0), Vector3(at.x + half.x + 5.0, at.y + 3.0, at.z + half.y + 5.0), Kit.M.PAINT, iron(2.4), {"sides": "b"})
	var was: String = k.zone
	k.zone = "lit" if power > 0.0 else was
	k.solid(Vector3(at.x - half.x, at.y + 1.0, at.z - half.y), Vector3(at.x + half.x, at.y + 3.8, at.z + half.y), Kit.M.GLOW if power > 0.0 else Kit.M.PLAIN, {"tint": col, "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": false} if power > 0.0 else {"tint": Color(0.05, 0.05, 0.055), "takes": false}, {"sides": "b"})
	k.zone = was
	if power > 0.0:
		k.rect_light(at + Vector3(0.0, 6.0, 0.0), Vector3(half.x * 0.96, 0.0, 0.0), Vector3(0.0, 0.0, half.y * 0.96), Vector3(0.0, 1.0, 0.0), col, power, 66.0, 89.0, group)

# 벽 너머의 불 켜진 방이 들여다보이는 환기 틈. r 은 벽에 난 구멍의 네모, z 는 벽의 앞면이다. 비스듬한 날개 사이로 빛이 새어 나와 바닥에 줄을 긋는다.
func louver(r: Rect2, z: float, group: int, power: float) -> void:
	for q in [[r.position.x - 6.0, r.position.y - 6.0, r.end.x + 6.0, r.position.y], [r.position.x - 6.0, r.end.y, r.end.x + 6.0, r.end.y + 6.0], [r.position.x - 6.0, r.position.y, r.position.x, r.end.y], [r.end.x, r.position.y, r.end.x + 6.0, r.end.y]]:
		k.solid(Vector3(float(q[0]), float(q[1]), z - 40.0), Vector3(float(q[2]), float(q[3]), z + 4.0), Kit.M.PAINT, iron(1.3))
	k.card(z - 8.0)
	var y: float = r.position.y + 6.0
	while y < r.end.y - 2.0:
		k.put(Kit.S.BOX, Vector3(r.get_center().x, y, z - 10.0), Vector3(r.size.x * 0.5, 0.8, 8.5), Kit.M.PAINT, iron(1.5, {"rot": Vector3(-38.0, 0.0, 0.0), "r": 0.2}))
		y += 9.4
	k.uncard()
	# 틈 너머의 방. 뒷벽과 닫힌 문 하나만 보인다
	k.card(z - 190.0)
	var x0: float = r.position.x - 200.0
	var x1: float = r.end.x + 200.0
	k.block(Vector3(x0, r.position.y - 90.0, z - 200.0), Vector3(x1, r.end.y + 130.0, z - 190.0), Kit.M.PAINT, {"tint": Color(0.300, 0.304, 0.320), "wear": 0.12, "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": false})
	k.block(Vector3(r.get_center().x + 14.0, r.position.y - 30.0, z - 190.0), Vector3(r.get_center().x + 62.0, r.end.y + 130.0, z - 188.0), Kit.M.PAINT, iron(2.0))
	k.uncard()
	k.rect_light(Vector3(r.get_center().x, r.position.y - 84.0, z - 130.0), Vector3(90.0, 0.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(0.0, 1.0, 0.0), CORE, power, 66.0, 89.0, group)
	k.rect_light(Vector3(r.get_center().x, r.get_center().y - 20.0, z - 60.0), Vector3(r.size.x * 0.42, 0.0, 0.0), Vector3(0.0, 16.0, 0.0), Vector3(0.0, 0.55, 1.0), CORE, power * 0.7, 40.0, 70.0, group)      # 날개 사이로 새어 바닥에 닿는 빛

# 벽에 달린 둥근 철문. 닫혀 있다. c 는 [가운데 x, 가운데 y, 반지름], z 는 벽면, foot 은 바닥이다.
# 한가운데에 둥근 것을 두지 않는다. 테 속에 테가 겹치면 눈으로 보인다. 가로 살 셋과 왼쪽의 돌쩌귀 띠와 오른쪽의 걸쇠 둘이 문으로 읽히게 한다.
func round_door(c: Vector3, z: float, foot: float) -> void:
	var r: float = c.z
	k.card(z + 5.0)
	k.put(Kit.S.TUBE, Vector3(c.x, c.y, z + 2.0), Vector3(r + 11.0, 3.0, r + 11.0), Kit.M.PAINT, iron(1.5, {"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(11.0, 0.0, 0.0, 0.0), "wear": 0.6}))
	disc(Vector3(c.x, c.y, z + 2.4), r - 1.2, 2.4, Kit.M.PAINT, iron(2.3, {"wear": 0.55}))
	for q in [-0.52, 0.0, 0.52]:      # 가로 살
		var half: float = sqrt(1.0 - float(q) * float(q)) * (r - 5.0)
		k.block(Vector3(c.x - half, c.y + r * float(q) - 3.0, z + 4.0), Vector3(c.x + half, c.y + r * float(q) + 3.0, z + 7.4), Kit.M.PAINT, iron(2.0, {"wear": 0.55}))
	for q in [-0.52, 0.52]:      # 돌쩌귀. 띠가 왼쪽 테를 넘어 벽에 박힌 축까지 이어진다
		var y: float = c.y + r * float(q)
		k.block(Vector3(c.x - r - 17.0, y - 4.0, z + 6.0), Vector3(c.x - r * 0.40, y + 4.0, z + 9.0), Kit.M.PAINT, iron(1.6, {"wear": 0.6}))
		k.block(Vector3(c.x - r - 21.0, y - 9.0, z), Vector3(c.x - r - 14.0, y + 9.0, z + 9.0), Kit.M.PAINT, iron(1.3))
	for q in [-0.26, 0.26]:      # 걸쇠
		var y: float = c.y + r * float(q)
		k.block(Vector3(c.x + r * 0.62, y - 2.4, z + 6.0), Vector3(c.x + r + 7.0, y + 2.4, z + 10.0), Kit.M.PAINT, iron(1.7, {"wear": 0.6}))
	for i in 16:
		var a: float = TAU * (float(i) + 0.5) / 16.0
		disc(Vector3(c.x + cos(a) * (r + 5.5), c.y + sin(a) * (r + 5.5), z + 5.4), 1.7, 0.9, Kit.M.STEEL, {"tint": IRON * 2.0, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.uncard()
	k.solid(Vector3(c.x - r - 14.0, c.y + r + 3.0, z), Vector3(c.x + r + 14.0, foot, z + 16.0), Kit.M.CONCRETE, stone(0.8, 58), {"sides": "t"})      # 문턱

# ── 비운 회랑의 것들 ─────────────────────────────────────────

# 천장에서 봉 둘로 매단 긴 등. x 는 가운데, half 는 반 길이, y 는 등의 아랫면, z 는 자리, top 은 천장이다.
func hung_lamp(x: float, half: float, y: float, z: float, top: float, power: float, group: int) -> void:
	k.card(z + 7.0)
	for s in [-0.62, 0.62]:
		k.block(Vector3(x + half * float(s) - 1.1, top - 2.0, z - 1.1), Vector3(x + half * float(s) + 1.1, y - 8.0, z + 1.1), Kit.M.PAINT, iron(1.2, {"wear": 0.1, "b": Vector4.ZERO}))
	k.block(Vector3(x - half, y - 9.0, z - 7.0), Vector3(x + half, y - 2.4, z + 7.0), Kit.M.PAINT, iron(2.0, {"wear": 0.1, "r": 1.2, "b": Vector4.ZERO}))
	k.uncard()
	_lit(func() -> void: k.block(Vector3(x - half + 2.0, y - 2.4, z - 5.6), Vector3(x + half - 2.0, y, z + 6.6), Kit.M.GLOW, {"tint": CORE, "b": Vector4(0.85, 0.0, 0.0, 0.0), "takes": false}), z + 6.6)
	k.rect_light(Vector3(x, y + 1.0, z), Vector3(half * 0.94, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 1.0, 0.0), CORE, power, 64.0, 89.0, group)

# 회랑 쪽으로 직각까지 젖혀 둔 문짝. x 는 돌쩌귀가 달린 문틀의 안쪽, side 는 문짝이 문의 왼쪽(-1)에 섰는지 오른쪽(1)에 섰는지, w 는 문짝의 너비, z 는 벽의 앞면이다.
func swung_door(x: float, side: float, w: float, top: float, foot: float, z: float, tint: Color) -> void:
	var a: float = x if side > 0.0 else x - 5.0
	k.mass(Vector3(a, top + 2.0, z + 4.0), Vector3(a + 5.0, foot - 1.4, z + 4.0 + w), {"sides": "tlr", "tol": 6.0})
	k.block(Vector3(a, top + 2.0, z + 4.0), Vector3(a + 5.0, foot - 1.4, z + 4.0 + w), Kit.M.PAINT, {"tint": tint, "wear": 0.14, "r": 0.8, "b": Vector4.ZERO, "takes": true, "seed": int(absf(x)) % 89})
	for s in [-1.0, 1.0]:      # 양면의 미는 판과 손잡이
		var f: float = a + 2.5 + 2.9 * float(s)
		k.block(Vector3(f - 0.5, foot - 128.0, z + w - 16.0), Vector3(f + 0.5, foot - 74.0, z + w - 4.0), Kit.M.STEEL, {"tint": IRON * 2.2, "b": Vector4(-0.9, 0.0, 0.0, 0.0)})
		k.put(Kit.S.CYL, Vector3(f + 2.0 * float(s), foot - 101.0, z + w - 10.0), Vector3(1.3, 17.0, 1.3), Kit.M.STEEL, {"tint": IRON * 3.0, "b": Vector4(-0.9, 0.0, 0.0, 0.0)})
	k.close()

# 벽에 난 문구멍을 두른 쇠 문틀. 벽에 뚫을 네모를 돌려준다. thick 은 벽의 두께다.
func door_frame(x: float, half: float, top: float, foot: float, z: float, thick: float, tint: Color) -> Rect2:
	var o: Dictionary = {"tint": tint, "wear": 0.14, "r": 0.8, "b": Vector4.ZERO, "takes": true}
	k.solid(Vector3(x - half - 9.0, top - 9.0, z - thick), Vector3(x - half, foot, z + 4.0), Kit.M.PAINT, o, {"sides": "r"})
	k.solid(Vector3(x + half, top - 9.0, z - thick), Vector3(x + half + 9.0, foot, z + 4.0), Kit.M.PAINT, o, {"sides": "l"})
	k.solid(Vector3(x - half, top - 9.0, z - thick), Vector3(x + half, top, z + 4.0), Kit.M.PAINT, o, {"sides": "b"})
	return Rect2(x - half - 4.0, top - 4.0, half * 2.0 + 8.0, foot - top + 4.0)

# 문구멍에 내려진 쇠창살. 납작한 살을 네모 칸으로 엮었고, 밑의 굵은 가로대는 바닥의 걸쇠에 물려 있다. 너머가 보여도 지나갈 수 없는 문에 쓴다.
# 등진 빛 앞에서 검은 윤곽으로 보이고, 햇빛이 지나가면 바닥에 창살의 그림자가 진다. 앞에서 빛을 받으면 벽돌담의 줄눈처럼 보이므로, 앞을 비추는 빛 묶음을 뺀 자리(zone)에 담는다.
# hole 은 문구멍, z 는 살의 앞면이다.
func bars_down(hole: Rect2, z: float, tint: Color) -> void:
	const CELL: float = 37.0
	var a: float = hole.position.x + 9.0
	var b: float = hole.end.x - 9.0
	var top: float = hole.position.y + 26.0
	var low: float = hole.end.y - 14.0
	var o: Dictionary = {"tint": tint, "wear": 0.14, "r": 0.5, "b": Vector4.ZERO, "takes": false}
	k.card(z)
	var many: int = int(round((b - a) / CELL))
	for i in range(1, many):
		var x: float = lerpf(a, b, float(i) / float(many))
		k.block(Vector3(x - 3.2, top - 2.0, z - 7.0), Vector3(x + 3.2, low + 4.0, z - 3.0), Kit.M.PAINT, o)
	var rows: int = int(round((low - top) / CELL))
	for i in range(1, rows):
		var y: float = lerpf(top, low, float(i) / float(rows))
		k.block(Vector3(a - 2.0, y - 3.2, z - 4.0), Vector3(b + 2.0, y + 3.2, z), Kit.M.PAINT, o)
	k.uncard()
	k.card(z + 6.0)
	k.block(Vector3(hole.position.x, hole.position.y - 2.0, z - 16.0), Vector3(hole.end.x, top, z + 6.0), Kit.M.PAINT, o)      # 창살이 드나드는 위의 틀
	for x in [hole.position.x, hole.end.x - 9.0]:      # 창살의 끝을 무는 레일
		k.block(Vector3(float(x), top - 1.0, z - 9.0), Vector3(float(x) + 9.0, hole.end.y, z + 5.0), Kit.M.PAINT, o)
	k.block(Vector3(a - 2.0, low, z - 7.0), Vector3(b + 2.0, hole.end.y - 1.0, z + 3.0), Kit.M.PAINT, o)
	for x in [lerpf(a, b, 0.22), lerpf(a, b, 0.80)]:      # 바닥에 걸어 잠근 쇠
		k.block(Vector3(float(x) - 10.0, low - 9.0, z), Vector3(float(x) + 10.0, hole.end.y, z + 6.0), Kit.M.PAINT, o)
	k.uncard()

# 아주 먼 데서 오는 나란한 햇빛 한 줄기. at 은 빛이 지나는 자리, way 는 빛이 가는 쪽, wide 는 그 자리에서 고르게 밝은 반지름, e 는 빛을 바로 마주 본 면이 받는 세기다.
# 창이나 문의 모양대로 빛이 잘리게 하려면 빛이 지나는 길을 하늘 그림이 막지 않아야 한다. 하늘은 등의 유리(LENS)로 놓는다.
func sunbeam(at: Vector3, way: Vector3, wide: float, day: Color, e: float, group: int, from: float = 6000.0) -> void:
	var d: Vector3 = way.normalized()
	var side: Vector3 = d.cross(Vector3.UP).normalized()
	var half: float = from * 0.012
	var inner: float = rad_to_deg(atan(wide / from))
	k.rect_light(at - d * from, side * half, side.cross(d).normalized() * half, d, day, e * from * from / (4.0 * half * half), inner, inner * 1.35, group)

# 쇠 다리 의자 하나. at 은 발치의 가운데, turn 은 몸을 돌린 각도다
func seat(at: Vector3, turn: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(turn))
	var o: Dictionary = {"tint": IRON * 0.9, "takes": false}
	var skin_: Dictionary = iron(2.0, {"wear": 0.1, "b": Vector4.ZERO, "rot": Vector3(0.0, turn, 0.0)})
	k.put(Kit.S.BOX, at + Vector3(0.0, -14.6, 0.0), Vector3(7.6, 0.9, 7.4), Kit.M.PAINT, skin_)
	k.put(Kit.S.BOX, at + b * Vector3(0.0, -27.0, -7.0), Vector3(7.6, 4.2, 0.7), Kit.M.PAINT, skin_)
	for q in [[-6.8, -6.8, 31.0], [6.8, -6.8, 31.0], [-6.8, 6.8, 14.0], [6.8, 6.8, 14.0]]:
		k.put(Kit.S.CYL, at + b * Vector3(float(q[0]), 0.0, float(q[1])) - Vector3(0.0, float(q[2]) * 0.5, 0.0), Vector3(0.7, float(q[2]) * 0.5, 0.7), Kit.M.PLAIN, o)

# 문 너머의 빈 방. 끝 벽의 창으로 새벽빛이 들어와 문을 지나 회랑의 바닥까지 뻗는다.
# x 는 문의 가운데, half 는 문의 반 너비, foot 은 바닥, z 는 회랑 벽의 뒷면, far 는 창이 난 벽, day 는 하늘의 빛깔, e 는 빛의 세기다. 빛은 오른쪽에서 왼쪽으로 조금 비스듬히 든다. left 는 남겨 두고 간 물건("desk" 는 책상과 의자, "chair" 는 의자 하나)이다.
func bare_room(x: float, half: float, foot: float, z: float, far: float, day: Color, e: float, group: int, left: String = "") -> void:
	const TURN: float = 0.20      # 앞으로 1 올 때 왼쪽으로 가는 만큼
	const FALL: float = 0.27      # 앞으로 1 올 때 내려가는 만큼
	var x0: float = x - half - 150.0
	var x1: float = x + half + 146.0
	var roof: float = foot - 330.0
	var paint: Dictionary = skin(Color(0.150, 0.152, 0.160), Vector4(0.0, 0.0, 0.35, 0.15), int(absf(x)) % 83)
	var win := Rect2(x + half * 0.30, foot - 208.0, half * 0.9 + 84.0, 124.0)
	k.solid(Vector3(x0 - 20.0, foot, far), Vector3(x1 + 20.0, foot + 18.0, z), Kit.M.FLOOR, skin(Color(0.200, 0.203, 0.213), Vector4(118.0, 0.25, 0.0, 0.0), 71), {"sides": "t"})
	k.solid(Vector3(x0 - 20.0, roof, far), Vector3(x0, foot, z), Kit.M.CONCRETE, paint, {"sides": "r"})
	k.solid(Vector3(x1, roof, far), Vector3(x1 + 20.0, foot, z), Kit.M.CONCRETE, paint, {"sides": "l"})
	k.unseen()
	k.block(Vector3(x0 - 20.0, roof - 16.0, far - 24.0), Vector3(x1 + 20.0, roof, z), Kit.M.PLAIN, {"tint": Color(0.1, 0.1, 0.1), "takes": false})
	k.unfold()
	wall_with(x0 - 20.0, x1 + 20.0, roof, foot, far, Kit.M.CONCRETE, paint, [win], 24.0)
	k.card(far - 6.0)      # 창살. 한가운데를 비켜 선다
	var o: Dictionary = {"tint": IRON * 0.9, "takes": false}
	for t in [0.0, 0.36, 1.0]:
		var bx: float = lerpf(win.position.x, win.end.x, float(t))
		k.block(Vector3(bx - 2.6, win.position.y, far - 14.0), Vector3(bx + 2.6, win.end.y, far - 6.0), Kit.M.PLAIN, o)
	for y in [win.position.y, win.position.y + 38.0, win.end.y]:
		k.block(Vector3(win.position.x, float(y) - 2.2, far - 14.0), Vector3(win.end.x, float(y) + 2.2, far - 6.0), Kit.M.PLAIN, o)
	k.uncard()
	var was: String = k.zone
	var keep: int = k.kind
	k.zone = "lit"
	k.kind = Kit.LENS
	var glow: float = 0.7 + 0.3 * e
	mist(Vector2(win.position.x - 60.0, win.end.x + 60.0), win.position.y - 40.0, win.end.y + 60.0, far - 40.0, day, 0.36 * glow, 0.22 * glow, 10)
	k.kind = keep
	k.zone = was
	sunbeam(Vector3(win.get_center().x, win.get_center().y, far), Vector3(-TURN, FALL, 1.0), win.size.x * 0.5 + 40.0, day, 2.7 * e, group)
	k.rect_light(Vector3(win.get_center().x, win.get_center().y, far + 2.0), Vector3(win.size.x * 0.5, 0.0, 0.0), Vector3(0.0, win.size.y * 0.5, 0.0), Vector3(-0.1, 0.25, 1.0), day, 1.5 * e, 58.0, 89.0, group)      # 창으로 퍼져 드는 하늘빛
	if left != "":      # 남겨 두고 간 것. 창으로 든 빛줄기 한가운데에 놓아, 그림자가 문 밖의 바닥까지 뻗는다
		var c := Vector3(win.get_center().x - TURN * (far * -1.0 - 330.0), foot, -330.0)
		k.card(c.z + 14.0)
		if left == "desk":
			var o1: Dictionary = iron(2.4, {"wear": 0.1, "b": Vector4.ZERO})
			k.block(c + Vector3(-36.0, -25.0, -14.0), c + Vector3(36.0, -22.6, 14.0), Kit.M.PAINT, o1)
			for sx in [-33.0, 31.0]:
				for sz in [-12.0, 10.0]:
					k.block(c + Vector3(float(sx), -22.6, float(sz)), c + Vector3(float(sx) + 2.0, 0.0, float(sz) + 2.0), Kit.M.PLAIN, {"tint": IRON * 0.9, "takes": false})
			k.block(c + Vector3(12.0, -22.6, -11.0), c + Vector3(30.0, -7.0, 11.0), Kit.M.PAINT, iron(1.8, {"wear": 0.1, "b": Vector4.ZERO}))      # 서랍
			seat(c + Vector3(-58.0, 0.0, 2.0), 62.0)
		else:
			seat(c, 24.0)
		k.uncard()
	# 바닥에 누운 빛이 되비쳐 문 둘레의 벽을 밝힌다
	k.rect_light(Vector3(x - TURN * (60.0 - z), foot - 3.0, z + 126.0), Vector3(half * 0.8, 0.0, 0.0), Vector3(0.0, 0.0, 70.0), Vector3(0.0, -1.0, -0.3), day, 3.0 * e, 60.0, 89.0, group)

# ── 바깥 ──────────────────────────────────────────────────

# 멀어질수록 밝은 바깥의 공기. x 는 덮는 범위, y0 과 y1 은 위와 아래, hi 와 lo 는 위아래의 밝기다. 등으로 세지 않으므로 비추는 빛은 따로 놓는다.
func mist(x: Vector2, y0: float, y1: float, z: float, col: Color, hi: float, lo: float, n: int = 18) -> void:
	k.card(z)
	for i in n:
		var t: float = (float(i) + 0.5) / float(n)
		k.block(Vector3(x.x, lerpf(y0, y1, float(i) / float(n)), z - 20.0), Vector3(x.y, lerpf(y0, y1, float(i + 1) / float(n)) + 0.5, z), Kit.M.GLOW, {"tint": col, "b": Vector4(lerpf(hi, lo, sqrt(t)), 0.0, 0.0, 0.0), "takes": false})
	k.uncard()

# 바늘잎나무의 윤곽 하나. foot 은 밑동, h 는 키다. 가지가 층층이 처져 있다. 밝은 공기 앞에 어둡게 서는 자리에만 쓴다.
func fir(x: float, foot: float, h: float, z: float, tint: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(x * 13.0 + z * 7.0)) + 5
	var o: Dictionary = {"tint": tint, "takes": false}
	k.card(z)
	const MANY: int = 23
	for i in MANY:
		var u: float = (float(i) + rng.randf_range(-0.2, 0.2)) / float(MANY)
		for s in [-1.0, 1.0]:
			var w: float = h * (0.165 * pow(1.0 - clampf(u, 0.0, 1.0), 0.9) + 0.012) * rng.randf_range(0.58, 1.20)
			k.put(Kit.S.BALL, Vector3(x + w * 0.44 * float(s), foot - h * (0.12 + 0.84 * u) + w * 0.16 + h * rng.randf_range(-0.012, 0.012), z), Vector3(w * 0.58, h * 0.013 + w * 0.13, w * 0.3), Kit.M.PLAIN, o.merged({"rot": Vector3(0.0, 0.0, rng.randf_range(9.0, 25.0) * float(s))}))
	k.put(Kit.S.TAPER, Vector3(x, foot - h * 0.5, z), Vector3(h * 0.016, h * 0.5, h * 0.016), Kit.M.PLAIN, o.merged({"a": Vector4(0.12, 1.0, 0.0, 0.0)}))
	k.uncard()

# ── 끝 벽 ─────────────────────────────────────────────────

# 나가는 문이 달린 끝 벽과 게임의 장치들. dev.mount 의 벽은 하늘까지 올라가 천장과 그리는 차례가 어긋나므로, 천장(top)에서 멈추는 벽을 세운다. 놓은 장치의 이름들을 돌려준다.
func way_out(dev: RefCounted, map: Dictionary, room: String, top: float, back: float, look: Dictionary, skip: Dictionary = {}) -> Array[String]:
	for m in dev.mounts(map, room):
		if str(m["what"]) != "exit":
			continue
		var h: Rect2 = m["hole"]
		var a: Rect2 = m["area"]
		var z: float = m["z"]
		k.mass(Vector3(a.position.x, top, back), Vector3(a.end.x + 340.0, a.end.y, z), {"sides": "l", "hollow": true})
		for c in [[a.position.x, top, h.position.x, a.end.y], [h.end.x, top, a.end.x + 340.0, a.end.y], [h.position.x, top, h.end.x, h.position.y]]:
			k.block(Vector3(float(c[0]), float(c[1]), back), Vector3(float(c[2]), float(c[3]), z), Kit.M.CONCRETE, look)
		k.close()
	var rest: Dictionary = map.duplicate()
	for key in skip:
		rest[key] = skip[key]
	return dev.place(rest, room)
