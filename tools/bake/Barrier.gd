extends "res://tools/bake/Carve.gd"

# 길을 막는 것들. 열차가 뚫는 셔터, 위로 말려 올라가는 문, 선로를 낮게 가로지른 들보를 3D 로 짓는다. Devices.gd 의 barrier 가 불러 한 조각씩 찍는다.
#
# 옆에서 보는 문은 앞 끝과, 카메라가 어느 쪽에 있느냐에 따라 보이는 옆면으로 이루어진다. 그래서 문짝을 앞뒤로 100 인 상자로 보고 앞 끝과 옆면을
# 따로 찍는다. 게임이 그것을 제자리에 세우면(BakedDevice.block) 카메라가 움직이는 대로 옆면이 넓어지고 좁아진다.
# 칠의 뜻은 Devices.gd 와 같다. 노랑과 검정의 빗금은 움직이는 문짝의 끝과 머리를 부딪는 곳에만 칠한다.

const SHUT := Vector3(30.0, 300.0, 100.0)           # 셔터의 문짝
const ROLL := Vector3(26.0, 270.0, 100.0)           # 말려 올라가는 문의 문짝
const BEAM := Vector3(26.0, 26.0, 78.0)             # 낮은 들보
const PLANKS: int = 9                               # 셔터를 이루는 판의 수. 뚫리면 이 판들이 날아간다(CutShutter.PANELS)
const WIDE: float = 30.6                            # 날아가는 판의 너비와 두께
const THIN: float = 9.0
const SLAT: float = 21.0                            # 말려 올라가는 문의 살 하나

const SKIN := Color(0.215, 0.224, 0.232)            # 문짝의 칠
const SAFETY := Color(0.80, 0.38, 0.014)            # 노랑
const INK := Color(0.022, 0.022, 0.023)

# 노란 칠 위의 검은 빗금. 지금 찍는 면에만 칠할 수 있다.
func _stripes(at: Vector3, half: Vector2, step: float, way: float = 1.0) -> void:
	k.mark(Kit.K.HAZARD, _to(at), half, Kit.F.WALL, INK, 1.0, Vector4(step, way, 0.0, 0.0))

# ── 선로 끝을 막은 셔터 ───────────────────────────────────────

# 쇠판 아홉 장을 층층이 물린 문짝. 판마다 겉판이 두 겹이고 그 사이가 비어 있다. 뚫릴 때 날아가는 것이 이 겉판이다(plank).
func shutter(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var h: Vector3 = SHUT * 0.5
	var tall: float = SHUT.y / float(PLANKS)
	for i in PLANKS:
		var y: float = -h.y + tall * (float(i) + 0.5)
		var tint: Color = SKIN * float([1.0, 0.91, 1.07, 0.96][i % 4])
		for s in [-1.0, 1.0]:
			_put(RBOX, Vector3(10.4 * s, y, 0.0), Vector3(4.6, tall * 0.5 - 0.7, h.z), Kit.M.PAINT, {"tint": tint, "wear": 0.30, "r": 2.6, "b": Vector4(0.8, 0.0, 0.0, 0.0), "takes": true, "seed": 101 + i * 2 + int(s)})
			for d in [-7.8, 7.8]:
				_put(RBOX, Vector3(14.6 * s, y + float(d), 0.0), Vector3(1.3, 2.8, h.z - 7.0), Kit.M.PAINT, {"tint": tint * 1.06, "wear": 0.30, "r": 1.0, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true, "seed": 121 + i})
			for z in [-44.0, 44.0]:
				_roll(Vector3(15.0 * s, y, float(z)), 1.8, 0.9, Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.3})
			# 이웃한 판과 물리는 마디
			_rod(Vector3(10.4 * s, y + tall * 0.5, -h.z + 0.4), Vector3(10.4 * s, y + tall * 0.5, h.z - 0.4), 2.2, IRON * 0.9, Kit.M.PAINT)
		_black(Vector3(-6.0, y - tall * 0.5, -h.z + 3.0), Vector3(6.0, y + tall * 0.5, h.z - 3.0))
		# 홈을 타는 걸쇠. 두 겉판을 붙들고 빈 속을 막고 선다
		for e in [-1.0, 1.0]:
			_iron(Vector3(-5.6, y - 9.0, (h.z - 3.2) * e), Vector3(5.6, y + 9.0, (h.z - 0.8) * e), IRON * 1.30, 0.22, 1.8, {"b": Vector4(0.3, 0.0, 0.0, 0.0)})
			_peg(Vector3(0.0, y, (h.z - 0.2) * e), 3.2, 1.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.8, "r": 0.6})
	# 맨 아래 판의 빗금과 고무 끝
	var low: float = h.y - tall * 0.5
	for s in [-1.0, 1.0]:
		_iron(Vector3(14.2 * s, low - 11.0, -h.z + 1.0), Vector3(16.0 * s, low + 11.0, h.z - 1.0), SAFETY, 0.34, 0.8, {"b": Vector4(0.7, 0.0, 0.20, 0.0), "takes": true, "seed": 141 + int(s)})
	_iron(Vector3(-15.4, low - 11.0, h.z - 1.6), Vector3(15.4, low + 11.0, h.z + 1.0), SAFETY, 0.34, 0.9, {"b": Vector4(0.7, 0.0, 0.20, 0.0), "takes": true, "seed": 143})
	_put(RBOX, Vector3(0.0, h.y - 1.6, 0.0), Vector3(14.4, 1.8, h.z - 0.4), Kit.M.RUBBER, {"tint": Color(0.028, 0.028, 0.030), "r": 1.4})
	if side == "front":
		_stripes(Vector3(0.0, low, h.z + 1.0), Vector2(15.4, 11.0), 13.0)
	else:
		_stripes(Vector3(-16.0 if side == "left" else 16.0, low, 0.0), Vector2(h.z - 1.0, 11.0), 24.0)

