class_name ArchiveOverlay
extends Node

# ??? 맵 단말기 자막, 화면 하단 중앙에 발화자와 말이 한 줄씩 타자기로 찍힌다.
# 단말기에 남은 기록이라 지나간 두 줄이 위에 흐리게 남고, 새 줄이 그 아래에서 찍힌다.
# StageHiddenArchive._build_hidden_archive에서 단말기 트리거 시 play() 호출.
#
# lines: Array of {speaker: "VEIL-1"/"VEIL-2"/"VEIL", text: String, delay: float}
# 다 끝나면 finished 시그널 emit. 스페이스를 누르면 나오던 줄이 다 나오고, 한 번 더 누르면 다음 줄로 간다. 누르고 있으면 줄이 빠르게 지나간다(LineKey).
# 처음 보는 기록도 그렇다. 전에는 이미 본 기록에서만 "건너뛰기"가 떴고, 누르면 남은 말이 한꺼번에 사라졌다(2026-12-31).

signal finished
signal cue(what: String)              # 말에 적힌 순간("act")이 왔다. 단말기 옆에 비친 요원이 움직인다

# 글자 하나가 나오는 사이. 사용자가 늦춰 달라고 해서 0.08 이었는데, 이제 문장 끝과 말줄임표에서 쉬고 느린 말은 따로 느려지므로 보통 말은 조금 빠르게 한다.
const STEP: float = 0.055
# 시작 전 정지, 사용자: "시작하기 전에 1초 정도 딜레이".
const START_DELAY: float = 1.0

var layer: CanvasLayer
var panel: PanelContainer

const ROWS: int = 3
var _rows: Array = []        # 위에서 아래로 [발화자 라벨, 말 라벨]
var _log: Array = []         # 지금까지 찍힌 줄
var _live: Control = null    # 지금 찍히는 줄. 그 줄의 말 라벨을 잠시 대신한다

var queued_lines: Array = []
var line_idx: int = 0
var _pace: SayPace = null
var typing: bool = false
var pause_remaining: float = 0.0
var t: float = 0.0
var playing: bool = false            # 기록이 나오는 중인가. 마지막 줄이 사라지는 동안까지 참이다
var agent: Player = null             # 말을 넘기는 글쇠가 점프와 같다. 기록이 나오는 동안은 뛰지 않는다
var key: LineKey = LineKey.new()
var _next: RecordKey = null
var _aside: bool = false             # 창 없이 넘기는 안내만 떠 있다. 기록이 끝난 다음 VEIL 이 말하는 동안이다
var _low: float = 0.0                # 이번 기록에서 창이 가장 길었을 때의 높이
var _fade: Tween = null

func _ready() -> void:
	add_to_group("records")
	layer = CanvasLayer.new()
	layer.layer = 25
	add_child(layer)

	panel = UiKit.screen(28.0, 18.0)
	panel.visible = false
	layer.add_child(panel)
	var v: VBoxContainer = UiKit.column(UiKit.S1)
	panel.add_child(v)
	for k in ROWS:
		var row: HBoxContainer = UiKit.row(UiKit.S4)
		var who: Label = UiKit.label(" ", UiKit.SAID, UiKit.SOFT, UiKit.OLD)
		who.custom_minimum_size.x = 116.0
		who.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(who)
		var said: Label = UiKit.label(" ", UiKit.SAID, UiKit.TEXT, UiKit.OLD)
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(said)
		v.add_child(row)
		_rows.append([who, said])
	_next = RecordKey.next(key)
	_next.resized.connect(_place)
	layer.add_child(_next)
	_place()
	get_viewport().size_changed.connect(_place)
	panel.minimum_size_changed.connect(_place)

# 화면 위 가운데. 아래에 두면 단말기 옆에 비친 요원의 발을 가린다.
func _place() -> void:
	if not panel.is_inside_tree():
		return
	var view: Vector2 = panel.get_viewport_rect().size
	var w: float = minf(960.0, view.x - 320.0)
	panel.size = Vector2(w, 0.0)
	var y: float = view.y * (0.24 if OrientationGuard.is_touch_device() else 0.15)
	panel.position = Vector2((view.x - w) * 0.5, y)
	# 넘기는 안내는 창의 오른쪽 아래에 앉힌다. 위에는 체력과 점수가 있다. 창은 말의 크기를 따라 늘었다 줄었다 하므로, 한 번 내려간 자리에서 다시 올라오지 않게 해서 덜 움직인다.
	_low = maxf(_low, panel.size.y)
	_next.position = Vector2((view.x + w) * 0.5 - _next.size.x, y + _low + 8.0)
	if _aside and not OrientationGuard.is_touch_device():
		_next.position = view - _next.size - Vector2(24.0, 24.0)

# 창 없이 넘기는 안내만 띄우거나 거둔다. 자막으로 말하는 동안에는 화면의 오른쪽 아래에 둔다.
func aside(on: bool) -> void:
	_aside = on
	_low = 0.0
	_place()
	_next.offer(on)

func play(lines: Array) -> void:
	queued_lines = lines
	playing = true
	_aside = false
	_low = 0.0
	# -1로 시작 → _process가 pause_remaining 다 쓰고 line_idx += 1 = 0 → _start_line(line 0).
	line_idx = -1
	panel.visible = true
	panel.modulate.a = 0.0
	_fresh_fade().tween_property(panel, "modulate:a", 1.0, 0.35)
	_next.offer(true)
	# 시작 전 한 박자, 텍스트가 갑자기 떠오르는 느낌 줄이고 패널이 인지된 뒤 전개.
	_log.clear()
	_refresh()
	typing = false
	pause_remaining = START_DELAY
	t = 0.0

