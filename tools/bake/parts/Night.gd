extends RefCounted

# 밤하늘과 먼 풍경. 시차 par 를 적어 부르면 함수가 알아서 하늘 자리("sky")나 먼 자리("far")에 짓는다. 0.95 를 넘는 것은 하늘과 한 장에 담긴다.
# 방 파일의 zones() 에는 Night.zones() 를 더해 둔다.
#
# 자리는 모두 화면 좌표로 적는다. 카메라가 방의 왼쪽 끝(x 640)에서 바닥에 서 있을 때 보이는 자리의 월드 좌표이고, 시차 par 인 것은 카메라가 1px 갈 때 (1 - par) px 만 흐른다.
# 높이는 늘 바닥을 기준으로 맞는다. 지평선은 바닥 - 130, 땅에 선 먼 것의 밑동은 바닥 + 40 이다(바닥이 600 이면 470 과 640).
# 위아래로 긴 방은 카메라가 오르는 동안 먼 것의 밑이 드러난다. 시차 0.90 의 도시는 밑동을 바닥 + 130 으로 내리고, 그 뒤에 0.98 의 도시를 한 겹 더 둔다.
# 시차마다 정해진 깊이 z_of(par) 에 물건을 놓으므로 원근이 그림과 맞는다. 그래서 여기의 크기는 모두 화면에 보이는 px 이다.
#
# 먼 것은 빛을 추적하지 않는다. 재질 M.FAR 이 하늘빛을 식으로 셈하고, 멀수록 그 높이의 공기 색(하늘과 같은 식)으로 바래게 한다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")

const SODIUM: Color = Color(1.0, 0.479, 0.133)          # 나트륨 등의 유리(#ffb866)
const MOON: Color = Color(0.52, 0.76, 1.0)              # 달빛이 비추는 색. 유리나 달 자체보다 물이 빠져 있다
const HAZE: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.5, 0.10), Vector2(0.62, 0.20), Vector2(0.78, 0.42), Vector2(0.90, 0.60), Vector2(0.96, 0.80), Vector2(1.0, 0.95)]      # 시차와 공기에 묻히는 정도(art_direction 1.5)

const GHOST: int = 1 << 19      # 눈에만 보이고 빛에는 없는 것

var k: RefCounted = null
var eye_d: float = Kit.EYE_D
var drop: float = 0.0           # 바닥이 600 이 아닌 방에서 화면 좌표를 그림 좌표로 옮기는 몫
var horizon: float = 470.0
var _was: Array = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

# ground 는 그 방의 바닥 높이다.
func _init(kit: RefCounted, ground: float = 600.0) -> void:
	k = kit
	drop = 600.0 - ground
	horizon = ground - 130.0
	rng.seed = 7331

# 하늘과 먼 풍경을 굽는 자리 둘. 방 파일의 zones() 에 merged 로 더한다.
# 멀리 있는 것은 도구가 0.4 배까지 줄여 구우므로, 창 하나가 2px 인 도시가 뭉개지지 않게 배율을 그만큼 크게 적는다.
static func zones() -> Dictionary:
	return {
		"sky": {"scale": 2.5, "spp": 16, "fog": 0.0, "fog_lights": 0, "clean": [], "far": 110000.0, "together": 1.0},
		"far": {"scale": 3.75, "spp": 16, "fog": 0.0, "fog_lights": 0, "clean": [], "far": 26000.0, "together": 0.05},
	}

# 시차 par 의 자리를 연다. _done 으로 닫는다.
func _far(par: float) -> void:
	_was.append([k.zone, k.kind])
	k.zone = "sky" if par > 0.95 else "far"
	k.kind = GHOST

func _done() -> void:
	var e: Array = _was.pop_back()
	k.zone = e[0]
	k.kind = e[1]

# ── 자리 ── ─────────────────────────────────────────────

func z_of(par: float) -> float:
	return eye_d - eye_d / (1.0 - par)

# 화면 좌표 (x, y) 에 보이는, 깊이 z 의 점
func at(x: float, y: float, z: float) -> Vector3:
	var f: float = (eye_d - z) / eye_d
	return Vector3(Kit.REST.x + (x - Kit.REST.x) * f, Kit.REST.y + (y + (1.0 - 1.0 / f) * drop - Kit.REST.y) * f, z)

func haze_of(par: float) -> float:
	for i in HAZE.size() - 1:
		if par <= HAZE[i + 1].x:
			return lerpf(HAZE[i].y, HAZE[i + 1].y, inverse_lerp(HAZE[i].x, HAZE[i + 1].x, par))
	return HAZE[-1].y

# 화면 좌표의 네모(밑변의 가운데 x, 밑변 y, 너비, 높이)를 깊이 z 에 세운 상자
func _box(x: float, y: float, w: float, h: float, z: float, d: float, tint: Color, a: Vector4, b: Vector4, seed_: int = -1) -> void:
	var f: float = (eye_d - z) / eye_d
	var c: Vector3 = at(x, y - h * 0.5, z)
	k.put(Kit.S.BOX, c - Vector3(0.0, 0.0, d * f * 0.5), Vector3(w * f * 0.5, h * f * 0.5, d * f * 0.5), Kit.M.FAR,
		{"tint": tint, "a": Vector4(a.x * f, a.y * f, a.z, a.w), "b": b, "r": 0.1, "seed": seed_ if seed_ >= 0 else rng.randi() & 1023})

func _shape(shape: int, x: float, y: float, z: float, half: Vector3, tint: Color, a: Vector4, b: Vector4, rot: Vector3 = Vector3.ZERO) -> void:
	var f: float = (eye_d - z) / eye_d
	k.put(shape, at(x, y, z), half * f, Kit.M.FAR, {"tint": tint, "a": a, "b": b, "rot": rot, "r": 0.1, "seed": rng.randi() & 1023})

