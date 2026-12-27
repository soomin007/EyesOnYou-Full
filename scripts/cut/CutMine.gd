class_name CutMine
extends CutRoom

# 붕괴 갱도(MapsHazard._collapse 의 "hall"). 방 전체가 한 장면이다. 뒤에서 갱도가 무너져 오고, 요원은 걸어서 달아나다가 열차에 올라타
# 달리고, 선로가 끊긴 낭떠러지에서 건너편 턱으로 뛴다.
#
# 막 1의 승강장에서 정한 대로 열차가 나온다(GameState.held).
#   맡겼으면     옛 VEIL 의 열차가 앞에서 거듭 달려든다. 선로의 잔해를 부수며 지나가 뒤의 벽에 처박히고, 벽은 그 자리에서 잠깐 멎는다.
#               신호기의 접속함을 끊으면 VEIL 이 다음 열차를 뒷걸음으로 불러 요원 앞에 세운다.
#   아니면       같은 자리에 불 꺼진 열차가 서 있다. 요원이 노란 레버를 당겨 굴린다. 달려드는 열차가 없는 대신 천장이 먼저 떨어진다.
# 올라탄 뒤는 어느 판에서나 같다. 벽이 맨 뒤 칸부터 삼키므로 지붕에서 앞으로 걸어야 하고, 앞의 천장에서 바위가 지붕으로 떨어진다.
#
# 신호기를 그냥 지나쳐 끝까지 걸어도 된다. 그러면 열차가 계속 달려들고, 낭떠러지는 두 번 뛰어 건넌다.
# 여기서 쓰러지면 막의 처음으로 돌아가지 않고 닿은 자리에서 다시 한다(GameState.hall_place). 1 은 갱도의 처음, 2 는 열차에 올라탄 자리다.

const CEILING: float = 150.0             # 케이블이 지나는 높이
const ROOF: float = 128.0                # 갱도의 천장
const SIGNAL: Vector2 = Vector2(2780.0, 409.0)      # 접속함. 마지막 턱(2380~2600)에 서면 총구가 같은 높이에 온다
const LEVER: Vector2 = Vector2(2540.0, 408.0)
const STOP: float = 3060.0               # 열차가 서는 자리. 꼬리의 발판이 그 턱의 끝에 닿는다
const HOLD: float = 1990.0               # 동발이 촘촘한 데. 요원이 열차를 기다리는 동안 벽이 여기에서 버틴다
const BRINK: float = 8500.0              # 선로가 끊긴 자리와 건너편 턱의 끝. 지붕에서는 한 번 뛰어 건넌다
const LAND: float = 8820.0
const CABLE: float = 9300.0              # 케이블이 오는 쪽의 끝. 출구가 난 격벽 속이다
const WARN_X: float = 480.0              # 첫 열차를 부르는 자리. 걸어서 첫 턱에 올라설 만한 때에 온다
const LEAD: float = 130.0                # 달리는 동안 카메라가 앞을 더 보여 주는 거리. 뒤의 벽도 보여야 하므로 지하철보다 짧다
const LEAD_END: float = 260.0            # 낭떠러지가 다가올 때
const SLOW: float = 560.0                # 앞머리가 낭떠러지에서 이만큼 남았을 때 제동한다. 멈추지는 못한다
const SLOW_V: float = 440.0

# 벽의 걸음
const WALK: float = 205.0
const WALK_QUIET: float = 188.0          # 열차가 달려들지 않는 판. 벽을 멎게 할 것이 없으므로 그만큼 느리다
const GAP: float = 620.0                 # 앞서 달아나도 이보다 멀어지지 않는다
const PATIENCE: float = 14.0             # 버티는 시간. 지나면 천천히 다시 밀려온다
const CREEP: float = 45.0
const CLOSE: float = 260.0               # 열차의 꼬리를 따라잡을 때 열차보다 빠른 만큼과, 칸을 삼킬 때 빠른 만큼
const BITE: float = 130.0
const MOST: float = 480.0                # 앞의 두 칸은 낭떠러지까지 남는다

