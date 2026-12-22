class_name JammerField
extends Node2D
# 원래 Enemy.gd 내부 클래스(_JamField), 2026-12-22 분리.
# 교란기의 자식이고 노드 이름은 JamField 다. RivalBossDirector 와 RuleSmoke 가 그 이름으로 찾는다.
# 재밍 필드 · 마커가 소등되는 구역을 라이벌 바이올렛 링으로 그린다.
# 작가성(known_issues): "마커가 그냥 사라진다"가 아니라 "여기가 가로막혔다"로 읽히게, 반경을 눈에 보이게.
# 중심 = 재머 발밑(local 0,0) · VeilSight 소등 판정도 global_position(발) 기준이라 시각/판정 일치.

var radius: float = 340.0
var owner_ref: Node = null
var t: float = 0.0

func _process(delta: float) -> void:
	t += delta
	if owner_ref != null and owner_ref.get("dead"):
		visible = false
		return
	queue_redraw()

func _draw() -> void:
	var vi: Color = Color(0.80, 0.34, 0.98)          # 라이벌 바이올렛 · VEIL 시안(0.42,0.86,1.0)의 대비
	var pulse: float = 0.5 + 0.5 * sin(t * 2.2)
	var edge_a: float = lerp(0.12, 0.24, pulse)
	# 옅은 채움 · "이 안은 가려졌다"
	draw_circle(Vector2.ZERO, radius, Color(vi.r, vi.g, vi.b, 0.045))
	# 경계 링 · 회전 위상의 점선 스캔(교란되는 느낌)
	var segs: int = 96
	for i in range(0, segs, 2):
		var a0: float = float(i) / float(segs) * TAU + t * 0.4
		var a1: float = float(i + 1) / float(segs) * TAU + t * 0.4
		draw_arc(Vector2.ZERO, radius, a0, a1, 4, Color(vi.r, vi.g, vi.b, edge_a), 2.0, true)
	# 안쪽 보조 링
	draw_arc(Vector2.ZERO, radius * 0.6, 0.0, TAU, 48, Color(vi.r, vi.g, vi.b, edge_a * 0.5), 1.2, true)
