class_name WaterBackdrop
extends BackdropKit
# 물 계열 배경: 펌프장, 응축기(유입과 저수조), 옛 배수로(유입 수로와 침수 정션), 냉각 시설(흡기, 코어, 배기).

const MAPS: Dictionary = {
	# 방의 ambience 키
	"cooling_intake": ["_ambience_cooling_intake"],
	"cooling_core": ["_ambience_cooling"],
	"cooling_exhaust": ["_ambience_cooling_exhaust"],
	"sewer_inflow": ["_ambience_sewer_inflow"],
	"sewer_junction": ["_ambience_sewer_junction"],
	"condenser_inlet": ["_ambience_condenser_inlet"],
	"condenser_hall": ["_ambience_pump_station", "응축기 구역 · 냉각수"],
	"condenser_basin": ["_ambience_condenser_basin"],
	# 라우트 id
	"route_sewers": ["_ambience_sewers"],
	"route_cooling": ["_ambience_cooling"],
	"route_pump_station": ["_ambience_pump_pipes"],
	"route_condenser": ["_ambience_pump_station", "응축기 구역 · 냉각수"],
}

func build(key: String) -> bool:
	return _draw_from(MAPS, key)

# 배수 펌프장/응축기 · 큰 가로 배관 + 밸브 휠 + 바닥 배수로 물 + 표지(응축기가 재사용).
func _ambience_pump_station(label: String = "배수 펌프 · B2") -> void:
	var w: float = host.STAGE_LENGTH
	var pipe_ys: Array = [-46.0, host.GROUND_Y - 210.0]
	for i in pipe_ys.size():
		var hy: float = pipe_ys[i]
		var pipe := ColorRect.new()
		pipe.color = Color(0.22, 0.30, 0.34, 0.85)
		pipe.position = Vector2(-200.0, hy)
		pipe.size = Vector2(w + 400.0, 22.0)
		pipe.z_index = -10
		host.add_child(pipe)
		var hl := ColorRect.new()
		hl.color = Color(0.45, 0.60, 0.68, 0.5)
		hl.position = Vector2(-200.0, hy + 3.0)
		hl.size = Vector2(w + 400.0, 3.0)
		hl.z_index = -9
		host.add_child(hl)
	var x: float = 320.0
	while x < w:
		var valve := ColorRect.new()
		valve.color = Color(0.60, 0.28, 0.24, 0.9)
		valve.position = Vector2(x - 9.0, host.GROUND_Y - 210.0 - 6.0)
		valve.size = Vector2(18.0, 18.0)
		valve.z_index = -8
		host.add_child(valve)
		x += 520.0
	var water := ColorRect.new()
	water.color = Color(0.20, 0.45, 0.50, 0.20)
	water.position = Vector2(-200.0, host.GROUND_Y - 24.0)
	water.size = Vector2(w + 400.0, 38.0)
	water.z_index = -3
	host.add_child(water)
	_add_lore_label(Vector2(360.0, -22.0), label, Color(0.45, 0.70, 0.90, 0.45), 15)

