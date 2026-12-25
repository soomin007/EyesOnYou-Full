class_name DrillBoss
extends BossSentinel

# 지나온 방들이 부수는 SENTINEL. 겉모습과 소리는 본편의 것을 쓰고, 움직임과 판정만 여기서 따로 정한다.
# 방마다의 장치와 진행은 DrillStage 를 물려받은 방의 스크립트가 맡는다.
#
# 규칙은 하나다. 보스는 언제나 요원이 있는 곳으로 곧장 온다.
#   DROP    천장을 부수고 내려온다
#   COME    요원의 곁으로 날아온다. 요원이 숨었으면 숨은 곳의 앞으로 온다(DrillStage.peek_at)
#   TRACK   붉은 고리가 요원의 발밑을 따라다닌다
#   LOCK    고리가 딱 잠긴다. 곧바로 그 자리에 내려친다
#   STUCK   바닥에 박혀 있다. 쏘기 좋은 때다
#   PEEK    숨은 요원을 들여다본다. 오래 두면 고리가 뜨고 그 속까지 내려친다
#   HELD    장치에 걸렸다. 몸은 방이 움직이고, 총알이 두 배로 박힌다
#   FLEE    갑옷 한 겹을 잃고 천장으로 달아난다
#   LAST    알맹이까지 다했다. 요원을 끌어안고 터지려고 쫓아온다

enum Act { WAIT, DROP, COME, TRACK, LOCK, STUCK, PEEK, HELD, FLEE, GONE, LAST }

const TRACK_T: float = 0.45              # 고리가 따라다니는 시간
const LOCK_T: float = 0.32               # 고리가 잠긴 뒤 내려칠 때까지
const DIVE_T: float = 0.16               # 그 가운데 떨어지는 시간
const STUCK_T: float = 0.90
const PULL_T: float = 0.22               # 요원이 숨으면 박힌 몸을 이만큼 만에 뽑는다
const PEEK_T: float = 1.50               # 들여다보다가 고리가 잠길 때까지
const REST_T: float = 0.12               # 한 번 치고 다음 고리를 띄우기까지 적어도 두는 틈
# 맞는 몸의 너비와 높이. 부딪히는 자리, 충격이 닿는 자리, 떠다니는 높이가 모두 여기서 나온다. 새 몸을 씌우면 이 한 줄을 고친다.
const BODY: Vector2 = Vector2(95.0, 68.0)
const RING: float = BODY.x * 0.5 + 38.5  # 충격이 닿는 반지름. 붉은 고리의 크기와 같다
const HULL: float = BODY.x * 0.5 + 12.5  # 떨어지는 몸에 부딪히는 거리
const SINK: float = 42.0                 # 바닥에 박혔을 때 가운데가 바닥에서 떠 있는 높이
const SIDE: float = 185.0                # 요원의 옆으로 이만큼 떨어져 다가온다. 머리 위에 붙으면 총알이 닿지 않는다
const OVER: float = BODY.y * 0.5 + 104.0 # 그때 요원의 발밑에서 이만큼 높다. 뛰면서 쏘면 맞는다
const LOW: float = BODY.y * 0.5 + 32.0   # 발판 밑에서는 이 높이까지 낮춘다. 서서 쏘아도 맞는다
const FLY: float = 820.0
const CHASE: float = 8.0                 # 고리가 요원의 발을 따라붙는 빠르기. 달리는 요원에게는 한 걸음쯤 처진다
const COMBO: int = 3                     # 갑옷을 다 잃은 다음에는 이만큼 잇달아 내려친다(fury)
const COMBO_T: float = 0.36              # 그때 고리가 따라다니는 시간
const SPENT_T: float = 1.2               # 다 내려친 뒤에 박혀 있는 시간
const LAST_T: float = 3.0                # 터지려고 쫓아오는 시간
const HOLD_T: float = 0.45               # 그 끝에 멈춰 서서 터지기까지
const HUG: float = 335.0                 # 쫓아오는 빠르기. 달리는 요원보다 빠르고, 대시하는 요원보다 느리다
const BLAST: float = 215.0               # 터지는 반지름
const OPEN_MUL: int = 2                  # 장치에 붙들려 있을 때 맞으면
const SNEAK_MUL: int = 4                 # 불이 꺼진 방에서 아무것도 모르고 있을 때 맞은 첫 발
const PROWL: float = 215.0               # 등불을 비추며 요원 쪽으로 훑어 오는 빠르기. 달리는 요원보다 조금 느리다
const RUSH: float = 560.0                # 총소리가 난 자리로 가는 빠르기
const HOVER: float = 214.0               # 그때 바닥에서 떠 있는 높이
const STOOP: float = 130.0               # 요원이 발판 밑에 있으면 이 높이까지 낮춰서 발판 밑을 비춘다

