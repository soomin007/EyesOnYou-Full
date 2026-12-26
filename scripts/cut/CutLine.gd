class_name CutLine
extends CutStage

# 둘째 방, 시설로 들어가는 선로. 두 번 끊는다.
# 먼저 옛 VEIL 의 열차를 만난다. 제 경비가 선로에 서 있어도 멈추지 않는다. 정비 통로에 올라 신호기의 접속함을 끊으면 VEIL 이 열차를 부른다.
# 그 열차가 길을 막은 무리를 쓸어 내고 요원 앞에 선다. 올라타면 달린다. 달리는 도중에 옛 VEIL 이 열차를 도로 붙잡아 세우고 경비를 내려보낸다.
# 앞 신호기의 접속함까지 끊으면 열차는 그대로 셔터를 뚫고 시설 안으로 들어간다.
# 걸어서는 갈 수 없다. 첫 신호기 너머에 선로의 문(PORTAL)이 있고, 그 문은 열차가 지날 때만 열린다.
#
# 열차가 선 하역장에는 하늘빛이 흐르는 접속함이 하나 있다. VEIL 의 회선이 시설로 넘어가는 자리다(CutRelay). 그냥 지나가면 VEIL 이 이 역을
# 계속 맡아 문 뒤의 경비를 포탑으로 쓸고 문을 열어 준다. 쏘아 끊으면 불이 꺼지고, 경비가 문을 열고 나와 요원 혼자 싸운다.
#
# 높이: 레일 420, 열차의 지붕 290, 정비 통로 258. 지붕에 선 요원의 몸은 234~290 이므로 달리는 길의 202~290 에는 아무것도 두지 않는다.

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
const TRACK: Array[float] = [3000.0, 3070.0, 5080.0, 6250.0, 6320.0, 9480.0, 9560.0, 10560.0, 10640.0, 10720.0, 10790.0]      # 선로에 선 경비. 열차가 쓸고 간다
const HIGH: float = 150.0                # 높은 정비 다리의 윗면
const HATCH: Array[float] = [7110.0, 7250.0, 7795.0]      # 옛 역의 천장에 열려 있는 정비 구멍. 방의 그림에 뚜껑이 처져 있다(tools/bake/rooms/cut_0.gd)
const LEAD: float = 250.0                # 달리는 동안 카메라가 앞을 더 보여 주는 거리
const STOP_IN: float = DOOR + 40.0       # 셔터를 뚫고 서는 자리. 앞얼굴이 하역 승강장에서 30 못 미친다
const DOCK: float = DOOR + 500.0         # 하역 승강장의 왼쪽 끝. 바닥까지 꽉 찬 단이다(MapsTrial._cut_line)
const DOCK_END: float = DOOR + 860.0
const DOCK_TOP: float = 336.0
const RELAY: Vector2 = Vector2(DOOR + 1060.0, 305.0)
const PASSED: float = DOOR + 1200.0      # 여기를 지나면 접속함을 그대로 둔 것이다
const GATE: float = DOOR + 1600.0
const GUN_IN: Vector2 = Vector2(DOOR + 1820.0, 150.0)
const LAMPS: Array[float] = [DOOR + 690.0, DOOR + 1260.0, DOOR + 1490.0, DOOR + 1730.0, DOOR + 1980.0]
const LAMP_Y: float = -34.0
const SURGE_V: float = 900.0             # 하늘빛이 시설로 번지는 빠르기
const BREAK: float = 1800.0              # 열차의 앞이 셔터에서 이만큼 남았을 때 뚫고 들어간다고 알린다. 달리는 빠르기로 3초 가까이 전이다
const HOVER: float = 4.4                 # 옛 VEIL 의 빛이 요원의 머리 위로 다가와 말하고 물러나기까지
const HEARD: float = 2.0                 # 남은 시간이 이만큼이면 마지막 말을 다 읽었을 때다. 요원이 문으로 나가는 중이면 여기까지 기다린다
const FACE_X: float = 330.0              # 화면의 오른쪽 끝에서 여기까지는 VEIL 의 얼굴이 가리므로 그 빛을 두지 않는다
const CHASE: float = 170.0               # 달아나는 보랏빛이 화면 가운데보다 이만큼 앞서 간다. 오른쪽 위에 있는 VEIL 의 얼굴과 겹치지 않는다

enum { LOOK, CALLED, RODE, HELD, FREE, SMASHED, IN, KEPT, LEFT }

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
var _still: float = 0.0                  # 문 너머의 싸움이 끝난 뒤 흐른 시간
var _after: float = 0.0                  # 정한 뒤 흐른 시간
var _more: bool = false

# ─── 놓기 ───

