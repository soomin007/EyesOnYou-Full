class_name CargoBackdrop
extends BackdropKit
# 물류 계열 배경: 물류 창고(하역장, 보관 선반, 출하장), 화물 리프트(화물 구역, 중계, 갠트리).

const MAPS: Dictionary = {
	# 방의 ambience 키
	"warehouse_dock": ["_ambience_warehouse_dock"],
	"warehouse_racks": ["_ambience_warehouse", "물류 창고 · 보관 선반"],
	"warehouse_shipping": ["_ambience_warehouse_shipping"],
	"freight_yard": ["_ambience_warehouse", "화물 구역 · 리프트"],
	"freight_relay": ["_ambience_freight_relay"],
	"freight_gantry": ["_ambience_freight_gantry"],
	# 라우트 id
	"route_warehouse": ["_ambience_warehouse", "물류 창고 · 구역 D"],
	"route_freight_lift": ["_ambience_warehouse", "화물 구역 · 리프트"],
}

func build(key: String) -> bool:
	return _draw_from(MAPS, key)

# 화물 리프트 방2 · 릴레이 홀 · 상부 갠트리 거더 + 호이스트 체인 + 매달린 컨테이너 실루엣.
func _ambience_freight_relay() -> void:
	var w: float = host.STAGE_LENGTH
	# 갠트리 거더 · 상부 수평 빔 2단.
	for entry in [[64.0, 18.0], [96.0, 8.0]]:
		var e: Array = entry
		var beam := ColorRect.new()
		beam.color = Color(0.22, 0.19, 0.14, 0.95)
		beam.position = Vector2(-200.0, float(e[0]))
		beam.size = Vector2(w + 400.0, float(e[1]))
		beam.z_index = -11
		host.add_child(beam)
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 613 + 3
	# 호이스트 체인 + 매달린 컨테이너(운반 중 정지 실루엣) · 구덩이 위 상공을 채운다.
	var cx: float = 500.0
	while cx < w - 300.0:
		var chain := ColorRect.new()
		chain.color = Color(0.15, 0.14, 0.12, 0.85)
		var clen: float = rng.randf_range(60.0, 150.0)
		chain.position = Vector2(cx, 82.0)
		chain.size = Vector2(4.0, clen)
		chain.z_index = -11
		host.add_child(chain)
		var box := ColorRect.new()
		var bw: float = rng.randf_range(70.0, 120.0)
		box.color = Color(0.25, 0.20, 0.14, 0.9)
		box.position = Vector2(cx - bw * 0.5 + 2.0, 82.0 + clen)
		box.size = Vector2(bw, rng.randf_range(44.0, 64.0))
		box.z_index = -11
		host.add_child(box)
		cx += rng.randf_range(520.0, 780.0)
	_add_lore_label(Vector2(340.0, 150.0), "릴레이 홀 · 이송 중", Color(0.85, 0.75, 0.5, 0.5), 14)

# 화물 리프트 방3 · 출하 갠트리 · 릴레이 홀 어휘 + 경광등 + 상차 표지(절정 톤).
func _ambience_freight_gantry() -> void:
	_ambience_freight_relay()
	var w: float = host.STAGE_LENGTH
	var lx: float = 600.0
	while lx < w:
		var lamp := ColorRect.new()
		lamp.color = Color(0.95, 0.55, 0.20, 0.6)
		lamp.position = Vector2(lx, 48.0)
		lamp.size = Vector2(14.0, 10.0)
		lamp.z_index = -10
		host.add_child(lamp)
		var tw := lamp.create_tween()
		tw.set_loops()
		tw.tween_property(lamp, "modulate:a", 0.2, 0.8)
		tw.tween_property(lamp, "modulate:a", 1.0, 0.8)
		lx += 900.0
	_add_lore_label(Vector2(340.0, 190.0), "출하 갠트리 · 상차 구역", Color(0.95, 0.65, 0.35, 0.55), 14)

