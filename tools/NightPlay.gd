extends Node

# 어두운 방을 적어 준 대로 해 보는 하니스. 사람이 할 법한 길을 몇 가지 적어 두고(tools/night_play.py 의 WAYS 와 ROOMS),
# 그 길로 정말 끝까지 갈 수 있는지, 그동안 누가 언제 요원을 봤는지, 화면이 어떻게 보이는지 확인한다.
#
# 환경 변수
#   EOY_NIGHT_ROOM  비우면 시험판의 첫 방, alley 면 시험판의 둘째 방. "parking_lot" 이나 "sewers:1"(이어지는 방의 둘째 방)이면 본편의 그 방
#   NIGHT_SKILLS    본편의 방에 들고 들어갈 스킬. "dash,double_jump,fire_boost:2" 처럼 적는다. 비우면 할 일의 맨 앞에 적은 "with" 를 따르고,
#                   그것도 없으면 대시도 더블 점프도 없이 들어간다
#   NIGHT_PLAN  ";" 로 나눈 할 일. 아래 _step 의 이름을 쓴다
#   NIGHT_OUT   그림을 둘 폴더. 비우면 그림 없이 돈다
#   NIGHT_FILM  처음,끝,간격(프레임). 그 사이를 일정한 간격으로 찍는다
#   NIGHT_HP    체력. 비우면 규칙대로(시험판 2칸, 본편 3칸)
#   NIGHT_FROM  몇째 만남부터 시작할지(0 부터)
#   NIGHT_CARDS 1 이면 할 일 대신 시작 화면과 끝 화면을 진짜 첫 화면(Main)에서부터 지나가 본다. EOY_TRY=dark 와 함께 준다
#   BOT_CUTS    0 이면 _casual 이 조명의 배전함을 못 본 체한다. 비우면 불이 켜졌을 때 VEIL 이 겨눠 주는 대로 쏜다
#   NIGHT_FLOW  1 이면 할 일 대신 본편의 방에 지도에서 들어갔다가 나가기까지를 진짜 화면들로 지나가 본다(_flow)
#   SHOT_TOUCH  1 이면 폰에서 보이는 대로. 터치 단추가 뜨고 바닥이 올라온다
#
# 할 일
#   with 스킬,스킬  본편의 방에 들고 들어갈 스킬. 맨 앞에만 적는다
#   go X            X 까지 걷는다(5초가 지나면 그만둔다)      dash            구른다
#   wait S          S 초 서 있는다                            pic 이름        그림을 찍는다
#   tap 동작        한 번 누른다                              hold / free 동작 누르고 있는다 / 뗀다
#   face l|r        돌아선다                                  hop X           왼쪽이나 오른쪽을 누른 채 뛰어서 X 로 간다. 꼭대기에서 한 번 더 뛴다
#   leap X          hop 과 같으나 한 번만 뛴다. 상자를 넘을 때 쓴다
#   chase I S       그 경비 쪽으로 걸어가 소리 없이 쓰러뜨린다. S 초가 지나면 그만둔다
#   until 조건 S    조건이 맞을 때까지 S 초까지 기다린다(_true)
#   put X Y         그 자리로 옮겨 놓는다. 규칙 하나만 떼어 볼 때 쓴다
#   expect 조건 0   조건이 맞지 않으면 FAIL 을 적는다. 조건은 until 과 같다
#   casual S N      처음 하는 사람을 흉내 내어 S 초 동안 한다(_casual). N 은 주사위의 씨앗이다
#   rush S          고른 스킬을 믿고 달리는 사람을 흉내 내어 S 초 동안 한다(_rush)
#   cut I …        밝게 시작하는 방에서, 적어 준 적을 먼저 쓰러뜨리고 온 것으로 치고 차단기를 내린다. 불이 꺼지고 VEIL 이 말할 때까지는 until night 로 기다린다
#   fall            그 자리에서 쓰러진다
#   learn 이름      시험판의 스킬을 익힌다(NightSkills)
#   say 글          기록에 적는다

const LIMIT: float = 150.0
const AT_HAND: float = 125.0     # chase 가 뛰어드는 거리. '제압'이 뜨는 거리(NightRules.CLOSE 150)에서 글씨를 보고 누르기까지 달려온 만큼을 뺐다

var _t: float = 0.0
var _frame: int = 0
var _out: String = OS.get_environment("NIGHT_OUT")
var _film: PackedStringArray = OS.get_environment("NIGHT_FILM").split(",", false)
var _stage: Node = null
var _moods: Dictionary = {}
var _was: Dictionary = {}
var _done: bool = false
var _shots: int = 0
var _main: bool = false          # 본편의 방인가
var _night: StageNight = null
var _hp: int = 0
var _lost: int = 0               # 지금까지 잃은 체력
var _xp: int = 0
var _got: int = 0                # 지금까지 받은 경험치

func _ready() -> void:
	GameState.persist_blocked = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null
	if OS.get_environment("SHOT_TOUCH") == "1":
		OrientationGuard.set("_touch_cached", 1)
	if OS.get_environment("NIGHT_CARDS") == "1":
		_cards.call_deferred()
	elif OS.get_environment("NIGHT_FLOW") == "1":
		_flow.call_deferred(OS.get_environment("EOY_NIGHT_ROOM"))
	else:
		_run.call_deferred()

func _p() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func _note(what: String) -> void:
	var p := _p()
	print("[NIGHT] %6.2f x=%4d y=%3d %s" % [_t, int(p.global_position.x) if p != null else -1, int(p.global_position.y) if p != null else -1, what])

# 본편의 방을 연다. 그 방이 처음 나오는 스테이지이고 체력은 셋이다.
func _enter(raw: String, skills: String) -> void:
	var cut: PackedStringArray = raw.split(":")
	var route: Dictionary = RouteData.get_route_by_id("route_" + cut[0])
	if route.is_empty():
		print("ERROR: 없는 방: ", raw)
	GameState.start_main_game()
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.learn("heal")      # 앞의 밝은 방에서 이미 들은 말이다
	for s in 15:
		if RouteData._stage_in_range(route, s):
			GameState.current_stage = s
			break
	GameState.record_route_choice(route, "")
	GameState.current_segment = int(cut[1]) if cut.size() > 1 else 0
	GameState.skills = {}
	for item in skills.split(",", false):
		var one: PackedStringArray = item.split(":")
		GameState.skills[one[0]] = int(one[1]) if one.size() > 1 else 1
	GameState.player_hp = mini(GameState.player_hp, GameState.effective_max_hp())     # 4막부터는 한 칸이 잠겨 있다

