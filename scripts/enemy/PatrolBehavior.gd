class_name PatrolBehavior
extends EnemyBehavior

# 순찰병. 요원을 모를 때는 발판 위를 오가고, 알아채면 270~410px 을 지키며 수평으로 쏜다.
# 요원이 170px 안으로 붙거나 두 번 쏘고도 끝나지 않으면 붉게 깜빡인 뒤 달려들어 총의 개머리로 친다. 바로 앞에 붙으면 달리지 않고
# 총을 어깨 위로 들었다가 친다(EnemyStrike). 몸이 닿는 것만으로는 다치지 않는다. 요원이 다른 층에 있으면 뛰어오르거나 내려온다.
# 요원보다 낮은 데서는 제자리에서 뛰어올라 요원의 높이에서 쏘고(EnemyLeap), 너무 높은 데서는 쏠 수 있는 높이까지 내려온다.
# 일반 모드에서는 곁의 방패병 뒤에 숨고(EnemyWall), 멀리에서 날아온 총알을 뛰어서 피한다(_duck_shot).
#
# 요원을 알아채는 일은 EnemySenses 가, 동시에 겨누고 달려드는 수는 EnemyTurns 가, 층 옮기기는 EnemyFooting 이 맡는다.
# ROAMING 은 "공격 동작을 하고 있지 않은 때"다. 요원을 모르면 순찰이고, 교전 중이면 자리 옮기기(_tick_manoeuvre)다.
# 공격은 세 갈래다. FIRING(조준, 발사, 자세 풀기)과 STRIKING(들기, 치기), 그리고 달려드는 TELEGRAPH, CHARGING. 뒤의 둘은 RECOVERING 으로 끝난다.
# 원래 Enemy.gd 의 _tick_patrol, 2026-12-22 분리. 2026-12-23 에 교전 행동을 새로 썼다(docs/design/fun_pass.md 3.2).

enum State { ROAMING, FIRING, TELEGRAPH, CHARGING, RECOVERING, STRIKING }

const SPEED: float = 70.0             # 요원을 모를 때의 순찰 걸음
const FIGHT_SPEED: float = 115.0      # 교전 중 자리를 옮기는 걸음. 요원(240)의 절반이라 거리를 맞출 뿐 따라잡지는 못한다
const GAPS: Array[float] = [270.0, 340.0, 410.0]   # 교전 중 지키려는 거리. 쏠 때마다 다음 값으로 옮겨 늘 같은 자리에 서지 않는다
const SWARM_SPEED: float = 168.0      # 떼로 몰려오는 경비(Enemy.swarm)가 다가오는 걸음과, 그들이 서려는 거리. 물러서지 않는다
const SWARM_GAPS: Array[float] = [130.0, 180.0, 230.0]
const GAP_SLACK: float = 26.0         # 지키려는 거리에서 이만큼은 어긋나도 움직이지 않는다
const ARM_GAP: float = 30.0           # 치지 않는 동안 요원이 이보다 가까우면 반걸음 물러선다. 두 사람이 겹쳐 한 몸으로 보이지 않게 한다
const BACK_GAP: float = 120.0      # 치고 난 다음에는 이만큼 물러난다. 요원의 코앞에 선 채로 쏘거나 또 치면 숨을 돌릴 틈이 없다
const SALLY_MOST: float = 1.6         # 앞이 막혀 이만큼 지나도 다 나오지 못하면 그 자리에서 싸운다
const SALLY_NEAR: float = 6.0         # 걸어 나올 자리(Enemy.sally)에 이만큼 가까워지면 다 나온 것이다
const FRIEND_GAP: float = 46.0        # 앞선 동료와 이만큼 가까우면 멈춘다. 둘이 겹쳐 하나로 보이지 않게 한다

# 사격
const FIRE_AIM_TIME: float = 0.7      # 조준. 보고 뛰거나 숨을 수 있는 길이라 줄이지 않는다(2026-06-06 사용자 피드백으로 1.0에서 0.7)
const FIRE_INTERVAL: float = 1.5      # 쏜 뒤 다시 겨눌 때까지
const FIRE_FOLLOW: float = 0.25       # 쏜 뒤 자세를 푸는 시간. 이 동안은 서 있어 되받아치기 좋다
const STAY_SLACK: float = 40.0        # 비켜선 자리가 사거리를 이만큼 벗어나도 잠깐은 그대로 선다. 곧바로 돌아가면 겹친 동료와 사이를 오락가락한다
const FIRE_RANGE: float = 460.0       # 탄 사거리(480) 바로 안쪽
const ACE_RANGE: float = 600.0        # 조준병은 긴 총을 들어 요원의 탄(495)이 닿지 않는 데서 먼저 겨눈다. 화면의 반(640)보다는 가깝다
const ACE_GAPS: Array[float] = [380.0, 440.0, 500.0]   # 조준병이 서는 거리. 다가오면 물러서지 않고 버티고 서서 쏜다
const HIGH_WAIT: float = 2.0           # 제자리 경비가 쏠 수 없는 자리에서 요원을 이만큼 보고 있으면 자리를 뜬다
const HIGH_LAND: float = 64.0          # 위에서 그만큼 내려다보기만 했으면 요원에게 이만큼까지 가까이 내려선다
const LEVEL_DY: float = 30.0          # 층이 이만큼 이내로 같을 때만 쏘고 들이받는다. 탄이 수평이라 이보다 어긋나면 어차피 맞지 않는다
const BULLET_DAMAGE: int = 1

