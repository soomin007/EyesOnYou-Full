class_name VeilFace
extends Control

# VEIL 의 얼굴. 빛의 실로 짠 두건을 쓰고 있고, 그 속에 두 눈만 보인다.
# 2026-12-24 에 사용자가 눈알 모양이 비호감이고 둥둥 떠다니는 것도 싫다고 해서 새로 그렸다. 라이벌은 이 두건이 버려져 해진 모습이다(OldVeilFace).
# 눈에는 동공도 홍채도 없다. 눈꺼풀과 크기만으로 표정을 짓고, 눈이 먼저 움직이고 고개가 뒤따른다.
# 그림 파일이 아니라 3차원 점으로 된 메시라서 어떤 크기로 그려도 또렷하고, 고개를 어느 쪽으로든 부드럽게 돌린다.
#
# 화면 오른쪽 위에서는 작은 창에 앉아 요원을 지켜본다. 적을 새로 짚거나 말로 알릴 때는 그쪽을 보고, 누가 공격하려 하면 눈을 가늘게 뜬다.
# 표시가 "화면에 뜨는 것"이 아니라 "VEIL 이 보고 짚는 것"으로 읽히게 하려고 얼굴과 표시를 같은 순간에 움직인다.
# VEIL 의 시야가 무너지면(GameState.veil_degraded) 실이 군데군데 꺼지고 한쪽 눈이 흐려진다. 전파 방해 속에서는 초점을 잃고 헤맨다. 번쩍이지 않는다.

const CLOTH: Shader = preload("res://assets/shaders/veil_cloth.gdshader")
const EYES: Shader = preload("res://assets/shaders/veil_eyes.gdshader")
const FILM: Shader = preload("res://assets/shaders/portrait_glitch.gdshader")
const TONE: Color = Color(0.46, 0.86, 1.0)

const GAZE: float = 13.0                  # 눈이 옮겨 가는 빠르기
const HEAD: float = 4.5                   # 고개가 뒤따르는 빠르기
const LID_T: float = 0.17                 # 한 번 깜빡이는 시간
const EYE_AT: Vector3 = Vector3(0.335, 0.06, 0.62)       # 눈의 자리(머리의 반지름이 1)
const EYE_R: Vector2 = Vector2(0.132, 0.205)
const TO_TEXT: Vector2 = Vector2(0.34, 0.10)             # 말이 적히는 쪽
const TO_YOU: Vector2 = Vector2(0.05, 0.03)              # 화면 앞의 요원

# 표정. 눈의 높이, 위 눈꺼풀, 아래 눈꺼풀, 위 눈꺼풀의 기울기(양수면 안쪽이 올라간다), 고개의 갸웃함
const MOODS: Dictionary = {
	"calm": [1.0, 0.06, 0.0, 0.0, 0.0],
	"soft": [1.0, 0.0, 0.22, 0.0, 0.05],      # 가까워진 뒤에 쉬는 얼굴. calm 을 대신한다
	"spot": [1.05, 0.02, 0.0, 0.0, 0.0],
	"alarm": [0.94, 0.34, 0.0, -0.16, 0.0],
	"glad": [1.0, 0.0, 0.46, 0.0, 0.10],
	"worry": [1.0, 0.24, 0.0, 0.42, -0.06],
	"hear": [0.96, 0.30, 0.0, 0.10, -0.03],   # 다른 목소리를 듣고 있다. 눈빛도 함께 낮아진다(_meek)
}