func _run() -> void:
	var plan: PackedStringArray = OS.get_environment("NIGHT_PLAN").split(";", false)
	var skills: String = ""
	if not plan.is_empty() and plan[0].strip_edges().begins_with("with "):
		skills = plan[0].strip_edges().trim_prefix("with ")
		plan.remove_at(0)
	if OS.get_environment("NIGHT_SKILLS") != "":
		skills = OS.get_environment("NIGHT_SKILLS")
	var room: String = OS.get_environment("EOY_NIGHT_ROOM")
	_main = room != "" and room != "alley"
	if _main:
		_enter(room, skills)
	else:
		Trial.arm()
	GameState.sfx_captions = OS.get_environment("NIGHT_CAPTIONS") == "1"
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	GameState.bot_headless = true
	if OS.get_environment("NIGHT_HP") != "":
		GameState.player_max_hp = int(OS.get_environment("NIGHT_HP"))
		GameState.player_hp = GameState.player_max_hp
	seed(20261224)
	_stage = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
	_stage.process_mode = Node.PROCESS_MODE_PAUSABLE       # 이 도구는 세계가 멈춰도 돈다. 물려받게 두면 멈춘 세계가 계속 움직인다
	add_child(_stage)
	await get_tree().physics_frame
	_night = NightRules.stage if NightRules.on else (_stage as Stage).night
	if not NightRules.on and _night.breaker == null:
		print("ERROR: 어두운 방이 아니다: ", room)
		get_tree().quit()
		return
	var from: int = int(OS.get_environment("NIGHT_FROM"))
	if from > 0 and _night.breaker != null:
		await _step(PackedStringArray(["cut"]))
		await _step(PackedStringArray(["until", "night", "3"]))
	elif from > 0:
		_night.skip_to(from)
		await get_tree().physics_frame
	for raw in plan:
		var words: PackedStringArray = raw.strip_edges().split(" ", false)
		if words.is_empty() or _done or _t > LIMIT:
			continue
		await _step(words)
	await _hold(0.4)
	_note("끝. 출구 %s, 쓰러진 횟수 %d, 쏜 횟수 %d, 남은 경비 %d%s" % ["닿음" if _stage.get("goal_reached") else "못 닿음", _night.falls, _shots, _night.living().size(),
		", 잃은 체력 %d, 받은 경험치 %d" % [_lost, _got] if _main else ""])
	var lost: Array = RoomPages.unlisted(GameState.current_route_id, GameState.current_segment)      # 웹에서는 미리 받지 않은 그림이 예전 모습으로 나온다
	var next: Array[String] = RoomPages.needs(GameState.current_route_id, GameState.current_segment + 1)      # 이어지는 방의 그림은 이 방을 걷는 동안 받아 둔다
	lost = lost.filter(func(id: String) -> bool: return not next.has(id))
	if not lost.is_empty():
		print("ERROR: 미리 받을 목록에 없는 그림: ", lost)
	print("[NIGHT] DONE")
	get_tree().quit()

# ─── 시작 화면과 끝 화면 ───

var _bad: int = 0

func _expect(what: String, ok: bool, extra: String = "") -> void:
	_bad += 0 if ok else 1
	print("[NIGHT] %s %s %s" % ["PASS" if ok else "FAIL", what, extra])

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

# 조건이 맞을 때까지 기다린다. 멈춘 동안에도 돈다.
func _wait_for(ok: Callable, most: int = 600) -> bool:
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

func _clock_gone() -> bool:
	var clocks: Array = get_tree().root.find_children("NightClock*", "", true, false)
	return not clocks.is_empty() and clocks.all(func(c: Node) -> bool: return (c as Control).modulate.a <= 0.0)

func _chosen() -> String:
	var b := get_viewport().gui_get_focus_owner() as Button
	return b.text if b != null else ""

