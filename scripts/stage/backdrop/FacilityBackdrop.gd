class_name FacilityBackdrop
extends BackdropKit
# 시설과 데이터 계열 배경: 서버실(통로, 서가, 배전실), 통제 복도(대기실, 관제, 검문), 데이터 센터, 연구동, ??? 방.

const MAPS: Dictionary = {
	# 방의 ambience 키
	"control_anteroom": ["_ambience_control_anteroom"],
	"control_main": ["_ambience_control_room"],
	"control_checkgate": ["_ambience_control_checkgate"],
	"server_stacks": ["_ambience_server_stacks"],
	"server_main": ["_ambience_server_hall"],
	"server_switchroom": ["_ambience_server_switchroom"],
	# 라우트 id
	"route_lab": ["_ambience_lab"],
	"route_datacenter": ["_ambience_datacenter"],
	"route_hidden": ["_ambience_hidden"],
	"route_server_hall": ["_ambience_server_hall"],
	"route_control_corridor": ["_ambience_control_room"],
}

func build(key: String) -> bool:
	return _draw_from(MAPS, key)

# 서버 복도 · 서버 랙 실루엣 + LED 점멸 + 표지.
# 서버 계열 공용 뒷벽 · 배경색보다 살짝 밝은 연속 벽 + 수직 이음새 + 허리 몰딩.
# 랙(z -12)보다 뒤(z -14) · 실내 배경(_build_indoor_backdrop, z -16)보다 앞.
func _add_server_back_wall() -> void:
	var wall := ColorRect.new()
	wall.color = Color(0.085, 0.10, 0.125)
	wall.position = Vector2(-200.0, -90.0)
	wall.size = Vector2(host.STAGE_LENGTH + 400.0, host.GROUND_Y + 90.0)
	wall.z_index = -14
	host.add_child(wall)
	var sx: float = -80.0
	while sx < host.STAGE_LENGTH + 200.0:
		var seam := ColorRect.new()
		seam.color = Color(0.05, 0.06, 0.08, 0.8)
		seam.position = Vector2(sx, -90.0)
		seam.size = Vector2(3.0, host.GROUND_Y + 90.0)
		seam.z_index = -14
		host.add_child(seam)
		sx += 260.0
	var molding := ColorRect.new()
	molding.color = Color(0.11, 0.13, 0.16)
	molding.position = Vector2(-200.0, host.GROUND_Y - 210.0)
	molding.size = Vector2(host.STAGE_LENGTH + 400.0, 8.0)
	molding.z_index = -14
	host.add_child(molding)

func _ambience_server_hall() -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 409 + 3
	# 실내 뒷벽(2026-08-23 "배경이 왜 야경이냐") · 랙 실루엣 사이가 맨 배경색이면 어두운 하늘로
	# 읽혀 "밤 빌딩 스카이라인"이 된다. 랙 뒤에 연속 벽 + 패널 이음새를 깔아 실내로 고정.
	_add_server_back_wall()
	# 뱅크 배치(2026-08-23 사용자 진단 채택): 랙 높이 제각각 + 띄엄띄엄 = 밤 빌딩으로 읽힘.
	# 동일 높이 랙 3~5기를 딱 붙인 묶음(뱅크)을 한 칸씩 띄어 세운다 = 전산실 문법.
	var x: float = 220.0
	while x < w:
		var bank_h: float = rng.randf_range(240.0, 290.0)
		var bank_n: int = rng.randi_range(3, 5)
		for bi in bank_n:
			if x >= w:
				break
			var rw: float = rng.randf_range(64.0, 78.0)
			_add_server_rack(x, bank_h, rw, rng, true)
			x += rw + 4.0
		x += rng.randf_range(180.0, 300.0)
	_add_lore_label(Vector2(360.0, -30.0), "서버실 · 코어 접근", Color(0.4, 0.85, 1.0, 0.5), 15)

