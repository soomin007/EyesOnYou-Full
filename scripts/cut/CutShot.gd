class_name CutShot
extends Area2D

# 포탑의 총알. 옛 VEIL 이 쏘게 한 것은 요원만 맞히고, VEIL 이 쏘게 한 것은 적만 맞힌다.

const LIFE: float = 1.6
const PIN: float = 1.0               # 맞고도 서 있는 적이 몸을 가누지 못하는 시간. 겨누던 총도 놓친다. 엄호는 이것으로 한다

var velocity: Vector2 = Vector2.ZERO
var ours: bool = false
var gun: CutGun = null               # 쏜 포탑. 말로 먼저 알린 적과 몰아 쏠 때(spree)는 한 발에 쓰러뜨리고, 나머지는 체력을 한 칸씩 깎는다
var _t: float = 0.0

static func fire(host: Node2D, from: Vector2, v: Vector2, mine: bool, by: CutGun = null) -> void:
	var s := CutShot.new()
	s.velocity = v
	s.ours = mine
	s.gun = by
	s.position = from
	s.rotation = v.angle()
	host.add_child(s)

func _ready() -> void:
	collision_layer = 0
	collision_mask = (1 | 4) if ours else (1 | 2 | 4)
	z_index = 3 if ours else EnemyBullet.OVER
	if not ours:
		add_to_group("enemy_bullet")     # 봇이 날아오는 총알을 보고 피한다
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12.0, 5.0)
	col.shape = box
	add_child(col)
	body_entered.connect(_on_body)
	material = Fx.material()

func _draw() -> void:
	var grown: float = minf(1.0, (_t * velocity.length() + 6.0) / 40.0)
	if ours:                                 # 요원을 다치게 하지 않는 탄이라 어두운 테를 두르지 않는다
		Fx.shape(self, FxRecipes.K_EBOLT, Vector2(-12.0, 0.0), Vector2(28.0, 12.0), CutCable.CYAN, grown, 2)
	else:
		EnemyBullet.paint(self, Fx.ENEMY_SHOT, grown)

func _physics_process(delta: float) -> void:
	position += velocity * delta
	_t += delta
	if _t < 0.10:
		queue_redraw()
	if _t >= LIFE:
		queue_free()

func _on_body(body: Node) -> void:
	if is_queued_for_deletion():
		return
	if body.is_in_group("player"):
		if (body as Player).hiding:
			return
		(body as Player).take_hit(1, false, "포탑")
		queue_free()
	elif body is Enemy:
		if (body as Enemy).dead or not ours:      # 옛 VEIL 의 총알은 제 경비를 지나간다. 다른 적의 총알도 그렇다(EnemyBullet)
			return
		var e := body as Enemy
		var kills: bool = GameState.story_mode or is_instance_valid(gun) and (gun.owed or gun.spree)
		CutStage.strike(e, maxi(e.hp, 1) if kills else 1, 1 if velocity.x > 0.0 else -1, true)
		if not e.spent() and not e.behavior.flies:
			e.dazzle(PIN, e.global_position.x - velocity.x)
		if is_instance_valid(gun):
			gun.owed = false
		queue_free()
	elif body is StaticBody2D and body is not CutBox:
		if not ours and body.has_method("hit_by_bullet"):
			body.call("hit_by_bullet")       # 엄폐물이 깎인다. VEIL 의 총알은 요원이 숨을 자리를 부수지 않는다
		if not body.is_in_group("boundary_wall"):
			Fx.impact(get_parent(), global_position, -velocity.normalized(), Fx.Mat.METAL, CutCable.CYAN if ours else Color(1.0, 0.62, 0.50), 0.9)
		queue_free()
