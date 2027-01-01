class_name DisposalChoiceOverlay
extends RefCounted

# 드라이브를 회수한 직후에 코어 복도(CoreTunnel)에서 뜬다. 회수한 드라이브(=VEIL 소스코드)를
# 어떻게 "처리"할지 4지선다 → on_picked.call(disposal_id) 후 오버레이 자동 정리.
# 화면은 드라이브 하나를 가운데 두고(DisposalArt), 초점이 온 처리에 맞춰 그 둘레가 바뀐다.
# 되돌릴 수 없는 일이라 한 번 누르는 것으로는 정해지지 않는다. 이름을 HOLD 초 동안 누르고 있어야 하고, 그동안 그림 속의 일이 실제로 나아간다.
# 중간에 떼면 되돌아가고, 다 누르면 화면이 조용히 어두워진 뒤에 넘어간다.
# 대사 문구는 플레이스홀더(사용자 검토 대기). 선택지 정의 단일 소스 = GameState.DISPOSAL_*.

const HOLD: float = 1.2      # 이만큼 누르고 있으면 정해진다(초). 불길과 문의 그림이 이 길이에 맞춰져 있다(tools/bake/story.py)
# 떼면 찬 것이 이 빠르기로 빠진다. 차는 것보다 느려서, 오래 누르고 있기 어려운 사람은 여러 번 눌러서도 정할 수 있다.
const BACK: float = 0.7
const DUSK: float = 0.95     # 다 누른 뒤 화면이 어두워지는 시간(초)

# 4종 처리, id / 이름 / 한 줄 설명. (문구는 플레이스홀더)
# 런타임 지역으로 둔다(_choices), id가 GameState.DISPOSAL_*(오토로드 멤버)라 const 컨텍스트엔 못 넣음.
static func _choices() -> Array:
	return [
		{"id": GameState.DISPOSAL_EXTRACT, "name": "반출", "desc": "의뢰인에게 넘긴다. 처음에 받은 임무 그대로다."},
		{"id": GameState.DISPOSAL_DESTROY, "name": "파기", "desc": "여기서 태운다. 아무도 가질 수 없게 된다."},
		{"id": GameState.DISPOSAL_CONCEAL, "name": "은닉", "desc": "빼돌려서 요원이 직접 보관한다. 보고하지 않는다."},
		{"id": GameState.DISPOSAL_LEAVE, "name": "잔류", "desc": "제자리에 다시 꽂는다. 빈손으로 나간다."},
	]

static func show(host: Node, on_picked: Callable) -> CanvasLayer:
	SfxPlayer.play("ui_pause_open")
	var layer := CanvasLayer.new()
	layer.layer = 42
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	# 안전판: 콜백 없이 외부 경로로 사라져도 paused 누락 차단(LevelUpOverlay와 동일).
	layer.tree_exited.connect(func() -> void:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			tree.paused = false
	)
	# 시간정지(자체), RefCounted라 get_tree()가 없어 메인 루프로 직접 설정.
	var tree0 := Engine.get_main_loop() as SceneTree
	if tree0 != null:
		tree0.paused = true

	var page := Page.new()
	page.host_layer = layer
	page.on_picked = on_picked
	layer.add_child(page)
	host.add_child(layer)
	return layer

static func _finish(layer: CanvasLayer, picked_id: String, on_picked: Callable) -> void:
	if not is_instance_valid(layer) or layer.is_queued_for_deletion():
		return   # 화면이 멈칫한 사이에 두 번 눌려도 한 번만 정한다
	layer.queue_free()
	if on_picked.is_valid():
		on_picked.call(picked_id)

