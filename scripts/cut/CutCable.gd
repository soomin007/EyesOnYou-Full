class_name CutCable
extends Node2D

# 시설 쪽에서 장치의 배전함까지 내려오는 케이블. 속에 은은한 빛이 켜져 있고 느린 물결이 흐른다.
# 보라는 옛 VEIL 의 것으로 시설에서 장치로 내려온다. 그 빛이 서서히 밝아지면 곧 장치가 움직인다. 끊기면 빛은 시설 쪽으로 물러나고,
# 배전함에 꽂혀 있던 끝은 마지막 고리에 매달려 흔들린다. 하늘빛은 VEIL 의 것이다. 배전함에서 시설로 나가는 케이블(outward)이 끊기면
# 뒤를 잇는 빛이 없어 배전함 쪽부터 어두워진다. 배전함과 멀리 떨어진 등으로 나가는 케이블이면 VEIL 이 빠진 끝에 제 빛을 흘려 넣어(feed) 되살린다.

signal fed_through                       # 흘려 넣은 빛이 장치에 닿았다

const VIOLET: Color = Color(0.66, 0.34, 1.0)
const CYAN: Color = Color(0.42, 0.90, 1.0)
const DARK: Color = Color(0.050, 0.053, 0.064)
const EDGE: Color = Color(0.21, 0.225, 0.262)
const HALF: float = 3.4                  # 케이블의 반 굵기
const PACE: float = 150.0                # 물결이 흐르는 빠르기(px/초). 한 점이 1초에 한 번보다 자주 밝아지지 않는다
const GAP: float = 330.0                 # 물결의 마루 사이. 셰이더(device_baked 의 FLOW_GAP)의 숫자와 같다
const WARM: float = 1.6                  # 빛이 밝아지고 가라앉는 빠르기. 장치가 켜지고 꺼질 때마다 케이블이 번쩍이지 않게 한다
const CALM: float = 0.35                 # VEIL 의 케이블이 달아오르는 폭. 요원이 피할 것이 아니라서 눈길을 끌지 않는다
const FEED: float = 1500.0               # 되살리는 빛이 나아가는 빠르기
const LONG: float = 74.0                 # 빛알의 길이
const PAGE: String = "link"              # 구운 그림이 든 판
const BEND: float = 15.0                 # 굽은 자리의 반지름. 그림에서만 둥글리고 path 는 그대로 둔다
const BLOOM: float = 17.0                # 빛이 케이블 밖으로 번지는 거리
const LEAD: float = 5.0                  # 고리는 굽기 시작하는 자리에서 이만큼 앞의 곧은 데를 문다. 굽은 데에 놓으면 케이블에서 떨어져 떠 보인다
const NECK: float = 20.0                 # 배전함에 꽂히는 끝은 이만큼 위에서부터 곧게 내려온다. 커넥터의 길이다
const NEAR: float = 56.0                 # 마지막 토막이 이보다 길면 배전함 가까이에서만 굽힌다
const CURL: float = 15.0                 # 옆으로 비켜 들어가는 끝의 굽은 반지름
const FRONT: float = 21.0                # 바닥판의 앞면을 지나는 케이블에서, 바닥에 누운 케이블의 가운데까지
const UNDER: float = 57.0                # 케이블이 꽂힌 자리에서 배전함의 아래까지. 거기에 고리의 반이 더 있다
const OVER: float = 100.0                # 케이블이 꽂힌 자리에서 신호등의 위까지
const TIES: Array[float] = [57.0, 83.0, 46.0, 71.0, 64.0, 92.0]      # 케이블을 묶은 띠 사이. 자로 잰 듯 같으면 무늬로 보인다
const BANDS: Array[String] = ["cable_zip", "cable_band", "cable_zip", "cable_zip", "cable_band"]
const CORE: Dictionary = {"own": Color(0.05, 0.05, 0.06)}      # 빛이 지나가지 않을 때 유리심의 색

