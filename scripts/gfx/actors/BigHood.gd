class_name BigHood
extends Node2D

# 최종 보스가 첫째 장과 둘째 장에 뒤집어쓴 큰 두건. 지금의 VEIL 과 같은 꼴의 두건을 버려진 천으로 크게 부풀리고, 제어 케이블로 꿰매고 매단 것이다.
# FinalHead 의 자리와 깊이와 바라보는 점을 읽어 그리기만 한다. 판정은 건드리지 않는다.
#
#   첫째 장   천이 온전하고 왼쪽 눈 하나만 탄다. 오른쪽 눈은 꺼져 있다
#   둘째 장   정수리의 솔기가 터져 두 폭이 휘장처럼 벌어지고, 꺼져 있던 눈이 깜박이며 되살아난다(_tear)
#   셋째 장의 앞   두 폭이 흘러내린다(shed). 눈은 제자리에 남고, 그 둘레에 있던 작은 두건이 드러난다
#
# 고개를 돌리면 천과 속의 어둠과 눈이 한 물건으로 돈다. 그림은 tools/bake/shroud.py 가 굽고, 셰이더는 big_hood.gdshader 다.
# 자리는 모두 방의 px 이고 z 는 깊이다(요원의 줄이 0, 뒤로 갈수록 작다).

const SHEET: String = "actors/shroud"
const LOOK: Shader = preload("res://assets/shaders/big_hood.gdshader")
const EYE := Vector2(640.0, 170.0)          # 이 방을 보는 눈
const ROOF := Vector3(640.0, -46.0, -400.0) # 방의 케이블이 모두 모이는 천장의 한가운데
const TURN := Vector2(0.60, 0.20)           # 고개를 끝까지 돌리고 숙인 각(라디안)
const REST_Z: int = -21                     # 무대 뒤에 떠 있을 때의 층. 배선 고리(-24)의 앞이고 팔(-18)의 뒤다
const EYES: Array[Vector4] = [Vector4(-30.0, 4.0, 12.6, 20.5), Vector4(30.0, 4.0, 12.6, 20.5)]      # 눈의 자리와 반너비, 반높이. 지금의 VEIL(ui/VeilFace.gd)과 같은 비례다

# 폭의 번호. ShroudScene.gd 의 PIECES 와 PATCHES 와 같은 차례다. LACE 는 가슴 앞에서 두 폭을 얽은 케이블이다
enum { IN_L, IN_R, COWL, SIDE_R, SIDE_L, PATCH_L, PATCH_R, LACE }
const MANY: int = 8
const HOST: Array[int] = [IN_L, IN_R, COWL, SIDE_R, SIDE_L, SIDE_L, SIDE_R, LACE]      # 기운 조각은 바탕의 폭을 따라간다
# 폭이 매달린 자리. 여기를 축으로 벌어진다. 두 휘장은 정수리의 케이블에 매달려 있다
const PINS: Array[Vector3] = [Vector3(-44.0, -78.0, 30.0), Vector3(44.0, -78.0, 30.0), Vector3(0.0, 40.0, 66.0), Vector3(16.0, -112.0, 0.0), Vector3(-16.0, -112.0, 0.0), Vector3.ZERO, Vector3.ZERO, Vector3(-62.0, 78.0, 62.0)]
const REACH: Array[float] = [150.0, 150.0, 120.0, 340.0, 270.0, 1.0, 1.0, 130.0]      # 매달린 자리에서 가장 먼 데까지의 거리
# 솔기가 터진 뒤에 폭이 벌어져 있는 모습. [도는 각(도, 축마다), 벗어난 거리(px)]
const TORN: Dictionary = {
	IN_L: [Vector3(0.0, -6.0, 3.0), Vector3(-3.0, 2.0, 0.0)], IN_R: [Vector3(0.0, 5.0, -3.0), Vector3(3.0, 3.0, 0.0)], COWL: [Vector3(5.0, 0.0, 4.0), Vector3(3.0, 9.0, 2.0)],
	SIDE_L: [Vector3(3.0, -15.0, 6.0), Vector3(-7.0, 5.0, 2.0)], SIDE_R: [Vector3(4.0, 20.0, -9.0), Vector3(9.0, 11.0, 2.0)], LACE: [Vector3(0.0, 0.0, 66.0), Vector3(-6.0, 5.0, 4.0)],
}
# 천장으로 오르는 굵은 다발. [정수리에서 비켜난 x, z, 천장에서 비켜난 x, 반너비, 뻗어 나온 길이]
const TRESS: Array[Array] = [[-15.0, -18.0, -70.0, 14.0, 60.0], [14.0, -20.0, 78.0, 13.0, 64.0], [0.0, -4.0, 0.0, 30.0, 74.0]]
const CORD_WAY: Array[float] = [-34.0, 30.0, -86.0]      # 천을 뚫고 꽂힌 케이블이 천장에서 옆으로 비켜난 거리

