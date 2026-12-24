extends Node

# 보스를 꾀는 시험판을 사람처럼 해 보는 하니스(tools/decoy_play.py 가 부른다).
#
# 환경 변수
#   DECOY_MODE   rules    규칙을 하나씩 떼어 본다
#                careless 붉은 고리만 보고 비키며 늘 쏘는 사람. 함정은 모른다
#                knowing  함정 위에서 쏘고 비키는 사람
#                idle     가만히 서서 쏘기만 하는 사람
#                moves    한 자리에서 쏘고 멀리 뛰어가 다시 쏜다. 실루엣이 옮겨 가는 모습을 찍을 때 쓴다
#                cards    첫 화면(Main)에서 시작 카드, 끝 카드, 메인 메뉴까지 지나가 본다. EOY_TRY=boss 와 함께 준다
#   DECOY_SEED   봇이 망설이는 정도를 바꾸는 씨앗
#   DECOY_OUT    그림을 둘 폴더. 비우면 그림 없이 돈다
#   DECOY_FILM   처음,끝,간격(프레임). 그 사이를 일정한 간격으로 찍는다
#   SHOT_TOUCH   1 이면 폰에서 보이는 대로

const LIMIT: float = 240.0
const IDLE_LIMIT: float = 40.0         # 가만히 서 있는 사람은 이기지 못한다. 쓰러지고 다시 서는 것만 본다
const RING: float = DecoyBoss.RING

var _t: float = 0.0
var _frame: int = 0
var _out: String = OS.get_environment("DECOY_OUT")
var _film: PackedStringArray = OS.get_environment("DECOY_FILM").split(",", false)
var _stage: Stage = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _bad: int = 0
var _slams: Array = []               # [시각, 자리, 맞았는가, 함정 이름, 어두운가, 요원과의 거리]
var _hits: int = 0
var _hp_was: int = 0
var _act_was: int = -1
var _part_was: int = 0
var _calm: float = 0.0               # 보스가 아무도 겨누지 않은 채 흐른 시간
var _calm_most: float = 0.0
var _once: Dictionary = {}

func _ready() -> void:
	GameState.persist_blocked = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null
	if OS.get_environment("SHOT_TOUCH") == "1":
		OrientationGuard.set("_touch_cached", 1)
	_rng.seed = 7000 + int(OS.get_environment("DECOY_SEED"))
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	match OS.get_environment("DECOY_MODE"):
		"rules":
			_rules.call_deferred()
		"cards":
			_cards.call_deferred()
		"moves":
			_moves.call_deferred()
		_:
			_play.call_deferred(OS.get_environment("DECOY_MODE"))

func _p() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func _d() -> DecoyStage:
	return _stage.decoy as DecoyStage if is_instance_valid(_stage) else null

func _boss() -> DecoyBoss:
	var d: DecoyStage = _d()
	return d.boss if d != null and is_instance_valid(d.boss) else null

func _note(what: String) -> void:
	var p := _p()
	print("[DECOY] %6.2f x=%4d y=%4d %s" % [_t, int(p.global_position.x) if p != null else -1, int(p.global_position.y) if p != null else -1, what])

func _expect(what: String, ok: bool, extra: String = "") -> void:
	_bad += 0 if ok else 1
	print("[DECOY] %s %s %s" % ["PASS" if ok else "FAIL", what, extra])

func _shoot(tag: String) -> void:
	if _out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, tag])

# 방을 새로 연다. 카드 없이 바로 싸운다.
func _boot() -> void:
	if is_instance_valid(_stage):
		_stage.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	DecoyTrial.ready_run()
	GameState.bot_headless = true
	seed(20261224)
	_stage = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
	add_child(_stage)
	await get_tree().physics_frame
	_t = 0.0
	_slams.clear()
	_hits = 0
	_calm = 0.0
	_calm_most = 0.0
	_act_was = -1
	_part_was = 0
	_hp_was = GameState.player_hp
	var b: DecoyBoss = _boss()
	b.lunge_slam.connect(_on_slam)
	b.crashed.connect(func(t: DecoyTrap) -> void: _note("처박힘: %s, 보스 체력 %d" % [_name_of(t), b.hp]))

