class_name FinalHand
extends AnimatableBody2D

# 옛 VEIL 의 손 하나. 원점은 손바닥 아래의 한가운데라, 바닥을 짚었을 때 원점의 y 가 그 바닥의 높이다.
# back 은 요원의 줄에서 뒤로 물러난 깊이다. 뒤에 있는 손은 총알이 지나가고, 줄에 나온 손은 언제나 맞는다.
# 바닥을 짚은 손은 단단하다. 손등에 올라설 수 있고, 손이 올라갈 때 함께 올라간다.
#
#   내려치기  CHASE 따라다닌다 → LOCK 멈췄다가 떨어진다 → PLANT 짚고 있다 → LIFT 올라간다
#   쓸기     WIND 한쪽 끝에서 모은다 → SWEEP 바닥을 가로지른다
#   실 튕기기  SPAN 흐린 줄을 건다 → 탄다
#   장치     TUG 실을 당긴다 → HOLD 쥐고 있다. 매듭이 끊기면 REACH 되찾으러 뻗는다 → GRIP 쥔다 → STRUCK 장치에 맞는다 → BROKEN

#   몸짓      OPEN 손바닥을 펴 보인다, 첫인사다      COVER 금이 간 얼굴을 가린다

enum Act { HOVER, TUG, HOLD, CHASE, LOCK, PLANT, LIFT, WIND, SWEEP, SPAN, REACH, GRIP, STRUCK, BROKEN, MEND, AWAY, OPEN, COVER, DROP }

const WIDE: float = 110.0
const TALL: float = 64.0
const DEEP: float = 150.0                # 쉬는 자리의 깊이
const HOME: Vector2 = Vector2(250.0, 318.0)      # 방의 가운데에서 벌어진 만큼, 높이
const LIMP: Vector2 = Vector2(310.0, 268.0)      # 부러져 매달린 자리

const TUG_T: float = 0.5
const CHASE_T: float = 0.6
const LOCK_T: Array[float] = [0.60, 0.50]        # 장마다 멈춘 손이 바닥에 닿기까지. 사람이 보고 비킬 수 있는 시간이다(반응 0.26초에 걸어서 0.2초)
const FALL_T: float = 0.14               # 그 끝에 실제로 떨어지는 시간
const OVER: float = 230.0                # 내려치기 전에 떠 있는 높이
const LIFT_T: float = 0.35
const WIND_T: float = 0.7
const RUN: float = 900.0
const SWEEP_TALL: float = 70.0
const DIM_T: float = 0.65                # 실이 흐리게 보이는 시간
const BURN_T: float = 0.3
const SETTLE_T: float = 0.35             # 실을 걸 자리로 가는 시간
const REACH_T: float = 0.7
const MEND_T: float = 0.8

var stage: FinalStage = null
var boss: FinalBoss = null
var way: int = -1                        # -1 은 왼손, 1 은 오른손
var act: int = Act.HOVER
var t: float = 0.0
var back: float = DEEP
var broken: bool = false
var flinch: float = 0.0                  # 맞은 떨림(0~1)
var work: FinalWork = null               # 실로 쥐고 있는 장치
var spot: Vector2 = Vector2.ZERO         # 내려칠 자리
var stay: float = 1.0                    # 짚고 있는 시간
var line: Vector3 = Vector3.ZERO         # 실로 칠 줄. 왼쪽 끝, 오른쪽 끝, 높이
var run: int = 1                         # 쓸 때 가로지르는 쪽
var leads: bool = false                  # 두 손이 함께 실을 걸 때 줄을 맡은 쪽
var burnt: bool = false
var rang: bool = false                   # 케이블을 당기는 소리를 이미 냈는가
var _from: Vector2 = Vector2.ZERO
var _deep_from: float = 0.0
var _struck: bool = false
var _aim: Vector2 = Vector2.ZERO         # 내려치기 전에 떠 있으려는 자리
var _sunk: float = 1.0                   # 되찾으려는 집게가 지붕 위(0)에서 바닥(1)까지 내려간 정도
var _box: CollisionShape2D = null
var _vel: Vector2 = Vector2.ZERO
var arm: CraneArm = null                 # 그림. 정비 팔이 집게의 자리를 따라온다. 그림이 오지 않았으면 네모로 그린다

static func of(s: FinalStage, b: FinalBoss, which: int) -> FinalHand:
	var h := FinalHand.new()
	h.stage = s
	h.boss = b
	h.way = which
	h.sync_to_physics = false
	h.collision_layer = 0
	h.collision_mask = 0
	h._box = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(WIDE, TALL)
	h._box.shape = r
	h._box.position = Vector2(0.0, -TALL * 0.5)
	h.add_child(h._box)
	h.global_position = h.home()
	h.z_index = 1
	return h

