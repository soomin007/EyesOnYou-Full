extends "res://tools/bake/parts/Core.gd"

# 중앙 배선실(wiring_0)의 부품. 시설의 모든 케이블이 내려오는 갱이고, 버려진 옛 모델이 그 케이블에 묶여 있다.
#     var c: RefCounted = Loom.new(kit)
#
# 카메라가 멈춘 방에서만 쓴다. 둥근 갱과 휘어진 다발을 카드 한 장에 진짜 원근으로 담는다(부르는 쪽에서 card 를 연다).
# 치수의 근거(1 m 는 32px): 갱의 지름은 37 m, 자재 열차의 궤간은 1.4 m, 난간은 1.1 m, 손으로 돌리는 큰 밸브의 손잡이는 지름 1.2 m 다.
#
# 색에는 뜻이 있다. 노랑은 움직이는 것과 그 끝에만 칠하고, 바랜 흰 칠은 밟는 모서리에만 칠한다.
# 보라는 옛 VEIL 의 실이고 하늘색은 VEIL 의 실이다. 두 색은 게임이 얹으므로 여기서는 쓰지 않는다.

const PowerParts: GDScript = preload("res://tools/bake/parts/Power.gd")

const CORD: Color = Color(0.080, 0.084, 0.092)      # 케이블의 고무 피복
const SAFETY: Color = Color(0.470, 0.330, 0.040)    # 움직이는 것에 칠한 안전 노랑
const RING: Color = Color(0.440, 0.442, 0.436)      # 실이 묶이는 고리. 아연으로 두면 어두운 방을 비춰 검게 보이므로 밝은 잿빛으로 칠했다
const COPPER: Color = Color(0.480, 0.262, 0.140)    # 전기가 흐르는 구리 띠
const GUNMETAL: Color = Color(0.150, 0.152, 0.158)
const INK: Color = Color(0.018, 0.018, 0.019)       # 노란 칠 위에 그은 빗금

# 다발의 가닥들이 저마다 다른 밝기를 갖게 한다. 고르면 골판지처럼 보인다.
const SHADES: Array = [0.62, 1.05, 0.78, 1.5, 0.55, 1.2, 0.86, 2.1, 0.7, 1.34]

# ── 케이블 ─────────────────────────────────────────────────

# 점들을 지나는 매끄러운 줄. n 은 점과 점 사이를 나누는 수다.
func curve(pts: Array, n: int) -> Array:
	var out: Array = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[i]
		var c_: Vector3 = pts[i + 1]
		var e: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for j in n:
			out.append(b.cubic_interpolate(c_, a, e, float(j) / float(n)))
	out.append(pts[-1])
	return out