# 물류 창고/화물 구역 · 선반 랙(기둥+선반+상자) + 매달린 작업등 + 표지.
func _ambience_warehouse(label: String) -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 331 + 7
	var x: float = 200.0
	while x < w:
		var rh: float = rng.randf_range(200.0, 300.0)
		var rw: float = rng.randf_range(120.0, 180.0)
		for px in [x, x + rw]:
			var post := ColorRect.new()
			post.color = Color(0.20, 0.17, 0.13)
			post.position = Vector2(px, host.GROUND_Y - rh)
			post.size = Vector2(8.0, rh)
			post.z_index = -12
			host.add_child(post)
		for s in 3:
			var sy: float = host.GROUND_Y - rh + float(s + 1) * (rh / 4.0)
			var sh := ColorRect.new()
			sh.color = Color(0.24, 0.20, 0.15)
			sh.position = Vector2(x, sy)
			sh.size = Vector2(rw + 8.0, 6.0)
			sh.z_index = -11
			host.add_child(sh)
			# 선반은 대체로 차 있다 · 빈 선반에 상자 하나가 놓이면 그 상자가 주목받는다.
			# 채워진 랙은 창고의 질감이 되고, 개별 상자는 눈에서 사라진다(2026-08-19).
			var crates: int = 2 if rng.randf() < 0.55 else 1
			for ci in crates:
				if rng.randf() > 0.92:
					continue
				var bw: float = rng.randf_range(30.0, 58.0)
				var bh: float = rng.randf_range(24.0, 40.0)
				var crate := ColorRect.new()
				# 어둡게 가라앉힌 톤 · 밟을 수 있는 발판으로 오독되지 않게(사용자 2026-08-18).
				crate.color = Color(0.24, 0.19, 0.13, 0.7)
				var slot_w: float = (rw - 8.0) / float(crates)
				crate.position = Vector2(x + 4.0 + slot_w * float(ci) + rng.randf_range(0.0, maxf(slot_w - bw, 0.0)), sy - bh)
				crate.size = Vector2(bw, bh)
				crate.z_index = -10
				host.add_child(crate)
		x += rw + rng.randf_range(90.0, 190.0)
	var lx: float = 400.0
	while lx < w:
		var lamp := ColorRect.new()
		lamp.color = Color(0.95, 0.85, 0.55, 0.10)
		lamp.position = Vector2(lx - 50.0, -100.0)
		lamp.size = Vector2(100.0, 400.0)
		lamp.z_index = -8
		host.add_child(lamp)
		lx += 700.0
	_add_lore_label(Vector2(360.0, -30.0), label, Color(0.90, 0.70, 0.45, 0.5), 15)

# 하역 도크(창고 체인 방1) · 트럭 베이 셔터(가로 슬랫 · 수직 스트라이프 금지 규칙 준수) +
# 베이 번호 표지 + 바닥 안전선 + 낮은 팔레트 더미.
func _ambience_warehouse_dock() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 353 + GameState.current_segment * 17 + 5
	var bay_xs: Array = [420.0, 1080.0, 1740.0]
	for i in bay_xs.size():
		var bx: float = float(bay_xs[i]) + rng.randf_range(-40.0, 40.0)
		var sw: float = rng.randf_range(240.0, 300.0)
		var sh: float = rng.randf_range(240.0, 290.0)
		var door := ColorRect.new()
		door.color = Color(0.17, 0.15, 0.12)
		door.position = Vector2(bx, host.GROUND_Y - sh)
		door.size = Vector2(sw, sh)
		door.z_index = -12
		host.add_child(door)
		# 셔터 슬랫(가로줄)
		var slats: int = int(sh / 34.0)
		for s in slats:
			var slat := ColorRect.new()
			slat.color = Color(0.23, 0.20, 0.15)
			slat.position = Vector2(bx, host.GROUND_Y - sh + 8.0 + float(s) * 34.0)
			slat.size = Vector2(sw, 5.0)
			slat.z_index = -11
			host.add_child(slat)
		# 베이 번호 표지
		_add_lore_label(Vector2(bx + sw * 0.5 - 20.0, host.GROUND_Y - sh - 34.0),
			"BAY %d" % (i + 1), Color(0.90, 0.70, 0.45, 0.55), 13)
		# 바닥 안전선(셔터 앞)
		var line := ColorRect.new()
		line.color = Color(0.92, 0.78, 0.30, 0.28)
		line.position = Vector2(bx - 20.0, host.GROUND_Y - 8.0)
		line.size = Vector2(sw + 40.0, 5.0)
		line.z_index = -10
		host.add_child(line)
	# 팔레트 더미(낮음 · 배경 전용) · 출하 상자와 같은 기준으로 촘촘하게·어둡게(2026-08-19).
	# 단품이 띄엄띄엄 놓이면 "밟거나 부술 수 있는 것"으로 읽힌다.
	var px: float = 240.0
	while px < host.STAGE_LENGTH - 160.0:
		if rng.randf() < 0.8:
			var pw: float = rng.randf_range(70.0, 130.0)
			var pal := ColorRect.new()
			pal.color = Color(0.22, 0.18, 0.12, 0.85)
			pal.position = Vector2(px + rng.randf_range(-18.0, 18.0), host.GROUND_Y - 26.0)
			pal.size = Vector2(pw, 26.0)
			pal.z_index = -10
			host.add_child(pal)
			# 2단 적재 · 더미의 높이 변주(같은 높이 반복은 벽처럼 읽힌다).
			if rng.randf() < 0.45:
				var pal2 := ColorRect.new()
				pal2.color = Color(0.19, 0.16, 0.11, 0.85)
				pal2.position = Vector2(pal.position.x + rng.randf_range(6.0, 20.0), host.GROUND_Y - 50.0)
				pal2.size = Vector2(pw * 0.7, 24.0)
				pal2.z_index = -11
				host.add_child(pal2)
		px += rng.randf_range(140.0, 280.0)
	_add_lore_label(Vector2(360.0, -30.0), "하역 도크 · 반입 관리", Color(0.90, 0.70, 0.45, 0.5), 15)

