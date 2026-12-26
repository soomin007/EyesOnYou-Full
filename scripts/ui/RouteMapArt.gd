class_name RouteMapArt
extends UiBackdrop

# 경로 지도의 바탕. 시설을 옆에서 자른 단면이고, 막마다 한 구역씩 보여 준다.
# 0 외곽(땅 위와 땅속), 1 시설 안(층과 승강로), 2 저장고(빛기둥과 핵심부), 3 지하 깊은 곳(암반 속 갱도).
# 방 그림은 MapRooms 가 그리고, 여기서는 방마다 불을 켜고 끈다. 갈 수 없는 방은 윤곽만 남기고 흙과 벽도 가라앉혀, 고를 곳만 떠오른다.

const ZONE: Vector2 = Vector2(864.0, 524.0)
const TOP: float = 104.0                 # 구역의 위쪽으로 하늘과 흙을 더 그려 두는 높이
const LIGHT: Dictionary = {
	"off": Color(0.28, 0.32, 0.37), "past": Color(0.46, 0.51, 0.57), "open": Color(1.14, 1.14, 1.14), "on": Color(1.62, 1.62, 1.62),
}
const IDLE: Dictionary = {1: [Rect2(656.0, 430.0, 32.0, 82.0), Rect2(796.0, 276.0, 46.0, 100.0), Rect2(-60.0, 430.0, 80.0, 82.0)],
	2: [Rect2(-60.0, 430.0, 80.0, 82.0), Rect2(660.0, 430.0, 200.0, 82.0)], 3: [Rect2(-60.0, 430.0, 80.0, 82.0)]}   # 빈 설비실과 열차가 다니는 굴. 고를 수 없고 길도 지나가지 않는다
const ARRIVE: Dictionary = {1: MapRooms.YARD, 2: MapRooms.HALT, 3: MapRooms.SIDING}      # 구역마다 앞의 막에서 타고 온 열차가 서는 자리
const BASE: Color = Color(0.68, 0.73, 0.80)   # 흙과 벽과 관의 밝기. 불이 켜진 방보다 앞에 나서지 않는다

var zone: int = 0
var world: Node2D = Node2D.new()
var _rooms: Dictionary = {}              # id -> MeshInstance2D
var _exit_id: String = ""
var _guest: String = ""                  # 다른 구역에서 와 자리를 빌린 방
var _train: Node2D = null                # 앞의 막에서 타고 온 열차. 굴에서 들어와 선다
var _line: MeshInstance2D = null         # 그 열차의 차대를 따라 이어지는 빛의 줄
var _head: MeshInstance2D = null         # 그 열차의 앞등
var _stops_in: float = 0.0               # 열차가 설 때까지 남은 초

func _init(zone_index: int, exit_id: String, guest: String = "") -> void:
	super._init(31 + zone_index)
	zone = zone_index
	_exit_id = exit_id
	_guest = guest
	root.add_child(world)
	match zone:
		0: _outskirts()
		1: _facility()
		2: _silo()
		_: _deep()
	for id in MapRooms.PLACES:
		var rid: String = id
		if MapRooms.zone_of(rid) != zone or (rid.begins_with("route_escape") and rid != _exit_id):
			continue
		var p: MeshPainter = layer()
		var r: Rect2 = MapRooms.rect_of(rid)
		if _guest != "" and rid == str(MapRooms.GUEST_SEAT[zone]):
			rid = _guest
		MapRooms.new(p, rng).draw(rid, r.position, r.size.x, r.size.y, zone)
		var m: MeshInstance2D = p.commit(world, 0, rid.trim_prefix("route_"))
		m.modulate = LIGHT["off"]
		_rooms[rid] = m
	if came_by_train(zone):
		_board()
	_veils()

# 구역 그림을 화면의 한 네모(배치 좌표) 가운데에 앉힌다. 네모보다 커지지 않는다.
func fit_in(box: Rect2) -> void:
	var k: float = minf(box.size.x / ZONE.x, box.size.y / ZONE.y) / zoom()
	world.scale = Vector2(k, k)
	world.position = (box.position + (box.size - ZONE * k * zoom()) * 0.5 - root.position) / zoom()

