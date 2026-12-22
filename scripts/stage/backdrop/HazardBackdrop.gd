class_name HazardBackdrop
extends BackdropKit
# 위험 시설 계열 배경: 시험장, 건틀릿(입구, 본 구간, 격자), 감시 회랑, 저지선, 붕괴 구역, 반응로 제어실, 코어 관제홀.

const MAPS: Dictionary = {
	# 방의 ambience 키
	"gauntlet_entry": ["_ambience_gauntlet_entry"],
	"gauntlet_main": ["_ambience_gauntlet"],
	"gauntlet_grid": ["_ambience_gauntlet_grid"],
	# 라우트 id
	"route_testing_grounds": ["_ambience_testing"],
	"route_gauntlet": ["_ambience_gauntlet"],
	"route_collapse": ["_ambience_collapse"],
	"route_core_defense": ["_ambience_reactor"],
	"route_scanner_sweep": ["_ambience_scanner"],
	"route_holdout": ["_ambience_holdout"],
	"route_core_recovery": ["_ambience_core_arena"],
}

func build(key: String) -> bool:
	return _draw_from(MAPS, key)

# 함정 통로 방1 · 진입 회랑 · 베이스 + 진입 시브론(노랑-검정 사선 대비 밴드) + 통제 표지.
func _ambience_gauntlet_entry() -> void:
	_ambience_gauntlet()
	for hy in [host.GROUND_Y - 130.0, host.GROUND_Y - 118.0]:
		var band := ColorRect.new()
		band.color = Color(0.9, 0.75, 0.2, 0.22) if int(hy) % 2 == 0 else Color(0.08, 0.08, 0.08, 0.5)
		band.position = Vector2(160.0, hy)
		band.size = Vector2(300.0, 8.0)
		band.z_index = -8
		host.add_child(band)
	_add_lore_label(Vector2(320.0, host.GROUND_Y - 170.0), "사로 진입 · 통제 구역", Color(0.9, 0.6, 0.2, 0.5), 14)

# 함정 통로 방3 · 격자 사로 · 베이스 + 천장/바닥 포탑 장착 레일(수평 모티프) + 출력 표지.
func _ambience_gauntlet_grid() -> void:
	_ambience_gauntlet()
	var w: float = host.STAGE_LENGTH
	for entry in [[-24.0, 10.0], [host.GROUND_Y + 4.0, 8.0]]:
		var e: Array = entry
		var rail := ColorRect.new()
		rail.color = Color(0.16, 0.15, 0.13, 0.9)
		rail.position = Vector2(-200.0, float(e[0]))
		rail.size = Vector2(w + 400.0, float(e[1]))
		rail.z_index = -8
		host.add_child(rail)
		var glow := ColorRect.new()
		glow.color = Color(0.85, 0.30, 0.22, 0.25)
		glow.position = Vector2(-200.0, float(e[0]) + float(e[1]) - 2.0)
		glow.size = Vector2(w + 400.0, 2.0)
		glow.z_index = -7
		host.add_child(glow)
	_add_lore_label(Vector2(320.0, host.GROUND_Y - 170.0), "격자 사로 · 출력 제어", Color(0.9, 0.5, 0.25, 0.5), 14)

# 실험 구역 · 격자 라인 + 관측 유리 패널 + 표지.
func _ambience_testing() -> void:
	var w: float = host.STAGE_LENGTH
	var x: float = 160.0
	while x < w:
		var g := ColorRect.new()
		g.color = Color(0.4, 0.7, 0.75, 0.06)
		g.position = Vector2(x, -200.0)
		g.size = Vector2(1.0, 800.0)
		g.z_index = -11
		host.add_child(g)
		x += 100.0
	var px: float = 400.0
	while px < w:
		var glass := ColorRect.new()
		glass.color = Color(0.35, 0.55, 0.60, 0.10)
		glass.position = Vector2(px, -80.0)
		glass.size = Vector2(220.0, host.GROUND_Y - 40.0)
		glass.z_index = -9
		host.add_child(glass)
		var frame := ColorRect.new()
		frame.color = Color(0.5, 0.7, 0.75, 0.4)
		frame.position = Vector2(px, -80.0)
		frame.size = Vector2(220.0, 4.0)
		frame.z_index = -8
		host.add_child(frame)
		px += 620.0
	_add_lore_label(Vector2(360.0, -30.0), "실험 구역 · 관측", Color(0.5, 0.8, 0.85, 0.5), 15)

