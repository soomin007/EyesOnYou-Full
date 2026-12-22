class_name SubwayBackdrop
extends BackdropKit
# 폐쇄 지하철 계열 배경: 승강장, 선로, 환승홀.

const MAPS: Dictionary = {
	# 방의 ambience 키
	"subway_platform": ["_ambience_subway_platform"],
	"subway_tracks": ["_ambience_subway_tracks"],
	"subway_transfer": ["_ambience_subway_transfer"],
	# 라우트 id
	# 노선 체인 재설계(2026-08-16) 후 각 방의 ambience 키가 선점 · 이 분기는 안전망.
	"route_subway": ["_ambience_subway_platform"],
}

func build(key: String) -> bool:
	return _draw_from(MAPS, key)

# (구 _ambience_subway는 노선 체인 재설계로 삭제 · 표지판 두 종은 방1/방2 배경으로 이주.)

# ─── 폐쇄 지하철 방1 · 승강장(HORIZONTAL) 시그니처 배경 ───────────
# 폐역 승강장: 형광등 + 스크린도어 잔해 프레임 + 노선도 패널 + 벤치. SILO-7 표지판은 여기로.
func _ambience_subway_platform() -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 89 + 7
	var x: float = 300.0
	while x < w:
		var tube := ColorRect.new()
		tube.color = Color(0.85, 0.92, 1.0, 0.65)
		tube.position = Vector2(x - 60.0, -180.0)
		tube.size = Vector2(120.0, 4.0)
		tube.z_index = -6
		host.add_child(tube)
		if rng.randf() < 0.4:
			var tw := tube.create_tween()
			tw.set_loops()
			tw.tween_property(tube, "modulate:a", 0.15, rng.randf_range(0.05, 0.15))
			tw.tween_property(tube, "modulate:a", 1.0, rng.randf_range(0.4, 1.2))
		_add_light_cone(x, -174.0, 120.0, 280.0, 360.0, Color(0.85, 0.92, 1.0, 0.05), -10)
		x += rng.randf_range(380.0, 620.0)
	# 승강장 안전선 · 노란 점선 띠(수평 모티프). 스크린도어 기둥 쌍은 제거 ·
	# 수직 스트라이프 반복 금지(known_issues, 사용자 2026-08-17 "그놈의 기둥") +
	# 솔리드 잔해와 겹쳐 뭐가 총알을 막는지 안 읽히던 문제.
	var edge_line := ColorRect.new()
	edge_line.color = Color(0.85, 0.72, 0.25, 0.45)
	edge_line.position = Vector2(0.0, host.GROUND_Y - 4.0)
	edge_line.size = Vector2(w, 2.0)
	edge_line.z_index = -6
	host.add_child(edge_line)
	var dx: float = 40.0
	while dx < w:
		var dash := ColorRect.new()
		dash.color = Color(0.85, 0.72, 0.25, 0.55)
		dash.position = Vector2(dx, host.GROUND_Y - 12.0)
		dash.size = Vector2(34.0, 6.0)
		dash.z_index = -6
		host.add_child(dash)
		dx += 110.0
	# 노선도 패널 · 도시의 흔적(두 노선 색 라인).
	var panel := ColorRect.new()
	panel.color = Color(0.88, 0.90, 0.94, 0.85)
	panel.position = Vector2(240.0, 200.0)
	panel.size = Vector2(150.0, 88.0)
	panel.z_index = -8
	host.add_child(panel)
	for entry in [[Color(0.20, 0.55, 0.85), 228.0], [Color(0.85, 0.45, 0.20), 254.0]]:
		var e: Array = entry
		var ln := ColorRect.new()
		ln.color = e[0]
		ln.position = Vector2(252.0, float(e[1]))
		ln.size = Vector2(126.0, 6.0)
		ln.z_index = -7
		host.add_child(ln)
	# 벤치 실루엣.
	for bx in [800.0, 1550.0]:
		var seat := ColorRect.new()
		seat.color = Color(0.14, 0.15, 0.18)
		seat.position = Vector2(float(bx), host.GROUND_Y - 34.0)
		seat.size = Vector2(120.0, 12.0)
		seat.z_index = -8
		host.add_child(seat)
		for lx in [bx + 8.0, bx + 104.0]:
			var leg := ColorRect.new()
			leg.color = Color(0.12, 0.13, 0.16)
			leg.position = Vector2(float(lx), host.GROUND_Y - 22.0)
			leg.size = Vector2(8.0, 22.0)
			leg.z_index = -8
			host.add_child(leg)
	_add_lore_label(Vector2(430.0, 176.0), "SILO-7  접근 통로\n폐쇄: 2025.11", Color(0.65, 0.72, 0.85, 0.55), 14)
	_add_lore_label(Vector2(float(int(host.STAGE_LENGTH) - 500), host.GROUND_Y - 260.0), "선로 방면 →", Color(0.65, 0.72, 0.85, 0.5), 14)

