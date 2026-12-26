class_name FinalAim
extends Node2D

# 불이 꺼진 셋째 장에서 VEIL 이 요원의 총구를 보스에게 맞춘다. 요원은 설 자리와 쏠 때만 고른다.
# 어두운 방의 조준(DecoyAim)과 같은 손맛이고, 여기서는 어느 쪽을 보고 있든 겨눈다.
# 네 토막의 표시가 두건을 바깥에서 둘러싼다. 얼굴 위에 놓으면 셋째 눈으로 읽힌다. 발판에 가리면 토막이 짧아지고 벌어지며 흐려진다.
# 그 자리에서 쏘면 발판에 맞으므로 비켜서야 한다. 맞을 수 있게 된 다음에만 뜬다. 큰 두건이 흘러내리는 동안에는 보이지 않는다.

const TINT: Color = Color(0.50, 0.90, 1.0)
const BACK: Color = Color(0.01, 0.04, 0.07)
const REACH: float = 640.0

var player: Player = null
var target: Node2D = null
var size: float = 60.0
var held: bool = false
var angle: float = 0.0
var clear: bool = true                   # 총구에서 보스까지 막힌 것이 없는가
var _show: float = 0.0
var _free: float = 1.0

func _ready() -> void:
	z_index = 5
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_parent().child_entered_tree.connect(_on_child)

# 요원의 탄이 방에 들어서는 순간 각을 준다. 탄은 물리 프레임에 이 각을 읽는다.
func _on_child(n: Node) -> void:
	var b := n as Bullet
	if b != null and held:
		b.angle += angle
		b.lifetime_mult = 1.4
		b.global_position = player.aim_from(angle)
		player.aim_tilt = angle
		if not clear and FinalStage.live != null:
			FinalStage.live.on_blocked()

func _physics_process(_delta: float) -> void:
	held = false
	angle = 0.0
	if not is_instance_valid(player) or not is_instance_valid(target) or not target.visible or GameState.is_dead():
		return
	var from: Vector2 = player.aim_pivot()
	var d: Vector2 = target.global_position - from
	if d.length() > REACH:
		return
	# 보스가 등 뒤에 있으면 몸을 돌려 준다. 요원이 달리는 쪽은 바꾸지 않는다.
	if d.x * float(player.facing) < -20.0 and absf(player.velocity.x) < 40.0:
		player.facing = 1 if d.x > 0.0 else -1
	var ahead: float = d.x * float(player.facing)
	if ahead < -52.0:
		return
	angle = clampf(atan2(d.y, maxf(ahead, 1.0)), -PI * 0.5, 1.15)
	held = true
	clear = _open(player.aim_from(angle), target.global_position)

# 총알이 지나갈 만큼 비어 있는가. 총알에는 두께가 있어서 모서리를 스치는 자리도 막힌 것으로 본다.
func _open(from: Vector2, to: Vector2) -> bool:
	var wide: Vector2 = from.direction_to(to).orthogonal() * 7.0
	var space := get_world_2d().direct_space_state
	for d: Vector2 in [-wide, wide]:
		if not space.intersect_ray(PhysicsRayQueryParameters2D.create(from + d, to + d, 1)).is_empty():
			return false
	return true

func _process(delta: float) -> void:
	_show = move_toward(_show, 1.0 if held and is_instance_valid(target) and target.is_in_group("boss_hittable") else 0.0, delta * 9.0)
	_free = move_toward(_free, 1.0 if clear else 0.0, delta * 9.0)
	if is_instance_valid(player):
		player.aim_up = held
		player.aim_tilt = move_toward(player.aim_tilt, clampf(angle, -1.4, 1.15), delta * 14.0)
	queue_redraw()

func _exit_tree() -> void:
	if is_instance_valid(player):
		player.aim_up = false
		player.aim_tilt = 0.0

func _draw() -> void:
	if _show <= 0.0 or not is_instance_valid(target):
		return
	var to: Vector2 = target.global_position
	var r: float = lerpf(104.0, 80.0, _show) + 9.0 * (1.0 - _free)
	var part: float = lerpf(0.22, 0.58, _free)                  # 토막 하나의 길이(라디안)
	for i in 4:
		var a: float = PI * 0.25 + PI * 0.5 * float(i) - part * 0.5
		draw_arc(to, r, a, a + part, 12, Color(BACK, 0.5 * _show), 4.4, true)
		draw_arc(to, r, a, a + part, 12, Color(TINT, lerpf(0.5, 0.95, _free) * _show), 1.9, true)
