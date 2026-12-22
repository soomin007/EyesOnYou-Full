class_name AlertPlate
extends PanelContainer

# 위 가운데에 잠깐 뜨는 큰 말. 보스의 경고와 웨이브 알림이 쓴다.
# 자막보다 한 단계 크고(24), 테두리의 색이 무엇의 말인지 알린다. 커졌다 작아지는 움직임은 두지 않는다.

static func of(body: String, line: Color, who: String = "", tone: Color = UiKit.TEXT) -> AlertPlate:
	var p := AlertPlate.new()
	var box: StyleBoxFlat = UiKit.shade(20.0, 10.0, 0.90)
	box.border_color = Color(line.r, line.g, line.b, 0.85)
	box.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", box)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.modulate.a = 0.0
	var r: HBoxContainer = UiKit.row(16)
	p.add_child(r)
	if who != "":
		var name_l: Label = UiKit.label(who, UiKit.HEAD, tone, 1)
		name_l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		r.add_child(name_l)
	r.set_meta("say", body)
	return p

# 화면 폭을 알아야 줄을 나눌 수 있어 띠에 붙인 뒤에 글을 넣는다.
func run(hold: float, fade_in: float = 0.22) -> void:
	var r: HBoxContainer = get_child(0) as HBoxContainer
	var body: String = str(r.get_meta("say"))
	var used: float = 0.0 if r.get_child_count() == 0 else (r.get_child(0) as Control).get_combined_minimum_size().x + 16.0
	# 좌우의 체력 판과 방 이름 판 사이
	var room: float = minf(880.0, get_viewport_rect().size.x * 0.50) - used - 40.0
	var folded: String = UiKit.fold(body, UiKit.HEAD, room)
	var say: Label = UiKit.para(folded, UiKit.HEAD, UiKit.TEXT)
	say.custom_minimum_size.x = minf(room, UiKit.text_width(folded, UiKit.HEAD) + 2.0)
	r.add_child(say)
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, fade_in)
	tw.tween_interval(hold)
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)