# 랙 1기 · 몸체 + 유닛 줄눈 + 받침 + 점멸 LED. 뱅크 문법의 단위 부품(hall·stacks 공용).
func _add_server_rack(x: float, rh: float, rw: float, rng: RandomNumberGenerator, blink: bool) -> void:
	var rack := ColorRect.new()
	rack.color = Color(0.10, 0.13, 0.16)
	rack.position = Vector2(x, host.GROUND_Y - rh)
	rack.size = Vector2(rw, rh)
	rack.z_index = -12
	host.add_child(rack)
	var useam_y: float = host.GROUND_Y - rh + 24.0
	while useam_y < host.GROUND_Y - 12.0:
		var useam := ColorRect.new()
		useam.color = Color(0.06, 0.08, 0.10)
		useam.position = Vector2(x + 3.0, useam_y)
		useam.size = Vector2(rw - 6.0, 2.0)
		useam.z_index = -11
		host.add_child(useam)
		useam_y += 24.0
	var foot := ColorRect.new()
	foot.color = Color(0.16, 0.19, 0.23)
	foot.position = Vector2(x - 2.0, host.GROUND_Y - 8.0)
	foot.size = Vector2(rw + 4.0, 8.0)
	foot.z_index = -11
	host.add_child(foot)
	var rows: int = int(rh / 24.0)
	for r in rows:
		if rng.randf() < 0.5:
			var led := ColorRect.new()
			led.color = Color(0.4, 0.9, 1.0, rng.randf_range(0.4, 0.9))
			led.position = Vector2(x + rng.randf_range(6.0, rw - 10.0), host.GROUND_Y - rh + 8.0 + float(r) * 24.0)
			led.size = Vector2(4.0, 3.0)
			led.z_index = -10
			host.add_child(led)
			if blink:
				var tw2 := led.create_tween()
				tw2.set_loops()
				tw2.tween_property(led, "modulate:a", 0.1, rng.randf_range(0.4, 1.2))
				tw2.tween_property(led, "modulate:a", 1.0, rng.randf_range(0.4, 1.2))

# 모니터 전실(통제 회랑 체인 방1) · 소형 모니터 뱅크(대부분 꺼짐 · 한둘만 푸르게).
func _ambience_control_anteroom() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 383 + GameState.current_segment * 11 + 5
	var x: float = 340.0
	while x < host.STAGE_LENGTH - 240.0:
		var cols: int = rng.randi_range(2, 3)
		var rows: int = rng.randi_range(2, 3)
		var by: float = host.GROUND_Y - rng.randf_range(220.0, 300.0)
		for c in cols:
			for r in rows:
				var mon := ColorRect.new()
				var lit: bool = rng.randf() < 0.18
				mon.color = Color(0.30, 0.55, 0.75, 0.5) if lit else Color(0.10, 0.12, 0.15)
				mon.position = Vector2(x + float(c) * 44.0, by + float(r) * 32.0)
				mon.size = Vector2(38.0, 26.0)
				mon.z_index = -11
				host.add_child(mon)
		x += float(cols) * 44.0 + rng.randf_range(240.0, 520.0)
	_add_lore_label(Vector2(360.0, -30.0), "모니터 전실 · 무인 감시", Color(0.55, 0.75, 0.95, 0.5), 15)

