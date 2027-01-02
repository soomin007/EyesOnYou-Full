extends Node
# 타이틀에서 결말을 지나 다시 타이틀로 돌아올 때까지, 한 판을 실제 장면 전환으로 끝내 본다.
# 요원은 다치지 않고 방의 길을 따라 옮겨지며, 적과 보스에게는 피해를 직접 준다. 글은 확인 키로 넘기고 단추는 눌러서 고른다.
# 재미나 난이도를 재는 도구가 아니다. 어디선가 게임이 멈추지 않는지, 화면이 빠짐없이 이어지는지만 본다.
# 90초(게임 시간) 동안 아무것도 나아가지 않으면 막힌 것으로 보고, 그때 떠 있던 것을 적는다.
#
# 실행: python tools/campaign.py [--cases destroy_lo,story_hi,...] [--lang en]. 전체 검사(tools/qa.py)에도 들어 있다.
# 환경: CAMP_CASE=<갈래>. 결말의 이름(extract_hi 부터 leave_lo 까지와 truth)이면 그 결말을 보러 간다. 앞에 easy_, hard_, story_ 가 붙으면 신입 요원, 베테랑 요원, 이야기로 한다.
#       _hi 는 VEIL이 권한 길을 늘 따르고 장치를 맡기며, _lo 는 늘 마다하고 VEIL의 배전함을 끊는다. 끝에 나온 결말이 보러 간 것과 다르면 떨어진다.
#       CAMP_WALL=<실제 시간 제한(초)>,
#       CAMP_CASE=tour 와 CAMP_TOUR=<맵,맵,...> 이면 갈림길에서 그 맵들을 차례로 골라 전부 지나간다. CAMP_CUT=1 을 함께 적으면 장치를 모두 끊기로 한 판이다,
#       CAMP_LOG=<틱> 이면 그만큼마다 요원의 자리를 적는다(어디서 막히는지 볼 때).
# EOY_LANG 을 함께 주면 지나가는 화면마다 한국어가 남은 글을 [LEAK] 으로 알린다.
# 마지막 줄: [CAMP] PASS|FAIL <갈래> 결말=<이름> 지나온 방=<목록>

const LocLeak = preload("res://tools/LocLeak.gd")
const STEP: float = 24.0          # 한 틱에 옮기는 거리(px)
const STUCK: int = 90 * 60        # 이만큼 나아가지 않으면 막힌 것이다(프레임)

var case_id: String = "extract_hi"
var level: int = Difficulty.FIELD
var tour: PackedStringArray = []  # 비어 있지 않으면 갈림길에서 이 맵들을 차례로 고른다(다 돌면 끝)
var _tick: int = 0
var _in_scene: int = 0            # 이 장면에 들어온 뒤의 프레임
var _last_scene: Node = null
var _moved_at: int = 0            # 마지막으로 나아간 프레임
var _mark: String = ""
var _started: bool = false
var _seen: Array = []             # 지나온 방
var _screens: Dictionary = {}     # 지나온 화면
var _leaks: Dictionary = {}
var _up: Array = []               # 다음 틱에 뗄 키
var _was: Vector2 = Vector2.ZERO  # 지난 틱의 요원 자리
var _held: int = 0                # 앞이 막혀 제자리걸음한 틱
var _ending: String = ""
var _over: bool = false
var _wall: int = 0                # 실제 시간으로 이만큼(ms) 지나면 그 자리의 상태를 적고 끝낸다. 0이면 재지 않는다.

func _ready() -> void:
	GameState.persist_blocked = true
	if OS.get_environment("CAMP_CASE") != "":
		case_id = OS.get_environment("CAMP_CASE")
	var hard: int = ["story", "easy", "", "hard"].find(case_id.get_slice("_", 0))
	if hard >= 0:
		level = hard
		case_id = case_id.substr(case_id.find("_") + 1)
	tour = OS.get_environment("CAMP_TOUR").split(",", false)
	_wall = int(OS.get_environment("CAMP_WALL")) * 1000
	process_mode = Node.PROCESS_MODE_ALWAYS
	_leave_scene.call_deferred()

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