func home() -> Vector2:
	var u: float = stage.clock() * 1.1 + float(way)
	return Vector2(640.0 + HOME.x * float(way) + 14.0 * sin(u), HOME.y + 10.0 * sin(u * 1.7))

func palm() -> Vector2:
	return global_position + Vector2(0.0, -TALL * 0.5)

func body() -> Rect2:
	var tall: float = SWEEP_TALL if act in [Act.WIND, Act.SWEEP] else TALL
	return Rect2(global_position.x - WIDE * 0.5, global_position.y - tall, WIDE, tall)

# 새 일을 시킬 수 있는가.
func idle() -> bool:
	return act == Act.HOVER and not broken

func resting() -> bool:
	return act in [Act.HOVER, Act.BROKEN, Act.AWAY]

func _to(next: int) -> void:
	act = next
	t = 0.0
	_from = global_position
	_deep_from = back
	_struck = false

# 집게가 선로에 내려와 있거나 곧 내려오는가.
func low() -> bool:
	if act == Act.LOCK:
		return spot.y > FinalTrain.ROOF
	return visible and back < 40.0 and global_position.y > FinalTrain.ROOF + 2.0

# ─── 시키는 일 ───

func slam(plant: float) -> void:
	stay = plant
	_to(Act.CHASE)
	_aim.x = clampf(stage.feet().x, 96.0, 1184.0)
	_aim.y = stage.hover_over(_aim.x)
	SfxPlayer.play_at("arm_run", global_position, 0.0, 1.0, "boss_windup")      # 팔이 멎는 0.6초(CHASE_T)에 이 소리도 멎고 걸쇠가 물린다

# 바닥을 쓴다. going 은 가로지르는 쪽이다. 요원에게서 먼 끝에서 시작해야 보고 뛸 틈이 있다.
func sweep(going: int) -> void:
	run = going
	_to(Act.WIND)
	SfxPlayer.play_at("arm_run", global_position, 3.0, 0.88, "boss_windup")     # 방의 끝까지 0.7초(WIND_T) 동안 달린다

func span(to: Vector3, first: bool) -> void:
	line = to
	leads = first
	burnt = false
	rang = false
	_to(Act.SPAN)

func tug(w: FinalWork, hits: int) -> void:
	work = w
	_to(Act.TUG)
	w.pull(self, way, hits)
	SfxPlayer.play_at("thread_tug", global_position, 0.0, 1.0, "boss_windup")

# 장치를 놓았다.
func slack() -> void:
	work = null
	if act in [Act.TUG, Act.HOLD]:
		_to(Act.HOVER)

# 매듭이 끊겼다. 실이 튕겨 돌아오고, 장치를 되찾으러 뻗는다.
func recoil() -> void:
	_to(Act.REACH)
	_sunk = 0.0 if stage.track_busy() else 1.0

# 장치에 맞아 부러졌다.
func wreck() -> void:
	broken = true
	work = null
	_to(Act.STRUCK)
	_open(false, false)

func drag(v: Vector2) -> void:
	_vel = v

func mend() -> void:
	broken = false
	_to(Act.MEND)

# 싸움이 멎었다. 하던 일을 놓고 뒤로 물러난다.
func away() -> void:
	work = null
	_open(false, false)
	_to(Act.AWAY)

func back_to_work() -> void:
	broken = false
	_to(Act.HOVER)

# 두 손바닥을 펴 보인다. 첫마디와 함께 하는 인사이고, 이어서 손끝마다 실이 뻗는다.
func welcome() -> void:
	_to(Act.OPEN)

# 금이 간 얼굴을 가린다. 놓으면 back_to_work 로 돌아온다.
func cover() -> void:
	broken = false
	_to(Act.COVER)

# 매달고 있던 실이 끊겨 바닥으로 떨어져 깨진다. 둘째 장의 끝이고, 그 뒤로는 손이 없다.
func let_drop() -> void:
	work = null
	_open(false, false)
	_to(Act.DROP)

# ─── 맞고 딛는 몸 ───

func _open(hit: bool, solid: bool) -> void:
	var want: int = (4 if hit else 0) | (1 if solid else 0)
	if collision_layer != want:
		collision_layer = want
	if hit and not is_in_group("boss_hittable"):
		add_to_group("boss_hittable")
	elif not hit and is_in_group("boss_hittable"):
		remove_from_group("boss_hittable")

