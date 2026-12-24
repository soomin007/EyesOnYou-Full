extends "res://tools/bake/parts/Motor.gd"

const Street: GDScript = preload("res://tools/bake/parts/Street.gd")

# 정비 야드의 부품. 조명탑, 엔진 발전기, 바퀴 달린 정비 갠트리, 기둥 넷짜리 차량 리프트, 가위 리프트, 바퀴 선반, 땅속의 네모난 배수로가 들어 있다.
#     var y: RefCounted = Yard.new(kit)
#     y.four_post(Vector2(1590.0, 2020.0), Vector2(-292.0, -188.0), 600.0, 488.0, 430.0)
#
# 리프트는 정비 공장에서 화물차를 드는 것을 따랐다. 네 기둥이 가로보 둘을 물고, 가로보가 바퀴길 둘을 받치고, 차는 바퀴로 그 길에 선다.
# 가위 리프트는 엇갈린 팔이 눕고 서며 판을 올린다. 판의 폭보다 팔이 길지 않아야 접혔을 때 판 밑에 들어간다.
# 빛깔은 Motor 의 것(WHITE, STONE, ASH, SOOT, PIT)을 그대로 쓴다. 방을 다 지으면 ashen() 이 물기를 뺀다.

const TIN: Color = Color(0.230, 0.229, 0.226)      # 발전기의 겉판처럼 밝은 회색으로 칠한 것

# ── 조명탑 ─────────────────────────────────────────────────

# 살을 엮은 기둥. 콘크리트 기초에 볼트로 섰고 꼭대기에 등을 다는 가로대가 둘 있다. at 은 등이 달리는 높이의 가운데, foot 은 땅이다.
func mast(at: Vector3, foot: float, half: float = 13.0) -> void:
	k.solid(Vector3(at.x - 27.0, foot - 11.0, at.z - 27.0), Vector3(at.x + 27.0, foot + 2.0, at.z + 25.0), Kit.M.CONCRETE, stone(0.70, {"seed": 71, "wear": 0.8}), {"sides": "lrt"})
	p.lattice(at.x, at.y - 30.0, foot - 11.0, at.z - half, at.z + half, half, 31.0, ASH * 0.9)
	k.card(at.z + half)
	p.plate(Vector3(at.x - half - 6.0, foot - 13.4, at.z - half - 4.0), Vector3(at.x + half + 6.0, foot - 11.0, at.z + half + 3.0), ASH * 0.8, 0.7)
	for e in [-24.0, 4.0]:      # 등을 다는 가로대
		p.beam(Vector3(at.x - 47.0, at.y + float(e), at.z + half + 1.0), Vector3(at.x + 47.0, at.y + float(e), at.z + half + 1.0), 5.0, 4.0, ASH * 0.9)
	k.uncard()

