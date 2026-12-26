extends Node

# 끊고 잇기 시험판을 사람처럼 해 보는 하니스(tools/cut_play.py 가 부른다).
#
# 환경 변수
#   CUT_MODE   play   접속함을 끊고 열차를 타며 끝까지 간다
#              lazy   접속함은 쏘지 않고 앞으로만 간다. 끊지 않아도 막히지 않는지 본다
#              lost   선로에서 신호기를 모르고 지나쳐 문까지 걸어갔다가 돌아온다. 문이 막아 주는지, 돌아올 길이 있는지 본다
#              cards  첫 화면(Main)에서 시작 카드와 끝 카드를 지나가 본다. EOY_TRY=cut 과 함께 준다
#              rules  VEIL 의 접속함이 첫 발에 반응하고 도로 닫히는지, 첫 방의 안내가 차례대로 나오는지 본다
#   CUT_ROOM   이 자리부터 한다(0 환승홀, 1 선로, 2 열차에 올라탄 자리). CUT_ONLY 가 1 이면 그 자리만 한다
#   CUT_SEED   봇이 망설이는 정도를 바꾸는 씨앗
#   CUT_OUT    그림을 둘 폴더. 비우면 그림 없이 돈다
#   CUT_FILM   처음,끝,간격(프레임). "cut-30,cut+120,8" 처럼 쓰면 접속함을 끊은 순간부터 센다. cut2 는 그 방의 둘째 접속함이다.
#              warn 은 옛 VEIL 이 열차를 부른 순간, rush 는 그 열차가 달려든 순간, come 은 VEIL 의 열차가 들어오는 순간, ride 는 열차가 떠난 순간,
#              thrown 은 떨어진 접속함이 열차에 치인 순간, grab 은 열차가 붙잡힌 순간, wave 는 경비가 지붕으로 내려오기 시작한 순간, smash 는 셔터를 뚫은 순간,
#              in 은 하역장에 선 순간, pick 은 접속함을 어떻게 할지 정한 순간, gate 는 하역장의 문이 열리는 순간, ghost 는 옛 VEIL 이 말하는 순간이다
#   CUT_EARS   1 이면 난 소리를 모두 적는다(tools/Ears.gd)
#   SHOT_TOUCH 1 이면 폰에서 보이는 대로

const LIMIT: float = 150.0

var _t: float = 0.0
var _frame: int = 0
var _out: String = OS.get_environment("CUT_OUT")
var _film: PackedStringArray = OS.get_environment("CUT_FILM").split(",", false)
var _flash: Node = null                   # FLASH_WATCH=1 이면 그림을 찍을 때 한두 장만 다르게 나오는 장면을 찾는다(tools/FlashWatch.gd)
var _pick: String = OS.get_environment("CUT_PICK")      # 하역장에서 할 일. "cut" 이면 VEIL 의 회선을 끊고, "stay" 면 문 너머에 멈춰 서서 말을 다 듣고 나간다
var _talk: bool = OS.get_environment("CUT_TALK") == "1"
var _lost: bool = false
var _leap_t: float = -9.0
var _stage: Stage = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _bad: int = 0
var _hits: int = 0
var _hp_was: int = 0
var _marks: Dictionary = {}              # 이름 → 그 일이 일어난 프레임
var _heard: Dictionary = {}
var _held: Dictionary = {}               # 잠깐 누르고 있는 단추 → 남은 프레임
var _step: int = 0                       # 봇이 밟고 있는 길의 몇 번째 자리인가
var _step_t: float = 0.0
var _jump_cd: float = 0.0
var _met: Dictionary = {}
var _ears: Node = null                   # 난 소리를 모두 적는 귀
var _through: Dictionary = {}            # 열차가 뚫고 지나간 것 → [틱의 수, 처음 본 때]