# 뜯겨 날아가는 겉판 하나. 길이 long 이 x, 너비가 y, 두께가 z 다. 앞은 칠한 겉면이고 뒤는 테두리만 접힌 빈 홈이다.
# 두 끝은 찢겨 들쭉날쭉하고 가운데가 휘었다. striped 면 빗금이 칠해진 맨 아래 판이다.
func plank(side: String, long: float, striped: bool, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var h := Vector3(long * 0.5, WIDE * 0.5, THIN * 0.5)
	var tint: Color = SKIN * 0.50                    # 바닥에 누우면 겉면이 위의 빛을 곧바로 받는다. 문짝과 같은 칠로 두면 발판처럼 밝아진다
	var n: int = 161 + int(long)
	_put(SHEET, Vector3(0.0, 0.0, h.z - 1.4), Vector3(h.x, h.y - 0.6, 3.0), Kit.M.PAINT, {"tint": tint, "wear": 0.20, "r": 0.6, "a": Vector4(0.9, 0.5, 4.2, 0.9), "b": Vector4(0.8, 0.0, 0.0, 0.0), "takes": true, "seed": n})
	for s in [-1.0, 1.0]:
		# 접힌 테두리와 눌러 찍은 골. 끝마다 길이가 조금씩 다르다
		_iron(Vector3(-h.x + 3.4 + 1.6 * float(s), (h.y - 1.8) * s, -h.z), Vector3(h.x - 3.0 + 1.4 * float(s), h.y * s, h.z - 0.6), tint * 0.94, 0.20, 0.6, {"seed": n + 1 + int(s), "takes": true})
		_put(RBOX, Vector3(1.4 * s, 7.4 * s, h.z - 0.9), Vector3(h.x - 9.0, 2.5, 1.0), Kit.M.PAINT, {"tint": tint * 1.06, "wear": 0.20, "r": 0.9, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true, "seed": n + 4})
		_iron(Vector3(-h.x + 5.0, (h.y - 5.0) * s, -h.z), Vector3(h.x - 5.0, (h.y - 1.0) * s, -h.z + 1.2), tint * 0.8, 0.3, 0.4)
	# 뒤쪽 홈을 가로지른 살과 아직 매달린 걸쇠 조각
	for x in [-0.52, 0.06, 0.60]:
		_iron(Vector3(h.x * float(x) - 1.6, -h.y + 1.6, -h.z + 1.0), Vector3(h.x * float(x) + 1.6, h.y - 1.6, h.z - 2.4), tint * 0.74, 0.3, 0.5)
	_iron(Vector3(h.x - 12.0, -5.0, -h.z + 1.0), Vector3(h.x - 6.0, 6.0, h.z - 1.6), IRON * 1.1, 0.3, 1.0)
	if side == "front":
		if striped:
			_put(SHEET, Vector3(0.0, 0.0, h.z - 0.5), Vector3(h.x - 1.0, 9.6, 2.0), Kit.M.PAINT, {"tint": SAFETY * 0.72, "wear": 0.28, "r": 0.5, "a": Vector4(0.9, 0.3, 3.0, 0.8), "b": Vector4(0.7, 0.0, 0.20, 0.0), "takes": true, "seed": n})
			_stripes(Vector3(0.0, 0.0, h.z), Vector2(h.x, 9.6), 24.0)
		k.mark(DENT, _to(Vector3(-h.x * 0.30, 2.0, h.z)), Vector2(19.0, 12.0), Kit.F.WALL, Color.WHITE, 0.55, Vector4(2.2, 0.9, 0.0, 0.0))
		k.mark(SCRAPE, _to(Vector3(h.x * 0.28, -5.0, h.z)), Vector2(22.0, 5.0), Kit.F.WALL, Color.WHITE, 0.30, Vector4(1.8, 0.0, 0.0, 0.0), -9.0)

# ── 위로 말려 올라가는 문 ──────────────────────────────────────

# 배가 부른 살 열둘이 고리로 물려 있고, 맨 아래에 빗금을 칠한 쇠 막대가 있다. 게임은 올라간 만큼 위쪽을 잘라 그린다.
func roller(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var h: Vector3 = ROLL * 0.5
	for i in 12:
		var y: float = -h.y + SLAT * (float(i) + 0.5)
		var tint: Color = SKIN * float([0.94, 1.02, 0.90, 1.06, 0.97][i % 5])
		_put(RBOX, Vector3(0.0, y, 0.0), Vector3(12.2, SLAT * 0.5 - 1.5, h.z), Kit.M.PAINT, {"tint": tint, "wear": 0.28, "r": 6.4, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true, "seed": 181 + i})
		_rod(Vector3(0.0, y - SLAT * 0.5, -h.z + 0.6), Vector3(0.0, y - SLAT * 0.5, h.z - 0.6), 4.0, IRON * 0.7, Kit.M.PAINT)
		for e in [-1.0, 1.0]:
			_put(RBOX, Vector3(0.0, y, h.z * e), Vector3(9.0, 5.8, 1.1), Kit.M.PAINT, {"tint": IRON * 1.30, "wear": 0.20, "r": 1.0, "b": Vector4(0.3, 0.0, 0.0, 0.0), "seed": 201 + i})
			for x in [-5.0, 5.0]:
				_peg(Vector3(float(x), y, (h.z + 1.2) * e), 1.6, 0.6)
	_iron(Vector3(-h.x, h.y - 18.0, -h.z), Vector3(h.x, h.y - 3.8, h.z + 0.6), SAFETY, 0.32, 1.2, {"b": Vector4(0.7, 0.0, 0.20, 0.0), "takes": true, "seed": 221})
	_put(RBOX, Vector3(0.0, h.y - 2.4, 0.0), Vector3(h.x - 1.4, 2.5, h.z - 0.4), Kit.M.RUBBER, {"tint": Color(0.028, 0.028, 0.030), "r": 1.8})
	if side == "front":
		_stripes(Vector3(0.0, h.y - 10.9, h.z + 0.6), Vector2(h.x, 7.1), 11.0)
	else:
		_stripes(Vector3(-h.x if side == "left" else h.x, h.y - 10.9, 0.0), Vector2(h.z, 7.1), 24.0)
		# 손으로 들어 올리는 손잡이와, 부딪혀 긁힌 자리
		var s: float = -1.0 if side == "left" else 1.0
		for z in [-22.0, 22.0]:
			_iron(Vector3((h.x - 0.4) * s, h.y - 32.0, float(z) - 7.0), Vector3((h.x + 2.2) * s, h.y - 28.6, float(z) + 7.0), Parts.STEEL_L * 0.9, 0.26, 0.6)
		k.mark(SCRAPE, _to(Vector3(h.x * s, 40.0, -8.0)), Vector2(26.0, 7.0), Kit.F.WALL, Color.WHITE, 0.20, Vector4(1.4, 0.0, 0.0, 0.0), 12.0)
		k.mark(DENT, _to(Vector3(h.x * s, 72.0, 20.0)), Vector2(15.0, 13.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4(1.8, 0.4, 0.0, 0.0))

# ── 선로를 가로지른 낮은 들보 ───────────────────────────────────

# 앞뒤로 길게 누운 H 형강. 잘린 앞 끝에서 위아래의 판과 가운데 판이 I 자로 보이고, 양옆의 빈 데는 버팀쇠까지 깊이 그늘진다.
# 판마다 깊이가 달라서 게임은 이 사진들을 띠로 잘라 제 깊이에 세운다(CutBeam). 그래서 한 번에 한 가지만 보이게 찍고, 나머지는 보이지 않은 채 그늘만 드리운다.
#   skin 위아래 판의 바깥과 가운데 판, low 아래 판의 윗면, rib 두 판 사이를 받친 버팀쇠
# 머리를 부딪는 곳이므로 노란 칠에 검은 빗금을 두르고, 달리면서도 보이게 아래 판의 가장자리에 띠등을 박았다. 빛은 흰빛으로 찍고 게임이 물들인다.
const FLANGE: float = 4.4                           # 위아래 판의 두께
const WEB: float = 2.3                              # 가운데 판의 반 두께
const RIBS: Array[float] = [17.0, -19.0]            # 버팀쇠의 깊이. 들보의 가운데에서 잰다
const LAMP := Vector2(74.0, 1.6)                    # 옆 띠등의 길이와 높이
func beam(side: String, what: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	var h: Vector3 = BEAM * 0.5
	var in_: float = h.y - FLANGE                   # 두 판의 안쪽 면
	var hazard: Dictionary = {"b": Vector4(0.7, 0.0, 0.24, 0.0), "takes": true}
	k.shown = what == "skin"
	_iron(Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -in_, h.z), SAFETY, 0.30, 0.9, hazard)
	_iron(Vector3(-WEB, -in_ - 0.5, -h.z), Vector3(WEB, in_ + 0.5, h.z), SAFETY * 0.92, 0.26, 0.4, hazard)
	for s in [-1.0, 1.0]:
		for e in [-1.0, 1.0]:                       # 판이 만나는 안쪽의 둥근 살
			_rod(Vector3(WEB * s, in_ * e, -h.z + 0.2), Vector3(WEB * s, in_ * e, h.z - 0.1), 1.5, SAFETY * 0.88, Kit.M.PAINT)
	k.shown = what == "rib"
	for z in RIBS:
		for s in [-1.0, 1.0]:
			_iron(Vector3(WEB * s, -in_, float(z) - 0.9), Vector3((h.x - 0.8) * s, in_, float(z) + 0.9), IRON * 1.15, 0.22, 0.4, {"seed": 271 + int(s)})
	k.shown = what == "skin" or what == "low"
	_iron(Vector3(-h.x, in_, -h.z), Vector3(h.x, h.y, h.z), SAFETY, 0.30, 0.9, hazard)
	k.shown = what == "skin" and side != "top"      # 띠등은 옆으로 조금 나와 있어서, 위에서 찍으면 둘레에 흰 줄로 남는다
	var low: float = h.y - FLANGE * 0.5 + 0.25      # 띠등의 높이
	_iron(Vector3(-h.x + 0.8, low - 1.25, h.z), Vector3(h.x - 0.8, low + 1.25, h.z + 0.6), DARK, 0.0, 0.2)
	_glow(Kit.S.BOX, Vector3(0.0, low, h.z + 0.6), Vector3(h.x - 1.4, 0.75, 0.35), 1.7, {"r": 0.3})
	k.shown = true
	if side == "top":
		if what == "skin":
			_stripes(Vector3(0.0, -h.y, 0.0), Vector2(h.x, h.z), 20.0)
	elif side == "front":
		if what == "skin":
			for x in [-9.0, 0.0, 9.0]:
				k.ball_light(_to(Vector3(float(x), h.y + 2.0, h.z + 4.0)), 1.0, Color.WHITE, 3.0)
	else:
		var s: float = -1.0 if side == "left" else 1.0
		_stripes(Vector3(h.x * s, -h.y + FLANGE * 0.5, 0.0), Vector2(h.z, FLANGE * 0.5), 20.0)
		_stripes(Vector3(WEB * s, 0.0, 0.0), Vector2(h.z, in_), 20.0)
		for z in [-32.0, -16.0, 0.0, 16.0, 32.0]:
			k.ball_light(_to(Vector3((h.x + 4.0) * s, h.y + 2.0, float(z))), 1.0, Color.WHITE, 3.0)

# 아래 판의 옆 가장자리에 붙는 띠등. 늘 비스듬히 보이므로 유리만 따로 찍는다. 칠한 쇠와 한 장에 담으면 작게 줄일 때 둘이 섞여 검은 점선으로 깨진다.
func lamp(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	_glow(Kit.S.BOX, Vector3.ZERO, Vector3(0.4, LAMP.y * 0.5, LAMP.x * 0.5), 1.7, {"r": 0.0})

# 들보를 천장에 매단 기둥. 세로로 되풀이해 쓴다. 64 마다 이음판이 있다. 칠이 벗겨진 자국이 있으면 같은 자국이 줄지어 보이므로 벗기지 않는다.
func post(y0: float, y1: float) -> void:
	org = Vector3.ZERO
	k.put(Kit.S.HBEAM, Vector3(0.0, (y0 + y1) * 0.5, 0.0), Vector3(7.0, (y1 - y0) * 0.5, 6.0), Kit.M.PAINT, {"tint": IRON * 1.15, "wear": 0.0, "r": 0.4, "a": Vector4(1.6, 1.4, 0.0, 0.0), "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": 5})
	var y: float = y0 + 20.0
	while y < y1:
		_iron(Vector3(-5.4, y - 8.0, 5.4), Vector3(5.4, y + 8.0, 7.4), IRON * 1.35, 0.0, 0.8)
		for x in [-3.0, 3.0]:
			for d in [-4.8, 4.8]:
				_peg(Vector3(float(x), y + float(d), 7.8), 1.1, 0.6)
		y += 64.0

# 기둥의 윗끝. 굴의 천장 면에 볼트로 박은 받침판과 양옆의 세모난 버팀쇠다. 굴의 벽은 천장으로 둥글게 굽으므로, 기둥이 선 깊이에서는 면이
# 앞으로 LEAN 만큼 기울어 있다. 받침판이 없으면 기둥이 허공에서 잘린 것으로 보인다. 원점은 기둥의 가운데가 천장 면과 만나는 자리다.
const LEAN: float = -31.0
func head(at: Vector3) -> void:
	org = at
	_put(Kit.S.HBEAM, Vector3(0.0, 95.0, 0.0), Vector3(7.0, 104.0, 6.0), Kit.M.PAINT, {"tint": IRON * 1.15, "wear": 0.0, "r": 0.4, "a": Vector4(1.6, 1.4, 0.0, 0.0), "seed": 58})
	var lean := Basis.from_euler(Vector3(deg_to_rad(LEAN), 0.0, 0.0))
	_put(Kit.S.BOX, Vector3.ZERO, Vector3(17.0, 18.0, 1.1), Kit.M.PAINT, {"tint": IRON * 1.25, "wear": 0.0, "r": 0.9, "b": Vector4(0.4, 0.0, 0.0, 0.0), "seed": 261}, Vector3(LEAN, 0.0, 0.0))
	for s in [-1.0, 1.0]:
		for y in [-13.0, 0.0, 13.0]:
			var on: Vector3 = lean * Vector3(12.6 * float(s), float(y), 1.4)
			_put(Kit.S.CYL, on, Vector3(2.9, 0.5, 2.9), Kit.M.PAINT, {"tint": IRON * 0.9, "wear": 0.1, "r": 0.2}, Vector3(90.0 + LEAN, 0.0, 0.0))
			_put(Kit.S.CYL, on + lean * Vector3(0.0, 0.0, 1.0), Vector3(1.8, 1.0, 1.8), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.9, "wear": 0.2, "r": 0.4}, Vector3(90.0 + LEAN, 0.0, 0.0))
		# 버팀쇠. 기울인 상자의 안쪽은 기둥 뒤에, 위 끝은 받침판 속에 숨어서 세모난 자리만 드러난다
		_put(Kit.S.BOX, Vector3(6.6 * float(s), 14.5, 1.6), Vector3(5.0, 20.5, 1.2), Kit.M.PAINT, {"tint": IRON * 1.45, "wear": 0.0, "r": 0.4, "b": Vector4(0.3, 0.0, 0.0, 0.0), "seed": 263}, Vector3(0.0, 0.0, 16.3 * float(s)))

# 기둥이 들보를 무는 자리. 원점은 들보의 윗면이다.
func shoe(at: Vector3) -> void:
	post(at.y - 200.0, at.y - 3.0)
	org = at
	for s in [-1.0, 1.0]:
		_iron(Vector3(7.0 * s, -15.0, -1.0), Vector3(12.6 * s, -3.0, 1.0), IRON * 1.0, 0.2, 0.6)
	_iron(Vector3(-14.4, -4.4, -7.0), Vector3(14.4, 0.0, 7.0), IRON * 1.35, 0.24, 0.8, {"takes": true})
	for x in [-10.6, 10.6]:
		_iron(Vector3(float(x) - 2.6, -5.0, 6.4), Vector3(float(x) + 2.6, 9.0, 8.4), IRON * 1.2, 0.24, 0.7)
		_peg(Vector3(float(x), 5.4, 8.8), 1.3, 0.6)

# 기둥에서 들보로 내려온 세모난 버팀판. 앞뒤로 놓여 옆에서만 보인다. 원점은 판의 가운데이고 앞쪽 아래가 뾰족하다.
func knee(side: String, at: Vector3) -> void:
	org = at
	turn = facing(side)
	for i in 22:                                     # 모두 뒤쪽 아래 귀에서 시작하는 상자를 포개어 빗변을 만든다. 층층이 쌓으면 판에 이음매가 보인다
		var y: float = -22.0 + 2.0 * float(i)
		_iron(Vector3(-1.4, y, -22.0), Vector3(1.4, 22.0, y + 2.0), IRON * 1.1, 0.0, 0.2, {"b": Vector4(0.2, 0.0, 0.0, 0.0), "seed": 241})
	_put(Kit.S.BOX, Vector3(0.0, -0.5, 1.0), Vector3(1.9, 30.0, 1.5), Kit.M.PAINT, {"tint": IRON * 1.2, "wear": 0.0, "r": 0.3, "seed": 243}, Vector3(44.3, 0.0, 0.0))      # 둥근 봉이면 거의 옆으로 선 판에서 반짝임이 흰 점선으로 깨진다

# ── 찍을 조각의 목록 ─────────────────────────────────────────

static func rows() -> Array:
	var out: Array = []
	var page: String = "barrier"
	out.append(face(page, "shut_front", "shutter", ["front", HERE], SHUT.x, SHUT.y))
	out.append(face(page, "shut_side", "shutter", ["left", HERE], SHUT.z, SHUT.y, {"dots": 2.0}))      # 앞뒤가 같은 문짝이라 양 옆면이 한 장을 함께 쓴다
	out.append(face(page, "roll_front", "roller", ["front", HERE], ROLL.x, ROLL.y))
	out.append(face(page, "roll_side", "roller", ["left", HERE], ROLL.z, ROLL.y, {"dots": 2.0}))
	for i in 3:
		var long: float = [84.0, 118.0, 100.0][i]
		var args: Array = [long, i == 2, HERE]
		out.append(face(page, "plank_%d_front" % i, "plank", ["front"] + args, long, WIDE))
		out.append(face(page, "plank_%d_back" % i, "plank", ["back"] + args, long, WIDE))
	out.append(face(page, "plank_edge", "plank", ["top", 100.0, false, HERE], 100.0, THIN))
	out.append(face(page, "plank_end", "plank", ["left", 100.0, false, HERE], THIN, WIDE))
	out.append(face(page, "girder_front", "beam", ["front", "skin", HERE], BEAM.x, BEAM.y, {"own": true, "peak": 1.9}))
	out.append(face(page, "girder_left", "beam", ["left", "skin", HERE], BEAM.z, BEAM.y, {"own": true, "peak": 1.9}))
	out.append(face(page, "girder_right", "beam", ["right", "skin", HERE], BEAM.z, BEAM.y, {"own": true, "peak": 1.9}))
	out.append(face(page, "girder_top", "beam", ["top", "skin", HERE], BEAM.x, BEAM.z))
	out.append(face(page, "girder_low", "beam", ["top", "low", HERE], BEAM.x, BEAM.z))
	out.append(face(page, "girder_rib", "beam", ["front", "rib", HERE], BEAM.x, BEAM.y))
	out.append(face(page, "girder_lamp", "lamp", ["left", HERE], LAMP.x, LAMP.y, {"own": true, "peak": 1.9}))
	out.append(part(page, "girder_post", "post", [HERE.y - 212.0, HERE.y + 300.0], Rect2(-9.0, 0.0, 18.0, 64.0), {"eye": HERE.y + 32.0}))
	out.append(part(page, "girder_head", "head", [HERE], Rect2(-19.0, -19.0, 38.0, 54.0)))
	out.append(part(page, "girder_shoe", "shoe", [HERE], Rect2(-16.0, -18.0, 32.0, 28.0)))
	out.append(face(page, "girder_knee", "knee", ["left", HERE], 46.0, 46.0))
	return out
