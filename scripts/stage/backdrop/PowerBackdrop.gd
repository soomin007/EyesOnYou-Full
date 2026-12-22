class_name PowerBackdrop
extends BackdropKit
# 전기와 통신 계열 배경: 변전소(개폐소, 변전 구역, 제어실), 통신 중계소(야외, 장비실, 마스트).

const MAPS: Dictionary = {
	# 방의 ambience 키
	"relay_yard": ["_ambience_relay_yard"],
	"relay_hall": ["_ambience_relay_hall"],
	"relay_mast": ["_ambience_relay_mast"],
	"substation_switchyard": ["_ambience_substation_switchyard"],
	"substation_yard": ["_ambience_electrical", "고압 위험 · 변전 구역"],
	"substation_control": ["_ambience_substation_control"],
	# 라우트 id
	"route_substation": ["_ambience_electrical", "고압 위험 · 변전 구역"],
	"route_relay_station": ["_ambience_electrical", "통신 중계 · 안테나 정렬"],
}

func build(key: String) -> bool:
	return _draw_from(MAPS, key)

# 변전소/통신 중계소 · 변압기 박스(방열핀) + 상단 케이블 + 애자 앰버 점 + 표지.
func _ambience_electrical(label: String) -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 307 + 11
	var x: float = 240.0
	while x < w:
		var tw2: float = rng.randf_range(70.0, 110.0)
		var th: float = rng.randf_range(120.0, 190.0)
		var box := ColorRect.new()
		box.color = Color(0.15, 0.14, 0.12)
		box.position = Vector2(x, host.GROUND_Y - th)
		box.size = Vector2(tw2, th)
		box.z_index = -12
		host.add_child(box)
		var fins: int = int(tw2 / 12.0)
		for i in fins:
			var f := ColorRect.new()
			f.color = Color(0.22, 0.20, 0.17, 0.7)
			f.position = Vector2(x + 5.0 + float(i) * 12.0, host.GROUND_Y - th + 8.0)
			f.size = Vector2(2.0, th - 16.0)
			f.z_index = -11
			host.add_child(f)
		var ins := ColorRect.new()
		ins.color = Color(0.95, 0.75, 0.35, 0.8)
		ins.position = Vector2(x + tw2 * 0.5 - 3.0, host.GROUND_Y - th - 8.0)
		ins.size = Vector2(6.0, 8.0)
		ins.z_index = -10
		host.add_child(ins)
		x += tw2 + rng.randf_range(170.0, 330.0)
	for i in 4:
		var cab := ColorRect.new()
		cab.color = Color(0.08, 0.08, 0.09, 0.8)
		cab.position = Vector2(-200.0, -62.0 - float(i) * 8.0)
		cab.size = Vector2(w + 400.0, 2.0)
		cab.z_index = -9
		host.add_child(cab)
	_add_lore_label(Vector2(360.0, -30.0), label, Color(0.95, 0.75, 0.35, 0.5), 15)

# 인입 개폐소(변전소 체인 방1) · 현수 인입 케이블(수평 드리움) + 애자 스택 + 위험 표지.
func _ambience_substation_switchyard() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 373 + GameState.current_segment * 11 + 3
	# 상단 인입 케이블 · 얕게 드리우는 세그먼트 라인 2줄(수평 모티프).
	for cy in [-40.0, 30.0]:
		var cx: float = -200.0
		while cx < host.STAGE_LENGTH + 200.0:
			var seg := ColorRect.new()
			seg.color = Color(0.55, 0.45, 0.30, 0.35)
			seg.position = Vector2(cx, cy + sin(cx * 0.004) * 14.0)
			seg.size = Vector2(90.0, 3.0)
			seg.z_index = -9
			host.add_child(seg)
			cx += 96.0
	# 애자 스택(가로줄 쌓임 원반) · 불규칙 간격 소수.
	var ax: float = 380.0
	while ax < host.STAGE_LENGTH - 240.0:
		var stack_h: int = rng.randi_range(4, 6)
		var base_y: float = rng.randf_range(-20.0, 60.0)
		for s in stack_h:
			var disc := ColorRect.new()
			disc.color = Color(0.62, 0.55, 0.42, 0.55)
			disc.position = Vector2(ax - 12.0, base_y + float(s) * 12.0)
			disc.size = Vector2(24.0, 6.0)
			disc.z_index = -9
			host.add_child(disc)
		ax += rng.randf_range(520.0, 900.0)
	# 바닥 위험 표지 밴드(앰버) · 아크 구간 예감.
	var band := ColorRect.new()
	band.color = Color(0.92, 0.72, 0.25, 0.10)
	band.position = Vector2(-200.0, host.GROUND_Y - 26.0)
	band.size = Vector2(host.STAGE_LENGTH + 400.0, 26.0)
	band.z_index = -8
	host.add_child(band)
	_add_lore_label(Vector2(360.0, -30.0), "인입 개폐소 · 활선 주의", Color(0.95, 0.78, 0.35, 0.5), 15)

