class_name BossSentinel
extends CharacterBody2D

# 막 3의 보스 SENTINEL. 싸움의 뜻과 잰 값은 docs/design/sentinel_rework.md 의 맨 위 절에 있다.
#
# 보스는 요원을 따라온다. 요원은 배전함을 쏘아 VEIL 에게 증기를 넘기고, 보스가 그 구멍 위를 지나가게 데려온다(SentinelSteam).
# 증기에 맞으면 바닥까지 떨어져 체력의 4분의 1이 한꺼번에 빠지고, 3초 동안 누워 총알을 그대로 맞는다. 그 구멍은 몸에 눌려 못 쓰게 된다.
#   페이즈 1   따라오며 폭탄을 떨어뜨린다
#   페이즈 2   붉은 선으로 두 번 돌진한다. 돌진은 방의 끝에서 끝까지 가므로 구멍 위를 꼭 지나간다
#   페이즈 3   붉은 자국을 찍고 달려든다. 천장에서는 돌이 떨어진다
#   끝        체력이 바닥나면 붉은 띠를 깔고 터진다. 한 번뿐이다
# 페이즈는 떨어진 횟수와 체력 가운데 앞선 쪽을 따라 하나씩 넘어간다. 그래서 총으로만 싸워도 끝까지 간다.
# 총알을 막는 때는 터지기 전 몇 초뿐이다. 페이즈가 바뀌느라 멈춘 동안에도 맞는다. 싸움의 길이를 무적이나 체력으로 늘리지 않는다.
# 다만 스킬을 잔뜩 익힌 총은 누운 보스를 3초 만에 끝낼 수 있어서, 누운 채로 눈금까지 깎인 보스는 일찍 일어난다(wake_hp). 그동안에도 총알은 다 맞는다.

signal killed(at_position: Vector2)
signal phase_changed(new_phase: int)
signal scalded                           # 증기에 맞았다
signal fell(pos: Vector2)                # 떨어진 몸이 바닥에 닿았다. 체력은 이때 깎인다
signal rose                              # 일어나 다시 떠올랐다
signal sweep_telegraphed
signal sweep_pass_started(idx: int, y: float)
signal sweep_pass_ended(idx: int)
signal bomb_pair_dropped
signal fire_patch_ignited(pos: Vector2)
signal lunge_marker(pos: Vector2)
signal lunge_slam(pos: Vector2)
signal self_destruct_started
signal detonated(pos: Vector2)

# ─── 체력 ───
const HP_MAX: int = 34                   # 총알 한 발이 1을 깎는다. 여러 갈래로 쏘아도 한 발만 박히게 바꾸면서(2026-12-29) 싸움이 길어지지 않게 50에서 줄였다
const USUAL_POWER: float = 1.45          # 막 3까지 고를 수 있는 보통의 카드가 내는 화력(GameState.offense_factor). 이보다 센 요원에게만 체력을 더한다
const HP_MAX_STORY: int = 8              # 스토리 모드. 페이즈가 없다
const HP_PHASE2_RATIO: float = 0.70      # 체력으로 페이즈가 넘어가는 자리. 막대의 눈금과 같다
const HP_PHASE3_RATIO: float = 0.35
const END_RATIO: float = 0.10            # 이만큼 남으면 총알로는 더 줄지 않고 터질 준비를 한다
const LAST_STRETCH: float = 0.26         # 두 번 떨어진 보스는 이만큼 남으면 일찍 일어난다. 마지막 페이즈를 총으로 끝낼 몫이다
const END_STORY: int = 2
const FALL_BITE: float = 0.25            # 증기에 맞아 떨어질 때 빠지는 몫
const FALL_BITE_STORY: float = 0.50
const PAUSE: float = 1.2                 # 페이즈가 바뀔 때 울부짖으며 멈춰 있는 시간. 총알은 그대로 맞는다

# ─── 떨어지고 눕고 일어나기 ───
const LIE_T: float = 3.0
const WAKE_T: float = 0.45               # 누운 채로 눈금까지 깎인 보스가 일어나기까지(wake_hp)
const FALL_JERK: float = 0.16            # 김이 몸을 한 번 떠받치는 시간
const FALL_HOP: float = 300.0
const FALL_ACCEL: float = 4600.0
const FALL_MAX: float = 2000.0
const FALL_PULL: float = 9.0             # 떨어지는 동안 구멍의 가운데로 끌리는 정도
const FALL_DRAG: float = 420.0           # 그 빠르기의 위쪽 끝. 망치만 닿았을 때도 몸이 순간 이동하듯 끌리지 않는다
const LIE_Y: float = 42.0                # 누웠을 때 바닥에서 몸 가운데까지. 바닥에 선 요원의 총구(31 위)가 몸통 상자에 든다
const RISE_T: float = 0.5                # 몸을 일으켜 떠오르는 시간. 아직 아프지 않다
const RISE_V: float = 420.0
const SHOVE_V: float = 330.0             # 떨어지는 몸에 닿은 요원이 옆으로 밀리는 빠르기

# ─── 자폭 ───
# 바닥에서 띠 위까지 두 번 뛰기를 세 번 하면 3.1초가 걸리고 알아채는 데 0.6초가 든다(봇으로 잼). 거기에 0.5초를 더했다.
const SELF_DESTRUCT_TIME: float = 4.2
const SELF_DESTRUCT_CHASE_SPEED: float = 140.0
const SELF_DESTRUCT_FALL_ACCEL: float = 600.0
const SD_BAND_Y: float = 900.0           # 발이 이 높이 밑이면 맞는다. 붉은 띠의 윗줄과 같다
const SD_BAND_DAMAGE: int = 3
const SD_BAND_X_MAX: float = 2200.0
const SPARK_INTERVAL: float = 0.12

const TOUCH_DAMAGE: int = 1
const TOUCH_COOLDOWN: float = 1.0
const NUDGE: float = 266.0              # 달려들지 않을 때 닿은 요원이 옆으로 밀려나는 빠르기. 다치지는 않는다(최종 보스의 몸과 같은 규칙이다)
const NUDGE_TIME: float = 0.16
const NUDGE_LEDGE: float = 46.0         # 밀려날 쪽으로 이만큼 앞에 발판이 없으면 밀지 않는다
const NUDGE_REST: float = 0.3           # 이만큼 떨어져 있어야 다시 민다
const TOUCH_BODY: Vector2 = Vector2(80.0, 58.0)     # 요원을 다치게 하는 몸통의 상자. 그려진 몸통보다 조금 작다
const BODY_HALF: float = 47.0           # 그려진 몸통의 반 너비
const HERO_BOX: Vector2 = Vector2(28.0, 56.0)       # 요원의 몸. 발이 원점이다

# ─── 따라오기 ───
const SPEED: Array[float] = [77.0, 165.0, 220.0]
const HURRY_FROM: float = 400.0          # 요원이 이보다 멀면 그만큼 서두른다. 방 끝에서 끝까지 돌진한 다음에도 다음 돌진 전에 요원에게 닿아야, 구멍 곁에서 기다린 보람이 있다
const HURRY_MAX: float = 2.0
const HOVER_RANGE_X: Vector2 = Vector2(200.0, 2000.0)
const HOVER_TOP: Array[float] = [500.0, 400.0, 400.0]      # 가장 높이 뜨는 자리. 페이즈 1의 500 은 꼭대기 발판에서 가로로 쏜 총알이 몸통에 드는 높이다
const HOVER_LOW: float = 860.0           # 가장 낮게 뜨는 자리. 바닥에 선 요원을 따라올 때이고, 이때 구멍과 보스가 한 화면에 든다
const TRACK_OFFSET_Y: float = 340.0
const TRACK_DEAD_ZONE: float = 60.0      # 이만큼 다가오면 멈춘다
const TRACK_BACKOFF_ZONE: float = 40.0   # 요원이 바로 밑으로 들어오면 물러난다
const GROUND_Y_LAB: float = 1220.0