func _ready() -> void:
	GameState.persist_blocked = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null
	if OS.get_environment("SHOT_TOUCH") == "1":
		OrientationGuard.set("_touch_cached", 1)
	_rng.seed = 9100 + int(OS.get_environment("CUT_SEED"))
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	if OS.get_environment("FLASH_WATCH") == "1" and _out != "":
		_flash = (load("res://tools/FlashWatch.gd") as GDScript).call("attach", self, _out)
	if OS.get_environment("EOY_CAPTIONS") == "1":
		GameState.sfx_captions = true      # 소리 자막을 켠 채로 본다
	if OS.get_environment("CUT_EARS") == "1":
		_ears = (load("res://tools/Ears.gd") as GDScript).new()
		add_child(_ears)
	match OS.get_environment("CUT_MODE"):
		"cards":
			_cards.call_deferred()
		"rules":
			_rules.call_deferred()
		_:
			_lost = OS.get_environment("CUT_MODE") == "lost"
			_play.call_deferred(OS.get_environment("CUT_MODE") == "lazy")

func _p() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func _s() -> CutStage:
	return _stage.decoy as CutStage if is_instance_valid(_stage) else null

func _line() -> CutLine:
	return _s() as CutLine

func _note(what: String) -> void:
	var p := _p()
	print("[CUT] %6.2f x=%4d y=%4d %s" % [_t, int(p.global_position.x) if p != null else -1, int(p.global_position.y) if p != null else -1, what])
	if _ears != null:
		_ears.note(what)

func _expect(what: String, ok: bool, extra: String = "") -> void:
	_bad += 0 if ok else 1
	print("[CUT] %s %s %s" % ["PASS" if ok else "FAIL", what, extra])

func _shoot(tag: String) -> void:
	if _out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, tag])

# 방을 연다. at 이 0 이상이면 그 자리부터 새로 시작하고, 아니면 CutRun 이 열어 둔 방을 세운다.
func _boot(at: int = -1) -> void:
	_free_hands()
	if is_instance_valid(_stage):
		_stage.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	Engine.time_scale = 1.0
	if at >= 0:
		CutRun.start(at)
	GameState.bot_headless = true
	seed(20261225)
	_stage = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
	add_child(_stage)
	if _flash != null:
		_flash.call("cut", "cut%d" % CutRun.at)
		_flash.call("hold", _stage)
	if _ears != null:
		_ears.set("host", _stage)
	await get_tree().physics_frame
	_hp_was = GameState.player_hp
	_step = 0
	_step_t = 0.0
	_met = {}

# 그림을 찍을 프레임인가.
func _due() -> bool:
	if _film.size() != 3 or _out == "":
		return false
	var a: int = _mark(_film[0])
	var b: int = _mark(_film[1])
	return a >= 0 and _frame >= a and _frame <= b and (_frame - a) % maxi(int(_film[2]), 1) == 0

func _mark(s: String) -> int:
	if s.is_valid_int():
		return int(s)
	var cut: int = maxi(s.find("+"), s.find("-"))
	var id: String = s if cut < 0 else s.substr(0, cut)
	return int(_marks[id]) + (int(s.substr(cut)) if cut >= 0 else 0) if _marks.has(id) else -1

func _stamp(id: String) -> void:
	if not _marks.has(id):
		_marks[id] = _frame
		_note("* " + id)

# 한 물리 프레임 나아가며 달라진 것을 적는다.
func _tick() -> void:
	await get_tree().physics_frame
	_t += 1.0 / 60.0
	_frame += 1
	_step_t += 1.0 / 60.0
	_jump_cd = maxf(_jump_cd - 1.0 / 60.0, 0.0)
	for a: String in _held.keys():
		_held[a] = int(_held[a]) - 1
		if int(_held[a]) <= 0:
			_held.erase(a)
			_press(a, false)
	var s: CutStage = _s()
	if s == null:
		return
	if GameState.player_hp < _hp_was:
		_hits += 1
		_note("맞음(남은 체력 %d) %s" % [GameState.player_hp, _blame()])
	_hp_was = GameState.player_hp
	if s.cuts >= 1:
		_stamp("cut")
	if s.cuts >= 2:
		_stamp("cut2")
	var l: CutLine = _line()
	if l != null and l.train != null:
		_pierced(l)
		if l.train.st == CutTrain.S.WARN:
			_stamp("warn")
		if l.train.st == CutTrain.S.RUSH:
			_stamp("rush")
		if l.boxes.any(func(b: CutBox) -> bool: return b._hit[0] != null):
			_stamp("thrown")
		if l._waves > 0:
			_stamp("wave")
		if l.saying("ghost"):
			_stamp("ghost")
		if l.train.st == CutTrain.S.COME:
			_stamp("come")
		if l.part >= CutLine.RODE:
			_stamp("ride")
		if l.part >= CutLine.HELD:
			_stamp("grab")
		if l.part >= CutLine.SMASHED:
			_stamp("smash")
		if l.part >= CutLine.IN:
			_stamp("in")
		if l.part >= CutLine.KEPT:
			_stamp("pick")
		if l.gate.opening:
			_stamp("gate")
	if _talk and is_instance_valid(_stage.subtitles._talk):
		for c in _stage.subtitles._talk.get_children():
			if c is TalkLine and not _heard.has(c.get_instance_id()):
				_heard[c.get_instance_id()] = true
				_note("VEIL: %s" % str(c.get("_raw")))
	if _due():
		await _shoot("%05d" % _frame)