func _name_of(t: DecoyTrap) -> String:
	return "" if t == null else ("왼쪽 " if t.side < 0 else "오른쪽 ") + ("분출구" if t.kind == DecoyTrap.Kind.VENT else "고압 전선")

func _on_slam(at: Vector2) -> void:
	var far: float = _p().global_position.distance_to(at)
	_slams.append([_t, at, far <= RING, _d().part == DecoyStage.Part.DARK, far])

# 한 물리 프레임 나아가며 달라진 것을 적는다.
func _tick() -> void:
	await get_tree().physics_frame
	_t += 1.0 / 60.0
	_frame += 1
	if _film.size() == 3 and _out != "" and _frame >= int(_film[0]) and _frame <= int(_film[1]) and (_frame - int(_film[0])) % maxi(int(_film[2]), 1) == 0:
		await _shoot("f%05d" % _frame)
	var b: DecoyBoss = _boss()
	if b == null:
		return
	if GameState.player_hp < _hp_was:
		_hits += 1
		_note("맞음(남은 체력 %d)" % GameState.player_hp)
	_hp_was = GameState.player_hp
	if _d().part != _part_was:
		_part_was = _d().part
		_note("구간: %s (보스 체력 %d)" % [DecoyStage.Part.keys()[_part_was], b.hp])
	if b.act != _act_was:
		_act_was = b.act
		if OS.get_environment("DECOY_TALK") == "1":
			_note("보스: %s (%d,%d) 믿는 자리 %s" % [DecoyBoss.Act.keys()[b.act], int(b.global_position.x), int(b.global_position.y), str(b.known.round()) if b.knows else "없음"])
	if _d().part == DecoyStage.Part.DARK and b.act in [DecoyBoss.Act.SEEK, DecoyBoss.Act.DAZE] and not _d().falling:
		_calm += 1.0 / 60.0
		_calm_most = maxf(_calm_most, _calm)
	else:
		_calm = 0.0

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

# ─── 규칙을 하나씩 ───

# 어두운 구간을 바로 연다. 보스는 멀리 두고 요원은 at 에 세운다.
func _open_dark(at: Vector2, boss_at: Vector2) -> void:
	await _boot()
	_put(at)
	_boss().global_position = boss_at
	_d()._cut()
	await _tick()

