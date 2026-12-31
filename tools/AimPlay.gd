extends Node

# 총구를 겨눠 주는 시험판을 사람처럼 해 보는 하니스(tools/aim_play.py 가 부른다).
#
# 환경 변수
#   AIM_MODE    walker   앞만 보고 쏘며 걷는 사람. 조준은 켠다
#               dodger   뛰고 피하며 쏘는 사람. 조준은 켠다
#               novice   뛰고 피하지만 늦고 자주 놓치는 사람. 조준은 켠다
#               camper   멀찍이 서서 하나씩 쏘고, 앞이 비어야 나아가는 사람. 조준은 켠다
#               level    같은 사람이 조준을 끄고 한다. 총알이 똑바로만 나가므로 적과 높이를 맞춰 뛴다
#               rules    규칙을 하나씩 떼어 본다
#               cards    첫 화면(Main)에서 시작 카드, 세 방, 끝 카드, 나가기까지 지나가 본다. EOY_TRY=aim 과 함께 준다
#               quit     놀이 중에 멈춤 메뉴에서 바로 나가 본다. EOY_TRY=aim 과 함께 준다
#   AIM_SEED    봇이 고르는 스킬과 망설이는 정도를 바꾸는 씨앗
#   AIM_ROOM    1, 2, 3 이면 그 방 하나만 한다
#   AIM_FLIP    프레임. 그때 조준을 켜고 끈다(화면을 찍을 때)
#   AIM_SKILLS  multishot3,glide3 처럼 적으면 그 스킬을 들고 시작하고, 레벨이 올라도 새로 고르지 않는다. none 이면 아무것도 고르지 않는다
#   AIM_LIGHT   1 이면 쏘는 동안 발이 느려지지 않는다. 본편의 감속이 이 판에서 얼마나 값을 하는지 볼 때 쓴다
#   AIM_PLAIN   1 이면 적과 보상을 본편의 것으로 둔다. 적을 늘리지 않고 조준만 들이면 어떻게 되는지 볼 때 쓴다
#   AIM_TALK    1 이면 적과 총알에 일어난 일까지 적는다
#   AIM_OUT     그림을 둘 폴더. 비우면 그림 없이 돈다
#   AIM_FILM    처음,끝,간격(프레임). 그 사이를 일정한 간격으로 찍는다
#   SHOT_TOUCH  1 이면 폰에서 보이는 대로

const LIMIT: float = 420.0
const REACT: float = 0.22              # 본 것에 손이 따라오는 데 걸리는 시간. 여기에 0.10초까지 더 늦는다
const MISS: float = 0.10               # 날아오는 것을 알아채지 못하는 몫
const SLOW: float = 0.36               # 서툰 사람의 것
const BLIND: float = 0.35
const FULL: float = 240.0              # 요원의 걸음
const GIVE_UP: float = 5.0             # 한 적에게 이만큼 쓰면 두고 간다

var _t: float = 0.0
var _frame: int = 0
var _mode: String = OS.get_environment("AIM_MODE")
var _talk: bool = OS.get_environment("AIM_TALK") == "1"
var _out: String = OS.get_environment("AIM_OUT")
var _film: PackedStringArray = OS.get_environment("AIM_FILM").split(",", false)
var _stage: Stage = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _bad: int = 0
var _hits: int = 0
var _hp_was: int = 0
var _crowd: Array = []                 # 물리 프레임마다 화면 안에 살아 있던 적의 수
var _rows: Array = []                  # 방마다 잰 것
var _why: Dictionary = {}              # 무엇에 맞았는가
var _picked: Array = []
var _said: Array = []                  # 놀이 중에 뜬 VEIL 의 말
var _heard: Dictionary = {}
var _seen: Dictionary = {}             # 무엇을 언제부터 알아챘는가
var _timing: Dictionary = {}           # 총알마다 몇 초 앞에서 뛰는가
var _spent: Dictionary = {}            # 적마다 쓴 시간
var _habit: float = 0.0                # 사람마다 다른 버릇(-1~1). 적 앞에서 멈추는 거리와 뛰는 거리가 달라진다
var _whim: Dictionary = {}             # 적마다 다른 것(-1~1). 같은 사람도 늘 같은 자리에서 뛰지는 않는다
var _wait_for: int = 0                 # 방에 들어서서 발을 떼기까지 남은 프레임
var _lag: int = 0                      # 누르던 대로 두는 남은 프레임. 사람의 손은 가끔 한 박자 늦는다
var _held: Dictionary = {}             # 누르고 있는 단추와 남은 프레임
var _leap: Enemy = null                # 뛰어넘고 있는 방패병
var _leap_t: float = 0.0
var _cross: int = 0                    # 뛰어넘는 쪽
var _hop_cd: float = 0.0
var _turn_t: float = 0.0
var _still: int = 0                    # 바닥에 가만히 서 있던 프레임
var _alive: int = 0
var _jumps: int = 0
var _dashes: int = 0
var _shots_was: int = 0
var _moving_shots: int = 0             # 달리거나 떠 있는 동안 쏜 횟수
var _up: bool = false
var _dashing: bool = false
var _guards: Dictionary = {}           # 방패병마다 [남은 체력, 지금 맞으면 어디로 맞는 것인가]
var _through: Dictionary = {}          # 방패병을 어디로 맞혔는가

func _ready() -> void:
	GameState.persist_blocked = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null
	if OS.get_environment("SHOT_TOUCH") == "1":
		OrientationGuard.set("_touch_cached", 1)
	_rng.seed = 9000 + 77 * int(OS.get_environment("AIM_SEED"))
	_habit = _rng.randf_range(-1.0, 1.0)
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	match _mode:
		"rules":
			_rules.call_deferred()
		"cards":
			_cards.call_deferred()
		"quit":
			_quit.call_deferred()
		_:
			_play.call_deferred()

