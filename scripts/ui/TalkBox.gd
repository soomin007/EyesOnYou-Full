class_name TalkBox
extends VBoxContainer

# 자막이 놓이는 자리. 또렷한 말은 한 번에 하나다. 앞의 말은 흐려진 채 밀려나고, 그 앞의 말은 읽을 만큼 보였으면 걷힌다.
# 보통은 화면 아래 가운데, 바닥 선보다 아래에 둔다. 바닥이 화면 끝에 가까운 방(보스전)에서는 여백을 줄이고 옆으로 길게 한 줄로 적는다.
# 카메라가 고정된 방과 도전 방은 바닥의 함정과 요원을 가리지 않게 위쪽에 둔다(2026-08-15 지적).

const MARGIN: float = 44.0
const NEAR: float = 12.0           # 바닥 선 아래가 좁을 때 화면 끝에서 띄우는 만큼
const PAD: float = 14.0            # 말 한 덩이의 위아래 여백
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
	var fit: Array = _fit(body, UiKit.PRIOR if UiKit.is_prior(who) else UiKit.SAY)
	_place(float(fit[2]))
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
	var t: TalkLine = TalkLine.of(who, body, float(fit[1]), int(fit[0]))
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

# 말의 크기와 폭과, 화면 끝에서 띄울 만큼을 고른다. 바닥 선 위로 올라와 요원의 다리를 가릴 말은
# 여백을 줄이고, 옆으로 넓히고, 그래도 올라오면 한 단계 작게 적는다. 어떻게 적어도 올라오면 제 크기로 적는다
# (요원이 높이 올라가 바닥이 화면 끝에 걸린 때이거나, 줄을 나누어 적어 둔 말이다).
func _fit(body: String, ink: int) -> Array:
	var touch: bool = OrientationGuard.is_touch_device()
	var near: float = NEAR + (0.0 if in_band else lift)
	if touch or at_top:
		return [UiKit.BODY if touch else TalkLine.SIZE, _room(), near]
	var wide: float = get_viewport_rect().size.x - 180.0      # 이름과 창의 여백을 뺀 폭
	var ways: Array = [[TalkLine.SIZE, _room(), MARGIN + lift], [TalkLine.SIZE, _room(), near], [TalkLine.SIZE, wide, near], [UiKit.BODY, wide, near]]
	var under: float = _under()
	for k in range(1 if in_band else 0, ways.size()):
		var w: Array = ways[k]
		var px: int = int(w[0])
		var rows: int = UiKit.fold(body, px, float(w[1]), TalkLine.ROWS, ink).count("\n") + 1
		var tall: float = PAD + rows * UiKit.font(ink).get_height(px) + (rows - 1) * roundf(px * 0.34)
		if tall + float(w[2]) <= under + 8.0:
			return w
	return ways[1]

# 바닥 선 아래에 남은 높이. 바닥이 보이지 않으면 재지 않는다.
func _under() -> float:
	if in_band:
		return 64.0
	if not floor_y.is_valid():
		return INF
	var h: float = get_viewport_rect().size.y
	var y: float = float(floor_y.call())
	return h - y if y > h * 0.5 and y < h else INF

func _place(m: float = -1.0) -> void:
	if at_top:
		return
	if m < 0.0:
		m = float(_fit("", UiKit.SAY)[2])
	_shallow = in_band or m < MARGIN + lift
	offset_top = -m
	offset_bottom = -m
