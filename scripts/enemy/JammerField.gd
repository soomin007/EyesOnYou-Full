class_name JammerField
extends Node2D

# 재머가 내보내는 전파. 안테나의 높이에서 수평으로 퍼지는 원을 방과 같은 눈으로 보고 그린다(Depth).
# 예전에는 반지름만 한 점선 원을 화면에 납작하게 그렸는데, 벽에 붙인 스티커처럼 보인다는 지적을 받았다(2026-12-28).
# 원의 뒤쪽 반은 사람의 뒤에, 앞쪽 반은 사람의 앞에 그린다. 벽에 닿기 전에 흐려진다.
#
# 이 원이 닿는 데까지가 재머가 신호를 막는 범위다. 덮개가 떨어진 배전함은 원이 지날 때마다 등이 켜지려다 꺼진다(CutRoom).

const EVERY: float = 1.25              # 안테나가 반 바퀴 돌 때마다 하나씩(JammerRig.TURN 의 반)
const FLY: float = 1.5                 # 원 하나가 범위의 끝까지 가는 시간
const HUE := Color(0.76, 0.40, 1.0)
const RIM: int = 60

var owner_ref: Enemy = null
var t: float = EVERY * 0.6
var _was: float = 0.0
var _front: Node2D = null

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_front = Fx.canvas(self, _draw_front, 12)

func radius() -> float:
	return owner_ref.jam_radius()

func _physics_process(delta: float) -> void:
	_was = t
	t += delta
	visible = not NightRules.on            # 어두운 방에서는 VEIL 이 그려 주던 것이 모두 사라지는 것으로 알 수 있다
	if visible:
		queue_redraw()
		_front.queue_redraw()

# 이번 틱에 원 하나가 at 을 지났는가.
func passes(at: Vector2) -> bool:
	var after: float = at.distance_to(global_position) / radius() * FLY
	return floorf((t - after) / EVERY) > floorf((_was - after) / EVERY)

func _draw() -> void:
	_rings(self, -1.0)

func _draw_front(ci: Node2D) -> void:
	_rings(ci, 1.0)

func _rings(ci: Node2D, side: float) -> void:
	var eye: Vector2 = Depth.eye(owner_ref) - global_position
	var far: float = radius()
	var first: float = fposmod(t, EVERY)
	while first < FLY:
		var u: float = first / FLY
		var power: float = 0.62 * smoothstep(0.0, 0.08, u) * pow(1.0 - u, 0.8)
		var pts := PackedVector2Array()
		var core := PackedColorArray()
		var haze := PackedColorArray()
		for i in RIM / 2 + 1:
			var a: float = PI * (0.5 - 0.5 * cos(PI * float(i) / float(RIM / 2)))      # 납작한 원의 양 끝은 급하게 휘므로 점을 촘촘히 둔다
			var z: float = sin(a) * far * u * side - ActorRig.ASIDE      # 재머는 한 걸음 뒤에 서 있다
			var air: float = power * (smoothstep(-130.0, -30.0, z) if side < 0.0 else smoothstep(230.0, 20.0, z))
			pts.append(Depth.seen(Vector2(cos(a) * far * u, JammerRig.BAR_Y), -z, eye))
			core.append(Color(HUE, air))
			haze.append(Color(HUE, air * 0.26))
		ci.draw_polyline_colors(pts, haze, 10.0, true)
		ci.draw_polyline_colors(pts, core, 2.2, true)
		first += EVERY
