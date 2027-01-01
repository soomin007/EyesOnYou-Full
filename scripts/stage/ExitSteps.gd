class_name ExitSteps
extends AgentAway.Motion

# 출구로 걸어 들어가 계단을 오르는 걸음. 문에 닿은 순간의 자리와 빠르기와 발에서 시작해, 디딜 자리와 때를 미리 다 정해 놓는다(plan).
# 몸이 먼저 미끄러지고 발이 따라가면 빨려 들어가는 것처럼 보인다. 그래서 발자국을 먼저 놓고 몸이 그 위를 차례로 지나가게 한다.
# 발은 디딘 동안 세 방향의 자리에서 움직이지 않는다. 화면으로 옮기는 것은 AgentAway 다.
#
# 여기서 쓰는 자리는 모두 문의 가운데 아래가 원점이다. x 오른쪽, y 올라간 높이, z 안쪽. 치수는 구운 문(tools/bake/Devices.gd 의 exit_door)에서 재었다.
# 선로를 건너 들어가는 방에서는 문이 선 벽이 deep 만큼 더 뒤에 있다(BakedRoom.recess). 그때 요원이 걷던 줄은 z 가 -deep 이다.

const HALF: float = 30.0                   # 문구멍의 반너비
const FRONT: float = 14.0                  # 문설주의 앞면과 뒷면이 게임 면에서 떨어진 거리
const REAR: float = 36.0
const LEAF: float = 22.6                   # 왼쪽으로 밀려 들어간 문짝의 끝. 가운데에서 잰다
const LEAF_AT: float = 40.0
const TREAD: Vector2 = Vector2(11.5, 9.5)  # 층계 하나의 너비와 높이
const RAIL_AT: float = 71.0                # 층계 앞에 선 난간의 깊이와, 막대마다 두 끝의 자리와 굵기. 왼쪽 끝의 기둥은 바닥에 서 있다
const RAIL: Array[Vector4] = [Vector4(-15.0, 37.0, 35.0, 78.3), Vector4(-15.0, 22.0, 35.0, 63.3), Vector4(-15.0, 37.0, -15.0, 0.0), Vector4(13.0, 60.1, 13.0, 22.1)]
const RAIL_R: Vector4 = Vector4(1.5, 0.9, 1.3, 1.3)
const TREAD_AT: float = -3.6               # 첫 층계를 딛는 자리
const LANE: float = 80.5                   # 오르는 줄의 깊이. 층계는 74.8 에서 110 까지다

# 앞의 값은 서 있다가 걸어 들어갈 때, 뒤의 값은 달려왔을 때의 것이다. 처음에는 달려와도 걸음으로 늦춰서 들어갔는데, 쫓기듯이 뛰다가
# 계단 앞에서 갑자기 느긋하게 걷는 것으로 보였다(2027-01-01 사용자). 그래서 달려왔으면 계단까지 뛰어 올라간다.
const CRUISE: Vector2 = Vector2(108.0, 212.0)      # 안으로 들어가는 빠르기. 108 은 초속 3.5m, 서둘러 걷는 정도다
const SETTLE: float = 0.14                 # 달려온 빠르기가 가라앉는 시간
const PACE: Vector2 = Vector2(0.25, 0.19)  # 걸음 하나에 드는 시간
const CLIMB: Vector2 = Vector2(0.20, 0.125)        # 층계 하나에 드는 시간
const AHEAD: float = 9.0                   # 발이 몸보다 이만큼 앞에서 땅에 닿고, 이만큼 뒤에서 떨어진다
const BEHIND: float = 15.0
const APART: float = 2.4                   # 몸 가운데에서 발까지
const STEPS: int = 14
const RUN_STRIDE: float = 112.0            # 옆모습이 달릴 때 한 바퀴(두 걸음)에 가는 거리(AgentRig.STRIDE)