const DEAD: float = 0.12                    # 꺼진 눈의 밝기
const BEHIND := Vector3(0.58, 0.62, 0.68)   # 무대 뒤에 떠 있을 때 천에 곱하는 색. 앞의 6할쯤으로 어둡고 살짝 차갑다. 앞으로 떨어지면 제 밝기로 돌아온다
const PALE := Vector3(640.0, 150.0, 118.0)  # 방의 그림에서 두건 뒤의 밝은 원판. 가운데와 반지름

# 폭 하나의 움직임
class Flap:
	extends RefCounted
	var turn := Vector3.ZERO
	var turn_v := Vector3.ZERO
	var at := Vector3.ZERO
	var at_v := Vector3.ZERO
	var to_turn := Vector3.ZERO
	var to_at := Vector3.ZERO
	var open: float = 0.0
	var gone: float = -1.0          # 떨어져 나간 뒤로 흐른 시간. 음수면 아직 매달려 있다

static var _mesh: ArrayMesh = null
static var _rope: ArrayMesh = null

var head: FinalHead = null
var body: MeshInstance2D = null
var tress: MeshInstance2D = null
var mat: ShaderMaterial = null
var flaps: Array[Flap] = []
var face := Vector2.ZERO                    # 고개를 돌린 각(라디안). 옆, 아래
var face_v := Vector2.ZERO
var gaze := Vector2.ZERO                    # 눈이 향한 쪽(-1~1). 고개보다 먼저 움직인다
var roll := Vector2.ZERO                    # 기운 각과 빠르기
var squash := Vector2.ZERO                  # 발판에 눌린 정도와 빠르기
var wake: float = 0.0                       # 오른쪽 눈이 되살아난 정도
var lids: float = 0.0                       # 두 눈을 감은 정도
var shedding: float = -1.0                  # 천이 흘러내리기 시작한 뒤로 흐른 시간
var clock: float = 0.0
var _was: Array = [Vector2.ZERO, 0.0]       # 지난 물리 걸음에서 머리가 있던 자리와 깊이
var _now: Array = [Vector2.ZERO, 0.0]
var _worn: int = 0
var _act: int = -1
var _wink: float = 2.0
var _pulse: float = -1.0
var _seen_at := Vector3.ZERO
var _moving := Vector2.ZERO
var _dice := RandomNumberGenerator.new()

static func able() -> bool:
	return RoomPages.now(SHEET) != null

static func of(h: FinalHead) -> BigHood:
	var b := BigHood.new()
	b.head = h
	b.name = "BigHood"
	b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	b.process_physics_priority = 10
	b._dice.seed = 41
	b._build()
	return b

# ── 짓기 ──────────────────────────────────────────────────

func _build() -> void:
	var page: RoomPages.Room = RoomPages.now(SHEET)
	if _mesh == null:
		_mesh = Pile.new(page.plan).done()
		_rope = Pile.new(page.plan).ropes()
	mat = ShaderMaterial.new()
	mat.shader = LOOK
	mat.set_shader_parameter("sheet", page.tex["a"])
	mat.set_shader_parameter("dim", Vector2(float(page.plan["dim"][0]), float(page.plan["dim"][1])))
	tress = _show(_rope, "Tress", REST_Z - 1)
	body = _show(_mesh, "Body", REST_Z)
	for i in MANY:
		flaps.append(Flap.new())
	var pins := PackedVector3Array()
	for i in MANY:
		pins.append(PINS[HOST[i]])
	mat.set_shader_parameter("pin", pins)
	mat.set_shader_parameter("pale", PALE)

