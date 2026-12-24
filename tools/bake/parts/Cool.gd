extends "res://tools/bake/parts/Common.gd"

# 막 2(냉각동과 응축실)의 부품. 바깥 공기를 들여 거르고, 덕트로 모아 송풍기로 보내는 설비다.
#     var c: RefCounted = Cool.new(kit)
#     c.louver(380.0, 870.0, 86.0, 528.0, -560.0, 16.0)
#
# 막 2 의 빛은 형광등이다. 비추는 빛은 WHITE, 켜진 관의 유리는 TUBE 로 적는다. 호박색은 나가는 문에서만 나온다.
# 치수의 근거: 댐퍼의 날개는 가운데 축으로 돌고 긴 막대 하나가 한 칸을 함께 여닫는다. 필터는 쇠틀에 칸칸이 끼운다. 덕트는 가지가 모일 때마다 굵어진다.

const Devices: GDScript = preload("res://tools/bake/Devices.gd")

const SOLE: float = 0.7      # 바닥에 선 것의 발과 천장에 매단 것의 끝을 이만큼 띄운다. 바닥이나 천장을 뚫은 것이 있으면 그 깊이마다 바닥과 천장의 그림이 나뉘어 판의 화소와 그리는 네모가 몇 배로 는다
const WHITE: Color = Color(0.86, 1.0, 0.90)            # 형광등이 비추는 빛(#dcebdd)
const TUBE: Color = Color(0.92, 1.0, 0.95)             # 켜진 형광관
const MACHINE: Color = Color(0.074, 0.092, 0.085)      # 기계와 철골의 칠. 녹색이 도는 짙은 회색
const PANEL: Color = Color(0.150, 0.172, 0.160)        # 칠한 강판 벽
const SHEET: Color = Color(0.300, 0.310, 0.306)        # 덕트의 아연 철판
const CLEAN: Vector4 = Vector4(-0.6, 1.0, 0.0, 0.0)      # 녹도 아연의 꽃무늬도 없는 새 철판

# ── 바깥 공기를 들이는 자리 ────────────────────────────────

# 공기를 들이는 댐퍼 한 칸. 날개가 가운데 축으로 돌며 여닫히므로 칸마다 벌어진 각도가 다를 수 있다. 빗물은 바깥의 갓이 막으므로 날개의 앞 끝이 아래로 숙어도 된다.
# x0~x1 과 y0~y1 은 날개가 찬 네모, z 는 축이 지나는 깊이다. tilt 는 날개가 숙인 각도(도)로, 0 이면 눕고 90 이면 서서 막는다. 앞쪽 끝이 아래를 본다.
# o: pitch(날개의 간격 34), chord(날개의 앞뒤 길이 36), thick(날개의 반 두께 1.5), posts(축을 무는 세로 살의 x), link(날개를 함께 돌리는 막대의 x), tint,
#    stuck(걸려서 따로 노는 날개. {위에서 센 차례: 숙인 각도}. 닫힌 칸에 하나쯤 있으면 그 틈으로 빛이 한 줄 샌다)
# 날개는 뒤에서 드는 빛을 비스듬히 받으므로 번들거리는 칠로 하면 온 벽이 흰 줄이 된다. 무늬 없는 재질을 쓴다.
func louver(x0: float, x1: float, y0: float, y1: float, z: float, tilt: float, o: Dictionary = {}) -> void:
	var pitch: float = float(o.get("pitch", 34.0))
	var half: float = float(o.get("chord", 36.0)) * 0.5
	var t: float = float(o.get("thick", 1.5))
	var tint: Color = o.get("tint", MACHINE)
	var d: RandomNumberGenerator = dice(Vector3(x0, y0, z))
	var xs: Array = [x0] + (o.get("posts", []) as Array) + [x1]
	var rows: int = int(roundf((y1 - y0) / pitch))
	k.card(z + 8.0)      # 날개는 옆으로 길어 깊이가 조금 달라도 표가 나지 않는다. 살과 테의 깊이에 맞춘다
	for i in rows:
		var y: float = y0 + pitch * (float(i) + 0.5)
		var stuck: bool = (o.get("stuck", {}) as Dictionary).has(i)
		var lean: float = float(o["stuck"][i]) if stuck else tilt
		for j in xs.size() - 1:
			var a: float = float(xs[j]) + 2.6
			var b: float = float(xs[j + 1]) - 2.6
			k.put(Kit.S.BOX, Vector3((a + b) * 0.5, y, z), Vector3((b - a) * 0.5, t, half), Kit.M.PLAIN, {"rot": Vector3(-lean + d.randf_range(-1.4, 1.4), 0.0, 0.0), "tint": tint * d.randf_range(0.84, 1.14) * (0.35 if stuck else 1.0), "r": 0.5, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 0.9 if stuck else 0.0)})      # 앞으로 기운 날개의 윗면은 바깥 빛을 비스듬히 되비춰 하얗게 탄다. 빛을 먹게 해야 밝은 턱으로 보이지 않는다
		rod(Vector3(x0, y, z), Vector3(x1, y, z), 1.9, tint * 0.7)
	for x in xs.slice(1, xs.size() - 1):
		p.plate(Vector3(float(x) - 2.6, y0, z - 8.0), Vector3(float(x) + 2.6, y1, z + 8.0), tint * 0.8, 0.4)
	for e in [[x0 - 4.0, x0 + 1.0], [x1 - 1.0, x1 + 4.0]]:
		p.plate(Vector3(float(e[0]), y0 - 4.0, z - 12.0), Vector3(float(e[1]), y1 + 4.0, z + 12.0), tint * 0.9, 0.4)
	p.plate(Vector3(x0, y0 - 4.0, z - 12.0), Vector3(x1, y0 + 1.0, z + 12.0), tint * 0.9, 0.4)      # 아래 테는 두지 않는다. 그 윗면이 바깥 빛을 정통으로 받아 하얀 턱으로 보인다. 날개는 벽의 턱 위에 바로 선다
	if o.has("link"):      # 날개마다 짧은 팔이 나와 막대 하나에 물린다
		var lx: float = float(o["link"])
		var tip := Vector2(0.0, 0.0)
		for i in rows:
			var y: float = y0 + pitch * (float(i) + 0.5)
			var ang: float = deg_to_rad(float((o.get("stuck", {}) as Dictionary).get(i, tilt)))
			tip = Vector2(sin(ang), cos(ang)) * (half + 4.0)
			bar(Vector3(lx, y, z), Vector3(lx, y + tip.x, z + tip.y), 1.5, 1.5, tint * 1.3)
		rod(Vector3(lx + 2.4, y0 + pitch * 0.5 + tip.x - 6.0, z + tip.y), Vector3(lx + 2.4, y1 - pitch * 0.5 + tip.x + 6.0, z + tip.y), 1.5, tint * 1.5)
	k.uncard()