func _physics_process(_delta: float) -> void:
	if _over:
		return
	_tick += 1
	for a in _up:
		_press(str(a), false)
	_up.clear()
	var sc: Node = get_tree().current_scene
	if sc == null or sc.scene_file_path == "":
		return
	if sc != _last_scene:
		_last_scene = sc
		_in_scene = 0
		_moved_at = _tick
		_screens[_name(sc)] = true
	_in_scene += 1
	if _tick % 30 == 0 and not TranslationServer.get_locale().begins_with("ko"):
		LocLeak.scan(get_tree().root, _name(sc), _leaks)
	if _tick % 60 == 0:           # 온 화면을 훑는 일이라 1초에 한 번만 본다
		var m: String = _progress(sc)
		if m != _mark:
			_mark = m
			_moved_at = _tick
		elif _tick - _moved_at > STUCK:
			_finish(false, "막힘: " + _describe(sc))
			return
		if _wall > 0 and Time.get_ticks_msec() > _wall:
			_finish(false, "시간 초과: " + _describe(sc))
			return
	match _name(sc):
		"title":
			_on_title(sc)
		"route_map":
			if _in_scene == 40 and case_id == "tour":
				if tour.is_empty():
					_finish(true, "")
					return
				var route: Dictionary = RouteData.get_route_by_id(tour[0])
				tour.remove_at(0)
				for n in 14:
					if RouteData._stage_in_range(route, n):
						GameState.current_stage = n
						break
				sc.set("pool", [route])
				if OS.get_environment("CAMP_CUT") != "":
					for kind: String in VeilDialogue.KEPT:
						GameState.held[kind] = 2
				sc.call("_on_button_pressed", 0)
			elif _in_scene == 40:
				sc.call("_on_button_pressed", _way(sc))
		"stage":
			_on_stage(sc)
		"core_tunnel":
			_hold("move_right", str(sc.get("_phase")) == "walk")
			if (sc.get("_reveal") as DriveReveal).part == "ask":
				_hold("jump", true)       # 안내가 떠 있는 동안 눌러서 드라이브를 뽑는다. 뽑히기 시작하면 손을 떼어도 이어진다
			else:
				_hold("jump", false)
				_push_on()
		"death":
			_finish(false, "다치지 않아야 하는데 사망 화면이 떴다: " + _describe(sc))
		"credits":
			if bool(sc.get("_menu_shown")):
				if _in_scene % 30 == 0:
					sc.call("_on_exit_pressed")
			else:
				_push_on()
		_:
			if _name(sc) == "ending":
				_hold("jump", bool(sc.get("sequence_complete")))      # 마지막은 길게 눌러 크레딧으로 간다
				if bool(sc.get("sequence_complete")):
					return
			if _name(sc) == "ending" and _ending == "":
				_ending = EndingResolver.resolve(GameState.disposal_choice, GameState.truth_seen, GameState.facility_kept())
			_push_on()

func _name(sc: Node) -> String:
	return sc.scene_file_path.get_file().get_basename()

# ── 타이틀 ────────────────────────────────────────────────

func _on_title(sc: Node) -> void:
	if _started:
		if _in_scene == 30:
			_finish(_ending == case_id, "결말 없이 타이틀로 돌아왔다" if _ending == "" else "" if _ending == case_id else "보러 간 결말은 " + case_id)
		return
	if _in_scene == 20:
		sc.call("_on_start_pressed")
	elif _in_scene == 60:
		_started = true
		sc.set("_level", level)
		sc.call("_start", false)

# 갈림길에서 몇째 길로 갈까. 숨은 방은 진실의 결말로만 이어지므로 그것을 보러 갈 때만 들른다.
func _way(sc: Node) -> int:
	var pool: Array = sc.get("pool")
	var told: String = str(sc.get("recommended_id")) if str(sc.get("recommended_reason")) != "" else ""
	var open: Array = []
	for i in pool.size():
		var id: String = str((pool[i] as Dictionary).get("id", ""))
		if id == "route_hidden":
			if case_id == "truth":
				return i
		elif told == "" or (id == told) == not case_id.ends_with("_lo"):
			open.append(i)
	# 갈래마다 다른 길로 가야 여러 방을 지난다.
	return 0 if open.is_empty() else int(open[absi(case_id.hash() + GameState.current_stage) % open.size()])

