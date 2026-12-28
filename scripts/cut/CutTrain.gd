class_name CutTrain
extends Node2D

# 선로를 달리는 무인 화물 열차. 신호기의 케이블이 부른다.
# 옛 VEIL 이 부르면 제 경비가 선로에 서 있어도 멈추지 않고 지나간다. VEIL 이 이어받으면 적은 치고 요원 앞에서는 선다.
# 서 있는 열차에 요원이 올라타면 셔터를 뚫고 시설 안까지 달린다. 가는 길에 옛 VEIL 이 한 번 도로 빼앗아 세운다(GRAB).
#
# x 는 열차 가운데의 자리이고, 바닥은 레일의 높이다. 요원은 달리는 지붕 위에서 땅에서처럼 움직인다. 공중에 떠 있는 동안에도 열차가 나아간
# 만큼 함께 옮겨 준다. 그러지 않으면 한 번 뛸 때마다 화면 반쪽씩 뒤로 밀린다.

enum S { AWAY, WARN, RUSH, COME, WAIT, RIDE, GRAB, HALT, DONE, FALL }

const TALL: float = 130.0                # 레일에서 지붕까지
const CARS: Array[String] = ["train_head", "train_a", "train_b", "train_a", "train_b"]
const SPANS: Array[Vector2] = [Vector2(0.0, 180.0), Vector2(190.0, 350.0), Vector2(360.0, 520.0), Vector2(530.0, 690.0), Vector2(700.0, 860.0)]      # 앞머리의 끝에서 잰 칸마다의 처음과 끝
const LONG: float = 860.0
const HALF: float = LONG * 0.5
const STAIR: Vector2 = Vector2(46.0, 66.0)      # 꼬리에 붙은 낮은 발판의 너비와 높이
const RUSH_V: float = 2400.0
const COME_V: float = 1800.0
const RIDE_V: float = 600.0
const WARN: float = 2.2                  # 보랏빛이 흐르고 열차가 올 때까지
const AGAIN: float = 7.5                 # 요원이 선로에 머물면 이만큼 뒤에 또 온다
const BRAKE: float = 3000.0
const PUSH: float = 420.0                # 요원을 태우고 빨라지는 정도
const BOARD: float = 0.30                # 올라탄 뒤 떠날 때까지
const SOFT: float = 1100.0               # 요원이 떨어졌을 때 서는 제동
const FAR: float = 160.0                 # 요원이 이보다 멀어져야 따라간다
const LAST: float = 460.0                # 하역장에서 서는 제동. 셔터를 뚫고 450 을 더 가서 선다
const HERALD: float = 1.5                # 앞얼굴이 화면에 들어오기 이만큼 전부터 전조등의 빛이 먼저 온다
const GAUGE: float = 24.1                # 열차의 가운데 줄에서 레일까지의 깊이
const RAIL: float = 5.0                  # 바닥에서 레일의 윗면까지

var stage: CutStage = null
var st: int = S.AWAY
var t: float = 0.0
var x: float = -2000.0
var v: float = 0.0
var ours: bool = false
var lit: float = 1.0                     # 등과 옆줄의 밝기. 잠들어 있는 열차는 0 이다(wake)
var by_hand: bool = false                # VEIL 이 아니라 요원이 레버로 움직이는 열차인가. 옆줄에 하늘빛이 흐르지 않는다
var aboard: bool = false                 # 요원이 타고 있는가. 지붕에서 뛰어 떠 있는 동안도 그렇다
var stop_x: float = 0.0                  # VEIL 이 세우려는 자리
var pace: float = RIDE_V                 # 요원을 태우고 내는 빠르기. 방의 대본이 늦추거나 되돌린다
var left: int = CARS.size()              # 남아 있는 칸. 무너지는 벽에 맨 뒤 칸부터 잃는다(lose)
var body: CutRoof = null
var _on_t: float = 0.0
var _follow: float = INF                 # 떨어진 요원을 따라가는 자리
var _stuck: float = 0.0                  # 요원이 선로에 서 있어서 더 가지 못한 시간
var _hit: Dictionary = {}                # 이번에 지나가며 이미 친 것
var _spark: float = 0.0
var _art: TrainArt = null
var _light: Node2D = null
var _dawn: Node2D = null                 # 열차보다 먼저 오는 빛
var _dawn_k: float = 0.0                 # 그 빛의 세기(0~1)
var _dawn_x: float = 0.0                 # 그 빛이 들어오는 화면의 끝
var _dawn_gate: float = 0.0              # 선로의 문이 그 빛을 놓아주는 정도(0~1)
var _back: Back = null
var _nose: Nose = null
var _shots: Array[Node2D] = []           # 지붕에서 쏜 총알과 지붕에 떨어진 구슬. 열차와 함께 나아간다
var _backs: bool = false                 # 앞에서 뒷걸음으로 들어오는 중인가
var _brink: float = INF                  # 선로가 끊긴 자리. 이 너머로 나간 칸은 떨어진다
var _tips: PackedFloat32Array = [-1.0, -1.0, -1.0, -1.0, -1.0]      # 칸마다 끊긴 자리를 넘어간 뒤 흐른 시간. 음수면 아직이다

