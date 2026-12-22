class_name StageTerrain
extends StageModule
# 지형: 바닥, 발판, 이동 발판, 부서지는 엄폐물, 장애물, 천장 조명, 맵 양 끝의 벽, 가시와 발사 함정, 대피 칸.
# Stage._build_world 가 정해진 순서로 _build_ 함수를 부르고, _tick_hide_zone 은 Stage._process 가 매 프레임 부른다.
#
# - _build_platforms 가 host._map_data 를 채운다. 그보다 먼저 도는 _build_ground 에서는 맵 데이터가 아직 비어 있다.
# - 가시 하나(_build_spike)는 노드 여러 개를 Stage 에 바로 붙인다. 위장 가시와 껐다 켜는 가시는 방금 늘어난 자식을 세어
#   그 노드들을 찾으므로, _build_spike 안에서 Stage 가 아닌 곳에 노드를 붙이면 둘 다 깨진다.
# - 그라디언트와 환경 색은 배경의 그리기 도구(BackdropKit)를 host.backdrop 으로 빌려 쓴다.

func _build_ground() -> void:
	var ground := StaticBody2D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	ground.add_to_group("ground")
	host.add_child(ground)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(host.STAGE_LENGTH + 400.0, 200.0)
	col.shape = shape
	col.position = Vector2(host.STAGE_LENGTH * 0.5, host.GROUND_Y + 100.0)
	ground.add_child(col)
	if host._room_art:
		return

	var fw: float = host.STAGE_LENGTH + 400.0
	# 바닥 본체 (어두운)
	var floor_visual := ColorRect.new()
	floor_visual.color = Color(0.04, 0.045, 0.06)
	floor_visual.position = Vector2(-200, host.GROUND_Y)
	floor_visual.size = Vector2(fw, 300.0)
	host.add_child(floor_visual)
	# 바닥 상단 패널 (살짝 밝음, 4px) · 깊이감
	var floor_top := ColorRect.new()
	floor_top.color = Color(0.10, 0.12, 0.16)
	floor_top.position = Vector2(-200, host.GROUND_Y)
	floor_top.size = Vector2(fw, 4.0)
	host.add_child(floor_top)
	# 지평선 발광 라인 (위) · env 액센트 색조(맵 성격이 지평선 색에도 실리게, 2026-08-17).
	var acc: Color = host.backdrop._env_palette(host.backdrop._indoor_env())["accent"]
	var line := ColorRect.new()
	line.color = Color(acc.r, acc.g, acc.b, 0.5)
	line.position = Vector2(-200, host.GROUND_Y - 1.0)
	line.size = Vector2(fw, 1.4)
	host.add_child(line)
	# 바닥 패널 라인들 · 일정 간격 수평 stripe (질감)
	var stripe_y: float = host.GROUND_Y + 18.0
	while stripe_y < host.GROUND_Y + 240.0:
		var stripe := ColorRect.new()
		stripe.color = Color(0.10, 0.12, 0.16, 0.35)
		stripe.position = Vector2(-200, stripe_y)
		stripe.size = Vector2(fw, 1.0)
		host.add_child(stripe)
		stripe_y += 28.0
	# 바닥 노이즈 · 작은 점 패널 마커 (랜덤)
	var grng := RandomNumberGenerator.new()
	grng.seed = GameState.current_stage * 421 + 9
	var gx: float = -100.0
	while gx < host.STAGE_LENGTH + 200.0:
		var gap: float = grng.randf_range(140.0, 280.0)
		var dot := ColorRect.new()
		dot.color = Color(0.14, 0.18, 0.24, 0.85)
		dot.position = Vector2(gx, host.GROUND_Y + grng.randf_range(8.0, 60.0))
		dot.size = Vector2(grng.randf_range(8.0, 18.0), 2.0)
		host.add_child(dot)
		gx += gap
	# 깊이 그라디언트 · 표면에서 아래로 갈수록 어둡게(스트라이프·노이즈 위에 얹어 플랫 탈피).
	host.backdrop._add_vgrad(Vector2(-200, host.GROUND_Y + 6.0), Vector2(fw, 250.0), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.55), 0)

func _build_platforms() -> void:
	# MapData에서 platform/적/보상/함정 통합 명세를 가져온다 (docs/design/world_layout.md).
	host._map_data = MapData.get_layout(GameState.current_route_id)
	if host._map_data.is_empty():
		# 폴백 · 디버그/플레이그라운드 환경에서 route_id가 없을 때.
		_build_platforms_fallback()
		return
	for entry in host._map_data.get("platforms", []):
		var d: Dictionary = entry
		var p: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 220.0))
		_build_platform(p.x, p.y, w)