func _p() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func _a() -> AimStage:
	return AimStage.live

func _note(what: String) -> void:
	var p := _p()
	print("[AIM] %6.2f x=%4d y=%4d %s" % [_t, int(p.global_position.x) if p != null else -1, int(p.global_position.y) if p != null else -1, what])

func _expect(what: String, ok: bool, extra: String = "") -> void:
	_bad += 0 if ok else 1
	print("[AIM] %s %s %s" % ["PASS" if ok else "FAIL", what, extra])

func _shoot(tag: String) -> void:
	if _out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var pic: Image = get_viewport().get_texture().get_image()
	pic.save_png("%s/%s.png" % [_out, tag])
	if _p() != null:      # 요원이 그림의 어디에 있는가. 도구가 둘레만 오려 낼 때 쓴다
		var at: Vector2 = _p().get_global_transform_with_canvas().origin * (float(pic.get_width()) / get_viewport().get_visible_rect().size.x)
		print("[AIM-AT] %s %d %d" % [tag, int(at.x), int(at.y)])

# 지금 AimRun 이 가리키는 방을 연다.
func _boot() -> void:
	_free_hands()
	if is_instance_valid(_stage):
		_stage.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	GameState.bot_headless = true
	seed(20261225 + AimRun.at + 10 * int(OS.get_environment("AIM_SEED")))
	_stage = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
	_stage.process_mode = Node.PROCESS_MODE_PAUSABLE       # 이 도구는 세계가 멈춰도 돈다. 물려받게 두면 멈춘 세계가 계속 움직인다
	add_child(_stage)
	await get_tree().physics_frame
	_hp_was = GameState.player_hp
	_seen.clear()
	_spent.clear()
	_leap = null
	_hop_cd = 0.0
	_turn_t = 0.0
	_wait_for = _rng.randi_range(0, 40)
	_lag = 0

# ─── 한 판 ───

func _play() -> void:
	AimRun.start(_mode != "level")
	if OS.get_environment("AIM_PLAIN") == "1":
		MapData.dress = _plain
	var only: int = int(OS.get_environment("AIM_ROOM"))
	for one: String in _kit():
		GameState.skills[one.left(-1)] = one.right(1).to_int()
	if only > 0:
		AimRun.enter(only - 1)
	await _boot()
	var from: Dictionary = {}
	while _t < LIMIT:
		if from.is_empty():
			from = {"t": _t, "hits": _hits, "falls": _falls(), "crowd": _crowd.size(), "tally": _tally(), "still": _still, "alive": _alive, "jumps": _jumps, "dashes": _dashes, "ran": _moving_shots}
		var want: String = AimRun.want
		AimRun.want = ""
		if want == "again":
			_note("다시 섬")
			await _boot()
			continue
		if want != "":
			_close_row(from)
			from = {}
			if want == "end" or only > 0:
				break
			await _boot()
			continue
		_think()
		await _tick()
	_free_hands()
	_report()
	get_tree().quit()

func _plain(rid: String, seg: int, data: Dictionary) -> Dictionary:
	var out: Dictionary = AimRooms.dress(rid, seg, data)
	for k: String in ["enemies", "ambushes", "rewards"]:
		out[k] = data.get(k, [] if k == "ambushes" else {})
	return out

func _tally() -> Dictionary:
	return (AimRun.tally[1 if AimRun.on else 0] as Dictionary).duplicate()

func _falls() -> int:
	return int(AimRun.tally[0]["falls"]) + int(AimRun.tally[1]["falls"])

func _close_row(from: Dictionary) -> void:
	var t: Dictionary = _tally()
	var was: Dictionary = from["tally"]
	var many: Array = _crowd.slice(int(from["crowd"]))
	var busy: int = 0
	var most: int = 0
	var total: int = 0
	for n: int in many:
		total += n
		most = maxi(most, n)
		busy += 1 if n >= 3 else 0
	var shots: int = int(t["shots"]) - int(was["shots"])
	_rows.append({"secs": _t - float(from["t"]), "hits": _hits - int(from["hits"]), "falls": _falls() - int(from["falls"]),
		"kills": int(t["kills"]) - int(was["kills"]), "shots": shots, "landed": int(t["landed"]) - int(was["landed"]),
		"mean": float(total) / maxf(float(many.size()), 1.0), "most": most, "busy": float(busy) / maxf(float(many.size()), 1.0),
		"still": float(_still - int(from["still"])) / maxf(float(_alive - int(from["alive"])), 1.0), "jumps": _jumps - int(from["jumps"]),
		"dashes": _dashes - int(from["dashes"]), "ran": _moving_shots - int(from["ran"])})

func _report() -> void:
	for i in _rows.size():
		var r: Dictionary = _rows[i]
		print("[AIM] 방%d %.1f초, 맞음 %d, 쓰러짐 %d, 처치 %d, 사격 %d, 맞힘 %d, 화면의 적 평균 %.1f 많을 때 %d, 셋 이상 %d%%, 서 있음 %d%%, 점프 %d, 대시 %d, 움직이며 쏨 %d" % [i + 1,
			r["secs"], r["hits"], r["falls"], r["kills"], r["shots"], r["landed"], r["mean"], r["most"], int(100.0 * float(r["busy"])),
			int(100.0 * float(r["still"])), r["jumps"], r["dashes"], r["ran"]])
	print("[AIM] 맞은 까닭 %s" % str(_why))
	print("[AIM] 방패병을 맞힌 곳 %s" % str(_through))
	print("[AIM] 고른 스킬 %s, 레벨 %d" % [str(_picked), GameState.player_level])
	print("[AIM] VEIL 의 말 %d: %s" % [_said.size(), str(_said)])
	print("[AIM] DONE")

