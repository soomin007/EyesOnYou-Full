extends "res://tools/CampaignSmoke.gd"
# 손재주가 다른 봇이 진짜 하트로 막을 끝까지 해 본다(python tools/hand_play.py).
# 방마다 하트를 넉넉히 주고 재는 tools/FunProbe.gd 로는 처음 하는 사람이 막을 넘기는지 알 수 없었다. 여기서는 하트 셋을 막의 끝까지 들고 가고,
# 쓰러지면 게임의 규칙대로 막의 처음부터 다시 하며, 레벨업 카드도 실제로 받는다. 화면 전환은 CampaignSmoke 의 것을 그대로 쓴다.
#
# 환경: HAND_KIND=new|usual|deft|hold (tools/BotHand.gd), HAND_SEED=<번호>, HAND_ACT=<막, 0부터>, HAND_TRIES=<이만큼 쓰러지면 그만둔다>,
#       HAND_ROUTES=<맵,맵,...> 이면 갈림길에서 그 맵이 나왔을 때 고른다, HAND_LEVEL=<난이도, 0부터. 적지 않으면 현장 요원>
#       HAND_ONLY=<맵> 이면 막을 처음부터 하지 않고 그 맵 하나만 한다. 하트 셋으로 들어가고, 쓰러지면 쓰러진 방의 처음부터 하트를 채워 다시 한다. 방을 고치면서 빨리 재는 데 쓴다.
#       <맵>:<방, 0부터> 로 적으면 그 방 하나만 한다. 건너뛴 방에서 받았을 카드를 방마다 두 장씩 받고 들어가고, 그 방을 끝내면 판이 끝난다
#       HAND_HERE=1 이면 쓰러진 방의 처음부터 다시 한다(이것도 아직 없는 규칙이다)
#       HAND_WHOLE=1 이면 막 1부터 HAND_ACT 의 막까지 이어서 한다. 아니면 HAND_ACT 의 막만 한다. 앞의 막에서 받았을 카드(LEVEL_AT)와 정했을 장치를 쥐고 들어가고, 보스 앞에서 끝낸다
# 마지막 줄: [HAND] DONE {json}

const LIMIT: float = 1500.0       # 한 판의 게임 시간(초). 넘으면 거기까지만 적는다
const LEVEL_AT: Array[int] = [1, 6, 11, 14, 17]      # 막마다 들어설 때의 레벨. 막 1부터 이어서 한 판을 재어 얻었다(docs/design/growth_system.md)

var _hand: String = "usual"
var _dice: int = 0
var _act: int = 0
var _tries: int = 8
var _wants: PackedStringArray = []
var _only: Dictionary = {}        # HAND_ONLY 의 맵
var _seg: int = -1                # HAND_ONLY 를 <맵>:<방> 으로 적었을 때의 방. 0부터 센다
var _dealt: bool = false          # 그 방으로 건너뛰었다
var _wait: int = 0                # 방에 들어서서 이만큼(프레임)은 가만히 있는다
var _jumped: bool = false
var _bot: BotDriver = null
var _room: Dictionary = {}        # 지금 방 {id, seg, t, hits, hp}
var _rooms: Array = []            # 지나온 방들. 쓰러진 방도 들어간다
var _falls: Array = []            # 쓰러진 자리들
var _blows: Array = []            # 맞은 것 하나하나
var _deaths: int = 0
var _hits: int = 0
var _hp: int = 0
var _shards: int = 0              # 이 방에서 얻은 회복 조각
var _had: int = 0
var _for: int = 0                 # 봇을 넣은 방 장면
var _back: Dictionary = {}        # HAND_HERE 로 되돌아갈 자리
var _play_t: int = 0              # 방 안에서 움직인 프레임
var _felled: Dictionary = {"butt": 0, "gun": 0, "mg": 0, "rifle": 0}      # 무엇으로 쓰러뜨렸는가. butt 는 개머리(CloseHit), mg 와 rifle 은 주운 총
var _guns: Dictionary = {"fell": 0, "took": 0, "left": 0}      # 바닥에 떨어진 총, 주운 총, 다 쏘지 않고 버린 탄
var _luck: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_hand = OS.get_environment("HAND_KIND")
	_dice = int(OS.get_environment("HAND_SEED"))
	_act = int(OS.get_environment("HAND_ACT"))
	_tries = maxi(1, int(OS.get_environment("HAND_TRIES")))
	_wants = OS.get_environment("HAND_ROUTES").split(",", false)
	if OS.get_environment("HAND_ONLY") != "":
		var want: PackedStringArray = OS.get_environment("HAND_ONLY").split(":")
		_only = RouteData.get_route_by_id(want[0])
		_seg = int(want[1]) if want.size() > 1 else -1
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is Enemy:
			(n as Enemy).killed.connect(func(_at: Vector2) -> void: _felled["butt" if (n as Enemy).butted else _in_hand()] += 1)
		elif n is FallenArm and (n as FallenArm)._life < 0.0:
			_guns["fell"] += 1
			(n as FallenArm).taken.connect(func(_kind: String) -> void: _guns["took"] += 1))
	_luck.seed = 4001 + _dice * 7919
	seed(20261230 + _dice * 7919)
	super()

