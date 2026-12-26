class_name CraneArm
extends Node2D

# 최종 보스가 빼앗아 쓰는 천장의 정비 팔 하나. FinalHand 의 자리와 깊이와 하는 일을 읽어 그리기만 한다. 판정은 건드리지 않는다.
#
# 레일을 타는 대차에 네모난 기둥 셋이 겹겹이 매달려 있고, 그 끝에서 어깨, 팔꿈치, 손목, 집게로 이어진다.
# FinalHand 가 집게와 대차의 자리를 정한다. 기둥은 손목이 닿을 만큼 늘었다 줄고, 팔꿈치는 두 마디의 길이로 셈한다. 어깨는 언제나 기둥의 끝에 있다.
#
# 자리는 모두 방의 px 이고 z 는 깊이다(요원의 줄이 0, 뒤로 갈수록 작다). 토막은 저마다 두께가 있는 메시 하나이고,
# 매 프레임 셰이더에 자리와 돌아간 정도만 넘긴다(device_baked.gdshader 의 pose). 그림은 tools/bake/Crane.gd 가 굽는다.
# 레일이 하나라 왼팔의 대차는 레일의 앞쪽 날개에, 오른팔의 대차는 뒤쪽 날개에 매달았다. 그래서 두 팔이 서로 지나칠 수 있다.
# 오른팔은 언제나 왼팔보다 뒤에 있고 더 어둡다. 물러난 팔은 기둥과 발판의 뒤로 다닌다(FinalHand 의 LANE).

const PAGE: String = "crane"
const UPPER: float = 128.0                  # 어깨에서 팔꿈치까지
const FORE: float = 150.0                   # 팔꿈치에서 손목까지
const WRIST: float = -84.0                  # 집게의 밑면에서 손목의 축까지
const FAR: float = 272.0                    # 팔을 거의 다 편 길이와, 다 접은 길이
const NIGH: float = 27.0
const GIRDER := Vector2(43.0, -150.0)       # 레일의 가운데. 높이와 깊이
const OFF: float = 38.0                     # 레일의 가운데에서 기둥까지의 깊이
const TUBES: Array[Vector3] = [Vector3(54.0, 132.0, 50.0), Vector3(43.0, 118.0, 40.0), Vector3(33.0, 118.0, 31.0)]
const COLLAR: float = 90.0                  # 가장 바깥 기둥의 아래 끝
const RAIL: float = 62.0                    # 기둥이 대차에 매달린 높이
const REAR: Array[int] = [-17, -20]         # 물러난 팔의 층. 왼팔은 레일(-19)의 앞, 오른팔은 레일의 뒤다
const LIMB: Array[int] = [-13, -14]         # 집게가 요원의 줄로 나왔을 때 팔뚝의 층. 기둥(-15)의 앞이고 열차와 추와 발판(-12~-4)의 뒤다
const SHADE: float = 0.5                    # 뒤쪽 레일의 깊이에 있는 것의 밝기
const HUSH: float = 0.72                    # 요원의 몸 바로 뒤를 지나는 자리가 가라앉는 정도. 흰 옷을 입은 요원이 녹회색 팔에 묻히지 않게 한다
const HANG: float = 47.0                    # 가장 안쪽 기둥의 끝에서 어깨의 축까지
const HIGH: float = 131.0                   # 어깨가 가장 높이 올라간 자리와 가장 낮게 내려온 자리
const DEEP: float = 321.0
const BESIDE: float = 46.0                  # 대차가 집게에서 바깥으로 비켜선 거리
const HINGE := Vector2(41.0, -46.0)         # 옆 갈고리의 축
const LIMP: float = 160.0                   # 부러진 팔의 집게가 제자리에서 아래로 늘어지는 거리
const VIOLET := Vector3(0.62, 0.30, 1.0)
const HOT := Color(1.0, 0.50, 0.16)         # 닿으면 다치는 것의 색. 치기 전에 집게의 등과 떨어질 자리의 빛이 이 색으로 짙어지고, 바닥을 짚으면 꺼진다
const HOT_LAMP := Vector3(1.0, 0.20, 0.03)  # 같은 색을 셰이더에 넘기는 값(선형)

# 하는 일마다 집게의 자세. 두 갈고리를 벌린 각도(왼쪽, 오른쪽), 앞 갈고리를 든 각도, 집게의 기울기(바깥이 양수). 도이다
const GRIP: Dictionary = {
	"HOVER": [17.0, 17.0, 26.0, 0.0], "TUG": [3.0, 3.0, -7.0, 0.0], "HOLD": [3.0, 3.0, -7.0, 0.0], "CHASE": [26.0, 26.0, 40.0, 0.0],
	"LOCK": [0.0, 0.0, 0.0, 0.0], "PLANT": [0.0, 0.0, 0.0, 0.0], "LIFT": [9.0, 9.0, 12.0, 0.0], "WIND": [6.0, 6.0, 30.0, 0.0], "SWEEP": [6.0, 6.0, 18.0, 0.0],
	"SPAN": [2.0, 2.0, -7.0, 0.0], "REACH": [46.0, 46.0, 62.0, 0.0], "GRIP": [7.0, 7.0, 4.0, 0.0], "STRUCK": [40.0, 40.0, 70.0, 26.0],
	"BROKEN": [24.0, 9.0, 34.0, 24.0], "MEND": [30.0, 30.0, 44.0, 0.0], "AWAY": [10.0, 10.0, 10.0, 8.0], "OPEN": [48.0, 48.0, 66.0, 20.0],
	"COVER": [30.0, 12.0, 8.0, -14.0], "DROP": [30.0, 30.0, 50.0, 16.0], "FLEE": [34.0, 34.0, 52.0, -12.0], "FLING": [3.0, 3.0, -7.0, 0.0],
}
# 단단한 몸이 요원의 줄에 나와 있는 일. 이때 그림의 겉면은 맞는 네모와 같아야 하므로 기울거나 출렁이지 않는다
const FIRM: Array[String] = ["LOCK", "PLANT", "SWEEP", "SPAN", "GRIP"]