# 두 점(화면 좌표)을 잇는 가는 재료. 화면에서 2px 보다 가늘면 자글거리므로 w 는 2 이상으로 적는다.
func _line(x0: float, y0: float, x1: float, y1: float, z: float, w: float, tint: Color, b: Vector4) -> void:
	var f: float = (eye_d - z) / eye_d
	k.bar(Kit.S.BOX, at(x0, y0, z), at(x1, y1, z), w * 0.5 * f, w * 0.5 * f, Kit.M.FAR, {"tint": tint, "b": b, "r": 0.1, "seed": rng.randi() & 1023})

# 먼 데의 등 하나. 화면에서 2~3px 짜리 점이다.
func spark(x: float, y: float, z: float, r: float = 1.2, power: float = 0.35, col: Color = SODIUM) -> void:
	var f: float = (eye_d - z) / eye_d
	k.put(Kit.S.BALL, at(x, y, z + 4.0 * f), Vector3(r, r, r) * f, Kit.M.GLOW, {"tint": col, "b": Vector4(power, 0.0, 0.0, 0.0)})

# 공기에 묻히는 정도를 재질의 b 로. foot 은 밑동의 화면 높이, mist 는 밑동에서 안개가 덮는 높이(px)다.
func _air(par: float, foot: float, o: Dictionary) -> Vector4:
	return Vector4(float(o.get("haze", haze_of(par))), 0.8, float(o.get("mist", 70.0)), foot + par * drop)

# 무리를 지어 오르내리는 값(0~1)
func _swell(x: float, seed_: float) -> float:
	var v: float = 0.0
	for e in [[0.0061, 0.55], [0.0142, 0.30], [0.031, 0.15]]:
		v += sin(x * float(e[0]) * TAU * 0.5 + seed_ * (1.7 + float(e[0]) * 100.0)) * float(e[1])
	return clampf(v * 0.62 + 0.5, 0.0, 1.0)

# ── 하늘 ──────────────────────────────────────────────────

# 하늘 한 장. 맨 뒤 층에 한 번만 부른다. 먼 풍경의 공기 색도 여기서 정해지므로 먼 층을 짓기 전에 부른다.
# o: top, low(지평선 가까이의 공기), glow(도시가 올려 비추는 빛) 색, reach(그 빛이 번지는 높이), horizon(지평선의 화면 높이), clouds(0~1),
#    moon: Vector4(x, y, 반지름, 밝기). 밝기 0.19 가 화면의 180 쯤이다. x0, x1, y0, y1 은 덮을 범위(화면 좌표)
func sky(o: Dictionary = {}) -> void:
	var top: Color = o.get("top", Color(0.0033, 0.0056, 0.0091))
	var low: Color = o.get("low", Color(0.0104, 0.0156, 0.0220))
	var glow: Color = o.get("glow", Color(0.0172, 0.0084, 0.0029))
	horizon = float(o.get("horizon", horizon))
	k.sky[0] = Vector4(top.r, top.g, top.b, float(o.get("clouds", 0.55)))
	k.sky[1] = Vector4(low.r, low.g, low.b, horizon + 0.98 * drop)
	k.sky[2] = Vector4(glow.r, glow.g, glow.b, float(o.get("reach", 95.0)))
	k.sky[3] = (o.get("moon", Vector4.ZERO) as Vector4) + Vector4(0.0, 0.98 * drop, 0.0, 0.0)
	var z: float = z_of(0.98)
	var a: Vector3 = at(float(o.get("x0", -300.0)), float(o.get("y0", horizon - 870.0)), z)
	var b: Vector3 = at(float(o.get("x1", 1700.0)), float(o.get("y1", horizon + 430.0)), z)
	_far(0.98)
	k.block(Vector3(a.x, a.y, z - 400.0), Vector3(b.x, b.y, z), Kit.M.SKY, {"r": 0.1, "seed": int(o.get("seed", 5))})
	_done()

# 하늘의 그 높이에서 공기의 색(gl/matter_street.comp 의 night_air 와 같은 식)
func air(y: float) -> Color:
	var up: float = maxf(horizon - y, 0.0)
	var t: float = exp(-up / 210.0)
	var g: float = exp(-up / k.sky[2].w)
	return Color(lerpf(k.sky[0].x, k.sky[1].x, t) + k.sky[2].x * g, lerpf(k.sky[0].y, k.sky[1].y, t) + k.sky[2].y * g, lerpf(k.sky[0].z, k.sky[1].z, t) + k.sky[2].z * g)

# 물과 젖은 길과 유리에 비치는 하늘. 눈에는 안 보이고 비친 상에만 나타나며, 그림자를 만들지도 벽을 밝히지도 않는다.
# z 는 방의 가장 뒤쪽보다 먼 깊이, foot 은 그 아래 끝의 월드 y 다. gain 은 비친 상의 밝기, sparks 는 멀리 켜진 등의 개수다.
func mirror(x0: float, x1: float, foot: float, z: float, gain: float = 1.0, sparks: int = 9) -> void:
	_was.append([k.zone, k.kind])
	k.kind = Kit.LENS
	k.unseen()
	var steps: Array[float] = [0.0, 60.0, 140.0, 260.0, 460.0, 900.0]
	for i in steps.size() - 1:
		var c: Color = air(horizon - (steps[i] + steps[i + 1]) * 0.5)
		k.block(Vector3(x0, foot - steps[i + 1] * 2.0, z - 4.0), Vector3(x1, foot - steps[i] * 2.0, z), Kit.M.GLOW, {"tint": c, "b": Vector4(gain, 0.0, 0.0, 0.0)})
	for i in sparks:
		var x: float = lerpf(x0, x1, (float(i) + rng.randf_range(0.1, 0.9)) / float(sparks))
		var y: float = foot - rng.randf_range(20.0, 210.0)
		var w: float = rng.randf_range(3.0, 9.0)
		k.block(Vector3(x - w, y - 7.0, z), Vector3(x + w, y + 7.0, z + 2.0), Kit.M.GLOW, {"tint": SODIUM, "b": Vector4(rng.randf_range(0.6, 2.4) * gain, 0.0, 0.0, 0.0)})
	k.unfold()
	_done()

