class_name TalkLine
extends PanelContainer

# 자막 한 덩이. 요원의 바이저에 뜨는 말 가운데 가장 조용한 모습이다. 어두운 띠에 작은 얼굴과 이름과 글만 둔다.
# 네 귀퉁이 조준틀(VisorPane)은 말을 꺼내는 순간에만 조여들었다가 FRAME_T 뒤에 사라진다. 적을 짚는 틀과 헷갈리지 않게 하려는 것이다.
# 길면 뜻이 나뉘는 곳에서 두 줄로 접는다. 글자는 타자 치듯 나온다. 빠르기와 크기는 SayPace 가 정한다. 판의 크기는 처음부터 다 쓴 글에 맞춰 두므로
# 치는 동안 흔들리지 않는다.
# 이름과 글이 한 문장처럼 읽히지 않게 얼굴과 색과 넓은 틈으로 가른다(2026-08-11 지적).

const SIZE: int = UiKit.SAID       # 싸우면서 읽는 글이라 본문(18)보다 크다
# 되도록 이보다 여러 줄로 접지 않는다. 문장마다 줄을 바꾸다가 이 수를 넘게 되면 짧은 문장끼리 한 줄에 둔다(TextUtil.fold).
static func most() -> int:
	return 3 if OrientationGuard.is_touch_device() else 2
const MIN_SHOWN: float = 1.6      # 이만큼은 또렷하게 보인다
const FRAME_T: float = 0.30       # 조준틀이 보이는 시간
const READ: float = 12.0          # 1초에 읽는 글자 수. 넷플릭스의 한국어 자막 지침이 어른 프로그램에 정한 한도다

var age: float = 0.0
var due: float = 0.0               # 다 읽을 수 있는 때(나이). 다음 말은 이때까지 기다린다(StageSubtitles.tell)
var gone: bool = false
var rows: int = 1                   # 몇 줄로 접혔는지
var receding: bool = false
var _say: Control = null
var _pace: SayPace = null
var _raw: String = ""
var _typing: Tween = null         # 글이 나오는 중이다
var fade_to: float = 1.0          # 다 나타났을 때의 진하기. 멀어지는 목소리는 흐리게 뜬다(FinalClose)
var _tone: Color = UiKit.VEIL
var _stolen: bool = false         # 라이벌이 빼앗은 화면
var _band: bool = false
var _frame: float = 1.0           # 조준틀의 나이. 0 에서 1 까지 가면 사라진다

# beats 는 문장마다 어떻게 말하는지(SayPace). swell 이 거짓이면 외치는 말도 커지지 않는다.
static func of(who: String, body: String, room: float, size_px: int = SIZE, rows_most: int = 0, beats: Array = [], swell: bool = true) -> TalkLine:
	var t := TalkLine.new()
	var rival: bool = UiKit.is_prior(who)
	var tone: Color = UiKit.RIVAL if rival else UiKit.VEIL
	var ink: int = UiKit.PRIOR if rival else UiKit.SAY
	t._tone = tone
	t._stolen = rival
	t._band = UiKit.steel()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h: HBoxContainer = UiKit.row(18 if t._band else 12)
	t.add_child(h)
	var name_l: Label = UiKit.label(who, size_px, tone, ink)
	name_l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if t._band:
		var room_: StyleBox = StyleBoxEmpty.new()
		room_.content_margin_left = 14.0
		room_.content_margin_right = 14.0
		room_.content_margin_top = 7.0
		room_.content_margin_bottom = 7.0
		t.add_theme_stylebox_override("panel", room_)
		h.add_child(VisorPane.named(name_l, tone, size_px, rival))
	else:
		var box: StyleBoxFlat = UiKit.shade(18.0, 8.0, 0.84)
		if rival:
			box.bg_color = Color(0.07, 0.03, 0.11, 0.88)
			box.border_color = Color(tone.r, tone.g, tone.b, 0.55)
			box.set_border_width_all(1)
		t.add_theme_stylebox_override("panel", box)
		h.add_child(name_l)
		var bar: ColorRect = UiKit.divider(Color(tone.r, tone.g, tone.b, 0.45))
		bar.custom_minimum_size = Vector2(1.0, 0.0)
		h.add_child(bar)
	t._pace = SayPace.of(body, size_px, room, rows_most if rows_most > 0 else most(), ink, beats, swell)
	t._raw = t._pace.raw
	t.rows = t._pace.rows
	t._say = t._pace.node(Color(0.94, 0.88, 1.0) if rival else UiKit.TEXT)
	SayPace.seat(name_l, t._pace.drop)
	h.add_child(t._say)
	t.modulate.a = 0.0
	return t

