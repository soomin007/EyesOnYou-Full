class_name DrillTrial
extends Trial

# 지나온 방들이 보스를 부수는 시험판을 여는 곳. 주소 끝에 ?try=boss 를 붙여 열었을 때만 Main 이 경로로 읽어 부른다(Main.TRIALS).
# 카드의 모양과 저장을 지키는 방법은 어두운 방 시험판(Trial)에서 물려받는다. 방의 진행은 scripts/drill/DrillStage.gd 가 맡는다.
# 끝 화면(over, _show_over)은 Trial 의 것과 이름을 달리한다. 어두운 방의 끝 화면이 받는 값이 바뀌어도 이 시험판이 깨지지 않는다.

static func begin(tree: SceneTree) -> void:
	tree.root.add_child.call_deferred(DrillTrial.new())

# Trial._ready 를 부르지 않고 필요한 것만 다시 적는다. 어두운 방 시험판은 거기서 제 소리를 켜는데, 이 방은 본편의 곡과 소리로 싸운다.
func _ready() -> void:
	Trial.live = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	_seen_before = GameState.seen_enemies.duplicate()
	_blocked_before = GameState.persist_blocked
	GameState.persist_blocked = true
	get_viewport().size_changed.connect(func() -> void:
		if _card != null:
			_filled.call())
	_enter()

func _exit_tree() -> void:
	super()
	DrillRun.close()

func _enter() -> void:
	_close()
	DrillRun.start()
	var last: Node = get_tree().get_first_node_in_group("player")
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
	while is_instance_valid(last):       # 다시 하기를 눌렀다. 앞 판의 방이 치워진 다음부터 센다
		await get_tree().process_frame
	while DrillStage.live == null:
		await get_tree().process_frame
	for i in 3:                          # 첫 화면이 그려진 다음에 멈춰 세우고 안내를 띄운다
		await get_tree().process_frame
	get_tree().paused = true
	_filled = _show_start
	_show_start()

func _show_start() -> void:
	var how: Control = null
	if not OrientationGuard.is_touch_device():
		how = UiHint.of(_keys())
	_open("SENTINEL의 훈련장",
		"요원이 지나온 곳을 그대로 본떠 지은 훈련장입니다. SENTINEL은 여기서 요원을 잡는 법을 배웠습니다.\n요원은 세 번 맞으면 쓰러지고, 그 방의 처음에서 다시 시작합니다.",
		how, [["시작하기", _start]])

func _keys() -> String:
	if GameState.is_pad_mode():
		return "왼쪽 스틱/D-Pad : 이동   A : 점프   ↓ : 숨기/내려가기   X/RT : 사격   B/RB : 대시"
	return "%s/%s : 이동   %s : 점프   %s : 숨기/내려가기   %s : 사격   %s : 대시" % [
		GameState.action_label("move_left", "A"), GameState.action_label("move_right", "D"), GameState.action_label("jump", "Space"),
		GameState.action_label("move_down", "S"), GameState.action_label("attack", "J"), GameState.action_label("dash", "K")]

# 마지막 방의 일이 끝났다(DrillStage.go).
func over() -> void:
	get_tree().paused = true
	_filled = _show_over
	_show_over()

func _show_over() -> void:
	_open("SENTINEL이 멈췄습니다", "%s 걸렸습니다. %s" % [_span(DrillRun.secs), "한 번도 쓰러지지 않았습니다." if DrillRun.falls == 0 else "%d번 쓰러졌습니다." % DrillRun.falls], null,
		[["다시 하기", _enter], ["메인 메뉴로", leave]])
