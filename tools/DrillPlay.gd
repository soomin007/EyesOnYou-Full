extends Node

# 지나온 방들이 보스를 부수는 시험판을 사람처럼 해 보는 하니스(tools/drill_play.py 가 부른다).
#
# 환경 변수
#   DRILL_MODE   rules    규칙을 하나씩 떼어 본다
#                knowing  방마다 있는 장치의 쓰임을 아는 사람
#                careless 고리를 보고 비키며 쏘기만 하는 사람. 장치는 쓰지 않는다
#                scene    방마다의 가장 큰 장면을 정해진 손놀림으로 만든다. 그림을 찍을 때 쓴다
#                struck   지하철의 긴 열차에 요원이 치이기만 한다. 선로의 왼쪽에서, 오른쪽에서, 대피 칸에서 나오다가 짐차의 옆구리에
#                cards    첫 화면(Main)에서 시작 카드와 끝 카드를 지나가 본다. EOY_TRY=boss 와 함께 준다
#   DRILL_ROOM   이 방부터 한다(0부터). DRILL_ONLY 가 1 이면 그 방만 한다
#   DRILL_SEED   봇이 망설이는 정도를 바꾸는 씨앗
#   DRILL_OUT    그림을 둘 폴더. 비우면 그림 없이 돈다
#   DRILL_FILM   처음,끝,간격(프레임). 그 사이를 일정한 간격으로 찍는다. "hit-30,hit+90,6" 처럼 쓰면 장치에 걸린 순간부터,
#                "train+20,train+140,2" 처럼 쓰면 열차가 들어온 순간부터 센다
#   SHOT_TOUCH   1 이면 폰에서 보이는 대로

const LIMIT: float = 300.0

var _t: float = 0.0
var _frame: int = 0
var _out: String = OS.get_environment("DRILL_OUT")
var _film: PackedStringArray = OS.get_environment("DRILL_FILM").split(",", false)
var _talk: bool = OS.get_environment("DRILL_TALK") == "1"
var _stage: Stage = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _bad: int = 0
var _hits: int = 0
var _hp_was: int = 0
var _act_was: int = -1
var _hp_boss: int = 0
var _struck_at: int = -1             # 장치에 걸린 프레임
var _train_at: int = -1              # 열차가 들어온 프레임
var _heard: Dictionary = {}
var _delay: float = 0.0              # 봇이 고리를 보고 움직이기까지의 시간
var _seen_t: float = 0.0
var _way: int = 0
var _cool: float = 0.0
var _combo: int = 0
var _posted: bool = false            # 하역장의 봇이 문을 지나 자리를 잡았는가
var _rooms: Array = []               # 방마다 [걸린 시간, 맞은 수, 쓰러진 수, 장치로 끝냈는가]

func _ready() -> void:
	GameState.persist_blocked = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null
	if OS.get_environment("SHOT_TOUCH") == "1":
		OrientationGuard.set("_touch_cached", 1)
	_rng.seed = 7000 + int(OS.get_environment("DRILL_SEED"))
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	match OS.get_environment("DRILL_MODE"):
		"rules":
			_rules.call_deferred()
		"cards":
			_cards.call_deferred()
		"scene":
			_scene.call_deferred()
		"struck":
			_struck.call_deferred()
		_:
			_play.call_deferred(OS.get_environment("DRILL_MODE") == "knowing")

func _p() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func _d() -> DrillStage:
	return _stage.hall as DrillStage if is_instance_valid(_stage) else null

func _boss() -> DrillBoss:
	var d: DrillStage = _d()
	return d.boss if d != null and is_instance_valid(d.boss) else null

func _note(what: String) -> void:
	var p := _p()
	print("[DRILL] %6.2f x=%4d y=%4d %s" % [_t, int(p.global_position.x) if p != null else -1, int(p.global_position.y) if p != null else -1, what])

func _expect(what: String, ok: bool, extra: String = "") -> void:
	_bad += 0 if ok else 1
	print("[DRILL] %s %s %s" % ["PASS" if ok else "FAIL", what, extra])

func _shoot(tag: String) -> void:
	if _out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, tag])

# 방을 연다. room 이 0 이상이면 그 방부터 새로 시작하고, 아니면 DrillRun 이 열어 둔 방을 세운다.
func _boot(room: int = -1) -> void:
	_free_hands()
	if is_instance_valid(_stage):
		_stage.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	Engine.time_scale = 1.0
	if room >= 0:
		DrillRun.start(room)
	GameState.bot_headless = true
	seed(20261225)
	_stage = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
	_stage.process_mode = Node.PROCESS_MODE_PAUSABLE       # 이 도구는 세계가 멈춰도 돈다. 물려받게 두면 멈춘 세계가 계속 움직인다
	add_child(_stage)
	await get_tree().physics_frame
	_act_was = -1
	_hp_was = GameState.player_hp
	_hp_boss = _boss().hp
	_way = 0
	_cool = 0.0

# 그림을 찍을 프레임인가.
func _due() -> bool:
	if _film.size() != 3 or _out == "":
		return false
	var a: int = _mark(_film[0])
	var b: int = _mark(_film[1])
	return a >= 0 and _frame >= a and _frame <= b and (_frame - a) % maxi(int(_film[2]), 1) == 0

func _mark(s: String) -> int:
	if s.begins_with("train"):
		return _train_at + int(s.substr(5)) if _train_at >= 0 else -1
	if not s.begins_with("hit"):
		return int(s)
	return _struck_at + int(s.substr(3)) if _struck_at >= 0 else -1

