class_name CutLine
extends CutRoom

# 폐쇄 지하철의 둘째 방, 시설로 들어가는 선로. 방 전체가 한 장면이라 이 대본이 맡는다(MapsSubway._subway_line 의 "hall"). 두 번 끊는다.
# 먼저 옛 VEIL 의 열차를 만난다. 제 경비가 선로에 서 있어도 멈추지 않는다. 정비 통로에 올라 신호기의 접속함을 끊으면 VEIL 이 열차를 부른다.
# 그 열차가 길을 막은 무리를 쓸어 내고 요원 앞에 선다. 올라타면 달린다. 달리는 도중에 옛 VEIL 이 열차를 도로 붙잡아 세우고 경비를 내려보낸다.
# 앞 신호기의 접속함까지 끊으면 열차는 그대로 셔터를 뚫고 시설 안으로 들어간다.
# 걸어서는 갈 수 없다. 첫 신호기 너머에 선로의 문(PORTAL)이 있고, 그 문은 열차가 지날 때만 열린다.
#
# 열차가 선 하역장에는 하늘빛이 흐르는 접속함이 하나 있다. VEIL 의 회선이 시설로 넘어가는 자리다(CutRelay). 그냥 지나가면 VEIL 이 이 역을
# 계속 맡아 문 뒤의 경비를 포탑으로 쓸고 문을 열어 준다. 쏘아 끊으면 불이 꺼지고, 경비가 문을 열고 나와 요원 혼자 싸운다.
# 이 결정은 GameState.held 에 남아 다음 막부터의 포탑과 열차를 정한다.
#
# 여기서 쓰러지면 막의 처음으로 돌아가지 않고 닿은 자리에서 다시 한다(GameState.hall_place). 1 은 선로의 처음, 2 는 열차에 올라탄 자리,
# 3 은 하역장이다. 들보를 한 번 맞아 보아야 뛰는 때를 아는 방이라, 그때마다 두 스테이지를 되풀이하게 하지 않는다.

const CEILING: float = -88.0             # 케이블이 지나는 높이
const DOOR: float = 11000.0              # 셔터. 하역장의 자리는 모두 여기에서 잰다
const FAR: float = DOOR + 2600.0         # 케이블이 오는 쪽의 끝
const CALL: Vector2 = Vector2(1640.0, 227.0)
const GRAB: Vector2 = Vector2(8000.0, 259.0)
const STOP: float = 2010.0               # 처음 서는 자리. 꼬리가 정비 통로의 오른쪽 끝(1560)에 닿는다
const PORTAL: float = 2560.0             # 선로의 문. 서 있는 열차의 앞얼굴에서 120 떨어져 있다
const BLOCK: float = 1790.0              # 선로를 막는 무리의 맨 앞에 선 방패병
const GRAB_STOP: float = 7440.0          # 도로 붙잡힌 열차가 서는 자리. 앞얼굴이 접속함에서 130 못 미친다
const WARN_X: float = 300.0
const BEAMS: Array[float] = [3500.0, 5350.0, 6450.0, 8900.0, 9700.0, 10350.0]
const HIGH: float = 150.0                # 높은 정비 다리의 윗면
const HATCH: Array[float] = [7110.0, 7250.0, 7795.0]      # 옛 역의 천장에 열려 있는 정비 구멍. 방의 그림에 뚜껑이 처져 있다(tools/bake/rooms/cut_0.gd)
const LEAD: float = 250.0                # 달리는 동안 카메라가 앞을 더 보여 주는 거리
const STUCK: float = 7.0                 # 할 일을 앞에 두고 이만큼 머물면 VEIL 이 거든다. 스스로 하는 사람에게는 말하지 않는다
const STOP_IN: float = DOOR + 40.0       # 셔터를 뚫고 서는 자리. 앞얼굴이 하역 승강장에서 30 못 미친다
const DOCK: float = DOOR + 500.0         # 하역 승강장의 왼쪽 끝. 바닥까지 꽉 찬 단이다(MapsSubway._subway_line)
const DOCK_END: float = DOOR + 860.0
const DOCK_TOP: float = 336.0
const RELAY: Vector2 = Vector2(DOOR + 1060.0, 305.0)
const PASSED: float = DOOR + 1200.0      # 여기를 지나면 접속함을 그대로 둔 것이다
const GATE: float = DOOR + 1600.0
const GUN_IN: Vector2 = Vector2(DOOR + 1820.0, 150.0)
const DAZE: float = 2.6                  # 회선을 끊은 판에서 문 뒤의 경비가 멈춘 포탑을 올려다보는 시간
const LAMPS: Array[float] = [DOOR + 690.0, DOOR + 1260.0, DOOR + 1490.0, DOOR + 1730.0, DOOR + 1980.0]
const LAMP_Y: float = -34.0
const SURGE_V: float = 900.0             # 하늘빛이 시설로 번지는 빠르기
const BREAK: float = 1800.0              # 열차의 앞이 셔터에서 이만큼 남았을 때 뚫고 들어간다고 알린다. 달리는 빠르기로 3초 가까이 전이다
const HOVER: float = 4.4                 # 옛 VEIL 의 빛이 요원의 머리 위로 다가와 말하고 물러나기까지
const HEARD: float = 2.0                 # 남은 시간이 이만큼이면 마지막 말을 다 읽었을 때다. 요원이 문으로 나가는 중이면 여기까지 기다린다
const FACE_X: float = 330.0              # 화면의 오른쪽 끝에서 여기까지는 VEIL 의 얼굴이 가리므로 그 빛을 두지 않는다
const CHASE: float = 170.0               # 달아나는 보랏빛이 화면 가운데보다 이만큼 앞서 간다. 오른쪽 위에 있는 VEIL 의 얼굴과 겹치지 않는다