# 한 물리 프레임 나아가며 달라진 것을 적는다.
func _tick() -> void:
	await get_tree().physics_frame
	_t += 1.0 / 60.0
	_frame += 1
	_ease_hands()
	if _film.size() == 3 and _out != "" and _frame >= int(_film[0]) and _frame <= int(_film[1]) and (_frame - int(_film[0])) % maxi(int(_film[2]), 1) == 0:
		await _shoot("f%05d" % _frame)
	if _frame == int(OS.get_environment("AIM_FLIP")) and _a() != null:
		_a().flip()
	if not is_instance_valid(_stage) or _p() == null:
		return
	if _stage.levelup_overlay != null and get_tree().paused:
		_pick()
	if GameState.player_hp < _hp_was:
		_hits += 1
		var what: String = _guess()
		_why[what] = int(_why.get(what, 0)) + 1
		_note("맞음(%s)" % what)
		if _talk:
			for e in _living():
				if absf(e.global_position.x - _p().global_position.x) < 260.0:
					var st: Variant = e.behavior.get("state")
					_note("  %s (%d,%d) 보는 쪽 %d 상태 %s" % [e.behavior.id, int(e.global_position.x), int(e.global_position.y), e.dir, str(st)])
			_note("  내 속도 %s, 보는 쪽 %d, 뛰어넘는 중 %s %.2f" % [str(_p().velocity.round()), _p().facing, str(_leap != null), _leap_t])
		# 쓰러뜨리지 않고 센다. 셋째로 맞을 때마다 다시 세우면, 늘 같은 자리에서 맞는 사람은 방의 뒤쪽을 한 번도 못 본다.
		if _mode in ["walker", "dodger", "novice", "camper", "level"]:
			GameState.player_hp = GameState.effective_max_hp()
	_hp_was = GameState.player_hp
	var n: int = 0
	for e in _living():
		n += 1 if e.on_screen() else 0
	_crowd.append(n)
	_watch_feet(_p())
	_watch_guards(_p())
	if is_instance_valid(_stage.subtitles._talk):
		for c in _stage.subtitles._talk.get_children():
			if c is TalkLine and not _heard.has(c.get_instance_id()):
				_heard[c.get_instance_id()] = true
				_said.append(str(c.get("_raw")))
				if _talk:
					_note("VEIL: %s" % str(c.get("_raw")))

# 얼마나 움직이며 싸우는가.
func _watch_feet(p: Player) -> void:
	var up: bool = not p.is_on_floor()
	_alive += 1
	_still += 1 if not up and absf(p.velocity.x) < 30.0 else 0
	_jumps += 1 if p.velocity.y < -400.0 and not _up else 0
	_up = p.velocity.y < -400.0
	_dashes += 1 if p.dash_timer > 0.0 and not _dashing else 0
	_dashing = p.dash_timer > 0.0
	if p.shots_fired != _shots_was:
		_shots_was = p.shots_fired
		_moving_shots += 1 if up or absf(p.velocity.x) > 90.0 else 0

# 방패병을 위에서 맞히는지, 등이나 열린 앞으로 맞히는지.
func _watch_guards(p: Player) -> void:
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or not e.behavior is ShieldBehavior:
			continue
		var was: Array = _guards.get(e, [e.hp, ""])
		if e.hp < int(was[0]):
			_through[was[1]] = int(_through.get(was[1], 0)) + 1
			if _talk:
				_note("방패병을 맞힘(%s), 남은 체력 %d" % [was[1], e.hp])
		var front: bool = float(e.dir) * (e.global_position.x - p.global_position.x) < 0.0
		_guards[e] = [e.hp, "등" if not front else "열린 앞" if (e.behavior as ShieldBehavior).state == ShieldBehavior.State.OPEN else "위"]

func _kit() -> PackedStringArray:
	var said: String = OS.get_environment("AIM_SKILLS")
	return PackedStringArray() if said == "none" else said.split(",", false)

# 카드 셋 가운데 하나를 고른다. 씨앗마다 다른 것을 고른다.
func _pick() -> void:
	if OS.get_environment("AIM_SKILLS") != "":
		LevelUpOverlay._finish(_stage.levelup_overlay, "", _stage._on_levelup_picked)
		return
	var cards: Array = SkillSystem.roll_choices(GameState.skills, 3, GameState.current_route_id)
	var c: Dictionary = cards[_rng.randi() % cards.size()]
	_picked.append("%s%d" % [c["id"], c["tier"]])
	LevelUpOverlay._finish(_stage.levelup_overlay, str(c["id"]), _stage._on_levelup_picked)      # 단추를 누른 것과 같은 길로 닫는다

# 방금 무엇에 맞았는지 둘레를 보고 짐작한다.
func _guess() -> String:
	var at: Vector2 = _p().global_position + Vector2(0.0, -26.0)
	var best: float = 170.0
	var what: String = "모름"
	for n in get_tree().get_nodes_in_group("enemy_bullet") + get_tree().get_nodes_in_group("bomb") + get_tree().get_nodes_in_group("enemy_grenade"):
		var d: float = (n as Node2D).global_position.distance_to(at)
		if d < best:
			best = d
			what = "총알" if n is EnemyBullet else ("폭탄" if n is Bomb else "유탄")
	for e in _living():
		var d: float = (e.global_position + Vector2(0.0, 0.0 if e.behavior.flies else -26.0)).distance_to(at)
		if d < minf(best, 70.0):
			best = d
			what = "몸(%s)" % e.behavior.id
	return what

# ─── 보는 것 ───

func _living() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e != null and not e.dead and not e.harmless and not e.is_queued_for_deletion():
			out.append(e)
	return out

