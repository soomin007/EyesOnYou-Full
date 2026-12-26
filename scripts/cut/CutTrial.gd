class_name CutTrial
extends Trial

# 끊고 잇기의 시험판을 여는 곳(docs/design/new_spine.md 9절). 주소 끝에 ?try=cut 을 붙여 열었을 때만 Main 이 경로로 읽어 부른다(Main.TRIALS).
# 카드의 모양과 저장을 지키는 방법은 어두운 방 시험판(Trial)에서 물려받는다. 방은 CutHall 과 CutLine 이 맡는다.
# 주소에 &part=2 를 더하면 선로부터, 3 은 열차에 올라탄 자리부터, 4 는 하역장부터 시작한다.

static func begin(tree: SceneTree) -> void:
	tree.root.add_child.call_deferred(CutTrial.new())

# Trial._ready 를 부르지 않고 필요한 것만 다시 적는다. 어두운 방 시험판은 거기서 제 소리를 켠다.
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
	_enter(clampi(part(), 0, CutRooms.ROOMS.size() - 1))

func _exit_tree() -> void:
	super()
	CutRun.close()

var _from: int = 0                       # 이번 판을 시작한 자리. 처음부터 한 판이 아니면 걸린 시간을 적지 않는다

# from 은 CutRooms.ROOMS 의 몇 번째 자리부터 할지다. ask 가 false 이면 안내 카드 없이 바로 시작한다.
func _enter(from: int = 0, ask: bool = true) -> void:
	_close()
	_from = from
	CutRun.start(from)
	var last: Node = get_tree().get_first_node_in_group("player")
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
	while is_instance_valid(last):       # 다시 하기를 눌렀다. 앞 판의 방이 치워진 다음부터 센다
		await get_tree().process_frame
	while CutStage.live == null:
		await get_tree().process_frame
	if not ask:
		_start()
		return
	for i in 3:                          # 첫 화면이 그려진 다음에 멈춰 세우고 안내를 띄운다
		await get_tree().process_frame
	get_tree().paused = true
	_filled = _show_start
	_show_start()

func _show_start() -> void:
	var how: Control = null
	if not OrientationGuard.is_touch_device():
		how = UiHint.of(_keys())
	_open("폐쇄 지하철",
		"누군가 케이블로 이 시설의 장치를 움직여 요원을 노립니다.\n장치에 달린 접속함을 쏘아 케이블을 끊으면\n우리 편 AI인 VEIL이 그 장치를 이어받아 적에게 씁니다.\n\n지나갈 구간은 두 곳입니다. 네 번 맞으면 쓰러지고,\n쓰러진 자리에서 다시 시작합니다.",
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
	var picked: String = "VEIL에게 지하철을 맡기지 않고 케이블을 끊었습니다.\n본편에 넣는다면, 나중에 열차가 요원을 돕는 일도\n상대에게 빼앗겨 요원에게 달려드는 일도 없습니다." if CutRun.kept == 2 \
		else "VEIL에게 지하철을 맡겼습니다.\n본편에 넣는다면, 나중에 이 열차가 다시 요원을 돕고\n상대에게 도로 빼앗기면 요원에게 달려듭니다."
	_open("시설 안에 들어왔습니다", "%s\n\n%s%s%s" % [picked, "%s 걸렸습니다. " % _span(CutRun.secs) if _from == 0 else "",
		"한 번도 쓰러지지 않았습니다." if CutRun.falls == 0 else "%d번 쓰러졌습니다." % CutRun.falls,
		"\n이어받은 장치로 적 %d명을 쓰러뜨렸습니다." % CutRun.swept if CutRun.swept > 0 else ""], null,
		[["다시 하기", _enter], ["하역장부터 다시 하기", _enter.bind(CutRooms.ROOMS.size() - 1, false)], ["메인 메뉴로", leave]])
