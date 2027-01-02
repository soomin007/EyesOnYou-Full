class_name Player
extends CharacterBody2D

signal damaged
signal died
signal revived

const SPEED: float = 240.0
const JUMP_VELOCITY: float = -540.0
const GRAVITY: float = 1400.0
const MAX_FALL_SPEED: float = 1100.0
const GLIDE_FALL_SPEED: float = 130.0  # glide(공중 글라이드) 시 점프 키 홀드 중 최대 낙하 속도
const ATTACK_COOLDOWN: float = 0.42  # 연사 하향 0.30→0.42(2026-08-20): 무지성 홀드 억제 + 권총 무게. T2 속사(×0.70)면 예전 기본과 비슷.
const STROLL: float = 0.30           # 스틱을 살짝 기울였을 때의 걸음. 뛰는 빠르기의 몇 배인가
const DASH_SPEED: float = 720.0
const DASH_DURATION: float = 0.18
const DASH_COOLDOWN: float = 0.7
const INVULN_AFTER_HIT: float = 0.8
const SKILL_COOLDOWN: float = 3.5  # explosive 재사용 대기 (너프: 3.0→3.5, "만능" 억제)

# 수류탄 투척(explosive 스킬) · 몸에서 터지는 근접기 대신 포물선 투척으로 재설계(엄폐 뒤에서 먼 적 타격).
# 누르고 있으면 떨어질 자리가 멀어지고, 끝까지 가면 다시 가까워진다. 놓으면 던진다. 궤도/착탄/폭발반경 미리보기를 그린다.
# 예전에는 멀어지기만 해서 한 번 지나치면 되돌릴 방법이 없었고, ▼ 로 취소한다는 것도 튜토리얼에서 한 번 말할 뿐이었다(2027-01-02 사용자).
const GRENADE_CHARGE_TIME: float = 1.1   # 0 → 최대 사거리까지 홀드 시간 (제어 여유 위해 0.8→1.1로 완화)
const GRENADE_STAY: float = 0.35         # 가장 멀 때와 가장 가까울 때 머무는 시간
const GRENADE_SIGN: float = 0.3          # 이만큼 겨누고 있으면 취소하는 글쇠를 알려 준다. 바로 던지는 사람에게는 뜨지 않는다
const GRENADE_SIGN_AT := Vector2(34.0, -62.0)   # 그 안내가 뜨는 자리. 날아갈 길과 겹치지 않게 등 뒤다
const GRENADE_MIN_SPEED: float = 430.0
const GRENADE_MAX_SPEED: float = 840.0
const GRENADE_LAUNCH_ANGLE: float = 0.98  # rad(~56°) · 엄폐물을 넘기는 로브 각도(고정)
const DROP_THROUGH_DURATION: float = 0.25  # 플랫폼 통과 예외 유지 시간

# 점프 입력 관용(플랫포머 표준). coyote = 가장자리에서 막 떨어진 직후에도 지상 점프 허용,
# jump buffer = 착지 직전 누른 점프 입력을 기억해 착지 순간 발동. 둘 다 "분명 점프했는데
# 안 올라가짐"(2차 피드백 다수) 해소용 · 원인은 docs/design/known_issues.md 참조.
const COYOTE_TIME: float = 0.05
const JUMP_BUFFER_TIME: float = 0.10

# 충전형 방패(barrier) · SkillTreeData.barrier 라인.
# T1: 10초 충전 후 1회 피격 무효 / T2: 6초 충전 / T3: 무효 직후 0.6s 무적.
const BARRIER_CHARGE_T1: float = 10.0
const BARRIER_CHARGE_T2: float = 6.0
const BARRIER_INVULN_T3: float = 0.6

# 비상 부활(shield) · SkillTreeData.shield 라인. T1 1회 부활 / T2 부활 HP 2 / T3 재충전.
# (이름은 barrier "에너지 방어막"과 헷갈리지 않게 "부활"로 통일.)
const SHIELD_RECHARGE_TIME: float = 30.0  # T3 · 부활 소진 후 이 시간 뒤 재무장

const CHEST: Vector2 = Vector2(0.0, -28.0)   # 발밑 원점에서 가슴까지. 몸에서 나는 이펙트의 자리
const ATTACK_MUZZLE_X: float = 13.0
const ATTACK_MUZZLE_Y: float = -31.0  # 총구 높이 · 5두신 비례 재조정 후 새 손목 위치
# VEIL 이 겨눠 줄 때 총이 도는 축. 어깨의 개머리가 닿는 자리다. 겨눈 총알은 이 축에서 표적까지의 곧은 줄 위로만 난다.
# 수평 총구(ATTACK_MUZZLE)에서 기울여 쏘면 보이는 총구와 총알의 길이 최대 12픽셀 어긋나서, 총알이 휘어 나가는 것처럼 보인다.
const AIM_PIVOT := Vector2(7.0, -35.5)
const AIM_REACH: float = 6.0          # 축에서 총알이 태어나는 자리까지. 몸의 판정 안이라 벽 속에서 태어나지 않는다
const EXPLOSION_RADIUS: float = 180.0
# 너프: 3→2. 방패병(HP3)을 한 방에 못 죽이게 해 "모든 적 올킬 만능"을 깬다. 단 방패 무시 AoE라
# 정면 못 뚫는 방패병에 여전히 유효(2뎀×2) + patrol·sniper·drone·bomber는 한 방 유지 → 군집/방패 상성 보존.
const EXPLOSION_DAMAGE: int = 2
# 1회 폭발이 타격하는 최대 적 수 · 뭉친 적을 한 방에 몰살하는 문제(사용자: 감시탑 발판에서 전멸)
# 방지. 가장 가까운 적부터 이 수만큼만. 군집 처리는 되되 "올킬"은 막는다.
const MAX_EXPLOSION_HITS: int = 3

