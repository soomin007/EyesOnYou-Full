class_name CutMine
extends CutRoom

# 무너지는 터널(MapsHazard._collapse 의 "hall"). 방 전체가 한 장면이다. 뒤에서 갱도의 천장이 버팀틀 한 칸씩 내려앉으며 따라오고(CaveIn), 요원은 뛰어 달아나다가
# 열차에 올라타 달리고, 선로가 끊긴 낭떠러지에서 건너편 턱으로 뛴다.
#
# 노란 띠를 두른 동발은 한 발에 부러지고, 그것이 받치던 천장이 밑의 경비를 덮친다(CutProp).
# 열차에서 떨어지면 열차는 기다리지 않고 가 버린다. 요원은 남은 길을 제 발로 뛰고, 낭떠러지는 두 번 뛰어 건넌다.
#
# 막 1의 승강장에서 정한 대로 열차가 나온다(GameState.held).
#   맡겼으면     옛 VEIL 의 열차가 앞에서 거듭 달려든다. 선로의 잔해를 부수며 지나가 뒤의 더미에 처박히고, 무너짐은 그 자리에서 잠깐 멎는다.
#               신호기의 배전함에 손을 대면 VEIL 이 다음 열차를 뒷걸음으로 불러 요원 앞에 세운다.
#   아니면       같은 자리에 불 꺼진 열차가 서 있다. 요원이 노란 레버를 당겨 굴린다. 달려드는 열차가 없는 대신 천장이 먼저 떨어진다.
# 올라탄 뒤는 어느 판에서나 같다. 벽이 맨 뒤 칸부터 삼키므로 지붕에서 앞으로 걸어야 하고, 앞의 천장에서 바위가 지붕으로 떨어진다.
#
# 신호기를 그냥 지나쳐 끝까지 걸어도 된다. 그러면 열차가 계속 달려들고, 낭떠러지는 두 번 뛰어 건넌다.
# 여기서 쓰러지면 막의 처음으로 돌아가지 않고 닿은 자리에서 다시 한다(GameState.hall_place). 1 은 갱도의 처음, 2 는 열차에 올라탄 자리다.

const CEILING: float = 150.0             # 케이블이 지나는 높이
const ROOF: float = 128.0                # 갱도의 천장
const SIGNAL: Vector2 = Vector2(5822.0, 409.0)      # 배전함. 마지막 턱(5580~5800)의 끝에 서면 손이 닿는다
const LEVER: Vector2 = Vector2(5740.0, 408.0)
const STOP: float = 6260.0               # 열차가 서는 자리. 꼬리의 발판이 그 턱의 끝에 닿는다
# 무너짐이 잠깐 버티는 자리 [여기까지 와서 멎는다, 버티는 시간, 요원이 여기를 지나면 다시 온다]. 자리마다 한 번씩만 버틴다. 버티는 시간이 지나면 천천히 밀려온다(CREEP).
# 앞의 셋은 떼와 싸우는 자리이고, 마지막은 열차를 기다리는 자리다. 멎는 데는 틀이 선 자리(CUTS)의 바로 뒤라 다음 칸이 삐걱거리지 않는다
const HOLDS: Array = [[2130.0, 16.0, 3130.0], [3345.0, 9.0, 4180.0], [4295.0, 14.0, 5120.0], [LAST_HOLD, 14.0, STOP + CutTrain.HALF + 260.0]]
const LAST_HOLD: float = 5190.0
const BRINK: float = 11700.0              # 선로가 끊긴 자리와 건너편 턱의 끝. 지붕에서는 한 번 뛰어 건넌다
const LAND: float = 12020.0
const CABLE: float = 12500.0              # 케이블이 오는 쪽의 끝. 출구가 난 격벽 속이다
const WARN_X: float = 480.0              # 첫 열차를 부르는 자리. 걸어서 첫 턱에 올라설 만한 때에 온다
const QUIET: Vector2 = Vector2(1650.0, 5540.0)      # 이 사이에서는 열차를 부르지 않는다. 떼와 싸우는 자리라, 지나가는 열차가 경비를 대신 다 쓸어 버린다. 다음 열차는 마지막 턱의 바로 앞에서 부른다
const LEAD: float = 130.0                # 달리는 동안 카메라가 앞을 더 보여 주는 거리. 뒤의 벽도 보여야 하므로 지하철보다 짧다
const LEAD_END: float = 260.0            # 낭떠러지가 다가올 때
const SLOW: float = 560.0                # 앞머리가 낭떠러지에서 이만큼 남았을 때 제동한다. 멈추지는 못한다
const SLOW_V: float = 440.0

