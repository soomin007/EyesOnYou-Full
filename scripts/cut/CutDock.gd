class_name CutDock
extends CutRoom

# 막 2의 끝에 있는 지하 승강장(MapsSubway._dock 의 "hall"). 막 2의 마지막 장소에서 나온 요원이 여기에서 열차를 타고 막 3으로 간다.
# 적은 없다. 이 막에서 VEIL 이 빼앗은 장치들이 승강장 앞에 서 있고, 요원을 건드리지 않는다. 김을 밟고 뛰면 올려 주고, 전기는 발밑에서
# 튀기만 하고, 추에는 올라설 수 있다. 막 2에서 한 번도 빼앗지 않은 장치는 불이 꺼져 있다.
#
# 승강장 위에는 막 1의 하역장에 있던 것과 같은 하늘빛 접속함이 매달려 있다(CutRelay). 지나가면 빼앗은 장치를 VEIL 이 계속 맡고,
# 쏘아 끊으면 장치와 등이 접속함에 가까운 것부터 꺼진다. 지나간 다음에도 떠나기 전까지는 돌아서서 쏠 수 있다.
# 결정은 GameState.held 에 남는다. 하나도 빼앗지 않은 판에는 맡길 것이 없으므로 접속함도 없다.
#
# 열차는 막 1에서 정한 대로다. 맡겼으면 VEIL 이 불을 켜고 선로의 문을 열어 준다. 끊었으면 승강장 끝의 레버를 요원이 당긴다.
# 지붕에 올라타면 열차가 굴로 들어가고, 달리는 채로 화면이 어두워지며 스테이지가 끝난다.
# 굴의 유리창 너머로 막 3의 서버실이 지나가는 동안 한마디를 듣는다. 두 막에서 모두 맡긴 사람에게는 옛 VEIL 의 빛이 다시 찾아와 말한다(CutGhost).
# 그 밖에는 VEIL 이 말한다. 장치를 맡겨 준 사람에게는 떠오른 것을 먼저 말하고, 끊은 사람에게는 말하지 않은 것이 있다고만 한다.

const CEILING: float = CutLine.CEILING
const DECK: Vector3 = Vector3(1120.0, 1800.0, 336.0)     # 승강장의 왼쪽 끝과 오른쪽 끝, 그리고 윗면
const CRATE: Vector3 = Vector3(1185.0, 1275.0, 252.0)    # 그 위에 놓인 화물 상자
const RELAY: Vector2 = Vector2(1400.0, 221.0)            # 상자에 올라서면 서서 쏘아 맞힌다. 바닥에서 잰 높이는 하역장의 것과 같다
const PASSED: float = 1540.0                             # 여기를 지나면 접속함을 그대로 둔 것이다
const LEVER: Vector2 = Vector2(1700.0, 304.0)
const TAIL: float = 1850.0                               # 서 있는 열차의 꼬리. 꼬리에 붙은 낮은 발판이 승강장의 끝에 닿는다
const STOP: float = TAIL + CutTrain.HALF
const MOUTH: float = 2800.0                              # 굴의 입구에 있는 선로의 문
const LAMPS: Array[float] = [1590.0, 1830.0, 2090.0, 2370.0, 2640.0]
const SURGE_V: float = 900.0                             # 하늘빛이 천장을 따라 번지는 빠르기
const LEAD: float = 250.0                                # 달리는 동안 카메라가 앞을 더 보여 주는 거리
const STUCK: float = 4.0                                 # 할 일을 앞에 두고 이만큼 머물면 VEIL 이 거든다
const PANE: float = 2700.0                               # 요원이 여기까지 오면 굴의 유리창이 화면에 들어온다. VEIL 은 그때 말한다
const TALK: float = 3.4                                  # 말할 차례가 오지 않더라도 그 뒤로 이만큼 달리면 스테이지가 끝난다
const HEARD: float = 1.3                                 # 말이 이만큼 남으면 끝내기 시작한다. 남은 말은 어두워지는 동안 마저 보인다
const KINDS: Array = ["steam", "spark", "weight"]        # 이 막의 끝에서 맡기거나 끊는 장치
# 승강장 앞에 세우는 장치와 그 자리. 만드는 이는 CutRoom.makers 이다
const SHOWN: Array = [["steam", Vector2(700.0, 420.0)], ["spark", Vector2(860.0, 420.0)], ["weight", Vector2(1020.0, 420.0)]]

enum { IN, KEPT, LEFT, RODE }

