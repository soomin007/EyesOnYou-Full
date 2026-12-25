class_name DrillRig
extends SentinelRig

# 부서져 가는 SENTINEL 의 겉모습. 보스의 생김새는 이 파일만 안다. 새 몸을 씌울 때는 부모를 바꾸고 아래의 것을 그 몸에 맞춘다.
# 맞는 자리와 내려치는 자리의 너비는 DrillBoss.BODY 가 맡는다.
#   FULL          그려지는 몸의 너비와 높이. 하역장의 문틈이 여기서 나온다
#   slant_to      장치에 걸렸을 때 몸이 기울 각도
#   wear(n)       지금까지 n 번 부서졌다. 갑옷과 눈빛의 단계(BossSentinel.phase)를 돌려준다
#   torn_at(i)    i 번째로 부서지는 부품이 붙어 있는 자리. 몸의 가운데에서 잰다
#   torn_turn(i)  그 부품의 각도
#   lens(phase)   눈빛의 색
#   scrap()       떨어져 나간 부품의 그림. 원점은 그 한가운데다
#
# 지금의 몸은 본편의 부품 그대로다. 떨어져 나간 고리의 뼈만 숨기고, 고리를 밀던 유압 통은 그루터기로 남긴다.

const FULL: Vector2 = Vector2(150.0, 150.0)
const ORDER: Array[int] = [0, 2, 1, 3]   # 고리가 떨어지는 차례. 마주 보는 것부터 떨어져야 멀리서도 달라 보인다
const TIER: Array[int] = [1, 1, 2, 2, 3]

var slant_to: float = 0.0
var _broken: int = 0
var _slant: float = 0.0
var _spin: float = 0.0

func wear(n: int) -> int:
	_broken = clampi(n, 0, ORDER.size())
	return TIER[_broken]

func torn_turn(i: int) -> float:
	return PI * 0.25 + PI * 0.5 * float(ORDER[i]) + _spin + _slant

func torn_at(i: int) -> Vector2:
	var a: float = torn_turn(i)
	return Vector2(sin(a), -cos(a)) * (RING_IN + RING_OUT) * 0.5

static func lens(phase: int) -> Color:
	return LENS[clampi(phase - 1, 0, 2)]

static func scrap() -> BakedProp:
	var mid: float = (RING_IN + RING_OUT) * 0.5
	return BakedProp.make("sentinel", "drill_shard", func(p: MachinePainter) -> void: p.put("seg0", 0, Vector2(0.0, mid), 0.0), 40.0)

func _pose(dt: float) -> void:
	_slant = ease_to(_slant, slant_to, 14.0, dt)
	super(dt)

func _place(at: Vector2, ang: float) -> void:
	_spin = ang * 1.3 + _ring + sin(clock * 0.62) * 0.11
	super(at, ang + _slant)
	for i in _broken:
		hide_bone(SEG + ORDER[i])
