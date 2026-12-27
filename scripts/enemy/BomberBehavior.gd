class_name BomberBehavior
extends EnemyBehavior

# 자폭병. 요원을 모를 때는 천천히 오가고, 알아채면 뛰어온다. 가까워지면 더 빨라지고, 90px 안에 들면 미끄러져 서며 터진다.
# HP 1로 총알 하나면 끝나지만, 맞은 자리에서 사라지지 않는다. 등짐에 불이 붙어 달리던 쪽으로 몇 걸음 더 비틀거리다가 터진다(LIT).
# 폭발은 편을 가리지 않는다. 그래서 언제 쏘느냐와 어디에서 쏘느냐를 고르게 된다. 가까이에서 쏘면 요원이 다치고, 다른 적 곁에서 쏘면 함께 쓰러진다.
# 한번 ARMING 에 들어가면 되돌리지 않는다. 그 전에 요원을 놓치면 순찰로 돌아간다.
# 원래 Enemy.gd 의 _tick_bomber, 2026-12-22 분리. 2026-12-23 에 달려들기를 넣었다(docs/design/fun_pass.md 3.2).
# 2026-12-27 에 심지를 넣고 더 멀리에서 달려들게 했다. "터질 만큼 가까이 오는 경우도 많지 않다"는 지적을 받았다(docs/design/encounters.md).

enum State { ROAMING, STALKING, ARMING, LIT }

# 강화(2026-08-21 사용자 "범위가 너무 좁고 사실상 역할을 못 한다"): 폭발 70→105.
const SPEED: float = 58.0              # 요원을 모를 때의 순찰 걸음
const RUN_SPEED: float = 150.0         # 알아챈 뒤의 달리기. 요원의 절반을 넘어 뒷걸음으로는 떼어 놓지 못한다
const SPRINT_SPEED: float = 222.0      # 마지막 달려들기. 요원(240)보다 조금 느려 등을 보이고 뛰면 벗어난다
const SPRINT_RANGE: float = 330.0      # 이 안에 들면 달려든다. 안전하게 쏠 수 있는 거리(180 쯤)까지 0.7초가 남는다
const WAIT_GAP: float = 260.0          # 달려들 차례가 아니면 이만큼 떨어져 기다린다
const LEVEL_DY: float = 60.0           # 층이 이만큼 이내로 같을 때만 달려든다
const UNDER_GAP: float = 6.0           # 이만큼 겹치면 더 달리지 않는다. 한 걸음(4px)보다 좁으면 요원을 지나쳤다 되돌아오기를 매 틱 되풀이한다
const ARM_RANGE: float = 90.0          # 이 거리에 들어오면 카운트다운 시작
const ARM_TIME: float = 0.7            # 카운트다운 길이
const SKID: float = 900.0              # 터지기 전에 미끄러지며 멈추는 힘. 달리던 몸이 딱 멈추지 않는다
const BLAST_RADIUS: float = 105.0
const BLAST_DAMAGE: int = 1

const BURN_TIME: float = 0.55          # 총에 맞고 터지기까지. 요원이 폭발 밖으로 걸어 나갈 만큼이다
const STAGGER: float = 0.62            # 그동안 달리던 빠르기의 이만큼으로 더 온다
const TAIL: float = 56.0               # 방패병 뒤에 숨어 올 때의 거리(EnemyWall)
const BREAK_OUT: float = 215.0         # 요원과 이만큼 가까워지면 방패 뒤에서 튀어나온다. 방패병이 밀치기를 시작하는 거리에 TAIL 을 더한 값이다

const CHAIN: float = 0.18              # 곁의 폭발에 불이 옮겨붙은 자폭병이 이어 터지기까지. 한꺼번에 터지면 몇이 터졌는지 보이지 않는다
const HARM: int = 2                    # 방패병과 정예가 곁의 폭발에 다치는 정도. 나머지는 쓰러진다
const SMASH: int = 90                  # 한 번에 이만큼 맞으면 불이 붙을 새도 없이 그 자리에서 터진다. 화물 추와 열차가 그렇다

# 스토리 모드의 수치. 이 모드의 적은 예전 그대로 두고, 총에 맞은 자폭병의 폭발도 요원을 다치게 하지 않는다.
const EASY_RUN: float = 135.0
const EASY_SPRINT: float = 210.0
const EASY_RANGE: float = 240.0