const LINES: Dictionary = {
	"dock_all": ["이 접속함을 두고 가시면 증기와 전기, 화물 추는 제가 계속 맡겠습니다.", "이 접속함을 두고 가시면 증기와 전기, 화물 추는 제가 계속 맡을게요.", 3.8],
	"dock_some": ["이 접속함을 두고 가시면 빼앗은 장치는 제가 계속 맡겠습니다.", "이 접속함을 두고 가시면 빼앗은 장치는 제가 계속 맡을게요.", 3.6],
	"rail_mine": ["제 접속함입니다. 두 발 더 쏘시면 끊깁니다.", "제 접속함이에요. 두 발 더 쏘시면 끊겨요.", 2.4],
	"dock_last": ["알겠습니다. 여기 장치에도 손대지 않겠습니다.", "알겠어요. 여기 장치에도 손대지 않을게요.", 2.8],
	"dock_lever": ["저 열차는 제가 움직일 수 없습니다. 레버를 당기십시오.", "저 열차는 제가 움직일 수 없어요. 레버를 당기세요.", 3.0],
	"dock_board": ["열차가 떠날 준비를 마쳤습니다. 지붕에 올라타십시오.", "열차가 떠날 준비를 마쳤어요. 지붕에 올라타세요.", 3.0],
	"dock_known": ["저 서버실은 처음 봅니다. 그런데 처음 온 곳 같지가 않습니다.", "저 서버실은 처음 봐요. 그런데 처음 온 곳 같지가 않네요.", 3.6],
	"dock_untold": ["저 서버실에 대해 아직 보고하지 않은 것이 있습니다. 확실해지면 말씀드리겠습니다.", "저 서버실에 대해 아직 말씀드리지 않은 게 있어요. 확실해지면 말씀드릴게요.", 4.0],
	"dock_ghost": ["저도 열차 다음에 증기와 전기를 맡았습니다.", "저도 열차 다음에 증기와 전기를 맡았습니다.", 3.4],      # 옛 VEIL 의 말. 말투는 요원과의 사이를 따르지 않는다
}

var part: int = IN
var mine: Array = []                     # 이 판에서 빼앗은 장치들. 접속함이 정하는 것도 이것뿐이다
var train: CutTrain = null
var gate: CutGate = null
var relay: CutRelay = null
var gloom: CutGloom = null
var ghost: CutGhost = null
var lever: LeverInteractable = null
var toys: Array = []                     # 승강장 앞의 장치 [장치, 자리의 x]
var _surge: float = INF                  # 번지는 하늘빛의 자리
var _after: float = 0.0                  # 정한 뒤 흐른 시간
var _stuck: float = 0.0
var _rode: float = 0.0                   # 떠난 뒤 흐른 시간
var _talk: float = 0.0                   # 유리창이 보이고부터 흐른 시간
var _heard: bool = false                 # VEIL 이 그 말을 시작했다
var _lead: float = 0.0
var _asked: Dictionary = {}
var _glow: Node2D = null

func place() -> bool:
	return true

func furnish() -> void:
	var free: bool = GameState.dock_from == ""          # 방을 둘러보는 중이거나 시험이다. 다 빼앗은 것으로 치고 처음부터 고른다
	mine = KINDS.duplicate() if free and GameState.taken.is_empty() else KINDS.filter(func(k: String) -> bool: return GameState.taken.has(k))
	GameState.hold(KINDS, 0)
	train = CutTrain.new()
	host.add_child(train)
	train.by_hand = int(GameState.held.get("train", 1)) == 2
	train.setup(self, STOP, CutTrain.S.DONE)
	train.sleep()
	gate = CutGate.new()
	host.add_child(gate)
	gate.setup(self, MOUTH)
	gloom = CutGloom.of(host, DECK.x, 5200.0, LAMPS, RELAY.x)
	if not mine.is_empty():
		relay = CutRelay.of(self, RELAY, CEILING + 12.0, 0.0, 5200.0)
		relay.box.cut.connect(_on_relay_cut)
		relay.box.jolted.connect(_on_relay_hit)
	for one: Array in SHOWN:
		if not makers.has(one[0]):
			continue
		var d: Node2D = (makers[one[0]] as GDScript).call("asleep", self, one[1])
		toys.append([d, (one[1] as Vector2).x])
		if mine.has(one[0]):
			d.call("wake")
	if train.by_hand:
		lever = host.secrets._spawn_lever(LEVER, "dock_train")
		lever.pulled.connect(func(_id: String) -> void: _call_train())
	ghost = CutGhost.of(self, CEILING, ["dock_ghost"] + (LINES["dock_ghost"] as Array))
	_glow = Fx.canvas(host, _draw_glow, 0)
	SfxPlayer.bring("day_line")

func _ears() -> CutSound:
	var ears := CutTrainSound.new()
	ears.stage = self
	return ears

func _say(key: String, about: Variant = null, how: Dictionary = {}) -> void:
	if not _asked.has(key):
		_asked[key] = true
		_tell([key] + (LINES[key] as Array), about, how)

func rival_at() -> Vector2:
	return ghost.spot()

# 달리는 열차에서는 레벨이 올라도 고르는 창을 띄우지 않는다.
func busy() -> bool:
	return part == RODE

func hushed() -> bool:
	return relay != null and relay.box.done

# ─── 매 프레임 ───

func run(delta: float) -> void:
	var p: Player = agent()
	match part:
		IN:
			_offer(p)
		KEPT, LEFT:
			_after += delta
			_spread(delta)
			_ready_train(p, delta)
		RODE:
			_rode += delta
			_leave(delta)
	_look_ahead(delta)
	_shine(delta)

func run_out(delta: float) -> void:
	_look_ahead(delta)
	_shine(delta)

