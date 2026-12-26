class_name FinalTrain
extends FinalWork

# 낮은 자재 열차. 바닥의 선로를 터널에서 터널로 가로지른다. 막 1 지하철에서 배운 것이다.
# 지붕(윗면 512)이 아래 발코니(500)보다 낮다. 발코니에 올라 벽 앞의 신호함을 쏘면 플러그가 뽑힌다.
# 열차는 단단하다. 치인 요원은 위로 튕겨 오르고, 다 지나갈 때까지 지붕 위를 구른다.
# 요원이 끊은 열차이면 VEIL 의 열차는 오지 않는다. 팔이 케이블을 쥔 채 플러그를 신호함에 도로 던져 꽂고, 그 순간 전기가 케이블을 거슬러 올라가 팔을 태운다.
# 팔이나 추가 선로에 내려와 있으면 그것이 비킬 때까지 들어오지 않고, 열차가 오가는 동안에는 팔과 추가 지붕 위에서 기다린다. 서로 뚫고 지나가면 그림만 입체인 종이판이 된다.

const TALL: float = 84.0
const LONG: float = 880.0
const RUN: float = 1000.0
const ROOF: float = FinalStage.FLOOR - TALL
const OUT: float = 70.0                  # 화면 끝에서 이만큼 밖에서 나타난다
const BOX: Vector2 = Vector2(62.0, FinalStage.LOW - FinalStage.GUN)
const SHORT_T: float = 1.50              # 요원이 끊은 열차일 때, 플러그를 던진 다음 전기가 팔에 닿기까지. 앞의 0.30초는 플러그가 날아가는 시간이다. 끊고 나서 맞기까지가 맡긴 판(2.73초)과 같다

var front: float = 0.0                   # 앞머리의 자리
var way: float = 1.0
var running: bool = false
var ours: bool = false                   # VEIL 이 부른 열차. 요원을 다치게 하지 않는다
var _boxes: Array[FinalKnot] = []
var _body: AnimatableBody2D = null       # 총알을 막는 몸. 요원은 _physics_process 가 따로 튕겨 낸다
var _hit: bool = false
var _landed: bool = false
var _art: TrainArt = null
var _light: Node2D = null
var _shorted: bool = false               # 도로 꽂힌 플러그에서 합선이 났다

const GLASS: Array[Vector2] = [Vector2(57.0, 434.0), Vector2(76.0, 434.0)]      # 신호등의 유리. 앞이 붉은 등, 뒤가 푸른 등이다

func build() -> void:
	lead = 1.45
	span = (1280.0 + OUT * 2.0 + LONG) / RUN
	tail = 0.7
	after = 1.7
	for s: float in [-1.0, 1.0]:
		var k := FinalKnot.of(Vector2(44.0, 50.0))
		k.position = BOX if s < 0.0 else Vector2(1280.0 - BOX.x, BOX.y)
		add_child(k)
		_boxes.append(k)
	_body = AnimatableBody2D.new()
	_body.sync_to_physics = false
	_body.collision_layer = 0
	_body.collision_mask = 0
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(LONG, TALL)
	col.shape = box
	_body.add_child(col)
	add_child(_body)
	_art = TrainArt.make(["loco", "car_reel", "car_box", "car_tarp", "car_scrap"], 0.0)
	if _art != null:
		_art.z_index = -12
		add_child(_art)
	_light = Fx.canvas(self, _paint, -4)

func knot_of(which: int) -> FinalKnot:
	return _boxes[0 if which < 0 else 1]

func on_pull() -> void:
	SfxPlayer.play("train_near", 0.0, 1.05)

func warn(k: float, _delta: float) -> void:
	if k > 0.5:
		stage.quake(1.6, 0.1)

func go() -> void:
	_send(float(side), false)

func _send(dir: float, mine: bool) -> void:
	way = dir
	ours = mine
	running = true
	_body.collision_layer = 4
	_hit = false
	_landed = false
	front = -OUT if dir > 0.0 else 1280.0 + OUT
	if _art != null:
		_art.scale.x = way
		_art.position = Vector2(front, FinalStage.FLOOR)
		_art.reset_physics_interpolation()
		_art.visible = true
	SfxPlayer.play("train_pass", -1.0, 1.1)

# 달리는 열차가 차지한 네모.
func hull() -> Rect2:
	var back: float = front - LONG * way
	return Rect2(minf(front, back), FinalStage.FLOOR - TALL, LONG, TALL)

# 달리는 열차가 x 의 양옆 half 만큼을 아직 다 지나가지 않았는가.
func due(x: float, half: float) -> bool:
	return running and ((front - LONG < x + half) if way > 0.0 else (front + LONG > x - half))

func _physics_process(delta: float) -> void:
	super(delta)
	if not running or stage.falling:
		return
	front += RUN * way * delta
	if (way > 0.0 and front - LONG > 1280.0 + OUT) or (way < 0.0 and front + LONG < -OUT):
		running = false
		_body.collision_layer = 0
		if _art != null:
			_art.visible = false
		return
	_body.global_position = hull().get_center()
	if _art != null:
		_art.position.x = front
	stage.quake(2.0, 0.1)
	if stage.frame().intersects(hull()):
		if not _hit:
			_hit = true
			if ours:
				stage.toss(Vector2(300.0 * way, -560.0), 0.3)
			else:
				stage.strike(Vector2(420.0 * way, -580.0), 0.3, false)
		elif stage.agent().velocity.y > -120.0:
			stage.toss(Vector2(260.0 * way, -430.0), 0.16)