# 조준병(Enemy.ace)의 겨눠 쏘기. 전에는 층이 다르면 아무도 쏘지 않아서 발판 하나만 올라서면 안전했다(2026-12-29 사용자 "수평으로만 날아오게 하는 게 맞을까").
# 요원은 수평으로만 쏘므로 받아칠 수 없는 공격이다. 그래서 붉은 줄을 먼저 보이고, 쏘기 직전에는 줄을 멈춘다. 움직이고 있으면 맞지 않는다.
# 처음에는 막 2부터 모든 정찰병이 이렇게 쐈는데, 같은 모습이 막에 따라 다르게 쏘면 억울하다는 지적을 받고 모습이 다른 적에게 옮겼다.
const SLANT_MOST: float = 0.86                   # 위아래로 돌릴 수 있는 각(라디안). 이보다 서면 팔이 꺾여 보인다
const SLANT_TIME: float = 0.75                   # 줄이 보이는 시간. 비키라는 신호는 줄이 하얘지는 것이므로 그 앞의 따라오는 시간만 줄였다(0.95에서)
const SLANT_LOCK: float = 0.24                   # 쏘기 전 이만큼은 줄이 멈춰 있다
const SLANT_REST: float = 1.5                    # 겨눠 쏜 다음 다시 겨눌 때까지
const SLANT_SHOTS: int = 2                       # 쏠 수 있는 자리면 이만큼 쏠 때까지 내려가지 않는다. 위의 경비를 먼저 잡으려면 뛰면서 쏴야 한다

# 달려들기. 요원의 앞까지 가면 치는 동작으로 끝난다(EnemyStrike.burst)
const CHARGE_RANGE: float = 170.0     # 돌진이 실제로 닿는 거리(280 x 0.6초 = 168). 예전 240은 가만히 선 요원에게도 닿지 않았다
const CHARGE_SPEED: float = 280.0
const TELEGRAPH_TIME: float = 0.45
const CHARGE_DURATION: float = 0.6
const RECOVERY: float = 1.0
const SHOTS_BEFORE_RUSH: int = 2      # 이만큼 쏘고도 끝나지 않으면 거리를 좁혀 들이받는다. 한자리에서 버티는 요원을 움직이게 한다
const STAY_TIME: float = 2.0
const RUSH_GAP: float = 140.0         # 들이받으려고 좁히는 거리
const PART_TIME: float = 0.8          # 다른 적과 겹쳐 있으면 쏘기를 이만큼까지 미루고 먼저 비켜선다. 갈 곳이 없으면 그 뒤로는 겹친 채로 쏜다

const FEIGN_AMBUSH_RANGE: float = 170.0   # §4 시선 거짓 · 이 거리 안으로 접근하면 각성(홱 돌아 기습)
const ESCORT_GAP: float = 80.0            # 리더 뒤 유지 거리

# 조준병의 총알 피하기(2026-12-27 사용자 "일반 모드에서는 애들을 좀 더 똑똑하게"). 멀리에서 쏜 총알만, 겨누거나 달려들지 않을 때만, 한 번 피하면 한동안 못 피한다.
# 가까이 붙어서 쏘거나 겨누는 틈에 쏘면 늘 맞는다. 붙어서 잡아야 회복 조각이 나오는 규칙과 같은 쪽을 가리킨다.
const HOP_FROM: float = 320.0             # 요원이 이보다 멀리 있어야 보고 피한다. 지키는 거리 셋 가운데 가장 가까운 자리에서는 못 피한다
const HOP_SEE: Vector2 = Vector2(0.13, 0.24)      # 총알이 닿기까지 이만큼(초) 남았을 때 뛴다. 이보다 늦으면 몸이 다 뜨기 전에 맞는다
const HOP_UP: float = 440.0               # 솟는 속도. 발이 69px 까지 뜬다
const HOP_OVER: float = 36.0              # 발에서 이 높이까지의 총알을 넘을 수 있다. 서서 쏜 총알은 31px 이고, 뛰면서 쏜 총알은 그보다 높아서 못 피한다
const HOP_REST: float = 3.2               # 다시 피하기까지. 그사이의 총알은 맞는다
const ELITE_HOP_REST: float = 2.0

# 엘리트 수치(elite_enemies_plan.md §2) · 텔레그래프 "시간"은 어디에도 안 건드림(§0.2)
const ELITE_SPEED: float = 85.0
const ELITE_FIGHT_SPEED: float = 135.0
const ELITE_CHARGE_SPEED: float = 330.0
const ELITE_RECOVERY: float = 0.6
const ELITE_BURST_GAP: float = 0.15       # 2연 버스트 간격 · 수평탄이라 점프 하나로 함께 회피

