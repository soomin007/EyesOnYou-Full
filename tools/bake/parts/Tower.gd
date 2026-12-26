extends "res://tools/bake/parts/Mast.gd"

# 송신탑 마당의 부품. 지선이 잡아 주는 네모난 철탑, 탑을 올려다보는 투광등, 지선과 앵커, 차단기 함, 땅에 뉘어 둔 예비 철골이 들어 있다.
#     var t: RefCounted = Tower.new(kit)
#     t.tower(Vector3(2105.0, 456.0, -880.0), 100.0, -260.0, 178.0)
#
# 탑의 생김새는 지선으로 세우는 방송용 철탑을 따랐다. 굵은 다리 넷을 엇갈린 살이 엮고, 마디마다 가로대가 있고, 지선이 걸리는 높이에는 다리를 두르는 굵은 고리가 있다.
# 지선은 한 앵커에서 여러 높이로 부챗살처럼 올라간다. 앵커마다 콘크리트 덩어리가 땅속까지 이어져 당기는 힘을 무게로 버틴다.

# ── 철탑 ────────────────────────────────────────────────────

# at 은 기단 윗면의 가운데, half 는 다리 사이의 반, top 은 위 끝(화면 밖까지 올린다), step 은 마디의 높이다.
# 앞뒤의 면은 저마다 한 장이고 양옆의 면은 접힌 그림이다. 그래서 카메라가 지나가면 앞뒤의 살이 서로 엇갈려 움직인다.
# o: leg(다리의 반지름 8.4), thin(살의 반지름 3.4), tint, ring(지선이 걸리는 고리의 높이들), eye(양옆의 면을 굽는 눈의 x)
# 방의 끝 가까이에 선 탑은 eye 에 카메라가 탑을 가장 오래 바라보는 자리를 적는다. 적지 않으면 방의 끝에 걸린 눈이 옆면을 가늘게 담아, 멀리서 볼 때 살이 굵고 톱니가 진다.
func tower(at: Vector3, half: float, top: float, step: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", ZINC * 0.9)
	var leg: float = float(o.get("leg", 8.4))
	var thin: float = float(o.get("thin", 3.4))
	var rings: Array = o.get("ring", [])
	for s in [-1.0, 1.0]:
		var z: float = at.z + half * float(s)
		k.card(z)
		_web(Vector3(at.x - half, at.y, z), Vector3(at.x + half, at.y, z), top, step, thin, tint)
		for e in [-1.0, 1.0]:
			var x: float = at.x + half * float(e)
			rod(Vector3(x, at.y - 4.0, z), Vector3(x, top, z), leg, tint)
			var y: float = at.y - step
			while y > top:      # 다리 토막을 잇는 이음
				k.put(Kit.S.CYL, Vector3(x, y + 13.0, z), Vector3(leg + 4.0, 2.6, leg + 4.0), Kit.M.PAINT, paint(tint * 0.8, 0.5))
				y -= step
			k.block(Vector3(x - 18.0, at.y - 4.6, z - 18.0), Vector3(x + 18.0, at.y, z + 18.0), Kit.M.PAINT, paint(tint * 0.8, 0.6))
			k.block(Vector3(x - 15.0, at.y - 24.0, z - 1.4), Vector3(x + 15.0, at.y - 4.0, z + 1.4), Kit.M.PAINT, paint(tint * 0.9, 0.5))
			for b in [-14.0, 14.0]:
				k.put(Kit.S.CYL, Vector3(x + float(b), at.y - 6.0, z + 14.0), Vector3(2.4, 2.2, 2.4), Kit.M.PAINT, paint(tint, 0.5))
		for h in rings:
			k.block(Vector3(at.x - half - 27.0, float(h) - 8.0, z - 5.0), Vector3(at.x + half + 27.0, float(h) + 8.0, z + 5.0), Kit.M.PAINT, paint(tint * 0.85, 0.5))
		k.uncard()
	for e in [-1.0, 1.0]:
		var x: float = at.x + half * float(e)
		k.fold(Vector2(x, at.z - half), Vector2(x, at.z + half), top, at.y, float(o.get("eye", NAN)))
		_web(Vector3(x, at.y, at.z - half), Vector3(x, at.y, at.z + half), top, step, thin, tint)
		for h in rings:
			k.block(Vector3(x - 5.0, float(h) - 8.0, at.z - half - 27.0), Vector3(x + 5.0, float(h) + 8.0, at.z + half + 27.0), Kit.M.PAINT, paint(tint * 0.85, 0.5))
		k.unfold()

# 두 다리 사이의 살. a 와 b 는 두 다리의 발이다. 마디마다 가로대가 있고 그 사이를 엇갈린 살 둘이 잇는다. 살이 만나는 자리에는 덧판을 댄다.
func _web(a: Vector3, b: Vector3, top: float, step: float, thin: float, tint: Color) -> void:
	var y: float = a.y
	var way: Vector3 = (b - a).normalized()
	while y > top:
		var up: float = y - step
		if y < a.y - 1.0:
			rod(Vector3(a.x, y, a.z), Vector3(b.x, y, b.z), thin * 1.1, tint)
		rod(Vector3(a.x, y - 20.0, a.z), Vector3(b.x, up + 8.0, b.z), thin, tint)
		rod(Vector3(b.x, y - 20.0, b.z), Vector3(a.x, up + 8.0, a.z), thin, tint)
		var c: Vector3 = (a + b) * 0.5 + Vector3(0.0, (y + up) * 0.5 - 6.0 - (a.y + b.y) * 0.5, 0.0)
		var plate: Vector3 = way.abs() * 9.0 + Vector3(0.0, 9.0, 0.0) + (Vector3.ONE - way.abs() - Vector3(0.0, 1.0, 0.0)) * 1.4
		k.put(Kit.S.BOX, c, plate, Kit.M.PAINT, paint(tint * 0.9, 0.5))
		y = up

# 기단의 네 모서리에 앉아 탑을 올려다보는 투광등. at 은 유리의 가운데, seat 는 받침이 앉은 면의 높이다. 두 팔이 머리를 양옆에서 문다.
# o: size(유리의 반 너비와 반 깊이), group, inner, outer, shine
func uplight(at: Vector3, seat: float, aim: Vector3, power: float, o: Dictionary = {}) -> void:
	var size: Vector2 = o.get("size", Vector2(21.0, 14.0))
	var d: Vector3 = (aim - at).normalized()
	var u: Vector3 = Vector3.BACK.cross(d).normalized()
	var v: Vector3 = d.cross(u).normalized()
	var skin: Dictionary = paint(BOLD, 0.5, {"quat": Basis(u, v, d).get_rotation_quaternion(), "r": 1.2})
	var hub: Vector3 = at - d * 10.0
	k.card(at.z)
	k.put(Kit.S.BOX, hub, Vector3(size.x + 1.8, size.y + 1.8, 9.4), Kit.M.PAINT, skin)
	for i in 5:
		k.put(Kit.S.BOX, at - d * 23.0 + u * (float(i) - 2.0) * size.x * 0.40, Vector3(0.7, size.y * 0.8, 4.0), Kit.M.PAINT, skin)
	for e in [-1.0, 1.0]:
		var pin: Vector3 = hub + u * (size.x + 4.0) * float(e)
		k.block(Vector3(pin.x - 1.5, pin.y - 5.0, at.z - 4.0), Vector3(pin.x + 1.5, seat, at.z + 4.0), Kit.M.PAINT, paint(BOLD * 0.8, 0.5))
	k.block(Vector3(hub.x - size.x - 7.0, seat - 3.0, at.z - 9.0), Vector3(hub.x + size.x + 7.0, seat, at.z + 9.0), Kit.M.PAINT, paint(BOLD * 0.8, 0.6))
	var was: String = k.zone
	if o.has("on"):      # 켜고 끄는 등. 꺼진 유리는 여기에, 켜진 유리는 켜진 모습에만 있는 자리 on 에 담는다
		lens(at, u * size.x, v * size.y, d, 0.0)
		k.uncard()
		k.zone = str(o["on"])
		k.card(at.z + 1.0)
	lens(at, u * size.x, v * size.y, d, power, {"group": int(o.get("group", 1)), "col": WHITE, "glass": TUBE_, "shine": float(o.get("shine", 9.0)), "inner": float(o.get("inner", 26.0)), "outer": float(o.get("outer", 52.0))})
	if power > 0.0:      # 볼록한 유리. 등이 위를 보고 있어도 켜져 있는 것이 보인다
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.put(Kit.S.BALL, at - d * 3.0, Vector3(size.x * 0.82, size.x * 0.52, size.y * 0.82), Kit.M.LAMP, {"tint": TUBE_, "b": Vector4(float(o.get("shine", 9.0)), 0.0, 0.0, 0.0)})
		k.kind = keep
	k.uncard()
	k.zone = was

# ── 지선 ────────────────────────────────────────────────────

# 한 앵커에서 탑의 한 모서리로 가는 지선들과, 그것을 땅에 붙드는 앵커 판. 모두 같은 세로 면에 놓이므로 한 장에 담는다.
# foot 은 앵커 판이 선 자리(콘크리트의 윗면), to 는 지선이 걸리는 모서리의 (x, z), highs 는 걸리는 높이들이다. cut 보다 높은 데는 화면에 들 일이 없어 그리지 않는다.
func stays(foot: Vector3, to: Vector2, highs: Array, cut: float, r: float = 1.6, tint: Color = Color(0.300, 0.300, 0.297)) -> void:
	var flat := Vector3(to.x - foot.x, 0.0, to.y - foot.z).normalized()
	var turn: Quaternion = Basis(flat, Vector3.UP, flat.cross(Vector3.UP)).get_rotation_quaternion()
	var lows: Array[Vector3] = []
	var ends: Array[Vector3] = []
	var far: float = 0.0
	var top: float = foot.y
	for i in highs.size():
		var low: Vector3 = foot + flat * (12.0 - 13.0 * float(i)) + Vector3(0.0, -13.0 - 11.0 * float(i), 0.0)
		var high := Vector3(to.x, float(highs[i]), to.y)
		var end: Vector3 = high if high.y >= cut else low.lerp(high, (low.y - cut) / (low.y - high.y))
		lows.append(low)
		ends.append(end)
		far = maxf(far, Vector2(end.x - foot.x, end.z - foot.z).length())
		top = minf(top, end.y)
	var a: Vector3 = foot - flat * 34.0
	var b: Vector3 = foot + flat * (far + 2.0)
	k.fold(Vector2(a.x, a.z), Vector2(b.x, b.z), top - 3.0, foot.y)
	k.put(Kit.S.BOX, foot - flat * 4.0 + Vector3(0.0, -1.6, 0.0), Vector3(29.0, 1.6, 8.0), Kit.M.PAINT, paint(BOLD, 0.6, {"quat": turn}))
	k.put(Kit.S.BOX, foot + flat * 2.0 + Vector3(0.0, -10.0, 0.0), Vector3(19.0, 8.4, 1.8), Kit.M.PAINT, paint(BOLD * 1.2, 0.5, {"quat": turn}))
	if highs.size() > 1:
		k.put(Kit.S.BOX, foot - flat * 3.0 + Vector3(0.0, -22.0, 0.0), Vector3(11.0, 5.0, 1.8), Kit.M.PAINT, paint(BOLD * 1.2, 0.5, {"quat": turn}))
	for i in lows.size():
		var way: Vector3 = (ends[i] - lows[i]).normalized()
		k.bar(Kit.S.CYL, lows[i] + way * 6.0, ends[i], r, r, Kit.M.PLAIN, {"tint": tint, "b": Vector4(0.5, 0.0, 0.0, 0.0), "r": 0.1})
		for e in [[0.0, 12.0, 2.0], [14.0, 40.0, 1.5], [42.0, 54.0, 2.0]]:      # 줄을 조이는 나사와 양 끝의 고리
			k.bar(Kit.S.CYL, lows[i] + way * float(e[0]), lows[i] + way * float(e[1]), r * float(e[2]), r * float(e[2]), Kit.M.PAINT, paint(ZINC * 1.1, 0.4))
	k.unfold()

# ── 차단기 ──────────────────────────────────────────────────

# 송신기에서 온 도파관을 끊고 잇는 함. 지붕이 발판이고 그 위에 손잡이가 달린다. 가운데 문의 유리 너머로 칼날 셋이 보인다.
func breaker(x0: float, x1: float, y: float, foot: float, z0: float, z1: float = -12.0) -> void:
	_deck(x0, x1, y, z0 - 2.0, 6.4, {"solid": true})
	cabinet(x0 + 6.0, x1 - 6.0, y + 6.0, foot, z0, z1, {"doors": 3, "skip": [1], "base": 14.0})
	var mid: float = (x0 + x1) * 0.5
	k.card(z1 + 1.0)
	k.block(Vector3(mid - 17.0, y + 26.0, z1 - 1.0), Vector3(mid + 17.0, y + 86.0, z1 + 1.4), Kit.M.PAINT, paint(BOLD * 0.9, 0.5))
	k.block(Vector3(mid - 14.0, y + 29.0, z1), Vector3(mid + 14.0, y + 83.0, z1 + 1.8), Kit.M.PLAIN, {"tint": Color(0.016, 0.016, 0.016), "takes": false})
	for i in 3:
		var x: float = mid + (float(i) - 1.0) * 8.4
		k.block(Vector3(x - 1.5, y + 36.0, z1 + 1.0), Vector3(x + 1.5, y + 66.0, z1 + 2.4), Kit.M.PAINT, paint(ZINC * 1.5, 0.3))
		for q in [35.0, 67.0]:
			k.block(Vector3(x - 3.0, y + float(q) - 2.4, z1 + 1.0), Vector3(x + 3.0, y + float(q) + 2.4, z1 + 2.6), Kit.M.PAINT, paint(BACK_, 0.3))
	k.uncard()
	k.card(-0.8)      # 손잡이의 축이 지붕을 지나 들어오는 함. 손잡이의 밑동을 감싼다
	k.block(Vector3(mid - 20.0, y + 8.0, z1 - 1.0), Vector3(mid + 20.0, y + 23.0, -0.8), Kit.M.PAINT, paint(CASE * 0.9, 0.5, {"r": 1.0}))
	k.uncard()

# ── 땅에 뉘어 둔 예비 철골 ─────────────────────────────────────

# 탑에서 갈아 끼울 토막 하나를 받침목에 뉘어 놓았다. 탑의 살과 같은 살이라 무엇으로 엮은 탑인지 가까이서 보인다. y 는 땅, z 는 가운데의 깊이다.
# 앞뒤의 면을 저마다 제 깊이에 두어, 카메라가 지나가면 둘이 엇갈려 움직인다.
func spare(x0: float, x1: float, y: float, z: float, half: float, many: int) -> void:
	var low: float = y - 15.0
	var top: float = low - half * 2.0
	for x in [lerpf(x0, x1, 0.14), lerpf(x0, x1, 0.80)]:
		k.solid(Vector3(float(x) - 11.0, low + 3.0, z - half - 30.0), Vector3(float(x) + 11.0, y, z + half + 26.0), Kit.M.PLAIN, {"tint": Color(0.050, 0.049, 0.047), "b": Vector4(0.9, 0.0, 0.0, 0.0)}, {"sides": "tlr"})
	for s in [-1.0, 1.0]:
		var skin: Dictionary = {"tint": ZINC * (0.62 if float(s) > 0.0 else 0.40), "b": Vector4(0.5, 0.0, 0.0, 0.0), "r": 0.2}
		var at: float = z + half * float(s)
		k.card(at)
		for q in [top, low]:
			k.bar(Kit.S.CYL, Vector3(x0, float(q), at), Vector3(x1, float(q), at), 5.2, 5.2, Kit.M.PLAIN, skin)
		for i in many + 1:
			var x: float = lerpf(x0, x1, float(i) / float(many))
			k.bar(Kit.S.CYL, Vector3(x, top, at), Vector3(x, low, at), 2.4, 2.4, Kit.M.PLAIN, skin)
			if i < many:
				var to: float = lerpf(x0, x1, float(i + 1) / float(many))
				k.bar(Kit.S.CYL, Vector3(x, top, at), Vector3(to, low, at), 2.2, 2.2, Kit.M.PLAIN, skin)
				k.bar(Kit.S.CYL, Vector3(x, low, at), Vector3(to, top, at), 2.2, 2.2, Kit.M.PLAIN, skin)
		k.uncard()