# 이동 발판(MovingPlatform 기믹) · MapData "moving_platforms" 배열을 읽어 AnimatableBody2D 발판 생성.
# 각 항목 = {from, to, w, cycle, phase?}. 위에 탄 플레이어는 move_and_slide가 자동 운반.
func _build_moving_platforms() -> void:
	for entry in host._map_data.get("moving_platforms", []):
		var d: Dictionary = entry
		var mp := MovingPlatform.new()
		host.add_child(mp)
		mp.setup(
			d.get("from", Vector2.ZERO),
			d.get("to", Vector2.ZERO),
			float(d.get("w", 160.0)),
			float(d.get("cycle", 4.0)),
			float(d.get("phase", 0.0))
		)

# 부서지는 엄폐물(DestructibleCover 기믹) · MapData "destructible_covers" 배열을 읽어 생성.
# 각 항목 = {pos(바닥 접점=하단 중앙), w, h, hp, style?("car"/"container")}. 솔리드 + 적탄
# 피격으로 파괴(엄폐 관리 = 이 맵 정체성). container = 키 큰 적재 컨테이너(고가 저격의 사각).
func _build_destructible_covers() -> void:
	for entry in host._map_data.get("destructible_covers", []):
		var d: Dictionary = entry
		var cover := DestructibleCover.new()
		host.add_child(cover)
		cover.position = d.get("pos", Vector2.ZERO)
		cover.reset_physics_interpolation()
		cover.z_index = -1  # 배우(플레이어/적) 뒤 · 항상 플레이어가 보이게
		cover.setup(float(d.get("w", 96.0)), float(d.get("h", 72.0)), int(d.get("hp", 3)),
			str(d.get("style", "car")))

# 솔리드 장애물(붕괴 잔해 등) · MapData "hurdles" 배열. {x, w, h}. 두 방향 솔리드(넘어야 함).
# 강제 전진 맵에서 점프/등반을 강제해 시간 손실 → 추격 벽이 따라붙게 만드는 요소.
func _build_hurdles() -> void:
	for entry in host._map_data.get("hurdles", []):
		var d: Dictionary = entry
		var hx: float = float(d.get("x", 0.0))
		var hw: float = float(d.get("w", 50.0))
		var hh: float = float(d.get("h", 100.0))
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		host.add_child(body)
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(hw, hh)
		col.shape = shape
		col.position = Vector2(hx, host.GROUND_Y - hh * 0.5)
		body.add_child(col)
		# 잔해 비주얼 · "배경 그림 같아 안 보인다"(사용자 2026-08-17 붕괴 갱도) 반영:
		# 몸체를 밝히고 상단 주의 띠 + 어두운 외곽선으로 "밟고 넘는 실물"임을 명확히
		# (known_issues 솔리드 가시성 규칙과 동형 · 전 맵 공용이라 일괄 적용).
		var hpts := PackedVector2Array([
			Vector2(hx - hw * 0.5, host.GROUND_Y), Vector2(hx - hw * 0.42, host.GROUND_Y - hh),
			Vector2(hx + hw * 0.28, host.GROUND_Y - hh * 0.86), Vector2(hx + hw * 0.5, host.GROUND_Y)])
		var vis := Polygon2D.new()
		vis.color = Color(0.26, 0.24, 0.22)
		vis.polygon = hpts
		vis.z_index = -1
		host.add_child(vis)
		# 앞면 음영 · 우측이 살짝 어두운 이면(입체감).
		var shade := Polygon2D.new()
		shade.color = Color(0.16, 0.15, 0.14)
		shade.polygon = PackedVector2Array([
			Vector2(hx + hw * 0.02, host.GROUND_Y), Vector2(hx + hw * 0.28, host.GROUND_Y - hh * 0.86),
			Vector2(hx + hw * 0.5, host.GROUND_Y)])
		shade.z_index = -1
		host.add_child(shade)
		# 외곽선 · 어두운 윤곽으로 배경과 분리.
		var outline := Line2D.new()
		outline.points = hpts
		outline.closed = true
		outline.width = 2.0
		outline.default_color = Color(0.05, 0.05, 0.06, 0.9)
		outline.z_index = -1
		host.add_child(outline)
		# 상단 주의 띠 · 착지면 인지(발판 상단 발광과 같은 문법, 앰버).
		var edge := ColorRect.new()
		edge.color = Color(0.86, 0.63, 0.25, 0.85)
		edge.position = Vector2(hx - hw * 0.42, host.GROUND_Y - hh)
		edge.size = Vector2(hw * 0.68, 3.0)
		edge.z_index = -1
		host.add_child(edge)

