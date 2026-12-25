class_name DrillDoor
extends Node2D

# 방의 출구에 내려온 철문. 방의 일이 끝나면 위의 통으로 감겨 올라가고, 통에 달린 등이 붉은빛에서 초록빛으로 바뀐다.
# 원점은 문턱의 가운데다. 구운 방에 그려진 문(가로 60, 세로 148)을 덮는다. 물류 창고의 철문과 같은 조각으로 그려서 움직이는 문임을 알아본다.

const WIDE: float = 68.0
const TALL: float = 150.0
const FOOT: float = 192.0                # 문짝 조각의 키. 통보다 위로 나온 데는 그리지 않는다
const SHUT := Color(1.0, 0.30, 0.24)
const FREE := Color(0.36, 0.95, 0.56)

var _leaf: Node2D = null
var _lamp: Node2D = null
var _low: float = 0.0                    # 닫혀 있을 때 문짝의 높이

func _ready() -> void:
	z_index = -3
	if BakedDevice.here("common"):
		_leaf = BakedDevice.new().part("slab_foot", Vector2(0.0, -FOOT), {"roof": global_position.y - TALL, "grow": Vector2(WIDE / 48.0, 1.0)}).commit(self, 0, "ExitLeaf")
	else:
		_low = -TALL * 0.5
		_leaf = DeviceArt.shutter_leaf(self, WIDE, TALL)
		_leaf.position.y = _low
	if BakedDevice.here("still"):          # 문짝이 감겨 들어가는 통
		var b := BakedDevice.new()
		b.strip("pipe", Vector2(-WIDE * 0.5 - 8.0, -TALL - 10.0), WIDE + 16.0, 0.0)
		b.part("pipe_box", Vector2(-WIDE * 0.5 - 6.0, -TALL - 10.0))
		b.part("pipe_box", Vector2(WIDE * 0.5 + 6.0, -TALL - 10.0))
		b.commit(self, 1, "ExitDrum")
	_lamp = DeviceArt.lamp(self, Vector2(0.0, -TALL - 9.0), 20.0, 6.0, SHUT, 1, 20.0)

func lift() -> void:
	SfxPlayer.play_at("shutter", global_position, 2.0, 1.0)
	var tw: Tween = create_tween()
	tw.tween_property(_leaf, "position:y", _low - TALL, 0.55).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		_leaf.visible = false
		DeviceArt.set_lamp(_lamp, FREE)
		SfxPlayer.play_at("gate_unlock", global_position, -4.0, 1.1))