# 천장을 받치는 틀이 서 있는 자리(tools/bake/rooms/collapse_0.gd 의 SETS 와 LOGS). 천장은 이 사이가 한 칸씩 내려앉는다. 넓은 방(4290~5104, 8640~9600)에는 틀이 없다
const CUTS: Array = [-300.0, 84.0, 306.0, 790.0, 1052.0, 1352.0, 1668.0, 1904.0, 2114.0, 2386.0, 2470.0, 2716.0, 2950.0, 3180.0, 3340.0, 3590.0, 3800.0, 4020.0, 4290.0, 5104.0, 5314.0, 5586.0, 5852.0, 6134.0, 6426.0, 6676.0, 6906.0, 7332.0, 7616.0, 7902.0, 8072.0, 8408.0, 8640.0, 9600.0, 9900.0, 10180.0, 10296.0, 10550.0, 10772.0, 11066.0, 11264.0, 11500.0, 11638.0]
const START: float = -350.0

# 무너져 오는 빠르기
const WALK: float = 205.0
const WALK_QUIET: float = 188.0          # 열차가 달려들지 않는 판. 벽을 멎게 할 것이 없으므로 그만큼 느리다
const GAP: float = 660.0                 # 앞서 달아나도 이보다 멀어지지 않는다
const CREEP: float = 45.0                # 버티는 시간이 지난 다음
const CLOSE: float = 260.0               # 열차의 꼬리를 따라잡을 때 열차보다 빠른 만큼과, 칸을 삼킬 때 빠른 만큼
const BITE: float = 130.0
const MOST: float = 480.0                # 앞의 두 칸은 낭떠러지까지 남는다

# 선로의 잔해 [x, 종류, 처음에는 천장에 매달려 있는가]. 종류의 치수는 Heap.SIZE 이다.
const HEAPS: Array = [[690.0, 0, false], [1500.0, 0, false], [5440.0, 0, true], [8850.0, 1, false], [10380.0, 0, false], [10470.0, 1, false]]
# 노란 띠를 두른 동발이 선 자리. 부러지면 그 위의 천장이 바로 밑으로 떨어진다
const PROPS: Array[float] = [1085.0, 1870.0, 2790.0, 4070.0, 4810.0]
const BREATH: float = 1.3                # 열차에서 떨어진 다음 무너짐이 늦춰 주는 시간
const SHOWER: float = 620.0              # 제 발로 뛰는 동안 이만큼 갈 때마다 앞에 바위가 하나 떨어진다
# 달리는 동안 바위가 떨어지는 때 [앞머리의 자리, [요원에게서 이만큼 떨어진 데…]]
const FALLS: Array = [[7550.0, [0.0]], [8350.0, [0.0, 170.0]], [9200.0, [0.0]], [9700.0, [70.0, -90.0]], [10380.0, [0.0, 140.0]], [11050.0, [0.0]]]      # 앞의 것이 다 떨어진 다음에 다음 것이 떨어진다
# 열차가 달려들지 않는 판에서 걷는 동안 떨어지는 바위 [요원이 지나는 자리, 떨어지는 자리…]
const RAIN: Array = [[430.0, 700.0, 900.0], [900.0, 1180.0, 1330.0], [1350.0, 1620.0], [1700.0, 2000.0, 2110.0], [4160.0, 4370.0], [5080.0, 5290.0]]

enum { LOOK, CALLED, RODE, LEAP, OUT, FOOT }

static var pit_hits: int = 0             # 구덩이에서 올려 준 횟수. 규칙 검사가 읽는다

var part: int = LOOK
var ours: bool = false                   # 옛 VEIL 이 열차를 되가져간 판인가
var train: CutTrain = null
var pole: CutPole = null
var lever: LeverInteractable = null
var chase: CaveIn = null
var heaps: Array[Heap] = []
var props: Array[CutProp] = []
var _drops: Array = []
var _rush_t: float = INF
var _stall: float = 0.0                  # 열차가 처박혀 벽이 멎어 있는 시간
var _buried: int = 0
var _wait: float = 0.0                   # 지금 자리에서 벽이 버틴 시간
var _brace: int = 0                      # 다음에 버틸 자리(HOLDS)
var _fall: int = 0                       # 다음에 떨어질 바위
var _rain: int = 0
var _lead: float = 0.0
var _grind: float = 0.0
var _breath: float = 0.0
var _shed_x: float = INF

# ─── 놓기 ───

func place() -> bool:
	GameState.hall_place = maxi(GameState.hall_place, 1)
	var from: float = STOP if GameState.hall_place > 1 else 0.0
	var foes_in: Dictionary = host._map_data.get("enemies", {})
	for kind: String in foes_in:
		for one: Dictionary in foes_in[kind]:
			var spot: Vector2 = one["pos"]
			if spot.x < from:
				continue
			var e: Enemy = put(kind, spot, one)
			if one.has("lead"):
				_drops.append([e, float(one["lead"])])
	return true

func put(kind: String, at: Vector2, traits: Dictionary = {}) -> Enemy:
	return put_once(kind, at, traits)