var stage: DrillStage = null
var rig: DrillRig = null
var act: int = Act.WAIT
var act_t: float = 0.0                   # 지금 하는 일이 끝날 때까지 남은 시간
var spot: Vector2 = Vector2.ZERO         # 붉은 고리가 놓인 자리(바닥 위)
var _side: float = 1.0
var _from: Vector2 = Vector2.ZERO
var _span: float = 1.0
var _ring: DrillRing = null
var fury: bool = false                   # 갑옷을 다 잃고 빨라졌다
var _combo: int = 0                      # 이번에 잇달아 내려친 수
var _circle: DrillCircle = null
var tight: bool = false                  # 좁은 틈을 지나거나 닫힌 문을 들이받는 중이다. 팔을 접는다
var _struck: bool = false                # 이번에 떨어지는 몸에 이미 맞았는가
var _pads: Array[Vector3] = []           # 방의 발판. 왼쪽 끝, 오른쪽 끝, 윗면
var blind: bool = false                  # 불이 꺼졌다. 배에 켠 등불이 닿는 곳만 본다
var heard: Vector2 = Vector2.INF         # 총소리가 난 자리
var lamp: float = 0.0                    # 등불의 밝기(0~1). 그림은 DecoyLamp 가 이 값들을 읽어 그린다
var lamp_floor: float = 0.0
var lamp_half: float = 60.0
var _spit: float = 0.0
var _was: Vector2 = Vector2.INF          # 지난 물리 프레임의 자리

func _ready() -> void:
	super()
	max_hp = DrillRun.TOUGH
	hp = DrillRun.hp
	rig = DrillRig.new()
	if DrillRig.able():
		visual.free()
		visual = rig.mount(self, "sentinel")
	else:                                  # 웹에서 새 몸의 그림이 끝내 오지 않았다. 본편이 씌워 준 예전 몸으로 싸운다
		rig.set_process(false)
		add_child(rig)
	phase = rig.wear(broken())
	for c in get_children():
		if c is CollisionShape2D:
			((c as CollisionShape2D).shape as RectangleShape2D).size = BODY

# 화면에 그려지는 자리. 엔진은 지난 두 물리 프레임 사이 어딘가에 몸을 그리므로, 몸에 붙는 빛도 여기에 맞춘다.
func shown_at() -> Vector2:
	return _was.lerp(global_position, Engine.get_physics_interpolation_fraction()) if _was != Vector2.INF else global_position

# 몇 번 부서졌는가(0~4). 부서진 정도를 묻는 곳은 모두 여기로 온다.
func broken() -> int:
	return DrillRun.PLATES - DrillRun.plates_at(hp)

# VEIL 은 덮치려는 적의 윤곽을 주황으로 긋는다(VeilSight).
func veil_is_telegraphing() -> bool:
	return act == Act.LOCK