# 열차보다 뒤에 그리는 이펙트 층. 치인 자리에서 터진 불과 연기는 그 자리에 남고, 열차가 그 앞을 덮고 지나간다.
# 빛은 모으기만 한다. 셰이더로 넘기는 일은 방의 층(FxLayer)이 한 프레임에 한 번만 한다.
class Back extends FxLayer:
	func _init() -> void:
		super()
		name = "FxBehindTrain"
		process_priority = -1

	func _channel(id: int) -> _Channel:
		var c: _Channel = super(id)
		c.node.z_index = 0
		return c

	func _process(delta: float) -> void:
		for li in range(_live.size() - 1, -1, -1):
			var c: _Channel = _live[li]
			for i in range(c.n - 1, -1, -1):
				c.age[i] += delta
				if c.age[i] >= c.life:
					c.drop(i)
			for k in c.n:
				c.write(k, global_position)
				if FxLight.OF.has(c.id):
					FxLight.from_effect(c.id, c.where(k), c.age[k], c.scl[k], c.col[k])
			c.mm.visible_instance_count = c.n
			if c.n == 0:
				c.node.visible = false
				_live.remove_at(li)

# 화면에 보이는 앞얼굴에 붙어 다니는 점. 부딪힌 순간의 불꽃을 여기에 매단다. 이펙트 층보다 먼저 옮겨야 불꽃이 앞얼굴에 뒤처지지 않는다.
class Nose extends Node2D:
	var train: CutTrain = null

	func _init() -> void:
		process_priority = -2
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	func _process(_delta: float) -> void:
		global_position = Vector2(train.nose_x(), train.ground())

# parked 를 주면 거기에 서 있다. 열차에 올라탄 자리나 하역장에서 다시 시작할 때 쓴다. 몸을 붙이기 전에 자리를 정해야 한다.
# 붙인 다음에 옮기면 물리 엔진이 그 거리를 한 틱의 속도로 읽어, 지붕에 선 요원을 방 끝까지 밀어 버린다.
func setup(s: CutStage, parked: float = INF, how: int = S.WAIT) -> void:
	stage = s
	add_to_group("cut_train")
	process_physics_priority = -10       # 요원보다 먼저 옮긴다
	z_index = 1
	if not is_inf(parked):
		x = parked
		stop_x = parked
		ours = true
		_go(how)
	_place()
	body = CutRoof.of(LONG, TALL, STAIR)
	body.hold(0 if is_inf(parked) else 2)
	add_child(body)
	_art = TrainArt.make(CARS, HALF)
	if _art != null:
		add_child(_art)
		_art.hook("train_step", STAIR.x)
		_art.visible = st >= S.WAIT
	_light = Fx.canvas(self, _draw_light, 1)
	_dawn = Fx.canvas(s.host, _draw_dawn, -2)
	_back = Back.new()
	s.host.add_child(_back)
	_nose = Nose.new()
	_nose.train = self
	s.host.add_child(_nose)
	s.host.child_entered_tree.connect(_on_child)

# 불을 끄고 서 있는다. 올라타도 떠나지 않는다.
func sleep() -> void:
	lit = 0.0
	_go(S.DONE)
	_glow(0.0)

# 불을 켜고 요원이 올라타기를 기다린다.
func wake() -> void:
	_go(S.WAIT)
	create_tween().tween_method(_glow, lit, 1.0, 0.5)

func _glow(k: float) -> void:
	lit = k
	if _art != null:
		_art.power = k

# 지금 하는 일의 이름. 봇이 이 이름으로 가려 움직인다(scripts/BotRail.gd).
func phase() -> String:
	return str(S.keys()[st])

func ground() -> float:
	return stage.host.GROUND_Y

func roof() -> float:
	return ground() - TALL

func front() -> float:
	return x + HALF - (0.0 if is_inf(_brink) else SPANS[_first()].x)

func tail() -> float:
	return x + HALF - SPANS[left - 1].y

# 선로가 끊긴 자리. 봇이 묻는다.
func brink() -> float:
	return _brink

