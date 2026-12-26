extends "res://tools/bake/parts/Common.gd"

# 막 2 변전소의 부품. 전기가 흐르는 길을 따라 놓는다.
# 송전탑에서 온 전선이 철구에 걸려 내려오고, 단로기와 차단기와 변류기를 지나 벽을 뚫고 변압기로 간다.
#     const PowerParts: GDScript = preload("res://tools/bake/parts/Power.gd")      # 옛 그림의 방(scripts/gfx/rooms/Power.gd)이 Power 라는 이름을 쓰고 있어서 다르게 부른다
#     var w: RefCounted = PowerParts.new(kit)
#
# 치수의 근거: 154 kV 를 공기로 절연하는 옥외 변전소다. 상과 상 사이는 2.7 m, 애자는 2 m 안팎, 철구는 15 m 다. 1 m 는 32px 이다.
# 전기가 흐르는 쇠와 땅에 닿은 쇠 사이에는 언제나 애자가 하나 있다. 전선은 단자에서 단자로만 간다.
# 세 가닥(상)은 늘 함께 다닌다. 방의 길이를 따라가는 줄은 세 가닥을 앞뒤로 놓는다. 그래서 카메라가 지나가면 겹쳤던 것이 벌어진다.
# 애자와 전선은 어둡고 가늘다. 애자 위에 넓고 밝은 윗면을 두지 않는다. 밟을 수 있어 보이면 안 된다.

const WHITE: Color = Color(0.86, 1.0, 0.90)            # 형광등과 투광등이 비추는 빛(#dcebdd)
const TUBE: Color = Color(0.92, 1.0, 0.95)             # 켜진 유리
const GLAZE: Color = Color(0.066, 0.055, 0.049)        # 갈색 유약을 바른 자기. 게임 장치의 애자보다 어둡고 덜 붉다
const MAST: Color = Color(0.084, 0.097, 0.091)         # 아연을 올린 철골이 바래고 때 탄 색
const CASE: Color = Color(0.118, 0.138, 0.128)         # 조작함과 외함의 칠
const ALU: Color = Color(0.150, 0.158, 0.154)          # 바랜 알루미늄 도체
const WIRE: Color = Color(0.036, 0.040, 0.038)         # 늘어진 전선
const PHASES: Array[float] = [-125.0, -215.0, -305.0]  # 방을 따라가는 세 상이 놓이는 깊이
const SHELVES: Array[float] = [0.36, 0.66, 0.94]       # 케이블 홈의 받침 팔이 놓이는 높이(홈 깊이의 몫)

# ── 애자 ──────────────────────────────────────────────────

# 애자 하나. a 와 b 는 두 끝(쇠 모자의 바깥)이고 r 은 갓의 반지름이다. o 의 to 를 적으면 b 쪽으로 가면서 그 반지름으로 바뀐다.
# 갓 사이의 골은 짙은 몸통을 한 겹 더 둘러 깊어 보이게 한다. 둥근 것은 제 그늘을 스스로 드리우지 못한다.
# o: to(r), tint, pitch(갓의 간격), core(몸통의 비율 0.56), cap(쇠 모자의 길이 4)
func insulator(a: Vector3, b: Vector3, r: float, o: Dictionary = {}) -> void:
	var r1: float = float(o.get("to", r))
	var tint: Color = o.get("tint", GLAZE)
	var pitch: float = float(o.get("pitch", clampf(r * 0.60, 4.0, 7.0)))
	var core: float = float(o.get("core", 0.56))
	var cap: float = float(o.get("cap", 4.0))
	var d: Vector3 = (b - a).normalized()
	rod(a, a + d * cap, r * (core + 0.12), MAST * 1.1)
	rod(b - d * cap, b, r1 * (core + 0.12), MAST * 1.1)
	var from: Vector3 = a + d * cap
	var to: Vector3 = b - d * cap
	var n: int = 1 if absf(r - r1) < 0.8 else 3
	for i in n:
		var q0: Vector3 = from.lerp(to, float(i) / float(n))
		var q1: Vector3 = from.lerp(to, float(i + 1) / float(n))
		var w: float = lerpf(r, r1, (float(i) + 0.5) / float(n))
		var long_: float = (q1 - q0).length()
		var step: float = long_ / maxf(1.0, roundf(long_ / pitch))
		k.bar(Kit.S.PIPE, q0, q1, w, w, Kit.M.PAINT, {"tint": tint, "wear": 0.0, "r": 0.3, "a": Vector4(w * core, step, step * 0.19, 0.0), "b": Vector4(0.15, 0.0, 0.22, 0.0)})
		k.bar(Kit.S.CYL, q0, q1, w * core + 0.35, w * core + 0.35, Kit.M.PAINT, {"tint": tint * 0.42, "wear": 0.0, "r": 0.2})

# 매달린 애자 줄. at 은 걸이가 달린 자리이고 n 은 원반의 수다. 원반 하나가 4.9px 이다. 전선을 무는 자리를 돌려준다.
func hang(at: Vector3, n: int, r: float = 5.0) -> Vector3:
	var long_: float = 4.9 * float(n)
	var top: Vector3 = at + Vector3(0.0, 7.0, 0.0)
	var low: Vector3 = top + Vector3(0.0, long_, 0.0)
	rod(at, top, 0.9, MAST)
	k.bar(Kit.S.PIPE, top, low, r, r, Kit.M.PAINT, {"tint": GLAZE, "wear": 0.0, "r": 0.3, "a": Vector4(1.8, 4.9, 1.2, 0.0), "b": Vector4(0.15, 0.0, 0.22, 0.0)})
	rod(low, low + Vector3(0.0, 6.0, 0.0), 0.9, MAST)
	p.plate(low + Vector3(-5.0, 5.0, -1.6), low + Vector3(5.0, 8.2, 1.6), MAST)
	return low + Vector3(0.0, 7.0, 0.0)

# 전선을 당겨 잡는 애자 줄. a 에서 to 쪽으로 원반 n 개가 이어진다. 앞뒤로 뻗으므로 접힌 면에 담는다. 전선이 시작되는 자리를 돌려준다.
func strain(a: Vector3, to: Vector3, n: int, r: float = 5.0) -> Vector3:
	var d: Vector3 = (to - a).normalized()
	var q0: Vector3 = a + d * 8.0
	var q1: Vector3 = q0 + d * 4.9 * float(n)
	var end: Vector3 = q1 + d * 8.0
	_plane(Vector2(a.x, a.z), Vector2(end.x, end.z), minf(a.y, end.y) - r - 1.0, maxf(a.y, end.y) + r + 1.0)
	rod(a, q0, 0.9, MAST)
	k.bar(Kit.S.PIPE, q0, q1, r, r, Kit.M.PAINT, {"tint": GLAZE, "wear": 0.0, "r": 0.3, "a": Vector4(1.8, 4.9, 1.2, 0.0), "b": Vector4(0.15, 0.0, 0.22, 0.0)})
	rod(q1, end, 1.6, MAST)
	k.unfold()
	return end

# ── 전선과 도체 ────────────────────────────────────────────

# 단자에서 단자로 늘어진 전선. twin 을 적으면 두 가닥을 위아래로 그만큼 벌려 나란히 걸고 간격쇠를 물린다. 굵은 전류는 여러 가닥으로 나른다.
func wire(a: Vector3, b: Vector3, drop: float, r: float, twin: float = 0.0) -> void:
	if twin <= 0.0:
		p.sag(a, b, drop, r, WIRE)
		return
	for s in [-0.5, 0.5]:
		p.sag(a + Vector3(0.0, twin * float(s), 0.0), b + Vector3(0.0, twin * float(s), 0.0), drop, r, WIRE)
	if absf(a.z - b.z) > 4.0:
		return
	var n: int = maxi(1, int(a.distance_to(b) / 170.0))
	k.card(a.z)
	for i in n:
		var t: float = (float(i) + 0.5) / float(n) + 0.03 * float((i * 7) % 3 - 1)
		var at: Vector3 = a.lerp(b, t) + Vector3(0.0, drop * 4.0 * t * (1.0 - t), 0.0)
		k.block(at - Vector3(1.6, twin * 0.5 + 1.8, 1.4), at + Vector3(1.6, twin * 0.5 + 1.8, 1.4), Kit.M.PAINT, {"tint": MAST, "r": 0.4})
	k.uncard()

# 땅을 기는 굵은 전선. pts 는 지나는 자리이고 사이를 둥글게 잇는다. on 은 땅의 덩어리다. 반쯤 묻혀 있어서 땅의 윗면 그림에 함께 담긴다.
func lay(pts: Array, r: float, on: int, tint: Color = Color(0.022, 0.023, 0.023)) -> void:
	var line: Array = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[i]
		var c: Vector3 = pts[i + 1]
		var e: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		var n: int = maxi(2, int(b.distance_to(c) / 20.0))
		for j in n:
			line.append(b.cubic_interpolate(c, a, e, float(j) / float(n)))
	line.append(pts[-1])
	var down := Vector3(0.0, r - 2.7, 0.0)
	k.reopen(on)
	for i in line.size() - 1:
		k.bar(Kit.S.CYL, (line[i] as Vector3) + down, (line[i + 1] as Vector3) + down, r, r, Kit.M.RUBBER, {"tint": tint})
		k.put(Kit.S.BALL, (line[i + 1] as Vector3) + down, Vector3(r, r, r), Kit.M.RUBBER, {"tint": tint})
	k.close()

