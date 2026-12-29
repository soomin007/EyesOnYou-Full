class_name TexSample
extends CanvasLayer

# 새 질감을 직접 걸어 다니며 견주어 보는 견본의 진행자. 견본 실행 파일이나 주소 끝에 ?tex=room 을 붙인 웹에서만 Main 이 부른다.
# 방에 바로 세우고, F2 로 예전 그림과 새 그림을, F3 으로 방을 바꾼다. 폰에서는 화면 아래의 단추를 누른다.
# 맞으면 본편처럼 체력이 줄고, 쓰러지면 그 방을 처음부터 다시 연다. 그림만 보고 싶으면 F4 로 무적을 켠다.
# 처음에는 늘 무적이었는데 화면에 그 말이 없어서, 보스의 불과 미사일에 판정이 없는 것으로 보였다(2026-12-26 사용자 보고).
# 새 그림이 있는 방을 앞의 스테이지부터 모두 돈다. ?tex=sewers_1 처럼 방의 이름을 적으면 그 방에서 시작한다.
# 출구로 나가거나 방을 다 치우면 본편처럼 다음 방으로 넘어간다(StageClear).
# 하던 판의 저장 자료는 건드리지 않는다.

const FIRST: String = "freight_lift_0"      # 이름을 적지 않았을 때 처음 서는 방
# 막마다 그 막의 한가운데쯤까지 고른 카드의 수. 12월 29일까지는 어느 방이든 열두 장을 쥐여 주어, 첫 방에서도 총알 세기와 관통과 다섯 갈래를 다 가진 채였다.
const PICKS: Array = [2, 6, 11, 14, 16]

static var tour: TexSample = null          # 지금 방을 차례로 둘러보는 중이면 그 진행자

var _rooms: Array = []          # [라우트, 몇째 방, 처음 나오는 스테이지]
var _at: int = 0
var _sign: Label = null
var _guard: Button = null       # 폰에서 무적을 켜고 끄는 단추

static func begin(tree: SceneTree) -> void:
	tree.root.add_child.call_deferred(TexSample.new())

func _ready() -> void:
	tour = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	GameState.persist_blocked = true
	GameState.debug_invincible = false
	_rooms = _list()
	var asked: String = TexLook.room(FIRST)
	_lost = asked
	for i in range(_rooms.size() - 1, -1, -1):
		var named: bool = "%s_%d" % [str(_rooms[i][0]).trim_prefix("route_"), int(_rooms[i][1])] == asked
		if named or RoomPages.id_of(str(_rooms[i][0]), int(_rooms[i][1])) == "rooms/" + asked:
			_at = i
			_lost = ""
		if named:
			break                            # 탈출 구간은 지나온 방의 그림을 빌린다. 이름이 그대로인 방이 먼저다
	_sign = Label.new()
	# "연습장 (F1)" 단추의 오른쪽. 화면 아래에 두었더니 긴 자막과 겹쳤다. 폰은 그 자리에 단추가 있어 아래에 둔다.
	_sign.position = Vector2(20.0, 684.0) if OrientationGuard.is_touch_device() else Vector2(122.0, 127.0)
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
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN      # 단추가 들어가 키가 커져도 화면 아래로 나가지 않게 위로 늘어난다
		for e in [["그림 바꾸기", _flip], ["방 바꾸기", _turn], ["무적 켜기", _shield]]:
			var pair: Array = e
			var b: Button = UiKit.button(str(pair[0]))
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(pair[1] as Callable)
			row.add_child(b)
			if pair[1] == _shield:
				_guard = b
		add_child(row)
	_enter(Vector2.INF)

func _process(_delta: float) -> void:
	_sign.visible = get_tree().get_first_node_in_group("records") == null      # 물음표 방의 기록 창이 같은 자리에 뜬다

func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_F2:
		_flip()
	elif k.keycode == KEY_F3:
		_turn()
	elif k.keycode == KEY_F4:
		_shield()

func _shield() -> void:
	GameState.debug_invincible = not GameState.debug_invincible
	_tell()

# 쓰러진 방을 처음부터 다시 연다. StageDeath 가 쓰러지는 박자를 다 보여 준 다음에 부른다.
func again() -> void:
	_enter(Vector2.INF)

func _flip() -> void:
	TexLook.flip = 0 if TexLook.on() else 1
	ActorRig._meshes.clear()      # 그려 둔 몸은 그때의 그림으로 만든 것이라 다시 그리게 한다
	var who: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	_enter(who.global_position if who != null else Vector2.INF)

# 구운 그림이 있는 방 모두. 앞의 스테이지에 나오는 라우트부터 차례로 둔다.
static func _list() -> Array:
	var out: Array = []
	for s in 15:
		for r in RouteData.every_place():
			var route: Dictionary = r
			if _first(route) != s:
				continue
			for seg in 4:
				if RoomPages.id_of(str(route.get("id", "")), seg) != "":
					out.append([str(route.get("id", "")), seg, s])
	return out

static func _first(route: Dictionary) -> int:
	for s in 15:
		if RouteData._stage_in_range(route, s):
			return s
	return -1

var _place: String = ""
var _lost: String = ""          # 주소에 적힌 방이 없으면 그 이름. 첫 방을 대신 열고 그렇다고 알린다

func _tell() -> void:
	var look: String = "%s     %s" % [_place, "새 그림" if TexLook.on() else "예전 그림"]
	var guard: String = "무적 끄기" if GameState.debug_invincible else "무적 켜기"
	if _lost != "":
		look = "%s 라는 방은 없습니다     %s" % [_lost, look]
	_sign.text = look if OrientationGuard.is_touch_device() else "%s     F2 그림 바꾸기     F3 방 바꾸기     F4 %s" % [look, guard]
	if _guard != null:
		_guard.text = guard

func next_room() -> void:
	_turn()

func _turn() -> void:
	_lost = ""
	_at = (_at + 1) % _rooms.size()
	_enter(Vector2.INF)

func _enter(spot: Vector2) -> void:
	var room: Array = _rooms[_at]
	var rid: String = str(room[0])
	GameState.start_main_game()
	GameState.playground_active = true
	GameState.seen_enemies = BestiaryData.all_ids()
	for r in RouteData.every_place():
		var route: Dictionary = r
		if str(route.get("id", "")) == rid:
			GameState.current_stage = int(room[2])
			GameState.record_route_choice(route, "")
			_place = "%s %d  (%d/%d)" % [str(route.get("name", "")), int(room[1]) + 1, _at + 1, _rooms.size()]
	GameState.current_segment = int(room[1])
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	var picks: int = PICKS[clampi(GameState.act_for_stage(GameState.current_stage), 0, 4)]
	GameState.player_level = picks + 1
	GameState.set_block_signals(true)      # 아직 화면에 남은 앞 방의 요원에게 기술을 얻는 빛이 번쩍이지 않게 한다
	for i in picks:
		GameState.add_skill(str(GameState.STANDARD_BUILD_LV18[i]))
	GameState.set_block_signals(false)
	GameState.player_hp = GameState.effective_max_hp()
	_tell()
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
	if spot == Vector2.INF:
		return
	for i in 3:
		await get_tree().physics_frame
	var who: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if who != null:
		who.global_position = spot
		who.reset_physics_interpolation()
