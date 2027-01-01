class_name BigHood
extends Node2D

# 최종 보스가 첫째 장과 둘째 장에 뒤집어쓴 큰 두건. 지금의 VEIL 과 같은 꼴의 두건을 버려진 천으로 크게 부풀리고, 정수리를 굵은 케이블 다발 셋으로 천장에 매단 것이다.
# FinalHead 의 자리와 깊이와 바라보는 점을 읽어 그리기만 한다. 판정은 건드리지 않는다.
#
#   첫째 장   천이 온전하고 왼쪽 눈 하나만 탄다. 오른쪽 눈은 꺼져 있다
#   둘째 장   정수리의 솔기가 터져 두 폭이 휘장처럼 벌어지고, 꺼져 있던 눈이 깜박이며 되살아난다(_tear)
#   셋째 장의 앞   두 폭이 흘러내린다(shed). 눈은 제자리에 남고, 그 둘레에 있던 작은 두건이 드러난다
#
# 고개를 돌리면 천과 속의 어둠과 눈이 한 물건으로 돈다. 그림은 tools/bake/shroud.py 가 굽고, 셰이더는 big_hood.gdshader 다.
# 자리는 모두 방의 px 이고 z 는 깊이다(요원의 줄이 0, 뒤로 갈수록 작다).

const EYE := Vector2(640.0, 170.0)          # 이 방을 보는 눈
const ROOF := Vector3(640.0, -46.0, -400.0) # 방의 케이블이 모두 모이는 천장의 한가운데
const TURN := Vector2(0.60, 0.20)           # 고개를 끝까지 돌리고 숙인 각(라디안)
const REST_Z: int = -21                     # 무대 뒤에 떠 있을 때의 층. 배선 고리(-24)의 앞이고 팔(-18)의 뒤다

# 솔기가 터진 뒤에 폭이 벌어져 있는 모습. [도는 각(도, 축마다), 벗어난 거리(px)]
const TORN: Dictionary = {
	Shroud.IN_L: [Vector3(0.0, -6.0, 3.0), Vector3(-3.0, 2.0, 0.0)], Shroud.IN_R: [Vector3(0.0, 5.0, -3.0), Vector3(3.0, 3.0, 0.0)], Shroud.COWL: [Vector3(5.0, 0.0, 4.0), Vector3(3.0, 9.0, 2.0)],
	Shroud.SIDE_L: [Vector3(3.0, -15.0, 6.0), Vector3(-7.0, 5.0, 2.0)], Shroud.SIDE_R: [Vector3(4.0, 20.0, -9.0), Vector3(9.0, 11.0, 2.0)], Shroud.LACE: [Vector3(0.0, 0.0, 66.0), Vector3(-6.0, 5.0, 4.0)],
}
const DANGLE: Array[float] = [146.0, 128.0, 166.0]      # 끊어진 다발이 천장에서 늘어진 길이

const DEAD: float = 0.26                    # 꺼진 눈의 밝기. 이보다 어두우면 켜진 눈 하나만 보여서 얼굴이 아니라 눈알로 읽힌다
const BEHIND := Vector3(0.55, 0.59, 0.65)   # 무대 뒤에 떠 있을 때 천에 곱하는 색. 앞의 6할쯤으로 어둡고 살짝 차갑다. 앞으로 떨어지면 제 밝기로 돌아온다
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


