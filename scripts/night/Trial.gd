class_name Trial
extends CanvasLayer

# 어두운 방 시험판의 시작 화면과 끝 화면(docs/design/dark_trial.md). 주소 끝에 ?try=dark 를 붙여 열었을 때만 Main 이 부른다.
# 지금 게임의 방과 규칙과 저장 자료는 건드리지 않는다. 방의 진행은 scripts/stage/StageNight.gd 가, 소리는 NightSound 가 맡는다.
# 주소에 &sound=old 를 더하면(또는 EOY_SOUND=old) 본편의 소리로 들린다. 새 소리와 견줄 때 쓴다.
# 방은 둘이다. 새로 지은 방을 끝내면 본편의 첫 방에 같은 규칙을 입힌 것으로 이어 갈 수 있다. 주소에 &room=alley 를 더하면 그 방부터 시작한다.

static var live: Trial = null
static var best: Dictionary = {}     # 방 → 이번에 게임을 켠 뒤로 가장 빨리 끝낸 시간
static var to: String = ""           # 지금 해 보는 방. 비어 있으면 주소에 적힌 방이다

var _seen_before: Array = []         # 시험판에 들어오기 전에 본 적들. 나갈 때 되돌린다
var _blocked_before: bool = false
var _card: Control = null
var _filled: Callable = Callable()   # 지금 카드를 다시 짜는 함수. 창 크기가 바뀌면 부른다
var _picks: int = 0                  # 이번 판에서 스킬을 고른 횟수
var _brought: Array = []             # 앞방에서 골라 온 스킬. 이 방을 다시 하면 이것만 들고 시작한다
var heard: Dictionary = {}           # 앞방에서 이미 들은 VEIL 의 말. 다음 방에서는 되풀이하지 않는다(StageNight.open_room)

# 주소에 &part=3 을 더하면 셋째 만남부터 시작한다. 마지막 만남만 다시 해 볼 때 쓴다. 적지 않으면 처음부터다.
static func part() -> int:
	return maxi(_said("part", "EOY_PART").to_int() - 1, 0)

static func room() -> String:
	if to == "":
		to = NightRules.ALLEY if _said("room", "EOY_NIGHT_ROOM") == "alley" else NightRules.ROUTE
	return to

# 주소의 물음표 뒤에 적힌 값. 웹이 아니면 환경 변수에서 읽는다.
static func _said(key: String, env: String) -> String:
	var raw: String = OS.get_environment(env)
	if raw == "" and OS.has_feature("web"):
		raw = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s') || ''" % key, true))
	return raw

static func begin(tree: SceneTree) -> void:
	tree.root.add_child.call_deferred(Trial.new())

# 요원과 기록을 시험판의 처음으로 맞춘다. 화면을 찍는 도구도 이것을 부른다.
static func arm() -> void:
	GameState.start_main_game()
	GameState.playground_active = true
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	GameState.learn("marks")      # 화면 끝의 화살표를 설명하는 말. 이 방에서는 할 말이 따로 있다
	GameState.current_stage = 3
	GameState.record_route_choice({"id": room(), "tags": [], "risk": 1}, "")
	for id: String in ["dash", "double_jump"]:
		GameState.add_skill(id)
	GameState.player_max_hp = NightRules.HEARTS
	GameState.player_hp = GameState.effective_max_hp()
	NightSkills.forget()

func _ready() -> void:
	live = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	_seen_before = GameState.seen_enemies.duplicate()
	_blocked_before = GameState.persist_blocked
	GameState.persist_blocked = true
	NightSound.open(get_tree())
	get_viewport().size_changed.connect(func() -> void:
		if _card != null:
			_filled.call())
	_enter()

func _exit_tree() -> void:
	if live == self:
		live = null
		to = ""

# 카드를 읽고 있는가. 그동안 방은 조용하다(NightSound).
func reading() -> bool:
	return _card != null

func _enter() -> void:
	_close()
	arm()
	for id: String in _brought:
		NightSkills.learn(id)
	_picks = _brought.size()
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
	# 방이 다 서고 첫 화면이 그려진 다음에 멈춰 세우고 안내를 띄운다.
	while get_tree().get_first_node_in_group("player") == null or not NightRules.on:
		await get_tree().process_frame
	if part() > 0:
		NightRules.stage.skip_to(part())
	for i in 3:
		await get_tree().process_frame
	get_tree().paused = true
	_filled = _show_start
	_show_start()

# ─── 카드 ───

func _close() -> void:
	if _card != null:
		_card.queue_free()
	_card = null