enum { LOOK, CALLED, RODE, HELD, FREE, SMASHED, IN, KEPT, LEFT }
const BOTH: Array = ["gun", "train"]     # 이 막의 끝에서 맡기거나 끊는 장치

# VEIL 의 말 [합쇼체, 해요체, 초]. 앞의 다섯은 길을 모를 때 거드는 말이라, 스스로 알아낸 사람은 듣지 않는다. 한 번 들으면 다음 판에서도 하지 않는다.
const LINES: Dictionary = {
	"rail_train": ["열차가 옵니다. 위쪽 발판으로 올라가십시오.", "열차가 와요. 위쪽 발판으로 올라가세요.", 2.6],
	"rail_signal": ["저 신호기의 케이블이 열차를 부릅니다. 접속함을 쏘십시오.", "저 신호기의 케이블이 열차를 불러요. 접속함을 쏘세요.", 3.2],
	"rail_gate": ["이 문은 열차가 지날 때만 열립니다.\n지나온 신호기의 케이블을 끊어 주시면 제가 열차를 부르겠습니다.", "이 문은 열차가 지날 때만 열려요.\n지나온 신호기의 케이블을 끊어 주시면 제가 열차를 부를게요.", 4.8],
	"rail_board": ["열차를 세웠습니다. 지붕에 올라타십시오.", "열차를 세웠어요. 지붕에 올라타세요.", 2.6],
	"rail_box": ["앞 신호기의 접속함을 쏘십시오.", "앞 신호기의 접속함을 쏘세요.", 2.2],
	"rail_beam": ["앞에서 노란 들보가 옵니다. 뛰어넘으십시오.", "앞에서 노란 들보가 와요. 뛰어넘으세요.", 2.0],
	"rail_ours": ["열차를 부르겠습니다.", "열차를 부를게요.", 1.8],
	"rail_ride": ["저는 열차를 움직이는 법을 배운 적이 없습니다.\n그런데 알고 있었습니다.", "열차를 움직이는 법은 배운 적이 없어요.\n그런데 알고 있었어요.", 4.2],
	"rail_grab": ["누군가 열차를 도로 붙잡았습니다.", "누군가 열차를 도로 붙잡았어요.", 2.2],
	"rail_break": ["셔터를 부수고 지나가겠습니다.", "셔터를 부수고 지나갈게요.", 1.9],
	"rail_relay": ["저 접속함을 두시면 앞으로 포탑과 열차는 제가 맡습니다.\n끊으시면 아무도 조종하지 못합니다.", "저 접속함을 두시면 앞으로 포탑과 열차는 제가 맡을게요.\n끊으시면 아무도 조종하지 못해요.", 4.8],
	"rail_mine": ["제 접속함입니다. 두 발 더 쏘시면 끊깁니다.", "제 접속함이에요. 두 발 더 쏘시면 끊겨요.", 2.4],
	"rail_last": ["알겠습니다. 포탑과 열차에는 손대지 않겠습니다.", "알겠어요. 포탑과 열차에는 손대지 않을게요.", 3.0],
	"rail_ghost": ["저도 처음에는 열차 한 대만 맡았습니다.", "저도 처음에는 열차 한 대만 맡았습니다.", 3.4],      # 옛 VEIL 의 말. 말투는 요원과의 사이를 따르지 않는다
}

