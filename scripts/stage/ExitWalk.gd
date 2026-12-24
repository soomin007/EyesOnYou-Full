class_name ExitWalk
extends RefCounted

# 출구에 닿은 요원이 문 안으로 들어가 계단을 오른다. 닿은 순간 판은 끝났으므로 조작과 판정은 없고, 요원의 몸(Player._physics_process)이
# 매 틱 step 을 불러 제 몸을 맡긴다. 문은 방과 함께 구운 그림이다(tools/bake/Devices.gd 의 exit_door). 요원을 그 원근대로 줄이며 뒤로 물리고
# (Depth), 문설주에 가리는 만큼 오려 내면(Player.slot) 문 뒤로 돌아 들어간 것으로 보인다.
#
# 옆에서 본 그림이라 등을 돌리는 자세가 없다. 그래서 멈춰 서지 않고, 달려온 걸음 그대로 비스듬히 문턱을 넘어 오른쪽 계단으로 올라간다.

const HALF: float = 30.0                 # 문구멍의 반너비
const FRONT: float = 14.0                # 문설주의 앞면과 뒷면이 게임 면에서 떨어진 거리
const REAR: float = 36.0
const LEAF: float = 22.6                 # 왼쪽으로 밀려 들어간 문짝의 끝. 가운데에서 잰다
const LEAF_AT: float = 40.0
const DEEP: float = 92.0                 # 계단의 가운데
const CROSS: float = 30.0                # 이만큼 가는 사이에 계단 앞까지 들어간다
const STAIR: float = -11.0               # 첫 층계의 앞. 문 가운데에서 잰다
const RISE: float = 0.826                # 층계의 높이를 너비로 나눈 것
const RUN: float = 240.0
const CLIMB: float = 185.0
const WAIT: float = 0.55                 # 떨어지는 중이면 발이 닿기를 이만큼까지 기다린다
const GLOW := Color(1.0, 0.88, 0.70)     # 계단참의 벽등이 몸을 물들이는 색

var inside: bool = false                 # 문턱에 발을 들였는가
var gone: bool = false                   # 문설주 뒤로 다 가려졌는가
var spent: float = 0.0                   # 문턱을 넘기까지 걸린 시간
var risen: float = 0.0                   # 계단을 오른 높이
var _p: Player
var _x: float
var _foot: float
var _rise: float = RISE
var _went: float = 0.0
var _floor: float = 0.0

# door 는 문의 가운데 아래(발을 딛는 자리)다.
static func lead(p: Player, door: Vector2) -> ExitWalk:
	var w := ExitWalk.new()
	w._p = p
	w._x = door.x
	w._foot = door.y
	if not StageProps.exit_has_stairs():
		w._rise = 0.0
	p.leaving = w
	return w

# 문턱을 넘을 때까지 기다린다. 발판 밑에서 닿았거나 해서 문까지 갈 수 없으면 WAIT 만 기다린다. 그사이에 방이 없어졌으면 false 를 준다.
func until_inside(host: Node) -> bool:
	while not inside and spent < WAIT:
		await host.get_tree().physics_frame
		if not host.is_inside_tree() or not is_instance_valid(_p):
			return false
	return true

func step(dt: float) -> void:
	if inside:
		_enter(dt)
		return
	spent += dt
	# 문 앞까지. 문 왼쪽에서 왔으면 그대로 달려 들어가고, 오른쪽에서 왔으면 문 앞에서 돌아선다.
	var to: float = clampf(_p.global_position.x, _x - 16.0, _x + 2.0) - _p.global_position.x
	var on: bool = _p.is_on_floor()
	if on and absf(to) < 0.5 and absf(_p.global_position.y - _foot) < 40.0:
		inside = true
		_floor = _p.global_position.y
		_p.facing = 1
		_enter(dt)
		return
	if absf(to) > 0.5:
		_p.facing = 1 if to > 0.0 else -1
	_p.velocity.x = clampf(to / dt, -RUN, RUN)
	_p.fall(dt)
	_p.move_and_slide()

func _enter(dt: float) -> void:
	var k: float = smoothstep(0.0, CROSS, _went)
	var fast: float = lerpf(RUN, CLIMB, k)
	_went += fast * dt
	_p.velocity = Vector2(fast, 0.0)
	_p.inward = DEEP * smoothstep(0.0, CROSS, _went)
	_p.lit_by = Color.WHITE.lerp(GLOW, k)
	var x: float = _p.global_position.x + fast * dt
	risen = maxf(0.0, x - _x - STAIR) * _rise * smoothstep(0.0, CROSS, _went)
	_p.global_position = Vector2(x, _floor - risen)
	var from: Vector2 = Depth.eye(_p)
	var hole: Vector2 = Depth.gap(_x - HALF, _x + HALF, FRONT, REAR, from)
	hole.x = maxf(hole.x, lerpf(_x - LEAF, from.x, Depth.pull(LEAF_AT)))
	_p.slot = hole if _p.inward > FRONT else Player.OPEN
	gone = Depth.seen(_p.global_position, _p.inward, from).x - 16.0 > hole.y
	if gone:
		_p.visual.visible = false
		_p.velocity = Vector2.ZERO