# 배전 제어실(변전소 체인 방3) · 배전반 캐비닛 열 + 표시등 점멸 + 케이블 트레이.
func _ambience_substation_control() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 379 + GameState.current_segment * 11 + 7
	var x: float = 300.0
	while x < host.STAGE_LENGTH - 200.0:
		var cw: float = rng.randf_range(90.0, 140.0)
		var ch: float = rng.randf_range(200.0, 280.0)
		var cab := ColorRect.new()
		cab.color = Color(0.15, 0.14, 0.12)
		cab.position = Vector2(x, host.GROUND_Y - ch)
		cab.size = Vector2(cw, ch)
		cab.z_index = -12
		host.add_child(cab)
		for r in 3:
			if rng.randf() < 0.7:
				var led := ColorRect.new()
				var warm: bool = rng.randf() < 0.5
				led.color = Color(0.95, 0.62, 0.2, 0.9) if warm else Color(0.4, 0.9, 0.5, 0.9)
				led.position = Vector2(x + rng.randf_range(8.0, cw - 12.0), host.GROUND_Y - ch + 16.0 + float(r) * 26.0)
				led.size = Vector2(5.0, 5.0)
				led.z_index = -11
				host.add_child(led)
				var tw := led.create_tween()
				tw.set_loops()
				tw.tween_property(led, "modulate:a", 0.25, rng.randf_range(0.6, 1.4))
				tw.tween_property(led, "modulate:a", 1.0, rng.randf_range(0.6, 1.4))
		x += cw + rng.randf_range(80.0, 220.0)
	# 케이블 트레이(수평) · 캐비닛 상부를 잇는다.
	var tray := ColorRect.new()
	tray.color = Color(0.30, 0.27, 0.22, 0.5)
	tray.position = Vector2(-200.0, 10.0)
	tray.size = Vector2(host.STAGE_LENGTH + 400.0, 10.0)
	tray.z_index = -9
	host.add_child(tray)
	_add_lore_label(Vector2(360.0, -30.0), "배전 제어실 · 차단기", Color(0.95, 0.78, 0.35, 0.5), 15)

