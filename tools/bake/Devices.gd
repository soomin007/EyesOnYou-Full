extends RefCounted

# 방에 놓이는 장치를 3D 로 짓는다. 장치마다 함수 하나이고, 인자는 맵 자료(scripts/maps)의 값과 같다.
# 좌표는 게임과 같다(x 오른쪽, y 아래, z 는 보는 쪽이 +). 장치는 모두 시차가 없는 층에 놓이고, 앞면은 게임 면(z = 0) 언저리에 있다.
#
# 부르는 곳은 둘이다.
#   방을 굽는 스크립트   Devices.new(kit).place(map) 한 줄로 그 방의 붙박이 장치를 모두 제자리에 놓는다. 방의 빛과 그림자를 받는다.
#   DeviceBake.gd        움직이거나 상태가 바뀌는 장치를 한 조각씩 찍는다. 무엇을 찍을지는 맨 아래 sheet() 에 적는다.
# 붙박이에는 방을 굽는 셰이더가 아는 도형(Kit.S)과 재질(Kit.M)만 쓴다. D, X, J 는 따로 찍는 조각에만 쓴다.
#
# 색의 약속(docs/design/art_direction.md): 노랑은 움직이는 발판과 그 레일의 끝에만, 바랜 흰 칠은 밟는 끝에, 붉은색은 위험에 쓴다.
# 밟을 수 없는 것의 윗면은 검게(DULL, grease) 둔다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")

enum D { RBOX = 40, RCYL, VAN, TYRE, GEM, CROSS, TORUS, SHEET, SHARD, SPRING, BAG }     # device_shape.comp
enum X { GLASS = 40, COAT, CHROME, PLASTIC, CRYSTAL, CATCH }                       # device.comp 의 재질
enum J { BULLET = 40, DENT, STAR, SCRAPE, SCORCH, TREAD, SEAM, POCK }                    # device.comp 의 얼룩