func _physics_process(delta: float) -> void:
	var p := stage.host.player as Player
	_was = global_position
	if dead or not is_instance_valid(p):
		return
	if stage.falling:
		velocity = Vector2.ZERO
		return
	act_t -= delta
	_shine(delta)
	stall_t = maxf(act_t, 0.05) if act == Act.HELD else 0.0
	match act:
		Act.DROP:
			_drop()
		Act.COME:
			_come(p, delta)
		Act.TRACK:
			_track(p, delta)
		Act.LOCK:
			_lock(p, delta)
		Act.PEEK:
			_peek(p, delta)
		Act.STUCK:
			velocity = Vector2.ZERO
			if act_t > PULL_T and stage.peek_at(p) != Vector2.INF:
				act_t = PULL_T             # 요원이 숨는 것을 보면 서둘러 몸을 뺀다
			if act_t <= 0.0:
				_come_again()
		Act.HELD:
			velocity = Vector2.ZERO
			if act_t <= 0.0:
				stage.on_free()
		Act.LAST:
			_hug(p, delta)
		Act.FLEE:
			velocity.y = maxf(velocity.y - 3600.0 * delta, -1500.0)
			move_and_slide()
			if global_position.y < stage.sky() - 120.0:
				vanish()
	_leak(delta)

# ─── 다가오기 ───

func _come(p: Player, delta: float) -> void:
	_sweep_state = 0
	if blind:
		if spots(p) and not GameState.is_dead():
			_aim_at(p)
		else:
			_seek(p, delta)
		return
	var hole: Vector2 = stage.peek_at(p)
	if hole != Vector2.INF:
		_fly(hole, FLY, delta)
		if global_position.distance_to(hole) < 18.0:
			act = Act.PEEK
			act_t = PEEK_T
		return
	var way: Vector3 = stage.via(p)
	tight = way != Vector3.INF
	if tight:
		_fly(Vector2(way.x, way.y), way.z, delta)
		return
	var goal: Vector2 = _beside(p)
	_fly(goal, FLY * (1.3 if fury else 1.0), delta)
	var gap: Vector2 = (goal - global_position).abs()
	if act_t <= 0.0 and gap.x < 90.0 and gap.y < 70.0 and not stage.high() and not GameState.is_dead():
		_aim_at(p)

# 요원을 겨눈다. 붉은 고리가 요원의 발밑에 뜬다.
func _aim_at(p: Player) -> void:
	act = Act.TRACK
	act_t = TRACK_T
	heard = Vector2.INF
	_draw_ring(p)

# ─── 불이 꺼진 방 ───

# 요원을 못 찾았다. 등불로 바닥을 비추며 요원 쪽으로 훑어 오고, 총소리가 나면 그 자리로 곧장 간다.
func _seek(p: Player, delta: float) -> void:
	var to: Vector2 = heard if heard != Vector2.INF else p.global_position
	var down: float = floor_under(to)
	var roofed: bool = floor_under(Vector2(to.x, down - HOVER)) < down - 20.0
	_fly(Vector2(to.x, down - (STOOP if roofed else HOVER)), RUSH if heard != Vector2.INF else PROWL, delta)
	if heard != Vector2.INF and absf(heard.x - global_position.x) < 26.0:
		heard = Vector2.INF

# 요원이 등불 속에 있는가.
func spots(p: Player) -> bool:
	var top: float = global_position.y + DrillRig.BELLY
	var at: Vector2 = p.global_position
	if lamp < 0.7 or at.y < top or at.y > lamp_floor + 6.0:
		return false
	return absf(at.x - global_position.x) <= lerpf(13.0, lamp_half, (at.y - top) / maxf(lamp_floor - top, 1.0)) + 6.0

func _shine(delta: float) -> void:
	var on: bool = blind and act in [Act.COME, Act.TRACK]
	lamp = move_toward(lamp, 1.0 if on else 0.0, delta / (0.22 if on else 0.06))
	lamp_floor = floor_under(global_position + Vector2(0.0, DrillRig.BELLY))
	lamp_half = clampf((lamp_floor - global_position.y - DrillRig.BELLY) * 0.57, 56.0, 110.0)