# 한 물리 프레임 나아가며 달라진 것을 적는다.
func _tick() -> void:
	await get_tree().physics_frame
	_t += 1.0 / 60.0
	_frame += 1
	var b: DrillBoss = _boss()
	if b == null:
		return
	var sub := _d() as DrillSubway
	if sub != null and sub.train._state != TrainHazard.S.PASS:
		_train_at = -1
	elif sub != null and _train_at < 0:
		_train_at = _frame
	if GameState.player_hp < _hp_was:
		_hits += 1
		_note("맞음(남은 체력 %d)" % GameState.player_hp)
	_hp_was = GameState.player_hp
	if b.act != _act_was:
		if b.act == DrillBoss.Act.HELD:
			_struck_at = _frame
			_note("장치에 걸림 (%d,%d) 보스 체력 %d, 갑옷 %d" % [int(b.global_position.x), int(b.global_position.y), b.hp, 4 - b.broken()])
		elif _talk:
			_note("보스: %s (%d,%d) 체력 %d" % [DrillBoss.Act.keys()[b.act], int(b.global_position.x), int(b.global_position.y), b.hp])
		_act_was = b.act
	if _talk and is_instance_valid(_stage.subtitles._talk):
		for c in _stage.subtitles._talk.get_children():
			if c is TalkLine and not _heard.has(c.get_instance_id()):
				_heard[c.get_instance_id()] = true
				_note("VEIL: %s" % str(c.get("_raw")))
	if _due():
		await _shoot("f%05d" % _frame)

func _wait(secs: float) -> void:
	for i in int(round(secs * 60.0)):
		await _tick()

func _until(ok: Callable, most: float) -> bool:
	for i in int(round(most * 60.0)):
		if ok.call():
			return true
		await _tick()
	return ok.call()

# ─── 손 ───

func _press(action: String, down: bool) -> void:
	if down and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not down and Input.is_action_pressed(action):
		Input.action_release(action)

func _walk(way: int) -> void:
	_press("move_left", way < 0)
	_press("move_right", way > 0)

func _free_hands() -> void:
	_held.clear()
	for a: String in ["move_left", "move_right", "move_down", "jump", "attack", "dash"]:
		_press(a, false)

func _put(at: Vector2) -> void:
	var p := _p()
	p.global_position = at
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()

# 눌렀다 떼는 단추. 세 프레임 누르고 있다가 뗀다. 같은 프레임에 떼고 다시 누르면 게임이 새로 누른 것으로 치지 않는다.
var _held: Dictionary = {}

func _poke(action: String) -> void:
	if not _held.has(action) and not Input.is_action_pressed(action):
		_press(action, true)
		_held[action] = 3

func _ease_hands() -> void:
	for a: String in _held.keys():
		_held[a] = int(_held[a]) - 1
		if int(_held[a]) == 0:
			_press(a, false)
		elif int(_held[a]) < 0:
			_held.erase(a)

func _tap(action: String) -> void:
	_press(action, true)
	await _tick()
	await _tick()
	_press(action, false)
	await _tick()

# ─── 한 판 ───

func _play(knows: bool) -> void:
	var first: int = int(OS.get_environment("DRILL_ROOM"))
	var only: bool = OS.get_environment("DRILL_ONLY") == "1"
	await _boot(first)
	var room: int = DrillRun.at
	var since: float = 0.0
	var hits: int = 0
	var falls: int = 0
	_note("%d번째 방에 들어섬" % (room + 1))
	var won: bool = false
	while _t < LIMIT:
		var want: String = DrillRun.want
		DrillRun.want = ""
		if want == "again":
			falls += 1
			_note("쓰러짐. 이 방을 다시 연다(보스 체력 %d)" % DrillRun.hp)
			await _boot()
			continue
		if want != "":
			_rooms.append([_t - since, _hits - hits, falls, _struck_at >= 0])
			_note("%d번째 방 끝. %.1f초, 맞은 횟수 %d, 쓰러진 횟수 %d, 보스 체력 %d%s" % [room + 1, _t - since, _hits - hits, falls, DrillRun.hp, ", 장치" if _struck_at >= 0 else ", 총으로만"])
			since = _t
			hits = _hits
			falls = 0
			_struck_at = -1
			if want == "end" or only:
				won = true
				break
			await _boot()
			room = DrillRun.at
			_note("%d번째 방에 들어섬" % (room + 1))
			continue
		_think(knows)
		_ease_hands()
		await _tick()
	_free_hands()
	print("[DRILL] 끝. %s, %.1f초, 맞은 횟수 %d, 쓰러진 횟수 %d" % ["이김" if won else "못 이김", _t, _hits, DrillRun.falls])
	print("[DRILL] DONE")
	get_tree().quit(0)

func _think(knows: bool) -> void:
	var d: DrillStage = _d()
	var p := _p()
	var b: DrillBoss = _boss()
	if d == null or p == null or b == null or d.falling or _stage.goal_reached:
		_free_hands()
		return
	_cool = maxf(0.0, _cool - 1.0 / 60.0)
	if b.act == DrillBoss.Act.LAST:
		_run_off(p, b, d)
		return
	if d.done:
		_leave(p, d)
		return
	if d is DrillSubway:
		_subway(p, b, d as DrillSubway, knows)
	elif d is DrillDock:
		_dock(p, b, d as DrillDock, knows)
	elif d is DrillGrid:
		_grid(p, b, d as DrillGrid, knows)
	elif d is DrillHangar:
		_hangar(p, b, d as DrillHangar, knows)