# 출하 구역(창고 체인 방3) · 롤러 라인(수평 도트 열) + 출하 상자 스택 + 행선 표지.
func _ambience_warehouse_shipping() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 359 + GameState.current_segment * 19 + 11
	# 롤러 라인 · 벽면 하단을 따라 흐르는 수평 라인 + 롤러 도트
	var ry: float = host.GROUND_Y - 120.0
	var rail := ColorRect.new()
	rail.color = Color(0.22, 0.19, 0.14)
	rail.position = Vector2(200.0, ry)
	rail.size = Vector2(host.STAGE_LENGTH - 500.0, 6.0)
	rail.z_index = -12
	host.add_child(rail)
	var dx: float = 240.0
	while dx < host.STAGE_LENGTH - 340.0:
		var roller := ColorRect.new()
		roller.color = Color(0.30, 0.26, 0.19)
		roller.position = Vector2(dx, ry - 5.0)
		roller.size = Vector2(9.0, 5.0)
		roller.z_index = -11
		host.add_child(roller)
		dx += rng.randf_range(46.0, 70.0)
	# 출하 상자 · 배경 질감(2026-08-19 사용자 "박스가 배경보다 상호작용 물체처럼 느껴진다").
	# 원인 2가지를 함께 고친다. ⓐ 라벨 띠가 앰버(0.90,0.70,0.45) = DestructibleCover 트림과
	# 같은 계열이라 "부술 수 있는 것" 신호로 읽혔다 → 채도를 죽인 회갈색 띠로.
	# ⓑ 드문드문 놓인 단품은 오브젝트로, 빽빽하게 겹친 더미는 배경으로 읽힌다 · 사용자
	# 가설("더 늘려야 배경 느낌이 나려나") 채택: 간격 절반 이하 + 뒷줄 추가 + 서로 겹치게.
	var sx: float = 260.0
	while sx < host.STAGE_LENGTH - 200.0:
		# 뒷줄 · 더 어둡고 작게(공기 원근) · 앞줄과 어긋나게 놓아 한 덩어리로 보이게.
		if rng.randf() < 0.75:
			var back_h: int = rng.randi_range(1, 4)
			var back_w: float = rng.randf_range(44.0, 70.0)
			for bl in back_h:
				var bbox := ColorRect.new()
				bbox.color = Color(0.19, 0.16, 0.11, 0.85)
				bbox.position = Vector2(sx + rng.randf_range(-30.0, 30.0), host.GROUND_Y - 30.0 * float(bl + 1))
				bbox.size = Vector2(back_w, 28.0)
				bbox.z_index = -12
				host.add_child(bbox)
		if rng.randf() < 0.85:
			var stack_h: int = rng.randi_range(1, 3)
			var bw: float = rng.randf_range(56.0, 92.0)
			for lvl in stack_h:
				var box := ColorRect.new()
				box.color = Color(0.26, 0.21, 0.14, 0.88)
				box.position = Vector2(sx + rng.randf_range(-22.0, 22.0), host.GROUND_Y - 34.0 * float(lvl + 1))
				box.size = Vector2(bw, 32.0)
				box.z_index = -10
				host.add_child(box)
				var band := ColorRect.new()
				band.color = Color(0.38, 0.34, 0.28, 0.45)
				band.position = Vector2(box.position.x, box.position.y + 13.0)
				band.size = Vector2(bw, 4.0)
				band.z_index = -9
				host.add_child(band)
		sx += rng.randf_range(120.0, 240.0)
	_add_lore_label(Vector2(360.0, -30.0), "출하 구역 · 검수 대기", Color(0.90, 0.70, 0.45, 0.5), 15)