static var _forms: Dictionary = {}

var hand: FinalHand = null
var way: float = -1.0
var parts: Dictionary = {}                  # 이름 -> Part
var cart := Vector2.ZERO                    # 지금 그린 대차의 x 와 빠르기. FinalHand 가 정한 것을 두 걸음 사이에서 잇는다
var drop := Vector2.ZERO                    # 어깨의 높이와 빠르기
var swing := Vector2.ZERO                   # 기둥이 흔들리는 각과 빠르기
var side := Vector2.ZERO                    # 팔꿈치가 향하는 쪽(-1 왼쪽, 1 오른쪽)과 빠르기
var claws: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var thumb := Vector2.ZERO
var tilt := Vector2.ZERO
var sag := Vector2.ZERO                     # 부러져 늘어진 정도(0~1)와 빠르기
var power: float = 1.0                      # 이음매로 새는 빛의 세기
var heat: float = 0.0                       # 등이 주황으로 달아오른 정도(0~1)
var elbow := Vector3.ZERO
var shoulder := Vector3.ZERO
var wrist := Vector3.ZERO
var _was: Array = [Vector2.ZERO, 0.0, 0.0]  # 지난 물리 걸음에서 집게가 있던 자리와 깊이, 대차의 자리
var _now: Array = [Vector2.ZERO, 0.0, 0.0]
var _act: int = -1
var _t: float = 0.0
var _seen_at := Vector2.ZERO                # 지난 프레임에 그린 자리
var _going := Vector2.ZERO                  # 집게가 움직이는 빠르기
var _spit: float = 0.0                      # 다음 불꽃까지 남은 시간
var _foe := Vector2(-9999.0, 0.0)           # 요원의 몸 가운데
var _at := Vector3.ZERO                     # 이번 프레임에 그린 집게의 자리와 깊이
var _lamp: Node2D = null                    # 집게의 등이 번지는 빛
var _cast: Node2D = null                    # 떨어질 자리와 쓸고 지나갈 바닥에 비친 빛
var _dice := RandomNumberGenerator.new()

# 단단한 토막 하나
class Part:
	extends RefCounted
	var node: MeshInstance2D = null
	var mat: ShaderMaterial = null
	var at := Vector3.ZERO
	var turn := Basis.IDENTITY

	func put(to: Vector3, how: Basis) -> void:
		at = to
		turn = how
		node.position = Vector2(to.x, to.y)
		var q: Quaternion = how.get_rotation_quaternion()
		if q.w < 0.0:
			q = -q
		mat.set_shader_parameter("pose", Vector4(q.x, q.y, q.z, to.z))

static func able() -> bool:
	return BakedDevice.here(PAGE)

static func of(h: FinalHand) -> CraneArm:
	var a := CraneArm.new()
	a.hand = h
	a.way = float(h.way)
	a.name = "ArmL" if h.way < 0 else "ArmR"
	a.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	a.process_physics_priority = 10
	a._dice.seed = 77 + h.way
	a._build()
	return a

# ── 짓기 ──────────────────────────────────────────────────

func _build() -> void:
	var mast: int = -18 if way < 0.0 else REAR[1]
	if way < 0.0:
		_add("rail", -19, _rail)
	_add("cart", mast, _cart)
	for i in [2, 1, 0]:
		_add("tube%d" % i, mast, _tube.bind(i))
	var rear: int = REAR[0 if way < 0.0 else 1]
	_add("upper", rear, _limb.bind("arm_upper", 20.0))
	_add("yoke", rear, _cheek.bind("arm_yoke", 26.6))
	_add("palm", rear, _box.bind(["left", "right", "top", "bottom"]))
	_add("claw0", rear, _claw.bind("arm_claw_l", -1.0))
	_add("claw1", rear, _claw.bind("arm_claw_r", 1.0))
	_add("face", rear, _box.bind(["front"]))
	_add("neck", rear, _neck)
	_add("fore", rear, _limb.bind("arm_fore", 18.0))
	_add("fork", rear, _cheek.bind("arm_fork", 26.6))
	_add("thumb", rear, _thumb)
	_cast = Fx.canvas(self, _paint_cast, 0)
	_lamp = Fx.canvas(self, _paint_lamp, 1)

func _add(id: String, z: int, make: Callable) -> void:
	if not _forms.has(id):
		var b := BakedDevice.new()
		make.call(b)
		_forms[id] = b.mesh()
	var p := Part.new()
	p.node = BakedDevice.show(_forms[id], PAGE)
	p.mat = p.node.material.duplicate() as ShaderMaterial
	p.node.material = p.mat
	p.node.z_index = z
	p.node.name = id.capitalize()
	p.mat.set_shader_parameter("back_light", Vector3(0.62, 0.74, 0.95) * 0.7)
	p.mat.set_shader_parameter("glare", 0.3)
	add_child(p.node)
	RenderingServer.canvas_item_set_custom_rect(p.node.get_canvas_item(), true, Rect2(-1500.0, -600.0, 3000.0, 1200.0) if id == "rail" else Rect2(-260.0, -260.0, 520.0, 520.0))
	parts[id] = p