# 열차가 문짝과 셔터와 서 있는 적과 선로에 떨어진 접속함과 뚜껑을 뚫고 지나가지 않는가.
# 치여서 날아가는 적과 조각, 화면 밖에 있어 VEIL 의 열차 몫으로 남겨 둔 경비는 세지 않는다.
func _pierced(l: CutLine) -> void:
	var tr: CutTrain = l.train
	if not tr.visible or l.falling:
		return
	var hull := Rect2(tr.tail(), tr.roof(), CutTrain.LONG, CutTrain.TALL).grow(-4.0)
	var step := Rect2(tr.tail() - CutTrain.STAIR.x, tr.ground() - CutTrain.STAIR.y, CutTrain.STAIR.x, CutTrain.STAIR.y).grow(-4.0)
	for g: Array in [["선로의 문", l.portal], ["하역장의 문", l.gate]]:
		var d: CutGate = g[1]
		var low: float = d.ground() - smoothstep(0.0, 1.0, d.open_k) * (d.ground() - CutGate.TOP)
		_cross(str(g[0]), hull, step, Rect2(d.global_position.x - CutGate.THICK * 0.5, -200.0, CutGate.THICK, low + 200.0))
	if not l.shutter.gone:
		_cross("셔터", hull, step, Rect2(CutLine.DOOR - CutShutter.THICK * 0.5, CutShutter.TOP, CutShutter.THICK, l.shutter.ground() - CutShutter.TOP))
	for i in l.boxes.size():
		for one: Array in l.boxes[i].loose():
			_cross("%s %d" % [["접속함", "뚜껑"][int(one[0])], i], hull, step, one[1])
	for e in l.foes():
		var rig: ActorRig = e.visual as ActorRig
		if e.on_screen() and (rig == null or rig.flung == null):
			_cross("적 %d" % (e.get_instance_id() % 100000), hull, step, Rect2(e.global_position.x - 14.0, e.global_position.y - 50.0, 28.0, 48.0))

func _cross(who: String, hull: Rect2, step: Rect2, r: Rect2) -> void:
	if not hull.intersects(r) and not step.intersects(r):
		return
	if not _through.has(who):
		_through[who] = [0, _t]
	_through[who][0] = int(_through[who][0]) + 1
	if _talk and int(_through[who][0]) == 3:
		_note("뚫고 지나감: %s %s, 열차 %s" % [who, r, hull])

# 두 틱까지는 스친 것으로 본다.
func _tell_pierced() -> void:
	var bad: PackedStringArray = []
	for k: String in _through:
		if int(_through[k][0]) > 2:
			bad.append("%s %d틱(%.1f초부터)" % [k, int(_through[k][0]), float(_through[k][1])])
	_expect("열차가 다른 것을 뚫고 지나가지 않는다", bad.is_empty(), ", ".join(bad))

# 무엇에 맞았을 만한가. 가까이 있는 것을 적는다.
func _blame() -> String:
	var p := _p()
	var near: PackedStringArray = []
	for n in get_tree().get_nodes_in_group("enemy_bullet"):
		if (n as Node2D).global_position.distance_to(p.global_position + Vector2(0.0, -28.0)) < 60.0:
			near.append("총알")
	for e in _s().foes():
		if e.global_position.distance_to(p.global_position) < 60.0:
			near.append("적의 몸")
	var l: CutLine = _line()
	if l != null and l.train.riding():
		near.append("열차 위 v=%d" % int(l.train.v))
	return ", ".join(near)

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

