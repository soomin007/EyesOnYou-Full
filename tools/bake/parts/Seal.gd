extends "res://tools/bake/parts/Store.gd"

# 막 2(실험 구역과 보안 검문소)의 부품. 창을 덮은 검은 칠, 벽의 글자를 지운 칠, 레일에 매달린 두꺼운 문, 뒤로 갈수록 두꺼워지는 네 가지 봉인이 들어 있다.
#     var s: RefCounted = Seal.new(kit)
#
# 치수의 근거(1 m 는 32px): 방사선이나 폭발을 막는 시험실은 벽이 1.2~1.5 m 이고, 관측창은 벽만큼 두껍고, 문짝 하나가 9톤을 넘어 경첩이 아니라 레일에 매단다.
# 문을 닫는 방의 봉인은 가벼운 것에서 무거운 것으로 간다. 빗장, 용접한 강판 띠, 벽에 박은 형강, 문에 대고 부은 콘크리트.

const TAR: Color = Color(0.013, 0.015, 0.014)      # 지우는 데 쓴 검은 칠
const LEAF: Color = Color(0.128, 0.150, 0.139)     # 두꺼운 문의 칠
const IRON: Color = Color(0.092, 0.090, 0.082)     # 칠하지 않고 덧댄 강판과 형강

# ── 지운 자국 ─────────────────────────────────────────────

# 롤러로 한 번 민 검은 칠. a 에서 b 로 밀었고 w 는 롤러의 폭이다. 결이 가는 줄 여럿으로 이루어져 있고, 칠이 모자라는 끝에서는 몇 줄만 더 길게 남는다.
# o: rows(줄의 수 7), dry(끝이 들쭉날쭉한 길이 9), tint
func stroke(a: Vector2, b: Vector2, w: float, z: float, d: RandomNumberGenerator, o: Dictionary = {}) -> void:
	var dir: Vector2 = (b - a).normalized()
	var side := Vector2(-dir.y, dir.x)
	var long_: float = (b - a).length()
	var n: int = int(o.get("rows", 7))
	var dry: float = float(o.get("dry", 9.0))
	var tint: Color = o.get("tint", TAR)
	var turn := Vector3(0.0, 0.0, rad_to_deg(atan2(dir.y, dir.x)))
	var bow: Array[float] = [d.randf_range(-1.0, 1.0), d.randf_range(-1.0, 1.0), d.randf_range(-1.0, 1.0)]
	for i in n:
		var t: float = float(i) / float(maxi(1, n - 1)) * 2.0
		var from: float = -d.randf_range(0.0, 1.0) * minf(dry, 5.0)
		var to: float = long_ + dry * 0.4 * (lerpf(bow[0], bow[1], t) if t < 1.0 else lerpf(bow[1], bow[2], t - 1.0)) + d.randf_range(-0.06, 0.06) * dry
		if d.randf() < 0.28:
			to += d.randf_range(0.3, 1.0) * dry
		var c: Vector2 = a + dir * (from + to) * 0.5 + side * w * ((float(i) + 0.5) / float(n) - 0.5)
		k.put(Kit.S.BOX, Vector3(c.x, c.y, z + d.randf_range(0.0, 0.5)), Vector3((to - from) * 0.5, w / float(n) * d.randf_range(0.52, 0.62), 0.35), Kit.M.PLAIN,
			{"rot": turn, "tint": tint * d.randf_range(0.8, 1.4), "r": 0.3, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)})

# 검은 칠로 지운 관측창의 유리. win 은 유리의 네모, z 는 유리의 앞면이다. 롤러를 옆으로 밀어 칠했다. 세로로 밀면 커튼으로 보인다.
# 칠은 모서리까지 닿지 않아서, 방에 불이 켜져 있으면 테두리와 붓질 사이로 빛이 샌다.
# 벽을 뚫지 않아도 된다. 테는 부르는 쪽이 sash 로 두른다. 칠하다 만 창은 벽을 뚫고 open 을 켠 뒤, reach 에 줄마다 칠이 닿은 정도(0~1)를 위에서부터 적는다.
# o: glow(유리 너머의 밝기. 0 이면 불이 꺼진 방), open(참이면 유리판을 대지 않는다), reach, thin(붓질 사이가 벌어질 확률 0.0), drips(흘러내린 칠의 수 0)
func blackout(win: Rect2, z: float, o: Dictionary = {}) -> void:
	var d: RandomNumberGenerator = dice(Vector3(win.position.x, win.position.y, z))
	var glow: float = float(o.get("glow", 0.0))
	var a: Vector2 = win.position
	var b: Vector2 = win.end
	var reach: Array = o.get("reach", [])
	k.card(z)
	if glow > 0.0:
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.block(Vector3(a.x, a.y, z - 2.0), Vector3(b.x, b.y, z - 1.2), Kit.M.GLOW, {"tint": Color(0.72, 0.90, 0.80), "b": Vector4(glow, 0.0, 0.0, 0.0), "r": 0.1})
		k.kind = keep
	if not bool(o.get("open", false)):
		k.block(Vector3(a.x, a.y, z - 4.0), Vector3(b.x, b.y, z - 2.0), Kit.M.PLAIN, {"tint": Color(0.020, 0.024, 0.023), "takes": false})
	var rows: int = reach.size() if not reach.is_empty() else maxi(3, roundi(win.size.y / 17.0))
	var step: float = (win.size.y - 3.0) / float(rows)
	var ends: Array = []      # 줄마다 칠이 끝난 자리
	for i in rows:
		var y: float = a.y + 1.5 + step * (float(i) + 0.5)
		var far: float = lerpf(a.x, b.x, float(reach[i])) if not reach.is_empty() else b.x - d.randf_range(1.0, 7.0)
		var gap: float = d.randf_range(0.80, 0.92) if d.randf() < float(o.get("thin", 0.0)) else d.randf_range(1.10, 1.30)
		var tilt: float = d.randf_range(-2.4, 2.4)
		stroke(Vector2(a.x + (d.randf_range(2.0, 7.0) if d.randf() < 0.25 else 0.0), clampf(y - tilt, a.y + step * 0.45, b.y - step * 0.45)), Vector2(far, clampf(y + tilt, a.y + step * 0.45, b.y - step * 0.45)), step * gap, z, d, {"dry": 9.0 if reach.is_empty() else 34.0})
		ends.append(Vector2(far, y + step * 0.4))
	for i in int(o.get("drips", 0)):      # 붓질의 아래에서 흘러내리다 멈춘 칠
		var from: Vector2 = ends[d.randi() % ends.size()]
		var x: float = clampf(from.x - d.randf_range(4.0, 46.0), a.x + 4.0, b.x - 4.0)
		var to: float = minf(from.y + d.randf_range(16.0, 62.0), b.y - 3.0)
		rod(Vector3(x, from.y - 6.0, z), Vector3(x, to, z), 0.9, TAR, Kit.M.PLAIN, {"takes": false})
		k.put(Kit.S.BALL, Vector3(x, to, z), Vector3(1.5, 2.6, 1.0), Kit.M.PLAIN, {"tint": TAR, "takes": false})
	k.uncard()

# 벽에 적힌 줄 하나를 덮은 검은 칠. 두 번 밀어서 끝이 서로 어긋나고, 덜 마른 칠이 몇 줄 흘러내렸다. drip 은 흘러내린 길이의 반이다.
func censor(x0: float, x1: float, y: float, h: float, z: float, drip: float = 22.0) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z))
	for i in 2:
		var a: float = x0 + d.randf_range(-7.0, 5.0)
		var b: float = x1 + d.randf_range(-5.0, 9.0)
		k.mark(Kit.K.STRIPE, Vector3((a + b) * 0.5, y + (float(i) - 0.5) * h * 0.44, z), Vector2((b - a) * 0.5, h * 0.36), Kit.F.WALL, TAR * 1.4, 0.98, Vector4.ZERO, d.randf_range(-1.2, 1.2))
	if drip > 0.0:
		k.mark(Kit.K.RUN, Vector3(lerpf(x0, x1, d.randf_range(0.25, 0.8)), y + h * 0.3 + drip, z), Vector2(minf(h * 1.2, (x1 - x0) * 0.4), drip), Kit.F.WALL, TAR * 1.4, 0.9, Vector4(5.0, 0.35, 0.0, 0.0))

# 무거운 것을 바닥에 끌고 간 자국. pts 는 가운데 줄이 지난 (x, z) 들이고 gap 은 두 줄 사이의 거리, of 는 바닥의 덩어리 번호다.
# 얼룩(STRIPE)으로 그으면 맞은편의 등이 바닥에 비쳐 번들거릴 때 자국이 묻히므로, 빛을 되쏘지 않는 얇은 때를 이어 붙인다.
func dragged(pts: Array, gap: float, y: float, of: int) -> void:
	var d: RandomNumberGenerator = dice(Vector3((pts[0] as Vector2).x, y, (pts[0] as Vector2).y))
	k.reopen(of)
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var dir: Vector2 = (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		var turn: float = rad_to_deg(atan2(dir.y, dir.x))
		var wide: float = lerpf(3.4, 9.0, absf(dir.x))      # 옆으로 끌린 데는 발이 비스듬히 쓸려 자국이 넓다. 바닥이 납작하게 눌려 보여서 이만해야 읽힌다
		for s in [-0.5, 0.5]:
			var t: float = 0.0
			while t < (b - a).length():
				var half: float = d.randf_range(15.0, 32.0)
				var at: Vector2 = a + dir * (t + half * 0.5) + side * (gap * float(s) + d.randf_range(-1.8, 1.8))
				k.put(Kit.S.BALL, Vector3(at.x, y, at.y), Vector3(half, 0.5, wide * d.randf_range(0.62, 1.15)), Kit.M.PLAIN,
					{"rot": Vector3(0.0, -turn, 0.0), "tint": Color(0.013, 0.014, 0.013), "r": 0.1, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)})
				t += half * d.randf_range(0.8, 1.35)
	k.close()

# ── 두꺼운 문과 네 가지 봉인 ─────────────────────────────────

