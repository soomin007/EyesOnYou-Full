extends Node

# 폐쇄 지하철(route_subway)의 두 방을 봇으로 해 보는 하니스(tools/cut_play.py 가 부른다). 본편의 판을 그대로 열고, 다른 방에서 쓰는 봇(BotDriver)이 지나간다.
#
# 환경 변수
#   CUT_MODE   play   적을 잡고 배전함을 끊으며 끝까지 간다
#              run    싸우지 않고 앞으로만 간다. 열차를 부르는 배전함만 끊는다
#              camp   멀리 서서 쏘기만 한다
#              lost   선로에서 신호기를 모르고 지나쳐 문까지 걸어갔다가 돌아온다. 문이 막아 주는지, 돌아올 길이 있는지 본다
#              rules  VEIL 의 배전함, 쓰러진 자리에서 다시 하기, 다시 세운 적의 경험치, 미루는 레벨업 카드, 맡긴 장치의 기록을 하나씩 본다
#   CUT_ROOM   이 자리부터 한다(0 환승홀, 1 선로, 2 열차에 올라탄 자리, 3 하역장). CUT_ONLY 가 1 이면 그 방만 한다
#              4 는 막 2의 끝에 있는 승강장이다. CUT_TRAIN=cut 이면 막 1에서 열차를 끊은 판이고, CUT_TAKEN 에는 막 2에서 빼앗은 장치를 쉼표로 적는다
#   CUT_SEED   방의 우연과 봇이 총알을 못 피하는 우연의 씨앗
#   CUT_PICK   하역장에서 할 일. "cut" 이면 VEIL 의 회선을 끊고, "stay" 면 문 너머에 멈춰 서서 말을 다 듣고 나간다
#   CUT_OUT    그림을 둘 폴더. 비우면 그림 없이 돈다
#   CUT_FILM   처음,끝,간격(프레임). "cut-30,cut+120,8" 처럼 쓰면 배전함을 끊은 순간부터 센다. cut2 는 그 방의 둘째 배전함이다.
#              warn 은 옛 VEIL 이 열차를 부른 순간, rush 는 그 열차가 달려든 순간, come 은 VEIL 의 열차가 들어오는 순간, ride 는 열차가 떠난 순간,
#              thrown 은 떨어진 배전함이 열차에 치인 순간, grab 은 열차가 붙잡힌 순간, wave 는 경비가 지붕으로 내려오기 시작한 순간, smash 는 셔터를 뚫은 순간,
#              in 은 하역장에 선 순간, pick 은 배전함을 어떻게 할지 정한 순간, gate 는 하역장의 문이 열리는 순간, ghost 는 옛 VEIL 이 말하는 순간, out 은 출구에 닿은 순간이다
#   CUT_EARS   1 이면 난 소리를 모두 적는다(tools/Ears.gd)
#   SHOT_TOUCH 1 이면 폰에서 보이는 대로

const LIMIT: float = 260.0
const ROUTE: String = "route_subway"
const DOCK: int = 4                      # 막 2의 끝에 있는 승강장(CutDock). 지하철과는 따로 연다

var _t: float = 0.0
var _frame: int = 0
var _out: String = OS.get_environment("CUT_OUT")
var _film: PackedStringArray = OS.get_environment("CUT_FILM").split(",", false)
var _flash: Node = null                   # FLASH_WATCH=1 이면 그림을 찍을 때 한두 장만 다르게 나오는 장면을 찾는다(tools/FlashWatch.gd)
var _pick: String = OS.get_environment("CUT_PICK")
var _talk: bool = OS.get_environment("CUT_TALK") == "1"
var _mode: String = OS.get_environment("CUT_MODE")
var _stage: Stage = null
var _bot: BotDriver = null
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _bad: int = 0
var _hits: int = 0
var _falls: int = 0
var _hp_was: int = 0
var _marks: Dictionary = {}              # 이름 → 그 일이 일어난 프레임
var _heard: Dictionary = {}
var _said: PackedStringArray = []        # 지금까지 나온 말
var _card_t: int = 0                     # 레벨업 카드를 보고 있는 프레임
var _cards: int = 0
var _still: float = 0.0
var _longest: float = 0.0                # 한자리에 가장 오래 머문 시간
var _spot: Vector2 = Vector2.ZERO
var _ears: Node = null                   # 난 소리를 모두 적는 귀
var _through: Dictionary = {}            # 열차가 뚫고 지나간 것 → [틱의 수, 처음 본 때]

