class_name OldVeilFace
extends Control

# 버려진 옛 VEIL 의 얼굴. 대화 창과 브리핑과 지도에서 "?" 가 말할 때 뜬다. 지금의 VEIL(VeilFace)과 짝이라 부르는 법이 같다.
# 최종 보스가 뒤집어쓴 두건(gfx/Shroud.gd)을 그린다. 솔기가 터지기 전의 모습이라 한쪽 눈만 타고 다른 눈은 꺼져 간다.
# 천장에 매단 케이블은 그리지 않고 정수리를 둥글게 오므린다. 보스를 아직 못 본 사람은 그것이 무엇인지 알 수 없어서 흉하게만 보였다(2027-01-01 지적).
# 아직 모습을 드러내지 않았을 때(masked)는 두 눈이 꺼진 채, 뒤에서 오는 빛에 두건의 윤곽만 보인다.
# 말할 때 흔들리거나 번쩍이지 않는다. 눈이 조금 더 타고, 천천히 감았다 뜰 뿐이다.

const TO_TEXT: Vector2 = Vector2(0.62, 0.16)             # 말이 적히는 쪽
const TO_YOU: Vector2 = Vector2(0.10, 0.10)              # 화면 앞의 요원
const BLINK: float = 0.42                                # 한 번 감았다 뜨는 시간. 지금의 VEIL 보다 굼뜨다
const TURN: Vector2 = Vector2(0.58, 0.20)                # 고개를 끝까지 돌리고 숙인 각(라디안)
const FAR: float = 1300.0                                # 보는 눈까지의 거리(px). 보스를 볼 때와 같다
const DIM: Vector3 = Vector3(0.80, 0.48, 1.40)           # 숨은 모습의 천에 곱하는 보랏빛

var masked: bool = false
var pose: Vector2 = TO_YOU
var talking: bool = false
var zoom: float = 0.00272                                # 칸의 짧은 변 1px 에 두건을 몇 배로 그리는가. 머리의 반지름은 88 이다
var lift: float = 0.52                                   # 얼굴 한가운데가 칸의 위에서 몇 할 내려온 자리에 있는가
var large: bool = true                                   # 대화 창의 큰 초상인가. 작은 얼굴은 칸에 꽉 채우고 조금 더 밝게 그린다

var _hood: Node2D = null
var _mat: ShaderMaterial = null
var _gaze: Vector2 = Vector2.ZERO                        # 눈이 향한 쪽(-1~1). 눈이 먼저 조금 움직이고 고개가 뒤따른다
var _head: Vector2 = Vector2.ZERO                        # 고개가 향한 쪽(-1~1)
var _t: float = 0.0
var _idle: float = 3.4
var _blink: float = 0.0
var _burn: float = 1.0                                   # 타는 눈의 밝기
var _show: float = 0.0                                   # 드러난 정도(0~1)
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# 판 속의 말 옆에 앉는 작은 얼굴
static func bust(wide: float, hide_: bool) -> OldVeilFace:
	var f := OldVeilFace.new()
	f.custom_minimum_size = Vector2(wide, wide)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.masked = hide_
	f.zoom = 0.0036
	f.lift = 0.50
	f.large = false
	f.pose = TO_TEXT
	return f

# 대화 창의 큰 초상. VeilFace.film 처럼 얼굴을 따로 찍어 그림으로 돌려준다. 색에 알파가 곱해져 있으니 셰이더의 film 을 1 로 둔다.
static func film(host: Node, wide: float, hide_: bool) -> OldVeilFace:
	var view := SubViewport.new()
	var k: float = 1.4 if OrientationGuard.is_touch_device() else 2.0
	view.size = Vector2i(int(wide * k), int(wide * k))
	view.transparent_bg = true
	view.disable_3d = true
	view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(view)
	var f := OldVeilFace.new()
	f.masked = hide_
	f.size = Vector2(view.size)
	view.add_child(f)
	return f

func film_texture() -> Texture2D:
	return (get_parent() as SubViewport).get_texture()

