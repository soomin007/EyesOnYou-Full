class_name FinalDeck
extends StaticBody2D

# 가운데 발판. 끌려 내려온 두건이 두 번쯤 얹히고, 둘째 장의 끝에 떨어진 배선 고리에 부서진다.

const AT: Vector3 = Vector3(500.0, 780.0, 424.0)      # 왼쪽 끝, 오른쪽 끝, 윗면. 바닥에서 두 번 뛰어 넉넉히 닿는 높이다

# 부서질 때의 조각들. 발판의 가운데 윗면에서 잰 제자리다(docs/design/final_boss.md 의 "부품의 이름과 기준점").
const CHIPS: Array[Vector2] = [Vector2(-112.0, 13.0), Vector2(-60.0, 13.0), Vector2(-17.5, 13.0), Vector2(18.5, 13.0), Vector2(62.5, 13.0), Vector2(113.5, 13.0),
	Vector2(-14.0, 8.0), Vector2(6.0, 20.0), Vector2(-28.0, 30.0)]

var dents: int = 0                       # 두건이 얹힌 횟수. 그만큼 휜 그림을 쓴다
var _bounce: float = 0.0
var _art: Array[Node2D] = []             # 온전한 것, 조금 처진 것, 금이 간 것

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
	d.z_index = -4
	return d

func _ready() -> void:
	for i in 3:
		var n: Node2D = FinalWork.part_of(self, "deck_%d" % i, Vector2(0.0, -12.0), 0)
		if n != null:
			_art.append(n)
	_pick()

func _pick() -> void:
	for i in _art.size():
		_art[i].visible = i == mini(dents, _art.size() - 1)

func take_weight() -> void:
	dents += 1
	_bounce = 1.0
	_pick()

func _process(delta: float) -> void:
	if _bounce > 0.0:
		_bounce = maxf(0.0, _bounce - delta * 2.4)
		for n in _art:
			n.position.y = -12.0 + 5.0 * sin(_bounce * 9.0) * _bounce
		queue_redraw()

func _draw() -> void:
	if not _art.is_empty():
		return
	var w: float = AT.y - AT.x
	var sag: float = 5.0 * float(dents) + 7.0 * sin(_bounce * 9.0) * _bounce
	draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.5, -12.0), Vector2(0.0, -12.0 + sag * 0.2), Vector2(w * 0.5, -12.0), Vector2(w * 0.5, 12.0),
		Vector2(0.0, 12.0 + sag), Vector2(-w * 0.5, 12.0)]), Color(0.34, 0.37, 0.43))

func shatter() -> void:
	var at: Vector2 = global_position
	for i in CHIPS.size():
		var side: float = signf(CHIPS[i].x + 0.1)
		FinalChip.throw(get_parent(), "chip_%d" % i, Vector2(AT.x + AT.y, 2.0 * AT.z) * 0.5 + CHIPS[i], Vector2(side * (30.0 + 9.0 * float(i % 4)), 40.0 + 30.0 * float(i % 3)),
			side * -(0.6 + 0.35 * float(i % 3)), FinalStage.FLOOR, 12.0, -4)
	for i in 5:
		Fx.shards(get_parent(), at + Vector2(-112.0 + 56.0 * float(i), 0.0), Color(0.42, 0.46, 0.53), 1.5, FinalStage.FLOOR - at.y)
	Fx.rubble(get_parent(), at, 2.2)
	queue_free()