func _come_again() -> void:
	act = Act.COME
	act_t = REST_T
	_sweep_state = 0

func _track(p: Player, delta: float) -> void:
	_sweep_state = 5
	_follow(p, delta)
	_fly(_beside(p), FLY * 0.7, delta)
	if act_t <= 0.0:
		_shut_ring()

func _peek(p: Player, delta: float) -> void:
	var hole: Vector2 = stage.peek_at(p)
	if hole == Vector2.INF:
		_drop_ring()
		_come_again()
		return
	_sweep_state = 0 if _ring == null else 5
	_fly(hole, 420.0, delta)
	if act_t <= TRACK_T and _ring == null:
		_draw_ring(p)
	elif _ring != null:
		_follow(p, delta)
	if act_t <= 0.0:
		_shut_ring()

# 요원의 옆에서 기다릴 자리. 벽 쪽에 자리가 없으면 반대쪽으로 넘어가고, 머리 위에 발판이 있으면 그 밑으로 낮게 들어간다.
func _beside(p: Player) -> Vector2:
	var feet: Vector2 = p.global_position
	var gap: float = global_position.x - feet.x
	if absf(gap) > 30.0:
		_side = signf(gap)
	var room: Vector2 = stage.reach(p)
	var x: float = feet.x + _side * SIDE
	if x < room.x or x > room.y:
		x = clampf(feet.x - _side * SIDE, room.x, room.y)
	var down: float = floor_under(feet)
	var y: float = down - OVER
	for s in pads():
		if s.z > down - 20.0 or x + HULL < s.x or x - HULL > s.y or absf(y - s.z) > HULL + 18.0:
			continue
		y = s.z + HULL + 18.0 if down - LOW >= s.z + HULL + 16.0 else s.z - HULL - 22.0
	return Vector2(x, minf(y, stage.perch(down)))

func _fly(to: Vector2, top: float, delta: float) -> void:
	var want: Vector2 = ((to - global_position) * 6.5).limit_length(top)
	velocity = velocity.lerp(want, 1.0 - exp(-10.0 * delta))
	move_and_slide()

# ─── 내려치기 ───

func _draw_ring(p: Player) -> void:
	_drop_ring()
	spot = Vector2(p.global_position.x, floor_under(p.global_position))
	_ring = DrillRing.new()
	_ring.r = RING
	_ring.position = spot
	get_parent().add_child(_ring)
	SfxPlayer.play_at("boss_sweep", global_position, -10.0, 1.5, "boss_windup")

func _follow(p: Player, delta: float) -> void:
	var at: Vector2 = p.global_position
	spot.x = lerpf(spot.x, at.x, 1.0 - exp(-CHASE * delta))
	spot.y = floor_under(Vector2(spot.x, at.y))
	_ring.position = spot

func _drop_ring() -> void:
	if is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null

func _shut_ring() -> void:
	act = Act.LOCK
	act_t = LOCK_T
	_struck = false
	_from = global_position
	_ring.shut()
	SfxPlayer.play_at("light_clunk", spot, 2.0, 1.35, "boss_lock")

func _lock(p: Player, delta: float) -> void:
	_ring.k = clampf(1.0 - act_t / LOCK_T, 0.0, 1.0)
	var to := Vector2(spot.x, spot.y - SINK)
	if act_t > DIVE_T:                     # 뒤로 한 번 젖혔다가
		_sweep_state = 5
		var u: float = clampf((LOCK_T - act_t) / (LOCK_T - DIVE_T), 0.0, 1.0)
		global_position = _from + to.direction_to(_from) * 26.0 * sin(u * PI * 0.5)
		velocity = Vector2.ZERO
		return
	if _sweep_state != 6:                  # 곧장 떨어진다
		_sweep_state = 6
		_from = global_position
		SfxPlayer.play_at("boss_missile_launch", global_position, -5.0, 1.25, "boss_dash")
	var v: float = clampf(1.0 - act_t / DIVE_T, 0.0, 1.0)
	var next: Vector2 = _from.lerp(to, v * v)
	velocity = (next - global_position) / maxf(delta, 0.001)
	for s in pads():                       # 떨어지다가 발판을 뚫고 지나가면 불똥이 튄다
		if s.z > global_position.y and s.z <= next.y and s.z < spot.y - 4.0 and next.x > s.x and next.x < s.y:
			Fx.spark_shower(get_parent(), Vector2(next.x, s.z), 1.2)
	global_position = next
	if not _struck and (p.global_position + Vector2(0.0, -28.0)).distance_to(global_position) <= HULL:
		_struck = true
		p.take_hit(1, true)
	if act_t <= 0.0:
		_slam(p)

