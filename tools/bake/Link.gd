extends "res://tools/bake/Carve.gd"

# 설비의 회선을 잇는 것들. 접속함, 신호기의 기둥과 머리, 케이블, 기둥에 매달린 포탑을 3D 로 짓는다. Devices.gd 의 link 가 불러 한 조각씩 찍는다.
# 끊고 잇기 시험판(scripts/cut)이 먼저 쓰고 최종 보스의 무대도 같은 것을 쓰므로, 이름에 방이나 판의 이름을 넣지 않았다.
#
# 색에는 뜻이 있다. 보라와 하늘색은 누가 설비를 쥐고 있는지를 뜻하므로 여기서는 쓰지 않는다. 빛나는 자리는 흰빛으로 찍고 게임이 물들인다.
# 쏘아서 뜯는 것이라는 표시로 접속함의 윗단과 띠를 닳은 주황으로 칠했다. 부서지는 엄폐물과 같은 규칙이다(Devices.gd 의 cover).
# 접속함은 게임에서 입체로 돌아가므로 몸과 뚜껑의 여섯 면을 한 장씩 찍는다(Carve.gd).

const BOX := Vector3(40.0, 46.0, 20.0)              # 접속함의 몸. 앞면은 열려 있고 뚜껑이 덮는다
const LID := Vector3(40.0, 46.0, 4.0)
const SLIT_Y: float = -11.5                         # 빛이 새는 틈의 높이(함의 가운데에서)
const CORD: float = 3.4                             # 케이블의 반 굵기
const RUN: float = 48.0                             # 케이블 무늬가 되풀이되는 길이
const LONG: float = 38.0                            # 포탑의 축에서 총구까지

const SHELL := Color(0.225, 0.232, 0.230)           # 함의 칠
const BREAK := Color(0.74, 0.190, 0.012)            # 부서지는 것의 주황
const BOARD := Color(0.360, 0.335, 0.270)           # 함 속의 절연판
const COPPER := Color(0.420, 0.205, 0.090)
const SHEATH := Color(0.050, 0.052, 0.060)          # 케이블의 검은 고무
const PLUG: float = 26.0                            # 커넥터의 앞면에서 케이블이 들어가는 목까지
const CLEAN: Dictionary = {"b": Vector4(0.2, 0.0, 0.0, 0.0)}      # 열두 px 보다 작은 부품. 녹을 크게 주면 벗겨진 자리가 몸보다 넓어진다

# ── 접속함 ─────────────────────────────────────────────────

# 함의 몸. 앞이 열린 쇠 상자이고 속에 빛나는 관과 단자가 있다.
func box(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var h: Vector3 = BOX * 0.5
	var skin: Color = SHELL * 0.86
	_iron(Vector3(-h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z + 2.0), skin * 0.8, 0.24, 1.4)
	for s in [-1.0, 1.0]:
		_iron(Vector3(h.x * s - 2.0 * maxf(s, 0.0), -h.y, -h.z), Vector3(h.x * s + 2.0 * maxf(-s, 0.0), h.y, h.z), skin, 0.28, 1.3, {"seed": 11 + int(s), "takes": true})
		_iron(Vector3(-h.x, h.y * s - 2.0 * maxf(s, 0.0), -h.z), Vector3(h.x, h.y * s + 2.0 * maxf(-s, 0.0), h.z), skin, 0.28, 1.3, {"seed": 21 + int(s), "takes": true})
		# 옆면을 가로지르는 눌린 골 둘과 접지 볼트
		for y in [-9.0, 9.0]:
			_iron(Vector3(h.x * s - 0.5, float(y) - 1.4, -h.z + 3.4), Vector3(h.x * s + 0.5, float(y) + 1.4, h.z - 3.4), skin * 1.16, 0.3, 0.5)
		_put(Kit.S.CYL, Vector3(h.x * s + 0.4, 17.0, -4.0), Vector3(1.5, 0.8, 1.5), Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.3, "r": 0.3}, Vector3(0.0, 0.0, 90.0))
	# 부서지는 것이라는 표시. 윗단의 앞쪽 모서리를 주황으로 칠했다
	_iron(Vector3(-h.x - 0.3, -h.y - 0.5, h.z - 5.0), Vector3(h.x + 0.3, -h.y + 2.6, h.z), BREAK, 0.34, 0.8, {"b": Vector4(0.6, 0.0, 0.20, 0.0), "takes": true, "seed": 31})
	# 뒤에서 기둥에 물리는 레일 둘
	for x in [-11.0, 11.0]:
		_iron(Vector3(float(x) - 2.6, -h.y + 4.0, -h.z - 1.6), Vector3(float(x) + 2.6, h.y - 4.0, -h.z), IRON * 0.8, 0.24, 0.5)
	# 바닥의 물 빼는 마개
	_put(Kit.S.CYL, Vector3(-9.0, h.y + 0.6, 0.0), Vector3(2.8, 1.0, 2.8), Kit.M.PAINT, {"tint": IRON * 1.3, "wear": 0.3, "r": 0.4})
	_inside(h)

