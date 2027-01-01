class_name GrenadierBehavior
extends EnemyBehavior

# 유탄병. 요원이 선 자리로 유탄을 던진다. 탄과 달리 엄폐물을 넘어오므로, 한자리에서 버티는 요원을 움직이게 만드는 적이다.
# 던지기 전에 팔을 치켜들고, 던지는 순간 떨어질 자리가 바닥에 뜬다. 유탄은 언제나 같은 시간 뒤에 떨어진다(EnemyGrenade).
# 200px 안에서는 던지지 못하고 손을 내저으며 물러난다. 겨누던 중이라도 파고들면 내려놓는다. 그래서 붙는 쪽이 이긴다.
# 층은 옮기지 않는다. 다른 층에 있는 요원에게는 유탄이 오르내린다. 막 2부터 나온다(docs/design/fun_pass.md 3.2).

enum State { ROAMING, WINDUP, FOLLOW }

const SPEED: float = 52.0             # 요원을 모를 때의 순찰 걸음. 무거운 방폭복이라 순찰병(70)보다 느리다
const FIGHT_SPEED: float = 84.0       # 던질 자리를 옮기는 걸음
const BACK_SPEED: float = 112.0       # 요원이 파고들 때 물러나는 걸음. 요원(240)의 절반이 안 되어 달려들면 금방 붙는다
const NEAR: float = 200.0             # 이 안에서는 던지지 못한다
const FAR: float = 540.0              # 이보다 멀면 던지지 않는다. 화면 절반(640) 안쪽이라 던지는 몸이 늘 보인다
const GAPS: Array[float] = [420.0, 330.0, 500.0]   # 지키려는 거리. 던질 때마다, 또 던질 길이 막힐 때마다 다음 값으로 옮긴다
const GAP_SLACK: float = 26.0         # 지키려는 거리에서 이만큼은 어긋나도 움직이지 않는다

const WINDUP_TIME: float = 0.5        # 팔을 치켜드는 시간. 떨어질 자리가 뜨기 전에 몸짓으로 먼저 알린다
const FOLLOW_TIME: float = 0.5        # 던진 뒤 새 유탄을 꺼내는 시간. 이 동안은 서 있다
const INTERVAL: float = 2.6           # 던진 뒤 다시 팔을 들 때까지. 유탄이 터지고 나서도 1.7초쯤 숨 돌릴 틈이 있다
const RETRY: float = 0.5              # 던질 길이 막혔거나 겨누다 만 뒤 다시 살피기까지
const DROP_REACH: float = 260.0       # 요원이 공중에 있으면 이만큼 아래까지 내려설 바닥을 찾는다
const PAST_COVER: float = 45.0        # 엄폐물에 가려 발밑에 떨어뜨릴 수 없으면 이만큼 뒤로 넘긴다. 폭발(80)은 여전히 요원에게 닿는다

# 정예는 두 발을 함께 던진다. 둘째는 요원의 뒤쪽 이만큼 떨어진 곳이라 물러설 자리를 막는다. 앞으로 피하는 것이 답이다.
const ELITE_STEP: float = 150.0

var state: int = State.ROAMING
var state_timer: float = 0.0
var throw_cd: float = 0.0
var gap_slot: int = 0
var crowded: bool = false             # 요원이 너무 가까워 던지지 못하는 중인가. 그림(GrenadierRig)이 읽는다
var _spot: Vector2 = Vector2.INF      # 팔을 들 때 본 자리. 던지는 순간 요원 발밑에 바닥이 없으면 여기로 던진다

func _init() -> void:
	id = "grenadier"
	base_hp = 4
	elite_hp = 8
	easy_hp = Vector2i(3, 6)
	trim_half_w = 19.0
	trim_top_y = -54.0
	wakes = true

func build_visual() -> Node2D:
	return CharacterArt.build_grenadier(e)

func setup() -> void:
	gap_slot = birth_order() % GAPS.size()   # 난수를 쓰면 그 뒤의 모든 우연이 밀린다. 태어난 순서로 나눈다

func is_telegraphing() -> bool:
	return state == State.WINDUP

func turn() -> int:
	return Turn.AIM if state == State.WINDUP else Turn.NONE

func on_notice() -> void:
	super()
	_stand_down()

func tick(delta: float) -> void:
	e.apply_gravity(delta)
	throw_cd = maxf(throw_cd - delta, 0.0)
	crowded = false
	if is_finite(e.shelter_x):
		_stand_down()   # 열차가 온다. 겨누던 것을 내리고 피하는 일이 먼저다
	var p := e.find_player()
	match state:
		State.ROAMING: _tick_roaming(delta, p)
		State.WINDUP: _tick_windup(delta, p)
		State.FOLLOW: _tick_follow(delta)
	e.flip_visual(e.dir < 0)
	e.heed()
	e.move_and_slide()

func give_way(delta: float) -> void:
	_stand_down()
	super(delta)

func step_aside(delta: float, way: int) -> void:
	_stand_down()
	super(delta, way)

# ─── 상태별 ───

func _tick_roaming(delta: float, p: Node2D) -> void:
	if is_finite(e.shelter_x):
		walk_shelter(SPEED * 1.3)
	elif not tick_calm(delta, SPEED) and p != null:
		_tick_manoeuvre(p)

