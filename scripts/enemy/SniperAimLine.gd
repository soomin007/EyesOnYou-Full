class_name SniperAimLine
extends Line2D
# 원래 Enemy.gd 의 _start_aim, _update_aim, _update_aim_locked 에 있던 그림 부분, 2026-12-22 분리.
# 저격수의 조준선이다. SniperBehavior 가 조준을 시작할 때 스테이지에 붙이고, 쏘거나 취소하면 지운다.

# 경비가 다른 층의 요원에게 겨눌 때는 저격수의 줄보다 가늘게 그린다. 뜻은 같다. 따라오던 줄이 하얗게 멈추면 그 줄을 따라 쏜다.
var thin: float = 1.0

func _init() -> void:
	width = 1.5
	default_color = Color(1.0, 0.30, 0.30, 0.45)
	begin_cap_mode = Line2D.LINE_CAP_ROUND  # 총구·표적 끝을 점처럼 · "겨눠진" 느낌
	end_cap_mode = Line2D.LINE_CAP_ROUND
	z_index = 1

# prog: 0=조준 시작, 1=발사 직전. 임박할수록 굵고 밝게 → "곧 쏜다, 위험"을 또렷이(피드백).
func track(from: Vector2, to: Vector2, prog: float) -> void:
	_span(from, to)
	width = lerpf(1.5, 4.5, prog) * thin
	default_color = Color(1.0, 0.32 + 0.18 * prog, 0.30, lerpf(0.40, 0.95, prog))

# 고정된 조준선 · 표적을 더 따라가지 않고 백열로 굳는다(움직임이 멈춘 선 = "지금 피해라").
func lock(from: Vector2, to: Vector2) -> void:
	_span(from, to)
	width = 4.5 * thin
	default_color = Color(1.0, 0.92, 0.85, 0.95)

func _span(from: Vector2, to: Vector2) -> void:
	clear_points()
	add_point(from)
	add_point(to)
