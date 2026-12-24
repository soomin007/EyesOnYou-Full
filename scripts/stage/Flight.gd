class_name Flight
extends StaticBody2D

# 걸어서 오르내리는 계단. 배치 자료의 "flights": [[아래 x, 아래 y, 위 x, 위 y], ...] 가 하나씩 만든다.
# 몸이 닿는 자리는 디딤판의 코를 이은 비탈이고, 발이 닿는 자리(tread)는 층층의 디딤판이다. 그림은 방의 굽는 파일이 같은 자리에 짓는다.
#
# 다른 층에 물려 있으므로 바닥을 걷는 사람은 계단 앞을 그냥 지나간다. 뛰어서 올라서거나 위층의 끝에서 걸어 내려오면 계단을 디딘다.
# 아래 키를 누르면 발판처럼 뚫고 내려간다(Player._try_drop_through 는 "platform" 무리를 본다).

const LAYER: int = 16                # 계단만 쓰는 충돌 층. 총알과 빛과 눈길은 이 층을 보지 않으므로 계단에 가리지 않는다
const STEPS: int = 24                # 층계의 수. 굽는 그림(parts/Unlit.gd 의 stairs)과 같다
const THICK: float = 24.0

var low: Vector2 = Vector2.ZERO      # 바닥에 닿는 끝
var high: Vector2 = Vector2.ZERO     # 위층에 닿는 끝

static func build(host: Node, d: Array) -> Flight:
	var f := Flight.new()
	f.low = Vector2(float(d[0]), float(d[1]))
	f.high = Vector2(float(d[2]), float(d[3]))
	host.add_child(f)
	return f

static func all(tree: SceneTree) -> Array[Flight]:
	var out: Array[Flight] = []
	for n in tree.get_nodes_in_group("flight"):
		out.append(n as Flight)
	return out

func _ready() -> void:
	name = "Flight"
	collision_layer = LAYER
	collision_mask = 0
	add_to_group("flight")
	add_to_group("platform")
	var a: Vector2 = low if low.x < high.x else high
	var b: Vector2 = high if low.x < high.x else low
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(a.distance_to(b), THICK)
	col.shape = box
	col.rotation = (b - a).angle()
	col.position = (a + b) * 0.5 + Vector2(0.0, THICK * 0.5).rotated(col.rotation)
	col.one_way_collision = true
	col.one_way_collision_margin = 10.0
	add_child(col)

# 디딤판의 코를 이은 비탈의 높이. 계단 밖에서는 가까운 끝의 높이다.
func line(x: float) -> float:
	return lerpf(low.y, high.y, clampf((x - low.x) / (high.x - low.x), 0.0, 1.0))

# 이 x 에서 발이 닿는 디딤판의 윗면
func tread(x: float) -> float:
	return lerpf(low.y, high.y, clampf(floorf((x - low.x) / (high.x - low.x) * float(STEPS) + 0.001), 0.0, float(STEPS)) / float(STEPS))

func spans(x: float, slack: float = 0.0) -> bool:
	return x > minf(low.x, high.x) - slack and x < maxf(low.x, high.x) + slack

# 비탈의 기울기. 오른쪽으로 오르면 음수다.
func slope() -> float:
	return (high.y - low.y) / (high.x - low.x)
