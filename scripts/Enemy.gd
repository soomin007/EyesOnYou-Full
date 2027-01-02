class_name Enemy
extends CharacterBody2D

# 모든 적의 공통 몸체. 체력과 피해와 사망, 낙하와 발판 끝, 요원 찾기와 시야, 처음 마주쳤을 때의 말,
# 그리고 어느 종류에나 얹히는 엘리트와 황금과 위장을 맡는다.
# 요원을 언제 알아채고 언제 놓치는지는 scripts/enemy/EnemySenses.gd(senses)가 정한다.
# 종류마다 다른 행동과 수치와 그림은 scripts/enemy/ 의 행동 객체(behavior)가 맡는다.
# 새 행동 패턴을 넣는 순서는 scripts/enemy/EnemyBehavior.gd 머리말에 있다.

signal killed(at_position: Vector2)

enum EnemyType { PATROL, SNIPER, DRONE, BOMBER, SHIELD, JAMMER, CALLER, GRENADIER }

# ─── 바깥에서 넣는 값 ───────────────────────────────────────

@export var enemy_type: int = EnemyType.PATROL
# 좁은 발판에 spawn돼도 떨어지지 않도록 보수적으로 작게.
# 발판 가장자리 감지 raycast가 우선 · patrol_range는 보조 한계만.
@export var patrol_range: float = 90.0
@export var hp: int = 2
@export var harmless: bool = false
# §4 거짓 렌더(rival_veil_concept) · >=0이면 이 EnemyType처럼 위장 렌더한다. 참 종류·hp·행동 = enemy_type.
# Stage 스폰(deceits)이 set. 근접/텔레그래프 시 리빌(지직거림 tell → 참 모습). 신뢰가 리빌을 앞당김.
@export var disguise_as: int = -1
# §4 거짓 렌더 · 시선 거짓(딴 데 보는 척 기습). true면 patrol이 각성을 숨기고 정지·플레이어 반대로
# 응시하다(안전해 보임) 근접(FEIGN_AMBUSH_RANGE) 시 홱 돌아 기습(압축 텔레그래프→돌진). Stage(feigns)가 set.
@export var feign_ambush: bool = false
# 엘리트(라이벌의 군대, elite_enemies_plan.md) · StageWaves._spawn_enemy가 add_child 전에 켠다.
# HP·템포 강화 + 바이올렛 고정 계급장(EnemyEliteCrest). 텔레그래프 시간은 불변(§0.2 인지 계약).
@export var elite: bool = false
# 조준병. 잿빛 장갑에 한쪽 눈 조준경을 쓰고 긴 총을 든 강한 경비다. 붉은 줄을 그어 겨누고, 다른 층도 쏘고, 멀리에서 온 총알을 뛰어 피한다.
# 정찰병은 어느 막에서나 앞으로만 쏜다. 하는 일이 다르면 생김새도 다르다(2026-12-29 사용자 "아예 딱 봐도 달라 보이는 걸로").
# 이 모습은 어두운 방의 경비에게만 남았다. 밝은 방의 조준병과 정예병은 아래의 robot 이 켜져 로봇으로 나온다. StageWaves._spawn_enemy 가 add_child 전에 켠다.
@export var ace: bool = false
# 사람이 아니라 경비 로봇인가. 밝은 방의 조준병과 정예병이 그렇다(2026-12-31 사용자 "애초에 적 보스가 인공지능인데, 적군은 죄다 사람일 필요 없잖아?").
# 어두운 방의 경비도 겨눠 쏘지만 사람이다. StageWaves._spawn_enemy 가 add_child 전에 켠다.
@export var robot: bool = false
# 이스터에그 · 황금 희귀 개체(shiny). StageWaves._spawn_enemy가 낮은 확률로 켠다. 처치 시 보너스 XP.
# 색은 visual/self modulate가 텔레그래프·피격 플래시로 흰색 리셋되므로, 독립된 오라 자식으로 표현.
var shiny: bool = false
# 환경 처치 표식 · 열차 같은 해저드가 치명타를 넣는 순간에만 켠다(치명이 아니면 즉시 해제).
# 켜진 채 죽으면 XP·점수가 나오지 않는다: 해저드에 밀어 넣는 전술의 대가는 "그 적의 보상 포기"
# (경보 진압 경비 무보상과 동형 · 2026-08-19 사용자 "열차가 다 치우고 경험치 방울만 남는다").
var env_killed: bool = false
# 총에 맞아 심지가 타는 자폭병(BomberBehavior). 이미 끝난 몸이라 총알이 지나가고, 아무도 겨누지 않는다.
# 총알은 적과 보스에게 똑같이 이 이름으로 묻는다. lit 이라고만 부르던 때에는 최종 보스의 lit(요원이 빛 속에 있은 시간)과 부딪쳤다.
var fuse_lit: bool = false