# ─── 폭탄 ───
const BOMB_INTERVAL: Array[float] = [2.4, 2.0, 1.6]
const BOMB_TELEGRAPH: float = 0.5
const BOMB_SPAWN_DY: float = -40.0
const BOMB_PAIR_GAP: float = 0.45        # 둘째 폭탄까지
const BOMB_PAIR_DX: float = 90.0         # 둘째 폭탄은 요원 쪽으로 이만큼 옆에 떨어진다

# ─── 붉은 선 돌진(페이즈 2) ───
const SWEEP_INTERVAL: float = 7.0
const SWEEP_TELEGRAPH: float = 0.8
const SWEEP_SPEED: float = 640.0
const SWEEP_Y_MIN: float = 400.0
const SWEEP_Y_MAX: float = 1140.0        # 바닥에 선 요원의 몸통 높이. 이보다 낮으면 뛰어넘을 틈이 없다
const SWEEP_TURN: float = 0.5
const SWEEP_LINE_FADE: float = 0.3
const TURN_MISSILES: int = 2
const TURN_MISSILE_GAP: float = 0.45
const MISSILE_SPEED: float = 380.0
# 첫 돌진이 지나간 자리에 남는 불길. 제자리에서 한 번 뛰는 것만으로 돌진을 다 넘기지는 못하게 한다
const TRAIL_HALF_H: float = 45.0
const TRAIL_LIFE: float = 1.0
const TRAIL_DAMAGE: int = 1
const TRAIL_SEG_W: float = 64.0

# ─── 급습(페이즈 3) ───
const LUNGE_CYCLE: float = 4.5
const LUNGE_MARKER: float = 0.7
const LUNGE_SPEED: float = 1300.0
const LUNGE_SLAM_R: float = 130.0
const LUNGE_FLOOR: float = 420.0         # 뛰어오른 요원 밑에서 바닥을 찾는 깊이. 이보다 깊으면 발 자리를 그대로 찍는다
const LUNGE_SLAM_DAMAGE: int = 1
const LUNGE_DWELL: float = 0.8           # 내리찍고 박혀 있는 시간. 쏠 때다

var hp: int = HP_MAX
var max_hp: int = HP_MAX
var p2_threshold: int = 31
var p3_threshold: int = 15
var intro_hold: bool = false             # 등장 장면이 흐르는 동안(SentinelDirector)
var waking: int = 0                      # 등장 장면에서 어디까지 깨어났나. 0 잠듦, 1 눈과 불이 켜짐, 2 울부짖음, 3 어깨의 등이 켜짐. 그림(HulkRig)만 본다
var phase: int = 1
var story_simplified: bool = false
var dir: int = 1
var dead: bool = false
var visual: Node2D
var touch_cd: float = TOUCH_COOLDOWN     # 몸에 맞은 요원이 다시 맞기까지
var _nudge_cd: float = 0.0               # 0 이 되어야 민다. 닿아 있는 동안에는 줄지 않는다
var falls: int = 0                       # 증기에 맞아 떨어진 횟수. 갑옷이 떨어져 나간 정도이기도 하다
var stall_t: float = 0.0                 # 누워 있을 남은 시간. 떨어지는 동안에는 줄지 않는다
var down: int = 0                        # 0 아니다, 1 떨어진다, 2 누워 있다, 3 일어난다
var phase_freeze_t: float = 0.0
var bomb_cd: float = 0.0
var bomb_telegraph_t: float = 0.0
var self_destruct_active: bool = false
var self_destruct_t: float = 0.0
var self_destruct_fall_v: float = 0.0
var _last_at: Vector2 = Vector2.ZERO         # 지난 틱의 자리. 빠르게 지나간 구멍도 놓치지 않게 두 자리 사이로 잰다
var _down_t: float = 0.0
var _down_y: float = 0.0
var _down_x: float = 0.0
var _bomb_pair_t: float = 0.0
var _bomb_pair_dir: int = 1
var _debris_nodes: Array = []
var _end_owed: bool = false              # 돌진하는 도중이나 마지막 공격을 보이기 전에 체력이 바닥났다. 마저 하고 나서 터질 준비를 한다
# 돌진과 급습의 차례. 0 없음, 1 예고, 2 첫 돌진, 3 벽에서 돌아섬, 4 둘째 돌진, 5 붉은 자국, 6 내리꽂음, 7 박혀 있음
var _sweep_state: int = 0
var _sweep_t: float = 0.0
var _sweep_y: float = 0.0
var _sweep_dir: int = 1
var _sweep_cd: float = 0.0
var _swept: bool = false                 # 이 페이즈의 큰 공격을 한 번은 보였는가. 센 화력에도 페이즈를 통째로 건너뛰지 않는다
var _sweep_line: _SweepLine = null
var order_t: float = -1.0                # 옛 VEIL 이 돌진이나 급습을 시킨 다음 지난 시간. 음수면 시킨 것이 없다. 그림(SentinelLeash, HulkRig)만 본다
var _trail_last_x: float = 0.0
var _trail_pass_id: int = 0
var _turn_missiles_left: int = 0
var _turn_missile_t: float = 0.0
var _lunge_cd: float = 0.0
var _player_ground_y: float = NAN        # 요원이 마지막으로 딛고 선 높이. 뛰어오른 순간을 겨누지 않는다
var _lunge_target: Vector2 = Vector2.ZERO
var _lunge_marker_node: Node2D = null
var _sd_band: _SdBand = null
var _spark_t: float = 0.0

# ─── 세우기 ───

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	collision_layer = 4
	collision_mask = 0                   # 떠다니는 몸은 발판을 지나다닌다
	story_simplified = GameState.story_mode
	if story_simplified:
		max_hp = HP_MAX_STORY
		hp = HP_MAX_STORY
	_recalc_thresholds()
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(95.0, 68.0)
	col.shape = shape
	add_child(col)
	visual = CharacterArt.build_sentinel(self)
	# 구운 방에서는 몸이 발판 뒤에 떠 있다가 때리러 올 때만 요원의 줄로 나온다(HulkRig.BEHIND). 판정의 자리는 그대로다
	if BakedRoom.live != null and visual is HulkRig and BakedRoom.live.decks_over(-1):
		z_index = -2
	_last_at = global_position

# 스킬로 세진 요원에게는 체력도 조금 많다. 화력이 커진 만큼을 그대로 곱하면 스킬을 키운 보람이 없으므로 제곱근으로 누그러뜨린다.
func toughen(power: float) -> void:
	if story_simplified:
		return
	max_hp = roundi(float(HP_MAX) * sqrt(maxf(1.0, power / USUAL_POWER)))
	hp = max_hp
	_recalc_thresholds()

func _recalc_thresholds() -> void:
	p2_threshold = roundi(float(max_hp) * HP_PHASE2_RATIO)
	p3_threshold = roundi(float(max_hp) * HP_PHASE3_RATIO)

# 총알로 더 줄지 않는 자리. 여기에 닿으면 터질 준비를 한다.
func last_hp() -> int:
	return END_STORY if story_simplified else maxi(2, roundi(float(max_hp) * END_RATIO))

# 누운 보스가 일찍 일어나는 체력. 처음 떨어졌을 때는 페이즈 3의 눈금이다.
func wake_hp() -> int:
	if story_simplified:
		return last_hp()
	return maxi(last_hp() + 1, roundi(float(max_hp) * LAST_STRETCH)) if falls >= 2 else p3_threshold