func _ready() -> void:
	GameState.persist_blocked = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null
	if OS.get_environment("SHOT_TOUCH") == "1":
		OrientationGuard.set("_touch_cached", 1)
	_dice.seed = 9100 + int(OS.get_environment("CUT_SEED"))
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	if OS.get_environment("FLASH_WATCH") == "1" and _out != "":
		_flash = (load("res://tools/FlashWatch.gd") as GDScript).call("attach", self, _out)
	if OS.get_environment("EOY_CAPTIONS") == "1":
		GameState.sfx_captions = true      # 소리 자막을 켠 채로 본다
	if OS.get_environment("CUT_EARS") == "1":
		_ears = (load("res://tools/Ears.gd") as GDScript).new()
		add_child(_ears)
	if _mode == "rules":
		_rules.call_deferred()
	else:
		_play.call_deferred()

func _p() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func _s() -> CutRoom:
	return _stage.hall as CutRoom if is_instance_valid(_stage) else null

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

# 지하철을 고른 판을 새로 연다. 막 1 의 마지막 스테이지이고, 앞의 두 스테이지에서 얻었을 만큼의 기술을 갖춘다(FunProbe 와 같은 것이다).
func _new_run(at: int) -> void:
	GameState.start_main_game()
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = 5 if at == DOCK else 2
	GameState.record_route_choice(RouteData.get_route_by_id("route_cooling" if at == DOCK else ROUTE), "")
	GameState.bot_headless = true
	if at == DOCK:
		GameState.hold(["gun", "train"], 2 if OS.get_environment("CUT_TRAIN") == "cut" else 1)
		GameState.taken = Array(OS.get_environment("CUT_TAKEN").split(",", false)) if OS.has_environment("CUT_TAKEN") else ["steam", "spark", "weight"]
		GameState.enter_dock()
	var kit: Dictionary = (load("res://tools/FunProbe.gd") as GDScript).get_script_constant_map()["BUILDS"][0]
	for id: String in kit:
		GameState.skills[id] = int(kit[id])
	GameState.player_level = 2
	if _mode in ["run", "camp"]:
		GameState.player_max_hp = 60         # 싸우지 않고 지나갈 수 있는지만 본다. 몇 번 맞는지는 세어서 적는다
	GameState.player_hp = GameState.effective_max_hp()
	GameState.current_segment = mini(at, 1) if at != DOCK else 0
	GameState.hall_place = at if at != DOCK else 0

# 지금의 판으로 방을 세운다.
func _boot(bot: bool = true) -> void:
	await _close()
	seed(20261225 + int(OS.get_environment("CUT_SEED")) + _falls * 7919)      # 다시 할 때마다 우연이 달라야 한다. 같으면 같은 자리에서 똑같이 쓰러진다
	_stage = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
	_stage.process_mode = Node.PROCESS_MODE_PAUSABLE       # 이 도구는 세계가 멈춰도 돈다. 물려받게 두면 카드가 떠 있는 동안에도 열차가 떠난다
	add_child(_stage)
	if _flash != null:
		_flash.call("cut", "cut%d" % _place())
		_flash.call("hold", _stage)
	if _ears != null:
		_ears.set("host", _stage)
	if bot:
		_bot = BotDriver.new()
		_bot.process_mode = Node.PROCESS_MODE_PAUSABLE
		_bot.style = str({"run": "runner", "camp": "camper"}.get(_mode, ""))
		_bot.severs = _pick == "cut"
		_bot.lost = _mode == "lost"
		_bot.luck = int(OS.get_environment("CUT_SEED")) + _falls * 7919
		_bot.falter(_bot.luck)
		_stage.add_child(_bot)
		_bot.setup(_stage)
	await get_tree().physics_frame
	_hp_was = GameState.player_hp

func _close() -> void:
	if is_instance_valid(_bot):
		_bot.stop()
	if is_instance_valid(_stage):
		_stage.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	Engine.time_scale = 1.0
	get_tree().paused = false