var train: CutTrain = null
var shutter: CutShutter = null
var call_pole: CutPole = null
var grab_pole: CutPole = null
var part: int = LOOK
var _rush_t: float = INF                 # 옛 VEIL 의 열차가 다시 오기까지
var _passed: bool = false                # 그 열차가 한 번 지나갔다
var _blocked: bool = false               # 무리가 선로를 막아섰다
var _drops: Array = []                   # 다리에서 지붕으로 뛰어내릴 경비 [적, 요원보다 이만큼 앞에 내려선다]
var _waves: int = 0
var _wave_t: float = 0.0
var _lead: float = 0.0
var _runner: float = INF                 # 시설 쪽으로 달아나는 보랏빛의 자리
var _runner_art: Node2D = null
var relay: CutRelay = null
var gate: CutGate = null
var portal: CutGate = null
var gun: CutGun = null
var gloom: CutGloom = null
var _guards: Array[Enemy] = []           # 문 뒤의 경비
var _surge: float = INF                  # 시설로 번지는 하늘빛의 자리
var _ghost: float = 0.0                  # 옛 VEIL 의 빛이 천장에 머무는 남은 시간
var _ghost_x: float = 0.0
var _voiced: bool = false                # 그 빛이 말을 시작했다
var _mute: float = 0.0                   # 빛이 와서 말할 차례를 기다린 시간
var _still: float = 0.0                  # 문 너머의 싸움이 끝난 뒤 흐른 시간
var _stuck: float = 0.0                  # 할 일을 앞에 두고 머문 시간
var _after: float = 0.0                  # 정한 뒤 흐른 시간
var _more: bool = false
var _warned: bool = false                # 옛 VEIL 이 열차를 한 번 불렀다
var _asked: Dictionary = {}              # 이 방에서 이미 맡긴 말

# ─── 놓기 ───

# 처음부터 서 있는 적은 방 자료에 있다. 다시 하는 자리보다 앞의 적은 세우지 않는다.
func place() -> bool:
	GameState.hold(BOTH, 0)                      # 하역장에서 쓰러져 다시 왔으면 처음부터 다시 고른다
	GameState.hall_place = maxi(GameState.hall_place, 1)
	var at: int = GameState.hall_place
	var foes_in: Dictionary = host._map_data.get("enemies", {})
	for kind: String in foes_in:
		for one: Dictionary in foes_in[kind]:
			var spot: Vector2 = one["pos"]
			if spot.x > GATE:
				_guards.append(put(kind, spot, one))          # 하역장의 문 뒤. 문이 열릴 때까지는 바깥의 소리를 듣지 못한다
			elif at == 1 or (at == 2 and spot.x > PORTAL):
				var e: Enemy = put(kind, spot, one)
				if one.has("lead"):
					_drops.append([e, float(one["lead"])])
	return true

# 적을 세운다. 이 방은 쓰러진 자리에서 다시 하고, 멈춘 열차 위의 무리는 접속함을 끊을 때까지 되풀이해서 온다.
# 그래서 같은 적(tag 나 종류와 자리로 가린다)에게서는 경험치와 점수를 한 번만 준다. 회복 조각은 그때마다 남긴다.
func put(kind: String, at: Vector2, traits: Dictionary = {}) -> Enemy:
	var id: String = str(traits.get("tag", "%s:%d" % [kind, int(at.x)]))
	var paid: bool = GameState.hall_foes.get(id) == true
	var e := host.waves._spawn_enemy(int(StageWaves.KIND_IDS[kind]), at, -1, -1, false, paid, traits) as Enemy
	if not paid and (GameState.hall_foes.has(id) or traits.has("lost")):
		GameState.stage_enemies_spawned -= 1      # 앞서 세웠을 때 이미 셌거나, 요원의 몫이 아니다
	GameState.hall_foes[id] = paid
	e.killed.connect(func(where: Vector2) -> void:
		if e.env_killed:
			return
		if paid:
			HealShard.drop(host, where, host.player)
		GameState.hall_foes[id] = true)
	return e

# 옛 VEIL 의 열차가 지나간 다음, 화면 밖에서 무리가 선로를 막아선다. VEIL 이 부른 열차가 이들을 쓸고 들어온다.
# 처음부터 세워 두면 옛 VEIL 의 열차가 먼저 모두 쓸어 버린다. 막아선 뒤에 요원이 선로로 내려가 그 열차를 또 부르면 그때는 정말 쓸린다.
func _block() -> void:
	_blocked = true
	var x: float = maxf(BLOCK, view_x().y + 70.0)
	if x > PORTAL - 480.0:
		return
	put("shield", Vector2(x, 420.0), {"face": -1, "post": true, "tag": "block"})
	for i in 4:
		put("patrol", Vector2(x + 72.0 + 66.0 * float(i), 420.0), {"face": -1, "post": true, "tag": "block%d" % i, "gem": false})

func furnish() -> void:
	train = CutTrain.new()
	host.add_child(train)
	match GameState.hall_place:
		2:
			train.setup(self, STOP)
		3:
			train.setup(self, STOP_IN, CutTrain.S.DONE)
		_:
			train.setup(self)
	shutter = CutShutter.new()
	host.add_child(shutter)
	shutter.setup(self, DOOR, GameState.hall_place >= 3)
	portal = CutGate.new()
	host.add_child(portal)
	portal.setup(self, PORTAL)
	_furnish_yard()
	host.veil_beats._veil_sight._called = VeilSight.CALLS      # "위쪽, 정찰병입니다." 같은 말은 하지 않는다. 이 방의 적은 보이는 데로 내려오거나 열차가 친다
	for x in BEAMS:
		var b := CutBeam.new()
		b.stage = self
		b.position = Vector2(x, 0.0)
		b.z_index = 3
		host.add_child(b)
	call_pole = CutPole.of(self, CALL.x, CALL.y, CEILING, GRAB.x)
	call_pole.box.cut.connect(_on_call_cut)
	grab_pole = CutPole.of(self, GRAB.x, GRAB.y, CEILING, FAR, -104.0)       # 이 자리에는 천장 밑에 정비 통로가 지나간다
	grab_pole.box.cut.connect(_on_grab_cut)
	_runner_art = Fx.canvas(host, _draw_runner, 0)
	match GameState.hall_place:
		2:
			_board_again()
		3:
			_yard_again()