# 문에 닿은 순간의 몸. 옆모습에서 이어받는다.
class Start:
	var at: Vector2 = Vector2.ZERO
	var speed: float = 0.0                 # 가로 빠르기. 왼쪽이면 음수다
	var came: float = 0.0                  # 문에 닿은 순간의 빠르기. 떠서 닿았으면 문 앞에 내려앉느라 speed 는 그보다 느리다
	var face: int = 1
	var soles: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])      # 오른발과 왼발. x 는 몸에서 오른쪽, y 는 올라간 높이, z 는 뒤꿈치가 들린 각도
	var phase: float = 0.0                 # 옆모습의 걸음 위상(HumanRig.phase)
	var hip: Vector2 = Vector2(0.0, 23.8)  # 골반이 몸보다 앞으로 나간 거리와 땅에서의 높이
	var lean: float = 0.1
	var thud: float = 0.0                  # 막 내려앉은 세기(0~1). 무릎이 접혔다가 펴진다
	var sill: float = 0.0                  # 문 안쪽 바닥이 문의 발밑보다 올라온 높이. 두꺼운 발판이 문과 계단의 밑동을 덮은 방이 있다

class Print:
	var foot: int = 0                      # 0 오른발, 1 왼발
	var on: float = 0.0                    # 닿는 때와 떨어지는 때
	var off: float = 0.0
	var mid: float = 0.0                   # 몸이 이 발 위를 지나는 때
	var at: Vector3 = Vector3.ZERO
	var way: float = 0.0
	var tilt: float = 0.0

var prints: Array[Print] = []
var arrive: float = 0.0                    # 첫 층계를 딛고 서는 때
var hurry: float = 0.0                     # 달려온 정도(0~1)
var _door: Vector2 = Vector2.ZERO
var _from: Start = null
var _route: PackedVector2Array = PackedVector2Array()      # 바닥에서 몸이 지나는 길(x, z)
var _far: PackedFloat32Array = PackedFloat32Array()        # 길의 처음에서 거기까지의 거리
var _v0: float = 0.0
var _cruise: float = CRUISE.x
var _settle: float = SETTLE
var _h0: float = 0.0                       # 문턱과 지금 딛고 선 바닥의 높이 차이
var _face: float = 0.0
var _turn: float = 0.12
var _knot_t: PackedFloat32Array = PackedFloat32Array()     # 마지막 바닥 걸음부터는 이 마디들을 지난다
var _knot: PackedVector3Array = PackedVector3Array()
var _knot_v: PackedVector3Array = PackedVector3Array()
var _start: Array[Print] = []              # 문에 닿은 순간의 두 발. 떠 있으면 off 가 0 이다
var _look: AgentAway.Figure = AgentAway.Figure.new()

# door 는 문의 가운데 아래, eye 는 눈의 자리다.
func plan(door: Vector2, eye: Vector2, from: Start) -> void:
	_door = door
	_from = from
	_h0 = door.y - from.at.y
	var s: float = float(from.face)
	_v0 = clampf(from.speed * s, 0.0, 260.0)
	hurry = smoothstep(130.0, 220.0, maxf(_v0, from.came))
	_cruise = _by(CRUISE)
	_settle = SETTLE + deep * 0.006 if _v0 > _cruise else 0.06 + 0.06 * hurry      # 문까지 멀면 달려온 빠르기를 그만큼 오래 쓴다
	_face = 0.0 if s > 0.0 else PI
	var x0: float = from.at.x - door.x
	fence_at = RAIL_AT + deep
	fence_r = RAIL_R
	for bar in RAIL:
		fence.append(Vector4(door.x + bar.x, door.y - bar.y, door.x + bar.z, door.y - bar.w))
	_lay_route(x0, s, eye - door)
	arrive = _when(_far[_far.size() - 1])
	# 다음에 내디딜 발과 그 발이 땅에 닿을 때까지의 시간. 달려왔으면 달리던 걸음을 잇고, 서 있었으면 뒤에 있는 발부터 뗀다.
	var near: int = 0 if s > 0.0 else 1
	var next: int = near if from.phase >= 0.5 else 1 - near
	var land: float = ((1.0 if from.phase >= 0.5 else 0.5) - from.phase) * RUN_STRIDE / maxf(_v0, 1.0)
	if _v0 < 90.0:
		next = 0 if (from.soles[0].x - from.soles[1].x) * s < 0.0 else 1
		land = lerpf(0.19, 0.13, hurry)
	land = clampf(land, 0.05, 0.22)
	_lay_prints(next, land)
	_turn = clampf(absf(_course(0.10) - _face) * 0.17, 0.12, 0.27)
	for i in 2:
		var p := Print.new()
		p.foot = i
		p.at = Vector3(x0 + from.soles[i].x, _h0 + from.soles[i].y, (-APART if i == 0 else APART) * s - deep)
		p.tilt = from.soles[i].z
		p.way = _face
		if from.soles[i].y < 0.6:
			# 디디고 있던 발은 몸이 BEHIND 만큼 지나갈 때까지 그 자리에 남는다. 다음에 내디딜 발이면 그보다 먼저 뗀다.
			var past: float = (x0 - p.at.x) * s
			p.off = clampf(_when(maxf(BEHIND - past, 0.0)), 0.0, 0.3)
			if i == next:
				p.off = minf(p.off, maxf(land - 0.17, 0.0))
		_start.append(p)