# 차폐 니치 · 빔의 세이프존(비솔리드, 자유 이동). 통로 뒷벽의 오목한 차폐 벽감 + 발밑 사각 마킹.
# 세이프 판정은 SweepBeam이 x밴드로 하고, 여기선 "여기 서면 스캔 사각"을 읽히게 하는 시각만.
func _build_cover_niches() -> void:
	var niches: Array = host._map_data.get("cover_niches", [])
	if niches.is_empty():
		return
	var s_half: float = float(host._map_data.get("niche_half", 90.0))
	# 숨기 존 등록(2026-08-22 능동 숨기) · _tick_hide_zone이 매 틱 플레이어 밴드 판정에 쓴다.
	_hide_niche_xs = niches.duplicate()
	_hide_niche_half = s_half
	for nx_raw in niches:
		var nx: float = float(nx_raw)
		# 뒷벽 차폐 벽감(오목) · 어두운 리세스. 안쪽으로 갈수록 어두운 2겹 = "뒤로 숨는 깊이".
		var recess := ColorRect.new()
		recess.color = Color(0.08, 0.10, 0.12, 0.92)
		recess.position = Vector2(nx - s_half, host.GROUND_Y - 210.0)
		recess.size = Vector2(s_half * 2.0, 210.0)
		recess.z_index = -8
		host.add_child(recess)
		var recess_core := ColorRect.new()
		recess_core.color = Color(0.04, 0.05, 0.07, 0.9)
		recess_core.position = Vector2(nx - s_half * 0.62, host.GROUND_Y - 196.0)
		recess_core.size = Vector2(s_half * 1.24, 196.0)
		recess_core.z_index = -8
		host.add_child(recess_core)
		# 세이프존 경계 기둥(양옆) · 차폐 프레임.
		for sx in [nx - s_half, nx + s_half]:
			var post := ColorRect.new()
			post.color = Color(0.17, 0.19, 0.23)
			post.position = Vector2(float(sx) - 3.0, host.GROUND_Y - 210.0)
			post.size = Vector2(6.0, 210.0)
			post.z_index = -2
			host.add_child(post)
		# 발밑 세이프 밴드 마킹(시안) · "여기 서면 스캔 사각". 대사가 "파란 띠가 칠해진 대피 칸"을
		# 가리키므로 실제로 읽히는 밝기로(종전 alpha 0.22는 스크린샷에서 식별 불가, 2026-08-22).
		var floor_mark := ColorRect.new()
		floor_mark.color = Color(0.35, 0.85, 0.95, 0.55)
		floor_mark.position = Vector2(nx - s_half, host.GROUND_Y - 7.0)
		floor_mark.size = Vector2(s_half * 2.0, 7.0)
		floor_mark.z_index = -1
		host.add_child(floor_mark)
		var floor_core := ColorRect.new()
		floor_core.color = Color(0.62, 0.95, 1.0, 0.75)
		floor_core.position = Vector2(nx - s_half, host.GROUND_Y - 7.0)
		floor_core.size = Vector2(s_half * 2.0, 2.0)
		floor_core.z_index = -1
		host.add_child(floor_core)
		# 상단 차폐 라벨 아이콘 · 사각(감시 사각) 표식.
		var cap := ColorRect.new()
		cap.color = Color(0.30, 0.72, 0.82, 0.5)
		cap.position = Vector2(nx - 10.0, host.GROUND_Y - 206.0)
		cap.size = Vector2(20.0, 6.0)
		cap.z_index = -1
		host.add_child(cap)

func _build_platforms_fallback() -> void:
	# 안전한 일자형 폴백 (튜토리얼/플레이그라운드용)
	var entries: Array = [
		{"pos": Vector2(700, 510), "w": 220.0},
		{"pos": Vector2(1100, 480), "w": 220.0},
		{"pos": Vector2(1500, 440), "w": 220.0},
		{"pos": Vector2(1900, 480), "w": 220.0},
		{"pos": Vector2(2400, 510), "w": 220.0},
		{"pos": Vector2(2900, 470), "w": 220.0},
		{"pos": Vector2(3400, 440), "w": 220.0},
		{"pos": Vector2(3900, 480), "w": 220.0},
	]
	for entry in entries:
		var d: Dictionary = entry
		var p: Vector2 = d.get("pos", Vector2.ZERO)
		_build_platform(p.x, p.y, float(d.get("w", 220.0)))

func _build_decorations() -> void:
	if host._room_art:
		return
	# 천장 라이트 (드문드문)
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 31 + 5
	var x: float = 200.0
	while x < host.STAGE_LENGTH:
		var beam := ColorRect.new()
		beam.color = Color(0.92, 0.88, 0.55, 0.06)
		beam.position = Vector2(x - 30.0, -200.0)
		beam.size = Vector2(60.0, 700.0)
		beam.z_index = -8
		host.add_child(beam)
		x += rng.randf_range(420.0, 720.0)

