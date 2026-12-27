class_name AlertPlate
extends PanelContainer

# 위 가운데에 잠깐 뜨는 큰 말. 보스의 경고와 웨이브 알림이 쓴다. 자막보다 한 단계 크다(24).
# VEIL 의 말이면 바이저에 뜨는 창이고, 조준틀의 색이 위험한 정도(노랑에서 빨강)다. 적이 공격하려 할 때 조준틀이 주황으로 바뀌는 것과 같은 말이다.
# 시설이 하는 말(SENTINEL, 웨이브 알림)은 강철 표지판이고 양 끝에 같은 색의 등이 켜져 있다. 등은 깜빡이지 않는다.

var _row: HBoxContainer = null
var _pane: VisorPane = null
var _used: float = 40.0           # 글 말고 판이 차지하는 폭
var _ink: int = UiKit.OLD         # 시설의 안내는 낡은 기계의 글씨로, VEIL 의 말은 VEIL 의 글씨로 적는다

static func of(body: String, line: Color, who: String = "", tone: Color = UiKit.TEXT) -> AlertPlate:
	var p := AlertPlate.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.modulate.a = 0.0
	p._ink = UiKit.SAY if who == "VEIL" else UiKit.OLD
	var r: HBoxContainer = UiKit.row(16)
	p._row = r
	r.set_meta("say", body)
	var name_l: Label = null
	if who != "":
		name_l = UiKit.label(who, UiKit.SAID, tone, p._ink)
		name_l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if not UiKit.steel():
		var box: StyleBoxFlat = UiKit.shade(20.0, 10.0, 0.90)
		box.border_color = Color(line.r, line.g, line.b, 0.85)
		box.set_border_width_all(1)
		p.add_theme_stylebox_override("panel", box)
		p.add_child(r)
		if name_l != null:
			r.add_child(name_l)
	elif who == "VEIL":
		p._pane = VisorPane.of(line, 20.0, 9.0)
		p._pane.over = 5.0
		p._pane.fill = 0.90
		p._pane.body.add_child(r)
		var out := StyleBoxEmpty.new()
		out.content_margin_top = 8.0
		out.content_margin_bottom = 8.0
		p.add_theme_stylebox_override("panel", out)
		p.add_child(p._pane)
		r.add_child(VisorPane.named(name_l, tone, UiKit.SAID))
	else:
		p.add_theme_stylebox_override("panel", UiKit.console(18.0 if line != UiKit.EDGE else 24.0, 10.0, false))
		p.add_child(r)
		if line != UiKit.EDGE:
			r.add_child(UiMark.of("lamp", 14.0, line))
			p._used += 48.0
		if name_l != null:
			r.add_child(name_l)
	return p

# 화면 폭을 알아야 줄을 나눌 수 있어 띠에 붙인 뒤에 글을 넣는다.
func run(hold: float, fade_in: float = 0.22) -> void:
	var r: HBoxContainer = _row
	var body: String = str(r.get_meta("say"))
	var used: float = _used
	for c in r.get_children():
		if not c is UiMark:
			used += (c as Control).get_combined_minimum_size().x + 16.0
	# 좌우의 체력 판과 방 이름 판 사이
	var room: float = minf(880.0, get_viewport_rect().size.x * 0.60) - used
	var folded: String = UiKit.fold(body, UiKit.SAID, room, 0, _ink)
	var say: Label = UiKit.para(folded, UiKit.SAID, UiKit.TEXT, 0.0, _ink)
	say.custom_minimum_size.x = minf(room, UiKit.text_width(folded, UiKit.SAID, _ink) + 2.0)
	r.add_child(say)
	if r.get_child(0) is UiMark:
		r.add_child(UiMark.of("lamp", 14.0, (r.get_child(0) as UiMark).col))
	if _pane != null:
		_pane.close_in(16.0, true)
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, fade_in)
	tw.tween_interval(hold)
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)