var path: PackedVector2Array = PackedVector2Array()      # 시설 쪽에서 배전함까지
var hook: int = 0                        # 끝이 매달리는 마지막 고리. path 의 몇 번째 점인가
var rush: float = 0.0                    # 장치가 일하는 정도(0~1). 빛이 그만큼 밝아진다
var _warm: float = 0.0                   # 지금 밝아져 있는 정도
var tint: Color = VIOLET
var outward: bool = false                # 빛이 배전함에서 시설 쪽으로 나간다
var hum_at: Vector2 = Vector2.INF        # 울림이 나는 자리. 적지 않으면 케이블에서 가장 가까운 데다. 방을 가로지르는 케이블은 배전함에서만 울린다
var alive: bool = true
var fed: float = -1.0                    # 끊긴 뒤 VEIL 이 흘려 넣은 빛이 나아간 거리. 음수면 넣지 않았다
var eaten: float = 0.0                   # 꽂힌 끝에서부터 남의 빛이 차지한 길이
var _far: PackedFloat32Array = PackedFloat32Array()      # 점마다 처음부터 잰 거리
var _run: float = 0.0                    # 흐른 거리
var _gone: float = 0.0                   # 끊긴 뒤 빛이 물러난 거리
var _light: Node2D = null
var _rope: PackedVector2Array = PackedVector2Array()     # 끊긴 끝. 매달려 흔들린다
var _rope_was: PackedVector2Array = PackedVector2Array()
var _link: float = 0.0
var _lie: float = INF                    # 뜯긴 끝이 눕는 바닥
var rods: Array = []                     # 천장에서 봉으로 매단 자리의 x. 케이블 받침이 방의 그림에 없는 방에서만 채운다
var strung: bool = false                 # 첫 토막뿐 아니라 같은 높이로 이어지는 토막도 모두 봉에 매달려 있는가(CutDrip)
var grips: Array = []                    # 벽이나 기둥에 고리로 붙든 자리. path 의 몇 번째 점인가
var root: bool = false                   # 첫 점이 방 안에 있는 케이블. 보나 벽에 볼트로 박은 받침에서 나온다. 받침이 없으면 허공에서 시작한 것처럼 보인다(2026-12-31 사용자 지적)
var clip: bool = true                    # 마지막 고리를 이 케이블이 그리는가. 고리가 팔에 달린 배전함(CutRelay)에서는 끈다
var plugged: bool = true                 # 끝이 배전함에 꽂혀 있는가. 다른 것에 꽂히는 케이블(FinalClose)은 끈다
var into: Vector2 = Vector2.DOWN         # 배전함에 꽂히는 쪽. 위에 자리가 없는 함(지붕 밑에 바짝 매단 것)에는 옆으로 꽂는다
var mouth: bool = false                  # 첫 점이 장치의 밑면이다. 거기에도 커넥터를 단다
var poles: Array = []                    # 케이블이 옆을 지나는 기둥들의 x. 그 옆의 고리는 기둥에서 뻗은 팔에 달린다
var _body: MeshInstance2D = null         # 구운 케이블. 없으면 선으로 그린다
var _glow: MeshInstance2D = null         # 유리관 속의 빛과 번지는 빛
var _over: MeshInstance2D = null         # 고리와 묶은 띠와 커넥터. 빛보다 위에 그려야 빛을 가린다
var _line := PackedVector2Array()        # 화면에 그리는 줄. 꺾인 자리를 둥글렸다
var _knot := PackedFloat32Array()        # path 의 점마다, 그 줄이 굽기 시작하는 데까지의 길이
var _loose: MeshInstance2D = null        # 끊겨서 흔들리는 끝
var _shine: MeshInstance2D = null        # 그 끝에 흐르는 빛. VEIL 이 뜯긴 케이블에 빛을 흘려 넣기도 한다
var _hung: Vector2 = Vector2.ZERO        # 그 끝이 나온 고리의 자리
var _way: Vector2 = Vector2.DOWN         # 그 고리를 지나는 쪽
var _fold: float = 0.0                   # 고리에서 얼마나 돌아 늘어졌는가. 밑에서 올라온 케이블은 거의 반 바퀴를 돈다
var _fold_r: float = 0.0                 # 돌아 넘어가는 자리의 반지름
var _slack: float = 0.0                  # 뜯긴 토막의 길이
var _flow: ShaderMaterial = null         # 속을 흐르는 빛. 케이블마다 빛의 자리가 달라 재질을 따로 갖는다
var _all: float = 0.0                    # 둥글린 줄의 길이
var _turn: float = 0.0                   # 그 가운데 배전함으로 굽기 시작하는 데까지
var _held: float = 0.0                   # 그 가운데 마지막 고리까지
var _stale: bool = false                 # 흔들리는 끝의 그림이 셈보다 뒤처져 있는가

static func of(points: Array, clamp_at: int) -> CutCable:
	var c := CutCable.new()
	for p in points:
		c.path.append(p)
	c.hook = clamp_at
	var d: float = 0.0
	c._far.append(0.0)
	for i in range(1, c.path.size()):
		d += c.path[i].distance_to(c.path[i - 1])
		c._far.append(d)
	return c