func _cards() -> void:
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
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
	var was: Vector2 = p.global_position
	await _frames(40)
	_expect("시작하는 순간에 총이 나가거나 뛰지 않는다", p.shots_fired == 0 and p.global_position.distance_to(was) < 4.0)
	await _shoot("play")
	# 쫓기면서 만남을 지나 쓰러진 사람에게도 스킬은 주되, 다시 선 자리에서 한숨 돌린 뒤에 띄운다
	NightRules.stage.alarm._raise(p)
	await _frames(40)
	p.global_position = Vector2(1420.0, 599.0)
	await _wait_for(func() -> bool: return NightRules.stage.now == 1, 30)
	NightRules.stage.fall()
	_expect("만남을 지나면 스킬을 고르는 화면이 뜬다", await _wait_for(_card_up, 300) and get_tree().paused)
	_expect("그때는 불도 꺼져 있고 시계도 없다", NightRules.stage.alarm.glow == 0.0 and _clock_gone(), str(NightRules.stage.alarm.glow))
	await _frames(75)
	await _shoot("pick1")
	await _key(KEY_ENTER)
	_expect("고르면 바로 익히고 방이 움직인다", await _wait_for(func() -> bool: return not _card_up() and not get_tree().paused, 60) and NightSkills.has("mark"), str(NightSkills.owned))
	await _frames(20)
	p.global_position = Vector2(2510.0, 599.0)
	await _wait_for(_card_up, 120)
	await _frames(75)
	await _shoot("pick2")
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	_expect("둘째 만남 뒤에는 다른 셋이 나온다", await _wait_for(func() -> bool: return not _card_up(), 60) and NightSkills.has("sweep"), str(NightSkills.owned))
	await _frames(20)
	NightRules.stage.falls = 3
	p.global_position = Vector2(3530.0, 599.0)
	_expect("출구에 닿으면 끝 화면이 뜬다", await _wait_for(_card_up))
	await _frames(30)
	_expect("다음 방으로 가는 단추에 초점이 있다", _chosen() == "본편의 첫 방으로", _chosen())
	await _shoot("end")
	await _key(KEY_ENTER)
	_expect("본편의 첫 방이 열리고 고른 스킬을 들고 간다", await _wait_for(func() -> bool:
		return _card_up() and _chosen() == "시작하기" and Trial.room() == NightRules.ALLEY and NightSkills.has("mark") and NightSkills.has("sweep")), str(NightSkills.owned))
	await _frames(20)
	await _shoot("alley")
	await _key(KEY_ENTER)
	await _wait_for(func() -> bool: return not get_tree().paused, 60)
	await _frames(20)
	_p().global_position = Vector2(1020.0, 599.0)
	_expect("둘째 방에서는 아직 익히지 않은 둘만 보여 준다", await _wait_for(_card_up, 120) and NightSkills.cards(2).size() == 2)
	await _frames(75)
	await _shoot("pick3")
	await _key(KEY_ENTER)
	await _wait_for(func() -> bool: return not _card_up() and not get_tree().paused, 60)
	NightRules.stage.now = 2
	await _frames(20)
	_p().global_position = Vector2(2680.0, 599.0)
	await _wait_for(_card_up)
	await _frames(30)
	_expect("둘째 방의 끝 화면은 다시 하기에 초점이 있다", _chosen() == "다시 하기", _chosen())
	await _shoot("end2")
	await _key(KEY_ENTER)
	_expect("다시 하면 앞방에서 가져온 스킬만 들고 시작한다", await _wait_for(func() -> bool:
		return _card_up() and _chosen() == "시작하기" and NightRules.stage.falls == 0 and NightSkills.owned.size() == 2), str(NightSkills.owned))
	await _key(KEY_ENTER)
	await _wait_for(func() -> bool: return not get_tree().paused, 60)
	await _frames(20)
	await _key(KEY_ESCAPE)
	_expect("방에서 멈춤 메뉴가 열린다", await _wait_for(func() -> bool: return get_tree().paused, 60))
	await _frames(20)
	await _shoot("pause")
	await _key(KEY_ESCAPE)
	await _wait_for(func() -> bool: return not get_tree().paused, 60)
	NightRules.stage.now = 2                    # 건너뛴 만남의 스킬을 고르라고 하지 않게 한다
	_p().global_position = Vector2(2680.0, 599.0)
	await _wait_for(_card_up)
	await _frames(20)
	await _key(KEY_RIGHT)
	_expect("오른쪽 단추로 옮겨 간다", _chosen() == "메인 메뉴로", _chosen())
	await _key(KEY_ENTER)
	var title: bool = await _wait_for(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == SceneRouter.TITLE)
	await _frames(40)
	_expect("메인 메뉴로 나간다", title and Trial.live == null and not NightRules.on and not get_tree().paused)
	_expect("도감과 저장이 들어오기 전으로 돌아왔다", GameState.seen_enemies == ["patrol"] and not GameState.persist_blocked and not GameState.playground_active, str(GameState.seen_enemies))
	await _shoot("title")
	print("[NIGHT] %s" % ("DONE" if _bad == 0 else "%d FAIL" % _bad))
	get_tree().quit()

# ─── 본편에서 들어갔다가 나가기 ───

func _scene(path: String) -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == path

# 어두운 방이 서고 요원이 움직일 수 있을 때까지 기다린다. 밝게 시작하는 방이면 차단기를 내린다.
func _dark_up() -> bool:
	await _wait_for(func() -> bool: return _scene(SceneRouter.STAGE) and _p() != null and not get_tree().paused, 900)
	var st := get_tree().current_scene as Stage
	if st != null and st.night.breaker != null and not st.night.breaker.taken:
		_p().global_position = (st.night._plan["acts"][0] as Dictionary)["start"]
		await _frames(20)
		Input.action_press("attack")
		await _frames(4)
		Input.action_release("attack")
	return await _wait_for(func() -> bool: return _scene(SceneRouter.STAGE) and NightRules.on and _p() != null and not get_tree().paused, 900)

# 방의 규칙과 소리와 느린 화면이 하나도 남지 않았는가.
func _clean() -> bool:
	return not NightRules.on and not NightRules.trial and NightSound.live == null and not BgmPlayer.aside and SfxPlayer.tap.is_null() \
			and Engine.time_scale == 1.0 and not LightsOut.hides()

# 출구에 세우고 다음 화면이 나올 때까지 간다. 레벨이 올랐으면 스킬을 하나 고른다.
func _walk_out(gone: Callable) -> bool:
	var st := get_tree().current_scene as Stage
	if NightRules.on:                            # 마지막 만남의 경비가 서서 몸을 가다듬은 다음에 나간다
		_p().global_position = NightRules.stage._plan["acts"][-1]["start"]
		await _frames(30)
	_p().global_position = st._goal_pos
	_p().velocity = Vector2.ZERO
	for i in 3000:                               # 마지막 스테이지는 맺음말까지 지나야 다음 화면이 나온다
		if gone.call():
			return true
		if i % 90 == 89 and is_instance_valid(st) and st.levelup_overlay != null:
			await _key(KEY_ENTER)
		await get_tree().process_frame
	return false