func _poke(action: String, frames: int = 3) -> void:
	if not _held.has(action) and not Input.is_action_pressed(action):
		_press(action, true)
		_held[action] = frames

# ─── 끝까지 해 보기 ───

func _play(lazy: bool) -> void:
	var first: int = int(OS.get_environment("CUT_ROOM"))
	var only: bool = OS.get_environment("CUT_ONLY") == "1"
	await _boot(first)
	var began: float = _t
	var hits0: int = _hits
	var falls0: int = 0
	while _t < LIMIT:
		await _tick()
		_think(lazy)
		if CutRun.want == "":
			continue
		var what: String = CutRun.want
		CutRun.want = ""
		if what == "again":
			_note("쓰러짐. 자리 %d 에서 다시" % CutRun.at)
			if CutRun.falls > 12:
				break
			await _boot()
			continue
		_note("방 끝. %.1f초, 맞은 횟수 %d, 쓰러진 횟수 %d, 설비가 쓰러뜨린 적 %d" % [_t - began, _hits - hits0, CutRun.falls - falls0, CutRun.swept])
		if what == "end" or only:
			_tell_pierced()
			_note("끝. 지나감 %.1f초" % CutRun.secs)
			print("[CUT] DONE")
			_free_hands()
			get_tree().quit(0)
			return
		began = _t
		hits0 = _hits
		falls0 = CutRun.falls
		_marks.erase("cut")
		_marks.erase("cut2")
		await _boot()
	_note("끝. 못 지나감 (자리 %d, 길 %d, 목표 %s %s, 닿음 %s, 떠나는 중 %s, 남은 적 %d)" % [CutRun.at, _step, _stage._goal_type, _stage._goal_pos,
		_stage.goal_reached, _p().leaving != null, _s().foes().size()])
	print("[CUT] FAIL")
	get_tree().quit(1)

# 길. [x, 딛는 높이, 이 자리에서 기다릴 까닭]
const HALL: Array = [
	[500.0, 420.0, ""], [560.0, 308.0, ""], [640.0, 208.0, ""], [850.0, 208.0, "box0"], [935.0, 208.0, "gap"], [1110.0, 420.0, ""],
	[1380.0, 360.0, ""], [1420.0, 208.0, ""], [1870.0, 208.0, "box1"], [2030.0, 208.0, "under"], [2150.0, 420.0, ""], [2480.0, 420.0, ""],
]
const LINE: Array = [
	[330.0, 420.0, ""], [475.0, 336.0, ""], [640.0, 258.0, ""], [1430.0, 258.0, "box0"], [1530.0, 258.0, "train"], [1660.0, 290.0, ""],
]
const LOST: Array = [
	[330.0, 420.0, ""], [475.0, 336.0, ""], [640.0, 258.0, "passed"], [1300.0, 420.0, ""], [2500.0, 420.0, "look"], [1450.0, 420.0, ""],
	[1450.0, 336.0, ""], [1430.0, 258.0, "box0"], [1530.0, 258.0, "train"], [1660.0, 290.0, ""],
]

func _think(lazy: bool) -> void:
	var p := _p()
	var s: CutStage = _s()
	if p == null or s == null or s.falling or _stage.goal_reached:
		_free_hands()
		return
	var l: CutLine = _line()
	if l != null and l.train.st >= CutTrain.S.WAIT:
		_ride(p, l, lazy)
		return
	var path: Array = HALL if l == null else (LOST if _lost else LINE)
	if _step >= path.size():
		_walk(1)
		return
	var goal: Array = path[_step]
	var at := Vector2(float(goal[0]), float(goal[1]))
	var ready: bool = lazy or _stay(str(goal[2]), s)
	if l != null and _leap(p, l.train):
		return
	if absf(p.global_position.x - at.x) < 16.0 and absf(p.global_position.y - at.y) < 14.0 and p.is_on_floor():
		if ready:
			_step += 1
			_step_t = 0.0
		else:
			_walk(0)
			_fire(p, s)
		return
	if _fire(p, s):
		_walk(0)
		_dodge(p)
		return
	_dodge(p)
	_toward(p, at)