func _show(mesh: ArrayMesh, title: String, z: int) -> MeshInstance2D:
	var m := MeshInstance2D.new()
	m.name = title
	m.mesh = mesh
	m.material = mat
	m.z_index = z
	add_child(m)
	RenderingServer.canvas_item_set_custom_rect(m.get_canvas_item(), true, Rect2(-420.0, -700.0, 840.0, 1400.0))
	return m

func _ready() -> void:
	_was = [head.global_position, head.back]
	_now = _was.duplicate()
	_worn = head.worn
	wake = float(_worn)
	if _worn > 0:
		_tear(true)
	face = _aim()

# ── 움직임 ────────────────────────────────────────────────

func _physics_process(_delta: float) -> void:
	_was = _now
	_now = [head.global_position, head.back]
	if (_now[0] as Vector2).distance_to(_was[0] as Vector2) > 120.0:
		_was = _now

func _seat() -> Vector3:
	var u: float = Engine.get_physics_interpolation_fraction()
	var at: Vector2 = (_was[0] as Vector2).lerp(_now[0], u)
	return Vector3(at.x, at.y, -lerpf(float(_was[1]), float(_now[1]), u))

# 고개를 돌려야 할 각. 바라보는 점은 FinalHead 가 정한다
func _aim() -> Vector2:
	var d: Vector2 = (head.look - head.global_position) / Vector2(420.0, 420.0)
	return Vector2(clampf(d.x, -1.0, 1.0) * TURN.x, clampf(d.y, -0.6, 1.0) * TURN.y)

static func _spring(s: Vector2, to: float, pace: float, damp: float, dt: float) -> Vector2:
	var left: float = dt
	while left > 0.0001:
		var h: float = minf(left, 0.008)
		s.y += ((to - s.x) * pace * pace - s.y * 2.0 * damp * pace) * h
		s.x += s.y * h
		left -= h
	return s

func _process(delta: float) -> void:
	visible = head.visible or shedding >= 0.0
	if not visible:
		return
	clock += delta
	if head.worn != _worn:
		_worn = head.worn
		if _worn > 0:
			_tear(false)
	if shedding >= 0.0:
		shedding += delta
	var at: Vector3 = _seat()
	if delta > 0.0:
		_moving = _moving.lerp(Vector2(at.x - _seen_at.x, at.y - _seen_at.y) / delta, 1.0 - exp(-12.0 * delta))
	_seen_at = at
	_turn_to(delta)
	_flap(delta)
	_wear(at, delta)

func _turn_to(dt: float) -> void:
	var act: int = head.act
	if act != _act:
		if act == FinalHead.Act.DOWN:                   # 무게가 발판에 실린다
			squash.y += 2.6
			_kick(0.9)
		elif act == FinalHead.Act.SHAKE:
			_kick(0.5)
		_act = act
	var want: Vector2 = _aim()
	if act == FinalHead.Act.DOWN or act == FinalHead.Act.FALL:
		want = Vector2(want.x * 0.45, 0.10)
	elif act == FinalHead.Act.SHAKE:
		want += Vector2(0.10 * sin(clock * 41.0), 0.06 * sin(clock * 53.0))
	var x: Vector2 = _spring(Vector2(face.x, face_v.x), want.x, 6.5, 0.85, dt)
	var y: Vector2 = _spring(Vector2(face.y, face_v.y), want.y, 6.5, 0.85, dt)
	face = Vector2(x.x, y.x)
	face_v = Vector2(x.y, y.y)
	gaze = gaze.lerp(Vector2(want.x / TURN.x, want.y / TURN.y), 1.0 - exp(-16.0 * dt))
	# 발판에 놓였을 때는 맞는 몸과 겉이 같아야 하므로 거의 기울지 않는다
	roll = _spring(roll, head.lean * (0.30 if act == FinalHead.Act.DOWN else 1.0), 9.0, 0.8, dt)
	squash = _spring(squash, 0.030 if act == FinalHead.Act.DOWN else 0.0, 17.0, 0.34, dt)

