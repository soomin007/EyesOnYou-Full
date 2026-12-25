extends "res://tools/bake/Crane.gd"

# 중앙 배선실의 배선 고리. 시설의 케이블이 여기서 한데 묶였다가 장치로 갈라진다. 게임에서는 최종 보스의 머리 뒤에 걸려 있다(scripts/final/FinalRing.gd).
# 원점은 고리의 가운데다. 어두운 쇠 고리 위에 구리 모선 세 줄이 돌고, 녹회색 덮개 판이 그 위를 덮는다. 소켓은 한쪽에 다섯이고 소켓마다 등이 하나 있다.
# 옛 VEIL 의 검은 케이블이 고리를 감고 있어서 그 밑의 틈으로 빛이 샌다. 등의 빛과 새는 빛은 흰빛으로 찍고 게임이 물들인다.
# 바닥에 부딪혀 갈라진 토막은 고리에 있던 각 그대로 짓고, 토막의 원점은 그 호의 가운데다. 둘만 굽고 나머지 둘은 게임이 좌우로 뒤집어 쓴다.

const HOLE: float = 150.0                           # 소켓이 놓인 둘레. FinalRing.R 과 같다
const OUTER: float = 172.0
const INNER: float = 130.0
const TURNS: Array[float] = [205.0, 187.0, 169.0, 151.0, 131.0]
const LAMP_R: float = 166.0
const COPPER := Color(0.42, 0.175, 0.070)
# 덮개 판의 [가운데의 각, 너비(px)]. 소켓과 소켓 사이의 좁은 판은 따로 놓는다
const COVERS: Array[Array] = [[222.0, 40.0], [239.0, 44.0], [256.0, 40.0], [272.0, 38.0], [288.0, 42.0], [304.0, 38.0], [319.0, 34.0], [64.0, 40.0], [80.0, 40.0], [112.0, 42.0]]
# 고리를 감은 검은 케이블. [시작하는 각, 끝나는 각, 굵기, 바퀴 수]
const COILS: Array[Array] = [[214.0, 262.0, 4.4, 2.0], [276.0, 330.0, 3.8, 2.5], [56.0, 122.0, 4.2, 2.5], [240.0, 300.0, 2.8, 3.5]]
const BITS: Array[Vector2] = [Vector2(194.0, 262.0), Vector2(10.0, 76.0)]

static func _dir(a: float) -> Vector3:
	return Vector3(cos(deg_to_rad(a)), sin(deg_to_rad(a)), 0.0)

