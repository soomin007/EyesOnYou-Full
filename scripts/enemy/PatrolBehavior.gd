class_name PatrolBehavior
extends EnemyBehavior

# 순찰병. 발판 위를 오가다가 조금 떨어진 요원에게는 멈춰서 쏘고, 가까우면 붉게 깜빡인 뒤 돌진한다.
# ROAMING 에서 요원을 감지하면 거리에 따라 FIRING(조준, 발사, 대기를 되풀이한다)으로 가거나
# TELEGRAPH, CHARGING, RECOVERING 을 차례로 지나 다시 ROAMING 으로 돌아온다.
# ROAMING 의 걸음은 방패병 호위, 농성 사냥, 열차 대피, 평소 순찰의 네 가지이고 앞의 것이 이긴다.
# 원래 Enemy.gd 의 _tick_patrol, 2026-12-22 분리.

enum State { ROAMING, FIRING, TELEGRAPH, CHARGING, RECOVERING }

# Patrol · 평소 순찰 + 중거리 사격 + 근접 시 텔레그래프 후 돌진
const SPEED: float = 70.0
const CHARGE_SPEED: float = 280.0
const DETECT_X: float = 260.0
const DETECT_Y: float = 70.0
const TELEGRAPH_TIME: float = 0.45
const CHARGE_DURATION: float = 0.6
const RECOVERY: float = 1.0
# 사격 · DETECT 범위 안 + CHARGE 범위 밖일 때 멈춰서 발사. 근접하면 돌진으로 전환.
# 사용자 피드백: 돌진이 메인이라 거의 항상 돌진으로 가도록 · DETECT 260의 92% 지점.
# 사격 윈도우는 240~260px 좁게 남겨두어 가끔 한두 발만 쏘게.
const CHARGE_RANGE: float = 240.0
const FEIGN_AMBUSH_RANGE: float = 170.0   # §4 시선 거짓 · 이 거리 안으로 접근하면 각성(홱 돌아 기습)
const FIRE_INTERVAL: float = 1.5
const FIRE_AIM_TIME: float = 0.7  # 2026-06-06 사용자 피드백 · 1.0은 너무 느슨. 0.7로 살짝 조여 인식/반응을 빠르게 (Sniper와 동일). 여전히 텔레그래프 인지 + 회피 윈도우는 남김.
# 사격은 비슷한 높이의 표적에만 · 높이 차가 이보다 크면 사격 안 함(2026-06-14). 감시탑 입구처럼
# 플레이어가 아래서 좁은 발판으로 등반 중일 때 위 정찰병이 *내려쏘는* 불합리(점프 최고점에서만 겨우
# 반격 가능한데 한두 대 맞기 쉬움)를 해소. 근접 돌진은 그대로라 같은 높이로 붙으면 여전히 위협.
const FIRE_MAX_DY: float = 48.0
const BULLET_DAMAGE: int = 1
const ESCORT_GAP: float = 80.0            # 리더 뒤 유지 거리

# 엘리트 수치(elite_enemies_plan.md §2) · 텔레그래프 "시간"은 어디에도 안 건드림(§0.2)
const ELITE_SPEED: float = 85.0
const ELITE_CHARGE_SPEED: float = 330.0
const ELITE_RECOVERY: float = 0.6
const ELITE_BURST_GAP: float = 0.15       # 2연 버스트 간격 · 수평탄이라 점프 하나로 함께 회피

var state: int = State.ROAMING
var state_timer: float = 0.0
# FIRING phase 구분 · true면 조준 중(timer가면 발사), false면 쿨다운 중(timer가면 다시 조준 시작).
var fire_armed: bool = false
var feigning: bool = false      # §4 시선 거짓 · 각성을 숨긴 채 딴 데 보는 척 중인가
var wall_flip_cd: float = 0.0   # 벽 반전 쿨다운 · 기둥 사이 끼임 진동 방지(2026-08-25)

func _init() -> void:
	id = "patrol"
	base_hp = 2
	hp_bonus_act4 = 1
	hp_bonus_act5 = 2
	elite_hp = 6
	trim_half_w = 20.0
	trim_top_y = -56.0