func _by(two: Vector2) -> float:
	return lerpf(two.x, two.y, hurry)

# 몸이 지나는 길. 난간의 왼쪽 끝을 돌아 계단에 오른다. 다만 문은 대개 화면의 오른쪽에 있어서 깊이 들어갈수록 왼쪽으로 당겨져 보인다.
# 난간의 끝이 왼쪽 문설주 뒤에 있으면 몸이 가리지 않을 만큼만 왼쪽으로 간다. 그때는 난간이 어디서 시작하는지도 보이지 않는다.
func _lay_route(x0: float, dir: float, eye: Vector2) -> void:
	var edge: float = lerpf(-HALF, eye.x, Depth.pull(FRONT + deep)) + 11.0
	var way: PackedVector2Array = PackedVector2Array([Vector2(x0, -deep)])
	var door_x: float = clampf(x0 * 0.5, -13.0, 13.0)
	way.append(Vector2(door_x, 14.0 if absf(x0) > 20.0 else 12.0))
	var by_rail: float = clampf(_shown(edge, eye.x, 59.0), -17.5, 0.0)
	way.append(Vector2(lerpf(door_x, by_rail, 0.55), 37.0))
	way.append(Vector2(by_rail, 59.0))
	way.append(Vector2(clampf(_shown(edge, eye.x, 71.0), -17.5, 2.0), 71.0))
	way.append(Vector2(clampf(_shown(edge, eye.x, 78.5), TREAD_AT + 2.6, 2.0), 78.5))
	var last: int = way.size() - 1
	var len0: float = way[0].distance_to(way[1])
	var before: Vector2 = way[1] - Vector2(dir * 2.0 * len0, 0.0) if absf(x0) > 14.0 else way[0] - Vector2(dir * 10.0, 4.0)
	var after: Vector2 = Vector2(TREAD_AT + TREAD.x + 2.0, LANE)
	_route = PackedVector2Array([way[0]])
	_far = PackedFloat32Array([0.0])
	for i in last:
		var a: Vector2 = way[i]
		var b: Vector2 = way[i + 1]
		var pre: Vector2 = before if i == 0 else way[i - 1]
		var post: Vector2 = after if i + 2 > last else way[i + 2]
		for k in range(1, 13):
			var q: Vector2 = a.cubic_interpolate(b, pre, post, float(k) / 12.0)
			_far.append(_far[_far.size() - 1] + q.distance_to(_route[_route.size() - 1]))
			_route.append(q)

# 화면에서 문 가운데의 오른쪽 s 에 보이려면 깊이 z 에서 어디에 있어야 하는가
func _shown(s: float, eye_x: float, z: float) -> float:
	var p: float = Depth.pull(z + deep)
	return (s - eye_x * p) / (1.0 - p)

