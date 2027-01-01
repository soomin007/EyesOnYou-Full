extends Node

# 게임을 처음 켠 사람의 첫 몇 분. 타이틀에서 첫 방의 출구까지를 진짜 키와 터치로 지나가며 잰다.
# 재는 것은 네 가지다. 언제 처음 움직이고 쏘고 잡는가, 새로 읽을 글자가 몇 자인가, 글을 넘기거나 고르려고 몇 번 누르는가,
# 그리고 요원을 움직일 수 없는 시간이 얼마나 되는가.
#
# 실행: python tools/first_minutes.py run <폴더>        (갈래를 여럿 돌려 표로 만든다)
# 환경: FIRST_WHO=reader  화면에 뜬 글을 다 읽고 넘긴다. 읽는 속도는 CPS 로 셈한다. 시간의 위쪽 끝이다
#                 rusher  누를 수 있게 되면 바로 누른다. 시간의 아래쪽 끝이다
#       FIRST_HAND=wasd, arrows, touch
#       FIRST_PATH=plain  시키는 대로 한다
#                  under  점프 단계에서 발판에 오르지 않고 그 밑으로 걸어간다
#                  single 둘째 발판 앞에서 점프를 한 번만 누른다. 머리 위에 글쇠가 뜨면 그때서야 한 번 더 누른다
#                  past   표적을 쏘지 않고 지나쳐 걸어간다
#                  over   가시를 대시로 지나지 않고 뛰어넘는다
#                  tread  가시를 그냥 밟고 걸어간다
#                  fall   첫 방에서 하나를 잡고 쓰러진다. 막의 처음부터 다시 방에 들어설 때까지 이어 잰다
#                  skip   튜토리얼 없이 시작한다
#       FIRST_FILM=<폴더>  지나가는 화면을 FIRST_EVERY 프레임마다 찍는다(창으로 띄웠을 때만). FIRST_FROM 과 FIRST_TO 는 켠 뒤로 몇 초
#       FIRST_JSON=1       잰 것을 [FIRST] DONE {...} 한 줄로 적는다
#       EOY_LANG=en        다른 언어로 잰다
# 나아갈 수 없는 자리가 있으면 [FIRST] FAIL 을 적고 종료 코드 1 로 끝난다(python tools/qa.py --only first).
#
# 첫 방은 봇(BotDriver)이 싸운다. 사람이 걸리는 시간이 아니라, 첫 적과 첫 처치가 언제쯤 오는지를 보는 자리다.

const KEYS: Dictionary = {
	"wasd": {"move_left": KEY_A, "move_right": KEY_D, "move_down": KEY_S, "jump": KEY_SPACE, "attack": KEY_J, "dash": KEY_K, "skill": KEY_L},
	"arrows": {"move_left": KEY_LEFT, "move_right": KEY_RIGHT, "move_down": KEY_DOWN, "jump": KEY_SPACE, "attack": KEY_X, "dash": KEY_C, "skill": KEY_V},
}
const FINGERS: Array[String] = ["", "move_left", "move_right", "move_down", "jump", "attack", "dash", "skill"]   # 동작마다 손가락 하나. 0번은 메뉴를 누른다
# 화면의 글을 읽는 속도(1초에 몇 자). 넷플릭스의 자막 지침이 어른에게 맞춰 정한 값이다.
# 한국어는 그 지침대로 띄어쓰기, 문장 부호, 라틴 글자를 반 자로 친다.
const CPS: Dictionary = {"ko": 12.0, "en": 20.0}
const REACT: float = 0.35          # 새 화면을 알아보고 손이 움직이기까지
const DEBUG_ONLY: Array[String] = ["검증 갤러리"]   # 배포판에는 없는 단추
const LIMIT_S: float = 420.0
const STAGE_LIMIT_S: float = 90.0

var who: String = "reader"
var hand: String = "wasd"
var path: String = "plain"
var _cps: float = 12.0
var _film: String = ""
var _every: int = 30
var _span: Vector2 = Vector2(0.0, LIMIT_S)
var _tick: int = 0
var _over: bool = false