# 투광등 하나. 몸통 뒤에 방열판이 있고 위에 챙이 있다. power 가 0 이면 꺼진 등이다. o: size(반 너비와 반 높이), group, inner, outer, shine(유리의 밝기)
func lamp(at: Vector3, aim: Vector3, power: float, o: Dictionary = {}) -> void:
	var size: Vector2 = o.get("size", Vector2(15.0, 10.0))
	var d: Vector3 = (aim - at).normalized()
	var u: Vector3 = Vector3(0.0, 1.0, 0.0).cross(d).normalized()
	var v: Vector3 = d.cross(u).normalized()
	var q := Basis(u, v, d).get_rotation_quaternion()
	var skin: Dictionary = {"quat": q, "tint": ASH * 1.1, "wear": 0.4, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0)}
	k.card(at.z)
	k.put(Kit.S.BOX, at - d * 6.4, Vector3(size.x + 1.4, size.y + 1.4, 5.6), Kit.M.PAINT, skin)
	for i in 4:
		k.put(Kit.S.BOX, at - d * 14.0 + u * (float(i) - 1.5) * size.x * 0.46, Vector3(0.6, size.y * 0.8, 3.0), Kit.M.PAINT, skin)
	k.put(Kit.S.BOX, at + d * 3.4 - v * (size.y + 1.6) * signf(v.y), Vector3(size.x + 1.4, 0.8, 5.2), Kit.M.PAINT, skin)
	k.bar(Kit.S.BOX, at - d * 6.0, Vector3(at.x, at.y - size.y - 7.0, at.z - 3.0), 2.4, 2.4, Kit.M.PAINT, iron(0.9))
	lens(at, u * size.x, v * size.y, d, power, {"group": int(o.get("group", 1)), "col": WHITE, "glass": WHITE, "shine": float(o.get("shine", 7.0)), "inner": float(o.get("inner", 26.0)), "outer": float(o.get("outer", 52.0))})
	if power > 0.0:      # 볼록한 유리. 등이 저쪽을 보고 있어도 켜져 있는 것이 보인다
		var keep: int = k.kind
		k.kind = Kit.LENS
		var r: float = minf(size.x, size.y) * 0.86
		k.put(Kit.S.BALL, at - d * r * 0.30, Vector3(r, r, r), Kit.M.LAMP, {"tint": WHITE, "b": Vector4(float(o.get("shine", 7.0)), 0.0, 0.0, 0.0)})
		k.kind = keep
	k.uncard()

# ── 발판이 되는 것들 ─────────────────────────────────────────

# 엔진 발전기. 지붕이 발판이다. 왼쪽 절반은 열을 빼는 바람구멍이고 오른쪽은 점검 문과 계기창이다. 지게차가 드는 밑틀 위에 앉았다.
func genset(x0: float, x1: float, y: float, foot: float, z0: float, z1: float = -13.0) -> void:
	_deck(x0, x1, y, z0 - 3.0, 6.4, {"solid": true})
	var a: float = x0 + 5.0
	var b: float = x1 - 5.0
	var mid: float = lerpf(a, b, 0.47)
	k.mass(Vector3(a, y + 6.0, z0), Vector3(b, foot, z1), {"sides": "lr"})
	k.block(Vector3(a, y + 6.0, z0), Vector3(b, foot - 9.0, z1 - 1.4), Kit.M.PLAIN, {"tint": TIN * 0.62, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "r": 1.0})
	k.block(Vector3(a + 1.0, foot - 10.0, z0 + 2.0), Vector3(b - 1.0, foot, z1 - 2.4), Kit.M.PAINT, iron(0.55))      # 밑틀
	for x in [lerpf(a, b, 0.24), lerpf(a, b, 0.76)]:
		k.block(Vector3(float(x) - 8.0, foot - 7.4, z0), Vector3(float(x) + 8.0, foot - 2.0, z1 - 1.6), Kit.M.PLAIN, {"tint": PIT})
	k.block(Vector3(a + 6.0, y + 20.0, z1 - 2.0), Vector3(mid - 5.0, foot - 22.0, z1 - 1.0), Kit.M.PLAIN, {"tint": SOOT * 0.6})
	k.put(Kit.S.SLATS, Vector3((a + mid) * 0.5 + 0.5, (y + foot) * 0.5 - 1.0, z1 - 1.0), Vector3((mid - a) * 0.5 - 6.0, (foot - y) * 0.5 - 22.0, 0.9), Kit.M.PAINT, {"tint": TIN * 0.45, "wear": 0.4, "a": Vector4(5.2, 0.62, 0.8, 0.0), "b": Vector4(0.7, 0.0, 0.0, 0.0)})
	k.block(Vector3(mid + 2.0, y + 14.0, z1 - 2.0), Vector3(b - 4.0, foot - 14.0, z1), Kit.M.PLAIN, {"tint": TIN * 0.70, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true, "r": 0.8})      # 점검 문
	k.block(Vector3(mid + 9.0, y + 24.0, z1 - 1.0), Vector3(b - 12.0, y + 42.0, z1 + 0.4), Kit.M.PANE, {"tint": Color(0.02, 0.02, 0.02), "b": Vector4(0.0, 0.0, 0.8, 1.0)})      # 계기창
	k.block(Vector3(b - 11.0, foot - 52.0, z1 - 1.0), Vector3(b - 8.4, foot - 40.0, z1 + 1.8), Kit.M.PAINT, iron(1.0))
	k.close()

