extends "res://tools/bake/Carve.gd"

# 재머. VEIL 의 신호를 막는 기계다. 위에서 가로로 긴 안테나가 돌며 전파를 뿌리고, 그 전파가 닿는 데서는 VEIL 이 아무 장치도 쓰지 못한다.
# Devices.gd 의 jam 이 불러 한 조각씩 찍는다. 게임에서는 scripts/gfx/actors/JammerRig.gd 가 조각을 입체로 세우고 안테나를 돌린다.
#
# 예전 재머는 앞에서만 본 그림이었다. 가운데에 과녁 같은 원이 있고 왼쪽과 오른쪽이 똑같아서, 옆모습과 윗면이 보이는 다른 장치들 사이에서
# 혼자 종이에 그린 것처럼 보였다(2026-12-28 지적). 그래서 몸과 안테나를 배전함처럼 여섯 면을 가진 상자로 짓는다.
# 앞면에도 둥근 것을 두지 않고, 전파의 세기를 나타내는 막대 넷을 둔다. 신호를 다루는 기계라는 것이 그것으로 읽힌다.
#
# 색에는 뜻이 있다. 부술 수 있는 것이라는 표시로 위 가장자리와 안테나의 양 끝을 주황으로 칠했다(배전함과 같다). 빛나는 자리는 흰빛으로 찍고
# 게임이 옛 VEIL 의 보라로 물들인다.

const CASE := Vector3(36.0, 34.0, 28.0)              # 몸. 아래 4px 는 받침 레일이다
const BAR := Vector3(56.0, 12.0, 8.0)                # 도는 안테나
const FEET: float = 4.0

const SKIN := Color(0.212, 0.204, 0.246)             # 몸의 칠. 조금 보랏빛이 도는 짙은 회색
const BREAK := Color(0.74, 0.190, 0.012)             # 부서지는 것의 주황
const SHEATH := Color(0.050, 0.052, 0.060)

# ── 몸 ─────────────────────────────────────────────────────