var _segs: Array = []              # [{name, from, to, held, chars, presses, texts}]
var _seen: Dictionary = {}         # 이미 읽은 글
var _unread: float = 0.0           # 새로 떴는데 아직 읽지 않은 글자 수
var _marks: Dictionary = {}        # 처음 있었던 때(초)
var _notes: Array = []             # 막힌 자리와 그때 화면에 있던 글
var _down: Dictionary = {}         # 누르고 있는 동작
var _kills0: int = 0
var _room: bool = false
var _blocked: bool = false

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	process_mode = Node.PROCESS_MODE_ALWAYS
	who = _env("FIRST_WHO", who)
	hand = _env("FIRST_HAND", hand)
	path = _env("FIRST_PATH", path)
	_film = _env("FIRST_FILM", "")
	_every = maxi(1, int(_env("FIRST_EVERY", "30")))
	_span = Vector2(float(_env("FIRST_FROM", "0")), float(_env("FIRST_TO", str(LIMIT_S))))
	_cps = float(CPS.get(Loc.lang, 20.0))
	if hand == "touch":
		OrientationGuard.set("_touch_cached", 1)
	if _film != "":
		GameState.auto_fullscreen = false   # 터치 기기는 첫 두드림에 전체 화면이 된다. 그러면 창을 폰 크기로 띄워도 모니터 크기로 찍힌다
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	_leave_scene.call_deferred()

func _env(key: String, other: String) -> String:
	var v: String = OS.get_environment(key)
	return v if v != "" else other

# 장면이 바뀌어도 남도록 뿌리로 옮기고, 지금 장면 자리에는 빈 노드를 둔다.
func _leave_scene() -> void:
	var tree: SceneTree = get_tree()
	var root: Node = tree.root
	get_parent().remove_child(self)
	var stub := Node.new()
	root.add_child(stub)
	tree.current_scene = stub
	root.add_child(self)
	SceneRouter.go(tree, SceneRouter.TITLE)
	_play()

# ── 매 틱 보는 것 ─────────────────────────────────────────

func _physics_process(_delta: float) -> void:
	if _over or _segs.is_empty():
		return
	_tick += 1
	var seg: Dictionary = _segs[-1]
	var p: Node2D = _agent()
	var free: bool = p != null and not get_tree().paused
	if not free:
		seg["held"] = int(seg["held"]) + 1
	elif not _marks.has("control"):
		_mark("control")
	if p != null and int(p.get("shots_fired")) > 0:
		_mark("room_shot" if _room else "shot")
	if _room:
		if GameState.kills_total > _kills0:
			_mark("kill")
		if not _marks.has("foe") and _foe_in_view():
			_mark("foe")
	if _tick % 6 == 0:
		_look(get_tree().root)
	if _film != "" and _tick % _every == 0 and _tick >= int(_span.x * 60.0):
		_shoot()
	if _tick > int(_span.y * 60.0):
		_finish(true)
		return
	if _tick > int(LIMIT_S * 60.0):
		_note("시간 초과")
		_finish(false)

func _shoot() -> void:
	var at: int = _tick
	var seg: String = str((_segs[-1] as Dictionary)["name"])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%05d_%s.png" % [_film, at, seg])

func _agent() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _foe_in_view() -> bool:
	var view: Rect2 = get_viewport().get_visible_rect()
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Enemy and not (e as Enemy).dead and view.has_point((e as Enemy).get_global_transform_with_canvas().origin):
			return true
	return false

# 처음 보는 글을 지금 단계에 적는다. 직접 그리는 글(draw_string)은 볼 수 없다.
func _look(n: Node) -> void:
	if n == self:
		return
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	var said: String = ""
	if n is Label:
		said = n.atr((n as Label).text)
	elif n is Button:
		said = n.atr((n as Button).text)
	elif n is RichTextLabel:
		said = (n as RichTextLabel).get_parsed_text()
	elif n is UiHint:
		said = Loc.t((n as UiHint).text)
	said = said.replace(char(0x2060), "").replace(char(0x200B), "").replace("\n", " ").strip_edges()
	if said.length() > 1 and not _seen.has(said) and not DEBUG_ONLY.has(said) and _on_screen(n as Control):
		_seen[said] = true
		for ch in said:
			_unread += 0.5 if Loc.lang == "ko" and ch.unicode_at(0) < 0x1100 else 1.0
		var seg: Dictionary = _segs[-1]
		seg["chars"] = int(seg["chars"]) + said.length()
		(seg["texts"] as Array).append(said)
	for c in n.get_children():
		_look(c)