# 여기서 볼일이 끝났는가.
func _stay(why: String, s: CutStage) -> bool:
	match why:
		"box0":
			return s.boxes[0].done
		"box1":
			return s.boxes[1].done
		"gap":
			return _step_t > 9.0 or _left(s, 950.0, 1350.0) == 0
		"under":
			return _step_t > 9.0 or _left(s, 1350.0, 2100.0) == 0
		"train":
			return (s as CutLine).train.st >= CutTrain.S.WAIT
		"passed":
			return (s as CutLine).get("_passed")
		"look":
			return _step_t > 0.8
	return true

func _left(s: CutStage, x0: float, x1: float) -> int:
	var n: int = 0
	for e in s.foes():
		if e.global_position.x > x0 and e.global_position.x < x1 and e.global_position.y > 400.0:
			n += 1
	return n

# 같은 높이에 쏠 것이 있으면 그쪽을 보고 쏜다. 쏘는 중이면 참이다.
func _fire(p: Player, s: CutStage) -> bool:
	var best: float = 470.0
	var to: Vector2 = Vector2.INF
	for e in s.foes():
		var d: Vector2 = e.global_position - p.global_position
		if absf(d.y) < 26.0 and absf(d.x) < best and not (e.enemy_type == Enemy.EnemyType.SHIELD and signf(d.x) == -signf(float(e.dir))):
			best = absf(d.x)
			to = e.global_position
	for b in s.boxes:
		if b.tint == CutCable.CYAN and _pick != "cut":
			continue                         # VEIL 의 회선은 그냥 둔다
		if _lost and s is CutLine and _step < 7:
			continue                         # 아직 신호기를 알아보지 못했다
		var d: Vector2 = b.global_position - (p.global_position + Vector2(0.0, -31.0))
		if not b.done and absf(d.y) < 22.0 and absf(d.x) < best:
			best = absf(d.x)
			to = b.global_position
	if to == Vector2.INF:
		_press("attack", false)
		return false
	var way: int = 1 if to.x > p.global_position.x else -1
	if p.facing != way:
		_walk(way)
	_press("attack", true)
	return true

func _dodge(p: Player) -> void:
	for n in get_tree().get_nodes_in_group("enemy_bullet"):
		var b := n as Node2D
		var d: Vector2 = b.global_position - p.global_position
		var v: Vector2 = b.get("velocity")
		if d.y > -60.0 and d.y < 4.0 and signf(v.x) == -signf(d.x) and absf(d.x) < 105.0 and p.is_on_floor():
			if not _met.has(b.get_instance_id()):
				_met[b.get_instance_id()] = _rng.randf() < 0.82      # 가끔은 못 피한다
			if _met[b.get_instance_id()]:
				_hop(p)

# 선로에 서 있는데 옛 VEIL 의 열차가 달려든다. 두 번 뛰어 지붕을 넘긴다.
func _leap(p: Player, tr: CutTrain) -> bool:
	var gap: float = tr.tail() - p.global_position.x
	if tr.st != CutTrain.S.RUSH or p.global_position.y < 200.0 or gap < -CutTrain.LONG or gap > 980.0:
		return false
	_walk(0)
	if p.is_on_floor():
		if p.global_position.y > 300.0:
			_hop(p)
			_leap_t = _t
	elif _t - _leap_t > 0.25 and _t - _leap_t < 0.32 and not _held.has("jump"):
		_poke("jump", 12)
	return p.global_position.y > 300.0 or not p.is_on_floor()

func _hop(p: Player) -> void:
	if _jump_cd <= 0.0 and p.is_on_floor():
		_jump_cd = 0.3
		_poke("jump", 14)