func build_visual() -> Node2D:
	var v := CharacterArt.build_patrol(e)
	# 사용자: patrol 크기 키우기 · 콜리전과 함께 시각도 1.3배.
	if v != null:
		v.scale = Vector2(1.3, 1.3)
	return v

func setup() -> void:
	# §4 거짓 렌더 · 시선 거짓(딴 데 보는 척 기습). patrol 전용, 위장(_disguised)과 배타(한 적이 종류와
	# 각성을 동시에 속이면 과함 §4.1). 각성을 숨긴 채 정지·응시하다 근접 시 홱 기습. 지직거림 tell 공유.
	if e.feign_ambush and not e.is_disguised():
		feigning = true
		e.show_glitch()

func is_telegraphing() -> bool:
	return state == State.TELEGRAPH or state == State.CHARGING

func tick(delta: float) -> void:
	e.apply_gravity(delta)
	var p := e.find_player()
	if feigning:
		_tick_feign(p)
		e.move_and_slide()
		return

	# 호위 리더 유효성 · 해제/사망 리더는 해제(is_instance_valid가 항상 맨 앞, known_issues).
	if e.escort_leader != null and (not is_instance_valid(e.escort_leader) or bool(e.escort_leader.get("dead"))):
		e.escort_leader = null

	# 열차 대피 · 예고가 뜨면 조준(FIRING)은 접고 대피부터(살고 봐야 하니까). 돌진 계열은 유지.
	if is_finite(e.shelter_x) and state == State.FIRING:
		state = State.ROAMING
		fire_armed = false
		e.untint()

	match state:
		State.ROAMING: _tick_roaming(delta, p)
		State.FIRING: _tick_firing(delta, p)
		State.TELEGRAPH: _tick_telegraph(delta)
		State.CHARGING: _tick_charging(delta)
		State.RECOVERING: _tick_recovering(delta)

	e.flip_visual(e.dir < 0)
	e.move_and_slide()

# ─── 상태별 ───

func _tick_roaming(delta: float, p: Node2D) -> void:
	if e.escort_leader != null and p != null and not e.harmless:
		_walk_escort(p)
	elif e.hunt and p != null and not e.harmless:
		_walk_hunt(p)
	elif is_finite(e.shelter_x):
		_walk_shelter()
	else:
		_walk_beat(delta)
	# 대피 중엔 새 교전을 안 연다(열차부터) · 이미 걸린 돌진은 위 상태 분기가 이어 간다.
	if not e.harmless and p != null and not is_finite(e.shelter_x) and _player_in_reach(p):
		e.dir = e.dir_to(p)
		e.velocity.x = 0.0
		# 근접이면 돌진, 비슷한 높이의 중거리면 사격. 높이 차가 크면(등반 중) 사격하지 않고 순찰 유지.
		var dist_p: float = e.global_position.distance_to(p.global_position)
		if dist_p <= CHARGE_RANGE:
			state = State.TELEGRAPH
			state_timer = _telegraph_time()
		elif absf(p.global_position.y - e.global_position.y) <= FIRE_MAX_DY:
			state = State.FIRING
			fire_armed = true
			state_timer = FIRE_AIM_TIME

func _tick_firing(delta: float, p: Node2D) -> void:
	e.velocity.x = 0.0
	# 플레이어 방향 추적은 조준/쿨다운 둘 다에서 유지.
	if p != null:
		e.dir = e.dir_to(p)
	state_timer -= delta
	# 조준 phase 시각 효과 · 텔레그래프(빨강)와 구분되는 노란 점멸.
	if fire_armed:
		e.blink(int(state_timer * 10.0) % 2 == 0, Color(1.4, 1.4, 0.85))
	if state_timer > 0.0:
		return
	e.untint()
	if fire_armed:
		# 발사 순간 · 엘리트는 2연 버스트(수평탄이라 점프 하나로 함께 회피 가능, §2).
		if p != null and not e.harmless:
			_fire()
			if e.elite:
				# 2발째 · 짧은 지연 뒤 생존/트리 확인 후 발사(콜백 안전 가드, known_issues).
				e.get_tree().create_timer(ELITE_BURST_GAP).timeout.connect(_fire_second_shot)
		fire_armed = false
		state_timer = FIRE_INTERVAL * e.pressure_interval_mul()
	else:
		# 쿨다운 끝 · 상황에 따라 다음 행동 결정.
		if p == null or not _player_in_reach(p):
			state = State.ROAMING
		elif e.global_position.distance_to(p.global_position) <= CHARGE_RANGE:
			state = State.TELEGRAPH
			state_timer = _telegraph_time()
		else:
			fire_armed = true
			state_timer = FIRE_AIM_TIME

