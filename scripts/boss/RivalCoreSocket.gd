class_name RivalCoreSocket
extends Node2D
# 원래 Stage.gd 내부 클래스(_P2CoreSocket) · 2026-09-11 분리.
# P2 제어 코어 · 낮은 돔 소켓(수평 실루엣). P1 관측 안테나(수직 마스트)와 실루엣 어휘를
# 일부러 바꾼다(known_issues "수직 기둥" 규칙 · "P2가 P1과 별 차이 없다" 사용자 2026-08-17).

var _t: float = 0.0
var _collapsed: bool = false
var _col_t: float = 0.0
var _jolt_t: float = 0.0   # 피격 흔들림(타격감)

func collapse() -> void:
	_collapsed = true

func jolt() -> void:
	_jolt_t = 0.22

func _ready() -> void:
	z_index = -1   # 노드(장치) 뒤에 깔리는 소켓
	RivalSocketRig.new().mount(self, "rival_socket")

func _process(delta: float) -> void:
	_t += delta
	_jolt_t = maxf(0.0, _jolt_t - delta)
	if _collapsed:
		_col_t += delta
	queue_redraw()

# 받침과 껍질은 RivalSocketRig 가 그린다. 여기서는 무너질 때 퍼지는 파문만 그린다.
func _draw() -> void:
	if _collapsed and _col_t < 0.8:
		var k: float = _col_t / 0.8
		draw_arc(Vector2(0.0, -18.0), 26.0 + 110.0 * k, 0.0, TAU, 44, Color(0.85, 0.60, 1.0, 0.20 * (1.0 - k)), 9.0, true)
		draw_arc(Vector2(0.0, -18.0), 26.0 + 110.0 * k, 0.0, TAU, 44, Color(0.90, 0.70, 1.0, 0.55 * (1.0 - k)), 2.0, true)