# 다시 도전한 요원은 닿았던 페이즈에서 시작한다. broken 은 이미 망가진 구멍의 수다.
func restore_phase(target: int, broken: int) -> void:
	if story_simplified or dead or target < 2:
		return
	phase = mini(target, 3)
	falls = broken
	hp = maxi(p3_threshold if phase >= 3 else p2_threshold, last_hp() + 1)
	bomb_cd = BOMB_INTERVAL[phase - 1]
	_sweep_cd = 1.0
	_lunge_cd = 1.5
	if phase >= 3:
		_spawn_debris_zones.call_deferred()

# ─── 매 틱 ───

func _physics_process(delta: float) -> void:
	_last_at = global_position
	if dead:
		return
	_sync_arms()
	if intro_hold:
		velocity = Vector2.ZERO
		return
	touch_cd = maxf(0.0, touch_cd - delta)
	_nudge_cd = maxf(0.0, _nudge_cd - delta)
	if order_t >= 0.0:
		order_t += delta
	_track_player_ground()
	if self_destruct_active:
		self_destruct_t += delta
		if self_destruct_t >= SELF_DESTRUCT_TIME:
			_detonate()
			return
		_self_destruct_motion(delta)
		_emit_sparks(delta)
		return
	if down != 0:
		_down_process(delta)
		return
	if phase_freeze_t > 0.0:
		_pause_step(delta)
		return
	if _sweep_state != 0:
		_sweep_process(delta)
		_check_touch_player()
		return
	if _end_owed and _shown_all():
		_arm_self_destruct()
		return
	if _next_phase() > phase:
		_transition_to(phase + 1)
		return
	_move()
	_bomb_tick(delta)
	_check_touch_player()
	if story_simplified:
		return
	if phase >= 3:
		_lunge_cd -= delta
		if _lunge_cd <= 0.0:
			_begin_lunge()
	elif phase == 2:
		_sweep_cd -= delta
		if _sweep_cd <= 0.0:
			_begin_sweep()

# 페이즈가 바뀌는 동안. 마지막 0.8초는 첫 돌진의 예고와 겹친다. 울부짖음이 끝나는 순간에 달려 나온다.
func _pause_step(delta: float) -> void:
	phase_freeze_t -= delta
	if phase == 2 and _sweep_state == 0 and phase_freeze_t <= SWEEP_TELEGRAPH:
		_begin_sweep()
	if _sweep_state == 1:
		_telegraph_step(delta)
	else:
		velocity = Vector2.ZERO
		move_and_slide()

# 떨어진 횟수와 체력 가운데 앞선 쪽. 떨어져서 넘어가는 것이 아니면, 이 페이즈의 큰 공격을 한 번은 보인 다음에 넘어간다.
func _next_phase() -> int:
	if story_simplified:
		return 1
	var by_falls: int = mini(falls + 1, 3)
	if by_falls > phase:
		return by_falls
	var by_hp: int = 3 if hp <= p3_threshold else (2 if hp <= p2_threshold else 1)
	return maxi(phase, by_hp) if phase == 1 or _swept else phase

# 마지막 페이즈의 큰 공격까지 보였는가. 그 전에 체력이 바닥나면 남은 페이즈를 하나씩 지난 다음에 터질 준비를 한다.
func _shown_all() -> bool:
	return story_simplified or (phase >= 3 and _swept)

func _transition_to(new_phase: int) -> void:
	phase = new_phase
	phase_freeze_t = PAUSE
	_swept = false
	_sweep_cd = 0.0
	_lunge_cd = 0.0
	_drop_plans()
	bomb_cd = BOMB_INTERVAL[phase - 1]
	SfxPlayer.play_at("boss_phase_change", global_position)
	if new_phase == 3:
		_spawn_debris_zones.call_deferred()
	phase_changed.emit(new_phase)

# ─── 증기에 맞아 떨어지기 ───

# 그려진 몸이나 두 망치가 x 에 선 기둥(반 너비 half)에 닿는가. 이번 틱에 지나갔어도 닿은 것이다. 돌진은 한 틱에 11px 을 간다.
# 몸의 가운데만 재던 때에는 요원이 구멍 바로 앞에 서면 망치가 기둥 한가운데에 들어와 있는데도 아무 일이 없었다.
func reaches(x: float, half: float) -> bool:
	var l: float = -BODY_HALF
	var r: float = BODY_HALF
	for c in _arms:
		var size: Vector2 = (c.shape as RectangleShape2D).size
		var seen: Rect2 = c.transform * Rect2(-size * 0.5, size)
		l = minf(l, seen.position.x)
		r = maxf(r, seen.end.x)
	return minf(_last_at.x, global_position.x) + l <= x + half and maxf(_last_at.x, global_position.x) + r >= x - half

# 지금 증기에 맞으면 떨어지는가.
func can_fall() -> bool:
	return not dead and down == 0 and not intro_hold and not self_destruct_active

# 구멍에서 솟은 김에 맞았다. 구멍의 가운데(x)로 끌려 들어가 바닥에 처박힌다.
func scald(x: float) -> bool:
	if not can_fall():
		return false
	if _sweep_state in [2, 3, 4, 6, 7]:
		_swept = true
	_cancel_sweep()
	_drop_plans()
	phase_freeze_t = 0.0
	stall_t = LIE_T
	down = 1
	_down_t = FALL_JERK
	_down_x = clampf(x, HOVER_RANGE_X.x, HOVER_RANGE_X.y)
	velocity = Vector2(0.0, -FALL_HOP)
	_down_y = _floor_at(_down_x) - LIE_Y
	_hold_debris(true)
	SfxPlayer.play_at("boss_hurt", global_position)
	SfxPlayer.play_at("hatch_open", global_position, -4.0, 1.0, "boss_stall")
	scalded.emit()
	return true

# 그 자리의 바닥. 위쪽 발판은 뒤로 지나간다.
func _floor_at(x: float) -> float:
	var d: float = Fx.ground_below(get_parent(), Vector2(x, GROUND_Y_LAB - 60.0), 90.0)
	return GROUND_Y_LAB - 60.0 + d if d <= 90.0 else GROUND_Y_LAB

func _down_process(delta: float) -> void:
	match down:
		1:
			_down_t -= delta
			velocity.x = clampf((_down_x - global_position.x) * FALL_PULL, -FALL_DRAG, FALL_DRAG)
			if _down_t <= 0.0:
				velocity.y = minf(maxf(velocity.y, 0.0) + FALL_ACCEL * delta, FALL_MAX)
			move_and_slide()
			_shove_aside()
			if global_position.y >= _down_y:
				_touch_down()
		2:
			stall_t -= delta
			if hp <= wake_hp() and not (_end_owed and _shown_all()):
				stall_t = minf(stall_t, WAKE_T)
			velocity = Vector2((_down_x - global_position.x) * FALL_PULL, 0.0)
			move_and_slide()
			if stall_t > LIE_T - 0.25:
				_shove_aside()
			elif _end_owed and _shown_all() and stall_t < LIE_T - 0.7:
				_arm_self_destruct()
				return
			if stall_t <= 0.0:
				down = 3
				_down_t = RISE_T
				return
		3:
			# 두 팔로 바닥을 짚고 몸을 일으킨 다음 떠오른다
			_down_t -= delta
			velocity = Vector2(0.0, -RISE_V * smoothstep(0.65, 0.0, _down_t / RISE_T))
			move_and_slide()
			if _down_t <= 0.0:
				_end_down()
				rose.emit()
			return
	_emit_sparks(delta)