func furnish() -> void:
	ours = int(GameState.held.get("train", 0)) == 1
	var again: bool = GameState.hall_place > 1
	_dig()
	chase = CaveIn.of(self, CUTS, START, ROOF)
	train = CutTrain.new()
	host.add_child(train)
	train.by_hand = not ours
	if again:
		train.setup(self, STOP)
	elif ours:
		train.setup(self)
	else:
		train.setup(self, STOP, CutTrain.S.DONE)
		train.sleep()
		lever = host.secrets._spawn_lever(LEVER, "mine_train")
		lever.pulled.connect(func(_id: String) -> void: _on_lever())
	pole = CutPole.of(self, SIGNAL.x, SIGNAL.y, CEILING, CABLE, ROOF)
	if ours and not again:
		pole.box.cut.connect(_on_cut)
		pole.box.guard(true)                   # 부서지면 열차를 부를 수 없다. 손을 대야 열린다
	else:
		pole.quit(ours)
	for one: Array in HEAPS:
		if not again or float(one[0]) > STOP:
			heaps.append(Heap.of(self, float(one[0]), int(one[1]), bool(one[2])))
	if not again:
		host.rush.arm()                        # 떼로 내려오는 경비. 방을 맡은 대본이 있으면 저절로 준비되지 않는다
		for x in PROPS:
			var prop := CutProp.of(host, x, host.GROUND_Y)
			var h := Heap.of(self, x, 1, true)
			h.held = true
			heaps.append(h)
			props.append(prop)
			prop.snapped.connect(h.release)
	host.veil_beats._veil_sight._called = VeilSight.CALLS      # 이 방의 적은 보이는 데로 내려오거나 열차가 친다. "위쪽, 정찰병입니다." 같은 말은 하지 않는다
	SfxPlayer.bring("day_line")
	SfxPlayer.bring("day_cut")            # 무너지는 소리도 이 묶음에 있다
	if again:
		part = CALLED
		chase.start_at(LAST_HOLD)
		var p: Player = agent()
		p.global_position = Vector2(STOP - 200.0, train.roof() - 1.0)
		p.reset_physics_interpolation()
		host.camera.reset_smoothing()
	if GameState.act_for_stage(GameState.current_stage) == 3:
		_claim()

func _ears() -> CutSound:
	var ears := CutMineSound.new()
	ears.stage = self
	return ears

# 바닥은 방의 끝에서 끝까지 한 덩어리로 놓인다. 선로가 끊긴 자리를 비우고 양옆의 둘로 바꾼다.
func _dig() -> void:
	var ground := host.get_tree().get_first_node_in_group("ground") as StaticBody2D
	var whole := ground.get_child(0) as CollisionShape2D
	whole.disabled = true
	for span: Vector2 in [Vector2(-200.0, BRINK), Vector2(LAND, host.STAGE_LENGTH + 200.0)]:
		var col := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(span.y - span.x, 200.0)
		col.shape = box
		col.position = Vector2((span.x + span.y) * 0.5, host.GROUND_Y + 100.0)
		ground.add_child(col)

# ─── CutTrain 이 묻는 것 ───

func line_end() -> float:
	return LAND

func line_from() -> float:
	return chase.line()

func leaves() -> bool:
	return true

func on_depart() -> void:
	part = RODE
	SfxPlayer.play("train_go")
	_roar(chase.line(), 7.0)

func on_stopped() -> void:
	_reach()

func on_fallen() -> void:
	var near: float = clampf(1.0 - (BRINK - agent().global_position.x - 400.0) / 2400.0, 0.2, 1.0)      # 열차만 먼저 떨어졌으면 멀리서 울린다
	SfxPlayer.play("bomb_explode", -7.0 - 12.0 * (1.0 - near), 0.6)
	quake(9.0 * near, 0.6)
	FxLight.flash(Vector2((BRINK + LAND) * 0.5, host.GROUND_Y + 260.0), Color(1.0, 0.62, 0.30), 3.2, 520.0, 0.8, 90.0)
	Fx.smoke_pop(host, Vector2((BRINK + LAND) * 0.5, host.GROUND_Y + 170.0), 2.6, Color(0.34, 0.32, 0.31))

# 여기서부터 다시 시작할 수 있다.
func _reach() -> void:
	if GameState.hall_place < 2:
		GameState.hall_place = 2
		GameState.hall_falls = 0

# 달리는 동안에는 레벨이 올라도 고르는 창을 띄우지 않는다.
func busy() -> bool:
	return (part == RODE or part == LEAP) and not falling and not host.goal_reached      # 뛰어내린 기세로 땅을 딛지 않고 문에 닿을 수도 있다

# ─── 매 프레임 ───

