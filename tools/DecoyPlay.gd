extends Node

# 보스를 꾀는 시험판을 사람처럼 해 보는 하니스(tools/decoy_play.py 가 부른다).
#
# 환경 변수
#   DECOY_MODE   rules    규칙을 하나씩 떼어 본다
#                careless 다 좁혀지는 붉은 고리만 보고 비키며 늘 쏘는 사람. 함정도 버릇도 모른다
#                knowing  함정 넷의 요령을 모두 아는 사람
#                idle     가만히 서서 쏘기만 하는 사람
#                moves    한 자리에서 쏘고 멀리 뛰어가 다시 쏜다. 실루엣이 옮겨 가는 모습을 찍을 때 쓴다
#                cards    첫 화면(Main)에서 시작 카드, 끝 카드, 메인 메뉴까지 지나가 본다. EOY_TRY=decoy 와 함께 준다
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
var _slams: Array = []               # [시각, 자리, 고리에 들었는가, 어두운가, 요원과의 거리, 짚은 자리까지 뛰어가 친 것인가]
var _hits: int = 0
var _hp_was: int = 0
var _act_was: int = -1
var _part_was: int = 0
var _calm: float = 0.0               # 보스가 아무도 겨누지 않은 채 흐른 시간
var _calm_most: float = 0.0
var _once: Dictionary = {}
var _heard: Dictionary = {}          # 이미 적은 말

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
	return _stage.hall as DecoyStage if is_instance_valid(_stage) else null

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
	_stage.process_mode = Node.PROCESS_MODE_PAUSABLE       # 이 도구는 세계가 멈춰도 돈다. 물려받게 두면 멈춘 세계가 계속 움직인다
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
	if t.kind == DecoyTrap.Kind.WIRE:
		return "가운데 전선"
	return ("왼쪽 " if t.side < 0 else "오른쪽 ") + ("분출구" if t.kind == DecoyTrap.Kind.VENT else "데크")

