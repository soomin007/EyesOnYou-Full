class_name ExitWalk
extends RefCounted

# 출구에 닿은 요원이 등을 돌리고 문 안으로 걸어 들어가 계단을 오른다. 닿은 순간 판은 끝났으므로 조작과 판정은 없고, 요원의 몸
# (Player._physics_process)이 매 틱 step 을 불러 제 몸을 맡긴다. 문은 방과 함께 구운 그림이다(tools/bake/Devices.gd 의 exit_door).
#
# 어디를 언제 디딜지는 ExitSteps 가 정하고, 등을 돌린 자세와 그림은 AgentAway 가 맡는다. 여기서는 몸을 그 길 위에 놓고 문설주에 가리는
# 만큼 오려 낸다(Player.slot). 옆모습 그대로 뒤로 물리면 문이 몸을 빨아들이는 것처럼 보인다(docs/design/known_issues.md).

const NEAR: float = 62.0                 # 문에서 이만큼 안에 서 있으면 걸어 들어간다
const LEAP: float = 130.0                # 문이 선 발판보다 이만큼까지 아래에서 닿았으면 그 위로 뛰어오른다
const RUN: float = 240.0
const WAIT: float = 0.65                 # 떨어지는 중이면 발이 닿기를 이만큼까지 기다린다
const HOLD: float = 0.45                 # 닿고 이만큼 뒤에 화면을 어둡게 하는 일을 넘겨준다. 어두워지는 것은 첫 층계를 딛을 무렵 시작된다
const HOLD_DASHED: float = 0.42          # 대시로 닿으면 그만큼 일찍 들어가 있다
const HOLD_FALLEN: float = 0.35          # 뛰어내려 닿았으면 발이 땅에 닿은 때부터 센다. 높이 떠서 닿았어도 LATEST 를 넘기지 않는다
const LATEST: float = 0.88
const WALL: float = 31.5                 # 계단을 끼고 있는 오른쪽 벽. 가운데에서 잰다
const STAIR: float = 74.8                # 층계의 앞면이 있는 깊이
const GLOW := Color(1.0, 0.88, 0.70)     # 계단참의 벽등이 몸을 물들이는 색
const SHALLOW: float = 24.0              # 옆모습으로 나갈 때 물러나는 깊이. 문설주 뒤로 들어갈 만큼만 간다

var inside: bool = false                 # 계단참에 들어섰는가
var gone: bool = false                   # 문설주 뒤로 다 가려졌는가
var spent: float = 0.0                   # 계단참에 들어서기까지 걸린 시간
var risen: float = 0.0                   # 계단을 오른 높이
var _p: Player
var _x: float
var _foot: float
var _deck: float = NAN                   # 문 앞의 바닥
var _t: float = 0.0
var _steps: ExitSteps = null
var _away: AgentAway = null
var _from: Vector2 = Vector2.INF         # 옆모습으로 나갈 때 출발한 자리
var _thud: float = 0.0                   # 문 앞에 내려앉은 세기
var _came: float = -1.0                  # 문에 닿은 순간의 가로 빠르기. 달려왔는지 걸어왔는지를 이것으로 안다
var _hold: float = HOLD
var _deep: float = BakedRoom.recess()    # 문이 선 벽이 다른 방보다 더 물러난 깊이. 선로가 그 앞을 지나는 방이 그렇다

# door 는 문의 가운데 아래(발을 딛는 자리)다.
static func lead(p: Player, door: Vector2) -> ExitWalk:
	var w := ExitWalk.new()
	w._p = p
	w._x = door.x
	w._foot = door.y
	p.leaving = w
	p.flung = null
	return w

# 계단참에 들어설 때까지 기다린다. 발판 밑에서 닿았거나 해서 문까지 갈 수 없으면 WAIT 만 기다린다. 그사이에 방이 없어졌으면 false 를 준다.
func until_inside(host: Node) -> bool:
	while not inside and (_walking() or spent < WAIT):
		await host.get_tree().physics_frame
		if not host.is_inside_tree() or not is_instance_valid(_p):
			return false
	return true

