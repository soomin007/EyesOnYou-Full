class_name BossBar
extends PanelContainer

# 보스의 체력 막대. 전투 화면 위 가운데 띠(StageHud.strip)의 첫 줄에 놓이고, 이름은 막대 왼쪽에 쓴다.
# 길이와 색은 싸움을 맡은 쪽(SentinelDirector, TrialHall)이 fill 에 바로 쓴다. 전체 폭은 W 다.
# 방금 깎인 몫은 옅은 색으로 남았다가 따라 줄어든다. 한 방이 얼마나 들어갔는지 눈으로 잰다.

const W: float = 400.0
const H: float = 8.0
const LATE: Color = Color(1.0, 0.94, 0.88, 0.62)

var fill: ColorRect = null
var _late: ColorRect = null
var _wait: float = 0.0
var _hold: float = 0.0                   # 크게 깎인 몫을 밝게 남겨 두는 동안
var _seen: float = W

# marks 는 단계가 바뀌는 자리(0~1).
static func of(who: String, tone: Color, col: Color, marks: Array = []) -> BossBar:
	var b := BossBar.new()
	b.add_theme_stylebox_override("panel", UiKit.shade(14.0, 7.0))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var r: HBoxContainer = UiKit.row(12)
	b.add_child(r)
	r.add_child(UiKit.label(who, UiKit.SAID, tone, UiKit.SAY))
	var track := ColorRect.new()
	track.color = Color(UiKit.SOFT.r, UiKit.SOFT.g, UiKit.SOFT.b, 0.24)
	track.custom_minimum_size = Vector2(W, H)
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(track)
	b._late = _strip_of(track, LATE, W)
	b.fill = _strip_of(track, col, W)
	for m in marks:
		var tick: ColorRect = _strip_of(track, UiKit.INK, 2.0)
		tick.position.x = W * float(m) - 1.0
	return b

static func _strip_of(track: ColorRect, col: Color, w: float) -> ColorRect:
	var c := ColorRect.new()
	c.color = col
	c.size = Vector2(w, H)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(c)
	return c

# 싸움을 도중의 단계부터 다시 시작할 때의 길이. 방금 깎인 것이 아니므로 옅은 몫을 남기지 않는다.
func start_at(k: float) -> void:
	fill.size.x = W * k
	_late.size.x = fill.size.x
	_seen = fill.size.x

# 한 번에 크게 깎였다. 빠진 몫이 0.9초 동안 하얗게 남았다가 줄어들고, 막대가 한 번 튄다.
func knock() -> void:
	_hold = 0.9
	_late.color = Color(1.0, 1.0, 1.0, 0.95)
	pivot_offset = size * 0.5
	scale = Vector2(1.05, 1.22)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	var w: float = fill.size.x
	if w < _seen - 0.5:
		_wait = 0.35
	_seen = w
	if _hold > 0.0:
		_hold -= delta
		_wait = maxf(_wait, 0.05)
		if _hold <= 0.0:
			create_tween().tween_property(_late, "color", LATE, 0.4)
	_wait = maxf(0.0, _wait - delta)
	if w >= _late.size.x:
		_late.size.x = w
	elif _wait <= 0.0:
		_late.size.x = move_toward(_late.size.x, w, delta * maxf(120.0, (_late.size.x - w) * 5.0))

# 싸움이 끝나면 서서히 걷는다.
func leave(dur: float = 0.6) -> void:
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, dur)
	tw.tween_callback(queue_free)