# 검증 게이트(통제 회랑 체인 방3) · ㄷ자 검증 아치 + 바닥 검증선(청색).
func _ambience_control_checkgate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 389 + GameState.current_segment * 11 + 9
	for gx in [900.0, 2100.0]:
		var gw: float = 180.0
		var gh: float = 300.0
		for side in [0.0, gw - 16.0]:
			var post := ColorRect.new()
			post.color = Color(0.16, 0.18, 0.22)
			post.position = Vector2(gx + side, host.GROUND_Y - gh)
			post.size = Vector2(16.0, gh)
			post.z_index = -12
			host.add_child(post)
		var beam := ColorRect.new()
		beam.color = Color(0.16, 0.18, 0.22)
		beam.position = Vector2(gx, host.GROUND_Y - gh - 14.0)
		beam.size = Vector2(gw, 14.0)
		beam.z_index = -12
		host.add_child(beam)
		# 아치 하단 검증선 · 옅은 청색 스캔 밴드.
		var line := ColorRect.new()
		line.color = Color(0.45, 0.75, 1.0, 0.16)
		line.position = Vector2(gx + 16.0, host.GROUND_Y - 60.0)
		line.size = Vector2(gw - 32.0, 60.0)
		line.z_index = -10
		host.add_child(line)
	# 바닥 유도선(수평 청색 밴드).
	var guide := ColorRect.new()
	guide.color = Color(0.45, 0.75, 1.0, 0.10)
	guide.position = Vector2(-200.0, host.GROUND_Y - 14.0)
	guide.size = Vector2(host.STAGE_LENGTH + 400.0, 8.0)
	guide.z_index = -9
	host.add_child(guide)
	_add_lore_label(Vector2(360.0, -30.0), "검증 게이트 · 통행 대조", Color(0.55, 0.75, 0.95, 0.5), 15)

# 랙 열람실(서버 홀 체인 방1) · 낮은 랙 + 열람 콘솔 데스크(서버 홀보다 밝고 성김).
func _ambience_server_stacks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 397 + GameState.current_segment * 11 + 3
	_add_server_back_wall()   # 야경 오독 차단 · server_hall과 동형(2026-08-23)
	# 뱅크 배치 · hall과 동형(_add_server_rack 재사용). 낮은 열람 랙이라 높이만 다르다.
	var x: float = 300.0
	while x < host.STAGE_LENGTH - 200.0:
		var bank_h2: float = rng.randf_range(130.0, 165.0)
		var bank_n2: int = rng.randi_range(3, 4)
		for bi2 in bank_n2:
			if x >= host.STAGE_LENGTH - 200.0:
				break
			var rw: float = rng.randf_range(60.0, 74.0)
			_add_server_rack(x, bank_h2, rw, rng, false)
			x += rw + 4.0
		# 사이사이 열람 콘솔 데스크(뱅크 사이 간격에).
		if rng.randf() < 0.4:
			var desk := ColorRect.new()
			desk.color = Color(0.20, 0.22, 0.26, 0.8)
			desk.position = Vector2(x + 40.0, host.GROUND_Y - 44.0)
			desk.size = Vector2(70.0, 44.0)
			desk.z_index = -11
			host.add_child(desk)
		x += rng.randf_range(170.0, 300.0)
	_add_lore_label(Vector2(360.0, -30.0), "서버 열람실 · 접근 기록", Color(0.4, 0.85, 1.0, 0.5), 15)

# 코어 스위치룸(서버 홀 체인 방3) · 대형 스위치 캐비닛 + 케이블 다발 + 붉은 비상등 워시.
func _ambience_server_switchroom() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 401 + GameState.current_segment * 11 + 7
	_add_server_back_wall()   # 야경 오독 차단 · server_hall과 동형(2026-08-23)
	var x: float = 360.0
	while x < host.STAGE_LENGTH - 260.0:
		var cw: float = rng.randf_range(130.0, 190.0)
		var ch: float = rng.randf_range(260.0, 340.0)
		var cab := ColorRect.new()
		cab.color = Color(0.10, 0.11, 0.14)
		cab.position = Vector2(x, host.GROUND_Y - ch)
		cab.size = Vector2(cw, ch)
		cab.z_index = -12
		host.add_child(cab)
		# 케이블 다발 · 캐비닛에서 바닥으로 흐르는 대각 라인 2~3.
		for c in rng.randi_range(2, 3):
			var cable := ColorRect.new()
			cable.color = Color(0.24, 0.22, 0.20, 0.6)
			cable.position = Vector2(x + cw - 8.0 + float(c) * 7.0, host.GROUND_Y - 90.0 - float(c) * 24.0)
			cable.size = Vector2(4.0, 90.0 + float(c) * 24.0)
			cable.rotation = 0.12 + float(c) * 0.05
			cable.z_index = -11
			host.add_child(cable)
		x += cw + rng.randf_range(180.0, 380.0)
	# (붉은 전면 워시는 폐지 · 재밍 어둠과 겹치면 화면 전체가 진빨강으로 오염, 2026-08-19 실측.
	#  비상 톤은 라벨·케이블 어휘로 충분.)
	_add_lore_label(Vector2(360.0, -30.0), "코어 스위치룸 · 무전 끊김", Color(0.95, 0.5, 0.45, 0.5), 15)