# 방의 일이 끝났다. 출구로 걸어간다.
func _leave(p: Player, _s: DrillStage) -> void:
	_press("move_down", false)
	_press("attack", false)
	var door: float = _stage._goal_pos.x
	_walk(1 if door > p.global_position.x + 6.0 else (-1 if door < p.global_position.x - 6.0 else 0))
	if p.is_on_wall() and p.is_on_floor():
		_poke("jump")

# 고리를 보고 비킨다. 비키는 중이면 참을 준다. 사람은 고리가 뜨고 나서 _delay 초 뒤에 움직이기 시작한다.
func _dodge(p: Player, b: DrillBoss) -> bool:
	if b.act != DrillBoss.Act.TRACK and b.act != DrillBoss.Act.LOCK:
		_seen_t = 0.0
		_way = 0
		return false
	if b.fury and b._combo != _combo:           # 잇달아 내려친다. 고리마다 어디로 비킬지 다시 고른다
		_combo = b._combo
		_way = 0
		_seen_t = 0.1
	if _seen_t == 0.0:
		_delay = _rng.randf_range(0.12, 0.34)
	_seen_t += 1.0 / 60.0
	if _seen_t < _delay:
		return _way != 0
	if _way == 0:
		_way = -1 if b.global_position.x > p.global_position.x else 1       # 보스의 반대쪽으로
		var room: float = 330.0 if b.fury else 190.0
		if (_way < 0 and p.global_position.x < _d().span.x + room) or (_way > 0 and p.global_position.x > _d().span.y - room + 40.0):
			_way = -_way
	_walk(_way)
	if b.act == DrillBoss.Act.LOCK and absf(p.global_position.x - b.spot.x) < DrillBoss.RING + 6.0 and b.act_t < 0.24 and _cool <= 0.0:
		_cool = 0.8
		_poke("dash")
	return true

# 보스를 바라보고 쏜다. 떠 있으면 뛰면서 쏜다.
func _fire(p: Player, b: DrillBoss) -> void:
	var gap: Vector2 = b.global_position - p.global_position
	var way: int = 1 if gap.x > 0.0 else -1
	if absf(gap.x) < 70.0:
		_walk(-way)
		_press("attack", false)
		return
	if p.facing != way:
		_walk(way)
	else:
		_walk(0)
	var lift: float = -(gap.y + 31.0)          # 총구보다 얼마나 높이 있는가
	if lift > 30.0 and lift < 130.0 and p.is_on_floor():
		_poke("jump")
	_press("attack", p.facing == way)

func _subway(p: Player, b: DrillBoss, d: DrillSubway, knows: bool) -> void:
	var t: DrillTrain = d.train
	var coming: bool = t._state == TrainHazard.S.TELEGRAPH
	var eta: float = t._t + 0.5
	var x: float = p.global_position.x
	if knows and (coming or t._state == TrainHazard.S.PASS):
		_press("attack", false)
		if absf(x - 4050.0) > 34.0:
			_walk(1 if x < 4050.0 else -1)
			_press("move_down", false)
			if coming and absf(x - 4050.0) > 240.0 * (eta - 0.3) and _cool <= 0.0:
				_cool = 0.8
				_poke("dash")
		else:
			_walk(0)
			_press("move_down", eta < 2.3 or t._state == TrainHazard.S.PASS)
		return
	_press("move_down", false)
	if not knows and (coming or t._state == TrainHazard.S.PASS) and (eta < 1.5 or t._state == TrainHazard.S.PASS):
		_climb(p, b)                       # 장치를 모르는 사람은 승강장 위로 올라가 열차를 보낸다
		return
	if _dodge(p, b):
		_press("attack", b.act == DrillBoss.Act.LOCK and signf(b.global_position.x - x) == float(p.facing))
		return
	_fire(p, b)

# 벨트를 거슬러 달려 문을 지나고, 돌아서서 보스가 문 밑에 오면 스위치를 쏜다.
func _dock(p: Player, b: DrillBoss, d: DrillDock, knows: bool) -> void:
	var x: float = p.global_position.x
	if _dodge(p, b):
		_press("attack", not knows and signf(b.global_position.x - x) == float(p.facing))
		return
	if not knows:
		_fire(p, b)
		return
	_press("attack", false)
	var side: float = signf(x - DrillDock.GATE)
	var same: bool = side == signf(b.global_position.x - DrillDock.GATE)
	var under: bool = d.gate.up() and absf(b.global_position.x - DrillDock.GATE) < DrillDock.CLEAR - 14.0      # 바로 밑에 박혀 있으면 어느 쪽에서든 쏜다
	_posted = (not same and absf(x - DrillDock.GATE) > 140.0) or ((_posted or under) and (under or not same) and absf(x - DrillDock.GATE) > 100.0)
	if not _posted:
		var go: int = 1 if b.global_position.x < DrillDock.GATE else -1       # 보스가 있는 쪽의 반대편으로 문을 지난다
		_walk(go)
		if x > 1800.0 and x < 2500.0 and p.is_on_floor() and _cool <= 0.0:
			_cool = 0.8
			_poke("dash")
		return
	_walk(int(-side) if p.facing == int(side) else 0)
	var soon: float = b.global_position.x + b.velocity.x * 0.22 - DrillDock.GATE
	_press("attack", b.act == DrillBoss.Act.HELD or (d.gate.up() and absf(soon) < DrillDock.CLEAR - 24.0 and p.facing == int(-side)))

