class_name Flight
extends StaticBody2D

# 걸어서 오르내리는 계단. 배치 자료의 "flights": [[아래 x, 아래 y, 위 x, 위 y], ...] 가 하나씩 만든다.
# 몸이 닿는 자리는 디딤판의 코를 이은 비탈이고, 발이 닿는 자리(tread)는 층층의 디딤판이다. 그림은 방의 굽는 파일이 같은 자리에 짓는다.
#
# 계단은 다른 충돌 층에 있고, 딛을 뜻이 있는 몸(Feet)에게만 단단하다. 그래서 바닥을 걷는 사람은 계단 앞을 그냥 지나간다.
# 요원은 뛰어서 올라서거나, 위층의 끝에서 걸어 내려오거나, 위에서 떨어지며 계단을 딛는다. 아래 키를 누르면 발판처럼 뚫고 내려간다.
# 경비는 소리가 난 층이나 제자리가 있는 층으로 갈 때 계단 발치에서 걸어 오른다(leg).

const LAYER: int = 16                # 계단만 쓰는 충돌 층. 총알과 빛과 눈길은 이 층을 보지 않으므로 계단에 가리지 않는다
const STEPS: int = 24                # 층계의 수. 굽는 그림(parts/Unlit.gd 의 stairs)과 같다
const THICK: float = 24.0
const HALF: float = 14.0             # 요원의 반너비. 네모난 몸은 비탈에 모서리부터 닿으므로, 그만큼 비탈을 물려 놓아야 몸의 가운데가 제 높이에 온다
const SNAP: float = 9.0              # 내려갈 때 발이 비탈에서 뜨지 않게 붙이는 거리
const LEVEL: float = 40.0            # 높이가 이만큼 안이면 같은 층으로 본다
const PACE: float = 0.8              # 계단에서는 이만큼 느려진다. 평지의 빠르기로 오르면 발이 종종거린다

static var live: Array[Flight] = []  # 지금 방에 있는 계단. 본편에는 아직 계단이 있는 방이 없어 늘 비어 있다

var low: Vector2 = Vector2.ZERO      # 바닥에 닿는 끝
var high: Vector2 = Vector2.ZERO     # 위층에 닿는 끝
var deck: Vector2 = Vector2.ZERO     # 위층 바닥의 왼쪽 끝과 오른쪽 끝. 이 계단으로 갈 수 있는 자리이다

static func build(host: Node, d: Array) -> Flight:
	var f := Flight.new()
	f.low = Vector2(float(d[0]), float(d[1]))
	f.high = Vector2(float(d[2]), float(d[3]))
	host.add_child(f)
	return f

func _enter_tree() -> void:
	live.append(self)

func _exit_tree() -> void:
	live.erase(self)

func _ready() -> void:
	name = "Flight"
	collision_layer = LAYER
	collision_mask = 0
	add_to_group("platform")
	var a: Vector2 = low if low.x < high.x else high
	var b: Vector2 = high if low.x < high.x else low
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(a.distance_to(b), THICK)
	col.shape = box
	col.rotation = (b - a).angle()
	col.position = (a + b) * 0.5 + Vector2(0.0, THICK * 0.5).rotated(col.rotation) + Vector2(HALF * signf(high.x - low.x), 0.0)
	col.one_way_collision = true
	col.one_way_collision_margin = 10.0
	add_child(col)
	_join()

# 위층 바닥의 판정을 비탈이 물러난 만큼 줄여 이어 붙인다. 그대로 두면 끝을 걸어 나올 때 몸이 한 번 툭 떨어진다.
func _join() -> void:
	var way: float = signf(high.x - low.x)
	for body in get_parent().get_children():
		if not (body is StaticBody2D) or body == self or not body.is_in_group("platform"):
			continue
		for n in body.get_children():
			var s := n as CollisionShape2D
			var box := s.shape as RectangleShape2D if s != null else null
			if box == null:
				continue
			var end: Vector2 = s.global_position + Vector2(-way * box.size.x * 0.5, -box.size.y * 0.5)
			if absf(end.y - high.y) < 1.0 and absf(end.x - high.x) < 2.0:
				deck = Vector2(s.global_position.x - box.size.x * 0.5, s.global_position.x + box.size.x * 0.5)
				var cut := RectangleShape2D.new()
				cut.size = box.size - Vector2(HALF, 0.0)
				s.shape = cut
				s.position.x += way * HALF * 0.5

# 딛고 설 수 있는 윗면의 끝 at 이 이 계단으로 이어지는가. VEIL 이 긋는 줄에서 끝을 표시하지 않는다(StageDark).
static func meets(at: Vector2) -> Flight:
	for f in live:
		if absf(at.y - f.high.y) < 1.0 and absf(at.x - f.high.x) < HALF + 2.0:
			return f
	return null

# 디딤판의 코를 이은 비탈의 높이. 계단 밖에서는 가까운 끝의 높이다.
func line(x: float) -> float:
	return lerpf(low.y, high.y, clampf((x - low.x) / (high.x - low.x), 0.0, 1.0))

# 이 x 에 놓인 디딤판의 차례. 0 은 아래층 바닥, STEPS 는 위층 바닥이다.
func rung(x: float) -> int:
	return clampi(floori((x - low.x) / (high.x - low.x) * float(STEPS) + 0.001), 0, STEPS)

# n 번째 디딤판의 윗면
func top(n: int) -> float:
	return lerpf(low.y, high.y, float(n) / float(STEPS))