var state: int = State.ROAMING
var state_timer: float = 0.0
var fire_armed: bool = false    # FIRING 안에서 true 면 조준 중, false 면 쏜 뒤 자세를 푸는 중
var fire_cd: float = 0.0        # 다시 겨눌 수 있을 때까지 남은 시간
var volley: int = 0              # 마지막으로 들이받은 뒤 쏜 횟수
var gap_slot: int = 0           # GAPS 의 몇 번째 거리를 지키는가
var cornered: bool = false      # 물러설 곳이 없는가. 그러면 맞받아 들이받는다
var boxed: bool = false         # 뒤가 막혀 나섰는데 앞도 막혔는가. 다음에 쏠 때까지 그 자리에 선다. 아니면 좁은 자리의 끝에서 끝으로 쉬지 않고 오간다
var held: float = 0.0           # 다른 적과 겹쳐서 쏘기를 미룬 시간. 떨어지면 다시 0이다
var sallied: float = 0.0        # 문 밖으로 걸어 나오기 시작한 뒤 지난 시간(Enemy.sally)
var stay: float = 0.0           # 비켜선 자리에 이만큼 더 머문다
var feigning: bool = false      # §4 시선 거짓 · 각성을 숨긴 채 딴 데 보는 척 중인가
var foot: EnemyFooting = null
var wall: EnemyWall = null
var leap: EnemyLeap = null
var strike: EnemyStrike = null
var useless: float = 0.0        # 요원이 보이는데 이 자리에서는 쏠 수 없는 채로 지난 시간
var perched: float = 0.0        # 요원보다 높은 데 서서 내려다보기만 한 시간
var leaned: int = 0             # 이 자리에서 비스듬히 쏜 횟수. 같은 층에 서면 다시 0이다
var aslant: bool = false        # 지금 겨누거나 방금 쏜 것이 다른 층으로 비스듬히 쏘는 것인가
var line: SniperAimLine = null  # 그때 보이는 줄
var hop_cd: float = 0.0         # 총알을 다시 피할 수 있을 때까지 남은 시간
var slant: float = 0.0          # 어두운 방에서 겨눈 각(라디안, 아래가 양수). 본편의 순찰병은 수평으로만 쏜다
# 뛰기 전에 웅크린 중인가. 그림(GuardRig)이 읽는다.
var crouching: bool:
	get: return foot != null and (foot.crouching() or leap.coiling(state_timer))
# 일어서거나 뛰어올라서, 총을 어깨에 붙이고 쏘는 중인가. 그림이 읽는다.
var raised: bool:
	get: return leap != null and leap.raised
# 총을 들고 있는가, 내지르고 있는가. 이것도 그림이 읽는다.
var winding: bool:
	get: return strike != null and strike.winding
var swinging: bool:
	get: return strike != null and strike.swinging

func _init() -> void:
	id = "patrol"
	base_hp = 3                 # 어느 막에서나 같다. 조준병은 한 발을 더 버틴다(Enemy.ACE_TOUGH)
	elite_hp = 9
	easy_hp = Vector2i(2, 6)
	trim_half_w = 20.0
	trim_top_y = -56.0
	wakes = true

func build_visual() -> Node2D:
	var v := CharacterArt.build_patrol(e)
	# 사용자: patrol 크기 키우기 · 콜리전과 함께 시각도 1.3배.
	if v != null:
		v.scale = Vector2(1.3, 1.3)
	return v

func setup() -> void:
	foot = EnemyFooting.new(e)
	wall = EnemyWall.new(e)
	leap = EnemyLeap.new(e)
	strike = EnemyStrike.new(e)
	gap_slot = birth_order() % GAPS.size()   # 난수를 쓰면 그 뒤의 모든 우연이 밀린다. 태어난 순서로 나눈다
	# §4 거짓 렌더 · 시선 거짓(딴 데 보는 척 기습). patrol 전용, 위장(_disguised)과 배타(한 적이 종류와
	# 각성을 동시에 속이면 과함 §4.1). 각성을 숨긴 채 정지·응시하다 근접 시 홱 기습. 지직거림 tell 공유.
	if e.feign_ambush and not e.is_disguised():
		feigning = true
		e.show_glitch()

func is_telegraphing() -> bool:
	return state == State.TELEGRAPH or state == State.CHARGING or state == State.STRIKING or (state == State.FIRING and fire_armed)

func turn() -> int:
	if state == State.TELEGRAPH or state == State.CHARGING or state == State.STRIKING:
		return Turn.RUSH
	return Turn.AIM if state == State.FIRING and fire_armed else Turn.NONE

func rushing() -> bool:
	return state == State.CHARGING or strike.swinging

func pretending() -> bool:
	return feigning

func on_notice() -> void:
	super()
	_stand_down()

# 딴청을 피우다 맞으면 들통난 것이다. 다른 순찰병처럼 알아채고 싸운다.
func on_damaged() -> void:
	if feigning:
		feigning = false
		e.unmask_flash()

func tick(delta: float) -> void:
	e.apply_gravity(delta)
	var p := e.find_player()
	if feigning:
		_tick_feign(p)
		e.walk()
		return
	fire_cd = maxf(fire_cd - delta, 0.0)
	hop_cd = maxf(hop_cd - delta, 0.0)
	strike.cd = maxf(strike.cd - delta, 0.0)

	# 호위 리더 유효성 · 해제/사망 리더는 해제(is_instance_valid가 항상 맨 앞, known_issues).
	if e.escort_leader != null and (not is_instance_valid(e.escort_leader) or bool(e.escort_leader.get("dead"))):
		e.escort_leader = null

	# 열차 대피 · 예고가 뜨면 조준(FIRING)은 접고 대피부터(살고 봐야 하니까). 돌진 계열은 유지.
	if is_finite(e.shelter_x) and state == State.FIRING:
		_stand_down()

	match state:
		State.ROAMING: _tick_roaming(delta, p)
		State.FIRING: _tick_firing(delta, p)
		State.TELEGRAPH: _tick_telegraph(delta)
		State.CHARGING: _tick_charging(delta, p)
		State.STRIKING: _tick_striking(delta, p)
		State.RECOVERING: _tick_recovering(delta)

	e.flip_visual(e.dir < 0)
	e.walk()

func reel(delta: float) -> void:
	if is_telegraphing():
		e.untint()
	state = State.ROAMING
	fire_armed = false
	leap.drop()
	foot.let_go()
	strike.drop()
	_drop_line()
	super(delta)