# 구역 좌표를 화면 배치 좌표로
func at(p: Vector2) -> Vector2:
	return to_ui(world.position + p * world.scale)

func unit() -> float:
	return root.scale.x * world.scale.x

func rect_on_screen(id: String) -> Rect2:
	var r: Rect2 = MapRooms.rect_of(id if id != _guest else str(MapRooms.GUEST_SEAT[zone]))
	return Rect2(at(r.position), r.size * unit())

func light(id: String, state: String, dur: float = 0.16) -> void:
	var m: MeshInstance2D = _rooms.get(id) as MeshInstance2D
	if m == null:
		return
	if dur <= 0.0:
		m.modulate = LIGHT[state]
		return
	var tw: Tween = m.create_tween()
	tw.tween_property(m, "modulate", LIGHT[state], dur)

# ── 열차 ──────────────────────────────────────────────────
# 막 1은 지하철역에서, 막 2는 지하 승강장에서 열차를 타고 끝난다. 다음 막의 첫 지도에서는 그 열차가 왼쪽의 굴에서 들어와 서고, 그다음에 현재 위치와 갈 길이 뜬다.
# 들어올 때는 앞등만 켜져 있다. 역에서 열차를 VEIL 에게 맡겼으면 선 다음에 방에서와 같은 하늘빛 줄이 켜지고, 끊었으면 앞등까지 꺼진다. 고른 것이 지도에서도 그대로 남는다.
const TRAIN: Vector2 = Vector2(-200.0, 72.0)      # 하역장의 왼쪽 벽에서 잰 꼬리와 코끝
const FROM: float = -176.0                          # 들어오기 전에 물러나 있는 거리. 코끝이 화면 밖이다
const RUN_T: float = 1.15
const HEAD: Color = Color(1.0, 0.86, 0.62)
const VEILS: Color = Color(0.42, 0.86, 1.0)
const DARK: Color = Color(0.0, 0.0, 0.0)

# 이 구역에 열차를 타고 들어왔는가. 스토리 모드에는 지하 승강장이 없다. 막 3에서 막 4로 가는 열차는 지도에서만 달린다. 새로 빼앗은 장치가 없어 고를 것이 없다.
static func came_by_train(at_zone: int) -> bool:
	match at_zone:
		1: return "route_subway" in GameState.route_history
		2, 3: return not GameState.story_mode and GameState.current_stage >= GameState.act_start_stage(at_zone)
	return false

func _board() -> void:
	_train = Node2D.new()
	_train.position = MapRooms.rect_of(ARRIVE[zone]).position
	world.add_child(_train)
	var got: Array[MeshInstance2D] = []
	for k in 3:
		var p: MeshPainter = layer()
		var r := MapRooms.new(p, rng)
		r.tone(0)
		if k == 0:
			r.freight(TRAIN.x, TRAIN.y)
		else:
			r.freight_light(TRAIN.x, TRAIN.y, k == 1)
		got.append(p.commit(_train, 0, ["Cars", "Line", "Head"][k]))
	got[0].modulate = Color(0.86, 0.90, 0.95)
	_line = got[1]
	_head = got[2]
	_line.modulate = _line_tint()
	_head.modulate = _head_tint()

# 서 있는 열차의 빛. 맡겼으면 하늘빛 줄과 앞등, 끊었으면 둘 다 꺼짐, 고른 적이 없으면 앞등만 켜져 있다.
func _line_tint() -> Color:
	return VEILS if int(GameState.held.get("train", 0)) == 1 else DARK

func _head_tint() -> Color:
	return DARK if int(GameState.held.get("train", 0)) == 2 else HEAD

# 열차가 들어와 선다. 멎을 때까지의 초를 돌려준다.
func pull_in() -> float:
	if _train == null:
		return 0.0
	var home: float = _train.position.x
	_train.position.x = home + FROM
	_line.modulate = DARK
	_head.modulate = HEAD
	_stops_in = RUN_T
	var tw: Tween = _train.create_tween()
	tw.tween_property(_train, "position:x", home, RUN_T).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_stops_in", 0.0, RUN_T)
	tw.tween_callback(SfxPlayer.play.bind("train_stop", -6.0))
	tw.tween_property(_line, "modulate", _line_tint(), 0.30)
	tw.parallel().tween_property(_head, "modulate", _head_tint(), 0.30)
	return RUN_T

