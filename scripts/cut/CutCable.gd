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
const LINKS: int = 9
const PAGE: String = "link"              # 구운 그림이 든 판
const BEND: float = 15.0                 # 굽은 자리의 반지름. 그림에서만 둥글리고 path 는 그대로 둔다
const BLOOM: float = 17.0                # 빛이 케이블 밖으로 번지는 거리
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
var rods: Array = []                     # 천장에서 봉으로 매단 자리의 x. 케이블 받침이 방의 그림에 없는 방에서만 채운다
var strung: bool = false                 # 첫 토막뿐 아니라 같은 높이로 이어지는 토막도 모두 봉에 매달려 있는가(CutDrip)
var grips: Array = []                    # 벽이나 기둥에 고리로 붙든 자리. path 의 몇 번째 점인가
var root: bool = false                   # 첫 점이 방 안에 있는 케이블. 보나 벽에 볼트로 박은 받침에서 나온다. 받침이 없으면 허공에서 시작한 것처럼 보인다(2026-12-31 사용자 지적)
var clip: bool = true                    # 마지막 고리를 이 케이블이 그리는가. 고리가 팔에 달린 배전함(CutRelay)에서는 끈다
var _body: MeshInstance2D = null         # 구운 케이블. 없으면 선으로 그린다
var _loose: MeshInstance2D = null        # 끊겨서 흔들리는 끝
var _flow: ShaderMaterial = null         # 속을 흐르는 빛. 케이블마다 빛의 자리가 달라 재질을 따로 갖는다
var _all: float = 0.0                    # 둥글린 줄의 길이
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

# 배전함에서 멀리 있는 장치로 나가는 케이블. 방 자료의 "feed" 는 장치에서 시작해 배전함 쪽으로 적는다(CutRoom 의 머리말).
static func out(one: Dictionary) -> CutCable:
	var pts: Array = (one["feed"] as Array).duplicate()
	pts.append((one["box"] as Vector2) + Vector2(0.0, -CutBox.SIZE.y * 0.5))
	var c: CutCable = of(pts, pts.size() - 2)
	c.outward = true
	c.grips = one.get("grips", [])
	c.root = str(one.get("root", "")) == "plate"
	c.z_index = -2
	return c

func _ready() -> void:
	if BakedDevice.here(PAGE):
		_body = BakedDevice.blank(self, 0, "Cable")
		_lay()
		var pts: PackedVector2Array = _bent(path)
		var from: float = _all if outward else 0.0
		var way: float = -1.0 if outward else 1.0
		var n: MeshInstance2D = BakedDevice.new().aura(pts, BLOOM, from, way) \
			.ribbon("cable", pts, 0.0, {"kind": BakedDevice.Kind.FLOW, "start": from, "way": way}).commit(self, 0, "Flow")
		_flow = n.material.duplicate() as ShaderMaterial
		_flow.set_shader_parameter("flow_col", _linear(tint, 0.42))
		n.material = _flow
		if root:                                                     # 빛은 받침 속에서 나온다. 받침을 맨 위에 그린다
			BakedDevice.new().part("pole_end", path[0], {"turn": (path[1] - path[0]).angle() + PI * 0.5}).commit(self, 0, "Root")
	_light = Fx.canvas(self, _draw_light)

static func _linear(c: Color, more: float) -> Vector4:
	var l: Color = c.srgb_to_linear()
	return Vector4(l.r, l.g, l.b, more)

# 꺾인 자리를 둥글린 줄. 봉으로 매단 토막은 봉과 봉 사이에서 조금 처진다.
func _bent(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var last: bool = i == pts.size() - 1
		var cut: float = 0.0 if last else minf(BEND, minf(a.distance_to(b), b.distance_to(pts[i + 1])) * 0.5)
		var to: Vector2 = b + (a - b).normalized() * cut
		if not rods.is_empty() and (i == 1 or (strung and is_equal_approx(a.y, path[0].y) and is_equal_approx(b.y, path[0].y))):
			_sag(out, a, to)
		out.append(to)
		if not last:
			var on: Vector2 = b + (pts[i + 1] - b).normalized() * cut
			for k in range(1, 6):
				var u: float = float(k) / 6.0
				out.append(to.lerp(b, u).lerp(b.lerp(on, u), u))
			out.append(on)
	return out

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

# 매달려 있는 케이블과 고리를 놓는다. 끊긴 다음에는 마지막 고리까지만 남는다.
func _lay() -> void:
	_all = _length(_bent(path))
	var pts: PackedVector2Array = _bent(path if alive else path.slice(0, hook + 1))
	_held = _length(_bent(path.slice(0, hook + 1)))
	var b := BakedDevice.new()
	for x in rods:
		b.column("cable_rod", Vector2(float(x), CutPole.ROOF), path[0].y - 7.0 - CutPole.ROOF)
	b.ribbon("cable", pts, 0.0, CORE)
	for x in rods:
		b.part("cable_ring", Vector2(float(x), path[0].y))
	for i in (grips + [hook] if clip else grips):
		b.part("cable_ring", path[i], {"turn": (path[maxi(i, 1)] - path[maxi(i, 1) - 1]).angle() + PI})
	b.into(_body)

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
	_link = maxf(a.distance_to(b) * 0.94 / float(LINKS), 6.0)
	for i in LINKS + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(LINKS))
		_rope.append(p)
		_rope_was.append(p - Vector2(push * 7.0, -3.0) * float(i) / float(LINKS))
	if _body != null:
		_lay()
		_loose = BakedDevice.blank(self, 0, "Loose")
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

# 흔들리는 끝을 지금 모양대로 다시 놓는다.
func _hang() -> void:
	var n: int = _rope.size()
	var out: Vector2 = _rope[n - 1] - _rope[n - 2]
	var core: Dictionary = CORE if fed < 0.0 else {"own": Color(tint.r * 0.62, tint.g * 0.62, tint.b * 0.62)}
	BakedDevice.new().ribbon("cable", _rope, _held, core).part("cable_tip", _rope[n - 1], {"turn": out.angle(), "own": core["own"]}).into(_loose)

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
	for n in 4:
		for i in range(1, _rope.size()):
			var d: Vector2 = _rope[i] - _rope[i - 1]
			var off: Vector2 = d.normalized() * (d.length() - _link)
			if i == 1:
				_rope[i] -= off
			else:
				_rope[i] -= off * 0.5
				_rope[i - 1] += off * 0.5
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
			span.x = _all - kept
			if fed < kept:
				span.y = span.x + fed
				edge = 1.0
		elif not alive and outward:                                  # 뒤를 잇는 빛이 없어 배전함 쪽부터 어두워진다
			span.x = maxf(_all - kept, _gone * 0.25)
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