# 바퀴 달린 정비 갠트리. 높은 차의 지붕을 손볼 때 밀고 가서 세운다. 양 끝에 앞뒤로 벌어진 다리가 있고 뒤쪽에만 난간을 두른다.
func gantry(x0: float, x1: float, y: float, foot: float, z0: float, z1: float = 6.4) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, z0, z1, {})
	var rows: Array[float] = [z0 + 6.0, z1 - 12.0]
	for z in rows:
		bar(Vector3(x0 + 4.0, y + 9.0, z), Vector3(x1 - 4.0, y + 9.0, z), 4.6, 2.6, DEEP * 1.1)
	for x in [x0 + 11.0, x1 - 11.0]:
		var way: float = 1.0 if float(x) < (x0 + x1) * 0.5 else -1.0
		for z in rows:
			bar(Vector3(float(x), y + 8.0, z), Vector3(float(x), foot - 12.0, z), 3.4, 3.4, DEEP * 1.3)
			bar(Vector3(float(x), y + 40.0, z), Vector3(float(x) + 30.0 * way, y + 11.0, z), 1.8, 1.8, DEEP * 1.1)      # 귀를 받친 살
			disc(Vector3(float(x), foot - 6.0, z), 6.0, 2.4, Kit.M.RUBBER, {"tint": SOOT * 0.7, "r": 1.6})
			bar(Vector3(float(x), foot - 14.0, z), Vector3(float(x), foot - 6.0, z), 3.0, 4.4, DEEP * 1.2)
		bar(Vector3(float(x), foot - 14.0, rows[0]), Vector3(float(x), foot - 14.0, rows[1]), 3.0, 3.0, DEEP * 1.1)
		bar(Vector3(float(x), foot - 20.0, rows[0]), Vector3(float(x), y + 60.0, rows[1]), 1.6, 1.6, DEEP)
	p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 3.0, 33.0, 78.0, Color(0.028, 0.028, 0.028), 1.2, true)
	settle(was)

# 가위 리프트. 판이 발판이다. 팔은 앞뒤 두 줄이고 층(stages)마다 한 번씩 엇갈린다.
func scissor(x0: float, x1: float, y: float, foot: float, z0: float, z1: float = 6.4, stages: int = 2) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, z0, z1, {"solid": true})
	var a: float = x0 + 13.0
	var b: float = x1 - 13.0
	var top: float = y + 11.0
	var low: float = foot - 11.0
	var h: float = (low - top) / float(stages)
	for z in [z0 + 9.0, z1 - 15.0]:
		var at: float = float(z)
		bar(Vector3(x0 + 5.0, y + 8.0, at), Vector3(x1 - 5.0, y + 8.0, at), 3.4, 2.4, DEEP * 1.1)
		bar(Vector3(x0 + 3.0, foot - 5.0, at), Vector3(x1 - 3.0, foot - 5.0, at), 4.6, 4.0, DEEP * 1.1)      # 밑틀
		for i in stages:
			var u: float = top + h * float(i)
			var v: float = u + h
			bar(Vector3(a, v, at - 2.4), Vector3(b, u, at - 2.4), 4.4, 1.7, ASH * 0.62)
			bar(Vector3(a, u, at + 1.4), Vector3(b, v, at + 1.4), 4.4, 1.7, ASH * 0.80)
			for q in [Vector2(a, u), Vector2(b, u), Vector2(a, v), Vector2(b, v), Vector2((a + b) * 0.5, (u + v) * 0.5)]:      # 이음의 핀
				disc(Vector3(q.x, q.y, at + 2.6), 3.0, 1.2, Kit.M.STEEL, {"tint": Color(0.12, 0.12, 0.12)})
	for i in stages:      # 앞줄과 뒷줄을 잇는 가로대
		var v: float = top + h * float(i + 1)
		for x in [a, b]:
			rod(Vector3(float(x), v, z0 + 9.0), Vector3(float(x), v, z1 - 15.0), 1.5, DEEP)
	rod(Vector3(a + 16.0, low - 2.0, (z0 + z1) * 0.5), Vector3(lerpf(a, b, 0.62), lerpf(low, top, 0.40), (z0 + z1) * 0.5), 3.0, ASH * 0.7)      # 밀어 올리는 유압 통
	settle(was)