# ── 스테이지 ──────────────────────────────────────────────

func _on_stage(sc: Node) -> void:
	if _in_scene == 1:
		_seen.append("%s:%d" % [GameState.current_route_id.trim_prefix("route_"), GameState.current_segment])
	_push_on()
	if get_tree().paused:
		return
	var p: Node2D = sc.get("player")
	if p == null or not is_instance_valid(p):
		return
	GameState.player_hp = GameState.player_max_hp
	p.set("clear_protect", true)
	if _tick % 12 == 0:
		_hurt_all(p.global_position)
	if bool(sc.get("goal_reached")) or not get_tree().get_nodes_in_group("boss").is_empty():
		return
	if sc.get("hall") is FinalStage:
		_last_fight(p, sc.get("hall") as FinalStage)
		return
	var goal: Vector2 = sc.get("_goal_pos")
	if sc.get("hall") is CutLine and _ride(p, sc.get("hall") as CutLine):
		return
	if sc.get("hall") is CutMine and _flee(p, sc.get("hall") as CutMine):
		return
	if sc.get("hall") is CutDock:
		_board(p, sc.get("hall") as CutDock)
		return
	if GameState.current_route_id == "route_hidden":
		# 숨은 방. 첫 단말기를 켜 놓고, 말이 끝나기 전에 두 번째 단말기 앞에 먼저 가서 기다린다. 문이 열리면 그리로 들어간다.
		var ar: Object = sc.get("archive")
		var first: bool = str(ar.get("archive_active_term")) == "" and not bool(ar.get("archive_term1_done"))
		goal = Vector2(StageHiddenArchive.DOOR if bool(ar.get("door_open")) else StageHiddenArchive.SPOTS[0 if first else 1], p.global_position.y)
		_held = 0
	elif str(sc.get("_goal_type")) != "POSITION":
		return        # 다 쓰러뜨려야 끝나는 방은 제자리에서 기다린다
	var gate: Object = sc.get("mid_gate")
	var gx: float = INF
	if gate != null and str(gate.get("_mid_gate_mode")) != "" and not bool(gate.get("_mid_gate_opened")) and not bool(gate.get("_mid_gate_pass_open")):
		gx = float(gate.get("_mid_gate_x")) if p.global_position.x < float(gate.get("_mid_gate_x")) else INF
	if gx < INF and str(gate.get("_mid_gate_mode")) == "lever":
		# 레버 앞에 서서 공격으로 당긴다. 겹친 것을 알아채는 데 몇 틱이 걸린다.
		for l in get_tree().get_nodes_in_group("lever"):
			if not bool(l.get("active")) and (l as Node2D).global_position.x < gx:
				goal = (l as Node2D).global_position
				break
		if p.global_position.distance_to(goal) < 30.0:
			_held = 0        # 레버 앞에 서 있는 것은 막힌 것이 아니다
			if _tick % 30 == 0:
				_press("attack", true)
				_up.append("attack")
	# 낮은 굴이 있는 방에서 곧장 가면 굴 위의 바위에 막힌다. 어귀로 내려선 뒤에 들어간다.
	for entry in (sc.get("_map_data") as Dictionary).get("ceilings", []):
		var rock: Dictionary = entry
		if p.global_position.x < float(rock["x0"]) and p.global_position.y < float(rock["y"]) + 60.0:
			goal = Vector2(float(rock["x0"]) - 60.0, float(rock["y"]) + 100.0)
	var to: Vector2 = p.global_position.move_toward(goal, STEP)
	to.x = minf(to.x, gx - 90.0)
	# 턱이나 잔해에 막히면 점프하듯 위로 오르며 민다. 두 번 뛰어 닿는 높이(260px)를 넘는 벽은 넘지 않는다.
	_held = _held + 1 if p.global_position.distance_to(_was) < 6.0 else maxi(0, _held - 1)
	_was = p.global_position
	if _held > 8:
		to = p.global_position + Vector2(signf(goal.x - p.global_position.x) * STEP * 0.5, -STEP)
		if _held > 8 + int(260.0 / STEP):
			_held = 0
	if OS.get_environment("CAMP_LOG") != "" and _tick % int(OS.get_environment("CAMP_LOG")) == 0:
		print("[CAMP] 자리 %s -> %s 목표 %s 헛걸음 %d" % [str(p.global_position.round()), str(to.round()), str(goal.round()), _held])
	p.global_position = to
	p.set("velocity", Vector2.ZERO)

