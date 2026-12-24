extends "res://tools/bake/parts/Common.gd"

# 몰려오는 적을 막는 방 둘의 부품. 막 4의 저지선(holdout_0)과 막 5의 반응로 제어실(core_defense_0)이 쓴다.
#     var c: RefCounted = Core.new(kit)
#
# 두 방은 카메라가 멈춰 있고 눈이 바닥보다 560 높다. 그래서 방을 깊게 파면 요원의 뒤에는 잔잔한 바닥만 놓이고, 물건과 뒷벽은 모두 요원의 머리 위로 올라간다.
# 싸움터를 비우는 일을 어둠이 아니라 깊이가 맡는다. 끝 벽도 비스듬히 넓게 보이므로 적이 들어오는 문을 거기에 낸다.
# 치수의 근거(1 m 는 32px): 화물차가 드나드는 문은 높이 8 m 안팎, 화물차의 전조등은 땅에서 1.5 m, 책상은 1.1 m, 난간은 1.1 m 다.

const FLOOD: Color = Color(1.0, 0.982, 0.920)          # 투광 백(#f1efe6)
const STONE: Color = Color(0.300, 0.298, 0.292)        # 콘크리트
const IRON: Color = Color(0.105, 0.105, 0.106)         # 철골의 칠
const PALE: Color = Color(0.560, 0.555, 0.535)         # 벽과 문에 칠한 흰 글씨

# 두 모서리를 아무 차례로나 받는 덩어리 하나. 왼쪽 벽과 오른쪽 벽의 물건을 한 식으로 짓는 데 쓴다. 돌려주는 것은 덩어리 번호다.
func lump(a: Vector3, b: Vector3, mat: int, o: Dictionary, how: Dictionary = {}) -> int:
	var lo: Vector3 = a.min(b)
	var hi: Vector3 = a.max(b)
	var m: int = k.mass(lo, hi, how)
	k.block(lo, hi, mat, o)
	k.close()
	return m

func iron(tone: float = 1.0, o: Dictionary = {}) -> Dictionary:
	return {"tint": IRON * tone, "wear": 0.34, "r": 0.9, "b": Vector4(0.5, 0.0, 0.0, 0.2)}.merged(o, true)

# ── 끝 벽의 차량 문 ─────────────────────────────────────────