func _walking() -> bool:
	return _steps != null or _from != Vector2.INF

func step(dt: float) -> void:
	if not inside:
		spent += dt
	var at: Vector2 = _p.global_position
	if is_nan(_deck):
		_deck = _floor()
		_came = absf(_p.velocity.x)
	if not _walking():
		if not _p.is_on_floor() or absf(at.y - _deck) > 40.0 or absf(at.x - _x) > NEAR:
			_come_down(dt)
			return
		_set_out()
	_t += dt
	if _steps != null:
		_walk(dt)
	else:
		_run_by(dt)

# 아직 문 앞에 서지 않았다. 날아오던 대로 문 앞에 내려앉도록 가로 빠르기를 조금씩 맞춘다. 문을 이미 지나쳤으면 그 자리에 내려앉는다.
# 발판 위에 선 문은 그 밑에서 뛰어오르다가도 닿는다. 그때는 발판에 올라설 만큼 솟는다. 도로 떨어지면 문을 두고 화면만 어두워진다.
func _come_down(dt: float) -> void:
	var at: Vector2 = _p.global_position
	var way: float = float(_p.facing)
	var under: float = at.y - _deck
	var leap: bool = under > 1.0 and under < LEAP and absf(at.x - _x) < NEAR and (_p.velocity.y < 0.0 or _p.is_on_floor())
	if leap:
		if _p.is_on_floor():
			_sound("player_jump")
		_p.velocity.y = -sqrt(2.0 * Player.GRAVITY * (under + 8.0))
	var vy: float = _p.velocity.y
	var left: float = maxf((sqrt(maxf(vy * vy - 2.0 * Player.GRAVITY * under, 0.0)) - vy) / Player.GRAVITY, 0.05)
	var past: float = clampf((at.x - _x) * way, -5.0, 20.0)
	var to: float = _x + clampf((at.x + _p.velocity.x * left - _x) * way, -26.0, past) * way
	_p.velocity.x = lerpf(_p.velocity.x, clampf((to - at.x) / left, -RUN, RUN), 1.0 - exp(-dt * 14.0))
	if vy < 0.0 and not leap:
		_p.velocity.y = minf(vy + Player.GRAVITY * dt, 0.0)        # 오르던 중이면 힘을 두 배로 빨리 거둔다. 판이 끝났는데 오래 떠 있으면 늘어진다
	if not leap:
		_p.fall(dt)
	_thud = clampf(_p.velocity.y / 640.0, 0.0, 1.0)
	_p.move_and_slide()

func _set_out() -> void:
	var rig: AgentRig = _p.visual as AgentRig
	var at: Vector2 = _p.global_position
	if not StageProps.exit_has_stairs() or rig.baked == "" or not AgentAway.ready():
		_from = at
		return
	var now := ExitSteps.Start.new()
	now.at = at
	now.speed = _p.velocity.x
	now.came = _came
	now.face = _p.facing
	now.soles = AgentAway.soles_of(rig)
	now.phase = rig.phase
	now.hip = Vector2(rig.st.hip.x, -rig.st.hip.y)
	now.lean = rig.st.lean
	now.thud = _thud
	now.sill = _foot - _deck
	if absf(now.speed) > RUN + 20.0:
		_hold = HOLD_DASHED
	_steps = ExitSteps.new()
	_steps.deep = _deep
	_steps.plan(Vector2(_x, _foot), Depth.eye(_p), now)
	_away = AgentAway.new()
	_away.motion = _steps
	rig.away = _away
	if _thud > 0.3:
		_sound("player_land")

# 문 앞의 바닥. 파기 탈출의 승강로처럼 두꺼운 발판 위에 문을 세운 방에서는 발판이 문 안까지 이어져 문과 계단의 밑동을 덮으므로
# 문의 발밑보다 높다. 다른 방에서는 문의 발밑과 같다.
func _floor() -> float:
	var y: float = Fx.floor_near(_p.get_parent(), Vector2(_x, _foot), Vector2(0.0, 600.0))
	return _foot if is_nan(y) else minf(y, _foot)