func _flow(room: String) -> void:
	var cut: PackedStringArray = room.split(":")
	var rid: String = "route_" + cut[0]
	var seg: int = int(cut[1]) if cut.size() > 1 else 0
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	_enter(room, "")
	var first: int = GameState.current_stage
	GameState.start_main_game()
	GameState.tutorial_done = true
	GameState.disposal_choice = str(RouteData.get_route_by_id(rid).get("disposal", ""))      # 드라이브를 어떻게 했는지에 따라 나오는 길
	GameState.persist_blocked = false            # 저장 폴더는 도구가 따로 떼어 놓았다
	while GameState.current_stage < first:       # 앞의 스테이지는 다른 길로 지나온 것으로 적는다
		for r in RouteData.get_route_pool_for_stage(GameState.current_stage, GameState.route_history):
			# 같은 장치를 빼앗는 곳을 먼저 지나오면 막 2의 지도에 이 방이 나오지 않는다(RouteData._device_pool)
			var kind: String = str((r as Dictionary).get("device", ""))
			if str((r as Dictionary)["id"]) != rid and (kind == "" or kind != RouteData.device_of(rid)):
				GameState.record_route_choice(r, "")
				break
		GameState.current_stage += 1
	var at: int = -1
	for i in 30:                                 # 늘 나오는 방이 아니면 나올 때까지 지도를 다시 연다
		get_tree().change_scene_to_file(SceneRouter.ROUTE_MAP)
		await _frames(4)
		await _wait_for(func() -> bool: return _scene(SceneRouter.ROUTE_MAP))
		var ids: Array = (get_tree().current_scene.get("pool") as Array).map(func(r: Dictionary) -> String: return str(r["id"]))
		at = ids.find(rid)
		if at >= 0:
			break
	_expect("지도에 이 방이 나온다", at >= 0, "%d번째" % at)
	if at < 0:                                   # 들어가지 못하면 뒤는 볼 것이 없다. 전에는 여기서 끝나지 않고 시간이 다 되도록 기다렸다
		print("[NIGHT] %d FAIL" % _bad)
		get_tree().quit()
		return
	await _wait_for(func() -> bool: return get_tree().current_scene.get("arrival") == null, 900)      # 막이 바뀐 첫 지도에서는 시설의 단면이 먼저 나온다(ZoneArrival)
	await _frames(80)                            # 지도가 뜨고 1초는 고르지 못한다
	((get_tree().current_scene.get("buttons") as Array)[at] as Control).grab_focus()
	await _frames(45)
	await _shoot("map")
	await _key(KEY_ENTER)
	for i in seg:                                # 이어지는 방이면 앞의 방을 지나온다
		await _wait_for(func() -> bool: return _scene(SceneRouter.STAGE) and _p() != null)
		await _frames(20)
		await _walk_out(func() -> bool: return GameState.current_segment == i + 1 and _scene(SceneRouter.STAGE) and _p() != null)
	_expect("고르면 불이 꺼진 방이 열린다", await _dark_up() and not NightRules.trial)
	_expect("자폭병은 방에 불이 들어오면 쫓아올 채비가 되어 있다", NightRules.stage != null and NightRules.stage.living().all(func(e: Enemy) -> bool:
		return not NightBlasts.is_bomber(e) or (e.behavior as NightBomber).wall != null))
	await _frames(150)                           # 첫 말을 읽을 시간. 읽기 전에 쓰러지면 듣지 않은 것으로 친다
	await _shoot("enter")
	var hud: StageHud = (get_tree().current_scene as Stage).hud
	_expect("체력과 점수와 방의 이름이 다 보이고, 경험치는 나가는 길에서만 감춘다", hud.xp_bar.is_visible_in_tree() != GameState.leaving() and hud.score_label.is_visible_in_tree()
		and hud.map_label.is_visible_in_tree() and hud.hp_hearts.is_visible_in_tree())
	await _key(KEY_ESCAPE)
	_expect("멈춤 메뉴가 열린다", await _wait_for(func() -> bool: return get_tree().paused, 60))
	await _frames(20)
	await _shoot("pause")
	await _key(KEY_ESCAPE)
	_expect("닫으면 방이 다시 움직인다", await _wait_for(func() -> bool: return not get_tree().paused, 60) and NightRules.on and Engine.time_scale == 1.0)
	await _frames(30)
	var full: int = maxi(2, int(NightRules.stage._kept[0]))      # 만남을 시작할 때의 체력. 밝을 때 떨어진 폭탄에 그 뒤에 맞았을 수 있다
	_p().take_hit(9)
	_expect("쓰러지면 사망 화면 없이 그 자리에서 다시 선다", await _wait_for(func() -> bool:
		return NightRules.on and NightRules.stage.falls == 1 and not NightRules.stage.down(), 400) and _scene(SceneRouter.STAGE)
		and GameState.player_hp == full and GameState.death_count == 0, "체력 %d" % GameState.player_hp)
	for i in range(seg + 1, MapData.segment_count(rid)):      # 뒤로 이어지는 방이 있으면 마저 지나간다
		var on_: bool = await _walk_out(func() -> bool: return GameState.current_segment == i and _scene(SceneRouter.STAGE) and _p() != null)
		await _frames(40)
		_expect("출구로 나가면 이어지는 방이 열리고, 밝은 방이면 규칙과 소리가 남지 않는다", on_ and _p() != null and (NightRules.on or _clean()), "%d번째 방" % (i + 1))
		await _shoot("room%d" % (i + 1))
	var out: bool = await _walk_out(func() -> bool: return not _scene(SceneRouter.STAGE) and get_tree().current_scene != null)
	await _frames(40)
	_expect("출구로 나가면 다음 화면이 나온다", out, get_tree().current_scene.scene_file_path if out else "")
	_expect("스테이지가 하나 오르고 사망 기록은 없다", GameState.current_stage == first + 1 and GameState.death_count == 0, "%d" % GameState.current_stage)
	_expect("방을 나가면 규칙과 소리가 남지 않는다", _clean())
	await _shoot("next")
	if not GameState.is_final_stage_done():      # 끝난 판은 이어지지 않는다
		get_tree().change_scene_to_file(SceneRouter.ROUTE_MAP)
		await _frames(4)
		await _wait_for(func() -> bool: return _scene(SceneRouter.ROUTE_MAP))
		var told: Array = GameState.explained.duplicate()
		GameState.reset()
		var to: String = GameState.continue_run()
		_expect("저장한 판을 이으면 들은 말을 기억한다", to == SceneRouter.ROUTE_MAP and "dark_dark" in told and GameState.explained == told, str(told))
	GameState.playground_active = true
	GameState.current_stage = first
	GameState.current_route_id = rid
	GameState.current_segment = seg
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
	_expect("연습장에서 바로 연 방도 어둡다", await _dark_up())
	await _frames(30)
	await _key(KEY_F1)
	_expect("연습장의 판이 열린다", await _wait_for(func() -> bool: return get_tree().paused, 60))
	await _frames(20)
	await _shoot("practice")
	await _key(KEY_F1)
	await _wait_for(func() -> bool: return not get_tree().paused, 60)
	# 레벨이 올라 카드가 떠도 방은 멈춘다. 카드를 고르고 출구까지 가야 한다. 고르지 않은 카드는 다음 방에서 다시 떠서 그 방을 세운다.
	_expect("연습장에서는 출구에서 멈춘다", await _walk_out(func() -> bool:
		var st := get_tree().current_scene as Stage
		return get_tree().paused and st.goal_reached and st.levelup_overlay == null and GameState.cards_due == 0))
	await _frames(20)
	await _shoot("practice_end")
	for n in get_tree().current_scene.find_children("*", "", true, false):
		if n is PlaygroundOverlay:
			(n as PlaygroundOverlay)._on_route_pressed(SceneRouter.FIRST_ROUTE)
			break
	_expect("연습장에서 밝은 방으로 옮기면 규칙과 소리가 남지 않는다", await _wait_for(func() -> bool:
		return _scene(SceneRouter.STAGE) and not NightRules.on and _p() != null and not get_tree().paused) and _clean())
	await _frames(40)
	await _shoot("bright")
	print("[NIGHT] %s" % ("DONE" if _bad == 0 else "%d FAIL" % _bad))
	get_tree().quit()

