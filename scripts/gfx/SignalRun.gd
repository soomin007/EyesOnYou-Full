class_name SignalRun
extends Node2D

# 전선을 달리는 빛. 무엇이 무엇을 움직였는지 눈이 따라가게 한다(레버에서 해치까지, 감지선에서 포탑까지).
# 빛이 지나간 자리는 이어져 있다가 함께 가라앉는다. 전선의 등은 빛이 끝에 닿을 무렵 켜지고, 그 뒤로 keep 만큼 켜진 채 남는다.
#
#   var run := SignalRun.on(host, -4, wires, lamps, REST)
#   run.send(DeviceArt.GO, 0.35, 0.45)
#
# wires 는 갈래마다의 꺾이는 점들이고, 첫 갈래의 첫 점에서 빛이 떠난다. 뒤에 적은 갈래는 앞의 갈래들이 지나간 점 가운데 가장 가까운 데서
# 빛을 이어받는다. 해치나 발판 뒤로 들어갔다 나오는 전선은 그 앞과 뒤를 두 갈래로 적는다.

const PACE: float = 2300.0            # 빛이 달리는 빠르기(px/s). 눈이 따라갈 수 있는 만큼이다
const OUT: float = 0.4                # 빛이 가라앉는 시간

var _wires: Array[PackedVector2Array] = []
var _start: PackedFloat32Array = PackedFloat32Array()      # 갈래마다 그 첫 점까지 빛이 달려온 거리
var _plug: Array[bool] = []           # 갈래의 끝이 장치에 꽂히는가. 다음 갈래로 이어지는 끝에는 닿은 빛을 그리지 않는다
var _far: float = 1.0                 # 가장 먼 끝까지의 거리
var _lamps: Array[Node2D] = []
var _rest: Color = Color.BLACK
var _lit: Color = Color.WHITE
var _run: float = 0.3
var _hold: float = 0.6
var _keep: float = 0.0
var _t: float = -1.0                  # 빛이 떠난 뒤 지난 시간. 음수면 꺼져 있다

# lamps 는 DeviceArt.signal_line 이 돌려준 등이고 rest 는 그 등의 평소 색이다.
static func on(host: Node, z: int, wires: Array, lamps: Array[Node2D], rest: Color) -> SignalRun:
	var n := SignalRun.new()
	n.z_index = z
	n.material = Fx.material()
	n._lamps = lamps
	n._rest = rest
	n._route(wires)
	host.add_child(n)
	return n

func _ready() -> void:
	set_process(false)      # 트리에 붙을 때 엔진이 켜므로 여기서 끈다

func _route(wires: Array) -> void:
	var at := PackedVector2Array()            # 앞의 갈래들이 지나간 점과, 거기까지의 거리와, 그 점에서 끝나는 갈래(-1 이면 가운데 점)
	var run := PackedFloat32Array()
	var ends := PackedInt32Array()
	for i in wires.size():
		var pts := PackedVector2Array(wires[i])
		var d: float = 0.0
		var from: int = -1
		for k in at.size():
			if from < 0 or at[k].distance_to(pts[0]) < at[from].distance_to(pts[0]):
				from = k
		if from >= 0:
			d = run[from] + at[from].distance_to(pts[0])
			if ends[from] >= 0:
				_plug[ends[from]] = false
		_wires.append(pts)
		_start.append(d)
		_plug.append(true)
		for k in pts.size():
			if k > 0:
				d += pts[k].distance_to(pts[k - 1])
			at.append(pts[k])
			run.append(d)
			ends.append(i if k == pts.size() - 1 else -1)
		_far = maxf(_far, d)

# 빛이 떠난 뒤 i 번째 갈래의 끝에 닿기까지의 시간. 그 끝에 달린 것이 언제 움직일지 맞출 때 쓴다.
func due(i: int) -> float:
	var d: float = _start[i]
	for k in range(1, _wires[i].size()):
		d += _wires[i][k].distance_to(_wires[i][k - 1])
	return _run * d / _far

# 빛을 보낸다. stay 는 가장 먼 끝에 닿은 뒤 빛이 이어져 있는 시간, keep 은 그 뒤에도 등이 켜져 있는 정도(0 이면 꺼진다),
# secs 는 가장 먼 끝까지 달리는 시간이다. 적지 않으면 길이에 맞춘다.
func send(col: Color, stay: float, keep: float = 0.0, secs: float = 0.0) -> void:
	_lit = col
	_run = secs if secs > 0.0 else clampf(_far / PACE, 0.20, 0.45)
	_hold = _run + stay
	_keep = keep
	_t = 0.0
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	var on_now: float = smoothstep(_run * 0.6, _run, _t) * lerpf(1.0, _keep, smoothstep(_hold, _hold + OUT, _t))
	for n in _lamps:
		DeviceArt.set_lamp(n, _rest.lerp(_lit, on_now))
	if _t >= _hold + OUT:
		_t = -1.0
		set_process(false)
	queue_redraw()

func _draw() -> void:
	if _t < 0.0 or _wires.is_empty():
		return
	var k: float = 1.0 - smoothstep(_hold, _hold + OUT, _t)
	var trail := Color(_lit.r, _lit.g, _lit.b, 0.85 * k)
	var spot := Color(_lit.r, _lit.g, _lit.b, 0.80 * k)
	Fx.shape(self, FxRecipes.K_GLOW, _wires[0][0], Vector2(22.0, 14.0), spot)
	for i in _wires.size():
		var left: float = _far * _t / _run - _start[i]
		var pts: PackedVector2Array = _wires[i]
		for j in range(1, pts.size()):
			if left <= 0.0:
				break
			var way: Vector2 = pts[j] - pts[j - 1]
			var to: Vector2 = pts[j - 1] + way * minf(1.0, left / maxf(way.length(), 0.001))
			Fx.thread(self, pts[j - 1], to, 7.0, trail, 1.5)
			left -= way.length()
			if left < 0.0:
				draw_set_transform(to, way.angle(), Vector2.ONE)
				Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(26.0, 15.0), _lit.lerp(Color.WHITE, 0.25))
				Fx.shape(self, FxRecipes.K_CORE, Vector2.ZERO, Vector2.ONE * 4.2, _lit.lerp(Color.WHITE, 0.55))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if left >= 0.0 and _plug[i]:
			Fx.shape(self, FxRecipes.K_GLOW, pts[pts.size() - 1], Vector2(24.0, 14.0), spot)