# 함정 통로 · 상하 위험 스트라이프 + 붉은 경고등(점멸) + 표지.
func _ambience_gauntlet() -> void:
	var w: float = host.STAGE_LENGTH
	for hy in [-40.0, host.GROUND_Y - 6.0]:
		var stripe := ColorRect.new()
		stripe.color = Color(0.9, 0.7, 0.15, 0.18)
		stripe.position = Vector2(-200.0, hy)
		stripe.size = Vector2(w + 400.0, 6.0)
		stripe.z_index = -7
		host.add_child(stripe)
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 479 + 5
	var x: float = 350.0
	while x < w:
		var light := ColorRect.new()
		light.color = Color(0.9, 0.25, 0.2, 0.5)
		light.position = Vector2(x - 6.0, -60.0)
		light.size = Vector2(12.0, 10.0)
		light.z_index = -8
		host.add_child(light)
		var tw2 := light.create_tween()
		tw2.set_loops()
		tw2.tween_property(light, "modulate:a", 0.15, 0.6)
		tw2.tween_property(light, "modulate:a", 1.0, 0.6)
		x += rng.randf_range(400.0, 600.0)
	_add_lore_label(Vector2(360.0, -30.0), "함정 통로 · 경고", Color(0.9, 0.6, 0.2, 0.5), 15)

# 붕괴 갱도(강제 전진) · 균열 벽 + 지지 빔 + 낙하 잔해 + 먼지 + 붉은 비상등.
func _ambience_collapse() -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 521 + 7
	var x: float = 200.0
	while x < w:
		var crack := Line2D.new()
		crack.width = 2.0
		crack.default_color = Color(0.05, 0.05, 0.06, 0.7)
		var pts := PackedVector2Array()
		var cx: float = x
		var yy: float = rng.randf_range(-180.0, host.GROUND_Y - 120.0)
		for i in 5:
			pts.append(Vector2(cx, yy))
			cx += rng.randf_range(20.0, 50.0)
			yy += rng.randf_range(-40.0, 60.0)
		crack.points = pts
		crack.z_index = -13
		host.add_child(crack)
		x += rng.randf_range(280.0, 480.0)
	var bx: float = 260.0
	while bx < w:
		var beam := ColorRect.new()
		beam.color = Color(0.16, 0.15, 0.14)
		beam.position = Vector2(bx, -100.0)
		beam.size = Vector2(14.0, host.GROUND_Y + 100.0)
		beam.z_index = -12
		host.add_child(beam)
		bx += rng.randf_range(340.0, 560.0)
	for i in 10:
		var deb := ColorRect.new()
		deb.color = Color(0.20, 0.18, 0.16, 0.8)
		deb.position = Vector2(rng.randf_range(0.0, w), rng.randf_range(-200.0, 0.0))
		var ds: float = rng.randf_range(3.0, 7.0)
		deb.size = Vector2(ds, ds)
		deb.z_index = -5
		host.add_child(deb)
		var td := deb.create_tween()
		td.set_loops()
		td.tween_property(deb, "position:y", host.GROUND_Y, rng.randf_range(1.4, 3.0))
		td.tween_property(deb, "position:y", rng.randf_range(-200.0, -60.0), 0.0)
	var dust := ColorRect.new()
	dust.color = Color(0.30, 0.26, 0.22, 0.07)
	dust.position = Vector2(-200.0, -100.0)
	dust.size = Vector2(w + 400.0, 260.0)
	dust.z_index = -6
	host.add_child(dust)
	var lx: float = 450.0
	while lx < w:
		var light := ColorRect.new()
		light.color = Color(0.9, 0.25, 0.2, 0.35)
		light.position = Vector2(lx - 40.0, -100.0)
		light.size = Vector2(80.0, 700.0)
		light.z_index = -7
		host.add_child(light)
		var tl := light.create_tween()
		tl.set_loops()
		tl.tween_property(light, "modulate:a", 0.3, rng.randf_range(0.5, 1.0))
		tl.tween_property(light, "modulate:a", 1.0, rng.randf_range(0.5, 1.0))
		lx += rng.randf_range(700.0, 1000.0)
	_add_lore_label(Vector2(360.0, -30.0), "붕괴 진행 · 대피", Color(0.9, 0.4, 0.25, 0.55), 15)