# 엘리트 수치(elite_enemies_plan.md §2). 달리기만 빠르고 카운트다운은 같다.
const ELITE_RUN_MULT: float = 1.12
const ELITE_BLAST_RADIUS: float = 125.0

var state: int = State.ROAMING
var state_timer: float = 0.0
var span: float = ARM_TIME             # 지금 타는 심지의 전체 길이. 바닥의 띠가 이만큼에 걸쳐 찬다(BlastMark)
var sprinting: bool = false            # 달려드는 중인가. 공격 차례를 쥔다
var foot: EnemyFooting = null
var wall: EnemyWall = null
var _blown: bool = false               # 터졌는가
var _own: bool = false                 # 요원에게 맞지 않고 스스로 터졌는가
var _env: bool = false                 # 요원의 몫이 아닌 장치에 맞아 불이 붙었는가

func _init() -> void:
	id = "bomber"
	base_hp = 1
	wakes = true

func setup() -> void:
	foot = EnemyFooting.new(e)
	wall = EnemyWall.new(e)

func build_visual() -> Node2D:
	return CharacterArt.build_bomber(e)

func is_telegraphing() -> bool:
	return state == State.ARMING or state == State.LIT

func turn() -> int:
	return Turn.RUSH if sprinting or state == State.ARMING else Turn.NONE

# bomber는 자체 폭발만 · 평상시 근접 데미지 없음.
func can_touch() -> bool:
	return false

func reach() -> float:
	return ELITE_BLAST_RADIUS if e.elite else BLAST_RADIUS

# 터질 때까지 얼마나 왔는가(0~1). 바닥의 띠가 이만큼 차오른다.
func nearing() -> float:
	return clampf(1.0 - state_timer / maxf(span, 0.01), 0.0, 1.0)

func tick(delta: float) -> void:
	e.apply_gravity(delta)
	var p := e.find_player()
	if state == State.LIT:
		_tick_lit(delta)
	elif state == State.ARMING:
		_tick_arming(delta)
	elif foot != null and foot.tick(delta):
		pass                       # 층을 옮기는 중이다
	elif tick_calm(delta, SPEED) or p == null:
		state = State.ROAMING
		sprinting = false
	else:
		state = State.STALKING
		_tick_stalking(delta, p)
	if e.dead:
		return   # 방금 터졌다
	e.flip_visual(e.dir < 0)
	if state != State.LIT:
		e.heed()
	e.move_and_slide()

# ─── 상태별 ───

func _tick_stalking(delta: float, p: Node2D) -> void:
	if not e.is_on_floor():
		e.velocity.x = stride
		return
	e.dir = e.dir_to(p)
	var gap: float = absf(p.global_position.x - e.global_position.x)
	if e.global_position.distance_to(p.global_position) <= ARM_RANGE and e.on_screen():
		_arm()
		return
	if e.escort_leader != null and not is_instance_valid(e.escort_leader):
		e.escort_leader = null
	wall.look(delta, p)
	if e.escort_leader != null and gap > BREAK_OUT:
		_tail(p)
		return
	var level: bool = absf(e.senses.player_floor - e.global_position.y) <= LEVEL_DY
	var near: bool = level and e.senses.sees and gap <= (EASY_RANGE if GameState.story_mode else SPRINT_RANGE)
	sprinting = near and (sprinting or EnemyTurns.may_rush(e))
	if not level and _climbs() and foot.seek(e.senses.player_floor, p):
		e.velocity.x = 0.0     # 요원이 있는 층으로 옮긴다. 뛰기 전에 웅크린다
	elif near and not sprinting:
		_run(0.0)          # 다른 적이 달려드는 중이다. 차례를 기다린다
	elif gap <= UNDER_GAP:
		_run(0.0)          # 뛰어오른 요원의 바로 밑이다. 내려올 때까지 선다
	elif not sprinting and gap <= (WAIT_GAP if level and not EnemyTurns.may_rush(e) else ARM_RANGE * 0.5):
		_run(0.0)          # 차례가 없거나, 요원이 바로 위아래 층에 있다
	elif GameState.story_mode:
		_run(EASY_SPRINT if sprinting else EASY_RUN)
	else:
		_run(SPRINT_SPEED if sprinting else RUN_SPEED)

