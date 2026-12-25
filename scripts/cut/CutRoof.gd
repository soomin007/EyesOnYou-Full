class_name CutRoof
extends MovingPlatform

# 열차의 몸. 지붕은 열차가 달릴 때에도 딛고 설 수 있다. 옆면은 열차가 거의 멈췄거나 요원이 타고 있을 때만 막는다.
# 달려드는 열차의 옆면까지 막으면 치이는 대신 떠밀린다. 치이는 일은 CutTrain 이 자리를 재어 정한다.
# 왼쪽 끝에는 낮은 발판이 하나 붙어 있어, 선로에 떨어진 요원이 거기를 딛고 다시 지붕에 오른다.

var step: Vector2 = Vector2.ZERO         # 이번 물리 틱에 옮긴 거리
var _tops: Array[CollisionShape2D] = []
var _sides: Array[CollisionShape2D] = []
var _open: int = -1                      # 0 아무것도 막지 않는다, 1 지붕만, 2 옆면까지

static func of(long: float, tall: float, stair: Vector2) -> CutRoof:
	var b := CutRoof.new()
	b.sync_to_physics = false
	b.collision_layer = 1
	b.collision_mask = 0
	b.add_to_group("platform")
	b.add_to_group("moving_platform")
	b._tops.append(b._solid(Rect2(-long * 0.5, -tall, long, 24.0)))
	b._tops.append(b._solid(Rect2(-long * 0.5 - stair.x, -stair.y, stair.x + 4.0, 24.0)))
	for t in b._tops:
		t.one_way_collision = true
	b._sides.append(b._solid(Rect2(-long * 0.5, -tall + 8.0, long, tall - 8.0)))
	return b

func _solid(r: Rect2) -> CollisionShape2D:
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	col.shape = box
	col.position = r.get_center()
	add_child(col)
	return col

func hold(how: int) -> void:
	if how == _open:
		return
	_open = how
	for t in _tops:
		t.set_deferred("disabled", how < 1)
	for s in _sides:
		s.set_deferred("disabled", how < 2)

# 옮기는 일은 CutTrain 이 요원보다 먼저 한다.
func _physics_process(_delta: float) -> void:
	pass

func step_motion(_delta: float) -> Vector2:
	return step
