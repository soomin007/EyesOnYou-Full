extends Node

# 아무 키나 단추나 마구 누르는 사람(2026-12-23). 타이틀부터 엔딩까지 열린 대로 돌아다니며, 화면이 막히거나 오류가 나면 그때의 화면과
# 마지막에 한 일을 적고 실패로 끝난다. 사람이 짜 둔 검사는 떠올린 일만 보지만, 이 검사는 떠올리지 못한 순서를 본다.
#   막힘: 화면에 뜬 글과 적의 수와 방이 50초 동안 그대로이거나, 장면이 없거나, 느려진 채 6초가 지났다. 20초가 지나면 얌전히 넘겨 본다.
#   오류: 게임이 도는 동안 난 스크립트 오류와 엔진 오류.
# 돌리기: python tools/qa.py --only mash
#   MASH_SEED=씨앗   MASH_TICKS=돌릴 틱(기본 54000, 게임 시간 15분)   MASH_TOUCH=1 이면 폰처럼 손가락으로 누른다.
# 창 없이만 돈다. 타이틀에는 브라우저를 여는 단추가 있다. GameState.open_page 가 시험에서는 열지 않지만, 여기서도 한 번 더 확인한다.

class Ear extends Logger:
	var said: Array = []
	var lock := Mutex.new()
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, traces: Array[ScriptBacktrace]) -> void:
		var at: String = ""
		for t in traces:
			for i in mini(4, t.get_frame_count()):
				at += " < %s:%d" % [t.get_frame_file(i).get_file(), t.get_frame_line(i)]
		lock.lock()
		said.append("(%d) %s %s:%d %s %s%s" % [error_type, function, file.get_file(), line, code, rationale, at])
		lock.unlock()
	func _log_message(_message: String, _error: bool) -> void:
		pass

const KEYS: Array = [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE, KEY_ENTER, KEY_ESCAPE, KEY_P, KEY_J, KEY_K, KEY_L, KEY_X, KEY_TAB, KEY_E, KEY_1, KEY_2, KEY_BACKSPACE, KEY_F11, KEY_H, KEY_R]
const PADS: Array = [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]

const HOP: int = 7200         # 2분마다 아무 데로나 옮긴다. 옮기지 않으면 타이틀과 첫 방 사이만 오간다

var rng := RandomNumberGenerator.new()
var ear := Ear.new()
var tick: int = 0
var held: Array = []          # [뗄 틱, 이벤트]
var log_: Array = []          # 마지막에 한 일
var last_scene: Node = null
var in_scene: int = 0
var mark: String = ""
var moved_at: int = 0
var calm: int = 0             # 0보다 크면 얌전히 넘기는 중
var slow_t: int = 0
var known: Dictionary = {}
var restarts: int = 0
var stuck: int = 0
var visited: Dictionary = {}
var rooms: Dictionary = {}
var touch: bool = false
var last_tick: int = 54000
var faults: int = 0
var scenes: Array = []
var gone: int = 0

func _ready() -> void:
	# 나눠 받은 저장 폴더가 아니면 돌리지 않는다. 이 사람은 저장도 하고 지우기도 한다.
	if DisplayServer.get_name() != "headless" or not OS.has_environment("EOY_TEST"):
		print("[MASH] FAIL python tools/qa.py --only mash 로 창 없이 돌린다")
		get_tree().quit(3)
		return
	var pick: int = int(OS.get_environment("MASH_SEED"))
	rng.seed = pick
	seed(pick)
	touch = OS.get_environment("MASH_TOUCH") == "1"
	if OS.get_environment("MASH_TICKS") != "":
		last_tick = int(OS.get_environment("MASH_TICKS"))
	GameState.persist_blocked = false
	GameState.debug_unlocked = false
	if touch:
		OrientationGuard._touch_cached = 1
	var m: Node = (load("res://scripts/Main.gd") as GDScript).new()
	for f in ["_bind_default_mouse_inputs", "_bind_wasd_to_ui", "_bind_pause_fallback"]:
		m.call(f)
	m.free()
	OS.add_logger(ear)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().size = Vector2i(1280, 720)
	_leave_scene.call_deferred()

