class_name LightsOut
extends RefCounted

# 불이 꺼진 방의 규칙. 적의 눈(EnemySenses)과 VEIL 의 표시(VeilSight), 방과 인물의 셰이더가 여기 적힌 값을 함께 본다.
# 장면의 차례(언제 꺼지고 VEIL 이 언제 그려 주는가)는 scripts/stage/StageDark.gd 가 맡는다.
#
#   적은 바로 앞의 부채꼴 안에 들어온 요원만 본다. 부채꼴은 VEIL 이 화면에 그려 준다.
#   요원이 총을 쏘면 총구의 불빛에 1초 동안 모습이 드러난다. 그동안은 불이 켜져 있을 때와 같다.
#   싸우던 적도 멀어진 요원을 잠깐 못 보면 놓친다. 그래서 쏘고 나서 자리를 옮기면 다시 숨을 수 있다.
#
# 빛과 어둠을 둘로 딱 가른 것은 Mark of the Ninja 를 따랐다. 얼마나 어두운지를 재게 하면 화면만 보고는 숨었는지 알 수 없다.

const SEE: float = 240.0             # 어둠 속에서 적이 앞을 보는 거리
const SLOPE: float = 0.52            # 그 부채꼴이 위아래로 벌어지는 정도(앞으로 1 갈 때)
const TOUCH: float = 62.0            # 이만큼 붙으면 어느 쪽에 있든 안다
const KNOWN: float = 300.0           # 이미 싸우고 있는 적이 요원을 놓치지 않는 거리
const FLASH: float = 1.0             # 총구의 불빛에 드러나 있는 시간
const LOSE: float = 1.6              # 이만큼 보이지 않으면 놓친다

static var on: bool = false          # 불이 꺼졌는가
static var lit: bool = false         # 어둠 속의 빛에 들어서 있는가. 등과 손전등이 있는 방(NightRules)만 쓴다
static var see: float = SEE          # 지금 방의 값. 그 방은 거리를 따로 정한다
static var touch: float = TOUCH
static var known: float = KNOWN
static var dark: float = 0.0         # 눈에 보이는 어두움(0~1). 셰이더의 lights_out 과 같은 값이다
static var flash_t: float = 0.0      # 요원의 모습이 드러나 있는 남은 시간
static var caught: bool = false      # 총구의 불빛을 본 적이 요원을 알아챘는가. 한 번 켜지면 방을 떠날 때까지 남는다
static var wave_at: Vector2 = Vector2.ZERO
static var wave_r: float = INF       # VEIL 이 훑어 나간 반지름. 이 밖은 아직 그려지지 않았다

static func reset() -> void:
	on = false
	lit = false
	see = SEE
	touch = TOUCH
	known = KNOWN
	flash_t = 0.0
	caught = false
	wave_r = INF
	show(0.0)

static func show(how_dark: float) -> void:
	dark = how_dark
	RenderingServer.global_shader_parameter_set("lights_out", how_dark)

# 요원이 총을 쏘았다.
static func flash() -> void:
	if on:
		flash_t = FLASH

# 어둠에 숨어 있는가. 불이 켜져 있거나, 총구의 불빛에 드러났거나, 빛 속에 섰으면 아니다.
static func hides() -> bool:
	return on and flash_t <= 0.0 and not lit

# 이 거리에서 요원이 보이는가. 이미 요원을 알고 있는 적과 늘 요원을 아는 종류(저격수, 드론)가 묻는다.
static func reveals(from: Vector2, at: Vector2) -> bool:
	return not hides() or from.distance_to(at) <= known

# 아직 모르는 적의 눈에 요원이 들어왔는가. way 는 바라보는 쪽(-1 이나 1)이고, dim 은 그 적이 어둠을 보는 거리다.
static func in_view(eye: Vector2, way: int, at: Vector2, dim: float) -> bool:
	return eye.distance_to(at) <= touch or in_fan(eye, way, at, dim)

# 바라보는 쪽으로 far 만큼 뻗은 부채꼴에 들었는가.
static func in_fan(eye: Vector2, way: int, at: Vector2, far: float) -> bool:
	var d: Vector2 = at - eye
	var ahead: float = d.x * float(way)
	return ahead > 0.0 and d.length() <= far and absf(d.y) <= ahead * SLOPE

# VEIL 이 이 자리까지 훑었는가.
static func drawn(at: Vector2) -> bool:
	return not on or wave_at.distance_to(at) <= wave_r