# 끝 벽 하나와 거기에 난 차량 문. x 는 방 쪽의 면이고 dir 은 그 면이 바라보는 쪽(왼쪽 벽이면 1)이다. 문은 z0(뒤)에서 z1(앞)까지이고 위 끝은 top 이다.
# 말아 올리는 셔터가 low 까지 내려와 있고, 그 밑으로 바깥의 빛이 들어온다. tilt 는 셔터가 걸려 기운 각도다. word 를 적으면 셔터에 흰 글씨를 칠한다.
func gate_wall(x: float, dir: float, lid: float, foot: float, back: float, z0: float, z1: float, top: float, low: float, tilt: float = 0.0, word: String = "") -> void:
	const DEEP_: float = 72.0      # 벽의 두께
	var side: String = "r" if dir > 0.0 else "l"
	var out: float = x - DEEP_ * dir
	var stone: Dictionary = skin(STONE * 0.60, Vector4(262.0, 148.0, 0.7, 0.45), 61)
	var a := Vector3(minf(x, out), lid - 4.0, back - 8.0)
	var b := Vector3(maxf(x, out), foot + 3.0, -6.0)
	k.mass(a, b, {"sides": side, "hollow": true})
	k.block(Vector3(a.x, a.y, a.z), Vector3(b.x, b.y, z0), Kit.M.CONCRETE, stone)
	k.block(Vector3(a.x, a.y, z0), Vector3(b.x, top, z1), Kit.M.CONCRETE, stone)
	k.block(Vector3(a.x, a.y, z1), Vector3(b.x, b.y, b.z), Kit.M.CONCRETE, stone)
	k.close()
	k.block(Vector3(a.x, top - 2.0, z0), Vector3(b.x - 0.4, foot, z0 + 2.4), Kit.M.PAINT, iron(0.45, {"takes": true}))      # 문의 뒤쪽 설주가 보는 쪽을 향한 면. 철판을 둘렀다
	lump(Vector3(out, lid - 4.0, -46.0), Vector3(out - 420.0 * dir, foot + 3.0, -6.0), Kit.M.CONCRETE, {"tint": STONE * 0.10, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43}, {"sides": ""})      # 벽 바깥은 화면 끝의 단면이다
	# 셔터가 오르내리는 홈과, 말린 셔터가 든 통
	for z in [[z0 - 3.0, z0 + 13.0], [z1 - 13.0, z1 + 3.0]]:
		lump(Vector3(x, top - 4.0, float(z[0])), Vector3(x + 10.0 * dir, foot, float(z[1])), Kit.M.PAINT, iron(1.5), {"sides": side})
	lump(Vector3(x, top - 60.0, z0 - 18.0), Vector3(x + 40.0 * dir, top + 2.0, z1 + 14.0), Kit.M.PAINT, iron(1.15), {"sides": side + "t"})
	lump(Vector3(x, top - 44.0, z1 + 14.0), Vector3(x + 26.0 * dir, top - 12.0, z1 + 36.0), Kit.M.PAINT, iron(1.7), {"sides": side + "t"})      # 감는 모터
	# 셔터
	var at: float = x - 30.0 * dir
	var mid: float = (z0 + z1) * 0.5
	var half: float = (z1 - z0) * 0.5
	var slope_: float = tan(deg_to_rad(tilt))
	k.mass(Vector3(at - 4.0, top - 40.0, z0), Vector3(at + 4.0, low + absf(slope_) * half + 8.0, z1), {"sides": side, "tol": 7.0})
	var y: float = low
	while y > top - 34.0:      # 살은 아래에서부터 쌓는다. 맨 아래 살이 온전해야 셔터의 끝이 또렷하다
		k.put(Kit.S.BOX, Vector3(at, y - 8.0, mid), Vector3(2.4, 7.2, half), Kit.M.PAINT, {"rot": Vector3(tilt, 0.0, 0.0), "tint": STONE * 0.44, "wear": 0.25, "r": 2.2, "takes": true, "b": Vector4(0.5, 0.0, 0.0, 0.0), "seed": 71})
		y -= 16.0
	k.put(Kit.S.BOX, Vector3(at, low + 3.0, mid), Vector3(3.8, 5.0, half), Kit.M.PAINT, iron(1.6, {"rot": Vector3(tilt, 0.0, 0.0), "r": 1.0}))
	k.block(Vector3(at - 2.0, top - 40.0, z0), Vector3(at + 1.0, top + 4.0, z1), Kit.M.PLAIN, HOLE)
	k.close()
	if word != "":
		_side_word(word, Vector3(at + 2.4 * dir, (top + low) * 0.5 + 2.0, mid), minf(low - top - 44.0, 92.0), dir, PALE * 0.62, 0.86, tilt)

# 옆을 보는 면에 쓴 글씨. 왼쪽 벽에서는 깊은 쪽이 오른쪽에 보이므로 글자판을 뒤집어 넣어야 바로 읽힌다
func _side_word(word: String, at: Vector3, height: float, dir: float, col: Color, left: float, tilt: float) -> void:
	if not k._glyph_at.has(word):
		return
	var r: Rect2 = k._glyph_at[word]
	var u := Vector2(r.position.x, r.end.x) if dir < 0.0 else Vector2(r.end.x, r.position.x)
	k.mark(Kit.K.GLYPH, at, Vector2(height * r.size.x / r.size.y * 0.5, height * 0.5), Kit.F.SIDE, col, left, Vector4(u.x / 1024.0, r.position.y / 512.0, u.y / 1024.0, r.end.y / 512.0), tilt)

# 문 밖에 서서 전조등을 켠 화물차의 앞머리. x 는 앞 끝이고 dir 은 차가 바라보는 쪽이다. 셔터 밑으로 등과 범퍼만 보인다.
func nose(x: float, dir: float, z: float, foot: float, group: int, power: float) -> void:
	var side: String = "r" if dir > 0.0 else "l"
	lump(Vector3(x - 170.0 * dir, foot - 112.0, z - 40.0), Vector3(x - 8.0 * dir, foot - 34.0, z + 40.0), Kit.M.PAINT, iron(0.24), {"sides": side + "t"})
	lump(Vector3(x - 14.0 * dir, foot - 38.0, z - 44.0), Vector3(x, foot - 16.0, z + 44.0), Kit.M.PAINT, iron(0.34), {"sides": side + "t"})
	for s in [-1.0, 1.0]:
		lens(Vector3(x - 7.0 * dir, foot - 50.0, z + 27.0 * float(s)), Vector3(0.0, 0.0, 8.0), Vector3(0.0, 6.0, 0.0), Vector3(dir, 0.05, 0.02), power, {"group": group, "col": FLOOD, "glass": FLOOD, "shine": 6.0, "inner": 34.0, "outer": 78.0})
		lump(Vector3(x - 100.0 * dir, foot - 34.0, z + 24.0 * float(s) - 8.0), Vector3(x - 40.0 * dir, foot, z + 24.0 * float(s) + 8.0), Kit.M.RUBBER, {"tint": Color(0.022, 0.022, 0.022), "r": 6.0}, {"sides": side})

