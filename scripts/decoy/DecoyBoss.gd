class_name DecoyBoss
extends BossSentinel

# 보스를 꾀는 시험판의 SENTINEL. 겉모습과 소리는 본편의 것을 그대로 쓰고, 움직임과 판정만 여기서 따로 정한다.
# 방의 진행(불을 끄는 때, 실루엣, 함정, VEIL 의 말)은 scripts/decoy/DecoyStage.gd 가 맡는다.
#
# 규칙은 하나다. 보스는 보이는 요원을 치고, 보이지 않으면 요원이 마지막으로 있던 자리를 친다.
#   불이 켜져 있으면 방 어디에 있어도 보인다. 그래서 요원이 있는 자리를 친다.
#   불이 꺼지면 등불이 닿은 자리와 총구의 불빛이 난 자리만 안다. 그래서 요원이 있던 자리를 친다.
#
# 한 번 치는 차례는 늘 같다.
#   SEEK    칠 자리의 위로 날아간다. 아는 자리가 없으면 등불을 켜고 요원 쪽으로 미끄러져 온다
#   TRACK   붉은 고리가 요원이나 실루엣을 따라간다
#   LOCK    고리가 멈춘다. 다 좁혀지는 순간이 떨어지는 순간이다. 피할 시간은 언제나 이 0.7초다
#   DWELL   바닥에 박혀 눈을 활짝 연다. 가장 쏘기 좋은 때다
#   STUCK   함정 위를 쳐서 그 자리에 처박혔다

signal crashed(trap: DecoyTrap)

enum Act { SEEK, TRACK, LOCK, DWELL, STUCK, DAZE }

const TOUGH: int = 200               # 사격 강화 한 단계를 가진 요원의 탄이 한 발에 2를 깎는다
const TRACK_T: float = 0.35
const LOCK_T: float = 0.70
const DIVE_T: float = 0.22           # LOCK 의 끝에 떨어지는 시간. 고리가 닫히는 순간에 바닥에 닿는다
const DWELL_T: float = 0.80
const HASTE: float = 0.70            # 체력이 절반 밑이면 바닥에 박혀 있는 시간이 이만큼으로 준다
const OPEN_MUL: int = 2              # 처박혀 있는 동안에는 등판이 열려 총알이 두 배로 박힌다
const STUCK_T: float = 2.4
const DAZE_T: float = 0.55
const RING: float = 130.0            # 충격이 닿는 반지름. 붉은 고리의 크기와 같다
const HULL: float = 64.0             # 떨어지는 몸에 부딪히는 거리
const SINK: float = 42.0             # 바닥에 박혔을 때 가운데가 바닥에서 떠 있는 높이
const ABOVE: float = 300.0           # 칠 자리 위로 떠 있는 높이
const LOWEST: float = 180.0          # 발판에 막혀도 이보다 낮게 내려오지는 않는다
const FLY: float = 900.0
const HUNT_V: float = 420.0          # 아는 자리가 없을 때 요원에게 다가오는 빠르기
const HUNT_T: float = 1.2            # 이만큼 찾아도 없으면 발소리를 듣고 안다. 숨어서 기다리는 싸움이 되지 않게 한다
const NEAR: Vector2 = Vector2(150.0, 130.0)     # 이만큼 다가오면 고리를 그린다
const LOSS: float = 0.22             # 함정에 처박혔을 때 깎이는 체력의 몫
const BELLY: float = 36.0            # 등불이 달린 자리(몸 가운데에서 아래로)

var stage: DecoyStage = null
var act: int = Act.SEEK
var act_t: float = 0.0               # 지금 하는 일이 끝날 때까지 남은 시간
var blind: bool = false              # 불이 꺼져 있는가
var caught: bool = false             # 요원이 등불에 걸려 있는가
var knows: bool = false              # 칠 자리를 아는가
var known: Vector2 = Vector2.ZERO    # 요원이 있다고 믿는 자리(발밑)
var spot: Vector2 = Vector2.ZERO     # 붉은 고리가 놓인 자리(바닥 위)
var lamp: float = 0.0                # 등불의 밝기(0~1)
var lamp_floor: float = 0.0          # 등불이 닿는 바닥
var lamp_half: float = 60.0          # 그 바닥에서 등불의 반너비
var _fresh: bool = false             # 고리가 멈춘 뒤에 새로 알게 된 자리가 있는가
var _hunt: float = 0.0
var _from: Vector2 = Vector2.ZERO    # 떨어지기 시작한 자리
var _shots: int = 0
var _ring: _LungeMarker = null
var _struck: bool = false            # 이번에 떨어지는 몸에 이미 맞았는가
var _ray: PhysicsRayQueryParameters2D = null
var _was: Vector2 = Vector2.INF      # 지난 물리 프레임의 자리
var _pads: Array[Vector3] = []       # 방의 발판. 왼쪽 끝, 오른쪽 끝, 윗면. 낮은 것부터