# 펌프장 전용 · 상부 파이프 실물화(2026-08-22 정체성 재작업 · "파이프 위 저격"이 배경
# 어휘로 존재해야 읽힌다). 거치대 발판(y340) 바로 밑에 대구경 파이프 밴드를 깔아
# "발판 = 파이프 위"가 되게 하고, 행거·엘보 드롭·밸브 휠로 배관망을 완성한다.
func _ambience_pump_pipes() -> void:
	_ambience_pump_station()
	# 존별 파이프 런(거치대 x 범위와 정렬 · MapData._pump_station 참고).
	for run0 in [[1380.0, 2420.0], [4030.0, 5070.0]]:
		var run: Array = run0
		var x1: float = float(run[0])
		var x2: float = float(run[1])
		# 대구경 파이프 본체 · 발판(top 340) 바로 아래 356~384.
		var pipe := ColorRect.new()
		pipe.color = Color(0.26, 0.34, 0.38, 0.95)
		pipe.position = Vector2(x1, 356.0)
		pipe.size = Vector2(x2 - x1, 28.0)
		pipe.z_index = -9
		host.add_child(pipe)
		var hl := ColorRect.new()
		hl.color = Color(0.48, 0.62, 0.70, 0.55)
		hl.position = Vector2(x1, 360.0)
		hl.size = Vector2(x2 - x1, 4.0)
		hl.z_index = -8
		host.add_child(hl)
		# 양 끝 엘보 · 지면까지 수직 드롭(배관이 어디서 와서 어디로 가는지).
		for ex in [x1, x2 - 26.0]:
			var drop := ColorRect.new()
			drop.color = Color(0.24, 0.31, 0.35, 0.9)
			drop.position = Vector2(float(ex), 356.0)
			drop.size = Vector2(26.0, host.GROUND_Y - 356.0)
			drop.z_index = -10
			host.add_child(drop)
		# 행거 로드 · 천장에서 파이프를 매단 얇은 로드(성기게).
		var hx: float = x1 + 140.0
		while hx < x2 - 60.0:
			var rod := ColorRect.new()
			rod.color = Color(0.18, 0.22, 0.25, 0.8)
			rod.position = Vector2(hx, -40.0)
			rod.size = Vector2(5.0, 396.0)
			rod.z_index = -11
			host.add_child(rod)
			hx += 320.0
		# 밸브 휠 2개 · 파이프 위 강조점.
		for vx in [x1 + 220.0, x2 - 260.0]:
			var valve := ColorRect.new()
			valve.color = Color(0.60, 0.28, 0.24, 0.9)
			valve.position = Vector2(float(vx), 348.0)
			valve.size = Vector2(16.0, 16.0)
			valve.z_index = -8
			host.add_child(valve)

# 응축기 방1 · 인입 매니폴드 · 펌프 베이스 + 낙수점 위 수직 드롭 파이프(낙수의 출처를
# 배경이 설명한다) + 플랜지.
func _ambience_condenser_inlet() -> void:
	_ambience_pump_station("응축 인입 · 매니폴드")
	for dx in [900.0, 1500.0, 2050.0]:
		var drop := ColorRect.new()
		drop.color = Color(0.24, 0.32, 0.36, 0.9)
		drop.position = Vector2(float(dx) - 11.0, -40.0)
		drop.size = Vector2(22.0, 190.0)
		drop.z_index = -9
		host.add_child(drop)
		var flange := ColorRect.new()
		flange.color = Color(0.40, 0.52, 0.58, 0.8)
		flange.position = Vector2(float(dx) - 16.0, 142.0)
		flange.size = Vector2(32.0, 8.0)
		flange.z_index = -8
		host.add_child(flange)

# 응축기 방3 · 집수조 · 펌프 베이스 + 진한 수면 밴드 + 배수 그레이팅 + 표면 김.
func _ambience_condenser_basin() -> void:
	_ambience_pump_station("집수조 · 배수 밸브")
	var w: float = host.STAGE_LENGTH
	# 수면 · 베이스의 옅은 물보다 진하게(여기가 물이 모이는 곳).
	var pool := ColorRect.new()
	pool.color = Color(0.18, 0.42, 0.48, 0.38)
	pool.position = Vector2(-200.0, host.GROUND_Y - 34.0)
	pool.size = Vector2(w + 400.0, 48.0)
	pool.z_index = -3
	host.add_child(pool)
	# 배수 그레이팅 · 바닥 가로 대시 열.
	var gx: float = 360.0
	while gx < w:
		var grate := ColorRect.new()
		grate.color = Color(0.10, 0.16, 0.18, 0.85)
		grate.position = Vector2(gx, host.GROUND_Y - 6.0)
		grate.size = Vector2(110.0, 5.0)
		grate.z_index = -2
		host.add_child(grate)
		gx += 520.0
	# 표면 김 · 얇은 밝은 안개 밴드(끓는 물의 온도를 색으로).
	var steam := ColorRect.new()
	steam.color = Color(0.80, 0.90, 0.92, 0.06)
	steam.position = Vector2(-200.0, host.GROUND_Y - 70.0)
	steam.size = Vector2(w + 400.0, 34.0)
	steam.z_index = -3
	host.add_child(steam)

