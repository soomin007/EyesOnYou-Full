class_name BareHood
extends Node2D

# 최종 보스의 맨몸. 큰 두건(BigHood)이 흘러내린 뒤에 남는 작은 두건이다. 셋째 장에서는 케이블 한 가닥에 매달려 날아다니고(FinalBare),
# 끝 장면에서는 바닥에 내려앉아 있다가 케이블이 뽑히면 속이 비어 주저앉는다(FinalClose). 그리기만 한다. 판정은 건드리지 않는다.
#
# 모양과 두 눈은 화면 귀퉁이에 있는 지금의 VEIL(ui/VeilFace.gd)과 같다. 같은 회사가 같은 설계로 만든 앞의 것이다.
# 그림은 tools/bake/shroud.py --suit bare 가 굽고, 셰이더는 큰 두건과 함께 쓴다(big_hood.gdshader).

const SHEET: String = "actors/bare"
const TURN := Vector2(0.62, 0.24)           # 고개를 끝까지 돌리고 숙인 각(라디안)
const NECK := Vector2(34.0, 88.0)           # 목과 자락의 끝(px)
const EYES: Array[Vector4] = [Vector4(-16.75, 3.0, 7.4, 11.5), Vector4(16.75, 3.0, 7.4, 11.5)]      # 두 눈의 자리와 반너비, 반높이. VeilFace 의 비례 그대로다
const FULL: float = 1.10                    # 날아다닐 때는 천에 바람이 들어 이만큼 부풀어 있다
const SAG: float = 0.94                     # 바닥에 내려앉으면 바람이 빠진다
const LOW: float = 8.0                      # 맞는 몸(FinalBare.R)의 가운데보다 머리의 한가운데가 이만큼 낮다. 정수리의 소켓까지 몸 안에 든다
const SIT: float = 33.0                     # 바닥에서 머리의 한가운데까지
const BACK: float = -26.0                   # 내려앉은 자리의 깊이. 요원의 줄에 그대로 놓으면 앞쪽이 바닥의 끝을 넘어선다
const EDGE: float = 22.0                    # 바닥의 앞쪽 끝의 깊이
const CYAN := Color(0.30, 0.86, 1.0)

static var _mesh: ArrayMesh = null
static var _flew: BareHood = null           # 셋째 장에서 날아다닌 두건. 끝 장면의 두건이 그 자세를 이어받는다

var bare: FinalBare = null
var close: FinalClose = null
var body: MeshInstance2D = null
var mat: ShaderMaterial = null
var at := Vector3.ZERO                      # 머리의 한가운데. z 는 깊이다
var face := Vector2.ZERO                    # 고개를 돌린 각. 옆, 아래
var face_v := Vector2.ZERO
var gaze := Vector2.ZERO
var roll := Vector2.ZERO                    # 기운 각과 빠르기
var swell := Vector2(FULL, 0.0)
var trail := Vector2.ZERO
var drawn := Vector2.ZERO
var slump: float = 0.0
var side: float = 1.0                       # 주저앉을 때 정수리가 넘어가는 쪽
var burn: float = 1.0                       # 두 눈의 밝기
var asleep: float = 0.0                     # 눈이 켜질 때까지 남은 시간. 가짜 클리어 화면의 두 줄이 눈 자리에 닿으면 켜진다
var lids: float = 0.0
var soak: float = 0.0
var clock: float = 0.0
var _crown := Vector3(0.0, -84.0, -21.0)
var _was := Vector2.ZERO
var _now := Vector2.ZERO
var _speed := Vector2.ZERO
var _act: int = -1
var _flash: float = 0.0
var _wink: float = 3.0
var _landed: bool = false
var _dice := RandomNumberGenerator.new()

static func able() -> bool:
	return RoomPages.now(SHEET) != null

