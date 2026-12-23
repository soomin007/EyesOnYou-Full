class_name TexSample
extends CanvasLayer

# 새 질감을 직접 걸어 다니며 견주어 보는 견본의 진행자. 견본 실행 파일이나 주소 끝에 ?tex=room 을 붙인 웹에서만 Main 이 부른다.
# 방에 바로 세우고, F2 로 지금 그림과 새 그림을, F3 으로 방을 바꾼다. 폰에서는 화면 아래의 단추를 누른다.
# 하던 판의 저장 자료는 건드리지 않는다.

const ROOMS: Array = [["route_freight_lift", 0], ["route_back_alley", 0], ["route_datacenter", 0]]
const PICKS: int = 12          # 화물 승강기에 닿을 무렵까지 고른 기술의 수

var _at: int = 0
var _sign: Label = null

static func begin(tree: SceneTree) -> void:
	tree.root.add_child.call_deferred(TexSample.new())

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	GameState.persist_blocked = true
	_sign = Label.new()
	_sign.position = Vector2(20.0, 684.0)
	_sign.add_theme_font_size_override("font_size", 15)
	_sign.add_theme_color_override("font_color", Color(0.86, 0.89, 0.92))
	_sign.add_theme_constant_override("outline_size", 6)
	_sign.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.04, 0.9))
	add_child(_sign)
	if OrientationGuard.is_touch_device():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
		row.grow_horizontal = Control.GROW_DIRECTION_BOTH
		for e in [["그림 바꾸기", _flip], ["방 바꾸기", _turn]]:
			var pair: Array = e
			var b: Button = UiKit.button(str(pair[0]))
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(pair[1] as Callable)
			row.add_child(b)
		add_child(row)
	_enter(Vector2.INF)

func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_F2:
		_flip()
	elif k.keycode == KEY_F3:
		_turn()

func _flip() -> void:
	TexLook.flip = 0 if TexLook.on() else 1
	ActorRig._meshes.clear()      # 그려 둔 몸은 그때의 그림으로 만든 것이라 다시 그리게 한다
	var who: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	_enter(who.global_position if who != null else Vector2.INF)

func _turn() -> void:
	_at = (_at + 1) % ROOMS.size()
	_enter(Vector2.INF)

func _enter(spot: Vector2) -> void:
	var room: Array = ROOMS[_at]
	var rid: String = str(room[0])
	GameState.start_main_game()
	GameState.playground_active = true
	GameState.seen_enemies = BestiaryData.all_ids()
	for r in RouteData.ALL_ROUTES:
		var route: Dictionary = r
		if str(route.get("id", "")) == rid:
			for s in 15:
				if RouteData._stage_in_range(route, s):
					GameState.current_stage = s
					break
			GameState.record_route_choice(route, "")
	GameState.current_segment = int(room[1])
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	GameState.player_level = PICKS + 1
	for i in PICKS:
		GameState.add_skill(str(GameState.STANDARD_BUILD_LV18[i]))
	GameState.player_hp = GameState.effective_max_hp()
	var fresh: bool = RoomPages.id_of(rid, int(room[1])) != ""
	var look: String = ("새 그림" if fresh else "새 그림(인물만)") if TexLook.on() else "지금 그림"
	_sign.text = look if OrientationGuard.is_touch_device() else "%s     F2 그림 바꾸기     F3 방 바꾸기" % look
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
	if spot == Vector2.INF:
		return
	for i in 3:
		await get_tree().physics_frame
	var who: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if who != null:
		who.global_position = spot
		who.reset_physics_interpolation()