# 앞면의 윤곽을 뒤로 늘인 옆면. 되풀이되는 띠를 두른다. front 는 앞면의 깊이, deep 은 두께다
static func _walls(b: BakedDevice, id: String, front: float, deep: float, skin: String, shift: Vector2 = Vector2.ZERO) -> void:
	var row: Array = CraneShapes.LINES[id]
	var e: Array = BakedDevices.PARTS[skin]
	var long: float = float(e[3]) / float(e[7])
	var half: float = float(e[4]) / float(e[7]) * 0.5 - BakedDevice.RIM
	var n: int = row.size() / 2
	var run: float = 0.0
	for i in n:
		var p := Vector2(float(row[i * 2]), float(row[i * 2 + 1])) + shift
		var q := Vector2(float(row[(i * 2 + 2) % row.size()]), float(row[(i * 2 + 3) % row.size()])) + shift
		var span: float = p.distance_to(q)
		var d: Vector2 = (q - p) / span
		var done: float = 0.0
		while done < span - 0.05:
			var u: float = fposmod(run, long)
			var step: float = minf(span - done, long - u)
			if step < 0.05:
				run += 0.05
				continue
			# 그림의 오른쪽은 윤곽을 거슬러 가는 쪽이고 아래는 뒤쪽이다. 그래야 면의 앞이 바깥을 본다
			var at: Vector2 = p + d * (done + step + u)
			b.plane(skin, Transform3D(Basis(Vector3(-d.x, -d.y, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(d.y, -d.x, 0.0)), Vector3(at.x, at.y, front - deep * 0.5)),
				{"crop": Rect2(u, -half, step, half * 2.0 + BakedDevice.RIM), "grow": Vector2(1.0, deep * 0.5 / half)})
			done += step
			run += step

# 펼쳐 찍은 옆면 한 장(id 에 _skin 을 붙인 조각)을 윤곽을 따라 두른다. s 가 -1 이면 좌우를 뒤집은 윤곽이다.
# 오른쪽을 돌 때는 그림의 아래가, 왼쪽을 돌 때는 그림의 위가 앞 모서리다. 앞면의 케이블은 왼쪽에서 오른쪽으로 내려가며 몸을 감으므로 이렇게 뒤집어야 양쪽에서 다 이어진다
static func _around(b: BakedDevice, id: String, front: float, s: float, shift: Vector2 = Vector2.ZERO) -> void:
	var row: Array = CraneShapes.SIDES[id]
	var skin: String = id.trim_suffix("_r") + "_skin"
	var e: Array = BakedDevices.PARTS[skin]
	var half: float = float(e[4]) / float(e[7]) * 0.5 - BakedDevice.RIM
	for i in range(0, row.size() - 3, 3):
		var p := Vector2(float(row[i]) * s, float(row[i + 1])) + shift
		var q := Vector2(float(row[i + 3]) * s, float(row[i + 4])) + shift
		var span: float = p.distance_to(q)
		var wide: float = maxf(float(row[i + 5]) - float(row[i + 2]), 0.25)
		var d: Vector2 = (q - p) / span
		var out := Vector3(d.y, -d.x, 0.0) * s
		b.plane(skin, Transform3D(Basis(Vector3(d.x, d.y, 0.0), Vector3(0.0, 0.0, s), out), Vector3(p.x, p.y, 0.0) - Vector3(d.x, d.y, 0.0) * (float(row[i + 2]) * span / wide)),
			{"crop": Rect2(float(row[i + 2]), -half - (BakedDevice.RIM if s > 0.0 else 0.0), wide, half * 2.0 + BakedDevice.RIM), "grow": Vector2(span / wide, front / half)})

static func _flat(b: BakedDevice, id: String, at: Vector3, o: Dictionary = {}) -> void:
	b.plane(id, Transform3D(Basis.IDENTITY, at), o)

static func _limb(b: BakedDevice, id: String, half: float) -> void:
	for s: float in [-1.0, 1.0]:
		_around(b, id, half, s)
	_flat(b, id, Vector3(0.0, 0.0, half))

static func _cheek(b: BakedDevice, id: String, front: float) -> void:
	_walls(b, id, front, 6.6, "arm_wall_dark")
	_flat(b, id, Vector3(0.0, 0.0, front))

static func _neck(b: BakedDevice) -> void:
	_walls(b, "arm_neck", 11.0, 22.0, "arm_wall_dark")
	_flat(b, "arm_neck", Vector3(0.0, 0.0, 11.0))

static func _claw(b: BakedDevice, id: String, s: float) -> void:
	var off := Vector2(-HINGE.x * s, -HINGE.y)
	_around(b, "arm_claw_r", 18.0, s, off)
	_flat(b, id, Vector3(off.x, off.y, 18.0))

static func _thumb(b: BakedDevice) -> void:
	b.plane("arm_thumb_back", Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0)), Vector3(0.0, 0.0, -6.6)))
	_walls(b, "arm_thumb", 6.6, 13.2, "arm_wall_dark")
	_flat(b, "arm_thumb", Vector3(0.0, 0.0, 6.6))

static func _box(b: BakedDevice, sides: Array) -> void:
	var ids: Dictionary = {}
	for s: String in sides:
		ids[s] = "arm_palm_" + ("base" if s == "bottom" else s)
	b.block(ids, Transform3D(Basis.IDENTITY, Vector3(0.0, -50.5, -24.0)), Vector3(110.0, 27.0, 52.0))

static func _tube(b: BakedDevice, i: int) -> void:
	var s: Vector3 = TUBES[i]
	var id: String = "arm_tube_%d" % i
	b.plane(id + "_side", Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0)), Vector3(-s.x * 0.5, 0.0, 0.0)), {"cut": Vector2i(2, 4)})
	b.plane(id + "_side", Transform3D(Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0)), Vector3(s.x * 0.5, 0.0, 0.0)), {"cut": Vector2i(2, 4)})
	_flat(b, id, Vector3(0.0, 0.0, s.z * 0.5))

