extends RefCounted

# 방에 놓이는 장치를 3D 로 짓는다. 장치마다 함수 하나이고, 인자는 맵 자료(scripts/maps)의 값과 같다.
# 좌표는 게임과 같다(x 오른쪽, y 아래, z 는 보는 쪽이 +). 앞면은 게임 면(z = 0) 언저리에 있다.
#
# 부르는 곳은 둘이다.
#   방을 굽는 스크립트   Devices.new(kit).place(map, "back_alley_0") 한 줄로 그 방의 붙박이 장치를 모두 제자리에 놓는다. 방의 빛과 그림자를 받는다.
#   DeviceBake.gd        움직이거나 상태가 바뀌는 장치를 한 조각씩 찍는다. 무엇을 찍을지는 맨 아래 sheet() 에 적는다.
# 붙박이에는 방을 굽는 셰이더가 아는 도형(Kit.S)과 재질(Kit.M)만 쓴다. D, X, J 는 따로 찍는 조각에만 쓴다.
# 붙박이는 앞뒤로 깊은 것(기둥, 함, 파낸 칸의 벽)을 덩어리(k.mass)로, 얇은 것을 한 장(k.card)으로 묶어 짓는다. 한 조각만 찍을 때는 그 묶음이 아무 일도 하지 않는다.
# 게임이 그 위에 무엇을 얹는 장치(등, 글자, 물, 김, 번개, 흐르는 판)는 k.card(0.0)에 담는다. 게임이 그리는 것은 모두 z = 0 에 있어서 밀리지 않으므로,
# 틀을 제 깊이에 두면 화면 가장자리에서 등이 등갓을 벗어나고 물이 관의 입 옆에서 나온다. 자리를 맞추려고 앞뒤를 바꾸지는 않는다.
#
# 색의 약속(docs/design/art_direction.md): 노랑은 움직이는 발판과 그 레일의 끝에만, 바랜 흰 칠은 밟는 끝에, 붉은색은 위험에 쓴다.
# 밟을 수 없는 것의 윗면은 검게(DULL, grease) 둔다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")

enum D { RBOX = 40, RCYL, VAN, TYRE, GEM, CROSS, TORUS, SHEET, SHARD, SPRING, BAG }     # device_shape.comp
enum X { GLASS = 40, COAT, CHROME, PLASTIC, CRYSTAL, CATCH }                       # device.comp 의 재질
enum J { BULLET = 40, DENT, STAR, SCRAPE, SCORCH, TREAD, SEAM, POCK, TAPE }              # device.comp 의 얼룩

# 칠의 색은 뜻이 하나씩이다. 노랑은 움직이는 것(발판과 레일의 끝, 문짝의 빗금과 문턱), 바랜 흰색은 밟는 끝(금이 가 끊긴 것은 부서지는 엄폐물),
# 붉은색은 다치는 것과 막힌 것, 하늘색은 안전한 곳이다. 주황은 게임이 비킬 자리와 뜨거운 것에 쓰므로 몸에 칠하지 않는다.
const SAFETY: Color = Color(0.80, 0.38, 0.014)
const LIP: Color = Color(0.56, 0.545, 0.505)
const DANGER: Color = Color(0.29, 0.042, 0.020)
const INK: Color = Color(0.022, 0.022, 0.023)
const WARM: Color = Color(1.0, 0.68, 0.26)          # 나가는 문의 불빛
const DULL: Dictionary = {"tint": Color(0.028, 0.028, 0.029), "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)}
const RAIL_Z: float = -22.0

var k: RefCounted = null
var p: RefCounted = null
var group: int = 1             # 장치에 달린 등이 속할 빛 묶음
var lamps: bool = true         # 끄면 등을 켜지 않는다(실행 중에 켜고 끄는 등은 구우면 안 된다)
var base: int = -1             # 장치가 선 바닥의 덩어리(k.mass 가 돌려준 번호). 문턱과 바닥의 칠은 여기에 붙여야 바닥과 함께 움직인다
var recess: float = 0.0        # 나가는 문과 대피 칸을 품은 벽이 보통 방보다 이만큼 더 뒤에 있다. 열차가 요원의 줄을 지나는 방은 차체가 벽에 닿지 않게 물린다. rig() 의 "recess" 에도 같은 값을 적는다(BakedRoom.recess)

func _init(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)

static func lin(r: float, g: float, b: float) -> Color:
	return Color(r, g, b).srgb_to_linear()

# ── 보스 ──────────────────────────────────────────────────

const Hulk: GDScript = preload("res://tools/bake/Hulk.gd")

# SENTINEL 의 몸 한 조각. 관절이 at_ 에 온다(Hulk.piece). angle 은 몸을 돌린 각도다. 17 이 늘 보이는 옆모습이고 90 이 정면이다
func hulk(what: String, broken: int, at_: Vector3, angle: float = 17.0) -> void:
	var h: RefCounted = Hulk.new(k)
	h.turn = Basis(Vector3.UP, deg_to_rad(angle))
	h.big = 2.0
	h.piece(what, broken, at_)

# ── 회선을 잇는 것들 ─────────────────────────────────────────

const Link: GDScript = preload("res://tools/bake/Link.gd")
const Barrier: GDScript = preload("res://tools/bake/Barrier.gd")
const Crane: GDScript = preload("res://tools/bake/Crane.gd")
const Ring: GDScript = preload("res://tools/bake/Ring.gd")
const Spikes: GDScript = preload("res://tools/bake/Spikes.gd")
const Zone: GDScript = preload("res://tools/bake/Zone.gd")
const Weight: GDScript = preload("res://tools/bake/Weight.gd")
const Fall: GDScript = preload("res://tools/bake/Fall.gd")
const Slump: GDScript = preload("res://tools/bake/Slump.gd")
const Jam: GDScript = preload("res://tools/bake/Jam.gd")

# 배전함, 기둥, 케이블, 매달린 포탑. 무엇을 찍을지도 Link.rows 가 적는다
func link(what: String, args: Array) -> void:
	Link.new(k).callv(what, args)

# 열차가 뚫는 셔터, 말려 올라가는 문, 낮은 들보
func barrier(what: String, args: Array) -> void:
	Barrier.new(k).callv(what, args)

# 중앙 배선실의 천장에 달린 정비 팔
func crane(what: String, args: Array) -> void:
	Crane.new(k).callv(what, args)

# 그 방의 배선 고리와 갈라진 토막
func ring(what: String, args: Array) -> void:
	Ring.new(k).callv(what, args)

# 레일에 매달린 화물 추
func weight(what: String, args: Array) -> void:
	Weight.new(k).callv(what, args)

# 천장에서 떨어지는 콘크리트와 보스의 폭탄과 미사일
func fall(what: String, args: Array) -> void:
	Fall.new(k).callv(what, args)

# 통째로 내려앉은 갱도의 천장과 그것을 받치던 동발
func slump(what: String, args: Array) -> void:
	Slump.new(k).callv(what, args)

# VEIL 의 신호를 막는 기계
func jam(what: String, args: Array) -> void:
	Jam.new(k).callv(what, args)

# 바닥에 묻은 가시판과 가시
func spikes(what: String, args: Array) -> void:
	Spikes.new(k).callv(what, args)

# 지켜야 하는 구역을 두른 노란 선
func zone(what: String, args: Array) -> void:
	Zone.new(k).callv(what, args)

# ── 자주 쓰는 조각 ─────────────────────────────────────────

func _paint(lo: Vector3, hi: Vector3, tint: Color, wear: float = 0.45, r: float = 0.6, b: Vector4 = Vector4(0.8, 0.4, 0.0, 0.0), more: Dictionary = {}) -> void:
	var o: Dictionary = {"tint": tint, "wear": wear, "r": r, "b": b}
	o.merge(more, true)
	k.block(lo, hi, Kit.M.PAINT, o)

func _black(lo: Vector3, hi: Vector3) -> void:
	k.block(lo, hi, Kit.M.PLAIN, DULL)

# 바닥에 납작하게 깔린 것을 짓기 전에 부른다. 다 지으면 k.close() 로 닫는다.
func _floor() -> void:
	if base >= 0:
		k.reopen(base)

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
# 옆으로 밀려 열린 두꺼운 미닫이문. 어두운 쇠 문틀 안쪽으로 불 켜진 계단참이 보이고 계단이 오른쪽으로 올라간다.
# 방에서 가장 밝은 네모라 멀리서도 목표로 읽힌다. x 는 목표 자리의 가운데, foot 은 발을 딛는 높이.
# 문틀은 폭 78, 열린 자리는 60 x 150 이다(판정 폭 안). deep 은 안쪽 벽까지의 깊이. 방의 벽에 뚫은 자리가 있으면 그 깊이에 맞춘다.

func exit_door(x: float, foot: float, deep: float = 96.0, sign_half: float = 37.0) -> void:
	if sign_half > 0.0:
		exit_sign(x, foot, sign_half)
	var z: float = -14.0 - recess
	var back: float = z - deep
	var top: float = foot - 150.0
	var frame: Color = Parts.STEEL * 0.72
	# 계단참의 벽. 허리 아래는 짙은 칠이고 위는 칠이 바랜 미장이다
	k.card(back)
	k.block(Vector3(x - 34.0, top - 10.0, back - 8.0), Vector3(x + 34.0, foot + 3.0, back), Kit.M.PLAIN, {"tint": Color(0.47, 0.44, 0.38), "b": Vector4(0.55, 0.0, 0.0, 0.0), "takes": true, "seed": 311})
	k.block(Vector3(x - 34.0, foot - 47.0, back - 2.0), Vector3(x + 34.0, foot + 3.0, back + 0.8), Kit.M.PLAIN, {"tint": Color(0.215, 0.215, 0.200), "b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": true, "seed": 312})
	k.uncard()
	k.mark(Kit.K.RUN, Vector3(x + 14.0, top + 52.0, back), Vector2(20.0, 44.0), Kit.F.WALL, Color(0.24, 0.21, 0.17), 0.6, Vector4(8.0, 0.0, 0.0, 0.0))
	for s in [-1.0, 1.0]:
		k.solid(Vector3(x + 32.5 * float(s) - 1.0, top - 8.0, back), Vector3(x + 32.5 * float(s) + 1.0, foot, z - 16.0), Kit.M.PLAIN, {"tint": Color(0.36, 0.34, 0.30)}, {"sides": "r" if float(s) < 0.0 else "l"})
	k.solid(Vector3(x - 34.0, top - 10.0, back), Vector3(x + 34.0, top - 5.0, z - 12.0), Kit.M.PLAIN, {"tint": Color(0.40, 0.38, 0.34)}, {"sides": "b"})
	# 계단참의 바닥. 방의 바닥보다 조금 높아야 한다. 같은 높이면 문 뒤까지 이어진 바깥 땅이 나중에 그려져 문 안에 자갈이 보인다
	k.solid(Vector3(x - 34.0, foot - 0.6, back), Vector3(x + 34.0, foot + 5.0, z - 24.0), Kit.M.PLAIN, {"tint": Color(0.28, 0.27, 0.245), "takes": true}, {"sides": "t"})
	k.mark(Kit.K.SCUFF, Vector3(x - 8.0, foot - 0.6, back + 44.0), Vector2(22.0, 26.0), Kit.F.TOP, Color(0.12, 0.115, 0.10), 0.6)
	# 계단과 난간. 디딤코가 닳아 밝다
	for i in 4:
		var sx: float = x - 11.0 + 11.5 * float(i)
		var sy: float = foot - 9.5 * float(i + 1)
		k.mass(Vector3(sx, sy, back), Vector3(x + 34.0, foot, back + 35.2), {"sides": "lt"})
		k.block(Vector3(sx, sy, back), Vector3(x + 34.0, foot, back + 34.0), Kit.M.PLAIN, {"tint": Color(0.150, 0.145, 0.132), "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true, "seed": 320 + i})
		k.block(Vector3(sx - 1.2, sy - 0.4, back), Vector3(x + 34.0, sy + 1.6, back + 35.2), Kit.M.PLAIN, {"tint": Color(0.36, 0.345, 0.31), "takes": true, "seed": 330 + i})
		k.close()
	k.card(back + 40.0)
	var up := Vector2(50.0, -41.3)
	var foot_ := Vector2(x - 15.0, foot - 37.0)
	for r in [[0.0, 1.5], [15.0, 0.9]]:
		_rod(Vector3(foot_.x, foot_.y + float(r[0]), back + 39.0), Vector3(foot_.x + up.x, foot_.y + up.y + float(r[0]), back + 39.0), float(r[1]), Parts.STEEL * 0.55, Kit.M.PAINT, {"wear": 0.5})
	for q in [[0.0, 37.0], [0.56, 38.0]]:
		var c: Vector2 = foot_ + up * float(q[0])
		_rod(Vector3(c.x, c.y, back + 39.0), Vector3(c.x, c.y + float(q[1]), back + 39.0), 1.3, Parts.STEEL * 0.55, Kit.M.PAINT, {"wear": 0.4})
	k.uncard()
	# 벽등
	k.card(back)
	_paint(Vector3(x - 15.0, top + 15.0, back), Vector3(x + 13.0, top + 21.0, back + 3.0), Parts.STEEL_L * 0.8, 0.3)
	k.put(Kit.S.BOX, Vector3(x - 1.0, top + 18.0, back + 3.6), Vector3(12.0, 1.9, 0.8), Kit.M.GLOW, {"tint": Color(1.0, 0.74, 0.40), "b": Vector4(3.0, 0.0, 0.0, 0.0), "r": 0.8})
	k.uncard()
	# 밀려 들어간 문짝의 끝. 두꺼운 고무를 물고 있고 손잡이가 달렸다
	k.card(z - 20.0)
	_paint(Vector3(x - 32.0, top - 6.0, z - 27.0), Vector3(x - 24.4, foot - 1.0, z - 20.0), Parts.STEEL * 0.95, 0.26, 0.8, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 97})
	k.block(Vector3(x - 25.0, top - 6.0, z - 26.0), Vector3(x - 22.6, foot - 1.0, z - 21.0), Kit.M.RUBBER, {"tint": Parts.BLACK, "r": 1.1})
	k.block(Vector3(x - 28.4, foot - 84.0, z - 20.0), Vector3(x - 26.8, foot - 58.0, z - 17.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.8, "r": 0.8})
	k.uncard()
	# 문틀. 접은 철판 기둥에 볼트를 박았고 아래쪽은 짐에 부딪혀 닳았다
	for s in [-1.0, 1.0]:
		var cx: float = x + 34.6 * float(s)
		k.mass(Vector3(cx - 4.6, top - 2.0, z - 22.0), Vector3(cx + 4.6, foot, z), {"sides": "lr"})
		_paint(Vector3(cx - 4.6, top - 2.0, z - 22.0), Vector3(cx + 4.6, foot, z), frame, 0.24, 1.0, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 40 + int(s), "takes": true})
		_paint(Vector3(cx + 3.0 * float(s) - 0.9, top - 2.0, z), Vector3(cx + 3.0 * float(s) + 0.9, foot, z + 1.6), frame * 1.15, 0.26, 0.5)
		_paint(Vector3(cx - 5.2, foot - 27.0, z - 21.0), Vector3(cx + 5.2, foot, z + 1.2), frame * 0.8, 0.36, 0.7)
		for i in 5:
			_peg(Vector3(cx - 0.9 * float(s), foot - 38.0 - 26.0 * float(i), z + 0.4), 1.15, 0.7, Kit.M.PAINT, {"tint": frame * 1.5, "wear": 0.6, "b": Vector4(1.0, 0.0, 0.0, 0.0)})
		k.close()
	# 위의 구동함. 문을 미는 전동기와 벨트가 들었다. 윗면은 때에 절어 검다
	k.mass(Vector3(x - 41.0, top - 13.0, z - 26.0), Vector3(x + 41.0, top, z + 3.4))
	_paint(Vector3(x - 41.0, top - 13.0, z - 26.0), Vector3(x + 41.0, top, z + 3.4), frame * 1.05, 0.24, 1.2, Vector4(0.8, 0.0, 0.0, 1.0), {"seed": 77, "takes": true})
	_paint(Vector3(x - 40.0, top - 1.2, z - 20.0), Vector3(x + 40.0, top + 1.8, z + 1.4), frame * 0.7, 0.4, 0.5)
	_paint(Vector3(x + 16.0, top - 10.6, z + 3.0), Vector3(x + 36.0, top - 3.0, z + 4.4), frame * 0.9, 0.4, 0.4)
	for i in 4:
		_black(Vector3(x + 18.6 + 4.2 * float(i), top - 9.0, z + 4.0), Vector3(x + 20.8 + 4.2 * float(i), top - 4.6, z + 4.6))
	_bolts(x - 38.0, x + 11.0, top - 10.6, top - 3.4, z + 3.6, 3, 2, 1.1, frame * 1.4)
	k.close()
	# 오른쪽 문틀의 부르는 단추
	k.card(z)
	_paint(Vector3(x + 31.0, foot - 82.0, z), Vector3(x + 38.4, foot - 66.0, z + 2.6), frame * 0.8, 0.4, 0.7)
	_peg(Vector3(x + 34.7, foot - 71.0, z + 3.0), 1.7, 0.9, Kit.M.STEEL, {"tint": Parts.BARE})
	k.put(Kit.S.BOX, Vector3(x + 34.7, foot - 78.0, z + 2.8), Vector3(2.2, 1.1, 0.3), Kit.M.GLOW, {"tint": Color(1.0, 0.72, 0.34), "b": Vector4(1.4, 0.0, 0.0, 0.0), "r": 0.1})
	k.uncard()
	# 문턱. 눈물 무늬 철판이 문틀 사이에 깔려 있다
	_floor()
	_paint(Vector3(x - 38.0, foot - 0.4, z - 24.0), Vector3(x + 38.0, foot + 0.6, z + 9.0), Parts.STEEL_L * 0.62, 0.50, 0.6, Vector4(0.7, 0.0, 0.0, 0.0))
	k.close()
	if lamps:
		# 천장의 등. 계단참을 채우고 문 앞 바닥까지 조금 새어 나온다
		k.rect_light(Vector3(x, top - 3.0, back + 40.0), Vector3(24.0, 0.0, 0.0), Vector3(0.0, 0.0, 12.0), Vector3(0.0, 1.0, 0.05), Color(1.0, 0.70, 0.36), 46.0, 76.0, 89.0, group)
		k.rect_light(Vector3(x - 1.0, top + 18.0, back + 6.0), Vector3(12.0, 0.0, 0.0), Vector3(0.0, 2.0, 0.0), Vector3(0.0, 0.25, 1.0), Color(1.0, 0.70, 0.36), 20.0, 76.0, 89.0, group)

# 문 위에 걸린 켜진 표지. 두 팔로 구동함에 달려 있다. 글자는 게임이 말에 맞춰 쓴다(BakedRoom.exit_sign, StageProps.exit_door).
func exit_sign(x: float, foot: float, half: float = 37.0) -> void:
	var z: float = -14.0
	var top: float = foot - 150.0
	# 표지는 제 깊이보다 앞에 담으므로 화면 끝에서 뒤의 벽이 5px 쯤 드러난다. 거기는 표지의 속이라 유리의 빛을 받아 하얗게 구워진다. 검은 판으로 막는다
	k.card(z - 1.2)
	_black(Vector3(x - half, foot - 195.0, z - 2.6), Vector3(x + half, foot - 167.0, z - 1.2))
	k.uncard()
	if recess > 0.0:      # 벽이 물러나 있으면 구동함에 닿지 않는다. 벽에서 뻗은 두 팔에 매단다
		for dx in [-24.0, 24.0]:
			p.chunk(Vector3(x + float(dx) - 2.0, foot - 191.0, z - recess - 2.0), Vector3(x + float(dx) + 2.0, foot - 186.0, z - 9.0), Parts.STEEL * 0.6, 0.4)
			p.chunk(Vector3(x + float(dx) - 5.0, foot - 197.0, z - recess - 2.0), Vector3(x + float(dx) + 5.0, foot - 178.0, z - recess), Parts.STEEL * 0.6, 0.4)
	k.card(0.0)          # 글자는 게임이 z = 0 에 쓴다. 표지도 거기에 담아야 화면이 움직일 때 글자가 유리 위에서 미끄러지지 않는다
	for dx in [-24.0, 24.0]:
		if recess <= 0.0:
			_rod(Vector3(x + float(dx), top - 19.0, z - 4.0), Vector3(x + float(dx), top - 11.0, z - 6.0), 1.5, Parts.STEEL * 0.8, Kit.M.PAINT)
	_paint(Vector3(x - half, foot - 195.0, z - 10.0), Vector3(x + half, foot - 167.0, z + 4.0), Parts.STEEL * 0.9, 0.42, 1.0, Vector4(0.7, 0.0, 0.0, 1.0), {"seed": 12})
	k.put(Kit.S.BOX, Vector3(x, foot - 181.0, z + 4.4), Vector3(half - 4.0, 10.0, 0.6), Kit.M.GLOW, {"tint": WARM, "b": Vector4(1.1, 0.0, 0.0, 0.0), "r": 0.3})
	k.uncard()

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
	k.card(RAIL_Z)
	for s in [-4.6, 4.6]:
		var o: Vector2 = n * float(s)
		k.bar(Kit.S.CYL, _v(a - d * 8.0 + o, RAIL_Z), _v(b + d * 8.0 + o, RAIL_Z), 1.6, 1.6, Kit.M.PLAIN, DULL)
	var many: int = maxi(2, int(round((b - a).length() / 104.0)))
	for i in many:
		rail_tie(a.lerp(b, (float(i) + 0.5 + 0.12 * sin(float(i) * 2.4)) / float(many)), d)
	k.uncard()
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
	k.mass(_v(c - h, RAIL_Z - 7.0), _v(c + h, RAIL_Z + 7.0))
	k.put(Kit.S.BOX, _v(c, RAIL_Z), _v(h, 7.0), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.38, "r": 1.2, "b": Vector4(0.6, 0.0, 0.20, 0.0), "seed": 23})
	_peg(_v(c, RAIL_Z + 7.4), 2.4, 0.9, Kit.M.PAINT, {"tint": Parts.BLACK, "wear": 0.2})
	k.close()

# ── 부서지는 엄폐물 ────────────────────────────────────────
# dmg 는 맞은 횟수, hp 는 처음 내구. 그림은 판정 상자(w x h)를 채운다. 원점은 바닥 가운데.
# 맞을 때마다 같은 자리에 흠이 하나씩 더해진다. 흠이 없던 자리의 칠과 때는 단계가 바뀌어도 그대로다.
# 세 종류 모두 윗단에 금이 간 흰 띠를 둘렀다. 부서지지 않는 상자나 턱과 가려 보는 표시이므로 어느 단계에서도 다 지우지 않는다.

func cover(x: float, foot: float, w: float, h: float, style: String, dmg: int, hp: int) -> void:
	var hurt: float = clampf(float(dmg) / maxf(1.0, float(hp - 1)), 0.0, 1.0)
	match style:
		"container":
			_container(x, foot, w, h, dmg, hurt)
		"barricade":
			_barricade(x, foot, w, h, dmg, hurt)
		_:
			_van(x, foot, w, h, dmg, hurt)

# 부서지는 물건의 윗단. 발을 디딜 수 있으므로 다른 발판처럼 바랜 흰 칠을 두르되, 금이 가서 조각조각 끊겨 있다. 맞을수록 틈이 벌어지고 조각이 빠진다.
# 전에는 주황으로 칠하고 빗금 띠를 둘렀는데, 주황은 비킬 자리의 색이고 빗금은 움직이는 것의 표시라 뜻이 겹쳤다(2026-12-26).
func _brow(x: float, y: float, half: float, z: float, hurt: float, seed_: int) -> void:
	var at: Array[float] = [-1.0, -0.71, -0.41, -0.32, 0.26, 0.69, 1.0]      # 띠가 갈라진 자리
	var lean: Array[float] = [0.5, -0.7, 0.0, 0.5, -0.9, 0.7]
	for i in lean.size():
		if i == 2 or (i == 4 and hurt > 0.45) or (i == 1 and hurt > 0.85):
			continue                                                   # 떨어져 나간 조각. 하나는 처음부터 없다
		k.put(D.RBOX, Vector3(x + half * (at[i] + at[i + 1]) * 0.5, y, z), Vector3(half * (at[i + 1] - at[i]) * 0.5, 2.0, 2.2), Kit.M.PAINT,
			{"tint": LIP, "wear": 0.46 + 0.14 * hurt, "r": 0.3, "rot": Vector3(0.0, 0.0, lean[i] * 1.5 * hurt), "b": Vector4(0.6, 0.0, 0.20, 0.0), "takes": true, "seed": seed_ + i * 100})
	# 금은 꺾이며 띠를 가로지른다. 곧게 끊으면 나란한 흰 토막으로, 엇갈리게 그으면 글자로 보인다. [자리, 위 끝이 벗어난 만큼, 아래 끝이 벗어난 만큼, 반너비]
	for e in [[-0.71, 2.2, -0.5, 0.75], [-0.41, -0.6, 1.6, 0.95], [-0.32, 0.9, 2.4, 0.95], [0.05, 1.9, 0.3, 0.45], [0.26, -2.0, 0.5, 0.85], [0.69, 0.4, -2.1, 0.80]]:
		var mid := Vector3(x + half * float(e[0]), y + 0.3, z + 0.2)
		var o: Dictionary = {"tint": Color(0.013, 0.013, 0.013), "takes": false, "seed": seed_ + 600}
		var wide: float = float(e[3]) * (1.0 + 0.8 * hurt)
		k.bar(Kit.S.BOX, mid + Vector3(float(e[1]), -2.4, 0.0), mid, wide, 2.3, Kit.M.PLAIN, o)
		k.bar(Kit.S.BOX, mid, mid + Vector3(float(e[2]), 1.9, 0.0), wide * 0.8, 2.3, Kit.M.PLAIN, o)