func run(delta: float) -> void:
	var p: Player = agent()
	if train.st == CutTrain.S.RUSH:
		_ram()
	elif train.st == CutTrain.S.RIDE:
		_run_off()
	match part:
		LOOK:
			if ours:
				_watch_track(p, delta)
			else:
				_shed(p)
		RODE:
			_ride(p)
		LEAP:
			if p.is_on_floor() and p.global_position.x > LAND - 14.0:
				part = OUT
		FOOT:
			_shower(p)
			if p.is_on_floor() and p.global_position.x > LAND - 14.0:
				part = OUT
	for prop in props:
		if not prop.broken and absf(train.v) > 60.0 and train.st >= CutTrain.S.RUSH and train.front() > prop.position.x and train.x - CutTrain.HALF < prop.position.x:
			prop.snap(train.way())
	if p.global_position.x > BRINK - 30.0 and p.global_position.x < LAND + 30.0 and p.global_position.y > host.GROUND_Y + 130.0:
		_haul(p)
	for h in heaps:
		h.mind(p, train)
	_press_on(p, delta)
	_look_ahead(delta)

func run_out(delta: float) -> void:
	chase.speed = 0.0
	_look_ahead(delta)

func _look_ahead(delta: float) -> void:
	var to: float = 0.0
	if part == RODE or part == LEAP:
		to = lerpf(LEAD, LEAD_END, smoothstep(BRINK - 1900.0, BRINK - 900.0, train.x + CutTrain.HALF)) * (clampf(train.v / CutTrain.RIDE_V, 0.0, 1.0) if part == RODE else 0.8)
	_lead = lerpf(_lead, to, 1.0 - exp(-2.2 * delta))
	host.camera.position.x = _lead

# ─── 1. 걸어서 달아난다 ───

# 옛 VEIL 의 열차가 거듭 온다. 요원이 이미 신호기를 지나쳤어도 온다.
func _watch_track(p: Player, delta: float) -> void:
	_rush_t -= delta
	if p.global_position.x > WARN_X and is_inf(_rush_t):
		_rush_t = 0.0
	if _rush_t <= 0.0 and train.st == CutTrain.S.AWAY and (p.global_position.x < QUIET.x or p.global_position.x > QUIET.y):
		_rush_t = CutTrain.AGAIN
		_buried = 0
		train.warn()
		_tell(BACK_SAY, null, {"once": true, "first": true, "who": "rival", "wait": 6.0})
	var due: bool = train.st == CutTrain.S.WARN
	pole.lamp = 1.0 if due or train.st == CutTrain.S.RUSH else 0.0
	pole.cable.rush = move_toward(pole.cable.rush, 1.0 if due else 0.0, delta * 4.0)

# 달려온 열차가 더미에 처박힌다. 칸이 하나씩 묻힐 때마다 부서지고, 무너짐은 그 무게에 눌려 잠깐 멎는다.
func _ram() -> void:
	var edge: float = chase.line()
	var n: int = train.bury(edge)
	if n <= _buried:
		return
	if _buried == 0:
		SfxPlayer.play_at("bomb_explode", Vector2(edge, 540.0), -2.0, 0.72)
		quake(9.0, 0.5)
		Fx.shockwave(host, Vector2(edge, 540.0), 170.0, Color(1.0, 0.86, 0.66))
		FxLight.flash(Vector2(edge + 30.0, 540.0), TrainArt.GLARE, 3.0, 460.0, 0.4, 70.0)
	_buried = n
	_stall = 1.1
	_burst(edge, 1.2)

# 끊은 판에서는 열차 대신 앞의 천장이 먼저 떨어진다.
func _shed(p: Player) -> void:
	if _rain >= RAIN.size() or p.global_position.x < float(RAIN[_rain][0]):
		return
	var row: Array = RAIN[_rain]
	_rain += 1
	for i in range(1, row.size()):
		var d := FallingDebris.new()
		d.top_y = ROOF
		host.add_child(d)
		d.trigger_once(float(row[i]), host.GROUND_Y, host.gimmicks._debris_mark_platforms())

# ─── 2. 빼앗는다 ───

func _on_cut() -> void:
	on_cut(pole.box, pole.cable)
	part = CALLED
	pole.lamp = 0.0
	if train.st == CutTrain.S.WARN:
		train._go(CutTrain.S.AWAY)               # 부르기만 하고 아직 보이지 않는 열차는 오지 않는다
	await reach(pole.box)
	if not host.is_inside_tree() or falling:
		return
	pole.cable.feed(CutCable.CYAN)
	pole.lamp = 2.0
	GameState.take("train")
	_tell(OURS_SAY, null, {"once": true, "first": true, "wait": 2.0})
	if await rest(0.35) and not falling:
		while train.st == CutTrain.S.RUSH:       # 옛 VEIL 의 열차가 아직 지나가는 중이면 다 지나간 다음에 부른다
			await host.get_tree().physics_frame
		train.back_in(STOP)