# 한 프레임 나아가며 달라진 것을 적는다.
func _tick() -> void:
	await get_tree().physics_frame
	_t += 1.0 / 60.0
	_frame += 1
	if _film.size() == 3 and _out != "" and _frame >= int(_film[0]) and _frame <= int(_film[1]) and (_frame - int(_film[0])) % maxi(int(_film[2]), 1) == 0:
		await _shoot("f%05d" % _frame)
	if _t > LIMIT:
		return
	var s: StageNight = NightRules.stage
	if s == null:
		_done = not is_instance_valid(_night) or _night.breaker == null or _night.breaker.taken      # 아직 밝은 방이면 이어서 한다
		return
	for i in s._guards.size():
		var e := s._guards[i] as Enemy if is_instance_valid(s._guards[i]) else null
		var mood: String = "없음"
		if e != null and not e.dead:
			mood = str(EnemySenses.Mood.keys()[e.senses.mood]) if not e.harmless else ("거짓 %.0f" % (ceilf(float(e.get_meta("forged", 0.0)) * 4.0)))
		if _moods.get(i, "") != mood:
			if _moods.has(i):
				_note("경비 %d: %s -> %s%s" % [i, _moods[i], mood, "" if e == null else " (x=%d)" % int(e.global_position.x)])
			_moods[i] = mood
	var p := _p()
	_watch_view(p)
	_differs("드러남", not LightsOut.hides())
	_differs("경보", NightRules.stage.alarm.loud())
	_differs("끊김", NightRules.stage.jam >= 0.5)
	_differs("들킨 몸", str(NightRules.stage.get("_found").keys()))
	_differs("하트", GameState.player_hp)
	_lost += maxi(_hp - GameState.player_hp, 0)
	_hp = GameState.player_hp
	if _main:
		_got += maxi(GameState.player_xp - _xp, 0)
		GameState.player_xp = mini(GameState.player_xp, 4)       # 레벨이 오르면 스킬을 고르는 화면이 뜨고 방이 멈춘다
		_xp = GameState.player_xp
		_differs("받은 경험치", _got)
	_differs("만남", s.now)
	_differs("쓰러짐", s.falls)
	_differs("VEIL 의 말", "" if s._saying.is_empty() else str(s._saying[0]))
	_differs("표적", "없음" if s.aim.target == null else ("등" if s.aim.target is NightLamp else ("배전함" if s.aim.at_box() else "경비 %d" % s._guards.find(s.aim.target))))
	_differs("조명", "VEIL 의 것" if s.unlit else "시설의 것")
	for i in s.lamps.size():
		_differs("등 %d" % i, s.lamps[i].lit)
	if p != null and p.shots_fired != _shots:
		_shots = p.shots_fired
		var near: Array = []
		for i in s._guards.size():
			var e := s._guards[i] as Enemy if is_instance_valid(s._guards[i]) else null
			if e != null and not e.dead and absf(e.global_position.x - p.global_position.x) < 520.0:
				near.append("%d번 %d,%d 체력 %d" % [i, int(e.global_position.x), int(e.global_position.y), e.hp])
		_note("%s 기울기 %.2f, 보는 쪽 %d [%s]" % ["뛰어들어 침" if p.pounce != null else "쏨", s.aim.angle, p.facing, " / ".join(near)])
	if bool(_stage.get("goal_reached")) and not _done:
		_done = true
		_note("출구에 닿음")

# 카메라는 바닥을 제자리에 두고 필요할 때만 따라 올라간다(StageNight._view_y). 높이 뛰는 길에서 요원이 화면 밖으로 나가지 않는지,
# 발판에 서 있을 때 바닥이 자막의 자리까지 내려오지 않는지 본다.
const DECK: float = 255.0         # 바닥에서 이보다 높은 발판에서는 바닥이 내려가도 된다
const FLOOR_LOW: float = 0.88     # 화면 높이에서 자막이 시작하는 자리
var _away: bool = false
var _sunk: bool = false
var _seated: int = 0              # 발판에 서 있은 프레임
func _watch_view(p: Player) -> void:
	if p == null or GameState.is_dead():
		return
	var cam: Camera2D = _stage.get("camera")
	var tall: float = get_viewport().get_visible_rect().size.y / cam.zoom.y
	var top: float = cam.get_screen_center_position().y - tall * 0.5
	if not _away and (p.global_position.y - 56.0 < top or p.global_position.y > top + tall):
		_away = true
		_note("FAIL: 요원이 화면 밖으로 나갔다. 화면은 %d 에서 %d 까지다" % [int(top), int(top + tall)])
	var ground: float = MapData.floor_top(_stage.get("_map_data"), p.global_position.x)       # 바닥이 층층이 내려가는 방도 있다
	_seated = _seated + 1 if p.is_on_floor() and ground - p.global_position.y < DECK else 0
	var low: float = (ground - top) / tall
	if not _sunk and _seated > 40 and low > FLOOR_LOW:
		_sunk = true
		_note("FAIL: 서 있는데 바닥이 자막의 자리까지 내려왔다. 화면 높이의 %.2f" % low)

