class_name SentinelLeash
extends Node2D

# 천장에서 내려와 SENTINEL 의 등에 꽂힌 옛 VEIL 의 케이블. 방의 배전함에 달린 케이블(CutCable)과 같은 그림이고 같은 말을 한다. 속의 빛은 가끔 한 알씩 흐르다가,
# 큰 공격을 시킬 때는 빛이 뭉쳐 등으로 쏟아져 내려온다(BossSentinel.order_t). 빛이 등에 닿는 순간 보스의 눈이 보랏빛으로 바뀌고 몸이 어긋난다(HulkRig).
# 케이블의 위 끝은 천장의 레일에 걸려 보스를 늦게 따라간다. 그래서 돌진하면 케이블이 뒤로 눕는다. 판정은 없다.

const PAGE: String = "link"
const CEILING: float = -40.0
# 방의 케이블과 같은 값이다(CutCable). 거기서 가져다 쓰면 이 파일이 스테이지의 묶음에 끌려 들어가므로 따로 적는다(tools/load_order.py)
const VIOLET: Color = Color(0.66, 0.34, 1.0)
const PACE: float = 560.0
const GAP: float = 330.0
const BLOOM: float = 17.0
const CORE: Dictionary = {"own": Color(0.05, 0.05, 0.06)}
const SHOWN: float = 520.0               # 등에서 이만큼까지만 빛을 셈한다
const STEPS: int = 18
const SLACK: float = 1250.0              # 쓰러진 다음 케이블이 천장으로 감겨 올라가는 빠르기

var boss: BossSentinel = null
var _rail: float = NAN                   # 케이블의 위 끝(x)
var _mid: float = 0.0                    # 가운데가 휘는 자리(x). 용수철처럼 늦게 따라온다
var _mid_v: float = 0.0
var _run: float = 0.0
var _rush: float = 0.0
var _dim: float = 0.0                    # 누워 있는 동안 빛이 물러난 거리
var _loose: float = -1.0                 # 빠진 뒤 지난 시간
var _end: Vector2 = Vector2.ZERO
var _body: MeshInstance2D = null
var _light: MeshInstance2D = null
var _flow: ShaderMaterial = null

static func able() -> bool:
	return HulkRig.able() and BakedDevice.here(PAGE)

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_body = BakedDevice.blank(self, 0, "Cable")
	_light = BakedDevice.blank(self, 0, "Flow")
	_flow = BakedDevice.material_of(PAGE).duplicate() as ShaderMaterial
	var tone: Color = VIOLET.srgb_to_linear()
	_flow.set_shader_parameter("flow_col", Vector4(tone.r, tone.g, tone.b, 0.55))
	_light.material = _flow
	boss.killed.connect(_let_go)

# 보스가 터졌다. 끝이 빠져 천장으로 감겨 올라간다
func _let_go(_at: Vector2) -> void:
	if _loose >= 0.0 or not is_inside_tree():
		return
	_end = boss.global_position + _back()
	_loose = 0.0
	reparent.call_deferred(boss.get_parent())

func _back() -> Vector2:
	var rig := boss.visual as HulkRig
	return rig.back_at() if rig != null else Vector2(0.0, -60.0)

func _process(delta: float) -> void:
	var from := Vector2.ZERO              # 이 노드의 자리(월드)
	if _loose < 0.0:
		if not is_instance_valid(boss) or boss.dead:
			return
		from = boss.global_position
		_end = from + _back()
	else:
		_loose += delta
		from = global_position
		_end += Vector2(sin(_loose * 9.0) * 130.0, 260.0 * maxf(0.0, 0.16 - _loose) * 10.0 - SLACK * smoothstep(0.10, 0.45, _loose)) * delta
		if _end.y < _view_top() - 60.0:
			queue_free()
			return
	if is_nan(_rail):
		_rail = _end.x
		_mid = _end.x
	_rail = lerpf(_rail, _end.x, 1.0 - exp(-1.5 * delta))
	_rail = clampf(_rail, _end.x - 300.0, _end.x + 300.0)
	_mid_v += (70.0 * (_end.x - _mid) - 9.0 * _mid_v) * minf(delta, 0.033)
	_mid += _mid_v * minf(delta, 0.033)
	_mid = clampf(_mid, _end.x - 220.0, _end.x + 220.0)
	_string(from)
	_shine(delta)

func _view_top() -> float:
	var cam: Camera2D = get_viewport().get_camera_2d()
	return cam.get_screen_center_position().y - get_viewport_rect().size.y * 0.5 / maxf(cam.zoom.y, 0.01) if cam != null else CEILING

# 등에서 천장까지 휘어 오르는 줄. 화면 위로 벗어난 데는 만들지 않는다. 줄의 좌표는 이 노드 기준이다
func _string(from: Vector2) -> void:
	var a: Vector2 = _end - from
	var top := Vector2(_rail, CEILING) - from
	var tall: float = maxf(a.y - top.y, 40.0)
	var c1: Vector2 = a + Vector2((_mid - _end.x) * 0.25, -minf(120.0, tall * 0.3))
	var c2 := Vector2(_mid - from.x, a.y - tall * 0.55)
	var cut: float = _view_top() - from.y - 40.0
	var pts := PackedVector2Array()
	for i in STEPS + 1:
		var u: float = float(i) / float(STEPS)
		u = u * u * 0.6 + u * 0.4             # 등에 가까운 데를 촘촘히
		var p: Vector2 = a.bezier_interpolate(c1, c2, top, u)
		pts.append(p)
		if p.y < cut:
			break
	if pts.size() < 2:
		_body.mesh = null
		_light.mesh = null
		return
	BakedDevice.new().ribbon("cable", pts, 0.0, CORE).into(_body)
	# 빛의 자리는 등에서 잰 거리에 음수를 붙인 값이다. 그래서 값이 커지는 쪽이 등이다
	BakedDevice.new().aura(pts, BLOOM, 0.0, -1.0).ribbon("cable", pts, 0.0, {"kind": BakedDevice.Kind.FLOW, "start": 0.0, "way": -1.0}).into(_light)

func _shine(delta: float) -> void:
	var order: float = boss.order_t if _loose < 0.0 else -1.0
	var waking: bool = _loose < 0.0 and boss.intro_hold and boss.waking in [1, 2]      # 등장 장면에서 옛 VEIL 이 깨우는 동안
	var lying: bool = _loose >= 0.0 or boss.down != 0
	_rush = 1.0 if order >= 0.0 else move_toward(_rush, 1.0 if waking else 0.0, delta * 2.5)
	_dim = _dim + 900.0 * delta if lying else maxf(0.0, _dim - 700.0 * delta)
	_run += PACE * (1.0 + 0.9 * _rush) * delta
	var tip: float = 1000000.0
	var head: float = 0.0
	if order >= 0.0 and order < HulkRig.ORDER_T:
		tip = lerpf(-SHOWN, 0.0, order / HulkRig.ORDER_T)
		head = 1.0
	elif _dim > 0.0:
		tip = -_dim
	_flow.set_shader_parameter("flow", Vector4(fmod(_run, GAP), _rush, 0.62 + 0.75 * _rush, head))
	_flow.set_shader_parameter("flow_span", Vector2(-1000000.0, tip))