func _on_slam(at: Vector2) -> void:
	var far: float = _p().global_position.distance_to(at)
	_slams.append([_t, at, far <= RING, _boss().blind, far, _act_was == DecoyBoss.Act.HOP])
	if OS.get_environment("DECOY_TALK") == "1":
		_note("내리찍음 (%d,%d)%s, 요원과 %d, 본 쪽 %s" % [int(at.x), int(at.y), " 짚은 자리" if _slams.back()[5] else "", int(far), str(_boss().ways)])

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
	if OS.get_environment("DECOY_TALK") == "1" and is_instance_valid(_stage.subtitles._talk):
		for c in _stage.subtitles._talk.get_children():
			if c is TalkLine and not _heard.has(c.get_instance_id()):
				_heard[c.get_instance_id()] = true
				_note("VEIL: %s" % str(c.get("_raw")))
	if b.blind and b.act in [DecoyBoss.Act.SEEK, DecoyBoss.Act.DAZE] and not _d().falling:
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
	_expect("두 번 치면 불이 꺼진다", _d().part == DecoyStage.Part.DARK and _slams.size() == DecoyStage.SLAMS, "%d번, %.1f초" % [_slams.size(), _t])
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
	# 분출구는 쏘고 비키고, 데크는 쏘고 뛰어내린다
	for i in 4:
		await _open_dark(Vector2(900.0, ground), Vector2(1100.0, 820.0))
		var trap: DecoyTrap = _d().traps[i]
		var name: String = _name_of(trap)
		var high: bool = trap.kind == DecoyTrap.Kind.DECK
		_put(Vector2(trap.position.x + (0.0 if high else -20.0), trap.position.y - 14.0))
		await _wait(0.5)
		var hp: int = _boss().hp
		await _tap("attack")
		await _until(func() -> bool: return _boss().act == DecoyBoss.Act.LOCK, 5.0)
		await _wait(0.2)
		if high:
			await _tap("move_down")
		else:
			_walk(1)
			await _tap("dash")
		await _until(func() -> bool: return _boss().act == DecoyBoss.Act.STUCK, 2.0)
		_walk(0)
		var cut: int = hp - _boss().hp
		_expect("%s 위에서 쏘고 %s 처박힌다" % [name, "뛰어내리면" if high else "비키면"], trap.spent and _boss().act == DecoyBoss.Act.STUCK and _hits == 0 and cut >= int(DecoyBoss.TOUGH * DecoyBoss.LOSS), "깎인 체력 %d, 맞은 횟수 %d" % [cut, _hits])
		if i == 2:
			await _bright_again()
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
	await _habits()
	await _last_scene()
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
	# 쓰러뜨린 내리찍기의 까닭은 다시 선 다음에 말하고, 쓰러지기 전의 말은 남지 않는다
	await _open_dark(Vector2(900.0, ground), Vector2(1100.0, 820.0))
	await _tap("attack")
	await _until(func() -> bool: return _boss().act == DecoyBoss.Act.LOCK, 5.0)
	_d()._say("old", "쓰러지기 전에 하던 말", 9.0, true)
	GameState.player_hp = 1
	await _until(func() -> bool: return _d().falling, 3.0)
	await _until(func() -> bool: return not _d().falling, 3.0)
	await _wait(0.4)
	_expect("쓰러뜨린 까닭은 다시 선 다음에 말한다", _captions() == [Loc.bare("붉은 고리가 멈추면 바로 벗어나십시오.")], str(_captions()))
	await _open_dark(Vector2(400.0, ground), Vector2(1100.0, 820.0))
	_d().traps[0].spent = true
	_d()._quiet = DecoyStage.LATE - 0.1
	await _wait(0.3)
	_expect("오래 함정을 못 쓰면 아직 써 보지 않은 데크를 짚어 준다", _d().traps[2].hint > 0.0 and _d().traps[1].hint == 0.0)
	var wire_line := func() -> bool: return _captions().any(func(s: String) -> bool: return s.contains("전선 쪽으로"))
	var quiet := func() -> bool: return _captions().is_empty() and _d()._later.is_empty() and _d()._hush <= 0.0
	_p().invuln = 99.0
	await _until(quiet, 12.0)
	_d()._quiet = DecoyStage.LATE - 0.1
	await _until(wire_line, 5.0)
	_expect("그래도 못 쓰면 가운데 전선을 짚어 주고 말한다", _d().traps[4].hint > 0.0 and _d().traps[2].hint == 0.0 and bool(wire_line.call()), str(_captions()))
	for t in _d().traps:
		t.spent = t != _d().traps[4]
	await _until(quiet, 12.0)
	_d()._quiet = DecoyStage.LATE - 0.1
	await _wait(0.5)
	_expect("같은 함정을 다시 짚을 때는 꺾쇠만 두르고 말은 되풀이하지 않는다", _d().traps[4].hint > 0.0 and _d()._quiet < 1.0 and not bool(wire_line.call()), str(_captions()))
	print("[DECOY] %s" % ("DONE" if _bad == 0 else "%d FAIL" % _bad))
	get_tree().quit()

# 지금 화면에 떠 있는 VEIL 의 말.
func _captions() -> Array[String]:
	var out: Array[String] = []
	if is_instance_valid(_stage.subtitles._talk):
		for c in _stage.subtitles._talk.get_children():
			if c is TalkLine and not (c as TalkLine).gone:
				out.append(str(c.get("_raw")))
	return out