# 달빛. 거의 나란한 빛이라 그림자가 또렷하다. from 은 빛이 오는 쪽, e 는 aim 이 곧장 받는 세기다(반사율 0.3 인 벽이 화면에서 회색 40쯤이 되는 값이 0.18).
func moonlight(aim: Vector3, from: Vector3, e: float, group: int, col: Color = MOON, reach: float = 40.0) -> void:
	var d: Vector3 = from.normalized()
	var u: Vector3 = Vector3.UP.cross(d).normalized()
	var v: Vector3 = d.cross(u).normalized()
	const FAR: float = 3400.0
	const HALF: float = 60.0
	k.rect_light(aim + d * FAR, u * HALF, v * HALF, -d, col, e * FAR * FAR / (4.0 * HALF * HALF), reach, reach + 14.0, group)

# ── 도시 ──────────────────────────────────────────────────

# 도시의 윤곽 한 층. x0~x1 과 foot(밑동)은 화면 좌표, low~high 는 건물의 높이(px)다.
# o: lit(켜진 창의 비율. 0.10), power(창의 밝기. 0.16), haze, mist, seed, big(건물 너비의 배율), kinds(쓸 건물의 종류), gap(빈 터가 날 확률)
# 창은 고르게 켜지지 않는다. 층마다 꺼진 층과 복도등만 켠 층과 밤새 도는 층이 있고, 어떤 건물은 통째로 꺼져 있다.
func city(x0: float, x1: float, foot: float, low: float, high: float, par: float, o: Dictionary = {}) -> void:
	rng.seed = int(o.get("seed", 100)) * 7919 + 17
	_far(par)
	var b: Vector4 = _air(par, foot, o)
	var big: float = float(o.get("big", 1.0))
	var kinds: Array = o.get("kinds", [0, 1, 1, 2, 2, 3])
	# 뒷줄은 더 높고 더 바래 있다. 앞줄 사이의 틈으로 보인다.
	for row in 2:
		var x: float = x0 - rng.randf_range(0.0, 60.0)
		var back: Vector4 = b
		if row == 0:
			back.x = minf(1.0, b.x + 0.16)
		var z: float = z_of(par) - (260.0 if row == 0 else 0.0) / (1.0 - par)
		while x < x1:
			var t: float = _swell(x + float(row) * 311.0, float(o.get("seed", 100)))
			var kind: int = int(kinds[rng.randi() % kinds.size()])
			var w: float = big * (rng.randf_range(62.0, 118.0) if kind == 0 else (rng.randf_range(30.0, 52.0) if kind == 1 else rng.randf_range(34.0, 74.0)))
			var h: float = lerpf(low, high, pow(t, 1.4)) * rng.randf_range(0.72, 1.12) * (1.12 if row == 0 else 0.84)
			if kind == 2:
				h = minf(h, low * rng.randf_range(0.8, 1.5))
			if rng.randf() > float(o.get("gap", 0.12)):
				_house(x + w * 0.5, foot, w, h, z, kind, big, back, float(o.get("lit", 0.10)), float(o.get("power", 0.16)))
			x += w * rng.randf_range(0.80, 1.04) + (rng.randf_range(10.0, 46.0) * big if rng.randf() < 0.24 else 0.0)
	_done()

# 건물 한 채. 0 넓은 아파트, 1 사무실 탑, 2 낮은 건물, 3 위로 갈수록 물러난 오래된 건물
func _house(x: float, foot: float, w: float, h: float, z: float, kind: int, big: float, b: Vector4, lit: float, power: float) -> void:
	var g: float = rng.randf_range(0.10, 0.26)
	var warm: float = rng.randf_range(-0.10, 0.14)
	var tint := Color(g * (1.0 + warm), g, g * (1.0 - warm * 0.8))
	var some: float = 0.0 if rng.randf() < 0.22 else lit * rng.randf_range(0.4, 1.7)      # 다섯에 하나는 통째로 꺼져 있다
	var cell: Vector2 = [Vector2(5.6, 7.0), Vector2(4.6, 6.2), Vector2(7.4, 8.6), Vector2(6.0, 8.0)][kind] * big * rng.randf_range(0.92, 1.10)
	var win := Vector4(cell.x, cell.y, some, power * rng.randf_range(0.7, 1.25))
	var no := Vector4.ZERO
	var y: float = foot - h
	var d: float = w * rng.randf_range(0.35, 0.8)
	match kind:
		0:      # 아파트. 옥상에 승강기 기계실이 두셋 솟고 물탱크가 있다
			_box(x, foot, w, h, z, d, tint, win, b)
			_box(x, y, w * 1.015, 2.2 * big, z + 2.0, d, tint * 0.8, no, b)
			var n: int = 1 + int(w / (46.0 * big))
			for i in n:
				var rx: float = x - w * 0.5 + w * (float(i) + rng.randf_range(0.3, 0.7)) / float(n)
				_box(rx, y, rng.randf_range(9.0, 14.0) * big, rng.randf_range(6.0, 10.0) * big, z - 20.0, 9.0 * big, tint * 0.9, no, b)
				if rng.randf() < 0.5:
					_line(rx + 2.0 * big, y - 8.0 * big, rx + 2.0 * big, y - rng.randf_range(15.0, 24.0) * big, z, 2.0, tint * 0.5, b)
		1:      # 사무실 탑. 꼭대기는 창이 없는 기계층이고 안으로 물러나 있다
			_box(x, foot, w, h, z, d, tint, win, b)
			var up: float = rng.randf_range(8.0, 18.0) * big
			_box(x + rng.randf_range(-0.08, 0.08) * w, y, w * rng.randf_range(0.55, 0.85), up, z - 30.0, d * 0.7, tint * 0.85, no, b)
			if rng.randf() < 0.6:
				var m: float = x + rng.randf_range(-0.2, 0.2) * w
				_line(m, y - up, m, y - up - rng.randf_range(16.0, 40.0) * big, z - 20.0, 2.2, tint * 0.5, b)
		2:      # 낮은 건물. 물탱크와 실외기가 늘어서 있다
			_box(x, foot, w, h, z, d, tint, win, b)
			_box(x + rng.randf_range(-0.28, 0.28) * w, y, rng.randf_range(10.0, 18.0) * big, rng.randf_range(8.0, 13.0) * big, z - 10.0, 12.0 * big, tint * 1.05, no, b)
			if rng.randf() < 0.6:
				var r: float = rng.randf_range(4.0, 7.0) * big
				var rx: float = x + rng.randf_range(-0.32, 0.32) * w
				_shape(Kit.S.CYL, rx, y - r * 1.4, z, Vector3(r, r * 0.95, r), tint * 0.7, no, b)
				for s in [-0.7, 0.7]:
					_line(rx + r * float(s), y, rx + r * float(s), y - r * 0.6, z, 2.0, tint * 0.4, b)
		3:      # 두세 번 물러난 건물
			var hh: float = h
			var ww: float = w
			for i in 3:
				var part: float = hh * (1.0 if i == 2 else rng.randf_range(0.45, 0.68))
				_box(x, foot - (h - hh), ww, part, z - float(i) * 24.0, d, tint * (1.0 + 0.05 * float(i)), win, b)
				hh -= part
				ww *= rng.randf_range(0.58, 0.80)
				if hh < 8.0:
					break