# n 번째 디딤판의 가운데. 발을 여기에 놓으면 앞코가 다음 층계에 박히지 않는다. 바닥에서는 x 그대로이다.
func middle(n: int, x: float) -> float:
	return low.x + (float(n) + 0.5) * (high.x - low.x) / float(STEPS) if n > 0 and n < STEPS else x

# 디딤판 하나의 깊이
func deep() -> float:
	return absf(high.x - low.x) / float(STEPS)

func spans(x: float, slack: float = 0.0) -> bool:
	return x > minf(low.x, high.x) - slack and x < maxf(low.x, high.x) + slack

# 비탈의 기울기. 오른쪽으로 오르면 음수다.
func slope() -> float:
	return (high.y - low.y) / (high.x - low.x)

# at 의 바로 밑 deep 안에 계단이나 계단이 닿는 위층 바닥이 있는가. 한 걸음 앞이 오르막이면 발보다 조금 위에 있다.
static func under(at: Vector2, deep: float) -> bool:
	for f in live:
		if (f.spans(at.x, HALF + 2.0) or (at.x > f.deck.x and at.x < f.deck.y)) and f.line(at.x) >= at.y - 24.0 and f.line(at.x) <= at.y + deep:
			return true
	return false

# 위층의 x 가 이 계단으로 이어지는 바닥에 있는가.
func serves(x: float) -> bool:
	return x > deck.x - 40.0 and x < deck.y + 40.0

# at 이 계단 위인가. 발치와 위 끝은 계단이 아니라 그 층의 바닥이다.
static func over(at: Vector2) -> Flight:
	for f in live:
		if f.spans(at.x) and at.y < f.low.y - 2.0 and at.y > f.high.y + 2.0 and at.y < f.line(at.x) + 6.0 and at.y > f.line(at.x) - 34.0:
			return f
	return null

# 이 높이가 속한 층의 바닥. 상자 위에 올라선 사람도 그 상자가 놓인 층에 있다.
static func storey(y: float) -> float:
	var best: float = y
	var off: float = 72.0
	for f in live:
		for top: float in [f.low.y, f.high.y]:
			if absf(top - y) < off:
				off = absf(top - y)
				best = top
	return best

# from 에서 to 로 걸어가려면 지금 어느 x 로 가야 하는가. 같은 층이면 to 의 x 이고, 아니면 다음에 들르는 계단의 끝이다. 길이 없으면 INF.
static func leg(from: Vector2, to: Vector2) -> float:
	var mine: Flight = over(from)
	var its: Flight = over(to)
	from.y = from.y if mine != null else storey(from.y)
	to.y = to.y if its != null else storey(to.y)
	if mine != null:
		if its == mine:
			return to.x
		var past: float = signf(mine.high.x - mine.low.x) * 10.0        # 끝에서 서지 않고 바닥으로 한 걸음 나온다
		return mine.low.x - past if absf(mine.low.y - to.y) <= absf(mine.high.y - to.y) or not mine.serves(to.x) else mine.high.x + past
	if its == null and absf(from.y - to.y) < LEVEL:
		return to.x
	var best: float = INF
	var at: float = INF
	for f in live:
		if its != null and f != its:
			continue
		for k: Array in [[f.low, f.high], [f.high, f.low]]:
			var near: Vector2 = k[0]
			var far: Vector2 = k[1]
			if absf(near.y - from.y) > LEVEL * 0.5 or (its == null and absf(far.y - to.y) > LEVEL):
				continue
			if not f.serves(to.x if near == f.low else from.x) and (near == f.high or its == null):
				continue
			var cost: float = absf(near.x - from.x) + absf(far.x - to.x)
			if cost < best:
				best = cost
				at = near.x if absf(near.x - from.x) > 3.0 else (to.x if its != null else far.x)
	return at

# 계단을 딛는 발. 걷는 몸마다 하나씩 가지고 move_and_slide 의 앞뒤에서 부른다.
class Feet:
	var on: Flight = null              # 지금 딛고 있는 계단
	var near: Flight = null            # 딛고 있거나 이제 막 딛으려는 계단. 발이 몸보다 먼저 닿으므로 그림이 이것을 본다
	var climbing: bool = false         # 바닥에서 계단으로 올라서려 한다. 경비만 쓴다

	func before(body: CharacterBody2D) -> void:
		var at: Vector2 = body.global_position
		var solid: bool = false
		near = null
		for f in Flight.live:
			var firm: bool = false
			if f == on:
				firm = f.spans(at.x, 24.0) and body.velocity.y >= 0.0
			elif not body.is_on_floor():
				firm = body.velocity.y > 0.0 and f.spans(at.x) and at.y <= f.line(at.x) + 2.0
			elif absf(at.y - f.high.y) < 3.0:
				firm = absf(at.x - f.high.x) < 26.0            # 위층의 끝에서 걸어 내려간다
			elif climbing and absf(at.y - f.low.y) < 3.0:
				firm = absf(at.x - f.low.x) < 26.0
			if firm:
				near = f
				solid = true
		body.set_collision_mask_value(5, solid)
		body.floor_snap_length = Flight.SNAP if solid else 1.0
		body.floor_constant_speed = solid          # 오를 때 느려지거나 내려올 때 빨라지지 않고, 비탈을 따라 같은 빠르기로 간다

	func after(body: CharacterBody2D) -> void:
		on = null
		if not body.is_on_floor() or not body.get_collision_mask_value(5):
			return
		var at: Vector2 = body.global_position
		for f in Flight.live:
			if f.spans(at.x, 4.0) and absf(at.y - f.line(at.x)) < 6.0 and absf(at.y - f.high.y) > 1.5 and absf(at.y - f.low.y) > 1.5:
				on = f