# 방 자료의 항목이 말하는 배전함에서 케이블이 꽂히는 자리. "side" 는 함의 옆(1 오른쪽, -1 왼쪽)이고, 적지 않으면 윗면이다.
static func plug(one: Dictionary) -> Vector2:
	var at_: Vector2 = one["box"]
	if one.has("side"):
		return at_ + Vector2((CutBox.SIZE.x * 0.5 - 6.0) * float(one["side"]), -9.0)      # 커넥터의 앞 끝이 함의 옆면 속으로 조금 들어간다
	return at_ - Vector2(0.0, CutBox.SIZE.y * 0.5)

func enter(one: Dictionary) -> void:
	if one.has("side"):
		into = Vector2(-float(one["side"]), 0.0)

# 배전함에서 멀리 있는 장치로 나가는 케이블. 방 자료의 "feed" 는 장치에서 시작해 배전함 쪽으로 적는다(CutRoom 의 머리말).
static func out(one: Dictionary) -> CutCable:
	var pts: Array = (one["feed"] as Array).duplicate()
	pts.append(plug(one))
	var c: CutCable = of(pts, pts.size() - 2)
	c.enter(one)
	c.outward = true
	c.grips = one.get("grips", [])
	c.root = str(one.get("root", "")) == "plate"
	c.poles = [(one["box"] as Vector2).x]
	c.z_index = -2
	return c

# 한 배전함에 여럿이 꽂힌 케이블을 벌린다. 커넥터가 서로 겹치거나 함을 붙든 쇠띠 뒤로 들어가지 않는다.
static func spread(box: CutBox) -> void:
	var all: Array = []
	for c in box.get_parent().get_children():
		if c is CutCable and c._enters(box.home):
			all.append(c)
	if all.size() < 2:
		return
	all.sort_custom(func(a: CutCable, b: CutCable) -> bool: return a.path[a.hook].x < b.path[b.hook].x)
	var at_: Array = []
	for i in all.size():
		at_.append((float(i) - float(all.size() - 1) * 0.5) * (18.0 if all.size() == 2 else 12.6))
		(all[i] as CutCable)._plug_into(box.home.x + float(at_[i]))
	box.replug(at_)

func _plug_into(x: float) -> void:
	var last: int = path.size() - 1
	path[last].x = x
	_far[last] = _far[last - 1] + path[last].distance_to(path[last - 1])
	if _body != null:
		_build()

func _ready() -> void:
	if BakedDevice.here(PAGE):
		_body = BakedDevice.blank(self, 0, "Cable")
		_glow = BakedDevice.blank(self, 0, "Flow")
		_over = BakedDevice.blank(self, 0, "Over")
		_build()
		if root:                                                     # 빛은 받침 속에서 나온다. 받침을 맨 위에 그린다
			BakedDevice.new().part("pole_end", path[0], {"turn": (path[1] - path[0]).angle() + PI * 0.5}).commit(self, 0, "Root")
	_light = Fx.canvas(self, _draw_light)

# 줄의 모양을 셈해 케이블과 빛과 고리를 모두 짓는다. 매다는 봉이 나중에 정해지는 케이블(CutDrip)은 다시 부른다.
# 케이블만 다시 지으면 처진 만큼 빛이 케이블에서 떨어져 보인다.
func _build() -> void:
	_line = _bent()
	_all = _length(_line)
	_held = _last_clamp() if clip else _knot[hook]
	var from: float = _all if outward else 0.0
	var way: float = -1.0 if outward else 1.0
	_pour(_glow, _line, from, way)
	if _flow == null:
		_flow = _glow.material.duplicate() as ShaderMaterial
		_glow.material = _flow
		_flow.set_shader_parameter("flow_col", _linear(tint, 0.42))
	_lay()

# 유리관 속을 흐르는 빛. from 은 줄의 첫 점까지 빛이 온 거리다.
static func _pour(on: MeshInstance2D, pts: PackedVector2Array, from: float, way: float) -> void:
	BakedDevice.new().aura(pts, BLOOM, from, way).ribbon("cable", pts, 0.0, {"kind": BakedDevice.Kind.FLOW, "start": from, "way": way}).into(on)

# 케이블이 지나는 길을 이 자리들(x)에서 천장에 봉으로 매단다.
func string_up(at_: Array) -> void:
	rods = at_
	strung = true
	if _body != null:
		_build()

static func _linear(c: Color, more: float) -> Vector4:
	var l: Color = c.srgb_to_linear()
	return Vector4(l.r, l.g, l.b, more)