# ─── 폐쇄 지하철 방2 · 선로(HORIZONTAL) 시그니처 배경 ───────────
# 살아 있는 선로: 침목 + 레일 + 낮은 천장 + 벽면 케이블 트레이(전부 수평 모티프 ·
# 아치 기둥은 수직 스트라이프 반복이라 제거, known_issues 2026-08-17).
# 신호등은 TrainHazard가 관리(상태 연동).
func _ambience_subway_tracks() -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 97 + 5
	# 레일 2줄 · 바닥 표면 바로 아래.
	for ry in [host.GROUND_Y + 6.0, host.GROUND_Y + 20.0]:
		var rail := ColorRect.new()
		rail.color = Color(0.42, 0.45, 0.52, 0.9)
		rail.position = Vector2(-200.0, float(ry))
		rail.size = Vector2(w + 400.0, 4.0)
		rail.z_index = -4
		host.add_child(rail)
	# 침목 · 가로 반복.
	var tx: float = -100.0
	while tx < w + 100.0:
		var tie := ColorRect.new()
		tie.color = Color(0.16, 0.14, 0.12)
		tie.position = Vector2(tx, host.GROUND_Y + 2.0)
		tie.size = Vector2(16.0, 26.0)
		tie.z_index = -5
		host.add_child(tie)
		tx += 90.0
	# 낮은 터널 천장 · 승강장(방1)보다 눌린 단면 · 방끼리 실루엣이 달라야 한다(사용자 2026-08-17
	# "다 방이 똑같이 생긴 느낌"). 시각 전용 밴드(z -12, 동선 무간섭).
	var low_ceil := ColorRect.new()
	low_ceil.color = Color(0.07, 0.08, 0.10)
	low_ceil.position = Vector2(-200.0, -92.0)
	low_ceil.size = Vector2(w + 400.0, 152.0)
	low_ceil.z_index = -12
	host.add_child(low_ceil)
	var low_edge := ColorRect.new()
	low_edge.color = Color(0.9, 0.45, 0.25, 0.20)
	low_edge.position = Vector2(-200.0, 60.0)
	low_edge.size = Vector2(w + 400.0, 3.0)
	low_edge.z_index = -11
	host.add_child(low_edge)
	# 벽면 케이블 트레이 · 터널 내벽을 따라 달리는 가로 배관 2줄.
	for cy in [150.0, 186.0]:
		var tray := ColorRect.new()
		tray.color = Color(0.12, 0.13, 0.16)
		tray.position = Vector2(-200.0, float(cy))
		tray.size = Vector2(w + 400.0, 10.0)
		tray.z_index = -11
		host.add_child(tray)
	# 드문 작업등 · 붉은 톤 낮게(선로 = 위험 구역 무드).
	var lx2: float = 700.0
	while lx2 < w:
		var work := ColorRect.new()
		work.color = Color(0.9, 0.45, 0.25, 0.12)
		work.position = Vector2(lx2 - 50.0, -100.0)
		work.size = Vector2(100.0, host.GROUND_Y + 100.0)
		work.z_index = -7
		host.add_child(work)
		lx2 += rng.randf_range(900.0, 1300.0)
	_add_lore_label(Vector2(240.0, host.GROUND_Y - 260.0), "선로 진입 금지 · 무인 운행 중", Color(0.9, 0.45, 0.25, 0.6), 14)
	_add_lore_label(Vector2(float(int(host.STAGE_LENGTH) - 640), host.GROUND_Y - 260.0), "MAINTENANCE ONLY\nARCTURUS 발주", Color(0.65, 0.72, 0.85, 0.45), 13)