func _toward(p: Player, at: Vector2) -> void:
	var d: Vector2 = at - p.global_position
	var way: int = 0 if absf(d.x) < 7.0 else (1 if d.x > 0.0 else -1)
	_walk(way)
	if d.y < -20.0 and absf(d.x) < 130.0:
		if p.is_on_floor():
			_hop(p)
		elif p.velocity.y > -40.0 and p.global_position.y > at.y - 6.0 and _jump_cd <= 0.0:
			_jump_cd = 0.35
			_poke("jump", 10)
	elif d.y > 20.0 and absf(d.x) < 20.0 and p.is_on_floor():
		_poke("move_down", 4)

# 열차에 탄 다음.
func _ride(p: Player, l: CutLine, lazy: bool) -> void:
	var tr: CutTrain = l.train
	if tr.st == CutTrain.S.DONE:
		_yard(p, l, lazy)
		return
	var spot: float = tr.x + 120.0
	if tr.st == CutTrain.S.GRAB:
		spot = tr.front() - 190.0
	if not tr.aboard and p.is_on_floor():
		if p.global_position.y > 400.0:
			_toward(p, Vector2(tr.tail() - 24.0, 354.0) if p.global_position.x < tr.x else Vector2(tr.front() - 30.0, 290.0))
		else:
			_toward(p, Vector2(tr.tail() + 80.0, 290.0))
		return
	for b in _stage.get_children():
		if b is CutBeam:
			var gap: float = b.global_position.x - p.global_position.x
			if gap > 0.0 and gap < maxf(tr.v, 120.0) * 0.27 and p.is_on_floor():
				_hop(p)
	var shot: bool = _fire(p, l) if not lazy or tr.st == CutTrain.S.GRAB else false      # 달리기만 하는 사람도 막히면 쏜다
	_dodge(p)
	if shot and tr.st == CutTrain.S.GRAB:
		_walk(0)
		return
	var d: float = spot - p.global_position.x
	if not shot or absf(d) > 160.0:
		_walk(0 if absf(d) < 20.0 else (1 if d > 0.0 else -1))
	else:
		_walk(0)

# 하역장. _pick 이 "cut" 이면 승강장에 서서 하늘빛 접속함을 쏘고, 아니면 그냥 지나간다.
func _yard(p: Player, l: CutLine, lazy: bool) -> void:
	if p.global_position.x < CutLine.DOCK + 40.0:
		_press("attack", false)
		_walk(1)
		return
	if _pick == "cut" and not l.relay.box.done:
		var spot: float = CutLine.DOCK + 270.0
		_toward(p, Vector2(spot, 336.0))
		if absf(p.global_position.x - spot) < 18.0:
			_walk(1 if p.facing < 0 else 0)
			_press("attack", true)
		return
	var shot: bool = _fire(p, l) if not lazy else false
	_dodge(p)
	if shot:
		_walk(0)
		return
	if _pick == "stay" and p.global_position.x > CutLine.GATE + 170.0 and (not l.told().has("ghost") or l.saying("ghost")):
		_walk(0)
		return
	_walk(1 if l.gate.open_k >= 1.0 or p.global_position.x < CutLine.GATE - 90.0 else 0)

# ─── 카드 ───

func _card_up() -> bool:
	return Trial.live != null and is_instance_valid(Trial.live.get("_card"))

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _wait_for(ok: Callable, most: int = 900) -> bool:
	for i in most:
		if ok.call():
			return true
		await get_tree().process_frame
	return false

func _key(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)

func _secs(t: float) -> void:
	for i in int(t * float(Engine.physics_ticks_per_second)):
		await get_tree().physics_frame

