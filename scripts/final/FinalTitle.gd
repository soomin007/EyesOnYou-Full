class_name FinalTitle
extends CanvasLayer

# 가짜 STAGE CLEAR. 진짜 클리어 화면(ClearBoard)과 같은 글자와 선으로 떴다가, 글자가 끝에서부터 하나씩 보랏빛으로 물들어 지워진다.
# 남은 두 줄은 가운데로 줄어들며 일어서서 두 눈이 된다. 검은 화면이 걷히면 그 눈은 불 꺼진 방에 떠 있는 보스의 눈이다.
# 이 화면을 그린 것이 누구인지를 그림이 먼저 보여 주고 말은 그다음에 온다. 화면을 흔들거나 번쩍이지 않는다.

signal covered                           # 화면이 다 가려졌다. 그 뒤에서 방의 불을 끈다

const HOLD: float = 1.9                  # 진짜인 척하는 시간
const STEP: float = 0.075                # 글자와 글자 사이
const WIPE: float = 0.16                 # 글자 하나가 물들어 지워지는 시간
const STAND: float = 0.62                # 두 줄이 일어서서 눈이 되는 시간
const RISE: float = 0.85                 # 검은 화면이 걷히며 눈이 보스의 자리로 옮겨 가는 시간
const PLUCK: Array[float] = [1.782, 1.498, 1.335, 1.059, 1.0, 0.891, 0.749, 0.667, 0.530, 0.500]      # 글자마다 나는 소리의 높이
const RULE: Color = Color(0.42, 0.47, 0.55)
const HALF: float = 240.0                # 줄의 반 너비
const APART: float = 42.0                # 글자 가운데에서 줄까지
const EYE: Vector2 = Vector2(8.0, 18.0)  # 눈의 반너비와 반높이

var _black: ColorRect = null
var _letters: Array[Label] = []
var _t: float = -1.0                     # 글자가 지워지기 시작한 뒤로 흐른 시간
var _rung: int = 0                       # 지금까지 지운 글자의 수
var _wide: float = 0.0                   # 줄이 벌어진 정도(0~1)
var _art: Node2D = null
var _mid: Vector2 = Vector2.ZERO
var _stage: FinalStage = null

func _init() -> void:
	layer = 44

