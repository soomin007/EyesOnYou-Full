class_name ReentryOverlay
extends RefCounted

# 기록 재진입(팔림프세스트), 타이틀에서 진입(replay_support_plan §2).
# 완주한 런의 막 경계 스냅샷(act0~4)을 골라 그 지점부터 재개한다. 재진입 지점이 곧 전략:
# 늦게 들어가면 빠르지만 바꿀 수 있는 게 적고(막5 = 처리 선택뿐), 일찍 들어가면 느리지만
# 맡길 장치와 진실(???)까지 갈아탈 수 있다(§2.3 속도 vs 가변성). Zero Escape "보이되 잠김" 문법.
# 처리만 다시 고르는 가장 짧은 길(드라이브 앞)은 본 결말을 모아 보는 표(EndingBook)에 있다. 아래의 "결말 기록" 단추로 연다.
# 구조는 DisposalChoiceOverlay 계열(static show → CanvasLayer). 문구는 초안(dialogue_review 대상).
# 기록 하나에 초점이 오면 화면 전체가 그 막의 장소(ActScene)로 바뀐다. 기록이 없는 막은 장소도 보이지 않는다.

const ROMAN: Array = ["I", "II", "III", "IV", "V"]

static func show(host: Node) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 42
	var page := Page.new()
	page.host_layer = layer
	page.prev_focus = host.get_viewport().gui_get_focus_owner()
	layer.add_child(page)
	host.add_child(layer)
	return layer

# 이 지점에서 아직 바꿀 수 있는 엔딩 축 안내(§2.3). 진실을 이미 목격한 기록은 결말이 진실로
# 수렴하므로(EndingResolver) 정직하게 고지, 다른 갈래를 원하면 더 이른 기록으로.
static func _mutable_hint(act: int, snap: Dictionary) -> String:
	if bool(snap.get("truth_seen", false)):
		return "없음. 이미 진실을 본 기록이라 결말이 정해져 있습니다."
	if act >= 3:
		return "드라이브 처리"
	if act == 2:
		return "드라이브 처리, ??? 방에 갈지 말지"
	return "드라이브 처리, 장치를 맡길지 끊을지, ??? 방에 갈지 말지"

static func pick(layer: CanvasLayer, act: int) -> void:
	if layer.is_queued_for_deletion() or not GameState.start_reentry(act):
		return
	SfxPlayer.play("skill_pick")
	var tree := Engine.get_main_loop() as SceneTree
	if is_instance_valid(layer):
		layer.queue_free()
	if tree != null:
		SceneRouter.go(tree, SceneRouter.CORE_TUNNEL if act == PalimpsestStore.DRIVE else SceneRouter.BRIEFING)

