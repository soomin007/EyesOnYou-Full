extends "res://tools/bake/parts/Armor.gd"

# 막 3(통제 회랑)의 부품. 화면이 걸린 벽, 조작대와 빈 의자, 통제실의 긴 유리창, 장갑판, 둥근 검증 게이트, 그리고 바닥 밑이다.
#     const WatchParts: GDScript = preload("res://tools/bake/parts/Watch.gd")      # 예전 그림의 방이 Watch 라는 이름을 쓰고 있다
#     var c: RefCounted = WatchParts.new(kit)
#
# 막 3 의 빛은 얼음 백이고 그늘은 군청이다. 칠은 모두 색상 224도 언저리의 회색이다. 초록이 조금만 더 들어가도 VEIL 의 청록과 섞인다.

const ICE: Color = Color(0.90, 1.0, 1.31)              # 등과 화면이 비추는 빛. 화면에서 #cfd9f5 로 보인다
const LIT: Color = Color(0.92, 1.0, 1.20)              # 켜진 유리
const SLATE: Color = Color(0.112, 0.122, 0.148)        # 칠한 벽판
const NAVY: Color = Color(0.050, 0.055, 0.069)         # 물러나야 하는 강판
const DUSK: Color = Color(0.030, 0.033, 0.041)         # 화면의 테와 조작대처럼 빛을 등진 물건

# ── 벽 ────────────────────────────────────────────────────

# 앞을 보는 벽을 덮은 널찍한 마감판. 볼트가 없고, 판과 판 사이가 좁은 그늘로만 남는다. rows 는 [윗변, 아랫변, 이음매의 x 들] 이고 줄마다 이음매를 어긋나게 적는다. 한 장에 굽는다.
func lining(x0: float, x1: float, z: float, rows: Array, tint: Color = SLATE, out: float = 3.0) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x0, 3.0, z))
	k.card(z + out)
	k.block(Vector3(x0 - 4.0, float(rows[0][0]) - 5.0, z - 24.0), Vector3(x1 + 4.0, float(rows[-1][1]) + 0.7, z), Kit.M.PLAIN, {"tint": NAVY * 0.4, "r": 0.0, "takes": false})
	for r in rows:
		var cuts: Array = [x0] + (r[2] as Array) + [x1]
		for i in cuts.size() - 1:
			k.block(Vector3(float(cuts[i]) + 0.8, float(r[0]) + 0.8, z), Vector3(float(cuts[i + 1]) - 0.8, float(r[1]) - 0.8, z + out), Kit.M.PLAIN,
				{"tint": tint * d.randf_range(0.93, 1.06), "r": 0.5, "seed": int(d.randi() & 511), "b": Vector4(0.12, 0.0, 0.0, 0.0), "takes": true})
	k.uncard()

# ── 화면 ──────────────────────────────────────────────────

# 화면에 비친 방. 글자는 없고 지나온 방의 큰 윤곽만 흐릿하게 보인다. r 은 유리의 네모, z 는 유리의 앞면, e 는 밝기다.
# kind: 0 지하철 승강장, 1 창고의 랙, 4 골목의 가로등, 5 변전소, 6 멀어지는 복도, 그 밖은 신호 없음. 벽의 큰 화면에는 view 를 쓴다
func feed(r: Rect2, z: float, kind: int, e: float) -> void:
	var at: Array[float] = [z]      # 조각을 조금씩 앞으로 쌓는다
	var keep: int = k.kind
	k.kind = Kit.LENS
	# 가장자리가 흐린 조각 하나. u 와 v 는 화면 속의 자리(0~1), lv 는 그 조각의 밝기, by 는 둘레의 밝기, soft 는 번진 폭이다
	const STEPS: int = 5
	var dim: float = e * 0.36
	var blur: float = clampf(r.size.y / 90.0, 0.6, 2.0)
	var piece := func(u0: float, v0: float, u1: float, v1: float, lv: float, by: float, soft: float) -> void:
		var many: int = 1 if soft <= 0.0 else STEPS
		for q in many:
			var t: float = (float(q) + 1.0) / float(many)
			var g: float = soft * blur * (1.0 - 2.0 * float(q) / float(maxi(many - 1, 1)))
			var lo := Vector2(maxf(r.position.x + r.size.x * u0 - g, r.position.x), maxf(r.position.y + r.size.y * v0 - g, r.position.y))
			var hi := Vector2(minf(r.position.x + r.size.x * u1 + g, r.end.x), minf(r.position.y + r.size.y * v1 + g, r.end.y))
			if hi.x - lo.x < 0.6 or hi.y - lo.y < 0.6:
				continue
			at[0] += 0.10
			k.block(Vector3(lo.x, lo.y, z - 0.8), Vector3(hi.x, hi.y, at[0]), Kit.M.GLOW, {"tint": LIT, "b": Vector4(dim * lerpf(by, lv, t), 0.0, 0.0, 0.0), "r": 0.0})
	piece.call(0.0, 0.0, 1.0, 1.0, 0.17, 0.17, 0.0)
	piece.call(0.07, 0.09, 0.93, 0.91, 0.28, 0.17, 5.0)      # 가운데가 조금 밝다
	match kind:
		0:
			piece.call(0.0, 0.70, 1.0, 1.0, 0.62, 0.28, 2.0)
			piece.call(0.30, 0.34, 0.74, 0.70, 0.92, 0.28, 2.4)
			piece.call(0.36, 0.41, 0.50, 0.54, 0.20, 0.92, 1.6)
			piece.call(0.55, 0.41, 0.69, 0.54, 0.20, 0.92, 1.6)
			piece.call(0.13, 0.06, 0.20, 0.78, 0.11, 0.28, 2.0)
			piece.call(0.83, 0.06, 0.92, 0.82, 0.11, 0.28, 2.0)
		1:
			for i in 3:
				var v: float = 0.28 + 0.25 * float(i)
				for q in [[0.08, 0.24], [0.27, 0.36], [0.46, 0.63], [0.68, 0.76], [0.80, 0.94]]:
					if (i * 3 + int(float(q[0]) * 10.0)) % 4 != 0:
						piece.call(float(q[0]), v - 0.15 + 0.03 * float((i + int(float(q[1]) * 9.0)) % 3), float(q[1]), v, 0.86, 0.28, 1.8)
				piece.call(0.03, v, 0.97, v + 0.035, 0.10, 0.28, 1.2)
		4:
			piece.call(0.0, 0.78, 1.0, 1.0, 0.70, 0.28, 2.4)
			piece.call(0.52, 0.16, 0.60, 0.80, 0.70, 0.28, 7.0)
			piece.call(0.40, 0.46, 0.72, 0.80, 0.80, 0.56, 9.0)
			piece.call(0.15, 0.14, 0.17, 0.80, 0.10, 0.28, 1.0)
			piece.call(0.15, 0.14, 0.57, 0.17, 0.10, 0.28, 1.0)
			piece.call(0.74, 0.60, 0.92, 0.80, 0.20, 0.50, 2.0)
		5:
			piece.call(0.0, 0.80, 1.0, 1.0, 0.60, 0.28, 2.0)
			piece.call(0.22, 0.46, 0.66, 0.80, 0.90, 0.28, 2.4)
			for u in [0.29, 0.28, 0.59]:
				piece.call(float(u) - 0.018, 0.22, float(u) + 0.018, 0.46, 0.80, 0.28, 1.4)
			piece.call(0.0, 0.20, 1.0, 0.225, 0.11, 0.28, 1.0)
			piece.call(0.78, 0.30, 0.90, 0.80, 0.12, 0.28, 2.0)
		6:
			piece.call(0.12, 0.10, 0.88, 0.94, 0.14, 0.28, 2.4)
			piece.call(0.25, 0.22, 0.75, 0.84, 0.28, 0.14, 2.4)
			piece.call(0.35, 0.32, 0.65, 0.75, 0.10, 0.28, 2.0)
			piece.call(0.42, 0.39, 0.58, 0.68, 1.05, 0.16, 2.4)
		_:
			piece.call(0.0, 0.58, 1.0, 0.70, 0.40, 0.28, 4.0)
	k.kind = keep