# ─── 감시 회랑 (HORIZONTAL) · 쓸어내는 스캔 빔 맵 시그니처 배경 ───────────
# 보안 스캔 시설: 천장 스캔 레일 + 벽면 감시 그리드 + 매달린 감시 렌즈(시안 맥동) + 스캔라인 스트로브.
# checkpoint 스캐너 정체성 확장. 니치 세이프존 렌더는 _build_cover_niches(기믹 시각)가 담당.
func _ambience_scanner() -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 733 + 11
	# 천장 스캔 레일 · 빔이 매달린 상단 트랙.
	var rail := ColorRect.new()
	rail.color = Color(0.14, 0.15, 0.18)
	rail.position = Vector2(-100.0, -112.0)
	rail.size = Vector2(w + 200.0, 16.0)
	rail.z_index = -12
	host.add_child(rail)
	# 벽면 감시 그리드(세로선) · 스캔 격자.
	var gx: float = 120.0
	while gx < w:
		var gl := ColorRect.new()
		gl.color = Color(0.20, 0.30, 0.34, 0.18)
		gl.position = Vector2(gx, -96.0)
		gl.size = Vector2(2.0, host.GROUND_Y + 56.0)
		gl.z_index = -11
		host.add_child(gl)
		gx += 160.0
	# 매달린 감시 렌즈 · 천장의 감시 눈, 시안 발광 맥동.
	var lx: float = 500.0
	while lx < w:
		var lens := ColorRect.new()
		lens.color = Color(0.35, 0.85, 0.95, 0.5)
		lens.position = Vector2(lx - 9.0, -98.0)
		lens.size = Vector2(18.0, 18.0)
		lens.z_index = -7
		host.add_child(lens)
		var tl := lens.create_tween()
		tl.set_loops()
		tl.tween_property(lens, "modulate:a", 0.35, rng.randf_range(0.7, 1.2))
		tl.tween_property(lens, "modulate:a", 1.0, rng.randf_range(0.7, 1.2))
		lx += rng.randf_range(520.0, 760.0)
	# 전역 스캔라인 스트로브(시안) · 감시 활성 분위기.
	var strobe := ColorRect.new()
	strobe.color = Color(0.30, 0.80, 0.92, 0.05)
	strobe.position = Vector2(-100.0, -100.0)
	strobe.size = Vector2(w + 200.0, host.GROUND_Y + 100.0)
	strobe.z_index = -6
	host.add_child(strobe)
	var ts := strobe.create_tween()
	ts.set_loops()
	ts.tween_property(strobe, "modulate:a", 0.5, 1.4)
	ts.tween_property(strobe, "modulate:a", 1.0, 1.4)
	_add_lore_label(Vector2(360.0, -30.0), "보안 스캔 · 감시 활성", Color(0.4, 0.8, 0.9, 0.55), 15)

