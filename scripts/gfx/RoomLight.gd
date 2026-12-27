class_name RoomLight

# 방의 빛을 구운 인물(actor_baked.gdshader)에게 넘긴다. 빛은 방 그림에서 잰 값이다(tools/bake/room_light.py).
# 인물이 등 밑을 지나가면 빛이 앞에서 위로, 위에서 뒤로 넘어가고, 노란 출구 앞에서는 노랗게 물든다.
#
# 잰 값을 그대로 쓰지는 않는다. 어디서나 요원이 잘 보여야 하므로 늘 켜져 있는 바탕 빛(왼쪽 위의 흰 빛)에 방의 빛을 섞는다.
# 방 밖(지도, 인물 표)에서는 바탕 빛만 쓴다.

const IMAGE: String = "res://assets/baked/room_light.webp"
const BASE_DIR := Vector3(-0.608, -0.748, 0.268)
const BASE_SUN := Vector3(1.86, 1.72, 1.50)
const BASE_SKY := Vector3(0.105, 0.155, 0.275)
const BASE_FLOOR := Vector3(0.040, 0.050, 0.086)
const BASE_FILL := Vector3(0.082, 0.094, 0.118)

static var _map: Image = null
# 라우트가 아닌 방의 이름. 튜토리얼은 GameState 에 제 이름이 없고, 끝낸 판의 라우트가 남아 있기도 하다. 그래서 서 있는 동안 스스로 적는다.
static var guest: String = ""

# 지금 서 있는 방. 빛의 자리표(RoomLightMap.ROOMS)를 찾는 이름이다.
static func here() -> String:
	if guest != "":
		return guest
	var at: String = "%s:%d" % [GameState.current_route_id, GameState.current_segment]
	if at != _at:
		_at = at
		_home = at
		var lent: String = str(MapData.room(GameState.current_route_id, GameState.current_segment).get("look", ""))
		if lent != "":                       # 되짚어 나가는 방의 빛은 그림을 빌려준 방의 것이다(MapsHome)
			_home = "%s:%d" % RoomMark.room_of(lent)
	return _home

static var _at: String = ""
static var _home: String = ""

# 스테이지가 새로 열린다. 되짚어 나가는 방은 이름이 같아도 판마다 다른 방일 수 있다.
static func forget() -> void:
	_at = ""

# 자리 at 에서 받는 빛. [주된 빛 색(가장 밝은 성분이 1), 세기 0~1, 방향, 위쪽 둘레 빛, 아래쪽 둘레 빛]. 방을 모르면 빈 배열이다.
static func read(at: Vector2) -> Array:
	var room: String = here()
	if not RoomLightMap.ROOMS.has(room):
		return []
	if _map == null:
		_map = load(IMAGE) as Image
		if _map == null:
			return []
	var box: Array = RoomLightMap.ROOMS[room]
	var g: Vector2 = (at / RoomLightMap.CELL).clamp(Vector2.ZERO, Vector2(float(int(box[2]) - 1) - 0.001, float(int(box[3]) - 1) - 0.001))
	var i := Vector2i(g)
	var f: Vector2 = g - Vector2(i)
	i += Vector2i(int(box[0]), int(box[1]))
	var got: Array = []
	for k in 3:
		var y: int = i.y + RoomLightMap.TALL * k
		var a: Color = _map.get_pixel(i.x, y).lerp(_map.get_pixel(i.x + 1, y), f.x)
		var b: Color = _map.get_pixel(i.x, y + 1).lerp(_map.get_pixel(i.x + 1, y + 1), f.x)
		got.append(a.lerp(b, f.y))
	var key: Color = got[0]
	var up: Color = got[1]
	var low: Color = got[2]
	var way := Vector2(up.a * 2.0 - 1.0, low.a * 2.0 - 1.0)
	return [Vector3(key.r * key.r, key.g * key.g, key.b * key.b), key.a, way, Vector3(up.r * up.r, up.g * up.g, up.b * up.b), Vector3(low.r * low.r, low.g * low.g, low.b * low.b)]

# 색에서 밝기를 빼고 색조만 남긴다. k 는 색을 살리는 정도다.
static func _hue(c: Vector3, k: float) -> Vector3:
	var lum: float = maxf(c.dot(Vector3(0.30, 0.55, 0.15)), 0.0001)
	return Vector3.ONE.lerp(c / lum, k)