# 아직 선로에 있는 맨 앞 칸.
func _first() -> int:
	for i in left:
		if _tips[i] < 0.0:
			return i
	return left - 1

# 달려가는 쪽
func way() -> float:
	return -1.0 if v < 0.0 else 1.0

# 화면에 보이는 앞얼굴의 자리. 물리 틱 사이에서는 판정의 자리가 화면보다 앞서 있다.
func nose_x() -> float:
	return (_art.shown() if _art != null else x) + HALF * way()

func _place() -> void:
	global_position = Vector2(x, ground())
	visible = st != S.AWAY and st != S.WARN

func _go(to: int) -> void:
	st = to
	t = 0.0

# ─── 부르는 일 ───

# 옛 VEIL 이 부른다.
func warn() -> void:
	_go(S.WARN)
	SfxPlayer.play("train_near")

# 옛 VEIL 의 열차가 나타나는 자리. 선로의 문이 있으면 늘 그 뒤에서 나온다.
func _start() -> float:
	var door: float = stage.mouth()
	return stage.view_x().y + 700.0 if is_inf(door) else maxf(stage.view_x().y + 700.0, door + 300.0)

# VEIL 이 부른다. 왼쪽 화면 밖에서 들어와 at 에 가운데를 맞춰 선다.
func call_ours(at: float) -> void:
	ours = true
	stop_x = at
	v = COME_V
	x = minf(stage.view_x().x - HALF - 260.0, at - 1500.0)
	_hit.clear()
	_go(S.COME)
	_jump()
	_face(1.0)
	SfxPlayer.play("train_call")         # VEIL 은 열차가 온다고 경적으로 알린다. 옛 VEIL 의 열차에는 경적이 없다

# 왼쪽에서 들어올 수 없는 방에서는 앞에서 뒷걸음으로 온다. 오른쪽 화면 밖에서 들어와 at 에 서고, 꼬리가 요원 앞에 닿는다.
func back_in(at: float) -> void:
	call_ours(at)
	_backs = true
	v = -COME_V
	x = maxf(stage.view_x().y + HALF + 260.0, at + 1500.0)
	_jump()

# 옛 VEIL 이 달리는 열차를 도로 붙잡아 at 에 세운다.
func grab(at: float) -> void:
	ours = false
	stop_x = at
	_go(S.GRAB)
	SfxPlayer.play("train_grab")

# VEIL 이 되찾는다.
func win_back() -> void:
	ours = true
	_go(S.RIDE)

# at 에 천천히 선다. 더 가지 않는다.
func halt(at: float) -> void:
	stop_x = at
	_go(S.HALT)

func _jump() -> void:
	_place()
	reset_physics_interpolation()
	body.reset_physics_interpolation()

func _face(way: float) -> void:
	_backs = false
	if _art != null:
		_art.whole()
		_art.scale = Vector2(way, 1.0)
		_art.visible = true
		_art.reset_physics_interpolation()

# ─── 매 틱 ───

func _physics_process(delta: float) -> void:
	t += delta
	if stage.falling and st != S.RUSH:
		body.step = Vector2.ZERO
		return
	var was: float = x
	match st:
		S.WARN:
			if t >= WARN:
				_hit.clear()
				v = -RUSH_V
				x = _start() + HALF
				was = x
				_go(S.RUSH)
				_jump()
				_face(-1.0)
				SfxPlayer.play("train_pass")
		S.RUSH:
			x += v * delta
			_strike_agent(was)
			if x < maxf(stage.view_x().x - 900.0, stage.line_from()) - HALF:
				_go(S.AWAY)
				stage.on_passed()
		S.COME:
			_drive_to(maxf(stop_x, _agent_behind()) if _backs else minf(stop_x, _agent_ahead()), COME_V, 900.0, delta)
			_stuck = _stuck + delta if absf(v) < 5.0 else 0.0
			if absf(stop_x - x) < 1.5 or _stuck > 0.4:
				v = 0.0
				_go(S.WAIT)
				SfxPlayer.play("train_stop")
				stage.on_stopped()
		S.WAIT:
			_on_t = _on_t + delta if aboard else 0.0
			if _on_t >= BOARD:
				_go(S.RIDE)
				stage.on_depart()
			elif not aboard and (maxf(stop_x, _agent_behind()) < x - 40.0 if _backs else minf(stop_x, _agent_ahead()) > x + 40.0):      # 선로에 내려와 있던 요원이 비켰다. 서려던 자리까지 마저 간다
				_stuck = 0.0
				_go(S.COME)
		S.RIDE:
			if aboard or stage.leaves():
				v = move_toward(v, pace, (PUSH if v < pace else BRAKE if pace == RIDE_V else LAST) * delta)
				x += v * delta
				_scoop()
			else:
				_wait_for_agent(delta)
		S.GRAB:
			_drive_to(stop_x, RIDE_V, PUSH, delta)
		S.HALT:
			_drive_to(stop_x, RIDE_V, PUSH, delta, LAST)
			if absf(x - stop_x) < 0.5:
				_go(S.DONE)
				SfxPlayer.play("train_stop")
				stage.on_arrived()
		S.FALL:
			x += v * delta
			_topple(delta)
	body.step = Vector2(x - was, 0.0)
	body.hold(0 if st <= S.RUSH or (st == S.COME and absf(v) > 700.0) else 2 if aboard or absf(v) < 60.0 else 1)
	if x != was:
		_strike_foes(was)
		_strike_boxes(was)
		_wheels(delta)
	_place()
	_carry(body.step.x)