# 지하철의 선로. 하역장의 셔터는 열차가 들이받아야 부서지므로 날아서는 넘지 못한다. 신호기 앞의 지붕보다 높은 자리에서 열차를 기다렸다가 지붕에 타고, 열차가 다 설 때까지 내리지 않는다.
func _ride(p: Node2D, line: CutLine) -> bool:
	var t: CutTrain = line.train
	if OS.get_environment("CAMP_LOG") != "" and _tick % int(OS.get_environment("CAMP_LOG")) == 0:
		print("[CAMP] 열차 %s %d 요원 %s 탐=%s 단계 %d" % [t.phase() if t != null else "없음", int(t.x) if t != null else 0, str(p.global_position.round()), str(t.aboard) if t != null else "", line.part])
	if t == null or t.phase() == "DONE" or line.part > CutLine.SMASHED:
		if not case_id.ends_with("_lo") or line.relay == null or line.relay.box.done or p.global_position.x < CutLine.RELAY.x - 200.0:
			return false
		_held = 0                                # VEIL의 배전함이 끊길 때까지 그 앞에서 기다린다
		p.set("velocity", Vector2.ZERO)
		return true
	_held = 0
	if t.phase() in ["WAIT", "RIDE", "GRAB", "HALT"]:
		if not t.aboard and absf(p.global_position.x - t.x) > 200.0:      # 한 번 올려놓고, 내려앉는 것은 제 무게에 맡긴다
			p.global_position = Vector2(t.x, t.roof() - 24.0)
			p.set("velocity", Vector2.ZERO)
		elif t.phase() == "GRAB":                # 열차가 붙잡히면 지붕 앞쪽으로 가야 배전함이 총알에 닿는다
			p.global_position.x = move_toward(p.global_position.x, t.front() - 60.0, STEP * 0.3)
		return true
	p.global_position = p.global_position.move_toward(Vector2(CutLine.CALL.x - 160.0, 110.0), STEP)      # 지붕보다 낮으면 열차가 요원 뒤에 서서 기다린다
	p.set("velocity", Vector2.ZERO)
	return true

# 무너지는 터널. 마지막 턱에 서서 배전함을 끊거나 레버를 당기고, 열차의 앞머리에 서 있다가 선로가 끊기면 건너편까지 날아간다.
func _flee(p: Node2D, mine: CutMine) -> bool:
	var t: CutTrain = mine.train
	if OS.get_environment("CAMP_LOG") != "" and _tick % int(OS.get_environment("CAMP_LOG")) == 0:
		print("[CAMP] 갱도의 열차 %s %d 요원 %s 탐=%s 단계 %d" % [t.phase(), int(t.x), str(p.global_position.round()), str(t.aboard), mine.part])
	if t.phase() == "FALL" or p.global_position.x > CutMine.BRINK:
		return false
	_held = 0
	if t.phase() in ["WAIT", "RIDE"]:
		if p.global_position.x < t.front() - 150.0 or (not t.aboard and p.global_position.y < t.roof() - 200.0):      # 뛰다가 선로 위의 다리에 올라섰으면 도로 지붕에 놓는다
			p.global_position = Vector2(t.front() - 60.0, t.roof() - 24.0)
			p.set("velocity", Vector2.ZERO)
		return true
	var to: Vector2 = CutMine.LEVER
	if t.phase() == "DONE" and p.global_position.distance_to(to) < 30.0 and _tick % 30 == 0:
		_press("attack", true)
		_up.append("attack")
	p.global_position = p.global_position.move_toward(to, STEP)
	p.set("velocity", Vector2.ZERO)
	return true

