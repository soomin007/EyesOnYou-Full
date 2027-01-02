extends Node

# 적의 총을 주워 쓰는 시험 방을 해 보는 하니스(tools/gun_play.py 가 부른다).
#
# 환경 변수
#   GUN_MODE    new, usual, deft, hold   손재주가 다른 봇(tools/BotHand.gd)이 네 방을 끝까지 간다
#               rules                     규칙을 하나씩 떼어 본다
#               cards                     첫 화면(Main)에서 시작 카드, 네 방, 끝 카드, 나가기까지 지나가 본다. EOY_TRY=guns 와 함께 준다
#               scene                     GUN_SCENE 에 적은 장면을 세워 놓고 찍는다
#   GUN_SEED    봇의 버릇을 바꾸는 씨앗
#   GUN_ROOM    1~4 이면 그 방 하나만 한다
#   GUN_OUT     그림을 둘 폴더. 비우면 그림 없이 돈다
#   GUN_FILM    처음,끝,간격(프레임). 그 사이를 일정한 간격으로 찍는다

const LIMIT: float = 900.0

var _t: float = 0.0
var _frame: int = 0
var _mode: String = OS.get_environment("GUN_MODE")
var _out: String = OS.get_environment("GUN_OUT")
var _film: PackedStringArray = OS.get_environment("GUN_FILM").split(",", false)
var _dice: int = int(OS.get_environment("GUN_SEED"))
var _stage: Stage = null
var _bot: BotDriver = null
var _bad: int = 0
var _rooms: Array = []
var _was: Dictionary = {}
var _arm_was: String = ""
var _shots: Dictionary = {}
var _hurt: int = 0
var _why: Dictionary = {}

func _ready() -> void:
	GameState.persist_blocked = true
	GameState.gear = OS.get_environment("SHOT_GEAR")      # 스킨(sky, gold)을 입고 찍는다
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	seed(20270101 + _dice * 7919)
	match _mode:
		"rules": _rules.call_deferred()
		"cards": _cards.call_deferred()
		"scene": _pose.call_deferred()
		_: _play.call_deferred()

func _p() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func _note(what: String) -> void:
	var p := _p()
	print("[GUN] %6.2f x=%4d y=%4d %s" % [_t, int(p.global_position.x) if p != null else -1, int(p.global_position.y) if p != null else -1, what])

func _expect(what: String, ok: bool, extra: String = "") -> void:
	_bad += 0 if ok else 1
	print("[GUN] %s %s %s" % ["PASS" if ok else "FAIL", what, extra])

func _shoot(tag: String) -> void:
	if _out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, tag])

func _tick() -> void:
	await get_tree().physics_frame
	_t += 1.0 / 60.0
	_frame += 1
	if _film.size() == 3 and _frame >= int(_film[0]) and _frame <= int(_film[1]) and (_frame - int(_film[0])) % maxi(int(_film[2]), 1) == 0:
		await _shoot("f%05d" % _frame)

func _frames(n: int) -> void:
	for i in n:
		await _tick()

func _until(ok: Callable, most: int) -> bool:
	for i in most:
		if ok.call():
			return true
		await _tick()
	return ok.call()

# 지금 GunRun 이 가리키는 방을 연다. 적을 걷어 내려면 bare 를 준다.
func _boot(bare: bool = false) -> void:
	if is_instance_valid(_stage):
		_stage.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	GameState.bot_headless = true
	_stage = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
	_stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_stage)
	await get_tree().physics_frame
	if bare:
		_stage.rush._lines.clear()
		for e in get_tree().get_nodes_in_group("enemy"):
			e.free()
		await get_tree().physics_frame

# ─── 봇의 한 판 ───

func _take_over() -> void:
	_bot = BotDriver.new()
	_bot.luck = _dice + _frame
	(load("res://tools/BotHand.gd") as GDScript).new(_mode, _dice * 31 + GunRun.at + 97 * int(GunRun.tally["falls"])).call("take", _bot)
	_stage.add_child(_bot)
	_bot.setup(_stage)

