class_name CutRoof
extends MovingPlatform

# 열차의 몸. 지붕은 열차가 달릴 때에도 딛고 설 수 있다. 옆면은 열차가 거의 멈췄거나 요원이 타고 있을 때만 막는다.
# 달려드는 열차의 옆면까지 막으면 치이는 대신 떠밀린다. 치이는 일은 CutTrain 이 자리를 재어 정한다.
# 왼쪽 끝에는 낮은 발판이 하나 붙어 있어, 선로에 떨어진 요원이 거기를 딛고 다시 지붕에 오른다.

var step: Vector2 = Vector2.ZERO         # 이번 물리 틱에 옮긴 거리
var _tops: Array[CollisionShape2D] = []
var _sides: Array[CollisionShape2D] = []
var _open: int = -1                      # 0 아무것도 막지 않는다, 1 지붕만, 2 옆면까지
var _long: float = 0.0
var _cut: Vector2 = Vector2.ZERO         # 뒤와 앞에서 없어진 길이

static func of(long: float, tall: float, stair: Vector2) -> CutRoof:
	var b := CutRoof.new()
	b.sync_to_physics = false
	b.collision_layer = 1
	b.collision_mask = 0
	b.add_to_group("platform")
	b.add_to_group("moving_platform")
	b._long = long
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
	_settle()

func _settle() -> void:
	var none: bool = _long - _cut.x - _cut.y < 1.0
	for i in _tops.size():
		_tops[i].set_deferred("disabled", _open < 1 or none or (i == 1 and _cut.x > 0.0))
	for s in _sides:
		s.set_deferred("disabled", _open < 2 or none)

# 뒤에서 back, 앞에서 ahead 만큼이 없어졌다(CutTrain.lose, plunge). 남은 지붕만 딛는다. 꼬리의 발판은 맨 뒤 칸과 함께 없어진다.
# foot 은 쌓인 돌의 비탈이 바닥 쪽에서 더 나온 만큼이다. 지붕은 그대로 두고 옆면만 그만큼 더 줄인다.
func trim(back: float, ahead: float, foot: float = 0.0) -> void:
	_cut = Vector2(back, ahead)
	for col: CollisionShape2D in [_tops[0], _sides[0]]:
		if col == _sides[0]:
			back += foot
		var left: float = maxf(_long - back - ahead, 1.0)
		var box := col.shape as RectangleShape2D
		box.set_deferred("size", Vector2(left, box.size.y))
		col.set_deferred("position", Vector2(-_long * 0.5 + back + left * 0.5, col.position.y))
	_settle()

# 옮기는 일은 CutTrain 이 요원보다 먼저 한다.
func _physics_process(_delta: float) -> void:
	pass

func step_motion(_delta: float) -> Vector2:
	return step
