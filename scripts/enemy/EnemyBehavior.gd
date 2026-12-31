class_name EnemyBehavior
extends RefCounted

# 적 한 종류의 행동. Enemy 하나에 하나씩 붙어서 종류마다 다른 수치와 그림, 상태와 판단을 맡는다.
# 체력과 피해, 낙하, 시야처럼 모든 적이 똑같이 하는 일은 Enemy.gd 에 있고 여기서는 e 로 부른다.
# 요원을 알아채고 놓치는 일은 EnemySenses.gd(e.senses)가 맡는다. 여기서는 e.senses.mood 를 보고 무엇을 할지만 정한다.
#
# 새 행동 패턴을 넣는 순서
#  1. 그 종류의 파일(PatrolBehavior.gd 등) 하나만 연다. 수치는 맨 위 const 에 있고, 지금 무엇을 하는지는 state 가 말한다.
#  2. State 에 이름을 더하고, 그 상태를 처리하는 함수를 만들고, tick() 의 match 에 한 줄을 넣는다.
#     언제 그 상태로 들어갈지는 평소 상태의 함수(_tick_roaming 등)에서 정한다.
#  3. 공격을 예고하는 상태라면 is_telegraphing() 에도 넣는다. VEIL 표식의 경고색과 위장 해제가 이 값을 본다.
#     시작하기 전에 e.on_screen() 과 EnemyTurns 의 차례를 묻고, turn() 에 겨누는 중인지 달려드는 중인지 적는다.
#     멈출 자리를 고르면 overlapping() 이나 taken() 을, 달리다 멈추면 will_overlap() 을 물어 다른 적과 겹쳐 서지 않게 한다.
#  4. 맞을 때, 막을 때, 죽을 때 끼어들려면 아래 훅을 덮어쓴다.
#  5. randf 는 게임 전체가 한 줄로 나눠 쓴다. 새로 부르면 그 뒤의 모든 우연이 달라지므로,
#     그 적이 나오는 맵은 봇 궤적과 기준 화면을 다시 떠야 한다(tools/README.md).
#  6. tools/EnemyScenarios.gd 에 새 행동을 일으키는 시나리오를 더하고, 다른 종류의 기록이 그대로인지 비교한다.
#
# e 에서 빌려 쓰는 공통 도구
#  find_player, dir_to, is_within, is_clear                     요원을 찾고 거리와 시야를 잰다
#  apply_gravity, has_ground_ahead, try_hunt_hop                걷고 떨어지고 턱을 넘는다
#  on_screen                                                    화면에 보이는지 묻는다
#  flip_visual, blink, untint, flash_visual, show_glitch, unmask_flash        몸 그림을 바꾼다
#  reveal_disguise, die                                         위장 벗기, 죽기

# 공격 차례의 종류(EnemyTurns.gd)
enum Turn { NONE, AIM, RUSH }

const BEAT_PAUSE: float = 0.8       # 순찰 끝에서 멈춰 서는 시간. 곧 돌아선다는 신호라 등 뒤로 다가갈 때를 읽을 수 있다
const BODY_GAP: float = 24.0        # 서 있는 두 적이 이보다 가까우면 한 몸으로 보인다
const ASIDE_STEP: float = 28.0      # 비켜설 자리를 이 간격으로 찾는다
const ASIDE_FAR: int = 6            # 이만큼의 칸 안에 빈자리가 없으면 그대로 선다
const ASIDE_SPEED: float = 130.0
const ASIDE_LOOK: int = 8           # 이만큼의 틱에 한 번만 주변을 살핀다. 스무 명이 매 틱 서로를 보면 폰에서 느려진다
const LONG: float = 9999.0          # 저절로 멈출 때가 정해지지 않은 걸음(초). will_overlap 에 넣는다
const QUEUE_GAP: float = 46.0       # 같은 소리를 듣고 살피러 온 경비가 먼저 온 경비의 뒤에 서는 거리

var e: Enemy = null
var beat_pause: float = 0.0         # 순찰 끝에서 멈춰 있는 남은 시간
var stride: float = 0.0             # 교전 중 마지막으로 내디딘 속도. 턱을 넘을 때 벽이 속도를 지워도 이걸로 계속 민다