# 멀리 이어진 산등성이. 도시의 맨 뒤에 깔면 낮은 하늘이 비지 않는다.
func ridge(x0: float, x1: float, foot: float, high: float, par: float, o: Dictionary = {}) -> void:
	rng.seed = int(o.get("seed", 300)) * 7919 + 5
	_far(par)
	var b: Vector4 = _air(par, foot, {"haze": float(o.get("haze", haze_of(par) + 0.12)), "mist": float(o.get("mist", 40.0))})
	var x: float = x0 - 120.0
	while x < x1 + 120.0:
		var w: float = rng.randf_range(150.0, 330.0)
		var h: float = high * rng.randf_range(0.45, 1.0)
		_shape(Kit.S.BALL, x, foot + h * 0.35, z_of(par) - rng.randf_range(0.0, 200.0) / (1.0 - par), Vector3(w, h * 1.35, 40.0), Color(0.050, 0.060, 0.048), Vector4.ZERO, b)
		x += w * rng.randf_range(0.42, 0.85)
	_done()

# 나무숲의 윤곽. high 는 가장 큰 나무의 키(px). o: pines(뾰족한 바늘잎나무의 비율 0.25), seed, haze, mist
# 두 줄로 심는다. 뒷줄은 더 높고 더 바래 있어서 앞줄 사이의 틈을 메운다. 땅의 뒤끝에 아래 100px 쯤이 가리므로 high 는 그만큼 크게 준다.
func trees(x0: float, x1: float, foot: float, high: float, par: float, o: Dictionary = {}) -> void:
	rng.seed = int(o.get("seed", 500)) * 7919 + 3
	_far(par)
	var pines: float = float(o.get("pines", 0.25))
	for row in 2:
		var b: Vector4 = _air(par, foot, o)
		if row == 0:
			b.x = minf(1.0, b.x + 0.14)
		var deep: float = z_of(par) - (150.0 if row == 0 else 0.0) / (1.0 - par)
		var x: float = x0 - rng.randf_range(10.0, 40.0)
		while x < x1 + 20.0:
			var t: float = _swell(x + float(row) * 173.0, float(o.get("seed", 500)))
			var h: float = high * lerpf(0.52, 1.0, t) * rng.randf_range(0.74, 1.06) * (1.0 if row == 0 else 0.84)
			var z: float = deep - rng.randf_range(0.0, 80.0) / (1.0 - par)
			var tint := Color(0.034, 0.042, 0.026) * rng.randf_range(0.7, 1.25)
			if rng.randf() < pines:
				_pine(x, foot, h, z, tint, b)
				x += h * rng.randf_range(0.10, 0.27)
			else:
				_broadleaf(x, foot, h, z, tint, b)
				x += h * rng.randf_range(0.24, 0.56)
	var low: Vector4 = _air(par, foot, o)
	var bx: float = x0 - 20.0
	while bx < x1 + 20.0:      # 나무 밑의 덤불. 줄기 사이로 땅끝이 비치지 않게 막는다
		var r: float = high * rng.randf_range(0.17, 0.28)
		var bz: float = z_of(par) - 20.0 / (1.0 - par)
		var bf: float = (eye_d - bz) / eye_d
		_shape(Kit.S.BUSH, bx, foot - high * 0.34 + r * 0.4, bz, Vector3(r * 1.4, r, r), Color(0.030, 0.037, 0.024), Vector4(r * 0.30 * bf, r * 0.20 * bf, 0.2, 0.0), low)
		_shape(Kit.S.BOX, bx, foot - high * 0.15, bz, Vector3(r * 1.3, high * 0.17, r * 0.3), Color(0.026, 0.032, 0.021), Vector4.ZERO, low)
		bx += r * rng.randf_range(1.1, 1.9)
	_done()