# ── 화면 ──────────────────────────────────────────────────
class Page:
	extends Control

	var host_layer: CanvasLayer = null
	var prev_focus: Control = null
	var _art: Control = null                 # 막 그림이 겹쳐 놓이는 자리
	var _scenes: Dictionary = {}             # 막 번호 → ActScene. 처음 볼 때 그린다
	var _list: Control = null
	var _rows: Array = []                    # 고를 수 있는 줄과 돌아가기
	var _act: int = -1

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var bg := ColorRect.new()
		bg.color = UiKit.INK
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(bg)
		_art = Control.new()
		_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_art)
		# 고르면 하던 판이 그 자리에서 지워진다. 타이틀의 버튼을 두 번 누른 손이 막 하나를 고르지 않게, 뜨고 1초 동안은 받지 않는다.
		if prev_focus != null:
			prev_focus.release_focus()
		_layout(GameState.INPUT_LOCKOUT_DURATION)
		UiKit.hold_clicks(self, GameState.INPUT_LOCKOUT_DURATION)
		get_viewport().size_changed.connect(_layout.bind(0.05))
		UiKit.enter(_list)

	func _layout(hold: float) -> void:
		if not is_inside_tree():
			return
		var view: Vector2 = get_viewport().get_visible_rect().size
		if view.x < 8.0:
			return
		if _list != null:
			remove_child(_list)
			_list.queue_free()
		_rows.clear()
		var tight: bool = view.y < 600.0
		var m: float = 64.0 if not tight else 24.0
		var wide: float = 600.0 if not tight else 500.0
		_list = Control.new()
		_list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_list)
		var v: VBoxContainer = UiKit.column(UiKit.S2 if not tight else 5)
		v.position = Vector2(m, 34.0 if not tight else 10.0)
		v.custom_minimum_size.x = wide
		_list.add_child(v)
		v.add_child(UiKit.label("기록 재진입", UiKit.DISPLAY if not tight else UiKit.HEAD, UiKit.TEXT, 1))
		v.add_child(UiKit.label("덮어쓴 기록에서 막 하나를 골라 그 지점부터 다시 시작합니다.", UiKit.read_size(tight), UiKit.SOFT))
		if GameState.has_run():
			v.add_child(UiKit.label("진행 중인 작전이 있습니다. 재진입하면 그 기록 위에 덮어씁니다.", UiKit.read_size(tight), UiKit.DANGER))
		v.add_child(UiKit.gap(4.0 if not tight else 0.0))
		# 막 다섯은 큰 판 하나에 판 얕은 홈이다. 저마다 두꺼운 누름쇠로 두면 산만하다.
		var into: VBoxContainer = v
		if UiKit.steel():
			var board: PanelContainer = UiKit.panel(20.0 if not tight else 18.0, 20.0 if not tight else 17.0)
			into = UiKit.column(UiKit.S1)
			board.add_child(into)
			v.add_child(board)
		for act in GameState.ACTS.size():
			var row: Button = _make_row(act, wide, tight)
			into.add_child(row)
			if not row.disabled:
				_rows.append(row)
		# 카드는 단추라서 안의 글을 따라 넓어지지 않는다. 가장 긴 줄에 맞춰 모두 함께 넓히고, 그만큼 그림을 옆으로 민다.
		var need: float = into.get_combined_minimum_size().x
		for c in into.get_children():
			if c.has_meta("body"):
				need = maxf(need, (c.get_meta("body") as Control).get_combined_minimum_size().x + (40.0 if not tight else 28.0))
		into.custom_minimum_size.x = need
		need = maxf(need, v.get_combined_minimum_size().x)
		var zoom: float = maxf(view.x / UiBackdrop.W, view.y / UiBackdrop.H)
		_art.position.x = clampf(m + need - 752.0 * zoom, 0.0, 190.0 * zoom)
		var back: Button = UiKit.button("돌아가기", UiKit.NORMAL, UiKit.BODY, 180.0)
		back.pressed.connect(_close)
		_list.add_child(back)
		var edge: Vector2 = Vector2(32.0, 28.0) if not tight else Vector2(20.0, 16.0)
		back.position = view - Vector2(180.0, UiKit.touch()) - edge
		if not GameState.endings_seen.is_empty():
			var book: Button = UiKit.button(Loc.t("결말 기록  %d / %d") % [GameState.endings_seen.size(), EndingBook.ORDER.size()], UiKit.NORMAL, UiKit.BODY, 180.0)
			book.pressed.connect(func() -> void: EndingBook.show(self))
			_list.add_child(book)
			# 폰에서는 목록이 화면 아래까지 내려와서 옆에 놓으면 마지막 막을 가린다. 위에 쌓는다.
			var by: Vector2 = book.get_combined_minimum_size()
			book.position = back.position - (Vector2(by.x + 14.0, 0.0) if not tight else Vector2(by.x - 180.0, UiKit.touch() + 10.0))
			_rows.append(book)
		_rows.append(back)
		UiKit.ring_focus(_rows, true)
		for b in _rows:
			UiKit.hover_focus(b as Button, hold)
		var want: Button = _rows[0]
		for b in _rows:
			if (b as Button).has_meta("act") and int((b as Button).get_meta("act")) == _act:
				want = b
		GameState.arm_focus_with_delay(self, want, hold)

	func _make_row(act: int, wide: float, tight: bool) -> Button:
		var d: Dictionary = GameState.ACTS[act]
		var snap: Dictionary = GameState.get_act_snapshot_summary(act)
		var have: bool = not snap.is_empty()
		var b := Button.new()
		UiKit.sunken(b, 0.0, 0.0)
		b.set_meta("act", act)
		b.custom_minimum_size = Vector2(wide, 92.0 if not tight else 72.0)
		b.disabled = not have
		b.focus_mode = Control.FOCUS_ALL if have else Control.FOCUS_NONE
		var pad: float = 20.0 if not tight else 14.0
		var v: VBoxContainer = UiKit.column(3 if not tight else 1)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_left = pad
		v.offset_right = -pad
		b.add_child(v)
		b.set_meta("body", v)
		var small: int = UiKit.read_size(tight)
		var head: HBoxContainer = UiKit.row(UiKit.S3)
		v.add_child(head)
		head.add_child(UiKit.label("ACT %s  %s" % [str(ROMAN[act]), Loc.t(str(d.get("name", "")))], UiKit.HEAD if not tight else UiKit.BODY, UiKit.TEXT if have else UiKit.SOFT, 1))
		if not have:
			head.add_child(UiMark.of("lock", 18.0 if not tight else 15.0, UiKit.SOFT))
		var from: Label = UiKit.label(Loc.t("스테이지 %d부터") % (GameState.act_start_stage(act) + 1), small, UiKit.SOFT)
		from.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		head.add_child(from)
		if not have:
			var none: HBoxContainer = UiKit.row(UiKit.S4)
			none.add_child(UiKit.label("기록 없음", small, UiKit.SOFT))
			none.add_child(UiKit.label("이 구간을 지나 완주하면 기록이 남습니다", small, UiKit.SOFT))
			v.add_child(none)
			return b
		b.pressed.connect(func() -> void: ReentryOverlay.pick(host_layer, act))
		b.focus_entered.connect(_show_act.bind(act))
		var facts: HBoxContainer = UiKit.row(UiKit.S4)
		v.add_child(facts)
		var items: Array = ["Lv %d" % int(snap.get("level", 1)), Loc.t("체력 %d") % int(snap.get("max_hp", 3)), Loc.t("스킬 %d") % int(snap.get("skill_count", 0))]
		for e in items:
			facts.add_child(UiKit.label(str(e), small, UiKit.TEXT))
		var held: Dictionary = snap.get("held", {})
		if not held.is_empty():
			var kept: HBoxContainer = UiKit.row(UiKit.S2)
			kept.add_child(UiKit.label("맡긴 장치", small, UiKit.TEXT))
			kept.add_child(UiMark.devices(13.0 if not tight else 11.0, UiKit.VEIL, held))
			facts.add_child(kept)
		if bool(snap.get("truth_seen", false)):
			facts.add_child(UiKit.label("진실 목격", small, UiKit.VEIL, 1))
		v.add_child(UiKit.label(Loc.t("여기서 바꿀 수 있는 것: %s") % Loc.t(ReentryOverlay._mutable_hint(act, snap)), small, UiKit.SOFT))
		return b

	# 고른 막의 장소로 화면을 바꾼다. 앞의 그림은 서서히 물러난다.
	func _show_act(act: int) -> void:
		if act == _act:
			return
		var old: Control = _scenes.get(_act) as Control
		_act = act
		if not _scenes.has(act):
			var made := ActScene.new(act, true)
			_art.add_child(made)
			made.dim(true, 0.0)
			made.modulate.a = 0.0
			_scenes[act] = made
		var now: Control = _scenes[act]
		now.visible = true
		_art.move_child(now, _art.get_child_count() - 1)
		now.modulate.a = 0.0
		var tw: Tween = now.create_tween()
		tw.tween_property(now, "modulate:a", 1.0, 0.30)
		if old != null:
			tw.tween_callback(func() -> void:
				if is_instance_valid(old) and _scenes.get(_act) != old:
					old.visible = false)

	func _input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_close()

	func _close() -> void:
		if prev_focus != null and is_instance_valid(prev_focus):
			prev_focus.grab_focus()
		if is_instance_valid(host_layer):
			host_layer.queue_free()
