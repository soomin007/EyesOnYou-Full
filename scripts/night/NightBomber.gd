class_name NightBomber
extends BomberBehavior

# 어두운 방의 자폭병(docs/design/dark_rooms.md 의 격리 병동). 손전등이 없어서 아무것도 보지 못하고 소리만 쫓는다.
# 소리가 난 자리로 달려가 터지고, 그 폭발은 둘레에 선 것을 가리지 않는다(NightBlasts.burst). 그래서 요원이 낸 소리가 그대로 겨냥이 된다.
# 한 번 정한 자리는 바꾸지 않는다. 바닥에 그린 자리가 옮겨 다니면 믿고 기다릴 수 없고, 등을 깬 뒤에 쏜 총소리가 다 부른 자폭병을 요원에게 돌려보낸다.
# 들켜서 방에 불이 들어와 있는 동안에는 밝은 방의 자폭병처럼 요원을 보고 쫓아온다(BomberBehavior).

const CHASE: float = 280.0         # 소리를 쫓는 달리기. 살피러 걸어오는 경비(125)보다 먼저 닿는다
const PUSH: float = 1700.0         # 그 빠르기에 이르는 힘
const TURN: float = 0.12           # 돌아보고 나서 발을 떼기까지
const FUSE: float = 0.40           # 다 와서 터지기까지. 먼저 와 있던 경비 곁으로 한 사람이 더 다가올 만큼이다

var spot: Vector2 = Vector2.ZERO   # 터질 자리
var _chosen: bool = false          # 그 자리를 정했다
var _since: float = 0.0            # 소리 쪽으로 돌아선 뒤 지난 시간
var _span: float = 1.0             # 돌아선 때부터 터질 때까지 걸리는 시간

# 소리를 쫓아 달리거나 심지가 타는 중인가.
func running() -> bool:
	return e.senses.blind and (_chosen or state == State.ARMING)

# 터질 때까지 얼마나 왔는가(0~1). 바닥의 띠가 이만큼 차오른다.
func nearing() -> float:
	if not e.senses.blind:
		return super()
	return clampf(1.0 - _left() / maxf(_span, 0.01), 0.0, 1.0)

# 터질 때까지 남은 시간
func _left() -> float:
	if state == State.ARMING:
		return state_timer
	return maxf(TURN - _since, 0.0) + absf(spot.x - e.global_position.x) / CHASE + FUSE

func is_telegraphing() -> bool:
	return running() or super()

# 소리를 쫓는 자폭병은 요원에게 달려드는 차례를 쥐지 않는다.
func turn() -> int:
	return Turn.NONE if e.senses.blind else super()

func tick(delta: float) -> void:
	e.senses.blind = not NightRules.bright()
	if state != State.ARMING and not e.senses.blind:
		_chosen = false
		super(delta)
		return
	e.apply_gravity(delta)
	if state == State.ARMING:
		_tick_arming(delta)
	elif _chosen or e.senses.seeking():
		_chase(delta)
	else:
		state = State.ROAMING
		sprinting = false
		tick_calm(delta, SPEED)
	if e.dead:
		return   # 방금 터졌다
	e.flip_visual(e.dir < 0)
	e.move_and_slide()

func _chase(delta: float) -> void:
	if not _chosen:
		_chosen = true
		state = State.STALKING
		sprinting = false
		_since = 0.0
		spot = Vector2(e.senses.seek_at.x, e.global_position.y)
		_span = _left()
	_since += delta
	var to: float = spot.x - e.global_position.x
	if _since < TURN or e.senses.dazed > EnemySenses.BLIND:
		e.velocity.x = 0.0
		return
	if not e.is_on_floor():
		e.velocity.x = stride
		return
	if not sprinting:
		sprinting = true
		SfxPlayer.play_at("enemy_bomber_beep", e.global_position, -4.0)
	var way: int = 1 if to > 0.0 else -1
	var held: bool = e.velocity.x * to >= 0.0        # 지나쳤다가 되돌아오는 중이 아니다
	if held and absf(to) <= maxf(e.velocity.x * e.velocity.x / (2.0 * SKID), 4.0):
		_light_fuse()
		return
	e.dir = way
	e.velocity.x = move_toward(e.velocity.x, CHASE * float(way), PUSH * delta)
	stride = e.velocity.x
	if not e.has_ground_ahead(way) or (_walled(way) and not e.try_hop(way)):
		_light_fuse()                    # 더 갈 수 없으면 거기서 터진다

func _light_fuse() -> void:
	state = State.ARMING
	state_timer = FUSE
	sprinting = false
	spot = e.global_position + Vector2(signf(e.velocity.x) * e.velocity.x * e.velocity.x / (2.0 * SKID), 0.0)
	SfxPlayer.play_at("enemy_bomber_beep", e.global_position, 0.0, 1.3)

func _explode() -> void:
	_blown = true
	_own = true
	e.die()

# 어두운 방의 자폭병은 총에 맞으면 그 자리에서 끝난다. 달리던 중이면 쓰러지며 터진다(on_death).
func lingers(_amount: int) -> bool:
	return false

# 달리기 시작한 자폭병은 총에 맞아도 그 자리에서 터진다. 신이 나서 더 쏜 총알이 다 온 자폭병을 헛되이 쓰러뜨리지 않는다.
# 아직 서성이는 자폭병은 밝은 방에서처럼 그냥 쓰러진다. 붙어서 소리 없이 쓰러뜨리면 여기까지 오지 않는다(Enemy.die).
func on_death() -> void:
	if not _blown and not running():
		super()
		return
	_blown = true
	NightRules.stage.blasts.burst(e)
