class_name LevelList
extends CanvasLayer

# 하는 도중에 난이도를 바꾸는 창. 일시정지 화면(PauseHelper)과 쓰러진 화면(Death)이 연다. 시작할 때 고르는 화면은 Title 에 있다.
# 규칙을 한꺼번에 보여서 비교하고 고르게 한다. 지금 것을 다시 누르거나 뒤로 가면 아무것도 바뀌지 않고 닫힌다.
# 전설 요원은 그것으로 시작한 판에서만 줄이 보이고, 한 번 낮추면 되돌리지 못한다. 어느 쪽이든 창의 아래에 적어 둔다.

const HOLD: float = 0.25                 # 뜨자마자 눌리는 사고를 막는 시간

var _done: Callable = Callable()         # 닫힐 때 부른다. 바꿨으면 true 를 준다
var _note: String = ""
var _root: Control = null
var _page: Control = null
var _rows: Array = []
var _prev: Control = null

# note 는 언제부터 바뀌는지 적는 줄이다. 창을 연 화면마다 다르다.
static func open(host: Node, note: String, done: Callable) -> LevelList:
	var o := LevelList.new()
	o._note = note
	o._done = done
	host.add_child(o)
	return o

func _init() -> void:
	layer = 60                           # 일시정지(50)보다 위
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	_prev = get_viewport().gui_get_focus_owner()
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(UiKit.INK, 0.90)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	_layout()
	get_viewport().size_changed.connect(_layout)
	UiKit.enter(_page, 0.0, 0.0, 0.14)

func _layout() -> void:
	if not is_inside_tree():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.x < 8.0:
		return
	var at: int = GameState.level
	for k in _rows.size():
		if is_instance_valid(_rows[k]) and (_rows[k] as Button).has_focus():
			at = k
	if _page != null:
		_root.remove_child(_page)
		_page.queue_free()
	_rows.clear()
	var tight: bool = view.y < 600.0
	var snug: bool = tight or OrientationGuard.is_touch_device()      # 손가락에 맞춰 줄이 높아지면 다섯 줄과 단추가 위아래로 다 들어가지 않는다
	_page = CenterContainer.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_page)
	var pad: Vector2 = UiKit.inset(14.0, 8.0) if tight else UiKit.inset(28.0, 10.0 if snug else 22.0)
	var box: PanelContainer = UiKit.panel(pad.x, pad.y)
	box.custom_minimum_size.x = minf(800.0, view.x - 40.0)
	_page.add_child(box)
	var v: VBoxContainer = UiKit.column(UiKit.S2 if not snug else UiKit.S1)
	box.add_child(v)
	var back: Button = UiKit.button("돌아가기", UiKit.NORMAL, UiKit.BODY, 160.0)
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.pressed.connect(_close.bind(false))
	var head: HBoxContainer = UiKit.row(UiKit.S3)
	var what: Label = UiKit.label("난이도", UiKit.HEAD if not tight else UiKit.BODY, UiKit.TEXT, 1)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(what)
	if snug:
		head.add_child(back)
	v.add_child(head)
	v.add_child(UiKit.gap(2.0 if not tight else 0.0))
	for k in Difficulty.on_offer():
		var b: Button = _row(k, tight)
		v.add_child(b)
		_rows.append(b)
	v.add_child(UiKit.gap(2.0 if not tight else 0.0))
	v.add_child(UiKit.para(_note, UiKit.read_size(tight), UiKit.SOFT))
	if GameState.legend_open:
		v.add_child(UiKit.para("난이도를 낮추면 전설 요원으로 되돌릴 수 없습니다." if Difficulty.one_life() else "전설 요원은 게임을 새로 시작할 때만 고를 수 있습니다.", UiKit.read_size(tight), UiKit.SOFT))
	if snug:
		v.add_child(UiKit.gap(4.0))
	else:
		v.add_child(back)
	_rows.append(back)
	UiKit.ring_focus(_rows)
	for b in _rows:
		UiKit.hover_focus(b as Button, HOLD)
	GameState.arm_focus_with_delay(self, _rows[at] as Button, HOLD)

# 난이도 하나가 한 줄이다. 왼쪽에 이름과 규칙, 오른쪽 끝에 점수의 배율을 적는다.
func _row(k: int, tight: bool) -> Button:
	var now: bool = k == GameState.level
	var b := Button.new()
	UiKit.sunken(b, 0.0, 0.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line: HBoxContainer = UiKit.row(UiKit.S3)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 16.0 if not tight else 10.0
	line.offset_right = -line.offset_left
	b.add_child(line)
	var mark: UiMark = UiMark.of("check", 18.0 if not tight else 14.0, UiKit.VEIL)
	mark.modulate.a = 1.0 if now else 0.0
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(mark)
	var says: VBoxContainer = UiKit.column(3 if not tight else 0)
	says.alignment = BoxContainer.ALIGNMENT_CENTER
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(says)
	says.add_child(UiKit.label(Difficulty.title(k), UiKit.BODY, UiKit.VEIL if now else UiKit.TEXT, 1))
	var about: Label = UiKit.para(Difficulty.ABOUT[k], UiKit.read_size(tight), UiKit.SOFT)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.add_child(about)
	var worth: Label = UiKit.label(Loc.t("점수 %d배") % Difficulty.SCORE[k], UiKit.read_size(tight), UiKit.TEXT, 1)
	worth.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(worth)
	UiKit.hug(b, says, 18.0 if not tight else 6.0)
	b.pressed.connect(_pick.bind(k))
	return b

func _pick(k: int) -> void:
	var fresh: bool = k != GameState.level
	if fresh:
		GameState.change_level(k)
	_close(fresh)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close(false)

func _close(fresh: bool) -> void:
	if is_queued_for_deletion():
		return
	SfxPlayer.play("ui_confirm" if fresh else "ui_cancel")
	if _prev != null and is_instance_valid(_prev) and _prev.is_inside_tree():
		_prev.grab_focus()
	queue_free()
	if _done.is_valid():
		_done.call(fresh)