# 0 환승홀, 1 선로, 2 열차에 올라탄 자리, 3 하역장
func _place() -> int:
	return DOCK if _s() is CutDock else GameState.hall_place if GameState.current_segment > 0 else 0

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
	var s: CutRoom = _s()
	var p := _p()
	if s == null or p == null:
		return
	if _stage.levelup_overlay != null and get_tree().paused:
		_card_t += 1
		if _card_t == 1 and _line() != null:
			_expect("달리는 열차 위에서는 레벨업 카드가 뜨지 않는다", not _line().train.riding() or _line().train.st == CutTrain.S.DONE)
		if _card_t > 20:
			_choose()
	if GameState.player_hp < _hp_was:
		_hits += 1
		_note("맞음(남은 체력 %d) %s" % [GameState.player_hp, _blame()])
	_hp_was = GameState.player_hp
	_still = _still + 1.0 / 60.0 if p.global_position.distance_to(_spot) < 40.0 and not get_tree().paused and not _stage.goal_reached else 0.0
	if _still == 0.0:
		_spot = p.global_position
	_longest = maxf(_longest, _still)
	if s.cuts >= 1:
		_stamp("cut")
	if s.cuts >= 2:
		_stamp("cut2")
	if _stage.goal_reached:
		_stamp("out")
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
		if l.saying("rail_ghost"):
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
	if is_instance_valid(_stage.subtitles._talk):
		for c in _stage.subtitles._talk.get_children():
			if c is TalkLine and not _heard.has(c.get_instance_id()):
				_heard[c.get_instance_id()] = true
				_said.append(str(c.get("_raw")))
				if _talk:
					_note("말: %s" % str(c.get("_raw")))
	if _due():
		await _shoot("%05d" % _frame)

# 카드 셋 가운데 하나를 고른다. 씨앗마다 다른 것을 고른다.
func _choose() -> void:
	_card_t = 0
	_cards += 1
	var cards: Array = SkillSystem.roll_choices(GameState.skills, 3, GameState.current_route_id)
	var id: String = str((cards[_dice.randi() % cards.size()] as Dictionary)["id"]) if not cards.is_empty() else ""
	LevelUpOverlay._finish(_stage.levelup_overlay, id, _stage._on_levelup_picked)      # 단추를 누른 것과 같은 길로 닫는다
	_note("카드 %s, 레벨 %d" % [id, GameState.player_level])

# 열차가 문짝과 셔터와 서 있는 적과 선로에 떨어진 배전함과 뚜껑을 뚫고 지나가지 않는가.
# 치여서 날아가는 적과 조각, 화면 밖에 있어 VEIL 의 열차 몫으로 남겨 둔 경비는 세지 않는다.
func _pierced(l: CutLine) -> void:
	var tr: CutTrain = l.train
	if not tr.visible or l.falling or get_tree().paused:      # 레벨업 카드가 떠서 멈춘 동안은 지나가는 것이 아니다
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
			_cross("%s %d" % [["배전함", "뚜껑"][int(one[0])], i], hull, step, one[1])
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

# ─── 끝까지 해 보기 ───