# 바늘잎나무. 처진 가지가 층층이 겹쳐 가장자리가 들쭉날쭉하고 위로 갈수록 좁아진다. 매끈한 원뿔로 만들면 교회의 첨탑처럼 보인다.
func _pine(x: float, foot: float, h: float, z: float, tint: Color, b: Vector4) -> void:
	var f: float = (eye_d - z) / eye_d
	var lean: float = rng.randf_range(-0.03, 0.03) * h
	var n: int = clampi(int(h / 20.0), 6, 11)
	for i in n:
		var u: float = float(i) / float(n)
		var w: float = maxf(h * 0.185 * pow(1.02 - u, 0.85) * rng.randf_range(0.78, 1.22), 4.0)
		var high: float = h * 0.62 / float(n)
		_shape(Kit.S.BUSH, x + lean * u + rng.randf_range(-0.10, 0.10) * w, foot - h * (0.20 + 0.76 * u), z + rng.randf_range(-6.0, 6.0) * f, Vector3(w, high, w), tint * rng.randf_range(0.85, 1.15), Vector4(maxf(4.0, w * 0.34) * f, maxf(2.4, w * 0.26) * f, 0.25, 0.0), b)
	_shape(Kit.S.CONE, x + lean, foot - h * 0.985, z, Vector3(h * 0.022, h * 0.055, h * 0.022), tint, Vector4(0.4, h * 0.022, 0.0, 0.0) * f, b)
	_line(x, foot, x, foot - h * 0.4, z, maxf(2.0, h * 0.028), tint * 0.6, b)

# 넓은잎나무. 잎 덩이 몇이 뭉게뭉게 겹친다.
func _broadleaf(x: float, foot: float, h: float, z: float, tint: Color, b: Vector4) -> void:
	var f: float = (eye_d - z) / eye_d
	for i in 6:
		var a: float = rng.randf() * TAU
		var r: float = h * rng.randf_range(0.15, 0.27)
		_shape(Kit.S.BUSH, x + cos(a) * h * 0.21, foot - h * 0.62 + sin(a) * h * 0.21, z, Vector3(r * 1.1, r, r), tint * rng.randf_range(0.85, 1.15), Vector4(maxf(3.0, r * 0.32) * f, maxf(2.0, r * 0.2) * f, 0.2, 0.0), b)
	_line(x, foot, x, foot - h * 0.5, z, maxf(2.0, h * 0.045), tint * 0.6, b)

# ── 먼 공장 ───────────────────────────────────────────────

# 저장 탱크. 지붕이 완만한 원뿔이고, 벽 위쪽에 바람을 버티는 테가 있고, 나선 계단이 벽을 감아 오른다.
func tank(x: float, foot: float, r: float, h: float, par: float, o: Dictionary = {}) -> void:
	_far(par)
	var b: Vector4 = o.get("b", _air(par, foot, o))
	var z: float = float(o.get("z", z_of(par)))
	var f: float = (eye_d - z) / eye_d
	var tint: Color = o.get("tint", Color(0.23, 0.235, 0.225))
	var no := Vector4.ZERO
	_shape(Kit.S.CYL, x, foot - h * 0.5, z, Vector3(r, h * 0.5, r), tint, no, b)
	_shape(Kit.S.CONE, x, foot - h - r * 0.09, z, Vector3(r, r * 0.09, r), tint * 0.92, Vector4(r * 0.10, r, 0.0, 0.0) * f, b)
	for y in [h * 0.90, h * 0.995]:
		_shape(Kit.S.CYL, x, foot - float(y), z, Vector3(r + 1.4, 1.1, r + 1.4), tint * 0.72, no, b)
	# 벽을 감아 오르는 계단. 앞쪽 반 바퀴만 보인다.
	var n: int = maxi(6, int(r / 3.4))
	for i in n:
		var t: float = (float(i) + 0.5) / float(n)
		var a: float = lerpf(-1.15, 1.25, t)
		var y: float = foot - h * t
		k.put(Kit.S.BOX, at(x, y, z) + Vector3(sin(a) * (r + 1.2), 0.0, cos(a) * (r + 1.2)) * f, Vector3(r * 2.5 / float(n) * 0.5, 1.1, 1.3) * f, Kit.M.FAR,
			{"rot": Vector3(0.0, rad_to_deg(a), rad_to_deg(atan2(h, r * 2.4))), "tint": tint * 0.45, "b": b, "r": 0.1})
	# 지붕 둘레의 난간. 2px 짜리 관 하나로 보인다
	_shape(Kit.S.TUBE, x, foot - h - 5.0, z, Vector3(r, 1.0, r), tint * 0.5, Vector4(1.6, 0.0, 0.0, 0.0) * f, b)
	_done()

# 굴뚝. 위로 갈수록 가늘고, 테와 점검대가 있다.
func chimney(x: float, foot: float, r: float, h: float, par: float, o: Dictionary = {}) -> void:
	_far(par)
	var b: Vector4 = o.get("b", _air(par, foot, o))
	var z: float = float(o.get("z", z_of(par)))
	var f: float = (eye_d - z) / eye_d
	var tint: Color = o.get("tint", Color(0.21, 0.195, 0.18))
	_shape(Kit.S.CONE, x, foot - h * 0.5, z, Vector3(r, h * 0.5, r), tint, Vector4(r * 0.62, r, 0.0, 0.0) * f, b)
	_shape(Kit.S.CYL, x, foot - h - 1.0, z, Vector3(r * 0.70, 1.8, r * 0.70), tint * 0.5, Vector4.ZERO, b)
	for t in [0.90, 0.62]:
		var rr: float = lerpf(r, r * 0.62, float(t)) + 3.0
		_shape(Kit.S.CYL, x, foot - h * float(t), z, Vector3(rr, 1.1, rr), tint * 0.45, Vector4.ZERO, b)
		_shape(Kit.S.TUBE, x, foot - h * float(t) - 5.0, z, Vector3(rr, 1.0, rr), tint * 0.45, Vector4(1.6, 0.0, 0.0, 0.0) * f, b)
	_done()