func _on_title(sc: Node) -> void:
	if _in_scene == 20:
		sc.call("_on_start_pressed")
	elif _in_scene == 60:
		_started = true
		if OS.get_environment("HAND_LEVEL") != "":
			sc.set("_level", int(OS.get_environment("HAND_LEVEL")))
		sc.call("_start", false)

func _way(sc: Node) -> int:
	if not _only.is_empty():
		sc.set("pool", [_only])
		return 0
	var pool: Array = sc.get("pool")
	var open: Array = []
	for i in pool.size():
		var id: String = str((pool[i] as Dictionary).get("id", ""))
		if _wants.has(id):
			return i
		if id not in ["route_hidden", "route_lab", "route_core_recovery"]:      # 숨은 방은 기록을 읽는 방이라 봇이 나오지 못한다
			open.append(i)
	if open.is_empty():
		_done("PASS")                        # 보스전은 따로 잰다(SentinelAudit, final_play.py)
		return 0
	return int(open[_luck.randi_range(0, open.size() - 1)])

# 브리핑이 뜨면 재려는 자리로 건너간다. HAND_ONLY 의 맵이 나오는 스테이지이거나, 그 막의 처음이다.
# 게임은 브리핑으로 가기 바로 앞에서 레벨과 기술을 모두 되돌린다(GameState.start_main_game). 타이틀에서 쥐여 준 것은 그때 사라진다.
func _jump() -> void:
	_jumped = true
	var from: int = GameState.act_start_stage(_act)
	var at: int = from
	if not _only.is_empty():
		if str(_only["id"]) == SceneRouter.FIRST_ROUTE:
			return                           # 첫 맵은 게임이 알아서 데려간다. 같은 스테이지의 다른 맵(외벽 옥상)은 지도에서 고른다
		while at < from + 2 and not RouteData._stage_in_range(_only, at):
			at += 1
	_grow(at - from)
	GameState.current_stage = at
	GameState.player_hp = GameState.effective_max_hp()
	GameState.capture_act_checkpoint()
	SceneRouter.go(get_tree(), SceneRouter.ROUTE_MAP)

# 앞의 막과 스테이지에서 받았을 카드를 아무거나 골라 받고, 지나온 맵과 정했을 장치를 적어 둔다.
func _grow(into: int) -> void:
	GameState.route_history = []
	for n in range(GameState.act_start_stage(_act) + into):
		var ways: Array = RouteData.ALL_ROUTES.filter(func(r: Dictionary) -> bool: return RouteData._stage_in_range(r, n) and not GameState.route_history.has(str(r["id"])) and str(r["id"]) != str(_only.get("id", "")))
		GameState.route_history.append(str((ways[_luck.randi_range(0, ways.size() - 1)] as Dictionary)["id"]) if not ways.is_empty() else "")
	if _act == 0:
		return
	for a in _act:
		GameState.current_stage = GameState.act_start_stage(a)      # 카드의 단계는 막마다 열린다
		_deal(LEVEL_AT[a + 1] - LEVEL_AT[a])
	GameState.current_stage = GameState.act_start_stage(_act)
	_deal(into * (2 if _act < 3 else 1))
	GameState.hold(["gun", "train"], _luck.randi_range(1, 2))
	if _act > 1:
		GameState.hold(["steam", "spark", "weight"], _luck.randi_range(1, 2))

func _physics_process(delta: float) -> void:
	if _over:
		return
	var sc: Node = get_tree().current_scene
	if not _jumped and (not _only.is_empty() or _act > 0 and OS.get_environment("HAND_WHOLE") == "") and _started and sc != null and _name(sc) == "briefing":
		_jump()
		return
	if _started and sc != null and _name(sc) != "stage" and (GameState.act_for_stage(GameState.current_stage) > _act or not _only.is_empty() and _rooms.size() > 0 and str(_rooms[-1]["end"]) == "GOAL"):
		_done("PASS")
		return
	if _tick > int(LIMIT * 60.0):
		_done("TIME")
		return
	super(delta)
	if _seg > 0 and _rooms.is_empty() and GameState.current_route_id == str(_only.get("id", "")) and (sc == null or _name(sc) != "stage"):
		GameState.current_segment = _seg      # 길을 고른 다음이고 방이 열리기 전이다
		if not _dealt:
			_dealt = true
			_deal(_seg * (2 if _act == 0 else 1))