# at 까지 가서 선다. 멀면 top 까지 빨라지고, 가까워지면 멈출 수 있는 만큼으로 늦춘다.
func _drive_to(at: float, top: float, push: float, delta: float, brake: float = BRAKE) -> void:
	var left: float = at - x
	var may: float = sqrt(2.0 * brake * absf(left))
	v = move_toward(v, clampf(signf(left) * top, -may, may), (push if absf(v) < may else brake * 1.6) * delta)
	if absf(left) <= absf(v * delta):
		x = at
		v = 0.0
	else:
		x += v * delta

# 요원이 선로에 서 있으면 그 앞까지만 간다.
func _agent_ahead() -> float:
	var p: Player = stage.agent()
	if p.global_position.y < roof() + 6.0 or p.global_position.x < tail():
		return INF
	return maxf(x, p.global_position.x - HALF - 74.0)

# 뒷걸음으로 오는 동안 요원이 선로에 서 있으면 꼬리의 발판이 닿기 전까지만 온다.
func _agent_behind() -> float:
	var p: Player = stage.agent()
	if p.global_position.y < roof() + 6.0 or p.global_position.x > front():
		return -INF
	return minf(x, p.global_position.x + HALF + STAIR.x + 74.0)

# 요원이 열차에서 떨어졌다. 부드럽게 멈춰 서고, 요원이 FAR 보다 멀어졌을 때만 다시 오를 수 있는 데까지 따라간다.
# 요원이 움직일 때마다 조금씩 따라 움직이면 열차가 움찔거리는 것으로 보인다는 지적을 받았다(2026-12-27).
func _wait_for_agent(delta: float) -> void:
	var px: float = stage.agent().global_position.x
	if px > front() + FAR:
		_follow = maxf(x, px - HALF - 74.0)
	elif px < tail() - FAR:
		_follow = minf(x, px + (x - tail()) + STAIR.x + 34.0)
	if is_inf(_follow):
		var room: float = maxf(px - front() - 40.0, 1.0)      # 앞에 떨어진 요원을 치기 전에 선다
		v = move_toward(v, 0.0, maxf(SOFT, v * v * 0.5 / room if px > front() and v > 0.0 else 0.0) * delta)
		x += v * delta
		return
	_drive_to(_follow, 420.0, 500.0, delta, SOFT)
	if absf(_follow - x) < 1.0:
		_follow = INF

# 달리는 열차의 바로 앞에 떨어진 요원은 치여서 지붕으로 튕겨 올라온다.
func _scoop() -> void:
	var p: Player = stage.agent()
	var lead: float = front() if v > 0.0 else tail()      # 되돌아 나가는 열차는 꼬리가 앞장선다(CutHome)
	var past: float = (p.global_position.x - lead) * way()
	if aboard or p.clear_protect or absf(v) < 60.0 or p.global_position.y < roof() + 6.0 or past < -120.0 or past > 10.0 + (STAIR.x if v < 0.0 else 0.0):
		return
	SfxPlayer.play_at("train_slam", p.global_position)
	p.take_hit(1, false, "열차")
	p.global_position = Vector2(lead - 70.0 * way(), roof() - 2.0)
	p.velocity = Vector2(0.0, -420.0)
	p.reset_physics_interpolation()
	aboard = true
	stage.quake(6.0, 0.2)

# ─── 칸을 잃는 일 ───

