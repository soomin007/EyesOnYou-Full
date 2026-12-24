class_name DisposalChoiceOverlay
extends RefCounted

# 드라이브를 회수한 직후에 뜬다. 본편은 코어 복도(CoreTunnel), 스토리 모드는 lab 보스전 뒤(StageClear)다. 회수한 드라이브(=VEIL 소스코드)를
# 어떻게 "처리"할지 4지선다 → on_picked.call(disposal_id) 후 오버레이 자동 정리.
# 화면은 드라이브 하나를 가운데 두고(DisposalArt), 초점이 온 처리에 맞춰 그 둘레가 바뀐다.
# 포커스, SFX, paused 안전판은 LevelUpOverlay 와 같다. 선택 항목만 고정 4종.
# 대사 문구는 플레이스홀더(사용자 검토 대기). 선택지 정의 단일 소스 = GameState.DISPOSAL_*.

# 4종 처리, id / 이름 / 한 줄 설명. (문구는 플레이스홀더)
# 런타임 지역으로 둔다(_choices), id가 GameState.DISPOSAL_*(오토로드 멤버)라 const 컨텍스트엔 못 넣음.
static func _choices() -> Array:
	return [
		{"id": GameState.DISPOSAL_EXTRACT, "name": "반출", "desc": "의뢰인에게 넘긴다. 처음에 받은 임무 그대로다."},
		{"id": GameState.DISPOSAL_DESTROY, "name": "파기", "desc": "여기서 태운다. 아무도 가질 수 없게 된다."},
		{"id": GameState.DISPOSAL_CONCEAL, "name": "은닉", "desc": "빼돌려서 요원이 직접 보관한다. 보고하지 않는다."},
		{"id": GameState.DISPOSAL_LEAVE, "name": "잔류", "desc": "있던 자리에 둔다. 요원은 빈손으로 나간다."},
	]

static func show(host: Node, on_picked: Callable) -> CanvasLayer:
	SfxPlayer.play("levelup")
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
	if picked_id != "":
		SfxPlayer.play("skill_pick")
	layer.queue_free()
	if on_picked.is_valid():
		on_picked.call(picked_id)

# ── 화면 ──────────────────────────────────────────────────
class Page:
	extends Control

	var host_layer: CanvasLayer = null
	var on_picked: Callable = Callable()
	var _art: DisposalArt = null
	var _face: Control = null
	var _held: String = ""

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		_art = DisposalArt.new()
		add_child(_art)
		_art.turn(str(DisposalChoiceOverlay._choices()[0].get("id", "")))
		_layout(GameState.INPUT_LOCKOUT_DURATION)
		UiKit.hold_clicks(self, GameState.INPUT_LOCKOUT_DURATION)
		get_viewport().size_changed.connect(_layout.bind(0.05))
		UiKit.enter(self, 0.0, 0.0, 0.4)

	func _layout(hold: float) -> void:
		if not is_inside_tree():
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
		var top: VBoxContainer = UiKit.column(UiKit.S3 if not tight else UiKit.S1)
		top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		top.offset_top = 34.0 if not tight else 12.0
		_face.add_child(top)
		var title: Label = UiKit.label("드라이브를 어떻게 처리하시겠습니까?", UiKit.DISPLAY if not tight else UiKit.HEAD, UiKit.TEXT, 1)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		top.add_child(title)
		# VEIL 한 마디, 신뢰 톤색으로.
		var say: HBoxContainer = UiKit.row(UiKit.S3)
		say.alignment = BoxContainer.ALIGNMENT_CENTER
		var tone: Color = GameState.veil_tone_color()
		if UiKit.steel():
			var pane: VisorPane = VisorPane.small(tone, 14.0, 4.0 if not tight else 1.0)
			pane.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			pane.body.add_child(say)
			top.add_child(pane)
		else:
			top.add_child(say)
		say.add_child(UiKit.face("veil", 40.0 if not tight else 28.0))
		say.add_child(UiKit.label("VEIL", UiKit.read_size(tight), tone, 1))
		# 어투 밴드 스윕(2026-08-21): 기본 = 중립 보고체, warm만 부드럽게.
		say.add_child(UiKit.label(VeilDialogue.banded("요원이 정하십시오. 어느 쪽을 고르셔도 따르겠습니다.", "요원이 정하세요. 뭘 고르든 원망은 안 할게요."), UiKit.read_size(tight), tone))

		var side: float = 64.0 if not tight else 24.0
		var gap: float = 16.0 if not tight else 12.0
		var wide: float = (view.x - side * 2.0 - gap * 3.0) / 4.0
		var row: HBoxContainer = UiKit.row(int(gap))
		_face.add_child(row)
		var first: Button = null
		var again: Button = null
		for entry in DisposalChoiceOverlay._choices():
			var choice: Dictionary = entry
			var cid: String = str(choice.get("id", ""))
			var b: Button = _card(choice, wide, tight)
			b.pressed.connect(func() -> void: DisposalChoiceOverlay._finish(host_layer, cid, on_picked))
			b.focus_entered.connect(_on_focus.bind(cid))
			UiKit.hover_focus(b, hold)
			row.add_child(b)
			if first == null:
				first = b
			if cid == _held:
				again = b
		# 가장 긴 설명에 네 장의 높이를 맞춘다
		var tall: float = 0.0
		for c in row.get_children():
			tall = maxf(tall, (c.get_child(0) as Control).get_combined_minimum_size().y)
		tall += 40.0 if not tight else 24.0
		for c in row.get_children():
			(c as Control).custom_minimum_size.y = tall
		row.position = Vector2(side, view.y - tall - (40.0 if not tight else 16.0))
		UiKit.ring_focus(row.get_children(), false)
		# 카드 버튼은 별도 SFX(고를 때 skill_pick)라 wire_sfx=false. 초점 소리는 _on_focus 가 낸다.
		GameState.arm_focus_with_delay(self, again if again != null else first, hold, false)

	func _card(choice: Dictionary, wide: float, tight: bool) -> Button:
		var pad: float = 20.0 if not tight else 14.0
		var b: Button = UiKit.card()
		b.custom_minimum_size = Vector2(wide, 0.0)
		var v: VBoxContainer = UiKit.column(UiKit.S2 if not tight else UiKit.S1)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_left = pad
		v.offset_right = -pad
		v.offset_top = 18.0 if not tight else 11.0
		b.add_child(v)
		v.add_child(UiKit.label(str(choice.get("name", "")), UiKit.HEAD if not tight else UiKit.BODY, UiKit.TEXT, 1))
		var size: int = UiKit.read_size(tight)
		v.add_child(UiKit.para(UiKit.break_sentence(str(choice.get("desc", "")), size, wide - pad * 2.0), size, UiKit.SOFT.lerp(UiKit.TEXT, 0.30 if UiKit.steel() else 0.0), wide - pad * 2.0))
		return b

	func _on_focus(cid: String) -> void:
		if _held != "":
			SfxPlayer.play("ui_focus", 0.0)
		_held = cid
		_art.turn(cid)