# 줄은 방에 붙어 있어서 경비와 함께 사라지지 않는다.
func on_death() -> void:
	_drop_line()
	super()

func on_exit_tree() -> void:
	_drop_line()
	super()

func step_aside(delta: float, way: int) -> void:
	_stand_down()
	super(delta, way)

# ─── 상태별 ───

func _tick_roaming(delta: float, p: Node2D) -> void:
	if foot.tick(delta):
		return
	if is_finite(e.shelter_x):
		walk_shelter(_speed() * 1.3)   # 대피 중엔 새 교전을 안 연다(열차부터) · 이미 걸린 돌진은 위 상태 분기가 이어 간다
	elif not tick_calm(delta, _speed()) and p != null:
		_tick_manoeuvre(delta, p)

# 교전 중 자리 옮기기. 공격할 수 있으면 공격하고, 아니면 다음 공격을 위해 움직인다.
func _tick_manoeuvre(delta: float, p: Node2D) -> void:
	if not e.is_on_floor():
		e.velocity.x = stride   # 턱을 넘는 중
		return
	e.dir = e.dir_to(p)
	if _duck_shot(p):
		return
	if NightRules.on and NightRules.stage.alarm.calls(e):
		e.velocity.x = 0.0      # 무전을 치는 동안에는 쏘지도 움직이지도 않는다
		return
	if e.senses.sees and strike.ready(p):
		_start_strike(p)
		return
	if is_finite(e.sally) and _sally_out(delta, p):
		return
	wall.look(delta, p)
	var gap: float = absf(p.global_position.x - e.global_position.x)
	var level: bool = absf(e.senses.player_floor - e.global_position.y) <= LEVEL_DY or (NightRules.on and _bears(p))
	foot.leaps = leap.most() if _jumps() else 0.0
	var low: bool = _jumps() and leap.low(e.senses.player_floor)
	perched = perched + delta if gap <= FIRE_RANGE and e.senses.player_floor - e.global_position.y > LEVEL_DY else 0.0
	foot.land_gap = EnemyFooting.LAND_GAP if perched < HIGH_WAIT else HIGH_LAND
	var rushing: bool = (volley >= SHOTS_BEFORE_RUSH or cornered) and not NightRules.on and not _longs()
	if e.escort_leader == null and part(delta):
		stay = STAY_TIME
		return
	stay -= delta
	var shared: bool = overlapping()
	if not shared:
		held = 0.0
	elif absf(gap - _gaps()[gap_slot]) <= GAP_SLACK:
		gap_slot = (gap_slot + 1) % GAPS.size()   # 이 거리에는 누가 먼저 서 있다. 다음 거리로 옮긴다
	if level and not NightRules.on and gap < (BACK_GAP if strike.cd > 0.0 and not e.swarm and not _longs() else ARM_GAP) and _fight_walk(-e.dir, p):
		return
	if level and e.senses.sees and e.on_screen():
		# 앞이 끊겼으면 달려들지 않고 쏜다. 달려들어도 한 걸음 만에 멈추니, 옆 발판의 요원 앞에서 붉게 번쩍이기만 되풀이한다.
		if gap <= CHARGE_RANGE and strike.cd <= 0.0 and not NightRules.on and e.can_rush(gap) and EnemyTurns.may_rush(e):
			_start_charge()
			return
		if fire_cd <= 0.0 and not low and gap <= (ACE_RANGE if _longs() else FIRE_RANGE) and EnemyTurns.may_aim(e):
			if e.ace and not NightRules.on:
				if (not shared or held >= PART_TIME) and _leans(p):
					_take_line()
					return
			elif not shared or held >= PART_TIME:
				state = State.FIRING
				fire_armed = true
				EnemyTurns.aimed()
				state_timer = NightRules.aim_time() if NightRules.on else FIRE_AIM_TIME
				_bears(p)
				e.velocity.x = 0.0
				return
			held += delta
	elif not level and fire_cd <= 0.0 and _leans(p) and EnemyTurns.may_aim(e):
		_take_line()
		return
	if low and fire_cd <= 0.0 and e.on_screen() and (not shared or held >= PART_TIME) and leap.open(e.global_position.x, p) and EnemyTurns.may_aim(e):
		_take_leap()
		return
	if e.post:
		_weigh_post(delta, p, level, gap)
	if e.escort_leader != null:
		_walk_escort(p)
	elif stay > 0.0 and gap <= FIRE_RANGE + STAY_SLACK:
		e.velocity.x = 0.0      # 방금 비켜선 자리다. 지키려던 거리로 곧바로 돌아가면 또 겹친다
	elif not level and leaned < SLANT_SHOTS and _leans(p):
		e.velocity.x = 0.0
	elif level:
		leaned = 0
		_keep_gap(p, gap, RUSH_GAP if rushing else _gaps()[gap_slot])
	elif not Flight.live.is_empty():
		_take_stairs(p)
	elif foot.seek(e.senses.player_floor, p, FIRE_RANGE if e.hunt else INF):
		pass
	elif perched >= HIGH_WAIT and _jumps() and gap <= foot.land_gap + 30.0 and foot.leap_over(e.senses.player_floor, p):
		perched = 0.0
	elif _can_find_shot(delta, p, low, level):
		var to: float = _shot_spot(0.0, p) - e.global_position.x      # 머리 위가 트인 데로 나와서 뛰거나, 요원이 보이는 데로 물러나서 겨눈다
		_fight_walk(0 if absf(to) <= EnemyLeap.HERE else int(signf(to)), p)
	elif is_finite(foot.under_perch(delta, e.senses.player_floor, p)):
		_fight_walk(int(signf(foot.under_perch(0.0, e.senses.player_floor, p) - e.global_position.x)), p, true)      # 오를 수 있는 발판의 밑으로 간다
	else:
		# 다른 층에 있다. 옮겨 갈 자리를 찾아 요원 쪽으로 다가가되 바로 밑이나 위에서는 멈춘다.
		_fight_walk(e.dir if gap > foot.land_gap + 30.0 else 0, p)