# 둘레에 붙는 판. 가로가 둘레를 따라가고 r 은 반지름 쪽의 안과 밖이다
func _slab(a: float, wide: float, r: Vector2, z: Vector2, tint: Color, round_: float = 1.4, wear: float = 0.30, o: Dictionary = {}) -> void:
	var e: Dictionary = {"tint": tint, "wear": wear, "r": round_, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": int(a * 7.0 + r.x) % 97}
	e.merge(o, true)
	_put(RBOX, _dir(a) * (r.x + r.y) * 0.5 + Vector3(0.0, 0.0, (z.x + z.y) * 0.5), Vector3(wide * 0.5, (r.y - r.x) * 0.5, (z.y - z.x) * 0.5), Kit.M.PAINT, e, Vector3(0.0, 0.0, a + 90.0))

func _tube(outer: float, wall_: float, z: Vector2, tint: Color, wear: float = 0.24, mat: int = Kit.M.PAINT) -> void:
	_put(Kit.S.TUBE, Vector3(0.0, 0.0, (z.x + z.y) * 0.5), Vector3(outer, (z.y - z.x) * 0.5, outer), mat, {"tint": tint, "wear": wear, "a": Vector4(wall_, 0.0, 0.0, 0.0), "b": Vector4(0.4, 0.0, 0.0, 0.0), "r": 0.8, "takes": true, "seed": int(outer) % 89}, Vector3(90.0, 0.0, 0.0))

# span 의 호에 드는 것만 짓는다. x 와 y 가 같으면 온전한 고리다
func _in(a: float, span: Vector2, margin: float = 0.0) -> bool:
	if span.x == span.y:
		return true
	var u: float = fposmod(a - span.x, 360.0)
	return u >= margin and u <= fposmod(span.y - span.x, 360.0) - margin

func _build(span: Vector2) -> void:
	var broken: bool = span.x != span.y
	var steps: int = 60
	if broken:
		var far: float = fposmod(span.y - span.x, 360.0)
		steps = roundi(far / 6.0)
		for i in steps + 1:                                  # 토막의 몸. 양 끝은 찢겨 들쭉날쭉하다
			var a: float = span.x + far * float(i) / float(steps)
			var off: float = 5.0 * sin(float(i) * 4.7 + span.x) if i == 0 or i == steps else 0.0
			_slab(a, 19.0, Vector2(INNER + 2.0 + off, OUTER - 2.0 + off * 0.6), Vector2(-9.0, 9.0), GUNMETAL * 1.2, 1.0, 0.36)
			for r: float in [INNER + 2.0, OUTER - 2.0]:
				_slab(a, 18.6, Vector2(r - 2.0, r + 2.0), Vector2(-12.0, 13.0), GUNMETAL * 1.7, 0.8, 0.40)
		for e in 2:                                          # 끊긴 모선과 전선이 삐져나와 있다
			var a: float = span.x if e == 0 else span.y
			var way: float = -1.0 if e == 0 else 1.0
			for j in 3:
				var r: float = 141.0 + 9.0 * float(j)
				var from: Vector3 = _dir(a) * r + Vector3(0.0, 0.0, 6.0)
				var out: Vector3 = _dir(a + way * 90.0)
				_slat(from, from + out * (9.0 + 5.0 * sin(float(j) * 2.4 + a)) + _dir(a) * (3.0 * sin(float(j) * 3.0 + a)), 2.4, 1.0, COPPER, 0.4, 0.4)
				_cable([from + Vector3(0.0, 0.0, 5.0), from + out * 9.0 + Vector3(0.0, 1.0, 6.0), from + out * 13.0 + Vector3(2.0 * way, 9.0 + 3.0 * float(j), 5.0), from + out * 12.0 + Vector3(3.0 * way, 19.0 + 4.0 * float(j), 4.0)], 1.5)
	else:
		_tube(OUTER - 1.0, 40.0, Vector2(-9.0, 9.0), GUNMETAL * 1.2, 0.34)
		_tube(OUTER, 4.4, Vector2(-12.0, 13.0), GUNMETAL * 1.8, 0.40)
		_tube(INNER + 4.4, 4.4, Vector2(-12.0, 13.0), GUNMETAL * 1.8, 0.40)
	# 구리 모선 세 줄. 덮개의 틈으로 보인다
	for j in 3:
		var r: float = 141.0 + 9.0 * float(j)
		if broken:
			for i in steps:
				_slab(lerpf(span.x, span.x + fposmod(span.y - span.x, 360.0), (float(i) + 0.5) / float(steps)), 17.6, Vector2(r - 2.6, r + 2.6), Vector2(9.0, 11.0), COPPER, 0.4, 0.34)
		else:
			_tube(r + 2.6, 5.2, Vector2(9.0, 11.0), COPPER, 0.30)
	for i in 36:                                             # 모선을 잡은 검은 애자
		var a: float = 10.0 * float(i) + 4.0
		if _in(a, span, 4.0):
			_slab(a, 5.0, Vector2(136.0, 164.0), Vector2(8.0, 13.0), GUNMETAL * 0.7, 0.8, 0.10)
	for e in COVERS:
		if _in(float(e[0]), span, 6.0):
			_cover(float(e[0]), float(e[1]))
	for side in 2:
		for i in TURNS.size():
			var a: float = TURNS[i] if side == 0 else 180.0 - TURNS[i]
			if _in(a, span, 5.0):
				_socket(a)
			if i > 0:
				var gap: float = (TURNS[i] + TURNS[i - 1]) * 0.5
				gap = gap if side == 0 else 180.0 - gap
				if _in(gap, span, 4.0):
					_slab(gap, 11.0, Vector2(136.0, 165.0), Vector2(11.0, 15.0), SAGE * (0.94 + 0.1 * float(i % 2)), 1.0, 0.36)
					for r: float in [140.0, 161.0]:
						_peg(_dir(gap) * r + Vector3(0.0, 0.0, 15.4), 1.7, 0.7, Kit.M.PAINT, {"tint": GUNMETAL * 2.3, "wear": 0.34, "r": 0.4})
	for e in COILS:
		_coil_on(e, span)

func _cover(a: float, wide: float) -> void:
	var tint: Color = SAGE * (0.92 + 0.16 * absf(sin(a * 1.7)))
	_slab(a, wide, Vector2(135.0, 167.0), Vector2(10.0, 15.0), tint, 2.0, 0.38)
	_slab(a, wide - 13.0, Vector2(142.0, 160.0), Vector2(14.0, 16.4), tint * 0.92, 1.6, 0.30)
	var along: Vector3 = _dir(a + 90.0)
	for s: float in [-1.0, 1.0]:
		for r: float in [139.0, 163.0]:
			_peg(_dir(a) * r + along * s * (wide * 0.5 - 4.2) + Vector3(0.0, 0.0, 15.6), 1.9, 0.8, Kit.M.PAINT, {"tint": GUNMETAL * 2.3, "wear": 0.34, "r": 0.4})

# 소켓 하나. 케이블이 꽂히는 구멍과 걸쇠 둘과 등이 든 자리다
func _socket(a: float) -> void:
	var at: Vector3 = _dir(a) * HOLE
	_drum(at + Vector3(0.0, 0.0, 12.0), 16.0, 4.0, GUNMETAL * 1.7, 1.6, 0.42)
	_drum(at + Vector3(0.0, 0.0, 16.0), 13.0, 3.0, GUNMETAL * 1.1, 1.2, 0.34)
	_peg(at + Vector3(0.0, 0.0, 19.2), 9.4, 0.5, Kit.M.PLAIN, {"tint": Color(0.008, 0.008, 0.010), "b": Vector4(0.0, 1.0, 0.0, 0.0)})
	_bolts(at + Vector3(0.0, 0.0, 16.6), 14.4, 6, 1.4, 0.5)
	for s: float in [-1.0, 1.0]:                             # 걸쇠. 주황은 쏘면 부서지는 것의 색이라 쓰지 않는다
		_slab(a + s * 4.7, 5.0, Vector2(HOLE - 5.0, HOLE + 5.0), Vector2(16.0, 21.0), BRIGHT * 0.62, 1.0, 0.40)
	_drum(_dir(a) * LAMP_R + Vector3(0.0, 0.0, 14.0), 6.6, 3.4, GUNMETAL * 1.5, 1.2, 0.30)
	_peg(_dir(a) * LAMP_R + Vector3(0.0, 0.0, 17.5), 4.8, 0.4, Kit.M.PLAIN, {"tint": Color(0.010, 0.010, 0.012), "b": Vector4(0.0, 0.8, 0.0, 0.0)})

# 고리를 따라가며 감은 검은 케이블. 케이블이 판을 누르고 지나는 자리의 밑에서 빛이 샌다
func _coil_on(e: Array, span: Vector2) -> void:
	var pts: Array = []
	var fat: float = float(e[2])
	for q in 61:
		var t: float = float(q) / 60.0
		if _in(lerpf(float(e[0]), float(e[1]), t), span, 2.0):
			pts.append(_coil_at(e, t))
	if pts.size() > 3:
		_cable(pts, fat)
	for n in int(float(e[3]) + 0.3):                        # 앞으로 넘어오는 바퀴마다 한 줄씩
		var was := Vector3.ZERO
		for q in 9:
			var t: float = (float(n) + lerpf(0.13, 0.37, float(q) / 8.0)) / float(e[3])
			var a: float = lerpf(float(e[0]), float(e[1]), t)
			var now: Vector3 = _coil_at(e, t) + _dir(a + 90.0) * (fat * 0.92) + Vector3(0.0, 0.0, -fat * 0.62)
			if q > 0 and _in(a, span, 4.0):
				k.bar(Kit.S.CYL, _to(was), _to(now), 1.0, 1.0, Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.3, 0.0, 0.0, 0.0), "r": 0.3})
				if q == 4:
					k.ball_light(_to(now + Vector3(0.0, 0.0, 3.0)), 0.8, Color.WHITE, 22.0)
			was = now