# 막 2의 끝에 있는 승강장. 배전함을 그대로 지나가거나 끊고, 열차가 꺼져 있으면 레버를 당기고, 지붕에 올라타 떠난다.
func _board(p: Node2D, dock: CutDock) -> void:
	_held = 0
	var t: CutTrain = dock.train
	if t.phase() == "RIDE" or t.aboard:
		return
	var to := Vector2(CutDock.PASSED + 60.0, CutDock.CRATE.z - 40.0)      # 화물 상자보다 높이 난다
	if dock.part == CutDock.IN and case_id.ends_with("_lo") and dock.relay != null and not dock.relay.box.done:
		to.x = CutDock.RELAY.x - 220.0
	elif t.phase() == "WAIT":
		if absf(p.global_position.x - t.x) > 200.0:      # 한 번 올려놓고, 내려앉는 것은 제 무게에 맡긴다
			p.global_position = Vector2(t.x, t.roof() - 24.0)
			p.set("velocity", Vector2.ZERO)
		return
	elif dock.part != CutDock.IN and t.by_hand:
		to.x = CutDock.LEVER.x
		if absf(p.global_position.x - to.x) < 30.0:
			to.y = CutDock.LEVER.y
		if p.global_position.distance_to(CutDock.LEVER) < 30.0 and _tick % 30 == 0:
			_press("attack", true)
			_up.append("attack")
	p.global_position = p.global_position.move_toward(to, STEP)
	p.set("velocity", Vector2.ZERO)

# 최종 보스전. 케이블과 두건은 _hurt_all 이 친다. 마지막 케이블은 어디서 쏘아도 끊기고, 이기면 바닥으로 내려와 오른쪽 터널로 걸어 나간다.
func _last_fight(p: Node2D, fight: FinalStage) -> void:
	var to: Vector2 = p.global_position
	if fight.way_out.open:
		to = Vector2(FinalExit.MOUTH.get_center().x, FinalStage.FLOOR)
	p.global_position = p.global_position.move_toward(to, STEP * 0.3)

# 배전함은 총알이 닿는 거리에 왔을 때 손을 댄 것으로 친다. 방에 들어서자마자 멀리 있는 것까지 열면 하역장의 것이 먼저 열려서 열차가 가야 할 차례가 뒤섞인다.
# 끊기로 한 장치의 함과 VEIL 의 함(끊기로 하는 판)은 쏜다.
func _hurt_all(from: Vector2) -> void:
	var done: Dictionary = {}
	for n in get_tree().get_nodes_in_group("cut_box"):
		var b := n as CutBox
		if not b.done and not b.veils and b.hands and b.stage != null and b.global_position.distance_to(from) < 495.0:
			b.touch()
	for g in ["enemy", "boss", "boss_hittable"]:
		for n in get_tree().get_nodes_in_group(g):
			if done.has(n) or not n.has_method("take_damage") or n.is_queued_for_deletion() or n is NightLamp:
				continue
			if n is CutBox and ((n as CutBox).hands and not (n as CutBox).veils or (n as CutBox).veils and not case_id.ends_with("_lo") or (n as Node2D).global_position.distance_to(from) > 495.0):
				continue
			done[n] = true
			var hard: bool = n.is_in_group("boss") or n.is_in_group("boss_hittable")
			# 방패는 앞에서 막으므로 양쪽에서 한 번씩 준다.
			n.call("take_damage", 6 if hard else 99, 1)
			if is_instance_valid(n):
				n.call("take_damage", 6 if hard else 99, -1)

# ── 글과 단추 ─────────────────────────────────────────────

# 떠 있는 것을 하나 넘긴다. 단추가 있으면 갈래에 맞는 것을 누르고, 없으면 확인 키를 누른다.
func _push_on() -> void:
	if _tick % 8 != 0:
		return
	var bs: Array = []
	_buttons(get_tree().root, bs)
	if bs.is_empty():
		# 브리핑과 자막은 점프로, 대화 창과 문서는 확인 키로 넘어간다.
		var k: String = "jump" if (_tick / 8) % 2 == 0 else "ui_accept"
		_press(k, true)
		_up.append(k)
		return
	if _tick % 40 != 0:
		return        # 화면이 자리 잡을 틈
	for page in get_tree().root.find_children("*", "Control", true, false):
		if page is DisposalChoiceOverlay.Page:
			var ids: Array = [GameState.DISPOSAL_EXTRACT, GameState.DISPOSAL_DESTROY, GameState.DISPOSAL_CONCEAL, GameState.DISPOSAL_LEAVE]
			var at: int = maxi(0, ["extract", "destroy", "conceal", "leave"].find(case_id.get_slice("_", 0)))
			var picked: Callable = (page as DisposalChoiceOverlay.Page).on_picked
			DisposalChoiceOverlay._finish((page as DisposalChoiceOverlay.Page).host_layer, str(ids[at]), picked)
			return
	(bs[0] as Button).pressed.emit()