# 여러 가닥을 묶은 케이블 다발. pts 는 다발이 지나는 자리, r 은 다발의 반지름, n 은 가닥의 수다.
# o: fine(마디를 나누는 수 5), twist(전체에서 꼬이는 바퀴 수 0.4), ties(묶은 자리. 길이의 몫 0~1), tint, tone(밝기의 배율 1), loose(끝으로 가면서 벌어지는 정도 0)
func sheaf(pts: Array, r: float, n: int, o: Dictionary = {}) -> void:
	var d: RandomNumberGenerator = dice((pts[0] as Vector3) * 3.0 + (pts[-1] as Vector3))
	var line: Array = curve(pts, int(o.get("fine", 5)))
	var tint: Color = _dye((o.get("tint", CORD) as Color) * float(o.get("tone", 1.0)))
	var one: float = r / sqrt(float(n))
	var many: int = line.size()
	var wide: float = float(o.get("loose", 0.0))
	var twist: float = float(o.get("twist", 0.4)) * TAU
	for s in n:
		var ring: float = sqrt((float(s) + 0.35) / float(n)) * (r - one * 0.7) if n > 1 else 0.0
		var from: float = 2.39996 * float(s) + d.randf_range(-0.2, 0.2)
		var thick: float = one * d.randf_range(0.82, 1.16)
		var how: Dictionary = {"tint": tint * float(SHADES[(s * 7 + int(d.randi() % 3)) % SHADES.size()]), "takes": false, "r": 0.1, "b": Vector4(0.0, 0.0, 0.0, 0.0)}
		var was: Vector3 = Vector3.ZERO
		for i in many:
			var f: float = float(i) / float(many - 1)
			var way: Vector3 = ((line[mini(i + 1, many - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
			var u: Vector3 = way.cross(Vector3(0.0, 0.0, 1.0))
			u = u.normalized() if u.length() > 0.05 else Vector3(1.0, 0.0, 0.0)
			var v: Vector3 = way.cross(u).normalized()
			var a: float = from + twist * f
			var out: float = ring * (1.0 + wide * f * f)
			var at: Vector3 = (line[i] as Vector3) + (u * cos(a) + v * sin(a)) * out
			if i > 0:
				k.bar(Kit.S.CYL, was, at, thick, thick, Kit.M.RUBBER, how)
				if i < many - 1:
					k.put(Kit.S.BALL, at, Vector3(thick, thick, thick), Kit.M.RUBBER, how)
			was = at
	for t in o.get("ties", []):
		var i: int = clampi(int(round(float(t) * float(many - 1))), 1, many - 2)
		var way: Vector3 = ((line[i + 1] as Vector3) - (line[i - 1] as Vector3)).normalized()
		var at: Vector3 = line[i]
		rod(at - way * (2.0 + r * 0.14), at + way * (2.0 + r * 0.14), r * 1.10 + 1.2, _dye(IRON * 1.7), Kit.M.PAINT, {"wear": 0.3})

# 갱의 벽을 두른 판. 가운데 at(x, z)에서 r 만큼 떨어진 뒤쪽 반 바퀴를 many 개의 면으로 나눈 가운데 i 번째다. a 와 b 는 벽면에서 안쪽으로 잰 두 면이다(밖은 음수).
func pane(at: Vector2, r: float, many: int, i: int, a: float, b: float, y0: float, y1: float, mat: int, o: Dictionary, side: float = 0.0, half: float = 0.0) -> void:
	var step: float = PI / float(many)
	var turn: float = PI + step * (float(i) + 0.5)      # 왼쪽 끝에서 뒤를 돌아 오른쪽 끝까지
	var out := Vector3(cos(turn), 0.0, sin(turn))
	var way := Vector3(-out.z, 0.0, out.x)
	var m: Vector3 = Vector3(at.x, 0.0, at.y) + out * (r * cos(step * 0.5) - (a + b) * 0.5) + way * side
	var wide: float = half if half > 0.0 else r * sin(step * 0.5) + 1.0
	k.put(int(o.get("shape", Kit.S.BOX)), Vector3(m.x, (y0 + y1) * 0.5, m.z), Vector3(wide, (y1 - y0) * 0.5, (b - a) * 0.5), mat, o.merged({"quat": Basis(way, Vector3.UP, -out).get_rotation_quaternion()}))

# 앞이 트인 말굽 꼴의 갱. 뒤쪽은 반원이고 두 옆벽은 front 까지 곧게 나온다. ribs 는 벽을 두른 띠의 [윗변, 두께, 나온 길이]다.
func well(at: Vector2, r: float, front: float, y0: float, y1: float, ribs: Array, tone: float) -> void:
	const MANY: int = 26
	var stone: Dictionary = skin(_dye(STONE * tone), Vector4(0.0, 0.0, 0.6, 0.5), 81)
	var band: Dictionary = skin(_dye(STONE * tone * 1.25), Vector4(0.0, 0.0, 0.5, 0.4), 83)
	for i in MANY:
		pane(at, r, MANY, i, -40.0, 0.0, y0, y1, Kit.M.CONCRETE, stone)
		for e in ribs:
			pane(at, r, MANY, i, -2.0, float(e[2]), float(e[0]), float(e[0]) + float(e[1]), Kit.M.CONCRETE, band)
	for s in [-1.0, 1.0]:
		var x: float = at.x + r * float(s)
		k.block(Vector3(minf(x, x + 40.0 * float(s)), y0, at.y - 1.0), Vector3(maxf(x, x + 40.0 * float(s)), y1, front), Kit.M.CONCRETE, stone)
		for e in ribs:
			k.block(Vector3(minf(x - float(e[2]) * float(s), x + 2.0 * float(s)), float(e[0]), at.y - 1.0), Vector3(maxf(x - float(e[2]) * float(s), x + 2.0 * float(s)), float(e[0]) + float(e[1]), front), Kit.M.CONCRETE, band)

# ── 갱 ────────────────────────────────────────────────────

# 갱을 두른 점검 통로의 난간. well 과 같은 면으로 나누어 벽에서 deep 만큼 나온 자리에 세운다.
func gallery(at: Vector2, r: float, y: float, deep: float, front: float) -> void:
	const MANY: int = 26
	var look: Dictionary = {"shape": Kit.S.RAILING, "tint": _dye(IRON * 0.9), "wear": 0.2, "takes": false, "b": Vector4(0.5, 0.0, 0.0, 0.0)}
	var half: float = (r - deep) * sin(PI / float(MANY) * 0.5)
	for i in MANY:
		pane(at, r, MANY, i, deep - 1.6, deep + 1.6, y - 36.0, y, Kit.M.PAINT, look.merged({"a": Vector4(half - 1.0, 1.7, 1.0, 5.0)}), 0.0, half)
	for s in [-1.0, 1.0]:
		var x: float = at.x + (r - deep) * float(s)
		var long_: float = front - at.y
		k.put(Kit.S.RAILING, Vector3(x, y - 18.0, at.y + long_ * 0.5), Vector3(long_ * 0.5, 18.0, 1.7), Kit.M.PAINT,
			{"rot": Vector3(0.0, 90.0, 0.0), "tint": _dye(IRON * 0.9), "wear": 0.2, "takes": false, "a": Vector4(long_ / roundf(long_ / 66.0), 1.7, 1.0, 5.0), "b": Vector4(0.5, 0.0, 0.0, 0.0)})

# 두건처럼 드리운 케이블 장막의 한쪽. 정수리에서 모인 다발이 이마에서 갈라지고, 뺨을 지나 허리에서 한 번 묶인 다음 갱 아래로 떨어진다.
# w 는 -1 왼쪽, 1 오른쪽이다. rows 는 안쪽부터 [다발의 반지름, 가닥 수, 흐트러진 폭]이다.
func hood(mid: float, w: float, rows: Array) -> void:
	for i in rows.size():
		var e: Array = rows[i]
		var f: float = float(i) / float(rows.size() - 1)
		var j: float = float(e[2])
		var at: Array = [
			[14.0 + 60.0 * f, -330.0, -470.0 - 60.0 * f],
			[30.0 + 76.0 * f, -40.0 + 6.0 * f, -412.0 - 46.0 * f],
			[150.0 + 190.0 * pow(f, 0.92) + j * 0.7, 78.0 - 34.0 * f, -382.0 - 56.0 * f],
			[236.0 + 206.0 * f + j, 238.0 - 14.0 * f, -374.0 - 54.0 * f],
			[320.0 + 118.0 * f + j * 0.8, 392.0 - 12.0 * f, -384.0 - 44.0 * f],
			[368.0 + 44.0 * f, 486.0, -396.0 - 30.0 * f],
			[356.0 + 92.0 * f + j * 0.5, 660.0, -402.0 - 48.0 * f],
			[360.0 + 110.0 * f, 1300.0, -470.0],
		]
		var pts: Array = []
		for q in at:
			pts.append(Vector3(mid + float(q[0]) * w, float(q[1]), float(q[2])))
		sheaf(pts, float(e[0]), int(e[1]), {"ties": [[0.33], [], [0.47], [0.30, 0.52], []][i % 5], "twist": 0.22, "fine": 6, "tone": [0.95, 1.9, 0.62, 2.6, 1.15, 0.7, 2.2, 1.45, 0.8, 1.05, 0.66, 2.0, 1.2][(i + (4 if w > 0.0 else 0)) % 13]})
	# 허리를 묶은 쇠띠와, 그것을 갱의 벽에 붙드는 팔
	var knot := Vector3(mid + 390.0 * w, 486.0, -412.0)
	k.put(Kit.S.BOX, knot, Vector3(37.0, 9.0, 33.0), Kit.M.PAINT, iron(1.9, {"r": 9.0}))
	for d in [-4.6, 4.6]:
		k.put(Kit.S.BOX, knot + Vector3(0.0, float(d), 0.0), Vector3(38.2, 1.5, 34.2), Kit.M.PAINT, iron(2.6, {"r": 1.4}))
	k.bar(Kit.S.HBEAM, knot + Vector3(36.0 * w, 0.0, 0.0), Vector3(mid + 602.0 * w, 486.0, -412.0), 6.0, 6.0, Kit.M.PAINT, iron(1.5, {"a": Vector4(1.4, 1.6, 0.0, 0.0)}))
	k.bar(Kit.S.CYL, knot + Vector3(44.0 * w, 4.0, 0.0), Vector3(mid + 602.0 * w, 566.0, -412.0), 3.0, 3.0, Kit.M.PAINT, iron(1.3))

# 벽을 따라 앞뒤로 달리는 케이블. 고리마다 걸려 그 사이에서 제각각 늘어진다. x 는 벽면, dir 은 방의 안쪽(1 이나 -1)이다.
# 화면에서는 소실점으로 모이는 줄이 된다. 곧은 선반에 얹으면 밝은 윗면이 밟는 턱으로 보이므로 걸어 둔다.
# cords 는 [벽에서 나온 거리, 고리에서 내려온 높이, 굵기, 밝기, 처지는 깊이]다.
func swags(x: float, dir: float, y: float, z0: float, z1: float, cords: Array) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x, y, z0))
	var hooks: Array = []
	var z: float = z1 - 20.0
	while z > z0:
		hooks.append(z)
		z -= d.randf_range(150.0, 236.0)
	for e in hooks:
		var wide: float = 6.0
		for q in cords:
			wide = maxf(wide, float(q[0]) + float(q[2]) + 3.0)
		k.block(Vector3(minf(x, x + 1.6 * dir), y - 7.0, float(e) - 5.0), Vector3(maxf(x, x + 1.6 * dir), y + 20.0, float(e) + 5.0), Kit.M.PAINT, iron(0.8))
		k.bar(Kit.S.BOX, Vector3(x, y + 9.0, float(e)), Vector3(x + wide * dir, y + 5.0, float(e)), 1.5, 1.5, Kit.M.PAINT, iron(0.9))
	for q in cords:
		var r: float = float(q[2])
		for i in hooks.size() - 1:      # 고리마다 따로 늘어지므로 고리에서 꺾인다. 한 줄로 이으면 물결처럼 보인다
			var at := Vector3(x + float(q[0]) * dir, y + float(q[1]) - r, float(hooks[i]))
			var gap: float = float(hooks[i]) - float(hooks[i + 1])
			var low: float = float(q[4]) * d.randf_range(0.6, 1.4) * gap / 190.0
			var pts: Array = []
			for j in 9:
				var u: float = float(j) / 8.0
				pts.append(at + Vector3(0.0, low * 4.0 * u * (1.0 - u), -gap * u))
			sheaf(pts, r, 1, {"fine": 1, "tone": float(q[3])})

# 허공을 건너는 점검교. 가운데 발판의 등 뒤에서 맞은편 문까지 이어진다. 앞 끝(z1)은 발판과 볼트로 이어져 있던 자리라 발판이 부서지면 뜯긴 끝이 드러난다.
func bridge(x: float, half: float, y: float, z0: float, z1: float) -> void:
	k.put(Kit.S.GRATE, Vector3(x, y + 2.0, (z0 + z1) * 0.5), Vector3(half - 4.0, 2.0, (z1 - z0) * 0.5), Kit.M.PAINT, iron(0.7, {"a": Vector4(6.4, 1.1, 40.0, 1.4)}))
	for s in [-1.0, 1.0]:
		var e: float = x + half * float(s)
		k.block(Vector3(e - 2.4, y - 3.0, z0), Vector3(e + 2.4, y + 20.0, z1), Kit.M.PAINT, iron(1.2))
		var long_: float = z1 - 20.0 - z0
		k.put(Kit.S.RAILING, Vector3(e, y - 20.0, z0 + long_ * 0.5), Vector3(long_ * 0.5, 17.0, 1.5), Kit.M.PAINT,
			{"rot": Vector3(0.0, 90.0, 0.0), "tint": _dye(IRON * 1.1), "wear": 0.3, "takes": false, "a": Vector4(long_ / roundf(long_ / 58.0), 1.4, 1.0, 0.0), "b": Vector4(0.5, 0.0, 0.0, 0.0)})
		k.put(Kit.S.BOX, Vector3(e + 1.0, y + 12.0, z1 + 1.0), Vector3(2.0, 7.0, 5.0), Kit.M.PAINT, iron(1.5, {"rot": Vector3(0.0, 18.0 * float(s), 14.0)}))
	for z in [-140.0, -300.0, -520.0, -830.0]:
		k.block(Vector3(x - half, y + 6.0, float(z) - 4.0), Vector3(x + half, y + 18.0, float(z) + 4.0), Kit.M.PAINT, iron(0.8))

# 갱의 맞은편 벽에 난 문. 닫혀 있고 문 위의 등 하나만 켜져 있다. 밝으면 보스의 턱 밑으로 흰 띠가 비어져 나오므로 어둡게 둔다.
func far_gate(x: float, y: float, z: float, group: int) -> void:
	for s in [-1.0, 1.0]:
		k.block(Vector3(x + 35.0 * float(s) - 6.0, y - 96.0, z - 4.0), Vector3(x + 35.0 * float(s) + 6.0, y, z + 14.0), Kit.M.PAINT, iron(1.9))
	k.block(Vector3(x - 41.0, y - 106.0, z - 4.0), Vector3(x + 41.0, y - 92.0, z + 16.0), Kit.M.PAINT, iron(2.1))
	k.block(Vector3(x - 30.0, y - 93.0, z - 1.0), Vector3(x + 30.0, y, z + 1.0), Kit.M.PAINT, iron(0.8))
	k.rect_light(Vector3(x, y - 88.0, z + 20.0), Vector3(22.0, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 1.0, 0.25), GLARE, 5.0, 40.0, 82.0, group)

# ── 발판 ──────────────────────────────────────────────────

# 아래 발코니. 김이 지나가는 격자 발판이고 열차의 지붕(512) 위에 걸리므로 두께가 10 을 넘지 않는다. 다리는 뒤(z -47 뒤)에만 선다.
func balcony(x0: float, x1: float, y: float, foot: float, legs: Array) -> void:
	k.put(Kit.S.GRATE, Vector3((x0 + x1) * 0.5, y + 1.8, -15.0), Vector3((x1 - x0) * 0.5 - 2.0, 1.8, 34.0), Kit.M.PAINT, iron(1.7, {"a": Vector4(5.4, 1.0, 17.0, 0.9)}))
	for z in [-50.0, -15.0]:
		k.block(Vector3(x0, y + 2.0, float(z)), Vector3(x1, y + 9.6, float(z) + 3.0), Kit.M.PAINT, iron(1.1))
	for e in [x0, x1 - 3.0]:
		k.block(Vector3(float(e), y, -50.0), Vector3(float(e) + 3.0, y + 9.6, 21.0), Kit.M.PAINT, iron(1.5))
	k.block(Vector3(x0, y + 0.4, 17.0), Vector3(x1, y + 9.8, 20.6), Kit.M.PAINT, iron(1.6))
	lip(x0, x1, y, 3.4, 22.0)
	live_strip(x0 + 5.0, x1 - 5.0, y + 7.2, 21.0)
	for e in legs:
		var x: float = float(e)
		k.bar(Kit.S.BOX, Vector3(x, y + 6.8, -48.0), Vector3(x, y + 6.8, 18.0), 2.8, 2.6, Kit.M.PAINT, iron(1.2))

# 전기가 흐를 때 빛날 구리 띠. 발판의 앞면에 자기 단추로 띄워 붙였다. 전기의 빛은 게임이 이 줄을 따라 얹는다.
func live_strip(x0: float, x1: float, y: float, z: float) -> void:
	k.block(Vector3(x0, y - 1.3, z), Vector3(x1, y + 1.3, z + 1.6), Kit.M.STEEL, {"tint": COPPER, "r": 0.5, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
	var d: RandomNumberGenerator = dice(Vector3(x0, y, x1))
	var x: float = x0 + 6.0
	while x < x1 - 3.0:
		k.block(Vector3(x - 3.0, y - 2.2, z), Vector3(x + 3.0, y + 2.2, z + 2.4), Kit.M.PAINT, {"tint": Color(0.105, 0.072, 0.054), "wear": 0.0, "r": 1.2, "b": Vector4(0.1, 0.0, 0.25, 0.0)})
		x += d.randf_range(38.0, 62.0)

# 위쪽 발판. 무늬 강판 밑에 테를 두르고, 뒤의 기둥이나 벽에서 뻗은 까치발이 받친다. arms 는 [까치발의 x, 뿌리가 닿는 높이]다.
func ledge(x0: float, x1: float, y: float, arms: Array, back: float = -50.0) -> void:
	k.block(Vector3(x0, y, back), Vector3(x1, y + 3.0, 20.0), Kit.M.PAINT, iron(1.9, {"takes": true, "wear": 0.55}))
	k.block(Vector3(x0, y + 3.0, 15.0), Vector3(x1, y + 15.0, 19.0), Kit.M.PAINT, iron(1.5))
	k.block(Vector3(x0, y + 12.6, 13.0), Vector3(x1, y + 15.4, 21.6), Kit.M.PAINT, iron(1.9))
	lip(x0, x1, y, 3.8, 22.0)
	for e in arms:
		var x: float = float(e[0])
		k.bar(Kit.S.BOX, Vector3(x, y + 8.0, -48.0), Vector3(x, y + 8.0, 16.0), 4.0, 3.0, Kit.M.PAINT, iron(1.2))
		k.bar(Kit.S.BOX, Vector3(x, float(e[1]), -46.0), Vector3(x, y + 14.0, 8.0), 2.6, 3.0, Kit.M.PAINT, iron(1.3))
	var n: int = maxi(1, int((x1 - x0) / 34.0))
	for i in n:
		var x: float = lerpf(x0, x1, (float(i) + 0.5) / float(n)) + 3.0 * float((i * 5) % 3 - 1)
		k.put(Kit.S.BALL, Vector3(x, y + 8.4, 19.2), Vector3(1.3, 1.3, 0.9), Kit.M.PAINT, iron(2.6))

# 기둥. 앞뒤 날개가 있는 H 형강이고 밑판을 바닥에 볼트로 박았다.
func column(x: float, y0: float, y1: float, z: float, tone: float = 1.0) -> void:
	k.bar(Kit.S.HBEAM, Vector3(x, y0, z), Vector3(x, y1, z), 7.0, 5.6, Kit.M.PAINT, iron(1.25 * tone, {"a": Vector4(1.5, 1.8, 0.0, 0.0), "wear": 0.5}))
	k.block(Vector3(x - 12.0, y1 - 3.0, z - 9.0), Vector3(x + 12.0, y1, z + 9.0), Kit.M.PAINT, iron(1.5 * tone))

# ── 장치의 붙박이 ──────────────────────────────────────────

# 실이 묶이는 고리. 이 방의 장치는 어느 것이나 같은 고리를 달고 있다. 하나를 알아보면 다른 장치에서도 찾을 수 있다.
func eye_ring(at: Vector3, r: float = 9.0, foot: Vector3 = Vector3(0.0, 1.0, 0.0)) -> void:
	k.put(Kit.S.TUBE, at, Vector3(r, 1.7, r), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": RING, "a": Vector4(3.0, 0.0, 0.0, 0.0), "wear": 0.34, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": false, "r": 0.8})
	var d: Vector3 = foot.normalized()
	k.put(Kit.S.BOX, at + d * (r + 0.6) - Vector3(0.0, 0.0, 1.6), Vector3(3.6, 3.6, 3.0), Kit.M.PAINT, {"tint": RING * 0.4, "wear": 0.5, "r": 0.8})

# 바닥의 분출구. 두 레일 사이에 바닥과 나란히 묻힌 쇠뚜껑이고 김은 앞뒤로 난 틈으로 나온다. heavy 는 추가 거듭 찍는 자리의 두꺼운 모루판이다.
func vent(x: float, y: float, heavy: bool) -> void:
	k.block(Vector3(x - 41.0, y - 0.7, -20.5), Vector3(x + 41.0, y + 3.0, 20.5), Kit.M.PAINT, {"tint": _dye(SAFETY * 0.62), "wear": 0.86, "r": 0.4, "b": Vector4(0.9, 0.0, 0.0, 0.3)})
	k.block(Vector3(x - 37.5, y - 1.2, -17.0), Vector3(x + 37.5, y + 3.0, 17.0), Kit.M.PLAIN, HOLE)
	var n: int = 7 if heavy else 11
	for i in n:
		var at: float = lerpf(x - 34.0, x + 34.0, float(i) / float(n - 1))
		var half: float = 3.9 if heavy else 1.7
		k.block(Vector3(at - half, y - (2.0 if heavy else 1.5), -17.0), Vector3(at + half, y + 2.0, 17.0), Kit.M.STEEL if heavy else Kit.M.PAINT, {"tint": Color(0.215, 0.212, 0.206) if heavy else _dye(IRON * 1.5), "wear": 0.8, "r": 0.8, "b": Vector4(0.7, 0.0, 0.0, 0.2)})
	for z in [-18.6, 18.6]:
		for e in [-39.0, -13.0, 13.0, 39.0]:
			k.put(Kit.S.CYL, Vector3(x + float(e), y - 1.0, float(z)), Vector3(1.5, 0.8, 1.5), Kit.M.PAINT, iron(1.7))

# 밸브의 몸통과 배관. 손잡이는 돌아가므로 따로 굽는다(handwheel). at 은 손잡이의 가운데이고 뒷벽은 z back 이다.
func valve_body(at: Vector3, back: float, foot: float, dir: float) -> void:
	var pipe: Color = _dye(Color(0.185, 0.182, 0.176))
	var x: float = at.x
	var sunk: float = back - 4.0      # 배관은 벽에 반쯤 묻혀 있다. 앞으로 나오면 손잡이보다 앞에 놓여, 손잡이의 밑이 배관 속에 든 것처럼 검게 구워진다
	run([Vector3(x - 120.0 * dir, at.y - 44.0, sunk), Vector3(x, at.y - 44.0, sunk), Vector3(x, foot + 2.0, sunk)], 7.0, {"tint": pipe, "wear": 0.4, "bend": 15.0})
	k.put(Kit.S.CYL, Vector3(x, at.y, sunk), Vector3(10.5, 11.0, 10.5), Kit.M.PAINT, iron(1.9, {"r": 2.0}))
	for d in [-11.5, 11.5]:
		collar(Vector3(x, at.y + float(d), sunk), 7.6, Vector3.UP, _dye(IRON * 2.0), 6)
	k.bar(Kit.S.CYL, Vector3(x, at.y, sunk), Vector3(x, at.y, at.z), 2.4, 2.4, Kit.M.STEEL, {"tint": Color(0.30, 0.30, 0.31)})

# 신호함과 신호등. 벽과 발코니 사이의 기둥에 달린다. at 은 고리의 가운데이고 post 는 기둥의 z 다. 등의 유리는 꺼진 채로 굽는다.
func signal_box(at: Vector3, foot: float, post_z: float) -> void:
	k.bar(Kit.S.CYL, Vector3(at.x, at.y - 40.0, post_z), Vector3(at.x, foot, post_z), 4.0, 4.0, Kit.M.GALV, {"tint": _dye(Color(0.20, 0.20, 0.20)), "takes": false})
	k.block(Vector3(at.x - 9.0, foot - 3.0, post_z - 7.0), Vector3(at.x + 9.0, foot, post_z + 7.0), Kit.M.PAINT, iron(1.4))
	k.block(Vector3(at.x - 17.0, at.y - 19.0, -30.0), Vector3(at.x + 17.0, at.y + 20.0, -4.0), Kit.M.PAINT, iron(2.3, {"r": 1.6, "wear": 0.5}))
	k.block(Vector3(at.x - 14.0, at.y - 16.0, -4.6), Vector3(at.x + 14.0, at.y + 17.0, -3.0), Kit.M.PAINT, iron(2.9, {"r": 0.8, "wear": 0.45}))
	for e in [Vector2(-14.6, -10.0), Vector2(-14.6, 11.0)]:
		k.bar(Kit.S.CYL, Vector3(at.x + e.x, at.y + e.y - 3.4, -2.8), Vector3(at.x + e.x, at.y + e.y + 3.4, -2.8), 1.3, 1.3, Kit.M.PAINT, iron(1.2))
	eye_ring(Vector3(at.x, at.y, at.z), 8.0)
	run([Vector3(at.x + 8.0, at.y + 19.0, -16.0), Vector3(at.x + 8.0, foot, -40.0)], 1.8, {"tint": _dye(CORD), "mat": Kit.M.RUBBER})
	k.block(Vector3(at.x - 19.0, at.y - 43.0, -28.0), Vector3(at.x + 19.0, at.y - 23.0, -10.0), Kit.M.PAINT, iron(0.7, {"r": 1.6}))
	for d in [-9.4, 9.4]:
		disc(Vector3(at.x + float(d), at.y - 33.0, -9.6), 6.0, 0.8, Kit.M.PANE, {"tint": Color(0.030, 0.030, 0.032), "b": Vector4(0.0, 0.0, 0.5, 1.0), "takes": false})
		k.put(Kit.S.TUBE, Vector3(at.x + float(d), at.y - 33.0, -7.6), Vector3(7.4, 2.6, 7.4), Kit.M.PAINT, iron(1.7, {"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(1.2, 0.0, 0.0, 0.0)}))

# 벽 앞에 세운 기둥 위 변압기. 방열판이 앞을 보고 애자 둘이 위로 솟는다. at 은 고리의 가운데, foot 은 선 자리의 높이다.
func bank(at: Vector3, foot: float, half: float) -> void:
	var case_: Color = _dye(Color(0.128, 0.140, 0.136))
	var top: float = at.y - 26.0
	k.block(Vector3(at.x - half, top, -42.0), Vector3(at.x + half, foot - 4.0, -12.0), Kit.M.PAINT, {"tint": case_, "wear": 0.42, "r": 2.0, "b": Vector4(0.6, 0.0, 0.05, 0.0)})
	k.block(Vector3(at.x - half - 2.0, top - 3.0, -44.0), Vector3(at.x + half + 2.0, top + 1.0, -10.0), Kit.M.PAINT, {"tint": case_ * 1.3, "wear": 0.5, "r": 1.0, "b": Vector4(0.6, 0.0, 0.05, 0.0)})
	for i in 7:
		var x: float = lerpf(at.x - half + 2.4, at.x + half - 2.4, float(i) / 6.0)
		if absf(x - at.x) > 9.0:
			k.block(Vector3(x - 1.1, top + 5.0, -12.0), Vector3(x + 1.1, foot - 8.0, -5.0), Kit.M.PAINT, {"tint": case_ * 1.15, "wear": 0.4, "r": 0.5, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.block(Vector3(at.x - 9.5, at.y - 14.0, -12.0), Vector3(at.x + 9.5, at.y + 15.0, -5.4), Kit.M.PAINT, {"tint": case_ * 1.5, "wear": 0.5, "r": 1.2, "b": Vector4(0.6, 0.0, 0.05, 0.0)})
	k.block(Vector3(at.x - half + 1.0, foot - 5.0, -40.0), Vector3(at.x + half - 1.0, foot, -14.0), Kit.M.PAINT, iron(0.8))
	eye_ring(at, 8.0)
	var w: RefCounted = PowerParts.new(k)
	for d in [-0.5, 0.5]:
		w.insulator(Vector3(at.x + half * float(d), top - 2.0, -27.0), Vector3(at.x + half * float(d), top - 21.0, -27.0), 5.2, {"tint": Color(0.150, 0.110, 0.088), "pitch": 4.6, "cap": 2.4})

# 포탑이 달린 벽의 받침. 포탑의 몸통과 총열은 돌아가므로 따로 굽는다(gun_body, gun_barrel). at 은 도는 축이다.
func gun_mount(at: Vector3, wall: float, dir: float) -> void:
	k.block(Vector3(minf(wall, wall + 4.0 * dir), at.y - 25.0, -30.0), Vector3(maxf(wall, wall + 4.0 * dir), at.y + 25.0, 12.0), Kit.M.PAINT, iron(1.9, {"r": 0.8}))
	k.block(Vector3(minf(wall, at.x), at.y - 8.0, -26.0), Vector3(maxf(wall, at.x), at.y + 8.0, -13.0), Kit.M.PAINT, iron(1.6, {"r": 1.2}))
	k.bar(Kit.S.BOX, Vector3(wall + 2.0 * dir, at.y + 22.0, -20.0), Vector3(at.x - 3.0 * dir, at.y + 6.0, -20.0), 3.0, 3.0, Kit.M.PAINT, iron(1.4))
	disc(Vector3(at.x, at.y, -13.0), 14.0, 3.0, Kit.M.PAINT, iron(2.0, {"r": 1.0}))
	run([Vector3(wall + 5.0 * dir, at.y - 60.0, -6.0), Vector3(wall + 5.0 * dir, at.y - 14.0, -6.0), Vector3(at.x - 8.0 * dir, at.y - 14.0, -16.0)], 1.7, {"tint": _dye(CORD * 1.3), "mat": Kit.M.RUBBER, "bend": 7.0})

# ── 움직이는 조각 ──────────────────────────────────────────

# 밸브의 손잡이. 축은 앞을 본다. 돌리는 것이라 노랗게 칠했다.
func handwheel(at: Vector3, r: float) -> void:
	k.put(Kit.S.TUBE, at, Vector3(r, 1.9, r), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": _dye(SAFETY), "wear": 0.55, "a": Vector4(3.6, 0.0, 0.0, 0.0), "r": 1.6, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	for i in 5:
		var a: float = TAU * float(i) / 5.0 + 0.3
		var u := Vector3(cos(a), sin(a), 0.0)
		k.bar(Kit.S.BOX, at + u * 3.0, at + u * (r - 2.4), 1.7, 1.2, Kit.M.PAINT, {"tint": _dye(SAFETY * 0.9), "wear": 0.6, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	disc(at, 5.0, 2.6, Kit.M.PAINT, iron(2.0, {"r": 1.0}))
	disc(at + Vector3(0.0, 0.0, 2.8), 2.2, 0.8, Kit.M.STEEL, {"tint": Color(0.32, 0.32, 0.33), "r": 0.4})

# 포탑의 몸통. 총열과 함께 돈다. dir 은 평소에 겨누는 쪽이다. 본편의 포탑처럼 위험의 주황을 눌러 칠했다.
func gun_body(at: Vector3, dir: float) -> void:
	var amber: Dictionary = {"tint": _dye(Color(0.215, 0.118, 0.062)), "wear": 0.5, "r": 2.6, "b": Vector4(0.8, 0.0, 0.04, 0.0)}
	k.block(Vector3(minf(at.x - 17.0 * dir, at.x + 20.0 * dir), at.y - 13.0, -9.0), Vector3(maxf(at.x - 17.0 * dir, at.x + 20.0 * dir), at.y + 13.0, 7.0), Kit.M.PAINT, amber)
	k.block(Vector3(minf(at.x + 17.0 * dir, at.x + 27.0 * dir), at.y - 9.0, -8.0), Vector3(maxf(at.x + 17.0 * dir, at.x + 27.0 * dir), at.y + 9.0, 6.0), Kit.M.PAINT, {"tint": GUNMETAL * 0.9, "wear": 0.5, "r": 2.0, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	for i in 2:
		var x: float = at.x + (15.4 + 2.9 * float(i)) * dir
		k.block(Vector3(x - 0.9, at.y - 8.0, 6.4), Vector3(x + 0.9, at.y + 8.0, 7.3), Kit.M.PLAIN, HOLE)
	for e in [Vector2(-13.6, -9.6), Vector2(-13.6, 9.6), Vector2(8.0, -9.8), Vector2(8.0, 9.8)]:
		k.put(Kit.S.BALL, Vector3(at.x + e.x * dir, at.y + e.y, 7.2), Vector3(1.4, 1.4, 1.0), Kit.M.PAINT, iron(2.4))
	# 고리는 몸통의 앞(깊이 9.4)에 있어서 화면에서는 바깥으로 4px 밀려 보인다. 그만큼 당겨 두면 고리가 도는 축 위에 보이고, 포탑이 돌아도 실이 묶인 자리가 움직이지 않는다
	var near: float = 1300.0 / (1300.0 - 9.4)
	eye_ring(Vector3(640.0 + (at.x - 640.0) / near, 170.0 + (at.y - 170.0) / near, 9.4), 8.0, Vector3(0.0, 1.0, 0.0))

# 포탑의 총열. 쏘면 제 길이 축을 따라 뒤로 물러난다. 축은 몸통과 같은 자리다.
func gun_barrel(at: Vector3, dir: float) -> void:
	var steel: Dictionary = {"tint": GUNMETAL, "wear": 0.5, "r": 0.8, "b": Vector4(0.5, 0.0, 0.0, 0.0)}
	k.bar(Kit.S.CYL, at + Vector3(20.0 * dir, 0.0, -1.0), at + Vector3(40.0 * dir, 0.0, -1.0), 4.8, 4.8, Kit.M.PAINT, steel)
	for x in [27.6, 32.0, 36.4]:
		k.bar(Kit.S.CYL, at + Vector3((float(x) - 0.9) * dir, 0.0, -1.0), at + Vector3((float(x) + 0.9) * dir, 0.0, -1.0), 5.7, 5.7, Kit.M.PAINT, {"tint": GUNMETAL * 0.7, "wear": 0.4, "r": 0.4, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	k.put(Kit.S.TUBE, at + Vector3(43.0 * dir, 0.0, -1.0), Vector3(6.8, 3.4, 6.8), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": GUNMETAL * 1.35, "wear": 0.6, "r": 0.8, "a": Vector4(3.4, 0.0, 0.0, 0.0), "b": Vector4(0.5, 0.0, 0.0, 0.0)})

# 매단 추. at 은 윗면의 가운데다. 요원이 딛는 자리이면서 떨어지는 것이라, 밟는 모서리까지 노랗게 칠했다. 양 옆구리의 고리에 실이 묶인다.
func weight(at: Vector3, half: float, tall: float, deep: float) -> void:
	k.mass(Vector3(at.x - half, at.y, -deep), Vector3(at.x + half, at.y + tall, deep), {"sides": "lrt", "tol": 5.0})
	k.block(Vector3(at.x - half, at.y + 0.4, -deep), Vector3(at.x + half, at.y + tall - 5.0, deep - 1.6), Kit.M.PAINT, iron(2.3, {"r": 3.0, "wear": 0.62, "takes": true}))
	k.block(Vector3(at.x - half - 1.0, at.y + tall - 7.0, -deep - 1.0), Vector3(at.x + half + 1.0, at.y + tall, deep), Kit.M.STEEL, {"tint": Color(0.200, 0.198, 0.194), "r": 1.6, "b": Vector4(0.6, 0.0, 0.0, 0.3)})
	for e in [[-half + 1.0, -half + 8.0, 6.0, tall - 8.0], [half - 8.0, half - 1.0, 6.0, tall - 8.0], [-half + 8.0, half - 8.0, 6.0, 12.0], [-half + 8.0, half - 8.0, tall - 14.0, tall - 8.0]]:
		k.block(Vector3(at.x + float(e[0]), at.y + float(e[2]), deep - 3.0), Vector3(at.x + float(e[1]), at.y + float(e[3]), deep + 0.4), Kit.M.PAINT, iron(2.8, {"r": 1.0, "wear": 0.6}))
	k.block(Vector3(at.x - half, at.y - 0.2, deep - 7.0), Vector3(at.x + half, at.y + 4.0, deep + 0.8), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.6, "r": 0.9, "b": Vector4(0.6, 0.0, 0.1, 0.0)})
	k.block(Vector3(at.x - half + 1.0, at.y + tall - 14.0, deep - 3.0), Vector3(at.x + half - 1.0, at.y + tall - 7.4, deep + 0.7), Kit.M.PAINT, {"tint": SAFETY * 0.8, "wear": 0.62, "r": 0.6, "takes": true, "b": Vector4(0.7, 0.0, 0.05, 0.0)})
	k.mark(Kit.K.HAZARD, Vector3(at.x, at.y + tall - 10.7, deep + 0.7), Vector2(half - 1.0, 3.4), Kit.F.WALL, INK, 1.0, Vector4(9.0, 1.0, 0.0, 0.0))
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			k.put(Kit.S.BALL, Vector3(at.x + (half - 4.6) * float(s), at.y + tall * 0.5 + (tall * 0.5 - 12.0) * float(t) - 1.0, deep + 0.4), Vector3(1.7, 1.7, 1.1), Kit.M.PAINT, iron(2.2))
	k.close()
	k.card(0.0)
	for s in [-1.0, 1.0]:
		k.block(Vector3(at.x + half * float(s) - 1.6, at.y + 11.0, -4.0), Vector3(at.x + half * float(s) + 1.6, at.y + 24.0, 4.0), Kit.M.PAINT, iron(2.6))
		eye_ring(Vector3(at.x + (half + 7.0) * float(s), at.y + 17.0, 0.0), 6.4, Vector3(-float(s), 0.0, 0.0))
	k.uncard()
	k.card(3.0)      # 쇠줄을 문 소켓. 옆구리의 고리와 한 장에 담으면 윗면과 옆면 사이의 차례가 맞물려 소켓의 발이 윗면에 가린다
	k.put(Kit.S.CONE, Vector3(at.x, at.y - 7.0, 0.0), Vector3(5.0, 7.4, 5.0), Kit.M.PAINT, iron(2.0, {"a": Vector4(2.8, 5.0, 6.0, 0.0)}))
	k.uncard()

# 위에서 본 두께를 지닌 상자를 축(pivot) 둘레로 deg 만큼 기울여 놓는다. 휘거나 부서진 발판을 온전한 치수 그대로 적고 기울이기만 할 때 쓴다.
func tilt(lo: Vector3, hi: Vector3, pivot: Vector2, deg: float, mat: int, o: Dictionary = {}) -> void:
	var mid: Vector3 = (lo + hi) * 0.5
	var at: Vector2 = pivot + (Vector2(mid.x, mid.y) - pivot).rotated(deg_to_rad(deg))
	k.put(int(o.get("shape", Kit.S.BOX)), Vector3(at.x, at.y, mid.z), (hi - lo) * 0.5, mat, o.merged({"rot": Vector3(0.0, 0.0, deg + float(o.get("lean", 0.0)))}))

# 보스의 머리가 떨어져 얹히는 가운데 발판의 x0 에서 x1 까지의 한 토막. 앞에는 높이 24 의 판보가 있고 윗날개의 모서리가 밟는 자리다.
# pivot 과 deg 는 반쪽이 기운 축과 각이다. torn 은 뜯긴 끝 [왼쪽, 오른쪽]의 들쭉날쭉한 길이다(0 이면 반듯하다). missing 은 흰 칠이 떨어져 나간 자리 [x0, x1] 의 배열이다.
func deck_piece(x0: float, x1: float, y: float, pivot: Vector2, deg: float, torn: Vector2 = Vector2.ZERO, missing: Array = []) -> void:
	var plate: Dictionary = iron(2.0, {"takes": true, "wear": 0.62})
	var web: Dictionary = iron(1.9, {"takes": true, "wear": 0.55})
	var rim: Dictionary = iron(2.9, {"wear": 0.6})
	tilt(Vector3(x0, y, -50.0), Vector3(x1, y + 3.4, 17.0), pivot, deg, Kit.M.PAINT, plate)
	tilt(Vector3(x0 + torn.x * 0.4, y + 3.0, 12.4), Vector3(x1 - torn.y * 0.4, y + 21.4, 15.0), pivot, deg, Kit.M.PAINT, web)
	tilt(Vector3(x0 + torn.x, y + 21.0, 6.0), Vector3(x1 - torn.y, y + 24.0, 21.4), pivot, deg, Kit.M.PAINT, rim)
	tilt(Vector3(x0 + torn.x * 0.2, y + 3.6, 14.0), Vector3(x1 - torn.y * 0.2, y + 6.0, 19.6), pivot, deg, Kit.M.PAINT, rim)
	# 뜯긴 끝은 층마다 길이가 다르다
	for e in [[torn.x, x0, 1.0], [torn.y, x1, -1.0]]:
		if float(e[0]) > 0.0:
			var w: float = float(e[0])
			var a: float = float(e[1])
			var s: float = float(e[2])
			for q in [[0.75, 6.0, 10.0], [0.38, 10.0, 14.6], [0.62, 14.4, 18.0], [0.95, 17.6, 21.4]]:
				var b: float = a + w * (1.0 - float(q[0])) * s
				tilt(Vector3(minf(b, a + (w + 3.0) * s), y + float(q[1]), 12.2), Vector3(maxf(b, a + (w + 3.0) * s), y + float(q[2]), 15.2), pivot, deg, Kit.M.PAINT, web.merged({"tint": _dye(IRON * 1.9)}, true))
	var x: float = ceilf((x0 + 7.0) / 35.0) * 35.0
	while x < x1 - 4.0:
		if x - x0 > torn.x + 2.0 and x1 - x > torn.y + 2.0:
			tilt(Vector3(x - 1.5, y + 5.6, 14.0), Vector3(x + 1.5, y + 21.2, 20.4), pivot, deg, Kit.M.PAINT, rim)
		x += 35.0
	x = ceilf(x0 / 11.6) * 11.6 + 4.0
	while x < x1 - 3.0:
		var at: Vector2 = pivot + (Vector2(x, y + 4.8) - pivot).rotated(deg_to_rad(deg))
		k.put(Kit.S.BALL, Vector3(at.x, at.y, 19.8), Vector3(1.0, 1.0, 0.8), Kit.M.PAINT, iron(2.8))
		x += 11.6
	# 밟는 모서리의 흰 칠. 떨어져 나간 데에는 맨쇠가 드러난다
	tilt(Vector3(x0, y + 0.2, 15.0), Vector3(x1, y + 3.4, 21.0), pivot, deg, Kit.M.STEEL, {"tint": Color(0.17, 0.165, 0.16), "r": 0.6, "b": Vector4(0.8, 0.0, 0.0, 0.2)})
	var from: float = x0
	var gaps: Array = missing.duplicate()
	gaps.append([x1, x1])
	for g in gaps:
		var to: float = clampf(float(g[0]), from, x1)
		if to - from > 2.0:
			tilt(Vector3(from, y - 0.1, 15.6), Vector3(to, y + 3.8, 22.0), pivot, deg, Kit.M.PAINT, {"tint": LIP, "wear": 0.5, "r": 0.9, "b": Vector4(0.5, 0.0, 0.18, 0.0)})
		from = maxf(from, float(g[1]))

# 가운데 발판의 세 모습. hurt 0 은 멀쩡하고, 1 은 가운데가 3px 꺼지고 금이 갔고, 2 는 6px 꺼지고 판보가 두 동강 나기 직전이다.
# 밟는 높이는 끝까지 y 그대로다. 그림이 꺼지는 폭을 6px 로 묶은 까닭이 이것이다.
func mid_deck(x0: float, x1: float, y: float, hurt: int) -> void:
	var mid: float = (x0 + x1) * 0.5
	if hurt == 0:
		deck_piece(x0, x1, y, Vector2(x0, y), 0.0)
		return
	var deg: float = rad_to_deg(atan((3.0 if hurt == 1 else 6.0) / (mid - x0)))
	var torn: float = 5.0 if hurt == 1 else 17.0
	deck_piece(x0, mid + 1.0, y, Vector2(x0, y), deg, Vector2(0.0, torn), [[mid - 21.0, mid - 9.0]] if hurt == 1 else [[mid - 92.0, mid - 80.0], [mid - 34.0, mid - 6.0]])
	deck_piece(mid - 1.0, x1, y, Vector2(x1, y), -deg, Vector2(torn, 0.0), [[mid + 34.0, mid + 41.0]] if hurt == 1 else [[mid - 1.0, mid + 12.0], [mid + 34.0, mid + 47.0], [mid + 101.0, mid + 108.0]])
	var low: float = y + (3.0 if hurt == 1 else 6.0)
	for e in ([[-9.0, 13.0, 15.0, 7.0], [22.0, 12.0, 11.0, 6.0]] if hurt == 1 else [[-18.0, 13.0, 24.0, 8.5], [26.0, 12.0, 21.0, 8.0], [-66.0, 14.0, 12.0, 6.0], [71.0, 13.0, 13.0, 6.5]]):
		k.mark(Kit.K.CRACK, Vector3(mid + float(e[0]), y + float(e[1]), 15.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.008, 0.008, 0.008), 1.0, Vector4(float(e[0]) * 0.3, 0.0, 0.0, 0.0))
	k.mark(Kit.K.SCUFF, Vector3(mid, low, -14.0), Vector2(74.0, 30.0), Kit.F.TOP, Color(0.30, 0.29, 0.28), 0.6, Vector4(9.0, 0.0, 0.0, 0.0))
	if hurt == 1:
		tilt(Vector3(mid - 14.0, y + 21.6, 7.0), Vector3(mid + 6.0, y + 24.4, 21.8), Vector2(mid - 14.0, y + 22.0), 11.0, Kit.M.PAINT, iron(2.4))      # 휘어 내린 아랫날개
		return
	# 갈라진 틈에서 늘어진 것들: 휜 아랫날개, 떨어져 매달린 보강판, 끊긴 전선
	tilt(Vector3(mid - 42.0, y + 24.0, 8.0), Vector3(mid - 15.0, y + 26.8, 21.6), Vector2(mid - 42.0, y + 24.0), 24.0, Kit.M.PAINT, iron(2.5))
	tilt(Vector3(mid + 15.0, y + 24.0, 8.0), Vector3(mid + 37.0, y + 26.8, 21.6), Vector2(mid + 37.0, y + 24.0), -17.0, Kit.M.PAINT, iron(2.5))
	tilt(Vector3(mid + 3.0, y + 13.0, 16.0), Vector3(mid + 6.2, y + 33.0, 21.0), Vector2(mid + 4.0, y + 13.0), 16.0, Kit.M.PAINT, iron(2.6))
	for e in [[-11.0, 26.0, -5.0], [-4.0, 41.0, 3.0], [9.0, 31.0, 7.0]]:
		var a := Vector3(mid + float(e[0]), y + 12.0, 9.0)
		sheaf([a, a + Vector3(float(e[2]) * 0.3, float(e[1]) * 0.5, 2.0), a + Vector3(float(e[2]), float(e[1]), 3.0)], 1.3, 1, {"fine": 4, "tone": 1.5})

# 부서진 가운데 발판의 조각. 제자리에 모두 놓으면 두 동강 나기 직전의 모습(mid_deck 의 2)과 겹친다. 조각마다 도는 축을 돌려준다.
const CHIPS: Array = [[500.0, 556.0, 0.0, 9.0], [556.0, 604.0, 10.0, 7.0], [604.0, 641.0, 8.0, 15.0], [639.0, 678.0, 15.0, 9.0], [678.0, 727.0, 8.0, 10.0], [727.0, 780.0, 9.0, 0.0]]
func deck_chip(i: int, y: float) -> void:
	var e: Array = CHIPS[i]
	var left: bool = i < 3
	var deg: float = rad_to_deg(atan(6.0 / 140.0))
	deck_piece(float(e[0]), float(e[1]), y, Vector2(500.0 if left else 780.0, y), deg if left else -deg, Vector2(float(e[2]), float(e[3])))

# 작은 조각 셋: 흰 칠이 남은 모서리, 보강판, 휜 날개. 제자리는 가운데 틈의 둘레다.
func deck_bit(i: int, at: Vector2) -> void:
	match i:
		0:
			tilt(Vector3(at.x - 15.0, at.y - 2.0, 12.0), Vector3(at.x + 15.0, at.y + 1.8, 22.0), at, 9.0, Kit.M.PAINT, {"tint": LIP, "wear": 0.6, "r": 0.9, "b": Vector4(0.5, 0.0, 0.18, 0.0)})
			tilt(Vector3(at.x - 19.0, at.y + 1.0, 10.0), Vector3(at.x + 11.0, at.y + 4.0, 20.0), at, 9.0, Kit.M.PAINT, iron(2.2, {"wear": 0.7}))
		1:
			tilt(Vector3(at.x - 9.0, at.y - 8.0, 10.0), Vector3(at.x + 9.0, at.y + 8.0, 13.0), at, -21.0, Kit.M.PAINT, iron(1.9, {"wear": 0.7}))
			tilt(Vector3(at.x - 2.0, at.y - 9.0, 13.0), Vector3(at.x + 1.0, at.y + 9.0, 19.0), at, -21.0, Kit.M.PAINT, iron(2.6, {"wear": 0.7}))
		2:
			tilt(Vector3(at.x - 16.0, at.y - 1.5, 8.0), Vector3(at.x + 1.0, at.y + 1.5, 21.0), at, 13.0, Kit.M.PAINT, iron(2.4, {"wear": 0.7}))
			tilt(Vector3(at.x - 1.0, at.y - 1.5, 8.0), Vector3(at.x + 15.0, at.y + 1.5, 21.0), at, -22.0, Kit.M.PAINT, iron(2.4, {"wear": 0.7}))

# 부서진 추의 조각. 쇠틀에 콘크리트를 채운 추라서 깨지면 속이 드러난다. 0 왼쪽 끝, 1 오른쪽 끝, 2 가운데 위, 3 가운데 아래다.
# 넷을 제자리에 모으면 추와 겹친다. at 은 추 윗면의 가운데다.
func weight_chip(i: int, at: Vector3, half: float, tall: float, deep: float) -> void:
	const A: Array = [-10.0, -15.0, -8.0, -13.0, -17.0, -11.0]      # 깨진 금 둘이 줄마다 지나는 자리
	const B: Array = [9.0, 5.0, 12.0, 8.0, 14.0, 10.0]
	var d: RandomNumberGenerator = dice(at + Vector3(float(i) * 7.0, 1.0, 0.0))
	var plate: Dictionary = iron(2.3, {"r": 0.8, "wear": 0.7, "takes": true})
	var fill_: Dictionary = {"tint": _dye(STONE * 1.5), "b": Vector4(0.0, 0.0, 0.35, 0.25), "seed": 90 + i, "takes": false, "r": 1.8}
	var from: int = 3 if i == 3 else 0
	var to: int = 3 if i == 2 else 6
	var one: float = tall / 6.0
	for j in range(from, to):
		var a: float = [-half, float(B[j]), float(A[j]), float(A[j])][i]
		var b: float = [float(A[j]), half, float(B[j]), float(B[j])][i]
		var la: float = 0.0 if i == 0 else d.randf_range(2.5, 8.0)      # 속의 콘크리트는 뜯긴 쇠판보다 더 나와 있다
		var lb: float = 0.0 if i == 1 else d.randf_range(2.5, 8.0)
		var y: float = at.y + one * float(j)
		k.block(Vector3(at.x + a, y + (0.6 if j == 0 else -0.6), deep - 3.0), Vector3(at.x + b, y + one + 0.6, deep - 0.5), Kit.M.PAINT, plate.merged({"r": 0.1}, true))
		k.block(Vector3(at.x + a - la, y + 1.0, -deep + 2.0), Vector3(at.x + b + lb, y + one + 1.0, deep - 2.6), Kit.M.CONCRETE, fill_)
		if j % 2 == i % 2:
			for e in ([[a - la, -1.0]] if i != 0 else []) + ([[b + lb, 1.0]] if i != 1 else []):
				rod(Vector3(at.x + float(e[0]), y + one * 0.6, 6.0), Vector3(at.x + (float(e[0]) + d.randf_range(5.0, 10.0) * float(e[1])), y + one * 0.6 + d.randf_range(-3.0, 4.0), 8.0), 1.0, RUSTY * 1.3, Kit.M.RUST)
	if i < 2:      # 뜯기지 않은 쪽의 성한 쇠틀
		var s: float = -1.0 if i == 0 else 1.0
		k.block(Vector3(minf(at.x + half * s, at.x + 19.0 * s), at.y + 1.0, -deep), Vector3(maxf(at.x + half * s, at.x + 19.0 * s), at.y + tall - 4.0, deep - 0.4), Kit.M.PAINT, plate)
		k.block(Vector3(minf(at.x + half * s, at.x + 30.0 * s), at.y + 6.0, deep - 3.0), Vector3(maxf(at.x + half * s, at.x + 30.0 * s), at.y + tall - 8.0, deep + 0.4), Kit.M.PAINT, iron(2.8, {"r": 1.0, "wear": 0.6}))
	var x0: float = at.x + [-half, float(B[0]), float(A[0]), float(A[5])][i]
	var x1: float = at.x + [float(A[0]), half, float(B[0]), float(B[5])][i]
	if i != 3:
		k.block(Vector3(x0, at.y, -deep), Vector3(x1, at.y + 2.4, deep - 4.0), Kit.M.PAINT, plate)
		k.block(Vector3(x0, at.y - 0.2, deep - 7.0), Vector3(x1, at.y + 4.0, deep + 0.8), Kit.M.PAINT, {"tint": SAFETY, "wear": 0.72, "r": 0.9, "b": Vector4(0.6, 0.0, 0.1, 0.0)})
	if i != 2:
		x0 = at.x + [-half - 1.0, float(B[5]), 0.0, float(A[5])][i]
		x1 = at.x + [float(A[5]), half + 1.0, 0.0, float(B[5])][i]
		k.block(Vector3(x0, at.y + tall - 7.0, -deep), Vector3(x1, at.y + tall, deep), Kit.M.STEEL, {"tint": Color(0.200, 0.198, 0.194), "r": 1.6, "b": Vector4(0.7, 0.0, 0.0, 0.3)})
		k.block(Vector3(x0, at.y + tall - 14.0, deep - 3.0), Vector3(x1, at.y + tall - 7.4, deep + 0.7), Kit.M.PAINT, {"tint": SAFETY * 0.8, "wear": 0.72, "r": 0.6, "takes": true, "b": Vector4(0.7, 0.0, 0.05, 0.0)})
		k.mark(Kit.K.HAZARD, Vector3(at.x, at.y + tall - 10.7, deep + 0.7), Vector2(half - 1.0, 3.4), Kit.F.WALL, INK, 1.0, Vector4(9.0, 1.0, 0.0, 0.0))

# 끊긴 쇠줄의 끝. at 은 성한 줄과 이어지는 윗 끝이고, 아래로 가닥이 풀려 저마다 휘었다.
func rope_end(at: Vector3) -> void:
	p.rope(at, at + Vector3(0.0, 9.0, 0.0), 2.2, Color(0.17, 0.17, 0.17))
	for e in [[-7.0, 21.0, -3.0], [-3.0, 27.0, 4.0], [1.0, 18.0, 5.0], [4.0, 25.0, -2.0], [8.5, 19.0, 2.0], [-1.5, 15.0, -5.0]]:
		var tip: Vector3 = at + Vector3(float(e[0]), float(e[1]), float(e[2]))
		sheaf([at + Vector3(float(e[0]) * 0.12, 6.0, 0.0), at + Vector3(float(e[0]) * 0.3, 11.0, float(e[2]) * 0.3), tip.lerp(at + Vector3(float(e[0]) * 1.5, float(e[1]) * 0.6, 0.0), 0.35), tip], 0.62, 1, {"fine": 3, "tint": Color(0.20, 0.20, 0.20)})

# ── 자재 열차 ──────────────────────────────────────────────

# 열차의 치수. 지붕은 바닥에서 84 위이고 앞뒤로 -34 에서 34 까지다. 바퀴는 두 레일(z -24, 24) 위에 선다.
const TALL: float = 84.0
const WIDE: float = 34.0

# 차대와 바퀴. x 는 가운데, half 는 길이의 반이다. 오른쪽 끝에 다음 화차로 이어지는 연결기가 나온다.
func bogie(x: float, half: float, y: float, joint: bool = true) -> void:
	k.block(Vector3(x - half, y - 22.0, -WIDE + 2.0), Vector3(x + half, y - 14.0, WIDE - 1.6), Kit.M.PAINT, iron(1.2, {"wear": 0.6}))
	k.block(Vector3(x - half + 4.0, y - 15.0, -20.0), Vector3(x + half - 4.0, y - 5.0, 20.0), Kit.M.PLAIN, DULL)
	for s in [-1.0, 1.0]:
		var at: float = x + (half - 34.0) * float(s)
		k.block(Vector3(at - 27.0, y - 16.0, 25.0), Vector3(at + 27.0, y - 9.0, 31.0), Kit.M.PAINT, iron(1.7, {"r": 1.6, "wear": 0.6}))
		for d in [-15.0, 15.0]:
			disc(Vector3(at + float(d), y - 9.4, 23.0), 8.4, 3.0, Kit.M.STEEL, {"tint": Color(0.165, 0.160, 0.155), "r": 0.8, "b": Vector4(0.7, 0.0, 0.0, 0.3)})
			disc(Vector3(at + float(d), y - 9.4, 26.6), 5.0, 1.0, Kit.M.PAINT, iron(0.9))
			disc(Vector3(at + float(d), y - 9.4, 31.4), 3.2, 1.4, Kit.M.PAINT, iron(2.0, {"wear": 0.7}))
	k.block(Vector3(x - half - 3.0, y - 24.0, -26.0), Vector3(x - half + 1.0, y - 11.0, 26.0), Kit.M.PAINT, {"tint": _dye(SAFETY * 0.55), "wear": 0.8, "r": 0.8, "b": Vector4(0.9, 0.0, 0.0, 0.2)})
	k.block(Vector3(x + half - 1.0, y - 24.0, -26.0), Vector3(x + half + 3.0, y - 11.0, 26.0), Kit.M.PAINT, {"tint": _dye(SAFETY * 0.55), "wear": 0.8, "r": 0.8, "b": Vector4(0.9, 0.0, 0.0, 0.2)})
	if joint:
		k.bar(Kit.S.BOX, Vector3(x + half + 2.0, y - 18.0, 2.0), Vector3(x + half + 17.0, y - 18.0, 2.0), 2.6, 4.0, Kit.M.PAINT, iron(1.0, {"wear": 0.7}))

# 앞머리. 오른쪽을 보고 달린다. 앞쪽은 운전실이고 뒤쪽은 낮은 전지함이다. 사람은 타고 있지 않다.
# 요원에게 달려오는 것이므로 몸 전체를 노랗게 칠했다. 뒤에 끌려오는 화차는 잿빛이다.
func loco(x: float, y: float) -> void:
	var skin_: Dictionary = {"tint": Color(0.330, 0.236, 0.050), "wear": 0.66, "r": 3.0, "takes": true, "b": Vector4(0.9, 0.0, 0.04, 0.0)}
	k.mass(Vector3(x - 88.0, y - 66.0, -WIDE), Vector3(x + 26.0, y - 14.0, WIDE), {"sides": "lrt", "tol": 5.0})
	k.block(Vector3(x - 88.0, y - 65.0, -WIDE), Vector3(x + 26.0, y - 14.0, WIDE - 1.6), Kit.M.PAINT, skin_)
	for i in 3:
		var a: float = x - 82.0 + 35.0 * float(i)
		k.block(Vector3(a, y - 66.0, -WIDE + 5.0), Vector3(a + 31.0, y - 63.0, WIDE - 4.0), Kit.M.PAINT, iron(1.3, {"r": 1.0, "wear": 0.6}))
		k.block(Vector3(a + 1.0, y - 57.0, WIDE - 3.0), Vector3(a + 30.0, y - 26.0, WIDE), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": _dye(IRON * 1.3), "wear": 0.5, "a": Vector4(4.4, 1.0, 0.8, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.2)})
	k.close()
	k.mass(Vector3(x + 26.0, y - TALL, -WIDE), Vector3(x + 88.0, y - 14.0, WIDE), {"sides": "lrt", "tol": 6.0})
	k.block(Vector3(x + 26.0, y - TALL + 0.6, -WIDE), Vector3(x + 86.0, y - 14.0, WIDE - 1.6), Kit.M.PAINT, skin_)
	k.block(Vector3(x + 25.0, y - TALL, -WIDE), Vector3(x + 88.0, y - TALL + 3.4, WIDE), Kit.M.PAINT, iron(1.1, {"r": 1.4, "wear": 0.6}))
	k.block(Vector3(x + 35.0, y - 73.0, WIDE - 4.0), Vector3(x + 74.0, y - 50.0, WIDE - 0.8), Kit.M.PANE, {"tint": Color(0.020, 0.021, 0.023), "b": Vector4(0.0, 0.0, 0.4, 1.0), "r": 2.0, "takes": false})
	k.block(Vector3(x + 84.0, y - 74.0, -25.0), Vector3(x + 87.0, y - 51.0, 25.0), Kit.M.PANE, {"tint": Color(0.020, 0.021, 0.023), "b": Vector4(0.0, 0.0, 0.4, 1.0), "r": 2.0, "takes": false})
	for z in [-21.0, 21.0]:
		k.put(Kit.S.CYL, Vector3(x + 86.4, y - 39.0, float(z)), Vector3(6.4, 1.6, 6.4), Kit.M.PAINT, iron(2.2, {"rot": Vector3(0.0, 0.0, 90.0)}))
		k.put(Kit.S.CYL, Vector3(x + 87.4, y - 39.0, float(z)), Vector3(4.6, 1.2, 4.6), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.34, 0.34, 0.33), "takes": false})
	k.block(Vector3(x + 26.0, y - 30.0, WIDE - 3.0), Vector3(x + 87.0, y - 16.0, WIDE), Kit.M.PAINT, {"tint": SAFETY * 0.8, "wear": 0.66, "r": 0.8, "takes": true, "b": Vector4(0.8, 0.0, 0.04, 0.0)})
	k.mark(Kit.K.HAZARD, Vector3(x + 56.0, y - 23.0, WIDE), Vector2(31.0, 7.0), Kit.F.WALL, INK, 1.0, Vector4(12.0, 1.0, 0.0, 0.0))
	k.block(Vector3(x + 84.0, y - 30.0, -WIDE), Vector3(x + 88.0, y - 16.0, WIDE), Kit.M.PAINT, {"tint": SAFETY * 0.8, "wear": 0.66, "r": 0.8, "takes": true, "b": Vector4(0.8, 0.0, 0.04, 0.0)})
	k.mark(Kit.K.HAZARD, Vector3(x + 88.0, y - 23.0, 0.0), Vector2(WIDE, 7.0), Kit.F.SIDE, INK, 1.0, Vector4(12.0, 1.0, 0.0, 0.0))
	k.close()
	k.card(WIDE - 1.0)
	bogie(x, 86.0, y, false)
	rod(Vector3(x + 30.0, y - 62.0, WIDE + 1.6), Vector3(x + 30.0, y - 34.0, WIDE + 1.6), 1.2, _dye(IRON * 2.4))
	k.uncard()

# 화차 하나. what 은 짐이다: 0 케이블을 감은 얼레 셋을 실은 틀, 1 문이 달린 유개차, 2 천을 덮은 무개차, 3 고철을 실은 통
# 앞머리(176)와 화차(160) 넷을 16 씩 띄워 이으면 모두 880 이다.
func wagon(what: int, x: float, y: float) -> void:
	const HALF: float = 80.0
	var body: Dictionary = {"tint": _dye([Color(0.176, 0.180, 0.186), Color(0.236, 0.236, 0.232), Color(0.190, 0.192, 0.188), Color(0.196, 0.172, 0.156)][what]), "wear": [0.5, 0.55, 0.55, 0.8][what], "r": 1.2, "takes": true, "b": Vector4(0.9, 0.0, 0.03, 0.0)}
	var rib: Dictionary = body.merged({"tint": (body["tint"] as Color) * 1.35}, true)
	var floor_: float = y - 22.0
	match what:
		0:
			k.mass(Vector3(x - HALF, y - TALL, -WIDE), Vector3(x + HALF, y - 14.0, WIDE), {"sides": "lrt", "tol": 6.0, "hollow": true})
			k.block(Vector3(x - HALF, y - TALL, -WIDE), Vector3(x + HALF, y - TALL + 4.4, WIDE), Kit.M.PAINT, body)
			k.block(Vector3(x - HALF, floor_ - 2.0, -WIDE), Vector3(x + HALF, floor_ + 8.0, WIDE - 1.6), Kit.M.PAINT, body)
			k.block(Vector3(x - HALF + 2.0, y - TALL + 4.0, -WIDE), Vector3(x + HALF - 2.0, floor_, -WIDE + 3.0), Kit.M.PAINT, body.merged({"tint": (body["tint"] as Color) * 0.5}, true))
			for e in [-HALF, -28.0, 24.0, HALF - 4.0]:
				k.block(Vector3(x + float(e), y - TALL + 3.0, WIDE - 5.0), Vector3(x + float(e) + 4.0, floor_ + 1.0, WIDE), Kit.M.PAINT, rib)
			for s in [-1.0, 1.0]:
				var ex: float = x + (HALF - 2.0) * float(s)
				k.block(Vector3(ex - 2.0, y - TALL + 3.0, -WIDE), Vector3(ex + 2.0, floor_ + 1.0, WIDE - 1.0), Kit.M.PAINT, body)
				k.bar(Kit.S.BOX, Vector3(ex + 2.0 * float(s), y - TALL + 6.0, -WIDE + 4.0), Vector3(ex + 2.0 * float(s), floor_, WIDE - 4.0), 1.4, 2.4, Kit.M.PAINT, rib)
			k.close()
			k.card(20.0)
			for i in 3:
				var at := Vector3(x + [-52.0, 0.0, 52.0][i], floor_ - 26.0, 0.0)
				var tone: float = [1.6, 2.6, 1.2][i]
				var r: float = [21.5, 17.0, 23.0][i]
				k.bar(Kit.S.PIPE, at - Vector3(17.0, 0.0, 0.0), at + Vector3(17.0, 0.0, 0.0), r, r, Kit.M.RUBBER, {"tint": _dye(CORD * tone), "takes": false, "a": Vector4(r - 1.5, 3.7, 1.25, 0.0)})
				for s in [-1.0, 1.0]:
					k.bar(Kit.S.CYL, at + Vector3(16.0 * float(s), 0.0, 0.0), at + Vector3(19.4 * float(s), 0.0, 0.0), 25.6, 25.6, Kit.M.WOOD, {"tint": Color(0.190, 0.160, 0.128), "wear": 0.6, "r": 0.8})
			k.uncard()
		1:
			k.mass(Vector3(x - HALF, y - TALL, -WIDE), Vector3(x + HALF, y - 14.0, WIDE), {"sides": "lrt", "tol": 5.0})
			k.block(Vector3(x - HALF, y - TALL + 1.6, -WIDE), Vector3(x + HALF, y - 15.0, WIDE - 2.4), Kit.M.PAINT, body)
			for i in 8:
				var a: float = lerpf(x - HALF + 2.0, x + HALF - 2.0, float(i) / 7.0)
				k.block(Vector3(a - 2.0, y - TALL + 0.4, -WIDE), Vector3(a + 2.0, y - 18.0, WIDE - (2.0 if absf(a - x) < 30.0 else 0.0)), Kit.M.PAINT, rib)
			k.block(Vector3(x - 28.0, y - TALL + 8.0, WIDE - 3.0), Vector3(x + 28.0, y - 20.0, WIDE - 0.4), Kit.M.PAINT, rib)
			k.block(Vector3(x - 0.7, y - TALL + 8.0, WIDE - 1.0), Vector3(x + 0.7, y - 20.0, WIDE - 0.1), Kit.M.PLAIN, HOLE)
			for d in [-7.0, 7.0]:
				k.bar(Kit.S.CYL, Vector3(x + float(d), y - 66.0, WIDE - 0.4), Vector3(x + float(d), y - 34.0, WIDE - 0.4), 1.2, 1.2, Kit.M.PAINT, iron(2.4))
			k.block(Vector3(x - 58.0, y - TALL + 4.0, WIDE - 3.0), Vector3(x + 32.0, y - TALL + 8.0, WIDE + 0.4), Kit.M.PAINT, iron(1.2))
			for z in [-20.0, 0.0, 20.0]:
				k.block(Vector3(x - HALF, y - TALL, float(z) - 2.0), Vector3(x + HALF, y - TALL + 3.0, float(z) + 2.0), Kit.M.PAINT, iron(0.9))
			k.close()
		2:
			k.mass(Vector3(x - HALF, y - 56.0, -WIDE), Vector3(x + HALF, y - 14.0, WIDE), {"sides": "lr", "tol": 5.0})
			k.block(Vector3(x - HALF, y - 54.0, -WIDE), Vector3(x + HALF, y - 15.0, WIDE - 2.6), Kit.M.PAINT, body)
			k.block(Vector3(x - HALF, y - 56.0, -WIDE), Vector3(x + HALF, y - 51.0, WIDE), Kit.M.PAINT, rib)
			for i in 7:
				var a: float = lerpf(x - HALF + 3.0, x + HALF - 3.0, float(i) / 6.0)
				k.block(Vector3(a - 2.6, y - 54.0, -WIDE), Vector3(a + 2.6, y - 18.0, WIDE - 0.2), Kit.M.PAINT, rib)
			k.close()
			k.mass(Vector3(x - HALF + 5.0, y - TALL, -WIDE + 3.0), Vector3(x + HALF - 5.0, y - 50.0, WIDE - 1.0), {"sides": "lrt", "tol": 9.0})
			k.put(Kit.S.CLOTH, Vector3(x, y - 64.0, 1.0), Vector3(HALF - 2.0, 21.0, WIDE + 1.0), Kit.M.TARP, {"tint": _dye(Color(0.205, 0.206, 0.192)), "a": Vector4(17.0, 2.2, 2.4, 0.0), "r": 4.0, "wear": 0.4, "takes": false})
			for a in [-55.0, -19.0, 22.0, 51.0]:
				k.block(Vector3(x + float(a) - 1.4, y - TALL + 0.6, -WIDE + 2.6), Vector3(x + float(a) + 1.4, y - 50.0, WIDE - 0.6), Kit.M.TARP, {"tint": _dye(Color(0.100, 0.096, 0.088)), "r": 5.0, "wear": 0.4})
			k.close()
		3:
			k.mass(Vector3(x - HALF, y - 72.0, -WIDE), Vector3(x + HALF, y - 14.0, WIDE), {"sides": "lr", "tol": 5.0, "hollow": true})
			for z in [-WIDE, WIDE - 5.0]:
				k.block(Vector3(x - HALF, y - 72.0, float(z)), Vector3(x + HALF, y - 15.0, float(z) + 3.0), Kit.M.PAINT, body)
			for s in [-1.0, 1.0]:
				k.block(Vector3(x + HALF * float(s) - (3.0 if s > 0.0 else 0.0), y - 72.0, -WIDE), Vector3(x + HALF * float(s) + (0.0 if s > 0.0 else 3.0), y - 15.0, WIDE - 2.0), Kit.M.PAINT, body)
				for z in [-22.0, 0.0, 22.0]:
					k.block(Vector3(x + HALF * float(s) - 1.4, y - 70.0, float(z) - 2.0), Vector3(x + HALF * float(s) + 1.4, y - 16.0, float(z) + 2.0), Kit.M.PAINT, rib)
			k.block(Vector3(x - HALF, y - 73.0, WIDE - 6.0), Vector3(x + HALF, y - 68.0, WIDE), Kit.M.PAINT, rib)
			for i in 6:
				var a: float = lerpf(x - HALF + 3.0, x + HALF - 3.0, float(i) / 5.0)
				k.block(Vector3(a - 2.8, y - 70.0, WIDE - 4.0), Vector3(a + 2.8, y - 17.0, WIDE), Kit.M.PAINT, rib)
			k.close()
			k.card(0.0)
			k.put(Kit.S.HEAP, Vector3(x, y - 68.0, -2.0), Vector3(HALF - 6.0, 11.0, WIDE - 6.0), Kit.M.PLAIN, {"tint": Color(0.050, 0.047, 0.045), "a": Vector4(0.3, 0.5, 9.0, 9.0), "takes": false})
			var d: RandomNumberGenerator = dice(Vector3(x, y, 3.0))
			for i in 40:
				var at := Vector3(x + d.randf_range(-HALF + 14.0, HALF - 14.0), y - d.randf_range(70.0, 79.0), d.randf_range(-20.0, 24.0))
				var how: Dictionary = iron(d.randf_range(0.7, 2.6), {"rot": Vector3(d.randf_range(-40.0, 40.0), d.randf_range(0.0, 180.0), d.randf_range(-24.0, 24.0)), "wear": 0.85})
				if i % 3 == 0:
					k.put(Kit.S.CYL, at, Vector3(2.0, d.randf_range(9.0, 17.0), 2.0), Kit.M.PAINT, how.merged({"rot": Vector3(0.0, d.randf_range(0.0, 180.0), 90.0 + d.randf_range(-16.0, 16.0))}, true))
				else:
					k.put(Kit.S.BOX, at, Vector3(d.randf_range(5.0, 13.0), d.randf_range(0.9, 3.4), d.randf_range(4.0, 9.0)), Kit.M.PAINT, how)
			k.uncard()
	k.card(WIDE - 1.0)
	bogie(x, HALF, y)
	k.uncard()
