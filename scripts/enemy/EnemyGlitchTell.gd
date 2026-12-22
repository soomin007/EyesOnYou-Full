class_name EnemyGlitchTell
extends Node2D
# 원래 Enemy.gd 내부 클래스(_GlitchTell), 2026-12-22 분리.
# 위장한 적과 딴 데 보는 척하는 순찰병에 붙는다. 원점은 발밑이다.
# 지직거림 tell · 거짓 렌더가 있는 곳에 뜨는 붉은 글리치(§4.1: 모든 거짓엔 tell이 있어야 한다).
# 근접·신뢰가 높을수록 또렷(신뢰가 지각을 산다). 대부분 시간엔 거의 안 보이게(남발 금지 §4.1).
# 위장 적/거짓 함정 공용 프리미티브 · 소유자 몸통(-44..0, ±16)에 겹쳐 그린다.

var owner_ref: Node = null
var t: float = 0.0

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var beat: float = fmod(t, 1.4)
	if beat > 0.5:
		return   # 주기적으로 번쩍(0.5s/1.4s · 조금 더 자주·길게)
	var vis: float = 1.0 - (beat / 0.5)
	# 원거리에서도 "저 적은 뭔가 이상하다"가 읽히게 · 범위 넓고 최소 강도 높게(피드백: 너무 좁았음).
	var mul: float = 0.7
	if owner_ref != null and owner_ref.has_method("_find_player"):
		var pl: Node = owner_ref.call("_find_player")
		if pl != null and is_instance_valid(pl):
			var d: float = (owner_ref as Node2D).global_position.distance_to((pl as Node2D).global_position)
			mul = clamp(1.0 - d / 850.0, 0.55, 1.0)
			if GameState.veil_register_band() == "warm":
				mul = min(1.0, mul + 0.25)
	var a: float = vis * mul
	if a < 0.04:
		return
	var red := Color(1.0, 0.18, 0.30, a)
	# 전신 붉은 오프셋 고스트(크로매틱) · 작은 스캔라인보다 훨씬 멀리서 읽힌다. 크기·강도 상향(피드백).
	var ox: float = sin(t * 40.0) * 4.0
	draw_rect(Rect2(-21.0 + ox, -54.0, 42.0, 56.0), Color(red.r, red.g, red.b, a * 0.42), true)
	# 붉은 외곽선(실루엣)
	draw_rect(Rect2(-22.0, -55.0, 44.0, 57.0), Color(red.r, red.g, red.b, a), false, 2.5)
	# 스캔라인 지직거림
	for i in range(5):
		var yy: float = -52.0 + float((int(t * 90.0) + i * 12) % 52)
		draw_line(Vector2(-21, yy), Vector2(21, yy), Color(red.r, red.g, red.b, a), 2.0)
