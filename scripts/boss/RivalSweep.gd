class_name RivalSweep
extends Node2D
# 원래 Stage.gd 내부 클래스(_RivalSweep) · 2026-09-11 분리.
# P2 스윕 · 바이올렛 소거 벽이 좌우로 방을 훑는다. 리워크(§2.3) **층별 교대**: 사이클마다
# 하층 밴드(지상, y>1100)와 상층 밴드(중층+데크, y<=1100)를 번갈아 훑는다.
# 세이프 = 다른 층으로 옮기거나(수직 회피), 하층 스윕은 올라온 격벽 뒤(x밴드)도 세이프.
# 격벽 슬롯 4개 중 2개가 매 사이클 다른 자리에 올라온다 · 안전지대가 옮겨 다닌다.

const SLOTS: Array = [350.0, 950.0, 1450.0, 2050.0]
const W: float = 2400.0
const H: float = 1300.0
const GROUND: float = 1220.0
const BAND_SPLIT: float = 1100.0   # 하층/상층 밴드 경계
var host: Node = null              # RivalBossDirector · 첫 격벽 상승 힌트 1회 플래그(_p2_bulkhead_spoken)
var stage: Node = null             # Stage · VEIL 자막(_show_veil_subtitle)
var phase: String = "rest"
var t: float = 0.0
var wall_x: float = -100.0
var from_left: bool = true
var low_band: bool = true          # 이번 사이클이 하층 스윕인가(사이클마다 교대)
var active: Array = [0, 2]
var cycle: int = 0
var bulkheads: Array = []
func _ready() -> void:
	z_index = 3
	# 승강 격벽 4기 · 슬롯마다 실물 배치(수납 상태로 시작).
	for x in SLOTS:
		var b := RivalSweepBulkhead.new()
		b.ground_y = GROUND
		b.position = Vector2(float(x), GROUND)
		add_child(b)
		bulkheads.append(b)
func _physics_process(delta: float) -> void:
	t += delta
	match phase:
		"rest":
			if t > 2.6:
				phase = "rise"
				t = 0.0
				cycle += 1
				low_band = cycle % 2 == 1
				active = [cycle % 4, (cycle + 2) % 4]
				for i in bulkheads.size():
					(bulkheads[i] as RivalSweepBulkhead).set_raised(low_band and (i in active))
				SfxPlayer.play("drop_platform_descend", -4.0)
				# 첫 하층 사이클에 격벽의 쓰임을 한 번만 말로(실물 상호작용 3종 고지).
				# 단어는 화면에 보이는 것의 일상어만("격벽·소거" 조어 반려, 사용자 2026-08-17).
				if low_band and host != null and is_instance_valid(host) \
						and not bool(host.get("_p2_bulkhead_spoken")):
					host.set("_p2_bulkhead_spoken", true)
					stage.call("_show_veil_subtitle", "바닥에서 올라온 벽 뒤에 서면 훑고 지나가는 보랏빛을 피합니다. 밟고 올라서도 되고, 총알도 막아 줘요.", 4.0)
		"rise":
			if t > 0.9:
				phase = "warn"
				t = 0.0
				from_left = not from_left
				SfxPlayer.play("enemy_sniper_charge", -4.0)
		"warn":
			if t > 1.0:
				phase = "sweep"
				t = 0.0
				wall_x = -80.0 if from_left else W + 80.0
		"sweep":
			wall_x += 1050.0 * delta * (1.0 if from_left else -1.0)
			_check_player()
			if wall_x < -100.0 or wall_x > W + 100.0:
				phase = "rest"
				t = 0.0
	queue_redraw()
func _band_top() -> float:
	return BAND_SPLIT if low_band else 0.0
func _band_bot() -> float:
	return H if low_band else BAND_SPLIT