func _lay_prints(next: int, land: float) -> void:
	var first: float = land + AHEAD / _pace(land)
	var climb: float = _by(CLIMB)
	var n: int = maxi(1, roundi((arrive - first) / _by(PACE)))
	arrive = maxf(arrive, first + 0.17)
	var step: float = (arrive - first) / float(n)
	for k in STEPS:
		var p := Print.new()
		p.foot = next if k % 2 == 0 else 1 - next
		var side: float = 1.0 if p.foot == 0 else -1.0
		if k < n:
			p.mid = first + step * float(k)
			var v: float = _pace(p.mid)
			p.on = land if k == 0 else p.mid - AHEAD / v
			p.off = p.mid + BEHIND / v
			var at: Vector2 = _along(_went(p.mid))
			var ahead: Vector2 = (_along(_went(p.mid) + 4.0) - _along(_went(p.mid) - 2.0)).normalized()
			p.way = ahead.angle()
			at += Vector2(ahead.y, -ahead.x) * APART * side
			p.at = Vector3(at.x, _level(at.y), at.y)
		else:
			var i: int = k - n
			p.mid = arrive + climb * float(i)
			p.on = p.mid - climb * lerpf(0.52, 0.42, hurry)
			p.off = p.mid + climb * lerpf(0.55, 0.50, hurry)
			p.at = Vector3(TREAD_AT + TREAD.x * float(i), _tread(i), LANE - APART * side)
			if i == 0:
				p.at.z = 79.0 - APART * side * 0.6
				p.way = 0.7
		prints.append(p)
	# 몸은 마지막 바닥 걸음부터 층계마다 놓은 마디를 지난다
	var t0: float = prints[n - 1].mid
	var q: Vector2 = _along(_went(t0))
	_knot_t.append(t0)
	_knot.append(Vector3(q.x, _level(q.y), q.y))
	for k in range(n, STEPS):
		var i: int = k - n
		_knot_t.append(prints[k].mid)
		var x: float = _route[_route.size() - 1].x if i == 0 else TREAD_AT + TREAD.x * float(i) + 2.6
		_knot.append(Vector3(x, _tread(i), 78.5 if i == 0 else LANE))
	var d: Vector2 = (_along(_went(t0 + 0.02)) - _along(_went(t0 - 0.02))) / 0.04
	for i in _knot.size():
		if i == 0:
			_knot_v.append(Vector3(d.x, 0.0, d.y))
		elif i < _knot.size() - 1:
			_knot_v.append((_knot[i + 1] - _knot[i - 1]) / (_knot_t[i + 1] - _knot_t[i - 1]))
		else:
			_knot_v.append((_knot[i] - _knot[i - 1]) / (_knot_t[i] - _knot_t[i - 1]))

# 문 앞에서는 지금 딛고 선 바닥의 높이로 걷고, 문설주를 지나며 문 안쪽 바닥의 높이로 옮겨 간다
func _level(z: float) -> float:
	return lerpf(_h0, _from.sill, smoothstep(FRONT, LEAF_AT, z))

# 층계 i 의 윗면. 바닥에 묻힌 층계는 바닥으로 친다.
func _tread(i: int) -> float:
	return maxf(TREAD.y * float(i + 1), _from.sill)

func _went(t: float) -> float:
	return _cruise * t + (_v0 - _cruise) * _settle * (1.0 - exp(-t / _settle))

func _pace(t: float) -> float:
	return maxf(_cruise + (_v0 - _cruise) * exp(-t / _settle), 60.0)

func _when(far: float) -> float:
	var t: float = 0.0
	while t < 2.0 and _went(t) < far:
		t += 0.005
	return t

func _along(s: float) -> Vector2:
	var n: int = _route.size()
	if s <= 0.0:
		return _route[0] + Vector2(cos(_face), 0.0) * s
	var i: int = _far.bsearch(s)
	if i >= n:
		return _route[n - 1] + (_route[n - 1] - _route[n - 2]).normalized() * (s - _far[n - 1])
	return _route[i - 1].lerp(_route[i], (s - _far[i - 1]) / maxf(_far[i] - _far[i - 1], 0.0001))

func _body(t: float) -> Vector3:
	if t <= _knot_t[0]:
		var q: Vector2 = _along(_went(t))
		return Vector3(q.x, _level(q.y), q.y)
	var n: int = _knot.size()
	for i in n - 1:
		if t < _knot_t[i + 1]:
			var h: float = _knot_t[i + 1] - _knot_t[i]
			var u: float = (t - _knot_t[i]) / h
			var u2: float = u * u
			var u3: float = u2 * u
			return _knot[i] * (2.0 * u3 - 3.0 * u2 + 1.0) + _knot_v[i] * h * (u3 - 2.0 * u2 + u) + _knot[i + 1] * (3.0 * u2 - 2.0 * u3) + _knot_v[i + 1] * h * (u3 - u2)
	return _knot[n - 1] + _knot_v[n - 1] * (t - _knot_t[n - 1])