const SAFETY: Color = Color(0.80, 0.38, 0.014)      # 움직이는 발판의 노랑
const LIP: Color = Color(0.56, 0.545, 0.505)        # 밟는 끝의 바랜 흰 칠
const DANGER: Color = Color(0.27, 0.060, 0.022)     # 위험을 알리는 붉은 칠
const INK: Color = Color(0.022, 0.022, 0.023)
const WARM: Color = Color(1.0, 0.68, 0.26)          # 나가는 문의 불빛
const DULL: Dictionary = {"tint": Color(0.028, 0.028, 0.029), "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)}
const RAIL_Z: float = -22.0

var k: RefCounted = null
var p: RefCounted = null
var group: int = 1             # 장치에 달린 등이 속할 빛 묶음
var lamps: bool = true         # 끄면 등을 켜지 않는다(실행 중에 켜고 끄는 등은 구우면 안 된다)

func _init(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)

static func lin(r: float, g: float, b: float) -> Color:
	return Color(r, g, b).srgb_to_linear()

# ── 자주 쓰는 조각 ─────────────────────────────────────────

func _paint(lo: Vector3, hi: Vector3, tint: Color, wear: float = 0.45, r: float = 0.6, b: Vector4 = Vector4(0.8, 0.4, 0.0, 0.0), more: Dictionary = {}) -> void:
	var o: Dictionary = {"tint": tint, "wear": wear, "r": r, "b": b}
	o.merge(more, true)
	k.block(lo, hi, Kit.M.PAINT, o)

func _black(lo: Vector3, hi: Vector3) -> void:
	k.block(lo, hi, Kit.M.PLAIN, DULL)

# z 를 축으로 하는 원기둥(볼트 머리, 바퀴 축, 단추)
func _peg(at: Vector3, r: float, half: float, mat: int, o: Dictionary = {}) -> void:
	var opt: Dictionary = {"rot": Vector3(90.0, 0.0, 0.0), "r": 0.4}
	opt.merge(o, true)
	k.put(Kit.S.CYL, at, Vector3(r, half, r), mat, opt)

func _rod(a: Vector3, b: Vector3, r: float, tint: Color = Parts.BARE, mat: int = Kit.M.STEEL, o: Dictionary = {}) -> void:
	var opt: Dictionary = {"tint": tint, "r": 0.3, "b": Vector4(0.2, 0.0, 0.0, 0.0)}
	opt.merge(o, true)
	k.bar(Kit.S.CYL, a, b, r, r, mat, opt)

# 둘레에 볼트를 박은 네모
func _bolts(x0: float, x1: float, y0: float, y1: float, z: float, nx: int, ny: int, r: float = 1.1, tint: Color = Parts.STEEL_L) -> void:
	for i in nx:
		for j in ny:
			if i > 0 and i < nx - 1 and j > 0 and j < ny - 1:
				continue
			var at := Vector3(lerpf(x0, x1, float(i) / maxf(1.0, float(nx - 1))), lerpf(y0, y1, float(j) / maxf(1.0, float(ny - 1))), z)
			_peg(at, r, 0.7, Kit.M.PAINT, {"tint": tint * 1.1, "wear": 0.72, "b": Vector4(0.9, 0.0, 0.0, 0.0)})

# 밟는 끝. 앞 모서리에 바랜 흰 칠을 두른다.
func lip(x0: float, x1: float, y: float, thick: float, z: float, shine: float = 0.18, back: float = 0.0) -> void:
	k.block(Vector3(x0, y - 0.1, back), Vector3(x1, y + thick, z), Kit.M.PAINT, {"tint": LIP, "wear": 0.46, "r": 0.9, "b": Vector4(0.5, 0.0, shine, 0.0)})

# ── 나가는 문 ──────────────────────────────────────────────
# 옆으로 밀려 열린 두꺼운 미닫이문. 쇠 문틀과 그 위의 구동함, 안쪽 벽의 손잡이, 천장의 등, 켜진 표지가 있다.
# x 는 목표 자리의 가운데, foot 은 발을 딛는 높이. 문틀은 폭 78, 열린 자리는 60 x 150 이다(판정 폭 안).
# deep 은 안쪽 벽까지의 깊이. 방의 벽에 뚫은 자리가 있으면 그 깊이에 맞춘다.

func exit_door(x: float, foot: float, deep: float = 96.0, sign_half: float = 37.0) -> void:
	if sign_half > 0.0:
		exit_sign(x, foot, sign_half)
	var z: float = -14.0
	var back: float = z - deep
	var top: float = foot - 150.0
	var inner := Color(0.235, 0.225, 0.205)
	# 안쪽. 접어 만든 판을 잇댄 벽과 허리 높이의 손잡이, 발에 닳은 아래 판
	k.block(Vector3(x - 32.0, top - 8.0, back - 8.0), Vector3(x + 32.0, foot + 2.0, back), Kit.M.PAINT,
		{"shape": Kit.S.WAVE, "tint": inner, "wear": 0.36, "r": 0.4, "a": Vector4(21.4, 0.9, 0.0, 0.0), "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 311})
	_paint(Vector3(x - 32.0, foot - 24.0, back), Vector3(x + 32.0, foot, back + 1.6), Parts.STEEL_L * 0.8, 0.62)
	_rod(Vector3(x - 31.0, foot - 44.0, back + 7.0), Vector3(x + 31.0, foot - 44.0, back + 7.0), 1.7, Parts.BARE * 0.8)
	for dx in [-20.0, 20.0]:
		_rod(Vector3(x + float(dx), foot - 44.0, back + 7.0), Vector3(x + float(dx), foot - 42.0, back), 1.0, Parts.BARE * 0.6)
	k.mark(Kit.K.SCUFF, Vector3(x, foot - 58.0, back), Vector2(26.0, 22.0), Kit.F.WALL, Color(0.10, 0.092, 0.080), 0.55)
	k.mark(Kit.K.RUN, Vector3(x + 8.0, top + 60.0, back), Vector2(22.0, 56.0), Kit.F.WALL, Color(0.11, 0.096, 0.078), 0.55, Vector4(8.0, 0.0, 0.0, 0.0))
	for s in [-1.0, 1.0]:
		_paint(Vector3(x + 31.0 * float(s) - 1.0, top - 8.0, back), Vector3(x + 31.0 * float(s) + 1.0, foot, z - 16.0), inner * 0.8, 0.4)
	_paint(Vector3(x - 32.0, top - 9.0, back), Vector3(x + 32.0, top - 5.0, z - 12.0), inner * 0.7, 0.3)
	_paint(Vector3(x - 32.0, foot, back), Vector3(x + 32.0, foot + 5.0, z - 10.0), Parts.STEEL_L * 0.7, 0.60, 0.4, Vector4(0.7, 0.0, 0.0, 0.0))
	# 밀려 들어간 문짝의 끝. 두꺼운 고무를 물고 있고 손잡이가 달렸다
	_paint(Vector3(x - 32.0, top - 6.0, z - 27.0), Vector3(x - 20.5, foot - 1.0, z - 20.0), Color(0.270, 0.270, 0.255), 0.55, 0.8, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 97})
	k.block(Vector3(x - 21.0, top - 6.0, z - 26.0), Vector3(x - 18.2, foot - 1.0, z - 21.0), Kit.M.RUBBER, {"tint": Parts.BLACK, "r": 1.1})
	k.block(Vector3(x - 26.4, foot - 84.0, z - 20.0), Vector3(x - 24.4, foot - 58.0, z - 17.0), Kit.M.STEEL, {"tint": Parts.BARE, "r": 0.9})
	for y in [foot - 82.0, foot - 60.0]:
		_peg(Vector3(x - 25.4, float(y), z - 18.6), 1.7, 1.6, Kit.M.STEEL, {"tint": Parts.BARE * 0.8})
	# 문틀. 접은 철판 기둥에 볼트를 박았고 아래쪽은 짐에 부딪혀 닳았다
	for s in [-1.0, 1.0]:
		var cx: float = x + 34.6 * float(s)
		_paint(Vector3(cx - 4.6, top - 2.0, z - 22.0), Vector3(cx + 4.6, foot, z), Parts.STEEL_L, 0.56, 1.0, Vector4(0.9, 0.0, 0.0, 0.0), {"seed": 40 + int(s), "takes": true})
		_paint(Vector3(cx + 3.0 * float(s) - 0.9, top - 2.0, z), Vector3(cx + 3.0 * float(s) + 0.9, foot, z + 1.6), Parts.STEEL_L * 0.9, 0.62, 0.5)
		_paint(Vector3(cx - 5.2, foot - 27.0, z - 21.0), Vector3(cx + 5.2, foot, z + 1.2), Parts.STEEL * 0.9, 0.74, 0.7)
		for i in 5:
			_peg(Vector3(cx - 0.9 * float(s), foot - 38.0 - 26.0 * float(i), z + 0.4), 1.15, 0.7, Kit.M.PAINT, {"tint": Parts.STEEL_L * 1.1, "wear": 0.72, "b": Vector4(1.0, 0.0, 0.0, 0.0)})
		k.mark(Kit.K.SCUFF, Vector3(cx, foot - 60.0, z), Vector2(5.0, 26.0), Kit.F.WALL, Color(0.42, 0.41, 0.39), 0.6)
	# 위의 구동함. 문을 미는 전동기와 벨트가 들었다. 윗면은 때에 절어 검다
	_paint(Vector3(x - 41.0, top - 13.0, z - 26.0), Vector3(x + 41.0, top, z + 3.4), Parts.STEEL_L * 0.92, 0.50, 1.2, Vector4(0.9, 0.0, 0.0, 1.0), {"seed": 77, "takes": true})
	_paint(Vector3(x - 40.0, top - 1.2, z - 20.0), Vector3(x + 40.0, top + 1.8, z + 1.4), Parts.STEEL * 0.7, 0.5, 0.5)
	_paint(Vector3(x + 16.0, top - 10.6, z + 3.0), Vector3(x + 36.0, top - 3.0, z + 4.4), Parts.STEEL_L * 0.8, 0.5, 0.4)
	for i in 5:
		_black(Vector3(x + 18.5 + 3.4 * float(i), top - 9.0, z + 4.0), Vector3(x + 19.9 + 3.4 * float(i), top - 4.6, z + 4.6))
	_bolts(x - 38.0, x + 11.0, top - 10.6, top - 3.4, z + 3.6, 4, 2, 1.0)
	# 오른쪽 문틀의 부르는 단추
	_paint(Vector3(x + 31.0, foot - 82.0, z), Vector3(x + 38.4, foot - 66.0, z + 2.6), Parts.STEEL * 0.8, 0.5, 0.7)
	_peg(Vector3(x + 34.7, foot - 71.0, z + 3.0), 1.7, 0.9, Kit.M.STEEL, {"tint": Parts.BARE})
	k.put(Kit.S.BOX, Vector3(x + 34.7, foot - 78.0, z + 2.8), Vector3(2.0, 0.9, 0.3), Kit.M.GLOW, {"tint": Color(1.0, 0.72, 0.34), "b": Vector4(1.4, 0.0, 0.0, 0.0), "r": 0.1})
	# 문턱. 눈물 무늬 철판이 문틀 사이에 깔려 있다
	_paint(Vector3(x - 38.0, foot - 0.4, z - 24.0), Vector3(x + 38.0, foot + 2.6, z + 9.0), Parts.STEEL_L * 0.8, 0.72, 0.6, Vector4(0.7, 0.0, 0.0, 0.0))
	# 안쪽 천장의 등
	_paint(Vector3(x - 23.0, top - 5.0, back + 22.0), Vector3(x + 23.0, top + 1.0, back + 34.0), Parts.STEEL * 0.8, 0.3)
	k.put(Kit.S.BOX, Vector3(x, top + 1.8, back + 28.0), Vector3(20.0, 1.0, 4.4), Kit.M.GLOW, {"tint": Color(1.0, 0.72, 0.34), "b": Vector4(7.0, 0.0, 0.0, 0.0), "r": 0.2})
	if lamps:
		k.rect_light(Vector3(x, top + 3.2, back + 28.0), Vector3(21.0, 0.0, 0.0), Vector3(0.0, 0.0, 8.0), Vector3(0.0, 1.0, 0.10), Color(1.0, 0.66, 0.30), 62.0, 74.0, 89.0, group)

# 문 위에 걸린 켜진 표지. 두 팔로 구동함에 달려 있다. 글자는 게임이 말에 맞춰 쓴다(BakedRoom.exit_sign, StageProps.exit_door).
func exit_sign(x: float, foot: float, half: float = 37.0) -> void:
	var z: float = -14.0
	var top: float = foot - 150.0
	for dx in [-24.0, 24.0]:
		_rod(Vector3(x + float(dx), top - 19.0, z - 4.0), Vector3(x + float(dx), top - 11.0, z - 6.0), 1.5, Parts.STEEL * 0.8, Kit.M.PAINT)
	_paint(Vector3(x - half, foot - 195.0, z - 10.0), Vector3(x + half, foot - 167.0, z + 4.0), Parts.STEEL * 0.9, 0.42, 1.0, Vector4(0.7, 0.0, 0.0, 1.0), {"seed": 12})
	k.put(Kit.S.BOX, Vector3(x, foot - 181.0, z + 4.4), Vector3(half - 4.0, 10.0, 0.6), Kit.M.GLOW, {"tint": WARM, "b": Vector4(1.1, 0.0, 0.0, 0.0), "r": 0.3})

# ── 이동 발판과 레일 ───────────────────────────────────────
# 발판은 앞 모서리 전체가 안전 노랑이고 양 끝에 노랑과 검정 빗금판이 있다. 봉 두 줄을 바퀴로 문다.
# x, y 는 발판 가운데이고 밟는 면은 12 위, 두께는 24 다.

func deck(x: float, cy: float, w: float) -> void:
	var half: float = w * 0.5
	var y: float = cy - 12.0
	var x0: float = x - half
	var x1: float = x + half
	k.block(Vector3(x0, y + 0.3, -34.0), Vector3(x1, y + 3.0, 0.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.030, 0.030), "r": 0.6, "b": Vector4(0.0, 0.0, 0.0, 1.0), "takes": true, "seed": 5})
	k.mark(Kit.K.SCUFF, Vector3(x, y + 0.3, -22.0), Vector2(half - 6.0, 10.0), Kit.F.TOP, Color(0.060, 0.058, 0.055), 0.5)
	# 앞 보. 위아래 날개가 있는 홈강이다
	k.block(Vector3(x0, y + 2.0, 0.0), Vector3(x1, y + 21.0, 3.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.30, "wear": 0.24, "r": 0.5, "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true, "seed": 6})
	k.block(Vector3(x0, y, -12.0), Vector3(x1, y + 4.6, 6.5), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.46, "r": 0.9, "b": Vector4(0.5, 0.0, 0.22, 0.0), "takes": true, "seed": 7})
	k.mark(Kit.K.SCUFF, Vector3(x, y, -3.0), Vector2(half * 0.7, 7.0), Kit.F.TOP, Color(0.060, 0.052, 0.040), 0.45)
	k.block(Vector3(x0, y + 20.6, 1.0), Vector3(x1, y + 24.0, 6.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.36, "wear": 0.32, "r": 0.7, "b": Vector4(0.9, 0.0, 0.0, 0.0), "seed": 8})
	for s in [-1.0, 1.0]:
		var ex: float = x + (half - 12.0) * float(s)
		k.block(Vector3(ex - 12.0, y + 4.6, 2.0), Vector3(ex + 12.0, y + 24.0, 6.2), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.45, "r": 0.6, "b": Vector4(0.6, 0.0, 0.22, 0.0), "takes": true, "seed": 9 + int(s)})
		k.mark(Kit.K.HAZARD, Vector3(ex, y + 14.6, 6.2), Vector2(13.0, 10.0), Kit.F.WALL, INK, 1.0, Vector4(11.0, float(s), 0.0, 0.0))
		# 봉을 무는 바퀴의 굴대집
		for ring in [[6.8, 5.0, Parts.BARE * 0.55, 0.03], [4.9, 5.4, Parts.BLACK, 0.0], [2.3, 6.6, Parts.BARE * 0.65, 0.04]]:
			_peg(Vector3(x + 15.0 * float(s), y + 13.0, float(ring[1]) - 1.0), float(ring[0]), 1.0, Kit.M.PAINT, {"tint": ring[2], "wear": 0.4, "r": 0.5, "b": Vector4(0.5, 0.0, float(ring[3]), 0.0)})
	for dx in [-52.0, -34.0, 34.0, 52.0]:
		if absf(float(dx)) < half - 26.0:
			k.block(Vector3(x + float(dx) - 0.8, y + 4.0, 2.5), Vector3(x + float(dx) + 0.8, y + 21.0, 5.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.36, "wear": 0.25, "r": 0.3, "b": Vector4(0.8, 0.0, 0.0, 0.0)})

# 이동 발판이 타는 레일. from 과 to 는 발판 가운데가 오가는 두 점, w 는 발판의 폭. 가로로 가는 것과 세로로 가는 것이 있다.
# 봉은 빛을 먹는 검은색이라 밟을 수 있는 자리로 보이지 않는다. 노란 멈춤쇠가 어디까지 가는지 알려 준다.
func platform_rail(from: Vector2, to: Vector2, w: float) -> void:
	var d: Vector2 = (to - from).normalized()
	if d == Vector2.ZERO:
		return
	if d.x < 0.0 or (d.x == 0.0 and d.y < 0.0):
		var t: Vector2 = from
		from = to
		to = t
		d = -d
	var along: float = w * 0.5 if absf(d.x) > 0.5 else 12.0      # 발판이 멈춤쇠에 닿는 거리
	var a: Vector2 = from - d * (along + 1.0) + Vector2(0.0, 4.6)     # 뒤로 물러난 만큼 낮춰야 화면에서 발판 두께의 가운데를 지난다
	var b: Vector2 = to + d * (along + 1.0) + Vector2(0.0, 4.6)
	var n := Vector2(-d.y, d.x)
	for s in [-4.6, 4.6]:
		var o: Vector2 = n * float(s)
		k.bar(Kit.S.CYL, _v(a - d * 8.0 + o, RAIL_Z), _v(b + d * 8.0 + o, RAIL_Z), 1.6, 1.6, Kit.M.PLAIN, DULL)
	var many: int = maxi(2, int(round((b - a).length() / 104.0)))
	for i in many:
		rail_tie(a.lerp(b, (float(i) + 0.5 + 0.12 * sin(float(i) * 2.4)) / float(many)), d)
	rail_end(a, -d)
	rail_end(b, d)

# 봉 두 줄의 한 토막. 아직 굽지 않은 방에서 이어 붙여 쓴다.
func rail_rods(x: float, y: float, w: float) -> void:
	for s in [-4.6, 4.6]:
		k.bar(Kit.S.CYL, Vector3(x - w, y + 4.6 + float(s), RAIL_Z), Vector3(x + w, y + 4.6 + float(s), RAIL_Z), 1.6, 1.6, Kit.M.PLAIN, DULL)

func _v(q: Vector2, z: float) -> Vector3:
	return Vector3(q.x, q.y, z)

# 두 봉을 묶어 뒤의 받침에 거는 짧은 쇠
func rail_tie(at: Vector2, d: Vector2) -> void:
	var t: Vector3 = _v(d.abs() * 1.5 + Vector2(-d.y, d.x).abs() * 7.0, 1.7)
	k.put(Kit.S.BOX, _v(at, RAIL_Z - 0.7), t, Kit.M.PLAIN, DULL)

# 발판이 닿아 서는 멈춤쇠. 검은 고무를 물린 노란 쇳덩이다. d 는 레일의 바깥쪽.
func rail_end(at: Vector2, d: Vector2) -> void:
	var turn: float = 90.0 if absf(d.x) > 0.5 else 0.0
	k.put(Kit.S.CYL, _v(at + d * 2.4, RAIL_Z), Vector3(5.0, 2.4, 5.0), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, turn), "tint": Color(0.030, 0.030, 0.031), "r": 1.4})
	var c: Vector2 = at + d * 10.5
	var h: Vector2 = d.abs() * 6.0 + Vector2(-d.y, d.x).abs() * 8.5
	k.put(Kit.S.BOX, _v(c, RAIL_Z), _v(h, 7.0), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.38, "r": 1.2, "b": Vector4(0.6, 0.0, 0.20, 0.0), "seed": 23})
	_peg(_v(c, RAIL_Z + 7.4), 2.4, 0.9, Kit.M.PAINT, {"tint": Parts.BLACK, "wear": 0.2})

