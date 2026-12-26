extends "res://tools/bake/Carve.gd"

# 천장의 레일에 매달려 오르내리는 화물 추. 추의 몸, 고리, 쇠줄, 감개가 든 대차, 레일을 한 조각씩 찍는다. Devices.gd 의 weight 가 부른다.
# 게임에서는 scripts/cut/CutLoad.gd 가 이것을 늘어놓는다. 최종 보스전의 추(tools/bake/parts/Loom.gd 의 weight)와 같은 물건이라 노란 칠과 빗금을 그대로 따르되,
# 요원이 올라타는 디딤판이기도 하므로 더 넓고, 누가 쥐고 있는지 보이는 등이 앞과 밑에 있다. 등은 흰빛으로 찍고 게임이 물들인다.
# 추는 화면의 위에서 아래까지 오르내려 윗면도 밑면도 보이므로 상자의 면을 한 장씩 찍는다. 등을 볼 일이 없어 뒷면은 찍지 않는다.

const BODY := Vector3(104.0, 56.0, 44.0)
const SAFETY := Color(0.470, 0.330, 0.040)          # 움직이는 것에 칠한 안전 노랑
const INK := Color(0.018, 0.018, 0.019)
const BARE := Color(0.200, 0.198, 0.194)            # 바닥을 찍어 닳은 쇠
const LAMP_Y: float = -7.0                          # 앞면의 등이 놓인 높이(추의 가운데에서)

# ── 추 ─────────────────────────────────────────────────────