# VEIL 의 접속함. 쏘며 달려오다가 모르고 맞힌 사람이 멈출 수 있어야 하고, 끊기로 한 사람은 끊을 수 있어야 한다.
func _rules() -> void:
	await _boot(3)
	var l: CutLine = _line()
	var b: CutBox = l.relay.box
	for i in 120:
		if l.saying("relay"):
			break
		await _secs(0.02)
	_expect("하역장에 들어서면 VEIL 이 접속함 이야기를 한다", l.saying("relay") and l.view_x().y > CutLine.RELAY.x)
	b.take_damage(1, 1)
	await _secs(0.42)
	b.take_damage(1, 1)
	_expect("쏘던 손을 멈출 틈이 있다. 첫 발 바로 다음 발은 세지 않는다", b.left == 2)
	_expect("첫 발에 VEIL 이 말한다", l.told().has("mine"))
	_expect("끊긴 말은 다시 한다", not l.told().has("relay") or l._later.any(func(e: Array) -> bool: return str(e[0]) == "relay"))
	await _shoot("relay_hit")
	await _secs(CutRelay.MEND + 0.6)
	_expect("그만 쏘면 뚜껑이 도로 닫힌다", b.left == CutBox.NEED and absf(b._lean) < 0.01 and b._ajar.length() < 0.05, "%d %.2f %.2f" % [b.left, b._lean, b._ajar.length()])
	await _shoot("relay_back")
	for i in CutBox.NEED:
		b.take_damage(1, 1)
		await _secs(CutRelay.PAUSE + 0.1)
	_expect("이어서 쏘면 세 발에 끊긴다", b.done and CutRun.kept == 2)
	await _boot(0)
	var h: CutHall = _s() as CutHall
	await _secs(0.2)
	_expect("환승홀에 들어서면 무엇을 쏘면 되는지부터 말한다", h.saying("start"))
	_p().clear_protect = true
	_p().global_position = Vector2(700.0, 419.0)      # 아랫길에 서서 끊지 못하는 사람
	for i in 600:
		if h.saying("roof"):
			break
		await _secs(0.02)
	_expect("아랫길에 머물면 지붕에서 쏘라고 알려 준다", h.saying("roof") and not h.guns[0].box.done)
	await _secs(1.2)
	await _shoot("hall_roof")
	_p().global_position = Vector2(1440.0, CutHall.ROOF - 1.0)      # 방패병을 앞에 둔 채 둘째 포탑부터 끊은 사람
	await _secs(0.6)
	_expect("방패병을 겨누기 전에는 방패병 이야기를 하지 않는다", not h.told().has("shield"))
	for i in CutBox.NEED:
		h.guns[1].box.take_damage(1, 1)
		await _secs(0.1)
	for i in 300:
		if h.saying("shield"):
			break
		await _secs(0.02)
	var e: Enemy = h.guns[1].foe()
	_expect("이어받은 포탑이 방패병의 등을 겨눌 때 그 이야기를 한다", h.saying("shield") and e != null and e.enemy_type == Enemy.EnemyType.SHIELD and e.on_screen())
	await _shoot("hall_shield")
	await _secs(1.0)
	await _shoot("hall_shield_said")
	print("[CUT] DONE" if _bad == 0 else "[CUT] FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)

func _cards() -> void:
	SceneRouter.go(get_tree(), "res://scenes/main.tscn")
	_expect("?try=cut 으로 시험판이 열린다", await _wait_for(func() -> bool: return _card_up() and CutStage.live != null))
	await _frames(30)
	await _shoot("card_start")
	_expect("카드가 떠 있는 동안 멈춰 있다", get_tree().paused)
	await _key(KEY_ENTER)
	_expect("시작하기를 누르면 시작된다", await _wait_for(func() -> bool: return not get_tree().paused and not _card_up()))
	await _frames(20)
	CutRun.secs = 143.0
	CutRun.swept = 17
	(Trial.live as CutTrial).over()
	_expect("끝 카드가 뜬다", await _wait_for(func() -> bool: return _card_up()))
	await _frames(30)
	await _shoot("card_over")
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	_expect("하역장부터 다시 하기를 누르면 카드 없이 하역장에서 시작한다", await _wait_for(func() -> bool:
		return CutRun.at == 3 and not get_tree().paused and not _card_up() and CutStage.live != null and CutRun.secs < 1.0))
	await _frames(20)
	CutRun.kept = 2
	CutRun.secs = 143.0
	(Trial.live as CutTrial).over()
	await _wait_for(func() -> bool: return _card_up())
	await _frames(30)
	await _shoot("card_over_cut")
	await _key(KEY_ENTER)
	_expect("다시 하기를 누르면 처음부터 다시 연다", await _wait_for(func() -> bool: return _card_up() and CutRun.secs < 1.0 and CutRun.at == 0))
	print("[CUT] DONE" if _bad == 0 else "[CUT] FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)
