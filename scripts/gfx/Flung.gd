class_name Flung
extends RefCounted

# 열차에 치인 몸이 튕겨 나가는 그림. 피해와 밀려나는 거리와 무적과 조작이 돌아오는 때는 부르는 쪽의 규칙 그대로이고, 여기서는 몸이
# 보이는 자리와 깊이와 도는 각도만 정한다. 요원(Player)과 적(ActorRig)이 함께 쓴다.
#
# 몸은 앞얼굴에 부딪혀 잠깐 실려 가다가 벽 쪽으로 튕겨 나가 구른다. 달리는 차체가 그 앞을 덮고 지나가고, 다 지나간 자리에는 몸이 벽 밑에
# 웅크려 있다가 일어서며 제 줄로 걸어 나온다. 조작이 돌아온 뒤에 누르는 것이 있으면 일어서는 그림이 그만큼 서두른다.
# 보이는 자리가 판정의 자리로 돌아오는 것은 차체가 몸을 가리고 있는 동안이라 화면에서는 보이지 않는다.

const CARRY: float = 0.08              # 앞얼굴에 실려 가는 시간
const LAND: float = 0.42               # 벽 밑에 떨어져 다 구른 때
const LIE: float = 0.20                # 웅크려 있는 시간
const RISE: float = 0.36               # 일어서는 시간
const HURRY: float = 0.13              # 누르는 것이 있을 때 일어서는 시간
const DEEP: float = 54.0               # 물러나는 깊이. 차체의 뒤 옆구리(36)와 벽(58) 사이이다
const HOP: float = 24.0                # 제자리에서 튕긴 적이 뜨는 높이. 요원은 판정이 정말로 뜬다
const SAG: float = 9.0                 # 공처럼 만 몸은 발이 들려 있으므로 이만큼 내려 바닥에서 구르게 한다
const AHEAD: Vector2 = Vector2(12.0, 24.0)      # 실려 가는 몸의 가운데와 앞얼굴 사이. 선 몸일 때와 누운 몸일 때이다
const BESIDE: float = 70.0             # 부딪힌 순간 앞얼굴이 몸을 이만큼 넘게 지나쳐 있었으면 옆구리에 부딪힌 것이라 실려 가지 않는다

var way: float = 1.0                   # 날아가는 쪽
var t: float = 0.0
var up: float = 0.0                    # 몸을 세운 정도(0~1)
var home: float = 0.0                  # 제 줄로 돌아온 정도(0~1)
var dead: bool = false                 # 쓰러진 적이면 일어서지 않는다
var over: int = 7                      # 실려 가는 동안 열차보다 앞에 그리는 차례
var _train: TrainArt = null
var _nose: float = 0.0                 # 부딪힌 순간 앞얼굴의 자리
var _speed: float = 2400.0             # 열차의 빠르기
var _gone: float = 0.3                 # 열차가 다 지나가는 때
var _carry: float = CARRY
var _off: float = 0.0                  # 실려 간 끝에 보이는 자리가 판정의 자리보다 앞선 거리
var _born: int = 0

# at 은 이번 틱에 열차의 원점이 있는 자리이다. 판정을 본 다음에 그림 노드를 옮기므로, 노드는 아직 지난 틱의 자리에 있다.
# x 는 부딪힌 순간 몸의 자리, speed 는 열차의 빠르기, pace 는 몸이 밀려나는 빠르기이다.
func _init(train: TrainArt, at: float, x: float, speed: float, pace: float) -> void:
	way = train.way()
	over = (train.get_parent() as CanvasItem).z_index + 1
	_train = train
	_nose = at + train.nose * way
	_speed = speed
	var past: float = maxf((_nose - x) * way, 0.0)      # 부딪힌 순간 앞얼굴이 몸을 지나친 거리. 남은 차체가 그만큼 짧다
	_gone = maxf(train.nose - train.tail - past, 0.0) / maxf(speed - pace, 1.0)
	if past > BESIDE:
		_carry = 0.0
	_born = Engine.get_physics_frames()

