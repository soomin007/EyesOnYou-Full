class_name FinalGun
extends FinalWork

# 포탑. 방의 위 구석에서 요원을 찾아 겨누고 잇달아 갈긴다. 막 3 제어 회랑에서 배운 것이다.
# 보이는 것만 쏜다. 총구에서 요원까지 트인 채로 AIM 이 지나야 여섯 발이 나가고, 그 전에 발판 뒤로 숨으면 겨눔이 깨진다.
# 숨은 동안에는 흐린 겨눔 줄이 발판에 막힌 채로 요원을 따라다닌다. 줄이 끊긴 발판 뒤가 몸을 숨길 자리다.
# 총구가 수평보다 위로는 거의 들리지 않아서 맨 위 발판은 겨누지 못한다. 거기 올라서면 포탑의 몸통이 총구 앞에 있다.
# VEIL 이 이어받으면 케이블을 쥐었던 팔을 찾아 겨눈다. 팔은 이리로 오지 않고 달아난다(FinalHand 의 FLEE).
# 요원이 끊은 포탑이면 총열은 늘어진 채로 있고, 플러그가 뽑힌 자리에서 튄 전기가 케이블을 타고 달아나는 팔을 따라간다.

const SEAT: Vector2 = Vector2(60.0, FinalStage.TOP - FinalStage.GUN)
const AIM: float = 0.62                  # 요원이 보이기 시작해서 쏘기까지
const LOCK: float = 0.20                 # 그 끝에 총구가 멈추는 시간
const HUNT: float = 5.4                  # 요원을 찾아다니는 시간. 바닥에서 맨 위 발판까지 올라가 플러그를 쏠 수 있을 만큼 길다
const BREATH: float = 0.70               # 한 번 갈긴 다음 다시 겨누기까지. 이 틈에 자리를 옮길 수 있다
const SHOTS: int = 6
const EVERY: float = 0.08
const FAST: float = 540.0
const LEAST: float = 0.21                # 내려다보는 가장 작은 각(라디안). 12도
const MOST: float = 1.40
const LONG: float = 46.0                 # 축에서 총구까지
const SLIT: float = 4.0                  # 총알의 반 너비보다 조금 넓다. 이만큼 벌린 두 줄이 모두 트여야 보이는 것으로 친다
const LIMP_T: float = 0.29               # 케이블이 뽑힌 총열이 늘어져 있는 시간. 그 끝에 VEIL 의 빛이 닿는다(FinalStage._reach)
const TURN_T: float = 0.70               # 케이블이 뽑힌 뒤 VEIL 이 팔을 겨누어 쏘기까지

var lean: Array[float] = [0.35, 0.35]    # 포탑마다 수평에서 숙인 각. 음수면 위를 본다
var line_k: float = 0.0                  # 겨눔 줄의 세기(0~1)
var eye: float = 0.0                     # 요원을 보고 겨눈 시간. 가려지면 처음부터 다시 잰다. 음수면 갈긴 다음의 숨을 고르는 중이다
var locked: bool = false                 # 총구가 멈췄다. 이제 숨어도 쏜다
var burst: float = -1.0                  # 쏘기 시작한 뒤로 흐른 시간. 음수면 쏘고 있지 않다
var rounds: int = 0                      # 이번에 갈긴 횟수
var _seats: Array[FinalKnot] = []
var _shot: int = 0
var _face_t: float = 0.0                 # VEIL 이 갈기는 남은 시간
var _face_at: Vector2 = Vector2.ZERO
var _face_side: int = -1
var _woke: bool = false                  # VEIL 이 이어받아 총열을 들었다
var _tube: Array[Node2D] = []            # 구운 그림. 총열과 몸통
var _case: Array[Node2D] = []
var _kick: Array[float] = [0.0, 0.0]     # 쏠 때 총열이 물러난 정도(0~1)
var _light: Node2D = null
var _aim: int = 0                        # 겨누는 소리의 번호. 겨눔이 깨지면 소리도 멎는다

func build() -> void:
	lead = 1.05
	span = HUNT
	tail = 0.9
	bite = 0.30
	after = 0.9
	aims = true
	for s: float in [-1.0, 1.0]:
		var k := FinalKnot.of(Vector2(48.0, 46.0))
		k.position = SEAT if s < 0.0 else Vector2(1280.0 - SEAT.x, SEAT.y)
		add_child(k)
		_seats.append(k)
		var end: String = "_l" if s < 0.0 else "_r"
		var tube: Node2D = bit("gun_barrel" + end, k.position, -5)
		if tube != null:
			_tube.append(tube)
			_case.append(bit("gun_body" + end, k.position, -5))
	_light = Fx.canvas(self, _paint, 3)

func knot_of(which: int) -> FinalKnot:
	return _seats[0 if which < 0 else 1]

func _i() -> int:
	return 0 if side < 0 else 1

# 총구의 자리와 방향.
func barrel(i: int) -> Array[Vector2]:
	var dir := Vector2(cos(lean[i]) * (1.0 if i == 0 else -1.0), sin(lean[i]))
	return [_seats[i].position + dir * LONG, dir]

