class_name BackdropKit
extends RefCounted
# 배경 파일들이 함께 쓰는 바탕 클래스. 그리기 도구(세로 그라디언트, 빛 원뿔, 실루엣 기둥, 채운 사각형, 벽 글씨, 먼지)와
# 색 정보(실내 환경 팔레트, 라우트 색)를 담는다. StageBackdrop 과 계열 파일이 상속해서 접두사 없이 부른다.
#
# 계열 파일 9개의 모양은 모두 같다. 새 맵의 배경은 그 계열 파일 하나만 고치면 된다.
#   MAPS         "방의 ambience 키 또는 라우트 id" -> [함수 이름, 인자...]. 새 맵은 여기에 한 줄을 더한다.
#   build(key)   이 계열이 아는 키면 그리고 true 를 돌려준다.
#   tick(delta)  매 프레임 움직이는 배경만 재정의한다(지금은 탈출로뿐).
#
# 만든 노드는 host(Stage)의 자식으로 붙인다. 같은 z_index 끼리는 붙인 순서가 곧 그리는 순서다.
# 충돌이 있는 노드는 여기서 만들지 않는다. 바닥, 발판, 벽은 지형 쪽 일이다.

var host: Stage

func _init(stage: Stage) -> void:
	host = stage

func build(_key: String) -> bool:
	return false

func tick(_delta: float) -> void:
	pass

# 표에서 키를 찾아 적힌 함수를 부른다. 표에 없는 키면 아무것도 그리지 않고 false.
func _draw_from(maps: Dictionary, key: String) -> bool:
	if not maps.has(key):
		return false
	var row: Array = maps[key]
	var fn: String = str(row[0])
	assert(has_method(fn), "배경 표에 적힌 함수가 없다: " + fn)
	callv(fn, row.slice(1))
	return true

# 세로 그라디언트 사각형(Polygon2D 정점 색 보간) · 배경·바닥·발판 심도용 공용 헬퍼.
# 플랫 단색 + 하드 밴드가 "투박하다"의 구조적 원인이라 전 맵 공유 레이어에 도입(2026-08-17).
func _add_vgrad(pos: Vector2, size: Vector2, c_top: Color, c_bot: Color, z: int) -> void:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([pos, pos + Vector2(size.x, 0.0), pos + size, pos + Vector2(0.0, size.y)])
	p.vertex_colors = PackedColorArray([c_top, c_top, c_bot, c_bot])
	p.z_index = z
	host.add_child(p)

# 램프 아래 빛 원뿔(사다리꼴 그라디언트) · 실내 조명이 공간을 실제로 비추는 느낌.
func _add_light_cone(x: float, top_y: float, top_w: float, bot_w: float, h: float, col: Color, z: int = -11) -> void:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([
		Vector2(x - top_w * 0.5, top_y), Vector2(x + top_w * 0.5, top_y),
		Vector2(x + bot_w * 0.5, top_y + h), Vector2(x - bot_w * 0.5, top_y + h)])
	p.vertex_colors = PackedColorArray([col, col, Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.0)])
	p.z_index = z
	host.add_child(p)

# 부유 먼지 모트 · 느린 드리프트(연속 이동 · 점멸 없음). 공기감/공간감의 값싼 층.
class _DustMotes extends Node2D:
	var area: Rect2 = Rect2(0, 0, 2000, 600)
	var count: int = 18
	var _pts: Array = []
	var _t: float = 0.0
	func _ready() -> void:
		z_index = -9
		var rng := RandomNumberGenerator.new()
		rng.seed = GameState.current_stage * 733 + GameState.current_segment * 31 + 3
		for i in count:
			_pts.append({
				"x": rng.randf_range(area.position.x, area.end.x),
				"y": rng.randf_range(area.position.y, area.end.y),
				"ph": rng.randf_range(0.0, TAU),
				"sp": rng.randf_range(5.0, 13.0),
				"sz": rng.randf_range(1.2, 2.4),
				"a": rng.randf_range(0.07, 0.16),
			})
	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
	func _draw() -> void:
		for e in _pts:
			var d: Dictionary = e
			var yy: float = wrapf(float(d["y"]) - _t * float(d["sp"]), area.position.y, area.end.y)
			var xx: float = float(d["x"]) + sin(_t * 0.22 + float(d["ph"])) * 26.0
			draw_circle(Vector2(xx, yy), float(d["sz"]), Color(0.80, 0.86, 0.95, float(d["a"])))