# 폭을 흔든다. much 가 1 이면 세게 떨어졌을 때다
func _kick(much: float) -> void:
	for i in MANY:
		var f: Flap = flaps[i]
		if f.gone < 0.0:
			f.turn_v += Vector3(_dice.randf_range(0.6, 1.4), _dice.randf_range(-0.6, 0.6), _dice.randf_range(-0.5, 0.5)) * much * (1.0 + 1.6 * float(_worn))

# 솔기가 터진다. at_once 면 이미 터져 있는 채로 시작한다
func _tear(at_once: bool) -> void:
	for i in MANY:
		var f: Flap = flaps[i]
		var e: Array = TORN[HOST[i]]
		var t: Vector3 = e[0]
		f.to_turn = Vector3(deg_to_rad(t.x), deg_to_rad(t.y), deg_to_rad(t.z))
		f.to_at = e[1]
		if at_once:
			f.turn = f.to_turn
			f.at = f.to_at
			f.open = 1.0
		else:
			f.turn_v += f.to_turn * 16.0

# 껴입은 천이 차례로 흘러내린다. 겉의 것부터 떨어지고, 눈은 제자리에 남는다
func shed() -> void:
	if shedding >= 0.0:
		return
	shedding = 0.0

const FALL_AT: Array[float] = [0.42, 0.48, 0.34, 0.20, 0.10, 0.0, 0.0, 0.0]      # 폭마다 떨어지기 시작하는 때
const PUSH: Array[Vector3] = [Vector3(-90.0, -20.0, 40.0), Vector3(90.0, -20.0, 40.0), Vector3(0.0, 20.0, 60.0), Vector3(190.0, -70.0, 30.0), Vector3(-190.0, -70.0, 30.0), Vector3.ZERO, Vector3.ZERO, Vector3(0.0, 0.0, 30.0)]
const SPIN: Array[Vector3] = [Vector3(0.9, -0.9, 0.6), Vector3(0.9, 0.9, -0.6), Vector3(1.2, 0.0, 0.2), Vector3(0.5, 1.1, -1.0), Vector3(0.5, -1.1, 1.0), Vector3.ZERO, Vector3.ZERO, Vector3(0.4, 0.0, 1.4)]

func _flap(dt: float) -> void:
	for i in MANY:
		var f: Flap = flaps[i]
		if HOST[i] != i:
			continue
		if shedding >= FALL_AT[i] and f.gone < 0.0:
			f.gone = 0.0
			f.at_v = PUSH[i]
			f.turn_v = SPIN[i]
		if f.gone >= 0.0:
			f.gone += dt
			f.at_v.y += 760.0 * dt
			f.at_v *= exp(-0.9 * dt)
			f.at += f.at_v * dt
			f.turn += f.turn_v * dt
			f.open = 1.0
			continue
		var wind := Vector3(clampf(-_moving.y * 0.00030, -0.20, 0.30), 0.0, clampf(_moving.x * 0.0006, -0.18, 0.18))      # 옮겨 갈 때 자락이 늦게 따라온다
		var idle: float = (0.010 + 0.022 * float(_worn)) * sin(clock * (1.1 + 0.13 * float(i)) + float(i) * 1.9)
		var to: Vector3 = f.to_turn + wind * (0.4 + 0.6 * float(_worn)) + Vector3(idle, idle * 0.6, 0.0)
		var left: float = dt
		while left > 0.0001:
			var h: float = minf(left, 0.008)
			f.turn_v += ((to - f.turn) * 90.0 - f.turn_v * 5.0) * h
			f.turn += f.turn_v * h
			f.at_v += ((f.to_at - f.at) * 120.0 - f.at_v * 9.0) * h
			f.at += f.at_v * h
			left -= h
		f.open = move_toward(f.open, float(_worn), dt * 4.0)

# ── 그리기 ────────────────────────────────────────────────