# ─── 반응로 제어실 (ARENA) · 아레나 방어 맵 시그니처 배경 ───────────
# ARENA는 _build_indoor_backdrop(HORIZONTAL 전용)를 안 타므로 여기서 챔버 구조를 직접 그린다.
# 뒷벽 패널 + 지지 리브 + 케이블 트레이 + 좌우 모니터 뱅크 + 천장 트러스/램프 + 바닥 경고 비콘.
func _ambience_reactor() -> void:
	var w: float = host.STAGE_LENGTH        # ARENA = 1920
	var gy: float = host.GROUND_Y           # 820
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 617 + 5
	# 뒷벽 슬래브(도시 실루엣 대체)
	var wall := ColorRect.new()
	wall.color = Color(0.10, 0.11, 0.14)
	wall.position = Vector2(-100.0, -260.0)
	wall.size = Vector2(w + 200.0, gy + 260.0)
	wall.z_index = -16
	host.add_child(wall)
	# 지지 리브(세로 기둥) · 일정 간격
	var rx: float = 80.0
	while rx < w:
		var rib := ColorRect.new()
		rib.color = Color(0.07, 0.08, 0.10)
		rib.position = Vector2(rx - 9.0, -240.0)
		rib.size = Vector2(18.0, gy + 240.0)
		rib.z_index = -15
		host.add_child(rib)
		rx += 240.0
	# 수평 케이블 트레이/도관 · 벽 위쪽
	for i in 3:
		var tray := ColorRect.new()
		tray.color = Color(0.16, 0.15, 0.12, 0.8)
		tray.position = Vector2(-100.0, -180.0 + float(i) * 46.0)
		tray.size = Vector2(w + 200.0, 5.0)
		tray.z_index = -14
		host.add_child(tray)
	# 천장 트러스 + 매달린 램프
	var ceil := ColorRect.new()
	ceil.color = Color(0.06, 0.07, 0.09)
	ceil.position = Vector2(-100.0, -260.0)
	ceil.size = Vector2(w + 200.0, 90.0)
	ceil.z_index = -13
	host.add_child(ceil)
	var lx: float = 240.0
	while lx < w:
		var lamp := ColorRect.new()
		lamp.color = Color(0.85, 0.90, 1.0, 0.5)
		lamp.position = Vector2(lx - 30.0, -168.0)
		lamp.size = Vector2(60.0, 8.0)
		lamp.z_index = -12
		host.add_child(lamp)
		var cone := Polygon2D.new()
		cone.color = Color(0.75, 0.82, 0.95, 0.05)
		cone.polygon = PackedVector2Array([
			Vector2(lx - 30.0, -160.0), Vector2(lx + 30.0, -160.0),
			Vector2(lx + 150.0, gy - 40.0), Vector2(lx - 150.0, gy - 40.0)])
		cone.z_index = -11
		host.add_child(cone)
		lx += 480.0
	# 좌우 모니터 뱅크 · 깜빡이는 LED 격자
	for side in [0.0, 1.0]:
		var mx: float = lerp(120.0, w - 300.0, side)
		var bank := ColorRect.new()
		bank.color = Color(0.08, 0.09, 0.12)
		bank.position = Vector2(mx, -120.0)
		bank.size = Vector2(180.0, 120.0)
		bank.z_index = -11
		host.add_child(bank)
		for r in 3:
			for c in 5:
				if rng.randf() < 0.55:
					var led := ColorRect.new()
					var warm: bool = rng.randf() < 0.3
					led.color = Color(0.95, 0.55, 0.25, 0.8) if warm else Color(0.40, 0.80, 0.95, 0.8)
					led.position = Vector2(mx + 16.0 + float(c) * 32.0, -104.0 + float(r) * 36.0)
					led.size = Vector2(14.0, 10.0)
					led.z_index = -10
					host.add_child(led)
					var tl := led.create_tween()
					tl.set_loops()
					var per: float = rng.randf_range(0.6, 1.6)
					tl.tween_property(led, "modulate:a", 0.25, per)
					tl.tween_property(led, "modulate:a", 1.0, per)
	# 바닥 코어 마운트 광 · 중앙 발광 패널
	var glowpad := ColorRect.new()
	glowpad.color = Color(0.20, 0.45, 0.55, 0.10)
	glowpad.position = Vector2(w * 0.5 - 220.0, gy - 6.0)
	glowpad.size = Vector2(440.0, 6.0)
	glowpad.z_index = -7
	host.add_child(glowpad)
	# 코너 경고 비콘(앰버, 맥동) · 방어 구역 신호
	for side2 in [0.0, 1.0]:
		var bx: float = lerp(220.0, w - 220.0, side2)
		var beacon := ColorRect.new()
		beacon.color = Color(0.95, 0.60, 0.20, 0.55)
		beacon.position = Vector2(bx - 6.0, gy - 60.0)
		beacon.size = Vector2(12.0, 60.0)
		beacon.z_index = -6
		host.add_child(beacon)
		var tb := beacon.create_tween()
		tb.set_loops()
		tb.tween_property(beacon, "modulate:a", 0.25, 0.7)
		tb.tween_property(beacon, "modulate:a", 1.0, 0.7)
	_add_lore_label(Vector2(w * 0.5 - 120.0, -212.0), "반응로 제어실 · 코어 방어", Color(0.45, 0.82, 0.95, 0.6), 15)