# 데크에 막 처박혔다. 환한 동안 보스는 쏘지 않은 요원도 본다.
func _bright_again() -> void:
	var t0: float = _t
	await _until(func() -> bool: return LightsOut.dark < 0.05, 1.0)
	_expect("데크에 처박히면 격납고가 환해진다", _d().part == DecoyStage.Part.FLARE and LightsOut.dark < 0.05 and not _boss().blind, "어두움 %.2f" % LightsOut.dark)
	_expect("좌우의 데크가 함께 나간다", _d().traps[3].spent)
	_put(Vector2(900.0, 1220.0))
	var fired: int = _p().shots_fired
	_slams.clear()
	var near: int = 0
	for i in DecoyStage.RUSH:
		await _until(func() -> bool: return _boss().act == DecoyBoss.Act.LOCK, 5.0)
		near += int(absf(_boss().spot.x - _p().global_position.x) < 30.0)
		_put(Vector2(900.0 + 320.0 * float(i + 1), 1220.0))
		await _until(func() -> bool: return _slams.size() > i, 2.0)
	_expect("환한 동안에는 쏘지 않아도 요원이 있는 자리를 친다", near == DecoyStage.RUSH and _p().shots_fired == fired, "%d번 가운데 %d번" % [DecoyStage.RUSH, near])
	await _until(func() -> bool: return _d().part == DecoyStage.Part.DARK, 3.0)
	_expect("몰아친 다음 다시 어두워진다", _d().part == DecoyStage.Part.DARK and _boss().blind, "환했던 시간 %.1f초" % (_t - t0))

# at 에서 쏘고, 고리가 멈추면 to 로 옮겨 가서 내리찍기를 기다린다. 짚은 자리까지 치면 둘 다 기다린다.
func _dodge(at: Vector2, to: Vector2) -> void:
	await _until(func() -> bool: return _boss().act == DecoyBoss.Act.SEEK, 4.0)
	_put(at)
	await _wait(0.1)
	await _tap("attack")
	await _until(func() -> bool: return _boss().act == DecoyBoss.Act.LOCK, 4.0)
	var n: int = _slams.size() + (2 if _boss().guess != Vector2.INF else 1)
	_put(to)
	await _until(func() -> bool: return _slams.size() >= n, 3.0)

func _habits() -> void:
	var at := Vector2(600.0, 1220.0)
	await _open_dark(at, Vector2(900.0, 820.0))
	await _dodge(at, at + Vector2(200.0, 0.0))
	await _dodge(at, at + Vector2(200.0, 0.0))
	await _dodge(at, at + Vector2(200.0, 0.0))
	_expect("함정을 쓰기 전에는 세 번까지 버릇을 읽지 않는다", _slams.filter(func(s: Array) -> bool: return s[5]).is_empty() and _boss().reads)
	_slams.clear()
	await _dodge(at, at + Vector2(-200.0, 0.0))
	_expect("같은 쪽으로 두 번 피하면 있던 자리를 치고 그쪽까지 친다", _slams.size() == 2 and bool(_slams[1][5]) and absf((_slams[1][1] as Vector2).x - at.x - 200.0) < 30.0, str(_slams))
	_expect("거꾸로 피하면 버릇이 지워진다", _boss().ways.is_empty() and _d().ghost == null)
	var stay: float = _boss().act_t
	_expect("잘못 짚은 보스는 더 오래 박혀 있다", _boss().act == DecoyBoss.Act.DWELL and stay > DecoyBoss.DWELL_T + 0.2, "%.2f초" % stay)
	_slams.clear()
	await _dodge(at, at + Vector2(-200.0, 0.0))
	_expect("지워진 다음에는 다시 있던 자리만 친다", _slams.size() == 1, str(_slams))
	await _dodge(at, at + Vector2(-200.0, 0.0))
	_slams.clear()
	_hits = 0
	_p().invuln = 0.0
	GameState.player_hp = DecoyTrial.HEARTS
	_hp_was = DecoyTrial.HEARTS
	await _dodge(at, at + Vector2(-200.0, 0.0))
	await _tick()
	_expect("같은 쪽으로 세 번째 피하면 그 자리에서 맞는다", _slams.size() == 2 and bool(_slams[1][2]) and _hits == 1, str(_slams))
	# 전선
	var wire: DecoyTrap = _d().traps[4]
	await _open_dark(at, Vector2(900.0, 820.0))
	wire = _d().traps[4]
	_put(wire.position)
	await _wait(0.1)
	_expect("요원은 가운데 전선에 설 수 없다", _hits == 1, "맞은 횟수 %d" % _hits)
	for up: float in [12.0, -68.0]:
		await _open_dark(at, Vector2(900.0, 820.0))
		wire = _d().traps[4]
		await _dodge(wire.position + Vector2(-63.0, up), wire.position + Vector2(-400.0, 12.0))
		_expect("전선 바로 옆에서 %s 비켜도 전선에는 걸리지 않는다" % ("쏘고" if up > 0.0 else "뛰어올라 쏘고"), _hits == 0 and not wire.spent and _slams.size() == 1, str(_slams))
	await _open_dark(at, Vector2(900.0, 820.0))
	wire = _d().traps[4]
	_boss().reads = true
	await _dodge(at, at + Vector2(200.0, 0.0))
	await _dodge(at, at + Vector2(200.0, 0.0))
	_expect("짚기 전에는 전선에 걸리지 않는다", not wire.spent)
	at = Vector2(wire.position.x - _boss().far, 1220.0)
	await _dodge(at, at + Vector2(-200.0, 0.0))
	_expect("버릇을 들여 놓고 거꾸로 피하면 가운데 전선에 뛰어든다", wire.spent and _boss().act == DecoyBoss.Act.STUCK and _hits == 0, str(_slams.slice(-2)))