# 한 틱 나아간다. eager 는 지금 누르는 것이 있는가이다. 몸이 제 줄로 다 돌아오면 거짓을 돌려준다.
func step(delta: float, eager: bool) -> bool:
	if Engine.get_physics_frames() == _born:
		return true                    # 열차가 이번 틱에 이미 나아갔다. 여기서 또 나아가면 몸이 앞얼굴보다 한 틱 앞선다
	t += delta
	if dead:
		return true
	var rate: float = delta / (HURRY if eager else RISE)
	if eager or t > LAND + LIE:
		up = minf(up + rate, 1.0)
	if up > 0.0 and t > _gone + 0.02:
		home = minf(home + rate, 1.0)
	return home < 1.0

# 몸의 자리가 x 일 때 옆으로 비켜 보이는 거리. 물리 틱에 옮기는 몸은 틱마다의 앞얼굴을, 화면 프레임마다 옮기는 몸(live)은 화면에 보이는 앞얼굴을 따라간다.
func aside(x: float, live: bool = false) -> float:
	if _carry <= 0.0:
		return 0.0
	if t <= _carry:
		var nose: float = _train.shown() + _train.nose * way if live and is_instance_valid(_train) else _front()
		_off = nose + way * lerpf(AHEAD.x, AHEAD.y, t / _carry) - x
	return _off * (1.0 - smoothstep(0.0, 1.0, (t - _carry) / maxf(minf(_gone, 0.30) * 0.9 - _carry, 0.05)))

# 실려 가는 동안 앞얼굴을 타고 벽 쪽으로 미끄러진다. 놓여날 때에는 이미 차체의 뒤 옆구리보다 깊어서 차체에 가린다.
func deep() -> float:
	return DEEP * smoothstep(0.015, maxf(_carry, 0.05) + 0.01, t) * (1.0 - smoothstep(0.0, 1.0, home))

# 이번 틱에 앞얼굴이 있는 자리
func _front() -> float:
	return _nose + way * _speed * t

# 열차보다 앞에 그릴 때인가. eye 는 눈의 x 이다. 앞얼굴이 눈 쪽을 보고 있으면 실려 가는 몸이 그 앞에 있고, 등지고 있으면 몸의 뒤쪽이
# 차체의 옆면에 가린다. 놓여난 뒤에는 언제나 차체의 뒤에 있다.
func ahead(eye: float) -> bool:
	return t < _carry and (eye - _front()) * way > 0.0

func hop() -> float:
	var u: float = clampf(t / (LAND - 0.04), 0.0, 1.0)
	return HOP * 4.0 * u * (1.0 - u)

# 몸이 도는 각. face 는 몸이 보는 쪽이다. 평평한 앞얼굴이 온몸을 떠미는 동안 발은 바닥에 끌려 뒤처지므로, 몸은 날아가는 쪽으로
# 머리부터 넘어간다. 실려 가는 동안 빨리 돌고 바닥에 닿을 무렵 느려진다.
func spin(face: float) -> float:
	var u: float = clampf((t - 0.015) / (LAND - 0.015), 0.0, 1.0)
	return way * face * TAU * (1.0 - (1.0 - u) * (1.0 - u))

# 자세 셋의 몫. 앞얼굴에 부딪혀 팔다리가 젖혀진 몸, 공처럼 만 몸, 한쪽 무릎을 꿇고 바닥을 짚은 몸이다.
func struck() -> float:
	return smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(_carry, _carry + 0.08, t))

func tuck() -> float:
	return smoothstep(_carry, _carry + 0.08, t) * (1.0 - smoothstep(LAND - 0.05, LAND + 0.08, t))

func kneel() -> float:
	return smoothstep(LAND - 0.05, LAND + 0.08, t) * (1.0 - smoothstep(0.0, 1.0, up))