# 성한 전극 사이에 서서 쏘아 보스를 부르고, 고리가 잠기면 비킨다.
func _grid(p: Player, b: DrillBoss, d: DrillGrid, knows: bool) -> void:
	var x: float = p.global_position.x
	if _dodge(p, b):
		_press("attack", false)
		return
	if not knows:
		_fire(p, b)
		return
	var goal: float = x
	var far: float = 9999.0
	for q in d.poles:
		if not q.spent and absf(q.position.x - x) < far:
			far = absf(q.position.x - x)
			goal = q.position.x
	if b.act in [DrillBoss.Act.HELD, DrillBoss.Act.STUCK] or far < 40.0:
		var way: int = 1 if b.global_position.x > x else -1
		_walk(way if p.facing != way else 0)
		_press("attack", p.facing == way)
		return
	_press("attack", false)
	_walk(1 if goal > x else -1)

# 성한 장치 위에 서서 기다리다가 고리가 뜨면 달아난다. 보스가 붙들리거나 박히면 쏜다.
func _hangar(p: Player, b: DrillBoss, d: DrillHangar, knows: bool) -> void:
	var x: float = p.global_position.x
	if _dodge(p, b):
		_press("attack", false)
		return
	if not knows or b.act in [DrillBoss.Act.HELD, DrillBoss.Act.STUCK]:
		_fire(p, b)
		return
	var goal: float = INF
	for v in d.vents:
		if not v.spent and absf(v.position.x - x) < absf(goal - x):
			goal = v.position.x
	if not d.poles.spent and absf(d.poles.position.x - x) < absf(goal - x):
		goal = d.poles.position.x
	if goal == INF:
		_fire(p, b)
		return
	_press("attack", false)
	_walk(0 if absf(goal - x) < 24.0 else (1 if goal > x else -1))

# 터지려는 보스에게서 달아난다. 벽에 몰리면 뛰어넘어 반대쪽으로 간다.
func _run_off(p: Player, b: DrillBoss, d: DrillStage) -> void:
	_press("attack", false)
	var x: float = p.global_position.x
	if _way == 0 or b.act_t > DrillBoss.LAST_T - 0.05:
		_way = 1 if x > b.global_position.x else -1
	if (_way > 0 and x > d.span.y - 120.0) or (_way < 0 and x < d.span.x + 120.0):
		_way = -_way
		_poke("jump")
	_walk(_way)
	if _cool <= 0.0:
		_cool = 0.8
		_poke("dash")

func _climb(p: Player, b: DrillBoss) -> void:
	_press("attack", false)
	if p.global_position.y < 300.0:
		if not _dodge(p, b):
			_walk(0)
		return
	var x: float = p.global_position.x
	_walk(1 if x < 3640.0 else (-1 if x > 4000.0 else 0))
	if x > 3560.0 and x < 4080.0:
		if p.is_on_floor() or (p.velocity.y > -40.0 and p.jumps_used < 2):
			_poke("jump")

# ─── 규칙을 하나씩 ───

func _rules() -> void:
	# 시험판이 방의 자료를 고치다가 배치의 지문까지 바꾸면 그 방만 예전 그림으로 나온다(격납고가 그랬다)
	for r: Dictionary in DrillRooms.ROOMS:
		var rid: String = str(r["route"])
		var id: String = "%s_%d" % [rid.trim_prefix("route_"), int(r["seg"])]
		var laid: Dictionary = DrillRooms.dress(rid, int(r["seg"]), _plain(rid, int(r["seg"])))
		var picture: String = RoomMark.look(rid, int(r["seg"]))      # 옛 지하철의 두 방은 그림의 이름이 방의 이름과 다르다
		_expect("%s 이 구운 그림으로 나온다" % id, RoomList.LAID.has(picture) and RoomMark.of(laid) == int(RoomList.LAID[picture]))
	var only: String = OS.get_environment("DRILL_ROOM") if OS.get_environment("DRILL_ONLY") == "1" else ""
	if only in ["", "0"]:
		await _rules_subway()
	if only in ["", "1"]:
		await _rules_dock()
	if only in ["", "2"]:
		await _rules_grid()
	if only in ["", "3"]:
		await _rules_hangar()
	print("[DRILL] DONE" if _bad == 0 else "[DRILL] FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)

# 시험판이 손대기 전의 방
func _plain(rid: String, seg: int) -> Dictionary:
	var was: Callable = MapData.dress
	MapData.dress = Callable()
	var out: Dictionary = MapData.room(rid, seg)
	MapData.dress = was
	return out

# 보스가 싸울 채비를 마칠 때까지 기다린 뒤 요원을 at 에 세운다. 다음 열차는 far 초 뒤에 부른다.
# 긴 열차에 치이는 것만 이어서 만든다. 보스는 기다리게 두고, 몸이 제자리로 돌아올 때까지 본다.
func _struck() -> void:
	for x: float in [3480.0, 4250.0, 4050.0]:
		var d: DrillSubway = await _open_subway(Vector2(x, 420.0), 0.0)
		var tucked: bool = absf(x - 4050.0) < 1.0
		_press("move_down", tucked)
		_boss().act = DrillBoss.Act.WAIT
		await _until(func() -> bool: return d.train._state == TrainHazard.S.PASS and (not tucked or d.train._train_x > x + 340.0), 6.0)
		_press("move_down", false)
		if tucked:
			_walk(1)                       # 앞머리가 지나간 뒤에 칸에서 걸어 나온다
		await _until(func() -> bool: return d.train.passes == 1 or GameState.player_hp < DrillRun.HEARTS, 6.0)
		_free_hands()
		await _until(func() -> bool: return d.train.passes == 1 and _p().flung == null, 6.0)
		_note("열차가 지나가고 %s" % ("몸이 제자리로 돌아옴" if _p().flung == null else "몸이 아직 돌아오지 못함"))
	_free_hands()
	print("[DRILL] DONE")
	get_tree().quit(0)

func _open_subway(at: Vector2, far: float) -> DrillSubway:
	await _boot(0)
	var d := _d() as DrillSubway
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.COME, 6.0)
	d.train.call_in(far)
	_put(at)
	await _tick()
	return d