var facing: int = 1
var attack_cd: float = 0.0
# 사격 중 이동 감속(2026-08-20) · "손을 떼는 게 손해"이던 무지성 홀드를 뒤집는다. 발사마다
# 짧은 감속 창이 갱신돼 홀드 연사 중엔 지속 감속, 손을 떼면 곧 풀 스피드로 복귀.
# fire_boost T2는 감속을 완화(옛 "사격 후 가속"은 이 감속과 정면 모순이라 재설계).
const _FIRE_SLOW_DURATION: float = 0.45  # 쿨다운(0.42)보다 살짝 길어 홀드 중 끊김 없이 이어짐
const _FIRE_SLOW_MULT: float = 0.7
const _FIRE_SLOW_MULT_T2: float = 0.85
var fire_slow_t: float = 0.0
# 어두운 방(NightRules)에서만 쓴다. 몸 그림(AgentRig)도 읽는다.
var aim_tilt: float = 0.0        # VEIL 이 총구를 기울인 각(라디안, 아래가 양수)
var aim_up: bool = false         # 쏘지 않는 동안에도 총을 어깨에 올리고 있는가
var pounce: NightPounce = null   # 모르는 경비에게 뛰어들어 제압하는 중
var pouncing: bool = false       # 그 가운데 뛰어드는 동안
var felling: bool = false        # 닿아서 치고 거두는 동안
var jab_t: float = 0.0            # 붙은 적을 개머리로 치고(CloseHit) 거두기까지 남은 시간. 그동안 felling 이다
var jab_cd: float = 0.0
var bounced: bool = false        # 친 것이 쇠나 방패에 튕겼는가. 그림(AgentRig)이 읽어서 총을 튕겨 올린다
var down_taken: int = -1           # 이 틱까지는 ▼ 를 다른 일에 쓴다(FallenArm 이 총을 바꿀 때). 그동안은 발판을 내려가지 않는다
var arm: Node2D = null            # 적에게서 주워 든 총(scripts/arms/HeldArm.gd). 있는 동안에는 공격 버튼을 이 총이 받는다
var torch_on: bool = false       # 손전등을 켜고 있는가. 켜면 겨눈 채 천천히 걷는다
var haste: float = 1.0           # 발의 빠르기에 곱한다(NightSkills 의 가속)
# hp T3 "피격 슬로모" · 피격 시 짧게 Engine.time_scale 감소.
const _HIT_SLOWMO_DURATION: float = 0.35
const _HIT_SLOWMO_SCALE: float = 0.4
var slowmo_active: bool = false
# 아슬아슬하게 피하기(docs/design/fun_pass.md 3.4). 대시의 무적 시간에 적의 공격을 받아 내면 잠깐 느려지고 회복 조각을 얻는다.
const NEAR_DODGE_SLOW: float = 0.25   # 느려지는 시간(실제 시간). 피했다는 것을 알아볼 만큼만 두고 싸움의 흐름은 끊지 않는다
const NEAR_DODGE_RATE: float = 0.35
const NEAR_DODGE_CD: float = 1.5      # 함께 날아온 탄 여러 발은 한 번으로 친다. 이어지는 빔 속에서 거듭 얻지도 못한다
var _dash_guard_t: float = 0.0        # 대시가 준 무적이 남은 시간. 맞은 뒤의 무적과 섞이지 않게 따로 센다
var _near_dodge_cd: float = 0.0
const HEAL_WAIT: float = 0.3          # 네 개가 다 찬 하트를 보여 주고 나서 체력으로 바꾼다
var _heal_wait: float = 0.0
var jumps_used: int = 0
var shots_fired: int = 0   # 이 스테이지 발포 수(스테이지마다 새 Player라 0에서 시작). 평화주의 이스터에그 판정.
# 이스터에그 · 숨은 대체 색(스킨). 잠금 해제 시 visual.modulate로 시안 틴트 적용.
# 플래시(부활 등)가 visual.modulate를 리셋할 때 흰색이 아니라 이 값으로 되돌려 스킨이 유지되게 한다.
const SKY_TINT: Color = Color(0.68, 1.0, 1.22)
var _skin_tint: Color = Color(1, 1, 1)
var _coyote_t: float = 0.0       # 바닥을 떠난 뒤 지상 점프가 아직 유효한 잔여 시간
var _jump_buffer_t: float = 0.0  # 착지 직전 누른 점프 입력을 기억하는 잔여 시간
# 환경 레버 · Area2D body_entered 시 LeverInteractable이 직접 세팅한다.
# attack 입력이 사격 대신 레버 당기기로 흡수된다.
var nearby_lever: Node = null
var dash_timer: float = 0.0
# 대시 분사와 잔상(2026-08-23 사용자 "정지 상태의 파란 선이 잔상 같아 이상하다"). 발목 분사구의
# 불빛은 움직일 때만 켜지고(AgentRig 가 속도를 읽는다), dash_boost 를 가진 대시에는 잔상을 남긴다.
var _ghost_cd: float = 0.0
var _skid_cd: float = 0.0          # 스키드 먼지 재발화 방지(그래픽 패키지 1차)
var dash_cd: float = 0.0
var skill_cd: float = 0.0
var invuln: float = 0.0
# 대피 칸 숨기(2026-08-22 사용자 안: "뒤로 숨는 공간" + 능동 입력) · Stage가 hide_zone을
# 매 물리틱 세팅(칠해진 칸 x밴드 안), 칸 안에서 ▼ 홀드 + 이동 입력 없음이면 hiding.
# 숨어 있는 동안에는 아무것에도 맞지 않는다. 몸이 벽 속으로 100 넘게 물러나 있으므로 통로를 날아가는 총알은 앞으로 지나간다(2027-01-02 사용자 지적).
# 그 대신 숨은 채로는 쏘지 못한다. 쏘려면 나와야 한다. Blackthorne(1994)의 벽에 붙기가 같은 규칙이다.
# 몸을 칸 속으로 물리는 연출(뒷벽 앞에 서고 어두워짐)은 _step_back이 _bay_k 램프로 만든다.
# 빔(SweepBeam)·열차(TrainHazard)의 세이프 판정 조건 = 밴드 안 + hiding.
var stairs: Flight.Feet = Flight.Feet.new()      # 계단을 딛는 발. 그림(HumanRig)도 이것을 읽어 발을 디딤판에 놓는다
# 몸이 게임 면에서 뒤로 물러난 거리. 판정은 제자리에 두고 그림만 구운 방의 원근대로 줄이고 옮긴다(Depth). 문 안과 대피 칸에서 쓴다.
var inward: float = 0.0
const OPEN := Vector2(-1000000.0, 1000000.0)
var slot: Vector2 = OPEN                 # 벽의 구멍으로 보이는 가로의 자리(왼쪽 끝과 오른쪽 끝). 그 밖은 벽에 가려 그리지 않는다
var lit_by: Color = Color.WHITE          # 들어가 있는 곳의 등이 몸을 물들이는 색
var shade: GroundShadow = null           # 발밑의 그림자. Stage 가 넣어 준다
var leaving: ExitWalk = null             # 출구로 걸어 나가는 중. 몸을 이것에 맡긴다
const BAY_DEEP: float = 102.0            # 대피 칸에 들어서면 이만큼 뒤에 선다. 뒷벽에서 24 앞이다(tools/bake/Devices.gd 의 NICHE_FEET)
var bay: Vector2 = Vector2.ZERO          # 지금 들어설 수 있는 대피 칸: x 가운데, y 반너비
var _bay_k: float = 0.0                  # 칸 속으로 들어선 정도(0~1)
var _bay_dx: float = 0.0                 # 칸의 가장자리에서 들어서면 옆벽에 몸이 박히지 않게 옆으로 비킨다
var flung: Flung = null                  # 열차에 치여 벽 쪽으로 튕겨 나가는 중. 보이는 자리와 깊이만 옮긴다
var hide_zone: bool = false
var hiding: bool = false
# 클리어 연출 보호: 연출 동안 게임이 pause되지 않아 잔여 위협(추격 벽·탄·빔)이 플레이어를
# 죽일 수 있다(사용자 2026-08-16, 붕괴 회랑 엔딩 멘트 중 사망). invuln과 달리 깜빡임 없음.
# StageClear._begin_clear_sequence가 켜고 씬 전환까지 유지.
var clear_protect: bool = false
# 외부 넉백(열차 등) · _handle_input이 지속 시간 동안 입력 대신 이 속도를 쓴다.
var _knockback_v: Vector2 = Vector2.ZERO
var _knockback_t: float = 0.0
# 바람 속도 오프셋(px/s) · WindGust(옥상 돌풍)가 매 프레임 세팅·해제. _handle_input에서 적용.
var wind_x: float = 0.0
# 컨베이어 바닥 오프셋(px/s) · ConveyorBelt(물류 창고)가 세팅·해제. 지면에 있을 때만 민다.
var floor_push_x: float = 0.0

# 외부 충격(열차 피격 등)이 부르는 넉백. y는 즉시 1회 적용(점프 물리에 맡김), x는 dur 동안 유지.
func apply_knockback(v: Vector2, dur: float = 0.25) -> void:
	_knockback_v = v
	_knockback_t = dur
	if v.y != 0.0:
		velocity.y = v.y
# 수류탄 차징 상태
var _charging: bool = false
var _grenade_charge: float = 0.0
var _grenade_t: float = 0.0       # 겨누고 있은 시간
var aim_dropped: bool = false     # 겨누다 그만두었다. 팔을 휘두르지 않고 내린다(AgentRig)
var _lob_t: float = 0.0           # 단추를 놓은 뒤 폭발물이 손에서 떠나기까지 남은 시간
var _lob_v: Vector2 = Vector2.ZERO
var _grenade_sign: RecordKey = null
var _aim_preview: Node2D = null
var _press_t: float = -1.0       # 어두운 방에서 스킬 단추를 누르고 있은 시간. 음수이면 누르기 시작하지 않은 것이다(_night_button)
var _volley: int = 0             # 여러 갈래로 쏠 때마다 하나씩 오르는 번호. 한 번에 나간 총알은 한 몸에 하나만 박힌다(Bullet.volley)

# 겉모습(AgentRig). 자세와 총구 불꽃은 이 노드가 속도와 상태를 읽어 스스로 만든다.
# 여기서는 좌우 뒤집기, 숨기, 무적 깜빡임, 스킨 색만 정한다(_update_visual).
var visual: Node2D
var torso: Node2D = null      # 몸 메시. 스킬을 얻은 순간의 섬광에 쓴다
var gliding: bool = false     # 활강 중(점프를 누른 채 천천히 떨어지는 중). 겉모습이 날개를 편다
var _flash_k: float = 0.0     # 방어막과 부활의 흰 섬광. 1 에서 0 으로 옅어진다
var _glide_wisp_t: float = 0.0

# explosive T3 · 2회 충전. 사용 시 charges -1, cd 끝나면 +1 누적.
var skill_charges: int = 1
var skill_max_charges: int = 1

# barrier 상태
var barrier_ready: bool = false
var barrier_charge_t: float = 0.0
var barrier_indicator: Node2D = null
var _veiled: float = 1.0         # 어둠에 숨은 동안 막이 옅어지는 정도

# shield(비상 부활) T3 재충전 상태 · 부활 소진 후 recharge_t 동안 비무장, 0 도달 시 재무장.
# (T1/T2는 GameState.skills에서 erase되어 1회용이라 이 상태를 안 씀.)
var shield_spent: bool = false
var shield_recharge_t: float = 0.0

# 설정에서 스킨을 바꾸면 바로 반영한다. 설정 창이 그룹 "player" 로 찾아 부른다. 금색은 AgentRig 가 스스로 갈아입고, 여기서는 하늘색만 맡는다. 플래시 리셋 목표
# (_skin_tint)까지 함께 바꿔야 이후 부활·피격 플래시가 옛 색으로 되돌리지 않는다.
# 알파는 보존: invuln 깜빡임(modulate.a)이 진행 중일 수 있다.
func refresh_gear() -> void:
	_skin_tint = SKY_TINT if GameState.gear == "sky" else Color(1, 1, 1)
	if visual != null:
		visual.modulate = Color(_skin_tint.r, _skin_tint.g, _skin_tint.b, visual.modulate.a)

