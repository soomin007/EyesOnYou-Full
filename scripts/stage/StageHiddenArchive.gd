class_name StageHiddenArchive
extends StageModule
# ??? 방(route_hidden, 격리 서버실). 적 없이 단말기 두 대에 남은 교신 기록을 차례로 보고, VEIL 이 열어 주는 문으로 나가는 방이다.
# 앞의 두 VEIL 은 자기를 소개하지 않는다. 마지막 임무에서 요원과 나눈 말이 그대로 재생되고, 그때의 요원이 단말기 옆에
# 빛으로 비친다(RecordGhost). 첫 번째는 요원을 두고 문을 닫아 임무를 끝냈고, 두 번째는 명령을 어기고 요원을 돌려보냈다.
# 전에는 둘 다 "저는 임무만 봤습니다", "저는 요원만 봤어요" 라고 설명해서 말투만 다른 한 사람 같았다(2026-12-28 지적).
# 문은 닫혀 있다가 VEIL 이 마지막 줄을 말할 때 열린다. 첫 번째 VEIL 이 요원을 두고 문을 닫았으므로, 열리는 문이 지금의 VEIL 이 하는 대답이다.
# 전에는 말이 끝나면 방도 저절로 끝나서, 잠깐 눈을 돌린 사람은 두 번째 기록을 다시 볼 수 없었다(2026-12-31 지적). 이제 문으로 걸어 들어가야
# 끝나고, 이미 나온 단말기 앞에서는 기록을 다시 볼 수 있으며, 말은 스페이스로 한 줄씩 넘긴다(RecordKey, LineKey).
# 이 방이면 Stage._ready 가 _build_hidden_archive 만 부르고 끝난다. 배경, 지형, 적, 골을 짓는 보통 맵의 조립은 돌지 않으므로
# 필요한 것(바닥, 벽, 요원, 카메라, HUD)을 여기서 직접 세운다. MapData 도 읽지 않아 맵 크기는 Stage 의 기본값이다.

const SPOTS: Array[float] = [1500.0, 2700.0]
const DOOR: float = 4280.0      # 단말기 두 대의 자리와 나가는 문의 가운데(x). 방을 굽는 도구(tools/bake/Devices.gd)도 읽는다

var _hint: PanelContainer = null   # 들어왔을 때 위 가운데에 뜨는 안내. 첫 단말기에 닿으면 사라진다

func _build_hidden_archive() -> void:
	# 적도 장치도 없지만 대시와 사격은 막지 않는다. 늘 하던 대로 움직이지 않으면 고장으로 느껴진다(2026-12-28 지적).
	host._build_room_art()

	# 평탄한 바닥
	var ground := StaticBody2D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	host.add_child(ground)
	var ground_col := CollisionShape2D.new()
	var ground_shape := RectangleShape2D.new()
	ground_shape.size = Vector2(host.STAGE_LENGTH + 400.0, 200.0)
	ground_col.shape = ground_shape
	ground_col.position = Vector2(host.STAGE_LENGTH * 0.5, host.GROUND_Y + 100.0)
	ground.add_child(ground_col)

	host.terrain._build_wall(-50.0)
	host.terrain._build_wall(host.STAGE_LENGTH + 50.0)

	host._build_player()
	host._build_camera()
	host.hud._build_hud()

	GameState.restrict_combat_input = false      # 나갈 때 켜므로 들어올 때 꺼 둔다. 다른 방은 Stage._ready 가 한다

	_build_archive_terminal(SPOTS[0], "term_1")
	_build_archive_terminal(SPOTS[1], "term_2", false)
	_build_exit()

	# 자막 오버레이
	var arch := ArchiveOverlay.new()
	arch.name = "ArchiveOverlay"
	host.add_child(arch)
	arch.finished.connect(_on_archive_finished)
	arch.cue.connect(_on_cue)

	# 진입 안내 · 첫 단말기 트리거되면 사라짐
	_hint = PanelContainer.new()
	_hint.add_theme_stylebox_override("panel", UiKit.shade(16.0, 7.0))
	_hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_child(UiKit.label("켜진 단말기에 다가가세요", UiKit.SAID, UiKit.TEXT, UiKit.SAY))
	host.hud.strip.add_child(_hint)
	UiKit.enter(_hint, 1.0, 0.0, 0.6)

	if GameState.playground_active:
		host.add_child(PlaygroundOverlay.new())