# 몸이 향한 쪽. 가는 쪽을 보되, 멈춰 서 있다가 들어갈 때처럼 갑자기 꺾이면 돌아서는 데 드는 시간만큼 늦게 따라간다.
func way(t: float) -> float:
	return lerpf(_face, _course(t), smoothstep(0.0, _turn, t))

func _course(t: float) -> float:
	var d: Vector3 = _body(t + 0.05) - _body(maxf(t - 0.02, 0.0))
	return atan2(maxf(d.z, 0.0), d.x) if Vector2(d.x, d.z).length() > 0.5 else _face

# 게임 면에서 잰 자리로 옮긴다
func _world(p: Vector3) -> Vector3:
	return Vector3(_door.x + p.x, _door.y - p.y, p.z + deep)

func root(t: float) -> Vector3:
	return _world(_body(t))

# 두 발이 모두 문설주의 앞면을 지났는가. 그 전에 왼쪽을 오려 내면 아직 문 앞에 있는 뒷발이 사라진다.
func past_jamb(t: float) -> bool:
	pose(t, _look)
	return _look.sole[0].z > FRONT + deep and _look.sole[1].z > FRONT + deep

# t0 과 t1 사이에 바닥이나 층계에 발이 닿았는가
func landed(t0: float, t1: float) -> bool:
	for p in prints:
		if p.on > t0 and p.on <= t1:
			return true
	return false

# 이 발이 지금 딛고 있거나 막 뗀 자리와, 다음에 디딜 자리(없으면 같은 자리)
func _steps_of(i: int, t: float) -> Array[Print]:
	var from: Print = _start[i]
	for p in prints:
		if p.foot != i:
			continue
		if p.on > t:
			return [from, p]
		from = p
	return [from, from]

# 몇 번째 발 위를 지나고 있는가. 정수이면 바로 그 발 위다
func _beat(t: float) -> float:
	if t <= prints[0].mid:
		return 1.0 - (prints[0].mid - t) / _by(PACE)
	for k in STEPS - 1:
		if t < prints[k + 1].mid:
			return float(k + 1) + (t - prints[k].mid) / (prints[k + 1].mid - prints[k].mid)
	return float(STEPS) + (t - prints[STEPS - 1].mid) / _by(CLIMB)

func pose(t: float, g: AgentAway.Figure) -> void:
	var climb: float = smoothstep(arrive - 0.14, arrive + 0.04, t)
	var run: float = maxf(clampf(_v0 / 240.0, 0.0, 1.0) * (1.0 - smoothstep(0.0, 0.34, t)), 0.86 * hurry)
	var fresh: float = 1.0 - smoothstep(0.0, 0.22, t)            # 옆모습의 자세가 남아 있는 정도
	g.root = root(t)
	g.way = way(t)
	var beat: float = _beat(t)
	var mine: float = 1.0 if prints[0].foot == 0 else 2.0        # 오른발이 딛는 차례
	g.sway = 0.9 * cos(PI * (beat - mine)) * (1.0 - fresh)
	g.swing[0] = -cos(PI * (beat - mine + 0.48))
	g.swing[1] = -g.swing[0]
	g.brisk = lerpf(0.36, 0.55, run)
	g.bent = lerpf(0.62, 1.55, run)
	g.held = lerpf(1.24, 1.60, run)
	g.twist = 0.10 * g.swing[0]
	g.lean = lerpf(0.16 + 0.13 * climb + 0.12 * hurry, _from.lean, fresh)
	g.ahead = _from.hip.x * fresh
	g.drop = -0.35 * cos(TAU * (beat - 0.12))
	var dip: float = _from.thud * 5.0 * t * 15.0 * exp(1.0 - t * 15.0)
	var bounce: float = 1.1 * hurry * cos(TAU * beat)            # 뛰는 몸은 발을 딛고 지날 때 가장 낮다
	var hip: float = lerpf(lerpf(23.9, 22.6, climb) - 0.9 * hurry - bounce, _from.hip.y, fresh) - dip
	var f := Vector2(cos(g.way), sin(g.way))
	var mid: Vector2 = Vector2(g.root.x, g.root.z) + f * g.ahead + Vector2(f.y, -f.x) * g.sway
	for i in 2:
		_place_foot(i, t, g)
		if g.sole[i].y > g.root.y - 200.0 and g.firm[i]:
			# 딛은 발에 다리가 닿을 만큼만 골반을 세운다
			var foot: Vector3 = AgentAway.ankle(g.sole[i], g.tilt[i], g.toe[i])
			var side: float = AgentAway.HIPS * (1.0 if i == 0 else -1.0)
			var out: float = (Vector2(foot.x, foot.z) - mid - Vector2(f.y, -f.x) * side).length()
			const LONG: float = AgentAway.THIGH + AgentAway.SHIN - 0.12
			hip = minf(hip, sqrt(maxf(LONG * LONG - out * out, 0.0)) + g.root.y - foot.y)
	g.hip = hip