# 나타나고, 치고, 머물고, 사라진다. cut 이 참이면 치는 시간만큼 더 기다려 주지 않는다(통신이 끊기는 연출).
func run(hold: float, fade_in: float = 0.3, cut: bool = false) -> void:
	# 읽는 사람은 글이 나오는 동안에도 읽는다. 천천히 나온 말이라도 마지막 낱말을 읽을 틈은 준다.
	due = hold if cut else 0.15 + maxf(_pace.total + 0.7, _pace.total * 0.5 + minf(maxf(float(_raw.length()) / READ, 1.2), hold))
	var tw: Tween = create_tween()
	tw.tween_method(func(v: float) -> void: modulate.a = v * fade_to, 0.0, 1.0, fade_in if not _band else minf(fade_in, 0.10))
	if _band:
		var fr: Tween = create_tween()
		fr.tween_method(func(v: float) -> void:
			_frame = v
			queue_redraw(), 0.0, 1.0, FRAME_T)
	tw.tween_interval(hold if cut else hold + _pace.total)
	tw.tween_callback(leave.bind(0.5))
	type_in()

# 글씨를 from 색으로 적되, 뒤쪽의 글자는 share 만큼 처음부터 to 색으로 나온다. 뜨자마자 부른다. 두 목소리가 겹치는 장면에서만 쓴다(StageSubtitles.taken).
func turn(from: Color, to: Color, share: float) -> void:
	var was: Control = _say
	_pace.dye(to, share)
	_say = _pace.node(from)
	was.add_sibling(_say)
	was.get_parent().remove_child(was)      # 치던 것도 이 노드와 함께 멎는다(type_in)
	was.queue_free()
	type_in()

# 검은 화면의 정산처럼 다른 것과 함께 나타나는 자리. 치지 않고 한 번에 보인다.
func show_plain(wait: float) -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_band = false
	UiKit.enter(self, wait, 0.0, 0.25)

func type_in(wait: float = 0.15) -> void:
	_pace.put(_say, 0.0)
	_typing = _say.create_tween()
	_typing.tween_interval(wait)
	_typing.tween_method(func(v: float) -> void: _pace.put(_say, v), 0.0, _pace.total, _pace.total)

# 나오던 글을 한 번에 다 보인다. 이미 다 나와 있으면 거짓을 준다.
func hurry() -> bool:
	if gone or _typing == null or not _typing.is_running():
		return false
	_typing.kill()
	_pace.put(_say, INF)
	return true

func _process(delta: float) -> void:
	age += delta

func _draw() -> void:
	if not _band:
		return
	var all := Rect2(Vector2.ZERO, size)
	VisorPane.band(get_canvas_item(), all, 0.0, Vector2(22.0, 4.0), Color(0.07, 0.03, 0.11, 0.88) if _stolen else Color(VisorPane.GROUND, 0.84))
	if _frame < 1.0:
		var near: float = 1.0 - clampf(_frame / 0.55, 0.0, 1.0)
		VisorPane.corners(self, all.grow(1.0 + 9.0 * near * near), 0.6, Color(_tone, 1.0 - smoothstep(0.62, 1.0, _frame)), _stolen)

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
