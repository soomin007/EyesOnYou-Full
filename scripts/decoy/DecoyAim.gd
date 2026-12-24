class_name DecoyAim
extends Node2D

# VEIL 의 조준. 요원은 설 자리와 쏠 때만 고르고, 총구를 보스에게 기울이는 일은 VEIL 이 한다.
# 바라보는 쪽에 보스가 있고 탄이 닿을 거리일 때만 겨눈다. 겨누지 못하면 탄은 똑바로 나간다.

const TINT: Color = Color(0.50, 0.90, 1.0)
const BACK: Color = Color(0.01, 0.04, 0.07)
const REACH: float = 520.0           # 탄이 날아가는 거리(495)에 보스의 몸을 더한 것
const LEAN: float = 1.15             # 아래로 숙일 수 있는 가장 큰 각(라디안). 더 숙이면 딛고 선 발판에 막힌다. 위로는 머리 위까지 든다

var player: Player = null
var boss: DecoyBoss = null
var held: bool = false               # 지금 보스를 겨누고 있는가
var angle: float = 0.0
var _show: float = 0.0
var _step: Vector2 = Vector2.ZERO
var _last: Vector2 = Vector2.INF

func _ready() -> void:
	z_index = 5
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_parent().child_entered_tree.connect(_on_child)

# 요원의 탄이 방에 들어서는 순간 각을 준다. 탄은 물리 프레임에 이 각을 읽는다.
func _on_child(n: Node) -> void:
	var b := n as Bullet
	if b != null and held:
		b.angle += angle

func _physics_process(_delta: float) -> void:
	held = false
	angle = 0.0
	if not is_instance_valid(player) or not is_instance_valid(boss) or boss.dead or GameState.is_dead():
		return
	_step = player.global_position - _last if _last != Vector2.INF else Vector2.ZERO
	_last = player.global_position
	var from: Vector2 = player.global_position + Vector2(Player.ATTACK_MUZZLE_X * float(player.facing), Player.ATTACK_MUZZLE_Y)
	var gap: float = from.distance_to(boss.global_position)
	var d: Vector2 = boss.global_position + boss.velocity.limit_length(500.0) * (gap / Bullet.BASE_SPEED) * 0.6 - from
	var ahead: float = d.x * float(player.facing)
	# 바로 머리 위에 있으면 어느 쪽을 보든 겨눌 수 있다. 몸의 너비만큼 봐준다.
	if gap > REACH or ahead < -52.0:
		return
	angle = clampf(atan2(d.y, maxf(ahead, 1.0)), -PI * 0.5, PI * 0.5)
	held = angle <= LEAN or gap < 130.0
	if not held:
		angle = 0.0

func _process(delta: float) -> void:
	_show = move_toward(_show, 1.0 if held else 0.0, delta * 9.0)
	if is_instance_valid(player):
		var still: bool = player.is_on_floor() and absf(player.velocity.x) < 20.0
		player.aim_up = held and still
		player.aim_tilt = move_toward(player.aim_tilt, clampf(angle, -1.4, 0.9), delta * 9.0)
	queue_redraw()

func _draw() -> void:
	if _show <= 0.0 or not is_instance_valid(player) or not is_instance_valid(boss) or boss.dead:
		return
	var rig := player.visual as AgentRig
	var part: float = Engine.get_physics_interpolation_fraction()
	var from: Vector2 = (rig.muzzle_at() if rig != null else player.global_position + Vector2(0.0, -31.0)) - _step * (1.0 - part)
	var to: Vector2 = boss.shown_at()
	var way: Vector2 = to - from
	var far: float = way.length()
	if far > 90.0:
		way /= far
		var a: Vector2 = from + way * 12.0
		var b: Vector2 = to - way * 58.0
		draw_polyline_colors(PackedVector2Array([a, a.lerp(b, 0.5), b]),
			PackedColorArray([Color(TINT, 0.0), Color(TINT, 0.24 * _show), Color(TINT, 0.40 * _show)]), 1.1, true)
	var r: float = lerpf(24.0, 13.0, _show)
	draw_arc(to, r, 0.0, TAU, 32, Color(BACK, 0.5 * _show), 4.4, true)
	draw_arc(to, r, 0.0, TAU, 32, Color(TINT, 0.95 * _show), 1.9, true)