# 농성(웨이브) 맵 사냥 모드 · Stage가 waves_hunt 맵의 지상 적(patrol/bomber/shield/grenadier)에 켠다.
# 감지 범위 밖에서도 플레이어 쪽으로 전진하고, 진행 방향 벽(부서지는 엄폐 등)은 반전 대신
# 짧은 도약으로 타넘는다. (저지선: 좌우 스폰 적이 감지 260px 밖 + 엄폐 솔리드에 막혀
# 스폰 지점만 순찰하던 버그의 해법, 2026-08-11 피드백.)
var hunt: bool = false

# 열차 대피 지시 x(2026-08-22 "적들이 다 치여 맵이 텅 빈다") · TrainHazard가 예고~통과 동안
# 선로 대역의 적에게 가까운 벽감 x를 세팅(INF = 없음). 여기서 일하는 경비는 신호를 알고 몸을
# 피한다는 개연 · 08-19 "벽감 스폰"의 동적 완성. 순찰의 ROAMING/FIRING만 따르고, 이미 시작한
# 돌진(TELEGRAPH/CHARGING)은 못 멈춘다 · "끌어내면 열차가 대신 치운다" 유인 전술의 손잡이.
var shelter_x: float = INF
var wary: float = 0.0                # 이어받은 장치 앞에서 기다린 시간(Peril). 음수이면 뛰어들기로 마음먹었다
var balked: int = 0                  # 이번 틱에 장치 앞에서 걸음을 멈췄으면 가려던 쪽

# 눈과 귀를 맵 데이터에서 정하는 값(docs/design/fun_pass.md 3.5). StageWaves 가 같은 이름으로 넣는다.
@export var face: int = 0         # 처음 보는 쪽. -1 왼쪽, 1 오른쪽, 0이면 요원이 있는 쪽
@export var post: bool = false    # 제자리 경비. 순찰하지 않고 face 쪽을 지킨다. 교전해도 층을 옮기지 않고 patrol_range 안에서만 움직인다
@export var deaf: bool = false    # 소리를 못 듣는다. 보거나 맞아야 알아챈다
# 떼로 몰려오는 가벼운 차림의 경비(StageRush). 한 발이면 쓰러지고, 거리를 지키지 않고 바싹 다가온다.
@export var swarm: bool = false
# 싸우기에 앞서 걸어 나올 자리의 x. 문 너머에 서 있던 무리가 문이 열리면 여기까지 나온다(StageRush.burst). INF 이면 없다.
var sally: float = INF
# 처음부터 교전 상태로 나온다. 증원, 호출병이 부른 적, 탐조등 경비처럼 요원을 잡으러 나온 적에게 StageWaves 가 켠다.
var roused: bool = false
# 방에 처음부터 놓인 드론. 요원이 가까이 오거나 맞을 때까지 제자리에 떠 있는다(DroneBehavior.WAKE_DX). StageWaves 가 켠다.
var parked: bool = false
# 무너지는 방에서 달아나는 경비(CutBlaze). 요원을 보지도 쏘지도 않고 dir 쪽으로 뛴다. 부딪쳐도 다치지 않는다.
var flees: bool = false
const FLEE_SPEED: float = 218.0

# 혼성 진형 호위(2026-08-20 사용자 "진형을 갖춰서 오면 위협적") · 웨이브 스폰 직후 Stage가
# 방패병 근처 정찰병에 리더를 배정한다. 호위 정찰병은 방패 뒤(플레이어 반대쪽)를 따라붙어
# "방패가 막고 사수가 쏘는" 대형이 된다. 리더가 죽으면 평소 행동으로 복귀.
var escort_leader: Node2D = null

var caller_calls: int = 0                 # 호출 회차(Stage가 증원 구성 교대에 사용)

# ─── 수치 ───────────────────────────────────────────────────

const GRAVITY: float = 1400.0
const MAX_FALL_SPEED: float = 1100.0
const HUNT_HOP_VELOCITY: float = -520.0   # 솟는 높이 96px. 엄폐는 높아야 92px 이라 넘는다
const HOP_CLEAR: float = 95.0             # 이 높이가 트여 있어야 뛴다. 관문이나 기둥 앞에서 헛뛰지 않는다

const HIT_FLASH: Color = Color(2.2, 2.2, 2.2)   # 맞은 순간 몸 윤곽이 하얗게 번쩍인다
const HIT_FLASH_TIME: float = 0.034             # 두 프레임. 길면 연달아 맞을 때 몸이 계속 하얗게 보인다