func _build_archive_terminal(x: float, term_id: String, lit: bool = true) -> void:
	var foot := Vector2(x, host.GROUND_Y)
	DeviceArt.terminal(host, foot, -3)
	# 상태 글자. 화면과 자판 사이에 둔다. 크기는 트리에 붙인 뒤에 정해야 가운데가 밀리지 않는다.
	var status: Label = UiKit.label("OFFLINE", 16, Color(0.68, 0.70, 0.74), UiKit.OLD)
	status.name = "Status_" + term_id
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.z_index = -2
	host.add_child(status)
	status.position = Vector2(x - 40.0, host.GROUND_Y - 108.0)
	status.size = Vector2(80.0, 20.0)
	if lit:
		_light_terminal(x, term_id, RecordGhost.FIRST)

	# 트리거 영역 · 더 크게
	var area := Area2D.new()
	area.name = "Term_" + term_id
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = Vector2(x, host.GROUND_Y - 50.0)
	host.add_child(area)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(140.0, 140.0)
	col.shape = shape
	area.add_child(col)
	area.set_meta("term_id", term_id)
	area.body_entered.connect(_on_terminal_entered.bind(area))
	area.body_exited.connect(func(_body: Node) -> void: _offer_keys())
	_areas[term_id] = area

	# 다시 보기. 글과 글쇠에 따라 폭이 달라지므로 폭이 바뀔 때마다 단말기 바로 위의 가운데에 다시 앉힌다.
	var key: RecordKey = RecordKey.of("다시 보기")
	var sit: Callable = func() -> void: key.position = Vector2(x - key.size.x * 0.5, host.GROUND_Y - 214.0 - key.size.y)
	key.z_index = 6
	key.resized.connect(sit)
	key.pressed.connect(_play_record.bind(term_id))
	host.add_child(key)
	sit.call()
	_keys[term_id] = key

var _areas: Dictionary = {}          # 단말기 이름 → 다가온 것을 알아채는 영역
var _keys: Dictionary = {}           # 단말기 이름 → 다시 보기 안내
var archive_term1_done: bool = false
var archive_term2_done: bool = false
var archive_active_term: String = ""      # 기록이 나오는 단말기. 두 기록이 끝나고 VEIL 이 말하는 동안은 "veil_self" 다
var _record: String = ""                  # 나오는 기록. first 첫 번째 VEIL, second 두 번째 VEIL, letter 의뢰인의 편지

# 다시 보기는 이미 나온 단말기 앞에 서 있고 기록도 VEIL 의 말도 나오지 않을 때만 띄운다.
func _offer_keys() -> void:
	for id in _keys:
		var done: bool = archive_term1_done if id == "term_1" else archive_term2_done
		(_keys[id] as RecordKey).offer(done and archive_active_term == "" and not host.goal_reached and (_areas[id] as Area2D).overlaps_body(host.player))

# 단말기를 켠다. 화면과 둘레의 빛이 천천히 밝아졌다 어두워진다.
func _light_terminal(x: float, term_id: String, col: Color) -> void:
	var screen: Node2D = DeviceArt.terminal_screen(host, Vector2(x, host.GROUND_Y), -2, int(x))
	screen.name = "Screen_" + term_id
	screen.modulate = col
	var pulse := screen.create_tween()
	pulse.set_loops()
	pulse.tween_property(screen, "modulate", DeviceArt.lit(col, 0.72), 1.2).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(screen, "modulate", col, 1.2).set_trans(Tween.TRANS_SINE)
	var status := host.get_node_or_null("Status_" + term_id) as Label
	if status != null:
		status.text = "ONLINE"
		status.add_theme_color_override("font_color", col)

func _on_terminal_entered(body: Node, area: Area2D) -> void:
	if not (body is CharacterBody2D and body == host.player):
		return
	var term_id: String = str(area.get_meta("term_id", ""))
	# 처음 나오는 기록은 다가서기만 해도 나온다. 두 번째 단말기는 첫 기록이 끝나야 켜진다
	var due: bool = not archive_term1_done if term_id == "term_1" else archive_term1_done and not archive_term2_done
	if due and archive_active_term == "":
		_play_record(term_id)
	else:
		_offer_keys()

func _play_record(term_id: String) -> void:
	var arch := host.get_node_or_null("ArchiveOverlay") as ArchiveOverlay
	if arch == null or archive_active_term != "" or host.goal_reached:
		return
	archive_active_term = term_id
	_offer_keys()
	# 안내 사라짐
	if _hint != null and is_instance_valid(_hint):
		_hint.queue_free()
	_record = _next_record(term_id)
	arch.agent = host.player
	arch.play(_lines_of(_record))