# 방패병의 등 뒤를 따라간다. 요원의 총알은 방패가 막아 준다.
func _tail(p: Node2D) -> void:
	sprinting = false
	var to: float = wall.place(p, TAIL, PatrolBehavior.FRIEND_GAP)
	wall.settled(to)
	var off: float = to - e.global_position.x
	stride = (e.escort_leader as Enemy).velocity.x if absf(off) <= 8.0 else signf(off) * RUN_SPEED
	if stride != 0.0 and not e.has_ground_ahead(1 if stride > 0.0 else -1):
		stride = 0.0
	e.velocity.x = stride
	if stride != 0.0 and e.is_on_wall() and e.get_wall_normal().x * stride < 0.0 and not e.try_hop(1 if stride > 0.0 else -1):
		e.velocity.x = 0.0

# 발판을 오르내리며 쫓아오는가. 계단이 있는 방에서는 발판으로 뛰어오르지 않는다(PatrolBehavior 와 같다).
func _climbs() -> bool:
	return foot != null and not GameState.story_mode and not e.post and Flight.live.is_empty()

# 요원 쪽으로 달린다. 발판 끝에서는 멈추고, 요원이 아래에 있으면 뛰어내리고, 낮은 엄폐는 넘는다.
func _run(speed: float) -> void:
	stride = float(e.dir) * speed * (ELITE_RUN_MULT if e.elite else 1.0)
	e.velocity.x = 0.0
	if speed <= 0.0:
		return
	if e.post and (e.global_position.x - e.home.x) * float(e.dir) > e.patrol_range:
		sprinting = false
		return
	# 농성 맵은 평지라 발판 끝을 보지 않는다(엄폐 꼭대기에서 굳지 않게).
	if not e.hunt and e.cliff_ahead() and not _drop_ahead():
		sprinting = false
		return
	e.velocity.x = stride
	if e.is_on_wall() and e.get_wall_normal().x * float(e.dir) < 0.0 and not e.try_hop(e.dir):
		e.velocity.x = 0.0
		sprinting = false

# 끝에서 뛰어내려도 되는가. 요원이 아래에 있고 바닥이 보일 때만이다.
func _drop_ahead() -> bool:
	if e.post or e.senses.player_floor - e.global_position.y < LEVEL_DY:
		return false
	var from: Vector2 = e.global_position + Vector2(float(e.dir) * Enemy.EDGE_LOOKAHEAD_X, -6.0)
	return not e.is_clear(from, from + Vector2(0.0, EnemyFooting.MAX_DROP))

func _arm() -> void:
	state = State.ARMING
	state_timer = ARM_TIME
	span = ARM_TIME
	sprinting = false
	SfxPlayer.play_at("enemy_bomber_beep", e.global_position)
	e.add_child(BlastMark.new())

func _tick_arming(delta: float) -> void:
	e.velocity.x = move_toward(e.velocity.x, 0.0, SKID * delta)
	if e.is_on_floor() and e.cliff_ahead():
		e.velocity.x = 0.0
	state_timer -= delta
	# 깜빡임 · 시간이 줄수록 빨라짐
	var freq: float = lerpf(6.0, 18.0, 1.0 - state_timer / ARM_TIME)
	e.blink(int(state_timer * freq) % 2 == 0, Color(1.8, 0.45, 0.45))
	if state_timer <= 0.0:
		_explode()

# ─── 심지. 총에 맞은 뒤 터지기까지 ───

# 체력이 다했다. 바로 쓰러지지 않고 심지가 탄다. 몸은 이미 끝난 것이라 총알이 지나간다(Enemy.fuse_lit).
func lingers(amount: int) -> bool:
	if amount >= SMASH:
		_env = e.env_killed
		go_off(false)
	elif state != State.LIT:
		_light()
	return true

func _light() -> void:
	var armed: bool = state == State.ARMING
	state = State.LIT
	state_timer = minf(state_timer, BURN_TIME) if armed else BURN_TIME
	span = state_timer
	sprinting = false
	_env = e.env_killed
	e.fuse_lit = true
	e.set_deferred("collision_layer", 0)
	e.blink(true, Color(1.5, 0.62, 0.5))
	SfxPlayer.play_at("enemy_bomber_beep", e.global_position, 0.0, 1.3)
	Fx.spark_shower(e.get_parent(), e.global_position + Vector2(-6.0 * float(e.dir), -34.0), 0.55)
	if armed:
		return                     # 바닥의 표시는 이미 있다
	e.add_child(BlastMark.new())

