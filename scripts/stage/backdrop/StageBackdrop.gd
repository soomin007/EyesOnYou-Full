class_name StageBackdrop
extends BackdropKit
# 맵 배경의 조립 담당. 공통 바탕(하늘과 도시 실루엣, 또는 실내 벽과 천장)을 깔고, 그 위에 계열 파일의 시그니처 배경을 얹는다.
# Stage._build_world 가 맨 먼저 _build_background 를 부른다. 장식 다음에는 _build_route_ambience 를 부른다.
# 매 프레임 할 일은 Stage._process 가 tick 으로 넘긴다.

# 키 하나는 한 계열에만 적는다. 겹치면 앞선 계열이 그린다.
var _families: Array[BackdropKit] = []
var _drawn_by: BackdropKit = null   # 이번 방을 그린 계열

func _init(stage: Stage) -> void:
	super(stage)
	for family: BackdropKit in [
		StreetBackdrop.new(stage), GarageBackdrop.new(stage), WaterBackdrop.new(stage),
		PowerBackdrop.new(stage), CargoBackdrop.new(stage), FacilityBackdrop.new(stage),
		SubwayBackdrop.new(stage), HazardBackdrop.new(stage), EscapeBackdrop.new(stage),
	]:
		_families.append(family)

func tick(delta: float) -> void:
	if _drawn_by != null:
		_drawn_by.tick(delta)

func _add_dust_motes() -> void:
	var motes := _DustMotes.new()
	motes.area = Rect2(-100.0, -150.0, host.STAGE_LENGTH + 200.0, host.GROUND_Y + 130.0)
	motes.count = clampi(int(host.STAGE_LENGTH / 160.0), 12, 30)
	host.add_child(motes)

func _build_background() -> void:
	if host._room_art:
		_add_dust_motes()
		return
	# 세계 크기에 맞춰 배경 확장
	var bg_height: float = host._world_size.y + 600.0
	var bg_w: float = host.STAGE_LENGTH + 400.0
	var bg := ColorRect.new()
	bg.color = _stage_color()
	bg.position = Vector2(-200, -300)
	bg.size = Vector2(bg_w, bg_height)
	bg.z_index = -20
	host.add_child(bg)

	# 상단 비네팅 · 하드 밴드 2겹 → 매끈한 그라디언트(2026-08-17 폴리시).
	_add_vgrad(Vector2(-200, -300), Vector2(bg_w, 430.0), Color(0, 0, 0, 0.72), Color(0, 0, 0, 0.0), -19)
	# 지면 공기층 · 지평 근처가 옅게 밝아지는 층(바닥과 배경이 만나는 자리의 깊이감).
	var sc: Color = _stage_color()
	var air := Color(minf(1.0, sc.r * 1.7 + 0.03), minf(1.0, sc.g * 1.7 + 0.04), minf(1.0, sc.b * 1.7 + 0.05))
	_add_vgrad(Vector2(-200, host.GROUND_Y - 170.0), Vector2(bg_w, 170.0),
		Color(air.r, air.g, air.b, 0.0), Color(air.r, air.g, air.b, 0.16), -19)
	# 부유 먼지 모트 · 실내/실외 공통 공기감(플레이 영역 전체에 옅게).
	_add_dust_motes()

	# 별/티끌 · 외곽 루트(외곽 진입로 / 외벽 옥상 / 외곽 순찰로)에서만. 실내 맵엔 어색.
	var outdoor_routes: Array = ["route_back_alley", "route_rooftops", "route_perimeter"]
	if GameState.current_route_id in outdoor_routes:
		var srng := RandomNumberGenerator.new()
		srng.seed = GameState.current_stage * 911 + 17
		var star_count: int = 80
		for i in star_count:
			var s := ColorRect.new()
			var sa: float = srng.randf_range(0.10, 0.32)
			s.color = Color(0.85, 0.92, 1.0, sa)
			s.position = Vector2(srng.randf_range(-150, host.STAGE_LENGTH + 150), srng.randf_range(-280, host.GROUND_Y - 200))
			var sz: float = srng.randf_range(1.0, 2.4)
			s.size = Vector2(sz, sz)
			s.z_index = -18
			host.add_child(s)

	# 멀리 있는 실루엣 기둥 · HORIZONTAL 맵에서만
	if host._world_type != "HORIZONTAL":
		return
	# 실내 맵(주차장/펌프장/변전소/창고/시설)은 야경 도시 실루엣 대신 실내 구조 배경.
	# (원래 데모 맵은 _indoor_env가 빈 문자열 → 아래 기존 스카이라인 유지 = 무회귀.)
	var _ienv: String = _indoor_env()
	if _ienv != "":
		_build_indoor_backdrop(_ienv)
		return
	# 핵심 회수는 자체 완결 배경(_ambience_core_arena) · 최심부에 도시 스카이라인은 모순.
	if GameState.current_route_id == "route_core_recovery":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 7919 + 13
	# 후경 · 멀리, 어두움
	var x: float = -100.0
	while x < host.STAGE_LENGTH + 200.0:
		var w: float = rng.randf_range(40.0, 90.0)
		var h: float = rng.randf_range(180.0, 380.0)
		_add_silhouette_pillar(Vector2(x, host.GROUND_Y - h), Vector2(w, h + 20.0), Color(0.02, 0.025, 0.035, 0.88), -15)
		x += w + rng.randf_range(80.0, 220.0)
	# 중경 · 살짝 가깝고 더 어두움 + 옥상 안테나/창문 점
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = GameState.current_stage * 7919 + 41
	var x2: float = -60.0
	while x2 < host.STAGE_LENGTH + 200.0:
		var w2: float = rng2.randf_range(60.0, 130.0)
		var h2: float = rng2.randf_range(120.0, 260.0)
		var pos2: Vector2 = Vector2(x2, host.GROUND_Y - h2)
		var sz2: Vector2 = Vector2(w2, h2 + 20.0)
		_add_silhouette_pillar(pos2, sz2, Color(0.04, 0.05, 0.07, 0.95), -13)
		# 작은 창문 점들 (옅은 따뜻색)
		var win_rows: int = int(h2 / 30.0)
		for r in win_rows:
			if rng2.randf() < 0.35:
				var win := ColorRect.new()
				win.color = Color(0.95, 0.85, 0.55, rng2.randf_range(0.35, 0.65))
				win.position = Vector2(pos2.x + rng2.randf_range(8, w2 - 12), pos2.y + 18 + r * 30 + rng2.randf_range(0, 6))
				win.size = Vector2(rng2.randf_range(2, 4), rng2.randf_range(2, 3))
				win.z_index = -12
				host.add_child(win)
		x2 += w2 + rng2.randf_range(60.0, 180.0)