# 무너지는 벽의 앞이 edge 까지 왔다. 그 속으로 다 들어간 칸을 맨 뒤부터 떼어 내고, 이번에 잃은 수를 준다. 앞머리는 남긴다.
# 칸이 묻히는 동안에는 뒤가 눌려 앞쪽 연결부를 축으로 기운다. 요원이 설 수 있는 데는 벽의 앞이라 기운 만큼이 거의 0 이다.
func lose(edge: float) -> int:
	var was: int = left
	while left > 1 and x + HALF - SPANS[left - 1].x < edge - 6.0:
		left -= 1
		if _art != null:
			_art.drop(left)
	if left != was or edge > tail() - CaveIn.FOOT:              # 무너진 돌에 묻힌 만큼은 밟을 지붕이 없다
		body.trim(maxf(tail(), edge) - (x - HALF), 0.0, clampf(edge + CaveIn.FOOT - tail(), 0.0, CaveIn.FOOT))
	if _art != null and left > 1 and is_inf(_brink):
		var one: Vector2 = SPANS[left - 1]
		_art.tilt(left - 1, 0.045 * smoothstep(0.0, 1.0, (edge - tail()) / (one.y - one.x)))
	return was - left

# 달려오던 열차가 edge 에서 벽에 처박힌다. 그 속으로 다 들어간 칸의 수를 준다. 지붕에 탄 사람이 없으므로 그림만 거둔다.
func bury(edge: float) -> int:
	var n: int = 0
	while n < SPANS.size() and x - HALF + SPANS[n].y < edge - 6.0:
		if _art != null:
			_art.drop(n)
		n += 1
	if _art != null and n > 0:
		_art.power = 0.0
	return n

# 선로가 edge 에서 끊겼다. 칸이 하나씩 그 너머로 고꾸라져 떨어진다.
func plunge(edge: float) -> void:
	_brink = edge
	_go(S.FALL)

const TIP_G: float = 1400.0

# 칸의 가운데가 끊긴 자리를 넘으면 그 칸의 지붕은 더 딛지 못한다. 뒷바퀴가 레일에 걸려 있는 동안 앞이 숙여지고, 다 빠져나가면 떨어진다.
func _topple(delta: float) -> void:
	for i in left:
		var one: Vector2 = SPANS[i]
		var half: float = (one.y - one.x) * 0.5
		var mid: float = x + HALF - (one.x + one.y) * 0.5
		if _tips[i] < 0.0:
			if mid < _brink:
				continue
			_tips[i] = 0.0
			for bits in get_children():          # 지붕에 얹혀 있던 돌조각도 함께 떨어진다
				if bits is FallArt.Bits:
					(bits as FallArt.Bits).spill(mid - half, mid + half)
			body.trim(tail() - (x - HALF), one.y)
			SfxPlayer.play_at("panel_fall", Vector2(_brink, ground()), -2.0, 0.8)
			stage.quake(4.0, 0.25)
		_tips[i] += delta
		if _art == null:
			continue
		var over: float = clampf((mid - _brink) / half, 0.0, 1.0)      # 뒷바퀴가 끊긴 자리에 닿기까지
		var free: float = maxf(0.0, _tips[i] - half / maxf(v, 60.0))
		var lean: float = 0.42 * over * over + 1.5 * free
		var pin := Vector2(mid - half, ground() + 0.5 * TIP_G * free * free)
		_art.pose(i, pin + Vector2(half, 0.0).rotated(lean) - Vector2(x, ground()), lean)
	if _tips[left - 1] > 1.2:
		_go(S.AWAY)
		stage.on_fallen()

# ─── 치는 일 ───

# wide 는 몸의 반폭이다. 막 출발해 느리게 나아가는 열차가 앞에 선 사람의 몸에 반쯤 파묻힌 채로 밀고 가지 않게 한다.
func _in_way(at: Vector2, was: float, wide: float = 0.0) -> bool:
	return at.y > roof() + 6.0 and at.x > minf(x, was) - HALF - wide and at.x < maxf(x, was) + HALF + wide

func _strike_foes(was: float) -> void:
	for e in stage.foes():
		var id: int = e.get_instance_id()
		if _hit.has(id) or e.harmless or not _in_way(e.global_position, was, 13.0):
			continue
		if absf(v) < 60.0:
			continue
		if st == S.RUSH and (is_inf(stage.mouth()) or e.global_position.x > stage.mouth()) and not e.on_screen():
			continue                         # 선로의 문 너머, 화면 밖에 선 경비는 VEIL 이 부른 열차의 몫으로 남겨 둔다. 문이 없는 방에서는 화면 밖이면 어디서나 그렇다
		if _hit.is_empty():                  # 한 번 지나가는 동안 여럿을 쳐도 부딪히는 소리는 처음 한 번만 낸다
			SfxPlayer.play_at("train_slam", e.global_position)
		_hit[id] = true
		var rig: ActorRig = e.visual as ActorRig
		if _art != null and rig != null:
			rig.flung = Flung.new(_art, x, e.global_position.x, absf(v), ActorRig.FLUNG_PACE)
		var tall: float = e.global_position.y - ground() - 34.0
		behind(func() -> void:
			Fx.shockwave(stage.host, e.global_position + Vector2(0.0, -30.0), 90.0)
			CutStage.strike(e, 99, 0, ours))      # 0 은 방패가 막지 못한다는 뜻이다
		clash(tall, 2.1)
		stage.quake(7.0, 0.2)