# 탄구멍. 자리는 황금비로 흩뿌린다. 한 방에 셋씩 늘어난다.
func _holes(x: float, foot: float, w: float, h: float, z: float, dmg: int, shift: float, big: float = 1.0) -> void:
	for i in dmg * 3:
		var at := Vector3(x + lerpf(-w * 0.41, w * 0.41, fposmod(shift + float(i) * 0.618, 1.0)), foot + lerpf(-h * 0.84, -h * 0.24, fposmod(shift * 3.1 + float(i) * 0.755, 1.0)), z)
		var r: float = (1.35 + 0.75 * fposmod(float(i) * 0.37 + shift, 1.0)) * big
		k.mark(J.BULLET, at, Vector2(r * 4.0, r * 4.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4.ZERO, 37.0 * float(i))

# 정비 승합차. 짐칸 옆면이 이쪽을 보고 있고, 지붕 짐받이의 앞 모서리가 밟는 끝이다.
# 사람의 키 56 을 1.75m 로 잡으면 1m 가 32 다. 짐받이까지 2.25m 인 차(72)는 길이가 5.2m 이므로 168 이 되어야 한다. 전에는 96 이라 장난감 같았다(2026-12-28).
func _van(x: float, foot: float, w: float, h: float, dmg: int, hurt: float) -> void:
	var L: float = w * 0.5 - 1.0
	var sill: float = foot - 11.0
	var top: float = foot - h + 8.6
	var hy: float = (sill - top) * 0.5
	var belt: float = top + hy
	var hz: float = 28.0
	var arm: float = 30.0                    # 바퀴의 축에서 차의 끝까지
	var open: float = clampf((hurt - 0.45) * 2.0, 0.0, 1.0)       # 유리가 빠진 정도
	var coat := Color(0.5, 0.5, 0.5)
	var c := Vector3(x, (sill + top) * 0.5, -hz)
	var from: int = k._p.size()
	k.put(D.VAN, c, Vector3(L, hy, hz), X.COAT, {"tint": coat, "wear": 0.22 + 0.14 * hurt, "r": 1.0, "b": Vector4(0.7, 0.3, 0.0, 0.0), "takes": true, "seed": 131, "a": Vector4(0.0, open, 14.2, arm)})
	# 속. 유리가 빠지면 좌석 등받이가 보인다
	_black(Vector3(x - L + 6.0, top + 4.0, -hz * 2.0 + 4.0), Vector3(x + L - 10.0, sill - 2.0, -22.0))
	k.put(D.RBOX, Vector3(x + L - 25.0, belt - 7.0, -19.0), Vector3(4.6, 10.0, 6.0), X.PLASTIC, {"tint": Color(0.034, 0.034, 0.036), "r": 2.4})
	if open < 0.99:
		k.put(D.VAN, c, Vector3(L, hy, hz), X.GLASS, {"tint": Color(0.030, 0.036, 0.041), "r": 1.0, "a": Vector4(1.0, open, 14.2, arm), "seed": 57, "takes": true})
	var glass := Vector3(x + L - 21.0, top + hy * 0.52, 0.0)
	if hurt > 0.0:
		k.mark(J.STAR, glass + Vector3(2.0, -1.0, 0.0), Vector2(17.0, 17.0), Kit.F.WALL, Color.WHITE, minf(1.0, 0.65 + hurt), Vector4(13.0, 0.0, 0.0, 0.0))
	# 밑. 뼈대와 바퀴
	_black(Vector3(x - L + 4.0, sill - 6.0, -hz * 2.0 + 2.0), Vector3(x + L - 4.0, foot - 5.5, -9.0))
	for s in [-1.0, 1.0]:
		var flat: float = 2.8 if hurt > 0.6 and s > 0.0 else 0.0
		var wc := Vector3(x + (L - arm) * float(s), foot - 11.0 + flat, -5.6)
		k.put(D.TYRE, wc, Vector3(11.0, 11.0, 5.4), Kit.M.RUBBER, {"tint": Color(0.024, 0.024, 0.025), "r": 2.2, "a": Vector4(7.0, flat, 0.0, 0.0)})
		k.put(Kit.S.SHEAVE, wc + Vector3(0.0, 0.0, 1.0), Vector3(7.4, 7.4, 3.0), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.72, "wear": 0.52, "r": 0.3, "a": Vector4(1.2, 0.9, 2.4, 6.0), "b": Vector4(1.0, 0.0, 0.0, 0.0)})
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
	for dx in [-L + 8.0, -L * 0.46, 0.0, L * 0.42, L - 15.0]:
		_paint(Vector3(x + float(dx) - 1.3, foot - h + 2.6, -3.4), Vector3(x + float(dx) + 1.3, top + 3.4, -1.0), Parts.STEEL_L * 0.8, 0.5, 0.4, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 73})
		_paint(Vector3(x + float(dx) - 2.4, top + 1.6, -4.0), Vector3(x + float(dx) + 2.4, top + 4.0, 0.0), Parts.STEEL_L * 0.8, 0.6, 0.5, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 74})
	_paint(Vector3(x - w * 0.5 + 0.5, foot - h + 0.3, -26.0), Vector3(x + w * 0.5 - 0.5, foot - h + 2.2, 0.4), Color(0.046, 0.047, 0.047), 0.60, 0.4, Vector4(0.6, 0.0, 0.0, 0.6), {"takes": true, "seed": 71})
	k.mark(J.TREAD, Vector3(x, foot - h + 0.3, -13.0), Vector2(w * 0.5, 13.0), Kit.F.TOP, Color.WHITE, 1.0, Vector4(4.6, 0.0, 0.0, 0.0))
	_brow(x, foot - h + 1.9, w * 0.5, -0.2, hurt, 72)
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
		if int(e["s"]) == D.TYRE or int(e["s"]) == Kit.S.SHEAVE or int(e["s"]) == D.RCYL or int(e["seed"]) % 100 in [71, 72, 73]:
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
	# 밟는 지붕
	_paint(Vector3(x - w * 0.5 + 1.0, foot - h + 0.3, -34.0), Vector3(x + w * 0.5 - 1.0, foot - h + 3.0, 0.0), Color(0.050, 0.051, 0.050), 0.55, 0.4, Vector4(0.9, 0.0, 0.0, 0.6), {"takes": true, "seed": 281})
	k.mark(Kit.K.SCUFF, Vector3(x, foot - h + 0.3, -14.0), Vector2(w * 0.4, 12.0), Kit.F.TOP, Color(0.11, 0.105, 0.095), 0.5)
	_brow(x, foot - h + 1.9, w * 0.5, -0.4, hurt, 282)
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
			k.put(D.RBOX, at, Vector3(3.7, 3.4, 4.2), Kit.M.PAINT, {"tint": Parts.STEEL_L * 1.1, "wear": 0.56, "r": 0.8, "b": Vector4(0.9, 0.0, 0.0, 0.0), "seed": seed_ + 3})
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
			k.mark(J.BULLET, Vector3(x + half * (q as Vector2).x, lerpf(y1, foot, (q as Vector2).y), -2.0), Vector2(8.4, 8.4), Kit.F.WALL, Color.WHITE, 1.0)
	if hurt > 0.9:
		k.mark(J.DENT, Vector3(x + half * 0.38, y1 + 20.0, -2.0), Vector2(22.0, 19.0), Kit.F.WALL, Color.WHITE, 1.0, Vector4(6.5, 1.8, 0.0, 0.0))
		k.mark(J.SCORCH, Vector3(x - half * 0.5, top + 14.0, -1.0), Vector2(22.0, 18.0), Kit.F.WALL, Color.WHITE, 0.8)
	# 모래주머니까지 바닥 위에 놓이도록 뒤로 물린다. 바닥은 z = 0 에서 끝난다
	_push(from, -8.8)
	# 밟는 윗면
	_paint(Vector3(x - half + 0.6, top + 0.3, -24.0), Vector3(x + half - 0.6, top + 3.4, 0.0), Color(0.048, 0.050, 0.052), 0.6, 0.4, Vector4(0.6, 0.0, 0.0, 0.6), {"takes": true, "seed": 361})
	_brow(x, top + 1.9, half, -0.6, hurt, 362)

# from 다음에 놓은 도형과 얼룩을 앞뒤로 옮긴다.
func _push(from: Vector2i, dz: float) -> void:
	for i in range(from.x, k._p.size()):
		var e: Dictionary = k._p[i]
		e["at"] = (e["at"] as Vector3) + Vector3(0.0, 0.0, dz)
	for i in range(from.y, k._k.size()):
		var m: Dictionary = k._k[i]
		m["at"] = (m["at"] as Vector3) + Vector3(0.0, 0.0, dz)

# 길을 막고 선 것은 요원의 줄에 걸쳐 놓는다. 앞 끝이 줄에서 끝나면 바닥이 그 앞으로 나와 있는데 요원은 그 앞을 지나지 못해서 이상하다.
# from 은 그것을 짓기 전의 [도형, 덩어리, 얼룩]의 수다.
func _astride(from: Array[int], dz: float) -> void:
	_push(Vector2i(from[0], from[2]), dz)
	for i in range(from[0], k._p.size()):
		var e: Dictionary = k._p[i]
		if not is_nan(float(e["z"])):
			e["z"] = float(e["z"]) + dz
	for i in range(from[1], k.masses.size()):
		var m: Dictionary = k.masses[i]
		m["lo"] = (m["lo"] as Vector3) + Vector3(0.0, 0.0, dz)
		m["hi"] = (m["hi"] as Vector3) + Vector3(0.0, 0.0, dz)

# 모래주머니. 묶은 귀가 양 끝에 조금 튀어나온다.
func _bag(at: Vector3, half: Vector3, turn: float, seed_: int) -> void:
	k.put(D.BAG, at, half, Kit.M.TARP, {"tint": Color(0.200, 0.170, 0.120), "wear": 0.4, "r": half.y * 0.86, "rot": Vector3(0.0, 0.0, turn), "takes": true, "seed": seed_})

# ── 레버 ──────────────────────────────────────────────────
# 바닥에 볼트로 박은 다리 위의 개폐기. at 은 맵에 적힌 레버의 자리이고 발치는 그보다 32 아래다.
# 손잡이는 움직이므로 따로 찍는다(lever_arm, lever_knob). 도는 축은 at 보다 6 아래다.

func lever_base(at: Vector2) -> void:
	var x: float = at.x
	var y: float = at.y
	var foot: float = y + 32.0
	k.card(-3.0)
	_paint(Vector3(x - 17.0, foot - 2.6, -26.0), Vector3(x + 17.0, foot, 0.0), Parts.STEEL * 1.1, 0.36, 0.6, Vector4(0.7, 0.0, 0.0, 0.6))
	for q in [[-13.5, -4.0], [13.5, -4.0], [-13.5, -20.0], [13.5, -20.0]]:
		k.put(Kit.S.CYL, Vector3(x + float(q[0]), foot - 3.2, float(q[1])), Vector3(1.9, 1.0, 1.9), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.9, "wear": 0.4, "r": 0.4, "b": Vector4(0.4, 0.0, 0.0, 0.6)})
	_paint(Vector3(x - 6.0, y + 19.0, -20.0), Vector3(x + 6.0, foot - 2.0, -7.0), Parts.STEEL * 0.8, 0.36, 1.0)
	for sx in [-1.0, 1.0]:                                          # 다리를 받치는 세모 판
		k.put(Kit.S.BOX, Vector3(x + 8.0 * float(sx), foot - 4.0, -13.0), Vector3(3.6, 0.9, 5.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 42.0 * float(sx)), "tint": Parts.STEEL * 0.8, "wear": 0.4})
	# 함. 앞에 덮개를 볼트로 죄었고, 손잡이가 지나는 홈이 위로 뚫렸다
	_paint(Vector3(x - 15.0, y - 3.4, -24.0), Vector3(x + 15.0, y + 21.0, -4.0), Parts.STEEL_L * 0.80, 0.34, 2.2, Vector4(0.8, 0.0, 0.0, 1.0), {"seed": 501, "takes": true})
	_paint(Vector3(x - 14.4, y + 13.6, -4.4), Vector3(x + 14.4, y + 20.2, -2.6), SAFETY, 0.36, 0.6, Vector4(0.6, 0.0, 0.20, 0.0), {"seed": 503, "takes": true})
	k.mark(Kit.K.HAZARD, Vector3(x, y + 16.9, -2.6), Vector2(14.4, 3.3), Kit.F.WALL, INK, 1.0, Vector4(9.0, 1.0, 0.0, 0.0))
	k.put(Kit.S.CYL, Vector3(x, y + 6.0, -8.0), Vector3(12.4, 4.6, 12.4), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.STEEL_L * 0.62, "wear": 0.30, "r": 1.0, "b": Vector4(0.5, 0.0, 0.0, 1.0)})
	k.put(Kit.S.CYL, Vector3(x, y + 6.0, -4.6), Vector3(10.2, 1.6, 10.2), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.030, 0.030, 0.031), "b": Vector4(0.0, 0.0, 0.0, 1.0)})
	for a in [-46.0, 58.0]:                                         # 손잡이가 멈추는 자리의 턱
		var d := Vector2.UP.rotated(deg_to_rad(float(a)))
		k.put(Kit.S.BOX, Vector3(x + d.x * 10.6, y + 6.0 + d.y * 10.6, -3.4), Vector3(1.5, 2.4, 1.4), Kit.M.STEEL, {"rot": Vector3(0.0, 0.0, float(a)), "tint": Parts.BARE * 0.8, "r": 0.4})
	_peg(Vector3(x, y + 6.0, -2.8), 4.4, 1.4, Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.5})
	k.uncard()

# 손잡이. x, y 는 도는 축이고 위로 곧게 선 모습이다.
func lever_arm(x: float, y: float) -> void:
	_peg(Vector3(x, y, 1.4), 4.8, 1.6, Kit.M.STEEL, {"tint": Parts.BARE * 0.9, "r": 0.8})
	_peg(Vector3(x, y, 3.6), 2.2, 1.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.6})
	# 자루는 칠이 벗겨진 밝은 쇠라 어느 쪽으로 젖혀졌는지 멀리서도 보인다
	k.put(D.RBOX, Vector3(x, y - 16.0, 1.6), Vector3(3.0, 17.0, 1.6), Kit.M.PAINT, {"tint": Color(0.52, 0.52, 0.50), "r": 1.2, "wear": 0.26, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	k.put(D.RCYL, Vector3(x, y - 24.0, 1.6), Vector3(3.6, 4.6, 3.6), Kit.M.RUBBER, {"tint": Color(0.050, 0.051, 0.054), "r": 1.2})
	for i in 3:
		k.put(D.RCYL, Vector3(x, y - 20.8 - 3.2 * float(i), 1.6), Vector3(4.0, 0.7, 4.0), Kit.M.RUBBER, {"tint": Color(0.062, 0.063, 0.066), "r": 0.6})

# 손잡이 끝의 불 켜진 공. 상태의 색은 게임이 입힌다.
func lever_knob(x: float, y: float) -> void:
	k.put(D.TORUS, Vector3(x, y, 0.0), Vector3(8.2, 8.2, 1.6), Kit.M.PAINT, {"tint": Parts.BLACK, "a": Vector4(1.4, 0.0, 0.0, 0.0), "wear": 0.1})
	k.put(Kit.S.BALL, Vector3(x, y, 1.6), Vector3(7.2, 7.2, 7.2), X.CRYSTAL, {"tint": Color.WHITE, "b": Vector4(1.70, 1.0, 0.0, 2.0), "seed": 3})

# ── 등 ────────────────────────────────────────────────────

const LAMPS: Array[Vector2] = [Vector2(14.0, 8.0), Vector2(20.0, 6.0), Vector2(8.0, 8.0)]       # 게임에 있는 등의 크기

# 켜고 끄는 등 하나. 테는 어두운 쇠이고 유리는 흰빛이다. 상태의 색은 게임이 입힌다.
func lamp_box(x: float, y: float, w: float, h: float) -> void:
	_paint(Vector3(x - w * 0.5 - 2.2, y - h * 0.5 - 2.2, -2.0), Vector3(x + w * 0.5 + 2.2, y + h * 0.5 + 2.2, 0.6), Parts.STEEL * 0.42, 0.2, 0.9)
	k.put(D.RBOX, Vector3(x, y, 0.8), Vector3(w * 0.5, h * 0.5, 1.4), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(0.80, 0.0, 0.0, 0.0), "r": 1.2})
	k.put(D.RBOX, Vector3(x, y, 2.0), Vector3(w * 0.5 - 2.4, h * 0.5 - 2.0, 0.6), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.90, 0.0, 0.0, 0.0), "r": 0.9})      # 속의 밝은 심

# 전선관에 한 칸 걸러 박힌 작은 등
func pip(x: float, y: float) -> void:
	k.put(D.RBOX, Vector3(x, y, 0.0), Vector3(4.0, 4.0, 1.6), Kit.M.PAINT, {"tint": Parts.STEEL * 0.5, "wear": 0.2, "r": 1.0, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
	k.put(D.RBOX, Vector3(x, y, 1.6), Vector3(2.4, 2.4, 1.2), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.0, 0.0, 0.0, 0.0), "r": 1.0})

# ── 비밀 칸의 해치와 떨어지는 발판 ─────────────────────────────

# 벽에 달린 두 짝 덮개. 양옆의 경첩에 매달려 있고 가운데를 자물쇠가 문다. at 은 판의 가운데.
func hatch(at: Vector2, size: Vector2) -> void:
	var h: Vector2 = size * 0.5
	var x: float = at.x
	var y: float = at.y
	var tint := Color(0.170, 0.186, 0.200)
	_paint(Vector3(x - h.x, y - h.y, -10.0), Vector3(x + h.x, y + h.y, -3.0), tint * 0.70, 0.34, 1.0, Vector4(0.8, 0.0, 0.0, 1.0), {"seed": 511})
	var wide: bool = size.x > size.y * 1.2
	for s in [-1.0, 1.0]:
		var c := Vector2(x + h.x * 0.5 * float(s), y) if wide else Vector2(x, y + h.y * 0.5 * float(s))
		var e := Vector2(h.x * 0.5 - 4.2, h.y - 5.0) if wide else Vector2(h.x - 5.0, h.y * 0.5 - 4.2)
		c -= (Vector2(1.4 * float(s), 0.0) if wide else Vector2(0.0, 1.4 * float(s)))
		_paint(Vector3(c.x - e.x, c.y - e.y, -4.0), Vector3(c.x + e.x, c.y + e.y, 0.6), tint, 0.30, 1.4, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 512 + int(s), "takes": true})
		_paint(Vector3(c.x - e.x + 5.0, c.y - e.y + 5.0, 0.0), Vector3(c.x + e.x - 5.0, c.y + e.y - 5.0, 1.8), tint * 1.06, 0.26, 1.6, Vector4(0.6, 0.0, 0.0, 0.0), {"seed": 515 + int(s), "takes": true})
		# 경첩
		for t in [-0.55, 0.55]:
			var q := Vector3(x + (h.x - 1.6) * float(s), y + h.y * float(t), 0.2) if wide else Vector3(x + h.x * float(t), y + (h.y - 1.6) * float(s), 0.2)
			k.put(Kit.S.CYL, q, Vector3(2.3, 5.0, 2.3), Kit.M.STEEL, {"rot": Vector3(0.0, 0.0, 0.0 if wide else 90.0), "tint": Parts.BARE * 0.7, "r": 0.5})
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			_peg(Vector3(x + (h.x - 3.4) * float(sx), y + (h.y - 3.2) * float(sy), -2.4), 1.7, 0.9, Kit.M.PAINT, {"tint": Parts.STEEL_L * 1.1, "wear": 0.6})
	# 자물쇠 상자. 등은 자물쇠 모양의 구멍으로 새어 나온다
	_paint(Vector3(x - 10.0, y - 9.4, 0.0), Vector3(x + 10.0, y + 9.4, 5.0), Parts.STEEL * 0.46, 0.22, 1.6, Vector4(0.5, 0.0, 0.0, 0.0))
	k.put(D.RBOX, Vector3(x, y + 2.0, 5.0), Vector3(5.0, 3.7, 0.7), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.0, 0.0, 0.0, 0.0), "r": 0.8})
	k.put(D.TORUS, Vector3(x, y - 2.0, 5.0), Vector3(4.0, 4.0, 0.9), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.0, 0.0, 0.0, 0.0), "a": Vector4(0.85, 0.0, 0.0, 0.0)})

# 줄 두 가닥에 매달려 내려오는 철망 발판. 밟는 면은 y - 8 이다. 줄은 게임이 이어 붙인다(rope).
func drop_deck(x: float, y: float, w: float) -> void:
	var x0: float = x - w * 0.5
	var x1: float = x + w * 0.5
	k.put(Kit.S.GRATE, Vector3(x, y - 6.4, -15.0), Vector3(w * 0.5 - 2.0, 1.4, 15.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.40, "wear": 0.3, "takes": false, "a": Vector4(5.0, 0.5, 10.0, 0.6), "b": Vector4(0.4, 0.0, 0.0, 0.6)})
	k.block(Vector3(x0 + 2.0, y + 1.0, -30.0), Vector3(x1 - 2.0, y + 6.0, -28.0), Kit.M.PLAIN, DULL)
	# 앞뒤의 홈강과 밟는 끝
	_paint(Vector3(x0, y - 5.0, -2.6), Vector3(x1, y + 7.0, -0.6), Parts.STEEL * 0.62, 0.32, 0.5)
	_paint(Vector3(x0, y + 5.0, -3.0), Vector3(x1, y + 8.0, 1.4), Parts.STEEL * 0.72, 0.34, 0.6)
	lip(x0, x1, y - 8.0, 3.2, 1.8, 0.18, -4.0)
	for i in 5:
		var rx: float = lerpf(x0 + 14.0, x1 - 14.0, float(i) / 4.0)
		_paint(Vector3(rx - 1.0, y - 4.0, -0.8), Vector3(rx + 1.0, y + 5.4, 0.8), Parts.STEEL * 0.6, 0.3, 0.4)
	# 띠등. 색은 게임이 입힌다(초록, 레버가 열어 준 길)
	k.put(Kit.S.BOX, Vector3(x, y - 3.6, 0.6), Vector3(w * 0.5 - 17.0, 0.9, 0.9), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.0, 0.0, 0.0, 0.0), "r": 0.5})
	# 줄을 거는 고리
	for s in [-1.0, 1.0]:
		var hx: float = x + (w * 0.5 - 10.0) * float(s)
		_paint(Vector3(hx - 5.4, y - 17.0, -6.0), Vector3(hx + 5.4, y + 4.0, -2.4), Parts.STEEL_L * 0.72, 0.36, 1.0)
		k.put(D.TORUS, Vector3(hx, y - 15.0, 0.0), Vector3(4.4, 4.4, 1.4), Kit.M.STEEL, {"tint": Parts.BARE * 0.8, "a": Vector4(1.3, 0.0, 0.0, 0.0)})
		_peg(Vector3(hx, y - 2.0, 0.6), 1.7, 0.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.7})

# ── 시간마다 내려오는 셔터 ──────────────────────────────────
# 두꺼운 문을 옆에서 본 모습이다. 문짝은 두 기둥 홈을 타고 상인방 위의 통으로 올라간다. x 는 문의 가운데, ground 는 바닥 높이.
# 문짝(두께 26, 높이 290)은 움직이므로 따로 찍는다(leaf). 상인방의 아랫변은 바닥에서 256 위다.

func shutter_leaf(x: float, y0: float, h: float) -> void:
	var y1: float = y0 + h
	var tint := Color(0.215, 0.224, 0.232)
	_paint(Vector3(x - 11.6, y0, -34.0), Vector3(x + 11.6, y1 - 8.0, -3.0), tint * 0.7, 0.3, 0.4)
	k.put(Kit.S.PLATES, Vector3(x, (y0 + y1 - 8.0) * 0.5, -3.0), Vector3(12.4, (h - 8.0) * 0.5, 2.8), Kit.M.PAINT, {"tint": tint, "wear": 0.30, "r": 1.2,
		"a": Vector4(13.0, 0.45, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.0), "takes": true, "seed": 540})
	for s in [-1.0, 1.0]:
		_paint(Vector3(x + 12.2 * float(s) - 1.2, y0, -34.0), Vector3(x + 12.2 * float(s) + 1.2, y1 - 7.0, 0.8), tint * 0.92, 0.36, 0.7, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 541 + int(s)})
	# 마디마다 홈을 타는 바퀴
	var y: float = y0 + 26.0
	while y < y1 - 40.0:
		_paint(Vector3(x - 8.6, y - 6.0, -1.0), Vector3(x + 8.6, y + 6.0, 1.8), Parts.STEEL * 0.62, 0.34, 1.0)
		_peg(Vector3(x, y, 2.6), 4.6, 1.6, Kit.M.STEEL, {"tint": Parts.BARE * 0.7, "r": 1.0})
		_peg(Vector3(x, y, 4.4), 1.8, 0.8, Kit.M.PAINT, {"tint": Parts.BLACK})
		for s in [-1.0, 1.0]:
			_peg(Vector3(x + 7.0 * float(s), y, 2.0), 1.1, 0.6, Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.6})
		y += 52.0
	# 움직이는 문이라는 노랑과 검정 빗금, 닿으면 멈추는 고무 끝
	_paint(Vector3(x - 14.0, y1 - 24.0, -34.0), Vector3(x + 14.0, y1 - 8.0, 2.6), SAFETY, 0.36, 0.8, Vector4(0.7, 0.0, 0.20, 0.0), {"seed": 545, "takes": true})
	k.mark(Kit.K.HAZARD, Vector3(x, y1 - 16.0, 2.6), Vector2(14.0, 8.0), Kit.F.WALL, INK, 1.0, Vector4(11.0, 1.0, 0.0, 0.0))
	k.put(D.RBOX, Vector3(x, y1 - 4.0, -16.0), Vector3(13.6, 4.0, 17.6), Kit.M.RUBBER, {"tint": Color(0.028, 0.028, 0.030), "r": 2.4})

# 상인방의 구동함과 그 위의 통, 문이 타는 두 기둥, 바닥의 문턱
func shutter(x: float, ground: float, ceiling: float) -> void:
	var y: float = ground - 256.0
	shutter_head(x, y)
	shutter_duct(x, ceiling, y - 40.0)
	shutter_guides(x, y - 6.0, ground)
	shutter_sill(x, ground)

func shutter_head(x: float, y: float) -> void:
	var tint: Color = Parts.STEEL * 0.92
	k.mass(Vector3(x - 52.0, y - 46.0, -48.0), Vector3(x + 52.0, y - 3.4, -5.6), {"tol": 5.0})
	_paint(Vector3(x - 50.0, y - 44.0, -46.0), Vector3(x + 50.0, y - 5.0, -8.0), tint, 0.32, 1.2, Vector4(0.8, 0.0, 0.0, 1.0), {"seed": 550, "takes": true})
	_paint(Vector3(x - 52.0, y - 46.0, -48.0), Vector3(x + 52.0, y - 41.6, -5.6), tint * 0.8, 0.40, 0.8, Vector4(0.7, 0.0, 0.0, 1.0))
	_paint(Vector3(x - 52.0, y - 8.0, -12.0), Vector3(x + 52.0, y - 3.4, -5.0), tint * 1.05, 0.42, 0.8)
	k.block(Vector3(x - 21.0, y - 9.0, -40.0), Vector3(x + 21.0, y + 0.4, -7.0), Kit.M.RUBBER, {"tint": Parts.BLACK, "r": 1.0})       # 문이 드나드는 틈의 고무
	# 문을 감는 전동기. 가운데에 가로로 누워 있고 냉각 날개가 있다
	k.put(Kit.S.CYL, Vector3(x, y - 25.0, -4.0), Vector3(8.4, 13.0, 8.4), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL_L * 0.70, "wear": 0.34, "r": 1.0, "b": Vector4(0.5, 0.0, 0.0, 0.8)})
	for i in 6:
		k.put(Kit.S.CYL, Vector3(x - 9.0 + 3.6 * float(i), y - 25.0, -4.0), Vector3(9.8, 0.7, 9.8), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL_L * 0.62, "wear": 0.4, "r": 0.3, "b": Vector4(0.4, 0.0, 0.0, 0.8)})
	for s in [-1.0, 1.0]:
		k.put(Kit.S.CYL, Vector3(x + 14.6 * float(s), y - 25.0, -4.0), Vector3(6.0, 2.2, 6.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL * 0.7, "wear": 0.4, "r": 0.8, "b": Vector4(0.4, 0.0, 0.0, 0.8)})
		_paint(Vector3(x + 34.0 * float(s) - 12.0, y - 34.0, -8.6), Vector3(x + 34.0 * float(s) + 12.0, y - 14.0, -5.6), tint * 0.62, 0.26, 1.2)      # 상태등이 앉는 자리
		for by in [y - 38.0, y - 11.6]:
			_peg(Vector3(x + 46.0 * float(s), float(by), -7.6), 1.7, 0.8, Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.6})
	_rod(Vector3(x + 4.0, y - 33.0, -3.0), Vector3(x + 4.0, y - 46.0, -9.0), 1.6, Parts.BLACK * 1.4, Kit.M.RUBBER)
	k.close()

func shutter_duct(x: float, y0: float, y1: float) -> void:
	var tint: Color = Parts.STEEL * 0.70
	k.mass(Vector3(x - 25.0, y0, -46.0), Vector3(x + 25.0, y1, -10.0), {"sides": "lr"})
	_paint(Vector3(x - 21.0, y0, -44.0), Vector3(x + 21.0, y1, -14.0), tint * 0.86, 0.30, 0.6, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 560, "takes": true})
	for s in [-1.0, 1.0]:
		_paint(Vector3(x + 22.0 * float(s) - 3.0, y0, -46.0), Vector3(x + 22.0 * float(s) + 3.0, y1, -10.0), tint, 0.34, 0.8, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 562 + int(s)})
	var y: float = y1 - 34.0
	while y > y0 + 6.0:
		_paint(Vector3(x - 25.0, y - 3.0, -46.0), Vector3(x + 25.0, y + 3.0, -8.6), tint * 1.05, 0.40, 0.7, Vector4(0.7, 0.0, 0.0, 1.0))
		_bolts(x - 20.0, x + 20.0, y, y, -8.0, 3, 1, 1.2, Parts.STEEL_L * 0.8)
		y -= 64.0
	k.close()

func shutter_guides(x: float, y0: float, y1: float) -> void:
	k.card(0.0)          # 문짝은 게임이 z = 0 에 그린다. 기둥을 제 깊이에 두면 화면 끝에서 16px 밀려 문짝이 홈을 벗어난다
	for s in [-1.0, 1.0]:
		var gx: float = x + 19.0 * float(s)
		_paint(Vector3(gx - 3.6, y0, -46.0), Vector3(gx + 3.6, y1, -38.0), Parts.STEEL * 0.48, 0.12, 0.6)
		_paint(Vector3(gx + 3.0 * float(s) - 0.9, y0, -46.0), Vector3(gx + 3.0 * float(s) + 0.9, y1, -32.0), Parts.STEEL * 0.60, 0.14, 0.4)
		var y: float = y1 - 30.0
		while y > y0 + 8.0:
			_peg(Vector3(gx - 0.6 * float(s), y, -37.6), 1.3, 0.6, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.62, "wear": 0.5})
			y -= 32.0
	k.uncard()

# 문이 닿는 자리. 쇠 문턱과 노란 빗금이 여기 서 있지 말라고 알린다.
func shutter_sill(x: float, ground: float, deep: float = 48.0) -> void:
	_floor()
	_paint(Vector3(x - 40.0, ground - 0.4, -deep), Vector3(x + 40.0, ground + 0.8, 2.0), SAFETY * 0.8, 0.46, 0.4, Vector4(0.5, 0.0, 0.22, 0.0), {"seed": 570, "takes": true})
	k.mark(Kit.K.HAZARD, Vector3(x, ground - 0.4, -deep * 0.5 + 1.0), Vector2(40.0, deep * 0.5 + 1.0), Kit.F.TOP, INK, 0.9, Vector4(16.0, 1.0, 0.0, 0.0))
	_paint(Vector3(x - 15.0, ground - 1.0, -deep), Vector3(x + 15.0, ground + 0.6, 2.6), Parts.STEEL_L * 0.50, 0.40, 0.4, Vector4(0.6, 0.0, 0.0, 0.5))
	k.close()

