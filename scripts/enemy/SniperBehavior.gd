class_name SniperBehavior
extends EnemyBehavior

# 저격수. 초소를 지키다가 사거리 안의 요원이 보이면 붉은 선으로 겨누고, 선이 하얗게 굳은 뒤 그 자리로 쏜다.
# 사거리 안인데 안 보이면 발판 끝으로 천천히 걸어가 사선을 연다. 요원이 그 발판 밑까지 파고들면 끝에서 물러선다.
# 맵이 제자리 경비(post)로 세운 저격수는 걷지 않는다. face 는 겨누기 전까지 바라보는 쪽이다.
# 상태 이름 대신 fire_timer 하나로 돈다. 줄어들다가 조준 시간 아래로 내려가면 겨누고, LOCK_TIME 아래면 선을 고정하고,
# 0이 되면 쏜다. 측면 둥지의 저격수(avoid_only 메타)는 더 느긋한 수치를 쓴다.
# 탐조등에 눈이 부신 동안(reel)에는 겨누지도 걷지도 못하고, 빛이 떠나면 처음부터 다시 겨눈다.
# 원래 Enemy.gd 의 _tick_sniper, 2026-12-22 분리.

# Sniper · 시야가 트여 있을 때만 발사
const FIRE_INTERVAL: float = 2.6
# 조준(붉은 조준선)→발사 시간 · 0.1s 상향(2026-08-25 사용자 "저격수 공격 타이밍 0.1초 늦춰").
const AIM_TIME: float = 0.8
# 재조준(압력 파일럿 2026-08-21, hp_survival_economy §4-A · 사용자 승인): 발사 직후·조준 중
# 시야 끊김 직후에는 다음 사이클 대기를 줄여 "한 번 피하고 서 있기"를 막는다. 예고(aim) 시간은
# 불변 · 보고 피할 수 있음은 유지, 유휴 간격만 줄어든다. 첫 조우(사거리 진입)는 풀 인터벌.
# 사거리 밖 이탈은 풀 리셋 · 전진(이탈)이 보상, 제자리가 비용.
const REAIM_GAP: float = 0.5        # 일반·엘리트: 발사 후 이 시간 뒤 재조준 시작
const NEST_REAIM_GAP: float = 1.2   # 둥지(회피 전용): 등반 여유 보존 · 완만한 재조준
# 저격수다운 사거리 · 플레이어 총알 사거리(495px)보다 충분히 길게.
# 플레이어가 사거리 안에 들어오면 LoS 체크 후 발사. 엄폐가 보일 만큼 길어야 진짜 저격수.
# 사거리 820 → 600(2026-08-29 사용자 "쓸데없이 먼 곳에서부터 차징"): 화면 반폭 640 안에서만
# 조준이 시작된다 · 화면 밖 저격수의 조준선이 먼저 들어오는 일이 없다.
const RANGE: float = 600.0
# 조준 고정 창 · 조준 마지막 0.3s는 조준선이 표적 위치에 멈춰 고정되고 그 자리로 쏜다(히트스캔
# 폐지 · 2026-08-29 "차징을 끊어도 이어서 사격하니 피할 방법이 없다"). 고정 뒤 점프·낙하·옆걸음
# = 빗나감, 엄폐물 뒤 = 막힘. 멈춘 선(백열)이 tell.
const LOCK_TIME: float = 0.3
# 자리 이동(2026-08-30 사용자 제안) · 자기 발판이 시야를 막는 건 의도("바닥을 뚫고 쏘는 건 비상식").
# 대신 사거리 안의 표적이 안 보이면 초소 반경(LEASH_X) 안에서 발판 가장자리 쪽으로 천천히
# 걸어가 사선을 연다. 걷는 모습 자체가 예고이고, 표적이 밑으로 파고들면 다시 걸어야 한다.
const WALK_SPEED: float = 42.0
const LEASH_X: float = 150.0
const EDGE_LOOKAHEAD: float = 12.0   # 가장자리까지 바싹(기본 36이면 발판이 계속 사선을 막는다)
# 자리 비우기(2026-12-23). 발판 끝은 요원이 올라서는 자리이기도 하다. 거기 붙어 서 있으면 뛰어오른 요원이 피할 틈 없이
# 저격수의 몸에 부딪힌다. 요원이 뛰어서 닿을 곳까지 파고들면 겨누던 선을 거두고 끝에서 물러서서 올라설 자리를 비운다.
# 벗어날 때는 제가 물러선 만큼, 요원이 뛰어오른 만큼 더 멀어져야 한다. 문턱이 하나면 제 걸음이나 요원의 뜀박질 때문에
# 물러섰다 다가섰다를 되풀이한다.
const FOOT_NEAR := Vector2(130.0, 190.0)   # 가로로 이만큼, 아래로 이만큼 안이면 발판 밑에 붙은 것이다. 두 번 뛰면 192px 오른다
const FOOT_FAR := Vector2(210.0, 385.0)
const LANDING_ROOM: float = 70.0           # 비워 두는 너비. 몸이 닿는 거리(36)에 한 걸음을 더한 만큼이다
const STEP_BACK_SPEED: float = 110.0
# 측면 단독 둥지(회피 전용) 저격수 · 등반/회피 맵(watchtower/rooftops/cooling)에서 아래를 너무 쉽게
# 쏴 등반이 막힌다는 피드백. 둥지 저격수만 사거리·조준·발사를 완화해 "한 둥지씩, 텔레그래프 보고 피하며"
# 오르게 한다. 전투 맵(subway/datacenter) 저격수는 avoid_only 미부착이라 그대로(영향 없음).
# 모래주머니/ㄴ자 발판으로는 하향 사격을 못 막는다(탄이 발판 밑으로 빠짐) → 압박 수치로 조정.
const NEST_RANGE: float = 600.0   # 700 → 600 (2026-08-29 · 화면 안 규칙 동일)
const NEST_AIM_TIME: float = 1.8    # 텔레그래프(붉은 조준선)=조준→발사 시간. 길게 잡아 등반 중 피할 여유. (+0.1s 2026-08-25)
const NEST_INTERVAL_MUL: float = 1.5  # 발사 간격 1.5배(2.6→3.9s) · 등반 중 피탄 횟수↓