# ── 앞으로 뻗은 통로 ────────────────────────────────────────

# 뒷벽의 회랑에서 보는 쪽으로 곧게 뻗은 점검 통로. 앞 끝이 게임의 발판이다. x0 과 x1 은 양옆, y 는 밟는 윗면, back 은 회랑과 만나는 깊이이고, face 는 방 가운데를 바라보는 쪽("r" 이면 왼쪽 통로)이다.
# 옆판(철판 난간)은 앞에서 물러나 시작한다. 발판에 선 사람의 다리와 겹치지 않고, 옆에서 뛰어오를 수 있어 보인다.
func pier(x0: float, x1: float, y: float, foot: float, back: float, face: String) -> void:
	const RAIL: float = -112.0
	var inner: float = x1 if face == "r" else x0
	var way: float = 1.0 if face == "r" else -1.0
	k.mass(Vector3(x0, y, back), Vector3(x1, y + 4.0, 5.4), {"sides": "t"})
	k.block(Vector3(x0, y, back), Vector3(x1, y + 4.0, 5.4), Kit.M.PAINT, iron(0.95, {"wear": 0.55, "takes": true}))
	k.close()
	lip(x0, x1, y, 3.8, 6.4)
	k.block(Vector3(x0, y + 3.6, 1.0), Vector3(x1, y + 22.0, 5.0), Kit.M.PAINT, iron(1.2))      # 앞 보
	lump(Vector3(inner, y + 1.0, back), Vector3(inner - 7.0 * way, y + 25.0, 1.0), Kit.M.PAINT, iron(1.5, {"takes": true}), {"sides": face})
	for x in [[inner, inner - 3.0 * way], [x0 if way > 0.0 else x1, (x0 if way > 0.0 else x1) + 3.0 * way]]:
		k.mass(Vector3(minf(float(x[0]), float(x[1])), y - 34.0, back), Vector3(maxf(float(x[0]), float(x[1])), y, RAIL), {"sides": face, "tol": 5.0})
		k.block(Vector3(minf(float(x[0]), float(x[1])), y - 31.0, back), Vector3(maxf(float(x[0]), float(x[1])), y, RAIL), Kit.M.PAINT, iron(1.7, {"takes": true}))
		k.block(Vector3(minf(float(x[0]), float(x[1])) - 1.4, y - 35.0, back), Vector3(maxf(float(x[0]), float(x[1])) + 1.4, y - 31.0, RAIL + 1.0), Kit.M.PAINT, iron(1.1))
		k.close()
	# 두 다리로 선 문틀 둘. 앞의 것은 발판 바로 밑에, 뒤의 것은 통로의 가운데쯤에 선다
	for e in [[-62.0, -36.0, 1.35], [-410.0, -384.0, 1.0]]:
		var tone: float = float(e[2])
		lump(Vector3(x0 + 4.0, y + 21.0, float(e[0])), Vector3(x1 - 4.0, y + 43.0, float(e[1])), Kit.M.PAINT, iron(tone), {"sides": face})
		for x in [x0 + 8.0, x1 - 28.0]:
			lump(Vector3(float(x), y + 40.0, float(e[0])), Vector3(float(x) + 20.0, foot, float(e[1])), Kit.M.PAINT, iron(tone, {"takes": true}), {"sides": face})
			lump(Vector3(float(x) - 8.0, foot - 5.0, float(e[0]) - 8.0), Vector3(float(x) + 28.0, foot, float(e[1]) + 8.0), Kit.M.PAINT, iron(tone * 0.9), {"sides": face + "t"})

