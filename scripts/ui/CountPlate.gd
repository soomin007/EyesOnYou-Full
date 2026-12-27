class_name CountPlate
extends PanelContainer

# 줄어드는 시간. 이름과 숫자를 한 줄에 두고, 할 일이 있으면 그 밑에 쓴다. 도전 방의 제한 시간과 보스의 자폭이 쓴다.
# 시설이 붙여 둔 작은 강철판이고, 숫자는 거기 끼운 유리 화면에 뜬다.
# 글도 숫자도 시설의 점 글씨(UiKit.OLD)다. 숫자는 폭이 모두 같아 줄어드는 동안 흔들리지 않는다.

const HURRY: float = 5.0           # 이만큼 남으면 숫자가 붉어진다. 깜빡이지 않는다

var hurry: bool = false
var _num: Label = null
var _tone: Color = UiKit.TEXT
var _shown: String = ""

static func of(what: String, tone: Color, todo: String = "") -> CountPlate:
	var p := CountPlate.new()
	p._tone = tone
	if UiKit.steel():
		p.add_theme_stylebox_override("panel", UiKit.console(16.0, 9.0, false))
	else:
		var box: StyleBoxFlat = UiKit.shade(18.0, 6.0, 0.86)
		box.border_color = Color(tone.r, tone.g, tone.b, 0.55)
		box.set_border_width_all(1)
		p.add_theme_stylebox_override("panel", box)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var v: VBoxContainer = UiKit.column(2)
	p.add_child(v)
	var r: HBoxContainer = UiKit.row(12)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(r)
	r.add_child(UiKit.label(what, UiKit.SAID, tone, UiKit.OLD))
	p._num = UiKit.label("0.0", UiKit.SAID, UiKit.TEXT, UiKit.OLD)
	p._num.add_theme_font_override("font", UiKit.digits(UiKit.OLD))
	if UiKit.steel():
		var glass: PanelContainer = UiKit.screen(13.0, 4.0)
		# 두 자리에서 한 자리로 줄어도 화면의 폭은 그대로다
		p._num.custom_minimum_size.x = UiKit.digits(UiKit.OLD).get_string_size("00.0", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SAID).x
		p._num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glass.add_child(p._num)
		r.add_child(glass)
	else:
		r.add_child(p._num)
	if todo != "":
		var l: Label = UiKit.label(todo, UiKit.SAID, UiKit.TEXT, UiKit.OLD)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	return p

func set_time(t: float) -> void:
	var s: String = "%.1f" % maxf(0.0, t)
	if s == _shown:
		return
	_shown = s
	_num.text = s
	if hurry and t <= HURRY:
		_num.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))

# 시간을 잃었을 때 숫자 옆에 잠깐 뜨는 값.
func lose(amount: int) -> void:
	var pop: Label = UiKit.label("-%d" % amount, UiKit.SAID, Color(1.0, 0.42, 0.36), UiKit.OLD)
	UiKit.ground(pop, 6, 0.8)
	_num.add_child(pop)
	# 판의 오른쪽 바깥에 띄운다. 할 일 글이 붙은 판은 숫자보다 판이 훨씬 넓으므로 판의 끝에서 잰다
	pop.position = Vector2(maxf(_num.size.x + 26.0, (get_global_rect().end.x - _num.global_position.x) + 8.0), 0.0)
	var tw: Tween = pop.create_tween().set_parallel(true)
	tw.tween_property(pop, "position:y", -18.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(pop, "modulate:a", 0.0, 0.5).set_delay(0.35)
	tw.chain().tween_callback(pop.queue_free)

# 다 쓴 시간. 숫자가 꺼진 채 남는다.
func spent() -> void:
	hurry = false
	set_time(0.0)
	modulate.a = 0.6