# 선로에 떨어져 있던 배전함과 뚜껑을 친다.
func _strike_boxes(was: float) -> void:
	if absf(v) < 60.0:
		return
	for b in stage.boxes:
		for one: Array in b.loose():
			var r: Rect2 = one[1]
			var near := Vector2(r.position.x if v > 0.0 else r.end.x, r.get_center().y)      # 먼저 닿는 쪽
			if not _in_way(near, was):
				continue
			b.smash(int(one[0]), v, (Depth.eye(self).x - x - HALF * way()) * way() > 0.0)
			behind(func() -> void:
				Fx.shards(stage.host, near + Vector2(0.0, -20.0), Color(0.46, 0.48, 0.54), 1.5))
			clash(r.get_center().y - ground(), 2.4 if int(one[0]) == 0 else 1.5)
			stage.quake(3.0, 0.14)

# work 가 띄우는 이펙트를 열차보다 뒤에 그린다. 적이 쓰러지며 터지는 불은 적의 스크립트가 띄우므로, 그동안 방의 이펙트 층을 바꿔 둔다.
func behind(work: Callable) -> void:
	var layer: WeakRef = Fx._layer_ref
	var host: int = Fx._layer_host
	Fx._layer_ref = weakref(_back)
	Fx._layer_host = stage.host.get_instance_id()
	work.call()
	Fx._layer_ref = layer
	Fx._layer_host = host

# 앞얼굴에서 튀는 짧은 불꽃. 열차와 함께 나아간다. up 은 바닥에서 잰 높이(음수)다.
func clash(up: float, scl: float) -> void:
	var l: FxLayer = Fx.layer(stage.host)
	if l != null:
		l.spawn(FxRecipes.R.HIT_METAL, Vector2(0.0, up), scl, Vector2(way(), -0.8).angle(), Color.WHITE, FxLayer.NO_GROUND, _nose)

func _strike_agent(was: float) -> void:
	var p: Player = stage.agent()
	if _hit.has(0) or p.clear_protect or not _in_way(p.global_position, was):
		return
	SfxPlayer.play_at("train_slam", p.global_position)
	_hit[0] = true
	var push: float = TrainHazard.KNOCKBACK_X * clampf((p.global_position.x - stage.line_from() - 110.0) / 200.0, 0.0, 1.0)      # 무너지는 벽 속으로는 밀어 넣지 않는다
	p.apply_knockback(Vector2(signf(v) * push, TrainHazard.KNOCKBACK_Y), 0.28)
	p.take_hit(2, false, "열차")
	if _art != null:
		p.flung = Flung.new(_art, x, p.global_position.x, absf(v), push)

# ─── 태우는 일 ───

# 지금 지붕이나 꼬리 발판을 딛고 있는가.
func _stands(p: Player) -> bool:
	if not p.is_on_floor() or p.global_position.x < tail() - STAIR.x - 8.0 or p.global_position.x > front() + 14.0:
		return false
	return absf(p.global_position.y - roof()) < 8.0 or (absf(p.global_position.y - ground() + STAIR.y) < 8.0 and p.global_position.x < tail() + 6.0)

func _carry(dx: float) -> void:
	var p: Player = stage.agent()
	if st < S.COME:
		aboard = false
		return
	if p.is_on_floor():
		aboard = _stands(p)
	elif aboard and st != S.FALL and (p.global_position.y > roof() + 70.0 or p.global_position.x < tail() - 150.0 or p.global_position.x > front() + 150.0):
		aboard = false
	if aboard and not p.is_on_floor():
		p.global_position.x += dx
	p.z_index = z_index + 1 if p.global_position.y < roof() + 40.0 else 2
	for e in stage.foes():
		if e.global_position.x > tail() - 30.0 and e.global_position.x < front() + 30.0 and absf(e.global_position.y - roof()) < 110.0 and e.is_on_floor():
			e.origin_x += dx
			e.home.x += dx

