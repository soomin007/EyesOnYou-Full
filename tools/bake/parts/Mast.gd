extends "res://tools/bake/parts/Common.gd"

# 통신 중계소의 부품. 접시 안테나와 받침대, 급전부, 도파관과 그 다리, 지선과 앵커, 송신탑의 골조와 송신기 캐비닛, 송신기의 창과 계기와 접속함이 들어 있다.
# 통신 중계소는 선이 곧은 방이다. 지선과 도파관과 접시의 축은 처지지 않는다. 늘어진 전선은 쓰지 않는다.
#
# 접시의 생김새는 위성 지구국의 안테나를 따랐다. 받침대 위에 돌아가는 고리가 있고, 그 위의 팔이 접시의 등을 물고, 긴 나사가 접시를 밀어 올려 하늘을 겨눈다.
# 급전부는 접시의 테에서 뻗은 버팀대 넷이 초점에 붙들고 있다. 도파관은 급전부에서 버팀대를 타고 내려와 받침대를 지나 송신기실로 간다.

# 잿빛의 막이다. 어느 색에도 채도를 두지 않는다. 밤의 푸른 기운과 등의 따뜻한 기운은 look.json 이 얹는다.
const WHITE: Color = Color(1.0, 0.985, 0.945)          # 투광등이 비추는 빛(#f1efe6)
const TUBE_: Color = Color(1.0, 0.99, 0.965)           # 켜진 유리
const ZINC: Color = Color(0.118, 0.118, 0.117)         # 비바람에 바랜 아연 도금
const BOLD: Color = Color(0.074, 0.074, 0.074)         # 굵은 철골
const SKIN: Color = Color(0.40, 0.40, 0.392)           # 접시의 흰 칠
const BACK_: Color = Color(0.17, 0.17, 0.168)          # 접시의 뒤와 받침대의 칠
const CASE: Color = Color(0.150, 0.150, 0.148)         # 외함의 칠
const GUIDE: Color = Color(0.205, 0.204, 0.198)        # 도파관
const STAY: Color = Color(0.105, 0.105, 0.104)         # 지선
const CLEAN: Vector4 = Vector4(-0.6, 1.0, 0.0, 0.0)      # 녹도 아연의 꽃무늬도 없는 맨 쇠

func paint(tint: Color, wear: float = 0.4, o: Dictionary = {}) -> Dictionary:
	return {"tint": tint, "wear": wear, "r": 0.5, "b": Vector4(0.6, 0.0, 0.0, 0.0)}.merged(o, true)

func conc(tint: float = 0.70, o: Dictionary = {}) -> Dictionary:
	return {"tint": Color(0.262, 0.262, 0.258) * tint, "b": Vector4(0.0, 0.0, 0.9, 0.6), "r": 1.6, "wear": 0.6}.merged(o, true)

# ── 접시 안테나 ─────────────────────────────────────────────

# 접시의 자리에서 나오는 값들. at 은 테의 가운데, r 은 반지름, way 는 접시가 겨누는 쪽, long 은 지름에 대한 초점 거리다.
static func bowl(at: Vector3, r: float, way: Vector3, long: float = 0.42) -> Dictionary:
	var n: Vector3 = way.normalized()
	var f: float = 2.0 * r * long
	var deep: float = r * r / (4.0 * f)
	var u: Vector3 = (Vector3.RIGHT - n * n.x).normalized()
	return {"at": at, "r": r, "n": n, "f": f, "deep": deep, "u": u, "w": n.cross(u), "root": at - n * deep, "focus": at + n * (f - deep)}

# 접시의 안쪽 면에서 가운데로부터 q, 둘레로 a 만큼 간 자리
static func on(d: Dictionary, q: float, a: float) -> Vector3:
	var e: Vector3 = (d["u"] as Vector3) * cos(a) + (d["w"] as Vector3) * sin(a)
	return (d["root"] as Vector3) + e * q + (d["n"] as Vector3) * (q * q / (4.0 * float(d["f"])))