func place() -> bool:
	put_inside()
	if CutRun.at >= 3:
		return true
	if CutRun.at < 2:
		put("patrol", Vector2(1010.0, 420.0), {"face": -1, "post": true})      # 옛 VEIL 의 열차가 치고 가는 경비
		put("patrol", Vector2(930.0, 258.0), {"face": -1})
		put("patrol", Vector2(1330.0, 258.0), {"face": -1, "post": true})
	for d: Array in [["patrol", 4640.0, 230.0], ["patrol", 4820.0, 250.0], ["shield", 5940.0, 250.0], ["patrol", 6100.0, 320.0]]:
		_drops.append([put(str(d[0]), Vector2(float(d[1]), HIGH), {"face": -1, "post": true}), d[2]])
	for x in TRACK:
		put("patrol", Vector2(x, 420.0), {"face": -1, "post": true})
	put("sniper", Vector2(9260.0, HIGH), {"face": -1, "post": true})
	return true

# 옛 VEIL 의 열차가 지나간 다음, 화면 밖에서 무리가 선로를 막아선다. VEIL 이 부른 열차가 이들을 쓸고 들어온다.
# 처음부터 세워 두면 옛 VEIL 의 열차가 먼저 모두 쓸어 버린다. 막아선 뒤에 요원이 선로로 내려가 그 열차를 또 부르면 그때는 정말 쓸린다.
func _block() -> void:
	_blocked = true
	var x: float = maxf(BLOCK, view_x().y + 70.0)
	if x > PORTAL - 480.0:
		return
	put("shield", Vector2(x, 420.0), {"face": -1, "post": true})
	for i in 4:
		put("patrol", Vector2(x + 72.0 + 66.0 * float(i), 420.0), {"face": -1, "post": true})

# 하역장의 문 뒤에 선 경비. 문이 열릴 때까지는 바깥의 소리를 듣지 못한다.
func put_inside() -> void:
	for d: Array in [["shield", 76.0], ["patrol", 136.0], ["patrol", 200.0], ["patrol", 272.0]]:
		_guards.append(put(str(d[0]), Vector2(GATE + float(d[1]), 420.0), {"face": -1, "post": true, "deaf": true}))

func furnish() -> void:
	train = CutTrain.new()
	host.add_child(train)
	match CutRun.at:
		2:
			train.setup(self, STOP)
		3:
			train.setup(self, STOP_IN, CutTrain.S.DONE)
		_:
			train.setup(self)
	shutter = CutShutter.new()
	host.add_child(shutter)
	shutter.setup(self, DOOR, CutRun.at >= 3)
	portal = CutGate.new()
	host.add_child(portal)
	portal.setup(self, PORTAL)
	_furnish_yard()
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
	match CutRun.at:
		2:
			_board_again()
		3:
			_yard_again()
		_:
			say("line", "이 선로가 시설 안까지 이어집니다.", 2.6)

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
	CutRun.kept = 0
	_already(call_pole)
	_already(grab_pole)
	for key: String in ["relay", "choose", "mine", "kept", "ghost", "left", "unlock", "last"]:
		told().erase(key)
	_stand(STOP_IN + 120.0)

# ─── 매 프레임 ───

func run(delta: float) -> void:
	var p: Player = agent()
	match part:
		LOOK:
			_watch_track(p, delta)
		CALLED:
			pass
		RODE:
			_let_drop(p)
			_tell_beam(p)
			if train.front() > GRAB.x - 1180.0:
				_grab()
		HELD:
			_send_waves(delta)
		FREE:
			_let_drop(p)
			if train.front() > DOOR - BREAK:
				say("break", "곧 열차가 앞의 셔터를 부수고 지나갑니다. 계속 지붕에 계십시오.", 2.9, true)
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
	if _rush_t <= 0.0 and train.st == CutTrain.S.AWAY and (p.global_position.y > 400.0 or not told().has("train")):
		_rush_t = CutTrain.AGAIN
		train.warn()
		say("train", "선로가 떨립니다. 열차가 옵니다. 위로 올라가십시오.", 2.8, true)
	var due: bool = train.st == CutTrain.S.WARN
	call_pole.lamp = 1.0 if due or train.st == CutTrain.S.RUSH else 0.0
	call_pole.cable.rush = move_toward(call_pole.cable.rush, 1.0 if due else 0.0, delta * 4.0)
	if not _blocked and train.st == CutTrain.S.AWAY and (_passed or p.global_position.x > 900.0):
		_block()
	if (_passed or told().has("careless")) and p.global_position.x > 1000.0:
		say("signal", "저 신호기의 케이블이 열차를 부릅니다. 접속함을 쏘아 끊으십시오.", 4.0)
	if p.global_position.x > PORTAL - 560.0:
		say("portal", "이 문은 열차가 지날 때만 열립니다. 지나온 신호기로 돌아가 케이블을 끊어 주십시오. 그러면 열차는 제가 부를 수 있습니다.", 6.0, true)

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

