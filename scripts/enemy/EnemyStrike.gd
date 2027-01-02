class_name EnemyStrike
extends RefCounted

# 붙은 요원을 총의 개머리로 친다(docs/design/fun_pass.md). 요원이 붙은 적을 개머리로 치는 것(CloseHit)과 짝이 되는 동작이다.
#
# 전에는 몸이 36px 안에 들기만 해도 요원이 다쳤다. 적을 치려고 다가서면 치기도 전에 다치니, 가까이 가라고 만든 공격이 벌이 됐다
# (2026-12-31 사용자 "근접 공격을 할 만큼 바짝 붙으면 이미 충돌 피해를 입어"). 이제 몸은 겹쳐도 아무 일이 없고, 다치는 것은 적이 총을 들었다가 내지를 때뿐이다.
#   예고      걸음을 멈추고 총을 거꾸로 쥐어 머리 위로 치켜든다. 윗몸이 젖혀지고 몸이 서서히 붉어진다. VEIL 의 윤곽도 쏠 때처럼 바뀐다
#   치기      들기 시작할 때 보던 쪽으로만 내리친다. 개머리가 지나간 자리가 잠깐 남는다(SwingTrail). 등 뒤로 지나간 요원은 맞지 않는다
#   거두기    내지른 다음에는 숨을 고르느라 아무것도 하지 못한다(PatrolBehavior.State.RECOVERING). 요원이 칠 때다
#   피하기    물러서거나, 대시로 지나가거나(아슬아슬하게 피한 것으로 친다), 뛰어넘거나, 먼저 쳐서 끊는다
#   차례      달려들기와 한 차례를 나눠 쓴다(EnemyTurns). 여럿이 둘러싸도 한 번에 하나만 치고, 다음 사람은 잠깐 뒤에 든다
# 달려들던 경비도 요원의 앞에 오면 이 동작으로 끝난다. 그때는 붉게 깜빡인 것이 예고이므로 바로 내지른다.

const NEAR: float = 46.0            # 요원이 이만큼 안에 들면 총을 든다. 요원이 칠 수 있는 거리(CloseHit.AHEAD)와 같다
const HIGH: float = 40.0            # 위아래로 이만큼까지
const REACH: float = 50.0           # 내지른 개머리가 닿는 거리
const BEHIND: float = 14.0          # 몸이 겹쳐 조금 뒤에 있는 요원까지는 맞는다
const WIND: float = 0.55            # 드는 시간. 보고 물러설 수 있어야 한다. 0.40초일 때는 무엇을 하는지 알아보기 전에 맞았다
const HARD_WIND: float = 0.65       # 조준병과 정예
const STORY_WIND: float = 0.25      # "견습 요원"에서는 이만큼 더 오래 든다
const BLOW: float = 0.22            # 내리치는 시간. 이 동안 앞에 있으면 맞는다
const LAND: float = SwingTrail.LAND      # 그 가운데 머리 위의 개머리가 앞에 닿기까지. 그 전에는 맞지 않는다
const REST: float = 0.70            # 거두고 숨을 고르는 시간
const AGAIN: float = 1.40           # 한 번 내지른 다음 다시 들기까지
const CUT: float = 0.60             # 들다가 끊기면 이만큼 뒤에 다시 든다
const RUSH_FROM: float = 62.0       # 달려들던 경비가 이만큼 앞에서 내지르기 시작한다. 팔을 뻗는 동안에도 앞으로 나간다
const SLOW: float = 1500.0          # 그때 멈추는 빠르기(px/s²)
const STEP: float = 160.0           # 서 있다가 칠 때 앞발을 내디디는 빠르기. 8px 쯤 나간다. 이미 붙어 있으면 내디디지 않는다
const CLOSE: float = 40.0
const DAMAGE: int = 1
const CHEST := Vector2(0.0, -30.0)
const HEAT := Color(1.42, 0.74, 0.64)      # 드는 동안 서서히 이 색이 된다. 깜빡이지 않는다

var e: Enemy = null
var winding: bool = false           # 총을 들고 있다. 그림(GuardRig)이 읽는다
var swinging: bool = false          # 내지르고 있다
var rushed: bool = false            # 달려들던 끝에 내지르는 것이다
var cd: float = 0.0
var _t: float = 0.0
var _met: bool = false              # 이번에 내지른 것이 요원에게 닿았다. 맞았든 흘려보냈든 한 번만 센다

func _init(owner: Enemy) -> void:
	e = owner

# 지금 총을 들 수 있는가
func ready(p: Node2D) -> bool:
	return cd <= 0.0 and not e.harmless and not NightRules.on and e.is_on_floor() and e.on_screen() and _within(p, NEAR, NEAR) and EnemyTurns.may_rush(e)

func begin(p: Node2D) -> void:
	winding = true
	swinging = false
	rushed = false
	e.dir = e.dir_to(p)
	e.velocity.x = 0.0
	_t = wind_time()

func wind_time() -> float:
	return (HARD_WIND if e.ace or e.elite else WIND) + (STORY_WIND if GameState.story_mode else 0.0)

# 달려들던 경비의 앞에 요원이 있는가. 그러면 달리던 기세로 내지른다.
func meets(p: Node2D) -> bool:
	return p != null and not e.harmless and _within(p, RUSH_FROM, BEHIND)

func burst() -> void:
	rushed = true
	_swing()

# 한 틱. 내지르기까지 끝나면 참이다.
func tick(delta: float, p: Node2D) -> bool:
	_t -= delta
	if winding:
		e.velocity.x = 0.0
		e.blink(true, Color.WHITE.lerp(HEAT, clampf(1.0 - _t / wind_time(), 0.0, 1.0)))
		if _t <= 0.0:
			e.untint()
			_swing()
			if p != null and absf(p.global_position.x - e.global_position.x) > CLOSE and not e.cliff_ahead():
				e.velocity.x = float(e.dir) * STEP
		return false
	e.velocity.x = 0.0 if e.cliff_ahead() else move_toward(e.velocity.x, 0.0, SLOW * delta)
	if not _met and _t <= BLOW - LAND * 0.8 and p != null and p.has_method("take_hit") and _within(p, REACH, BEHIND):
		_met = true
		p.call("take_hit", DAMAGE, true, e.title())
	if _t > 0.0:
		return false
	swinging = false
	return true

func _swing() -> void:
	winding = false
	swinging = true
	_met = false
	_t = BLOW
	cd = AGAIN
	EnemyTurns.struck()
	SfxPlayer.play("takedown_rush")          # 언제나 요원의 바로 앞이라 거리를 셈하지 않는다

# 맞거나 눈이 부셔서 하던 것이 끊겼다.
func drop() -> void:
	if winding:
		e.untint()
		cd = maxf(cd, CUT)
	winding = false
	swinging = false

# 요원이 보는 쪽으로 ahead, 등 쪽으로 behind 안에 있고 사이가 트여 있는가
func _within(p: Node2D, ahead: float, behind: float) -> bool:
	if p.get("hiding") == true:      # 벽 속으로 물러나 있어 손이 닿지 않는다
		return false
	var to: Vector2 = p.global_position - e.global_position
	var fore: float = to.x * float(e.dir)
	return fore <= ahead and fore >= -behind and absf(to.y) <= HIGH and e.is_clear(e.global_position + CHEST, p.global_position + CHEST)