# 위의 레일에 매달려 옆으로 밀리는 두꺼운 문. x0~x1 은 문짝의 두 옆, y0 은 문짝의 윗끝, foot 은 바닥, z 는 벽의 앞면, rail 은 레일의 두 끝이다. 문짝 앞면의 z 를 돌려준다.
# o: thick(문짝의 두께 30), tint
func shield_door(x0: float, x1: float, y0: float, foot: float, z: float, rail: Vector2, o: Dictionary = {}) -> float:
	var tint: Color = o.get("tint", LEAF)
	var f: float = z + 5.0 + float(o.get("thick", 30.0))
	var y1: float = foot - 5.0
	var mid: float = lerpf(y0, y1, 0.46)
	k.mass(Vector3(x0, y0, z + 5.0), Vector3(x1, y1, f), {"sides": "lrt"})
	k.block(Vector3(x0, y0, z + 5.0), Vector3(x1, y1, f - 1.8), Kit.M.PAINT, {"tint": tint, "wear": 0.30, "r": 1.4, "b": Vector4(0.5, 0.0, 0.0, 1.0), "takes": true, "seed": int(x0) % 89})
	for e in [[x0, x1, y0, y0 + 12.0], [x0, x1, y1 - 14.0, y1], [x0, x0 + 12.0, y0 + 12.0, y1 - 14.0], [x1 - 12.0, x1, y0 + 12.0, y1 - 14.0], [x0 + 12.0, x1 - 12.0, mid - 6.0, mid + 6.0]]:
		k.block(Vector3(float(e[0]), float(e[2]), f - 2.4), Vector3(float(e[1]), float(e[3]), f), Kit.M.PAINT, {"tint": tint * 0.82, "wear": 0.42, "r": 0.5, "b": Vector4(0.6, 0.0, 0.0, 1.0), "takes": true, "seed": 41})
	for x in [x0 + 6.0, x1 - 6.0]:      # 콘크리트를 채운 뒤 겉판을 조인 볼트
		k.put(Kit.S.BOLTS, Vector3(float(x), (y0 + y1) * 0.5, f + 0.5), Vector3(1.8, (y1 - y0) * 0.5 - 8.0, 1.0), Kit.M.PAINT, {"tint": tint * 0.95, "wear": 0.5, "a": Vector4(8.0, 21.0, 1.6, 0.0)})
	k.close()
	k.solid(Vector3(rail.x, y0 - 31.0, z), Vector3(rail.y, y0 - 13.0, z + 21.0), Kit.M.PAINT, {"tint": MACHINE * 1.1, "wear": 0.4, "r": 1.0, "b": Vector4(0.6, 0.0, 0.0, 1.0)}, {"sides": "lrt"})
	k.card(f + 1.0)
	for t in [0.18, 0.82]:      # 레일을 구르는 바퀴와, 문짝을 문 두 귀
		var x: float = lerpf(x0, x1, float(t))
		p.plate(Vector3(x - 9.0, y0 - 27.0, f), Vector3(x + 9.0, y0 + 25.0, f + 2.4), MACHINE * 1.5, 0.45)
		disc(Vector3(x, y0 - 20.0, f + 3.4), 6.6, 1.2, Kit.M.PAINT, {"tint": MACHINE * 0.8, "wear": 0.6})
		disc(Vector3(x, y0 - 20.0, f + 5.0), 2.2, 1.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.4})
		for y in [y0 + 6.0, y0 + 17.0]:
			disc(Vector3(x, float(y), f + 3.0), 1.9, 1.0, Kit.M.PAINT, {"tint": MACHINE * 0.9, "wear": 0.6})
	k.uncard()
	return f

# 첫째 봉인. 문짝을 가로지른 쇠막대 하나가 벽의 두 고리에 걸려 있고 자물쇠가 달렸다. z 는 벽, f 는 문짝의 앞면이다.
func barred(x0: float, x1: float, y: float, z: float, f: float) -> void:
	for x in [x0 - 17.0, x1 + 17.0]:
		p.chunk(Vector3(float(x) - 7.0, y - 10.0, z), Vector3(float(x) + 7.0, y + 10.0, f + 8.0), MACHINE * 1.5, 0.5, 1.0, "lrt")
	k.card(f + 9.0)
	rod(Vector3(x0 - 32.0, y, f + 10.0), Vector3(x1 + 32.0, y, f + 10.0), 4.2, SHEET * 0.62, Kit.M.PLAIN, {"r": 0.8})
	k.block(Vector3(x1 + 12.0, y + 6.0, f + 8.0), Vector3(x1 + 22.0, y + 20.0, f + 13.0), Kit.M.PLAIN, {"tint": Color(0.150, 0.146, 0.126), "r": 1.6, "takes": false})
	k.uncard()

# 둘째 봉인. 문짝에 대고 벽까지 건너질러 용접한 강판 띠들. ys 는 띠의 높이들이고, 급히 댄 것이라 조금씩 기울었다.
func strapped(x0: float, x1: float, ys: Array, z: float, f: float) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x0, float(ys[0]), z))
	for e in ys:
		var y: float = float(e)
		var turn: float = d.randf_range(-1.8, 1.8)
		var half: float = (x1 - x0) * 0.5 + d.randf_range(27.0, 36.0)
		for s in [-1.0, 1.0]:      # 벽과 띠 사이를 채운 토막
			var x: float = (x0 + x1) * 0.5 + ((x1 - x0) * 0.5 + 15.0) * float(s)
			p.chunk(Vector3(x - 8.0, y - 11.0, z), Vector3(x + 8.0, y + 11.0, f + 0.4), IRON * 0.9, 0.6, 1.0, "lrt")
		k.card(f + 4.0)
		k.put(Kit.S.BOX, Vector3((x0 + x1) * 0.5, y, f + 2.6), Vector3(half, 9.0, 2.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, turn), "tint": IRON * 1.5, "wear": 0.62, "r": 0.5, "b": Vector4(1.0, 0.0, 0.0, 1.0), "takes": true, "seed": int(y) % 71})
		for s in [-1.0, 1.0]:
			for q in [6.0, 19.0]:
				var x: float = (x0 + x1) * 0.5 + (half - float(q)) * float(s)
				disc(Vector3(x, y + tan(deg_to_rad(turn)) * (half - float(q)) * float(s), f + 5.4), 2.6, 1.3, Kit.M.PAINT, {"tint": IRON * 1.1, "wear": 0.6})
		k.uncard()

# 셋째 봉인. 벽에 볼트로 박은 두 형강이 가로보들을 문짝에 눌러 붙인다.
func braced(x0: float, x1: float, y0: float, foot: float, z: float, f: float, rows: int = 4) -> void:
	for i in rows:
		var y: float = lerpf(y0 + 20.0, foot - 28.0, float(i) / float(rows - 1))
		steel(Vector3(x0 - 34.0, y, f + 11.0), Vector3(x1 + 34.0, y, f + 11.0), 10.0, 10.0, IRON * 1.25, 0.5)
		for x in [x0 - 24.0, x1 + 24.0]:
			p.chunk(Vector3(float(x) - 9.0, y - 9.0, z), Vector3(float(x) + 9.0, y + 9.0, f + 1.0), IRON * 0.8, 0.6, 1.0, "lrt")
	for x in [x0 + 26.0, x1 - 26.0]:
		steel(Vector3(float(x), y0 - 6.0, f + 33.0), Vector3(float(x), foot - SOLE, f + 33.0), 11.0, 12.0, IRON * 1.4, 0.5)
		var was: int = k._p.size()
		base(Vector3(float(x), foot - SOLE, f + 33.0), 17.0, IRON)
		settle(was)

# 넷째 봉인. 문에 대고 부은 콘크리트 덩어리. 앞면이 아래로 갈수록 앞으로 나와 윗면이 거의 없으므로 올라설 자리로 보이지 않는다.
# out 은 벽(z)에서 나온 길이를 위와 아래로 적은 것이다. 거푸집 판의 이음매가 남아 있고, 밑으로 밀려 나온 콘크리트가 그대로 굳었다.
func plugged(x0: float, x1: float, y0: float, foot: float, z: float, out: Vector2) -> void:
	var at := Vector3((x0 + x1) * 0.5, (y0 + foot) * 0.5, z)
	var half := Vector3(out.y, (foot - y0) * 0.5, (x1 - x0) * 0.5)
	var opt: Dictionary = {"rot": Vector3(0.0, 90.0, 0.0), "a": Vector4(out.x / out.y, 1.0, 0.0, 1.0), "r": 1.6, "tint": Parts.CONC * 1.06, "b": Vector4(97.0, 84.0, 1.0, 1.0), "wear": 0.9, "seed": 401}
	k.slope(x0, x1, [[y0, z + out.x], [foot, z + out.y]])
	k.put(Kit.S.TAPER, at, half, Kit.M.CONCRETE, opt)
	var d: RandomNumberGenerator = dice(Vector3(x0, y0, z))
	for i in 9:      # 거푸집 밑으로 밀려 나와 굳은 콘크리트
		var x: float = lerpf(x0 + 8.0, x1 - 8.0, (float(i) + d.randf()) / 9.0)
		k.put(Kit.S.BALL, Vector3(x, foot + 0.5, z + out.y - 1.0), Vector3(d.randf_range(12.0, 24.0), d.randf_range(2.6, 6.0), d.randf_range(4.0, 9.0)), Kit.M.CONCRETE, {"tint": Parts.CONC * 1.02, "b": Vector4(1000.0, 1000.0, 0.0, 0.0), "wear": 0.5, "seed": 403})
	k.unfold()
	for s in [-1.0, 1.0]:
		var x: float = x0 if float(s) < 0.0 else x1
		k.fold(Vector2(x, z), Vector2(x, z + out.y), y0, foot, x + 620.0 * float(s), float(s))      # 그 면이 보이는 쪽에서 굽는다. 반대쪽에서 구우면 앞에 덧댄 형강이 묻어난다
		k.put(Kit.S.TAPER, at, half, Kit.M.CONCRETE, opt)
		k.unfold()