# 사람은 본 것에 바로 손이 나가지 않고, 가끔은 못 본다.
func _noticed(n: Object, sure: bool = false) -> bool:
	var id: int = n.get_instance_id()
	if not _seen.has(id):
		var raw: bool = _mode == "novice"
		_seen[id] = INF if not sure and _rng.randf() < (BLIND if raw else MISS) else _t + (SLOW if raw else REACT) + _rng.randf() * 0.10
		_timing[id] = _rng.randf_range(0.16, 0.36)
	return _t >= float(_seen[id])

func _about(e: Enemy, mid: float, spread: float) -> float:
	var id: int = e.get_instance_id()
	if not _whim.has(id):
		_whim[id] = _rng.randf_range(-1.0, 1.0)
	return mid + spread * (0.5 * _habit + float(_whim[id]))

func _body(e: Enemy) -> Vector2:
	return e.global_position + (Vector2.ZERO if e.behavior.flies else Vector2(0.0, -26.0))

func _clear(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, 1)
	return _stage.get_world_2d().direct_space_state.intersect_ray(q).is_empty()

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

# 눌렀다 떼는 단추. 세 프레임 누르고 있다가 뗀다. 같은 프레임에 떼고 다시 누르면 게임이 새로 누른 것으로 치지 않는다.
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

# ─── 세 사람 ───

func _think() -> void:
	var p := _p()
	if p == null or _a() == null or _a().falling or _stage.goal_reached or get_tree().paused:
		_free_hands()
		return
	_hop_cd = maxf(0.0, _hop_cd - 1.0 / 60.0)
	if _wait_for > 0:
		_wait_for -= 1
		return
	if _mode == "walker":
		_walk(1)
		_press("attack", true)
		return
	if _lag > 0:
		_lag -= 1
		return
	if _rng.randf() < 1.0 / 150.0:
		_lag = _rng.randi_range(10, 30) if _mode == "novice" else _rng.randi_range(6, 18)
	if OS.get_environment("AIM_LIGHT") == "1":
		p.fire_slow_t = 0.0
	var way: int = _aim_and_go(p)
	way = _dodge(p, way)
	_walk(way)

# 어디로 가며 무엇을 쏠지 고른다. 가는 쪽을 돌려준다.
func _aim_and_go(p: Player) -> int:
	var feet: Vector2 = p.global_position
	var on_floor: bool = p.is_on_floor()
	var muzzle: Vector2 = feet + Vector2(0.0, -31.0)
	var tgt: Enemy = _a().eye.target if AimRun.on else _level_with(p, muzzle)
	_press("attack", tgt != null and not _held.has("attack"))
	if tgt != null:
		_spent[tgt.get_instance_id()] = float(_spent.get(tgt.get_instance_id(), 0.0)) + 1.0 / 60.0
	# 방패병은 뛰어넘어 등을 잡는다
	if _leap != null:
		return _over(p)
	var way: int = 1
	var near: Enemy = null            # 앞을 막은 적
	var high: Enemy = null            # 뛰어야 맞는 적
	var back: Enemy = null            # 등 뒤에서 쫓아오는 적
	for e in _living():
		var d: Vector2 = e.global_position - feet
		if absf(d.x) > 440.0 or float(_spent.get(e.get_instance_id(), 0.0)) > GIVE_UP:
			continue
		if not e.behavior.flies and absf(d.y) < 40.0:
			if d.x > 0.0 and (near == null or e.global_position.x < near.global_position.x):
				near = e
			elif d.x < -20.0 and d.x > -400.0 and e.senses.engaged() and (back == null or e.global_position.x > back.global_position.x):
				back = e
		elif d.x > 20.0 and (high == null or absf(d.x) < absf(high.global_position.x - feet.x)):
			high = e
	if near != null and near.behavior is ShieldBehavior and on_floor and _noticed(near, true):
		var gap: float = near.global_position.x - feet.x
		if gap < _about(near, 195.0, 35.0) and near.dir < 0 and (near.behavior as ShieldBehavior).state != ShieldBehavior.State.OPEN:
			_leap = near
			_leap_t = 0.0
			_cross = 1
			_poke("jump")
			return 1
	if _mode == "camper" and near != null and near.on_screen() and not (near.behavior is ShieldBehavior and near.global_position.x - feet.x > 230.0):
		way = 0
	elif near != null and not (near.behavior is ShieldBehavior):
		var gap: float = near.global_position.x - feet.x
		way = -1 if gap < 95.0 else (0 if gap < _about(near, 180.0, 45.0) else 1)
		_spent[near.get_instance_id()] = float(_spent.get(near.get_instance_id(), 0.0)) + 1.0 / 60.0
	# 앞에 쏠 것이 없으면 돌아서서 쫓아오는 적을 쏜다
	if back != null and (near == null or tgt == null) and _leap == null:
		_spent[back.get_instance_id()] = float(_spent.get(back.get_instance_id(), 0.0)) + 1.0 / 60.0
		return -1 if p.facing > 0 else 0
	# 바닥에서 안 맞는 적은 뛰어서 줄을 연다
	if high != null and tgt == null:
		var d: Vector2 = high.global_position - feet
		_spent[high.get_instance_id()] = float(_spent.get(high.get_instance_id(), 0.0)) + 1.0 / 60.0
		var want: float = -d.y - (31.0 if high.behavior.flies else 0.0)       # 총구가 그 적의 몸과 나란해지려면 올라야 하는 높이
		if AimRun.on:
			if on_floor and _hop_cd <= 0.0 and d.x < 380.0 and want > 30.0:
				_poke("jump")
				_hop_cd = 0.9
			if _mode == "camper" and d.x < 380.0:
				way = 0
		elif want > 30.0 and d.x < 440.0:
			way = 1 if d.x > 300.0 else (0 if d.x > 130.0 else -1)
			if on_floor and _hop_cd <= 0.0:
				_poke("jump")
				_hop_cd = 0.8
			elif not on_floor and p.velocity.y > -60.0 and want > 92.0 and p.jumps_used < 2:
				_poke("jump")
	return 0 if _mode == "camper" and tgt != null and _leap == null else way