# 선로의 잔해 [x, 종류, 처음에는 천장에 매달려 있는가]. 종류의 치수는 Heap.SIZE 이다.
const HEAPS: Array = [[690.0, 0, false], [1130.0, 1, false], [1500.0, 0, false], [1890.0, 1, true], [2240.0, 0, true], [5650.0, 1, false], [7180.0, 0, false], [7270.0, 1, false]]
# 달리는 동안 바위가 떨어지는 때 [앞머리의 자리, [요원에게서 이만큼 떨어진 데…]]
const FALLS: Array = [[4350.0, [0.0]], [5150.0, [0.0, 170.0]], [6000.0, [0.0]], [6500.0, [70.0, -90.0]], [7450.0, [0.0, 140.0]], [7800.0, [0.0]]]
# 열차가 달려들지 않는 판에서 걷는 동안 떨어지는 바위 [요원이 지나는 자리, 떨어지는 자리…]
const RAIN: Array = [[430.0, 700.0, 900.0], [900.0, 1180.0, 1330.0], [1350.0, 1620.0], [1700.0, 2000.0, 2110.0]]

enum { LOOK, CALLED, RODE, LEAP, OUT }

static var pit_hits: int = 0             # 구덩이에서 올려 준 횟수. 규칙 검사가 읽는다

var part: int = LOOK
var ours: bool = false                   # 옛 VEIL 이 열차를 되가져간 판인가
var train: CutTrain = null
var pole: CutPole = null
var lever: LeverInteractable = null
var chase: ChaseHazard = null
var heaps: Array[Heap] = []
var _drops: Array = []
var _rush_t: float = INF
var _stall: float = 0.0                  # 열차가 처박혀 벽이 멎어 있는 시간
var _buried: int = 0
var _wait: float = 0.0                   # 벽이 버틴 시간
var _fall: int = 0                       # 다음에 떨어질 바위
var _rain: int = 0
var _lead: float = 0.0
var _grind: float = 0.0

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
	chase = host.gimmicks._chase_hazard
	_dig()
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
	else:
		pole.quit(ours)
	for one: Array in HEAPS:
		if not again or float(one[0]) > STOP:
			heaps.append(Heap.of(self, float(one[0]), int(one[1]), bool(one[2])))
	host.veil_beats._veil_sight._called = VeilSight.CALLS      # 이 방의 적은 보이는 데로 내려오거나 열차가 친다. "위쪽, 정찰병입니다." 같은 말은 하지 않는다
	SfxPlayer.bring("day_line")
	if again:
		part = CALLED
		chase.start_at(HOLD)
		var p: Player = agent()
		p.global_position = Vector2(STOP - 200.0, train.roof() - 1.0)
		p.reset_physics_interpolation()
		host.camera.reset_smoothing()
	if GameState.act_for_stage(GameState.current_stage) == 3:
		_claim()

func _ears() -> CutSound:
	var ears := CutTrainSound.new()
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
	return chase.front()

func on_depart() -> void:
	part = RODE
	SfxPlayer.play("train_go")
	_roar(HOLD, 7.0)

func on_stopped() -> void:
	_reach()

func on_fallen() -> void:
	SfxPlayer.play("bomb_explode", -7.0, 0.6)
	quake(9.0, 0.6)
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
	if p.global_position.x > BRINK - 30.0 and p.global_position.x < LAND + 30.0 and p.global_position.y > host.GROUND_Y + 130.0:
		_haul(p)
	for h in heaps:
		h.mind(p, train)
	_press_on(p, delta)
	_look_ahead(delta)

func run_out(delta: float) -> void:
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
	if _rush_t <= 0.0 and train.st == CutTrain.S.AWAY:
		_rush_t = CutTrain.AGAIN
		_buried = 0
		train.warn()
		_tell(BACK_SAY, null, {"once": true, "first": true, "who": "rival", "wait": 6.0})
	var due: bool = train.st == CutTrain.S.WARN
	pole.lamp = 1.0 if due or train.st == CutTrain.S.RUSH else 0.0
	pole.cable.rush = move_toward(pole.cable.rush, 1.0 if due else 0.0, delta * 4.0)

# 달려온 열차가 벽에 처박힌다. 칸이 하나씩 묻힐 때마다 부서지고, 벽은 그 무게에 눌려 잠깐 멎는다.
func _ram() -> void:
	var edge: float = chase.front()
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
	host.challenge.wired = true
	_tell(OURS_SAY, null, {"once": true, "first": true, "wait": 2.0})
	if await rest(0.35) and not falling:
		while train.st == CutTrain.S.RUSH:       # 옛 VEIL 의 열차가 아직 지나가는 중이면 다 지나간 다음에 부른다
			await host.get_tree().physics_frame
		train.back_in(STOP)

func _on_lever() -> void:
	part = CALLED
	host.challenge.wired = true
	train.wake()
	_reach()

# ─── 3. 타고 달린다 ───

