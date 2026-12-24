class_name NightShield
extends ShieldBehavior

# 어두운 방의 방패병(docs/design/dark_rooms.md 의 격리 병동). 총알이 방패에 튕기면 등이 깨질 때만큼 큰 소리가 난다.
# 막아 낸 총알이 자폭병을 제 앞으로 부르는 셈이다. 폭발은 방패로 막지 못한다.
# 자폭병이 그 소리를 들었으면 방패를 세운 채 그 자리에서 버틴다. 들을 자폭병이 없으면 밝은 방에서처럼 다가와 밀친다.

const CLANG: float = NightRules.HEAR_LAMP      # 튕기는 소리가 가는 거리
const BRACE: float = 1.7                       # 버티고 서 있는 시간

var _brace: float = 0.0

func tick(delta: float) -> void:
	_brace = maxf(0.0, _brace - delta)
	super(delta)

func _tick_guard(delta: float, p: Node2D) -> void:
	if _brace > 0.0 and e.senses.engaged() and p != null and not NightRules.bright():
		_face(p)
		e.velocity.x = 0.0
		stride = 0.0
		return
	super(delta, p)

func blocks_hit(from_dir: int) -> bool:
	if not super(from_dir):
		return false
	if from_dir != 0 and (NightRules.stage.blasts as NightBlasts).clang(e):
		_brace = BRACE
	return true

# 이쪽에서 쏘면 방패에 막히는가. way 는 총알이 날아갈 쪽이다.
func covers(way: int) -> bool:
	return way * e.dir < 0 and state != State.OPEN