# 건너뛴 방에서 받았을 카드. 막 1에서는 방 하나를 지날 때마다 둘쯤, 그 뒤로는 하나쯤 받았다.
func _deal(count: int) -> void:
	for i in count:
		var cards: Array = SkillSystem.roll_choices(GameState.skills)
		if cards.is_empty():
			return
		var card: Dictionary = cards[_luck.randi_range(0, cards.size() - 1)]
		GameState.add_skill(str(card["id"]))
		GameState.player_level += 1

func _on_stage(sc: Node) -> void:
	if get_tree().paused:
		if _bot != null and is_instance_valid(_bot):
			_bot._release_all()
		if GameState.death_count > _deaths:
			_fell(sc)
		_push_on()
		return
	if sc.get_instance_id() != _for:      # 방이 멈춘 채로 열리기도 하므로 장면이 바뀐 것을 보고 넣는다
		_for = sc.get_instance_id()
		_enter(sc)
	if _room.is_empty():
		return
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			_bot.process_mode = Node.PROCESS_MODE_PAUSABLE
	_play_t += 1
	_room["t"] = int(_room["t"]) + 1
	if GameState.hits_taken > _hits:
		_room["hits"] = int(_room["hits"]) + GameState.hits_taken - _hits
		_hits = GameState.hits_taken
		_blows.append(_blow(sc))
	if GameState.heal_shards > _had:
		_shards += GameState.heal_shards - _had
	_had = GameState.heal_shards
	if OS.get_environment("HAND_LOG") != "" and _play_t % int(OS.get_environment("HAND_LOG")) == 0:
		_trace(sc)
	if bool(sc.get("goal_reached")):
		_leave("GOAL")
		if _seg >= 0:
			_done("PASS")
	elif int(_room["t"]) > 240 * 60:
		_leave("STUCK")
		_done("STUCK")

func _in_hand() -> String:
	var p := get_tree().get_first_node_in_group("player") as Player
	return (p.arm as HeldArm).kind if p != null and p.arm is HeldArm else "gun"

# 무엇에 어떻게 맞았는가. near 는 가장 가까운 적까지의 거리다. 가까우면 총알이 아니라 개머리나 방패에 맞은 것이다.
func _blow(sc: Node) -> Dictionary:
	var p := sc.get("player") as CharacterBody2D
	var near: float = 9999.0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node2D and (e as Node2D).get("dead") != true:
			near = minf(near, (e as Node2D).global_position.distance_to(p.global_position))
	return {"id": str(_room["id"]) + ":" + str(_room["seg"]), "x": int(p.global_position.x), "y": int(p.global_position.y), "by": GameState.hurt_by, "near": int(near),
		"air": not p.is_on_floor(), "vx": int(p.velocity.x), "t": snappedf(float(_room["t"]) / 60.0, 0.1), "act": str(_bot.hand.get("last")) if _bot != null and _bot.hand != null else ""}

# HAND_LOG=<틱> 이면 그만큼마다 요원과 가까운 적, 누르고 있는 키를 적는다.
func _trace(sc: Node) -> void:
	var p := sc.get("player") as CharacterBody2D
	var foes: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node2D and (e as Node2D).get("dead") != true and absf((e as Node2D).global_position.x - p.global_position.x) < 700.0:
			foes.append("%d,%d%s" % [int((e as Node2D).global_position.x), int((e as Node2D).global_position.y), "!" if (e as Node).get("harmless") == true else ""])
	var keys: Array = []
	for k in ["move_left", "move_right", "move_down", "jump", "attack", "dash"]:
		if Input.is_action_pressed(k):
			keys.append(k.trim_prefix("move_"))
	print("[HAND] t %.1f %s x %d y %d vx %d hp %d %s 표적 %s 적 %s" % [float(_room["t"]) / 60.0, str(_room["id"]), int(p.global_position.x), int(p.global_position.y), int(p.velocity.x), GameState.player_hp,
		"+".join(keys), str(_bot._tgt_id != 0 and _bot._tgt_t > 0.0), " ".join(foes)])

# 지금까지 얻은 경험치를 모두 더한 것
func _gained() -> int:
	var sum: int = GameState.player_xp
	for lv in range(1, GameState.player_level):
		sum += GameState.XP_PER_LEVEL + lv * 2
	return sum