func ready_to_go() -> bool:
	return not stage.track_blocked()

# 플러그를 집자마자 열차가 떠나야 하므로 선로가 다 빌 때까지 내려오지 않는다.
func open_to(h: FinalHand) -> bool:
	return super(h) and not stage.track_blocked(h)

# 바닥을 쓸려는 팔은 이 집게가 비키기를 터널에서 기다린다. 열차까지 그 팔을 기다리면 서로 영영 기다리므로, 조금만 기다렸다가 그 팔을 밀고 지나간다.
func ready_to_bite() -> bool:
	return not running and (not stage.track_blocked(hand) or (hand.t > 1.0 and not stage.weight.low()))

func grab() -> Vector2:
	return Vector2(640.0 + 236.0 * float(side), FinalStage.FLOOR)

func mend_at() -> Vector2:
	return Vector2(640.0 + 400.0 * float(side), FinalStage.FLOOR - 6.0)

# 열차가 떠난 다음에야 언제 맞을지가 정해진다.
func carried() -> float:
	return super() if st == S.STRIKE else 0.0

func caught() -> bool:
	return hand.t >= FinalHand.FLING_T if kept else super()

func wane(_delta: float) -> void:
	if kept and st == S.STRIKE and not _shorted and t >= FinalWire.THROW_T:
		_shorted = true
		short_out(bite - t)

# VEIL 의 열차는 신호함의 반대쪽 터널에서 온다. 선로에 떨어진 플러그를 집는 동안 방을 가로질러 달려든다.
func turn_on_hand(h: FinalHand) -> void:
	if kept:
		_shorted = false
		bite = SHORT_T
		if wire != null:
			wire.grab(h)
		return
	var dir: float = float(side)
	_send(dir, true)
	bite = absf(mend_at().x - 46.0 * dir - front) / RUN

func land(h: FinalHand) -> void:
	Fx.spark_shower(stage.host, h.palm(), 2.0)

# 열차가 손을 지붕 위로 쳐올린다.
func after_bite() -> void:
	if not kept:
		hand.drag(Vector2(RUN * way * 0.55, -900.0))

func _process(_delta: float) -> void:
	_light.queue_redraw()
	if _art == null:
		queue_redraw()

# 신호등과, 다가오는 열차가 터널 어귀에 비추는 전조등. 평소에는 푸른 등이 흐리게 켜져 있고, 열차가 오면 양쪽이 모두 붉어진다.
func _paint(ci: Node2D) -> void:
	var stop: bool = st in [S.PULSE, S.ACT] or (running and not ours)
	for i in 2:
		for j in 2:
			var at: Vector2 = GLASS[j] if i == 0 else Vector2(1280.0 - GLASS[j].x, GLASS[j].y)
			var on: float = 0.0
			var c: Color = Color(1.0, 0.22, 0.16)
			if stop:
				on = 1.0 if j == 0 else 0.0
			elif kept and taken():               # 끊긴 신호기는 꺼져 있다
				on = 0.0
			elif (ours and running) or taken():
				on = 1.0
				c = CYAN
			elif j == 1:
				on = 0.35
				c = Color(0.35, 1.0, 0.62)
			if on > 0.0:
				Fx.shape(ci, FxRecipes.K_GLOW, at, Vector2(26.0, 26.0) * (0.7 + 0.5 * on), Color(c.r, c.g, c.b, 0.75 * on))
				Fx.shape(ci, FxRecipes.K_CORE, at, Vector2(6.0, 6.0), Color(c.r, c.g, c.b, on))
	if st == S.PULSE and t > 0.45:
		var k: float = clampf((t - 0.45) / (lead - 0.45), 0.0, 1.0)
		var from := Vector2(0.0 if side > 0 else 1280.0, FinalStage.FLOOR - 40.0)
		Fx.shape(ci, FxRecipes.K_GLOW, from, Vector2(70.0 + 190.0 * k, 60.0 + 40.0 * k), Color(1.0, 0.86, 0.58, 0.85 * k))
		FxLight.hold(from + Vector2(30.0 * float(side), 0.0), Color(1.0, 0.86, 0.58), 1.6 * k, 420.0, 40.0)

func _draw() -> void:
	if _art != null:
		return
	for k in _boxes:
		draw_rect(Rect2(k.position - Vector2(18.0, 24.0), Vector2(36.0, 48.0)), Color(0.24, 0.27, 0.32))
		draw_circle(k.position + Vector2(0.0, -10.0), 7.0, Color(0.95, 0.25, 0.2) if st in [S.PULSE, S.ACT] else Color(0.25, 0.8, 0.45))
	if running and _art == null:
		var r: Rect2 = hull()
		draw_rect(r, Color(0.30, 0.34, 0.40) if not ours else Color(0.26, 0.42, 0.50))
		draw_rect(Rect2(front - (34.0 if way > 0.0 else 0.0), r.position.y + 14.0, 34.0, 26.0), Color(1.0, 0.9, 0.6))
	elif st == S.PULSE and t > 0.5:
		var from: float = 0.0 if side > 0 else 1280.0
		draw_circle(Vector2(from, FinalStage.FLOOR - 44.0), 30.0 + 40.0 * (t / lead), Color(1.0, 0.9, 0.6, 0.5))