# 셋째 장의 보스를 따라다니는 두건
static func fly(b: FinalBare) -> BareHood:
	var h := BareHood.new()
	h.bare = b
	h._build()
	h._was = b.global_position
	h._now = h._was
	h.at = Vector3(h._was.x, h._was.y + LOW, 0.0)
	_flew = h
	return h

# 끝 장면의 바닥에 내려앉은 두건
static func sit(c: FinalClose) -> BareHood:
	var h := BareHood.new()
	h.close = c
	h._build()
	h.at = Vector3(FinalClose.AT.x, FinalClose.AT.y - SIT, BACK)
	h.swell.x = SAG
	h.drawn.x = 1.0
	if is_instance_valid(_flew) and _flew._act == FinalBare.Act.FALL:      # 바닥에 떨어진 두건은 아직 지워지지 않았다. 그 고개와 눈에서 그대로 이어진다
		for k: String in ["face", "face_v", "gaze", "roll", "swell", "drawn", "burn", "lids", "trail", "clock"]:
			h.set(k, _flew.get(k))
	return h

func _build() -> void:
	name = "BareHood"
	top_level = true
	z_as_relative = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_physics_priority = 10
	_dice.seed = 43
	var page: RoomPages.Room = RoomPages.now(SHEET)
	if _mesh == null:
		_mesh = Pile.new(page.plan).done()
	var c: Array = page.plan["crown"]
	_crown = Vector3(float(c[0]), float(c[1]), float(c[2]))
	mat = ShaderMaterial.new()
	mat.shader = BigHood.LOOK
	mat.set_shader_parameter("sheet", page.tex["a"])
	mat.set_shader_parameter("dim", Vector2(float(page.plan["dim"][0]), float(page.plan["dim"][1])))
	var still := PackedVector4Array()
	var none := PackedVector4Array()
	var pins := PackedVector3Array()
	for i in BigHood.MANY:
		still.append(Vector4(0.0, 0.0, 0.0, 1.0))
		none.append(Vector4.ZERO)
		pins.append(Vector3.ZERO)
	mat.set_shader_parameter("pin", pins)
	mat.set_shader_parameter("loose", still)
	mat.set_shader_parameter("slid", none)
	mat.set_shader_parameter("neck", NECK)
	mat.set_shader_parameter("spill", 640.0)
	mat.set_shader_parameter("deep", 0.0)
	mat.set_shader_parameter("crown", _crown)
	var cell: Array = page.plan["cells"]["i0"]
	mat.set_shader_parameter("inner", Vector4(float(cell[0]), float(cell[1]), float(cell[2]), float(cell[3])))
	body = MeshInstance2D.new()
	body.mesh = _mesh
	body.material = mat
	add_child(body)
	RenderingServer.canvas_item_set_custom_rect(body.get_canvas_item(), true, Rect2(-220.0, -240.0, 440.0, 480.0))

func _ready() -> void:
	_process(0.0)                           # 지어진 그 장면에서도 제자리에 그려지게 한다

# ── 다른 이가 묻는 자리 ───────────────────────────────────

# 정수리의 소켓. 몸의 자리에서 잰다. 케이블이 여기에 꽂힌다
func plug() -> Vector2:
	return _spot(_crown) + _seat()

# 지금 화면에 그려진 소켓의 자리. 매달린 케이블을 그리는 쪽이 매 프레임 묻는다
func tip() -> Vector2:
	return position + _spot(_crown)

# 두 눈의 가운데. 몸의 자리에서 잰다
func eye(i: int) -> Vector2:
	var e: Vector4 = EYES[i]
	return _spot(Vector3(e.x, e.y, 31.0 - 0.0106 * e.x * e.x)) + _seat()

# 머리의 한가운데가 화면에서 몸의 자리로부터 떨어진 거리
func _seat() -> Vector2:
	var far: float = Depth.EYE_D / (Depth.EYE_D - at.z)
	var own: Vector2 = bare.global_position if is_instance_valid(bare) else FinalClose.AT
	return BigHood.EYE + (Vector2(at.x, at.y) - BigHood.EYE) * far - own

