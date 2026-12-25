class_name AimEye
extends Node2D

# 밝은 방에서 VEIL 이 요원의 총구를 돌려 준다. 요원은 어디로 달리고 언제 쏠지만 고른다. 어두운 방의 VeilAim 에서 온 것이다.
# 바라보는 쪽에서 REACH 안에 있고, 사이에 발판이나 벽이 없는 적만 겨눈다. 겨눌 적이 없으면 총알은 본편처럼 똑바로 나간다.
# 가까운 적이 먼저다. 이미 날아가는 총알에 쓰러질 적은 맨 뒤로 미뤄서, 쏘자마자 다음 적으로 총구가 옮겨 간다.
# 방패병은 총알이 방패에 막힐 자리에서는 겨누지 않는다. 뛰어올라 방패 너머가 보이면, 더 가까운 적이 있어도 방패병을 먼저 겨눈다.

const TINT: Color = Color(0.50, 0.90, 1.0)
const BACK: Color = Color(0.01, 0.04, 0.07)
const REACH: float = 430.0
const UP: float = 1.05                   # 위아래로 돌릴 수 있는 각(라디안). 60도
const DOWN: float = 1.05
const DOWN_AIR: float = 1.25             # 뛰어오른 동안에는 발밑에 가까운 적도 겨눈다
const KEEP: float = 40.0                 # 겨누던 적은 이만큼 멀어져도 놓지 않는다
const DONE: float = 1000.0               # 날아가는 총알에 쓰러질 적을 미루는 값
const BRIEF: float = 300.0               # 방패병을 앞당기는 값. 뛰어오른 동안과 앞이 열린 0.9초에만 준다. 놓치면 다시 뛰어넘어야 한다
const SLUG: float = 6.0                  # 총알의 반 굵기에 여유를 더한 값
const CHEST: Vector2 = Vector2(0.0, -27.0)
const LOW: Vector2 = Vector2(0.0, -21.0)     # 자폭병과 저격수는 몸이 낮다

var player: Player = null
var target: Enemy = null:                # 총알에 쓰러져 사라진 적이면 null 을 준다
	get: return target if is_instance_valid(target) else null
var angle: float = 0.0                   # 총구를 기울일 각(라디안, 아래가 양수)
var _ask: PhysicsRayQueryParameters2D = null
var _show: float = 0.0                   # 고리가 뜬 정도(0~1)
var _dot: Vector2 = Vector2.ZERO         # 그려진 고리의 자리
var _ringed: int = 0                     # 고리가 붙어 있는 적의 id

static func give(who: Player, host: Node) -> AimEye:
	var a := AimEye.new()
	a.name = "AimEye"
	a.player = who
	host.add_child(a)
	return a

func _ready() -> void:
	z_index = 5
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ask = PhysicsRayQueryParameters2D.new()
	_ask.collision_mask = 1
	get_parent().child_entered_tree.connect(_on_child)

# 요원의 총알이 방에 들어서는 순간 각을 준다. 여러 갈래면 부채꼴이 통째로 돌아서 가운데 줄기만 표적을 향한다.
func _on_child(n: Node) -> void:
	var b := n as Bullet
	if b == null or target == null:
		return
	b.set_meta("aimed", target)
	b.angle += angle
	b.global_position = player.aim_from(angle)
	player.aim_tilt = angle            # 총이 표적을 따라가던 중이었어도 쏘는 순간에는 표적에 닿아 있다
	if b.tracking:
		# 활강 3단계의 유도는 수평에서 0.42 까지만 꺾인다. 그대로 두면 가파르게 겨눈 총알을 도로 눕혀서 빗나가게 한다.
		b.tracking_max_angle = maxf(b.tracking_max_angle, absf(b.angle) + 0.10)

# 총이 도는 축. 겨눈 총알은 여기서 표적까지의 곧은 줄 위로 난다.
func muzzle() -> Vector2:
	return player.aim_pivot()

func _physics_process(_delta: float) -> void:
	var was: Enemy = target
	target = null
	angle = 0.0
	if not AimRun.on or not is_instance_valid(player) or GameState.is_dead():
		return
	var flying: Dictionary = _flying()
	var best: float = INF
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead or e.harmless:
			continue
		var cost: float = _cost(e)
		if not is_finite(cost):
			continue
		if e == was:
			cost -= KEEP
		if int(flying.get(e, 0)) >= e.hp:
			cost += DONE
		var s := e.behavior as AimShield
		if s != null and (s.state == ShieldBehavior.State.OPEN or not player.is_on_floor()):
			cost -= BRIEF
		if cost < best:
			best = cost
			target = e
	if target != null:
		angle = lean(target)

