class_name TalkBox
extends VBoxContainer

# 자막이 놓이는 자리. 말은 한 번에 하나다. 앞의 말은 다 읽을 만큼 보인 다음에 새 말이 오므로(StageSubtitles.wait_left), 새 말이 뜨면 바로 걷는다.
# 갑자기 끼어든 말이라 앞의 말이 막 뜬 참이면 잠깐 흐리게 남긴다. 그것도 바닥 선 위로 밀려 올라가 요원을 덮게 되면 걷는다.
# 전에는 지난 말을 늘 한 덩이 남겼는데, 문장마다 줄을 나눈 뒤로 네 줄이 되어 요원의 몸 위까지 올라왔다(2026-12-29).
# 보통은 화면 아래 가운데, 바닥 선보다 아래에 둔다. 바닥이 화면 끝에 가까운 방(보스전)에서는 여백을 줄이고 옆으로 길게 한 줄로 적는다.
# 카메라가 고정된 방은 바닥의 함정과 요원을 가리지 않게 위쪽에 둔다(2026-08-15 지적).

const MARGIN: float = 44.0
const NEAR: float = 12.0           # 바닥 선 아래가 좁을 때 화면 끝에서 띄우는 만큼
const PAD: float = 14.0            # 말 한 덩이의 위아래 여백
const SLACK: float = 8.0           # 바닥 선을 이만큼은 넘어도 된다. 바닥 판의 두께에 가린다
const MOST_ROWS: int = 3           # 바닥이 보이지 않는 자리에서 함께 떠 있을 줄 수
const GAP: float = 6.0

var at_top: bool = false
var floor_y: Callable = Callable() # 바닥 선의 화면 y 를 돌려주는 함수. 없으면 여백만 지킨다
var lift: float = 0.0              # 첫 방의 조작 안내 줄 위로 올리는 높이
var thumbs: bool = true            # 터치 기기에서 양옆에 버튼이 있는 화면인가
var in_band: bool = false          # 위아래에 검은 띠가 걸린 장면. 아래 띠(64px) 속에 한 줄만 놓는다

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
	add_theme_constant_override("separation", int(GAP))

# most_px 는 글자 크기의 한도다. 0 이면 자리에 맞춰 고른다. 작아지는 목소리에 쓰고, 그때는 외쳐도 커지지 않는다.
func say(who: String, body: String, hold: float, fade_in: float = 0.3, cut: bool = false, most_px: int = 0) -> TalkLine:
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
	var px: int = int(fit[0]) if most_px == 0 else mini(int(fit[0]), most_px)
	var t: TalkLine = TalkLine.of(who, body, float(fit[1]), px, int(fit[3]), [], most_px == 0)
	var tall: float = float(fit[2]) + _tall(t.rows, px, UiKit.PRIOR if UiKit.is_prior(who) else UiKit.SAY) + t._pace.taller
	var under: float = INF if at_top else _under() + SLACK
	if t._pace.taller > 0.0 and tall > under:      # 큰 글자 때문에 요원의 다리를 가리게 되면 키우지 않는다
		tall -= t._pace.taller
		t.free()
		t = TalkLine.of(who, body, float(fit[1]), px, int(fit[3]), [], false)
	var rows: int = t.rows
	for k in range(live.size() - 1, -1, -1):
		var past: TalkLine = live[k]
		rows += past.rows
		tall += GAP + past.size.y
		if k < live.size() - 1 or past.age > TalkLine.MIN_SHOWN or rows > MOST_ROWS or tall > under:
			past.hide()          # 자리를 바로 비운다. 흐려지는 동안 남겨 두면 새 말에 밀려 올라가 바닥 선에 걸친다
			past.leave(0.0)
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
# 여백을 줄이고, 옆으로 넓히고, 두 문장을 한 줄에 두고, 그래도 올라오면 한 단계 작게 적는다. 어떻게 적어도 올라오면 제 크기로 적는다
# (요원이 높이 올라가 바닥이 화면 끝에 걸린 때이거나, 줄을 나누어 적어 둔 말이다).
func _fit(body: String, ink: int) -> Array:
	var touch: bool = OrientationGuard.is_touch_device()
	var near: float = NEAR + (0.0 if in_band else lift)
	if touch or at_top:
		return [UiKit.BODY if touch else TalkLine.SIZE, _room(), near, TalkLine.most()]
	var wide: float = get_viewport_rect().size.x - 180.0      # 이름과 창의 여백을 뺀 폭
	var most: int = TalkLine.most()
	var ways: Array = [[TalkLine.SIZE, _room(), MARGIN + lift, most], [TalkLine.SIZE, _room(), near, most], [TalkLine.SIZE, wide, near, most],
		[TalkLine.SIZE, wide, near, 1], [UiKit.BODY, wide, near, most], [UiKit.BODY, wide, near, 1]]
	var under: float = _under()
	for k in range(1 if in_band else 0, ways.size()):
		var w: Array = ways[k]
		var px: int = int(w[0])
		var rows: int = UiKit.fold(body, px, float(w[1]), int(w[3]), ink).count("\n") + 1
		if _tall(rows, px, ink) + float(w[2]) <= under + SLACK:
			return w
	return ways[1]

# 말 한 덩이의 높이
static func _tall(rows: int, px: int, ink: int) -> float:
	return PAD + rows * UiKit.font(ink).get_height(px) + (rows - 1) * roundf(px * 0.34)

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
	offset_top = -m
	offset_bottom = -m