# 두 눈의 반너비와 반높이(px)
static func eye_size() -> Vector2:
	return Vector2(EYES[0].z, EYES[0].w) * FULL

# 머리에서 잰 한 점이 화면에서 머리의 한가운데로부터 떨어진 거리. big_hood.gdshader 의 꼭짓점과 같은 차례로 셈한다
func _spot(p: Vector3) -> Vector2:
	var up: float = p.y / minf(_crown.y, -1.0)
	var thin: float = 1.0 - drawn.x * (0.32 * smoothstep(-0.05, 0.55, up) + 0.30 * smoothstep(0.45, 0.95, up))
	p = Vector3(p.x * thin, p.y, p.z * thin - _crown.z * thin * drawn.x * smoothstep(0.25, 1.0, up)) * swell.x
	var c: float = cos(face.x)
	var s: float = sin(face.x)
	p = Vector3(c * p.x + s * p.z, p.y, c * p.z - s * p.x)
	c = cos(face.y)
	s = sin(face.y)
	p = Vector3(p.x, c * p.y + s * p.z, c * p.z - s * p.y)
	c = cos(roll.x)
	s = sin(roll.x)
	p = Vector3(c * p.x - s * p.y, s * p.x + c * p.y, p.z)
	if slump > 0.0:
		var h: float = maxf(SIT - p.y, 0.0)
		var t: float = minf(h / 118.0, 1.2)
		p.y = SIT - maxf(h * (1.0 - 0.47 * slump) - slump * 10.0 * t * t, 0.0)
		p.x += slump * side * 30.0 * t * t
	var far: float = Depth.EYE_D - at.z
	var seat := Vector2(at.x, at.y) - BigHood.EYE
	return (seat + Vector2(p.x, p.y)) * Depth.EYE_D / (far - p.z) - seat * Depth.EYE_D / far

# ── 움직임 ────────────────────────────────────────────────

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(bare):
		return
	_was = _now
	_now = bare.global_position
	if _now.distance_to(_was) > 120.0:
		_was = _now

func _process(delta: float) -> void:
	clock += delta
	var dt: float = minf(delta, 0.05)
	if is_instance_valid(bare):
		_flying(dt)
	elif is_instance_valid(close):
		_sitting(dt)
	else:
		return
	_wink -= dt
	if _wink < 0.0:
		_wink = _dice.randf_range(2.4, 5.2)
	_wear()