func _slam(p: Player) -> void:
	velocity = Vector2.ZERO
	_drop_ring()
	var hit: bool = p.global_position.distance_to(spot) <= RING
	if hit and not _struck:
		p.take_hit(1, true)
	_thud(spot)
	if stage.on_slam(spot, hit or _struck):
		return
	_combo += 1
	if fury and _combo < COMBO and not GameState.is_dead():
		_aim_at(p)
		act_t = COMBO_T
		return
	_sweep_state = 7
	act = Act.STUCK
	act_t = SPENT_T if fury else STUCK_T
	_combo = 0

func _thud(at: Vector2) -> void:
	SfxPlayer.play_at("bomb_explode", at, -5.0, 1.0, "boss_slam")
	Fx.shockwave(get_parent(), at, RING, Color(1.0, 0.40, 0.26))
	Fx.rubble(get_parent(), at, 1.1)
	Fx.impact(get_parent(), at + Vector2(0.0, -8.0), Vector2.UP, Fx.Mat.METAL, Color.WHITE, 1.8)
	stage.quake(8.0, 0.28)

# ─── 들어오고 나가기 ───

# 천장을 부수고 at 으로 떨어진다.
func drop_in(at: Vector2, secs: float) -> void:
	act = Act.DROP
	act_t = secs
	_span = secs
	spot = at
	_from = Vector2(at.x, stage.sky() - 90.0)
	global_position = _from
	reset_physics_interpolation()
	_sweep_state = 6

# 화면 밖의 from 에서 옆으로 뛰어든다. secs 초 뒤부터 요원을 노린다.
func burst_in(from: Vector2, push: Vector2, secs: float) -> void:
	global_position = from
	reset_physics_interpolation()
	velocity = push
	act = Act.COME
	act_t = secs

func _drop() -> void:
	var u: float = clampf(1.0 - act_t / _span, 0.0, 1.0)
	global_position = _from.lerp(Vector2(spot.x, spot.y - SINK), u * u)
	velocity = Vector2(0.0, 900.0)
	if act_t <= 0.0:
		velocity = Vector2.ZERO
		_thud(spot)
		stage.quake(15.0, 0.5)
		_sweep_state = 7
		act = Act.STUCK
		act_t = 0.45

# 천장으로 달아난다.
func flee() -> void:
	_drop_ring()
	_sweep_state = 0
	act = Act.FLEE
	velocity = Vector2(0.0, 260.0)
	SfxPlayer.play_at("boss_missile_launch", global_position, -2.0, 0.85, "boss_dash")

func vanish() -> void:
	_drop_ring()
	act = Act.GONE
	velocity = Vector2.ZERO
	visible = false
	collision_layer = 0

# ─── 체력 ───