func _rules() -> void:
	var ground: float = 1220.0
	# 밝을 때
	await _boot()
	var from: Vector2 = _p().global_position
	await _until(func() -> bool: return not _slams.is_empty(), 5.0)
	_expect("밝을 때는 서 있는 자리를 친다", not _slams.is_empty() and bool(_slams[0][2]) and absf((_slams[0][1] as Vector2).x - from.x) < 20.0, str(_slams))
	_expect("첫 내리찍기가 4초 안에 온다", not _slams.is_empty() and float(_slams[0][0]) < 4.0)
	_p().invuln = 99.0
	await _until(func() -> bool: return _d().part == DecoyStage.Part.DARK, 12.0)
	_expect("세 번 치면 불이 꺼진다", _d().part == DecoyStage.Part.DARK and _slams.size() == DecoyStage.SLAMS, "%d번, %.1f초" % [_slams.size(), _t])
	# 멈춘 고리에서 대시로 벗어난다. 사람의 반응을 0.3초로 본다
	await _boot()
	await _until(func() -> bool: return _boss().act == DecoyBoss.Act.LOCK, 5.0)
	await _wait(0.3)
	_walk(1)
	await _tap("dash")
	await _until(func() -> bool: return not _slams.is_empty(), 2.0)
	_free_hands()
	_expect("고리가 멈추고 0.3초 뒤에 굴러도 피한다", _hits == 0 and _slams.size() == 1, str(_slams))
	await _until(func() -> bool: return _slams.size() == 2, 4.0)
	# 걷고 있던 사람은 그대로 걸어서 벗어난다
	await _boot()
	_put(Vector2(500.0, ground))
	_walk(1)
	await _until(func() -> bool: return _slams.size() == 1, 5.0)
	_free_hands()
	_expect("걷고 있으면 굴리지 않아도 피한다", _hits == 0 and _slams.size() == 1, str(_slams))
	# 어두울 때
	await _open_dark(Vector2(900.0, ground), Vector2(1500.0, 820.0))
	await _wait(0.7)
	await _tap("attack")
	var shot_at: Vector2 = _p().global_position
	_walk(-1)
	await _wait(1.3)
	_walk(0)
	_slams.clear()
	await _until(func() -> bool: return not _slams.is_empty(), 4.0)
	_expect("어두울 때 쏘고 비키면 빈 바닥을 친다", not _slams.is_empty() and absf((_slams[0][1] as Vector2).x - shot_at.x) < 24.0 and float(_slams[0][4]) > 200.0 and _hits == 0, "쏜 자리 %d, %s" % [int(shot_at.x), str(_slams)])
	_expect("맞은 실루엣은 사라진다", _d().struck == null)
	# 가만히 숨어 있어도 싸움이 멈추지 않는다
	await _open_dark(Vector2(400.0, ground), Vector2(1500.0, 820.0))
	_slams.clear()
	_boss().knows = false
	_boss()._fresh = false
	var t0: float = _t
	await _until(func() -> bool: return _boss().act == DecoyBoss.Act.LOCK, 6.0)
	_expect("숨어 있어도 3초 안에 찾아온다", _boss().act == DecoyBoss.Act.LOCK and _t - t0 < 3.0, "%.2f초" % (_t - t0))
	# 함정
	for i in 4:
		await _open_dark(Vector2(900.0, ground), Vector2(1100.0, 820.0))
		var trap: DecoyTrap = _d().traps[i]
		var name: String = _name_of(trap)
		_put(Vector2(trap.position.x + (-20.0 if trap.kind == DecoyTrap.Kind.VENT else -70.0 * float(-trap.side)), trap.position.y - 14.0))
		await _wait(0.5)
		var hp: int = _boss().hp
		await _tap("attack")
		await _until(func() -> bool: return _boss().act == DecoyBoss.Act.LOCK, 5.0)
		await _wait(0.2)
		_walk(-trap.side if trap.kind == DecoyTrap.Kind.DECK else 1)
		await _tap("dash")
		await _until(func() -> bool: return _boss().act == DecoyBoss.Act.STUCK, 2.0)
		_walk(0)
		var cut: int = hp - _boss().hp
		_expect("%s 위에서 쏘고 빠지면 처박힌다" % name, trap.spent and _boss().act == DecoyBoss.Act.STUCK and _hits == 0 and cut >= 44, "깎인 체력 %d, 맞은 횟수 %d" % [cut, _hits])
		if i == 0:
			var stuck: float = 0.0
			while _boss().act == DecoyBoss.Act.STUCK and stuck < 5.0:
				await _tick()
				stuck += 1.0 / 60.0
			_expect("처박히면 2.4초 동안 움직이지 못한다", absf(stuck - DecoyBoss.STUCK_T) < 0.2, "%.2f초" % stuck)
			_put(Vector2(trap.position.x, trap.position.y))
			await _tap("attack")
			_walk(1)
			await _until(func() -> bool: return _boss().act == DecoyBoss.Act.DWELL, 6.0)
			_walk(0)
			_expect("한 번 쓴 함정에는 다시 걸리지 않는다", _boss().act == DecoyBoss.Act.DWELL, DecoyBoss.Act.keys()[_boss().act])
	# 쓰러지면
	await _open_dark(Vector2(900.0, ground), Vector2(1100.0, 820.0))
	var kept: int = _boss().hp
	for n in 2:
		_boss().hp = kept - 30
		await _wait(0.6)
		_p().invuln = 0.0
		_p().take_hit(9, true)
		await _until(func() -> bool: return _d().falling, 1.0)
		await _until(func() -> bool: return not _d().falling, 3.0)
		await _tick()
		_expect("%d번 쓰러지면 어두운 구간의 처음에서 다시 선다" % (n + 1), _d().part == DecoyStage.Part.DARK and GameState.player_hp == DecoyTrial.HEARTS and _boss().hp == kept
			and _p().global_position.distance_to(_stage.PLAYER_START) < 90.0 and Engine.time_scale == 1.0, "체력 %d, 보스 %d" % [GameState.player_hp, _boss().hp])
	_expect("두 번 쓰러지면 가까운 분출구를 짚어 준다", _d().traps[0].hint > 0.0)
	print("[DECOY] %s" % ("DONE" if _bad == 0 else "%d FAIL" % _bad))
	get_tree().quit()