func has_train() -> bool:
	return _train != null

func stops_in() -> float:
	return _stops_in

# 열차가 다니는 굴. 막 1의 역에서 오른쪽으로 나가 막 2의 하역장에 왼쪽에서 들어오고, 막 2의 승강장에서 다시 오른쪽으로 나가 막 3으로 간다.
# 막 3에서는 핵심부 옆을 지나 막 4의 갱도 끝까지 간다.
func _tunnel(p: MeshPainter, x0: float, x1: float, col: Color) -> void:
	p.rect(x0, 430.0, x1 - x0, 4.0, col.lightened(0.05))
	p.rect_v(x0, 434.0, x1 - x0, 65.0, Color(0.010, 0.013, 0.018), Color(0.024, 0.029, 0.035))
	p.rect_v(x0, 499.0, x1 - x0, 6.0, col.darkened(0.55), col.darkened(0.70))
	var x: float = x0 + 4.0
	while x < x1 - 6.0:
		p.rect(x, 500.0, 6.0, 3.0, col.darkened(0.20))
		x += 15.0
	p.rect(x0, 498.0, x1 - x0, 1.6, col.lightened(0.45))
	p.rect(x0, 505.0, x1 - x0, 3.0, col.darkened(0.10))

# ── 바탕 ──────────────────────────────────────────────────

const X0: float = -60.0
const X1: float = 1340.0

# 흙이나 암반. 돌과 금이 드문드문 박힌다.
func _soil(p: MeshPainter, y: float, top: Color, low: Color, stones: int) -> void:
	p.rect_v(X0, y, X1 - X0, 640.0 - y, top, low)
	for k in stones:
		var c: Vector2 = Vector2(rng.randf_range(X0, X1), rng.randf_range(y + 14.0, 620.0))
		var r: float = rng.randf_range(3.0, 13.0)
		var pts: PackedVector2Array = PackedVector2Array()
		var n: int = rng.randi_range(5, 7)
		for j in n:
			pts.append(c + Vector2.from_angle(TAU * float(j) / float(n)) * r * rng.randf_range(0.6, 1.2) * Vector2(1.6, 0.8))
		var k2: float = clampf((c.y - y) / (620.0 - y), 0.0, 1.0)
		p.poly(pts, top.lerp(low, k2).lightened(rng.randf_range(0.02, 0.07)), 0.8)

# 방과 방을 잇는 통로. 속은 어둡고 바닥에만 옅은 빛이 걸린다.
func _passage(p: MeshPainter, x: float, y: float, pw: float, ph: float, col: Color) -> void:
	p.rect(x - 3.0, y - 3.0, pw + 6.0, ph + 6.0, col.lightened(0.05))
	p.rect(x, y, pw, ph, Color(0.018, 0.022, 0.028))
	if ph > pw:
		BackdropProps.ladder(p, x + pw * 0.5 - 4.0, y, ph, 8.0, col.lightened(0.10))
	else:
		p.rect(x, y + ph - 2.0, pw, 2.0, col.lightened(0.16))