# 쓰지 않게 막은 덕트 구멍. 벽에 볼트로 죈 강판 한 장과, 그 위에서 잘려 뚜껑이 덮인 덕트의 토막이다. y 는 판의 가운데, top 은 큰 덕트의 아랫면이다.
func blanked(x: float, y: float, z: float, half: float, top: float, main: float) -> void:
	k.card(z + 2.4)
	p.bolted(Vector3(x, y, z + 2.4), Vector2(half, half), 2.4, IRON * 1.3, Vector2(half * 0.5, half * 0.5))
	k.uncard()
	k.card(main)
	post(x, top - 6.0, top + 17.0, main, half * 0.62, SHEET * 0.8, Kit.M.GALV, {"b": CLEAN})
	post(x, top + 15.0, top + 19.0, main, half * 0.62 + 4.0, IRON * 1.2)
	k.uncard()

# ── 발판 ──────────────────────────────────────────────────

# 관측창 앞에 놓인 보도 한 토막. 벽에서 앞 끝까지 이어진 쇠 바닥판이라, 창을 들여다보는 사람이 설 자리가 있다. 두 옆에는 난간이 있고 앞은 트여 있다.
# y 는 밟는 윗면, wall 은 벽의 앞면이다. ties 에 벽의 높이를 적으면 기둥 없이 거기서 내려온 당김봉 둘이 앞 끝을 든다.
func balcony(x0: float, x1: float, y: float, foot: float, wall: float, ties: float = NAN) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, wall + 1.0, 6.4, {"solid": true})
	for z in [wall + 60.0, -32.0]:
		k.bar(Kit.S.CHANNEL, Vector3(x0 + 6.0, y + 9.0, float(z)), Vector3(x1 - 6.0, y + 9.0, float(z)), 5.0, 2.4, Kit.M.PAINT, {"tint": DEEP * 1.3, "wear": 0.5, "a": Vector4(1.0, 0.0, 0.0, 0.0)})
	for x in [x0 + 15.0, x1 - 15.0]:
		bar(Vector3(float(x), y + 7.0, wall), Vector3(float(x), y + 7.0, -10.0), 2.4, 3.6, DEEP * 1.2)
		if is_nan(ties):
			bar(Vector3(float(x), y + 13.0, -32.0), Vector3(float(x), foot - SOLE, -32.0), 3.6, 3.6, DEEP * 1.5)
			base(Vector3(float(x), foot - SOLE, -32.0), 8.0, DEEP)
			bar(Vector3(float(x), y + 58.0, -32.0), Vector3(float(x), y + 12.0, -84.0), 1.8, 2.2, DEEP * 1.3)
		else:
			rod(Vector3(float(x), ties, wall + 3.0), Vector3(float(x), y - 2.0, -26.0), 1.7, DEEP * 1.6)
			bar(Vector3(float(x), y + 92.0, wall + 2.0), Vector3(float(x), y + 11.0, wall + 104.0), 2.2, 2.6, DEEP * 1.3)
			k.card(wall + 3.0)
			p.bolted(Vector3(float(x), ties, wall + 3.0), Vector2(8.0, 9.0), 2.4, DEEP * 1.6, Vector2(10.0, 11.0))
			k.uncard()
	for x in [x0 + 2.0, x1 - 2.0]:      # 옆 난간. 걷는 줄보다 뒤에서 끝난다
		for h in [18.0, 35.0]:
			rod(Vector3(float(x), y - float(h), wall + 2.0), Vector3(float(x), y - float(h), -34.0), 1.2, DEEP * 1.1, Kit.M.PLAIN)
		for t in [0.04, 0.36, 0.68, 0.99]:
			rod(Vector3(float(x), y - 35.0, lerpf(wall, -34.0, float(t))), Vector3(float(x), y, lerpf(wall, -34.0, float(t))), 1.2, DEEP * 1.1, Kit.M.PLAIN)
	settle(was)

# 칠하던 사람이 딛던 바퀴 달린 비계. 사다리 모양의 옆틀 둘을 엇가새로 묶고 널을 얹었다. 벌린 다리 넷이 넘어지지 않게 버틴다.
func paint_tower(x0: float, x1: float, y: float, foot: float, z0: float = -66.0, z1: float = 6.4) -> void:
	var was: int = k._p.size()
	var tube_: Color = SHEET * 0.44
	_deck(x0, x1, y, z0, z1, {})
	var a: float = x0 + 13.0
	var b: float = x1 - 13.0
	var back: float = z0 + 6.0
	var front: float = z1 - 13.0
	for x in [a, b]:
		post(float(x), y - 36.0, foot - 13.0, back, 1.7, tube_, Kit.M.PLAIN)
		post(float(x), y + 4.0, foot - 13.0, front, 1.7, tube_, Kit.M.PLAIN)
		for z in [back, front]:
			disc(Vector3(float(x), foot - 6.4, float(z)), 6.2, 2.2, Kit.M.RUBBER, {"tint": Parts.BLACK})
			p.plate(Vector3(float(x) - 4.0, foot - 15.0, float(z) - 3.0), Vector3(float(x) + 4.0, foot - 11.0, float(z) + 3.0), DEEP * 1.5, 0.6)
		var h: float = y + 18.0
		while h < foot - 20.0:      # 옆틀의 디딤대
			rod(Vector3(float(x), h, back), Vector3(float(x), h, front), 1.0, tube_, Kit.M.PLAIN)
			h += 19.0
		var s: float = -1.0 if float(x) == a else 1.0
		rod(Vector3(float(x), foot - 52.0, back), Vector3(float(x) + 30.0 * s, foot - 2.0, back - 3.0), 1.4, tube_, Kit.M.PLAIN)
	for e in [[y + 12.0, y + 66.0], [y + 72.0, foot - 18.0]]:
		rod(Vector3(a, float(e[0]), back - 2.0), Vector3(b, float(e[1]), back - 2.0), 1.0, tube_ * 0.9, Kit.M.PLAIN)
		rod(Vector3(b, float(e[0]), back + 2.0), Vector3(a, float(e[1]), back + 2.0), 1.0, tube_ * 0.9, Kit.M.PLAIN)
	for h in [y - 18.0, y - 35.0]:
		rod(Vector3(a, float(h), back), Vector3(b, float(h), back), 1.2, DEEP * 1.1, Kit.M.PLAIN)
	settle(was)

# 잘라 낸 배관의 토막이 남은 받침. 두 문틀이 관을 받치고 그 위에 점검 발판이 얹혀 있다. 관의 두 끝은 볼트로 죈 판으로 막았다.
# rows 는 관마다 [y, z, 반지름] 이다. 발판보다 양쪽이 8px 좁다.
func stub_rack(x0: float, x1: float, y: float, foot: float, rows: Array) -> void:
	var was: int = k._p.size()
	const REAR: float = -96.0
	_deck(x0, x1, y, REAR, 6.4, {})
	for z in [REAR + 6.0, -14.0]:
		k.bar(Kit.S.CHANNEL, Vector3(x0 + 6.0, y + 8.0, float(z)), Vector3(x1 - 6.0, y + 8.0, float(z)), 4.0, 2.0, Kit.M.PAINT, {"tint": DEEP * 1.2, "wear": 0.5, "a": Vector4(0.9, 0.0, 0.0, 0.0)})
	var low: float = 0.0
	for e in rows:
		low = maxf(low, float(e[0]) + float(e[2]))
	for x in [x0 + 20.0, x1 - 20.0]:
		for z in [REAR + 6.0, -18.0]:
			bar(Vector3(float(x), y + 12.0, float(z)), Vector3(float(x), foot - SOLE, float(z)), 3.4, 3.4, DEEP * 1.5)
			base(Vector3(float(x), foot - SOLE, float(z)), 8.0, DEEP)
		bar(Vector3(float(x), low + 3.0, REAR + 6.0), Vector3(float(x), low + 3.0, -18.0), 2.6, 3.0, DEEP * 1.4)
	rod(Vector3(x0 + 20.0, foot - 16.0, REAR + 4.0), Vector3(x1 - 20.0, low + 14.0, REAR + 4.0), 1.4, DEEP * 1.3)
	rod(Vector3(x1 - 20.0, foot - 16.0, REAR + 8.0), Vector3(x0 + 20.0, low + 14.0, REAR + 8.0), 1.4, DEEP * 1.3)
	settle(was)
	for e in rows:
		var at: float = float(e[0])
		var z: float = float(e[1])
		var r: float = float(e[2])
		k.card(z + r * 0.7)
		rod(Vector3(x0 + 4.0, at, z), Vector3(x1 - 4.0, at, z), r, SHEET * 0.62, Kit.M.GALV, {"b": CLEAN, "takes": true})
		for x in [x0 + 3.0, x1 - 3.0]:
			rod(Vector3(float(x) - 2.2, at, z), Vector3(float(x) + 2.2, at, z), r + 4.6, IRON * 1.3, Kit.M.PAINT, {"wear": 0.5, "r": 0.4})
		for x in [x0 + 20.0, x1 - 20.0]:
			p.plate(Vector3(float(x) - 3.0, at - r - 1.4, z - 2.0), Vector3(float(x) + 3.0, at + r + 1.0, z + r + 1.4), DEEP * 1.6, 0.5)
		k.uncard()

# ── 바닥 아래 ─────────────────────────────────────────────

