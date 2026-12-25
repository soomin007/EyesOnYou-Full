class_name FinalChip
extends Node2D

# 부서진 발판과 추의 조각 하나. 떨어져 한 번 튀고 바닥에 누웠다가 사라진다. 요원을 막지 않으므로 오래 남겨 두지 않는다.

const G: float = 1500.0

var v: Vector2 = Vector2.ZERO
var spin: float = 0.0
var low: float = 0.0                     # 조각의 가운데가 내려갈 수 있는 높이
var _t: float = 0.0
var _down: float = -1.0                  # 바닥에 닿은 뒤로 흐른 시간

# who 는 구운 방의 부품 이름이다. 구운 그림을 쓰지 않으면 아무것도 놓지 않는다.
static func throw(under: Node, who: String, at: Vector2, push: Vector2, turn: float, floor_y: float, half: float, z: int) -> void:
	var c := FinalChip.new()
	if FinalWork.part_of(c, who, Vector2.ZERO, 0) == null:
		c.free()
		return
	c.position = at
	c.v = push
	c.spin = turn
	c.low = floor_y - half
	c.z_index = z
	under.add_child(c)
	c.reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	_t += delta
	v.y += G * delta
	position += v * delta
	rotation += spin * delta
	if position.y > low:
		position.y = low
		if _down < 0.0:
			_down = 0.0
			Fx.land_dust(get_parent(), Vector2(position.x, low + 8.0), 0.35)
		v = Vector2(v.x * 0.45, -absf(v.y) * 0.24 if absf(v.y) > 130.0 else 0.0)
		spin *= 0.4
	if _down >= 0.0:
		_down += delta
		modulate.a = 1.0 - smoothstep(0.7, 1.3, _down)
		if _down > 1.3:
			queue_free()
