class_name EndingBook
extends RefCounted

# 지금까지 본 결말을 모아 보는 표. 기록 재진입 화면에서 연다(docs/design/new_spine.md 8절).
# 가로는 드라이브의 처리 넷, 세로는 시설의 장치를 더 많이 맡긴 작전과 더 많이 끊은 작전이다. 본 칸에는 그림과 이름이 있고, 누르면 그 결말을 다시 본다.
# 못 본 칸은 비워 둔다. 줄과 칸의 이름이 곧 그 결말로 가는 길이라 따로 적지 않는다.
# 표 밖의 아홉째는 숨은 기록실에 다녀온 다음에야 자리가 보인다. 그 전에는 "3 / 9" 의 아홉이 여덟 칸과 맞지 않는 것이 전부이다.
# 아래의 단추로 드라이브 앞에 바로 서서 처리만 다시 고를 수 있다(PalimpsestStore.DRIVE).

const ART: String = "res://assets/baked/ending_tiles.webp"       # 아홉 그림을 세 줄로 이어 붙인 것. tools/bake/story.py tiles 가 만든다
const TILE: Vector2 = Vector2(384.0, 216.0)
const ORDER: Array = ["extract_hi", "destroy_hi", "conceal_hi", "leave_hi", "extract_lo", "destroy_lo", "conceal_lo", "leave_lo", "truth"]

static func show(host: Node) -> CanvasLayer:
	SfxPlayer.play("ui_pause_open")
	var layer := CanvasLayer.new()
	layer.layer = 43
	var page := Page.new()
	page.host_layer = layer
	page.prev_focus = host.get_viewport().gui_get_focus_owner()
	layer.add_child(page)
	host.add_child(layer)
	return layer

static var back: bool = false        # 표에서 고른 결말을 보는 중이다. 다 보면 크레딧이 아니라 이 표로 돌아온다(Ending, Title)

# 결말 하나를 바로 연다. 표에서 본 결말을 다시 볼 때와 설정의 디버그 탭이 함께 쓴다.
# 끝까지 간 판이 아니므로 아무것도 적지 않는다(debug_preview_run, GameState.record_ending). reset() 이 끈다.
static func replay(id: String, tree: SceneTree, from_book: bool = false) -> void:
	back = from_book
	GameState.hold_run()
	GameState.debug_preview_run = true
	var kept: bool = not id.ends_with("_lo")
	GameState.hold(GameState.DEVICES, 1 if kept else 2)
	GameState.trust_score = 12 if kept else 0
	GameState.swapped = id == EndingResolver.ENDING_SWAP
	GameState.truth_seen = id == EndingResolver.ENDING_TRUTH       # 진실은 다른 것과 상관없이 한 결말로 간다
	GameState.disposal_choice = GameState.DISPOSAL_EXTRACT if GameState.truth_seen else id.trim_suffix("_hi").trim_suffix("_lo")
	SceneRouter.go(tree, SceneRouter.ENDING)

static func tile(id: String) -> Texture2D:
	var k: int = ORDER.find(id)
	var cut := AtlasTexture.new()
	cut.atlas = load(ART) as Texture2D
	cut.region = Rect2(Vector2(float(k % 3), floorf(k / 3.0)) * TILE, TILE)
	return cut