# 감시 화면에 비친 방. 그림을 붙이지 않고, 유리 뒤에 납작하게 눌린 방을 실제로 짓고 등을 하나 켜서 굽는다. 그래서 화면 속에도 등 밑이 밝고 구석이 어둡다.
# 방의 깊이는 deep 만큼뿐이지만 벽과 바닥이 소실점으로 모이므로 멀리 뻗은 방으로 보인다. r 은 유리의 네모, z 는 유리의 앞면, e 는 밝기다.
# kind: 0 지하철 승강장, 1 창고의 랙 사이, 2 관이 지나는 기계실, 3 문이 열린 복도, 4 골목의 가로등, 5 계단, 6 기둥이 늘어선 홀, 7 신호 없음. 10 을 더하면 좌우가 바뀐다
func view(r: Rect2, z: float, kind: int, e: float, group: int, deep: float = 19.0) -> void:
	var what: int = kind % 10
	var keep: int = k.kind
	if what == 7:
		k.kind = Kit.LENS
		k.block(Vector3(r.position.x, r.position.y, z - 1.0), Vector3(r.end.x, r.end.y, z), Kit.M.GLOW, {"tint": LIT, "b": Vector4(0.050 * e, 0.0, 0.0, 0.0), "r": 0.0})
		for i in 5:
			k.block(Vector3(r.position.x, r.position.y + r.size.y * (0.56 + 0.020 * float(i)), z - 1.0), Vector3(r.end.x, r.position.y + r.size.y * (0.76 - 0.020 * float(i)), z + 0.1 * float(i + 1)), Kit.M.GLOW, {"tint": LIT, "b": Vector4((0.050 + 0.014 * float(i + 1)) * e, 0.0, 0.0, 0.0), "r": 0.0})
		k.kind = keep
		return
	const SETS: Array = [      # [소실점의 u, v, 끝 벽의 크기, 바닥, 왼쪽 벽, 오른쪽 벽, 천장, 끝 벽의 밝기, 등의 u, v, 멀기, 세기]
		[0.34, 0.40, 0.28, 0.34, 0.20, 0.26, 0.12, 0.03, 0.42, 0.05, 0.70, 1.0], [0.53, 0.42, 0.24, 0.30, 0.06, 0.06, 0.05, 0.24, 0.50, 0.05, 0.56, 1.1],
		[0.66, 0.44, 0.32, 0.26, 0.17, 0.20, 0.10, 0.24, 0.62, 0.05, 0.66, 1.0], [0.50, 0.42, 0.28, 0.36, 0.25, 0.25, 0.15, 0.20, 0.50, 0.05, 0.66, 0.9],
		[0.60, 0.50, 0.34, 0.25, 0.16, 0.10, 0.012, 0.05, 0.43, 0.27, 0.72, 0.8], [0.50, 0.28, 0.46, 0.28, 0.22, 0.22, 0.16, 0.30, 0.50, 0.04, 0.62, 0.9],
		[0.44, 0.46, 0.20, 0.36, 0.11, 0.11, 0.07, 0.10, 0.48, 0.05, 0.44, 1.0]]
	var s_: Array = SETS[what]
	var flip: bool = kind >= 10
	var w: float = r.size.x
	var h: float = r.size.y
	var end: float = float(s_[2])
	var c := Vector2(r.position.x + w * (1.0 - float(s_[0]) if flip else float(s_[0])), r.position.y + h * float(s_[1]))
	var d: RandomNumberGenerator = dice(Vector3(r.position.x, r.position.y, z))
	# 화면 속의 자리(u 와 v 는 앞에서 본 0~1, s 는 멀수록 작아지는 배율)를 방의 자리로 옮긴다
	var at := func(u: float, v: float, s: float) -> Vector3:
		return Vector3(c.x + (r.position.x + w * (1.0 - u if flip else u) - c.x) * s, c.y + (r.position.y + h * v - c.y) * s, z - deep * (1.0 - s) / (1.0 - end))
	var paint := func(lv: float) -> Dictionary:
		return {"tint": Color(0.90, 1.0, 1.26) * lv, "r": 0.2, "takes": false}
	var slab := func(a: Vector3, b: Vector3, inside: Vector3, lv: float) -> void:      # 소실점으로 모이는 면. 뒤집힌 피라미드의 안쪽이라 서로 겹쳐도 보이는 데는 맞닿은 데까지다
		var along: Vector3 = (b - a).normalized()
		var n: Vector3 = (inside - along * inside.dot(along)).normalized()
		var side: Vector3 = n.cross(along).normalized()
		var reach: float = (w if absf(inside.y) > 0.5 else h) * 0.5
		k.put(Kit.S.BOX, (a + b) * 0.5 - n, Vector3(reach, 1.0, (b - a).length() * 0.5 + 0.6), Kit.M.PLAIN, (paint.call(lv) as Dictionary).merged({"quat": Basis(side, n, side.cross(n)).get_rotation_quaternion()}))
	var front := func(u0: float, v0: float, u1: float, v1: float, s: float, lv: float, glow: float = 0.0) -> void:      # 앞을 보는 조각
		var a: Vector3 = at.call(u0, v0, s)
		var b: Vector3 = at.call(u1, v1, s)
		var o: Dictionary = paint.call(lv)
		if glow > 0.0:
			o = {"tint": LIT, "b": Vector4(glow * e, 0.0, 0.0, 0.0), "r": 0.1}
		k.block(Vector3(minf(a.x, b.x), minf(a.y, b.y), a.z - 1.6), Vector3(maxf(a.x, b.x), maxf(a.y, b.y), a.z + 0.7), Kit.M.GLOW if glow > 0.0 else Kit.M.PLAIN, o)
	var face := func(u: float, v0: float, v1: float, s0: float, s1: float, lv: float, glow: float = 0.0) -> void:      # 옆벽에 붙은 조각
		var a: Vector3 = at.call(u, v0, s0)
		var b: Vector3 = at.call(u, v1, s1)
		var m0: Vector3 = at.call(u, v0, (s0 + s1) * 0.5)
		var m1: Vector3 = at.call(u, v1, (s0 + s1) * 0.5)
		var o: Dictionary = paint.call(lv)
		if glow > 0.0:
			o = {"tint": LIT, "b": Vector4(glow * e, 0.0, 0.0, 0.0), "r": 0.1}
		k.block(Vector3(minf(a.x, b.x), m0.y, minf(a.z, b.z)), Vector3(maxf(a.x, b.x), m1.y, m0.z + 1.2), Kit.M.GLOW if glow > 0.0 else Kit.M.PLAIN, o)
	var line := func(u0: float, v0: float, s0: float, u1: float, v1: float, s1: float, rad: float, lv: float, glow: float = 0.0) -> void:      # 멀어지며 가늘어지는 줄
		for i in 3:
			var a: Vector3 = at.call(lerpf(u0, u1, float(i) / 3.0), lerpf(v0, v1, float(i) / 3.0), lerpf(s0, s1, float(i) / 3.0))
			var b: Vector3 = at.call(lerpf(u0, u1, float(i + 1) / 3.0), lerpf(v0, v1, float(i + 1) / 3.0), lerpf(s0, s1, float(i + 1) / 3.0))
			var q: float = rad * h * lerpf(s0, s1, (float(i) + 0.5) / 3.0)
			var o: Dictionary = paint.call(lv)
			if glow > 0.0:
				o = {"tint": LIT, "b": Vector4(glow * e, 0.0, 0.0, 0.0), "r": 0.1}
			k.bar(Kit.S.CYL, a, b, q, q, Kit.M.GLOW if glow > 0.0 else Kit.M.PLAIN, o)
	for one in [[1.0, -1.0, float(s_[3])], [0.0, 1.0, float(s_[6])]]:
		var a: Vector3 = at.call(0.5, float(one[0]), 1.0)
		var b: Vector3 = at.call(0.5, float(one[0]), end)
		slab.call(Vector3(r.get_center().x, a.y, a.z), Vector3(r.get_center().x, b.y, b.z), Vector3(0.0, float(one[1]), 0.0), float(one[2]))
	for one in [[0.0, 1.0, float(s_[4])], [1.0, -1.0, float(s_[5])]]:
		var a: Vector3 = at.call(float(one[0]), 0.5, 1.0)
		var b: Vector3 = at.call(float(one[0]), 0.5, end)
		slab.call(Vector3(a.x, r.get_center().y, a.z), Vector3(b.x, r.get_center().y, b.z), Vector3(float(one[1]) * (-1.0 if flip else 1.0), 0.0, 0.0), float(one[2]))
	front.call(-0.05, -0.05, 1.05, 1.05, end, float(s_[7]))
	match what:
		0:
			for q in [[1.0, 0.87], [0.82, 0.71], [0.67, 0.585], [0.555, 0.485], [0.46, 0.405], [0.385, 0.34]]:
				face.call(1.0, 0.30, 0.50, float(q[0]), float(q[1]), 0.0, 0.42)
			line.call(0.985, 0.66, 1.0, 0.985, 0.66, end, 0.016, 0.05)
			line.call(0.80, 0.995, 1.0, 0.80, 0.995, end, 0.016, 0.85)      # 승강장 끝의 흰 줄
			for q in [[1.0, 0.80], [0.80, 0.60], [0.60, 0.44], [0.44, 0.30]]:      # 승강장과 전동차 사이의 틈
				var m: float = (float(q[0]) + float(q[1])) * 0.5
				front.call(0.835, 0.97 - 0.10 * (1.0 - m), 0.99, 1.0, m, 0.02)
			for s in [0.94, 0.62, 0.45]:
				front.call(0.10, 0.0, 0.175, 1.0, float(s), 0.34)
			line.call(0.42, 0.012, 0.96, 0.42, 0.012, 0.32, 0.011, 0.0, 0.62)
		1:
			for u in [0.0, 1.0]:
				var s: float = 1.0
				while s > 0.30:
					var to: float = s * d.randf_range(0.80, 0.88)
					for v in [0.30, 0.58, 0.86]:
						if d.randf() < 0.82:
							face.call(float(u), float(v) - d.randf_range(0.12, 0.23), float(v), s, to + 0.012, d.randf_range(0.10, 0.52))
					s = to
				for v in [0.31, 0.59, 0.87]:
					line.call(float(u) + (0.012 if float(u) < 0.5 else -0.012), float(v), 1.0, float(u) + (0.012 if float(u) < 0.5 else -0.012), float(v), end, 0.011, 0.045)
				for q in [0.97, 0.70, 0.50, 0.37]:
					front.call(float(u) + (0.0 if float(u) < 0.5 else -0.022), 0.0, float(u) + (0.022 if float(u) < 0.5 else 0.0), 1.0, float(q), 0.05)
			front.call(0.30, 0.34, 0.70, 1.0, end + 0.01, 0.04)
			front.call(0.42, 0.0, 0.58, 0.03, 0.56, 0.0, 0.62)
		2:
			for q in [[0.10, 0.24, 0.105, 0.30], [0.075, 0.49, 0.072, 0.22], [0.06, 0.66, 0.045, 0.34]]:
				line.call(float(q[0]), float(q[1]), 1.06, float(q[0]), float(q[1]), end, float(q[2]), float(q[3]))
				for s in [0.86, 0.60, 0.43]:
					line.call(float(q[0]), float(q[1]), float(s), float(q[0]), float(q[1]), float(s) - 0.022, float(q[2]) * 1.28, float(q[3]) * 0.6)
			for q in [[0.88, 0.74, 0.07], [0.58, 0.50, 0.07]]:
				face.call(1.0, 0.26, 1.0, float(q[0]), float(q[1]), float(q[2]))
			front.call(0.30, 0.30, 0.66, 1.0, end + 0.01, 0.05)
			front.call(0.56, 0.0, 0.70, 0.03, 0.66, 0.0, 0.62)
		3:
			for q in [[0.0, 0.88, 0.73], [0.0, 0.57, 0.49], [1.0, 0.72, 0.61], [1.0, 0.44, 0.38]]:
				face.call(float(q[0]), 0.24, 1.0, float(q[1]), float(q[2]), 0.06)
			for q in [0.90, 0.66, 0.50, 0.40]:
				front.call(0.42, 0.0, 0.58, 0.03, float(q), 0.0, 0.62)
			front.call(0.24, 0.20, 0.76, 1.0, end + 0.008, 0.05)
			front.call(0.30, 0.26, 0.70, 1.0, end + 0.016, 0.0, 0.44)
		4:
			for q in [[0.0, 0.16, 0.36, 0.95, 0.80, 0.03, 0.0], [0.0, 0.16, 0.36, 0.72, 0.61, 0.0, 0.32], [0.0, 0.16, 0.36, 0.56, 0.48, 0.03, 0.0], [0.0, 0.56, 1.0, 0.86, 0.74, 0.04, 0.0], [1.0, 0.20, 0.42, 0.90, 0.74, 0.03, 0.0], [1.0, 0.20, 0.42, 0.62, 0.52, 0.03, 0.0]]:
				face.call(float(q[0]), float(q[1]), float(q[2]), float(q[3]), float(q[4]), float(q[5]), float(q[6]))
			front.call(0.265, 0.20, 0.283, 1.0, 0.72, 0.04)
			front.call(0.265, 0.20, 0.45, 0.222, 0.72, 0.04)
			front.call(0.39, 0.222, 0.47, 0.25, 0.72, 0.0, 0.8)
			front.call(0.72, 0.80, 0.94, 1.0, 0.80, 0.15)
			front.call(0.76, 0.70, 0.88, 0.80, 0.80, 0.24)
		5:
			for i in 8:      # 올라가는 계단
				var s: float = 0.95 - 0.052 * float(i)
				front.call(0.20, 0.93 - 0.088 * float(i), 0.80, 1.02 - 0.088 * float(i), s, 0.30 + 0.035 * float(i))
				front.call(0.20, 0.922 - 0.088 * float(i), 0.80, 0.938 - 0.088 * float(i), s + 0.004, 0.75)
			for u in [0.20, 0.80]:
				line.call(float(u), 0.62, 0.95, float(u), 0.02, 0.60, 0.013, 0.05)
				for i in 4:
					var s: float = 0.95 - 0.104 * float(i)
					front.call(float(u) - 0.006, 0.62 - 0.178 * float(i), float(u) + 0.006, 0.93 - 0.176 * float(i), s, 0.05)
			front.call(0.40, 0.0, 0.60, 0.05, 0.60, 0.0, 0.62)
		6:
			for s in [0.96, 0.70, 0.52, 0.39, 0.29]:
				for u in [0.13, 0.87]:
					front.call(float(u) - 0.042, 0.0, float(u) + 0.042, 1.0, float(s), 0.36)
				front.call(0.0, 0.0, 1.0, 0.045, float(s) - 0.012, 0.13)
			front.call(0.24, 0.24, 0.76, 1.0, end + 0.01, 0.0, 0.50)
			line.call(0.5, 0.99, 0.60, 0.5, 0.99, end, 0.05, 0.60)
	var half := Vector2(w * 0.15, 1.6)
	var lamp: Vector3 = at.call(float(s_[8]), float(s_[9]), float(s_[10]))
	k.rect_light(lamp + Vector3(0.0, h * 0.02, 3.6), Vector3(half.x, 0.0, 0.0), Vector3(0.0, 0.0, half.y), Vector3(0.0, 1.0, -0.10), ICE, float(s_[11]) * e * 0.80 * h * h / (4.0 * half.x * half.y), 66.0, 89.5, group)
	k.kind = keep

