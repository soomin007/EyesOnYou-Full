class_name CutProp
extends StaticBody2D

# 금이 가 휜 통나무 동발. 위험하다고 노란 띠를 둘러 두었다. 한 발 맞거나 열차에 치이면 부러지고, 그것이 받치던 천장이 바로 밑으로 떨어진다(CutMine.Heap).
# 달아나면서 총을 쏠 까닭을 준다. 앞을 막은 경비를 한 발로 묻을 수 있다. 대신 넘어야 할 돌무더기가 하나 남는다.
# 지나는 길을 막지 않고, 요원의 총알만 맞는다.

signal snapped

const PAGE: String = "slump"
const TALL: float = 472.0
const SNAP: float = 214.0                # 부러지는 높이(tools/bake/Slump.gd)
const WOOD: Color = Color(0.78, 0.60, 0.36)

var broken: bool = false
var _t: float = 0.0
var _way: float = 1.0
var _whole: MeshInstance2D = null
var _low: MeshInstance2D = null
var _top: MeshInstance2D = null

static func of(host: Node, x: float, ground: float) -> CutProp:
	var c := CutProp.new()
	c.position = Vector2(x, ground)
	c.z_index = -1
	c.collision_layer = 4
	c.collision_mask = 0
	c.add_to_group("boss_hittable")
	c.add_to_group("cut_prop")
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(20.0, TALL)
	col.shape = box
	col.position = Vector2(3.0, -TALL * 0.5)
	c.add_child(col)
	host.add_child(c)
	return c

func _ready() -> void:
	if not BakedDevice.here(PAGE):
		return
	_whole = _piece("prop_whole")
	_low = _piece("prop_low")
	_top = _piece("prop_top")
	_low.visible = false
	_top.visible = false

func _piece(id: String) -> MeshInstance2D:
	var m: MeshInstance2D = BakedDevice.show(BakedDevice.new().part(id).mesh(), PAGE)
	add_child(m)
	return m

func take_damage(_amount: int, from_dir: int = 0) -> void:
	snap(float(from_dir) if from_dir != 0 else 1.0)

func snap(way: float) -> void:
	if broken:
		return
	broken = true
	_way = way
	_t = 0.0
	set_deferred("collision_layer", 0)
	remove_from_group("boss_hittable")
	var at: Vector2 = position + Vector2(5.0, -SNAP)
	SfxPlayer.play_at("panel_fall", at, -1.0, 1.55)
	Fx.shards(get_parent(), at, WOOD, 1.4)
	Fx.smoke_pop(get_parent(), at, 0.8, Color(0.52, 0.45, 0.36))
	if _whole != null:
		_whole.visible = false
		_low.visible = true
		_top.visible = true
	queue_redraw()
	snapped.emit()

# 밑동은 맞은 쪽으로 쓰러져 눕고, 위 토막은 천장과 함께 떨어진다.
func _physics_process(delta: float) -> void:
	if not broken or _t > 1.4:
		return
	_t += delta
	queue_redraw()
	if _low == null:
		return
	var f: float = clampf(_t / 0.55, 0.0, 1.0)
	_low.rotation = _way * 1.46 * f * f
	var s: float = maxf(0.0, _t - 0.12)
	_top.position.y = minf(1500.0 * s * s, TALL * 0.55)
	_top.rotation = -_way * 0.5 * minf(s * 2.0, 1.0)
	_top.visible = s < 0.5

# 구운 그림이 없을 때.
func _draw() -> void:
	if _whole != null:
		return
	if not broken:
		draw_line(Vector2.ZERO, Vector2(7.0, -SNAP), WOOD.darkened(0.45), 18.0)
		draw_line(Vector2(7.0, -SNAP), Vector2(1.0, -TALL), WOOD.darkened(0.45), 18.0)
		draw_line(Vector2(3.0, -92.0), Vector2(3.0, -110.0), Color(0.86, 0.66, 0.12), 20.0)
	else:
		draw_line(Vector2.ZERO, Vector2(0.0, -SNAP).rotated(_way * 1.46 * minf(_t / 0.55, 1.0)), WOOD.darkened(0.45), 18.0)