func take_damage(amount: int, _from_dir: int = 0) -> void:
	flinch = 1.0
	boss.hurt(amount, palm(), false)

# ─── 매 프레임 ───

func _physics_process(delta: float) -> void:
	if stage.falling:
		return
	t += delta
	flinch = maxf(0.0, flinch - delta * 6.0)
	match act:
		Act.HOVER:
			_fly(home(), 4.5, delta)
			_sink(DEEP, 380.0, delta)
		Act.TUG:
			_tug()
			_sink(DEEP, 380.0, delta)
		Act.HOLD:
			_sink(DEEP, 380.0, delta)
			var at: Vector2 = home() + Vector2(26.0 * float(way), 22.0 + 3.0 * sin(t * 31.0))
			_fly(at, 9.0, delta)
		Act.CHASE:
			_chase(delta)
		Act.LOCK:
			_lock()
		Act.PLANT:
			_open(true, _clear())
			if t >= stay:
				_to(Act.LIFT)
		Act.LIFT:
			_lift()
		Act.WIND:
			_wind()
		Act.SWEEP:
			_run_over(delta)
		Act.SPAN:
			_string()
		Act.REACH:
			_reach(delta)
		Act.GRIP:
			_open(true, false)
		Act.STRUCK:
			_vel = _vel.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * delta))
			global_position += _vel * delta
			if t >= 0.45:
				_vel = Vector2.ZERO
				_to(Act.BROKEN)
		Act.BROKEN:
			var u: float = stage.clock() * 1.6 + float(way)
			_fly(Vector2(640.0 + LIMP.x * float(way) + 16.0 * sin(u), LIMP.y + 60.0 * exp(-t * 2.0)), 3.2, delta)
			_sink(DEEP * 0.8, 300.0, delta)
		Act.MEND:
			_fly(home(), 6.0, delta)
			_sink(DEEP, 380.0, delta)
			if t >= MEND_T:
				_to(Act.HOVER)
		Act.AWAY:
			_fly(Vector2(640.0 + 300.0 * float(way), 200.0), 14.0 if stage.train.running and low() else 4.0, delta)
			_sink(240.0, 380.0, delta)
		Act.OPEN:
			_fly(Vector2(640.0 + 205.0 * float(way), 330.0 + 6.0 * sin(stage.clock() * 1.3 + float(way))), 4.0, delta)
			_sink(90.0, 260.0, delta)
		Act.COVER:
			_fly(boss.head.global_position + Vector2(34.0 * float(way), 38.0), 14.0 if stage.train.running and low() else 7.0, delta)
			_sink(boss.head.back - 40.0, 520.0, delta)
		Act.DROP:
			if visible:
				_plunge()

func _plunge() -> void:
	var u: float = clampf(t / 0.42, 0.0, 1.0)
	global_position = Vector2(_from.x, lerpf(_from.y, FinalStage.FLOOR, u * u))
	if u < 1.0:
		return
	visible = false
	var at: Vector2 = Depth.seen(palm(), back, Vector2(640.0, 170.0))
	Fx.shards(stage.host, at, Color(0.90, 0.90, 0.94) if arm == null else Color(0.36, 0.38, 0.41), 1.9, 24.0)
	Fx.land_dust(stage.host, Vector2(at.x, FinalStage.FLOOR), 1.0)
	SfxPlayer.play_at("hand_break", at, -6.0, 0.9)      # 바로 뒤에 배선 고리가 끊긴다. 크면 그 소리를 덮는다
	stage.quake(8.0, 0.25)

func _fly(to: Vector2, k: float, delta: float) -> void:
	global_position = global_position.lerp(to, 1.0 - exp(-k * delta))

func _sink(to: float, rate: float, delta: float) -> void:
	back = move_toward(back, to, rate * delta)

# 처음 자리에서 to 까지 secs 초 동안 부드럽게 옮긴다.
func _glide(to: Vector2, deep: float, secs: float) -> float:
	var u: float = clampf(t / secs, 0.0, 1.0)
	var k: float = smoothstep(0.0, 1.0, u)
	global_position = _from.lerp(to, k)
	back = lerpf(_deep_from, deep, k)
	return u

# 요원이 손의 몸과 겹쳐 있지 않은가. 겹친 채로 단단해지면 요원이 튕겨 나간다.
func _clear() -> bool:
	return collision_layer & 1 == 1 or not stage.frame().grow(1.0).intersects(body())