# 벽에 건 화면 한 벌. 큰 화면 하나와 그 밑의 둘, 옆의 셋이다. x0 은 왼쪽 끝, w 는 너비, y0 과 y1 은 위아래 끝, z 는 화면의 앞면이다.
# on 은 큰 것, 밑의 둘, 옆의 셋(위에서 아래로)의 밝기다. 0 이면 꺼진 유리이고, 음수면 화면을 떼어 낸 자리다. kinds 는 비치는 방의 번호다.
# 켜진 화면들의 유리 [왼쪽, 위, 오른쪽, 아래]를 돌려준다. 어두운 방에서 화면을 끄려면 이것을 rig()["screens"] 에 담는다.
# o: big(큰 화면이 차지하는 너비의 몫 0.56), flip(큰 화면이 오른쪽), power(앞을 비추는 세기 6), group, wall(뒷벽의 z), halo(벽으로 새는 빛), halo_group, feeds(천장에서 내려오는 전선의 x 들), top(천장)
func bank(x0: float, w: float, y0: float, y1: float, z: float, on: Array, kinds: Array, o: Dictionary = {}) -> Array:
	var out: Array = []
	const GAP: float = 5.0
	const RIM: float = 4.0
	var h: float = y1 - y0
	var big: float = w * float(o.get("big", 0.56))
	var tall: float = h * 0.62
	var bx: float = x0 + w - big if bool(o.get("flip", false)) else x0
	var sx: float = x0 if bool(o.get("flip", false)) else x0 + big + GAP
	var half: float = (big - GAP) * 0.5
	var side: float = (h - GAP * 2.0) / 3.0
	var all: Array[Rect2] = [Rect2(bx, y0, big, tall), Rect2(bx, y0 + tall + GAP, half, h - tall - GAP), Rect2(bx + half + GAP, y0 + tall + GAP, half, h - tall - GAP)]
	for i in 3:
		all.append(Rect2(sx, y0 + (side + GAP) * float(i), w - big - GAP, side))
	var group: int = int(o.get("group", 1))
	var lit: float = 0.0
	_open(Vector3(x0, y0, z - 26.0), Vector3(x0 + w, y1, z), {"sides": "lrtb"})
	k.block(Vector3(x0 + 2.0, y0 + 2.0, z - 26.0), Vector3(x0 + w - 2.0, y1 - 2.0, z - 23.4), Kit.M.PLAIN, {"tint": DUSK * 0.8, "r": 0.6, "takes": false})
	for i in all.size():
		var r: Rect2 = all[i]
		var e: float = float(on[i])
		var mid: Vector2 = r.get_center()
		if e < 0.0:      # 떼어 낸 자리. 벽걸이 쇠와 뽑힌 전선만 남았다
			var pale: Rect2 = r.grow(-3.0)
			k.block(Vector3(pale.position.x, pale.position.y, z - 7.0), Vector3(pale.end.x, pale.end.y, z - 3.0), Kit.M.PLAIN, {"tint": SLATE * 1.5, "r": 0.6, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
			for s in [-0.26, 0.26]:
				k.block(Vector3(mid.x + r.size.x * float(s) - 2.6, pale.position.y + 6.0, z - 4.0), Vector3(mid.x + r.size.x * float(s) + 2.6, pale.end.y - 6.0, z - 1.0), Kit.M.PLAIN, {"tint": SLATE * 0.55, "r": 0.5, "takes": false})
			p.sag(Vector3(mid.x - r.size.x * 0.1, mid.y - 6.0, z - 1.4), Vector3(mid.x + r.size.x * 0.1, mid.y - 6.0, z - 1.4), r.size.y * 0.30, 1.5, DUSK * 0.6)
			continue
		if e <= 0.0:
			k.block(Vector3(r.position.x, r.position.y, z - 24.0), Vector3(r.end.x, r.end.y, z - 1.4), Kit.M.PLAIN, {"tint": DUSK, "r": 1.6, "takes": false})
		for s in [[r.position.x, r.position.y, r.end.x, r.position.y + RIM], [r.position.x, r.end.y - RIM, r.end.x, r.end.y], [r.position.x, r.position.y, r.position.x + RIM, r.end.y], [r.end.x - RIM, r.position.y, r.end.x, r.end.y]]:
			k.block(Vector3(float(s[0]), float(s[1]), z - (24.0 if e > 0.0 else 6.0)), Vector3(float(s[2]), float(s[3]), z), Kit.M.PLAIN, {"tint": DUSK * (1.5 if e > 0.0 else 4.2), "r": 0.8, "takes": false})
		var glass: Rect2 = r.grow(-RIM)
		if e > 0.0:
			out.append([glass.position.x, glass.position.y, glass.end.x, glass.end.y])
			view(glass, z - 1.5, int(kinds[i]), e, int(o.get("view", 64)))
			lit += r.get_area() * e
			k.rect_light(Vector3(mid.x, mid.y, z + 2.5), Vector3(glass.size.x * 0.48, 0.0, 0.0), Vector3(0.0, glass.size.y * 0.48, 0.0), Vector3(0.0, 0.20, 1.0), ICE, float(o.get("power", 6.0)) * e, 58.0, 88.0, group)
		else:
			k.block(Vector3(glass.position.x, glass.position.y, z - 3.0), Vector3(glass.end.x, glass.end.y, z - 1.2), Kit.M.STEEL, {"tint": Color(0.026, 0.029, 0.038), "b": Vector4(-0.9, 0.0, 0.0, 0.0), "r": 0.1, "takes": false})
	_shut()
	if lit > 0.0 and float(o.get("halo", 0.0)) > 0.0:
		k.rect_light(Vector3(x0 + w * 0.5, (y0 + y1) * 0.5, z - 28.0), Vector3(w * 0.5 - 8.0, 0.0, 0.0), Vector3(0.0, h * 0.5 - 8.0, 0.0), Vector3(0.0, 0.0, -1.0), ICE, float(o["halo"]) * lit / (w * h), 55.0, 89.0, int(o.get("halo_group", group)))
	for e in o.get("feeds", []):      # 천장에서 내려오는 전선 다발
		var d: RandomNumberGenerator = dice(Vector3(float(e), y0, z))
		k.card(z - 14.0)
		var x: float = float(e)
		for i in d.randi_range(2, 4):
			var r: float = d.randf_range(1.2, 2.4)
			k.bar(Kit.S.CYL, Vector3(x + r, float(o.get("top", 112.0)) - 2.0, z - 14.0), Vector3(x + r + d.randf_range(-3.0, 3.0), y0 + 8.0, z - 14.0), r, r, Kit.M.PLAIN, {"tint": DUSK * d.randf_range(0.6, 1.3), "takes": false, "r": 0.1})
			x += r * 2.0 + 0.3
		k.uncard()
	return out

# ── 매단 발판 ───────────────────────────────────────────────

# 천장에 네 가닥의 쇠막대로 매단 점검대. 화면을 갈아 끼울 때 올라서는 자리라 바닥은 무늬 없는 판이다. at 은 쇠막대의 x 들이다.
func gondola(x0: float, x1: float, y: float, top: float, at: Array, z0: float = -66.0, z1: float = 6.4) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, z0, z1, {"solid": true})
	for e in at:
		var x: float = float(e)
		k.bar(Kit.S.CHANNEL, Vector3(x, y + 9.0, z0 - 3.0), Vector3(x, y + 9.0, z1 - 4.0), 3.0, 1.8, Kit.M.PLAIN, {"tint": DUSK * 1.4, "a": Vector4(0.8, 0.0, 0.0, 0.0), "takes": false})
		for z in [z0 - 1.0, z1 - 6.0]:
			k.card(float(z) + 1.0)
			k.bar(Kit.S.CYL, Vector3(x, top, float(z)), Vector3(x, y + 11.6, float(z)), 1.2, 1.2, Kit.M.PLAIN, {"tint": DUSK * 0.9, "takes": false})
			k.block(Vector3(x - 4.0, top, float(z) - 4.0), Vector3(x + 4.0, top + 1.6, float(z) + 1.0), Kit.M.PLAIN, {"tint": DUSK * 1.4, "r": 0.4, "takes": false})
			k.bar(Kit.S.CYL, Vector3(x, y + 9.0, float(z)), Vector3(x, y + 13.0, float(z)), 2.2, 2.2, Kit.M.PLAIN, {"tint": DUSK * 1.4, "takes": false})
			k.uncard()
	p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 2.0, 33.0, 52.0, Color(0.026, 0.027, 0.031), 1.2, true)
	settle(was)