# ─── 종류별 기본값. 물려받은 파일이 _init 에서 채운다 ───
var id: String = ""                 # 적의 이름(BestiaryData)과 지도의 그림을 찾는 이름
var base_hp: int = 2
var elite_hp: int = 0               # 엘리트 체력. 0이면 일반 개체와 같다
# 스토리 모드와 어두운 방의 체력과 엘리트 체력. 스토리 모드는 쉬운 채로 두고, 어두운 방에는 뒤에서 한 발이라는 규칙이 따로 있다.
var easy_hp: Vector2i = Vector2i(2, 0)
var flies: bool = false             # 늘 떠 있는 종류. 바닥에 붙이지 않고 표시를 몸 중심에 맞춘다
var trim_half_w: float = 16.0       # 엘리트 테두리 치수. StageWaves._spawn_enemy 의 충돌 상자와 맞춘다
var trim_top_y: float = -42.0
var trim_bot_y: float = 0.0
var touch_damage: int = 1
var touch_cooldown: float = 0.6
var wakes: bool = false             # 눈과 귀로 요원을 알아채는 종류인가. false 면 언제나 요원을 알고 있다
var sight: float = EnemySenses.SIGHT_AHEAD   # 바라보는 쪽으로 알아채는 거리

var shots: int = 0                  # 지금까지 쏜 횟수. 몸 그림이 보고 반동과 총구 불꽃을 낸다(HumanRig.just_fired)

# 이 종류의 그림을 e 에 붙이고 돌려준다. 다른 종류로 위장할 때는 그 종류의 이 함수를 빌려 쓴다.
func build_visual() -> Node2D:
	return null

# 스폰 때 한 번. 전용 노드(소리, 재밍 장, 표시)를 붙이고 첫 타이머를 채운다.
# 이때 e.elite 는 정해져 있지만 위치와 메타(둥지 저격수의 avoid_only 등)는 아직이다. StageWaves 가 바로 뒤에 넣는다.
func setup() -> void:
	pass

# 물리 틱마다 한 번. 움직이는 종류는 여기서 move_and_slide 까지 부른다.
func tick(_delta: float) -> void:
	pass

# 센 불빛이 얼굴에 쏟아지는 동안(Enemy.dazzle) tick 대신 불린다. 하던 공격을 접고 그 자리에서 눈을 가린다.
func reel(delta: float) -> void:
	e.apply_gravity(delta)
	e.velocity.x = e.drift()
	e.flip_visual(e.dir < 0)
	e.walk()

# 요원의 개머리에 맞아 밀려나는 동안(Enemy.shove) tick 대신 불린다. 하던 공격을 접고 미끄러진다.
func give_way(delta: float) -> void:
	reel(delta)

# 이미 달려들고 있는가. 이때는 개머리로 쳐도 밀리지 않는다.
func rushing() -> bool:
	return false

# 장치가 이 자리를 치려고 한다(Peril). 겨누던 것을 접고 way 쪽으로 벗어난다. 달려들던 중이면 불리지 않는다.
func step_aside(delta: float, way: int) -> void:
	e.apply_gravity(delta)
	e.velocity.x = float(way) * Peril.HURRY
	e.flip_visual(way < 0)
	e.walk()

# 지금 공격을 예고하는 중인가.
func is_telegraphing() -> bool:
	return false

# 지금 쥐고 있는 공격 차례. 겨누는 중이면 AIM, 달려드는 중이면 RUSH.
func turn() -> int:
	return Turn.NONE

# 못 본 척하는 중인가(딴청). true 면 보고 듣는 것을 모두 숨긴다.
func pretending() -> bool:
	return false

# 막 알아챈 순간. 하던 순찰을 멈춘다.
func on_notice() -> void:
	beat_pause = 0.0
	e.velocity.x = 0.0

# 닿으면 아픈 종류인가. false 면 접촉 피해가 아예 없다.
func can_touch() -> bool:
	return true

# 지금 요원과 닿았는가.
func touches(player: Node2D) -> bool:
	return e.global_position.distance_to(player.global_position) < 36.0

# 지금 그쪽에서 날아오는 총알을 막을 자세인가. 그림도 소리도 내지 않고 묻기만 한다.
func shut(_from_dir: int) -> bool:
	return false