# 정수리에서 끝단까지의 줄. 위아래 몫(0~1), 높이, 옆 반지름, 앞뒤 반지름, 앞뒤로 밀린 자리, 앞이 벌어진 각의 반
const ROWS: PackedFloat32Array = [
	0.0000, -1.5000, 0.0000, 0.0000, -0.4200, 0.0000,
	0.0120, -1.4885, 0.0848, 0.0915, -0.4071, 0.0000,
	0.0300, -1.4689, 0.2075, 0.2246, -0.3877, 0.0000,
	0.0550, -1.4310, 0.3573, 0.3909, -0.3608, 0.0000,
	0.0850, -1.3630, 0.4953, 0.5515, -0.3287, 0.0000,
	0.1200, -1.2600, 0.6200, 0.7000, -0.2916, 0.0000,
	0.1550, -1.1417, 0.7304, 0.8246, -0.2548, 0.0000,
	0.1904, -1.0123, 0.8296, 0.9294, -0.2183, 0.0000,
	0.2258, -0.8778, 0.9123, 1.0120, -0.1830, 0.0000,
	0.2565, -0.7600, 0.9689, 1.0657, -0.1541, 0.0000,
	0.2612, -0.7420, 0.9765, 1.0726, -0.1498, 0.1383,
	0.2656, -0.7250, 0.9833, 1.0788, -0.1459, 0.1940,
	0.2851, -0.6501, 1.0110, 1.1031, -0.1289, 0.3472,
	0.2967, -0.6055, 1.0255, 1.1155, -0.1193, 0.4109,
	0.3321, -0.4701, 1.0628, 1.1448, -0.0922, 0.5507,
	0.3675, -0.3360, 1.0921, 1.1649, -0.0692, 0.6385,
	0.4029, -0.2034, 1.1130, 1.1758, -0.0504, 0.6881,
	0.4383, -0.0724, 1.1235, 1.1759, -0.0353, 0.7050,
	0.4737, 0.0571, 1.1218, 1.1636, -0.0234, 0.6918,
	0.5092, 0.1854, 1.1061, 1.1375, -0.0143, 0.6498,
	0.5446, 0.3110, 1.0786, 1.0992, -0.0074, 0.5798,
	0.5800, 0.4330, 1.0427, 1.0508, -0.0023, 0.4806,
	0.6050, 0.5165, 1.0142, 1.0120, 0.0005, 0.3896,
	0.6247, 0.5803, 0.9923, 0.9816, 0.0024, 0.3000,
	0.6443, 0.6416, 0.9765, 0.9587, 0.0039, 0.1796,
	0.6470, 0.6499, 0.9750, 0.9565, 0.0041, 0.1576,
	0.6570, 0.6800, 0.9718, 0.9513, 0.0048, 0.0000,
	0.6640, 0.7006, 0.9718, 0.9505, 0.0052, 0.0000,
	0.6837, 0.7565, 0.9838, 0.9647, 0.0063, 0.0000,
	0.7033, 0.8085, 1.0133, 1.0019, 0.0071, 0.0000,
	0.7230, 0.8575, 1.0518, 1.0489, 0.0076, 0.0000,
	0.7427, 0.9052, 1.0888, 1.0897, 0.0080, 0.0000,
	0.7623, 0.9536, 1.1144, 1.1093, 0.0081, 0.0000,
	0.7820, 1.0055, 1.1289, 1.1068, 0.0081, 0.0000,
	0.8017, 1.0622, 1.1391, 1.0905, 0.0079, 0.0000,
	0.8213, 1.1228, 1.1517, 1.0690, 0.0076, 0.0000,
	0.8410, 1.1870, 1.1738, 1.0505, 0.0071, 0.0000,
	0.8607, 1.2535, 1.2066, 1.0388, 0.0065, 0.0000,
	0.8803, 1.3210, 1.2471, 1.0336, 0.0058, 0.0000,
	0.9000, 1.3894, 1.2924, 1.0341, 0.0050, 0.0000,
	0.9250, 1.4766, 1.3518, 1.0423, 0.0038, 0.0000,
	0.9500, 1.5642, 1.4092, 1.0575, 0.0026, 0.0000,
	0.9750, 1.6520, 1.4650, 1.0776, 0.0013, 0.0000,
	1.0000, 1.7400, 1.5200, 1.1000, 0.0000, 0.0000,
]
const STEP: int = 6                       # 한 줄에 적힌 수
const COLS: int = 72

# 지금 보고 있는 것. VeilSight 와 자막이 적는다. 화면 좌표다.
static var _look_at: Vector2 = Vector2.ZERO
static var _look_t: float = 0.0           # 그쪽을 보고 있을 남은 시간
static var _alarm: float = 0.0            # 공격이 임박한 적을 보고 있는 정도(0~1)
static var _lost: float = 0.0             # 전파 방해로 앞이 안 보이는 정도(0~1)
static var _blink: float = 0.0            # 깜빡임의 남은 시간
static var _mood: String = ""             # 잠깐 짓는 표정
static var _mood_t: float = 0.0
static var _hear_t: float = 0.0           # 다른 목소리를 듣고 있는 남은 시간
static var _mesh: ArrayMesh = null
static var plates: Array[Rect2] = []      # 화면 구석에 떠 있는 정보 칸들(화면 좌표). 화면 끝 표시가 여기를 비켜 선다(VeilSight)
static var seat: Vector2 = Vector2.INF     # 게임 화면에 떠 있는 얼굴의 한가운데(화면 좌표). VeilSight 가 여기에서 실을 뻗는다. 얼굴이 안 보이면 INF