func _coil_at(e: Array, t: float) -> Vector3:
	var a: float = lerpf(float(e[0]), float(e[1]), t)
	var w: float = TAU * float(e[3]) * t
	return _dir(a) * (HOLE - cos(w) * 25.0) + Vector3(0.0, 0.0, 6.0 + (12.0 + float(e[2])) * pow(maxf(sin(w), 0.0), 0.6) - 20.0 * pow(maxf(-sin(w), 0.0), 0.6))

# 온전한 고리와 매단 봉
func whole(at: Vector3) -> void:
	org = at
	_build(Vector2.ZERO)
	for s: float in [-1.0, 1.0]:
		var foot := Vector3(74.0 * s, -131.0, 0.0)
		_paint(foot + Vector3(-9.0, -34.0, 6.0), foot + Vector3(9.0, 8.0, 17.0), GUNMETAL * 1.7, 2.0, 0.36)
		_drum(foot + Vector3(0.0, -24.0, 17.0), 5.4, 2.6, BRIGHT * 0.6, 1.0, 0.3)
		_rod(foot + Vector3(0.0, -26.0, 11.0), foot + Vector3(0.0, -140.0, 11.0), 3.4, GUNMETAL * 2.2, Kit.M.PAINT)
		_put(Kit.S.CYL, foot + Vector3(0.0, -62.0, 11.0), Vector3(5.6, 12.0, 5.6), Kit.M.PAINT, {"tint": GUNMETAL * 1.5, "wear": 0.36, "r": 1.4})
		_cable([foot + Vector3(-7.0 * s, -10.0, 16.0), foot + Vector3(-8.0 * s, -40.0, 17.0), foot + Vector3(5.0 * s, -66.0, 18.0), foot + Vector3(6.0 * s, -98.0, 13.0), foot + Vector3(-3.0 * s, -140.0, 15.0)], 3.0)