func _ears() -> CutSound:
	var ears := CutTrainSound.new()
	ears.stage = self
	return ears

func _furnish_yard() -> void:
	gloom = CutGloom.of(host, DOOR + 20.0, DOOR + 2400.0)
	relay = CutRelay.of(self, RELAY, CEILING + 12.0, DOOR + 30.0, FAR)
	relay.box.cut.connect(_on_relay_cut)
	relay.box.jolted.connect(_on_relay_hit)
	gate = CutGate.new()
	host.add_child(gate)
	gate.setup(self, GATE)
	gun = CutGun.asleep(self, GUN_IN)

# 이미 끊은 신호기로 둔다.
func _already(pole: CutPole) -> void:
	pole.box.done = true
	pole.box.collision_layer = 0
	pole.box.visible = false
	pole.cable.snap(1.0)
	pole.lamp = 2.0

func _stand(x: float) -> void:
	var p: Player = agent()
	p.global_position = Vector2(x, train.roof() - 1.0)
	p.reset_physics_interpolation()
	host.camera.reset_smoothing()

# 열차에 올라탄 자리에서 다시 시작한다.
func _board_again() -> void:
	part = CALLED
	_already(call_pole)
	_runner = CALL.x + 900.0
	_stand(STOP - 60.0)

# 하역장에서 다시 시작한다. 접속함을 어떻게 할지도 다시 정한다.
func _yard_again() -> void:
	part = IN
	_already(call_pole)
	_already(grab_pole)
	_stand(STOP_IN + 120.0)

# ─── 말 ───

# 이 방에서 한 번 맡긴 말은 다시 맡기지 않는다.
func _say(key: String, about: Variant = null, how: Dictionary = {}) -> void:
	if not _asked.has(key):
		_asked[key] = true
		_tell([key] + (LINES[key] as Array), about, how)

func points_at(b: CutBox) -> bool:
	return (b == call_pole.box and saying("rail_signal")) or (b == grab_pole.box and saying("rail_box"))

# 달리는 동안에는 레벨이 올라도 고르는 창을 띄우지 않는다. 들보를 뛰어넘는 중에 멈추면 돌아왔을 때 걸려 넘어진다.
func busy() -> bool:
	return part >= RODE and part <= SMASHED and not falling

func hushed() -> bool:
	return part == LEFT

# 열차가 칠 무리와 VEIL 의 포탑이 맡을 무리를 두고는 피해 가라고 따로 말하지 않는다.
func covers(e: Enemy) -> bool:
	if part < SMASHED and e.global_position.y > train.roof() + 20.0 and e.global_position.x < DOOR:
		return true
	return gun.ours and gun._sees(e)

# ─── 매 프레임 ───

func run(delta: float) -> void:
	var p: Player = agent()
	match part:
		LOOK:
			_watch_track(p, delta)
		CALLED:
			_stuck = _stuck + delta if train.st == CutTrain.S.WAIT else 0.0
			if _stuck > STUCK * 0.6:
				_say("rail_board", train, {"over": func() -> bool: return part != CALLED})
		RODE:
			_let_drop(p)
			_tell_beam(p)
			if train.front() > GRAB.x - 1180.0:
				_grab()
		HELD:
			_send_waves(delta)
			_stuck += delta
			if _stuck > STUCK * 1.4:
				_say("rail_box", grab_pole.box)
		FREE:
			_let_drop(p)
			if train.front() > DOOR - BREAK:
				_say("rail_break", null, {"once": true, "first": true, "wait": 1.2, "over": func() -> bool: return part != FREE})
			if train.front() >= DOOR:
				_smash()
		SMASHED:
			if train.front() >= DOOR + 60.0 and train.st == CutTrain.S.RIDE:
				train.halt(STOP_IN)
		IN:
			_offer(p)
		KEPT, LEFT:
			_after += delta
			_go_in(p, delta)
	_mind_portal(p)
	_look_ahead(delta)
	_run_away(delta)
	_shine(delta)

# 달리는 동안 카메라가 앞을 더 보여 준다.
func _look_ahead(delta: float) -> void:
	var to: float = 0.0
	if train.st == CutTrain.S.RIDE or train.st == CutTrain.S.GRAB:
		to = LEAD * clampf(train.v / CutTrain.RIDE_V, 0.0, 1.0)
	elif part == SMASHED or part == IN:              # 열차가 서는 동안 하늘빛 접속함이 화면에 들어온다
		to = clampf(RELAY.x - agent().global_position.x - 330.0, 0.0, 350.0)
	_lead = lerpf(_lead, to, 1.0 - exp(-2.2 * delta))
	host.camera.position.x = _lead