# ── 중간 관문 ─────────────────────────────────────────────
# 두 기둥과 위의 구동부가 두께 48 의 철문을 든다. top 은 문 위쪽 가운데이고 h 는 바닥까지의 높이. 문은 구동부 속으로 올라간다.
# 틀은 붙박이이고 문짝(gate_slab)은 따로 찍는다.

func gate_frame(top: Vector2, h: float) -> void:
	gate_head(top)
	for s in [-1.0, 1.0]:
		gate_post(top.x + 33.0 * float(s), top.y + 5.0, top.y + h, float(s))
		gate_shoe(top.x + 33.0 * float(s), top.y + h)
	# 문짝은 게임이 z = 0 에 그려 밀리지 않는데 기둥은 옆면이 보이게 제 깊이에 있어서, 화면 끝에서는 둘 사이가 9px 까지 벌어진다.
	# 문짝 뒤로 들어간 날개를 기둥에 달아 그 틈으로 뒷벽이 비치지 않게 한다
	k.card(-19.0)
	for s in [-1.0, 1.0]:
		var a: float = top.x + 13.0 * float(s)
		var b: float = top.x + 26.6 * float(s)
		_paint(Vector3(minf(a, b), top.y + 5.0, -26.0), Vector3(maxf(a, b), top.y + h - 3.0, -21.0), Parts.STEEL * 0.42, 0.26, 0.5, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 596 + int(s), "takes": true})
		_paint(Vector3(minf(a, a + 2.0 * float(s)), top.y + 5.0, -26.0), Vector3(maxf(a, a + 2.0 * float(s)), top.y + h - 3.0, -19.4), Parts.STEEL * 0.62, 0.34, 0.4)
	k.uncard()
	gate_sill(top.x, top.y + h)

func gate_head(top: Vector2) -> void:
	var x: float = top.x
	var y: float = top.y
	var tint: Color = Parts.STEEL * 0.92
	k.mass(Vector3(x - 60.0, y - 31.0, -58.0), Vector3(x + 60.0, y + 6.0, -10.0), {"tol": 5.0})
	_paint(Vector3(x - 58.0, y - 28.0, -56.0), Vector3(x + 58.0, y + 4.0, -14.0), tint, 0.32, 1.4, Vector4(0.8, 0.0, 0.0, 1.0), {"seed": 580, "takes": true})
	_paint(Vector3(x - 60.0, y - 31.0, -58.0), Vector3(x + 60.0, y - 26.4, -11.0), tint * 0.84, 0.40, 0.9, Vector4(0.7, 0.0, 0.0, 1.0))
	_paint(Vector3(x - 60.0, y + 1.0, -20.0), Vector3(x + 60.0, y + 6.0, -10.0), tint * 1.06, 0.42, 0.9)
	k.block(Vector3(x - 27.0, y - 1.0, -48.0), Vector3(x + 27.0, y + 9.0, -12.6), Kit.M.RUBBER, {"tint": Parts.BLACK, "r": 1.2})
	# 왼쪽은 통풍구, 오른쪽은 문을 끌어 올리는 기어
	_paint(Vector3(x - 50.0, y - 23.0, -14.6), Vector3(x - 6.0, y - 3.0, -12.6), tint * 0.76, 0.26, 0.8)
	for i in 6:
		_black(Vector3(x - 47.0 + 6.8 * float(i), y - 20.0, -13.0), Vector3(x - 43.4 + 6.8 * float(i), y - 6.0, -12.2))
	_paint(Vector3(x + 14.0, y - 25.0, -14.6), Vector3(x + 54.0, y - 1.4, -12.0), tint * 0.70, 0.28, 1.0)
	k.put(Kit.S.SHEAVE, Vector3(x + 34.0, y - 13.0, -9.6), Vector3(10.2, 10.2, 2.4), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.74, "wear": 0.42, "a": Vector4(2.4, 0.9, 3.0, 5.0), "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	_peg(Vector3(x + 34.0, y - 13.0, -6.6), 3.0, 1.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.8})
	for bx in [18.0, 50.0]:
		_peg(Vector3(x + float(bx), y - 21.0, -11.6), 1.5, 0.8, Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.6})
		_peg(Vector3(x + float(bx), y - 5.0, -11.6), 1.5, 0.8, Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.6})
	k.put(Kit.S.CYL, Vector3(x + 4.0, y - 13.0, -12.0), Vector3(5.6, 9.0, 5.6), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL_L * 0.6, "wear": 0.34, "r": 1.0, "b": Vector4(0.4, 0.0, 0.0, 0.8)})
	k.close()

# 기둥 하나. 문 쪽(s 의 반대쪽)으로 홈이 나 있고 볼트가 줄지어 박혀 있다.
func gate_post(x: float, y0: float, y1: float, s: float) -> void:
	var tint: Color = Parts.STEEL * 0.66
	k.mass(Vector3(x - 7.7, y0, -54.0), Vector3(x + 7.7, y1, -19.0), {"sides": "lr"})
	_paint(Vector3(x - 7.6, y0, -54.0), Vector3(x + 7.6, y1, -26.0), tint * 0.8, 0.28, 0.6, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 590 + int(s), "takes": true})
	for e in [-6.4, 6.4]:
		_paint(Vector3(x + float(e) - 1.3, y0, -54.0), Vector3(x + float(e) + 1.3, y1, -19.0), tint * 1.1, 0.34, 0.5)
	var y: float = y1 - 44.0
	while y > y0 + 6.0:
		_paint(Vector3(x - 5.0, y - 8.0, -27.0), Vector3(x + 5.0, y + 8.0, -23.6), tint * 1.05, 0.32, 0.6)
		for by in [-4.6, 4.6]:
			_peg(Vector3(x, y + float(by), -23.0), 1.6, 0.9, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.9, "wear": 0.6})
		y -= 74.0
	k.close()

func gate_shoe(x: float, ground: float) -> void:
	k.card(-14.0)
	_paint(Vector3(x - 13.0, ground - 3.6, -50.0), Vector3(x + 13.0, ground, -12.0), Parts.STEEL * 0.52, 0.30, 0.6, Vector4(0.7, 0.0, 0.0, 1.0))
	for e in [-10.0, 10.0]:
		k.put(Kit.S.CYL, Vector3(x + float(e), ground - 4.4, -16.0), Vector3(1.9, 1.3, 1.9), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.9, "wear": 0.4, "r": 0.4, "b": Vector4(0.4, 0.0, 0.0, 0.6)})
	k.uncard()

func gate_sill(x: float, ground: float, deep: float = 56.0) -> void:
	_floor()
	_paint(Vector3(x - 19.0, ground - 0.8, -deep), Vector3(x + 19.0, ground + 0.8, 2.0), SAFETY * 0.8, 0.46, 0.4, Vector4(0.5, 0.0, 0.22, 0.0), {"seed": 599, "takes": true})
	k.mark(Kit.K.HAZARD, Vector3(x, ground - 0.8, -deep * 0.5 + 1.0), Vector2(19.0, deep * 0.5 + 1.0), Kit.F.TOP, INK, 0.9, Vector4(16.0, 1.0, 0.0, 0.0))
	k.close()

# 두께 48 의 철문. 96 마다 가로 보가 있다. lock 이면 맨 아래 두 마디에 잠금 장치와 노란 빗금과 고무를 단다. y1 은 문의 맨 아래.
func gate_slab(x: float, y0: float, y1: float, lock: bool) -> void:
	var tint := Color(0.176, 0.186, 0.198)
	_paint(Vector3(x - 18.0, y0, -40.0), Vector3(x + 18.0, y1 - (7.0 if lock else 0.0), -7.0), tint * 0.72, 0.30, 0.5, Vector4(0.9, 0.0, 0.0, 0.0), {"seed": 600, "takes": true})
	for s in [-1.0, 1.0]:
		_paint(Vector3(x + 20.4 * float(s) - 3.6, y0, -42.0), Vector3(x + 20.4 * float(s) + 3.6, y1 - (7.0 if lock else 0.0), 0.0), tint, 0.32, 1.1, Vector4(0.9, 0.0, 0.0, 0.0), {"seed": 601 + int(s), "takes": true})
	var n: int = int(roundf((y1 - y0) / 96.0))
	for i in n:
		var y: float = y0 + 96.0 * float(i)
		_paint(Vector3(x - 24.0, y + 1.0, -42.0), Vector3(x + 24.0, y + 11.0, 1.8), tint * 1.06, 0.34, 1.2, Vector4(0.8, 0.0, 0.0, 1.0), {"seed": 604 + i, "takes": true})
		_bolts(x - 19.6, x + 19.6, y + 6.0, y + 6.0, 2.4, 4, 1, 1.5, Parts.STEEL_L * 0.9)
		for s in [-1.0, 1.0]:                                      # 기둥의 홈을 타는 바퀴
			k.put(Kit.S.CYL, Vector3(x + 25.4 * float(s), y + 6.0, -28.0), Vector3(4.2, 1.8, 4.2), Kit.M.STEEL, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.BARE * 0.6, "r": 0.6})
			for by in [34.0, 62.0]:
				_peg(Vector3(x + 20.4 * float(s), y + float(by), 0.4), 1.4, 0.7, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.9, "wear": 0.6})
		if not lock or i > 1 or n > 2:
			_paint(Vector3(x - 13.0, y + 19.0, -8.0), Vector3(x + 13.0, y + 88.0, -4.4), tint * 0.9, 0.26, 1.8, Vector4(0.9, 0.0, 0.0, 0.0), {"seed": 610 + i, "takes": true})
	if not lock:
		return
	# 잠금 장치. 양옆으로 뻗은 빗장이 기둥에 박힌다. 등은 게임이 얹는다
	var b: float = y1 - 148.0
	for by in [b + 9.0, b + 37.0]:
		_rod(Vector3(x - 27.0, by, -2.0), Vector3(x + 27.0, by, -2.0), 2.6, Parts.BARE * 0.8)
		for s in [-1.0, 1.0]:
			_paint(Vector3(x + 21.0 * float(s) - 2.4, by - 4.6, -3.0), Vector3(x + 21.0 * float(s) + 2.4, by + 4.6, 2.2), tint * 0.8, 0.3, 0.8)
	_paint(Vector3(x - 17.0, b, -7.0), Vector3(x + 17.0, b + 46.0, 3.6), Parts.STEEL * 0.56, 0.26, 2.0, Vector4(0.6, 0.0, 0.0, 0.6), {"seed": 620})
	_black(Vector3(x - 13.4, b + 3.6, 3.0), Vector3(x + 13.4, b + 17.4, 4.0))
	_paint(Vector3(x - 11.0, b + 21.0, 3.0), Vector3(x + 11.0, b + 41.0, 5.0), Parts.STEEL_L * 0.62, 0.30, 1.0)
	_peg(Vector3(x, b + 30.0, 5.6), 4.6, 0.9, Kit.M.STEEL, {"tint": Parts.BARE * 0.7})
	_black(Vector3(x - 1.1, b + 27.0, 6.0), Vector3(x + 1.1, b + 34.0, 6.8))
	_paint(Vector3(x - 24.6, y1 - 60.0, -42.0), Vector3(x + 24.6, y1 - 42.0, 2.4), SAFETY, 0.36, 0.9, Vector4(0.7, 0.0, 0.20, 0.0), {"seed": 622, "takes": true})
	k.mark(Kit.K.HAZARD, Vector3(x, y1 - 51.0, 2.4), Vector2(24.6, 9.0), Kit.F.WALL, INK, 1.0, Vector4(14.0, 1.0, 0.0, 0.0))
	_paint(Vector3(x - 14.0, y1 - 38.0, -8.0), Vector3(x + 14.0, y1 - 12.0, -4.4), tint * 0.86, 0.36, 1.6, Vector4(1.0, 0.0, 0.0, 0.0), {"seed": 623, "takes": true})
	k.put(D.RBOX, Vector3(x, y1 - 3.8, -20.0), Vector3(23.0, 3.8, 21.0), Kit.M.RUBBER, {"tint": Color(0.028, 0.028, 0.030), "r": 2.2})

# 레버에서 관문까지 벽을 따라가는 전선관. 레버 뒤에서 곧게 올라가 옆으로 꺾인다. pts 는 stage/StageMidGate.gd 가 넘기는 세 점과 같다.
# 관 위의 작은 등(pip)은 게임이 얹는다. 옆으로 가는 토막은 앵글에 얹혀 가고 끝은 관문 기둥의 배전함에 꽂힌다. 벽이 멀리 있는 방에서도 관이 떠 보이지 않는다.
func signal_pipe(pts: PackedVector2Array) -> void:
	k.card(0.0)          # 등과 함께 움직여야 한다
	var last: int = pts.size() - 1
	var side: float = signf(pts[last].x - pts[last - 1].x)
	for i in last:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1] + (Vector2(7.0 * side, 0.0) if i + 1 == last else Vector2.ZERO)      # 기둥의 가운데까지
		pipe_run(a, b)
		if absf(b.x - a.x) > absf(b.y - a.y):
			_paint(Vector3(minf(a.x, b.x), a.y + 3.2, PIPE_Z - 4.0), Vector3(maxf(a.x, b.x), a.y + 5.2, PIPE_Z + 4.0), Parts.STEEL * 0.56, 0.30, 0.3)
		pipe_box(b)
	k.uncard()

const PIPE_Z: float = -20.0

func pipe_run(a: Vector2, b: Vector2) -> void:
	k.bar(Kit.S.CYL, _v(a, PIPE_Z), _v(b, PIPE_Z), 2.9, 2.9, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.50, "r": 0.2, "wear": 0.10, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": false})
	var d: Vector2 = (b - a).normalized()
	var n: int = maxi(1, int((b - a).length() / 48.0))
	for i in n:                                                    # 벽에 문 새들
		var c: Vector2 = a.lerp(b, (float(i) + 0.5) / float(n))
		var h: Vector2 = d.abs() * 1.8 + Vector2(-d.y, d.x).abs() * 6.4
		k.put(Kit.S.BOX, _v(c, PIPE_Z - 1.6), _v(h, 1.9), Kit.M.PAINT, {"tint": Parts.STEEL * 0.62, "r": 0.5, "wear": 0.2, "b": Vector4(0.4, 0.0, 0.0, 0.0)})

func pipe_box(at: Vector2) -> void:
	_paint(_v(at - Vector2(7.0, 7.0), PIPE_Z - 6.0), _v(at + Vector2(7.0, 7.0), PIPE_Z + 4.6), Parts.STEEL_L * 0.6, 0.30, 1.0, Vector4(0.6, 0.0, 0.0, 1.0))
	for q in [Vector2(-4.4, -4.4), Vector2(4.4, 4.4)]:
		_peg(_v(at + q, PIPE_Z + 5.0), 1.1, 0.6, Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.6})

# ── 빛 차단막의 발광기 ─────────────────────────────────────
# 위아래 함과 그 둘을 잇는 가는 문틀. 막은 빛이라 게임이 그린다. top 은 막의 위쪽 가운데, h 는 바닥까지의 높이.

func emitters(top: Vector2, h: float) -> void:
	emitter_top(top.x, top.y)
	emitter_posts(top.x, top.y + 2.0, top.y + h - 8.0)
	emitter_foot(top.x, top.y + h)

func emitter_top(x: float, y: float) -> void:
	var tint: Color = Parts.STEEL * 0.92
	k.mass(Vector3(x - 36.0, y - 31.0, -40.0), Vector3(x + 36.0, y + 1.0, -2.0), {"tol": 5.0})
	_paint(Vector3(x - 34.0, y - 28.0, -38.0), Vector3(x + 34.0, y + 1.0, -4.0), tint, 0.30, 1.6, Vector4(0.8, 0.0, 0.0, 1.0), {"seed": 640, "takes": true})
	_paint(Vector3(x - 36.0, y - 31.0, -40.0), Vector3(x + 36.0, y - 26.0, -2.0), tint * 0.84, 0.38, 0.9, Vector4(0.7, 0.0, 0.0, 1.0))
	_paint(Vector3(x - 27.0, y - 21.0, -4.4), Vector3(x + 27.0, y - 8.0, -2.4), tint * 0.76, 0.26, 0.8)
	for i in 6:
		_black(Vector3(x - 23.6 + 8.4 * float(i), y - 18.6, -2.8), Vector3(x - 18.4 + 8.4 * float(i), y - 10.4, -2.0))
	for s in [-1.0, 1.0]:
		_peg(Vector3(x + 30.6 * float(s), y - 21.0, -3.6), 1.5, 0.8, Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.6})
		_peg(Vector3(x + 30.6 * float(s), y - 3.6, -3.6), 1.5, 0.8, Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.6})
	for lx in [-20.0, -7.0, 7.0, 20.0]:
		k.put(Kit.S.CYL, Vector3(x + float(lx), y + 0.6, -12.0), Vector3(4.6, 2.4, 4.6), Kit.M.PAINT, {"tint": Parts.STEEL * 0.4, "wear": 0.3, "r": 0.6})
		k.put(Kit.S.CYL, Vector3(x + float(lx), y + 2.8, -12.0), Vector3(3.0, 1.2, 3.0), Kit.M.GLOW, {"tint": Color(0.86, 0.94, 1.0), "b": Vector4(1.0, 0.0, 0.0, 0.0), "r": 0.6})
	k.close()

func emitter_posts(x: float, y0: float, y1: float) -> void:
	for s in [-1.0, 1.0]:
		_paint(Vector3(x + 32.0 * float(s) - 2.6, y0, -40.0), Vector3(x + 32.0 * float(s) + 2.6, y1, -30.0), Parts.STEEL * 0.58, 0.28, 0.7)

func emitter_foot(x: float, ground: float) -> void:
	var tint: Color = Parts.STEEL * 0.80
	k.mass(Vector3(x - 36.0, ground - 13.8, -44.0), Vector3(x + 36.0, ground, -2.0), {"sides": "lrt", "tol": 6.0})
	_paint(Vector3(x - 36.0, ground - 4.0, -44.0), Vector3(x + 36.0, ground, -2.0), tint * 0.8, 0.42, 0.8, Vector4(0.7, 0.0, 0.0, 1.0))
	_paint(Vector3(x - 31.0, ground - 11.0, -40.0), Vector3(x + 31.0, ground - 3.6, -8.0), tint, 0.34, 1.6, Vector4(0.7, 0.0, 0.0, 1.0), {"seed": 645, "takes": true})
	for lx in [-20.0, -7.0, 7.0, 20.0]:
		k.put(Kit.S.CYL, Vector3(x + float(lx), ground - 11.2, -14.0), Vector3(4.6, 1.4, 4.6), Kit.M.PAINT, {"tint": Parts.STEEL * 0.4, "wear": 0.3, "r": 0.6})
		k.put(Kit.S.CYL, Vector3(x + float(lx), ground - 12.8, -14.0), Vector3(3.0, 1.0, 3.0), Kit.M.GLOW, {"tint": Color(0.86, 0.94, 1.0), "b": Vector4(1.0, 0.0, 0.0, 0.0), "r": 0.6})
	for s in [-1.0, 1.0]:
		k.put(Kit.S.CYL, Vector3(x + 33.4 * float(s), ground - 4.6, -8.0), Vector3(1.7, 1.0, 1.7), Kit.M.STEEL, {"tint": Parts.BARE * 0.7, "r": 0.4})
	k.close()

# ── 표지판 ────────────────────────────────────────────────

# 접은 철판. 글은 게임이 얹으므로 가운데는 어둡고 고르다. 네 귀를 지키며 늘어난다.
func board(x: float, y: float, w: float, h: float) -> void:
	var lo := Vector2(x - w * 0.5, y - h * 0.5)
	var hi := Vector2(x + w * 0.5, y + h * 0.5)
	_paint(Vector3(lo.x, lo.y, -5.0), Vector3(hi.x, hi.y, -1.6), Color(0.062, 0.070, 0.084), 0.10, 0.6, Vector4(0.2, 0.0, 0.0, 0.0), {"seed": 660})
	for e in [[lo.x, lo.y, hi.x, lo.y + 3.0], [lo.x, hi.y - 3.0, hi.x, hi.y], [lo.x, lo.y, lo.x + 3.0, hi.y], [hi.x - 3.0, lo.y, hi.x, hi.y]]:
		_paint(Vector3(float(e[0]), float(e[1]), -5.0), Vector3(float(e[2]), float(e[3]), 0.6), Parts.STEEL_L * 0.72, 0.34, 1.0, Vector4(0.6, 0.0, 0.0, 1.0))
	for q in [Vector2(lo.x + 8.0, lo.y + 8.0), Vector2(hi.x - 8.0, lo.y + 8.0), Vector2(lo.x + 8.0, hi.y - 8.0), Vector2(hi.x - 8.0, hi.y - 8.0)]:
		_peg(_v(q, -1.2), 2.0, 0.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.7, "r": 0.5})

# ── 대피 칸 ───────────────────────────────────────────────
# 벽을 파낸 작은 방이다. 요원이 뒷벽 앞까지 걸어 들어가 숨는다. 방의 벽은 이 자리를 비워 두어야 한다(mounts 의 hole).
# 눈이 칸의 천장보다 높이 있어 천장은 보이지 않는다. 깊이는 뒤로 좁아지는 바닥과 옆벽, 작아진 뒷벽, 속에서 나오는 빛으로 읽힌다.
# 아래의 숫자는 게임이 요원을 칸 속에 그릴 때에도 쓴다. 가로와 세로는 칸의 가운데와 바닥에서 잰 것이다.
const NICHE: Rect2 = Rect2(-90.0, -142.0, 180.0, 142.0)      # 문틀 안쪽의 열린 네모. 가로는 판정의 폭(niche_half)과 같다
const NICHE_FRONT: float = -9.0       # 문틀의 앞면
const NICHE_REAR: float = -30.0       # 문틀의 뒷면. 칸 속에 선 것은 문틀의 앞뒤 두 네모가 겹친 자리로만 보인다
const NICHE_BACK: float = -126.0      # 뒷벽
const NICHE_FEET: float = -102.0      # 숨은 요원이 서는 깊이. 뒷벽에서 24 앞이다
const ICE: Color = Color(0.74, 0.90, 1.0)       # 칸 속을 밝히는 등. 하늘빛을 띤 흰색이다

# x 는 가운데, ground 는 바닥, half 는 반너비다.
#   wall   속의 벽 {"mat", "tint", "b", …}. 적지 않으면 콘크리트다
#   floor  속의 바닥 {"mat", "tint", "b", …}
#   sign   켜진 판에 적을 낱말의 열쇠 [큰 글자, 작은 글자]. 방의 words.json 에 있어야 한다. 적지 않으면 문틀 위에 등만 단다
#   light, power, lamp   천장에 매단 등의 색과 세기, 가운데에서 비킨 거리
#   alone  벽 없이 칸만 찍는다(sheet)
# recess 를 적은 방에서는 문틀과 판과 등만 뒤로 물러난다. 뒷벽과 숨은 요원이 서는 깊이(NICHE_BACK, NICHE_FEET)는 어느 방에서나 같다.
func niche(x: float, ground: float, half: float, o: Dictionary = {}) -> void:
	var front: float = NICHE_FRONT - recess
	var rear: float = NICHE_REAR - recess
	var top: float = ground + NICHE.position.y
	var wall: Dictionary = {"mat": Kit.M.CONCRETE, "tint": Parts.CONC * 0.60, "b": Vector4(0.0, 0.0, 0.7, 0.5), "r": 0.4, "takes": true, "seed": 680}
	wall.merge(o.get("wall", {}), true)
	var under: Dictionary = {"mat": Kit.M.CONCRETE, "tint": Parts.CONC * 0.52, "b": Vector4(45.0, 40.0, 0.5, 0.3), "takes": true, "seed": 684}
	under.merge(o.get("floor", {}), true)
	var alone: bool = bool(o.get("alone", false))      # 문틀 위로 넘겨다보이는 뒷벽과 옆벽의 윗몫을 낮추고, 천장은 부르는 쪽이 그늘로만 세운다
	# 뒷벽과 옆벽과 천장과 바닥
	k.card(NICHE_BACK)
	k.block(Vector3(x - half - 4.0, top + (6.0 if alone else -6.0), NICHE_BACK - 6.0), Vector3(x + half + 4.0, ground + 2.0, NICHE_BACK), int(wall["mat"]), wall)
	k.uncard()
	for s in [-1.0, 1.0]:
		var a: float = x + (half + 1.4) * float(s)
		var b: float = a + 4.0 * float(s)
		k.mass(Vector3(minf(a, b), top, NICHE_BACK), Vector3(maxf(a, b), ground, rear + 6.0), {"sides": "r" if float(s) < 0.0 else "l", "tol": 9.0})
		k.block(Vector3(minf(a, b), top + (6.0 if alone else 0.0), NICHE_BACK), Vector3(maxf(a, b), ground, rear + 6.0), int(wall["mat"]), wall)
		_rod(Vector3(a - 5.5 * float(s), ground - 32.0, rear - 10.0), Vector3(a - 5.5 * float(s), ground - 32.0, NICHE_BACK + 5.5), 1.5, Parts.STEEL_L * 0.8, Kit.M.PAINT)
		k.close()
	if not alone:
		niche_lid(x, ground, half, wall)
	k.solid(Vector3(x - half - 1.4, ground - 0.3, NICHE_BACK), Vector3(x + half + 1.4, ground + 6.0, front - 7.0), int(under["mat"]), under, {"sides": "t"})
	# 등을 붙이고 설 때 잡는 봉
	k.card(NICHE_BACK + 6.0)
	_rod(Vector3(x - half + 5.0, ground - 32.0, NICHE_BACK + 5.5), Vector3(x + half - 5.0, ground - 32.0, NICHE_BACK + 5.5), 1.5, Parts.STEEL_L * 0.8, Kit.M.PAINT)
	for t in [-0.70, -0.24, 0.24, 0.70]:
		_rod(Vector3(x + half * float(t), ground - 32.0, NICHE_BACK + 5.5), Vector3(x + half * float(t), ground - 30.5, NICHE_BACK), 1.2, Parts.STEEL)
	k.uncard()
	# 문틀 바로 뒤에 내려 단 등. 게임은 z -18 보다 뒤에 있는 면을 가라앉히므로 등을 더 깊이 달면 꺼진 것처럼 잿빛으로 보인다. 빛은 뒷벽까지 고루 닿도록 칸의 가운데쯤에서 낸다
	if lamps:
		var lamp := Vector3(x + float(o.get("lamp", 0.0)), top + 16.0, rear + 4.0)
		var col: Color = o.get("light", ICE)
		k.card(lamp.z)
		for dx in [-24.0, 24.0]:
			_rod(Vector3(lamp.x + float(dx), top - 1.0, lamp.z), Vector3(lamp.x + float(dx), lamp.y - 5.0, lamp.z), 1.0, Parts.STEEL, Kit.M.PAINT)
		_paint(lamp + Vector3(-35.0, -6.0, -5.0), lamp + Vector3(35.0, -1.0, 5.0), Parts.STEEL_L * 0.8, 0.30, 1.0)
		for dx in [-33.0, 33.0]:
			_paint(lamp + Vector3(float(dx) - 2.0, -3.0, -4.6), lamp + Vector3(float(dx) + 2.0, 3.4, 4.6), Parts.STEEL_L * 0.8, 0.30, 0.8)
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.put(Kit.S.BOX, lamp + Vector3(0.0, 0.8, 0.0), Vector3(31.0, 1.6, 3.6), Kit.M.LAMP, {"tint": col, "b": Vector4(4.0, 0.0, 0.0, 0.0), "r": 0.8})
		k.kind = keep
		k.uncard()
		k.rect_light(lamp + Vector3(0.0, 3.2, -20.0), Vector3(31.0, 0.0, 0.0), Vector3(0.0, 0.0, 3.6), Vector3(0.0, 1.0, 0.0), col, float(o.get("power", 34.0)), 66.0, 89.0, group)
	# 벽을 파낸 자리에 두른 쇠 문틀
	var iron: Color = Parts.STEEL * 0.62
	for s in [-1.0, 1.0]:
		var a: float = x + half * float(s)
		var b: float = a + 11.0 * float(s)
		k.mass(Vector3(minf(a, b), top - 6.0, rear), Vector3(maxf(a, b), ground, front), {"sides": "lr"})
		_paint(Vector3(minf(a, b), top - 6.0, rear), Vector3(maxf(a, b), ground, front), iron, 0.40, 1.0, Vector4(0.7, 0.0, 0.0, 0.0), {"seed": 688 + int(s), "takes": true})
		for by in [20.0, 71.0, 122.0]:
			_peg(Vector3(a + 6.6 * float(s), top + float(by), front + 0.5), 1.6, 0.8, Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.6})
		k.close()
	k.mass(Vector3(x - half - 11.0, top - 12.0, front - 6.4), Vector3(x + half + 11.0, top, front), {"sides": ""})      # 벽의 앞면까지만 짓는다. 벽에 묻힌 윗면까지 담으면 인방 위로 밝은 줄이 비친다
	_paint(Vector3(x - half - 11.0, top - 12.0, front - 6.4), Vector3(x + half + 11.0, top, front), iron, 0.40, 1.0, Vector4(0.7, 0.0, 0.0, 1.0), {"seed": 690, "takes": true})
	k.close()
	if o.has("sign"):
		refuge_sign(x, top - 33.0, o["sign"])
	else:
		refuge_lamp(x, top - 17.0)
	# 문턱의 하늘색 띠. VEIL 이 이 띠를 보고 들어가라고 말한다
	# 칸의 바닥과 방의 바닥에 걸친 얇은 판이라 제 윗면을 따로 굽는다. 방의 바닥에 담으면 나중에 그려지는 칸의 바닥이 뒤쪽을 덮고, 자갈이 낮게 깔린 선로에서는 아예 빠진다
	k.mass(Vector3(x - half + 1.0, ground - 1.2, rear + 4.0), Vector3(x + half - 1.0, ground + 1.0, front + 9.8), {"sides": "t", "look": "floor"})
	k.block(Vector3(x - half + 1.0, ground - 1.2, rear + 4.0), Vector3(x + half - 1.0, ground + 1.0, front + 9.8), Kit.M.PAINT, {"tint": Color(0.094, 0.430, 0.550), "wear": 0.36, "r": 0.4, "b": Vector4(0.3, 0.0, 0.18, 0.0), "seed": 692})
	k.close()