var watch: bool = true                    # 요원을 지켜본다. 끄면 pose 쪽을 본다
var own: bool = true                      # 지금의 VEIL 이다. 시야가 무너지면 실이 꺼진다. 끄면 늘 멀쩡하다(결말의 그림)
var pose: Vector2 = Vector2.ZERO          # 보고 있는 쪽(-1~1). 오른쪽과 아래가 양수다
var mood: String = "calm"                 # 늘 짓고 있는 표정
var threads: int = 34
var wide_eyed: float = 1.0                # 눈의 크기. 작은 칸에서는 조금 키운다
var scale_to: float = 0.335               # 칸의 짧은 변에 견준 머리의 반지름
var lift: float = 0.50                    # 머리 한가운데의 높이(칸의 높이에 견준 몫)
var framed: bool = true                   # 창틀을 두르고 넘치는 데를 자른다

var _back: MeshInstance2D = null
var _front: MeshInstance2D = null
var _lamp: Control = null
var _face: Array[float] = [1.0, 0.06, 0.0, 0.0, 0.0]
var _gaze: Vector2 = Vector2.ZERO
var _head: Vector2 = Vector2.ZERO
var _roll: float = 0.0
var _idle: float = 4.0                    # 다음에 저절로 깜빡일 때까지
var _dim: float = 1.0                     # 흐려진 한쪽 눈의 밝기
var _meek: float = 0.0                    # 다른 목소리를 듣느라 두 눈의 빛을 낮춘 정도(0~1)
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# 화면 귀퉁이의 작은 창에 앉은 얼굴
static func small(wide: float) -> VeilFace:
	var f := VeilFace.new()
	f.custom_minimum_size = Vector2(wide, wide)
	f.wide_eyed = 1.18
	return f

# 판 속의 말 옆에 앉는 상반신. 말이 적히는 오른쪽을 본다.
static func bust(wide: float, how: String = "calm") -> VeilFace:
	var f := VeilFace.new()
	f.custom_minimum_size = Vector2(wide, wide)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.framed = false
	f.watch = false
	f.pose = Vector2(0.42, 0.04)
	f.mood = how
	f.threads = clampi(int(wide * 0.62), 26, 90)
	f.wide_eyed = 1.18 if wide < 80.0 else 1.06
	f.scale_to = 0.29
	f.lift = 0.45
	return f

# 대화창의 큰 초상. 얼굴을 따로 찍어 그림으로 돌려준다. 초상의 글리치 셰이더(portrait_glitch)가 그림을 받기 때문이다.
# 두 배로 찍어 줄여 쓰므로 가장자리가 매끈하다. 색에 알파가 곱해져 있으니 셰이더의 film 을 1 로 두고, 셰이더가 없으면 plain_film() 을 단다.
static func film(host: Node, wide: float) -> VeilFace:
	var view := SubViewport.new()
	var k: float = 1.4 if OrientationGuard.is_touch_device() else 2.0
	view.size = Vector2i(int(wide * k), int(wide * k))
	view.transparent_bg = true
	view.disable_3d = true
	view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(view)
	var f := VeilFace.new()
	f.framed = false
	f.watch = false
	f.pose = TO_TEXT
	f.threads = clampi(int(wide * 0.42), 60, 176)
	f.scale_to = 0.27
	f.lift = 0.45
	f.size = Vector2(view.size)
	view.add_child(f)
	return f

func film_texture() -> Texture2D:
	return (get_parent() as SubViewport).get_texture()

# 찍은 그림을 그대로 보이는 재질. 어긋나거나 갈라지지 않는다.
static func plain_film() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FILM
	m.set_shader_parameter("film", 1.0)
	m.set_shader_parameter("intensity", 0.0)
	return m

# 말하는 동안에는 글 쪽을, 말을 마치면 요원을 본다.
func speak(talking: bool, how: String = "") -> void:
	pose = TO_TEXT if talking else TO_YOU
	if how != "":
		mood = how

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = framed
	_rng.seed = 7
	_back = _sheet(-1.0)
	_lamp = Control.new()
	_lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = EYES
	_lamp.material = m
	_lamp.draw.connect(_draw_eyes)
	add_child(_lamp)
	_front = _sheet(1.0)
	resized.connect(_fit)
	_fit()
	if not watch:
		_gaze = pose
		_head = pose
	_apply()

