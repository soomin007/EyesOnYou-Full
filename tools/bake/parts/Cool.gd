extends "res://tools/bake/parts/Common.gd"

# 막 2(냉각동과 응축실)의 부품. 바깥 공기를 들여 거르고, 덕트로 모아 송풍기로 보내는 설비다.
#     var c: RefCounted = Cool.new(kit)
#     c.louver(380.0, 870.0, 86.0, 528.0, -560.0, 16.0)
#
# 막 2 의 빛은 형광등이다. 비추는 빛은 WHITE, 켜진 관의 유리는 TUBE 로 적는다. 호박색은 나가는 문에서만 나온다.
# 치수의 근거: 댐퍼의 날개는 가운데 축으로 돌고 긴 막대 하나가 한 칸을 함께 여닫는다. 필터는 쇠틀에 칸칸이 끼운다. 덕트는 가지가 모일 때마다 굵어진다.

const WHITE: Color = Color(0.86, 1.0, 0.90)            # 형광등이 비추는 빛(#dcebdd)
const TUBE: Color = Color(0.92, 1.0, 0.95)             # 켜진 형광관
const MACHINE: Color = Color(0.074, 0.092, 0.085)      # 기계와 철골의 칠. 녹색이 도는 짙은 회색
const PANEL: Color = Color(0.150, 0.172, 0.160)        # 칠한 강판 벽
const SHEET: Color = Color(0.300, 0.310, 0.306)        # 덕트의 아연 철판
const CLEAN: Vector4 = Vector4(-0.6, 0.0, 0.0, 0.0)    # 녹이 슬지 않은 아연 철판. M.GALV 의 b 에 쓴다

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
		var lean: float = float((o.get("stuck", {}) as Dictionary).get(i, tilt))
		for j in xs.size() - 1:
			var a: float = float(xs[j]) + 2.6
			var b: float = float(xs[j + 1]) - 2.6
			k.put(Kit.S.BOX, Vector3((a + b) * 0.5, y, z), Vector3((b - a) * 0.5, t, half), Kit.M.PLAIN, {"rot": Vector3(-lean + d.randf_range(-1.4, 1.4), 0.0, 0.0), "tint": tint * d.randf_range(0.84, 1.14), "r": 0.5, "takes": false})
		rod(Vector3(x0, y, z), Vector3(x1, y, z), 1.9, tint * 0.7)
	for x in xs.slice(1, xs.size() - 1):
		p.plate(Vector3(float(x) - 2.6, y0, z - 8.0), Vector3(float(x) + 2.6, y1, z + 8.0), tint * 0.8, 0.4)
	for e in [[x0 - 4.0, x0 + 1.0], [x1 - 1.0, x1 + 4.0]]:
		p.plate(Vector3(float(e[0]), y0 - 4.0, z - 12.0), Vector3(float(e[1]), y1 + 4.0, z + 12.0), tint * 0.9, 0.4)
	for e in [[y0 - 4.0, y0 + 1.0], [y1 - 1.0, y1 + 4.0]]:
		p.plate(Vector3(x0, float(e[0]), z - 12.0), Vector3(x1, float(e[1]), z + 12.0), tint * 0.9, 0.4)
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
# 앞뒤로 뻗는 토막은 넣지 않는다. 벽에서 나오는 자리는 intake_box 로, 벽으로 들어가는 자리는 끝의 굽은 관으로 만든다.
# o: tint, bend(굽는 반지름. 관의 반지름의 1.15 배), hang(매단 띠쇠의 x 들), top(띠쇠가 박힌 천장의 높이)
func duct(pts: Array, r: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", SHEET)
	var bend: float = float(o.get("bend", r * 1.15))
	var seat: float = (pts[0] as Vector3).z + r * 0.15      # 굵은 관은 배보다 테두리가 눈에 띄므로 그림을 테두리의 깊이에 가깝게 둔다
	k.card(seat)
	run(pts, r, {"bend": bend, "mat": Kit.M.GALV, "tint": tint, "b": CLEAN})
	for i in range(was, k._p.size()):      # 아연 철판은 저절로 얼룩을 받지 않는다. 덕트에는 글자를 칠하므로 받게 한다
		k._p[i]["takes"] = true
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d: Vector3 = (b - a).normalized()
		if i > 0:
			a += d * bend
		if i < pts.size() - 2:
			b -= d * bend
		var g: RandomNumberGenerator = dice(a)
		var long_: float = (b - a).length()
		var at: float = 1.5
		while at < long_ - 1.0:      # 토막을 이은 테. 관과 한 장에 담는다. 굵은 관의 테를 옆면으로 나누면 검은 초승달만 남아 관이 끊겨 보인다
			rod(a + d * (at - 1.5), a + d * (at + 1.5), r + 1.7, tint * 0.80, Kit.M.GALV, {"b": CLEAN})
			at += g.randf_range(86.0, 128.0)
			if long_ - at < 40.0:
				at = maxf(at, long_ - 1.5)
	k.uncard()
	for e in o.get("hang", []):      # 관을 한 바퀴 감아 천장에 매단 띠쇠. 검게 칠하면 관이 거기서 끊긴 것처럼 보이므로 관과 같은 철판이다
		var x: float = float(e)
		var c := Vector3(x, 0.0, 0.0)
		for i in pts.size() - 1:
			if absf((pts[i] as Vector3).y - (pts[i + 1] as Vector3).y) < 1.0 and (pts[i] as Vector3).x < x and (pts[i + 1] as Vector3).x > x:
				c = Vector3(x, (pts[i] as Vector3).y, (pts[i] as Vector3).z)
		k.card(seat)
		rod(c - Vector3(3.0, 0.0, 0.0), c + Vector3(3.0, 0.0, 0.0), r + 1.4, tint * 0.86, Kit.M.GALV, {"b": CLEAN})
		k.uncard()
		for s in [-1.0, 1.0]:
			dull(Vector3(x, float(o.get("top", 0.0)), c.z + (r - 3.0) * float(s)), Vector3(x, c.y - 4.0, c.z + (r + 0.5) * float(s)), 1.0)
	settle(was)

# 굵기가 바뀌는 둥근 토막. r0 은 왼쪽, r1 은 오른쪽 끝의 반지름이다.
func reducer(x0: float, x1: float, y: float, z: float, r0: float, r1: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", SHEET)
	var big: float = maxf(r0, r1)
	k.card(z + big * 0.15)
	k.put(Kit.S.CONE, Vector3((x0 + x1) * 0.5, y, z), Vector3(big, (x1 - x0) * 0.5, big), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, -90.0), "tint": tint, "a": Vector4(r0, r1, 0.0, 0.0), "b": CLEAN, "seed": 61})
	for e in [[x0, r0], [x1, r1]]:
		rod(Vector3(float(e[0]) - 1.5, y, z), Vector3(float(e[0]) + 1.5, y, z), float(e[1]) + 1.7, tint * 0.80, Kit.M.GALV, {"b": CLEAN})
	k.uncard()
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

