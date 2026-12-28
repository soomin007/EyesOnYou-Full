class_name ArchiveOverlay
extends Node

# ??? 맵 단말기 자막, 화면 하단 중앙에 발화자와 말이 한 줄씩 타자기로 찍힌다.
# 단말기에 남은 기록이라 지나간 두 줄이 위에 흐리게 남고, 새 줄이 그 아래에서 찍힌다.
# StageHiddenArchive._build_hidden_archive에서 단말기 트리거 시 play() 호출.
#
# lines: Array of {speaker: "VEIL-1"/"VEIL-2"/"VEIL", text: String, delay: float}
# 다 끝나면 finished 시그널 emit.

signal finished
signal cue(what: String)              # 말에 적힌 순간("act")이 왔다. 단말기 옆에 비친 요원이 움직인다

# 텍스트 속도, 사용자: "좀 늦춰줘". 기존 0.045 → 0.08로 한 박자 느리게.
const TYPE_INTERVAL: float = 0.08
# 시작 전 정지, 사용자: "시작하기 전에 1초 정도 딜레이".
const START_DELAY: float = 1.0

var layer: CanvasLayer
var panel: PanelContainer

const ROWS: int = 3
var _rows: Array = []        # 위에서 아래로 [발화자 라벨, 말 라벨]
var _log: Array = []         # 지금까지 찍힌 줄
var _live: Label = null      # 지금 찍히는 줄

var queued_lines: Array = []
var line_idx: int = 0
var current_full: String = ""
var revealed: int = 0
var typing: bool = false
var pause_remaining: float = 0.0
var t: float = 0.0
var _finalizing: bool = false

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
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(said)
		v.add_child(row)
		_rows.append([who, said])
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

func play(lines: Array) -> void:
	queued_lines = lines
	# -1로 시작 → _process가 pause_remaining 다 쓰고 line_idx += 1 = 0 → _start_line(line 0).
	line_idx = -1
	_finalizing = false
	panel.visible = true
	panel.modulate.a = 0.0
	panel.create_tween().tween_property(panel, "modulate:a", 1.0, 0.35)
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
	current_full = UiKit.fold(str(line.get("text", "")), UiKit.SAID, room, 0, _ink(str(line.get("speaker", ""))))
	revealed = 0
	t = 0.0
	typing = true
	pause_remaining = 0.0
	_log.append([str(line.get("speaker", "")), current_full])
	if line.has("act"):
		cue.emit(str(line["act"]))
	_refresh()
	if _live != null:
		_live.visible_characters = 0

# 끝의 세 줄을 다시 앉힌다. 같은 이가 이어 말하면 이름은 한 번만 적는다.
func _refresh() -> void:
	var from: int = maxi(0, _log.size() - ROWS)
	var above: String = ""
	_live = null
	for k in ROWS:
		var who: Label = _rows[k][0]
		var said: Label = _rows[k][1]
		said.visible_characters = -1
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
		said.add_theme_color_override("font_color", UiKit.TEXT if newest else UiKit.SOFT)
		if newest:
			_live = said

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
	if line_idx >= queued_lines.size():
		return
	if typing:
		t += delta
		if t >= TYPE_INTERVAL:
			t = 0.0
			revealed += Loc.pace()
			if revealed >= current_full.length():
				revealed = current_full.length()
				typing = false
				pause_remaining = float(queued_lines[line_idx].get("delay", 1.6))
			if _live != null:
				_live.visible_characters = TextUtil.keep_all(current_full.substr(0, revealed)).length() if typing else -1
		return
	# 줄 사이 침묵
	pause_remaining -= delta
	if pause_remaining <= 0.0:
		line_idx += 1
		_start_line()

func hide_panel() -> void:
	if panel != null:
		panel.visible = false

func _start_finalize() -> void:
	# 마지막 대사가 delay까지 다 보여진 시점. 한 박자 더 띄워두고 부드럽게 페이드아웃 후 finished.
	if _finalizing:
		return
	_finalizing = true
	if panel == null:
		emit_signal("finished")
		return
	var tw := panel.create_tween()
	tw.tween_interval(1.4)  # 마지막 대사 더 보여줌
	tw.tween_property(panel, "modulate:a", 0.0, 1.6)  # 부드러운 페이드아웃
	tw.tween_callback(func() -> void:
		if panel != null:
			panel.visible = false
		emit_signal("finished")
	)