# 조준을 껐을 때 지금 쏘면 맞을 적. 총알이 똑바로 나가므로 높이가 맞아야 한다.
func _level_with(p: Player, muzzle: Vector2) -> Enemy:
	var best: float = 480.0
	var out: Enemy = null
	for e in _living():
		var at: Vector2 = _body(e)
		var dx: float = (at.x - muzzle.x) * float(p.facing)
		if dx < 8.0 or dx > best or absf(at.y - muzzle.y) > 24.0:
			continue
		var s := e.behavior as ShieldBehavior
		if s != null and p.facing * e.dir < 0 and s.state != ShieldBehavior.State.OPEN:
			continue
		if not _clear(muzzle, Vector2(at.x, muzzle.y)):
			continue
		best = dx
		out = e
	return out

# 방패병을 뛰어넘는다. 등을 보였거나 앞이 열렸으면 돌아서서 쏘고, 돌아섰으면 다시 뛰어넘는다.
func _over(p: Player) -> int:
	_leap_t += 1.0 / 60.0
	if not is_instance_valid(_leap) or _leap.dead or _leap_t > 5.0 or absf(_leap.global_position.x - p.global_position.x) > 420.0:
		_leap = null
		return 1
	var dx: float = _leap.global_position.x - p.global_position.x
	var side: int = 1 if dx > 0.0 else -1
	var shut: bool = _leap.dir * side < 0 and (_leap.behavior as ShieldBehavior).state != ShieldBehavior.State.OPEN
	if p.is_on_floor():
		_cross = 0
		if shut:
			if absf(dx) < _about(_leap, 195.0, 35.0):
				_poke("jump")
				_cross = side
			return side
		return side if p.facing != side else 0
	if _cross != 0 and dx * float(_cross) > -120.0:
		if p.velocity.y > -90.0 and p.jumps_used < 2 and dx * float(_cross) > -20.0:
			_poke("jump")
		return _cross
	return side if p.facing != side else 0

# 날아오는 것에서 벗어난다. 고른 길을 바꿔야 하면 바꾼 길을 돌려준다.
func _dodge(p: Player, way: int) -> int:
	var feet: Vector2 = p.global_position
	var on_floor: bool = p.is_on_floor()
	for n in get_tree().get_nodes_in_group("enemy_bullet"):
		var b := n as EnemyBullet
		var rel: float = b.global_position.x - feet.x
		var close: float = -(b.velocity.x - p.velocity.x) * signf(rel)
		if close <= 0.0:
			continue
		var tti: float = maxf(absf(rel) - 16.0, 0.0) / close
		var fall: float = 0.0 if on_floor else p.velocity.y * tti + 700.0 * tti * tti
		var y: float = b.global_position.y + b.velocity.y * tti
		var then: float = minf(feet.y + fall, 600.0)
		# 멀리서부터 보고 있다가 가까워지면 뛴다. 뛰는 때는 총알마다 조금씩 어긋난다.
		if not _noticed(b) or tti > float(_timing[b.get_instance_id()]) or y < then - 58.0 or y > then + 6.0:
			continue
		if on_floor:
			_poke("jump")
		elif p.dash_cd <= 0.0:
			_poke("dash")
		elif p.jumps_used < 2:
			_poke("jump")
	for n in get_tree().get_nodes_in_group("bomb"):
		var b := n as Bomb
		var drop: float = maxf(feet.y - 16.0 - b.global_position.y, 0.0)
		var t: float = (-b.velocity.y + sqrt(b.velocity.y * b.velocity.y + 2.0 * Bomb.GRAVITY * drop)) / Bomb.GRAVITY
		way = _sidestep(p, way, b, b.global_position.x + b.velocity.x * t, t, Bomb.RADIUS)
	for n in get_tree().get_nodes_in_group("enemy_grenade"):
		var g := n as EnemyGrenade
		if absf(g.to.y - feet.y) < EnemyGrenade.RADIUS:
			way = _sidestep(p, way, g, g.to.x, EnemyGrenade.FLIGHT - g.elapsed(), EnemyGrenade.RADIUS)
	for e in _living():
		var b := e.behavior as BomberBehavior
		if b != null and b.state == BomberBehavior.State.ARMING and absf(e.global_position.y - feet.y) < 100.0:
			way = _sidestep(p, way, e, e.global_position.x, b.state_timer, BomberBehavior.BLAST_RADIUS)
		var s := e.behavior as SniperBehavior
		if s != null and s.aim_lock_point != Vector2.INF and s.fire_timer < 0.2 and on_floor and _noticed(e, true):
			_poke("jump" if way == 0 else "dash" if p.dash_cd <= 0.0 else "jump")
		var g := e.behavior as PatrolBehavior
		if g != null and (g.state == PatrolBehavior.State.CHARGING or g.winding) and on_floor and absf(e.global_position.x - feet.x) < 170.0 \
				and absf(e.global_position.y - feet.y) < 40.0 and _noticed(e):
			_poke("jump")
	return way

# t 초 뒤에 x 에서 터진다. 가던 길로 벗어나면 그대로 가고, 아니면 대시하거나 멈추거나 돌아선다.
func _sidestep(p: Player, way: int, what: Object, x: float, t: float, r: float) -> int:
	if t > 0.75 or not _noticed(what):
		return way
	var me: float = p.global_position.x
	var need: float = r + 26.0
	if absf(me + FULL * float(way) * t - x) >= need:
		return way
	var ahead: int = way if way != 0 else p.facing
	if p.dash_cd <= 0.0 and absf(me + float(ahead) * (130.0 + FULL * maxf(t - 0.18, 0.0)) - x) >= need:
		_poke("dash")
		return ahead
	for w: int in [1, -1, 0]:
		if absf(me + FULL * float(w) * t - x) >= need:
			return w
	return 1 if me >= x else -1