func _ready() -> void:
	add_to_group("player")
	z_index = 2
	# 명시 AudioListener2D · default listener는 active Camera2D인데, ARENA(보스전)에선
	# 카메라가 월드 중앙 고정이라 거리 감쇠가 플레이어 기준이 아니게 됨. listener를
	# 플레이어에 묶으면 카메라 모드와 무관하게 positional audio가 플레이어 위치 기준.
	var listener := AudioListener2D.new()
	add_child(listener)
	listener.make_current()
	visual = CharacterArt.build_player(self)
	refresh_gear()
	torso = visual.get_node_or_null("Torso")
	_refresh_skill_charges()
	# 스킬 부착물(파우치·윙 등) · 초기 1회 + 스킬 변경 시 갱신(성장 가시화).
	CharacterArt.attach_player_skill_parts(torso, GameState.skills)
	if not GameState.skills_changed.is_connected(_on_skills_changed):
		GameState.skills_changed.connect(_on_skills_changed)
	# barrier 표시: 충전이 끝나면 몸 전체(28x56)를 감싸는 얇은 막이 숨쉬듯 뛴다.
	# 가장자리만 빛나고 안은 비어 있어 몸을 가리지 않는다. 세기와 크기는 _tick_barrier가 정한다.
	barrier_indicator = _BarrierAura.new()
	barrier_indicator.name = "BarrierAura"
	barrier_indicator.position = Vector2(0.0, -28.0)
	barrier_indicator.modulate.a = 0.0
	add_child(barrier_indicator)
	Fx.warm.call_deferred(get_parent())

class _BarrierAura extends Node2D:
	func _ready() -> void:
		material = Fx.material()
	func _process(_delta: float) -> void:
		if modulate.a > 0.01 and is_visible_in_tree():
			queue_redraw()
	func _draw() -> void:
		var flow: float = fposmod(Time.get_ticks_msec() * 0.00032, 1.0)
		Fx.shape(self, FxRecipes.K_BUBBLE, Vector2(0.0, -1.0), Vector2(25.0, 34.0), Color(0.62, 0.90, 1.0, 1.5), flow, 5)

var _was_on_floor: bool = true
const _STEP_INTERVAL: float = 0.32
var _step_t: float = 0.0
var tread: float = 0.0            # 발소리를 이만큼(dB) 키운다. 음악이 사라진 마지막 골목에서 쓴다(CutParting)

# 이동 발판 탑승 보정(2026-08-30 사용자 "방향 전환 앞뒤로 반대로 미끄러진다") · 엔진은 발판 속도를
# 직전 물리 스텝의 이동량으로 계산해 실어 나르므로, 가속 중엔 한 스텝만큼 뒤처지고 감속 중엔 앞선다
# (실측 190px/s에서 ±3.2px = 정확히 1스텝). 이번 스텝의 실제 발판 이동량과 엔진이 적용한 양의 차이를
# 그 자리에서 메운다(RuleSmoke ④가 0.00px를 감시). 발밑 발판은 짧은 하향 레이로 찾는다(정지 상태의 move_and_slide는 충돌 목록을
# 안 남긴다 · Enemy._ray_exclude와 같은 이유).
func _ride_moving_platform(delta: float) -> void:
	if not is_on_floor():
		return
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -4.0), global_position + Vector2(0.0, 10.0), 1)
	q.exclude = [get_rid()]
	var r: Dictionary = get_world_2d().direct_space_state.intersect_ray(q)
	if r.is_empty() or not (r.collider is MovingPlatform):
		return
	var mp: MovingPlatform = r.collider as MovingPlatform
	# 수평만 보정한다. 수직은 엔진의 충돌·스냅이 접지를 유지하고(리프트 실측 ±2.6px · 시각 무해),
	# 발을 새 윗면에 직접 맞추면 원웨이 발판의 접지 판정이 풀린다(실측 302프레임 · 낙하 위험).
	var dx: float = mp.step_motion(delta).x - get_platform_velocity().x * delta
	if absf(dx) > 0.001:
		global_position.x += dx

# 조작 없이 떨어지기만 한다. 활강은 하지 않는다.
func fall(delta: float) -> void:
	gliding = false
	velocity.y = 0.0 if is_on_floor() else minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)

# 한 동작에 키가 여럿 묶여 있다. 그 가운데 하나를 누르고 있는 동안에는 다른 키를 눌러도 엔진이 새로 누른 것으로 치지 않는다.
# 그래서 점프가 W 와 Space 에 함께 묶여 있을 때, W 에 손가락을 얹은 채 Space 를 누르면 점프가 나가지 않았다(2026-12-26 사용자).
# 그렇게 누른 것을 여기에 적어 다음 틱에 함께 센다.
const TAPS: Array[StringName] = [&"jump", &"dash", &"skill"]
var no_jump: float = 0.0                 # 이만큼(초)은 뛰지 않는다. 말을 넘기는 글쇠가 점프와 같은 자리에서 쓴다(ArchiveOverlay)
var _held: Dictionary = {}               # 지난 틱에 눌려 있던 동작
var _again: Array[StringName] = []       # 이미 눌려 있는 동작의 다른 키를 새로 누른 것

func _input(event: InputEvent) -> void:
	if not is_physics_processing() or event is InputEventMouseMotion or event is InputEventJoypadMotion:
		return   # 패드의 스틱과 방아쇠는 조금만 움직여도 누른 것으로 또 들어온다
	for act in TAPS:
		if _held.get(act) == true and event.is_action_pressed(act) and not _again.has(act):
			_again.append(act)

func _tapped(act: StringName) -> bool:
	return Input.is_action_just_pressed(act) or _again.has(act)

func _physics_process(delta: float) -> void:
	_step(delta)
	_again.clear()
	for act in TAPS:
		_held[act] = Input.is_action_pressed(act)

func _step(delta: float) -> void:
	if leaving != null:
		_tick_timers(delta)
		dash_timer = 0.0
		leaving.step(delta)
		_update_visual()
		return
	# 지난 프레임의 최종 수평 속도 · 스키드(급정지) 감지는 입력 처리 "전" 값이어야 한다
	# (이동이 입력 직결이라 입력을 끊는 프레임엔 velocity.x가 이미 0).
	var prev_vx: float = velocity.x
	_tick_timers(delta)
	if pounce != null:
		if pounce.step(delta):
			_update_visual()
			return
		pounce = null
	_handle_input(delta)
	_apply_gravity(delta)
	var fall_v: float = velocity.y   # 착지 먼지용 · move_and_slide가 지우기 전의 낙하 속도
	if not Flight.live.is_empty():
		stairs.before(self)
	move_and_slide()
	if not Flight.live.is_empty():
		stairs.after(self)
	_ride_moving_platform(delta)
	var on_floor_now: bool = is_on_floor()
	# 착지 SFX · 공중에서 지면으로 전이된 순간 한 번. 짧은 hop은 step과 비슷해서
	# 발이 떴던 시간이 있을 때만(=jumps_used > 0 또는 _was_on_floor false) 의미.
	if on_floor_now and not _was_on_floor:
		SfxPlayer.play("player_land")
		# 착지 먼지(그래픽 패키지 1차) · 낙하 속도 비례. 잔걸음 hop(느린 착지)은 무먼지.
		if fall_v > 380.0:
			Fx.land_dust(get_parent(), global_position, clampf((fall_v - 380.0) / 620.0, 0.25, 1.0))
	# 스키드 먼지 · 달리다 입력을 끊으면 속도가 즉시 0이라(입력 직결 이동) 그 프레임이 급정지.
	if on_floor_now and _was_on_floor and absf(prev_vx) > 190.0 and absf(velocity.x) < 40.0 \
			and dash_timer <= 0.0 and _skid_cd <= 0.0:
		_skid_cd = 0.3
		Fx.skid_dust(get_parent(), global_position, 1 if prev_vx > 0.0 else -1)
	if _skid_cd > 0.0:
		_skid_cd -= delta
	_was_on_floor = on_floor_now
	if on_floor_now:
		jumps_used = 0
		_coyote_t = COYOTE_TIME
	else:
		_coyote_t = maxf(_coyote_t - delta, 0.0)
		# 코요테가 소진됐는데 아직 점프를 안 썼으면(=걸어서 떨어짐), 지상 점프를 '쓴 것'으로 처리.
		# 안 하면 jumps_used=0이 남아 한참 뒤에 눌러도 공중 점프 스택이 그대로라 과하게 관대함
		# (사용자 보고: "0.5초 뒤에도 더블점프됨"). 더블점프 1회는 남아 공중 리커버리는 유지.
		if _coyote_t <= 0.0 and jumps_used == 0:
			jumps_used = 1
	# 발걸음 SFX · 지면에서 충분한 속도로 이동 중일 때만 일정 간격으로.
	if on_floor_now and absf(velocity.x) > 30.0:
		_step_t += delta
		if _step_t >= _STEP_INTERVAL:
			_step_t = 0.0
			SfxPlayer.play("player_step", tread)
	else:
		_step_t = _STEP_INTERVAL  # 다시 걷기 시작하면 즉시 첫 step 트리거되도록.
	_update_visual()

# 대시가 남기는 것(2026-12-25). 박차고 나간 자리에 먼지가 밀려나고(_try_dash), 지나간 자리에서 찢긴 공기가 풀어지고,
# 멈춘 자리에 미끄러진 먼지가 인다. dash_boost 를 가진 대시는 발목에서 뜨거운 줄기도 뻗는다.
# 몸이 뒤로 번지는 것과 분사구의 불빛은 AgentRig 가 빠르기를 읽어 스스로 그린다.
func _update_dash_visuals(delta: float) -> void:
	# 대시 끝자락(잔여 0.05s 미만)엔 안 남긴다 · 대시 직후 낙하하면 마지막 잔상이 허공에
	# 걸려 "캐릭터 위에 남는 버그"로 읽혔다(연습장 실플레이 2026-08-23). 페이드도 짧게.
	if dash_timer > 0.05:
		_ghost_cd -= delta
		if _ghost_cd <= 0.0:
			_ghost_cd = 0.045
			Fx.dash_trail(get_parent(), global_position, facing, is_on_floor(), GameState.get_skill_tier("dash_boost") >= 1)
	else:
		_ghost_cd = 0.0