# 이번 공격을 통째로 막는가. from_dir 은 탄이 날아가는 방향이고 0이면 폭발이나 스킬이다. 막는 연출과 소리도 여기서 낸다.
func blocks_hit(_from_dir: int) -> bool:
	return false

# 실제로 깎을 체력.
func damage_taken(amount: int, _from_dir: int) -> int:
	return amount

# 체력이 다한 순간. true 를 주면 바로 쓰러지지 않고, 언제 쓰러질지는 그 종류가 정한다. 자폭병은 심지가 다 탄 뒤에 터진다. amount 는 그 한 번에 맞은 만큼이다.
func lingers(_amount: int) -> bool:
	return false

# 맞은 순간. 체력이 깎이기 직전에 불린다.
func on_damaged() -> void:
	pass

# 요원에게 당한 것이 아니라 스스로 터져 죽었는가. 회복 조각을 낼지 정할 때 본다.
func blew_up() -> bool:
	return false

# 죽은 순간. killed 신호보다 먼저 불린다.
func on_death() -> void:
	SfxPlayer.play_at("enemy_death", e.global_position)

# 트리에서 빠질 때. 스테이지에 따로 붙여 둔 노드를 여기서 치운다.
func on_exit_tree() -> void:
	pass

# ─── 요원을 모를 때의 걸음. 눈과 귀를 쓰는 종류가 함께 쓴다 ───

# 요원을 모르거나, 막 알아챘거나, 놓쳤을 때의 한 틱. 교전 중이면 아무것도 하지 않고 false.
func tick_calm(delta: float, speed: float) -> bool:
	if e.senses.mood not in [EnemySenses.Mood.NOTICING, EnemySenses.Mood.ENGAGED] and part(delta):
		return true
	match e.senses.mood:
		EnemySenses.Mood.UNAWARE:
			_walk_beat(delta, speed)
		EnemySenses.Mood.NOTICING:
			e.velocity.x = 0.0
		EnemySenses.Mood.LOST:
			_walk_home(speed)
		EnemySenses.Mood.SEEKING:
			_walk_seek()
		_:
			return false
	return true

# 순찰. 원점에서 patrol_range 까지 걷고, 끝이나 벽이나 발판 가장자리에서 잠깐 멈췄다가 돌아선다.
func _walk_beat(delta: float, speed: float) -> void:
	if not e.is_on_floor():
		e.velocity.x = 0.0
		return
	var near: Node2D = e.find_player() if e.truce else null
	if near != null and absf(near.global_position.x - e.global_position.x) < 320.0:
		e.velocity.x = 0.0                   # 지나가는 요원을 서서 지켜본다
		e.dir = e.dir_to(near)
		return
	if e.post:
		e.velocity.x = 0.0
		if e.face != 0:
			e.dir = signi(e.face)
		return
	if beat_pause > 0.0:
		e.velocity.x = 0.0
		beat_pause -= delta
		if beat_pause <= 0.0:
			e.dir = -e.dir
		return
	var walled: bool = e.is_on_wall() and e.get_wall_normal().x * float(e.dir) < 0.0
	var out: bool = (e.global_position.x - e.origin_x) * float(e.dir) > e.patrol_range and not overlapping()
	# 발판 끝에 동료가 서 있으면 그 앞에서 돌아선다. 끝까지 가면 둘이 한 몸으로 겹쳐 선다. 어두운 방의 순찰은 둘이 만나는 자리까지 짜 둔 것이라 그대로 둔다.
	var full: bool = not NightRules.on and will_overlap(LONG)
	if walled or out or full or e.balked == e.dir or not e.has_ground_ahead(e.dir):
		if walled:
			# 순찰 원점이 벽 너머에 있으면 벽과 원점 사이에서 영영 떤다(2026-08-25 기둥 끼임). 원점을 지금 자리로 옮긴다.
			e.origin_x = e.global_position.x
		e.velocity.x = 0.0
		e.wary = 0.0
		beat_pause = BEAT_PAUSE
		return
	e.velocity.x = float(e.dir) * speed

# ─── 겹쳐 서지 않기. 서로 밀어내면 떨기 쉬워서, 멈출 자리를 고를 때만 묻는다 ───