func _outskirts() -> void:
	var p: MeshPainter = layer()
	p.sky(X0, -TOP - 20.0, X1 - X0, 260.0 + TOP, [[0.0, Color(0.032, 0.045, 0.070)], [0.55, Color(0.060, 0.084, 0.116)], [1.0, Color(0.128, 0.166, 0.206)]])
	SkyKit.stars(p, Rect2(0.0, -TOP, 900.0, 180.0), 26, Color(0.62, 0.70, 0.80, 0.42), rng)
	SkyKit.city(p, X0, X1, 240.0, 34.0, 112.0, Color(0.066, 0.088, 0.114), Color(1.0, 0.78, 0.48, 0.55), rng, 0.12, 0.7)
	SkyKit.silo(p, Vector2(826.0, 240.0), 0.52, Color(0.100, 0.130, 0.162), Color(1.0, 0.78, 0.48), rng)
	p.begin_light()
	p.glow(Vector2(826.0, 236.0), 150.0, 40.0, Color(1.0, 0.70, 0.40, 0.34))
	p.end_light()
	# 옥상과 골목이 붙은 건물, 순찰로 뒤에 선 헐린 건물, 시설 담장
	p.rect_v(26.0, 104.0, 244.0, 136.0, Color(0.070, 0.092, 0.118), Color(0.044, 0.060, 0.080))
	for e in [[44.0, 112.0], [98.0, 112.0], [206.0, 112.0]]:
		p.rect(float(e[0]), float(e[1]), 24.0, 15.0, Color(0.028, 0.038, 0.052))
	p.rect_v(304.0, 104.0, 230.0, 136.0, Color(0.062, 0.082, 0.106), Color(0.040, 0.054, 0.072))
	p.rect_v(772.0, 150.0, 600.0, 90.0, Color(0.098, 0.122, 0.148), Color(0.056, 0.072, 0.090))
	p.rect_v(768.0, 145.0, 604.0, 6.0, Color(0.160, 0.196, 0.232), Color(0.090, 0.112, 0.136))
	_soil(p, 238.0, Color(0.066, 0.076, 0.086), Color(0.030, 0.036, 0.045), 90)
	p.rect_v(X0, 238.0, X1 - X0, 9.0, Color(0.150, 0.180, 0.210), Color(0.080, 0.098, 0.118))
	p.rect(X0, 238.0, X1 - X0, 1.6, Color(0.27, 0.32, 0.37))
	_passage(p, 286.0, 247.0, 16.0, 150.0, Color(0.085, 0.100, 0.118))
	_passage(p, 286.0, 380.0, 16.0, 72.0, Color(0.085, 0.100, 0.118))
	_passage(p, 560.0, 247.0, 16.0, 210.0, Color(0.085, 0.100, 0.118))
	BackdropProps.tube_h(p, 552.0, 336.0, 800.0, 9.0, Color(0.120, 0.146, 0.172))
	BackdropProps.tube_h(p, X0, 470.0, 86.0, 17.0, Color(0.100, 0.122, 0.146))      # 옛 배수로에서 바깥으로 나가는 관
	_tunnel(p, 734.0, X1, Color(0.100, 0.122, 0.146))
	BackdropProps.tube_v(p, 672.0, 250.0, 150.0, 7.0, Color(0.110, 0.134, 0.158))
	p.commit(world, 0, "Base").modulate = BASE

func _facility() -> void:
	var c: Color = Color(0.122, 0.148, 0.140)
	var p: MeshPainter = layer()
	p.sky(X0, -TOP - 20.0, X1 - X0, TOP + 40.0, [[0.0, Color(0.026, 0.034, 0.044)], [1.0, Color(0.056, 0.072, 0.082)]])
	for e in [[96.0, 40.0, 24.0], [420.0, 74.0, 32.0], [650.0, 30.0, 46.0], [742.0, 58.0, 22.0]]:
		p.rect_v(float(e[0]), -14.0 - float(e[2]), float(e[1]), float(e[2]), c.darkened(0.16), c.darkened(0.40))
	p.rect_v(X0, -14.0, X1 - X0, 660.0, Color(0.062, 0.076, 0.071), Color(0.030, 0.037, 0.035))
	p.rect_v(X0, -16.0, X1 - X0, 9.0, c.lightened(0.14), c.darkened(0.2))
	for y in [109.0, 243.0, 381.0, 517.0]:
		p.rect_v(X0, float(y), X1 - X0, 10.0, c.darkened(0.12), c.darkened(0.45))
	# 승강로와 빈 설비실
	p.rect_v(716.0, 262.0, 44.0, 150.0, Color(0.020, 0.026, 0.025), Color(0.012, 0.016, 0.015))      # 지하 승강장까지 내려간다
	p.rect(711.0, 262.0, 5.0, 150.0, c)
	p.rect(760.0, 262.0, 5.0, 150.0, c)
	p.rect(730.0, 262.0, 1.6, 76.0, c.lightened(0.06))
	p.rect(745.0, 262.0, 1.6, 76.0, c.lightened(0.06))
	p.rect_v(719.0, 338.0, 38.0, 38.0, c.lightened(0.10), c.darkened(0.28))
	for e in (IDLE[1] as Array).slice(0, 2):
		var idle: Rect2 = e
		p.rect(idle.position.x, idle.position.y, idle.size.x, idle.size.y, Color(0.026, 0.033, 0.031))
	_tunnel(p, X0, 26.0, c)
	_tunnel(p, 838.0, X1, c)
	_passage(p, 306.0, 20.0, 18.0, 84.0, c.darkened(0.3))
	_passage(p, 262.0, 154.0, 18.0, 84.0, c.darkened(0.3))
	_passage(p, 602.0, 154.0, 18.0, 84.0, c.darkened(0.3))
	_passage(p, 416.0, 292.0, 18.0, 84.0, c.darkened(0.3))
	BackdropProps.tube_h(p, X0, 257.0, 760.0, 4.5, c.darkened(0.06))
	BackdropProps.tube_h(p, X0, 396.0, 760.0, 6.0, Color(0.150, 0.110, 0.080))
	BackdropProps.tube_v(p, 184.0, 392.0, 126.0, 5.0, c.darkened(0.06))
	BackdropProps.tube_v(p, 646.0, 392.0, 126.0, 5.0, c.darkened(0.06))
	p.rect_v(X0, 524.0, X1 - X0, 120.0, Color(0.040, 0.046, 0.046), Color(0.024, 0.028, 0.029))
	p.commit(world, 0, "Base").modulate = BASE