# 적마다 지금 날아가고 있는 총알의 피해를 더한 값.
func _flying() -> Dictionary:
	var out: Dictionary = {}
	for n in get_tree().get_nodes_in_group("player_bullet"):
		if n.has_meta("aimed") and is_instance_valid(n.get_meta("aimed")) and not n.is_queued_for_deletion():
			var e: Enemy = n.get_meta("aimed")
			out[e] = int(out.get(e, 0)) + (n as Bullet).damage
	return out

# 적의 발밑에서 겨누는 자리까지. 방패를 세운 방패병은 방패 위로 드러난 머리를 겨눈다.
func body_of(e: Enemy) -> Vector2:
	if e.behavior.flies:
		return Vector2.ZERO
	var s := e.behavior as AimShield
	if s != null and s.stops(player.facing, 0.0):
		return AimShield.HEAD
	return LOW if e.behavior.id in ["bomber", "sniper"] else CHEST

# 총알이 가 닿을 때 그 적이 있을 자리로 기울인 각.
func lean(e: Enemy) -> float:
	var from: Vector2 = muzzle()
	var to: Vector2 = e.global_position + body_of(e)
	var d: Vector2 = to + e.velocity * (from.distance_to(to) / Bullet.BASE_SPEED) - from
	return atan2(d.y, maxf(d.x * float(player.facing), 1.0))

# 겨눌 수 있으면 거리를, 없으면 INF 를 준다.
func _cost(e: Enemy) -> float:
	var from: Vector2 = muzzle()
	var to: Vector2 = e.global_position + body_of(e)
	var d: Vector2 = to - from
	if d.x * float(player.facing) < 8.0 or d.length() > REACH:
		return INF
	var a: float = lean(e)
	if a < -UP or a > (DOWN if player.is_on_floor() else DOWN_AIR):
		return INF
	var s := e.behavior as AimShield
	if s != null and s.stops(player.facing, a):
		return INF
	# 총알은 굵기가 있어서, 줄 하나만 재면 발판의 모서리에 걸릴 자리를 맞힐 수 있다고 믿는다.
	var wide: Vector2 = d.normalized().orthogonal() * SLUG
	for k: float in [-1.0, 1.0]:
		_ask.from = from + wide * k
		_ask.to = to + wide * k
		if not get_world_2d().direct_space_state.intersect_ray(_ask).is_empty():
			return INF
	return d.length()

# 화면에 그려진 적의 자리. 몸은 앞 물리 프레임과 지금 사이의 어딘가에 그려진다.
func _seen_at(e: Enemy) -> Vector2:
	return e.global_position - e.velocity * (1.0 - Engine.get_physics_interpolation_fraction()) / float(Engine.physics_ticks_per_second)

func _process(delta: float) -> void:
	var live: bool = target != null
	if live:
		_dot = _seen_at(target) + body_of(target)
		# 표적이 바뀌면 새 표적에서 다시 뜬다. 고리가 화면을 가로질러 날아다니면 총알이나 적의 움직임으로 보인다.
		if target.get_instance_id() != _ringed:
			_ringed = target.get_instance_id()
			_show = 0.0
	_show = move_toward(_show, 1.0 if live else 0.0, delta * 9.0)
	if is_instance_valid(player):
		player.aim_up = live           # 겨눌 적이 있으면 달리는 동안에도 총을 들어 그 적을 따라간다
		player.aim_tilt = move_toward(player.aim_tilt, angle, delta * 14.0)
	queue_redraw()

# 겨눈 적의 몸에 뜨는 작은 고리. 줄도 윤곽도 그리지 않는다. 총구가 어디를 보는지는 요원의 팔이 알려 준다.
func _draw() -> void:
	if _show <= 0.0:
		return
	var r: float = lerpf(12.0, 8.5, _show)
	draw_arc(_dot, r, 0.0, TAU, 28, Color(BACK, 0.46 * _show), 4.0, true)
	draw_arc(_dot, r, 0.0, TAU, 28, Color(TINT, 0.92 * _show), 1.7, true)
	draw_circle(_dot, 1.7, Color(TINT, 0.92 * _show), true, -1.0, true)