func _on_lever() -> void:
	part = CALLED
	train.wake()
	_reach()

# ─── 3. 타고 달린다 ───

func _ride(p: Player) -> void:
	if not train.aboard and p.is_on_floor():
		_left_behind(p)
		return
	var f: float = train.front()
	train.let_drop(_drops, p)
	while _fall < FALLS.size() and f > float(FALLS[_fall][0]):
		for off: float in FALLS[_fall][1]:
			var x: float = clampf(p.global_position.x + off, maxf(train.tail(), chase.front() + 40.0) + 30.0, f - 30.0)
			Rock.on(self, train, x - train.x)
		_fall += 1

# 선로가 끊긴 데까지 온 열차. 요원이 타고 있든 아니든 멈추지 못하고 떨어진다.
func _run_off() -> void:
	var f: float = train.front()
	if f > BRINK - SLOW:
		train.pace = SLOW_V
	if f >= BRINK:
		if part == RODE:
			part = LEAP
		train.plunge(BRINK)

# 열차에서 떨어졌다. 열차는 앞의 잔해를 부수며 가 버리고, 요원은 남은 길을 제 발로 뛴다. 무너짐은 숨 한 번 돌릴 틈을 주고 걷는 빠르기로 돌아온다.
func _left_behind(p: Player) -> void:
	part = FOOT
	_breath = BREATH
	_shed_x = p.global_position.x + 360.0

# 제 발로 뛰는 동안 앞의 천장에서 떨어지는 바위. 지붕에 떨어지던 바위를 대신한다.
func _shower(p: Player) -> void:
	if p.global_position.x < _shed_x or p.global_position.x > BRINK - 760.0:
		return
	_shed_x = p.global_position.x + SHOWER
	var d := FallingDebris.new()
	d.top_y = ROOF
	host.add_child(d)
	d.trigger_once(p.global_position.x + 330.0, host.GROUND_Y, host.gimmicks._debris_mark_platforms())

# ─── 4. 뛰어내린다 ───

# 구덩이에 떨어진 요원을 건너편 턱에 올려 준다. 다치기는 한다.
func _haul(p: Player) -> void:
	pit_hits += 1
	p.take_hit(1, false, "구덩이에 떨어짐")
	if GameState.is_dead():
		return
	p.global_position = Vector2(LAND + 46.0, host.GROUND_Y - 1.0)
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	Fx.smoke_pop(host, Vector2(LAND + 30.0, host.GROUND_Y - 10.0), 1.2, Color(0.42, 0.40, 0.38))
	part = OUT

# ─── 뒤에서 무너져 오는 천장 ───

func _press_on(p: Player, delta: float) -> void:
	_stall = maxf(0.0, _stall - delta)
	var edge: float = chase.front()
	var to: float = WALK if ours and p.global_position.x < QUIET.x else WALK_QUIET
	var far: float = GAP
	var in_tow: float = edge - (train.x - CutTrain.HALF)      # 열차의 맨 뒤 끝에서 잰 자리
	_breath = maxf(0.0, _breath - delta)
	if edge > BRINK - 40.0:
		if chase.speed > 0.0 and train.lose(edge + 60.0) > 0:      # 벽이 멎은 다음에 묻혔던 칸이 멀쩡하게 도로 나오지 않게 한다
			_burst(edge, 1.5)
		to = 0.0                                             # 무너진 흙이 구덩이로 쏟아져 더 오지 못한다
		far = INF
	elif part == RODE or part == LEAP:
		far = INF
		if part == RODE and not train.aboard:
			to = CREEP
		elif in_tow > MOST:
			to = train.v
		else:
			to = maxf(train.v, 380.0) + CLOSE + clampf(-600.0 - in_tow, 0.0, 700.0) if in_tow < -60.0 else train.pace + BITE      # 화면 밖에서는 더 빨리 따라붙는다
	elif _stall > 0.0:
		to = 0.0
		far = INF
	elif _breath > 0.0:
		to = CREEP
		far = INF
	elif part <= CALLED and _braced(p.global_position.x, edge):
		_wait += delta
		to = 0.0 if _wait < float(HOLDS[_brace][1]) else CREEP
		far = INF
	chase.speed = to
	chase.max_gap = far
	chase.quick = part == RODE or part == LEAP
	chase.press(p, delta)
	if train.st != CutTrain.S.RUSH and chase.line() > train.tail() - 60.0 and train.st > CutTrain.S.COME:
		_chew(chase.line(), delta)

# 무너짐이 버티는 자리에 와 있는가. 요원이 그 자리를 벗어났으면 다음 자리로 넘긴다.
func _braced(px: float, edge: float) -> bool:
	while _brace < HOLDS.size() and px >= float(HOLDS[_brace][2]):
		_brace += 1
		_wait = 0.0
	return _brace < HOLDS.size() and edge >= float(HOLDS[_brace][0])

