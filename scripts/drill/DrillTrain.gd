class_name DrillTrain
extends TrainHazard

# 훈련장의 선로를 도는 열차. 신호와 소리와 그림은 본편의 열차 그대로이고, 세 가지가 다르다.
#   늘 왼쪽에서 와서 오른쪽으로 빠진다. 신호가 붉어지면 왼쪽 터널에서 전조등이 비치기 시작한다
#   화면 바로 바깥에서 들어와, 신호가 끝나면 곧바로 닿는다. 짐차가 길게 이어진다
#   몸을 낮춘 보스를 들이받으면 앞머리에 꿴 채 끌고 간다(DrillSubway.on_hit)

const NOSE: float = TRAIN_W * 0.5        # 열차의 가운데에서 앞머리까지
const PAIR: float = 340.0                # 짐차 두 량의 길이
const PAIRS: int = 4
const TAIL: float = PAIR * float(PAIRS)  # 본편의 열차 뒤로 더 이어진 길이
const GAP: float = 3.6                   # 열차가 다 지나간 뒤 다음 신호까지

var stage: DrillSubway = null
var towing: bool = false                 # 보스를 꿴 채 달리는 중인가
var passes: int = 0
var _grip: Vector2 = Vector2.ZERO        # 앞머리에서 본 보스의 자리
var _near: float = 0.0                   # 전조등이 터널에서 비치는 정도(0~1)
var _beam: Node2D = null
var _grind: Node2D = null
var _spark: float = 0.0

func setup(cfg: Dictionary, g_y: float, stage_len: float, niche_xs: Array, n_half: float) -> void:
	super(cfg, g_y, stage_len, niche_xs, n_half)
	z_index = 3                          # 요원(2)은 덮고, 폭발과 불똥(이펙트 층의 앞쪽)에는 덮인다
	_t = INF
	_beam = Fx.canvas(self, _draw_beam, -1)
	_grind = Fx.canvas(self, _draw_grind, 2)

# secs 초 뒤에 신호가 붉어진다.
func call_in(secs: float) -> void:
	_t = secs

# 열차가 곧 들이닥치거나 지나가는 중인가.
func close() -> bool:
	return _state == S.PASS or (_state == S.TELEGRAPH and _t < 0.55)

func _physics_process(delta: float) -> void:
	_t -= delta
	match _state:
		S.IDLE:
			if _t <= 0.0:
				_state = S.TELEGRAPH
				_t = telegraph
				_set_lights_red(true)
				SfxPlayer.play("train_near")
				stage.on_signal()
		S.TELEGRAPH:
			if _t <= 0.0:
				_state = S.PASS
				_hit_done = false
				_train_x = stage.view_x().x - NOSE - 60.0
				_show_car()
				SfxPlayer.play("train_pass")
		S.PASS:
			_train_x += speed * delta
			_check_player_hit()
			_check_prey()
			_move_car(delta)
			if towing:
				_tow(delta)
			if _train_x - NOSE - TAIL > stage.view_x().y + 80.0:
				_state = S.IDLE
				_t = GAP
				passes += 1
				_car.visible = false
				_set_lights_red(false)
				stage.on_passed()

# 앞머리에는 본편과 똑같이 치인다. 옆으로 지나가는 짐차에는, 대피 칸 속이면 숨는 키를 떼었어도 닿지 않는다.
func _check_player_hit() -> void:
	var p := stage.host.player as Player
	if _hit_done or p.clear_protect or p.global_position.y < ground_y - TRAIN_H:
		return
	var x: float = p.global_position.x
	var nose: bool = absf(x - _train_x) <= NOSE
	if not nose and (x > _train_x or x < _train_x - NOSE - TAIL):
		return
	for nx in niches:
		if absf(x - float(nx)) <= niche_half and (p.hiding or not nose):
			return
	_hit_done = true
	p.apply_knockback(Vector2(KNOCKBACK_X, KNOCKBACK_Y), 0.28)
	p.take_hit(dmg)

func _check_prey() -> void:
	var b: DrillBoss = stage.boss
	if towing or not stage.exposed(ground_y - TRAIN_H):
		return
	var x: float = b.global_position.x
	if x > _train_x + NOSE + 44.0 or x < _train_x - NOSE - TAIL:
		return
	towing = true
	_grip = Vector2(x - _train_x - NOSE, b.global_position.y - _rail_y())
	stage.on_hit(b.global_position)

# 앞머리에 꿰인 보스를 끌고 간다. 레일에 갈리는 자리에서 불똥이 쏟아진다.
func _tow(delta: float) -> void:
	var b: DrillBoss = stage.boss
	_grip = _grip.lerp(Vector2(30.0, -64.0), 1.0 - exp(-7.0 * delta))
	b.global_position = Vector2(_train_x + NOSE, _rail_y()) + _grip
	_spark -= delta
	if _spark <= 0.0:
		_spark = 0.018
		Fx.spark_shower(get_parent(), b.global_position + Vector2(-20.0, 58.0), 1.7)
		Fx.spark_shower(get_parent(), b.global_position + Vector2(-46.0, -14.0), 0.9)
	FxLight.hold(b.global_position + Vector2(-10.0, 50.0), Color(1.0, 0.62, 0.28), 2.4, 330.0, 40.0)
	if b.global_position.x > stage.view_x().y + 150.0:
		towing = false
		stage.on_gone()

# ─── 그림 ───

