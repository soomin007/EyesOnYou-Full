class_name StreetBackdrop
extends BackdropKit
# 외곽과 거리 계열 배경: 뒷골목, 옥상, 감시탑, 격리 병동, 철거 구역(거리와 야적장).

const MAPS: Dictionary = {
	# 방의 ambience 키
	"demo_street": ["_ambience_demolition"],
	"demo_yard": ["_ambience_demo_yard"],
	# 라우트 id. route_perimeter 와 route_blackout 은 전용 배경이 없어 공통 바탕만 쓴다.
	"route_back_alley": ["_ambience_back_alley"],
	"route_rooftops": ["_ambience_rooftops"],
	"route_watchtower": ["_ambience_watchtower"],
	"route_ward": ["_ambience_ward"],
	"route_demolition_zone": ["_ambience_demolition"],
}

func build(key: String) -> bool:
	return _draw_from(MAPS, key)

# 철거 구역 · 잔해 더미 + 주의 테이프 + 먼지 안개 + 표지.
func _ambience_demolition() -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 457 + 13
	var x: float = 200.0
	while x < w:
		var rw: float = rng.randf_range(80.0, 160.0)
		var rh: float = rng.randf_range(40.0, 110.0)
		var pile := Polygon2D.new()
		pile.color = Color(0.16, 0.15, 0.14)
		pile.polygon = PackedVector2Array([
			Vector2(x, host.GROUND_Y), Vector2(x + rw * 0.3, host.GROUND_Y - rh),
			Vector2(x + rw * 0.7, host.GROUND_Y - rh * 0.7), Vector2(x + rw, host.GROUND_Y)])
		pile.z_index = -11
		host.add_child(pile)
		x += rw + rng.randf_range(120.0, 280.0)
	var tape := ColorRect.new()
	tape.color = Color(0.9, 0.75, 0.2, 0.35)
	tape.position = Vector2(-200.0, -50.0)
	tape.size = Vector2(w + 400.0, 6.0)
	tape.z_index = -7
	host.add_child(tape)
	var dust := ColorRect.new()
	dust.color = Color(0.4, 0.38, 0.34, 0.06)
	dust.position = Vector2(-200.0, host.GROUND_Y - 120.0)
	dust.size = Vector2(w + 400.0, 140.0)
	dust.z_index = -6
	host.add_child(dust)
	_add_lore_label(Vector2(360.0, -30.0), "철거 구역 · 접근 주의", Color(0.9, 0.75, 0.3, 0.5), 15)

