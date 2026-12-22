class_name GarageBackdrop
extends BackdropKit
# 차고와 검문 계열 배경: 주차장, 차량 엄폐 구역과 그 야외 구획, 검문소.

const MAPS: Dictionary = {
	# 방의 ambience 키
	"carcover_row": ["_ambience_garage_props"],
	"carcover_yard": ["_ambience_carcover_yard"],
	# 라우트 id
	"route_parking_lot": ["_ambience_garage_props"],
	"route_car_cover": ["_ambience_garage_props"],
	"route_checkpoint": ["_ambience_checkpoint"],
}

func build(key: String) -> bool:
	return _draw_from(MAPS, key)

# ─── 실내 맵 시그니처 소품 ────────────────────────────────────
# 지하 주차장 / 차량 엄폐 통로 · 주차 구획선 + 배경 주차 차량 실루엣(차 존재 신호) + 층 표지.
func _ambience_garage_props() -> void:
	var w: float = host.STAGE_LENGTH
	var x: float = 260.0
	while x < w:
		var ln := ColorRect.new()
		ln.color = Color(0.90, 0.78, 0.30, 0.32)
		ln.position = Vector2(x, host.GROUND_Y - 72.0)
		ln.size = Vector2(4.0, 68.0)
		ln.z_index = -6
		host.add_child(ln)
		x += 150.0
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 211 + 5
	var cx: float = 220.0
	while cx < w:
		_add_parked_car(Vector2(cx, host.GROUND_Y - 8.0), rng)
		cx += rng.randf_range(230.0, 350.0)
	_add_lore_label(Vector2(360.0, -58.0), "B2 · 주차 구역", Color(0.80, 0.85, 0.95, 0.42), 15)

func _add_parked_car(pos: Vector2, rng: RandomNumberGenerator) -> void:
	var cw: float = rng.randf_range(94.0, 128.0)
	var ch: float = rng.randf_range(40.0, 50.0)
	var t: float = rng.randf_range(0.10, 0.17)
	var body := ColorRect.new()
	body.color = Color(t, t, t + 0.02, 0.92)
	body.position = pos + Vector2(-cw * 0.5, -ch)
	body.size = Vector2(cw, ch)
	body.z_index = -11
	host.add_child(body)
	var cab := ColorRect.new()
	cab.color = Color(t * 0.65, t * 0.65, t * 0.8, 0.92)
	cab.position = pos + Vector2(-cw * 0.26, -ch - ch * 0.48)
	cab.size = Vector2(cw * 0.52, ch * 0.5)
	cab.z_index = -11
	host.add_child(cab)

# 차량 엄폐 방2 · 야적 마당 · 야외: 뒷줄 차량 실루엣 + 펜스 와이어 + 조명 마스트.
func _ambience_carcover_yard() -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 727 + 9
	# 뒷줄 야적 차량 · 멀리, 어둡게(전경 엄폐 차량과 톤 분리 · 발판 오독 방지).
	var cx: float = 300.0
	while cx < w:
		var cw: float = rng.randf_range(90.0, 130.0)
		var body := ColorRect.new()
		body.color = Color(0.10, 0.10, 0.12, 0.8)
		body.position = Vector2(cx, host.GROUND_Y - 96.0)
		body.size = Vector2(cw, 40.0)
		body.z_index = -12
		host.add_child(body)
		cx += cw + rng.randf_range(60.0, 160.0)
	# 펜스 · 수평 와이어 3줄(지주는 성기게 · 수직 스트라이프 습관 금지 준수).
	for wy in [host.GROUND_Y - 190.0, host.GROUND_Y - 168.0, host.GROUND_Y - 146.0]:
		var wire := ColorRect.new()
		wire.color = Color(0.30, 0.32, 0.36, 0.4)
		wire.position = Vector2(-200.0, float(wy))
		wire.size = Vector2(w + 400.0, 2.0)
		wire.z_index = -13
		host.add_child(wire)
	var px: float = 500.0
	while px < w:
		var post := ColorRect.new()
		post.color = Color(0.22, 0.24, 0.28, 0.6)
		post.position = Vector2(px, host.GROUND_Y - 196.0)
		post.size = Vector2(6.0, 196.0)
		post.z_index = -13
		host.add_child(post)
		px += 860.0
	# 조명 마스트 · 성긴 광원 + 빛 원뿔.
	var mx: float = 800.0
	while mx < w:
		_add_light_cone(mx, 40.0, 60.0, 260.0, host.GROUND_Y - 40.0, Color(0.95, 0.90, 0.70, 0.05), -11)
		mx += 1400.0
	_add_lore_label(Vector2(340.0, host.GROUND_Y - 230.0), "차량 야적장 · 검수 대기", Color(0.80, 0.85, 0.95, 0.45), 14)

# 보안 검문소 · 스캐너 아치(ㄷ자 프레임) + 상하 스캔 라인 + 표지.
func _ambience_checkpoint() -> void:
	var w: float = host.STAGE_LENGTH
	var frame_col := Color(0.55, 0.60, 0.68, 0.6)
	var x: float = 500.0
	while x < w:
		var top := ColorRect.new()
		top.color = frame_col
		top.position = Vector2(x - 40.0, -40.0)
		top.size = Vector2(80.0, 8.0)
		top.z_index = -9
		host.add_child(top)
		for side in [-40.0, 32.0]:
			var post := ColorRect.new()
			post.color = frame_col
			post.position = Vector2(x + side, -40.0)
			post.size = Vector2(8.0, host.GROUND_Y - 40.0)
			post.z_index = -9
			host.add_child(post)
		var scan := ColorRect.new()
		scan.color = Color(0.9, 0.3, 0.3, 0.28)
		scan.position = Vector2(x - 36.0, -36.0)
		scan.size = Vector2(72.0, 3.0)
		scan.z_index = -8
		host.add_child(scan)
		var tw2 := scan.create_tween()
		tw2.set_loops()
		tw2.tween_property(scan, "position:y", host.GROUND_Y - 60.0, 2.2)
		tw2.tween_property(scan, "position:y", -36.0, 0.0)
		x += 800.0
	_add_lore_label(Vector2(360.0, -30.0), "보안 검문 · 신원 확인", Color(0.7, 0.75, 0.85, 0.5), 15)