func _play() -> void:
	GunRun.start(maxi(0, int(OS.get_environment("GUN_ROOM")) - 1))
	await _boot()
	_take_over()
	_was = GunRun.tally.duplicate()
	var from: float = _t
	while _t < LIMIT:
		_watch()
		var want: String = GunRun.want
		GunRun.want = ""
		if want != "":
			_note("방 %d %s" % [GunRun.at + 1, want])
		if want == "again":
			await _boot()
			_take_over()
			continue
		if want != "":
			_close_row(_t - from)
			from = _t
			if want == "end" or OS.get_environment("GUN_ROOM") != "":
				break
			await _boot()
			_take_over()
			continue
		if _t - from > 240.0:
			_expect("방을 끝까지 갔다", false, "방 %d, x %d" % [GunRun.at + 1, int(_p().global_position.x)])
			break
		await _tick()
	_bot.stop()
	for r: String in _rooms:
		print(r)
	print("[GUN] 방마다 주운 총의 사격 %s, 맞은 이유 %s" % [str(_shots), str(_why)])
	print("[GUN] DONE %d" % _bad)
	get_tree().quit()

func _close_row(secs: float) -> void:
	var t: Dictionary = GunRun.tally
	var d := func(k: String) -> int: return int(t[k]) - int(_was[k])
	_rooms.append("[GUN] 방%d %.0f초, 쓰러짐 %d, 맞음 %d, 잡은 적: 원래 총 %d, 기관총 %d, 저격총 %d, 유탄 %d" % [_rooms.size() + 1 + maxi(0, int(OS.get_environment("GUN_ROOM")) - 1),
		secs, d.call("falls"), d.call("hurt"), d.call("own"), d.call(Arms.MG), d.call(Arms.RIFLE), d.call(Arms.TUBE)])
	_was = t.duplicate()

# 총을 주운 때와 버린 때를 적는다.
func _watch() -> void:
	var p := _p()
	var held := p.arm as HeldArm if p != null and is_instance_valid(p.arm) else null
	var now: String = held.kind if held != null else ""
	if int(GunRun.tally["hurt"]) != _hurt:
		_hurt = int(GunRun.tally["hurt"])
		_why[GameState.hurt_by] = int(_why.get(GameState.hurt_by, 0)) + 1
		if OS.get_environment("GUN_TALK") == "1":
			_note("맞음 %s, 체력 %d" % [GameState.hurt_by, GameState.player_hp])
	if now != _arm_was:
		_note("주움 %s" % now if now != "" else "버림 %s" % _arm_was)
		if held != null:
			held.fired.connect(func() -> void: _shots[now] = int(_shots.get(now, 0)) + 1)
		_arm_was = now

# ─── 규칙 ───

func _put(kind: String, at: Vector2, traits: Dictionary = {}) -> Enemy:
	var e := _stage.waves._spawn_enemy(int(StageWaves.KIND_IDS[kind]), at, -1, -1, false, false, traits) as Enemy
	e.harmless = false
	return e