# ── 철구와 가대 ────────────────────────────────────────────

# 네 귀에 ㄱ자 강을 세우고 엇살로 엮은 기둥. 앞뒤 틀은 저마다의 깊이에, 양옆은 접힌 면에 놓아 카메라가 지나갈 때 속이 들여다보인다.
# x 와 z 는 가운데, half 는 폭의 반, step 은 엇살 한 칸이다. bold 는 살의 굵기의 배율이다. 멀리 선 것은 굵게 지어야 자글거리지 않는다.
func mast(x: float, y0: float, y1: float, z: float, half: float, step: float, bold: float = 1.0, tint: Color = MAST) -> void:
	var look: Dictionary = {"tint": tint, "wear": 0.35, "r": 0.2, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	var c: float = (y0 + y1) * 0.5
	var h: float = (y1 - y0) * 0.5
	for s in [-1.0, 1.0]:
		var q: float = z + half * float(s)
		k.card(q)
		k.put(Kit.S.TRUSS, Vector3(x, c, q), Vector3(h, half, 1.6 * bold), Kit.M.PAINT, look.merged({"rot": Vector3(0.0, 0.0, 90.0), "a": Vector4(step, 1.9 * bold, 1.0 * bold, 0.0)}))
		k.uncard()
		var e: float = x + half * float(s)
		k.fold(Vector2(e, z + half), Vector2(e, z - half), y0, y1)
		k.put(Kit.S.TRUSS, Vector3(e, c, z), Vector3(h, half, 1.6 * bold), Kit.M.PAINT, look.merged({"quat": Basis(Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(1.0, 0.0, 0.0)).get_rotation_quaternion(), "a": Vector4(step, 1.9 * bold, 1.0 * bold, 0.0)}))
		k.unfold()

# 문형 철구. xs 는 다리의 x 들, z 는 가운데의 깊이, top 은 보의 윗선, foot 은 땅이다. 보의 아랫선은 top + beam 이다.
# o: half(다리의 반 폭 20), beam(보의 높이 32), bold(1), over(보가 양 끝 다리 밖으로 나간 길이 14), spikes(피뢰침 [x, 길이] 의 배열)
func gantry(xs: Array, z: float, top: float, foot: float, o: Dictionary = {}) -> void:
	var half: float = float(o.get("half", 20.0))
	var tall: float = float(o.get("beam", 32.0))
	var bold: float = float(o.get("bold", 1.0))
	var over: float = float(o.get("over", 14.0))
	for x in xs:
		mast(float(x), top + tall, foot - 9.0, z, half, half * 1.9, bold)
		k.solid(Vector3(float(x) - half - 9.0, foot - 10.0, z - half - 9.0), Vector3(float(x) + half + 9.0, foot + 1.0, z + half + 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(0.0, 0.0, 0.9, 0.6), "r": 1.6}, {"sides": "tlr"})
	k.card(z)
	for e in o.get("spikes", []):
		rod(Vector3(float(e[0]), top + 6.0, z), Vector3(float(e[0]), top - float(e[1]) * 0.4, z), 1.7 * bold, MAST)
		rod(Vector3(float(e[0]), top - float(e[1]) * 0.4, z), Vector3(float(e[0]), top - float(e[1]), z), 1.0 * bold, MAST)
	k.uncard()
	var x0: float = float(xs[0]) - half - over
	var x1: float = float(xs[-1]) + half + over
	var n: float = maxf(1.0, roundf((x1 - x0) / (tall * 1.5)))
	for s in [-1.0, 1.0]:
		k.card(z + half * 0.8 * float(s))
		k.put(Kit.S.TRUSS, Vector3((x0 + x1) * 0.5, top + tall * 0.5, z + half * 0.8 * float(s)), Vector3((x1 - x0) * 0.5, tall * 0.5, 1.6 * bold), Kit.M.PAINT,
			{"tint": MAST, "wear": 0.35, "r": 0.2, "a": Vector4((x1 - x0) / n, 2.0 * bold, 1.1 * bold, 0.0), "b": Vector4(0.7, 0.0, 0.0, 0.0)})
		k.uncard()

# 설비를 얹는 가대. 앞쪽은 사람이 딛는 점검 발판이고, 그 뒤로 이어진 보가 설비를 받친다.
# 다리는 뒤쪽에만 서고 발판은 까치발로 앞에 내민다. 그래서 발판 밑을 지나는 데 걸리는 것이 없다. y 는 밟는 윗면, foot 은 땅, legs 는 다리의 x 들이다.
# rows 는 설비가 서는 깊이들(앞에서 뒤로)이다. 설비는 y - 5 에서 시작한다.
# kind 는 다리의 종류다. 얹는 것이 무거울수록 다리도 굵다: 0 엇살로 엮은 가는 기둥, 1 H 형강, 2 콘크리트 기둥과 보
func table(x0: float, x1: float, y: float, foot: float, rows: Array, legs: Array, kind: int = 1) -> void:
	const NEAR: float = -72.0
	var was: int = k._p.size()
	var back: float = float(rows[-1]) - 14.0
	_deck(x0, x1, y, -56.0, 6.4, {})
	p.railing(x0 + 1.0, x1 - 1.0, y, -53.0, 33.0, 58.0, Color(0.028, 0.030, 0.029), 1.2, true)
	var conc: Dictionary = {"tint": Parts.CONC_DARK * 0.72, "b": Vector4(0.0, 0.0, 0.9, 0.6), "r": 1.6, "wear": 0.6}
	for z in [NEAR, back]:
		if kind == 2:
			k.solid(Vector3(x0 + 6.0, y + 3.0, float(z) - 12.0), Vector3(x1 - 6.0, y + 25.0, float(z) + 12.0), Kit.M.CONCRETE, conc, {"sides": "tlr"})
		else:
			p.beam(Vector3(x0 + 4.0, y + 9.0, float(z)), Vector3(x1 - 4.0, y + 9.0, float(z)), 5.0, 7.0, MAST * 0.8, 0.4, 90.0)
	for z in rows:
		k.solid(Vector3(x0 + 4.0, y - 5.0, float(z) - 8.0), Vector3(x1 - 4.0, y + 2.0, float(z) + 8.0), Kit.M.PAINT, {"tint": MAST * 0.62, "wear": 0.3, "r": 0.5, "b": Vector4(0.7, 0.0, 0.0, 1.0)}, {"sides": "t"})
		k.block(Vector3(x0 + 4.0, y - 7.6, float(z) + 7.0), Vector3(x1 - 4.0, y - 4.6, float(z) + 8.4), Kit.M.PAINT, {"tint": MAST * 0.5, "wear": 0.0, "r": 0.3, "b": Vector4(0.7, 0.0, 0.0, 1.0)})      # ㄷ자 강의 앞 날개. 보의 윗면이 등을 되비쳐 밟는 턱처럼 희어지므로 보는 쪽에서 가린다
	for e in legs:
		var x: float = float(e)
		bar(Vector3(x, y + 9.0, NEAR), Vector3(x, y + 9.0, back), 3.4, 6.0, MAST * 0.7)
		bar(Vector3(x, y + 7.0, NEAR + 6.0), Vector3(x, y + 7.0, 0.0), 2.2, 3.4, MAST * 0.6)
		bar(Vector3(x, y + 54.0, NEAR + 5.0), Vector3(x, y + 9.0, -10.0), 1.8, 2.2, MAST * 0.66)
		for z in [NEAR, back]:
			if kind == 2:
				k.solid(Vector3(x - 13.0, y + 24.0, float(z) - 12.0), Vector3(x + 13.0, foot + 1.0, float(z) + 12.0), Kit.M.CONCRETE, conc, {"sides": "lr"})
				continue
			if kind == 0:
				mast(x, y + 14.0, foot - 10.0, float(z), 8.0, 19.0, 0.8)
			else:
				p.beam(Vector3(x, y + 14.0, float(z)), Vector3(x, foot - 10.0, float(z)), 6.4, 6.4, MAST * 0.8, 0.4)
			k.solid(Vector3(x - 14.0, foot - 11.0, float(z) - 14.0), Vector3(x + 14.0, foot + 1.0, float(z) + 14.0), Kit.M.CONCRETE, conc, {"sides": "tlr"})
		if kind != 2:
			rod(Vector3(x, foot - 20.0, back + 4.0), Vector3(x, y + 24.0, NEAR - 4.0), 1.3, MAST * 0.6)
	if kind != 2:
		for i in legs.size() - 1:
			var a: float = float(legs[i])
			var b: float = float(legs[i + 1])
			rod(Vector3(a, foot - 18.0, back - 1.5), Vector3(b, y + 24.0, back - 1.5), 1.4, MAST * 0.7)
			rod(Vector3(b, foot - 18.0, back + 1.5), Vector3(a, y + 24.0, back + 1.5), 1.4, MAST * 0.7)
	settle(was)

# 설비 하나를 올려 두는 강관 받침. 콘크리트 기초 위에 선다. top 은 받침의 윗면이고 설비는 여기서 시작한다.
# 앞면 한 장에 담으므로 기초를 앞뒤로 얇게 짓는다. 두꺼우면 비켜서 볼 때 기초에 눌린 검은 땅이 옆으로 비어져 나온다.
func perch(x: float, top: float, foot: float, z: float, r: float = 5.0) -> void:
	k.card(z)
	rod(Vector3(x, top + 2.0, z), Vector3(x, foot - 8.0, z), r, MAST * 0.8)
	p.plate(Vector3(x - r * 2.1, top, z - r * 2.1), Vector3(x + r * 2.1, top + 2.6, z + r * 2.1), MAST * 0.8)
	p.plate(Vector3(x - r * 1.9, foot - 10.6, z - r), Vector3(x + r * 1.9, foot - 8.0, z + r), MAST * 0.7)
	k.block(Vector3(x - r * 2.6, foot - 8.4, z - r * 1.1), Vector3(x + r * 2.6, foot + 1.0, z + r * 1.1), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "b": Vector4(0.0, 0.0, 0.9, 0.6), "r": 1.4})
	k.uncard()