# ── 부서지는 엄폐물 ────────────────────────────────────────
# dmg 는 맞은 횟수, hp 는 처음 내구. 그림은 판정 상자(w x h)를 채운다. 원점은 바닥 가운데.
# 맞을 때마다 같은 자리에 흠이 하나씩 더해진다. 흠이 없던 자리의 칠과 때는 단계가 바뀌어도 그대로다.

func cover(x: float, foot: float, w: float, h: float, style: String, dmg: int, hp: int) -> void:
	var hurt: float = clampf(float(dmg) / maxf(1.0, float(hp - 1)), 0.0, 1.0)
	match style:
		"container":
			_container(x, foot, w, h, dmg, hurt)
		"barricade":
			_barricade(x, foot, w, h, dmg, hurt)
		_:
			_van(x, foot, w, h, dmg, hurt)

# 탄구멍. 자리는 황금비로 흩뿌린다. 한 방에 셋씩 늘어난다.
func _holes(x: float, foot: float, w: float, h: float, z: float, dmg: int, shift: float, big: float = 1.0) -> void:
	for i in dmg * 3:
		var at := Vector3(x + lerpf(-w * 0.41, w * 0.41, fposmod(shift + float(i) * 0.618, 1.0)), foot + lerpf(-h * 0.84, -h * 0.24, fposmod(shift * 3.1 + float(i) * 0.755, 1.0)), z)
		var r: float = (1.35 + 0.75 * fposmod(float(i) * 0.37 + shift, 1.0)) * big
		k.mark(J.BULLET, at, Vector2(r * 4.0, r * 4.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4.ZERO, 37.0 * float(i))

# 작은 정비 승합차. 짐칸 옆면이 이쪽을 보고 있고, 지붕 짐받이의 앞 모서리에 바랜 흰 칠이 있다.
func _van(x: float, foot: float, w: float, h: float, dmg: int, hurt: float) -> void:
	var L: float = w * 0.5 - 1.0
	var sill: float = foot - 11.0
	var top: float = foot - h + 8.6
	var hy: float = (sill - top) * 0.5
	var belt: float = top + hy
	var hz: float = 21.0
	var arm: float = 19.0
	var open: float = clampf((hurt - 0.45) * 2.0, 0.0, 1.0)       # 유리가 빠진 정도
	var coat := Color(0.5, 0.5, 0.5)
	var c := Vector3(x, (sill + top) * 0.5, -hz)
	var from: int = k._p.size()
	k.put(D.VAN, c, Vector3(L, hy, hz), X.COAT, {"tint": coat, "wear": 0.22 + 0.14 * hurt, "r": 1.0, "b": Vector4(0.7, 0.3, 0.0, 0.0), "takes": true, "seed": 131, "a": Vector4(0.0, open, 13.2, arm)})
	# 속. 유리가 빠지면 좌석 등받이가 보인다
	_black(Vector3(x - L + 6.0, top + 4.0, -hz * 2.0 + 4.0), Vector3(x + L - 10.0, sill - 2.0, -22.0))
	k.put(D.RBOX, Vector3(x + L - 25.0, belt - 7.0, -19.0), Vector3(4.6, 10.0, 6.0), X.PLASTIC, {"tint": Color(0.034, 0.034, 0.036), "r": 2.4})
	if open < 0.99:
		k.put(D.VAN, c, Vector3(L, hy, hz), X.GLASS, {"tint": Color(0.030, 0.036, 0.041), "r": 1.0, "a": Vector4(1.0, open, 13.2, arm), "seed": 57, "takes": true})
	var glass := Vector3(x + L - 21.0, top + hy * 0.52, 0.0)
	if hurt > 0.0:
		k.mark(J.STAR, glass + Vector3(2.0, -1.0, 0.0), Vector2(17.0, 17.0), Kit.F.WALL, Color.WHITE, minf(1.0, 0.65 + hurt), Vector4(13.0, 0.0, 0.0, 0.0))
	# 밑. 뼈대와 바퀴
	_black(Vector3(x - L + 4.0, sill - 6.0, -hz * 2.0 + 2.0), Vector3(x + L - 4.0, foot - 5.5, -9.0))
	for s in [-1.0, 1.0]:
		var flat: float = 2.8 if hurt > 0.6 and s > 0.0 else 0.0
		var wc := Vector3(x + (L - arm) * float(s), foot - 10.0 + flat, -5.6)
		k.put(D.TYRE, wc, Vector3(10.0, 10.0, 5.4), Kit.M.RUBBER, {"tint": Color(0.024, 0.024, 0.025), "r": 2.2, "a": Vector4(6.2, flat, 0.0, 0.0)})
		k.put(Kit.S.SHEAVE, wc + Vector3(0.0, 0.0, 1.0), Vector3(6.6, 6.6, 3.0), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.72, "wear": 0.52, "r": 0.3, "a": Vector4(1.2, 0.9, 2.4, 6.0), "b": Vector4(1.0, 0.0, 0.0, 0.0)})
		k.put(D.RCYL, wc + Vector3(0.0, 0.0, 3.4), Vector3(1.9, 1.3, 1.9), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.STEEL_L, "r": 0.8})
	# 앞뒤 범퍼와 문턱의 고무
	for s in [-1.0, 1.0]:
		k.put(D.RBOX, Vector3(x + (L - 3.6) * float(s), sill - 1.8, -hz), Vector3(4.6, 3.6, hz + 0.9), X.PLASTIC, {"tint": Color(0.040, 0.041, 0.043), "r": 1.7, "seed": 60 + int(s)})
	k.put(D.RBOX, Vector3(x, sill - 0.6, -hz), Vector3(L - arm - 14.4, 1.7, hz - 0.6), X.PLASTIC, {"tint": Color(0.032, 0.033, 0.034), "r": 0.8})
	# 앞등과 뒷등. 꺼져 있다
	if hurt < 0.8:
		k.put(D.RBOX, Vector3(x + L - 2.6, belt + 8.0, -3.6), Vector3(2.6, 3.6, 2.7), X.GLASS, {"tint": Color(0.34, 0.35, 0.33), "r": 1.3})
	else:
		_black(Vector3(x + L - 5.0, belt + 4.6, -6.0), Vector3(x + L - 0.6, belt + 11.6, -1.2))
	k.put(D.RBOX, Vector3(x - L + 1.5, belt + 9.0, -3.2), Vector3(1.9, 5.4, 2.6), X.GLASS, {"tint": Color(0.135, 0.012, 0.009), "r": 0.9})
	# 손잡이, 옆거울, 기름 넣는 뚜껑, 미닫이문의 걸쇠
	k.put(D.RBOX, Vector3(x + L - 31.0, belt + 6.0, 0.7), Vector3(3.4, 1.1, 1.0), X.PLASTIC, {"tint": Color(0.026, 0.026, 0.027), "r": 0.7})
	k.put(D.RBOX, Vector3(x - 4.6, belt + 6.0, 0.7), Vector3(3.0, 1.1, 1.0), X.PLASTIC, {"tint": Color(0.026, 0.026, 0.027), "r": 0.7})
	if hurt < 0.4:
		k.put(D.RBOX, Vector3(x + L - 7.4, belt - 3.4, 1.4), Vector3(2.3, 4.0, 2.6), X.PLASTIC, {"tint": Color(0.030, 0.030, 0.032), "r": 1.2})
	else:
		_rod(Vector3(x + L - 7.0, belt - 1.0, -2.0), Vector3(x + L - 6.0, belt + 1.4, 1.8), 0.7, Parts.BLACK, Kit.M.RUBBER)
	k.put(D.RBOX, Vector3(x - L + 14.0, belt + 10.6, -0.9), Vector3(3.4, 3.4, 0.9), X.COAT, {"tint": coat * 0.97, "wear": 0.40, "r": 0.7, "takes": true, "seed": 90, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	# 지붕의 짐받이. 낙숫물받이에 다리를 물리고 철판을 깔았다. 여기에 올라설 수 있다
	for dx in [-L + 8.0, -L * 0.36, L * 0.18, L - 15.0]:
		_paint(Vector3(x + float(dx) - 1.3, foot - h + 2.6, -3.4), Vector3(x + float(dx) + 1.3, top + 3.4, -1.0), Parts.STEEL_L * 0.8, 0.5, 0.4, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 73})
		_paint(Vector3(x + float(dx) - 2.4, top + 1.6, -4.0), Vector3(x + float(dx) + 2.4, top + 4.0, 0.0), Parts.STEEL_L * 0.8, 0.6, 0.5, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 74})
	_paint(Vector3(x - w * 0.5 + 0.5, foot - h + 0.3, -26.0), Vector3(x + w * 0.5 - 0.5, foot - h + 2.2, 0.4), Color(0.046, 0.047, 0.047), 0.60, 0.4, Vector4(0.6, 0.0, 0.0, 0.6), {"takes": true, "seed": 71})
	k.mark(J.TREAD, Vector3(x, foot - h + 0.3, -13.0), Vector2(w * 0.5, 13.0), Kit.F.TOP, Color.WHITE, 1.0, Vector4(4.6, 0.0, 0.0, 0.0))
	k.put(D.RBOX, Vector3(x, foot - h + 1.8, -0.2), Vector3(w * 0.5, 1.9, 2.0), Kit.M.PAINT, {"tint": LIP, "wear": 0.46, "r": 0.7, "b": Vector4(0.5, 0.0, 0.16, 0.0), "takes": true, "seed": 72})
	# 아래로 갈수록 튄 흙과 물때
	k.mark(Kit.K.SPLASH, Vector3(x, sill - 7.0, 0.0), Vector2(L, 10.0), Kit.F.WALL, Color(0.105, 0.092, 0.074), 0.75)
	k.mark(Kit.K.RUN, Vector3(x - L * 0.45, belt + 6.0, 0.0), Vector2(L * 0.5, 17.0), Kit.F.WALL, Color(0.13, 0.105, 0.080), 0.45, Vector4(6.0, 0.0, 0.0, 0.0))
	# 맞은 자국
	_holes(x, foot, w, h - 9.0, -1.0, dmg, 0.31, 1.0)
	if hurt > 0.3:
		k.mark(J.DENT, Vector3(x - L * 0.42, belt - 4.0, 0.0), Vector2(19.0, 15.0), Kit.F.WALL, Color.WHITE, 0.8, Vector4(4.0, 1.3, 0.0, 0.0))
		k.mark(J.SCRAPE, Vector3(x - 4.0, belt + 8.0, 0.0), Vector2(22.0, 3.6), Kit.F.WALL, Color(0.42, 0.40, 0.37), 0.9, Vector4(1.4, 0.8, 0.0, 0.0), 4.0)
	if hurt > 0.6:
		k.mark(J.DENT, Vector3(x + L - 20.0, belt + 12.0, 0.0), Vector2(16.0, 13.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4(5.0, 1.8, 0.0, 0.0))
		k.mark(J.SCORCH, Vector3(x + L - 8.0, belt + 8.0, 0.0), Vector2(24.0, 22.0), Kit.F.WALL, Color.WHITE, 0.85)
		k.mark(J.SCORCH, glass + Vector3(-6.0, -16.0, 0.0), Vector2(18.0, 10.0), Kit.F.WALL, Color.WHITE, 0.7)
		_sag(from, Vector3(x - (L - arm), foot, 0.0), 1.9)

# 이미 놓은 도형들을 한 점 둘레로 기울인다. 바람 빠진 바퀴 쪽으로 차체가 주저앉을 때 쓴다. 지붕의 짐받이와 바퀴는 그대로 둔다.
func _sag(from: int, pivot: Vector3, deg: float) -> void:
	var q := Quaternion(Vector3(0.0, 0.0, 1.0), deg_to_rad(deg))
	for i in range(from, k._p.size()):
		var e: Dictionary = k._p[i]
		if int(e["s"]) == D.TYRE or int(e["s"]) == Kit.S.SHEAVE or int(e["s"]) == D.RCYL or int(e["seed"]) in [71, 72, 73]:
			continue
		e["at"] = pivot + q * ((e["at"] as Vector3) - pivot)
		e["q"] = q * (e["q"] as Quaternion)

# 두 층으로 쌓은 작은 적재함. 문짝이 있는 끝이 이쪽을 보고 있고, 네 귀의 쇠뭉치끼리 물려 있다.
func _container(x: float, foot: float, w: float, h: float, dmg: int, hurt: float) -> void:
	var tall: float = (h - 3.0) * 0.5
	_unit(x, foot, w, tall, Color(0.5, 0.5, 0.5), X.COAT, 200, hurt, false)
	_unit(x, foot - tall - 3.0, w, tall, Color(0.5, 0.5, 0.5) * 0.92, X.COAT, 260, hurt, true)
	for s in [-1.0, 1.0]:
		_paint(Vector3(x + (w * 0.5 - 6.0) * float(s) - 2.4, foot - tall - 3.4, -6.0), Vector3(x + (w * 0.5 - 6.0) * float(s) + 2.4, foot - tall + 0.4, -1.0), Parts.STEEL_L, 0.6)
	_black(Vector3(x - w * 0.5 + 3.0, foot - tall - 3.4, -40.0), Vector3(x + w * 0.5 - 3.0, foot - tall + 0.4, -8.0))
	# 밟는 지붕. 앞 모서리에 바랜 흰 칠이 있다
	_paint(Vector3(x - w * 0.5 + 1.0, foot - h + 0.3, -34.0), Vector3(x + w * 0.5 - 1.0, foot - h + 3.0, 0.0), Color(0.050, 0.051, 0.050), 0.55, 0.4, Vector4(0.9, 0.0, 0.0, 0.6), {"takes": true, "seed": 281})
	k.mark(Kit.K.SCUFF, Vector3(x, foot - h + 0.3, -14.0), Vector2(w * 0.4, 12.0), Kit.F.TOP, Color(0.11, 0.105, 0.095), 0.5)
	k.put(D.RBOX, Vector3(x, foot - h + 1.9, -0.4), Vector3(w * 0.5, 2.0, 2.2), Kit.M.PAINT, {"tint": LIP, "wear": 0.48, "r": 0.7, "b": Vector4(0.6, 0.0, 0.16, 0.0), "takes": true, "seed": 282})
	k.mark(Kit.K.SPLASH, Vector3(x, foot - 7.0, 0.0), Vector2(w * 0.5, 11.0), Kit.F.WALL, Color(0.105, 0.092, 0.074), 0.7)
	_holes(x, foot, w, h, -3.4, dmg, 0.17, 1.08)
	if hurt > 0.4:
		k.mark(J.DENT, Vector3(x + w * 0.23, foot - tall * 0.52, -3.0), Vector2(20.0, 22.0), Kit.F.WALL, Color.WHITE, 0.9, Vector4(5.5, 1.6, 0.0, 0.0))
		k.mark(J.SCRAPE, Vector3(x - w * 0.2, foot - tall * 1.42, -3.0), Vector2(21.0, 4.0), Kit.F.WALL, Color(0.40, 0.38, 0.35), 0.9, Vector4(1.6, 0.8, 0.0, 0.0), -7.0)
	if hurt > 0.7:
		k.mark(J.DENT, Vector3(x - w * 0.22, foot - tall * 1.5, -3.0), Vector2(19.0, 20.0), Kit.F.WALL, Color.WHITE, 0.9, Vector4(5.0, 1.6, 0.0, 0.0))
		k.mark(J.SCORCH, Vector3(x + w * 0.20, foot - tall * 1.3, -3.0), Vector2(30.0, 34.0), Kit.F.WALL, Color.WHITE, 0.85)
		k.mark(J.SCORCH, Vector3(x - w * 0.30, foot - 8.0, -3.0), Vector2(22.0, 16.0), Kit.F.WALL, Color.WHITE, 0.7)

# 적재함 하나의 문 쪽. 문짝 둘, 잠금 봉 넷, 경첩, 네 귀의 쇠뭉치.
func _unit(x: float, foot: float, w: float, tall: float, tint: Color, mat: int, seed_: int, hurt: float, upper: bool) -> void:
	var half: float = w * 0.5
	var y0: float = foot - tall
	var back: float = -40.0
	var paint: Dictionary = {"tint": tint, "wear": 0.27 + 0.10 * hurt, "r": 0.7, "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true, "seed": seed_}
	_black(Vector3(x - half + 3.0, y0 + 2.0, back), Vector3(x + half - 3.0, foot - 2.0, -8.0))
	for s in [-1.0, 1.0]:
		k.block(Vector3(x + (half - 2.6) * float(s) - 2.6, y0 + 3.0, back), Vector3(x + (half - 2.6) * float(s) + 2.6, foot - 3.0, -0.4), mat, paint)
	k.block(Vector3(x - half + 3.0, y0 + 0.2, -7.0), Vector3(x + half - 3.0, y0 + 6.0, -0.8), mat, paint)
	k.block(Vector3(x - half + 3.0, foot - 6.4, back), Vector3(x + half - 3.0, foot, -0.8), mat, paint)
	# 네 귀의 쇠뭉치. 고리를 거는 구멍이 뚫려 있다
	for s in [-1.0, 1.0]:
		for y in [y0 + 3.2, foot - 3.2]:
			var at := Vector3(x + (half - 3.7) * float(s), float(y), -3.6)
			k.put(D.RBOX, at, Vector3(3.7, 3.4, 4.2), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.72, "wear": 0.66, "r": 0.8, "b": Vector4(1.0, 0.0, 0.0, 0.0), "seed": seed_ + 3})
			k.put(D.RBOX, at + Vector3(0.0, 0.0, 4.0), Vector3(1.9, 1.2, 0.5), Kit.M.PLAIN, {"tint": Color(0.006, 0.006, 0.006), "r": 0.4, "takes": false})
	# 문짝
	var dw: float = half - 6.6
	for s in [-1.0, 1.0]:
		var ajar: float = 0.0
		if upper and s > 0.0 and hurt > 0.9:
			ajar = 24.0
		var hinge := Vector3(x + (half - 5.8) * float(s), 0.0, -5.0)
		var turn := Quaternion(Vector3(0.0, 1.0, 0.0), deg_to_rad(ajar * float(s)))
		var put_door: Callable = func(shape: int, at: Vector3, h: Vector3, m: int, o: Dictionary) -> void:
			var opt: Dictionary = o.duplicate()
			var own: Quaternion = opt.get("quat", Quaternion.IDENTITY)
			opt["quat"] = turn * own
			k.put(shape, hinge + turn * (at - Vector3(hinge.x, 0.0, hinge.z)), h, m, opt)
		var cx: float = x + (half - 5.8 - dw * 0.5) * float(s)
		var cy: float = (y0 + foot) * 0.5
		var hh: float = tall * 0.5 - 6.8
		# 가로로 접은 철판
		put_door.call(Kit.S.WAVE, Vector3(cx, cy, -6.0), Vector3(hh, dw * 0.5 - 0.7, 2.0), mat, _with(paint, {"quat": Quaternion(Vector3(0.0, 0.0, 1.0), PI * 0.5), "a": Vector4(13.2, 0.8, 0.0, 0.0), "r": 0.5, "seed": seed_ + 10 + int(s)}))
		for e in [-1.0, 1.0]:
			put_door.call(Kit.S.BOX, Vector3(cx + (dw * 0.5 - 1.7) * float(e), cy, -5.4), Vector3(1.6, hh, 1.9), mat, _with(paint, {"r": 0.4, "seed": seed_ + 14}))
			put_door.call(Kit.S.BOX, Vector3(cx, cy + (hh - 1.4) * float(e), -5.4), Vector3(dw * 0.5 - 0.6, 1.5, 1.9), mat, _with(paint, {"r": 0.4, "seed": seed_ + 15}))
		# 잠금 봉 둘. 위아래의 쇠고리에 걸리고 가운데에 손잡이가 있다
		for q in [0.30, 0.74]:
			var rx: float = x + (half - 5.8 - dw * float(q)) * float(s)
			var bent: bool = upper == false and s > 0.0 and hurt > 0.6 and q < 0.5
			var galv: Dictionary = {"tint": Parts.ZINC * 0.62, "r": 0.3, "b": Vector4(0.12, 0.0, 0.0, 0.0), "seed": seed_ + 20}
			if bent:
				for g in [[-1.0, 9.0], [1.0, -9.0]]:
					put_door.call(Kit.S.CYL, Vector3(rx - 2.0, cy + hh * 0.5 * float(g[0]), -1.6), Vector3(1.15, hh * 0.5 + 2.4, 1.15), Kit.M.GALV, _with(galv, {"quat": Quaternion(Vector3(0.0, 0.0, 1.0), deg_to_rad(float(g[1]) * -0.8))}))
			else:
				put_door.call(Kit.S.CYL, Vector3(rx, cy, -1.8), Vector3(1.15, hh + 3.4, 1.15), Kit.M.GALV, galv)
			for e in [-1.0, 1.0]:
				_paint(Vector3(rx - 2.2, cy + (hh + 3.2) * float(e) - 2.0, -2.6), Vector3(rx + 2.2, cy + (hh + 3.2) * float(e) + 2.0, 0.6), Parts.STEEL_L * 0.8, 0.62, 0.6, Vector4(1.0, 0.0, 0.0, 0.0), {"seed": seed_ + 22})
				put_door.call(Kit.S.BOX, Vector3(rx, cy + hh * 0.46 * float(e), -2.4), Vector3(2.5, 1.4, 1.5), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.8, "wear": 0.6, "r": 0.5, "b": Vector4(1.0, 0.0, 0.0, 0.0)})
			var hy: float = cy + 5.5 + (3.4 if q < 0.5 else 0.0)
			put_door.call(D.RBOX, Vector3(rx + 4.2 * float(s) * (1.0 if q > 0.5 else -1.0), hy, -0.4), Vector3(5.6, 1.1, 0.8), Kit.M.GALV, _with(galv, {"r": 0.6}))
		# 경첩
		for i in 3:
			var hy2: float = lerpf(y0 + 13.0, foot - 13.0, float(i) / 2.0)
			_paint(Vector3(x + (half - 5.4) * float(s) - 2.7, hy2 - 1.7, -4.0), Vector3(x + (half - 5.4) * float(s) + 2.7, hy2 + 1.7, 0.3), Parts.STEEL_L * 0.8, 0.6, 0.5, Vector4(1.0, 0.0, 0.0, 0.0), {"seed": seed_ + 24})
			_rod(Vector3(x + (half - 5.6) * float(s), hy2 - 2.3, 0.5), Vector3(x + (half - 5.6) * float(s), hy2 + 2.3, 0.5), 0.9, Parts.BARE * 0.7)
	# 번호와 승인판
	k.letters("17" if upper else "04", Vector3(x + half * 0.44, y0 + 14.0, -3.0), 8.6, Kit.F.WALL, Color(0.52, 0.51, 0.47), 0.80)
	_paint(Vector3(x - half * 0.60, foot - 21.0, -3.4), Vector3(x - half * 0.60 + 7.4, foot - 16.0, -2.4), Parts.BARE * 0.42, 0.4, 0.2)
	k.mark(Kit.K.RUN, Vector3(x, y0 + tall * 0.42, -3.0), Vector2(half - 6.0, tall * 0.40), Kit.F.WALL, Color(0.12, 0.080, 0.050), 0.55, Vector4(7.0, 0.0, 0.0, 0.0))