# 칸의 천장. 눈이 천장보다 높아 보이지는 않고 칸 속에 그늘만 드리운다. 칸만 홀로 찍을 때는 문틀 위로 넘겨다보이므로 sheet 의 hide 로 부른다.
func niche_lid(x: float, ground: float, half: float, wall: Dictionary = {}) -> void:
	var top: float = ground + NICHE.position.y
	k.solid(Vector3(x - half - 4.0, top - 6.0, NICHE_BACK), Vector3(x + half + 4.0, top, -20.0 - recess), int(wall.get("mat", Kit.M.CONCRETE)), wall, {"sides": "b"})

# 칸의 이름을 적은 켜진 판. y 는 가운데다. 사람을 그리지 않는다. 사람과 방패를 나란히 그렸더니 화장실 표시로 읽혔다.
func refuge_sign(x: float, y: float, words: Array) -> void:
	var high: Array = [12.5, 7.6]
	var wide: Array[float] = []
	var sum: float = 0.0
	for i in words.size():
		var r: Rect2 = k._glyph_at.get(str(words[i]), Rect2(0.0, 0.0, 3.0, 1.0))
		wide.append(float(high[i]) * r.size.x / r.size.y)
		sum += wide[-1] + (8.0 if i > 0 else 0.0)
	var half: float = sum * 0.5 + 9.0
	var z: float = NICHE_FRONT - recess
	k.card(z)
	_paint(Vector3(x - half - 2.4, y - 11.4, z - 7.0), Vector3(x + half + 2.4, y + 11.4, z - 1.0), Parts.STEEL * 0.7, 0.30, 1.2)
	k.block(Vector3(x - half, y - 9.0, z - 2.0), Vector3(x + half, y + 9.0, z - 0.2), Kit.M.PAINT, {"tint": Color(0.030, 0.056, 0.105), "wear": 0.0, "r": 0.3, "b": Vector4(0.0, 0.0, 0.66, 0.0), "takes": true, "seed": 694})
	var at: float = x - sum * 0.5
	for i in words.size():
		k.letters(str(words[i]), Vector3(at + wide[i] * 0.5, y, z - 0.2), float(high[i]), Kit.F.WALL, Color(0.80, 0.90, 0.95), 1.2)
		at += wide[i] + 8.0
	k.uncard()

# 글자가 어울리지 않는 방에서 문틀 위에 다는 등. 멀리서도 숨을 자리가 어디인지 보인다.
func refuge_lamp(x: float, y: float) -> void:
	var z: float = NICHE_FRONT - recess
	k.card(z)
	_paint(Vector3(x - 27.0, y - 4.5, z - 7.0), Vector3(x + 27.0, y + 3.5, z + 1.0), Parts.STEEL * 0.7, 0.30, 1.2)
	k.put(Kit.S.BOX, Vector3(x, y, z + 0.6), Vector3(23.0, 2.0, 1.2), Kit.M.GLOW, {"tint": Color(0.52, 0.74, 0.88), "b": Vector4(1.0, 0.0, 0.0, 0.0), "r": 0.8})
	k.uncard()

# ── 줍는 것 ───────────────────────────────────────────────
# 스스로 빛나는 물건이라 방의 빛과 상관없이 늘 같은 모습이다. 색은 게임이 입힌다.

func gem(x: float, y: float) -> void:
	k.put(D.GEM, Vector3(x, y, 0.0), Vector3(11.4, 15.6, 11.4), X.CRYSTAL, {"tint": Color.WHITE, "rot": Vector3(0.0, 17.0, 0.0), "a": Vector4(6.0, -0.16, 0.06, 0.0), "b": Vector4(1.15, 1.0, 0.8, 0.0), "seed": 9})

func cross(x: float, y: float) -> void:
	# 짙은 테와 붉은 몸과 속의 흰 십자. 밝은 벽 앞에서도 테가 모양을 지킨다
	k.put(D.CROSS, Vector3(x, y, -7.0), Vector3(15.6, 15.6, 2.0), X.CRYSTAL, {"tint": Color.WHITE, "r": 2.0, "a": Vector4(6.6, 0.0, 0.0, 0.0), "b": Vector4(0.10, 0.0, 0.0, 1.0), "seed": 4})
	k.put(D.CROSS, Vector3(x, y, -2.0), Vector3(13.6, 13.6, 4.6), X.CRYSTAL, {"tint": Color.WHITE, "r": 2.6, "a": Vector4(5.4, 0.0, 0.0, 0.0), "b": Vector4(0.80, 0.6, 0.0, 1.0), "seed": 5})
	k.put(D.CROSS, Vector3(x, y, 2.6), Vector3(9.8, 9.8, 1.8), X.CRYSTAL, {"tint": Color.WHITE, "wear": 0.74, "r": 1.2, "a": Vector4(2.3, 0.0, 0.0, 0.0), "b": Vector4(1.5, 0.0, 0.0, 1.0), "seed": 6})

# 곧게 늘어진 쇠줄. 게임이 48 씩 이어 붙인다.
func rope(x: float, y0: float, y1: float, z: float = 0.0, r: float = 1.1) -> void:
	k.bar(Kit.S.CYL, Vector3(x, y0, z), Vector3(x, y1, z), r, r, Kit.M.ROPE, {"tint": Color(0.230, 0.232, 0.235), "r": 0.2})

# 떨어지는 발판을 매단 감개. 벽에 박은 들보 위에서 전동기가 양쪽 물레를 돌려 줄을 푼다. x, y 는 들보 아랫변의 가운데이고 줄은 y 에서 나온다.
func drop_hoist(x: float, y: float, w: float) -> void:
	var half: float = w * 0.5 + 6.0
	var tint: Color = Parts.STEEL * 0.92
	k.card(0.0)          # 줄은 게임이 z = 0 에 그린다. 물레도 거기에 담아야 줄이 물레에서 미끄러지지 않는다
	k.bar(Kit.S.HBEAM, Vector3(x - half, y - 9.0, -15.0), Vector3(x + half, y - 9.0, -15.0), 9.0, 9.0, Kit.M.PAINT, {"tint": tint, "wear": 0.34, "r": 0.5, "a": Vector4(1.6, 1.2, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 1.0), "takes": true, "seed": 530}, 90.0)
	for s in [-1.0, 1.0]:
		# 벽에 붙은 받침과 비스듬한 버팀대
		var bx: float = x + (half - 7.0) * float(s)
		_paint(Vector3(bx - 5.0, y - 26.0, -48.0), Vector3(bx + 5.0, y + 20.0, -44.0), tint * 0.8, 0.36, 0.8, Vector4(0.8, 0.0, 0.0, 1.0))
		k.bar(Kit.S.BOX, Vector3(bx, y + 14.0, -44.0), Vector3(bx, y - 1.0, -20.0), 2.2, 2.2, Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.36, "r": 0.4})
		_bolts(bx, bx, y - 21.0, y + 15.0, -43.4, 1, 2, 1.4)
		# 물레. 줄은 여기서 곧장 내려간다
		var rx: float = x + (w * 0.5 - 10.0) * float(s)
		k.put(Kit.S.SHEAVE, Vector3(rx, y - 6.0, 0.6), Vector3(8.0, 8.0, 2.4), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.8, "wear": 0.44, "a": Vector4(2.0, 0.9, 2.6, 4.0), "b": Vector4(0.5, 0.0, 0.0, 0.0)})
		_paint(Vector3(rx - 3.0, y - 18.0, -4.0), Vector3(rx + 3.0, y - 4.0, -1.8), tint * 0.86, 0.36, 0.6)
		_peg(Vector3(rx, y - 6.0, 3.6), 2.0, 0.9, Kit.M.STEEL, {"tint": Parts.BARE * 0.8})
	# 가운데의 감개. 줄 두 가닥이 양쪽 물레로 간다
	k.put(Kit.S.CYL, Vector3(x, y - 20.0, -13.0), Vector3(7.6, 11.0, 7.6), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL_L * 0.70, "wear": 0.36, "r": 1.0, "b": Vector4(0.5, 0.0, 0.0, 0.9)})
	for i in 5:
		k.put(Kit.S.CYL, Vector3(x - 7.2 + 3.6 * float(i), y - 20.0, -13.0), Vector3(8.8, 0.7, 8.8), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL_L * 0.60, "wear": 0.4, "r": 0.3, "b": Vector4(0.4, 0.0, 0.0, 0.9)})
	for s in [-1.0, 1.0]:
		_paint(Vector3(x + 12.6 * float(s) - 1.6, y - 28.0, -21.0), Vector3(x + 12.6 * float(s) + 1.6, y - 11.0, -5.0), tint * 0.8, 0.34, 0.9, Vector4(0.6, 0.0, 0.0, 0.9))
		k.bar(Kit.S.CYL, Vector3(x + 10.0 * float(s), y - 14.0, -2.0), Vector3(x + (w * 0.5 - 10.0) * float(s), y - 13.4, 0.6), 0.9, 0.9, Kit.M.ROPE, {"tint": Color(0.230, 0.232, 0.235), "r": 0.2})
	k.uncard()

# ── 위험 장치의 틀 ─────────────────────────────────────────
# 물줄기, 김, 물방울, 번개는 게임이 그린다. 여기서는 그것이 나오는 쇠붙이만 짓는다. 주황으로 켜지는 경고등은 켜지고 꺼지므로 따로 찍는다.

# 방류구. 받침 속에서 올라온 관이 옆으로 꺾여 물을 뿜고, 위에 얹힌 전동기가 관 속의 문을 들어 올린다. s 는 뿜는 쪽(1 오른쪽, -1 왼쪽)이다.
# 관의 축은 바닥에서 46 위, 입구는 가운데에서 30 떨어져 있다(DischargeJet.MOUTH_Y, MOUTH_X).
func outlet(x: float, ground: float, s: float = 1.0) -> void:
	var z: float = -27.0
	var axis: float = ground - 39.8          # 관은 게임 면보다 27 뒤에 있어 화면에서 6 올라가 보인다. 물이 나오는 높이(46)에 입구가 오게 그만큼 내려 짓는다
	var iron := Color(0.086, 0.150, 0.174)
	var pipe: Dictionary = {"tint": iron, "wear": 0.28, "r": 0.8, "b": Vector4(0.7, 0.0, 0.0, 0.3), "takes": true, "seed": 900}
	# 콘크리트 받침과 바닥판
	k.mass(Vector3(x - 29.0, ground - 13.0, -50.0), Vector3(x + 29.0, ground, -4.0), {"sides": "lrt"})
	k.block(Vector3(x - 29.0, ground - 13.0, -50.0), Vector3(x + 29.0, ground + 0.4, -4.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.62, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.9, "r": 2.4, "takes": true, "seed": 901})
	k.block(Vector3(x - 28.0, ground - 13.5, -49.0), Vector3(x + 28.0, ground - 12.0, -5.4), Kit.M.PLAIN, {"tint": Color(0.050, 0.056, 0.050), "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6, "takes": true, "seed": 908})      # 늘 젖어 물때가 앉은 윗면
	k.close()
	k.card(0.0)
	_paint(Vector3(x - 19.0, ground - 15.4, -46.0), Vector3(x + 19.0, ground - 12.6, -8.0), iron * 0.8, 0.45, 0.6, Vector4(1.0, 0.0, 0.0, 0.8))
	for e in [-15.4, 15.4]:
		k.put(Kit.S.CYL, Vector3(x + float(e), ground - 16.6, -12.0), Vector3(1.9, 1.4, 1.9), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.9, "wear": 0.5, "r": 0.4, "b": Vector4(0.8, 0.0, 0.0, 0.6)})
	# 곧은 관과 이음테
	k.put(Kit.S.CYL, Vector3(x, ground - 28.0, z), Vector3(11.4, 14.0, 11.4), Kit.M.PAINT, pipe)
	k.put(Kit.S.CYL, Vector3(x, ground - 18.0, z), Vector3(15.4, 2.6, 15.4), Kit.M.PAINT, _with(pipe, {"tint": iron * 1.2, "wear": 0.34, "seed": 902}))
	for a in [-64.0, -32.0, 0.0, 32.0, 64.0]:
		var q := Vector2.UP.rotated(deg_to_rad(float(a)))
		k.put(Kit.S.CYL, Vector3(x + q.x * 13.4, ground - 21.4, z - q.y * 13.4), Vector3(1.5, 1.3, 1.5), Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.6, "r": 0.4, "b": Vector4(1.0, 0.0, 0.0, 0.4)})
	# 꺾이는 몸통과 옆으로 뻗은 관
	k.put(Kit.S.BALL, Vector3(x, axis, z), Vector3(14.8, 15.4, 15.4), Kit.M.PAINT, _with(pipe, {"seed": 903}))
	k.put(Kit.S.CYL, Vector3(x + 13.0 * s, axis, z), Vector3(13.4, 12.0, 13.4), Kit.M.PAINT, _with(pipe, {"rot": Vector3(0.0, 0.0, 90.0), "seed": 904}))
	for e in [[19.6, 17.6, 1.7], [24.2, 19.0, 2.1]]:
		k.put(Kit.S.CYL, Vector3(x + float(e[0]) * s, axis, z), Vector3(float(e[1]), float(e[2]), float(e[1])), Kit.M.PAINT, _with(pipe, {"rot": Vector3(0.0, 0.0, 90.0), "tint": iron * 1.25, "wear": 0.34, "seed": 905}))
	for a in [-70.0, 70.0]:
		var q := Vector2.RIGHT.rotated(deg_to_rad(float(a)))
		k.put(Kit.S.CYL, Vector3(x + 21.0 * s, axis + q.y * 16.0, z + q.x * 16.0), Vector3(1.5, 5.2, 1.5), Kit.M.STEEL, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.BARE * 0.7, "r": 0.4})
	# 관의 까만 입
	k.put(Kit.S.CYL, Vector3(x + 26.4 * s, axis, z), Vector3(13.0, 0.6, 13.0), Kit.M.PLAIN, _with(DULL, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.008, 0.009, 0.010)}))
	# 목과 전동기
	k.put(Kit.S.CYL, Vector3(x, axis - 17.0, z), Vector3(9.0, 4.0, 9.0), Kit.M.PAINT, pipe)
	k.put(Kit.S.CYL, Vector3(x, axis - 20.4, z), Vector3(13.0, 1.8, 13.0), Kit.M.PAINT, _with(pipe, {"tint": iron * 1.2, "wear": 0.34, "seed": 906}))
	for e in [-9.0, 9.0]:
		_rod(Vector3(x + float(e), axis - 20.0, z + 7.0), Vector3(x + float(e), axis - 30.0, z + 7.0), 1.5, Parts.BARE * 0.7)
	_rod(Vector3(x, axis - 20.0, z + 2.0), Vector3(x, axis - 30.0, z + 2.0), 1.9, Parts.BARE)
	_paint(Vector3(x - 13.0, ground - 84.0, z - 12.0), Vector3(x + 13.0, ground - 68.0, z + 10.0), Parts.STEEL_L * 0.62, 0.36, 2.6, Vector4(0.8, 0.0, 0.0, 1.0), {"seed": 907, "takes": true})
	k.put(Kit.S.CYL, Vector3(x - 10.0 * s, ground - 76.0, z), Vector3(7.4, 8.4, 7.4), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL_L * 0.52, "wear": 0.36, "r": 1.6, "b": Vector4(0.6, 0.0, 0.0, 0.8)})
	k.put(Kit.S.SHEAVE, Vector3(x + 4.0 * s, ground - 75.6, z + 11.6), Vector3(5.6, 5.6, 1.3), Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.5, "a": Vector4(1.2, 0.6, 1.7, 3.0), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	# 전동기의 전선. 뒤로 내려가 바닥으로 들어간다
	_rod(Vector3(x - 16.0 * s, ground - 72.0, z - 6.0), Vector3(x - 21.0 * s, ground - 60.0, z - 12.0), 1.7, Parts.BLACK * 1.5, Kit.M.RUBBER)
	_rod(Vector3(x - 21.0 * s, ground - 60.0, z - 12.0), Vector3(x - 21.0 * s, ground - 10.0, z - 12.0), 1.7, Parts.BLACK * 1.5, Kit.M.RUBBER)
	# 문을 매단 돌쩌귀의 받침
	_paint(Vector3(x + 25.4 * s - 2.6, axis - 22.6, z - 3.0), Vector3(x + 25.4 * s + 2.6, axis - 16.6, z + 13.0), iron * 1.0, 0.34, 0.8, Vector4(0.8, 0.0, 0.0, 0.0))
	k.uncard()
	# 새어 흐른 녹물과 물때
	k.mark(Kit.K.RUN, Vector3(x + 20.0 * s, axis + 10.0, z + 12.0), Vector2(10.0, 14.0), Kit.F.WALL, Color(0.115, 0.060, 0.030), 0.5, Vector4(5.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.SPLASH, Vector3(x, ground - 6.0, -4.0), Vector2(30.0, 8.0), Kit.F.WALL, Color(0.050, 0.062, 0.044), 0.8)

# 입구를 덮은 철판. 물에 밀려 열리고 제 무게로 닫힌다. x, y 는 매달린 축이고 닫힌 모습이다.
func outlet_flap(x: float, y: float) -> void:
	var iron := Color(0.150, 0.196, 0.210)
	k.put(D.RCYL, Vector3(x + 2.6, y + 19.6, 0.0), Vector3(17.8, 1.7, 17.8), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": iron, "wear": 0.36, "r": 0.8, "b": Vector4(1.0, 0.0, 0.0, 0.0), "takes": true, "seed": 915})
	k.put(D.RCYL, Vector3(x + 5.0, y + 19.6, 0.0), Vector3(11.0, 1.6, 11.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": iron * 0.9, "wear": 0.36, "r": 1.4, "b": Vector4(1.0, 0.0, 0.0, 0.0), "seed": 916})
	k.bar(Kit.S.BOX, Vector3(x, y, 13.0), Vector3(x + 5.4, y + 20.0, 13.0), 2.6, 1.6, Kit.M.PAINT, {"tint": iron * 1.1, "wear": 0.36, "r": 0.4})
	_peg(Vector3(x, y, 14.4), 3.0, 2.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.7, "r": 0.8})

# 입구 테에 박힌 경고등 넷. x 는 테의 가운데, axis 는 관의 축이다. 물을 뿜기 전에 주황으로 달아오른다.
func outlet_lamps(x: float, axis: float) -> void:
	for i in 4:
		var y: float = axis - 12.6 + 8.4 * float(i)
		_paint(Vector3(x - 3.0, y - 3.2, -3.0), Vector3(x + 3.0, y + 3.2, -0.4), Parts.BLACK, 0.2, 0.8)
		k.put(D.RBOX, Vector3(x, y, -0.2), Vector3(1.9, 2.2, 1.2), X.CRYSTAL, {"tint": Color.WHITE, "r": 0.9, "b": Vector4(0.78, 0.6, 0.0, 2.0), "seed": 7})

# 증기 분출구. 바닥에 볼트로 조인 낮은 쇠 상자이고 위는 창살이다. 속은 깊고 까맣다. x 는 가운데, y 는 놓인 바닥의 높이다. 김의 폭은 64 다(SteamVent.WIDTH).
func vent(x: float, y: float) -> void:
	var z0: float = -25.0
	var z1: float = -3.0
	var tint: Color = Parts.STEEL * 0.66
	k.card(0.0)
	# 바닥에 깔린 깃과 볼트
	_paint(Vector3(x - 43.0, y - 1.9, z0 - 3.0), Vector3(x + 43.0, y + 0.4, z1 + 2.0), tint * 0.80, 0.34, 0.5, Vector4(0.8, 0.0, 0.0, 0.9), {"seed": 930})
	for bx in [-39.6, 39.6]:
		for bz in [-22.0, -7.0]:
			k.put(Kit.S.CYL, Vector3(x + float(bx), y - 2.8, float(bz)), Vector3(1.7, 1.2, 1.7), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.6, "wear": 0.4, "r": 0.4, "b": Vector4(0.8, 0.0, 0.0, 0.6)})
	# 네 벽과 까만 속
	_paint(Vector3(x - 36.0, y - 8.6, z1 - 3.0), Vector3(x + 36.0, y - 1.0, z1), tint, 0.34, 0.7, Vector4(0.9, 0.0, 0.0, 0.9), {"seed": 931, "takes": true})
	_paint(Vector3(x - 36.0, y - 8.6, z0), Vector3(x + 36.0, y - 1.0, z0 + 3.0), tint, 0.30, 0.7, Vector4(0.6, 0.0, 0.0, 1.0))
	for s in [-1.0, 1.0]:
		_paint(Vector3(x + 34.4 * float(s) - 1.6, y - 8.6, z0), Vector3(x + 34.4 * float(s) + 1.6, y - 1.0, z1), tint, 0.30, 0.7, Vector4(0.6, 0.0, 0.0, 1.0))
	_black(Vector3(x - 33.0, y - 3.0, z0 + 2.0), Vector3(x + 33.0, y - 2.2, z1 - 2.0))
	# 창살. 굵은 살이 앞뒤로 걸리고 가운데를 가로대가 잡는다
	for i in 7:
		var bx: float = x - 27.9 + 9.3 * float(i)
		_paint(Vector3(bx - 1.5, y - 9.2, z0 + 1.0), Vector3(bx + 1.5, y - 5.6, z1 - 1.0), Parts.STEEL_L * 0.46, 0.34, 0.5, Vector4(0.8, 0.0, 0.0, 0.4), {"seed": 940 + i})
	_paint(Vector3(x - 33.0, y - 8.6, -15.2), Vector3(x + 33.0, y - 5.0, -12.8), Parts.STEEL_L * 0.34, 0.3, 0.4, Vector4(0.6, 0.0, 0.0, 0.6))
	# 경고등이 박힌 비스듬한 자리
	for i in 6:
		k.put(Kit.S.BOX, Vector3(x - 27.5 + 11.0 * float(i), y - 4.8, z1 + 0.1), Vector3(3.0, 4.2, 0.5), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 34.0), "tint": Color(0.010, 0.010, 0.011), "r": 0.6})
	k.uncard()
	k.mark(Kit.K.RUN, Vector3(x - 8.0, y - 4.0, z1), Vector2(30.0, 5.0), Kit.F.WALL, Color(0.115, 0.060, 0.030), 0.6, Vector4(5.0, 0.0, 0.0, 0.0))

func vent_lamps(x: float, y: float) -> void:
	for i in 6:
		k.put(D.RBOX, Vector3(x - 27.5 + 11.0 * float(i), y - 4.8, -2.2), Vector3(2.4, 3.6, 1.0), X.CRYSTAL, {"rot": Vector3(0.0, 0.0, 34.0), "tint": Color.WHITE, "r": 0.8, "b": Vector4(0.78, 0.6, 0.0, 2.0), "seed": 7})

# 응축수가 떨어지는 관. 위에서 내려온 관이 이음테 아래에서 좁아지고, 끝에 물때가 맺혀 있다. y 는 물방울이 맺히는 높이(CondensateDrip.src_y), top 은 관의 위 끝이다.
func drip_pipe(x: float, y: float, top: float) -> void:
	var z: float = -16.0
	var iron := Color(0.120, 0.200, 0.228)
	var o: Dictionary = {"tint": iron, "wear": 0.24, "r": 0.5, "b": Vector4(0.5, 0.0, 0.0, 0.2), "takes": true, "seed": 950}
	k.card(0.0)
	k.bar(Kit.S.CYL, Vector3(x, top, z), Vector3(x, y - 8.0, z), 5.8, 5.8, Kit.M.PAINT, o)
	# 볼트로 맞물린 이음테 두 장
	for e in [[-14.6, 10.2, 1.9], [-9.6, 10.6, 2.1]]:
		k.put(Kit.S.CYL, Vector3(x, y + float(e[0]), z), Vector3(float(e[1]), float(e[2]), float(e[1])), Kit.M.PAINT, _with(o, {"tint": iron * 1.3, "wear": 0.30, "seed": 951}))
	for a in [-58.0, 0.0, 58.0]:
		var q := Vector2.UP.rotated(deg_to_rad(float(a)))
		k.put(Kit.S.CYL, Vector3(x + q.x * 8.4, y - 12.0, z - q.y * 8.4), Vector3(1.4, 5.8, 1.4), Kit.M.PAINT, {"tint": Parts.STEEL_L * 1.1, "wear": 0.4, "r": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.2)})
	# 좁아지는 끝. 놋쇠 꼭지에 물때가 허옇게 앉았다
	k.put(Kit.S.CYL, Vector3(x, y - 5.0, z), Vector3(7.0, 2.8, 7.0), Kit.M.PAINT, _with(o, {"r": 1.6}))
	k.put(Kit.S.CYL, Vector3(x, y + 0.6, z), Vector3(4.5, 4.0, 4.5), Kit.M.PAINT, _with(o, {"tint": Color(0.46, 0.35, 0.17), "wear": 0.2, "r": 0.9, "b": Vector4(0.6, 0.0, 0.0, 0.0), "seed": 952}))
	k.put(Kit.S.CYL, Vector3(x, y + 4.6, z), Vector3(3.2, 0.5, 3.2), Kit.M.PLAIN, _with(DULL, {"tint": Color(0.010, 0.011, 0.012)}))
	k.uncard()
	k.mark(Kit.K.RUN, Vector3(x + 1.0, y - 6.0, z + 6.0), Vector2(8.0, 9.0), Kit.F.WALL, Color(0.42, 0.46, 0.45), 0.6, Vector4(5.0, 0.0, 0.0, 0.0))