func _play() -> void:
	_new_run(int(OS.get_environment("CUT_ROOM")))
	await _boot()
	var began: float = _t
	var hits0: int = _hits
	var falls0: int = _falls
	var dock: bool = _place() == DOCK
	while _t < LIMIT:
		await _tick()
		_mind()
		if _stage._death_beat_active:
			if _stage.death.screen == null:
				continue
			_falls += 1
			_note("쓰러짐. %s" % str((_stage.death.screen.get_child(0) as Node).get("resume_text")))
			if _falls > 12:
				break
			if not GameState.death_restart_in_place:
				_new_run(0)                      # 막의 처음부터 다시 온 셈 친다
			await _boot()
			continue
		var next_room: bool = _s() != null and _line() == null and GameState.current_segment > 0
		var over: bool = GameState.current_stage != (5 if dock else 2)
		if not next_room and not over:
			continue
		_note("방 끝. %.1f초, 맞은 횟수 %d, 쓰러진 횟수 %d, 잡은 적 %d/%d, 레벨 %d, 한자리에 %.1f초" % [_t - began, _hits - hits0, _falls - falls0,
			GameState.kills_total, GameState.stage_enemies_spawned, GameState.player_level, _longest])
		if over or OS.get_environment("CUT_ONLY") == "1":
			_tell_pierced()
			if over:
				var how: int = 2 if _pick == "cut" else 1
				if dock:
					_expect("맡긴 장치가 판에 남는다", CutDock.KINDS.all(func(k: String) -> bool: return GameState.held.get(k, 0) == (how if how == 2 or GameState.taken.has(k) else 0)), str(GameState.held))
					_expect("지나온 장소의 스테이지로 끝난다", GameState.current_route_id == "route_cooling", GameState.current_route_id)
				else:
					_expect("맡긴 장치가 판에 남는다", GameState.held.get("gun", 0) == how and GameState.held.get("train", 0) == how, str(GameState.held))
			_note("끝. 지나감 %.1f초, 카드 %d장" % [_t, _cards])
			print("[CUT] DONE" if _bad == 0 else "[CUT] FAIL")
			await _close()
			get_tree().quit(0 if _bad == 0 else 1)
			return
		began = _t
		hits0 = _hits
		falls0 = _falls
		_longest = 0.0
		_marks.erase("cut")
		_marks.erase("cut2")
		_marks.erase("out")
		await _boot()
	var l: CutLine = _line()
	_note("끝. 못 지나감 (자리 %d, 닿음 %s, 떠나는 중 %s, 남은 적 %d, 장면 %s, 열차 %s)" % [_place(), _stage.goal_reached, _p() != null and _p().leaving != null, _s().foes().size(),
		str(l.part) if l != null else "-", l.train.phase() if l != null else "-"])
	print("[CUT] FAIL")
	get_tree().quit(1)

# 봇에게 사람의 사정을 입힌다.
func _mind() -> void:
	var l: CutLine = _line()
	if l == null or not is_instance_valid(_bot):
		return
	if _mode == "lost" and _bot.lost and l._passed and _p().global_position.x > CutLine.PORTAL - 80.0 and _p().is_on_wall():
		_bot.lost = false                    # 문에 막히고 나서야 신호기를 떠올린다
		_note("문에 막혀 돌아간다")
	if _pick == "stay":                      # 문 너머에 멈춰 서서 말을 다 듣는다
		var wait: bool = l.part == CutLine.KEPT and _p().global_position.x > CutLine.GATE + 170.0 and (not l.ghost.voiced or l.saying("rail_ghost"))
		if wait == _bot.is_physics_processing():
			_bot.set_physics_process(not wait)
			if wait:
				_bot.stop()

# ─── 규칙 ───

func _secs(t: float) -> void:
	for i in int(t * float(Engine.physics_ticks_per_second)):
		await _tick()

func _wait_for(ok: Callable, most: float = 15.0) -> bool:
	for i in int(most * 60.0):
		if ok.call():
			return true
		await _tick()
	return false

func _heard_line(part: String) -> bool:
	return Array(_said).any(func(w: String) -> bool: return w.contains(part))

func _put(x: float, y: float) -> void:
	_p().global_position = Vector2(x, y - 1.0)
	_p().velocity = Vector2.ZERO
	_p().reset_physics_interpolation()

func _rules() -> void:
	await _rule_relay()
	await _rule_kept()
	await _rule_hurry()
	await _rule_falls()
	await _rule_cards()
	await _rule_guns()
	print("[CUT] DONE" if _bad == 0 else "[CUT] FAIL %d" % _bad)
	await _close()
	get_tree().quit(1 if _bad > 0 else 0)