# 걸어 들어가는 발소리. 멀어질수록 작아진다. 판이 끝난 뒤에 나는 소리라서 게임이 함께 쓰는 주사위를 굴리지 않게 제 이름을 붙인다
# (SfxPlayer.BY_PICTURE).
func _sound(id: String) -> void:
	SfxPlayer.play(id, _p.tread - 2.0 - 0.05 * _p.inward - 0.25 * risen, 1.0, "exit_step")

func _walk(dt: float) -> void:
	var was: float = _p.global_position.x
	var at: Vector3 = _steps.root(_t)
	_away.clock = _t
	risen = maxf(_foot - at.y, 0.0) if at.z > ExitSteps.REAR + _deep else 0.0
	_p.global_position = Vector2(at.x, at.y)
	_p.velocity = Vector2((at.x - was) / dt, 0.0)
	_p.inward = at.z
	_p.lit_by = Color.WHITE.lerp(GLOW, smoothstep(10.0, 60.0, at.z - _deep))
	if _steps.landed(_t - dt, _t):
		_sound("player_step")
	inside = inside or spent >= clampf(spent - _t + HOLD_FALLEN, _hold, LATEST)
	# 뒷모습은 보는 사람 쪽 손에 총을 들었다. 화면 안쪽을 똑바로 볼 때 좌우를 바꾸면 티가 나지 않는다.
	var from: Vector2 = Depth.eye(_p)
	var side: float = _steps.way(_t) + atan2(at.x - from.x, Depth.EYE_D + at.z)
	if side < deg_to_rad(75.0):
		_p.facing = 1
	elif side > deg_to_rad(125.0):
		_p.facing = -1
	var hole: Vector2 = _hole(from)
	hole.y = minf(hole.y, lerpf(_x + WALL, from.x, Depth.pull(minf(at.z, STAIR + _deep))))
	if not _steps.past_jamb(_t):
		hole.x = Player.OPEN.x
	_clip(hole, from)

func _hole(from: Vector2) -> Vector2:
	var hole: Vector2 = Depth.gap(_x - ExitSteps.HALF, _x + ExitSteps.HALF, ExitSteps.FRONT + _deep, ExitSteps.REAR + _deep, from)
	hole.x = maxf(hole.x, lerpf(_x - ExitSteps.LEAF, from.x, Depth.pull(ExitSteps.LEAF_AT + _deep)))
	return hole

func _clip(hole: Vector2, from: Vector2) -> void:
	var behind: bool = _p.inward > ExitSteps.FRONT + _deep
	_p.slot = hole if behind else Player.OPEN
	var seen: float = Depth.seen(_p.global_position, _p.inward, from).x
	gone = behind and (seen - 16.0 > hole.y or seen + 16.0 < hole.x)
	if gone:
		_p.visual.visible = false
		_p.velocity = Vector2.ZERO

# 문 안에 계단이 없는 옛 그림이거나 등을 돌린 그림이 아직 오지 않았다. 달리던 대로 문 앞을 비스듬히 가로질러 문설주 뒤로 사라진다.
# 옆모습은 깊이 물리면 미끄러지는 것으로 보이므로 문설주 뒤에 설 만큼만 물러난다.
func _run_by(dt: float) -> void:
	var way: float = float(_p.facing)
	var go: float = lerpf(maxf(absf(_p.velocity.x), 150.0), 200.0, 1.0 - exp(-dt * 10.0))
	_p.velocity = Vector2(way * go, 0.0)
	_p.global_position = Vector2(_p.global_position.x + way * go * dt, _from.y)
	var far: float = clampf(_x + way * (ExitSteps.HALF - 6.0) - _from.x, -64.0, 64.0) * way
	_p.inward = (SHALLOW + _deep) * smoothstep(0.0, maxf(far, 24.0), absf(_p.global_position.x - _from.x))
	inside = inside or _p.inward > ExitSteps.FRONT + _deep
	var from: Vector2 = Depth.eye(_p)
	_clip(_hole(from), from)