# 천장이 칸을 덮치는 동안 불꽃과 조각이 튀고, 다 삼키면 크게 부서진다.
func _chew(edge: float, delta: float) -> void:
	_grind -= delta
	if edge > train.tail() and _grind <= 0.0:
		_grind = 0.11
		var at := Vector2(edge + 6.0, randf_range(train.roof() + 6.0, train.ground() - 20.0))
		Fx.spark_shower(host, at, 0.8)
		if randf() < 0.4:
			Fx.shards(host, at, Color(0.46, 0.48, 0.54), 0.8)
	if train.lose(edge) > 0:
		SfxPlayer.play_at("panel_fall", Vector2(edge, 540.0), 0.0, 0.75)
		_roar(edge, 6.0)
		_burst(edge, 1.5)

func _roar(x: float, px: float) -> void:
	SfxPlayer.play_at("cave_fall", Vector2(x, 500.0), -4.0, 0.94, "collapse")
	quake(px, 0.4)

# 벽의 앞에서 돌과 쇳조각이 튀어 오른다.
func _burst(x: float, scl: float) -> void:
	for y: float in [470.0, 560.0]:
		Fx.shards(host, Vector2(x + 14.0, y), Color(0.46, 0.48, 0.54), scl)
		Fx.rubble(host, Vector2(x + 18.0, y + 20.0), scl)
	Fx.smoke_pop(host, Vector2(x + 20.0, 520.0), 1.6 * scl, Color(0.42, 0.38, 0.35))

# ─── 선로의 잔해 ───
# 천장에서 떨어져 선로를 막은 돌무더기다. 넘어 다닐 수 있고, 지나가는 열차가 부순다.