func _rules_subway() -> void:
	# 고리
	var d: DrillSubway = await _open_subway(Vector2(3400.0, 420.0), 99.0)
	_hits = 0
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.STUCK, 4.0)
	_expect("서 있으면 내려치기에 맞는다", _hits == 1, "%.1f초" % _t)
	_expect("박힌 보스는 서서 쏘아도 맞는 높이에 있다", absf(_boss().global_position.y + 34.0 - (_p().global_position.y - 31.0)) < 68.0 and _boss().global_position.y + 34.0 >= 389.0, str(_boss().global_position))
	d = await _open_subway(Vector2(3700.0, 420.0), 99.0)
	_hits = 0
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.TRACK, 4.0)
	await _wait(0.2)
	_walk(1 if _boss().global_position.x < _p().global_position.x else -1)
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.STUCK, 3.0)
	_free_hands()
	_expect("고리를 보고 달리면 대시 없이도 비킨다", _hits == 0, "%d" % int(_p().global_position.x - _boss().spot.x))
	d = await _open_subway(Vector2(3700.0, 420.0), 99.0)
	_hits = 0
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.LOCK, 4.0)
	await _wait(0.1)
	_walk(1 if _boss().global_position.x < _p().global_position.x else -1)
	_poke("dash")
	for i in 40:
		_ease_hands()
		await _tick()
	_free_hands()
	_expect("고리가 잠긴 뒤 0.1초에 굴러도 비킨다", _hits == 0)
	# 대피 칸
	d = await _open_subway(Vector2(4050.0, 420.0), 99.0)
	_hits = 0
	_press("move_down", true)
	var at: float = _t
	var came: bool = await _until(func() -> bool: return _boss().act == DrillBoss.Act.PEEK, 4.0)
	_expect("숨으면 보스가 칸 앞의 선로로 내려와 들여다본다", came and _boss().global_position.y > 330.0 and absf(_boss().global_position.x - _p().global_position.x) < DrillSubway.PEEK.x + 20.0, "%.1f초 뒤, %s" % [_t - at, str(_boss().global_position.round())])
	at = _t
	await _until(func() -> bool: return _hits > 0, 4.0)
	_expect("오래 숨어 있으면 칸 속까지 찌른다", _hits == 1 and _t - at > 1.5 and _t - at < 2.4, "들여다본 지 %.1f초" % (_t - at))
	# 열차
	d = await _open_subway(Vector2(4050.0, 420.0), 0.0)
	_hits = 0
	var had: int = _boss().hp
	await _until(func() -> bool: return d.train._t < 1.0, 3.0)
	_press("move_down", true)
	await _until(func() -> bool: return d.train._state == TrainHazard.S.PASS, 3.0)
	_hits = 0
	var hit: bool = await _until(func() -> bool: return d.hits > 0, 4.0)
	_expect("들여다보는 보스를 열차가 들이받는다", hit and _boss().hp == had - DrillRun.CELL and _boss().broken() == 1, "체력 %d, 갑옷 %d" % [_boss().hp, 4 - _boss().broken()])
	await _until(func() -> bool: return d._goal.monitoring, 8.0)
	_expect("숨은 요원은 열차에 치이지 않는다", _hits == 0)
	_expect("보스가 끌려가고 출구가 열린다", d.done and d._goal.monitoring and _boss().act == DrillBoss.Act.GONE)
	_press("move_down", false)
	await _until(func() -> bool:
		_leave(_p(), d)
		_ease_hands()
		return DrillRun.want != "", 8.0)
	_expect("출구에 닿으면 방이 끝난다", DrillRun.want in ["next", "end"], DrillRun.want)
	# 쫓아다니는 보스는 열차를 피한다
	d = await _open_subway(Vector2(3700.0, 240.0), 0.6)
	_p().invuln = 99.0
	await _until(func() -> bool: return d.train.passes == 1, 9.0)
	_expect("요원이 승강장 위에 있으면 열차는 그냥 지나간다", d.hits == 0 and d.train.passes == 1 and not d.done)
	# 선로에 선 요원은 치인다
	d = await _open_subway(Vector2(3400.0, 420.0), 0.0)
	_boss().act = DrillBoss.Act.WAIT
	_hits = 0
	await _until(func() -> bool: return d.train.passes == 1, 6.0)
	_expect("선로에 서 있으면 열차에 한 번 치인다", _hits == 1, "%d" % _hits)
	# 총으로만
	d = await _open_subway(Vector2(3400.0, 420.0), 99.0)
	while not d.done and _boss().hp > 0:
		_boss().take_damage(2)
	_expect("총으로만도 갑옷이 떨어지고 보스가 달아난다", _boss().broken() == 1 and _boss().act == DrillBoss.Act.FLEE)
	_p().invuln = 99.0
	await _until(func() -> bool: return d._goal.monitoring, 4.0)
	_expect("그래도 출구가 열린다", d._goal.monitoring)
	# 쓰러지면
	d = await _open_subway(Vector2(3400.0, 420.0), 99.0)
	_boss().take_damage(40)
	GameState.player_hp = 1
	await _until(func() -> bool: return DrillRun.want == "again", 12.0)
	_expect("쓰러지면 이 방을 다시 연다", DrillRun.want == "again")
	await _boot()
	_expect("하트가 차고 보스의 체력은 이 방에 들어설 때로 돌아온다", GameState.player_hp == DrillRun.HEARTS and _boss().hp == DrillRun.TOUGH and DrillRun.at == 0, "%d, %d" % [GameState.player_hp, _boss().hp])