func _tug() -> void:
	# 손을 들었다가 확 잡아챈다. 경고는 이 몸짓에서 시작한다.
	var u: float = clampf(t / TUG_T, 0.0, 1.0)
	var up: float = sin(minf(u / 0.45, 1.0) * PI * 0.5) - smoothstep(0.45, 0.72, u) * 1.55
	global_position = _from.lerp(home(), u) + Vector2(20.0 * float(way) * u, -46.0 * up)
	if u >= 1.0:
		_to(Act.HOLD)

# ─── 내려치기 ───

func _chase(delta: float) -> void:
	var p: Player = stage.agent()
	var x: float = _beside(clampf(p.global_position.x + p.velocity.x * 0.12, 96.0, 1184.0))
	if stage.open_over(x):                    # 요원이 추나 발판 밑으로 숨으면 더 따라가지 못한다
		_aim = Vector2(x, stage.hover_over(x))
	_fly(_aim, 10.0, delta)
	_sink(0.0, 330.0, delta)
	spot = Vector2(global_position.x, stage.land_under(global_position.x, global_position.y))
	if t >= CHASE_T and _beside(spot.x) == spot.x and not (spot.y > FinalTrain.ROOF and stage.train.due(spot.x, WIDE * 0.5 + 10.0)):      # 다른 팔이 비키고 열차가 다 지나갈 때까지 위에서 따라다닌다
		_to(Act.LOCK)
		SfxPlayer.play_at("light_clunk", spot, 0.0, 1.35, "boss_lock")

# 다른 팔이 이미 내려와 있으면 그 옆으로 비켜 내려친다.
func _beside(x: float) -> float:
	for h in boss.hands:
		if h == self or h.back > 40.0 or not h.act in [Act.LOCK, Act.PLANT, Act.LIFT, Act.GRIP]:
			continue
		var off: float = x - h.global_position.x
		if absf(off) < WIDE + 4.0:
			var to: float = h.global_position.x + (WIDE + 4.0) * (1.0 if off >= 0.0 else -1.0)
			return to if to >= 96.0 and to <= 1184.0 else 2.0 * h.global_position.x - to
	return x

# 멈춘 손이 바닥에 닿기까지.
static func lock_t() -> float:
	return LOCK_T[mini(FinalRun.chapter, LOCK_T.size() - 1)]

func _lock() -> void:
	back = 0.0
	var held: float = lock_t() - FALL_T
	if t < held:
		global_position = _from + Vector2(0.0, -24.0 * sin(clampf(t / held, 0.0, 1.0) * PI * 0.5))
		return
	var u: float = clampf((t - held) / FALL_T, 0.0, 1.0)
	global_position = Vector2(_from.x, lerpf(_from.y - 24.0, spot.y, u * u))
	if not _struck and stage.frame().intersects(body()):
		_struck = stage.strike(Vector2(330.0 * signf(stage.feet().x - spot.x + 0.01), -210.0), 0.22, true)
	if u >= 1.0:
		_to(Act.PLANT)
		stage.shove(body())
		SfxPlayer.play_at("hand_slam", spot, 0.0, 1.0, "boss_slam")
		Fx.shockwave(stage.host, spot, 74.0, Color(1.0, 0.72, 0.55))
		Fx.land_dust(stage.host, spot, 1.0)
		stage.quake(7.0, 0.24)

func _lift() -> void:
	var u: float = clampf(t / LIFT_T, 0.0, 1.0)
	global_position = _from + Vector2(0.0, -150.0 * u * u)
	if u >= 1.0:
		_open(false, false)
		_to(Act.HOVER)

# ─── 쓸기 ───

func _wind() -> void:
	var x: float = 52.0 if run > 0 else 1228.0
	var u: float = clampf(t / WIND_T, 0.0, 1.0)
	_glide(Vector2(x, FinalStage.FLOOR), 0.0, WIND_T * 0.62)
	if u > 0.62:                              # 뒤로 한 번 젖힌다
		global_position.x = x - 26.0 * float(run) * sin((u - 0.62) / 0.38 * PI * 0.5)
	if u >= 1.0 and not stage.track_blocked(self):      # 내려온 추나 바닥을 짚은 다른 팔이 비킬 때까지 젖힌 채로 기다린다
		_to(Act.SWEEP)
		SfxPlayer.play_at("arm_sweep", global_position, 0.0, 1.0, "boss_dash")

