class_name SniperRangeRing
extends Node2D
# 원래 Enemy.gd 의 _draw(저격수만 그렸다), 2026-12-22 분리.
# 저격수의 자식이고 show_behind_parent 로 몸 그림 뒤에 깔린다. 저격수가 틱마다 follow 를 부른다.
# 저격수의 눈길이 닿는 데까지를 보인다. 부채꼴은 총구에서 요원 쪽으로 좁게 펴지고, 그 끝의 선이 진짜 사거리다.
# 사거리 안이고 사이가 트여 있으면 조준이 시작된다(겨눈 뒤에 비키면 빗나간다). "이 선을 넘으면 안전하다"가 읽혀야 한다(사용자 2026-06-13).
#
# 2026-12-26 오전까지는 선만 있었다. 원 전체의 점선은 흩어진 빗금으로, 바닥에서 솟은 붉은 선과 거기 돋은 이는 "레이저 벽"이나 "가시 넝쿨"로 읽혔다.
# 저격수는 600px 밖, 곧 화면 끝에 있어서 선만 보아서는 누구의 것인지 알 수 없었다. 이제 선은 저격수에게서 뻗은 빛의 끝이다.
# 시야를 바닥에 그려 주는 게임들도 부채꼴을 그 적의 눈에서 시작하고, 벽 뒤는 비우고, 끝을 또렷이 긋는다.
#
# 빛은 겨눌 때 보는 것(지형)과 같은 것에 막힌다. 그래서 제 발판에 가려 보지 못하는 자리와 바닥 밑에는 빛도 선도 없다.

const HALF: float = 0.155         # 벌어진 각의 반(라디안). 사거리 끝에서 위아래로 93px 이다
const RAYS: int = 18
const BAND: float = 60.0          # 끝에서 안쪽으로 번지는 띠
const OUTER: float = 130.0        # 선 밖에서 이만큼 다가오면 떠오르기 시작한다
const INNER: float = 250.0        # 선 안으로 이만큼 들어가면 사라진다. 물러나서 피할 거리가 아니다
const EYE: Vector2 = Vector2(0, -20)      # 겨누는 눈. 쏘는 점과 같다
const TINT: Color = Color(1.0, 0.40, 0.34)

var sniper: SniperBehavior = null
var look: float = NAN             # 부채꼴이 향하는 각. 보이지 않을 때는 NAN 이다. 저격수의 그림이 총을 이쪽으로 돌린다
var _a: float = 0.0
var _far: float = 0.0
var _rays: PackedVector2Array = PackedVector2Array()      # 갈래마다 각과 닿은 거리
var _ask: PhysicsRayQueryParameters2D = null

# 요원이 선 둘레에 있으면 부채꼴을 그쪽으로 펴고, 아니면 거둔다.
func follow(p: Node2D) -> void:
	var was: float = _a
	_a = _strength(p)
	if _a <= 0.0:
		look = NAN
		if was > 0.0:
			queue_redraw()
		return
	var to: float = (p.global_position - sniper.e.global_position).angle()
	look = to if is_nan(look) else lerp_angle(look, to, 0.2)
	_measure()
	queue_redraw()

func _strength(p: Node2D) -> float:
	var e: Enemy = sniper.e
	if p == null or e.dead or e.harmless:
		return 0.0
	_far = sniper.shot_range()
	# 선이 선 자리 = 실제로 겨누기 시작하는 거리. 이보다 멀면 안전하다.
	# (예전의 1.15배는 표시가 실제보다 넓어 "보이는데 쏘지 않는" 일이 생겼다. 사용자 피드백 2026-06-13.)
	var deep: float = _far - e.global_position.distance_to(p.global_position)      # 선 안으로 들어간 깊이. 밖이면 음수다
	if deep <= -OUTER or deep >= INNER:
		return 0.0
	var a: float = (1.0 if deep > 0.0 else 0.85) * smoothstep(-OUTER, -OUTER * 0.35, deep) * (1.0 - smoothstep(INNER * 0.6, INNER, deep))
	return a if sniper.aim_line == null else minf(a * 1.3, 1.25)