# 통제실 복도 · 벽면 모니터 뱅크(점멸) + 표지.
func _ambience_control_room() -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 433 + 9
	var x: float = 260.0
	while x < w:
		for r in 2:
			for c in 2:
				var sc := ColorRect.new()
				sc.color = Color(0.20, 0.35, 0.45, 0.55)
				sc.position = Vector2(x + float(c) * 54.0, -80.0 + float(r) * 44.0)
				sc.size = Vector2(48.0, 38.0)
				sc.z_index = -10
				host.add_child(sc)
				var tw2 := sc.create_tween()
				tw2.set_loops()
				tw2.tween_property(sc, "modulate:a", rng.randf_range(0.4, 0.7), rng.randf_range(1.0, 2.5))
				tw2.tween_property(sc, "modulate:a", 1.0, rng.randf_range(1.0, 2.5))
		x += rng.randf_range(360.0, 560.0)
	_add_lore_label(Vector2(360.0, -30.0), "통제실 · 감시망", Color(0.4, 0.7, 0.9, 0.5), 15)

func _ambience_lab() -> void:
	# 격납고 시그니처(리워크 2026-08-25) · 구 등간격 수직 격자 폐지(수직 스트라이프 금지 규칙).
	# 상부 격납 셔터(인트로 "셔터 개방"의 실물 근거) + 데크 캣워크 레일(수평 모티프) +
	# 데크 경고등 + 지면 분출구 주의 띠. 나머지 질감은 전 맵 공유 시각 시스템이 얹는다.
	# ① 격납 셔터 · 보스 스폰(1100,400) 뒤 상부의 큰 이중 판 + 중앙 이음 냉광.
	for side_i in 2:
		var sh := ColorRect.new()
		sh.color = Color(0.085, 0.10, 0.13, 1.0)
		sh.position = Vector2(760.0 + float(side_i) * 350.0, 60.0)
		sh.size = Vector2(330.0, 300.0)
		sh.z_index = -9
		host.add_child(sh)
		var sy: float = 110.0
		while sy < 350.0:
			var seam := ColorRect.new()
			seam.color = Color(0.03, 0.04, 0.06, 0.9)
			seam.position = Vector2(sh.position.x, sy)
			seam.size = Vector2(330.0, 2.0)
			seam.z_index = -9
			host.add_child(seam)
			sy += 48.0
	var joint := ColorRect.new()
	joint.color = Color(0.45, 0.85, 0.95, 0.20)
	joint.position = Vector2(1097.0, 60.0)
	joint.size = Vector2(6.0, 300.0)
	joint.z_index = -9
	host.add_child(joint)
	# ② 캣워크 레일 · 데크 밴드 뒤의 수평 배경 라인 2줄(발판과 별개 · 깊이 신호).
	for ry in [508.0, 648.0]:
		var rail := ColorRect.new()
		rail.color = Color(0.55, 0.85, 0.95, 0.06)
		rail.position = Vector2(120.0, float(ry))
		rail.size = Vector2(host.STAGE_LENGTH - 240.0, 2.0)
		rail.z_index = -10
		host.add_child(rail)
	# ③ 데크 경고등 · 가장자리 앰버 점 · 느린 맥동(광과민 안전 저진폭).
	for bp in [Vector2(170.0, 652.0), Vector2(430.0, 652.0), Vector2(1770.0, 652.0),
			Vector2(2030.0, 652.0), Vector2(950.0, 512.0), Vector2(1250.0, 512.0)]:
		var lamp := ColorRect.new()
		lamp.color = Color(0.95, 0.72, 0.28, 0.5)
		lamp.position = bp
		lamp.size = Vector2(5.0, 5.0)
		lamp.z_index = -6
		host.add_child(lamp)
		var ltw := lamp.create_tween()
		ltw.set_loops()
		ltw.tween_property(lamp, "modulate:a", 0.35, 1.4)
		ltw.tween_property(lamp, "modulate:a", 1.0, 1.4)
	# ④ 지면 분출구 주의 띠 · P2 시설 소환(증기 480·1720)의 자리 예고.
	for hx in [480.0, 1720.0]:
		var strip := ColorRect.new()
		strip.color = Color(0.85, 0.68, 0.25, 0.30)
		strip.position = Vector2(float(hx) - 70.0, host.GROUND_Y - 3.0)
		strip.size = Vector2(140.0, 3.0)
		strip.z_index = -5
		host.add_child(strip)
	# ⑤ 격납고 명패 · 시설 표지(다른 맵의 로어 라벨과 같은 문법).
	_add_lore_label(Vector2(300.0, 300.0), "제7 격납고 · 출입 통제", Color(0.55, 0.85, 0.95, 0.45), 14)