func _buttons(n: Node, out: Array) -> void:
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is Button and not (n as Button).disabled and (n as Button).focus_mode != Control.FOCUS_NONE:
		out.append(n)
	for c in n.get_children():
		_buttons(c, out)

func _press(action: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	Input.parse_input_event(e)

func _hold(action: String, on: bool) -> void:
	if on != Input.is_action_pressed(action):
		_press(action, on)

# ── 나아가는지 보기 ───────────────────────────────────────

func _progress(sc: Node) -> String:
	if _name(sc) != "stage":
		return _name(sc) + ":" + _words()
	var p: Node2D = sc.get("player")
	var at: String = "%d" % int(p.global_position.distance_to(sc.get("_goal_pos")) / 60.0) if p != null and is_instance_valid(p) else ""
	var hp: String = ""
	for g in ["boss", "boss_hittable"]:
		for n in get_tree().get_nodes_in_group(g):
			hp += str(n.get("hp")) + ","
	var fight := sc.get("hall") as FinalStage
	if fight != null and is_instance_valid(fight.boss):
		hp += str(fight.boss.hp)
	return "%s:%d:%s:%s:%d:%s" % [GameState.current_route_id, GameState.current_segment, at, hp, get_tree().get_nodes_in_group("enemy").size(), _words()]

# 화면에 떠 있는 글의 앞부분. 글이 바뀌면 나아가고 있는 것이다.
func _words() -> String:
	var out: Array = []
	_collect(get_tree().root, out)
	return "/".join(out).left(400)

func _collect(n: Node, out: Array) -> void:
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return
	if n is Label and (n as Label).text.length() > 6:
		out.append((n as Label).text.left(24) + str((n as Label).visible_characters))
	elif n is RichTextLabel:
		out.append(str((n as RichTextLabel).visible_characters) + (n as RichTextLabel).get_parsed_text().left(24))
	for c in n.get_children():
		_collect(c, out)

func _describe(sc: Node) -> String:
	var d: String = _name(sc)
	if _name(sc) == "stage":
		var p: Node2D = sc.get("player")
		var foes: Array = []
		for e in get_tree().get_nodes_in_group("enemy"):
			foes.append("%s@%d,%d" % [str(e.get("kind") if e.get("kind") != null else e.name), int((e as Node2D).global_position.x), int((e as Node2D).global_position.y)])
		d += " %s 방%d 요원=%s 골=%s 멈춤=%s 관문=%s 적=%s" % [GameState.current_route_id, GameState.current_segment,
			str(p.global_position.round()) if p != null and is_instance_valid(p) else "없음", str(sc.get("_goal_pos")), str(get_tree().paused),
			str(sc.get("mid_gate").get("_mid_gate_mode")), ",".join(foes.slice(0, 8))]
		var fight := sc.get("hall") as FinalStage
		if fight != null and is_instance_valid(fight.boss):
			d += " 최종 보스 단계=%d 체력=%d 장면=%s 나가는 길=%s" % [FinalRun.chapter, fight.boss.hp, str(fight.scene), str(fight.way_out.open)]
	return d + " 글=" + _words().left(300)

func _finish(ok: bool, why: String) -> void:
	_over = true
	print("[CAMP] %s %s 결말=%s 게임 %d초, 실제 %d초 화면=%s 지나온 방(%d)=%s%s" % ["PASS" if ok else "FAIL", case_id, _ending, _tick / 60.0, Time.get_ticks_msec() / 1000.0,
		",".join(_screens.keys()), _seen.size(), " ".join(_seen), "" if why == "" else " | " + why])
	get_tree().quit(0 if ok else 1)
