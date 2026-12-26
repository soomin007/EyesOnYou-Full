class_name TrainArt
extends Node2D

# 구운 방의 선로를 달리는 입체 열차. 량마다 구운 그림이 하나씩이고(tools/bake/parts/Train.gd), 방과 같은 셰이더가 꼭짓점마다 제 깊이의
# 시차를 준다. 그래서 다가올 때는 앞얼굴이, 지나간 뒤에는 뒷면이 보이고, 차체가 요원의 줄을 앞뒤로 덮는다.
# 판정에는 손대지 않는다. 부르는 쪽(TrainHazard, DrillTrain)이 이 노드를 열차의 자리로 옮기고, 왼쪽으로 달릴 때는 좌우로 뒤집는다.
#
# 방 파일의 rig()["track"] 이 선로를 적는다.
#   z, half   선로 가운데의 깊이와 차체의 반 폭
#   roof      바닥에서 지붕까지
#   link      량과 량 사이의 틈
#   long      그림 이름마다의 길이
#   lamps     전조등의 자리들 [바닥에서의 높이, 깊이]

const GLARE: Color = Color(1.0, 0.90, 0.68)
const MARK: Color = Color(1.0, 0.66, 0.28)
const SEEN: float = 900.0              # 화면 가운데에서 이보다 멀면 그리지 않는다
const FAR: float = 2600.0              # 다가오는 열차의 불빛이 화면 끝에 비치기 시작하는 거리

var track: Dictionary = {}
var nose: float = 0.0                  # 원점에서 앞얼굴까지
var tail: float = 0.0                  # 원점에서 맨 뒤까지(음수)
var power: float = 1.0                 # 전조등의 세기. 앞얼굴에 무엇이 눌려 빛을 가리면 부르는 쪽이 낮춘다
var clear: float = INF                 # 앞얼굴 앞에 비어 있는 거리. 단단한 것이 가로막으면 빛이 거기서 끊긴다. 부르는 쪽이 적는다
var _cars: Array[Node2D] = []
var _home: PackedFloat32Array = PackedFloat32Array()     # 량마다의 제자리와 길이. 기울였다가 되돌리거나 떼어 낼 때 쓴다
var _long: PackedFloat32Array = PackedFloat32Array()
var _many: int = 0                     # 량의 수. 그 뒤의 것은 꼬리에 매단 발판이다
var _lost: Dictionary = {}             # 벽에 묻혀 떼어 낸 량
var _ends: Vector2 = Vector2.ZERO      # 다 이어져 있을 때의 앞얼굴과 맨 뒤(nose, tail)
var _light: Node2D = null
var _front: int = -1                   # 눈에 가장 가까운 량
var _swing: Dictionary = {}            # 매단 발판의 이름 → [젖힌 각, 놓인 뒤 지난 시간]
var _was: float = INF                  # 지난 물리 틱의 자리와 이번 틱의 자리. 화면은 그 사이를 그린다
var _now: float = INF

# names 는 앞머리부터 적은 그림의 이름들이고, ahead 는 원점에서 앞얼굴까지의 거리이다. 방에 그 그림이 없으면 null 이다.
static func make(names: Array[String], ahead: float) -> TrainArt:
	var room: BakedRoom = BakedRoom.live
	if room == null or room.track().is_empty():
		return null
	var t := TrainArt.new()
	t.name = "Train"
	t.track = room.track()
	t.nose = ahead
	var x: float = ahead
	for i in names.size():
		var car: Node2D = room.loose(names[i])
		if car == null:
			t.free()
			return null
		var long: float = float((t.track["long"] as Dictionary)[names[i]])
		car.position.x = x - long * 0.5
		x -= long + float(t.track["link"])
		t._cars.append(car)
		t.add_child(car)
	t.tail = x + float(t.track["link"])
	t._ends = Vector2(t.nose, t.tail)
	t._many = names.size()
	for i in names.size():
		t._home.append(t._cars[i].position.x)
		t._long.append(float((t.track["long"] as Dictionary)[names[i]]))
	t._light = Fx.canvas(t, t._draw_light)
	t.visible = false
	return t