func _build_hazards() -> void:
	# §4 거짓 렌더 · 위장 함정(가시를 안전한 바닥으로 렌더 강탈). 일반 spikes와 독립이라 먼저.
	_build_disguised_spikes()
	# 가시 함정 · MapData가 명시한 (x, y) 좌표에 배치. y가 없으면 GROUND_Y 폴백.
	var spikes: Array = host._map_data.get("spikes", [])
	if not spikes.is_empty():
		for entry in spikes:
			var d: Dictionary = entry
			var sx: float = float(d.get("x", 0.0))
			var sy: float = float(d.get("y", host.GROUND_Y - 6.0))
			var sw: float = float(d.get("w", 90.0))
			var sd: int = int(d.get("dmg", 1))
			_build_spike(sx, sw, sy, sd)
		return
	# 폴백 (디버그/플레이그라운드)
	# 세그먼트가 명시 차단 가능 · 지하철 방2(선로)는 자동 가시가 벽감 세이프존 옆에 깔려
	# 열차 회피 동선을 오염시킨다(2026-08-16 스크린샷 검증에서 발견).
	if bool(host._map_data.get("no_spike_fallback", false)):
		return
	if not "함정" in GameState.current_route_tags:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 137 + 11 + hash(GameState.current_route_id)
	var count: int = 2 if GameState.current_stage <= 1 else 3
	for i in count:
		var base_x: float = lerp(900.0, host.STAGE_LENGTH - 600.0, float(i + 1) / float(count + 1))
		var x: float = base_x + rng.randf_range(-80.0, 80.0)
		_build_spike(x, 90.0, host.GROUND_Y - 6.0)

# 발사 함정 · MapData 레이아웃의 "traps" 배열에서 생성. 각 항목:
#   {x, y, dir("left"/"right"/"up"/"down"), interval, phase, telegraph(선택), dmg(선택)}
func _build_traps() -> void:
	for entry in host._map_data.get("traps", []):
		var d: Dictionary = entry
		var trap := BulletTrap.new()
		trap.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
		trap.damage = int(d.get("dmg", 1))
		trap.burst = int(d.get("burst", 3))
		host.add_child(trap)
		trap.setup(_dir_from_str(str(d.get("dir", "left"))), float(d.get("interval", 1.6)),
			float(d.get("phase", 0.0)), float(d.get("telegraph", 0.5)),
			str(d.get("mode", "periodic")), str(d.get("trigger_id", "")))
		_traps_present = true
	# 레이저 탐지선 · 가로지르면 같은 trigger_id 포탑 발동(포탑과 분리 배치).
	for entry in host._map_data.get("tripwires", []):
		var d: Dictionary = entry
		var tw := LaserTripwire.new()
		tw.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
		host.add_child(tw)
		tw.setup(_dir_from_str(str(d.get("dir", "down"))), float(d.get("len", 240.0)),
			str(d.get("trigger_id", "")), float(d.get("cooldown", 2.2)))
		_traps_present = true
	# 증기 분출구(냉각 시설) · 바닥에서 위로 h만큼 주기 분출. phase 생략 시 x로 위상 분산(엇갈림).
	for entry in host._map_data.get("steam_vents", []):
		var sv: Dictionary = entry
		var vent := SteamVent.new()
		var vx: float = float(sv.get("x", 0.0))
		vent.position = Vector2(vx, host.GROUND_Y)
		vent.height = float(sv.get("h", 260.0))
		vent.phase = float(sv.get("phase", fmod(vx * 0.0011, 1.0)))
		host.add_child(vent)
	# (증기 분출구는 자체 텔레그래프라 _traps_present "못 잡는 함정" 경고는 불필요.)

func _dir_from_str(s: String) -> Vector2:
	match s:
		"right": return Vector2.RIGHT
		"up":    return Vector2.UP
		"down":  return Vector2.DOWN
		_:       return Vector2.LEFT