# 바닥 아래의 계측선 통로. 방마다 굵은 전선 다발이 내려온다. 봉인한 방의 것은 잘려서 끝이 늘어져 있고, 살아 있는 방의 것만 받침에 누워 오른쪽으로 간다.
# at 은 다발마다 [x, 잘렸는가] 다. lamp 는 등의 빛 묶음, fill 은 고인 빛의 묶음이다. fill 은 setting() 의 fog_lights 에 넣지 않는다.
# o: piers(바닥판을 받치는 기둥의 x 들), lamps([x, 세기]들), thick(66)
func severed(map: Dictionary, lamp: int, fill_: int, at: Array, o: Dictionary = {}) -> void:
	const WALL: float = -64.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 66.0))
	var deep: float = foot + 420.0
	var tray: float = foot + 56.0
	var was: String = k.zone
	k.zone = "low"
	k.block(Vector3(-400.0, foot - 6.0, WALL - 40.0), Vector3(wide + 200.0, deep, WALL), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.52, "b": Vector4(248.0, 104.0, 1.0, 1.0), "wear": 0.5, "seed": 141})
	for e in o.get("piers", []):
		var x: float = float(e)
		k.solid(Vector3(x - 27.0, foot, WALL), Vector3(x + 27.0, deep, -7.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.78, "b": Vector4(1000.0, 400.0, 0.5, 0.7), "wear": 0.9, "r": 1.8, "seed": 142}, {"sides": "lr"})
	var d := RandomNumberGenerator.new()
	d.seed = 151
	const COAT: Array = [Color(0.070, 0.074, 0.076), Color(0.170, 0.178, 0.166), Color(0.086, 0.108, 0.120), Color(0.230, 0.228, 0.196)]
	# 전선 받침. 방의 끝에서 끝까지 가지만 누워 있는 전선은 얼마 되지 않는다
	k.card(-24.0)
	for z in [-42.0, -22.0]:
		p.plate(Vector3(-400.0, tray, float(z) - 1.4), Vector3(wide + 200.0, tray + 7.0, float(z)), SHEET * 0.55, 0.4)
	var hx: float = -372.0
	while hx < wide + 200.0:
		dull(Vector3(hx, foot, -21.4), Vector3(hx, tray + 6.0, -21.4), 1.1)
		p.plate(Vector3(hx - 3.0, tray + 6.0, WALL), Vector3(hx + 3.0, tray + 9.6, -20.6), DEEP * 1.6, 0.5)
		hx += d.randf_range(150.0, 236.0)
	for i in 3:
		rod(Vector3(-400.0, tray - 1.0, -27.0 - 6.0 * float(i)), Vector3(wide + 200.0, tray - 1.0, -27.0 - 6.0 * float(i)), [2.2, 1.6, 2.8][i], COAT[i], Kit.M.PLAIN, {"takes": false})
	k.uncard()
	k.card(-12.0)
	for e in at:
		var x: float = float(e[0])
		var cut: bool = bool(e[1])
		p.plate(Vector3(x - 27.0, foot - 1.0, -40.0), Vector3(x + 27.0, foot + 5.0, -18.0), MACHINE * 1.5, 0.5)      # 바닥판을 뚫고 나온 자리의 쇠 테
		for i in 6:
			var r: float = d.randf_range(2.8, 4.6)
			var cx: float = x + (float(i) - 2.5) * 8.4 + d.randf_range(-1.4, 1.4)
			var z: float = -13.0 - 5.0 * float(i % 2)
			var c: Color = COAT[i % 4]
			if cut:
				var low: float = foot + d.randf_range(30.0, 74.0)
				var lean: float = d.randf_range(-9.0, 9.0)
				rod(Vector3(cx, foot + 2.0, z), Vector3(cx + lean * 0.3, lerpf(foot, low, 0.6), z), r, c, Kit.M.PLAIN, {"takes": false})
				rod(Vector3(cx + lean * 0.3, lerpf(foot, low, 0.58), z), Vector3(cx + lean, low, z), r, c, Kit.M.PLAIN, {"takes": false})
				rod(Vector3(cx + lean * 0.80, low - 9.0, z), Vector3(cx + lean, low + 1.2, z), r + 1.0, Color(0.330, 0.336, 0.310), Kit.M.PLAIN, {"takes": false})      # 끝을 감은 테이프
			else:
				var to: float = tray - 3.0 - 3.0 * float(i % 3)
				rod(Vector3(cx, foot + 2.0, z), Vector3(cx, to - 5.0, z), r, c, Kit.M.PLAIN, {"takes": false})
				rod(Vector3(cx, to - 6.0, z), Vector3(cx + 7.0, to, z - 8.0), r, c, Kit.M.PLAIN, {"takes": false})
				rod(Vector3(cx + 6.0, to, z - 8.0), Vector3(wide + 200.0, to, z - 8.0), r, c, Kit.M.PLAIN, {"takes": false})
	k.uncard()
	for e in o.get("lamps", []):
		p.tube(Vector3(float(e[0]), foot + 4.6, -8.0), 18.0, float(e[1]), lamp, WHITE)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:      # 고인 빛. 등과 등 사이에서도 받침이 이어져 보인다
		k.rect_light(Vector3(-460.0 + 293.4 * float(i), foot + 18.0, 64.0), Vector3(146.7, 0.0, 0.0), Vector3(0.0, 9.4, 3.5), Vector3(0.0, 0.35, -0.94), WHITE, 0.34, 46.0, 64.0, fill_)
	k.zone = was

# ── 검문소 ────────────────────────────────────────────────

# 줄을 세우는 쇠 난간 한 줄. xs 는 기둥의 x 들이다.
func queue_rail(xs: Array, foot: float, z: float) -> void:
	var was: int = k._p.size()
	var tint: Color = SHEET * 0.46
	for h in [15.0, 31.0]:
		rod(Vector3(float(xs[0]), foot - float(h), z), Vector3(float(xs[-1]), foot - float(h), z), 1.4, tint, Kit.M.PLAIN)
	for x in xs:
		rod(Vector3(float(x), foot - 31.0, z), Vector3(float(x), foot - SOLE, z), 1.7, tint, Kit.M.PLAIN)
		base(Vector3(float(x), foot - SOLE, z), 5.0, tint * 0.6)
	settle(was)

# 기다리던 사람들의 의자. 긴 보 하나에 앉는 판이 나란히 붙어 있다. x 는 왼쪽 끝, many 는 자리의 수이고, gone 에 적은 차례의 자리는 떨어져 나가 보만 남았다.
func bench(x: float, many: int, foot: float, z: float, tint: Color, gone: Array = []) -> void:
	const W: float = 18.0
	var end: float = x + W * float(many)
	k.card(z)
	k.block(Vector3(x + 2.0, foot - 11.6, z - 2.0), Vector3(end - 2.0, foot - 8.8, z + 2.0), Kit.M.PLAIN, {"tint": DEEP * 1.5, "takes": false})
	var legs: int = maxi(2, int(ceilf(float(many) / 3.0)) + 1)
	for i in legs:
		var lx: float = lerpf(x + 8.0, end - 8.0, float(i) / float(legs - 1))
		k.block(Vector3(lx - 1.3, foot - 10.0, z - 1.6), Vector3(lx + 1.3, foot - 1.0, z + 1.6), Kit.M.PLAIN, {"tint": DEEP * 1.5, "takes": false})
		k.block(Vector3(lx - 1.6, foot - 1.8, z - 10.0), Vector3(lx + 1.6, foot - 0.2, z + 9.0), Kit.M.PLAIN, {"tint": DEEP * 1.5, "takes": false})
	for i in many:
		if i in gone:
			continue
		var c0: float = x + W * (float(i) + 0.5)
		k.block(Vector3(c0 - 7.8, foot - 14.4, z - 6.0), Vector3(c0 + 7.8, foot - 12.2, z + 9.0), Kit.M.PLAIN, {"tint": tint, "r": 1.0, "takes": false})
		k.put(Kit.S.BOX, Vector3(c0, foot - 21.0, z - 8.0), Vector3(7.8, 6.8, 1.2), Kit.M.PLAIN, {"rot": Vector3(-9.0, 0.0, 0.0), "tint": tint, "r": 1.0, "takes": false})
	k.uncard()

# 유리 없는 접수대. 사람 하나가 서류를 받던 자리다. 갓을 씌운 작은 등이 윗판을 비춘다.
func counter(x0: float, x1: float, foot: float, z0: float, z1: float, power: float, group: int) -> void:
	var y: float = foot - 35.0
	k.solid(Vector3(x0 + 5.0, y + 4.0, z0 + 4.0), Vector3(x1 - 5.0, foot - SOLE, z1 - 5.0), Kit.M.PAINT, {"tint": PANEL * 0.9, "wear": 0.36, "r": 1.2, "b": Vector4(0.5, 0.0, 0.0, 1.0), "takes": true}, {"sides": "lr"})
	var m: int = k.mass(Vector3(x0, y - 9.0, z0), Vector3(x1, y + 4.0, z1), {"sides": "lrt", "tol": 10.0})
	k.block(Vector3(x0, y, z0), Vector3(x1, y + 4.0, z1), Kit.M.PLAIN, {"tint": Color(0.062, 0.070, 0.066), "r": 1.0, "takes": false})
	k.block(Vector3(x0 + 22.0, y - 1.6, z0 + 9.0), Vector3(x0 + 46.0, y, z0 + 26.0), Kit.M.PLAIN, {"tint": Color(0.330, 0.345, 0.320), "takes": false})      # 펼쳐 둔 장부
	k.close()
	k.masses[m]["sides"] = "lrt"
	var at := Vector3(x1 - 26.0, y, lerpf(z0, z1, 0.45))
	k.card(at.z)
	rod(at, at + Vector3(0.0, -20.0, 0.0), 1.1, DEEP * 1.6, Kit.M.PLAIN)
	rod(at + Vector3(0.0, -20.0, 0.0), at + Vector3(-14.0, -27.0, 0.0), 1.1, DEEP * 1.6, Kit.M.PLAIN)
	k.put(Kit.S.CONE, at + Vector3(-15.0, -25.0, 0.0), Vector3(6.4, 3.4, 6.4), Kit.M.PLAIN, {"tint": MACHINE * 1.4, "takes": false, "a": Vector4(3.0, 6.4, 0.0, 0.0)})
	k.uncard()
	k.rect_light(at + Vector3(-15.0, -21.0, 0.0), Vector3(3.6, 0.0, 0.0), Vector3(0.0, 0.0, 3.6), Vector3(0.0, 1.0, 0.0), WHITE, power, 44.0, 70.0, group)
	var sx: float = lerpf(x0, x1, 0.42)      # 뒤로 물러난 둥근 걸상
	k.card(z0 - 22.0)
	post(sx, foot - 25.0, foot - 21.0, z0 - 22.0, 7.4, Color(0.030, 0.033, 0.032), Kit.M.PLAIN)
	post(sx, foot - 21.0, foot - 2.0, z0 - 22.0, 1.3, SHEET * 0.5, Kit.M.PLAIN)
	post(sx, foot - 2.6, foot - SOLE, z0 - 22.0, 7.0, SHEET * 0.4, Kit.M.PLAIN)
	k.uncard()