# ─── 저지선 (ARENA) · 부서지는 엄폐 농성 맵 시그니처 배경 ───────────
# 봉쇄된 통제 구역/로비: 뒷벽 + 좌우 봉쇄 셔터(적이 밀려오는 입구) + 방어 거점 바닥 라인 +
# 적색 비상 스트로브(발각 경보) + 위험 스트라이프. ARENA라 챔버 구조를 직접 그린다.
func _ambience_holdout() -> void:
	var w: float = host.STAGE_LENGTH        # ARENA = 1920
	var gy: float = host.GROUND_Y           # 820
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 829 + 3
	# 뒷벽 슬래브(봉쇄 콘크리트)
	var wall := ColorRect.new()
	wall.color = Color(0.11, 0.10, 0.11)
	wall.position = Vector2(-100.0, -260.0)
	wall.size = Vector2(w + 200.0, gy + 260.0)
	wall.z_index = -16
	host.add_child(wall)
	# 벽면 콘크리트 패널 이음선(세로)
	var px: float = 160.0
	while px < w:
		var seam := ColorRect.new()
		seam.color = Color(0.07, 0.06, 0.07)
		seam.position = Vector2(px - 4.0, -240.0)
		seam.size = Vector2(8.0, gy + 240.0)
		seam.z_index = -15
		host.add_child(seam)
		px += 300.0
	# 천장 트러스
	var ceil := ColorRect.new()
	ceil.color = Color(0.06, 0.06, 0.07)
	ceil.position = Vector2(-100.0, -260.0)
	ceil.size = Vector2(w + 200.0, 96.0)
	ceil.z_index = -13
	host.add_child(ceil)
	# 좌우 봉쇄 셔터 · 적이 밀려오는 입구(어두운 개구부 + 위험 스트라이프 프레임)
	for side in [0.0, 1.0]:
		var door_x: float = lerp(40.0, w - 200.0, side)
		var opening := ColorRect.new()
		opening.color = Color(0.03, 0.03, 0.04)
		opening.position = Vector2(door_x, gy - 220.0)
		opening.size = Vector2(160.0, 220.0)
		opening.z_index = -14
		host.add_child(opening)
		# 상단 위험 스트라이프 프레임
		var frame := ColorRect.new()
		frame.color = Color(0.85, 0.62, 0.18, 0.7)
		frame.position = Vector2(door_x, gy - 226.0)
		frame.size = Vector2(160.0, 8.0)
		frame.z_index = -12
		host.add_child(frame)
		# 셔터 안 붉은 경보광(맥동) · "여기서 밀려온다"
		var glow := ColorRect.new()
		glow.color = Color(0.9, 0.25, 0.2, 0.35)
		glow.position = Vector2(door_x + 20.0, gy - 200.0)
		glow.size = Vector2(120.0, 200.0)
		glow.z_index = -13
		host.add_child(glow)
		var tg := glow.create_tween()
		tg.set_loops()
		tg.tween_property(glow, "modulate:a", 0.3, rng.randf_range(0.6, 1.0))
		tg.tween_property(glow, "modulate:a", 1.0, rng.randf_range(0.6, 1.0))
	# 방어 거점 바닥 라인(중앙 시안 마킹) · "여기를 지켜라"
	var hold := ColorRect.new()
	hold.color = Color(0.35, 0.78, 0.88, 0.16)
	hold.position = Vector2(w * 0.5 - 260.0, gy - 5.0)
	hold.size = Vector2(520.0, 5.0)
	hold.z_index = -1
	host.add_child(hold)
	# 천장 적색 비상 스트로브(발각 경보) · 전역 옅은 적색 맥동
	var alarm := ColorRect.new()
	alarm.color = Color(0.85, 0.18, 0.15, 0.06)
	alarm.position = Vector2(-100.0, -100.0)
	alarm.size = Vector2(w + 200.0, gy + 100.0)
	alarm.z_index = -6
	host.add_child(alarm)
	var ta := alarm.create_tween()
	ta.set_loops()
	ta.tween_property(alarm, "modulate:a", 0.4, 0.9)
	ta.tween_property(alarm, "modulate:a", 1.0, 0.9)
	_add_lore_label(Vector2(w * 0.5 - 110.0, -212.0), "통제 구역 봉쇄 · 저지선", Color(0.9, 0.45, 0.3, 0.6), 15)

