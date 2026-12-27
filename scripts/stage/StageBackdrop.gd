class_name StageBackdrop
extends StageModule
# 방 그림(scripts/gfx/RoomArt.gd) 위에 얹히는 것: 떠다니는 먼지, 라이벌 구역의 색조, 탈출로에서 잦아드는 음악.
# Stage._build_world 가 맨 먼저 _build_background 를, 장식이 끝난 뒤 _build_route_ambience 를 부른다. tick 은 매 프레임 돈다.

# 탈출로의 마지막 방은 이 자리에서 터널이 끝나고 도시가 열린다. 여기서부터 골까지 음악이 서서히 잦아든다(사용자 지시).
const TUNNEL_END_X: float = 1600.0
const FADE_FLOOR_DB: float = -60.0

var fade_from: float = TUNNEL_END_X
var fade_to: float = 0.0
var _fading: bool = false

func _build_background() -> void:
	if not host._room_art:
		# 그림을 맡은 방이 없는 시험 장면에서만 단색으로 자리를 보여 준다.
		var bg := ColorRect.new()
		bg.color = Color(0.06, 0.07, 0.09)
		bg.position = Vector2(-200.0, -300.0)
		bg.size = host._world_size + Vector2(400.0, 600.0)
		bg.z_index = -20
		host.add_child(bg)
	var motes := _DustMotes.new()
	motes.area = Rect2(-100.0, -150.0, host.STAGE_LENGTH + 200.0, host.GROUND_Y + 130.0)
	motes.count = clampi(int(host.STAGE_LENGTH / 160.0), 12, 30)
	host.add_child(motes)

func _build_route_ambience() -> void:
	var rid: String = GameState.current_route_id
	_fading = rid.begins_with("route_escape") and GameState.current_segment == MapData.segment_count(rid) - 1
	fade_to = host.STAGE_LENGTH
	if host._map_data.has("open_end"):          # 처음부터 바깥인 방(CutAway). 오른쪽에서 왼쪽으로 걸으므로 길의 가운데에서 잦아들기 시작한다
		fade_to = (host._map_data["goal_pos"] as Vector2).x
		fade_from = lerpf((host._map_data["player_start"] as Vector2).x, fade_to, 0.45)
	host.rival_marks._apply_act_rival_tint()

func tick(_delta: float) -> void:
	if not _fading or host.player == null or not is_instance_valid(host.player):
		return
	var k: float = (host.player.global_position.x - fade_from) / (fade_to - fade_from)
	BgmPlayer.set_extra_attenuation_db(lerpf(0.0, FADE_FLOOR_DB, clampf(k, 0.0, 1.0)))

# 부유 먼지. 느린 드리프트(연속 이동, 점멸 없음). 공기감과 공간감을 주는 값싼 층.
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