# ── 조작대와 의자 ─────────────────────────────────────────

# 조작대. 앉은 사람은 이쪽에 등을 보이고 화면 벽을 보므로, 이쪽에서는 무릎이 들어가는 칸과 책상 위의 작은 화면이 보인다. x0 과 x1 은 양 끝, z 는 이쪽 끝이다.
# o: deep(66), high(바닥에서 윗판까지 62), legs(서랍장 [왼쪽 x, 너비]들), sets(책상 위의 화면 [x, 반 너비, 밝기, 비치는 방]들), keys(불이 든 단추 줄 [x, 단추의 수]들), tint
func console(x0: float, x1: float, foot: float, z: float, o: Dictionary = {}) -> void:
	var deep: float = float(o.get("deep", 66.0))
	var y: float = foot - float(o.get("high", 62.0))
	var tint: Color = o.get("tint", NAVY)
	var flat: Dictionary = {"tint": tint, "r": 1.0, "takes": false}
	k.solid(Vector3(x0 + 3.0, y - 21.0, z - deep), Vector3(x1 - 3.0, foot - SOLE, z - deep + 16.0), Kit.M.PLAIN, flat.merged({"tint": tint * 0.7}, true), {"sides": "lrt"})      # 뒤의 세운 판. 계기가 달려 있다
	k.solid(Vector3(x0, y, z - deep + 12.0), Vector3(x1, y + 5.0, z), Kit.M.PLAIN, flat.merged({"tint": DUSK * 0.42}, true), {"sides": "lrt"})
	for e in o.get("legs", []):
		var a: float = float(e[0])
		var w: float = float(e[1])
		_open(Vector3(a, y + 5.0, z - deep + 14.0), Vector3(a + w, foot - SOLE, z - 3.0), {"sides": "lr"})
		k.block(Vector3(a, y + 5.0, z - deep + 14.0), Vector3(a + w, foot - SOLE, z - 4.0), Kit.M.PLAIN, flat)
		for i in 3:
			var q: float = y + 9.0 + 17.0 * float(i)
			k.block(Vector3(a + 2.0, q, z - 5.0), Vector3(a + w - 2.0, q + 15.0, z - 3.2), Kit.M.PLAIN, flat.merged({"tint": tint * 1.25}, true))
			k.block(Vector3(a + w * 0.5 - 6.0, q + 3.0, z - 3.6), Vector3(a + w * 0.5 + 6.0, q + 4.6, z - 3.0), Kit.M.PLAIN, flat.merged({"tint": tint * 0.3}, true))
		_shut()
	var face: float = z - deep + 16.0
	var keep: int = k.kind
	for e in o.get("keys", []):
		var d: RandomNumberGenerator = dice(Vector3(float(e[0]), y, z))
		var x: float = float(e[0])
		k.card(face + 0.8)
		for i in int(e[1]):
			var on: bool = d.randf() < 0.55
			k.kind = Kit.LENS if on else keep
			k.block(Vector3(x, y - 13.0, face - 0.4), Vector3(x + 5.0, y - 9.6, face + 0.8), Kit.M.GLOW if on else Kit.M.PLAIN, {"tint": LIT if on else SLATE, "b": Vector4(d.randf_range(0.16, 0.34), 0.0, 0.0, 0.0), "r": 0.1, "takes": false})
			x += 7.4 if d.randf() < 0.7 else 17.0
		k.kind = keep
		k.uncard()
	for e in o.get("sets", []):      # 책상 위의 작은 화면
		var x: float = float(e[0])
		var w: float = float(e[1])
		var at: float = z - deep + 34.0
		var tall: float = w * 1.18
		k.card(at)
		k.block(Vector3(x - 1.8, y - 10.0, at - 7.0), Vector3(x + 1.8, y, at - 3.0), Kit.M.PLAIN, flat.merged({"tint": DUSK}, true))
		k.block(Vector3(x - 8.0, y - 1.6, at - 10.0), Vector3(x + 8.0, y, at + 2.0), Kit.M.PLAIN, flat.merged({"tint": DUSK}, true))
		k.block(Vector3(x - w, y - 8.0 - tall, at - 4.0), Vector3(x + w, y - 8.0, at - 0.6), Kit.M.PLAIN, flat.merged({"tint": DUSK * 1.2}, true))
		var glass := Rect2(x - w + 2.0, y - 6.0 - tall, w * 2.0 - 4.0, tall - 4.0)
		if float(e[2]) > 0.0:
			feed(glass, at - 0.9, int(e[3]), float(e[2]))
			k.rect_light(Vector3(x, y - 8.0 - tall * 0.5, at + 2.4), Vector3(w * 0.8, 0.0, 0.0), Vector3(0.0, tall * 0.4, 0.0), Vector3(0.0, 0.25, 1.0), ICE, float(o.get("glow", 7.0)) * float(e[2]), 50.0, 86.0, int(o.get("group", 1)))
		else:
			k.block(Vector3(glass.position.x, glass.position.y, at - 1.2), Vector3(glass.end.x, glass.end.y, at - 0.4), Kit.M.STEEL, {"tint": Color(0.050, 0.055, 0.070), "b": Vector4(-0.9, 0.0, 0.0, 0.0), "r": 0.1, "takes": false})
		k.uncard()

# 바퀴 달린 의자. 등을 이쪽으로 보인다. turn 은 돌아앉은 각도(도)다.
func seat(x: float, foot: float, z: float, turn: float = 0.0, tint: Color = SLATE * 0.8) -> void:
	var o: Dictionary = {"tint": tint, "r": 1.6, "takes": false, "rot": Vector3(0.0, turn, 0.0)}
	var a: float = deg_to_rad(turn)
	var on := func(q: Vector3) -> Vector3: return Vector3(x + q.x * cos(a) + q.z * sin(a), foot - q.y, z - q.x * sin(a) + q.z * cos(a))
	k.card(z)
	k.put(Kit.S.BOX, on.call(Vector3(0.0, 33.0, 9.0)), Vector3(9.6, 12.0, 1.7), Kit.M.PLAIN, o.merged({"r": 1.6}, true))
	k.put(Kit.S.BOX, on.call(Vector3(0.0, 49.0, 9.6)), Vector3(6.0, 3.6, 1.6), Kit.M.PLAIN, o.merged({"r": 1.5}, true))      # 머리 받침
	k.put(Kit.S.BOX, on.call(Vector3(0.0, 30.0, 10.2)), Vector3(1.3, 17.0, 0.8), Kit.M.PLAIN, o.merged({"tint": tint * 0.7}, true))
	k.put(Kit.S.BOX, on.call(Vector3(0.0, 17.0, 0.0)), Vector3(10.0, 2.0, 9.2), Kit.M.PLAIN, o)
	for s in [-1.0, 1.0]:
		k.put(Kit.S.BOX, on.call(Vector3(11.2 * float(s), 25.0, 1.0)), Vector3(1.2, 1.0, 6.4), Kit.M.PLAIN, o.merged({"r": 0.7}, true))
		k.put(Kit.S.BOX, on.call(Vector3(11.2 * float(s), 21.0, 1.0)), Vector3(0.8, 4.0, 1.0), Kit.M.PLAIN, o.merged({"r": 0.4}, true))
	k.bar(Kit.S.CYL, Vector3(x, foot - 15.0, z), Vector3(x, foot - 4.0, z), 1.7, 1.7, Kit.M.PLAIN, {"tint": tint * 1.2, "takes": false})
	for i in 5:
		var q: float = a + TAU * (float(i) + 0.25) / 5.0
		var end := Vector3(x + cos(q) * 11.0, foot - 3.0, z + sin(q) * 11.0)
		k.bar(Kit.S.BOX, Vector3(x, foot - 5.0, z), end, 1.1, 0.9, Kit.M.PLAIN, {"tint": tint, "takes": false, "r": 0.4})
		k.put(Kit.S.BALL, end + Vector3(0.0, 1.2, 0.0), Vector3(1.6, 1.6, 1.6), Kit.M.PLAIN, {"tint": tint * 0.5, "takes": false})
	k.uncard()

# ── 바닥 아래 ─────────────────────────────────────────────

# 바닥판의 이음매. of 는 바닥의 덩어리 번호, seams 는 앞뒤로 난 이음매의 x 들, rows 는 가로 이음매의 z 들, vents 는 바람구멍이 난 판 [x, z, 반 너비, 반 깊이]들이다.
func tiles(of: int, map: Dictionary, back: float, edge: float, seams: Array, rows: Array, vents: Array = []) -> void:
	var wide: float = (map["world_size"] as Vector2).x
	var gy: float = MapData.ground_y(map)
	k.reopen(of)
	for x in seams:
		k.block(Vector3(float(x) - 0.6, gy - 0.12, back), Vector3(float(x) + 0.6, gy + 1.0, edge - 4.0), Kit.M.PLAIN, DULL)
	for z in rows:
		k.block(Vector3(-300.0, gy - 0.12, float(z) - 0.7), Vector3(wide + 180.0, gy + 1.0, float(z) + 0.7), Kit.M.PLAIN, DULL)
	for e in vents:
		var n: int = 7
		for i in n:
			var z: float = float(e[1]) - float(e[3]) + float(e[3]) * 2.0 * (float(i) + 0.5) / float(n)
			k.block(Vector3(float(e[0]) - float(e[2]), gy - 0.14, z - float(e[3]) * 0.09), Vector3(float(e[0]) + float(e[2]), gy + 1.0, z + float(e[3]) * 0.09), Kit.M.PLAIN, DULL)
	k.close()