func _flying(dt: float) -> void:
	var act: int = bare.act
	var u: float = Engine.get_physics_interpolation_fraction()
	var p: Vector2 = _was.lerp(_now, u)
	at = Vector3(p.x, p.y + LOW, 0.0)
	_speed = _speed.lerp((_now - _was) * float(Engine.physics_ticks_per_second), 1.0 - exp(-16.0 * dt))
	if act != _act:
		if act == FinalBare.Act.REEL:                       # 장치에 맞아 튕겨 오른다
			roll.y += 7.0 * (1.0 if _speed.x <= 0.0 else -1.0)
			swell.y -= 3.0
		elif act == FinalBare.Act.SWOOP:
			swell.y -= 1.2
		_act = act
	if bare.flash > 0.9 and _flash < 0.5:                   # 총알에 맞을 때마다 조금 흔들린다
		roll.y += 0.9 * (1.0 if p.x > bare.stage.feet().x else -1.0)
		swell.y -= 0.5
	_flash = bare.flash
	var d: Vector2 = bare.stage.feet() + Vector2(0.0, -28.0) - p
	var want := Vector2(clampf(d.x / 360.0, -1.0, 1.0) * TURN.x, clampf(d.y / 420.0, -0.3, 1.0) * TURN.y)
	var lean: float = 0.03 * sin(clock * 1.3)
	var big: float = FULL + 0.012 * sin(clock * 1.9)
	var pull: float = clampf(_speed.length() / 900.0, 0.0, 1.0) * 0.30
	var hot: float = 1.0
	var squint: float = 0.0
	var pace: float = 9.0
	match act:
		FinalBare.Act.DRIFT, FinalBare.Act.SWOOP:
			# 케이블에 매달려 흔들린다. 줄이 당기는 쪽으로 정수리가 기운다
			var hang: float = atan2(bare.anchor.x - p.x, p.y + 30.0)
			lean = clampf(hang, -0.7, 0.7) * 0.85
			if act == FinalBare.Act.SWOOP:                  # 줄을 타고 얼굴부터 덮친다
				lean = clampf(_speed.x / 940.0, -1.0, 1.0) * 0.42
				want = Vector2(clampf(_speed.x / 700.0, -1.0, 1.0) * TURN.x, clampf(_speed.y / 700.0, -0.6, 1.0) * TURN.y)
				hot = 1.25
				pace = 14.0
		FinalBare.Act.LOOK:
			var way := Vector2.from_angle(bare.eye_a)
			want = Vector2(way.x * TURN.x * 1.05, clampf(way.y, 0.0, 1.0) * TURN.y)
			hot = 1.0 + 0.30 * bare.beam + 0.35 * clampf(bare.lit / FinalBare.SEEN, 0.0, 1.0)
			pace = 14.0
		FinalBare.Act.MARK:
			var k: float = sin(clampf(bare.t / bare.mark_t(), 0.0, 1.0) * PI * 0.5)
			lean = -0.20 * k * signf(d.x)
			big += 0.06 * k                                  # 숨을 들이켜듯 부풀었다가 튀어 나간다
			squint = 0.34 * k if not bare.fixed() else 0.0
			hot = 1.30 if bare.fixed() else 0.85
		FinalBare.Act.STRING:
			var k: Vector2 = bare.string_k()
			want *= 0.4
			big += 0.03 * k.x - 0.05 * k.y
			hot = 0.8 + 0.7 * k.y
		FinalBare.Act.REEL:
			squint = 0.6 * exp(-bare.t * 3.0)
			hot = 0.45 + 0.55 * smoothstep(0.1, 0.7, bare.t) * (0.8 + 0.2 * sin(clock * 41.0))
			pull = 0.7 * exp(-bare.t * 3.0)
		FinalBare.Act.FALL:
			var down: float = clampf(bare.t / 0.8, 0.0, 1.0)
			squint = 0.35
			hot = 0.55 + 0.35 * sin(clock * 29.0) * (1.0 - down) + 0.30 * down
			lean = 0.22 * sin(down * PI) * (1.0 if p.x < 640.0 else -1.0)
			if down >= 1.0:                                  # 바닥에 닿으면 바람이 빠진다. 끝 장면의 크기와 자리로 이어진다
				if not _landed:
					_landed = true
					swell.y -= 2.4
					Fx.land_dust(bare.stage.host, Vector2(p.x, FinalStage.FLOOR), 1.0)
				big = SAG
				var rest: float = smoothstep(0.8, 1.3, bare.t)
				at.y = lerpf(at.y, FinalStage.FLOOR - SIT, rest)
				at.z = BACK * rest
				pull = rest
				lean = 0.0
	_turn(want, lean, big, pull, squint, pace, dt)
	if asleep > 0.0:
		asleep -= dt
		_wink = 3.4
	burn = lerpf(burn, hot, 1.0 - exp(-14.0 * dt)) if asleep <= 0.0 else 0.0
	trail = trail.lerp((-_speed * 0.050).limit_length(46.0), 1.0 - exp(-12.0 * dt))