# 증류탑. 가는 통에 점검대가 들쭉날쭉한 높이로 달려 있고 곁에 관이 따라 오른다.
func column(x: float, foot: float, r: float, h: float, par: float, o: Dictionary = {}) -> void:
	_far(par)
	var b: Vector4 = o.get("b", _air(par, foot, o))
	var z: float = float(o.get("z", z_of(par)))
	var tint: Color = o.get("tint", Color(0.24, 0.24, 0.23))
	_shape(Kit.S.CYL, x, foot - h * 0.5, z, Vector3(r, h * 0.5, r), tint, Vector4.ZERO, b)
	_shape(Kit.S.BALL, x, foot - h, z, Vector3(r, r * 0.6, r), tint, Vector4.ZERO, b)
	var y: float = h * rng.randf_range(0.18, 0.30)
	while y < h * 0.96:
		var side: float = 1.0 if rng.randf() > 0.5 else -1.0
		_box(x + side * 3.0, foot - y, r * 2.0 + 9.0, 2.0, z + r * ((eye_d - z) / eye_d), r * 2.0 + 6.0, tint * 0.42, Vector4.ZERO, b)
		_line(x + side * (r + 7.0), foot - y, x + side * (r + 7.0), foot - y - 7.0, z, 2.0, tint * 0.4, b)
		y += h * rng.randf_range(0.13, 0.26)
	_line(x + r + 3.4, foot, x + r + 3.4, foot - h * 0.86, z, 2.4, tint * 0.8, b)
	_line(x + r + 3.4, foot - h * 0.86, x, foot - h * 0.86, z, 2.4, tint * 0.8, b)
	_done()

# 공장 한 무리. 탱크, 굴뚝, 증류탑이 관다리로 이어져 있다. 등은 점검대에 드문드문 켜져 있다.
# o: tanks(탱크의 수), stacks(굴뚝의 수), columns(탑의 수), sparks(등의 수), seed, haze, mist
func works(x0: float, x1: float, foot: float, high: float, par: float, o: Dictionary = {}) -> void:
	rng.seed = int(o.get("seed", 700)) * 7919 + 11
	_far(par)
	var b: Vector4 = _air(par, foot, o)
	var w: float = x1 - x0
	var step: float = 1.0 / (1.0 - par)
	var spots: Array[float] = []
	# 뒤에서 앞으로: 굴뚝, 탑, 관다리, 탱크
	var stacks: int = int(o.get("stacks", 2))
	for i in stacks:
		var x: float = x0 + w * (0.18 + 0.30 * float(i) + rng.randf_range(-0.05, 0.05))
		chimney(x, foot, high * rng.randf_range(0.050, 0.066), high * (1.0 - 0.24 * float(i % 2) * rng.randf_range(0.7, 1.2)), par, {"b": b, "z": z_of(par) - 120.0 * step})
	var many: int = int(o.get("columns", 4))
	for i in many:
		var x: float = x0 + w * (0.52 + 0.36 * (float(i) + rng.randf_range(0.0, 0.7)) / float(maxi(1, many)))
		var h: float = high * rng.randf_range(0.34, 0.72)
		column(x, foot, rng.randf_range(4.5, 8.0) * high / 220.0, h, par, {"b": b, "z": z_of(par) - 60.0 * step})
		spots.append(x)
	# 관다리. 기둥 사이가 고르지 않고, 관 서너 줄이 층을 이루어 지나간다.
	var y: float = foot - high * 0.20
	for i in 3:
		_line(x0, y - float(i) * 5.0 + (3.0 if i == 1 else 0.0), x1, y - float(i) * 5.0 + (3.0 if i == 1 else 0.0), z_of(par) - 30.0 * step, 2.8 - 0.3 * float(i), Color(0.20, 0.20, 0.19), b)
	_line(x0, y + 4.0, x1, y + 4.0, z_of(par) - 28.0 * step, 2.6, Color(0.09, 0.09, 0.09), b)
	var px: float = x0 + 12.0
	while px < x1:
		_line(px, foot, px, y - 14.0, z_of(par) - 30.0 * step, 2.6, Color(0.085, 0.088, 0.088), b)
		px += rng.randf_range(34.0, 78.0)
	var tanks: int = int(o.get("tanks", 3))
	var tx: float = x0 + w * 0.02
	for i in tanks:
		var r: float = high * rng.randf_range(0.17, 0.27)
		tx += r
		tank(tx, foot, r, r * rng.randf_range(0.95, 1.45), par, {"b": b})
		tx += r + high * rng.randf_range(0.04, 0.22)
	for i in int(o.get("sparks", 7)):
		var sx: float = spots[rng.randi() % spots.size()] + rng.randf_range(-6.0, 6.0) if not spots.is_empty() and rng.randf() < 0.6 else rng.randf_range(x0, x1)
		spark(sx, foot - high * rng.randf_range(0.06, 0.52), z_of(par) + 40.0 * step, rng.randf_range(1.1, 1.6), rng.randf_range(0.10, 0.30))
	_done()