# 댐퍼를 여닫는 전동기와 감속기. 벽에 붙어 옆의 막대를 밀고 당긴다. at 은 벽에 닿는 자리, dir 은 막대가 있는 쪽(1 오른쪽, -1 왼쪽)이다.
func actuator(at: Vector3, dir: float, reach: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", MACHINE)
	k.card(at.z)
	p.bolted(at + Vector3(0.0, 0.0, 1.6), Vector2(11.0, 16.0), 1.6, tint, Vector2(18.0, 13.0))
	p.plate(at + Vector3(-7.0, -8.0, 1.0), at + Vector3(7.0, 9.0, 13.0), tint * 1.4, 0.4)
	k.put(Kit.S.CYL, at + Vector3(0.0, -17.0, 7.5), Vector3(5.4, 9.0, 5.4), Kit.M.PAINT, {"tint": tint * 1.2, "wear": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, at + Vector3(0.0, 0.0, 14.0), Vector3(4.6, 1.6, 4.6), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint * 1.6, "wear": 0.5})
	bar(at + Vector3(0.0, 0.0, 15.6), at + Vector3(reach * dir, 5.0, 15.6), 2.0, 1.0, tint * 1.7)
	k.uncard()
	settle(was)

# ── 거르는 자리 ───────────────────────────────────────────

# 필터 한 묶음. 주름 잡힌 필터를 쇠틀에 칸칸이 끼운다. x0 은 왼쪽 끝, y1 은 밑변, z 는 틀의 앞면이고 cell 은 한 칸의 크기다.
# look 은 칸(열, 줄)을 받아 Vector2(때가 찬 정도 0~1, 뒤에서 비쳐 드는 빛)를 돌려준다. 때가 음수면 필터를 빼 둔 빈 칸이다.
func filter_bank(x0: float, y1: float, z: float, cols: int, rows: int, cell: float, look: Callable, o: Dictionary = {}) -> void:
	var y0: float = y1 - cell * float(rows)
	var x1: float = x0 + cell * float(cols)
	var tint: Color = o.get("tint", MACHINE * 1.1)
	k.card(z)
	for j in rows:
		for i in cols:
			var a: Vector2 = look.call(i, j)
			if a.x >= 0.0:
				filter(Vector3(x0 + cell * (float(i) + 0.5), y0 + cell * (float(j) + 0.5), z - 5.0), cell * 0.5 - 1.6, a.x, a.y)
	for i in cols + 1:
		p.plate(Vector3(x0 + cell * float(i) - 1.7, y0 - 1.7, z - 10.0), Vector3(x0 + cell * float(i) + 1.7, y1 + 1.7, z), tint, 0.3)
	for j in rows + 1:
		p.plate(Vector3(x0 - 1.7, y0 + cell * float(j) - 1.7, z - 10.0), Vector3(x1 + 1.7, y0 + cell * float(j) + 1.7, z + 0.5), tint, 0.3)
	k.uncard()

# 필터 한 장. 주름 잡은 흰 천이라 뒤가 밝으면 빛이 비쳐 든다. 때가 차면 갈색이 되고 빛도 막힌다. glow 는 뒤에서 비쳐 드는 빛의 세기(0 이면 없음)다.
# 비쳐 드는 빛은 면이 스스로 내는 빛으로 적으므로 둘레를 밝히지 못한다. 방을 비추는 몫은 등을 따로 놓는다.
func filter(at: Vector3, half: float, a: float, glow: float = 0.0, q: Quaternion = Quaternion.IDENTITY) -> void:
	var d: RandomNumberGenerator = dice(at)
	var full: float = pow(clampf(a, 0.0, 1.0), 0.6)
	var cloth: Color = Color(0.36, 0.37, 0.345).lerp(Color(0.098, 0.082, 0.062), full) * d.randf_range(0.94, 1.05)
	k.put(Kit.S.WAVE, at, Vector3(half - 2.0, half - 2.0, 3.6), Kit.M.PAINT, {"quat": q, "tint": cloth, "wear": 0.0, "r": 0.2, "seed": int(d.randi() & 511), "takes": false, "a": Vector4(4.6, 1.3, 0.0, 0.0), "b": Vector4(0.0, 0.0, glow * lerpf(1.0, 0.16, full) * d.randf_range(0.90, 1.06), 0.0)})
	for y in [-0.36, 0.36]:      # 주름을 잡아 주는 끈
		k.put(Kit.S.BOX, at + q * Vector3(0.0, half * float(y), 3.7), Vector3(half - 2.0, 0.55, 0.3), Kit.M.PLAIN, {"quat": q, "tint": cloth * 0.55, "takes": false})
	for s in [-1.0, 1.0]:
		for e in [[Vector3((half - 1.0) * float(s), 0.0, 0.8), Vector3(1.2, half, 4.4)], [Vector3(0.0, (half - 1.0) * float(s), 0.8), Vector3(half, 1.2, 4.4)]]:
			k.put(Kit.S.BOX, at + q * (e[0] as Vector3), e[1], Kit.M.PLAIN, {"quat": q, "tint": cloth.lerp(Color(0.13, 0.125, 0.11), 0.6), "r": 0.3, "takes": false})

# ── 나르는 자리 ───────────────────────────────────────────

# 둥근 덕트. 아연 철판을 감아 만든 관이라 토막마다 얇은 테가 있다. pts 는 관의 가운데 줄이 지나는 점들이고, 직각으로 꺾이는 데에는 굽은 관이 들어간다.
# 앞뒤로 뻗는 토막은 넣지 않는다. 벽에서 나오는 자리는 intake_box 로, 옆벽으로 들어가는 자리는 wall 로 만든다.
# 한 줄로 이어진 덕트는 모두 같은 깊이의 그림 한 장에 담긴다. 굵은 가로 토막은 그 위에 통(k.barrel)을 하나 더 겹쳐서, 테와 벽에 닿는 끝이 옆에서 볼 때 둥글게 휜다.
# o: tint, bend(굽는 반지름. 관의 반지름의 1.15 배), hang(매단 띠쇠의 x 들), top(띠쇠가 박힌 천장의 높이), wall(마지막 점이 옆벽에 닿으면 참. 벽에 덮개가 붙는다), wall0(첫 점이 옆벽에서 나오면 참), fat(이보다 굵은 가로 토막은 둥글게 감아 굽는다. 30)
func duct(pts: Array, r: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", SHEET)
	var bend: float = float(o.get("bend", r * 1.15))
	var tubes: Array = []      # 곧은 토막 [a, b]
	var rings: Array = []      # 테 [가운데, 방향, 반 너비, 반지름, 색]
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d: Vector3 = (b - a).normalized()
		if i > 0:
			a += d * bend
		if i < pts.size() - 2:
			b -= d * bend
		tubes.append([a, b])
		var g: RandomNumberGenerator = dice(a)
		var long_: float = (b - a).length()
		var at: float = 1.5
		while at < long_ - 1.0:      # 토막을 이은 테. 검게 칠하면 관이 거기서 끊긴 것처럼 보이므로 관과 같은 철판이다
			rings.append([a + d * at, d, 1.5, r + 1.7, tint * 0.80])
			at += g.randf_range(86.0, 128.0)
			if long_ - at < 40.0:
				at = maxf(at, long_ - 1.5)
		if i < pts.size() - 2:      # 굽은 토막은 쐐기꼴 조각 넷을 이어 붙인 것이라 이음매가 부챗살처럼 셋 있다
			var e: Vector3 = ((pts[i + 2] as Vector3) - (pts[i + 1] as Vector3)).normalized()
			var c: Vector3 = (pts[i + 1] as Vector3) + (e - d) * bend
			for q in [20.0, 45.0, 70.0]:
				var w: float = deg_to_rad(float(q))
				rings.append([c + (d * sin(w) - e * cos(w)) * bend, d * cos(w) + e * sin(w), 1.1, r + 1.0, tint * 0.84])
	var end: Vector3 = pts[pts.size() - 1]
	var flanges: Array = []      # 옆벽에 볼트로 물린 덮개
	if bool(o.get("wall", false)):
		var d: Vector3 = (end - (pts[pts.size() - 2] as Vector3)).normalized()
		flanges.append([end - d * 3.5, d, 3.5, r + 5.0, tint * 0.72])
	if bool(o.get("wall0", false)):
		var d: Vector3 = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
		flanges.append([(pts[0] as Vector3) + d * 3.5, d, 3.5, r + 5.0, tint * 0.72])
	var fat: Array = tubes.filter(func(e: Array) -> bool: return r >= float(o.get("fat", 30.0)) and absf((e[0] as Vector3).y - (e[1] as Vector3).y) < 1.0 and absf((e[0] as Vector3).x - (e[1] as Vector3).x) >= 40.0)      # 통을 겹칠 토막
	for x in o.get("hang", []):      # 관을 한 바퀴 감아 천장에 매단 띠쇠
		for e in tubes:
			var a: Vector3 = e[0]
			if absf(a.y - (e[1] as Vector3).y) < 1.0 and minf(a.x, (e[1] as Vector3).x) < float(x) and maxf(a.x, (e[1] as Vector3).x) > float(x):
				rings.append([Vector3(float(x), a.y, a.z), Vector3.RIGHT, 3.2, r + 1.5, tint * 0.62])
				k.block(Vector3(float(x) - 4.6, a.y - 8.0, a.z + r - 1.0), Vector3(float(x) + 4.6, a.y + 5.0, a.z + r + 3.6), Kit.M.GALV, {"tint": tint * 0.62, "b": CLEAN, "r": 0.5})      # 띠쇠의 두 끝을 물리는 귀. 매단 쇠막대가 여기에 물린다
				for q in [-1.0, 1.0]:
					dull(Vector3(float(x), float(o.get("top", 0.0)), a.z + (r - 3.0) * float(q)), Vector3(float(x), a.y - 7.0, a.z + (r + 1.6) * float(q)), 1.1)
	k.card((pts[0] as Vector3).z - 1.0)
	var from: int = k._p.size()
	run(pts, r, {"bend": bend, "mat": Kit.M.GALV, "tint": tint, "b": CLEAN})
	for i in range(from, k._p.size()):      # 아연 철판은 저절로 얼룩을 받지 않는다. 덕트에는 글자를 칠하므로 받게 한다
		k._p[i]["takes"] = true
	for e in rings:
		if not fat.any(_on.bind(e)):      # 통이 겹치는 자리의 테는 통에만 담는다. 두 번 담으면 줄이 겹으로 보인다
			_ring(e)
	for e in flanges:
		if r < 30.0:
			_ring(e)
	k.uncard()
	for e in flanges:
		if r >= 30.0:
			var at: Vector3 = e[0]
			k.barrel(at.x - 3.5, at.x + 10.5, at.y, at.z, r + 5.0)
			_ring(e)
			k.unfold()
	for e in fat:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var x0: float = minf(a.x, b.x)
		var x1: float = maxf(a.x, b.x)
		k.barrel(x0 - 1.0, x1 + 1.0, a.y, a.z, r)
		rod(a, b, r, tint, Kit.M.GALV, {"b": CLEAN, "takes": true})
		for q in rings:
			if _on(e, q):
				_ring(q)
		k.unfold()
	settle(was)

# 테 q 가 곧은 토막 e 위에 있는가
func _on(e: Array, q: Array) -> bool:
	var c: Vector3 = q[0]
	var a: Vector3 = e[0]
	var b: Vector3 = e[1]
	return absf((q[1] as Vector3).x) > 0.99 and absf(c.y - a.y) < 1.0 and c.x > minf(a.x, b.x) and c.x < maxf(a.x, b.x)

func _ring(e: Array) -> void:
	var c: Vector3 = e[0]
	var d: Vector3 = (e[1] as Vector3) * float(e[2])
	rod(c - d, c + d, float(e[3]), e[4], Kit.M.GALV, {"b": CLEAN})

# 굵기가 바뀌는 둥근 토막. r0 은 왼쪽, r1 은 오른쪽 끝의 반지름이다. 덕트와 같은 그림에 담긴다.
func reducer(x0: float, x1: float, y: float, z: float, r0: float, r1: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", SHEET)
	var big: float = maxf(r0, r1)
	k.card(z - 1.0)
	k.put(Kit.S.CONE, Vector3((x0 + x1) * 0.5, y, z), Vector3(big, (x1 - x0) * 0.5, big), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, -90.0), "tint": tint, "a": Vector4(r0, r1, 0.0, 0.0), "b": CLEAN, "seed": 61})
	for e in [[x0, r0], [x1, r1]]:
		_ring([Vector3(float(e[0]), y, z), Vector3.RIGHT, 1.5, float(e[1]) + 1.7, tint * 0.80])
	k.uncard()

# 김을 모으는 후드. 넓은 철판 갓이 물건 위를 덮고, 갓의 안쪽을 따라 물받이 홈이 돈다. 밑면이 눈높이보다 위에 있으므로 아래에서 온 빛을 받은 속이 보인다.
# x0~x1 과 z0~z1 은 갓의 네모, y0 과 y1 은 위와 아래의 높이, seams 는 철판을 맞물려 접은 자리의 x 들, top 은 매단 쇠막대가 박힌 천장이다.
func hood(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, top: float, seams: Array = [], o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", SHEET * 0.34)
	var was: int = k._p.size()
	var skin_: Dictionary = {"tint": tint, "r": 0.8, "b": Vector4(0.25, 1.0, 0.0, 0.0), "takes": true, "seed": 67}
	_open(Vector3(x0, y0, z0), Vector3(x1, y1, z1), {"sides": "lrb", "tol": 9.0})
	for e in [[Vector3(x0, y0, z1 - 2.0), Vector3(x1, y1, z1)], [Vector3(x0, y0, z0), Vector3(x1, y1, z0 + 2.0)], [Vector3(x0, y0, z0), Vector3(x0 + 2.0, y1, z1)], [Vector3(x1 - 2.0, y0, z0), Vector3(x1, y1, z1)]]:
		k.block(e[0], e[1], Kit.M.GALV, skin_)
	k.block(Vector3(x0 + 2.0, y1 - 9.0, z0 + 2.0), Vector3(x1 - 2.0, y1 - 7.0, z1 - 2.0), Kit.M.GALV, {"tint": tint * 1.5, "b": Vector4(0.25, 1.0, 0.0, 0.0)})
	k.block(Vector3(x0 - 1.4, y1 - 5.0, z1 - 0.5), Vector3(x1 + 1.4, y1 + 0.6, z1 + 2.2), Kit.M.GALV, skin_.merged({"tint": tint * 1.25, "r": 1.4}, true))      # 접어 말은 아래 테
	k.block(Vector3(x0 - 1.0, y0, z1 - 0.5), Vector3(x1 + 1.0, y0 + 4.0, z1 + 1.6), Kit.M.GALV, skin_.merged({"tint": tint * 0.9}, true))
	for e in seams:
		k.block(Vector3(float(e) - 1.0, y0 + 3.0, z1 - 0.5), Vector3(float(e) + 1.0, y1 - 4.0, z1 + 1.8), Kit.M.GALV, skin_)
	_shut()
	for x in [x0 + 12.0, x1 - 12.0]:
		for z in [z0 + 8.0, z1 - 6.0]:
			dull(Vector3(float(x), top, float(z)), Vector3(float(x), y0 + 1.0, float(z)), 1.3)
	settle(was)

# 벽 속의 공기를 모아 위로 올려 보내는 네모난 함. 앞으로 나온 만큼 옆면과 윗면이 보인다. x 는 가운데, half 는 반 너비, y0~y1 은 위아래, z0 은 벽면이다.
func intake_box(x: float, half: float, y0: float, y1: float, z0: float, z1: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", SHEET * 0.9)
	k.block(Vector3(x - half, y0, z0), Vector3(x + half, y1, z1), Kit.M.GALV, {"tint": tint, "r": 0.8, "b": CLEAN, "takes": true, "seed": 63})
	for y in [y0, y1 - 3.0]:
		k.block(Vector3(x - half - 1.8, float(y), z0), Vector3(x + half + 1.8, float(y) + 3.0, z1 + 1.8), Kit.M.GALV, {"tint": tint * 0.75, "r": 0.4, "b": CLEAN})
	for dx in [-half + 3.0, half - 6.0]:      # 안을 여는 뚜껑의 죔쇠
		p.plate(Vector3(x + float(dx), lerpf(y0, y1, 0.42), z1), Vector3(x + float(dx) + 3.0, lerpf(y0, y1, 0.58), z1 + 1.8), DEEP * 1.8, 0.5)
	settle(was)

# 둥근 덕트가 들어와 벽 속으로 넘어가는 큰 철판 함. 벽(z0)에 붙어 천장까지 닿고, 판의 이음매를 따라 볼트가 줄지어 있다. seams 는 앞면을 가르는 이음매의 x 들이다.
func plenum(lo: Vector3, hi: Vector3, seams: Array = [], o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", PANEL * 1.15)
	k.block(lo, hi, Kit.M.PAINT, {"tint": tint, "wear": 0.3, "r": 1.0, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "seed": 65})
	var xs: Array = [lo.x + 3.0] + seams + [hi.x - 3.0]
	for e in xs:
		p.plate(Vector3(float(e) - 3.0, lo.y, hi.z), Vector3(float(e) + 3.0, hi.y, hi.z + 1.6), tint * 0.82, 0.4)
	for y in [lo.y + 3.0, hi.y - 3.0]:
		p.plate(Vector3(lo.x, float(y) - 3.0, hi.z), Vector3(hi.x, float(y) + 3.0, hi.z + 1.6), tint * 0.82, 0.4)
	for e in xs:
		k.put(Kit.S.BOLTS, Vector3(float(e), (lo.y + hi.y) * 0.5, hi.z + 2.0), Vector3(1.4, (hi.y - lo.y) * 0.5 - 7.0, 0.9), Kit.M.PAINT, {"tint": tint * 0.9, "wear": 0.5, "a": Vector4(6.0, 15.0, 1.1, 0.0)})
	settle(was)

# ── 돌리는 자리 ───────────────────────────────────────────

# 송풍기 한 칸의 붙박이 부분. 둥근 구멍이 난 강판, 바람을 모으는 테, 앞을 막은 둥근 망이다. cx, cy 는 축, half 는 강판의 반 크기, z 는 강판의 앞면이다.
# 도는 날개는 wheel 로 움직이는 그림에 따로 짓는다. 날개의 깊이는 z - 8 이 알맞다.
func fan_cell(cx: float, cy: float, r: float, half: Vector2, z: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", MACHINE)
	k.card(z)
	k.put(Kit.S.HOLED, Vector3(cx, cy, z - 4.0), Vector3(half.x - 0.8, half.y - 0.8, 4.0), Kit.M.PAINT, {"tint": tint, "wear": 0.3, "r": 0.5, "a": Vector4(0.0, 0.0, r + 1.0, 0.0), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.put(Kit.S.TUBE, Vector3(cx, cy, z - 1.0), Vector3(r + 5.0, 6.0, r + 5.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint * 1.5, "wear": 0.4, "a": Vector4(4.0, 0.0, 0.0, 0.0), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.uncard()
	k.card(z + 7.0)
	k.put(Kit.S.RINGS, Vector3(cx, cy, z + 7.0), Vector3(r + 3.0, r + 3.0, 1.4), Kit.M.PAINT, {"tint": tint * 0.6, "a": Vector4(r * 0.34, 0.8, 6.0, r * 0.20)})
	k.uncard()

# 송풍기의 날개. 움직이는 그림(Kit.MOVER)으로 짓고, 방 파일의 rig() 에 {"sprite", "at", "spin": 초당 라디안} 을 적는다.
func wheel(cx: float, cy: float, r: float, z: float, blades: int = 5, tint: Color = MACHINE) -> void:
	k.put(Kit.S.FAN, Vector3(cx, cy, z), Vector3(r * 0.95, r * 0.95, 4.0), Kit.M.PAINT, {"tint": tint, "wear": 0.3, "a": Vector4(float(blades), r * 0.40, r * 0.24, 0.55), "b": Vector4(0.5, 0.0, 0.0, 0.0)})

# 벽이나 제어반에 단 둥근 계기. 흰 판에 눈금 띠와 바늘이 있다. at 은 판의 가운데, turn 은 바늘의 각도(도. 0 이면 위)다.
func gauge(at: Vector3, r: float, turn: float) -> void:
	disc(at, r, 1.6, Kit.M.PAINT, {"tint": MACHINE * 1.2, "wear": 0.3})
	disc(at + Vector3(0.0, 0.0, 1.7), r * 0.84, 0.3, Kit.M.PLAIN, {"tint": Color(0.52, 0.55, 0.51), "takes": false})
	k.put(Kit.S.BOX, at + Vector3(sin(deg_to_rad(turn)), -cos(deg_to_rad(turn)), 0.0) * r * 0.30 + Vector3(0.0, 0.0, 2.2), Vector3(0.45, r * 0.42, 0.3), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, turn), "tint": Parts.BLACK, "takes": false})

# 켜져 있는 작은 표시등. 색은 상태를 알리는 옅은 녹색이고, 켜지지 않은 것은 on 을 false 로 적는다.
func pilot(at: Vector3, on: bool = true) -> void:
	disc(at, 1.9, 0.8, Kit.M.PAINT, {"tint": DEEP, "wear": 0.2})
	disc(at + Vector3(0.0, 0.0, 0.9), 1.2, 0.4, Kit.M.GLOW if on else Kit.M.PLAIN, {"tint": Color(0.42, 1.0, 0.62) if on else Color(0.05, 0.06, 0.055), "b": Vector4(1.6 if on else 0.0, 0.0, 0.0, 0.0), "takes": false})

# ── 열을 주고받는 자리 ─────────────────────────────────────

const COLD_TINT: Color = Color(0.110, 0.142, 0.156)      # 찬 쪽의 설비. 청회색이다
const MILD_TINT: Color = Color(0.150, 0.146, 0.128)      # 찬물과 더운물이 만나는 가운데
const HOT_TINT: Color = Color(0.158, 0.128, 0.082)       # 뜨거운 쪽. 녹갈색이다

# 가로로 누운 원통 열교환기. 통 속에 가는 관이 다발로 들어 있어 관 속의 물과 관 밖의 물이 섞이지 않고 열만 주고받는다. 한쪽 끝의 수실은 볼트로 문 플랜지에서
# 떼어 내고 관 다발을 뽑는다. 그래서 끝의 덮개는 크고 둘레에 볼트가 많다.
# x0~x1 은 두 끝, y 와 z 는 가운데 줄의 높이와 깊이, r 은 통의 반지름이다. 배와 끝의 깊이가 달라서 k.barrel 로 나누어 굽고, 끝의 덮개는 옆에서 본 그림을 따로 굽는다.
# 안장이 감싼 띠(beds)는 통보다 3px 도 두껍지 않아 통의 면에 함께 담는다. 통마다 굽는 장수가 줄어든다.
# o: tint, ends(왼쪽과 오른쪽 끝의 모양 ["flat", "dome"]. "flat" 볼트로 문 평평한 덮개, "dome" 둥근 경판, "none" 짓지 않음), head(플랜지까지의 길이 r * 0.8. 끝마다 따로 적으려면 배열.
#    0 이면 플랜지가 없다), seams(강판을 말아 이은 자리의 x 들), straps(단열재를 묶은 띠의 x 들), beds([안장의 x, 반 폭, 색]들), skin(재질값)
func exchanger(x0: float, x1: float, y: float, z: float, r: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", COLD_TINT)
	var ends: Array = o.get("ends", ["flat", "dome"])
	var heads: Array = o["head"] if o.get("head") is Array else [float(o.get("head", r * 0.8)), float(o.get("head", r * 0.8))]
	var skin_: Dictionary = {"b": CLEAN, "takes": true}
	skin_.merge(o.get("skin", {}) as Dictionary, true)
	var tip: float = r * 0.9      # 둥근 경판이 불룩 나온 길이. 반구에 가까워야 옆에서 보아도 둘레가 그대로라서, 가운데 깊이의 그림 한 장으로 어느 자리에서나 맞는다
	var a: float = x0 + (tip if str(ends[0]) == "dome" else 0.0)
	var b: float = x1 - (tip if str(ends[1]) == "dome" else 0.0)
	# 가운데 깊이의 그림 한 장. 둥근 경판은 여기에만 있다. 통도 한 겹 더 두어 면과 면이 만나는 줄로 뒤가 비치지 않게 한다. 밝은 창을 등진 통에서는 이것이 없으면 배에 흰 실이 가로로 그어진다
	k.card(z)
	var plain: Dictionary = skin_.merged({"wear": 0.0, "r": 0.0}, true)
	rod(Vector3(a, y, z), Vector3(b, y, z), r - 1.2, tint, Kit.M.GALV, plain)
	for i in 2:
		var s: float = -1.0 if i == 0 else 1.0
		var end: float = a if i == 0 else b
		if str(ends[i]) == "dome":
			k.put(Kit.S.BALL, Vector3(end, y, z), Vector3(tip - 1.2, r - 1.2, r - 1.2), Kit.M.GALV, {"tint": tint}.merged(plain))
		# 플랜지와 덮개의 꼭대기와 바닥. 앞쪽 반 바퀴만 있으면 통보다 큰 데가 뿔처럼 끊긴다
		if float(heads[i]) > 0.0:
			_ring([Vector3(end - float(heads[i]) * s, y, z), Vector3.RIGHT, 9.6, r + 10.4, tint * 0.80])
		if str(ends[i]) == "flat":
			_ring([Vector3(end - 12.0 * s, y, z), Vector3.RIGHT, 12.0, r + 10.4, tint * 0.90])
	k.uncard()
	# 통은 덮개의 테 속으로 끝까지 넣는다. 테의 안쪽에서 끝내면 비스듬히 볼 때 테와 통 사이의 틈으로 뒤의 밝은 데가 비친다
	var in0: float = 4.0 if str(ends[0]) == "flat" else 0.0
	var in1: float = 4.0 if str(ends[1]) == "flat" else 0.0
	k.barrel(a + in0, b - in1, y, z, r)
	rod(Vector3(a + in0, y, z), Vector3(b - in1, y, z), r, tint, Kit.M.GALV, skin_)
	for e in o.get("seams", []):
		_ring([Vector3(float(e), y, z), Vector3.RIGHT, 0.8, r + 0.5, tint * 0.72])
	for e in o.get("straps", []):
		_ring([Vector3(float(e), y, z), Vector3.RIGHT, 3.4, r + 1.2, tint * 0.62])
	for e in o.get("beds", []):
		_ring([Vector3(float(e[0]), y, z), Vector3.RIGHT, float(e[1]) + 2.0, r + 2.2, e[2]])
	for i in 2:
		if str(ends[i]) == "dome":      # 경판을 용접한 자리
			_ring([Vector3((a + 1.4) if i == 0 else (b - 1.4), y, z), Vector3.RIGHT, 1.1, r + 0.6, tint * 0.72])
	k.unfold()
	for i in 2:
		var s: float = -1.0 if i == 0 else 1.0
		var end: float = a if i == 0 else b
		if float(heads[i]) > 0.0:
			flanged(end - float(heads[i]) * s, y, z, r, tint)
		if str(ends[i]) == "flat":
			_lid(end, s, y, z, r + 11.0, tint)

# 안개 속에 멀리 누운 통. 한 빛깔로만 지으므로 테와 덮개와 콘크리트 받침만 있다. 배와 둘레의 깊이가 달라서 그림 한 장으로 두면 화면 끝에서 10px 넘게 어긋나고,
# 오른쪽에서 볼 때 덮개의 둥근 면과 받침의 옆면이 사라진다. x1 이 덮개가 있는 끝, feet 는 받침들의 x 이다.
func far_shell(x0: float, x1: float, y: float, z: float, r: float, ground: float, feet: Array, skin_: Dictionary) -> void:
	var big: float = r + 11.0
	k.card(z)
	k.bar(Kit.S.CYL, Vector3(x0, y, z), Vector3(x1, y, z), r - 1.0, r - 1.0, Kit.M.PLAIN, skin_)
	for e in [[x1 - 74.0, x1 - 52.0], [x1 - 5.0, x1 + 5.0]]:
		k.bar(Kit.S.CYL, Vector3(float(e[0]), y, z), Vector3(float(e[1]), y, z), big - 1.0, big - 1.0, Kit.M.PLAIN, skin_)
	k.uncard()
	k.barrel(x0, x1, y, z, r)
	k.bar(Kit.S.CYL, Vector3(x0, y, z), Vector3(x1, y, z), r, r, Kit.M.PLAIN, skin_)
	k.unfold()
	for e in [[x1 - 74.0, x1 - 52.0], [x1 - 5.0, x1 + 6.0]]:
		k.barrel(float(e[0]) - 2.0, float(e[1]) + (2.0 if float(e[1]) < x1 else 0.0), y, z, big)
		k.bar(Kit.S.CYL, Vector3(float(e[0]), y, z), Vector3(float(e[1]), y, z), big, big, Kit.M.PLAIN, skin_)
		k.unfold()
	k.fold(Vector2(x1 + 6.0, z + big), Vector2(x1 + 6.0, z - big), y - big, y + big, NAN, 1.0)
	k.bar(Kit.S.CYL, Vector3(x1 + 2.0, y, z), Vector3(x1 + 6.0, y, z), big, big, Kit.M.PLAIN, skin_)
	k.unfold()
	for x in feet:
		k.solid(Vector3(float(x) - 30.0, y + r * 0.76, z - 60.0), Vector3(float(x) + 30.0, ground - SOLE, z + 60.0), Kit.M.PLAIN, skin_, {"sides": "r"})

# 통과 통을 맞물린 플랜지 한 짝. 둘레를 따라 볼트가 가로로 꿰여 있다.
func flanged(x: float, y: float, z: float, r: float, tint: Color) -> void:
	var big: float = r + 11.0
	k.barrel(x - 13.5, x + 13.5, y, z, big)
	for s in [-1.0, 1.0]:
		_ring([Vector3(x + 5.2 * float(s), y, z), Vector3.RIGHT, 4.4, big, tint * 0.86])
	var n: int = maxi(9, int(PI * big / 24.0))
	for i in n:
		var g: float = PI * (float(i) + 0.5) / float(n)
		var at := Vector3(0.0, -cos(g), sin(g)) * (big - 4.8)
		rod(Vector3(x - 13.2, y, z) + at, Vector3(x + 13.2, y, z) + at, 2.3, tint * 0.46)
	k.unfold()

# 볼트로 문 평평한 덮개. x 는 바깥 면, s 는 바깥이 어느 쪽인가(-1 왼쪽, 1 오른쪽)이다. 앞에서 보이는 테는 통으로, 옆에서 보이는 둥근 면은 앞뒤로 선 접힌 면 한 장으로 굽는다.
# 덩어리의 옆면으로 구우면 앞면 밑으로 접혀 들어가는 몫이 덮개에서 떨어진 검은 줄로 보인다.
func _lid(x: float, s: float, y: float, z: float, big: float, tint: Color) -> void:
	var n: int = maxi(9, int(PI * big / 24.0))
	# 테는 덮개와 통의 플랜지가 맞물린 두 겹이다. 둥근 면이 테보다 앞으로 나와 보이는 만큼은 테의 그림에 담지 않는다
	k.barrel(minf(x - 2.4 * s, x - 28.0 * s), maxf(x - 2.4 * s, x - 28.0 * s), y, z, big)
	_ring([Vector3(x - 6.2 * s, y, z), Vector3.RIGHT, 3.8, big, tint * 0.94])
	_ring([Vector3(x - 17.6 * s, y, z), Vector3.RIGHT, 6.4, big, tint * 0.86])
	_ring([Vector3(x - 14.0 * s, y, z), Vector3.RIGHT, 11.0, big - 2.4, tint * 0.42])      # 두 겹 사이의 틈으로 뒤가 비치지 않게 막는다
	for i in n:
		var g: float = PI * (float(i) + 0.5) / float(n)
		var at := Vector3(0.0, -cos(g), sin(g)) * (big - 4.8)
		rod(Vector3(x - 8.0 * s, y, z) + at, Vector3(x - 27.6 * s, y, z) + at, 2.3, tint * 0.46)
	k.unfold()
	var eye: float = clampf(x + 560.0 * s, float(k.view[0]), float(k.view[1]))
	if absf(eye - x) < 200.0:      # 방의 끝에 놓여 바깥쪽에서 볼 일이 거의 없는 덮개. 그쪽에서 구우면 몇 px 너비로 눌린 그림이 늘어나 줄무늬가 된다
		eye = x - 560.0 * s
	k.fold(Vector2(x, z + big), Vector2(x, z - big), y - big, y + big, eye, s)      # 바깥쪽에서 볼 때만 그린다. 안쪽에서는 통이 가린다
	_ring([Vector3(x - 5.0 * s, y, z), Vector3.RIGHT, 5.0, big, tint * 0.94])
	for i in n * 2:
		var g: float = PI * (float(i) + 0.5) / float(n)
		var at := Vector3(x, y - cos(g) * (big - 4.8), z + sin(g) * (big - 4.8))
		rod(at, at + Vector3(4.6 * s, 0.0, 0.0), 2.7, tint * 0.50)
	for e in [[0.62, 1.4, 1.02], [0.30, 2.6, 0.84]]:      # 덮개를 두껍게 한 자리와 가운데의 손잡이 판
		rod(Vector3(x, y, z), Vector3(x + float(e[1]) * s, y, z), big * float(e[0]), tint * float(e[2]), Kit.M.GALV, {"b": CLEAN})
	k.unfold()

# 관에 끼운 밸브. 앞을 보는 손잡이 바퀴가 달려 있어 멀리서도 밸브로 읽힌다. at 은 관의 가운데, r 은 관의 반지름, dir 은 관이 가는 쪽이다. o: tint, wheel(손잡이의 색), turn(바퀴살의 각도)
func hand_valve(at: Vector3, r: float, dir: Vector3 = Vector3.UP, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", MACHINE * 1.3)
	var red: Color = o.get("wheel", Color(0.13, 0.052, 0.038))
	k.card(at.z + r * 0.6)
	k.put(Kit.S.BALL, at, Vector3(r * 1.42, r * 1.42, r * 1.42), Kit.M.PAINT, {"tint": tint, "wear": 0.5, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	for s in [-1.0, 1.0]:
		for e in [[r * 1.62, 1.9, r + 6.0], [r * 1.62 + 3.7, 1.9, r + 6.0], [r * 1.2, r * 0.34, r * 1.16]]:
			rod(at + dir * float(s) * (float(e[0]) - float(e[1])), at + dir * float(s) * (float(e[0]) + float(e[1])), float(e[2]), tint * 0.86)
	k.uncard()
	k.card(at.z + r * 1.4 + 20.0)
	rod(at + Vector3(0.0, 0.0, r), at + Vector3(0.0, 0.0, r * 1.4 + 22.0), 2.2, Parts.BARE * 0.5, Kit.M.STEEL, {"b": Vector4(0.3, 0.0, 0.0, 0.0)})
	rod(at + Vector3(0.0, 0.0, r * 1.2), at + Vector3(0.0, 0.0, r * 1.4 + 6.0), r * 0.52, tint)
	var hub: Vector3 = at + Vector3(0.0, 0.0, r * 1.4 + 20.0)
	var big: float = r * 0.75 + 7.0
	k.put(Kit.S.TUBE, hub, Vector3(big, 1.6, big), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": red, "wear": 0.55, "a": Vector4(2.8, 0.0, 0.0, 0.0)})
	for t in [0.0, 60.0, 120.0]:
		k.put(Kit.S.BOX, hub, Vector3(big - 1.0, 1.1, 0.9), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, float(t) + float(o.get("turn", 17.0))), "tint": red, "wear": 0.55})
	disc(hub, 3.4, 2.2, Kit.M.PAINT, {"tint": red * 0.8, "wear": 0.5})
	k.uncard()

# 누운 통을 받치는 안장. 통의 아래쪽 반을 감싼 강판이 콘크리트 받침 위에 선다. x 와 y 와 z 와 r 은 통의 것이고, bed 는 콘크리트의 윗면, foot 은 콘크리트가 선 땅이다.
# 한쪽 안장은 볼트 구멍이 길어서 통이 더워져 늘어나면 미끄러진다. foot 이 bed 보다 위면 콘크리트를 짓지 않는다(보 위에 얹을 때). 통을 감싼 띠는 exchanger 의 beds 에 적는다.
func cradle(x: float, y: float, z: float, r: float, bed: float, foot: float, half: float = 17.0, tint: Color = MACHINE, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var deep: float = r * 0.74
	_web(x, half, y, r, y + r * 0.672, bed - 5.0, z, deep, tint * 0.9)
	for s in [-1.0, 1.0]:      # 앞으로 나온 보강판
		p.plate(Vector3(x + (half - 2.0) * float(s) - 1.8, y + r * 0.70, z + deep - 1.0), Vector3(x + (half - 2.0) * float(s) + 1.8, bed - 5.0, z + deep + 7.0), tint * 1.15, 0.4, 1.0)
	p.plate(Vector3(x - half - 9.0, bed - 5.0, z - deep - 6.0), Vector3(x + half + 9.0, bed, z + deep + 10.0), tint, 0.5, 1.0)
	for s in [-1.0, 1.0]:
		post(x + (half + 4.0) * float(s), bed - 11.0, bed - 5.0, z + deep + 4.0, 1.7, tint * 0.6)
	if foot > bed + 1.0:
		k.block(Vector3(x - half - 15.0, bed, z - deep - 12.0), Vector3(x + half + 15.0, foot, z + deep + 16.0), Kit.M.CONCRETE, {"tint": Parts.CONC * float(o.get("conc", 0.62)), "r": 2.0, "wear": 0.7, "b": Vector4(1000.0, 400.0, 0.7, 0.8), "seed": 81})
	settle(was)

# 통의 곡면에 맞추어 둥글게 파낸 받침판. y 와 r 은 통의 가운데와 반지름이고 y0~y1 은 판의 위아래다. 네모난 판을 통 속으로 밀어 넣으면 옆면의 그림과 통의 그림이 서로 꿰뚫어 둘 다 잘게 나뉜다.
func _web(x: float, half: float, y: float, r: float, y0: float, y1: float, z: float, deep: float, tint: Color) -> void:
	_open(Vector3(x - half, y0, z - deep), Vector3(x + half, y1, z + deep), {"sides": "lr"})
	k.put(Kit.S.HOLED, Vector3(x, (y0 + y1) * 0.5, z), Vector3(deep, (y1 - y0) * 0.5, half), Kit.M.PAINT, {"rot": Vector3(0.0, 90.0, 0.0), "tint": tint, "wear": 0.4, "r": 0.4, "a": Vector4(0.0, y - (y0 + y1) * 0.5, r + 1.8, 0.0), "b": Vector4(0.8, 0.5, 0.0, 1.0)})      # 통에 감은 받침띠의 겉에 얹힌다
	_shut()

# 포개 놓은 두 통 사이의 받침. 위 통에서 내려온 다리와 아래 통에서 올라온 다리가 가운데의 판에서 볼트로 만난다. y0 과 y1 은 위아래 통의 가운데다.
func stack(x: float, y0: float, y1: float, z: float, r: float, half: float = 13.0, tint: Color = MACHINE) -> void:
	var was: int = k._p.size()
	var deep: float = r * 0.5
	var mid: float = (y0 + y1) * 0.5
	_web(x, half, y0, r, y0 + r * 0.866, mid - 4.0, z, deep, tint * 0.9)
	_web(x, half, y1, r, mid + 4.0, y1 - r * 0.866, z, deep, tint * 0.9)
	p.plate(Vector3(x - half - 7.0, mid - 4.2, z - deep - 5.0), Vector3(x + half + 7.0, mid + 4.2, z + deep + 6.0), tint, 0.5, 0.8)
	k.block(Vector3(x - half - 7.4, mid - 0.5, z + deep), Vector3(x + half + 7.4, mid + 0.5, z + deep + 6.3), Kit.M.PLAIN, DULL)
	for s in [-1.0, 1.0]:
		post(x + (half + 3.0) * float(s), mid - 7.0, mid + 7.0, z + deep + 2.0, 1.6, tint * 0.6)
	settle(was)

# 통의 배에 낸 둥근 점검창. 짧은 목 끝에 볼트로 문 테가 두꺼운 유리를 누르고 있고, 속을 비추는 등이 켜져 있어 물이 보인다. z 는 통의 앞면, r 은 유리의 반지름이다.
# 물이 도는지는 유리 뒤의 바람개비로 안다. 바람개비는 vanes 로 움직이는 그림에 따로 짓는다. 그 깊이는 z + 15 다.
# o: tint, water(물의 빛깔), power(속의 등 90), spill(유리로 새어 나와 앞을 비추는 빛 0.5), group
func sight(x: float, y: float, z: float, r: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", MACHINE * 1.5)
	var water: Color = o.get("water", Color(0.120, 0.250, 0.215))
	k.card(z + 12.0)
	k.put(Kit.S.TUBE, Vector3(x, y, z + 10.0), Vector3(r + 7.0, 16.0, r + 7.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint * 0.7, "wear": 0.4, "a": Vector4(7.0, 0.0, 0.0, 0.0), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	disc(Vector3(x, y, z - 2.0), r + 2.0, 3.0, Kit.M.PLAIN, {"tint": water, "takes": false, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	k.put(Kit.S.TUBE, Vector3(x, y, z + 26.0), Vector3(r + 16.0, 3.4, r + 16.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint, "wear": 0.45, "a": Vector4(17.0, 0.0, 0.0, 0.0), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	var n: int = maxi(8, int(TAU * r / 24.0))
	for i in n:
		var g: float = TAU * (float(i) + 0.5) / float(n)
		disc(Vector3(x + cos(g) * (r + 8.5), y + sin(g) * (r + 8.5), z + 31.0), 2.7, 2.0, Kit.M.PAINT, {"tint": tint * 0.5, "wear": 0.4})
	k.uncard()
	var group: int = int(o.get("group", 1))
	k.ball_light(Vector3(x - r * 0.52, y - r * 0.70, z + 9.0), 3.2, WHITE, float(o.get("power", 90.0)), group)
	if float(o.get("spill", 0.5)) > 0.0:
		k.rect_light(Vector3(x, y, z + 32.0), Vector3(r * 0.7, 0.0, 0.0), Vector3(0.0, r * 0.7, 0.0), Vector3(0.0, 0.16, 0.99), Color(0.66, 1.0, 0.86), float(o.get("spill", 0.5)), 60.0, 86.0, group)

# 점검창 속에서 물살에 도는 바람개비. 움직이는 그림(Kit.MOVER)으로 짓고, 방 파일의 rig() 에 {"sprite", "at", "spin"} 을 적는다.
func vanes(x: float, y: float, z: float, r: float, blades: int = 3) -> void:
	for i in blades:
		k.put(Kit.S.BOX, Vector3(x, y, z), Vector3(r * 0.80, 1.5, 4.0), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 180.0 * float(i) / float(blades)), "tint": Color(0.030, 0.040, 0.037), "takes": false})
	disc(Vector3(x, y, z + 2.0), r * 0.17, 4.0, Kit.M.PLAIN, {"tint": Color(0.040, 0.052, 0.048), "takes": false})

# 높은 천장에 매단 등. 넓은 갓 하나가 아래를 비춘다. at 은 갓의 아래 테 가운데, top 은 대가 박힌 천장의 높이다. 멀리 줄지어 서면 깊이가 읽힌다.
# o: group, shine(유리가 화면에 보이는 밝기 6), col, tint, inner(56), outer(80)
func highbay(at: Vector3, r: float, power: float, top: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", MACHINE * 0.8)
	k.card(at.z)
	k.put(Kit.S.CONE, at - Vector3(0.0, r * 0.42, 0.0), Vector3(r, r * 0.42, r), Kit.M.PLAIN, {"tint": tint, "takes": false, "a": Vector4(r * 0.34, r, 1.2, 0.0)})
	post(at.x, at.y - r * 1.5, at.y - r * 0.80, at.z, r * 0.30, tint * 0.8, Kit.M.PLAIN, {"takes": false})
	post(at.x, top, at.y - r * 1.4, at.z, 1.6, tint * 0.8, Kit.M.PLAIN, {"takes": false})
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BALL, at - Vector3(0.0, r * 0.05, 0.0), Vector3(r * 0.52, r * 0.30, r * 0.52), Kit.M.LAMP, {"tint": TUBE, "b": Vector4(float(o.get("shine", 6.0)), 0.0, 0.0, 0.0)})
	k.kind = keep
	k.uncard()
	k.rect_light(at + Vector3(0.0, r * 0.30, 0.0), Vector3(r * 0.66, 0.0, 0.0), Vector3(0.0, 0.0, r * 0.66), Vector3(0.0, 1.0, 0.0), o.get("col", WHITE), power, float(o.get("inner", 56.0)), float(o.get("outer", 80.0)), int(o.get("group", 1)))

# ── 벽 ────────────────────────────────────────────────────

# 칠한 강판을 이어 붙인 벽. 세로로 때가 흐르는 M.PAINT 로 넓은 벽을 덮으면 널빤지처럼 보이므로 무늬 없는 재질을 쓴다. xs 는 이음매의 x 들이고 양 끝도 넣는다. 판마다 빛깔이 조금씩 다르고, 이음매는 얕은 골이다. gaps 는 벽에 뚫은 네모들이다.
# o: tint, foot(바닥에 닿는 짙은 띠의 높이 26), thick(40)
func panels(xs: Array, y0: float, y1: float, z: float, gaps: Array = [], o: Dictionary = {}) -> int:
	var tint: Color = o.get("tint", PANEL)
	var foot: float = float(o.get("foot", 26.0))
	var base_: Dictionary = {"tint": tint * 0.34, "r": 0.0, "takes": true}
	var of: int = wall_with(float(xs[0]), float(xs[-1]), y0, y1, z - 1.6, Kit.M.PLAIN, base_, gaps, float(o.get("thick", 40.0)))
	var was: int = k._p.size()
	for i in xs.size() - 1:
		var a: float = float(xs[i]) + 0.8
		var b: float = float(xs[i + 1]) - 0.8
		var d: RandomNumberGenerator = dice(Vector3(a, y0, z))
		var skin_: Dictionary = {"tint": tint * d.randf_range(0.90, 1.08), "r": 0.8, "seed": int(d.randi() & 511), "b": o.get("b", Vector4(0.25, 0.0, 0.0, 0.0)), "takes": true}
		var cuts: Array = []      # 이 판에 걸친 구멍들을 위에서부터
		for e in gaps:
			var g: Rect2 = e
			if g.position.x < b - 1.0 and g.end.x > a + 1.0:
				cuts.append(g)
		cuts.sort_custom(func(m: Rect2, n: Rect2) -> bool: return m.position.y < n.position.y)
		var y: float = y0
		for e in cuts + [Rect2(a, y1 - foot, b - a, foot)]:
			var g: Rect2 = e
			if g.position.y > y + 1.0:
				k.block(Vector3(a, y, z - 1.6), Vector3(b, g.position.y, z), Kit.M.PLAIN, skin_)
			for s in [[a, minf(b, g.position.x)], [maxf(a, g.end.x), b]]:      # 구멍의 양옆에 남은 판
				if float(s[1]) - float(s[0]) > 1.0:
					k.block(Vector3(float(s[0]), maxf(y, g.position.y), z - 1.6), Vector3(float(s[1]), minf(g.end.y, y1 - foot), z), Kit.M.PLAIN, skin_)
			y = maxf(y, g.end.y)
		k.block(Vector3(a - 0.8, y1 - foot, z - 1.6), Vector3(b + 0.8, y1, z + 1.6), Kit.M.PAINT, {"tint": tint * 0.40, "wear": 0.5, "r": 0.6, "b": Vector4(0.8, 0.0, 0.0, 0.6), "takes": true})
	settle(was)
	return of

# 유리를 끼운 강철 창틀. x0~x1, y0~y1 은 벽에 뚫은 네모이고 z 는 벽의 앞면이다. posts 는 세로 살의 x, bars 는 [왼쪽 x, 오른쪽 x, 높이] 로 적는 가로 살이다.
# o: tint, wide(테의 너비 7), deep(테의 앞뒤 두께 10)
func sash(x0: float, x1: float, y0: float, y1: float, z: float, posts: Array = [], bars: Array = [], o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", MACHINE * 1.1)
	var w: float = float(o.get("wide", 7.0))
	var deep: float = float(o.get("deep", 10.0))
	k.card(z + 3.0)
	for e in [[x0 - 3.0, x0 + w - 3.0], [x1 - w + 3.0, x1 + 3.0]]:
		p.plate(Vector3(float(e[0]), y0 - 3.0, z + 3.0 - deep), Vector3(float(e[1]), y1 + 3.0, z + 3.0), tint, 0.3)
	for e in [[y0 - 3.0, y0 + w - 3.0], [y1 - w + 3.0, y1 + 3.0]]:
		p.plate(Vector3(x0, float(e[0]), z + 3.0 - deep), Vector3(x1, float(e[1]), z + 3.0), tint, 0.3)
	k.block(Vector3(x0, y1 - w + 2.2, z + 2.0 - deep), Vector3(x1, y1 - w + 3.4, z + 3.6), Kit.M.PLAIN, DULL)
	for x in posts:
		p.plate(Vector3(float(x) - w * 0.42, y0, z + 2.0 - deep), Vector3(float(x) + w * 0.42, y1, z + 2.0), tint, 0.3)
	for e in bars:
		p.plate(Vector3(float(e[0]), float(e[2]) - w * 0.42, z + 2.0 - deep), Vector3(float(e[1]), float(e[2]) + w * 0.42, z + 2.0), tint, 0.3)
		k.block(Vector3(float(e[0]), float(e[2]) - w * 0.42 - 0.8, z + 1.0 - deep), Vector3(float(e[1]), float(e[2]) - w * 0.42 + 0.4, z + 2.6), Kit.M.PLAIN, DULL)      # 가로 살과 아래 테의 윗면이 위의 등을 받아 흰 줄로 보이지 않게 덮는다
	k.uncard()

# 굵은 H 형강. 기둥은 넓은 면이 앞을 보고, 보는 위아래로 넓은 면이 놓인다. 속의 판이 두 넓은 면 사이로 깊이 들어가 있어서, 그냥 놓으면 옆이나 앞에서 그 자리로 뒤가 비친다.
# 그래서 들어간 데까지 한 덩어리로 본다. a 와 b 는 가운데 줄의 두 끝이고 세로나 가로로 곧아야 한다. w 는 넓은 면의 반 너비(보에서는 반 높이), d 는 앞뒤의 반 두께다.
func steel(a: Vector3, b: Vector3, w: float, d: float, tint: Color = MACHINE, wear: float = 0.24) -> void:
	var up: bool = absf(b.y - a.y) > absf(b.x - a.x)
	var h: Vector3 = Vector3(w, 0.0, d) if up else Vector3(0.0, w, d)
	_open(Vector3(minf(a.x, b.x), minf(a.y, b.y), a.z) - h, Vector3(maxf(a.x, b.x), maxf(a.y, b.y), a.z) + h, {"sides": "lr" if up else "tb", "tol": maxf(w, d * 2.0) + 1.0})
	p.beam(a, b, w, d, tint, wear, 0.0 if up else 90.0, 2.4, 2.8)
	_shut()

# 나가는 문이 달린 끝 벽과, 그 방에 놓인 장치를 짓는다. 끝 벽은 천장 밑에서 끝낸다. 벽이 조금만 천장 속으로 올라가도 벽과 천장의 그림이 서로 꿰뚫어 둘 다 잘게 나뉜다.
# base_ 는 바닥의 덩어리 번호, group 은 문에서 새는 빛의 묶음, back 은 뒷벽의 z, top 은 천장의 높이, skin_ 은 끝 벽의 재질값이다. 지은 장치의 이름들을 돌려준다(rig 의 devices).
func finish(map: Dictionary, room: String, base_: int, group: int, back: float, top: float, skin_: Dictionary) -> Array:
	var dev: RefCounted = Devices.new(k)
	dev.group = group
	dev.base = base_
	var end: float = Devices.exit_at(map).x - 62.0
	var from: int = k.masses.size()
	dev.mount(map, room, back - 2.0, Kit.M.CONCRETE, skin_)
	var lid: float = top + 0.6
	for i in range(from, k.masses.size()):
		var m: Dictionary = k.masses[i]
		if absf((m["lo"] as Vector3).x - end) > 1.0 or (m["hi"] as Vector3).y < MapData.ground_y(map) - 100.0:
			continue
		m["lo"] = Vector3(end, lid, (m["lo"] as Vector3).z)
		for e in k._p:
			var at: Vector3 = e["at"]
			var h: Vector3 = e["h"]
			if int(e["own"]) == i and at.y - h.y < lid:
				var lo: float = minf(lid, at.y + h.y - 0.5)
				e["h"] = Vector3(h.x, (at.y + h.y - lo) * 0.5, h.z)
				e["at"] = Vector3(at.x, (at.y + h.y + lo) * 0.5, at.z)
	return dev.place(map, room)

# ── 발판 ──────────────────────────────────────────────────

# 철골 기둥에 매달린 점검 발판. 기둥에서 나온 보가 판을 들고, 빗살이 그 보를 기둥으로 받친다. x 는 기둥의 가운데, y 는 밟는 윗면, foot 은 기둥이 선 땅, head 는 기둥의 꼭대기다.
# z0 은 기둥의 앞면이다.
func mast_deck(x: float, x0: float, x1: float, y: float, foot: float, head: float, z0: float = -118.0, z1: float = 6.4) -> void:
	var was: int = k._p.size()
	steel(Vector3(x, head, z0 - 15.0), Vector3(x, foot, z0 - 15.0), 17.0, 15.0)
	base(Vector3(x, foot, z0 - 15.0), 25.0, MACHINE)
	_deck(x0, x1, y, z0 + 1.0, z1, {})
	for e in [[z0 + 5.0, 14.0], [z1 - 12.0, 14.0]]:      # 판의 앞뒤를 가로지르는 두 보
		k.bar(Kit.S.CHANNEL, Vector3(x0 + float(e[1]), y + 8.0, float(e[0])), Vector3(x1 - float(e[1]), y + 8.0, float(e[0])), 4.0, 2.0, Kit.M.PAINT, {"tint": DEEP * 1.2, "wear": 0.5, "a": Vector4(0.9, 0.0, 0.0, 0.0)})
	for s in [-1.0, 1.0]:
		bar(Vector3(x + 13.0 * float(s), y + 13.0, z0), Vector3(x + 13.0 * float(s), y + 13.0, z1 - 10.0), 2.0, 3.0, DEEP * 1.2)
		bar(Vector3(x + 14.0 * float(s), y + 92.0, z0 + 3.0), Vector3(x + ((x1 - x0) * 0.5 - 20.0) * float(s), y + 13.0, z0 + 5.0), 2.6, 2.4, DEEP * 1.4)
		p.bolted(Vector3(x + 14.0 * float(s), y + 90.0, z0 + 1.6), Vector2(5.0, 9.0), 1.6, DEEP * 1.6, Vector2(8.0, 7.0))
	bar(Vector3(x, y + 104.0, z0 + 2.0), Vector3(x, y + 15.0, z1 - 26.0), 2.6, 3.0, DEEP * 1.4)
	p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 4.0, 33.0, 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	settle(was)

# 곧게 선 관에 물린 점검 발판. 바닥에서 천장까지 올라가는 관이 기둥을 겸하고, 관을 두른 두 겹의 띠에서 나온 팔이 판을 든다. x 와 z 는 관의 가운데, r 은 반지름이다. 관의 플랜지에 손이 닿는 자리다.
func riser_deck(x: float, x0: float, x1: float, y: float, foot: float, head: float, z: float, r: float, tint: Color, z1: float = 6.4) -> void:
	var was: int = k._p.size()
	k.card(z + r * 0.6)
	post(x, head, foot, z, r, tint, Kit.M.GALV, {"b": CLEAN, "wear": 0.0, "r": 0.0})
	for q in [head + 3.0, foot - 4.0]:
		collar(Vector3(x, float(q), z), r, Vector3.UP, DARK, 10)
	for q in [y - 118.0, y + 74.0]:
		for s in [-1.7, 1.7]:
			collar(Vector3(x, float(q) + float(s), z), r, Vector3.UP, tint * 0.84, 10 if float(s) > 0.0 else 0)
	for q in [y + 15.0, y + 56.0]:
		post(x, float(q) - 5.0, float(q) + 5.0, z, r + 2.6, DEEP * 1.6)
	k.uncard()
	var back: float = z + r * 0.2
	_deck(x0, x1, y, z + r + 7.0, z1, {})
	for q in [z + r + 12.0, z1 - 12.0]:
		k.bar(Kit.S.CHANNEL, Vector3(x0 + 12.0, y + 7.6, float(q)), Vector3(x1 - 12.0, y + 7.6, float(q)), 3.6, 2.0, Kit.M.PAINT, {"tint": DEEP * 1.2, "wear": 0.5, "a": Vector4(0.9, 0.0, 0.0, 0.0)})
	for s in [-1.0, 1.0]:
		bar(Vector3(x + (r + 3.0) * float(s), y + 13.4, back), Vector3(x + (r + 3.0) * float(s), y + 13.4, z1 - 11.0), 2.4, 3.4, DEEP * 1.2)
		bar(Vector3(x + (r + 3.0) * float(s), y + 56.0, z + r), Vector3(x + ((x1 - x0) * 0.5 - 22.0) * float(s), y + 13.0, z + r + 12.0), 2.4, 2.4, DEEP * 1.4)
	p.railing(x0 + 1.0, x1 - 1.0, y, z + r + 11.0, 33.0, 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	settle(was)

# 높은 칸의 필터를 갈 때 쓰는 가위식 작업대. 바퀴 달린 받침에서 엇갈린 팔 두 단이 판을 든다. y 는 밟는 윗면, foot 은 땅이다. 팔과 받침은 판보다 양쪽이 14px 좁다.
func scissor(x0: float, x1: float, y: float, foot: float, z0: float = -88.0, z1: float = 6.4) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, z0, z1, {"solid": true})
	var a: float = x0 + 16.0
	var b: float = x1 - 16.0
	var low: float = foot - 17.0
	var high: float = y + 13.0
	var mid: float = (low + high) * 0.5
	p.plate(Vector3(a - 4.0, y + 6.0, z0 + 4.0), Vector3(b + 4.0, y + 11.0, z1 - 8.0), DEEP * 1.1, 0.5)
	for z in [z0 + 12.0, z1 - 20.0]:
		for s in [0.0, 1.0]:
			for e in [[low, mid], [mid, high]]:
				var from: float = lerpf(a, b, float(s))
				var to: float = lerpf(b, a, float(s))
				bar(Vector3(from, float(e[0]), float(z) + 3.4 * float(s)), Vector3(to, float(e[1]), float(z) + 3.4 * float(s)), 3.0, 1.3, DEEP * (1.9 if float(z) > -40.0 else 1.2), Kit.M.PAINT, {"wear": 0.22, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	for e in [[a, mid], [b, mid], [(a + b) * 0.5, (low + mid) * 0.5], [(a + b) * 0.5, (mid + high) * 0.5], [a, low], [b, low], [a, high], [b, high]]:
		rod(Vector3(float(e[0]), float(e[1]), z0 + 8.0), Vector3(float(e[0]), float(e[1]), z1 - 13.0), 2.5, DEEP * 1.8)
	# 판을 미는 유압 실린더
	rod(Vector3(a + 22.0, low + 4.0, -44.0), Vector3(lerpf(a, b, 0.52), lerpf(low, high, 0.36), -44.0), 4.0, DEEP * 1.5)
	rod(Vector3(lerpf(a, b, 0.50), lerpf(low, high, 0.34), -44.0), Vector3(lerpf(a, b, 0.72), lerpf(low, high, 0.56), -44.0), 2.2, Parts.BARE * 0.5, Kit.M.STEEL)
	# 받침과 바퀴
	p.plate(Vector3(a - 8.0, foot - 17.0, z0 + 6.0), Vector3(b + 8.0, foot - 6.0, z1 - 12.0), DEEP * 1.5, 0.5, 1.0)
	for x in [a + 6.0, b - 6.0]:
		for z in [z0 + 14.0, z1 - 16.0]:
			disc(Vector3(float(x), foot - 6.6, float(z)), 6.6, 3.0, Kit.M.RUBBER, {"tint": Parts.BLACK})
	p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 3.0, 33.0, 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	settle(was)

# 천장에서 봉으로 매단 점검 발판. y 는 밟는 윗면, top 은 봉이 박힌 천장의 높이다. at 은 봉이 선 x 들이다.
func hung(x0: float, x1: float, y: float, top: float, at: Array, z0: float = -66.0, z1: float = 6.4) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, z0, z1, {})
	for e in at:
		var x: float = float(e)
		k.bar(Kit.S.CHANNEL, Vector3(x, y + 9.0, z0 - 3.0), Vector3(x, y + 9.0, z1 - 4.0), 3.0, 1.8, Kit.M.PAINT, {"tint": DEEP * 1.2, "a": Vector4(0.8, 0.0, 0.0, 0.0)})
		for z in [z0 - 1.0, z1 - 6.0]:
			dull(Vector3(x, top, float(z)), Vector3(x, y + 11.6, float(z)), 1.3)
			post(x, y + 10.0, y + 13.0, float(z), 2.0, DEEP)
			p.plate(Vector3(x - 4.0, top, float(z) - 4.0), Vector3(x + 4.0, top + 1.6, float(z) + 4.0), DEEP, 0.6)
	p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 2.0, 33.0, 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	settle(was)

# 기둥이나 받침에서 뻗은 보 둘이 드는 점검 발판. y 는 밟는 윗면, at 은 보가 나온 x 들, from 은 보가 박힌 면의 z, z0 은 판의 뒤 끝이다. 빗살은 그 면의 아래쪽에서 올라와 보의 끝을 받친다.
func arm_deck(x0: float, x1: float, y: float, at: Array, from: float, z0: float = -74.0, drop: float = 74.0, z1: float = 6.4, pad: Color = DEEP * 1.5) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, z0, z1, {})
	for z in [z0 + 5.0, z1 - 12.0]:      # 판의 앞뒤를 가로지르는 두 보
		k.bar(Kit.S.CHANNEL, Vector3(x0 + 12.0, y + 7.6, float(z)), Vector3(x1 - 12.0, y + 7.6, float(z)), 3.6, 2.0, Kit.M.PAINT, {"tint": DEEP * 1.2, "wear": 0.5, "a": Vector4(0.9, 0.0, 0.0, 0.0)})
	for e in at:
		var x: float = float(e)
		bar(Vector3(x, y + 13.4, from), Vector3(x, y + 13.4, z1 - 11.0), 2.4, 3.4, DEEP * 1.2)
		bar(Vector3(x, y + drop, from + 2.0), Vector3(x, y + 16.0, lerpf(from, z1, 0.74)), 2.2, 2.6, DEEP * 1.3)
		k.card(from + 1.6)
		p.bolted(Vector3(x, y + 14.0, from + 1.6), Vector2(6.0, 9.0), 1.6, pad, Vector2(8.0, 7.0))
		p.bolted(Vector3(x, y + drop - 2.0, from + 1.6), Vector2(6.0, 9.0), 1.6, pad, Vector2(8.0, 7.0))
		k.uncard()
	p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 4.0, 33.0, 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	settle(was)

# 비스듬히 선 벽 한 면. a 와 b 는 벽면의 두 끝(x 와 z)이고, a 에서 b 로 갈 때 방의 안쪽이 오른손 쪽(앞)이다. 앞뒤로 비스듬하므로 접힌 면 한 장으로 굽는다.
# 얼룩과 글자는 축에 나란한 면에만 붙으므로, 이 벽의 때는 재질의 값(b)으로만 낸다.
func slant(a: Vector2, b: Vector2, y0: float, y1: float, mat: int, o: Dictionary, thick: float = 24.0) -> void:
	var d: Vector2 = b - a
	var n: Vector2 = Vector2(-d.y, d.x).normalized()
	var mid: Vector2 = (a + b) * 0.5 - n * thick
	k.fold(a, b, y0, y1)
	k.put(Kit.S.BOX, Vector3(mid.x, (y0 + y1) * 0.5, mid.y), Vector3(d.length() * 0.5 + 6.0, (y1 - y0) * 0.5, thick), mat, o.merged({"rot": Vector3(0.0, rad_to_deg(atan2(-d.y, d.x)), 0.0)}))
	k.unfold()

# 비스듬한 벽을 따라가는 점검 통로 한 토막. a 와 b 는 통로의 안쪽 가장자리(난간이 선 줄)의 두 끝(x 와 z)이고 y 는 밟는 윗면이다. 벽에 박은 까치발이 밑에서 받친다.
func walk(a: Vector2, b: Vector2, y: float, rail: Color, deep: float = 44.0) -> void:
	var d: Vector2 = b - a
	var n: Vector2 = Vector2(-d.y, d.x).normalized()
	var turn := Vector3(0.0, rad_to_deg(atan2(-d.y, d.x)), 0.0)
	var mid: Vector2 = (a + b) * 0.5
	var side: bool = absf(d.x) < 1.0
	var held: Array = []      # 까치발이 서는 x 와 z
	var many: int = maxi(1, int(d.length() / 150.0))
	for i in many:
		held.append(a + d * ((float(i) + 0.5) / float(many)))
	if side:      # 옆벽에 붙은 토막은 판의 윗면이 앞에서도 뒤에서도 보이므로 덩어리로 굽고, 벽에서 가로로 나온 까치발은 앞을 보는 장에 담는다. 세운 면에는 난간만 남긴다
		var out: float = a.x - n.x * deep
		k.solid(Vector3(minf(a.x, out), y, minf(a.y, b.y)), Vector3(maxf(a.x, out), y + 6.0, maxf(a.y, b.y)), Kit.M.PLAIN, DULL.merged({"tint": Color(0.044, 0.050, 0.047)}, true), {"sides": "tb"})
		for q in held:
			k.card((q as Vector2).y + 2.0)
			dull(Vector3(q.x - n.x * (deep - 2.0), y + 40.0, q.y), Vector3(q.x - n.x * 4.0, y + 6.0, q.y), 2.0)
			k.uncard()
	k.fold(a, b, y - 38.0, y + 44.0)
	k.put(Kit.S.RAILING, Vector3(mid.x - n.x, y - 17.5, mid.y - n.y), Vector3(d.length() * 0.5, 17.5, 1.5), Kit.M.PLAIN, {"rot": turn, "tint": rail, "a": Vector4(66.0, 1.5, 1.0, 0.0), "takes": false})
	if not side:
		k.put(Kit.S.BOX, Vector3(mid.x - n.x * deep * 0.5, y + 3.0, mid.y - n.y * deep * 0.5), Vector3(d.length() * 0.5, 3.0, deep * 0.5), Kit.M.PLAIN, {"rot": turn}.merged(DULL))
		for q in held:
			dull(Vector3(q.x - n.x * (deep - 2.0), y + 40.0, q.y - n.y * (deep - 2.0)), Vector3(q.x - n.x * 4.0, y + 6.0, q.y - n.y * 4.0), 2.0)
	k.unfold()

# 바닥에 선 원심 송풍기. 달팽이 모양의 철판 통이 옆구리로 공기를 빨아들여 왼쪽 위로 뽑아 올린다. x 와 y 는 날개의 축, z 는 통의 앞면, r 은 통의 반지름, deep 은 앞뒤 두께, up 은 토출관이 닿는 높이다.
func scroll(x: float, y: float, z: float, r: float, deep: float, up: float, foot: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", SHEET * 0.7)
	var was: int = k._p.size()
	var neck := Vector2(x - r, x - r * 0.24)
	var worn: Vector4 = Vector4(-0.12, 1.0, 0.0, 0.0)
	k.solid(Vector3(neck.x, up, z - deep), Vector3(neck.y, y - 4.0, z - 3.0), Kit.M.GALV, {"tint": tint, "b": worn, "r": 0.8, "takes": true}, {"sides": "lr"})
	k.card(z)
	var cuts: Array = [up + 26.0, lerpf(up, y - r, 0.46), y - r + 4.0]
	for q in cuts:      # 토출관의 토막을 이은 플랜지
		k.block(Vector3(neck.x - 4.0, float(q) - 2.4, z - deep), Vector3(neck.y + 4.0, float(q) + 2.4, z - 0.6), Kit.M.GALV, {"tint": tint * 0.74, "b": CLEAN, "r": 0.6})
	for i in cuts.size() - 1:      # 넓은 철판이 떨지 않게 대각선으로 접은 줄
		var a: float = float(cuts[i]) + 3.0
		var b: float = float(cuts[i + 1]) - 3.0
		for e in [[neck.x + 1.0, neck.y - 1.0], [neck.y - 1.0, neck.x + 1.0]]:
			k.bar(Kit.S.BOX, Vector3(float(e[0]), a, z - 3.0), Vector3(float(e[1]), b, z - 3.0), 0.55, 0.5, Kit.M.GALV, {"tint": tint * 1.25, "b": CLEAN, "r": 0.2})
	var mid: float = lerpf(float(cuts[1]), float(cuts[2]), 0.62)      # 속을 들여다보는 점검구
	p.bolted(Vector3((neck.x + neck.y) * 0.5, mid, z - 1.8), Vector2(12.0, 15.0), 1.4, tint * 0.86, Vector2(9.0, 11.0))
	k.put(Kit.S.CYL, Vector3(x, y, z - deep * 0.5), Vector3(r, deep * 0.5, r), Kit.M.GALV, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint, "b": worn, "r": 0.8, "takes": true})
	k.put(Kit.S.TUBE, Vector3(x, y, z - 1.0), Vector3(r + 3.0, 2.6, r + 3.0), Kit.M.GALV, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint * 0.74, "b": CLEAN, "a": Vector4(5.0, 0.0, 0.0, 0.0)})
	k.put(Kit.S.TUBE, Vector3(x, y, z + 2.0), Vector3(r * 0.56, 5.0, r * 0.56), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": MACHINE * 1.4, "wear": 0.5, "r": 1.0, "a": Vector4(4.0, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, Vector3(x, y, z + 0.6), Vector3(r * 0.52, 0.8, r * 0.52), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.004, 0.005, 0.005), "takes": false})
	k.put(Kit.S.RINGS, Vector3(x, y, z + 6.0), Vector3(r * 0.54, r * 0.54, 1.2), Kit.M.PAINT, {"tint": MACHINE, "a": Vector4(r * 0.12, 0.7, 6.0, r * 0.10)})
	for i in 7:      # 케이싱의 옆판을 버티는 살
		var t: float = TAU * (float(i) + 0.32) / 7.0
		var d := Vector3(cos(t), sin(t), 0.0)
		k.bar(Kit.S.BOX, Vector3(x, y, z + 0.9) + d * r * 0.60, Vector3(x, y, z + 0.9) + d * r * 0.98, 1.5, 1.2, Kit.M.GALV, {"tint": tint * 0.8, "b": CLEAN, "r": 0.3})
	for i in 14:
		var t: float = TAU * (float(i) + 0.5) / 14.0
		k.put(Kit.S.CYL, Vector3(x + cos(t) * (r + 0.6), y + sin(t) * (r + 0.6), z + 1.8), Vector3(1.5, 0.8, 1.5), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": MACHINE * 1.6, "wear": 0.6})
	for s in [-1.0, 1.0]:      # 앵글로 짠 다리와 받침
		k.bar(Kit.S.BOX, Vector3(x + r * 0.34 * float(s), y + r * 0.70, z - 4.0), Vector3(x + r * 0.78 * float(s), foot - 4.0, z - 4.0), 3.0, 3.0, Kit.M.PAINT, {"tint": MACHINE, "wear": 0.5})
	k.block(Vector3(x - r * 0.96, foot - 5.0, z - deep), Vector3(x + r * 0.96, foot, z), Kit.M.PAINT, {"tint": MACHINE * 0.9, "wear": 0.5, "r": 0.5})
	k.uncard()
	for e in [[(neck.x + neck.y) * 0.5, float(cuts[1]) + 20.0, 18.0], [neck.x + 9.0, float(cuts[0]) + 26.0, 9.0]]:      # 플랜지의 틈에서 샌 물 자국
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), z - 3.0), Vector2(float(e[2]), 18.0), Kit.F.WALL, Color(0.030, 0.034, 0.030), 0.55, Vector4(4.0, 0.5, 0.0, 0.0))
	# 옆에 앉은 전동기와 벨트 덮개
	k.solid(Vector3(x + r + 6.0, foot - 34.0, z - 54.0), Vector3(x + r + 44.0, foot, z - 8.0), Kit.M.PAINT, {"tint": MACHINE * 1.3, "wear": 0.4, "r": 3.0, "b": Vector4(0.7, 0.0, 0.0, 0.0)}, {"sides": "lrt"})
	settle(was)

# 쓰지 않는 구멍을 막은 둥근 철판. 둘레를 볼트로 물렸다. at 의 z 는 벽면이다.
func blank(x: float, y: float, z: float, r: float, tint: Color) -> void:
	k.card(z + 9.0)
	k.put(Kit.S.CYL, Vector3(x, y, z + 3.0), Vector3(r, 3.0, r), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint * 0.8, "wear": 0.4, "r": 0.8, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, Vector3(x, y, z + 7.0), Vector3(r * 0.86, 2.4, r * 0.86), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint, "wear": 0.4, "r": 0.8, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	for i in 16:
		var t: float = TAU * (float(i) + 0.5) / 16.0
		k.put(Kit.S.CYL, Vector3(x + cos(t) * r * 0.93, y + sin(t) * r * 0.93, z + 7.0), Vector3(2.4, 1.6, 2.4), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint * 1.4, "wear": 0.6})
	for s in [-1.0, 1.0]:      # 들어 올릴 때 쥐는 손잡이 둘
		k.put(Kit.S.TUBE, Vector3(x + r * 0.42 * float(s), y, z + 11.0), Vector3(7.0, 1.2, 7.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint * 1.2, "wear": 0.6, "a": Vector4(2.0, 0.0, 0.0, 0.0)})
	k.uncard()

# 세워 놓은 공기통. 압축한 공기를 담아 두었다가 배관으로 내보낸다. x 와 z 는 가운데, y 는 몸통의 위 끝, r 은 반지름이다. 위아래가 둥근 뚜껑이고 네 다리로 선다.
# o: tint, to(꼭대기에서 올라간 관이 닿는 높이), bands(용접한 자리의 y 들)
func receiver(x: float, y: float, foot: float, z: float, r: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", MACHINE)
	var paint: Dictionary = {"tint": tint, "wear": 0.3, "r": 0.6, "b": Vector4(0.9, 0.0, 0.0, 0.0)}
	var low: float = foot - 46.0
	k.card(z)
	if o.has("to"):
		k.bar(Kit.S.CYL, Vector3(x, float(o["to"]), z), Vector3(x, y - r * 0.3, z), 8.0, 8.0, Kit.M.PAINT, paint)
		collar(Vector3(x, y - r * 0.44 - 5.0, z), 9.0, Vector3.UP, tint * 1.2, 6)
	k.put(Kit.S.BALL, Vector3(x, y, z), Vector3(r, r * 0.44, r), Kit.M.PAINT, paint)
	k.put(Kit.S.BALL, Vector3(x, low, z), Vector3(r, r * 0.44, r), Kit.M.PAINT, paint)
	k.put(Kit.S.CYL, Vector3(x, (y + low) * 0.5, z), Vector3(r - 1.0, (low - y) * 0.5, r - 1.0), Kit.M.PAINT, paint)
	k.uncard()
	var bands: Array = o.get("bands", [y + 2.0, lerpf(y, low, 0.52), low - 2.0])
	# 앞쪽 반 바퀴는 띠마다 제 깊이로 움직이게 담는다. 납작한 한 장에 담으면 통에 붙은 것만 제 깊이로 움직여서, 화면의 가장자리로 갈수록 그 뒤의 그늘이 검게 드러난다
	k.ring(x, z, r, y - 5.0, low + 5.0, true)      # 둥근 뚜껑과 만나는 자리까지 함께 담아 이음매를 덮는다
	k.put(Kit.S.BALL, Vector3(x, y, z), Vector3(r, r * 0.44, r), Kit.M.PAINT, paint)
	k.put(Kit.S.BALL, Vector3(x, low, z), Vector3(r, r * 0.44, r), Kit.M.PAINT, paint)
	k.put(Kit.S.CYL, Vector3(x, (y + low) * 0.5, z), Vector3(r, (low - y) * 0.5, r), Kit.M.PAINT, paint)
	for q in bands:
		k.put(Kit.S.CYL, Vector3(x, float(q), z), Vector3(r + 1.2, 1.4, r + 1.2), Kit.M.PAINT, paint)
	k.unfold()
	k.card(z + r + 6.0)
	rod(Vector3(x - r * 0.3, y + 34.0, z + r * 0.9), Vector3(x - r * 0.3, y + 34.0, z + r + 5.0), 3.4, MACHINE * 1.4)
	gauge(Vector3(x - r * 0.3, y + 34.0, z + r + 6.0), 10.0, 40.0)
	k.uncard()
	# 네 다리. 통을 바닥에 바로 앉히면 둥근 밑동의 앞쪽 반이 바닥 그림에 가려서 검은 초승달이 남는다
	for e in [[-0.60, -0.62], [0.60, -0.62], [-0.66, 0.60], [0.66, 0.60]]:
		var at := Vector2(x + r * float(e[0]), z + r * float(e[1]))
		k.card(at.y + 4.0)
		k.put(Kit.S.BOX, Vector3(at.x, (low - 14.0 + foot) * 0.5, at.y), Vector3(3.2, (foot - low + 14.0) * 0.5, 3.2), Kit.M.PAINT, paint.merged({"tint": tint * 0.8}, true))
		base(Vector3(at.x, foot, at.y), 7.0, tint * 0.9)
		k.uncard()

# ── 매니폴드 ───────────────────────────────────────────────

# 굵은 관 하나로 들어온 것을 담아 여러 갈래로 내보내는 수실. 강판을 용접한 상자이고, 속의 압력에 배가 부르지 않게 겉에 보강 살을 둘렀다. 앞의 둥근 뚜껑은 사람이 드나드는 자리다.
# lo 와 hi 는 보강 살의 겉까지 잰 두 모서리, foot 은 다리가 선 땅이다. 옆으로 드나드는 관은 옆면(lo.x 나 hi.x)에서 0.7 떨어진 데서 시작하게 놓는다.
# o: tint, cols(세로 살의 x 들), rows(가로 살의 y 들), split(위아래 상자를 맞물려 볼트로 문 띠의 y), door([x, y, 반지름])
func water_box(lo: Vector3, hi: Vector3, foot: float, o: Dictionary = {}) -> void:
	const RIB: float = 6.0
	var tint: Color = o.get("tint", MACHINE * 1.4)
	var paint: Dictionary = {"tint": tint, "wear": 0.34, "r": 0.6, "b": Vector4(0.8, 0.0, 0.0, 0.3), "takes": true}
	var a: Vector3 = lo + Vector3(RIB, RIB, RIB)
	var b: Vector3 = hi - Vector3(RIB, RIB, RIB)
	_open(lo, hi, {"sides": "lrt", "tol": RIB + 2.0})
	k.block(a, b, Kit.M.PAINT, paint)
	# 모서리의 테와 살. 살은 판보다 밝게 두어야 멀리서도 상자의 짜임이 보인다
	var rib: Dictionary = paint.merged({"tint": tint * 1.16, "r": 0.4, "takes": false}, true)
	for y in [lo.y, hi.y - 8.0] + o.get("rows", []):
		k.block(Vector3(lo.x, float(y), lo.z), Vector3(hi.x, float(y) + (8.0 if float(y) == lo.y or float(y) == hi.y - 8.0 else 3.4), hi.z), Kit.M.PAINT, rib)
	for x in [lo.x, hi.x - 8.0] + o.get("cols", []):
		k.block(Vector3(float(x), lo.y, b.z - 1.0), Vector3(float(x) + (8.0 if float(x) == lo.x or float(x) == hi.x - 8.0 else 3.4), hi.y, hi.z), Kit.M.PAINT, rib)
	for z in [lo.z, lerpf(lo.z, hi.z, 0.36), lerpf(lo.z, hi.z, 0.68), hi.z - 8.0]:
		for e in [[lo.x, a.x + 1.0], [b.x - 1.0, hi.x]]:
			k.block(Vector3(float(e[0]), lo.y, float(z)), Vector3(float(e[1]), hi.y, float(z) + 3.4), Kit.M.PAINT, rib)
	if o.has("split"):
		var y: float = float(o["split"])
		for s in [-1.0, 1.0]:
			k.block(Vector3(lo.x, y + 5.0 * float(s) - 4.0, lo.z), Vector3(hi.x, y + 5.0 * float(s) + 4.0, hi.z), Kit.M.PAINT, rib)
		var n: int = int((hi.x - lo.x) / 15.0)
		for i in n:
			post(lerpf(lo.x + 7.0, hi.x - 7.0, float(i) / float(n - 1)), y - 13.0, y + 13.0, hi.z - 4.0, 2.0, tint * 0.55)
	_shut()
	if o.has("door"):
		var d: Array = o["door"]
		var x: float = float(d[0])
		var y: float = float(d[1])
		var r: float = float(d[2])
		blank(x, y, hi.z - 1.0, r, tint)
		# 무거운 뚜껑을 열 때 매다는 팔
		k.card(hi.z + 8.0)
		run([Vector3(x + r + 13.0, y + 20.0, hi.z + 8.0), Vector3(x + r + 13.0, y - r - 13.0, hi.z + 8.0), Vector3(x, y - r - 13.0, hi.z + 8.0)], 2.6, {"tint": tint * 1.3, "bend": 9.0})
		post(x, y - r - 13.0, y - r + 5.0, hi.z + 8.0, 1.6, tint * 1.2)
		for q in [y - r + 14.0, y + 16.0]:
			k.block(Vector3(x + r + 8.0, float(q) - 3.0, hi.z), Vector3(x + r + 18.0, float(q) + 3.0, hi.z + 10.0), Kit.M.PAINT, {"tint": tint * 1.2, "wear": 0.4})
		k.uncard()
	for x in [lo.x + 14.0, hi.x - 14.0]:
		for z in [lo.z + 14.0, hi.z - 14.0]:
			steel(Vector3(float(x), hi.y + SOLE, float(z)), Vector3(float(x), foot - 2.0, float(z)), 12.0, 10.0, tint * 0.8)
			base(Vector3(float(x), foot, float(z)), 18.0, tint * 0.8)

# 수실에서 나온 갈래 하나. 관이 작은 수실에 닿아 둘로 갈라지고, 두 관이 저마다 다시 작은 수실로 들어간다. 모두 같은 깊이의 그림 한 장에 담으므로 관과 수실이 만나는 곡선이 어긋나지 않는다.
# 마지막 수실에서 나가는 가는 관은 이 깊이보다 뒤에 놓는다. 수실의 윤곽이 그 끝을 가린다.
# x0 은 시작, y 와 z 는 관의 높이와 깊이, r 은 반지름, fork 는 둘로 갈라지는 x, ends 는 위와 아래 관이 끝나는 x 둘이다.
# o: tint, gap(갈라진 두 관의 높이가 벌어진 반 32), joints(플랜지의 x 들), slim(갈라진 관의 반지름 r * 0.5)
func trunk(x0: float, y: float, z: float, r: float, fork: float, ends: Array, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", MACHINE * 1.4)
	var gap: float = float(o.get("gap", 32.0))
	var slim: float = float(o.get("slim", r * 0.5))
	k.card(z + r * 0.6)      # 눈에 보이는 면은 축보다 앞에 있다. 그림을 그 사이에 놓아야 카메라가 지나갈 때 덜 미끄러진다
	_drum(fork, y - gap - slim - 9.0, y + gap + slim + 9.0, z, r * 1.12, tint)
	rod(Vector3(x0, y, z), Vector3(fork, y, z), r, tint, Kit.M.GALV, {"b": CLEAN, "wear": 0.0, "r": 0.0})
	for x in [x0 + 3.0, fork - r * 1.12 - 6.0] + o.get("joints", []):
		for s in [-1.7, 1.7]:
			collar(Vector3(float(x) + float(s), y, z), r, Vector3.RIGHT, tint * 0.86, 12 if float(s) > 0.0 else 0)
	for i in 2:
		var h: float = y + gap * (-1.0 if i == 0 else 1.0)
		var to: float = float(ends[i])
		_drum(to, h - 25.0, h + 25.0, z, slim * 1.22, tint)
		rod(Vector3(fork, h, z), Vector3(to, h, z), slim, tint, Kit.M.GALV, {"b": CLEAN, "wear": 0.0, "r": 0.0})
		for x in [fork + r * 1.12 + 5.0, to - slim * 1.22 - 4.0]:
			for s in [-1.4, 1.4]:
				collar(Vector3(float(x) + float(s), h, z), slim, Vector3.RIGHT, tint * 0.86, 8 if float(s) > 0.0 else 0)
	k.uncard()

# 가로로 가는 관을 붙든 것. 관을 두른 띠에서 봉 두 가닥이 천장으로 올라가거나(to 가 관보다 위), 굵은 기둥 하나가 바닥에서 받친다(to 가 관보다 아래). z 는 관을 담은 그림의 깊이다.
func hold(x: float, y: float, z: float, r: float, to: float, tint: Color = MACHINE) -> void:
	k.card(z + r * 0.6)
	rod(Vector3(x - 4.0, y, z), Vector3(x + 4.0, y, z), r + 1.6, tint * 0.9)
	if to < y:
		for s in [-1.0, 1.0]:
			rod(Vector3(x, to, z + (r + 1.0) * float(s)), Vector3(x, y, z + (r + 1.0) * float(s)), 1.5, DEEP * 1.4)
		p.plate(Vector3(x - 7.0, to, z - r - 6.0), Vector3(x + 7.0, to + 3.0, z + r + 6.0), DEEP * 1.3, 0.4)
	else:
		p.plate(Vector3(x - 12.0, y + r * 0.70, z - r * 0.7), Vector3(x + 12.0, y + r + 5.0, z + r * 0.7), tint, 0.4)
		p.plate(Vector3(x - 8.0, y + r + 4.0, z - 8.0), Vector3(x + 8.0, to - 4.0, z + 8.0), tint, 0.4)
	k.uncard()
	if to > y:
		base(Vector3(x, to, z), 15.0, tint)

# 서 있는 작은 수실 하나. 위아래가 둥근 경판이다. 부르는 쪽이 깊이(card)를 열어 둔다.
func _drum(x: float, y0: float, y1: float, z: float, r: float, tint: Color) -> void:
	var skin_: Dictionary = {"b": CLEAN, "wear": 0.0, "r": 0.0}
	post(x, y0, y1, z, r, tint, Kit.M.GALV, skin_)
	for y in [y0, y1]:
		k.put(Kit.S.BALL, Vector3(x, float(y), z), Vector3(r, r * 0.46, r), Kit.M.GALV, skin_.merged({"tint": tint}))
		post(x, float(y) - 1.2, float(y) + 1.2, z, r + 0.8, tint * 0.7)

# 가는 관 여러 줄이 나란히 꺾이며 가는 자리. lines 는 [시작 x, 시작 y, 오르내리는 x, 가는 높이]들이고 모두 z 에 놓인다. 끝은 to 다.
# 위에 있는 관이 먼저 꺾여야 서로 가로지르지 않는다. holds 는 관을 한꺼번에 받친 틀의 x 들이다.
func lines(lines_: Array, z: float, r: float, to: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", MACHINE * 1.4)
	k.card(z)
	var top: float = INF
	var low: float = -INF
	for e in lines_:
		var y: float = float(e[3])
		top = minf(top, y)
		low = maxf(low, y)
		var pts: Array = [Vector3(float(e[0]), float(e[1]), z), Vector3(float(e[2]), float(e[1]), z), Vector3(float(e[2]), y, z), Vector3(to, y, z)]
		if absf(float(e[1]) - y) < r * 5.0:
			pts = [Vector3(float(e[0]), float(e[1]), z), Vector3(float(e[2]) - absf(float(e[1]) - y), float(e[1]), z), Vector3(float(e[2]), y, z), Vector3(to, y, z)]
		run(pts, r, {"tint": tint, "bend": r * 2.0, "wear": 0.4, "b": Vector4(0.7, 0.0, 0.0, 0.0)})
	k.uncard()
	for x in o.get("holds", []):      # 봉 두 가닥에 꿴 가로대. 관마다 밑에서 하나씩 받친다
		k.card(z + r + 2.0)
		for s in [-1.0, 1.0]:
			dull(Vector3(float(x) + 5.0 * float(s), float(o.get("top", top - 60.0)), z + r + 1.0), Vector3(float(x) + 5.0 * float(s), low + r + 6.0, z + r + 1.0), 1.2)
		for e in lines_:
			p.plate(Vector3(float(x) - 8.0, float(e[3]) + r, z - r), Vector3(float(x) + 8.0, float(e[3]) + r + 3.0, z + r + 2.0), DEEP * 1.4, 0.4)
		k.uncard()

# 벽에서 팔로 뻗어 나온 둥근 등. 관 뒤에 놓으면 관이 검은 윤곽으로 서고 벽에는 넓은 빛이 번진다. at 은 유리의 가운데, wall 은 벽면의 z, r 은 유리의 반지름이다. power 가 0 이면 꺼진 등이다.
# o: feed(벽판에서 전선관이 올라가는 높이. 0 이면 없다), group, glow, col, shine
func arm_lamp(at: Vector3, wall: float, r: float, power: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	disc(Vector3(at.x, at.y, wall + 1.6), r * 1.2, 1.6, Kit.M.PAINT, {"tint": DARK, "wear": 0.4})
	rod(Vector3(at.x, at.y, wall + 2.0), Vector3(at.x, at.y, at.z - r * 0.9), 2.6, DARK)
	if float(o.get("feed", 60.0)) > 0.0:
		p.conduit(Vector3(at.x, at.y - float(o.get("feed", 60.0)), wall + 2.0), Vector3(at.x, at.y - r * 1.2, wall + 2.0), 1.7)
	settle(was)
	k.card(at.z)
	disc(at - Vector3(0.0, 0.0, r * 0.7), r * 1.24, r * 0.32, Kit.M.PAINT, {"tint": MACHINE * 1.2, "wear": 0.4})
	bulb(at, r, power, {"col": WHITE, "glass": TUBE}.merged(o, true))
	for e in [Vector3(90.0, 0.0, 0.0), Vector3(0.0, 0.0, 90.0), Vector3.ZERO]:
		k.put(Kit.S.TUBE, at, Vector3(r * 1.34, 0.8, r * 1.34), Kit.M.PAINT, {"rot": e, "tint": DARK, "a": Vector4(1.6, 0.0, 0.0, 0.0)})
	k.uncard()

# 위가 트인 둥근 물탱크. 위에서 내려다보면 테 안에 물이 원반처럼 고여 있다. x 와 z 는 가운데, rim 은 테의 높이, level 은 수면, foot 은 탱크가 선 바닥이다.
# 물은 움직이는 물의 자리(pool)에 따로 짓는다. 안쪽 벽은 테와 수면 사이만 보인다.
# o: tint, pool(물을 담을 자리 "wave"), bridge(가운데로 건너가는 다리의 높이. 적으면 놓는다)
func open_tank(x: float, z: float, r: float, rim: float, level: float, foot: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", MACHINE * 1.5)
	var was: String = k.zone
	k.ring(x, z, r - 5.0, rim - 3.0, level + 4.0, false)
	_half_drum(x, z, r, rim, foot, 5.0, false, tint * 0.8)
	_half_drum(x, z, r + 2.0, rim - 2.0, rim + 12.0, 11.0, false, tint * 1.5)
	k.unfold()
	k.zone = str(o.get("pool", "wave"))
	k.solid(Vector3(x - r + 3.0, level, z - r + 3.0), Vector3(x + r - 3.0, level + 3.0, z + r - 3.0), Kit.M.WATER, {"shape": Kit.S.CYL, "tint": Color(0.012, 0.018, 0.016), "takes": true, "b": Vector4(0.55, 0.0, 0.0, 0.46)}, {"sides": "t"})
	k.zone = was
	k.ring(x, z, r + 1.0, rim - 3.0, foot, true)
	_half_drum(x, z, r, rim, foot, 5.0, true, tint)
	_half_drum(x, z, r + 2.0, rim - 2.0, rim + 12.0, 11.0, true, tint * 1.5)
	k.unfold()

# 둥근 통의 반 바퀴. 앞쪽과 뒤쪽을 따로 지어야 앞면의 그림에 통 속이 함께 담기지 않는다. 통째로 지은 관(S.TUBE)은 앞면의 그림에 뒤쪽 안벽까지 찍혀 물을 가린다.
# t 는 두께, front 면 이쪽 반이다. 판 여러 장을 이어 둥글게 두르며, 한 장이 11도쯤이라 각이 보이지 않는다.
func _half_drum(x: float, z: float, r: float, y0: float, y1: float, t: float, front: bool, tint: Color, n: int = 16) -> void:
	var d: float = 1.0 if front else -1.0
	var half: float = r * tan(PI / float(n) * 0.5) + 0.4
	for i in n:
		var a: float = PI * (float(i) + 0.5) / float(n)
		var at := Vector3(x + (r - t * 0.5) * cos(a), (y0 + y1) * 0.5, z + (r - t * 0.5) * sin(a) * d)
		k.put(Kit.S.BOX, at, Vector3(half, (y1 - y0) * 0.5, t * 0.5), Kit.M.PLAIN, {"tint": tint, "takes": false, "quat": Basis(Vector3.UP, atan2(cos(a), sin(a) * d)).get_rotation_quaternion()})

# ── 응축 코일 ─────────────────────────────────────────────

# 응축 코일 한 벌. 가로로 누운 관이 위에서 아래로 겹겹이 이어지고, 왼쪽의 굵은 세움관이 줄마다 김을 나눠 준다. 식은 물은 관의 겉과 속으로 흘러 밑의 받이에 모인다.
# 앞줄과 뒷줄을 같은 높이에 두었다. 눈높이에서는 관과 관의 틈이 뚫려 뒤의 빛이 새고, 위아래로 멀어질수록 두 줄이 어긋나 저절로 닫힌다.
# x0~x1 은 관이 지나는 폭, y0 은 맨 위 관의 높이, rows 는 줄 수, z 는 앞줄의 깊이다.
# o: tint, r(관의 반지름 7.6), pitch(줄 간격 24), back(뒷줄이 물러난 거리 80), plates(관을 꿴 판의 x 들), head(세움관의 [위, 아래] 끝. 비우면 없다), gone([왼쪽 x, 오른쪽 x, 첫 줄, 끝 줄]들. 관을 떼어 낸 자리),
#    beads([x, y, 세기]들. 관 밑에 맺힌 물방울이 되비치는 뒤쪽 등의 자리), seed
func coil_bank(x0: float, x1: float, y0: float, rows: int, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", COLD_TINT * 0.42)
	var r: float = float(o.get("r", 7.6))
	var step: float = float(o.get("pitch", 24.0))
	var back: float = float(o.get("back", 80.0))
	var low: float = y0 + step * float(rows - 1)
	var skin_: Dictionary = {"wear": 0.5, "b": Vector4(0.9, 0.0, 0.0, 0.7)}
	var cut := func(i: int) -> Array:      # 한 줄에서 관이 남은 토막들
		for g in o.get("gone", []):
			if i >= int(g[2]) and i <= int(g[3]):
				var left: Array = [[x0, float(g[0])], [float(g[1]), x1]]
				return left.filter(func(q: Array) -> bool: return float(q[1]) - float(q[0]) > 4.0)
		return [[x0, x1]]
	# 뒷줄
	k.card(z - back + r * 0.6)
	for i in rows:
		for e in cut.call(i):
			rod(Vector3(float(e[0]), y0 + step * float(i), z - back), Vector3(float(e[1]), y0 + step * float(i), z - back), r, tint * 0.82, Kit.M.PAINT, skin_)
	k.uncard()
	# 관을 꿴 판. 앞줄과 뒷줄 사이에만 두어 두 줄의 그림과 엇갈리지 않게 한다
	for e in o.get("plates", []):
		k.solid(Vector3(float(e) - 3.0, y0 - r - 9.0, z - back + r + 4.0), Vector3(float(e) + 3.0, low + r + 9.0, z - r - 2.0), Kit.M.PAINT, {"tint": MACHINE * 0.9, "wear": 0.4, "b": Vector4(0.8, 0.0, 0.0, 0.4), "r": 0.6}, {"sides": "lr"})
	# 앞줄과 세움관과 오른쪽 끝의 굽은 관은 한 장에 담는다. 관이 세움관에 물리는 곡선이 어디에서 보아도 맞는다
	k.card(z + r * 0.6)
	for i in rows:
		var y: float = y0 + step * float(i)
		for e in cut.call(i):
			var a: float = float(e[0])
			if a == x0 and o.has("head"):
				a -= 16.0
			rod(Vector3(a, y, z), Vector3(float(e[1]), y, z), r, tint, Kit.M.PAINT, skin_)
			if float(e[1]) < x1:      # 떼어 낸 자리의 막은 끝
				collar(Vector3(float(e[1]) - 2.0, y, z), r, Vector3.RIGHT, tint * 0.8, 0)
			if float(e[0]) > x0:
				collar(Vector3(float(e[0]) + 2.0, y, z), r, Vector3.RIGHT, tint * 0.8, 0)
		var bent: bool = (cut.call(i) as Array).any(func(q: Array) -> bool: return float(q[1]) >= x1) and i < rows - 1 and (cut.call(i + 1) as Array).any(func(q: Array) -> bool: return float(q[1]) >= x1)
		if i % 2 == 0 and bent:
			run([Vector3(x1, y, z), Vector3(x1 + step * 0.5, y, z), Vector3(x1 + step * 0.5, y + step, z), Vector3(x1, y + step, z)], r, {"tint": tint, "bend": step * 0.5, "wear": 0.5, "b": Vector4(0.9, 0.0, 0.0, 0.7)})
	if rows % 2 == 1:
		k.put(Kit.S.BALL, Vector3(x1, low, z), Vector3(r * 0.9, r, r), Kit.M.PAINT, skin_.merged({"tint": tint * 0.9}))
	for e in o.get("plates", []):      # 판 앞에서 관을 누르는 띠쇠
		p.plate(Vector3(float(e) - 4.0, y0 - r - 7.0, z + r - 0.6), Vector3(float(e) + 4.0, low + r + 7.0, z + r + 2.0), MACHINE * 1.1, 0.5)
	if o.has("head"):
		var h: Array = o["head"]
		_drum(x0 - 16.0, float(h[0]), float(h[1]), z, 14.0, tint * 1.05)
		for i in rows:
			collar(Vector3(x0 - 1.0, y0 + step * float(i), z), r, Vector3.RIGHT, tint * 0.8, 0)
	# 맺힌 물방울. 뒤의 등에 가까운 것만 반짝인다
	var d := RandomNumberGenerator.new()
	d.seed = int(o.get("seed", 5)) * 97 + int(x0)
	for e in o.get("beads", []):
		for n in int(e[2]):
			var x: float = float(e[0]) + d.randfn(0.0, 74.0)
			var i: int = roundi((float(e[1]) + d.randfn(0.0, 62.0) - y0) / step)
			var hole: bool = x < x0 + 8.0 or x > x1 - 8.0 or i < 0 or i >= rows
			for g in o.get("gone", []):
				hole = hole or (i >= int(g[2]) and i <= int(g[3]) and x > float(g[0]) - 6.0 and x < float(g[1]) + 6.0)
			if hole:
				continue
			var far: float = Vector2(x - float(e[0]), y0 + step * float(i) - float(e[1])).length()
			var big: float = d.randf_range(1.0, 1.9)
			k.put(Kit.S.BALL, Vector3(x, y0 + step * float(i) + r + big * 0.5, z + r * 0.3), Vector3(big, big * 1.35, big), Kit.M.GLOW, {"tint": TUBE, "b": Vector4(float(o.get("glint", 0.9)) * exp(-far / 80.0), 0.0, 0.0, 0.0), "takes": false})
	k.uncard()
	settle(was)

# 코일 밑의 물받이. 윗면에 물이 얇게 고여 뒤의 빛이 비치고, 밑으로 배수관이 바닥까지 내려간다. drain 은 배수관의 x 들, foot 은 바닥이다.
# o: legs(다리의 x 들), depth(16), tint, wet(물을 놓는다. 켜 두면 zone surf 에 짓는다)
func pan(x0: float, x1: float, y: float, z0: float, z1: float, foot: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var h: float = float(o.get("depth", 16.0))
	var tint: Color = o.get("tint", MACHINE * 1.2)
	k.solid(Vector3(x0, y, z0), Vector3(x1, y + h, z1), Kit.M.PAINT, {"tint": tint, "wear": 0.5, "r": 1.0, "b": Vector4(0.9, 0.0, 0.0, 0.7)}, {"sides": "lrt"})
	k.card(z1 + 0.6)
	k.block(Vector3(x0 - 2.0, y - 3.0, z1 - 2.0), Vector3(x1 + 2.0, y + 1.6, z1 + 2.0), Kit.M.PAINT, {"tint": tint * 1.3, "wear": 0.5, "r": 0.5})
	k.uncard()
	for e in o.get("legs", []):
		for q in [z0 + 9.0, z1 - 9.0]:
			k.card(float(q))
			p.plate(Vector3(float(e) - 3.4, y + h, float(q) - 3.0), Vector3(float(e) + 3.4, foot - 3.0, float(q) + 3.0), tint * 0.8, 0.5)
			p.plate(Vector3(float(e) - 8.0, foot - 3.4, float(q) - 7.0), Vector3(float(e) + 8.0, foot, float(q) + 7.0), tint * 0.7, 0.5)
			k.uncard()
	for e in o.get("drain", []):
		var q: float = lerpf(z0, z1, 0.5)
		k.card(q + 5.0)
		post(float(e), y + h - 1.0, foot, q, 9.0, tint * 1.1)
		post(float(e), y + h, y + h + 6.0, q, 13.0, tint * 0.9)
		post(float(e), foot - 4.0, foot, q, 14.0, tint * 0.8)
		k.uncard()
	settle(was)

# 벽에 세로로 붙은 형광등. 코일 뒤에 두면 관의 틈마다 빛이 토막토막 샌다. y0~y1 은 켜진 관의 두 끝, wall 은 벽면의 z 다. power 가 0 이면 꺼져 있다.
# o: group, col, shine(유리가 화면에 보이는 밝기 7), r(유리의 반지름 2.2)
func strip_lamp(x: float, y0: float, y1: float, wall: float, power: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var r: float = float(o.get("r", 2.2))
	k.card(wall + 9.0)
	p.plate(Vector3(x - r * 3.4, y0 - 12.0, wall), Vector3(x + r * 3.4, y1 + 12.0, wall + 5.0), MACHINE * 1.3, 0.4)
	for y in [y0 - 7.0, y1 + 7.0]:
		p.plate(Vector3(x - r * 1.8, float(y) - 6.0, wall + 4.0), Vector3(x + r * 1.8, float(y) + 6.0, wall + 13.0), MACHINE * 1.0, 0.4)
	if power > 0.0:
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.bar(Kit.S.CYL, Vector3(x, y0, wall + 9.0), Vector3(x, y1, wall + 9.0), r, r, Kit.M.LAMP, {"tint": TUBE, "b": Vector4(float(o.get("shine", 7.0)), 0.0, 0.0, 0.0)})
		k.kind = keep
	else:
		k.bar(Kit.S.CYL, Vector3(x, y0, wall + 9.0), Vector3(x, y1, wall + 9.0), r, r, Kit.M.PLAIN, {"tint": Color(0.16, 0.17, 0.165), "takes": false})
	k.uncard()
	if power > 0.0:
		var n: int = maxi(2, roundi((y1 - y0) / 46.0))
		for i in n:
			k.ball_light(Vector3(x, lerpf(y0, y1, (float(i) + 0.5) / float(n)), wall + 9.0 + r + 5.0), 4.0, o.get("col", WHITE), power / float(n), int(o.get("group", 1)))
	settle(was)

# 나란히 가는 관들을 한꺼번에 매단 자리. 봉 두 가닥에 관마다 가로대를 하나씩 꿰었다. ys 는 관의 높이들이다.
func rack(x: float, ys: Array, z: float, r: float, top: float) -> void:
	k.card(z + r + 2.0)
	var low: float = -INF
	for y in ys:
		low = maxf(low, float(y))
		p.plate(Vector3(x - 8.0, float(y) + r, z - r), Vector3(x + 8.0, float(y) + r + 3.0, z + r + 2.0), DEEP * 1.4, 0.4)
	for s in [-1.0, 1.0]:
		dull(Vector3(x + 5.0 * float(s), top, z + r + 1.0), Vector3(x + 5.0 * float(s), low + r + 6.0, z + r + 1.0), 1.2)
	k.uncard()

# ── 집수조 ───────────────────────────────────────────────

# 물 위를 건너 뒤로 가는 점검 다리. 양옆의 형강 둘이 판을 들고, 그 위에 난간이 선다. x0~x1 은 폭, y 는 밟는 윗면, z0 은 뒤 끝, z1 은 앞 끝이다.
# 난간은 앞뒤로 뻗으므로 세운 면에 담는다. rail 은 난간의 색, posts 는 물속에서 형강을 받치는 기둥의 z 들, low 는 그 기둥이 닿는 높이(수면)다.
func crossing(x0: float, x1: float, y: float, z0: float, z1: float, rail: Color = DEEP, posts: Array = [], low: float = 0.0) -> void:
	k.solid(Vector3(x0 - 5.0, y, z0), Vector3(x1 + 5.0, y + 4.0, z1), Kit.M.PAINT, {"tint": MACHINE * 3.0, "wear": 0.7, "r": 0.6, "b": Vector4(0.9, 0.0, 0.0, 0.7)}, {"sides": "tb"})
	for x in [x0, x1]:
		k.solid(Vector3(float(x) - 3.0, y + 4.0, z0), Vector3(float(x) + 3.0, y + 19.0, z1), Kit.M.PAINT, {"tint": MACHINE * 1.1, "wear": 0.4, "r": 0.5, "b": Vector4(0.8, 0.0, 0.0, 0.5)}, {"sides": "lrb"})
	for z in posts:
		k.card(float(z) + 5.0)
		for x in [x0, x1]:
			post(float(x), y + 19.0, low, float(z), 5.0, MACHINE * 0.9)
		p.plate(Vector3(x0 - 3.0, y + 19.0, float(z) - 4.0), Vector3(x1 + 3.0, y + 25.0, float(z) + 4.0), MACHINE, 0.4)
		k.uncard()
	for x in [x0, x1]:
		k.fold(Vector2(float(x), z1 - 2.0), Vector2(float(x), z0 + 2.0), y - 38.0, y + 1.0)
		k.put(Kit.S.RAILING, Vector3(float(x), y - 17.5, (z0 + z1) * 0.5), Vector3((z1 - z0) * 0.5 - 2.0, 17.5, 1.5), Kit.M.PLAIN, {"rot": Vector3(0.0, 90.0, 0.0), "tint": rail, "a": Vector4(74.0, 1.4, 1.0, 0.0), "takes": false})
		k.unfold()

# 물속에 놓인 등. 둥근 유리가 위를 보고, 짧은 다리로 수조의 바닥에 서 있다. 물은 그림자를 만들지 않는 것(Kit.LENS)으로 지어야 이 빛이 천장까지 올라간다.
# bed 는 수조의 바닥, o: group, col, shine(유리의 밝기 6), r(유리의 반지름 8)
func sunk_lamp(at: Vector3, bed: float, power: float, o: Dictionary = {}) -> void:
	var r: float = float(o.get("r", 8.0))
	k.card(at.z + r * 0.4)
	post(at.x, at.y + r * 0.6, bed, at.z, 2.2, MACHINE)
	k.put(Kit.S.CYL, at + Vector3(0.0, r * 0.45, 0.0), Vector3(r * 1.25, r * 0.55, r * 1.25), Kit.M.PAINT, {"tint": MACHINE * 1.2, "wear": 0.4})
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BALL, at, Vector3(r, r * 0.8, r), Kit.M.LAMP, {"tint": TUBE, "b": Vector4(float(o.get("shine", 6.0)), 0.0, 0.0, 0.0)})
	k.kind = keep
	k.uncard()
	k.ball_light(at - Vector3(0.0, r + 3.0, 0.0), 4.0, o.get("col", WHITE), power, int(o.get("group", 1)))

# ── 바깥 ──────────────────────────────────────────────────

# 멀리 보이는 네모난 냉각탑. 칸마다 지붕에 통풍구가 하나씩 솟고, 앞면 아래쪽은 바람을 들이는 살창이다. 지붕에는 난간을, 왼쪽 끝에는 오르는 계단을 둔다.
# x0~x1 은 앞면의 두 끝, top 은 지붕, foot 은 땅, z0 은 앞면, z1 은 뒷면의 깊이다. 멀리 있어 화면에서는 이것의 3분의 1 크기이므로 잔 부품은 굵게 짓는다.
func tower(x0: float, x1: float, top: float, foot: float, z0: float, z1: float, bays: int, tint: Color) -> void:
	var o: Dictionary = {"tint": tint, "takes": false}
	var dark: Dictionary = {"tint": tint * 0.16, "takes": false}
	var lit: Dictionary = {"tint": tint * 1.45, "takes": false}
	var w: float = (x1 - x0) / float(bays)
	var h: float = foot - top
	k.solid(Vector3(x0, top, z1), Vector3(x1, foot, z0), Kit.M.PLAIN, o, {"sides": "l"})
	k.card(z0)
	k.block(Vector3(x0 - 6.0, top - 6.0, z0), Vector3(x1 + 6.0, top + 9.0, z0 + 8.0), Kit.M.PLAIN, lit)      # 지붕의 테
	for i in bays:
		var a: float = x0 + w * float(i)
		k.block(Vector3(a + 12.0, top + h * 0.46, z0), Vector3(a + w - 12.0, foot - 36.0, z0 + 1.0), Kit.M.PLAIN, dark)
		var y: float = top + h * 0.46
		while y < foot - 40.0:
			k.put(Kit.S.BOX, Vector3(a + w * 0.5, y + 6.0, z0 + 8.0), Vector3(w * 0.5 - 12.0, 1.8, 9.0), Kit.M.PLAIN, {"tint": tint * 1.2, "rot": Vector3(38.0, 0.0, 0.0), "takes": false})
			y += 19.0
		k.block(Vector3(a - 5.0, top + 9.0, z0), Vector3(a + 5.0, foot, z0 + 12.0), Kit.M.PLAIN, o)
		for q in [0.36, 0.69]:      # 겉을 싼 판의 이음매
			k.block(Vector3(a + w * float(q) - 1.2, top + 9.0, z0), Vector3(a + w * float(q) + 1.2, top + h * 0.46, z0 + 0.6), Kit.M.PLAIN, dark)
	k.block(Vector3(x1 - 5.0, top + 9.0, z0), Vector3(x1 + 5.0, foot, z0 + 12.0), Kit.M.PLAIN, o)
	for y in [top - 36.0, top - 21.0]:
		k.bar(Kit.S.CYL, Vector3(x0, float(y), z0 + 3.0), Vector3(x1, float(y), z0 + 3.0), 1.5, 1.5, Kit.M.PLAIN, o)
	var n: int = int(roundf((x1 - x0) / 62.0))
	for i in n + 1:
		var x: float = lerpf(x0, x1, float(i) / float(n))
		k.bar(Kit.S.CYL, Vector3(x, top - 37.0, z0 + 3.0), Vector3(x, top, z0 + 3.0), 1.5, 1.5, Kit.M.PLAIN, o)
	k.uncard()
	# 꺾어 오르는 바깥 계단
	k.card(z0 - 40.0)
	var steps: int = 4
	for i in steps:
		var lo: float = foot - h * float(i) / float(steps)
		var hi: float = foot - h * float(i + 1) / float(steps)
		var from: float = x0 - (84.0 if i % 2 == 0 else 14.0)
		var to: float = x0 - (14.0 if i % 2 == 0 else 84.0)
		k.bar(Kit.S.BOX, Vector3(from, lo, z0 - 40.0), Vector3(to, hi, z0 - 40.0), 3.0, 16.0, Kit.M.PLAIN, lit)
		k.bar(Kit.S.BOX, Vector3(from, lo - 32.0, z0 - 24.0), Vector3(to, hi - 32.0, z0 - 24.0), 1.4, 1.4, Kit.M.PLAIN, o)
		k.block(Vector3(minf(to, to + 14.0 * signf(to - from)), hi - 2.0, z0 - 58.0), Vector3(maxf(to, to + 14.0 * signf(to - from)), hi + 2.0, z0 - 22.0), Kit.M.PLAIN, lit)
	for x in [x0 - 98.0, x0 - 2.0]:
		k.bar(Kit.S.BOX, Vector3(float(x), top - 30.0, z0 - 40.0), Vector3(float(x), foot, z0 - 40.0), 2.4, 2.4, Kit.M.PLAIN, o)
	k.uncard()
	for i in bays:      # 통풍구
		var c := Vector3(x0 + w * (float(i) + 0.5), top - 40.0, lerpf(z0, z1, 0.46))
		k.put(Kit.S.CONE, c, Vector3(w * 0.42, 42.0, w * 0.42), Kit.M.PLAIN, {"tint": tint * 1.15, "takes": false, "a": Vector4(w * 0.36, w * 0.42, 0.0, 0.0)})
		k.put(Kit.S.CYL, c + Vector3(0.0, -40.0, 0.0), Vector3(w * 0.375, 3.0, w * 0.375), Kit.M.PLAIN, {"tint": tint * 1.5, "takes": false})

# ── 등 ────────────────────────────────────────────────────

# 형광등 기구. 철판 등판에 관 두 줄이 나란하고 양 끝을 봉이 매단다. at 은 관의 가운데, half 는 관의 반 길이, dir 은 빛이 나가는 쪽, top 은 봉이 박힌 데의 높이다. power 가 0 이면 꺼진 등이다.
func batten(at: Vector3, half: float, power: float, dir: Vector3, top: float, o: Dictionary = {}) -> void:
	var d: Vector3 = dir.normalized()
	var v: Vector3 = d.cross(Vector3.RIGHT).normalized()
	var q := Basis(Vector3.RIGHT, v, d).get_rotation_quaternion()
	var tint: Color = o.get("tint", MACHINE * 1.5)
	k.card(at.z)
	k.put(Kit.S.BOX, at - d * 4.4, Vector3(half + 5.0, 5.0, 2.4), Kit.M.PAINT, {"quat": q, "tint": tint, "wear": 0.3, "r": 0.4})
	for s in [-1.0, 1.0]:
		k.put(Kit.S.BOX, at - d * 0.6 + Vector3.RIGHT * (half + 3.0) * float(s), Vector3(1.8, 4.6, 2.4), Kit.M.PAINT, {"quat": q, "tint": tint * 0.8, "wear": 0.4, "r": 0.4})
		var hx: float = at.x + (half - 9.0) * float(s)
		dull(Vector3(hx, top, at.z), Vector3(hx, (at - d * 5.0).y, at.z), 0.9)
		if power > 0.0:
			var keep: int = k.kind
			k.kind = Kit.LENS
			k.put(Kit.S.CYL, at + v * 2.4 * float(s), Vector3(1.3, half, 1.3), Kit.M.LAMP, {"rot": Vector3(0.0, 0.0, 90.0), "tint": TUBE, "b": Vector4(float(o.get("shine", 7.0)), 0.0, 0.0, 0.0)})
			k.kind = keep
		else:
			k.put(Kit.S.CYL, at + v * 2.4 * float(s), Vector3(1.3, half, 1.3), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.16, 0.17, 0.165), "takes": false})
	k.uncard()
	if power > 0.0:
		k.rect_light(at + d * 1.6, Vector3(half * 0.98, 0.0, 0.0), v * 3.4, d, o.get("col", WHITE), power, float(o.get("inner", 62.0)), float(o.get("outer", 88.0)), int(o.get("group", 1)))

# ── 바닥 아래 ─────────────────────────────────────────────

# 바닥 아래의 증기 통로. 겉을 싼 굵은 증기관과 가는 응축수관이 방의 이 끝에서 저 끝까지 지나고, 바닥의 분출구마다 가지가 하나씩 올라간다.
# lamp 는 등의 빛 묶음, fill 은 고인 빛의 묶음이다. fill 은 setting() 의 fog_lights 에 넣지 않는다.
# o: piers(바닥판을 받치는 기둥의 x 들), lamps([x, 세기]들), valves(본관의 밸브 x 들), thick(바닥판의 두께 66)
func undercroft(map: Dictionary, lamp: int, fill: int, o: Dictionary = {}) -> void:
	const WALL: float = -40.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 66.0))
	var deep: float = foot + 420.0
	var was: String = k.zone
	k.zone = "low"
	k.block(Vector3(-400.0, foot - 6.0, -90.0), Vector3(wide + 200.0, deep, WALL), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.72, "b": Vector4(178.0, 96.0, 1.0, 1.0), "wear": 0.5})
	for e in o.get("piers", []):
		var x: float = float(e)
		var c: Dictionary = {"tint": Parts.CONC * 0.84, "b": Vector4(1000.0, 400.0, 0.4, 0.6), "wear": 0.9, "r": 1.6}
		k.mass(Vector3(x - 17.0, foot, WALL), Vector3(x + 17.0, foot + 17.0, -2.0), {"sides": "lr"})
		k.block(Vector3(x - 17.0, foot, WALL), Vector3(x + 17.0, foot + 17.0, -2.0), Kit.M.CONCRETE, c)
		k.close()
		k.block(Vector3(x - 17.0, foot + 17.0, WALL), Vector3(x + 17.0, deep, -36.0), Kit.M.CONCRETE, c)
		k.mark(Kit.K.RUN, Vector3(x, foot + 64.0, -36.0), Vector2(14.0, 44.0), Kit.F.WALL, Color(0.075, 0.070, 0.060), 0.8, Vector4(6.0, 0.4, 0.0, 0.0))
	# 겉을 싼 증기관. 두 뼘마다 띠를 둘렀다. 응축수관은 그 아래에 있다
	var y: float = foot + 58.0
	const R: float = 11.0
	const Z: float = -20.0
	var d := RandomNumberGenerator.new()
	d.seed = 77
	k.card(Z + 7.0)
	k.bar(Kit.S.CYL, Vector3(-400.0, y, Z), Vector3(wide + 200.0, y, Z), R, R, Kit.M.GALV, {"tint": SHEET * 0.62, "r": 0.2, "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	var bx: float = -396.0
	while bx < wide + 200.0:
		rod(Vector3(bx - 1.6, y, Z), Vector3(bx + 1.6, y, Z), R + 0.9, SHEET * 0.40, Kit.M.GALV)
		bx += d.randf_range(34.0, 58.0)
	for e in o.get("valves", []):
		var vx: float = float(e)
		for s in [-1.0, 1.0]:
			rod(Vector3(vx + 13.0 * float(s) - 2.0, y, Z), Vector3(vx + 13.0 * float(s) + 2.0, y, Z), R + 4.5, MACHINE * 1.4)
		k.put(Kit.S.BALL, Vector3(vx, y, Z), Vector3(12.0, 12.5, 12.0), Kit.M.PAINT, {"tint": MACHINE * 1.5, "wear": 0.5, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
		post(vx, y - 24.0, y - 8.0, Z, 2.2, MACHINE * 1.5)
		k.put(Kit.S.TUBE, Vector3(vx, y - 25.0, Z), Vector3(11.0, 1.5, 11.0), Kit.M.PAINT, {"tint": Color(0.14, 0.050, 0.036), "wear": 0.5, "a": Vector4(2.2, 0.0, 0.0, 0.0)})
		bar(Vector3(vx - 9.6, y - 25.0, Z), Vector3(vx + 9.6, y - 25.0, Z), 1.0, 1.0, Color(0.14, 0.050, 0.036))
	k.uncard()
	k.card(-22.0)
	rod(Vector3(-400.0, y + 30.0, -26.0), Vector3(wide + 200.0, y + 30.0, -26.0), 3.4, MACHINE * 1.2)
	bx = -372.0
	while bx < wide + 200.0:      # 벽에 박은 팔이 두 관을 함께 받친다
		p.plate(Vector3(bx - 2.2, y + R - 1.0, WALL), Vector3(bx + 2.2, y + R + 2.6, Z + 6.0), DEEP * 1.6, 0.5)
		p.plate(Vector3(bx - 2.2, y + R + 2.0, WALL), Vector3(bx + 2.2, y + 36.0, WALL + 3.0), DEEP * 1.6, 0.5)
		p.plate(Vector3(bx - 2.2, y + 33.4, WALL), Vector3(bx + 2.2, y + 36.0, -20.0), DEEP * 1.6, 0.5)
		bx += d.randf_range(128.0, 176.0)
	k.uncard()
	# 분출구로 올라가는 가지. 바닥판에 닿는 데에 깃이 있고, 여닫는 밸브가 하나씩 달렸다
	k.card(-14.0)
	for e in map.get("steam_vents", []):
		var x: float = float((e as Dictionary)["x"])
		rod(Vector3(x - 15.0, y, -18.0), Vector3(x + 15.0, y, -18.0), R + 1.8, MACHINE * 1.4)
		post(x, foot - 2.0, y - 6.0, -16.0, 5.6, MACHINE * 1.5)
		post(x, foot, foot + 4.0, -16.0, 9.5, MACHINE * 1.2)
		post(x, foot + 23.0, foot + 33.0, -16.0, 8.4, MACHINE * 1.8)
		rod(Vector3(x, foot + 28.0, -14.0), Vector3(x, foot + 28.0, -3.0), 1.5, MACHINE * 1.6)
		k.put(Kit.S.TUBE, Vector3(x, foot + 28.0, -3.0), Vector3(8.2, 1.2, 8.2), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.14, 0.050, 0.036), "wear": 0.5, "a": Vector4(1.9, 0.0, 0.0, 0.0)})
		for t in [0.0, 60.0, 120.0]:
			k.put(Kit.S.BOX, Vector3(x, foot + 28.0, -3.0), Vector3(7.4, 0.8, 0.7), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, float(t)), "tint": Color(0.14, 0.050, 0.036), "wear": 0.5})
	k.uncard()
	for e in o.get("lamps", []):
		p.tube(Vector3(float(e[0]), foot + 4.6, -9.0), 19.0, float(e[1]), lamp, WHITE)
	# 고인 빛. 등과 등 사이에서도 관이 이어져 보이게 한다
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * float(i), foot + 18.0, 64.0), Vector3(146.7, 0.0, 0.0), Vector3(0.0, 9.4, 3.5), Vector3(0.0, 0.35, -0.94), WHITE, 0.36, 46.0, 64.0, fill)
	k.zone = was

# 바닥 아래의 배수로. 찬 관과 통에 맺혀 떨어진 물이 모여 흐르는 낮은 도랑이다. 굵은 본관이 콘크리트 안장에 얹혀 방의 이 끝에서 저 끝까지 지나고, 구역마다 관의 빛깔이 바뀐다.
# 도랑의 바닥이 고르지 않아 어떤 칸은 말라 있고 어떤 칸은 물이 고여 있다. 받침 사이마다 모습이 달라서 같은 그림이 이어지지 않는다.
# o: piers(바닥판을 받치는 기둥의 x 들), lamps([x, 세기]들), wet(물이 고인 [왼쪽, 오른쪽]들. 두 끝은 기둥에 맞춘다), tints([오른쪽 끝의 x, 색]들. 왼쪽부터), drains(바닥의 배수구에서 내려온 관의 x 들), thick(66)
func culvert(map: Dictionary, lamp: int, fill: int, o: Dictionary = {}) -> void:
	const WALL: float = -124.0
	const Z: float = -74.0      # 본관의 깊이와 반지름
	const R: float = 18.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 66.0))
	var bed: float = foot + 116.0
	var level: float = bed - 26.0
	var was: String = k.zone
	var from: int = k._p.size()
	k.zone = "low"
	k.block(Vector3(-400.0, foot - 6.0, WALL - 26.0), Vector3(wide + 200.0, foot + 420.0, WALL), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.70, "b": Vector4(206.0, 96.0, 1.0, 1.0), "wear": 0.5, "seed": 91})
	k.solid(Vector3(-400.0, bed, WALL), Vector3(wide + 200.0, foot + 420.0, 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.44, "b": Vector4(260.0, 400.0, 0.4, 0.0), "wear": 0.8, "seed": 92}, {"sides": "t"})
	for e in o.get("piers", []):
		var x: float = float(e)
		k.solid(Vector3(x - 19.0, foot, WALL), Vector3(x + 19.0, bed - SOLE, -6.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.80, "b": Vector4(1000.0, 400.0, 0.6, 0.8), "wear": 0.9, "r": 1.6, "seed": 93}, {"sides": "lr"})
		k.mark(Kit.K.RUN, Vector3(x + 4.0, foot + 48.0, -6.0), Vector2(13.0, 46.0), Kit.F.WALL, Color(0.060, 0.062, 0.054), 0.8, Vector4(6.0, 0.4, 0.0, 0.0))
	# 고인 물. 기둥과 기둥 사이에 낮은 턱을 두어 가둔다. 물이 턱에 가려 앞에서 잘린 단면으로 보이지 않는다
	for e in o.get("wet", []):
		var a: float = float((e as Array)[0])
		var b: float = float((e as Array)[1])
		_open(Vector3(a, level, WALL), Vector3(b, level + 3.0, -9.0), {"sides": "t"})
		k.block(Vector3(a, level, WALL), Vector3(b, level + 3.0, -9.0), Kit.M.WATER, {"tint": Color(0.012, 0.018, 0.016), "takes": true, "b": Vector4(float(o.get("ripple", 0.22)), 0.0, 0.0, 0.46), "seed": 94})
		_shut()
		k.solid(Vector3(a, level - 7.0, -10.0), Vector3(b, foot + 420.0, 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.50, "b": Vector4(260.0, 400.0, 1.0, 0.6), "wear": 0.8, "r": 1.4, "seed": 95}, {"sides": "t"})
		k.mark(Kit.K.TIDE, Vector3((a + b) * 0.5, level - 13.0, WALL), Vector2((b - a) * 0.5, 15.0), Kit.F.WALL, Color(0.17, 0.165, 0.135), 0.6)
	# 본관. 구역이 바뀌는 자리의 플랜지에서 빛깔이 바뀐다
	var y: float = foot + 54.0
	var d := RandomNumberGenerator.new()
	d.seed = 83
	k.card(Z + 11.0)
	var a_: float = -400.0
	for e in o.get("tints", [[wide + 200.0, COLD_TINT]]):
		var b_: float = float((e as Array)[0])
		var tint: Color = ((e as Array)[1] as Color) * 0.62
		rod(Vector3(a_, y, Z), Vector3(b_, y, Z), R, tint, Kit.M.PAINT, {"wear": 0.5, "b": Vector4(0.9, 0.0, 0.0, 0.6)})
		var x: float = a_ + 60.0
		while x < b_:
			for s in [-1.7, 1.7]:
				collar(Vector3(x + float(s), y, Z), R, Vector3.RIGHT, tint * 0.86, 10 if float(s) > 0.0 else 0)
			x += d.randf_range(170.0, 262.0)
		a_ = b_
	var sx: float = -330.0
	while sx < wide + 160.0:      # 콘크리트 안장과 띠쇠
		k.block(Vector3(sx - 8.0, y + R * 0.40, Z - 17.0), Vector3(sx + 8.0, bed - SOLE, Z + 17.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.46, "r": 1.4, "wear": 0.8, "b": Vector4(1000.0, 400.0, 0.9, 0.8)})
		rod(Vector3(sx - 2.6, y, Z), Vector3(sx + 2.6, y, Z), R + 1.0, DEEP * 1.3)
		sx += d.randf_range(188.0, 330.0)
	k.uncard()
	# 벽을 따라가는 가는 관
	rod(Vector3(-400.0, foot + 7.0, WALL + 9.0), Vector3(wide + 200.0, foot + 7.0, WALL + 9.0), 4.2, MACHINE * 1.3)
	# 분출구로 올라가는 가지와 손잡이
	k.card(Z + 13.0)
	for e in map.get("steam_vents", []):
		var x: float = float((e as Dictionary)["x"])
		rod(Vector3(x - 13.0, y, Z), Vector3(x + 13.0, y, Z), R + 2.2, MACHINE * 1.4)
		post(x, foot - 2.0, y - R + 2.0, Z, 5.6, MACHINE * 1.5)
		post(x, foot, foot + 4.0, Z, 9.5, MACHINE * 1.2)
		k.put(Kit.S.TUBE, Vector3(x, y, Z + R + 4.0), Vector3(8.6, 1.2, 8.6), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.13, 0.052, 0.038), "wear": 0.5, "a": Vector4(1.9, 0.0, 0.0, 0.0)})
		for t in [0.0, 60.0, 120.0]:
			k.put(Kit.S.BOX, Vector3(x, y, Z + R + 4.0), Vector3(7.8, 0.8, 0.7), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, float(t)), "tint": Color(0.13, 0.052, 0.038), "wear": 0.5})
	k.uncard()
	# 바닥의 배수구에서 내려온 관
	for e in o.get("drains", []):
		var x: float = float(e)
		var long_: float = d.randf_range(26.0, 48.0)
		post(x, foot - 2.0, foot + long_, -34.0, 6.4, MACHINE * 1.5)
		post(x, foot + long_ - 5.0, foot + long_, -34.0, 7.8, MACHINE * 1.2)
		k.mark(Kit.K.POOL, Vector3(x + 4.0, bed, -40.0), Vector2(38.0, 17.0), Kit.F.TOP, Color.BLACK, 0.9)
	# 등은 관의 앞쪽 위에 달려 관과 벽을 함께 비춘다. 물이 고인 칸의 등은 벽에 낮게 달려 관 뒤에 숨고, 물에 비친 긴 줄로만 보인다
	for e in o.get("lamps", []):
		var x: float = float(e[0])
		if o.get("wet", []).any(func(q: Array) -> bool: return x > float(q[0]) and x < float(q[1])):
			k.card(WALL + 5.0)
			p.plate(Vector3(x - 46.0, foot + 62.0, WALL), Vector3(x + 46.0, foot + 66.0, WALL + 8.0), MACHINE * 1.4, 0.4)
			var keep: int = k.kind
			k.kind = Kit.LENS
			rod(Vector3(x - 43.0, foot + 68.4, WALL + 5.0), Vector3(x + 43.0, foot + 68.4, WALL + 5.0), 1.6, TUBE, Kit.M.LAMP, {"b": Vector4(float(e[1]) * 0.0032, 0.0, 0.0, 0.0)})
			k.kind = keep
			k.uncard()
			k.rect_light(Vector3(x, foot + 70.0, WALL + 6.0), Vector3(43.0, 0.0, 0.0), Vector3(0.0, 1.0, 1.6), Vector3(0.0, 0.62, 0.78), WHITE, float(e[1]), 76.0, 89.0, lamp)
			p.tube(Vector3(x + 90.0, foot + 4.6, -30.0), 15.0, float(e[1]) * 0.55, lamp, WHITE)
		else:
			p.tube(Vector3(x, foot + 4.6, -30.0), 19.0, float(e[1]), lamp, WHITE)
	# 고인 빛. 등과 등 사이에서도 관이 이어져 보이게 한다
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * (float(i) + 0.5), foot + 30.0, 200.0), Vector3(146.0, 0.0, 0.0), Vector3(0.0, 24.0, 20.0), Vector3(0.0, 0.10, -0.99), WHITE, float(o.get("dim", 0.30)), 60.0, 86.0, fill)
	settle(from)
	k.zone = was

# 바닥 아래의 집수 구덩이. 하늘로 뚫린 스택에 들이친 빗물이 바닥의 그레이팅을 지나 여기 모였다가 배수관으로 빠진다. 세 토막의 모습이 모두 다르다.
#   왼쪽    되돌아오는 공기를 나르는 둥근 덕트가 바닥판에 매달린 마른 틈
#   가운데  깊은 구덩이. 위의 빛이 그레이팅의 살 사이로 떨어져 물이 고인 바닥에 닿는다
#   오른쪽  구덩이의 벽에서 나온 배수관이 조금씩 낮아지며 방의 끝까지 간다
# pit 은 구덩이의 [왼쪽 x, 오른쪽 x, 뒷벽의 z] 다. lamp 는 등의 빛 묶음, fill 은 고인 빛의 묶음이다. fill 은 setting() 의 fog_lights 에 넣지 않는다.
# o: piers(바닥판을 받치는 기둥의 x 들. 구덩이의 두 벽은 저절로 선다), lamps([x, 세기]들), pools(구덩이에 고인 물. [x, z, 반 너비, 반 깊이]들), level(구덩이의 바닥이 내려간 깊이 250), valves(배수관의 밸브 x 들), thick(66)
func sump(map: Dictionary, lamp: int, fill: int, pit: Array, o: Dictionary = {}) -> void:
	const WALL: float = -124.0
	const Z: float = -74.0
	var wide: float = (map["world_size"] as Vector2).x
	var gy: float = MapData.ground_y(map)
	var foot: float = gy + float(o.get("thick", 66.0))
	var bed: float = foot + 106.0
	var level: float = gy + float(o.get("level", 250.0))
	var end: float = foot + 420.0
	var a: float = float(pit[0])
	var b: float = float(pit[1])
	var was: String = k.zone
	var from: int = k._p.size()
	k.zone = "low"
	var dry: Dictionary = {"tint": Parts.CONC * 0.70, "b": Vector4(206.0, 96.0, 1.0, 1.0), "wear": 0.5, "seed": 91}
	var slab: Dictionary = {"tint": Parts.CONC * 0.44, "b": Vector4(260.0, 400.0, 0.4, 0.0), "wear": 0.8, "seed": 92}
	for e in [[-400.0, a - 34.0], [b + 34.0, wide + 200.0]]:
		k.block(Vector3(float(e[0]), foot - 6.0, WALL - 26.0), Vector3(float(e[1]), end, WALL), Kit.M.CONCRETE, dry)
		k.solid(Vector3(float(e[0]), bed, WALL), Vector3(float(e[1]), end, 5.0), Kit.M.CONCRETE, slab, {"sides": "t"})
	var post_: Dictionary = {"tint": Parts.CONC * 0.80, "b": Vector4(1000.0, 400.0, 0.6, 0.8), "wear": 0.9, "r": 1.6, "seed": 93}
	for e in o.get("piers", []):
		var x: float = float(e)
		k.solid(Vector3(x - 19.0, foot, WALL), Vector3(x + 19.0, bed - SOLE, -6.0), Kit.M.CONCRETE, post_, {"sides": "lr"})
		k.mark(Kit.K.RUN, Vector3(x + 4.0, foot + 48.0, -6.0), Vector2(13.0, 46.0), Kit.F.WALL, Color(0.060, 0.062, 0.054), 0.8, Vector4(6.0, 0.4, 0.0, 0.0))
	# 구덩이. 두 옆벽은 바닥판을 받치는 벽이기도 하다. 앞면은 틈의 바닥과 나란히 맞춘다. 들여놓으면 바닥의 끝면이 드러나고, 그 면이 벽의 옆면과 맞물려 둘 다 잘게 나뉜다.
	# 틈 쪽을 보는 면은 틈의 바닥 위까지만 따로 세운다. 구덩이만큼 깊고 높은 면 하나로 구우면 두 바닥과 두 벽이 돌아가며 서로를 가린다
	for e in [[a - 34.0, a, "r", a - 34.0, "l"], [b, b + 34.0, "l", b + 34.0, "r"]]:
		k.solid(Vector3(float(e[0]), foot, float(pit[2])), Vector3(float(e[1]), end, 5.0), Kit.M.CONCRETE, post_, {"sides": e[2]})
		k.solid(Vector3(float(e[3]) - 0.5, foot, WALL), Vector3(float(e[3]) + 0.5, bed - SOLE, 4.6), Kit.M.CONCRETE, post_, {"sides": e[4]})
	k.block(Vector3(a - 34.0, foot - 6.0, float(pit[2]) - 26.0), Vector3(b + 34.0, end, float(pit[2])), Kit.M.CONCRETE, dry.merged({"tint": Parts.CONC * 0.60}, true))
	# 구덩이의 바닥은 늘 젖어 있고 낮은 데에는 물이 고여 있다. 위에서 든 빛은 물이 없는 데에만 맺힌다
	k.solid(Vector3(a, level, float(pit[2])), Vector3(b, level + 40.0, 5.0), Kit.M.FLOOR, {"tint": Parts.CONC * float(o.get("tint", 0.50)), "b": Vector4(1000.0, 0.72, 0.0, 0.0), "wear": 0.6, "seed": 94}, {"sides": "t"})
	for e in o.get("pools", []):
		k.mark(Kit.K.POOL, Vector3(float(e[0]), level, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0)
	for x in [a - 17.0, b + 17.0]:
		k.mark(Kit.K.TIDE, Vector3(float(x), level - 20.0, 5.0), Vector2(17.0, 26.0), Kit.F.WALL, Color(0.17, 0.165, 0.135), 0.6)
	k.mark(Kit.K.TIDE, Vector3((a + b) * 0.5, level - 14.0, float(pit[2])), Vector2((b - a) * 0.5, 18.0), Kit.F.WALL, Color(0.17, 0.165, 0.135), 0.6)
	# 왼쪽의 둥근 덕트
	duct([Vector3(-400.0, foot + 50.0, Z), Vector3(a - 34.0, foot + 50.0, Z)], 34.0, {"hang": o.get("hang", []), "top": foot + SOLE, "wall": true, "tint": SHEET * 0.50})
	# 오른쪽의 배수관. 물이 저절로 흐르도록 조금씩 낮아진다
	const R: float = 20.0
	const FALL: float = 0.016
	var y0: float = foot + 34.0
	var d := RandomNumberGenerator.new()
	d.seed = 89
	var tint: Color = MACHINE * 1.15
	var x: float = b + 118.0
	while x < wide + 160.0:      # 콘크리트 받침. 관이 낮아지는 만큼 낮다
		var y: float = y0 + (x - b - 30.0) * FALL
		k.solid(Vector3(x - 9.0, y + R * 0.40, Z - 18.0), Vector3(x + 9.0, bed - SOLE, Z + 18.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.46, "r": 1.4, "wear": 0.8, "b": Vector4(1000.0, 400.0, 0.9, 0.8)}, {"sides": "lr"})
		x += d.randf_range(220.0, 360.0)
	k.card(Z + 19.0)
	rod(Vector3(b + 30.0, y0, Z), Vector3(wide + 200.0, y0 + (wide + 170.0 - b) * FALL, Z), R, tint, Kit.M.PAINT, {"wear": 0.6, "b": Vector4(0.9, 0.0, 0.0, 0.6)})
	x = b + 36.0
	while x < wide + 200.0:
		for s in [-1.7, 1.7]:
			collar(Vector3(x + float(s), y0 + (x - b - 30.0) * FALL, Z), R, Vector3.RIGHT, tint * 0.86, 10 if float(s) > 0.0 else 0)
		x += d.randf_range(190.0, 300.0)
	k.uncard()
	for e in o.get("valves", []):
		hand_valve(Vector3(float(e), y0 + (float(e) - b - 30.0) * FALL, Z), R, Vector3.RIGHT, {"tint": tint, "turn": 20.0})
	# 분출구에 김을 보내는 가는 관. 바닥판 밑을 따라 방의 이 끝에서 저 끝까지 가고, 분출구마다 가지가 하나씩 올라간다
	const STEAM: float = -30.0
	k.card(STEAM + 6.0)
	rod(Vector3(-400.0, foot + 13.0, STEAM), Vector3(wide + 200.0, foot + 13.0, STEAM), 5.6, SHEET * 0.42, Kit.M.GALV)
	for e in map.get("steam_vents", []):
		var vx: float = float((e as Dictionary)["x"])
		rod(Vector3(vx - 8.0, foot + 13.0, STEAM), Vector3(vx + 8.0, foot + 13.0, STEAM), 7.6, MACHINE * 1.4)
		post(vx, foot - 2.0, foot + 12.0, STEAM, 5.0, MACHINE * 1.5)
		post(vx, foot, foot + 3.4, STEAM, 9.0, MACHINE * 1.2)
	x = -360.0
	while x < wide + 180.0:
		rod(Vector3(x - 1.4, foot + 13.0, STEAM), Vector3(x + 1.4, foot + 13.0, STEAM), 6.8, DEEP * 1.4)
		dull(Vector3(x, foot, STEAM), Vector3(x, foot + 8.0, STEAM), 1.0)
		x += d.randf_range(110.0, 170.0)
	k.uncard()
	for e in o.get("lamps", []):
		p.tube(Vector3(float(e[0]), foot + 4.6, -16.0), 19.0, float(e[1]), lamp, WHITE)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * (float(i) + 0.5), foot + 30.0, 200.0), Vector3(146.0, 0.0, 0.0), Vector3(0.0, 24.0, 20.0), Vector3(0.0, 0.10, -0.99), WHITE, float(o.get("dim", 0.30)), 60.0, 86.0, fill)
	settle(from)
	k.zone = was

# 바닥 아래의 물탱크실. 둥근 탱크들이 아래층 바닥에 묻혀 있고 위가 트여 있어서, 내려다보면 어두운 바닥에 물이 원반으로 고여 있다. 등은 탱크보다 뒤의 바닥판 밑에 달려 있어
# 바로 보이지 않고, 물에 비친 흰 줄로만 보인다. 그 뒤의 벽도 물에 비치기만 한다.
# o: tanks([x, z, 반지름, 테에서 수면까지]들), lids(뚜껑을 덮은 탱크 [x, z, 반지름]들), pumps(탱크의 물을 빨아올리는 관 [x, z, 반지름]들), drains(위층의 배수구에서 떨어지는 물줄기 [x, z, 닿는 수면]들),
#    piers(바닥판을 받치는 기둥의 x 들), lamps([x, 세기]들), drop(바닥판 밑에서 아래층 바닥까지 92), thick(66)
func tank_room(map: Dictionary, lamp: int, fill_: int, o: Dictionary = {}) -> void:
	const WALL: float = -560.0
	const FRONT: float = 5.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 66.0))
	var bed: float = foot + float(o.get("drop", 92.0))
	var end: float = foot + 420.0
	var was: String = k.zone
	k.zone = "low"
	k.unseen()
	k.block(Vector3(-400.0, foot - 6.0, WALL - 26.0), Vector3(wide + 200.0, end, WALL), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.80, "b": Vector4(206.0, 96.0, 1.0, 1.0), "wear": 0.5, "seed": 91})
	k.unfold()
	# 아래층의 바닥. 탱크가 묻힌 칸마다 둥근 구멍을 낸다
	var skin_: Dictionary = {"tint": Parts.CONC * 0.62, "b": Vector4(260.0, 0.46, 0.0, 0.0), "wear": 0.8, "r": 0.0, "seed": 92}
	var tanks: Array = (o.get("tanks", []) as Array).duplicate()
	tanks.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	const T: float = 5.0
	k.mass(Vector3(-400.0, bed, WALL), Vector3(wide + 200.0, bed + 40.0, FRONT), {"sides": "t", "hollow": true, "tol": 6.0})      # 구멍의 테까지 바닥으로 친다
	var x0: float = -400.0
	for e in tanks + [[INF, 0.0, 0.0, 0.0]]:
		var x: float = float(e[0])
		var r: float = float(e[2])
		var to: float = minf(x - r - 12.0, wide + 200.0)
		k.block(Vector3(x0, bed, WALL), Vector3(to, bed + T, FRONT), Kit.M.FLOOR, skin_)
		k.block(Vector3(x0, bed + T - 1.0, FRONT - 20.0), Vector3(minf(x + r + 12.0, wide + 200.0), end, FRONT), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.42, "b": Vector4(260.0, 400.0, 0.8, 0.6), "wear": 0.8, "seed": 93})
		if x == INF:
			break
		x0 = x + r + 12.0
		var mid: float = (WALL + FRONT) * 0.5
		k.put(Kit.S.HOLED, Vector3(x, bed + T * 0.5, mid), Vector3(r + 12.0, (FRONT - WALL) * 0.5, T * 0.5), Kit.M.FLOOR, skin_.merged({"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(0.0, float(e[1]) - mid, r, 0.0)}))
		k.put(Kit.S.TUBE, Vector3(x, bed - 1.4, float(e[1])), Vector3(r + 7.0, 1.6, r + 7.0), Kit.M.PAINT, {"tint": MACHINE * 1.5, "wear": 0.6, "r": 0.4, "a": Vector4(8.0, 0.0, 0.0, 0.0)})      # 구멍의 테
	k.close()
	for e in tanks:
		var x: float = float(e[0])
		var z: float = float(e[1])
		var r: float = float(e[2])
		var level: float = bed + float(e[3])
		k.ring(x, z, r, bed + 1.0, level + 3.0, false)
		k.put(Kit.S.TUBE, Vector3(x, bed + 40.0, z), Vector3(r + 6.0, 38.0, r + 6.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.60, "wear": 0.8, "r": 0.0, "a": Vector4(6.0, 0.0, 0.0, 0.0), "b": Vector4(1000.0, 400.0, 1.0, 1.0), "seed": 94})
		k.unfold()
		k.zone = "surf"
		k.solid(Vector3(x - r - 2.0, level, z - r - 2.0), Vector3(x + r + 2.0, level + 3.0, z + r + 2.0), Kit.M.WATER, {"shape": Kit.S.CYL, "tint": Color(0.010, 0.015, 0.014), "takes": true, "b": Vector4(0.42, 0.0, 0.0, 0.52)}, {"sides": "t"})
		k.zone = "low"
	for e in o.get("lids", []):
		var x: float = float(e[0])
		var z: float = float(e[1])
		var r: float = float(e[2])
		_open(Vector3(x - r - 5.0, bed - 7.0, z - r - 5.0), Vector3(x + r + 5.0, bed, z + r + 5.0), {"sides": "t", "tol": 8.0})
		post(x, bed - 3.0, bed, z, r + 5.0, MACHINE * 1.3)
		post(x, bed - 5.0, bed - 2.0, z, r, MACHINE * 1.6)
		for t in [-0.5, 0.0, 0.5]:
			k.block(Vector3(x - r * 0.84, bed - 7.0, z + r * float(t) - 1.4), Vector3(x + r * 0.84, bed - 4.0, z + r * float(t) + 1.4), Kit.M.PAINT, {"tint": MACHINE * 1.7, "wear": 0.5})
		_shut()
	for e in o.get("piers", []):
		var x: float = float(e)
		k.solid(Vector3(x - 19.0, foot, -70.0), Vector3(x + 19.0, bed - SOLE, -6.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.80, "b": Vector4(1000.0, 400.0, 0.6, 0.8), "wear": 0.9, "r": 1.6, "seed": 95}, {"sides": "lr"})
		k.mark(Kit.K.RUN, Vector3(x + 4.0, foot + 44.0, -6.0), Vector2(13.0, 44.0), Kit.F.WALL, Color(0.060, 0.062, 0.054), 0.8, Vector4(6.0, 0.4, 0.0, 0.0))
	for e in o.get("pumps", []):      # 물을 빨아올리는 관. 바닥판을 지나 위층으로 간다
		var at := Vector2(float(e[0]), float(e[1]))
		var r: float = float(e[2])
		k.card(at.y)
		post(at.x, foot, bed + 60.0, at.y, r, MACHINE * 1.3)
		for q in [-1.6, 1.6]:
			collar(Vector3(at.x, foot + 30.0 + float(q), at.y), r, Vector3.UP, MACHINE * 1.1, 8 if float(q) > 0.0 else 0)
		post(at.x, foot, foot + 5.0, at.y, r * 1.6, MACHINE * 1.1)
		k.uncard()
	for e in o.get("drains", []):      # 위층의 배수구에서 나온 짧은 관과 거기서 떨어지는 물줄기
		var at := Vector3(float(e[0]), foot + 20.0, float(e[1]))
		k.card(at.z)
		post(at.x, foot, at.y, at.z, 5.0, MACHINE * 1.5)
		post(at.x, at.y - 4.0, at.y, at.z, 6.4, MACHINE * 1.2)
		k.zone = "fall"
		k.bar(Kit.S.CYL, Vector3(at.x, at.y - 2.0, at.z), Vector3(at.x, bed + float(e[2]) + 1.0, at.z), 2.0, 1.2, Kit.M.WATER, {"tint": Color(0.10, 0.10, 0.10), "takes": false, "b": Vector4(0.7, 1.0, 1.0, 0.0)})
		k.zone = "low"
		k.uncard()
	for e in o.get("lamps", []):
		var at := Vector3(float(e[0]), foot + 7.0, float(e[2]) if (e as Array).size() > 2 else -400.0)
		batten(at, 26.0, float(e[1]), Vector3(0.0, 1.0, 0.0), foot + SOLE, {"group": lamp, "shine": 4.5})
	# 고인 빛. 등과 등 사이에서도 바닥이 이어져 보이게 한다
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * (float(i) + 0.5), foot + 30.0, 200.0), Vector3(146.0, 0.0, 0.0), Vector3(0.0, 24.0, 20.0), Vector3(0.0, 0.24, -0.97), WHITE, float(o.get("dim", 0.30)), 60.0, 86.0, fill_)
	k.zone = was

# 바닥 아래의 물길. 코일마다 받은 물이 배수관으로 내려와 쏟아지고, 한 줄기로 모여 오른쪽으로 흐른다. 등은 바닥판 뒤에 숨어 있어 물 위에 부서진 긴 줄로만 보인다.
# lamp 는 등의 빛 묶음, fill_ 은 고인 빛의 묶음이다.
# o: piers(바닥판을 받치는 기둥의 x 들), lamps([x, 세기, z, 반 길이]들), spouts([x, 관의 반지름]들. 물이 쏟아지는 관), dry(물이 마른 관의 x 들), level(바닥에서 수면까지 13), flow(0.9), drop(92), thick(66), dim(0.9), shine(등이 물에 비치는 밝기 1)
func gutter(map: Dictionary, lamp: int, fill_: int, o: Dictionary = {}) -> void:
	const WALL: float = -560.0
	const FRONT: float = 5.0
	const BACK_: float = -268.0      # 물길의 뒤 턱과 앞 턱
	const NEAR: float = -44.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 66.0))
	var bed: float = foot + float(o.get("drop", 92.0))
	var level: float = bed + float(o.get("level", 13.0))
	var end: float = foot + 420.0
	var was: String = k.zone
	k.zone = "low"
	k.unseen()
	k.block(Vector3(-400.0, foot - 6.0, WALL - 26.0), Vector3(wide + 200.0, end, WALL), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.80, "b": Vector4(206.0, 96.0, 1.0, 1.0), "wear": 0.5, "seed": 91})
	k.unfold()
	var skin_: Dictionary = {"tint": Parts.CONC * 0.62, "b": Vector4(260.0, 0.46, 0.0, 0.0), "wear": 0.8, "r": 1.4, "seed": 92}
	k.solid(Vector3(-400.0, bed, WALL), Vector3(wide + 200.0, end, BACK_), Kit.M.FLOOR, skin_, {"sides": "t"})
	k.solid(Vector3(-400.0, bed, NEAR), Vector3(wide + 200.0, end, FRONT), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.50, "b": Vector4(260.0, 400.0, 0.9, 0.7), "wear": 0.8, "r": 1.6, "seed": 93}, {"sides": "t"})
	k.mark(Kit.K.TIDE, Vector3(wide * 0.5, bed + 7.0, BACK_), Vector2(wide * 0.5 + 300.0, 9.0), Kit.F.WALL, Color(0.20, 0.20, 0.17), 0.7)
	k.zone = "wave"
	k.solid(Vector3(-400.0, level, BACK_ + 0.5), Vector3(wide + 200.0, level + 3.0, NEAR - 0.5), Kit.M.WATER, {"tint": Color(0.010, 0.015, 0.014), "takes": true, "b": Vector4(float(o.get("flow", 0.9)), 0.16, 0.0, 0.42)}, {"sides": "t"})
	k.zone = "low"
	for e in o.get("spouts", []):      # 받이에서 내려온 관. 물이 쏟아지고 떨어진 자리에 거품이 인다
		var x: float = float(e[0])
		var r: float = float(e[1])
		var z: float = float(e[2]) if (e as Array).size() > 2 else -150.0
		k.card(z + r * 0.6)
		post(x, foot, foot + 44.0, z, r, MACHINE * 1.5)
		post(x, foot + 38.0, foot + 44.0, z, r + 2.0, MACHINE * 1.2)
		post(x, foot, foot + 5.0, z, r * 1.5, MACHINE * 1.1)
		k.uncard()
		k.zone = "fall"
		k.card(z + r * 0.6 + 1.0)
		k.bar(Kit.S.CYL, Vector3(x, foot + 42.0, z), Vector3(x, level + 1.0, z), r * 0.74, r * 0.74, Kit.M.WATER, {"tint": Color(0.10, 0.10, 0.10), "takes": false, "b": Vector4(0.7, 1.0, 1.0, 0.0)})
		k.uncard()
		k.zone = "wave"
		k.mark(Kit.K.FOAM, Vector3(x + r * 0.5, level, z + 4.0), Vector2(r * 3.2, r * 2.0), Kit.F.TOP, WHITE * 2.2, 1.0, Vector4(8.0, 0.0, 0.0, 0.0))
		k.zone = "low"
	for e in o.get("dry", []):
		k.card(-126.0)
		post(float(e), foot, foot + 30.0, -130.0, 8.0, MACHINE * 1.4)
		post(float(e), foot + 26.0, foot + 30.0, -130.0, 9.6, MACHINE * 1.1)
		k.uncard()
	for e in o.get("piers", []):
		var x: float = float(e)
		k.solid(Vector3(x - 19.0, foot, -40.0), Vector3(x + 19.0, bed - SOLE, -6.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.80, "b": Vector4(1000.0, 400.0, 0.6, 0.8), "wear": 0.9, "r": 1.6, "seed": 95}, {"sides": "lr"})
		k.mark(Kit.K.RUN, Vector3(x + 4.0, foot + 44.0, -6.0), Vector2(13.0, 44.0), Kit.F.WALL, Color(0.060, 0.062, 0.054), 0.8, Vector4(6.0, 0.4, 0.0, 0.0))
		k.solid(Vector3(x - 19.0, foot, BACK_ - 44.0), Vector3(x + 19.0, bed - SOLE, BACK_ - 10.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.70, "b": Vector4(1000.0, 400.0, 0.6, 0.8), "wear": 0.9, "r": 1.6, "seed": 96}, {"sides": "lr"})
	for e in o.get("lamps", []):
		batten(Vector3(float(e[0]), foot + 7.0, float(e[2])), float(e[3]), float(e[1]), Vector3(0.0, 1.0, 0.0), foot + SOLE, {"group": lamp, "shine": float(o.get("shine", 1.0))})
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * (float(i) + 0.5), foot + 30.0, 200.0), Vector3(146.0, 0.0, 0.0), Vector3(0.0, 24.0, 20.0), Vector3(0.0, 0.24, -0.97), WHITE, float(o.get("dim", 0.9)), 60.0, 86.0, fill_)
	k.zone = was