# 갈래마다 지형까지 잰다. 이웃한 두 갈래 가운데 하나만 막혔으면 그 사이를 반씩 좁혀 모서리를 찾는다. 그래야 빛이 턱에서 곧게 끊긴다.
func _measure() -> void:
	_rays.clear()
	var last := Vector2(look - HALF, _reach(look - HALF))
	_rays.append(last)
	for i in RAYS:
		var ang: float = look - HALF + 2.0 * HALF * float(i + 1) / float(RAYS)
		var here := Vector2(ang, _reach(ang))
		var edge: bool = (here.y >= _far) != (last.y >= _far)      # 한쪽만 끝까지 갔다
		if edge or absf(here.y - last.y) > 70.0:
			var a: Vector2 = last
			var b: Vector2 = here
			for k in 6:
				var m: float = (a.x + b.x) * 0.5
				var got := Vector2(m, _reach(m))
				if (got.y >= _far) == (a.y >= _far) if edge else absf(got.y - a.y) <= absf(got.y - b.y):
					a = got
				else:
					b = got
			_rays.append(a)
			_rays.append(b)
		_rays.append(here)
		last = here

func _reach(ang: float) -> float:
	if _ask == null:
		_ask = PhysicsRayQueryParameters2D.create(Vector2.ZERO, Vector2.ZERO, 1)
		_ask.exclude = [sniper.e.get_rid()]
	_ask.from = sniper.e.global_position + EYE
	_ask.to = _ask.from + Vector2.from_angle(ang) * _far
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(_ask)
	return _far if hit.is_empty() else _ask.from.distance_to(hit["position"])

func _draw() -> void:
	if _a <= 0.0:
		return
	var n: int = _rays.size()
	var stops: Array[float] = [34.0, 72.0, 150.0, 330.0, _far - BAND, _far]
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in n:
		var u: float = (_rays[i].x - look) / HALF
		var out: Vector2 = Vector2.from_angle(_rays[i].x)
		for k in stops.size():
			var r: float = minf(stops[k], _rays[i].y)
			pts.append(EYE + out * r)
			cols.append(Color(TINT, _a * _light(r) * (1.0 - 0.45 * u * u)))
			if i > 0 and k > 0:
				var at: int = i * stops.size() + k
				var up: int = at - stops.size()
				idx.append_array(PackedInt32Array([up - 1, up, at - 1, up, at, at - 1]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
	for i in [0, n - 1]:                  # 부채꼴의 두 변. 총구 쪽이 또렷하고 멀수록 옅다
		var out: Vector2 = Vector2.from_angle(_rays[i].x)
		draw_polyline_colors(PackedVector2Array([EYE + out * minf(38.0, _rays[i].y), EYE + out * minf(80.0, _rays[i].y), EYE + out * _rays[i].y]),
			PackedColorArray([Color(TINT, 0.0), Color(TINT, 0.34 * _a), Color(TINT, 0.14 * _a)]), 1.25, true)
	var rim := PackedVector2Array()
	var tone := PackedColorArray()
	for i in n:                           # 사거리의 끝. 막히지 않고 끝까지 간 갈래에만 긋는다
		if _rays[i].y >= _far:
			var u: float = (_rays[i].x - look) / HALF
			rim.append(EYE + Vector2.from_angle(_rays[i].x) * _far)
			tone.append(Color(TINT, 0.60 * _a * (1.0 - 0.55 * u * u)))
		if rim.size() > 0 and (_rays[i].y < _far or i == n - 1):
			if rim.size() > 1:
				draw_polyline_colors(rim, tone, 2.25, true)
			rim.clear()
			tone.clear()

# 총구에서 r 만큼 나간 자리의 밝기. 총구에서 새어 나와 옅어지고, 끝의 띠에서 다시 짙어진다.
func _light(r: float) -> float:
	return smoothstep(34.0, 72.0, r) * lerpf(0.145, 0.065, smoothstep(60.0, 330.0, r)) + 0.15 * smoothstep(_far - BAND, _far, r)
