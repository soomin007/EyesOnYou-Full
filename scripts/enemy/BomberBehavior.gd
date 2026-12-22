class_name BomberBehavior
extends EnemyBehavior

# 폭탄병. 요원을 모를 때는 천천히 오가고, 알아채면 뛰어온다. 가까워지면 더 빨라지고, 90px 안에 들면 미끄러져 서며 터진다.
# HP 1로 사격 한 번에 처치 가능 (멀리서 잡는 게 정답). 다른 적과 함께 나오면 무엇부터 쏠지 고르게 만든다.
# 한번 ARMING 에 들어가면 되돌리지 않는다. 그 전에 요원을 놓치면 순찰로 돌아간다.
# 원래 Enemy.gd 의 _tick_bomber, 2026-12-22 분리. 2026-12-23 에 달려들기를 넣었다(docs/design/fun_pass.md 3.2).

enum State { ROAMING, STALKING, ARMING }

# 강화(2026-08-21 사용자 "범위가 너무 좁고 사실상 역할을 못 한다"): 폭발 70→105. HP 1은 유지 · "멀리서 한 발"이
# 정답인 상성(fire_boost 카운터)의 정체성이라, 접근을 허용했을 때의 대가(반경·추격)를 키우는 쪽으로 존재감을 만든다.
const SPEED: float = 58.0              # 요원을 모를 때의 순찰 걸음
const RUN_SPEED: float = 135.0         # 알아챈 뒤의 달리기. 요원의 절반을 넘어 뒷걸음으로는 떼어 놓지 못한다
const SPRINT_SPEED: float = 210.0      # 마지막 달려들기. 요원(240)보다 조금 느려 등을 보이고 뛰면 벗어난다
const SPRINT_RANGE: float = 240.0      # 이 안에 들면 달려든다
const WAIT_GAP: float = 260.0          # 달려들 차례가 아니면 이만큼 떨어져 기다린다
const LEVEL_DY: float = 60.0           # 층이 이만큼 이내로 같을 때만 달려든다
const ARM_RANGE: float = 90.0          # 이 거리에 들어오면 카운트다운 시작
const ARM_TIME: float = 0.7            # 카운트다운 길이
const SKID: float = 900.0              # 터지기 전에 미끄러지며 멈추는 힘. 달리던 몸이 딱 멈추지 않는다
const BLAST_RADIUS: float = 105.0
const BLAST_DAMAGE: int = 1

# 엘리트 수치(elite_enemies_plan.md §2). 달리기만 빠르고 카운트다운은 같다.
const ELITE_RUN_MULT: float = 1.12
const ELITE_BLAST_RADIUS: float = 125.0

var state: int = State.ROAMING
var state_timer: float = 0.0
var sprinting: bool = false            # 달려드는 중인가. 공격 차례를 쥔다
var _blown: bool = false               # 스스로 터졌는가

func _init() -> void:
	id = "bomber"
	base_hp = 1
	wakes = true

func build_visual() -> Node2D:
	return CharacterArt.build_bomber(e)

func is_telegraphing() -> bool:
	return state == State.ARMING

func turn() -> int:
	return Turn.RUSH if sprinting or state == State.ARMING else Turn.NONE

# bomber는 자체 폭발만 · 평상시 근접 데미지 없음.
func can_touch() -> bool:
	return false

func tick(delta: float) -> void:
	e.apply_gravity(delta)
	var p := e.find_player()
	if state == State.ARMING:
		_tick_arming(delta)
	elif tick_calm(delta, SPEED) or p == null:
		state = State.ROAMING
		sprinting = false
	else:
		state = State.STALKING
		_tick_stalking(p)
	if e.dead:
		return   # 방금 터졌다
	e.flip_visual(e.dir < 0)
	e.move_and_slide()

# ─── 상태별 ───