func take_damage(amount: int, _from_dir: int = 0) -> void:
	if dead or stage.falling or act == Act.GONE:
		return
	if act == Act.LAST:                    # 다 부서진 몸은 총에 맞으면 밀린다
		_flash_hit()
		velocity += Vector2(150.0 * float(_from_dir), 0.0)
		return
	var open: bool = act == Act.HELD
	var sneak: bool = blind and act == Act.COME and heard == Vector2.INF
	if blind:
		heard = stage.host.player.global_position
	SfxPlayer.play_at("boss_hurt", global_position, 2.0 if open else 0.0, 1.22 if open else 1.0)
	_flash_hit()
	if open:
		Fx.impact(get_parent(), global_position + Vector2(0.0, -14.0), Vector2.UP, Fx.Mat.METAL, Color(1.0, 0.82, 0.55), 2.2)
	elif sneak:
		Fx.impact(get_parent(), global_position + Vector2(0.0, -10.0), Vector2.UP, Fx.Mat.METAL, Color(0.75, 0.92, 1.0), 1.7)
	_wound(amount * (OPEN_MUL if open else (SNEAK_MUL if sneak else 1)))
	if not open and not stage.done and hp <= stage.aim_hp:
		stage.on_worn()

# 방의 장치에 걸렸다. n 만큼 깎이고 secs 초 동안 움직이지 못한다.
func strike(n: int, secs: float) -> void:
	_drop_ring()
	_sweep_state = 0
	_combo = 0
	velocity = Vector2.ZERO
	act = Act.HELD
	act_t = secs
	_wound(n)

func _wound(n: int) -> void:
	var had: int = broken()
	hp = maxi(hp - n, stage.least())
	for i in range(had, broken()):
		_shed(i)
	if hp <= 0 and act != Act.LAST:
		_drop_ring()
		_sweep_state = 0
		act = Act.LAST
		act_t = LAST_T
		_circle = DrillCircle.new()
		_circle.boss = self
		get_parent().add_child(_circle)
		stage.on_last()

# 요원을 끌어안으려고 쫓아온다. 방향을 빨리 바꾸지 못하므로 스쳐 지나가면 벌어진다.
func _hug(p: Player, delta: float) -> void:
	var to: Vector2 = p.global_position + Vector2(0.0, -30.0)
	self_destruct_t += delta               # 속불이 점점 가쁘게 숨 쉰다(HulkRig._feel)
	if act_t > HOLD_T:
		velocity = velocity.lerp(global_position.direction_to(to) * HUG, 1.0 - exp(-3.4 * delta))
		if global_position.distance_to(to) < 46.0:
			act_t = HOLD_T
	else:
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-12.0 * delta))
	move_and_slide()
	global_position.y = minf(global_position.y, stage.host.GROUND_Y - SINK)
	if act_t <= 0.0:
		dead = true
		visible = false
		collision_layer = 0
		velocity = Vector2.ZERO
		_circle.queue_free()
		stage.on_burst(global_position, global_position.distance_to(to) <= BLAST)

# i 번째로 부서진다. 부품 하나가 뜯겨 나간다.
func _shed(i: int) -> void:
	var piece: Vector2 = rig.torn_at(i)
	stage.on_shed(global_position + piece, i)
	phase = rig.wear(i + 1)
	Fx.explosion(get_parent(), global_position + piece * 0.8, 70.0)
	SfxPlayer.play_at("boss_phase_change", global_position, 0.0, 1.1)

# 갑옷이 뜯긴 자리에서 이따금 불똥이 샌다.
func _leak(delta: float) -> void:
	_spit -= delta
	if _spit > 0.0 or broken() == 0 or act in [Act.WAIT, Act.GONE]:
		return
	_spit = 0.9
	Fx.spark_shower(get_parent(), global_position + rig.torn_at(int(stage.clock() * 1.1) % broken()) * 0.72, 0.55)

# ─── 바닥 ───

func pads() -> Array[Vector3]:
	if _pads.is_empty():
		_pads = stage.host.dark._tops()
		_pads.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z > b.z)
	return _pads

# 발밑의 바닥. 발판의 끝에 걸쳐 서 있을 때도 그 발판을 찾게 좌우로 조금 넓게 본다.
func floor_under(at: Vector2) -> float:
	var best: float = stage.host.GROUND_Y
	for s in pads():
		if s.z >= at.y - 10.0 and at.x > s.x - 11.0 and at.x < s.y + 11.0:
			best = minf(best, s.z)
	return best
