class_name CutGloom
extends Node2D

# 막 끝의 역(하역장과 승강장)의 불. 구운 방에는 등이 꺼진 모습과 켜진 모습이 함께 담겨 있어서(방 파일의 setting()["again"]) 등마다의 밝기만 넘기면 된다(BakedRoom.bulbs).
# 등은 VEIL 의 빛이 지나간 자리부터 하나씩 켜지고, 회선이 끊기면 배전함에 가까운 것부터 꺼진다. 끊긴 다음에는 방 위에 옅은 어둠을 덮어 처음보다 조금 더 가라앉힌다.
# 어둠은 방의 그림 위와 사람의 뒤에 덮이므로 사람과 표시는 그대로 보인다. 구운 방이 없으면 이 어둠만으로 세 가지 밝기를 흉내 낸다.

const LAMP_Y: float = -34.0              # 등의 높이
const CELL: float = 60.0
const DIM: float = 0.44                  # 아직 아무도 켜지 않은 밝기(구운 방이 없을 때)
const OFF: float = 0.24                  # 회선이 끊긴 밝기(구운 방이 없을 때)
const LOST: float = 0.80                 # 회선이 끊긴 다음 구운 방에 덮는 밝기
const FULL: float = 1.0
const RISE: float = 0.20                 # 등 하나가 켜지는 시간
const FALL: float = 0.34                 # 등 하나가 꺼지는 시간
const LOSE_V: float = 2600.0             # 꺼짐이 배전함에서 번지는 빠르기

var from: float = 0.0
var baked: bool = false                  # 켜고 끄는 등이 구워진 방인가
var xs: Array[float] = []                # 등의 자리
var core: float = 0.0                    # 배전함의 자리. 꺼질 때는 여기에 가까운 등부터 꺼진다
var lamps: PackedFloat32Array = PackedFloat32Array()     # 등마다 지금의 밝기(0~1)
var _want: PackedFloat32Array = PackedFloat32Array()     # 등마다 가려는 밝기
var _late: PackedFloat32Array = PackedFloat32Array()     # 등마다 바뀌기 시작할 때까지 남은 시간
var _now: PackedFloat32Array = PackedFloat32Array()      # 칸마다 지금의 밝기
var _to: PackedFloat32Array = PackedFloat32Array()
var _rate: float = 1.4

# a 에서 b 까지를 덮는다. at 은 등의 자리들이고 relay 는 배전함의 자리다.
static func of(host: Node2D, a: float, b: float, at: Array[float], relay: float) -> CutGloom:
	var g := CutGloom.new()
	g.from = a
	g.xs = at
	g.core = relay
	g.z_index = -5
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	g.material = m
	for i in at.size():
		g.lamps.append(0.0)
		g._want.append(0.0)
		g._late.append(0.0)
	g.baked = BakedRoom.live != null and BakedRoom.live.bulbs(g.lamps)
	var k: float = FULL if g.baked else DIM
	for i in int(ceilf((b - a) / CELL)) + 1:
		g._now.append(k)
		g._to.append(k)
	host.add_child(g)
	return g

func _cell(x: float) -> int:
	return clampi(int((x - from) / CELL), 0, _to.size() - 1)

# x 까지의 등을 켠다.
func light_to(x: float) -> void:
	for i in _want.size():
		if xs[i] <= x:
			_want[i] = 1.0
	if baked:
		return
	_rate = 3.2
	for i in _cell(x) + 1:
		_to[i] = FULL

# 등을 모두 끄고 방을 k 까지 가라앉힌다. rate 는 1초에 바뀌는 밝기이다.
func all(k: float, rate: float) -> void:
	for i in _want.size():
		_want[i] = 0.0
		_late[i] = absf(xs[i] - core) / LOSE_V
	_rate = rate
	for i in _to.size():
		_to[i] = lerpf(LOST, FULL, clampf((k - OFF) / (FULL - OFF), 0.0, 1.0)) if baked else k

func _process(delta: float) -> void:
	var turned: bool = false
	for i in lamps.size():
		if lamps[i] == _want[i]:
			continue
		_late[i] = maxf(0.0, _late[i] - delta)
		if _late[i] == 0.0:
			lamps[i] = move_toward(lamps[i], _want[i], delta / (RISE if _want[i] > lamps[i] else FALL))
			turned = true
	if turned and baked and BakedRoom.live != null:
		BakedRoom.live.bulbs(lamps)
	var moved: bool = false
	for i in _now.size():
		if _now[i] != _to[i]:
			_now[i] = move_toward(_now[i], _to[i], delta * _rate)
			moved = true
	if moved:
		queue_redraw()

func _draw() -> void:
	for i in _now.size() - 1:
		var a: float = _now[i]
		var b: float = _now[i + 1]
		if a >= 0.999 and b >= 0.999:
			continue
		var x: float = from + CELL * float(i)
		# 왼쪽 끝의 한 칸은 방의 밝기에서 이어져 들어온다. 어둠이 칼로 자른 듯이 시작하지 않는다.
		var ca: float = lerpf(1.0, a, clampf(float(i) / 5.0, 0.0, 1.0))
		var cb: float = lerpf(1.0, b, clampf(float(i + 1) / 5.0, 0.0, 1.0))
		draw_polygon(PackedVector2Array([Vector2(x, -700.0), Vector2(x + CELL, -700.0), Vector2(x + CELL, 1100.0), Vector2(x, 1100.0)]),
			PackedColorArray([_shade(ca), _shade(cb), _shade(cb), _shade(ca)]))

func _shade(k: float) -> Color:
	return Color(k, lerpf(k, 1.0, 0.03), lerpf(k, 1.0, 0.07))

# 켜진 등의 유리 둘레에 번지는 빛. ci 는 빛을 더해 그리는 노드이다(Fx.canvas).
func glow(ci: Node2D) -> void:
	for i in lamps.size():
		if lamps[i] > 0.01:
			var k: float = lamps[i] * (0.36 if baked else 0.75)
			Fx.shape(ci, FxRecipes.K_GLOW, Vector2(xs[i], LAMP_Y + 4.0), Vector2(110.0, 60.0), Color(0.75, 0.94, 1.0, k))

# 켜진 등이 사람을 비춘다. 구운 방에는 그 빛이 이미 담겨 있으므로 사람에게 닿을 만큼만 켠다. 순간 빛은 화면을 통틀어 여섯 자리뿐이라,
# 다섯을 다 켜 두면 총구와 폭발의 빛이 들어갈 자리가 없다. x 에 가까운 등만 켠다.
func shine(x: float) -> void:
	for i in lamps.size():
		var k: float = lamps[i] * clampf(1.0 - absf(xs[i] - x) / 300.0, 0.0, 1.0)
		if k > 0.03:
			FxLight.hold(Vector2(xs[i], 170.0), Color(0.80, 0.95, 1.0), 0.9 * k, 400.0, 60.0)