func _on_screen(c: Control) -> bool:
	var at: Vector2 = c.get_global_transform_with_canvas() * (c.size * 0.5)
	return get_viewport().get_visible_rect().has_point(at)

# ── 적어 두기 ─────────────────────────────────────────────

func _seg(title: String) -> void:
	if not _segs.is_empty():
		(_segs[-1] as Dictionary)["to"] = _tick
	_segs.append({"name": title, "from": _tick, "to": _tick, "held": 0, "chars": 0, "presses": 0, "texts": []})

func _mark(what: String) -> void:
	if not _marks.has(what):
		_marks[what] = snappedf(_tick / 60.0, 0.1)

func _note(what: String) -> void:
	var here: Array = []
	_words(get_tree().root, here)
	var p: Node2D = _agent()
	_notes.append({"what": what, "t": snappedf(_tick / 60.0, 0.1), "x": int(p.global_position.x) if p != null else -1, "on_screen": here})

# 사람이라면 여기서 더 나아가지 못한다. 적어 두고, 뒤를 마저 재려고 도구가 대신 풀어 준다. 끝에는 실패로 친다.
func _stuck(what: String) -> void:
	_note(what)
	_blocked = true
	print("[FIRST] FAIL %s-%s-%s %s" % [who, hand, path, what])

func _words(n: Node, out: Array) -> void:
	if n == self or (n is CanvasItem and not (n as CanvasItem).visible) or (n is CanvasLayer and not (n as CanvasLayer).visible):
		return
	if n is Label and (n as Label).text.length() > 1 and _on_screen(n as Control):
		out.append(n.atr((n as Label).text).replace(char(0x2060), "").replace("\n", " "))
	for c in n.get_children():
		_words(c, out)

func _finish(ok: bool) -> void:
	if _over:
		return
	_over = true
	if not _segs.is_empty():
		(_segs[-1] as Dictionary)["to"] = _tick
	for a in _down.keys():
		_act(str(a), false)
	ok = ok and not _blocked
	if _env("FIRST_JSON", "") != "":
		print("[FIRST] DONE " + JSON.stringify({"ok": ok, "who": who, "hand": hand, "path": path, "lang": Loc.lang, "cps": _cps,
			"total": _tick, "marks": _marks, "notes": _notes, "segs": _segs}))
	get_tree().quit(0 if ok else 1)

# ── 손 ────────────────────────────────────────────────────

func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)

# 화면의 한 점(뷰포트 좌표)을 손가락으로 누른다. 마우스 흉내는 엔진이 한다.
func _finger(id: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = get_window().get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)

func _act(action: String, on: bool) -> void:
	if on == _down.has(action):
		return
	if hand != "touch":
		_key((KEYS[hand] as Dictionary)[action], on)
	elif not on:
		_finger(FINGERS.find(action), _down[action], false)   # 장면이 바뀌어 패드가 사라졌어도 손가락은 뗀다
	if not on:
		_down.erase(action)
		return
	_down[action] = Vector2.ZERO
	for pad in get_tree().root.find_children("*", "CanvasLayer", true, false) if hand == "touch" else []:
		if pad is TouchControls:
			for b in (pad as TouchControls)._buttons:
				if str((b as Dictionary)["action"]) == action:
					_down[action] = (b as Dictionary)["center"]
					_finger(FINGERS.find(action), _down[action], true)

func _tap(action: String, hold: int = 4) -> void:
	_act(action, true)
	await _ticks(hold)
	_act(action, false)

func _let_go() -> void:
	for a in _down.keys():
		_act(str(a), false)

# 글을 넘기거나 고르려고 한 번 누른다.
func _press_key(code: Key, next: String = "") -> void:
	(_segs[-1] as Dictionary)["presses"] = int((_segs[-1] as Dictionary)["presses"]) + 1
	_key(code, true)
	await _ticks(3)
	_key(code, false)
	if next != "":
		_seg(next)
	await _ticks(1)