func _inside(h: Vector3) -> void:
	var z: float = -h.z + 2.0
	_iron(Vector3(-16.6, -19.6, z), Vector3(16.6, 19.6, z + 1.0), BOARD, 0.10, 0.4, {"b": Vector4(0.0, 0.0, 0.0, 0.3)})
	# 빛이 흐르는 유리관. 뚜껑의 틈과 같은 높이에 있어 닫혀 있을 때 그 틈으로 샌다
	_glow(Kit.S.CYL, Vector3(0.0, SLIT_Y, z + 5.4), Vector3(2.9, 11.6, 2.9), 0.85, {}, Vector3(0.0, 0.0, 90.0))
	_glow(Kit.S.CYL, Vector3(0.0, SLIT_Y, z + 7.2), Vector3(1.5, 10.0, 1.5), 1.9, {}, Vector3(0.0, 0.0, 90.0))
	for s in [-1.0, 1.0]:
		_iron(Vector3(12.8 * s - 2.0, SLIT_Y - 4.2, z), Vector3(12.8 * s + 2.0, SLIT_Y + 4.2, z + 8.6), DARK, 0.16, 0.8)
		_peg(Vector3(12.8 * s, SLIT_Y, z + 9.0), 1.2, 0.5, Kit.M.STEEL, {"tint": COPPER * 1.3})
	for x in [-8.0, 0.0, 8.0]:
		k.ball_light(_to(Vector3(float(x), SLIT_Y, z + 9.6)), 0.7, Color.WHITE, 70.0)
	# 단자 줄
	_iron(Vector3(-15.0, 0.2, z), Vector3(15.0, 2.2, z + 2.4), Parts.STEEL_L * 0.8, 0.2, 0.3)
	for i in 6:
		var x: float = -12.4 + 4.96 * float(i)
		_put(RBOX, Vector3(x, 1.2, z + 3.4), Vector3(2.1, 4.0, 2.4), PLASTIC, {"tint": Color(0.060, 0.062, 0.068) if i % 3 != 2 else Color(0.20, 0.19, 0.16), "r": 0.5})
		for y in [-1.4, 3.8]:
			_peg(Vector3(x, float(y), z + 5.9), 1.0, 0.4, Kit.M.STEEL, {"tint": COPPER * 1.2})
	# 접촉기와 휴즈 둘
	_put(RBOX, Vector3(-7.4, 13.4, z + 4.0), Vector3(7.4, 5.0, 4.0), PLASTIC, {"tint": Color(0.075, 0.078, 0.084), "r": 0.9})
	_iron(Vector3(-11.4, 11.2, z + 8.0), Vector3(-3.4, 15.6, z + 8.8), Parts.STEEL_L * 0.7, 0.2, 0.4)
	for i in 2:
		_roll(Vector3(8.8, 10.8 + 5.4 * float(i), z + 3.4), 1.9, 5.4, PLASTIC, {"tint": Color(0.34, 0.32, 0.27)})
		for s in [-1.0, 1.0]:
			_roll(Vector3(8.8 + 5.0 * s, 10.8 + 5.4 * float(i), z + 3.4), 2.2, 1.2, Kit.M.STEEL, {"tint": COPPER * 1.4})
	# 전선. 위에서 내려온 굵은 것이 유리관으로 들어가고, 가는 것들이 단자에서 아래로 내려간다
	_wire([Vector3(4.0, -22.0, z + 4.0), Vector3(4.4, -18.4, z + 5.4), Vector3(9.0, -16.8, z + 6.2), Vector3(12.8, -14.0, z + 6.4)], 1.5, Color(0.045, 0.047, 0.053))
	for i in 5:
		var x: float = -12.4 + 4.96 * float(i)
		var low: float = 6.6 + 0.7 * float(i % 3)
		_wire([Vector3(x, 4.6, z + 5.0), Vector3(x, low, z + 6.4), Vector3(x + 2.4 - 1.6 * float(i % 2), low + 2.0, z + 6.0)], 0.75, [Color(0.05, 0.05, 0.055), Color(0.16, 0.035, 0.025), Color(0.24, 0.23, 0.21)][i % 3])
	_wire([Vector3(-12.8, SLIT_Y + 3.6, z + 6.0), Vector3(-15.4, -4.0, z + 5.4), Vector3(-14.6, 4.0, z + 5.0)], 1.0, Color(0.05, 0.05, 0.055))