# ── 화면 ──────────────────────────────────────────────────
class Page:
	extends Control

	var host_layer: CanvasLayer = null
	var on_picked: Callable = Callable()
	var _art: DisposalArt = null
	var _face: Control = null           # 글과 이름. 화면 크기가 바뀌면 다시 놓는다
	var _names: Array[Button] = []
	var _rail: Rail = null              # 초점이 온 이름의 빛
	var _say: Label = null              # 초점이 온 처리가 무엇을 하는 일인가
	var _how: Control = null            # 조작 안내
	var _held: String = ""              # 초점이 온 처리
	var _p: float = 0.0                 # 누르고 있는 정도. 1 이면 다 누른 것이다
	var _down: bool = false
	var _sealed: bool = false

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		_held = str(DisposalChoiceOverlay._choices()[0].get("id", ""))
		_art = DisposalArt.new()
		add_child(_art)
		_art.turn(_held)
		_layout(GameState.INPUT_LOCKOUT_DURATION)
		UiKit.hold_clicks(self, GameState.INPUT_LOCKOUT_DURATION)
		get_viewport().size_changed.connect(_layout.bind(0.05))
		GameState.input_kind_changed.connect(_on_input_kind_changed)
		UiKit.enter(self, 0.0, 0.0, 0.7)

	# 누르는 동안 그림 속의 일이 나아가고, 떼면 되돌아간다. 다 누른 뒤에도 그림은 멈추지 않는다.
	func _process(delta: float) -> void:
		if _sealed:
			_p += delta / HOLD
			_art.to(_p)
			return
		var was: float = _p
		var down: bool = false
		for b in _names:
			down = down or b.is_pressed()
		_p = minf(_p + delta / HOLD, 1.0) if down else maxf(_p - delta / HOLD * BACK, 0.0)
		if _down and not down and _p < 1.0:
			_remind()
		_down = down
		if _p != was:
			_art.to(_p)
			_rail.p = _p
		if _p >= 1.0:
			_seal()

	func _layout(hold: float) -> void:
		if not is_inside_tree() or _sealed:
			return
		var view: Vector2 = get_viewport().get_visible_rect().size
		if view.x < 8.0:
			return
		if _face != null:
			remove_child(_face)
			_face.queue_free()
		_face = Control.new()
		_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_face)
		var tight: bool = view.y < 600.0
		_seat_veil(tight)

		# 이름 넷의 가운데 줄에서 위아래로 물음, 설명, 조작 안내를 놓는다
		var fs: int = UiKit.read_size(tight)
		# 설명은 문장마다 줄이 바뀐다. 가장 긴 설명의 높이만큼 비워 두어야 고를 때마다 안내가 오르내리지 않는다.
		_say = _centered("", fs, UiKit.TEXT)
		var tell: float = 0.0
		for choice in DisposalChoiceOverlay._choices():
			_say.text = Loc.t(str((choice as Dictionary).get("desc", "")))
			tell = maxf(tell, _say.get_combined_minimum_size().y)
		_say.text = ""
		var mid: float = view.y - (106.0 if not tight else 76.0) - tell
		var line: float = 20.0 if not tight else 18.0
		var gap: float = 14.0 if not tight else 9.0
		var ask: Label = _centered("VEIL이 든 드라이브를 어떻게 하시겠습니까?", fs, UiKit.SOFT.lerp(UiKit.TEXT, 0.35))
		ask.position.y = mid - line - gap - ask.get_combined_minimum_size().y
		_say.position.y = mid + line + gap
		_how = _hint(view, tight)
		_how.position.y = _say.position.y + tell + gap

		var wide: float = minf((view.x - 48.0) / 4.0, 208.0)
		var tall: float = UiKit.touch()
		_names.clear()
		for entry in DisposalChoiceOverlay._choices():
			var choice: Dictionary = entry
			var cid: String = str(choice.get("id", ""))
			var b: Button = UiKit.hotspot()
			b.text = str(choice.get("name", ""))
			b.set_meta("id", cid)
			b.set_meta("desc", str(choice.get("desc", "")))
			b.add_theme_font_override("font", UiKit.font(1))
			b.add_theme_font_size_override("font_size", UiKit.HEAD)
			b.size = Vector2(wide, tall)
			b.position = Vector2(view.x * 0.5 + wide * (float(_names.size()) - 2.0), mid - tall * 0.5)
			b.focus_entered.connect(_on_focus.bind(cid))
			b.button_down.connect(_on_focus.bind(cid))
			UiKit.hover_focus(b, hold)
			_face.add_child(b)
			_names.append(b)
		UiKit.ring_focus(_names, false)
		_rail = Rail.new()
		var broad: float = 128.0
		for b in _names:
			broad = maxf(broad, b.get_combined_minimum_size().x + 36.0)
		_rail.size = Vector2(minf(broad, wide - 10.0), 44.0 if not tight else 38.0)
		_rail.position.y = mid - _rail.size.y * 0.5
		_rail.p = _p
		_face.add_child(_rail)
		_face.move_child(_rail, 0)
		_seat(false)
		# 이름은 별도 SFX 라 wire_sfx=false. 초점 소리는 _on_focus 가 낸다.
		GameState.arm_focus_with_delay(self, _button(_held), hold, false)

	# VEIL 한 마디. 작은 얼굴과 함께 위쪽에 신뢰 톤색으로 적는다.
	func _seat_veil(tight: bool) -> void:
		var top: VBoxContainer = UiKit.column(0)
		top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		top.offset_top = 36.0 if not tight else 14.0
		_face.add_child(top)
		var say: HBoxContainer = UiKit.row(UiKit.S3)
		say.alignment = BoxContainer.ALIGNMENT_CENTER
		var tone: Color = GameState.veil_tone_color()
		var pane: VisorPane = VisorPane.small(tone, 14.0, 4.0 if not tight else 1.0)
		pane.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pane.body.add_child(say)
		top.add_child(pane)
		say.add_child(UiKit.face("veil", 40.0 if not tight else 28.0))
		var fs: int = UiKit.SAID if not tight else UiKit.BODY
		say.add_child(UiKit.label("VEIL", fs, tone, UiKit.SAY))
		# 어투 밴드 스윕(2026-08-21): 기본 = 중립 보고체, warm만 부드럽게.
		say.add_child(UiKit.label("요원이 정해 주세요. 어느 쪽이든 따를게요.", fs, tone, UiKit.SAY))

	# 가운데로 맞춘 한 줄. 아래의 글은 모두 화면의 가운데 선을 따른다.
	func _centered(body: String, size_px: int, col: Color) -> Label:
		var l: Label = UiKit.label(body, size_px, col)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		_face.add_child(l)
		return l

	func _hint(view: Vector2, tight: bool) -> Control:
		if OrientationGuard.is_touch_device():
			return _centered("이름을 길게 눌러 결정", UiKit.read_size(tight), UiKit.SOFT)      # 방 위에 뜨면 배율이 작아지므로 한 단계 큰 글로 적는다
		var h: UiHint = UiHint.of(_keys(), 0.5, UiKit.NOTE)
		h.size = Vector2(view.x, 24.0 if tight else 28.0)
		_face.add_child(h)
		return h

	func _keys() -> String:
		return GameState.hint("←/→ : 이동   ENTER : 길게 눌러 결정", "D-Pad/스틱 : 이동   A : 길게 눌러 결정")

	func _on_input_kind_changed(_kind: String) -> void:
		if _how is UiHint:
			(_how as UiHint).text = _keys()

	func _button(cid: String) -> Button:
		for b in _names:
			if str(b.get_meta("id")) == cid:
				return b
		return _names[0]

	func _on_focus(cid: String) -> void:
		if _sealed or cid == _held:
			return
		SfxPlayer.play("ui_focus", 0.0)
		_held = cid
		_p = 0.0
		_rail.p = 0.0
		_art.turn(cid)
		_art.to(0.0)
		_seat(true)

	# 초점이 온 이름을 밝히고, 그리로 빛을 옮기고, 설명을 바꾼다.
	func _seat(slide: bool) -> void:
		for b in _names:
			var on: bool = str(b.get_meta("id")) == _held
			for k in ["font_color", "font_focus_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_disabled_color"]:
				b.add_theme_color_override(k, UiKit.LIT if on else (UiKit.TEXT if "hover" in k else UiKit.SOFT))
		var now: Button = _button(_held)
		_say.text = str(now.get_meta("desc"))
		var x: float = now.position.x + (now.size.x - _rail.size.x) * 0.5
		if not slide:
			_rail.position.x = x
			return
		var tw: Tween = _rail.create_tween().set_parallel(true)
		tw.tween_property(_rail, "position:x", x, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_say.modulate.a = 0.0
		tw.tween_property(_say, "modulate:a", 1.0, 0.24)

	# 다 차기 전에 손을 떼면 조작 안내를 한 번 밝힌다. 한 번 누르고 기다리는 사람이 누르고 있어야 하는 줄 알게 한다.
	func _remind() -> void:
		_how.modulate = Color(1.6, 1.6, 1.6)
		var tw: Tween = _how.create_tween()
		tw.tween_property(_how, "modulate", Color.WHITE, 0.9).set_ease(Tween.EASE_IN)

	# 정해졌다. 글이 먼저 사라지고, 그림 속의 일이 이어지는 채로 화면이 어두워진다.
	func _seal() -> void:
		_sealed = true
		for b in _names:
			b.disabled = true
			b.focus_mode = Control.FOCUS_NONE
		SfxPlayer.play("blackout_fade_in", -8.0, 1.0, "disposal_set")      # 이름을 따로 주어 "불이 꺼짐" 자막이 뜨지 않게 한다
		var dusk := ColorRect.new()
		dusk.color = Color(0.0, 0.0, 0.0, 0.0)
		dusk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(dusk)
		var tw: Tween = create_tween()
		tw.tween_property(_face, "modulate:a", 0.0, 0.3)
		tw.parallel().tween_property(dusk, "color:a", 1.0, DUSK).set_delay(0.35).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(0.15)
		tw.tween_callback(func() -> void: DisposalChoiceOverlay._finish(host_layer, _held, on_picked))

# 초점이 온 이름에 들어오는 빛. 누르고 있는 만큼 왼쪽부터 밝아진다.
class Rail:
	extends Control

	var p: float = 0.0:
		set(v):
			if v != p:
				p = v
				queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var box := Rect2(Vector2.ZERO, size)
		LightBox.band(get_canvas_item(), box.grow(-1.5), 0.0, Vector2.ONE * 3.0, UiKit.GLOW_DEEP)
		if p > 0.0:
			LightBox.band(get_canvas_item(), Rect2(0.0, 0.0, maxf(4.0, size.x * minf(p, 1.0)), size.y).grow(-1.5), 0.0, Vector2.ONE * 3.0, UiKit.GLOW_DOWN)
		LightBox.corners(get_canvas_item(), box, UiKit.HOLD)