func body(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var h: Vector3 = BODY * 0.5
	_iron(Vector3(-h.x + 1.0, -h.y + 0.4, -h.z + 1.0), Vector3(h.x - 1.0, h.y - 5.0, h.z - 2.0), IRON * 1.18, 0.34, 2.4, {"takes": true, "seed": 101})
	# 바닥에 닿는 쇠 신발
	_iron(Vector3(-h.x, h.y - 8.0, -h.z), Vector3(h.x, h.y, h.z), BARE, 0.20, 1.4, {"takes": true, "seed": 102})
	# 밟는 모서리의 노란 테
	for z in [-1.0, 1.0]:
		_iron(Vector3(-h.x, -h.y - 0.2, h.z * z - 6.0 * maxf(z, 0.0)), Vector3(h.x, -h.y + 4.4, h.z * z + 6.0 * maxf(-z, 0.0)), SAFETY, 0.34, 0.9, {"b": Vector4(0.6, 0.0, 0.1, 0.0), "takes": true, "seed": 103})
	for x in [-1.0, 1.0]:
		_iron(Vector3(h.x * x - 5.0 * maxf(x, 0.0), -h.y - 0.2, -h.z), Vector3(h.x * x + 5.0 * maxf(-x, 0.0), -h.y + 4.4, h.z), SAFETY, 0.34, 0.9, {"b": Vector4(0.6, 0.0, 0.1, 0.0), "takes": true, "seed": 104})
	_ribs(h)
	_front(h)
	_side(h)
	match side:
		"top":
			_deck(h)
		"base":
			_sole(h)

# 앞면과 옆면을 두른 쇠틀
func _ribs(h: Vector3) -> void:
	for z in [-1.0, 1.0]:
		var a: float = h.z * z - 2.6 * maxf(z, 0.0)
		var b: float = h.z * z + 2.6 * maxf(-z, 0.0)
		for x in [-1.0, 1.0]:
			_iron(Vector3(h.x * x - 9.0 * maxf(x, 0.0), -h.y + 5.0, a), Vector3(h.x * x + 9.0 * maxf(-x, 0.0), h.y - 8.4, b), IRON * 1.5, 0.30, 1.0, {"takes": true, "seed": 105})
		_iron(Vector3(-h.x + 9.0, h.y - 11.6, a), Vector3(h.x - 9.0, h.y - 8.4, b), IRON * 1.5, 0.30, 0.8)
	for x in [-1.0, 1.0]:
		var a: float = h.x * x - 2.2 * maxf(x, 0.0)
		var b: float = h.x * x + 2.2 * maxf(-x, 0.0)
		_iron(Vector3(a, -h.y + 5.0, -h.z + 1.0), Vector3(b, -h.y + 10.0, h.z - 1.0), IRON * 1.5, 0.30, 0.8)
		_iron(Vector3(a, h.y - 13.0, -h.z + 1.0), Vector3(b, h.y - 8.4, h.z - 1.0), IRON * 1.5, 0.30, 0.8)

func _front(h: Vector3) -> void:
	var z: float = h.z - 2.0
	# 등이 든 창. 두꺼운 검은 테가 유리를 물고 있다
	_put(RBOX, Vector3(0.0, LAMP_Y, z + 0.4), Vector3(29.0, 8.4, 1.2), Kit.M.PAINT, {"tint": DARK, "wear": 0.12, "r": 2.4, "b": Vector4(0.3, 0.0, 0.0, 0.0), "seed": 106})
	_glow(RBOX, Vector3(0.0, LAMP_Y, z + 1.3), Vector3(24.0, 4.2, 0.5), 0.85, {"r": 1.6})
	_glow(RBOX, Vector3(0.0, LAMP_Y, z + 1.5), Vector3(20.0, 1.9, 0.5), 1.9, {"r": 0.6})
	for x in [-14.0, 0.0, 14.0]:
		k.ball_light(_to(Vector3(float(x), LAMP_Y, z + 6.0)), 0.9, Color.WHITE, 60.0)
	for x in [-1.0, 1.0]:
		for y in [-14.0, 0.0]:
			_peg(Vector3(33.0 * x, LAMP_Y + 7.0 + float(y), z + 0.6), 1.7, 0.9)
		for y in [-17.0, 10.0]:
			_peg(Vector3((h.x - 4.6) * x, float(y), h.z - 0.5), 1.9, 0.8)
		_peg(Vector3(33.0 * x, 13.6, z + 0.6), 1.7, 0.9)
	# 아래쪽의 빗금
	_iron(Vector3(-h.x + 1.0, h.y - 18.6, z), Vector3(h.x - 1.0, h.y - 11.4, z + 1.8), SAFETY * 0.8, 0.30, 0.5, {"b": Vector4(0.7, 0.0, 0.05, 0.0), "takes": true, "seed": 107})
	if turn.is_equal_approx(Basis.IDENTITY):
		k.mark(Kit.K.HAZARD, _to(Vector3(0.0, h.y - 15.0, z + 1.8)), Vector2(h.x - 1.0, 3.6), Kit.F.WALL, INK, 1.0, Vector4(11.0, 1.0, 0.0, 0.0))
		k.mark(SCRAPE, _to(Vector3(-30.0, h.y - 4.0, h.z)), Vector2(14.0, 3.0), Kit.F.WALL, Color.WHITE, 0.5, Vector4(1.6, 0.0, 0.0, 0.0), 8.0)
		k.mark(SCRAPE, _to(Vector3(24.0, h.y - 5.0, h.z)), Vector2(18.0, 3.0), Kit.F.WALL, Color.WHITE, 0.5, Vector4(1.8, 0.0, 0.0, 0.0), -5.0)
		k.mark(DENT, _to(Vector3(40.0, -9.0, z)), Vector2(10.0, 9.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4(1.8, 0.4, 0.0, 0.0))

func _side(h: Vector3) -> void:
	for s in [-1.0, 1.0]:
		var x: float = (h.x - 0.8) * s
		# 옆구리의 등. 앞과 이어진 한 줄로 읽힌다
		_iron(Vector3(x - 0.6, LAMP_Y - 6.0, -12.0), Vector3(x + 0.6, LAMP_Y + 6.0, 12.0), DARK, 0.12, 0.6)
		_glow(RBOX, Vector3(x + 0.3 * s, LAMP_Y, 0.0), Vector3(0.5, 2.6, 9.0), 1.1, {"r": 0.4})
		for z in [-17.0, 17.0]:
			for y in [-19.0, 17.6]:
				_put(Kit.S.CYL, Vector3(x + 0.1 * s, float(y), float(z)), Vector3(1.6, 0.9, 1.6), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.9, "wear": 0.3, "r": 0.3}, Vector3(0.0, 0.0, 90.0))

# 딛는 윗면. 미끄럼을 막는 골과, 신발에 닦여 밝아진 가운데
func _deck(h: Vector3) -> void:
	_iron(Vector3(-h.x + 5.0, -h.y + 0.6, -h.z + 6.0), Vector3(h.x - 5.0, -h.y + 2.4, h.z - 6.0), IRON * 1.05, 0.30, 0.4, {"takes": true, "seed": 108})
	for i in 19:
		var x: float = -45.0 + 5.0 * float(i)
		if absf(x) < 11.0:
			continue
		_iron(Vector3(x - 0.8, -h.y - 0.2, -h.z + 8.0), Vector3(x + 0.8, -h.y + 1.0, h.z - 8.0), IRON * 1.7, 0.34, 0.4)
	_iron(Vector3(-9.0, -h.y - 0.4, -11.0), Vector3(9.0, -h.y + 1.0, 11.0), IRON * 1.4, 0.26, 0.8)
	for x in [-6.6, 6.6]:
		for z in [-8.4, 8.4]:
			_put(Kit.S.CYL, Vector3(float(x), -h.y - 0.6, float(z)), Vector3(1.5, 0.8, 1.5), Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.3, "r": 0.3})