func _ride(p: Player) -> void:
	var f: float = train.front()
	train.let_drop(_drops, p)
	while _fall < FALLS.size() and f > float(FALLS[_fall][0]):
		for off: float in FALLS[_fall][1]:
			var x: float = clampf(p.global_position.x + off, maxf(train.tail(), chase.front() + 40.0) + 30.0, f - 30.0)
			Rock.on(self, train, x - train.x)
		_fall += 1
	if f > BRINK - SLOW:
		train.pace = SLOW_V
	if f >= BRINK:
		part = LEAP
		train.plunge(BRINK)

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

# ─── 뒤의 벽 ───

func _press_on(p: Player, delta: float) -> void:
	_stall = maxf(0.0, _stall - delta)
	var edge: float = chase.front()
	var to: float = WALK if ours else WALK_QUIET
	var far: float = GAP
	var in_tow: float = edge - (train.x - CutTrain.HALF)      # 열차의 맨 뒤 끝에서 잰 벽의 앞
	if edge > BRINK - 40.0:
		if chase.speed > 0.0 and train.lose(edge + 60.0) > 0:      # 벽이 멎은 다음에 묻혔던 칸이 멀쩡하게 도로 나오지 않게 한다
			_burst(edge, 1.5)
		to = 0.0                                             # 무너진 흙이 구덩이로 쏟아져 더 오지 못한다
		far = INF
	elif part == RODE or part == LEAP:
		far = INF
		if part == RODE and not train.aboard:
			to = CREEP                                       # 앞으로 떨어진 요원이 다시 오를 틈을 준다
		elif in_tow > MOST:
			to = train.v
		else:
			to = maxf(train.v, 380.0) + CLOSE + clampf(-600.0 - in_tow, 0.0, 700.0) if in_tow < -60.0 else train.pace + BITE      # 화면 밖에서는 더 빨리 따라붙는다
	elif _stall > 0.0:
		to = 0.0
		far = INF
	elif part <= CALLED and edge >= HOLD and p.global_position.x < STOP + CutTrain.HALF + 260.0:
		_wait += delta
		to = 0.0 if _wait < PATIENCE else CREEP
		far = INF
	chase.speed = to
	chase.max_gap = far
	if train.st != CutTrain.S.RUSH and edge > train.tail() - 60.0 and train.st > CutTrain.S.COME:
		_chew(edge, delta)
	for e in foes():
		if e.global_position.x < edge - 24.0:
			strike(e, 99, 0, false)

# 벽이 칸을 삼키는 동안 불꽃과 조각이 튀고, 다 삼키면 크게 부서진다.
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
	SfxPlayer.play_at("bomb_explode", Vector2(x, 500.0), -6.0, 0.66)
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
	var _t: float = 0.0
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

	func mind(p: Player, train: CutTrain) -> void:
		if st == HANG and position.x - p.global_position.x < NEAR:
			st = DUST
			_t = 0.0
			_crumbs = FallArt.Crumbs.on_top(self, size.x * 0.4)
			if _crumbs != null:
				_crumbs.position.y = -_high
				_crumbs.deep = _high
			SfxPlayer.play_at("debris_near", position + Vector2(0.0, -300.0))
		elif st == LIE and train.visible and absf(train.v) > 60.0 and train.front() > position.x - size.x * 0.5 and train.tail() < position.x + size.x * 0.5:
			_smash(train)

	func _physics_process(delta: float) -> void:
		if st != DUST and st != DROP:
			return
		_t += delta
		queue_redraw()
		if st == DUST and _t >= DUST_T:
			st = DROP
			_t = 0.0
			_art.visible = true
		if st == DROP:
			var y: float = 0.5 * G * _t * _t
			_art.position.y = minf(y - _high, 0.0)
			if y >= _high:
				_land()

	func _land() -> void:
		st = LIE
		_col.disabled = false
		SfxPlayer.play_at("panel_fall", position, 0.0, 0.8)
		if _crumbs != null:
			_crumbs.queue_free()
		stage.quake(5.0, 0.3)
		Fx.crumble(stage.host, position, 1.3)
		Fx.smoke_pop(stage.host, position + Vector2(0.0, -20.0), 1.4, Color(0.42, 0.39, 0.36))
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
			FallingDebris.ring(self, Vector2.ZERO, _t / DUST_T if st == DUST else 1.0, size.x * 0.5)
			if st == DUST:
				FallingDebris.dust(self, Vector2(0.0, -_high), _t, _t / DUST_T, size.x * 0.4)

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