# 옛 VEIL 이 VEIL 의 자리를 차지했다(FinalClose, 숨은 엔딩). 얼굴은 그대로이고 실과 눈의 빛깔만 보랏빛이 된다.
func take() -> void:
	modulate = Color(1.70, 0.46, 1.06)
	if not is_node_ready():
		await ready
	(_lamp.material as ShaderMaterial).set_shader_parameter("tone", Color(0.72, 0.42, 1.0))

# 자리를 빼앗기는 동안 얼굴이 조금씩 보랏빛으로 물든다. 1 이면 take 와 같다.
const OWN: Color = Color(0.46, 0.86, 1.0)      # veil_eyes.gdshader 의 tone
func turn(k: float) -> void:
	modulate = Color.WHITE.lerp(Color(1.70, 0.46, 1.06), k)
	if _lamp != null:
		(_lamp.material as ShaderMaterial).set_shader_parameter("tone", OWN.lerp(Color(0.72, 0.42, 1.0), k))

func _sheet(side: float) -> MeshInstance2D:
	var s := MeshInstance2D.new()
	s.mesh = cloth()
	var m := ShaderMaterial.new()
	m.shader = CLOTH
	m.set_shader_parameter("side", side)
	m.set_shader_parameter("threads", float(threads))
	s.material = m
	add_child(s)
	return s

func _unit() -> float:
	return minf(size.x, size.y) * scale_to

func _fit() -> void:
	var c := Vector2(size.x * 0.5, size.y * lift)
	_back.position = c
	_front.position = c
	_lamp.position = c
	for s in [_back, _front]:
		((s as MeshInstance2D).material as ShaderMaterial).set_shader_parameter("unit", _unit())
	(_lamp.material as ShaderMaterial).set_shader_parameter("unit", _unit())
	_lamp.queue_redraw()
	queue_redraw()
	_apply()

# VEIL 이 화면의 한 곳을 본다. alarm 이면 공격이 임박한 것을 노려본다.
static func glance(at: Vector2, hold: float, alarm: bool = false) -> void:
	_look_at = at
	_look_t = maxf(_look_t, hold)
	if alarm:
		_alarm = 1.0

static func blink() -> void:
	_blink = LID_T

static func lose(how_much: float) -> void:
	_lost = how_much

# 방금 일어난 일에 맞는 표정을 잠깐 짓는다.
static func feel(what: String, hold: float) -> void:
	_mood = what
	_mood_t = hold

# 다른 목소리가 끼어들었다. 그쪽을 보며 눈빛을 낮춘다. 말하는 쪽이 움직일 수 있으므로 듣는 동안 매 프레임 부른다. at 은 화면 좌표다.
static func listen(at: Vector2) -> void:
	_look_at = at
	_look_t = maxf(_look_t, 0.1)
	_hear_t = 0.1
	_mood_t = 0.0                         # 하던 표정을 거둔다

func _exit_tree() -> void:
	if not watch:
		return
	seat = Vector2.INF
	_look_t = 0.0
	_hear_t = 0.0
	_alarm = 0.0
	_lost = 0.0
	_mood_t = 0.0
	plates.clear()