# 설비를 움직이는 조작함. 가대 밑에 서고 위로는 축과 전선관이 가대까지 올라간다. 무거운 설비일수록 함도 크다. z 는 앞면, up 은 축이 닿는 높이다.
func control(x0: float, x1: float, foot: float, z: float, high: float, up: float) -> void:
	k.solid(Vector3(x0 - 5.0, foot - 9.0, z - 30.0), Vector3(x1 + 5.0, foot + 1.0, z + 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(0.0, 0.0, 0.9, 0.6), "r": 1.2}, {"sides": "tlr"})
	p.cabinet(Vector3(x0, foot - 9.0 - high, z - 26.0), Vector3(x1, foot - 9.0, z), CASE * 0.8)
	k.card(z - 13.0)
	rod(Vector3(lerpf(x0, x1, 0.34), foot - 9.0 - high, z - 13.0), Vector3(lerpf(x0, x1, 0.34), up, z - 13.0), 1.5, MAST)
	rod(Vector3(lerpf(x0, x1, 0.74), foot - 9.0 - high, z - 13.0), Vector3(lerpf(x0, x1, 0.74), up, z - 13.0), 2.4, MAST * 0.8)
	k.uncard()

# ── 설비 ──────────────────────────────────────────────────
# 모두 한 상이다. y 는 받침의 윗면이고, [왼쪽 단자, 오른쪽 단자] 를 돌려준다. s 는 크기의 배율이다.

# 단로기. 애자 둘이 저마다 팔을 들고 있고 두 팔이 가운데에서 만난다. 전기가 지나는 동안에는 닫혀 있고, 사람이 손댈 때 벌려서 끊어진 것을 눈으로 보여 준다.
func disconnector(xa: float, xb: float, y: float, z: float, h: float, r: float) -> Array:
	var top: float = y - 8.0 - h - 4.0
	var mid: float = (xa + xb) * 0.5
	k.card(z)
	k.block(Vector3(xa - 15.0, y - 8.0, z - 6.0), Vector3(xb + 15.0, y, z + 6.0), Kit.M.PAINT, {"tint": MAST * 0.7, "wear": 0.3, "r": 0.6, "b": Vector4(0.7, 0.0, 0.0, 1.0)})
	for x in [xa, xb]:
		insulator(Vector3(float(x), y - 8.0, z), Vector3(float(x), y - 8.0 - h, z), r)
		rod(Vector3(float(x), y - 8.0 - h, z), Vector3(float(x), top - 3.0, z), r * 0.55, ALU * 0.8)
	for e in [[xa, 1.0], [xb, -1.0]]:
		var x: float = float(e[0])
		var t: float = float(e[1])
		rod(Vector3(x, top, z), Vector3(mid + 5.0 * t, top, z), 1.9, ALU)
		rod(Vector3(x, top, z), Vector3(x - 15.0 * t, top - 2.0, z), 1.7, ALU)
	p.plate(Vector3(mid - 8.0, top - 3.4, z - 2.4), Vector3(mid + 8.0, top + 3.4, z + 2.4), ALU * 0.8)
	k.uncard()
	return [Vector3(xa - 15.0, top - 2.0, z), Vector3(xb + 15.0, top - 2.0, z)]

# 차단기. 아래 애자가 땅에서 띄우고 위의 굵은 애자 속에서 전기를 끊는다. 두 애자 사이의 이음쇠와 맨 위의 모자가 단자다.
func breaker(x: float, y: float, z: float, s: float = 1.0) -> Array:
	k.card(z)
	rod(Vector3(x, y - 13.0 * s, z), Vector3(x, y, z), 6.6 * s, MAST * 0.8)
	rod(Vector3(x, y - 16.0 * s, z), Vector3(x, y - 13.0 * s, z), 9.6 * s, MAST)
	insulator(Vector3(x, y - 16.0 * s, z), Vector3(x, y - 78.0 * s, z), 9.6 * s)
	rod(Vector3(x, y - 88.0 * s, z), Vector3(x, y - 78.0 * s, z), 9.4 * s, ALU * 0.75)
	p.plate(Vector3(x - 25.0 * s, y - 85.6 * s, z - 3.4), Vector3(x - 6.0 * s, y - 81.6 * s, z + 3.4), ALU * 0.8)
	insulator(Vector3(x, y - 88.0 * s, z), Vector3(x, y - 156.0 * s, z), 12.8 * s)
	rod(Vector3(x, y - 166.0 * s, z), Vector3(x, y - 156.0 * s, z), 10.8 * s, ALU * 0.75)
	k.put(Kit.S.BALL, Vector3(x, y - 166.0 * s, z), Vector3(10.4 * s, 4.4 * s, 10.4 * s), Kit.M.PAINT, {"tint": ALU * 0.7, "wear": 0.3})
	p.plate(Vector3(x + 7.0 * s, y - 163.6 * s, z - 3.4), Vector3(x + 26.0 * s, y - 159.6 * s, z + 3.4), ALU * 0.8)
	k.uncard()
	return [Vector3(x - 24.0 * s, y - 83.6 * s, z), Vector3(x + 25.0 * s, y - 161.6 * s, z)]