func _silo() -> void:
	var c: Color = Color(0.118, 0.140, 0.196)
	var ice: Color = Color(0.81, 0.85, 0.96)
	var p: MeshPainter = layer()
	p.rect_v(X0, -TOP - 20.0, X1 - X0, 780.0, Color(0.028, 0.036, 0.060), Color(0.020, 0.025, 0.042))
	# 저장고 껍데기. 위로 갈수록 좁아지는 천장과 두꺼운 벽
	var dome: PackedVector2Array = PackedVector2Array()
	for k in 25:
		var a: float = PI + PI * float(k) / 24.0
		dome.append(Vector2(430.0 + cos(a) * 414.0, 10.0 + sin(a) * 112.0))
	dome.append(Vector2(844.0, 530.0))
	dome.append(Vector2(16.0, 530.0))
	p.poly_v(dome, -104.0, c.lightened(0.04), 530.0, c.darkened(0.46), 1.0)
	var hollow: PackedVector2Array = PackedVector2Array()
	for k in 25:
		var a: float = PI + PI * float(k) / 24.0
		hollow.append(Vector2(430.0 + cos(a) * 394.0, 14.0 + sin(a) * 98.0))
	hollow.append(Vector2(824.0, 522.0))
	hollow.append(Vector2(36.0, 522.0))
	p.poly_v(hollow, -88.0, Color(0.046, 0.058, 0.094), 522.0, Color(0.026, 0.033, 0.058), 1.0)
	for y in [146.0, 312.0]:
		p.rect_v(36.0, float(y), 788.0, 9.0, c.lightened(0.02), c.darkened(0.45))
	# 가운데 빛기둥이 핵심부로 내려간다.
	p.rect_h(388.0, -84.0, 12.0, 450.0, c.darkened(0.15), c.lightened(0.10))
	p.rect_h(460.0, -84.0, 12.0, 450.0, c.lightened(0.10), c.darkened(0.15))
	p.begin_light()
	p.rect_h(400.0, -84.0, 30.0, 450.0, Color(ice.r, ice.g, ice.b, 0.04), Color(ice.r, ice.g, ice.b, 0.40))
	p.rect_h(430.0, -84.0, 30.0, 450.0, Color(ice.r, ice.g, ice.b, 0.40), Color(ice.r, ice.g, ice.b, 0.04))
	p.glow(Vector2(430.0, 366.0), 160.0, 60.0, Color(ice.r, ice.g, ice.b, 0.34))
	p.end_light()
	for y in [22.0, 150.0, 246.0, 318.0]:
		p.rect_v(384.0, float(y), 92.0, 6.0, c.lightened(0.14), c.darkened(0.2))
	for e in [[365.0, 118.0, 24.0], [471.0, 118.0, 24.0], [365.0, 284.0, 24.0], [471.0, 284.0, 24.0]]:
		p.rect_v(float(e[0]), float(e[1]) + 14.0, float(e[2]), 6.0, c.lightened(0.10), c.darkened(0.3))
	_tunnel(p, X0, 26.0, c)
	_tunnel(p, 660.0, X1, c)
	BackdropProps.tube_v(p, 128.0, 322.0, 86.0, 8.0, c.darkened(0.12))
	BackdropProps.tube_v(p, 162.0, 322.0, 86.0, 5.0, c.darkened(0.20))
	BackdropProps.tube_v(p, 716.0, 322.0, 108.0, 8.0, c.darkened(0.12))      # 굴의 천장에서 끝난다
	p.rect_v(X0, 522.0, X1 - X0, 130.0, Color(0.050, 0.060, 0.090), Color(0.024, 0.030, 0.050))
	p.commit(world, 0, "Base").modulate = BASE