func _tick_telegraph(delta: float) -> void:
	e.velocity.x = 0.0
	state_timer -= delta
	# 머리/몸 빨갛게 깜빡 · 돌진 예고
	e.blink(int(state_timer * 10.0) % 2 == 0, Color(1.6, 0.55, 0.55))
	if state_timer <= 0.0:
		e.untint()
		state = State.CHARGING
		state_timer = CHARGE_DURATION

func _tick_charging(delta: float) -> void:
	e.velocity.x = float(e.dir) * (ELITE_CHARGE_SPEED if e.elite else CHARGE_SPEED)
	state_timer -= delta
	# 가장자리 도달 시 즉시 RECOVERING · 빠른 속도라 lookahead 80px
	var charge_edge_fall: bool = e.is_on_floor() and not e.has_ground_ahead(e.dir, Enemy.EDGE_LOOKAHEAD_X_FAST)
	if e.is_on_wall() or charge_edge_fall or state_timer <= 0.0:
		state = State.RECOVERING
		state_timer = ELITE_RECOVERY if e.elite else RECOVERY
		e.velocity.x = 0.0

func _tick_recovering(delta: float) -> void:
	e.velocity.x = 0.0
	state_timer -= delta
	if state_timer <= 0.0:
		e.origin_x = e.global_position.x  # 돌진 후 새 위치 기준으로 순찰
		state = State.ROAMING

# §4 시선 거짓 · 딴 데 보는 척: 각성을 숨긴 채 정지하고 플레이어 반대로 응시(안전해 보임).
# 근접(FEIGN_AMBUSH_RANGE)하면 홱 돌아 기습. 지직거림 tell이 항상 켜져 있어 fair(주의하면 알아챔).
func _tick_feign(p: Node2D) -> void:
	e.velocity.x = 0.0
	if p != null:
		e.flip_visual(p.global_position.x > e.global_position.x)   # 플레이어 반대(딴 데 봄)
		if e.global_position.distance_to(p.global_position) <= FEIGN_AMBUSH_RANGE:
			_spring_ambush(p)

# §4 시선 거짓 · 각성: 딴 데 보는 척을 풀고 홱 돌아 기습(압축 텔레그래프→돌진). tell 제거 + 언마스크.
func _spring_ambush(p: Node2D) -> void:
	feigning = false
	e.dir = e.dir_to(p)   # 홱 돌아 플레이어 향함
	e.velocity.x = 0.0
	e.unmask_flash()
	state = State.TELEGRAPH
	state_timer = _telegraph_time() * 0.5   # 압축 텔레그래프(기습 · 일반 돌진보다 짧게)

# ─── ROAMING 의 네 가지 걸음 ───

# 혼성 진형 호위 · 방패 리더 뒤(플레이어 반대쪽) ESCORT_GAP 지점을 따라붙는다.
# 방패가 전면 탄을 막는 동안 뒤에서 사격(사격/돌진 전환은 _tick_roaming의 공통 분기 그대로 ·
# 플레이어가 파고들면 대형을 깨고 나오는 것도 정상 행동).
func _walk_escort(p: Node2D) -> void:
	var lead_x: float = e.escort_leader.global_position.x
	var behind_x: float = lead_x - (1.0 if p.global_position.x > lead_x else -1.0) * ESCORT_GAP
	var ddx: float = behind_x - e.global_position.x
	if absf(ddx) > 12.0:
		e.dir = 1 if ddx > 0.0 else -1
		e.velocity.x = float(e.dir) * _speed() * 1.15
		if e.is_on_floor() and not e.has_ground_ahead(e.dir):
			e.velocity.x = 0.0
		else:
			e.try_hunt_hop()
	else:
		e.velocity.x = 0.0
		e.dir = e.dir_to(p)