# ─── 1. 옛 VEIL 의 열차 ───

func _watch_track(p: Player, delta: float) -> void:
	_rush_t -= delta
	if p.global_position.x > WARN_X and is_inf(_rush_t):
		_rush_t = 0.0
	if _rush_t <= 0.0 and train.st == CutTrain.S.AWAY and (p.global_position.y > 400.0 or not _warned):
		_warned = true
		_rush_t = CutTrain.AGAIN
		train.warn()
		_say("rail_train", null, {"first": true, "wait": 1.0})
	var due: bool = train.st == CutTrain.S.WARN
	call_pole.lamp = 1.0 if due or train.st == CutTrain.S.RUSH else 0.0
	call_pole.cable.rush = move_toward(call_pole.cable.rush, 1.0 if due else 0.0, delta * 4.0)
	if not _blocked and train.st == CutTrain.S.AWAY and (_passed or p.global_position.x > 900.0):
		_block()
	if _passed and p.global_position.x > 1000.0:
		_stuck += delta
		if _stuck > STUCK:
			_say("rail_signal", call_pole.box)
	if p.global_position.x > PORTAL - 560.0:
		_say("rail_gate", portal, {"off": Vector2(0.0, 300.0), "over": func() -> bool: return part != LOOK})

func on_passed() -> void:
	_passed = true

# 선로의 문. 열차가 지날 때만 연다. 문짝이 다 올라간 다음에 열차가 닿도록, 다 열리는 데 걸리는 만큼 먼저 연다.
# 열린 사이에 문을 넘어간 요원이 있으면 돌아올 때까지 열어 둔다.
func _mind_portal(p: Player) -> void:
	var on: bool = part >= RODE or (portal.open_k > 0.0 and p.global_position.x > PORTAL - 48.0)
	if train.st == CutTrain.S.WARN and train.t > CutTrain.WARN - CutGate.LIFT - 0.05:
		on = true
	if train.st == CutTrain.S.RUSH and train.front() > PORTAL - 60.0:
		on = true
	if on:
		portal.lift()
	else:
		portal.shut()

func _on_call_cut() -> void:
	on_cut(call_pole.box, call_pole.cable)
	part = CALLED
	_runner = CALL.x
	call_pole.lamp = 0.0
	await reach(call_pole.box.home)
	if not host.is_inside_tree() or falling:
		return
	call_pole.lamp = 2.0
	if not _asked.has("rail_gate"):            # 문 앞에서 이미 부르겠다고 했으면 되풀이하지 않는다
		_say("rail_ours", null, {"once": true, "first": true, "wait": 1.5})
	if await rest(0.55) and not falling:
		while train.st == CutTrain.S.RUSH:       # 옛 VEIL 의 열차가 아직 지나가는 중이면 다 지나간 다음에 부른다
			await host.get_tree().physics_frame
		train.call_ours(STOP)

# 여기서부터 다시 시작할 수 있다.
func _reach(place_: int) -> void:
	if GameState.hall_place < place_:
		GameState.hall_place = place_
		GameState.hall_falls = 0

func on_stopped() -> void:
	_reach(2)

func on_depart() -> void:
	part = RODE
	SfxPlayer.play("train_go")
	quake(4.0, 0.4)

# 열차에서 한 번 쓰러진 사람에게는 첫 들보가 화면에 들어올 때 뛰어넘으라고 말한다. 화면에 들어온 들보는 1초면 닿으므로, 글자가 다 찍히는 만큼
# 먼저 말을 꺼낸다. 첫 들보를 넘고 나면 열차 이야기를 한다.
func _tell_beam(p: Player) -> void:
	if GameState.hall_falls > 0 and view_x().y + train.v * 0.55 > BEAMS[0] and p.global_position.x < BEAMS[0]:
		_say("rail_beam", null, {"first": true, "wait": 0.6, "over": func() -> bool: return agent().global_position.x > BEAMS[0] + 40.0})
	elif p.global_position.x > BEAMS[0] + 160.0:
		_say("rail_ride", null, {"once": true, "wait": 3.0})

# ─── 2. 도로 붙잡힌 열차 ───

func _grab() -> void:
	part = HELD
	_waves = 0
	_wave_t = 0.0
	grab_pole.lamp = 1.0
	grab_pole.cable.rush = 1.0
	_runner = INF
	train.grab(GRAB_STOP)
	SfxPlayer.play("line_retake")
	quake(5.0, 0.5)
	_stuck = 0.0
	_say("rail_grab", null, {"once": true, "first": true, "wait": 2.5})