# VEIL 의 배전함. 쏘며 달려오다가 모르고 맞힌 사람이 멈출 수 있어야 하고, 끊기로 한 사람은 끊을 수 있어야 한다.
func _rule_relay() -> void:
	_new_run(3)
	await _boot(false)
	_p().clear_protect = true
	var l: CutLine = _line()
	var b: CutBox = l.relay.box
	_expect("하역장에 들어서면 VEIL 이 배전함 이야기를 한다", await _wait_for(func() -> bool: return l.saying("rail_relay"), 4.0) and l.view_x().y > CutLine.RELAY.x)
	b.take_damage(1, 1)
	await _secs(0.42)
	b.take_damage(1, 1)
	_expect("쏘던 손을 멈출 틈이 있다. 첫 발 바로 다음 발은 세지 않는다", b.left == 2)
	_expect("첫 발에 VEIL 이 말한다", _heard_line(str(CutLine.LINES["rail_mine"][0]).get_slice(".", 0).get_slice("!", 0)))
	await _shoot("relay_hit")
	await _secs(CutRelay.MEND + 0.6)
	_expect("그만 쏘면 뚜껑이 도로 닫힌다", b.left == CutBox.NEED and absf(b._lean) < 0.01 and b._ajar.length() < 0.05, "%d %.2f %.2f" % [b.left, b._lean, b._ajar.length()])
	await _shoot("relay_back")
	for i in CutBox.NEED:
		b.take_damage(1, 1)
		await _secs(CutRelay.PAUSE + 0.1)
	_expect("이어서 쏘면 세 발에 끊기고, 포탑이 잠든다", b.done and l.part == CutLine.LEFT and not l.gun.ours and l.hushed())
	_expect("끊은 다음에는 잠기지 않은 문이 저절로 열린다", await _wait_for(func() -> bool: return l.gate.open_k >= 1.0, 6.0))
	_expect("VEIL 이 손대지 않겠다고 말한다", await _wait_for(func() -> bool: return _heard_line("안 쓰겠습니다"), 4.0))
	_put(CutLine.GATE + 430.0, 420.0)
	_expect("끊고 나가면 끊은 것으로 남는다", await _wait_for(func() -> bool: return GameState.current_stage == 3, 14.0) and GameState.held == {"gun": 2, "train": 2}, str(GameState.held))

# 배전함을 두고 지나간 사람. VEIL 의 포탑이 문 뒤를 쓸고 문을 연다. 싸움이 끝나면 옛 VEIL 이 한마디 한다.
func _rule_kept() -> void:
	_new_run(3)
	await _boot(false)
	_said.clear()
	var l: CutLine = _line()
	_p().clear_protect = true
	_put(CutLine.PASSED + 20.0, 420.0)
	_expect("지나가면 맡긴 것이고, 포탑이 문 뒤의 경비를 쓴다", await _wait_for(func() -> bool: return l._standing() == 0, 8.0) and l.gun.ours)
	_expect("문이 열린다", await _wait_for(func() -> bool: return l.gate.open_k >= 1.0, 4.0))
	_put(CutLine.GATE - 120.0, 420.0)
	await _secs(0.4)
	for e in l.foes():
		CutStage.strike(e, 99, 0, true)
	_expect("조용해지면 옛 VEIL 이 말한다", await _wait_for(func() -> bool: return _heard_line("처음에는 열차 한 대"), 9.0))
	await _shoot("ghost")
	_put(CutLine.GATE + 430.0, 420.0)
	_expect("두고 나가면 맡긴 것으로 남는다", await _wait_for(func() -> bool: return GameState.current_stage == 3, 14.0) and GameState.held == {"gun": 1, "train": 1}, str(GameState.held))

# 싸움이 끝나기 전에 출구로 뛰어든 사람. 문으로 들어가는 동안 그 말을 듣고, 오래 붙잡혀 있지는 않는다.
func _rule_hurry() -> void:
	_new_run(3)
	await _boot(false)
	_said.clear()
	var l: CutLine = _line()
	_p().clear_protect = true
	_put(CutLine.PASSED + 20.0, 420.0)
	await _wait_for(func() -> bool: return l.gate.open_k >= 1.0, 9.0)
	_put(CutLine.GATE + 420.0, 420.0)
	await _wait_for(func() -> bool: return _stage.goal_reached, 3.0)
	var from: float = _t
	var done: bool = await _wait_for(func() -> bool: return GameState.current_stage == 3, 14.0)
	_expect("서둘러 나가도 옛 VEIL 의 말을 듣고, 9초 안에 넘어간다", done and _heard_line("처음에는 열차 한 대") and _t - from < 9.0, "%.1f초" % (_t - from))