# 이 방의 적 가운데 몇 번째로 태어났는가(0부터). 자식 번호로 세면 배경 그림의 노드까지 들어가서, 그림만 바꿔도 적의 움직임이 달라진다.
func birth_order() -> int:
	return maxi(0, e.get_tree().get_nodes_in_group("enemy").size() - 1)

# 지금 자리에 다른 적이 서 있는가. 걷고 있는 적은 치지 않는다. 나란히 걷는 둘까지 치면 순찰 길 끝에서 함께 멈추지 못한다.
# 나도 서 있으면 같은 종류끼리는 나중에 태어난 쪽만 그렇다고 답한다. 둘이 함께 비켜서면 또 겹친다.
func overlapping() -> bool:
	var still: bool = absf(e.velocity.x) <= 1.0
	for o in _standing_at(e.global_position):
		if not still or o.behavior.id != id or o.get_index() < e.get_index() or o.behavior.turn() != Turn.NONE:
			return true                      # 겨누거나 달려드는 쪽은 자리를 옮길 수 없으니 먼저 태어났어도 내가 비킨다
	return false

# 그 자리에 다른 적이 서 있는가. 뛰어오를 자리를 고를 때 본다.
func taken(at: Vector2) -> bool:
	return not _standing_at(at).is_empty()

# 다른 적과 한자리에 서 버렸으면 가까운 빈자리로 걸어간다. 걷는 동안 참이다. 서로 다른 데서 온 둘이 같은 곳에 멈추는 일은 미리 막을 수 없다.
# 갈 자리는 한 번 고르면 닿을 때까지 바꾸지 않는다. 매 틱 다시 고르면 둘 사이에서 떤다.
var _aside: float = INF
var _aside_left: float = 0.0

func part(delta: float) -> bool:
	if NightRules.on or not e.is_on_floor():
		return false
	if not is_finite(_aside):
		if (Engine.get_physics_frames() + e.get_index()) % ASIDE_LOOK != 0 or absf(e.velocity.x) > 1.0 or not overlapping():
			return false                     # 지나가는 길에 스친 것은 겹쳐 선 것이 아니다
		_aside = _free_spot()
		_aside_left = 1.5
		if not is_finite(_aside):
			return false
	_aside_left -= delta
	var way: int = 1 if _aside > e.global_position.x else -1
	var left: float = absf(_aside - e.global_position.x)      # 갈 자리까지만 바닥이 있으면 된다. 좁은 발판에서는 그 너머가 끊겨 있다
	if left <= 3.0 or _aside_left <= 0.0 or _walled(way) or not e.has_ground_ahead(way, left):
		_aside = INF
		e.velocity.x = 0.0
		return false
	e.velocity.x = float(way) * ASIDE_SPEED
	return true

# 걸어서 갈 수 있는 가장 가까운 빈자리의 x. 이미 조금 비켜 있는 쪽부터 본다.
func _free_spot() -> float:
	var here: Vector2 = e.global_position
	var others: Array[Enemy] = _standing_at(here)
	var first: float = -float(e.dir)
	if not others.is_empty() and absf(here.x - others[0].global_position.x) > 1.0:
		first = signf(here.x - others[0].global_position.x)
	var open: Dictionary = {first: true, -first: true}
	for step in range(1, ASIDE_FAR + 1):
		for way: float in [first, -first]:
			if not open[way]:
				continue
			var far: float = ASIDE_STEP * float(step)
			var at: Vector2 = here + Vector2(way * far, 0.0)
			if not e.has_ground_ahead(int(way), far) or not e.is_clear(here + Vector2(0.0, -20.0), at + Vector2(way * 14.0, -20.0)):
				open[way] = false
			elif not taken(at) and not (e.post and absf(at.x - e.home.x) > e.patrol_range):
				return at.x
	return INF