# ── 벽 ────────────────────────────────────────────────────

# 칠한 강판을 이어 붙인 벽. 세로로 때가 흐르는 M.PAINT 로 넓은 벽을 덮으면 널빤지처럼 보이므로 무늬 없는 재질을 쓴다. xs 는 이음매의 x 들이고 양 끝도 넣는다. 판마다 빛깔이 조금씩 다르고, 이음매는 얕은 골이다. gaps 는 벽에 뚫은 네모들이다.
# o: tint, foot(바닥에 닿는 짙은 띠의 높이 26), thick(40)
func panels(xs: Array, y0: float, y1: float, z: float, gaps: Array = [], o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", PANEL)
	var foot: float = float(o.get("foot", 26.0))
	var base_: Dictionary = {"tint": tint * 0.34, "r": 0.0, "takes": true}
	wall_with(float(xs[0]), float(xs[-1]), y0, y1, z - 1.6, Kit.M.PLAIN, base_, gaps, float(o.get("thick", 40.0)))
	var was: int = k._p.size()
	for i in xs.size() - 1:
		var a: float = float(xs[i]) + 0.8
		var b: float = float(xs[i + 1]) - 0.8
		var d: RandomNumberGenerator = dice(Vector3(a, y0, z))
		var skin_: Dictionary = {"tint": tint * d.randf_range(0.90, 1.08), "r": 0.8, "seed": int(d.randi() & 511), "b": Vector4(0.25, 0.0, 0.0, 0.0), "takes": true}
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
	for x in posts:
		p.plate(Vector3(float(x) - w * 0.42, y0, z + 2.0 - deep), Vector3(float(x) + w * 0.42, y1, z + 2.0), tint, 0.3)
	for e in bars:
		p.plate(Vector3(float(e[0]), float(e[2]) - w * 0.42, z + 2.0 - deep), Vector3(float(e[1]), float(e[2]) + w * 0.42, z + 2.0), tint, 0.3)
	k.uncard()

# 굵은 H 형강. 기둥은 넓은 면이 앞을 보고, 보는 위아래로 넓은 면이 놓인다. 속의 판이 두 넓은 면 사이로 깊이 들어가 있어서, 그냥 놓으면 옆이나 앞에서 그 자리로 뒤가 비친다.
# 그래서 들어간 데까지 한 덩어리로 본다. a 와 b 는 가운데 줄의 두 끝이고 세로나 가로로 곧아야 한다. w 는 넓은 면의 반 너비(보에서는 반 높이), d 는 앞뒤의 반 두께다.
func steel(a: Vector3, b: Vector3, w: float, d: float, tint: Color = MACHINE, wear: float = 0.24) -> void:
	var up: bool = absf(b.y - a.y) > absf(b.x - a.x)
	var h: Vector3 = Vector3(w, 0.0, d) if up else Vector3(0.0, w, d)
	_open(Vector3(minf(a.x, b.x), minf(a.y, b.y), a.z) - h, Vector3(maxf(a.x, b.x), maxf(a.y, b.y), a.z) + h, {"sides": "lr" if up else "tb", "tol": maxf(w, d * 2.0) + 1.0})
	p.beam(a, b, w, d, tint, wear, 0.0 if up else 90.0, 2.4, 2.8)
	_shut()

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
				bar(Vector3(from, float(e[0]), float(z) + 3.4 * float(s)), Vector3(to, float(e[1]), float(z) + 3.4 * float(s)), 3.0, 1.3, DEEP * (1.9 if float(z) > -40.0 else 1.2))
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