func _touch_down() -> void:
	down = 2
	global_position.y = _down_y
	velocity = Vector2.ZERO
	falls += 1
	var bite: float = FALL_BITE_STORY if story_simplified else FALL_BITE
	hp = maxi(last_hp(), hp - maxi(1, roundi(float(max_hp) * bite)))
	_end_owed = hp <= last_hp()
	var at := Vector2(global_position.x, _down_y + LIE_Y)
	SfxPlayer.play_at("bomb_explode", at, -2.0, 1.0, "boss_slam")
	Fx.rubble(get_parent(), at, 0.9)
	for dx: float in [-62.0, 0.0, 62.0]:
		Fx.land_dust(get_parent(), at + Vector2(dx, 0.0), 1.5)
	fell.emit(at)

func _end_down() -> void:
	if down == 0:
		return
	down = 0
	stall_t = 0.0
	bomb_cd = maxf(bomb_cd, 0.6)
	_hold_debris(false)

# 누워 있는 동안에는 천장에서 새 돌이 떨어지지 않는다. 다가가 쏠 바닥이 비어 있어야 한다
func _hold_debris(on: bool) -> void:
	for n in _debris_nodes:
		if is_instance_valid(n):
			(n as FallingDebris).hold = on

# 떨어지는 몸에 깔릴 요원을 옆으로 민다. 다치지는 않는다
func _shove_aside() -> void:
	var p: Node2D = _find_player()         # Player 라고 적으면 이 파일이 스테이지의 묶음에 끌려 들어간다(tools/load_order.py)
	if p == null or not p.has_method("apply_knockback"):
		return
	var gap: Vector2 = p.global_position + Vector2(0.0, -28.0) - global_position
	if absf(gap.x) < 66.0 and gap.y > -62.0 and gap.y < 120.0:
		p.call("apply_knockback", Vector2(SHOVE_V * (1.0 if gap.x >= 0.0 else -1.0), 0.0), 0.10)

# ─── 따라오기 ───

func _move() -> void:
	var p: Node2D = _find_player()
	var v: float = SPEED[phase - 1]
	velocity.x = 0.0
	var high: float = HOVER_TOP[phase - 1]
	var want_y: float = high
	if p != null:
		var dx: float = p.global_position.x - global_position.x
		v *= clampf(absf(dx) / HURRY_FROM, 1.0, HURRY_MAX)
		if absf(dx) < TRACK_BACKOFF_ZONE:
			velocity.x = (-signf(dx) if absf(dx) > 0.5 else -float(dir)) * v
		elif absf(dx) >= TRACK_DEAD_ZONE:
			velocity.x = signf(dx) * v
		if absf(dx) > 0.5:
			dir = int(signf(dx))
		want_y = clampf(p.global_position.y - TRACK_OFFSET_Y, high, HOVER_LOW)
	velocity.y = clampf((want_y - global_position.y) * 4.0, -110.0, 110.0)
	move_and_slide()
	global_position.x = clampf(global_position.x, HOVER_RANGE_X.x, HOVER_RANGE_X.y)

func _track_player_ground() -> void:
	var p := _find_player() as CharacterBody2D
	if p != null and p.is_on_floor():
		_player_ground_y = p.global_position.y

func _find_player() -> Node2D:
	for n in get_tree().get_nodes_in_group("player"):
		if n is Node2D:
			return n as Node2D
	return null

# ─── 폭탄 ───

# 떠서 따라오는 동안에만 센다. 돌진과 급습의 예고와 겹치지 않는다. 배의 등이 0.5초 켜진 다음 하나가 떨어지고, 조금 뒤 요원 쪽 옆에 하나가 더 떨어진다.
func _bomb_tick(delta: float) -> void:
	if _bomb_pair_t > 0.0:
		_bomb_pair_t -= delta
		if _bomb_pair_t <= 0.0:
			_drop_bomb(BOMB_PAIR_DX * float(_bomb_pair_dir))
			bomb_pair_dropped.emit()
	if bomb_telegraph_t > 0.0:
		bomb_telegraph_t -= delta
		if bomb_telegraph_t <= 0.0:
			bomb_cd = BOMB_INTERVAL[phase - 1]
			_drop_bomb(0.0)
			_bomb_pair_t = BOMB_PAIR_GAP
			_bomb_pair_dir = _hero_side()
		return
	bomb_cd -= delta
	if bomb_cd <= 0.0:
		bomb_telegraph_t = BOMB_TELEGRAPH

# 요원이 있는 쪽. 바로 밑이면 보고 있던 쪽이다.
func _hero_side() -> int:
	var p: Node2D = _find_player()
	var dx: float = p.global_position.x - global_position.x if p != null else 0.0
	return dir if absf(dx) < 4.0 else int(signf(dx))

func _drop_bomb(dx: float) -> void:
	SfxPlayer.play_at("bomb_throw", global_position)
	var bomb := Bomb.new()
	bomb.global_position = global_position + Vector2(dx, BOMB_SPAWN_DY)
	bomb.velocity = Vector2(0, 60.0)
	bomb.leaves_fire = true
	bomb.owner_kind = "boss"
	bomb.fire_cb = Callable(self, "_on_fire_patch")
	get_parent().add_child(bomb)

func _on_fire_patch(pos: Vector2) -> void:
	if not dead:
		fire_patch_ignited.emit(pos)

# 다음 공격으로 넘어가거나 맞아서 끊겼다. 켜 둔 예고와 떨어뜨리려던 폭탄을 거둔다.
func _drop_plans() -> void:
	bomb_telegraph_t = 0.0
	_bomb_pair_t = 0.0

# ─── 붉은 선 돌진 ───

# 겨누는 높이. 요원이 마지막으로 딛고 선 자리의 몸통이다.
func _aim_y(p: Node2D) -> float:
	var py: float = p.global_position.y if is_nan(_player_ground_y) else _player_ground_y
	return clampf(py - 42.0, SWEEP_Y_MIN, SWEEP_Y_MAX)

func _begin_sweep() -> void:
	var p: Node2D = _find_player()
	if p == null:
		_sweep_cd = 2.0
		return
	_drop_plans()
	_sweep_state = 1
	order_t = 0.0
	_sweep_t = SWEEP_TELEGRAPH
	_sweep_y = _aim_y(p)
	_sweep_dir = 1 if p.global_position.x >= global_position.x else -1
	_show_sweep_line(SWEEP_TELEGRAPH * 0.85)
	SfxPlayer.play_at("enemy_sniper_charge", global_position, 0.0, 1.0, "boss_windup")
	sweep_telegraphed.emit()

# 지나갈 높이를 붉은 선으로 보인다.
func _show_sweep_line(fade_in: float) -> void:
	_free_sweep_line(0.0)
	_sweep_line = _SweepLine.new()
	_sweep_line.z_index = 5
	_lay_line()
	get_parent().add_child(_sweep_line)
	var lt: Tween = _sweep_line.create_tween()
	lt.tween_property(_sweep_line, "k", 1.0, maxf(0.05, fade_in))

func _lay_line() -> void:
	_sweep_line.x0 = HOVER_RANGE_X.x - 120.0
	_sweep_line.x1 = HOVER_RANGE_X.y + 120.0
	_sweep_line.y = _sweep_y
	_sweep_line.from = global_position.x
	_sweep_line.way = float(_sweep_dir)

func _free_sweep_line(fade: float) -> void:
	if is_instance_valid(_sweep_line):
		if fade <= 0.0:
			_sweep_line.queue_free()
		else:
			var lt: Tween = _sweep_line.create_tween()
			lt.tween_property(_sweep_line, "k", 0.0, fade)
			lt.tween_callback(_sweep_line.queue_free)
	_sweep_line = null

func _sweep_process(delta: float) -> void:
	match _sweep_state:
		1:
			_telegraph_step(delta)
		2, 4:
			_dash_step()
		3:
			_turn_step(delta)
		5:
			_lunge_marker_step(delta)
		6:
			_lunge_dive_step(delta)
		7:
			_lunge_dwell_step(delta)