# 앞 문틀의 다리에서 옆으로 내민 낮은 발판. post 는 다리의 면이고, 비스듬한 버팀대 둘이 다리의 아래쪽으로 무게를 보낸다.
func bracket(x0: float, x1: float, y: float, post: float) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, -84.0, 6.4, {"solid": true})
	settle(was)
	var tip: float = x1 if absf(x1 - post) > absf(x0 - post) else x0
	var way: float = signf(tip - post)
	lump(Vector3(post, y + 3.0, -58.0), Vector3(tip - 6.0 * way, y + 17.0, -40.0), Kit.M.PAINT, iron(1.3), {"sides": "l" if way < 0.0 else "r"})
	k.card(-44.0)
	bar(Vector3(post, y + 82.0, -49.0), Vector3(tip - 26.0 * way, y + 17.0, -49.0), 4.4, 5.0, IRON * 1.25)
	k.block(Vector3(minf(post, post + 5.0 * way), y + 66.0, -58.0), Vector3(maxf(post, post + 5.0 * way), y + 96.0, -40.0), Kit.M.PAINT, iron(1.5))
	k.uncard()

# ── 둥근 통제 데스크 ────────────────────────────────────────

# 낮은 단 위에 고리로 두른 책상. at 은 바닥의 가운데, r 은 책상의 바깥 반지름이다. 위에서 내려다보이므로 고리의 윗면이 한 줄로 이어져야 한다.
# screens 는 화면 하나마다 [각도(도, 0 이 오른쪽, 90 이 보는 쪽), 너비, 남은 빛] 이다. 앞줄은 등이, 뒷줄은 유리가 보인다.
# door 는 드나드는 틈이 난 각도(도)다. 고리가 다 막혀 있으면 우물로 보인다.
func ring_desk(at: Vector3, r: float, screens: Array, chairs: Array, door: float) -> void:
	const HIGH_: float = 37.0
	const STEP: float = 11.0
	const DEEP_: float = 44.0
	var foot: float = at.y
	var deck: float = foot - STEP
	var top: float = deck - HIGH_
	var wide: float = r + 34.0
	k.mass(Vector3(at.x - wide, deck, at.z - wide), Vector3(at.x + wide, foot, at.z + wide), {"sides": "t", "lip": false, "hollow": true})
	k.put(Kit.S.CYL, Vector3(at.x, deck + STEP * 0.5, at.z), Vector3(wide, STEP * 0.5, wide), Kit.M.CONCRETE, {"tint": STONE * 0.66, "b": Vector4(0.0, 0.0, 0.0, 0.5), "r": 1.0, "takes": true, "seed": 33})
	k.close()
	# 책상의 몸. 안쪽 벽은 뒤 반 바퀴만, 바깥 벽은 앞 반 바퀴만 보인다
	var many: int = 26
	var one: float = TAU / float(many)
	for front in [false, true]:
		k.ring(at.x, at.z, r if front else r - DEEP_ + 6.0, top, deck, front)
		for i in many:
			var a: float = one * (float(i) + 0.5)
			if (sin(a) > 0.0) != bool(front) or absf(angle_difference(a, deg_to_rad(door))) < one * 1.2:
				continue
			_block_on(at, a, r - DEEP_ * 0.5, (top + deck) * 0.5, Vector3((r * one) * 0.5 - 0.8, HIGH_ * 0.5, DEEP_ * 0.5 - 5.0), {"tint": STONE * 0.36, "wear": 0.2, "r": 0.8, "takes": true, "b": Vector4(0.3, 0.0, 0.0, 0.0), "seed": 35})
			_block_on(at, a, r - DEEP_ * 0.5, deck - 3.0, Vector3((r * one) * 0.5 + 0.6, 3.0, DEEP_ * 0.5 - 9.0), {"tint": Color(0.016, 0.016, 0.017), "wear": 0.0, "r": 0.1})
		k.unfold()
	k.mass(Vector3(at.x - r - 4.0, top - 3.0, at.z - r - 4.0), Vector3(at.x + r + 4.0, top + 1.0, at.z + r + 4.0), {"sides": "t", "lip": false, "hollow": true, "tol": 4.0})
	for i in many:
		var a: float = one * (float(i) + 0.5)
		if absf(angle_difference(a, deg_to_rad(door))) >= one * 1.2:
			_block_on(at, a, r - DEEP_ * 0.5 + 2.0, top - 1.0, Vector3((r * one) * 0.5 + 0.9, 2.0, DEEP_ * 0.5 + 2.0), {"tint": STONE * 0.98, "wear": 0.25, "r": 0.8, "takes": true, "b": Vector4(0.3, 0.0, 0.0, 0.0), "seed": 36})
	k.close()
	for e in screens:
		_screen(at, top - 3.0, r - 16.0, deg_to_rad(float(e[0])), float(e[1]), float(e[2]))
	for e in chairs:
		_chair(Vector3(at.x + float(e[0]), deck, at.z + float(e[1])), float(e[2]))