# 엘리트 수치(elite_enemies_plan.md §2)
const ELITE_AIM_TIME: float = 0.65   # (+0.1s 2026-08-25 · 일반과 동일 폭)
const ELITE_FIRE_INTERVAL: float = 1.9          # risk3 0.7배 곱해도 1.33s · 회피 가능선

var fire_timer: float = 0.0
var aim_line: SniperAimLine = null
var aim_los_clear: bool = false
var aim_lock_point: Vector2 = Vector2.INF   # 조준 고정 지점(고정 창 진입 순간의 표적) · INF = 미고정
var home_x: float = NAN   # 초소 x(첫 틱에 기록) · 자리 이동 반경의 기준
var foe_at_foot: bool = false   # 요원이 발판 밑에 붙어 있는가
var _ring: SniperRangeRing = null
var gaze: float = NAN:           # 눈길이 향하는 각. 부채꼴이 떠 있는 동안만 있다. 몸 그림이 보고 총을 그쪽으로 돌린다
	get:
		return _ring.look if is_instance_valid(_ring) else NAN
var _charge: int = 0            # 겨누는 소리의 번호. 겨눔이 끝나거나 깨지면 이것으로 멎게 한다

func _init() -> void:
	id = "sniper"
	base_hp = 1
	hp_bonus_act5 = 1
	elite_hp = 3

# 저격수의 그림은 붙는 순간의 좌우를 제가 보는 쪽으로 삼고, 겨누거나 걸을 때만 돌아선다. 그래서 붙이기 전에 정해 둔다.
func build_visual() -> Node2D:
	var rig := SniperRig.new()
	if e.face < 0:
		rig.scale.x = -1.0
	return rig.mount(e, "sniper")