func _build_indoor_backdrop(env: String) -> void:
	var pal: Dictionary = _env_palette(env)
	var pillar_col: Color = pal["pillar"]
	var accent: Color = pal["accent"]
	var w: float = host.STAGE_LENGTH
	# 천장 슬래브 · 상단 구조물(도시 실루엣 대체).
	var ceil := ColorRect.new()
	ceil.color = pillar_col.darkened(0.35)
	ceil.position = Vector2(-200.0, -300.0)
	ceil.size = Vector2(w + 400.0, 210.0)
	ceil.z_index = -16
	host.add_child(ceil)
	var ceil_edge := ColorRect.new()
	ceil_edge.color = Color(accent.r, accent.g, accent.b, 0.22)
	ceil_edge.position = Vector2(-200.0, -92.0)
	ceil_edge.size = Vector2(w + 400.0, 3.0)
	ceil_edge.z_index = -15
	host.add_child(ceil_edge)
	# 지하철 · 지지 기둥 없음. 등간격 수직 스트라이프가 "맵이 다 똑같은" 인상의 주범이었고
	# (known_issues "수직 기둥" 규칙, 사용자 2026-08-17), 지하철의 정체성은 수평(선로·타일 줄눈).
	# 벽 타일 밴드 + 가로 줄눈 2줄만 깔고, 방별 시그니처는 각 _ambience_subway_*가 얹는다.
	if env == "subway":
		var wall := ColorRect.new()
		wall.color = pillar_col.lightened(0.05)
		wall.position = Vector2(-200.0, 130.0)
		wall.size = Vector2(w + 400.0, host.GROUND_Y - 130.0 + 60.0)
		wall.z_index = -15
		host.add_child(wall)
		for gy in [210.0, 330.0]:
			var grout := ColorRect.new()
			grout.color = Color(accent.r, accent.g, accent.b, 0.10)
			grout.position = Vector2(-200.0, float(gy))
			grout.size = Vector2(w + 400.0, 2.0)
			grout.z_index = -14
			host.add_child(grout)
		return
	# 천장 형광등 + 빛 원뿔 · 전 실내 공통(등간격 램프는 천장 조명이라 디제시스에 맞다).
	var gap: float = 360.0
	var lx: float = 140.0
	while lx < w:
		var lamp := ColorRect.new()
		lamp.color = Color(accent.r, accent.g, accent.b, 0.42)
		lamp.position = Vector2(lx + gap * 0.5 - 55.0, -78.0)
		lamp.size = Vector2(110.0, 5.0)
		lamp.z_index = -12
		host.add_child(lamp)
		_add_light_cone(lx + gap * 0.5, -73.0, 110.0, 250.0, 320.0, Color(accent.r, accent.g, accent.b, 0.06), -12)
		lx += gap
	# env별 벽 구조 · 전 실내 공통이던 등간격 지지 기둥 폐지(known_issues "수직 기둥" 규칙 ·
	# "맵이 다 똑같다"의 주범). 환경마다 그 장소다운 벽 어휘를 쓴다(2026-08-17).
	match env:
		"garage":
			_backdrop_garage(pillar_col, accent, w)       # 콘크리트 기둥 = 주차장의 디제시스(유지·폴리시)
		"water":
			_backdrop_water(pillar_col, accent, w)        # 수평 배관 번들 + 습기 얼룩
		"electrical":
			_backdrop_electrical(pillar_col, accent, w)   # 배전 패널 + 케이블 트레이
		"warehouse":
			_backdrop_warehouse(pillar_col, accent, w)    # 상부 트러스 보 + 걸이 체인
		_:
			_backdrop_interior(pillar_col, accent, w)     # 벽 패널 이음새 + 드문 문 프레임