func _ambience_datacenter() -> void:
	# 데이터 센터 · 격자 + 데이터 흐름 라인 (밝은 푸른 톤)
	var x: float = 200.0
	while x < host.STAGE_LENGTH:
		var line := ColorRect.new()
		line.color = Color(0.30, 0.65, 0.95, 0.08)
		line.position = Vector2(x, -200.0)
		line.size = Vector2(1.5, 800.0)
		line.z_index = -10
		host.add_child(line)
		x += 90.0
	# 가로 데이터 라인 (천천히 흐르는 LED 효과)
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 167 + 31
	for i in 8:
		var bar := ColorRect.new()
		bar.color = Color(0.40, 0.85, 1.0, 0.35)
		bar.size = Vector2(40.0, 2.0)
		bar.position = Vector2(rng.randf_range(0.0, host.STAGE_LENGTH), rng.randf_range(-160.0, host.GROUND_Y - 60.0))
		bar.z_index = -5
		host.add_child(bar)
		var tw := bar.create_tween()
		tw.set_loops()
		tw.tween_property(bar, "position:x", bar.position.x + 80.0, rng.randf_range(1.5, 2.8))
		tw.tween_property(bar, "modulate:a", 0.0, 0.1)
		tw.tween_property(bar, "modulate:a", 0.35, 0.1)

func _ambience_hidden() -> void:
	# 글리치 · 무작위 위치에 작은 색 사각형이 짧게 깜빡
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 101 + 29
	for i in 24:
		var g := ColorRect.new()
		g.color = Color(rng.randf_range(0.5, 1.0), rng.randf_range(0.2, 0.6), rng.randf_range(0.6, 1.0), 0.5)
		g.size = Vector2(rng.randf_range(20.0, 80.0), rng.randf_range(2.0, 8.0))
		g.position = Vector2(rng.randf_range(-100.0, host.STAGE_LENGTH + 100.0), rng.randf_range(-200.0, host.GROUND_Y - 40.0))
		g.z_index = -4
		host.add_child(g)
		var tw := g.create_tween()
		tw.set_loops()
		tw.tween_property(g, "modulate:a", 0.0, rng.randf_range(0.05, 0.2))
		tw.tween_interval(rng.randf_range(0.4, 2.0))
		tw.tween_property(g, "modulate:a", 0.5, rng.randf_range(0.05, 0.2))