# 다리에 서 있던 경비가 지붕으로 뛰어내린다. drops 는 [적, 요원보다 이만큼 앞에 내려선다] 의 목록이고, 뛰어내린 것은 거기서 빠진다.
func let_drop(drops: Array, p: Player) -> void:
	for d: Array in drops.duplicate():
		if not is_instance_valid(d[0]) or (d[0] as Enemy).dead:      # 이미 치워진 것은 Enemy 로 받는 것만으로도 오류가 난다
			drops.erase(d)
			continue
		var e: Enemy = d[0]
		if (e.global_position.x - p.global_position.x) * way() < absf(v) * 0.45 + float(d[1]):
			drops.erase(d)
			e.post = false
			e.senses.rouse()
			e.collision_mask = 0
			e.velocity.y = 40.0
			_catch(e)

# 다리를 뚫고 내려선 다음 다시 바닥을 딛게 한다.
func _catch(e: Enemy) -> void:
	if await stage.rest(0.24) and is_instance_valid(e):
		e.collision_mask = 1

# 요원을 태운 채 제동하고 있는가.
func slowing() -> bool:
	return st == S.RIDE and pace < RIDE_V and v > pace + 5.0

func riding() -> bool:
	return absf(v) > 60.0 and st >= S.RIDE

# 지붕에서 쏜 총알은 열차와 함께 나아간다. 그래야 땅에서 쏠 때와 같은 빠르기로 보인다. 지붕에서 쓰러진 적이 남긴 구슬과 회복 조각도 뒤로 날아가지 않는다.
func _on_child(n: Node) -> void:
	if not riding():
		return
	if (n is Bullet and aboard) or n is EnemyBullet or n is HealShard or n.get_script() == StageRewards.EXP_ORB:
		_ride_along.call_deferred(n)

func _ride_along(n: Node2D) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	if not n is Bullet and (absf(n.global_position.y - roof()) > 90.0 or n.global_position.x < tail() or n.global_position.x > front()):
		return
	_shots.append(n)

func _process(delta: float) -> void:
	for i in range(_shots.size() - 1, -1, -1):
		if not is_instance_valid(_shots[i]) or _shots[i].is_queued_for_deletion():
			_shots.remove_at(i)
		else:
			_shots[i].position.x += v * delta
	_light.queue_redraw()
	_herald()
	if _art == null:
		queue_redraw()
	else:
		_art.clear = maxf(0.0, stage.line_end() - front()) if v >= 0.0 else INF      # 전조등의 빛은 앞을 막아선 것에서 끊긴다

# ─── 그림 ───

# 옛 VEIL 의 열차는 경적을 울리지 않는다. 그 대신 전조등의 빛이 레일과 벽을 타고 먼저 와서, 어느 쪽에서 오는지가 열차보다 먼저 보인다.
# 선로의 문은 이 빛을 막고 있다가 열리는 만큼 놓아준다. 그래서 문의 왼쪽은 문이 열리면서 서서히 밝아진다.
func _herald() -> void:
	var was: float = _dawn_k
	_dawn_k = 0.0
	if st == S.WARN or st == S.RUSH:
		_dawn_x = stage.view_x().y
		_dawn_gate = clampf(stage.mouth_open() * 1.6, 0.0, 1.0)
		var gap: float = (nose_x() if st == S.RUSH else _start() + RUSH_V * (WARN - t)) - _dawn_x
		_dawn_k = smoothstep(RUSH_V * HERALD, 0.0, gap) if gap > 0.0 else clampf(1.0 + gap / 500.0, 0.0, 1.0)
		if _dawn_x < stage.mouth():
			_dawn_k *= _dawn_gate
		FxLight.hold(Vector2(_dawn_x - 20.0, ground() - 74.0), TrainArt.GLARE, 1.5 * _dawn_k, _spill(320.0 + 560.0 * _dawn_k), 90.0)
		if gap < 0.0:
			FxLight.hold(Vector2(nose_x() - 150.0, ground() - 60.0), TrainArt.GLARE, 1.5, 520.0, 80.0)
		else:
			stage.quake(0.4 + 1.0 * _dawn_k, 0.12)
	if _dawn_k > 0.0 or was > 0.0:
		_dawn.queue_redraw()

# 화면 끝에서 far 만큼 번지는 빛이 정말로 닿는 거리. 닫힌 문이 화면 안에 있으면 그 앞에서 멈춘다.
func _spill(far: float) -> float:
	var stop: float = _dawn_x - stage.mouth()
	return far if stop <= 0.0 else lerpf(minf(stop, far), far, _dawn_gate)

