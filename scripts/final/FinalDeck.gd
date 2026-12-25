class_name FinalDeck
extends StaticBody2D

# 가운데 발판. 끌려 내려온 머리가 두 번쯤 얹히고, 둘째 장의 끝에 떨어진 고리에 부서진다.

const AT: Vector3 = Vector3(500.0, 780.0, 404.0)      # 왼쪽 끝, 오른쪽 끝, 윗면

var dents: int = 0                       # 머리가 얹힌 횟수. 그만큼 휜 모습으로 그린다
var _bounce: float = 0.0

static func of() -> FinalDeck:
	var d := FinalDeck.new()
	d.collision_layer = 1
	d.add_to_group("platform")
	d.position = Vector2((AT.x + AT.y) * 0.5, AT.z + 12.0)
	var col := CollisionShape2D.new()
	col.one_way_collision = true
	var r := RectangleShape2D.new()
	r.size = Vector2(AT.y - AT.x, 24.0)
	col.shape = r
	d.add_child(col)
	d.z_index = -1
	return d

func take_weight() -> void:
	dents += 1
	_bounce = 1.0

func _process(delta: float) -> void:
	if _bounce > 0.0:
		_bounce = maxf(0.0, _bounce - delta * 2.4)
		queue_redraw()

func _draw() -> void:
	var w: float = AT.y - AT.x
	var sag: float = 5.0 * float(dents) + 7.0 * sin(_bounce * 9.0) * _bounce
	draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.5, -12.0), Vector2(0.0, -12.0 + sag * 0.2), Vector2(w * 0.5, -12.0), Vector2(w * 0.5, 12.0),
		Vector2(0.0, 12.0 + sag), Vector2(-w * 0.5, 12.0)]), Color(0.34, 0.37, 0.43))

func shatter() -> void:
	var at: Vector2 = global_position
	for i in 5:
		Fx.shards(get_parent(), at + Vector2(-112.0 + 56.0 * float(i), 0.0), Color(0.42, 0.46, 0.53), 1.5, FinalStage.FLOOR - at.y)
	Fx.rubble(get_parent(), at, 2.2)
	queue_free()
