class_name RivalDome
extends Node2D
# 원래 Stage.gd 내부 클래스(_RivalDome) · 2026-09-11 분리.
# 목표물 덮개 시각(2026-09-10 · 구 _FlipShieldArc 교대 실드 표시를 대체. "보스가 공격을 안 받아"
# 반려(2026-08-13)의 교훈은 유지: 막힘은 면이 있는 쉘로, 열림은 따뜻한 노출 글로우로, 전이는 스냅으로) · Enemy(부모)의 dome_dormant/dome_t를 읽어 닫힘·열림을 그린다.
# 닫힘 = 장치 위 보라 반구 쉘(면 + 테두리 + 면 분할선) · 대기(dormant) = 더 어둡고 맥동 없음 ·
# 열림 = 쉘이 0.25s에 걸쳐 걷히고 노출 코어 글로우(금색)만 남는다. 닫히는 순간 밝은 스냅 링 1회.

var _t: float = 0.0
var _shown: float = 0.0      # 0 열림 ~ 1 닫힘(전이 보간)
var _was_closed: bool = false
var _snap_t: float = 0.0
func _ready() -> void:
	z_index = 3
func _closed_now() -> bool:
	var p := get_parent()
	if p == null:
		return false
	return bool(p.get("dome_dormant")) or float(p.get("dome_t")) > 0.0
func _process(delta: float) -> void:
	_t += delta
	var closed: bool = _closed_now()
	if closed and not _was_closed:
		_snap_t = 0.3
	_was_closed = closed
	_shown = move_toward(_shown, 1.0 if closed else 0.0, delta / 0.25)
	_snap_t = maxf(0.0, _snap_t - delta)
	queue_redraw()
func _draw() -> void:
	var p := get_parent()
	if p == null or bool(p.get("dead")):
		return
	var c := Vector2(0.0, -22.0)
	var dormant: bool = bool(p.get("dome_dormant"))
	if _shown > 0.01:
		var k: float = _shown
		var pulse: float = 0.0 if dormant else 0.06 * sin(_t * 2.4)
		var body_a: float = (0.30 if dormant else 0.36 + pulse) * k
		var rim_a: float = (0.55 if dormant else 0.85) * k
		var col := Color(0.58, 0.34, 0.82) if dormant else Color(0.72, 0.42, 1.0)
		# 반구 쉘(위쪽 180° + 바닥 살짝) · 면으로 보이게 두꺼운 호 + 얇은 테두리.
		draw_arc(c, 36.0, PI - 0.25, TAU + 0.25, 26, Color(col.r, col.g, col.b, body_a), 16.0, true)
		draw_arc(c, 45.0, PI - 0.25, TAU + 0.25, 26, Color(col.r, col.g, col.b, rim_a), 3.0, true)
		# 면 분할선 3개 · "껍데기"임이 읽히게(매끈한 구체가 아니라 덮개).
		for i in 3:
			var a: float = PI + (float(i) + 1.0) * PI / 4.0
			draw_line(c + Vector2(cos(a), sin(a)) * 28.0, c + Vector2(cos(a), sin(a)) * 44.0, Color(col.r, col.g, col.b, rim_a * 0.6), 1.5)
		# 받침 띠 · 덮개가 장치에 얹힌 자리.
		draw_line(c + Vector2(-46.0, 2.0), c + Vector2(46.0, 2.0), Color(col.r, col.g, col.b, rim_a * 0.7), 3.0)
	if _shown < 0.99:
		# 열림 · 노출 코어 글로우(금색 = VEIL 시안/라이벌 바이올렛과 구별 · 완만한 호흡).
		var oa: float = (0.38 + 0.16 * sin(_t * 2.6)) * (1.0 - _shown)
		draw_arc(c, 34.0, PI + 0.3, TAU - 0.3, 18, Color(1.0, 0.86, 0.55, oa), 3.0, true)
	if _snap_t > 0.0:
		var sk: float = _snap_t / 0.3
		draw_arc(c, 48.0 + 10.0 * (1.0 - sk), PI - 0.3, TAU + 0.3, 26, Color(0.95, 0.80, 1.0, 0.7 * sk), 5.0, true)