func bit(i: int, at: Vector3) -> void:
	org = at - middle(i)
	_build(BITS[i])

static func middle(i: int) -> Vector3:
	return _dir((BITS[i].x + BITS[i].y) * 0.5) * HOLE

# 등의 유리 하나. 게임이 소켓마다 놓고 물들인다
func glass(at: Vector3) -> void:
	org = at
	_glow(Kit.S.BALL, Vector3(0.0, 0.0, 0.0), Vector3(4.4, 4.4, 2.4), 1.5)

static func rows() -> Array:
	var out: Array = []
	var lit: Dictionary = {"own": true, "peak": 1.9, "dots": 1.35}
	out.append(part("ring", "ring", "whole", [HERE], Rect2(-178.0, -236.0, 356.0, 414.0), lit))
	for i in BITS.size():
		var box := Rect2()
		for q in 25:
			var a: float = lerpf(BITS[i].x, BITS[i].y, float(q) / 24.0)
			for r: float in [INNER - 3.0, OUTER + 3.0]:
				var p: Vector3 = _dir(a) * r - middle(i)
				box = Rect2(Vector2(p.x, p.y), Vector2.ZERO) if q == 0 and r < 140.0 else box.expand(Vector2(p.x, p.y))
		out.append(part("ring", "ring_bit_%d" % i, "bit", [i, HERE], Rect2((box.position - Vector2(16.0, 10.0)).round(), (box.size + Vector2(32.0, 34.0)).round()), {"own": true, "peak": 1.9, "dots": 1.1}))
	out.append(part("ring", "ring_lamp", "glass", [HERE], Rect2(-5.5, -5.5, 11.0, 11.0), {"own": true, "peak": 1.9, "dots": 3.0}))
	return out