func _open_dock(at: Vector2) -> DrillDock:
	await _boot(1)
	var d := _d() as DrillDock
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.COME, 6.0)
	_p().invuln = 99.0
	_put(at)
	await _tick()
	return d

# 왼쪽을 보고 한 발 쏜다.
func _shoot_left() -> void:
	_walk(-1)
	await _tick()
	_walk(0)
	await _tap("attack")

func _rules_dock() -> void:
	var d: DrillDock = await _open_dock(Vector2(2200.0, 600.0))
	_boss().act = DrillBoss.Act.WAIT
	await _wait(1.0)
	_expect("벨트가 요원을 왼쪽으로 민다", _p().global_position.x < 2110.0, "%d" % int(_p().global_position.x - 2200.0))
	_put(Vector2(2860.0, 600.0))
	_walk(1)
	await _wait(1.0)
	_free_hands()
	_expect("문은 올라가 있고 그 밑으로 지나갈 수 있다", _p().global_position.x > DrillDock.GATE + 60.0, "%d" % int(_p().global_position.x))
	# 일찍 쏘면
	d = await _open_dock(Vector2(3110.0, 600.0))
	var had: int = _boss().hp
	var woke: bool = await _until(func() -> bool: return d.gate._keys[1].live, 5.0)
	_expect("보스가 문 앞에 다가오면 스위치가 살아난다", woke, "%d" % int(_boss().global_position.x - DrillDock.GATE))
	await _shoot_left()
	await _until(func() -> bool: return d.shuts + d.hits > 0, 1.0)
	_expect("일찍 쏘면 문이 보스 앞을 막는다", d.shuts == 1 and d.hits == 0 and _boss().hp == had and _boss().global_position.x < DrillDock.GATE)
	var since: float = _t
	await _until(func() -> bool: return d.gate.up(), 4.0)
	_expect("문은 2초 안팎에 다시 올라가고 보스는 그대로 건너편에 있다", d.gate.up() and _t - since < 2.2 and _boss().global_position.x < DrillDock.GATE, "%.1f초" % (_t - since))
	# 때맞춰 쏘면
	await _until(func() -> bool: return _boss().global_position.x > DrillDock.GATE - 60.0, 4.0)
	await _shoot_left()
	await _until(func() -> bool: return d.shuts > 1 or d.hits > 0, 1.0)
	_expect("보스가 문 밑에 왔을 때 쏘면 문이 보스를 찍는다", d.hits == 1 and _boss().hp == had - DrillRun.CELL and _boss().act == DrillBoss.Act.HELD, "체력 %d" % _boss().hp)
	had = _boss().hp
	await _wait(1.2)                      # 멈칫하는 동안에는 총의 재장전도 느려진다
	await _shoot_left()
	await _wait(0.5)
	_expect("깔린 보스에게는 총알이 두 배로 박힌다", _boss().hp == had - 2 * DrillBoss.OPEN_MUL, "%d" % (_boss().hp - had))
	await _until(func() -> bool: return _boss().act != DrillBoss.Act.HELD, 4.0)
	_expect("풀려난 보스는 달아난다", _boss().act == DrillBoss.Act.FLEE)
	await _until(func() -> bool: return d._goal.monitoring, 4.0)
	await _until(func() -> bool:
		_leave(_p(), d)
		_ease_hands()
		return DrillRun.want != "", 8.0)
	_expect("출구에 닿으면 방이 끝난다", DrillRun.want in ["next", "end"], DrillRun.want)
	# 아무것도 모르고 쏘기만 해도 두 번째에는 맞는다
	d = await _open_dock(Vector2(3110.0, 600.0))
	await _until(func() -> bool:
		if _boss().act in [DrillBoss.Act.COME, DrillBoss.Act.TRACK] and _p().facing > 0:
			_walk(-1)
		else:
			_walk(0)
		_press("attack", _p().facing < 0)
		return d.hits > 0 or d.falling, 12.0)
	_free_hands()
	_expect("쉬지 않고 쏘면 문이 한 번은 헛되이 떨어지고 다음에는 보스를 찍는다", d.hits == 1 and d.shuts == 1, "헛되이 %d번" % d.shuts)
	# 놓치면 보스가 안쪽까지 들어온다. 문 밖으로 달아나면 되돌아 나오는 길에 다시 찍을 수 있다
	d = await _open_dock(Vector2(3110.0, 600.0))
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.STUCK, 8.0)
	_expect("쏘지 않으면 보스가 문을 지나 들어와 내려친다", _boss().global_position.x > DrillDock.GATE + DrillDock.CLEAR, "%d" % int(_boss().global_position.x - DrillDock.GATE))
	_put(Vector2(2760.0, 600.0))
	woke = await _until(func() -> bool: return d.gate._keys[0].live, 4.0)
	_expect("반대쪽으로 달아나면 그쪽 스위치가 살아난다", woke)
	# 총으로만, 그리고 쓰러지면
	d = await _open_dock(Vector2(2100.0, 600.0))
	while not d.done and _boss().hp > 0:
		_boss().take_damage(2)
	_expect("총으로만도 갑옷이 떨어지고 출구가 열린다", _boss().broken() == 2 and await _until(func() -> bool: return d._goal.monitoring, 4.0))
	d = await _open_dock(Vector2(2100.0, 600.0))
	_p().invuln = 0.0
	GameState.player_hp = 1
	await _until(func() -> bool: return DrillRun.want == "again", 14.0)
	await _boot()
	_expect("쓰러지면 이 방을 다시 연다", DrillRun.at == 1 and GameState.player_hp == DrillRun.HEARTS and _boss().hp == DrillRun.TOUGH - DrillRun.CELL)