func box(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var h: Vector3 = CASE * 0.5
	var low: float = h.y - FEET
	_put(RBOX, Vector3(0.0, -FEET * 0.5, 0.0), Vector3(h.x - 0.4, h.y - FEET * 0.5, h.z - 0.4), Kit.M.PAINT, {"tint": SKIN, "wear": 0.26, "r": 1.6, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 11})
	# 바닥에 닿는 레일 둘
	for z in [-h.z + 4.0, h.z - 4.0]:
		_iron(Vector3(-h.x, low + 0.6, float(z) - 2.6), Vector3(h.x, h.y, float(z) + 2.6), IRON * 0.8, 0.30, 0.8)
	# 위 가장자리를 한 바퀴 두른 주황 띠
	for z in [-1.0, 1.0]:
		_iron(Vector3(-h.x, -h.y - 0.4, h.z * z - 0.5 - 0.5 * z), Vector3(h.x, -h.y + 3.2, h.z * z + 0.5 - 0.5 * z), BREAK, 0.32, 0.6, {"b": Vector4(0.6, 0.0, 0.20, 0.0), "takes": true, "seed": 21})
	for x in [-1.0, 1.0]:
		_iron(Vector3(h.x * x - 0.5 - 0.5 * x, -h.y - 0.4, -h.z), Vector3(h.x * x + 0.5 - 0.5 * x, -h.y + 3.2, h.z), BREAK, 0.32, 0.6, {"b": Vector4(0.6, 0.0, 0.20, 0.0), "takes": true, "seed": 23})
	_front(h, low)
	_sides(h, low)
	_back(h)
	_lid(h)

# 앞면. 왼쪽에 신호 세기 막대, 오른쪽에 열을 빼는 틈이 있다
func _front(h: Vector3, low: float) -> void:
	var z: float = h.z
	_iron(Vector3(-h.x + 2.4, -h.y + 5.0, z - 1.0), Vector3(h.x - 2.4, low - 2.0, z + 0.3), SKIN * 1.10, 0.24, 0.8, {"seed": 31, "takes": true})
	# 막대가 든 창. 검은 틀이 깊은 자리에 유리를 물고 있다
	_put(RBOX, Vector3(-7.4, -2.6, z + 0.4), Vector3(7.6, 8.4, 0.9), Kit.M.PAINT, {"tint": DARK, "wear": 0.14, "r": 1.0, "b": Vector4(0.3, 0.0, 0.0, 0.0), "seed": 33})
	for i in 4:
		var tall: float = 2.0 + 1.55 * float(i)
		var x: float = -12.3 + 3.3 * float(i)
		_glow(RBOX, Vector3(x, 4.0 - tall, z + 1.1), Vector3(1.15, tall, 0.5), 0.9, {"r": 0.3})
		_glow(RBOX, Vector3(x, 4.0 - tall, z + 1.4), Vector3(0.55, tall - 0.7, 0.4), 1.9, {"r": 0.2})
		k.ball_light(_to(Vector3(x, 4.0 - tall, z + 3.6)), 0.6, Color.WHITE, 26.0)
	# 틈과 그 위를 덮은 비늘
	for i in 6:
		var y: float = -9.4 + 3.1 * float(i)
		_black(Vector3(3.0, y, z), Vector3(14.6, y + 1.7, z + 0.6))
		_iron(Vector3(2.8, y - 0.9, z + 0.2), Vector3(14.8, y + 0.3, z + 1.3), SKIN * 1.3, 0.28, 0.4)
	# 아래의 손잡이와 볼트
	_rod(Vector3(-11.0, low - 3.6, z + 1.6), Vector3(-3.0, low - 3.6, z + 1.6), 0.8, Parts.STEEL_L * 0.9)
	for x in [-11.0, -3.0]:
		_rod(Vector3(float(x), low - 3.6, z), Vector3(float(x), low - 3.6, z + 1.6), 0.8, Parts.STEEL_L * 0.9)
	for x in [-1.0, 1.0]:
		for y in [-h.y + 7.0, low - 4.0]:
			_peg(Vector3((h.x - 4.2) * x, float(y), z + 0.5), 0.9, 0.5)

# 양옆. 열을 식히는 세로 날개가 줄지어 있다
func _sides(h: Vector3, low: float) -> void:
	for s in [-1.0, 1.0]:
		_black(Vector3(h.x * s - 0.5, -h.y + 6.0, -h.z + 4.0), Vector3(h.x * s + 0.2, low - 4.0, h.z - 4.0))
		for i in 6:
			var z: float = -h.z + 5.6 + 3.36 * float(i)
			_iron(Vector3(h.x * s - 0.6, -h.y + 6.0, z - 0.75), Vector3(h.x * s + 0.8, low - 4.0, z + 0.75), SKIN * 1.28, 0.30, 0.5, {"seed": 41 + i})
		for y in [-h.y + 6.0, low - 4.0]:
			_iron(Vector3(h.x * s - 0.5, float(y) - 0.9, -h.z + 3.0), Vector3(h.x * s + 0.9, float(y) + 0.9, h.z - 3.0), IRON * 1.2, 0.28, 0.4)

# 뒷면. 안테나가 부러져 몸이 넘어질 때만 보인다
func _back(h: Vector3) -> void:
	_iron(Vector3(-h.x + 3.0, -h.y + 6.0, -h.z - 0.4), Vector3(h.x - 3.0, 4.0, -h.z + 0.6), SKIN * 0.8, 0.26, 0.6, {"seed": 51})
	for x in [-8.0, 8.0]:
		_peg(Vector3(float(x), 9.0, -h.z - 0.6), 2.6, 0.8, Kit.M.PAINT, {"tint": IRON * 1.2})

# 윗면. 안테나가 앉은 회전대와 채찍 안테나의 밑동 셋
func _lid(h: Vector3) -> void:
	var y: float = -h.y
	_iron(Vector3(-h.x + 2.0, y - 0.3, -h.z + 2.0), Vector3(h.x - 2.0, y + 0.8, h.z - 2.0), SKIN * 1.05, 0.26, 0.6, {"seed": 61, "takes": true})
	_put(Kit.S.CYL, Vector3(0.0, y - 0.8, 0.0), Vector3(9.4, 0.8, 9.4), Kit.M.PAINT, {"tint": IRON * 1.1, "wear": 0.28, "r": 0.4})
	_put(Kit.S.CYL, Vector3(0.0, y - 1.4, 0.0), Vector3(7.0, 0.8, 7.0), Kit.M.STEEL, {"tint": Color(0.36, 0.365, 0.375), "r": 0.3})
	for i in 8:
		var a: float = TAU * (float(i) + 0.5) / 8.0
		_put(Kit.S.CYL, Vector3(cos(a) * 8.2, y - 1.8, sin(a) * 8.2), Vector3(0.6, 0.4, 0.6), Kit.M.STEEL, {"tint": Parts.STEEL_L})
	for e in [[-14.0, -9.6], [14.0, -9.6], [-14.2, 8.8]]:
		_put(Kit.S.CYL, Vector3(float(e[0]), y - 0.8, float(e[1])), Vector3(2.4, 1.0, 2.4), Kit.M.PAINT, {"tint": IRON * 1.4, "wear": 0.28, "r": 0.3})

# ── 도는 안테나 ─────────────────────────────────────────────

# 납작하고 긴 레이더 안테나. 앞면에 전파를 내는 칸 여덟이 빛나고 뒷면에는 살과 구동부가 있다. 돌 때마다 빛나는 면이 지나간다.
func bar(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var h: Vector3 = BAR * 0.5
	_put(RBOX, Vector3(0.0, 0.0, 0.0), Vector3(h.x - 0.3, h.y - 0.3, h.z - 0.6), Kit.M.PAINT, {"tint": SKIN * 1.06, "wear": 0.26, "r": 2.0, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 71})
	for s in [-1.0, 1.0]:
		_put(RBOX, Vector3((h.x - 2.3) * s, 0.0, 0.0), Vector3(2.4, h.y - 0.1, h.z - 0.4), Kit.M.PAINT, {"tint": BREAK, "wear": 0.32, "r": 1.6, "b": Vector4(0.6, 0.0, 0.20, 0.0), "takes": true, "seed": 73})
	# 앞면의 긴 창
	_put(RBOX, Vector3(0.0, 0.0, h.z - 0.5), Vector3(h.x - 6.4, 3.9, 0.7), Kit.M.PAINT, {"tint": DARK, "wear": 0.12, "r": 0.9, "b": Vector4(0.3, 0.0, 0.0, 0.0), "seed": 75})
	for i in 8:
		var x: float = -17.5 + 5.0 * float(i)
		_glow(RBOX, Vector3(x, 0.0, h.z + 0.1), Vector3(1.9, 2.6, 0.4), 0.9, {"r": 0.4})
		_glow(RBOX, Vector3(x, 0.0, h.z + 0.3), Vector3(1.1, 1.7, 0.4), 1.9, {"r": 0.3})
	for x in [-14.0, -4.0, 6.0, 15.0]:
		k.ball_light(_to(Vector3(float(x), 0.0, h.z + 3.0)), 0.8, Color.WHITE, 30.0)
	# 뒷면의 살과 구동부
	for i in 7:
		var x: float = -21.0 + 7.0 * float(i)
		_iron(Vector3(x - 0.8, -h.y + 1.0, -h.z - 0.2), Vector3(x + 0.8, h.y - 1.0, -h.z + 1.0), SKIN * 1.35, 0.30, 0.4, {"seed": 81 + i})
	_put(RBOX, Vector3(0.0, 0.0, -h.z + 0.2), Vector3(7.0, 4.0, 1.0), Kit.M.PAINT, {"tint": IRON * 1.2, "wear": 0.26, "r": 1.0})
	# 윗면을 따라 지나는 관
	_roll(Vector3(-2.0, -h.y + 0.2, -1.0), 1.1, h.x - 9.0, Kit.M.STEEL, {"tint": Color(0.34, 0.345, 0.355)})

# ── 곁의 것 ─────────────────────────────────────────────────

# 몸과 안테나를 잇는 축. 원점은 몸의 윗면이다
func mast(at: Vector3) -> void:
	org = at
	_put(Kit.S.CYL, Vector3(0.0, -2.2, 0.0), Vector3(5.4, 2.4, 5.4), Kit.M.PAINT, {"tint": IRON * 1.2, "wear": 0.26, "r": 0.8, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	_put(Kit.S.CYL, Vector3(0.0, -9.0, 0.0), Vector3(3.1, 7.0, 3.1), Kit.M.STEEL, {"tint": Color(0.40, 0.405, 0.42), "r": 0.4})
	for y in [-6.6, -9.4]:
		_put(Kit.S.CYL, Vector3(0.0, float(y), 0.0), Vector3(3.7, 0.7, 3.7), Kit.M.PAINT, {"tint": DARK, "wear": 0.1, "r": 0.3})
	_put(Kit.S.CYL, Vector3(0.0, -14.4, 0.0), Vector3(4.6, 1.8, 4.6), Kit.M.PAINT, {"tint": IRON * 1.1, "wear": 0.28, "r": 0.6})

# 채찍 안테나. 원점은 몸에 꽂힌 자리다. tall 은 길이
func whip(tall: float, at: Vector3) -> void:
	org = at
	_put(Kit.S.CYL, Vector3(0.0, -1.6, 0.0), Vector3(1.9, 1.8, 1.9), Kit.M.PAINT, {"tint": IRON * 1.4, "wear": 0.28, "r": 0.4})
	for i in 4:                                       # 휘는 용수철
		_put(Kit.S.CYL, Vector3(0.0, -4.0 - 1.35 * float(i), 0.0), Vector3(1.5, 0.45, 1.5), Kit.M.STEEL, {"tint": Color(0.46, 0.465, 0.48), "r": 0.3})
	_rod(Vector3(0.0, -3.0, 0.0), Vector3(0.0, -tall, 0.0), 0.72, Color(0.30, 0.305, 0.32), Kit.M.PAINT, {"wear": 0.1})
	_put(Kit.S.BALL, Vector3(0.0, -tall, 0.0), Vector3(1.35, 1.35, 1.35), Kit.M.PAINT, {"tint": BREAK, "wear": 0.2, "r": 0.4, "b": Vector4(0.2, 0.0, 0.20, 0.0)})

# 몸의 뒤에서 나와 바닥에 놓인 전선. 원점은 몸의 밑면 가운데다
func lead(at: Vector3) -> void:
	org = at
	_wire([Vector3(-12.0, -9.0, -13.0), Vector3(-20.0, -8.6, -14.0), Vector3(-25.0, -5.0, -14.0), Vector3(-29.0, -2.4, -13.0), Vector3(-37.0, -1.9, -12.0), Vector3(-46.0, -1.9, -13.0)], 1.9, SHEATH)
	_iron(Vector3(-55.0, -4.4, -17.0), Vector3(-45.0, 0.0, -9.0), IRON * 1.2, 0.30, 0.8, {"seed": 91})
	_wire([Vector3(12.0, -7.0, -13.0), Vector3(20.0, -5.6, -14.0), Vector3(25.0, -2.0, -13.0), Vector3(33.0, -1.6, -12.0)], 1.4, SHEATH * 1.2)

# ── 찍을 조각의 목록 ─────────────────────────────────────────

static func rows() -> Array:
	var out: Array = []
	var lit: Dictionary = {"own": true, "peak": 1.9}
	out.append(face("jam", "jam_front", "box", ["front", HERE], CASE.x, CASE.y, lit))
	out.append(face("jam", "jam_back", "box", ["back", HERE], CASE.x, CASE.y))
	out.append(face("jam", "jam_left", "box", ["left", HERE], CASE.z, CASE.y))
	out.append(face("jam", "jam_right", "box", ["right", HERE], CASE.z, CASE.y))
	out.append(face("jam", "jam_top", "box", ["top", HERE], CASE.x, CASE.z))
	out.append(face("jam", "bar_front", "bar", ["front", HERE], BAR.x, BAR.y, lit))
	out.append(face("jam", "bar_back", "bar", ["back", HERE], BAR.x, BAR.y))
	out.append(face("jam", "bar_left", "bar", ["left", HERE], BAR.z, BAR.y))
	out.append(face("jam", "bar_right", "bar", ["right", HERE], BAR.z, BAR.y))
	out.append(face("jam", "bar_top", "bar", ["top", HERE], BAR.x, BAR.z))
	out.append(face("jam", "bar_base", "bar", ["base", HERE], BAR.x, BAR.z))
	out.append(part("jam", "jam_mast", "mast", [HERE], Rect2(-8.0, -18.0, 16.0, 20.0)))
	out.append(part("jam", "whip_long", "whip", [38.0, HERE], Rect2(-4.0, -41.0, 8.0, 42.0), {"dots": 4.0}))
	out.append(part("jam", "whip_short", "whip", [25.0, HERE], Rect2(-4.0, -28.0, 8.0, 29.0), {"dots": 4.0}))
	out.append(part("jam", "jam_lead", "lead", [HERE], Rect2(-57.0, -13.0, 92.0, 15.0)))
	return out
