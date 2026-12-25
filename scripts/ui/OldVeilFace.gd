class_name OldVeilFace
extends Control

# 버려진 옛 VEIL 의 얼굴. 대화 창과 브리핑과 지도에서 "?" 가 말할 때 뜬다. 지금의 VEIL(VeilFace)과 짝이라 부르는 법이 같다.
# 최종 보스의 몸(OldVeilRig)과 같은 두건이고, 한쪽 눈만 타고 다른 눈은 꺼져 간다.
# 아직 모습을 드러내지 않았을 때(masked)는 두 눈이 꺼진 채, 뒤에서 오는 빛에 두건의 윤곽만 보인다.
# 말할 때 흔들리거나 번쩍이지 않는다. 눈이 조금 더 타고, 천천히 감았다 뜰 뿐이다.

const TO_TEXT: Vector2 = Vector2(0.62, 0.16)             # 말이 적히는 쪽
const TO_YOU: Vector2 = Vector2(0.10, 0.10)              # 화면 앞의 요원
const BLINK: float = 0.42                                # 한 번 감았다 뜨는 시간. 지금의 VEIL 보다 굼뜨다

var masked: bool = false
var pose: Vector2 = TO_YOU
var talking: bool = false
var zoom: float = 0.0036                                 # 칸의 짧은 변 1px 에 두건을 몇 배로 그리는가. 머리의 반지름은 60 이다
var lift: float = 0.60                                   # 얼굴 한가운데의 높이(칸의 높이에 견준 몫)
var brow: float = -1000.0                                # 이보다 위의 타래는 그리지 않는다

var _hood: OldVeil = null
var _t: float = 0.0
var _idle: float = 3.4
var _blink: float = 0.0
var _burn: float = 1.0                                   # 타는 눈의 밝기
var _show: float = 0.0                                   # 드러난 정도(0~1)
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# 판 속의 말 옆에 앉는 작은 얼굴. 타래는 덜어 내고 두건을 칸에 채운다
static func bust(wide: float, hide_: bool) -> OldVeilFace:
	var f := OldVeilFace.new()
	f.custom_minimum_size = Vector2(wide, wide)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.masked = hide_
	f.zoom = 0.0051
	f.lift = 0.56
	f.brow = -112.0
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
	_hood = OldVeil.bust(false)
	_hood.above(brow)
	add_child(_hood)
	move_child(_hood, 0)                                 # 얼굴 위에 얹은 표시("?")가 앞에 온다
	_show = 0.0 if masked else 1.0
	_hood.gaze = pose
	_hood.head = pose
	resized.connect(_fit)
	_fit()
	_process(0.0)

func _fit() -> void:
	_hood.position = Vector2(size.x * 0.5, size.y * lift)
	_hood.scale = Vector2.ONE * minf(size.x, size.y) * zoom

func _process(delta: float) -> void:
	_t += delta
	_show = move_toward(_show, 0.0 if masked else 1.0, delta * 1.6)
	_idle -= delta
	if _idle <= 0.0:
		_idle = _rng.randf_range(4.0, 8.0)
		_blink = BLINK
	_blink = maxf(0.0, _blink - delta)
	var o: OldVeil = _hood
	var on: float = _show * _show * (3.0 - 2.0 * _show)
	o.gaze = o.gaze.lerp(pose, 1.0 - exp(-delta * 7.0))
	o.head = o.head.lerp(pose, 1.0 - exp(-delta * 2.6))
	o.lid = 0.96 * sin(PI * _blink / BLINK)
	_burn = lerpf(_burn, 1.12 if talking else 0.92, 1.0 - exp(-delta * 4.0))
	o.burn = _burn * on
	o.ember = o.burn * (0.42 + 0.10 * sin(_t * 0.9))
	o.cloth = lerpf(0.045, 0.58, on)
	o.ring = lerpf(0.62, 0.26, on)
	o.squint = 0.22
	o.roll = -0.10 + 0.012 * sin(_t * 0.6)
	o.breath = 0.005 * sin(_t * 1.0)
	o.clock = _t
	o.wear_look()
