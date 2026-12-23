class_name SniperRangeRing
extends Node2D
# 원래 Enemy.gd 의 _draw(저격수만 그렸다), 2026-12-22 분리.
# 저격수의 자식이고 show_behind_parent 로 몸 그림 뒤에 깔린다. 다시 그리라는 신호는 SniperBehavior.tick 끝에서 온다.
# 저격수 사거리 시각화 · '사거리 안 + 시야 트임'이면 조준이 시작된다(고정 뒤 비키면 빗나감). 그 위협 반경을
# 점선 링으로 보여줘 플레이어가 "이 원 밖이면 안전 / 안이면 엄폐·이동"을 읽게 한다. 사거리 근처에
# 들어와야 떠오르고(평소엔 숨김), 안으로 들수록·조준 중일수록 진해진다. 사용자 피드백 2026-06-13.

var sniper: SniperBehavior = null

func _draw() -> void:
	var e: Enemy = sniper.e
	if e.dead or e.harmless:
		return
	var p := e.find_player()
	if p == null:
		return
	var rng: float = sniper.shot_range()
	var dist: float = e.global_position.distance_to(p.global_position)
	# 링 경계 = 실제 교전(인식) 사거리와 정확히 일치 · 링 안이면 사선만 트이면 맞고, 밖이면 안전.
	# (이전 1.15배는 표시 범위가 실제 교전보다 넓어 "보이는데 안 쏨"이 됐다. 사용자 피드백 2026-06-13.)
	if dist > rng:
		return
	var prox: float = clampf(1.0 - (dist - rng * 0.5) / (rng * 0.65), 0.0, 1.0)
	var aiming: bool = sniper.aim_line != null
	var a: float = (0.09 + 0.15 * prox) * (1.7 if aiming else 1.0)
	a = clampf(a, 0.0, 0.42)
	var col: Color = Color(1.0, 0.40, 0.34, a)
	var c: Vector2 = Vector2(0, -20)  # 발사 원점과 맞춤
	var segs: int = 72
	for i in range(0, segs, 2):  # 한 칸 건너뛰어 점선
		var a0: float = float(i) / float(segs) * TAU
		var a1: float = float(i + 1) / float(segs) * TAU
		draw_arc(c, rng, a0, a1, 5, col, 2.75, true)