# 체력이 다한 보스는 실루엣을 끌어안고 터진다.
func _last_scene() -> void:
	var at := Vector2(700.0, 1220.0)
	for far: float in [420.0, 60.0]:
		await _open_dark(at, Vector2(900.0, 820.0))
		await _wait(0.7)
		await _tap("attack")
		if far < 100.0:
			GameState.player_hp = 1
			_hp_was = 1
		var b: DecoyBoss = _boss()
		b.hp = 1
		b.take_damage(2)
		_put(at + Vector2(far, 0.0))
		var hp: int = GameState.player_hp
		_expect("체력이 다해도 바로 멈추지 않는다", b.act == DecoyBoss.Act.LAST and not b.dead)
		var t0: float = _t
		await _until(func() -> bool: return _d().part == DecoyStage.Part.OVER, 5.0)
		var off: float = absf(b.spot.x - at.x) if is_instance_valid(b) else INF
		_expect("실루엣을 끌어안고 터진다", off < 30.0, "%.1f초, 실루엣에서 %d" % [_t - t0, int(off)])
		if far > 100.0:
			_expect("벗어나면 다치지 않는다", GameState.player_hp == hp)
		else:
			_expect("못 벗어나도 쓰러지지는 않는다", GameState.player_hp == 1 and not _d().falling, "체력 %d" % GameState.player_hp)
		await _wait(0.3)
		Engine.time_scale = 1.0
	await _open_dark(at, Vector2(900.0, 820.0))
	_boss().hp = 1
	_boss().take_damage(2)
	await _until(func() -> bool: return _d().part == DecoyStage.Part.OVER, 5.0)
	_expect("하트가 남았으면 하나만 잃는다", GameState.player_hp == DecoyTrial.HEARTS - 1, "체력 %d" % GameState.player_hp)
	Engine.time_scale = 1.0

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
var _ring_was: int = -1              # 지금 보고 있는 고리(LOCK, HOP, HUG 가운데 하나)
var _seen_lock: float = 0.0          # 그 고리가 좁혀지기 시작한 뒤로 흐른 시간
var _slow: float = 0.25              # 고리를 보고 움직이기까지 걸리는 시간
var _way: int = 0
var _rolled: bool = false
var _wound_up: bool = false          # 아는 봇이 전선 쪽으로 버릇을 들이는 중인가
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
		for i in 6:
			await _shoot("8_blast_%d" % i)
			await _wait(0.10)
		await _wait(1.0)
		Engine.time_scale = 1.0
		await _shoot("9_lights")
	var lit: Array = _slams.filter(func(s: Array) -> bool: return not s[3])
	var dark: Array = _slams.filter(func(s: Array) -> bool: return s[3])
	var read: Array = dark.filter(func(s: Array) -> bool: return s[5])
	var used: Array = _d().traps.filter(func(t: DecoyTrap) -> bool: return t.spent).map(_name_of)
	_note("끝. %s, %.1f초, 쓰러진 횟수 %d, 맞은 횟수 %d, 밝을 때 %d번, 어두울 때 %d번(짚은 자리 %d번, 맞음 %d번), 처박힌 횟수 %d (%s), 쏜 횟수 %d, 보스가 노리지 않은 가장 긴 시간 %.1f초" % [
		"이김" if won else "못 이김", _t, _d().falls, _hits, lit.size(), dark.size(), read.size(), read.filter(func(s: Array) -> bool: return s[2]).size(),
		_d()._crashes, ", ".join(used), _p().shots_fired, _calm_most])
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
	var locked: bool = b.act == DecoyBoss.Act.LOCK
	await _pick("1_first", locked and b.act_t < 0.30)
	await _pick("2_cut", d._dark_t >= 0.10)
	await _pick("2b_dark_ring", d.part == DecoyStage.Part.DARK and locked and b.act_t < 0.32)
	await _pick("3_moved", d._dark_t > 2.0 and b.act != DecoyBoss.Act.STUCK and not d._streak.is_empty() and float(d._streak[2]) > 0.10
		and (d._streak[0] as Vector2).distance_to(d._streak[1]) > 200.0)
	# 버릇
	await _pick("5a_guess", b.act == DecoyBoss.Act.TRACK and b.guess != Vector2.INF and b.act_t < 0.10)
	await _pick("5b_guess_lock", locked and b.guess != Vector2.INF and b.act_t < 0.34)
	await _pick("5c_first_hit", b.act == DecoyBoss.Act.HOP and b.act_t < DecoyBoss.HOP_T - 0.05)
	await _pick("5d_hop", b.act == DecoyBoss.Act.HOP and b.act_t < DecoyBoss.HOP_T * 0.45)
	await _pick("5e_fooled", b.act == DecoyBoss.Act.DWELL and b._fooled and b.act_t < 0.95 and _once.has("5d_hop"))
	# 처박힌 함정마다 셋
	if b.act == DecoyBoss.Act.STUCK:
		for t in d.traps:
			if t.burning() and t._prey != null:
				var key: String = "4_%s_" % ["vent", "deck", "wire"][t.kind]
				await _pick(key + "a", b.act_t < DecoyBoss.STUCK_T - 0.05)
				await _pick(key + "b", b.act_t < DecoyBoss.STUCK_T - 0.45)
				await _pick(key + "c", b.act_t < 0.9)
	# 다시 환해진 동안
	if d.part == DecoyStage.Part.FLARE:
		await _pick("6_flare_%d" % b.quick, locked and b.act_t < 0.28)
	# 끝
	await _pick("7a_reel", b.act == DecoyBoss.Act.LAST and b.act_t < DecoyBoss.LAST_T - 0.2)
	await _pick("7b_come", b.act == DecoyBoss.Act.LAST and b.act_t < 0.25)
	await _pick("7c_hug", b.act == DecoyBoss.Act.HUG and b.act_t < 0.5)
	await _pick("7d_hug", b.act == DecoyBoss.Act.HUG and b.act_t < 0.06)