func _tick_stalking(p: Node2D) -> void:
	if not e.is_on_floor():
		e.velocity.x = stride
		return
	e.dir = e.dir_to(p)
	var gap: float = absf(p.global_position.x - e.global_position.x)
	if e.global_position.distance_to(p.global_position) <= ARM_RANGE and e.on_screen():
		state = State.ARMING
		state_timer = ARM_TIME
		sprinting = false
		SfxPlayer.play_at("enemy_bomber_beep", e.global_position)
		return
	var level: bool = absf(e.senses.player_floor - e.global_position.y) <= LEVEL_DY
	var near: bool = level and e.senses.sees and gap <= SPRINT_RANGE
	sprinting = near and (sprinting or EnemyTurns.may_rush(e))
	if near and not sprinting:
		_run(0.0)          # 다른 적이 달려드는 중이다. 차례를 기다린다
	elif not sprinting and gap <= (WAIT_GAP if level and not EnemyTurns.may_rush(e) else ARM_RANGE * 0.5):
		_run(0.0)          # 차례가 없거나, 요원이 바로 위아래 층에 있다
	else:
		_run(SPRINT_SPEED if sprinting else RUN_SPEED)

# 요원 쪽으로 달린다. 발판 끝에서는 멈추고, 요원이 아래에 있으면 뛰어내리고, 낮은 엄폐는 넘는다.
func _run(speed: float) -> void:
	stride = float(e.dir) * speed * (ELITE_RUN_MULT if e.elite else 1.0)
	e.velocity.x = 0.0
	if speed <= 0.0:
		return
	if e.post and (e.global_position.x - e.home.x) * float(e.dir) > e.patrol_range:
		sprinting = false
		return
	# 달리는 중이라 발판 끝을 멀리(80px) 본다. 농성 맵은 평지라 보지 않는다(엄폐 꼭대기에서 굳지 않게).
	if not e.hunt and not e.has_ground_ahead(e.dir, Enemy.EDGE_LOOKAHEAD_X_FAST) and not _drop_ahead():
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
	var from: Vector2 = e.global_position + Vector2(float(e.dir) * Enemy.EDGE_LOOKAHEAD_X_FAST, -6.0)
	return not e.is_clear(from, from + Vector2(0.0, EnemyFooting.MAX_DROP))

func _tick_arming(delta: float) -> void:
	e.velocity.x = move_toward(e.velocity.x, 0.0, SKID * delta)
	if e.is_on_floor() and not e.has_ground_ahead(e.dir):
		e.velocity.x = 0.0
	state_timer -= delta
	# 깜빡임 · 시간이 줄수록 빨라짐
	var freq: float = lerpf(6.0, 18.0, 1.0 - state_timer / ARM_TIME)
	e.blink(int(state_timer * freq) % 2 == 0, Color(1.8, 0.45, 0.45))
	if state_timer <= 0.0:
		_explode()

# ─── 폭발 ───

func _explode() -> void:
	_blown = true
	SfxPlayer.play_at("enemy_bomber_explode", e.global_position)
	# 폭발 데미지 · 반경 안의 플레이어에게 (반경은 엘리트 유효치)
	var br: float = ELITE_BLAST_RADIUS if e.elite else BLAST_RADIUS
	var p := e.find_player()
	if p != null and e.global_position.distance_to(p.global_position) <= br:
		if p.has_method("take_hit"):
			p.take_hit(BLAST_DAMAGE)
	_show_blast(br)
	e.die()

func _show_blast(br: float) -> void:
	var blast := Polygon2D.new()
	blast.color = Color(1.0, 0.55, 0.30, 0.85)
	blast.z_index = 3
	var pts: Array = []
	for i in 24:
		var a: float = float(i) * TAU / 24.0
		pts.append(Vector2(cos(a) * br, sin(a) * br))
	blast.polygon = PackedVector2Array(pts)
	blast.global_position = e.global_position
	blast.scale = Vector2(0.2, 0.2)
	e.get_parent().add_child(blast)
	var tw := blast.create_tween()
	tw.set_parallel(true)
	tw.tween_property(blast, "scale", Vector2(1.0, 1.0), 0.25)
	tw.tween_property(blast, "modulate", Color(1, 1, 1, 0), 0.45)
	tw.chain().tween_callback(blast.queue_free)

# 스스로 터질 때는 _explode 가 폭발 소리를 이미 냈다. 총에 맞아 죽었을 때만 다른 적처럼 쓰러지는 소리를 낸다.
func on_death() -> void:
	if not _blown:
		super()