var head: FinalHead = null
var body: MeshInstance2D = null
var rear: MeshInstance2D = null             # 먼 쪽 천의 속. 흘러내릴 때 작은 두건이 이것과 앞의 천 사이에 낀다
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
var shedding: float = -1.0                  # 천이 흘러내리기 시작한 뒤로 흐른 시간. 음수면 아직이다
var bare: BareHood = null                   # 이 천 속에 있는 작은 두건. 셋째 장이 열릴 때 생긴다
var clock: float = 0.0
var _was: Array = [Vector2.ZERO, 0.0]       # 지난 물리 걸음에서 머리가 있던 자리와 깊이
var _now: Array = [Vector2.ZERO, 0.0]
var _worn: int = 0
var _act: int = -1
var _wink: float = 2.0
var _pull: float = 0.0                      # 장치를 잡아챈 힘이 눈에 남은 정도(1~0)
var _seen_at := Vector3.ZERO
var _moving := Vector2.ZERO
var _dice := RandomNumberGenerator.new()
var _roots: Array[Vector3] = []             # 다발이 나온 자리. 머리의 한가운데에서 잰다
var _ends: Array[Vector3] = []              # 끊어진 끝이 있는 자리(방의 px)와 빠르기
var _ends_v: Array[Vector3] = []
var _hung: Array[float] = []                # 끊어진 뒤로 흐른 시간. 음수면 꽂혀 있다
var _snapped: int = 0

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
	mat = Shroud.skin()
	tress = _show(Shroud.meshes()[0], "Tress", REST_Z - 1)
	rear = _show(Shroud.meshes()[1], "Rear", REST_Z)
	body = _show(Shroud.meshes()[2], "Body", REST_Z)
	for i in Shroud.MANY:
		flaps.append(Flap.new())
	for e: Array in Shroud.TRESS:
		_roots.append(Vector3(float(e[0]), -84.0, float(e[1])))
	for i in _roots.size():
		_ends.append(Vector3.ZERO)
		_ends_v.append(Vector3.ZERO)
		_hung.append(-1.0)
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
	_process(0.0)                           # 화면이 바뀐 첫 장면은 _process 보다 먼저 그려진다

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
	visible = (head.visible or bare != null) and shedding < 3.2
	if not visible:
		return
	clock += delta
	if head.worn != _worn:
		_worn = head.worn
		if _worn > 0:
			_tear(false)
	if bare != null:
		if not is_instance_valid(bare):
			bare = null
			visible = false
			return
		if shedding < 0.0:
			_wait -= delta
			if _wait <= 0.0:
				_let_go()
		else:
			shedding += delta
	var at: Vector3 = _seat() if bare == null else bare.at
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
	if head.snapped > _snapped:                         # 매단 다발이 끊길 때마다 천이 출렁인다
		_kick(0.35 + 0.15 * float(head.snapped))
	_snapped = head.snapped
	var want: Vector2 = _aim() if bare == null else bare.face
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
	roll = _spring(roll, head.lean * (0.30 if act == FinalHead.Act.DOWN else 1.0), 26.0 if act == FinalHead.Act.SHAKE else 9.0, 0.8, dt)
	squash = _spring(squash, 0.030 if act == FinalHead.Act.DOWN else 0.0, 17.0, 0.34, dt)

# 폭을 흔든다. much 가 1 이면 세게 떨어졌을 때다
func _kick(much: float) -> void:
	for i in Shroud.MANY:
		var f: Flap = flaps[i]
		if f.gone < 0.0:
			f.turn_v += Vector3(_dice.randf_range(0.6, 1.4), _dice.randf_range(-0.6, 0.6), _dice.randf_range(-0.5, 0.5)) * much * (1.0 + 1.6 * float(_worn))

# 솔기가 터진다. at_once 면 이미 터져 있는 채로 시작한다
func _tear(at_once: bool) -> void:
	for i in Shroud.MANY:
		var f: Flap = flaps[i]
		var e: Array = TORN[Shroud.HOST[i]]
		var t: Vector3 = e[0]
		f.to_turn = Vector3(deg_to_rad(t.x), deg_to_rad(t.y), deg_to_rad(t.z))
		f.to_at = e[1]
		if at_once:
			f.turn = f.to_turn
			f.at = f.to_at
			f.open = 1.0
		else:
			f.turn_v += f.to_turn * 16.0

# 껴입은 천이 차례로 흘러내린다. 겉의 것부터 떨어지고, 눈은 제자리에 남는다. inside 는 그 속에 있던 작은 두건이다.
# 처음부터 두 눈은 작은 두건의 것이다. wait 초 동안은 아직 뒤집어쓴 채로 있다
func shed(inside: BareHood, wait: float) -> void:
	bare = inside
	_wait = wait

func _let_go() -> void:
	shedding = 0.0
	SfxPlayer.play_at("hood_shed", Vector2(bare.at.x, bare.at.y))      # 천이 벗겨지는 때와 바닥에 닿는 때까지 이 소리에 들어 있다(tools/sfx_final.py 의 PILE)

var _wait: float = 0.0