# 가장자리 감지 · 발 앞쪽에 ground/platform이 없으면 떨어지지 않게 dir 반전.
# 수직 맵에서 적이 작은 발판에서 떨어져 바닥에 모이는 문제 방지.
# 걸을 때나 달릴 때나 36px 앞을 본다. 가장 빠른 밀치기(430px/s)도 한 틱에 7px 이라 끝을 넘지 않는다.
const EDGE_LOOKAHEAD_X: float = 36.0
const EDGE_LOOKAHEAD_Y: float = 80.0
# 달려들기를 시작하려면 앞으로 이만큼은 바닥이 있어야 한다(can_rush). 끝에서 36px 앞에 서므로 적어도 44px 은 달린다.
# 이보다 짧으면 붉게 번쩍인 뒤 그 자리에 서 버려서 공격이 고장 난 것처럼 보인다.
const RUSH_ROOM: float = 80.0
# 두 발판 사이의 이만한 틈은 끊긴 바닥으로 치지 않는다(cliff_ahead). 몸의 너비가 28~44px 이라 걸쳐서 지나간다.
const NARROW_GAP: float = 12.0

# 이만큼 가까이 오면 마주친 것으로 본다. 화면에 다 들어온 거리다
const ENCOUNTER_X_LIMIT: float = 480.0
const ENCOUNTER_Y_LIMIT: float = 280.0

# §4 거짓 렌더 · 위장이 벗겨지는 근접 반경(바로 옆). 주 리빌은 교전(피격/막힘)이고, 이건 안 쏘고
# 붙었을 때의 폴백. 넓으면 지직거림 tell을 보기도 전에 벗겨져 무의미해진다(피드백). 신뢰 warm이면 +40.
const DISGUISE_REVEAL_RANGE: float = 70.0

# ─── 상태 ───────────────────────────────────────────────────

var behavior: EnemyBehavior = null   # 종류별 행동. _ready 가 enemy_type 을 보고 만든다
var senses: EnemySenses = null       # 눈과 귀. behavior.wakes 인 종류만 쓴다
# 그림(HumanRig)이 읽는다. 막 알아채고 움찔하는 중인가, 요원을 알고 싸울 태세인가, 다른 층의 요원을 보는 각도는 얼마인가.
var startled: bool:
	get: return senses != null and senses.noticing()
var alert: bool:
	get: return senses != null and (senses.engaged() or senses.seeking())
var stairs: Flight.Feet = Flight.Feet.new()      # 계단을 딛는 발. 계단이 있는 방에서만 일한다
var lantern: bool = false            # 손전등을 켜고 있는가(StageNight). 켜면 총을 수평으로 들고 비춘다
var calling: bool = false            # 무전을 치고 있는가(NightAlarm)
var glared: bool = false             # 탐조등에 눈이 부신가(NightRail, dazzle). 팔로 눈을 가린다
var reels: bool = false              # 그 빛이 얼굴에 쏟아져 아무것도 하지 못하는가(dazzle). 열차의 등이 스친 경비는 걷던 길을 계속 걷는다
var lantern_tilt: float = 0.0        # 손전등이 위아래로 기운 각(라디안, 아래가 양수)
var gun_tilt: float = 0.0            # 다른 층의 요원에게 겨눌 때 총이 위아래로 기운 각(라디안, 아래가 양수)
var gaze: float:
	get: return senses.gaze() if senses != null and behavior.wakes else 0.0
var home: Vector2 = Vector2.ZERO     # 처음 선 자리. 요원을 놓치면 여기로 돌아온다
var origin_x: float = 0.0            # 지금 순찰의 가운데
var dir: int = 1
var dead: bool = false
var encountered: bool = false
var visual: Node2D
var _flash: Tween = null        # 맞거나 막아서 번쩍이는 중인 트윈
var _settled: bool = false      # 자리를 잡았는가. 첫 물리 틱에 한 번 잡는다
var _disguised: bool = false   # §4 거짓 렌더로 위장 중인가
var _glitch: Node2D = null     # 지직거림 tell 노드(위장/거짓 렌더 공용)

# 지속 기본 틴트 · 텔레그래프/조준 점멸이 리셋할 목표색(기본 흰색). shiny는 금빛으로 바꿔
# 몸통 자체가 항상 황금이게 한다(known_issues 함정의 ⓑ 해법: 리셋 목표를 틴트 값으로).
var _base_tint: Color = Color(1, 1, 1)

# 드론이 기다리는 옆자리. DroneBehavior 만 쓰지만 여기서 뽑는다. 적은 종류와 상관없이 생기는 순간 이 두 줄로
# 난수를 두 번 쓰는데, 드론에서만 뽑게 옮기면 그 뒤의 난수가 전부 밀려 모든 맵의 봇 궤적과 기준 화면이 달라진다.
var hover_side: float = 1.0 if randf() < 0.5 else -1.0   # 개체별 대기 측면
var hover_gap: float = randf_range(100.0, 170.0)          # 개체별 대기 거리

# ─── 스폰 ───────────────────────────────────────────────────