func _tick_timers(delta: float) -> void:
	if attack_cd > 0.0:
		attack_cd -= delta
	if fire_slow_t > 0.0:
		fire_slow_t -= delta
	jab_cd = maxf(jab_cd - delta, 0.0)
	if jab_t > 0.0:
		jab_t -= delta
		if jab_t <= 0.0:
			felling = false
			bounced = false
	if dash_timer > 0.0:
		dash_timer -= delta
		if dash_timer <= 0.0 and is_on_floor():
			Fx.skid_dust(get_parent(), global_position, facing)
	_update_dash_visuals(delta)
	if dash_cd > 0.0:
		dash_cd -= delta
	if _lob_t > 0.0:
		_lob_t -= delta
		if _lob_t <= 0.0:
			_let_go()
	if skill_cd > 0.0:
		skill_cd -= delta
		# 쿨다운 종료 · charges 미만이면 +1 (T3 2회 충전).
		if skill_cd <= 0.0 and skill_charges < skill_max_charges:
			skill_charges += 1
			if skill_charges < skill_max_charges:
				skill_cd = get_skill_cd_max()  # 다음 충전 시작
	if invuln > 0.0:
		invuln -= delta
	_dash_guard_t = maxf(_dash_guard_t - delta, 0.0)
	_near_dodge_cd = maxf(_near_dodge_cd - delta, 0.0)
	_tick_heal_shards(delta)
	if leaving == null:
		_step_back(delta)
	_flash_k = maxf(0.0, _flash_k - delta / 0.6)
	# shield T3 재충전 · 소진 상태에서 시간 경과 후 재무장(보호 복귀를 플래시로 알림).
	if shield_spent:
		shield_recharge_t -= delta
		if shield_recharge_t <= 0.0:
			shield_spent = false
			_show_shield_flash()
	_tick_barrier(delta)

# 대피 칸에 숨으면 몸이 칸 속으로 들어가 뒷벽 앞에 선다. 판정(hiding)은 누르는 순간 바뀌고 이것은 그림만 옮긴다.
func _step_back(delta: float) -> void:
	if flung != null and (hiding or not flung.step(delta, _knockback_t <= 0.0 and (absf(velocity.x) > 40.0 or velocity.y < -100.0 or dash_timer > 0.0 or attack_cd > 0.0))):
		flung = null
	# 나올 때는 달리는 만큼 서두른다. 천천히 나오면 칸의 옆벽 뒤로 지나가 몸이 잠깐 사라진다.
	_bay_k = move_toward(_bay_k, 1.0 if hiding else 0.0, delta * (5.5 if hiding else 7.0 + absf(velocity.x) / 60.0))
	if _bay_k <= 0.0:
		inward = flung.deep() if flung != null else 0.0
		slot = OPEN
		return
	inward = BAY_DEEP * smoothstep(0.0, 1.0, _bay_k)
	var off: float = global_position.x - bay.x
	if hiding:
		_bay_dx = clampf(off, 26.0 - bay.y, bay.y - 26.0) - off
	var from: Vector2 = Depth.eye(self)
	slot = BakedRoom.niche_gap(bay, inward, from)

# 회복 조각 네 개를 체력 한 칸으로 바꾼다. 맞은 뒤의 무적이 끝날 때까지는 기다린다.
# 맞은 순간에 채우면 맞은 줄도 모르고 지나간다.
func _tick_heal_shards(delta: float) -> void:
	if invuln > 0.0 or GameState.heal_shards < GameState.HEAL_SHARDS_PER_HP:
		_heal_wait = HEAL_WAIT
		return
	_heal_wait -= delta
	if _heal_wait <= 0.0 and GameState.spend_heal_shards():
		SfxPlayer.play("hp_collect")
		Fx.pickup(get_parent(), global_position + CHEST, UiKit.HEAL, 1.6)

func _tick_barrier(delta: float) -> void:
	# barrier 라인 미보유 시 indicator 숨김.
	if not GameState.has_skill("barrier"):
		if barrier_indicator != null:
			barrier_indicator.visible = false
		return
	if barrier_indicator != null:
		barrier_indicator.visible = true
	if barrier_ready:
		# 충전 완료 · 사용자 피드백: 충전 중 색 정도로 연하게. 펄스 폭도 작게.
		if barrier_indicator != null:
			var pulse: float = 0.40 + 0.10 * sin(Time.get_ticks_msec() * 0.004)
			_veiled = move_toward(_veiled, 0.24 if LightsOut.hides() else 1.0, delta * 3.0)      # 어둠에 숨었는데 막이 환하면 적이 왜 못 보는지 알 수 없다
			barrier_indicator.modulate.a = pulse * _veiled
			var s: float = 1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.005)
			barrier_indicator.scale = Vector2(s, s)
		return
	# 충전 진행 · 사용자 피드백: 충전 중에는 안 보임.
	var charge_max: float = BARRIER_CHARGE_T2 if GameState.get_skill_tier("barrier") >= 2 else BARRIER_CHARGE_T1
	barrier_charge_t += delta
	if barrier_indicator != null:
		barrier_indicator.modulate.a = 0.0
		barrier_indicator.scale = Vector2(1.0, 1.0)
	if barrier_charge_t >= charge_max:
		barrier_ready = true
		barrier_charge_t = 0.0
		# 충전 완료 시 짧은 펄스 + 작은 후광
		if barrier_indicator != null:
			var tw := barrier_indicator.create_tween()
			barrier_indicator.scale = Vector2(2.6, 2.6)
			tw.tween_property(barrier_indicator, "scale", Vector2(1.0, 1.0), 0.25)

func _handle_input(delta: float) -> void:
	var dir: float = Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		if jab_t <= 0.0:              # 치는 동안에는 치던 쪽을 본다
			facing = 1 if dir > 0.0 else -1
		# 스틱을 살짝 기울이면 걷고, 절반을 넘기면 끝까지 기울인 것과 같다. 키보드와 화면 단추는 늘 1 이다.
		dir = signf(dir) * lerpf(STROLL, 1.0, smoothstep(0.15, 0.50, absf(dir)))

	if _knockback_t > 0.0:
		# 외부 넉백(열차 등) 우선 · 잠깐 입력 대신 임펄스 속도. 대시보다도 우선(치인 쪽이 진실).
		_knockback_t = maxf(_knockback_t - delta, 0.0)
		velocity.x = _knockback_v.x
	elif dash_timer > 0.0:
		# dash_boost T2 = 대시 거리 +30% → 속도 *1.3 (지속시간은 그대로라 거리 늘어남)
		var dash_speed_mult: float = 1.3 if GameState.get_skill_tier("dash_boost") >= 2 else 1.0
		velocity.x = float(facing) * DASH_SPEED * dash_speed_mult
	else:
		# 사격 감속 · 발사 직후 창 동안 이동 ×0.7(속사는 ×0.85). 홀드 연사 = 지속 감속.
		# 대시 분기가 위에서 우선이라 대시 회피는 감속과 무관(사격 중 탈출 수단 보존).
		var move_mult: float = 1.0
		if fire_slow_t > 0.0:
			move_mult = _FIRE_SLOW_MULT_T2 if GameState.get_skill_tier("fire_boost") >= 1 else _FIRE_SLOW_MULT
		if torch_on:
			move_mult = minf(move_mult, _FIRE_SLOW_MULT)
		if stairs.on != null:
			move_mult = minf(move_mult, Flight.PACE)
		velocity.x = dir * SPEED * move_mult * haste
	# 바람(옥상 돌풍 등) · WindGust가 매 프레임 세팅하는 속도 오프셋. 공중에서 크게,
	# 지상에선 살짝만 밀린다. 넉백 중엔 임펄스가 진실이라 제외.
	if wind_x != 0.0 and _knockback_t <= 0.0:
		velocity.x += wind_x * (1.0 if not is_on_floor() else 0.25)
	# 컨베이어(창고) · 바람과 반대로 지면에서만 민다(벨트 결을 타거나 거스르는 손맛).
	if floor_push_x != 0.0 and _knockback_t <= 0.0 and is_on_floor():
		velocity.x += floor_push_x

	# 점프 입력은 버퍼에 기억해 두고 매 프레임 소비를 시도(jump buffer). 착지 직전 입력도
	# 착지 순간 발동하고, coyote 윈도우 안이면 가장자리 이탈 직후에도 지상 점프가 나간다.
	no_jump = maxf(0.0, no_jump - delta)
	if _tapped(&"jump") and no_jump <= 0.0:
		_jump_buffer_t = JUMP_BUFFER_TIME
	if _jump_buffer_t > 0.0:
		_jump_buffer_t = maxf(_jump_buffer_t - delta, 0.0)
		if _try_jump():
			_jump_buffer_t = 0.0
	# 전투 차단(연출/??? 방) 진입 시 진행 중인 수류탄 차징 취소.
	if GameState.restrict_combat_input and _charging:
		_cancel_grenade_charge()
	# 전투 입력 제한 (??? 맵에서) · 이동/점프만 허용
	if not GameState.restrict_combat_input:
		# 레버 영역 내에서는 attack 입력이 사격 대신 레버 당기기에만 쓰임 (꾹 누름 사격도 차단).
		if nearby_lever != null and is_instance_valid(nearby_lever):
			if Input.is_action_just_pressed("attack") and nearby_lever.has_method("try_pull"):
				nearby_lever.try_pull()
		# 공격 · 꾹 누르면 쿨다운마다 자동 연발. _try_attack이 cd 체크해 자체 무시.
		elif Input.is_action_pressed("attack") and not hiding:
			_try_attack()
		if _tapped(&"dash"):
			_try_dash()
		# 폭발(explosive) = 수류탄 투척: 홀드로 사거리 차징 → 놓으면 투척(궤도 미리보기).
		if NightRules.on:
			_night_button(delta)
		elif GameState.get_skill_tier("explosive") > 0:
			if _tapped(&"skill") and not hiding:
				_begin_grenade_charge()
			elif _charging and Input.is_action_pressed("skill"):
				_hold_grenade(delta)
			if _charging and Input.is_action_just_released("skill"):
				_throw_grenade()
	if Input.is_action_just_pressed("move_down"):
		if _charging:
			# 수류탄 차징 중 ▼ = 투척 취소(충전/쿨다운 소모 없음). 각도 고정이라 ▼가 비어 취소로 씀.
			_cancel_grenade_charge()
		elif Engine.get_physics_frames() > down_taken:
			# 바닥: 원웨이 발판 통과. (공중 ▼는 비어 있음 · 활강은 점프 홀드 방식이라 취소 키 불필요.)
			_try_drop_through()
	# 대피 칸 숨기 · 칸 안 + 지상 + ▼ 홀드 + 이동/대시/넉백 없음. 이동 입력이 자연스럽게 푼다.
	hiding = hide_zone and is_on_floor() and Input.is_action_pressed("move_down") \
		and dir == 0.0 and dash_timer <= 0.0 and _knockback_t <= 0.0