# 요원의 가슴. 포탑이 찾는 자리다.
func _chest() -> Vector2:
	return stage.feet() + Vector2(0.0, -28.0)

# i 번 포탑의 축에서 at 을 보는 각. 양수면 내려다본다.
func _angle(i: int, at: Vector2) -> float:
	var d: Vector2 = at - _seats[i].position
	return atan2(d.y, absf(d.x))

# which 쪽 포탑에서 요원까지 트여 있는가. 총구가 들리지 않는 맨 위 발판과, 발판이나 추의 뒤는 보이지 않는다.
func can_see(which: int) -> bool:
	var i: int = 0 if which < 0 else 1
	var a: float = _angle(i, _chest())
	if a < LEAST or a > MOST:
		return false
	var dir: Vector2 = _seats[i].position.direction_to(_chest())
	for k: float in [-SLIT, SLIT]:
		var by: Vector2 = dir.orthogonal() * k
		var q := PhysicsRayQueryParameters2D.create(_seats[i].position + dir * LONG + by, _chest() + by, 1)
		if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			return false
	return true

func _track(rate: float, delta: float) -> void:
	lean[_i()] = lerp_angle(lean[_i()], clampf(_angle(_i(), _chest()), LEAST, MOST), 1.0 - exp(-rate * delta))

# 전기가 닿으면 총구를 요원 쪽으로 돌리고 흐린 겨눔 줄을 켠다. 아직 겨누지는 않는다.
func warn(_k: float, delta: float) -> void:
	_track(6.0, delta)
	line_k = move_toward(line_k, 1.0 if t >= FLOW else 0.0, delta * 5.0)

func go() -> void:
	_shot = 0
	rounds = 0
	_lose()

func act(delta: float) -> void:
	line_k = move_toward(line_k, 0.0 if burst >= 0.0 else 1.0, delta * (30.0 if burst >= 0.0 else 9.0))
	if eye > 0.0:                             # 겨누기 시작한 것은 마저 쏜다
		t = minf(t, span - 0.05)
	if burst >= 0.0:
		burst += delta
		while _shot < mini(int(burst / EVERY) + 1, SHOTS):
			_shot += 1
			_shoot(_i(), false)
		if burst >= float(SHOTS) * EVERY:
			rounds += 1
			_lose()
			eye = -BREATH
		return
	if not locked:
		_track(11.0, delta)
		if eye < 0.0:
			eye = minf(eye + delta, 0.0)
			return
		if not can_see(side) or absf(angle_difference(lean[_i()], _angle(_i(), _chest()))) > (0.30 if eye > 0.0 else 0.14):
			_lose()
			return
		if eye == 0.0:
			if t > span - AIM:                # 끝날 때가 되었다. 새로 겨누지 않는다
				return
			_aim = SfxPlayer.play_at("turret_aim", _seats[_i()].position, 3.0 if rounds == 0 else 1.0)      # 이 소리는 총구가 멈추는 때에 착 물리고 쏘는 때에 멎는다
	eye += delta
	locked = eye >= AIM - LOCK
	if eye >= AIM:
		burst = 0.0
		_shot = 1
		_shoot(_i(), false)

# 겨눔이 깨졌거나 다 쐈다. 처음부터 다시 겨눈다.
func _lose() -> void:
	if eye > 0.0 and burst < 0.0:
		SfxPlayer.hush(_aim)
	eye = 0.0
	locked = false
	burst = -1.0
	_shot = 0

# 겨눔 줄이 닿는 곳. 발판에 막히면 거기서 끝난다.
func _reach(from: Vector2, dir: Vector2) -> Vector2:
	var to: Vector2 = from + dir * 1400.0
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, 1))
	return hit["position"] if not hit.is_empty() else to

func _shoot(i: int, mine: bool) -> void:
	var b: Array[Vector2] = barrel(i)
	_kick[i] = 1.0
	if not mine or _shot % 2 == 1:           # VEIL 은 0.055초마다 쏘므로 한 발 걸러 소리를 낸다. 모두 내면 다른 소리의 자리를 빼앗는다
		SfxPlayer.play_at("gun_ours" if mine else "enemy_patrol_fire", b[0], 3.0 if mine else 0.0, 1.0, "turret_fire")
	Fx.muzzle(stage.host, b[0], b[1], CYAN if mine else Fx.ENEMY_SHOT, 1.2 if mine else 1.0)
	if mine:
		var to: Vector2 = _face_at + Vector2(float(_shot % 5) * 11.0 - 22.0, float(_shot % 3) * 12.0 - 12.0)
		Fx.tracer(stage.host, b[0], to, CYAN)
		if st == S.STRIKE and not _bitten:
			hand.flinch = 1.0
			Fx.hit_sparks(stage.host, to, side)
		return
	var e := EnemyBullet.new()
	e.velocity = b[1] * FAST
	e.by_enemy = false
	e.lifetime = 2.6
	e.position = b[0]
	stage.host.add_child(e)

func halt() -> void:
	_lose()
	line_k = 0.0
	_woke = false