func _ready() -> void:
	add_to_group("enemy")
	behavior = _make_behavior(enemy_type)
	senses = EnemySenses.new()
	senses.e = self
	hp = _start_hp()
	# §4 거짓 렌더 · 위장 렌더: 참 종류의 hp/행동은 위에서 정해졌고, 시각만 위장 종류로 교체 + 지직거림 tell.
	_disguised = disguise_as >= 0 and disguise_as != enemy_type
	visual = _make_behavior(disguise_as).build_visual() if _disguised else behavior.build_visual()
	behavior.setup()
	if _disguised:
		show_glitch()
	if elite:
		_add_elite_marks()
	if shiny:
		_add_shiny_look()

# 첫 물리 틱에 한 번 자리를 잡는다. _ready 때는 스폰 함수가 아직 자리를 넣기 전이라 순찰 원점이 0이 되고,
# call_deferred 로 미뤄도 방금 만든 바닥이 물리 공간에 오르기 전이라 바닥을 못 찾았다(2026-12-23 고침).
func _settle() -> void:
	_settled = true
	# 지면형 적은 spawn pos가 발판 살짝 위/아래여도 발판 top에 정확히 붙도록 snap. 드론은 늘 떠 있어 붙이지 않는다.
	if not behavior.flies:
		_snap_to_floor()
	home = global_position
	origin_x = home.x
	var p := find_player()
	if face != 0:
		dir = signi(face)
	elif p != null:
		dir = dir_to(p)
	if hunt or roused:
		senses.rouse()

# 종류별 행동 객체를 만든다. 종류를 가르는 match 는 여기 하나뿐이다.
func _make_behavior(kind: int) -> EnemyBehavior:
	var b: EnemyBehavior = null
	match kind:
		EnemyType.PATROL: b = PatrolBehavior.new()
		EnemyType.SNIPER: b = SniperBehavior.new()
		EnemyType.DRONE: b = DroneBehavior.new()
		EnemyType.BOMBER: b = BomberBehavior.new()
		EnemyType.SHIELD: b = ShieldBehavior.new()
		EnemyType.JAMMER: b = JammerBehavior.new()
		EnemyType.CALLER: b = CallerBehavior.new()
		EnemyType.GRENADIER: b = GrenadierBehavior.new()
		_: b = EnemyBehavior.new()
	b.e = self
	return b

const ACE_TOUGH: int = 2             # 조준병이 경비보다 더 버티는 발수

func _start_hp() -> int:
	if swarm:
		return 1
	if GameState.story_mode or NightRules.on:
		return behavior.easy_hp.y if elite and behavior.easy_hp.y > 0 else behavior.easy_hp.x
	if elite and behavior.elite_hp > 0:
		return behavior.elite_hp
	# 막에 따라 체력을 바꾸지 않는다. 같은 모습이면 어느 막에서나 같은 발수에 쓰러진다. 뒤로 갈수록 어려워지는 것은 떼의 수(StageRush)와 조준병과 엘리트가 맡는다.
	# 2026-12-29에 일반 모드의 체력을 한두 칸 올렸다. 재 보니 경비의 72%, 조준병의 88%가 한 번도 공격하지 못하고 쓰러졌다(docs/design/fun_pass.md).
	return behavior.base_hp + (ACE_TOUGH if ace else 0)

# 쓰러진 화면에 적히는 이름
func title() -> String:
	if robot:
		return BestiaryData.title("elite" if elite else "robot")
	return BestiaryData.title("ace" if ace else behavior.id)

# 엘리트(라이벌의 군대) 계급장. 위장/시선 거짓과는 스폰 단계에서 배타(Stage 가드) · 계급장이 위장을 깨는 모순 방지.
func _add_elite_marks() -> void:
	var crest := EnemyEliteCrest.new()
	crest.z_index = 3
	add_child(crest)
	# 몸체 트림 · 콜리전 박스 치수에 맞춤(StageWaves._spawn_enemy의 타입별 shape.size와 동기).
	var trim := EnemyEliteTrim.new()
	trim.z_index = 3
	trim.half_w = behavior.trim_half_w
	trim.top_y = behavior.trim_top_y
	trim.bot_y = behavior.trim_bot_y
	add_child(trim)

func _add_shiny_look() -> void:
	# 드론은 콜리전·시각이 몸 중심(0,0) 기준이라 지면형 발 기준 오프셋을 쓰면 오라가 위로
	# 어긋난다(2026-08-11 사용자 보고) · 공중형은 중심 정렬.
	var is_air: bool = behavior.flies
	var aura := EnemyShinyAura.new()
	aura.position = Vector2.ZERO if is_air else Vector2(0.0, -22.0)
	aura.z_index = -1                    # 캐릭터 아트 뒤
	add_child(aura)
	# 몸통 금빛 · 점멸/조준 리셋 목표를 이 틴트로 바꿔 유지("오라만으론 황금이 약하다", 2026-08-11).
	_base_tint = Color(1.5, 1.24, 0.55)
	untint()
	# 가산 글린트 · 붉은 유니폼 위에서도 금빛이 뜨게(곱셈 틴트의 한계 보완).
	var glint := EnemyShinyGlint.new()
	glint.z_index = 2
	glint.body_rect = Rect2(-17.0, -17.0, 34.0, 34.0) if is_air else Rect2(-13.0, -46.0, 26.0, 44.0)
	add_child(glint)