func _differs(key: String, v: Variant) -> void:
	if _was.has(key) and _was[key] != v:
		_note("%s: %s -> %s" % [key, _was[key], v])
	_was[key] = v

func _hold(secs: float) -> void:
	for i in int(secs * 60.0):
		await _tick()

func _shoot(tag: String) -> void:
	if _out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, tag])

func _press(way: int) -> void:
	for a: Array in [["move_left", -1], ["move_right", 1]]:
		if way == int(a[1]):
			Input.action_press(a[0])
		else:
			Input.action_release(a[0])

func _step(w: PackedStringArray) -> void:
	match w[0]:
		"go", "hop", "leap":
			var to: float = float(w[1])
			var way: int = 1 if to > _p().global_position.x else -1
			var spent: float = 0.0
			_press(way)
			if w[0] != "go":
				Input.action_press("jump")
			var twice: bool = false
			while (to - _p().global_position.x) * float(way) > 4.0 and spent < 9.0 and not _done:
				if w[0] == "hop" and not twice and spent > 0.05 and _p().velocity.y > -60.0:
					twice = true
					Input.action_release("jump")
					await _tick()
					Input.action_press("jump")
				await _tick()
				spent += 1.0 / 60.0
			_press(0)
			Input.action_release("jump")
			if spent >= 9.0:
				_note("가지 못함: %s" % " ".join(w))
		"chase":
			var spent: float = 0.0
			while spent < float(w[2]) and not _done:
				var g := NightRules.stage._guards[int(w[1])] as Enemy if is_instance_valid(NightRules.stage._guards[int(w[1])]) else null
				if g == null or g.dead:
					break
				_press(1 if g.global_position.x > _p().global_position.x else -1)
				if NightRules.stage.prey() == g and absf(g.global_position.x - _p().global_position.x) <= AT_HAND:
					Input.action_press("attack")
				await _tick()
				Input.action_release("attack")
				spent += 1.0 / 60.0
			_press(0)
			if spent >= float(w[2]):
				_note("쫓다가 그만둠: %s" % " ".join(w))
		"wait":
			await _hold(float(w[1]))
		"hp":                         # hp N: 체력을 N 칸으로 늘린다
			GameState.player_max_hp = int(w[1])
			GameState.player_hp = GameState.player_max_hp
		"seat":                       # seat I X Y: 그 경비를 옮겨 놓는다
			(NightRules.stage._guards[int(w[1])] as Enemy).global_position = Vector2(float(w[2]), float(w[3]))
			(NightRules.stage._guards[int(w[1])] as Enemy).reset_physics_interpolation()
		"cut":
			for i in w.slice(1):
				(_night.breaker._seats[int(i)][0] as Enemy).queue_free()
			var gate: StageMidGate = _night.host.mid_gate
			_p().global_position = (_night._plan["acts"][0] as Dictionary)["start"]
			_p().velocity = Vector2.ZERO
			_p().reset_physics_interpolation()
			await _hold(0.1)
			gate._open_mid_gate()
		"fall":
			_p().take_hit(9)
		"learn":
			NightSkills.learn(w[1])
			NightRules.stage.skills.learned(w[1])
		"smash":                      # smash I: 그 배전함을 미리 부숴 둔다. 장치가 멎은 채로 방을 지나는 사람과 같아진다
			var plug: CutBox = (_night.host.hall as CutRoom).devices[int(w[1])].get("box")
			for i in CutBox.NEED:
				plug.take_damage(1)
				await _hold(CutBox.VOLLEY + 0.05)      # 한꺼번에 맞은 총알은 한 발로 친다
		"slay":                       # slay I: 그 경비를 쓰러뜨린다
			(NightRules.stage._guards[int(w[1])] as Enemy).take_damage(9, _p().facing)
		"trail":                      # trail I S: S 초 동안 세 박자마다 요원(-1)이나 경비의 자리를 적는다
			for i in int(float(w[2]) * 60.0):
				await _tick()
				if i % 3 == 0:
					var who: CharacterBody2D = _p() if int(w[1]) < 0 else (NightRules.stage._guards[int(w[1])] as Enemy)
					if is_instance_valid(who):
						var hit: String = ""
						for k in who.get_slide_collision_count():
							var c: KinematicCollision2D = who.get_slide_collision(k)
							hit += " %s(%.2f,%.2f)" % [(c.get_collider() as Node).name, c.get_normal().x, c.get_normal().y]
						_note("%s x %.1f y %.1f vx %.0f %s%s" % [w[1], who.global_position.x, who.global_position.y, who.velocity.x, "바닥" if who.is_on_floor() else "공중", hit])
		"pic":
			await _shoot(w[1])
			var of: Node2D = _p()
			if w.size() > 2 and w[2] == "lying":           # 마지막에 쓰러진 몸
				for n in _p().get_parent().get_children():
					of = n as Node2D if n is GuardRig else of
			elif w.size() > 2 and is_instance_valid(NightRules.stage._guards[int(w[2])]):
				of = NightRules.stage._guards[int(w[2])]
			var on_view: Vector2 = of.get_global_transform_with_canvas().origin
			_note("그림 %s 자리 %.0f %.0f 화면 %.0f %.0f" % [w[1], of.global_position.x, of.global_position.y, on_view.x, on_view.y])
		"tap", "dash":
			var act: String = w[1] if w.size() > 1 else "dash"
			Input.action_press(act)
			await _hold(0.05)
			Input.action_release(act)
			await _tick()
		"hold":
			Input.action_press(w[1])
		"free":
			Input.action_release(w[1])
		"face":
			_press(-1 if w[1] == "l" else 1)
			await _tick()
			_press(0)
			await _tick()
		"until":
			var most: float = float(w[w.size() - 1])
			var spent: float = 0.0
			while not _true(w) and spent < most and not _done:
				await _tick()
				spent += 1.0 / 60.0
			if spent >= most:
				_note("기다리다 그만둠: %s" % " ".join(w))
		"put":
			_p().global_position = Vector2(float(w[1]), float(w[2]))
			_p().velocity = Vector2.ZERO
			_p().reset_physics_interpolation()
			await _tick()
		"expect":
			_note("%s: %s" % ["PASS" if _true(w) else "FAIL", " ".join(w.slice(1))])
		"casual":
			await _casual(float(w[1]), int(w[2]))
		"rush":
			await _rush(float(w[1]))
		"say":
			_note(" ".join(w.slice(1)))
		"roll":                       # 서 있는 경비를 모두 적는다
			for e in NightRules.stage.living():
				_note("  %d번 x %.0f y %.0f 집 %.0f %s" % [NightRules.stage._guards.find(e), e.global_position.x, e.global_position.y, e.home.x, EnemySenses.Mood.keys()[e.senses.mood]])
		_:
			print("[NIGHT] 모르는 할 일: ", w)