func _press_at(at: Vector2, next: String = "") -> void:
	(_segs[-1] as Dictionary)["presses"] = int((_segs[-1] as Dictionary)["presses"]) + 1
	_finger(0, at, true)
	await _ticks(3)
	_finger(0, at, false)
	if next != "":
		_seg(next)
	await _ticks(1)

# 단추를 고른다. next 를 주면 누른 순간부터 그 이름의 단계로 친다.
func _press_on(b: Button, next: String = "") -> void:
	if hand == "touch":
		await _press_at(b.get_global_transform_with_canvas() * (b.size * 0.5), next)
	else:
		await _press_key(KEY_ENTER, next)

# ── 기다리기 ──────────────────────────────────────────────

func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _until(ask: Callable, limit_s: float) -> bool:
	for i in int(limit_s * 60.0):
		if _over or bool(ask.call()):
			return true
		await get_tree().physics_frame
	return false

# 새로 뜬 글을 다 읽는다. 바쁜 사람은 알아보기만 하고 손을 움직인다.
func _read() -> void:
	await _ticks(7)          # 글을 훑는 것이 여섯 틱에 한 번이다
	if who == "reader":
		await _ticks(int(_unread / _cps * 60.0))
	_unread = 0.0
	await _ticks(int(REACT * 60.0))

func _at(scene: String) -> bool:
	var sc: Node = get_tree().current_scene
	return sc != null and sc.scene_file_path.get_file().get_basename() == scene

# ── 흐름 ──────────────────────────────────────────────────

func _play() -> void:
	_seg("title")
	await _until(_at.bind("title"), 5.0)
	var sc: Node = get_tree().current_scene
	# 제목에서 무엇이든 한 번 누른다
	await _until(func() -> bool: return sc.get("_prompt") != null, 3.0)
	await _read()
	if hand == "touch":
		await _press_at(Vector2(640.0, 360.0), "")
	else:
		await _press_key(KEY_ENTER, "")
	for page in ["title", "level", "mode"]:      # 메뉴, 난이도, 튜토리얼부터 할지
		await _until(func() -> bool: return sc.get("_first") != null and (sc.get("_first") as Button).is_inside_tree(), 3.0)
		await _read()
		var b: Button = sc.get("_first")
		if page == "mode" and path == "skip":
			b = _button_named(sc, "바로 시작")
			if hand != "touch":
				_key(KEY_RIGHT, true)
				await _ticks(3)
				_key(KEY_RIGHT, false)
				await _ticks(3)
		await _press_on(b, {"title": "level", "level": "mode", "mode": "act" if path == "skip" else "1 move"}[page])
		await _ticks(6)
	if path != "skip":
		await _tutorial()
	await _briefing()
	await _pick_route()
	await _first_room()
	_finish(true)