func _telegraph_step(delta: float) -> void:
	_sweep_t -= delta
	velocity = Vector2(velocity.x * 0.82, clampf((_sweep_y - global_position.y) * 6.0, -460.0, 460.0))
	move_and_slide()
	if _sweep_t <= 0.0:
		_start_pass(1)

func _start_pass(idx: int) -> void:
	_sweep_state = 2 if idx == 1 else 4
	_trail_pass_id += 1
	_trail_last_x = global_position.x
	_free_sweep_line(SWEEP_LINE_FADE)
	SfxPlayer.play_at("boss_missile_launch", global_position, 0.0, 1.0, "boss_dash")
	sweep_pass_started.emit(idx, _sweep_y)

# 방의 끝까지 달린다.
func _dash_step() -> void:
	velocity = Vector2(float(_sweep_dir) * SWEEP_SPEED, clampf((_sweep_y - global_position.y) * 8.0, -260.0, 260.0))
	move_and_slide()
	dir = _sweep_dir
	if _sweep_state == 2:
		_emit_trail()
	if (_sweep_dir > 0 and global_position.x >= HOVER_RANGE_X.y) or (_sweep_dir < 0 and global_position.x <= HOVER_RANGE_X.x):
		var idx: int = 1 if _sweep_state == 2 else 2
		sweep_pass_ended.emit(idx)
		_swept = true
		if idx == 1 and not _end_owed and hp > p3_threshold:
			_begin_turn()
		else:
			_end_sweep()

func _emit_trail() -> void:
	while (global_position.x - _trail_last_x) * float(_sweep_dir) >= TRAIL_SEG_W:      # 거리만 보면 몸이 반대쪽으로 옮겨졌을 때 끝나지 않는다
		var x1: float = _trail_last_x + TRAIL_SEG_W * float(_sweep_dir)
		var seg := _SweepTrail.new()
		seg.band_y = global_position.y
		seg.half_h = TRAIL_HALF_H
		seg.life_t = TRAIL_LIFE
		seg.life_max = TRAIL_LIFE
		seg.damage = TRAIL_DAMAGE
		seg.x0 = _trail_last_x
		seg.x1 = x1
		seg.pass_id = _trail_pass_id
		seg.z_index = 3
		seg.add_to_group("sweep_trail")
		get_parent().add_child.call_deferred(seg)
		_trail_last_x = x1

# 벽에서 돌아선다. 멈춰 있는 동안 요원의 높이를 다시 겨누고, 안쪽으로 미사일 둘을 쏜다. 둘째 것만 요원 쪽으로 휜다.
func _begin_turn() -> void:
	_sweep_state = 3
	_sweep_t = SWEEP_TURN
	_sweep_dir = -_sweep_dir
	dir = _sweep_dir
	velocity = Vector2.ZERO
	_retarget_sweep()
	_show_sweep_line(0.2)
	_turn_missiles_left = TURN_MISSILES
	_turn_missile_t = 0.0
	SfxPlayer.play_at("enemy_sniper_charge", global_position, -1.0, 1.0, "boss_windup")

func _retarget_sweep() -> void:
	var p: Node2D = _find_player()
	if p == null:
		return
	_sweep_y = _aim_y(p)
	if is_instance_valid(_sweep_line):
		_lay_line()

func _turn_step(delta: float) -> void:
	_sweep_t -= delta
	velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()
	_retarget_sweep()
	if _turn_missiles_left > 0:
		_turn_missile_t -= delta
		if _turn_missile_t <= 0.0:
			_turn_missile_t = TURN_MISSILE_GAP
			SfxPlayer.play_at("boss_missile_launch", global_position, -3.0)
			_spawn_missile(global_position + Vector2(30.0 * float(_sweep_dir), -2.0), _sweep_dir, _turn_missiles_left < TURN_MISSILES)
			_turn_missiles_left -= 1
	if _sweep_t <= 0.0:
		_start_pass(2)

func _spawn_missile(pos: Vector2, side: int, homing: bool) -> void:
	var m := Area2D.new()
	m.set_script(load("res://scripts/BossMissile.gd"))
	m.global_position = pos
	m.set("velocity", Vector2(MISSILE_SPEED * float(side), 0.0))
	m.set("homing", homing)
	get_parent().add_child(m)

func _end_sweep() -> void:
	_sweep_state = 0
	order_t = -1.0
	_sweep_cd = SWEEP_INTERVAL
	_lunge_cd = LUNGE_CYCLE
	velocity = Vector2.ZERO
	_free_sweep_line(0.3)
	_free_lunge_marker()

func _cancel_sweep() -> void:
	if _sweep_state != 0:
		_end_sweep()

# 달리거나 내리꽂는 중이라 끊으면 어색한 때.
func _in_dash() -> bool:
	return _sweep_state in [2, 4, 6]

# ─── 급습 ───

func _begin_lunge() -> void:
	var p: Node2D = _find_player()
	if p == null:
		_lunge_cd = 1.0
		return
	_drop_plans()
	_sweep_state = 5
	order_t = 0.0
	_sweep_t = LUNGE_MARKER
	_lunge_target = p.global_position
	_free_lunge_marker()
	# 요원이 뛰어오른 순간이면 바로 밑의 발판이나 지면을 찍는다. 발 자리를 그대로 쓰면 허공을 찍고 허공에서 먼지가 인다.
	var drop: float = Fx.ground_below(get_parent(), _lunge_target, LUNGE_FLOOR)
	if drop <= LUNGE_FLOOR:
		_lunge_target.y += drop
	var m := _LungeMarker.new()
	m.global_position = _lunge_target
	m.z_index = 4
	get_parent().add_child(m)
	_lunge_marker_node = m
	SfxPlayer.play_at("enemy_sniper_charge", global_position, 0.0, 1.0, "boss_windup")
	lunge_marker.emit(_lunge_target)

func _lunge_marker_step(delta: float) -> void:
	_sweep_t -= delta
	velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()
	if is_instance_valid(_lunge_marker_node):
		(_lunge_marker_node as _LungeMarker).k = clampf(1.0 - _sweep_t / LUNGE_MARKER, 0.0, 1.0)
	if _sweep_t <= 0.0:
		_sweep_state = 6
		SfxPlayer.play_at("boss_missile_launch", global_position, 0.0, 1.0, "boss_dash")

func _lunge_dive_step(delta: float) -> void:
	var target: Vector2 = Vector2(_lunge_target.x, _lunge_target.y - 42.0)
	var to_t: Vector2 = target - global_position
	if to_t.length() <= LUNGE_SPEED * delta + 4.0:
		global_position = target
		velocity = Vector2.ZERO
		_lunge_slam()
		return
	velocity = to_t.normalized() * LUNGE_SPEED
	dir = 1 if to_t.x >= 0.0 else -1
	move_and_slide()

func _lunge_slam() -> void:
	SfxPlayer.play_at("bomb_explode", _lunge_target, 0.0, 1.0, "boss_slam")
	var p: Node2D = _find_player()
	if p != null and p.global_position.distance_to(_lunge_target) <= LUNGE_SLAM_R and p.has_method("take_hit"):
		p.call("take_hit", LUNGE_SLAM_DAMAGE, true, "보스의 내리찍기")
	Fx.shockwave(get_parent(), _lunge_target, LUNGE_SLAM_R, Color(1.0, 0.40, 0.26))
	Fx.crumble(get_parent(), _lunge_target, 1.15, FallArt.floors(_debris_platforms(), GROUND_Y_LAB))
	Fx.impact(get_parent(), _lunge_target + Vector2(0.0, -8.0), Vector2.UP, Fx.Mat.METAL, Color.WHITE, 2.0)
	_free_lunge_marker()
	lunge_slam.emit(_lunge_target)
	_sweep_state = 7
	_sweep_t = LUNGE_DWELL