func _open(title: String, body: String, tail: Control, acts: Array) -> void:
	_close()
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card = root
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(UiKit.INK, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(mid)
	var panel: PanelContainer = UiKit.panel()
	mid.add_child(panel)
	var wide: float = minf(620.0, get_viewport().get_visible_rect().size.x - 96.0)
	var col: VBoxContainer = UiKit.column(UiKit.S3)
	panel.add_child(col)
	var top: HBoxContainer = UiKit.row(UiKit.S4)
	col.add_child(top)
	top.add_child(UiKit.face("veil", 112.0, "calm"))
	var says: VBoxContainer = UiKit.column(UiKit.S2)
	top.add_child(says)
	says.add_child(UiKit.label(title, UiKit.HEAD, UiKit.TEXT, 2))
	# 시험판의 글은 번역 책에 없어서 문장 끝의 마침표를 여기서 떼고 줄을 나눈다(Loc.bare)
	says.add_child(UiKit.para(Loc.bare(body), UiKit.BODY, UiKit.TEXT, wide - 112.0 - UiKit.S4, 0))
	if tail != null:
		col.add_child(UiKit.divider())
		tail.custom_minimum_size.x = wide
		col.add_child(tail)
	var keys: HBoxContainer = UiKit.row(UiKit.S3)
	keys.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(keys)
	var all: Array = []
	for a in acts:
		var b: Button = UiKit.button(str(a[0]), UiKit.STRONG if all.is_empty() else UiKit.NORMAL, UiKit.BODY, 150.0)
		b.pressed.connect(a[1] as Callable)
		keys.add_child(b)
		all.append(b)
	UiKit.ring_focus(all, false)
	UiKit.focus_soon(all[0] as Button)
	UiKit.enter(panel, 0.0, 0.0, 0.16)

func _show_start() -> void:
	var how: Control = null
	if not OrientationGuard.is_touch_device():
		how = UiHint.of(_keys())
	var rules: String = "불빛 아래에 서 있거나 총을 쏘면 멀리서도 들킵니다.\n들키면 방에 불이 켜지고 경비가 더 달려올 수 있습니다.\n두 번 맞으면 쓰러지고, 가까운 곳에서 바로 다시 시작합니다."
	if room() == NightRules.ALLEY:
		_open("외곽 진입로",
			"이 방은 본편의 첫 방을 어둡게 바꾼 것입니다.\n발판은 본편과 똑같고, 경비와 등만 새로 놓았습니다.\n발판을 타고 넘으면 경비의 머리 위로 지나갈 수 있습니다.\n\n"
			+ (rules if _brought.is_empty() else "방금 고른 스킬은 그대로 쓰고, 여기서 두 개를 더 고릅니다."), how, [["시작하기", _start]])
		return
	_open("어두운 방",
		"불이 꺼진 층입니다.\n요원은 어둠 속을 볼 수 없지만 VEIL은 볼 수 있습니다.\nVEIL이 길과 적을 그려 주고, 총구를 적에게 맞춰 줍니다.\n\n" + rules,
		how, [["시작하기", _start]])

func _keys() -> String:
	if GameState.is_pad_mode():
		return "왼쪽 스틱/D-Pad : 이동   A : 점프   ↓ : 내려가기   X/RT : 사격   B/RB : 대시   Y : 손전등"
	return "%s/%s : 이동   %s : 점프   %s : 내려가기   %s : 사격   %s : 대시   %s : 손전등" % [
		GameState.action_label("move_left", "A"), GameState.action_label("move_right", "D"), GameState.action_label("jump", "Space"),
		GameState.action_label("move_down", "S"), GameState.action_label("attack", "J"), GameState.action_label("dash", "K"),
		GameState.action_label("skill", "L")]

func _start() -> void:
	SfxPlayer.play("ui_confirm")
	_close()
	get_tree().paused = false

# ─── 스킬 고르기 ───

# 만남 하나를 지났다(StageNight._step_acts). 방을 멈추고 셋 가운데 하나를 고르게 한다.
func offer() -> void:
	get_tree().paused = true
	SfxPlayer.play("levelup")
	_filled = _show_pick.bind(NightSkills.cards(_picks))
	_filled.call()

func _show_pick(cards: Array) -> void:
	_close()
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card = root
	add_child(root)
	var view: Vector2 = root.get_viewport_rect().size
	var tight: bool = view.y < 600.0
	var pad: float = 64.0 if view.x > 1200.0 else 30.0
	var gap: float = 24.0 if view.x > 1200.0 else 14.0
	var band: PanelContainer = LevelUpOverlay._band(root, tight, pad)
	var col: VBoxContainer = band.get_child(0)
	col.add_child(UiKit.label("스킬을 하나 고르세요", UiKit.HEAD if tight else 30, UiKit.TEXT, 1))
	var line: HBoxContainer = UiKit.row(int(gap))
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(line)
	var wide: float = minf(368.0, floorf((view.x - pad * 2.0 - gap * 2.0) / 3.0))
	for c: Dictionary in cards:
		var b: Button = LevelUpOverlay._card(c, false, tight, wide, false)
		b.pressed.connect(_take.bind(str(c["id"])))
		b.focus_entered.connect(SfxPlayer.play.bind("ui_focus", 0.0))
		UiKit.hover_focus(b, GameState.INPUT_LOCKOUT_DURATION)
		if cards.size() < 3:                 # 둘만 남았을 때도 카드의 너비는 셋일 때와 같다
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			b.custom_minimum_size.x = wide
		line.add_child(b)
	UiKit.ring_focus(line.get_children(), false)
	UiKit.enter(band)
	UiKit.hold_clicks(root, GameState.INPUT_LOCKOUT_DURATION)
	GameState.arm_focus_with_delay(root, line.get_child(0) as Button, GameState.INPUT_LOCKOUT_DURATION, false)

func _take(id: String) -> void:
	if _card == null:
		return
	SfxPlayer.play("skill_pick")
	_picks += 1
	NightSkills.learn(id)
	NightRules.stage.skills.learned(id)
	_start()

# ─── 끝 화면 ───

# 출구에 닿았다(StageNight.finish).
func done(night: StageNight) -> void:
	var was: float = float(best.get(room(), INF))
	best[room()] = minf(was, night.clock)
	var told: Array = [night.clock, was, night.alarm.times, night.falls]
	await get_tree().create_timer(0.7).timeout
	get_tree().paused = true
	NightSkills.turn += 1                # 다시 하면 다른 묶음부터 보여 준다
	_filled = _show_end.bind(told)
	_filled.call()

func _show_end(told: Array) -> void:
	var sheet: VBoxContainer = UiKit.column(UiKit.S2)
	for r: Array in [["걸린 시간", _span(told[0])], ["들킨 횟수", "%d번" % told[2]], ["쓰러진 횟수", "%d번" % told[3]],
			["고른 스킬", NightSkills.names()]]:
		if str(r[1]) == "":
			continue
		var line: HBoxContainer = UiKit.row(UiKit.S4)
		var name_: Label = UiKit.label(str(r[0]), UiKit.BODY, UiKit.SOFT)
		name_.custom_minimum_size.x = 128.0
		line.add_child(name_)
		line.add_child(UiKit.label(str(r[1]), UiKit.BODY, UiKit.TEXT, 1))
		sheet.add_child(line)
	var body: String = "다시 하면 다른 스킬을 고를 수 있습니다."
	if is_finite(told[1]):
		body = ("이번이 지금까지 중에 가장 빨랐습니다." if told[0] < told[1] else "가장 빨랐을 때는 %s였습니다." % _span(told[1])) + "\n" + body
	var acts: Array = [["다시 하기", _enter], ["메인 메뉴로", leave]]
	if room() == NightRules.ROUTE:
		body += "\n본편의 첫 방도 같은 규칙으로 해 볼 수 있습니다."
		acts.push_front(["본편의 첫 방으로", _go_on])
	_open("출구에 닿았습니다", body, sheet, acts)

# 고른 스킬을 들고 본편의 첫 방으로 간다.
func _go_on() -> void:
	SfxPlayer.play("ui_confirm")
	_brought = NightSkills.owned.keys()
	for k: String in ["lamp", "plate", "seek", "body", "gap", "armed"]:
		if NightRules.stage._told.has(k):
			heard[k] = true
	to = NightRules.ALLEY
	_enter()

static func _span(secs: float) -> String:
	var whole: int = int(secs)
	return "%d초" % whole if whole < 60 else "%d분 %d초" % [whole / 60, whole % 60]

# 시험판에서 나간다. 본 적의 목록과 저장을 들어오기 전으로 되돌린다.
func leave() -> void:
	NightSound.close()
	_close()
	get_tree().paused = false
	GameState.reset()
	GameState.seen_enemies = _seen_before
	GameState.persist_blocked = _blocked_before
	SceneRouter.go(get_tree(), SceneRouter.TITLE)
	queue_free()