func setup() -> void:
	fire_timer = _interval()
	_ring = SniperRangeRing.new()
	_ring.sniper = self
	_ring.show_behind_parent = true
	e.add_child(_ring)

func is_telegraphing() -> bool:
	return aim_line != null

func tick(delta: float) -> void:
	var p := e.find_player()
	_walk_to_open_shot(delta, p)
	_ring.follow(p)  # 눈길이 닿는 데까지를 다시 그린다. 요원이 사거리를 벗어나거나 사라져도 지워지게 맨 앞에서 부른다
	if p == null:
		_clear_aim()
		return
	if e.global_position.distance_to(p.global_position) > shot_range():
		_clear_aim()
		fire_timer = _interval()
		return

	fire_timer -= delta
	if fire_timer <= LOCK_TIME:
		_hold_aim(p)
	elif fire_timer < _aim_time():
		_follow_aim(p)

	if fire_timer <= 0.0:
		# 재조준: 발사 후에도 사거리 안에 머물면 짧은 대기 뒤 곧바로 다음 조준 ·
		# "한 번 피하면 끝"이 아니라 피하는 동안 전진하거나 처치해야 한다.
		fire_timer = _reaim_timer()
		_fire()
		_clear_aim()

# 몸을 돌리는 것은 그림이 맡는다(SniperRig).
func reel(delta: float) -> void:
	e.velocity.x = 0.0
	e.apply_gravity(delta)
	e.move_and_slide()
	_ring.follow(null)                   # 앞이 보이지 않는 동안에는 눈길의 부채꼴도 거둔다
	_clear_aim()
	fire_timer = _reaim_timer()

# 저격수 · 조준 중(고정 포함) 피격 = 조준 취소 · "쏴서 끊는다"가 성립(2026-08-29).
func on_damaged() -> void:
	if aim_line != null:
		_clear_aim()
		fire_timer = _reaim_timer()

# 조준선은 스테이지에 붙어 있어서 저격수와 함께 사라지지 않는다.
func on_exit_tree() -> void:
	_clear_aim()

# ─── 자리 이동 ───

# 자리 이동. 사거리 안인데 안 보이면(자기 발판이나 엄폐에 가려서) 표적 쪽 가장자리로 천천히. 올라설 자리를 막고 있으면 물러선다.
# 조준 중이거나 자리를 지키는 저격수는 걷지 않는다.
func _walk_to_open_shot(delta: float, p: Node2D) -> void:
	if is_nan(home_x):
		home_x = e.global_position.x
	foe_at_foot = p != null and not _stays() and _at_foot(p)
	var pace: float = 0.0
	if p != null and e.is_on_floor() and aim_line == null and not _stays():
		var d: int = e.dir_to(p)
		if _blocks_landing(p):
			if e.has_ground_ahead(-d, EDGE_LOOKAHEAD):
				pace = float(-d) * STEP_BACK_SPEED
		elif e.global_position.distance_to(p.global_position) <= shot_range() and not _has_line_of_sight(p):
			var next_x: float = e.global_position.x + float(d) * WALK_SPEED * delta
			# 요원이 바로 밑이면 선다. 한 걸음에 요원을 지나치고 다음 틱에 되돌아와서, 몸이 매 틱 좌우로 뒤집힌다.
			var below: bool = absf(p.global_position.x - e.global_position.x) <= WALK_SPEED * delta
			# 물러선 자리에서는 몇 걸음 더 넓게 비워 두고 선다. 비워 둘 너비까지만 다가가면 한 걸음 다가가고 한 걸음 물러서기를 되풀이한다.
			var edge: float = LANDING_ROOM + 20.0 if foe_at_foot else EDGE_LOOKAHEAD
			if not below and absf(next_x - home_x) <= LEASH_X and not e.is_on_wall() and e.has_ground_ahead(d, edge):
				pace = float(d) * WALK_SPEED
	e.velocity.x = pace
	if pace != 0.0:
		e.flip_visual(pace < 0.0)
	e.apply_gravity(delta)
	e.move_and_slide()