# 화면에 그리는 줄. 꺾인 자리를 둥글리고, 봉으로 매단 토막은 봉과 봉 사이에서 조금 처지고, 배전함에는 커넥터의 길이만큼 곧게 들어가 꽂힌다.
# path 를 그대로 이으면 마지막 토막이 함에 비스듬히 닿아서, 꽂힌 것이 아니라 얹힌 것으로 보인다.
func _bent() -> PackedVector2Array:
	var last: int = path.size() - 1
	var pts: PackedVector2Array = path.duplicate()
	var tail := PackedVector2Array()
	if plugged:
		var top: Vector2 = path[last] - into * NECK
		var way: Vector2 = path[last] - path[last - 1]
		var close: bool = last >= 2 and way.length() < NEAR
		if close:
			way = path[last - 1] - path[last - 2]
		elif absf(way.x) < 40.0:                                      # 옆으로 조금 비킨 긴 줄은 비스듬히 두지 않는다. 곧게 와서 끝에서만 비켜 들어간다
			way = Vector2(0.0, way.y)
		way = way.normalized()
		var from: Vector2 = _turn_in(path[last - 2] if close else path[last - 1], path[last - 1], way, top)
		tail = _dip(from, way, top)
		tail.append(path[last] - into * 7.0)
		if close:
			pts.resize(last)
		pts[pts.size() - 1] = from
	var out := PackedVector2Array([pts[0]])
	_knot = PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var cut: float = 0.0 if i == pts.size() - 1 else minf(BEND, minf(a.distance_to(b), b.distance_to(pts[i + 1])) * 0.5)
		var to: Vector2 = b + (a - b).normalized() * cut
		if not rods.is_empty() and (i == 1 or (strung and is_equal_approx(a.y, path[0].y) and is_equal_approx(b.y, path[0].y))):
			_sag(out, a, to)
		out.append(to)
		_knot.append(_length(out))
		if cut > 0.0:
			var on: Vector2 = b + (pts[i + 1] - b).normalized() * cut
			if absf((b - a).angle_to(pts[i + 1] - b)) < 0.5:      # 거의 곧은 자리의 고리는 굽은 데의 가운데를 문다
				_knot[i] += cut + LEAD
			for k in range(1, 8):
				var u: float = float(k) / 8.0
				out.append(to.lerp(b, u).lerp(b.lerp(on, u), u))
			out.append(on)
	_turn = _length(out)
	out.append_array(tail)
	while _knot.size() < path.size():
		_knot.append(_length(out))
	return out

# 배전함으로 굽기 시작하는 자리. 마지막으로 곧게 가는 토막(p 에서 a, 쪽은 way) 위에서 고르고, 짧으면 토막을 늘린다.
# 케이블은 제 굵기의 두 배보다 급하게 굽지 않는다. 그보다 급하면 고무가 접힌 것으로 보인다.
func _turn_in(p: Vector2, a: Vector2, way: Vector2, top: Vector2) -> Vector2:
	var gap: Vector2 = top - a
	var deep: float = gap.dot(into)
	var off: float = gap.dot(way) - clampf(deep, 10.0, 40.0)
	if way.dot(into) < -0.9:                                          # 거꾸로 왔다. 커넥터의 높이까지 곧게 가서 반원으로 넘어간다
		off = -deep
	elif way.dot(into) > 0.9:                                         # 같은 쪽으로 왔다. 두 번 굽어 옆으로 비켜 들어간다
		off = deep - 2.0 * CURL * sin(acos(clampf(1.0 - absf(gap.cross(into)) / (2.0 * CURL), -1.0, 1.0))) - 2.0
	return a + way * maxf(off, 0.0 if p.is_equal_approx(a) else BEND + 4.0 - p.distance_to(a))

# from 에서 way 쪽으로 가던 케이블이 부드럽게 돌아서, 배전함에 꽂히는 쪽(into)으로 top 에 닿는다.
func _dip(from: Vector2, way: Vector2, top: Vector2) -> PackedVector2Array:
	var side: float = absf((top - from).cross(into))
	var deep: float = absf((top - from).dot(into))
	var c: float = way.dot(into)
	var h := Vector2(side, deep) * 0.552
	if absf(c) > 0.7:
		h = Vector2.ONE * (side * 0.667 if c < 0.0 else deep * 0.55)
	var out := PackedVector2Array()
	for k in range(1, 21):
		out.append(from.bezier_interpolate(from + way * h.x, top - into * h.y, top, float(k) / 20.0))
	return out