# 후경 실루엣 · Polygon2D + 미세한 외곽 highlight 라인.
func _add_silhouette_pillar(pos: Vector2, size: Vector2, color: Color, z: int) -> void:
	var p := Polygon2D.new()
	p.color = color
	p.polygon = PackedVector2Array([
		pos,
		Vector2(pos.x + size.x, pos.y),
		Vector2(pos.x + size.x, pos.y + size.y),
		Vector2(pos.x, pos.y + size.y),
	])
	p.z_index = z
	host.add_child(p)
	# 윗면 가는 highlight (도시 윤곽 강조)
	var line := ColorRect.new()
	line.color = Color(0.18, 0.22, 0.30, 0.55)
	line.position = pos
	line.size = Vector2(size.x, 1.0)
	line.z_index = z + 1
	host.add_child(line)

# ─── 실내 배경 (야경 도시 대체) ──────────────────────────────────
# 새 실내 맵은 도시 스카이라인이 아니라 실내 구조(천장 슬래브 + 지지 기둥 + 형광등)를 그린다.
# env별 팔레트로 톤을 구분해 "새 맵이 다 똑같은 야경" 문제를 해소. 시그니처 소품(주차 구획선·배관·물)은
# 각 _ambience_* 가 이 배경 위에 얹는다. 빈 env(원래 데모 맵)는 기존 스카이라인 유지.
func _indoor_env() -> String:
	# 방 체인 세그먼트 · layout "indoor_env" 키가 라우트 매핑보다 우선(방마다 실내/실외가 다르다).
	# _map_data가 아직 빈 시점(배경이 platforms보다 먼저)이라 get_layout을 직접 조회.
	var seg_env: String = str(MapData.get_layout(GameState.current_route_id).get("indoor_env", ""))
	if seg_env != "":
		return seg_env
	var m: Dictionary = {
		"route_parking_lot": "garage", "route_car_cover": "garage",
		"route_pump_station": "water", "route_condenser": "water",
		"route_substation": "electrical", "route_relay_station": "electrical",
		"route_warehouse": "warehouse", "route_freight_lift": "warehouse",
		"route_testing_grounds": "interior", "route_demolition_zone": "interior",
		"route_checkpoint": "interior", "route_gauntlet": "interior",
		"route_control_corridor": "interior", "route_server_hall": "interior",
			"route_collapse": "interior",
		# 폐쇄 지하철 = 지하 터널 · 야경 스카이라인 위에 형광등이 뜨는 이질감(2026-08-15 지적) 해소.
		"route_subway": "interior",
	}
	return str(m.get(GameState.current_route_id, ""))

func _env_palette(env: String) -> Dictionary:
	match env:
		"garage":     return {"pillar": Color(0.17, 0.17, 0.19), "accent": Color(0.80, 0.85, 0.95)}
		"water":      return {"pillar": Color(0.13, 0.18, 0.21), "accent": Color(0.45, 0.70, 0.90)}
		"electrical": return {"pillar": Color(0.19, 0.17, 0.13), "accent": Color(0.95, 0.75, 0.35)}
		"warehouse":  return {"pillar": Color(0.18, 0.16, 0.13), "accent": Color(0.90, 0.70, 0.45)}
	return {"pillar": Color(0.15, 0.16, 0.18), "accent": Color(0.70, 0.78, 0.88)}  # interior

## 환경 라벨/그래피티 · 맵에 떡밥 텍스트 한 줄 깔아 코드명을 다른 맵과 묶음.
## PROJECT VEIL / ARCTURUS / PALIMPSEST / SILO-7 등이 여러 맵에 반복 등장 → 호기심.
func _add_lore_label(pos: Vector2, text: String, color: Color = Color(0.55, 0.62, 0.72, 0.55), font_size: int = 13, rotation: float = 0.0) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 3)
	l.position = pos
	l.size = Vector2(360, 60)
	l.rotation = rotation
	l.z_index = -3
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(l)

func _stage_color() -> Color:
	# 1순위: RouteData에 정의된 stage_color
	for r in RouteData.ALL_ROUTES:
		var route: Dictionary = r
		if route.get("id", "") == GameState.current_route_id:
			return route.get("stage_color", Color(0.06, 0.07, 0.09))
	# 폴백: tags 기반 (튜토리얼 등 route_id 없을 때)
	var tags: Array = GameState.current_route_tags
	if "어두운_환경" in tags:
		return Color(0.03, 0.04, 0.06)
	if "밝은_환경" in tags:
		return Color(0.13, 0.14, 0.18)
	if "노출" in tags:
		return Color(0.08, 0.11, 0.18)
	return Color(0.06, 0.07, 0.09)

# 단순 사각형 폴리곤 · 외곽선 없는 채움. _build_platform/_build_background에서 사용.
func _add_filled_rect(pos: Vector2, size: Vector2, color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.color = color
	p.polygon = PackedVector2Array([
		pos,
		Vector2(pos.x + size.x, pos.y),
		Vector2(pos.x + size.x, pos.y + size.y),
		Vector2(pos.x, pos.y + size.y),
	])
	host.add_child(p)
	return p