# 어두운 방의 스킬 단추는 손전등이다. 폭발물을 익힌 요원이 조금 더 누르고 있으면 폭발물을 겨누기 시작하고, 떼면 던진다.
# 폭발물이 없으면 길게 누를 까닭이 없으므로 누르는 순간에 켜진다. 시험판의 요원도 그렇다.
func _night_button(delta: float) -> void:
	if NightRules.trial or GameState.get_skill_tier("explosive") == 0:
		if _tapped(&"skill"):
			NightRules.stage.flip_torch()
		return
	if _tapped(&"skill"):
		_press_t = 0.0
	if Input.is_action_pressed("skill"):
		if _press_t >= 0.0:
			_press_t += delta
			if _press_t >= NightRules.HOLD:
				_press_t = -1.0
				_begin_grenade_charge()
		elif _charging:
			_hold_grenade(delta)
	if Input.is_action_just_released("skill"):
		if _charging:
			_throw_grenade()
		elif _press_t >= 0.0:
			NightRules.stage.flip_torch()
		_press_t = -1.0

func _try_drop_through() -> void:
	if not is_on_floor():
		return
	if stairs.on != null:
		stairs.on = null
		position.y += 6.0
		velocity.y = maxf(velocity.y, 80.0)
		return
	# 직전 move_and_slide의 충돌 결과에서 발 밑이 one-way 플랫폼인지 검사
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var collider: Object = c.get_collider()
		if collider is Node and (collider as Node).is_in_group("platform"):
			add_collision_exception_with(collider)
			# process_always=true · paused 상태(LevelUp 등) 중에도 timer 진행되어
			# collision_exception이 dangling 안 되도록 (이전엔 paused 중 fire 안 돼 다음 씬으로 carry 위험).
			var plat: WeakRef = weakref(collider)   # 그사이에 방을 떠나면 발판이 먼저 사라진다
			get_tree().create_timer(DROP_THROUGH_DURATION, true).timeout.connect(
				func() -> void:
					if plat.get_ref() != null:
						remove_collision_exception_with(plat.get_ref() as Node)
			)
			position.y += 2.0
			velocity.y = max(velocity.y, 80.0)
			return

# 점프를 시도하고 실제로 발동했으면 true(버퍼 소비 판정용).
func _try_jump() -> bool:
	var max_jumps: int = 1
	if GameState.has_skill("double_jump"):
		max_jumps += 1
	# 글라이드 T2 · 공중 점프 1회 추가(최대 3단; 높은 곳·숨은 보상 도달). 재설계(2026-06-13):
	# T1은 활강만, 삼단점프는 T2로 분리(T1에 활강+삼단점프 둘 다라 글라이드 가치가 과했음).
	if GameState.get_skill_tier("glide") >= 2:
		max_jumps += 1
	# 지상 점프 · 바닥이거나, 가장자리에서 막 떨어진 직후(coyote, 아직 공중 점프 미사용).
	if is_on_floor() or (_coyote_t > 0.0 and jumps_used == 0):
		velocity.y = JUMP_VELOCITY
		jumps_used = 1
		_coyote_t = 0.0
		SfxPlayer.play("player_jump")
		GameState.profile_note_jump()
		return true
	elif jumps_used < max_jumps:
		# 공중 점프는 "설정"이라, 첫 점프로 더 빠르게 상승 중(t<~0.03s)에 누르면 속도가 *깎여* 높이를
		# 잃었다(피드백: "너무 빨리 누르면 못 올라감"). min으로 현재 상승보다 느려지지 않게 · 일찍 눌러도
		# 손해 없음(최대 높이·글라이드 게이트 calibration 불변). 정점 근처에서 누르면 종전대로 풀 부스트.
		velocity.y = min(velocity.y, JUMP_VELOCITY * 0.92)
		jumps_used += 1
		# 사용자: 더블점프 전용 사운드는 어색해서 일반 점프 사운드 재사용.
		SfxPlayer.play("player_jump")
		Fx.air_jump(get_parent(), global_position)
		GameState.profile_note_jump()
		return true
	return false

# 현재 티어가 반영된 실제 max 쿨다운 (HUD 게이지 표시용).
func get_attack_cd_max() -> float:
	return ATTACK_COOLDOWN * (SkillTreeData.RAPID if GameState.get_skill_tier("fire_boost") >= 1 else 1.0)

func get_dash_cd_max() -> float:
	return DASH_COOLDOWN * (0.8 if GameState.get_skill_tier("dash_boost") >= 1 else 1.0)

func get_skill_cd_max() -> float:
	var ex_tier: int = GameState.get_skill_tier("explosive")
	if ex_tier >= 2:
		return 3.0  # 너프: 2.5→3.0 (T2/T3도 남발 억제)
	return SKILL_COOLDOWN

# 겨눌 때 총이 도는 축(월드).
func aim_pivot() -> Vector2:
	return global_position + Vector2(AIM_PIVOT.x * float(facing), AIM_PIVOT.y)

# 겨눠 쏜 총알이 태어나는 자리(월드).
func aim_from(angle: float) -> Vector2:
	return aim_pivot() + Vector2(cos(angle) * float(facing), sin(angle)) * AIM_REACH

# 붙어 있는 적은 쏘지 않고 개머리로 친다. 총을 막 쏜 다음이어도 바로 나간다. 기다리게 하면 그사이에 적이 먼저 친다.
func _jab() -> bool:
	if jab_cd > 0.0 or dash_timer > 0.0 or not CloseHit.strike(self, NightSkills.bite() + 1 if NightRules.on else _harm()):
		return false
	jab_t = CloseHit.SWING
	jab_cd = CloseHit.AGAIN_DARK if NightRules.on else CloseHit.AGAIN
	felling = true
	attack_cd = get_attack_cd_max()
	fire_slow_t = _FIRE_SLOW_DURATION
	shots_fired += 1
	return true

func _try_attack() -> void:
	if NightRules.on and NightRules.stage.holds_fire():
		return
	if arm != null:
		arm.call("pull")
		return
	if attack_cd > 0.0:
		_jab()
		return
	if NightRules.on and NightRules.stage.strike():
		attack_cd = 0.0               # 거두는 동안(NightPounce.REST)만 쉰다. 나란히 선 경비 둘을 잇달아 제압할 수 있어야 한다
		if not NightRules.trial:      # 총을 쏘지 않아도 공격한 것이다. 시험판의 검사(tools/night_play.py)는 총을 쏜 것만 센다
			shots_fired += 1
		return
	if _jab():
		return
	attack_cd = get_attack_cd_max()
	shots_fired += 1   # 이스터에그(평화주의) 판정용 · 이 스테이지에서 발포했는가
	GameState.profile_note_shot(not is_on_floor(), _nearest_enemy_dist())
	fire_slow_t = _FIRE_SLOW_DURATION  # 사격 감속 창 갱신(티어 무관 · T2는 배율만 완화)
	SfxPlayer.play("bullet_fire")
	EnemySenses.make_noise(self, global_position, NightRules.HEAR_SHOT if NightRules.on else EnemySenses.HEAR_SHOT)
	LightsOut.flash()
	if NightRules.on:
		aim_tilt = NightRules.stage.aim.angle      # 총이 표적을 따라가던 중이었어도 쏘는 순간에는 표적에 닿아 있다
		NightRules.stage.on_shot()
	# multishot T1=3발, T2/T3=5발.
	var ms_tier: int = GameState.get_skill_tier("multishot")
	var shots: int = 1
	if ms_tier == 1:
		shots = 3
	elif ms_tier >= 2:
		shots = 5
	_volley += 1
	for i in shots:
		_spawn_bullet(i, shots)