# 바닥 아래의 저수조. 물이 거울처럼 고여 있고, 둥근 기둥들이 물에서 솟아 바닥판을 받친다. 기둥은 물에 비쳐 두 배로 길어 보인다.
# lamp 는 등과 새어 든 빛의 묶음, fill_ 은 고인 빛의 묶음이다.
# o: columns([x, z]들), wells([x, 반 폭, z, 반 깊이, 세기]들. 바닥에 난 구멍으로 떨어지는 빛), falls([x, 반 폭, z]들. 구멍으로 떨어지는 물), pipes([x, z, r]들. 바닥을 지나 물로 내려가는 관),
#    drop(바닥판의 밑면에서 수면까지 124), thick(66), dim(0.5), r(기둥의 반지름 17), white(떨어지는 물의 밝기 0.034)
func cistern(map: Dictionary, lamp: int, fill_: int, o: Dictionary = {}) -> void:
	const WALL: float = -560.0
	const FRONT: float = 5.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 66.0))
	var level: float = foot + float(o.get("drop", 124.0))
	var r: float = float(o.get("r", 17.0))
	var stone: Dictionary = {"tint": Parts.CONC * 0.78, "b": Vector4(1000.0, 400.0, 0.5, 0.8), "wear": 0.8, "r": 1.2, "seed": 97}
	var was: String = k.zone
	k.zone = "low"
	k.unseen()
	k.block(Vector3(-400.0, foot - 6.0, WALL - 26.0), Vector3(wide + 200.0, level + 60.0, WALL), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.70, "b": Vector4(206.0, 96.0, 1.0, 1.0), "wear": 0.5, "seed": 91})
	k.unfold()
	k.solid(Vector3(-400.0, level - 4.0, -12.0), Vector3(wide + 200.0, level + 300.0, FRONT), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.44, "b": Vector4(260.0, 400.0, 0.9, 0.7), "wear": 0.8, "r": 1.6, "seed": 93}, {"sides": "t"})
	k.zone = "wave"
	k.solid(Vector3(-400.0, level, WALL + 1.0), Vector3(wide + 200.0, level + 3.0, -12.5), Kit.M.WATER, {"tint": Color(0.008, 0.012, 0.011), "takes": true, "b": Vector4(0.14, 0.0, 0.0, 0.62)}, {"sides": "t"})
	k.zone = "low"
	for e in o.get("columns", []):
		var x: float = float(e[0])
		var z: float = float(e[1])
		k.card(z + r * 0.6)
		post(x, foot + 34.0, level + 1.0, z, r, Parts.CONC, Kit.M.CONCRETE, stone)
		k.put(Kit.S.CONE, Vector3(x, foot + 18.0, z), Vector3(r * 2.1, 17.0, r * 2.1), Kit.M.CONCRETE, stone.merged({"a": Vector4(r * 2.1, r, 0.0, 0.0)}))
		k.uncard()
		k.mark(Kit.K.TIDE, Vector3(x, level - 9.0, z + r), Vector2(r, 12.0), Kit.F.WALL, Color(0.20, 0.20, 0.17), 0.8)
	for e in o.get("pipes", []):
		k.card(float(e[1]) + float(e[2]) * 0.6)
		post(float(e[0]), foot, level + 1.0, float(e[1]), float(e[2]), MACHINE * 1.4)
		post(float(e[0]), foot + 52.0, foot + 57.0, float(e[1]), float(e[2]) * 1.3, MACHINE * 1.1)
		k.uncard()
	for e in o.get("falls", []):
		k.zone = "fall"
		_curtain(float(e[0]), float(e[1]), foot, level + 1.0, float(e[2]), 0.08, float(o.get("white", 0.034)))
		k.zone = "wave"
		var n: int = maxi(1, roundi(float(e[1]) / 34.0))
		for i in n:
			k.mark(Kit.K.FOAM, Vector3(float(e[0]) + float(e[1]) * (2.0 * (float(i) + 0.5) / float(n) - 1.0), level, float(e[2]) + 3.0), Vector2(52.0, 30.0), Kit.F.TOP, WHITE * 1.5, 0.9, Vector4(9.0, 0.0, 0.0, 0.0))
		k.zone = "low"
	for e in o.get("wells", []):      # 구멍은 바닥판에 가려 보이지 않고, 물에 비친 네모와 떨어진 빛만 보인다
		var at := Vector3(float(e[0]), foot + 1.0, float(e[2]))
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.solid(at - Vector3(float(e[1]), 0.0, float(e[3])), at + Vector3(float(e[1]), 1.0, float(e[3])), Kit.M.LAMP, {"tint": TUBE, "b": Vector4(float(o.get("shine", 0.7)), 0.0, 0.0, 0.0)}, {"sides": "b"})
		k.kind = keep
		k.rect_light(at + Vector3(0.0, 3.0, 0.0), Vector3(float(e[1]), 0.0, 0.0), Vector3(0.0, 0.0, float(e[3])), Vector3(0.0, 1.0, 0.0), WHITE, float(e[4]), 30.0, 74.0, lamp)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * (float(i) + 0.5), foot + 30.0, 200.0), Vector3(146.0, 0.0, 0.0), Vector3(0.0, 24.0, 20.0), Vector3(0.0, 0.24, -0.97), WHITE, float(o.get("dim", 0.5)), 60.0, 86.0, fill_)
	k.zone = was