# (구 수렴 통로 배경(_ambience_core_recovery)은 리워크로 삭제 · 아레나 배경이 대체.)

func _ambience_sewers() -> void:
	# 화면 가장자리 어두운 비네트 (CanvasLayer 위에 띄움) + 바닥 옅은 안개
	var fog := ColorRect.new()
	fog.color = Color(0.25, 0.45, 0.40, 0.10)
	fog.position = Vector2(-200, host.GROUND_Y - 60.0)
	fog.size = Vector2(host.STAGE_LENGTH + 400.0, 80.0)
	fog.z_index = -2
	host.add_child(fog)
	var vignette := CanvasLayer.new()
	vignette.layer = 1
	host.add_child(vignette)
	for side in [0, 1]:  # 0=좌, 1=우 어두운 띠 · 화면 가장자리에 앵커(화면비 무관)
		var v := ColorRect.new()
		v.color = Color(0, 0, 0, 0.45)
		if side == 0:
			v.set_anchors_preset(Control.PRESET_LEFT_WIDE)
			v.offset_right = 180.0
		else:
			v.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
			v.offset_left = -180.0
		vignette.add_child(v)

# ─── 옛 배수로 방1 · 유입 수로(HORIZONTAL) 시그니처 배경 ───────────
# 수평 모티프만(수직 스트라이프 금지 규칙): 대구경 배관 2줄 + 벽의 물때 자국(과거 수위의
# 디제시스 힌트 = 만수위 예고) + 천장 그레이팅 슬릿. 안개·비네트는 하수도 공통 톤 재사용.
func _ambience_sewer_inflow() -> void:
	_ambience_sewers()
	var w: float = host.STAGE_LENGTH
	# 벽면 대구경 배관 · 가로 2줄(위쪽 벽).
	for entry in [[210.0, 18.0], [252.0, 12.0]]:
		var e: Array = entry
		var pipe := ColorRect.new()
		pipe.color = Color(0.14, 0.19, 0.18)
		pipe.position = Vector2(-200.0, float(e[0]))
		pipe.size = Vector2(w + 400.0, float(e[1]))
		pipe.z_index = -9
		host.add_child(pipe)
		var glint := ColorRect.new()
		glint.color = Color(0.35, 0.55, 0.50, 0.25)
		glint.position = Vector2(-200.0, float(e[0]) + 2.0)
		glint.size = Vector2(w + 400.0, 2.0)
		glint.z_index = -8
		host.add_child(glint)
	# 물때 자국 · 만수위(530)·중간 수위 높이의 어두운 가로 밴드 · "여기까지 찼었다".
	for my in [530.0, 566.0]:
		var mark := ColorRect.new()
		mark.color = Color(0.10, 0.16, 0.14, 0.55)
		mark.position = Vector2(-200.0, float(my))
		mark.size = Vector2(w + 400.0, 4.0)
		mark.z_index = -7
		host.add_child(mark)
	# 천장 그레이팅 슬릿 · 가로 대시 열(위에서 새는 빛) + 아래로 새는 빛 기둥.
	var gx: float = 300.0
	while gx < w:
		var slit := ColorRect.new()
		slit.color = Color(0.55, 0.75, 0.70, 0.16)
		slit.position = Vector2(gx, 96.0)
		slit.size = Vector2(90.0, 5.0)
		slit.z_index = -9
		host.add_child(slit)
		_add_light_cone(gx + 45.0, 101.0, 90.0, 170.0, 300.0, Color(0.55, 0.80, 0.72, 0.05), -9)
		gx += 480.0
	_add_lore_label(Vector2(300.0, 150.0), "구 배수 간선 · 펌프 가동 중", Color(0.55, 0.75, 0.70, 0.5), 14)