# 선로 신호등. 렌즈 하나가 초록에서 빨강으로 바뀌는 신호기다. 벽에 볼트로 박은 판에서 관이 내려와 둥근 표적판과 차양이 달린 등을 매단다.
# 등의 가운데는 바닥에서 258 위이고 빛은 게임이 그린다(TrainHazard._draw_lamp). roof 는 벽판의 높이다.
# 방과 함께 구울 때는 roof 를 화면 밖에 둔다. 그러면 천장이 어디에 있든 관이 그 속으로 들어간다.
func track_signal(x: float, ground: float, roof: float) -> void:
	var z: float = -12.0               # 대피 칸의 안전 표지(앞면 z -11) 위에 걸리는 자리가 있어 그보다 앞에 둔다
	var y: float = ground - 259.0      # 게임 면보다 뒤에 있어 화면에서 1 내려가 보인다
	var iron: Color = Parts.STEEL_L * 0.62
	var o: Dictionary = {"tint": iron, "wear": 0.32, "r": 0.5, "b": Vector4(0.6, 0.0, 0.0, 0.2), "takes": true, "seed": 990}
	k.card(0.0)
	# 벽판, 볼트 넷, 앞으로 굽은 목
	_paint(Vector3(x - 13.0, roof - 9.0, z - 15.0), Vector3(x + 13.0, roof + 9.0, z - 12.0), iron * 0.86, 0.36, 1.2, Vector4(0.8, 0.0, 0.0, 0.4), {"seed": 991, "takes": true})
	_bolts(x - 9.6, x + 9.6, roof - 5.8, roof + 5.8, z - 11.6, 2, 2, 1.7)
	k.bar(Kit.S.CYL, Vector3(x, roof, z - 12.0), Vector3(x, roof, z), 3.4, 3.4, Kit.M.PAINT, o)
	k.put(Kit.S.BALL, Vector3(x, roof, z), Vector3(4.4, 4.4, 4.4), Kit.M.PAINT, o)
	# 매단 관과 위아래의 조임쇠, 곁을 따라 내려오는 전선
	k.bar(Kit.S.CYL, Vector3(x, roof, z), Vector3(x, y - 17.0, z), 3.1, 3.1, Kit.M.PAINT, _with(o, {"seed": 992}))
	for e in [[roof + 7.0, 4.7, 2.4], [y - 20.6, 5.6, 2.4]]:
		k.put(Kit.S.CYL, Vector3(x, float(e[0]), z), Vector3(float(e[1]), float(e[2]), float(e[1])), Kit.M.PAINT, _with(o, {"tint": iron * 1.25, "wear": 0.45, "seed": 993}))
	k.bar(Kit.S.CYL, Vector3(x + 5.4, roof + 8.0, z + 0.6), Vector3(x + 5.4, y - 18.0, z + 0.6), 1.3, 1.3, Kit.M.RUBBER, {"tint": Color(0.030, 0.031, 0.034), "r": 0.3, "takes": false})
	for t in [0.36, 0.72]:
		var cy: float = lerpf(roof, y - 17.0, float(t))
		_paint(Vector3(x - 4.2, cy - 1.5, z + 1.0), Vector3(x + 7.6, cy + 1.5, z + 3.8), Parts.STEEL_L * 0.8, 0.45, 0.6, Vector4(0.6, 0.0, 0.0, 0.3))
	# 렌즈를 돌리는 기계가 든 함. 윗면은 검게 두어 밟는 자리로 보이지 않게 한다
	_paint(Vector3(x - 11.0, y - 17.0, z - 9.0), Vector3(x + 11.0, y + 14.0, z + 3.0), iron * 0.8, 0.30, 1.6, Vector4(0.8, 0.0, 0.0, 0.9), {"seed": 994, "takes": true})
	_paint(Vector3(x - 12.4, y - 19.0, z - 10.0), Vector3(x + 12.4, y - 16.6, z + 4.2), iron * 0.62, 0.26, 0.8, Vector4(0.6, 0.0, 0.0, 1.0))
	# 등 둘레를 어둡게 하는 둥근 표적판과 테, 나사 넷
	_peg(Vector3(x, y, z + 4.4), 17.0, 0.8, Kit.M.PAINT, {"tint": Color(0.034, 0.035, 0.038), "wear": 0.12, "r": 0.3, "b": Vector4(0.5, 0.0, 0.0, 0.3), "seed": 995})
	k.put(Kit.S.TUBE, Vector3(x, y, z + 5.0), Vector3(17.6, 1.7, 17.6), Kit.M.PAINT, _with(o, {"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(1.5, 0.0, 0.0, 0.0), "tint": iron * 1.1, "wear": 0.44, "seed": 996}))
	for a in [45.0, 135.0, 225.0, 315.0]:
		var q := Vector2.RIGHT.rotated(deg_to_rad(float(a))) * 13.4
		_peg(Vector3(x + q.x, y + q.y, z + 5.6), 1.2, 0.6, Kit.M.PAINT, {"tint": Parts.STEEL_L, "wear": 0.6})
	# 렌즈 자리와 그것을 두른 차양
	_peg(Vector3(x, y, z + 5.6), 9.0, 0.5, Kit.M.PLAIN, _with(DULL, {"tint": Color(0.012, 0.013, 0.014)}))
	k.put(Kit.S.TUBE, Vector3(x, y, z + 11.0), Vector3(10.4, 6.0, 10.4), Kit.M.PAINT, _with(o, {"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(1.5, 0.0, 0.0, 0.0), "tint": iron * 0.7, "wear": 0.40, "seed": 997}))
	k.uncard()
	k.mark(Kit.K.RUN, Vector3(x - 1.0, y + 12.6, z + 5.2), Vector2(9.0, 5.0), Kit.F.WALL, Color(0.115, 0.060, 0.030), 0.6, Vector4(5.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(x - 9.0, roof + 7.0, z - 12.0), Vector2(5.0, 5.0), Kit.F.WALL, Color(0.115, 0.060, 0.030), 0.7, Vector4(5.0, 0.0, 0.0, 0.0))

# 절연 기둥. 쇠 받침 위에 주름진 사기 애자가 서고 머리에 쇠공이 얹혀 있다. 바깥쪽에서 땅속 전선이 올라와 물린다. s 는 전선이 올라오는 쪽(1 왼쪽, -1 오른쪽)이다.
# 쇠공의 가운데는 바닥에서 29 위다(ElectricArc.TIP_Y).
func arc_post(x: float, y: float, s: float = 1.0) -> void:
	var z: float = -14.0
	var up: float = 3.5            # 게임 면보다 14 뒤에 있어 화면에서 그만큼 올라가 보인다. 번개가 나오는 자리에 쇠공이 오게 내려 짓는다
	var glaze: Dictionary = {"tint": Color(0.200, 0.080, 0.046), "wear": 0.0, "r": 0.9, "b": Vector4(0.0, 0.0, 0.0, 0.0), "seed": 960}
	# 받침과 볼트
	_paint(Vector3(x - 12.0, y - 2.6, z - 11.0), Vector3(x + 12.0, y + 0.4, z + 11.0), Parts.STEEL * 0.8, 0.30, 0.6, Vector4(0.8, 0.0, 0.0, 0.9), {"seed": 961})
	for bx in [-9.0, 9.0]:
		k.put(Kit.S.CYL, Vector3(x + float(bx), y - 3.4, z + 8.0), Vector3(1.7, 1.2, 1.7), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.7, "wear": 0.4, "r": 0.4, "b": Vector4(1.0, 0.0, 0.0, 0.4)})
	k.put(Kit.S.CYL, Vector3(x, y - 4.6, z), Vector3(6.6, 2.4, 6.6), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.62, "wear": 0.4, "r": 0.8, "b": Vector4(0.8, 0.0, 0.0, 0.5)})
	# 애자 세 겹
	k.put(Kit.S.CYL, Vector3(x, y - 12.6, z), Vector3(3.8, 8.0, 3.8), Kit.M.PAINT, glaze)
	for i in 3:
		var w: float = 8.6 - 0.9 * float(i)
		var at: float = y - 7.6 - 4.9 * float(i)
		k.put(Kit.S.BALL, Vector3(x, at + 0.6, z), Vector3(w, 2.7, w), Kit.M.PAINT, _with(glaze, {"seed": 962 + i}))
		k.put(Kit.S.CYL, Vector3(x, at + 1.7, z), Vector3(w * 0.80, 0.8, w * 0.80), Kit.M.PAINT, _with(glaze, {"tint": Color(0.090, 0.038, 0.024), "r": 0.3}))
	# 머리. 그을린 쇠공을 놋쇠 물림쇠가 잡고 있다
	k.put(Kit.S.CYL, Vector3(x, y - 24.2 + up, z), Vector3(4.4, 1.5, 4.4), Kit.M.PAINT, {"tint": Color(0.260, 0.180, 0.080), "wear": 0.4, "r": 0.5, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
	k.put(Kit.S.BALL, Vector3(x, y - 29.0 + up, z), Vector3(5.0, 5.0, 5.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.62, "wear": 0.4, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true, "seed": 966})
	# 땅속에서 올라온 전선
	var ox: float = x - 14.0 * s
	k.put(Kit.S.CYL, Vector3(ox, y - 2.0, z - 3.0), Vector3(3.4, 2.4, 3.4), Kit.M.PAINT, {"tint": Parts.STEEL * 0.9, "wear": 0.3, "r": 0.6, "b": Vector4(0.8, 0.0, 0.0, 0.5)})
	_rod(Vector3(ox, y - 2.0, z - 3.0), Vector3(ox, y - 13.0, z - 3.0), 1.7, Parts.BLACK * 1.6, Kit.M.RUBBER)
	_rod(Vector3(ox, y - 13.0, z - 3.0), Vector3(x - 5.4 * s, y - 21.0, z), 1.7, Parts.BLACK * 1.6, Kit.M.RUBBER)
	k.put(Kit.S.CYL, Vector3(x - 5.4 * s, y - 20.8, z), Vector3(1.7, 2.4, 1.7), Kit.M.STEEL, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.42, 0.22, 0.10), "r": 0.3})

# 두 기둥을 잇는 바닥의 전선. 피복이 벗겨져 구리가 드러난 자리가 있다.
func arc_cable(x0: float, x1: float, y: float) -> void:
	var z: float = -14.0
	k.bar(Kit.S.CYL, Vector3(x0, y - 2.3, z), Vector3(x1, y - 2.3, z), 2.3, 2.3, Kit.M.RUBBER, {"tint": Parts.BLACK * 1.5, "r": 0.2})
	k.bar(Kit.S.CYL, Vector3(x0, y - 1.7, z + 6.4), Vector3(x1, y - 1.7, z + 6.4), 1.7, 1.7, Kit.M.STEEL, {"tint": Color(0.34, 0.165, 0.075), "r": 0.2, "b": Vector4(0.2, 0.0, 0.0, 0.0), "wear": 0.2})

# 전선을 바닥에 눌러 두는 고정쇠
func arc_clamp(x: float, y: float) -> void:
	var z: float = -14.0
	_paint(Vector3(x - 3.6, y - 6.4, z - 5.0), Vector3(x + 3.6, y - 4.4, z + 9.6), Parts.STEEL_L * 0.50, 0.34, 0.5, Vector4(1.0, 0.0, 0.0, 0.8), {"seed": 970})
	_paint(Vector3(x - 3.6, y - 5.4, z + 8.2), Vector3(x + 3.6, y + 0.2, z + 9.8), Parts.STEEL_L * 0.56, 0.34, 0.4, Vector4(1.0, 0.0, 0.0, 0.0), {"seed": 971})
	_peg(Vector3(x, y - 2.8, z + 10.0), 1.3, 0.7, Kit.M.PAINT, {"tint": Parts.STEEL_L * 1.1, "wear": 0.7})

# 전기가 흐르는 구간 하나. x0 과 x1 은 두 기둥의 자리다(맵 자료의 arc_zones). 고정쇠의 간격은 ElectricArc 와 같다.
func arc(x0: float, x1: float, y: float) -> void:
	k.card(0.0)
	arc_cable(x0, x1, y)
	arc_post(x0, y, 1.0)
	arc_post(x1, y, -1.0)
	var n: int = maxi(2, int((x1 - x0) / 70.0))
	for i in range(1, n):
		arc_clamp(lerpf(x0, x1, float(i) / float(n)), y)
	k.uncard()

# 물과 돌이 닿는 벽과 바닥에 자국을 남긴다. 방의 벽과 바닥과 발판을 지은 다음에 부른다. back 은 뒷벽의 앞면(z)이고, front 는 바닥 앞 모서리의 z 다.
# 자국은 지을 때 takes 를 참으로 둔 것에만 앉는다. 이 자국을 보고 물이 어디까지 차고 무엇이 어디에 떨어지는지 안다.
#   물이 차오르는 방(water_level)     가장 높이 찼을 때의 물 높이에 물때 한 줄이 남고, 그 아래는 젖어 어둡다
#   방류구가 있는 방(discharge_jets)  물줄기가 쓸고 가는 바닥이 끝까지 젖어 있다
#   물방울이 떨어지는 방(drips)       방울이 부서지는 자리가 둥글게 젖어 있다. 관 밑에 발판이 있으면 그 발판이다
#   돌이 떨어지는 방(debris_zones)    돌이 닿는 면이 갈라지고 돌가루가 앉아 있다. 발판 밑에는 돌이 닿지 않으므로 깨끗하다
func stains(map: Dictionary, back: float, front: float = 8.0) -> void:
	var ground: float = MapData.ground_y(map)
	var wide: float = (map["world_size"] as Vector2).x
	var water: Dictionary = map.get("water_level", {})
	if not water.is_empty():
		tide(-90.0, wide + 90.0, float(water["high_y"]), ground, back)
	var deep: float = 24.0
	var z: float = front - deep
	for e in map.get("discharge_jets", []):
		var d: Dictionary = e
		var s: float = signf(float(d.get("dir", 1)))
		var from: float = float(d["x"]) + 26.0 * s
		var len: float = float(d.get("len", 480.0)) + 20.0
		var at: float = 0.0
		var i: int = 0
		while at < len:
			var half: float = 74.0 + 16.0 * sin(float(i) * 2.2)
			k.mark(Kit.K.OIL, Vector3(from + (at + half * 0.7) * s, ground, z), Vector2(half, deep), Kit.F.TOP, Color.BLACK, 0.8)
			if i % 2 == 0:
				k.mark(Kit.K.POOL, Vector3(from + (at + half * 0.7) * s, ground, z + 4.0), Vector2(half * 0.62, deep * 0.62), Kit.F.TOP, Color.BLACK, 1.0)
			at += half * 1.3
			i += 1
	for e in map.get("debris_zones", []):
		for s in struck(map, float((e as Dictionary)["x_min"]), float((e as Dictionary)["x_max"])):
			scars(float(s[0]), float(s[1]), float(s[2]), front)
	for e in map.get("drips", []):
		var x: float = float((e as Dictionary)["x"])
		var src: float = float((e as Dictionary).get("src_y", 210.0))
		var land: float = ground
		for f in map.get("platforms", []):
			var q: Vector2 = (f as Dictionary).get("pos", Vector2.ZERO)
			if absf(x - q.x) <= float((f as Dictionary).get("w", 220.0)) * 0.5 and q.y > src and q.y < land:
				land = q.y
		k.mark(Kit.K.OIL, Vector3(x, land, z), Vector2(44.0, deep), Kit.F.TOP, Color.BLACK, 0.9)
		k.mark(Kit.K.POOL, Vector3(x, land, z + 3.0), Vector2(30.0, deep * 0.72), Kit.F.TOP, Color.BLACK, 1.0)

# 벽에 남은 물 높이. x0~x1 은 가로 범위, high 는 가장 높이 찼을 때의 물 높이, z 는 벽의 앞면이다.
func tide(x0: float, x1: float, high: float, ground: float, z: float) -> void:
	var hh: float = (ground - high) * 0.5
	var x: float = x0
	var i: int = 0
	while x < x1:
		var w: float = 200.0 + 60.0 * sin(float(i) * 2.4)
		var cx: float = x + w * 0.5
		k.mark(Kit.K.DAMP, Vector3(cx, high + hh * 1.5, z), Vector2(w * 0.72, hh * 1.5), Kit.F.WALL, Color.BLACK, 0.95)
		k.mark(Kit.K.RUN, Vector3(cx, high + minf(hh, 44.0), z), Vector2(w * 0.56, minf(hh, 44.0)), Kit.F.WALL, Color(0.030, 0.041, 0.026), 0.85, Vector4(9.0, 0.45, 0.0, 0.0))
		k.mark(Kit.K.STRIPE, Vector3(cx, high, z), Vector2(w * 0.56, 2.8 + 0.7 * sin(float(i) * 1.7)), Kit.F.WALL, Color(0.36, 0.365, 0.30), 0.70)
		k.mark(Kit.K.STRIPE, Vector3(cx + 24.0, high + 11.0 + 2.0 * sin(float(i) * 3.1), z), Vector2(w * 0.44, 1.8), Kit.F.WALL, Color(0.180, 0.190, 0.140), 0.52)
		k.mark(Kit.K.SPLASH, Vector3(cx, ground - minf(hh, 26.0), z), Vector2(w * 0.66, minf(hh, 26.0)), Kit.F.WALL, Color(0.034, 0.044, 0.028), 0.75)
		x += w
		i += 1

# ── 컨베이어 ───────────────────────────────────────────────
# 바닥을 파고 앉힌 운반대다. 고무판의 옆날개에 화살표 판이 리벳으로 붙어 함께 흐르고, 양 끝은 베어링 함이 덮는다.
# 화살표 판은 덮개 밑으로 숨어야 하므로 판과 덮개는 게임이 늘 그린다. 방에 함께 굽는 것은 고무판과 옆날개와 구덩이 속이다.
# x0 과 x1 은 벨트의 두 끝, y 는 밟는 높이, dir 은 흐르는 쪽이다(맵 자료의 conveyors).

# 가로로 한결같은 부분. back 은 고무판이 뒤로 뻗는 깊이(z)다.
func belt_run(x0: float, x1: float, y: float, back: float) -> void:
	k.block(Vector3(x0, y + 0.2, back), Vector3(x1, y + 4.0, 1.0), Kit.M.RUBBER, {"tint": Color(0.026, 0.026, 0.028), "r": 1.4, "b": Vector4(0.0, 0.0, 0.0, 0.84), "takes": true, "seed": 980})      # 늘 도는 고무라 먼지가 앉지 않아 바닥보다 어둡다
	lip(x0, x1, y, 2.4, 3.0, 0.18, -3.4)
	_paint(Vector3(x0, y + 2.2, -3.0), Vector3(x1, y + 15.6, 1.0), Color(0.042, 0.043, 0.045), 0.14, 0.4, Vector4(0.2, 0.0, 0.0, 0.0), {"seed": 981, "takes": true})
	_paint(Vector3(x0, y + 15.0, -10.0), Vector3(x1, y + 19.4, 5.0), Parts.STEEL * 0.62, 0.30, 0.9, Vector4(0.8, 0.0, 0.0, 0.6), {"seed": 982, "takes": true})

# 흐르는 화살표 판. 앞선 화살표가 밝고 뒤따르는 것은 바랬다. 오른쪽으로 흐르는 모습이고 원점은 뒤쪽 화살표의 자리다.
func belt_arrow(x: float, y: float) -> void:
	_paint(Vector3(x - 11.0, y + 2.8, 0.6), Vector3(x + 17.0, y + 15.2, 1.8), Parts.STEEL * 0.44, 0.28, 0.7, Vector4(0.5, 0.0, 0.0, 0.0), {"seed": 984, "takes": true})
	for e in [[-9.0, 4.8], [-9.0, 13.2], [15.0, 4.8], [15.0, 13.2]]:
		_peg(Vector3(x + float(e[0]), y + float(e[1]), 2.0), 1.1, 0.5, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.8, "wear": 0.5})
	for e in [[0.0, 0.34, 0.05], [8.6, 1.0, 0.22]]:
		var ox: float = x + float(e[0])
		for s in [-1.0, 1.0]:
			k.bar(Kit.S.BOX, Vector3(ox - 3.4, y + 9.0 + 4.9 * float(s), 2.0), Vector3(ox + 1.9, y + 9.0 - 0.6 * float(s), 2.0), 1.45, 0.5, Kit.M.PAINT, {"tint": SAFETY * float(e[1]), "wear": 0.24, "r": 0.2, "b": Vector4(0.3, 0.0, float(e[2]), 0.0), "seed": 985})

# 끝을 덮은 베어링 함. 흘러 나가는 끝은 축이 노랗다. 화살표 판이 이 밑으로 들고 난다.
func belt_cap(x: float, y: float, out_: bool) -> void:
	var tint: Color = Parts.STEEL_L * 0.66
	_paint(Vector3(x - 19.0, y + 0.3, -12.0), Vector3(x + 19.0, y + 20.0, 5.0), tint, 0.32, 1.6, Vector4(0.8, 0.0, 0.0, 0.3), {"seed": 986, "takes": true})
	lip(x - 19.0, x + 19.0, y, 2.4, 6.0, 0.18, -3.4)
	_bolts(x - 15.6, x + 15.6, y + 5.6, y + 16.4, 5.6, 2, 2, 1.4)
	_peg(Vector3(x, y + 11.0, 5.6), 7.6, 1.6, Kit.M.PAINT, {"tint": Parts.STEEL * 0.5, "wear": 0.3, "r": 0.8, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	_peg(Vector3(x, y + 11.0, 7.4), 5.2, 1.2, Kit.M.PAINT, {"tint": SAFETY if out_ else Parts.STEEL_L * 0.9, "wear": 0.30, "r": 0.6, "b": Vector4(0.3, 0.0, 0.20 if out_ else 0.0, 0.0), "seed": 987})
	_peg(Vector3(x, y + 11.0, 8.8), 1.8, 0.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.6, "r": 0.4})

# 바닥에 앉은 컨베이어 하나. 구덩이는 p.ground 가 배치 자료를 읽어 바닥판 속에 미리 파 둔다(Parts.WELL).
func belt(x0: float, x1: float, y: float, dir: float) -> void:
	# 고무판의 윗면은 바닥과 한 평면이고, 옆날개에는 게임이 화살표 판과 덮개를 얹는다
	k.mass(Vector3(x0 - 6.0, y, -46.0), Vector3(x1 + 6.0, y + 19.4, 3.0), {"sides": "t", "with": base, "look": "floor"})
	belt_run(x0 - 6.0, x1 + 6.0, y, -46.0)
	k.close()
	# 구덩이의 뒤쪽을 덮은 철판과, 고무판이 들고 나는 양 끝의 빗살판, 구덩이 가장자리의 앵글.
	# 철판은 고무판의 윗면보다 밑으로 내려오지 않게 얇게 둔다. 두꺼우면 그 앞면이 바닥의 윗면 그림에 검은 줄로 남아 고무판을 덮는다.
	var a: float = x0 - Parts.WELL.x
	var b: float = x1 + Parts.WELL.x
	var o: Dictionary = {"seed": 996, "takes": true}
	_floor()
	_paint(Vector3(a, y - 0.4, Parts.WELL.z - 4.0), Vector3(b, y + 0.3, -46.2), Parts.STEEL * 0.56, 0.36, 0.6, Vector4(0.8, 0.0, 0.0, 0.4), o)
	for e in [[a, x0 + 1.0], [x1 - 1.0, b]]:
		_paint(Vector3(float(e[0]), y - 0.6, -47.0), Vector3(float(e[1]), y + 0.3, -13.0), Parts.STEEL_L * 0.62, 0.34, 0.8, Vector4(0.6, 0.0, 0.0, 0.3), o)
	for i in int((x1 - x0) / 96.0) + 1:
		k.put(Kit.S.CYL, Vector3(x0 + 96.0 * float(i), y - 0.7, -54.0), Vector3(1.7, 0.6, 1.7), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.7, "wear": 0.5, "r": 0.3})
	for e in [a - 4.5, b]:
		_paint(Vector3(float(e), y - 0.3, Parts.WELL.z), Vector3(float(e) + 4.5, y + Parts.WELL.y, _brink() + 0.6), Parts.STEEL * 0.6, 0.42, 0.5, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 997})
	k.close()
	belt_pit(x0, x1, y, dir)

# 장치가 선 바닥의 앞 끝(z)
func _brink() -> float:
	return (k.masses[base]["hi"] as Vector3).z if base >= 0 else 9.0

# 구덩이 속. 양 끝의 바퀴에 고무판이 감기고, 흘러 나가는 쪽 바퀴를 사슬로 돌리는 전동기가 바닥에 앉아 있다.
# 앞이 트여 있어서 옆날개 밑으로 돌아가는 고무판과 굴림대와 전동기가 보인다.
func belt_pit(x0: float, x1: float, y: float, dir: float) -> void:
	var iron: Color = Parts.STEEL * 1.3      # 빛이 앞으로만 드는 자리라 밝은 칠이라야 기계로 읽힌다
	var a: float = x0 - Parts.WELL.x
	var b: float = x1 + Parts.WELL.x
	var low: float = y + Parts.WELL.y
	var edge: float = _brink()
	k.mass(Vector3(a, low, Parts.WELL.z), Vector3(b, low + 3.0, edge), {"sides": "t", "look": "pit"})
	k.block(Vector3(a, low, Parts.WELL.z), Vector3(b, low + 3.0, edge), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.36, "b": Vector4(0.0, 0.0, 0.0, 0.8), "takes": true, "seed": 990})
	k.close()
	k.block(Vector3(a - 6.0, y + 4.0, Parts.WELL.z - 4.0), Vector3(b + 6.0, low + 3.0, Parts.WELL.z), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.30, "b": Vector4(0.0, 0.0, 0.0, 0.9), "takes": true, "seed": 989})
	if base >= 0:
		k.face(base, "r", Vector3(a - 30.0, y, Parts.WELL.z), Vector3(a, low, edge))
		k.face(base, "l", Vector3(b, y, Parts.WELL.z), Vector3(b + 30.0, low, edge))
	k.card(-5.0)
	for e in [x0, x1]:
		var cx: float = float(e)
		var cy: float = y + 18.0
		_peg(Vector3(cx, cy, -8.0), 13.6, 4.0, Kit.M.PAINT, {"tint": iron * 0.9, "wear": 0.4, "r": 1.0, "b": Vector4(0.6, 0.0, 0.0, 0.0), "seed": 991})
		k.put(Kit.S.SHEAVE, Vector3(cx, cy, -2.4), Vector3(13.2, 13.2, 1.6), Kit.M.PAINT, {"tint": iron * 1.4, "wear": 0.45, "a": Vector4(2.4, 0.8, 4.4, 5.0), "b": Vector4(0.6, 0.0, 0.0, 0.0), "seed": 992})
		_peg(Vector3(cx, cy, 0.4), 3.4, 2.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.6, "r": 0.8})
		_paint(Vector3(cx - 4.4, cy + 3.0, -7.0), Vector3(cx + 4.4, low, -3.0), iron * 0.8, 0.36, 0.8)
		_paint(Vector3(cx - 9.0, low - 2.0, -12.0), Vector3(cx + 9.0, low + 0.4, 0.0), iron * 0.8, 0.4, 0.4)
	# 밑으로 돌아가는 고무판과 그것을 받치는 굴림대. 전동기가 있는 자리는 비운다
	var at: float = (x1 if dir > 0.0 else x0) - 84.0 * dir
	k.block(Vector3(x0, y + 31.0, -42.0), Vector3(x1, y + 33.0, -5.0), Kit.M.RUBBER, {"tint": Color(0.030, 0.030, 0.032), "r": 0.8})
	var n: int = maxi(2, int(roundf((x1 - x0) / 74.0)))
	for i in range(1, n):
		var rx: float = lerpf(x0, x1, float(i) / float(n))
		if absf(rx - at) > 38.0:
			_peg(Vector3(rx, y + 36.6, -24.0), 3.6, 20.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.36, "r": 0.8})
			_peg(Vector3(rx, y + 36.6, -2.6), 1.7, 1.8, Kit.M.PAINT, {"tint": iron * 1.3, "wear": 0.4})
			_paint(Vector3(rx - 1.8, y + 26.0, -4.6), Vector3(rx + 1.8, y + 39.4, -2.8), iron * 0.9, 0.36, 0.4)
	# 뼈대. 긴 홈강과 다리
	k.bar(Kit.S.CHANNEL, Vector3(x0 + 17.0, y + 24.0, -3.0), Vector3(x1 - 17.0, y + 24.0, -3.0), 3.6, 2.0, Kit.M.PAINT, {"tint": iron * 0.9, "wear": 0.34, "r": 0.3, "a": Vector4(1.2, 0.0, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.7), "seed": 993})
	var legs: int = maxi(1, int(roundf((x1 - x0) / 230.0)))
	for i in legs:
		var lx: float = lerpf(x0, x1, (float(i) + 0.5) / float(legs))
		_paint(Vector3(lx - 3.0, y + 25.0, -8.0), Vector3(lx + 3.0, low, -3.6), iron * 0.8, 0.36, 0.6)
		_paint(Vector3(lx - 7.0, low - 2.0, -12.0), Vector3(lx + 7.0, low + 0.4, 0.0), iron * 0.8, 0.4, 0.4)
	# 전동기와 감속기와 사슬
	_paint(Vector3(at - 24.0, low - 2.6, -34.0), Vector3(at + 24.0, low + 0.4, -8.0), iron * 0.7, 0.36, 0.6)
	k.put(Kit.S.CYL, Vector3(at - 7.0 * dir, low - 9.4, -21.0), Vector3(6.8, 15.0, 6.8), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.150, 0.205, 0.216), "wear": 0.30, "r": 1.4, "b": Vector4(0.6, 0.0, 0.0, 0.3), "takes": true, "seed": 994})
	for i in 5:
		k.put(Kit.S.CYL, Vector3(at - 7.0 * dir - 11.0 + 5.4 * float(i), low - 9.4, -21.0), Vector3(7.6, 0.8, 7.6), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.130, 0.178, 0.188), "wear": 0.36, "r": 0.4})
	_paint(Vector3(at + 14.0 * dir - 7.0, low - 16.4, -30.0), Vector3(at + 14.0 * dir + 7.0, low - 2.0, -10.0), iron, 0.34, 1.4, Vector4(0.6, 0.0, 0.0, 0.6), {"seed": 995})
	k.put(Kit.S.SHEAVE, Vector3(at + 14.0 * dir, low - 9.4, -6.0), Vector3(5.6, 5.6, 1.4), Kit.M.PAINT, {"tint": iron * 1.4, "wear": 0.4, "a": Vector4(1.4, 0.7, 1.9, 4.0), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	var end := Vector3(x1 if dir > 0.0 else x0, y + 18.0, -5.0)
	for s in [-1.0, 1.0]:
		k.bar(Kit.S.CHAIN, Vector3(at + 14.0 * dir, low - 9.4 + 5.0 * float(s), -5.0), end + Vector3(0.0, 7.0 * float(s), 0.0), 1.4, 1.4, Kit.M.STEEL, {"tint": Parts.BARE * 0.36, "a": Vector4(4.4, 0.6, 1.1, 0.0)})
	k.uncard()

# ── 길을 막은 콘크리트 덩이 ─────────────────────────────────
# 무너진 벽이 바닥에 박혀 선 조각이다. 앞의 피복이 떨어져 나가 철근이 드러났고, 위에는 뜯긴 철근이 휘어 있다. 판정 상자(w x h)를 꽉 채운다.
# 밟고 설 수 있으므로 윗모서리의 앵글에 바랜 흰 칠이 남아 있다. x 는 가운데, y 는 바닥이고 key 는 모양을 정하는 수다.
func hurdle(x: float, y: float, w: float, h: float, key: int) -> void:
	var half: float = w * 0.5
	var side: float = 1.0 if key % 2 == 0 else -1.0
	var core: Dictionary = {"tint": Parts.CONC * 0.62, "b": Vector4(0.0, 0.0, 0.5, 0.4), "wear": 0.9, "r": 0.9, "takes": true, "seed": 1000 + key * 11}
	k.mass(Vector3(x - half, y - h, -37.0), Vector3(x + half, y, 0.0), {"sides": "lrt", "tol": 8.0})
	k.put(Kit.S.ROCK, Vector3(x, y - h * 0.5, -21.0), Vector3(half, h * 0.5, 16.0), Kit.M.CONCRETE, _with(core, {"a": Vector4(2.2, 10.0, 0.0, 0.0)}))
	# 남은 피복. 위쪽 한 덩이와 아래 모서리의 한 덩이
	var skin: Dictionary = _with(core, {"tint": Parts.CONC * 0.86})
	var cut: float = h * (0.40 + 0.06 * sin(float(key) * 2.1))
	for e in [[-0.34, 0.56, 0.58, 0.46, 9.0, 11.0], [0.36, 0.46, 0.54, 0.34, -13.0, 9.0], [-0.60, 1.02, 0.32, 0.24, -21.0, 8.0]]:
		k.put(Kit.S.ROCK, Vector3(x + half * float(e[0]) * side, y - h + cut * float(e[1]), -3.4), Vector3(half * float(e[2]), cut * float(e[3]), 3.4), Kit.M.CONCRETE, _with(skin, {"rot": Vector3(0.0, 0.0, float(e[4]) * side), "a": Vector4(8.0, float(e[5]) * 1.4, 0.0, 0.0), "seed": 1001 + int(float(e[5])) + key * 11}))
	for e in [[0.40, 0.13, 0.54, 0.16, 7.0, 13.0], [0.58, 0.29, 0.34, 0.11, -17.0, 10.0]]:
		k.put(Kit.S.ROCK, Vector3(x + half * float(e[0]) * side, y - h * float(e[1]), -3.2), Vector3(half * float(e[2]), h * float(e[3]), 3.8), Kit.M.CONCRETE, _with(skin, {"rot": Vector3(0.0, 0.0, float(e[4]) * side), "a": Vector4(8.0, float(e[5]) * 1.3, 0.0, 0.0), "seed": 1015 + int(float(e[5])) + key * 11}))
	# 드러난 철근
	for i in 4:
		var rx: float = x - half + w * (0.14 + 0.24 * float(i))
		_rod(Vector3(rx, y - 2.0, -4.6), Vector3(rx + 1.2 * sin(float(i) * 2.3), y - h + 8.0, -4.6), 1.15, Parts.RUST * 1.15, Kit.M.RUST)
	var ry: float = y - 16.0
	while ry > y - h + 12.0:
		_rod(Vector3(x - half + 1.0, ry, -3.4), Vector3(x + half - 1.0, ry + 0.8 * sin(ry), -3.4), 0.95, Parts.RUST * 1.0, Kit.M.RUST)
		ry -= 17.0
	# 윗면과 앵글
	k.put(Kit.S.ROCK, Vector3(x, y - h + 1.2, -20.8), Vector3(half - 0.6, 1.8, 15.6), Kit.M.PLAIN, {"tint": Color(0.074, 0.072, 0.068), "r": 0.6, "a": Vector4(1.2, 9.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.0, 0.62), "seed": 1009 + key * 11})      # 흙이 앉은 윗면은 어둡게 두고 앞의 앵글만 밝다. 밟는 자리라 아주 검게 하지는 않는다
	lip(x - half, x + half, y - h, 3.6, 0.8, 0.26, -4.0)
	# 위로 휜 철근
	for i in 3:
		var bx: float = lerpf(x - half + 8.0, x + half - 8.0, float(i) / 2.0)
		var bend: float = 8.0 * sin(float(key) * 1.7 + float(i) * 2.3)
		var a := Vector3(bx, y - h + 4.0, -15.0 - 3.0 * float(i % 2))
		var b: Vector3 = a + Vector3(bend * 0.25, -11.0, 0.0)
		_rod(a, b, 1.2, Parts.RUST * 1.2, Kit.M.RUST)
		_rod(b, a + Vector3(bend, -17.0 - 3.0 * sin(float(key) + float(i) * 1.9), 1.0), 1.2, Parts.RUST * 1.2, Kit.M.RUST)
	k.close()
	k.mark(Kit.K.CRACK, Vector3(x - half * 0.2 * side, y - h + cut * 0.5, 0.0), Vector2(half * 0.8, 9.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 38.0 * side)
	k.mark(Kit.K.SPLASH, Vector3(x, y - 9.0, -2.0), Vector2(half + 2.0, 10.0), Kit.F.WALL, Color(0.062, 0.057, 0.050), 0.8)
	# 발치에 흩어진 조각
	k.card(-3.0)
	for i in 6:
		var s: float = 3.4 + 2.6 * absf(sin(float(key) * 3.1 + float(i) * 1.7))
		var fx: float = x + (half + 7.0) * (-1.0 + 0.4 * float(i)) + 3.0 * sin(float(i) * 2.9 + float(key))
		k.put(Kit.S.ROCK, Vector3(fx, y - s * 0.62, -4.0 + 6.0 * sin(float(i) * 4.1)), Vector3(s, s * 0.72, s * 0.9), Kit.M.CONCRETE, _with(core, {"tint": Parts.CONC * (0.66 + 0.10 * float(i % 3)), "rot": Vector3(0.0, 31.0 * float(i), 14.0 * sin(float(i) * 2.2)), "a": Vector4(3.0, 5.0, 0.0, 0.0), "seed": 1010 + i + key * 11}))
	k.uncard()

# ── 발판 단추 ─────────────────────────────────────────────
# 바닥 틀 위에 틈을 두고 뜬 철판이다. 밟으면 그 틈만큼 내려앉는다. 양 끝은 발이 걸리지 않게 비스듬하다.
# x, y 는 철판의 가운데이고 w 와 t 는 밟는 너비와 두께다(PressurePlate).

func press_plate(x: float, y: float, w: float, t: float) -> void:
	var half: float = w * 0.5
	var top: float = y - t * 0.5
	var low: float = y + t * 0.5
	var iron: Color = Parts.STEEL * 0.86
	_paint(Vector3(x - half - 9.0, low - 1.6, -11.0), Vector3(x + half + 9.0, low + 0.4, 0.6), iron * 0.80, 0.30, 0.5, Vector4(0.6, 0.0, 0.0, 0.4), {"seed": 1100, "takes": true})
	_black(Vector3(x - half + 0.6, low - 3.0, -9.0), Vector3(x + half - 0.6, low - 1.4, -0.6))      # 눌리면 메워지는 틈
	for s in [-1.0, 1.0]:
		k.bar(Kit.S.BOX, Vector3(x + (half + 8.6) * float(s), low - 0.8, -4.6), Vector3(x + (half - 1.6) * float(s), top + 1.0, -4.6), 1.0, 5.2, Kit.M.PAINT, {"tint": iron * 0.72, "wear": 0.34, "r": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.8), "takes": true, "seed": 1101})
		_paint(Vector3(x + (half + 3.4) * float(s) - 3.6, low - 3.4 - (t - 8.0) * 0.5, -8.0), Vector3(x + (half + 3.4) * float(s) + 3.6, low - 1.0, -0.4), iron * 0.42, 0.24, 0.4)
	_paint(Vector3(x - half, top + 2.0, -9.0), Vector3(x + half, low - 2.6, -0.2), iron * 0.62, 0.28, 0.4, Vector4(0.7, 0.0, 0.0, 0.0), {"seed": 1103, "takes": true})
	_paint(Vector3(x - half, top, -10.0), Vector3(x + half, top + 2.9, 0.9), iron * 0.80, 0.30, 0.7, Vector4(0.6, 0.0, 0.0, 0.0), {"seed": 1102, "takes": true})
	k.mark(J.TREAD, Vector3(x, top, -4.6), Vector2(half - 1.6, 5.0), Kit.F.TOP, Color.WHITE, 1.0, Vector4(4.2, 0.0, 0.0, 0.0))
	k.block(Vector3(x - half + 3.0, top + 0.4, 0.2), Vector3(x + half - 3.0, top + 2.6, 1.2), Kit.M.RUBBER, {"tint": INK, "r": 0.4})      # 빛 띠를 문 고무 홈

# 철판의 앞턱에 박힌 빛 띠. 색과 밝기는 게임이 준다.
func plate_strip(x: float, y: float, w: float, t: float) -> void:
	k.put(D.RBOX, Vector3(x, y - t * 0.5 + 1.5, 1.3), Vector3(w * 0.5 - 4.0, 0.95, 0.6), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.4, 0.0, 0.0, 0.0), "r": 0.6})