func _open_grid(at: Vector2) -> DrillGrid:
	await _boot(2)
	var d := _d() as DrillGrid
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.STUCK, 6.0)
	_p().invuln = 99.0
	_put(at)
	await _tick()
	return d

func _rules_grid() -> void:
	var d: DrillGrid = await _open_grid(Vector2(1440.0, 600.0))
	_expect("처음에는 불이 켜져 있고 총은 똑바로 나간다", not LightsOut.on and d._aim == null)
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.LOCK, 6.0)
	await _tick()
	await _tick()
	_expect("보스가 첫 자리를 겨누면 VEIL 이 불을 끈다", LightsOut.on and _boss().blind and d._aim != null)
	# 등불
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.COME, 6.0)
	d = await _dark_grid(Vector2(1160.0, 600.0), Vector2(2000.0, 380.0))
	var had: int = _boss().hp
	await _wait(0.8)
	_expect("등불에 걸리지 않으면 고리가 뜨지 않는다", _boss().act == DrillBoss.Act.COME and _boss().lamp > 0.9)
	_boss().take_damage(2)
	_boss().take_damage(2)
	_expect("아무것도 모르는 보스에게는 첫 발이 네 배로 박힌다", _boss().hp == had - 10, "%d" % (_boss().hp - had))
	await _wait(0.4)
	_expect("쏘면 그 자리로 곧장 온다", _boss().velocity.x < -400.0, "%d" % int(_boss().velocity.x))
	var seen: bool = await _until(func() -> bool: return _boss().act == DrillBoss.Act.TRACK, 5.0)
	_expect("발판 밑에 있어도 등불에 걸리면 고리가 뜬다", seen and absf(_boss().global_position.x - _p().global_position.x) < 130.0)
	# 전극
	d = await _dark_grid(Vector2(1440.0, 600.0), Vector2(1700.0, 380.0))
	had = _boss().hp
	var hit: bool = await _until(func() -> bool: return d.hits == 1, 8.0)
	_expect("전극 사이에 내려앉으면 감전된다", hit and _boss().hp == had - DrillRun.CELL and _boss().act == DrillBoss.Act.HELD and d.poles[0].spent, "체력 %d, %d번 부서짐" % [_boss().hp, _boss().broken()])
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.STUCK, 9.0)
	_expect("한 번 탄 전극은 다시 타지 않는다", d.hits == 1 and _boss().act == DrillBoss.Act.STUCK)
	_put(Vector2(1980.0, 600.0))
	await _until(func() -> bool: return d.hits == 2, 9.0)
	_expect("다른 쌍은 아직 쓸 수 있다", d.hits == 2 and _boss().broken() == 4, "%d번 부서짐" % _boss().broken())
	await _until(func() -> bool: return d._goal.monitoring, 6.0)
	_expect("둘 다 타면 보스가 달아나고 문이 열린다", d._goal.monitoring and _boss().act in [DrillBoss.Act.FLEE, DrillBoss.Act.GONE])
	await _until(func() -> bool:
		_leave(_p(), d)
		_ease_hands()
		return DrillRun.want != "", 9.0)
	_expect("출구에 닿으면 방이 끝난다", DrillRun.want in ["next", "end"], DrillRun.want)
	d = await _open_grid(Vector2(1300.0, 600.0))
	while not d.done and _boss().hp > 0:
		_boss().take_damage(2)
	_expect("총으로만도 갑옷 두 장이 떨어지고 문이 열린다", _boss().broken() == 4 and await _until(func() -> bool: return d._goal.monitoring, 4.0))
	d = await _open_grid(Vector2(1300.0, 600.0))
	_p().invuln = 0.0
	GameState.player_hp = 1
	await _until(func() -> bool: return DrillRun.want == "again", 16.0)
	await _boot()
	await _until(func() -> bool: return LightsOut.on, 2.0)
	_expect("쓰러지면 이 방을 다시 열고, 이번에는 곧바로 불이 꺼진다", DrillRun.at == 2 and LightsOut.on and GameState.player_hp == DrillRun.HEARTS)

func _open_hangar(at: Vector2) -> DrillHangar:
	await _boot(3)
	var d := _d() as DrillHangar
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.STUCK, 6.0)
	_p().invuln = 99.0
	_put(at)
	await _tick()
	return d