# 파쇄 마당(철거 체인 방2, 2026-08-20) · 시그니처: 대각 크레인 붐 + 매달린 철구 + 반쯤 헐린
# 건물 단면(수평 슬래브 층). 중앙 캐노피(처마)가 낙하 없는 휴지 구간(1240~1480)의 "이유"를
# 그려 준다. 수직 스트라이프 어휘 금지(known_issues) · 크레인은 단일 대각 랜드마크, 건물 단면은
# 수평 슬래브 층으로.
func _ambience_demo_yard() -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 457 + GameState.current_segment * 11 + 29
	# 잔해 더미 · 방1보다 크고 성기게(마당의 스케일).
	var x: float = 240.0
	while x < w:
		var rw: float = rng.randf_range(120.0, 240.0)
		var rh: float = rng.randf_range(60.0, 140.0)
		var pile := Polygon2D.new()
		pile.color = Color(0.17, 0.16, 0.14)
		pile.polygon = PackedVector2Array([
			Vector2(x, host.GROUND_Y), Vector2(x + rw * 0.25, host.GROUND_Y - rh),
			Vector2(x + rw * 0.6, host.GROUND_Y - rh * 0.55), Vector2(x + rw, host.GROUND_Y)])
		pile.z_index = -11
		host.add_child(pile)
		x += rw + rng.randf_range(220.0, 420.0)
	# 반쯤 헐린 건물 단면(우측 배경) · 수평 슬래브 3층 + 층 사이 어둠 + 늘어진 철근 곡선.
	var bx: float = w - 900.0
	for i in 3:
		var sy: float = host.GROUND_Y - 120.0 - float(i) * 110.0
		var slab := ColorRect.new()
		slab.color = Color(0.20, 0.19, 0.17)
		slab.position = Vector2(bx, sy)
		slab.size = Vector2(720.0, 16.0)
		slab.z_index = -10
		host.add_child(slab)
		var dark := ColorRect.new()
		dark.color = Color(0.10, 0.10, 0.09, 0.85)
		dark.position = Vector2(bx + 30.0, sy - 92.0)
		dark.size = Vector2(660.0, 92.0)
		dark.z_index = -11
		host.add_child(dark)
		var rebar := Line2D.new()
		rebar.default_color = Color(0.30, 0.24, 0.18, 0.7)
		rebar.width = 2.0
		var rx: float = bx + 90.0 + float(i) * 210.0
		rebar.points = PackedVector2Array([
			Vector2(rx, sy + 14.0), Vector2(rx + 12.0, sy + 46.0), Vector2(rx + 4.0, sy + 78.0)])
		rebar.z_index = -9
		host.add_child(rebar)
	# 크레인 · 좌측 대각 붐 + 수평 지브 + 케이블에 매달린 철구(단일 랜드마크).
	var boom := Line2D.new()
	boom.default_color = Color(0.34, 0.30, 0.20)
	boom.width = 10.0
	boom.points = PackedVector2Array([Vector2(180.0, host.GROUND_Y - 20.0), Vector2(620.0, -170.0)])
	boom.z_index = -10
	host.add_child(boom)
	var jib := Line2D.new()
	jib.default_color = Color(0.34, 0.30, 0.20)
	jib.width = 7.0
	jib.points = PackedVector2Array([Vector2(620.0, -170.0), Vector2(1240.0, -140.0)])
	jib.z_index = -10
	host.add_child(jib)
	var cable := Line2D.new()
	cable.default_color = Color(0.22, 0.21, 0.19)
	cable.width = 2.0
	cable.points = PackedVector2Array([Vector2(1120.0, -142.0), Vector2(1120.0, 96.0)])
	cable.z_index = -10
	host.add_child(cable)
	var ball := Polygon2D.new()
	ball.color = Color(0.24, 0.23, 0.21)
	var ball_pts := PackedVector2Array()
	for i in 12:
		var ang: float = TAU * float(i) / 12.0
		ball_pts.append(Vector2(1120.0 + cos(ang) * 34.0, 130.0 + sin(ang) * 34.0))
	ball.polygon = ball_pts
	ball.z_index = -10
	host.add_child(ball)
	# 캐노피(처마) · 휴지 구간(1240~1480) 위 골함석 지붕 + 지지 스트럿. "여긴 안 떨어진다"의 그림.
	var canopy := Polygon2D.new()
	canopy.color = Color(0.26, 0.25, 0.22)
	canopy.polygon = PackedVector2Array([
		Vector2(1220.0, 386.0), Vector2(1500.0, 372.0), Vector2(1504.0, 388.0), Vector2(1224.0, 402.0)])
	canopy.z_index = -8
	host.add_child(canopy)
	for sx in [1260.0, 1460.0]:
		var strut := Line2D.new()
		strut.default_color = Color(0.22, 0.21, 0.19)
		strut.width = 4.0
		strut.points = PackedVector2Array([Vector2(float(sx), 396.0), Vector2(float(sx) + 14.0, host.GROUND_Y)])
		strut.z_index = -9
		host.add_child(strut)
	# 경고 테이프 + 먼지 밴드(방1과 같은 톤 · 같은 구역의 연속성).
	var tape := ColorRect.new()
	tape.color = Color(0.9, 0.75, 0.2, 0.35)
	tape.position = Vector2(-200.0, -50.0)
	tape.size = Vector2(w + 400.0, 6.0)
	tape.z_index = -7
	host.add_child(tape)
	var dust2 := ColorRect.new()
	dust2.color = Color(0.42, 0.39, 0.34, 0.08)
	dust2.position = Vector2(-200.0, host.GROUND_Y - 140.0)
	dust2.size = Vector2(w + 400.0, 160.0)
	dust2.z_index = -6
	host.add_child(dust2)
	_add_lore_label(Vector2(340.0, -30.0), "파쇄 마당 · 중장비 작동 중", Color(0.9, 0.75, 0.3, 0.5), 15)