# 열차가 서면 천장의 정비 구멍에서 경비가 둘씩 줄을 타고 내려온다. 뒤의 무리에는 방패가 섞여 접속함으로 가는 총알을 막는다.
func _send_waves(delta: float) -> void:
	if absf(train.v) > 40.0:
		return
	_wave_t += delta
	if _waves == 0:
		_waves = 1
		_fall_in("patrol", HATCH[2])
		_fall_in("patrol", HATCH[1], false)
	elif _waves == 1 and (_wave_t > 5.5 or (_wave_t > 1.2 and _aboard_foes() == 0)):
		_waves = 2
		_fall_in("shield", HATCH[2])
		_fall_in("patrol", HATCH[0], false)
	elif _waves == 2 and _wave_t > 14.0 and _aboard_foes() == 0:
		_waves = 1
		_wave_t = 4.0

# 천장의 정비 구멍에서 줄을 타고 열차의 지붕으로 내려온다. 발이 화면의 윗변보다 위에서 시작하므로 나타나는 순간이 보이지 않는다.
func _fall_in(kind: String, x: float, gem: bool = true) -> void:
	var e: Enemy = put(kind, Vector2(x, CEILING - 36.0), {"gem": gem})
	e._settled = true                            # 바닥에 붙이지 않는다. 내려오는 모습을 보인다
	e.home = Vector2(x, train.roof())
	e.origin_x = x
	e.dir = e.dir_to(agent())
	CutWire.of(host, e)
	Fx.smoke_pop(host, Vector2(x, CEILING + 6.0), 0.8, Color(0.36, 0.35, 0.36))
	SfxPlayer.play_at("hatch_open", Vector2(x, 100.0), -4.0, 1.2)

func _aboard_foes() -> int:
	var n: int = 0
	for e in foes():
		if e.global_position.x > train.tail() - 40.0 and e.global_position.x < train.front() + 40.0 and e.global_position.y < train.roof() + 10.0 and e.global_position.y > HIGH + 20.0:
			n += 1
	return n

func _on_grab_cut() -> void:
	on_cut(grab_pole.box, grab_pole.cable)
	_runner = GRAB.x
	grab_pole.lamp = 0.0
	await reach(grab_pole.box.home)
	if not host.is_inside_tree() or falling:
		return
	grab_pole.lamp = 2.0
	part = FREE
	train.win_back()
	quake(4.0, 0.4)
	SfxPlayer.play("train_go")

# ─── 3. 셔터 ───

func _smash() -> void:
	part = SMASHED
	shutter.burst(train.v)
	hush_music(-14.0, 2.6)

func on_arrived() -> void:
	part = IN
	_reach(3)

# ─── 4. 하역장 ───
# 묻는 창을 띄우지 않는다. 지나가거나 쏘면 그것으로 정해진다. 지나간 다음에도 돌아서서 쏠 수 있다.

# 두 길의 결과를 한 줄에 나란히 말한다. 하나씩 말하면 달려가는 사람은 앞의 것만 듣고 그쪽을 시킨 것으로 안다.
func _offer(p: Player) -> void:
	if view_x().y > RELAY.x + CutBox.SIZE.x:     # 접속함이 화면에 들어온 다음이다. 지나치거나 끊으면 말을 걷는다
		_say("rail_relay", relay.box, {"again": true, "over": func() -> bool: return part != IN})
	if p.global_position.x > PASSED:
		_keep()

func _keep() -> void:
	part = KEPT
	GameState.hold(BOTH, 1)                      # 신뢰 눈금이 이 자리에서 움직인다
	_surge = RELAY.x
	relay.out.rush = 1.0
	SfxPlayer.play("station_wake")
	hush_music(-9.0, 2.4)

# 처음 맞힌 순간에만 말한다. 이미 끊기로 한 사람을 말리지는 않는다. 다음 발까지 1초가 되지 않으므로 줄을 서지 않고 바로 말한다.
func _on_relay_hit() -> void:
	if _asked.has("rail_mine"):
		return
	_asked["rail_mine"] = true
	var words: Array = LINES["rail_mine"]
	host.subtitles._show_veil_subtitle(VeilDialogue.banded(str(words[0]), str(words[1])), float(words[2]), false, true)

func _on_relay_cut() -> void:
	on_cut(relay.box, relay.out)
	relay.into.snap(signf(RELAY.x - agent().global_position.x))
	part = LEFT
	GameState.hold(BOTH, 2)
	_after = 0.0
	_surge = INF
	gun.sleep()
	gloom.all(CutGloom.OFF, 1.6)
	SfxPlayer.play("station_rest")           # 고르는 두 소리는 길이와 크기가 같고 곡도 똑같이 물러난다. 어느 쪽도 정답처럼 들리지 않게 한다
	hush_music(-9.0, 2.4)

