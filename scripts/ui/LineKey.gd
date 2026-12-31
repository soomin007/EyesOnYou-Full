class_name LineKey
extends RefCounted

# 말을 한 줄씩 넘기는 글쇠. 누르면 한 줄이 넘어가고, 누르고 있으면 줄이 빠르게 지나간다. 쯔꾸르 게임의 대화창과 같다
# (2026-12-31 사용자 "아예 다 넘기는 게 아니라 그 줄만 빠르게빠르게"). 한꺼번에 다 넘기는 글쇠는 여기에 두지 않는다.
# 대화창이 뜨기 전부터 눌려 있던 것은 세지 않는다. 뛰던 손 때문에 첫 줄이 날아가지 않게 하려는 것이다.

const KEYS: Array[StringName] = [&"ui_skip", &"ui_accept", &"jump"]
const HOLD: float = 0.35          # 이만큼 누르고 있으면 빠르게 지나가기 시작한다
const EACH: float = 0.10          # 그때 한 번 넘기는 사이

var touch: bool = false           # 터치의 "다음" 단추를 누르고 있다
var _t: float = -1.0              # 누르고 있은 시간. 0 보다 작으면 누르지 않았다

# 매 프레임 부른다. 지금 한 번 넘겨야 하면 참을 준다.
func tick(delta: float) -> bool:
	if KEYS.any(func(k: StringName) -> bool: return Input.is_action_just_pressed(k)) or (touch and _t < 0.0):
		_t = 0.0
		return true
	if _t < 0.0:
		return false
	if not touch and not KEYS.any(func(k: StringName) -> bool: return Input.is_action_pressed(k)):
		_t = -1.0
		return false
	_t += delta
	if _t < HOLD:
		return false
	_t -= EACH
	return true
