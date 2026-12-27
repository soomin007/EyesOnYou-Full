class_name NewsPage
extends PanelContainer

# 업데이트 내역을 적은 판. 큰 변화만 적으므로(GameInfo.PATCH_NOTES) 고르는 목록이 없고 위에서 아래로 죽 읽는다.
# 위아래 키(패드는 십자 단추와 왼쪽 스틱)를 누르고 있으면 계속 내려가고, 오래 누를수록 빨라진다. 톡 누르면 한두 줄만 움직인다.
# 휠과 손가락으로 끄는 것은 ScrollContainer 가 맡는다. 전에는 여든여덟 개의 목록에서 하나씩 골라 옆 판에 펴 보았다(2026-12-27 사용자 지적).

const SLOW: float = 400.0          # 막 눌렀을 때의 빠르기(px/s)
const FAST: float = 1500.0         # 1초 넘게 누르고 있을 때의 빠르기
const STOP: float = 5200.0         # 손을 뗀 뒤 멈추는 빠르기(px/s²)

var _tight: bool = false
var _scroll: ScrollContainer = null
var _at: float = 0.0
var _speed: float = 0.0
var _held: float = 0.0

func _init(tight: bool = false) -> void:
	_tight = tight
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiKit.console(UiKit.S6 if not tight else UiKit.S4, UiKit.S5 if not tight else UiKit.S3))
	_scroll = UiKit.scroll()
	add_child(_scroll)
	# 글이 스크롤 막대에 붙지 않게 오른쪽을 비운다
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_right", 34 if not tight else 18)
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(inset)
	var page: VBoxContainer = UiKit.column(0)
	inset.add_child(page)
	for i in GameInfo.PATCH_NOTES.size():
		if i > 0:
			page.add_child(UiKit.gap(26.0 if not tight else 18.0))
			page.add_child(UiKit.divider())
			page.add_child(UiKit.gap(22.0 if not tight else 14.0))
		_write(page, GameInfo.PATCH_NOTES[i])
	page.add_child(UiKit.gap(12.0))

# 한 번의 업데이트. 제목 밑에 날짜, 그 밑에 갈래마다 한 줄씩. 갈래의 이름은 왼쪽 칸에, 글은 오른쪽 칸에 놓인다.
func _write(page: VBoxContainer, note: Dictionary) -> void:
	var fs: int = UiKit.read_size(_tight)
	page.add_child(UiKit.para(str(note["title"]), UiKit.HEAD if not _tight else UiKit.BODY, UiKit.TEXT, 0.0, 1))
	page.add_child(UiKit.gap(2.0))
	page.add_child(UiKit.label(day(str(note["date"])), fs, UiKit.SOFT))
	page.add_child(UiKit.gap(16.0 if not _tight else 10.0))
	var lines: VBoxContainer = UiKit.column(14 if not _tight else 10)
	page.add_child(lines)
	for p in note["parts"]:
		var r: HBoxContainer = UiKit.row(UiKit.S4)
		var head: Label = UiKit.label(str(p[0]), fs, UiKit.SOFT)
		head.custom_minimum_size.x = 116.0 if not _tight else 90.0
		head.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		r.add_child(head)
		var body: Label = UiKit.para(str(p[1]), fs, UiKit.TEXT)
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(body)
		lines.add_child(r)

# "2026-12-27" 을 "2026년 12월 27일" 로
static func day(iso: String) -> String:
	var d: PackedStringArray = iso.split("-")
	return "%d년 %d월 %d일" % [int(d[0]), int(d[1]), int(d[2])] if d.size() == 3 else iso

func _process(delta: float) -> void:
	var way: float = Input.get_axis("ui_up", "ui_down")
	if absf(way) > 0.2:
		_held += delta
		_speed = way * lerpf(SLOW, FAST, smoothstep(0.25, 1.1, _held))
	else:
		_held = 0.0
		_speed = move_toward(_speed, 0.0, STOP * delta)
	if absf(_speed) < 1.0:
		_at = _scroll.scroll_vertical         # 휠이나 손가락으로 옮긴 자리에서 이어 간다
		return
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	_at = clampf(_at + _speed * delta, 0.0, maxf(0.0, bar.max_value - bar.page))
	_scroll.scroll_vertical = roundi(_at)

func _input(event: InputEvent) -> void:
	var by: float = 0.0
	if event.is_action_pressed("ui_page_down", true):
		by = 0.86
	elif event.is_action_pressed("ui_page_up", true):
		by = -0.86
	elif event.is_action_pressed("ui_home"):
		by = -999.0
	elif event.is_action_pressed("ui_end"):
		by = 999.0
	if by != 0.0:
		_scroll.scroll_vertical += roundi(by * _scroll.size.y)
		get_viewport().set_input_as_handled()