static func _cart(b: BakedDevice) -> void:
	b.plane("arm_cart_base", Transform3D(Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0)), Vector3(0.0, 28.0, 0.0)))
	_walls(b, "arm_cart", 20.0, 36.0, "arm_wall_dark")
	_flat(b, "arm_cart", Vector3(0.0, 0.0, 20.0))

# 레일은 화면의 양쪽 밖까지 뻗는다. 원점은 레일의 가운데다
static func _rail(b: BakedDevice) -> void:
	for x: float in [96.0, 330.0, 548.0, 732.0, 950.0, 1184.0]:
		_flat(b, "arm_hang", Vector3(x, -13.0, 0.0))
	for i in range(-1, 11):
		var x: float = 128.0 * float(i)
		b.plane("arm_rail_base", Transform3D(Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0)), Vector3(x, 13.0, 0.0)))
		_flat(b, "arm_rail", Vector3(x, 0.0, 13.0))

# ── 움직임 ────────────────────────────────────────────────

func _ready() -> void:
	_was = [hand.global_position, hand.back, hand.cart.x]
	_now = _was.duplicate()
	_seen_at = hand.global_position
	side.x = hand.bend
	cart.x = hand.cart.x
	drop.x = _drop_to(hand.global_position)
	if parts.has("rail"):
		(parts["rail"] as Part).put(Vector3(0.0, GIRDER.x, GIRDER.y), Basis.IDENTITY)
		(parts["rail"] as Part).mat.set_shader_parameter("live", Vector3.ZERO)
	_process(0.0)                           # 화면이 바뀐 첫 장면은 _process 보다 먼저 그려진다

func _physics_process(_delta: float) -> void:
	_was = _now
	_now = [hand.global_position, hand.back, hand.cart.x]
	if (_now[0] as Vector2).distance_to(_was[0] as Vector2) > 90.0:      # 한 걸음에 이보다 멀리 가면 자리를 옮겨 놓은 것이다
		_was = _now

# 지금 그려진 집게의 자리와 깊이. 케이블을 집게에 매는 쪽이 읽는다
func grip() -> Vector3:
	var u: float = Engine.get_physics_interpolation_fraction()
	var at: Vector2 = (_was[0] as Vector2).lerp(_now[0], u)
	return Vector3(at.x, at.y, -lerpf(float(_was[1]), float(_now[1]), u))

func _name() -> String:
	if hand.act == FinalHand.Act.FLEE and hand.work != null and hand.work.kept:      # 요원이 끊은 포탑의 케이블은 놓지 않은 채 달아난다
		return "FLING"
	return FinalHand.Act.keys()[hand.act]

func _drop_to(at: Vector2) -> float:
	if hand.act in [FinalHand.Act.STRUCK, FinalHand.Act.BROKEN]:
		return HIGH + 8.0
	# 내려치기 전에 기둥을 먼저 내려 둔다. 치는 것은 접혀 있던 팔이 펴지는 힘이다. 뒤쪽 레일의 팔은 앞으로 나온 만큼 아래로 덜 닿는다
	if hand.act in [FinalHand.Act.CHASE, FinalHand.Act.LOCK, FinalHand.Act.PLANT]:
		var ahead: float = GIRDER.y - OFF * way + 28.0
		return clampf(hand.spot.y + WRIST - 0.9 * sqrt(FAR * FAR - ahead * ahead), HIGH, DEEP)
	if hand.act in [FinalHand.Act.SWEEP, FinalHand.Act.WIND]:
		return clampf(at.y + WRIST - 205.0, HIGH, DEEP)
	return clampf(at.y + WRIST - 118.0, HIGH, DEEP)

# 감쇠가 모자란 용수철. x 는 값, y 는 빠르기
static func _spring(s: Vector2, to: float, pace: float, damp: float, dt: float) -> Vector2:
	var left: float = dt
	while left > 0.0001:
		var h: float = minf(left, 0.008)
		s.y += ((to - s.x) * pace * pace - s.y * 2.0 * damp * pace) * h
		s.x += s.y * h
		left -= h
	return s

func _process(delta: float) -> void:
	if hand.act == FinalHand.Act.DROP:                      # 집게의 몸은 바닥에 닿으면 사라지지만, 팔은 무너진 채로 불이 꺼질 때까지 남는다
		visible = hand.stage.bare == null
		if visible:
			_collapse(minf(delta, 0.05))
		return
	visible = hand.visible
	_bones.clear()
	if not visible:
		return
	_t += delta
	var act: String = _name()
	if hand.act != _act:
		_act = hand.act
		if act == "PLANT":                                  # 바닥을 친 힘이 팔을 타고 올라온다
			drop.y -= 190.0
			swing.y += 0.5 * way
	var at: Vector3 = grip()
	# 부러진 팔은 늘어져 흔들린다. 이때 집게는 맞지도 막지도 않으므로 그림만 아래로 내린다
	sag = _spring(sag, 1.0, 5.2, 0.24, delta) if act == "BROKEN" else _spring(sag, 0.0, 9.0, 1.0, delta)
	at.y += LIMP * sag.x
	if sag.x > 0.001:                                       # 늘어진 집게도 팔의 길이보다 멀리 떨어지지 않는다
		var low: float = GIRDER.y - OFF * way - at.z + 28.0
		at.x = clampf(at.x, cart.x - 200.0, cart.x + 200.0)
		at.y = minf(at.y, DEEP - WRIST + sqrt(maxf(FinalHand.SPREAD * FinalHand.SPREAD - low * low - (at.x - cart.x) * (at.x - cart.x), 0.0)))
	var pos := Vector2(at.x, at.y)
	_going = _going.lerp((pos - _seen_at) / maxf(delta, 0.0001), 1.0 - exp(-14.0 * delta))
	_seen_at = pos
	_ride(pos, act, delta)
	_pinch(act, delta)
	_place(at, act)
	_at = at
	_glow(act, delta)
	_spit -= delta
	if _spit <= 0.0:
		_sparks(at, act)