func _pick(tag: String, now: bool) -> void:
	if now and not _once.has(tag):
		_once[tag] = true
		await _shoot(tag)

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
	# 고리가 좁혀지기 시작할 때마다 사람만큼 늦게 알아차린다. 끝의 큰 고리는 보스가 비틀거릴 때부터 보인다.
	var ring: int = b.act if b.act in [DecoyBoss.Act.LOCK, DecoyBoss.Act.HOP, DecoyBoss.Act.LAST, DecoyBoss.Act.HUG] else -1
	if ring != _ring_was:
		_ring_was = ring
		_seen_lock = 0.0
		_way = 0
		_rolled = false
		_slow = _rng.randf_range(0.24, 0.50) if kind == "careless" else _rng.randf_range(0.18, 0.34)
	if ring >= 0:
		_seen_lock += 1.0 / 60.0
	var gap: Vector2 = p.global_position - b.spot
	var reach: float = DecoyBoss.BLAST if ring in [DecoyBoss.Act.LAST, DecoyBoss.Act.HUG] else RING
	if ring >= 0 and _seen_lock > _slow and gap.length() < reach + 26.0:
		_escape(p, b, gap, reach, kind)
	elif kind == "careless":
		_careless(p, b)
	elif b.hp <= 0:
		_press("attack", false)                # 끝났다. 더 쏘지 않고 넓은 쪽으로 뛰어 둔다
		_walk(-1 if b.spot.x > _stage._world_size.x * 0.5 else 1)
	else:
		_knowing(p, b)
	_mind_wire(p)