# 문 밖의 정해진 자리까지 걸어 나온다. 앞사람을 앞지르지 않으므로 앞장이 맨 앞에 선 채로 나온다. 다 나왔거나 요원이 이미 지나갔으면 false.
func _sally_out(delta: float, p: Node2D) -> bool:
	var way: int = int(signf(e.sally - e.global_position.x))
	sallied += delta
	if sallied < SALLY_MOST and absf(e.sally - e.global_position.x) > SALLY_NEAR and way == e.dir and _fight_walk(way, p):
		return true
	e.sally = INF
	return false

# 제자리 경비도 쏠 수 없는 높이에서 요원을 보고 있기만 하면 자리를 뜬다. 그대로 두면 문을 지키는 단 위에서 내려다보기만 한다.
func _weigh_post(delta: float, p: Node2D, level: bool, gap: float) -> void:
	if level or not (_jumps() or _longs()) or gap > FIRE_RANGE or not e.on_screen() or _can_find_shot(delta, p, _jumps() and leap.low(e.senses.player_floor), level):
		useless = 0.0
		return
	useless += delta
	if useless >= HIGH_WAIT:
		e.post = false

# 다른 층에 있는 요원을 쏠 수 있는 자리가 걸어갈 만한 데 있는가. 순찰병은 거기서 뛰어오르고, 조준병은 거기서 총을 기울인다.
func _can_find_shot(delta: float, p: Node2D, low: bool, level: bool) -> bool:
	return (low or (_longs() and not level)) and is_finite(_shot_spot(delta, p))

func _shot_spot(delta: float, p: Node2D) -> float:
	return leap.spot(delta, p, _gaps()[gap_slot], _leans_from if _longs() else leap.open)

# 뛰어올라 쏘기 시작한다(EnemyLeap).
func _take_leap() -> void:
	state = State.FIRING
	fire_armed = true
	leap.begin()
	EnemyTurns.aimed()
	state_timer = leap.span(e.senses.player_floor)
	stride = 0.0                # 뜬 채로 옆으로 흐르지 않는다
	e.velocity.x = 0.0

# 붉은 줄을 긋고 겨누기 시작한다(조준병).
func _take_line() -> void:
	state = State.FIRING
	fire_armed = true
	aslant = true
	EnemyTurns.aimed()
	state_timer = SLANT_TIME
	e.velocity.x = 0.0
	line = SniperAimLine.new()
	line.thin = 0.55
	e.get_parent().add_child(line)

# 요원이 있는 층으로 계단을 걸어서 간다. 계단이 있는 방에서는 발판으로 뛰어오르지 않는다. 길이 없으면 요원을 보고 선다.
func _take_stairs(p: Node2D) -> void:
	var to: float = Flight.leg(e.global_position, Vector2(p.global_position.x, e.senses.player_floor))
	e.velocity.x = 0.0
	if not is_finite(to) or absf(to - e.global_position.x) <= 2.0:
		return
	var way: int = 1 if to > e.global_position.x else -1
	if e.post and (e.global_position.x - e.home.x) * float(way) > e.patrol_range:
		return
	e.stairs.climbing = e.senses.player_floor < e.global_position.y - 8.0
	if e.has_ground_ahead(way) and (not _walled(way) or e.try_hop(way)):
		e.velocity.x = float(way) * NightRules.fight_speed()
		stride = e.velocity.x

func _keep_gap(p: Node2D, gap: float, want: float) -> void:
	if gap > want + GAP_SLACK:
		if not _fight_walk(e.dir, p):
			volley = 0          # 더 다가갈 길이 없다. 다음 발까지는 여기 서서 쏜다. 바로 물러서면 좁은 발판에서 끝과 끝을 오간다
			boxed = true
			cornered = false
	elif gap < want - GAP_SLACK and not cornered and not boxed and not e.swarm and not _longs():
		# 등 뒤의 턱은 뛰어넘지 않는다. 넘으면 요원과 높이가 달라져 도로 다가오고, 내려서면 또 물러서기를 끝없이 되풀이한다.
		cornered = _walled(-e.dir) or not _fight_walk(-e.dir, p)
	else:
		e.velocity.x = 0.0

func _start_charge() -> void:
	state = State.TELEGRAPH
	state_timer = TELEGRAPH_TIME
	e.velocity.x = 0.0