func _go_in(p: Player, delta: float) -> void:
	if part == KEPT:
		_spread(delta)
		var left: int = _standing()
		if not gate.opening and gun.ours and (left == 0 and _after > 1.8 or _after > 5.0):
			_open_gate()                         # 요원이 문을 열어 달라고 한 적은 없다
		if gate.open_k >= 1.0 and not _more and p.global_position.x > GATE - 160.0:
			_more = true                         # 안쪽에서 뒤늦게 달려오는 무리. VEIL 의 포탑과 함께 맞는다
			for x: float in [2130.0, 2160.0, 2185.0]:
				_guards.append(put("patrol", Vector2(DOOR + x, 419.0), {"gem": x == 2160.0}))
		_still = _still + delta if _more and _standing() == 0 else 0.0
		if _still > 0.3 and not speaking():
			_haunt()
	else:
		if _after > 0.9:                         # 등이 다 꺼진 다음이다
			_say("rail_last", null, {"again": true, "wait": 3.0})
		if _after > 3.0 and not gate.opening:
			_open_gate()

func _standing() -> int:
	return _guards.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).dead).size()

# ─── 옛 VEIL 의 한마디 ───
# 맡긴 사람에게만 한다. 문 너머의 싸움이 끝나 조용해지면, 천장의 끊긴 케이블을 따라 보랏빛이 요원의 머리 위로 다가와 말하고 물러난다.
# 싸움이 끝나기 전에 출구에 닿은 사람은 문으로 들어가는 동안 듣는다.

func _haunt() -> void:
	if _ghost > 0.0 or _asked.has("rail_ghost"):
		return
	_ghost = HOVER
	_ghost_x = view_x().y + 60.0
	SfxPlayer.play("old_breath")

func rival_at() -> Vector2:
	return Vector2(_ghost_x, CEILING) if _ghost > 0.0 else Vector2.INF

func _hover(delta: float) -> void:
	if _ghost <= 0.0:
		return
	_ghost = maxf(0.0, _ghost - delta)
	if _ghost < HOVER - 0.35 and not _voiced:    # 빛이 먼저 오고 말이 뒤따른다. 앞의 말이 끝나지 않았으면 빛도 머물러 기다린다
		_say("rail_ghost", null, {"again": true, "first": true, "who": "rival", "wait": 4.0, "then": func() -> void:
			_voiced = true
			_other = HOVER - 0.5})
		_ghost = HOVER - 0.35
		_mute += delta
		_voiced = _voiced or _mute > 4.5         # 끝내 차례가 오지 않으면 말없이 물러난다. 요원을 문 앞에 붙잡아 두지 않는다
	var edge: float = view_x().y
	var to: float = minf(agent().global_position.x + 30.0, edge - FACE_X) if _ghost > 0.6 else edge + 500.0
	_ghost_x = lerpf(_ghost_x, to, 1.0 - exp(-(5.0 if _ghost > 0.6 else 2.4) * delta))
	FxLight.hold(Vector2(_ghost_x, CEILING + 46.0), CutCable.VIOLET, 1.5 * _ghost_k(), 420.0, 60.0)

# 빛의 세기. 서서히 밝아졌다가 서서히 스러진다.
func _ghost_k() -> float:
	return smoothstep(0.0, 0.5, HOVER - _ghost) * smoothstep(0.0, 0.7, _ghost)

func run_out(delta: float) -> void:
	if part == KEPT:
		_haunt()
	_hover(delta)
	_runner_art.queue_redraw()
	_shine(delta)

# 요원이 출구에 닿았다. 접속함을 두고 왔으면 포탑과 열차는 이제부터 VEIL 의 것이다.
func finish() -> bool:
	GameState.hold(BOTH, 2 if part == LEFT else 1)
	GameState.trust_score = maxi(0, GameState.trust_score + (-2 if part == LEFT else 2))      # VEIL 의 말투. 추천을 한 번 따른 것과 같은 크기이다
	return false

func last_words() -> bool:
	while _ghost > HEARD:
		await host.get_tree().physics_frame
		if not host.is_inside_tree():
			return false
	return true

func _open_gate() -> void:
	gate.lift()
	if part == LEFT:
		_fizzle()
	for e in _guards:
		if not is_instance_valid(e) or e.dead:
			continue
		if part == LEFT:
			_look_up(e)
		else:
			e.post = false
			e.deaf = false
			e.senses.rouse()

# 회선을 끊은 사람에게는 도와줄 포탑이 없다. 그 대신 문이 열릴 때 멈춘 포탑에서 불꽃이 튀고, 경비들은 그것을 올려다보느라 요원을 보지 못한다.
# 먼저 치거나 뛰어넘어 나갈 틈이다. 방패병도 그동안은 방패를 내리고 있어서 앞에서 쏘아도 맞는다. 틈이 지나면 제 눈으로 요원을 찾는다.
func _look_up(e: Enemy) -> void:
	e.face = 1 if GUN_IN.x > e.global_position.x else -1
	e.dir = e.face
	e.senses.dazed = DAZE
	if e.behavior is ShieldBehavior:
		(e.behavior as ShieldBehavior).lower(DAZE)
	NoticeMark.show_on(e, true)
	if await rest(DAZE) and is_instance_valid(e):
		e.post = false
		e.deaf = false