func _wear(at: Vector3, dt: float) -> void:
	var far: float = Depth.EYE_D - at.z
	position = Depth.seen(Vector2(at.x, at.y), -at.z, EYE)
	mat.set_shader_parameter("seat", Vector3(at.x - EYE.x, at.y - EYE.y, far))
	mat.set_shader_parameter("roof", ROOF - at)
	mat.set_shader_parameter("pose", Vector4(face.x, face.y, roll.x, 0.004 * sin(clock * 1.3)))
	# 둘째 장의 끝까지는 가운데 발판 위에 놓인다. 천이 흘러내릴 때는 바닥에 쌓인다
	var ground: float = FinalStage.FLOOR if shedding >= 0.0 else FinalDeck.AT.z
	var half: float = (FinalDeck.AT.y - FinalDeck.AT.x) * 0.5 - 2.0
	mat.set_shader_parameter("lying", Vector3(ground - at.y, clampf(squash.x, 0.0, 0.2), 1.0e6 if shedding >= 0.0 else half))
	body.z_index = 1 if head.act in [FinalHead.Act.DOWN, FinalHead.Act.FALL] or at.z > -40.0 else REST_Z
	var turns := PackedVector4Array()
	var slides := PackedVector4Array()
	for i in MANY:
		var f: Flap = flaps[HOST[i]]
		turns.append(Vector4(f.turn.x, f.turn.y, f.turn.z, 1.0 - smoothstep(1.6, 2.4, f.gone)))
		slides.append(Vector4(f.at.x, f.at.y, f.at.z, 2.0 if f.gone >= 0.0 else f.open))
	mat.set_shader_parameter("loose", turns)
	mat.set_shader_parameter("slid", slides)
	_light(at, dt)
	mat.set_shader_parameter("clock", clock)

func _light(at: Vector3, dt: float) -> void:
	var act: int = head.act
	# 이따금 눈을 깜박인다. 맞는 동안에는 찡그린다
	_wink -= dt
	if _wink < 0.0:
		_wink = _dice.randf_range(2.6, 5.5)
	var shut: float = 1.0 - absf(_wink - 0.09) / 0.09 if _wink < 0.18 else 0.0
	lids = lerpf(lids, 0.55 if act == FinalHead.Act.DOWN and head.flash > 0.1 else 0.0, 1.0 - exp(-18.0 * dt))
	if _worn > 0 and wake < 1.0:                        # 꺼져 있던 눈이 깜박이다가 켜진다
		wake = minf(wake + dt / 1.4, 1.0)
	var live: float = wake
	if wake > 0.0 and wake < 1.0:
		live = wake * (1.0 if sin(clock * 38.0 + 6.0 * sin(clock * 11.0)) > 0.4 - wake * 1.6 else 0.15)
	var burn: float = 1.0
	if act == FinalHead.Act.DOWN:                       # 떨어진 충격에 눈이 흐려졌다가 돌아온다
		burn = lerpf(0.35, 1.0, smoothstep(0.0, 1.2, head.t)) * (0.85 + 0.15 * sin(clock * 27.0))
	elif act == FinalHead.Act.SHAKE:
		burn = 0.7 + 0.5 * absf(sin(clock * 33.0))
	var up: float = (1.0 - clampf(maxf(shut, lids), 0.0, 1.0))
	var stray := Vector2(clampf(gaze.x - face.x / TURN.x, -1.0, 1.0) * 7.0 + gaze.x * 2.0, clampf(gaze.y - face.y / TURN.y, -1.0, 1.0) * 4.0)
	for i in 2:
		var e: Vector4 = EYES[i]
		var on: float = up if i == 0 else lerpf(1.0, up, live)
		mat.set_shader_parameter("at%d" % i, Vector4(e.x + stray.x, e.y + stray.y, e.z, e.w * on))
	mat.set_shader_parameter("lid0", Vector4(-0.25 + 0.62 * lids, 0.14 * lids, burn, 0.6))
	mat.set_shader_parameter("lid1", Vector4(-0.25 + 0.62 * lids * live, -0.14 * lids, lerpf(DEAD, burn, live), lerpf(-1.5, 0.6, live)))      # 꺼진 눈은 식은 등처럼 어둡게 남아 있다
	var far: float = smoothstep(0.0, 1.0, clampf(-at.z / FinalHead.DEEP, 0.0, 1.0))
	mat.set_shader_parameter("air", Vector3.ONE.lerp(BEHIND, far))
	mat.set_shader_parameter("rest", (1.0 - far) * smoothstep(90.0, 4.0, FinalDeck.AT.z - 96.0 - at.y) if shedding < 0.0 else 0.0)
	var room: float = 0.88
	var inner: float = 1.0 - smoothstep(0.25, 0.75, shedding)
	mat.set_shader_parameter("lit", Vector4(room, 1.25 * burn * up, 1.25 * live * burn * up, head.flash * 0.5))
	if _pulse >= 0.0:
		_pulse += dt / 0.8
		if _pulse > 1.3:
			_pulse = -1.0
	mat.set_shader_parameter("flow", Vector4(0.45 + 0.12 * sin(clock * 1.7), 1.15 - _pulse, 1.6 if _pulse >= 0.0 else 0.0, inner))