# ── 화면 ──────────────────────────────────────────────────
class Page:
	extends Control

	var host_layer: CanvasLayer = null
	var prev_focus: Control = null
	var _list: Control = null

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		var bg := ColorRect.new()
		bg.color = UiKit.INK
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(bg)
		if prev_focus != null:
			prev_focus.release_focus()
		_layout(0.35)
		UiKit.hold_clicks(self, 0.35)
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
		var tight: bool = view.y < 600.0
		var fs: int = UiKit.read_size(tight)
		var m: float = 64.0 if not tight else 24.0
		_list = Control.new()
		_list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_list)

		var head: HBoxContainer = UiKit.row(UiKit.S5)
		head.position = Vector2(m, 34.0 if not tight else 10.0)
		_list.add_child(head)
		head.add_child(UiKit.label("엔딩 기록", UiKit.DISPLAY if not tight else UiKit.HEAD, UiKit.TEXT, 1))
		var count: Label = UiKit.label("%d / %d" % [EndingResolver.counted(GameState.endings_seen), ORDER.size()], UiKit.HEAD if not tight else UiKit.BODY, UiKit.SOFT)
		count.size_flags_vertical = Control.SIZE_SHRINK_END
		count.custom_minimum_size.y = 37.0 if not tight else 27.0
		head.add_child(count)
		var how: Label = UiKit.label("본 엔딩을 고르면 다시 볼 수 있습니다.", fs, UiKit.SOFT)
		how.size_flags_vertical = Control.SIZE_SHRINK_END
		how.custom_minimum_size.y = 33.0 if not tight else 26.0
		head.add_child(how)

		# 표. 판 하나에 칸이 여덟 있고, 오른쪽으로 떨어진 자리에 아홉째가 있다.
		var board: PanelContainer = UiKit.panel(0.0, 0.0)
		board.position = Vector2(m, 100.0 if not tight else 48.0)
		_list.add_child(board)
		var on: Control = Control.new()
		on.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board.add_child(on)
		var pad: Vector2 = Vector2(28.0, 22.0) if not tight else Vector2(20.0, 14.0)
		var gap: float = 14.0 if not tight else 8.0
		var aside: float = 34.0 if not tight else 20.0
		var rim: float = UiKit.KEY_RIM + 2.0 if UiKit.steel() else 2.0
		var w: float = floorf((view.x - m * 2.0 - pad.x * 2.0 - gap * 3.0 - aside) / 5.0)
		var pic: Vector2 = Vector2(w - rim * 2.0, roundf((w - rim * 2.0) * (0.5625 if not tight else 0.42)))
		var cell: Vector2 = Vector2(w, pic.y + rim + (40.0 if not tight else 32.0))
		var line: float = 30.0 if not tight else 23.0
		var y: float = pad.y
		for k in 4:
			var id: String = str(ORDER[k]).trim_suffix("_hi")
			var top: Label = UiKit.label(EndingResolver.disposal_label(id), UiKit.BODY if not tight else fs, UiKit.TEXT, 1)
			top.position = Vector2(pad.x + (w + gap) * k + rim, y)
			on.add_child(top)
		y += line
		var seen: Array = []
		for kept in [true, false]:
			var side: HBoxContainer = UiKit.row(UiKit.S3)
			side.position = Vector2(pad.x + rim, y)
			var marks: UiMark = UiMark.devices(13.0 if not tight else 11.0, UiKit.VEIL if kept else UiKit.SOFT)
			marks.mark([1, 1, 1, 1, 1] if kept else [2, 2, 2, 2, 2])
			side.add_child(marks)
			side.add_child(UiKit.label("맡긴 장치가 더 많은 작전" if kept else "끊은 장치가 더 많은 작전", fs, UiKit.SOFT))
			on.add_child(side)
			y += line - (4.0 if not tight else 1.0)
			for k in 4:
				var b: Button = _cell(str(ORDER[k + (0 if kept else 4)]), cell, pic, rim, tight)
				if b == null:
					on.add_child(_blank(Vector2(pad.x + (w + gap) * k, y), cell))
				else:
					b.position = Vector2(pad.x + (w + gap) * k, y)
					on.add_child(b)
					UiKit.fit(b.get_node("Name") as Control, pic.x - 8.0, 9)
					seen.append(b)
			y += cell.y + (18.0 if not tight else 8.0)
		var last: float = y - (18.0 if not tight else 8.0)
		var nine: Button = _cell(EndingResolver.ENDING_TRUTH, cell, pic, rim, tight)
		if nine != null or GameState.hidden_visit_count > 0:
			var at := Vector2(pad.x + (w + gap) * 3.0 + w + aside, roundf((pad.y + line + last - cell.y) * 0.5) if not EndingResolver.ENDING_SWAP in GameState.endings_seen else pad.y + line)
			var how9: Label = UiKit.label("??? 방에 다녀온 작전", fs, UiKit.SOFT)
			how9.position = at + Vector2(rim, -line + 4.0)
			on.add_child(how9)
			UiKit.fit(how9, w - rim)
			if nine == null:
				on.add_child(_blank(at, cell))
			else:
				nine.position = at
				on.add_child(nine)
				UiKit.fit(nine.get_node("Name") as Control, pic.x - 8.0, 9)
				seen.append(nine)
		var ten: Button = _cell(EndingResolver.ENDING_SWAP, cell, pic, rim, tight)      # 본 사람에게만 보인다. 몇 개라고 세지 않는다
		if ten != null:
			ten.position = Vector2(pad.x + (w + gap) * 3.0 + w + aside, last - cell.y)
			on.add_child(ten)
			UiKit.fit(ten.get_node("Name") as Control, pic.x - 8.0, 9)
			seen.append(ten)
		on.custom_minimum_size = Vector2(view.x - m * 2.0, last + pad.y)

		# 아래. 왼쪽은 드라이브 앞으로 가는 단추, 오른쪽은 나가는 단추이다.
		var edge: Vector2 = Vector2(m, 28.0) if not tight else Vector2(20.0, 14.0)
		var back: Button = UiKit.button("돌아가기", UiKit.NORMAL, UiKit.BODY, 180.0)
		back.pressed.connect(_close)
		_list.add_child(back)
		back.position = view - Vector2(180.0, UiKit.touch()) - edge
		var rows: Array = seen.duplicate()
		var drive: Dictionary = GameState.get_act_snapshot_summary(PalimpsestStore.DRIVE)
		if not drive.is_empty():
			var go: Button = UiKit.button("드라이브 처리부터 다시 시작", UiKit.NORMAL, UiKit.BODY)
			go.pressed.connect(func() -> void: ReentryOverlay.pick(host_layer, PalimpsestStore.DRIVE))
			_list.add_child(go)
			go.position = Vector2(m if not tight else edge.x, back.position.y)
			var note: HBoxContainer = UiKit.row(UiKit.S3)
			note.alignment = BoxContainer.ALIGNMENT_BEGIN
			var held: Dictionary = drive.get("held", {})
			if not held.is_empty():
				note.add_child(UiMark.devices(13.0 if not tight else 11.0, UiKit.VEIL, held))
			var running: bool = GameState.has_run()
			note.add_child(UiKit.label("진행 중인 작전이 있습니다. 여기서 다시 시작하면 그 작전은 지워집니다." if running else "드라이브를 어떻게 할지 다시 고르고 시설을 빠져나갑니다.",
				fs, UiKit.DANGER if running else UiKit.SOFT))
			# 단추 옆에 두면 긴 말에서 "돌아가기"를 덮는다. 단추 위의 빈 줄에 온전한 폭으로 놓는다.
			_list.add_child(note)
			note.position = Vector2(m, go.position.y - (34.0 if not tight else 28.0))
			UiKit.fit(note, view.x - m * 2.0)
			rows.append(go)
		rows.append(back)
		for b in rows:
			UiKit.hover_focus(b as Button, hold)
		GameState.arm_focus_with_delay(self, rows[0] as Button, hold)

	# 본 결말의 칸. 아직 보지 못했으면 null 이다.
	func _cell(id: String, box: Vector2, pic: Vector2, rim: float, tight: bool) -> Button:
		if not (id in GameState.endings_seen):
			return null
		var b: Button = UiKit.card()
		b.custom_minimum_size = box
		b.size = box
		b.set_meta("ending", id)
		var art: Control = null
		if id == EndingResolver.ENDING_SWAP:                  # 이 엔딩의 그림은 보랏빛이 된 VEIL 의 얼굴이다(EndingArt)
			art = ColorRect.new()
			(art as ColorRect).color = Color(0.035, 0.022, 0.060)
			var look := VeilFace.bust(pic.y)
			look.pose = Vector2.ZERO
			look.take()
			look.position = Vector2((pic.x - pic.y) * 0.5, 0.0)
			look.size = Vector2(pic.y, pic.y)
			art.add_child(look)
		else:
			var shot := TextureRect.new()
			shot.texture = EndingBook.tile(id)
			shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			art = shot
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.position = Vector2(rim, rim)
		art.size = pic
		art.clip_contents = true
		b.add_child(art)
		if UiKit.steel():
			b.add_child(UiKit.key_window(art))
		var name_: Label = UiKit.label(EndingResolver.get_ending_title(id), UiKit.BODY if not tight else UiKit.read_size(tight), UiKit.TEXT, 1)
		name_.position = Vector2(rim + 4.0, rim + pic.y)
		name_.size = Vector2(pic.x - 8.0, box.y - pic.y - rim * 1.5)
		name_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_.name = "Name"
		b.add_child(name_)
		b.pressed.connect(func() -> void: EndingBook.replay(id, get_tree(), true))
		return b

	func _blank(at: Vector2, box: Vector2) -> Panel:
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", SteelBox.of("slot") if UiKit.steel() else UiKit.plate("disabled"))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.position = at
		p.size = box
		return p

	func _input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_close()

	func _close() -> void:
		if prev_focus != null and is_instance_valid(prev_focus):
			prev_focus.grab_focus()
		if is_instance_valid(host_layer):
			host_layer.queue_free()