# 한 번 누른 것으로 이어서 나가는 총알(NightSkills 의 연속 조준). 소리와 불빛과 반동은 쏠 때마다 난다.
func fire_again() -> void:
	attack_cd = ATTACK_COOLDOWN + 0.01
	fire_slow_t = _FIRE_SLOW_DURATION
	aim_tilt = NightRules.stage.aim.angle
	SfxPlayer.play("bullet_fire")
	LightsOut.flash()
	_spawn_bullet(0, 1)

# 총알 한 발의 피해. 속사, 관통, 사격 강화의 차례다. 피해 2는 보통 경비(체력 2)를 한 발에 쓰러뜨리므로 막 4부터 나오는 마지막 단계에
# 둔다(2026-12-29). 첫 카드에 두었을 때는 그 한 장으로 끝까지 모든 경비가 한 발이었다.
func _harm() -> int:
	return 2 if GameState.get_skill_tier("fire_boost") >= 3 else 1

func _spawn_bullet(idx: int, total: int) -> void:
	var b := Bullet.new()
	b.dir = facing
	var fb_tier: int = GameState.get_skill_tier("fire_boost")
	b.damage = _harm()
	b.pierce = fb_tier >= 2
	b.style_tier = fb_tier               # 총알 외형 분기용 (성장 가시화)
	# multishot T3 · 사거리 연장(총알 수명 +45%). 추적은 반려(2026-08-15 사용자) · 유도는
	# glide T3의 정체성이라 중복이었고, 오연사는 "부채꼴을 더 멀리"가 어울린다.
	if GameState.get_skill_tier("multishot") >= 3:
		b.lifetime_mult = maxf(b.lifetime_mult, 1.45)
	# glide T3 · *공중에 떠 있는 동안* 사격이 적을 강하게 유도 + 데미지(2026-08-15 사용자:
	# 활강 중 한정 → 공중 전체로 확장. 홀드 활강과 조건이 얽혀 발동 창이 너무 좁아지는 것 방지).
	# '관통'은 사격강화 T3 전담, 활강 T3는 '유도(homing)'가 정체성(중복 제거, 2026-06-15).
	# A안 곱 차단(2026-08-18 봇 실측 후 사용자 결정): 유도는 **중앙탄 1발에만**. 오연사 전 발
	# 유도(조준 비용 전면 면제)가 벤치에서 max=base의 절반 + 피탄 0을 만든 주범. 중앙 1발이면
	# "한 놈은 확실히"라는 정체성만 남고 오연사×유도 곱이 끊긴다. idx*2==total-1 = 부채꼴 각 0.
	var gl_tier: int = GameState.get_skill_tier("glide")
	# 피해 +1 과 24도까지 꺾이던 것을 걷어 냈다(2026-12-29 "너무 오버파워"). 겨눈 것이 조금 빗나갔을 때 바로잡아 주는 만큼만 휜다.
	if gl_tier >= 3 and not is_on_floor() and idx * 2 == total - 1:
		b.tracking = true
		b.tracking_blend = 0.09
		b.tracking_max_angle = 0.26  # 15도쯤
	# 부채꼴 · 가운데를 0으로 양 끝으로 10°씩 벌림.
	# T1(3발): -10°/0/+10°. T2(5발): -20/-10/0/+10/+20.
	if total > 1:
		var step: float = deg_to_rad(10.0)
		var center: float = float(total - 1) * 0.5
		b.angle = (float(idx) - center) * step
	b.volley = _volley if total > 1 else 0
	if NightRules.on:
		b.angle += NightRules.stage.aim.angle      # VEIL 이 겨눠 준 각
		b.through = 99
		b.swift = true
		b.speed_mult = NightRules.BOLT / Bullet.BASE_SPEED
		b.lifetime_mult *= Bullet.BASE_SPEED / NightRules.BOLT      # 빨라져도 닿는 거리는 그대로다
		b.pierce = b.pierce or NightSkills.has("pierce")
		b.damage = NightSkills.bite()
		if NightRules.stage.aim.target != null:
			b.tracking = false        # VEIL 이 이미 겨눠 두었다. 스스로 휘면 옆에 선 것을 맞힌다
	var muzzle_x: float = ATTACK_MUZZLE_X * float(facing)
	var muzzle_y: float = ATTACK_MUZZLE_Y
	b.global_position = global_position + Vector2(muzzle_x, muzzle_y)
	if NightRules.on and NightRules.stage.aim.target != null:
		b.global_position = aim_from(NightRules.stage.aim.angle)
	b.muzzle = Callable(visual, "muzzle_at")
	get_parent().add_child(b)

# 발사 시점 최근접 생존 적 거리(플레이 습관 프로필 · 교전 거리 표본). 적이 없으면 -1(표본 제외).
func _nearest_enemy_dist() -> float:
	var best: float = -1.0
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and e is Node2D and not bool((e as Node2D).get("dead")):
			var d: float = ((e as Node2D).global_position - global_position).length()
			if best < 0.0 or d < best:
				best = d
	return best

func _try_dash() -> void:
	if not GameState.has_skill("dash"):
		return
	if dash_cd > 0.0:
		return
	SfxPlayer.play("player_dash")
	Fx.dash_kick(get_parent(), global_position, facing, is_on_floor())
	GameState.profile_note_dash()
	# dash_boost: T1=쿨다운 -20%, T2=거리 +30%(_handle_input의 dash_timer 분기에서 적용),
	#            T3=대시 후 무적 추가.
	# 무적 창 축소(2026-08-21 사용자 확정, hp_survival_economy §4-B): 종전 = 대시 전 구간(0.18)
	# +T3 0.3 → 무적 가동률이 T3 기준 86%(0.48/0.56)라 회피가 만능이었다. 대시의 앞부분만
	# 무적(0.12 · 후반은 취약) + T3 추가 0.15 → 가동률 ~48%. 이동 거리·속도·쿨다운은 불변.
	var db_tier: int = GameState.get_skill_tier("dash_boost")
	var cd_mult: float = 0.8 if db_tier >= 1 else 1.0
	dash_timer = DASH_DURATION
	dash_cd = DASH_COOLDOWN * cd_mult
	var iframe: float = 0.12
	if db_tier >= 3:
		iframe += 0.15
	# 맞은 뒤의 무적이 더 길게 남아 있으면 공격을 막는 것은 대시가 아니다.
	if invuln <= iframe:
		_dash_guard_t = iframe
	invuln = max(invuln, iframe)

# 수류탄 차징 시작 · 충전이 있어야 시작(없으면 무시).
func _begin_grenade_charge() -> void:
	_refresh_skill_charges()  # 티어 변경(레벨업 직후) 반영
	if skill_charges <= 0:
		return
	_charging = true
	aim_dropped = false
	_grenade_charge = 0.0
	_grenade_t = 0.0
	_ensure_aim_preview()
	_update_aim_preview()

# 누르고 있는 동안 떨어질 자리가 끝까지 멀어졌다가 다시 가까워지기를 되풀이한다.
func _hold_grenade(delta: float) -> void:
	_grenade_t += delta
	_grenade_charge = grenade_charge_at(_grenade_t)
	_update_aim_preview()
	if _grenade_sign == null:
		_grenade_sign = RecordKey.of("취소")
		_grenade_sign.z_index = 8
		_grenade_sign.pressed.connect(func() -> void:
			down_taken = Engine.get_physics_frames() + 2      # 취소한 글쇠가 이어서 발판을 내려가게 하지 않는다
			_cancel_grenade_charge())
		add_child(_grenade_sign)
	_grenade_sign.offer(_grenade_t >= GRENADE_SIGN)
	_grenade_sign.position = Vector2(-GRENADE_SIGN_AT.x - _grenade_sign.size.x if facing > 0 else GRENADE_SIGN_AT.x, GRENADE_SIGN_AT.y)

static func grenade_charge_at(t: float) -> float:
	var u: float = fposmod(t, (GRENADE_CHARGE_TIME + GRENADE_STAY) * 2.0)
	if u <= GRENADE_CHARGE_TIME + GRENADE_STAY:
		return minf(u / GRENADE_CHARGE_TIME, 1.0)
	return maxf(0.0, 1.0 - (u - GRENADE_CHARGE_TIME - GRENADE_STAY) / GRENADE_CHARGE_TIME)

# 차징 취소(전투 차단 등) · 충전 소모/투척 없이 미리보기만 정리.
func _cancel_grenade_charge() -> void:
	aim_dropped = true
	_charging = false
	_hide_grenade_sign()
	_press_t = -1.0
	_grenade_charge = 0.0
	_clear_aim_preview()

# 투척 · 충전 1 소모, 쿨다운 시작, 차징한 사거리로 Grenade 생성.
func _throw_grenade() -> void:
	_charging = false
	_hide_grenade_sign()
	_clear_aim_preview()
	if skill_charges <= 0:
		return
	skill_charges -= 1
	if skill_cd <= 0.0:
		skill_cd = get_skill_cd_max()
	SfxPlayer.play("skill_active_use")
	GameState.profile_note_grenade()
	_lob_v = _grenade_launch_velocity()
	_lob_t = AgentRig.LET_GO