func _escape(p: Player, b: DecoyBoss, gap: Vector2, reach: float, kind: String) -> void:
	_press("attack", false)
	if kind == "knowing" and reach == RING and gap.y > -40.0 and _on_deck(p):
		_walk(0)
		if not _rolled:
			_rolled = true
			_poke("move_down")                 # 데크에서는 곧장 뛰어내린다. 바로 밑의 발판에 내려서 위로 쏜다
		return
	if _way == 0:
		_way = _way_out(p, b, gap, reach, kind)
	_walk(_way)
	var need: float = reach + 14.0 - gap.x * float(_way)
	if not _rolled and need > Player.SPEED * (b.act_t - 0.03) and p.dash_cd <= 0.0 and signf(float(p.facing)) == float(_way) and _wire_ahead(p, _way) > 190.0:
		_rolled = true
		_poke("dash")

func _on_deck(p: Player) -> bool:
	var t: DecoyTrap = _d().traps[2 if p.global_position.x < 1100.0 else 3]
	return p.is_on_floor() and absf(p.global_position.x - t.position.x) < 150.0 and absf(p.global_position.y - (t.position.y - 12.0)) < 8.0

# 어느 쪽으로 빠질까. 벽이나 전선에 막히는 쪽은 버린다. 아는 봇은 짚은 쪽의 반대로 가고, 버릇을 들이는 중이면 전선 쪽으로 간다.
func _way_out(p: Player, b: DecoyBoss, gap: Vector2, reach: float, kind: String) -> int:
	var way: int = 1 if gap.x >= 0.0 else -1
	if kind == "knowing":
		if b.guess != Vector2.INF:
			way = -1 if b.guess.x > b.spot.x else 1
		elif _wound_up:
			way = 1 if p.global_position.x < 1100.0 else -1
	for i in 2:
		var need: float = reach + 20.0 - gap.x * float(way)
		var wall: float = p.global_position.x - 50.0 if way < 0 else _stage._world_size.x - 50.0 - p.global_position.x
		if wall >= need and _wire_ahead(p, way) >= need:
			break
		way = -way
	return way

# 그쪽으로 걸을 때 바닥의 전선까지 남은 거리. 발판 위에 있거나 전선이 꺼졌으면 INF 다.
func _wire_ahead(p: Player, way: int) -> float:
	var t: DecoyTrap = _d().traps[4]
	if not t.live() or p.global_position.y < t.position.y - 70.0:
		return INF
	var far: float = (t.position.x - p.global_position.x) * float(way)
	return INF if far < 0.0 else far - 58.0