# 밑면. 떨어질 자리를 내려다보는 등이 테두리를 따라 있다. 밑에 선 사람은 이것부터 본다
func _sole(h: Vector3) -> void:
	_black(Vector3(-h.x + 9.0, h.y - 2.0, -h.z + 8.0), Vector3(h.x - 9.0, h.y + 0.1, h.z - 8.0))
	_iron(Vector3(-h.x + 13.0, h.y - 2.0, -h.z + 12.0), Vector3(h.x - 13.0, h.y + 0.3, h.z - 12.0), BARE * 0.7, 0.24, 1.0, {"takes": true, "seed": 109})
	for z in [-1.0, 1.0]:
		_glow(RBOX, Vector3(0.0, h.y + 0.4, (h.z - 10.0) * z), Vector3(h.x - 13.0, 0.5, 1.4), 1.5, {"r": 0.4})
	for x in [-1.0, 1.0]:
		_glow(RBOX, Vector3((h.x - 11.0) * x, h.y + 0.4, 0.0), Vector3(1.4, 0.5, h.z - 11.0), 1.5, {"r": 0.4})
	k.mark(SCRAPE, _to(Vector3(-14.0, h.y + 0.3, 2.0)), Vector2(20.0, 5.0), Kit.F.WALL, Color.WHITE, 0.3, Vector4(1.6, 0.0, 0.0, 0.0), 12.0)
	k.mark(SCRAPE, _to(Vector3(18.0, h.y + 0.3, -3.0)), Vector2(16.0, 4.0), Kit.F.WALL, Color.WHITE, 0.3, Vector4(1.6, 0.0, 0.0, 0.0), -9.0)

# ── 매다는 것 ──────────────────────────────────────────────

# 추의 윗면에 박힌 고리와 쇠줄을 문 소켓. 원점은 추 윗면의 가운데이고, 쇠줄은 26 위에서 시작한다
func hook(at: Vector3) -> void:
	org = at
	for s in [-1.0, 1.0]:
		_iron(Vector3(5.6 * s - 1.6, -13.0, -4.0), Vector3(5.6 * s + 1.6, 0.6, 4.0), IRON * 1.4, 0.26, 0.9)
	_roll(Vector3(0.0, -9.6, 0.0), 2.3, 8.6, Kit.M.STEEL, {"tint": BARE * 1.3})
	for s in [-1.0, 1.0]:
		_roll(Vector3(8.4 * s, -9.6, 0.0), 3.4, 1.0, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.9, "wear": 0.3})
	_put(Kit.S.CYL, Vector3(0.0, -14.4, 0.0), Vector3(4.2, 6.2, 4.2), Kit.M.PAINT, {"tint": IRON * 1.1, "wear": 0.26, "r": 1.0, "takes": true, "seed": 111})
	_put(Kit.S.CYL, Vector3(0.0, -23.4, 0.0), Vector3(3.2, 4.0, 3.2), Kit.M.PAINT, {"tint": IRON * 1.4, "wear": 0.26, "r": 1.2})
	_put(Kit.S.CYL, Vector3(0.0, -29.4, 0.0), Vector3(2.1, 4.0, 2.1), Kit.M.ROPE, {"tint": Color(0.20, 0.20, 0.21), "r": 0.1})

func rope(y0: float, y1: float) -> void:
	k.bar(Kit.S.CYL, Vector3(0.0, y0, 0.0), Vector3(0.0, y1, 0.0), 2.1, 2.1, Kit.M.ROPE, {"tint": Color(0.20, 0.20, 0.21), "r": 0.1})