func _leave_scene() -> void:
	var tree: SceneTree = get_tree()
	get_parent().remove_child(self)
	var stub := Node.new()
	tree.root.add_child(stub)
	tree.current_scene = stub
	tree.root.add_child(self)
	SceneRouter.go(tree, SceneRouter.TITLE)

func say(s: String) -> void:
	print("[MASH] ", s)

func note(s: String) -> void:
	log_.append("%d:%s" % [tick, s])
	if log_.size() > 40:
		log_.pop_front()

func nm(sc: Node) -> String:
	return "(없음)" if sc == null else sc.scene_file_path.get_file().get_basename()

func _physics_process(_d: float) -> void:
	tick += 1
	for i in range(held.size() - 1, -1, -1):
		if int((held[i] as Array)[0]) <= tick:
			Input.parse_input_event((held[i] as Array)[1])
			held.remove_at(i)
	_hear()
	if tick >= last_tick:
		say("끝. 씨앗 %s, 막힘 %d번, 오류 %d가지, 지나온 화면 %s, 지나온 방 %s" % [OS.get_environment("MASH_SEED"), stuck, faults, visited, " ".join(rooms.keys())])
		get_tree().quit(0 if stuck + faults == 0 else 1)
		return
	if tick % HOP == 0:
		_restart()
	var sc: Node = get_tree().current_scene
	if sc == null or sc.scene_file_path == "":
		gone += 1
		if gone == 90:
			var kids: Array = []
			for c in get_tree().root.get_children():
				kids.append("%s(%s)" % [c.name, c.scene_file_path.get_file()])
			say("현재 장면이 1.5초째 없다. 뿌리: %s / 장면들: %s / 한 일: %s" % [",".join(kids), scenes.slice(-6), log_])
		if gone > 600:
			gone = 0
			_stuck(sc, "현재 장면이 없다")
		return
	gone = 0
	if sc != last_scene:
		last_scene = sc
		scenes.append("%d:%s" % [tick, nm(sc)])
		in_scene = 0
		moved_at = tick
		visited[nm(sc)] = int(visited.get(nm(sc), 0)) + 1
		if nm(sc) == "stage":
			rooms["%s:%d" % [GameState.current_route_id.trim_prefix("route_"), GameState.current_segment]] = true
		note("장면 " + nm(sc) + (" " + GameState.current_route_id + ":" + str(GameState.current_segment) if nm(sc) == "stage" else ""))
	in_scene += 1
	if nm(sc) == "title":      # "게임 종료"는 웹에 없다. 누르면 시험이 끝나 버리니 잇지 않는다
		for b in sc.find_children("*", "Button", true, false):
			var quit := Callable(sc, "_on_quit_pressed")
			if (b as Button).pressed.is_connected(quit):
				(b as Button).pressed.disconnect(quit)
	# 느려진 채 돌아오지 않는가
	if Engine.time_scale < 0.99:
		slow_t += 1
		if slow_t == 60 * 6:
			stuck += 1
			say("FAIL 시간이 느려진 채 6초: %s / 한 일: %s" % [_describe(sc), log_])
	else:
		slow_t = 0
	if tick % 30 == 0:
		var now: String = _progress(sc)
		if now != mark:
			mark = now
			moved_at = tick
			if calm > 0:
				calm = 0
		elif tick - moved_at > 60 * 50:
			_stuck(sc, "나아가지 않는다")
			return
		elif tick - moved_at > 60 * 20 and calm == 0:
			calm = 1           # 여기서부터는 얌전히 넘겨 본다
			_release_all()
	if calm > 0:
		_calm(sc)
		return
	if rng.randf() < 0.16:
		_act(sc)
		if rng.randf() < 0.18:
			_act(sc)
	if nm(sc) == "stage" and not get_tree().paused and rng.randf() < 0.008:
		_assist(sc)