func _place_foot(i: int, t: float, g: AgentAway.Figure) -> void:
	var two: Array[Print] = _steps_of(i, t)
	var from: Print = two[0]
	var to: Print = two[1]
	g.firm[i] = t < from.off or from == to
	if g.firm[i]:
		# 딛고 있다. 발바닥이 붙었다가 끝에 가서 뒤꿈치부터 들린다.
		var u: float = (t - from.on) / maxf(from.off - from.on, 0.01)
		var tilt: float = -0.20 * (1.0 - smoothstep(0.0, 0.16, u)) if from.on > 0.0 else from.tilt * (1.0 - smoothstep(0.0, 0.6, u))
		g.sole[i] = _world(from.at)
		g.tilt[i] = lerpf(tilt, 0.64, smoothstep(0.50, 1.0, u))
		g.toe[i] = from.way
		return
	# 뗀 발. 몸과 함께 가고 몸과 함께 돌면서 뒤에서 앞으로 넘어온다. 땅에 닿을 때에는 땅에 대해 멈춰 있어야 하므로 몸에 대해서는 뒤로 가고 있다.
	var long: float = maxf(to.on - from.off, 0.01)
	var w: float = clampf((t - from.off) / long, 0.0, 1.0)
	var fresh: bool = from.on <= 0.0 and from.off <= 0.0        # 닿은 순간 이미 떠 있던 발
	var b0: Vector3 = _body(from.off)
	var b1: Vector3 = _body(to.on)
	var a0: float = way(from.off)
	var a1: float = way(to.on)
	var r0: Vector3 = (from.at - b0).rotated(Vector3.UP, a0)
	var r1: Vector3 = (to.at - b1).rotated(Vector3.UP, a1)
	var m0: Vector3 = (r1 - r0) if fresh else ((b0 - _body(from.off + 0.01)) * 50.0 * long).rotated(Vector3.UP, a0)
	var m1: Vector3 = ((_body(to.on - 0.01) - b1) * 100.0 * long).rotated(Vector3.UP, a1)
	var w2: float = w * w
	var w3: float = w2 * w
	var rel: Vector3 = r0 * (2.0 * w3 - 3.0 * w2 + 1.0) + m0 * (w3 - 2.0 * w2 + w) + r1 * (3.0 * w2 - 2.0 * w3) + m1 * (w3 - w2)
	var at: Vector3 = _body(t) + rel.rotated(Vector3.UP, -way(t))
	var up: float
	if fresh:
		up = from.at.y * pow(1.0 - w, 1.5) + to.at.y * w + 2.2 * sin(PI * w)
		g.tilt[i] = lerpf(from.tilt, -0.20, smoothstep(0.0, 0.9, w))
	else:
		# 층계를 오를 때는 발을 먼저 들고 나서 앞으로 내민다
		var rise: float = to.at.y - from.at.y
		var hop: float = smoothstep(2.0, 8.0, rise)
		at = at.lerp(from.at.lerp(to.at, smoothstep(0.12, 0.94, w)), hop)
		up = from.at.y + rise * smoothstep(0.0, lerpf(1.0, 0.62, hop), w) + lerpf(lerpf(5.2, 8.4, hurry), lerpf(3.6, 5.0, hurry), hop) * sin(PI * pow(w, 0.85))
		g.tilt[i] = lerpf(0.64, 0.95, sin(PI * minf(w * 2.0, 1.0))) * (1.0 - smoothstep(0.25, 0.80, w)) - 0.20 * smoothstep(0.70, 1.0, w)
	at.y = up
	g.sole[i] = _world(at)
	g.toe[i] = lerpf(from.way, to.way, smoothstep(0.0, 1.0, w))
