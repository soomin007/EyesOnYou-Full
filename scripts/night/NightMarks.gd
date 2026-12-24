class_name NightMarks
extends Node2D

# 어두운 방의 허공과 바닥에 잠깐 그어지는 표시. VEIL 이 귀로 들은 것과 기억하는 것을 그린다.
#   소리가 퍼진 둘레     총을 쏘거나 등이 깨지면 그 소리가 어디까지 들렸는지
#   보이지 않는 발소리   VEIL 이 못 보는 적이 걸으면 발밑에서 작은 물결이 인다
#   적의 조준선         경비가 겨누는 동안 총구에서 붉은 줄이 뻗는다
#   지난번에 들킨 자리   다시 시작했을 때 누가 어디에서 요원을 봤는지

const HEARD: Color = Color(0.80, 0.93, 1.0)
const THREAT: Color = Color(1.0, 0.30, 0.22)
const PAST: Color = Color(1.0, 0.72, 0.42)
const RING_T: float = 0.80
const STEP_T: float = 0.70
const STRIDE: float = 29.0           # 몸 그림이 없을 때 한 걸음의 길이
const EARS: float = 520.0            # VEIL 이 발소리를 듣는 거리
const CALL_Y: float = -92.0          # 무전 고리의 높이. 느낌표 위에 뜬다

var ears: float = EARS               # VEIL 이 눈을 잃은 방에서는 더 멀리까지 듣는다(NightRail)
var _rings: Array = []               # [가운데, 반지름, 지난 시간]
var _steps: Array = []               # [자리, 지난 시간]
var _walk: Dictionary = {}           # 적 -> 지금까지 디딘 걸음(정수가 바뀔 때 발이 땅에 닿는다)
var _past: Array = []                # [본 경비의 눈, 들킨 요원의 가슴]
var _past_a: float = 0.0
var _seen: float = 1.0               # VEIL 과 이어진 정도(0~1)
var _ask: PhysicsRayQueryParameters2D = null

func _ready() -> void:
	name = "NightMarks"
	z_index = 4
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ask = PhysicsRayQueryParameters2D.new()
	_ask.collision_mask = 1

func ring(at: Vector2, radius: float) -> void:
	_rings.append([at, radius, 0.0])

# 지난번에 들킨 자리를 그어 둔다. 비우면 걷는다.
func recall(eye: Vector2 = Vector2.INF, me: Vector2 = Vector2.INF) -> void:
	_past = [] if eye == Vector2.INF else [eye, me]

func hears_steps() -> bool:
	return not _steps.is_empty()

func _process(delta: float) -> void:
	for r in _rings:
		r[2] += delta
	_rings = _rings.filter(func(r: Array) -> bool: return r[2] < RING_T)
	for s in _steps:
		s[1] += delta
	_steps = _steps.filter(func(s: Array) -> bool: return s[1] < STEP_T)
	_past_a = move_toward(_past_a, 0.0 if _past.is_empty() else 1.0, delta * 2.0)
	_listen(delta)
	_seen = 1.0 - (NightRules.stage.jam if NightRules.stage != null else 0.0)
	queue_redraw()