const FALL_AT: Array[float] = [0.46, 0.52, 0.36, 0.14, 0.0, 0.0, 0.0, 0.0]      # 폭마다 떨어지기 시작하는 때
const PUSH: Array[Vector3] = [Vector3(-90.0, -20.0, 40.0), Vector3(90.0, -20.0, 40.0), Vector3(0.0, 20.0, 60.0), Vector3(190.0, -70.0, 30.0), Vector3(-190.0, -70.0, 30.0), Vector3.ZERO, Vector3.ZERO, Vector3(0.0, 0.0, 30.0)]
const SPIN: Array[Vector3] = [Vector3(0.9, -0.9, 0.6), Vector3(0.9, 0.9, -0.6), Vector3(1.2, 0.0, 0.2), Vector3(0.5, 1.1, -1.0), Vector3(0.5, -1.1, 1.0), Vector3.ZERO, Vector3.ZERO, Vector3(0.4, 0.0, 1.4)]

func _flap(dt: float) -> void:
	for i in Shroud.MANY:
		var f: Flap = flaps[i]
		if Shroud.HOST[i] != i:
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
	var ground: float = FinalStage.FLOOR if bare != null else FinalDeck.AT.z
	var half: float = (FinalDeck.AT.y - FinalDeck.AT.x) * 0.5 - 2.0
	mat.set_shader_parameter("lying", Vector3(ground - at.y, clampf(squash.x, 0.0, 0.2), 1.0e6 if bare != null else half))
	body.z_index = 1 if head.act in [FinalHead.Act.DOWN, FinalHead.Act.FALL] or at.z > -40.0 else REST_Z
	rear.z_index = body.z_index if bare == null else 0
	if bare != null:
		body.z_index = 2
	mat.set_shader_parameter("cut", smoothstep(0.0, 0.45, shedding))
	_dangle(at, dt)
	var turns := PackedVector4Array()
	var slides := PackedVector4Array()
	for i in Shroud.MANY:
		var f: Flap = flaps[Shroud.HOST[i]]
		turns.append(Vector4(f.turn.x, f.turn.y, f.turn.z, 1.0 - smoothstep(1.6, 2.4, f.gone)))
		slides.append(Vector4(f.at.x, f.at.y, f.at.z, 2.0 if f.gone >= 0.0 else f.open))
	mat.set_shader_parameter("loose", turns)
	mat.set_shader_parameter("slid", slides)
	_light(at, dt)
	mat.set_shader_parameter("clock", clock)

# 끊어진 다발은 위로 튀어 오른 다음 천장에 매달려 흔들린다. 머리가 다시 올라가기 전에는 내려와서 제자리에 꽂힌다(FinalHead.hook).
func _dangle(at: Vector3, dt: float) -> void:
	var out_ := PackedVector4Array()
	for i in _roots.size():
		var aside: float = float(Shroud.TRESS[i][2])
		if bare != null or not head.torn[i]:
			_hung[i] = -1.0
			out_.append(Vector4.ZERO)
			continue
		if _hung[i] < 0.0:
			_hung[i] = 0.0
			_ends[i] = at + _faced(_roots[i])
			_ends_v[i] = Vector3(aside * 2.0 + 110.0 * float(head.side), -560.0, -240.0)
		_hung[i] += dt
		var rest: Vector3 = ROOF + Vector3(aside + 5.0 * sin(clock * (0.9 + 0.13 * float(i)) + float(i)), DANGLE[i], 12.0)
		var left: float = dt
		while left > 0.0001:
			var h: float = minf(left, 0.008)
			var d: Vector3 = rest - _ends[i]
			_ends_v[i] += (Vector3(d.x * 30.0, d.y * 150.0, d.z * 30.0) - Vector3(_ends_v[i].x * 1.6, _ends_v[i].y * 7.0, _ends_v[i].z * 3.0)) * h
			_ends[i] += _ends_v[i] * h
			left -= h
		var u: float = clampf((head.hook - 0.04 * float(i)) / FinalHead.HOOK_FLY, 0.0, 1.0)
		var q: Vector3 = _ends[i] - at
		out_.append(Vector4(q.x, q.y, q.z, 1.0 - u * u))
	mat.set_shader_parameter("hang", out_)

# 고개를 돌리고 기울인 다음의 자리. 셰이더의 rolled(turned()) 와 같다
func _faced(p: Vector3) -> Vector3:
	var q := Vector3(cos(face.x) * p.x + sin(face.x) * p.z, p.y, cos(face.x) * p.z - sin(face.x) * p.x)
	q = Vector3(q.x, cos(face.y) * q.y + sin(face.y) * q.z, cos(face.y) * q.z - sin(face.y) * q.y)
	return Vector3(cos(roll.x) * q.x - sin(roll.x) * q.y, sin(roll.x) * q.x + cos(roll.x) * q.y, q.z)

