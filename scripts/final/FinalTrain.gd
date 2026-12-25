class_name FinalTrain
extends FinalWork

# 낮은 자재 열차. 바닥의 선로를 터널에서 터널로 가로지른다. 막 1 지하철에서 배운 것이다.
# 지붕(윗면 512)이 아래 발코니(500)보다 낮다. 발코니에 올라 벽 앞의 신호함을 쏘면 매듭이 끊긴다.
# 열차는 단단하다. 치인 요원은 위로 튕겨 오르고, 다 지나갈 때까지 지붕 위를 구른다.

const TALL: float = 84.0
const LONG: float = 880.0
const RUN: float = 1000.0
const OUT: float = 70.0                  # 화면 끝에서 이만큼 밖에서 나타난다
const BOX: Vector2 = Vector2(62.0, FinalStage.LOW - FinalStage.GUN)

var front: float = 0.0                   # 앞머리의 자리
var way: float = 1.0
var running: bool = false
var ours: bool = false                   # VEIL 이 부른 열차. 요원을 다치게 하지 않는다
var _boxes: Array[FinalKnot] = []
var _body: AnimatableBody2D = null       # 총알을 막는 몸. 요원은 _physics_process 가 따로 튕겨 낸다
var _hit: bool = false
var _landed: bool = false
var _art: TrainArt = null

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

func ready_to_bite() -> bool:
	return not running

func grab() -> Vector2:
	return Vector2(640.0 + 190.0 * float(side), FinalStage.FLOOR)

# VEIL 의 열차는 손이 짚은 자리의 반대쪽에서 온다.
func turn_on_hand(h: FinalHand) -> void:
	var dir: float = float(side)
	_send(dir, true)
	bite = absf(h.global_position.x - 46.0 * dir - front) / RUN

func land(h: FinalHand) -> void:
	Fx.spark_shower(stage.host, h.palm(), 2.0)

# 열차가 손을 끌고 간다.
func after_bite() -> void:
	hand.drag(Vector2(RUN * way * 0.55, -160.0))

func fire_at(at: Vector2) -> bool:
	if running or at.y < FinalStage.FLOOR - TALL - 74.0:
		return false
	_send(1.0 if at.x > 640.0 else -1.0, true)
	return true

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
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