# 유리에 맞고 멈춘 총알의 자국. 가운데는 으스러져 하얗고 흰 금이 사방으로 뻗었지만 뚫리지는 않았다. 금을 뒤보다 어둡게 그리면 벌레로 읽힌다.
func _star(at: Vector3, r: float) -> void:
	var d: RandomNumberGenerator = dice(at)
	var keep: int = k.kind
	k.kind = Kit.LENS
	disc(at, r * 0.17, 0.4, Kit.M.GLOW, {"tint": TUBE, "b": Vector4(0.80, 0.0, 0.0, 0.0), "takes": false})      # 으스러진 유리는 앞뒤의 빛을 모두 흩어 제가 빛나는 것처럼 보인다
	var a: float = d.randf_range(0.0, 1.0)
	while a < TAU:
		var dir := Vector3(cos(a), sin(a), 0.0)
		rod(at + dir * r * 0.12, at + dir * r * d.randf_range(0.38, 1.0), 0.42, TUBE, Kit.M.GLOW, {"b": Vector4(0.62, 0.0, 0.0, 0.0), "takes": false})
		a += d.randf_range(0.36, 0.74)
	k.kind = keep

# 방탄 유리로 앞을 막은 검문 부스. 속의 바닥이 반 걸음 높아서 앉은 사람의 눈이 앞에 선 사람의 눈과 만난다. 불은 켜져 있고 의자는 비어 있다.
# 앞으로 나온 처마 밑의 등이 앞에 선 사람을 비춘다.
# x0~x1 은 겉의 두 옆, z 는 앞면, deep 은 앞뒤 길이, foot 은 바닥, up 은 전선관이 올라가 닿는 천장이다. power 는 [속의 등, 처마 밑의 등]이고 속은 zone 을 mid 로 바꿔 짓는다.
# 창의 네모를 돌려준다. 유리는 그릴 것이 없어서 맞은 자국으로 알린다. 유리에 비친 등을 빛줄기로 걸면 초록 얼룩이나 막대로 읽힌다.
func glass_booth(x0: float, x1: float, z: float, deep: float, foot: float, up: float, power: Vector2, group: int) -> Rect2:
	const SHELL: float = 11.0
	var skin_: Dictionary = {"tint": MACHINE * 1.45, "wear": 0.32, "r": 1.4, "b": Vector4(0.5, 0.0, 0.0, 1.0), "takes": true, "seed": 51}
	var top: float = foot - 132.0
	var win := Rect2(x0 + SHELL, foot - 116.0, x1 - x0 - SHELL * 2.0, 79.0)
	var back: float = z - deep
	var m: int = wall_with(x0, x1, top, foot - SOLE, z, Kit.M.PAINT, skin_, [win], SHELL)
	k.masses[m]["sides"] = ""
	k.reopen(m)
	for x in [x0, x1 - SHELL]:
		k.block(Vector3(float(x), top, back), Vector3(float(x) + SHELL, foot - SOLE, z - SHELL), Kit.M.PAINT, skin_)
	k.block(Vector3(x0, top, back), Vector3(x1, top + SHELL, z - SHELL), Kit.M.PAINT, skin_)
	k.close()
	k.face(m, "l", Vector3(x0, top, back), Vector3(x0 + SHELL, foot, z))
	k.face(m, "r", Vector3(x1 - SHELL, top, back), Vector3(x1, foot, z))
	k.face(m, "t", Vector3(win.position.x, win.end.y, z - SHELL), Vector3(win.end.x, win.end.y + SHELL, z))
	k.face(m, "r", Vector3(x0, win.position.y, z - SHELL), Vector3(x0 + SHELL, win.end.y, z))
	k.face(m, "l", Vector3(x1 - SHELL, win.position.y, z - SHELL), Vector3(x1, win.end.y, z))
	const EAVE: float = 50.0
	k.solid(Vector3(x0 - 9.0, top - 10.0, back - 6.0), Vector3(x1 + 9.0, top + 1.0, z + EAVE), Kit.M.PAINT, {"tint": MACHINE * 0.95, "wear": 0.4, "r": 1.6, "b": Vector4(0.5, 0.0, 0.0, 1.0), "takes": true}, {"sides": "lrt"})
	# 유리 석 장. 가운데 장에는 맞고도 뚫리지 않은 자국이 둘 있다
	var a: float = lerpf(win.position.x, win.end.x, 0.27)
	var b: float = lerpf(win.position.x, win.end.x, 0.73)
	sash(win.position.x, win.end.x, win.position.y, win.end.y, z, [a, b], [], {"wide": 7.0, "deep": 13.0, "tint": MACHINE * 1.3})
	k.card(z - 4.0)
	_star(Vector3(lerpf(a, b, 0.17), lerpf(win.position.y, win.end.y, 0.36), z - 3.6), 14.0)
	_star(Vector3(lerpf(a, b, 0.29), lerpf(win.position.y, win.end.y, 0.55), z - 3.6), 8.0)
	k.uncard()
	# 서류를 밀어 넣는 서랍과 말하는 구멍
	var cx: float = lerpf(a, b, 0.5)
	p.chunk(Vector3(cx - 24.0, win.end.y + 8.0, z), Vector3(cx + 24.0, win.end.y + 20.0, z + 12.0), SHEET * 0.62, 0.4, 1.0, "lrt")
	k.card(z + 2.0)
	p.plate(Vector3(b + 14.0, win.end.y + 7.0, z), Vector3(b + 36.0, win.end.y + 21.0, z + 1.6), SHEET * 0.5, 0.4)
	for i in 3:
		k.block(Vector3(b + 18.0, win.end.y + 10.0 + 3.4 * float(i), z + 1.4), Vector3(b + 32.0, win.end.y + 11.4 + 3.4 * float(i), z + 2.0), Kit.M.PLAIN, DULL)
	k.uncard()
	k.card(z - deep * 0.5)
	rod(Vector3(x0 + 46.0, up, z - deep * 0.5), Vector3(x0 + 46.0, top - 8.0, z - deep * 0.5), 5.0, SHEET * 0.42, Kit.M.GALV, {"b": CLEAN})
	k.uncard()
	# 속
	var was: String = k.zone
	k.zone = "mid"
	const WALL: Color = Color(0.300, 0.335, 0.312)
	var bed: float = foot - 16.0
	k.solid(Vector3(x0 + SHELL, top + SHELL, back - 2.0), Vector3(x1 - SHELL, bed + 4.0, back + 10.0), Kit.M.PLAIN, {"tint": WALL, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true, "seed": 83})
	k.solid(Vector3(x0 + 8.0, top + SHELL, back + 10.0), Vector3(x0 + SHELL + 2.0, bed + 4.0, z - SHELL - 1.0), Kit.M.PLAIN, {"tint": WALL * 0.8, "takes": false}, {"sides": "r"})
	k.solid(Vector3(x1 - SHELL - 2.0, top + SHELL, back + 10.0), Vector3(x1 - 8.0, bed + 4.0, z - SHELL - 1.0), Kit.M.PLAIN, {"tint": WALL * 0.8, "takes": false}, {"sides": "l"})
	k.solid(Vector3(x0 + SHELL, bed, back + 10.0), Vector3(x1 - SHELL, bed + 5.0, z - SHELL - 1.0), Kit.M.PLAIN, {"tint": Color(0.090, 0.098, 0.094), "takes": false}, {"sides": "t"})
	k.solid(Vector3(x0 + SHELL + 2.0, win.end.y + 2.0, z - SHELL - 30.0), Vector3(x1 - SHELL - 2.0, win.end.y + 5.0, z - SHELL - 2.0), Kit.M.PLAIN, {"tint": Color(0.110, 0.104, 0.088), "r": 0.6, "takes": false}, {"sides": "t"})      # 창 밑의 책상
	# 벽에 건 것. 열쇠함과, 근무표를 끼운 판 둘
	k.card(back + 11.0)
	k.block(Vector3(x0 + 40.0, bed - 62.0, back + 10.0), Vector3(x0 + 70.0, bed - 34.0, back + 16.0), Kit.M.PLAIN, {"tint": MACHINE * 1.7, "r": 0.8, "takes": false})
	for i in 2:
		k.block(Vector3(x1 - 78.0 + 23.0 * float(i), bed - 60.0 + 3.0 * float(i), back + 10.0), Vector3(x1 - 62.0 + 23.0 * float(i), bed - 38.0 + 3.0 * float(i), back + 11.4), Kit.M.PLAIN, {"tint": Color(0.460, 0.480, 0.440) * [1.0, 0.72][i], "takes": false})
	k.uncard()
	# 옆으로 돌아간 의자
	var h := Vector3(lerpf(x0, x1, 0.60), bed, lerpf(back, z, 0.46))
	var turn := Basis(Vector3.UP, deg_to_rad(26.0))
	var black: Dictionary = {"tint": Color(0.018, 0.020, 0.020), "takes": false, "rot": Vector3(0.0, 26.0, 0.0)}
	k.card(h.z)
	k.put(Kit.S.BOX, h + turn * Vector3(0.0, -33.0, -8.0), Vector3(9.0, 12.5, 1.7), Kit.M.PLAIN, black.merged({"r": 1.7, "a": Vector4(5.0, 0.0, 0.0, 0.0)}))
	k.put(Kit.S.BOX, h + turn * Vector3(0.0, -50.0, -8.6), Vector3(5.6, 3.0, 1.5), Kit.M.PLAIN, black.merged({"r": 1.5}))      # 머리 받침
	rod(h + turn * Vector3(0.0, -48.0, -8.8), h + turn * Vector3(0.0, -44.0, -8.6), 0.9, Color(0.030, 0.033, 0.032), Kit.M.PLAIN)
	k.put(Kit.S.BOX, h + Vector3(0.0, -16.0, 0.0), Vector3(9.4, 2.0, 8.6), Kit.M.PLAIN, black.merged({"r": 1.6}))
	for s in [-1.0, 1.0]:      # 팔걸이
		rod(h + turn * Vector3(11.0 * float(s), -25.4, -7.0), h + turn * Vector3(11.0 * float(s), -25.4, 5.0), 1.3, Color(0.022, 0.024, 0.024), Kit.M.PLAIN)
		rod(h + turn * Vector3(11.0 * float(s), -25.4, -1.0), h + turn * Vector3(8.6 * float(s), -15.0, -1.0), 0.9, Color(0.030, 0.033, 0.032), Kit.M.PLAIN)
	rod(h + Vector3(0.0, -15.0, 0.0), h + Vector3(0.0, -3.0, 0.0), 1.3, Color(0.110, 0.116, 0.112), Kit.M.PLAIN)
	for i in 5:
		var t: float = TAU * (float(i) + 0.3) / 5.0
		rod(h + Vector3(0.0, -4.0, 0.0), h + Vector3(cos(t) * 9.0, -1.8, sin(t) * 6.4), 0.9, Color(0.026, 0.028, 0.028), Kit.M.PLAIN)
	k.uncard()
	# 책상 위. 목이 굽은 마이크, 꺼진 화면의 등판, 잔 하나
	var dz: float = z - SHELL - 17.0
	var dy: float = win.end.y + 2.0
	k.card(dz)
	run([Vector3(cx + 5.0, dy, dz), Vector3(cx + 5.0, dy - 12.0, dz), Vector3(cx - 5.0, dy - 17.0, dz)], 0.8, {"mat": Kit.M.PLAIN, "tint": Color(0.020, 0.022, 0.022), "bend": 4.0})
	rod(Vector3(cx - 4.0, dy - 16.6, dz), Vector3(cx - 9.0, dy - 18.8, dz), 1.6, Color(0.020, 0.022, 0.022), Kit.M.PLAIN)
	k.block(Vector3(x0 + 30.0, dy - 18.0, dz - 3.0), Vector3(x0 + 54.0, dy - 3.6, dz + 1.0), Kit.M.PLAIN, {"tint": Color(0.024, 0.027, 0.026), "r": 1.2, "takes": false})
	k.block(Vector3(x0 + 40.0, dy - 4.0, dz - 2.0), Vector3(x0 + 44.0, dy, dz + 1.0), Kit.M.PLAIN, {"tint": Color(0.024, 0.027, 0.026), "takes": false})
	post(x1 - 48.0, dy - 5.4, dy, dz, 2.2, Color(0.300, 0.310, 0.290), Kit.M.PLAIN)
	k.uncard()
	k.zone = was
	k.rect_light(Vector3((x0 + x1) * 0.5, top + SHELL + 3.0, lerpf(back, z, 0.52)), Vector3((x1 - x0) * 0.34, 0.0, 0.0), Vector3(0.0, 0.0, 11.0), Vector3(0.0, 1.0, 0.0), WHITE, power.x, 70.0, 89.0, group)
	k.rect_light(Vector3((x0 + x1) * 0.5, top + 3.0, z + EAVE * 0.62), Vector3((x1 - x0) * 0.24, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 1.0, 0.0), WHITE, power.y, 52.0, 80.0, group)
	return win

