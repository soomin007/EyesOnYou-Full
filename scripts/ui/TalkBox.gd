class_name TalkBox
extends VBoxContainer

# 자막이 놓이는 자리. 또렷한 말은 한 번에 하나다. 앞의 말은 흐려진 채 밀려나고, 그 앞의 말은 읽을 만큼 보였으면 걷힌다.
# 보통은 화면 아래 가운데, 바닥 선보다 아래에 둔다. 바닥이 화면 끝에 가까운 방(보스전)에서는 여백을 줄이고 한 줄만 남긴다.
# 카메라가 고정된 방과 도전 방은 바닥의 함정과 요원을 가리지 않게 위쪽에 둔다(2026-08-15 지적).

const MARGIN: float = 44.0
const MOST_ROWS: int = 4           # 함께 떠 있을 줄 수. 넘으면 오래된 말부터 걷어 바닥 위의 요원을 덮지 않게 한다

var at_top: bool = false
var floor_y: Callable = Callable() # 바닥 선의 화면 y 를 돌려주는 함수. 없으면 여백만 지킨다
var lift: float = 0.0              # 첫 방의 조작 안내 줄 위로 올리는 높이
var thumbs: bool = true            # 터치 기기에서 양옆에 버튼이 있는 화면인가
var in_band: bool = false          # 위아래에 검은 띠가 걸린 장면. 아래 띠(64px) 속에 한 줄만 놓는다
var _shallow: bool = false

static func bottom() -> TalkBox:
	var b := TalkBox.new()
	b.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	b.grow_vertical = Control.GROW_DIRECTION_BEGIN
	b._dress()
	return b

static func top(y: float) -> TalkBox:
	var b := TalkBox.new()
	b.at_top = true
	b.set_anchors_preset(Control.PRESET_TOP_WIDE)
	b.offset_top = y
	b.offset_bottom = y
	b._dress()
	return b

func _dress() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)

func say(who: String, body: String, hold: float, fade_in: float = 0.3, cut: bool = false) -> TalkLine:
	if OS.has_environment("EOY_SAY_LOG"):      # 한 판에 몇 마디를 하는지 센다(python tools/campaign.py --say)
		print("[SAY] %s %d %s" % [who, GameState.current_stage, body.replace("\n", " / ")])
	_place()
	var live: Array = []   # 오래된 것부터
	for c in get_children():
		if c is TalkLine and not (c as TalkLine).gone:
			live.append(c)
			(c as TalkLine).recede()
	if at_top:
		live.reverse()
	# 말이 한꺼번에 몰리면 한 덩이까지는 더 남겨 둔다.
	var touch: bool = OrientationGuard.is_touch_device()
	var keep: int = 1 if _shallow or touch else 2
	for k in live.size():
		var old: TalkLine = live[k]
		var after: int = live.size() - k
		if after > keep or (after == keep and old.age > TalkLine.MIN_SHOWN):
			old.leave(0.15)
	var t: TalkLine = TalkLine.of(who, body, _room(), UiKit.BODY if touch else TalkLine.SIZE)
	var rows: int = t.rows
	for k in range(live.size() - 1, -1, -1):
		var past: TalkLine = live[k]
		if past.gone:
			continue
		rows += past.rows
		if rows > MOST_ROWS + (2 if touch else 0):
			past.leave(0.15)
	add_child(t)
	if at_top:
		move_child(t, 0)
	t.run(hold, fade_in, cut)
	return t

# 지금 또렷하게 떠 있는 말. 없으면 null
func newest() -> TalkLine:
	var last: TalkLine = null
	for c in get_children():
		var t := c as TalkLine
		if t != null and not t.gone and not t.receding and (last == null or t.age < last.age):
			last = t
	return last

# 글이 쓸 수 있는 폭. 터치 기기는 두 엄지의 버튼 사이만 쓴다.
func _room() -> float:
	var w: float = get_viewport_rect().size.x
	if OrientationGuard.is_touch_device() and not at_top and thumbs:
		return clampf(w - 800.0, 300.0, 560.0)
	return minf(820.0, w * 0.64)

func _place() -> void:
	if at_top:
		return
	var h: float = get_viewport_rect().size.y
	var m: float = (12.0 if OrientationGuard.is_touch_device() else MARGIN) + lift
	_shallow = false
	if in_band:
		m = 12.0
		_shallow = true
	elif floor_y.is_valid():
		var y: float = float(floor_y.call())
		if y > h * 0.5 and y < h and h - y < 44.0 + m:
			m = 12.0 + lift
			_shallow = true
	offset_top = -m
	offset_bottom = -m
