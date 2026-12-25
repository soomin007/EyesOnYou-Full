class_name DroneWay
extends RefCounted

# 드론이 발판을 뚫지 않고 돌아가는 길.
# 발판은 위에서 내려오는 것만 막는 판정이라 옆이나 밑에서 온 드론은 그 속을 그냥 지나간다. 방의 그림에서는 발판이 두께가 있는 판이므로,
# 그대로 두면 드론이 판에 반쯤 박힌 채로 미끄러진다. 그래서 발판마다 몸이 스치지 않을 만큼 넓힌 네모를 두고 그 모서리를 돌아간다.
# 벽과 바닥처럼 사방이 막힌 것은 move_and_slide 가 알아서 막으므로 여기서 보지 않는다.

const BODY: Vector2 = Vector2(26.0, 21.0)     # 발판에서 몸의 한가운데까지 두는 거리. 드론의 판정(42x32)의 반에 5 를 더했다
const EASE: float = 4.0                       # 넓힌 네모에 이만큼까지 들어가는 것은 스친 것으로 치지 않는다. 모서리를 돌 때 걸리지 않게 한다
const TOUCH: float = 3.0                      # 모서리에 이만큼 다가가면 다음 모서리로 간다
const KEEP: float = 40.0                      # 두 길이 비슷하면 가던 쪽으로 계속 간다

var e: Enemy = null
var _boxes: Array[Rect2] = []
var _shut: Array[int] = []                    # 그 네모의 옆이 벽에 막혀 지나갈 수 없는가. 1 은 왼쪽, 2 는 오른쪽
var _known: bool = false
var _last: Vector2 = Vector2.INF

func _init(owner: Enemy) -> void:
	e = owner

# 떠 있을 자리를 고른다. 그 자리에 발판이 있으면 바로 밑으로 내린다. 위로 올리면 요원의 총이 닿지 않는다.
func perch(goal: Vector2) -> Vector2:
	if not _known:
		_learn()
	for box in _boxes:
		if box.grow(-EASE).has_point(goal):
			goal.y = box.end.y
	return goal

# goal 로 곧장 날면 발판을 뚫게 되는가. 그러면 먼저 들를 자리를, 아니면 goal 을 그대로 준다.
func toward(goal: Vector2) -> Vector2:
	var at: Vector2 = e.global_position
	var first: int = -1
	var least: float = INF
	for i in _boxes.size():
		var box: Rect2 = _boxes[i].grow(-EASE)
		if _shut[i] != 3 and box.has_point(at):
			return Vector2(at.x, _boxes[i].position.y if at.y < box.get_center().y else _boxes[i].end.y)   # 이미 걸쳐 있다. 가까운 쪽으로 빠져나온다
		var t: float = _cut(at, goal, box)
		if t < least:
			least = t
			first = i
	if first < 0:
		_last = Vector2.INF
		return goal
	_last = _corner(at, goal, _boxes[first], _shut[first])
	return _last

# 네모를 도는 두 길 가운데 짧은 쪽의 첫 모서리. 양옆이 다 막혔으면 돌아갈 길이 없으므로 전처럼 뚫고 간다.
func _corner(at: Vector2, goal: Vector2, box: Rect2, shut: int) -> Vector2:
	var inner: Rect2 = box.grow(-EASE)
	var c: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]   # 왼쪽 위부터 시계 방향
	var open: Array[bool] = [shut & 1 == 0, shut & 2 == 0, shut & 2 == 0, shut & 1 == 0]
	var best: Vector2 = goal
	var least: float = INF
	for i in 4:
		if not open[i] or at.distance_to(c[i]) < TOUCH or _cut(at, c[i], inner) < INF:
			continue
		var rest: float = c[i].distance_to(goal)
		if _cut(c[i], goal, inner) < INF:
			rest = INF
			for step in [1, 3]:
				var j: int = (i + int(step)) % 4
				if open[j]:
					rest = minf(rest, c[i].distance_to(c[j]) + c[j].distance_to(goal) + (0.0 if _cut(c[j], goal, inner) == INF else box.size.x))
		var cost: float = at.distance_to(c[i]) + rest - (KEEP if c[i] == _last else 0.0)
		if cost < least:
			least = cost
			best = c[i]
	return best

# from 에서 to 로 가는 곧은 길이 네모에 들어서는 자리(0~1). 지나지 않으면 INF.
static func _cut(from: Vector2, to: Vector2, box: Rect2) -> float:
	var way: Vector2 = to - from
	var near: float = 0.0
	var far: float = 1.0
	for axis in 2:
		if absf(way[axis]) < 0.001:
			if from[axis] <= box.position[axis] or from[axis] >= box.end[axis]:
				return INF
			continue
		var a: float = (box.position[axis] - from[axis]) / way[axis]
		var b: float = (box.end[axis] - from[axis]) / way[axis]
		near = maxf(near, minf(a, b))
		far = minf(far, maxf(a, b))
	return near if near < far else INF

# 방의 발판을 한 번 읽어 둔다. 움직이는 발판은 뺀다. 드론이 하나도 지나갈 수 없는 틈으로 나뉜 발판은 하나로 친다.
func _learn() -> void:
	_known = true
	for node in e.get_tree().get_nodes_in_group("platform"):
		if not (node is StaticBody2D) or node.is_in_group("moving_platform"):
			continue
		for child in node.get_children():
			var cs := child as CollisionShape2D
			if cs != null and not cs.disabled and cs.shape is RectangleShape2D:
				var size: Vector2 = (cs.shape as RectangleShape2D).size
				_boxes.append(Rect2(cs.global_position - size * 0.5 - BODY, size + BODY * 2.0))
	var i: int = 0
	while i < _boxes.size():
		var j: int = i + 1
		while j < _boxes.size():
			if _boxes[i].intersects(_boxes[j]):
				_boxes[i] = _boxes[i].merge(_boxes[j])
				_boxes.remove_at(j)
				j = i + 1                         # 커진 네모가 앞에서 지나친 것과 닿을 수 있다
			else:
				j += 1
		i += 1
	for box in _boxes:
		var y: float = box.get_center().y
		var left: float = box.position.x + BODY.x
		var right: float = box.end.x - BODY.x
		_shut.append((0 if e.is_clear(Vector2(left - 1.0, y), Vector2(left - BODY.x * 2.0, y)) else 1)
				+ (0 if e.is_clear(Vector2(right + 1.0, y), Vector2(right + BODY.x * 2.0, y)) else 2))