# ─── 코어 관제홀(14-1 리워크 §2.1) · 복층 아레나 시그니처 배경 ───
# "방 전체가 라이벌이다"의 무대: 중앙 안쪽 벽의 **거대 코어 링**(14-2 코어의 원경 실루엣 ·
# 여기서 처음 보이고 14-2에서 대면) + 회전 관측 링 2겹 + 데이터 폭포 + 심발광 팔레트
# (어두운 바탕 + 시안/바이올렛 광원). 격벽 기둥은 원경(z -16)으로 밀고 주기 슬립(거짓 렌더 티)
# · 파괴 대상 오인 방지(리워크 진단 ③).
func _ambience_core_arena() -> void:
	var w: float = host._world_size.x
	var h: float = host._world_size.y
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 719 + 13
	# 뒷벽 · 심부 격납 톤. 상부는 더 어둡게(높이감), 지상층 밴드는 살짝 밝게.
	var wall := ColorRect.new()
	wall.color = Color(0.07, 0.055, 0.11)
	wall.position = Vector2(-200.0, -300.0)
	wall.size = Vector2(w + 400.0, h + 600.0)
	wall.z_index = -18
	host.add_child(wall)
	var top_shade := ColorRect.new()
	top_shade.color = Color(0.04, 0.03, 0.07)
	top_shade.position = Vector2(-200.0, -300.0)
	top_shade.size = Vector2(w + 400.0, 560.0)
	top_shade.z_index = -17
	host.add_child(top_shade)
	var floor_band := ColorRect.new()
	floor_band.color = Color(0.10, 0.08, 0.14)
	floor_band.position = Vector2(-200.0, host.GROUND_Y - 60.0)
	floor_band.size = Vector2(w + 400.0, h - host.GROUND_Y + 360.0)
	floor_band.z_index = -17
	host.add_child(floor_band)
	# 거대 코어 링 + 회전 관측 링 · 중앙 안쪽 벽(전용 스피너 노드가 회전·맥동을 그린다).
	var spinner := _CoreRingSpinner.new()
	spinner.position = Vector2(w * 0.5, 520.0)
	spinner.z_index = -15
	host.add_child(spinner)
	# 원경 격벽 기둥 · 얇고 어둡게, 주기 슬립(거짓 렌더 티: "이건 그림이다").
	for px in [220.0, 640.0, 1060.0, 1340.0, 1760.0, 2180.0]:
		var pillar := ColorRect.new()
		pillar.color = Color(0.11, 0.085, 0.16)
		pillar.position = Vector2(float(px) - 14.0, -100.0)
		pillar.size = Vector2(28.0, host.GROUND_Y + 100.0)
		pillar.z_index = -16
		host.add_child(pillar)
		for ny in [340.0, 760.0]:
			var notch := ColorRect.new()
			notch.color = Color(0.16, 0.12, 0.22)
			notch.position = Vector2(float(px) - 18.0, float(ny))
			notch.size = Vector2(36.0, 6.0)
			notch.z_index = -16
			host.add_child(notch)
		var ptw := pillar.create_tween()
		ptw.set_loops()
		ptw.tween_interval(rng.randf_range(2.2, 4.6))
		ptw.tween_property(pillar, "position:x", float(px) - 14.0 + 4.0, 0.06)
		ptw.tween_property(pillar, "position:x", float(px) - 14.0, 0.08)
	# 데이터 폭포 · 세로로 흘러내리는 문자열 스트립(시안/바이올렛 교대, 저알파).
	for i in 6:
		var cx: float = 180.0 + float(i) * 400.0 + rng.randf_range(-60.0, 60.0)
		for s in 2:
			var strip := ColorRect.new()
			var viol: bool = (i + s) % 2 == 0
			strip.color = Color(0.72, 0.42, 1.0, 0.13) if viol else Color(0.40, 0.90, 1.0, 0.13)
			strip.size = Vector2(3.0, rng.randf_range(70.0, 150.0))
			strip.position = Vector2(cx + float(s) * 8.0, -160.0)
			strip.z_index = -14
			host.add_child(strip)
			var stw := strip.create_tween()
			stw.set_loops()
			stw.tween_interval(rng.randf_range(0.0, 2.8))
			stw.tween_property(strip, "position:y", h + 60.0, rng.randf_range(3.4, 6.2)).from(-160.0)
	# 층 지지 스트럿 · 중층·데크 발판 아래 사선 버팀(구조가 "지어져 있다"는 감각).
	for entry in [[350.0, 1040.0], [1200.0, 1000.0], [2050.0, 1040.0], [450.0, 720.0], [1950.0, 720.0], [1200.0, 860.0]]:
		var e: Array = entry
		var strut := Polygon2D.new()
		strut.color = Color(0.13, 0.10, 0.19, 0.9)
		var bx: float = float(e[0])
		var by: float = float(e[1])
		strut.polygon = PackedVector2Array([
			Vector2(bx - 8.0, by), Vector2(bx + 8.0, by),
			Vector2(bx + 30.0, by + 120.0), Vector2(bx - 30.0, by + 120.0),
		])
		strut.z_index = -13
		host.add_child(strut)
	# 상단 관측 레일 · 데크 위 크레인 레일 한 줄(원경).
	var rail := ColorRect.new()
	rail.color = Color(0.14, 0.11, 0.20)
	rail.position = Vector2(120.0, 250.0)
	rail.size = Vector2(w - 240.0, 8.0)
	rail.z_index = -15
	host.add_child(rail)
	_add_lore_label(Vector2(300.0, host.GROUND_Y - 250.0), "코어 관제홀 · 최상위 권한 구역", Color(0.80, 0.58, 1.0, 0.45), 15)
	_add_lore_label(Vector2(float(int(w) - 780), 640.0), "OBSERVATION DECK", Color(0.40, 0.90, 1.0, 0.35), 13)