# ── 도면에 없는 문 ─────────────────────────────────────────
# 배의 수밀문처럼 두꺼운 강철 문이다. 손잡이 바퀴를 돌리면 세로 봉이 위아래의 빗장을 밀어 문틀의 걸쇠에 문다.
# 오래 열리지 않아 경첩과 빗장에서 녹이 흘렀고, 있던 방 번호는 덧칠로 지웠다. x 는 가운데, foot 은 바닥이다.
# 잠금등과 글자("잠김")는 게임이 얹는다. 176 위로는 발판이 지나가므로 글자판까지 그 아래에 둔다.
func sealed_door(x: float, foot: float) -> void:
	var z: float = -18.0
	var iron := Color(0.205, 0.228, 0.236)
	var dark: Color = iron * 0.64
	var rust := Color(0.135, 0.064, 0.030)
	# 문틀. 벽에 박힌 두꺼운 틀이다
	for s in [-1.0, 1.0]:
		k.mass(Vector3(x + 34.5 * float(s) - 5.6, foot - 142.0, z - 6.0), Vector3(x + 34.5 * float(s) + 5.6, foot, z + 13.0), {"sides": "lr"})
		_paint(Vector3(x + 34.5 * float(s) - 5.6, foot - 142.0, z - 6.0), Vector3(x + 34.5 * float(s) + 5.6, foot, z + 13.0), dark, 0.28, 1.4, Vector4(0.8, 0.0, 0.0, 0.3), {"seed": 1120 + int(s), "takes": true})
		for i in 5:
			if i != 1 and i != 3:
				_peg(Vector3(x + 35.4 * float(s), foot - 14.0 - 28.6 * float(i), z + 13.4), 1.7, 0.8, Kit.M.PAINT, {"tint": iron * 1.5, "wear": 0.4, "b": Vector4(0.9, 0.0, 0.0, 0.0)})
		k.close()
	k.mass(Vector3(x - 40.1, foot - 142.4, z - 6.0), Vector3(x + 40.1, foot - 130.4, z + 13.4), {"sides": "lrt"})
	_paint(Vector3(x - 40.1, foot - 142.4, z - 6.0), Vector3(x + 40.1, foot - 130.4, z + 13.4), dark, 0.28, 1.4, Vector4(0.8, 0.0, 0.0, 1.0), {"seed": 1123, "takes": true})
	k.close()
	_black(Vector3(x - 30.0, foot - 132.0, z - 6.0), Vector3(x + 30.0, foot, z - 1.4))
	_floor()
	_paint(Vector3(x - 40.0, foot - 2.6, z - 6.0), Vector3(x + 40.0, foot + 1.0, z + 17.0), Parts.STEEL_L * 0.62, 0.40, 1.0, Vector4(0.8, 0.0, 0.0, 0.8), {"seed": 1124, "takes": true})
	k.close()
	# 문짝과 가장자리의 보강대
	k.card(z + 8.0)
	k.block(Vector3(x - 26.4, foot - 128.0, z - 4.0), Vector3(x + 26.4, foot - 5.0, z + 5.0), Kit.M.PAINT, {"tint": iron, "wear": 0.34, "r": 2.6, "b": Vector4(0.8, 0.0, 0.0, 0.4), "takes": true, "seed": 1125})
	for e in [[-126.0, -120.6], [-12.4, -7.0]]:
		_paint(Vector3(x - 24.6, foot + float(e[0]), z + 4.0), Vector3(x + 24.6, foot + float(e[1]), z + 7.0), iron * 0.92, 0.34, 0.8, Vector4(0.8, 0.0, 0.0, 0.3), {"seed": 1126, "takes": true})
	for s in [-1.0, 1.0]:
		_paint(Vector3(x + 22.2 * float(s) - 2.4, foot - 121.0, z + 4.0), Vector3(x + 22.2 * float(s) + 2.4, foot - 12.0, z + 6.6), iron * 0.92, 0.34, 0.8, Vector4(0.8, 0.0, 0.0, 0.0), {"seed": 1127, "takes": true})
	# 지운 번호
	k.mark(Kit.K.PATCH, Vector3(x + 6.0, foot - 96.0, z + 5.0), Vector2(12.0, 7.0), Kit.F.WALL, iron * 1.5, 0.8)
	# 빗장. 바퀴에서 나온 세로 봉이 위아래의 가로 봉을 민다
	var wx: float = x - 5.0
	_rod(Vector3(wx, foot - 110.0, z + 8.6), Vector3(wx, foot - 23.0, z + 8.6), 1.7, Parts.BARE * 0.62)
	for y in [foot - 110.0, foot - 23.0]:
		_rod(Vector3(x - 31.0, float(y), z + 9.0), Vector3(x + 31.0, float(y), z + 9.0), 2.1, Parts.BARE * 0.66)
		_paint(Vector3(wx - 4.6, float(y) - 4.6, z + 5.0), Vector3(wx + 4.6, float(y) + 4.6, z + 12.4), iron * 1.1, 0.36, 1.0, Vector4(0.7, 0.0, 0.0, 0.5), {"seed": 1130})
		_peg(Vector3(wx, float(y), z + 12.6), 1.9, 0.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.8})
		for s in [-1.0, 1.0]:
			_paint(Vector3(x + 17.0 * float(s) - 2.6, float(y) - 4.0, z + 5.0), Vector3(x + 17.0 * float(s) + 2.6, float(y) + 4.0, z + 11.6), iron * 0.9, 0.34, 0.8)
	# 경첩. 통 모양의 축과 문짝에 볼트로 박은 띠쇠
	for y in [foot - 88.0, foot - 44.0]:
		k.put(Kit.S.CYL, Vector3(x - 28.6, float(y), z + 8.0), Vector3(3.4, 8.4, 3.4), Kit.M.PAINT, {"tint": iron * 1.16, "wear": 0.34, "r": 0.8, "b": Vector4(0.8, 0.0, 0.0, 0.0), "seed": 1132})
		_rod(Vector3(x - 28.6, float(y) - 9.8, z + 8.0), Vector3(x - 28.6, float(y) + 9.8, z + 8.0), 1.5, Parts.BARE * 0.6)
		_paint(Vector3(x - 27.0, float(y) - 4.4, z + 4.6), Vector3(x - 15.6, float(y) + 4.4, z + 7.6), iron * 1.1, 0.34, 0.7)
		k.mark(Kit.K.RUN, Vector3(x - 24.0, float(y) + 15.0, z + 5.0), Vector2(8.0, 13.0), Kit.F.WALL, rust, 0.7, Vector4(5.0, 0.0, 0.0, 0.0))
	k.uncard()
	# 문틀에 박은 걸쇠. 가로 봉의 끝을 문다. 여기부터는 앞의 한 장에 담는다. 잠금등과 글자를 게임이 얹기 때문이다
	k.card(-4.0)
	for y in [foot - 110.0, foot - 23.0]:
		for s in [-1.0, 1.0]:
			_paint(Vector3(x + 33.4 * float(s) - 5.0, float(y) - 5.6, z + 10.0), Vector3(x + 33.4 * float(s) + 5.0, float(y) + 5.6, z + 16.4), iron * 1.24, 0.36, 1.2, Vector4(0.7, 0.0, 0.0, 0.6), {"seed": 1131, "takes": true})
			_peg(Vector3(x + 36.0 * float(s), float(y), z + 16.8), 1.4, 0.6, Kit.M.PAINT, {"tint": iron * 1.7, "wear": 0.4})
	# 손잡이 바퀴
	_rod(Vector3(wx, foot - 66.0, z + 4.0), Vector3(wx, foot - 66.0, z + 17.0), 3.0, Parts.BARE * 0.55)
	_peg(Vector3(wx, foot - 66.0, z + 7.0), 7.6, 1.6, Kit.M.PAINT, {"tint": iron * 0.9, "wear": 0.34, "b": Vector4(0.7, 0.0, 0.0, 0.0)})
	k.put(Kit.S.SHEAVE, Vector3(wx, foot - 66.0, z + 15.6), Vector3(14.6, 14.6, 1.9), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.92, "wear": 0.34, "a": Vector4(2.5, 1.0, 3.8, 4.0), "b": Vector4(0.6, 0.0, 0.0, 0.0), "seed": 1133})
	_peg(Vector3(wx, foot - 66.0, z + 18.0), 3.0, 1.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.7})
	# 잠금등이 앉는 함과 전선. 전선은 문틀을 타고 글자판으로 올라간다
	_paint(Vector3(x + 8.6, foot - 74.6, z + 4.6), Vector3(x + 25.4, foot - 57.4, z + 9.0), iron * 0.7, 0.28, 1.2, Vector4(0.7, 0.0, 0.0, 0.6), {"seed": 1134})
	p.sag(Vector3(x + 24.0, foot - 71.0, z + 9.0), Vector3(x + 37.0, foot - 77.0, z + 15.0), 4.0, 1.0)
	k.bar(Kit.S.CYL, Vector3(x + 37.4, foot - 77.0, z + 14.4), Vector3(x + 37.4, foot - 148.0, z + 14.4), 1.3, 1.3, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.6, "wear": 0.3, "r": 0.2})
	for y in [foot - 92.0, foot - 134.0]:
		_paint(Vector3(x + 34.4, float(y) - 1.4, z + 13.0), Vector3(x + 40.4, float(y) + 1.4, z + 16.4), iron * 1.1, 0.3, 0.4)
	# 글자판. 문틀의 두 받침에 얹혀 있다
	for dx in [-31.0, 31.0]:
		_paint(Vector3(x + float(dx) - 3.0, foot - 149.0, z + 2.0), Vector3(x + float(dx) + 3.0, foot - 140.0, z + 11.0), dark, 0.3, 0.6)
	_paint(Vector3(x - 72.0, foot - 168.4, z - 4.0), Vector3(x + 72.0, foot - 147.4, z + 11.0), dark * 1.1, 0.26, 1.4, Vector4(0.7, 0.0, 0.0, 1.0), {"seed": 1136, "takes": true})
	k.block(Vector3(x - 68.6, foot - 165.0, z + 10.0), Vector3(x + 68.6, foot - 150.4, z + 11.6), Kit.M.RUBBER, {"tint": Color(0.010, 0.012, 0.014), "r": 0.5})
	_bolts(x - 70.3, x + 70.3, foot - 165.4, foot - 150.6, z + 11.3, 2, 2, 0.9, iron * 1.6)
	k.uncard()
	# 녹과 때
	k.mark(Kit.K.RUN, Vector3(x + 2.0, foot - 13.0, z + 5.0), Vector2(26.0, 9.0), Kit.F.WALL, rust, 0.6, Vector4(6.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(x, foot - 98.0, z + 5.0), Vector2(26.0, 11.0), Kit.F.WALL, rust, 0.45, Vector4(7.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.SPLASH, Vector3(x, foot - 9.0, z + 8.0), Vector2(42.0, 10.0), Kit.F.WALL, Color(0.060, 0.054, 0.046), 0.8)

# ── 옛 기록 단말 ───────────────────────────────────────────
# 바닥에 선 철제 함에 브라운관과 자판이 달려 있다. 켜진 화면(terminal_lit)은 따로 찍어 게임이 물들이고, 화면 밑의 상태 글자도 게임이 얹는다.
# x 는 가운데, foot 은 바닥, z 는 몸통의 앞면이다. 굵은 전선이 양쪽 바닥의 배전함으로 간다.
# 방과 함께 구울 때는 앞면을 게임 면 가까이로 당긴다. 켜진 화면은 게임이 z = 0 에 얹으므로, 뒤에 두면 화면 가장자리에서 틀 밖으로 밀려 나온다.
func terminal(x: float, foot: float, z: float = -14.0) -> void:
	var skin := Color(0.158, 0.152, 0.132)      # 누렇게 바랜 칠
	var trim := Color(0.050, 0.051, 0.053)
	# 받침
	k.mass(Vector3(x - 47.0, foot - 40.0, z - 40.0), Vector3(x + 47.0, foot, z), {"sides": "lrt"})
	_paint(Vector3(x - 52.0, foot - 5.0, z - 42.0), Vector3(x + 52.0, foot + 0.4, z + 8.0), trim, 0.24, 1.0, Vector4(0.6, 0.0, 0.0, 0.6), {"seed": 1150, "takes": true})
	_paint(Vector3(x - 47.0, foot - 40.0, z - 40.0), Vector3(x + 47.0, foot - 4.0, z + 3.0), skin * 0.56, 0.26, 1.6, Vector4(0.6, 0.0, 0.0, 0.0), {"seed": 1151, "takes": true})
	for s in [-1.0, 1.0]:
		_paint(Vector3(x + 22.5 * float(s) - 20.0, foot - 35.0, z + 2.0), Vector3(x + 22.5 * float(s) + 20.0, foot - 9.0, z + 4.4), skin * 0.62, 0.26, 1.0, Vector4(0.6, 0.0, 0.0, 0.0), {"seed": 1152 + int(s), "takes": true})
		_peg(Vector3(x + 5.6 * float(s), foot - 22.0, z + 5.0), 1.5, 0.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.7})
	k.close()
	# 몸통과 머리의 차양
	k.mass(Vector3(x - 43.0, foot - 205.0, z - 41.0), Vector3(x + 43.0, foot - 38.0, z), {"sides": "lrt"})
	_paint(Vector3(x - 42.0, foot - 203.0, z - 40.0), Vector3(x + 42.0, foot - 38.0, z), skin, 0.24, 2.6, Vector4(0.5, 0.0, 0.0, 1.0), {"seed": 1155, "takes": true})
	_paint(Vector3(x - 43.4, foot - 205.0, z - 41.0), Vector3(x + 43.4, foot - 197.4, z + 7.0), skin * 0.84, 0.28, 2.0, Vector4(0.5, 0.0, 0.0, 1.0), {"seed": 1156, "takes": true})
	for s in [-1.0, 1.0]:
		_paint(Vector3(x + 40.4 * float(s) - 2.6, foot - 198.0, z - 2.0), Vector3(x + 40.4 * float(s) + 2.6, foot - 88.0, z + 4.4), skin * 0.90, 0.28, 1.4, Vector4(0.5, 0.0, 0.0, 0.0), {"seed": 1157 + int(s), "takes": true})
	# 화면 둘레의 틀과 어두운 유리. 귀를 둥글린다
	k.block(Vector3(x - 37.0, foot - 196.6, z - 2.0), Vector3(x + 37.0, foot - 102.6, z + 0.9), Kit.M.RUBBER, {"tint": Color(0.012, 0.013, 0.014), "r": 0.6})
	_crt(x, foot, z + 1.4, Kit.M.PLAIN, {"tint": Color(0.0085, 0.0100, 0.0105), "takes": false})
	for e in [[-37.0, -196.6, 37.0, -191.8], [-37.0, -108.2, 37.0, -103.4], [-37.0, -196.6, -32.8, -103.4], [32.8, -196.6, 37.0, -103.4]]:
		_paint(Vector3(x + float(e[0]), foot + float(e[1]), z), Vector3(x + float(e[2]), foot + float(e[3]), z + 4.6), trim, 0.18, 1.2, Vector4(0.4, 0.0, 0.0, 0.4), {"seed": 1160, "takes": true})
	# 상태 글자가 놓이는 검은 판
	k.block(Vector3(x - 38.0, foot - 104.0, z - 0.4), Vector3(x + 38.0, foot - 87.0, z + 1.6), Kit.M.RUBBER, {"tint": Color(0.013, 0.014, 0.015), "r": 0.6})
	# 앞으로 기운 자판 선반
	var tilt: float = -27.0
	var c := Vector3(x, foot - 76.0, z + 9.0)
	var down := Vector3(0.0, sin(deg_to_rad(-tilt)), cos(deg_to_rad(-tilt)))
	var out_ := Vector3(0.0, -down.z, down.y)
	_paint(Vector3(x - 48.0, foot - 74.0, z - 2.0), Vector3(x + 48.0, foot - 64.6, z + 16.0), skin * 0.60, 0.26, 1.4, Vector4(0.5, 0.0, 0.0, 0.0), {"seed": 1163, "takes": true})
	k.put(Kit.S.BOX, c, Vector3(51.0, 2.6, 12.4), Kit.M.PAINT, {"rot": Vector3(tilt, 0.0, 0.0), "tint": skin * 0.50, "wear": 0.26, "r": 1.2, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": 1164})
	k.put(Kit.S.BOX, c + out_ * 2.3, Vector3(44.0, 0.7, 10.6), Kit.M.RUBBER, {"rot": Vector3(tilt, 0.0, 0.0), "tint": Color(0.018, 0.018, 0.019), "r": 0.4})
	for row in 3:
		for i in 11:
			if row == 1 and i == 8:      # 빠진 글쇠 하나
				continue
			var at: Vector3 = c + Vector3((float(i) - 5.0) * 7.5 + (float(row) - 1.0) * 1.4, 0.0, 0.0) + down * (-7.2 + 5.2 * float(row)) + out_ * 3.4
			var pale: float = 0.62 if i == 0 or i == 10 else 1.0
			k.put(Kit.S.BOX, at, Vector3(2.9, 1.1, 1.9), Kit.M.PAINT, {"rot": Vector3(tilt, 0.0, 0.0), "tint": Color(0.098, 0.095, 0.085) * pale, "wear": 0.16, "r": 0.5, "b": Vector4(0.2, 0.0, 0.0, 0.0), "seed": 1165})
	k.put(Kit.S.BOX, c + down * 8.4 + out_ * 3.3, Vector3(20.0, 1.0, 1.7), Kit.M.PAINT, {"rot": Vector3(tilt, 0.0, 0.0), "tint": Color(0.098, 0.095, 0.085), "wear": 0.2, "r": 0.5, "b": Vector4(0.2, 0.0, 0.0, 0.0), "seed": 1166})
	# 테이프 투입구, 통풍구, 스위치
	_paint(Vector3(x - 33.0, foot - 62.0, z - 1.0), Vector3(x + 6.0, foot - 45.0, z + 2.2), trim, 0.22, 0.8, Vector4(0.4, 0.0, 0.0, 0.3), {"seed": 1170})
	_black(Vector3(x - 29.0, foot - 58.0, z + 1.0), Vector3(x - 1.0, foot - 51.6, z + 2.6))
	k.block(Vector3(x - 25.0, foot - 55.0, z + 1.0), Vector3(x - 5.0, foot - 51.8, z + 4.6), Kit.M.PLAIN, {"tint": Color(0.30, 0.275, 0.215), "r": 0.5})      # 반쯤 물린 테이프
	_paint(Vector3(x - 1.0, foot - 49.8, z + 2.0), Vector3(x + 4.4, foot - 47.0, z + 4.6), Parts.STEEL_L, 0.4, 0.5)
	for i in 4:
		_black(Vector3(x + 13.0, foot - 61.4 + 4.2 * float(i), z - 1.0), Vector3(x + 35.0, foot - 59.2 + 4.2 * float(i), z + 0.6))
	for i in 3:
		_peg(Vector3(x + 16.0 + 8.0 * float(i), foot - 42.4, z + 0.8), 1.5, 0.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.7})
	k.close()
	# 바닥의 전선과 배전함
	k.card(z)
	for e in [[45.0, 118.0, 2.0], [-45.0, -98.0, 1.6]]:
		var s: float = signf(float(e[0]))
		var r: float = float(e[2])
		var far: float = x + float(e[1])
		p.sag(Vector3(x + float(e[0]), foot - 20.0, z - 12.0), Vector3(x + float(e[0]) + 24.0 * s, foot - r - 0.4, z - 6.0), 1.5, r)
		_rod(Vector3(x + float(e[0]) + 23.0 * s, foot - r, z - 6.0), Vector3(far - 6.0 * s, foot - r, z - 4.0), r, Parts.BLACK, Kit.M.RUBBER)
		_paint(Vector3(minf(far - 7.0 * s, far + 9.0 * s), foot - 9.0, z - 14.0), Vector3(maxf(far - 7.0 * s, far + 9.0 * s), foot + 0.4, z + 3.0), Parts.STEEL * 0.8, 0.32, 1.0, Vector4(0.7, 0.0, 0.0, 1.0), {"seed": 1175, "takes": true})
		_peg(Vector3(far + 1.0 * s, foot - 4.8, z + 3.3), 2.0, 0.7, Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.8, "wear": 0.3})
	k.uncard()
	k.mark(Kit.K.SPLASH, Vector3(x, foot - 14.0, z), Vector2(54.0, 16.0), Kit.F.WALL, Color(0.058, 0.053, 0.046), 0.8)
	k.mark(Kit.K.RUN, Vector3(x, foot - 58.0, z), Vector2(40.0, 24.0), Kit.F.WALL, Color(0.060, 0.050, 0.038), 0.45, Vector4(9.0, 0.0, 0.0, 0.0))

# 귀를 둥글린 브라운관 하나
func _crt(x: float, foot: float, z: float, mat: int, o: Dictionary) -> void:
	k.block(Vector3(x - 33.0, foot - 187.0, z - 0.6), Vector3(x + 33.0, foot - 113.0, z), mat, o)
	k.block(Vector3(x - 28.0, foot - 192.0, z - 0.6), Vector3(x + 28.0, foot - 108.0, z), mat, o)
	for e in [[-28.0, -187.0], [28.0, -187.0], [-28.0, -113.0], [28.0, -113.0]]:
		_peg(Vector3(x + float(e[0]), foot + float(e[1]), z - 0.3), 5.0, 0.3, mat, o)

# 켜진 화면. 흰빛으로 찍고 게임이 색을 준다. 가운데가 밝고 가장자리로 갈수록 어둡다. key 는 글줄의 모양을 정하는 수다.
func terminal_lit(x: float, foot: float, key: int) -> void:
	var z: float = -12.4
	var rng := RandomNumberGenerator.new()
	rng.seed = 733 + key * 59
	for i in 21:
		var y: float = foot - 192.0 + 4.0 * float(i)
		var side: float = 33.0 if i > 0 and i < 20 else 31.0
		var lamp: float = 0.009 + 0.026 * exp(-pow((float(i) - 9.0) / 7.0, 2.0))
		k.block(Vector3(x - side, y, z - 0.6), Vector3(x + side, y + 3.2, z), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(lamp, 0.0, 0.0, 0.0), "r": 0.1})
		k.block(Vector3(x - side, y + 3.2, z - 0.8), Vector3(x + side, y + 4.0, z - 0.2), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(lamp * 0.62, 0.0, 0.0, 0.0), "r": 0.1})
	var y: float = foot - 184.0
	while y < foot - 119.0:
		if rng.randf() > 0.16:
			var from: float = -26.0
			for n in rng.randi_range(1, 3):
				var w: float = rng.randf_range(7.0, 21.0)
				if from + w > 27.0:
					break
				k.put(D.RBOX, Vector3(x + from + w * 0.5, y + 1.4, z + 0.4), Vector3(w * 0.5, 1.35, 0.4), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.7, 0.0, 0.0, 0.0), "r": 0.35})
				from += w + 4.0
		y += 7.0
	k.put(D.RBOX, Vector3(x - 23.4, foot - 113.2, z + 0.4), Vector3(2.6, 2.6, 0.4), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(2.2, 0.0, 0.0, 0.0), "r": 0.4})