# 다발을 타고 빛이 한 번 내려온다. 장치를 부릴 때 부른다
func surge() -> void:
	_pulse = 0.0

# ── 메시 ──────────────────────────────────────────────────

# 구운 겉면의 점들을 풀어 메시 한 장으로 만든다. 꼭짓점의 뜻은 big_hood.gdshader 의 머리말에 있다
class Pile:
	extends OldVeil.Hood

	func done() -> ArrayMesh:
		_ground()
		var at_: Dictionary = {}
		var n: int = 0
		for g: Array in _suit["grids"]:
			at_[str(g[0])] = [n, int(g[1]), int(g[2])]
			n += int(g[1]) * int(g[2])
		var falls: int = n
		_hull()
		for i: int in [SIDE_R, SIDE_L]:                          # 안감
			var from: int = _v.size()
			_lay_out("p%d" % i, at_["p%d" % i], CLOTH, i)
			_flag(from, 1.0)
		_void(_p.size() - int(_suit["rim"]))
		_sight()
		for i: int in [IN_L, IN_R, COWL]:
			_lay_out("p%d" % i, at_["p%d" % i], CLOTH, i)
		_lay_out("tie", at_["tie"], BRIM, LACE)
		var lines: Array = _suit["wide"]
		for i in lines.size():
			var from: int = _v.size()
			_line("fall%d" % i, falls, lines[i], false)
			falls += (lines[i] as Array).size()
			_mark(from, YARN, SIDE_R)
		for i: int in [SIDE_R, PATCH_R, SIDE_L, PATCH_L]:
			if i in [SIDE_R, SIDE_L]:                            # 밑에 받친 천
				var from: int = _v.size()
				_lay_out("p%d" % i, at_["p%d" % i], CLOTH, i, -34.0)
				_flag(from, 2.0)
			_lay_out("p%d" % i, at_["p%d" % i], CLOTH, i)
		var plugs: Array = _suit["plug"]
		for i in plugs.size():
			var e: Array = plugs[i]
			_strand("cord", Vector3(float(e[0]), float(e[1]), float(e[2])), Vector3(float(e[3]), float(e[4]), float(e[5])), 7.0, 46.0, CORD_WAY[i], 3, SIDE_L if float(e[0]) < 0.0 else SIDE_R)
		return _bake()

	func _flag(from: int, what: float) -> void:
		for q in range(from, _v.size()):
			_c1[q * 4 + 2] = what

	# 구운 겉면 하나를 펼친 격자. 머리의 뒤쪽에서 앞쪽으로 그려서, 어느 쪽으로 돌려도 앞에 온 주름이 뒤의 주름을 덮는다.
	# behind 보다 뒤에 있는 칸은 그리지 않는다
	func _lay_out(what: String, seat: Array, kind: int, id: int, behind: float = -1000.0) -> void:
		var from: int = _v.size()
		var at_: int = int(seat[0])
		var nu: int = int(seat[1])
		var nv: int = int(seat[2])
		var cell: Array = _suit["cells"][what]
		var ways := PackedVector3Array()
		var out_: float = 0.0
		for j in nv:
			for i in nu:
				var q: int = at_ + j * nu + i
				var way: Vector3 = (_p[q + 1 if i < nu - 1 else q] - _p[q - 1 if i > 0 else q]).cross(_p[q + nu if j < nv - 1 else q] - _p[q - nu if j > 0 else q]).normalized()
				ways.append(way)
				out_ += way.dot(Vector3(_p[q].x, 0.0, _p[q].z))
		var side_: float = signf(out_)
		for j in nv:
			for i in nu:
				var q: int = at_ + j * nu + i
				var down: Vector3 = _p[q + nu if j < nv - 1 else q] - _p[q - nu if j > 0 else q]      # 주름은 세로로 흐르므로 왼쪽과 오른쪽의 면을 본다
				var near: Vector3 = (_p[q] - _p[q - 1]).cross(down).normalized() * side_ if i > 0 else Vector3.ZERO
				var past: Vector3 = (_p[q + 1] - _p[q]).cross(down).normalized() * side_ if i < nu - 1 else Vector3.ZERO
				_put(_p[q], ways[j * nu + i] * side_, Vector2(lerpf(float(cell[0]), float(cell[2]), float(i) / float(nu - 1)), lerpf(float(cell[1]), float(cell[3]), float(j) / float(nv - 1))), 0.0, 0.0, 0.0, kind, near, past)
		for n in nu - 1:
			var i: int = n                                          # 왼쪽의 폭은 왼쪽 끝이 뒤에 있다
			if id in [SIDE_R, IN_R, PATCH_R]:
				i = nu - 2 - n
			elif id in [COWL, LACE]:                                # 가운데가 앞이다
				i = floori(n / 2.0) if n % 2 == 0 else nu - 2 - floori(n / 2.0)
			for j in nv - 1:
				var q: int = from + j * nu + i
				if _c0[q * 4] > behind or _c0[q * 4 + 4] > behind:
					_quad(q, q + 1, q + nu, q + nu + 1)
		_mark(from, kind, id)

	# 발판에 지는 그늘. 두건의 밑에서 가장 짙고 둘레로 스러진다. 발판의 윗면(너비 280, 깊이 72)을 벗어나지 않는다
	func _ground() -> void:
		var from: int = _v.size()
		_put(Vector3(0.0, 8.0, 0.0), Vector3.UP, Vector2(0.92, 0.0), 0.0, 0.0, 0.0, 1)
		for i in 33:
			var way := Vector2.from_angle(TAU * float(i) / 32.0)
			_put(Vector3(way.x * 106.0, way.y * 30.0, 0.0), Vector3.UP, Vector2(0.80, 0.0), 0.0, 0.0, 0.0, 1)
			_put(Vector3(way.x * 139.0, way.y * 36.0, 0.0), Vector3.UP, Vector2.ZERO, 0.0, 0.0, 0.0, 1)
			if i > 0:
				_idx.append_array([from, from + i * 2 - 1, from + i * 2 + 1])
				_quad(from + i * 2 - 1, from + i * 2 + 1, from + i * 2, from + i * 2 + 2)

	# from 부터의 꼭짓점에 폭의 번호와, 매달린 자리에서 먼 정도를 적는다
	func _mark(from: int, kind: int, id: int) -> void:
		var pin: Vector3 = PINS[HOST[id]]
		var most: float = REACH[HOST[id]]
		for i in range(from, _v.size()):
			var q := Vector3(_v[i].x, _v[i].y, _c0[i * 4])
			_c1[i * 4 + 1] = clampf(q.distance_to(pin) / most, 0.0, 1.0)
			_c1[i * 4 + 2] = 0.0
			_c1[i * 4 + 3] = float(kind + 16 * id)

	# 천이 벌어진 틈으로 보이는 속의 어둠. 겉보다 조금 작고 늘 보는 쪽을 향한다
	func _hull() -> void:
		var from: int = _v.size()
		var rows: int = 0
		for e: Array in _suit["shape"]:
			var y: float = float(e[0])
			if y < -112.0 or y > 116.0:
				continue
			var w: float = float(e[1]) - 13.0
			for x: Array in [[-w, 0.0], [-w + 5.0, 1.0], [w - 5.0, 1.0], [w, 0.0]]:
				_put(Vector3(float(x[0]), y, -14.0), Vector3.BACK, Vector2(float(x[1]), 0.0), 1.0, 0.0, 0.0, VOID)
			if rows > 0:
				for k in 3:
					_quad(from + rows * 4 - 4 + k, from + rows * 4 - 3 + k, from + rows * 4 + k, from + rows * 4 + 1 + k)
			rows += 1

	func _void(rim: int) -> void:
		var n: int = int(_suit["rim"])
		var mid := Vector3.ZERO
		for i in n:
			mid += _p[rim + i] / float(n)
		var from: int = _v.size()
		_put(mid - Vector3(0.0, 0.0, 6.0), Vector3.BACK, Vector2(1.0, 0.0), 0.0, 0.0, 0.0, VOID)
		for i in n + 1:
			_put(_p[rim + i % n], Vector3.BACK, Vector2(1.0, 0.0), 0.0, 0.0, 0.0, VOID)
			if i > 0:
				_idx.append_array([from, from + i, from + i + 1])

	# 두 눈이 놓인 판. 얼굴을 따라 조금 휘어 먼 쪽의 눈이 더 좁아 보인다
	func _sight() -> void:
		var cols: int = 16
		var rows: int = 6
		var from: int = _v.size()
		for j in rows + 1:
			for i in cols + 1:
				var at_ := Vector2(lerpf(-72.0, 72.0, float(i) / float(cols)), lerpf(-58.0, 52.0, float(j) / float(rows)))
				var fade: float = smoothstep(72.0, 54.0, absf(at_.x)) * smoothstep(58.0, 38.0, absf(at_.y))
				_put(Vector3(at_.x, at_.y + 4.0, 50.0 - 0.006 * at_.x * at_.x), Vector3.BACK, Vector2(fade, 0.0), at_.x, 0.0, at_.y + 4.0, EYES)
		for j in rows:
			for i in cols:
				var q: int = from + j * (cols + 1) + i
				_quad(q, q + 1, q + cols + 1, q + cols + 2)

	# 천장으로 오르는 다발들
	func ropes() -> ArrayMesh:
		for e: Array in TRESS:
			_strand("tress", Vector3(float(e[0]), -100.0, float(e[1])), Vector3(float(e[2]) * 0.004, -1.0, 0.0).normalized(), float(e[3]), float(e[4]), float(e[2]), 2, SIDE_L if float(e[0]) < 0.0 else SIDE_R)
		return _bake()

	# 천에 꽂힌 자리에서 천장까지 가는 케이블 한 줄. 구운 토막을 tiles 번 잇댄다
	func _strand(what: String, at_: Vector3, way: Vector3, half: float, arm: float, aside: float, tiles: int, id: int) -> void:
		var cell: Array = _suit["cells"][what]
		var out_: float = _fold(way)
		var rows: int = 8
		for tile in tiles:
			var from: int = _v.size()
			for j in rows + 1:
				var k: float = float(j) / float(rows)
				for s: float in [-1.0, 1.0]:
					_v.append(Vector2((float(tile) + k) / float(tiles), s))
					_uv.append(Vector2(lerpf(float(cell[0]), float(cell[2]), s * 0.5 + 0.5), lerpf(float(cell[3]), float(cell[1]), k)))
					_c0.append_array([at_.x, at_.y, at_.z, out_])
					_c1.append_array([half * s, arm, aside, 7.0 + 16.0 * float(id)])
				if j > 0:
					_quad(from + j * 2 - 2, from + j * 2 - 1, from + j * 2, from + j * 2 + 1)

	func _bake() -> ArrayMesh:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _v
		arr[Mesh.ARRAY_TEX_UV] = _uv
		arr[Mesh.ARRAY_CUSTOM0] = _c0
		arr[Mesh.ARRAY_CUSTOM1] = _c1
		arr[Mesh.ARRAY_INDEX] = _idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
				(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		return m