# ── 차를 드는 것 ───────────────────────────────────────────

# 기둥 넷짜리 리프트. xs 는 양 끝 기둥의 가운데, zs 는 뒷줄과 앞줄의 가운데다. deck 은 바퀴길의 윗면, top 은 기둥의 꼭대기다.
func four_post(xs: Vector2, zs: Vector2, foot: float, deck: float, top: float) -> void:
	for x in [xs.x, xs.y]:
		for z in [zs.x, zs.y]:
			var c := Vector3(float(x), 0.0, float(z))
			k.mass(Vector3(c.x - 8.0, top, c.z - 8.0), Vector3(c.x + 8.0, foot, c.z + 8.0), {"sides": "lrt", "tol": 4.0})
			k.block(Vector3(c.x - 7.6, top, c.z - 7.6), Vector3(c.x + 7.6, foot, c.z + 7.6), Kit.M.PAINT, {"tint": TIN * 0.40, "wear": 0.5, "r": 1.2, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true})
			k.block(Vector3(c.x - 2.2, top + 8.0, c.z + 6.8), Vector3(c.x + 2.2, foot - 6.0, c.z + 8.0), Kit.M.PLAIN, {"tint": PIT})      # 가로보가 오르내리는 홈
			k.close()
			k.solid(Vector3(c.x - 15.0, foot - 2.6, c.z - 15.0), Vector3(c.x + 15.0, foot + 1.0, c.z + 15.0), Kit.M.PAINT, iron(0.9), {"sides": "t"})
		k.solid(Vector3(float(x) - 6.0, deck + 9.0, zs.x + 8.0), Vector3(float(x) + 6.0, deck + 25.0, zs.y - 8.0), Kit.M.PAINT, {"tint": TIN * 0.34, "wear": 0.5, "r": 1.0, "b": Vector4(0.7, 0.0, 0.0, 0.0)}, {"sides": "lrt"})      # 가로보
	for z in [zs.x + 30.0, zs.y - 30.0]:      # 바퀴길. 밝으면 디디는 발판으로 읽히므로 어둡게 칠한다
		k.solid(Vector3(xs.x - 2.0, deck, float(z) - 11.0), Vector3(xs.y + 2.0, deck + 10.0, float(z) + 11.0), Kit.M.PAINT, {"tint": TIN * 0.24, "wear": 0.3, "r": 1.0, "b": Vector4(0.7, 0.0, 0.0, 0.4)}, {"sides": "lrt"})