# 지금 속도로 left 초를 더 달리면 서 있는 적과 겹쳐 멈추게 되는가. 그 적의 바로 앞에 왔을 때 한 번만 그렇다고 답한다.
# 지나쳐 갈 만큼 남았으면 아니다. 다만 그 적이 발판의 끝에 서 있으면 시간이 남았어도 거기서 멈추므로 겹친다.
func will_overlap(left: float) -> bool:
	var speed: float = absf(e.velocity.x)
	for o in _standing_at(e.global_position, BODY_GAP * 2.0):
		var ahead: float = (o.global_position.x - e.global_position.x) * signf(e.velocity.x)
		if ahead < BODY_GAP or ahead >= BODY_GAP + speed * e.get_physics_process_delta_time():
			continue
		if absf(speed * left - ahead) < BODY_GAP or (e.is_on_floor() and e.cliff_ahead(ahead + BODY_GAP + Enemy.EDGE_LOOKAHEAD_X)):
			return true
	return false

# 그 자리 둘레에 서 있는 다른 적들. 떠다니는 드론은 뺀다.
func _standing_at(at: Vector2, within: float = BODY_GAP) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node in e.get_tree().get_nodes_in_group("enemy"):
		var o := node as Enemy
		if o == null or o == e or o.dead or o.behavior.flies or absf(o.velocity.x) > 1.0:
			continue
		if absf(o.global_position.x - at.x) < within and absf(o.global_position.y - at.y) < BODY_GAP:
			found.append(o)
	return found

# 놓친 뒤 자리로 돌아가는 걸음. 막히면 그 자리에 눌러앉는다.
func _walk_home(speed: float) -> void:
	if NightRules.on and not e.is_on_floor():
		e.velocity.x = stride                  # 상자를 넘는 중
		return
	var way: int = e.senses.way_home()
	e.velocity.x = 0.0
	if NightRules.on:
		stride = float(way) * speed
	if way == 0:
		return
	e.dir = way
	e.stairs.climbing = e.home.y < e.global_position.y - 8.0
	if (e.is_on_floor() and not e.has_ground_ahead(way)) or (_walled(way) and not (NightRules.on and e.try_hop(way))):
		e.senses.settle_here()
		return
	e.velocity.x = float(way) * speed

func _walled(way: int) -> bool:
	return e.is_on_wall() and e.get_wall_normal().x * float(way) < 0.0

# 소리가 난 자리로 살피러 가는 걸음(NightRules). 길이 끊기거나 막히면 거기서 둘러본다.
func _walk_seek() -> void:
	var way: int = e.senses.way_sought()
	if not e.is_on_floor():
		e.velocity.x = stride                  # 상자를 넘는 중
		return
	e.velocity.x = 0.0
	stride = float(way) * NightRules.SEEK_SPEED * float(e.get_meta("haste", 1.0))
	if way == 0:
		return
	e.dir = way
	var first: Enemy = null if NightRules.trial else _ahead(way)
	if first != null:
		if first.senses.look_t >= 0.0:
			e.senses.look_round()
		return
	e.stairs.climbing = e.senses.seek_at.y < e.global_position.y - 8.0
	if not e.has_ground_ahead(way) or (_walled(way) and not e.try_hop(way)):
		e.senses.look_round()
		return
	e.velocity.x = stride

# 바로 앞에 서 있는, 같이 살피러 온 경비. 먼저 와서 둘러보는 중이면 그 뒤에 서서 같이 둘러본다. 둘이 같은 자리로 가면 한 몸으로 겹쳐서,
# 하나를 쓰러뜨린 자리에 또 하나가 서 있다. 걷다가 잠깐 멈춰 귀를 기울이는 것이면 기다렸다가 따라간다. 여럿이 줄지어 올 때 맨 앞이 멈칫한다고 뒤가 돌아가지 않는다.
# 시험판은 처음 지은 그대로 두려고 묻지 않는다.
func _ahead(way: int) -> Enemy:
	for o in _standing_at(e.global_position, QUEUE_GAP):
		if o.senses.seeking() and (o.global_position.x - e.global_position.x) * float(way) > 0.0:
			return o
	return null

# 열차를 피하는 걸음. 가까운 대피 자리(e.shelter_x)로 서둘러 가서 열차가 지나갈 때까지 서 있는다.
func walk_shelter(speed: float) -> void:
	var gap: float = e.shelter_x - e.global_position.x
	e.velocity.x = 0.0
	if absf(gap) <= 12.0:
		return
	e.dir = 1 if gap > 0.0 else -1
	if not e.is_on_floor() or e.has_ground_ahead(e.dir):
		e.velocity.x = float(e.dir) * speed