# 맨 뒤에 붙은 것(꼬리의 발판)을 량처럼 잇는다. 량들과 함께 앞뒤를 가려 그려야 하기 때문이다. 그늘과 판정이 재는 길이는 그대로다.
func hook(id: String, long: float) -> void:
	var it: Node2D = BakedRoom.live.loose(id) if BakedRoom.live != null else null
	if it == null:
		return
	it.position.x = tail - long * 0.5
	_cars.append(it)
	_home.append(it.position.x)
	_long.append(long)
	add_child(it)
	move_child(_light, -1)
	_front = -1

# ── 량을 잃는 일 ──────────────────────────────────────────

# i 번째 량이 없어졌다. 남은 량만 그리고 그늘도 그만큼 줄인다. 맨 뒤 량이 없어지면 꼬리에 매단 것도 함께 없어진다.
func drop(i: int) -> void:
	_lost[i] = true
	if i == _many - 1:
		for k in range(_many, _cars.size()):
			_lost[k] = true
	if not _lost.has(0):
		tail = _home[i - 1] - _long[i - 1] * 0.5
	elif i + 1 < _many:
		nose = _home[i + 1] + _long[i + 1] * 0.5

# 잃은 량을 모두 되돌려 다음에 달릴 열차로 만든다.
func whole() -> void:
	_lost.clear()
	nose = _ends.x
	tail = _ends.y
	power = 1.0
	for i in _cars.size():
		pose(i, Vector2(_home[i], 0.0), 0.0)

# i 번째 량을 이 노드의 자리 at 에 a 만큼 기울여 놓는다.
func pose(i: int, at: Vector2, a: float) -> void:
	_cars[i].position = at
	_cars[i].rotation = a

# i 번째 량의 뒤를 앞쪽 연결부를 축으로 들어 올린다.
func tilt(i: int, a: float) -> void:
	var half := Vector2(_long[i] * 0.5, 0.0)
	pose(i, Vector2(_home[i], 0.0) + half - half.rotated(a), a)

func _physics_process(_delta: float) -> void:
	_was = _now if absf(global_position.x - _now) < 400.0 else global_position.x
	_now = global_position.x

# 화면에 보이는 자리. 물리 틱 사이에서는 노드의 자리가 화면보다 한 걸음 앞서 있어서, 불빛과 그늘을 노드의 자리에 놓으면 차체보다 앞서간다.
func shown() -> float:
	return lerpf(_was, _now, Engine.get_physics_interpolation_fraction()) if absf(global_position.x - _now) < 1.0 else global_position.x

func way() -> float:
	return -1.0 if scale.x < 0.0 else 1.0

func _process(delta: float) -> void:
	var room: BakedRoom = BakedRoom.live
	if room == null:
		return
	var x: float = shown()
	var s: float = way()
	var from: float = x + (tail if s > 0.0 else -nose)
	var to: float = x + (nose if s > 0.0 else -tail)
	room.under(Vector2(from, to) if visible else Vector2.ZERO)
	_ride(delta, from, to)
	if not visible:
		return
	var eye: Vector2 = Depth.eye(get_parent())
	var near: int = 0
	var best: float = INF
	for i in _cars.size():
		var at: float = x + _cars[i].position.x * s
		_cars[i].visible = absf(at - eye.x) < SEEN and not _lost.has(i)
		if absf(at - eye.x) < best:
			best = absf(at - eye.x)
			near = i
	if near != _front:
		_sort(near)
	_light.queue_redraw()

# 눈에 가까운 량일수록 나중에 그린다. 량의 끝 면은 이웃한 량에 가리기 때문이다.
func _sort(near: int) -> void:
	_front = near
	var at: int = 0
	for off in range(_cars.size(), -1, -1):
		for i: int in ([near] if off == 0 else [near - off, near + off]):
			if i >= 0 and i < _cars.size():
				move_child(_cars[i], at)
				at += 1