# ─── 폐쇄 지하철 방3 · 환승홀(HORIZONTAL) 시그니처 배경 ───────────
# 환승 통로: 형광등 + 벽면 계단 실루엣 + 개찰 게이트 잔해. 정차 차량(발판)이 전투 지형.
func _ambience_subway_transfer() -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 101 + 13
	# 정차 차량 실체(2026-08-22 사용자 "방3만 너무 달라 보인다") · "정차 차량 지붕"이라던 발판
	# (600/1700 · w700 · y220)이 허공에 뜬 일반 발판으로 그려져 지하철 정체성이 사라져 있었다.
	# 발판 아래에 차체(창·문·대차)를 그리고 밑에 유치선(레일+침목)을 깔아 "세워 둔 열차 위에서
	# 싸운다"로 만든다. 차체는 방2 주행 열차와 같은 결(어두운 차체 + 따뜻한 창).
	for ry in [host.GROUND_Y + 6.0, host.GROUND_Y + 20.0]:
		var rail := ColorRect.new()
		rail.color = Color(0.42, 0.45, 0.52, 0.9)
		rail.position = Vector2(-200.0, float(ry))
		rail.size = Vector2(w + 400.0, 4.0)
		rail.z_index = -4
		host.add_child(rail)
	var tx: float = -100.0
	while tx < w + 100.0:
		var tie := ColorRect.new()
		tie.color = Color(0.16, 0.14, 0.12)
		tie.position = Vector2(tx, host.GROUND_Y + 2.0)
		tie.size = Vector2(16.0, 26.0)
		tie.z_index = -5
		host.add_child(tie)
		tx += 90.0
	for cx in [600.0, 1700.0]:
		var left: float = float(cx) - 350.0
		# 차체 본체(발판 지붕 바로 아래 ~ 대차 위).
		var body := ColorRect.new()
		body.color = Color(0.10, 0.11, 0.14)
		body.position = Vector2(left, 226.0)
		body.size = Vector2(700.0, host.GROUND_Y - 22.0 - 226.0)
		body.z_index = -4
		host.add_child(body)
		var body_line := ColorRect.new()
		body_line.color = Color(0.50, 0.53, 0.62, 0.55)
		body_line.position = Vector2(left, 226.0)
		body_line.size = Vector2(700.0, 3.0)
		body_line.z_index = -3
		host.add_child(body_line)
		# 창 열(주행 열차와 같은 따뜻한 불빛) + 출입문 2짝.
		for i in 4:
			var win := ColorRect.new()
			win.color = Color(0.95, 0.82, 0.45, 0.6)
			win.position = Vector2(left + 60.0 + float(i) * 170.0, 258.0)
			win.size = Vector2(64.0, 30.0)
			win.z_index = -3
			host.add_child(win)
		for dxr in [left + 170.0, left + 470.0]:
			var door := ColorRect.new()
			door.color = Color(0.16, 0.18, 0.22)
			door.position = Vector2(float(dxr), 250.0)
			door.size = Vector2(52.0, host.GROUND_Y - 22.0 - 250.0)
			door.z_index = -3
			host.add_child(door)
		# 대차(하부) + 바퀴.
		var bogie := ColorRect.new()
		bogie.color = Color(0.07, 0.07, 0.09)
		bogie.position = Vector2(left + 20.0, host.GROUND_Y - 22.0)
		bogie.size = Vector2(660.0, 22.0)
		bogie.z_index = -4
		host.add_child(bogie)
		for wx in [left + 90.0, left + 210.0, left + 480.0, left + 600.0]:
			var wheel := ColorRect.new()
			wheel.color = Color(0.22, 0.24, 0.28)
			wheel.position = Vector2(float(wx), host.GROUND_Y - 16.0)
			wheel.size = Vector2(26.0, 16.0)
			wheel.z_index = -3
			host.add_child(wheel)
	var x: float = 300.0
	while x < w:
		var tube := ColorRect.new()
		tube.color = Color(0.85, 0.92, 1.0, 0.65)
		tube.position = Vector2(x - 60.0, -180.0)
		tube.size = Vector2(120.0, 4.0)
		tube.z_index = -6
		host.add_child(tube)
		if rng.randf() < 0.3:
			var tw := tube.create_tween()
			tw.set_loops()
			tw.tween_property(tube, "modulate:a", 0.2, rng.randf_range(0.05, 0.15))
			tw.tween_property(tube, "modulate:a", 1.0, rng.randf_range(0.4, 1.2))
		_add_light_cone(x, -174.0, 120.0, 280.0, 360.0, Color(0.85, 0.92, 1.0, 0.05), -10)
		x += rng.randf_range(420.0, 680.0)
	# 벽면 계단 실루엣 · 지상으로 오르는 환승 계단(배경 로어).
	for base_x in [500.0, float(int(w) - 800)]:
		for i in 5:
			var step := ColorRect.new()
			step.color = Color(0.13, 0.14, 0.17)
			step.position = Vector2(float(base_x) + float(i) * 44.0, 260.0 - float(i) * 26.0)
			step.size = Vector2(44.0, 14.0)
			step.z_index = -10
			host.add_child(step)
	# 개찰 게이트 잔해 · 짧은 기둥 열.
	var gx: float = 1150.0
	for i in 4:
		var gate := ColorRect.new()
		gate.color = Color(0.20, 0.22, 0.26)
		gate.position = Vector2(gx + float(i) * 70.0, host.GROUND_Y - 46.0)
		gate.size = Vector2(12.0, 46.0)
		gate.z_index = -8
		host.add_child(gate)
	_add_lore_label(Vector2(560.0, 150.0), "환승 → 지상", Color(0.65, 0.72, 0.85, 0.55), 14)
	_add_lore_label(Vector2(1120.0, host.GROUND_Y - 260.0), "개찰 구역 · 통행 기록 없음", Color(0.65, 0.72, 0.85, 0.45), 13)