# 사냥 모드 · 순찰 범위/벽 반전 무시, 플레이어 쪽으로 전진. 벽(엄폐)은 타넘기.
# 가장자리 검사도 생략(농성 맵은 평지 + 엄폐 꼭대기 통과라 낙하가 안전).
func _walk_hunt(p: Node2D) -> void:
	e.dir = e.dir_to(p)
	e.velocity.x = float(e.dir) * _speed()
	e.try_hunt_hop()

# 대피 걸음 · 가까운 벽감으로 서둘러 이동, 도착하면 홀드(열차 세이프 밴드 안).
func _walk_shelter() -> void:
	var sdx: float = e.shelter_x - e.global_position.x
	if absf(sdx) > 12.0:
		e.dir = 1 if sdx > 0.0 else -1
		e.velocity.x = float(e.dir) * _speed() * 1.3
		if e.is_on_floor() and not e.has_ground_ahead(e.dir):
			e.velocity.x = 0.0
	else:
		e.velocity.x = 0.0

func _walk_beat(delta: float) -> void:
	e.velocity.x = float(e.dir) * _speed()
	if e.global_position.x > e.origin_x + e.patrol_range:
		e.dir = -1
	elif e.global_position.x < e.origin_x - e.patrol_range:
		e.dir = 1
	if wall_flip_cd > 0.0:
		wall_flip_cd -= delta
	elif e.is_on_wall():
		e.dir = -e.dir
		wall_flip_cd = Enemy.EDGE_FLIP_COOLDOWN
		# 기둥 끼임 수정(2026-08-25 사용자 보고 "순찰이 기둥에 끼어 버벅"):
		# 순찰 원점이 벽 너머면 위 범위 로직이 매 틱 벽 쪽으로 dir을 되돌려
		# 벽 반전과 영구 진동했다. 벽을 만나면 원점을 현재 위치로 재고정해
		# 순찰 대역이 닿을 수 있는 쪽으로 옮겨 앉는다(+반전 쿨다운).
		e.origin_x = e.global_position.x
	# 발판 가장자리 감지 · 떨어지지 않게 진행 방향에 ground 없으면 반전
	if e.turn_at_edge(delta):
		e.velocity.x = float(e.dir) * _speed()

# ─── 판단과 사격 ───

func _speed() -> float:
	return ELITE_SPEED if e.elite else SPEED

# Risk 3 루트에서는 적이 더 빨리 반응한다.
# 수치는 보수적으로 잡았으니 플레이테스트 후 조정 필요 (상의 항목).
func _telegraph_time() -> float:
	return TELEGRAPH_TIME * (0.6 if GameState.is_high_risk() else 1.0)

func _player_in_reach(p: Node2D) -> bool:
	return e.is_within(p, DETECT_X, DETECT_Y)

func _fire() -> void:
	shots += 1
	SfxPlayer.play_at("enemy_patrol_fire", e.global_position)
	var b := EnemyBullet.new()
	b.damage = BULLET_DAMAGE
	b.muzzle_flash = false   # 불꽃은 GuardRig 가 총구에 그린다. 탄은 몸 가까이에서 태어나 총구보다 뒤에 있다
	# 2026-06-05 사용자 피드백 · 발사가 수평이 아니라 살짝 비스듬해서 옆으로 날아옴.
	# Patrol은 sniper가 아니므로 정밀 조준 안 함. 그냥 자기 dir 방향으로 수평 발사.
	# 플레이어가 위/아래에 있으면 점프/숙임으로 회피 가능 · 정찰병 정체성에 맞음.
	var muzzle_y: float = -18.0
	b.velocity = Vector2(float(e.dir), 0.0) * EnemyBullet.BASE_SPEED
	b.global_position = e.global_position + Vector2(float(e.dir) * 8.0, muzzle_y)
	e.get_parent().add_child(b)

func _fire_second_shot() -> void:
	if not is_instance_valid(e) or e.dead or not e.is_inside_tree():
		return
	if e.find_player() != null and not e.harmless:
		_fire()