func _tick_firing(delta: float, p: Node2D) -> void:
	e.velocity.x = 0.0
	state_timer -= delta
	if fire_armed:
		if p == null or not e.on_screen(0.0):
			_stand_down()   # 화면 밖으로 나간 채로는 쏘지 않는다
			return
		if aslant and state_timer > SLANT_LOCK and not _at_angle(p):
			_stand_down()   # 가려졌거나 총을 돌릴 수 없는 자리로 갔다
			fire_cd = 0.4
			return
		if leap.on and not leap.flying:
			if not leap.low(e.senses.player_floor) or not leap.open(e.global_position.x, p):
				_stand_down()   # 요원이 다른 층으로 갔거나 가려졌다
				fire_cd = 0.4
				return
			if leap.hops(e.senses.player_floor) and state_timer <= leap.up_time(e.senses.player_floor):
				leap.launch()
		if not leap.flying and (not aslant or state_timer > SLANT_LOCK):
			e.dir = e.dir_to(p)
		if aslant:
			_draw_line()
		# 조준 표시 · 돌진 예고(빨강)와 구분되는 노란 점멸.
		# 어두운 방에서는 총구에서 뻗는 붉은 줄이 대신 알린다(NightMarks).
		if NightRules.on:
			if state_timer > NightRules.AIM_LOCK and e.senses.sees:
				_bears(p)             # 쏘기 직전에는 붉은 줄이 멈춘다. 그때 줄에서 비키면 맞지 않는다
		else:
			e.blink(int(state_timer * 10.0) % 2 == 0, Color(1.4, 1.4, 0.85))
		if state_timer > 0.0:
			return
		e.untint()
		if not e.harmless:
			_fire()
			# 대형 로봇은 두 발, 기관총을 든 로봇은 세 발을 잇달아 쏜다. 짧은 지연 뒤 생존/트리 확인 후 발사(콜백 안전 가드, known_issues).
			for i in (2 if e.arms == Arms.MG else 1 if e.elite else 0):
				e.get_tree().create_timer(ELITE_BURST_GAP * float(i + 1), false).timeout.connect(_fire_second_shot)
		fire_armed = false
		leap.shot()
		if aslant:
			leaned += 1
			line.queue_free()       # 총은 자세를 풀 때까지 기울인 채로 둔다
			line = null
		state_timer = FIRE_FOLLOW + (ELITE_BURST_GAP if e.arms == Arms.MG else 0.0)
		volley += 1
		boxed = false
		gap_slot = (gap_slot + 1) % GAPS.size()
	elif state_timer <= 0.0:
		state = State.ROAMING
		leap.drop()
		fire_cd = (NightRules.FIRE_GAP if NightRules.on else (SLANT_REST if aslant else FIRE_INTERVAL)) - FIRE_FOLLOW
		_drop_line()

func _tick_telegraph(delta: float) -> void:
	e.velocity.x = 0.0
	state_timer -= delta
	# 머리/몸 빨갛게 깜빡 · 돌진 예고
	e.blink(int(state_timer * 10.0) % 2 == 0, Color(1.6, 0.55, 0.55))
	if state_timer <= 0.0:
		e.untint()
		state = State.CHARGING
		state_timer = CHARGE_DURATION

# 총을 어깨 위로 든다. 걸음은 내지를 때까지 멈춘다.
func _start_strike(p: Node2D) -> void:
	state = State.STRIKING
	stride = 0.0
	strike.begin(p)

# 치고 나면 숨을 고른다. 달려들어 쳤을 때는 달려든 다음만큼, 서서 쳤을 때는 조금 짧게 쉰다.
func _tick_striking(delta: float, p: Node2D) -> void:
	if strike.tick(delta, p):
		_catch_breath((ELITE_RECOVERY if e.elite else RECOVERY) if strike.rushed else EnemyStrike.REST)

func _catch_breath(secs: float) -> void:
	state = State.RECOVERING
	state_timer = secs
	e.velocity.x = 0.0
	volley = 0
	cornered = false

func _tick_charging(delta: float, p: Node2D) -> void:
	e.velocity.x = float(e.dir) * (ELITE_CHARGE_SPEED if e.elite else CHARGE_SPEED)
	state_timer -= delta
	if strike.meets(p):
		state = State.STRIKING
		strike.burst()
		return
	# 발판 끝에 닿으면 선다. 전에는 80px 앞에서 서서, 끝에 선 요원은 가만히 있어도 닿지 않았다(2026-12-23).
	var charge_edge_fall: bool = e.is_on_floor() and e.cliff_ahead()
	# 앞을 막은 벽만 본다. 등 뒤의 벽까지 치면, 벽에 부딪히고 돌아선 순찰병이 한 걸음도 못 떼고 제자리에서 번쩍이기만 되풀이한다.
	var walled: bool = e.is_on_wall() and e.get_wall_normal().x * float(e.dir) < 0.0
	if walled or charge_edge_fall or state_timer <= 0.0 or will_overlap(state_timer):
		_catch_breath(ELITE_RECOVERY if e.elite else RECOVERY)

func _tick_recovering(delta: float) -> void:
	if not part(delta):              # 여럿이 같은 자리까지 달려들었으면 숨을 고르면서 비켜선다
		e.velocity.x = 0.0
	state_timer -= delta
	if state_timer <= 0.0:
		e.origin_x = e.global_position.x  # 돌진 후 새 위치 기준으로 순찰
		state = State.ROAMING

# 겨누던 총을 내린다. 겨누지 않았으면 색도 그대로 둔다. 맞아서 알아챈 순간에도 불려서, 지우면 맞은 번쩍임이 사라진다.
func _stand_down() -> void:
	if state == State.FIRING:
		state = State.ROAMING
		e.untint()
	fire_armed = false
	leap.drop()
	_drop_line()

func _drop_line() -> void:
	aslant = false
	e.gun_tilt = 0.0
	if line != null:
		line.queue_free()
		line = null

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
	e.senses.rouse()
	state = State.TELEGRAPH
	state_timer = TELEGRAPH_TIME * 0.5   # 압축 텔레그래프(기습이라 일반 돌진보다 짧다)

# ─── 걸음 ───