# SILO-7 본체. 납작한 둥근 지붕을 얹은 큰 콘크리트 원통이고, 난간 달린 점검 고리 네 줄이 몸을 두른다. 뒤에 낮은 건물과 굴뚝이 있고 양옆으로 통로가 나간다.
# 게임의 다른 화면(SkyKit.silo)에 그려진 것과 같은 모습이다. h 는 원통의 높이(화면 px)이고, 지붕은 그 위로 0.16 h 더 올라간다. 폭은 건물까지 넣어 약 2 h 다.
# o: tint, lit(건물 창이 켜진 비율 0.07), sparks(몸에 켜진 등의 수 5), seed, haze, mist
func silo(x: float, foot: float, h: float, par: float, o: Dictionary = {}) -> void:
	rng.seed = int(o.get("seed", 41)) * 7919 + 17
	_far(par)
	var b: Vector4 = _air(par, foot, o)
	var z: float = z_of(par)
	var f: float = (eye_d - z) / eye_d
	var step: float = 1.0 / (1.0 - par)
	var s: float = h / 360.0
	var tint: Color = o.get("tint", Color(0.225, 0.232, 0.228))
	var no := Vector4.ZERO
	for e in [[-330.0, 120.0, 190.0], [-236.0, 88.0, 250.0], [196.0, 150.0, 215.0], [318.0, 96.0, 160.0]]:      # 뒤쪽 건물
		_box(x + (float(e[0]) + float(e[1]) * 0.5) * s, foot, float(e[1]) * s, float(e[2]) * s, z - 90.0 * step, 40.0, tint * 0.70, Vector4(7.0, 9.0, float(o.get("lit", 0.07)), 0.15), b)
	for e in [[-196.0, 12.0, 372.0], [-166.0, 9.0, 326.0], [246.0, 11.0, 340.0]]:
		chimney(x + float(e[0]) * s, foot, float(e[1]) * s, float(e[2]) * s, par, {"b": b, "z": z - 60.0 * step})
	for e in [[128.0, 262.0, 262.0], [-246.0, -118.0, 206.0]]:      # 옆 건물로 건너가는 트러스 통로
		var a: float = x + float(e[0]) * s
		var c: float = x + float(e[1]) * s
		var ty: float = foot - float(e[2]) * s
		var th: float = maxf(10.0 * s, 4.0)
		k.put(Kit.S.TRUSS, at((a + c) * 0.5, ty, z), Vector3((c - a) * 0.5, th, 5.0) * f, Kit.M.FAR, {"tint": tint * 0.55, "a": Vector4(th * 2.4 * f, 1.0 * f, 0.8 * f, 0.0), "b": b, "r": 0.1})
		_box((a + c) * 0.5, ty + th * 0.2, c - a, th * 1.2, z - 4.0, 6.0, tint * 0.62, no, b)
	var r: float = 128.0 * s
	_shape(Kit.S.CYL, x, foot - h * 0.5, z, Vector3(r, h * 0.5, r), tint, no, b)
	_shape(Kit.S.BALL, x, foot - h, z, Vector3(r, 58.0 * s, r), tint * 1.04, no, b)
	_shape(Kit.S.CYL, x, foot - h - 60.0 * s, z, Vector3(r * 0.13, maxf(6.0 * s, 2.4), r * 0.13), tint * 0.6, no, b)      # 꼭대기의 환기탑
	for v in [0.0, 0.26, 0.56, 0.86]:
		var ry: float = foot - h + h * float(v)
		_shape(Kit.S.CYL, x, ry, z, Vector3(r + 8.0 * s, maxf(2.6 * s, 1.3), r + 8.0 * s), tint * 0.50, no, b)
		_shape(Kit.S.TUBE, x, ry - maxf(15.0 * s, 6.0), z, Vector3(r + 8.0 * s, 1.0, r + 8.0 * s), tint * 0.45, Vector4(1.8, 0.0, 0.0, 0.0) * f, b)
		for i in 9:      # 난간 기둥. 앞쪽 반 바퀴에만 세운다
			var a: float = lerpf(-1.45, 1.45, (float(i) + rng.randf_range(0.3, 0.7)) / 9.0)
			var c: Vector3 = at(x, ry, z) + Vector3(sin(a), 0.0, cos(a)) * (r + 8.0 * s) * f
			k.bar(Kit.S.BOX, c, c - Vector3(0.0, maxf(15.0 * s, 6.0) * f, 0.0), 1.0 * f, 1.0 * f, Kit.M.FAR, {"tint": tint * 0.45, "b": b, "r": 0.1})
	_line(x + r * 0.62, foot, x + r * 0.62, foot - h, z + r * 0.80 * f, 2.6, tint * 0.55, b)      # 몸을 타고 오르는 관과 사다리
	_line(x + r * 0.70, foot, x + r * 0.70, foot - h * 0.74, z + r * 0.74 * f, 2.2, tint * 0.62, b)
	for i in int(o.get("sparks", 5)):
		var v: float = [0.0, 0.26, 0.56, 0.86, 0.56][i % 5]
		var a: float = rng.randf_range(-1.1, 1.1)
		spark(x + sin(a) * (r + 8.0 * s), foot - h + h * v - maxf(9.0 * s, 4.0), z + cos(a) * (r + 10.0 * s) * f, rng.randf_range(1.2, 1.7), rng.randf_range(0.14, 0.34))
	_done()