# 처음 하는 사람. 앞으로 걷다가 VEIL 이 적을 겨눠 주면 서서 쏘고, 등 뒤에서 싸움을 걸면 돌아서고, 붉은 선이 저를 겨누면 가끔 뛴다.
# 들켜서 불이 켜졌을 때 VEIL 이 배전함을 겨눠 주면 그것도 쏜다.
# 숨거나 기다리거나 등을 깨는 꾀는 부리지 않는다. 본 것에 손이 따라가기까지 0.3초 안팎이 걸린다.
func _casual(most: float, start: int) -> void:
	var s: StageNight = NightRules.stage
	var dice := RandomNumberGenerator.new()
	dice.seed = start
	var spent: float = 0.0
	var seen: Array[Array] = []
	var stuck: float = 0.0
	var leap: float = 0.0
	var was_aimed: bool = false
	var picks: PackedStringArray = OS.get_environment("NIGHT_PICKS").split(",", false)
	var cuts: bool = OS.get_environment("BOT_CUTS") != "0"
	while spent < most and not _done:
		var p := _p()
		if s.owed > 0 and not picks.is_empty():       # 만남을 지날 때마다 정해 준 스킬을 하나씩 익힌다
			s.owed -= 1
			NightSkills.learn(picks[0])
			s.skills.learned(picks[0])
			picks.remove_at(0)
		var foe: int = 0
		var near: float = 700.0
		var aimed: bool = false
		for e in s.living():
			var dx: float = e.global_position.x - p.global_position.x
			if e.behavior is NightShield and (e.behavior as NightShield).covers(1 if dx > 0.0 else -1):
				continue                 # 방패를 이쪽으로 세운 적은 돌아서서 쏠 까닭이 없다
			if e.senses.engaged() and absf(dx) < near and absf(e.global_position.y - p.global_position.y) < 60.0:
				near = absf(dx)
				foe = 1 if dx > 0.0 else -1
			var b := e.behavior as PatrolBehavior
			aimed = aimed or (b != null and b.state == PatrolBehavior.State.FIRING and b.fire_armed and absf(dx) < 460.0)
		var worth: bool = (s.aim.target is Enemy and s.aim._left > 0) or (cuts and s.alarm.on and s.aim.at_box())      # 고리가 없는 표적은 총알이 듣지 않는 방패병이다. 튕기는 것을 보면 그만 쏘고 지나간다
		# 눈을 잃은 방에서는 아무도 겨눠 주지 않는다. 손전등을 켜고 덤비는 경비가 앞에 보이면 그쪽으로 쏜다
		var bare: bool = NightRules.blind and foe == p.facing and near < NightRules.REACH
		seen.append([worth or bare, foe, aimed])
		var k: Array = seen[maxi(seen.size() - 1 - (15 + dice.randi() % 7), 0)]
		var way: int = 1
		if bool(k[0]) and (worth or bare):
			way = 0
		elif int(k[1]) != 0 and int(k[1]) != p.facing:
			way = int(k[1])
		if s.door > 0.0 and not s.host.mid_gate._mid_gate_opened:
			way = 0
		_press(way)
		if s.jam >= 0.5 and not p.torch_on:
			s.flip_torch()               # VEIL 이 끊기면 손전등을 켜고 앞으로 쏘며 간다
		if bool(k[0]) or s.jam >= 0.5:
			Input.action_press("attack")
		else:
			Input.action_release("attack")
		stuck = stuck + 1.0 / 60.0 if way != 0 and absf(p.velocity.x) < 20.0 else 0.0
		if leap <= 0.0 and p.is_on_floor() and (stuck > 0.2 or (bool(k[2]) and not was_aimed and dice.randf() < 0.45)):
			leap = 0.42
		was_aimed = bool(k[2])
		if leap > 0.0:
			Input.action_press("jump")
			leap -= 1.0 / 60.0
		else:
			Input.action_release("jump")
		await _tick()
		spent += 1.0 / 60.0
	for a: String in ["attack", "jump"]:
		Input.action_release(a)
	_press(0)

# 고른 스킬을 믿고 멈추지 않는 사람. 앞으로 달리다가 눈앞에 경비가 나타나면 대시로 스치거나(대시 제압) 붙어서 쏜다.
# 대시가 아직 안 찼는데 경비가 이쪽을 보면 뛰어넘는다. 본 것에 손이 따라가기까지 0.2초가 걸린다.
func _rush(most: float) -> void:
	var spent: float = 0.0
	var seen: Array[Array] = []
	var tap: float = 0.0
	while spent < most and not _done:
		var p := _p()
		var s: StageNight = NightRules.stage
		var ahead: float = INF
		var facing_me: bool = false
		for e in s.living():
			var d: Vector2 = e.global_position - p.global_position
			if d.x > -6.0 and absf(d.y) < 50.0 and d.x < ahead:
				ahead = d.x
				facing_me = e.dir < 0
		seen.append([ahead, facing_me])
		var k: Array = seen[maxi(seen.size() - 13, 0)]
		_press(1)
		tap -= 1.0 / 60.0
		if tap <= 0.0:
			for a: String in ["dash", "attack", "jump"]:
				Input.action_release(a)
			if float(k[0]) < 150.0:
				if NightSkills.has("sweep") and p.dash_cd <= 0.0:
					Input.action_press("dash")
				elif s.prey() != null or s.alarm.on:
					Input.action_press("attack")
				elif bool(k[1]) and p.is_on_floor():
					Input.action_press("jump")
				tap = 0.08
		await _tick()
		spent += 1.0 / 60.0
	for a: String in ["dash", "attack", "jump"]:
		Input.action_release(a)
	_press(0)

