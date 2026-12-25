class_name FinalTitle
extends CanvasLayer

# 가짜 STAGE CLEAR. 진짜 클리어 화면(ClearBoard)과 같은 글자와 선으로 떴다가, 글자마다 보랏빛 실이 묶여 하나씩 위로 끌려 올라간다.
# 화면을 흔들거나 번쩍이지 않는다. 무언가가 글자를 부리고 있다는 것만 보여 준다.

const HOLD: float = 1.9                  # 진짜인 척하는 시간
const TIE: float = 0.55                  # 실이 내려와 묶이는 시간
const STEP: float = 0.075                # 글자와 글자 사이
const UP: float = 0.5
const PLUCK: Array[float] = [0.500, 0.530, 0.667, 0.749, 0.891, 1.0, 1.059, 1.335, 1.498, 1.782]      # 글자마다 뜯는 소리의 높이

var _black: ColorRect = null
var _letters: Array[Label] = []
var _seats: Array[Vector2] = []
var _rules: Array[ColorRect] = []
var _t: float = -1.0                     # 실이 내려오기 시작한 뒤로 흐른 시간
var _rung: int = 0                       # 지금까지 뜯은 글자의 수
var _art: Control = null

func _init() -> void:
	layer = 44

func play(s: FinalStage) -> bool:
	SfxPlayer.play("stage_clear_chime")
	_black = ColorRect.new()
	_black.color = Color(0.0, 0.0, 0.0, 0.0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_black.create_tween().tween_property(_black, "color:a", 0.92, 0.9)
	_art = Control.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_draw_threads)
	add_child(_art)
	_set_type(s)
	if not await s.rest(0.9 + HOLD):
		return false
	_t = 0.0
	if not await s.rest(TIE + STEP * float(_letters.size()) + UP):
		return false
	_black.create_tween().tween_property(_black, "color:a", 0.0, 0.7)
	if not await s.rest(0.35):
		return false
	queue_free()
	return true

# 글자를 하나씩 따로 놓는다. 자리는 한 줄로 쓴 것과 같다.
func _set_type(s: FinalStage) -> void:
	var mid: Vector2 = s.host.get_viewport().get_visible_rect().size * 0.5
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
		_seats.append(one.position + Vector2(font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x * 0.5, tall * 0.18))
		var tw: Tween = one.create_tween()
		tw.tween_interval(0.7)
		tw.tween_property(one, "modulate:a", 1.0, 0.5)
	for dy: float in [-42.0, 42.0]:
		var rule: ColorRect = UiKit.divider(UiKit.EDGE.lightened(0.18))
		rule.position = Vector2(mid.x, mid.y + dy)
		rule.size = Vector2(0.0, 1.0)
		add_child(rule)
		_rules.append(rule)
		var rt: Tween = rule.create_tween()
		rt.tween_interval(0.8)
		rt.tween_property(rule, "position:x", mid.x - 240.0, 0.45)
		rt.parallel().tween_property(rule, "size:x", 480.0, 0.45)

func _process(delta: float) -> void:
	if _t < 0.0:
		return
	while _rung < _letters.size() and _t + delta >= TIE + STEP * float(_rung):      # 실이 글자를 채는 순간마다
		SfxPlayer.play("letter_pluck", 0.0, PLUCK[_rung % PLUCK.size()])
		_rung += 1
	_t += delta
	for i in _letters.size():
		var u: float = clampf((_t - TIE - STEP * float(i)) / UP, 0.0, 1.0)
		var dip: float = 5.0 * sin(clampf((_t - TIE - STEP * float(i) + 0.16) / 0.16, 0.0, 1.0) * PI)
		_letters[i].position.y = _seats[i].y - (_letters[i].size.y * 0.18) + dip - 520.0 * u * u
		_letters[i].rotation = 0.05 * sin(float(i) * 2.1) * u
	for r in _rules:
		r.modulate.a = 1.0 - clampf(_t / TIE, 0.0, 1.0)
	_art.queue_redraw()

func _draw_threads() -> void:
	if _t < 0.0:
		return
	for i in _letters.size():
		var down: float = clampf((_t - 0.02 * float(i)) / (TIE - 0.2), 0.0, 1.0)
		var at := Vector2(_seats[i].x, _letters[i].position.y + _letters[i].size.y * 0.18)
		var tip: float = lerpf(-20.0, at.y, 1.0 - (1.0 - down) * (1.0 - down))
		_art.draw_line(Vector2(at.x, -20.0), Vector2(at.x, tip), Color(FinalWork.VIOLET, 0.35), 4.0)
		_art.draw_line(Vector2(at.x, -20.0), Vector2(at.x, tip), Color(0.92, 0.80, 1.0, 0.95), 1.4)