# 코어 링 스피너 · 거대 코어 글로우(느린 박동) + 원근 타원 관측 링 2겹(반대 방향 회전).
class _CoreRingSpinner extends Node2D:
	var _t: float = 0.0
	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_t * 0.9)
		draw_circle(Vector2.ZERO, 150.0, Color(0.72, 0.42, 1.0, 0.05 + 0.03 * pulse))
		draw_circle(Vector2.ZERO, 100.0, Color(0.40, 0.90, 1.0, 0.06 + 0.03 * pulse))
		draw_circle(Vector2.ZERO, 48.0, Color(0.88, 0.78, 1.0, 0.10 + 0.05 * pulse))
		# 관측 링 1 · 시안, 원근 타원. 링 위 관측 노드 점 4개가 함께 돈다.
		draw_set_transform(Vector2.ZERO, _t * 0.22, Vector2(1.0, 0.34))
		draw_arc(Vector2.ZERO, 300.0, 0.0, TAU, 48, Color(0.40, 0.90, 1.0, 0.20), 2.5, true)
		for i in 4:
			var ang: float = TAU * float(i) / 4.0
			draw_circle(Vector2(cos(ang), sin(ang)) * 300.0, 7.0, Color(0.40, 0.90, 1.0, 0.45))
		# 관측 링 2 · 바이올렛, 반대 방향.
		draw_set_transform(Vector2.ZERO, -_t * 0.15, Vector2(1.0, 0.30))
		draw_arc(Vector2.ZERO, 380.0, 0.0, TAU, 56, Color(0.72, 0.42, 1.0, 0.17), 2.5, true)
		for i in 3:
			var ang2: float = TAU * float(i) / 3.0
			draw_circle(Vector2(cos(ang2), sin(ang2)) * 380.0, 6.0, Color(0.72, 0.42, 1.0, 0.4))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