func _deep() -> void:
	var c: Color = Color(0.118, 0.120, 0.128)
	var p: MeshPainter = layer()
	_soil(p, -TOP - 20.0, Color(0.060, 0.061, 0.066), Color(0.030, 0.030, 0.034), 150)
	# 비스듬히 갈라진 암반
	for e in [[-40.0, -60.0, 520.0, 190.0], [380.0, -110.0, 980.0, 130.0], [120.0, 250.0, 760.0, 480.0], [520.0, 240.0, 1100.0, 430.0]]:
		p.line(Vector2(float(e[0]), float(e[1])), Vector2(float(e[2]), float(e[3])), 2.2, Color(0.016, 0.016, 0.019, 0.8))
	_passage(p, 84.0, -TOP - 20.0, 42.0, TOP + 24.0, c.darkened(0.2))
	_passage(p, 180.0, 74.0, 36.0, 26.0, c.darkened(0.2))
	_passage(p, 520.0, 74.0, 30.0, 26.0, c.darkened(0.2))
	_passage(p, 540.0, 208.0, 30.0, 26.0, c.darkened(0.2))
	_passage(p, 490.0, 346.0, 30.0, 26.0, c.darkened(0.2))
	_passage(p, 454.0, 482.0, 46.0, 26.0, c.darkened(0.2))
	_passage(p, 356.0, 104.0, 16.0, 34.0, c.darkened(0.2))
	_passage(p, 690.0, 104.0, 16.0, 34.0, c.darkened(0.2))
	_passage(p, 372.0, 238.0, 16.0, 38.0, c.darkened(0.2))
	_passage(p, 700.0, 238.0, 16.0, 38.0, c.darkened(0.2))
	_passage(p, 300.0, 376.0, 16.0, 36.0, c.darkened(0.2))
	BackdropProps.tube_h(p, 834.0, 60.0, 520.0, 7.0, c.lightened(0.02))
	_tunnel(p, X0, 26.0, c)
	p.commit(world, 0, "Base").modulate = BASE

# 머리글과 아래 줄 뒤를 어둡게 누른다.
func _veils() -> void:
	var dark: Color = Color(UiKit.INK.r, UiKit.INK.g, UiKit.INK.b, 0.94)
	var none: Color = Color(dark.r, dark.g, dark.b, 0.0)
	var wide: float = X1 - X0
	var p: MeshPainter = layer()
	# 머리글이 놓이는 위쪽, 카드가 서는 아래쪽, 설명을 적는 오른쪽. 글 뒤로 관이나 층이 지나가지 않는다.
	p.rect(X0, -900.0, wide, 860.0, Color(dark.r, dark.g, dark.b, 0.78))
	p.rect_v(X0, -40.0, wide, 34.0, Color(dark.r, dark.g, dark.b, 0.78), none)
	p.rect_v(X0, ZONE.y + 2.0, wide, 34.0, none, dark)
	p.rect(X0, ZONE.y + 36.0, wide, 900.0, dark)
	p.quad(Vector2(ZONE.x - 8.0, -900.0), Vector2(ZONE.x + 44.0, -900.0), Vector2(ZONE.x + 44.0, 1460.0), Vector2(ZONE.x - 8.0, 1460.0), none, dark, dark, none)
	p.rect(ZONE.x + 44.0, -900.0, 2400.0, 2360.0, dark)
	p.commit(world, 0, "Veil")
