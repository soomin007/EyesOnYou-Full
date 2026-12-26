class_name EnemyGrenade
extends Node2D

# 유탄병이 던지는 유탄. 던지는 순간 떨어질 자리가 정해지고, 그 자리에 표시(LandingMark)가 뜬다.
# 어디로 던지든 늘 같은 시간(FLIGHT) 뒤에 표시한 자리에서 터진다. 그래서 표시를 보고 피할 시간도 거리와 상관없이 같다.
# 날아가는 동안에는 아무도 다치지 않는다. 위험한 곳이 표시 하나뿐이어야 앞으로 피할지 뒤로 피할지 마음 놓고 고른다.

const GRAVITY: float = 1400.0     # 요원의 수류탄(Grenade.gd)과 같다. 53도쯤으로 떨어져 사람 키만 한 엄폐물을 넘는다
const FLIGHT: float = 0.9         # 던진 뒤 터질 때까지. 표시가 떠 있는 시간이다. 한가운데 서 있어도 0.33초면 걸어 나간다
const RADIUS: float = 80.0        # 요원의 몸 너비 셋쯤. 한 걸음 비키는 것으로는 모자라고 자리를 떠야 한다
const DAMAGE: int = 1
const BODY: float = 7.0           # 유탄의 반지름. 바닥에 닿은 순간의 중심은 바닥보다 이만큼 위에 있다
const PATH_STEPS: int = 12
const LAMP: Color = Color(1.0, 0.40, 0.14)

var from: Vector2 = Vector2.ZERO  # 붙이기 전에 넣는다
var to: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var _t: float = 0.0
var _mark: LandingMark = null

# 길 위의 한 점. s 는 던진 순간 0, 떨어지는 순간 1.
static func point(a: Vector2, b: Vector2, s: float) -> Vector2:
	return a.lerp(b, s) + Vector2(0.0, -0.5 * GRAVITY * FLIGHT * FLIGHT * s * (1.0 - s))

# 던질 길이 트여 있는가. 올라갈 때는 발판을 뚫고 지나가도 되고, 내려올 때는 무엇에도 걸리지 않아야 한다.
static func path_clear(who: CollisionObject2D, a: Vector2, b: Vector2) -> bool:
	var space: PhysicsDirectSpaceState2D = who.get_world_2d().direct_space_state
	var prev: Vector2 = a
	for i in PATH_STEPS:
		var next: Vector2 = point(a, b, float(i + 1) / float(PATH_STEPS))
		for lift in [-BODY + 1.0, BODY - 1.0]:
			var off := Vector2(0.0, float(lift))
			var q := PhysicsRayQueryParameters2D.create(prev + off, next + off, 1)
			q.exclude = [who.get_rid()]
			var hit: Dictionary = space.intersect_ray(q)
			if hit.is_empty():
				continue
			var body := hit["collider"] as Node
			if next.y >= prev.y or body == null or not body.is_in_group("platform"):
				return false
		prev = next
	return true

# 던진 뒤 지난 시간.
func elapsed() -> float:
	return _t

func _ready() -> void:
	add_to_group("enemy_grenade")   # 봇의 회피와 재미 측정이 찾는다
	z_index = 2
	material = Fx.material()
	_mark = LandingMark.new()
	_mark.path_from = from
	_mark.path_to = to
	add_child(_mark)

func _physics_process(delta: float) -> void:
	_t += delta
	var s: float = minf(_t / FLIGHT, 1.0)
	global_position = point(from, to, s)
	velocity = (to - from + Vector2(0.0, -0.5 * GRAVITY * FLIGHT * FLIGHT * (1.0 - 2.0 * s))) / FLIGHT
	_mark.u = s
	queue_redraw()
	if s >= 1.0:
		_blow()

func _blow() -> void:
	set_physics_process(false)
	SfxPlayer.play_at("bomb_explode", to)
	for n in get_tree().get_nodes_in_group("player"):
		var p := n as Node2D
		if p != null and p.global_position.distance_to(to) <= RADIUS and p.has_method("take_hit"):
			p.call("take_hit", DAMAGE, true, "유탄병")
	Fx.explosion(get_parent(), to, RADIUS)
	queue_free()

# 요원의 수류탄, 드론의 폭탄과 같은 쇠구슬이다. 불빛은 붉고, 떨어질 때가 될수록 밝아진다.
func _draw() -> void:
	draw_set_transform(Vector2.ZERO, velocity.angle(), Vector2.ONE)
	var reach: float = clampf(velocity.length() * 0.045, 10.0, 32.0)
	Fx.shape(self, FxRecipes.K_STREAK, Vector2(-reach, 0.0), Vector2(reach, 5.0), Color(LAMP.r, LAMP.g, LAMP.b, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Fx.shape(self, FxRecipes.K_ORB, Vector2.ZERO, Vector2(20.0, 20.0), LAMP, 0.35 + 0.65 * _t / FLIGHT)