func _rules() -> void:
	GunRun.start(0)
	await _boot(true)
	var p := _p()
	await _frames(40)
	# 떨어뜨리고 줍기
	var bot := _put("patrol", p.global_position + Vector2(300.0, 0.0), {"ace": true, "arms": "mg", "post": true, "deaf": true})
	await _frames(5)
	bot.take_damage(99)
	await _frames(4)
	var guns: Array = _stage.get_children().filter(func(n: Node) -> bool: return n is FallenArm)
	_expect("기관총을 든 로봇이 쓰러지면 총이 하나 떨어진다", guns.size() == 1)
	await _frames(70)
	_expect("떨어진 총은 바닥에 눕는다", guns[0]._rest and absf(guns[0].global_position.y - 600.0) < 14.0, "%.1f" % guns[0].global_position.y)
	_expect("멀리서는 줍지 않는다", p.arm == null)
	p.global_position.x = guns[0].global_position.x - 20.0
	await _frames(3)
	_expect("위로 지나가면 줍는다", p.arm != null and (p.arm as HeldArm).kind == "mg" and (p.arm as HeldArm).left == Arms.full("mg"))
	# 기관총
	var held := p.arm as HeldArm
	await _frames(30)
	Input.action_press("attack")
	await _frames(40)
	var used: int = Arms.full("mg") - held.left
	_expect("적이 없으면 누르고 있어도 처음 몇 발만 나간다", used >= 2 and used <= 4, str(used))
	var mob: Array = []
	for i in 5:
		mob.append(_put("patrol", p.global_position + Vector2(260.0 + 50.0 * float(i), 0.0), {"swarm": true, "deaf": true, "post": true}))
	await _frames(70)
	_expect("떼 다섯이 1.2초 안에 쓰러진다", mob.all(func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).dead), str(Arms.full("mg") - held.left))
	Input.action_release("attack")
	var robot := _put("patrol", p.global_position + Vector2(300.0, 0.0), {"elite": true, "deaf": true, "post": true})
	held.left = 5
	Input.action_press("attack")
	await _until(func() -> bool: return not is_instance_valid(held) or held.left <= 0, 300)
	Input.action_release("attack")
	await _frames(40)
	_expect("탄을 다 쓰면 원래 총으로 돌아온다", p.arm == null)
	if is_instance_valid(robot):
		robot.queue_free()
	await _frames(2)
	p.attack_cd = 0.0
	var before: int = p.shots_fired
	Input.action_press("attack")
	await _frames(3)
	Input.action_release("attack")
	_expect("원래 총이 나간다", p.shots_fired == before + 1)
	# 저격총
	HeldArm.give(p, "rifle", 6)
	held = p.arm as HeldArm
	p.facing = 1
	await _frames(30)
	var row: Array = [_put("shield", p.global_position + Vector2(240.0, 0.0), {"face": -1, "deaf": true, "post": true}), _put("patrol", p.global_position + Vector2(310.0, 0.0), {"deaf": true, "post": true}),
		_put("patrol", p.global_position + Vector2(380.0, 0.0), {"ace": true, "deaf": true, "post": true})]
	await _frames(6)
	_expect("줄 위에 적이 있는 것을 안다", held._sees())
	var full: Array = row.map(func(e: Enemy) -> int: return e.hp)
	Input.action_press("attack")
	await _frames(3)
	Input.action_release("attack")
	var stands := func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).dead
	_expect("방패병과 뒤의 경비가 한 발에 쓰러지고, 셋째는 덜 다친다", held.left == 5 and not stands.call(row[0]) and not stands.call(row[1]) and stands.call(row[2]) and row[2].hp == full[2] - 2, "%d" % row.filter(stands).size())
	for e: Variant in row:
		if is_instance_valid(e):
			(e as Node).queue_free()
	# 한 줄로 선 다섯. 셋까지 맞고 피해는 5, 3, 2 로 준다
	row = []
	for i in 5:
		row.append(_put("patrol", p.global_position + Vector2(200.0 + 55.0 * float(i), 0.0), {"face": -1, "deaf": true, "post": true, "ace": false}))
	await _frames(60)
	row.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.x < b.global_position.x)      # 서로 밀려 차례가 바뀌기도 한다
	var life: int = row[0].hp
	Input.action_press("attack")
	await _frames(3)
	Input.action_release("attack")
	var lost: Array = row.map(func(e: Variant) -> int: return life - ((e as Enemy).hp if stands.call(e) else 0))
	_expect("한 줄로 선 적은 셋까지 맞고 뒤로 갈수록 덜 다친다", lost == [life, mini(life, 3), mini(life, 2), 0, 0], str(lost))
	for e: Variant in row:
		if is_instance_valid(e):
			(e as Node).queue_free()
	# 단단한 적에서 멈춘다
	row = [_put("patrol", p.global_position + Vector2(240.0, 0.0), {"face": -1, "elite": true, "deaf": true, "post": true}), _put("patrol", p.global_position + Vector2(320.0, 0.0), {"face": -1, "deaf": true, "post": true, "ace": false})]
	await _frames(60)
	full = row.map(func(e: Enemy) -> int: return e.hp)
	_expect("조준선은 탄이 멈추는 적까지만 뻗는다", absf(held._stop_at(held._struck(held._from(), held._line_end(held._from())), held._line_end(held._from())).x - row[0].global_position.x) < 2.0)
	Input.action_press("attack")
	await _frames(3)
	Input.action_release("attack")
	_expect("한 발에 쓰러지지 않는 적에서 탄이 멈춘다", stands.call(row[0]) and row[0].hp == full[0] - 5 and stands.call(row[1]) and row[1].hp == full[1], "%d %d" % [row[0].hp, row[1].hp])
	for e: Variant in row:
		if is_instance_valid(e):
			(e as Node).queue_free()
	held.left = 5
	await _frames(50)
	Input.action_press("attack")
	await _frames(120)
	Input.action_release("attack")
	_expect("적이 없으면 누르고 있어도 더 나가지 않는다", held.left == 5 or held.left == 4, str(held.left))
	# 다른 총은 주울 수 없고 같은 총은 탄이 는다
	var had: int = held.left
	FallenArm.drop(_stage, "mg", p.global_position, 1.0)
	await _frames(70)
	_expect("다른 총을 들고 있으면 저절로 줍지 않는다", (p.arm as HeldArm).kind == "rifle")
	var at_y: float = p.global_position.y
	Input.action_press("move_down")
	await _frames(2)
	Input.action_release("move_down")
	await _frames(40)
	_expect("아래쪽 글쇠를 누르면 바꿔 든다", (p.arm as HeldArm).kind == "mg" and (p.arm as HeldArm).left == Arms.full("mg"))
	_expect("들고 있던 총은 탄이 남은 채로 바닥에 있다", _stage.get_children().any(func(n: Node) -> bool: return n is FallenArm and n.kind == "rifle" and n.rounds == had))
	_expect("발판 밑으로 내려가지 않았다", absf(p.global_position.y - at_y) < 4.0)
	await _frames(40)          # 내려놓은 총이 바닥에 눕고 안내가 뜬 다음에야 듣는다
	Input.action_press("move_down")
	await _frames(2)
	Input.action_release("move_down")
	await _frames(40)
	_expect("다시 누르면 도로 바꾼다", (p.arm as HeldArm).kind == "rifle" and (p.arm as HeldArm).left == had, str((p.arm as HeldArm).left))
	for n in _stage.get_children():
		if n is FallenArm:
			n.free()
	FallenArm.drop(_stage, "rifle", p.global_position, 1.0)
	await _frames(70)
	_expect("같은 총을 주우면 탄이 는다", (p.arm as HeldArm).left == mini(had + 6, 12), str((p.arm as HeldArm).left))
	for n in _stage.get_children():
		if n is FallenArm:
			n.queue_free()
	(p.arm as HeldArm).let_go()
	await _frames(30)
	_expect("내려놓으면 빈손이 아니라 원래 총이다", p.arm == null)
	# 유탄 발사기
	HeldArm.give(p, "tube", Arms.full("tube"))
	held = p.arm as HeldArm
	p.global_position.x = 2330.0           # 앞에 발판이 없는 자리
	p.facing = 1
	await _frames(30)
	var spot: Vector2 = held._landing()[0]
	_expect("터질 자리가 화면 안의 앞쪽이다", spot.x - p.global_position.x > 250.0 and spot.x - p.global_position.x < 560.0, str(spot - p.global_position))
	var wall := _put("shield", Vector2(spot.x - 30.0, 600.0), {"face": -1, "deaf": true, "post": true})
	await _frames(4)
	Input.action_press("attack")
	await _frames(3)
	Input.action_release("attack")
	await _frames(75)
	_expect("유탄이 방패병을 쓰러뜨린다", not is_instance_valid(wall) or wall.dead)
	_expect("한 발만 썼다", held.left == Arms.full("tube") - 1, str(held.left))
	print("[GUN] DONE %d" % _bad)
	get_tree().quit()