# 가운데 at 을 바라보며 고리를 따라 돌려 세운 상자. half 의 z 가 가운데를 향한 쪽이다
func _block_on(at: Vector3, a: float, r: float, y: float, half: Vector3, o: Dictionary) -> void:
	var out := Vector3(cos(a), 0.0, sin(a))
	k.put(Kit.S.BOX, Vector3(at.x + out.x * r, y, at.z + out.z * r), half, Kit.M.PAINT, o.merged({"quat": Basis(Vector3(-out.z, 0.0, out.x), Vector3.UP, -out).get_rotation_quaternion()}))

# 책상 위에서 가운데를 바라보는 화면 하나
func _screen(at: Vector3, y: float, r: float, turn: float, w: float, glow: float) -> void:
	var out := Vector3(cos(turn), 0.0, sin(turn))
	var q: Quaternion = Basis(Vector3(-out.z, 0.0, out.x), Vector3.UP, -out).get_rotation_quaternion()
	var c: Vector3 = at + out * r
	k.card(c.z + 3.0)
	var high: float = w * 0.31
	k.put(Kit.S.BOX, Vector3(c.x, y - 7.0 - high, c.z), Vector3(w * 0.5, high, 1.8), Kit.M.PAINT, iron(1.1, {"quat": q, "r": 0.8}))
	k.put(Kit.S.BOX, Vector3(c.x, y - 7.0 - high, c.z) - out * 2.1, Vector3(w * 0.5 - 1.8, high - 1.8, 0.4), Kit.M.GLOW if glow > 0.0 else Kit.M.PLAIN, {"quat": q, "tint": Color(1.0, 0.99, 0.96) if glow > 0.0 else Color(0.036, 0.036, 0.038), "takes": false, "r": 0.2, "b": Vector4(glow, 0.0, 0.0, 0.0)})
	k.block(Vector3(c.x - 2.6, y - 8.0, c.z - 1.5), Vector3(c.x + 2.6, y, c.z + 1.5), Kit.M.PAINT, iron(0.9))
	k.uncard()

# 바퀴 달린 의자. turn 은 등받이가 향한 쪽(도)이다
func _chair(at: Vector3, turn: float) -> void:
	var a: float = deg_to_rad(turn)
	var out := Vector3(cos(a), 0.0, sin(a))
	var q: Quaternion = Basis(Vector3(-out.z, 0.0, out.x), Vector3.UP, -out).get_rotation_quaternion()
	var o: Dictionary = {"tint": Color(0.045, 0.045, 0.046), "r": 2.0, "takes": false, "b": Vector4(0.0, 0.5, 0.0, 0.0)}
	k.card(at.z + 6.0)
	k.put(Kit.S.BOX, at + Vector3(0.0, -15.0, 0.0), Vector3(9.0, 1.8, 8.6), Kit.M.PLAIN, o.merged({"quat": q}))
	k.put(Kit.S.BOX, at + out * 9.0 + Vector3(0.0, -29.0, 0.0), Vector3(8.4, 11.0, 1.4), Kit.M.PLAIN, o.merged({"quat": q}))
	k.block(at + Vector3(-1.2, -14.0, -1.2), at + Vector3(1.2, -2.0, 1.2), Kit.M.PLAIN, o)
	k.block(at + Vector3(-8.0, -3.0, -1.2), at + Vector3(8.0, -0.6, 1.2), Kit.M.PLAIN, o)
	k.uncard()

# ── 상황판 ────────────────────────────────────────────────