# 탱크를 실은 화물차. 운전실이 dir 쪽을 보고 뒤에 둥근 통이 눕는다. x 는 차 전체의 가운데, y 는 바퀴가 닿는 높이, z 는 차의 가운데다. 앞바퀴 하나는 떼어 놓아 축이 드러나 있다.
# o: long(전체 길이), r(통의 반지름), tint(운전실), tank(통)
func tanker(x: float, y: float, z: float, dir: float, o: Dictionary = {}) -> void:
	var road_: RefCounted = Street.new(k)
	var long_: float = float(o.get("long", 366.0))
	var r: float = float(o.get("r", 37.0))
	var tint: Color = o.get("tint", TIN * 0.7)
	var tank: Color = o.get("tank", TIN)
	var front: float = x + dir * long_ * 0.5
	var rear: float = x - dir * long_ * 0.5
	var cab := Vector3(29.6, 39.2, 34.0)
	var axle: float = front - dir * (59.2 - 1.05 * 32.0)
	road_._car_body(Vector3(front - dir * cab.x, y - cab.y, z), cab, dir, 2, tint, {"dust": 0.4, "rust": 0.12})
	disc(Vector3(axle, y - 14.4, z + 27.0), 6.4, 4.4, Kit.M.STEEL, {"tint": Color(0.10, 0.10, 0.10)})      # 바퀴를 뗀 축과 볼트
	disc(Vector3(axle, y - 14.4, z + 30.0), 9.4, 1.0, Kit.M.PAINT, {"tint": SOOT, "wear": 0.8})
	road_._shut()
	var was: int = k._p.size()
	road_._wheel(Vector3(axle, y - 14.4, z - 28.0), 14.4, 4.0, -1.0)
	# 세로 뼈대 두 줄과 뒤쪽의 두 축
	for s in [-1.0, 1.0]:
		k.bar(Kit.S.CHANNEL, Vector3(rear + 4.0 * dir, y - 24.0, z + 13.0 * float(s)), Vector3(front - 24.0 * dir, y - 24.0, z + 13.0 * float(s)), 3.6, 2.0, Kit.M.PAINT, {"tint": SOOT, "a": Vector4(0.9, 0.0, 0.0, 0.0)})
		for e in [40.0, 74.0]:
			road_._wheel(Vector3(rear + dir * float(e), y - 14.4, z + 26.0 * float(s)), 14.4, 7.0, float(s))
		p.plate(Vector3(minf(rear + dir * 20.0, rear + dir * 94.0), y - 31.4, z + 26.0 * float(s) - 7.0), Vector3(maxf(rear + dir * 20.0, rear + dir * 94.0), y - 29.8, z + 26.0 * float(s) + 7.0), SOOT, 0.5, 1.0)
	settle(was)
	# 통. 뒤 끝은 둥글게 막혀 있고 띠가 고르지 않게 둘려 있다
	var a: float = minf(rear + 2.0 * dir, front - dir * 72.0)
	var b: float = maxf(rear + 2.0 * dir, front - dir * 72.0)
	var c := Vector3((a + b) * 0.5, y - 30.0 - r, z)
	var skin: Dictionary = {"tint": tank, "wear": 0.34, "r": 5.0, "takes": true, "b": Vector4(0.5, 0.0, 0.0, 0.0)}
	k.barrel(a, b, c.y, z, r)
	k.put(Kit.S.CYL, c, Vector3(r, (b - a) * 0.5, r), Kit.M.PLAIN, skin.merged({"rot": Vector3(0.0, 0.0, 90.0)}))
	for f in [0.035, 0.31, 0.66, 0.965]:
		k.put(Kit.S.TUBE, Vector3(lerpf(a, b, float(f)), c.y, z), Vector3(r + 1.3, 1.7, r + 1.3), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 90.0), "tint": tank * 0.72, "a": Vector4(2.4, 0.0, 0.0, 0.0), "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	k.unfold()
	for e in [[a, -1.0], [b, 1.0]]:
		k.fold(Vector2(float(e[0]), z + r), Vector2(float(e[0]), z - r), c.y - r, c.y + r, NAN, float(e[1]))
		k.put(Kit.S.CYL, Vector3(float(e[0]) - 1.0 * float(e[1]), c.y, z), Vector3(r - 1.0, 1.2, r - 1.0), Kit.M.PLAIN, skin.merged({"rot": Vector3(0.0, 0.0, 90.0), "tint": tank * 0.86}, true))
		k.unfold()
	# 지붕의 걷는 판과 뚜껑 둘, 옆구리의 호스 통
	k.card(z + 8.0)
	k.block(Vector3(a + 26.0, c.y - r - 3.6, z - 8.0), Vector3(b - 22.0, c.y - r - 0.6, z + 8.0), Kit.M.PAINT, iron(0.7))
	for f in [0.27, 0.71]:
		k.put(Kit.S.CYL, Vector3(lerpf(a, b, float(f)), c.y - r - 5.0, z), Vector3(9.0, 3.4, 9.0), Kit.M.PAINT, iron(0.9))
	k.uncard()
	k.card(z + r + 1.0)
	k.put(Kit.S.CYL, Vector3(lerpf(a, b, 0.56), y - 30.0, z + r - 4.0), Vector3(5.0, (b - a) * 0.20, 5.0), Kit.M.PAINT, iron(0.8).merged({"rot": Vector3(0.0, 0.0, 90.0)}))
	k.uncard()