func _process(_delta: float) -> void:
	var at: float = 0.0
	if _state == S.TELEGRAPH:
		at = clampf(1.0 - _t / telegraph, 0.0, 1.0)
		at = at * at * (3.0 - 2.0 * at)
		stage.quake(0.6 + 2.6 * at * at, 0.15)
	elif _state == S.PASS:
		at = clampf(1.0 - (_train_x + NOSE - stage.view_x().x) / 500.0, 0.0, 1.0)
		FxLight.hold(Vector2(_train_x + NOSE + 150.0, _rail_y() - 60.0), LAMP_WARM, 1.5 if not towing else 0.9, 520.0, 80.0)
	if at > 0.0:
		FxLight.hold(Vector2(stage.view_x().x + 20.0, _rail_y() - 74.0), LAMP_WARM, 1.5 * at, 320.0 + 560.0 * at, 90.0)
	if at > 0.0 or _near > 0.0:
		_beam.queue_redraw()
	_near = at
	if towing or _grind.visible:
		_grind.visible = towing
		_grind.queue_redraw()

# 터널 속에서 다가오는 전조등. 화면의 왼쪽 끝에서 비치고, 레일을 따라 길게 번진다.
func _draw_beam(ci: Node2D) -> void:
	if _near <= 0.0:
		return
	var x: float = stage.view_x().x
	var y: float = _rail_y()
	var c := Color(LAMP_WARM.r, LAMP_WARM.g, LAMP_WARM.b)
	Fx.haze(ci, Vector2(x - 90.0, y - 62.0), Vector2(x + 160.0 + 560.0 * _near, y - 44.0), 56.0 + 30.0 * _near, Color(c.r, c.g, c.b, 0.26 * _near), Color(c.r, c.g, c.b, 0.0), 52.0)
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(x - 20.0, y - 60.0), Vector2(210.0, 130.0) * (0.4 + 0.6 * _near), Color(c.r, c.g, c.b, 0.55 * _near))
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(x + 60.0 + 260.0 * _near, y - 3.0), Vector2(180.0 + 420.0 * _near, 9.0), Color(c.r, c.g, c.b, 0.70 * _near))

# 끌려가는 보스가 레일에 갈리는 자리. 뒤로 길게 불꼬리가 흐른다.
func _draw_grind(ci: Node2D) -> void:
	if not towing:
		return
	var at: Vector2 = stage.boss.shown_at() + Vector2(-8.0, 62.0)
	Fx.shape(ci, FxRecipes.K_GLOW, at, Vector2(120.0, 44.0), Color(1.0, 0.58, 0.22, 0.85))
	Fx.shape(ci, FxRecipes.K_CORE, at, Vector2(22.0, 9.0), Color(1.0, 0.92, 0.70, 1.0))
	for i in 5:
		var long: float = 90.0 + 34.0 * float((i * 3) % 5)
		Fx.shape(ci, FxRecipes.K_STREAK, at + Vector2(-long, -3.0 - 5.0 * float(i)), Vector2(long, 3.4), Color(1.0, 0.70 - 0.06 * float(i), 0.30, 0.85 - 0.12 * float(i)))
	Fx.shape(ci, FxRecipes.K_GLOW, at + Vector2(-34.0, -66.0), Vector2(54.0, 54.0), Color(1.0, 0.66, 0.30, 0.55))

# 본편의 열차 뒤에 짐차를 더 잇는다.
func _build_car() -> void:
	super()
	for i in PAIRS:
		var pair: BakedProp = BakedProp.make("train", "train_pair", _couple_pair, TRAIN_H, Rect2(-300.0, -150.0, 400.0, 170.0))
		if pair == null:
			return
		pair.position.x = -PAIR * float(i + 1)
		_car.add_child(pair.dim(0.52))

func _couple_pair(p: MachinePainter) -> void:
	p.shade(Vector2(-94.0, 0.5), 178.0, 7.0, 0.85)
	for x: float in [-93.0, 76.5]:
		p.put("joint", 0, Vector2(x, 0.0), -2.0)
	for x: float in [-226.0, -130.0, -56.0, 40.0]:
		p.put("bogie", 0, Vector2(x, 0.0), 0.0)
	p.put("wagon_a", 0, Vector2(-178.0, 0.0), 1.0, 0.0, true)
	p.put("wagon_b", 0, Vector2(-8.0, 0.0), 1.0, 0.0, true)

func _draw_car_light(ci: Node2D) -> void:
	var c := LAMP_WARM
	for i in 7:                            # 맨 뒤로 흐르는 줄기
		var long: float = 190.0 + 60.0 * float((i * 5) % 4)
		var warm: bool = i == 2 or i == 5
		Fx.shape(ci, FxRecipes.K_STREAK, Vector2(-NOSE - TAIL - long + 40.0, -118.0 + 16.0 * float(i)), Vector2(long, 2.6 if warm else 5.0),
			Color(1.0, 0.80, 0.44, 0.40) if warm else Color(0.52, 0.60, 0.74, 0.26))
	for i in PAIRS + 1:                    # 짐차마다 달린 옆 표시등
		for wx: float in [-NOSE + 82.0, -NOSE + 252.0]:
			Fx.shape(ci, FxRecipes.K_GLOW, Vector2(wx - PAIR * float(i), -31.0 if wx < -100.0 else -52.0), Vector2(40.0, 24.0), Color(1.0, 0.72, 0.34, 0.60))
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(NOSE + 190.0, -52.0), Vector2(230.0, 74.0), Color(c.r, c.g, c.b, 0.42))
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(NOSE + 170.0, -3.0), Vector2(290.0, 20.0), Color(c.r, c.g, c.b, 0.60))
	for lamp: Vector2 in [Vector2(NOSE - 6.0, -47.0), Vector2(NOSE - 28.0, -88.0)]:
		Fx.shape(ci, FxRecipes.K_GLOW, lamp, Vector2(44.0, 44.0), Color(c.r, c.g, c.b, 0.55))
		Fx.shape(ci, FxRecipes.K_CORE, lamp, Vector2(6.0, 6.0), Color(c.r, c.g, c.b, 1.0))