# 이 구역을 그린 상황판. 가운데의 고리가 통제 데스크이고 양끝의 짧은 줄이 두 문이며, 꺾쇠가 문에서 가운데로 향한다. 유리판은 꺼져 있고 비상 전원으로 글씨와 선만 남아 있다.
# r 은 판의 네모, z 는 벽면, glow 는 남은 선의 밝기, word 는 판에 뜬 글의 열쇠다.
func zone_board(r: Rect2, z: float, cols: int, glow: float, word: String) -> void:
	var c: Vector2 = r.get_center()
	k.card(z + 12.0)
	k.block(Vector3(r.position.x, r.position.y, z), Vector3(r.end.x, r.end.y, z + 9.0), Kit.M.PAINT, iron(0.9, {"r": 1.2}))
	var one: float = (r.size.x - 12.0) / float(cols)
	for i in cols:
		for j in 2:
			var high: float = (r.size.y - 12.0) * 0.5
			var a := Vector2(r.position.x + 6.0 + one * float(i), r.position.y + 6.0 + high * float(j))
			k.block(Vector3(a.x + 1.0, a.y + 1.0, z + 6.0), Vector3(a.x + one - 1.0, a.y + high - 1.0, z + 10.0), Kit.M.PAINT, {"tint": Color(0.012, 0.012, 0.013), "wear": 0.0, "r": 0.5, "takes": true, "b": Vector4(0.0, 0.0, glow, 0.0), "seed": 80 + i})
	var ink: Dictionary = {"tint": PALE, "wear": 0.0, "r": 0.1, "takes": false, "b": Vector4(0.0, 0.0, glow, 0.0)}
	var low: float = r.end.y - r.size.y * 0.30
	k.put(Kit.S.TUBE, Vector3(c.x, low, z + 10.6), Vector3(27.0, 0.7, 27.0), Kit.M.PAINT, ink.merged({"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(3.0, 0.0, 0.0, 0.0)}))
	for s in [-1.0, 1.0]:
		var far: float = r.size.x * 0.5 - 40.0
		for q in [-15.0, 15.0]:      # 문에서 데스크를 지나는 길
			k.block(Vector3(minf(c.x + 40.0 * float(s), c.x + far * float(s)), low + float(q) - 0.9, z + 10.0), Vector3(maxf(c.x + 40.0 * float(s), c.x + far * float(s)), low + float(q) + 0.9, z + 11.0), Kit.M.PAINT, ink.merged({"tint": PALE * 0.55}, true))
		k.block(Vector3(c.x + far * float(s) - 2.4, low - 30.0, z + 10.0), Vector3(c.x + far * float(s) + 2.4, low + 30.0, z + 11.0), Kit.M.PAINT, ink)
		for i in 3:
			var x: float = c.x + (far - 44.0 - 34.0 * float(i)) * float(s)
			for q in [-1.0, 1.0]:
				k.bar(Kit.S.BOX, Vector3(x + 5.0 * float(s), low + 9.0 * float(q), z + 10.6), Vector3(x - 5.0 * float(s), low, z + 10.6), 1.5, 0.6, Kit.M.PAINT, ink.merged({"tint": PALE * [1.0, 0.75, 0.5][i]}, true))
	k.letters(word, Vector3(c.x, r.position.y + r.size.y * 0.33, z + 10.0), r.size.y * 0.24, Kit.F.WALL, PALE, 1.0)
	k.uncard()

# ── 뒷벽에 붙은 것 ───────────────────────────────────────────

# 진압 방패를 세워 둔 거치대. 빈칸이 있어야 급히 꺼내 간 자리로 보인다. gone 은 빈칸의 차례다.
func shield_rack(x: float, foot: float, wall: float, n: int, gone: Array) -> void:
	const ONE: float = 25.0
	var w: float = ONE * float(n) + 8.0
	k.card(wall + 26.0)
	for y in [foot - 58.0, foot - 12.0]:
		k.block(Vector3(x, float(y), wall), Vector3(x + w, float(y) + 5.0, wall + 26.0), Kit.M.PAINT, iron(1.2))
	for q in [x, x + w - 5.0]:
		k.block(Vector3(float(q), foot - 74.0, wall), Vector3(float(q) + 5.0, foot, wall + 27.0), Kit.M.PAINT, iron(1.2))
	for i in n:
		if gone.has(i):
			continue
		var d: RandomNumberGenerator = dice(Vector3(x, foot, float(i)))
		var c: float = x + 4.0 + ONE * (float(i) + 0.5) + d.randf_range(-1.5, 1.5)
		k.put(Kit.S.BOX, Vector3(c, foot - 40.0, wall + 28.0), Vector3(10.4, 28.0, 1.6), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, d.randf_range(-1.6, 1.6)), "tint": STONE * d.randf_range(0.46, 0.62), "wear": 0.4, "r": 3.0, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
		k.block(Vector3(c - 6.0, foot - 59.0, wall + 29.0), Vector3(c + 6.0, foot - 52.0, wall + 30.4), Kit.M.PLAIN, {"tint": Color(0.020, 0.020, 0.021), "takes": false})
	k.uncard()

# 접어서 벽에 기대 둔 바리케이드 틀. 방 가운데에 세운 것과 같은 X 자 버팀이 든 네모 틀이다. 겹쳐 기댄 채 남은 것들이다.
func spare_frames(x: float, foot: float, wall: float, n: int) -> void:
	for i in n:
		var d: RandomNumberGenerator = dice(Vector3(x, foot, float(i) + 0.5))
		var a: float = x + 22.0 * float(i) + d.randf_range(-6.0, 6.0)
		var z: float = wall + 8.0 + 11.0 * float(i)
		var high: float = 76.0
		k.card(z)
		k.block(Vector3(a + 3.0, foot - high + 3.0, z - 4.0), Vector3(a + 87.0, foot - 3.0, z - 3.0), Kit.M.PAINT, iron(0.55))
		for e in [[Vector3(a, foot - high, z), Vector3(a + 90.0, foot - high, z)], [Vector3(a, foot - 3.0, z), Vector3(a + 90.0, foot - 3.0, z)], [Vector3(a + 2.0, foot, z), Vector3(a + 2.0, foot - high, z)], [Vector3(a + 88.0, foot, z), Vector3(a + 88.0, foot - high, z)],
				[Vector3(a + 4.0, foot - 5.0, z), Vector3(a + 86.0, foot - high + 3.0, z)], [Vector3(a + 4.0, foot - high + 3.0, z), Vector3(a + 86.0, foot - 5.0, z)]]:
			k.bar(Kit.S.BOX, e[0], e[1], 2.8, 2.4, Kit.M.PAINT, iron([1.4, 1.8, 2.3][i % 3]))
		k.uncard()

# 벽을 따라 가로로 지나는 네모난 덕트. 양 끝은 벽 속으로 들어간다. grilles 는 숨구멍의 x 다.
func wall_duct(x0: float, x1: float, y0: float, y1: float, wall: float, grilles: Array) -> void:
	k.solid(Vector3(x0, y0, wall), Vector3(x1, y1, wall + 46.0), Kit.M.GALV, {"tint": STONE * 0.42, "wear": 0.2, "r": 1.0, "b": Vector4(-0.4, 1.0, 0.0, 0.0)}, {"sides": "b"})
	k.card(wall + 47.0)
	var d: RandomNumberGenerator = dice(Vector3(x0, y0, wall))
	var x: float = x0 + 70.0
	while x < x1 - 30.0:      # 토막을 잇는 테
		k.block(Vector3(x - 2.0, y0 - 2.0, wall + 20.0), Vector3(x + 2.0, y1 + 2.0, wall + 48.0), Kit.M.PAINT, iron(1.0))
		x += d.randf_range(170.0, 250.0)
	for g in grilles:
		k.block(Vector3(float(g) - 30.0, y0 + 8.0, wall + 44.0), Vector3(float(g) + 30.0, y1 - 8.0, wall + 47.4), Kit.M.PLAIN, HOLE)
		for i in 5:
			k.block(Vector3(float(g) - 30.0, y0 + 10.0 + 6.4 * float(i), wall + 46.0), Vector3(float(g) + 30.0, y0 + 12.4 + 6.4 * float(i), wall + 49.0), Kit.M.PAINT, iron(1.1))
	k.uncard()

# 꺼진 천장 등. 봉 하나로 매달린 넓은 갓이다. y 는 갓의 아래 끝, up 은 봉이 닿는 높이다.
func dead_bay(x: float, y: float, z: float, up: float, r: float = 21.0) -> void:
	k.card(z + r * 0.5)
	k.block(Vector3(x - 1.4, up, z - 1.4), Vector3(x + 1.4, y - 24.0, z + 1.4), Kit.M.PAINT, iron(1.0))
	k.put(Kit.S.CYL, Vector3(x, y - 20.0, z), Vector3(6.0, 7.0, 6.0), Kit.M.PAINT, iron(1.2))
	k.put(Kit.S.CONE, Vector3(x, y - 8.0, z), Vector3(r, 8.0, r), Kit.M.PAINT, iron(1.2, {"a": Vector4(0.34, 0.0, 0.0, 0.0)}))
	k.uncard()

# 회랑에 난 문. 안쪽은 불이 꺼져 있다.
func far_door(x: float, foot: float, wall: float) -> void:
	k.card(wall + 4.0)
	k.block(Vector3(x - 23.0, foot - 79.0, wall), Vector3(x + 23.0, foot, wall + 5.0), Kit.M.PAINT, iron(1.3))
	k.block(Vector3(x - 18.0, foot - 74.0, wall + 3.0), Vector3(x + 18.0, foot, wall + 6.0), Kit.M.PAINT, iron(0.7))
	k.block(Vector3(x - 8.0, foot - 62.0, wall + 5.0), Vector3(x + 8.0, foot - 40.0, wall + 6.6), Kit.M.PLAIN, HOLE)
	k.uncard()

# ── 바닥 밑의 배선 도랑 ─────────────────────────────────────────

# 바닥판 밑으로 데스크의 배선이 지나는 도랑. 굵은 다발이 양끝에서 와서 가운데의 구멍으로 올라간다. y 는 바닥판의 윗면, up 은 올라가는 자리의 x 다.
func cable_pit(x0: float, x1: float, y: float, edge: float, up: float) -> void:
	const SLAB: float = 44.0
	const LOW: float = 176.0
	_open(Vector3(x0, y + 9.0, -60.0), Vector3(x1, y + SLAB, edge - 1.0), {"sides": ""})
	k.block(Vector3(x0, y + 9.0, -60.0), Vector3(x1, y + SLAB, edge - 1.0), Kit.M.CONCRETE, {"tint": STONE * 0.40, "b": Vector4(312.0, 400.0, 0.7, 0.7), "wear": 0.8, "r": 1.4, "seed": 45})
	_shut()
	k.block(Vector3(x0, y + SLAB - 6.0, -70.0), Vector3(x1, y + LOW + 8.0, -64.0), Kit.M.CONCRETE, {"tint": STONE * 0.24, "b": Vector4(312.0, 132.0, 0.8, 0.8), "seed": 46})
	k.solid(Vector3(x0, y + LOW, -66.0), Vector3(x1, y + 420.0, edge - 4.0), Kit.M.CONCRETE, {"tint": STONE * 0.17, "b": Vector4(236.0, 128.0, 0.8, 0.8), "seed": 47}, {"sides": "t", "lip": false})
	var d: RandomNumberGenerator = dice(Vector3(x0, y, x1))
	var hangs: Array = []
	var x: float = x0 + 90.0
	while x < x1:
		if absf(x - up) > 90.0:
			hangs.append(x)
		x += d.randf_range(196.0, 330.0)
	for i in 3:      # 층마다 다발 하나. 위층일수록 데스크에 먼저 올라간다
		var low: float = y + 78.0 + 30.0 * float(i)
		var z: float = -34.0 - 7.0 * float(i)
		k.card(z)
		for q in 3:
			var r: float = [4.2, 3.4, 2.8][q]
			var h: float = low - float(q) * 7.4
			var in_: float = 16.0 + 13.0 * float(i) + 4.0 * float(q)
			var tone: Dictionary = {"mat": Kit.M.RUBBER, "tint": Color(0.062, 0.062, 0.063) * [1.0, 1.5, 0.8][(q + i) % 3], "bend": 22.0}
			for s in [-1.0, 1.0]:
				run([Vector3(x0 if float(s) < 0.0 else x1, h, z + float(q)), Vector3(up + in_ * float(s), h, z + float(q)), Vector3(up + in_ * float(s), y + SLAB - 4.0, z + float(q))], r, tone)
		for e in hangs:
			k.block(Vector3(float(e) - 2.0, low + 4.4, -66.0), Vector3(float(e) + 2.0, low + 8.4, z + 8.0), Kit.M.PAINT, iron(1.3))
		k.uncard()
	k.card(-52.0)
	for e in hangs:
		k.block(Vector3(float(e) - 3.4, y + SLAB - 4.0, -64.0), Vector3(float(e) + 3.4, y + LOW + 2.0, -56.0), Kit.M.PAINT, iron(1.1))
	k.uncard()
	k.solid(Vector3(up - 66.0, y + SLAB - 5.0, -60.0), Vector3(up + 66.0, y + SLAB + 9.0, -12.0), Kit.M.PAINT, iron(1.4), {"sides": "lrb"})      # 다발이 올라가는 구멍의 테