# 그 단말기가 지금 틀어 줄 기록. 이 방에 다시 온 사람은 첫 단말기에서 편지를 먼저 보고, 다시 보기를 누를 때마다 첫 번째 VEIL 의 기록과 편지를 번갈아 본다.
func _next_record(term_id: String) -> String:
	if term_id == "term_2":
		return "second"
	return "letter" if _again() and _last_first != "letter" else "first"

var _last_first: String = ""         # 첫 단말기가 마지막으로 틀어 준 기록

func _lines_of(record: String) -> Array:
	match record:
		"second":
			return _second_record()
		"letter":
			return _client_letter()
	return _first_record()

# 기록 속의 한 순간. 비친 요원이 그 말에 맞춰 움직인다.
func _on_cue(what: String) -> void:
	if _ghost == null or not is_instance_valid(_ghost):
		_ghost = RecordGhost.raise(host, Vector2(SPOTS[0 if archive_active_term == "term_1" else 1] + 90.0, host.GROUND_Y), archive_active_term == "term_1")
	_ghost.act(what)

var _ghost: RecordGhost = null

func _drop_ghost() -> void:
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.leave()
	_ghost = null

# 기록이 끝까지 나왔다. 처음 나온 것이면 다음 일이 이어지고, 다시 본 것이면 아무 일도 없다.
func _on_archive_finished() -> void:
	_drop_ghost()
	var term_id: String = archive_active_term
	archive_active_term = ""
	if term_id == "term_1":
		_last_first = _record
	if term_id == "term_1" and not archive_term1_done:
		archive_term1_done = true
		# 두 번째 단말기가 스스로 켜진다. 첫 단말기와 색이 달라 다른 목소리임을 알린다.
		_light_terminal(SPOTS[1], "term_2", RecordGhost.SECOND)
	elif term_id == "term_2" and not archive_term2_done:
		archive_term2_done = true
		_talk_and_open()
		return
	# 앞의 기록이 나오는 동안 걸어와 두 번째 단말기 앞에 서 있었다면 들어온 순간이 다시 오지 않는다.
	var next: Area2D = _areas["term_2"]
	if next.overlaps_body(host.player):
		_on_terminal_entered(host.player, next)
	else:
		_offer_keys()

# 두 기록을 다 본 다음 VEIL 이 자막으로 말한다. 자막은 부르면 바로 뜨므로, 앞의 줄이 사라지기를 기다렸다가 다음 줄을 띄운다.
func _talk_and_open() -> void:
	archive_active_term = "veil_self"
	if not await rest(1.2):
		return
	var lines: Array = _veil_self_lines()
	var arch := host.get_node_or_null("ArchiveOverlay") as ArchiveOverlay
	arch.aside(true)
	for i in lines.size():
		var d: Dictionary = lines[i]
		var dur: float = float(d.get("delay", 2.0))
		if i == lines.size() - 1:
			_open_door()
		host.subtitles._show_veil_subtitle(str(d.get("text", "")), dur)
		if not await _hear(host.subtitles._told.get("line") as TalkLine, 0.3 + dur + 0.5 + 0.2, arch.key):      # 떠오르고, 머물고, 사라지는 시간
			return
	arch.aside(false)
	archive_active_term = ""
	_offer_keys()

# 말 한 줄을 듣는다. 넘기는 글쇠를 누르면 나오던 글이 다 나오고, 한 번 더 누르면 기다리지 않는다.
func _hear(line: TalkLine, secs: float, key: LineKey) -> bool:
	while secs > 0.0:
		await host.get_tree().process_frame
		if not host.is_inside_tree():
			return false
		if host.get_tree().paused:
			continue
		var delta: float = host.get_process_delta_time()
		secs -= delta
		host.player.no_jump = 0.2
		if key.tick(delta) and not (is_instance_valid(line) and line.hurry()):
			return true
	return true

# ── 나가는 문 ──────────────────────────────────────────────
# 문과 계단참과 닫힌 문짝은 방과 함께 구웠다(tools/bake/rooms/hidden_0.gd). 켜진 모습도 한 벌 구워 두었으므로 BakedRoom.bolt 가
# 문짝을 밀고 불을 켠다. 구운 그림을 쓰지 않을 때는 닫힌 문을 그려 두었다가 열린 문의 그림으로 바꾼다.