# 안테나 마당(중계소 체인 방1, 옥외) · 격자 철탑 실루엣 + 접시 안테나 + 처진 가공 케이블.
# 수직 스트라이프 습관 금지: 철탑은 3기 비등간격 + 사선 브레이스가 실루엣의 본체.
func _ambience_relay_yard() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 389 + GameState.current_segment * 11 + 3
	var tower_xs: Array = [520.0, 1720.0, 2680.0]
	var prev_top: Vector2 = Vector2.ZERO
	for ti in tower_xs.size():
		var tx: float = float(tower_xs[ti])
		var th: float = rng.randf_range(340.0, 430.0)
		var half: float = 34.0
		# 다리 2주 + 사선 크로스 브레이스 4단(격자 철탑 실루엣).
		for sx in [-1.0, 1.0]:
			var leg := ColorRect.new()
			leg.color = Color(0.16, 0.17, 0.20)
			leg.position = Vector2(tx + sx * half - 3.0, host.GROUND_Y - th)
			leg.size = Vector2(6.0, th)
			leg.z_index = -13
			host.add_child(leg)
		for b in 4:
			var by: float = host.GROUND_Y - th + float(b) * th * 0.25
			var brace := Line2D.new()
			brace.width = 3.0
			brace.default_color = Color(0.20, 0.21, 0.25, 0.9)
			brace.add_point(Vector2(tx - half, by))
			brace.add_point(Vector2(tx + half, by + th * 0.25))
			brace.z_index = -13
			host.add_child(brace)
			var brace2 := Line2D.new()
			brace2.width = 3.0
			brace2.default_color = Color(0.20, 0.21, 0.25, 0.9)
			brace2.add_point(Vector2(tx + half, by))
			brace2.add_point(Vector2(tx - half, by + th * 0.25))
			brace2.z_index = -13
			host.add_child(brace2)
		# 접시 안테나(사각 추상) + 지지 암 · 상단 항공 장애등(정적 적색 · 점멸 금지).
		var dish := ColorRect.new()
		dish.color = Color(0.28, 0.30, 0.36)
		dish.position = Vector2(tx + 18.0, host.GROUND_Y - th + 26.0)
		dish.size = Vector2(34.0, 22.0)
		dish.z_index = -12
		host.add_child(dish)
		var lamp := ColorRect.new()
		lamp.color = Color(0.85, 0.25, 0.22, 0.85)
		lamp.position = Vector2(tx - 3.0, host.GROUND_Y - th - 8.0)
		lamp.size = Vector2(6.0, 6.0)
		lamp.z_index = -12
		host.add_child(lamp)
		# 처진 가공 케이블(카테너리 근사) · 직전 탑 상단과 잇는다. 수평 모티프.
		var top: Vector2 = Vector2(tx, host.GROUND_Y - th + 12.0)
		if ti > 0:
			var cable := Line2D.new()
			cable.width = 2.0
			cable.default_color = Color(0.32, 0.34, 0.40, 0.6)
			var sag: float = 46.0
			for k in 9:
				var t: float = float(k) / 8.0
				var px: float = lerpf(prev_top.x, top.x, t)
				var py: float = lerpf(prev_top.y, top.y, t) + sag * 4.0 * t * (1.0 - t)
				cable.add_point(Vector2(px, py))
			cable.z_index = -13
			host.add_child(cable)
		prev_top = top
	# 지면 장비 셸터(낮은 상자) 몇 동 · 마당의 발치 질감.
	var sx2: float = 260.0
	while sx2 < host.STAGE_LENGTH - 220.0:
		if rng.randf() < 0.55:
			var shed := ColorRect.new()
			shed.color = Color(0.14, 0.15, 0.17)
			shed.position = Vector2(sx2, host.GROUND_Y - rng.randf_range(46.0, 70.0))
			shed.size = Vector2(rng.randf_range(90.0, 150.0), 70.0)
			shed.z_index = -12
			host.add_child(shed)
		sx2 += rng.randf_range(360.0, 640.0)
	_add_lore_label(Vector2(340.0, -30.0), "중계 설비 · 출력 점검 중", Color(0.62, 0.72, 0.85, 0.5), 15)