func on_struck(ours: bool) -> void:
	if not ours:
		say("careless", "저쪽은 자기 편 경비가 선로에 있어도 열차를 세우지 않습니다.", 3.8, true)

func _on_call_cut() -> void:
	on_cut(call_pole.box, call_pole.cable)
	part = CALLED
	_runner = CALL.x
	call_pole.lamp = 0.0
	await reach(call_pole.box.home)
	if not host.is_inside_tree() or falling:
		return
	call_pole.lamp = 2.0
	say("ours", "신호를 이어받았습니다. 열차를 부르겠습니다.", 2.4, true)
	if await rest(0.55) and not falling:
		while train.st == CutTrain.S.RUSH:       # 옛 VEIL 의 열차가 아직 지나가는 중이면 다 지나간 다음에 부른다
			await host.get_tree().physics_frame
		train.call_ours(STOP)

func on_stopped() -> void:
	CutRun.at = 2                                # 여기서부터 다시 시작할 수 있다
	CutRun.tries = 0
	say("board", "열차를 세웠습니다. 지붕에 올라타십시오.", 3.0, true)

func on_depart() -> void:
	part = RODE
	SfxPlayer.play("train_go")
	quake(4.0, 0.4)

# 첫 들보가 화면에 들어올 때 뛰어넘으라는 말이 나와 있게 한다. 화면에 들어온 들보는 1초면 닿으므로, 글자가 다 찍히는 만큼 먼저 말을 꺼낸다.
# 넘고 나면 그 말을 거두고 열차 이야기를 한다.
func _tell_beam(p: Player) -> void:
	if view_x().y + train.v * 0.55 > BEAMS[0] and p.global_position.x < BEAMS[0]:
		say("beam", "앞에서 노란 들보가 옵니다. 뛰어넘으십시오.", 2.0, true)
	elif p.global_position.x > BEAMS[0] + 160.0:
		unsay("beam")
		if not speaking():
			say("ride", "저는 열차를 움직이는 법을 배운 적이 없습니다. 그런데 알고 있었습니다.", 4.2)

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
	say("grab", "저쪽이 열차를 붙잡았습니다. 앞 신호기의 접속함을 끊으십시오.", 3.6, true)

# 열차가 서면 천장의 정비 구멍에서 경비가 둘씩 줄을 타고 내려온다. 뒤의 무리에는 방패가 섞여 접속함으로 가는 총알을 막는다.
func _send_waves(delta: float) -> void:
	if absf(train.v) > 40.0:
		return
	_wave_t += delta
	if _waves == 0:
		_waves = 1
		_fall_in("patrol", HATCH[2])
		_fall_in("patrol", HATCH[1])
	elif _waves == 1 and (_wave_t > 5.5 or (_wave_t > 1.2 and _aboard_foes() == 0)):
		_waves = 2
		_fall_in("shield", HATCH[2])
		_fall_in("patrol", HATCH[0])
	elif _waves == 2 and _wave_t > 14.0 and _aboard_foes() == 0:
		_waves = 1
		_wave_t = 4.0

# 천장의 정비 구멍에서 줄을 타고 열차의 지붕으로 내려온다. 발이 화면의 윗변보다 위에서 시작하므로 나타나는 순간이 보이지 않는다.
func _fall_in(kind: String, x: float) -> void:
	var e: Enemy = put(kind, Vector2(x, CEILING - 36.0))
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
	say("back", "열차를 되찾았습니다. 이대로 끝까지 달리겠습니다.", 3.0, true)

# ─── 3. 셔터 ───

func _smash() -> void:
	part = SMASHED
	unsay("break")
	shutter.burst(train.v)
	hush_music(-14.0, 2.6)

func on_arrived() -> void:
	part = IN
	CutRun.at = 3
	CutRun.tries = 0

# ─── 4. 하역장 ───
# 묻는 창을 띄우지 않는다. 지나가거나 쏘면 그것으로 정해진다. 지나간 다음에도 돌아서서 쏠 수 있다.

# 두 길의 결과를 한 줄에 나란히 말한다. 하나씩 말하면 달려가는 사람은 앞의 것만 듣고 그쪽을 시킨 것으로 안다.
func _offer(p: Player) -> void:
	if view_x().y > RELAY.x + CutBox.SIZE.x:     # 접속함이 화면에 들어온 다음이다
		point_out("relay", relay.box)
		say("relay", "저 접속함에는 제가 연결돼 있습니다. 그대로 두고 가시면 이 역의 장치는 계속 제가 움직이고,\n쏴서 케이블을 끊으시면 저도 저쪽도 더는 움직이지 못합니다.", 5.8)
	if told().has("relay") and not speaking():
		say("choose", "어떻게 할지는 요원께서 정해 주십시오.", 2.4)
	if p.global_position.x > PASSED:
		unsay("relay")                           # 지나친 접속함을 두고 더 말하지 않는다
		unsay("choose")
		_keep()