func _build_spike(center_x: float, w: float, base_y: float = -1.0, dmg: int = 1) -> void:
	# base_y는 가시 베이스의 y. 가시는 base_y 위로 20px 솟음.
	# 베이스를 미니 플랫폼 형태로 · 3단 패널 + 외곽선 + 모서리 위험 캡.
	# 가시는 항상 바닥/플랫폼 위에 박힌 형태로만 등장(매다는 컨셉 폐지).
	# dmg: 가시 데미지(default 1, sewers 우측 등 강조 함정은 2).
	if base_y < 0.0:
		base_y = host.GROUND_Y - 6.0
	var x_start: float = center_x - w * 0.5
	var x_end: float = center_x + w * 0.5
	# 베이스 · 다른 플랫폼과 같은 3단 패널(본체/상단/그림자) + 외곽선 + 모서리 캡.
	# 좌우 5px씩 확장으로 외형이 단단히 박힌 듯.
	var base_x: float = x_start - 5.0
	var base_w: float = w + 10.0
	var base_top: float = base_y - 3.0
	var dmg_color: Color = Color(0.85, 0.30, 0.30) if dmg < 2 else Color(1.0, 0.45, 0.20)
	# (0) dmg 2 위험 광채 · 베이스 뒤로 옅게
	if dmg >= 2:
		var glow := ColorRect.new()
		glow.color = Color(1.0, 0.45, 0.20, 0.18)
		glow.position = Vector2(base_x - 4.0, base_top - 6.0)
		glow.size = Vector2(base_w + 8.0, 24.0)
		host.add_child(glow)
	# (2) 본체 · 어두운 금속, 12px
	var body := ColorRect.new()
	body.color = Color(0.14, 0.16, 0.20)
	body.position = Vector2(base_x, base_top + 2.0)
	body.size = Vector2(base_w, 10.0)
	host.add_child(body)
	# (3) 상단 위험 띠 · 2px, dmg 색
	var top_band := ColorRect.new()
	top_band.color = dmg_color
	top_band.position = Vector2(base_x, base_top)
	top_band.size = Vector2(base_w, 2.0)
	host.add_child(top_band)
	# (4) 하단 그림자 · 2px
	var bot := ColorRect.new()
	bot.color = Color(0.04, 0.05, 0.07, 0.95)
	bot.position = Vector2(base_x, base_top + 12.0)
	bot.size = Vector2(base_w, 2.0)
	host.add_child(bot)
	# (5) 외곽선 · 다른 플랫폼과 동일 톤
	var outline := Line2D.new()
	outline.points = PackedVector2Array([
		Vector2(base_x, base_top),
		Vector2(base_x + base_w, base_top),
		Vector2(base_x + base_w, base_top + 14.0),
		Vector2(base_x, base_top + 14.0),
	])
	outline.closed = true
	outline.width = 0.8
	outline.default_color = Color(0.02, 0.03, 0.04, 0.65)
	outline.antialiased = true
	host.add_child(outline)
	# (6) 좌우 모서리 캡 · 위험 색으로 강조
	var cap_l := ColorRect.new()
	cap_l.color = dmg_color
	cap_l.position = Vector2(base_x - 2.0, base_top + 3.0)
	cap_l.size = Vector2(3.0, 5.0)
	host.add_child(cap_l)
	var cap_r := ColorRect.new()
	cap_r.color = dmg_color
	cap_r.position = Vector2(base_x + base_w - 1.0, base_top + 3.0)
	cap_r.size = Vector2(3.0, 5.0)
	host.add_child(cap_r)
	# (7) 가시 · 그림자(좌측 어두운 절반) + 본체. 베이스 안으로 살짝 묻힘.
	var spike_color: Color = Color(0.95, 0.30, 0.30) if dmg < 2 else Color(1.0, 0.40, 0.20)
	var spike_dark: Color = Color(0.55, 0.16, 0.18) if dmg < 2 else Color(0.62, 0.22, 0.12)
	for sx in range(int(x_start) + 12, int(x_end), 24):
		var fx: float = float(sx)
		var shadow := Polygon2D.new()
		shadow.color = spike_dark
		shadow.polygon = PackedVector2Array([
			Vector2(fx, base_top + 1.0),
			Vector2(fx + 6.0, base_top + 1.0),
			Vector2(fx + 6.0, base_top - 20.0),
		])
		host.add_child(shadow)
		var spike := Polygon2D.new()
		spike.color = spike_color
		spike.polygon = PackedVector2Array([
			Vector2(fx, base_top + 1.0),
			Vector2(fx + 12.0, base_top + 1.0),
			Vector2(fx + 6.0, base_top - 20.0),
		])
		host.add_child(spike)
	var zone := Area2D.new()
	zone.collision_layer = 0
	zone.collision_mask = 2  # 플레이어
	# 판정 = 보이는 가시와 일치(2026-08-21 사용자 "블랙아웃이 가시 판정 때문에 끊긴다"):
	# 종전 존(w × 36 · 중심 base_y-12)은 가시 끝(base_y-23)보다 7px 위 + 가시 없는 좌우
	# 베이스 여백까지 덮었다. → 세로는 끝높이까지만(24 · 중심 base_y-10), 가로는 14px 축소.
	zone.position = Vector2(center_x, base_y - 10.0)
	zone.set_meta("damage", dmg)
	host.add_child(zone)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(maxf(w - 14.0, 20.0), 24.0)
	col.shape = shape
	zone.add_child(col)
	zone.body_entered.connect(_on_spike_touched.bind(zone))

func _on_spike_touched(body: Node, zone: Area2D) -> void:
	if body == host.player and body.has_method("take_hit"):
		var d: int = 1
		if is_instance_valid(zone):
			d = int(zone.get_meta("damage", 1))
		SfxPlayer.play("spike_hit")
		body.take_hit(d)
		# §4 위장 함정 · 밟는 순간 거짓이 드러난다(하드 페널티 + 거짓 노출).
		if is_instance_valid(zone) and zone.has_meta("disguised_ref"):
			var ds: Node = zone.get_meta("disguised_ref")
			if is_instance_valid(ds) and ds.has_method("reveal"):
				ds.call("reveal")

