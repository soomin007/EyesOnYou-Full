class_name CutAlarm
extends Node2D

# 경보가 울리는 방의 붉은 빛(방 자료의 "alarm"). 경광등이 벽을 한쪽으로 훑고 지나간다. 깜박이지 않으므로 눈이 피로하지 않다.
# 요원이 뛰는 쪽으로 흘러가 어디로 가야 하는지도 알려 준다.

const RED: Color = Color(1.0, 0.16, 0.10)
const TURN: float = 2.8              # 벽을 한 번 훑는 데 걸리는 시간

var _t: float = 0.0
var _way: float = 1.0

static func of(host: Node2D, way: float) -> void:
	var a := CutAlarm.new()
	a._way = way
	host.add_child(a)

func _process(delta: float) -> void:
	_t += delta
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam == null:
		return
	var eye: Vector2 = cam.get_screen_center_position()
	for i in 2:                          # 화면에 하나가 늘 걸려 있도록 반 바퀴 어긋난 둘
		var k: float = fposmod(_t / TURN + 0.5 * float(i), 1.0)
		FxLight.hold(eye + Vector2(lerpf(-1100.0, 1100.0, k) * _way, -210.0), RED, 0.95 * sin(k * PI), 560.0, 90.0)