func _ready() -> void:
	super()
	max_hp = TOUGH
	hp = TOUGH
	# 눈이 진짜 요원이 아니라 믿는 자리를 보게 겉모습을 바꾼다.
	visual.free()
	visual = Looker.new().mount(self, "sentinel")
	_ray = PhysicsRayQueryParameters2D.new()
	_ray.collision_mask = 1

# VEIL 은 덮치려는 적의 윤곽을 주황으로 긋는다(VeilSight).
func veil_is_telegraphing() -> bool:
	return act == Act.LOCK

# 화면에 그려지는 자리. 엔진은 지난 두 물리 프레임 사이 어딘가에 몸을 그리므로, 몸에 붙는 빛과 조준점도 여기에 맞춘다.
func shown_at() -> Vector2:
	return _was.lerp(global_position, Engine.get_physics_interpolation_fraction()) if _was != Vector2.INF else global_position

func _physics_process(delta: float) -> void:
	var p := _find_player() as Player
	_was = global_position
	if dead or p == null:
		return
	_sense(p)
	act_t -= delta
	stall_t = maxf(act_t, 0.0) if act == Act.STUCK else 0.0
	match act:
		Act.SEEK:
			_seek(p, delta)
		Act.TRACK:
			_track(delta)
		Act.LOCK:
			_lock(p, delta)
		_:
			velocity = Vector2.ZERO
			if act_t <= 0.0:
				_let_go()
	_shine(delta)

# ─── 아는 것 ───

func _sense(p: Player) -> void:
	var fired: bool = p.shots_fired != _shots
	_shots = p.shots_fired
	if GameState.is_dead():
		return
	var at: Vector2 = p.global_position
	var was: bool = caught
	caught = blind and lamp > 0.5 and _covers(at + Vector2(0.0, -34.0))
	if not blind or caught:
		_learn(at)
		if caught and not was:
			stage.on_caught()
	elif fired:
		_learn(at)
		stage.on_shot()
	elif was:
		stage.on_slipped()

func _learn(at: Vector2) -> void:
	known = at
	knows = true
	_fresh = true
	_hunt = 0.0

# 이 자리에 등불이 닿는가. 밝은 자리는 바닥으로 갈수록 넓어진다.
func _covers(at: Vector2) -> bool:
	var top: float = global_position.y + BELLY
	if at.y < top or at.y > lamp_floor + 6.0:
		return false
	return absf(at.x - global_position.x) <= lerpf(13.0, lamp_half, (at.y - top) / maxf(lamp_floor - top, 1.0))

func _shine(delta: float) -> void:
	var burn: bool = blind and (act == Act.SEEK or act == Act.TRACK or (act == Act.LOCK and act_t > DIVE_T))
	lamp = move_toward(lamp, 1.0 if burn else 0.0, delta / 0.18)
	lamp_floor = floor_under(global_position)
	lamp_half = clampf((lamp_floor - global_position.y - BELLY) * 0.32, 50.0, 110.0)

# ─── 움직임 ───

func _seek(p: Player, delta: float) -> void:
	_sweep_state = 0
	var goal: Vector2
	if knows:
		spot = Vector2(known.x, floor_under(known))
		goal = _perch(spot)
		_fly(goal, FLY, delta)
	else:
		_hunt += delta
		goal = _perch(Vector2(p.global_position.x, floor_under(p.global_position)))
		_fly(goal, HUNT_V, delta)
		if _hunt >= HUNT_T and not GameState.is_dead():
			_learn(p.global_position)
			stage.on_heard()
	var gap: Vector2 = (goal - global_position).abs()
	if knows and gap.x <= NEAR.x and gap.y <= NEAR.y:
		act = Act.TRACK
		act_t = TRACK_T
		_draw_ring()