class Heap extends StaticBody2D:
	enum { HANG, DUST, DROP, LIE, GONE }
	const SIZE: Array[Vector2] = [Vector2(66.0, 74.0), Vector2(84.0, 94.0)]
	const NAMES: Array[String] = ["heap_a", "heap_b"]      # 방과 함께 구운 그림의 이름(tools/bake/rooms/collapse_0.gd)
	const NEAR: float = 640.0            # 요원이 이만큼 앞에 오면 떨어진다. 달려가도 밑에 닿기 전에 다 내려앉는다
	const DUST_T: float = 0.7
	const G: float = 1900.0

	var stage: CutMine = null
	var size: Vector2 = Vector2.ZERO
	var st: int = LIE
	var held: bool = false               # 동발이 받치고 있다. 요원이 다가가도 떨어지지 않고, 동발이 부러져야 떨어진다
	var _t: float = 0.0
	var _wait: float = DUST_T            # 떨어지기까지
	var _g: float = G
	var _high: float = 0.0               # 떨어질 거리
	var _col: CollisionShape2D = null
	var _art: Node2D = null
	var _crumbs: FallArt.Crumbs = null

	static func of(s: CutMine, x: float, kind: int, hangs: bool) -> Heap:
		var h := Heap.new()
		h.stage = s
		h.size = SIZE[kind]
		h.collision_layer = 1
		h.collision_mask = 0
		h.position = Vector2(x, s.host.GROUND_Y)
		h.z_index = -1
		h._high = s.host.GROUND_Y - ROOF
		h._col = CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = h.size
		h._col.shape = box
		h._col.position = Vector2(0.0, -h.size.y * 0.5)
		h.add_child(h._col)
		if BakedRoom.live != null:
			h._art = BakedRoom.live.loose(NAMES[kind])
		if h._art == null:
			h._art = Fx.canvas(h, h._draw_pile)
		else:
			h.add_child(h._art)
		h.add_to_group("cut_heap")
		s.host.add_child(h)
		h.material = Fx.material()
		if hangs:
			h.st = HANG
			h._art.visible = false
			h._col.disabled = true
		return h

	# 구운 그림이 없을 때의 돌무더기. 판정의 네모를 돌로 메운다.
	func _draw_pile(ci: Node2D) -> void:
		var r: float = size.x * 0.27
		var rows: int = int(ceilf(size.y / (r * 1.25)))
		for j in rows:
			var y: float = -r * 0.85 - (size.y - r * 1.7) * float(j) / float(maxi(rows - 1, 1))
			for i in 3:
				var tone: float = 0.24 + 0.05 * float((i * 5 + j * 3) % 4)
				Fx.shape(ci, FxRecipes.K_ROCK, Vector2((float(i) - 1.0) * (size.x * 0.5 - r), y), Vector2.ONE * r * 1.15, Color(tone, tone * 0.96, tone * 0.92), fposmod(float(i * 7 + j * 3) * 0.13, 1.0), (i * 17 + j * 5) % 61)

	# 넘어야 하는 때인가. 봇이 묻는다.
	func stands() -> bool:
		return st == LIE

	# 받치던 동발이 부러졌다. 곧바로, 더 빨리 떨어진다.
	func release() -> void:
		if st == HANG:
			_wait = 0.16
			_g = 3600.0
			_loosen()

	func _loosen() -> void:
		st = DUST
		_t = 0.0
		_crumbs = FallArt.Crumbs.on_top(self, size.x * 0.4)
		if _crumbs != null:
			_crumbs.position.y = -_high
			_crumbs.deep = _high
		SfxPlayer.play_at("debris_near", position + Vector2(0.0, -300.0))

	func mind(p: Player, train: CutTrain) -> void:
		if st == HANG and not held and position.x - p.global_position.x < NEAR:
			_loosen()
		elif st == LIE and train.visible and absf(train.v) > 60.0 and train.front() > position.x - size.x * 0.5 and train.tail() < position.x + size.x * 0.5:
			_smash(train)

	func _physics_process(delta: float) -> void:
		if st != DUST and st != DROP:
			return
		_t += delta
		queue_redraw()
		if st == DUST and _t >= _wait:
			st = DROP
			_t = 0.0
			_art.visible = true
		if st == DROP:
			var y: float = 0.5 * _g * _t * _t
			_art.position.y = minf(y - _high, 0.0)
			if y >= _high:
				_land()

	func _land() -> void:
		st = LIE
		_col.disabled = false
		SfxPlayer.play_at("panel_fall", position, 0.0, 0.8)
		if _crumbs != null:
			_crumbs.queue_free()
		stage.quake(8.0 if held else 5.0, 0.3)
		Fx.crumble(stage.host, position, 2.0 if held else 1.3)
		Fx.smoke_pop(stage.host, position + Vector2(0.0, -20.0), 2.2 if held else 1.4, Color(0.42, 0.39, 0.36))
		if held:                         # 요원이 쏘아 떨어뜨린 것이라 요원이 쓰러뜨린 것으로 친다
			for e in stage.foes():
				if absf(e.global_position.x - position.x) < size.x * 0.5 + 30.0 and e.global_position.y > position.y - 200.0:
					CutStage.strike(e, 99, 0, true)
		var p: Player = stage.agent()
		var off: float = p.global_position.x - position.x
		if absf(off) < size.x * 0.5 + 14.0 and p.global_position.y > position.y - size.y:
			p.take_hit(1, false, "떨어지는 바위")
			p.global_position.x = position.x + (1.0 if off > 0.0 else -1.0) * (size.x * 0.5 + 15.0)

	func _smash(train: CutTrain) -> void:
		st = GONE
		_art.visible = false
		_col.set_deferred("disabled", true)
		SfxPlayer.play_at("train_slam", position)
		var at := position + Vector2(0.0, -size.y * 0.5)
		train.behind(func() -> void:
			Fx.rubble(stage.host, at, 2.2)
			Fx.smoke_pop(stage.host, at, 1.8, Color(0.42, 0.39, 0.36)))
		var bits: Node2D = FallArt.scatter(stage.host, at, FallArt.floors([], position.y), 1.5)
		if bits != null:
			bits.z_index = -1                # 열차의 뒤로 튄다
		else:
			Fx.shards(stage.host, at + Vector2(0.0, -20.0), Color(0.44, 0.41, 0.38), 1.6)
		train.clash(-size.y * 0.5, 2.0)
		stage.quake(6.0, 0.25)
		if train.st == CutTrain.S.RIDE:
			train.v *= 0.72              # 부딪힌 만큼 느려진다. 그동안 뒤의 벽이 다가온다

	func _draw() -> void:
		if st == DUST or st == DROP:
			FallingDebris.ring(self, Vector2.ZERO, _t / _wait if st == DUST else 1.0, size.x * 0.5)
			if st == DUST:
				FallingDebris.dust(self, Vector2(0.0, -_high), _t, _t / _wait, size.x * 0.4)

# ─── 지붕에 떨어지는 바위 ───
# 자리는 열차에서 잰다. 그늘과 고리가 지붕의 떨어질 자리에 먼저 서고, 바위는 앞쪽 천장에서 떨어져 열차가 그 밑에 닿는 순간 지붕을 때린다.