func _shine(delta: float) -> void:
	ghost.hover(delta)
	gloom.shine(agent().global_position.x)
	_glow.queue_redraw()

func _look_ahead(delta: float) -> void:
	var to: float = LEAD * clampf(train.v / CutTrain.RIDE_V, 0.0, 1.0) if part == RODE else 0.0
	_lead = lerpf(_lead, to, 1.0 - exp(-2.2 * delta))
	host.camera.position.x = _lead

# ─── 접속함 ───

func _offer(p: Player) -> void:
	if relay == null:
		if p.global_position.x > RELAY.x:        # 맡길 것이 없는 판이다. 열차만 기다린다
			part = KEPT
		return
	if view_x().y > RELAY.x + CutBox.SIZE.x:
		_say("dock_all" if mine.size() == KINDS.size() else "dock_some", relay.box, {"again": true, "over": func() -> bool: return part != IN})
	if p.global_position.x > PASSED:
		part = KEPT
		relay.keep(mine)
		_surge = RELAY.x

# 처음 맞힌 순간에만 말한다. 이미 끊기로 한 사람을 말리지는 않는다.
func _on_relay_hit() -> void:
	if _asked.has("rail_mine"):
		return
	_asked["rail_mine"] = true
	var words: Array = LINES["rail_mine"]
	host.subtitles._show_veil_subtitle(VeilDialogue.banded(str(words[0]), str(words[1])), float(words[2]), false, true)

# 끊으면 빼앗은 적이 없는 장치까지 함께 끊긴다. 이 승강장을 지나는 케이블이 모두 여기로 모이기 때문이다.
func _on_relay_cut() -> void:
	if part == IN:
		_after = 0.0
	part = LEFT
	relay.lose(KINDS)
	_surge = INF
	gloom.all(CutGloom.OFF, 1.6)
	for one: Array in toys:
		_put_out(one[0], absf(float(one[1]) - RELAY.x) / SURGE_V + 0.25)

# 장치 하나가 꺼진다. 접속함에서 먼 것일수록 늦다.
func _put_out(d: Node2D, wait: float) -> void:
	if await rest(wait) and is_instance_valid(d):
		d.call("sleep")

# 하늘빛이 천장을 따라 번지며 지나간 자리의 등을 켠다.
func _spread(delta: float) -> void:
	if is_inf(_surge) or _surge > host.STAGE_LENGTH:
		return
	var was: float = _surge
	_surge += SURGE_V * delta
	gloom.light_to(_surge)
	for x in LAMPS:
		if was < x and _surge >= x:
			SfxPlayer.play_at("lamp_lit", Vector2(x, 60.0), 0.0, [1.0, 1.0, 1.335, 1.498, 2.0][LAMPS.find(x)])

func _draw_glow(ci: Node2D) -> void:
	gloom.glow(ci)
	if part == KEPT and _surge < host.STAGE_LENGTH:
		CutCable.comet(ci, _surge, CEILING + 12.0, CutCable.CYAN, 1.0)

# ─── 열차 ───

func _ready_train(p: Player, delta: float) -> void:
	if part == LEFT and _after > 0.9:
		_say("dock_last", null, {"again": true, "wait": 3.0})
	if train.by_hand:
		if not lever.locked:
			_stuck += delta
			if _stuck > STUCK:
				_say("dock_lever", lever, {"again": true, "over": func() -> bool: return lever.locked})
			return
	elif not gate.opening:
		if _after > (0.5 if part == KEPT else 1.8):       # 끊은 사람에게는 등이 다 꺼진 다음에 온다
			_call_train()
		return
	_stuck = _stuck + delta if not train.aboard else 0.0
	if _stuck > STUCK * 2.0 and p.global_position.x < TAIL:
		_say("dock_board", train, {"again": true, "over": func() -> bool: return part == RODE})

# 열차에 불이 들어오고 선로의 문이 열린다.
func _call_train() -> void:
	_stuck = 0.0
	gate.lift()
	train.wake()
	if not train.by_hand:
		SfxPlayer.play("train_call")             # VEIL 은 늘 경적으로 알린다

func on_depart() -> void:
	part = RODE
	SfxPlayer.play("train_go")
	quake(4.0, 0.4)

# 굴에 들어서면 스테이지가 끝난다. 달리는 동안의 말을 다 들은 다음이다.
func _leave(delta: float) -> void:
	var x: float = agent().global_position.x
	var rail: int = int(GameState.held.get("train", 0))
	var kept: bool = relay != null and not relay.box.done
	if kept and rail == 1:
		if x > MOUTH + 120.0:
			ghost.come()
	elif x > PANE:
		_say("dock_known" if kept or (relay == null and rail == 1) else "dock_untold", null, {"again": true, "first": true, "wait": 1.5, "then": func() -> void: _heard = true})
		_talk += delta
		if _talk < TALK and (not _heard or host.subtitles.wait_left(false) > HEARD):
			return
	if x < MOUTH + 120.0 or ghost.left > CutGhost.HEARD:
		return
	if relay != null:
		CutRelay.settle(mine if kept else KINDS, not kept)
	GameState.leave_dock()
	host.goal_reached = true
	host.stage_clear._trigger_stage_clear()