func _start_line() -> void:
	if line_idx >= queued_lines.size():
		typing = false
		_start_finalize()
		return
	var line: Dictionary = queued_lines[line_idx]
	# 말은 다 찍혔을 때의 폭으로 미리 나눠 둔다. 찍는 동안 낱말이 다음 줄로 튀지 않는다.
	var room: float = maxf(240.0, panel.size.x - 56.0 - 116.0 - float(UiKit.S4) - 2.0)
	_pace = SayPace.of(str(line.get("text", "")), UiKit.SAID, room, 0, _ink(str(line.get("speaker", ""))), line.get("beat", []), true, STEP / float(Loc.pace()))
	t = 0.0
	typing = true
	pause_remaining = 0.0
	_log.append([str(line.get("speaker", "")), _pace.raw])
	if line.has("act"):
		cue.emit(str(line["act"]))
	_refresh()
	_pace.put(_live, 0.0)

# 끝의 세 줄을 다시 앉힌다. 같은 이가 이어 말하면 이름은 한 번만 적는다.
func _refresh() -> void:
	var from: int = maxi(0, _log.size() - ROWS)
	var above: String = ""
	if _live != null:
		_live.get_parent().remove_child(_live)
		_live.queue_free()
		_live = null
	for k in ROWS:
		var who: Label = _rows[k][0]
		var said: Label = _rows[k][1]
		said.show()
		SayPace.seat(who, 0.0)
		if from + k >= _log.size():
			who.text = " "
			said.text = " "
			continue
		var sp: String = str(_log[from + k][0])
		var newest: bool = from + k == _log.size() - 1
		who.text = sp if sp != above else " "
		above = sp
		var col: Color = _speaker_color(sp)
		for l in _rows[k]:
			(l as Label).add_theme_font_override("font", UiKit.font(_ink(sp)))
		who.add_theme_color_override("font_color", col if newest else col.lerp(UiKit.PLATE, 0.25))
		said.text = TextUtil.keep_all(str(_log[from + k][1]))
		said.add_theme_color_override("font_color", UiKit.SOFT)
		if newest:                # 지금 하는 말은 크기가 섞일 수 있어 따로 앉힌다. 지나간 말은 제 크기로 돌아간다
			said.hide()
			_live = _pace.node(UiKit.TEXT)
			_live.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			said.get_parent().add_child(_live)
			SayPace.seat(who, _pace.drop)

# 첫 번째 VEIL 은 케이블과 최종 보스에서 듣는 그 글씨와 보랏빛 그대로 말한다. 이름을 풀어 말하지 않아도 같은 목소리임을 안다.
func _ink(sp: String) -> int:
	return UiKit.PRIOR if sp == "VEIL-1" else UiKit.OLD

func _speaker_color(sp: String) -> Color:
	match sp:
		"VEIL-1":
			return UiKit.RIVAL
		"VEIL-2":
			return Color(0.85, 0.78, 0.45)
		"VEIL":
			return UiKit.VEIL
	return UiKit.SOFT

func _process(delta: float) -> void:
	if playing:
		if agent != null:
			agent.no_jump = 0.2
		if key.tick(delta):
			_push()
	if line_idx >= queued_lines.size():
		return
	if typing:
		t += delta
		_pace.put(_live, t)
		if t >= _pace.total:
			_said()
		return
	# 줄 사이 침묵
	pause_remaining -= delta
	if pause_remaining <= 0.0:
		line_idx += 1
		_start_line()

func _said() -> void:
	typing = false
	pause_remaining = float(queued_lines[line_idx].get("delay", 1.6))

# 글쇠를 눌렀다. 나오던 줄은 다 나오고, 다 나온 줄이면 다음 줄로 간다. 마지막 줄 다음에는 창이 닫힌다.
func _push() -> void:
	if typing:
		_pace.put(_live, INF)
		_said()
	elif line_idx < queued_lines.size() - 1:
		line_idx += 1
		_start_line()
	else:
		_end()

# 창의 밝기를 바꾸는 일은 하나만 돈다. 끝내고 곧바로 다시 틀면 앞의 것이 남아서 새로 뜬 창을 지운다.
func _fresh_fade() -> Tween:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = panel.create_tween()
	return _fade

# 끝났다고 알리지 않고 창만 닫는다. 기록이 나오는 도중에 방을 나갈 때 쓴다.
func shut() -> void:
	playing = false
	typing = false
	line_idx = queued_lines.size()
	if _fade != null and _fade.is_valid():
		_fade.kill()
	panel.visible = false
	_next.offer(false)

func _end() -> void:
	if playing:
		shut()
		finished.emit()

func _start_finalize() -> void:
	# 마지막 대사가 delay까지 다 보여진 시점. 한 박자 더 띄워두고 부드럽게 페이드아웃 후 finished.
	var tw: Tween = _fresh_fade()
	tw.tween_interval(1.4)  # 마지막 대사 더 보여줌
	tw.tween_property(panel, "modulate:a", 0.0, 1.6)  # 부드러운 페이드아웃
	tw.tween_callback(_end)