func _snap_to_floor() -> void:
	var space := get_world_2d().direct_space_state
	var origin: Vector2 = global_position + Vector2(0.0, -20.0)
	var target: Vector2 = global_position + Vector2(0.0, 240.0)
	var query := PhysicsRayQueryParameters2D.create(origin, target)
	query.collision_mask = 1
	query.exclude = [self]
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		var ground_y: float = float(hit.position.y)
		# 발 위치(global_position.y)가 ground top 바로 위 1px 안에 들어오게.
		global_position.y = ground_y - 1.0
		reset_physics_interpolation()

func _exit_tree() -> void:
	behavior.on_exit_tree()

# ─── 매 틱 ──────────────────────────────────────────────────

func _physics_process(delta: float) -> void:
	if dead or not is_inside_tree():
		return
	if not _settled:
		_settle()
	if flees:
		apply_gravity(delta)
		velocity.x = FLEE_SPEED * float(dir)
		flip_visual(dir < 0)
		if is_on_wall() and is_on_floor():
			velocity.y = -600.0          # 낮은 엄폐물은 뛰어넘는다
		move_and_slide()
		return
	_check_first_encounter()
	if _disguised:
		_update_disguise()
	if behavior.wakes:
		senses.tick(delta, find_player())
	elif reels:
		senses.dazed -= delta
	if reels and senses.dazed <= 0.0:
		reels = false
		glared = false
	var out: int = 0 if reels or fuse_lit or behavior.flies or not is_on_floor() or behavior.turn() == EnemyBehavior.Turn.RUSH else Peril.way_out(self)
	if shoved > 0.0 and not fuse_lit:
		shoved = maxf(shoved - delta, 0.0)
		behavior.give_way(delta)
	elif reels and not fuse_lit:
		behavior.reel(delta)
	elif out != 0:
		behavior.step_aside(delta, out)
	else:
		behavior.tick(delta)

# 요원의 개머리에 맞았다(CloseHit). way 쪽으로 far 만큼 미끄러지듯 밀려난다. 하던 공격이 끊긴다. 방패로 막았으면
# 덜 밀린다. 발판의 끝에서는 멈춘다. 로봇은 쇠로 된 몸이라 다치지도, 밀리지도, 끊기지도 않는다(_clang).
const SHOVE_TIME: float = 0.24
var shoved: float = 0.0              # 밀려나는 시간이 남은 만큼. 그림(HumanRig)이 읽는다
var _shove_v: float = 0.0
var butted: bool = false             # 지금 맞는 것이 총알이 아니라 개머리인가. 총알 박히는 소리를 내지 않는다

# 쇠로 된 몸이나 방패에 막혀 튕겼으면 참을 돌려준다.
func shove(way: int, far: float, harm: int) -> bool:
	if robot:
		if truce:
			_end_truce()
		senses.hurt(way)
		_clang(way)
		return true
	var firm: bool = behavior.rushing() or behavior.flies or not behavior.wakes
	butted = true
	var held: bool = take_damage(harm, way)
	butted = false
	if spent() or firm:
		return held
	shoved = SHOVE_TIME
	_shove_v = float(way) * (far * 0.6 if held else far) * 2.0 / SHOVE_TIME
	Fx.skid_dust(get_parent(), global_position, way)
	return held

# 쇠로 된 몸에 개머리가 튕긴다. 처음 쳤을 때 VEIL 이 알려 준다.
# 전에는 쇳소리와 불꽃을 내면서도 체력은 깎였다. 막혔다는 소리를 내면서 깎이면 통하는 것인지 아닌지 알 수 없다(2027-01-02).
# 불꽃과 쇳소리는 휘두른 총이 닿는 때에 맞춘다(AgentRig.FELL). 누르자마자 내면 총이 닿기도 전에 불꽃이 튄다.
const CLANG_LATE: float = 0.06

func _clang(way: int) -> void:
	create_tween().tween_callback(func() -> void:
		SfxPlayer.play_at("bullet_deflect_shield", global_position)
		Fx.hit_sparks(get_parent(), global_position + Vector2(-12.0 * float(way), -34.0), -way)).set_delay(CLANG_LATE)
	var stage_node := get_tree().get_first_node_in_group("stage")
	if stage_node != null:
		stage_node.call("_tell", "로봇은 때려도 소용없어요. 떨어져서 쏘세요.", 2.8, self, {"first": true, "topic": "robot_hit"})

# 밀려나는 빠르기. 뒤로 갈수록 느려진다.
func drift() -> float:
	if shoved <= 0.0 or (is_on_floor() and not has_ground_ahead(int(signf(_shove_v)), 20.0)):
		return 0.0
	return _shove_v * shoved / SHOVE_TIME