# 박혀 있다가 그대로 떠오른다.
func _lunge_dwell_step(delta: float) -> void:
	_sweep_t -= delta
	velocity = Vector2.ZERO
	move_and_slide()
	if _sweep_t <= 0.0:
		_swept = true
		_end_sweep()

func _free_lunge_marker() -> void:
	if is_instance_valid(_lunge_marker_node):
		_lunge_marker_node.queue_free()
	_lunge_marker_node = null

# ─── 천장에서 떨어지는 돌(페이즈 3) ───

func _spawn_debris_zones() -> void:
	if dead or not _debris_nodes.is_empty() or not is_inside_tree():
		return
	var plats: Array = _debris_platforms()
	for cfg: Dictionary in [{"x_min": 350.0, "x_max": 900.0, "interval": 7.0}, {"x_min": 1300.0, "x_max": 1850.0, "interval": 8.0, "phase": 0.5}]:
		var fd := FallingDebris.new()
		get_parent().add_child(fd)
		fd.setup(cfg, GROUND_Y_LAB, plats)
		_debris_nodes.append(fd)

# 돌이 부서지는 발판들. 떨어지는 줄에서 가장 위의 발판에서 멎는다.
func _debris_platforms() -> Array:
	var host: Node = get_parent()
	return host.call("_debris_mark_platforms") if host != null and host.has_method("_debris_mark_platforms") else []

# ─── 부딪힘 ───

# 요원이 다치는 것은 붉은 줄을 보이고 달려오거나 내리꽂을 때뿐이다. 떠다니거나 바닥에 박혀 있는 몸에 닿으면 옆으로 밀려나기만 한다.
# 다치는 이유가 늘 화면에 동작으로 보여야 한다(2026-12-31 사용자 "충돌 피해라는 컨셉을 아예 없애고").
func _check_touch_player() -> void:
	var hits: bool = _in_dash()
	if hits and touch_cd > 0.0:
		return
	var p: Node2D = _find_player()
	if p == null or not _overlaps(p.global_position):
		return
	if hits and p.has_method("take_hit"):
		p.call("take_hit", TOUCH_DAMAGE, true, "보스의 내리찍기" if _sweep_state == 6 else "보스의 돌진")
		touch_cd = TOUCH_COOLDOWN
	elif not hits and p.has_method("apply_knockback"):
		# 한 번 밀린 다음에도 그대로 파고들면 지나가게 둔다. 닿을 때마다 밀면 방 끝에 몰린 요원이 보스의 밑으로 빠져나가지 못하고 폭탄을 계속 맞는다
		var fresh: bool = _nudge_cd <= 0.0
		_nudge_cd = NUDGE_REST
		if not fresh:
			return
		var side: float = signf(p.global_position.x - global_position.x + 0.01)
		if not (p as CharacterBody2D).is_on_floor() or _has_floor(p.global_position + Vector2(side * NUDGE_LEDGE, 0.0)):
			p.call("apply_knockback", Vector2(side * NUDGE, 0.0), NUDGE_TIME)

# 발판에 선 요원을 밀어 떨어뜨리면 다시 올라오는 동안 폭탄만 맞는다. 떨어질 자리면 밀지 않고 겹친 채로 둔다
func _has_floor(foot: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(foot + Vector2(0.0, -8.0), foot + Vector2(0.0, 14.0), 1)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()

# 발이 foot 에 있는 요원의 몸이 보이는 몸통이나 망치와 겹치는가
func _overlaps(foot: Vector2) -> bool:
	var hero := Rect2(foot - Vector2(HERO_BOX.x * 0.5, HERO_BOX.y), HERO_BOX)
	if hero.intersects(Rect2(global_position - TOUCH_BODY * 0.5, TOUCH_BODY)):
		return true
	var man := RectangleShape2D.new()
	man.size = HERO_BOX
	for c in _arms:
		if c.shape.collide(global_transform * c.transform, man, Transform2D(0.0, hero.get_center())):
			return true
	return false

# 망치의 판정을 그려진 자리로 옮긴다(HulkRig.arms). 새 몸이 없으면 몸통만 남는다. 시험판의 보스들은 제 규칙이 있어 부르지 않는다
var _arms: Array[CollisionShape2D] = []

func _sync_arms() -> void:
	var rig := visual as HulkRig
	if rig == null:
		return
	var at: Array[Array] = rig.arms()
	while _arms.size() < at.size():
		var c := CollisionShape2D.new()
		c.shape = RectangleShape2D.new()
		add_child(c)
		_arms.append(c)
	for i in at.size():
		_arms[i].transform = Transform2D(float(at[i][1]), at[i][0] as Vector2)
		(_arms[i].shape as RectangleShape2D).size = at[i][2]

# ─── 맞기 ───

func take_damage(amount: int, from_dir: int = 0) -> void:
	if dead:
		return
	if self_destruct_active:
		_deflect(from_dir)               # 터지기 전에 남은 총알에 맞아 싱겁게 끝나지 않게 한다
		return
	hp = maxi(last_hp(), hp - amount)
	_flash_hit()
	SfxPlayer.play_at("boss_hurt", global_position)
	if hp > last_hp() or _end_owed:
		return
	_end_owed = true
	if _shown_all() and not _in_dash() and down != 1:
		_arm_self_destruct()

# 맞지 않는 때에 맞은 총알은 튕겨 나간다
func _deflect(from_dir: int) -> void:
	var at: Vector2 = Fx.contact if Fx.contact.is_finite() else global_position
	Fx.impact(get_parent(), at, Vector2(-float(from_dir), -0.5).normalized(), Fx.Mat.SHIELD, Fx.SHIELD_STEEL)
	SfxPlayer.play_at("bullet_deflect_shield", at)

func _flash_hit() -> void:
	if visual == null:
		return
	visual.modulate = Color(1.4, 1.0, 1.0, 1.0)
	var tw := visual.create_tween()
	tw.tween_property(visual, "modulate", Color(1, 1, 1, 1), 0.18)

func _emit_sparks(delta: float) -> void:
	_spark_t -= delta
	if _spark_t > 0.0:
		return
	_spark_t = SPARK_INTERVAL * (2.2 if down == 2 else 1.0)      # 누운 몸은 드문드문 튄다. 불꽃의 빛이 이어지면 몸이 통째로 노랗게 보인다
	for i in 3:
		var ang: float = randf() * TAU
		var far: float = randf_range(14.0, 26.0)
		var from: Vector2 = global_position + Vector2(randf_range(-32.0, 32.0), randf_range(-21.0, 21.0))
		Fx.electric_arc(get_parent(), from, from + Vector2.from_angle(ang) * far * 1.9, Color(1.0, 0.86, 0.42) if i % 2 == 0 else Color(1.0, 0.58, 0.22))
		if i == 0:
			Fx.impact(get_parent(), from, Vector2.from_angle(ang), Fx.Mat.METAL)

# ─── 자폭 ───

func _arm_self_destruct() -> void:
	if self_destruct_active or dead:
		return
	self_destruct_active = true
	self_destruct_t = 0.0
	self_destruct_fall_v = 0.0
	phase_freeze_t = 0.0
	_cancel_sweep()
	_end_down()
	_drop_plans()
	_hold_debris(true)                   # 높은 데로 피하는 요원의 머리 위로 새 돌이 떨어지지 않는다
	SfxPlayer.play_at("boss_self_destruct_alarm", global_position)
	_make_sd_band()
	self_destruct_started.emit()

# 바닥으로 내려앉은 다음 요원 쪽으로 기어 온다. 다치는 자리는 몸이 아니라 붉은 띠다.
func _self_destruct_motion(delta: float) -> void:
	var p: Node2D = _find_player()
	velocity.x = 0.0
	if global_position.y >= GROUND_Y_LAB - 30.0 and p != null:
		var dx: float = p.global_position.x - global_position.x
		if absf(dx) > 12.0:
			velocity.x = signf(dx) * SELF_DESTRUCT_CHASE_SPEED
			dir = int(signf(dx))
	self_destruct_fall_v += SELF_DESTRUCT_FALL_ACCEL * delta
	velocity.y = self_destruct_fall_v
	move_and_slide()
	if global_position.y >= GROUND_Y_LAB - 30.0:
		global_position.y = GROUND_Y_LAB - 30.0
		self_destruct_fall_v = 0.0
	global_position.x = clampf(global_position.x, HOVER_RANGE_X.x - 120.0, HOVER_RANGE_X.y + 120.0)
	if visual != null:
		visual.position = Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0))