func _process(delta: float) -> void:
	var weak: bool = GameState.veil_degraded or NightRules.blind
	_look_t = maxf(0.0, _look_t - delta)
	_hear_t = maxf(0.0, _hear_t - delta)
	_mood_t = maxf(0.0, _mood_t - delta)
	_alarm = move_toward(_alarm, 0.0, delta * 3.0)
	var want: Vector2 = pose
	var now: String = mood
	if watch and _lost > 0.35:
		# 앞이 안 보인다. 시선이 가운데 언저리를 천천히 더듬는다
		var t: float = Time.get_ticks_msec() * 0.001
		want = Vector2(sin(t * 1.7) + 0.6 * sin(t * 2.9), 0.7 * sin(t * 2.3)) * 0.42
		now = "worry"
	elif watch:
		var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		var here: Vector2 = get_global_transform_with_canvas() * (size * 0.5)
		seat = here if is_visible_in_tree() else Vector2.INF
		if _look_t > 0.0 or (p != null and is_instance_valid(p)):
			var to: Vector2 = (_look_at if _look_t > 0.0 else p.get_global_transform_with_canvas().origin) - here
			want = to.normalized() * clampf(to.length() / 420.0, 0.0, 1.0) * (1.0 if _look_t > 0.0 else 0.78)
		if GameState.player_hp <= 1:
			now = "worry"
		if _mood_t > 0.0:
			now = _mood
		elif _hear_t > 0.0:
			now = "hear"
		elif _alarm > 0.05:
			now = "alarm"
		elif _look_t > 0.0:
			now = "spot"
	if now == "calm" and own and not weak and GameState.veil_register_band() == "warm":
		now = "soft"
	_gaze = _gaze.lerp(want, 1.0 - exp(-delta * GAZE))
	_head = _head.lerp(want, 1.0 - exp(-delta * HEAD))
	var goal: Array = MOODS[now]
	var k: float = 1.0 - exp(-delta * 14.0)
	for i in 5:
		_face[i] = lerpf(_face[i], float(goal[i]), k)
	_roll = lerpf(_roll, _face[4] - 0.05 * _head.x, k)
	_idle -= delta
	if _idle <= 0.0:
		_idle = _rng.randf_range(3.2, 7.0)
		blink()
	_blink = maxf(0.0, _blink - delta)
	if watch and _lost > 0.35:           # 앞이 안 보이는 동안에는 두 눈의 빛이 거의 꺼진다
		_dim = lerpf(_dim, 0.10 + 0.05 * sin(Time.get_ticks_msec() * 0.0021), k)
	elif weak and own:
		_dim = 0.42 + 0.22 * sin(Time.get_ticks_msec() * 0.0021) + 0.12 * sin(Time.get_ticks_msec() * 0.0053)
	else:
		_dim = lerpf(_dim, 1.0, k)
	_meek = lerpf(_meek, 1.0 if watch and _hear_t > 0.0 else 0.0, 1.0 - exp(-delta * 5.0))
	_apply()

func _apply() -> void:
	if _front == null:
		return
	var turn := Vector3(_head.x * 0.46, -_head.y * 0.24, _roll)
	for s in [_back, _front]:
		var m: ShaderMaterial = (s as MeshInstance2D).material
		m.set_shader_parameter("turn", turn)
		m.set_shader_parameter("weak", 1.0 if own and (GameState.veil_degraded or NightRules.blind) else 0.0)
		m.set_shader_parameter("lost", _lost if watch else 0.0)
	var shut: float = 1.0 - 0.94 * sin(PI * _blink / LID_T)
	var e: ShaderMaterial = _lamp.material
	var lead: Vector2 = Vector2(0.075, 0.055) * _gaze
	for i in 2:
		var way: float = -1.0 if i == 0 else 1.0
		var at := Vector3(EYE_AT.x * way + lead.x, EYE_AT.y + lead.y, EYE_AT.z)
		var c: Vector2 = _seen(at, turn)
		var w: float = absf(_seen(at + Vector3(0.1, 0.0, -0.10 * absf(at.x)), turn).x - c.x) * 10.0
		var h: float = absf(_seen(at + Vector3(0.0, 0.1, 0.0), turn).y - c.y) * 10.0
		e.set_shader_parameter("at%d" % i, Vector4(c.x, c.y, EYE_R.x * w * wide_eyed * lerpf(1.18, 1.0, shut), EYE_R.y * h * wide_eyed * _face[0] * shut))
		e.set_shader_parameter("lid%d" % i, Vector4(_face[1], _face[2], _face[3] * way, (_dim if i == 0 or (watch and _lost > 0.35) else maxf(_dim, 0.86)) * lerpf(1.0, 0.45, _meek)))

# 돌린 뒤의 화면 자리. 셰이더의 spin 과 같은 차례다.
func _seen(p: Vector3, turn: Vector3) -> Vector2:
	var c: float = cos(turn.x)
	var s: float = sin(turn.x)
	p = Vector3(c * p.x + s * p.z, p.y, c * p.z - s * p.x)
	c = cos(turn.y)
	s = sin(turn.y)
	p = Vector3(p.x, c * p.y - s * p.z, s * p.y + c * p.z)
	c = cos(turn.z)
	s = sin(turn.z)
	return Vector2(c * p.x - s * p.y, s * p.x + c * p.y) * _unit() / (1.0 - p.z / 9.0)

func _draw_eyes() -> void:
	var u: float = _unit()
	_lamp.draw_rect(Rect2(-u * 1.25, -u * 1.1, u * 2.5, u * 2.2), Color.WHITE)

func _draw() -> void:
	if not framed:
		return
	var b := StyleBoxFlat.new()
	b.bg_color = Color(0.024, 0.034, 0.046, 0.94)
	b.set_corner_radius_all(7)
	draw_style_box(b, Rect2(Vector2.ZERO, size))