# 교전 중의 한 걸음. way 는 가는 쪽(0이면 선다)이고 몸은 늘 요원을 본다. 막혀서 못 가면 false.
# past 이면 앞의 동료를 지나쳐 간다. 갈 자리가 정해져 있을 때만 쓴다. 아직 요원을 못 본 동료의 뒤에 서면 끝없이 기다린다.
func _fight_walk(way: int, p: Node2D, past: bool = false) -> bool:
	e.velocity.x = 0.0
	stride = 0.0
	if way == 0:
		return true
	if e.post and (e.global_position.x - e.home.x) * float(way) > e.patrol_range:
		return false   # 제자리 경비는 지키던 자리에서 멀리 가지 않는다
	if way == e.dir and not past and _friend_ahead(way):
		return true
	var speed: float = ELITE_FIGHT_SPEED if e.elite else (NightRules.fight_speed() if NightRules.on else (SWARM_SPEED if e.swarm else FIGHT_SPEED))
	if e.is_on_floor():
		# 요원이 사거리 밖에 있으면 발판에서 내려서서 다가간다. 농성 맵의 적은 어디서든, 그 밖에는 도로 올라올 수 있는 데로만 내려선다.
		# 사거리 안에서는 요원보다 낮은 곳으로 내려서지 않는다.
		var near: bool = absf(p.global_position.x - e.global_position.x) <= FIRE_RANGE
		if not near and not e.hunt and foot.may_go_down(way, e.senses.player_floor):
			foot.step_off(float(way) * speed)
			return true
		if (near or not e.hunt) and foot.drops_under(way, e.senses.player_floor):
			return false
		if not e.hunt and not e.has_ground_ahead(way):
			if way == e.dir and foot.may_step_off(way, e.senses.player_floor, p):
				foot.step_off(float(way) * speed)
				return true
			return false
	stride = float(way) * speed
	e.velocity.x = stride
	if e.is_on_wall() and e.get_wall_normal().x * float(way) < 0.0:
		return e.try_hop(way)
	return true

# 앞에 같은 쪽으로 가는 동료가 바싹 있으면 뒤에서 기다린다. 뛰어넘으려는 턱 위에 동료가 서 있을 때도 밑에서 기다린다. 올라서면 둘이 한자리에 선다.
func _friend_ahead(way: int) -> bool:
	var below: bool = _walled(way)
	for node in e.get_tree().get_nodes_in_group("enemy"):
		var o := node as Enemy
		if o == null or o == e or o.dead or not o.behavior.wakes:
			continue   # 저격수나 교란기처럼 자리를 지키는 것 뒤에서는 기다리지 않는다
		var ahead: float = (o.global_position.x - e.global_position.x) * float(way)
		var up: float = e.global_position.y - o.global_position.y
		if ahead > 0.0 and ahead < FRIEND_GAP and absf(up) < LEVEL_DY:
			return true
		if below and ahead > 0.0 and ahead < FRIEND_GAP * 2.0 and up >= LEVEL_DY and up <= Enemy.HOP_CLEAR:
			return true
	return false

# 혼성 진형 호위 · 방패 리더 뒤(플레이어 반대쪽) ESCORT_GAP 지점을 따라붙는다.
# 방패가 전면 탄을 막는 동안 뒤에서 사격한다(플레이어가 파고들면 대형을 깨고 나오는 것도 정상 행동).
func _walk_escort(p: Node2D) -> void:
	var behind_x: float = wall.place(p, ESCORT_GAP, FRIEND_GAP)
	wall.settled(behind_x)
	var ddx: float = behind_x - e.global_position.x
	_fight_walk(0 if absf(ddx) <= 12.0 else (1 if ddx > 0.0 else -1), p)

# 멀리에서 날아온 요원의 총알을 제자리에서 뛰어 피한다(조준병). 뛰었으면 true.
func _duck_shot(p: Node2D) -> bool:
	if hop_cd > 0.0 or not e.ace or GameState.story_mode or NightRules.on or not e.senses.sees:
		return false
	if absf(p.global_position.x - e.global_position.x) < HOP_FROM:
		return false
	for n in e.get_tree().get_nodes_in_group("player_bullet"):
		var b := n as Node2D
		if b == null or not b.has_method("due_at"):
			continue
		var over: float = e.global_position.y - b.global_position.y
		if over < 0.0 or over > HOP_OVER:
			continue
		var left: float = b.call("due_at", e.global_position.x)
		if left < HOP_SEE.x or left > HOP_SEE.y:
			continue
		var up: Vector2 = e.global_position + Vector2(0.0, -50.0)
		if not e.is_clear(up, up + Vector2(0.0, -76.0)):
			return false                   # 머리 위가 낮다. 뛰어도 피하지 못한다
		hop_cd = ELITE_HOP_REST if e.elite else HOP_REST
		stride = 0.0
		e.velocity = Vector2(0.0, -HOP_UP)
		_tell_hop()
		return true
	return false

func _tell_hop() -> void:
	var stage: Node = e.get_tree().get_first_node_in_group("stage")
	if stage != null and stage.has_method("_tell") and not GameState.playground_active and e.on_screen(40.0):
		stage.call("_tell", "이 거리에서는 로봇이 총알을 보고 피합니다. 더 가까이 가서 쏘세요.", 2.8, e, {"topic": "hops_shots"})

# ─── 수치와 사격 ───

func _gaps() -> Array[float]:
	return SWARM_GAPS if e.swarm else (ACE_GAPS if _longs() else GAPS)

