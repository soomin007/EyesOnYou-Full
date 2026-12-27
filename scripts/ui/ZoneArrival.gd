class_name ZoneArrival
extends Control

# 막이 바뀌어 새 구역에 들어설 때 한 번 보여 주는 시설의 단면. 타고 온 열차가 들어와 서고, 지나온 방과 이번에 갈 수 있는 방에 불이 켜진다.
# 읽을 것이 거의 없는 그림 한 장이다. 아무 키나 누르거나 잠깐 지나면 걷히고, 고르는 일은 그다음에 한다(RouteMap).

signal over

const STAY: float = 1.5            # 열차가 선 다음 머무는 시간
const READ: float = 3.4            # 밑에 읽을 글이 있을 때
const DEAF: float = 0.35           # 앞 화면을 넘기던 손에 넘어가지 않게 한다
const ROLL: Vector2 = Vector2(0.5, 1.2)      # 숨어 있던 단계의 수가 드러나기 시작하는 때와 걸리는 시간

var art: RouteMapArt = null
var words: String = ""             # 그림 밑에 적는 한 줄. 비면 적지 않는다
var roll: Vector2i = Vector2i.ZERO # 단계의 총수가 이만큼에서 이만큼으로 늘어난다. 같으면 적지 않는다
var _t: float = 0.0
var _left: float = 0.0
var _say: Label = null
var _count: Label = null

static func of(picture: RouteMapArt, line: String, total: Vector2i) -> ZoneArrival:
	var z := ZoneArrival.new()
	z.art = picture
	z.words = line
	z.roll = total
	return z

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(art)
	_left = art.pull_in() + (READ if words != "" or roll.x != roll.y else STAY)
	if words != "":
		_say = UiKit.ground(UiKit.label(words, UiKit.SAID, UiKit.TEXT, UiKit.SAY))
		_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_say)
	if roll.x != roll.y:
		_count = UiKit.ground(UiKit.label("", UiKit.SAID, UiKit.TEXT, UiKit.SAY))
		_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_count)
	art.refit.connect(_seat)
	_seat()
	UiKit.enter(self, 0.0, 0.0, 0.3)

func _seat() -> void:
	if size.x < 8.0:
		return
	var tight: bool = size.y < 600.0
	var pad: float = 40.0 if not tight else 18.0
	var low: float = (78.0 if not tight else 66.0) if _say != null or _count != null else pad
	art.fit_in(Rect2(pad, pad, size.x - pad * 2.0, size.y - pad - low))
	for l: Label in [_say, _count]:
		if l == null:
			continue
		if l == _say:
			l.text = UiKit.fold(words, UiKit.SAID, size.x - 40.0, 0, UiKit.SAY)
		var tall: float = l.get_combined_minimum_size().y
		l.size = Vector2(size.x, tall)
		l.position = Vector2(0.0, size.y - low + (low - tall) * 0.4)

func _process(delta: float) -> void:
	_t += delta
	if _count != null:
		var k: float = clampf((_t - ROLL.x) / ROLL.y, 0.0, 1.0)
		_count.text = "STAGE %d / %d" % [GameState.current_stage + 1, roundi(lerpf(float(roll.x), float(roll.y), k))]
	if _t >= _left:
		_leave()

func _input(event: InputEvent) -> void:
	var hit: bool = event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch
	if not hit or not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if _t >= DEAF:
		_leave()

func _leave() -> void:
	set_process(false)
	set_process_input(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.emit()
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.28)
	tw.tween_callback(queue_free)