# until 뒤에 쓰는 조건
func _true(w: PackedStringArray) -> bool:
	if w[1] == "not":                 # not 조건 …: 그렇지 않다
		return not _true(PackedStringArray([w[0]]) + w.slice(2))
	if w[1] == "night":               # 어두운 방의 규칙이 켜져 있다
		return NightRules.on
	var s: StageNight = NightRules.stage
	var g: Enemy = null
	if w.size() > 3 and is_instance_valid(s._guards[int(w[2])]):
		g = s._guards[int(w[2])]
	match w[1]:
		"calm":                       # 아무도 살피거나 싸우지 않는다
			return s.living().all(func(e: Enemy) -> bool: return e.senses.mood == EnemySenses.Mood.UNAWARE)
		"dead":                       # dead I S
			return g == null or g.dead
		"away":                       # away I S: 그 경비가 요원에게 등을 보인다
			return g != null and signf(g.global_position.x - _p().global_position.x) == float(g.dir)
		"toward":
			return g != null and signf(g.global_position.x - _p().global_position.x) != float(g.dir)
		"lamp":                       # 등을 겨누고 있다
			return s.aim.target is NightLamp
		"man":
			return s.aim.target is Enemy
		"plug":                       # 조명의 배전함을 겨누고 있다(CutLamps)
			return s.aim.at_box()
		"taken":                      # VEIL 이 조명을 이어받았다
			return s.unlit
		"spurned":                    # 무전이 끝났지만 불이 켜지지 않았다(NightAlarm)
			return s.unlit and s.alarm.busy > NightAlarm.SPURNED - 1.0
		"reels":                      # reels I S: 그 경비가 눈을 가리고 서 있다
			return g != null and not g.dead and g.reels
		"alive":                      # alive I H S: 그 경비가 서 있고 버틸 수 있는 총알이 H 발이다
			return g != null and not g.dead and g.hp == int(w[3])
		"mood":                       # mood I UNAWARE S
			return g != null and not g.dead and EnemySenses.Mood.keys()[g.senses.mood] == w[3]
		"shots":                      # shots N S: 지금까지 쏜 횟수
			return _p().shots_fired == int(w[2])
		"hearts":
			return GameState.player_hp == int(w[2])
		"past":                       # past I X S: 그 경비가 X 보다 오른쪽에 있다
			return g != null and g.global_position.x > float(w[3])
		"before":
			return g != null and g.global_position.x < float(w[3])
		"close":                      # close I D S: 그 경비가 D 안에 있다
			return g != null and absf(g.global_position.x - _p().global_position.x) < float(w[3])
		"xp":                         # xp N S: 지금까지 받은 경험치
			return _got == int(w[2])
		"armed":                      # 다음 한 발로 셋까지 맞힌다
			return s.skills.armed
		"rush":                       # 가속이 이어지고 대시가 차 있다
			return s.skills.rush_t > 0.0 and _p().dash_cd <= 0.0
		"shield":
			return _p().barrier_ready
		"floor":
			return _p().is_on_floor()
		"steps":                      # 계단을 딛고 섰다
			return _p().stairs.on != null
		"alarm":                      # 들켜서 방에 불이 켜져 있다
			return s.alarm.on
		"raised":                     # raised N S: 경보가 N 번 넘게 울렸다
			return s.alarm.times >= int(w[2])
		"crew":                       # crew N S: 증원이 N 명 넘게 와 있다
			return s.alarm.crew.size() >= int(w[2])
		"cut":                        # 방해 장치 때문에 VEIL 이 끊겨 있다
			return s.jam >= 0.5
		"wired":                      # 방해 장치가 서 있다
			return is_instance_valid(s._jammer) and not s._jammer.dead
		"box":                        # box I S: 방해 장치가 여럿인 방에서 I 번째 장치가 서 있다
			return s.jams.standing(int(w[2]))
		"says":                       # says 이름 S: VEIL 의 그 말이 떠 있다
			return not s._saying.is_empty() and str(s._saying[0]) == w[2]
		"tells":                      # tells 이름 S: 배전함을 두고 하는 그 말이 떠 있다(CutRoom)
			return s.host.hall.has_method("saying") and s.host.hall.call("saying", w[2])
		"hid":                        # hid I S: 장치가 가려서 VEIL 이 그 경비를 못 본다
			return g != null and not g.dead and s.jams.hides(g)
		"open":                       # 출구 앞의 문이 열렸다
			return s.host.mid_gate._mid_gate_opened
		"beam":                       # beam I D S: 레일의 등이 요원보다 D 넘게 오른쪽에 있다. D 가 음수면 왼쪽이다(NightRail)
			var gap: float = s.rail.lights[int(w[2])].global_position.x - _p().global_position.x
			return s.rail.lights[int(w[2])].lit and gap * signf(float(w[3])) > absf(float(w[3]))
		"level":                      # level I Y S: 요원(-1)이나 그 경비가 윗면이 Y 인 바닥에 서 있다
			var who: CharacterBody2D = _p() if int(w[2]) < 0 else g
			return who != null and who.is_on_floor() and absf(who.global_position.y - float(w[3])) < 3.0
	print("[NIGHT] FAIL: 모르는 조건 ", w)      # 참으로만 두면 잘못 적은 검사가 언제나 통과한다
	return true