# 대차. 원점은 레일 밑면의 가운데다. 바퀴 넷이 레일의 아래 날개를 물고, 그 밑에 쇠줄을 감은 통이 있다
func cart(at: Vector3) -> void:
	org = at
	for s in [-1.0, 1.0]:
		_iron(Vector3(34.0 * s - 9.0, -13.0, 11.0), Vector3(34.0 * s + 9.0, 7.0, 14.0), IRON * 1.2, 0.28, 1.6, {"takes": true, "seed": 121})
		_peg(Vector3(34.0 * s, -6.6, 14.8), 5.6, 1.4, Kit.M.PAINT, {"tint": IRON * 1.7, "wear": 0.32, "r": 0.8})
		_peg(Vector3(34.0 * s, -6.6, 16.6), 2.0, 0.8, Kit.M.STEEL, {"tint": BARE * 1.4})
		_iron(Vector3(43.0 * s, -3.0, 2.0), Vector3(46.0 * s, 6.0, 14.0), Color(0.040, 0.038, 0.036), 0.10, 1.0)
		# 통을 문 두 벽판
		_iron(Vector3(17.5 * s - 1.8, 3.0, -12.0), Vector3(17.5 * s + 1.8, 31.0, 13.0), IRON * 1.3, 0.28, 1.4, {"takes": true, "seed": 122})
	_iron(Vector3(-41.0, 3.0, -13.0), Vector3(41.0, 9.0, 13.0), SAFETY * 0.86, 0.32, 1.2, {"b": Vector4(0.6, 0.0, 0.1, 0.0), "takes": true, "seed": 123})
	# 통과 감긴 쇠줄
	_roll(Vector3(0.0, 20.0, 0.0), 9.4, 15.6, Kit.M.PAINT, {"tint": IRON * 0.9, "wear": 0.24})
	for i in 11:
		_roll(Vector3(-13.0 + 2.6 * float(i), 20.0, 0.0), 10.6, 1.0, Kit.M.STEEL, {"tint": Color(0.17, 0.17, 0.175), "r": 0.5})
	# 모터와 감속기, 그리고 누가 쥐고 있는지 보이는 등
	_roll(Vector3(29.0, 20.0, 1.0), 8.2, 9.0, Kit.M.PAINT, {"tint": IRON * 1.45, "wear": 0.26, "r": 1.6})
	for i in 4:
		_roll(Vector3(24.0 + 3.6 * float(i), 20.0, 1.0), 9.0, 0.6, Kit.M.PAINT, {"tint": IRON * 1.1, "wear": 0.3})
	_iron(Vector3(-39.0, 11.0, -6.0), Vector3(-20.0, 29.0, 8.0), IRON * 1.3, 0.24, 1.4, {"takes": true, "seed": 124})
	_iron(Vector3(-36.0, 16.0, 7.4), Vector3(-23.0, 24.0, 9.0), DARK, 0.12, 0.8)
	_glow(RBOX, Vector3(-29.5, 20.0, 9.4), Vector3(4.8, 2.2, 0.6), 1.6, {"r": 0.6})
	k.ball_light(_to(Vector3(-29.5, 20.0, 12.0)), 0.7, Color.WHITE, 22.0)

# 레일. 원점은 레일의 가운데 높이이고 가로로 128 마다 무늬가 되풀이된다
func rail(at: Vector3) -> void:
	org = at
	const FAR: float = 384.0
	_iron(Vector3(-FAR, -9.0, -9.0), Vector3(FAR, -6.4, 9.0), IRON * 0.9, 0.24, 0.6)
	_iron(Vector3(-FAR, -7.0, -1.8), Vector3(FAR, 6.6, 1.8), IRON * 0.62, 0.18, 0.4)
	_iron(Vector3(-FAR, 6.0, -11.0), Vector3(FAR, 9.0, 11.0), IRON * 1.0, 0.30, 0.8, {"takes": true, "seed": 131})
	_put(Kit.S.BOX, Vector3(0.0, 5.9, 6.4), Vector3(FAR, 0.35, 3.0), Kit.M.STEEL, {"tint": Color(0.34, 0.34, 0.35), "wear": 0.2, "r": 0.1})
	for i in range(-3, 4):
		var x: float = 128.0 * float(i)
		for dx in [0.0, 64.0]:
			_iron(Vector3(x + float(dx) - 1.2, -6.6, -7.6), Vector3(x + float(dx) + 1.2, 6.2, 7.6), IRON * 0.8, 0.24, 0.4)
		_iron(Vector3(x + 22.0, -4.4, 1.4), Vector3(x + 42.0, 4.0, 3.0), IRON * 1.0, 0.26, 0.5)
		for e in [27.0, 37.0]:
			_peg(Vector3(x + float(e), -0.2, 3.4), 1.3, 0.7)