# 말하는 동안에는 글 쪽을, 말을 마치면 요원을 본다. 숨은 모습에서 드러난 모습으로 바뀌면 눈이 서서히 켜진다.
func speak(now: bool, hide_: bool) -> void:
	talking = now
	masked = hide_
	pose = TO_TEXT if now else TO_YOU

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 11
	_hood = Node2D.new()
	_mat = Shroud.skin()
	_mat.set_shader_parameter("seat", Vector3(0.0, 0.0, FAR))
	_mat.set_shader_parameter("shut", 1.0)
	for mesh: ArrayMesh in Shroud.meshes().slice(1):     # 맨 앞의 것은 천장으로 오르는 다발이다
		var m := MeshInstance2D.new()
		m.mesh = mesh
		m.material = _mat
		_hood.add_child(m)
		RenderingServer.canvas_item_set_custom_rect(m.get_canvas_item(), true, Rect2(-420.0, -700.0, 840.0, 1400.0))
	add_child(_hood)
	move_child(_hood, 0)                                 # 얼굴 위에 얹은 표시("?")가 앞에 온다
	_show = 0.0 if masked else 1.0
	_gaze = pose
	_head = pose
	resized.connect(_fit)
	_fit()
	_process(0.0)

# 칸의 위와 아래에서는 두건이 스러진다
func _fit() -> void:
	var k: float = minf(size.x, size.y) * zoom
	_hood.position = Vector2(size.x * 0.5, size.y * lift)
	_hood.scale = Vector2.ONE * k
	var top: float = -size.y * lift / k
	var foot: float = size.y * (1.0 - lift) / k
	_mat.set_shader_parameter("window", Vector4(top, top + 60.0, foot - 46.0, foot - 4.0) if large else Vector4(top - 20.0, top - 10.0, foot - 26.0, foot))

func _process(delta: float) -> void:
	_t += delta
	_show = move_toward(_show, 0.0 if masked else 1.0, delta * 1.6)
	_idle -= delta
	if _idle <= 0.0:
		_idle = _rng.randf_range(4.0, 8.0)
		_blink = BLINK
	_blink = maxf(0.0, _blink - delta)
	var on: float = _show * _show * (3.0 - 2.0 * _show)
	_gaze = _gaze.lerp(pose, 1.0 - exp(-delta * 7.0))
	_head = _head.lerp(pose, 1.0 - exp(-delta * 2.6))
	_burn = lerpf(_burn, 1.10 if talking else 0.90, 1.0 - exp(-delta * 4.0))
	var burn: float = _burn * on
	var ember: float = burn * (0.50 + 0.06 * sin(_t * 0.9))
	var up: float = 1.0 - 0.96 * sin(PI * _blink / BLINK)
	var stray := Vector2(clampf(_gaze.x - _head.x, -1.0, 1.0) * 7.0 + _gaze.x * 2.0, clampf(_gaze.y - _head.y, -1.0, 1.0) * 4.0)
	for i in 2:
		var e: Vector4 = Shroud.EYES[i]
		_mat.set_shader_parameter("at%d" % i, Vector4(e.x + stray.x, e.y + stray.y, e.z, e.w * up))
	_mat.set_shader_parameter("lid0", Vector4(-0.10, 0.04, burn, 0.6))
	_mat.set_shader_parameter("lid1", Vector4(-0.10, -0.04, ember, -1.2))
	_mat.set_shader_parameter("lit", Vector4(lerpf(0.22 if large else 0.34, 0.86, on) / (1.0 - 0.82 * LightsOut.dark), 1.25 * burn * up, 1.25 * ember * up, 0.0))
	_mat.set_shader_parameter("air", DIM.lerp(Vector3.ONE, on))
	_mat.set_shader_parameter("flow", Vector2(0.0, 1.0))
	_mat.set_shader_parameter("ring", lerpf(1.1 if large else 1.8, 0.20, on))
	_mat.set_shader_parameter("pose", Vector4(_head.x * TURN.x, _head.y * TURN.y, -0.05 + 0.012 * sin(_t * 0.6), 0.005 * sin(_t)))
	_mat.set_shader_parameter("clock", _t)