# ─── 카드 ───

func _card_up() -> bool:
	return Trial.live != null and Trial.live._card != null

func _chosen() -> String:
	var b := get_viewport().gui_get_focus_owner() as Button
	return "" if b == null else b.text if b.text != "" else str(b.get("said"))

func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)

func _leave() -> bool:
	var was: int = GunStage.live.get_instance_id()
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	_p().invuln = 99.0
	_p().global_position = Vector2(GunStage.live.host._map_data["goal_pos"].x - 30.0, 590.0)
	Input.action_press("move_right")
	var ok: bool = await _until(func() -> bool: return _card_up() or (GunStage.live != null and GunStage.live.get_instance_id() != was), 900)
	Input.action_release("move_right")
	return ok

func _cards() -> void:
	GameState.persist_blocked = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	_expect("첫 화면에서 시험 방의 안내가 뜬다", await _until(_card_up, 900))
	await _frames(30)
	_expect("안내가 떠 있는 동안 방이 멈춰 있다", get_tree().paused)
	_expect("저장을 막아 두었다", GameState.persist_blocked)
	await _shoot("1_start")
	await _key(KEY_ENTER)
	_expect("누르면 안내가 닫히고 방이 움직인다", await _until(func() -> bool: return not _card_up() and not get_tree().paused, 60))
	await _frames(90)
	await _shoot("2_room1")
	var was: int = GunStage.live.get_instance_id()
	HeldArm.give(_p(), "mg", 60)
	await _frames(20)
	GameState.player_hp = 1
	_p().invuln = 0.0
	_p().take_hit(1)
	_expect("쓰러지면 같은 방에서 다시 선다", await _until(func() -> bool: return GunStage.live != null and GunStage.live.get_instance_id() != was, 400) and GunRun.at == 0)
	await _frames(30)
	_expect("다시 선 방이 움직이고 원래 총을 들었다", Engine.time_scale == 1.0 and not get_tree().paused and GameState.player_hp == GameState.effective_max_hp() and _p().arm == null)
	for room in [1, 2, 3]:
		_expect("출구에 도착하면 %d번째 방이 열린다" % (room + 1), await _leave() and GunRun.at == room and not _card_up())
		await _frames(40)
		await _shoot("3_room%d" % (room + 1))
	_expect("마지막 출구에서 끝 화면이 뜬다", await _leave() and _card_up())
	await _frames(30)
	await _shoot("4_end")
	await _key(KEY_ENTER)
	_expect("다시 하기를 누르면 처음부터 시작한다", await _until(func() -> bool: return _card_up() and GunRun.at == 0 and int(GunRun.tally["falls"]) == 0, 900))
	print("[GUN] DONE %d" % _bad)
	get_tree().quit()