# ── 봉쇄 구역 ─────────────────────────────────────────────
# 철문에 덧댄 붉은 빗금 띠. x, y 는 띠의 가운데다. 붉은 빗금은 막혔다는 뜻이고 여는 법이 없다.
func quar_band(x: float, y: float) -> void:
	_paint(Vector3(x - 25.0, y - 11.0, -6.0), Vector3(x + 25.0, y + 11.0, 4.4), Color(0.43, 0.036, 0.022), 0.34, 0.9, Vector4(0.6, 0.0, 0.18, 0.0), {"seed": 1200, "takes": true})
	k.mark(Kit.K.HAZARD, Vector3(x, y, 4.4), Vector2(28.0, 13.0), Kit.F.WALL, INK, 1.0, Vector4(18.0, 1.0, 0.0, 0.0))
	_bolts(x - 21.0, x + 21.0, y - 7.4, y + 7.4, 4.8, 2, 2, 1.5, Parts.STEEL_L * 0.8)

# 문 밑의 고무와 바닥에 박은 문턱
func quar_foot(x: float, y: float) -> void:
	k.block(Vector3(x - 24.6, y - 9.0, -14.0), Vector3(x + 24.6, y - 2.6, 3.0), Kit.M.RUBBER, {"tint": Color(0.026, 0.026, 0.028), "r": 2.0})
	_paint(Vector3(x - 32.0, y - 3.4, -18.0), Vector3(x + 32.0, y + 0.4, 6.0), Parts.STEEL * 0.66, 0.36, 0.9, Vector4(0.7, 0.0, 0.0, 0.6), {"seed": 1203, "takes": true})
	for dx in [-28.6, 28.6]:
		k.put(Kit.S.CYL, Vector3(x + float(dx), y - 3.8, -5.0), Vector3(1.6, 0.7, 1.6), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.8, "wear": 0.5, "r": 0.3})

# 벽에 볼트로 박은 붉은 경고판. 글자는 게임이 얹으므로 가운데는 비워 둔다.
func quar_board(x: float, y: float, w: float, h: float) -> void:
	var red := Color(0.205, 0.0155, 0.0125)
	_paint(Vector3(x - w * 0.5, y - h * 0.5, -4.0), Vector3(x + w * 0.5, y + h * 0.5, 1.2), red, 0.24, 2.0, Vector4(0.4, 0.0, 0.10, 0.0), {"seed": 1206, "takes": true})
	for e in [[-0.5, -0.5, 0.5, -0.5], [-0.5, 0.5, 0.5, 0.5], [-0.5, -0.5, -0.5, 0.5], [0.5, -0.5, 0.5, 0.5]]:      # 접어 올린 테두리
		var a := Vector3(x + float(e[0]) * (w - 2.0), y + float(e[1]) * (h - 2.0), 1.6)
		var b := Vector3(x + float(e[2]) * (w - 2.0), y + float(e[3]) * (h - 2.0), 1.6)
		k.block(Vector3(a.x - 1.0, a.y - 1.0, 0.0), Vector3(b.x + 1.0, b.y + 1.0, 2.4), Kit.M.PAINT, {"tint": Color(0.33, 0.044, 0.034), "wear": 0.34, "r": 0.8, "b": Vector4(0.5, 0.0, 0.10, 0.0), "seed": 1207, "takes": true})
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var at := Vector3(x + (w * 0.5 - 6.0) * float(sx), y + (h * 0.5 - 6.0) * float(sy), 1.6)
			_peg(at, 2.0, 0.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.9})
			k.mark(Kit.K.RUN, at + Vector3(0.0, 7.0, 0.0), Vector2(2.6, 7.0), Kit.F.WALL, Color(0.105, 0.045, 0.022), 0.8, Vector4(3.0, 0.0, 0.0, 0.0))

# 봉쇄 구역을 통째로 가리는 콘크리트 벽. 거푸집 판(320 x 170) 두 장이 한 조각이다.
func quar_wall(x0: float, x1: float, y0: float, y1: float) -> void:
	k.block(Vector3(x0, y0, -40.0), Vector3(x1, y1, 0.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.17, "b": Vector4(320.0, 170.0, 0.6, 0.5), "takes": true, "seed": 1210})

# 벽이 바닥과 만나는 턱. 그 밑은 어둠이다.
func quar_base(x0: float, x1: float, y: float) -> void:
	k.block(Vector3(x0, y, -40.0), Vector3(x1, y + 90.0, 3.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.13, "b": Vector4(0.0, 0.0, 0.0, 0.7), "r": 1.6, "takes": true, "seed": 1212})
	_black(Vector3(x0, y - 0.3, -40.0), Vector3(x1, y + 1.0, 1.6))      # 윗면은 밟는 자리로 보이지 않게 검다

# 가시 구덩이 끝에 선 붉은 등. 쇠망 속의 유리가 늘 켜져 있다. 원점은 바닥이다.
func pit_lamp(x: float, y: float) -> void:
	var iron: Color = Parts.STEEL * 0.9
	_paint(Vector3(x - 6.0, y - 2.4, -6.0), Vector3(x + 6.0, y + 0.3, 5.0), iron * 0.8, 0.36, 0.6, Vector4(0.6, 0.0, 0.0, 0.4), {"seed": 1220})
	_rod(Vector3(x, y - 2.0, 0.0), Vector3(x, y - 31.0, 0.0), 1.6, iron, Kit.M.PAINT, {"wear": 0.32})
	k.put(D.RCYL, Vector3(x, y - 31.6, 0.0), Vector3(5.0, 1.8, 5.0), Kit.M.PAINT, {"tint": iron, "wear": 0.32, "r": 0.8, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	k.put(D.RCYL, Vector3(x, y - 38.2, 0.0), Vector3(3.9, 5.6, 3.9), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(0.80, 0.0, 0.0, 0.0), "r": 3.4})
	k.put(D.RCYL, Vector3(x - 0.7, y - 38.8, 3.8), Vector3(1.3, 2.8, 0.5), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.9, 0.0, 0.0, 0.0), "r": 0.5})
	for a in [0.0, 60.0, 120.0]:      # 유리를 감싼 철사
		var d := Vector3(cos(deg_to_rad(float(a))), 0.0, sin(deg_to_rad(float(a)))) * 5.0
		_rod(Vector3(x, y - 33.0, 0.0) + d, Vector3(x, y - 42.4, 0.0) + d, 0.5, iron * 0.6, Kit.M.PAINT)
		_rod(Vector3(x, y - 33.0, 0.0) - d, Vector3(x, y - 42.4, 0.0) - d, 0.5, iron * 0.6, Kit.M.PAINT)
	for dy in [-37.6, -42.4]:
		k.put(D.TORUS, Vector3(x, y + float(dy), 0.0), Vector3(5.5, 5.5, 0.6), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": iron * 0.6, "a": Vector4(0.55, 0.0, 0.0, 0.0), "wear": 0.2})
	k.put(D.RCYL, Vector3(x, y - 45.0, 0.0), Vector3(3.6, 1.4, 3.6), Kit.M.PAINT, {"tint": iron, "wear": 0.32, "r": 0.9})

# ── 낙석 자리 ──────────────────────────────────────────────
# 돌이 떨어지는 구간(debris_zones)의 위와 아래다. 위에는 앞이 떨어져 나간 층 바닥이 있고, 뜯긴 끝에서 나온 철근이 부스러기를 물고 있다.
# 두 구간 사이의 층 바닥은 성하게 남아 있어 그 밑이 쉬는 자리라는 것이 보인다. 돌은 카메라 위에서 나와 이 끝의 앞을 지나 떨어진다.
const LEDGE_Y: float = 112.0      # 층 바닥의 밑면. 카메라가 가장 낮을 때 화면 위 끝(80)에 걸린다

# 앞이 뜯긴 층 바닥. x0~x1 은 구간, y 는 밑면, back 은 뒷벽의 앞면이다.
# 위쪽 켜가 앞으로 더 남고 아래쪽 켜는 군데군데 떨어져 나가, 두 켜 사이에서 철근이 나온다.
func torn_slab(x0: float, x1: float, y: float, back: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x0) * 31 + int(x1)
	var core: Dictionary = {"b": Vector4(0.0, 0.0, 0.6, 0.3), "wear": 0.8, "r": 1.2, "takes": true}
	k.solid(Vector3(x0, y - 30.0, back), Vector3(x1, y - 12.0, -112.0), Kit.M.CONCRETE, _with(core, {"tint": Parts.CONC * 0.34, "seed": 1300}), {"sides": "b"})
	k.card(-62.0)      # 뜯긴 끝은 들쭉날쭉한 윤곽으로만 보이므로 두 켜를 한 장에 담는다
	var x: float = x0
	var i: int = 0
	while x < x1 - 1.0:
		var w: float = minf(rng.randf_range(54.0, 150.0), x1 - x)
		if x1 - x - w < 34.0:
			w = x1 - x
		var cx: float = x + w * 0.5
		var top: float = rng.randf_range(-78.0, -40.0)      # 위쪽 켜의 앞 끝
		k.put(Kit.S.ROCK, Vector3(cx, y - 22.0, (top - 118.0) * 0.5), Vector3(w * 0.5 + 9.0, 9.0, (top + 118.0) * 0.5), Kit.M.CONCRETE,
			_with(core, {"tint": Parts.CONC * rng.randf_range(0.42, 0.54), "rot": Vector3(0.0, rng.randf_range(-9.0, 9.0), rng.randf_range(-2.2, 2.2)), "a": Vector4(10.0, 17.0, 0.0, 0.0), "seed": 1301 + i}))
		if i % 4 != 2:      # 아래쪽 켜. 네 토막에 하나는 통째로 떨어져 나갔다
			var low: float = top - rng.randf_range(10.0, 34.0)
			var hw: float = w * rng.randf_range(0.36, 0.56)
			k.put(Kit.S.ROCK, Vector3(cx + rng.randf_range(-0.1, 0.1) * w, y - 7.0, (low - 118.0) * 0.5), Vector3(hw, rng.randf_range(6.0, 9.5), (low + 118.0) * 0.5), Kit.M.CONCRETE,
				_with(core, {"tint": Parts.CONC * rng.randf_range(0.34, 0.46), "rot": Vector3(0.0, rng.randf_range(-12.0, 12.0), rng.randf_range(-5.0, 5.0)), "a": Vector4(9.0, 13.0, 0.0, 0.0), "seed": 1320 + i}))
		if i % 3 != 0:
			_frayed(Vector3(x + w * rng.randf_range(0.2, 0.8), y - 13.0, top - 6.0), rng, i % 3 == 1)
		for j in 1 + int(w / 90.0):      # 뜯긴 자리에 짧게 남은 토막
			var s := Vector3(x + w * rng.randf(), y - 13.0 + rng.randf_range(-3.0, 3.0), top - 8.0)
			_rod(s, s + Vector3(rng.randf_range(-6.0, 6.0), rng.randf_range(1.0, 7.0), rng.randf_range(12.0, 24.0)), 1.1, Parts.RUST * 0.75, Kit.M.RUST)
		k.mark(Kit.K.CRACK, Vector3(cx, y - 22.0, top), Vector2(w * 0.3, 8.0), Kit.F.WALL, Color.BLACK, 0.9, Vector4.ZERO, rng.randf_range(-60.0, 60.0))
		x += w
		i += 1
	k.uncard()

# 뜯긴 끝에서 엉켜 늘어진 철근 한 뭉치. held 이면 끝에 콘크리트 덩이가 매달려 있다.
func _frayed(at: Vector3, rng: RandomNumberGenerator, held: bool) -> void:
	var hang := Vector3(at.x + rng.randf_range(-10.0, 10.0), at.y + rng.randf_range(24.0, 40.0), at.z + 14.0)
	for j in 3:
		var a := at + Vector3(-11.0 + 10.0 * float(j) + rng.randf_range(-3.0, 3.0), rng.randf_range(-2.0, 2.0), 0.0)
		var b := a + Vector3(rng.randf_range(-5.0, 5.0), rng.randf_range(2.0, 7.0), rng.randf_range(9.0, 15.0))
		var c := hang + Vector3(rng.randf_range(-7.0, 7.0), rng.randf_range(-14.0, 4.0), 0.0)
		if j == 2 and not held:      # 한 가닥은 옆으로 들려 있다
			c = b + Vector3(rng.randf_range(12.0, 22.0) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(-3.0, 9.0), 2.0)
		_rod(a, b, 1.1, Parts.RUST * 0.8, Kit.M.RUST)
		_rod(b, b.lerp(c, 0.5) + Vector3(0.0, 2.0, 1.0), 1.1, Parts.RUST * 0.8, Kit.M.RUST)
		_rod(b.lerp(c, 0.5) + Vector3(0.0, 2.0, 1.0), c, 1.1, Parts.RUST * 0.8, Kit.M.RUST)
	if held:
		var s: float = rng.randf_range(9.0, 14.0)
		k.put(Kit.S.ROCK, hang + Vector3(0.0, s * 0.5, 0.0), Vector3(s * 1.15, s * 0.8, s * 0.8), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.50, "b": Vector4(0.0, 0.0, 0.6, 0.3), "wear": 0.8, "r": 1.0,
			"rot": Vector3(9.0, 24.0, rng.randf_range(-34.0, 34.0)), "a": Vector4(6.0, 9.0, 0.0, 0.0), "seed": 1340 + int(at.x) % 40})

