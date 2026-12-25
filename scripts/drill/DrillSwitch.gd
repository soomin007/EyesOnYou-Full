class_name DrillSwitch
extends StaticBody2D

# 총으로 쏘는 붉은 스위치. 살아 있을 때만 총알이 맞고, 죽어 있을 때는 그냥 지나간다. 맞으면 hit 를 부른다.
# 스위치에서 장치까지 가는 전선이 함께 켜져서, 무엇이 무엇을 움직이는지 눈으로 따라갈 수 있다.

const SIZE: Vector2 = Vector2(30.0, 52.0)
const DEAD: Color = Color(0.20, 0.055, 0.05)

var hit: Callable = Callable()
var live: bool = false
var _face: Node2D = null
var _wire: Node2D = null
var _t: float = 0.0

# wire 는 이 스위치에서 장치까지의 전선(부모의 좌표)이다.
func setup(at: Vector2, wire: PackedVector2Array, on_hit: Callable) -> void:
	position = at
	hit = on_hit
	collision_layer = 0
	collision_mask = 0
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = SIZE
	col.shape = box
	add_child(col)
	_box()
	_wire = DeviceArt.signal_line(get_parent(), wire, -1, DEAD)
	_face = DeviceArt.lamp(self, Vector2(0.0, -4.0), 19.0, 27.0, DEAD, 0, 20.0)

# 스위치의 상자. 철문의 아래쪽을 잘라 쓴다. 문과 같은 쇠에 같은 노란 줄무늬라서 이 문의 스위치로 보인다.
func _box() -> void:
	if BakedDevice.here("common"):
		var b := BakedDevice.new()
		b.shade(Vector2.ZERO, SIZE.x * 0.9, SIZE.y * 0.75, 0.42, 1.0)
		b.part("slab_foot", Vector2(0.0, SIZE.y * 0.5 - DrillDoor.FOOT), {"roof": global_position.y - SIZE.y * 0.5, "grow": Vector2(SIZE.x / 48.0, 1.0)})
		b.commit(self, 0, "SwitchBox")
		return
	var p := MeshPainter.new()
	var s: Color = DeviceArt.STEEL
	p.rect_v(-SIZE.x * 0.5, -SIZE.y * 0.5, SIZE.x, SIZE.y, s.lightened(0.10), s.darkened(0.45))
	BackdropProps.hazard_band(p, -SIZE.x * 0.5, SIZE.y * 0.5 - 8.0, SIZE.x, 8.0, DeviceArt.AMBER, DeviceArt.INK, 9.0)
	p.commit(self, 0, "SwitchBox")

func wake(on: bool) -> void:
	if on == live:
		return
	live = on
	_t = 0.0
	collision_layer = 4 if on else 0
	DeviceArt.set_lamp(_face, DeviceArt.DANGER if on else DEAD)
	DeviceArt.set_lamp(_wire, DeviceArt.DANGER if on else DEAD)
	if on:
		SfxPlayer.play_at("light_clunk", global_position, 0.0, 1.7, "drill_switch")

func _process(delta: float) -> void:
	if live:
		_t += delta
		FxLight.hold(global_position, DeviceArt.DANGER, 2.6 + 1.6 * exp(-_t * 5.0), 230.0, 26.0)

func hit_by_bullet() -> void:
	if live:
		hit.call()