# ─── 규칙을 하나씩 ───
# 첫째 방을 비워 놓고, 요원과 적을 정한 자리에 세워 본다. 1990~2170 의 발판(윗면 438)과 그 왼쪽의 빈 바닥을 쓴다.

const SPOT: float = 1800.0             # 요원이 서는 바닥

func _rules() -> void:
	var raw: String = var_to_str(MapData.room("route_demolition_zone", 0))
	AimRun.start(true)
	await _boot()
	await _empty()

	# 겨누는 것
	var up: Enemy = await _stand("patrol", Vector2(2014, 428))
	await _place(SPOT, 1)
	_expect("바닥에서 발판 끝의 적을 겨눈다", _a().eye.target == up and _a().eye.angle < -0.5, "%.2f" % _a().eye.angle)
	_expect("팔이 겨눈 쪽을 본다", _p().aim_tilt < -0.4, "%.2f" % _p().aim_tilt)
	await _fire(60)
	await _wait(20)
	_expect("겨눈 총알 두 발에 쓰러진다", not is_instance_valid(up) or up.dead)
	_a().flip()
	up = await _stand("patrol", Vector2(2014, 428))
	await _place(SPOT, 1)
	var straight: Array = await _fire(60)
	await _wait(20)
	_expect("끄면 곧바로 겨누지 않는다", _a().eye.target == null and _p().aim_tilt == 0.0)
	_expect("끄면 총알이 똑바로 나가고 발판 위의 적은 그대로다", straight.size() >= 2 and straight.all(func(a: float) -> bool: return a == 0.0) and up.hp == 2, str(straight))
	_a().flip()
	await _wait(2)
	_expect("다시 켜면 곧바로 겨눈다", _a().eye.target == up)
	await _empty()

	# 겨누지 않는 것
	var back: Enemy = await _stand("patrol", Vector2(1650, 600))
	await _place(SPOT, 1)
	_expect("등 뒤의 적은 겨누지 않는다", _a().eye.target == null)
	await _place(SPOT, -1)
	_expect("돌아서면 겨눈다", _a().eye.target == back)
	await _empty()
	var far: Enemy = await _stand("patrol", Vector2(SPOT + 13.0 + AimEye.REACH + 12.0, 600))
	await _place(SPOT, 1)
	_expect("먼 적은 겨누지 않는다", _a().eye.target == null)
	await _place(SPOT + 24.0, 1)
	_expect("한 걸음 다가서면 겨눈다", _a().eye.target == far)
	await _empty()
	await _stand("patrol", Vector2(2110, 428))
	await _place(1900.0, 1)
	_expect("발판에 가린 적은 겨누지 않는다", _a().eye.target == null)
	await _empty()

	# 다음 적으로 넘어가기
	var first: Enemy = await _stand("bomber", Vector2(2000, 600))
	var next: Enemy = await _stand("patrol", Vector2(2180, 600))
	await _place(SPOT, 1)
	_expect("가까운 적이 먼저다", _a().eye.target == first)
	await _fire(2)
	await _wait(2)
	_expect("총알이 닿기 전에 다음 적으로 넘어간다", is_instance_valid(first) and not first.dead and _a().eye.target == next)
	await _empty()

	# 여러 갈래
	up = await _stand("patrol", Vector2(2014, 428))
	GameState.skills["multishot"] = 1
	await _place(SPOT, 1)
	var fan: Array = await _fire(2)
	fan.sort()
	var mid: float = _a().eye.lean(up)
	_expect("세 갈래의 가운데만 적을 향하고 나머지는 그대로 퍼진다", fan.size() == 3 and absf(fan[1] - mid) < 0.02
		and absf(fan[2] - fan[1] - deg_to_rad(10.0)) < 0.001 and absf(fan[1] - fan[0] - deg_to_rad(10.0)) < 0.001, "%s, 적은 %.2f" % [str(fan), mid])
	GameState.skills.erase("multishot")
	await _empty()

	# 방패병
	var guard: Enemy = await _stand("shield", Vector2(2000, 600))
	await _place(SPOT, 1)
	_expect("방패에 막힐 자리에서는 겨누지 않는다", _a().eye.target == null)
	var landed: int = int(AimRun.tally[1]["landed"])
	await _fire(50)
	await _wait(20)
	_expect("앞에서 쏘면 방패가 막는다", guard.hp == 3 and int(AimRun.tally[1]["landed"]) == landed, str(guard.hp))
	_hang = Vector2(1890, 440)
	await _place(1890.0, 1)
	_expect("뛰어오르면 방패 위로 드러난 머리를 겨눈다", _a().eye.target == guard and _a().eye.angle > AimShield.OVER, "%.2f" % _a().eye.angle)
	await _fire(30)
	await _wait(12)
	_expect("위에서 쏜 총알은 방패를 넘어 맞는다", guard.hp < 3, str(guard.hp))
	_hang = Vector2.INF
	await _empty()
	guard = await _stand("shield", Vector2(2000, 600))
	await _place(2150.0, -1)
	_expect("등 뒤로 돌아가면 겨눈다", _a().eye.target == guard and absf(_a().eye.angle) < 0.2)
	await _fire(30)
	await _wait(12)
	_expect("등을 쏘면 맞는다", guard.hp < 3, str(guard.hp))
	await _empty()
	guard = await _stand("shield", Vector2(2100, 600))
	await _stand("patrol", Vector2(2014, 428))
	(guard.behavior as AimShield).state = ShieldBehavior.State.OPEN
	await _place(SPOT, 1)
	_expect("앞이 열린 방패병을 먼저 겨눈다", _a().eye.target == guard)
	await _empty()
	guard = await _stand("shield", Vector2(2000, 600))
	up = await _stand("patrol", Vector2(2014, 428))
	_hang = Vector2(1890, 440)
	await _place(1890.0, 1)
	_expect("뛰어오른 동안에는 더 가까운 적보다 방패병을 먼저 겨눈다", _a().eye.target == guard and is_finite(_a().eye._cost(up)) and _a().eye._cost(up) < _a().eye._cost(guard),
		"%.0f와 %.0f" % [_a().eye._cost(up), _a().eye._cost(guard)])
	_hang = Vector2.INF
	await _empty()

	# 활강 3단계의 유도
	GameState.skills["glide"] = 3
	var low: Enemy = await _stand("patrol", Vector2(1990, 600))
	_hang = Vector2(1890, 440)
	await _place(1890.0, 1)
	await _fire(30)
	await _wait(16)
	_expect("활강 3단계의 유도가 겨눈 총알을 눕히지 않는다", not is_instance_valid(low) or low.dead or low.hp < 2)
	GameState.skills.erase("glide")
	_hang = Vector2.INF
	await _empty()

	# 쓰러짐
	var was: Array = [GameState.player_level, GameState.player_xp, var_to_str(GameState.skills)]
	GameState.player_level += 1
	GameState.player_xp = 3
	GameState.skills["barrier"] = 1
	GameState.player_hp = 1
	_p().invuln = 0.0
	_p().take_hit(1)
	_expect("쓰러지면 사망 화면 없이 그 방으로 돌아온다", await _until(func() -> bool: return AimRun.want == "again", 240) and AimRun.at == 0)
	_expect("그 방에서 얻은 것은 되돌아가고 체력은 가득 찬다", [GameState.player_level, GameState.player_xp, var_to_str(GameState.skills)] == was
		and GameState.player_hp == GameState.effective_max_hp() and GameState.effective_max_hp() == AimRun.HEARTS, "%s 체력 %d" % [str(was), GameState.player_hp])
	AimRun.want = ""
	await _boot()
	_expect("시간의 빠르기가 돌아왔다", Engine.time_scale == 1.0)
	_expect("방이 새로 섰다", _living().size() >= 10 and not _a().falling)

	# 나가기
	AimRun.close()
	_expect("나가면 본편의 방 자료가 그대로다", var_to_str(MapData.room("route_demolition_zone", 0)) == raw and not StageHall.on and StageHall.play == StageHall.PLAY)
	print("[AIM] %s" % ("DONE" if _bad == 0 else "%d FAIL" % _bad))
	get_tree().quit()