# 요원이 발판 밑에 붙었는가. 붙은 뒤에는 넓은 문턱으로 본다. 발판에 올라선 요원도 멀어질 때까지는 붙어 있는 것으로 친다.
func _at_foot(p: Node2D) -> bool:
	var gap: Vector2 = p.global_position - e.global_position
	if foe_at_foot:
		return absf(gap.x) < FOOT_FAR.x and gap.y < FOOT_FAR.y
	return absf(gap.x) < FOOT_NEAR.x and gap.y > 24.0 and gap.y < FOOT_NEAR.y

# 요원이 올라설 발판 끝을 몸으로 막고 서 있는가.
func _blocks_landing(p: Node2D) -> bool:
	return foe_at_foot and not e.has_ground_ahead(e.dir_to(p), LANDING_ROOM)

# ─── 조준 ───

# 조준 구간. 보이는 동안 선이 표적을 따라가고, 가려지면 처음부터 다시 겨눈다.
func _follow_aim(p: Node2D) -> void:
	# 화면에 보이지 않는 저격수는 겨누지 않는다. 겨누는 도중에 화면 끝에 걸친 것까지는 봐준다.
	# 올라설 자리를 비울 때도 겨누지 않는다. 선이 하얗게 굳은 뒤라면 그 한 발은 쏘고 물러선다.
	aim_los_clear = _has_line_of_sight(p) and e.on_screen(12.0 if aim_line == null else -40.0) and not _blocks_landing(p)
	if not aim_los_clear:
		# 시야 끊김 → 발사 취소, 조준 다시 처음부터. 재조준: 엄폐 빼꼼 반복이
		# 사이클 리셋 파밍이 되지 않게 짧은 대기 후 곧바로 다시 조준(예고 시간은 그대로).
		_clear_aim()
		fire_timer = _reaim_timer()
		return
	if aim_line == null:
		_start_aim()
	# 발사 임박도(0=조준 시작, 1=발사 직전) · 조준선이 굵고 밝아진다.
	_update_aim(p, clampf(1.0 - fire_timer / _aim_time(), 0.0, 1.0))

# 조준 고정 창 · 진입 순간의 표적 위치에 조준선을 멈춘다. 그 뒤엔 표적을 따라가지도,
# 시야를 다시 보지도 않고 그 자리로 쏜다(LOCK_TIME 주석).
func _hold_aim(p: Node2D) -> void:
	if aim_lock_point != Vector2.INF:
		return
	if aim_los_clear and aim_line != null:
		aim_lock_point = _chest(p)
		aim_line.lock(_muzzle(), aim_lock_point)
	else:
		# 고정 시점에 시야 없음(엄폐) → 취소·재조준.
		_clear_aim()
		fire_timer = _reaim_timer()

func _start_aim() -> void:
	aim_line = SniperAimLine.new()
	e.get_parent().add_child(aim_line)
	# 선이 굳는 순간에 걸쇠가 물리는 소리라서 조준 시간마다 따로 지었다(tools/sfx_day.py 가 위의 상수를 읽는다). 한 소리를 함께 쓰면 틀린 때를 알려 준다.
	_charge = SfxPlayer.play_at("enemy_sniper_charge", e.global_position, 0.0, 1.0, "sniper_nest" if _is_nest() else ("sniper_quick" if e.elite else ""))

func _update_aim(p: Node2D, prog: float) -> void:
	aim_line.track(_muzzle(), _chest(p), prog)

func _clear_aim() -> void:
	aim_lock_point = Vector2.INF
	if aim_line != null:
		aim_line.queue_free()
		aim_line = null
	SfxPlayer.hush(_charge)
	_charge = 0

