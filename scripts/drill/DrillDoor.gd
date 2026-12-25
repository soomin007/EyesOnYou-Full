class_name DrillDoor
extends Node2D

# 방의 출구에 내려온 셔터. 방의 일이 끝나면 위의 통으로 감겨 올라가고, 통에 달린 등이 붉은빛에서 초록빛으로 바뀐다.
# 원점은 문턱의 가운데다. 구운 방에 그려진 문(가로 60, 세로 148)을 덮는다.

const WIDE: float = 68.0
const TALL: float = 150.0
const SLAT: float = 11.0
const SHUT := Color(1.0, 0.30, 0.24)
const FREE := Color(0.36, 0.95, 0.56)

var up: float = 0.0                      # 얼마나 올라갔는가(0~1)
var _lamp: Node2D = null

func _ready() -> void:
	z_index = -3
	_lamp = DeviceArt.lamp(self, Vector2(0.0, -TALL - 11.0), 20.0, 5.0, SHUT, 1, 20.0)

func lift() -> void:
	SfxPlayer.play_at("shutter", global_position, 2.0, 1.0)
	var tw: Tween = create_tween()
	tw.tween_method(_roll, 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		DeviceArt.set_lamp(_lamp, FREE)
		SfxPlayer.play_at("gate_unlock", global_position, -4.0, 1.1))

func _roll(u: float) -> void:
	up = u
	queue_redraw()

func _draw() -> void:
	var x: float = -WIDE * 0.5
	var foot: float = -TALL * up
	var steel := Color(0.150, 0.172, 0.200)
	if up < 1.0:
		var y: float = foot
		while y > -TALL:
			var h: float = minf(SLAT, y + TALL)
			var top: float = y - h
			draw_rect(Rect2(x, top, WIDE, h), steel)
			draw_rect(Rect2(x, top, WIDE, minf(h, 3.0)), steel.lightened(0.22))
			draw_rect(Rect2(x, y - minf(h, 2.0), WIDE, minf(h, 2.0)), Color(0.02, 0.025, 0.032))
			y -= SLAT
		draw_rect(Rect2(x - 1.0, foot - 8.0, WIDE + 2.0, 8.0), Color(0.60, 0.44, 0.16))      # 아래 끝의 노란 턱
		draw_rect(Rect2(x - 1.0, foot - 2.5, WIDE + 2.0, 2.5), Color(0.05, 0.05, 0.05))
		draw_rect(Rect2(x, -TALL, 5.0, TALL + foot), Color(0.0, 0.0, 0.0, 0.35))
		draw_rect(Rect2(x + WIDE - 9.0, -TALL, 9.0, TALL + foot), Color(0.0, 0.0, 0.0, 0.42))
	draw_rect(Rect2(x - 6.0, -TALL - 20.0, WIDE + 12.0, 20.0), Color(0.115, 0.130, 0.152))    # 셔터가 감기는 통
	draw_rect(Rect2(x - 6.0, -TALL - 20.0, WIDE + 12.0, 2.0), Color(0.30, 0.34, 0.39))
	draw_rect(Rect2(x - 6.0, -TALL - 2.0, WIDE + 12.0, 2.0), Color(0.0, 0.0, 0.0, 0.7))