func play(s: FinalStage) -> bool:
	_stage = s
	SfxPlayer.play("stage_clear_chime")
	_black = ColorRect.new()
	_black.color = Color(0.0, 0.0, 0.0, 0.0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_black.create_tween().tween_property(_black, "color:a", 0.92, 0.9)
	_art = Node2D.new()
	add_child(_art)
	_art.draw.connect(_draw_rules)
	_set_type(s)
	if not await s.rest(0.9 + HOLD):
		return false
	_t = 0.0
	_black.create_tween().tween_property(_black, "color:a", 1.0, 0.4)
	if not await s.rest(_wiped()):
		return false
	covered.emit()
	SfxPlayer.play("eyes_stand")             # 두 줄이 다 일어서는 때에 두 음이 만난다
	if not await s.rest(STAND + 0.30):
		return false
	_black.create_tween().tween_property(_black, "color:a", 0.0, RISE)
	if not await s.rest(RISE + 0.1):
		return false
	_art.create_tween().tween_property(_art, "modulate:a", 0.0, 0.3)
	get_tree().create_timer(0.35, false).timeout.connect(queue_free)
	return true

# 글자가 다 지워지는 때.
func _wiped() -> float:
	return STEP * float(_letters.size()) + WIPE

# 글자를 하나씩 따로 놓는다. 자리는 한 줄로 쓴 것과 같다.
func _set_type(s: FinalStage) -> void:
	var mid: Vector2 = s.host.get_viewport().get_visible_rect().size * 0.5
	_mid = mid
	var probe: Label = UiKit.label("STAGE CLEAR", UiKit.DISPLAY, UiKit.TEXT, 2)
	add_child(probe)
	var font: Font = probe.get_theme_font("font")
	var px: int = probe.get_theme_font_size("font_size")
	var text: String = probe.text
	probe.queue_free()
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
	var tall: float = font.get_height(px)
	for i in text.length():
		if text[i] == " ":
			continue
		var one: Label = UiKit.label(text[i], UiKit.DISPLAY, UiKit.TEXT, 2)
		var x: float = font.get_string_size(text.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
		one.position = Vector2(mid.x - wide * 0.5 + x, mid.y - tall * 0.5)
		one.modulate.a = 0.0
		add_child(one)
		_letters.append(one)
		var tw: Tween = one.create_tween()
		tw.tween_interval(0.7)
		tw.tween_property(one, "modulate:a", 1.0, 0.5)
	var rt: Tween = create_tween()
	rt.tween_interval(0.8)
	rt.tween_property(self, "_wide", 1.0, 0.45)

func _process(delta: float) -> void:
	_art.queue_redraw()
	if _t < 0.0:
		return
	while _rung < _letters.size() and _t + delta >= STEP * float(_rung):
		SfxPlayer.play("letter_pluck", 0.0, PLUCK[_rung % PLUCK.size()])
		_rung += 1
	_t += delta
	for i in _letters.size():                 # 맨 끝 글자부터 지운다
		var u: float = clampf((_t - STEP * float(_letters.size() - 1 - i)) / WIPE, 0.0, 1.0)
		_letters[i].self_modulate = Color.WHITE.lerp(FinalWork.VIOLET, minf(u * 3.0, 1.0))
		_letters[i].modulate.a = 1.0 - smoothstep(0.45, 1.0, u) if u > 0.0 else 1.0

# 두 줄. 왼쪽 눈이 될 것은 위의 줄이고 오른쪽 눈이 될 것은 아래의 줄이다. 줄은 납작한 눈이고 눈은 일어선 줄이라, 같은 모양을 늘이고 돌릴 뿐이다.
func _draw_rules() -> void:
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var u: float = clampf((_t - _wiped() + 0.10 - 0.07 * float(i)) / STAND, 0.0, 1.0)
		var near: float = smoothstep(0.0, 0.62, u)      # 먼저 짧아지며 가운데로 모이고, 그다음에 일어선다. 함께 하면 두 줄이 가위처럼 엇갈린다
		var stand: float = smoothstep(0.42, 1.0, u)
		var ink: float = clampf(_t / 0.5, 0.0, 1.0)
		var at: Vector2 = Vector2(_mid.x, _mid.y + APART * side).lerp(_mid + Vector2(18.0 * side, 4.0), near)
		var up: float = smoothstep(0.0, 1.0, clampf((_t - _wiped() - STAND - 0.30) / RISE, 0.0, 1.0))
		if up > 0.0 and is_instance_valid(_stage.bare):
			at = at.lerp(_stage.bare.eyes()[i], up)
		var long: float = lerpf(HALF * _wide, EYE.y, near)
		var thick: float = lerpf(0.55, EYE.x, stand)
		var col: Color = RULE.lerp(Color(0.94, 0.84, 1.0), ink)
		if ink > 0.0:                         # 둘레의 보랏빛
			for k in 5:
				var more: float = (2.0 + 4.0 * float(k)) * (0.35 + 0.65 * near)
				_lens(at, long + more, thick + more, stand, Color(FinalWork.VIOLET, 0.13 * ink))
		_lens(at, long, thick, stand, col)

# stand 가 0 이면 두께가 고른 줄이고 1 이면 선 눈이다.
func _lens(at: Vector2, long: float, thick: float, stand: float, col: Color) -> void:
	if long < 1.0:
		return
	var pts := PackedVector2Array()
	var full: float = lerpf(0.12, 1.0, stand)
	for i in 28:
		var a: float = TAU * (float(i) + 0.5) / 28.0
		pts.append(at + Vector2(cos(a) * long, signf(sin(a)) * pow(absf(sin(a)), full) * thick).rotated(stand * PI * 0.5))
	_art.draw_colored_polygon(pts, col)