# ─── 옛 배수로 방2 · 침수 정션(VERTICAL_DOWN) 시그니처 배경 ───────────
# 기존 하수도 톤 + 만수위 자국 링(하강 중 "여기부터 잠긴다"가 벽에 보임) + 하단 펌프 실루엣.
func _ambience_sewer_junction() -> void:
	_ambience_sewers()
	# 만수위 자국 · high_y(1520) 높이의 벽 좌우 가로 밴드.
	for side_x in [0.0, 1180.0]:
		var mark := ColorRect.new()
		mark.color = Color(0.10, 0.16, 0.14, 0.6)
		mark.position = Vector2(float(side_x), 1520.0)
		mark.size = Vector2(100.0, 5.0)
		mark.z_index = -7
		host.add_child(mark)
	# 하단 펌프 실루엣 · 바닥 곁 낮은 기계(수평 실루엣 + 완만 맥동 램프).
	var body := ColorRect.new()
	body.color = Color(0.12, 0.15, 0.14)
	body.position = Vector2(80.0, 2190.0)
	body.size = Vector2(180.0, 60.0)
	body.z_index = -8
	host.add_child(body)
	var lamp := ColorRect.new()
	lamp.color = Color(0.45, 0.75, 0.65, 0.7)
	lamp.position = Vector2(96.0, 2202.0)
	lamp.size = Vector2(10.0, 10.0)
	lamp.z_index = -7
	host.add_child(lamp)
	var tw := lamp.create_tween()
	tw.set_loops()
	tw.tween_property(lamp, "modulate:a", 0.45, 1.4)
	tw.tween_property(lamp, "modulate:a", 1.0, 1.4)
	_add_lore_label(Vector2(430.0, 1470.0), "정션 P-3 · 만수위 주의", Color(0.55, 0.75, 0.70, 0.5), 14)

func _ambience_cooling() -> void:
	# 냉각 시설(열교환 홀) · 차가운 푸른 톤. 2026-08-18 재작업: 등간격 수직 파이프 폐지
	# (수직 스트라이프 습관 금지 규칙, 규칙 등재 전 코드였음) → 상단 수평 헤더 배관에서
	# 불규칙 클러스터로 내려오는 낙관(落管) + 게이지 박스.
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 347 + GameState.current_segment * 13 + 9
	# 수평 헤더 배관(상단 2줄)
	for hy in [-60.0, 40.0]:
		var header := ColorRect.new()
		header.color = Color(0.30, 0.55, 0.70, 0.22)
		header.position = Vector2(-200.0, hy)
		header.size = Vector2(host.STAGE_LENGTH + 400.0, 14.0)
		header.z_index = -9
		host.add_child(header)
	# 낙관 클러스터 · 2~3개씩 묶여 불규칙 간격으로
	var x: float = 260.0
	while x < host.STAGE_LENGTH - 200.0:
		var cluster: int = rng.randi_range(2, 3)
		for c in cluster:
			var px: float = x + float(c) * rng.randf_range(26.0, 44.0)
			var pipe := ColorRect.new()
			pipe.color = Color(0.30, 0.55, 0.70, rng.randf_range(0.14, 0.24))
			pipe.position = Vector2(px, 54.0)
			pipe.size = Vector2(rng.randf_range(8.0, 14.0), host.GROUND_Y - 54.0 + 40.0)
			pipe.z_index = -9
			host.add_child(pipe)
		# 클러스터 밑 게이지 박스
		if rng.randf() < 0.6:
			var gauge := ColorRect.new()
			gauge.color = Color(0.16, 0.24, 0.30)
			gauge.position = Vector2(x + 8.0, host.GROUND_Y - rng.randf_range(150.0, 220.0))
			gauge.size = Vector2(34.0, 26.0)
			gauge.z_index = -8
			host.add_child(gauge)
			var needle := ColorRect.new()
			needle.color = Color(0.45, 0.85, 1.0, 0.8)
			needle.position = gauge.position + Vector2(6.0, 10.0)
			needle.size = Vector2(rng.randf_range(8.0, 20.0), 4.0)
			needle.z_index = -7
			host.add_child(needle)
		x += rng.randf_range(340.0, 640.0)
	# 차가운 푸른 안개 (바닥)
	var fog := ColorRect.new()
	fog.color = Color(0.40, 0.65, 0.85, 0.08)
	fog.position = Vector2(-200, host.GROUND_Y - 80.0)
	fog.size = Vector2(host.STAGE_LENGTH + 400.0, 100.0)
	fog.z_index = -3
	host.add_child(fog)