# 교전 중 자리 옮기기. 던질 수 있으면 팔을 들고, 아니면 던지기 좋은 거리를 찾는다.
func _tick_manoeuvre(p: Node2D) -> void:
	if not e.is_on_floor():
		e.velocity.x = stride   # 턱을 넘는 중
		return
	e.dir = e.dir_to(p)
	crowded = _too_close(p)
	if crowded:
		_step(-e.dir, BACK_SPEED)
		return
	var gap: float = absf(p.global_position.x - e.global_position.x)
	if throw_cd <= 0.0 and gap <= FAR and e.on_screen() and EnemyTurns.may_aim(e):
		_spot = _aim_spot(p)
		if _spot != Vector2.INF:
			state = State.WINDUP
			EnemyTurns.aimed()
			state_timer = WINDUP_TIME
			e.velocity.x = 0.0
			return
		_next_gap(RETRY)
	if gap > GAPS[gap_slot] + GAP_SLACK:
		_step(e.dir, FIGHT_SPEED)
	elif gap < GAPS[gap_slot] - GAP_SLACK:
		_step(-e.dir, FIGHT_SPEED)
	else:
		_step(0, 0.0)

func _tick_windup(delta: float, p: Node2D) -> void:
	e.velocity.x = 0.0
	state_timer -= delta
	if p == null or _too_close(p) or not e.on_screen(0.0):
		_stand_down()
		return
	e.dir = e.dir_to(p)
	e.blink(int(state_timer * 10.0) % 2 == 0, Color(1.4, 1.4, 0.85))   # 순찰병이 겨눌 때와 같은 노란 점멸
	if state_timer > 0.0:
		return
	e.untint()
	if not e.harmless:
		_throw(p)
	state = State.FOLLOW
	state_timer = FOLLOW_TIME
	_next_gap(INTERVAL)

func _tick_follow(delta: float) -> void:
	e.velocity.x = 0.0
	state_timer -= delta
	if state_timer <= 0.0:
		state = State.ROAMING

# 들었던 팔을 내린다. 들지 않았으면 색도 그대로 둔다. 맞은 순간에도 불려서, 지우면 맞은 번쩍임이 사라진다.
func _stand_down() -> void:
	if state == State.WINDUP:
		state = State.ROAMING
		throw_cd = maxf(throw_cd, RETRY)
		e.untint()

func _next_gap(wait: float) -> void:
	throw_cd = wait
	gap_slot = (gap_slot + 1) % GAPS.size()

func _too_close(p: Node2D) -> bool:
	return e.global_position.distance_to(p.global_position) < NEAR

# ─── 걸음 ───

# 한 걸음. 뒤로 갈 때는 막히면 그 자리에 서고, 다가갈 때는 낮은 턱을 넘는다.
func _step(way: int, speed: float) -> void:
	stride = float(way) * speed
	e.velocity.x = 0.0
	if way == 0 or (e.post and (e.global_position.x - e.home.x) * float(way) > e.patrol_range):
		return
	if not e.hunt and not e.has_ground_ahead(way):
		return
	if e.is_on_wall() and e.get_wall_normal().x * float(way) < 0.0 and (way != e.dir or not e.try_hop(way)):
		return
	e.velocity.x = stride

# ─── 던지기 ───

func _hand() -> Vector2:
	if e.arms == Arms.TUBE:
		return e.global_position + Vector2(float(e.dir) * 21.0, -50.0)      # 발사기의 총구
	return e.global_position + Vector2(float(e.dir) * 5.0, -47.0)

# x 에서 y 아래로 내려가며 처음 만나는 바닥. 움직이는 발판은 표시한 자리가 어긋나므로 고르지 않는다.
func _landing(x: float, y: float) -> Vector2:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, y - 12.0), Vector2(x, y + DROP_REACH), 1)
	q.exclude = [e.get_rid()]
	var hit: Dictionary = e.get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit["collider"] as Node).is_in_group("moving_platform"):
		return Vector2.INF
	var top: Vector2 = hit["position"]
	return top + Vector2(0.0, -EnemyGrenade.BODY)

func _can_reach(spot: Vector2) -> bool:
	return spot != Vector2.INF and EnemyGrenade.path_clear(e, _hand(), spot)

# 요원의 발밑. 엄폐물에 가려 있으면 그 조금 뒤. 어느 쪽으로도 던질 길이 없으면 INF.
func _aim_spot(p: Node2D) -> Vector2:
	for past in [0.0, PAST_COVER]:
		var spot: Vector2 = _landing(p.global_position.x + float(e.dir) * float(past), p.global_position.y)
		if _can_reach(spot):
			return spot
	return Vector2.INF

func _throw(p: Node2D) -> void:
	shots += 1
	SfxPlayer.play_at("bomb_throw" if e.arms == Arms.TUBE else "enemy_grenade_throw", e.global_position)
	var spot: Vector2 = _aim_spot(p)
	if spot == Vector2.INF:
		spot = _spot
	_lob(spot)
	if e.elite:
		var behind: Vector2 = _landing(spot.x + float(e.dir) * ELITE_STEP, spot.y)
		if _can_reach(behind):
			_lob(behind)

func _lob(spot: Vector2) -> void:
	var g := EnemyGrenade.new()
	g.from = _hand()
	g.to = spot
	g.position = g.from
	e.get_parent().add_child(g)