# ─── 세워 놓고 찍기 ───
# 총 셋을 든 요원과 총을 든 적, 떨어진 총을 한 방에 세운다.
func _pose() -> void:
	GunRun.start(0)
	await _boot(true)
	GunStage.live.host.subtitles.hush()
	GunRun.told = {"room0": true}
	GameState.learn("arms")
	GameState.learn("arms_rifle")
	var p := _p()
	p.global_position.x = 420.0
	var which: String = OS.get_environment("GUN_SCENE")
	await _frames(20)
	# 저격총은 한 발에 셋까지 맞으므로 경비 넷을 한 줄로 세운다. 적은 쏘는 순간에만 맞는 몸이 된다. 그 전부터 맞는 몸이면 먼저 쏘며 다가온다.
	var foes: Array = []
	if which == "rifle":
		for i in 4:
			foes.append(_put("patrol", Vector2(660.0 + 90.0 * float(i), 600.0), {"ace": false, "deaf": true, "post": true, "face": -1}))
	else:
		foes.append(_put("patrol", Vector2(760.0, 600.0), {"ace": true, "arms": "mg", "deaf": true, "post": true, "face": -1}))
		foes.append(_put("grenadier", Vector2(900.0, 600.0), {"arms": "tube", "deaf": true, "post": true, "face": -1}))
		foes.append(_put("sniper", Vector2(1020.0, 600.0), {"arms": "rifle", "deaf": true, "post": true, "face": -1}))
	for e: Node in foes:
		e.set("harmless", true)
	if which == "swap":
		HeldArm.give(p, "mg", 42)
		FallenArm.drop(_stage, "rifle", p.global_position + Vector2(-20.0, 0.0), 1.0)
	elif which != "":
		HeldArm.give(p, which, Arms.full(which))
	else:
		for i in 3:
			FallenArm.drop(_stage, ["mg", "rifle", "tube"][i], Vector2(560.0 + 70.0 * float(i), 600.0), 1.0)
	await _frames(90)
	await _shoot("still")
	for e: Node in foes:
		e.set("harmless", false)
	Input.action_press("attack")
	await _frames(2)
	Input.action_release("attack")
	for i in 6:
		await _shoot("fire%d" % i)
		await _tick()
	for i in 6:                      # 맞은 적이 쓰러지고 유탄이 터지는 동안
		await _frames(5)
		await _shoot("hit%d" % i)
	Input.action_press("move_right")
	for i in 5:
		await _frames(5)
		await _shoot("run%d" % i)
	Input.action_release("move_right")
	print("[GUN] DONE 0")
	get_tree().quit()