# 한 자리에서 쏘고, 보스가 그리로 가는 동안 멀리 뛰어가 다시 쏜다.
func _moves() -> void:
	await _open_dark(Vector2(1380.0, 1220.0), Vector2(1900.0, 700.0))
	await _wait(0.9)
	await _tap("attack")
	await _shoot("a_shot")
	_walk(-1)
	await _tap("dash")
	await _until(func() -> bool: return _boss().act == DecoyBoss.Act.LOCK, 4.0)
	await _wait(0.12)
	await _shoot("b_locked")
	_walk(0)
	await _tap("attack")
	for i in 5:
		await _wait(0.05)
		await _shoot("c_moved_%d" % i)
	_walk(-1)
	await _until(func() -> bool: return not _slams.is_empty() and _slams.back()[0] > _t - 0.05, 2.0)
	await _shoot("d_slam")
	await _until(func() -> bool: return _boss().act == DecoyBoss.Act.LOCK, 4.0)
	_walk(0)
	await _wait(0.3)
	await _shoot("e_next")
	print("[DECOY] DONE")
	get_tree().quit()

# ─── 끝까지 싸우는 봇 ───

var _pads: Array[Vector3] = []       # 딛는 자리. 왼쪽 끝, 오른쪽 끝, 높이
var _seen_lock: float = 0.0          # 고리가 멈춘 뒤로 흐른 시간
var _slow: float = 0.25              # 고리를 보고 움직이기까지 걸리는 시간
var _way: int = 0
var _rolled: bool = false
var _plan_t: float = 0.0
var _spot: float = 0.0

func _play(kind: String) -> void:
	await _boot()
	_pads = _stage.dark._tops()
	_spot = _p().global_position.x
	while _t < (IDLE_LIMIT if kind == "idle" else LIMIT) and _d().part != DecoyStage.Part.OVER:
		_bot(kind)
		await _tick()
		await _moments()
	_free_hands()
	var won: bool = _d().part == DecoyStage.Part.OVER
	if won:
		await _wait(0.12)
		await _shoot("5_end")
		await _wait(1.0)
		await _shoot("6_lights")
	var lit: Array = _slams.filter(func(s: Array) -> bool: return not s[3])
	var dark: Array = _slams.filter(func(s: Array) -> bool: return s[3])
	var empty: Array = dark.filter(func(s: Array) -> bool: return not s[2])
	_note("끝. %s, %.1f초, 쓰러진 횟수 %d, 맞은 횟수 %d, 밝을 때 %d번, 어두울 때 %d번(빈 바닥 %d번), 처박힌 횟수 %d, 쏜 횟수 %d, 보스가 노리지 않은 가장 긴 시간 %.1f초" % [
		"이김" if won else "못 이김", _t, _d().falls, _hits, lit.size(), dark.size(), empty.size(), _d()._crashes, _p().shots_fired, _calm_most])
	var lost: Array = RoomPages.unlisted("route_lab", 0)
	if not lost.is_empty():
		print("ERROR: 미리 받을 목록에 없는 그림: ", lost)
	print("[DECOY] DONE")
	get_tree().quit()

# 정한 순간에 그림을 찍는다.
func _moments() -> void:
	if _out == "":
		return
	var b: DecoyBoss = _boss()
	var d: DecoyStage = _d()
	if b == null:
		return
	if not _once.has("1") and b.act == DecoyBoss.Act.LOCK and b.act_t < 0.30:
		_once["1"] = true
		await _shoot("1_first")
	if not _once.has("2") and d._dark_t >= 0.10:
		_once["2"] = true
		await _shoot("2_cut")
	if not _once.has("2b") and d.part == DecoyStage.Part.DARK and b.act == DecoyBoss.Act.LOCK and b.act_t < 0.32:
		_once["2b"] = true
		await _shoot("2b_dark_ring")
	if not _once.has("3") and d._dark_t > 2.0 and b.act != DecoyBoss.Act.STUCK and not d._streak.is_empty() and float(d._streak[2]) > 0.10 \
			and (d._streak[0] as Vector2).distance_to(d._streak[1]) > 200.0:
		_once["3"] = true
		await _shoot("3_moved")
	if d._crashes >= 1 and b.act == DecoyBoss.Act.STUCK:
		var left: float = b.act_t
		if not _once.has("4a") and left < DecoyBoss.STUCK_T - 0.05:
			_once["4a"] = true
			await _shoot("4a_crash")
		if not _once.has("4b") and left < DecoyBoss.STUCK_T - 0.45:
			_once["4b"] = true
			await _shoot("4b_stuck")
		if not _once.has("4c") and left < 0.9:
			_once["4c"] = true
			await _shoot("4c_stuck")
	if d._crashes >= 3 and b.act == DecoyBoss.Act.STUCK and not _once.has("4d") and b.act_t < DecoyBoss.STUCK_T - 0.3:
		_once["4d"] = true
		await _shoot("4d_deck")