# ── 두건의 메시. 게임에 하나만 만들어 나눠 쓴다 ─────────────────────

static func _ease(x: float, from: float, to: float) -> float:
	var k: float = clampf((x - from) / (to - from), 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)

static func _bump(x: float, at: float, wide: float) -> float:
	return exp(-pow((x - at) / wide, 2.0))

static func _point(j: int, a: float) -> Vector3:
	var r: PackedFloat32Array = ROWS.slice(j * STEP, (j + 1) * STEP)
	var t: float = r[0]
	var y: float = r[1]
	var around: float = minf(a, TAU - a)              # 앞에서 잰 각
	var low: float = _ease(t, 0.80, 0.98)
	var neck: float = _ease(t, 0.62, 0.72) * (1.0 - _ease(t, 0.82, 0.92))
	var head: float = 1.0 - _ease(t, 0.52, 0.68)
	var d: float = low * (0.060 * sin(6.0 * a + 0.6 + 1.6 * t) + 0.034 * sin(11.0 * a - 1.1 - 3.0 * t))
	d += neck * (0.050 * sin(TAU * (2.6 * (y - 0.75) + 0.42 * cos(a + 0.5))) + 0.022 * sin(5.0 * a + 9.0 * y))      # 목에 두른 천의 비스듬한 주름
	var sl: float = around - (t - 0.30) * 1.24       # 이마 가에서 어깨로 흐르는 긴 주름
	d += head * _ease(t, 0.06, 0.26) * (0.040 * _bump(sl, 1.12, 0.13) - 0.026 * _bump(sl, 1.36, 0.12) + 0.030 * _bump(sl, 1.70, 0.16) - 0.016 * _bump(sl, 1.95, 0.14))
	d += head * 0.012 * sin(3.0 * a + 7.0 * t + 0.7)
	if r[5] > 0.01:
		d += 0.075 * _bump(around, r[5], 0.085)       # 얼굴 가장자리의 말린 단
	var k: float = 1.0 + d
	var fore: float = 0.24 * exp(-pow(around / 1.05, 2.0)) * maxf(0.0, 1.0 - pow((y + 0.10) / 1.05, 2.0))
	return Vector3(r[2] * k * sin(a), y, r[3] * k * cos(a) + r[4] + fore)

static func cloth() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var rows: int = floori(ROWS.size() / float(STEP))
	var p := PackedVector3Array()
	var ang := PackedFloat32Array()
	for j in rows:
		var half: float = ROWS[j * STEP + 5]
		for i in COLS + 1:
			var a: float = half + (TAU - 2.0 * half) * float(i) / float(COLS)
			ang.append(a)
			p.append(_point(j, a))
	var v2 := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var idx := PackedInt32Array()
	var w: int = COLS + 1
	for j in rows:
		var r: PackedFloat32Array = ROWS.slice(j * STEP, (j + 1) * STEP)
		var gone: float = maxf(0.0, maxf(-0.76 - r[1], r[1] - 0.68))
		for i in w:
			var at: int = j * w + i
			var up: Vector3 = p[maxi(j - 1, 0) * w + i]
			var down: Vector3 = p[mini(j + 1, rows - 1) * w + i]
			var left: Vector3 = p[at - 1] if i > 0 else (p[at] if r[5] > 0.0 else p[at + COLS - 1])
			var right: Vector3 = p[at + 1] if i < COLS else (p[at] if r[5] > 0.0 else p[at - COLS + 1])
			var n: Vector3 = (down - up).cross(right - left)
			n = n.normalized() if n.length_squared() > 1e-12 else Vector3.UP * -1.0
			if n.dot(p[at] - Vector3(0.0, r[1], r[4])) < 0.0:
				n = -n
			if j == 0:
				n = Vector3(0.0, -1.0, 0.0)
			v2.append(Vector2(p[at].x, p[at].y))
			var around: float = minf(ang[at], TAU - ang[at])
			c0.append_array([p[at].z, ang[at] / TAU, r[0], around - r[5] + gone * 3.0])
			c1.append_array([n.x, n.y, n.z, _ease(r[0], 0.78, 1.0)])
	for j in rows - 1:
		for i in COLS:
			var q: int = (rows - 2 - j) * w + i       # 끝단부터 정수리 쪽으로 쌓는다
			idx.append_array([q, q + 1, q + w, q + 1, q + w + 1, q + w])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v2
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	arr[Mesh.ARRAY_INDEX] = idx
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return _mesh