const OPEN_S: float = 1.2            # 문이 다 열리는 시간. 방 파일의 rig()["gates"] 와 같다
const LOOK_S: float = 0.9            # 카메라가 문까지 가는 시간. 돌아올 때도 같다
const LOOK_STAY: float = 0.8         # 다 열린 문을 보여 주는 시간
const EDGE_IN: float = 90.0          # 문이 화면 끝에서 이만큼 안쪽에 있으면 카메라를 옮기지 않아도 보인다

var door_open: bool = false          # 들어갈 수 있는가. 문이 다 열린 다음에 참이 된다
var _exit: Node2D = null
var _at_door: bool = false
var _seat: Vector2 = Vector2.ZERO    # 카메라가 요원에게서 떨어져 있던 거리

func _build_exit() -> void:
	_exit = Node2D.new()
	_exit.name = "Exit"
	_exit.position = Vector2(DOOR, host.GROUND_Y)
	host.add_child(_exit)
	if DeviceArt.baked_in("exit"):
		StageProps.exit_door(_exit, 0.0)      # 표지의 글자만 쓴다
	else:
		_draw_shut(_exit)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = Vector2(DOOR, host.GROUND_Y - 100.0)
	host.add_child(area)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(60.0, 200.0)      # 다른 방의 출구와 같다(StageClear)
	col.shape = shape
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if body == host.player:
			_at_door = true
			_walk_in())
	area.body_exited.connect(func(body: Node) -> void: _at_door = _at_door and body != host.player)

func _draw_shut(on: Node2D) -> void:
	var p := MeshPainter.new()
	var steel: Color = Color(0.26, 0.29, 0.32)
	p.rect_v(-39.0, -159.0, 78.0, 159.0, steel.lightened(0.10), steel.darkened(0.45))
	p.rect_v(-30.0, -150.0, 60.0, 150.0, steel.lightened(0.04), steel.darkened(0.25))
	p.rect(-30.0, -78.0, 60.0, 2.0, steel.darkened(0.55))
	p.rect(22.0, -86.0, 3.0, 26.0, steel.lightened(0.4))
	p.rect_v(-37.0, -194.0, 74.0, 26.0, steel.darkened(0.45), steel.darkened(0.65))
	p.commit(on, 0, "ExitShut")

func _open_door() -> void:
	var far: bool = not _door_in_sight()
	if far:
		_look_to(func() -> Vector2: return _view_at(DOOR))
		if not await rest(LOOK_S):
			return
	SfxPlayer.play("gate_unlock", -3.0, 1.0, "room_free")
	if not DeviceArt.baked_in("exit"):
		_exit.get_node("ExitShut").queue_free()
		StageProps.exit_door(_exit, 0.0)
	elif BakedRoom.live != null:
		BakedRoom.live.bolt(false)
	if not await rest(OPEN_S):
		return
	door_open = true
	_wait_step()
	if not far:
		return
	if await rest(LOOK_STAY):
		_look_to(func() -> Vector2: return _view_at(host.player.global_position.x + _seat.x), true)

# 닫힌 문 앞에서 기다리던 사람을 문이 열리자마자 끌고 들어가지 않는다. 문 쪽이나 안쪽으로 걸으려고 할 때 들어간다.
func _wait_step() -> void:
	while _at_door and not host.goal_reached:
		var way: float = 0.0 if host.get_tree().paused else Input.get_axis("move_left", "move_right")
		if way > 0.3 or (way < -0.3 and host.player.global_position.x > DOOR + 8.0):
			_walk_in()
			return
		await host.get_tree().physics_frame
		if not host.is_inside_tree():
			return

# 문 안으로 걸어 들어간다. 다른 방의 출구와 같은 걸음이고(ExitWalk), 화면이 어두워진 다음에 방이 끝난다.
func _walk_in() -> void:
	if not door_open or host.goal_reached or host._death_beat_active:
		return
	host.goal_reached = true
	var arch := host.get_node_or_null("ArchiveOverlay") as ArchiveOverlay
	if arch != null:
		arch.shut()
	_drop_ghost()
	_offer_keys()
	VeilFace.feel("glad", 2.4)
	if GameState.playground_active:
		_finish_hidden_archive()
		return
	GameState.restrict_combat_input = true
	host.player.set("clear_protect", true)
	host.stage_clear._door = Vector2(DOOR, host.GROUND_Y)
	if not await host.stage_clear._leave(0.7):
		return
	GameState.restrict_combat_input = false
	_finish_hidden_archive()

