class_name BestiaryOverlay
extends RefCounted

# 적 첫 조우 시 일시정지하고 도감 카드 한 장을 띄움.
# 멈춘 화면에서 그 적만 남기고 둘레를 어둡게 닫은 뒤, VEIL 이 표시한 고리 옆에 관찰 메모를 단다.
# 동시 조우가 발생해도 한 번에 하나만 표시되도록 정적 플래그로 가드.

static var _active: bool = false

static func is_active() -> bool:
	return _active

static func show_card(host: Node, enemy_id: String) -> CanvasLayer:
	if _active:
		return null
	var data: Dictionary = BestiaryData.get_data(enemy_id)
	if data.is_empty():
		return null
	_active = true
	host.get_tree().paused = true
	SfxPlayer.play("bestiary_first_seen")

	var layer := CanvasLayer.new()
	layer.layer = 45
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	# 안전판: layer가 _close 콜백 없이 외부 경로(host free 등)로 사라져도 _active/paused 누락 차단.
	layer.tree_exited.connect(_on_layer_gone)

	var page := Page.new()
	page.host_layer = layer
	page.enemy_id = enemy_id
	page.data = data
	page.subject = _find_subject(host, enemy_id)
	layer.add_child(page)
	host.add_child(layer)
	return layer

# 방금 마주친 그 개체. 못 찾으면 null 이고, 그때는 카드가 가운데에 그림과 함께 뜬다.
static func _find_subject(host: Node, enemy_id: String) -> Node2D:
	var tree: SceneTree = host.get_tree()
	var p: Node2D = tree.get_first_node_in_group("player") as Node2D
	var best: Enemy = null
	for node in tree.get_nodes_in_group("enemy"):
		var n: Enemy = node as Enemy
		if n == null or n.behavior == null:
			continue
		if not (n.elite if enemy_id == "elite" else n.behavior.id == enemy_id):
			continue
		if best == null or (p != null and n.global_position.distance_squared_to(p.global_position) < best.global_position.distance_squared_to(p.global_position)):
			best = n
	return best

# 행동 단서 단어만 밝고 굵게 적는다. 정보를 글로 풀지 않고 시선만 유도.
static func _highlight_keywords(text: String) -> String:
	# 다른 말로 옮길 때도 한 줄로 두고, 도감 글에 그 모양 그대로 나오는 낱말만 적는다.
	var keywords: PackedStringArray = Loc.t("느낌표|노랗게|붉게 깜빡|하얗게 변하며 멈추면|폭탄|따라 올라오지 않습니다|방패에 튕깁니다|밀친 직후|바닥에 붉게|바싹 붙으면|보랏빛 원|안테나가 올라가면|보랏빛 계급장").split("|", false)
	var result: String = TextUtil.keep_all(text)
	for k in keywords:
		var word: String = str(k)
		result = result.replace(TextUtil.keep_all(word), "[b][color=#%s]%s[/color][/b]" % [UiKit.TEXT.to_html(false), TextUtil.keep_all(word)])
	return result

static func _close(layer: CanvasLayer) -> void:
	_active = false
	if not is_instance_valid(layer):
		return
	var tree := layer.get_tree()
	if tree != null:
		tree.paused = false
	layer.queue_free()

# layer가 _close 경로 외(scene 전환, host free 등)로 tree에서 빠질 때 호출. 안전판.
static func _on_layer_gone() -> void:
	_active = false
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.paused = false