# 긴 총으로 멀리서 쏘는 조준병인가. "견습 요원"에는 조준병이 없고, 어두운 방의 경비는 모습만 같고 규칙이 따로 있다.
func _longs() -> bool:
	return e.ace and not NightRules.on and not GameState.story_mode

# 뛰어올라 쏘는 경비인가. 어두운 방과 조준병을 뺀 모든 순찰병이 그렇다. 똑같이 생겼으면 어느 막에서나 똑같이 군다.
func _jumps() -> bool:
	return not NightRules.on and not _longs() and not e.harmless

# 총알이 닿는 거리
func _reach() -> float:
	return ACE_RANGE + 20.0 if _longs() else EnemyBullet.REACH

func _speed() -> float:
	return ELITE_SPEED if e.elite else (float(e.get_meta("pace", NightRules.WALK)) if NightRules.on else SPEED)      # pace 는 탐조등을 따라오는 수색대의 걸음이다(NightRail)

func _fire() -> void:
	shots += 1
	SfxPlayer.play_at("enemy_patrol_fire", e.global_position)
	var b := EnemyBullet.new()
	b.damage = BULLET_DAMAGE
	b.muzzle_flash = false   # 불꽃은 GuardRig 가 총구에 그린다. 탄은 몸 가까이에서 태어나 총구보다 뒤에 있다
	# 2026-06-05 사용자 피드백 · 발사가 수평이 아니라 살짝 비스듬해서 옆으로 날아옴.
	# Patrol은 sniper가 아니므로 정밀 조준 안 함. 그냥 자기 dir 방향으로 수평 발사.
	# 플레이어가 위/아래에 있으면 점프/숙임으로 회피 가능 · 정찰병 정체성에 맞음.
	var muzzle_y: float = -leap.gun() if leap.raised else -18.0
	var pace: float = EnemyBullet.pace(e.ace)
	b.ace = e.ace
	b.from = e.title()
	b.velocity = Vector2(float(e.dir), 0.0) * pace
	b.lifetime = _reach() / pace
	b.global_position = e.global_position + Vector2(float(e.dir) * 8.0, muzzle_y)
	var way := Vector2(float(e.dir) * cos(slant), sin(slant))
	if aslant:
		b.velocity = way * pace
		b.global_position = e.global_position + NightRules.SHOULDER + way * 8.0
	if NightRules.on:
		b.swift = true
		b.velocity = way * NightRules.SHOT_SPEED
		b.lifetime = EnemyBullet.REACH / NightRules.SHOT_SPEED
		b.global_position = e.global_position + NightRules.SHOULDER + way * 8.0
	b.muzzle = Callable(e.visual, "muzzle_at")
	e.get_parent().add_child(b)

# 조준병이 지금 요원을 겨눌 수 있는가
func _leans(p: Node2D) -> bool:
	return e.ace and not NightRules.on and not GameState.story_mode and not e.harmless and e.senses.sees and e.on_screen() and _at_angle(p)

# x 에 서면 요원을 겨눌 수 있는가. 바로 밑이나 발판의 그늘에서는 총을 그만큼 세우지 못하므로 물러나야 한다.
func _leans_from(x: float, p: Node2D) -> bool:
	return is_finite(_angle_from(Vector2(x, e.global_position.y), p, 0.05))

# 어깨에서 요원의 가슴까지 트여 있고 총을 돌릴 수 있는 각인가. 그러면 그 각을 적어 둔다.
func _at_angle(p: Node2D) -> bool:
	var a: float = _angle_from(e.global_position, p)
	if not is_finite(a):
		return false
	slant = a
	return true

# at 에 서서 요원의 가슴을 겨눌 각. 가려졌거나 멀거나 총을 그만큼 세울 수 없으면 INF.
func _angle_from(at: Vector2, p: Node2D, spare: float = 0.0) -> float:
	var from: Vector2 = at + NightRules.SHOULDER
	var to: Vector2 = p.global_position + Vector2(0.0, EnemySenses.TARGET_CHEST_Y)
	var a: float = atan2(to.y - from.y, absf(to.x - from.x))
	if absf(a) > SLANT_MOST - spare or from.distance_to(to) > _reach() - 30.0 or not e.is_clear(from, to):
		return INF
	return a

# 총구에서 총알이 갈 길을 따라 줄을 긋는다.
func _draw_line() -> void:
	e.gun_tilt = slant
	if line == null:
		return
	var from: Vector2 = e.visual.call("muzzle_at") if e.visual != null and e.visual.has_method("muzzle_at") else e.global_position + NightRules.SHOULDER
	var way := Vector2(float(e.dir) * cos(slant), sin(slant))
	var hit: Dictionary = e.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + way * _reach(), 1))
	var to: Vector2 = from + way * _reach() if hit.is_empty() else hit["position"]
	if state_timer > SLANT_LOCK:
		line.track(from, to, clampf(1.0 - state_timer / SLANT_TIME, 0.0, 1.0))
	else:
		line.lock(from, to)

# 요원 쪽으로 총구를 기울인다. 위아래로 돌릴 수 있는 각을 벗어나면 거짓을 준다.
func _bears(p: Node2D) -> bool:
	var d: Vector2 = p.global_position + Vector2(0.0, EnemySenses.TARGET_CHEST_Y) - e.global_position - NightRules.SHOULDER
	var a: float = atan2(d.y, maxf(absf(d.x), 1.0))
	if absf(a) > NightRules.SIDE:
		return false
	slant = a
	return true

func _fire_second_shot() -> void:
	if not is_instance_valid(e) or e.dead or not e.is_inside_tree():
		return
	if e.find_player() != null and not e.harmless:
		_fire()
