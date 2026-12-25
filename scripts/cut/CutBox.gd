class_name CutBox
extends StaticBody2D

# 접속함. 설비로 내려오는 케이블이 여기에 꽂혀 있다. 세 번 맞으면 뜯기고 케이블이 끊긴다.
# 총알의 세기는 세지 않는다. 한 발은 한 발이다. 스킬을 어떻게 키웠든 같은 손맛으로 끊기게 하려는 것이다.
# 요원의 줄에 선 물건이라 총알이 와서 맞는다. 뜯긴 함은 바닥으로 떨어져, 달리거나 뛰는 요원의 길을 막지 않는다.

signal cut
signal jolted

const NEED: int = 3
const SIZE: Vector2 = Vector2(40.0, 46.0)

var left: int = NEED
var done: bool = false
var glow: float = 0.0                    # 방금 맞은 빛(0~1)
var tint: Color = CutCable.VIOLET        # 꽂힌 케이블의 빛
var home: Vector2 = Vector2.ZERO         # 달려 있던 자리. VEIL 의 빛은 떨어진 함이 아니라 이 자리의 소켓으로 간다
var _lean: float = 0.0                   # 맞을 때마다 조금씩 비뚤어진다
var _v: Vector2 = Vector2.ZERO
var _spin: float = 0.0
var _floor: float = INF

static func of(at: Vector2) -> CutBox:
	var b := CutBox.new()
	b.position = at
	b.home = at
	b.collision_layer = 4
	b.collision_mask = 0
	b.add_to_group("boss_hittable")
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = SIZE
	col.shape = r
	b.add_child(col)
	return b

func take_damage(_amount: int, from_dir: int = 0) -> void:
	if done:
		return
	left -= 1
	glow = 1.0
	if left > 0:
		_lean += 0.09 * float(from_dir if from_dir != 0 else 1)
		SfxPlayer.play_at("bullet_impact_enemy", global_position, 1.0, 1.1 + 0.14 * float(NEED - left))
		jolted.emit()
		queue_redraw()
		return
	done = true
	collision_layer = 0
	remove_from_group("boss_hittable")
	cut.emit()

# 뜯겨서 떨어진다. push 는 총알이 밀어낸 쪽, floor_y 는 바닥이다.
func drop(push: float, floor_y: float) -> void:
	_v = Vector2(push * 150.0, -210.0)
	_spin = push * 7.0
	_floor = floor_y - SIZE.x * 0.42

func _physics_process(delta: float) -> void:
	if glow > 0.0:
		glow = maxf(0.0, glow - delta * 5.0)
		queue_redraw()
	if not is_finite(_floor):
		return
	_v.y += 1400.0 * delta
	position += _v * delta
	_lean += _spin * delta
	if position.y >= _floor:
		position.y = _floor
		_v = Vector2(_v.x * 0.5, -absf(_v.y) * 0.32)
		_spin *= 0.5
		if absf(_v.y) < 60.0:
			_floor = INF
			_lean = PI * 0.5 * signf(_lean)      # 옆으로 누워 멈춘다
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _lean)
	var b := Rect2(-SIZE * 0.5, SIZE)
	draw_rect(b, Color(0.25, 0.255, 0.285) if not done else Color(0.11, 0.115, 0.13))
	draw_rect(b, Color(0.46, 0.48, 0.54).lerp(Color.WHITE, glow), false, 2.0)
	draw_rect(Rect2(-12.0, -14.0, 24.0, 5.0), tint if not done else Color(0.06, 0.06, 0.07))