# 주차장 · 콘크리트 기둥(이 env만 기둥이 디제시스). 그라디언트 + 베이스 스커트 + 주의 띠.
func _backdrop_garage(pillar_col: Color, _accent: Color, w: float) -> void:
	var x: float = 180.0
	while x < w:
		_add_vgrad(Vector2(x - 27.0, -92.0), Vector2(54.0, host.GROUND_Y + 60.0),
			pillar_col.lightened(0.10), pillar_col.darkened(0.15), -14)
		var hl := ColorRect.new()
		hl.color = pillar_col.lightened(0.16)
		hl.position = Vector2(x - 27.0, -92.0)
		hl.size = Vector2(4.0, host.GROUND_Y + 60.0)
		hl.z_index = -13
		host.add_child(hl)
		var stripe := ColorRect.new()
		stripe.color = Color(0.85, 0.68, 0.25, 0.35)
		stripe.position = Vector2(x - 27.0, host.GROUND_Y - 140.0)
		stripe.size = Vector2(54.0, 14.0)
		stripe.z_index = -13
		host.add_child(stripe)
		var base := ColorRect.new()
		base.color = pillar_col.darkened(0.30)
		base.position = Vector2(x - 30.0, host.GROUND_Y - 34.0)
		base.size = Vector2(60.0, 34.0)
		base.z_index = -13
		host.add_child(base)
		x += 470.0

# 펌프장/응축기 · 벽을 달리는 대구경 배관 번들(수평) + 행어 + 바닥 습기 얼룩.
func _backdrop_water(pillar_col: Color, accent: Color, w: float) -> void:
	for entry in [[168.0, 20.0], [206.0, 12.0]]:
		var e: Array = entry
		var pipe := ColorRect.new()
		pipe.color = pillar_col.lightened(0.06)
		pipe.position = Vector2(-200.0, float(e[0]))
		pipe.size = Vector2(w + 400.0, float(e[1]))
		pipe.z_index = -14
		host.add_child(pipe)
		var glint := ColorRect.new()
		glint.color = Color(accent.r, accent.g, accent.b, 0.20)
		glint.position = Vector2(-200.0, float(e[0]) + 3.0)
		glint.size = Vector2(w + 400.0, 2.0)
		glint.z_index = -13
		host.add_child(glint)
	var hx: float = 260.0
	while hx < w:
		var hang := ColorRect.new()
		hang.color = pillar_col.darkened(0.2)
		hang.position = Vector2(hx, 146.0)
		hang.size = Vector2(6.0, 22.0)
		hang.z_index = -14
		host.add_child(hang)
		hx += 430.0
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 337 + 7
	for i in 5:
		var bx: float = rng.randf_range(200.0, w - 200.0)
		_add_vgrad(Vector2(bx, host.GROUND_Y - rng.randf_range(60.0, 120.0)),
			Vector2(rng.randf_range(60.0, 130.0), 80.0),
			Color(0.05, 0.09, 0.10, 0.0), Color(0.05, 0.09, 0.10, 0.35), -13)