# ── 화면 ──────────────────────────────────────────────────
class Page:
	extends Control

	const RING: float = 66.0

	var host_layer: CanvasLayer = null
	var enemy_id: String = ""
	var data: Dictionary = {}
	var subject: Node2D = null
	var _body: Control = null
	var _shade: MeshInstance2D = null
	var _card: PanelContainer = null
	var _seen: bool = false
	var _at: Vector2 = Vector2.ZERO
	var _edge: Vector2 = Vector2.ZERO       # 고리에서 나온 줄이 닿는 카드의 모서리
	var _open: float = 0.0                  # 0 에서 1 로. 고리가 적에게 모여든다

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		_layout()
		UiKit.hold_clicks(self, GameState.INPUT_LOCKOUT_DURATION)
		get_viewport().size_changed.connect(_layout)
		create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_property(self, "_open", 1.0, 0.32)

	func _process(_delta: float) -> void:
		if not _seen:
			return
		# 카메라는 멈춘 뒤에도 제자리를 찾아 조금 더 움직인다. 고리와 카드가 그 적을 따라간다.
		var now: Vector2 = _spot()
		if now.distance_to(_at) > 0.4:
			_at = now
			_seat()
		if _open < 1.0:
			queue_redraw()

	# 그 적의 몸 한가운데가 화면에서 어디인가
	func _spot() -> Vector2:
		if subject == null or not is_instance_valid(subject):
			return _at
		for c in subject.get_children():
			if c is CollisionShape2D:
				return (c as CollisionShape2D).get_global_transform_with_canvas().origin
		return subject.get_global_transform_with_canvas().origin

	func _layout() -> void:
		if not is_inside_tree():
			return
		var view: Vector2 = get_viewport().get_visible_rect().size
		if view.x < 8.0:
			return
		if _body != null:
			remove_child(_body)
			_body.queue_free()
		_body = Control.new()
		_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_body.show_behind_parent = true
		add_child(_body)
		_seen = false
		if subject != null and is_instance_valid(subject):
			_at = _spot()
			_seen = Rect2(Vector2(40.0, 40.0), view - Vector2(80.0, 80.0)).has_point(_at)
		var p := MeshPainter.new()
		if _seen:
			UiInk.iris(p, Vector2.ZERO, [[RING, 0.0], [RING + 34.0, 0.50], [RING + 130.0, 0.80], [560.0, 0.88], [2400.0, 0.90]], UiKit.INK)
		else:
			p.rect(0.0, 0.0, view.x, view.y, Color(UiKit.INK.r, UiKit.INK.g, UiKit.INK.b, 0.86))
		_shade = p.commit(_body, 0, "Shade")

		var wide: float = 452.0
		var card: PanelContainer = null
		var v: VBoxContainer = UiKit.column(UiKit.S3)
		if UiKit.steel():
			# 적을 짚은 고리에서 이어지는 VEIL 의 창이다. 시설의 판이 아니라 바이저에 뜬다.
			var pane: VisorPane = VisorPane.of(UiKit.VEIL, 24.0, 20.0)
			pane.fill = 0.94
			pane.over = 6.0
			pane.body.add_child(v)
			pane.close_in(18.0, true)
			card = pane
		else:
			card = UiKit.panel(24.0, 20.0, 0.98)
			card.add_child(v)
		card.custom_minimum_size.x = wide
		_body.add_child(card)
		if not _seen:
			v.add_child(UiKit.gap(4.0))
			var icon := EnemyIcon.new()
			icon.enemy_id = enemy_id
			icon.custom_minimum_size = Vector2(132.0, 104.0)
			icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(icon)
		var head: HBoxContainer = UiKit.row(UiKit.S3)
		v.add_child(head)
		head.add_child(UiKit.label(str(data.get("name", "???")), UiKit.HEAD, UiKit.TEXT, 1))
		var met: Label = UiKit.label("처음 만난 적", UiKit.BODY, UiKit.VEIL)
		met.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		head.add_child(met)
		# 관찰 메모, 짧은 행동 단서. 공략은 플레이로 알아가게 (글로 풀지 않음).
		var blurb := RichTextLabel.new()
		blurb.bbcode_enabled = true
		blurb.fit_content = true
		blurb.scroll_active = false
		blurb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		blurb.add_theme_font_override("normal_font", UiKit.font(0))
		blurb.add_theme_font_override("bold_font", UiKit.font(1))
		blurb.add_theme_font_size_override("normal_font_size", UiKit.BODY)
		blurb.add_theme_font_size_override("bold_font_size", UiKit.BODY)
		blurb.add_theme_color_override("default_color", Color(0.74, 0.79, 0.86))
		blurb.add_theme_constant_override("line_separation", 5)
		blurb.text = BestiaryOverlay._highlight_keywords(UiKit.break_sentence(str(data.get("blurb", "")), UiKit.BODY, wide - 48.0))
		blurb.custom_minimum_size = Vector2(wide - 48.0, 0.0)
		v.add_child(blurb)
		v.add_child(UiKit.gap(2.0))
		var btn: Button = UiKit.button("확인", UiKit.STRONG, UiKit.BODY, 150.0)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		btn.pressed.connect(func() -> void: BestiaryOverlay._close(host_layer))
		# ESC로도 닫히게, 단축키(ui_cancel) 부여. 모달+일시정지 중이라 충돌 없음.
		# (단축키는 _unhandled_input보다 먼저 소비 → Stage의 pause 토글로 새지 않음.)
		var sc := Shortcut.new()
		var esc_ev := InputEventAction.new()
		esc_ev.action = "ui_cancel"
		var evs: Array[InputEvent] = []
		evs.append(esc_ev)
		sc.events = evs
		btn.shortcut = sc
		v.add_child(btn)

		_card = card
		_card.size = Vector2(wide, card.get_combined_minimum_size().y)
		_seat()
		UiKit.enter(card, 0.06, 0.0, 0.2)
		GameState.arm_focus_with_delay(self, btn)

	# 조리개와 고리는 그 적에게, 카드는 자리가 넉넉한 쪽에 단다.
	func _seat() -> void:
		var view: Vector2 = get_viewport().get_visible_rect().size
		var s: Vector2 = _card.size
		if _seen:
			_shade.position = _at
			var right: bool = _at.x < view.x * 0.5
			var x: float = _at.x + RING + 56.0 if right else _at.x - RING - 56.0 - s.x
			_card.position = Vector2(clampf(x, 24.0, view.x - s.x - 24.0), clampf(_at.y - s.y * 0.5, 84.0, view.y - s.y - 32.0)).round()
			_edge = Vector2(_card.position.x if right else _card.position.x + s.x, clampf(_at.y, _card.position.y + 16.0, _card.position.y + s.y - 16.0))
		else:
			_card.position = ((view - s) * 0.5).round()
		queue_redraw()

	func _draw() -> void:
		if not _seen:
			return
		var r: float = RING * lerpf(1.5, 1.0, _open)
		var col: Color = Color(UiKit.VEIL.r, UiKit.VEIL.g, UiKit.VEIL.b, 0.95 * _open)
		draw_arc(_at, r, 0.0, TAU, 72, col, 3.25, true)
		var d: Vector2 = (_edge - _at).normalized()
		draw_line(_at + d * r, _edge, col, 3.25, true)