func _ride(at: Vector2, act: String, dt: float) -> void:
	side = _spring(side, hand.bend, 9.0, 1.0, dt)
	var was: float = cart.y
	cart = Vector2(lerpf(float(_was[2]), float(_now[2]), Engine.get_physics_interpolation_fraction()), hand.cart.y)
	drop = _spring(drop, _drop_to(at), 11.0 if act in ["CHASE", "LOCK", "SWEEP", "WIND"] else 7.0, 0.62, dt)
	swing = _spring(swing, clampf(-(cart.y - was) / maxf(dt, 0.001) * 0.000012, -0.05, 0.05), 11.0, 0.22, dt)
	swing.x = clampf(swing.x, -0.06, 0.06)

func _pinch(act: String, dt: float) -> void:
	var p: Array = GRIP[act]
	var firm: bool = act in FIRM or act == "REACH"
	var pace: float = 34.0 if firm else 15.0
	var lean: float = deg_to_rad(float(p[3])) * way
	if not firm:
		lean += clampf(_going.x * 0.00055, -0.22, 0.22) + 0.025 * sin(_t * 1.7 + way)
	for i in 2:
		# 바깥쪽과 안쪽의 갈고리가 다르게 벌어지는 자세가 있다
		claws[i] = _spring(claws[i], deg_to_rad(float(p[i if way < 0.0 else 1 - i])), pace, 0.85 if firm else 0.5, dt)
	thumb = _spring(thumb, deg_to_rad(float(p[2])), pace, 0.85 if firm else 0.5, dt)
	tilt = _spring(tilt, lean, 30.0 if firm else 9.0, 1.0 if firm else 0.42, dt)

# 토막을 제자리에 놓는다. at 은 집게의 밑면 가운데와 깊이다
func _place(at: Vector3, act: String) -> void:
	var lean := Basis(Vector3(0.0, 0.0, 1.0), tilt.x)
	wrist = at + Vector3(0.0, WRIST, -28.0)
	# 기둥은 대차에서 매달려 조금 흔들린다
	var top := Vector3(cart.x, RAIL, GIRDER.y - OFF * way)
	var hang := Basis(Vector3(0.0, 0.0, 1.0), -swing.x)
	var down: Vector3 = hang * Vector3(0.0, 1.0, 0.0)
	# 어깨는 기둥의 끝에서 떨어지지 않는다. 손목이 멀면 닿을 만큼 기둥이 늘거나 준다. 대차가 너무 멀어지는 일은 FinalHand 가 막는다
	var foot: float = (wrist - top).dot(down)
	var off: float = (wrist - top - down * foot).length()
	var room: float = sqrt(maxf(FAR * FAR - off * off, 0.0))
	var long: float = clampf(clampf(drop.x - RAIL, foot - room, foot + room), HIGH - RAIL, DEEP - RAIL)
	var tight: float = sqrt(maxf(NIGH * NIGH - off * off, 0.0))      # 손목이 어깨에 이보다 더 붙으면 다 접은 것보다 더 접힌다
	if absf(long - foot) < tight:
		long = foot + tight * (1.0 if long >= foot or foot - tight < HIGH - RAIL else -1.0)
	if absf(long - (drop.x - RAIL)) > 0.01:
		drop = Vector2(long + RAIL, 0.0)
	shoulder = top + down * long
	_bend(act)
	_join(at, lean, top, hang, long, Vector3(cart.x, GIRDER.x + 13.0, GIRDER.y - 20.0 * way), Basis.IDENTITY)

# 이음매의 자리가 정해지면 토막을 그 사이에 얹는다. long 은 대차에서 어깨까지의 길이다
func _join(at: Vector3, lean: Basis, top: Vector3, hang: Basis, long: float, cart_at: Vector3, cart_turn: Basis) -> void:
	var up: Vector3 = (elbow - shoulder).normalized()
	var low: Vector3 = (wrist - elbow).normalized()
	# 마디의 앞면은 보는 쪽을 향한다. 옆면이 드러나면 배관도 관절도 보이지 않아 널빤지로 보인다
	var axis: Vector3 = _facing(up)
	_lay("cart", cart_at, cart_turn)
	var first: float = COLLAR - RAIL
	var reach: float = long - HANG - first
	_lay("tube0", top + hang * Vector3(0.0, first, 0.0), hang)
	_lay("tube1", top + hang * Vector3(0.0, first + 6.0 + (reach - 6.0) * 0.5, 0.0), hang)
	_lay("tube2", top + hang * Vector3(0.0, first + reach, 0.0), hang)
	var flat_axis := Vector3(axis.x, 0.0, axis.z).normalized() if absf(axis.y) < 0.99 else Vector3(0.0, 0.0, 1.0)
	_lay("yoke", shoulder, Basis(Vector3(0.0, 1.0, 0.0).cross(flat_axis), Vector3(0.0, 1.0, 0.0), flat_axis))
	var one := Basis(up.cross(axis), up, axis)
	_lay("upper", shoulder, one)
	_lay("fork", elbow, one)
	axis = _facing(low)
	_lay("fore", elbow, Basis(low.cross(axis), low, axis))
	for id: String in ["palm", "face"]:
		_lay(id, _held(Vector3.ZERO, at, lean), lean)
	_lay("neck", _held(Vector3(0.0, 0.0, -28.0), at, lean), lean)      # 손목의 축과 같은 깊이에 선다
	for c in 2:
		var s: float = float(c) * 2.0 - 1.0
		_lay("claw%d" % c, _held(Vector3(HINGE.x * s, HINGE.y, -25.0), at, lean), lean * Basis(Vector3(0.0, 0.0, 1.0), -claws[c].x * s))
	_lay("thumb", _held(Vector3(0.0, -42.0, 8.0), at, lean), lean * Basis(Vector3(1.0, 0.0, 0.0), thumb.x))
	# 집게만 요원의 줄로 나오고, 팔뚝은 발판의 뒤에서 넘어온다. 위팔과 기둥은 늘 뒤에 있다
	var near: bool = at.z > -FinalHand.SHELF
	var i: int = 0 if way < 0.0 else 1
	for id: String in ["palm", "claw0", "claw1", "face", "thumb"]:
		(parts[id] as Part).node.z_index = 1 if near else REAR[i]
	for id: String in ["neck", "fore", "fork"]:
		(parts[id] as Part).node.z_index = LIMB[i] if near else REAR[i]