# 앞얼굴이 매단 발판을 떠밀어 지붕 위로 젖힌다. 열차가 다 지나가면 발판이 떨어져 몇 번 흔들리다 선다.
func _ride(delta: float, from: float, to: float) -> void:
	var room: BakedRoom = BakedRoom.live
	for e in room.hangers():
		var h: Dictionary = e
		var id: String = str(h["hang"])
		var x: float = float(h["at"][0])
		var half: float = float(h["half"])
		var rod: float = float(h["rod"])
		var s: float = way()
		var push: float = (to - (x - half)) if s > 0.0 else ((x + half) - from)      # 앞얼굴이 발판의 가까운 끝을 민 거리
		var gone: bool = (from > x + half + rod) if s > 0.0 else (to < x - half - rod)
		if visible and push > 0.0 and not gone:
			_swing[id] = [asin(minf(push / rod, 0.978)) * s, 0.0]
		elif _swing.has(id):
			var now: Array = _swing[id]
			now[1] = float(now[1]) + delta
			if float(now[1]) > 1.1:
				_swing.erase(id)
		else:
			continue
		var lean: float = 0.0
		if _swing.has(id):
			var t: float = float(_swing[id][1])
			lean = float(_swing[id][0]) * (1.0 if t <= 0.0 else cos(minf(t / 0.22, 1.0) * PI * 0.5) if t < 0.22 else -0.20 * sin((t - 0.22) * 13.0) * exp(-(t - 0.22) * 4.6))
		room.hang(id, lean, (get_parent() as CanvasItem).z_index + 1 if absf(lean) > 0.6 else 0)

func _exit_tree() -> void:
	if BakedRoom.live != null:
		BakedRoom.live.under(Vector2.ZERO)

# ── 불빛 ──────────────────────────────────────────────────

# 앞얼굴이 화면 끝에서 이만큼 떨어져 있을 때 그 끝을 비추는 정도(0~1). 레일을 타고 온 빛이 열차보다 먼저 닿는다.
static func ahead_of(gap: float) -> float:
	var k: float = clampf(1.0 - gap / FAR, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)

# 열차가 화면 밖에서 다가오는 동안 화면 끝의 벽과 레일을 비춘다. edge 는 그쪽 화면 끝의 x, s 는 열차가 달리는 쪽이다.
static func glow(edge: float, ground: float, s: float, k: float) -> void:
	if k > 0.02:
		FxLight.hold(Vector2(edge + 20.0 * s, ground - 74.0), GLARE, 1.5 * k, 320.0 + 560.0 * k, 90.0)

func _draw_light(ci: Node2D) -> void:
	var s: float = way()
	var x: float = shown()
	var eye: Vector2 = Depth.eye(get_parent())
	var facing: float = clampf((eye.x - x - nose * s) * s / 320.0, 0.0, 1.0)      # 앞얼굴이 눈 쪽을 보고 있는 정도
	var c := Color(GLARE.r, GLARE.g, GLARE.b)
	var far: float = minf(clear, 490.0)      # 바닥에 깔리는 빛은 앞얼굴의 110 뒤에서 490 앞까지, 등에서 나가는 빛은 40 뒤에서 340 앞까지다
	var beam: float = minf(clear, 340.0)
	facing *= clampf(0.55 + clear / 400.0, 0.55, 1.0)      # 승강장 앞에 멈춘 등은 앞면을 다 덮을 만큼 번지지 않는다
	var floor_: Vector2 = _local(Vector2(x + (nose + (far - 110.0) * 0.5) * s, global_position.y), -float(track["z"]), eye, x)
	Fx.shape(ci, FxRecipes.K_GLOW, floor_, Vector2((far + 110.0) * 0.5, 26.0), Color(c.r, c.g, c.b, 0.42 * power))
	for e in track["lamps"]:
		var at := Vector2(x + (nose + 2.0) * s, global_position.y - float(e[0]))
		var lamp: Vector2 = _local(at, -float(e[1]), eye, x)
		Fx.shape(ci, FxRecipes.K_GLOW, lamp + Vector2((beam - 40.0) * 0.5, 6.0), Vector2((beam + 40.0) * 0.5, 58.0 * minf(1.0, 0.4 + beam / 300.0)), Color(c.r, c.g, c.b, 0.26 * power))
		if facing > 0.0:
			Fx.shape(ci, FxRecipes.K_GLOW, lamp, Vector2(52.0, 52.0), Color(c.r, c.g, c.b, 0.55 * facing * power))
			Fx.shape(ci, FxRecipes.K_CORE, lamp, Vector2(3.0 + 5.0 * facing, 8.0), Color(c.r, c.g, c.b, facing * power))

# 월드의 at 이 back 만큼 뒤에 있을 때 보이는 자리를 이 노드의 좌표로 돌려준다.
func _local(at: Vector2, back: float, eye: Vector2, x: float) -> Vector2:
	var p: Vector2 = Depth.seen(at, back, eye) - Vector2(x, global_position.y)
	return Vector2(p.x * way(), p.y)
