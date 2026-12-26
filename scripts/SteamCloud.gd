class_name SteamCloud
extends Node2D

# 뜨거운 물이 쏟아진 자리에 잠깐 머무는 김. 이것이 사이에 있으면 적은 요원을 보지 못하고, 저격수는 겨누던 선을 거두고 처음부터 다시 겨눈다.
# 총알은 막지 않는다. 요원도 앞이 흐려지지만 제 모습은 보인다.

const HALF := Vector2(122.0, 92.0)       # 가려지는 자리의 반 너비와 반 높이
const LIFE: float = 3.0
const OPEN: float = 0.22                 # 피어오르는 동안
const CLOSE: float = 0.7                 # 흩어지는 동안. 이때부터는 가리지 못한다
const PUFFS: int = 13

static var _all: Array[SteamCloud] = []

var age: float = 0.0
var tint: Color = Color(0.88, 0.95, 0.97)

# at 은 물이 떨어진 바닥이다.
static func rise(host: Node, at: Vector2) -> SteamCloud:
	var c := SteamCloud.new()
	c.position = at
	host.add_child(c)
	return c

# 두 자리 사이를 짙은 김이 가리고 있는가.
static func hides(from: Vector2, to: Vector2) -> bool:
	for c in _all:
		if c.thick() and c.between(from, to):
			return true
	return false

func thick() -> bool:
	return age >= OPEN * 0.5 and age <= LIFE - CLOSE

func between(from: Vector2, to: Vector2) -> bool:
	return would_hide(global_position, from, to)

# 이 바닥(at)에 김이 일면 두 자리 사이가 가려지는가.
static func would_hide(at: Vector2, from: Vector2, to: Vector2) -> bool:
	var mid: Vector2 = at + Vector2(0.0, -HALF.y * 0.62)
	return Geometry2D.get_closest_point_to_segment(Vector2.ZERO, (from - mid) / HALF, (to - mid) / HALF).length() <= 1.0

func _enter_tree() -> void:
	_all.append(self)

func _exit_tree() -> void:
	_all.erase(self)

func _ready() -> void:
	z_index = 3                          # 사람보다 앞에 깔린다
	material = Fx.material()

func _physics_process(delta: float) -> void:
	age += delta
	if age >= LIFE:
		queue_free()
	queue_redraw()

# 바닥에서 부풀어 오른 덩이들이 천천히 맴돌며 위로 옅어진다.
func _draw() -> void:
	var open: float = 1.0 - pow(1.0 - clampf(age / 0.5, 0.0, 1.0), 2.4)
	var fade: float = 1.0 - smoothstep(LIFE - CLOSE, LIFE, age)
	for i in PUFFS:
		var f: float = float(i) / float(PUFFS)
		var turn: float = float(i) * 2.399 + age * (0.35 if i % 2 == 0 else -0.28)
		var out: float = sqrt(f) * open
		var at := Vector2(cos(turn) * HALF.x * 0.80 * out, -HALF.y * 0.55 + sin(turn) * HALF.y * 0.52 * out - age * 7.0)
		var r: float = lerpf(20.0, 50.0 - 12.0 * f, open)
		at.y = minf(at.y, -r * 0.62)
		Fx.shape(self, FxRecipes.K_STEAM, at, Vector2(r * 1.15, r), Color(tint, 0.44 * fade), 0.16 + 0.40 * age / LIFE + 0.06 * float(i % 3), i * 9 + 7)