# 함의 뚜껑. 왼쪽에 경첩, 오른쪽에 걸쇠가 있다. hurt 는 맞은 횟수다.
func lid(side: String, hurt: int, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var h: Vector3 = LID * 0.5
	var front: float = h.z
	_put(RBOX, Vector3(0.0, 0.0, -0.4), Vector3(h.x, h.y, h.z - 0.4), Kit.M.PAINT, {"tint": SHELL * 0.92, "wear": 0.30, "r": 1.5, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 41})
	# 안쪽 면의 고무 띠와 보강 살
	for s in [-1.0, 1.0]:
		_put(RBOX, Vector3(17.4 * s, 0.0, -h.z), Vector3(1.1, 20.6, 0.6), Kit.M.RUBBER, {"tint": Color(0.030, 0.030, 0.032), "r": 0.4})
		_put(RBOX, Vector3(0.0, 20.4 * s, -h.z), Vector3(17.6, 1.1, 0.6), Kit.M.RUBBER, {"tint": Color(0.030, 0.030, 0.032), "r": 0.4})
	_iron(Vector3(-13.0, 5.0, -h.z - 0.5), Vector3(13.0, 8.0, -h.z + 0.4), SHELL * 0.7, 0.24, 0.4)
	# 볼록하게 눌러 찍은 가운데 판
	_put(RBOX, Vector3(0.6, 0.0, front - 0.9), Vector3(15.4, 19.0, 0.9), Kit.M.PAINT, {"tint": SHELL, "wear": 0.28, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 42})
	# 윗단의 주황
	_put(RBOX, Vector3(0.0, -h.y + 2.0, front - 0.7), Vector3(h.x - 0.4, 1.9, 1.1), Kit.M.PAINT, {"tint": BREAK, "wear": 0.34, "r": 0.6, "b": Vector4(0.6, 0.0, 0.20, 0.0), "takes": true, "seed": 43})
	# 빛이 새는 틈. 두꺼운 검은 테가 깊은 자리에 유리를 물고 있다
	_put(RBOX, Vector3(0.0, SLIT_Y, front - 0.2), Vector3(14.4, 4.9, 1.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.16, "r": 0.9, "b": Vector4(0.3, 0.0, 0.0, 0.0), "seed": 44})
	_glow(RBOX, Vector3(0.0, SLIT_Y, front + 0.6), Vector3(12.0, 2.5, 0.5), 0.85, {"r": 0.4})
	_glow(RBOX, Vector3(0.0, SLIT_Y, front + 0.9), Vector3(10.4, 1.2, 0.4), 1.9, {"r": 0.3})
	for x in [-8.0, 0.0, 8.0]:
		k.ball_light(_to(Vector3(float(x), SLIT_Y, front + 3.0)), 0.7, Color.WHITE, 34.0)
	# 바람 드는 틈 셋
	for i in 3:
		var y: float = -2.6 + 4.0 * float(i)
		_black(Vector3(-9.6, y, front - 0.4), Vector3(8.0, y + 1.8, front + 0.08))
		_iron(Vector3(-10.0, y - 0.9, front - 0.6), Vector3(8.4, y + 0.4, front + 0.9), SHELL * 1.04, 0.3, 0.4)
	# 경첩의 마디와 걸쇠
	for y in [-14.0, 14.0]:
		_put(Kit.S.CYL, Vector3(-h.x + 0.6, float(y), front - 0.8), Vector3(1.7, 4.2, 1.7), Kit.M.PAINT, {"tint": IRON * 1.2, "wear": 0.3, "r": 0.4})
		_iron(Vector3(-h.x + 0.6, float(y) - 3.4, front - 0.8), Vector3(-h.x + 6.0, float(y) + 3.4, front + 0.5), IRON * 1.3, 0.3, 0.4)
	for y in [-1.0, 13.0]:
		_peg(Vector3(14.6, float(y), front + 0.2), 2.7, 0.8, Kit.M.PAINT, {"tint": IRON * 0.9})
		_iron(Vector3(13.7, float(y) - 2.2, front + 0.6), Vector3(15.5, float(y) + 2.2, front + 1.7), Parts.STEEL_L * 1.1, 0.32, 0.4)
	for x in [-17.0, 17.0]:
		_peg(Vector3(float(x), 20.0, front - 0.2), 1.1, 0.6)
	if side == "front":
		k.mark(TAPE, _to(Vector3(0.6, 15.6, front)), Vector2(12.0, 2.9), Kit.F.WALL, BREAK, 0.92, Vector4(8.0, 1.0, 0.18, 0.0))
		if hurt > 0:
			k.mark(BULLET, _to(Vector3(4.6, 3.4, front)), Vector2(7.4, 7.4), Kit.F.WALL, Color.WHITE, 1.0, Vector4.ZERO, 20.0)
			k.mark(DENT, _to(Vector3(4.6, 3.4, front)), Vector2(9.0, 9.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4(1.6, 0.4, 0.0, 0.0))
			k.mark(SCORCH, _to(Vector3(4.6, 3.4, front)), Vector2(8.0, 8.0), Kit.F.WALL, Color(0.02, 0.02, 0.02), 0.5)
		if hurt > 1:
			k.mark(BULLET, _to(Vector3(-6.4, 9.0, front)), Vector2(8.0, 8.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4.ZERO, 71.0)
			k.mark(DENT, _to(Vector3(-6.0, 7.0, front)), Vector2(14.0, 12.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4(2.6, 0.7, 0.0, 0.0))
			k.mark(SCRAPE, _to(Vector3(8.0, -4.0, front)), Vector2(8.0, 3.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4(1.6, 0.0, 0.0, 0.0), -24.0)

# 함의 위와 기둥을 잇는 두 줄의 쇠띠. 함이 뜯기면 함과 함께 떨어진다. 원점은 함의 윗면이다.
func strap(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	for s in [-1.0, 1.0]:
		_iron(Vector3(13.4 * s - 2.0, -23.0, -5.0), Vector3(13.4 * s + 2.0, 1.4, 5.0), IRON * 1.1, 0.18, 0.7, CLEAN)
		_iron(Vector3(13.4 * s - 4.0, -1.6, -6.6), Vector3(13.4 * s + 4.0, 0.6, 6.6), IRON * 0.9, 0.16, 0.6, CLEAN)
		_peg(Vector3(13.4 * s, -18.6, 5.2), 1.3, 0.6)
	_iron(Vector3(-17.0, -23.4, -5.6), Vector3(17.0, -20.6, 5.6), IRON * 1.16, 0.18, 0.7, CLEAN)
	_iron(Vector3(-13.4, -11.6, -1.2), Vector3(13.4, -9.4, 1.2), IRON * 0.8, 0.16, 0.5, CLEAN)

# 케이블이 함으로 들어가는 조임쇠. 원점은 함의 윗면이고 위로 솟는다.
func gland(at: Vector3) -> void:
	org = at
	_put(Kit.S.CYL, Vector3(0.0, -0.8, 0.0), Vector3(5.6, 1.4, 5.6), Kit.M.PAINT, {"tint": IRON * 1.0, "wear": 0.26, "r": 0.4})
	_put(Kit.S.CYL, Vector3(0.0, -3.8, 0.0), Vector3(4.6, 2.2, 4.6), Kit.M.STEEL, {"tint": COPPER * 0.95, "wear": 0.2, "r": 0.5, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	for x in [-2.8, 0.0, 2.8]:
		_iron(Vector3(float(x) - 0.3, -5.6, 3.6), Vector3(float(x) + 0.3, -1.9, 4.8), COPPER * 0.6, 0.2, 0.2)
	_put(RCYL, Vector3(0.0, -6.8, 0.0), Vector3(4.0, 1.4, 4.0), Kit.M.RUBBER, {"tint": Color(0.032, 0.032, 0.035), "r": 0.9})

# ── 기둥과 신호 머리 ─────────────────────────────────────────

# 천장에서 내려온 기둥. y0 에서 y1 까지 짓는다. 64 마다 이음 고리가 있고 오른쪽에 가는 전선관이 붙어 있다.
func pole(x: float, y0: float, y1: float) -> void:
	org = Vector3.ZERO
	k.put(Kit.S.CYL, Vector3(x, (y0 + y1) * 0.5, 0.0), Vector3(5.4, (y1 - y0) * 0.5, 5.4), Kit.M.PAINT, {"tint": IRON * 1.12, "wear": 0.22, "r": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 51})
	k.put(Kit.S.CYL, Vector3(x - 5.2, (y0 + y1) * 0.5, 3.4), Vector3(1.3, (y1 - y0) * 0.5, 1.3), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.8, "wear": 0.24, "r": 0.2})
	var y: float = y0 + 22.0
	while y < y1:
		k.put(Kit.S.CYL, Vector3(x, y, 0.0), Vector3(7.0, 2.6, 7.0), Kit.M.PAINT, {"tint": IRON * 1.3, "wear": 0.30, "r": 0.6, "b": Vector4(0.8, 0.0, 0.0, 0.0), "seed": 52})
		_iron(Vector3(x + 5.0, y - 2.6, -2.4), Vector3(x + 8.4, y + 2.6, 2.4), IRON * 1.2, 0.3, 0.5)
		_peg(Vector3(x + 7.0, y, 2.6), 0.9, 0.5)
		_iron(Vector3(x - 7.4, y - 1.6, 2.2), Vector3(x - 3.4, y + 1.6, 5.4), Parts.STEEL_L * 0.7, 0.3, 0.4)
		y += 64.0

# 기둥의 아래 끝. 쇠띠가 물리는 받침이다. 원점은 받침의 밑면이고 함이 뜯긴 뒤에도 남는다.
func pole_end(at: Vector3) -> void:
	org = at
	pole(at.x, at.y - 226.0, at.y - 3.0)
	org = at
	for s in [-1.0, 1.0]:
		_iron(Vector3(5.0 * s - 1.0, -12.0, -1.4), Vector3(12.4 * s, -4.0, 1.4), IRON * 0.9, 0.26, 0.6)      # 받침을 버티는 삼각판
	_iron(Vector3(-15.0, -4.6, -7.0), Vector3(15.0, -0.4, 7.0), IRON * 1.24, 0.18, 0.8, {"b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": true})
	for x in [-11.0, -4.0, 4.0, 11.0]:
		_put(Kit.S.CYL, Vector3(float(x), -5.4, 4.0), Vector3(1.5, 1.2, 1.5), Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.3, "r": 0.3})

# 등 하나가 든 신호 머리. 원점은 등의 가운데다.
func head(at: Vector3) -> void:
	org = at
	for y in [-19.0, 19.0]:
		_iron(Vector3(-8.6, float(y) - 2.2, -9.0), Vector3(8.6, float(y) + 2.2, -3.0), IRON * 1.2, 0.28, 0.6)
	_put(RBOX, Vector3(0.0, 0.0, -2.6), Vector3(17.0, 26.0, 0.9), Kit.M.PAINT, {"tint": Color(0.040, 0.041, 0.045), "wear": 0.14, "r": 7.0, "b": Vector4(0.4, 0.0, 0.0, 0.2), "seed": 61})
	_put(TORUS, Vector3(0.0, 0.0, 0.0), Vector3(12.6, 12.6, 1.0), Kit.M.PAINT, {"tint": IRON * 0.9, "wear": 0.2, "a": Vector4(1.0, 0.0, 0.0, 0.0)})
	_put(RBOX, Vector3(0.0, 0.0, 1.0), Vector3(13.4, 22.4, 3.6), Kit.M.PAINT, {"tint": IRON * 1.05, "wear": 0.24, "r": 3.6, "b": Vector4(0.6, 0.0, 0.0, 0.2), "takes": true, "seed": 62})
	_iron(Vector3(-8.0, 15.4, 4.4), Vector3(8.0, 19.4, 5.2), Parts.STEEL_L * 0.8, 0.26, 0.5)          # 이름판
	for x in [-6.6, 6.6]:
		_peg(Vector3(float(x), 17.4, 5.4), 0.7, 0.3)
	for i in 4:
		_black(Vector3(-6.0, -19.6 + 1.9 * float(i), 4.0), Vector3(6.0, -18.8 + 1.9 * float(i), 4.68))   # 바람 드는 틈
	# 렌즈. 동심원으로 깎은 유리가 어두운 테에 물려 있다
	_peg(Vector3(0.0, 0.0, 4.6), 11.4, 0.7, Kit.M.PAINT, {"tint": DARK * 0.7, "wear": 0.1})
	_glow(Kit.S.CYL, Vector3(0.0, 0.0, 5.2), Vector3(9.4, 0.8, 9.4), 0.66, {}, Vector3(90.0, 0.0, 0.0))
	for r in [8.4, 6.2]:
		_glow(TORUS, Vector3(0.0, 0.0, 6.0), Vector3(float(r), float(r), 0.9), 1.15, {"a": Vector4(0.7, 0.0, 0.0, 0.0)})
	_glow(Kit.S.BALL, Vector3(0.0, 0.0, 5.6), Vector3(4.4, 4.4, 1.6), 1.9)
	# 차양. 렌즈의 위쪽 반을 두른다
	for i in 11:
		var a: float = deg_to_rad(-198.0 + 21.6 * float(i))
		_put(RBOX, Vector3(cos(a) * 11.6, sin(a) * 11.6, 10.6), Vector3(0.7, 2.5, 6.6), Kit.M.PAINT, {"tint": IRON * 0.86, "wear": 0.22, "r": 0.5, "b": Vector4(0.3, 0.0, 0.0, 0.0)}, Vector3(0.0, 0.0, rad_to_deg(a)))
	k.ball_light(_to(Vector3(0.0, 0.0, 9.0)), 3.0, Color.WHITE, 9.0)

# 케이블 둘을 벌려 잡는 팔. 원점은 기둥의 가운데이고 두 끝(x ±30)에서 아래로 18 내려온 고리가 케이블을 문다.
func arm(at: Vector3) -> void:
	org = at
	var lie := Basis(Vector3(0.0, 0.0, 1.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0))      # 길이를 x 로 눕히고 두 날개를 위아래로 둔다
	k.put(Kit.S.HBEAM, at, Vector3(5.0, 36.0, 4.2), Kit.M.PAINT, {"quat": lie.get_rotation_quaternion(), "tint": IRON * 1.2, "wear": 0.26, "r": 0.3, "a": Vector4(1.8, 1.4, 0.0, 0.0), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	_iron(Vector3(-10.0, -7.0, -7.6), Vector3(10.0, 7.0, 7.6), IRON * 1.0, 0.28, 1.0, {"takes": true, "seed": 71})
	for x in [-6.6, 6.6]:
		for y in [-4.0, 4.0]:
			_peg(Vector3(float(x), float(y), 7.8), 1.4, 0.7)
	for s in [-1.0, 1.0]:
		_iron(Vector3(30.0 * s - 5.0, -5.4, -5.6), Vector3(30.0 * s + 5.0, 5.4, 5.6), IRON * 1.3, 0.16, 0.8, CLEAN)
		_iron(Vector3(30.0 * s - 1.6, 5.0, -1.4), Vector3(30.0 * s + 1.6, 14.4, 1.4), IRON * 1.1, 0.16, 0.4, CLEAN)
		_iron(Vector3(30.0 * s - 5.6, 14.2, -4.6), Vector3(30.0 * s + 5.6, 22.0, 5.2), IRON * 1.36, 0.18, 1.4, {"b": Vector4(0.2, 0.0, 0.0, 0.0), "seed": 73 + int(s)})
		_peg(Vector3(30.0 * s, 18.1, 5.6), 1.5, 0.7)
		for z in [-3.0, 3.0]:
			_rod(Vector3(8.0 * s, 6.0, float(z)), Vector3(24.0 * s, 1.0, float(z)), 1.0, IRON * 1.1, Kit.M.PAINT)

# ── 케이블 ─────────────────────────────────────────────────

# 케이블의 겉. x 를 따라 놓이고 RUN 마다 되풀이된다. 매끈한 검은 고무의 앞쪽에 좁은 창이 길게 나 있고 그 속으로 유리심이 비친다.
# 창을 가로지르는 띠가 STEP 마다 있어서, 빛이 겉에 그려진 줄이 아니라 속을 지나가는 것으로 보인다. 고무를 나선으로 감으면 멀리서 점선으로 보인다.
# 유리심은 스스로 빛나는 것으로 찍는다. 빛이 없을 때는 게임이 검게 물들이고, 빛알이 지나가면 그 자리만 밝힌다(CutCable).
func cable(y: float) -> void:
	const STEP: float = 16.0
	_cord(Vector3(-RUN, y, 0.0), RUN * 3.0, STEP)
	for i in range(-2, 10):
		k.ball_light(Vector3(STEP * 0.5 * float(i) + 4.0, y, CORD + 1.8), 0.5, Color.WHITE, 60.0)

# 고무 케이블 한 토막. from 에서 +x 로 long 만큼 간다.
func _cord(from: Vector3, long: float, step: float) -> void:
	var to: Vector3 = from + Vector3(long, 0.0, 0.0)
	k.bar(Kit.S.CYL, from, to, CORD, CORD, Kit.M.RUBBER, {"tint": SHEATH})
	k.put(RBOX, (from + to) * 0.5 + Vector3(0.0, 0.0, CORD - 0.5), Vector3(long * 0.5, 1.25, 0.8), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.25, 0.0, 0.0, 0.0), "r": 0.4})
	for s in [-1.0, 1.0]:
		k.bar(Kit.S.CYL, from + Vector3(0.0, 1.5 * float(s), CORD - 0.5), to + Vector3(0.0, 1.5 * float(s), CORD - 0.5), 0.5, 0.5, Kit.M.RUBBER, {"tint": SHEATH * 1.2})      # 창의 테
	for i in int(long / step):
		var x: float = from.x + step * (float(i) + 0.5)
		k.bar(Kit.S.CYL, Vector3(x - 0.55, from.y, from.z), Vector3(x + 0.55, from.y, from.z), CORD + 0.55, CORD + 0.55, Kit.M.RUBBER, {"tint": SHEATH * 1.1, "r": 0.3})

# 케이블을 두른 조임쇠. 원점은 케이블의 가운데이고 케이블은 x 쪽으로 지나간다. 위의 귀에 매다는 봉이나 브래킷이 물린다.
func ring(at: Vector3) -> void:
	org = at
	_roll(Vector3.ZERO, CORD + 1.5, 3.4, Kit.M.PAINT, {"tint": IRON * 1.34, "wear": 0.30, "r": 0.7})
	for x in [-2.4, 2.4]:
		_roll(Vector3(float(x), 0.0, 0.0), CORD + 1.9, 0.6, Kit.M.PAINT, {"tint": IRON * 1.1, "wear": 0.3})
	_iron(Vector3(-2.6, -9.0, -1.6), Vector3(2.6, -3.6, 1.6), IRON * 1.2, 0.30, 0.5)
	_peg(Vector3(0.0, -6.8, 1.8), 1.2, 0.6)

# 천장에서 케이블을 매단 봉. 세로로 되풀이해 쓴다
func hanger(x: float, y0: float, y1: float) -> void:
	k.put(Kit.S.CYL, Vector3(x, (y0 + y1) * 0.5, 0.0), Vector3(1.1, (y1 - y0) * 0.5, 1.1), Kit.M.PAINT, {"tint": IRON * 1.2, "wear": 0.2, "r": 0.2})

# 뜯긴 케이블의 끝. 원점은 케이블이 끝나는 자리이고 +x 쪽으로 구리 가닥이 풀려 있다.
func tip(at: Vector3) -> void:
	org = at
	_cord(at + Vector3(-24.0, 0.0, 0.0), 22.0, 12.0)
	_roll(Vector3(-6.0, 0.0, 0.0), CORD + 1.2, 2.6, Kit.M.STEEL, {"tint": COPPER * 0.95, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	var d := RandomNumberGenerator.new()
	d.seed = 7
	for i in 9:
		var a: float = TAU * float(i) / 9.0 + d.randf_range(-0.3, 0.3)
		var out := Vector3(0.0, cos(a), sin(a))
		var long_: float = d.randf_range(5.0, 10.5)
		var p: Vector3 = Vector3(-0.5, 0.0, 0.0) + out * 1.5
		var q: Vector3 = p + Vector3(long_ * 0.5, 0.0, 0.0) + out * d.randf_range(0.4, 1.6)
		var e: Vector3 = q + Vector3(long_ * 0.5, 0.0, 0.0) + out * d.randf_range(0.6, 3.2)
		_rod(p, q, 0.55, COPPER * d.randf_range(1.0, 1.7))
		_rod(q, e, 0.5, COPPER * d.randf_range(1.0, 1.7))

# ── 매달린 포탑 ─────────────────────────────────────────────
# 기둥에 붙은 둥근 받침(gun_base)은 가만히 있고, 총열(gun_tube)과 총몸(gun_body)이 축을 가운데로 돈다. 총열은 쏠 때 뒤로 물러난다.
# 총구가 왼쪽에서 아래를 지나 오른쪽까지 돌아서, 도는 것은 위아래가 같게 지었다. 원점은 모두 축이고 총구는 +x 쪽 38 이다.

func gun_base(at: Vector3) -> void:
	org = at
	_iron(Vector3(-9.0, -24.0, -10.0), Vector3(9.0, 24.0, -5.0), IRON * 0.9, 0.18, 1.6, CLEAN)
	for y in [-20.0, 20.0]:
		_iron(Vector3(-8.0, float(y) - 2.4, -6.0), Vector3(8.0, float(y) + 2.4, 5.8), IRON * 1.25, 0.16, 0.8, CLEAN)
		for x in [-5.6, 5.6]:
			_peg(Vector3(float(x), float(y), 6.0), 1.2, 0.6)
	_peg(Vector3(0.0, 0.0, -4.0), 19.0, 3.4, Kit.M.PAINT, {"tint": IRON * 1.05, "wear": 0.22, "r": 1.2, "takes": true, "seed": 81})
	_put(TORUS, Vector3(0.0, 0.0, 0.0), Vector3(18.4, 18.4, 1.4), Kit.M.PAINT, {"tint": IRON * 1.35, "wear": 0.30, "a": Vector4(1.4, 0.0, 0.0, 0.0)})
	for i in 10:
		var a: float = TAU * (float(i) + 0.5) / 10.0
		_peg(Vector3(cos(a) * 15.2, sin(a) * 15.2, -0.2), 1.2, 0.6)
	# 가운데의 도는 원판. 총몸이 이 위에서 돈다
	_peg(Vector3(0.0, 0.0, -0.6), 12.8, 0.8, Kit.M.PAINT, {"tint": IRON * 0.62, "wear": 0.16, "b": Vector4(0.2, 0.0, 0.0, 0.0), "seed": 82})
	for r in [12.0, 8.4]:
		_put(TORUS, Vector3(0.0, 0.0, 0.2), Vector3(float(r), float(r), 0.7), Kit.M.PAINT, {"tint": IRON * 1.0, "wear": 0.18, "a": Vector4(0.6, 0.0, 0.0, 0.0)})

func gun_tube(at: Vector3) -> void:
	org = at
	_roll(Vector3(17.0, 0.0, 0.0), 3.4, 20.6, Kit.M.STEEL, {"tint": Color(0.200, 0.205, 0.215), "b": Vector4(-0.4, 0.0, 0.0, 0.0)})
	_roll(Vector3(20.0, 0.0, 0.0), 5.2, 7.4, Kit.M.PAINT, {"tint": IRON * 1.15, "wear": 0.26})
	for i in 4:
		for y in [-2.6, 2.6]:
			_black(Vector3(14.4 + 3.6 * float(i), float(y) - 0.9, 3.0), Vector3(16.4 + 3.6 * float(i), float(y) + 0.9, 5.4))
	_roll(Vector3(35.2, 0.0, 0.0), 5.0, 2.8, Kit.M.PAINT, {"tint": IRON * 1.0, "wear": 0.30, "r": 0.9})
	_roll(Vector3(31.4, 0.0, 0.0), 4.4, 0.8, Kit.M.PAINT, {"tint": IRON * 1.5, "wear": 0.3})
	for y in [-1.0, 1.0]:
		_black(Vector3(33.8, 2.6 * float(y) - 0.8, 3.6), Vector3(36.4, 2.6 * float(y) + 0.8, 5.2))

func gun_body(at: Vector3) -> void:
	org = at
	_put(RBOX, Vector3(-1.0, 0.0, 4.0), Vector3(15.0, 9.4, 5.6), Kit.M.PAINT, {"tint": IRON * 1.22, "wear": 0.26, "r": 2.2, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 84})
	_put(RBOX, Vector3(-14.6, 0.0, 4.0), Vector3(3.6, 7.0, 4.8), Kit.M.PAINT, {"tint": IRON * 0.86, "wear": 0.26, "r": 1.4})
	for i in 3:
		_black(Vector3(-17.0 + 1.9 * float(i), -5.0, 8.0), Vector3(-16.1 + 1.9 * float(i), 5.0, 8.9))
	for s in [-1.0, 1.0]:
		_roll(Vector3(8.0, 8.2 * s, 4.0), 2.3, 11.0, Kit.M.STEEL, {"tint": Color(0.34, 0.345, 0.35)})          # 반동을 받는 관
		_roll(Vector3(-1.0, 8.2 * s, 4.0), 3.1, 5.6, Kit.M.PAINT, {"tint": IRON * 1.0})
		_iron(Vector3(13.0, 8.2 * s - 3.0, 0.4), Vector3(15.6, 8.2 * s + 3.0, 8.0), IRON * 1.3, 0.3, 0.6)
		_peg(Vector3(-8.4, 5.6 * s, 9.8), 1.0, 0.5)
	# 눈. 어두운 테에 깊이 박힌 작은 유리다
	_peg(Vector3(6.4, 0.0, 9.6), 5.6, 0.9, Kit.M.PAINT, {"tint": DARK, "wear": 0.12, "r": 0.5})
	_glow(Kit.S.CYL, Vector3(6.4, 0.0, 10.2), Vector3(3.9, 0.7, 3.9), 0.8, {}, Vector3(90.0, 0.0, 0.0))
	_glow(Kit.S.BALL, Vector3(6.4, 0.0, 10.6), Vector3(2.2, 2.2, 1.0), 1.9)
	k.ball_light(_to(Vector3(6.4, 0.0, 13.0)), 1.0, Color.WHITE, 20.0)
	_peg(Vector3(-5.0, 0.0, 9.8), 3.6, 0.8, Kit.M.PAINT, {"tint": IRON * 1.5, "wear": 0.3})                    # 축의 볼트
	_peg(Vector3(-5.0, 0.0, 10.8), 1.8, 0.5, Kit.M.STEEL, {"tint": Parts.BARE * 0.7})

# ── 커넥터 ─────────────────────────────────────────────────

# 케이블 끝의 둥근 커넥터. 돌려 잠그는 고리, 부서지는 것이라는 주황 띠, 둥근 창이 난 몸통, 주름진 고무 목이 차례로 있다.
# 위아래가 같은 모양이라 케이블이 어느 쪽에서 오든 돌려 놓을 수 있다. 창의 빛은 흰빛으로 찍고 게임이 물들인다.
# 꽂힌 것은 원점이 쇠고리에 닿는 앞면의 가운데이고 몸이 +x 로 뻗는다. 뽑힌 것(bare)은 원점이 케이블이 들어가는 목의 끝이고 앞이 +x 를 본다.
# 뽑힌 것은 앞에 구리 핀이 드러나고 창이 꺼져 있다.
func plug(bare: bool, at: Vector3) -> void:
	org = at
	var from: float = PLUG if bare else 0.0
	var way: float = -1.0 if bare else 1.0
	_roll(Vector3(from + 0.9 * way, 0.0, 0.0), 7.4, 0.9, Kit.M.RUBBER, {"tint": SHEATH * 0.8})
	# 잠금 고리와 손이 미끄러지지 않게 낸 톱니
	_roll(Vector3(from + 5.2 * way, 0.0, 0.0), 7.7, 3.7, Kit.M.PAINT, {"tint": IRON * 1.05, "wear": 0.14, "r": 0.6, "b": Vector4(0.3, 0.0, 0.0, 0.0), "seed": 91})
	for i in 14:
		var a: float = TAU * (float(i) + 0.5) / 14.0
		_put(RBOX, Vector3(from + 5.2 * way, 7.9 * cos(a), 7.9 * sin(a)), Vector3(2.3, 0.95, 0.62), Kit.M.PAINT, {"tint": IRON * 1.55, "wear": 0.16, "r": 0.3, "b": Vector4(0.2, 0.0, 0.0, 0.0)}, Vector3(rad_to_deg(a), 0.0, 0.0))
	for e in [2.1, 8.3]:
		_roll(Vector3(from + float(e) * way, 0.0, 0.0), 8.4, 0.62, Kit.M.PAINT, {"tint": IRON * 1.45, "wear": 0.18, "r": 0.4, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
	_roll(Vector3(from + 10.9 * way, 0.0, 0.0), 7.8, 1.9, Kit.M.PAINT, {"tint": BREAK, "wear": 0.18, "r": 0.5, "b": Vector4(0.3, 0.0, 0.20, 0.0), "seed": 93})
	# 몸통과 창
	_roll(Vector3(from + 16.0 * way, 0.0, 0.0), 7.0, 4.3, Kit.M.PAINT, {"tint": IRON * 1.22, "wear": 0.16, "r": 0.8, "b": Vector4(0.4, 0.0, 0.0, 0.0), "seed": 95})
	var eye: float = from + 16.4 * way
	_peg(Vector3(eye, 0.0, 7.0), 4.5, 1.5, Kit.M.PAINT, {"tint": DARK, "wear": 0.08, "r": 0.5})      # 띠보다 앞으로 나와야 테두리가 끊기지 않는다
	if bare:
		_put(Kit.S.BALL, Vector3(eye, 0.0, 8.0), Vector3(3.4, 3.4, 1.2), PLASTIC, {"tint": Color(0.030, 0.032, 0.036), "b": Vector4(0.0, 0.0, 0.0, 0.0)})
	else:
		_glow(Kit.S.CYL, Vector3(eye, 0.0, 8.2), Vector3(3.5, 0.7, 3.5), 0.85, {}, Vector3(90.0, 0.0, 0.0))
		_glow(Kit.S.BALL, Vector3(eye, 0.0, 8.6), Vector3(2.3, 2.3, 0.9), 1.9)
		k.ball_light(_to(Vector3(eye, 0.0, 11.0)), 0.9, Color.WHITE, 16.0)
	for s in [-1.0, 1.0]:                            # 고리와 몸통을 잇는 걸쇠
		_iron(Vector3(from + 13.0 * way - 1.2, 5.3 * s - 0.9, 3.6), Vector3(from + 13.0 * way + 1.2, 5.3 * s + 0.9, 6.4), IRON * 1.5, 0.12, 0.4, CLEAN)
	# 고무 목. 케이블 쪽으로 가늘어진다
	_roll(Vector3(from + 22.9 * way, 0.0, 0.0), 4.5, 3.0, Kit.M.RUBBER, {"tint": SHEATH})
	for i in 3:
		_roll(Vector3(from + (20.9 + 1.9 * float(i)) * way, 0.0, 0.0), 6.3 - 0.6 * float(i), 0.62, Kit.M.RUBBER, {"tint": SHEATH * 1.25, "r": 0.5})
	if not bare:
		return
	_roll(Vector3(from + 0.7, 0.0, 0.0), 5.9, 0.8, PLASTIC, {"tint": Color(0.040, 0.041, 0.045)})
	for p in [[-4.4, 1.4, 5.4, 0.0], [-1.5, 3.8, 6.2, 0.0], [1.5, 4.2, 5.6, 0.0], [4.4, 1.6, 5.2, 1.7]]:      # 위아래 자리, 깊이, 길이, 휜 만큼
		_rod(Vector3(from + 1.2, float(p[0]), float(p[1])), Vector3(from + 1.2 + float(p[2]), float(p[0]) + float(p[3]), float(p[1])), 1.0, COPPER * 2.1, Kit.M.PAINT, {"wear": 0.0})      # 쇠로 찍으면 몸에 가려 빛을 못 받는 자리에서 검게 보인다

# ── 찍을 조각의 목록 ─────────────────────────────────────────

static func rows() -> Array:
	var out: Array = []
	var lit: Dictionary = {"own": true, "peak": 1.9}
	out.append(face("link", "case_front", "box", ["front", HERE], BOX.x, BOX.y, lit))
	out.append(face("link", "case_back", "box", ["back", HERE], BOX.x, BOX.y))
	out.append(face("link", "case_left", "box", ["left", HERE], BOX.z, BOX.y))
	out.append(face("link", "case_right", "box", ["right", HERE], BOX.z, BOX.y))
	out.append(face("link", "case_top", "box", ["top", HERE], BOX.x, BOX.z))
	out.append(face("link", "case_base", "box", ["base", HERE], BOX.x, BOX.z))
	for i in 3:
		out.append(face("link", "lid_%d" % i, "lid", ["front", i, HERE], LID.x, LID.y, lit))
	out.append(face("link", "lid_back", "lid", ["back", 0, HERE], LID.x, LID.y))
	out.append(face("link", "lid_left", "lid", ["left", 0, HERE], LID.z, LID.y))
	out.append(face("link", "lid_right", "lid", ["right", 0, HERE], LID.z, LID.y))
	out.append(face("link", "lid_top", "lid", ["top", 0, HERE], LID.x, LID.z))
	out.append(part("link", "strap", "strap", ["front", HERE], Rect2(-19.0, -25.0, 38.0, 28.0)))
	out.append(part("link", "strap_side", "strap", ["left", HERE], Rect2(-8.0, -25.0, 16.0, 28.0)))
	out.append(part("link", "gland", "gland", [HERE], Rect2(-7.0, -9.0, 14.0, 11.0)))
	out.append(part("link", "pole", "pole", [0.0, HERE.y - 224.0, HERE.y + 288.0], Rect2(-10.0, 0.0, 20.0, 64.0), {"eye": HERE.y + 32.0}))
	out.append(part("link", "pole_end", "pole_end", [HERE], Rect2(-17.0, -16.0, 34.0, 18.0)))
	out.append(part("link", "head", "head", [HERE], Rect2(-19.0, -28.0, 38.0, 56.0), lit))
	out.append(part("link", "arm", "arm", [HERE], Rect2(-39.0, -11.0, 78.0, 36.0)))
	out.append(part("link", "cable", "cable", [HERE.y], Rect2(0.0, -6.0, RUN, 12.0), {"dots": 4.0, "own": true, "peak": 1.9}))
	out.append(part("link", "cable_ring", "ring", [HERE], Rect2(-6.0, -11.0, 12.0, 18.0)))
	out.append(part("link", "cable_rod", "hanger", [0.0, HERE.y - 200.0, HERE.y + 200.0], Rect2(-2.0, 0.0, 4.0, 32.0)))
	out.append(part("link", "cable_tip", "tip", [HERE], Rect2(-13.0, -8.0, 26.0, 16.0), {"dots": 4.0, "own": true, "peak": 1.9}))
	out.append(part("link", "plug", "plug", [false, HERE], Rect2(-2.0, -11.0, 31.0, 22.0), {"dots": 4.0, "own": true, "peak": 1.9}))
	out.append(part("link", "plug_bare", "plug", [true, HERE], Rect2(-3.0, -11.0, 38.0, 22.0), {"dots": 4.0}))
	out.append(part("link", "gun_base", "gun_base", [HERE], Rect2(-22.0, -26.0, 44.0, 52.0)))
	out.append(part("link", "gun_tube", "gun_tube", [HERE], Rect2(-6.0, -8.0, 47.0, 16.0)))
	out.append(part("link", "gun_body", "gun_body", [HERE], Rect2(-21.0, -14.0, 43.0, 28.0), lit))
	return out