func _track(delta: float) -> void:
	_sweep_state = 5
	spot = Vector2(known.x, floor_under(known))
	var goal: Vector2 = _perch(spot)
	_fly(goal, FLY, delta)
	_ring.global_position = spot
	if absf(goal.x - global_position.x) > NEAR.x * 1.8:
		_drop_ring()                       # 딴 데서 총구의 불빛이 났다. 그리로 간다
		act = Act.SEEK
	elif act_t <= 0.0:
		act = Act.LOCK
		act_t = LOCK_T
		_fresh = false
		_struck = false
		SfxPlayer.play_at("enemy_sniper_charge", global_position, -4.0, 1.0, "boss_windup")
		lunge_marker.emit(spot)
		stage.on_locked(spot)

func _lock(p: Player, delta: float) -> void:
	_ring.k = clampf(1.0 - act_t / LOCK_T, 0.0, 1.0)
	_ring.modulate.a = 1.0
	if act_t > DIVE_T:
		_from = global_position
		_fly(Vector2(spot.x, _perch(spot).y), FLY, delta)
		return
	if _sweep_state != 6:
		_sweep_state = 6
		_from = global_position
		SfxPlayer.play_at("boss_missile_launch", global_position, -2.0, 1.0, "boss_dash")
	var u: float = clampf(1.0 - act_t / DIVE_T, 0.0, 1.0)
	var to: Vector2 = Vector2(spot.x, spot.y - SINK)
	var next: Vector2 = _from.lerp(to, u * u)
	velocity = (next - global_position) / maxf(delta, 0.001)
	_scrape(global_position.y + HULL, next.y + HULL)
	global_position = next
	if not _struck and (p.global_position + Vector2(0.0, -28.0)).distance_to(global_position) <= HULL:
		_struck = true
		p.take_hit(1, true)
	if act_t <= 0.0:
		_slam(p)

# 떨어지다가 발판을 뚫고 지나가면 그 자리에서 불똥이 튄다.
func _scrape(from_y: float, to_y: float) -> void:
	for s in _pads:
		if s.z > from_y and s.z <= to_y and s.z < spot.y - 4.0 and spot.x > s.x - HULL * 0.5 and spot.x < s.y + HULL * 0.5:
			Fx.spark_shower(get_parent(), Vector2(clampf(spot.x, s.x, s.y), s.z), 1.2)

func _slam(p: Player) -> void:
	velocity = Vector2.ZERO
	_drop_ring()
	var hit: bool = p.global_position.distance_to(spot) <= RING
	if hit and not _struck:
		p.take_hit(1, true)
	knows = _fresh
	_hunt = 0.0
	_sweep_state = 7
	act = Act.DWELL
	act_t = DWELL_T * (1.0 if hp * 2 > max_hp else HASTE)
	var trap: DecoyTrap = stage.trap_at(spot)
	if trap != null:
		_crash(trap)
	else:
		SfxPlayer.play_at("bomb_explode", spot, -3.0, 1.0, "boss_slam")
		Fx.shockwave(get_parent(), spot, RING, Color(1.0, 0.40, 0.26))
		Fx.rubble(get_parent(), spot, 1.25)
		Fx.impact(get_parent(), spot + Vector2(0.0, -8.0), Vector2.UP, Fx.Mat.METAL, Color.WHITE, 2.0)
	lunge_slam.emit(spot)
	stage.on_slammed(spot, hit or _struck, trap)

# 함정 위를 쳤다. 체력이 몫으로 크게 깎이고, 한동안 그 자리에서 움직이지 못한다.
func _crash(trap: DecoyTrap) -> void:
	_sweep_state = 0
	act = Act.STUCK
	act_t = STUCK_T
	stall_t = STUCK_T
	trap.fire(STUCK_T, self)
	_wound(int(round(float(max_hp) * LOSS)))
	crashed.emit(trap)

func _let_go() -> void:
	act = Act.SEEK
	_sweep_state = 0

# 불이 나갔다. 보이던 요원이 사라져 잠깐 멈칫한다. 바닥에 박혀 있거나 처박혀 있으면 그대로 둔다.
func go_blind() -> void:
	blind = true
	_fresh = true
	if act == Act.DWELL or act == Act.STUCK:
		return
	_drop_ring()
	_sweep_state = 0
	act = Act.DAZE
	act_t = DAZE_T