# 인물 하나가 받는 빛. ActorRig 가 하나씩 들고 있으면서 자리를 옮길 때마다 새로 읽는다. 값은 조금 늦게 따라가 툭툭 튀지 않는다.
class Seat:
	var _mat: ShaderMaterial = null
	var _dir: Vector3 = BASE_DIR
	var _sun: Vector3 = BASE_SUN
	var _sky: Vector3 = BASE_SKY
	var _low: Vector3 = BASE_FLOOR
	var _fill: Vector3 = BASE_FILL
	var _edge: Vector3 = Vector3.ONE        # 윤곽에 걸리는 빛. 인물마다 다르다(요원은 시안, 적은 달아오른 주황)
	var _back: Vector3 = Vector3.ONE
	var _fresh: bool = true
	var _last: Vector2 = Vector2.INF

	func _init(mat: ShaderMaterial, edge: Vector3) -> void:
		_mat = mat
		_edge = edge
		_back = edge
		_send()

	func card() -> void:
		_dir = Vector3(-0.36, -0.60, 0.72).normalized()
		_sun = BASE_SUN * 0.80
		_sky = BASE_SKY * 1.8
		_low = BASE_FLOOR * 2.2
		_fill = BASE_FILL * 0.55         # 이미 앞에서 비추므로 조금만 메운다. 다 주면 납작해진다
		_send()

	func follow(at: Vector2, dt: float) -> void:
		if not _fresh and at.distance_squared_to(_last) < 0.25:
			return
		var got: Array = RoomLight.read(at)
		if got.is_empty():
			return
		_last = at
		var s: float = got[1]
		var way: Vector2 = got[2]
		# 주된 빛은 늘 위에서 온다. 방에서 재면 바닥의 용암이나 불 켜진 판 때문에 빛이 아래에서 온다고 나오는 자리가 절반인데,
		# 그대로 쓰면 발이 밝고 얼굴이 어두워 덩어리가 읽히지 않는다. 아래에서 오는 몫은 바닥에서 되비치는 빛으로 옮긴다.
		var dir := Vector3(way.x, minf(way.y, -0.46), clampf(sqrt(maxf(0.0, 1.0 - way.length_squared())), 0.16, 0.30)).normalized()
		dir = BASE_DIR.lerp(dir, clampf(0.25 + s * 0.85, 0.0, 0.95)).normalized()
		var key: Vector3 = got[0]
		var up: Vector3 = got[3]
		var low: Vector3 = got[4]
		# 노란 출구나 붉은 경고등처럼 색이 진한 빛만 옷을 물들인다. 잿빛 벽의 옅은 색까지 받으면 흰 옷이 때 탄 것처럼 보인다.
		var vivid: float = smoothstep(0.22, 0.75, 1.0 - minf(key.x, minf(key.y, key.z)) / maxf(key.x, maxf(key.y, maxf(key.z, 0.001))))
		# 약한 빛은 옷을 조금만 물들인다. 정전된 방에서 멀리 켜진 붉은 등이 흰 옷을 통째로 붉고 어둡게 만들었다.
		vivid *= smoothstep(0.05, 0.45, s)
		var sun: Vector3 = BASE_SUN * RoomLight._hue(key, 0.62 * vivid) * lerpf(1.05, 1.30, s)
		var sky: Vector3 = BASE_SKY * RoomLight._hue(up, 0.35) * 0.80 + up * 0.45
		var under: Vector3 = BASE_FLOOR * RoomLight._hue(low, 0.5) * 0.75 + low * 0.45 + key * (s * maxf(way.y, 0.0) * 0.14)
		# 어두운 방일수록 채움빛과 윤곽 빛을 더 준다. 정전된 방은 화면 전체가 가라앉으므로 그대로 두면 다리부터 바닥에 묻힌다.
		var gloom: float = 1.0 - smoothstep(0.03, 0.13, up.dot(Vector3(0.30, 0.55, 0.15)))
		var fill: Vector3 = BASE_FILL * RoomLight._hue(up + low, 0.30) * (1.0 + 3.6 * gloom)
		var back: Vector3 = _edge.lerp(RoomLight._hue(up, 0.7) * 1.15, 0.25) * (1.0 + 0.5 * gloom)
		var k: float = 1.0 if _fresh else 1.0 - exp(-dt * 7.0)
		_fresh = false
		_dir = _dir.lerp(dir, k).normalized()
		_sun = _sun.lerp(sun, k)
		_sky = _sky.lerp(sky, k)
		_low = _low.lerp(under, k)
		_fill = _fill.lerp(fill, k)
		_back = _back.lerp(back, k)
		_send()

	func _send() -> void:
		_mat.set_shader_parameter("sun_dir", _dir)
		_mat.set_shader_parameter("sun_col", _sun)
		_mat.set_shader_parameter("sky_col", _sky)
		_mat.set_shader_parameter("floor_col", _low)
		_mat.set_shader_parameter("fill_col", _fill)
		# 등 뒤의 빛은 늘 주된 빛의 맞은편에서 온다
		_mat.set_shader_parameter("back_dir", Vector3(clampf(-_dir.x * 2.2, -0.74, 0.74), -0.42, -0.53).normalized())
		_mat.set_shader_parameter("back_col", _back)