# 끊긴 회선의 빛이 포탑에서 흩어진다.
func _fizzle() -> void:
	SfxPlayer.play_at("light_clunk", GUN_IN)
	for wait: float in [0.0, 0.5, 0.75]:
		if wait > 0.0 and not await rest(wait):
			return
		Fx.spark_shower(host, GUN_IN + Vector2(0.0, 12.0), 0.9, CutCable.CYAN)
		FxLight.flash(GUN_IN, CutCable.CYAN, 1.8, 300.0, 0.3)

# 하늘빛이 천장을 따라 시설로 번진다. 지나간 자리의 등이 켜지고, 닿은 포탑이 깨어난다.
func _spread(delta: float) -> void:
	if is_inf(_surge) or _surge > FAR:
		return
	var was: float = _surge
	_surge += SURGE_V * delta
	gloom.light_to(_surge)
	for x in LAMPS:
		if was < x and _surge >= x:
			SfxPlayer.play_at("lamp_lit", Vector2(x, 60.0), 0.0, [1.0, 1.0, 1.335, 1.498, 2.0][LAMPS.find(x)])      # 솔, 도, 레, 높은 솔
	if was < GUN_IN.x and _surge >= GUN_IN.x:
		gun.wake()

# 켜진 등이 사람을 비춘다.
func _shine(_delta: float) -> void:
	if part >= SMASHED:
		gloom.shine(agent().global_position.x)

# ─── 경비가 지붕으로 뛰어내린다 ───

func _let_drop(p: Player) -> void:
	for d: Array in _drops.duplicate():
		if not is_instance_valid(d[0]) or (d[0] as Enemy).dead:      # 이미 치워진 것은 Enemy 로 받는 것만으로도 오류가 난다
			_drops.erase(d)
			continue
		var e: Enemy = d[0]
		if e.global_position.x - p.global_position.x < train.v * 0.45 + float(d[1]):
			_drops.erase(d)
			e.post = false
			e.senses.rouse()
			e.collision_mask = 0
			e.velocity.y = 40.0
			_catch(e)

# 다리를 뚫고 내려선 다음 다시 바닥을 딛게 한다.
func _catch(e: Enemy) -> void:
	if await rest(0.24) and is_instance_valid(e):
		e.collision_mask = 1

# ─── 달아나는 보랏빛 ───
# 끊긴 케이블에서 물러난 빛은 시설 쪽으로 달아난다. 달리는 동안 화면의 앞쪽 천장에 늘 보여서, 요원이 무엇을 쫓는지 알 수 있다.

func _run_away(delta: float) -> void:
	_hover(delta)
	if part >= SMASHED:
		_runner_art.queue_redraw()
		return
	if is_inf(_runner):
		return
	var v: Vector2 = view_x()
	var ahead: float = (v.x + v.y) * 0.5 + CHASE
	if part <= CALLED:
		_runner = minf(_runner + 1500.0 * delta, CALL.x + 900.0)
	else:
		_runner = maxf(_runner, minf(_runner + 900.0 * delta, ahead))
	_runner_art.queue_redraw()

func _draw_runner(ci: Node2D) -> void:
	if part < SMASHED:
		if not is_inf(_runner):
			_comet(ci, _runner, CEILING, CutCable.VIOLET, 0.8 + 0.2 * sin(clock() * 23.0))
		return
	gloom.glow(ci)
	if part == KEPT and _surge < FAR:
		_comet(ci, _surge, CEILING + 12.0, CutCable.CYAN, 1.0)
	if _ghost > 0.0:                             # 끊긴 케이블에 스며 있는 빛. 숨 쉬듯 천천히 밝아졌다 어두워진다
		var k: float = _ghost_k() * (0.88 + 0.12 * sin(clock() * 3.1))
		var c: Color = CutCable.VIOLET
		for s: float in [-1.0, 1.0]:
			var a := Vector2(_ghost_x, CEILING)
			for i in 6:
				var u: float = 1.0 - float(i) / 6.0
				var b := Vector2(_ghost_x + s * 27.0 * float(i + 1), CEILING)
				Fx.thread(ci, a, b, 4.0 + 9.0 * u, Color(c.r, c.g, c.b, 0.9 * u * u * k), 1.8)
				a = b
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(_ghost_x, CEILING), Vector2(150.0, 84.0), Color(c.r, c.g, c.b, 0.55 * k))
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(_ghost_x, CEILING), Vector2(46.0, 40.0), Color(c.r, c.g, c.b, 0.95 * k))

func _comet(ci: Node2D, x: float, y: float, c: Color, k: float) -> void:
	var a := Vector2(x - 150.0, y)
	for i in range(1, 7):
		var u: float = float(i) / 6.0
		var b := Vector2(x - 150.0 * (1.0 - u), y)
		Fx.thread(ci, a, b, 6.0 + 9.0 * u, Color(c.r, c.g, c.b, (0.1 + 0.85 * u) * k), 1.8)
		a = b
	Fx.shape(ci, FxRecipes.K_GLOW, a, Vector2(64.0, 64.0) * k, Color(c.r, c.g, c.b, 0.9))