# 가방을 들여다보는 기계. 굴림대가 통 속을 지나고 통의 두 입에는 납을 넣은 고무 발이 늘어져 있다. 통 위의 화면은 마지막 가방을 그대로 비추고 있다.
func scanner(x0: float, x1: float, foot: float, z0: float, z1: float, group: int) -> void:
	var y: float = foot - 25.0
	var a: float = lerpf(x0, x1, 0.33)
	var b: float = lerpf(x0, x1, 0.72)
	rollers(x0, a, y, z0, z1, {"foot": foot, "legs": [x0 + 9.0, a - 30.0], "tint": MACHINE * 1.5})
	rollers(b, x1, y, z0, z1, {"foot": foot, "legs": [b + 26.0, x1 - 9.0], "tint": MACHINE * 1.5})
	var tint: Color = PANEL * 1.15
	k.mass(Vector3(a, y - 38.0, z0 - 7.0), Vector3(b, foot - SOLE, z1 + 7.0), {"sides": "lrt", "tol": 6.0})
	k.block(Vector3(a, y - 38.0, z0 - 7.0), Vector3(b, foot - SOLE, z1 + 7.0), Kit.M.PLAIN, {"tint": tint, "r": 3.0, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true, "seed": 57})
	for q in [[a - 0.8, a + 1.0], [b - 1.0, b + 0.8]]:      # 통의 입과 늘어진 고무 발
		k.block(Vector3(float(q[0]), y - 27.0, z0 + 3.0), Vector3(float(q[1]), y, z1 - 3.0), Kit.M.PLAIN, HOLE)
		for i in 7:
			var t: float = lerpf(z0 + 4.0, z1 - 4.0, (float(i) + 0.5) / 7.0)
			k.block(Vector3(float(q[0]) - 1.0, y - 27.0, t - 2.4), Vector3(float(q[1]) + 1.0, y - 3.0, t + 2.4), Kit.M.PLAIN, {"tint": Color(0.050, 0.054, 0.052), "takes": false})
	k.block(Vector3(a + 6.0, y - 1.0, z1 + 6.0), Vector3(b - 6.0, y + 0.6, z1 + 7.4), Kit.M.PLAIN, DULL)
	k.block(Vector3(lerpf(a, b, 0.62), y - 1.0, z1 + 6.0), Vector3(lerpf(a, b, 0.62) + 1.2, foot - 4.0, z1 + 7.4), Kit.M.PLAIN, DULL)
	k.block(Vector3(a + 10.0, y - 31.0, z1 + 6.0), Vector3(a + 28.0, y - 21.0, z1 + 7.8), Kit.M.PLAIN, {"tint": Color(0.028, 0.031, 0.030), "takes": false})
	k.close()
	# 화면
	var at := Vector3(b - 26.0, y - 60.0, lerpf(z0, z1, 0.30))
	k.card(at.z + 3.0)
	post(at.x, at.y + 11.0, y - 37.0, at.z, 1.7, DEEP * 1.6, Kit.M.PLAIN)
	k.block(at + Vector3(-18.0, -13.0, -3.0), at + Vector3(18.0, 13.0, 2.0), Kit.M.PLAIN, {"tint": Color(0.022, 0.025, 0.024), "r": 1.2, "takes": false})
	var keep: int = k.kind
	k.kind = Kit.LENS
	var glow: Color = Color(0.62, 0.86, 0.76)
	k.block(at + Vector3(-15.6, -10.8, 2.0), at + Vector3(15.6, 9.6, 2.5), Kit.M.GLOW, {"tint": glow, "b": Vector4(0.80, 0.0, 0.0, 0.0), "r": 0.1})
	for e in [[-11.0, -6.4, 10.4, 6.4, 0.42], [-7.0, -4.0, 5.6, -0.8, 0.05], [-7.0, -0.8, -3.0, 4.8, 0.05], [-1.6, -0.8, 0.5, 1.3, 0.05]]:      # 가방 속에 비친 권총
		k.block(at + Vector3(float(e[0]), float(e[1]), 2.4), at + Vector3(float(e[2]), float(e[3]), 2.9 + (0.3 if float(e[4]) < 0.2 else 0.0)), Kit.M.GLOW, {"tint": glow, "b": Vector4(float(e[4]), 0.0, 0.0, 0.0), "r": 0.1})
	k.kind = keep
	k.uncard()
	k.rect_light(at + Vector3(0.0, 0.0, 4.0), Vector3(15.6, 0.0, 0.0), Vector3(0.0, 10.0, 0.0), Vector3(0.0, 0.2, 1.0), Color(0.70, 1.0, 0.86), 1.6, 60.0, 86.0, group)
	# 바구니. 들어가는 쪽에는 빈 것이 쌓였고, 나온 쪽의 하나에는 신발 한 켤레가 그대로 있다
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z0))
	var bin: Color = Color(0.180, 0.196, 0.188)
	var mid: float = lerpf(z0, z1, 0.5)
	k.mass(Vector3(x0 + 10.0, y - 19.0, mid - 12.0), Vector3(x0 + 42.0, y - 0.6, mid + 12.0), {"sides": "lrt", "tol": 5.0})
	for i in 5:
		var o: float = d.randf_range(-1.4, 1.4)
		k.block(Vector3(x0 + 11.0 + o, y - 3.8 - 3.6 * float(i), mid - 11.0), Vector3(x0 + 41.0 + o, y - 0.6 - 3.6 * float(i), mid + 11.0), Kit.M.PLAIN, {"tint": bin * d.randf_range(0.85, 1.1), "r": 0.9, "takes": false})
	k.block(Vector3(x0 + 14.0, y - 19.0, mid - 8.6), Vector3(x0 + 38.0, y - 18.0, mid + 8.6), Kit.M.PLAIN, DULL)
	k.close()
	var q0: float = b + 30.0
	var q1: float = b + 62.0
	k.mass(Vector3(q0 - 1.0, y - 11.0, mid - 12.0), Vector3(q1 + 1.0, y - 0.6, mid + 12.0), {"sides": "lrt", "tol": 8.0})
	for e in [[Vector3(q0, y - 5.4, mid + 9.8), Vector3(q1, y - 0.6, mid + 11.0)], [Vector3(q0, y - 5.4, mid - 11.0), Vector3(q1, y - 0.6, mid - 9.8)], [Vector3(q0, y - 5.4, mid - 11.0), Vector3(q0 + 1.4, y - 0.6, mid + 11.0)], [Vector3(q1 - 1.4, y - 5.4, mid - 11.0), Vector3(q1, y - 0.6, mid + 11.0)], [Vector3(q0, y - 1.7, mid - 11.0), Vector3(q1, y - 0.6, mid + 11.0)]]:
		k.block(e[0], e[1], Kit.M.PLAIN, {"tint": bin, "takes": false})
	for s in [-1.0, 1.0]:
		k.put(Kit.S.BALL, Vector3((q0 + q1) * 0.5, y - 4.4, mid + 4.0 * float(s)), Vector3(8.4, 3.2, 2.8), Kit.M.PLAIN, {"tint": Color(0.034, 0.032, 0.029), "takes": false})
		k.put(Kit.S.BALL, Vector3((q0 + q1) * 0.5 - 4.6, y - 6.8, mid + 4.0 * float(s)), Vector3(3.6, 3.2, 2.6), Kit.M.PLAIN, {"tint": Color(0.034, 0.032, 0.029), "takes": false})
	k.close()