# 이중 바닥의 밑. 바닥판을 가는 받침이 들고 있고, 그 사이의 낮은 틈으로 굵은 전선 다발이 지나간다. 전선은 왼쪽에서 들어와 조작대마다 하나씩 위로 올라가므로 오른쪽으로 갈수록 준다.
# 바닥에 난 바람구멍(lamps)으로 위의 화면 빛이 새어 내려온다. lamp 는 그 빛의 묶음, fill_ 은 고인 빛의 묶음이다.
# o: thick(바닥판의 두께 16), deep(틈의 높이 104), lines([z, 반지름, 위로 올라가는 x, 바닥에서 띄운 높이]들), tray(선반 [z, 폭, 바닥에서 띄운 높이, 오른쪽 끝]), lamps([x, z, 세기]들), feet(앞줄 받침의 x 들)
func under_tiles(map: Dictionary, lamp: int, fill_: int, o: Dictionary = {}) -> void:
	const WALL: float = -330.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 16.0))
	var bed: float = foot + float(o.get("deep", 104.0))
	var was: String = k.zone
	k.zone = "low"
	var hull: Dictionary = {"tint": NAVY * 1.1, "b": Vector4(0.4, 0.0, 0.0, 0.0), "r": 0.8, "seed": 71, "takes": true}
	k.solid(Vector3(-400.0, foot - 6.0, WALL - 40.0), Vector3(wide + 200.0, bed + 30.0, WALL), Kit.M.PLAIN, hull)
	k.solid(Vector3(-400.0, bed, WALL), Vector3(wide + 200.0, bed + 260.0, 4.0), Kit.M.CONCRETE, {"tint": NAVY * 1.5, "b": Vector4(260.0, 0.0, 0.7, 0.5), "r": 1.6, "wear": 0.5, "seed": 72}, {"sides": "t"})
	for z in [-24.0, -168.0]:      # 바닥판을 받치는 보
		k.card(float(z))
		k.block(Vector3(-400.0, foot - 1.0, float(z) - 7.0), Vector3(wide + 200.0, foot + 7.0, float(z)), Kit.M.PLAIN, {"tint": NAVY * 1.7, "r": 0.8, "takes": false})
		k.uncard()
	for row in 2:
		var z: float = [-24.0, -168.0][row]
		for e in o.get("feet", []):
			var x: float = float(e) + 61.0 * float(row)
			k.card(z)
			k.bar(Kit.S.CYL, Vector3(x, foot + 6.0, z - 3.5), Vector3(x, bed - 1.0, z - 3.5), 2.3, 2.3, Kit.M.PLAIN, {"tint": NAVY * 1.0, "takes": false})
			k.block(Vector3(x - 9.0, bed - 2.4, z - 12.0), Vector3(x + 9.0, bed, z + 2.0), Kit.M.PLAIN, {"tint": NAVY * 1.0, "r": 0.5, "takes": false})
			k.bar(Kit.S.CYL, Vector3(x, foot + 9.0, z - 3.5), Vector3(x, foot + 15.0, z - 3.5), 4.2, 4.2, Kit.M.PLAIN, {"tint": NAVY * 0.9, "takes": false})
			k.uncard()
	if o.has("tray"):      # 전선을 얹은 선반. 받침에 걸려 있다
		var e: Array = o["tray"]
		var y: float = bed - float(e[2])
		k.solid(Vector3(-400.0, y, float(e[0]) - float(e[1])), Vector3(float(e[3]), y + 2.4, float(e[0])), Kit.M.PLAIN, {"tint": NAVY * 1.5, "r": 0.5, "takes": false}, {"sides": "t"})
		k.card(float(e[0]))
		k.block(Vector3(-400.0, y - 5.0, float(e[0]) - 1.6), Vector3(float(e[3]), y + 4.0, float(e[0])), Kit.M.PLAIN, {"tint": NAVY * 1.5, "r": 0.5, "takes": false})
		k.uncard()
	for e in o.get("lines", []):
		var z: float = float(e[0])
		var r: float = float(e[1])
		var to: float = float(e[2])
		var d: RandomNumberGenerator = dice(Vector3(to, z, r))
		var tint: Color = NAVY * d.randf_range(0.8, 1.7)
		var y: float = bed - r - (float(e[3]) if (e as Array).size() > 3 else 0.0)
		var from := Vector3(-380.0, y, z)
		k.card(z + r * 0.7)
		while from.x < to - 0.5:
			var next := Vector3(minf(from.x + d.randf_range(110.0, 230.0), to), y, z + d.randf_range(-6.0, 6.0))
			if to - next.x < 60.0:
				next.x = to
			k.bar(Kit.S.CYL, from, next, r, r, Kit.M.PLAIN, {"tint": tint, "takes": false, "r": 0.1})
			k.put(Kit.S.BALL, next, Vector3(r, r, r), Kit.M.PLAIN, {"tint": tint, "takes": false})
			if d.randf() < 0.8:      # 다발을 묶은 띠
				var q: Vector3 = from.lerp(next, d.randf_range(0.3, 0.7))
				k.bar(Kit.S.CYL, q - Vector3(1.6, 0.0, 0.0), q + Vector3(1.6, 0.0, 0.0), r + 0.7, r + 0.7, Kit.M.PLAIN, {"tint": tint * 0.4, "takes": false})
			from = next
		run([from, Vector3(to + r * 3.4, y, from.z), Vector3(to + r * 3.4, foot - 2.0, from.z)], r, {"tint": tint, "mat": Kit.M.PLAIN, "bend": r * 3.2})
		k.uncard()
	for e in o.get("lamps", []):
		k.rect_light(Vector3(float(e[0]), foot + 1.0, float(e[1])), Vector3(20.0, 0.0, 0.0), Vector3(0.0, 0.0, 14.0), Vector3(0.0, 1.0, 0.0), ICE, float(e[2]), 34.0, 70.0, lamp)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * (float(i) + 0.5), foot + 24.0, 170.0), Vector3(146.0, 0.0, 0.0), Vector3(0.0, 20.0, 14.0), Vector3(0.0, 0.26, -0.96), ICE, float(o.get("dim", 0.40)), 60.0, 86.0, fill_)
	k.zone = was

# ── 통제실의 유리창 ───────────────────────────────────────

# 벽에 뚫은 긴 창의 틀. x0 과 x1 은 창의 양 끝, y0 은 윗변, y1 은 문턱, z 는 벽의 앞면이다. posts 는 세로 살의 x 들이고 간격은 고르지 않게 적는다. rails 는 가로 살의 y 들이다.
# 창의 뒤에서 등을 비추면 이 살들의 그림자가 바닥에 창 모양으로 떨어진다. 벽에 뚫을 네모를 돌려준다.
func casement(x0: float, x1: float, y0: float, y1: float, z: float, posts: Array, rails: Array = [], thick: float = 34.0, tint: Color = SLATE) -> Rect2:
	var o: Dictionary = {"tint": tint * 0.85, "r": 1.0, "takes": false}
	k.solid(Vector3(x0 - 10.0, y0 - 10.0, z - thick), Vector3(x0, y1 + 10.0, z + 5.0), Kit.M.PLAIN, o, {"sides": "r"})
	k.solid(Vector3(x1, y0 - 10.0, z - thick), Vector3(x1 + 10.0, y1 + 10.0, z + 5.0), Kit.M.PLAIN, o, {"sides": "l"})
	k.solid(Vector3(x0, y0 - 10.0, z - thick), Vector3(x1, y0, z + 5.0), Kit.M.PLAIN, o, {"sides": "b"})
	k.solid(Vector3(x0 - 16.0, y1, z - thick), Vector3(x1 + 16.0, y1 + 10.0, z + 12.0), Kit.M.PLAIN, o.merged({"tint": tint * 0.7}, true), {"sides": "t"})
	for x in posts:
		k.solid(Vector3(float(x) - 6.0, y0, z - 22.0), Vector3(float(x) + 6.0, y1, z - 2.0), Kit.M.PLAIN, o, {"sides": "lr"})
	k.card(z - 6.0)
	for y in rails:
		k.block(Vector3(x0, float(y) - 5.0, z - 18.0), Vector3(x1, float(y) + 5.0, z - 6.0), Kit.M.PLAIN, o)
	k.uncard()
	return Rect2(x0, y0, x1 - x0, y1 - y0)

# 벽에 건 화면 하나. r 은 테까지의 네모, z 는 앞면, e 는 밝기(0 이면 꺼짐)다. power 를 적으면 앞을 비춘다. pics 는 화면 속 방을 비추는 등의 묶음이다.
func monitor(r: Rect2, z: float, kind: int, e: float, power: float = 0.0, group: int = 1, pics: int = 64) -> void:
	k.card(z)
	var glass: Rect2 = r.grow(-4.0)
	var rim: Dictionary = {"tint": DUSK * (1.4 if e > 0.0 else 4.0), "r": 0.8, "takes": false}
	k.block(Vector3(r.position.x, r.position.y, z - 16.0), Vector3(r.end.x, r.end.y, z - (14.0 if e > 0.0 else 1.0)), Kit.M.PLAIN, {"tint": DUSK, "r": 1.0, "takes": false})
	for s in [[r.position.x, r.position.y, r.end.x, glass.position.y], [r.position.x, glass.end.y, r.end.x, r.end.y], [r.position.x, r.position.y, glass.position.x, r.end.y], [glass.end.x, r.position.y, r.end.x, r.end.y]]:
		k.block(Vector3(float(s[0]), float(s[1]), z - 15.0), Vector3(float(s[2]), float(s[3]), z), Kit.M.PLAIN, rim)
	if e > 0.0:
		view(glass, z - 1.5, kind, e, pics, 11.0)
		if power > 0.0:
			k.rect_light(Vector3(r.get_center().x, r.get_center().y, z + 3.0), Vector3(glass.size.x * 0.48, 0.0, 0.0), Vector3(0.0, glass.size.y * 0.48, 0.0), Vector3(0.0, 0.2, 1.0), ICE, power * e, 58.0, 88.0, group)
	else:
		k.block(Vector3(glass.position.x, glass.position.y, z - 3.0), Vector3(glass.end.x, glass.end.y, z - 0.6), Kit.M.STEEL, {"tint": Color(0.026, 0.029, 0.038), "b": Vector4(-0.9, 0.0, 0.0, 0.0), "r": 0.1, "takes": false})
	k.uncard()