func _sitting(dt: float) -> void:
	var gone: float = close._after if close.done else -1.0
	at = Vector3(FinalClose.AT.x, FinalClose.AT.y - SIT, BACK)
	var d: Vector2 = close.stage.feet() + Vector2(0.0, -30.0) - Vector2(at.x, at.y)
	var want := Vector2(clampf(d.x / 260.0, -1.0, 1.0) * TURN.x * 0.72, clampf(d.y / 420.0, -0.6, 0.4) * TURN.y)      # 다 돌리면 천이 맞는 모양(FinalClose.SHELL) 밖으로 불거진다
	var lean: float = 0.0                                   # 정수리가 케이블에 매여 있어 기울지 않는다. 맞으면 천만 출렁인다
	var fed: float = 0.60 + 0.22 * sin(clock * 5.2) if close.plugged else 0.0      # 케이블을 타고 내려와 정수리에 스미는 빛
	var squint: float = 0.06
	var hot: float = 0.92 + 0.05 * sin(clock * 3.1)
	var pull: float = 1.0 if close.plugged else 0.0
	if gone >= 0.0:                                         # 빛이 끊겼다. 눈이 흐려지며 감기고, 속이 빈 천이 제 무게로 내려앉는다
		if _act != 1:
			_act = 1
			side = 1.0 if close.stage.feet().x < at.x else -1.0      # 요원의 반대쪽으로 넘어간다
			roll.y -= 1.2 * side
			swell.y += 0.5
		fed *= exp(-gone * 9.0)
		pull = 0.0
		want = Vector2(want.x * (1.0 - smoothstep(0.0, 0.9, gone)), 0.16 * smoothstep(0.0, 0.8, gone))
		squint = 0.70 * smoothstep(0.1, 1.2, gone)
		hot = (1.0 - smoothstep(0.0, 1.3, gone)) * (0.75 + 0.25 * sin(clock * 37.0))
		var k: float = clampf((gone - 0.12) / 1.2, 0.0, 1.0)
		slump = k * k * (3.0 - 2.0 * k) + 0.05 * sin(maxf(gone - 1.32, 0.0) * 15.0) * exp(-maxf(gone - 1.32, 0.0) * 6.0) * step_(gone, 1.32)
		if k > 0.86 and not _landed:
			_landed = true
			Fx.land_dust(close.stage.host, FinalClose.AT, 0.8)
	soak = lerpf(soak, fed, 1.0 - exp(-(8.0 if gone < 0.0 else 40.0) * dt))
	_turn(want, lean, SAG, pull, squint, 3.6 if gone < 0.0 else 6.0, dt)
	burn = lerpf(burn, hot, 1.0 - exp(-14.0 * dt))
	trail = trail.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))

static func step_(v: float, from: float) -> float:
	return 1.0 if v >= from else 0.0

func _turn(want: Vector2, lean: float, big: float, pull: float, squint: float, pace: float, dt: float) -> void:
	var x: Vector2 = BigHood._spring(Vector2(face.x, face_v.x), want.x, pace, 0.80, dt)
	var y: Vector2 = BigHood._spring(Vector2(face.y, face_v.y), want.y, pace, 0.80, dt)
	face = Vector2(x.x, y.x)
	face_v = Vector2(x.y, y.y)
	gaze = gaze.lerp(Vector2(want.x / TURN.x, want.y / TURN.y), 1.0 - exp(-16.0 * dt))
	roll = BigHood._spring(roll, lean, 10.0, 0.34, dt)
	swell = BigHood._spring(swell, big, 22.0, 0.40, dt)
	drawn = BigHood._spring(drawn, pull, 20.0, 0.36, dt)
	lids = lerpf(lids, squint, 1.0 - exp(-16.0 * dt))

# ── 그리기 ────────────────────────────────────────────────

