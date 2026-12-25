class_name FinalWork
extends Node2D

# 보스가 실로 부리는 장치의 바탕. 장치 다섯(FinalSteam, FinalGun, FinalTrain, FinalSpark, FinalWeight)이 물려받는다.
# 보스의 손이 실을 당기면 빛이 매듭으로 흐르고(PULSE), 장치가 움직이고(ACT), 잦아든다(EASE). 그동안 매듭이 열려 있다.
# 매듭이 끊기면 VEIL 이 실을 이어받는다(TAKEN). 되찾으려고 뻗은 손이 장치를 쥐면 그 장치가 손을 친다(STRIKE).
#
# 층마다 장치가 하나다. 장치를 피해 간 층에서 곧장 쏘면 그 장치의 매듭이 맞는다.
#   증기  바닥의 기둥 사이, 벽의 밸브         열차  아래 발코니, 벽 앞의 신호함
#   방전  위 발코니, 벽의 변압기             포탑  맨 위 발판, 벽의 포탑
#   추    바닥, 내려온 추의 옆면

enum S { REST, PULSE, ACT, EASE, TAKEN, STRIKE }

const FLOW: float = 0.55                 # 당긴 손에서 매듭까지 빛이 흐르는 시간. 이때부터 매듭이 열린다
const VIOLET: Color = Color(0.72, 0.42, 1.0)
const CYAN: Color = Color(0.40, 0.88, 1.0)

var stage: FinalStage = null
var side: int = -1                       # 이번에 부리는 쪽. -1 은 왼쪽, 1 은 오른쪽
var st: int = S.REST
var t: float = 0.0                       # 지금 하는 일에 들어선 뒤로 흐른 시간
var hand: FinalHand = null               # 실을 쥔 손
var knot: FinalKnot = null               # 실이 묶인 매듭
var hits_to_cut: int = 2
var lead: float = 1.2                    # 당긴 뒤 장치가 움직이기까지
var span: float = 1.8                    # 움직이는 시간
var tail: float = 0.8                    # 잦아드는 시간. 매듭은 아직 열려 있다
var bite: float = 0.35                   # 손이 장치를 쥔 뒤 장치가 치기까지
var after: float = 0.55                  # 친 다음 장치가 쉬기까지
var _bitten: bool = false

# ─── 장치마다 다른 것 ───

func build() -> void:
	pass

func knot_of(_which: int) -> FinalKnot:
	return null

# 손이 당겼다.
func on_pull() -> void:
	pass

# 예고. k 는 0 에서 1 로 간다.
func warn(_k: float, _delta: float) -> void:
	pass

func go() -> void:
	pass

func act(_delta: float) -> void:
	pass

# 움직임을 멈춘다. 때가 되어 멈출 때도, 매듭이 끊겨 멈출 때도 부른다.
func halt() -> void:
	pass

func wane(_delta: float) -> void:
	pass

# 쉬는 동안. 싸움이 갑자기 멎어도 뿜던 김과 흐르던 전기는 여기서 마저 잦아든다.
func settle(_delta: float) -> void:
	pass

# 되찾으려는 손이 짚을 자리.
func grab() -> Vector2:
	return Vector2(640.0, FinalStage.FLOOR)

# 이어받은 장치가 손을 치기 시작한다. bite 초 뒤에 land 가 불린다.
func turn_on_hand(_h: FinalHand) -> void:
	pass

func land(_h: FinalHand) -> void:
	pass

# 손이 부러진 다음에 할 일.
func after_bite() -> void:
	pass

# VEIL 이 셋째 장에서 이 장치로 at 을 친다. 칠 수 없는 자리면 false 를 준다.
func fire_at(_at: Vector2) -> bool:
	return false

# ─── 차례 ───

func setup(s: FinalStage) -> void:
	stage = s
	build()

func busy() -> bool:
	return st != S.REST

# 매듭에 실의 빛이 닿은 정도(0~1). 실을 그리는 쪽이 읽는다.
func flow() -> float:
	match st:
		S.PULSE:
			return clampf(t / FLOW, 0.0, 1.0)
		S.ACT, S.TAKEN, S.STRIKE:
			return 1.0
		S.EASE:
			return 1.0 - clampf(t / tail, 0.0, 1.0)
	return 0.0

func pull(h: FinalHand, which: int, hits: int) -> void:
	hand = h
	side = which
	hits_to_cut = hits
	st = S.PULSE
	t = 0.0
	knot = knot_of(which)
	_bitten = false
	on_pull()

func _physics_process(delta: float) -> void:
	if stage == null or stage.falling:
		return
	if st == S.REST:
		settle(delta)
		return
	t += delta
	match st:
		S.PULSE:
			if t >= FLOW and not knot.open:
				knot.tie(hits_to_cut)
				if not knot.cut.is_connected(_on_cut):
					knot.cut.connect(_on_cut)
				SfxPlayer.play_at("letter_pluck", knot.global_position, 4.0, 1.0)
			warn(clampf(t / lead, 0.0, 1.0), delta)
			if t >= lead:
				st = S.ACT
				t = 0.0
				go()
		S.ACT:
			act(delta)
			if t >= span:
				halt()
				st = S.EASE
				t = 0.0
		S.EASE:
			wane(delta)
			if t >= tail:
				_let_go()
		S.TAKEN:
			wane(delta)
			if hand.act == FinalHand.Act.GRIP and ready_to_bite():
				st = S.STRIKE
				t = 0.0
				turn_on_hand(hand)
		S.STRIKE:
			wane(delta)
			if not _bitten and t >= bite:
				_bitten = true
				land(hand)
				stage.boss.bitten(hand, self)
			if t >= bite + after:
				_rest()

# 손이 쥐었을 때 장치가 칠 채비가 되었는가. 달리는 열차는 다 지나간 다음에야 다시 부를 수 있다.
func ready_to_bite() -> bool:
	return true

func _on_cut() -> void:
	if not (st in [S.PULSE, S.ACT, S.EASE]):
		return
	halt()
	st = S.TAKEN
	t = 0.0
	stage.on_cut(self)

# 보스가 실을 놓았다. 장치는 하던 일을 마치고 쉰다.
func _let_go() -> void:
	knot.loose()
	if hand != null:
		hand.slack()
	_rest()

func _rest() -> void:
	st = S.REST
	t = 0.0
	hand = null

# 장이 바뀌거나 보스가 쓰러져 싸움이 멎었다.
func drop() -> void:
	if st == S.REST:
		return
	halt()
	if knot != null:
		knot.loose()
	_rest()
