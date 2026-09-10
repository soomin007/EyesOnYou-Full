class_name RivalSweepBulkhead
extends AnimatableBody2D
# 원래 Stage.gd 내부 클래스(_SweepBulkhead) · 2026-09-11 분리.
# P2 승강 격벽 · 시각 전용이던 보라 기둥의 실물화(사용자 2026-08-17 "총알을 막는 것도,
# 밟을 수 있는 것도 아닌데 왜 시야만 가리냐"). 솔리드 = 포탑/플레이어 탄 차단 + 밟고
# 올라설 수 있음 + 하층 소거 벽의 엄폐. 올라올 때 위에 서 있으면 리프트처럼 들어올린다
# (MovingPlatform과 동형: AnimatableBody 직접 이동·sync_to_physics 끔). 렌더는 플레이어
# 뒤(z -1 절대)라 시야를 가리지 않고, 수납분은 지면 아래로 클리핑해 그린다.

const BW: float = 52.0
const BH: float = 190.0
var ground_y: float = 1220.0
var raised: bool = false
var _k: float = 0.0        # 0 = 수납(바닥 아래) / 1 = 완전 상승
var _t: float = 0.0        # 상승 상태 장식 애니(에너지 펄스·캡 라이트, 완만)

func _ready() -> void:
	sync_to_physics = false
	collision_layer = 1    # 월드 · 플레이어 착지 + 양측 탄 차단
	collision_mask = 0
	z_as_relative = false
	z_index = -1
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(BW, BH)
	col.shape = shape
	add_child(col)
	_apply()

func set_raised(r: bool) -> void:
	raised = r

func _physics_process(delta: float) -> void:
	_t += delta
	var target: float = 1.0 if raised else 0.0
	if absf(_k - target) > 0.0001:
		_k = move_toward(_k, target, delta / 0.7)
		_apply()
	if _k > 0.0:
		queue_redraw()

func _apply() -> void:
	# 본체 중심 y · 수납 시 바닥 아래 완전 은닉(+6px 여유), 상승 시 바닥 위로 전부.
	position.y = ground_y + BH * 0.5 + 6.0 - (BH + 6.0) * _k

func _draw() -> void:
	# 바닥 위로 나온 부분만 그린다(수납분이 지면 아래 배경 위로 비치지 않게).
	# 폴리시(2026-08-17 "투박하다"): 그라디언트 강판 + 패널 이음새 + 좌우 엣지 라이트 +
	# 중앙 에너지 심(위로 흐르는 펄스) + 베벨 캡. 전부 완만/연속(광과민 기준).
	var top_local: float = -BH * 0.5
	var cut: float = ground_y - position.y   # 지면의 로컬 y
	var vis_h: float = minf(BH, maxf(0.0, cut - top_local))
	if vis_h <= 1.0:
		return
	var hw: float = BW * 0.5
	var bot: float = top_local + vis_h
	# 몸체 · 상단이 살짝 밝은 강판 그라디언트(정점 색 보간).
	var kk: float = vis_h / BH
	var c_top := Color(0.27, 0.23, 0.38)
	var c_bot := c_top.lerp(Color(0.12, 0.10, 0.17), kk)
	draw_polygon(
		PackedVector2Array([Vector2(-hw, top_local), Vector2(hw, top_local), Vector2(hw, bot), Vector2(-hw, bot)]),
		PackedColorArray([c_top, c_top, c_bot, c_bot]))
	# 패널 이음새 · 어두운 골 + 아래 1px 하이라이트(강판 분절감).
	for seam_k in [0.33, 0.66]:
		var sy: float = top_local + BH * float(seam_k)
		if sy > top_local + 3.0 and sy < bot - 3.0:
			draw_rect(Rect2(Vector2(-hw + 3.0, sy), Vector2(BW - 6.0, 2.0)), Color(0.07, 0.06, 0.11, 0.9))
			draw_rect(Rect2(Vector2(-hw + 3.0, sy + 2.0), Vector2(BW - 6.0, 1.0)), Color(0.55, 0.42, 0.75, 0.25))
	# 좌우 엣지 라이트 · 은은한 글로우 + 얇은 밝은 선.
	for ex in [-hw, hw - 2.0]:
		draw_rect(Rect2(Vector2(float(ex) - 1.0, top_local), Vector2(4.0, vis_h)), Color(0.62, 0.40, 0.95, 0.16))
		draw_rect(Rect2(Vector2(float(ex), top_local), Vector2(2.0, vis_h)), Color(0.80, 0.58, 1.0, 0.55))
	# 중앙 에너지 심 · 위로 흐르는 펄스 점(동력이 올라오는 물건이라는 시각 언어).
	draw_rect(Rect2(Vector2(-1.0, top_local + 4.0), Vector2(2.0, maxf(0.0, vis_h - 8.0))), Color(0.72, 0.42, 1.0, 0.20))
	if _k > 0.95 and vis_h > 30.0:
		var pk: float = 1.0 - fmod(_t * 0.45, 1.0)
		var py: float = top_local + 8.0 + (vis_h - 16.0) * pk
		draw_circle(Vector2(0.0, py), 2.6, Color(0.90, 0.75, 1.0, 0.8))
	# 상단 베벨 캡 + 라이트 스트립(완만 맥동 ±5%).
	var cap_a: float = 0.85 + 0.05 * sin(_t * 1.8)
	draw_rect(Rect2(Vector2(-hw - 5.0, top_local - 8.0), Vector2(BW + 10.0, 8.0)), Color(0.34, 0.28, 0.48))
	draw_rect(Rect2(Vector2(-hw - 5.0, top_local - 8.0), Vector2(BW + 10.0, 2.0)), Color(0.62, 0.50, 0.85, 0.8))
	draw_rect(Rect2(Vector2(-hw + 2.0, top_local - 6.0), Vector2(BW - 4.0, 3.0)), Color(0.85, 0.65, 1.0, cap_a * 0.55))