# 달리던 쪽으로 비틀거리며 더 간다. 요원을 다시 겨누지 않으므로 뛰어넘거나 물러서면 벗어난다.
func _tick_lit(delta: float) -> void:
	if e.is_on_floor():
		var pace: float = stride * STAGGER if absf(stride) > SPEED else 0.0
		e.velocity.x = move_toward(e.velocity.x, pace, SKID * delta)
		if e.cliff_ahead() and not e.hunt:
			e.velocity.x = 0.0
	state_timer -= delta
	if state_timer <= 0.0:
		go_off(not GameState.story_mode)

# ─── 폭발 ───

# 요원 곁에서 스스로 터진다.
func _explode() -> void:
	_own = true
	_env = e.env_killed
	go_off()

# 터진다. 폭발은 편을 가리지 않는다. 곁의 적은 쓰러지고, 곁의 자폭병에게는 불이 옮겨붙어 조금 뒤에 이어 터진다.
func go_off(hurts: bool = true) -> void:
	_blown = true
	state = State.LIT
	state_timer = 0.0
	var at: Vector2 = e.global_position
	var far: float = reach()
	SfxPlayer.play_at("enemy_bomber_explode", at)
	Fx.explosion(e.get_parent(), at, far)   # 고리가 판정 반경까지 퍼진다
	var p := e.find_player()
	if hurts and p != null and at.distance_to(p.global_position) <= far and p.has_method("take_hit"):
		p.take_hit(BLAST_DAMAGE, true, "자폭병")
	var tree: SceneTree = e.get_tree()
	var parent: Node = e.get_parent()
	e.env_killed = _env
	e.die()
	EnemySenses.make_noise(parent, at, EnemySenses.HEAR_BLAST)
	var down: int = _burn_near(tree, at, far)
	var stage: Node = tree.get_first_node_in_group("stage")
	if stage != null and stage.has_method("_camera_shake"):
		stage.call("_camera_shake", 4.0 if down == 0 else 8.0, 0.24)
	if down > 0:
		Fx.kill_hitstop(tree)
		if not _own and not _env:
			_boast(tree, down + 1)

# 곁에 있던 적들을 친다. 쓰러졌거나 불이 붙은 적의 수를 돌려준다.
func _burn_near(tree: SceneTree, at: Vector2, far: float) -> int:
	var down: int = 0
	for n in tree.get_nodes_in_group("enemy"):
		var o := n as Enemy
		if o == null or o == e or o.dead or o.fuse_lit or o.harmless or o.global_position.distance_to(at) > far:
			continue
		var was: bool = o.env_killed
		var rig := o.visual as ActorRig
		var looked: float = float(o.dir)
		o.env_killed = _env
		o.take_damage(HARM if o.elite or o.behavior.id == "shield" else maxi(o.hp, HARM))
		var next := o.behavior as BomberBehavior
		if o.fuse_lit and next != null:
			next.state_timer = minf(next.state_timer, CHAIN)
			next.span = maxf(next.state_timer, 0.01)
		elif not o.dead:
			o.env_killed = was
		elif is_instance_valid(rig) and not o.behavior.flies:
			rig.hurl(at, 1.0 - o.global_position.distance_to(at) / far, looked)
		if o.dead or o.fuse_lit:
			down += 1
	return down

# 총알 하나로 여럿을 잡았다. VEIL 이 처음 한 번만 말한다.
func _boast(tree: SceneTree, count: int) -> void:
	var stage: Node = tree.get_first_node_in_group("stage")
	if stage == null or not stage.has_method("_tell") or GameState.playground_active:
		return
	var line: String = VeilDialogue.banded("한 발로 둘 잡으셨습니다.", "한 발로 둘 잡으셨네요.") if count == 2 \
			else VeilDialogue.banded("한 발로 여럿 잡으셨습니다.", "한 발로 여럿 잡으셨네요.")
	stage.call("_tell", line, 2.4, null, {"topic": "bomber_chain"})

# 요원이 맞혀서 터진 것은 요원이 잡은 것이다. 회복 조각과 점수를 준다.
func blew_up() -> bool:
	return _own

# 터질 때는 go_off 가 폭발 소리를 이미 냈다. 터지지 않고 죽었을 때만 다른 적처럼 쓰러지는 소리를 낸다.
func on_death() -> void:
	if not _blown:
		super()