# 얼굴을 찍는 자리. 벽에 건 흰 막이 바닥까지 내려와 앞으로 깔리고, 키를 재는 줄이 그어져 있다. 두 등은 켜져 있지만 앞에 선 사람은 없다.
func photo_spot(x: float, foot: float, wall: float, power: float, group: int, ground_: int) -> void:
	const CLOTH_: Color = Color(0.520, 0.560, 0.535)
	const HALF: float = 60.0
	var top: float = foot - 112.0
	k.mass(Vector3(x - HALF, top, wall), Vector3(x + HALF, foot - SOLE, wall + 3.0), {"sides": "", "tol": 4.0})
	k.block(Vector3(x - HALF, top, wall), Vector3(x + HALF, foot - SOLE, wall + 2.0), Kit.M.PLAIN, {"tint": CLOTH_, "b": Vector4(0.2, 0.0, 0.0, 0.0), "r": 0.6, "takes": true, "seed": 91})
	for i in 7:      # 키를 재는 줄. 하나 걸러 길게 그었다
		var y: float = foot - 42.0 - 8.4 * float(i)
		var w: float = HALF - (5.0 if i % 2 == 0 else 34.0)
		k.block(Vector3(x - HALF + 5.0, y - (0.8 if i % 2 == 0 else 0.45), wall + 1.8), Vector3(x + w, y + (0.8 if i % 2 == 0 else 0.45), wall + 2.5), Kit.M.PLAIN, {"tint": Color(0.040, 0.044, 0.042), "takes": false})
	k.close()
	k.card(wall + 4.0)
	rod(Vector3(x - HALF - 6.0, top, wall + 5.0), Vector3(x + HALF + 6.0, top, wall + 5.0), 2.8, SHEET * 0.6, Kit.M.PLAIN)
	k.uncard()
	k.solid(Vector3(x - HALF, foot - 0.6, wall + 2.0), Vector3(x + HALF, foot + 4.0, wall + 66.0), Kit.M.PLAIN, {"tint": CLOTH_ * 0.86, "b": Vector4(0.4, 0.0, 0.0, 0.0), "r": 0.0, "takes": true}, {"sides": "t", "look": "floor", "with": ground_})
	for s in [-1.0, 1.0]:      # 발을 놓는 자리
		k.mark(Kit.K.STRIPE, Vector3(x + 6.0 * float(s), foot - 0.6, wall + 38.0), Vector2(3.4, 9.0), Kit.F.TOP, Color(0.030, 0.033, 0.032), 0.94, Vector4.ZERO, -7.0 * float(s))
	for s in [-1.0, 1.0]:      # 갓을 씌운 네모난 등. 막을 향해 돌아서 있어서 등판이 보인다
		var at := Vector3(x + 98.0 * float(s), foot - 84.0, wall + 92.0)
		var aim := Vector3(-0.70 * float(s), 0.18, -1.0).normalized()
		var side: Vector3 = aim.cross(Vector3.UP).normalized()
		var q := Basis(side, aim.cross(side), aim).orthonormalized().get_rotation_quaternion()
		k.card(at.z)
		k.put(Kit.S.BOX, at, Vector3(14.0, 14.0, 5.4), Kit.M.PLAIN, {"quat": q, "tint": Color(0.024, 0.027, 0.026), "r": 1.4, "takes": false})
		k.put(Kit.S.BOX, at + aim * 5.7, Vector3(12.6, 12.6, 0.5), Kit.M.PLAIN, {"quat": q, "tint": Color(0.5, 0.55, 0.52), "takes": false})
		rod(at + Vector3(0.0, 5.0, 0.0), Vector3(at.x, foot - 11.0, at.z), 1.3, DEEP * 1.5, Kit.M.PLAIN)
		for t in [-1.0, 0.0, 1.0]:
			rod(Vector3(at.x, foot - 17.0, at.z), Vector3(at.x + 13.0 * float(t), foot - 1.0, at.z + (9.0 if float(t) == 0.0 else -5.0)), 0.9, DEEP * 1.5, Kit.M.PLAIN)
		k.uncard()
		k.rect_light(at + aim * 7.0, side * 12.0, aim.cross(side).normalized() * 12.0, aim, WHITE, power, 24.0, 43.0, group)
	# 사진기를 얹은 기둥. 막을 바라본다
	var cz: float = wall + 132.0
	k.card(cz)
	rod(Vector3(x + 22.0, foot - 44.0, cz), Vector3(x + 22.0, foot - SOLE, cz), 1.9, DEEP * 1.4, Kit.M.PLAIN)
	k.block(Vector3(x + 15.0, foot - 54.0, cz - 7.0), Vector3(x + 29.0, foot - 43.0, cz + 6.0), Kit.M.PLAIN, {"tint": Color(0.022, 0.024, 0.024), "r": 1.4, "takes": false})
	base(Vector3(x + 22.0, foot - SOLE, cz), 7.0, DEEP * 1.4)
	k.uncard()

# 두꺼운 벽에 낸 감시 틈. 벽을 속으로 갈수록 좁게 계단으로 깎았고 그 끝에 쇠살로 나눈 두꺼운 유리가 있다. 위에서 내려 닫는 쇠 덮개가 반쯤 올라가 있다. 불빛이 칼날처럼 바닥에 눕는다.
# g 는 벽의 앞면에 난 구멍이고, 벽은 부르는 쪽이 wall_with 로 g 를 뚫어 짓는다. step 은 한 단의 깊이다. 속의 유리 네모를 돌려준다.
func embrasure(g: Rect2, z: float, skin_: Dictionary, step: float, power: float, group: int) -> Rect2:
	var at: Rect2 = g
	var f: float = z
	for i in 3:
		var inner: Rect2 = at.grow_individual(-13.0, -[7.0, 7.0, 5.0][i], -13.0, -[11.0, 9.0, 5.0][i])
		f -= step
		var m: int = wall_with(at.position.x - 5.0, at.end.x + 5.0, at.position.y - 5.0, at.end.y + 5.0, f, Kit.M.CONCRETE if i < 2 else Kit.M.PAINT, skin_ if i < 2 else {"tint": IRON * 1.2, "wear": 0.4, "r": 1.0, "takes": true}, [inner], step)
		k.masses[m]["sides"] = ""
		k.face(m, "t", Vector3(inner.position.x, inner.end.y, f - step), Vector3(inner.end.x, inner.end.y + 5.0, f))
		k.face(m, "r", Vector3(inner.position.x - 5.0, inner.position.y, f - step), Vector3(inner.position.x, inner.end.y, f))
		k.face(m, "l", Vector3(inner.end.x, inner.position.y, f - step), Vector3(inner.end.x + 5.0, inner.end.y, f))
		at = inner
	var pane: float = f - step * 0.6
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.card(pane)
	k.block(Vector3(at.position.x - 4.0, at.position.y - 4.0, pane - 2.0), Vector3(at.end.x + 4.0, at.end.y + 4.0, pane), Kit.M.GLOW, {"tint": TUBE, "b": Vector4(1.15, 0.0, 0.0, 0.0), "r": 0.1})
	k.uncard()
	k.kind = keep
	k.card(pane + 3.0)
	for t in [0.30, 0.66]:
		k.block(Vector3(lerpf(at.position.x, at.end.x, float(t)) - 2.2, at.position.y - 3.0, pane + 0.5), Vector3(lerpf(at.position.x, at.end.x, float(t)) + 2.2, at.end.y + 3.0, pane + 4.0), Kit.M.PLAIN, {"tint": Color(0.020, 0.023, 0.022), "takes": false})
	k.uncard()
	# 반쯤 올라간 쇠 덮개와, 그것이 타고 내려오는 두 홈
	k.card(f + 2.0)
	p.plate(Vector3(at.position.x - 5.0, at.position.y - 9.0, f), Vector3(at.end.x + 5.0, at.position.y + at.size.y * 0.32, f + 2.6), SHEET * 0.42, 0.5)
	for x in [at.position.x - 8.0, at.end.x + 3.0]:
		p.plate(Vector3(float(x), at.position.y - 9.0, f), Vector3(float(x) + 5.0, at.end.y + 5.0, f + 4.4), DEEP * 1.8, 0.5)
	k.block(Vector3(at.get_center().x - 9.0, at.position.y + at.size.y * 0.32 - 4.0, f + 2.0), Vector3(at.get_center().x + 9.0, at.position.y + at.size.y * 0.32 - 1.6, f + 5.0), Kit.M.PLAIN, {"tint": DEEP * 2.2, "r": 0.8, "takes": false})      # 손잡이
	k.uncard()
	k.rect_light(Vector3(at.get_center().x, lerpf(at.position.y, at.end.y, 0.66), f + 1.0), Vector3(at.size.x * 0.48, 0.0, 0.0), Vector3(0.0, at.size.y * 0.24, 0.0), Vector3(0.0, 0.62, 0.78), WHITE, power, 26.0, 48.0, group)
	return at