func _button_named(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text:
		return n as Button
	for c in n.get_children():
		var got: Button = _button_named(c, text)
		if got != null:
			return got
	return null

# ── 튜토리얼 ──────────────────────────────────────────────

func _tutorial() -> void:
	await _until(func() -> bool: return _at("tutorial") and _agent() != null, 8.0)
	var sc: Node = get_tree().current_scene
	await _read()
	_act("move_right", true)
	await _until(func() -> bool: return int(sc.get("step")) >= 1, 12.0)
	_seg("2 jump")
	if who == "reader":
		_act("move_right", false)
	await _read()
	if path == "under":
		await _walk_until_blocked("발판에 오르지 않고 지나갔다", 1500.0, sc, 1)
	await _climb(sc)
	_seg("3 shoot")
	await _until(func() -> bool: return int(sc.get("step")) >= 2, 2.0)
	await _read()
	if path == "past":
		await _walk_until_blocked("표적을 쏘지 않고 지나갔다", 1850.0, sc, 2)
	await _walk_to(1590.0)
	await _until(func() -> bool: return (_agent() as CharacterBody2D).is_on_floor(), 2.0)
	await _face(1)
	await _fire_until(func() -> bool: return int(sc.get("step")) >= 3, 8.0)
	_mark("target")
	_seg("4 level")
	await _read()
	await _walk_to(2050.0)
	await _fire_until(func() -> bool: return int(sc.get("levelup_kills")) >= 1, 8.0)
	await _walk_to(2200.0)
	await _fire_until(func() -> bool: return int(sc.get("levelup_kills")) >= 2, 8.0)
	_act("move_right", true)
	var opened: bool = await _until(func() -> bool: return sc.get("levelup_overlay") != null, 8.0)
	_let_go()
	if not opened:
		_stuck("표적 둘을 잡고 구슬을 다 먹었는데 레벨이 오르지 않았다. 레벨 %d, 경험치 %d/%d" % [GameState.player_level, GameState.player_xp, GameState.xp_to_next()])
		sc.call("_on_xp_collected", GameState.add_xp(GameState.xp_to_next() - GameState.player_xp))
	_seg("card")
	await _read()
	for tries in 6:
		if int(sc.get("step")) >= 4 or await _confirm_overlay(sc.get("levelup_overlay")):
			break
	_seg("5 skill")
	await _read()
	await _walk_to(2560.0)
	await _face(1)
	for i in 6:
		if int(sc.get("step")) >= 5:
			break
		await _throw_to(2816.0)
		await _until(func() -> bool: return int(sc.get("step")) >= 5, 4.2)
	_seg("6 dash")
	await _read()
	if hand != "touch":
		_note("안내에 적힌 키: " + GameState.controls_hint_line().replace("   ", ", "))
	if path == "over":
		await _hop_spikes(sc)
	if path == "tread":
		_act("move_right", true)
		await _ticks(5 * 60)
		_act("move_right", false)
		_note("가시로 걸어 들어갔다. 지나왔는가: %s" % ("예" if _agent().global_position.x > 3280.0 else "아니오"))
	if int(sc.get("step")) < 6:
		var near: float = 3070.0
		if _agent().global_position.x > near + 60.0:
			await _walk_to(near)
		_act("move_right", true)
		await _until(func() -> bool: return _agent().global_position.x >= near, 6.0)
		await _tap("dash")
		await _until(func() -> bool: return int(sc.get("step")) >= 6, 2.0)
	_seg("out")
	_act("move_right", true)
	await _until(func() -> bool: return not _at("tutorial"), 12.0)
	_let_go()

# 막힐 때까지 오른쪽으로 걸어 본다. 어디서 멈추는지, 그때 화면에 무엇이 떠 있는지를 적고 할 일이 있는 자리로 돌아간다.
func _walk_until_blocked(what: String, back_to: float, sc: Node, step: int) -> void:
	_act("move_right", true)
	var was: float = -999.0
	var still: int = 0
	for i in 40 * 60:
		await get_tree().physics_frame
		if int(sc.get("step")) != step:
			break
		var x: float = _agent().global_position.x
		still = still + 1 if absf(x - was) < 0.5 else 0
		was = x
		if still > 40:
			break
	_act("move_right", false)
	await _ticks(60)
	_note("%s. 할 일이 있는 자리까지 %d px" % [what, int(absf(_agent().global_position.x - back_to))])
	if int(sc.get("step")) == step:
		await _walk_to(back_to - 620.0 if step == 1 else back_to - 260.0)

func _walk_to(x: float) -> void:
	var way: String = "move_right" if _agent().global_position.x < x else "move_left"
	_act(way, true)
	var right: bool = way == "move_right"
	await _until(func() -> bool: return _agent().global_position.x >= x if right else _agent().global_position.x <= x, 20.0)
	_act(way, false)
	await _ticks(2)

func _face(dir: int) -> void:
	var p: Node2D = _agent()
	if int(p.get("facing")) != dir:
		await _tap("move_right" if dir > 0 else "move_left", 3)

func _fire_until(ask: Callable, limit_s: float) -> void:
	_act("attack", true)
	await _until(ask, limit_s)
	_act("attack", false)

# 세 발판을 차례로 오른다. 첫째와 셋째는 한 번 뛰고, 둘째는 공중에서 한 번 더 뛴다. 그 말은 첫 발판에 올라섰을 때 나오므로 거기서 읽는다.
func _climb(sc: Node) -> void:
	for leg in [[905.0, 1010.0, 508.0, 1], [1090.0, 1255.0, 378.0, 2], [1325.0, 1480.0, 298.0, 1]]:
		if int(leg[3]) == 2:
			await _read()
			if path == "single":
				await _press_once(sc)
		for tries in 4:
			if int(sc.get("step")) != 1 or _agent().global_position.y < float(leg[2]) + 6.0:
				break
			if int(leg[3]) == 2 and _agent().global_position.y > 514.0:
				await _leap(1040.0, 1050.0, 1)   # 떨어졌으면 첫 발판부터 다시 오른다
			await _leap(float(leg[0]), float(leg[1]), int(leg[3]))
		if int(sc.get("step")) != 1:
			break
	if int(sc.get("step")) == 1:
		await _walk_to(1500.0)
	_let_go()

# 두 번 뛸 수 있다는 것을 모르는 사람. 둘째 발판에 한 번 뛰어서만 오르려 하고, 그때마다 화면에 무엇이 떠 있는지 적는다.
# 머리 위에 글쇠가 뜨면 알아보고 손이 움직일 만큼 늦게 누른다. 그래도 발판에 닿아야 한다.
func _press_once(sc: Node) -> void:
	var p := _agent() as CharacterBody2D
	for tries in 4:
		await _walk_to(1090.0)
		_act("move_right", true)
		await _tap("jump", 3)
		var shown: Array = [false]
		await _until(func() -> bool:
			var cue: Variant = sc.get("press_cue")
			shown[0] = cue != null and (cue as CanvasItem).visible
			return bool(shown[0]) or p.is_on_floor(), 2.0)
		if bool(shown[0]):
			await _ticks(int(REACT * 60.0))
			await _tap("jump", 3)
			await _until(func() -> bool: return p.global_position.x >= 1255.0, 1.5)
		_act("move_right", false)
		await _until(func() -> bool: return p.is_on_floor(), 2.0)
		var up: bool = p.global_position.y < 384.0
		await _ticks(12)
		_note("둘째 발판에 점프를 %s 눌러 뛰었다. 올랐는가: %s" % ["머리 위의 글쇠를 보고 한 번 더" if bool(shown[0]) else "한 번만", "예" if up else "아니오"])
		if up:
			if not bool(shown[0]):
				_stuck("점프를 한 번만 눌러 둘째 발판에 올랐다. 더블 점프를 배우지 않고 지나간다")
			return
		await _read()
		await _leap(1040.0, 1050.0, 1)
	_stuck("머리 위에 뜬 글쇠를 보고 눌러도 둘째 발판에 오르지 못했다")

func _leap(from_x: float, to_x: float, presses: int) -> void:
	await _walk_to(from_x)
	var p := _agent() as CharacterBody2D
	await _until(func() -> bool: return p.is_on_floor(), 2.0)
	_act("move_right", true)
	await _tap("jump", 3)
	if presses > 1:
		await _until(func() -> bool: return p.velocity.y > -90.0, 1.0)
		await _tap("jump", 3)
	await _until(func() -> bool: return p.global_position.x >= to_x, 1.5)
	_act("move_right", false)
	await _until(func() -> bool: return p.is_on_floor(), 2.0)

# 떨어질 자리가 x 에 닿을 때까지 모았다가 던진다.
func _throw_to(x: float) -> void:
	var p := _agent() as Player
	await _until(func() -> bool: return p.skill_charges > 0, 5.0)
	_act("skill", true)
	await _until(func() -> bool:
		var v: Vector2 = p._grenade_launch_velocity()
		var o: Vector2 = p._grenade_origin()
		var t: float = (-v.y + sqrt(v.y * v.y + 2.0 * Player.GRAVITY * 28.0)) / Player.GRAVITY
		return p._charging and o.x + v.x * t >= x, 1.5)
	_act("skill", false)

func _hop_spikes(sc: Node) -> void:
	var p := _agent() as CharacterBody2D
	_act("move_right", true)
	await _until(func() -> bool: return p.global_position.x >= 3120.0, 6.0)
	await _tap("jump", 3)
	await _ticks(18)
	await _tap("jump", 3)
	await _until(func() -> bool: return p.global_position.x >= 3400.0, 4.0)
	await _ticks(20)
	_act("move_right", false)
	_note("가시를 뛰어넘어 막 앞에 섰다")
	await _tap("dash")          # 표지가 대시를 누르라고 하니 그 자리에서 눌러 본다
	await _ticks(60)
	_note("막 앞에서 대시를 눌렀다. 열렸는가: %s" % ("예" if int(sc.get("step")) >= 6 else "아니오"))

# ── 멈춘 화면 ─────────────────────────────────────────────

# 카드의 단추를 누른다. 초점이 늦게 오는 화면이라 먹히지 않으면 다시 누른다.
func _confirm_overlay(layer: Variant) -> bool:
	if layer == null or not is_instance_valid(layer):
		return true
	var bs: Array = []
	_buttons(layer as Node, bs)
	if bs.is_empty():
		return false
	var b: Button = bs[0]
	if hand != "touch":
		await _until(func() -> bool: return not is_instance_valid(b) or b.has_focus(), 2.0)
	if is_instance_valid(b):
		await _press_on(b)
	await _ticks(10)
	return not is_instance_valid(layer)

func _buttons(n: Node, out: Array) -> void:
	if n is Button and (n as Button).is_visible_in_tree() and not (n as Button).disabled:
		out.append(n)
	for c in n.get_children():
		_buttons(c, out)

# ── 브리핑과 지도 ─────────────────────────────────────────

func _briefing() -> void:
	if str((_segs[-1] as Dictionary)["name"]) != "act":
		_seg("act")
	if not await _until(_at.bind("briefing"), 5.0):
		_stuck("브리핑으로 넘어가지 않았다")
		_finish(false)
		return
	var sc: Node = get_tree().current_scene
	if who == "rusher":
		_unread = 0.0
	await _until(func() -> bool: return not bool(sc.get("card_active")), 5.0)
	var n: int = 1
	_seg("say 1")
	while _at("briefing") and not _over:
		var line: int = int(sc.get("line_idx"))
		await _read()
		if who == "reader":
			await _until(func() -> bool: return bool(sc.get("done")), 20.0)
		for tries in 12:
			if hand == "touch":
				await _press_at(get_viewport().get_visible_rect().size * Vector2(0.5, 0.4))
			else:
				await _press_key(_next_key())
			if not _at("briefing") or not is_instance_valid(sc) or int(sc.get("line_idx")) != line:
				break
			await _ticks(12)
		n += 1
		_seg("say %d" % n if _at("briefing") else ("map" if _at("route_map") else "in"))

# 글을 넘기는 키. 화살표로 움직이는 사람은 왼손이 Z 에 있다. 둘 다 게임에서는 점프다.
func _next_key() -> Key:
	return KEY_Z if hand == "arrows" else KEY_SPACE

func _pick_route() -> void:
	if _over:
		return
	# 게임을 처음 켠 사람은 첫 스테이지에서 지도를 거치지 않는다(SceneRouter.straight_in).
	await _until(func() -> bool: return _at("route_map") or _at("stage"), 5.0)
	if _at("stage"):
		return
	var sc: Node = get_tree().current_scene
	var pool: Array = sc.get("pool")
	var want: int = 0
	for i in pool.size():
		if str((pool[i] as Dictionary).get("id", "")) == str(sc.get("recommended_id")):
			want = i
	await _read()
	if hand == "touch":
		# 지도는 뜨고 1초 동안 두드림을 받지 않는다(UiKit.hold_clicks). 바쁜 사람은 아무 일이 없으면 한 번 더 두드린다.
		for i in 3:
			await _press_on((sc.get("buttons") as Array)[want])
			if await _until(func() -> bool: return not _at("route_map"), 0.9):
				break
	else:
		if who == "rusher" and not _marks.has("died"):
			# 브리핑을 다섯 번 내리 같은 키로 넘겼으니 여기서도 먼저 눌러 본다.
			var lit: bool = false
			for i in 3:
				if _at("route_map"):
					await _press_key(_next_key())
					await _ticks(4)
					lit = lit or (_at("route_map") and (sc.get("_hint") as Control).scale.x > 1.01)
					await _ticks(14)
			_note("지도가 뜨자마자 %s 를 눌렀다. 고르기 전에 들어갔는가: %s. 눌러야 할 키를 짚어 주는가: %s" % [
				OS.get_keycode_string(_next_key()), "아니오" if _at("route_map") else "예", "예" if lit else "아니오"])
			if not _at("route_map"):
				return
		await _until(func() -> bool: return get_viewport().gui_get_focus_owner() != null, 3.0)
		for i in pool.size():       # 다른 길도 한 번 들여다보고 추천하는 길로 돌아온다
			if who == "reader" or int(sc.get("hovered_idx")) != want:
				await _press_key(KEY_RIGHT)
				await _read()
			if who != "reader" and int(sc.get("hovered_idx")) == want:
				break
		await _press_key(KEY_ENTER)
	if not await _until(_at.bind("stage"), 6.0):
		_note("길을 골랐는데 방으로 들어가지 않았다")

# ── 첫 방 ─────────────────────────────────────────────────

func _first_room() -> void:
	if _over:
		return
	await _until(func() -> bool: return _at("stage") and _agent() != null, 8.0)
	_seg("room")
	_mark("room")
	_marks.erase("room_shot")
	_kills0 = GameState.kills_total
	_room = true
	var sc: Node = get_tree().current_scene
	_agent().connect("damaged", _mark.bind("hurt"))
	_agent().connect("died", _mark.bind("died"))
	await _read()
	var bot := BotDriver.new()
	bot.setup(sc)
	add_child(bot)
	bot.process_mode = Node.PROCESS_MODE_PAUSABLE
	for i in int(STAGE_LIMIT_S * 60.0):
		await get_tree().physics_frame
		if _over or not is_instance_valid(sc) or not _at("stage"):
			break
		if bool(sc.get("goal_reached")):
			_mark("clear")
			break
		if _marks.has("died"):
			break
		if path == "fall" and _marks.has("kill") and not get_tree().paused:
			bot.stop()
			await _fall()
			return
		if get_tree().paused:
			var top: Node = _top_overlay(sc)
			if top != null:
				_seg("card")
				await _read()
				for tries in 6:
					if await _confirm_overlay(top) or not get_tree().paused:
						break
				_seg("room")
	bot.stop()
	if not _marks.has("clear") and not _marks.has("died"):
		_stuck("첫 방을 끝내지 못했다")

# 체력이 한 칸 남은 채로 맞아 쓰러진다. 사망 화면을 넘기고 막의 처음으로 돌아와 다시 방에 선다.
func _fall() -> void:
	var p: Player = _agent() as Player
	GameState.player_hp = 1
	p.invuln = 0.0
	p.take_hit(1, true)
	await _until(func() -> bool: return _death_page() != null, 10.0)
	_seg("dead")
	await _read()
	await _until(func() -> bool: return _death_page() == null or float(_death_page().get("input_lockout_t")) <= 0.0, 5.0)
	for tries in 6:
		if _death_page() == null:
			break
		if hand == "touch":
			var rows: Array = []
			_buttons(_death_page(), rows)
			await _press_on(rows[0])      # 첫 줄이 다시 시작이다
		else:
			await _press_key(_next_key())
		await _ticks(12)
	await _until(_at.bind("briefing"), 5.0)
	if _at("briefing") and (get_tree().current_scene.get("lines") as Array).size() > 1:
		_stuck("쓰러진 뒤에 첫인사를 또 읽어야 한다")
	await _briefing()
	await _pick_route()
	if await _until(func() -> bool: return _at("stage") and _agent() != null, 8.0):
		_seg("again")
		_mark("again")

func _death_page() -> Node:
	for n in get_tree().root.find_children("*", "Control", true, false):
		var s: Script = n.get_script() as Script
		if s != null and s.resource_path == "res://scripts/Death.gd":
			return n
	return null

# 화면을 멈춘 판(레벨업). 단추가 있는 것 가운데 가장 위에 있는 층이다.
func _top_overlay(sc: Node) -> Node:
	var best: CanvasLayer = null
	for n in sc.find_children("*", "CanvasLayer", true, false):
		var c: CanvasLayer = n as CanvasLayer
		var bs: Array = []
		if c.visible and c.layer >= 40:
			_buttons(c, bs)
		if not bs.is_empty() and (best == null or c.layer > best.layer):
			best = c
	return best