# 봇의 한 프레임. 먼저 고리에서 벗어나고, 아니면 제 할 일을 한다.
func _bot(kind: String) -> void:
	var p := _p()
	var b: DecoyBoss = _boss()
	if b == null or b.dead or _d().falling:
		_free_hands()
		return
	_ease_hands()
	if kind == "idle":
		_press("attack", true)
		_face(b.global_position.x)
		return
	if b.act == DecoyBoss.Act.LOCK:
		if _seen_lock <= 0.0:
			_slow = _rng.randf_range(0.24, 0.50) if kind == "careless" else _rng.randf_range(0.18, 0.34)
			_way = 0
			_rolled = false
		_seen_lock += 1.0 / 60.0
	else:
		_seen_lock = 0.0
	var gap: Vector2 = p.global_position - b.spot
	if b.act == DecoyBoss.Act.LOCK and _seen_lock > _slow and gap.length() < RING + 26.0:
		_escape(p, b, gap)
		return
	if kind == "careless":
		_careless(p, b)
	else:
		_knowing(p, b)

func _escape(p: Player, b: DecoyBoss, gap: Vector2) -> void:
	_press("attack", false)
	if _way == 0:
		_way = 1 if gap.x >= 0.0 else -1
		if p.global_position.x < 170.0:
			_way = 1
		elif p.global_position.x > _stage._world_size.x - 170.0:
			_way = -1
	_walk(_way)
	var need: float = RING + 14.0 - gap.x * float(_way)
	if not _rolled and need > Player.SPEED * (b.act_t - 0.03) and p.dash_cd <= 0.0 and signf(float(p.facing)) == float(_way):
		_rolled = true
		_poke("dash")

func _face(x: float) -> void:
	var p := _p()
	var way: int = 1 if x >= p.global_position.x else -1
	if p.facing != way:
		_walk(way)
	else:
		_walk(0)

# 늘 쏘면서 보스와 어중간한 거리를 두고 왔다 갔다 한다.
func _careless(p: Player, b: DecoyBoss) -> void:
	_plan_t -= 1.0 / 60.0
	if _plan_t <= 0.0:
		_plan_t = _rng.randf_range(0.7, 1.8)
		_spot = clampf(b.global_position.x + _rng.randf_range(-320.0, 320.0), 120.0, _stage._world_size.x - 120.0)
	_press("attack", true)
	if absf(_spot - p.global_position.x) > 24.0 and absf(b.global_position.x - p.global_position.x) > 380.0:
		_walk(1 if _spot > p.global_position.x else -1)
	elif absf(_spot - p.global_position.x) > 24.0 and _plan_t < 0.5:
		_walk(1 if _spot > p.global_position.x else -1)
	else:
		_face(b.global_position.x)