func _make_sd_band() -> void:
	_free_sd_band(0.0)
	_sd_band = _SdBand.new()
	_sd_band.boss_ref = self
	_sd_band.position = Vector2(0.0, SD_BAND_Y)
	_sd_band.w = SD_BAND_X_MAX
	_sd_band.h = GROUND_Y_LAB - SD_BAND_Y
	_sd_band.z_index = 4
	_sd_band.add_to_group("sd_band")
	get_parent().add_child(_sd_band)

func _free_sd_band(fade: float) -> void:
	if is_instance_valid(_sd_band):
		if fade <= 0.0:
			_sd_band.queue_free()
		else:
			var tw: Tween = _sd_band.create_tween()
			tw.tween_property(_sd_band, "modulate:a", 0.0, fade)
			tw.tween_callback(_sd_band.queue_free)
	_sd_band = null

# 붉은 띠에 든 요원은 거리와 상관없이 맞는다. 띠 위로 올라가 있으면 맞지 않는다.
func _detonate() -> void:
	var pos: Vector2 = global_position
	var p: Node2D = _find_player()
	if p != null and p.global_position.y >= SD_BAND_Y and p.has_method("take_hit"):
		p.call("take_hit", SD_BAND_DAMAGE, false, "보스의 자폭")
	Fx.chain_blast(get_parent(), pos, 320.0)
	for i in 10:
		var sh := _Shard.new()
		sh.global_position = pos + Vector2(randf_range(-20.0, 20.0), -20.0)
		sh.vel = Vector2(randf_range(-520.0, 520.0), randf_range(-900.0, -420.0))
		sh.col = Color(1.0, 0.6, 0.3) if i % 2 == 0 else Color(1.0, 0.85, 0.45)
		sh.z_index = 8
		get_parent().add_child(sh)
	detonated.emit(pos)
	_die()

func _die() -> void:
	if dead:
		return
	dead = true
	SfxPlayer.play_at("boss_death", global_position)
	for fd in _debris_nodes:
		if is_instance_valid(fd):
			(fd as Node).queue_free()
	_debris_nodes.clear()
	_free_sweep_line(0.0)
	_free_lunge_marker()
	_free_sd_band(0.4)
	killed.emit(global_position)
	if visual == null:
		queue_free()
		return
	var tw := visual.create_tween()
	tw.tween_property(visual, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)

# ─── 그림 ───

# 첫 돌진이 지나간 자리에 1초 동안 남는 불길. 64px 토막마다 하나이고, 한 번 지나간 불길에는 한 번만 덴다.
class _SweepTrail extends Node2D:
	var band_y: float = 0.0
	var half_h: float = 45.0
	var life_t: float = 1.0
	var life_max: float = 1.0
	var x0: float = 0.0
	var x1: float = 64.0
	var damage: int = 1
	var pass_id: int = 0
	var _hit_done: bool = false

	func _init() -> void:
		material = Fx.material()

	func _process(delta: float) -> void:
		life_t -= delta
		if life_t <= 0.0:
			queue_free()
			return
		if not _hit_done:
			_check_hit()
		queue_redraw()

	func _check_hit() -> void:
		var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if p == null or not p.has_method("take_hit"):
			return
		var pos: Vector2 = p.global_position
		if pos.x < minf(x0, x1) or pos.x > maxf(x0, x1) or pos.y < band_y - half_h or pos.y - 44.0 > band_y + half_h:
			return
		# 방금 다른 것에 맞아 다치지 않는 동안이면 이 불길을 겪은 것으로 치지 않는다
		if float(p.get("invuln")) > 0.0 or p.get("clear_protect") == true:
			return
		for n in get_tree().get_nodes_in_group("sweep_trail"):
			if int(n.get("pass_id")) == pass_id:
				n.set("_hit_done", true)
		p.call("take_hit", damage, false, "불길")
		SfxPlayer.play_at("spike_hit", pos, 0.0, 1.0, "steam_hit")

	# 사라질 때까지 데므로 서서히 옅어지지 않고 마지막 0.3초에만 걷힌다.
	func _draw() -> void:
		var age: float = life_max - life_t
		var k: float = clampf(life_t / 0.30, 0.0, 1.0) * clampf(age / 0.08, 0.0, 1.0)
		var w: float = absf(x1 - x0)
		var lx: float = minf(x0, x1)
		var cell: int = int(floorf(lx / 64.0))
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(lx + w * 0.5, band_y + half_h * 0.10), Vector2(w * 1.15, half_h * 1.15), Color(1.0, 0.40, 0.12, 0.62 * k))
		for i in 3:
			var s: float = float(cell * 3 + i)
			var r: float = half_h * (0.80 + 0.16 * sin(s * 3.1))
			var at := Vector2(lx + w * (float(i) + 0.5) / 3.0 + sin(s * 2.4) * 9.0, band_y + sin(s * 1.9) * half_h * 0.26)
			Fx.shape(self, FxRecipes.K_SMOKE, at + Vector2(0.0, -10.0 * age), Vector2(r, r), Color(0.16, 0.10, 0.08, 0.50 * k), lerpf(0.10, 0.45, age / life_max), posmod(cell * 17 + i * 23, 64))
		# 불길은 허공에 떠 있어서 밑동이 잘린 채로 두면 네모난 끝이 보인다. 위로 솟는 불과 아래로 늘어지는 짧은 불을 한 줄에서 맞붙인다
		for up in [false, true]:
			draw_set_transform(Vector2(0.0, band_y + half_h * 0.30), 0.0, Vector2(1.0, 1.0 if up else -1.0))
			for i in 3:
				var s: float = float(cell * 3 + i)
				var tall: float = half_h * ((0.68 + 0.14 * sin(s * 3.1)) if up else (0.38 + 0.08 * sin(s * 4.3)))
				Fx.shape(self, FxRecipes.K_FLAME, Vector2(lx + w * (float(i) + 0.5) / 3.0 + sin(s * 2.4) * 5.0, -tall), Vector2(w * 0.40, tall),
					Color(1.0, 0.52, 0.16, 0.80 * k), fposmod(age * 1.1 + s * 0.37, 1.0), posmod(cell * 11 + i * 19 + (0 if up else 7), 64))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# 돌진할 높이. 방의 끝에서 끝까지 이어진 붉은 줄이고, 그 속을 달려올 쪽으로 빛이 흘러간다.
class _SweepLine extends Node2D:
	const GAP: float = 250.0
	const PACE: float = 1150.0
	const RED := Color(1.0, 0.27, 0.17)
	var x0: float = 0.0
	var x1: float = 0.0
	var y: float = 0.0
	var from: float = 0.0                # 보스가 있는 자리
	var way: float = 1.0
	var k: float = 0.0
	var _t: float = 0.0

	func _init() -> void:
		material = Fx.material()
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if k <= 0.003:
			return
		Fx.thread(self, Vector2(x0, y), Vector2(x1, y), 17.0, Color(RED.r, RED.g, RED.b, 0.62 * k), 1.5)
		var x: float = from + way * fposmod(_t * PACE, GAP) - way * GAP
		for i in 12:
			var at: float = x + way * GAP * float(i)
			if at > x0 and at < x1:
				Fx.shape(self, FxRecipes.K_STREAK, Vector2(at, y), Vector2(62.0, 5.5), Color(1.0, 0.62, 0.42, 0.95 * k))
				Fx.shape(self, FxRecipes.K_GLOW, Vector2(at + way * 34.0, y), Vector2(40.0, 20.0), Color(RED.r, RED.g, RED.b, 0.50 * k))