func _hear() -> void:
	ear.lock.lock()
	var got: Array = ear.said.duplicate()
	ear.said.clear()
	ear.lock.unlock()
	for g in got:
		# 손가락으로 누른 단추가 화면을 새로 그리면, 엔진은 같은 손가락의 뗌을 이미 떨어진 단추에 물어보고 이 줄을 적는다. 뗌은 그대로 버려지므로 탈이 없다.
		if str(g).contains("can_process node.cpp"):
			continue
		var k: String = str(g).left(150)
		if known.has(k):
			continue
		known[k] = true
		faults += 1
		say("FAIL 오류 %s / 자리: %s / 한 일: %s" % [g, _describe(get_tree().current_scene), log_.slice(-14)])

func _send(e: InputEvent, hold: int, what: String) -> void:
	note(what + ("(%d)" % hold if hold > 6 else ""))
	Input.parse_input_event(e)
	var up: InputEvent = e.duplicate()
	if up is InputEventJoypadMotion:
		(up as InputEventJoypadMotion).axis_value = 0.0
	else:
		up.set("pressed", false)
	held.append([tick + hold, up])

func _release_all() -> void:
	for h in held:
		Input.parse_input_event((h as Array)[1])
	held.clear()

func _act(sc: Node) -> void:
	var hold: int = rng.randi_range(1, 5) if rng.randf() < 0.8 else rng.randi_range(20, 70)
	var r: float = rng.randf()
	if touch and r < 0.75:
		_finger(_spot(), hold)
	elif r < 0.62:
		var c: Key = KEYS[rng.randi() % KEYS.size()]
		if (c == KEY_ESCAPE or c == KEY_P) and rng.randf() < 0.45:
			c = KEY_D
		var e := InputEventKey.new()
		e.physical_keycode = c
		e.keycode = c
		e.pressed = true
		_send(e, hold, OS.get_keycode_string(c))
	elif r < 0.80:
		var at: Vector2 = _spot()
		var mv := InputEventMouseMotion.new()
		mv.position = at
		mv.global_position = at
		Input.parse_input_event(mv)
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT if rng.randf() < 0.85 else MOUSE_BUTTON_RIGHT
		mb.position = at
		mb.global_position = at
		mb.pressed = true
		_send(mb, hold, "클릭%s" % str(at.round()))
	elif r < 0.95:
		var pb := InputEventJoypadButton.new()
		pb.button_index = PADS[rng.randi() % PADS.size()]
		pb.pressed = true
		_send(pb, hold, "패드%d" % pb.button_index)
	else:
		var ax := InputEventJoypadMotion.new()
		ax.axis = JOY_AXIS_LEFT_X if rng.randf() < 0.6 else JOY_AXIS_LEFT_Y
		ax.axis_value = 1.0 if rng.randf() < 0.6 else -1.0
		_send(ax, hold, "축%d=%d" % [ax.axis, int(ax.axis_value)])

func _finger(at: Vector2, hold: int) -> void:
	var f := InputEventScreenTouch.new()
	f.index = 0
	f.position = at
	f.pressed = true
	_send(f, hold, "손가락%s" % str(at.round()))

# 누를 자리. 보이는 단추가 있으면 대개 그 위다.
func _spot() -> Vector2:
	var bs: Array = []
	_buttons(get_tree().root, bs)
	var to: Transform2D = get_viewport().get_final_transform()
	if not bs.is_empty() and rng.randf() < 0.7:
		var b: Control = bs[rng.randi() % bs.size()]
		return to * (b.get_global_transform_with_canvas() * (b.size * 0.5))
	return Vector2(rng.randf_range(4.0, 1276.0), rng.randf_range(4.0, 716.0))

func _buttons(n: Node, out: Array) -> void:
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is BaseButton and not (n as BaseButton).disabled:
		out.append(n)
	for c in n.get_children():
		_buttons(c, out)