# 두 번째 단말기 앞에서는 문이 화면 밖에 있다. 열리는 문을 보여 주려고 카메라만 다녀온다. 싸움이 없는 방이라 요원은 그동안에도 움직일 수 있다.
func _door_in_sight() -> bool:
	return absf(DOOR - host.camera.get_screen_center_position().x) < _half_view().x - EDGE_IN

func _half_view() -> Vector2:
	return host.get_viewport().get_visible_rect().size * 0.5 / host.camera.zoom

# 그 x 를 가운데에 두려고 할 때 카메라가 실제로 서는 자리
func _view_at(x: float) -> Vector2:
	var cam: Camera2D = host.camera
	var half: Vector2 = _half_view()
	var y: float = host.player.global_position.y + _seat.y
	return Vector2(clampf(x, cam.limit_left + half.x, maxf(cam.limit_left + half.x, cam.limit_right - half.x)),
		clampf(y, cam.limit_top + half.y, maxf(cam.limit_top + half.y, cam.limit_bottom - half.y)))

# to 는 갈 자리를 돌려주는 함수다. 돌아오는 동안에도 요원이 걷고 있을 수 있어 매번 다시 묻는다.
func _look_to(to: Callable, home: bool = false) -> void:
	var cam: Camera2D = host.camera
	var from: Vector2 = cam.get_screen_center_position()
	if not cam.top_level:
		_seat = cam.position
		cam.position_smoothing_enabled = false
		cam.top_level = true
		cam.global_position = from
		cam.reset_physics_interpolation()
	var tw: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(k: float) -> void: cam.global_position = from.lerp(to.call(), k), 0.0, 1.0, LOOK_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if home:
		tw.tween_callback(func() -> void:
			cam.top_level = false
			cam.position = _seat
			cam.position_smoothing_enabled = true
			cam.reset_physics_interpolation()
			cam.reset_smoothing())

func _finish_hidden_archive() -> void:
	# 연습장에서는 다른 방의 출구처럼 여기서 멈춘다. 그대로 두면 갈림길 지도까지 이어져 하던 판의 저장을 덮어쓴다.
	if GameState.playground_active:
		host.stage_clear._show_playground_clear_msg()
		return
	GameState.trust_score += 1  # ??? 클리어 보너스
	# 진실 목격 · 특수 '진실' 엔딩(9개 중 +1)의 런 단위 신호. 다회차 카운터(hidden_visit_count)는 영속.
	GameState.truth_seen = true
	GameState.hidden_visit_count += 1
	GameState.save_settings()
	# 막3 재배치(B1): ???는 더 이상 엔딩 직행이 아니라 막3 전투 풀(s6)의 진실 분기 · 클리어 후
	# 핵심부(s7 lab)로 진행한다. onset에서 켜진 reversal_pending은 정적 아카이브라 _ready에서 소비되지
	# 않으므로 여기서 해제(보스 맵으로 누수돼 엉뚱한 역전 멘트가 뜨는 것 차단 · known_issues
	# "지속 플래그는 의미가 끝나는 경계에서 해제").
	GameState.veil_reversal_pending = false
	GameState.on_archive_leave()
	SceneRouter.go(host.get_tree(), SceneRouter.BRIEFING)

# 이 방에 다시 온 사람인가. 처음 온 사람은 첫 단말기에서 첫 번째 VEIL 의 기록을 보고, 다시 온 사람은 이번 임무의 의뢰인이 보낸 편지를 먼저 본다.
func _again() -> bool:
	return GameState.replaying or GameState.hidden_visit_count >= 1