# 센 불빛이 얼굴에 닿는다(CutLight). 비추는 쪽이 매 틱 부르고, 빛이 떠난 뒤에도 secs 동안은 앞을 보지 못한다.
# from_x 는 빛이 오는 쪽이다. 무슨 빛인지 보려고 돌아섰다가 눈을 가린다. 눈을 가린 동안에는 아무 공격도 하지 못한다.
func dazzle(secs: float, from_x: float) -> void:
	if fuse_lit:
		return
	glared = true
	reels = true
	senses.dazed = maxf(senses.dazed, secs)
	dir = 1 if from_x > global_position.x else -1

# ─── 피해와 사망 ────────────────────────────────────────────

# 반환: true = 방패류에 막힘 · 탄이 여기서 소멸해야 한다(관통 포함). "정면은 막혔는데 관통탄이
# 뒤의 적을 죽이는" 모순 차단(2026-08-21 사용자 지적). 폭발/스킬 호출자는 반환값 무시해도 된다.
# 총을 내리고 요원을 보내 준다(드라이브를 두고 나가는 복도). 한 명이라도 맞으면 그 방의 모두가 싸우기 시작한다.
var truce: bool = false
var arms: String = ""                # 들고 있는 특별한 총(scripts/arms/Arms.gd 의 이름). 쓰러지면 떨어뜨린다

func keep_truce() -> void:
	truce = true
	harmless = true

func _end_truce() -> void:
	for n in get_tree().get_nodes_in_group("enemy"):
		var o := n as Enemy
		if o != null and o.truce:
			o.truce = false
			o.harmless = false
			if o != self and not o.dead:
				o.senses.notice(global_position)

func take_damage(amount: int, from_dir: int = 0) -> bool:
	if dead or fuse_lit:
		return false
	if truce:
		_end_truce()
	if behavior.blocks_hit(from_dir):
		senses.hurt(from_dir)
		return true
	# 교전(피격) = 위장이 벗겨지는 주 시점 · 지직거림 tell을 못 봤어도 여기서 정체가 드러난다.
	reveal_disguise()
	# from_dir != 0이면 bullet 명중. 폭발/스킬(from_dir == 0)은 자체 SFX 별도.
	if from_dir != 0 and not butted:
		SfxPlayer.play_at("bullet_impact_enemy", global_position)
	behavior.on_damaged()
	# 어두운 방에서는 등 뒤에서 맞은 경비가 한 발에 쓰러진다. 마주 보고 쏘면 방탄조끼가 몇 발을 버틴다.
	hp -= hp if NightRules.on and NightRules.fells(self, from_dir) else behavior.damage_taken(amount, from_dir)
	# 타격 스파크(그래픽 패키지 1차) · 명중이 "박히는" 순간을 그림으로.
	Fx.hit_sparks(get_parent(), global_position + (Vector2.ZERO if behavior.flies else Vector2(0.0, -24.0)), from_dir)
	flash_visual(HIT_FLASH, HIT_FLASH_TIME)
	if hp <= 0:
		if not behavior.lingers(amount):
			die()
	else:
		SfxPlayer.play_at("enemy_hurt", global_position)
		senses.hurt(from_dir)
	return false

# 이미 끝난 몸인가. 쓰러졌거나 심지가 타는 중이다. 장치는 이런 몸을 띄우거나 묶지 않는다.
func spent() -> bool:
	return dead or fuse_lit

func die() -> void:
	dead = true
	if has_meta("hushed"):          # 뛰어들어 소리 없이 쓰러뜨렸다(NightPounce). 둘레의 경비가 듣지 못한다
		killed.emit(global_position)
		queue_free()
		return
	behavior.on_death()
	EnemySenses.cry_out(self)
	killed.emit(global_position)
	queue_free()

# ─── 처음 마주친 적 ─────────────────────────────────────────

# 처음 보는 종류가 가까이 오면 VEIL 이 한마디로 알려 준다. 한 번 들은 말은 다음 판에서도 되풀이하지 않는다.
# 전에는 종류마다 게임을 멈추고 카드를 읽게 했는데, 읽은 카드를 다시 볼 곳도 없고 글도 설명서 같다는 말을 듣고 걷었다(2026-12-27).
# 위장한 적은 정체가 드러난 다음에 알린다. 황금색과 정예를 먼저 말하고, 이미 들었으면 그 적의 종류를 말한다.
func _check_first_encounter() -> void:
	if encountered or harmless or _disguised:
		return
	var p := find_player()
	if p == null or not is_within(p, ENCOUNTER_X_LIMIT, ENCOUNTER_Y_LIMIT):
		return
	var stage_node := get_tree().get_first_node_in_group("stage")
	if stage_node == null:
		return
	encountered = true
	GameState.mark_enemy_seen(behavior.id)
	if shiny:
		GameState.shiny_met = true
	if GameState.playground_active:
		return
	for kind: String in ["shiny" if shiny else "", "elite" if elite else "", "ace" if ace and not NightRules.on else "", behavior.id]:
		var words: Array = VeilDialogue.FIRST_SIGHT.get(kind, [])
		if words.is_empty() or GameState.knows(kind):
			continue
		if kind == "patrol" and (GameState.veil_degraded or GameState.current_route_id == "route_blackout"):
			continue                    # 적의 몸을 따라 그은 선을 두고 하는 말인데, 여기서는 선을 긋지 못한다
		if NightRules.on and kind == "patrol":
			continue                    # 어두운 방에서는 선의 뜻이 다르다
		stage_node.call("_tell", str(words[0]), float(words[1]), self, {"first": true, "topic": kind})
		return

