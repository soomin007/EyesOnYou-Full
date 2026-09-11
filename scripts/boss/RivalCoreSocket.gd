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

func _process(delta: float) -> void:
	_t += delta
	_jolt_t = maxf(0.0, _jolt_t - delta)
	if _collapsed:
		_col_t += delta
	queue_redraw()

func _draw() -> void:
	if _jolt_t > 0.0:
		draw_set_transform(Vector2(sin(_t * 70.0) * 3.0 * (_jolt_t / 0.22), 0.0), 0.0, Vector2.ONE)
	var alive: float = 0.0 if _collapsed else 1.0
	# 바닥 소켓 플레이트 + 좌우 수평 핀 · 발판에 박힌 낮은 구조.
	var plate := Color(0.15, 0.12, 0.20) if not _collapsed else Color(0.10, 0.09, 0.13)
	draw_rect(Rect2(Vector2(-46.0, -10.0), Vector2(92.0, 10.0)), plate)
	draw_rect(Rect2(Vector2(-46.0, -10.0), Vector2(92.0, 10.0)), Color(0.45, 0.32, 0.62, 0.35 + 0.35 * alive), false, 2.0)
	for sx in [-64.0, 50.0]:
		draw_rect(Rect2(Vector2(float(sx), -7.0), Vector2(14.0, 5.0)), plate.lightened(0.08))
	# 낮은 돔 쉘 · 붕괴 시 주저앉으며 사라진다.
	var shell_a: float = 1.0 if not _collapsed else maxf(0.0, 1.0 - _col_t / 1.1)
	var squash: float = 1.0
	if _collapsed:
		squash = 1.0 - (minf(_col_t, 0.8) / 0.8) * 0.55
	draw_set_transform(Vector2(0.0, -10.0), 0.0, Vector2(1.0, squash))
	draw_arc(Vector2.ZERO, 34.0, PI, TAU, 22, Color(0.22, 0.17, 0.30, shell_a), 5.0, true)
	draw_arc(Vector2.ZERO, 24.0, PI, TAU, 18, Color(0.45, 0.32, 0.62, (0.5 + 0.2 * alive) * shell_a), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 코어 구체 · 완만 맥동(±5% 안팎, 광과민 기준).
	if not _collapsed:
		var pulse: float = 0.75 + 0.05 * sin(_t * 2.0)
		draw_circle(Vector2(0.0, -22.0), 9.0, Color(0.72, 0.42, 1.0, pulse))
		draw_circle(Vector2(0.0, -22.0), 4.5, Color(0.92, 0.78, 1.0, pulse))
	# 붕괴 파문.
	if _collapsed and _col_t < 0.8:
		var k: float = _col_t / 0.8
		draw_arc(Vector2(0.0, -18.0), 26.0 + 110.0 * k, 0.0, TAU, 30, Color(0.85, 0.60, 1.0, 0.55 * (1.0 - k)), 3.0, true)