# 방의 적과 나중에 올 무리를 모두 치운다.
func _empty() -> void:
	_a()._late.clear()
	for g: String in ["enemy", "player_bullet", "enemy_bullet", "bomb", "exp_orb"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	GameState.player_hp = GameState.effective_max_hp()
	await _wait(3)

# 적 하나를 세우고, 바닥에 내려앉으면 굳혀 둔다.
func _stand(kind: String, at: Vector2) -> Enemy:
	var before: Array = get_tree().get_nodes_in_group("enemy")
	_a()._put({kind: [{"pos": at, "face": -1, "post": true, "deaf": true}]})
	await _wait(14)
	for n in get_tree().get_nodes_in_group("enemy"):
		if not before.has(n):
			var e := n as Enemy
			e.velocity = Vector2.ZERO
			e.set_physics_process(false)
			return e
	return null

var _hang: Vector2 = Vector2.INF       # 요원을 매달아 두는 자리. INF 면 바닥에 선다

func _place(x: float, face: int) -> void:
	var p := _p()
	p.global_position = Vector2(x, 599.0) if _hang == Vector2.INF else _hang
	p.velocity = Vector2.ZERO
	p.facing = face
	await _wait(12)

# n 프레임 동안 방아쇠를 당기고, 그동안 나간 총알의 각을 돌려준다.
func _fire(n: int) -> Array:
	var out: Array = []
	var told: Dictionary = {}
	_press("attack", true)
	for i in n:
		await _wait(1)
		for b in get_tree().get_nodes_in_group("player_bullet"):
			if not told.has(b.get_instance_id()):
				told[b.get_instance_id()] = true
				out.append((b as Bullet).angle)
	_press("attack", false)
	return out

func _wait(n: int) -> void:
	for i in n:
		if _hang != Vector2.INF:
			_p().global_position = _hang
			_p().velocity = Vector2.ZERO
		await get_tree().physics_frame

func _until(ok: Callable, most: int) -> bool:
	for i in most:
		if ok.call():
			return true
		await get_tree().process_frame
	return false

# ─── 카드 ───
# 첫 화면에서 시작 카드, 세 방, 끝 카드, 조준을 끄고 다시 하기, 나가기까지 사람이 누르는 대로 지나간다.

func _key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _card_up() -> bool:
	return Trial.live != null and Trial.live._card != null

func _chosen() -> String:
	var b := get_viewport().gui_get_focus_owner() as Button
	return b.text if b != null else ""

# 출구로 옮겨 놓고, 다음 방이 열리거나 끝 카드가 뜰 때까지 기다린다.
func _leave() -> bool:
	var was: int = _a().get_instance_id()
	_a().host.player.global_position = _a().host._map_data["goal_pos"]
	return await _until(func() -> bool: return _card_up() or (_a() != null and _a().get_instance_id() != was and not get_tree().paused), 900)

# 켜고 끄기. 폰에서는 화면 위의 단추를, 아니면 Q 를 누른다.
func _swap() -> void:
	if not OrientationGuard.is_touch_device():
		await _key(KEY_Q)
		return
	var at: Rect2 = _a()._plate._turn.get_global_rect()
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at.get_center()
		ev.global_position = ev.position
		get_viewport().push_input(ev, true)
		await _frames(3)

func _cards() -> void:
	GameState.seen_enemies = ["patrol"]         # 나갈 때 되돌아오는지 보려고 심어 둔다. 저장 폴더는 도구가 따로 떼어 놓았다
	GameState.persist_blocked = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	_expect("첫 화면에서 시험판의 안내가 뜬다", await _until(_card_up, 900))
	await _frames(30)
	_expect("안내가 떠 있는 동안 방이 멈춰 있다", get_tree().paused)
	_expect("시작하기에 초점이 있다", _chosen() == "시작하기", _chosen())
	_expect("저장을 막아 두었다", GameState.persist_blocked)
	await _shoot("1_start")
	await _key(KEY_Q)
	_expect("안내를 읽는 동안에는 바뀌지 않는다", AimRun.on)
	await _key(KEY_ENTER)
	_expect("누르면 안내가 닫히고 방이 움직인다", await _until(func() -> bool: return not _card_up() and not get_tree().paused, 60))
	await _frames(20)
	_expect("시작하는 순간에 총이 나가지 않는다", _p().shots_fired == 0)
	await _shoot("2_on")
	await _swap()
	_expect("누르면 꺼진다", not AimRun.on)
	await _frames(50)
	await _shoot("3_off")
	await _swap()
	_expect("다시 누르면 켜진다", AimRun.on)
	await _key(KEY_ESCAPE)
	_expect("멈춤 메뉴가 열린다", await _until(func() -> bool: return get_tree().paused, 60))
	await _key(KEY_Q)
	_expect("멈춘 동안에는 바뀌지 않는다", AimRun.on)
	await _frames(16)
	await _shoot("4_pause")
	await _key(KEY_ESCAPE)
	await _until(func() -> bool: return not get_tree().paused, 60)
	var was: int = _a().get_instance_id()
	GameState.player_hp = 1
	_p().invuln = 0.0
	_p().take_hit(1)
	var t0: int = Time.get_ticks_msec()
	await _frames(20)
	await _shoot("5_fall")
	_expect("쓰러지면 같은 방에서 곧바로 다시 선다", await _until(func() -> bool: return _a() != null and _a().get_instance_id() != was, 400) and AimRun.at == 0 and not _card_up(),
		"%d밀리초" % (Time.get_ticks_msec() - t0))
	await _frames(30)
	_expect("다시 선 방이 움직인다", Engine.time_scale == 1.0 and not get_tree().paused and GameState.player_hp == AimRun.HEARTS and not GameState.restrict_combat_input)
	for room in [1, 2]:
		_expect("출구에 닿으면 %d번째 방이 열린다" % (room + 1), await _leave() and AimRun.at == room and not _card_up())
		await _frames(40)
		_expect("그 방에서 쏠 수 있다", not GameState.restrict_combat_input and not get_tree().paused)
		await _shoot("6_room%d" % (room + 1))
		if room == 1:
			_a().host._on_xp_collected(true)
			await _frames(50)
			await _shoot("6_skills")
			await _key(KEY_Q)
			_expect("스킬을 고르는 동안에는 바뀌지 않는다", AimRun.on and get_tree().paused)
			await get_tree().create_timer(GameState.INPUT_LOCKOUT_DURATION).timeout      # 카드가 뜬 직후에는 눌러도 듣지 않는다
			await _frames(6)
			await _key(KEY_ENTER)
			_expect("스킬을 고르면 방이 다시 움직인다", await _until(func() -> bool: return not get_tree().paused, 120), str(GameState.skills))
	_expect("마지막 출구에서 끝 화면이 뜬다", await _leave() and _card_up())
	await _frames(30)
	_expect("다시 하기에 초점이 있다", _chosen() == "다시 하기", _chosen())
	await _shoot("7_end")
	await _key(KEY_RIGHT)
	_expect("오른쪽으로 옮겨 간다", _chosen() == "조준을 끄고 다시 하기", _chosen())
	await _key(KEY_ENTER)
	_expect("처음부터 다시 시작한다", await _until(func() -> bool: return _card_up() and _chosen() == "시작하기", 900) and AimRun.at == 0 and not AimRun.on)
	await _key(KEY_ENTER)
	await _until(func() -> bool: return not get_tree().paused, 60)
	await _frames(20)
	for room in 3:
		await _leave()
		await _frames(20)
	_expect("한 판에 VEIL 의 말은 많아야 넷이다", AimRun.told.size() <= 4, str(AimRun.told.keys()))
	await _key(KEY_LEFT)
	_expect("왼쪽으로 한 번이면 나가기다", _chosen() == "나가기", _chosen())
	await _key(KEY_ENTER)
	await _left()

func _quit() -> void:
	GameState.seen_enemies = ["patrol"]
	GameState.persist_blocked = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await _until(_card_up, 900)
	await _frames(30)
	await _key(KEY_ENTER)
	await _until(func() -> bool: return not get_tree().paused, 60)
	await _frames(40)
	await _key(KEY_ESCAPE)
	_expect("놀이 중에 멈춤 메뉴가 열린다", await _until(func() -> bool: return get_tree().paused, 60))
	await _frames(20)
	_a().host._on_pause_to_title()
	await _left()

# 나간 뒤에 본편이 들어오기 전 그대로인가.
func _left() -> void:
	var title: bool = await _until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == SceneRouter.TITLE, 900)
	await _frames(40)
	_expect("메인 메뉴로 나간다", title and Trial.live == null and AimStage.live == null and not get_tree().paused)
	_expect("본편의 깃발이 모두 돌아왔다", not StageHall.on and StageHall.play == StageHall.PLAY and not MapData.dress.is_valid() and not GameState.playground_active)
	_expect("도감과 저장이 들어오기 전으로 돌아왔다", GameState.seen_enemies == ["patrol"] and not GameState.persist_blocked, str(GameState.seen_enemies))
	print("[AIM] %s" % ("DONE" if _bad == 0 else "%d FAIL" % _bad))
	get_tree().quit()