# §4 거짓 렌더 · 위장 함정 빌더. deceit_spikes: [{x, y?, w?, dmg?}]. 진짜 가시(시각+데미지 zone)를
# _build_spike로 만든 뒤 시각만 숨기고(DisguisedSpike), 항상 켜진 지직거림 tell + 근접/밟기 리빌.
func _build_disguised_spikes() -> void:
	var arr: Array = host.waves._deceit_slots("deceit_spikes")
	if arr.is_empty() or GameState.story_mode:
		return   # 스토리 모드는 단순화 · 거짓 렌더 제외(deceits와 동형)
	for entry in arr:
		var d: Dictionary = entry
		_spawn_disguised_spike(float(d.get("x", 0.0)), float(d.get("y", host.GROUND_Y - 6.0)),
			float(d.get("w", 120.0)), int(d.get("dmg", 2)))   # 하드 페널티 기본 dmg2(§4.1)

# 위장 함정 1개 스폰 · 맵 빌드(deceit_spikes)와 런타임 소환(14-1 P2 빙의) 공용.
# 반환 [zone(Area2D), ds(DisguisedSpike)] · 런타임 소환자는 이걸로 종료 시 해제한다.
func _spawn_disguised_spike(sx: float, sy: float, sw: float, sd: int) -> Array:
	# 진짜 가시를 만들고, _build_spike가 Stage에 붙인 자식(시각 + Area2D zone)을 캡처.
	var before: int = host.get_child_count()
	_build_spike(sx, sw, sy, sd)
	var visuals: Array = []
	var zone: Area2D = null
	for i in range(before, host.get_child_count()):
		var n: Node = host.get_child(i)
		if n is Area2D:
			zone = n
		else:
			visuals.append(n)
	# 위장 컨트롤러 · 시각 숨김 + tell + 리빌.
	var ds := DisguisedSpike.new()
	host.add_child(ds)
	ds.position = Vector2(sx, sy)   # Stage는 원점이라 position=global
	ds.reset_physics_interpolation()
	ds.setup(visuals, sw)
	# 밟는 순간 정체 노출 · zone에 컨트롤러 참조.
	if zone != null:
		zone.set_meta("disguised_ref", ds)
	return [zone, ds]

# 토글 가능한 가시 · 시각 + 콜리전을 그룹으로 묶어 한 번에 on/off.
# datacenter 측면 레버에서 메인 통로 가시를 끄는 데 사용.
# 반환된 Node2D를 _set_spike_group_active(node, false)로 끄면 모든 시각이 어두워지고
# 콜리전이 disabled 된다.
func _spawn_toggleable_spike(center_x: float, w: float, base_y: float, dmg: int = 1) -> Node2D:
	var group := Node2D.new()
	group.name = "ToggleableSpike"
	host.add_child(group)
	# 마커 위치 · 시각/zone은 절대좌표로 add_child하던 _build_spike와 다르게 group 자식으로 이전.
	var children_before: Array = host.get_children()
	_build_spike(center_x, w, base_y, dmg)
	# _build_spike가 Stage에 자식으로 붙인 노드들을 group으로 reparent.
	# 마지막 N개 (children_before 이후)가 새로 추가된 것들.
	var current: Array = host.get_children()
	var added: Array = []
	for i in range(children_before.size(), current.size()):
		added.append(current[i])
	for n in added:
		host.remove_child(n)
		group.add_child(n)
	# 그룹 자식 중 Area2D를 zone meta로 보관 (toggle 시 disabled 적용).
	for n in group.get_children():
		if n is Area2D:
			group.set_meta("zone", n)
			break
	group.set_meta("active", true)
	return group

func _set_spike_group_active(group: Node2D, active: bool) -> void:
	if group == null or not is_instance_valid(group):
		return
	group.set_meta("active", active)
	# 시각 · 활성=원래 색, 비활성=어두운 회색 페이드.
	var tw := group.create_tween()
	tw.tween_property(group, "modulate", Color(1, 1, 1, 1) if active else Color(0.30, 0.30, 0.32, 0.45), 0.45)
	# 콜리전 · Area2D 자식의 CollisionShape2D를 disabled 토글.
	var zone: Area2D = group.get_meta("zone", null)
	if zone != null and is_instance_valid(zone):
		for c in zone.get_children():
			if c is CollisionShape2D:
				(c as CollisionShape2D).set_deferred("disabled", not active)