# 구간의 처음으로 되돌린다.
func put_back(at: Vector2, left: int, in_dark: bool) -> void:
	_drop_ring()
	global_position = at
	velocity = Vector2.ZERO
	hp = left
	_look_worn()
	blind = in_dark
	knows = false
	caught = false
	_fresh = false
	_hunt = 0.0
	lamp = 0.0
	stall_t = 0.0
	_heat = 0
	_let_go()
	_was = at
	reset_physics_interpolation()

func _fly(to: Vector2, top: float, delta: float) -> void:
	var want: Vector2 = ((to - global_position) * 5.5).limit_length(top)
	velocity = velocity.lerp(want, 1.0 - exp(-8.0 * delta))
	move_and_slide()

# 칠 자리의 위에서 기다릴 곳. 발판과 겹치면 그 밑으로 내려오거나, 밑이 좁으면 그 위로 올라간다. 낮은 발판 밑을 노릴 때에도
# 늘 높이 떠서 내려다보고, 떨어질 때 발판을 뚫고 지나간다. 요원의 머리 바로 위에 붙어 있으면 고리도 요원도 몸에 가린다.
func _perch(at: Vector2) -> Vector2:
	if _pads.is_empty():
		_pads = stage.host.dark._tops()
		_pads.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z > b.z)
	var y: float = at.y - ABOVE
	for s in _pads:                    # 낮은 발판부터 본다
		if s.z > at.y - 4.0 or at.x < s.x - HULL or at.x > s.y + HULL or absf(y - s.z) > HULL + 22.0:
			continue
		if at.y - s.z - HULL >= LOWEST:
			y = s.z + HULL
			break
		y = s.z - HULL - 26.0
	return Vector2(clampf(at.x, 110.0, stage.host._world_size.x - 110.0), maxf(y, 110.0))

# 발밑의 바닥. 발판의 끝에 걸쳐 서 있을 때도 그 발판을 찾게 좌우로도 잰다.
func floor_under(at: Vector2) -> float:
	var best: float = stage.host.GROUND_Y
	for dx: float in [0.0, -11.0, 11.0]:
		_ray.from = at + Vector2(dx, -10.0)
		_ray.to = Vector2(at.x + dx, stage.host.GROUND_Y + 4.0)
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(_ray)
		if not hit.is_empty():
			var top: Vector2 = hit["position"]
			best = minf(best, top.y)
	return best

# ─── 붉은 고리 ───

func _draw_ring() -> void:
	_drop_ring()
	_ring = _LungeMarker.new()
	_ring.boss_ref = self
	_ring.modulate.a = 0.55
	_ring.z_index = 4
	_ring.position = spot
	get_parent().add_child(_ring)
	_ring.reset_physics_interpolation()

func _drop_ring() -> void:
	if is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null

# ─── 체력 ───

func take_damage(amount: int, _from_dir: int = 0) -> void:
	if dead or stage.falling:
		return
	var open: bool = act == Act.STUCK
	SfxPlayer.play_at("boss_hurt", global_position, 2.0 if open else 0.0, 1.22 if open else 1.0)
	_flash_hit()
	if open:
		Fx.impact(get_parent(), global_position + Vector2(0.0, -14.0), Vector2.UP, Fx.Mat.METAL, Color(1.0, 0.82, 0.55), 2.4)
	_wound(amount * (OPEN_MUL if open else 1))

func _wound(amount: int) -> void:
	hp = maxi(0, hp - amount)
	_look_worn()
	if hp <= 0:
		_die()

# 갑옷이 깨진 정도(SentinelRig 가 phase 로 고른다).
func _look_worn() -> void:
	var left: float = float(hp) / float(max_hp)
	phase = 1 if left > 0.66 else (2 if left > 0.33 else 3)

func _die() -> void:
	if dead:
		return
	dead = true
	lamp = 0.0
	velocity = Vector2.ZERO
	_drop_ring()
	SfxPlayer.play_at("boss_death", global_position)
	killed.emit(global_position)

# 눈이 믿는 자리를 따라가는 겉모습. 아는 자리가 없으면 바로 밑을 두리번거린다.
class Looker extends SentinelRig:
	func _watch(dt: float) -> void:
		var b := host as DecoyBoss
		var to := Vector2(0.55 * sin(clock * 2.6), 0.75)
		if b.knows:
			to = (b.known + Vector2(0.0, -28.0) - global_position) / 240.0
		to = to.limit_length(1.0)
		_look = _look.lerp(to, 1.0 - exp(-7.0 * dt)) if dt > 0.0 else to