# 레일의 끝을 막은 받침
func stop(at: Vector3) -> void:
	org = at
	_iron(Vector3(-3.0, -12.0, -12.0), Vector3(3.0, 15.0, 12.0), IRON * 1.2, 0.28, 0.9, {"takes": true, "seed": 132})
	_iron(Vector3(-4.6, 9.0, -5.0), Vector3(4.6, 14.0, 13.0), Color(0.040, 0.038, 0.036), 0.10, 1.4)
	_peg(Vector3(0.0, -3.0, 12.4), 1.6, 0.8)

# 레일을 천장에 매단 봉의 아래 끝. 원점은 레일의 윗면이다
func shackle(at: Vector3) -> void:
	org = at
	_iron(Vector3(-10.0, -3.0, -8.0), Vector3(10.0, 0.6, 8.0), IRON * 1.1, 0.26, 0.8)
	for s in [-1.0, 1.0]:
		_peg(Vector3(7.0 * s, -1.2, 8.2), 1.3, 0.7)
	_put(Kit.S.CYL, Vector3(0.0, -8.0, 0.0), Vector3(3.4, 5.4, 3.4), Kit.M.PAINT, {"tint": IRON * 1.2, "wear": 0.26, "r": 0.8})
	k.put(Kit.S.CYL, at + Vector3(0.0, -112.0, 0.0), Vector3(2.0, 100.0, 2.0), Kit.M.PAINT, {"tint": IRON * 0.9, "wear": 0.2, "r": 0.2})

func rod(y0: float, y1: float) -> void:
	k.put(Kit.S.CYL, Vector3(0.0, (y0 + y1) * 0.5, 0.0), Vector3(2.0, (y1 - y0) * 0.5, 2.0), Kit.M.PAINT, {"tint": IRON * 0.9, "wear": 0.2, "r": 0.2})

# ── 찍을 조각의 목록 ─────────────────────────────────────────

static func rows() -> Array:
	var out: Array = []
	var lit: Dictionary = {"own": true, "peak": 1.9}
	var up: Dictionary = {"eye": HERE.y + 330.0}      # 천장에 있는 것이라 밑에서 올려다본다
	out.append(face("weight", "load_front", "body", ["front", HERE], BODY.x, BODY.y, lit))
	out.append(face("weight", "load_left", "body", ["left", HERE], BODY.z, BODY.y, lit))
	out.append(face("weight", "load_right", "body", ["right", HERE], BODY.z, BODY.y, lit))
	out.append(face("weight", "load_top", "body", ["top", HERE], BODY.x, BODY.z))
	out.append(face("weight", "load_base", "body", ["base", HERE], BODY.x, BODY.z, lit))
	out.append(part("weight", "load_hook", "hook", [HERE], Rect2(-12.0, -31.0, 24.0, 33.0)))
	out.append(part("weight", "load_rope", "rope", [HERE.y - 200.0, HERE.y + 260.0], Rect2(-4.0, 0.0, 8.0, 48.0)))
	out.append(part("weight", "load_cart", "cart", [HERE], Rect2(-49.0, -16.0, 98.0, 50.0), lit.merged(up)))
	out.append(part("weight", "load_rail", "rail", [HERE], Rect2(0.0, -13.0, 128.0, 26.0), up.merged({"dots": 2.0})))
	out.append(part("weight", "load_stop", "stop", [HERE], Rect2(-7.0, -15.0, 14.0, 32.0), up))
	out.append(part("weight", "load_shackle", "shackle", [HERE], Rect2(-13.0, -20.0, 26.0, 22.0), up))
	out.append(part("weight", "load_rod", "rod", [HERE.y - 200.0, HERE.y + 200.0], Rect2(-4.0, 0.0, 8.0, 32.0)))
	return out