# 흡기 회랑(냉각 체인 방1) · 벽면 가로 루버 그릴 + 상단 흡기 덕트. 옅은 안개.
func _ambience_cooling_intake() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 349 + GameState.current_segment * 13 + 3
	var gx: float = 320.0
	while gx < host.STAGE_LENGTH - 240.0:
		var gw: float = rng.randf_range(200.0, 280.0)
		var gh: float = rng.randf_range(120.0, 170.0)
		var gy: float = host.GROUND_Y - rng.randf_range(240.0, 330.0)
		var frame := ColorRect.new()
		frame.color = Color(0.14, 0.20, 0.25)
		frame.position = Vector2(gx, gy)
		frame.size = Vector2(gw, gh)
		frame.z_index = -12
		host.add_child(frame)
		var louvers: int = int(gh / 22.0)
		for l in louvers:
			var lv := ColorRect.new()
			lv.color = Color(0.30, 0.55, 0.70, 0.30)
			lv.position = Vector2(gx + 6.0, gy + 6.0 + float(l) * 22.0)
			lv.size = Vector2(gw - 12.0, 6.0)
			lv.z_index = -11
			host.add_child(lv)
		gx += gw + rng.randf_range(280.0, 520.0)
	# 상단 흡기 덕트(수평)
	var duct := ColorRect.new()
	duct.color = Color(0.30, 0.55, 0.70, 0.18)
	duct.position = Vector2(-200.0, -20.0)
	duct.size = Vector2(host.STAGE_LENGTH + 400.0, 22.0)
	duct.z_index = -9
	host.add_child(duct)
	var fog := ColorRect.new()
	fog.color = Color(0.40, 0.65, 0.85, 0.05)
	fog.position = Vector2(-200, host.GROUND_Y - 70.0)
	fog.size = Vector2(host.STAGE_LENGTH + 400.0, 90.0)
	fog.z_index = -3
	host.add_child(fog)
	_add_lore_label(Vector2(360.0, -30.0), "흡기 라인 · 필터 구역", Color(0.45, 0.85, 1.0, 0.5), 15)

# 배기 스택(냉각 체인 방3) · 위로 모이는 배기 덕트 깔때기 + 따뜻한 하이라이트(열기) +
# 짙은 안개. 증기 최밀 구간의 시각 근거.
func _ambience_cooling_exhaust() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 351 + GameState.current_segment * 13 + 7
	var sx: float = 420.0
	while sx < host.STAGE_LENGTH - 240.0:
		var base_w: float = rng.randf_range(150.0, 210.0)
		# 깔때기 · 아래 넓고 위로 좁아지는 3단
		for t in 3:
			var tw2: float = base_w * (1.0 - float(t) * 0.28)
			var seg := ColorRect.new()
			seg.color = Color(0.22, 0.34, 0.42, 0.8 - float(t) * 0.18)
			seg.position = Vector2(sx + (base_w - tw2) * 0.5, 80.0 - float(t) * 90.0)
			seg.size = Vector2(tw2, 84.0)
			seg.z_index = -11
			host.add_child(seg)
		# 열기 하이라이트(덕트 하단 · 유일한 따뜻한 색)
		var heat := ColorRect.new()
		heat.color = Color(0.95, 0.60, 0.35, 0.10)
		heat.position = Vector2(sx + base_w * 0.2, 158.0)
		heat.size = Vector2(base_w * 0.6, 26.0)
		heat.z_index = -10
		host.add_child(heat)
		sx += base_w + rng.randf_range(380.0, 660.0)
	var fog := ColorRect.new()
	fog.color = Color(0.40, 0.65, 0.85, 0.12)
	fog.position = Vector2(-200, host.GROUND_Y - 110.0)
	fog.size = Vector2(host.STAGE_LENGTH + 400.0, 130.0)
	fog.z_index = -3
	host.add_child(fog)
	_add_lore_label(Vector2(360.0, -30.0), "배기 스택 · 밸브 제어", Color(0.45, 0.85, 1.0, 0.5), 15)
