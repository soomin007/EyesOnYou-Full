class_name FinalTrial
extends Trial

# 새로 지은 최종 보스전의 시험판을 여는 곳. 주소 끝에 ?try=final 을 붙여 열었을 때만 Main 이 경로로 읽어 부른다(Main.TRIALS).
# 카드의 모양과 저장을 지키는 방법은 어두운 방 시험판(Trial)에서 물려받는다. 싸움은 scripts/final/FinalStage.gd 가 맡는다.
# 주소에 &part=2 를 더하면 둘째 단계부터, 3 은 불이 꺼진 단계부터, 4 는 끝 장면부터 시작한다.

static func begin(tree: SceneTree) -> void:
	tree.root.add_child.call_deferred(FinalTrial.new())

# Trial._ready 를 부르지 않고 필요한 것만 다시 적는다. 어두운 방 시험판은 거기서 제 소리를 켜는데, 이 싸움은 본편의 곡과 소리로 한다.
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
	_enter(clampi(part(), 0, FinalRun.ENDS.size() - 1))

func _exit_tree() -> void:
	super()
	FinalRun.close()

var _from: int = 0                       # 이번 판을 시작한 단계. 처음부터 한 판이 아니면 걸린 시간을 적지 않는다

func _enter(from: int = 0) -> void:
	_close()
	_from = from
	FinalRun.start(from)
	var last: Node = get_tree().get_first_node_in_group("player")
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
	while is_instance_valid(last):       # 다시 하기를 눌렀다. 앞 판의 방이 치워진 다음부터 센다
		await get_tree().process_frame
	while FinalStage.live == null:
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
	_open("중앙 배선실",
		"시설의 케이블이 모두 모이는 방입니다.\n가장 먼저 만들어졌다가 버려진 VEIL이 여기에 갇힌 채,\n케이블로 시설의 장치를 움직입니다.\n장치에 꽂힌 케이블을 쏘아 뽑으면\n지금의 VEIL이 그 장치로 되받아칩니다.\n\n요원은 네 번 맞으면 쓰러집니다.\n싸움은 네 단계로 이어지고,\n쓰러지면 그 단계의 처음부터 다시 시작합니다.",
		how, [["시작하기", _start]])

func _keys() -> String:
	if GameState.is_pad_mode():
		return "왼쪽 스틱/D-Pad : 이동   A : 점프   ↓ : 내려가기   X/RT : 사격   B/RB : 대시"
	return "%s/%s : 이동   %s : 점프   %s : 내려가기   %s : 사격   %s : 대시" % [
		GameState.action_label("move_left", "A"), GameState.action_label("move_right", "D"), GameState.action_label("jump", "Space"),
		GameState.action_label("move_down", "S"), GameState.action_label("attack", "J"), GameState.action_label("dash", "K")]

func over() -> void:
	get_tree().paused = true
	_filled = _show_over
	_show_over()

func _show_over() -> void:
	_open("마지막 케이블을 끊었습니다", "%s%s" % ["%s 걸렸습니다. " % _span(FinalRun.secs) if _from == 0 else "", "한 번도 쓰러지지 않았습니다." if FinalRun.falls == 0 else "%d번 쓰러졌습니다." % FinalRun.falls], null,
		[["다시 하기", _enter], ["메인 메뉴로", leave]])
