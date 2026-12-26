class_name FinalGun
extends FinalWork

# 포탑. 방의 위 구석에서 요원을 겨누고 세 번 잇달아 갈긴다. 막 3 제어 회랑에서 배운 것이다.
# 총구가 수평보다 위로는 거의 들리지 않아서 맨 위 발판은 겨누지 못한다. 거기 올라서면 포탑의 몸통이 총구 앞에 있다.
# 총알은 발판을 뚫지 못한다. 가운데 발판과 발코니 밑은 가려져 있어 숨을 수 있지만, 거기서는 포탑을 쏠 수 없다.

const SEAT: Vector2 = Vector2(60.0, FinalStage.TOP - FinalStage.GUN)
const AIM: float = 0.62                  # 한 번 겨누는 시간
const LOCK: float = 0.20                 # 그 끝에 총구가 멈추는 시간
const ROUNDS: int = 3
const SHOTS: int = 6
const EVERY: float = 0.08
const FAST: float = 540.0
const LEAST: float = 0.21                # 내려다보는 가장 작은 각(라디안). 12도
const MOST: float = 1.40
const LONG: float = 46.0                 # 축에서 총구까지

var lean: Array[float] = [0.35, 0.35]    # 포탑마다 수평에서 숙인 각. 음수면 위를 본다
var line_k: float = 0.0                  # 겨눔 줄의 세기(0~1)
var locked: bool = false
var _seats: Array[FinalKnot] = []
var _shot: int = 0
var _face_t: float = 0.0                 # VEIL 이 보스의 얼굴에 갈기는 남은 시간
var _face_at: Vector2 = Vector2.ZERO
var _face_side: int = -1
var _tube: Array[Node2D] = []            # 구운 그림. 총열과 몸통
var _case: Array[Node2D] = []
var _kick: Array[float] = [0.0, 0.0]     # 쏠 때 총열이 물러난 정도(0~1)
var _light: Node2D = null
var _aim: int = 0                        # 겨누는 소리의 번호. 플러그가 뽑히면 소리도 멎는다

func build() -> void:
	lead = 1.05
	span = (AIM + float(SHOTS) * EVERY) * float(ROUNDS)
	tail = 0.9
	bite = 0.25
	after = 0.9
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

func _want(at: Vector2) -> float:
	var d: Vector2 = at - _seats[_i()].position
	return clampf(atan2(d.y, absf(d.x)), LEAST, MOST)

func warn(_k: float, delta: float) -> void:
	lean[_i()] = lerp_angle(lean[_i()], _want(stage.feet() + Vector2(0.0, -28.0)), 1.0 - exp(-6.0 * delta))

func go() -> void:
	_shot = 0
	_aim = SfxPlayer.play_at("turret_aim", _seats[_i()].position, 3.0)      # 이 소리는 총구가 멈추는 때에 착 물리고 쏘는 때에 멎는다

func act(delta: float) -> void:
	var one: float = AIM + float(SHOTS) * EVERY
	var n: int = int(t / one)
	var u: float = t - float(n) * one
	locked = u >= AIM - LOCK
	line_k = 1.0 if u < AIM else 0.0
	if not locked:
		lean[_i()] = lerp_angle(lean[_i()], _want(stage.feet() + Vector2(0.0, -28.0)), 1.0 - exp(-11.0 * delta))
	if u >= AIM and _shot < n * SHOTS + mini(int((u - AIM) / EVERY) + 1, SHOTS):
		_shot += 1
		_shoot(_i(), false)
	if u < delta and n > 0 and n < ROUNDS:
		_aim = SfxPlayer.play_at("turret_aim", _seats[_i()].position, 1.0)

# 겨눔 줄이 닿는 곳. 발판에 막히면 거기서 끝난다. 줄이 끊긴 발판 뒤가 몸을 숨길 자리다.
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
		Fx.tracer(stage.host, b[0], _face_at + Vector2(float(_shot % 5) * 11.0 - 22.0, float(_shot % 3) * 12.0 - 12.0), CYAN)
		return
	var e := EnemyBullet.new()
	e.velocity = b[1] * FAST
	e.by_enemy = false
	e.lifetime = 2.6
	e.position = b[0]
	stage.host.add_child(e)

func halt() -> void:
	line_k = 0.0
	locked = false
	SfxPlayer.hush(_aim)

func wane(delta: float) -> void:
	if st == S.EASE:
		lean[_i()] = lerp_angle(lean[_i()], 0.35, 1.0 - exp(-4.0 * delta))

func grab() -> Vector2:
	return Vector2(640.0 + 488.0 * float(side), FinalStage.HIGH)

func mend_at() -> Vector2:
	return Vector2(640.0 + 494.0 * float(side), FinalStage.HIGH - 60.0)

func turn_on_hand(h: FinalHand) -> void:
	_strafe(side, h.palm(), bite + 0.35)

# VEIL 이 which 쪽 포탑으로 at 을 secs 초 동안 갈긴다.
func _strafe(which: int, at: Vector2, secs: float) -> void:
	_face_side = which
	_face_at = at
	_face_t = secs
	_shot = 0

func land(h: FinalHand) -> void:
	Fx.explosion(stage.host, h.palm(), 60.0, Color(0.7, 0.95, 1.0))

func fire_at(at: Vector2) -> bool:
	if _face_t > 0.0:
		return false
	_strafe(-1 if at.x < 640.0 else 1, at, 0.55)
	return true

func _process(delta: float) -> void:
	if _face_t > 0.0:
		var i: int = 0 if _face_side < 0 else 1
		var d: Vector2 = _face_at - _seats[i].position
		lean[i] = lerp_angle(lean[i], atan2(d.y, absf(d.x)), 1.0 - exp(-22.0 * delta))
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

# 겨눔 줄. 총구가 멈추면 굵고 밝아진다.
func _paint(ci: Node2D) -> void:
	if line_k <= 0.0 or st != S.ACT:
		return
	var b: Array[Vector2] = barrel(_i())
	var to: Vector2 = _reach(b[0], b[1])
	var k: float = 0.95 if locked else 0.45
	Fx.thread(ci, b[0], to, 9.0 if locked else 5.0, Color(1.0, 0.24, 0.20, k), 1.6 if locked else 0.6)
	Fx.shape(ci, FxRecipes.K_GLOW, to, Vector2(20.0, 20.0) * (1.4 if locked else 1.0), Color(1.0, 0.30, 0.24, k))
	Fx.shape(ci, FxRecipes.K_CORE, b[0], Vector2(5.0, 5.0), Color(1.0, 0.36, 0.28, k))

func _draw() -> void:
	if not _tube.is_empty():
		return
	for i in 2:
		var b: Array[Vector2] = barrel(i)
		draw_circle(_seats[i].position, 21.0, Color(0.30, 0.33, 0.39))
		draw_line(_seats[i].position, b[0], Color(0.46, 0.50, 0.58), 11.0)