# 두 구간 사이에 남은 성한 층 바닥. 앞 끝을 보가 받치고 있다.
func whole_slab(x0: float, x1: float, y: float, back: float) -> void:
	var o: Dictionary = {"tint": Parts.CONC * 0.40, "b": Vector4(0.0, 0.0, 0.4, 0.5), "wear": 0.7, "r": 1.4, "takes": true}
	k.solid(Vector3(x0, y - 29.0, back), Vector3(x1, y, -46.0), Kit.M.CONCRETE, _with(o, {"seed": 1360}), {"sides": "b"})
	k.mass(Vector3(x0 - 4.0, y - 34.0, -46.0), Vector3(x1 + 4.0, y + 12.0, -18.0), {"sides": "lrb", "tol": 6.0})
	k.put(Kit.S.ROCK, Vector3((x0 + x1) * 0.5, y - 11.0, -32.0), Vector3((x1 - x0) * 0.5 + 4.0, 23.0, 14.0), Kit.M.CONCRETE, _with(o, {"tint": Parts.CONC * 0.44, "a": Vector4(1.4, 12.0, 0.0, 0.0), "seed": 1361}))
	k.close()
	k.mark(Kit.K.DAMP, Vector3((x0 + x1) * 0.5, y - 2.0, -18.0), Vector2((x1 - x0) * 0.5, 15.0), Kit.F.WALL, Color.BLACK, 0.8)
	k.card(-30.0)
	for s in [-1.0, 1.0]:      # 뜯겨 나간 옆 바닥이 잡아당긴 끝
		var e: float = (x0 + x1) * 0.5 + (x1 - x0) * 0.5 * float(s)
		k.mark(Kit.K.CRACK, Vector3(e - 24.0 * float(s), y - 12.0, -18.0), Vector2(30.0, 13.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 52.0 * float(s))
		for i in 3:
			var a := Vector3(e - 4.0 * float(s), y - 24.0 + 10.0 * float(i), -34.0)
			_rod(a, a + Vector3((15.0 + 5.0 * float(i % 2)) * float(s), 2.0 + 5.0 * float(i % 2), 2.0), 1.1, Parts.RUST * 0.8, Kit.M.RUST)
	k.uncard()

# 돌이 닿는 면. 떨어지는 자리에서 가장 높은 발판이거나 땅이다(FallingDebris 와 같은 셈). [x0, x1, y] 의 배열을 돌려준다.
static func struck(map: Dictionary, x0: float, x1: float) -> Array:
	var ground: float = MapData.ground_y(map)
	var cuts: Array[float] = [x0, x1]
	var decks: Array = []
	for e in map.get("platforms", []):
		var q: Vector2 = (e as Dictionary).get("pos", Vector2.ZERO)
		var half: float = float((e as Dictionary).get("w", 220.0)) * 0.5
		if q.x + half > x0 and q.x - half < x1:
			decks.append([q.x - half, q.x + half, q.y])
			cuts.append(clampf(q.x - half, x0, x1))
			cuts.append(clampf(q.x + half, x0, x1))
	cuts.sort()
	var out: Array = []
	for i in cuts.size() - 1:
		if cuts[i + 1] - cuts[i] < 2.0:
			continue
		var mid: float = (cuts[i] + cuts[i + 1]) * 0.5
		var y: float = ground
		for d in decks:
			if mid > float(d[0]) and mid < float(d[1]):
				y = minf(y, float(d[2]))
		out.append([cuts[i], cuts[i + 1], y])
	return out

# 돌에 맞아 갈라지고 돌가루가 앉은 면. front 는 그 면의 앞 모서리다.
func scars(x0: float, x1: float, y: float, front: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x0 + y) * 17 + int(x1)
	var x: float = x0 + rng.randf_range(12.0, 40.0)
	while x < x1 - 8.0:
		var s: float = rng.randf_range(0.7, 1.25)
		var z: float = front - rng.randf_range(10.0, 30.0)
		k.mark(Kit.K.BLEACH, Vector3(x, y, z), Vector2(46.0 * s, 17.0 * s), Kit.F.TOP, Color(0.50, 0.475, 0.43), 0.62)
		k.mark(Kit.K.CRACK, Vector3(x, y, z), Vector2(30.0 * s, 15.0), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, rng.randf_range(-70.0, 70.0))
		k.mark(Kit.K.SOOT, Vector3(x, y, z), Vector2(13.0 * s, 8.0 * s), Kit.F.TOP, Color(0.030, 0.028, 0.026), 0.8)
		k.mark(Kit.K.CRACK, Vector3(x + 5.0, y + 11.0 * s, front), Vector2(20.0 * s, 13.0 * s), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 90.0 + rng.randf_range(-34.0, 34.0))
		k.mark(Kit.K.BLEACH, Vector3(x, y + 6.0, front), Vector2(46.0 * s, 15.0), Kit.F.WALL, Color(0.42, 0.40, 0.36), 0.40)
		x += rng.randf_range(62.0, 128.0) * s

# 땅에 떨어져 부서진 조각. 걷는 자리(z -14 보다 앞)는 비워 두고 뒤쪽으로 튀어 있다.
func crumbs(x0: float, x1: float, y: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x0) * 13 + int(x1) * 5
	var x: float = x0 + rng.randf_range(4.0, 20.0)
	var i: int = 0
	while x < x1 - 6.0:
		var s: float = rng.randf_range(1.8, 4.2) if i % 4 != 0 else rng.randf_range(5.0, 8.4)
		var z: float = -rng.randf_range(16.0, 58.0)
		var flat: bool = s < 2.6 and base >= 0      # 얇은 것은 바닥의 그림에 담고, 굵은 것은 깊이 둘로 모은다
		if flat:
			_floor()
		else:
			k.card(-26.0 if z > -37.0 else -48.0)
		k.put(Kit.S.ROCK, Vector3(x, y - s * 0.6, z), Vector3(s * rng.randf_range(0.9, 1.4), s * 0.72, s), Kit.M.CONCRETE,
			{"tint": Parts.CONC * rng.randf_range(0.34, 0.60), "b": Vector4(0.0, 0.0, 0.4, 0.3), "wear": 0.6, "r": 0.5, "rot": Vector3(rng.randf_range(-20.0, 20.0), rng.randf_range(0.0, 180.0), rng.randf_range(-18.0, 18.0)), "a": Vector4(s * 0.55, s * 1.6, 0.0, 0.0), "seed": 1400 + i})
		if flat:
			k.close()
		else:
			k.uncard()
		x += rng.randf_range(9.0, 34.0) * (1.0 if i % 5 != 4 else 2.4)
		i += 1

# ── 방에 놓기 ─────────────────────────────────────────────
# 방을 짓는 스크립트가 부른다. room 은 방의 이름("back_alley_0"), map 은 그 방의 배치 자료다. 자리는 모두 게임과 같은 자료에서 읽는다.
#
#	var dev: RefCounted = Devices.new(k)
#	dev.group = G.DOOR                              장치에 달린 등(나가는 문, 대피 칸)이 속할 빛 묶음
#	dev.base = p.ground(map, BACK, EDGE)            바닥 덩어리의 번호. 문턱과 바닥의 칠이 여기에 붙고, 컨베이어의 구덩이도 이 바닥에 난다
#	k.zone = "near"
#	placed = dev.place(map, "back_alley_0")         rig() 에서 "devices": placed 로 넘긴다
#
# rig 의 devices 에 이름이 있는 것은 게임이 다시 그리지 않는다(DeviceArt.baked_in). 부르지 않으면 게임이 그 위에 그리고 방의 빛으로 비춘다.
# 움직이거나 상태가 바뀌는 것(문짝, 손잡이, 등, 해치, 엄폐물, 움직이는 발판)은 짓지 않는다. 늘 게임이 그린다.

func place(map: Dictionary, room: String) -> Array[String]:
	var from: Array[int] = [k._p.size(), k.masses.size(), k._k.size(), k._l.size()]
	var out: Array[String] = _place(map, room)
	k.set_meta("placed", [from, [k._p.size(), k.masses.size(), k._k.size(), k._l.size()]])      # 장치는 게임이 그리는 것과 자리가 맞아야 하므로 Sill 이 물리지 않는다
	return out

func _place(map: Dictionary, room: String) -> Array[String]:
	var out: Array[String] = []
	var ground: float = MapData.ground_y(map)
	var door: Vector2 = exit_at(map)
	if door != Vector2.INF:
		exit_door(door.x, door.y)
		out.append("exit")
	for e in map.get("moving_platforms", []):
		var d: Dictionary = e
		platform_rail(d["from"], d["to"], float(d.get("w", 160.0)))
		_once(out, "rail")
	for x in map.get("cover_niches", []):
		niche(float(x), ground, float(map.get("niche_half", 90.0)))
		_once(out, "niche")
	for e in map.get("shutters", []):
		shutter(float((e as Dictionary)["x"]), ground, SKY)
		_once(out, "shutter")
	var gate: Dictionary = map.get("mid_gate", {})
	if not gate.is_empty():
		var h: float = StageMidGate.GATE_H
		var top := Vector2(float(gate.get("x", 0.0)), ground - h)
		var mode: String = str(gate.get("mode", "lever"))
		if mode == "beam":
			emitters(top, h)
			out.append("emitters")
		else:
			gate_frame(top, h)
			out.append("gate")
		if mode == "lever":
			var at: Vector2 = gate.get("lever", Vector2(top.x - 480.0, ground - 32.0))
			signal_pipe(StageMidGate.wire_of(gate, ground))
			lever_base(at)
			out.append_array(["line", "lever"])
	for e in map.get("conveyors", []):
		var d: Dictionary = e
		belt(float(d["x1"]), float(d["x2"]), ground, signf(float(d.get("dir", 1))))
		_once(out, "belt")
	for e in map.get("hurdles", []):
		var d: Dictionary = e
		if not bool(d.get("floor", false)):
			var from: Array[int] = [k._p.size(), k.masses.size(), k._k.size()]
			hurdle(float(d["x"]), ground, float(d.get("w", 46.0)), float(d.get("h", 100.0)), int(float(d["x"]) / 10.0))
			_astride(from, 16.0)
			_once(out, "hurdle")
	if map.has("easter_egg"):
		sealed_door(float((map["easter_egg"] as Dictionary)["trigger_x"]), ground)
		out.append("sealed")
	if str(map.get("goal_type", "")) == "SEQUENCE":
		for x in StageHiddenArchive.SPOTS:
			terminal(x, ground, -6.0)
		out.append("terminal")
	for e in map.get("discharge_jets", []):
		outlet(float((e as Dictionary)["x"]), ground, float((e as Dictionary).get("dir", 1)))
		_once(out, "outlet")
	for e in map.get("steam_vents", []):
		vent(float((e as Dictionary)["x"]), ground)
		_once(out, "vent")
	for e in map.get("drips", []):
		drip_pipe(float((e as Dictionary)["x"]), float((e as Dictionary).get("src_y", 210.0)), SKY)
		_once(out, "drip")
	for e in map.get("debris_zones", []):
		for s in struck(map, float((e as Dictionary)["x_min"]), float((e as Dictionary)["x_max"])):
			if is_equal_approx(float(s[2]), ground):
				crumbs(float(s[0]), float(s[1]), ground)
		_once(out, "debris")
	for e in map.get("arc_zones", []):
		arc(float((e as Dictionary)["x1"]), float((e as Dictionary)["x2"]), ground)
		_once(out, "arc")
	for x in (map.get("train_hazard", {}) as Dictionary).get("lights", []):
		track_signal(float(x), ground, SKY)
		_once(out, "signal")
	var spot: Dictionary = secret(room)
	if spot.has("lever"):
		lever_base(spot["lever"])
		_once(out, "lever")
	for e in spot.get("drops", []):
		var d: Array = e
		drop_hoist((d[0] as Vector2).x, (d[0] as Vector2).y - DeviceArt.HOIST, float(d[2]))
		_once(out, "hoist")
	return out

const SKY: float = -240.0      # 위로 이어지는 것이 끝나는 높이. 카메라가 닿지 않는다

static func _once(out: Array[String], what: String) -> void:
	if not out.has(what):
		out.append(what)

# 나가는 문이 서는 자리(가운데 x, 발을 딛는 y). 문이 없는 방(싸움터, 숨은 기록실)은 INF 다.
static func exit_at(map: Dictionary) -> Vector2:
	if ["ENEMY_CLEAR", "SEQUENCE"].has(str(map.get("goal_type", "POSITION"))):
		return Vector2.INF
	var at: Vector2 = map.get("goal_pos", Vector2.ZERO)
	if at == Vector2.ZERO:
		at = Vector2((map["world_size"] as Vector2).x - 80.0, MapData.ground_y(map) - 60.0)
	return Vector2(at.x, at.y + StageClear.door_foot(map, at))

# 그 방에 숨은 장치(레버, 해치, 내려오는 발판)의 자리. 없으면 빈 사전이다.
static func secret(room: String) -> Dictionary:
	var home: Array = RoomMark.room_of(room)
	var spot: Dictionary = {} if home.is_empty() else StageSecrets.SPOTS.get(home[0], {})
	return spot if int(spot.get("seg", 0)) == int((home + ["", -1])[1]) else {}

# 장치가 붙거나 파고드는 벽. 장치를 방과 함께 굽든 게임이 위에 그리든 그 자리에 벽이 있어야 장치가 떠 보이지 않는다.
# 시차가 없는 층에, 앞면이 z 에 오게 세운다. 문과 대피 칸은 안쪽 벽과 옆벽과 천장까지 스스로 지으므로 벽은 구멍만 내면 된다.
#   what 무엇이 붙는가, area 벽이 덮어야 하는 네모, z 벽의 앞면, hole 뚫을 네모(없으면 빈 네모)
#   debris 와 roof 는 벽이 아니라 천장이다. debris 위에는 무너진 것이 있어야 돌이 떨어지는 까닭이 보이고, roof 는 돌이 떨어지지 않는 자리다
# 해치와 감개는 게임이 z = 0 에 그리거나 그 자리에 묶인다. 그것이 붙는 함과 팔도 z = 0 가까이까지 나와야 화면 끝에서 떨어져 보이지 않는다.
# 관문과 셔터와 레버는 바닥에 제 다리로 서 있다. 그 뒤의 벽은 z = -60 보다 멀리 둔다. 더 가까우면 기둥이 벽에 묻힌다.
static func mounts(map: Dictionary, room: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ground: float = MapData.ground_y(map)
	var right: float = (map["world_size"] as Vector2).x
	var door: Vector2 = exit_at(map)
	if door != Vector2.INF:
		var wide: bool = right > 1400.0 and door.x > right - 420.0      # 가로로 긴 방의 끝에 난 문은 방의 끝 벽에 달려 있다
		var top: float = SKY if wide else door.y - 216.0
		out.append({"what": "exit", "z": -16.0, "area": Rect2(door.x - 62.0, top, (right + 90.0 - door.x + 62.0) if wide else 124.0, door.y - top), "hole": Rect2(door.x - 34.0, door.y - 162.0, 68.0, 162.0)})
	for x in map.get("cover_niches", []):
		var half: float = float(map.get("niche_half", 90.0))
		out.append({"what": "niche", "z": -15.0, "area": Rect2(float(x) - half - 24.0, ground - 200.0, half * 2.0 + 48.0, 200.0), "hole": Rect2(float(x) - half - 2.0, ground + NICHE.position.y - 7.0, half * 2.0 + 4.0, 7.0 - NICHE.position.y)})
	if map.has("easter_egg"):
		out.append({"what": "sealed", "z": -20.0, "area": Rect2(float((map["easter_egg"] as Dictionary)["trigger_x"]) - 78.0, ground - 174.0, 156.0, 174.0), "hole": Rect2()})
	var zones: Array = map.get("debris_zones", [])
	for i in zones.size():
		var a: float = float((zones[i] as Dictionary)["x_min"])
		var b: float = float((zones[i] as Dictionary)["x_max"])
		out.append({"what": "debris", "z": -46.0, "area": Rect2(a, LEDGE_Y - 29.0, b - a, 29.0), "hole": Rect2()})
		if i + 1 < zones.size():
			out.append({"what": "roof", "z": -18.0, "area": Rect2(b, LEDGE_Y - 29.0, float((zones[i + 1] as Dictionary)["x_min"]) - b, 29.0), "hole": Rect2()})
	var spot: Dictionary = secret(room)
	if spot.has("hatch"):
		var size: Vector2 = spot["hatch"][1] + Vector2(8.0, 8.0)
		out.append({"what": "hatch", "z": -3.0, "area": Rect2((spot["hatch"][0] as Vector2) - size * 0.5, size), "hole": Rect2()})
	for e in spot.get("drops", []):
		var at: Vector2 = (e as Array)[0]
		var w: float = float((e as Array)[2]) + 28.0
		out.append({"what": "hoist", "z": -6.0, "area": Rect2(at.x - w * 0.5, at.y - DeviceArt.HOIST - 34.0, w, 62.0), "hole": Rect2()})
	return out

# mounts 를 뒷벽에서 앞으로 나온 덩어리로 짓는다. back 은 그 방 뒷벽의 앞면이고, mat 과 o 는 문과 대피 칸을 품는 벽의 재질이다.
# 해치는 벽에 붙은 철제 함으로, 감개는 벽에서 뻗은 두 팔로, 돌이 나오는 자리는 앞이 뜯긴 층 바닥으로 짓는다.
# 방에 어울리는 것을 따로 지었으면 그 이름을 skip 에 적는다. 뚫린 마당이라면 debris 와 roof 를 빼고 돌을 나르는 컨베이어와 캐노피를 그 자리에 짓는다.
func mount(map: Dictionary, room: String, back: float, mat: int = Kit.M.CONCRETE, o: Dictionary = {"tint": Parts.CONC * 0.9, "b": Vector4(98.0, 124.0, 0.9, 0.6), "wear": 0.8, "r": 1.6, "takes": true}, skip: Array = []) -> void:
	for m in mounts(map, room):
		if skip.has(m["what"]):
			continue
		var a: Rect2 = m["area"]
		var h: Rect2 = m["hole"]
		var z: float = m["z"]
		if str(m["what"]) == "debris":
			torn_slab(a.position.x, a.end.x, a.end.y, back)
			continue
		if str(m["what"]) == "roof":
			whole_slab(a.position.x, a.end.x, a.end.y, back)
			continue
		if str(m["what"]) == "hatch":
			k.mass(_v(a.position, back), _v(a.end, z))
			_paint(_v(a.position, back), _v(a.end, z), Color(0.119, 0.130, 0.140), 0.34, 1.2, Vector4(0.8, 0.0, 0.0, 1.0), {"seed": 518, "takes": true})
			k.close()
			continue
		if str(m["what"]) == "hoist":
			for x in [a.position.x + 15.0, a.end.x - 15.0]:      # 감개의 벽판 뒤로 이어지는 두 팔
				k.solid(Vector3(float(x) - 4.0, a.position.y + 10.0, back), Vector3(float(x) + 4.0, a.position.y + 50.0, z), Kit.M.PAINT, {"tint": Parts.STEEL * 0.74, "wear": 0.36, "r": 0.8, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
			continue
		k.mass(_v(a.position, back), _v(a.end, z), {"hollow": h.has_area()})
		var parts: Array = [[a.position, a.end]]
		if h.has_area():
			parts = [[a.position, Vector2(h.position.x, a.end.y)], [Vector2(h.end.x, a.position.y), a.end], [Vector2(h.position.x, a.position.y), Vector2(h.end.x, h.position.y)]]
		for c in parts:
			k.block(_v(c[0], back), _v(c[1], z), mat, o)
		_black(Vector3(a.position.x, a.position.y - 0.6, back), Vector3(a.end.x, a.position.y + 1.0, z))      # 윗면은 밟는 자리로 보이지 않게 검게 덮는다. 벽의 덩어리에 들어야 윗면의 기울기를 따른다
		k.close()

# ── 따로 찍는 조각의 목록 ───────────────────────────────────
# name 조각 이름, make 부를 함수와 인자, at 원점(짓는 자리), box 원점에서 본 네모, dots 1px 당 점 수, page 담을 판
# floor 를 적으면 그 높이에 그늘만 받는 바닥을 깐다. reach 는 구석 그늘을 재는 거리다.

const FLOOR_Y: float = 600.0
const HURDLES: Array[Vector2] = [Vector2(50.0, 90.0), Vector2(50.0, 115.0), Vector2(50.0, 145.0)]

static func sheet() -> Array:
	var out: Array = []
	for e in [[168.0, 72.0, 3], [150.0, 64.0, 4]]:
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
		out.append({"name": "deck%d" % int(w), "make": "deck", "args": [0.0, 490.0, w], "at": Vector2(0.0, 490.0), "box": Rect2(-w * 0.5 - 2.0, -20.0, w + 4.0, 34.0), "dots": 2.0, "page": "common"})
	# 레버의 손잡이, 등, 해치, 떨어지는 발판
	out.append({"name": "lever_arm", "make": "lever_arm", "args": [0.0, 560.0], "at": Vector2(0.0, 560.0), "box": Rect2(-7.0, -35.0, 14.0, 42.0), "dots": 3.0, "page": "common"})
	out.append({"name": "lever_knob", "make": "lever_knob", "args": [0.0, 523.0], "at": Vector2(0.0, 560.0), "box": Rect2(-9.0, -46.0, 18.0, 18.0), "dots": 3.0, "page": "common", "peak": 3.4})
	for e in LAMPS:
		out.append({"name": "lamp%dx%d" % [int(e.x), int(e.y)], "make": "lamp_box", "args": [0.0, 400.0, e.x, e.y], "at": Vector2(0.0, 400.0), "box": Rect2(-e.x * 0.5 - 3.0, -e.y * 0.5 - 3.0, e.x + 6.0, e.y + 6.0), "dots": 2.0, "page": "common", "peak": 2.0})
	out.append({"name": "pip", "make": "pip", "args": [0.0, 400.0], "at": Vector2(0.0, 400.0), "box": Rect2(-5.0, -5.0, 10.0, 10.0), "dots": 2.0, "page": "common", "peak": 2.0})
	for e in [Vector2(80.0, 50.0), Vector2(70.0, 60.0)]:
		out.append({"name": "hatch%d" % int(e.x), "make": "hatch", "args": [Vector2(0.0, 290.0), e], "at": Vector2(0.0, 290.0), "box": Rect2(-e.x * 0.5 - 2.0, -e.y * 0.5 - 3.0, e.x + 4.0, e.y + 6.0), "dots": 2.0, "page": "common", "peak": 2.6})
	out.append({"name": "drop", "make": "drop_deck", "args": [0.0, 380.0, 100.0], "at": Vector2(-50.0, 380.0), "box": Rect2(-1.0, -22.0, 102.0, 32.0), "dots": 2.0, "page": "common", "peak": 2.6})
	out.append({"name": "rope", "make": "rope", "args": [0.0, 340.0, 460.0], "at": Vector2(0.0, 376.0), "box": Rect2(-2.0, 0.0, 4.0, 48.0), "dots": 3.0, "page": "common"})
	# 셔터의 문짝과 관문의 철문. 가운데를 되풀이해 높이를 채운다
	out.append({"name": "leaf", "make": "shutter_leaf", "args": [0.0, 400.0, 208.0], "at": Vector2(0.0, 400.0), "box": Rect2(-15.0, 104.0, 30.0, 104.0), "dots": 2.0, "page": "common"})
	out.append({"name": "slab", "make": "gate_slab", "args": [0.0, 300.0, 588.0, false], "at": Vector2(0.0, 396.0), "box": Rect2(-28.0, 0.0, 56.0, 96.0), "dots": 2.0, "page": "common"})
	out.append({"name": "slab_foot", "make": "gate_slab", "args": [0.0, 408.0, 600.0, true], "at": Vector2(0.0, 408.0), "box": Rect2(-28.0, 0.0, 56.0, 192.0), "dots": 2.0, "page": "common"})
	# 줍는 것
	out.append({"name": "gem", "make": "gem", "args": [0.0, 400.0], "at": Vector2(0.0, 400.0), "box": Rect2(-13.0, -17.0, 26.0, 34.0), "dots": 3.0, "page": "common", "coat": true, "peak": 3.4})
	out.append({"name": "cross", "make": "cross", "args": [0.0, 400.0], "at": Vector2(0.0, 400.0), "box": Rect2(-16.0, -16.0, 32.0, 32.0), "dots": 3.0, "page": "common", "coat": true, "peak": 3.4})
	out.append({"name": "board", "make": "board", "args": [0.0, 400.0, 90.0, 60.0], "at": Vector2(0.0, 400.0), "box": Rect2(-46.0, -31.0, 92.0, 62.0), "dots": 2.0, "page": "common"})
	# 아직 굽지 않은 방에 놓는 붙박이. 방을 모두 구우면 이 판은 필요 없다
	out.append({"name": "hoist", "make": "drop_hoist", "args": [0.0, 200.0, 100.0], "at": Vector2(0.0, 200.0), "box": Rect2(-59.0, -34.0, 118.0, 60.0), "dots": 2.0, "page": "still"})
	out.append({"name": "shutter_head", "make": "shutter_head", "args": [0.0, 344.0], "at": Vector2(0.0, 344.0), "box": Rect2(-54.0, -50.0, 108.0, 54.0), "dots": 2.0, "page": "still"})
	out.append({"name": "shutter_duct", "make": "shutter_duct", "args": [0.0, 0.0, 400.0], "at": Vector2(0.0, 206.0), "box": Rect2(-27.0, 0.0, 54.0, 64.0), "dots": 2.0, "page": "still"})
	out.append({"name": "shutter_guide", "make": "shutter_guides", "args": [0.0, 300.0, 600.0], "at": Vector2(0.0, 442.0), "box": Rect2(-25.0, 0.0, 50.0, 32.0), "dots": 2.0, "page": "still"})
	out.append({"name": "shutter_sill", "make": "shutter_sill", "args": [0.0, 600.0, 17.0], "at": Vector2(0.0, 600.0), "box": Rect2(-42.0, -7.0, 84.0, 10.0), "dots": 2.0, "page": "still"})
	out.append({"name": "gate_head", "make": "gate_head", "args": [Vector2(0.0, 120.0)], "at": Vector2(0.0, 120.0), "box": Rect2(-62.0, -34.0, 124.0, 48.0), "dots": 2.0, "page": "still"})
	out.append({"name": "gate_post", "make": "gate_post", "args": [0.0, 200.0, 600.0, 1.0], "at": Vector2(0.0, 371.0), "box": Rect2(-9.0, 0.0, 18.0, 74.0), "dots": 2.0, "page": "still"})
	out.append({"name": "gate_shoe", "make": "gate_shoe", "args": [0.0, 600.0], "at": Vector2(0.0, 600.0), "box": Rect2(-15.0, -20.0, 30.0, 22.0), "dots": 2.0, "page": "still"})
	out.append({"name": "gate_sill", "make": "gate_sill", "args": [0.0, 600.0, 17.0], "at": Vector2(0.0, 600.0), "box": Rect2(-20.0, -7.0, 40.0, 10.0), "dots": 2.0, "page": "still"})
	out.append({"name": "pipe", "make": "pipe_run", "args": [Vector2(-48.0, 390.0), Vector2(96.0, 390.0)], "at": Vector2(0.0, 390.0), "box": Rect2(0.0, -8.0, 48.0, 18.0), "dots": 2.0, "page": "still"})
	out.append({"name": "pipe_box", "make": "pipe_box", "args": [Vector2(0.0, 390.0)], "at": Vector2(0.0, 390.0), "box": Rect2(-9.0, -9.0, 18.0, 20.0), "dots": 2.0, "page": "still"})
	out.append({"name": "emitter_top", "make": "emitter_top", "args": [0.0, 380.0], "at": Vector2(0.0, 380.0), "box": Rect2(-38.0, -36.0, 76.0, 42.0), "dots": 2.0, "page": "still"})
	out.append({"name": "emitter_post", "make": "emitter_posts", "args": [32.0, 380.0, 600.0], "at": Vector2(0.0, 450.0), "box": Rect2(-4.0, 0.0, 8.0, 48.0), "dots": 2.0, "page": "still"})
	out.append({"name": "emitter_foot", "make": "emitter_foot", "args": [0.0, 600.0], "at": Vector2(0.0, 600.0), "box": Rect2(-38.0, -26.0, 76.0, 28.0), "dots": 2.0, "page": "still"})
	out.append({"name": "niche", "make": "niche", "args": [0.0, 560.0, 90.0, {"alone": true}], "hide": ["niche_lid", [0.0, 560.0, 90.0]], "at": Vector2(0.0, 560.0), "box": Rect2(-103.0, -170.0, 206.0, 174.0), "dots": 1.5, "page": "still", "own": true, "peak": 3.6})
	out.append({"name": "lever_base", "make": "lever_base", "args": [Vector2(0.0, 560.0)], "at": Vector2(0.0, 560.0), "box": Rect2(-20.0, -12.0, 40.0, 47.0), "dots": 2.0, "page": "still"})
	out.append({"name": "exit", "make": "exit_door", "args": [0.0, FLOOR_Y, 96.0, 0.0], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-45.0, -168.0, 90.0, 174.0), "dots": 2.0, "page": "still", "own": true})
	out.append({"name": "exit_sign", "make": "exit_sign", "args": [0.0, FLOOR_Y], "at": Vector2(-37.0, FLOOR_Y), "box": Rect2(0.0, -200.0, 74.0, 40.0), "dots": 2.0, "page": "still", "peak": 3.8})
	out.append({"name": "rail_rod", "make": "rail_rods", "args": [0.0, 490.0, 48.0], "at": Vector2(0.0, 490.0), "box": Rect2(-24.0, -4.0, 48.0, 18.0), "dots": 2.0, "page": "still"})
	out.append({"name": "rail_tie", "make": "rail_tie", "args": [Vector2(0.0, 494.6), Vector2.RIGHT], "at": Vector2(0.0, 490.0), "box": Rect2(-4.0, -5.0, 8.0, 20.0), "dots": 2.0, "page": "still"})
	out.append({"name": "rail_end", "make": "rail_end", "args": [Vector2(0.0, 494.6), Vector2.RIGHT], "at": Vector2(0.0, 490.0), "box": Rect2(-2.0, -7.0, 22.0, 24.0), "dots": 2.0, "page": "still"})
	# 컨베이어, 길을 막은 콘크리트. 지켜야 하는 구역의 선도 이 판에 담는다(Zone.rows)
	out.append({"name": "belt_run", "make": "belt_run", "args": [-140.0, 280.0, FLOOR_Y, -9.0], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(0.0, -4.0, 140.0, 26.0), "dots": 2.0, "page": "plant"})
	out.append({"name": "belt_arrow", "make": "belt_arrow", "args": [0.0, FLOOR_Y], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-12.0, 2.0, 30.0, 15.0), "dots": 2.0, "page": "plant"})
	for i in 2:
		out.append({"name": "belt_cap%d" % i, "make": "belt_cap", "args": [0.0, FLOOR_Y, i == 1], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-20.0, -5.0, 40.0, 29.0), "dots": 2.0, "page": "plant"})
	for e in HURDLES:
		out.append({"name": "hurdle%d" % int(e.y), "make": "hurdle", "args": [0.0, FLOOR_Y, e.x, e.y, int(e.y) / 7], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-e.x * 0.5 - 18.0, -e.y - 34.0, e.x + 36.0, e.y + 38.0), "dots": 2.0, "page": "plant", "floor": true})
	# 발판 단추, 도면에 없는 문, 옛 기록 단말, 봉쇄 구역
	for e in [Vector2(60.0, 8.0), Vector2(70.0, 10.0)]:
		out.append({"name": "plate%d" % int(e.x), "make": "press_plate", "args": [0.0, FLOOR_Y - e.y * 0.5, e.x, e.y], "at": Vector2(0.0, FLOOR_Y - e.y * 0.5), "box": Rect2(-e.x * 0.5 - 10.0, -e.y * 0.5 - 5.0, e.x + 20.0, e.y + 7.0), "dots": 2.0, "page": "sealed"})
	out.append({"name": "plate_strip", "make": "plate_strip", "args": [0.0, 596.0, 60.0, 8.0], "at": Vector2(0.0, 596.0), "box": Rect2(-27.0, -4.0, 54.0, 4.0), "dots": 2.0, "page": "sealed", "peak": 2.0})
	out.append({"name": "sealed", "make": "sealed_door", "args": [0.0, FLOOR_Y], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-74.0, -174.0, 148.0, 176.0), "dots": 2.0, "page": "sealed"})
	out.append({"name": "terminal", "make": "terminal", "args": [0.0, FLOOR_Y], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-109.0, -215.0, 238.0, 219.0), "dots": 1.5, "page": "sealed", "floor": true})
	for i in 2:
		out.append({"name": "terminal_lit%d" % (i + 1), "make": "terminal_lit", "args": [0.0, FLOOR_Y, [1500, 2700][i]], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-34.0, -193.0, 68.0, 88.0), "dots": 1.5, "page": "sealed", "peak": 2.6})
	out.append({"name": "quar_band", "make": "quar_band", "args": [0.0, 500.0], "at": Vector2(0.0, 500.0), "box": Rect2(-25.0, -12.0, 50.0, 24.0), "dots": 2.0, "page": "sealed"})
	out.append({"name": "quar_foot", "make": "quar_foot", "args": [0.0, FLOOR_Y], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-33.0, -12.0, 66.0, 15.0), "dots": 2.0, "page": "sealed"})
	out.append({"name": "quar_board", "make": "quar_board", "args": [0.0, 400.0, 104.0, 48.0], "at": Vector2(0.0, 400.0), "box": Rect2(-53.0, -26.0, 106.0, 52.0), "dots": 2.0, "page": "sealed"})
	out.append({"name": "quar_wall", "make": "quar_wall", "args": [-400.0, 1100.0, 200.0, 900.0], "at": Vector2(0.0, 510.0), "box": Rect2(0.0, 0.0, 640.0, 170.0), "dots": 1.0, "page": "sealed"})
	out.append({"name": "quar_base", "make": "quar_base", "args": [-400.0, 800.0, FLOOR_Y], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(0.0, -8.0, 320.0, 68.0), "dots": 1.0, "page": "sealed"})
	out.append({"name": "pit_lamp", "make": "pit_lamp", "args": [0.0, FLOOR_Y], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-8.0, -49.0, 16.0, 51.0), "dots": 3.0, "page": "sealed", "peak": 2.4})
	# 위험 장치
	out.append({"name": "outlet", "make": "outlet", "args": [0.0, FLOOR_Y], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-34.0, -96.0, 68.0, 100.0), "dots": 2.0, "page": "hazard", "floor": true})
	out.append({"name": "outlet_flap", "make": "outlet_flap", "args": [0.0, 535.0], "at": Vector2(0.0, 535.0), "box": Rect2(-5.0, -6.0, 16.0, 48.0), "dots": 2.0, "page": "hazard"})
	out.append({"name": "outlet_lamps", "make": "outlet_lamps", "args": [0.0, 554.0], "at": Vector2(0.0, 554.0), "box": Rect2(-5.0, -18.0, 10.0, 36.0), "dots": 2.0, "page": "hazard", "peak": 2.0})
	out.append({"name": "vent", "make": "vent", "args": [0.0, FLOOR_Y], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-46.0, -19.0, 92.0, 22.0), "dots": 2.0, "page": "hazard", "floor": true})
	out.append({"name": "vent_lamps", "make": "vent_lamps", "args": [0.0, FLOOR_Y], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-34.0, -9.0, 68.0, 9.0), "dots": 2.0, "page": "hazard", "peak": 2.0})
	out.append({"name": "drip", "make": "drip_pipe", "args": [0.0, 210.0, 150.0], "at": Vector2(0.0, 210.0), "box": Rect2(-13.0, -30.0, 26.0, 37.0), "dots": 2.0, "page": "hazard"})
	out.append({"name": "signal", "make": "track_signal", "args": [0.0, 420.0, 74.0], "at": Vector2(0.0, 420.0), "box": Rect2(-20.0, -358.0, 40.0, 121.0), "dots": 2.0, "page": "hazard"})
	out.append({"name": "arc_post", "make": "arc_post", "args": [0.0, FLOOR_Y, 1.0], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-20.0, -37.0, 34.0, 40.0), "dots": 2.0, "page": "hazard", "floor": true})
	out.append({"name": "arc_cable", "make": "arc_cable", "args": [-64.0, 128.0, FLOOR_Y], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(0.0, -8.0, 64.0, 11.0), "dots": 2.0, "page": "hazard", "floor": true})
	out.append({"name": "arc_clamp", "make": "arc_clamp", "args": [0.0, FLOOR_Y], "at": Vector2(0.0, FLOOR_Y), "box": Rect2(-8.0, -11.0, 16.0, 13.0), "dots": 2.0, "page": "hazard"})
	# 보스는 두 배로 지어 찍고 게임이 반으로 줄여 그린다. 벗겨진 칠과 녹의 결이 반으로 잘아져 그만큼 큰 기계로 보인다
	for e in [["hulk_body0", "body", 0, Rect2(-68.0, -124.0, 176.0, 168.0)], ["hulk_body1", "body", 1, Rect2(-68.0, -124.0, 176.0, 168.0)], ["hulk_body2", "body", 2, Rect2(-68.0, -124.0, 176.0, 172.0)],
			["hulk_skirt", "skirt", 0, Rect2(-38.0, -6.0, 76.0, 62.0)], ["hulk_head0", "head", 0, Rect2(-62.0, -36.0, 78.0, 70.0)], ["hulk_head1", "head", 1, Rect2(-62.0, -42.0, 78.0, 100.0)],
			["hulk_shoulder", "shoulder", 0, Rect2(-74.0, -52.0, 124.0, 80.0)], ["hulk_shoulder_b", "shoulder_b", 0, Rect2(-74.0, -52.0, 124.0, 80.0)], ["hulk_stump", "stump", 0, Rect2(-46.0, -48.0, 92.0, 80.0)],
			["hulk_upper", "upper", 0, Rect2(-26.0, -23.0, 52.0, 112.0)], ["hulk_barrel", "barrel", 0, Rect2(-42.0, -37.0, 80.0, 98.0)], ["hulk_piston", "piston", 0, Rect2(-28.0, -4.0, 56.0, 70.0)],
			["hulk_hammer", "hammer", 0, Rect2(-52.0, -26.0, 104.0, 62.0)]]:
		var area: Rect2 = e[3]
		out.append({"name": e[0], "make": "hulk", "args": [e[1], e[2], Vector3(0.0, 420.0, 0.0)], "at": Vector2(0.0, 420.0), "box": Rect2(area.position * 2.0, area.size * 2.0), "dots": 1.2, "page": "sentinel",
			"own": str(e[1]) in ["body", "head", "skirt", "stump"], "peak": 7.0 if str(e[1]) == "head" else 3.4, "reach": 70.0})
	# 몸을 돌리는 0.3초 동안 스쳐 지나가는 각도. 오른쪽을 보는 절반은 뒤집어 쓴다(HulkRig.TURNS). 잠깐 보이므로 절반 남짓한 크기로 굽는다.
	# 칸마다 [이름, 조각, 부서진 정도, 앞뒤로 뻗은 자리(x), 옆으로 뻗은 반너비, 위, 아래]. 돌린 각도마다 너비를 셈한다
	for deg in [35.0, 54.0, 72.0, 90.0]:
		var c: float = cos(deg_to_rad(deg))
		var s: float = sin(deg_to_rad(deg))
		for e in [["body0", "body", 0, -60.0, 84.0, 54.0, -124.0, 44.0], ["body1", "body", 1, -60.0, 84.0, 60.0, -124.0, 44.0], ["body2", "body", 2, -60.0, 84.0, 58.0, -124.0, 48.0],
				["head0", "head", 0, -58.0, 14.0, 28.0, -36.0, 34.0], ["head1", "head", 1, -58.0, 14.0, 28.0, -42.0, 58.0], ["shoulder", "shoulder", 0, -56.0, 46.0, 32.0, -54.0, 30.0],
				["stump", "stump", 0, -36.0, 42.0, 30.0, -50.0, 34.0], ["upper", "upper", 0, -22.0, 22.0, 22.0, -23.0, 89.0], ["barrel", "barrel", 0, -36.0, 36.0, 27.0, -37.0, 61.0],
				["piston", "piston", 0, -24.0, 24.0, 15.0, -6.0, 66.0], ["hammer", "hammer", 0, -41.0, 41.0, 36.0, -26.0, 36.0]]:
			var x0: float = c * float(e[3]) - s * float(e[5]) - 5.0
			var x1: float = c * float(e[4]) + s * float(e[5]) + 5.0
			out.append({"name": "hulk_%s_t%d" % [e[0], int(deg)], "make": "hulk", "args": [e[1], e[2], Vector3(0.0, 420.0, 0.0), deg], "at": Vector2(0.0, 420.0),
				"box": Rect2(x0 * 2.0, float(e[6]) * 2.0, (x1 - x0) * 2.0, (float(e[7]) - float(e[6])) * 2.0), "dots": 0.66, "page": "sentinel",
				"own": str(e[1]) in ["body", "head", "stump"], "peak": 7.0 if str(e[1]) == "head" else 3.4, "reach": 70.0})
	out.append_array(Spikes.rows())
	out.append_array(Zone.rows())
	out.append_array(Link.rows())
	out.append_array(Barrier.rows())
	out.append_array(Crane.rows())
	out.append_array(Ring.rows())
	out.append_array(Weight.rows())
	out.append_array(Fall.rows())
	out.append_array(Slump.rows())
	out.append_array(Jam.rows())
	return out
