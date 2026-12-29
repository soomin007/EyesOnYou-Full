class_name CallerBehavior
extends EnemyBehavior

# 호출병. 요원이 다가오면 물러나고, 주기마다 안테나를 세워 증원을 부른다. 안테나를 세운 동안 끊으면 그 호출은 무산된다.
# 몇 번째 호출인지는 Enemy.caller_calls 에 있다. StageWaves 가 그 이름으로 읽고 올린다.
# 원래 Enemy.gd 의 _tick_caller, 2026-12-22 분리.

# Caller(호출병) · 직접 공격이 없는 증원 통신병(2026-08-20 사용자 제안 "호출기"). 살려두면
# 주기적으로 안테나를 세워 증원을 부른다. 실제 스폰은 Stage.request_caller_summon 경유 ·
# 텔레그래프 후 타이머 스폰(물리 콜백 동기 스폰 금지 규약과 동형). 플레이어가 다가오면 반대로
# 물러나 추격을 강제하고, 접촉 데미지가 없다(무공격 정체성). 불려 온 증원은 처치 보상이 없다
# (무한 파밍 차단 · 경보 진압 경비 무보상과 동형).
const FLEE_SPEED: float = 95.0
const FLEE_RANGE: float = 400.0    # 이 안으로 접근하면 반대쪽으로 물러남
const AGGRO_RANGE: float = 760.0   # 플레이어가 이 안에 있어야 호출 사이클 진행(화면 밖 무한 소환 방지)
const SUMMON_INTERVAL: float = 6.5
const FIRST_DELAY: float = 2.2     # 첫 호출까지 여유 · "우선 표적" 판단 시간
const CHARGE_TIME: float = 1.1     # 호출 예고(안테나 신호 링) · 이 동안 끊으면 이번 호출 무산
const LIVE_CAP: int = 4            # 이 호출병이 부른 생존 증원 상한

# 호출병 상태 · charging 중엔 정지(취약 창), 사이클은 플레이어 인지 범위 안에서만 흐른다.
var cycle_t: float = FIRST_DELAY
var charging: bool = false
var charge_t: float = 0.0
var _summons: Array = []           # 살아 있는 증원 참조(상한 판정용)
var _beacon: CallerBeacon = null
var _voice: int = 0                # 부르는 소리의 번호

func _init() -> void:
	id = "caller"
	base_hp = 3
	easy_hp = Vector2i(2, 0)

func build_visual() -> Node2D:
	return CharacterArt.build_caller(e)

func setup() -> void:
	_beacon = CallerBeacon.new()
	_beacon.z_index = 3
	e.add_child(_beacon)

func is_telegraphing() -> bool:
	return charging   # 호출 예고 중 = "지금 끊어야 하는" 순간

# 호출병은 무공격 정체성이라 접촉도 없음.
func can_touch() -> bool:
	return false

func tick(delta: float) -> void:
	e.apply_gravity(delta)
	e.velocity.x = 0.0
	var p := e.find_player()
	if p != null:
		if not charging:
			_back_away(p)
		# 시선은 항상 플레이어 쪽(물러나며 돌아봄).
		e.flip_visual(p.global_position.x < e.global_position.x)
		# 호출 사이클 · 플레이어가 인지 범위 안에 있을 때만 진행.
		if not e.harmless and absf(p.global_position.x - e.global_position.x) <= AGGRO_RANGE:
			_tick_cycle(delta)
	_beacon.charge_frac = (1.0 - charge_t / CHARGE_TIME) if charging else -1.0
	e.move_and_slide()

# 이동 · 가까워지면 반대쪽으로 물러난다(무기 없는 통신병). 가장자리/벽에선 멈춰 선다.
# 예고 중엔 정지(취약 창 · 끊을 기회).
func _back_away(p: Node2D) -> void:
	var dx: float = p.global_position.x - e.global_position.x
	if absf(dx) >= FLEE_RANGE:
		return
	var flee_dir: int = -1 if dx > 0.0 else 1
	if not e.is_on_wall() and (not e.is_on_floor() or e.has_ground_ahead(flee_dir)):
		e.dir = flee_dir
		e.velocity.x = float(flee_dir) * FLEE_SPEED

func _tick_cycle(delta: float) -> void:
	if charging:
		charge_t -= delta
		if charge_t <= 0.0:
			charging = false
			cycle_t = SUMMON_INTERVAL
			_request_summon()
	else:
		cycle_t -= delta
		if cycle_t <= 0.0 and _live_summons() < LIVE_CAP:
			charging = true
			charge_t = CHARGE_TIME
			_voice = SfxPlayer.play_at("enemy_sniper_charge", e.global_position, 0.0, 1.0, "enemy_call")

# 부르는 도중에 쓰러지면 무전도 거기서 끊긴다. 이어지면 증원이 오는 줄 안다.
func on_exit_tree() -> void:
	if charging:
		SfxPlayer.hush(_voice)

func _request_summon() -> void:
	var sn := e.get_tree().get_first_node_in_group("stage")
	if sn != null and sn.has_method("request_caller_summon"):
		sn.call("request_caller_summon", e)

# StageWaves._caller_do_spawn이 스폰 직후 호출 · 상한 판정 대상 등록.
func register_summon(s: Node) -> void:
	_summons.append(s)

# 살아 있는 증원 수 · 죽었거나 해제된 참조는 여기서 정리(is_instance_valid가 항상 맨 앞).
func _live_summons() -> int:
	var pruned: Array = []
	for s in _summons:
		if is_instance_valid(s) and not bool(s.get("dead")):
			pruned.append(s)
	_summons = pruned
	return pruned.size()