# 굵은 두 기둥이 드는 감시 보도 한 토막. 기둥은 발판의 가운데 줄에 서고 앞뒤로 팔을 뻗는다. brace 를 켜면 기둥 사이에 엇가새가 들어간다.
func pylon(x0: float, x1: float, y: float, foot: float, half: float = 8.0, brace: bool = false) -> void:
	var was: int = k._p.size()
	const Z: float = -34.0
	_deck(x0, x1, y, -70.0, 6.4, {})
	for z in [-62.0, -14.0]:
		k.bar(Kit.S.CHANNEL, Vector3(x0 + 7.0, y + 8.0, float(z)), Vector3(x1 - 7.0, y + 8.0, float(z)), 4.4, 2.2, Kit.M.PAINT, {"tint": DEEP * 1.2, "wear": 0.5, "a": Vector4(1.0, 0.0, 0.0, 0.0)})
	var a: float = x0 + 26.0
	var b: float = x1 - 26.0
	for x in [a, b]:
		bar(Vector3(float(x), y + 15.0, -66.0), Vector3(float(x), y + 15.0, -6.0), 3.0, 4.4, DEEP * 1.5)
		steel(Vector3(float(x), y + 18.0, Z), Vector3(float(x), foot - SOLE, Z), half, half, MACHINE * 1.15, 0.4)
		base(Vector3(float(x), foot - SOLE, Z), half + 6.0, DEEP)
	if brace:
		rod(Vector3(a, y + 34.0, Z), Vector3(b, foot - 14.0, Z), 1.8, DEEP * 1.6)
		rod(Vector3(b, y + 34.0, Z - 4.0), Vector3(a, foot - 14.0, Z - 4.0), 1.8, DEEP * 1.6)
	p.railing(x0 + 1.0, x1 - 1.0, y, -66.0, 33.0, 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	settle(was)

# 벽에서 내민 콘크리트 턱. 계단으로 깎은 받침이 밑을 든다. y 는 밟는 윗면, wall 은 벽의 앞면, at 은 받침의 [가운데 x, 반 너비] 들이다. drop 은 받침 한 단의 높이, foot 을 적으면 받침이 바닥까지 내려온다.
func ledge(x0: float, x1: float, y: float, wall: float, at: Array, o: Dictionary = {}) -> void:
	const T: float = 17.0
	var tint: Color = Parts.CONC * float(o.get("dim", 0.62))
	var opt: Dictionary = {"tint": tint, "b": Vector4(1000.0, 1000.0, 0.8, 0.5), "wear": 0.8, "r": 1.6, "seed": 211}
	var m: int = _open(Vector3(x0, y, wall), Vector3(x1, y + T, 6.4), {"sides": "t"})
	k.block(Vector3(x0, y, wall), Vector3(x1, y + T, 5.4), Kit.M.CONCRETE, opt)
	lip(x0, x1, y, 3.6, 6.4)
	_shut()
	for side in ["l", "r"]:
		k.face(m, str(side), Vector3(x0, y, wall), Vector3(x1, y + T, 6.4))
	var drop: float = float(o.get("drop", 22.0))
	var arm: Dictionary = opt.merged({"tint": Parts.CONC * 1.10}, true)      # 받침은 턱의 그늘 속에 있어서 밝은 콘크리트로 지어야 턱을 드는 것으로 읽힌다
	for e in at:
		var x: float = float(e[0])
		var w: float = float(e[1])
		for i in 3:
			var z: float = lerpf(-22.0, wall, (float(i) + float(o.get("lean", 0.35))) / 3.2)
			var y1: float = y + T + drop * float(i + 1)
			if i == 2 and o.has("foot"):
				y1 = float(o["foot"]) - SOLE
			k.solid(Vector3(x - w, y + T + drop * float(i), wall), Vector3(x + w, y1, z), Kit.M.CONCRETE, arm, {"sides": "lr"})

# 벽에 난 여닫이 철문. x 는 가운데, half 는 반 너비, h 는 높이다. 눈높이에 가는 유리 한 줄이 있고 손잡이 쪽은 발길에 칠이 벗겨졌다.
func steel_door(x: float, foot: float, z: float, half: float, h: float, tint: Color) -> void:
	k.card(z + 2.0)
	k.block(Vector3(x - half - 5.0, foot - h - 5.0, z - 1.0), Vector3(x + half + 5.0, foot - SOLE, z + 3.0), Kit.M.PAINT, {"tint": tint * 0.72, "wear": 0.34, "r": 0.8, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true})
	k.block(Vector3(x - half, foot - h, z + 1.0), Vector3(x + half, foot - 2.0, z + 3.8), Kit.M.PAINT, {"tint": tint, "wear": 0.30, "r": 0.6, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": int(absf(x)) % 97})
	k.block(Vector3(x - half * 0.24, foot - h * 0.78, z + 3.0), Vector3(x + half * 0.24, foot - h * 0.68, z + 4.2), Kit.M.PLAIN, {"tint": Color(0.012, 0.014, 0.014), "takes": false})
	k.block(Vector3(x + half * 0.66, foot - h * 0.46, z + 3.0), Vector3(x + half * 0.80, foot - h * 0.36, z + 6.0), Kit.M.PLAIN, {"tint": SHEET * 0.6, "r": 0.5, "takes": false})
	k.uncard()

# 천장에 박은 네모난 등. y 는 천장의 아랫면이고 half 는 판의 반 크기다. power 가 0 이면 꺼진 판이다.
func troffer(x: float, y: float, z: float, half: Vector2, power: float, group: int, shine: float = 3.0) -> void:
	k.solid(Vector3(x - half.x - 4.0, y - 2.0, z - half.y - 4.0), Vector3(x + half.x + 4.0, y + 1.4, z + half.y + 4.0), Kit.M.PLAIN, {"tint": MACHINE * 1.6, "takes": false}, {"sides": "b"})
	var keep: int = k.kind
	if power > 0.0:
		k.kind = Kit.LENS
	k.solid(Vector3(x - half.x, y - 2.0, z - half.y), Vector3(x + half.x, y + 2.0, z + half.y), Kit.M.LAMP if power > 0.0 else Kit.M.PLAIN,
		{"tint": TUBE, "b": Vector4(shine, 0.0, 0.0, 0.0), "r": 0.1} if power > 0.0 else {"tint": Color(0.150, 0.165, 0.155), "takes": false}, {"sides": "b"})
	k.kind = keep
	if power > 0.0:
		k.rect_light(Vector3(x, y + 3.0, z), Vector3(half.x * 0.96, 0.0, 0.0), Vector3(0.0, 0.0, half.y * 0.96), Vector3(0.0, 1.0, 0.0), WHITE, power, 68.0, 89.0, group)

# 뒷벽과 천장이 만나는 데에 낸 홈. 앞을 가린 턱 뒤에서 나온 빛이 벽을 훑고 내려온다. y 는 천장의 아랫면, wall 은 뒷벽의 앞면이다.
func cove(x0: float, x1: float, y: float, wall: float, power: float, group: int) -> void:
	k.solid(Vector3(x0, y - 1.0, wall + 16.0), Vector3(x1, y + 11.0, wall + 21.0), Kit.M.PLAIN, {"tint": MACHINE * 1.3, "r": 0.6, "takes": false}, {"sides": "lrb"})
	for x in [x0, x1 - 2.0]:
		k.block(Vector3(float(x), y - 1.0, wall), Vector3(float(x) + 2.0, y + 10.0, wall + 16.0), Kit.M.PLAIN, {"tint": MACHINE * 1.3, "takes": false})
	if power > 0.0:
		var many: int = maxi(1, int((x1 - x0) / 240.0))
		var half: float = (x1 - x0) * 0.5 / float(many)
		for i in many:
			k.rect_light(Vector3(x0 + half * (2.0 * float(i) + 1.0), y + 3.0, wall + 9.0), Vector3(half * 0.97, 0.0, 0.0), Vector3(0.0, 0.0, 3.4), Vector3(0.0, 1.0, -0.12), WHITE, power, 60.0, 86.0, group)

# 구역의 끝을 보는 감시 카메라. at 은 벽이나 천장에 붙은 자리, way 는 바라보는 쪽(-1 왼쪽, 1 오른쪽)이다.
func cctv(at: Vector3, way: float) -> void:
	k.card(at.z)
	p.plate(at + Vector3(-5.0, -3.0, -4.0), at + Vector3(5.0, 0.0, 4.0), MACHINE * 1.4, 0.4)
	rod(at, at + Vector3(4.0 * way, 13.0, 0.0), 1.5, MACHINE * 1.4, Kit.M.PLAIN)
	k.put(Kit.S.BOX, at + Vector3(12.0 * way, 17.0, 0.0), Vector3(12.0, 5.0, 5.0), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 17.0 * way), "tint": SHEET * 0.62, "r": 1.4, "takes": false})
	k.put(Kit.S.BOX, at + Vector3(23.4 * way, 20.6, 0.0), Vector3(2.0, 3.6, 3.6), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 17.0 * way), "tint": Color(0.014, 0.015, 0.015), "takes": false})
	k.uncard()

# 바닥 아래의 기초. 앞으로 갈수록 기둥이 굵어지고 사이가 좁아진다. piers 는 [가운데 x, 반 너비] 들이고, 관 두 줄은 stop 이 가리키는 기둥 속으로 들어가 끝난다.
# lamp 는 등의 빛 묶음, fill_ 은 고인 빛의 묶음이다. o: lamps([x, 세기]들), stop(기둥의 차례), thick(66)
func footing(map: Dictionary, lamp: int, fill_: int, piers: Array, o: Dictionary = {}) -> void:
	const WALL: float = -66.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 66.0))
	var deep: float = foot + 420.0
	var was: String = k.zone
	k.zone = "low"
	k.block(Vector3(-400.0, foot - 6.0, WALL - 40.0), Vector3(wide + 200.0, deep, WALL), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.50, "b": Vector4(268.0, 112.0, 1.0, 1.0), "wear": 0.5, "seed": 171})
	for e in piers:
		k.solid(Vector3(float(e[0]) - float(e[1]), foot, WALL), Vector3(float(e[0]) + float(e[1]), deep, -7.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.76, "b": Vector4(1000.0, 118.0, 0.7, 0.8), "wear": 0.9, "r": 1.8, "seed": 172}, {"sides": "lr"})
	var stop: Array = piers[int(o.get("stop", piers.size() - 1))]
	var end: float = float(stop[0]) - float(stop[1]) + 6.0
	k.card(-30.0)
	for e in [[foot + 34.0, 7.0, 0.46], [foot + 56.0, 4.6, 0.36]]:
		rod(Vector3(-400.0, float(e[0]), -32.0), Vector3(end, float(e[0]), -32.0), float(e[1]), SHEET * float(e[2]), Kit.M.GALV, {"b": CLEAN, "takes": true})
	var d := RandomNumberGenerator.new()
	d.seed = 173
	var x: float = -360.0
	while x < end - 30.0:
		dull(Vector3(x, foot, -24.0), Vector3(x, foot + 62.0, -24.0), 1.1)
		p.plate(Vector3(x - 3.0, foot + 61.0, -40.0), Vector3(x + 3.0, foot + 64.0, -22.0), DEEP * 1.8, 0.5)
		x += d.randf_range(150.0, 240.0)
	k.uncard()
	for e in o.get("lamps", []):
		p.tube(Vector3(float(e[0]), foot + 4.6, -8.0), 18.0, float(e[1]), lamp, WHITE)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * float(i), foot + 18.0, 64.0), Vector3(146.7, 0.0, 0.0), Vector3(0.0, 9.4, 3.5), Vector3(0.0, 0.35, -0.94), WHITE, 0.34, 46.0, 64.0, fill_)
	k.zone = was