func _wear() -> void:
	z_index = 1
	var seat := Vector2(at.x, at.y) - BigHood.EYE
	position = BigHood.EYE + seat * Depth.EYE_D / (Depth.EYE_D - at.z)
	mat.set_shader_parameter("seat", Vector3(seat.x, seat.y, Depth.EYE_D - at.z))
	mat.set_shader_parameter("pose", Vector4(face.x, face.y, roll.x, 0.003 * sin(clock * 1.3)))
	mat.set_shader_parameter("lying", Vector3(FinalStage.FLOOR - at.y, 0.0, 1.0e6))
	mat.set_shader_parameter("swell", swell.x)
	mat.set_shader_parameter("drawn", drawn.x)
	mat.set_shader_parameter("trail", trail)
	mat.set_shader_parameter("slump", Vector2(slump, side))
	mat.set_shader_parameter("clock", clock)
	mat.set_shader_parameter("rest", smoothstep(70.0, 6.0, FinalStage.FLOOR - SIT - at.y))
	var shut: float = 1.0 - absf(_wink - 0.08) / 0.08 if _wink < 0.16 and burn > 0.5 else 0.0
	var up: float = 1.0 - shut
	var stray := Vector2(clampf(gaze.x - face.x / TURN.x, -1.0, 1.0) * 4.0 + gaze.x * 1.2, clampf(gaze.y - face.y / TURN.y, -1.0, 1.0) * 2.6)
	for i in 2:
		var e: Vector4 = EYES[i]
		mat.set_shader_parameter("at%d" % i, Vector4(e.x + stray.x, e.y + stray.y, e.z * lerpf(1.18, 1.0, up), e.w * up))
		mat.set_shader_parameter("lid%d" % i, Vector4(-0.25 + 0.95 * lids, 0.0, minf(burn, 1.0), 0.35))
	var glow: float = burn * up
	var hit: float = bare.flash * 0.5 if is_instance_valid(bare) else close._sway
	mat.set_shader_parameter("ripple", Vector2(3.4 * hit, clock * 26.0))
	mat.set_shader_parameter("spread", Vector3(lerpf(3.0, 13.0, slump), EDGE - at.z, 47.0))
	# 불 꺼진 방에서도 천이 보이도록 남은 빛을 조금 더 받는다. 방의 불이 돌아오면 다른 것들과 같은 빛이다
	mat.set_shader_parameter("lit", Vector4(lerpf(0.76, 2.0, LightsOut.dark), 1.35 * glow, 1.35 * glow, bare.flash * 0.5 if is_instance_valid(bare) else hit * 0.18))
	mat.set_shader_parameter("flow", Vector2(0.0, 1.0))
	mat.set_shader_parameter("soak", Vector4(CYAN.r, CYAN.g, CYAN.b, soak))

# ── 메시 ──────────────────────────────────────────────────

# 구운 겉면은 한 폭이다. 머리의 뒤에서 앞으로 그리고, 소켓을 맨 나중에 얹는다
class Pile:
	extends BigHood.Pile

	func done() -> ArrayMesh:
		var at_: Dictionary = _seats()
		_ground(0.60)
		var from: int = _v.size()
		_lay_out("p0", at_["p0"], CLOTH, 0)
		_flag(from, 3.0)
		from = _v.size()
		_lay_out("p0", at_["p0"], CLOTH, 0, -1000.0, "i0")
		_flag(from, 1.0)
		_void(_p.size() - int(_suit["rim"]))
		_sight(50.0 / 88.0)
		from = _v.size()
		_lay_out("p0", at_["p0"], CLOTH, 0, -20.0)
		_flag(from, 2.0)
		_lay_out("p0", at_["p0"], CLOTH, 0)
		_lay_out("p1", at_["p1"], CLOTH, 5)
		_lay_out("sock", at_["sock"], BRIM, 0)
		return _bake()

	# 한 바퀴를 도는 면은 가운데 줄이 뒤이고 두 끝이 앞이다
	func _next(n: int, nu: int, id: int) -> int:
		if id != 0:
			return n
		var mid: int = floori((nu - 2) / 2.0)
		var out_: int = floori((n + 1) / 2.0)
		return mid + (out_ if n % 2 == 1 else -out_)
