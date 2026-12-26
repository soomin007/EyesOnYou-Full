class_name DecoyTrial
extends Trial

# 불 꺼진 격납고의 보스 시험판을 여는 곳. 주소 끝에 ?try=decoy 를 붙여 열었을 때만 Main 이 경로로 읽어 부른다(Main.TRIALS).
# 카드의 모양과 저장을 지키는 방법은 어두운 방 시험판(Trial)에서 물려받는다. 방의 진행은 scripts/decoy/DecoyStage.gd 가 맡는다.
# 끝 화면(over, _show_over)은 Trial 의 것과 이름을 달리한다. 어두운 방의 끝 화면이 받는 값이 바뀌어도 이 시험판이 깨지지 않는다.

const HEARTS: int = 3

static var took: float = 0.0         # 시작한 뒤로 보스를 멈춰 세울 때까지 걸린 시간(초)

static func begin(tree: SceneTree) -> void:
	tree.root.add_child.call_deferred(DecoyTrial.new())

# 요원을 막 3의 보스 앞에 선 모습으로 맞춘다. 기술은 그때쯤 흔히 가진 셋이다. 화면을 찍는 도구도 이것을 부른다.
static func ready_run() -> void:
	StageDecoy.on = true
	took = 0.0
	GameState.start_main_game()
	GameState.playground_active = true
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	GameState.veilsight_intro_shown = true
	GameState.veilsight_tag_shown = true
	GameState.current_stage = 8
	GameState.record_route_choice({"id": "route_lab", "tags": [], "risk": 1}, "")
	for id: String in ["dash", "double_jump", "fire_boost"]:
		GameState.add_skill(id)
	GameState.player_max_hp = HEARTS
	GameState.player_hp = GameState.effective_max_hp()

# Trial._ready 를 부르지 않고 필요한 것만 다시 적는다. 어두운 방 시험판은 거기서 제 소리를 켜는데, 이 방은 본편의 곡과 소리로 싸운다.
func _ready() -> void:
	Trial.live = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	_seen_before = GameState.seen_enemies.duplicate()
	_blocked_before = GameState.persist_blocked
	GameState.persist_blocked = true
	ShaderWarm.warm_trial()              # 불이 꺼지는 순간에 실루엣의 셰이더를 컴파일하느라 멈추지 않게 한다
	get_viewport().size_changed.connect(func() -> void:
		if _card != null:
			_filled.call())
	_enter()

func _exit_tree() -> void:
	super()
	StageDecoy.on = false

func _enter() -> void:
	_close()
	ready_run()
	var last: Node = get_tree().get_first_node_in_group("player")
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
	while is_instance_valid(last):       # 다시 하기를 눌렀다. 앞 판의 방이 치워진 다음부터 센다
		await get_tree().process_frame
	# 방이 다 서고 첫 화면이 그려진 다음에 멈춰 세우고 안내를 띄운다.
	while get_tree().get_first_node_in_group("player") == null or get_tree().get_first_node_in_group("decoy_trap") == null:
		await get_tree().process_frame
	for i in 3:
		await get_tree().process_frame
	get_tree().paused = true
	_filled = _show_start
	_show_start()

func _show_start() -> void:
	var how: Control = null
	if not OrientationGuard.is_touch_device():
		how = UiHint.of(_keys())
	_open("불 꺼진 격납고",
		"본편과 다른 방식으로 SENTINEL과 싸워 보는 시험판입니다.\n세 번 맞으면 쓰러지고, 싸우던 구간의 처음에서 바로 다시 시작합니다.",
		how, [["시작하기", _start]])

func _keys() -> String:
	if GameState.is_pad_mode():
		return "왼쪽 스틱/D-Pad : 이동   A : 점프   ↓ : 내려가기   X/RT : 사격   B/RB : 대시"
	return "%s/%s : 이동   %s : 점프   %s : 내려가기   %s : 사격   %s : 대시" % [
		GameState.action_label("move_left", "A"), GameState.action_label("move_right", "D"), GameState.action_label("jump", "Space"),
		GameState.action_label("move_down", "S"), GameState.action_label("attack", "J"), GameState.action_label("dash", "K")]

# 보스가 멈췄다(DecoyStage._on_killed).
func over(falls: int) -> void:
	await get_tree().create_timer(0.7).timeout
	get_tree().paused = true
	_filled = _show_over.bind(falls)
	_show_over(falls)

func _show_over(falls: int) -> void:
	var secs: int = int(round(took))
	var span: String = "%d분 %d초" % [secs / 60, secs % 60] if secs >= 60 else "%d초" % secs
	_open("SENTINEL이 멈췄습니다", "%s 걸렸습니다. %s" % [span, "한 번도 쓰러지지 않았습니다." if falls == 0 else "%d번 쓰러졌습니다." % falls], null,
		[["다시 하기", _enter], ["메인 메뉴로", leave]])
