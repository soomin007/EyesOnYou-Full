extends "res://tools/bake/parts/Common.gd"

# 거리와 옥상과 주차장의 부품. 골목, 옥상, 정문, 감시탑, 주차장, 철거 구역이 함께 쓴다.
#     var st: RefCounted = Street.new(kit)
#     st.lamp_post(420.0, 600.0, -120.0, 1.0, {"power": 2400.0})
#
# 치수의 근거: 가로등 8 m 에 팔 1.2~2.4 m(3도 들림), 철조망 울타리 2.4 m 에 기둥 간격 3 m, 비계 한 단 2 m 와 한 칸 2 m 와 폭 1.2 m, 널 225 x 38 mm.
# 자동차(승용차 4.7 x 1.45 m, 승합차 5.15 x 1.95 m)와 실외기(0.8 x 0.55 x 0.3 m)는 흔한 크기를 썼다.

# ── 등 ────────────────────────────────────────────────────

# 가로등의 납작한 머리. at 은 유리의 가운데, along 은 머리가 뻗는 쪽(수평)이다.
func _cobra(at: Vector3, along: Vector3, tint: Color, power: float, tilt: Vector3, o: Dictionary) -> void:
	var a: Vector3 = along.normalized()
	var c: Vector3 = a.cross(Vector3.UP).normalized()
	var q := Basis(a, Vector3.UP, c).get_rotation_quaternion()
	k.put(Kit.S.BALL, at + Vector3(0.0, -3.6, 0.0) - a * 1.5, Vector3(12.5, 3.2, 5.2), Kit.M.PAINT, {"quat": q, "tint": tint, "wear": 0.4, "b": Vector4(0.5, 0.0, 0.0, 0.7)})
	k.put(Kit.S.BOX, at + Vector3(0.0, -1.5, 0.0) - a * 1.0, Vector3(10.0, 0.9, 4.8), Kit.M.PAINT, {"quat": q, "tint": tint * 0.8, "wear": 0.4, "r": 0.8})
	lens(at, a * 6.4, c * 3.5, Vector3(0.0, 1.0, 0.0) + tilt, power, o)
	if power > 0.0:
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.put(Kit.S.BALL, at + Vector3(0.0, 0.2, 0.0), Vector3(6.2, 1.9, 3.3), Kit.M.LAMP, {"quat": q, "tint": _glass(o), "b": Vector4(float(o.get("shine", 6.0)), 0.0, 0.0, 0.0)})
		k.kind = keep