# 뜯겨도 남는 마지막 고리의 자리. 기둥에서 뻗은 팔이 배전함이나 신호등의 앞을 가로지르지 않게, 밑에서 올라오는 케이블은 함보다 아래에서,
# 위에서 내려오는 케이블은 신호등보다 위에서 붙든다.
func _last_clamp() -> float:
	if not plugged:
		return maxf(_knot[hook] - LEAD, 0.0)
	var last: int = path.size() - 1
	var d: float = maxf(_turn - LEAD, 0.0)
	var way: float = signf((_spot_on(_line, d)[1] as Vector2).y)
	var clear: float = path[last].y + (UNDER if way < 0.0 else -OVER)
	var bend: int = hook - 1 if last >= 2 and path[last].distance_to(path[last - 1]) < NEAR else hook      # 마지막으로 꺾인 점
	var first: float = _knot[bend] + BEND * 1.6 if bend > 0 else 6.0
	while d > first + 3.0 and absf((_spot_on(_line, d)[1] as Vector2).y) > 0.9 and ((_spot_on(_line, d)[0] as Vector2).y - clear) * way > 0.0:
		d -= 3.0
	return d

# 배전함의 이쪽(side)으로 이미 케이블이 지나가는가.
static func taken(host: Node, box_at: Vector2, side: float) -> bool:
	return host.get_children().any(func(c: Node) -> bool: return c is CutCable and c._enters(box_at) and signf(c.path[c.hook].x - box_at.x) == side)

# 배전함으로 갈 때 지날 쪽. 가던 쪽(side)에 다른 케이블이 있고 반대쪽이 비어 있으면 반대쪽으로 돌아간다. 같은 쪽을 함께 지나면 서로 엇갈린다.
static func lane(host: Node, box_at: Vector2, side: float) -> float:
	return -side if taken(host, box_at, side) and not taken(host, box_at, -side) else side

func _enters(box_at: Vector2) -> bool:
	var end: Vector2 = path[path.size() - 1] - box_at
	return plugged and into == Vector2.DOWN and absf(end.x) < 20.0 and absf(end.y + CutBox.SIZE.y * 0.5) < 2.0

func _sag(out: PackedVector2Array, a: Vector2, b: Vector2) -> void:
	var at: Array = [a.x]
	for x in rods:
		if (float(x) - a.x) * (float(x) - b.x) < 0.0:
			at.append(float(x))
	at.append(b.x)
	at.sort()
	if b.x < a.x:
		at.reverse()
	for i in range(1, at.size()):
		var x0: float = at[i - 1]
		var x1: float = at[i]
		var low: float = minf(6.0, absf(x1 - x0) * 0.03)
		for k in range(1, 9):
			var u: float = float(k) / 8.0
			if i == at.size() - 1 and k == 8:
				return
			out.append(Vector2(lerpf(x0, x1, u), a.y + low * 4.0 * u * (1.0 - u)))

static func _length(pts: PackedVector2Array) -> float:
	var d: float = 0.0
	for i in range(1, pts.size()):
		d += pts[i].distance_to(pts[i - 1])
	return d

# 줄에서 d 만큼 온 자리와 그 자리에서 나아가는 쪽.
static func _spot_on(pts: PackedVector2Array, d: float) -> Array:
	for i in range(1, pts.size()):
		var step: float = pts[i].distance_to(pts[i - 1])
		if d <= step or i == pts.size() - 1:
			return [pts[i - 1].lerp(pts[i], clampf(d / maxf(step, 0.001), 0.0, 1.0)), (pts[i] - pts[i - 1]).normalized()]
		d -= step
	return [pts[0], Vector2.RIGHT]