# 남은 함정 가운데 가까운 것으로 가서, 그 위에서 쏘다가 고리가 멈추면 비킨다. 처박힌 동안에는 쏜다.
func _knowing(p: Player, b: DecoyBoss) -> void:
	# 다음 함정으로 가는 동안에는 쏘지 않는다. 쏘면 보스가 따라온다.
	if b.act == DecoyBoss.Act.STUCK or (b.act == DecoyBoss.Act.DWELL and _d().part == DecoyStage.Part.LIT):
		var off: float = p.global_position.x - b.global_position.x
		var far: bool = b.global_position.distance_to(p.global_position) > 430.0
		_press("attack", not far)
		if far and b.act == DecoyBoss.Act.STUCK:
			_walk(-1 if off > 0.0 else 1)
		else:
			_face(b.global_position.x)
		return
	if _d().part == DecoyStage.Part.LIT:
		_press("attack", b.global_position.distance_to(p.global_position) < 520.0)
		_face(b.global_position.x)
		return
	var goal: DecoyTrap = null
	var best: float = INF
	for t in _d().traps:
		var far: float = absf(t.position.x - p.global_position.x) + 1.6 * absf(t.position.y - p.global_position.y)
		if not t.spent and far < best:
			best = far
			goal = t
	if goal == null:
		_careless(p, b)
		return
	# 전선 쪽은 발판의 바깥쪽에 서야 안쪽으로 비킬 자리가 남는다.
	var x: float = goal.position.x + (0.0 if goal.kind == DecoyTrap.Kind.VENT else 66.0 * float(goal.side))
	var there: bool = _travel(p, Vector2(x, goal.position.y - 14.0))
	_press("attack", there and b.act != DecoyBoss.Act.LOCK)
	if there:
		_face(b.global_position.x)

# 발판을 밟아 그 자리로 간다. 닿았으면 참을 준다.
func _travel(p: Player, to: Vector2) -> bool:
	var here: int = _pad_of(p.global_position)
	var goal: int = _pad_of(to)
	if here == goal and p.is_on_floor():
		if absf(p.global_position.x - to.x) < 12.0:
			_walk(0)
			return true
		_walk(1 if to.x > p.global_position.x else -1)
		if absf(p.global_position.x - to.x) > 260.0 and p.dash_cd <= 0.0:
			_poke("dash")
		return false
	if p.is_on_floor():
		var next: int = _next_pad(here, goal)
		if next < 0:
			_walk(1 if to.x > p.global_position.x else -1)
			return false
		_leap(p, _pads[here], _pads[next])
	else:
		_steer(p)
	return false

var _land: Vector3 = Vector3.ZERO

func _leap(p: Player, a: Vector3, b: Vector3) -> void:
	_land = b
	var tx: float = clampf(p.global_position.x, b.x + 26.0, b.y - 26.0)
	var edge: float = clampf(tx, a.x + 10.0, a.y - 10.0)
	if b.z > a.z + 4.0:                       # 내려간다. 끝에서 그냥 걸어 나간다
		_walk(1 if tx > p.global_position.x else (-1 if tx < p.global_position.x else (1 if b.y > a.y else -1)))
		if absf(tx - p.global_position.x) < 6.0:
			_poke("move_down")
		return
	if absf(p.global_position.x - edge) > 14.0:
		_walk(1 if edge > p.global_position.x else -1)
		return
	_walk(0 if absf(tx - p.global_position.x) < 8.0 else (1 if tx > p.global_position.x else -1))
	_poke("jump")

func _steer(p: Player) -> void:
	var tx: float = clampf(p.global_position.x, _land.x + 26.0, _land.y - 26.0)
	_walk(0 if absf(tx - p.global_position.x) < 8.0 else (1 if tx > p.global_position.x else -1))
	if p.jumps_used == 1 and p.velocity.y > -40.0 and p.global_position.y > _land.z - 8.0:
		_poke("jump")
	elif p.jumps_used >= 2 and absf(tx - p.global_position.x) > 60.0 and p.velocity.y > 0.0 and p.dash_cd <= 0.0:
		_poke("dash")

func _pad_of(at: Vector2) -> int:
	var best: int = _pads.size() - 1
	var high: float = INF
	for i in _pads.size():
		var s: Vector3 = _pads[i]
		if at.x >= s.x - 14.0 and at.x <= s.y + 14.0 and s.z >= at.y - 14.0 and s.z < high:
			best = i
			high = s.z
	return best

func _next_pad(from: int, to: int) -> int:
	if from == to:
		return to
	var cost: Dictionary = {from: 0.0}
	var back: Dictionary = {}
	var open: Array = [from]
	while not open.is_empty():
		open.sort_custom(func(a: int, b: int) -> bool: return float(cost[a]) < float(cost[b]))
		var i: int = open.pop_front()
		if i == to:
			break
		for j in _pads.size():
			var a: Vector3 = _pads[i]
			var c: Vector3 = _pads[j]
			var gap: float = maxf(maxf(c.x - a.y, a.x - c.y), 0.0)
			var up: float = a.z - c.z
			if j == i or up > 172.0 or gap > (210.0 if up > -10.0 else 260.0):
				continue
			var step: float = float(cost[i]) + 60.0 + gap + absf(up) + absf((a.x + a.y) * 0.5 - (c.x + c.y) * 0.5) * 0.4
			if not cost.has(j) or step < float(cost[j]) - 0.5:
				cost[j] = step
				back[j] = i
				if not open.has(j):
					open.append(j)
	if not back.has(to):
		return -1
	var k: int = to
	while int(back[k]) != from:
		k = int(back[k])
	return k