# 게임을 잘하는 사람처럼 조금 도와준다. 골 앞으로 옮기거나, 적을 쓰러뜨리거나, 다치거나, 경험치를 얻는다.
func _assist(sc: Node) -> void:
	var p: Player = sc.get("player") as Player
	if p == null or not is_instance_valid(p):
		return
	var r: float = rng.randf()
	if r < 0.34:
		if str(sc.get("_goal_type")) == "POSITION" and get_tree().get_nodes_in_group("boss").is_empty():
			note("골 앞으로")
			p.global_position = (sc.get("_goal_pos") as Vector2) + Vector2(rng.randf_range(-90.0, 10.0), 0.0)
			p.velocity = Vector2.ZERO
	elif r < 0.70:
		note("적을 친다")
		var done: Dictionary = {}
		for g in ["enemy", "boss", "boss_hittable"]:
			for n in get_tree().get_nodes_in_group(g):
				if done.has(n) or not n.has_method("take_damage") or n.is_queued_for_deletion():
					continue
				done[n] = true
				var hard: bool = n.is_in_group("boss") or n.is_in_group("boss_hittable")
				n.call("take_damage", 14 if hard else 99, 1)
				if is_instance_valid(n):
					n.call("take_damage", 14 if hard else 99, -1)
	elif r < 0.80:
		note("경험치")
		GameState.add_xp(rng.randi_range(20, 160))
	elif r < 0.92:
		note("맞는다")
		p.take_hit(1, true)
	elif r < 0.95:
		note("쓰러진다")
		GameState.player_hp = 1
		p.invuln = 0.0
		p.take_hit(1, true)
	else:
		note("회복")
		GameState.player_hp = GameState.player_max_hp

# 얌전히 하는 사람. 확인, 건너뛰기, 뒤로, 단추 누르기를 차례로 한다. 스테이지면 골로 가거나 적을 친다.
func _calm(sc: Node) -> void:
	calm += 1
	if calm % 24 != 0:
		return
	var step: int = (calm / 24) % 6
	var ask: Button = _asked()
	if ask != null:      # 드라이브를 처리하는 화면은 누르고 있어야 정해진다. 그동안 다른 것을 건드리지 않는다
		if step == 0:
			var spot: Vector2 = get_viewport().get_final_transform() * (ask.get_global_transform_with_canvas() * (ask.size * 0.5))
			if touch:
				_finger(spot, 110)
			else:
				var push := InputEventMouseButton.new()
				push.button_index = MOUSE_BUTTON_LEFT
				push.position = spot
				push.global_position = spot
				push.pressed = true
				_send(push, 110, "얌전히 누르고 있기 '%s'" % ask.text)
		return
	var bs: Array = []
	_buttons(get_tree().root, bs)
	if touch and step != 5:
		_finger(_spot() if step != 0 else Vector2(640.0, 330.0), 4)
		if step == 3 and nm(sc) == "stage" and not get_tree().paused:
			_assist(sc)
		return
	match step:
		0, 3:
			for c in ([KEY_ENTER] if step == 0 else [KEY_SPACE]):
				var e := InputEventKey.new()
				e.physical_keycode = c
				e.keycode = c
				e.pressed = true
				_send(e, 5 if nm(sc) != "ending" else 100, "얌전히 " + OS.get_keycode_string(c))
		1, 4:
			if not bs.is_empty():
				var b: Control = bs[rng.randi() % bs.size()]
				var at: Vector2 = get_viewport().get_final_transform() * (b.get_global_transform_with_canvas() * (b.size * 0.5))
				var mb := InputEventMouseButton.new()
				mb.button_index = MOUSE_BUTTON_LEFT
				mb.position = at
				mb.global_position = at
				mb.pressed = true
				_send(mb, 5, "얌전히 클릭 '%s'" % str(b.get("text")))
			elif nm(sc) == "stage" and not get_tree().paused:
				_assist(sc)
		2:
			if nm(sc) == "stage" and not get_tree().paused:
				_assist(sc)
			elif nm(sc) == "core_tunnel":
				var up := InputEventKey.new()
				up.physical_keycode = KEY_W
				up.keycode = KEY_W
				up.pressed = true
				_send(up, 120, "얌전히 W")
				var pull := InputEventKey.new()      # 드라이브는 길게 눌러야 뽑힌다
				pull.physical_keycode = KEY_SPACE
				pull.keycode = KEY_SPACE
				pull.pressed = true
				_send(pull, 120, "얌전히 길게 SPACE")
		5:
			var es := InputEventKey.new()
			es.physical_keycode = KEY_ESCAPE
			es.keycode = KEY_ESCAPE
			es.pressed = true
			_send(es, 5, "얌전히 ESC")