func _rules_hangar() -> void:
	var d: DrillHangar = await _open_hangar(Vector2(780.0, 1220.0))
	_expect("갑옷을 다 잃은 모습으로 나온다", _boss().broken() == 4 and _boss().hp == DrillRun.CORE, "체력 %d" % _boss().hp)
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.COME, 6.0)
	var slams: Array[int] = [0]
	var was: Array[int] = [-1]
	await _until(func() -> bool:
		if _boss().act != was[0]:
			was[0] = _boss().act
			if was[0] == DrillBoss.Act.LOCK:
				slams[0] += 1
		return _boss().act == DrillBoss.Act.STUCK, 12.0)
	_expect("세 번 잇달아 내려친 다음에 길게 박힌다", slams[0] == 3 and _boss().act_t > 1.0, "%d번, %.1f초" % [slams[0], _boss().act_t])
	# 장치
	d = await _open_hangar(Vector2(480.0, 1220.0))
	var had: int = _boss().hp
	var hit: bool = await _until(func() -> bool: return d.hits == 1, 9.0)
	_expect("분출구 위에 내려앉으면 김에 붙들린다", hit and _boss().act == DrillBoss.Act.HELD and _boss().hp == had - DrillHangar.BITE and d.vents[0].spent, "체력 %d" % _boss().hp)
	await _until(func() -> bool: return _boss().act == DrillBoss.Act.STUCK, 14.0)
	_expect("한 번 쓴 분출구는 다시 뿜지 않는다", d.hits == 1)
	_put(Vector2(1100.0, 1220.0))
	await _until(func() -> bool: return d.hits == 2, 12.0)
	_expect("승강기 밑의 전극도 통한다", d.hits == 2 and d.poles.spent)
	# 끝
	for far: bool in [true, false]:
		d = await _open_hangar(Vector2(300.0, 1220.0))
		GameState.player_hp = 1
		while _boss().act != DrillBoss.Act.LAST and _boss().hp > 0:
			_boss().take_damage(2)
		_p().invuln = 0.0
		_expect("체력이 다하면 요원을 쫓아온다", _boss().act == DrillBoss.Act.LAST and not _boss().dead)
		var since: float = _t
		if far:
			_boss().global_position = Vector2(2000.0, 1100.0)
		await _until(func() -> bool: return _boss().dead, 6.0)
		_expect("3초쯤 뒤에 터진다" if far else "따라잡히면 그 자리에서 터진다", _boss().dead and _t - since < 4.2, "%.1f초" % (_t - since))
		await _wait(0.3)
		_expect("하트가 하나뿐이어도 쓰러지지 않는다", GameState.player_hp == 1 and not d.falling)
		await _until(func() -> bool: return DrillRun.want != "", 9.0)
		_expect("싸움이 끝난다", DrillRun.want == "end", DrillRun.want)
	d = await _open_hangar(Vector2(780.0, 1220.0))
	_p().invuln = 0.0
	GameState.player_hp = 1
	await _until(func() -> bool: return DrillRun.want == "again", 16.0)
	await _boot()
	_expect("쓰러지면 이 방을 다시 연다", DrillRun.at == 3 and GameState.player_hp == DrillRun.HEARTS and _boss().hp == DrillRun.CORE)

# 불이 꺼진 뒤에 요원과 보스를 원하는 자리에 세운다.
func _dark_grid(at: Vector2, boss_at: Vector2) -> DrillGrid:
	var d: DrillGrid = await _open_grid(at)
	_boss().act = DrillBoss.Act.WAIT
	d._go_dark()
	await _wait(DrillGrid.WAKE + 0.1)
	_boss().global_position = boss_at
	_boss()._come_again()
	await _tick()
	return d

# ─── 장면 ───

func _scene() -> void:
	match int(OS.get_environment("DRILL_ROOM")):
		0:
			await _scene_subway()
		_:
			await _scene_room(int(OS.get_environment("DRILL_ROOM")))
	print("[DRILL] DONE")
	get_tree().quit(0)

# 답을 아는 손이 방 하나를 끝까지 한다.
func _scene_room(room: int) -> void:
	await _boot(room)
	while DrillRun.want == "" and _t < 60.0:
		_think(true)
		_ease_hands()
		await _tick()
	_note("끝")

# 신호가 붉어지면 대피 칸으로 달려가 숨고, 열차가 보스를 들이받는 것을 본 다음 출구로 간다.
func _scene_subway() -> void:
	await _boot(0)
	var d := _d() as DrillSubway
	while DrillRun.want == "" and _t < 40.0:
		_subway_calm(d)
		_ease_hands()
		await _tick()
	_note("끝")

func _subway_calm(d: DrillSubway) -> void:
	if d.done or d.hits > 0:
		if d.done:
			_leave(_p(), d)
		return
	if _t > 3.4:
		var x: float = _p().global_position.x
		_press("attack", false)
		_walk(1 if x < 4040.0 else 0)
		_press("move_down", x >= 4036.0 and d.train._state != TrainHazard.S.IDLE and d.train._t < 1.7)
		return
	_subway(_p(), _boss(), d, true)

# ─── 카드 ───

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _wait_for(ok: Callable, most: int = 900) -> bool:
	for i in most:
		if ok.call():
			return true
		await get_tree().process_frame
	return ok.call()

func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)

func _card_up() -> bool:
	return Trial.live != null and is_instance_valid(Trial.live) and Trial.live.get("_card") != null

func _cards() -> void:
	SceneRouter.go(get_tree(), "res://scenes/main.tscn")
	_expect("?try=boss 로 새 시험판이 열린다", await _wait_for(func() -> bool: return _card_up() and DrillStage.live != null))
	await _frames(30)
	await _shoot("card_start")
	_expect("카드가 떠 있는 동안 멈춰 있다", get_tree().paused)
	await _key(KEY_ENTER)
	_expect("시작하기를 누르면 싸움이 시작된다", await _wait_for(func() -> bool: return not get_tree().paused and not _card_up()))
	await _frames(20)
	DrillRun.secs = 83.0
	(Trial.live as DrillTrial).over()
	_expect("끝 카드가 뜬다", await _wait_for(func() -> bool: return _card_up()))
	await _frames(30)
	await _shoot("card_over")
	await _key(KEY_ENTER)
	_expect("다시 하기를 누르면 처음부터 다시 연다", await _wait_for(func() -> bool: return _card_up() and DrillRun.secs == 0.0 and DrillRun.at == 0, 1200))
	print("[DRILL] DONE" if _bad == 0 else "[DRILL] FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)