static func _with(o: Dictionary, more: Dictionary) -> Dictionary:
	var out: Dictionary = o.duplicate()
	out.merge(more, true)
	return out

# 방벽. 두꺼운 강판을 틀에 용접해 세우고 발에 모래주머니를 눌러 놓았다. 위쪽에 두꺼운 유리를 끼운 틈이 있다.
func _barricade(x: float, foot: float, w: float, h: float, dmg: int, hurt: float) -> void:
	var half: float = w * 0.5
	var top: float = foot - h
	var from := Vector2i(k._p.size(), k._k.size())
	var steel := Color(0.172, 0.184, 0.196)
	var dark := Color(0.112, 0.120, 0.128)
	var slit: float = top + h * 0.235             # 틈의 가운데 높이
	var plate: Dictionary = {"wear": 0.40 + 0.08 * hurt, "r": 0.8, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true}
	# 뒤에서 버티는 빗다리와 바닥판
	for s in [-1.0, 1.0]:
		k.bar(Kit.S.HBEAM, Vector3(x + (half - 10.0) * float(s), top + 22.0, -8.0), Vector3(x + (half - 10.0) * float(s), foot - 3.0, -34.0), 3.4, 3.4, Kit.M.PAINT, {"tint": dark, "wear": 0.4, "a": Vector4(1.0, 1.0, 0.0, 0.0), "r": 0.2})
		_paint(Vector3(x + (half - 5.0) * float(s) - 5.0, foot - 2.6, -36.0), Vector3(x + (half - 5.0) * float(s) + 5.0, foot, 3.0), steel, 0.6, 0.5, Vector4(0.8, 0.0, 0.0, 1.0), {"seed": 301})
	# 기둥. 앞을 보는 날개가 있는 각형강이다
	for s in [-1.0, 1.0]:
		k.block(Vector3(x + (half - 3.4) * float(s) - 3.4, top + 2.0, -6.0), Vector3(x + (half - 3.4) * float(s) + 3.4, foot - 2.0, -0.6), Kit.M.PAINT, _with(plate, {"tint": steel * 1.16, "seed": 310 + int(s)}))
		for i in 4:
			_peg(Vector3(x + (half - 3.4) * float(s), lerpf(top + 11.0, foot - 24.0, float(i) / 3.0), -0.2), 1.5, 0.9, Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.72, "b": Vector4(1.0, 0.0, 0.0, 0.0)})
	# 아래 판과 위 판. 가운데가 비어 있고 위아래로 겹쳐 용접했다
	var y1: float = slit + 6.4
	var mid: float = lerpf(y1, foot, 0.40)
	k.block(Vector3(x - half + 6.4, mid - 1.0, -7.6), Vector3(x + half - 6.4, foot - 3.0, -3.0), Kit.M.PAINT, _with(plate, {"tint": dark * 1.15, "seed": 321}))
	var tilt: float = 0.0 if hurt < 0.75 else 2.6
	k.put(Kit.S.BOX, Vector3(x, (y1 + mid) * 0.5 + 1.0, -4.0 + tilt * 0.4), Vector3(half - 6.0, (mid - y1) * 0.5 + 2.0, 2.2), Kit.M.PAINT, _with(plate, {"tint": steel, "seed": 322, "rot": Vector3(tilt * 1.5, 0.0, -tilt)}))
	k.block(Vector3(x - half + 6.4, top + 2.6, -7.0), Vector3(x + half - 6.4, slit - 5.6, -2.4), Kit.M.PAINT, _with(plate, {"tint": steel * 0.92, "seed": 323}))
	k.mark(J.SEAM, Vector3(x, mid + 2.8, -3.0), Vector2(half - 7.0, 1.9), Kit.F.WALL, Color(0.17, 0.155, 0.14), 0.55)
	k.mark(J.SEAM, Vector3(x, slit - 6.6, -2.4), Vector2(half - 7.0, 1.7), Kit.F.WALL, Color(0.17, 0.155, 0.14), 0.45)
	# 틈. 양 끝을 막는 쇠와 두꺼운 유리, 위에 덮은 챙
	for s in [-1.0, 1.0]:
		k.block(Vector3(x + (half - 10.5) * float(s) - 4.4, slit - 6.0, -7.0), Vector3(x + (half - 10.5) * float(s) + 4.4, slit + 7.0, -3.0), Kit.M.PAINT, _with(plate, {"tint": steel * 0.95, "seed": 330 + int(s)}))
	_black(Vector3(x - half + 7.0, slit - 7.0, -16.0), Vector3(x + half - 7.0, slit + 8.0, -14.0))
	var gw: float = half - 15.4
	if hurt < 0.75:
		k.put(D.RBOX, Vector3(x, slit + 0.6, -7.2), Vector3(gw, 6.2, 1.5), X.GLASS, {"tint": Color(0.028, 0.040, 0.044), "r": 0.4, "takes": true, "seed": 340})
	else:
		for g in [[-0.86, 4.2, 5.0, 1.4], [-0.55, 2.4, 3.6, -1.0], [0.18, 2.0, 3.2, 1.0], [0.62, 4.6, 5.4, -2.2], [0.90, 2.6, 4.2, -1.4]]:
			k.put(D.SHARD, Vector3(x + gw * float(g[0]), slit + 6.6 - float(g[2]), -7.0), Vector3(float(g[1]), float(g[2]), 0.8), X.GLASS, {"tint": Color(0.05, 0.07, 0.075), "a": Vector4(float(g[3]), 0.0, 0.0, 0.0)})
	if hurt > 0.1:
		k.mark(J.STAR, Vector3(x + gw * 0.42, slit + 0.4, -5.7), Vector2(13.0, 13.0), Kit.F.WALL, Color.WHITE, 0.9, Vector4(11.0, 0.0, 0.0, 0.0))
	if hurt > 0.45:
		k.mark(J.STAR, Vector3(x - gw * 0.38, slit + 1.0, -5.7), Vector2(15.0, 15.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4(13.0, 0.0, 0.0, 0.0))
	k.put(D.RBOX, Vector3(x, slit - 6.6, -0.6), Vector3(half - 12.0, 1.2, 3.8), Kit.M.PAINT, {"tint": steel * 0.8, "wear": 0.55, "r": 0.5, "rot": Vector3(16.0, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 1.0), "seed": 345})
	# 엇갈린 버팀쇠. 가운데를 덧판과 볼트로 묶었다
	var bx: float = half - 9.0
	var ya: float = y1 + 5.0
	var yb: float = foot - 8.0
	var flat_o: Dictionary = {"tint": steel * 1.10, "wear": 0.52, "r": 0.5, "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true, "seed": 350}
	k.bar(Kit.S.BOX, Vector3(x - bx, ya, -0.6), Vector3(x + bx, yb, -0.6), 3.0, 1.0, Kit.M.PAINT, flat_o)
	if hurt < 0.75:
		k.bar(Kit.S.BOX, Vector3(x + bx, ya, 1.0), Vector3(x - bx, yb, 1.0), 3.0, 1.0, Kit.M.PAINT, _with(flat_o, {"seed": 351}))
	else:
		k.bar(Kit.S.BOX, Vector3(x + bx, ya, 1.0), Vector3(x + bx * 0.10, lerpf(ya, yb, 0.44), 1.4), 3.0, 1.0, Kit.M.PAINT, _with(flat_o, {"seed": 351}))
		k.bar(Kit.S.BOX, Vector3(x - bx * 0.34, lerpf(ya, yb, 0.56), 5.0), Vector3(x - bx, yb, 1.0), 3.0, 1.0, Kit.M.PAINT, _with(flat_o, {"seed": 352}))
	var hub := Vector3(x, (ya + yb) * 0.5, 2.4)
	k.put(D.RBOX, hub, Vector3(6.0, 6.0, 0.7), Kit.M.PAINT, {"tint": steel * 1.2, "wear": 0.6, "r": 0.5, "rot": Vector3(0.0, 0.0, 45.0), "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
	for d in [Vector2(-4.4, 0.0), Vector2(4.4, 0.0), Vector2(0.0, -4.4), Vector2(0.0, 4.4)]:
		_peg(hub + Vector3((d as Vector2).x, (d as Vector2).y, 0.9), 1.2, 0.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.7})
	# 발을 누르는 모래주머니
	var bags: int = 4
	for i in bags:
		var bxx: float = x + lerpf(-half + 12.5, half - 12.5, float(i) / float(bags - 1))
		var torn: bool = hurt > 0.5 and i == 2
		_bag(Vector3(bxx, foot - (3.4 if torn else 4.6), 3.0), Vector3(12.6, 3.4 if torn else 4.7, 5.4), [-3.0, 2.0, -1.5, 3.0][i], 370 + i)
	if hurt > 0.5:
		# 터진 주머니에서 흘러나온 모래
		k.put(Kit.S.BALL, Vector3(x + 13.0, foot + 1.2, 3.0), Vector3(13.0, 4.0, 5.4), Kit.M.PLAIN, {"tint": Color(0.200, 0.165, 0.115), "takes": false, "seed": 380})
		k.put(Kit.S.BALL, Vector3(x + 21.0, foot + 1.0, 4.0), Vector3(8.0, 2.8, 4.4), Kit.M.PLAIN, {"tint": Color(0.200, 0.165, 0.115), "takes": false, "seed": 381})
	k.mark(Kit.K.RUN, Vector3(x, mid + 8.0, -3.0), Vector2(half - 8.0, 22.0), Kit.F.WALL, Color(0.13, 0.095, 0.066), 0.5, Vector4(8.0, 0.0, 0.0, 0.0))
	# 맞은 자국. 두꺼운 판이라 뚫리지 않고 파인다
	for i in dmg * 4:
		var at := Vector3(x + lerpf(-w * 0.42, w * 0.42, fposmod(0.23 + float(i) * 0.618, 1.0)), lerpf(top + 8.0, foot - 13.0, fposmod(0.71 + float(i) * 0.755, 1.0)), -2.4)
		k.mark(J.POCK, at, Vector2.ONE * (6.0 + 3.0 * fposmod(float(i) * 0.37, 1.0)), Kit.F.WALL, Color.WHITE, 1.0, Vector4.ZERO, 53.0 * float(i))
	if hurt > 0.35:
		k.mark(J.DENT, Vector3(x - half * 0.42, y1 + 15.0, -2.0), Vector2(17.0, 14.0), Kit.F.WALL, Color.WHITE, 0.8, Vector4(3.6, 1.0, 0.0, 0.0))
	if hurt > 0.55:
		k.mark(J.SCORCH, Vector3(x + half * 0.44, mid + 6.0, -1.0), Vector2(27.0, 30.0), Kit.F.WALL, Color.WHITE, 0.85)
		for q in [Vector2(0.30, 0.36), Vector2(0.52, 0.58), Vector2(-0.24, 0.66)]:
			k.mark(J.BULLET, Vector3(x + half * (q as Vector2).x, lerpf(y1, foot, (q as Vector2).y), -2.0), Vector2(8.4, 8.4), Kit.F.WALL, Color.WHITE)
	if hurt > 0.9:
		k.mark(J.DENT, Vector3(x + half * 0.38, y1 + 20.0, -2.0), Vector2(22.0, 19.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4(6.5, 1.8, 0.0, 0.0))
		k.mark(J.SCORCH, Vector3(x - half * 0.5, top + 14.0, -1.0), Vector2(22.0, 18.0), Kit.F.WALL, Color.WHITE, 0.8)
	# 모래주머니까지 바닥 위에 놓이도록 뒤로 물린다. 바닥은 z = 0 에서 끝난다
	_push(from, -8.8)
	# 밟는 윗면
	_paint(Vector3(x - half + 0.6, top + 0.3, -24.0), Vector3(x + half - 0.6, top + 3.4, 0.0), Color(0.048, 0.050, 0.052), 0.6, 0.4, Vector4(0.6, 0.0, 0.0, 0.6), {"takes": true, "seed": 361})
	k.put(D.RBOX, Vector3(x, top + 1.9, -0.6), Vector3(half, 2.0, 2.2), Kit.M.PAINT, {"tint": LIP, "wear": 0.48, "r": 0.7, "b": Vector4(0.6, 0.0, 0.16, 0.0), "takes": true, "seed": 362})

# from 다음에 놓은 도형과 얼룩을 앞뒤로 옮긴다.
func _push(from: Vector2i, dz: float) -> void:
	for i in range(from.x, k._p.size()):
		var e: Dictionary = k._p[i]
		e["at"] = (e["at"] as Vector3) + Vector3(0.0, 0.0, dz)
	for i in range(from.y, k._k.size()):
		var m: Dictionary = k._k[i]
		m["at"] = (m["at"] as Vector3) + Vector3(0.0, 0.0, dz)

# 모래주머니. 묶은 귀가 양 끝에 조금 튀어나온다.
func _bag(at: Vector3, half: Vector3, turn: float, seed_: int) -> void:
	k.put(D.BAG, at, half, Kit.M.TARP, {"tint": Color(0.200, 0.170, 0.120), "wear": 0.4, "r": half.y * 0.86, "rot": Vector3(0.0, 0.0, turn), "takes": true, "seed": seed_})

# ── 따로 찍는 조각의 목록 ───────────────────────────────────
# name 조각 이름, make 부를 함수와 인자, at 원점(짓는 자리), box 원점에서 본 네모, dots 1px 당 점 수, page 담을 판
# floor 를 적으면 그 높이에 그늘만 받는 바닥을 깐다. reach 는 구석 그늘을 재는 거리다.

const FLOOR_Y: float = 600.0

static func sheet() -> Array:
	var out: Array = []
	for e in [[96.0, 72.0, 3], [110.0, 64.0, 4]]:
		for d in int(e[2]):
			out.append({"name": "van%d_%d" % [int(e[0]), d], "make": "cover", "args": [0.0, FLOOR_Y, e[0], e[1], "car", d, e[2]], "at": Vector2(0.0, FLOOR_Y),
				"box": Rect2(-float(e[0]) * 0.5 - 14.0, -float(e[1]) - 11.0, float(e[0]) + 28.0, float(e[1]) + 14.0), "dots": 2.0, "page": "cover", "floor": true, "coat": true})
	for d in 5:
		out.append({"name": "box_%d" % d, "make": "cover", "args": [0.0, FLOOR_Y, 90.0, 150.0, "container", d, 5], "at": Vector2(0.0, FLOOR_Y),
			"box": Rect2(-58.0, -160.0, 116.0, 163.0), "dots": 2.0, "page": "cover", "floor": true, "coat": true})
	for e in [[92.0, 92.0], [84.0, 78.0]]:
		for d in 6:
			out.append({"name": "wall%d_%d" % [int(e[0]), d], "make": "cover", "args": [0.0, FLOOR_Y, e[0], e[1], "barricade", d, 6], "at": Vector2(0.0, FLOOR_Y),
				"box": Rect2(-float(e[0]) * 0.5 - 12.0, -float(e[1]) - 8.0, float(e[0]) + 24.0, float(e[1]) + 14.0), "dots": 2.0, "page": "cover", "floor": true})
	for w in [130.0, 170.0, 180.0]:
		out.append({"name": "deck%d" % int(w), "make": "deck", "args": [0.0, 490.0, w], "at": Vector2(0.0, 490.0), "box": Rect2(-w * 0.5 - 2.0, -20.0, w + 4.0, 34.0), "dots": 2.0, "page": "base"})
	# 아직 굽지 않은 방에 놓는 붙박이. 방을 모두 구우면 이 판은 필요 없다
	out.append({"name": "exit", "make": "exit_door", "args": [0.0, FLOOR_Y, 96.0, 0.0], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-45.0, -168.0, 90.0, 174.0), "dots": 2.0, "page": "still", "own": true})
	out.append({"name": "exit_sign", "make": "exit_sign", "args": [0.0, FLOOR_Y], "at": Vector2(-37.0, FLOOR_Y), "box": Rect2(0.0, -200.0, 74.0, 40.0), "dots": 2.0, "page": "still"})
	out.append({"name": "rail_rod", "make": "rail_rods", "args": [0.0, 490.0, 48.0], "at": Vector2(0.0, 490.0), "box": Rect2(-24.0, -4.0, 48.0, 18.0), "dots": 2.0, "page": "still"})
	out.append({"name": "rail_tie", "make": "rail_tie", "args": [Vector2(0.0, 494.6), Vector2.RIGHT], "at": Vector2(0.0, 490.0), "box": Rect2(-4.0, -5.0, 8.0, 20.0), "dots": 2.0, "page": "still"})
	out.append({"name": "rail_end", "make": "rail_end", "args": [Vector2(0.0, 494.6), Vector2.RIGHT], "at": Vector2(0.0, 490.0), "box": Rect2(-2.0, -7.0, 22.0, 24.0), "dots": 2.0, "page": "still"})
	return out
