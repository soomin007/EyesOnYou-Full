class_name RunMark
extends HBoxContainer

# 기다리는 화면의 오른쪽 아래에서 달리는 요원과, 그 옆의 받은 만큼(%). 웹의 첫 화면(assets/web/load.js)에서 달리는 요원과 같은 그림이다.
# 2026-12-31 사용자 "요원이 달려가는 화면이 나온다거나 로딩 진행도를 가시적으로 나타내는 게 있었으면, 다른 게임들의 자동 저장 표식처럼".
# 그림은 tools/bake/load.py 가 게임 속 요원에게서 뽑는다. 한 바퀴를 열여섯 칸으로 나누어 옆으로 늘어놓고, 그 뒤에 서 있는 모습을 한 칸 붙였다.
# 받는 것이 멈추면 웹의 첫 화면처럼 요원이 멈춰 서고 연결이 원활하지 않다고 알린다.

const STRIP: Texture2D = preload("res://assets/ui/run.webp")
const FRAMES: int = 16
const LAP: float = 112.0 / 240.0          # 두 걸음에 걸리는 시간(초). 게임에서 달리는 빠르기와 같다
const SIDE: float = 84.0
const MARGIN: float = 24.0
const STOP: float = 5.0                   # 새로 들어온 것이 이만큼 없으면 멈춰 선다(초). load.js 의 STOP 과 같다

var _k: float = 0.0
var _still: float = 0.0
var _say: Label = null
var _t: float = 0.0
var _num: Label = null
var _man: Control = null

static func of() -> RunMark:
	var m := RunMark.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("separation", UiKit.S1)
	m._say = UiKit.label("네트워크 연결이 원활하지 않습니다", UiKit.BODY, UiKit.TEXT)
	m._say.size_flags_vertical = Control.SIZE_SHRINK_END
	m._say.modulate.a = 0.0
	m.add_child(m._say)
	m._num = UiKit.label("0%", UiKit.BODY, UiKit.TEXT)
	m._num.size_flags_vertical = Control.SIZE_SHRINK_END
	m._num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	m._num.custom_minimum_size.x = 56.0
	m.add_child(m._num)
	m._man = Control.new()
	m._man.custom_minimum_size = Vector2(SIDE, SIDE)
	m._man.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._man.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m._man.draw.connect(m._draw_man)
	m.add_child(m._man)
	m.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	m.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	m.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return m

# 프레임마다 부른다. k 는 받은 만큼(0~1), far 는 아직 다 오지 않은 파일이 있는가이다. 다 받고 푸는 중일 때는 멈춰 있어도 연결 탓이 아니다.
func step(k: float, delta: float, far: bool) -> void:
	_still = _still + delta if far and k <= _k else 0.0
	_t += delta
	_say.modulate.a = move_toward(_say.modulate.a, 1.0 if _halted() else 0.0, delta * 4.0)
	_k = maxf(_k, k)
	_num.text = "%d%%" % int(floorf(_k * 100.0 + 0.001))
	_man.queue_redraw()

func _halted() -> bool:
	return _still > STOP

func _draw_man() -> void:
	var one: float = STRIP.get_height()
	var i: int = FRAMES if _halted() else int(fposmod(_t / LAP, 1.0) * float(FRAMES)) % FRAMES
	_man.draw_texture_rect_region(STRIP, Rect2(Vector2.ZERO, _man.size), Rect2(one * float(i), 0.0, one, one))