# 두 레일을 따라 번지는 빛과, 굴의 먼지에 어린 빛
func _draw_dawn(ci: Node2D) -> void:
	if _dawn_k <= 0.0:
		return
	var c: Color = TrainArt.GLARE
	var eye: Vector2 = Depth.eye(self)
	var mid: float = float(BakedRoom.live.track().get("z", 0.0)) if BakedRoom.live != null else 0.0
	var early: float = sqrt(_dawn_k)             # 레일이 벽보다 먼저 빛난다
	var door: float = stage.mouth()
	var from: float = _dawn_x + 40.0
	var long: float = 200.0 + 760.0 * early
	var cuts: Array[float] = []                  # 빛줄기를 나누는 자리. 문의 줄에서 한 번 더 나눈다
	for i in 7:
		cuts.append(from - long * float(i) / 6.0)
	if door < from and door > from - long:
		cuts.append(door)
		cuts.sort()
		cuts.reverse()
	for s: float in [-1.0, 1.0]:
		var back: float = -(mid + GAUGE * s)
		for i in cuts.size() - 1:
			var a: Vector2 = Depth.seen(Vector2(cuts[i], ground() - RAIL), back, eye)
			var b: Vector2 = Depth.seen(Vector2(cuts[i + 1], ground() - RAIL), back, eye)
			var past: float = _dawn_gate if from > door and cuts[i] <= door else 1.0
			var k0: float = pow(1.0 - (from - cuts[i]) / long, 2.2) * early * past
			var k1: float = pow(maxf(0.0, 1.0 - (from - cuts[i + 1]) / long), 2.2) * early * past
			_streak(ci, a, b, 7.0, Color(c, 0.22 * k0), Color(c, 0.22 * k1), 0.0)
			_streak(ci, a, b, 1.6, Color(c, 0.90 * k0), Color(c, 0.90 * k1), 0.6)
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(from, ground() - 62.0), Vector2(_spill(200.0 + 420.0 * _dawn_k), 96.0), Color(c, 0.34 * _dawn_k))

# a 에서 b 까지의 빛줄기. 가운데에서 half 만큼 떨어진 위아래 끝은 rim 배로 어둡다.
static func _streak(ci: Node2D, a: Vector2, b: Vector2, half: float, ca: Color, cb: Color, rim: float) -> void:
	var n := Vector2(0.0, half)
	var ra := Color(ca, ca.a * rim)
	var rb := Color(cb, cb.a * rim)
	ci.draw_polygon(PackedVector2Array([a - n, b - n, b, a]), PackedColorArray([ra, rb, cb, ca]))
	ci.draw_polygon(PackedVector2Array([a, b, b + n, a + n]), PackedColorArray([ca, cb, rb, ra]))

func _wheels(delta: float) -> void:
	_spark -= absf(v) * delta
	if _spark > 0.0:
		return
	var braking: bool = st == S.HALT or st == S.GRAB or (st == S.COME and absf(v) < COME_V * 0.9) or slowing()
	_spark = 60.0 if braking else 300.0
	for i in (3 if braking else 1):
		var at := Vector2(randf_range(tail() + 30.0, front() - 30.0), ground() - 4.0)
		if absf(at.x - stage.agent().global_position.x) < 900.0:
			Fx.spark_shower(stage.host, at, 0.9 if braking else 0.55)

func _draw() -> void:
	if _art != null:
		return
	var lost: float = tail() - (x - HALF)
	var r := Rect2(-HALF + lost, -TALL, LONG - lost, TALL - 12.0)
	draw_rect(r, Color(0.16, 0.175, 0.21))
	draw_rect(Rect2(-HALF + lost, -TALL, LONG - lost, 5.0), Color(0.46, 0.50, 0.58))
	for i in range(1 + CARS.size() - left, 5):
		draw_line(Vector2(-HALF + 170.0 * float(i), -TALL), Vector2(-HALF + 170.0 * float(i), -14.0), Color(0.05, 0.05, 0.06), 6.0)
	if left == CARS.size():
		draw_rect(Rect2(-HALF - STAIR.x, -STAIR.y, STAIR.x, 6.0), Color(0.46, 0.50, 0.58))

func _draw_light(ci: Node2D) -> void:
	if not visible:
		return
	var c: Color = TrainArt.GLARE if by_hand else CutCable.CYAN if ours else CutCable.VIOLET
	if st == S.FALL:
		return
	Fx.thread(ci, Vector2(tail() - x + 6.0, -20.0), Vector2(HALF - 6.0, -20.0), 5.0, Color(c.r, c.g, c.b, 0.75 * lit), 1.4)