func _light(at: Vector3, dt: float) -> void:
	var act: int = head.act
	# 이따금 눈을 깜박인다. 맞는 동안에는 찡그린다
	_wink -= dt
	if _wink < 0.0:
		_wink = _dice.randf_range(2.6, 5.5)
	var shut: float = 1.0 - absf(_wink - 0.09) / 0.09 if _wink < 0.18 else 0.0
	lids = lerpf(lids, 0.55 if act == FinalHead.Act.DOWN and head.flash > 0.1 else 0.0, 1.0 - exp(-18.0 * dt))
	if _worn > 0 and wake < 1.0 and not head.dozing:    # 꺼져 있던 눈이 깜박이다가 켜진다
		wake = minf(wake + dt / 1.4, 1.0)
	var live: float = wake
	if wake > 0.0 and wake < 1.0:
		live = wake * (1.0 if sin(clock * 38.0 + 6.0 * sin(clock * 11.0)) > 0.4 - wake * 1.6 else 0.15)
	var burn: float = 1.0
	if act == FinalHead.Act.DOWN:                       # 떨어진 충격에 눈이 흐려졌다가 돌아온다
		burn = lerpf(0.35, 1.0, smoothstep(0.0, 1.2, head.t)) * (0.85 + 0.15 * sin(clock * 27.0))
	elif act == FinalHead.Act.SHAKE:
		burn = 0.7 + 0.5 * absf(sin(clock * 33.0))
	burn *= _strain(dt)
	var up: float = (1.0 - clampf(maxf(shut, lids), 0.0, 1.0))
	var stray := Vector2(clampf(gaze.x - face.x / TURN.x, -1.0, 1.0) * 7.0 + gaze.x * 2.0, clampf(gaze.y - face.y / TURN.y, -1.0, 1.0) * 4.0)
	for i in 2:
		var e: Vector4 = Shroud.EYES[i]
		var on: float = up if i == 0 else lerpf(1.0, up, live)
		mat.set_shader_parameter("at%d" % i, Vector4(e.x + stray.x, e.y + stray.y, e.z, e.w * on))
	mat.set_shader_parameter("lid0", Vector4(-0.25 + 0.62 * lids, 0.14 * lids, burn, 0.6))
	mat.set_shader_parameter("lid1", Vector4(-0.25 + 0.62 * lids * live, -0.14 * lids, lerpf(DEAD, burn, live), lerpf(-1.5, 0.6, live)))      # 꺼진 눈은 식은 등처럼 어둡게 남아 있다
	var far: float = smoothstep(0.0, 1.0, clampf(-at.z / FinalHead.DEEP, 0.0, 1.0))
	mat.set_shader_parameter("air", Vector3.ONE.lerp(BEHIND, far))
	mat.set_shader_parameter("rest", (1.0 - far) * smoothstep(90.0, 4.0, FinalDeck.AT.z - 96.0 - at.y) if bare == null else 0.0)
	var room: float = 0.88
	var inner: float = 1.0
	var spill: float = 1.25
	if bare != null:                                    # 눈과 속의 어둠은 작은 두건의 것이다. 불 꺼진 방이라 천은 그 눈빛으로 보인다
		inner = 0.0
		live = 1.0
		burn = bare.burn
		room = 2.1
		spill = 1.25 + 1.6 * smoothstep(0.0, 0.3, shedding)
	mat.set_shader_parameter("lit", Vector4(room, spill * burn * up, spill * live * burn * up, head.flash * 0.5))
	mat.set_shader_parameter("flow", Vector2(0.45 + 0.12 * sin(clock * 1.7), inner))

# 팔이 장치의 케이블을 잡아챌 때마다 눈이 한 번 달아오른다. 팔을 부리는 것이 이 두건이라는 표시다
func _strain(dt: float) -> float:
	_pull = move_toward(_pull, 0.0, dt * 1.9)
	var boss: FinalBoss = head.stage.boss
	if boss == null:                        # 두건이 두 팔보다 먼저 지어진다
		return 1.0
	for i in boss.hands.size():
		var h: FinalHand = boss.hands[i]
		if h.act == FinalHand.Act.TUG and _pulled[i] != h.act:
			_pull = 1.0
		_pulled[i] = h.act
	return 1.0 + 0.6 * _pull * _pull

var _pulled: Array[int] = [-1, -1]          # 두 팔이 지난 프레임에 하던 일