func _build_platform(x: float, y: float, w: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.add_to_group("platform")
	host.add_child(body)
	var col := CollisionShape2D.new()
	col.one_way_collision = true  # 위에서만 착지 가능 · 아래에서 점프 시 통과
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, 24.0)
	col.shape = shape
	col.position = Vector2(x, y)
	body.add_child(col)
	if host._room_art:
		return

	# 플랫폼 비주얼 · 3단 패널(밝은 상부 / 어두운 본체 / 더 어두운 그림자) + 외곽선
	# + 상단 발광 라인 + 좌우 모서리 발광 캡으로 입체감.
	# 2026-08-17 폴리시: 본체 그라디언트 + 하부 브래킷 + 아래 드롭 섀도 + env 색조 발광 ·
	# 전 맵 공유라 한 번의 업그레이드가 모든 맵의 "만든 구조물" 질감이 된다.
	var px: float = x - w * 0.5
	var py: float = y - 12.0
	# 본체 (16px, 어두운) + 상단이 살짝 밝은 그라디언트 오버레이
	host.backdrop._add_filled_rect(Vector2(px, py + 4.0), Vector2(w, 16.0), Color(0.14, 0.16, 0.20))
	host.backdrop._add_vgrad(Vector2(px, py + 4.0), Vector2(w, 16.0), Color(1, 1, 1, 0.06), Color(0, 0, 0, 0.14), 0)
	# 상단 패널 (4px, 밝은)
	host.backdrop._add_filled_rect(Vector2(px, py), Vector2(w, 4.0), Color(0.42, 0.46, 0.54))
	# 하단 패널 (4px, 가장 어두운 · 그림자)
	host.backdrop._add_filled_rect(Vector2(px, py + 20.0), Vector2(w, 4.0), Color(0.06, 0.07, 0.09))
	# 하부 브래킷 · 발판 양끝 밑의 짧은 사선 지지(허공 부유감 완화). 폭이 충분할 때만.
	if w >= 100.0:
		for bk in [px + w * 0.16, px + w * 0.84]:
			var br := Polygon2D.new()
			br.color = Color(0.10, 0.11, 0.15)
			br.polygon = PackedVector2Array([
				Vector2(float(bk) - 9.0, py + 24.0), Vector2(float(bk) + 9.0, py + 24.0),
				Vector2(float(bk) + 3.0, py + 34.0), Vector2(float(bk) - 3.0, py + 34.0)])
			host.add_child(br)
	# 아래 드롭 섀도 · 발판이 공간에 떠 있음을 배경 위에 옅게.
	host.backdrop._add_vgrad(Vector2(px + 3.0, py + 24.0), Vector2(w - 6.0, 14.0), Color(0, 0, 0, 0.22), Color(0, 0, 0, 0.0), 0)
	# 본체 표면 마이크로 패널 라인 (입체감) · 너비가 충분할 때만
	if w >= 120.0:
		var seam_x: float = px + w * 0.5
		var seam := ColorRect.new()
		seam.color = Color(0.06, 0.07, 0.09, 0.65)
		seam.position = Vector2(seam_x - 0.5, py + 6.0)
		seam.size = Vector2(1.0, 12.0)
		host.add_child(seam)
	# 외곽선 박스 · 형태만 잡는 정도로 옅게(쟁한 느낌 방지).
	var outline := Line2D.new()
	outline.points = PackedVector2Array([
		Vector2(px, py),
		Vector2(px + w, py),
		Vector2(px + w, py + 24.0),
		Vector2(px, py + 24.0),
	])
	outline.closed = true
	outline.width = 0.8
	outline.default_color = Color(0.04, 0.05, 0.07, 0.50)
	outline.antialiased = true
	host.add_child(outline)
	# 상단 발광 라인 (착지면 인지) · env 액센트 색조(맵 성격이 발판 조명에도 실림, 2026-08-17).
	var pacc: Color = host.backdrop._env_palette(host.backdrop._indoor_env())["accent"]
	var glow_col: Color = pacc.lerp(Color(1, 1, 1), 0.30)
	var glow := ColorRect.new()
	glow.color = Color(glow_col.r, glow_col.g, glow_col.b, 0.7)
	glow.position = Vector2(px + 2.0, py - 1.0)
	glow.size = Vector2(w - 4.0, 1.6)
	host.add_child(glow)
	# 좌우 모서리 발광 캡 · 발광 라인과 같은 계열(살짝 더 밝게).
	var cap_col: Color = pacc.lerp(Color(1, 1, 1), 0.45)
	var cap_l := ColorRect.new()
	cap_l.color = Color(cap_col.r, cap_col.g, cap_col.b, 0.9)
	cap_l.position = Vector2(px - 2.0, py + 2.0)
	cap_l.size = Vector2(3.0, 4.0)
	host.add_child(cap_l)
	var cap_r := ColorRect.new()
	cap_r.color = Color(cap_col.r, cap_col.g, cap_col.b, 0.9)
	cap_r.position = Vector2(px + w - 1.0, py + 2.0)
	cap_r.size = Vector2(3.0, 4.0)
	host.add_child(cap_r)