# 천장에서 내려온 띠쇠 둘이 뒤에서 받쳐 든 발판. 앞쪽은 띠쇠에서 뻗은 팔이 떠받친다. y 는 밟는 윗면, top 은 천장이다.
func hooks(x0: float, x1: float, y: float, top: float, z0: float = -66.0, z1: float = 6.4) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, z0, z1, {"solid": true})
	var o: Dictionary = {"tint": DUSK * 1.6, "r": 0.5, "takes": false}
	for e in [x0 + 28.0, x1 - 28.0]:
		var x: float = float(e)
		k.card(z0 - 2.0)
		k.block(Vector3(x - 3.6, top + SOLE, z0 - 5.0), Vector3(x + 3.6, y + 34.0, z0 - 2.0), Kit.M.PLAIN, o)
		k.block(Vector3(x - 11.0, top + SOLE, z0 - 10.0), Vector3(x + 11.0, top + 5.0, z0 - 1.0), Kit.M.PLAIN, o.merged({"tint": DUSK * 2.0}, true))
		k.uncard()
		k.bar(Kit.S.BOX, Vector3(x, y + 8.0, z0 - 3.0), Vector3(x, y + 8.0, z1 - 8.0), 2.6, 3.6, Kit.M.PLAIN, o)
		k.bar(Kit.S.BOX, Vector3(x, y + 31.0, z0 - 3.0), Vector3(x, y + 12.0, z1 - 26.0), 2.0, 2.0, Kit.M.PLAIN, o)
	p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 3.0, 33.0, 52.0, Color(0.026, 0.027, 0.031), 1.2, true)
	settle(was)

# ── 축전지실 ──────────────────────────────────────────────

# 축전지 한 줄. 통제실은 전기가 끊겨도 꺼지면 안 되므로 아래층에 축전지를 쌓아 둔다. 유리 항아리 같은 칸마다 단자가 둘이고, 옆 칸과 띠쇠로 이어져 있다.
func _cells(x0: float, x1: float, y: float, z: float, d: RandomNumberGenerator) -> void:
	const W: float = 25.0
	const H: float = 38.0
	var many: int = int((x1 - x0 - 6.0) / W)
	x0 += (x1 - x0 - W * float(many)) * 0.5 - 3.0      # 남는 자리는 양 끝에 나눈다
	_open(Vector3(x0 + 3.0, y - H, z - 42.0), Vector3(x0 + 3.0 + W * float(many), y, z), {"sides": "tlr", "tol": 5.0})
	k.block(Vector3(x0 + 3.0, y - H + 2.0, z - 40.0), Vector3(x0 + 3.0 + W * float(many), y, z - 6.0), Kit.M.PLAIN, {"tint": DUSK * 0.5, "r": 0.4, "takes": false})
	for i in many:
		var x: float = x0 + 3.0 + W * float(i)
		var t: Color = SLATE * d.randf_range(0.50, 0.66)
		k.block(Vector3(x + 1.0, y - H + 5.0, z - 40.0), Vector3(x + W - 1.0, y, z - 1.0), Kit.M.PLAIN, {"tint": t, "r": 1.8, "takes": false})
		k.block(Vector3(x + 2.6, y - 25.0, z - 1.6), Vector3(x + W - 2.6, y - 4.0, z - 0.4), Kit.M.PLAIN, {"tint": t * 2.3, "r": 0.6, "takes": false})      # 전해액이 찬 데
		k.block(Vector3(x + 0.4, y - H + 2.0, z - 41.0), Vector3(x + W - 0.4, y - H + 6.0, z), Kit.M.PLAIN, {"tint": DUSK * 1.2, "r": 0.8, "takes": false})
		if i < many - 1:
			k.block(Vector3(x + W * 0.7, y - H - 1.2, z - (13.0 if i % 2 == 0 else 32.0)), Vector3(x + W * 1.3, y - H + 1.6, z - (8.0 if i % 2 == 0 else 27.0)), Kit.M.PLAIN, {"tint": SLATE * 3.0, "r": 0.4, "takes": false})
	_shut()

# 통제실 밑의 축전지실. racks 는 [왼쪽, 오른쪽, 단의 수]들, lamps 는 [x, 세기]들, piers 는 바닥판을 받치는 기둥의 x 들이다. o: thick(바닥판의 두께 44), deep(방의 높이 156), dim
func batteries(map: Dictionary, lamp: int, fill_: int, o: Dictionary = {}) -> void:
	const WALL: float = -300.0
	const FACE: float = -96.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 44.0))
	var bed: float = foot + float(o.get("deep", 156.0))
	var was: String = k.zone
	k.zone = "low"
	var hull: Dictionary = {"tint": NAVY * 1.2, "b": Vector4(0.4, 0.0, 0.0, 0.0), "r": 0.8, "seed": 81, "takes": true}
	k.solid(Vector3(-400.0, foot - 6.0, WALL - 40.0), Vector3(wide + 200.0, bed + 30.0, WALL), Kit.M.PLAIN, hull)
	k.solid(Vector3(-400.0, bed, WALL), Vector3(wide + 200.0, bed + 220.0, 4.0), Kit.M.PLAIN, hull.merged({"tint": NAVY * 1.3, "seed": 82}, true), {"sides": "t"})
	for e in o.get("piers", []):
		var x: float = float(e)
		k.solid(Vector3(x - 17.0, foot - 2.0, -210.0), Vector3(x + 17.0, bed - SOLE, -168.0), Kit.M.PLAIN, hull.merged({"tint": NAVY * 1.5}, true), {"sides": "lr"})
	for e in o.get("racks", []):
		var x0: float = float(e[0])
		var x1: float = float(e[1])
		var d: RandomNumberGenerator = dice(Vector3(x0, bed, x1))
		var steel_: Dictionary = {"tint": NAVY * 1.9, "r": 0.6, "takes": false}
		for i in int(e[2]):
			var y: float = bed - 13.0 - 58.0 * float(i)
			_cells(x0 + 4.0, x1 - 4.0, y, FACE - 6.0, d)
			k.card(FACE - 2.0)
			k.block(Vector3(x0, y + 0.4, FACE - 8.0), Vector3(x1, y + 5.4, FACE - 2.0), Kit.M.PLAIN, steel_)
			k.uncard()
		k.card(FACE)
		var x: float = x0 + 2.0
		while x < x1 + 1.0:
			k.block(Vector3(x - 2.6, bed - 58.0 * float(e[2]) + 44.0, FACE - 6.0), Vector3(x + 2.6, bed - SOLE, FACE), Kit.M.PLAIN, steel_)
			x += (x1 - x0 - 4.0) / maxf(roundf((x1 - x0) / 150.0), 1.0)
		k.uncard()
	for e in o.get("lamps", []):
		p.tube(Vector3(float(e[0]), foot + 5.0, -72.0), 20.0, float(e[1]), lamp, ICE)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * (float(i) + 0.5), foot + 24.0, 170.0), Vector3(146.0, 0.0, 0.0), Vector3(0.0, 20.0, 14.0), Vector3(0.0, 0.26, -0.96), ICE, float(o.get("dim", 0.40)), 60.0, 86.0, fill_)
	k.zone = was

# ── 검증 게이트 ───────────────────────────────────────────

# 앞을 보는 둥근 테. big 은 바깥 반지름, small 은 안쪽 반지름, z 는 앞면, thick 은 앞뒤 두께다. 제 깊이의 그림에 담는다.
func hoop(x: float, y: float, z: float, big: float, small: float, thick: float, tint: Color, o: Dictionary = {}) -> void:
	k.card(z)
	k.put(Kit.S.TUBE, Vector3(x, y, z - thick * 0.5), Vector3(big, thick * 0.5, big), int(o.get("mat", Kit.M.PLAIN)), {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint, "a": Vector4(big - small, 0.0, 0.0, 0.0), "b": o.get("b", Vector4.ZERO), "r": float(o.get("r", 1.0)), "takes": false})
	k.uncard()