# 넓은 턱이나 긴 구멍에서 장막처럼 떨어지는 물. 가는 올이 저마다 다른 굵기와 앞뒤로 떨어지고, 내려갈수록 끊겨서 뒤가 비친다. 양 끝은 성기다. 부르는 쪽이 zone 을 fall 로 둔다.
# glow 를 적으면 뒤에 있는 물속의 등이 물에 비쳐 올마다 조금씩 다르게 빛난다.
func _curtain(x: float, half: float, y0: float, y1: float, z: float, gap: float = 0.16, glow: float = 0.0) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x, y0, z))
	var look: Dictionary = {"tint": Color(0.10, 0.10, 0.10), "takes": false, "b": Vector4(0.75, 1.0, 1.0, 0.0)}
	k.card(z + 4.0)
	var u: float = x - half
	while u < x + half:
		var w: float = d.randf_range(0.8, 2.6)
		if d.randf() > lerpf(gap, 0.85, pow(absf(u - x) / half, 4.0)):
			var lean: float = d.randf_range(-2.4, 2.4)
			var out: float = d.randf_range(0.0, 3.0)
			var shine: float = glow * d.randf_range(0.25, 1.0) * (1.0 if d.randf() < 0.85 else 2.0)
			var from: float = 0.0
			while from < 1.0:      # 위에서는 길게 이어지고 아래로 갈수록 짧게 끊긴다
				var to: float = minf(1.0, from + d.randf_range(0.10, 0.55) * (1.25 - from))
				k.bar(Kit.S.CYL, Vector3(u + w * 0.5 + lean * from, lerpf(y0, y1, from), z + out - 1.0), Vector3(u + w * 0.5 + lean * to, lerpf(y0, y1, to), z + out), w * 0.55 * lerpf(1.0, 0.7, from), 0.9, Kit.M.GLOW if glow > 0.0 else Kit.M.WATER, {"tint": TUBE, "takes": false, "b": Vector4(shine * d.randf_range(0.6, 1.2), 0.0, 0.0, 0.0)} if glow > 0.0 else look)
				from = to + d.randf_range(0.01, 0.10) * to
		u += w
	k.uncard()