# along 으로 뻗은 마디가 앞면을 보이려면 향해야 하는 쪽
static func _facing(along: Vector3) -> Vector3:
	var out: Vector3 = Vector3(0.0, 0.0, 1.0) - along * along.z
	return out.normalized() if out.length() > 0.05 else Vector3(0.0, 1.0, 0.0)

# ── 레일에서 떨어져 나감 ──────────────────────────────────

const FALL_T: float = 0.42                  # 집게가 바닥에 닿기까지. FinalHand._plunge 와 같다
const THICK: Array[float] = [27.0, 26.0, 24.0, 84.0]      # 이음매마다 바닥에서 떠 있는 높이

# 둘째 장의 끝에 팔이 통째로 떨어진다. 기둥의 꼭대기와 어깨와 팔꿈치와 손목을 길이가 정해진 막대로 이은 구슬처럼 셈하고,
# 토막은 그 사이에 얹는다. 집게가 먼저 닿고, 팔이 접히고, 기둥이 바깥쪽으로 쓰러진다
func _collapse(dt: float) -> void:
	var host: Node = hand.stage.host
	if _bones.is_empty():
		_bones = [Vector3(cart.x, RAIL, GIRDER.y - OFF * way), shoulder, elbow, wrist]
		_heavy = 2.0 * (FinalStage.FLOOR - grip().y) / (FALL_T * FALL_T)
		_last = _bones.duplicate()
		var push: Array[float] = [150.0, 40.0, 90.0, 0.0]
		_rods.clear()
		for i in 4:
			_last[i] -= Vector3(push[i] * way, 0.0, 0.0) / 240.0
			_hit[i] = false
			if i > 0:
				_rods.append(_bones[i].distance_to(_bones[i - 1]))
		Fx.spark_shower(host, _on_screen(_bones[0]), 1.6)
	var left: float = dt
	while left > 0.0001:
		var h: float = minf(left, 1.0 / 240.0)
		left -= h
		for i in 4:
			var v: Vector3 = (_bones[i] - _last[i]) * 0.999
			_last[i] = _bones[i]
			_bones[i] += v + Vector3(0.0, _heavy * h * h, 0.0)
		for turn in 6:
			for i in 3:
				var d: Vector3 = _bones[i + 1] - _bones[i]
				var fix: Vector3 = d * (0.5 * (1.0 - _rods[i] / maxf(d.length(), 0.01)))
				_bones[i] += fix
				_bones[i + 1] -= fix
			for i in 4:
				var low: float = FinalStage.FLOOR - (THICK[i] if i < 3 else lerpf(THICK[3], 52.0, minf(absf(tilt.x) / 1.3, 1.0)))
				if _bones[i].y > low:
					if not _hit[i]:                         # 처음 닿을 때 먼지와 불꽃이 난다
						_hit[i] = true
						Fx.land_dust(host, _on_screen(Vector3(_bones[i].x, FinalStage.FLOOR, _bones[i].z)), 1.2)
						if i != 1:
							Fx.spark_shower(host, _on_screen(_bones[i]), 1.2)
					_bones[i].y = low
					_last[i] = Vector3(lerpf(_last[i].x, _bones[i].x, 0.10), low + (low - _last[i].y) * 0.16, _bones[i].z)
	# 셈이 덜 풀려 조금 늘어난 마디는 그릴 때 제 길이로 되돌린다. 기둥만은 속으로 들어가고 나오므로 셈한 길이 그대로다
	shoulder = Vector3(_bones[1].x, _bones[1].y, _bones[0].z)
	elbow = shoulder + (_bones[2] - shoulder).normalized() * UPPER
	wrist = elbow + (_bones[3] - elbow).normalized() * FORE
	_t += dt
	_pinch("DROP", dt)
	if _hit[3]:                                             # 집게는 옆으로 눕는다
		tilt = _spring(tilt, 1.3 * way, 13.0, 0.4, dt)
	var lean := Basis(Vector3(0.0, 0.0, 1.0), tilt.x)
	var hang := Basis(Vector3(0.0, 0.0, 1.0), Vector2(_bones[1].x - _bones[0].x, _bones[1].y - _bones[0].y).angle() - PI * 0.5)
	_at = wrist - Vector3(0.0, WRIST, -28.0)
	_join(_at, lean, _bones[0], hang, shoulder.distance_to(_bones[0]), _bones[0] + hang * Vector3(0.0, GIRDER.x + 13.0 - RAIL, 0.0), hang)
	_glow("DROP", dt)

static func _on_screen(p: Vector3) -> Vector2:
	return Depth.seen(Vector2(p.x, p.y), -p.z, BigHood.EYE)

var _bones: Array[Vector3] = []             # 떨어지는 팔의 이음매. 기둥의 꼭대기, 어깨, 팔꿈치, 손목
var _last: Array[Vector3] = []
var _rods: Array[float] = []
var _hit: Array[bool] = [false, false, false, false]
var _heavy: float = 0.0