# 경비의 발소리는 누구의 것이든 가까우면 들린다. VEIL 이 못 보는 경비의 것은 바닥의 물결로도 보인다.
func _listen(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead or e.harmless:
			continue
		var far: float = p.global_position.distance_to(e.global_position)
		if absf(e.velocity.x) < 20.0 or not e.is_on_floor() or far > (ears if NightSound.live == null else NightSound.FAR):
			continue
		var rig := e.visual as HumanRig
		var was: float = _walk.get(e, 0.0)
		var beat: float = rig.phase * 2.0 if rig != null else was + absf(e.velocity.x) * delta / STRIDE
		_walk[e] = beat
		if int(was) == int(beat):
			continue
		if far > ears:
			NightSound.live.far_step(e)          # 새 소리에서는 화면 밖의 발소리도 들린다
			continue
		SfxPlayer.play_at("player_step", e.global_position, lerpf(4.0, -10.0, far / ears), 0.78, "guard_step")      # 가까울수록 크다
		if e.has_meta("no_marker"):
			_steps.append([e.global_position, 0.0])

# 경비의 조준선은 경비가 쏘는 빛이라 VEIL 이 끊겨도 보인다. 나머지는 VEIL 이 그려 준 것이라 함께 사라진다.
func _draw() -> void:
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e != null and not e.dead and not e.harmless:
			_draw_threat(e)
	if _seen < 0.5:
		return
	for r in _rings:
		var k: float = r[2] / RING_T
		var grown: float = float(r[1]) * (1.0 - pow(1.0 - minf(k * 1.8, 1.0), 3.0))
		draw_arc(r[0], maxf(grown, 1.0), 0.0, TAU, 96, Color(HEARD, 0.46 * (1.0 - smoothstep(0.35, 1.0, k))), 1.5, true)
	for s in _steps:
		ripple(self, s[0], s[1] / STEP_T, 0.85)
	_draw_door()
	_draw_call()
	if _past_a > 0.0 and not _past.is_empty():
		var c := Color(PAST, 0.55 * _past_a)
		draw_dashed_line(_past[0], _past[1], c, 1.3, 7.0, true, true)
		draw_arc(_past[1], 15.0, 0.0, TAU, 28, c, 1.3, true)
		draw_circle(_past[0], 2.4, c, true, -1.0, true)

# 발이 디딘 자리에서 번지는 물결. k 는 번진 정도(0~1)다.
static func ripple(ci: CanvasItem, at: Vector2, k: float, shown: float) -> void:
	for j in 2:
		var wide: float = (10.0 + 30.0 * k) * (1.0 - 0.42 * j)
		var pts := PackedVector2Array()
		for i in 25:
			var a: float = TAU * float(i) / 24.0
			pts.append(at + Vector2(cos(a) * wide, sin(a) * wide * 0.24 - 1.0))
		ci.draw_polyline(pts, Color(VeilAim.TINT, shown * (1.0 - k)), 1.4, true)

# 무전을 치는 경비의 머리 위에서 차오르는 고리. 다 차기 전에 쓰러뜨리면 증원이 오지 않는다.
func _draw_call() -> void:
	var a: NightAlarm = NightRules.stage.alarm if NightRules.stage != null else null
	if a == null or a.on or not is_instance_valid(a.caller) or a.call_t <= 0.0:
		return
	var at: Vector2 = a.caller.global_position + Vector2(0.0, CALL_Y)
	var k: float = clampf(a.call_t / NightRules.CALL, 0.0, 1.0)
	draw_circle(at, 13.0, Color(VeilAim.BACK, 0.55), true, -1.0, true)
	draw_arc(at, 10.0, 0.0, TAU, 40, Color(PAST, 0.30), 2.4, true)
	draw_arc(at, 10.0, -PI * 0.5, -PI * 0.5 + TAU * k, 40, PAST.lerp(THREAT, k), 3.2, true)

# VEIL 이 문을 여는 동안 상태등 둘레에 차오르는 고리
func _draw_door() -> void:
	var s: StageNight = NightRules.stage
	if s == null or s.door <= 0.0 or s.host.mid_gate._mid_gate_opened:
		return
	var at := Vector2(s.host.mid_gate._mid_gate_x, s.host.GROUND_Y - 137.5)
	draw_arc(at, 19.0, 0.0, TAU, 48, Color(VeilAim.TINT, 0.22), 2.0, true)
	draw_arc(at, 19.0, -PI * 0.5, -PI * 0.5 + TAU * s.door, 48, Color(VeilAim.TINT, 0.95), 2.6, true)

# 겨누는 경비의 총구에서 뻗는 줄. 쏠 때가 다가올수록 짙고 가늘어진다. 탄은 이 줄을 따라 나간다.
func _draw_threat(e: Enemy) -> void:
	var b := e.behavior as PatrolBehavior
	var rig := e.visual as ActorRig
	if b == null or rig == null or b.state != PatrolBehavior.State.FIRING or not b.fire_armed or not rig.has_method("muzzle_at"):
		return
	var k: float = 1.0 - clampf(b.state_timer / NightRules.aim_time(), 0.0, 1.0)
	var from: Vector2 = rig.call("muzzle_at")
	_ask.from = from
	_ask.to = from + Vector2(float(e.dir) * cos(b.slant), sin(b.slant)) * EnemyBullet.REACH
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(_ask)
	var to: Vector2 = _ask.to if hit.is_empty() else hit["position"]
	draw_polyline_colors(PackedVector2Array([from, from.lerp(to, 0.7), to]),
		PackedColorArray([Color(THREAT, 0.30 + 0.65 * k), Color(THREAT, 0.22 + 0.50 * k), Color(THREAT, 0.0)]), lerpf(2.6, 1.2, k), true)