# 변전소/중계소 · 벽면 배전 패널 + 케이블 트레이(수평) + 패널로 내려가는 드롭 케이블.
func _backdrop_electrical(pillar_col: Color, accent: Color, w: float) -> void:
	var tray := ColorRect.new()
	tray.color = pillar_col.darkened(0.1)
	tray.position = Vector2(-200.0, 150.0)
	tray.size = Vector2(w + 400.0, 9.0)
	tray.z_index = -14
	host.add_child(tray)
	var px: float = 300.0
	while px < w:
		var panel := ColorRect.new()
		panel.color = pillar_col.lightened(0.08)
		panel.position = Vector2(px, 208.0)
		panel.size = Vector2(130.0, 92.0)
		panel.z_index = -14
		host.add_child(panel)
		var pframe := ColorRect.new()
		pframe.color = pillar_col.darkened(0.25)
		pframe.position = Vector2(px + 4.0, 212.0)
		pframe.size = Vector2(122.0, 84.0)
		pframe.z_index = -13
		host.add_child(pframe)
		var cable := ColorRect.new()
		cable.color = pillar_col.darkened(0.05)
		cable.position = Vector2(px + 62.0, 159.0)
		cable.size = Vector2(3.0, 49.0)
		cable.z_index = -14
		host.add_child(cable)
		for di in 2:
			var dot := ColorRect.new()
			dot.color = Color(accent.r, accent.g, accent.b, 0.7)
			dot.position = Vector2(px + 14.0 + float(di) * 14.0, 220.0)
			dot.size = Vector2(5.0, 5.0)
			dot.z_index = -12
			host.add_child(dot)
		px += 560.0

# 창고 · 상부 트러스 보(수평 + 사선 브레이스) + 드문 걸이 체인.
func _backdrop_warehouse(pillar_col: Color, _accent: Color, w: float) -> void:
	var beam := ColorRect.new()
	beam.color = pillar_col.lightened(0.05)
	beam.position = Vector2(-200.0, 36.0)
	beam.size = Vector2(w + 400.0, 10.0)
	beam.z_index = -14
	host.add_child(beam)
	var bx: float = 60.0
	var flip: bool = false
	while bx < w:
		var brace := Polygon2D.new()
		brace.color = pillar_col.darkened(0.1)
		var x1: float = bx + (150.0 if not flip else 0.0)
		var x2: float = bx + (0.0 if not flip else 150.0)
		brace.polygon = PackedVector2Array([
			Vector2(x1, 46.0), Vector2(x1 + 6.0, 46.0),
			Vector2(x2 + 6.0, 96.0), Vector2(x2, 96.0)])
		brace.z_index = -14
		host.add_child(brace)
		flip = not flip
		bx += 150.0
	var cx: float = 520.0
	while cx < w:
		var chain := ColorRect.new()
		chain.color = pillar_col.darkened(0.15)
		chain.position = Vector2(cx, 46.0)
		chain.size = Vector2(2.0, 52.0)
		chain.z_index = -14
		host.add_child(chain)
		var hook := ColorRect.new()
		hook.color = pillar_col.lightened(0.1)
		hook.position = Vector2(cx - 3.0, 98.0)
		hook.size = Vector2(8.0, 6.0)
		hook.z_index = -14
		host.add_child(hook)
		cx += 760.0

# 일반 시설 · 벽 패널 가로 이음새 + 걸레받이 + 드문 문 프레임(오목).
func _backdrop_interior(pillar_col: Color, accent: Color, w: float) -> void:
	for sy in [214.0, 372.0]:
		var seam := ColorRect.new()
		seam.color = Color(accent.r, accent.g, accent.b, 0.07)
		seam.position = Vector2(-200.0, float(sy))
		seam.size = Vector2(w + 400.0, 2.0)
		seam.z_index = -14
		host.add_child(seam)
	var skirt := ColorRect.new()
	skirt.color = pillar_col.darkened(0.25)
	skirt.position = Vector2(-200.0, host.GROUND_Y - 16.0)
	skirt.size = Vector2(w + 400.0, 16.0)
	skirt.z_index = -14
	host.add_child(skirt)
	var dx: float = 420.0
	while dx < w - 200.0:
		var frame := ColorRect.new()
		frame.color = pillar_col.darkened(0.30)
		frame.position = Vector2(dx, host.GROUND_Y - 170.0)
		frame.size = Vector2(92.0, 170.0)
		frame.z_index = -14
		host.add_child(frame)
		var lintel := ColorRect.new()
		lintel.color = Color(accent.r, accent.g, accent.b, 0.22)
		lintel.position = Vector2(dx + 6.0, host.GROUND_Y - 164.0)
		lintel.size = Vector2(80.0, 3.0)
		lintel.z_index = -13
		host.add_child(lintel)
		dx += 860.0

func _build_route_ambience() -> void:
	if host._room_art:
		host.rival_marks._apply_act_rival_tint()
		return
	# 루트별 시각 분위기 · 콜리전 없는 ColorRect/Polygon overlay만 사용.
	# 방 체인 세그먼트는 layout의 "ambience" 키가 라우트 매핑보다 우선(방마다 배경이 다르다).
	if not _draw_family(str(host._map_data.get("ambience", ""))):
		_draw_family(GameState.current_route_id)
	host.rival_marks._apply_act_rival_tint()

func _draw_family(key: String) -> bool:
	for family in _families:
		if family.build(key):
			_drawn_by = family
			return true
	return false
