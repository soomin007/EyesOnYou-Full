class_name RoundsMark
extends Node2D

# 주운 총에 남은 탄. VEIL 이 요원의 머리 위에 띄운다. 여섯 발짜리는 탄 모양의 불로, 기관총은 숫자와 줄어드는 줄로 보인다.
# 쏘지 않는 동안에는 옅어진다. 다 떨어져 갈 때는 옅어지지 않는다.

const AT := Vector2(0.0, -88.0)
const AWAKE: float = 1.6
const FAINT: float = 0.55

var held: HeldArm = null
var _t: float = 0.0
var _say: Label = null

func _ready() -> void:
	position = AT
	material = Fx.material()
	if held.kind == Arms.MG:
		_say = UiKit.ground(UiKit.label("", UiKit.SAID, UiKit.VEIL, UiKit.SAY), 6, 0.8)
		_say.add_theme_font_override("font", UiKit.digits(UiKit.SAY))
		_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_say.size = Vector2(80.0, 28.0)
		_say.position = Vector2(-40.0, -27.0)
		add_child(_say)

func wake() -> void:
	_t = 0.0

func _process(delta: float) -> void:
	_t += delta
	var low: bool = held.left * 4 <= Arms.full(held.kind)
	modulate.a = move_toward(modulate.a, 1.0 if _t < AWAKE or low else FAINT, delta * 4.0) if held.left > 0 else 0.0
	if _say != null:
		_say.text = str(held.left)
	queue_redraw()

func _draw() -> void:
	var c: Color = UiKit.VEIL
	if held.kind == Arms.MG:
		const HALF: float = 26.0
		var k: float = clampf(float(held.left) / float(Arms.full(held.kind)), 0.0, 1.0)
		draw_rect(Rect2(-HALF - 1.5, 2.5, HALF * 2.0 + 3.0, 7.0), Color(0.01, 0.03, 0.05, 0.72))
		draw_rect(Rect2(-HALF, 4.0, HALF * 2.0 * k, 4.0), c)
		return
	var n: int = maxi(held.left, Arms.full(held.kind))
	var gap: float = 12.0 if n <= 6 else 10.0
	for i in n:
		var x: float = (float(i) - float(n - 1) * 0.5) * gap
		var box := Rect2(x - 3.5, -6.0, 7.0, 13.0)
		draw_rect(box.grow(1.5), Color(0.01, 0.03, 0.05, 0.72))
		if i < held.left:
			draw_rect(box, c)
		else:
			draw_rect(box.grow(-0.75), Color(c, 0.45), false, 1.5)
