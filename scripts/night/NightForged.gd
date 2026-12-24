class_name NightForged
extends BackBufferCopy

# 남이 VEIL 의 눈에 그려 넣은 거짓 경비. 몸도 그림자도 없고 총알이 지나간다. VEIL 은 진짜로 믿고 윤곽과 시야를 그려 주고 총도 겨눠 준다.
# 진짜 경비의 윤곽 속에는 몸이 있고, 이 윤곽 속에는 뒤의 방이 그대로 보인다. 요원이 눈으로 알아챌 수 있는 단 하나의 차이다.
# 이 노드는 그림이 그려지기 직전에 뒤의 방을 떠 둔다. 속을 비우는 일은 night_hollow.gdshader 가 한다.

const BOX: Rect2 = Rect2(-64.0, -92.0, 128.0, 104.0)

static func make(e: Enemy, host: Node) -> void:
	e.harmless = true
	e.deaf = true
	e.collision_layer = 0
	e.set_meta("forged", 0.0)
	var rig := e.visual as ActorRig
	if rig != null and rig.baked != "":
		rig.mat.shader = load("res://assets/shaders/night_hollow.gdshader") as Shader
		var copy := NightForged.new()
		copy.copy_mode = BackBufferCopy.COPY_MODE_RECT
		rig.add_child(copy)
		rig.move_child(copy, 0)
	for n in host.get_children():
		var s := n as GroundShadow
		if s != null and s.target == e:
			s.queue_free()

# RECT 방식은 GL Compatibility 에서 rect 를 화면 좌표로 읽는다(FalseVeilRig._copy_rect 와 같다).
func _process(_delta: float) -> void:
	rect = (get_viewport().get_final_transform() * get_global_transform_with_canvas() * BOX).grow(24.0)