# 변류기. 아래로 갈수록 굵은 애자 위에 둥근 머리가 얹혀 있고 굵은 도체가 머리를 옆으로 꿰뚫는다. 머리 속에서 흐르는 전기의 양을 잰다.
func meter(x: float, y: float, z: float, s: float = 1.0) -> Array:
	var up: float = y - 118.0 * s
	k.card(z)
	k.block(Vector3(x - 14.0 * s, y - 17.0 * s, z - 14.0 * s), Vector3(x + 14.0 * s, y, z + 14.0 * s), Kit.M.PAINT, {"tint": CASE * 0.8, "wear": 0.4, "r": 1.0, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
	p.plate(Vector3(x + 2.0 * s, y - 14.0 * s, z + 14.0 * s), Vector3(x + 12.0 * s, y - 3.0 * s, z + 15.6 * s), CASE)
	insulator(Vector3(x, y - 17.0 * s, z), Vector3(x, y - 97.0 * s, z), 14.0 * s, {"to": 10.5 * s})
	rod(Vector3(x, y - 102.0 * s, z), Vector3(x, y - 97.0 * s, z), 12.0 * s, MAST)
	rod(Vector3(x, y - 130.0 * s, z), Vector3(x, y - 102.0 * s, z), 17.0 * s, CASE * 1.1, Kit.M.PAINT, {"wear": 0.3, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
	k.put(Kit.S.BALL, Vector3(x, y - 130.0 * s, z), Vector3(17.0 * s, 7.0 * s, 17.0 * s), Kit.M.PAINT, {"tint": CASE, "wear": 0.3, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
	rod(Vector3(x - 36.0 * s, up, z), Vector3(x + 36.0 * s, up, z), 4.0 * s, ALU)
	for t in [-1.0, 1.0]:
		rod(Vector3(x + 17.0 * s * float(t), up, z), Vector3(x + 21.0 * s * float(t), up, z), 7.4 * s, MAST)
	k.uncard()
	return [Vector3(x - 35.0 * s, up, z), Vector3(x + 35.0 * s, up, z)]

# 도체를 받치는 애자 하나. top 은 도체가 얹히는 높이다.
func prop(x: float, y: float, z: float, top: float, r: float) -> Vector3:
	k.card(z)
	rod(Vector3(x, y - 4.0, z), Vector3(x, y, z), r * 1.1, MAST)
	insulator(Vector3(x, y - 4.0, z), Vector3(x, top + 5.0, z), r)
	p.plate(Vector3(x - r * 0.8, top + 1.0, z - 3.0), Vector3(x + r * 0.8, top + 5.0, z + 3.0), ALU * 0.8)
	k.uncard()
	return Vector3(x, top, z)

# 벽을 뚫고 나온 부싱. 벽의 앞면 x 에서 dir 쪽(-1 왼쪽)으로 long_ 만큼 나온다. 벽에 닿는 테가 볼트로 죄어 있고 끝으로 갈수록 가늘다. 끝의 단자를 돌려준다.
func through(x: float, y: float, z: float, long_: float, r: float, dir: float = -1.0) -> Vector3:
	var a := Vector3(x, y, z)
	var d := Vector3(dir, 0.0, 0.0)
	k.card(z)
	rod(a, a + d * 7.0, r * 1.46, MAST * 1.1)
	for i in 8:
		var w: float = TAU * (float(i) + 0.5) / 8.0
		var c: Vector3 = a + d * 7.0 + Vector3(0.0, cos(w), sin(w)) * r * 1.24
		rod(c, c + d * 2.4, 1.3, MAST * 0.8)
	rod(a + d * 7.0, a + d * 16.0, r * 0.86, CASE)
	insulator(a + d * 16.0, a + d * long_, r, {"to": r * 0.72, "cap": 6.0})
	rod(a + d * long_, a + d * (long_ + 14.0), r * 0.30, ALU)
	k.uncard()
	return a + d * (long_ + 12.0)

# ── 땅 밑 ──────────────────────────────────────────────────

# 전선을 모아 보내는 홈. 앞이 잘려 속이 보인다. 뒷벽에 박은 받침마다 전선이 층층이 얹혀 있다. y 는 밟는 윗면, z 는 바닥 앞 끝의 깊이다.
# 돌려주는 것은 홈의 밑바닥판 아랫면의 높이다. o: deep(홈의 깊이 58), many(층마다 전선의 수의 배열), fat(전선 굵기의 배율 1), walls(홈을 막은 벽의 x 들), split(참이면 앞의 케이블과 뒤의 케이블을 두 장에 나눠 담는다. 깊은 홈에 쓴다)
func trough(x0: float, x1: float, y: float, z: float, o: Dictionary = {}) -> float:
	var deep: float = float(o.get("deep", 58.0))
	var top: float = y + 9.0
	var low: float = top + deep
	var back: float = z - 56.0
	var split: bool = bool(o.get("split", false))
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z))
	var wall: Dictionary = {"tint": Parts.CONC_DARK * 0.60, "b": Vector4(132.0, 0.1, 0.9, 0.9), "wear": 0.4, "r": 0.6}
	k.solid(Vector3(x0, top - 4.0, back - 10.0), Vector3(x1, low + 2.0, back), Kit.M.CONCRETE, wall, {"sides": ""})
	k.solid(Vector3(x0, low, back), Vector3(x1, low + 11.0, z - 2.0), Kit.M.CONCRETE, wall, {"sides": "t"})
	k.solid(Vector3(x0, top - 3.0, back), Vector3(x1, top + 1.0, z - 6.0), Kit.M.CONCRETE, wall, {"sides": ""})
	for e in o.get("walls", []):
		k.solid(Vector3(float(e) - 5.0, top, back), Vector3(float(e) + 5.0, low, z - 3.0), Kit.M.CONCRETE, wall, {"sides": "lr"})
	k.card(z - 26.0 if not split else z - 42.0)
	var at: Array = [x0]
	while float(at[-1]) < x1 - 60.0:      # 받침. 벽에 선 기둥 하나에 팔이 셋이다. 자리가 고르지 않다
		at.append(float(at[-1]) + d.randf_range(92.0, 176.0))
	for e in at:
		var x: float = float(e)
		k.block(Vector3(x - 2.4, top + 4.0, back), Vector3(x + 2.4, low - 1.0, back + 4.0), Kit.M.PAINT, {"tint": MAST * 0.9, "wear": 0.6})
		for q in SHELVES:
			k.block(Vector3(x - 1.7, top + deep * float(q), back), Vector3(x + 1.7, top + deep * float(q) + 3.0, z - 14.0), Kit.M.PAINT, {"tint": MAST * 0.9, "wear": 0.6})
	for i in SHELVES.size():
		var q: float = z - 18.0
		for j in int((o.get("many", [3, 4, 3]) as Array)[i]):
			var r: float = d.randf_range(1.7, 3.9) * float(o.get("fat", 1.0))
			var tint: Color = Color(0.058, 0.064, 0.061) * d.randf_range(0.55, 1.7)
			if q - r * 2.0 < back + 4.5:      # 선반이 다 찼다. 더 놓으면 뒷벽 속에 묻힌다
				break
			if split:
				k.card(z - 16.0 if q - r > back + 26.0 else z - 42.0)
			for n in at.size() - 1:      # 받침과 받침 사이에서 저마다 다르게 처진다
				p.sag(Vector3(float(at[n]), top + deep * SHELVES[i] - r, q - r), Vector3(float(at[n + 1]), top + deep * SHELVES[i] - r, q - r), d.randf_range(0.8, 5.5), r, tint)
			q -= r * 2.0 + d.randf_range(0.2, 4.0)
	k.uncard()
	return low + 11.0

# ── 먼 송전선 ──────────────────────────────────────────────

# 두 송전탑 사이의 전선. 깊이가 크게 다른 두 점을 접힌 면에 담으므로 카메라가 지나가도 양 끝이 탑에 매여 있다. haze 는 공기에 묻히는 정도다.
func span(a: Vector3, b: Vector3, drop: float, r: float, haze: float) -> void:
	var d: Vector3 = b - a
	var half: float = Vector2(d.x, d.z).length() * 0.5
	var rise: float = d.y * 0.5
	var hy: float = drop * 0.5 + absf(rise) + r
	var c: Vector3 = (a + b) * 0.5 + Vector3(0.0, drop * 0.5, 0.0)
	# 면을 모로 보게 되는 카메라의 자리에서 먼 쪽 끝에서 굽는다. 도구가 고르는 자리에서는 폭이 1px 로 구워지는 수가 있다
	var cross: float = a.x + (b.x - a.x) * (Kit.EYE_D - a.z) / minf(b.z - a.z, -1.0)
	var eye: float = float(k.view[0]) if absf(cross - float(k.view[0])) > absf(cross - float(k.view[1])) else float(k.view[1])
	k.fold(Vector2(a.x, a.z), Vector2(b.x, b.z), c.y - hy - r * 2.0, c.y + hy + r * 2.0, eye)
	k.put(Kit.S.CABLE, c, Vector3(half, hy, r + 0.2), Kit.M.FAR, {"rot": Vector3(0.0, -rad_to_deg(atan2(d.z, d.x)), 0.0), "tint": Color(0.05, 0.05, 0.05), "a": Vector4(r, rise, 0.0, 0.0), "b": Vector4(haze, 0.8, 0.0, 0.0), "r": 0.1})
	k.unfold()

# ── 변압기 마당 ────────────────────────────────────────────

# 방열기 한 벌. 얇은 판이 앞뒤로 나란히 서 있고 뜨거운 기름이 위의 관으로 들어가 식어서 아래의 관으로 나온다.
# z1 은 앞 끝, z0 은 뒤 끝이다. 판 사이는 속을 막은 어두운 틈이라 카메라가 비켜서도 뒤가 비치지 않는다.
# o: pitch(판의 간격 6), tint, legs(땅. 적으면 틀을 세워 따로 선 방열기가 된다)
func radiator(x0: float, x1: float, y0: float, y1: float, z1: float, z0: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", CASE)
	var n: int = maxi(3, int(roundf((x1 - x0) / float(o.get("pitch", 6.0)))))
	var d: RandomNumberGenerator = dice(Vector3(x0, y0, z1))
	k.mass(Vector3(x0, y0, z0), Vector3(x1, y1, z1), {"sides": "lrt", "tol": 7.0})      # 핀 사이로 속의 어두운 몸이 보이도록 윗면의 그림이 4px 아래까지 담는다
	k.block(Vector3(x0 + 0.4, y0 + 4.0, z0), Vector3(x1 - 0.4, y1 - 4.0, z1 - 19.0), Kit.M.PAINT, {"tint": tint * 0.45, "wear": 0.2, "r": 0.4})
	for i in n + 1:
		var x: float = lerpf(x0 + 0.9, x1 - 0.9, float(i) / float(n))
		k.block(Vector3(x - 0.9, y0 + 1.0, z0), Vector3(x + 0.9, y1 - 1.0, z1 - d.randf_range(0.0, 1.0)), Kit.M.PAINT, {"tint": tint * d.randf_range(0.82, 1.08), "wear": 0.35, "r": 0.8, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	k.block(Vector3(x0, y0 - 0.6, z0), Vector3(x1, y0 + 1.6, z1 + 0.4), Kit.M.PAINT, {"tint": tint * 0.34, "wear": 0.0, "r": 0.5, "b": Vector4(0.4, 0.0, 0.0, 1.0)})      # 핀의 윗변을 덮는 어두운 빗물막이. 덮지 않으면 카메라가 비켜섰을 때 앞뒤로 뻗은 가는 윗변이 이어진 줄이 아니라 자글거리는 점으로 보인다
	k.close()
	if not o.has("legs"):
		return
	var foot: float = float(o["legs"])
	for x in [x0 + 12.0, x1 - 12.0]:
		k.solid(Vector3(float(x) - 5.0, y1 - 3.0, z1 - 26.0), Vector3(float(x) + 5.0, foot, z1 - 14.0), Kit.M.PAINT, {"tint": MAST * 0.7, "wear": 0.4}, {"sides": "lr"})
	k.solid(Vector3(x0 - 8.0, foot - 8.0, z0 - 6.0), Vector3(x1 + 8.0, foot + 1.0, z1 + 6.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "b": Vector4(0.0, 0.0, 0.9, 0.7), "r": 1.4}, {"sides": "tlr"})

# 변압기 위에 선 부싱 하나. tilt 는 옆으로 기운 각도(도)다. 세 상의 끝이 서로 멀어지게 부챗살로 벌려 세운다. 끝의 단자를 돌려준다.
func bushing(at: Vector3, tilt: float, long_: float, r: float, crown: bool = false) -> Vector3:
	var d := Vector3(sin(deg_to_rad(tilt)), -cos(deg_to_rad(tilt)), 0.0)
	var a: Vector3 = at + d * (r * 1.7 + 4.0)
	var b: Vector3 = a + d * long_
	k.card(at.z)
	rod(at - d * 6.0, at + d * r * 1.7, r * 1.7, CASE * 0.8)
	rod(at + d * r * 1.7, a, r * 2.05, MAST)
	insulator(a, b, r, {"to": r * 0.66, "cap": 5.0})
	rod(b, b + d * 11.0, r * 0.28, ALU)
	if crown:      # 높은 전압에서 번지는 빛을 막는 둥근 테
		k.bar(Kit.S.TUBE, b - d * 1.6, b + d * 1.6, r * 1.34, r * 1.34, Kit.M.PAINT, {"tint": ALU * 0.8, "wear": 0.2, "a": Vector4(2.0, 0.0, 0.0, 0.0)})
	k.uncard()
	return b + d * 10.0

# 기름통. 몸통의 기름이 뜨거워져 불어나면 여기로 올라온다. 누운 통 하나를 다리 둘이 받치고 가는 관이 몸통으로 내려간다. floor_y 는 몸통의 윗면이다.
func oil_drum(x0: float, x1: float, y: float, z: float, r: float, floor_y: float, pipe_x: float) -> void:
	var tint: Color = CASE * 0.92
	k.barrel(x0, x1, y, z, r)
	rod(Vector3(x0, y, z), Vector3(x1, y, z), r, tint, Kit.M.PAINT, {"wear": 0.22, "b": Vector4(0.9, 0.0, 0.0, 1.0), "takes": true})
	for t in [0.17, 0.80]:
		var x: float = lerpf(x0, x1, float(t))
		rod(Vector3(x - 3.0, y, z), Vector3(x + 3.0, y, z), r + 1.3, MAST * 0.8)
	k.unfold()
	for s in [-1.0, 1.0]:      # 양 끝의 막음판과 기름의 양을 보는 둥근 창
		var x: float = x0 if float(s) < 0.0 else x1
		k.fold(Vector2(x, z + r), Vector2(x, z - r), y - r, y + r, NAN, float(s))
		rod(Vector3(x - 0.8, y, z), Vector3(x + 0.8, y, z), r, tint * 0.8, Kit.M.PAINT, {"wear": 0.5})
		rod(Vector3(x - 1.6, y - r * 0.2, z), Vector3(x + 1.6, y - r * 0.2, z), r * 0.34, MAST * 0.6)
		k.unfold()
	k.card(z)
	for t in [0.17, 0.80]:
		var x: float = lerpf(x0, x1, float(t))
		p.plate(Vector3(x - 4.0, y + r * 0.7, z - 6.0), Vector3(x + 4.0, floor_y + 1.0, z + 6.0), MAST * 0.8)
	rod(Vector3(pipe_x, y + r * 0.8, z), Vector3(pipe_x, floor_y + 1.0, z), 3.0, MAST)
	p.plate(Vector3(pipe_x - 6.0, y + r + (floor_y - y - r) * 0.35, z - 4.0), Vector3(pipe_x + 6.0, y + r + (floor_y - y - r) * 0.35 + 11.0, z + 4.0), CASE * 0.7)
	k.uncard()

# 대형 변압기의 몸통. 앞면에 보강재가 서고 기초 위에 얹혀 있다. z1 은 앞면, z0 은 뒷면이다.
# o: ribs(보강재의 x 들), box([x0, x1] 몸통에 붙은 단자함), ladder(사다리의 x. 요원이 지나는 바로 뒤의 것에는 달지 않는다. 타고 오를 수 있는 줄 안다), low([x, x, ...] 저압 전선이 땅으로 내려가는 x 들)
func transformer(x0: float, x1: float, top: float, foot: float, z1: float, z0: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", CASE)
	k.solid(Vector3(x0 - 20.0, foot - 9.0, z0 - 14.0), Vector3(x1 + 20.0, foot + 1.0, z1 + 18.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(0.0, 0.0, 0.9, 0.7), "r": 1.6, "takes": true}, {"sides": "tlr"})
	k.card(z1 - 8.0)
	k.block(Vector3(x0 + 12.0, foot - 22.0, z1 - 14.0), Vector3(x1 - 12.0, foot - 9.0, z1 - 8.0), Kit.M.PAINT, {"tint": DEEP, "wear": 0.6})
	k.uncard()
	k.mass(Vector3(x0, top, z0), Vector3(x1, foot - 20.0, z1), {"sides": "lrt"})
	k.block(Vector3(x0, top, z0), Vector3(x1, foot - 20.0, z1), Kit.M.PAINT, {"tint": tint, "wear": 0.24, "r": 2.2, "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
	k.block(Vector3(x0, top - 1.6, z0), Vector3(x1, top, z1), Kit.M.PAINT, {"tint": DEEP, "wear": 0.4, "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	k.close()
	k.card(z1 + 6.0)
	for e in o.get("ribs", []):
		k.block(Vector3(float(e) - 3.2, top + 10.0, z1), Vector3(float(e) + 3.2, foot - 26.0, z1 + 6.0), Kit.M.PAINT, {"tint": tint * 0.92, "wear": 0.26, "r": 0.8, "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	k.block(Vector3(x0 - 5.0, top - 2.0, z1), Vector3(x1 + 5.0, top + 6.0, z1 + 6.0), Kit.M.PAINT, {"tint": tint * 0.24, "wear": 0.1, "r": 0.8, "b": Vector4(0.9, 0.0, 0.0, 1.0)})      # 밟는 턱으로 보이지 않게 먼지도 앉지 않은 검은 테로 둔다
	k.block(Vector3(x0 - 3.0, foot - 30.0, z1), Vector3(x1 + 3.0, foot - 20.0, z1 + 6.0), Kit.M.PAINT, {"tint": tint * 0.5, "wear": 0.6, "r": 0.8})
	var x: float = x0 + 6.0
	while x < x1:      # 뚜껑의 테를 죈 볼트
		k.put(Kit.S.CYL, Vector3(x, top + 2.0, z1 + 6.4), Vector3(1.3, 0.8, 1.3), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": tint * 0.34})
		x += 15.0
	k.uncard()
	if o.has("box"):
		var b: Array = o["box"]
		p.cabinet(Vector3(float(b[0]), foot - 104.0, z1 + 2.0), Vector3(float(b[1]), foot - 44.0, z1 + 24.0), tint * 0.82)
		_hood(float(b[0]), float(b[1]), foot - 104.0, z1 + 2.0, z1 + 24.0)
	if o.has("ladder"):
		p.ladder(float(o["ladder"]), top - 26.0, foot - 12.0, z1 + 12.0, 8.0, MAST)
	if o.has("low"):
		var low: Array = o["low"]
		k.solid(Vector3(float(low[0]) - 13.0, top + 34.0, z1), Vector3(float(low[-1]) + 13.0, top + 74.0, z1 + 24.0), Kit.M.PAINT, {"tint": tint * 0.7, "wear": 0.5, "r": 1.0, "b": Vector4(0.9, 0.0, 0.0, 0.0)}, {"sides": "lr"})
		_hood(float(low[0]) - 13.0, float(low[-1]) + 13.0, top + 34.0, z1, z1 + 24.0)
		k.card(z1 + 13.0)
		for e in low:
			rod(Vector3(float(e), top + 74.0, z1 + 13.0), Vector3(float(e), top + 80.0, z1 + 13.0), 6.4, MAST)
			rod(Vector3(float(e), top + 78.0, z1 + 13.0), Vector3(float(e), foot - 7.0, z1 + 13.0), 4.4, Color(0.026, 0.027, 0.027), Kit.M.RUBBER)
		k.uncard()

# 바로 앞에 지은 함의 윗면을 덮는 검은 빗물막이. 없으면 윗면에 앉은 먼지가 등을 받아, 발판 밑에 매달린 함이 딛고 오를 턱처럼 보인다.
func _hood(x0: float, x1: float, y: float, z0: float, z1: float) -> void:
	k.reopen(k.masses.size() - 1)
	k.block(Vector3(x0 - 0.4, y - 0.8, z0), Vector3(x1 + 0.4, y + 1.8, z1 + 1.2), Kit.M.PAINT, {"tint": MAST * 0.5, "wear": 0.0, "r": 0.4, "b": Vector4(0.4, 0.0, 0.0, 1.0)})
	k.close()

# 변압기와 변압기 사이의 방화벽. 앞뒤로 길게 서고, 카메라가 지나가면 양옆의 면이 차례로 드러난다.
func firewall(x0: float, x1: float, top: float, foot: float, z1: float, z0: float, seed_: int) -> void:
	var skin: Dictionary = {"tint": Parts.CONC * 0.78, "b": Vector4(112.0, 98.0, 0.9, 0.6), "wear": 0.32, "r": 0.9, "seed": seed_, "takes": true}
	k.mass(Vector3(x0, top, z0), Vector3(x1, foot, z1), {"sides": "lrt"})
	k.block(Vector3(x0, top, z0), Vector3(x1, foot, z1), Kit.M.CONCRETE, skin)
	k.block(Vector3(x0, top - 1.6, z0), Vector3(x1, top, z1), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.34, "b": Vector4(0.0, 0.0, 0.9, 0.8), "r": 0.6})
	k.close()

# 몸통이나 벽에 매인 점검 발판. 앞으로 내민 판을 뒤의 보와 비스듬한 살이 받친다. 다리가 땅에 닿지 않으므로 밑을 지나는 데 걸리는 것이 없다.
# at 은 받침의 x 들, wall 은 받침이 박힌 면의 깊이, stand 는 받침이 딛고 선 높이다(적지 않으면 벽에 박힌다).
func gallery(x0: float, x1: float, y: float, at: Array, wall: float, stand_: float = NAN) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, -56.0, 6.4, {})
	p.railing(x0 + 1.0, x1 - 1.0, y, -53.0, 33.0, 58.0, Color(0.028, 0.030, 0.029), 1.2, true)
	p.beam(Vector3(x0 + 3.0, y + 9.0, -52.0), Vector3(x1 - 3.0, y + 9.0, -52.0), 4.0, 6.0, MAST * 0.7, 0.4, 90.0)
	for e in at:
		var x: float = float(e)
		bar(Vector3(x, y + 8.0, 0.0), Vector3(x, y + 8.0, wall), 3.0, 5.0, MAST * 0.7)
		bar(Vector3(x, y + 9.0, -8.0), Vector3(x, y + minf(82.0, -wall * 0.62), wall), 2.2, 2.6, MAST * 0.66)
		if not is_nan(stand_):
			k.card(wall - 8.0)
			p.plate(Vector3(x - 4.0, y + 6.0, wall - 12.0), Vector3(x + 4.0, stand_ + 1.0, wall - 4.0), MAST * 0.7)
			k.uncard()
	settle(was)

# 벽의 옆면(x = wall)에서 옆으로 내민 발판. 세모 까치발 둘이 벽을 물고, 그 위에 얹은 장선이 판을 앞으로 내민다. 위에서는 당김대가 문다.
# 벽은 판보다 뒤에서 끝나므로 까치발은 벽이 있는 깊이(z 둘)에 선다. dir 은 벽에서 나온 쪽이다.
func wing(x0: float, x1: float, y: float, wall: float, dir: float, z: Array = [-86.0, -128.0]) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, -56.0, 6.4, {})
	p.railing(x0 + 1.0, x1 - 1.0, y, -53.0, 33.0, 58.0, Color(0.028, 0.030, 0.029), 1.2, true)
	var out: float = x1 - 14.0 if dir > 0.0 else x0 + 14.0
	for q in z:
		p.beam(Vector3(wall, y + 14.0, float(q)), Vector3(out, y + 14.0, float(q)), 6.0, 8.0, MAST * 0.8, 0.4, 90.0)
		k.card(float(q))
		bar(Vector3(wall, y + 104.0, float(q)), Vector3(out - 8.0 * dir, y + 18.0, float(q)), 4.0, 5.0, MAST * 0.8)
		p.plate(Vector3(minf(wall, wall + 3.0 * dir), y + 90.0, float(q) - 9.0), Vector3(maxf(wall, wall + 3.0 * dir), y + 116.0, float(q) + 9.0), MAST)
		rod(Vector3(wall, y - 92.0, float(q)), Vector3(out - 6.0 * dir, y + 8.0, float(q)), 1.7, MAST)
		p.plate(Vector3(minf(wall, wall + 3.0 * dir), y - 102.0, float(q) - 8.0), Vector3(maxf(wall, wall + 3.0 * dir), y - 82.0, float(q) + 8.0), MAST)
		k.uncard()
	for i in 3:
		var x: float = lerpf(wall + 16.0 * dir, out, [0.08, 0.46, 0.96][i])
		bar(Vector3(x, y + 7.0, 2.0), Vector3(x, y + 7.0, float(z[-1]) - 5.0), 3.0, 5.0, MAST * 0.7)
	settle(was)

# 저압 모선을 담은 덕트. 변압기에서 나온 굵은 전류가 배전반까지 이 네모난 관 속으로 간다. 이음마다 볼트로 죈 테가 있고 기둥이 군데군데 받친다.
func bus_duct(x0: float, x1: float, y0: float, y1: float, z1: float, z0: float, foot: float, legs: Array) -> void:
	k.mass(Vector3(x0, y0, z0), Vector3(x1, y1, z1), {"sides": "tb"})
	k.block(Vector3(x0, y0, z0), Vector3(x1, y1, z1), Kit.M.PAINT, {"tint": CASE * 0.95, "wear": 0.2, "r": 1.6, "b": Vector4(0.9, 0.0, 0.0, 0.4), "takes": true})
	k.block(Vector3(x0, y0 - 1.4, z0), Vector3(x1, y0, z1), Kit.M.PAINT, {"tint": DEEP, "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	k.close()
	k.card(z1 + 4.0)
	var x: float = x0 + 58.0
	var i: int = 0
	while x < x1 - 20.0:
		p.plate(Vector3(x - 4.0, y0 - 4.0, z1 - 2.0), Vector3(x + 4.0, y1 + 4.0, z1 + 4.0), CASE * 0.62)
		x += [118.0, 92.0, 134.0, 104.0][i % 4]
		i += 1
	k.uncard()
	for e in legs:
		p.beam(Vector3(float(e), y1, (z0 + z1) * 0.5), Vector3(float(e), foot - 8.0, (z0 + z1) * 0.5), 6.0, 6.0, MAST * 0.8, 0.4)
		k.solid(Vector3(float(e) - 13.0, foot - 9.0, (z0 + z1) * 0.5 - 13.0), Vector3(float(e) + 13.0, foot + 1.0, (z0 + z1) * 0.5 + 13.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "b": Vector4(0.0, 0.0, 0.9, 0.6), "r": 1.4}, {"sides": "tlr"})

# 늘어진 전선 위의 한 점. a, b, drop 은 wire 에 준 그대로다. 여기서 부싱으로 내려오는 가지를 딴다.
static func on_wire(a: Vector3, b: Vector3, drop: float, x: float) -> Vector3:
	var t: float = (x - a.x) / (b.x - a.x)
	return a.lerp(b, t) + Vector3(0.0, drop * 4.0 * t * (1.0 - t), 0.0)

# ── 실내의 배전 설비 ─────────────────────────────────────────

# 배전반 한 묶음. xs 는 칸과 칸의 경계이고 양 끝도 넣는다. 칸마다 아래에 차단기가 든 문, 눈높이 조금 위에 계기 칸, 그 위에 모선이 든 칸이 있다.
# kinds 는 칸마다 한 글자씩 적는다. w 는 불 켜진 계기 창, g 는 불 켜진 둥근 계기 둘, p 는 표시등, n 은 아무것도 없는 칸, v 는 바람구멍이 난 칸이다.
# o: tint, glow(창의 밝기 0.30), spill(창에서 앞으로 번지는 빛의 세기. 적지 않으면 없다), group, sides
func switchgear(xs: Array, top: float, foot: float, z1: float, z0: float, kinds: String, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", CASE * 0.9)
	var glow: float = float(o.get("glow", 0.30))
	var d: RandomNumberGenerator = dice(Vector3(float(xs[0]), top, z1))
	var a0: float = float(xs[0])
	var b0: float = float(xs[-1])
	k.mass(Vector3(a0, top, z0), Vector3(b0, foot, z1), {"sides": str(o.get("sides", "lrt")), "tol": 5.0})
	k.block(Vector3(a0, top, z0), Vector3(b0, foot - 6.0, z1 - 2.6), Kit.M.PAINT, {"tint": tint * 0.42, "wear": 0.2, "r": 1.0, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
	k.block(Vector3(a0 + 1.0, foot - 7.0, z0), Vector3(b0 - 1.0, foot + 0.6, z1 - 5.0), Kit.M.PAINT, {"tint": DEEP, "wear": 0.5})
	k.block(Vector3(a0 - 0.4, top - 0.6, z1 - 12.0), Vector3(b0 + 0.4, top + 1.6, z1 + 0.6), Kit.M.PAINT, {"tint": tint * 0.38, "wear": 0.0, "r": 0.4, "b": Vector4(0.4, 0.0, 0.0, 1.0)})      # 앞 윗모서리의 검은 덮개. 없으면 문짝의 윗날이 등을 받아 밟는 턱처럼 밝은 줄이 된다
	for i in xs.size() - 1:
		var a: float = float(xs[i]) + 0.8
		var b: float = float(xs[i + 1]) - 0.8
		var shade: Color = tint * d.randf_range(0.92, 1.08)
		var skin_: Dictionary = {"tint": shade, "wear": 0.13, "r": 1.0, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true}
		var ys: Array = [foot - 7.6, foot - 54.0, foot - 89.0]
		var rest: float = foot - 89.0 - top
		if rest > 52.0:
			ys.append(foot - 89.0 - rest * (0.62 if i % 3 != 1 else 0.40))
		ys.append(top)
		for j in ys.size() - 1:
			k.block(Vector3(a, float(ys[j + 1]) + 0.8, z1 - 2.6), Vector3(b, float(ys[j]) - 0.8, z1), Kit.M.PAINT, skin_)
		p.plate(Vector3(b - 7.4, foot - 38.0, z1), Vector3(b - 5.4, foot - 27.0, z1 + 1.8), Parts.BARE * 0.5, 0.3)
		p.plate(Vector3(b - 5.6, foot - 75.0, z1), Vector3(b - 4.2, foot - 69.0, z1 + 1.2), Parts.BARE * 0.4, 0.3)
		match kinds[i]:
			"w":
				meter_window(Vector3((a + b) * 0.5 - 1.5, foot - 73.0, z1), minf(16.0, (b - a) * 0.5 - 8.0), 7.6, glow * d.randf_range(0.8, 1.1), d)
			"g":
				for s in [-1.0, 1.0]:
					dial(Vector3((a + b) * 0.5 - 1.5 + 9.4 * float(s), foot - 73.0, z1), 6.8, d.randf_range(-60.0, 40.0), glow * 0.62)
			"p":
				for s in 3:
					lamp_dot(Vector3((a + b) * 0.5 - 9.0 + 7.0 * float(s), foot - 73.0, z1), s != 1)
			"v":
				for s in 5:
					k.block(Vector3(a + 8.0, foot - 24.0 + 3.0 * float(s), z1 - 0.2), Vector3(b - 12.0, foot - 22.8 + 3.0 * float(s), z1 + 0.3), Kit.M.PLAIN, DULL)
		if kinds[i] != "p":
			lamp_dot(Vector3(a + 8.0, foot - 59.4, z1), d.randf() > 0.42)
	k.close()
	if o.has("spill"):
		k.rect_light(Vector3((a0 + b0) * 0.5, foot - 73.0, z1 + 5.0), Vector3((b0 - a0) * 0.42, 0.0, 0.0), Vector3(0.0, 6.0, 0.0), Vector3(0.0, 0.62, 0.78), WHITE, float(o["spill"]), 62.0, 88.0, int(o.get("group", 1)))

# 불 켜진 계기 창. 유리 뒤의 흰 판에 부채꼴 눈금 둘과 바늘이 있다. at 은 창의 가운데이고 문의 앞면에 붙는다.
func meter_window(at: Vector3, hw: float, hh: float, power: float, d: RandomNumberGenerator) -> void:
	p.plate(at - Vector3(hw + 2.0, hh + 2.0, 0.6), at + Vector3(hw + 2.0, hh + 2.0, 1.0), DEEP, 0.2)
	k.block(at - Vector3(hw, hh, 0.0), at + Vector3(hw, hh, 1.3), Kit.M.GLOW, {"tint": TUBE, "b": Vector4(power, 0.0, 0.0, 0.0)})
	var ink: Dictionary = {"tint": Parts.BLACK, "takes": false}
	for s in [-1.0, 1.0]:
		var c := at + Vector3(hw * 0.5 * float(s), hh * 0.62, 1.5)
		for i in 5:
			var q: float = deg_to_rad(-52.0 + 26.0 * float(i))
			k.put(Kit.S.BOX, c + Vector3(sin(q), -cos(q), 0.0) * hh * 1.18, Vector3(0.40, 1.1, 0.2), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, rad_to_deg(q))}.merged(ink))
		var t: float = d.randf_range(-40.0, 34.0)
		k.put(Kit.S.BOX, c + Vector3(sin(deg_to_rad(t)), -cos(deg_to_rad(t)), 0.0) * hh * 0.46, Vector3(0.42, hh * 0.5, 0.2), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, t)}.merged(ink))
	k.block(at + Vector3(-0.5, -hh, 1.2), at + Vector3(0.5, hh, 1.8), Kit.M.PLAIN, ink)

# 뒤에서 불이 드는 둥근 계기
func dial(at: Vector3, r: float, turn: float, power: float) -> void:
	disc(at, r, 1.4, Kit.M.PAINT, {"tint": DEEP, "wear": 0.3})
	disc(at + Vector3(0.0, 0.0, 1.5), r * 0.80, 0.3, Kit.M.GLOW, {"tint": TUBE, "b": Vector4(power, 0.0, 0.0, 0.0), "takes": false})
	k.put(Kit.S.BOX, at + Vector3(sin(deg_to_rad(turn)), -cos(deg_to_rad(turn)), 0.0) * r * 0.26 + Vector3(0.0, 0.0, 2.1), Vector3(0.45, r * 0.42, 0.3), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, turn), "tint": Parts.BLACK, "takes": false})

# 작은 표시등. 이 막의 등빛 그대로다. 신호의 색은 게임의 장치만 쓴다
func lamp_dot(at: Vector3, on: bool = true) -> void:
	disc(at, 1.9, 0.8, Kit.M.PAINT, {"tint": DEEP, "wear": 0.2})
	disc(at + Vector3(0.0, 0.0, 0.9), 1.2, 0.4, Kit.M.GLOW if on else Kit.M.PLAIN, {"tint": TUBE if on else Color(0.05, 0.06, 0.055), "b": Vector4(0.8 if on else 0.0, 0.0, 0.0, 0.0), "takes": false})

# 배전반의 윗면에 얹은 점검 발판. 판의 뒤쪽은 배전반에 얹히고 앞쪽은 앞면에서 나온 까치발이 받친다. y 는 밟는 윗면, z1 은 배전반의 앞면, at 은 까치발의 x 들이다.
func bench(x0: float, x1: float, y: float, z1: float, at: Array) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, z1 - 44.0, 6.4, {})
	p.railing(x0 + 1.0, x1 - 1.0, y, z1 - 41.0, 33.0, 58.0, Color(0.028, 0.030, 0.029), 1.2, true)
	for e in at:
		var x: float = float(e)
		bar(Vector3(x, y + 6.4, 0.0), Vector3(x, y + 6.4, z1), 2.0, 3.0, MAST * 0.7)
		bar(Vector3(x, y + 9.0, -8.0), Vector3(x, y + 47.0, z1), 1.7, 2.0, MAST * 0.7)
	settle(was)

# 케이블을 얹어 나르는 사다리 선반. 천장에 매단 봉이 든다. y 는 밑면이다. 눈이 선반보다 낮아서 가로대 사이로 케이블의 밑이 보인다.
# lines 는 [시작 x, 끝 x, z, 굵기] 들이다. 오른쪽으로 갈수록 묶음마다 케이블이 보태져 선반이 찬다. hang 은 매단 봉의 x 들, top 은 천장의 높이다.
func tray(x0: float, x1: float, y: float, z1: float, z0: float, lines: Array, hang_: Array, top: float) -> void:
	k.mass(Vector3(x0, y - 16.0, z0), Vector3(x1, y, z1), {"sides": "b", "hollow": true, "tol": 12.0})
	for z in [z0 + 1.2, z1 - 1.2]:
		k.block(Vector3(x0, y - 9.0, float(z) - 1.2), Vector3(x1, y, float(z) + 1.2), Kit.M.PAINT, {"tint": MAST * 0.9, "wear": 0.3, "r": 0.4})
	var x: float = x0 + 7.0
	while x < x1:
		k.block(Vector3(x - 1.5, y - 2.8, z0 + 2.4), Vector3(x + 1.5, y - 0.6, z1 - 2.4), Kit.M.PAINT, {"tint": MAST * 0.8, "wear": 0.3})
		x += 21.0
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z1))
	for e in lines:
		var r: float = float(e[3])
		rod(Vector3(float(e[0]), y - 2.8 - r, float(e[2])), Vector3(float(e[1]), y - 2.8 - r, float(e[2])), r, Color(0.074, 0.082, 0.078) * d.randf_range(0.6, 1.8), Kit.M.RUBBER)
	k.close()
	for e in hang_:
		for z in [z0 - 1.0, z1 + 1.0]:
			k.card(float(z))
			dull(Vector3(float(e), top, float(z)), Vector3(float(e), y + 2.0, float(z)), 1.1)
			k.uncard()

# 선반에서 바닥의 수직구로 쏟아지는 케이블. lines 는 [내려가는 x, 굵기] 들이고 한 장의 그림에 담는다. from 은 선반 속에서 시작하는 x, y 는 선반의 밑면, foot 은 보이지 않게 되는 높이다.
# clamps 는 [높이, 왼쪽 x, 오른쪽 x] 들이다. 벽에서 나온 가로대가 케이블을 문다.
func downpour(from: float, y: float, foot: float, z: float, wall: float, lines: Array, clamps: Array) -> void:
	var d: RandomNumberGenerator = dice(Vector3(from, y, z))
	k.card(z)
	for i in lines.size():
		var e: Array = lines[i]
		var r: float = float(e[1])
		var q: float = z + d.randf_range(-3.0, 3.0)
		var up: float = y - 2.8 - r - d.randf_range(0.0, 7.0)
		run([Vector3(from, up, q), Vector3(float(e[0]), up, q), Vector3(float(e[0]) + d.randf_range(-3.0, 3.0), foot, q)], r, {"bend": d.randf_range(30.0, 52.0), "mat": Kit.M.RUBBER, "tint": Color(0.050, 0.056, 0.053) * d.randf_range(0.4, 2.0), "wear": 0.2})
	for e in clamps:
		p.plate(Vector3(float(e[1]), float(e[0]) - 2.6, z + 4.0), Vector3(float(e[2]), float(e[0]) + 2.6, z + 8.0), MAST, 0.4)
	k.uncard()
	for e in clamps:
		for x in [float(e[1]) + 7.0, float(e[2]) - 7.0]:
			p.beam(Vector3(float(x), float(e[0]), z + 4.0), Vector3(float(x), float(e[0]), wall), 2.4, 2.4, MAST * 0.8, 0.4)

# 케이블 칸의 문을 열어 둔 배전반 한 칸. 문이 열리면 켜지는 작은 등이 윗테 뒤에 있고, 바닥에서 올라온 케이블이 두 줄의 단자에 나뉘어 물려 있다.
# x0 과 x1 은 열린 칸, y 는 열린 데의 위 끝, leaf 는 옆 칸의 앞에 젖혀 붙은 문짝의 오른쪽 끝이다. 양옆의 속벽은 이웃한 배전반의 옆면이 맡는다.
# o: lines([바닥에서의 x, 단자에서의 x, 굵기, 단자의 줄 0 이나 1] 의 배열), power(속의 등 2), group, tint
func opened(x0: float, x1: float, top: float, y: float, foot: float, z1: float, z0: float, leaf: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", CASE * 0.9)
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z1))
	var mid: float = (x0 + x1) * 0.5
	var in_: float = z1 - 64.0
	k.mass(Vector3(x0, top, z0), Vector3(x1, y, z1), {"sides": "t", "tol": 5.0})
	k.block(Vector3(x0, top, z0), Vector3(x1, y - 1.0, z1 - 2.6), Kit.M.PAINT, {"tint": tint * 0.42, "wear": 0.2, "r": 1.0, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
	k.block(Vector3(x0 + 0.8, top + 0.8, z1 - 2.6), Vector3(x1 - 0.8, y - 0.8, z1), Kit.M.PAINT, {"tint": tint * 1.04, "wear": 0.20, "r": 1.0, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true})
	k.close()
	k.solid(Vector3(x0 - 3.0, y - 3.0, z0), Vector3(x1 + 3.0, foot, in_), Kit.M.PAINT, {"tint": Color(0.230, 0.252, 0.238), "wear": 0.2, "b": Vector4(0.8, 0.0, 0.0, 0.0)}, {"sides": ""})
	k.solid(Vector3(x0, foot - 9.0, in_), Vector3(x1, foot + 0.6, z1 - 2.0), Kit.M.PAINT, {"tint": tint * 0.6, "wear": 0.4, "b": Vector4(0.8, 0.0, 0.0, 1.0)}, {"sides": "t"})
	k.card(in_ + 8.0)      # 단자 두 줄
	var rows: Array[float] = [y + 20.0, y + 39.0]
	for e in rows:
		p.plate(Vector3(x0 + 5.0, float(e) - 4.6, in_), Vector3(x1 - 5.0, float(e) + 4.6, in_ + 4.0), DEEP, 0.2)
		var x: float = x0 + 8.0
		while x < x1 - 9.0:
			p.plate(Vector3(x, float(e) - 3.2, in_ + 4.0), Vector3(x + 3.2, float(e) + 3.2, in_ + 8.0), GLAZE * 1.6, 0.1)
			x += 4.7
	k.uncard()
	k.card(z1 - 42.0)      # 케이블과 그것을 무는 가로대
	for e in o.get("lines", []):
		var r: float = float(e[2])
		var q: float = z1 - 42.0 - d.randf_range(0.0, 9.0)
		var up: float = rows[int(e[3])] + 6.0
		run([Vector3(float(e[0]), foot - 6.0, q), Vector3(float(e[0]), foot - 40.0, q), Vector3(float(e[1]), up + 9.0, q), Vector3(float(e[1]), up, q - 4.0)], r, {"bend": 12.0, "mat": Kit.M.RUBBER, "tint": Color(0.066, 0.074, 0.070) * d.randf_range(0.6, 2.0), "wear": 0.2})
	p.plate(Vector3(x0 + 1.0, foot - 37.0, z1 - 38.0), Vector3(x1 - 1.0, foot - 32.6, z1 - 34.0), Parts.BARE * 0.32, 0.4)
	k.uncard()
	k.block(Vector3(mid - 13.0, y + 5.0, z1 - 16.0), Vector3(mid + 13.0, y + 7.4, z1 - 11.0), Kit.M.GLOW, {"tint": TUBE, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	k.rect_light(Vector3(mid, y + 8.4, z1 - 14.0), Vector3(17.0, 0.0, 0.0), Vector3(0.0, 0.0, 2.6), Vector3(0.0, 0.93, -0.37).normalized(), WHITE, float(o.get("power", 2.0)), 60.0, 88.0, int(o.get("group", 1)))
	# 젖혀 둔 문짝. 안쪽 면이 보이고 도면을 꽂는 주머니가 달려 있다
	k.card(z1 + 5.0)
	p.plate(Vector3(x1 + 1.0, y + 1.0, z1 + 1.4), Vector3(leaf, foot - 9.0, z1 + 3.4), tint * 0.92, 0.2)
	for e in [[x1 + 1.0, y + 1.0, x1 + 5.4, foot - 9.0], [leaf - 4.4, y + 1.0, leaf, foot - 9.0], [x1 + 5.4, y + 1.0, leaf - 4.4, y + 5.4], [x1 + 5.4, foot - 13.4, leaf - 4.4, foot - 9.0], [x1 + 5.4, y + 47.0, leaf - 4.4, y + 49.4]]:
		p.plate(Vector3(float(e[0]), float(e[1]), z1 + 3.4), Vector3(float(e[2]), float(e[3]), z1 + 5.6), tint * 1.1, 0.24)
	var c: float = (x1 + leaf) * 0.5
	for e in [[-6.0, -7.0, -3.0], [3.0, -9.6, 4.0]]:
		k.put(Kit.S.BOX, Vector3(c + float(e[0]), y + 30.0 + float(e[1]), z1 + 4.2), Vector3(8.4, 10.0, 0.3), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, float(e[2])), "tint": Color(0.250, 0.270, 0.256), "takes": false})
	p.plate(Vector3(c - 17.0, y + 27.0, z1 + 4.4), Vector3(c + 17.0, y + 43.0, z1 + 6.2), tint * 0.7, 0.2)
	k.uncard()