# 선로에서 쓰러지면 닿은 자리에서 다시 한다. 환승홀에서 쓰러지면 다른 방처럼 막의 처음으로 돌아간다.
func _rule_falls() -> void:
	_new_run(2)
	await _boot(false)
	var l: CutLine = _line()
	var count: int = GameState.stage_enemies_spawned
	var first: Enemy = null
	for e in l.foes():
		first = e if absf(e.global_position.x - 3000.0) < 4.0 else first
	await _secs(0.3)
	CutStage.strike(first, 99, 0, true)
	await _secs(0.8)
	var gems: int = get_tree().get_nodes_in_group("exp_orb").size()
	_expect("VEIL 의 열차가 친 적은 경험치를 남긴다", gems == 1 and GameState.kills_total == 1, "%d, %d" % [gems, GameState.kills_total])
	_p().invuln = 0.0
	_p().take_hit(9, true)
	_expect("열차에서 쓰러지면 사망 화면이 뜬다", await _wait_for(func() -> bool: return _stage.death.screen != null, 4.0))
	var said: String = str((_stage.death.screen.get_child(0) as Node).get("resume_text")) if _stage.death.screen != null else ""
	_expect("열차에 올라탄 자리부터 다시 한다", GameState.death_restart_in_place and GameState.current_segment == 1 and GameState.hall_place == 2 and said.begins_with("열차"), said)
	_expect("체력이 가득 찬다", GameState.player_hp == GameState.effective_max_hp())
	await _shoot("death")
	await _boot(false)
	l = _line()
	await _secs(0.3)
	_expect("그 자리는 서 있는 열차의 지붕이다", l.train.st >= CutTrain.S.WAIT and absf(_p().global_position.y - l.train.roof()) < 3.0, str(_p().global_position))
	_expect("다시 세운 적은 두 번 세지 않는다", GameState.stage_enemies_spawned == count, "%d → %d" % [count, GameState.stage_enemies_spawned])
	for e in l.foes():
		if absf(e.global_position.x - 3000.0) < 4.0:
			CutStage.strike(e, 99, 0, true)
	await _secs(0.8)
	_expect("한 번 잡은 적에게서 경험치를 또 벌지 못한다", get_tree().get_nodes_in_group("exp_orb").is_empty() and GameState.kills_total == 1)
	_new_run(0)
	await _boot(false)
	_p().take_hit(9, true)
	await _wait_for(func() -> bool: return _stage.death.screen != null, 4.0)
	_expect("환승홀에서 쓰러지면 막의 처음으로 돌아간다", not GameState.death_restart_in_place and GameState.current_segment == 0 and GameState.current_stage == 0, "%d" % GameState.current_stage)

# 달리는 동안 오른 레벨은 하역장에 선 다음에 하나씩 고른다.
func _rule_cards() -> void:
	_new_run(2)
	await _boot(false)
	_p().clear_protect = true
	var l: CutLine = _line()
	await _wait_for(func() -> bool: return l.part == CutLine.RODE, 3.0)
	_cards = 0
	_stage._on_xp_collected(true)
	_stage._on_xp_collected(true)
	await _secs(1.0)
	_expect("달리는 동안에는 레벨업 카드를 미룬다", _stage.levelup_overlay == null and GameState.cards_due == 2 and not get_tree().paused)
	await _boot(false)
	l = _line()
	_expect("그사이에 쓰러져 다시 서도 카드를 잃지 않는다", await _wait_for(func() -> bool: return _cards == 2, 3.0) and GameState.cards_due == 0, "%d장" % _cards)

# 환승홀. 배전함이 화면에 들어오면 어떻게 하는지 한 번 말하고, 이어받은 둘째 포탑은 앞을 막은 방패병의 등을 노린다.
func _rule_guns() -> void:
	_new_run(0)
	GameState.unlearn("cut_gun")
	await _boot(false)
	_p().clear_protect = true
	var h: CutRoom = _s()
	_put(850.0, 208.0)
	_expect("배전함이 화면에 들어오면 어떻게 하는지 말한다", await _wait_for(func() -> bool: return h.saying("cut_gun"), 9.0) and h.points_at(h.boxes[0]))
	_put(1440.0, 208.0)
	await _secs(0.6)
	h.boxes[1].touch()
	var gun := h.devices[1] as CutGun
	var down := func() -> bool:
		return gun.ours and not h.foes().any(func(e: Enemy) -> bool: return e.enemy_type == Enemy.EnemyType.SHIELD and e.hp > 1)
	_expect("이어받은 포탑이 방패병의 등을 쳐서 한 발이면 끝나게 해 둔다", await _wait_for(down))
	await _shoot("hall_shield")