func _ambience_rooftops() -> void:
	# 별 점 + 멀리 도시 실루엣은 _build_background의 기둥이 이미 함
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 53 + 19
	for i in 60:
		var s := ColorRect.new()
		s.color = Color(0.85, 0.92, 1.0, rng.randf_range(0.3, 0.8))
		s.size = Vector2(2, 2)
		s.position = Vector2(rng.randf_range(-100.0, host.STAGE_LENGTH + 100.0), rng.randf_range(-220.0, 100.0))
		s.z_index = -18
		host.add_child(s)

func _ambience_back_alley() -> void:
	# 노란 가로등 · 띄엄띄엄
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 71 + 3
	var x: float = 250.0
	while x < host.STAGE_LENGTH:
		var lamp := ColorRect.new()
		lamp.color = Color(0.95, 0.78, 0.35, 0.22)
		lamp.position = Vector2(x - 40.0, -100.0)
		lamp.size = Vector2(80.0, 700.0)
		lamp.z_index = -7
		host.add_child(lamp)
		x += rng.randf_range(540.0, 820.0)
	# 그래피티 · 외곽 시작 지점 벽에 코드명 한 줄. 계속 등장하는 PROJECT VEIL의 첫 등장.
	_add_lore_label(Vector2(1700.0, host.GROUND_Y - 320.0), "PROJECT VEIL\n시험 단계", Color(0.95, 0.78, 0.35, 0.50), 14)

func _ambience_watchtower() -> void:
	# 감시탑 · 붉은 스캔라인 (노출 = 위험 신호)
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 113 + 17
	for i in 5:
		var beam := ColorRect.new()
		beam.color = Color(0.85, 0.30, 0.30, 0.05)
		beam.size = Vector2(host.STAGE_LENGTH + 400.0, 8.0)
		beam.position = Vector2(-200, rng.randf_range(-180.0, host.GROUND_Y - 100.0))
		beam.z_index = -7
		host.add_child(beam)
		# 천천히 위아래로 흐르는 스캔라인 효과
		var tw := beam.create_tween()
		tw.set_loops()
		tw.tween_property(beam, "position:y", beam.position.y + 30.0, rng.randf_range(2.5, 4.5))
		tw.tween_property(beam, "position:y", beam.position.y, rng.randf_range(2.5, 4.5))

func _ambience_ward() -> void:
	# 격리 병동 · 좁은 복도 + 양쪽 어두운 비네트 + 깜빡이는 비상등
	var vignette := CanvasLayer.new()
	vignette.layer = 1
	host.add_child(vignette)
	for side in [0, 1]:  # 0=좌, 1=우 · 화면 가장자리 앵커(화면비 무관)
		var v := ColorRect.new()
		v.color = Color(0, 0, 0, 0.55)
		if side == 0:
			v.set_anchors_preset(Control.PRESET_LEFT_WIDE)
			v.offset_right = 220.0
		else:
			v.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
			v.offset_left = -220.0
		vignette.add_child(v)
	# 비상등 · 붉은 점멸
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 149 + 23
	var x: float = 350.0
	while x < host.STAGE_LENGTH:
		var lamp := ColorRect.new()
		lamp.color = Color(0.85, 0.20, 0.20, 0.30)
		lamp.position = Vector2(x - 30.0, -100.0)
		lamp.size = Vector2(60.0, 700.0)
		lamp.z_index = -7
		host.add_child(lamp)
		var tw := lamp.create_tween()
		tw.set_loops()
		tw.tween_property(lamp, "modulate:a", 0.4, rng.randf_range(0.8, 1.6))
		tw.tween_property(lamp, "modulate:a", 1.0, rng.randf_range(0.8, 1.6))
		x += rng.randf_range(640.0, 920.0)
	# 격리 표지 라벨은 사용자 피드백으로 제거 · 비네트+붉은 비상등 ambience로 분위기 표현.
	# VEIL-1 봉인 lore는 이스터에그 ARCTURUS 문서가 같은 맵에 있어 기능적으로 중복.