# 팔이 넘어와 손에서 떠나는 때
func _let_go() -> void:
	var g := Grenade.new()
	g.velocity = _lob_v
	g.radius = EXPLOSION_RADIUS * (1.3 if GameState.get_skill_tier("explosive") >= 2 else 1.0)
	g.damage = EXPLOSION_DAMAGE
	g.max_hits = MAX_EXPLOSION_HITS
	get_parent().add_child(g)
	g.global_position = global_position + Vector2(signf(_lob_v.x) * AgentRig.LET_GO_AT.x, AgentRig.LET_GO_AT.y)      # 팔이 넘어오는 사이에 돌아서도 겨눈 쪽으로 나간다
	g.reset_physics_interpolation()
	if visual.has_method("ball_at"):
		g.leave(Callable(visual, "ball_at"))
	g._physics_process(get_physics_process_delta_time())      # 손을 떠난 자리에 한 박자 멈춰 있지 않게 바로 움직인다

func _hide_grenade_sign() -> void:
	if _grenade_sign != null:
		_grenade_sign.offer(false)

func _grenade_origin() -> Vector2:
	return global_position + Vector2(float(facing) * AgentRig.LET_GO_AT.x, AgentRig.LET_GO_AT.y)

func _grenade_launch_velocity() -> Vector2:
	# 날아가는 거리는 빠르기의 제곱을 따른다. 빠르기를 고르게 올리면 떨어질 자리가 뒤로 갈수록 빨리 달아나 지나치기 쉬워서, 거리가 고르게 늘도록 제곱근을 쓴다.
	var speed: float = sqrt(lerpf(GRENADE_MIN_SPEED * GRENADE_MIN_SPEED, GRENADE_MAX_SPEED * GRENADE_MAX_SPEED, _grenade_charge))
	return Vector2(cos(GRENADE_LAUNCH_ANGLE) * float(facing), -sin(GRENADE_LAUNCH_ANGLE)) * speed

func _grenade_blast_radius() -> float:
	return EXPLOSION_RADIUS * (1.3 if GameState.get_skill_tier("explosive") >= 2 else 1.0)

# 조준 궤도 미리보기 · 월드 원점(0,0)에 붙은 Node2D가 _draw_aim을 호출.
class _AimPreview extends Node2D:
	var player: Player = null
	func _draw() -> void:
		if player != null and is_instance_valid(player):
			player._draw_aim(self)

func _ensure_aim_preview() -> void:
	if _aim_preview != null and is_instance_valid(_aim_preview):
		return
	var ap := _AimPreview.new()
	ap.player = self
	ap.z_index = 5
	get_parent().add_child(ap)
	ap.position = Vector2.ZERO  # 월드 좌표로 그리기(원점)
	ap.reset_physics_interpolation()
	_aim_preview = ap

func _clear_aim_preview() -> void:
	if _aim_preview != null and is_instance_valid(_aim_preview):
		_aim_preview.queue_free()
	_aim_preview = null

func _update_aim_preview() -> void:
	if _aim_preview != null and is_instance_valid(_aim_preview):
		_aim_preview.queue_redraw()