# 바닥을 긁고 지나가는 발톱과, 꺾인 팔꿈치에서 불꽃이 튄다
func _sparks(at: Vector3, act: String) -> void:
	var host: Node = hand.stage.host
	if act == "SWEEP":
		_spit = 0.05
		var foot := Vector2(at.x - 40.0 * float(hand.run) + _dice.randf_range(-12.0, 12.0), FinalStage.FLOOR - 2.0)
		Fx.impact(host, foot, Vector2(-1.0 * float(hand.run), -0.55).normalized(), Fx.Mat.WALL, Fx.SPARK_HOT, _dice.randf_range(0.8, 1.25))
	elif act in ["STRUCK", "BROKEN"]:
		var first: bool = act == "STRUCK" and hand.t < 0.1
		_spit = 0.16 if act == "STRUCK" else _dice.randf_range(0.5, 1.5)
		Fx.spark_shower(host, _on_screen(elbow), 1.3 if first else _dice.randf_range(0.5, 0.9))
		if first or _dice.randf() < 0.35:
			Fx.smoke_pop(host, _on_screen(elbow), 0.8 if first else 0.5)

# 집게에 달린 것의 자리. 기울 때는 손목을 축으로 돈다
func _held(from: Vector3, at: Vector3, lean: Basis) -> Vector3:
	var hub := Vector3(0.0, WRIST, 0.0)
	return at + hub + lean * (from - hub)

# 어깨와 손목 사이에서 팔꿈치의 자리를 셈한다. 팔꿈치는 바깥으로, 손목이 앞으로 나오면 함께 앞으로 나온다
func _bend(act: String) -> void:
	var d: Vector3 = wrist - shoulder
	var long: float = clampf(d.length(), absf(FORE - UPPER) + 2.0, UPPER + FORE - 0.5)
	var u: Vector3 = d.normalized()
	var ahead: float = clampf((wrist.z + 178.0) / 150.0, 0.0, 1.0)
	# 뒤에서 오갈 때는 어깨와 손목을 잇는 줄의 옆으로 굽는다. 집게가 대차에 끌려 뒤로 처질수록 팔꿈치가 들린다. 한 방향으로 못박으면 그 줄과 나란해지는 순간 팔이 끊어진다
	var pole: Vector3 = (Vector3(u.y, -u.x, 0.0) * side.x).lerp(Vector3(side.x, -0.32, 0.0), ahead)
	pole.z -= 0.7 * maxf(1.0 - absf(side.x), 0.0) + 0.4 * ahead      # 굽는 쪽을 바꿀 때는 뒤로 돌아 넘어간다. 집게가 요원의 줄로 나와도 팔꿈치는 발판의 뒤에 남는다
	if act in ["BROKEN", "STRUCK"]:
		pole = Vector3(side.x * 0.8, 0.7, 0.2)
	pole = pole - u * pole.dot(u)
	pole = pole.normalized() if pole.length() > 0.01 else u.cross(Vector3(0.0, 0.0, 1.0)).normalized()
	var c: float = clampf((UPPER * UPPER + long * long - FORE * FORE) / (2.0 * UPPER * long), -1.0, 1.0)
	elbow = shoulder + u * (UPPER * c) + pole * (UPPER * sqrt(1.0 - c * c))
	wrist = shoulder + u * long

func _lay(id: String, at: Vector3, turn: Basis) -> void:
	var p: Part = parts[id]
	p.put(at, turn)
	var far: float = clampf(-at.z / 190.0, 0.0, 1.0)
	var k: float = lerpf(1.0, SHADE, far)
	p.node.modulate = Color(k * lerpf(1.0, 0.94, far), k * lerpf(1.0, 0.98, far), k, 1.0)

func _glow(act: String, dt: float) -> void:
	var foe: Vector2 = hand.stage.feet() + Vector2(0.0, -28.0)
	_foe = foe if _foe.distance_to(foe) > 60.0 else _foe.lerp(foe, 1.0 - exp(-34.0 * dt))
	var to: float = 1.0 + 0.12 * sin(_t * 2.3 + way)
	match act:
		"TUG", "HOLD":
			to = 1.7
		"PLANT":                                            # 짚고 있는 집게는 아프지 않다. 등이 꺼진 동안에는 올라서도 된다
			to = 0.0
		"LIFT":
			to = 0.3
		"BROKEN", "STRUCK", "DROP":
			to = 0.0 if _dice.randf() > 0.06 else 1.2
		"MEND":
			to = 1.4 if _dice.randf() > 0.4 else 0.1
	power = lerpf(power, to, 1.0 - exp(-(40.0 if act in ["BROKEN", "MEND"] else 12.0) * dt))
	heat = move_toward(heat, hand.threat(), dt * 9.0)
	var lamp: Vector3 = (VIOLET * (1.5 * power)).lerp(HOT_LAMP * (1.6 + 3.0 * heat), smoothstep(0.0, 0.2, heat))
	for id: String in parts:
		if id == "rail":
			continue
		var m: ShaderMaterial = (parts[id] as Part).mat
		m.set_shader_parameter("live", lamp)
		m.set_shader_parameter("hush", Vector3(_foe.x, _foe.y, HUSH))
		m.set_shader_parameter("struck", hand.flinch * 0.6 if id in ["palm", "face", "claw0", "claw1", "thumb", "neck"] else 0.0)
	_lamp.z_index = (parts["face"] as Part).node.z_index
	_lamp.queue_redraw()
	_cast.queue_redraw()

# ── 맞을 자리를 비추는 빛 ─────────────────────────────────