# ─── 위장과 지직거림 ────────────────────────────────────────

func is_disguised() -> bool:
	return _disguised

# §4 거짓 렌더 · 위장이 벗겨지는 조건: (a) 참 종류가 텔레그래프 시작(behavior가 거짓을 배신) 또는
# (b) 플레이어가 리빌 반경 안(신뢰 warm이면 확대). 둘 다 tell 이후라 fair.
func _update_disguise() -> void:
	var reveal: bool = veil_is_telegraphing()
	if not reveal:
		var p := find_player()
		if p != null:
			var extra: float = 40.0 if GameState.veil_register_band() == "warm" else 0.0
			reveal = global_position.distance_to(p.global_position) < DISGUISE_REVEAL_RANGE + extra
	if reveal:
		reveal_disguise()

func reveal_disguise() -> void:
	if not _disguised:
		return
	_disguised = false
	if visual != null:
		visual.free()
	visual = behavior.build_visual()   # 참 종류로 복원
	unmask_flash()

# 지직거림 tell 을 붙인다. 위장과 시선 거짓이 같이 쓴다.
func show_glitch() -> void:
	var g := EnemyGlitchTell.new()
	g.owner_ref = self
	g.z_index = 3
	add_child(g)
	_glitch = g

# 언마스크 · 짧은 바이올렛 글리치 플래시 + 신호음
func unmask_flash() -> void:
	modulate = Color(1.8, 1.4, 1.9)
	create_tween().tween_property(self, "modulate", Color(1, 1, 1), 0.2)
	SfxPlayer.play_at("bestiary_first_seen", global_position)
	if _glitch != null:
		_glitch.queue_free()
		_glitch = null

# ─── 바깥에서 묻는 것 ───────────────────────────────────────

# VEIL 시야 마킹용 · 이 적이 지금 공격을 텔레그래프 중인가(조준/돌진 준비/폭탄 무장).
# VeilSight가 이 값으로 마커를 경고색으로 펄스시킨다("VEIL이 위험을 미리 짚어준다").
func veil_is_telegraphing() -> bool:
	return not dead and behavior.is_telegraphing()

# VeilSight가 마커 소등 반경을 읽는다 (const는 get()으로 못 꺼내므로 메서드로 노출).
func jam_radius() -> float:
	return float(get_meta("jam_reach", NightRules.JAM if NightRules.on else JammerBehavior.RADIUS))

# StageWaves._caller_do_spawn이 스폰 직후 호출 · 상한 판정 대상 등록.
func register_summon(s: Node) -> void:
	var caller := behavior as CallerBehavior
	if caller != null:
		caller.register_summon(s)

# ─── 행동 객체가 쓰는 공통 도구 ─────────────────────────────

func find_player() -> Node2D:
	# 트리에서 빠진(씬 전환 중) 노드의 콜백/틱이 player를 조회하면 get_tree()가 null →
	# "get_nodes_in_group on null" 크래시. player 조회의 단일 길목이라 여기서 가드.
	var tree := get_tree()
	if tree == null:
		return null
	var nodes := tree.get_nodes_in_group("player")
	if nodes.size() == 0:
		return null
	return nodes[0] as Node2D

# 그쪽을 향하는 방향. 오른쪽이면 1, 왼쪽이거나 x 가 같으면 -1.
func dir_to(p: Node2D) -> int:
	return 1 if p.global_position.x > global_position.x else -1

# 가로와 세로 거리가 모두 한계 안인가.
func is_within(p: Node2D, reach_x: float, reach_y: float) -> bool:
	var dx: float = absf(p.global_position.x - global_position.x)
	var dy: float = absf(p.global_position.y - global_position.y)
	return dx <= reach_x and dy <= reach_y