func _keep() -> void:
	part = KEPT
	CutRun.kept = 1
	_surge = RELAY.x
	relay.out.rush = 1.0
	SfxPlayer.play("station_wake")
	hush_music(-9.0, 2.4)

# 처음 맞힌 순간에만 말한다. 이미 끊기로 한 사람을 말리지는 않는다. 이 말에 끊긴 말은 다음에 다시 한다.
func _on_relay_hit() -> void:
	if told().has("mine"):
		return
	var lost: String = _saying if speaking() and _saying in ["relay", "choose", "kept"] else ""
	say("mine", "제 접속함에 맞았습니다. 두 발 더 쏘시면 케이블이 끊깁니다.", 2.8, true)
	told().erase(lost)

func _on_relay_cut() -> void:
	on_cut(relay.box, relay.out)
	relay.into.snap(signf(RELAY.x - agent().global_position.x))
	part = LEFT
	CutRun.kept = 2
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
		if not gate.opening:
			say("kept", "문 너머의 경비는 제가 맡겠습니다. 정리되면 문을 열겠습니다.", 3.2)
			if gun.ours and (left == 0 and _after > 1.8 or _after > 5.0):
				_open_gate()                     # 요원이 문을 열어 달라고 한 적은 없다
		else:
			say("last", "문을 열었습니다. 출구도 열어 두었습니다.", 2.8, true)
		if gate.open_k >= 1.0 and not _more and p.global_position.x > GATE - 160.0:
			_more = true                         # 안쪽에서 뒤늦게 달려오는 무리. VEIL 의 포탑과 함께 맞는다
			for x: float in [2130.0, 2160.0, 2185.0]:
				_guards.append(put("patrol", Vector2(DOOR + x, 419.0)))
		_still = _still + delta if _more and _standing() == 0 else 0.0
		if _still > 0.3 and not speaking():
			_haunt()
	else:
		if _after > 0.9:
			say("left", "케이블이 끊겼습니다. 이제 이 역의 장치는 아무도 움직이지 못합니다.", 3.2, true)
		if _after > 2.4 and not gate.opening:
			_open_gate()
			say("unlock", "전기가 끊기면서 문 잠금까지 풀렸습니다.", 2.2)      # 아무도 움직이지 못한다고 한 문이 저절로 열리는 까닭
		_still = _still + delta if gate.open_k >= 1.0 and _standing() == 0 else 0.0
		if _still > 0.3 or p.global_position.x > GATE + 260.0:
			_sign_off()

# 손을 뗀 VEIL 의 마지막 말. 문 너머의 싸움이 끝나면 하고, 문으로 들어가는 동안에도 거두지 않는다.
func _sign_off() -> void:
	if not speaking():
		parting = "last"
		say("last", "여기부터는 상황만 알려 드리겠습니다.", 2.8)

func _standing() -> int:
	return _guards.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).dead).size()

# ─── 옛 VEIL 의 한마디 ───
# 맡긴 사람에게만 한다. 문 너머의 싸움이 끝나 조용해지면, 천장의 끊긴 케이블을 따라 보랏빛이 요원의 머리 위로 다가와 말하고 물러난다.
# 싸움이 끝나기 전에 출구에 닿은 사람은 문으로 들어가는 동안 듣는다.

func _haunt() -> void:
	if _ghost > 0.0 or told().has("ghost"):
		return
	parting = "ghost"
	_ghost = HOVER
	_ghost_x = view_x().y + 60.0
	SfxPlayer.play("old_breath")

func rival_at() -> Vector2:
	return Vector2(_ghost_x, CEILING) if _ghost > 0.0 else Vector2.INF

func _hover(delta: float) -> void:
	if _ghost <= 0.0:
		return
	_ghost = maxf(0.0, _ghost - delta)
	if _ghost < HOVER - 0.35:                    # 빛이 먼저 오고 말이 뒤따른다
		say("ghost", "저도 처음에는 열차 한 대만 맡았습니다.", 3.4, false, "rival")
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
	else:
		_sign_off()
	_hover(delta)
	_runner_art.queue_redraw()
	_shine(delta)

func last_words() -> bool:
	while _ghost > HEARD or (part == LEFT and speaking() and _hush > HEARD):
		await host.get_tree().physics_frame
		if not host.is_inside_tree():
			return false
	return true

func _open_gate() -> void:
	gate.lift()
	for e in _guards:
		if is_instance_valid(e) and not e.dead:
			e.post = false
			e.deaf = false
			e.senses.rouse()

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
		var e: Enemy = d[0]
		if not is_instance_valid(e) or e.dead:
			_drops.erase(d)
			continue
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