# 둥근 금고문 모양의 검증 게이트. 앞테 뒤로 구멍 뚫린 둥근 판이 여러 장 겹쳐 물러나고, 판마다 뒤에 숨은 등이 다음 판을 비춘다. 뒤로 갈수록 구멍이 작아서 어디서 보아도 사이로 옆벽이 드러나지 않고,
# 카메라가 지나가면 겹친 판이 저마다 다르게 움직인다. 구멍들은 밑이 가지런해서 그 위로 사람이 걸어 들어가는 길이 놓인다. 안쪽일수록 밝고, 맨 안쪽의 빛이 구멍을 지나 복도의 바닥까지 나온다.
# x 와 y 는 가운데, z 는 벽의 앞면, r 은 앞테의 안쪽 반지름, wall 은 게이트가 난 벽 [왼쪽, 오른쪽, 위, 아래]다.
# o: plates(판의 수 5), step(판마다 줄어드는 반지름 15), gap(판과 판의 앞뒤 사이 60), glow(판을 비추는 세기 3.6), core(맨 안쪽의 밝기 0.20), line(앞테를 도는 판독 띠의 밝기 0.62), out(복도로 나오는 빛의 세기), group(판을 비추는 빛의 묶음), out_group, rams(잠금쇠의 각도들), tint
# 못 지나가는 게이트는 glow 와 core 와 line 을 0 으로 두어 불을 끄고 grille 로 막는다. 안쪽이 환하면 배경의 구멍이 진짜 문보다 문처럼 보인다.
func iris(x: float, y: float, z: float, r: float, wall: Array, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", SLATE)
	var many: int = int(o.get("plates", 5))
	var step: float = float(o.get("step", 15.0))
	var gap: float = float(o.get("gap", 60.0))
	var group: int = int(o.get("group", 1))
	var cx: float = (float(wall[0]) + float(wall[1])) * 0.5
	var cy: float = (float(wall[2]) + float(wall[3])) * 0.5
	k.card(z)
	k.put(Kit.S.HOLED, Vector3(cx, cy, z - 16.0), Vector3((float(wall[1]) - float(wall[0])) * 0.5, (float(wall[3]) - float(wall[2])) * 0.5, 16.0), Kit.M.PLAIN,
		{"tint": tint * 0.9, "r": 0.5, "a": Vector4(x - cx, y - cy, r + 26.0, 0.0), "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": true, "seed": 91})
	k.uncard()
	# 앞테. 두 단으로 벽에서 나와 있다
	hoop(x, y, z + 12.0, r + 48.0, r + 14.0, 9.0, tint * 0.75)
	hoop(x, y, z + 28.0, r + 38.0, r, 9.0, tint * 1.15, {"r": 3.0})
	k.card(z + 28.0)
	for i in 16:      # 잠금쇠가 드나드는 홈
		var a: float = TAU * (float(i) + 0.5) / 16.0
		k.put(Kit.S.BOX, Vector3(x + cos(a) * (r + 20.0), y + sin(a) * (r + 20.0), z + 28.0), Vector3(11.0, 5.4, 0.5), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, rad_to_deg(a)), "tint": DUSK * 0.4, "r": 0.4, "takes": false})
	k.uncard()
	for i in many:
		var before: float = r - step * float(i)      # 바로 앞 구멍의 반지름
		var was := Vector2(x, y + r - before)         # 바로 앞 구멍의 가운데
		var at: float = z - 40.0 - gap * float(i)
		var from: float = z + 16.0 if i == 0 else at + gap - 8.0      # 바로 앞 판의 뒤
		hoop(x, y + r - before + step, at, before + 52.0, before - step, 6.0, tint * lerpf(1.5, 1.1, float(i) / float(many)), {"r": 1.2})
		for j in (8 if float(o.get("glow", 3.6)) > 0.0 else 0):
			var a: float = TAU * (float(j) + 0.25 + 0.5 * float(i % 2)) / 8.0
			var way := Vector3(cos(a), sin(a), 0.0)
			k.rect_light(Vector3(was.x, was.y, from) + way * (before + 14.0), Vector3(-way.y, way.x, 0.0) * (PI * (before + 14.0) / 8.0 * 0.86), way * 5.0, Vector3(0.0, 0.0, -1.0) - way * 0.35, ICE, float(o.get("glow", 3.6)) * lerpf(0.55, 1.5, float(i) / float(maxi(many - 1, 1))), 62.0, 89.0, group)
	# 맨 안쪽. 밝은 안개로 차 있다
	var last: float = r - step * float(many)
	var deep: float = z - 40.0 - gap * float(many - 1)
	var keep: int = k.kind
	k.kind = Kit.LENS
	hoop(x, y, z + 21.0, r + 1.0, r - 3.2, 2.0, LIT, {"mat": Kit.M.GLOW, "b": Vector4(float(o.get("line", 0.62)), 0.0, 0.0, 0.0), "r": 0.2})      # 앞테의 안쪽을 도는 판독 띠. 문의 둘레가 이 줄로 읽힌다
	k.card(deep - 90.0)
	for i in 18:      # 가장자리로 갈수록 어두워진다. 단이 보이지 않게 여러 겹으로 나눈다
		var t: float = float(i) / 17.0
		disc(Vector3(x, y + r - last + 24.0 * t, deep - 96.0 + 0.3 * float(i)), lerpf(last + 110.0, 24.0, t), 0.3, Kit.M.GLOW, {"tint": ICE, "b": Vector4(float(o.get("core", 0.20)) * lerpf(0.30, 1.0, t * t), 0.0, 0.0, 0.0), "r": 0.0})
	k.uncard()
	k.kind = keep
	k.solid(Vector3(x - 96.0, y + r - 2.0, deep - 80.0), Vector3(x + 96.0, y + r + 20.0, z + 18.0), Kit.M.STEEL, {"tint": tint * 1.4, "b": Vector4(-0.9, 0.0, 0.0, 0.0), "r": 1.0, "takes": false}, {"sides": "t"})      # 걸어 들어가는 길
	if float(o.get("out", 0.0)) > 0.0:
		k.rect_light(Vector3(x, y + r - last - 297.0, deep - 540.0), Vector3(38.0, 0.0, 0.0), Vector3(0.0, 33.3, -18.3), Vector3(0.0, 0.55, 1.0), ICE, float(o["out"]) / 6.4, 13.0, 19.0, int(o.get("out_group", group)))
	for e in o.get("rams", []):      # 둘레의 벽에 박힌 잠금 실린더. 앞테 속으로 쇠를 밀어 넣는다
		var a: float = deg_to_rad(float(e))
		var way := Vector3(cos(a), sin(a), 0.0)
		var c0 := Vector3(x, y, z + 12.0)
		k.card(z + 22.0)
		k.bar(Kit.S.CYL, c0 + way * (r + 40.0), c0 + way * (r + 62.0), 5.0, 5.0, Kit.M.PLAIN, {"tint": tint * 1.7, "takes": false, "r": 0.3})
		k.bar(Kit.S.CYL, c0 + way * (r + 58.0), c0 + way * (r + 96.0), 10.0, 10.0, Kit.M.PLAIN, {"tint": tint * 0.85, "takes": false, "r": 0.8})
		k.bar(Kit.S.BOX, c0 + way * (r + 88.0) - Vector3(0.0, 0.0, 6.0), c0 + way * (r + 104.0) - Vector3(0.0, 0.0, 6.0), 15.0, 9.0, Kit.M.PLAIN, {"tint": tint * 0.7, "takes": false, "r": 1.0})
		k.uncard()

# 둥근 구멍을 막은 쇠창살. 마름모로 엇갈린 납작한 살을 굵은 팔 넷이 가운데의 잠금통에서 뻗어 나와 누르고, 팔의 끝은 게이트의 앞테에 박혀 있다.
# 뒤가 어두울수록 살이 또렷하다. x 와 y 는 구멍의 가운데, z 는 살의 앞면, r 은 구멍의 반지름, lean 은 살이 기운 각도다.
func grille(x: float, y: float, z: float, r: float, lean: float = 38.0, tint: Color = SLATE) -> void:
	k.card(z)
	for side in 2:
		var a: float = deg_to_rad(lean if side == 0 else -lean)
		var way := Vector2(cos(a), sin(a))
		var off: float = -r + 26.0
		while off < r:
			var at: Vector2 = Vector2(x, y) + Vector2(-way.y, way.x) * off
			k.put(Kit.S.BOX, Vector3(at.x, at.y, z - 1.6 - 3.4 * float(side)), Vector3(sqrt((r + 8.0) * (r + 8.0) - off * off), 3.6, 1.5), Kit.M.PLAIN,
				{"rot": Vector3(0.0, 0.0, rad_to_deg(a)), "tint": tint * 1.25, "r": 0.4, "takes": false})
			off += 49.0
	k.uncard()
	k.card(z + 12.0)
	for e in [lean, -lean, 180.0 - lean, 180.0 + lean]:
		var a: float = deg_to_rad(float(e))
		var way := Vector3(cos(a), sin(a), 0.0)
		k.put(Kit.S.BOX, Vector3(x, y, z + 6.0) + way * (r + 38.0) * 0.5, Vector3((r - 28.0) * 0.5, 11.0, 5.0), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, float(e)), "tint": tint * 1.6, "r": 1.2, "takes": false})
	disc(Vector3(x, y, z + 7.0), 47.0, 7.0, Kit.M.PLAIN, {"tint": tint * 1.3, "r": 1.6, "takes": false})
	for i in 9:      # 잠금통의 뚜껑을 조인 볼트. 열쇠 구멍이나 손잡이를 달면 열 수 있는 것으로 읽히므로 달지 않는다
		var a: float = TAU * (float(i) + 0.3) / 9.0
		disc(Vector3(x + cos(a) * 38.0, y + sin(a) * 38.0, z + 15.0), 3.4, 1.4, Kit.M.PLAIN, {"tint": tint * 1.9, "r": 0.4, "takes": false})
	disc(Vector3(x, y, z + 15.0), 20.0, 3.0, Kit.M.PLAIN, {"tint": tint * 1.7, "r": 1.0, "takes": false})
	k.uncard()

# 게이트에서 빼내 옆으로 굴려 놓은 둥근 문짝. 마개처럼 앞으로 올수록 좁아지는 세 단이라 두께가 어디서나 보인다. y 는 가운데, z 는 가장 큰 단의 앞면이다.
func plug(x: float, y: float, z: float, r: float, tint: Color = SLATE) -> void:
	for e in [[r, 0.0, 0.62], [r - 14.0, 17.0, 0.82], [r - 28.0, 34.0, 1.0]]:
		k.card(z + float(e[1]))
		disc(Vector3(x, y, z + float(e[1]) - 9.0), float(e[0]), 9.0, Kit.M.PLAIN, {"tint": tint * float(e[2]), "r": 2.4, "b": Vector4(0.15, 0.0, 0.0, 0.0), "takes": true, "seed": 95})
		k.uncard()
	k.card(z + 34.0)
	for i in 24:      # 가장자리로 드나드는 잠금쇠의 덮개
		var a: float = TAU * (float(i) + 0.5) / 24.0
		k.put(Kit.S.BOX, Vector3(x + cos(a) * (r - 46.0), y + sin(a) * (r - 46.0), z + 35.0), Vector3(13.0, 5.6, 1.4), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, rad_to_deg(a)), "tint": tint * 1.25, "r": 1.0, "takes": false})
	k.uncard()
	hoop(x, y, z + 37.0, r - 66.0, r - 74.0, 4.0, tint * 0.55)
	k.card(z + 48.0)      # 가운데의 통과 손잡이 바퀴
	disc(Vector3(x, y, z + 40.0), 48.0, 7.0, Kit.M.PLAIN, {"tint": tint * 0.8, "r": 2.0, "takes": false})
	k.put(Kit.S.TUBE, Vector3(x, y, z + 48.0), Vector3(66.0, 2.2, 66.0), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint * 1.5, "a": Vector4(5.0, 0.0, 0.0, 0.0), "r": 1.4, "takes": false})
	for i in 5:
		var a: float = TAU * (float(i) + 0.3) / 5.0
		k.bar(Kit.S.BOX, Vector3(x, y, z + 48.0), Vector3(x + cos(a) * 62.0, y + sin(a) * 62.0, z + 48.0), 2.6, 1.8, Kit.M.PLAIN, {"tint": tint * 1.4, "r": 0.6, "takes": false})
	disc(Vector3(x, y, z + 50.0), 13.0, 3.0, Kit.M.PLAIN, {"tint": tint * 1.2, "r": 1.2, "takes": false})
	k.uncard()