# 두 점 사이를 지형(층 1, 바닥과 발판)이 막지 않는가.
func is_clear(from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

# 화면에 보이는가. 보이지 않는 적은 공격을 시작하지 않는다. inset 만큼 안쪽이어야 보이는 것으로 친다.
func on_screen(inset: float = 12.0) -> bool:
	var view := get_viewport()
	if view == null:
		return false
	var at: Vector2 = view.get_canvas_transform() * (global_position + Vector2(0.0, 0.0 if behavior.flies else -24.0))
	return view.get_visible_rect().grow(-inset).has_point(at)

func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	else:
		velocity.y = 0.0

# 걷는 종류가 틱마다 끝에 부른다. 계단이 있는 방에서는 계단을 딛고, 없는 방에서는 move_and_slide 와 똑같다.
func walk() -> void:
	heed()
	if Flight.live.is_empty():
		move_and_slide()
		return
	if stairs.on != null:
		velocity.x *= Flight.PACE
	stairs.before(self)
	move_and_slide()
	stairs.after(self)

# 발을 내딛기 전에 앞의 장치를 본다(Peril). 걷는 종류가 움직이기 바로 앞에서 부른다. 이미 달려들고 있으면 멈추지 못한다.
func heed() -> void:
	if is_on_floor() and behavior.turn() != EnemyBehavior.Turn.RUSH:
		velocity.x = Peril.hold(self, velocity.x, get_physics_process_delta_time())

func has_ground_ahead(check_dir: int, lookahead: float = EDGE_LOOKAHEAD_X) -> bool:
	# 발 앞 lookahead 위치에서 아래 EDGE_LOOKAHEAD_Y 안에 ground/platform이 있는가.
	# 발판 위에 있을 때만 의미 있음 · 공중에선 호출하지 말 것.
	var origin: Vector2 = global_position + Vector2(float(check_dir) * lookahead, -6.0)
	if Flight.under(origin, EDGE_LOOKAHEAD_Y):
		return true
	return not is_clear(origin, origin + Vector2(0.0, EDGE_LOOKAHEAD_Y))

# 달려가는 앞이 끊겼는가. 걷는 적은 좁은 틈에서도 돌아서지만, 달려들던 적이 거기서 서 버리면 공격이 고장 난 것처럼 보인다.
func cliff_ahead(lookahead: float = EDGE_LOOKAHEAD_X) -> bool:
	return not has_ground_ahead(dir, lookahead) and not has_ground_ahead(dir, lookahead + NARROW_GAP)

# 보고 있는 쪽으로 gap 만큼 떨어진 요원에게 달려들 수 있는가. 사이의 바닥이 끊겼으면 닿지도 못하고 턱에서 멈춘다.
func can_rush(gap: float) -> bool:
	var reach: float = maxf(gap, RUSH_ROOM)
	if Peril.bars(self, dir, reach):
		return false
	var at: float = EDGE_LOOKAHEAD_X
	while at < reach:
		if cliff_ahead(at):
			return false
		at += NARROW_GAP * 2.0   # 이보다 성기게 보면 사이에 낀 틈을 건너뛴다
	return not cliff_ahead(reach)

# 사냥 모드 · 진행 방향 벽(부서지는 엄폐 등)에 막히면 반전 대신 짧은 도약으로 타넘는다.
# 지면+벽 접촉일 때만 발동, 도약 중(공중)엔 재발동 없음.
func try_hunt_hop() -> void:
	if is_on_floor() and is_on_wall():
		velocity.y = HUNT_HOP_VELOCITY

# 앞을 막은 턱을 뛰어넘는다. 넘을 수 있는 높이일 때만 뛰고, 못 넘으면 false.
func try_hop(way: int) -> bool:
	if not is_on_floor():
		return true
	var at: Vector2 = global_position + Vector2(0.0, -HOP_CLEAR)
	if not is_clear(at, at + Vector2(float(way) * 60.0, 0.0)):
		return false
	velocity.y = HUNT_HOP_VELOCITY
	return true

# 종류마다 정한 크기(1.3배, 1.4배)는 그대로 두고 좌우만 바꾼다.
func flip_visual(facing_left: bool) -> void:
	if visual != null:
		visual.scale.x = absf(visual.scale.x) * (-1.0 if facing_left else 1.0)

# 예고 점멸의 한 틱. lit 이면 그 색으로, 아니면 평소 색으로 칠한다. 맞아서 번쩍이는 동안은 건드리지 않는다.
func blink(lit: bool, col: Color) -> void:
	if visual != null and (_flash == null or not _flash.is_running()):
		visual.modulate = col if lit else _base_tint

func untint() -> void:
	if visual != null:
		visual.modulate = _base_tint

# 몸을 한 번 물들였다가 평소 색으로 돌린다. 1 을 넘는 색을 주면 몸 윤곽 그대로 그 색으로 번쩍인다(actor.gdshader).
func flash_visual(col: Color, dur: float) -> void:
	if visual == null:
		return
	if _flash != null:
		_flash.kill()
	visual.modulate = col
	_flash = visual.create_tween()
	_flash.tween_property(visual, "modulate", _base_tint, dur)
