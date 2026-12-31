extends Area2D

# 보스 SENTINEL 측면 미사일. 약한 유도 · HOMING_DURATION 동안 player 방향으로 천천히 회전,
# 이후 직진. 벽/플랫폼 충돌 시 파괴, 플레이어 닿으면 데미지 1.

const DAMAGE: int = 1
const LIFETIME: float = 4.0
const HOMING_DURATION: float = 1.4    # 1.4초까지 약한 유도
const TURN_RATE_RAD: float = 1.4      # rad/s · 약 80도/s, 직각 회전 못 하지만 따라옴

var velocity: Vector2 = Vector2.ZERO
var t: float = 0.0
var consumed: bool = false
# 유도 게이트(sentinel_v2 §9.4 MISSILE_SECOND_VOLLEY) · 두 볼리 중 첫 볼리는 직진(false), 두 번째만 유도.
var homing: bool = true
var _smoke_t: float = 0.05
var _baked: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 2  # 벽/플랫폼 + 플레이어
	body_entered.connect(_on_body_entered)
	z_index = 6                              # 적의 탄과 같은 층(EnemyBullet.OVER)
	add_to_group("boss_missile")
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20.0, 8.0)
	col.shape = shape
	add_child(col)
	material = Fx.material()
	_baked = FallArt.on()
	if _baked:
		FallArt.put(self, "rocket")
	# 미사일 rotation을 velocity 방향에 맞춰 초기화한다. 그림(_draw)도 함께 돈다.
	# 유도 중에 velocity가 회전하면 _process가 rotation을 갱신.
	if velocity.length() > 0.01:
		rotation = velocity.angle()

# 외형: 붉은 코와 띠를 두른 미사일. 꼬리 불꽃이 계속 흔들린다. 몸통이 판정(20x8)과 겹친다.
func _draw() -> void:
	if _baked:
		# 꼬리의 분사염. 자식인 몸이 그 위에 놓인다
		var long: float = 27.0 + 5.0 * sin(t * 47.0) + 3.0 * sin(t * 31.0)
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(-16.0, 0.0), Vector2(44.0, 26.0), Color(1.0, 0.44, 0.16, 0.62))
		draw_set_transform(Vector2(-14.0, 0.0), -PI * 0.5, Vector2.ONE)
		Fx.shape(self, FxRecipes.K_FLAME, Vector2(0.0, -long * 0.5), Vector2(8.0, long * 0.5), Color(1.0, 0.58, 0.22, 0.95), fposmod(t * 1.5, 1.0), 17)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Fx.shape(self, FxRecipes.K_CORE, Vector2(-17.0, 0.0), Vector2(7.0, 3.6), Color(1.0, 0.86, 0.62, 0.95))
		return
	Fx.shape(self, FxRecipes.K_MISSILE, Vector2(-12.0, 0.0), Vector2(32.0, 12.0), Color(1.0, 0.26, 0.20), fposmod(t * 7.0, 1.0))

func _process(delta: float) -> void:
	if consumed:
		return
	t += delta
	queue_redraw()
	# 약한 유도 · HOMING_DURATION 안에서만 player 방향으로 천천히 회전
	if homing and t < HOMING_DURATION:
		var p: Node2D = _find_player()
		if p != null:
			var to_p: Vector2 = (p.global_position - global_position).normalized()
			var current: Vector2 = velocity.normalized()
			var angle_diff: float = current.angle_to(to_p)
			var max_turn: float = TURN_RATE_RAD * delta
			var clamped: float = clamp(angle_diff, -max_turn, max_turn)
			velocity = velocity.rotated(clamped)
			# 미사일 시각도 회전된 방향에 맞게 (rotation을 velocity 각도로)
			rotation = velocity.angle()
	position += velocity * delta
	_smoke_t -= delta
	if _smoke_t <= 0.0:
		_smoke_t = 0.07
		Fx.smoke_pop(get_parent(), global_position - velocity.normalized() * 20.0, 0.32, Color(0.36, 0.33, 0.34, 0.55))
	if t >= LIFETIME:
		queue_free()

func _find_player() -> Node2D:
	for n in get_tree().get_nodes_in_group("player"):
		if n is Node2D:
			return n as Node2D
	return null

func _on_body_entered(body: Node) -> void:
	if consumed:
		return
	consumed = true
	if body.is_in_group("player") and body.has_method("take_hit"):
		body.take_hit(DAMAGE, true, "보스의 미사일")
	# 폭발 피해는 없다. 부딪힌 자리에서 작게 터지는 그림만 남긴다.
	Fx.explosion(get_parent(), Fx.touch_point(get_parent(), global_position, velocity), 34.0)
	queue_free()