# 포물선 궤도를 시뮬레이션해 점선 + 착탄점 + 폭발반경을 그린다. Grenade와 같은 중력이라 실제 비행과 일치.
func _draw_aim(node: Node2D) -> void:
	var origin: Vector2 = _grenade_origin()
	var v: Vector2 = _grenade_launch_velocity()
	var space := get_world_2d().direct_space_state
	var t: float = 0.0
	var step: float = 0.045
	var prev: Vector2 = origin
	var landing: Vector2 = origin
	var dots: Array = []
	for i in 48:
		t += step
		var p: Vector2 = origin + v * t + Vector2(0.0, 0.5 * GRAVITY * t * t)
		var q := PhysicsRayQueryParameters2D.create(prev, p, 1 | 4)  # 벽·발판·엄폐물(1)+적(4)에 막히면 착탄
		q.exclude = [get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty():
			landing = hit["position"]
			break
		dots.append(p)
		landing = p
		prev = p
	# 궤도 점선. 요원이 하는 일이므로 탄과 같은 노랑이다. 주황은 적의 유탄이 떨어질 자리(LandingMark)의 색이라 쓰지 않는다
	for i in dots.size():
		if i % 2 == 0:
			node.draw_circle(dots[i], 3.0, Color(Fx.PLAYER_SHOT, 0.60))
	# 착탄점 + 폭발 반경 미리보기(어느 적이 걸리는지)
	var r: float = _grenade_blast_radius()
	node.draw_arc(landing, r, 0.0, TAU, 72, Color(Fx.PLAYER_SHOT, 0.50), 3.25, true)
	node.draw_circle(landing, 6.0, Color(Fx.PLAYER_SHOT, 0.75))
	node.draw_circle(landing, 2.6, Color(1.0, 0.98, 0.90))

# T3에서 max 2 charges. 매 _ready/_try_skill 진입 시 호출해 티어 갱신을 반영.
func _refresh_skill_charges() -> void:
	var ex_tier: int = GameState.get_skill_tier("explosive")
	var new_max: int = 2 if ex_tier >= 3 else 1
	if new_max != skill_max_charges:
		skill_max_charges = new_max
		skill_charges = clampi(skill_charges, 0, skill_max_charges)
		# T3로 막 진입했으면 충전 1개 추가 보장(이전엔 1/1 상태)
		if new_max == 2 and skill_charges < new_max and skill_cd <= 0.0:
			skill_charges = new_max

# 스킬 티어 변경(레벨업) 시 · 충전 수와 캐릭터 부착물 외형을 함께 갱신.
func _on_skills_changed() -> void:
	_refresh_skill_charges()
	if torso != null:
		CharacterArt.attach_player_skill_parts(torso, GameState.skills)
		_play_skill_acquire_flash()

# 스킬 획득과 티어업 순간을 눈에 띄게 한다. 발밑에서 번져 몸을 감싸고 오르는 빛 + 본체 섬광.
# 레벨업은 일시정지 중 skills_changed가 오는데, 이펙트 층도 함께 멈춰 있다가 오버레이가
# 닫히고 게임이 재개되는 순간 재생된다(부착물 변화에 시선을 끈다).
func _play_skill_acquire_flash() -> void:
	Fx.level_up(get_parent(), self)
	# 본체 섬광 · torso.modulate는 다른 곳에서 안 건드려 충돌 없음(피격은 visual.modulate).
	if torso != null:
		var ft := torso.create_tween()
		ft.tween_property(torso, "modulate", Color(1.6, 1.6, 1.8), 0.08)
		ft.tween_property(torso, "modulate", Color(1, 1, 1), 0.34)

func _apply_gravity(delta: float) -> void:
	gliding = false
	if is_on_floor():
		return
	velocity.y = min(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	# 공중 활강 · 낙하 중 *점프 키를 누르고 있는 동안*만 천천히 떨어진다(홀드 방식,
	# 2026-08-15 사용자: 자동+아래키 래치 방식 반려 → 홀드로 복귀). 놓으면 즉시 원래 속도.
	# T3=공중 유도 · 효과는 _spawn_bullet. 공중 제압 라인(상성: 저격수·드론).
	var glide_tier: int = GameState.get_skill_tier("glide")
	if glide_tier >= 1 and velocity.y > 0.0 and Input.is_action_pressed("jump"):
		var fall_speed: float = GLIDE_FALL_SPEED
		# 좌우 이동 입력 시 낙하 속도 ↑ (활공 거리·속도 제어).
		if Input.get_axis("move_left", "move_right") != 0.0:
			fall_speed = GLIDE_FALL_SPEED * 1.6
		velocity.y = min(velocity.y, fall_speed)
		gliding = true
		# 활강 결. 몸 양옆으로 바람 줄기가 위로 스친다.
		_glide_wisp_t -= delta
		if _glide_wisp_t <= 0.0:
			_glide_wisp_t = 0.09
			Fx.glide_wisp(get_parent(), global_position + Vector2(0.0, -30.0), velocity)

# attack 은 적이나 보스가 낸 공격이다. 가시, 포탑, 증기처럼 때맞춰 도는 장치는 false 로 두어
# 같은 자리에서 대시만 되풀이해 조각을 모을 수 없게 한다.
# by 는 무엇에 맞았는지를 적는 이름이다. 쓰러진 화면이 마지막 것을 보여 준다(Death).
func take_hit(amount: int, attack: bool = false, by: String = "") -> void:
	# 0뎀 타격은 피격이 아니다 · 보스 자폭 반경(700px) 밖처럼 거리 감쇠로 0뎀이 된 경우,
	# barrier 소모·hit 카운트가 일어나면 안 됨(사용자 보고: 노란 원 밖인데 방어막이 벗겨짐).
	if amount <= 0:
		return
	if GameState.debug_invincible and GameState.playground_active:
		return   # 디버그 무적 · 연습장에서만 적용(일반 모드엔 영향 없음). 데미지·피격카운트·barrier 스킵
	if clear_protect or hiding:
		return   # 클리어 연출 중이거나 대피 칸 속: 피해·피격카운트·barrier 전부 스킵(위 var 주석)
	if invuln > 0.0:
		if attack and _dash_guard_t > 0.0:
			_near_dodge()
		return
	# 실력 추적 · invuln을 통과한 실제 타격마다 1회 카운트(barrier 흡수·스토리 무피해 포함).
	# i-frame 동안의 연타는 1회로 묶여 "맞은 횟수"로 읽힘. VEIL 적응형 추천이 사용.
	GameState.register_hit()
	# barrier 충전 완료 상태면 1회 무효화 + 충전 리셋. T3는 후속 무적.
	if GameState.has_skill("barrier") and barrier_ready:
		barrier_ready = false
		barrier_charge_t = 0.0
		if barrier_indicator != null:
			barrier_indicator.modulate.a = 0.0
		_show_shield_flash()
		if GameState.get_skill_tier("barrier") >= 3:
			invuln = max(invuln, BARRIER_INVULN_T3)
		emit_signal("damaged")  # 화면 플래시·shake 트리거 (시각 피드백 유지)
		return
	GameState.hurt_by = by
	GameState.core_lost = false
	GameState.damage_player(amount)
	# 피격 스파크(그래픽 패키지 1차) · 붉은 계열로 적 타격과 구분.
	Fx.hit_sparks(get_parent(), global_position + Vector2(0, -24.0), 0, Fx.PLAYER_HURT)
	SfxPlayer.play("player_hurt")
	# hp T2 = 피격 후 1s 무적 (기본 0.8보다 길게).
	# hp T3 = 추가로 짧은 슬로모션 (Engine.time_scale 감속).
	var hp_tier: int = GameState.get_skill_tier("hp")
	# max() · 신호 핸들러(예: 도전방 _challenge_fail)가 더 긴 invuln을 set한 케이스 보존.
	# 이전 코드는 직접 대입이라 핸들러가 emit 안에서 set한 5.0이 보존됐지만, 순서가 바뀌어도 안전하게.
	invuln = max(invuln, 1.0 if hp_tier >= 2 else INVULN_AFTER_HIT)
	if hp_tier >= 3:
		_trigger_hit_slowmo()
	emit_signal("damaged")
	# 비상 부활 · T1: HP 1로 부활, T2: HP 2로 부활. T3: 라인 유지 + 30s 후 재무장.
	# T1/T2는 발동 시 라인 erase(1회용), T3는 shield_spent로 비무장 두었다가 recharge로 재무장.
	var sh_tier: int = GameState.get_skill_tier("shield")
	# 어두운 방에서는 쓰러져도 그 만남의 처음에 다시 서므로(StageNight.fall) 부활을 쓰지 않고 남겨 둔다.
	if GameState.is_dead() and sh_tier >= 1 and not shield_spent and not NightRules.on:
		GameState.player_hp = 2 if sh_tier >= 2 else 1
		_show_shield_flash()
		emit_signal("revived")
		if sh_tier >= 3:
			# T3 재충전 · 라인을 소비하지 않고 비무장으로 두었다가 SHIELD_RECHARGE_TIME 후 재무장.
			shield_spent = true
			shield_recharge_t = SHIELD_RECHARGE_TIME
		else:
			GameState.skills.erase("shield")
		return
	if GameState.is_dead():
		SfxPlayer.play("player_death")
		emit_signal("died")

# 대시로 공격을 흘려보냈다. 지나온 자리에 잔상과 고리가 남고, 잠깐 느려지며 회복 조각을 하나 얻는다.
func _near_dodge() -> void:
	if _near_dodge_cd > 0.0:
		return
	_near_dodge_cd = NEAR_DODGE_CD
	_slow_down(NEAR_DODGE_RATE, NEAR_DODGE_SLOW)
	SfxPlayer.play("near_dodge")
	Fx.shockwave(get_parent(), global_position + CHEST, 78.0, Fx.DASH_SKY)
	var rig := visual as AgentRig
	if rig != null:
		rig.leave_ghost(get_parent(), Color(Fx.DASH_SKY.r, Fx.DASH_SKY.g, Fx.DASH_SKY.b, 0.85), 0.30)
	GameState.gain_heal_shard()
	HealShardPips.pop_over(self)

# hp T3 · 피격 시 짧은 슬로모. Engine.time_scale 0.4로 감속, 0.35s 후 1.0 복원.
func _trigger_hit_slowmo() -> void:
	_slow_down(_HIT_SLOWMO_SCALE, _HIT_SLOWMO_DURATION)

# 실시간 타이머(ignore_time_scale=true)라 느려진 동안에도 정확히 secs 뒤에 풀린다.
# 이미 느려져 있으면 무시 (중첩 방지).
func _slow_down(rate: float, secs: float) -> void:
	if slowmo_active:
		return
	slowmo_active = true
	Engine.time_scale = rate
	_slowmo_timer = get_tree().create_timer(secs, true, false, true)
	_slowmo_timer.timeout.connect(_end_hit_slowmo)

func _end_hit_slowmo() -> void:
	slowmo_active = false
	Engine.time_scale = 1.0

# 다른 연출(사망 한 박자, 라이벌을 쓰러뜨린 박자, 체력을 잠그는 박자)이 time_scale을 넘겨받는다. 피격 슬로모의 0.35s 복원
# 타이머가 도중에 1.0으로 되돌리지 않게 끊는다. time_scale 자체는 건드리지 않는다(넘겨받은 쪽이 관리).
var _slowmo_timer: SceneTreeTimer = null
func cancel_hit_slowmo() -> void:
	if _slowmo_timer != null and _slowmo_timer.timeout.is_connected(_end_hit_slowmo):
		_slowmo_timer.timeout.disconnect(_end_hit_slowmo)
	_slowmo_timer = null
	slowmo_active = false

func _exit_tree() -> void:
	# scene 전환 도중 슬로모가 활성된 채 player가 free되면 다음 씬도 0.4 배속이 됨.
	# 안전판 · player가 트리에서 빠질 때 무조건 1.0 복원.
	if slowmo_active or not is_equal_approx(Engine.time_scale, 1.0):
		Engine.time_scale = 1.0
		slowmo_active = false
	# 차징 중 사망/씬 이탈 시 조준 미리보기(부모=Stage 소속)가 남지 않게 정리.
	_clear_aim_preview()

func _show_shield_flash() -> void:
	# 방어막 발동 · 강한 흰 플래시 + 확장하는 후광 (한 번에 인지되도록 강화).
	_flash_k = 1.0
	# 몸을 감싼 막이 부풀어 터지고, 뒤이어 고리가 한 겹 더 번진다.
	var pop := FxSprite.new()
	pop.kind = FxRecipes.K_BUBBLE
	pop.half = Vector2(27.0, 36.0)
	pop.grow = 2.2
	pop.life = 0.26
	pop.fade = true
	pop.tint = Color(0.74, 0.92, 1.0, 1.8)
	pop.position = Vector2(0, -28)
	pop.z_index = 5
	add_child(pop)
	pop.play_once()
	Fx.shockwave(get_parent(), global_position + Vector2(0.0, -28.0), 96.0, Color(0.72, 0.92, 1.0))

# 겉모습에 넘기는 값. 자세는 AgentRig 가 스스로 잡는다.
func _update_visual() -> void:
	if visual == null:
		return
	# 문 안이나 칸 속으로 물러난 몸은 방의 원근대로 작아지고 눈 쪽으로 당겨진다. 칸 속은 그늘이라 어두워진다.
	var back: float = Depth.pull(inward)
	var beside := Vector2(_bay_dx * smoothstep(0.0, 1.0, _bay_k) + (flung.aside(global_position.x) if flung != null else 0.0), 0.0)
	visual.scale = Vector2(-1.0 if facing < 0 else 1.0, 1.0) * (1.0 - back)
	visual.position = beside + (Depth.eye(self) - global_position - beside) * back
	(visual as AgentRig).show_through(slot)
	(visual as AgentRig).aside = inward if flung != null else 0.0          # 튕겨 나는 몸의 그림자는 그 깊이의 바닥에 진다(GroundShadow)
	barrier_indicator.position = visual.position + Vector2(0.0, -28.0) * (1.0 - back)
	var seen: float = clampf(minf(global_position.x + visual.position.x - slot.x, slot.y - global_position.x - visual.position.x) / 18.0, 0.0, 1.0)
	if leaving != null:
		(visual as AgentRig).climb = leaving.risen
		barrier_indicator.visible = false                              # 문설주 앞에 막만 남는다
		seen *= clampf(1.0 - leaving.risen / 12.0, 0.0, 1.0)           # 층계에는 넓은 그림자가 깔릴 바닥이 없다
	if shade != null:
		shade.sunk = global_position + visual.position if back > 0.0 and flung == null else Vector2.INF
		shade.seen = seen
	var tone: Color = _skin_tint * lit_by * (1.0 - 0.38 * _bay_k)
	# 1 을 넘는 값은 셰이더가 흰 섬광으로 바꿔 그린다.
	tone = tone.lerp(Color(1.9, 1.9, 2.0), _flash_k * _flash_k)
	# 맞은 뒤의 무적만 깜박인다. 대시의 무적은 몸이 번지는 것으로 보인다.
	tone.a = 0.4 if invuln > 0.0 and _dash_guard_t <= 0.0 and int(invuln * 20.0) % 2 == 0 else 1.0
	visual.modulate = tone
