class_name CutCable
extends Node2D

# 시설 쪽에서 설비의 접속함까지 내려오는 케이블. 속에 빛이 흐른다.
# 보라는 옛 VEIL 의 것으로 시설에서 설비로 내려온다. 그 빛이 잦아지면 곧 설비가 움직인다. 끊기면 빛은 시설 쪽으로 물러나고,
# 접속함에 꽂혀 있던 끝은 마지막 고리에 매달려 흔들린다. 하늘빛은 VEIL 의 것이다. 접속함에서 시설로 나가는 케이블(outward)이 끊기면
# 뒤를 잇는 빛이 없어 접속함 쪽부터 어두워진다.

const VIOLET: Color = Color(0.66, 0.34, 1.0)
const CYAN: Color = Color(0.42, 0.90, 1.0)
const DARK: Color = Color(0.050, 0.053, 0.064)
const EDGE: Color = Color(0.21, 0.225, 0.262)
const HALF: float = 3.4                  # 케이블의 반 굵기
const PACE: float = 560.0                # 빛이 흐르는 빠르기(px/초)
const GAP: float = 330.0                 # 한가할 때 빛알 사이의 거리
const LONG: float = 74.0                 # 빛알의 길이
const LINKS: int = 9

var path: PackedVector2Array = PackedVector2Array()      # 시설 쪽에서 접속함까지
var hook: int = 0                        # 끝이 매달리는 마지막 고리. path 의 몇 번째 점인가
var rush: float = 0.0                    # 0 이면 가끔 한 알, 1 이면 잇달아 흐른다
var tint: Color = VIOLET
var outward: bool = false                # 빛이 접속함에서 시설 쪽으로 나간다
var alive: bool = true
var _far: PackedFloat32Array = PackedFloat32Array()      # 점마다 처음부터 잰 거리
var _run: float = 0.0                    # 흐른 거리
var _gone: float = 0.0                   # 끊긴 뒤 빛이 물러난 거리
var _light: Node2D = null
var _rope: PackedVector2Array = PackedVector2Array()     # 끊긴 끝. 매달려 흔들린다
var _rope_was: PackedVector2Array = PackedVector2Array()
var _link: float = 0.0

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

func _ready() -> void:
	_light = Fx.canvas(self, _draw_light)

func long() -> float:
	return _far[_far.size() - 1]

# 처음에서 d 만큼 온 자리.
func at(d: float) -> Vector2:
	for i in range(1, path.size()):
		if d <= _far[i]:
			return path[i - 1].lerp(path[i], (d - _far[i - 1]) / maxf(_far[i] - _far[i - 1], 0.001))
	return path[path.size() - 1]

# 접속함이 뜯겨 케이블이 빠졌다. push 는 총알이 밀어낸 쪽이다.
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
	queue_redraw()

func _physics_process(delta: float) -> void:
	_run += PACE * (1.0 + rush * 0.9) * delta
	if alive:
		return
	_gone += 2600.0 * delta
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
	queue_redraw()

func _process(_delta: float) -> void:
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
	if alive:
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
	if alive or outward:
		var gap: float = lerpf(GAP, 104.0, rush)
		var d: float = fmod(_run, gap)
		while d < long() + LONG:
			if alive or d - LONG > _gone * 0.25:
				_bead(ci, d, 0.62 + 0.38 * rush)
			d += gap
		if alive:
			return
	var left: float = _far[hook] - _gone
	if left > 0.0 and not outward:
		_bead(ci, left, 1.0)
	if _gone < 1900.0:                   # 끊긴 끝에서 잠깐 튀는 빛
		var tip: Vector2 = _rope[_rope.size() - 1]
		var k: float = (1.0 - _gone / 1900.0) * (0.55 + 0.45 * sin(_gone * 0.045))
		Fx.shape(ci, FxRecipes.K_GLOW, tip, Vector2(30.0, 30.0) * (0.6 + k), Color(tint.r, tint.g, tint.b, 0.7 * k))