func wane(delta: float) -> void:
	var i: int = _i()
	if st == S.EASE:
		lean[i] = lerp_angle(lean[i], 0.35, 1.0 - exp(-4.0 * delta))
	elif kept or (st == S.TAKEN and t < LIMP_T):        # 전기가 끊겨 총열이 늘어진다
		var sway: float = 0.25 * sin(t * 24.0) if t < LIMP_T and st == S.TAKEN else 0.0
		lean[i] = lerp_angle(lean[i], 1.10 + sway, 1.0 - exp(-13.0 * delta))
	elif not _bitten:
		if not _woke:
			_woke = true
			SfxPlayer.play_at("turret_turn", _seats[i].position, 2.0)
		_face_at = hand.seen()
		lean[i] = lerp_angle(lean[i], _angle(i, _face_at), 1.0 - exp(-20.0 * delta))
		line_k = move_toward(line_k, 1.0, delta * 7.0)
	else:
		line_k = move_toward(line_k, 0.0, delta * 9.0)

# 뽑힌 플러그는 위 발코니에 떨어져 눕는다. 아무도 집으러 오지 않는다.
func lies_at() -> Vector2:
	return Vector2(640.0 + 524.0 * float(side), FinalStage.HIGH)

# VEIL 이 총구를 돌려 팔을 겨눌 틈이 지났는가. 팔이 어디에 있든 쏜다.
func caught() -> bool:
	return t >= TURN_T

func turn_on_hand(h: FinalHand) -> void:
	if not kept:
		_strafe(side, h.seen(), bite + 0.12)

func backfire() -> void:
	short_out(TURN_T + bite)

# VEIL 이 which 쪽 포탑으로 at 을 secs 초 동안 갈긴다.
func _strafe(which: int, at: Vector2, secs: float) -> void:
	_face_side = which
	_face_at = at
	_face_t = secs
	_shot = 0

func land(h: FinalHand) -> void:
	Fx.explosion(stage.host, h.seen(), 60.0, Color(0.7, 0.95, 1.0))
	h.drag(Vector2(-90.0 * float(side), 330.0))      # 맞은 쪽으로 조금 밀리며 늘어진다. 많이 밀리면 보스의 얼굴을 가린다

func fire_at(at: Vector2) -> bool:
	if _face_t > 0.0:
		return false
	_strafe(-1 if at.x < 640.0 else 1, at, 0.55)
	return true

func _process(delta: float) -> void:
	if _face_t > 0.0:
		var i: int = 0 if _face_side < 0 else 1
		lean[i] = lerp_angle(lean[i], _angle(i, _face_at), 1.0 - exp(-22.0 * delta))
		var was: int = int(_face_t / 0.055)
		_face_t -= delta
		if int(_face_t / 0.055) != was:
			_shot += 1
			_shoot(i, true)
	for i in _tube.size():
		_kick[i] = maxf(0.0, _kick[i] - delta * 14.0)
		var turn: float = lean[i] * (1.0 if i == 0 else -1.0)
		_case[i].rotation = turn
		_tube[i].rotation = turn
		_tube[i].position = _seats[i].position - barrel(i)[1] * 5.0 * _kick[i]
	_light.queue_redraw()
	if _tube.is_empty():
		queue_redraw()

# 겨눔 줄. 찾는 동안에는 가늘고 흐리다가, 요원이 보이면 차츰 짙어지고, 총구가 멈추면 굵고 밝아진다. VEIL 의 것은 하늘빛이고 팔에서 끝난다.
func _paint(ci: Node2D) -> void:
	if line_k <= 0.0 or st == S.REST:
		return
	var b: Array[Vector2] = barrel(_i())
	if taken():
		Fx.thread(ci, b[0], _face_at, 6.0, Color(CYAN, 0.75 * line_k), 1.1)
		Fx.shape(ci, FxRecipes.K_GLOW, _face_at, Vector2(26.0, 26.0), Color(CYAN, 0.8 * line_k))
		Fx.shape(ci, FxRecipes.K_GLOW, _seats[_i()].position, Vector2(40.0, 40.0), Color(CYAN, 0.6 * line_k))
		return
	var to: Vector2 = _reach(b[0], b[1])
	var u: float = clampf(eye / (AIM - LOCK), 0.0, 1.0)
	var k: float = line_k * (0.95 if locked else (0.45 + 0.20 * u if eye > 0.0 else 0.24))
	Fx.thread(ci, b[0], to, 9.0 if locked else lerpf(3.6, 6.0, u), Color(1.0, 0.24, 0.20, k), 1.6 if locked else 0.6)
	Fx.shape(ci, FxRecipes.K_GLOW, to, Vector2(20.0, 20.0) * (1.4 if locked else 0.8 + 0.3 * u), Color(1.0, 0.30, 0.24, k))
	Fx.shape(ci, FxRecipes.K_CORE, b[0], Vector2(5.0, 5.0), Color(1.0, 0.36, 0.28, k))

func _draw() -> void:
	if not _tube.is_empty():
		return
	for i in 2:
		var b: Array[Vector2] = barrel(i)
		draw_circle(_seats[i].position, 21.0, Color(0.30, 0.33, 0.39))
		draw_line(_seats[i].position, b[0], Color(0.46, 0.50, 0.58), 11.0)
