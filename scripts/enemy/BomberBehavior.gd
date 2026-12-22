class_name BomberBehavior
extends EnemyBehavior

# 폭탄병. 평소엔 천천히 좌우 순찰. 플레이어가 감지 범위에 들어오면 추적.
# 근거리(ARM_RANGE)에 닿으면 점멸하며 자폭 카운트다운 시작 · 끝나면 폭발.
# HP 1로 사격 한 번에 처치 가능 (멀리서 잡는 게 정답).
# 쫓다가 요원이 감지 범위를 벗어나면 ROAMING 으로 돌아오고, 한번 ARMING 에 들어가면 되돌리지 않는다.
# 원래 Enemy.gd 의 _tick_bomber, 2026-12-22 분리.

enum State { ROAMING, STALKING, ARMING }

# Bomber · 천천히 접근 + 근접 시 자폭
# 강화(2026-08-21 사용자 "범위가 너무 좁고 사실상 역할을 못 한다"): 속도 50→58 ·
# 감지 360→430 · 폭발 70→105. HP 1은 유지 · "멀리서 한 발"이 정답인 상성(fire_boost 카운터)의
# 정체성이라, 접근을 허용했을 때의 대가(반경·추격)를 키우는 쪽으로 존재감을 만든다.
const SPEED: float = 58.0
const STALK_MULT: float = 1.6   # 1.4→1.6(2026-08-21 자폭병 존재감 강화)
const DETECT_X: float = 430.0
const DETECT_Y: float = 90.0
const ARM_RANGE: float = 90.0   # 이 거리에 들어오면 카운트다운 시작
const ARM_TIME: float = 0.7     # 카운트다운 길이
const BLAST_RADIUS: float = 105.0
const BLAST_DAMAGE: int = 1

# 엘리트 수치(elite_enemies_plan.md §2)
const ELITE_STALK_MULT: float = 1.8
const ELITE_DETECT_X: float = 480.0    # 일반 강화(430)보다 앞서게 상향(2026-08-21)
const ELITE_BLAST_RADIUS: float = 125.0

var state: int = State.ROAMING
var state_timer: float = 0.0

func _init() -> void:
	id = "bomber"
	base_hp = 1

func build_visual() -> Node2D:
	return CharacterArt.build_bomber(e)

func is_telegraphing() -> bool:
	return state == State.ARMING

# bomber는 자체 폭발만 · 평상시 근접 데미지 없음.
func can_touch() -> bool:
	return false

func tick(delta: float) -> void:
	e.apply_gravity(delta)
	var p := e.find_player()
	match state:
		State.ROAMING: _tick_roaming(delta, p)
		State.STALKING: _tick_stalking(p)
		State.ARMING: _tick_arming(delta)
	if e.dead:
		return   # 방금 터졌다
	e.flip_visual(e.dir < 0)
	e.move_and_slide()

# ─── 상태별 ───

func _tick_roaming(delta: float, p: Node2D) -> void:
	if e.hunt and p != null and not e.harmless:
		# 사냥 모드 · 감지 밖에서도 플레이어 쪽으로 전진(농성 맵 "밀려온다" 압박). 벽은 타넘기.
		e.dir = e.dir_to(p)
		e.velocity.x = float(e.dir) * SPEED
		e.try_hunt_hop()
	else:
		e.velocity.x = float(e.dir) * SPEED
		if e.global_position.x > e.origin_x + e.patrol_range:
			e.dir = -1
		elif e.global_position.x < e.origin_x - e.patrol_range:
			e.dir = 1
		if e.is_on_wall():
			e.dir = -e.dir
		# 발판 가장자리 감지
		if e.turn_at_edge(delta):
			e.velocity.x = float(e.dir) * SPEED
	if not e.harmless and p != null and _player_in_reach(p):
		state = State.STALKING

func _tick_stalking(p: Node2D) -> void:
	if p == null:
		state = State.ROAMING
		return
	e.dir = e.dir_to(p)
	e.velocity.x = float(e.dir) * SPEED * (ELITE_STALK_MULT if e.elite else STALK_MULT)
	if e.is_on_wall():
		if e.hunt:
			e.try_hunt_hop()   # 사냥 모드 · 엄폐에 막혀 멈추지 않고 타넘는다
		else:
			e.velocity.x = 0.0
	# 가장자리 · STALKING 빠름 → fast lookahead. 사냥 모드는 낙하 안전(평지 농성 맵)이라 생략
	# (엄폐 꼭대기에서 아래 지면이 lookahead 밖이라 동결되는 것 방지).
	if not e.hunt and e.is_on_floor() and not e.has_ground_ahead(e.dir, Enemy.EDGE_LOOKAHEAD_X_FAST):
		e.velocity.x = 0.0
	if e.global_position.distance_to(p.global_position) <= ARM_RANGE:
		state = State.ARMING
		state_timer = ARM_TIME
		e.velocity.x = 0.0
		SfxPlayer.play_at("enemy_bomber_beep", e.global_position)
	elif not _player_in_reach(p):
		state = State.ROAMING

func _tick_arming(delta: float) -> void:
	e.velocity.x = 0.0
	state_timer -= delta
	# 깜빡임 · 시간이 줄수록 빨라짐
	var freq: float = lerpf(6.0, 18.0, 1.0 - state_timer / ARM_TIME)
	e.blink(int(state_timer * freq) % 2 == 0, Color(1.8, 0.45, 0.45))
	if state_timer <= 0.0:
		_explode()

func _player_in_reach(p: Node2D) -> bool:
	return e.is_within(p, ELITE_DETECT_X if e.elite else DETECT_X, DETECT_Y)

# ─── 폭발 ───

func _explode() -> void:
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

# Bomber는 _explode가 폭발 SFX를 먼저 재생하므로 여기서 enemy_death는 생략 · 음향 중복 방지.
func on_death() -> void:
	pass