# 급습할 자리. 밝은 테가 충격이 닿는 데(LUNGE_SLAM_R)이고, 좁혀 드는 고리가 거기에 닿는 순간 떨어진다. 가운데의 그림자는 내려오는 몸이다.
class _LungeMarker extends Node2D:
	const R: float = 130.0
	const RED := Color(1.0, 0.24, 0.17)
	var boss_ref: Node2D = null          # 적어 두면 거기서 오는 빛줄기도 그린다(시험판). 본편에서는 보스의 탐조등이 이 자리를 비춘다(SentinelEye)
	var k: float = 0.0                   # 남은 시간. 0 에서 1 로
	func _init() -> void:
		material = Fx.material()
	func _process(_delta: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var c: Color = RED
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.30))
		Fx.band(self, Vector2.ZERO, 0.0, 52.0 + 46.0 * k, Color(0.0, 0.0, 0.01, 0.35 + 0.55 * k), 36)
		Fx.band(self, Vector2.ZERO, R, R - 78.0, Color(c.r, c.g, c.b, 0.14 + 0.38 * k), 64)
		Fx.band(self, Vector2.ZERO, R, R - 9.0, Color(1.0, 0.50, 0.36, 0.50 + 0.50 * k), 64)
		Fx.band(self, Vector2.ZERO, R, R + 7.0, Color(c.r, c.g, c.b, 0.50 + 0.50 * k), 64)
		if k < 1.0:
			var r: float = lerpf(236.0, R, k)
			Fx.band(self, Vector2.ZERO, r, r - 26.0, Color(c.r, c.g, c.b, 0.08 + 0.46 * k), 64)
			Fx.band(self, Vector2.ZERO, r, r + 6.0, Color(1.0, 0.44, 0.32, 0.12 + 0.60 * k), 64)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -10.0), Vector2(168.0, 60.0), Color(c.r, c.g, c.b, 0.12 + 0.30 * k))
		if boss_ref != null and is_instance_valid(boss_ref):
			Fx.thread(self, Vector2.ZERO, boss_ref.global_position - global_position, 12.0, Color(c.r, c.g, c.b, 0.14 + 0.24 * k), 0.4)

# 터질 때 튀는 쇳조각. 0.9초 뒤에 사라진다.
class _Shard extends Node2D:
	var vel: Vector2 = Vector2.ZERO
	var life: float = 0.9
	var col: Color = Color(1.0, 0.6, 0.3)
	func _init() -> void:
		material = Fx.material()
	func _process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		vel.y += 900.0 * delta
		position += vel * delta
		queue_redraw()
	func _draw() -> void:
		# 달아오른 쇳조각과 그 뒤에 끌리는 불꼬리.
		var u: float = clampf(1.0 - life / 0.9, 0.0, 1.0)
		var back: Vector2 = vel.normalized() * clampf(vel.length() * 0.035, 6.0, 26.0)
		draw_set_transform(-back, vel.angle(), Vector2.ONE)
		Fx.shape(self, FxRecipes.K_STREAK, Vector2.ZERO, Vector2(back.length(), 4.5), Color(col.r, col.g, col.b, 0.9 * (1.0 - u)))
		draw_set_transform(Vector2.ZERO, u * 7.0 + col.g * 5.0, Vector2.ONE)
		Fx.shape(self, FxRecipes.K_SHARD, Vector2.ZERO, Vector2(8.0, 5.5) * (1.0 - 0.3 * u), Color(0.34, 0.31, 0.33).lerp(col, 0.75 * (1.0 - u)), u * 0.75, int(col.g * 60.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# 자폭이 태울 자리. 위의 밝은 줄이 곧 판정선이고 그 밑이 모두 다친다. 터질 때가 가까울수록 바닥에서 올라온 열기가 짙어지고 불티가 잦아진다.
# 숨 쉬듯 1초에 한 번 남짓 밝아졌다 어두워질 뿐 점멸하지 않는다.
class _SdBand extends Node2D:
	const RED := Color(1.0, 0.20, 0.12)
	const MOTES: int = 46
	var boss_ref: Node = null            # 남은 시간을 읽는다
	var w: float = 2200.0
	var h: float = 320.0
	var _t: float = 0.0

	func _ready() -> void:
		material = Fx.material()

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var near: float = 0.5 if boss_ref == null or not is_instance_valid(boss_ref) else clampf(float(boss_ref.get("self_destruct_t")) / SELF_DESTRUCT_TIME, 0.0, 1.0)
		var on: float = smoothstep(0.0, 0.25, _t)
		var breath: float = 0.90 + 0.10 * sin(_t * TAU * 1.1)
		var line: float = on * breath
		var c: Color = RED
		# 줄 밑으로 스러지는 빛과, 바닥에서 올라오는 빛
		var ys: Array[float] = [0.0, 40.0, 150.0, h * 0.62, h]
		var cols: Array[float] = [0.34 * line, 0.17 * line, 0.05 * line, lerpf(0.05, 0.13, near) * on, lerpf(0.13, 0.34, near) * on]
		var pts := PackedVector2Array()
		var tones := PackedColorArray()
		var idx := PackedInt32Array()
		for i in ys.size():
			var tone := Color(1.0, lerpf(0.20, 0.30, float(i) / 4.0), 0.12, cols[i])
			pts.append_array(PackedVector2Array([Vector2(0.0, ys[i]), Vector2(w, ys[i])]))
			tones.append_array(PackedColorArray([tone, tone]))
			if i > 0:
				var o: int = i * 2
				idx.append_array(PackedInt32Array([o - 2, o - 1, o + 1, o - 2, o + 1, o]))
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, tones)
		Fx.thread(self, Vector2.ZERO, Vector2(w, 0.0), 22.0, Color(c.r, c.g + 0.08, c.b + 0.06, 0.90 * line), 2.5)
		# 바닥에 깔려 일렁이는 열기
		for i in 14:
			var u: float = fposmod(float(i) * 0.618, 1.0)
			var f: float = fposmod(_t * (0.24 + 0.08 * u) + u * 5.0, 1.0)
			var at := Vector2((float(i) + 0.5) * w / 14.0 + 30.0 * sin(_t * 0.7 + float(i) * 2.0), h - 14.0 - 96.0 * f)
			Fx.shape(self, FxRecipes.K_STEAM, at, Vector2(96.0 + 30.0 * f, 40.0 + 20.0 * f), Color(1.0, 0.32, 0.17, (0.10 + 0.22 * near) * sin(f * PI) * on), 0.2 + 0.6 * f, i * 4 + 3)
		# 떠오르는 불티. 줄에 닿기 전에 스러진다
		for i in MOTES:
			var a: float = fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
			var f: float = fposmod(_t * (0.20 + 0.22 * a) * (1.0 + 0.3 * near) + a * 7.0, 1.0)
			var at := Vector2((float(i) + 0.5) * w / float(MOTES) + 26.0 * sin(f * 5.0 + a * 6.0), h * (1.0 - 0.96 * f))
			Fx.shape(self, FxRecipes.K_CORE, at, Vector2.ONE * (1.3 + 1.7 * a), Color(1.0, 0.52, 0.24, 0.95 * sin(f * PI) * on))
