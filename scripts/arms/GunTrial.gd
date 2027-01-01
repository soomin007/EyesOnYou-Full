class_name GunTrial
extends Trial

# 적의 총을 주워 쓰는 시험 방을 여는 곳. 주소 끝에 ?try=guns 를 붙여 열었을 때만 Main 이 경로로 읽어 부른다(Main.TRIALS).
# 카드의 모양과 저장을 지키는 방법은 어두운 방 시험판(Trial)에서 물려받는다. 방 안의 일은 scripts/arms/GunStage.gd 가 맡는다.

static func begin(tree: SceneTree) -> void:
	tree.root.add_child.call_deferred(GunTrial.new())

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
	SfxPlayer.bring("day_arms")
	_run()

func _exit_tree() -> void:
	super()
	GunRun.close()

func _run() -> void:
	_close()
	GunRun.start()
	var last: Node = get_tree().get_first_node_in_group("player")
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
	while is_instance_valid(last):       # 다시 하기를 눌렀다. 앞 판의 방이 치워진 다음부터 센다
		await get_tree().process_frame
	while GunStage.live == null:
		await get_tree().process_frame
	for i in 3:
		await get_tree().process_frame
	get_tree().paused = true
	_filled = _show_start
	_show_start()

# ─── 카드 ───

func _show_start() -> void:
	var how: Control = null
	if not OrientationGuard.is_touch_device():
		how = UiHint.of(_keys())
	_open("적의 총을 주워 쓰는 방",
		"경비 로봇, 저격수, 유탄병은 쓰러지면 총을 떨어뜨립니다.\n떨어진 총은 지나가면서 줍고, 탄을 다 쓰면 다시 기본 총을 듭니다.\n주운 총은 공격 버튼을 누르고 있어도 앞에 적이 있을 때만 나갑니다.\n방은 모두 네 개이고 5분쯤 걸립니다.",
		how, [["시작하기", _start]])

func _keys() -> String:
	if GameState.is_pad_mode():
		return "왼쪽 스틱/D-Pad : 이동   A : 점프   ↓ : 내려가기   X/RT : 공격   B/RB : 대시"
	return "%s/%s : 이동   %s : 점프   %s : 내려가기   %s : 공격   %s : 대시" % [
		GameState.action_label("move_left", "A"), GameState.action_label("move_right", "D"), GameState.action_label("jump", "Space"),
		GameState.action_label("move_down", "S"), GameState.action_label("attack", "J"), GameState.action_label("dash", "K")]

# 마지막 방의 출구에 도착했다(GunStage._go).
func over() -> void:
	get_tree().paused = true
	_filled = _show_over
	_show_over()

func _show_over() -> void:
	var sheet: VBoxContainer = UiKit.column(UiKit.S2)
	var t: Dictionary = GunRun.tally
	_line(sheet, "걸린 시간", _span(t["secs"]))
	_line(sheet, "쓰러진 횟수", "%d번" % t["falls"])
	sheet.add_child(UiKit.gap(UiKit.S2))
	_line(sheet, "기본 총으로 잡은 적", str(t["own"]))
	for kind: String in Arms.KINDS:
		_line(sheet, "%s으로 잡은 적" % Arms.named(kind) if kind != Arms.TUBE else "유탄 발사기로 잡은 적", str(t[kind]))
	sheet.add_child(UiKit.gap(UiKit.S2))
	_open("네 방을 모두 지났습니다", "어느 총이 재미있었는지, 빼도 되는 총이 있는지 알려 주세요.", sheet,
		[["다시 하기", _run], ["나가기", leave]])

func _line(sheet: VBoxContainer, what: String, much: String) -> void:
	var line: HBoxContainer = UiKit.row(UiKit.S4)
	for i in 2:
		var l: Label = UiKit.label([what, much][i], UiKit.BODY, UiKit.SOFT if i == 0 else UiKit.TEXT, 0 if i == 0 else 1)
		l.custom_minimum_size.x = [220.0, 90.0][i]
		line.add_child(l)
	sheet.add_child(line)