func _run_over(delta: float) -> void:
	_open(true, false)
	global_position.x += RUN * float(run) * delta
	if not _struck and stage.frame().intersects(body().grow_individual(-8.0, -14.0, -8.0, 0.0)):      # 손끝을 스친 만큼은 봐준다
		_struck = stage.strike(Vector2(420.0 * float(run), -300.0), 0.25, true)
	if (run > 0 and global_position.x > 1250.0) or (run < 0 and global_position.x < 30.0):
		_open(false, false)
		_to(Act.HOVER)

# ─── 실 튕기기 ───

# 줄이 흐리게 보이는 정도(0~1)와 타는 정도(0~1).
func string_k() -> Vector2:
	if act != Act.SPAN or t < SETTLE_T:
		return Vector2.ZERO
	var u: float = t - SETTLE_T
	return Vector2(clampf(u / 0.15, 0.0, 1.0), 1.0 if u >= DIM_T and u < DIM_T + BURN_T else 0.0)

func _string() -> void:
	var x: float = (line.x + 56.0) if way < 0 else (line.y - 56.0)
	if t < SETTLE_T:
		_glide(Vector2(x, line.z + TALL * 0.5), 0.0, SETTLE_T)
		return
	_open(true, false)
	var u: float = t - SETTLE_T
	if leads and not rang:
		rang = true
		SfxPlayer.play("thread_line", 0.0, 1.0, "boss_windup")
	if u >= DIM_T and not burnt:
		burnt = true
		if leads:
			SfxPlayer.play("thread_burn")
			stage.quake(3.0, 0.2)
	if leads and u >= DIM_T and u < DIM_T + BURN_T and not _struck:
		var r: Rect2 = stage.frame()
		if line.z > r.position.y + 4.0 and line.z < r.end.y - 2.0 and r.end.x > line.x and r.position.x < line.y:
			_struck = stage.strike(Vector2(160.0 * float(-stage.agent().facing), -300.0), 0.2, true)
	if u >= DIM_T + BURN_T + 0.12:
		_open(false, false)
		_to(Act.HOVER)

# ─── 네모로 그린 모습 ───

func _ready() -> void:
	if CraneArm.able():
		arm = CraneArm.of(self)
		stage.host.add_child(arm)

func _process(_delta: float) -> void:
	if arm == null:
		queue_redraw()

func _draw() -> void:
	if arm != null:
		return
	var eye := Vector2(640.0, 170.0)
	var k: float = 1.0 - Depth.pull(back)
	draw_set_transform(Depth.seen(global_position, back, eye) - global_position, (0.5 * float(way) if broken else 0.0), Vector2(k, k))
	var far: float = clampf(back / DEEP, 0.0, 1.0)
	var col: Color = Color(0.90, 0.88, 0.92).lerp(Color(0.40, 0.36, 0.50), far).lerp(Color(1.0, 1.0, 1.0), flinch * 0.7)
	draw_rect(Rect2(-WIDE * 0.42, -TALL, WIDE * 0.84, TALL * 0.62), col)
	for i in 4:
		draw_rect(Rect2(-WIDE * 0.5 + 29.0 * float(i), -TALL * 0.42, 22.0, TALL * 0.42), col.darkened(0.12 * float(i % 2)))
	draw_line(Vector2(0.0, -TALL), Vector2(0.0, -TALL - 60.0), Color(0.25, 0.20, 0.34), 14.0)

# ─── 되찾기 ───

func _reach(delta: float) -> void:
	if t < 0.22:                              # 끊긴 실이 손을 튕긴다
		global_position = _from + Vector2(34.0 * float(way), -30.0) * sin(t / 0.22 * PI)
		return
	_open(true, false)
	var u: float = clampf((t - 0.22) / REACH_T, 0.0, 1.0)
	var k: float = smoothstep(0.0, 1.0, u)
	var to: Vector2 = work.grab()
	if to.y > FinalTrain.ROOF:                # 바닥에서 쥐어야 하는 장치다. 열차가 오가는 동안 지붕 위에서 기다렸다가 내려간다
		_sunk = move_toward(_sunk, 0.0 if stage.track_busy() else 1.0, delta / 0.16)
		to.y = lerpf(FinalTrain.ROOF - 14.0, to.y, _sunk * _sunk)
	else:
		_sunk = 1.0
	global_position = _from.lerp(to, k) + Vector2(0.0, -70.0 * sin(k * PI))
	back = lerpf(_deep_from, 0.0, minf(k * 1.6, 1.0))
	if u >= 1.0 and _sunk >= 1.0:
		_to(Act.GRIP)
		SfxPlayer.play_at("plate_step_active", global_position, 0.0, 0.8)