# 중계 홀(중계소 체인 방2, 실내) · 장비 랙 열 + 파형 모니터(지그재그) + 케이블 트레이.
func _ambience_relay_hall() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 397 + GameState.current_segment * 11 + 5
	var x: float = 280.0
	while x < host.STAGE_LENGTH - 240.0:
		var rw: float = rng.randf_range(80.0, 120.0)
		var rh: float = rng.randf_range(220.0, 300.0)
		var rack := ColorRect.new()
		rack.color = Color(0.13, 0.14, 0.17)
		rack.position = Vector2(x, host.GROUND_Y - rh)
		rack.size = Vector2(rw, rh)
		rack.z_index = -12
		host.add_child(rack)
		# 파형 모니터(랙 상단) · 짧은 지그재그 선. 60%만 켜져 있다.
		if rng.randf() < 0.6:
			var wave := Line2D.new()
			wave.width = 2.0
			wave.default_color = Color(0.35, 0.85, 0.65, 0.8)
			var wy: float = host.GROUND_Y - rh + 28.0
			for k in 7:
				wave.add_point(Vector2(x + 10.0 + float(k) * (rw - 20.0) / 6.0,
					wy + (6.0 if k % 2 == 0 else -6.0) * rng.randf_range(0.5, 1.0)))
			wave.z_index = -11
			host.add_child(wave)
		# 상태 LED 열(정적 · 점멸은 트윈 저속만).
		for r in 2:
			if rng.randf() < 0.6:
				var led := ColorRect.new()
				led.color = Color(0.42, 0.80, 0.95, 0.85)
				led.position = Vector2(x + rng.randf_range(10.0, rw - 14.0), host.GROUND_Y - rh + 60.0 + float(r) * 30.0)
				led.size = Vector2(5.0, 5.0)
				led.z_index = -11
				host.add_child(led)
		x += rw + rng.randf_range(100.0, 260.0)
	# 케이블 트레이 2단(수평 모티프).
	for ty in [16.0, 40.0]:
		var tray := ColorRect.new()
		tray.color = Color(0.28, 0.26, 0.22, 0.45)
		tray.position = Vector2(-200.0, ty)
		tray.size = Vector2(host.STAGE_LENGTH + 400.0, 8.0)
		tray.z_index = -9
		host.add_child(tray)
	_add_lore_label(Vector2(360.0, -30.0), "중계 홀 · 회선 점검", Color(0.62, 0.72, 0.85, 0.5), 15)

# 송신탑 기단(중계소 체인 방3) · 좌우 비대칭 거대 탑 다리 + 상방 케이블 + 앵커 블록.
func _ambience_relay_mast() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 401 + GameState.current_segment * 11 + 9
	# 탑 다리 2주 · 좌우 비대칭(수직 등간격 습관 금지). 위로 갈수록 안쪽으로 기운다.
	for cfg0 in [{"x": 700.0, "w": 46.0, "lean": 26.0}, {"x": 2150.0, "w": 60.0, "lean": -34.0}]:
		var cfg: Dictionary = cfg0
		var bx: float = float(cfg["x"])
		var bw: float = float(cfg["w"])
		var lean: float = float(cfg["lean"])
		var leg := Polygon2D.new()
		leg.color = Color(0.15, 0.16, 0.19)
		leg.polygon = PackedVector2Array([
			Vector2(bx - bw * 0.5, host.GROUND_Y),
			Vector2(bx + bw * 0.5, host.GROUND_Y),
			Vector2(bx + bw * 0.30 + lean, -120.0),
			Vector2(bx - bw * 0.30 + lean, -120.0),
		])
		leg.z_index = -13
		host.add_child(leg)
		# 수평 브레이스 3단 · 다리의 가로 리듬.
		for b in 3:
			var by: float = host.GROUND_Y - 140.0 - float(b) * 170.0
			var brace := ColorRect.new()
			brace.color = Color(0.21, 0.22, 0.26, 0.9)
			brace.position = Vector2(bx - bw * 0.7 + lean * float(b) / 3.0, by)
			brace.size = Vector2(bw * 1.4, 8.0)
			brace.z_index = -13
			host.add_child(brace)
		# 앵커 블록(발치).
		var anchor := ColorRect.new()
		anchor.color = Color(0.19, 0.19, 0.21)
		anchor.position = Vector2(bx - bw * 0.9, host.GROUND_Y - 34.0)
		anchor.size = Vector2(bw * 1.8, 34.0)
		anchor.z_index = -12
		host.add_child(anchor)
	# 상방 지지 케이블(사선) · 탑에서 화면 위로 뻗는다.
	for k in 4:
		var cable := Line2D.new()
		cable.width = 2.0
		cable.default_color = Color(0.30, 0.32, 0.38, 0.5)
		var ax: float = 700.0 if k % 2 == 0 else 2150.0
		cable.add_point(Vector2(ax + rng.randf_range(-30.0, 30.0), host.GROUND_Y - 200.0 - float(k) * 90.0))
		cable.add_point(Vector2(ax + rng.randf_range(500.0, 900.0) * (1.0 if k % 2 == 0 else -1.0), -160.0))
		cable.z_index = -14
		host.add_child(cable)
	_add_lore_label(Vector2(340.0, -30.0), "송신탑 기단 · 출입 통제", Color(0.62, 0.72, 0.85, 0.5), 15)