# 걷다가 전선 앞에 닿으면 뛰어넘는다.
func _mind_wire(p: Player) -> void:
	var way: int = int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left"))
	if way != 0 and p.is_on_floor() and _wire_ahead(p, way) < 26.0:
		_poke("jump")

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

# 처박혔거나 잘못 짚어 박혀 있는 보스는 쏜다. 아니면 남은 함정 가운데 가까운 것으로 가서 꾄다. 가는 동안에는 쏘지 않는다. 쏘면 보스가 따라온다.
func _knowing(p: Player, b: DecoyBoss) -> void:
	_wound_up = false
	var lit: bool = _d().part != DecoyStage.Part.DARK
	if b.act == DecoyBoss.Act.STUCK or (b.act == DecoyBoss.Act.DWELL and (lit or b.act_t > 0.5)):
		_unload(p, b)
		return
	if _d().part == DecoyStage.Part.FLARE:
		_careless(p, b)
		return
	var goal: DecoyTrap = null
	var best: float = INF
	for t in _d().traps:
		var far: float = absf(t.position.x - p.global_position.x) + 1.6 * absf(t.position.y - p.global_position.y)
		if t.spent or (t.kind != DecoyTrap.Kind.VENT and lit) or (t.kind == DecoyTrap.Kind.WIRE and not b.reads):
			continue
		if far < best:
			best = far
			goal = t
	if goal == null:
		_careless(p, b)
	elif goal.kind == DecoyTrap.Kind.WIRE:
		_wind_up(p, b, goal)
	else:
		var there: bool = _travel(p, goal.position + Vector2(0.0, -14.0))
		_press("attack", there and b.act != DecoyBoss.Act.LOCK)
		if there:
			_face(b.global_position.x)

# 멈춰 있는 보스를 쏜다. 멀거나 바로 위에 있어 겨눌 수 없으면 겨눌 수 있는 데로 옮긴다.
func _unload(p: Player, b: DecoyBoss) -> void:
	var off: float = p.global_position.x - b.global_position.x
	_press("attack", _d()._aim.held)
	if b.global_position.distance_to(p.global_position) > 430.0:
		_walk(-1 if off > 0.0 else 1)
	elif _d()._aim.held or absf(off) > 200.0:
		_face(b.global_position.x)
	else:
		_walk(1 if off > 0.0 else -1)

# 가운데 전선 쪽으로 버릇을 들인다. 그쪽으로 두 번 피하고, 짚은 자리가 전선 위에 오게 서서 쏜 다음 거꾸로 피한다.
func _wind_up(p: Player, b: DecoyBoss, wire: DecoyTrap) -> void:
	var side: int = 1 if p.global_position.x < wire.position.x else -1       # 전선이 있는 쪽
	var room: float = absf(wire.position.x - p.global_position.x)
	var x: float = p.global_position.x
	if b.lean() == side:
		x = wire.position.x - b.far * float(side)
	else:
		_wound_up = true
		if b.ways.is_empty() and room < 470.0:
			x = wire.position.x - 520.0 * float(side)
	var there: bool = _travel(p, Vector2(x, 1206.0)) if p.global_position.y < 1180.0 or absf(x - p.global_position.x) > 14.0 else true
	_press("attack", there and b.act != DecoyBoss.Act.LOCK)
	if there:
		_walk(0)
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
	return s.hall as DecoyStage if s != null else null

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
	_expect("메인 메뉴로 나간다", title and Trial.live == null and not StageHall.on and not LightsOut.on and LightsOut.dark == 0.0 and not get_tree().paused)
	_expect("도감과 저장이 들어오기 전으로 돌아왔다", GameState.seen_enemies == ["patrol"] and not GameState.persist_blocked and not GameState.playground_active, str(GameState.seen_enemies))
	print("[DECOY] %s" % ("DONE" if _bad == 0 else "%d FAIL" % _bad))
	get_tree().quit()