# 세운 바퀴를 층층이 꽂은 선반. levels 는 층판의 윗면들이고 r 은 바퀴의 반지름이다. 빈 자리가 있다.
func tyre_rack(x0: float, x1: float, foot: float, z: float, levels: Array, r: float) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x0, foot, z))
	k.card(z)
	for x in [x0, x1]:
		for q in [z - r * 1.5, z]:
			k.block(Vector3(float(x) - 1.8, float(levels[0]) - r * 2.0, float(q) - 1.8), Vector3(float(x) + 1.8, foot, float(q) + 1.8), Kit.M.PAINT, iron(0.8))
	for y in levels:
		for q in [z - r * 1.4, z - 2.0]:
			k.block(Vector3(x0, float(y), float(q) - 1.6), Vector3(x1, float(y) + 3.4, float(q) + 1.6), Kit.M.PAINT, iron(1.0))
		var x: float = x0 + 8.0
		while x < x1 - 9.0:
			if d.randf() > 0.18:
				k.put(Kit.S.TUBE, Vector3(x, float(y) + 2.0 - r, z - r * 0.7), Vector3(r, 5.6, r), Kit.M.RUBBER, {"rot": Vector3(0.0, 0.0, 90.0 + d.randf_range(-3.0, 3.0)), "tint": Color(0.034, 0.034, 0.034), "a": Vector4(r * 0.44, 0.0, 0.0, 0.0), "r": 2.4})
			x += d.randf_range(12.8, 14.6)
	k.uncard()

# ── 땅속 ──────────────────────────────────────────────────

# 마당의 빗물을 모아 보내는 네모난 배수로. 땅의 잘린 앞면에서 속이 뒤로 물러난다. 바닥에 물이 얇게 고여 있다. 흙은 이 자리를 비우고 따로 깐다.
func culvert(x0: float, x1: float, y0: float, y1: float, z: float, deep: float) -> void:
	const T: float = 9.0
	var c: Dictionary = stone(0.52, {"seed": 83, "b": Vector4(150.0, 0.0, 0.9, 0.9), "wear": 0.8})
	k.solid(Vector3(x0 - T, y0 - T, deep), Vector3(x0, y1 + T, z), Kit.M.CONCRETE, c, {"sides": "r"})
	k.solid(Vector3(x1, y0 - T, deep), Vector3(x1 + T, y1 + T, z), Kit.M.CONCRETE, c, {"sides": "l"})
	k.solid(Vector3(x0, y1, deep), Vector3(x1, y1 + T, z), Kit.M.CONCRETE, c, {"sides": "t", "lip": false})
	k.solid(Vector3(x0, y0 - T, deep), Vector3(x1, y0, z), Kit.M.CONCRETE, c, {"sides": ""})
	k.solid(Vector3(x0 - T, y0 - T, deep - 8.0), Vector3(x1 + T, y1 + T, deep), Kit.M.PLAIN, {"tint": PIT, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)}, {"sides": ""})
	k.mark(Kit.K.POOL, Vector3((x0 + x1) * 0.5, y1, z - 60.0), Vector2((x1 - x0) * 0.44, 66.0), Kit.F.TOP, Color(0.012, 0.012, 0.012), 0.9)