class Rock extends Node2D:
	const WARN_T: float = 0.80
	const G: float = 2300.0
	const R: float = 21.0

	var stage: CutMine = null
	var train: CutTrain = null
	var off: float = 0.0                 # 열차의 가운데에서 떨어질 자리까지
	var _t: float = 0.0
	var _drop: float = 0.0               # 떨어지는 데 걸리는 시간
	var _high: float = 0.0
	var _down: bool = false
	var _stone: MeshInstance2D = null
	var _crumbs: FallArt.Crumbs = null

	static func on(s: CutMine, tr: CutTrain, at: float) -> Rock:
		var r := Rock.new()
		r.stage = s
		r.train = tr
		r.off = at
		r._high = tr.roof() - ROOF
		r._drop = sqrt(2.0 * r._high / G)
		r.z_index = 3
		r.material = Fx.material()
		r.add_to_group("cut_rock")
		r.position = Vector2(tr.x + at, tr.roof())
		s.host.add_child(r)
		if FallArt.on():
			r._stone = FallArt.put(r, "chunk0_0")
			r._crumbs = FallArt.Crumbs.on_top(r, 14.0)
			r._crumbs.deep = r._high
			r._pose()
		SfxPlayer.play_at("debris_near", r.position)
		return r

	# 구운 덩이의 자리. 떨어지기 전에는 천장에서 비어져 나와 떨리고, 떨어지는 동안에는 앞으로 구른다. 철거 구역의 덩이(FallingDebris)와 같다.
	func _pose() -> void:
		if _stone == null:
			return
		var kind: int = int(absf(off)) % FallArt.KINDS
		var turn: float = 1.0 if kind == 1 else -1.0
		var x: float = _ahead() - spot()
		_crumbs.position = Vector2(x, -_high)
		if not _down:
			var out: float = smoothstep(0.0, 0.85, _t / WARN_T)
			_stone.position = Vector2(x + sin(_t * 41.0) * 0.8 * out, -_high - 15.0 + 16.0 * out + sin(_t * 53.0) * 0.5 * out)
			FallArt.tumble(_stone, kind, 0.02, 0.10 * out * turn, 1.0, ROOF)
			return
		var f: float = _t - WARN_T
		_stone.position = Vector2(x, 0.5 * G * f * f - _high + 1.0)
		FallArt.tumble(_stone, kind, 0.02 + f * 1.15, (0.10 + f * 1.5) * turn)

	# 지금 떨어질 자리의 x. 봇이 묻는다.
	func spot() -> float:
		return train.x + off

	func _physics_process(delta: float) -> void:
		if stage.falling:
			return
		_t += delta
		position = Vector2(spot(), train.roof())
		Peril.mark(self, position.x - R - 30.0, position.x + R + 30.0, position.y)
		queue_redraw()
		if not _down and _t >= WARN_T:
			_down = true
			Fx.smoke_pop(stage.host, Vector2(_ahead(), ROOF + 16.0), 0.9, Color(0.42, 0.39, 0.36))
		_pose()
		if _t >= WARN_T + _drop:
			_strike()

	# 바위가 떨어지고 있는 줄의 x. 바위는 곧게 떨어지고 열차가 그 밑으로 들어간다.
	func _ahead() -> float:
		return spot() + train.v * maxf(0.0, WARN_T + _drop - _t)

	func _strike() -> void:
		var at := Vector2(spot(), train.roof())
		var roofed: bool = at.x > train.tail() and at.x < train.front()
		SfxPlayer.play_at("panel_fall", at, -1.0, 1.1)
		Fx.crumble(stage.host, at, 1.0, PackedVector3Array([Vector3(train.tail(), train.front(), at.y), Vector3(-INF, INF, stage.host.GROUND_Y)]), train)
		Fx.spark_shower(stage.host, at, 0.8)
		stage.quake(4.0, 0.2)
		var p: Player = stage.agent()
		if roofed and absf(p.global_position.x - at.x) < R + 11.0 and p.global_position.y > at.y - R * 2.0 - 4.0:
			p.take_hit(1, false, "떨어지는 바위")
			SfxPlayer.play_at("spike_hit", at, 0.0, 1.0, "rock_hit")
		for e in stage.foes():
			if absf(e.global_position.x - at.x) < R + 14.0 and absf(e.global_position.y - at.y) < 30.0:
				CutStage.strike(e, 3, 0, false)
		queue_free()

	func _draw() -> void:
		FallingDebris.ring(self, Vector2.ZERO, minf(_t / WARN_T, 1.0), 22.0)
		var x: float = _ahead() - spot()
		if not _down:
			FallingDebris.dust(self, Vector2(x, ROOF - train.roof()), _t, _t / WARN_T, 14.0)
			return
		var f: float = _t - WARN_T
		var y: float = 0.5 * G * f * f - _high
		for i in 3:
			Fx.shape(self, FxRecipes.K_STEAM, Vector2(x + sin(float(i) * 2.1) * 5.0, y - 24.0 - 22.0 * float(i)), Vector2(17.0 - 3.0 * float(i), 24.0), Color(0.60, 0.58, 0.56, 0.62 - 0.14 * float(i)), 0.22 + 0.16 * float(i), i * 11 + 6)
		if _stone == null:
			Fx.shape(self, FxRecipes.K_ROCK, Vector2(x, y), Vector2.ONE * R * 1.26, FallingDebris.STONE, fposmod(_t * 0.9 + off * 0.013, 1.0), int(absf(off)) % 61)