# 가로등. y 는 땅, dir 은 팔이 뻗는 쪽(1 오른쪽, -1 왼쪽). power 가 0 이면 꺼진 등이다. 유리의 자리를 돌려준다.
# o: h(키 256), arm(팔 62), lean(머리가 옆으로 쏠린 거리), tint, group, col, glass, shine, inner, outer
func lamp_post(x: float, y: float, z: float, dir: float = 1.0, o: Dictionary = {}) -> Vector3:
	var was: int = k._p.size()
	var h: float = float(o.get("h", 256.0))
	var arm: float = float(o.get("arm", 62.0))
	var tint: Color = o.get("tint", DARK)
	var foot := Vector3(x, y, z)
	var neck := Vector3(x + float(o.get("lean", 0.0)), y - h + 16.0, z)
	base(foot, 7.5, tint)
	k.bar(Kit.S.CONE, neck, foot, 3.8, 3.8, Kit.M.PAINT, {"tint": tint, "wear": 0.55, "a": Vector4(2.0, 3.8, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	p.plate(Vector3(x - 2.0, y - 28.0, z + 2.8), Vector3(x + 2.0, y - 15.0, z + 4.1), tint * 1.15, 0.62)      # 전선을 잇는 점검구
	var tip := Vector3(neck.x + arm * dir, neck.y - 16.0 - arm * 0.052, z)
	run([neck + Vector3(0.0, 5.0, 0.0), neck - Vector3(0.0, 16.0, 0.0), tip], 1.7, {"bend": 16.0, "tint": tint})
	if arm > 44.0:      # 긴 팔은 아래에서 살 하나가 받친다
		rod(Vector3(neck.x, neck.y + 15.0, z), Vector3(neck.x + arm * 0.56 * dir, neck.y - 14.0 - arm * 0.03, z), 1.05, tint)
		rod(Vector3(neck.x, neck.y + 13.0, z), Vector3(neck.x, neck.y + 18.0, z), 2.9, tint * 0.9)
	var at := Vector3(tip.x + 9.0 * dir, tip.y + 2.4, z)
	var opt: Dictionary = {"inner": 30.0, "outer": 74.0}
	opt.merge(o, true)
	_cobra(at, Vector3(dir, 0.0, 0.0), tint, float(o.get("power", 2400.0)), Vector3.ZERO, opt)
	settle(was)
	return at

# 벽에서 팔을 내민 등. at 은 팔이 붙은 벽면 위의 자리, reach 는 앞으로 나온 거리다. 머리는 yaw 만큼 옆을 본다(정면으로만 뻗으면 짧게 보인다).
# o: yaw(28), power(900), feed(전선관이 벽을 타고 올라가는 높이. 60), tint, group ...
func wall_lamp(at: Vector3, reach: float = 44.0, o: Dictionary = {}) -> Vector3:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", DARK)
	var turn: float = deg_to_rad(float(o.get("yaw", 28.0)))
	var a := Vector3(sin(turn), 0.0, cos(turn))
	p.bolted(at + Vector3(0.0, 0.0, 1.8), Vector2(5.0, 9.0), 1.8, tint, Vector2(6.0, 12.0))
	var elbow_: Vector3 = at + a * 9.0 + Vector3(0.0, -15.0, 0.0)
	var tip: Vector3 = at + a * reach + Vector3(0.0, -18.0, 0.0)
	rod(at, elbow_, 1.7, tint)
	k.put(Kit.S.BALL, elbow_, Vector3(1.75, 1.75, 1.75), Kit.M.PAINT, {"tint": tint})
	rod(elbow_, tip + a * 6.0, 1.7, tint)      # 갓 속까지 들어간다. 갓은 앞면 한 장이라 끝만 맞대면 비켜섰을 때 틈이 벌어진다
	rod(at + Vector3(0.0, 6.0, 0.0), at.lerp(tip, 0.55) + Vector3(0.0, -7.0, 0.0), 0.95, tint)      # 팔을 받치는 살
	var feed: float = float(o.get("feed", 60.0))
	if feed > 0.0:
		p.conduit(at + Vector3(0.0, -feed, 1.6), at + Vector3(0.0, -9.0, 1.6), 1.3)
	var eye: Vector3 = tip + a * 8.0 + Vector3(0.0, 2.2, 0.0)
	var opt: Dictionary = {"inner": 30.0, "outer": 76.0}
	opt.merge(o, true)
	_cobra(eye, a, tint, float(o.get("power", 900.0)), Vector3(0.0, 0.0, -0.30), opt)
	settle(was)
	return eye

# 삼각대에 세운 공사 투광등. aim 을 비춘다. 두 머리 가운데 하나만 켜져 있다. plug 를 적으면 전선이 땅을 기어 그 자리까지 간다.
# o: h(키 104), power(1300), second(둘째 머리의 세기. 0), inner(16), outer(38), group, plug(Vector3)
func tripod_lamp(x: float, y: float, z: float, aim: Vector3, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var h: float = float(o.get("h", 104.0))
	var tint: Color = o.get("tint", DARK)
	var hub := Vector3(x, y - 40.0, z)
	for e in [[-24.0, 9.0], [23.0, 12.0], [3.0, -24.0]]:
		var foot := Vector3(x + float(e[0]), y - 0.8, z + float(e[1]))
		rod(hub, foot, 1.15, tint)
		k.put(Kit.S.BALL, foot, Vector3(1.9, 1.5, 1.9), Kit.M.RUBBER, {"tint": Parts.BLACK})
		rod(Vector3(x, y - 17.0, z), hub.lerp(foot, 0.52), 0.8, tint)      # 다리가 벌어지지 않게 잡는 살
	post(x, y - h * 0.62, y - 15.0, z, 1.7, tint)
	post(x, y - h, y - h * 0.58, z, 1.2, Parts.BARE * 0.45, Kit.M.STEEL)
	post(x, y - h * 0.62 - 2.0, y - h * 0.62 + 3.0, z, 2.6, tint * 0.8)
	post(x, y - 43.0, y - 37.0, z, 2.9, tint * 0.8)
	var side: Vector3 = (aim - hub).cross(Vector3.UP).normalized()
	var top := Vector3(x, y - h, z)
	rod(top - side * 17.0, top + side * 17.0, 1.3, tint)
	var many: Array = [float(o.get("power", 1300.0)), float(o.get("second", 0.0))]
	for i in 2:
		var at: Vector3 = top + side * (10.0 if i == 0 else -10.0) + Vector3(0.0, -5.0, 0.0)
		var look: Vector3 = aim if i == 0 else aim + side * 170.0
		rod(at + Vector3(0.0, 5.0, 0.0), at, 1.0, tint)
		_work_head(at, look, Vector2(14.0, 9.5), float(many[i]), tint, o)
	var plug: Vector3 = o.get("plug", Vector3(x + 40.0, y, z - 10.0))
	p.rope(top + Vector3(1.6, 2.0, 1.0), Vector3(x + 2.0, y - 42.0, z + 2.0), 0.8, Parts.BLACK)
	p.sag(Vector3(x + 2.0, y - 42.0, z + 2.0), Vector3(x + 13.0, y - 1.0, z + 8.0), 9.0, 0.8)
	_ground_cable(Vector3(x + 13.0, y - 1.0, z + 8.0), plug + Vector3(0.0, -1.0, 0.0), 0.9)
	settle(was)

# 작업등의 네모난 머리. 뒤에 방열판과 손잡이가 있다.
func _work_head(at: Vector3, aim: Vector3, size: Vector2, power: float, tint: Color, o: Dictionary) -> void:
	var d: Vector3 = (aim - at).normalized()
	var u: Vector3 = Vector3(0.0, 1.0, 0.0).cross(d).normalized()
	var v: Vector3 = d.cross(u).normalized()
	var q := Basis(u, v, d).get_rotation_quaternion()
	var opt: Dictionary = {"quat": q, "tint": tint, "wear": 0.45, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.8)}
	k.put(Kit.S.BOX, at - d * 3.4, Vector3(size.x * 0.5 + 0.9, size.y * 0.5 + 0.9, 2.6), Kit.M.PAINT, opt)
	for i in 5:
		k.put(Kit.S.BOX, at - d * 7.0 + u * (float(i) - 2.0) * size.x * 0.19, Vector3(0.5, size.y * 0.42, 1.8), Kit.M.PAINT, opt)
	k.put(Kit.S.BOX, at - v * (size.y * 0.5 + 1.2) + d * 0.6, Vector3(size.x * 0.5 + 1.6, 0.5, 3.2), Kit.M.PAINT, opt)      # 차양
	var lamp: Dictionary = {"inner": float(o.get("inner", 16.0)), "outer": float(o.get("outer", 38.0)), "col": o.get("col", AMBER), "glass": o.get("glass", GLASS), "shine": float(o.get("shine", 14.0))}
	for n in ["group", "glow", "throw"]:
		if o.has(n):
			lamp[n] = o[n]
	lens(at, u * size.x * 0.5, v * size.y * 0.5, d, power, lamp)

# 땅을 구불구불 기는 전선
func _ground_cable(a: Vector3, b: Vector3, r: float) -> void:
	var d: RandomNumberGenerator = dice(a + b)
	var n: int = maxi(3, int((b - a).length() / 26.0))
	var from: Vector3 = a
	for i in n:
		var t: float = float(i + 1) / float(n)
		var to: Vector3 = a.lerp(b, t) + (Vector3(d.randf_range(-4.0, 4.0), 0.0, d.randf_range(-9.0, 9.0)) if i < n - 1 else Vector3.ZERO)
		rod(from, to, r, Parts.BLACK, Kit.M.RUBBER)
		k.put(Kit.S.BALL, to, Vector3(r, r, r), Kit.M.RUBBER, {"tint": Parts.BLACK})
		from = to

# 휴대용 발전기. 관으로 짠 틀 속에 기관과 연료통이 있다. 전선이 꽂히는 자리를 돌려준다.
func generator(x: float, y: float, z: float) -> Vector3:
	var was: int = k._p.size()
	var lo := Vector3(x - 14.0, y - 21.0, z - 9.0)
	var hi := Vector3(x + 14.0, y - 1.6, z + 9.0)
	for s in [lo.z, hi.z]:
		run([Vector3(lo.x, hi.y, float(s)), Vector3(lo.x, lo.y, float(s)), Vector3(hi.x, lo.y, float(s)), Vector3(hi.x, hi.y, float(s))], 1.0, {"bend": 4.0, "tint": DARK})
		rod(Vector3(lo.x - 1.0, y - 1.2, float(s)), Vector3(hi.x + 1.0, y - 1.2, float(s)), 1.1, DARK)
	for e in [lo.x, hi.x]:
		rod(Vector3(float(e), y - 1.6, lo.z), Vector3(float(e), y - 1.6, hi.z), 1.0, DARK)
	p.plate(Vector3(x - 11.0, y - 19.0, z - 7.0), Vector3(x + 9.0, y - 13.5, z + 7.0), Color(0.060, 0.080, 0.088), 0.6, 1.0)
	k.put(Kit.S.CYL, Vector3(x + 1.0, y - 7.4, z), Vector3(5.2, 9.0, 5.2), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.STEEL_L * 0.6, "wear": 0.6})
	k.block(Vector3(x - 11.0, y - 13.0, z - 5.0), Vector3(x - 4.0, y - 2.6, z + 6.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.6})
	p.plate(Vector3(x + 4.0, y - 12.0, z + 6.0), Vector3(x + 12.0, y - 4.0, z + 7.6), Parts.STEEL_L * 0.5, 0.5)
	disc(Vector3(x - 6.0, y - 7.0, z + 7.2), 4.2, 1.2, Kit.M.PAINT, {"tint": DARK * 0.8, "wear": 0.5})
	settle(was)
	return Vector3(x + 8.0, y - 7.0, z + 8.4)

# ── 전선과 전신주 ─────────────────────────────────────────

# 나무 전신주. 가로대와 애자, 변압기가 달려 있다. 전선을 걸 자리들을 돌려준다(왼쪽에서 오른쪽).
# o: h(키 290), arm(가로대 길이 78), can(변압기. true), guy(버팀줄이 땅에 박히는 x 거리. 0 이면 없음), lean(머리가 쏠린 거리)
func pole(x: float, y: float, z: float, o: Dictionary = {}) -> Array:
	var was: int = k._p.size()
	var h: float = float(o.get("h", 290.0))
	var arm: float = float(o.get("arm", 78.0)) * 0.5
	var top := Vector3(x + float(o.get("lean", 2.0)), y - h, z)
	var wood: Dictionary = {"tint": Color(0.090, 0.076, 0.060), "a": Vector4(3.4, 4.8, 0.0, 0.0), "b": Vector4(0.0, 1.0, 0.0, 0.2), "wear": 0.4}
	k.bar(Kit.S.CONE, top, Vector3(x, y, z), 4.8, 4.8, Kit.M.BOARD, wood)
	k.put(Kit.S.CONE, top - Vector3(0.0, 1.0, 0.0), Vector3(3.8, 1.2, 3.8), Kit.M.PAINT, {"tint": Parts.ZINC * 0.35, "a": Vector4(0.6, 3.8, 0.0, 0.0)})      # 물이 스미지 않게 씌운 모자
	var out: Array = []
	for row in 2:
		var ay: float = top.y + 13.0 + 30.0 * float(row)
		var half: float = arm * (1.0 if row == 0 else 0.72)
		k.block(Vector3(top.x - half, ay - 1.9, z + 3.2), Vector3(top.x + half, ay + 1.9, z + 6.2), Kit.M.BOARD, {"tint": Color(0.085, 0.072, 0.058), "b": Vector4(0.0, 1.0, 0.0, 0.2), "r": 0.4})
		for s in [-1.0, 1.0]:      # 가로대를 받치는 납작한 쇠
			bar(Vector3(top.x + half * 0.58 * float(s), ay + 1.0, z + 6.6), Vector3(top.x + 1.5 * float(s), ay + 17.0, z + 4.2), 1.3, 0.4, DARK)
		for t in ([-0.94, -0.52, 0.52, 0.94] if row == 0 else [-0.9, 0.9]):
			var at := Vector3(top.x + half * float(t), ay - 2.0, z + 4.7)
			post(at.x, at.y - 3.0, at.y, at.z, 0.7, DARK)
			k.put(Kit.S.CONE, at - Vector3(0.0, 4.4, 0.0), Vector3(2.2, 2.0, 2.2), Kit.M.PAINT, {"tint": Color(0.070, 0.052, 0.044), "wear": 0.1, "a": Vector4(1.1, 2.2, 0.0, 0.0)})
			k.put(Kit.S.BALL, at - Vector3(0.0, 6.6, 0.0), Vector3(1.6, 1.4, 1.6), Kit.M.PAINT, {"tint": Color(0.070, 0.052, 0.044), "wear": 0.1})
			out.append(at - Vector3(0.0, 6.8, 0.0))
	if bool(o.get("can", true)):      # 변압기. 띠쇠 두 줄로 기둥에 매달려 있다
		var c := Vector3(x + 14.0, y - h + 82.0, z + 2.0)
		k.put(Kit.S.CYL, c, Vector3(8.6, 14.5, 8.6), Kit.M.PAINT, {"tint": Color(0.110, 0.118, 0.118), "wear": 0.6, "r": 1.4, "b": Vector4(1.0, 0.0, 0.0, 1.0)})
		k.put(Kit.S.CYL, c - Vector3(0.0, 14.6, 0.0), Vector3(9.2, 1.0, 9.2), Kit.M.PAINT, {"tint": DARK, "wear": 0.6, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
		for dy in [-9.0, 8.0]:
			p.plate(Vector3(x - 5.4, c.y + float(dy) - 1.2, z - 4.0), Vector3(c.x - 6.0, c.y + float(dy) + 1.2, z + 4.0), DARK, 0.6, 1.0)
		for dx in [-3.4, 3.4]:
			k.put(Kit.S.CONE, c + Vector3(float(dx), -18.0, 0.0), Vector3(1.7, 3.2, 1.7), Kit.M.PAINT, {"tint": Color(0.070, 0.052, 0.044), "wear": 0.1, "a": Vector4(0.8, 1.7, 0.0, 0.0)})
			p.sag(c + Vector3(float(dx), -21.0, 0.0), Vector3(top.x + (24.0 if float(dx) > 0.0 else -8.0), top.y + 41.0, z + 4.7), 3.0, 0.7)
	for i in 6:      # 오르는 못
		var s: float = 1.0 if i % 2 == 0 else -1.0
		var py: float = y - 86.0 - 13.0 * float(i)
		rod(Vector3(x + 3.0 * s, py, z + 1.0), Vector3(x + 9.0 * s, py, z + 1.6), 0.8, DARK)
	var guy: float = float(o.get("guy", 0.0))
	if guy != 0.0:
		p.rope(Vector3(top.x, y - h * 0.80, z), Vector3(x + guy, y, z), 0.8)
		post(x + guy, y - 5.0, y + 1.0, z, 1.4, DARK)
	settle(was)
	return out

# 두 전신주 사이의 전선. a 와 b 는 pole() 이 돌려준 자리들이다.
func wires(a: Array, b: Array, drop: float = 26.0) -> void:
	var was: int = k._p.size()
	for i in mini(a.size(), b.size()):
		p.sag(a[i], b[i], drop * (0.90 + 0.09 * float((i * 7) % 4)), 0.75)
	settle(was)

# ── 울타리와 문 ───────────────────────────────────────────

# 철조망 울타리. 기둥은 땅에 묻은 콘크리트에 서 있고, 위에 바깥으로 기운 팔이 가시철선 세 줄을 잡는다.
# 기둥 사이는 110~190px 로 고르지 않다(등간격의 세로줄이 배경에 서지 않게 했다).
# o: h(77), posts(기둥 자리를 직접 적은 배열), holes([[x, 반지름], ...] 아래에서 뜯긴 자리), coil(둥글게 감은 철선. true), barb(true), lean(기울어진 기둥의 차례. -1), side(팔이 기운 쪽. 1 앞, -1 뒤), tint
func fence(x0: float, x1: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var h: float = float(o.get("h", 77.0))
	var tint: Color = o.get("tint", Color(0.115, 0.122, 0.122))
	var side: float = float(o.get("side", 1.0))
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z))
	var at: Array = []
	if o.has("posts"):
		at = o["posts"]
	else:
		var x: float = x0
		while x < x1 - 60.0:
			at.append(x)
			x += d.randf_range(110.0, 190.0)
		at.append(x1)
	var lean: int = int(o.get("lean", -1))
	var tops: Array = []
	for i in at.size():
		var x: float = float(at[i])
		var tip: float = 5.0 if i == lean else d.randf_range(-0.8, 0.8)
		var foot := Vector3(x, y, z)
		var head := Vector3(x + tip, y - h, z)
		rod(head, foot, 1.5 if i > 0 and i < at.size() - 1 else 1.9, tint, Kit.M.GALV, {"b": Vector4(0.35, 0.0, 0.0, 0.0)})
		k.put(Kit.S.BALL, foot, Vector3(5.5, 1.8, 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.7, "takes": false})
		var arm: Vector3 = head + Vector3(tip * 0.2, -9.0, 8.5 * side)
		bar(head, arm, 1.0, 0.8, tint)
		tops.append([head, arm])
	for i in at.size() - 1:
		var a: Vector3 = tops[i][0]
		var b: Vector3 = tops[i + 1][0]
		var c: float = (float(at[i]) + float(at[i + 1])) * 0.5
		var w: float = float(at[i + 1]) - float(at[i])
		rod(a, b, 1.05, tint, Kit.M.GALV, {"b": Vector4(0.35, 0.0, 0.0, 0.0)})
		var net := Vector4(6.4, 0.46, 0.0, 0.0)
		for e in o.get("holes", []):
			if float(e[0]) > float(at[i]) and float(e[0]) < float(at[i + 1]):
				net.z = float(e[0]) - c
				net.w = float(e[1])
		k.put(Kit.S.NET, Vector3(c, y - h * 0.5, z + 1.4), Vector3(w * 0.5 - 1.0, h * 0.5 - 1.0, 2.2), Kit.M.GALV, {"tint": tint * 0.9, "a": net, "b": Vector4(0.30, 0.0, 0.0, 0.0)})
		if net.w > 0.0:      # 뜯긴 철망의 자락이 앞으로 말려 있다
			var fx: float = c + net.z + net.w * 0.72
			k.put(Kit.S.NET, Vector3(fx, y - net.w * 0.55, z + 6.0), Vector3(net.w * 0.30, net.w * 0.52, 3.0), Kit.M.GALV, {"rot": Vector3(0.0, -58.0, 8.0), "tint": tint * 0.9, "a": Vector4(6.4, 0.46, 0.0, 0.0), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
		else:
			rod(Vector3(float(at[i]), y - 2.5, z + 1.2), Vector3(float(at[i + 1]), y - 2.5, z + 1.2), 0.6, tint, Kit.M.GALV)
		if bool(o.get("barb", true)):
			for j in 3:
				var t: float = (float(j) + 1.0) / 3.0
				var q0: Vector3 = (tops[i][0] as Vector3).lerp(tops[i][1], t)
				var q1: Vector3 = (tops[i + 1][0] as Vector3).lerp(tops[i + 1][1], t)
				var mid: Vector3 = q0.lerp(q1, 0.5) + Vector3(0.0, d.randf_range(0.6, 2.6), 0.0)
				for e in [[q0, mid], [mid, q1]]:
					_barb(e[0], e[1], tint)
		if bool(o.get("coil", true)):
			var cy: float = (a.y + b.y) * 0.5 - 9.5
			k.put(Kit.S.COIL, Vector3(c, cy, z + 3.0 * side), Vector3(w * 0.5, 9.0, 9.0), Kit.M.GALV, {"tint": tint * 1.1, "a": Vector4(9.5, 0.55, 0.4, 0.0), "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	settle(was)

func _barb(a: Vector3, b: Vector3, tint: Color) -> void:
	var dir: Vector3 = (b - a).normalized()
	k.put(Kit.S.BARBED, (a + b) * 0.5, Vector3((b - a).length() * 0.5, 2.6, 2.6), Kit.M.GALV, {"quat": Quaternion(Vector3.RIGHT, dir), "tint": tint * 0.9, "a": Vector4(9.0, 0.5, 2.2, 0.0), "b": Vector4(0.5, 0.0, 0.0, 0.0)})

# 옆으로 밀어 여는 큰 문. x0~x1 이 문 두 기둥 사이이고, gap 만큼 열려 있다(왼쪽에서). 아래는 철판, 위는 철망이고 바닥 레일 위를 바퀴로 구른다.
# o: h(96), gap(0), tint, lamp(기둥 위 등의 세기. 0), group
func gate(x0: float, x1: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var h: float = float(o.get("h", 96.0))
	var gap: float = float(o.get("gap", 0.0))
	var tint: Color = o.get("tint", Color(0.070, 0.086, 0.090))
	for x in [x0, x1]:      # 문을 잡는 콘크리트 기둥
		var s: float = -1.0 if float(x) == x0 else 1.0
		var c: float = float(x) + 11.0 * s
		p.pillar(Vector3(c - 11.0, y - h - 16.0, z - 14.0), Vector3(c + 11.0, y, z + 10.0), 3.0, Parts.CONC_DARK)
		k.block(Vector3(c - 13.0, y - h - 21.0, z - 16.0), Vector3(c + 13.0, y - h - 15.0, z + 12.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.55, "r": 1.4, "b": Vector4(0.0, 0.0, 0.8, 0.8)})
		if float(o.get("lamp", 0.0)) > 0.0:
			globe(Vector3(c, y - h - 32.0, z - 2.0), 5.6, true, {"shine": 2.6}.merged(o, true))
			k.ball_light(Vector3(c, y - h - 32.0, z - 2.0), 5.6, AMBER, float(o["lamp"]), int(o.get("group", 1)))
			post(c, y - h - 27.0, y - h - 20.0, z - 2.0, 3.0, DARK)
	# 바닥 레일. 왼쪽 기둥 너머까지 이어져 열린 문이 갈 자리가 있다
	bar(Vector3(x0 - 60.0, y - 1.0, z), Vector3(x1, y - 1.0, z), 1.0, 1.2, RUSTY, Kit.M.RUST)
	var a: float = x0 + gap
	var w: float = x1 - a
	var mid: float = y - 6.0 - (h - 10.0) * 0.56
	for e in [[a, y - h, a + 5.0, y - 6.0], [x1 - 6.0, y - h, x1 - 1.0, y - 6.0], [a, y - h, x1 - 1.0, y - h + 4.6], [a, y - 10.6, x1 - 1.0, y - 6.0], [a, mid - 2.0, x1 - 1.0, mid + 2.0]]:
		p.plate(Vector3(float(e[0]), float(e[1]), z - 2.4), Vector3(float(e[2]), float(e[3]), z + 2.4), tint, 0.58, 1.0)
	k.block(Vector3(a + 4.0, mid, z - 1.4), Vector3(x1 - 5.0, y - 9.0, z + 1.0), Kit.M.TIN, {"shape": Kit.S.WAVE, "tint": tint * 1.05, "a": Vector4(11.0, 1.0, 0.0, 0.0), "b": Vector4(46.0, 200.0, 0.26, 1.0), "r": 0.2})
	k.block(Vector3(a + 4.0, y - h + 4.0, z - 1.0), Vector3(x1 - 5.0, mid - 1.0, z + 1.0), Kit.M.PAINT, {"shape": Kit.S.MESHWIRE, "tint": tint * 0.9, "a": Vector4(8.6, 0.75, 0.0, 0.0)})
	bar(Vector3(a + 4.0, y - 9.0, z - 2.0), Vector3(x1 - 5.0, y - h + 3.0, z - 2.0), 1.3, 1.0, tint * 0.8)      # 처지지 않게 잡는 가새
	for t in [0.12, 0.86]:
		var wx: float = a + w * float(t)
		k.put(Kit.S.SHEAVE, Vector3(wx, y - 5.4, z), Vector3(3.6, 3.6, 1.6), Kit.M.PAINT, {"tint": DARK, "wear": 0.7, "a": Vector4(1.4, 0.7, 1.2, 0.0)})
		p.plate(Vector3(wx - 6.0, y - 11.0, z + 2.0), Vector3(wx + 6.0, y - 5.0, z + 3.4), tint * 0.8, 0.6)
	_barb(Vector3(a, y - h - 4.0, z), Vector3(x1 - 2.0, y - h - 4.0, z), DARK)
	for t in [0.02, 0.37, 0.71, 0.97]:
		post(a + w * float(t), y - h - 6.0, y - h, z, 0.8, DARK)
	settle(was)

# 차량 차단봉. 상자가 땅에 볼트로 박혀 있고, 봉의 반대쪽에 추가 있고, 끝은 받침대에 얹힌다. dir 은 봉이 뻗는 쪽, up 은 들린 각도다.
# o: tint(상자의 색), thick(봉 굵기의 반 1.9), pale(봉의 밝은 칠), sign(봉 가운데에 다는 둥근 진입 금지 판의 반지름. 0 이면 없음)
func boom_gate(x: float, y: float, z: float, dir: float = 1.0, long_: float = 160.0, up: float = 0.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.135, 0.140, 0.138))
	k.block(Vector3(x - 10.0, y - 4.0, z - 10.0), Vector3(x + 10.0, y, z + 10.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "r": 0.8})
	p.plate(Vector3(x - 7.0, y - 37.0, z - 7.0), Vector3(x + 7.0, y - 4.0, z + 7.0), tint, 0.6, 1.0)
	k.put(Kit.S.BOX, Vector3(x, y - 38.0, z), Vector3(8.0, 1.2, 8.0), Kit.M.PAINT, {"tint": tint * 0.7, "wear": 0.6, "r": 0.8, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
	p.plate(Vector3(x - 5.0, y - 30.0, z + 6.6), Vector3(x + 5.0, y - 9.0, z + 7.8), tint * 1.1, 0.55)
	post(x + 3.2, y - 22.0, y - 18.0, z + 8.2, 0.8, Parts.BARE * 0.6, Kit.M.STEEL)
	var axis := Vector3(x, y - 30.0, z + 10.4)
	disc(axis, 4.6, 2.6, Kit.M.PAINT, {"tint": DARK, "wear": 0.6})
	var a: float = deg_to_rad(up)
	var d := Vector3(cos(a) * dir, -sin(a), 0.0)
	# 봉. 바랜 흰 칠과 검은 칠이 번갈아 있고, 길이가 조금씩 다르다
	var step: float = 15.5
	var n: int = int(long_ / step)
	var thick: float = float(o.get("thick", 1.9))
	var white: Color = o.get("pale", Color(0.30, 0.295, 0.275))
	for i in n:
		var from: Vector3 = axis + d * (4.0 + step * float(i))
		var pale: bool = i % 2 == 0
		bar(from, from + d * (step + 0.1), thick - 0.5 * float(i) / float(n), 0.9, white if pale else Color(0.032, 0.032, 0.033), Kit.M.PAINT, {"wear": 0.62, "b": Vector4(0.6, 0.0, 0.0, 0.6)})
	var sign: float = float(o.get("sign", 0.0))
	if sign > 0.0:      # 가로줄 하나가 그려진 둥근 판. 봉에 두 고리로 매달려 있다
		var c: Vector3 = axis + d * (long_ * 0.56) + Vector3(0.0, sign * 0.7, 1.6)
		disc(c, sign, 0.6, Kit.M.PAINT, {"tint": Color(0.190, 0.036, 0.026), "wear": 0.5, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
		k.put(Kit.S.BOX, c + Vector3(0.0, 0.0, 0.6), Vector3(sign * 0.66, sign * 0.17, 0.2), Kit.M.PAINT, {"tint": white, "wear": 0.5, "r": 0.1})
		for e in [-0.45, 0.45]:
			bar(c + Vector3(sign * float(e), -sign * 0.86, 0.0), c + Vector3(sign * float(e), -sign * 0.7 - thick - 1.0, 0.0), 0.6, 0.5, DARK)
	bar(axis - d * 20.0, axis, 2.6, 1.0, DARK)
	k.put(Kit.S.BOX, axis - d * 18.0, Vector3(5.0, 5.4, 2.8), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, -up * dir), "tint": DARK, "wear": 0.6, "r": 1.0, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
	if up < 4.0:      # 봉 끝을 받는 받침대
		var ex: float = axis.x + d.x * (4.0 + step * float(n) - 5.0)
		base(Vector3(ex, y, axis.z), 5.0, DARK)
		post(ex, axis.y + 3.2, y, axis.z, 1.5, DARK)
		for s in [-1.0, 1.0]:
			bar(Vector3(ex, axis.y + 4.0, axis.z), Vector3(ex, axis.y - 2.0, axis.z + 2.4 * float(s)), 0.9, 0.6, DARK)
	settle(was)

# 콘크리트 방호벽 한 토막. 위로 갈수록 얇아져 바퀴가 타고 오르면 밀려난다. half 는 길이의 반이다.
func jersey(x: float, y: float, z: float, half: float = 46.0, turn: float = 0.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Parts.CONC_DARK * 0.62)
	var opt: Dictionary = {"tint": tint, "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.6), "takes": true}
	var q: Dictionary = opt.duplicate()
	q["rot"] = Vector3(0.0, 90.0 + turn, 0.0)
	q["a"] = Vector4(0.36, 0.86, 0.0, 1.0)
	k.put(Kit.S.TAPER, Vector3(x, y - 15.5, z), Vector3(10.0, 10.5, half), Kit.M.CONCRETE, q)
	opt["rot"] = Vector3(0.0, turn, 0.0)
	k.put(Kit.S.BOX, Vector3(x, y - 2.6, z), Vector3(half, 2.6, 10.0), Kit.M.CONCRETE, opt)
	for s in [-1.0, 1.0]:      # 들어 올릴 때 갈고리를 거는 홈
		var c: Vector3 = Vector3(x, y - 2.0, z) + Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(half * 0.52 * float(s), 0.0, 9.4)
		k.put(Kit.S.BOX, c, Vector3(7.0, 2.2, 0.9), Kit.M.PLAIN, {"rot": Vector3(0.0, turn, 0.0), "tint": Color(0.010, 0.010, 0.011), "takes": false})
	settle(was)

# ── 발판 ──────────────────────────────────────────────────

# 비계. decks 는 널을 깐 높이(윗면의 y)들의 배열이다. [높이, 왼쪽 x, 오른쪽 x] 로 적으면 그 사이에만 널을 깐다. 기둥은 받침 널 위의 밑판에 서고, 마디마다 죔쇠로 묶이고, 한 단 걸러 벽에 붙들려 있다.
# x0~x1 은 널의 양 끝, y 는 땅, z0 은 벽면, z1 은 앞 끝이다. 앞줄 기둥은 널 위로 올라오지 않고, 뒷줄은 난간이 된다.
# o: posts(기둥 자리의 배열), lip(true), rail(33), top(뒷줄 기둥이 맨 위 널보다 더 올라간 높이 36), boards(true), tie(true 면 벽에 붙든다. 벽이 없으면 붙들 기둥의 x 를 적는다), tint
func scaffold(x0: float, x1: float, y: float, decks: Array, z0: float, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z1))
	var tint: Color = o.get("tint", DEEP * 1.25)
	var list: Array = []
	var span: Dictionary = {}
	var ends: Array = []      # 널이 끝나는 자리마다 기둥이 있어야 한다
	for e in decks:
		var one: Array = e if e is Array else [e, x0, x1]
		list.append(float(one[0]))
		span[float(one[0])] = one
		for q in [float(one[1]) + 16.0, float(one[2]) - 16.0]:
			if not ends.any(func(v: float) -> bool: return absf(v - float(q)) < 24.0):
				ends.append(q)
	list.sort()
	var high: float = float(list[0])
	var posts: Array = o.get("posts", [])
	if posts.is_empty() and ends.size() > 2:
		posts = ends
		posts.sort()
	elif posts.is_empty():
		var n: int = maxi(2, int(round((x1 - x0 - 32.0) / 68.0)) + 1)
		for i in n:
			posts.append(lerpf(x0 + 16.0, x1 - 16.0, float(i) / float(n - 1)) + (d.randf_range(-7.0, 7.0) if i > 0 and i < n - 1 else 0.0))
	var back: float = maxf(z0 + 6.0, z1 - 44.0)
	var front: float = z1 - 6.0
	var top: float = high - float(o.get("top", 36.0))
	for e in posts:
		var x: float = float(e)
		for row in [[front, high + 4.0], [back, top]]:
			var z: float = float(row[0])
			post(x, float(row[1]), y - 4.0, z, 1.3, tint)
			# 받침 널과 밑판
			k.block(Vector3(x - 9.0, y - 2.0, z - 5.0), Vector3(x + 9.0, y, z + 5.0), Kit.M.BOARD, {"tint": WOOD * 0.6, "b": Vector4(0.0, 1.0, 0.0, 0.5)})
			p.plate(Vector3(x - 3.4, y - 3.2, z - 3.4), Vector3(x + 3.4, y - 2.0, z + 3.4), DEEP, 0.7, 1.0)
			post(x, y - 9.0, y - 3.0, z, 2.0, DEEP)
	# 가로대: 널마다 앞뒤로 한 줄, 널 사이가 멀면 가운데에도 한 줄
	var rows: Array = list.duplicate()
	var from: float = y - 14.0
	for i in range(list.size() - 1, -1, -1):
		var level: float = float(list[i])
		if from - level > 104.0:
			var many: int = int((from - level) / 66.0)
			for j in many:
				rows.append(lerpf(from, level, float(j + 1) / float(many + 1)))
		from = level
	rows.append(y - 14.0)
	var x_lo: float = float(posts[0])
	var x_hi: float = float(posts[-1])
	for e in rows:
		var ry: float = float(e) + 5.2
		var is_deck: bool = list.has(e)
		for z in [front - 2.4, back + 2.4]:
			rod(Vector3(x_lo - 6.0, ry, float(z)), Vector3(x_hi + 6.0, ry, float(z)), 1.2, tint)
		for q in posts:
			rod(Vector3(float(q) + 2.4, ry - 2.3, back - 5.0), Vector3(float(q) + 2.4, ry - 2.3, front + 3.0), 1.2, tint)
			for z in [front, back]:      # 죔쇠
				k.put(Kit.S.BOX, Vector3(float(q) + 0.6, ry - 0.6, float(z)), Vector3(2.2, 2.2, 2.2), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.7, "r": 0.9})
		if is_deck and bool(o.get("boards", true)):
			var a: float = float(span[e][1])
			var b: float = float(span[e][2])
			# 널 한 장은 앞뒤로 8px 이라 낱장으로 두면 윗면을 굽지 않는다(settle 은 16px 부터 굽는다). 깔아 놓은 널을 통째로 한 덩어리로 묶는다
			_open(Vector3(a, float(e), back - 3.0), Vector3(b, float(e) + 2.6, z1), {"sides": "bt", "hollow": true})
			_boards(a, b, float(e), back - 3.0, z1 - 0.4, d)
			if bool(o.get("lip", true)):
				lip(a, b, float(e), 3.2, z1)
			_shut()
			if float(o.get("rail", 33.0)) > 0.0:
				for dy in [float(o.get("rail", 33.0)), float(o.get("rail", 33.0)) * 0.52]:
					dull(Vector3(maxf(a, x_lo - 5.0), float(e) - float(dy), back), Vector3(minf(b, x_hi + 5.0), float(e) - float(dy), back), 1.15)
	# 가새. 뒷줄에 엇갈려 건다
	var up: float = y - 14.0
	var i: int = 0
	while up > high + 30.0 and posts.size() > 1:
		var to: float = maxf(up - 64.0, high + 6.0)
		var c: int = i % (posts.size() - 1)
		var a: float = float(posts[c])
		var b: float = float(posts[c + 1])
		if i % 2 == 1:
			var t: float = a
			a = b
			b = t
		rod(Vector3(a, up, back - 2.2), Vector3(b, to, back - 2.2), 1.1, tint * 0.9)
		if i % 2 == 0 and not (o.get("tie", true) is bool):      # 옆에 선 것의 기둥에 붙든 자리
			var tx: float = float(o["tie"])
			for z in [front, back]:
				rod(Vector3(x_lo if tx > x_hi else x_hi, to + 3.0, float(z) + 2.4), Vector3(tx, to + 3.0, float(z) + 2.4), 1.2, tint)
		elif i % 2 == 0 and bool(o.get("tie", true)):      # 벽에 붙든 자리
			rod(Vector3(float(posts[c]) - 3.0, to + 3.0, z0), Vector3(float(posts[c]) - 3.0, to + 3.0, front + 1.0), 1.1, tint)
			p.plate(Vector3(float(posts[c]) - 7.0, to - 1.0, z0), Vector3(float(posts[c]) + 1.0, to + 7.0, z0 + 1.4), DEEP, 0.6)
		up = to
		i += 1
	settle(was)

# 비계의 널. 앞뒤로 네댓 장을 깔고, 이음은 장마다 다른 데서 겹친다. 끝에는 갈라지지 않게 띠쇠를 두른다.
func _boards(x0: float, x1: float, y: float, z0: float, z1: float, d: RandomNumberGenerator) -> void:
	var n: int = maxi(2, int(round((z1 - z0) / 8.2)))
	var w: float = (z1 - z0) / float(n)
	for i in n:
		var a: float = z0 + w * float(i)
		var x: float = x0
		while x < x1 - 1.0:
			var to: float = x1 if i == n - 1 else minf(x1, x + d.randf_range(96.0, 150.0))
			if x1 - to < 34.0:
				to = x1
			var tint: Color = WOOD * d.randf_range(0.62, 1.02)
			k.block(Vector3(x + 0.3, y, a + 0.35), Vector3(to - 0.3, y + 2.4, a + w - 0.35), Kit.M.BOARD, {"tint": tint, "wear": 0.5, "r": 0.3, "b": Vector4(0.0, 1.0, 0.45 if d.randf() > 0.5 else 0.0, 0.0)})
			for e in [x + 0.3, to - 2.2]:
				k.block(Vector3(float(e) - 0.1, y - 0.15, a + 0.2), Vector3(float(e) + 2.0, y + 2.6, a + w - 0.2), Kit.M.RUST, {"tint": RUSTY * 0.8, "r": 0.2})
			x = to

# ── 벽에 달린 것 ──────────────────────────────────────────

# 벽에 난 창. x, y 는 창의 가운데, z 는 벽면이다.
# o: lit(켜진 불의 밝기. 0, 켜면 0.3~0.6), style(1 맨 유리, 2 커튼, 3 블라인드, 4 선반과 짐), broken(0), dust(0.7), bars(방범창. false), panes(가로로 나눈 칸 2), sill(true), spill(창밖으로 새는 빛의 세기. 0), tint(틀의 색), light(불빛의 색), group
func window(x: float, y: float, z: float, w: float, h: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.085, 0.088, 0.085))
	var a: float = w * 0.5
	var b: float = h * 0.5
	p.plate(Vector3(x - a - 2.6, y - b - 2.6, z - 3.0), Vector3(x + a + 2.6, y + b + 1.0, z + 1.6), tint, 0.6)
	k.block(Vector3(x - a, y - b, z - 2.0), Vector3(x + a, y + b, z + 1.9), Kit.M.PANE, {"tint": o.get("light", Color(1.0, 0.60, 0.26)), "r": 0.1,
		"b": Vector4(float(o.get("lit", 0.0)), float(o.get("broken", 0.0)), float(o.get("dust", 0.7)), float(o.get("style", 0.0)))})
	var n: int = int(o.get("panes", 2))
	for i in range(1, n):
		var mx: float = x - a + w * float(i) / float(n)
		k.block(Vector3(mx - 0.9, y - b, z), Vector3(mx + 0.9, y + b, z + 3.0), Kit.M.PAINT, {"tint": tint, "wear": 0.6})
	if h > 44.0:
		k.block(Vector3(x - a, y - b * 0.30 - 0.8, z), Vector3(x + a, y - b * 0.30 + 0.8, z + 2.7), Kit.M.PAINT, {"tint": tint, "wear": 0.6})
	if bool(o.get("sill", true)):
		k.put(Kit.S.BOX, Vector3(x, y + b + 3.0, z + 2.6), Vector3(a + 6.0, 2.2, 5.2), Kit.M.CONCRETE, {"rot": Vector3(9.0, 0.0, 0.0), "tint": Parts.CONC_DARK * 0.6, "b": Vector4(0.0, 0.0, 0.8, 0.6), "r": 0.8})
	if bool(o.get("bars", false)):      # 벽에서 5px 떠 있는 방범창
		for dy in [-0.62, 0.0, 0.62]:
			rod(Vector3(x - a - 3.0, y + b * float(dy), z + 6.0), Vector3(x + a + 3.0, y + b * float(dy), z + 6.0), 0.8, DARK)
		var m: int = maxi(3, int(w / 7.0))
		for i in m + 1:
			post(x - a - 2.0 + (w + 4.0) * float(i) / float(m), y - b - 3.0, y + b + 1.0, z + 6.0, 0.7, DARK)
		for s in [-1.0, 1.0]:
			for dy in [-0.62, 0.62]:
				rod(Vector3(x + (a + 3.0) * float(s), y + b * float(dy), z), Vector3(x + (a + 3.0) * float(s), y + b * float(dy), z + 6.4), 0.8, DARK)
	if float(o.get("spill", 0.0)) > 0.0:
		k.rect_light(Vector3(x, y, z + 3.2), Vector3(a * 0.9, 0.0, 0.0), Vector3(0.0, b * 0.9, 0.0), Vector3(0.0, 0.25, 1.0), AMBER, float(o["spill"]), 60.0, 88.0, int(o.get("group", 1)))
	settle(was)

# 철제 정비문. x 는 가운데, y 는 바닥, z 는 벽면이다. 위에 갓을 씌운 등이 있다.
# o: w(34), h(72), power(등의 세기 150. 0 이면 꺼짐), cold(찬 빛. true), tint, step(문턱의 높이 3), group
func door(x: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var w: float = float(o.get("w", 34.0)) * 0.5
	var h: float = float(o.get("h", 72.0))
	var tint: Color = o.get("tint", Color(0.088, 0.104, 0.108))
	k.block(Vector3(x - w - 4.0, y - h - 4.0, z - 8.0), Vector3(x + w + 4.0, y, z + 0.4), Kit.M.PLAIN, HOLE)
	for s in [-1.0, 1.0]:
		p.plate(Vector3(x + (w + 2.0) * float(s) - 2.2, y - h - 4.0, z - 4.0), Vector3(x + (w + 2.0) * float(s) + 2.2, y, z + 2.6), DARK, 0.62)
	p.plate(Vector3(x - w - 4.2, y - h - 4.4, z - 4.0), Vector3(x + w + 4.2, y - h, z + 2.6), DARK, 0.62, 1.0)
	p.plate(Vector3(x - w, y - h, z - 3.0), Vector3(x + w, y - 1.6, z + 0.9), tint, 0.60)
	for e in [[0.10, 0.42], [0.50, 0.80]]:      # 눌러 만든 두 칸의 무늬
		p.plate(Vector3(x - w + 5.0, y - h + h * float(e[0]), z), Vector3(x + w - 5.0, y - h + h * float(e[1]), z + 1.5), tint * 1.05, 0.56)
	k.block(Vector3(x - w + 6.0, y - 12.5, z + 0.4), Vector3(x + w - 6.0, y - 4.0, z + 1.7), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": DARK, "a": Vector4(2.6, 0.55, 0.8, 0.0), "wear": 0.5})
	for t in [0.10, 0.50, 0.90]:      # 경첩
		post(x - w - 0.4, y - h + h * float(t) - 2.6, y - h + h * float(t) + 2.6, z + 2.2, 1.2, DARK)
	p.plate(Vector3(x + w - 7.6, y - h * 0.52 - 5.0, z + 1.0), Vector3(x + w - 3.4, y - h * 0.52 + 5.0, z + 2.2), Parts.STEEL_L * 0.6, 0.6)
	run([Vector3(x + w - 5.4, y - h * 0.52, z + 1.0), Vector3(x + w - 5.4, y - h * 0.52, z + 4.4), Vector3(x + w - 11.0, y - h * 0.52, z + 4.4)], 0.9, {"mat": Kit.M.STEEL, "tint": Parts.BARE * 0.7, "bend": 1.6})
	p.plate(Vector3(x - w + 4.0, y - h + 1.6, z + 1.0), Vector3(x - w + 15.0, y - h + 5.0, z + 4.0), DARK, 0.5, 1.0)      # 문을 되닫는 장치
	bar(Vector3(x - w + 13.0, y - h + 3.0, z + 4.4), Vector3(x + 4.0, y - h - 1.4, z + 5.6), 0.7, 0.5, DARK)
	k.block(Vector3(x - w - 6.0, y - 1.4, z - 3.0), Vector3(x + w + 6.0, y + float(o.get("step", 3.0)), z + 8.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.7, "r": 0.8})
	# 문 위의 등. 갓이 앞을 가려 빛이 문턱에만 떨어진다
	var ly: float = y - h - 21.0
	var power: float = float(o.get("power", 150.0))
	var cold: bool = bool(o.get("cold", true))
	p.plate(Vector3(x - 9.0, ly - 6.0, z), Vector3(x + 9.0, ly + 3.0, z + 3.0), DARK, 0.5)
	k.block(Vector3(x - 7.6, ly - 3.6, z + 2.0), Vector3(x + 7.6, ly - 0.2, z + 16.4), Kit.M.PAINT, {"tint": DARK, "wear": 0.4, "r": 0.8})
	k.put(Kit.S.BOX, Vector3(x, ly - 5.0, z + 10.0), Vector3(11.0, 0.8, 10.6), Kit.M.PAINT, {"rot": Vector3(14.0, 0.0, 0.0), "tint": DARK, "wear": 0.55, "r": 0.4, "b": Vector4(0.7, 0.0, 0.0, 1.0)})
	lens(Vector3(x, ly + 0.4, z + 13.0), Vector3(7.0, 0.0, 0.0), Vector3(0.0, 0.0, 3.0), Vector3(0.0, 1.0, 0.22), power, {"group": int(o.get("group", 1)), "col": COLD if cold else AMBER, "glass": COLD if cold else GLASS, "shine": float(o.get("shine", 4.0)), "inner": 34.0, "outer": 78.0})
	p.conduit(Vector3(x, ly - 44.0, z + 1.6), Vector3(x, ly - 5.0, z + 1.6), 1.2)
	p.plate(Vector3(x - 3.6, ly - 50.0, z), Vector3(x + 3.6, ly - 42.0, z + 3.8), DARK, 0.5)      # 전선이 벽 속으로 들어가는 단자함
	settle(was)

# 벽을 타고 내려오는 빗물관. 위에 깔때기가 있고, 이음과 띠쇠가 있고, 아래 끝이 앞으로 굽어 물을 뱉는다.
# o: head(깔때기. true), shoe(아래 끝이 굽음. true), tint, stain(자국. true)
func downpipe(x: float, y0: float, y1: float, z: float, r: float = 3.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.072, 0.078, 0.076))
	var c: float = z + r + 2.4
	if bool(o.get("shoe", true)):
		run([Vector3(x, y0, c), Vector3(x, y1 - r - 5.0, c), Vector3(x, y1 - r - 1.0, c + r * 2.2)], r, {"tint": tint, "wear": 0.6})
	else:
		post(x, y0, y1, c, r, tint, Kit.M.PAINT, {"wear": 0.6})
		collar(Vector3(x, y1 - 1.0, c), r, Vector3.UP, tint * 0.8)
	var y: float = y0 + 22.0
	var d: RandomNumberGenerator = dice(Vector3(x, y0, z))
	while y < y1 - 16.0:
		post(x, y - 2.6, y + 2.6, c, r + 0.9, tint * 0.9, Kit.M.PAINT, {"wear": 0.65})
		k.block(Vector3(x - r - 3.4, y - 5.8, z), Vector3(x + r + 3.4, y - 4.0, c), Kit.M.PAINT, {"tint": DARK, "wear": 0.6})
		y += d.randf_range(58.0, 82.0)
	if bool(o.get("head", true)):
		k.put(Kit.S.TAPER, Vector3(x, y0 - 6.0, c), Vector3(r * 2.4, 8.0, r + 2.2), Kit.M.PAINT, {"tint": tint, "wear": 0.6, "a": Vector4(1.0, 0.42, 0.8, 0.5), "b": Vector4(0.9, 0.0, 0.0, 1.0)})
		p.plate(Vector3(x - r * 2.4 - 1.0, y0 - 15.0, z), Vector3(x + r * 2.4 + 1.0, y0 - 12.6, c + r + 3.2), tint * 0.8, 0.6, 1.0)
	if bool(o.get("stain", true)):
		k.mark(Kit.K.DAMP, Vector3(x + 1.0, y1 - 22.0, z), Vector2(r * 5.0, 30.0), Kit.F.WALL, Color.BLACK, 0.7)
		k.mark(Kit.K.MOSS, Vector3(x, y1 - 14.0, z), Vector2(r * 6.0, 20.0), Kit.F.WALL, Color(0.050, 0.066, 0.030), 0.8, Vector4(1.0, 0.0, 0.0, 0.0))
	settle(was)

# 실외기. x 는 가운데, y 는 놓인 바닥, z 는 뒷면이다. hang 을 켜면 벽에 박은 까치발 위에 얹힌다(그때 y 는 까치발의 윗면).
# o: w(27), h(19), d(11), hang(false), dir(관이 나오는 쪽. 1), pipe(관이 벽을 타고 올라가 들어가는 높이. 40), tint
func aircon(x: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var w: float = float(o.get("w", 27.0)) * 0.5
	var h: float = float(o.get("h", 19.0))
	var dep: float = float(o.get("d", 11.0))
	var dir: float = float(o.get("dir", 1.0))
	var tint: Color = o.get("tint", Color(0.215, 0.212, 0.198))
	var hang: bool = bool(o.get("hang", false))
	var back: float = z + (3.0 if hang else 1.0)
	var by: float = y - 3.0
	for s in [-1.0, 1.0]:
		if hang:
			bar(Vector3(x + w * 0.72 * float(s), y - 1.0, z), Vector3(x + w * 0.72 * float(s), y - 1.0, back + dep + 2.0), 1.1, 1.0, DEEP)
			bar(Vector3(x + w * 0.72 * float(s), y + 13.0, z + 0.8), Vector3(x + w * 0.72 * float(s), y, back + dep - 1.0), 0.9, 0.9, DEEP)
			p.plate(Vector3(x + w * 0.72 * float(s) - 1.6, y - 3.0, z), Vector3(x + w * 0.72 * float(s) + 1.6, y + 15.0, z + 1.0), DEEP, 0.6)
		k.block(Vector3(x + w * 0.72 * float(s) - 1.6, y - 3.0, back + 0.5), Vector3(x + w * 0.72 * float(s) + 1.6, y - 1.0, back + dep - 0.5), Kit.M.RUBBER, {"tint": Parts.BLACK})
	k.block(Vector3(x - w, by - h, back), Vector3(x + w, by, back + dep), Kit.M.PAINT, {"tint": tint, "wear": 0.55, "r": 1.2, "b": Vector4(0.9, 0.0, 0.0, 1.0), "takes": true})
	var f: float = back + dep
	var r: float = h * 0.41
	var c := Vector3(x - (w - r - 2.0) * dir, by - h * 0.5, f)
	disc(c, r + 0.8, 0.5, Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.5})
	disc(c + Vector3(0.0, 0.0, 0.2), r, 0.5, Kit.M.PLAIN, HOLE)
	k.put(Kit.S.FAN, c + Vector3(0.0, 0.0, 1.0), Vector3(r * 0.92, r * 0.92, 1.3), Kit.M.PAINT, {"tint": Color(0.050, 0.052, 0.052), "a": Vector4(3.0, r * 0.42, r * 0.22, 0.5)})
	k.put(Kit.S.RINGS, c + Vector3(0.0, 0.0, 2.6), Vector3(r, r, 1.0), Kit.M.PAINT, {"tint": tint * 0.55, "a": Vector4(2.6, 0.42, 6.0, r * 0.24)})
	var px: float = x + (w - 5.0) * dir
	p.plate(Vector3(px - 3.6, by - h + 2.0, f - 0.4), Vector3(px + 3.6, by - 2.0, f + 0.5), tint * 0.94, 0.5)
	# 냉매관 두 줄과 배수 호스. 벽을 타고 올라가 한 구멍으로 들어간다
	var up: float = float(o.get("pipe", 40.0))
	if up > 0.0 and not hang:      # 바닥에 놓았으면 관이 바닥의 구멍으로 들어간다
		var gx: float = x + (w + 8.0) * dir
		for i in 2:
			var q: float = 2.6 * float(i)
			run([Vector3(x + (w - 2.0) * dir, by - 4.0 - q, back + dep * 0.5), Vector3(gx + q * dir, by - 4.0 - q, back + dep * 0.5), Vector3(gx + q * dir, y + 1.0, back + dep * 0.5)], 1.25, {"bend": 2.4, "mat": Kit.M.RUBBER, "tint": Color(0.055, 0.055, 0.053)})
		k.put(Kit.S.CONE, Vector3(gx + 1.3 * dir, y - 1.6, back + dep * 0.5), Vector3(5.2, 1.8, 5.2), Kit.M.RUBBER, {"tint": Color(0.050, 0.050, 0.048), "a": Vector4(3.0, 5.2, 0.0, 0.0)})
	elif up > 0.0:
		var ex: float = x + (w + 5.0) * dir
		for i in 2:
			var q: float = 2.4 * float(i)
			run([Vector3(x + (w - 2.0) * dir, by - 4.0 - q, back + dep * 0.5), Vector3(ex + q * dir, by - 4.0 - q, back + dep * 0.5), Vector3(ex + q * dir, by - 4.0 - q, z + 2.0), Vector3(ex + q * dir, by - h - up, z + 2.0)], 1.25, {"bend": 2.4, "mat": Kit.M.RUBBER, "tint": Color(0.055, 0.055, 0.053)})
		p.plate(Vector3(ex - 3.0, by - h - up - 5.0, z), Vector3(ex + 6.0, by - h - up + 1.0, z + 3.4), tint * 0.7, 0.5, 1.0)
		k.mark(Kit.K.RUN, Vector3(x + w * 0.4 * dir, y + 34.0, z), Vector2(9.0, 32.0), Kit.F.WALL, Color(0.05, 0.05, 0.048), 0.6, Vector4(5.0, 0.4, 0.0, 0.0))
	settle(was)

# ── 옥상 ──────────────────────────────────────────────────

# 옥상에 놓인 큰 공조기. 옆은 비스듬한 살이고 위로 바람을 뱉는다. 형강 받침 위에 떠 있고 관이 지붕으로 들어간다.
# o: w(64), h(44), d(40), legs(14), fans(2), tint
func roof_unit(x: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var w: float = float(o.get("w", 64.0)) * 0.5
	var h: float = float(o.get("h", 44.0))
	var dep: float = float(o.get("d", 40.0))
	var legs: float = float(o.get("legs", 14.0))
	var tint: Color = o.get("tint", Color(0.150, 0.152, 0.146))
	var by: float = y - legs
	for s in [-0.86, 0.80]:
		for t in [0.12, 0.88]:
			var fz: float = z + dep * float(t)
			post(x + w * float(s), by, y - 2.0, fz, 1.6, DEEP)
			p.plate(Vector3(x + w * float(s) - 4.0, y - 2.0, fz - 4.0), Vector3(x + w * float(s) + 4.0, y, fz + 4.0), DEEP, 0.7, 1.0)
	for t in [0.12, 0.88]:
		k.bar(Kit.S.CHANNEL, Vector3(x - w - 2.0, by - 1.8, z + dep * float(t)), Vector3(x + w + 2.0, by - 1.8, z + dep * float(t)), 2.0, 1.6, Kit.M.PAINT, {"tint": DEEP, "a": Vector4(0.9, 0.0, 0.0, 0.0)})
	by -= 3.6
	k.block(Vector3(x - w, by - h, z), Vector3(x + w, by, z + dep), Kit.M.PAINT, {"tint": tint, "wear": 0.5, "r": 1.4, "b": Vector4(0.9, 0.0, 0.0, 1.0), "takes": true})
	k.block(Vector3(x - w + 4.0, by - h + 7.0, z + dep - 1.0), Vector3(x + w * 0.36, by - 5.0, z + dep + 0.1), Kit.M.PLAIN, HOLE)
	k.block(Vector3(x - w + 4.0, by - h + 7.0, z + dep), Vector3(x + w * 0.36, by - 5.0, z + dep + 2.4), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": tint * 0.8, "a": Vector4(4.4, 0.7, 0.9, 0.0), "wear": 0.5})
	p.plate(Vector3(x + w * 0.42, by - h + 5.0, z + dep), Vector3(x + w - 3.0, by - 4.0, z + dep + 1.2), tint * 0.94, 0.5)
	post(x + w * 0.52, by - h * 0.55, by - h * 0.42, z + dep + 1.8, 0.9, Parts.BARE * 0.6, Kit.M.STEEL)
	var n: int = int(o.get("fans", 2))
	for i in n:
		var fx: float = x + w * (2.0 * (float(i) + 0.5) / float(n) - 1.0) * 0.92
		var r: float = minf(w * 0.84 / float(n), dep * 0.40)
		k.put(Kit.S.TUBE, Vector3(fx, by - h - 3.0, z + dep * 0.5), Vector3(r, 3.6, r), Kit.M.PAINT, {"tint": tint * 0.7, "wear": 0.5, "a": Vector4(1.0, 0.0, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 1.0)})
		k.put(Kit.S.RINGS, Vector3(fx, by - h - 6.4, z + dep * 0.5), Vector3(r, r, 1.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": DEEP, "a": Vector4(3.4, 0.6, 6.0, r * 0.2)})
	run([Vector3(x + w - 2.0, by - h * 0.30, z + dep * 0.5), Vector3(x + w + 11.0, by - h * 0.30, z + dep * 0.5), Vector3(x + w + 11.0, y, z + dep * 0.5)], 3.0, {"tint": Parts.ZINC * 0.30, "mat": Kit.M.GALV})
	collar(Vector3(x + w + 11.0, y - 1.4, z + dep * 0.5), 3.0, Vector3.UP, DEEP)
	settle(was)

# 옥상의 나무 물탱크. 물의 무게는 바닥의 장선, 네 다리, 다리 밑의 콘크리트 받침 순으로 내려간다. 테는 물이 세게 미는 아래쪽이 촘촘하다.
# x 는 가운데, y 는 옥상의 바닥, z 는 가운데의 깊이다. o: r(44), h(92), legs(66), tint
func water_tank(x: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var r: float = float(o.get("r", 44.0))
	var h: float = float(o.get("h", 92.0))
	var legs: float = float(o.get("legs", 66.0))
	var tint: Color = o.get("tint", Color(0.118, 0.096, 0.074))
	var a: float = r * 0.66
	var deck: float = y - legs
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var lx: float = x + a * float(sx)
			var lz: float = z + a * float(sz)
			p.beam(Vector3(lx, deck, lz), Vector3(lx, y - 7.0, lz), 3.4, 3.4, DEEP * 1.2, 0.5, 0.0, 1.0, 1.1)
			k.block(Vector3(lx - 8.0, y - 7.0, lz - 8.0), Vector3(lx + 8.0, y, lz + 8.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.55, "r": 1.0})
	for s in [-1.0, 1.0]:      # 엇갈린 가새와 가로대
		var f: float = z + a * float(s)
		rod(Vector3(x - a, deck + 6.0, f), Vector3(x + a, y - 14.0, f), 0.9, DEEP)
		rod(Vector3(x + a, deck + 6.0, f), Vector3(x - a, y - 14.0, f), 0.9, DEEP)
		rod(Vector3(x + a * float(s), deck + 6.0, z - a), Vector3(x + a * float(s), y - 14.0, z + a), 0.9, DEEP)
		p.beam(Vector3(x - r * 0.98, deck - 3.2, f), Vector3(x + r * 0.98, deck - 3.2, f), 3.2, 3.0, DEEP * 1.2, 0.5, 90.0, 0.9, 1.0)
	for i in 7:
		var jx: float = x - r * 0.9 + r * 0.3 * float(i)
		var reach: float = sqrt(maxf(r * r - (jx - x) * (jx - x), 9.0))
		k.block(Vector3(jx - 1.6, deck - 10.0, z - reach), Vector3(jx + 1.6, deck - 6.2, z + reach), Kit.M.BOARD, {"tint": tint * 0.7, "b": Vector4(0.0, 1.0, 0.0, 0.3)})
	var foot: float = deck - 10.0
	k.put(Kit.S.CYL, Vector3(x, foot - h * 0.5, z), Vector3(r, h * 0.5, r), Kit.M.BOARD, {"tint": tint, "b": Vector4(6.4, 0.7, 0.35, 0.35), "wear": 0.4})
	var y1: float = foot - 4.0
	var step: float = 5.6
	while y1 > foot - h + 5.0:
		k.put(Kit.S.TUBE, Vector3(x, y1, z), Vector3(r + 0.9, 0.8, r + 0.9), Kit.M.RUST, {"tint": RUSTY * 0.5, "a": Vector4(1.4, 0.0, 0.0, 0.0)})
		y1 -= step
		step *= 1.17
	k.put(Kit.S.CONE, Vector3(x, foot - h - 11.0, z), Vector3(r + 4.0, 11.0, r + 4.0), Kit.M.PAINT, {"tint": Color(0.040, 0.044, 0.046), "wear": 0.5, "a": Vector4(3.0, r + 4.0, 0.0, 0.0), "b": Vector4(0.6, 0.0, 0.0, 1.0)})
	k.put(Kit.S.CYL, Vector3(x, foot - h - 23.0, z), Vector3(4.0, 2.4, 4.0), Kit.M.PAINT, {"tint": DEEP, "b": Vector4(0.6, 0.0, 0.0, 1.0)})
	post(x - 5.0, foot, y, z + 2.0, 3.6, Color(0.105, 0.103, 0.096), Kit.M.TARP)      # 얼지 않게 싸맨 물관
	collar(Vector3(x - 5.0, y - 1.4, z + 2.0), 3.6, Vector3.UP, DEEP)
	p.ladder(x + r * 0.62, foot - h - 6.0, y, z + r * 0.86, 6.0, DEEP * 1.4)
	settle(was)

# 옥상 하나와 그 아래 몸통. 지붕판이 벽보다 앞으로 내밀어 있고 그 밑을 까치발이 받친다. y 는 밟는 윗면, foot 은 몸통이 끝나는 y(아래 지붕이나 땅), z1 은 지붕판의 앞 끝이다.
# 창은 층마다 다른 자리에 나고, 켜진 창도 몰리거나 빈다. 층층이 물러난 옥상은 위의 것일수록 back 을 크게 준다.
# o: back(지붕판이 벽보다 나온 길이 34), deep(몸통의 깊이 150), mat(M.CONCRETE), tint, b(벽의 재질값), lit(불 켜진 창의 비율 0.3), storey(층의 높이 92), windows(true), edge(몸통이 지붕판보다 양쪽에서 들어간 길이 10), group,
#    walk(true. false 면 밟지 못하는 이웃 건물이다. 앞 끝을 칠하지 않고 난간벽을 두른다)
# 몸통 앞면의 자리를 돌려준다. 벽에서 내민 발판의 "on" 에 넘기면 까치발이 그 벽 앞에만 선다.
func terrace(x0: float, x1: float, y: float, foot: float, z1: float = 6.4, o: Dictionary = {}) -> Rect2:
	var was: int = k._p.size()
	var zw: float = z1 - float(o.get("back", 34.0))
	var zb: float = zw - float(o.get("deep", 150.0))
	var mat: int = int(o.get("mat", Kit.M.CONCRETE))
	var tint: Color = o.get("tint", Color(0.118, 0.095, 0.083) if mat == Kit.M.BRICK else Parts.CONC_DARK * 0.9)
	var edge: float = float(o.get("edge", 10.0))
	var d: RandomNumberGenerator = dice(Vector3(x0, y, foot))
	# 몸통과 지붕판. 지붕판은 방수포를 덮어 어둡고 앞에 물끊기가 있다
	k.block(Vector3(x0 + edge, y + 8.0, zb), Vector3(x1 - edge, foot + 2.0, zw), mat, {"tint": tint, "r": 0.6, "b": o.get("b", Vector4(0.0, 0.0, 0.9, 0.7) if mat == Kit.M.BRICK else Vector4(130.0, 92.0, 0.9, 0.6)), "takes": true})
	k.block(Vector3(x0, y, zb), Vector3(x1, y + 11.0, z1), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.9), "takes": true})
	k.block(Vector3(x0 + 3.0, y + 10.0, z1 - 7.0), Vector3(x1 - 3.0, y + 14.0, z1 - 3.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.45, "r": 0.8, "wear": 0.7, "b": Vector4(0.0, 0.0, 0.9, 0.9)})
	if bool(o.get("walk", true)):
		lip(x0 + 0.6, x1 - 0.6, y, 3.6, z1 + 0.3)
	else:
		parapet(x0 + 1.0, x1 - 1.0, y + 1.0, z1 - 9.0, z1 - 1.0, {"mat": mat, "tint": tint})
	var x: float = x0 + d.randf_range(20.0, 40.0)
	while x < x1 - 18.0:      # 까치발
		k.put(Kit.S.TAPER, Vector3(x, y + 19.0, (zw + z1) * 0.5 - 6.0), Vector3(4.4, 9.0, (z1 - zw) * 0.5 - 4.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.42, "r": 0.8, "wear": 0.7, "a": Vector4(1.0, 0.55, 0.0, 0.0)})
		x += d.randf_range(58.0, 104.0)
	k.mark(Kit.K.RUN, Vector3((x0 + x1) * 0.5, y + 44.0, zw), Vector2((x1 - x0) * 0.5 - edge, 38.0), Kit.F.WALL, Color(0.040, 0.038, 0.034), 0.65, Vector4(9.0, 0.5, 0.0, 0.0))
	var face := Rect2(x0 + edge, y, x1 - x0 - edge * 2.0, foot - y)
	if not bool(o.get("windows", true)):
		settle(was)
		return face
	var storey: float = float(o.get("storey", 92.0))
	var row: float = y + 58.0
	while row + 26.0 < foot - 6.0:
		k.block(Vector3(x0 + edge - 1.4, row + 34.0, zw - 2.0), Vector3(x1 - edge + 1.4, row + 37.4, zw + 2.2), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.5, "r": 0.6, "wear": 0.7, "b": Vector4(0.0, 0.0, 0.9, 1.0)})      # 층을 가르는 띠
		var wx: float = x0 + edge + d.randf_range(26.0, 58.0)
		while wx < x1 - edge - 22.0:
			var ww: float = 24.0 if d.randf() < 0.6 else 36.0
			if d.randf() > 0.12:
				window(wx, row, zw, ww, 36.0, {"lit": d.randf_range(0.30, 0.55) if d.randf() < float(o.get("lit", 0.3)) else 0.0, "style": float(d.randi_range(1, 4)), "broken": 0.6 if d.randf() < 0.12 else 0.0, "group": int(o.get("group", 1))})
			wx += ww + d.randf_range(26.0, 74.0)
		row += storey
	settle(was)
	return face

# 세로로 쌓인 옥상들을 한꺼번에 짓는다. 너비가 wide 를 넘는 발판을 지붕으로 보고, 그 아래에 겹치는 지붕까지(없으면 땅까지) 몸통을 내린다. 벽돌과 콘크리트가 번갈아 온다.
# all 은 decks(map), o 는 terrace 의 것과 wide(340). 몸통마다 앞면의 자리를 모아 돌려준다.
func terraces(all: Array[Vector3], ground: float, o: Dictionary = {}) -> Array:
	var wide: float = float(o.get("wide", 340.0))
	var out: Array = []
	var i: int = 0
	for a in all:
		if a.y - a.x <= wide:
			continue
		var foot: float = ground
		for b in all:
			if b.y - b.x > wide and b.z > a.z + 1.0 and b.x < a.y and b.y > a.x:
				foot = minf(foot, b.z)
		out.append(terrace(a.x, a.y, a.z, foot, 6.4, {"mat": Kit.M.BRICK if i % 3 == 1 else Kit.M.CONCRETE}.merged(o, true)))
		i += 1
	return out

# 옥상의 난간벽. 위에 덮개돌이 안쪽으로 기울어 얹혀 물이 벽을 타지 않는다. y 는 옥상 바닥, z1 이 보는 쪽 면이다.
# o: h(29), mat(Kit.M.CONCRETE 또는 BRICK), tint, spout(물 빠지는 구멍의 x 들)
func parapet(x0: float, x1: float, y: float, z0: float, z1: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var h: float = float(o.get("h", 29.0))
	var mat: int = int(o.get("mat", Kit.M.CONCRETE))
	var tint: Color = o.get("tint", Color(0.118, 0.095, 0.083) if mat == Kit.M.BRICK else Parts.CONC_DARK * 0.8)
	k.block(Vector3(x0, y - h, z0), Vector3(x1, y, z1), mat, {"tint": tint, "b": Vector4(0.0, 0.0, 0.9, 0.7), "r": 0.8, "takes": true})
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z0))
	var x: float = x0 - 2.0
	while x < x1 + 1.0:
		var to: float = minf(x + d.randf_range(46.0, 74.0), x1 + 2.0)
		if x1 + 2.0 - to < 20.0:
			to = x1 + 2.0
		k.put(Kit.S.BOX, Vector3((x + to) * 0.5, y - h - 1.6 + d.randf_range(-0.3, 0.3), (z0 + z1) * 0.5), Vector3((to - x) * 0.5 - 0.35, 2.4, (z1 - z0) * 0.5 + 3.0), Kit.M.CONCRETE,
			{"rot": Vector3(-5.0, 0.0, 0.0), "tint": Parts.CONC_DARK * d.randf_range(0.36, 0.48), "r": 1.0, "wear": 0.7, "b": Vector4(0.0, 0.0, 0.6, 1.0)})
		x = to
	p.plate(Vector3(x0, y - 8.0, z1), Vector3(x1, y, z1 + 0.9), Color(0.030, 0.031, 0.032), 0.4)      # 바닥과 만나는 데의 방수 띠
	for e in o.get("spout", []):
		k.block(Vector3(float(e) - 7.0, y - 9.0, z1 - 2.0), Vector3(float(e) + 7.0, y - 1.0, z1 + 1.1), Kit.M.PLAIN, HOLE)
		p.plate(Vector3(float(e) - 8.6, y - 10.6, z1), Vector3(float(e) + 8.6, y - 9.0, z1 + 2.2), DARK, 0.6, 1.0)
		k.mark(Kit.K.RUN, Vector3(float(e), y - h * 0.5, z1), Vector2(16.0, h * 0.5), Kit.F.WALL, Color(0.045, 0.045, 0.042), 0.7, Vector4(5.0, 0.4, 0.0, 0.0))
	settle(was)

# 옥상으로 솟은 승강기 기계실 탑. 문과 환기창과 사다리가 있고, 지붕 위에 피뢰침과 안테나가 서 있다.
# x0~x1 은 폭, y 는 옥상 바닥, z1 이 보는 쪽 면이다. o: h(150), mat, tint, door(문의 x. 0 이면 없음), power(문 위 등), vent(환기창의 x), lit(환기창의 불), ladder(사다리의 x), mast(true), group
func machine_room(x0: float, x1: float, y: float, z0: float, z1: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var h: float = float(o.get("h", 150.0))
	var mat: int = int(o.get("mat", Kit.M.CONCRETE))
	var tint: Color = o.get("tint", Color(0.118, 0.095, 0.083) if mat == Kit.M.BRICK else Parts.CONC_DARK)
	k.block(Vector3(x0, y - h, z0), Vector3(x1, y, z1), mat, {"tint": tint, "r": 1.2, "b": Vector4(96.0, 74.0, 0.9, 0.8) if mat == Kit.M.CONCRETE else Vector4(0.0, 0.0, 0.8, 0.7), "takes": true})
	k.block(Vector3(x0 - 8.0, y - h - 9.0, z0 - 6.0), Vector3(x1 + 8.0, y - h, z1 + 8.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.55, "r": 1.2, "b": Vector4(0.0, 0.0, 0.9, 1.0)})
	k.block(Vector3(x0 - 6.0, y - h - 11.0, z0 - 4.0), Vector3(x1 + 6.0, y - h - 8.8, z1 + 6.0), Kit.M.PLAIN, DULL)
	k.mark(Kit.K.DAMP, Vector3((x0 + x1) * 0.5, y - h + 26.0, z1), Vector2((x1 - x0) * 0.5, 28.0), Kit.F.WALL, Color.BLACK, 0.7)
	if float(o.get("door", 0.0)) != 0.0:
		door(float(o["door"]), y, z1, {"power": float(o.get("power", 0.0)), "group": int(o.get("group", 1)), "cold": bool(o.get("cold", false))})
	if o.has("vent"):
		var vx: float = float(o["vent"])
		var vy: float = y - h * 0.66
		var lit: float = float(o.get("lit", 0.0))
		p.plate(Vector3(vx - 21.0, vy - 15.0, z1 - 2.0), Vector3(vx + 21.0, vy + 15.0, z1 + 1.6), DARK, 0.6)
		if lit > 0.0:
			k.block(Vector3(vx - 18.0, vy - 12.0, z1), Vector3(vx + 18.0, vy + 12.0, z1 + 1.8), Kit.M.GLOW, {"tint": AMBER, "b": Vector4(lit, 0.0, 0.0, 0.0)})
		else:
			k.block(Vector3(vx - 18.0, vy - 12.0, z1), Vector3(vx + 18.0, vy + 12.0, z1 + 1.8), Kit.M.PLAIN, HOLE)
		k.block(Vector3(vx - 18.0, vy - 12.0, z1 + 1.8), Vector3(vx + 18.0, vy + 12.0, z1 + 5.4), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": DARK, "a": Vector4(4.8, 0.7, 0.8, 0.0), "wear": 0.55})
	if o.has("ladder"):
		p.ladder(float(o["ladder"]), y - h - 26.0, y - 6.0, z1 + 12.0, 7.0, DARK)
		for t in [0.14, 0.50, 0.86]:
			for s in [-1.0, 1.0]:
				rod(Vector3(float(o["ladder"]) + 6.4 * float(s), y - h * float(t), z1), Vector3(float(o["ladder"]) + 6.4 * float(s), y - h * float(t), z1 + 12.0), 0.9, DARK)
	if bool(o.get("mast", true)):
		var mx: float = x0 + (x1 - x0) * 0.24
		var mz: float = (z0 + z1) * 0.5
		var my: float = y - h - 10.0
		base(Vector3(mx, my, mz), 5.0, DEEP)
		post(mx, my - 74.0, my, mz, 1.4, DEEP * 1.3)
		for e in [[-60.0, 13.0], [-50.0, 9.0], [-40.0, 11.0]]:
			rod(Vector3(mx - float(e[1]), my + float(e[0]), mz), Vector3(mx + float(e[1]), my + float(e[0]), mz), 0.9, DEEP * 1.3)
		p.rope(Vector3(mx, my - 52.0, mz), Vector3(mx + 40.0, my, mz + 6.0), 0.6)
		p.rope(Vector3(mx, my - 52.0, mz), Vector3(mx - 22.0, my, mz - 4.0), 0.6)
		var vx: float = x1 - (x1 - x0) * 0.22      # 버섯 모양 배기통
		post(vx, my - 16.0, my, mz, 5.0, DEEP * 1.3)
		k.put(Kit.S.CONE, Vector3(vx, my - 19.0, mz), Vector3(9.5, 3.6, 9.5), Kit.M.PAINT, {"tint": DEEP, "a": Vector4(2.0, 9.5, 0.0, 0.0), "b": Vector4(0.6, 0.0, 0.0, 1.0)})
	settle(was)

# ── 땅에 있는 것 ──────────────────────────────────────────

# 맨홀. y 는 길의 윗면이다. open 이면 뚜껑이 옆으로 밀려나 있고 구멍이 검다.
func manhole(x: float, y: float, z: float, r: float = 12.0, open: bool = false) -> void:
	var was: int = k._p.size()
	var lid: Dictionary = {"tint": Color(0.062, 0.062, 0.060), "wear": 0.55, "b": Vector4(0.0, 0.0, 0.0, 0.92)}
	k.put(Kit.S.TUBE, Vector3(x, y - 0.4, z), Vector3(r + 2.6, 0.9, r + 2.6), Kit.M.IRON, lid.merged({"a": Vector4(2.4, 0.0, 0.0, 0.0)}))
	var c := Vector3(x, y - 0.5, z)
	if open:
		k.put(Kit.S.CYL, Vector3(x, y - 0.3, z), Vector3(r, 0.5, r), Kit.M.PLAIN, HOLE)
		c = Vector3(x + r * 1.75, y - 2.0, z + 4.0)
	var tilt := Vector3(0.0, 0.0, 5.0 if open else 0.0)
	k.put(Kit.S.CYL, c, Vector3(r, 0.9, r), Kit.M.IRON, lid.merged({"rot": tilt}))
	for t in [0.34, 0.62, 0.90]:
		k.put(Kit.S.TUBE, c - Vector3(0.0, 0.8, 0.0), Vector3(r * float(t), 0.7, r * float(t)), Kit.M.IRON, lid.merged({"rot": tilt, "a": Vector4(1.3, 0.0, 0.0, 0.0)}))
	settle(was)

# 주차 구획. 금은 바닥 칠이고 번호는 room.words.json 에 있는 글자를 쓴다. x0 부터 폭 w 인 칸 n 개, z0(안쪽)에서 z1(앞)까지다.
func bays(x0: float, n: int, w: float, y: float, z0: float, z1: float, words: Array = [], col: Color = Color(0.30, 0.295, 0.275)) -> void:
	var was: int = k._p.size()
	var mid: float = (z0 + z1) * 0.5
	var half: float = (z1 - z0) * 0.5
	for i in n + 1:
		k.mark(Kit.K.STRIPE, Vector3(x0 + w * float(i), y, mid), Vector2(2.0, half), Kit.F.TOP, col, 0.62)
		if i < n and i < words.size():
			number(str(words[i]), Vector3(x0 + w * (float(i) + 0.5), y, z1 - half * 0.52), 30.0, half * 0.62, Kit.F.TOP, col, 0.58)
	k.mark(Kit.K.STRIPE, Vector3(x0 + w * float(n) * 0.5, y, z0), Vector2(w * float(n) * 0.5, 2.6), Kit.F.TOP, col, 0.55)
	settle(was)

# 글자나 번호를 너비와 높이를 따로 정해 칠한다. 바닥의 번호는 비스듬히 보이므로 앞뒤로 길게 늘여야 읽힌다.
func number(word: String, at: Vector3, w: float, h: float, plane: int, col: Color, left: float) -> void:
	var was: int = k._p.size()
	if not k._glyph_at.has(word):
		settle(was)
		return
	var r: Rect2 = k._glyph_at[word]
	k.mark(Kit.K.GLYPH, at, Vector2(w * 0.5, h * 0.5), plane, col, left, Vector4(r.position.x / 1024.0, r.position.y / 512.0, r.end.x / 1024.0, r.end.y / 512.0))
	settle(was)

# 바퀴 멈춤턱
func wheel_stop(x: float, y: float, z: float, turn: float = 0.0) -> void:
	var was: int = k._p.size()
	k.put(Kit.S.TAPER, Vector3(x, y - 2.0, z), Vector3(2.8, 2.0, 24.0), Kit.M.CONCRETE, {"rot": Vector3(0.0, 90.0 + turn, 0.0), "a": Vector4(0.6, 1.0, 0.0, 1.0), "tint": Parts.CONC_DARK * 0.7, "wear": 0.9, "r": 0.4})
	settle(was)

# 바퀴 달린 큰 쓰레기통. x 는 가운데, y 는 땅, z 는 뒷면이다. ajar 는 뚜껑이 열린 정도(도)다.
func dumpster(x: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var w: float = float(o.get("w", 58.0)) * 0.5
	var tint: Color = o.get("tint", Color(0.048, 0.066, 0.062))
	var d: float = 34.0
	var ajar: float = float(o.get("ajar", 6.0))
	k.put(Kit.S.TAPER, Vector3(x, y - 22.0, z + d * 0.5), Vector3(w, 17.0, d * 0.5), Kit.M.PAINT, {"tint": tint, "wear": 0.68, "a": Vector4(1.0, 0.86, 1.2, 0.4), "b": Vector4(1.0, 0.0, 0.0, 1.0), "takes": true})
	k.block(Vector3(x - w + 3.0, y - 30.0, z + 3.0), Vector3(x + w - 3.0, y - 26.0, z + d - 3.0), Kit.M.PLAIN, HOLE)
	for t in [-0.62, -0.06, 0.58]:      # 앞면의 세운 살
		p.plate(Vector3(x + w * float(t) - 1.6, y - 37.0, z + d - 3.0), Vector3(x + w * float(t) + 1.6, y - 8.0, z + d + 0.6), tint * 0.9, 0.7)
	p.plate(Vector3(x - w - 1.4, y - 40.6, z - 0.6), Vector3(x + w + 1.4, y - 37.6, z + d + 1.4), tint * 0.8, 0.72, 1.0)
	for s in [-1.0, 1.0]:
		p.plate(Vector3(x + w * float(s) - 1.8, y - 30.0, z + 7.0), Vector3(x + w * float(s) + 1.8, y - 24.0, z + d - 5.0), DARK, 0.7)      # 차가 집는 자리
		var c := Vector3(x + w * 0.5 * float(s), y - 40.8, z + 0.5)
		var turn: float = ajar if float(s) > 0.0 else 1.5
		var q := Quaternion(Vector3.RIGHT, deg_to_rad(turn))
		k.put(Kit.S.BOX, c + q * Vector3(0.0, -1.2, d * 0.5 + 1.0), Vector3(w * 0.5 - 0.8, 1.0, d * 0.5 + 1.4), Kit.M.PLAIN, {"quat": q, "tint": Color(0.024, 0.024, 0.025), "r": 1.0, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)})
		for t in [0.2, 0.8]:
			k.put(Kit.S.CYL, Vector3(x + w * 0.70 * float(s), y - 2.8, z + d * float(t)), Vector3(2.8, 1.3, 2.8), Kit.M.RUBBER, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BLACK})
			p.plate(Vector3(x + w * 0.70 * float(s) - 2.2, y - 6.4, z + d * float(t) - 2.2), Vector3(x + w * 0.70 * float(s) + 2.2, y - 4.4, z + d * float(t) + 2.2), DARK, 0.6)
	settle(was)

# 묶어 내놓은 쓰레기 자루 몇 개. 서로 기대어 있다.
func bags(x: float, y: float, z: float, n: int = 3) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x, y, z))
	for i in n:
		var r: float = d.randf_range(8.0, 11.5)
		var c := Vector3(x + (float(i) - float(n - 1) * 0.5) * 15.0 + d.randf_range(-2.0, 2.0), y - r * 0.80, z + d.randf_range(-5.0, 6.0))
		k.put(Kit.S.BUSH, c, Vector3(r * 1.05, r * 0.95, r), Kit.M.TARP, {"tint": Color(0.020, 0.021, 0.023), "a": Vector4(r * 0.55, 1.6, 0.0, 0.0), "takes": false})
		k.put(Kit.S.CONE, c - Vector3(d.randf_range(-2.0, 2.0), r * 0.98, 0.0), Vector3(2.6, 2.6, 2.6), Kit.M.TARP, {"tint": Color(0.020, 0.021, 0.023), "a": Vector4(2.6, 0.9, 0.0, 0.0), "takes": false})
	settle(was)

# ── 차 ────────────────────────────────────────────────────

func _wheel(at: Vector3, r: float, half: float, side: float) -> void:
	disc(at, r, half, Kit.M.RUBBER, {"tint": Color(0.020, 0.020, 0.021), "r": 1.4})
	k.put(Kit.S.SHEAVE, at + Vector3(0.0, 0.0, side * (half - 1.4)), Vector3(r * 0.64, r * 0.64, 2.0), Kit.M.PAINT, {"tint": Color(0.150, 0.152, 0.152), "wear": 0.5, "a": Vector4(1.4, 0.8, r * 0.20, 5.0), "b": Vector4(0.8, 0.0, 0.0, 0.0)})

# 세워 둔 승용차나 승합차. x 와 z 는 차의 가운데, y 는 땅, dir 은 앞이 향하는 쪽(1 오른쪽)이다. kind 0 승용차, 1 승합차.
# o: tint, dust(0.35), rust(0.25), on(전조등을 켰는가), blocks(바퀴를 빼고 벽돌로 괴었는가)
func car(x: float, y: float, z: float, dir: float = 1.0, kind: int = 0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var half: Vector3 = Vector3(75.5, 23.2, 28.8) if kind == 0 else Vector3(82.4, 31.2, 30.4)
	var axles: Vector2 = Vector2(0.98, 3.72) if kind == 0 else Vector2(1.12, 4.18)
	var tint: Color = o.get("tint", Color(0.070, 0.082, 0.090) if kind == 0 else Color(0.160, 0.158, 0.150))
	_car_body(Vector3(x, y - half.y, z), half, dir, kind, tint, o)
	for s in [1.0, -1.0]:      # 앞쪽 바퀴는 몸통과 한 장에 담는다. 따로 두면 몸통 그림의 검은 바퀴집이 바퀴를 덮는다
		for e in [axles.x, axles.y]:
			var wx: float = x + dir * (float(e) * 32.0 - half.x)
			var at := Vector3(wx, y - 10.5, z + (half.z - 5.6) * float(s))
			if bool(o.get("blocks", false)):
				for i in 2:
					k.block(Vector3(wx - 6.0 + float(i), y - 3.6 * float(i + 1), at.z - 4.0), Vector3(wx + 6.0 - float(i), y - 3.6 * float(i), at.z + 4.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "r": 0.5})
			else:
				_wheel(at, 10.5, 3.4, float(s))
		if float(s) > 0.0:
			_shut()
	k.block(Vector3(x - half.x * 0.84, y - 11.0, z - half.z * 0.80), Vector3(x + half.x * 0.84, y - 6.6, z + half.z * 0.80), Kit.M.PLAIN, DULL)      # 차 밑
	settle(was)

# 앞뒤 끝면과 지붕과 보닛은 따로 굽는다. 옆모습 한 장만 두면 카메라가 비켜설 때 종이를 오려 세운 것처럼 보인다. 덩어리를 연 채로 돌아가므로 바퀴를 더하고 _shut 으로 닫는다.
# 윗면은 높이가 3px 넘게 어긋나면 옆으로 미끄러진다. 그래서 비스듬한 앞창과 뒷창은 낮은 계단처럼 나눠 담는다. 종류마다 [뒤 끝에서 잰 시작, 끝, 높이](m)를 적는다.
const CAR_TOPS: Array = [
	[[0.24, 0.80, 1.065], [0.80, 1.16, 1.175], [1.16, 1.52, 1.335], [1.52, 2.80, 1.42], [2.80, 3.14, 1.29], [3.14, 3.48, 1.12], [3.48, 4.10, 0.985], [4.10, 4.54, 0.85]],
	[[0.10, 0.36, 1.84], [0.32, 4.24, 1.935], [4.24, 4.68, 1.87], [4.92, 5.12, 1.01]],
	[[0.10, 0.30, 2.415], [0.30, 1.30, 2.43], [1.30, 1.46, 2.34]]]
# 앞뒤 끝면. 종류마다 [앞이면 1 뒤면 -1, 아래 끝, 위 끝, 뒤 끝에서 잰 자리](m)를 적는다. 자리는 그 높이에서 가장 안쪽으로 들어간 데로 잡는다.
# 바깥쪽으로 잡으면 앞창처럼 들어간 데의 앞 끝이 면을 벗어나 빠지고, 그것을 담으려고 면을 앞으로 늘이면 카메라가 지나간 뒤에 그 늘인 만큼이 차 앞에 떠 보인다.
# 위 끝은 그 자리의 차 높이보다 0.09m 낮게 적는다. 면의 그림은 둘레로 3px 넓으므로, 높이대로 적으면 뒤에서 볼 때 그 여백이 지붕선 위로 가시처럼 솟는다.
# 승합차의 앞창은 0.76m 에 0.27m 만 누워 있어 끝면 한 장에 담긴다. 길게 누운 앞창은 여러 장으로 나눠야 하고, 그러면 비켜설 때 계단처럼 갈라진다.
const CAR_ENDS: Array = [
	[[1.0, 0.22, 0.60, 4.54], [-1.0, 0.22, 0.80, 0.10]],
	[[1.0, 0.20, 0.92, 5.09], [1.0, 1.06, 1.76, 4.79], [-1.0, 0.20, 1.67, 0.11]],
	[[1.0, 0.40, 1.32, 1.73], [1.0, 1.40, 1.76, 1.59], [1.0, 1.84, 2.19, 1.46], [-1.0, 0.42, 2.16, 0.03]]]

func _car_body(at: Vector3, half: Vector3, dir: float, kind: int, tint: Color, o: Dictionary) -> void:
	var own: int = _open(at - half, at + half, {"sides": "", "hollow": true, "tol": 6.0})
	for e in CAR_ENDS[kind]:
		var s: float = float(e[0]) * dir
		var ex: float = at.x + dir * (float(e[3]) * 32.0 - half.x)
		var past: float = minf(14.0, (float(e[2]) - float(e[1]) + 0.1) * 48.0)      # 바깥쪽으로 나온 데는 면의 뒤 끝을 넘어 비친다. 길게 늘이면 등을 돌렸을 때 차 위로 솟아 보인다
		k.face(own, "r" if s > 0.0 else "l", Vector3(minf(ex, ex - 3.0 * s), at.y + half.y - float(e[2]) * 32.0, at.z - half.z - past), Vector3(maxf(ex, ex - 3.0 * s), at.y + half.y - float(e[1]) * 32.0, at.z + half.z), {"tol": 9.0, "lip": false})
	for e in CAR_TOPS[kind]:
		var x0: float = at.x + dir * (float(e[0]) * 32.0 - half.x)
		var x1: float = at.x + dir * (float(e[1]) * 32.0 - half.x)
		var top: float = at.y + half.y - float(e[2]) * 32.0
		k.face(own, "t", Vector3(minf(x0, x1) - 5.0, top, at.z - half.z), Vector3(maxf(x0, x1) + 5.0, top + 3.0, at.z + half.z), {"tol": 4.5})      # 옆에서 보면 계단 사이로 뒤가 비치므로 서로 겹친다
	k.put(Kit.S.CAR, at, half, Kit.M.CAR, {"rot": Vector3(0.0, 0.0 if dir > 0.0 else 180.0, 0.0), "tint": tint, "r": 3.0, "wear": 0.4, "takes": false,
		"a": Vector4(float(kind), 0.0, 0.0, 0.0), "b": Vector4(float(kind), float(o.get("dust", 0.35)), float(o.get("rust", 0.25)), 1.0 if bool(o.get("on", false)) else 0.0)})

# 짐칸이 달린 화물차. 운전실과 짐칸은 세로 뼈대 두 줄에 얹혀 있다. x 는 차 전체의 가운데다.
# o: tint(운전실), box(짐칸의 색), long(전체 길이 196), dust, rust, on
func truck(x: float, y: float, z: float, dir: float = 1.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var long_: float = float(o.get("long", 196.0))
	var tint: Color = o.get("tint", Color(0.115, 0.128, 0.130))
	var box: Color = o.get("box", Color(0.170, 0.168, 0.158))
	var front: float = x + dir * long_ * 0.5
	var rear: float = x - dir * long_ * 0.5
	var cab := Vector3(29.6, 39.2, 34.0)
	_car_body(Vector3(front - dir * cab.x, y - cab.y, z), cab, dir, 2, tint, o)
	_wheel(Vector3(front - dir * (59.2 - 1.05 * 32.0), y - 14.4, z + 28.0), 14.4, 4.0, 1.0)
	_shut()
	var a: float = minf(rear, front - dir * 66.0)
	var b: float = maxf(rear, front - dir * 66.0)
	for s in [-1.0, 1.0]:
		k.bar(Kit.S.CHANNEL, Vector3(minf(rear + 4.0 * dir, front - 24.0 * dir), y - 24.0, z + 13.0 * float(s)), Vector3(maxf(rear + 4.0 * dir, front - 24.0 * dir), y - 24.0, z + 13.0 * float(s)), 3.4, 2.0, Kit.M.PAINT, {"tint": DEEP, "a": Vector4(0.9, 0.0, 0.0, 0.0), "wear": 0.6})
	# 짐칸
	p.plate(Vector3(a, y - 34.0, z - 36.0), Vector3(b, y - 28.0, z + 36.0), DARK, 0.6)
	k.block(Vector3(a + 1.0, y - 104.0, z - 35.0), Vector3(b - 1.0, y - 33.0, z + 35.0), Kit.M.PAINT, {"tint": box, "wear": 0.55, "r": 1.2, "b": Vector4(0.9, 0.0, 0.0, 1.0), "takes": true})
	for e in [a, b - 3.0]:
		p.plate(Vector3(float(e), y - 106.0, z + 32.0), Vector3(float(e) + 3.0, y - 28.0, z + 36.4), box * 0.7, 0.6)
	for e in [y - 106.0, y - 35.0]:
		p.plate(Vector3(a, float(e), z + 32.0), Vector3(b, float(e) + 3.2, z + 36.4), box * 0.7, 0.6, 1.0)
	var i: float = a + 24.0
	while i < b - 14.0:      # 옆면의 세운 살
		p.plate(Vector3(i, y - 103.0, z + 34.0), Vector3(i + 2.0, y - 34.0, z + 36.0), box * 0.86, 0.5)
		i += 27.0
	_wheel(Vector3(front - dir * (59.2 - 1.05 * 32.0), y - 14.4, z - 28.0), 14.4, 4.0, -1.0)
	for s in [-1.0, 1.0]:
		_wheel(Vector3(rear + dir * 44.0, y - 14.4, z + 26.0 * float(s)), 14.4, 7.0, float(s))
		p.plate(Vector3(rear + dir * 44.0 - 17.0, y - 30.4, z + 26.0 * float(s) - 7.0), Vector3(rear + dir * 44.0 + 17.0, y - 29.0, z + 26.0 * float(s) + 7.0), DEEP, 0.5, 1.0)
	k.put(Kit.S.CYL, Vector3(front - dir * 92.0, y - 19.0, z + 27.0), Vector3(7.0, 13.0, 7.0), Kit.M.STEEL, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.BARE * 0.42, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
	for e in [-9.0, 9.0]:
		k.put(Kit.S.TUBE, Vector3(front - dir * 92.0 + float(e), y - 19.0, z + 27.0), Vector3(7.7, 1.0, 7.7), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": DEEP, "a": Vector4(0.9, 0.0, 0.0, 0.0)})
	settle(was)

# ── 초소와 관제실 ─────────────────────────────────────────

# 초소. 창이 진짜로 뚫려 있고 속에 등과 책상과 의자가 있어, 켜면 창밖의 땅까지 빛이 떨어진다. x 는 가운데, y 는 땅, z 는 뒷면이다.
# o: w(86), h(88), d(66), power(실내등 90. 0 이면 빈 초소), spill(창밖으로 더 보태는 빛 14), tint(벽), group, sign(벽보의 씨앗. -1 이면 없음)
func booth(x: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var w: float = float(o.get("w", 86.0)) * 0.5
	var h: float = float(o.get("h", 88.0))
	var dep: float = float(o.get("d", 66.0))
	var tint: Color = o.get("tint", Color(0.112, 0.126, 0.128))
	var power: float = float(o.get("power", 90.0))
	var g: int = int(o.get("group", 1))
	var f: float = z + dep
	var fl: float = y - 6.0                    # 실내 바닥
	var sill: float = fl - 34.0
	var head: float = fl - 66.0
	var roof: float = fl - h + 6.0
	k.block(Vector3(x - w - 5.0, y - 6.0, z - 4.0), Vector3(x + w + 5.0, y + 1.0, f + 7.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "r": 1.0, "b": Vector4(0.0, 0.0, 0.7, 0.6)})
	# 뒷벽과 바닥과 천장. 속은 옅은 색이라 등 하나로 고루 밝다
	k.block(Vector3(x - w, roof, z), Vector3(x + w, fl, z + 3.0), Kit.M.PAINT, {"tint": Color(0.230, 0.225, 0.200), "wear": 0.35, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true})
	k.block(Vector3(x - w, fl - 1.0, z), Vector3(x + w, fl + 0.4, f), Kit.M.PLAIN, {"tint": Color(0.080, 0.076, 0.070)})
	k.block(Vector3(x - w, roof - 1.0, z), Vector3(x + w, roof + 2.0, f), Kit.M.PLAIN, {"tint": Color(0.200, 0.195, 0.180)})
	# 옆벽과 앞벽: 아래 판, 위 판, 그 사이의 기둥
	for e in [Vector4(-w, z, -w + 3.0, f), Vector4(w - 3.0, z, w, f), Vector4(-w, f - 3.0, w, f)]:
		var v: Vector4 = e
		var body: Dictionary = {"tint": tint, "wear": 0.58, "r": 0.5, "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true}
		k.block(Vector3(x + v.x, sill, v.y), Vector3(x + v.z, fl + 0.4, v.w), Kit.M.PAINT, body)
		k.block(Vector3(x + v.x, roof, v.y), Vector3(x + v.z, head, v.w), Kit.M.PAINT, body)
	var bars: Array = [-w + 2.0, -w * 0.34, w * 0.42, w - 2.0]
	for e in bars:
		p.plate(Vector3(x + float(e) - 2.0, head - 1.0, f - 3.4), Vector3(x + float(e) + 2.0, sill + 1.0, f + 0.6), tint * 0.8, 0.6)
	for s in [-1.0, 1.0]:
		p.plate(Vector3(x + (w - 1.5) * float(s) - 1.9, head - 1.0, z), Vector3(x + (w - 1.5) * float(s) + 1.9, sill + 1.0, z + 5.0), tint * 0.8, 0.6)
	p.plate(Vector3(x - w - 1.6, sill - 1.0, f - 4.0), Vector3(x + w + 1.6, sill + 1.8, f + 3.6), tint * 0.6, 0.6, 1.0)      # 창턱
	# 앞으로 내민 지붕. 물끊기가 있고 위는 검게 절어 있다
	p.plate(Vector3(x - w - 8.0, roof - 6.0, z - 5.0), Vector3(x + w + 8.0, roof - 0.6, f + 13.0), tint * 0.55, 0.6, 1.0)
	p.plate(Vector3(x - w - 8.6, roof - 7.4, f + 11.6), Vector3(x + w + 8.6, roof + 1.2, f + 13.6), tint * 0.70, 0.6, 1.0)
	k.block(Vector3(x - w - 7.6, roof - 6.5, z - 4.6), Vector3(x + w + 7.6, roof - 5.4, f + 11.4), Kit.M.PLAIN, DULL)
	# 문. 오른쪽 벽보다 앞벽의 오른쪽 칸이 낫다: 보는 쪽에서 드나드는 자리가 보인다
	p.plate(Vector3(x + w * 0.46, sill + 3.0, f), Vector3(x + w - 4.0, fl - 1.0, f + 1.4), tint * 1.1, 0.6)
	post(x + w * 0.52, sill + 8.0, sill + 13.0, f + 2.2, 0.8, Parts.BARE * 0.7, Kit.M.STEEL)
	# 속의 물건
	p.plate(Vector3(x - w + 4.0, fl - 25.0, f - 21.0), Vector3(x + w * 0.36, fl - 23.0, f - 4.0), DARK, 0.5)
	p.plate(Vector3(x - w * 0.62, fl - 41.0, f - 15.0), Vector3(x - w * 0.20, fl - 27.0, f - 12.6), Color(0.020, 0.020, 0.021), 0.2)      # 모니터의 등판
	post(x - w * 0.41, fl - 27.0, fl - 24.0, f - 13.0, 1.4, DARK)
	k.block(Vector3(x + w * 0.04, fl - 31.0, f - 14.0), Vector3(x + w * 0.24, fl - 25.0, f - 8.0), Kit.M.PLAIN, {"tint": Color(0.050, 0.052, 0.052), "takes": false})      # 무전기
	post(x + w * 0.20, fl - 42.0, fl - 31.0, f - 10.0, 0.7, DARK)
	k.put(Kit.S.BOX, Vector3(x + w * 0.02, fl - 32.0, z + dep * 0.42), Vector3(9.0, 11.0, 1.6), Kit.M.PLAIN, {"rot": Vector3(-6.0, 14.0, 0.0), "tint": Color(0.030, 0.030, 0.032), "r": 1.5, "takes": false})      # 의자 등받이
	post(x + w * 0.02, fl - 21.0, fl, z + dep * 0.48, 1.6, DARK)
	k.put(Kit.S.BOX, Vector3(x + w * 0.02, fl - 20.0, z + dep * 0.52), Vector3(9.5, 1.8, 8.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.030, 0.032), "r": 1.2, "takes": false})
	p.plate(Vector3(x + w * 0.44, fl - 62.0, z + 3.0), Vector3(x + w * 0.70, fl - 44.0, z + 8.0), Parts.STEEL_L * 0.8, 0.5)      # 열쇠함
	if int(o.get("sign", 3)) >= 0:
		k.mark(Kit.K.POSTER, Vector3(x - w * 0.10, fl - 52.0, z + 3.0), Vector2(8.0, 10.0), Kit.F.WALL, Color(0.42, 0.40, 0.34), 0.9, Vector4(2.0, 0.0, 0.6, float(o.get("sign", 3))))
	if power > 0.0:
		lens(Vector3(x - w * 0.06, roof + 3.2, z + dep * 0.46), Vector3(18.0, 0.0, 0.0), Vector3(0.0, 0.0, 2.6), Vector3(0.0, 1.0, 0.0), power, {"group": g, "inner": 70.0, "outer": 89.0, "shine": 5.0})
	if power > 0.0 and float(o.get("spill", 14.0)) > 0.0:
		k.rect_light(Vector3(x - w * 0.04, (sill + head) * 0.5, f + 1.4), Vector3(w * 0.80, 0.0, 0.0), Vector3(0.0, 13.0, 0.0), Vector3(0.0, 0.42, 1.0), AMBER, float(o.get("spill", 14.0)), 50.0, 86.0, g)
	# 지붕의 안테나, 벽의 전기함과 관
	post(x - w * 0.72, roof - 40.0, roof - 6.0, z + dep * 0.4, 0.9, DARK)
	p.cabinet(Vector3(x - w + 5.0, sill + 9.0, f), Vector3(x - w + 21.0, sill + 27.0, f + 4.6), DARK * 1.4)
	p.conduit(Vector3(x - w + 13.0, sill + 27.0, f + 1.6), Vector3(x - w + 13.0, y - 5.0, f + 1.6), 1.2)
	settle(was)

# 팔각의 판. 비스듬한 두 모서리가 꼭 45도라서 앞 모서리를 깎은 덩어리와 모양이 같다. 그래서 윗면과 아랫면과 모서리를 저마다 따로 구울 수 있다. _shut() 으로 닫는다.
func _plate8(x: float, y0: float, y1: float, z: float, r: float, sides: String, o: Dictionary) -> void:
	_open(Vector3(x - r, y0, z - r), Vector3(x + r, y1, z + r), {"cut": r * (1.0 - tan(PI / 8.0)), "sides": sides, "hollow": true})
	k.put(Kit.S.PRISM, Vector3(x, (y0 + y1) * 0.5, z), Vector3(r, (y1 - y0) * 0.5, r), Kit.M.PAINT, o.merged({"a": Vector4(8.0, 1.0, 0.0, 0.0)}))

# 팔각의 한 면을 연다. i 는 앞을 0 으로 두고 오른쪽으로 도는 번호다. 화면과 나란한 앞과 뒤는 그 깊이의 그림에, 나머지는 접힌 면에 담으므로 창살이 창턱에서 뜨지 않는다.
# [면의 가운데(y 는 0), 바깥 방향, 옆 방향, 반 폭] 을 돌려준다. _shut8(i) 로 닫는다.
func _open8(x: float, z: float, r: float, i: int, y0: float, y1: float) -> Array:
	var a: float = PI / 4.0 * float(i)
	var n := Vector3(sin(a), 0.0, cos(a))
	var t := Vector3(cos(a), 0.0, -sin(a))
	var half: float = r * tan(PI / 8.0)
	var c: Vector3 = Vector3(x, 0.0, z) + n * r
	if posmod(i, 4) == 0:
		k.card(c.z)
	else:
		_plane(Vector2(c.x - t.x * half, c.z - t.z * half), Vector2(c.x + t.x * half, c.z + t.z * half), y0, y1)
	return [c, n, t, half]

func _shut8(i: int) -> void:
	if posmod(i, 4) == 0:
		k.uncard()
	else:
		k.unfold()

# 팔각 관제실. 감시탑의 꼭대기에 얹는다. y 는 바깥 회랑의 바닥, r 은 벽까지의 거리다. 띠창 너머로 속이 보이고 빛이 사방으로 나간다.
# 회랑의 밑판이 y 에서 16 아래까지 있다. 발판 위에 얹을 때는 y 를 그 발판의 윗면에서 16 올리고, 회랑의 앞 끝(z + r + walk)이 게임 면보다 뒤에 오게 z 를 물린다.
# r 이 100 을 넘으면 창 사이에 살을 더 세우고 등을 셋으로 나눈다. 넓은 관제실은 head 를 110 안팎으로 올려야 납작해 보이지 않는다.
# o: r(74), walk(회랑의 폭 26), head(회랑에서 창 위끝까지의 높이 62), power(실내등 하나의 세기 105), spill(아래로 더 보태는 빛 20), tint, mast(true), group
func control_room(x: float, y: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var r: float = float(o.get("r", 74.0))
	var walk: float = float(o.get("walk", 26.0))
	var tint: Color = o.get("tint", Color(0.112, 0.126, 0.128))
	var power: float = float(o.get("power", 105.0))
	var g: int = int(o.get("group", 1))
	var sill: float = y - 32.0
	var head: float = y - float(o.get("head", 62.0))
	var top: float = head - 21.0      # 지붕의 윗면
	var wide: bool = r > 100.0
	var body: Dictionary = {"tint": tint, "wear": 0.55, "r": 0.4, "b": Vector4(0.9, 0.0, 0.0, 0.0)}
	var trim: Dictionary = {"tint": tint * 0.6, "wear": 0.6, "r": 0.4, "b": Vector4(0.8, 0.0, 0.0, 1.0)}
	var dim := Color(0.030, 0.032, 0.033)
	# 회랑과 그 가운데의 방바닥, 밑을 받치는 판
	_plate8(x, y - 1.0, y + 4.8, z, r + walk, "lrtb", {"tint": DARK, "wear": 0.65, "b": Vector4(0.9, 0.0, 0.0, 0.4)})
	k.put(Kit.S.PRISM, Vector3(x, y - 1.2, z), Vector3(r - 1.6, 0.8, r - 1.6), Kit.M.PLAIN, {"tint": Color(0.080, 0.076, 0.070), "a": Vector4(8.0, 1.0, 0.0, 0.0)})
	_shut()
	_plate8(x, y + 4.8, y + 15.4, z, r + 2.0, "lrb", {"tint": DEEP})
	_shut()
	# 지붕. 밖으로 내민 판의 밑면이 천장이고 등이 거기에 박혀 있다. 그 위에 한 단이 더 있다
	_plate8(x, head - 14.8, head - 10.0, z, r + 13.0, "lrtb", trim)
	if power > 0.0:
		for q in ([0.0] if not wide else [-0.56, 0.02, 0.52]):
			lens(Vector3(x + r * float(q), head - 9.7, z), Vector3(22.0, 0.0, 0.0), Vector3(0.0, 0.0, 22.0), Vector3(0.0, 1.0, 0.0), power, {"group": g, "inner": 74.0, "outer": 89.0, "shine": 5.0})
	_shut()
	_plate8(x, top, head - 14.8, z, r - 12.0, "lrt", trim.merged({"tint": tint * 0.42}, true))
	_shut()
	# 여덟 면의 벽: 창 아래의 벽과 창턱, 창 위의 띠, 모서리의 기둥, 창살. 앞쪽 면은 바깥이, 뒤쪽 면은 안쪽이 보인다
	for i in 8:
		var e: Array = _open8(x, z, r - 1.0, i, head - 10.6, y)
		var c: Vector3 = e[0]
		var t: Vector3 = e[2]
		var half: float = e[3]
		var turn := Vector3(0.0, 45.0 * float(i), 0.0)
		k.put(Kit.S.BOX, Vector3(c.x, (sill + y) * 0.5, c.z), Vector3(half, (y - sill) * 0.5, 1.0), Kit.M.PAINT, body.merged({"rot": turn}))
		k.put(Kit.S.BOX, Vector3(c.x, head - 4.8, c.z), Vector3(half, 5.2, 1.0), Kit.M.PAINT, body.merged({"rot": turn}))
		k.put(Kit.S.BOX, Vector3(c.x, sill + 1.0, c.z), Vector3(half + 1.0, 1.6, 3.2), Kit.M.PAINT, trim.merged({"rot": turn}))
		post(c.x + t.x * half, head - 10.0, y, c.z + t.z * half, 2.2, tint * 0.8)
		if wide:      # 넓은 면은 창을 셋으로 나눈다
			for q in [-0.36, 0.30]:
				post(c.x + t.x * half * float(q), head - 1.0, sill + 1.0, c.z + t.z * half * float(q), 1.3, tint * 0.7)
		_shut8(i)
	# 계기대와 의자. 등 앞쪽(z 가 큰 쪽)에 두어 어두운 윤곽으로 보이게 한다. 등 뒤쪽에 두면 앞면이 하얗게 탄다
	var cz: float = z + r * 0.50
	k.card(cz + 5.0)
	p.plate(Vector3(x - r * 0.66, y - 35.0, cz - 9.0), Vector3(x + r * 0.10, y - 2.0, cz + 9.0), dim, 0.4)      # 계기대
	for e in ([[-0.52, 9.0, 47.0], [-0.24, 7.0, 45.0]] if not wide else [[-0.58, 9.0, 48.0], [-0.40, 9.0, 47.0], [-0.25, 6.0, 44.0], [-0.02, 9.0, 49.0]]):      # 화면의 뒤통수
		var mx: float = x + r * float(e[0])
		k.block(Vector3(mx - float(e[1]), y - float(e[2]), cz - 5.0), Vector3(mx + float(e[1]), y - 37.0, cz + 2.0), Kit.M.PAINT, {"tint": dim * 0.8, "wear": 0.2, "r": 1.6})
		post(mx, y - 38.0, y - 34.0, cz - 1.0, 1.4, dim)
	p.plate(Vector3(x + r * 0.46, y - 32.0, cz - 13.0), Vector3(x + r * 0.74, y - 2.0, cz - 3.0), dim, 0.4)      # 무전기를 얹은 낮은 장
	k.block(Vector3(x + r * 0.50, y - 41.0, cz - 12.0), Vector3(x + r * 0.70, y - 32.0, cz - 5.0), Kit.M.PAINT, {"tint": dim, "wear": 0.4, "r": 1.0})
	rod(Vector3(x + r * 0.66, y - 41.0, cz - 10.0), Vector3(x + r * 0.70, y - 58.0, cz - 10.0), 0.7, dim)
	k.uncard()
	var sx: float = x + r * 0.30      # 비어 있는 의자
	k.card(z + r * 0.16 + 2.0)
	k.block(Vector3(sx - 7.0, y - 45.0, z + r * 0.16), Vector3(sx + 7.0, y - 27.0, z + r * 0.16 + 3.0), Kit.M.RUBBER, {"tint": dim * 0.8, "r": 1.4})
	post(sx, y - 27.0, y - 2.0, z + r * 0.12, 1.4, dim)
	k.uncard()
	if power > 0.0 and float(o.get("spill", 20.0)) > 0.0:
		k.rect_light(Vector3(x, (sill + head) * 0.5, z + r + 1.6), Vector3(r * 0.40, 0.0, 0.0), Vector3(0.0, (sill - head) * 0.43, 0.0), Vector3(0.0, 0.5, 1.0), AMBER, float(o.get("spill", 20.0)), 50.0, 86.0, g)
	# 회랑의 난간: 앞쪽 세 면과 양옆
	for i in [-2, -1, 0, 1, 2]:
		var e: Array = _open8(x, z, r + walk - 2.0, i, y - 36.0, y)
		var c: Vector3 = (e[0] as Vector3) + Vector3(0.0, y, 0.0)
		var t: Vector3 = (e[2] as Vector3) * float(e[3])
		for dy in [34.0, 18.0]:
			dull(c - t - Vector3(0.0, float(dy), 0.0), c + t - Vector3(0.0, float(dy), 0.0), 1.15)
		for s in ([-1.0, -0.30, 0.42] if i < 2 else [-1.0, -0.30, 0.42, 1.0]):
			dull(c + t * float(s), c + t * float(s) - Vector3(0.0, 34.5, 0.0), 1.1)
		_shut8(i)
	if bool(o.get("mast", true)):
		post(x + 12.0, top - 62.0, top, z, 1.5, DARK)
		for e in [[-50.0, 12.0], [-38.0, 8.0]]:
			rod(Vector3(x + 12.0 - float(e[1]), top + float(e[0]), z), Vector3(x + 12.0 + float(e[1]), top + float(e[0]), z), 0.9, DARK)
		k.put(Kit.S.BALL, Vector3(x - 22.0, top - 7.0, z), Vector3(8.0, 8.0, 8.0), Kit.M.PAINT, {"tint": Color(0.150, 0.150, 0.145), "wear": 0.3, "b": Vector4(0.4, 0.0, 0.0, 1.0)})
	settle(was)

# 네 다리로 선 격자 철탑. 위로 갈수록 좁아지고 칸도 낮아진다. y0 은 꼭대기, y1 은 땅이다. 탑의 크기를 사전으로 돌려주므로 landing() 에 넘겨 발판을 붙인다.
# 옆으로만 좁아지고 앞면과 뒷면은 곧게 선다. 앞면이 뒤로 눕는 탑은 다리의 위와 아래가 깊이가 달라서, 카메라가 오르내릴 때 가새에서 4~5px 어긋난다.
# o: low(땅에서 다리 사이의 반 폭 96), high(꼭대기의 반 폭 60), depth(앞뒤 반 폭의 비율 0.7. 위와 아래의 가운데 폭에 곱한다), leg(다리의 반 굵기 4.2), panels(칸 수. 없으면 키에 맞춘다), front(앞면의 가새도 그린다. true), tint
func tower(x: float, y0: float, y1: float, z: float, o: Dictionary = {}) -> Dictionary:
	var was: int = k._p.size()
	var low: float = float(o.get("low", 96.0))
	var high: float = float(o.get("high", 60.0))
	var deep: float = float(o.get("depth", 0.7)) * (low + high) * 0.5
	var leg: float = float(o.get("leg", 4.2))
	var tint: Color = o.get("tint", DARK)
	var h: float = y1 - y0
	var n: int = int(o.get("panels", maxi(2, int(h / 120.0))))
	var ys: Array = []
	for i in n + 1:      # 아래 칸이 높고 위 칸이 낮다
		ys.append(y1 - h * (1.0 - pow(1.0 - float(i) / float(n), 1.18)))
	var at: Callable = func(y: float, sx: float, sz: float) -> Vector3:
		return Vector3(x + lerpf(high, low, (y - y0) / h) * sx, y, z + deep * sz)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var a: Vector3 = at.call(y0, float(sx), float(sz))
			var b: Vector3 = at.call(y1 - 6.0, float(sx), float(sz))
			k.card(a.z)      # 다리와 가새와 덧판은 앞면과 뒷면마다 그림 한 장이다
			k.bar(Kit.S.ANGLE, a, b, leg, leg, Kit.M.PAINT, {"tint": tint if float(sz) > 0.0 else tint * 0.7, "wear": 0.55, "r": 0.3, "a": Vector4(1.6, 0.0, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0)}, 45.0 if float(sx) < 0.0 else -45.0)
			k.uncard()
			var foot: float = maxf(13.0, leg * 2.4)
			k.block(Vector3(b.x - foot, y1 - 8.0, b.z - foot), Vector3(b.x + foot, y1 + 4.0, b.z + foot), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "r": 1.4})
			p.plate(Vector3(b.x - foot * 0.62, y1 - 10.0, b.z - foot * 0.62), Vector3(b.x + foot * 0.62, y1 - 8.0, b.z + foot * 0.62), tint * 0.8, 0.7, 1.0)
	for i in n:
		var ya: float = float(ys[i])
		var yb: float = float(ys[i + 1])
		for f in ([1.0, -1.0] if bool(o.get("front", true)) else [-1.0]):
			var c: Color = tint * (0.9 if float(f) > 0.0 else 0.6)
			var q: Array = [at.call(ya, -1.0, f), at.call(ya, 1.0, f), at.call(yb, -1.0, f), at.call(yb, 1.0, f)]
			k.card(z + deep * float(f))
			bar(q[0], q[3], leg * 0.52, 0.8, c)
			bar(q[1], q[2], leg * 0.52, 0.8, c)
			bar(q[2], q[3], leg * 0.60, 1.0, c * 0.8, Kit.M.PAINT, {"b": Vector4(0.8, 0.0, 0.0, 1.0)})
			var mid: Vector3 = ((q[0] as Vector3) + (q[1] as Vector3) + (q[2] as Vector3) + (q[3] as Vector3)) * 0.25
			p.plate(mid - Vector3(leg * 1.3, leg * 1.3, 1.0), mid + Vector3(leg * 1.3, leg * 1.3, 1.2), c, 0.6)
			for e in [q[2], q[3]]:      # 마디의 덧판
				p.plate((e as Vector3) - Vector3(leg * 1.7, leg * 1.9, 1.2), (e as Vector3) + Vector3(leg * 1.7, leg * 1.9, 1.6), c, 0.6)
			k.uncard()
		for s in [-1.0, 1.0]:      # 옆면의 가새
			bar(at.call(ya, s, -1.0), at.call(yb, s, 1.0), leg * 0.45, 0.8, tint * 0.65)
			bar(at.call(yb, s, -1.0), at.call(yb, s, 1.0), leg * 0.45, 0.8, tint * 0.65)
	settle(was)
	return {"x": x, "y0": y0, "y1": y1, "z": z, "low": low, "high": high, "deep": deep, "leg": leg}

# 철탑에 붙인 정비 참. 탑의 앞면에 가로 보를 위아래로 두 줄 걸어 다리에 볼트로 물리고, 거기서 까치발로 내민 격자 발판이다. t 는 tower() 가 돌려준 값이다.
# 발판이 다리 밖으로 나가면 보도 함께 나가고, 그 끝을 다리에서 올라온 빗재가 받친다. 발판의 너비가 탑의 폭과 겹치지 않으면 비계(scaffold)나 둥지(nest)로 받친다.
# o: shelf() 와 같다(feet, drop, solid, lip, rail). tint(보의 색)
func landing(x0: float, x1: float, y: float, t: Dictionary, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tall: float = float(t["y1"]) - float(t["y0"])
	var w: float = lerpf(float(t["high"]), float(t["low"]), (y - float(t["y0"])) / tall)
	var more: float = (float(t["low"]) - float(t["high"])) / tall      # 1px 내려갈 때마다 다리가 벌어지는 양
	var x: float = float(t["x"])
	var leg: float = float(t["leg"])
	var zf: float = float(t["z"]) + float(t["deep"]) + leg
	var drop: float = float(o.get("drop", maxf(34.0, (z1 - zf) * 0.46)))
	var tint: Color = o.get("tint", DARK * 0.9)
	shelf(x0, x1, y, zf + 3.6, z1, o.merged({"drop": drop}))
	var a: float = minf(x0 + 10.0, x - w)
	var b: float = maxf(x1 - 10.0, x + w)
	for dy in [6.6, drop + 1.0]:
		k.bar(Kit.S.CHANNEL, Vector3(a, y + float(dy), zf + 1.8), Vector3(b, y + float(dy), zf + 1.8), 3.4, 1.8, Kit.M.PAINT, {"tint": tint, "wear": 0.6, "a": Vector4(0.9, 0.0, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 1.0)})
	for s in [-1.0, 1.0]:
		var lx: float = x + w * float(s)
		p.plate(Vector3(lx - leg * 1.5, y + 2.0, zf - 0.6), Vector3(lx + leg * 1.5, y + drop + 6.0, zf + 1.6), tint * 0.8, 0.65)
		var over: float = (x - w - a) if float(s) < 0.0 else (b - x - w)
		if over > 26.0:      # 다리 밖으로 나간 쪽의 빗재
			var down: float = maxf(over * 0.9, 46.0)
			bar(Vector3(lx + more * (drop + down) * float(s), y + drop + down, zf + 1.4), Vector3(lx + (over - 8.0) * float(s), y + drop + 1.0, zf + 1.4), 2.2, 1.4, tint * 0.9)
	settle(was)

# 저격수가 앉는 둥지. 가는 격자 기둥 위에 발판을 얹고 뒤와 옆을 낮은 철판으로 막고 함석 지붕을 덮었다. x 는 가운데, y 는 밟는 윗면, foot 은 땅, z 는 기둥의 가운데다.
# 기둥 하나에 둥지가 둘이면 위의 것만 그대로 부르고 아래 것은 mast 를 false 로 부른다.
# o: w(발판의 너비 64), mast(true), power(지붕 밑 알전구의 세기 60. 0 이면 어둠), dir(등이 달린 쪽 1 또는 -1), tint, group
func nest(x: float, y: float, foot: float, z: float = -44.0, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var half: float = float(o.get("w", 64.0)) * 0.5
	var tint: Color = o.get("tint", DARK)
	var zb: float = z - 27.0
	if bool(o.get("mast", true)):
		var low: float = 27.0 + (foot - y) * 0.012
		tower(x, y + 9.0, foot, z, {"low": low, "high": 26.0, "depth": 23.0 / (13.0 + low * 0.5), "leg": 2.9, "tint": tint * 0.9})
	_deck(x - half, x + half, y, zb, z1, {})
	for s in [-1.0, 1.0]:      # 발판의 앞쪽을 기둥이 받치는 빗재
		var sx: float = x + (half - 7.0) * float(s)
		bar(Vector3(sx, y + 6.0, zb + 2.0), Vector3(sx, y + 6.0, z1 - 6.0), 1.6, 1.8, DEEP)
		bar(Vector3(x + 25.0 * float(s), y + 40.0, z + 23.0), Vector3(sx, y + 8.0, z1 - 12.0), 1.4, 1.6, DEEP)
		p.plate(Vector3(x + (half - 1.4) * float(s) - 0.9, y - 27.0, zb), Vector3(x + (half - 1.4) * float(s) + 0.9, y - 1.0, z + 14.0), tint * 0.9, 0.66)      # 옆 철판
		for q in [zb + 2.0, z + 13.0]:      # 지붕을 받치는 기둥
			post(x + (half - 2.6) * float(s), y - 71.0, y, float(q), 1.3, DEEP * 1.2)
	p.plate(Vector3(x - half, y - 30.0, zb - 1.0), Vector3(x + half, y - 1.0, zb + 0.8), tint, 0.66)
	k.put(Kit.S.WAVE, Vector3(x, y - 73.0, (zb + z + 30.0) * 0.5), Vector3(half + 11.0, 2.4, (z + 30.0 - zb) * 0.5 + 8.0), Kit.M.TIN, {"tint": Color(0.110, 0.112, 0.110), "a": Vector4(7.4, 1.5, 0.0, 0.0), "b": Vector4(52.0, 0.0, 0.7, 0.0)})
	for dz in [zb + 2.0, z + 13.0]:
		dull(Vector3(x - half - 6.0, y - 69.4, float(dz)), Vector3(x + half + 6.0, y - 69.4, float(dz)), 1.2)
	var power: float = float(o.get("power", 60.0))
	var side: float = float(o.get("dir", 1.0))
	var at := Vector3(x + (half - 14.0) * side, y - 58.0, z)
	p.rope(at - Vector3(0.0, 11.0, 0.0), at - Vector3(0.0, 4.0, 0.0), 0.8, Parts.BLACK)
	bulb(at, 3.2, power, {"group": int(o.get("group", 1)), "shine": 6.0})
	settle(was)

# 철탑 속을 지그재그로 오르는 철제 계단. y0 은 맨 위 참, y1 은 땅이다. 네 귀의 기둥이 참을 받치고, 앞줄과 뒷줄이 번갈아 오른다.
# o: half(가운데에서 계단 끝까지 62), rise(한 번에 오르는 높이. 96 에 가깝게 고르게 나눈다), lane(한 줄의 폭 20), lit([몇 번째 참, ...] 등을 켠 참. 없으면 셋에 하나꼴), power(참의 등 120), tint, group
func switchback(x: float, y0: float, y1: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var half: float = float(o.get("half", 62.0))
	var lane: float = float(o.get("lane", 20.0))
	var tint: Color = o.get("tint", DARK * 0.8)
	var n: int = maxi(1, int(round((y1 - y0) / float(o.get("rise", 96.0)))))
	var rise: float = (y1 - y0) / float(n)
	var steps: int = maxi(6, int(round(rise / 6.4)))
	var d: RandomNumberGenerator = dice(Vector3(x, y0, z))
	var lit: Array = o.get("lit", [])
	if not o.has("lit"):
		for i in n:
			if d.randf() < 0.36:
				lit.append(i)
	for i in n:
		var dir: float = 1.0 if i % 2 == 0 else -1.0
		var ya: float = y1 - rise * float(i)
		var yb: float = ya - rise
		var zl: float = z + (lane * 0.5 + 1.0) * dir
		k.put(Kit.S.STAIR, Vector3(x, (ya + yb) * 0.5, zl), Vector3(half, rise * 0.5, lane * 0.5), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0 if dir > 0.0 else 180.0, 0.0), "tint": tint, "wear": 0.6, "a": Vector4(half * 2.0 / float(steps), rise / float(steps), 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 1.0)})
		var edge: float = zl + lane * 0.5 * dir
		var up := Vector3(0.0, -29.0, 0.0)
		dull(Vector3(x - half * dir, ya, edge) + up, Vector3(x + half * dir, yb, edge) + up, 1.0)
		for t in [0.06, 0.5, 0.94]:
			var c: Vector3 = Vector3(x - half * dir, ya, edge).lerp(Vector3(x + half * dir, yb, edge), float(t))
			dull(c, c + up, 0.9)
		var x0: float = minf(x + half * dir, x + (half + 26.0) * dir)
		var x1: float = maxf(x + half * dir, x + (half + 26.0) * dir)
		grating(x0, x1, yb, z - lane - 2.0, z + lane + 2.0, 1.4, DARK * 0.7)
		var ex: float = x + (half + 25.0) * dir
		for dy in [30.0, 16.0]:
			dull(Vector3(ex, yb - float(dy), z - lane), Vector3(ex, yb - float(dy), z + lane), 1.0)
			dull(Vector3(x + half * dir, yb - float(dy), z - lane), Vector3(ex, yb - float(dy), z - lane), 1.0)
		for e in [-1.0, 1.0]:
			bar(Vector3(x0, yb + 3.0, z + (lane + 1.0) * float(e)), Vector3(x1, yb + 3.0, z + (lane + 1.0) * float(e)), 1.8, 1.0, DEEP)
		if lit.has(i):
			var at := Vector3(ex - 6.0 * dir, yb - 47.0, z - lane + 5.0)
			p.plate(Vector3(minf(at.x, ex), at.y - 6.4, at.z - 2.0), Vector3(maxf(at.x, ex) + 0.4, at.y - 4.0, at.z + 2.0), DEEP, 0.5)
			bulb(at, 2.8, float(o.get("power", 120.0)), {"group": int(o.get("group", 1)), "shine": 6.0})
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			post(x + (half + 25.0) * float(sx), y0 - 32.0, y1, z + (lane + 1.0) * float(sz), 1.7, tint)
	settle(was)

# ── 지하 주차장 ───────────────────────────────────────────

# 천장에 매단 네모난 덕트. 토막마다 테를 맞대어 볼트로 죄고, 토막마다 띠쇠와 봉이 천장(top)에 매단다. y 는 덕트의 밑면이다.
func duct(x0: float, x1: float, y: float, z0: float, z1: float, h: float, top: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Parts.ZINC * 0.42)
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z0))
	k.block(Vector3(x0, y - h, z0), Vector3(x1, y, z1), Kit.M.GALV, {"tint": tint, "r": 0.6, "b": Vector4(0.30, 0.0, 0.0, 0.0), "takes": true})
	k.block(Vector3(x0 + 1.0, y - h - 0.8, z0 + 1.0), Vector3(x1 - 1.0, y - h + 0.2, z1 - 1.0), Kit.M.PLAIN, DULL)
	var x: float = x0 + d.randf_range(8.0, 30.0)
	while x < x1 - 6.0:
		for e in [[z1, z1 + 1.8], [z0 - 1.8, z0]]:
			k.block(Vector3(x - 1.3, y - h - 1.6, float(e[0])), Vector3(x + 1.3, y + 1.6, float(e[1])), Kit.M.GALV, {"tint": tint * 0.8, "r": 0.3, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
		k.block(Vector3(x - 1.3, y, z0 - 1.8), Vector3(x + 1.3, y + 1.8, z1 + 1.8), Kit.M.GALV, {"tint": tint * 0.8, "r": 0.3, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
		bar(Vector3(x + 9.0, y + 2.6, z0 - 4.0), Vector3(x + 9.0, y + 2.6, z1 + 4.0), 1.2, 1.0, DEEP)
		for z in [z0 - 3.4, z1 + 3.4]:
			dull(Vector3(x + 9.0, top, float(z)), Vector3(x + 9.0, y + 3.0, float(z)), 0.8)
		x += d.randf_range(58.0, 92.0)
	for i in int((x1 - x0) / 70.0):      # 판이 울지 않게 눌러 접은 엑스 자
		var cx: float = x0 + 35.0 + 70.0 * float(i)
		for s in [-1.0, 1.0]:
			bar(Vector3(cx - 24.0, y - h * 0.5 - h * 0.36 * float(s), z1), Vector3(cx + 24.0, y - h * 0.5 + h * 0.36 * float(s), z1), 0.5, 0.35, tint, Kit.M.GALV, {"b": Vector4(0.3, 0.0, 0.0, 0.0)})
	settle(was)

# 천장에서 봉으로 매단 점검 발판. y 는 윗면, top 은 봉이 박힌 천장의 y 다. 봉은 발판 밑을 가로지르는 받침대의 양 끝을 든다.
func hung_deck(x0: float, x1: float, y: float, top: float, z0: float = -46.0, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	grating(x0, x1, y, z0, z1 - 1.0)
	p.plate(Vector3(x0, y, z1 - 2.6), Vector3(x1, y + 6.4, z1 - 1.0), DARK, 0.6)
	p.plate(Vector3(x0, y, z0), Vector3(x1, y + 6.4, z0 + 1.6), DEEP, 0.6)
	lip(x0, x1, y, 3.6, z1)
	var d: RandomNumberGenerator = dice(Vector3(x0, y, top))
	var n: int = maxi(2, int(ceil((x1 - x0 - 36.0) / 96.0)) + 1)
	for i in n:
		var x: float = lerpf(x0 + 18.0, x1 - 18.0, float(i) / float(n - 1)) + (d.randf_range(-8.0, 8.0) if i > 0 and i < n - 1 else 0.0)
		k.bar(Kit.S.CHANNEL, Vector3(x, y + 9.0, z0 - 3.0), Vector3(x, y + 9.0, z1 - 3.0), 2.4, 1.6, Kit.M.PAINT, {"tint": DEEP, "a": Vector4(0.8, 0.0, 0.0, 0.0)})
		for z in [z0 - 1.4, z1 - 4.8]:
			dull(Vector3(x, top, float(z)), Vector3(x, y + 11.6, float(z)), 0.95)
			post(x, y + 10.4, y + 13.0, float(z), 1.7, DEEP)
			p.plate(Vector3(x - 3.6, top, float(z) - 3.6), Vector3(x + 3.6, top + 1.4, float(z) + 3.6), DEEP, 0.6)
	if float(o.get("rail", 33.0)) > 0.0:
		p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 2.0, float(o.get("rail", 33.0)), 54.0, Color(0.028, 0.028, 0.029), 1.2, true)
	settle(was)

# 나선 경사로. 가운데가 비어 있고 바깥 기둥들이 판을 받친다. x 는 가운데, y0 은 꼭대기, y1 은 바닥이다.
# o: r(바깥 반지름 186), inner(66), pitch(한 바퀴에 오르는 높이 104), turn(시작하는 각도), tint
func ramp(x: float, y0: float, y1: float, z: float, o: Dictionary = {}) -> void:
	var r: float = float(o.get("r", 186.0))
	var tint: Color = o.get("tint", Parts.CONC_DARK)
	# 앞뒤로 r 의 두 배나 되는 뼈대다. 난간벽은 안팎과 앞뒤로 나눠 제 곡면에, 바닥판은 네 토막으로 나눠 제 깊이에 담는다. 그래야 비켜설 때 앞줄 사이로 뒷줄이 미끄러져 보인다
	var inner: float = float(o.get("inner", 66.0))
	var pitch: float = float(o.get("pitch", 104.0))
	var h: float = (y1 - y0) * 0.5 + pitch * float(o.get("turn", 0.0)) / 720.0      # 반 바퀴를 자르는 면이 돌지 않도록, 돌린 만큼을 높이로 바꿔 적는다
	var skin: Dictionary = {"tint": tint, "a": Vector4(inner, pitch, 4.4, 25.0), "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.8, "takes": true}
	for e in [[10, r, false], [6, inner + 2.4, false], [5, inner + 4.8, true], [9, r, true]]:
		k.ring(x, z, float(e[1]), y0 - 40.0, y1 + 60.0, bool(e[2]))
		skin["r"] = float(e[0])
		k.put(Kit.S.HELIX, Vector3(x, y1 - h, z), Vector3(r, h, r), Kit.M.CONCRETE, skin.duplicate())
		k.unfold()
	for i in 4:
		k.card(z + float([-0.49 * r, -inner - 4.0, inner + 4.0, 0.49 * r][i]))      # 토막의 가운데가 아니라 이웃한 벽과 차례가 엇갈리지 않는 끝
		skin["r"] = 16.0 + 32.0 * float(i)
		k.put(Kit.S.HELIX, Vector3(x, y1 - h, z), Vector3(r, h, r), Kit.M.CONCRETE, skin.duplicate())
		k.uncard()
	for i in 7:
		var a: float = TAU * (float(i) + 0.33) / 7.0
		var at := Vector3(x + sin(a) * (r - 13.0), y0, z + cos(a) * (r - 13.0))
		k.card(at.z + 8.0)
		post(at.x, y0, y1, at.z, 8.0, tint * 0.8, Kit.M.CONCRETE, {"b": Vector4(0.0, 0.0, 0.8, 0.6), "wear": 0.7})
		k.uncard()
