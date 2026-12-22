class_name RivalCoreSocket
extends Node2D
# 원래 Stage.gd 내부 클래스(_P2CoreSocket) · 2026-09-11 분리.
# P2 제어 코어 · 낮은 돔 소켓(수평 실루엣). P1 관측 안테나(수직 마스트)와 실루엣 어휘를
# 일부러 바꾼다(known_issues "수직 기둥" 규칙 · "P2가 P1과 별 차이 없다" 사용자 2026-08-17).
# 받침과 껍질과 핵의 빛은 RivalSocketRig 가 아래 값을 읽어 그린다. 이 파일은 상태와 무너지는 순간의 파열만 맡는다.

var _collapsed: bool = false
var _col_t: float = 0.0
var _jolt_t: float = 0.0   # 피격 흔들림(타격감)

func collapse() -> void:
	if not _collapsed:
		var at: Vector2 = global_position + Vector2(0.0, -20.0)
		Fx.shockwave(get_parent(), at, 136.0, Color(0.85, 0.60, 1.0))
		Fx.spark_shower(get_parent(), at, 1.2, Color(1.0, 0.80, 0.55))
		Fx.smoke_pop(get_parent(), at, 1.0, Color(0.24, 0.22, 0.28), 20.0)
		Fx.shards(get_parent(), at, Color(0.30, 0.27, 0.38), 1.2, 20.0)
	_collapsed = true

func jolt() -> void:
	_jolt_t = 0.22

func _ready() -> void:
	z_index = -1   # 노드(장치) 뒤에 깔리는 소켓
	RivalSocketRig.new().mount(self, "rival_socket")

func _process(delta: float) -> void:
	_jolt_t = maxf(0.0, _jolt_t - delta)
	if _collapsed:
		_col_t += delta