func _build_wall(x: float) -> void:
	# 세로 맵에서도 벽이 월드 전체 높이를 덮도록 height를 동적으로.
	var wall_height: float = host._world_size.y + 400.0
	var body := StaticBody2D.new()
	body.collision_layer = 1
	# 맵 경계벽 · 게임 내 "실제 벽"이 아니라 월드 끝 가드. Bullet은 여기 맞아도 impact SFX 안 냄.
	body.add_to_group("boundary_wall")
	host.add_child(body)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(60.0, wall_height)
	col.shape = shape
	col.position = Vector2(x, host._world_size.y * 0.5)
	body.add_child(col)
	if host._room_art:
		return

	# 벽 시각 · 본체 + 안쪽 모서리 발광 라인 + 패널 분할 (수직 stripe).
	var wx: float = x - 30.0
	var wtop: float = -200.0
	var wh: float = wall_height
	host.backdrop._add_filled_rect(Vector2(wx, wtop), Vector2(60.0, wh), Color(0.06, 0.07, 0.09))
	# 안쪽 면(보이는 쪽) · STAGE_LENGTH 끝(x>STAGE_LENGTH)이면 왼쪽이 안쪽, 시작(x<0)이면 오른쪽이 안쪽
	var inner_left: bool = x >= 0.0   # 우측 벽이면 왼쪽 면이 실내를 향한다
	var inner_x: float = wx if inner_left else (wx + 56.0)
	# 안쪽 면 그라디언트 · 실내 빛을 받는 면(플랫 슬래브 탈피, 2026-08-17 폴리시).
	var face_grad := Polygon2D.new()
	var gx0: float = inner_x if inner_left else inner_x - 14.0
	face_grad.polygon = PackedVector2Array([
		Vector2(gx0, wtop), Vector2(gx0 + 18.0, wtop),
		Vector2(gx0 + 18.0, wtop + wh), Vector2(gx0, wtop + wh)])
	var fg_in := Color(0.16, 0.18, 0.24, 0.5)
	var fg_out := Color(0.16, 0.18, 0.24, 0.0)
	face_grad.vertex_colors = PackedColorArray(
		[fg_in, fg_out, fg_out, fg_in] if inner_left else [fg_out, fg_in, fg_in, fg_out])
	face_grad.z_index = -2
	host.add_child(face_grad)
	# 안쪽 모서리 발광 · env 액센트 색조(발판·지평선과 같은 계열).
	var wacc: Color = host.backdrop._env_palette(host.backdrop._indoor_env())["accent"]
	var glow := ColorRect.new()
	glow.color = Color(wacc.r, wacc.g, wacc.b, 0.5)
	glow.position = Vector2(inner_x, wtop)
	glow.size = Vector2(2.0, wh)
	glow.z_index = -2
	host.add_child(glow)
	# 수평 패널 분할 라인 (60px 간격) + 이음새 볼트 점(안쪽 면 · 구조물 질감)
	var ly: float = wtop + 40.0
	while ly < wtop + wh:
		var seam := ColorRect.new()
		seam.color = Color(0.02, 0.03, 0.04, 0.85)
		seam.position = Vector2(wx, ly)
		seam.size = Vector2(60.0, 1.0)
		host.add_child(seam)
		var bolt := ColorRect.new()
		bolt.color = Color(0.30, 0.34, 0.42, 0.8)
		bolt.position = Vector2(inner_x + (5.0 if inner_left else -7.0), ly - 3.0)
		bolt.size = Vector2(2.0, 2.0)
		bolt.z_index = -2
		host.add_child(bolt)
		ly += 60.0

var _traps_present: bool = false

# ─── 대피 칸 숨기 존(2026-08-22 사용자 안: "뒤로 숨는 공간" + 능동 입력) ───
# 칠해진 칸 x밴드 안이면 Player.hide_zone을 켠다 · ▼ 홀드로 숨기(판정·연출은 Player).
# 첫 진입 1회 티칭: 어느 칸에서든 조작을 모른 채 빔/열차를 맞는 일이 없게.
var _hide_niche_xs: Array = []
var _hide_niche_half: float = 90.0
var _hide_hint_shown: bool = false

func _tick_hide_zone() -> void:
	if _hide_niche_xs.is_empty() or host.player == null or not is_instance_valid(host.player):
		return
	var px: float = host.player.global_position.x
	var inz: bool = false
	for nx in _hide_niche_xs:
		if absf(px - float(nx)) <= _hide_niche_half:
			inz = true
			break
	host.player.set("hide_zone", inz)
	if inz and not _hide_hint_shown:
		_hide_hint_shown = true
		# EN: "That recess is deep enough to hide in. Hold Down inside the marked bay."
		host.subtitles._show_veil_subtitle("칠해진 칸 안쪽은 몸을 숨길 만큼 깊습니다. 칸 안에서 아래 키를 꾹 누르십시오.", 3.6)