# ─── 발사 ───

# 고정 지점으로 발사 · 총구에서 고정 지점을 지나 사거리 끝까지 레이를 쏘고, 지형(층 1)이나
# 플레이어 몸(층 2)에 처음 닿는 곳이 착탄점. 플레이어가 고정 뒤 비켰으면 빗나가 벽·바닥에 박힌다.
func _fire() -> void:
	if e.harmless or aim_lock_point == Vector2.INF:
		return
	var player := e.find_player()
	if player == null:
		return
	var from: Vector2 = _muzzle()
	var dirv: Vector2 = aim_lock_point - from
	if dirv.length() < 1.0:
		return
	var to: Vector2 = from + dirv.normalized() * (shot_range() + 240.0)
	var query := PhysicsRayQueryParameters2D.create(from, to, 1 | 2)
	query.exclude = [e.get_rid()]
	var result: Dictionary = e.get_world_2d().direct_space_state.intersect_ray(query)
	var end: Vector2 = to
	var hit: bool = false
	if not result.is_empty():
		end = result.position
		hit = result.collider == player
	shots += 1
	SfxPlayer.play_at("enemy_sniper_fire", e.global_position)
	# 궤적은 그림 속 총구에서 시작한다. 판정의 시작점은 몸 가운데라 그대로 그리면 빛줄기가 저격수의 가슴을 덮는다.
	Fx.tracer(e.get_parent(), from.move_toward(end, minf(SniperRig.REACH, from.distance_to(end) * 0.8)), end)
	if hit:
		if player.has_method("take_hit"):
			player.take_hit(1, true, "저격수")
	else:
		# 빗나감 · 착탄 스파크만(피했다는 확인).
		Fx.hit_sparks(e.get_parent(), end, 0)

# ─── 재기 ───

func _muzzle() -> Vector2:
	return e.global_position + Vector2(0, -20)

func _chest(p: Node2D) -> Vector2:
	return p.global_position + Vector2(0, -28)

# 시야 · 지형(층 1)만 본다. 자기가 선 발판도 막는다 = 의도(2026-08-30 사용자 "바닥을 뚫고 쏘는 건
# 비상식"). 가려지면 _walk_to_open_shot 이 가장자리로 데려가 사선을 연다.
func _has_line_of_sight(p: Node2D) -> bool:
	return e.is_clear(_muzzle(), _chest(p)) and not SteamCloud.hides(_muzzle(), _chest(p))

# 측면 단독 둥지(회피 전용) 저격수 식별 · Stage가 spawn 직후 avoid_only 메타를 붙인다.
func _is_nest() -> bool:
	return e.has_meta("avoid_only")

# 자리를 옮기지 않는 저격수인가.
func _stays() -> bool:
	return e.post or _is_nest()

# 둥지 저격수는 사거리·조준 텔레그래프를 완화 · 한 둥지씩 상대하며 텔레그래프 보고 피해 오르게.
func shot_range() -> float:
	var lit: float = NEST_RANGE if _is_nest() else RANGE
	return minf(lit, LightsOut.KNOWN) if LightsOut.hides() else lit

func _aim_time() -> float:
	if _is_nest():
		return NEST_AIM_TIME
	return ELITE_AIM_TIME if e.elite else AIM_TIME

func _interval() -> float:
	var interval: float = ELITE_FIRE_INTERVAL if e.elite else FIRE_INTERVAL
	var base: float = interval * e.pressure_interval_mul()
	if _is_nest():
		base *= NEST_INTERVAL_MUL
	return base

# 재조준 타이머 · 예고 시간 + 짧은 대기. 풀 인터벌(_interval)은 첫 조우·사거리 이탈에만.
func _reaim_timer() -> float:
	var gap: float = NEST_REAIM_GAP if _is_nest() else REAIM_GAP
	return _aim_time() + gap
