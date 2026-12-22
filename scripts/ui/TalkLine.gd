class_name TalkLine
extends PanelContainer

# 자막 한 덩이. 말하는 이의 이름과 글을 어두운 바탕에 얹는다. 길면 뜻이 나뉘는 곳에서 두 줄로 접는다.
# 글자는 타자 치듯 나온다. 판의 크기는 처음부터 다 쓴 글에 맞춰 두므로 치는 동안 흔들리지 않는다.
# 이름과 글이 한 문장처럼 읽히지 않게 색과 세로줄로 가른다(2026-08-11 지적).

const SIZE: int = 20              # 싸우면서 읽는 글이라 본문(18)보다 한 단계 크다
const MIN_SHOWN: float = 1.6      # 이만큼은 또렷하게 보인다

var age: float = 0.0
var gone: bool = false
var receding: bool = false
var _say: Label = null
var _raw: String = ""

static func of(who: String, body: String, room: float, size_px: int = SIZE) -> TalkLine:
	var t := TalkLine.new()
	var rival: bool = who == "?"
	var tone: Color = UiKit.RIVAL if rival else UiKit.VEIL
	var box: StyleBoxFlat = UiKit.shade(18.0, 8.0, 0.84)
	if rival:
		box.bg_color = Color(0.07, 0.03, 0.11, 0.88)
		box.border_color = Color(tone.r, tone.g, tone.b, 0.55)
		box.set_border_width_all(1)
	t.add_theme_stylebox_override("panel", box)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h: HBoxContainer = UiKit.row(12)
	t.add_child(h)
	var name_l: Label = UiKit.label(who, size_px, tone, 1)
	name_l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(name_l)
	var bar: ColorRect = UiKit.divider(Color(tone.r, tone.g, tone.b, 0.45))
	bar.custom_minimum_size = Vector2(1.0, 0.0)
	h.add_child(bar)
	t._raw = UiKit.fold(body, size_px, room)
	t._say = UiKit.para(t._raw, size_px, Color(0.94, 0.88, 1.0) if rival else UiKit.TEXT)
	t._say.custom_minimum_size.x = minf(room, UiKit.text_width(t._raw, size_px) + 2.0)
	h.add_child(t._say)
	t.modulate.a = 0.0
	return t

# 나타나고, 치고, 머물고, 사라진다. cut 이 참이면 치는 시간만큼 더 기다려 주지 않는다(통신이 끊기는 연출).
func run(hold: float, fade_in: float = 0.3, cut: bool = false) -> void:
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, fade_in)
	tw.tween_interval(hold if cut else hold + type_time(_raw))
	tw.tween_callback(leave.bind(0.5))
	type_in()

# 검은 화면의 정산처럼 다른 것과 함께 나타나는 자리. 치지 않고 한 번에 보인다.
func show_plain(wait: float) -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	UiKit.enter(self, wait, 0.0, 0.25)

func type_in(wait: float = 0.15) -> void:
	_say.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_say.visible_characters = 0
	var tw: Tween = _say.create_tween()
	tw.tween_interval(wait)
	# 처음과 끝은 천천히, 가운데는 빠르게(등속은 늘어진다는 2026-08-25 지적)
	tw.tween_method(_type_to, 0.0, float(_raw.length()), type_time(_raw)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func _type_to(v: float) -> void:
	if int(v) >= _raw.length():
		_say.visible_characters = -1
	else:
		_say.visible_characters = TextUtil.keep_all(_raw.substr(0, int(v))).length()

# 글자마다 16ms, 0.2~0.85초. 머무는 시간을 늘리는 데에도 같은 값을 쓴다.
static func type_time(body: String) -> float:
	return clampf(float(body.length()) * 0.016, 0.2, 0.85)

func _process(delta: float) -> void:
	age += delta

# 새 말이 왔을 때. 읽을 만큼 보인 뒤에 흐려진다.
func recede() -> void:
	if gone or receding:
		return
	receding = true
	var tw: Tween = create_tween()
	tw.tween_interval(maxf(0.0, MIN_SHOWN - age))
	tw.tween_property(self, "self_modulate:a", 0.7, 0.2)
	tw.parallel().tween_property(get_child(0), "modulate:a", 0.58, 0.2)

func leave(dur: float) -> void:
	if gone:
		return
	gone = true
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, dur)
	tw.tween_callback(queue_free)