# 줄의 앞에서부터 d 까지.
static func _until(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	for i in range(1, pts.size()):
		var step: float = pts[i].distance_to(pts[i - 1])
		if d <= step:
			out.append(pts[i - 1].lerp(pts[i], d / maxf(step, 0.001)))
			return out
		out.append(pts[i])
		d -= step
	return out

# 매달려 있는 케이블과 고리를 놓는다. 뜯긴 다음에는 마지막 고리까지만 남는다.
func _lay() -> void:
	var torn: bool = not _rope.is_empty()
	var kept: float = _held if torn else _all
	var b := BakedDevice.new()
	for x in rods:
		b.column("cable_rod", Vector2(float(x), CutPole.ROOF), path[0].y - 7.0 - CutPole.ROOF)
	b.ribbon("cable", _until(_line, kept) if torn else _line, 0.0, CORE).into(_body)
	var o := BakedDevice.new()
	var busy := PackedFloat32Array([18.0 if mouth else 0.0, kept - (0.0 if torn else NECK + 4.0)])      # 띠가 고리나 커넥터와 겹치지 않게 비워 둘 자리
	for x in rods:
		o.part("cable_ring", Vector2(float(x), path[0].y))
		busy.append(absf(float(x) - path[0].x))
	var held: Array = grips.duplicate()
	if clip and not held.has(hook):
		held.append(hook)
	for i in held:
		var d: float = clampf(_held if i == hook else _knot[i] - LEAD, 6.0, maxf(kept - 3.0, 6.0))
		_clamp(o, _spot_on(_line, d))
		busy.append(d)
	_tie(o, kept, busy)
	if mouth:
		o.part("cable_socket", _line[0], {"turn": (_line[0] - _line[1]).angle()})
	if plugged and not torn:
		o.part("cable_socket", path[path.size() - 1] - into * 5.0, {"turn": into.angle()})
	o.into(_over)

# 고리 하나. 기둥 옆을 따라 오르내리는 자리면 기둥에서 뻗은 팔이고, 아니면 벽이나 바닥판에 박은 새들이다.
func _clamp(o: BakedDevice, at_: Array) -> void:
	var p: Vector2 = at_[0]
	var way: Vector2 = at_[1]
	for x in (poles if absf(way.y) > 0.9 else []):
		var off: float = p.x - float(x)
		if absf(off) < 10.0 or absf(off) > 36.0:
			continue
		var long_: float = absf(off) - 5.6                       # 기둥의 옆면에서 케이블의 가운데까지
		var full: float = 43.0
		o.slice("cable_stay", (34.0 - long_) / full, 1.0, p, {"flip": off < 0.0})
		o.part("stay_foot", Vector2(p.x - long_ * signf(off), p.y), {"flip": off < 0.0})
		return
	o.part("cable_saddle", p, {"turn": way.angle()})

# 케이블과 신호선을 함께 묶은 띠를 드문드문 놓는다.
func _tie(o: BakedDevice, kept: float, taken_: PackedFloat32Array) -> void:
	var n: int = int(absf(path[0].x + path[0].y))               # 케이블마다 다른 자리에서 시작한다
	var d: float = 24.0 + float(n % 23)
	var i: int = 1
	var done: float = 0.0
	while d < kept:
		var free: bool = absf((_spot_on(_line, d - 8.0)[1] as Vector2).angle_to(_spot_on(_line, d + 8.0)[1])) < 0.12      # 굽은 데는 묶지 않는다
		for t in taken_:
			free = free and absf(t - d) > 13.0
		if free:
			while i < _line.size() - 1 and done + _line[i].distance_to(_line[i - 1]) < d:
				done += _line[i].distance_to(_line[i - 1])
				i += 1
			var way: Vector2 = (_line[i] - _line[i - 1]).normalized()
			o.part(BANDS[n % BANDS.size()], _line[i - 1] + way * (d - done), {"turn": way.angle()})
		d += TIES[n % TIES.size()]
		n += 1

func long() -> float:
	return _far[_far.size() - 1]

# 처음에서 d 만큼 온 자리.
func at(d: float) -> Vector2:
	for i in range(1, path.size()):
		if d <= _far[i]:
			return path[i - 1].lerp(path[i], (d - _far[i - 1]) / maxf(_far[i] - _far[i - 1], 0.001))
	return path[path.size() - 1]

# 옛 VEIL 의 빛이 물러난다. 케이블은 배전함에 꽂힌 채로 있다.
func quench() -> void:
	alive = false
	_gone = 0.0

# 배전함이 뜯겨 케이블이 빠졌다. push 는 총알이 밀어낸 쪽이다.
func snap(push: float) -> void:
	alive = false
	_gone = 0.0
	var a: Vector2 = path[hook]
	var b: Vector2 = path[path.size() - 1]
	var tail: float = _all - _held if _body != null else a.distance_to(b)
	var links: int = clampi(int(tail / 9.0), 5, 16)
	_link = maxf(tail * 0.96 / float(links), 5.0)
	for i in links + 1:                                              # 뜯긴 순간의 모양은 꽂혀 있던 모양 그대로다
		var u: float = float(i) / float(links)
		var p: Vector2 = _spot_on(_line, _held + tail * u)[0] if _body != null else a.lerp(b, u)
		_rope.append(p)
		_rope_was.append(p - Vector2(push * 7.0, -3.0) * u)
	if hook > 0 and path[hook - 1].y > b.y:                          # 바닥판의 앞면을 지나온 케이블. 뜯긴 끝이 길어서 바닥에 눕는다
		_lie = path[hook - 1].y - FRONT
	if _body != null:
		_hung = _rope[0]
		_way = _spot_on(_line, _held)[1]
		_slack = tail * 0.96
		_fold_r = minf(CURL, tail * 0.13)
		_lay()
		_pour(_glow, _until(_line, _held), _all if outward else 0.0, -1.0 if outward else 1.0)
		_loose = BakedDevice.blank(self, 0, "Loose")
		_shine = BakedDevice.blank(self, 0, "Shine")
		_shine.material = _flow
		_hang()
	queue_redraw()

# VEIL 이 배전함에서 이 케이블로 제 빛을 흘려 넣는다. 빛이 반대쪽 끝에 닿을 때까지 기다린다.
# 그 뒤로 이 케이블에는 VEIL 의 빛이 흐른다. 누가 그 장치를 쥐고 있는지 케이블의 색으로도 안다.
func feed(c: Color) -> void:
	paint(c)
	fed = 0.0
	_stale = true
	await fed_through

# 케이블의 임자가 바뀌었다. 흐르던 빛이 이 색으로 바뀐다.
func paint(c: Color) -> void:
	tint = c
	if _flow != null:
		_flow.set_shader_parameter("flow_col", _linear(tint, 0.42))

# 빛이 흐르고 있는가.
func lit() -> bool:
	return alive or fed >= 0.0

# 빠진 뒤에도 매달려 있는 길이. 꽂힌 채로 있으면 전부다.
func _kept() -> float:
	if _rope.is_empty():
		return _all if _body != null else long()
	return _held if _body != null else _far[hook]

# 고리에서 빠져나온 케이블은 그 자리에서 꺾이지 않고 둥글게 넘어간다. 넘어간 만큼 그 뒤가 짧아진다.
func _bow() -> void:
	_fold = clampf(_fold + wrapf(_way.angle_to(_rope[1] - _rope[0]) - _fold, -PI, PI) * 0.35, -3.6, 3.6)
	_rope[0] = _hung + _over_to(_fold)
	_link = maxf((_slack - _fold_r * absf(_fold)) / float(_rope.size() - 1), 4.0)

# 고리에서 a 만큼 돌아 넘어간 자리.
func _over_to(a: float) -> Vector2:
	return (_way * sin(absf(a)) + Vector2(-_way.y, _way.x) * signf(a) * (1.0 - cos(a))) * _fold_r

# 흔들리는 끝을 지금 모양대로 다시 놓는다.
func _hang() -> void:
	var n: int = _rope.size()
	var out: Vector2 = _rope[n - 1] - _rope[n - 2]
	var pts := PackedVector2Array([_hung])                           # 마디를 그대로 이으면 줄이 꺾여 보인다. 마디 사이를 매끈하게 채운다
	var turns: int = ceili(absf(_fold) / 0.28)
	for k in range(1, turns + 1):
		pts.append(_hung + _over_to(_fold * float(k) / float(turns)))
	for i in range(1, n):
		var was: Vector2 = _rope[i - 2] if i > 1 else _rope[0] - _way.rotated(_fold) * _link
		for k in range(1, 5):
			pts.append(_rope[i - 1].cubic_interpolate(_rope[i], was, _rope[mini(i + 1, n - 1)], float(k) / 4.0))
	BakedDevice.new().ribbon("cable", pts, _held, CORE).part("cable_tip", _rope[n - 1], {"turn": out.angle()}).into(_loose)
	if fed >= 0.0 or _gone < 9000.0:                                 # 꺼진 다음에는 지을 것이 없다
		_pour(_shine, pts, _all - _held if outward else _held, -1.0 if outward else 1.0)

func _physics_process(delta: float) -> void:
	_run += PACE * delta
	_warm = move_toward(_warm, rush * (CALM if tint == CYAN else 1.0), WARM * delta)
	if alive:
		return
	_gone += 2600.0 * delta
	if fed >= 0.0 and fed < _kept():
		fed += FEED * delta
		if fed >= _kept():
			fed_through.emit()
	for i in range(1, _rope.size()):
		var p: Vector2 = _rope[i]
		_rope[i] += (p - _rope_was[i]) * 0.985 + Vector2(0.0, 1500.0) * delta * delta
		_rope_was[i] = p
	for i in range(1, _rope.size()):
		if _rope[i].y > _lie:                                        # 바닥에 닿은 데는 미끄러지다 멎는다
			_rope[i].y = _lie
			_rope_was[i] = Vector2(lerpf(_rope_was[i].x, _rope[i].x, 0.35), _lie)
	for n in 4:
		for i in range(1, _rope.size()):
			var d: Vector2 = _rope[i] - _rope[i - 1]
			var off: Vector2 = d.normalized() * (d.length() - _link)
			if i == 1:
				_rope[i] -= off
			else:
				_rope[i] -= off * 0.5
				_rope[i - 1] += off * 0.5
	if _loose != null:
		_bow()
	if _loose == null:
		if not _rope.is_empty():
			queue_redraw()
		return
	_stale = _stale or _gone < 9000.0 or _rope[_rope.size() - 1].distance_squared_to(_rope_was[_rope_was.size() - 1]) > 0.0004
	if _stale and absf(global_position.x + path[hook].x - Depth.eye(self).x) < 1100.0:      # 화면 밖에서는 셈만 하고 그림은 짓지 않는다
		_hang()
		_stale = false

func _process(_delta: float) -> void:
	if _flow != null:
		var edge: float = 0.0
		var span := Vector2(-1000000.0, 1000000.0)
		var kept: float = _kept()
		if fed >= 0.0 and not outward:                               # 시설에서 오는 케이블은 배전함 쪽부터 밝아진다
			if fed < kept:
				span.x = kept - fed
		elif fed >= 0.0:                                             # 배전함에서 VEIL 의 빛이 나아간다
			if fed < kept:                                           # 뜯긴 끝(_shine)은 처음부터 밝다
				span.y = _all - kept + fed
				edge = 1.0
		elif not alive and outward:                                  # 뒤를 잇는 빛이 없어 배전함 쪽부터 어두워진다
			span.x = _gone * 0.25
		elif alive and eaten > 0.0:                                  # 끝에서부터 다른 빛이 거슬러 올라왔다(FinalClose)
			span.y = _all - eaten
		elif not alive:                                              # 빛이 시설 쪽으로 물러난다
			span.y = kept - _gone
			edge = 1.0
		_flow.set_shader_parameter("flow", Vector4(fmod(_run, GAP), _warm, 1.0, edge))
		_flow.set_shader_parameter("flow_span", span)
		if alive or _gone > 2000.0:                                  # 끊긴 자리에서 튀는 빛만 따로 그린다
			return
	_light.queue_redraw()

func _strand(pts: PackedVector2Array) -> void:
	if pts.size() < 2:
		return
	draw_polyline(pts, DARK, HALF * 2.0, true)
	var up := PackedVector2Array()
	for p in pts:
		up.append(p + Vector2(-0.7, -1.5))
	draw_polyline(up, EDGE, 1.1, true)

func _draw() -> void:
	if _body != null:
		return
	if _rope.is_empty():
		_strand(path)
		return
	_strand(path.slice(0, hook + 1))
	_strand(_rope)

# 빛알 하나. to 까지 온 LONG 짜리 줄이다.
func _bead(ci: Node2D, to: float, k: float) -> void:
	var from: float = maxf(to - LONG, 0.0)
	var a: Vector2 = _spot(from)
	for i in range(1, 6):
		var d: float = lerpf(from, to, float(i) / 5.0)
		if d > long():
			return
		var b: Vector2 = _spot(d)
		var u: float = float(i) / 5.0
		Fx.thread(ci, a, b, 7.0 + 5.0 * u * k, Color(tint.r, tint.g, tint.b, (0.20 + 0.75 * u) * k), 1.6)
		a = b

# 빛이 나온 곳에서 d 만큼 흘러온 자리.
func _spot(d: float) -> Vector2:
	return at(long() - d) if outward else at(d)

func _draw_light(ci: Node2D) -> void:
	if _flow == null:
		_draw_beads(ci)
	if not _rope.is_empty() and _gone < 1900.0:         # 끊긴 끝에서 잠깐 튀는 빛
		var tip: Vector2 = _rope[_rope.size() - 1]
		var k: float = 1.0 - _gone / 1900.0
		Fx.shape(ci, FxRecipes.K_GLOW, tip, Vector2(30.0, 30.0) * (0.6 + k), Color(tint.r, tint.g, tint.b, 0.7 * k))

func _draw_beads(ci: Node2D) -> void:
	if alive or outward:
		var gap: float = lerpf(GAP, 104.0, rush)
		var d: float = fmod(_run, gap)
		var cut: float = long() - _far[hook] if not _rope.is_empty() else 0.0
		while d < long() + LONG:
			if (d - LONG > cut and d < cut + fed) if fed >= 0.0 else (alive or d - LONG > _gone * 0.25):
				_bead(ci, d, 0.62 + 0.38 * rush)
			d += gap
		if alive:
			return
	var left: float = _far[hook] - _gone
	if left > 0.0 and not outward:
		_bead(ci, left, 1.0)

# 케이블을 달리는 빛 한 덩이. 뒤로 꼬리를 끈다. ci 는 빛을 더해 그리는 노드이다(Fx.canvas).
static func comet(ci: Node2D, x: float, y: float, c: Color, k: float) -> void:
	var a := Vector2(x - 150.0, y)
	for i in range(1, 7):
		var u: float = float(i) / 6.0
		var b := Vector2(x - 150.0 * (1.0 - u), y)
		Fx.thread(ci, a, b, 6.0 + 9.0 * u, Color(c.r, c.g, c.b, (0.1 + 0.85 * u) * k), 1.8)
		a = b
	Fx.shape(ci, FxRecipes.K_GLOW, a, Vector2(64.0, 64.0) * k, Color(c.r, c.g, c.b, 0.9))