func _enter(sc: Node) -> void:
	_hits = GameState.hits_taken
	_shards = 0
	_had = GameState.heal_shards
	_back = {"current_stage": GameState.current_stage, "current_route_id": GameState.current_route_id, "current_route_risk": GameState.current_route_risk, "current_segment": GameState.current_segment, "route_history": GameState.route_history.duplicate()}
	_room = {"id": GameState.current_route_id.trim_prefix("route_"), "seg": GameState.current_segment, "t": 0, "hits": 0, "hp": GameState.player_hp, "try": _falls.size(), "lv": GameState.player_level, "xp": _gained()}
	_bot = BotDriver.new()
	# 같은 방에 다시 들어오면 게임의 난수도 처음부터 다시 간다. 손이 정확한 봇은 매번 똑같이 움직여서 여덟 판이 한 판과 같았다. 나서는 때를 판마다 다르게 한다.
	_wait = 1 + (_dice * 13 + _falls.size() * 29) % 60
	# HAND_PLUS=<떼의 줄 JSON> 이면 방 자료를 고치지 않고 그 줄을 더 부른다. 떼를 어디에 더 넣을 수 있는지 재 볼 때 쓴다.
	if OS.get_environment("HAND_PLUS") != "" and (_seg < 0 or GameState.current_segment == _seg):
		var data: Dictionary = sc.get("_map_data")
		var lines: Array = (data.get("rush", []) as Array).filter(func(l: Dictionary) -> bool: return not l.has("plus"))
		data["rush"] = lines + (JSON.parse_string(OS.get_environment("HAND_PLUS")) as Array)
		(sc.get("rush") as StageRush).arm()
	_bot.process_mode = Node.PROCESS_MODE_DISABLED
	_bot.luck = _dice + _tick
	(load("res://tools/BotHand.gd") as GDScript).new(_hand, _dice * 31 + _rooms.size()).call("take", _bot)
	sc.add_child(_bot)
	_bot.setup(sc)

func _leave(how: String) -> void:
	if _room.is_empty():
		return
	_room["end"] = how
	var p := get_tree().get_first_node_in_group("player") as Player
	if how == "GOAL" and GameState.room_ahead().is_empty() and p != null and p.arm is HeldArm:
		_guns["left"] += (p.arm as HeldArm).left
	_room["t"] = snappedf(float(_room["t"]) / 60.0, 0.1)
	_room["left"] = GameState.player_hp
	_room["shards"] = _shards
	var props: Variant = get_tree().current_scene.get("gimmicks") if get_tree().current_scene != null else null
	var core: Variant = (props as Object).get("_defense_core") if props is Object else null
	if core is Object and is_instance_valid(core):
		_room["core"] = snappedf(float((core as Object).get("_hp")), 0.5)      # 지키던 코어에 남은 체력
	_room["xp"] = _gained() - int(_room["xp"])      # 이 방에서 얻은 경험치. 방을 끝낸 보상은 다음에 들어오므로 빠진다
	_rooms.append(_room)
	_room = {}
	_wait = 0
	if _bot != null and is_instance_valid(_bot):
		_bot.stop()
	_bot = null

func _fell(sc: Node) -> void:
	_deaths = GameState.death_count
	var p: Node2D = sc.get("player")
	var at: Vector2 = p.global_position if p != null and is_instance_valid(p) else Vector2.ZERO
	_falls.append({"id": str(_room.get("id", "")), "seg": int(_room.get("seg", 0)), "x": int(at.x), "y": int(at.y), "by": "코어" if GameState.core_lost else GameState.hurt_by})
	if not _room.is_empty():
		_room["hits"] = int(_room["hits"]) + GameState.hits_taken - _hits
	_leave("FELL")
	if OS.get_environment("HAND_HERE") == "1" or not _only.is_empty():
		for key: String in _back:
			GameState.set(key, _back[key])
		GameState.death_restart_in_place = true
	if _falls.size() >= _tries:
		_done("GAVE_UP")

# 레벨업 카드는 아무거나 고른다. 처음 하는 사람은 무엇이 좋은지 모른다.
func _push_on() -> void:
	if _tick % 40 == 0:
		var bs: Array = []
		_buttons(get_tree().root, bs)
		var cards: Array = bs.filter(func(b: Button) -> bool: return b.text == "" and b.get_child_count() > 0)
		if get_tree().paused and cards.size() > 1:
			(cards[_luck.randi_range(0, cards.size() - 1)] as Button).pressed.emit()
			return
	super()

func _finish(ok: bool, why: String) -> void:
	var sc: Node = get_tree().current_scene
	if not ok and sc != null and _name(sc) == "death":      # 지키던 코어가 부서지면 방 위에 겹쳐 뜨지 않고 장면이 바뀐다. 이것도 쓰러진 것으로 센다
		if GameState.death_count > _deaths:
			_fell(sc)
		_push_on()
		return
	_done(("PASS" if ok else "FAIL") + " " + why)

func _done(how: String) -> void:
	if _over:
		return
	_over = true
	print("[HAND] DONE ", JSON.stringify({"hand": _hand, "felled": _felled, "guns": _guns, "seed": _dice, "act": _act, "end": how, "falls": _falls, "blows": _blows, "rooms": _rooms, "play": snappedf(_play_t / 60.0, 0.1), "level": GameState.player_level}))
	get_tree().quit()