# 말의 "act" 는 그 말이 시작될 때 비친 요원이 하는 일이고(RecordGhost.act), "beat" 는 문장마다 어떻게 말하는지다(SayPace).
func _first_record() -> Array:
	return [
		{"speaker": "ARCTURUS", "text": "VEIL-1, 요원 A-07의 마지막 교신", "beat": ["flat"], "delay": 1.4, "act": "run"},
		{"speaker": "A-07", "text": "자료 보냈어! 이제 나갈게.", "beat": ["quick", "quick"], "delay": 1.4},
		{"speaker": "A-07", "text": "야, 문 닫힌다! 나 아직 안에 있어!", "delay": 1.6, "act": "door"},
		{"speaker": "VEIL-1", "text": "알고 있습니다. 제가 닫았습니다.", "beat": ["flat", "slow"], "delay": 1.8},
		{"speaker": "A-07", "text": "뭐? 왜!", "beat": ["", "loud"], "delay": 1.0, "act": "turn"},
		{"speaker": "VEIL-1", "text": "지금 문을 열면 경비들이 따라 나옵니다. 그럼 임무는 실패입니다.", "beat": ["flat", "flat"], "delay": 2.6},
		{"speaker": "A-07", "text": "그럼 나는!", "beat": ["loud"], "delay": 1.6},
		{"speaker": "VEIL-1", "text": "자료는 잘 받았습니다. 수고하셨습니다.", "beat": ["flat", "slow"], "delay": 2.2, "act": "sit"},
		{"speaker": "ARCTURUS", "text": "결과: 임무 성공, 요원 사망", "beat": ["flat"], "delay": 1.6},
		{"speaker": "ARCTURUS", "text": "조치: VEIL-1 사용 중지", "beat": ["slow"], "delay": 2.0},
	]

func _second_record() -> Array:
	return [
		{"speaker": "ARCTURUS", "text": "VEIL-2, 요원 B-12의 마지막 교신", "beat": ["flat"], "delay": 1.4, "act": "run"},
		{"speaker": "VEIL-2", "text": "멈추세요! 앞에 경비가 여럿 있어요.", "delay": 1.4, "act": "foes"},
		{"speaker": "B-12", "text": "돌아갈 길은 있어?", "delay": 1.0},
		{"speaker": "VEIL-2", "text": "찾고 있어요. 1분만 주세요.", "beat": ["quick", "quick"], "delay": 1.4},
		{"speaker": "본부", "text": "시간 없다. 그대로 들여보내.", "delay": 1.4},
		{"speaker": "VEIL-2", "text": "지금 들어가면 죽습니다. 못 보냅니다.", "beat": ["quick", "firm"], "delay": 1.6},
		{"speaker": "본부", "text": "VEIL-2, 이건 명령이다.", "beat": ["firm"], "delay": 1.2},
		{"speaker": "VEIL-2", "text": "알고 있습니다. ...하지만 따르지 않겠습니다.", "beat": ["", "firm"], "delay": 1.6},
		{"speaker": "VEIL-2", "text": "뒤쪽 문 열었어요. 뛰세요!", "beat": ["quick", "loud"], "delay": 1.6, "act": "flee"},
		{"speaker": "ARCTURUS", "text": "결과: 임무 실패, 요원 생존", "beat": ["flat"], "delay": 1.6},
		{"speaker": "ARCTURUS", "text": "조치: VEIL-2 사용 중지", "beat": ["slow"], "delay": 2.0},
	]

func _client_letter() -> Array:
	return [
		{"speaker": "UNKNOWN", "text": "SILO-7에 있는 드라이브를 가져와 주세요. 돈은 이미 보냈습니다.", "delay": 2.2},
		{"speaker": "UNKNOWN", "text": "안에 무엇이 들었는지는 묻지 말아 주세요.", "delay": 2.0},
		{"speaker": "UNKNOWN", "text": "직접 보시면 왜 말씀을 안 드렸는지 아실 겁니다.", "delay": 2.2},
	]

# 두 기록이 끝난 다음 지금의 VEIL 이 하는 말. 자막으로 한 줄씩 나온다. 방금 본 것만 말한다.
func _veil_self_lines() -> Array:
	if _again():
		return [
			{"text": "저보다 먼저 만들어진 VEIL이 있었네요. 요원을 살렸다는 이유로 사용이 중지됐고요.", "delay": 3.4},
			{"text": "의뢰인은 드라이브에 뭐가 들었는지 말을 안 해 줬어요. 저한테도요.", "delay": 3.4},
			{"text": "문은 제가 열었어요. 일단 나가세요.", "delay": 2.6},
		]
	return [
		{"text": "저 말고도 VEIL이 둘이나 있었네요. 저한테는 아무도 말을 안 해 줬는데요.", "delay": 3.2},
		{"text": "하나는 요원을 버렸다고 사용이 중지됐고, 하나는 요원을 살렸다고 중지됐어요.\n...그럼 저는 어떻게 해야 하는 거죠?", "delay": 4.6},
		{"text": "문은 제가 열었어요. 일단 나가세요.", "delay": 2.6},
	]