# 게이트를 움직이는 기계의 덮개 위에 놓인 발판. 굵은 전선관 둘이 천장에서 내려와 덮개를 매달고 전기를 먹인다.
# tops 는 두 전선관이 나온 천장의 높이 [왼쪽, 오른쪽]이다.
func drive_deck(x0: float, x1: float, y: float, tops: Array, z0: float = -72.0, z1: float = 6.4) -> void:
	_deck(x0, x1, y, z0, z1, {"solid": true})
	k.solid(Vector3(x0 + 3.0, y + 2.6, z0 + 3.0), Vector3(x1 - 3.0, y + 24.0, z1 - 3.4), Kit.M.PLAIN, {"tint": NAVY * 1.1, "r": 2.0, "takes": false}, {"sides": "lrb"})
	k.card(z1 - 3.0)
	for e in [[x0 + 16.0, 3], [x1 - 44.0, 3]]:      # 바람구멍
		for i in int(e[1]):
			k.block(Vector3(float(e[0]) + 10.0 * float(i), y + 11.0, z1 - 4.0), Vector3(float(e[0]) + 10.0 * float(i) + 6.0, y + 19.0, z1 - 3.0), Kit.M.PLAIN, {"tint": DUSK * 0.3, "r": 0.6, "takes": false})
	k.uncard()
	for i in 2:
		var x: float = [x0 + 24.0, x1 - 24.0][i]
		var top: float = float(tops[i])
		k.card(-31.0)
		k.bar(Kit.S.CYL, Vector3(x, top + SOLE, -34.0), Vector3(x, y - 1.0, -34.0), 3.4, 3.4, Kit.M.PLAIN, {"tint": DUSK * 1.7, "takes": false})
		k.block(Vector3(x - 9.0, top + SOLE, -42.0), Vector3(x + 9.0, top + 5.0, -26.0), Kit.M.PLAIN, {"tint": DUSK * 1.7, "r": 0.8, "takes": false})
		k.bar(Kit.S.CYL, Vector3(x, y - 9.0, -34.0), Vector3(x, y - 0.2, -34.0), 6.0, 6.0, Kit.M.PLAIN, {"tint": DUSK * 1.4, "takes": false})
		k.uncard()
	p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 3.0, 33.0, 52.0, Color(0.026, 0.027, 0.031), 1.2, true)

# 앞을 보는 톱니바퀴
func gear(x: float, y: float, z: float, r: float, teeth: int, tint: Color) -> void:
	disc(Vector3(x, y, z - 5.0), r - 4.0, 5.0, Kit.M.PLAIN, {"tint": tint, "r": 0.8, "takes": false})
	for i in teeth:
		var a: float = TAU * float(i) / float(teeth)
		k.put(Kit.S.BOX, Vector3(x + cos(a) * (r - 2.0), y + sin(a) * (r - 2.0), z - 5.0), Vector3(4.6, PI * r / float(teeth) * 0.52, 4.6), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, rad_to_deg(a)), "tint": tint, "r": 0.8, "takes": false})
	k.put(Kit.S.TUBE, Vector3(x, y, z - 0.4), Vector3(r * 0.74, 0.8, r * 0.74), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint * 0.5, "a": Vector4(r * 0.10, 0.0, 0.0, 0.0), "takes": false})
	disc(Vector3(x, y, z), r * 0.26, 3.0, Kit.M.PLAIN, {"tint": tint * 1.4, "r": 0.8, "takes": false})

# 바닥 밑의 게이트 구동실. 전동기에서 나온 긴 축이 베어링을 거쳐 문짝 밑까지 가고, 거기서 톱니가 문짝의 밑동을 굴린다.
# motor 는 전동기의 [왼쪽, 오른쪽], shaft 는 축이 끝나는 x, rests 는 베어링의 x 들, gears 는 톱니바퀴 [x, 반지름, 톱니의 수]들, lamps 는 [x, 세기]들, piers 는 기둥의 x 들이다.
func gearway(map: Dictionary, lamp: int, fill_: int, o: Dictionary = {}) -> void:
	const WALL: float = -300.0
	const AXIS: float = -112.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 58.0))
	var bed: float = foot + float(o.get("deep", 142.0))
	var y: float = foot + float(o.get("axis", 84.0))
	var was: String = k.zone
	k.zone = "low"
	var hull: Dictionary = {"tint": NAVY * 1.2, "b": Vector4(0.4, 0.0, 0.0, 0.0), "r": 0.8, "seed": 101, "takes": true}
	var iron: Dictionary = {"tint": NAVY * 1.8, "r": 1.2, "takes": false}
	k.solid(Vector3(-400.0, foot - 6.0, WALL - 40.0), Vector3(wide + 200.0, bed + 30.0, WALL), Kit.M.PLAIN, hull)
	k.solid(Vector3(-400.0, bed, WALL), Vector3(wide + 200.0, bed + 220.0, 4.0), Kit.M.PLAIN, hull.merged({"tint": NAVY * 1.3, "seed": 102}, true), {"sides": "t"})
	for e in o.get("piers", []):
		k.solid(Vector3(float(e) - 26.0, foot - 2.0, WALL), Vector3(float(e) + 26.0, bed - SOLE, -190.0), Kit.M.PLAIN, hull.merged({"tint": NAVY * 1.6}, true), {"sides": "lr"})
	var m: Array = o["motor"]
	var a: float = float(m[0])
	var b: float = float(m[1])
	k.card(AXIS)
	k.bar(Kit.S.CYL, Vector3(b, y, AXIS), Vector3(float(o["shaft"]), y, AXIS), 7.0, 7.0, Kit.M.PLAIN, {"tint": SLATE * 1.1, "r": 0.4, "takes": false})
	for e in o.get("rests", []):      # 축을 받치는 베어링과, 그 옆의 축이음
		var x: float = float(e)
		k.bar(Kit.S.CYL, Vector3(x + 34.0, y, AXIS), Vector3(x + 40.0, y, AXIS), 14.0, 14.0, Kit.M.PLAIN, iron)
		k.bar(Kit.S.CYL, Vector3(x + 42.0, y, AXIS), Vector3(x + 48.0, y, AXIS), 14.0, 14.0, Kit.M.PLAIN, iron)
	k.uncard()
	for e in o.get("rests", []):
		var x: float = float(e)
		k.solid(Vector3(x - 14.0, y - 17.0, AXIS - 16.0), Vector3(x + 14.0, y + 12.0, AXIS + 14.0), Kit.M.PLAIN, iron.merged({"r": 5.0}, true), {"sides": "lr", "tol": 6.0})
		k.solid(Vector3(x - 19.0, y + 10.0, AXIS - 18.0), Vector3(x + 19.0, bed - SOLE, AXIS + 12.0), Kit.M.PLAIN, iron.merged({"tint": NAVY * 1.4}, true), {"sides": "lr"})
	k.fold(Vector2(a - 2.0, AXIS - 31.0), Vector2(a - 2.0, AXIS + 31.0), y - 31.0, y + 31.0, NAN, -1.0)      # 전동기의 왼쪽 마구리
	k.bar(Kit.S.CYL, Vector3(a - 2.0, y, AXIS), Vector3(a + 0.5, y, AXIS), 31.0, 31.0, Kit.M.PLAIN, iron)
	k.unfold()
	k.barrel(a, b - 40.0, y, AXIS, 33.0)      # 전동기의 몸통. 식히는 골이 둘러 있다
	k.bar(Kit.S.CYL, Vector3(a + 14.0, y, AXIS), Vector3(b - 44.0, y, AXIS), 29.0, 29.0, Kit.M.PLAIN, iron.merged({"tint": NAVY * 1.5}, true))
	var x: float = a + 18.0
	while x < b - 48.0:
		k.bar(Kit.S.CYL, Vector3(x, y, AXIS), Vector3(x + 3.0, y, AXIS), 33.0, 33.0, Kit.M.PLAIN, iron)
		x += 9.0
	k.bar(Kit.S.CYL, Vector3(a, y, AXIS), Vector3(a + 14.0, y, AXIS), 31.0, 31.0, Kit.M.PLAIN, iron.merged({"r": 5.0}, true))
	k.unfold()
	k.solid(Vector3(b - 44.0, y - 38.0, AXIS - 34.0), Vector3(b + 22.0, bed - SOLE, AXIS + 34.0), Kit.M.PLAIN, iron.merged({"tint": NAVY * 1.6, "r": 3.0}, true), {"sides": "lrt"})      # 감속기
	k.solid(Vector3(a + 8.0, y + 25.0, AXIS - 14.0), Vector3(b - 56.0, bed - SOLE, AXIS + 14.0), Kit.M.PLAIN, iron.merged({"tint": NAVY * 1.2}, true), {"sides": "lr"})
	k.card(AXIS + 30.0)
	for e in o.get("gears", []):
		gear(float(e[0]), y - float(e[1]) + 14.0, AXIS + 30.0, float(e[1]), int(e[2]), NAVY * 2.0)
	k.uncard()
	for e in o.get("lamps", []):
		p.tube(Vector3(float(e[0]), foot + 5.0, -66.0), 20.0, float(e[1]), lamp, ICE)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * (float(i) + 0.5), foot + 24.0, 170.0), Vector3(146.0, 0.0, 0.0), Vector3(0.0, 20.0, 14.0), Vector3(0.0, 0.26, -0.96), ICE, float(o.get("dim", 0.40)), 60.0, 86.0, fill_)
	k.zone = was