# 탑처럼 선 기중기. 팔이 한쪽으로 길고 반대쪽에 추가 있다. dir 이 1 이면 팔이 오른쪽이다.
func crane(x: float, foot: float, h: float, arm: float, par: float, dir: float = 1.0, o: Dictionary = {}) -> void:
	_far(par)
	var b: Vector4 = _air(par, foot, o)
	var z: float = z_of(par)
	var f: float = (eye_d - z) / eye_d
	var tint: Color = o.get("tint", Color(0.17, 0.135, 0.065))
	var w: float = maxf(3.6, h * 0.022)
	# 기둥과 팔은 살이 엇갈린 트러스다.
	k.put(Kit.S.TRUSS, at(x, foot - h * 0.5, z), Vector3(h * 0.5, w, w * 0.6) * f, Kit.M.FAR, {"rot": Vector3(0.0, 0.0, 90.0), "tint": tint, "a": Vector4(w * 2.6 * f, 0.9 * f, 0.62 * f, 0.0), "b": b, "r": 0.1})
	k.put(Kit.S.TRUSS, at(x + dir * arm * 0.5, foot - h - w, z), Vector3(arm * 0.5, w * 0.8, w * 0.6) * f, Kit.M.FAR, {"tint": tint, "a": Vector4(w * 2.4 * f, 0.85 * f, 0.6 * f, 0.0), "b": b, "r": 0.1})
	_box(x - dir * arm * 0.15, foot - h - w * 0.2, arm * 0.30, 2.4, z, 5.0, tint, Vector4.ZERO, b)
	_box(x - dir * arm * 0.27, foot - h + w * 1.6, arm * 0.07, w * 2.4, z, 5.0, Color(0.10, 0.10, 0.10), Vector4.ZERO, b)      # 추
	_box(x + dir * w * 1.4, foot - h + w * 1.5, w * 1.5, w * 1.8, z + 3.0, 5.0, tint * 0.8, Vector4.ZERO, b)                       # 조종실
	var top: float = foot - h - w * 5.0
	_line(x, foot - h, x, top, z, 2.6, tint, b)
	_line(x, top, x + dir * arm * 0.62, foot - h - w * 1.8, z, 2.0, tint * 0.6, b)
	_line(x, top, x - dir * arm * 0.27, foot - h - w * 0.6, z, 2.0, tint * 0.6, b)
	var hx: float = x + dir * arm * float(o.get("trolley", 0.7))
	var drop: float = h * float(o.get("drop", 0.35))
	_line(hx, foot - h, hx, foot - h + drop, z, 2.0, Color(0.05, 0.05, 0.05), b)
	_box(hx, foot - h + drop + 5.0, 4.5, 5.0, z, 3.0, tint, Vector4.ZERO, b)
	_done()

# 송전탑과 늘어진 전선. to 를 적으면 그 자리까지 전선을 건다(화면 좌표의 x).
func pylon(x: float, foot: float, h: float, par: float, o: Dictionary = {}) -> void:
	_far(par)
	var b: Vector4 = _air(par, foot, o)
	var z: float = z_of(par)
	var f: float = (eye_d - z) / eye_d
	var tint: Color = o.get("tint", Color(0.16, 0.165, 0.165))
	var w0: float = h * 0.11
	var w1: float = h * 0.022
	for s in [-1.0, 1.0]:
		_line(x + w0 * float(s), foot, x + w1 * float(s), foot - h * 0.72, z, 2.2, tint, b)
		_line(x + w1 * float(s), foot - h * 0.72, x + w1 * 0.5 * float(s), foot - h, z, 2.0, tint, b)
	var y: float = 0.0
	var side: float = 1.0
	while y < h * 0.70:
		var a: float = lerpf(w0, w1, y / (h * 0.72))
		var up: float = maxf(a * 1.7, 9.0)
		var c: float = lerpf(w0, w1, minf(1.0, (y + up) / (h * 0.72)))
		_line(x - a * side, foot - y, x + c * side, foot - y - up, z, 2.0, tint * 0.9, b)
		_line(x + a * side, foot - y, x - c * side, foot - y - up, z, 2.0, tint * 0.9, b)
		y += up
		side = -side
	for e in [[0.74, 0.15], [0.84, 0.12], [0.94, 0.09]]:
		var ay: float = foot - h * float(e[0])
		var aw: float = h * float(e[1])
		_line(x - aw, ay, x + aw, ay, z, 2.2, tint, b)
		for s in [-1.0, 1.0]:
			_line(x + aw * float(s), ay, x, ay - h * 0.035, z, 2.0, tint, b)
			_line(x + aw * float(s), ay, x + aw * float(s), ay + h * 0.030, z, 2.2, tint * 0.6, b)
			for to in o.get("to", []):
				var bx: float = float(to) + aw * float(s)
				var ex: float = x + aw * float(s)
				var hy: float = h * 0.055
				k.put(Kit.S.CABLE, at((ex + bx) * 0.5, ay + h * 0.030 + hy, z), Vector3(absf(bx - ex) * 0.5, hy, 1.0) * f, Kit.M.FAR, {"tint": Color(0.05, 0.05, 0.05), "a": Vector4(0.8 * f, 0.0, 0.0, 0.0), "b": b, "r": 0.1})
	_done()

# ── 위아래로 긴 방 ────────────────────────────────────────

# 지은 것을 모두 위아래로 옮긴다. 앞면 그림은 눈높이 하나(Kit.REST 의 250)에서 굽기 때문에, 위아래로 긴 방은 보고 싶은 높이를 그 눈높이로 끌어다 놓고 그 토막만 굽는다.
# eye 는 보고 싶은 눈높이(카메라 가운데보다 190 위)다. build() 의 맨 끝에서 부르고, setting() 의 view 는 [640, 640, 440, 440] 으로 적는다.
static func look_from(kit: RefCounted, eye: float) -> void:
	var up: float = Kit.REST.y - eye
	var move := Vector3(0.0, up, 0.0)
	for e in kit._p:
		e["at"] = (e["at"] as Vector3) + move
		if int(e["m"]) == Kit.M.FAR:
			e["b"] = (e["b"] as Vector4) + Vector4(0.0, 0.0, 0.0, up * (1.0 - Kit.par((e["at"] as Vector3).z)))
	for e in kit._l:
		e[0] = (e[0] as Vector3) + move
	for e in kit._k:
		e["at"] = (e["at"] as Vector3) + move
	for e in kit.masses:
		e["lo"] = (e["lo"] as Vector3) + move
		e["hi"] = (e["hi"] as Vector3) + move
	for e in kit.folds:
		e["y0"] = float(e["y0"]) + up
		e["y1"] = float(e["y1"]) + up
	kit.sky[1] += Vector4(0.0, 0.0, 0.0, 0.02 * up)
	kit.sky[3] += Vector4(0.0, 0.02 * up, 0.0, 0.0)