# ─── 카드 ───

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _wait_for(ok: Callable, most: int = 900) -> bool:
	for i in most:
		if ok.call():
			return true
		await get_tree().process_frame
	return false

func _key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)

func _card_up() -> bool:
	return Trial.live != null and Trial.live._card != null

func _chosen() -> String:
	var b := get_viewport().gui_get_focus_owner() as Button
	return b.text if b != null else ""

func _find_stage() -> DecoyStage:
	var s := get_tree().get_first_node_in_group("stage") as Stage
	return s.decoy as DecoyStage if s != null else null

func _cards() -> void:
	GameState.seen_enemies = ["patrol"]         # 나갈 때 되돌아오는지 보려고 심어 둔다. 저장 폴더는 도구가 따로 떼어 놓았다
	GameState.persist_blocked = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	_expect("첫 화면에서 시험판의 안내가 뜬다", await _wait_for(_card_up))
	await _frames(30)
	_expect("안내가 떠 있는 동안 방이 멈춰 있다", get_tree().paused)
	_expect("시작하기에 초점이 있다", _chosen() == "시작하기", _chosen())
	_expect("저장을 막아 두었다", GameState.persist_blocked)
	await _shoot("start")
	await _key(KEY_ENTER)
	_expect("누르면 안내가 닫히고 방이 움직인다", await _wait_for(func() -> bool: return not _card_up() and not get_tree().paused, 60))
	var p := _p()
	await _frames(20)
	_expect("시작하는 순간에 총이 나가지 않는다", p.shots_fired == 0)
	await _shoot("play")
	_find_stage().falls = 1
	_find_stage()._cut()
	await _frames(60)
	_find_stage().boss.take_damage(999)
	_expect("보스가 멈추면 끝 화면이 뜬다", await _wait_for(_card_up))
	await _frames(30)
	_expect("불이 돌아왔다", LightsOut.dark < 0.02 and not LightsOut.on)
	_expect("다시 하기에 초점이 있다", _chosen() == "다시 하기", _chosen())
	await _shoot("end")
	await _key(KEY_ENTER)
	_expect("다시 하면 안내부터 새로 시작한다", await _wait_for(func() -> bool: return _card_up() and _chosen() == "시작하기" and _find_stage() != null and _find_stage().falls == 0 and _find_stage().boss != null))
	await _key(KEY_ENTER)
	await _wait_for(func() -> bool: return not get_tree().paused, 60)
	await _frames(20)
	_find_stage()._cut()
	await _frames(40)
	await _key(KEY_ESCAPE)
	_expect("방에서 멈춤 메뉴가 열린다", await _wait_for(func() -> bool: return get_tree().paused, 60))
	await _frames(20)
	await _shoot("pause")
	await _key(KEY_ESCAPE)
	await _wait_for(func() -> bool: return not get_tree().paused, 60)
	_find_stage().boss.take_damage(999)
	await _wait_for(_card_up)
	await _frames(20)
	await _key(KEY_RIGHT)
	_expect("오른쪽 단추로 옮겨 간다", _chosen() == "메인 메뉴로", _chosen())
	await _key(KEY_ENTER)
	var title: bool = await _wait_for(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == SceneRouter.TITLE)
	await _frames(40)
	_expect("메인 메뉴로 나간다", title and Trial.live == null and not StageDecoy.on and not LightsOut.on and LightsOut.dark == 0.0 and not get_tree().paused)
	_expect("도감과 저장이 들어오기 전으로 돌아왔다", GameState.seen_enemies == ["patrol"] and not GameState.persist_blocked and not GameState.playground_active, str(GameState.seen_enemies))
	print("[DECOY] %s" % ("DONE" if _bad == 0 else "%d FAIL" % _bad))
	get_tree().quit()