# 등이 달아오르면 그 둘레로 빛이 번진다. 판에 찍힌 등은 작아서 멀리서는 색이 바뀐 것이 보이지 않는다
func _paint_lamp(ci: Node2D) -> void:
	if heat <= 0.01:
		return
	var lean := Basis(Vector3(0.0, 0.0, 1.0), tilt.x)
	var c := Color(HOT, heat)
	for s: float in [-1.0, 1.0]:
		Fx.shape(ci, FxRecipes.K_GLOW, _on_screen(_held(Vector3(HINGE.x * s, HINGE.y, 4.0), _at, lean)), Vector2(30.0, 30.0), Color(c, 0.9 * heat))
	Fx.shape(ci, FxRecipes.K_GLOW, _on_screen(_held(Vector3(0.0, -34.0, 14.0), _at, lean)), Vector2(24.0, 34.0), Color(c, 0.8 * heat))
	Fx.thread(ci, _on_screen(_held(Vector3(-52.0, -2.0, 10.0), _at, lean)), _on_screen(_held(Vector3(52.0, -2.0, 10.0), _at, lean)), 9.0, Color(c, 0.8 * heat), 1.4)

# 집게의 밑에서 나온 빛이 떨어질 자리에 집게의 너비만큼 고인다. 바닥을 쓸기 전에는 쓸고 갈 바닥을 따라 뻗어 나간다. 요원의 줄로 나온 만큼만 비춘다
func _paint_cast(ci: Node2D) -> void:
	var k: float = heat * clampf(1.0 + _at.z / 60.0, 0.0, 1.0)
	if k <= 0.01:
		return
	if hand.act in [FinalHand.Act.CHASE, FinalHand.Act.LOCK]:
		var half: float = FinalHand.WIDE * 0.5
		var x: float = hand.spot.x + (_at.x - hand.global_position.x if hand.act == FinalHand.Act.CHASE else 0.0)
		var y: float = hand.spot.y
		if y - _at.y > 4.0:
			_shine(ci, [Vector2(_at.x - half, _at.y), Vector2(_at.x - half + 14.0, _at.y), Vector2(_at.x + half - 14.0, _at.y), Vector2(_at.x + half, _at.y),
				Vector2(x - half - 4.0, y), Vector2(x - half + 8.0, y), Vector2(x + half - 8.0, y), Vector2(x + half + 4.0, y)], 0.30 * k, 0.16 * k)
		var rim := Vector2(x - half, x + half)
		for r: Rect2 in hand.stage.pads():                  # 발판의 끝을 벗어난 빛은 고일 데가 없다
			if absf(r.position.y - y) < 2.0 and r.end.x > rim.x and r.position.x < rim.y:
				rim = Vector2(maxf(rim.x, r.position.x), minf(rim.y, r.end.x))
		_puddle(ci, rim.x, rim.y, y, k, k)
		FxLight.hold(Vector2(x, y - 16.0), HOT, 1.5 * k, 230.0, 34.0)
	elif hand.act in [FinalHand.Act.WIND, FinalHand.Act.SWEEP]:
		var way_on: float = float(hand.run)
		var from: float = _at.x + 54.0 * way_on
		var end: float = 1250.0 if hand.run > 0 else 30.0
		var to: float = lerpf(from, end, 1.0 if hand.act == FinalHand.Act.SWEEP else smoothstep(0.0, 1.0, heat))
		if (to - from) * way_on > 12.0:
			_puddle(ci, minf(from, to), maxf(from, to), FinalStage.FLOOR, k * (1.0 if hand.run > 0 else 0.6), k * (0.6 if hand.run > 0 else 1.0))
			var mid: float = FinalStage.FLOOR - FinalHand.SWEEP_TALL * 0.5
			Fx.haze(ci, Vector2(from, mid), Vector2(lerpf(from, to, 0.6), mid), FinalHand.SWEEP_TALL * 0.5, Color(HOT, 0.26 * k), Color(HOT, 0.03 * k), 16.0)
		FxLight.hold(Vector2(from + 40.0 * way_on, FinalStage.FLOOR - 30.0), HOT, 1.5 * k, 300.0, 34.0)

# 위 네 점과 아래 네 점 사이를 채우는 빛. 양옆은 스러진다
static func _shine(ci: Node2D, p: Array, top: float, foot: float) -> void:
	var pts := PackedVector2Array(p)
	var cols := PackedColorArray()
	for i in 8:
		cols.append(Color(HOT, (top if i < 4 else foot) * (1.0 if i % 4 in [1, 2] else 0.0)))
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), PackedInt32Array([0, 1, 4, 1, 5, 4, 1, 2, 5, 2, 6, 5, 2, 3, 6, 3, 7, 6]), pts, cols)

# 윗면에 고인 빛. y 는 요원의 발이 놓이는 높이이고, 윗면은 앞뒤로 깊이가 있어 그 위아래로 조금 퍼진다
static func _puddle(ci: Node2D, x0: float, x1: float, y: float, left: float, right: float) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var deep: Array[float] = [-44.0, -16.0, 6.0, 21.0]
	var thick: Array[float] = [0.0, 0.7, 0.9, 0.25]
	for i in 4:
		for j in 4:
			var u: float = [0.0, 0.04, 0.96, 1.0][j]
			var x: float = lerpf(x0, x1, u)
			pts.append(_on_screen(Vector3(x, y, deep[i])))
			cols.append(Color(HOT, thick[i] * lerpf(left, right, u) * (0.0 if j == 0 or j == 3 else 0.75)))
			if i < 3 and j < 3:
				var n: int = i * 4 + j
				idx.append_array(PackedInt32Array([n, n + 1, n + 4, n + 1, n + 5, n + 4]))
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)
	Fx.thread(ci, Vector2(x0 + 3.0, y), Vector2(x1 - 3.0, y), 5.0, Color(HOT, 0.85 * maxf(left, right)), 1.2)