func _check_player() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var arr := tree.get_nodes_in_group("player")
	if arr.size() == 0:
		return
	var p := arr[0] as Node2D
	var py: float = p.global_position.y
	# 밴드 밖(다른 층) = 세이프 · 층별 교대의 핵심 회피.
	if py < _band_top() or py > _band_bot():
		return
	if absf(p.global_position.x - wall_x) > 34.0:
		return
	# 하층 스윕은 격벽 뒤도 세이프(격벽은 지상 슬롯에만 있다).
	if low_band:
		for idx in active:
			if absf(p.global_position.x - float(SLOTS[idx])) < 52.0:
				return
	if p.has_method("take_hit"):
		p.take_hit(1)
func _draw() -> void:
	# 격벽 슬롯 바닥 소켓(상시) · 격벽 본체는 RivalSweepBulkhead(실물)가 자체 렌더.
	# 소켓 폴리시: 베벨 플레이트 + 상승 중엔 슬릿 발광(어느 슬롯이 살아있는지 읽힘).
	for i in SLOTS.size():
		var x: float = float(SLOTS[i])
		draw_rect(Rect2(Vector2(x - 34.0, GROUND - 4.0), Vector2(68.0, 6.0)), Color(0.35, 0.30, 0.45, 0.7), true)
		draw_rect(Rect2(Vector2(x - 34.0, GROUND - 4.0), Vector2(68.0, 2.0)), Color(0.58, 0.48, 0.78, 0.5), true)
		if i < bulkheads.size() and bulkheads[i] != null and is_instance_valid(bulkheads[i]) \
				and float((bulkheads[i] as Node).get("_k")) > 0.02:
			draw_rect(Rect2(Vector2(x - 28.0, GROUND - 3.0), Vector2(56.0, 3.0)), Color(0.85, 0.62, 1.0, 0.55), true)
	# 경고 · 진입 방향 가장자리 광 + 이번 밴드 표시(어느 층을 훑는지 미리 보인다).
	if phase == "warn":
		var wx: float = 40.0 if from_left else W - 120.0
		var wa: float = 0.25 + 0.12 * sin(t * 9.0)
		draw_rect(Rect2(Vector2(wx - 40.0, _band_top()), Vector2(80.0, _band_bot() - _band_top())), Color(0.72, 0.42, 1.0, wa), true)
		draw_rect(Rect2(Vector2(0.0, _band_top()), Vector2(W, 3.0)), Color(0.72, 0.42, 1.0, 0.35), true)
		draw_rect(Rect2(Vector2(0.0, _band_bot() - 3.0), Vector2(W, 3.0)), Color(0.72, 0.42, 1.0, 0.35), true)
	# 스윕 벽 · 커튼 폴리시(2026-08-17 "투박하다"): 진행 반대쪽으로 사라지는 그라디언트
	# 꼬리 + 밝은 전연(리딩 엣지) + 잔상 라인. 연속 이동이라 점멸 아님(광과민 기준).
	if phase == "sweep":
		var bt: float = _band_top()
		var bb: float = _band_bot()
		var dirn: float = 1.0 if from_left else -1.0
		var lead: float = wall_x + dirn * 6.0
		var tail: float = wall_x - dirn * 130.0
		var c_lead := Color(0.72, 0.42, 1.0, 0.32)
		var c_tail := Color(0.72, 0.42, 1.0, 0.0)
		draw_polygon(
			PackedVector2Array([Vector2(tail, bt), Vector2(lead, bt), Vector2(lead, bb), Vector2(tail, bb)]),
			PackedColorArray([c_tail, c_lead, c_lead, c_tail]))
		draw_rect(Rect2(Vector2(wall_x - 5.0, bt), Vector2(10.0, bb - bt)), Color(0.88, 0.62, 1.0, 0.50), true)
		draw_rect(Rect2(Vector2(wall_x - 1.5, bt), Vector2(3.0, bb - bt)), Color(0.98, 0.88, 1.0, 0.85), true)
		for off in [34.0, 72.0]:
			var sxx: float = wall_x - dirn * float(off)
			draw_rect(Rect2(Vector2(sxx - 1.0, bt), Vector2(2.0, bb - bt)), Color(0.80, 0.55, 1.0, 0.12), true)