# 드라이브를 처리하는 화면이 떠 있으면 초점이 온 이름을 돌려준다.
func _asked() -> Button:
	for page in get_tree().root.find_children("*", "Control", true, false):
		if page is DisposalChoiceOverlay.Page and not bool(page.get("_sealed")):
			return page.call("_button", page.get("_held")) as Button
	return null

func _progress(sc: Node) -> String:
	var p: Node2D = sc.get("player") if nm(sc) == "stage" else null
	var hp: String = ""
	if nm(sc) == "stage":
		for g in ["boss", "boss_hittable"]:
			for n in get_tree().get_nodes_in_group(g):
				hp += str(n.get("hp")) + ","
	var foes: int = get_tree().get_nodes_in_group("enemy").size()
	return "%s|%s:%d|%s|%s|%d|%s|%s" % [nm(sc), GameState.current_route_id, GameState.current_segment, get_tree().paused, hp, foes, sc.get("goal_reached") if nm(sc) == "stage" else "", _words()]

func _words() -> String:
	var out: Array = []
	_collect(get_tree().root, out)
	return "/".join(out).left(500)

func _collect(n: Node, out: Array) -> void:
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return
	if n is Label and (n as Label).text.length() > 3:
		out.append((n as Label).text.left(24) + str((n as Label).visible_characters))
	elif n is RichTextLabel:
		out.append(str((n as RichTextLabel).visible_characters) + (n as RichTextLabel).get_parsed_text().left(24))
	for c in n.get_children():
		_collect(c, out)

func _describe(sc: Node) -> String:
	if sc == null:
		return "장면 없음"
	var tops: Array = []
	for l in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if (l as CanvasLayer).visible and (l as CanvasLayer).layer >= 20 and l.get_child_count() > 0:
			tops.append("%d:%s" % [(l as CanvasLayer).layer, l.get_script().get_global_name() if l.get_script() != null else l.name])
	var f: Control = get_viewport().gui_get_focus_owner()
	var d: String = "%s stage=%d route=%s:%d 멈춤=%s 빠르기=%.2f 전투막힘=%s 초점=%s 위=%s" % [nm(sc), GameState.current_stage, GameState.current_route_id, GameState.current_segment, get_tree().paused, Engine.time_scale, GameState.restrict_combat_input, "없음" if f == null else str(f.name) + "'" + str(f.get("text")) + "'", ",".join(tops)]
	if nm(sc) == "stage":
		var p: Node2D = sc.get("player")
		d += " 골=%s/%s 닿음=%s 쓰러짐=%s 요원=%s 적=%d" % [sc.get("_goal_type"), sc.get("_goal_pos"), sc.get("goal_reached"), sc.get("_death_beat_active"), str(p.global_position.round()) if p != null and is_instance_valid(p) else "없음", get_tree().get_nodes_in_group("enemy").size()]
	return d + " 글=" + _words().left(260)

func _stuck(sc: Node, why: String) -> void:
	stuck += 1
	say("FAIL 막힘(%s): %s / 한 일: %s" % [why, _describe(sc), log_])
	_restart()

# 아무 데서나 다시 시작한다. 새 판, 이어하기, 막마다의 방, 결말, 크레딧.
func _restart() -> void:
	restarts += 1
	_release_all()
	calm = 0
	moved_at = tick
	in_scene = 0
	get_tree().paused = false
	Engine.time_scale = 1.0
	log_.clear()
	var r: int = rng.randi_range(0, 5)
	if r <= 1:
		note("타이틀로")
		SceneRouter.go(get_tree(), SceneRouter.TITLE)
		return
	GameState.start_main_game()
	GameState.current_stage = rng.randi_range(0, GameState.TOTAL_STAGES - 1)
	note("새 판 stage=%d" % GameState.current_stage)
	if r <= 3:
		for i in GameState.current_stage:
			GameState.route_history.append("x%d" % i)
		SceneRouter.go(get_tree(), SceneRouter.ROUTE_MAP)
		return
	var pool: Array = RouteData.get_route_pool_for_stage(GameState.current_stage)
	if not pool.is_empty():
		GameState.record_route_choice(pool[rng.randi() % pool.size()], "")
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