# 접시 하나. 판을 고리로 이어 붙여 짓는다. 판은 저마다 제 자리에서 접시에 닿는 평면이라, 안쪽에서 보면 이웃한 판끼리 만나는 줄이 저절로 이음매가 된다.
# 접시는 좌우와 위아래로 함께 기울어 있으므로 가로띠로 나눠 담는다(k.bands). 띠의 수는 카메라가 맨 끝까지 비켜서도 2px 안에 들도록 깊이에서 셈한다.
# o: long(0.42), rows(고리마다 [안쪽 반지름의 몫, 바깥쪽 몫, 판의 수]), tint, rim(테의 굵기 r * 0.018), bands(띠의 수)
# 돌려주는 것은 bowl 의 값이다. 급전부와 받침대에 그대로 넘긴다.
func dish(at: Vector3, r: float, way: Vector3, o: Dictionary = {}) -> Dictionary:
	var d: Dictionary = bowl(at, r, way, float(o.get("long", 0.42)))
	var n: Vector3 = d["n"]
	var f: float = d["f"]
	var tint: Color = o.get("tint", SKIN)
	var rows: Array = o.get("rows", [[0.0, 0.14, 8], [0.14, 0.42, 14], [0.42, 0.72, 28], [0.72, 1.0, 28]])
	var rim: float = float(o.get("rim", maxf(r * 0.018, 2.0)))
	var of: int = k.fold(Vector2(at.x - r, at.z), Vector2(at.x + r, at.z), at.y - r, at.y + r)
	var rng: RandomNumberGenerator = dice(at)
	for i in rows.size():
		var q0: float = float(rows[i][0]) * r
		var q1: float = float(rows[i][1]) * r
		var many: int = int(rows[i][2])
		var q: float = (q0 + q1) * 0.5
		var t: float = q / (2.0 * f)
		for j in many:
			var a: float = TAU * (float(j) + (0.5 if i % 2 == 0 else 0.0)) / float(many)
			var e: Vector3 = (d["u"] as Vector3) * cos(a) + (d["w"] as Vector3) * sin(a)
			var out: Vector3 = (e + n * t).normalized()
			var up: Vector3 = (n - e * t).normalized()
			var half := Vector3(q1 * tan(PI / float(many)) + 0.4, (q1 - q0) * 0.5 * sqrt(1.0 + t * t) + (3.0 if i < rows.size() - 1 else 0.0), 1.2)
			var turn := Basis(out.cross(up), out, up)
			k.put(Kit.S.BOX, on(d, q, a) - up * 1.2, half, Kit.M.PLAIN, {"quat": turn.get_rotation_quaternion(), "tint": tint * rng.randf_range(0.90, 1.04), "wear": 0.0, "r": 0.2, "b": Vector4(0.10, 1.0, 0.0, 0.0), "takes": false})
	k.put(Kit.S.ARCH, at, Vector3(r + rim * 0.5, r + rim * 0.5, rim * 0.8), Kit.M.PAINT, {"quat": Basis(d["u"] as Vector3, d["w"] as Vector3, n).get_rotation_quaternion(), "a": Vector4(rim, 0.0, 0.0, 0.0), "tint": BACK_ * 0.8, "wear": 0.3, "r": 0.2, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	k.unfold()
	_split(of, d, rim, int(o.get("bands", 0)))
	return d

# 접시를 담은 면을 가로띠로 나눈다. 굽는 눈은 접시의 바로 앞이고, 카메라가 거기까지 가지 못하면 갈 수 있는 끝이다.
func _split(of: int, d: Dictionary, rim: float, many: int) -> void:
	const KNOTS: int = 7
	var at: Vector3 = d["at"]
	var r: float = float(d["r"]) + rim
	var n: Vector3 = d["n"]
	var eye := Vector3(clampf(at.x, float(k.view[0]), float(k.view[1])), float(k.view[3]) - Kit.EYE_UP, Kit.EYE_D)
	# 테를 눈에서 본 자리. 둘레를 돌며 재어 위아래와 좌우의 끝을 얻는다
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for i in 96:
		var a: float = TAU * float(i) / 96.0
		var q: Vector2 = _seen(at + ((d["u"] as Vector3) * cos(a) + (d["w"] as Vector3) * sin(a)) * r, eye)
		lo = lo.min(q)
		hi = hi.max(q)
	lo -= Vector2(2.0, 2.0)
	hi += Vector2(2.0, 2.0)
	if many <= 0:      # 이웃한 띠끼리 벌어지는 만큼이 640px 비켜선 카메라에서도 1.2px 을 넘지 않게 한다. 2.4px 만 되어도 게임에서 테가 톱니처럼 보였다
		var deep: float = 2.0 * r * absf(n.y / n.z) * sqrt(1.0 - n.y * n.y)
		many = clampi(int(ceil(deep * 640.0 * Kit.EYE_D / pow(Kit.EYE_D - at.z, 2.0) / 1.2)), 3, 72)
	var rows: Array = []
	for i in many:
		var y0: float = lerpf(lo.y, hi.y, float(i) / float(many))
		var y1: float = lerpf(lo.y, hi.y, float(i + 1) / float(many))
		var y: float = clampf((y0 + y1) * 0.5, lo.y + 3.0, hi.y - 3.0)
		var knots: Array = []
		for j in KNOTS:
			var x: float = lerpf(lo.x, hi.x, float(j) / float(KNOTS - 1))
			var to: Vector3 = _hit(d, Vector2(x, y), eye, r)
			knots.append([to.x, to.z])
		rows.append([y0, y1, knots])
	k.bands(of, eye.x, lo.x, hi.x, rows)

# 눈에서 본 화면의 자리(게임 면에서 잰 px)
func _seen(at: Vector3, eye: Vector3) -> Vector2:
	var s: float = Kit.EYE_D / (Kit.EYE_D - at.z)
	return Vector2(eye.x + (at.x - eye.x) * s, eye.y + (at.y - eye.y) * s)

# 화면의 한 자리로 본 눈길이 접시의 안쪽 면에 닿는 자리. 접시를 벗어나면 테가 놓인 평면에 닿는 자리다.
func _hit(d: Dictionary, to: Vector2, eye: Vector3, r: float) -> Vector3:
	var n: Vector3 = d["n"]
	var way: Vector3 = (Vector3(to.x, to.y, 0.0) - eye).normalized()
	var flat: Vector3 = eye + way * ((d["at"] as Vector3) - eye).dot(n) / way.dot(n)
	if (flat - (d["at"] as Vector3)).length() > r:
		return flat
	# 테의 평면을 지나 접시의 면까지 걸어간다. 면은 둥글므로 몇 걸음이면 닿는다
	var root: Vector3 = d["root"]
	var f: float = d["f"]
	var a: Vector3 = flat
	var step: float = float(d["deep"]) / maxf(absf(way.dot(n)), 0.2) / 24.0
	for i in 60:
		var q: Vector3 = a - root
		var h: float = q.dot(n)
		if h <= (q - n * h).length_squared() / (4.0 * f):
			break
		a += way * step
	return a

# 접시의 초점에 붙들린 급전부와 버팀대. power 가 0 이 아니면 급전부에 달린 작업등이 접시의 속면을 비춘다.
# o: legs(버팀대가 접시에 닿는 각도들), size(급전부의 크기의 배율), group, col
func feed(d: Dictionary, power: float, o: Dictionary = {}) -> void:
	var n: Vector3 = d["n"]
	var r: float = d["r"]
	var z: float = float(o.get("size", r / 280.0))
	var at: Vector3 = d["focus"]
	for a in o.get("legs", [0.72, 2.30, 3.90, 5.42]):
		var foot: Vector3 = on(d, r * 0.80, float(a))
		var tip: Vector3 = at + ((d["u"] as Vector3) * cos(float(a)) + (d["w"] as Vector3) * sin(float(a))) * 13.0 * z
		strut(foot, tip, 2.3 * maxf(z, 0.5), ZINC * 0.7)
	k.card(at.z + n.z * 16.0 * z)      # 급전부는 접시의 축을 따라 앞으로 뻗어 있으니, 그 가운데의 깊이에 놓는다
	var turn: Quaternion = Quaternion(Vector3.UP, n) if n.y > -0.999 else Quaternion.IDENTITY
	k.put(Kit.S.CYL, at + n * 8.0 * z, Vector3(16.0, 3.0, 16.0) * z, Kit.M.PAINT, paint(BACK_ * 0.7, 0.4, {"quat": turn}))
	k.put(Kit.S.CYL, at + n * 24.0 * z, Vector3(11.5, 16.0, 11.5) * z, Kit.M.PAINT, paint(BACK_ * 0.9, 0.4, {"quat": turn}))
	k.put(Kit.S.CYL, at + n * 41.0 * z, Vector3(13.0, 2.0, 13.0) * z, Kit.M.PAINT, paint(BACK_ * 0.7, 0.4, {"quat": turn}))
	k.put(Kit.S.CONE, at - n * 3.0 * z, Vector3(9.0, 8.0, 9.0) * z, Kit.M.PAINT, paint(ZINC, 0.4, {"quat": turn, "a": Vector4(10.0 * z, 5.0 * z, 0.0, 0.0)}))
	k.uncard()
	if power > 0.0:
		var low: Vector3 = at + (d["w"] as Vector3) * 26.0 * z - n * 2.0 * z
		k.card(low.z)
		rod(at + n * 6.0 * z, low + n * 6.0 * z, 1.6 * maxf(z, 0.6), ZINC * 0.6)
		k.uncard()
		p.flood(low, (d["root"] as Vector3).lerp(at, 0.1), Vector2(24.0, 16.0) * maxf(z, 0.55), power, 48.0, 70.0, int(o.get("group", 1)), o.get("col", WHITE), BOLD)

# 신호를 보내는 동안 켜지는 등. 급전부의 앞 끝에 박힌 둥근 유리이고, 급전부의 뒤로는 접시의 속면을 비춘다. gain 은 접시의 한가운데에 더해지는 빛이다.
# group 은 켜고 끄는 등의 빛 묶음, zone 은 켜진 모습에만 있는 자리의 이름이다(gfx_guide.md 의 "게임이 켜고 끄는 등").
func beacon(d: Dictionary, gain: float, group: int, zone: String) -> void:
	var n: Vector3 = d["n"]
	var z: float = float(d["r"]) / 280.0
	var at: Vector3 = d["focus"]
	var tip: Vector3 = at + n * 43.0 * z
	var r: float = 8.5 * maxf(z, 0.62)
	k.card(tip.z)
	k.put(Kit.S.BALL, tip, Vector3(r, r, r), Kit.M.PANE, {"tint": Color(0.030, 0.030, 0.030), "b": Vector4(0.0, 0.0, 0.8, 1.0), "r": 0.1})
	k.uncard()
	k.rect_light(at - n * 13.0 * z, (d["u"] as Vector3) * 10.0 * z, (d["w"] as Vector3) * 10.0 * z, -n, WHITE, gain * 138.0, 40.0, 82.0, group)
	var was: String = k.zone
	k.zone = zone
	k.card(tip.z + r)
	k.put(Kit.S.BALL, tip, Vector3(r, r, r) * 1.03, Kit.M.GLOW, {"tint": TUBE_, "b": Vector4(3.4, 0.0, 0.0, 0.0), "takes": false})
	k.uncard()
	k.zone = was

# 어느 쪽으로든 비스듬히 뻗은 곧은 막대. 막대를 지나는 세로 면에 담으므로 카메라가 어디에 서든 두 끝이 제자리에 있다.
func strut(a: Vector3, b: Vector3, r: float, tint: Color = ZINC, o: Dictionary = {}) -> void:
	k.fold(Vector2(a.x, a.z), Vector2(b.x, b.z), minf(a.y, b.y) - r - 1.0, maxf(a.y, b.y) + r + 1.0)
	k.bar(Kit.S.CYL, a, b, r, r, Kit.M.PAINT, paint(tint, 0.3).merged(o, true))
	k.unfold()

# 접시의 받침대. 땅에서 위로 좁아지는 통이고, 꼭대기에 돌아가는 고리와 접시의 등을 문 팔이 있다. 아래에 점검 문이 있다.
# d 는 dish 가 돌려준 값, foot 은 땅의 높이. o: door(문. true), wide(아래 지름의 배율 1), lamp(문 위 등의 세기. 0), group
func pedestal(d: Dictionary, foot: float, o: Dictionary = {}) -> void:
	var r: float = d["r"]
	var n: Vector3 = d["n"]
	var hub: Vector3 = (d["root"] as Vector3) - n * r * 0.16
	var x: float = hub.x
	var z: float = hub.z - r * 0.10
	var top: float = hub.y + r * 0.10
	var thick: float = r * 0.20 * float(o.get("wide", 1.0))
	k.ring(x, z, thick * 1.15, top - r * 0.07, foot + 2.0, true)
	k.put(Kit.S.CONE, Vector3(x, (foot + top) * 0.5, z), Vector3(thick * 1.35, (foot - top) * 0.5, thick * 1.35), Kit.M.PAINT, paint(BACK_, 0.5, {"a": Vector4(thick * 0.84, thick * 1.30, 0.0, 0.0)}))
	k.put(Kit.S.CYL, Vector3(x, top - r * 0.03, z), Vector3(thick * 1.06, r * 0.035, thick * 1.06), Kit.M.PAINT, paint(BOLD, 0.4))
	k.put(Kit.S.CYL, Vector3(x, foot - r * 0.02, z), Vector3(thick * 1.55, r * 0.022, thick * 1.55), Kit.M.PAINT, paint(BOLD, 0.4))
	k.unfold()
	# 받침대의 기초
	k.solid(Vector3(x - thick * 2.3, foot - 8.0, z - thick * 2.0), Vector3(x + thick * 2.3, foot + 2.0, z + thick * 1.9), Kit.M.CONCRETE, conc(0.62), {"sides": "tlr"})
	# 접시의 등을 문 팔과, 접시를 밀어 올리는 긴 나사
	k.card(z + 2.0)
	k.bar(Kit.S.BOX, Vector3(x, top - r * 0.05, z), hub, r * 0.075, r * 0.075, Kit.M.PAINT, paint(BACK_ * 0.7, 0.4))
	k.uncard()
	strut(Vector3(x + thick * 0.9, foot - (foot - top) * 0.42, z + thick * 0.7), on(d, r * 0.66, 1.15) - n * r * 0.03, r * 0.018, ZINC * 0.7)
	if bool(o.get("door", true)):
		k.card(z + thick * 1.28)
		var w: float = 15.0
		k.block(Vector3(x - w - 3.0, foot - 78.0, z + thick * 1.05), Vector3(x + w + 3.0, foot - 8.0, z + thick * 1.24), Kit.M.PAINT, paint(BOLD, 0.4))
		k.block(Vector3(x - w, foot - 75.0, z + thick * 1.05), Vector3(x + w, foot - 9.0, z + thick * 1.27), Kit.M.PAINT, paint(BACK_ * 0.6, 0.5))
		k.block(Vector3(x + w - 7.0, foot - 44.0, z + thick * 1.2), Vector3(x + w - 4.0, foot - 36.0, z + thick * 1.31), Kit.M.PAINT, paint(BOLD, 0.5))
		k.uncard()
		if float(o.get("lamp", 0.0)) > 0.0:
			p.caged(Vector3(x, foot - 90.0, z + thick * 1.16), 5.0, float(o["lamp"]), int(o.get("group", 1)), WHITE)

# ── 도파관 ─────────────────────────────────────────────────

# 네모난 도파관 하나. pts 는 지나는 자리이고 마디마다 곧다. 꺾이는 데는 모서리에 네모 덩이를 넣어 끊기지 않게 한다. w 와 h 는 반 너비와 반 높이다.
# 이음의 테는 고르지 않은 자리에 놓는다. o: tint, step(이음의 간격 118), flange(true)
func guide(pts: Array, w: float, h: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", GUIDE)
	var step: float = float(o.get("step", 118.0))
	var d: RandomNumberGenerator = dice(pts[0])
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var way: Vector3 = (b - a).normalized()
		var long: float = (b - a).length()
		var on_z: bool = absf(way.z) > 0.7
		var half: Vector3 = Vector3(absf(way.x), absf(way.y), absf(way.z)) * long * 0.5 + Vector3(w if absf(way.x) < 0.5 else 0.0, h if absf(way.y) < 0.5 else 0.0, w if on_z == false else 0.0)
		if on_z:
			half = Vector3(w, h, long * 0.5)
		elif absf(way.y) > 0.7:
			half = Vector3(h, long * 0.5, w)
		else:
			half = Vector3(long * 0.5, h, w)
		k.put(Kit.S.BOX, (a + b) * 0.5, half + Vector3(absf(way.x), absf(way.y), absf(way.z)) * (h if i < pts.size() - 2 else 0.0), Kit.M.PAINT, paint(tint, 0.30, {"r": 0.6}))
		if not bool(o.get("flange", true)):
			continue
		var s: float = step * d.randf_range(0.35, 0.65)
		while s < long - 12.0:
			var big: Vector3 = half + Vector3(2.6, 2.6, 2.6)
			if on_z:
				big.z = 1.5
			elif absf(way.y) > 0.7:
				big.y = 1.5
			else:
				big.x = 1.5
			k.put(Kit.S.BOX, a + way * s, big, Kit.M.PAINT, paint(tint * 0.62, 0.4, {"r": 0.3}))
			s += step * d.randf_range(0.82, 1.24)

# 꺾이는 모서리를 45도로 깎은 도파관. 직각을 두 번에 나눠 꺾으면 전파가 덜 되돌아온다. 모든 점의 z 가 같을 때만 쓰고, 부르는 쪽이 k.card 로 깊이를 정한다.
# pts 는 모서리의 자리이고, w 와 h 는 반 깊이와 반 높이다. 깎은 토막의 두 끝에는 이음의 테가 있다.
# o: cut(모서리에서 깎아 낸 길이. 배열이면 모서리마다 다르다. 16), tint, step(곧은 데의 이음 간격 128)
func bent(pts: Array, w: float, h: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", GUIDE)
	var step: float = float(o.get("step", 128.0))
	var d: RandomNumberGenerator = dice(pts[0])
	var cuts: Array = []
	for i in pts.size():
		var c: Variant = o.get("cut", 16.0)
		cuts.append(0.0 if i == 0 or i == pts.size() - 1 else (float(c[i - 1]) if c is Array else float(c)))
	var over: float = h * 0.42      # 비스듬한 토막과 곧은 토막이 바깥 모서리에서 벌어지지 않게 겹치는 길이
	for i in pts.size() - 1:
		var way: Vector3 = ((pts[i + 1] as Vector3) - (pts[i] as Vector3)).normalized()
		var a: Vector3 = (pts[i] as Vector3) + way * float(cuts[i])
		var b: Vector3 = (pts[i + 1] as Vector3) - way * float(cuts[i + 1])
		k.bar(Kit.S.BOX, a - way * (over if i > 0 else 0.0), b + way * (over if i < pts.size() - 2 else 0.0), h, w, Kit.M.PAINT, paint(tint, 0.30, {"r": 0.6}))
		var ring: Dictionary = paint(tint * 0.62, 0.4, {"r": 0.3})
		if i > 0:
			k.bar(Kit.S.BOX, a - way * 1.6, a + way * 1.6, h + 2.6, w + 2.0, Kit.M.PAINT, ring)
		if i < pts.size() - 2:
			k.bar(Kit.S.BOX, b - way * 1.6, b + way * 1.6, h + 2.6, w + 2.0, Kit.M.PAINT, ring)
			var on_: Vector3 = ((pts[i + 2] as Vector3) - (pts[i + 1] as Vector3)).normalized()
			var c: Vector3 = (pts[i + 1] as Vector3) + on_ * float(cuts[i + 1])
			var lean: Vector3 = (c - b).normalized()
			k.bar(Kit.S.BOX, b - lean * over, c + lean * over, h, w, Kit.M.PAINT, paint(tint * 0.94, 0.30, {"r": 0.6}))
		var s: float = step * d.randf_range(0.5, 0.9)
		while s < (b - a).length() - 26.0:
			k.bar(Kit.S.BOX, a + way * (s - 1.5), a + way * (s + 1.5), h + 2.6, w + 2.0, Kit.M.PAINT, ring)
			s += step * d.randf_range(0.76, 1.32)

# ── 송신기 ─────────────────────────────────────────────────

# 창을 낸 앞판. wins 는 뚫을 네모들이고, x 가 서로 겹치지 않게 왼쪽부터 적는다. 덩어리를 연 채로 부른다. 창의 둘레에 쇠틀이, 창 앞에 냉각 그릴의 살이 붙는다.
func faced(x0: float, x1: float, y0: float, y1: float, z: float, wins: Array, tint: Color = CASE, seed_: int = 5) -> void:
	const THICK: float = 9.0
	var skin_: Dictionary = paint(tint, 0.42, {"r": 0.0, "takes": true, "seed": seed_})
	var dark: Dictionary = paint(BOLD * 0.8, 0.5, {"r": 0.4})
	var x: float = x0
	for e in wins:
		var r: Rect2 = e
		k.block(Vector3(x, y0, z - THICK), Vector3(r.position.x, y1, z), Kit.M.PAINT, skin_)
		k.block(Vector3(r.position.x, y0, z - THICK), Vector3(r.end.x, r.position.y, z), Kit.M.PAINT, skin_)
		k.block(Vector3(r.position.x, r.end.y, z - THICK), Vector3(r.end.x, y1, z), Kit.M.PAINT, skin_)
		x = r.end.x
	k.block(Vector3(x, y0, z - THICK), Vector3(x1, y1, z), Kit.M.PAINT, skin_)
	for e in wins:
		var r: Rect2 = e
		for q in [[r.position.x - 4.0, r.position.y - 4.0, r.end.x + 4.0, r.position.y], [r.position.x - 4.0, r.end.y, r.end.x + 4.0, r.end.y + 4.0], [r.position.x - 4.0, r.position.y, r.position.x, r.end.y], [r.end.x, r.position.y, r.end.x + 4.0, r.end.y]]:
			k.block(Vector3(float(q[0]), float(q[1]), z - THICK - 2.0), Vector3(float(q[2]), float(q[3]), z + 1.8), Kit.M.PAINT, dark)
		var many: int = maxi(2, int(r.size.y / 13.0))
		for i in many:
			var y: float = r.position.y + r.size.y * (float(i) + 1.0) / float(many + 1)
			k.block(Vector3(r.position.x, y - 0.9, z - 4.0), Vector3(r.end.x, y + 0.9, z - 1.6), Kit.M.PAINT, paint(BOLD * 1.3, 0.4, {"r": 0.3}))

# 그 창의 속. 뒤판은 깊이 물러나 있고, 그 앞에 출력을 맞추는 코일이 있다. kind 0 은 누운 코일, 1 은 선 코일, 2 는 도자기 통이다.
# big 은 반지름, long 은 반 길이다. 덩어리를 닫은 뒤에 부른다.
func tank(r: Rect2, z: float, kind: int, big: float, long: float, pitch: float = 9.0, wire: float = 2.4) -> void:
	var c: Vector2 = r.get_center()
	var pale := Color(0.23, 0.23, 0.226)
	k.card(z - 72.0)
	k.block(Vector3(r.position.x - 30.0, r.position.y - 26.0, z - 76.0), Vector3(r.end.x + 30.0, r.end.y + 20.0, z - 72.0), Kit.M.PLAIN, {"tint": BOLD * 0.72, "r": 0.2, "takes": false, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
	for q in [0.22, 0.71]:
		k.block(Vector3(lerpf(r.position.x, r.end.x, float(q)) - 1.4, r.position.y - 26.0, z - 73.0), Vector3(lerpf(r.position.x, r.end.x, float(q)) + 1.4, r.end.y + 20.0, z - 71.0), Kit.M.PLAIN, {"tint": BOLD * 1.5, "r": 0.2, "takes": false})
	k.uncard()
	k.card(z - 40.0 + big * 0.5)
	var at := Vector3(c.x, c.y, z - 40.0)
	match kind:
		0:
			k.put(Kit.S.COIL, at, Vector3(long, big, big), Kit.M.GALV, {"tint": ZINC * 2.0, "a": Vector4(pitch, wire, 0.0, 0.0), "b": CLEAN, "r": 0.2})
			for s in [-1.0, 1.0]:      # 코일을 붙든 도자기 애자
				k.put(Kit.S.CYL, at + Vector3((long + 5.0) * float(s), 0.0, 0.0), Vector3(3.0, big + 3.0, 3.0), Kit.M.PLAIN, {"tint": pale, "r": 0.8, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": false})
				k.block(at + Vector3((long + 5.0) * float(s) - 1.6, big + 2.0, -3.0), at + Vector3((long + 5.0) * float(s) + 1.6, r.size.y * 0.5 + 22.0, 3.0), Kit.M.PLAIN, {"tint": BOLD, "takes": false})
		1:
			k.put(Kit.S.COIL, at, Vector3(long, big, big), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, 90.0), "tint": ZINC * 2.0, "a": Vector4(pitch, wire, 0.0, 0.0), "b": CLEAN, "r": 0.2})
			k.put(Kit.S.CYL, at + Vector3(0.0, long + 7.0, 0.0), Vector3(big * 0.7, 5.0, big * 0.7), Kit.M.PLAIN, {"tint": pale, "r": 1.0, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": false})
			k.put(Kit.S.CYL, at + Vector3(0.0, long + 20.0, 0.0), Vector3(big * 1.1, 9.0, big * 1.1), Kit.M.PLAIN, {"tint": BOLD, "r": 1.0, "takes": false})
		2:
			k.put(Kit.S.CYL, at + Vector3(0.0, 6.0, 0.0), Vector3(big, long, big), Kit.M.PLAIN, {"tint": pale, "r": 2.0, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": false})
			for i in 3:
				k.put(Kit.S.CYL, at + Vector3(0.0, 6.0 - long * 0.7 + long * 0.7 * float(i), 0.0), Vector3(big + 2.6, 1.4, big + 2.6), Kit.M.PLAIN, {"tint": pale * 0.6, "r": 0.8, "takes": false})
			k.put(Kit.S.CYL, at + Vector3(0.0, 2.0 - long, 0.0), Vector3(big * 0.5, 7.0, big * 0.5), Kit.M.GALV, {"tint": ZINC * 1.6, "b": CLEAN, "takes": false})
	k.uncard()

# 네모난 계기 한 줄과 그 밑의 손잡이들. 둥근 계기 둘을 나란히 두면 눈으로 보이므로 네모로만 짓는다. turns 는 바늘의 기운 각도들이고 그 수만큼 놓는다.
# x0 은 첫 계기의 왼쪽 끝, y 는 윗변이다. knobs 는 손잡이의 [x, y] 들, on 은 켜진 작은 점의 [x, y] 들이다. 덩어리를 연 채로 부른다.
func meters(x0: float, y: float, z: float, turns: Array, knobs: Array = [], on: Array = []) -> void:
	for i in turns.size():
		var x: float = x0 + 18.0 * float(i)
		k.block(Vector3(x, y, z - 1.0), Vector3(x + 15.0, y + 13.0, z + 1.8), Kit.M.PLAIN, {"tint": BOLD * 0.5, "r": 0.9, "takes": false})
		k.block(Vector3(x + 1.6, y + 1.6, z), Vector3(x + 13.4, y + 8.6, z + 2.1), Kit.M.PLAIN, {"tint": Color(0.27, 0.268, 0.258), "r": 0.2, "takes": false})
		var t: float = deg_to_rad(float(turns[i]))
		k.put(Kit.S.BOX, Vector3(x + 7.5 + sin(t) * 3.0, y + 8.4 - cos(t) * 3.0, z + 2.3), Vector3(0.5, 3.2, 0.2), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, rad_to_deg(t)), "tint": Parts.BLACK, "takes": false})
	for e in knobs:
		disc(Vector3(float(e[0]), float(e[1]), z + 1.0), 3.0, 1.3, Kit.M.PLAIN, {"tint": BOLD * 0.45, "takes": false, "r": 0.6})
	for e in on:
		disc(Vector3(float(e[0]), float(e[1]), z + 0.6), 1.1, 0.6, Kit.M.GLOW, {"tint": TUBE_, "b": Vector4(1.3, 0.0, 0.0, 0.0), "takes": false})

# 앞판을 떼어 낸 벽의 접속함. 속의 단자대가 드러나 있고 굵은 선들이 밑으로 나와 벽을 타고 바닥까지 간다. wires 는 선의 x 들이다.
func tapped(x0: float, x1: float, y0: float, y1: float, wall: float, foot: float, wires: Array) -> void:
	const OUT: float = 15.0
	k.mass(Vector3(x0, y0, wall), Vector3(x1, y1, wall + OUT), {"sides": "lrtb", "tol": 4.0})
	k.block(Vector3(x0, y0, wall), Vector3(x1, y1, wall + 3.0), Kit.M.PAINT, paint(BOLD * 0.5, 0.3))
	for q in [[x0, y0, x1, y0 + 3.0], [x0, y1 - 3.0, x1, y1], [x0, y0, x0 + 3.0, y1], [x1 - 3.0, y0, x1, y1]]:
		k.block(Vector3(float(q[0]), float(q[1]), wall), Vector3(float(q[2]), float(q[3]), wall + OUT), Kit.M.PAINT, paint(CASE * 1.15, 0.5))
	for j in 2:      # 단자대. 검은 토막 위에 밝은 단자가 늘어서 있다
		var y: float = lerpf(y0, y1, 0.24 + 0.34 * float(j))
		k.block(Vector3(x0 + 8.0, y, wall + 2.0), Vector3(x1 - 8.0 - 12.0 * float(j), y + 9.0, wall + 9.0), Kit.M.PLAIN, {"tint": BOLD * 1.9, "r": 0.5, "takes": false})
		var x: float = x0 + 12.0
		while x < x1 - 14.0 - 12.0 * float(j):
			k.block(Vector3(x - 1.4, y + 2.0, wall + 8.0), Vector3(x + 1.4, y + 7.0, wall + 10.4), Kit.M.PLAIN, {"tint": ZINC * 1.5, "r": 0.3, "takes": false})
			x += 6.4
	k.close()
	k.card(wall + 12.0)
	for i in wires.size():
		var x: float = wires[i]
		k.bar(Kit.S.CYL, Vector3(x, lerpf(y0, y1, 0.62), wall + 11.0), Vector3(x, foot - 1.6, wall + 11.0), 2.1, 2.1, Kit.M.RUBBER, {"tint": Color(0.030, 0.030, 0.030), "r": 0.4})
	k.uncard()

# ── 지선 ───────────────────────────────────────────────────

# 곧게 당긴 지선 한 가닥. 아래 끝에 조이는 나사가 있다. low 는 앵커의 판에 걸린 자리, high 는 탑에 걸린 자리다.
# 송신탑이 서는 셋째 방에서 쓰려고 적어 둔 것이고, 아직 구워 본 적이 없다.
func guy(low: Vector3, high: Vector3, r: float = 1.1, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", STAY)
	var way: Vector3 = (high - low).normalized()
	k.fold(Vector2(low.x, low.z), Vector2(high.x, high.z), minf(low.y, high.y) - 5.0, maxf(low.y, high.y) + 5.0)
	k.bar(Kit.S.CYL, low + way * 8.0, high, r, r, Kit.M.GALV, {"tint": tint, "b": Vector4(0.3, 1.0, 0.0, 0.0), "r": 0.1})
	for e in [[4.0, 14.0, 0.9], [16.0, 34.0, 2.6], [36.0, 48.0, 1.5]]:
		k.bar(Kit.S.CYL, low + way * float(e[0]), low + way * float(e[1]), r * float(e[2]), r * float(e[2]), Kit.M.GALV, {"tint": tint * 1.2, "b": Vector4(0.4, 0.6, 0.0, 0.0), "r": 0.2})
	k.unfold()

# ── 발판의 몸 ───────────────────────────────────────────────

# 콘크리트로 된 발판. 밟는 판이 앞으로 조금 나오고, 몸은 요원이 앞을 지나갈 수 있게 뒤로 물러나 있다. 돌려주는 것은 몸의 덩어리 번호다.
# o: thick(판의 두께 13), tint(0.72), in(몸이 양옆에서 물러난 만큼 7), back(몸의 뒤 끝)
func plinth(x0: float, x1: float, y: float, foot: float, z0: float, o: Dictionary = {}) -> int:
	const FRONT: float = 6.4
	var thick: float = float(o.get("thick", 13.0))
	var in_: float = float(o.get("in", 7.0))
	var tint: float = float(o.get("tint", 0.72))
	k.mass(Vector3(x0, y, z0), Vector3(x1, y + thick, FRONT), {"sides": "tblr"})
	k.block(Vector3(x0, y, z0), Vector3(x1, y + thick, FRONT), Kit.M.CONCRETE, conc(tint, {"takes": true, "r": 1.4}))
	lip(x0, x1, y, 3.6, FRONT)
	k.close()
	var m: int = k.mass(Vector3(x0 + in_, y + thick, z0 + 4.0), Vector3(x1 - in_, foot, -11.0), {"sides": "lr"})
	k.block(Vector3(x0 + in_, y + thick, z0 + 4.0), Vector3(x1 - in_, foot, -11.0), Kit.M.CONCRETE, conc(tint * 0.80, {"takes": true, "b": Vector4(float(o.get("joint", 0.0)), 54.0 if o.has("joint") else 0.0, 0.9, 0.7)}))
	k.close()
	return m

# 옥외용 외함. 문이 doors 짝이고, 짝마다 위에 바람구멍이 있고 손잡이와 경첩이 있다. y0 은 윗면, foot 은 땅이다. 앞면은 z1 이다.
# o: doors(2), tint, lit(표시등이 켜진 문의 차례. -1), skip(바람구멍이 없는 문의 차례들), base(밑의 콘크리트 단의 높이 8)
func cabinet(x0: float, x1: float, y0: float, foot: float, z0: float, z1: float, o: Dictionary = {}) -> int:
	var tint: Color = o.get("tint", CASE)
	var many: int = int(o.get("doors", 2))
	var base_: float = float(o.get("base", 8.0))
	if base_ > 0.0:
		k.solid(Vector3(x0 - 3.0, foot - base_, z0), Vector3(x1 + 3.0, foot, z1 + 3.0), Kit.M.CONCRETE, conc(0.58), {"sides": "tlr"})
	var low: float = foot - base_
	var m: int = k.mass(Vector3(x0, y0, z0), Vector3(x1, low, z1), {"sides": "tlr"})
	k.block(Vector3(x0, y0, z0), Vector3(x1, low, z1 - 1.6), Kit.M.PAINT, paint(tint * 0.55, 0.5))
	var wide: float = (x1 - x0 - 3.0) / float(many)
	for i in many:
		var a: float = x0 + 1.5 + wide * float(i)
		var b: float = a + wide
		k.block(Vector3(a + 1.0, y0 + 2.6, z1 - 2.0), Vector3(b - 1.0, low - 2.0, z1), Kit.M.PAINT, paint(tint, 0.45, {"takes": true}))
		if not (o.get("skip", []) as Array).has(i):
			k.block(Vector3(a + wide * 0.18, y0 + 8.0, z1 - 1.0), Vector3(b - wide * 0.18, y0 + 8.0 + minf((low - y0) * 0.24, 26.0), z1 + 1.0), Kit.M.PAINT, paint(tint * 0.62, 0.4, {"shape": Kit.S.SLATS, "a": Vector4(3.2, 0.7, 0.8, 0.0)}))
		var hx: float = b - 6.0 if i % 2 == 0 else a + 6.0
		k.block(Vector3(hx - 1.2, (y0 + low) * 0.5 - 2.0, z1), Vector3(hx + 1.2, (y0 + low) * 0.5 + 9.0, z1 + 2.2), Kit.M.PAINT, paint(BOLD, 0.6))
		var gx: float = a + 1.6 if i % 2 == 0 else b - 1.6
		for t in [0.16, 0.80]:
			k.block(Vector3(gx - 1.0, lerpf(y0, low, float(t)) - 3.0, z1 - 0.4), Vector3(gx + 1.0, lerpf(y0, low, float(t)) + 3.0, z1 + 1.4), Kit.M.PAINT, paint(BOLD, 0.6))
	k.close()
	return m

# 도파관을 받치는 문틀 모양의 받침. ys 는 도파관의 밑면들이고 z 는 가운데, half 는 두 다리 사이의 반이다.
func rack(x: float, foot: float, ys: Array, z: float, half: float = 15.0) -> void:
	var top: float = 1e9
	for y in ys:
		top = minf(top, float(y))
	var was: int = k._p.size()
	for t in [-1.0, 1.0]:
		k.block(Vector3(x - 2.0, top - 13.0, z + half * float(t) - 1.6), Vector3(x + 2.0, foot - 1.0, z + half * float(t) + 1.6), Kit.M.PAINT, paint(BOLD, 0.5))
		k.block(Vector3(x - 6.0, foot - 2.0, z + half * float(t) - 6.0), Vector3(x + 6.0, foot, z + half * float(t) + 6.0), Kit.M.PAINT, paint(BOLD, 0.6))
	for y in ys:
		k.block(Vector3(x - 1.8, float(y), z - half), Vector3(x + 1.8, float(y) + 3.0, z + half), Kit.M.PAINT, paint(BOLD, 0.5))
	settle(was)
