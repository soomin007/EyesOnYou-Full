extends "res://tools/bake/parts/Cool.gd"

# 막 2(물류 창고)의 부품. 하역 도크의 문과 트레일러, 지게차, 붙박이 굴림대와 활송대, 팔레트 랙, 스태커 크레인이다.
#     var h: RefCounted = Store.new(kit)
#
# 치수의 근거(1 m 는 32px): 도크 바닥은 마당보다 1.2 m 높아서 트레일러의 짐칸 바닥과 높이가 같다. 도크 문은 위로 곧게 올라가므로 레일이 문 높이의
# 두 배까지 벽을 타고 오른다. 랙의 한 칸은 2.7~3 m 이고 깔판 둘이 들어간다. 스태커 크레인은 바닥의 레일 하나 위를 구르고 꼭대기는 천장의 레일이 잡아 준다.
#
# 붙박이 운반대는 모두 굴림대나 강판 활송대이고, 짐이 있어도 멈춰 있다. 벨트와 노란 화살표는 게임의 컨베이어에만 있다.

const BEAM: Color = Color(0.112, 0.076, 0.056)         # 랙의 가로 빔. 바랜 녹막이 칠
const POST: Color = Color(0.082, 0.100, 0.094)         # 랙의 기둥
const DOCK: Color = Color(0.205, 0.226, 0.212)         # 도크의 문짝과 트레일러의 겉
const PLANK: Color = Color(0.205, 0.165, 0.118)        # 짐칸 바닥의 널
const LORRY: Color = Color(0.092, 0.118, 0.110)        # 지게차의 칠

# ── 하역 도크 ──────────────────────────────────────────────

# 도크의 문 한 칸. 문짝은 두 레일을 타고 곧게 위로 올라가고, 맨 위의 축에 감긴 용수철이 문의 무게를 던다.
# x 는 문의 가운데, foot 은 도크 바닥, z 는 벽의 앞면, w 와 h 는 벽에 뚫은 크기, up 은 문이 올라간 정도(0 닫힘, 1 열림)다. 벽에 뚫을 네모를 돌려준다.
func dock_door(x: float, foot: float, z: float, w: float, h: float, up: float, o: Dictionary = {}) -> Rect2:
	var was: int = k._p.size()
	var a: float = x - w * 0.5
	var b: float = x + w * 0.5
	var head: float = foot - h * 2.0 - 20.0
	var iron: Color = MACHINE * 1.35
	for e in [[a - 8.0, a], [b, b + 8.0]]:
		p.plate(Vector3(float(e[0]), foot - h - 8.0, z), Vector3(float(e[1]), foot - SOLE, z + 3.0), iron, 0.5)
	p.plate(Vector3(a - 8.0, foot - h - 8.0, z), Vector3(b + 8.0, foot - h, z + 3.2), iron * 0.9, 0.5, 1.0)
	k.card(z + 12.0)
	for s in [-1.0, 1.0]:
		var rx: float = x + (w * 0.5 + 4.6) * float(s)
		p.plate(Vector3(rx - 2.4, head - 5.0, z + 5.0), Vector3(rx + 2.4, foot - 3.0, z + 11.4), iron * 0.8, 0.45)
		var y: float = foot - 26.0
		while y > head + 20.0:
			p.plate(Vector3(rx - 5.0, y - 2.0, z), Vector3(rx + 5.0, y + 2.0, z + 6.0), iron, 0.5)
			y -= 58.0
		p.plate(Vector3(rx - 6.0, head - 9.0, z), Vector3(rx + 6.0, head + 9.0, z + 5.0), iron, 0.5)
		rod(Vector3(rx - 5.0 * float(s) - 4.0, head, z + 10.0), Vector3(rx - 5.0 * float(s) + 4.0, head, z + 10.0), 6.4, Parts.BARE * 0.34, Kit.M.GALV)      # 줄을 감는 북
		k.put(Kit.S.COIL, Vector3(x + w * 0.21 * float(s), head, z + 10.0), Vector3(w * 0.155, 5.0, 5.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.8, "wear": 0.4, "a": Vector4(2.8, 0.95, 0.0, 0.0)})
	rod(Vector3(a - 8.0, head, z + 10.0), Vector3(b + 8.0, head, z + 10.0), 1.6, Parts.BARE * 0.45, Kit.M.GALV)
	p.plate(Vector3(x - 4.0, head - 10.0, z), Vector3(x + 4.0, head + 10.0, z + 9.0), iron, 0.5)
	# 문짝. 다섯 장이 경첩으로 이어져 있고 셋째 장에 작은 창이 둘 있다
	var low: float = foot - h * up
	var tint: Color = o.get("tint", DOCK * 0.62)
	k.put(Kit.S.PLATES, Vector3(x, low - h * 0.5, z + 8.4), Vector3(w * 0.5 + 1.4, h * 0.5, 1.8), Kit.M.PAINT, {"tint": tint, "wear": 0.5, "r": 0.8, "a": Vector4(h / 5.0, 0.5, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.4), "takes": true})
	for s in [-1.0, 1.0]:
		k.block(Vector3(x + 26.0 * float(s) - 9.0, low - h * 0.5 - 6.0, z + 9.6), Vector3(x + 26.0 * float(s) + 9.0, low - h * 0.5 + 5.0, z + 10.8), Kit.M.PLAIN, {"tint": Color(0.012, 0.014, 0.014), "takes": false})
		dull(Vector3(x + (w * 0.5 - 1.0) * float(s), head + 5.0, z + 11.0), Vector3(x + (w * 0.5 - 1.0) * float(s), low - 4.0, z + 11.0), 0.6)
	k.block(Vector3(a - 1.0, low - 3.0, z + 6.0), Vector3(b + 1.0, low + 1.6 if up > 0.05 else low - SOLE, z + 10.8), Kit.M.RUBBER, {"tint": Parts.BLACK})
	p.plate(Vector3(x - 9.0, low - 16.0, z + 10.0), Vector3(x + 9.0, low - 13.4, z + 11.8), Parts.BARE * 0.3, 0.4)
	k.uncard()
	settle(was)
	return Rect2(a, foot - h, w, h)

# 트레일러와 벽 사이를 막는 고무 방석. 벽에 뚫은 구멍(w x h)과 짐칸(iw x ih) 사이의 틈을 메운다. 안쪽 모서리의 흰 줄은 후진하는 운전수가 보고 맞추는 금이다.
func dock_seal(x: float, foot: float, z: float, w: float, h: float, iw: float, ih: float, thick: float = 44.0) -> void:
	var skin_: Dictionary = {"tint": Color(0.030, 0.031, 0.031), "r": 2.0, "takes": true}
	for e in [[x - w * 0.5, x - iw * 0.5, "r"], [x + iw * 0.5, x + w * 0.5, "l"]]:
		k.solid(Vector3(float(e[0]), foot - h, z - thick), Vector3(float(e[1]), foot - SOLE, z - 1.0), Kit.M.RUBBER, skin_, {"sides": str(e[2])})
	k.block(Vector3(x - iw * 0.5, foot - h, z - thick), Vector3(x + iw * 0.5, foot - ih, z - 1.0), Kit.M.RUBBER, skin_)
	for s in [-1.0, 1.0]:
		k.mark(Kit.K.STRIPE, Vector3(x + (iw * 0.5 + 4.0) * float(s), foot - ih * 0.5, z - 1.0), Vector2(1.7, ih * 0.44), Kit.F.WALL, Color(0.34, 0.34, 0.31), 0.6)

# 도크와 짐칸 사이에 걸치는 강판. 바닥(of)의 구덩이에 앉아 있고, 앞의 혀가 짐칸 바닥에 얹힌다. on 이 거짓이면 혀를 접어 둔 것이다.
func leveler(of: int, x: float, foot: float, z: float, on: bool, half: float = 34.0) -> void:
	k.reopen(of)
	k.block(Vector3(x - half - 2.4, foot - 0.3, z - 3.0), Vector3(x + half + 2.4, foot + 2.0, z + 82.0), Kit.M.PLAIN, Parts.DULL)
	k.block(Vector3(x - half, foot - 0.8, z - 2.0), Vector3(x + half, foot + 2.0, z + 79.0), Kit.M.PAINT, {"tint": MACHINE * 1.7, "wear": 0.55, "r": 0.3, "b": Vector4(0.5, 0.0, 0.0, 0.7), "takes": true})
	if on:
		k.block(Vector3(x - half + 4.0, foot - 1.5, z - 56.0), Vector3(x + half - 4.0, foot + 1.0, z - 1.0), Kit.M.PAINT, {"tint": MACHINE * 1.5, "wear": 0.7, "r": 0.3, "b": Vector4(0.5, 0.0, 0.0, 0.5)})
	k.close()

# 꽁무니를 댄 트레일러의 짐칸. x 는 가운데, foot 은 짐칸 바닥, z 는 짐칸의 뒤 끝, w 와 h 는 속의 크기, long 은 깊이다. 옆벽의 띠와 살이 한 점으로 모여 깊이가 보인다.
# o: tint(옆벽), group, power(지붕의 등), lamps(등의 수 2)
func trailer_bay(x: float, foot: float, z: float, w: float, h: float, long_: float, o: Dictionary = {}) -> void:
	var a: float = x - w * 0.5
	var b: float = x + w * 0.5
	var far: float = z - long_
	var d: RandomNumberGenerator = dice(Vector3(x, foot, z))
	var skin_: Color = o.get("tint", Color(0.250, 0.262, 0.252))
	# 바닥. 널이 길이를 따라 깔렸고, 짐을 싣는 문턱에는 강판을 댔다
	k.mass(Vector3(a, foot, far), Vector3(b, foot + 5.0, z), {"sides": "t"})
	for i in 8:
		var x0: float = a + w * float(i) / 8.0
		k.block(Vector3(x0 + 0.4, foot, far), Vector3(x0 + w / 8.0 - 0.4, foot + 4.0, z - 13.0), Kit.M.WOOD, {"tint": PLANK * d.randf_range(0.80, 1.12), "r": 0.3, "seed": 40 + i})
	k.block(Vector3(a, foot + 1.0, far), Vector3(b, foot + 5.0, z), Kit.M.PLAIN, {"tint": Color(0.02, 0.02, 0.02), "takes": false})
	k.block(Vector3(a, foot - 0.3, z - 13.0), Vector3(b, foot + 5.0, z), Kit.M.PAINT, {"tint": Parts.BARE * 0.36, "wear": 0.6, "r": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.4)})
	k.close()
	# 옆벽. 세로 살과, 짐을 묶는 띠쇠 두 줄과, 발에 차인 아랫단
	for s in [-1.0, 1.0]:
		var inn: float = x + w * 0.5 * float(s)
		var out_: float = inn + 4.0 * float(s)
		k.mass(Vector3(minf(inn, out_), foot - h, far), Vector3(maxf(inn, out_), foot, z), {"sides": "r" if float(s) < 0.0 else "l"})
		k.block(Vector3(minf(inn, out_), foot - h, far), Vector3(maxf(inn, out_), foot, z), Kit.M.PLAIN, {"tint": skin_, "b": Vector4(0.35, 0.0, 0.0, 0.0), "takes": true, "seed": 61})
		var q: float = z - 16.0
		while q > far + 8.0:
			k.block(Vector3(inn - 1.2, foot - h, q - 1.5), Vector3(inn + 1.2, foot - 13.0, q + 1.5), Kit.M.PLAIN, {"tint": skin_ * 0.72, "b": Vector4(0.35, 0.0, 0.0, 0.0), "takes": false})
			q -= 25.6
		for y in [0.40, 0.70]:
			k.block(Vector3(inn - 1.8, foot - h * float(y) - 2.2, far), Vector3(inn + 1.8, foot - h * float(y) + 2.2, z), Kit.M.PLAIN, {"tint": skin_ * 0.42, "b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": false})
		k.block(Vector3(inn - 1.6, foot - 13.0, far), Vector3(inn + 1.6, foot, z), Kit.M.PLAIN, {"tint": skin_ * 0.50, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true, "seed": 62})
		k.close()
	k.block(Vector3(a - 4.0, foot - h, far - 4.0), Vector3(b + 4.0, foot + 4.0, far), Kit.M.PLAIN, {"tint": skin_ * 0.8, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true, "seed": 63})
	k.block(Vector3(a - 4.0, foot - h - 5.0, far), Vector3(b + 4.0, foot - h, z - 0.5), Kit.M.PLAIN, {"tint": skin_ * 0.6, "takes": false})
	# 지붕에 단 등. 문의 윗틀에 가려 유리는 보이지 않는다
	var power: float = float(o.get("power", 0.0))
	var n: int = int(o.get("lamps", 2))
	for i in n:
		if power > 0.0:
			k.rect_light(Vector3(x, foot - h + 2.0, z - long_ * (float(i) + 0.42) / float(n)), Vector3(5.0, 0.0, 0.0), Vector3(0.0, 0.0, 34.0), Vector3(0.0, 1.0, 0.0), WHITE, power * (1.0 if i == 0 else 0.62), 62.0, 88.0, int(o.get("group", 1)))

# 닫힌 채 도크에 물린 트레일러의 뒷문. 문짝 둘에 잠금 봉이 두 개씩 서고, 봉의 끝이 위아래의 걸쇠에 물린다. z 는 문짝의 앞면이다.
func trailer_rear(x: float, foot: float, z: float, w: float, h: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", DOCK * 0.94)
	var a: float = x - w * 0.5
	var b: float = x + w * 0.5
	k.card(z)
	p.plate(Vector3(a, foot - h, z - 8.0), Vector3(b, foot + 3.0, z - 2.4), MACHINE * 1.3, 0.6)
	for s in [-1.0, 1.0]:
		k.block(Vector3(minf(x + 0.9 * float(s), x + (w * 0.5 - 3.4) * float(s)), foot - h + 4.0, z - 2.4), Vector3(maxf(x + 0.9 * float(s), x + (w * 0.5 - 3.4) * float(s)), foot - 2.0, z), Kit.M.PAINT,
			{"tint": tint, "wear": 0.42, "r": 0.6, "b": Vector4(0.8, 0.0, 0.0, 0.0), "takes": true, "seed": 71})
		for y in [0.10, 0.36, 0.64, 0.90]:      # 바깥쪽의 경첩
			p.plate(Vector3(x + (w * 0.5 - 1.0) * float(s) - 5.0, foot - h * float(y) - 2.2, z - 1.0), Vector3(x + (w * 0.5 - 1.0) * float(s) + 5.0, foot - h * float(y) + 2.2, z + 1.4), MACHINE * 1.7, 0.5)
		for e in [0.17, 0.36]:
			var rx: float = x + w * float(e) * float(s)
			rod(Vector3(rx, foot - h + 3.0, z + 2.6), Vector3(rx, foot - 0.6, z + 2.6), 1.25, ZINC_D, Kit.M.GALV)
			for y in [0.03, 0.30, 0.55, 0.80, 0.965]:
				p.plate(Vector3(rx - 3.6, foot - h * float(y) - 1.8, z), Vector3(rx + 3.6, foot - h * float(y) + 1.8, z + 4.0), ZINC_D * 0.8, 0.5)
			var hy: float = foot - h * (0.36 if float(e) < 0.2 else 0.42)      # 손잡이는 눕혀서 걸쇠에 걸고 봉인을 꿴다
			bar(Vector3(rx, hy, z + 4.2), Vector3(rx + 13.0 * float(s), hy + 1.0, z + 4.2), 1.3, 0.8, ZINC_D, Kit.M.GALV)
			p.plate(Vector3(rx + 11.0 * float(s) - 2.4, hy - 3.0, z), Vector3(rx + 11.0 * float(s) + 2.4, hy + 4.0, z + 3.4), MACHINE * 1.6, 0.5)
	k.block(Vector3(x - 1.1, foot - h + 4.0, z - 1.0), Vector3(x + 1.1, foot - 2.0, z + 0.9), Kit.M.RUBBER, {"tint": Parts.BLACK})
	k.uncard()
	settle(was)

const ZINC_D: Color = Color(0.250, 0.258, 0.254)      # 오래된 도금

# 도크의 작업등. 벽에서 나온 팔이 두 마디로 꺾여 짐칸 속을 비춘다. root 는 팔이 붙은 벽, head 는 등, aim 은 비추는 데다. power 가 0 이면 꺼진 등이다.
func dock_lamp(root: Vector3, head: Vector3, aim: Vector3, power: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var way: Vector3 = (aim - head).normalized()
	var q := Quaternion(Vector3.UP, way)
	var elbow := Vector3(lerpf(root.x, head.x, 0.30), root.y, lerpf(root.z, head.z, 0.86))
	p.plate(root + Vector3(-5.0, -9.0, 0.0), root + Vector3(5.0, 9.0, 2.6), MACHINE * 1.5, 0.5)
	rod(root + Vector3(0.0, 0.0, 2.0), elbow, 1.5, MACHINE * 1.6)
	post(elbow.x, elbow.y - 4.0, elbow.y + 4.0, elbow.z, 2.4, MACHINE * 1.6)
	rod(elbow, head - way * 12.0, 1.3, MACHINE * 1.6)
	k.card(head.z)
	k.put(Kit.S.CYL, head - way * 5.0, Vector3(9.0, 5.0, 9.0), Kit.M.PAINT, {"quat": q, "tint": MACHINE * 1.3, "wear": 0.4, "r": 1.6, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, head - way * 12.0, Vector3(5.6, 3.2, 5.6), Kit.M.PAINT, {"quat": q, "tint": MACHINE * 1.1, "wear": 0.4, "r": 1.0})
	if power > 0.0:
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.put(Kit.S.CYL, head + way * 0.6, Vector3(7.6, 0.6, 7.6), Kit.M.LAMP, {"quat": q, "tint": TUBE, "b": Vector4(float(o.get("shine", 6.0)), 0.0, 0.0, 0.0)})
		k.kind = keep
		var u: Vector3 = way.cross(Vector3.UP).normalized() * 6.0
		k.rect_light(head + way * 1.8, u, way.cross(u.normalized()) * 6.0, way, WHITE, power, float(o.get("inner", 16.0)), float(o.get("outer", 34.0)), int(o.get("group", 1)))
	k.uncard()
	settle(was)

# 벽에 달아 문 앞을 비추는 긴 형광등. 벽에서 나온 두 팔이 갓을 들고, 전선관이 feed 만큼 위로 올라가 벽으로 들어간다. at 은 관의 가운데, z 는 벽면이다.
func wall_tube(at: Vector3, half: float, z: float, power: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	for s in [-1.0, 1.0]:
		bar(Vector3(at.x + half * 0.62 * float(s), at.y - 7.0, z), Vector3(at.x + half * 0.62 * float(s), at.y - 7.0, at.z), 1.6, 1.4, MACHINE * 1.3)
	settle(was)
	p.conduit(Vector3(at.x + half * 0.62, at.y - 8.0, z + 1.8), Vector3(at.x + half * 0.62, at.y - 8.0 - float(o.get("feed", 60.0)), z + 1.8), 1.4)
	batten(at, half, power, o.get("way", Vector3(0.0, 0.93, -0.36)), at.y - 8.0, o)

# ── 지게차 ─────────────────────────────────────────────────

# 옆에서 본 지게차. x 는 가운데, foot 은 바닥, z 는 가운데의 깊이, dir 은 앞(포크)이 향하는 쪽이다. 어두운 데 세워 두면 돛대와 지붕의 윤곽으로 읽힌다.
# o: tint, lift(포크가 들린 높이 4)
func forklift(x: float, foot: float, z: float, dir: float = 1.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", LORRY)
	var lift: float = float(o.get("lift", 4.0))
	var near: float = z + 17.0
	var far: float = z - 17.0
	var iron: Color = MACHINE * 0.8
	var opt: Dictionary = {"tint": tint, "wear": 0.35, "r": 2.4, "b": Vector4(0.7, 0.0, 0.0, 0.4), "takes": true}
	var box: Callable = func(u0: float, u1: float, y0: float, y1: float, z0: float, z1: float, m: int, how: Dictionary) -> void:
		k.block(Vector3(minf(x + dir * u0, x + dir * u1), foot - y1, z0), Vector3(maxf(x + dir * u0, x + dir * u1), foot - y0, z1), m, how)
	# 뒤의 무게추와 엔진 덮개와 앞의 발판
	box.call(-39.0, -20.0, 9.0, 37.0, far, near, Kit.M.PAINT, opt)
	box.call(-22.0, 4.0, 7.0, 35.0, far + 1.0, near - 1.0, Kit.M.PAINT, opt)
	box.call(3.0, 27.0, 7.0, 16.0, far + 1.0, near - 1.0, Kit.M.PAINT, opt)
	box.call(17.0, 26.0, 15.0, 39.0, far + 3.0, near - 3.0, Kit.M.PAINT, opt)
	# 앉는 자리와 등받이와 운전대
	box.call(-17.0, -1.0, 35.0, 40.0, z - 10.0, z + 10.0, Kit.M.PLAIN, {"tint": Color(0.018, 0.018, 0.019), "r": 1.6})
	box.call(-20.0, -15.0, 38.0, 55.0, z - 9.0, z + 9.0, Kit.M.PLAIN, {"tint": Color(0.018, 0.018, 0.019), "r": 1.6})
	rod(Vector3(x + dir * 19.0, foot - 38.0, z), Vector3(x + dir * 12.0, foot - 48.0, z), 1.0, iron)
	k.put(Kit.S.TUBE, Vector3(x + dir * 11.6, foot - 48.6, z), Vector3(5.4, 0.7, 5.4), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 36.0 * dir), "tint": Color(0.02, 0.02, 0.02), "a": Vector4(1.2, 0.0, 0.0, 0.0)})
	# 머리 위를 지키는 지붕
	for e in [[23.0, 38.0, 14.0, 68.0], [-24.0, 36.0, -18.0, 68.0]]:
		for q in [far + 3.0, near - 3.0]:
			bar(Vector3(x + dir * float(e[0]), foot - float(e[1]), float(q)), Vector3(x + dir * float(e[2]), foot - float(e[3]), float(q)), 1.6, 1.6, iron)
	k.block(Vector3(x - 21.0, foot - 70.0, far + 1.0), Vector3(x + 21.0, foot - 67.0, near - 1.0), Kit.M.PLAIN, Parts.DULL)
	# 돛대. 바깥 틀 속에서 안쪽 틀이 오르내리고, 사슬이 포크를 끈다
	for q in [far + 5.0, near - 5.0]:
		box.call(28.0, 33.0, 2.0, 74.0, float(q) - 1.6, float(q) + 1.6, Kit.M.PAINT, {"tint": iron, "wear": 0.4, "r": 0.4})
		box.call(33.0, 36.0, 4.0 + lift, 70.0, float(q) - 1.4, float(q) + 1.4, Kit.M.PAINT, {"tint": iron * 1.5, "wear": 0.5, "r": 0.4})
		box.call(39.0, 76.0, lift, lift + 2.4, float(q) - 4.0, float(q) + 1.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.28, "r": 0.4})
		box.call(38.0, 40.6, lift, lift + 27.0, float(q) - 4.0, float(q) + 1.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.24, "r": 0.4})
	for y in [10.0, 40.0, 72.0]:
		box.call(28.0, 32.0, float(y), float(y) + 3.0, far + 5.0, near - 5.0, Kit.M.PAINT, {"tint": iron, "wear": 0.4})
	for y in [lift + 6.0, lift + 20.0, lift + 40.0]:      # 포크를 거는 틀과 짐 받침
		box.call(36.0, 38.4, float(y), float(y) + 3.0, far + 2.0, near - 2.0, Kit.M.PAINT, {"tint": iron * 1.3, "wear": 0.5})
	rod(Vector3(x + dir * 30.0, foot - 6.0, z), Vector3(x + dir * 30.0, foot - 66.0, z), 2.2, iron * 1.2)
	# 바퀴. 앞이 크고 뒤가 작다
	for e in [[20.0, 10.4], [-24.0, 8.4]]:
		for q in [far + 3.4, near + 0.6]:
			disc(Vector3(x + dir * float(e[0]), foot - float(e[1]) - SOLE, float(q)), float(e[1]), 4.6, Kit.M.RUBBER, {"tint": Parts.BLACK, "r": 1.4})
			disc(Vector3(x + dir * float(e[0]), foot - float(e[1]) - SOLE, float(q) + 1.0), float(e[1]) * 0.55, 4.8, Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.6})
	settle(was)

# ── 붙박이 운반대 ──────────────────────────────────────────

# 옆으로 뻗은 붙박이 굴림대. y 는 굴림대의 윗면이고 z0 과 z1 은 앞뒤 끝이다. 벨트가 없어 굴림대 사이가 빈다.
# o: legs(다리의 x 들), foot(다리가 닿는 바닥), hang(매단 봉의 x 들), top(봉이 박힌 천장), tint, pitch(굴림대의 간격 9.6), high(틀의 높이 9), pins(앞 틀에 굴림대 축의 머리를 보일지)
func rollers(x0: float, x1: float, y: float, z0: float, z1: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", MACHINE * 1.3)
	var pitch: float = float(o.get("pitch", 9.6))
	var high: float = float(o.get("high", 9.0))
	_open(Vector3(x0, y - 1.6, z0), Vector3(x1, y + high, z1), {"sides": "ltr", "tol": 4.0})
	k.block(Vector3(x0, y + 4.6, z0 + 2.0), Vector3(x1, y + 6.4, z1 - 2.0), Kit.M.PLAIN, Parts.DULL)
	for z in [z0, z1 - 2.6]:
		p.plate(Vector3(x0, y - 1.6, float(z)), Vector3(x1, y + high, float(z) + 2.6), tint, 0.5, 0.8)
	var x: float = x0 + pitch * 0.5
	while x < x1 - 2.0:
		rod(Vector3(x, y + 1.9, z0 + 2.0), Vector3(x, y + 1.9, z1 - 2.0), 1.9, Parts.BARE * 0.20, Kit.M.GALV)
		if bool(o.get("pins", false)):
			disc(Vector3(x, y + 1.9, z1 + 0.2), 1.3, 0.5, Kit.M.STEEL, {"tint": Parts.BARE * 0.34, "r": 0.1})
		x += pitch
	_shut()
	for e in o.get("legs", []):
		var lx: float = float(e)
		var foot: float = float(o["foot"])
		for z in [z0 + 1.4, z1 - 1.4]:
			bar(Vector3(lx, y + 8.6, float(z)), Vector3(lx, foot - SOLE, float(z)), 2.0, 1.6, tint * 0.8)
			p.plate(Vector3(lx - 5.0, foot - 2.0, float(z) - 4.0), Vector3(lx + 5.0, foot - SOLE, float(z) + 4.0), tint * 0.8, 0.5)
		bar(Vector3(lx, lerpf(y, foot, 0.62), z0 + 1.4), Vector3(lx, lerpf(y, foot, 0.62), z1 - 1.4), 1.6, 1.4, tint * 0.8)
	for e in o.get("hang", []):
		for z in [z0 - 1.6, z1 + 1.6]:
			dull(Vector3(float(e), float(o["top"]), float(z)), Vector3(float(e), y + 11.0, float(z)), 1.2)
		bar(Vector3(float(e), y + 11.0, z0 - 4.0), Vector3(float(e), y + 11.0, z1 + 4.0), 2.0, 1.8, tint * 0.8)
	settle(was)

# 앞으로 뻗은 붙박이 굴림대. 굴림대가 가로로 눕는다. y 는 굴림대의 윗면이다.
# o: legs(다리의 z 들), foot, tint, pitch, stop(앞 끝에 짐을 세우는 막이판. true)
func rollers_out(x0: float, x1: float, y: float, z0: float, z1: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", MACHINE * 1.3)
	var pitch: float = float(o.get("pitch", 9.6))
	_open(Vector3(x0, y - 1.6, z0), Vector3(x1, y + 9.0, z1), {"sides": "ltr", "tol": 4.0})
	k.block(Vector3(x0 + 2.0, y + 4.6, z0), Vector3(x1 - 2.0, y + 6.4, z1), Kit.M.PLAIN, Parts.DULL)
	for x in [x0, x1 - 2.6]:
		p.plate(Vector3(float(x), y - 1.6, z0), Vector3(float(x) + 2.6, y + 9.0, z1), tint, 0.5, 0.8)
	var z: float = z1 - pitch * 0.5
	while z > z0 + 2.0:
		rod(Vector3(x0 + 2.0, y + 1.9, z), Vector3(x1 - 2.0, y + 1.9, z), 1.9, Parts.BARE * 0.20, Kit.M.GALV)
		z -= pitch
	_shut()
	if bool(o.get("stop", true)):
		p.plate(Vector3(x0, y - 9.0, z1 - 1.0), Vector3(x1, y + 9.0, z1 + 1.2), tint * 1.1, 0.6)
	for e in o.get("legs", []):
		for x in [x0 + 1.4, x1 - 1.4]:
			bar(Vector3(float(x), y + 8.6, float(e)), Vector3(float(x), float(o["foot"]) - SOLE, float(e)), 1.8, 1.8, tint * 0.8)
			p.plate(Vector3(float(x) - 4.0, float(o["foot"]) - 2.0, float(e) - 4.0), Vector3(float(x) + 4.0, float(o["foot"]) - SOLE, float(e) + 4.0), tint * 0.8, 0.5)
		bar(Vector3(x0 + 1.4, lerpf(y, float(o["foot"]), 0.6), float(e)), Vector3(x1 - 1.4, lerpf(y, float(o["foot"]), 0.6), float(e)), 1.4, 1.4, tint * 0.8)
	settle(was)

# 활송대. 위의 분류선에서 떨어진 짐이 미끄러져 내려오는 강판 미끄럼대다. 위 끝은 (y0, z0), 아래 끝은 (y1, z1), x 는 가운데, w 는 너비다. 짐이 닿는 가운데가 닳아 번들거린다.
# o: legs(받침이 선 자리의 비율 배열. 0 이 위), foot, tint, high(옆벽의 높이 13), steel(강판의 밝기 0.045. 센 등 밑에서 밝게 칠하면 하얗게 타서 밟는 길로 보인다)
func chute(x: float, w: float, y0: float, z0: float, y1: float, z1: float, o: Dictionary = {}) -> void:
	var a: float = x - w * 0.5
	var b: float = x + w * 0.5
	var tint: Color = o.get("tint", MACHINE * 1.2)
	var high: float = float(o.get("high", 13.0))
	var dark: float = float(o.get("steel", 0.045))
	var turn: float = -rad_to_deg(atan2(y1 - y0, z1 - z0))
	var long_: float = Vector2(y1 - y0, z1 - z0).length()
	var mid := Vector3(x, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	k.slope(a, b, [[y0, z0], [y1, z1]])
	k.put(Kit.S.BOX, mid + Vector3(0.0, 1.2, 0.0), Vector3(w * 0.5, 1.2, long_ * 0.5), Kit.M.PLAIN, {"rot": Vector3(turn, 0.0, 0.0), "tint": Parts.BARE * dark, "b": Vector4(0.62, 0.0, 0.0, 0.0), "takes": false})
	k.put(Kit.S.BOX, mid + Vector3(0.0, 0.5, 0.0), Vector3(w * 0.31, 1.2, long_ * 0.5), Kit.M.PLAIN, {"rot": Vector3(turn, 0.0, 0.0), "tint": Parts.BARE * dark * 1.5, "b": Vector4(0.74, 0.0, 0.0, 0.0), "takes": false})
	var n: int = int(long_ / 120.0)
	for i in n:      # 강판을 이은 자리
		var t: float = (float(i) + 0.7) / float(n)
		k.put(Kit.S.BOX, Vector3(x, lerpf(y0, y1, t) - 0.4, lerpf(z0, z1, t)), Vector3(w * 0.5, 1.0, 1.3), Kit.M.PLAIN, {"rot": Vector3(turn, 0.0, 0.0), "tint": Parts.BARE * dark * 0.5, "b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": false})
	k.unfold()
	for s in [-1.0, 1.0]:
		var sx: float = x + (w * 0.5 + 1.0) * float(s)
		k.fold(Vector2(sx, z1), Vector2(sx, z0), y0 - high - 2.0, y1 + 8.0)
		k.put(Kit.S.BOX, Vector3(sx, mid.y - high * 0.36, mid.z), Vector3(1.2, high * 0.5 + 2.0, long_ * 0.5), Kit.M.PAINT, {"rot": Vector3(turn, 0.0, 0.0), "tint": tint, "wear": 0.42, "r": 0.4, "b": Vector4(0.7, 0.0, 0.0, 0.6)})
		k.unfold()
	var was: int = k._p.size()
	for e in o.get("legs", []):
		var t: float = float(e)
		var ly: float = lerpf(y0, y1, t) + 5.0
		var lz: float = lerpf(z0, z1, t)
		for s in [-1.0, 1.0]:
			bar(Vector3(x + (w * 0.5 - 2.0) * float(s), ly, lz), Vector3(x + (w * 0.5 - 2.0) * float(s), float(o["foot"]) - SOLE, lz), 2.2, 2.2, tint * 0.8)
			p.plate(Vector3(x + (w * 0.5 - 2.0) * float(s) - 5.0, float(o["foot"]) - 2.0, lz - 5.0), Vector3(x + (w * 0.5 - 2.0) * float(s) + 5.0, float(o["foot"]) - SOLE, lz + 5.0), tint * 0.8, 0.5)
		bar(Vector3(a + 2.0, ly + 1.0, lz), Vector3(b - 2.0, ly + 1.0, lz), 2.0, 2.0, tint * 0.8)
		var foot: float = float(o["foot"])
		if foot - ly > 90.0:
			bar(Vector3(a + 2.0, foot - 8.0, lz), Vector3(b - 2.0, lerpf(foot, ly, 0.62), lz), 1.3, 1.3, tint * 0.7)
			bar(Vector3(a + 2.0, lerpf(foot, ly, 0.62), lz), Vector3(b - 2.0, lerpf(foot, ly, 0.62), lz), 1.6, 1.6, tint * 0.7)
	settle(was)

# ── 팔레트 랙 ──────────────────────────────────────────────

# 랙에 얹은 짐 하나. x0~x1, z0~z1 은 놓인 자리, y 는 얹힌 면, h 는 짐의 높이다. kind: 0 비닐로 싼 것, 1 나무 궤짝, 2 드럼통, 3 자루, 4 철망 상자, 5 말아 둔 것, 6 묶은 긴 관, 7 덮개를 씌운 더미
func load_(kind_: int, x0: float, x1: float, y: float, z0: float, z1: float, h: float, d: RandomNumberGenerator, dim: float = 1.0) -> void:
	var w: float = x1 - x0
	var pal: Color = PLANK * 0.62 * dim
	# 깔판
	k.block(Vector3(x0, y - 4.6, z0), Vector3(x1, y - 3.2, z1), Kit.M.WOOD, {"tint": pal, "r": 0.2})
	for t in [0.0, 0.44, 0.88]:
		k.block(Vector3(x0 + w * float(t), y - 3.4, z0 + 1.0), Vector3(x0 + w * (float(t) + 0.12), y, z1 - 0.6), Kit.M.WOOD, {"tint": pal * 0.8, "r": 0.2})
	var top: float = y - 4.6 - h
	match kind_:
		1:
			var wood: Color = Color(0.150, 0.124, 0.094) * d.randf_range(0.75, 1.05) * dim
			k.block(Vector3(x0 + 1.0, top, z0 + 1.0), Vector3(x1 - 1.0, y - 4.6, z1 - 1.4), Kit.M.WOOD, {"tint": wood, "r": 0.4})
			for e in [[x0 + 1.0, x0 + 4.6, top, y - 4.6], [x1 - 4.6, x1 - 1.0, top, y - 4.6], [x0 + 1.0, x1 - 1.0, top, top + 3.2], [x0 + 1.0, x1 - 1.0, y - 7.8, y - 4.6]]:
				k.block(Vector3(float(e[0]), float(e[2]), z1 - 1.8), Vector3(float(e[1]), float(e[3]), z1 - 0.4), Kit.M.WOOD, {"tint": wood * 0.78, "r": 0.2})
		2:
			var n: int = maxi(1, int(w / 17.0))
			var r: float = w / float(n) * 0.5 - 0.5
			var hue: Color = [Color(0.075, 0.088, 0.086), Color(0.096, 0.064, 0.052), Color(0.110, 0.112, 0.104)][d.randi() % 3] * dim
			for i in n:
				var cx: float = x0 + (r + 0.5) * (2.0 * float(i) + 1.0)
				k.put(Kit.S.CYL, Vector3(cx, y - 4.6 - 14.5, z1 - r - 1.0), Vector3(r, 14.5, r), Kit.M.PAINT, {"tint": hue * d.randf_range(0.8, 1.1), "wear": 0.5, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.4)})
				for q in [0.32, 0.68]:
					k.put(Kit.S.CYL, Vector3(cx, y - 4.6 - 29.0 * float(q), z1 - r - 1.0), Vector3(r + 0.6, 0.8, r + 0.6), Kit.M.PAINT, {"tint": hue * 0.8, "wear": 0.5, "r": 0.4})
		3:
			var bag: Color = Color(0.172, 0.166, 0.142) * d.randf_range(0.7, 1.0) * dim
			var rows: int = maxi(2, int(h / 8.0))
			for i in rows:
				var yy: float = y - 4.6 - 8.0 * (float(i) + 0.5)
				var cut: float = 0.5 + 0.06 * (float(i % 2) * 2.0 - 1.0)
				for e in [[x0 + 0.6, x0 + w * cut - 0.5], [x0 + w * cut + 0.5, x1 - 0.6]]:
					k.block(Vector3(float(e[0]) + d.randf_range(0.0, 1.6), yy - 4.4, z0 + 2.0), Vector3(float(e[1]) - d.randf_range(0.0, 1.6), yy + 4.4, z1 - 1.0 - d.randf_range(0.0, 1.6)), Kit.M.PLAIN, {"tint": bag * d.randf_range(0.86, 1.1), "r": 3.6, "b": Vector4(0.12, 0.0, 0.0, 0.0), "takes": false})
		4:
			k.block(Vector3(x0 + 3.0, top + h * 0.34, z0 + 2.0), Vector3(x1 - 3.0, y - 5.0, z1 - 4.0), Kit.M.PLAIN, {"tint": Color(0.050, 0.054, 0.052) * dim, "takes": false})
			for e in [[x0, x0 + 2.0, top, y - 4.6], [x1 - 2.0, x1, top, y - 4.6], [x0, x1, top, top + 2.0], [x0, x1, y - 6.6, y - 4.6], [x0, x1, top + h * 0.5 - 0.8, top + h * 0.5 + 0.8]]:
				k.block(Vector3(float(e[0]), float(e[2]), z1 - 2.6), Vector3(float(e[1]), float(e[3]), z1 - 0.6), Kit.M.GALV, {"tint": Parts.ZINC * 0.30 * dim, "r": 0.3})
			k.put(Kit.S.MESHWIRE, Vector3((x0 + x1) * 0.5, (top + y - 4.6) * 0.5, z1 - 1.8), Vector3(w * 0.5, h * 0.5, 0.6), Kit.M.GALV, {"tint": Parts.ZINC * 0.26 * dim, "a": Vector4(5.2, 0.5, 0.8, 0.0)})
		5:
			var r: float = minf(h, w) * 0.48
			var roll: Color = Color(0.135, 0.128, 0.112) * d.randf_range(0.7, 1.0) * dim
			k.put(Kit.S.CYL, Vector3((x0 + x1) * 0.5, y - 4.6 - r, (z0 + z1) * 0.5), Vector3(r, (z1 - z0) * 0.5 - 1.0, r), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": roll, "r": 1.0, "b": Vector4(0.15, 0.0, 0.0, 0.0), "takes": false})
			k.put(Kit.S.CYL, Vector3((x0 + x1) * 0.5, y - 4.6 - r, z1 - 1.0), Vector3(r * 0.24, 1.0, r * 0.24), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.02, 0.02, 0.02), "takes": false})
		6:
			var r: float = clampf(h * 0.19, 5.0, 8.4)
			var tube_: Color = [Color(0.140, 0.132, 0.112), Color(0.106, 0.114, 0.112), Color(0.090, 0.082, 0.070)][d.randi() % 3] * d.randf_range(0.85, 1.1) * dim
			for e in [[-1.06, 1.0], [1.06, 1.0], [0.0, 2.78]]:
				var at := Vector3((x0 + x1) * 0.5 + d.randf_range(-2.0, 2.0), y - 4.6 - r * float(e[1]), z1 - 3.0 - r * (2.2 - 1.1 * float(e[0])))
				k.put(Kit.S.CYL, at, Vector3(r, w * 0.5 - 3.0, r), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 90.0), "tint": tube_ * d.randf_range(0.86, 1.12), "r": 0.8, "b": Vector4(0.35, 0.0, 0.0, 0.0), "takes": false})
			for q in [0.18, 0.80]:      # 셋을 묶은 띠
				k.block(Vector3(x0 + w * float(q), y - 4.6 - r * 3.9, z1 - 2.4), Vector3(x0 + w * float(q) + 1.6, y - 4.6, z1 - 1.2), Kit.M.PLAIN, {"tint": tube_ * 0.4, "takes": false})
		7:
			var cloth: Color = Color(0.082, 0.092, 0.084) * d.randf_range(0.8, 1.1) * dim
			var a: float = x0 + w * d.randf_range(0.08, 0.40)
			var up: float = d.randf_range(0.34, 0.66)      # 아래 몸의 키
			k.block(Vector3(x0 + 3.0, y - 4.6 - h * up, z0 + 2.0), Vector3(x1 - 3.0, y - 4.6, z1 - 1.6), Kit.M.PLAIN, {"tint": cloth, "r": 4.0, "takes": true, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
			k.block(Vector3(a, top, z0 + 3.0), Vector3(a + w * d.randf_range(0.26, 0.54), y - 4.6 - h * up * 0.7, z1 - 4.0), Kit.M.PLAIN, {"tint": cloth * 0.94, "r": 4.6, "takes": true, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
			for q in [0.30, 0.71]:
				k.block(Vector3(x0 + w * float(q), y - 5.0 - h * up, z1 - 2.2), Vector3(x0 + w * float(q) + 1.4, y - 4.6, z1 - 0.8), Kit.M.PLAIN, {"tint": cloth * 0.45, "takes": false})
		_:
			var film: Color = [Color(0.112, 0.122, 0.118), Color(0.150, 0.146, 0.132), Color(0.086, 0.094, 0.098), Color(0.128, 0.112, 0.092)][d.randi() % 4] * d.randf_range(0.8, 1.1) * dim
			k.block(Vector3(x0 + 0.8, top, z0 + 0.8), Vector3(x1 - 0.8, y - 4.6, z1 - 1.0), Kit.M.PLAIN, {"tint": film, "r": 1.6, "b": Vector4(0.45, 0.0, 0.0, 0.0), "takes": false})
			var seam: float = h * d.randf_range(0.42, 0.60)
			k.block(Vector3(x0 + 1.0, y - 4.6 - seam, z1 - 1.4), Vector3(x1 - 1.0, y - 3.8 - seam, z1 - 0.7), Kit.M.PLAIN, {"tint": film * 0.45, "takes": false})

# 뒤로 길게 뻗은 랙 한 채. 앞에서는 끝 틀이, 옆에서는 빔이 한 점으로 모이는 긴 면이 보인다.
# x0 과 x1 은 두 옆면, z0 은 먼 끝, z1 은 가까운 끝, top 은 기둥의 꼭대기, levels 는 짐이 얹히는 높이(y)들이고 아래에서부터 적는다. sides 는 통로에 접한 면이다.
# full 은 (층, 칸)을 받아 짐이 있을 확률을 돌려준다. 칸은 가까운 끝에서부터 센다.
# o: rows(옆으로 놓인 깔판의 줄 수. 두 줄이면 등을 맞댄 랙이다. 2), bay(한 칸의 길이 92), seed, dim(짐과 칠의 밝기 1), end(가까운 끝의 틀과 짐을 짓는가. true), fine(깔판까지 짓는 z. -900), eye(통로 앞에 선 눈의 x. 적으면 통로에 접한 면만 그 자리에서 본 폭으로 굽는다), tall(짐의 키가 드는 범위 (26, 48)),
# cap(발판에 올라선 눈이 랙의 꼭대기보다 높아지는 자리에서 참으로 적는다. 맨 위의 짐이 랙의 윗면을 채운다)
func rack_deep(x0: float, x1: float, foot: float, top: float, z0: float, z1: float, levels: Array, sides: String, full: Callable, o: Dictionary = {}) -> void:
	var d := RandomNumberGenerator.new()
	d.seed = int(o.get("seed", 3))
	var dim: float = float(o.get("dim", 1.0))
	var n: int = maxi(1, int(roundf((z1 - z0) / float(o.get("bay", 92.0)))))
	var bay: float = (z1 - z0) / float(n)
	var deep: float = minf((x1 - x0) * 0.5 - 3.0, 74.0)
	var steel_: Dictionary = {"tint": POST * dim, "wear": 0.4, "r": 0.3, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	var red: Dictionary = {"tint": BEAM * dim, "wear": 0.4, "r": 0.3, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	var tall: Vector2 = o.get("tall", Vector2(26.0, 48.0))
	var cap: bool = bool(o.get("cap", false))
	var flat: bool = o.has("eye")      # 긴 통로의 옆면은 가까이 온 자리에서 굽는다. 방의 끝에서 구우면 앞 랙에 가려 보이지도 않는 폭까지 담아 그림이 세 배로 커진다
	if flat:
		k.fold(Vector2(x0 if sides == "l" else x1, z1), Vector2(x0 if sides == "l" else x1, z0), top, foot - SOLE, float(o["eye"]), -1.0 if sides == "l" else 1.0)
	else:
		k.mass(Vector3(x0, top, z0), Vector3(x1, foot - SOLE, z1), {"sides": sides + ("t" if cap else ""), "tol": 10.0, "hollow": true})
	for s in sides:
		var left: bool = str(s) == "l"
		var a: float = x0 if left else x1 - 3.0
		var inn: float = x0 + 2.0 if left else x1 - deep
		var out_: float = x0 + deep if left else x1 - 2.0
		# 짐 뒤의 어둠. 짐의 옆면만 얇게 짓고 바로 뒤를 막는다. 짐을 제 깊이대로 지으면 짐 사이로 다음 짐의 앞면이 보여야 하는데, 옆면 그림 한 장에는 그것이 담기지 않는다
		var dark: float = x0 + 9.4 if left else x1 - 9.4
		k.block(Vector3(dark - 0.8, top + (2.0 if cap else 4.0), z0), Vector3(dark + 0.8, foot - SOLE, z1 - 4.0), Kit.M.PLAIN, {"tint": Color(0.022, 0.025, 0.024) * dim, "takes": false})
		for i in n + 1:
			var pz: float = clampf(z1 - bay * float(i), z0 + 1.5, z1 - 1.5)
			k.block(Vector3(a, top, pz - 1.6), Vector3(a + 3.0, foot - SOLE, pz + 1.6), Kit.M.PAINT, steel_)
		for j in levels.size():
			var y: float = float(levels[j])
			if y < foot - 6.0:
				k.block(Vector3(a - (0.8 if left else 0.0), y, z0), Vector3(a + 3.0 + (0.0 if left else 0.8), y + 4.4, z1 - 3.0), Kit.M.PAINT, red)
			var room: float = y - (float(levels[j + 1]) if j + 1 < levels.size() else top - 30.0) - 12.0
			for i in n:
				var far: float = z1 - bay * float(i + 1)
				var fine: bool = far > float(o.get("fine", -900.0))
				for half in 2:
					if d.randf() > float(full.call(j, i)):
						continue
					var g0: float = far + 3.0 + (bay - 4.0) * 0.5 * float(half)
					var h: float = minf(room - 6.0, d.randf_range(tall.x, tall.y))
					if cap and j == levels.size() - 1:
						h = y - 5.0 - top - d.randf_range(1.0, 5.0)
					var lid: bool = cap and j == levels.size() - 1      # 위에서 보이는 맨 윗단만 제 깊이대로 짓는다
					var from: float = inn if lid or left else x1 - 7.6
					var to: float = out_ if lid or not left else x0 + 7.6
					k.block(Vector3(from, y - 5.0 - h, g0 + 1.4), Vector3(to, y - 4.4, g0 + bay * 0.5 - 4.6), Kit.M.PLAIN, {"tint": _goods(d) * dim, "r": 1.4, "b": Vector4(0.25, 0.0, 0.0, 0.0), "takes": false})
					if fine:
						k.block(Vector3(from - 0.4, y - 4.6, g0 + 1.0), Vector3(to + 0.4, y - 0.4, g0 + bay * 0.5 - 4.2), Kit.M.WOOD, {"tint": PLANK * 0.5 * dim, "r": 0.2})
	if flat:
		k.unfold()
	else:
		k.close()
	if bool(o.get("end", true)):
		rack_end(x0, x1, foot, top, z1, levels, full, {"rows": int(o.get("rows", 2)), "seed": int(o.get("seed", 3)) + 50, "dim": dim})

# 짐을 싼 것의 빛깔. 비닐과 천과 종이가 바랜 색이라 서로 비슷하고 어둡다
func _goods(d: RandomNumberGenerator) -> Color:
	return [Color(0.112, 0.122, 0.118), Color(0.150, 0.146, 0.132), Color(0.086, 0.094, 0.098), Color(0.128, 0.112, 0.092), Color(0.140, 0.118, 0.090)][d.randi() % 5] * d.randf_range(0.7, 1.15)

# 랙의 끝 틀. 깔판 한 줄마다 기둥 둘을 엇살로 엮은 틀이 서고, 그 뒤로 첫 칸의 짐이 보인다. 지게차가 들이받는 자리라 밑에 굽은 강판을 댔다.
# o: rows(깔판의 줄 수 2), seed, dim, guard(밑의 강판. true)
func rack_end(x0: float, x1: float, foot: float, top: float, z: float, levels: Array, full: Callable, o: Dictionary = {}) -> void:
	var d := RandomNumberGenerator.new()
	d.seed = int(o.get("seed", 53))
	var dim: float = float(o.get("dim", 1.0))
	var rows: int = int(o.get("rows", 2))
	var w: float = (x1 - x0) / float(rows)
	var steel_: Dictionary = {"tint": POST * 1.15 * dim, "wear": 0.4, "r": 0.3, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	k.card(z)
	for n in rows:
		var a: float = x0 + w * float(n) + (0.0 if n == 0 else 1.2)
		var b: float = x0 + w * float(n + 1) - (0.0 if n == rows - 1 else 1.2)
		for q in [a, b - 3.2]:
			k.block(Vector3(float(q), top, z - 3.0), Vector3(float(q) + 3.2, foot - SOLE, z), Kit.M.PAINT, steel_)
			k.block(Vector3(float(q) - 2.0, foot - 2.0, z - 5.0), Vector3(float(q) + 5.2, foot - SOLE, z + 1.0), Kit.M.PAINT, steel_)
		var y: float = foot - 8.0
		var i: int = n % 2
		while y > top + 20.0:      # 엇살. 한 번은 오른쪽으로, 한 번은 왼쪽으로 오른다
			var up: float = maxf(y - 38.0, top + 4.0)
			var from: float = a + 3.0 if i % 2 == 0 else b - 3.0
			var to: float = b - 3.0 if i % 2 == 0 else a + 3.0
			k.bar(Kit.S.BOX, Vector3(from, y, z - 1.6), Vector3(to, up, z - 1.6), 0.9, 0.7, Kit.M.PAINT, steel_)
			k.block(Vector3(a + 3.0, up - 0.8, z - 2.2), Vector3(b - 3.0, up + 0.8, z - 1.0), Kit.M.PAINT, steel_)
			y = up
			i += 1
	if bool(o.get("guard", true)):
		p.plate(Vector3(x0 - 2.0, foot - 15.0, z), Vector3(x1 + 2.0, foot - SOLE, z + 2.4), MACHINE * 1.1 * dim, 0.7, 1.0)
	k.uncard()
	k.card(z - 9.0)
	# 첫 칸의 짐 뒤. 그 다음 칸의 짐이 어둠 속에 어렴풋이 보인다
	k.block(Vector3(x0 + 0.6, top + 3.0, z - 58.0), Vector3(x1 - 0.6, foot - SOLE, z - 56.0), Kit.M.PLAIN, {"tint": Color(0.020, 0.023, 0.022) * dim, "takes": false})
	for j in levels.size():
		var y: float = float(levels[j])
		var room: float = y - (float(levels[j + 1]) if j + 1 < levels.size() else top - 30.0) - 12.0
		for n in rows:
			var a: float = x0 + w * float(n) + 1.0
			var b: float = a + w - 2.0
			if y < foot - 6.0:      # 앞뒤로 달리는 빔의 끝이 기둥 옆에 보인다
				for q in [a + 0.4, b - 3.6]:
					k.block(Vector3(float(q), y, z - 40.0), Vector3(float(q) + 3.2, y + 4.6, z - 4.0), Kit.M.PAINT, {"tint": BEAM * dim, "wear": 0.4, "r": 0.3, "b": Vector4(0.7, 0.0, 0.0, 0.0)})
			if d.randf() < float(full.call(j, 0)):
				load_([0, 0, 1, 3, 4, 2, 0][d.randi() % 7], a + 1.0, b - 1.0, y - 0.2, z - 46.0, z - 8.0, minf(room - 8.0, d.randf_range(26.0, 46.0)), d, dim)
			elif y > top + 20.0:
				k.block(Vector3(a + 3.0, y - minf(room - 8.0, d.randf_range(24.0, 44.0)), z - 55.8), Vector3(b - 3.0, y - 0.4, z - 50.0), Kit.M.PLAIN, {"tint": _goods(d) * 0.34 * dim, "takes": false, "r": 1.0})
	k.uncard()

# 뒤가 비치는 랙에 놓인 짐 하나. 양옆 면까지 굽는다. 뒤가 어두운 판으로 막힌 랙에서는 옆면이 없어도 그늘로 보이지만, 뒤에 환한 벽이 있으면 종잇장처럼 보인다
func _boxed(kind_: int, x0: float, x1: float, y: float, z0: float, z1: float, h: float, d: RandomNumberGenerator, dim: float) -> void:
	k.uncard()
	k.mass(Vector3(x0, y - 4.6 - h, z0), Vector3(x1, y, z1), {"sides": "lr", "tol": 4.0})
	load_(kind_, x0, x1, y, z0, z1, h, d, dim)
	k.close()
	k.card(z1)

# 옆으로 길게 뻗은 랙 한 줄. 긴 면이 앞을 본다. xs 는 기둥이 선 x 들이고, 가로 빔이 기둥 사이를 건넌다. z 는 앞면이다.
# full 은 (층, 칸)을 받아 짐이 있을 확률을 돌려준다. o: seed, dim, deep(짐칸의 깊이 38), back(뒤를 막는 어두운 판. true), guard(기둥 밑의 강판. true), skip(빔을 뺀 [층, 칸]의 Vector2i 들. 그 밑의 칸에 키 큰 짐이 선다. wide 와 함께 쓴다), wide(한 칸을 다 차지하는 긴 짐이 놓일 확률 0), kinds(얹을 짐의 종류. load_ 참고), tall(짐의 키가 드는 범위 (24, 46)),
# over(뒤를 막는 판을 왼쪽과 오른쪽으로 더 늘이는 길이. 끝 칸을 비스듬히 볼 때 판의 끝과 기둥 사이로 뒤의 빛이 세로로 새는 것을 막는다), boxy(짐의 양옆 면까지 굽는다. 뒤가 비치는 랙에 쓴다. 긴 짐 대신 키 큰 짐이 놓인다)
func rack_run(xs: Array, foot: float, top: float, z: float, levels: Array, full: Callable, o: Dictionary = {}) -> void:
	var d := RandomNumberGenerator.new()
	d.seed = int(o.get("seed", 7))
	var dim: float = float(o.get("dim", 1.0))
	var deep: float = float(o.get("deep", 38.0))
	var x0: float = float(xs[0])
	var x1: float = float(xs[-1])
	var kinds: Array = o.get("kinds", [0, 0, 1, 3, 4, 2, 0, 1])
	var tall: Vector2 = o.get("tall", Vector2(24.0, 46.0))
	var steel_: Dictionary = {"tint": POST * 1.1 * dim, "wear": 0.4, "r": 0.3, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	var red: Dictionary = {"tint": BEAM * dim, "wear": 0.4, "r": 0.3, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	if bool(o.get("back", true)):
		var keep: String = k.zone
		k.zone = str(o.get("dusk", keep))
		var over: Vector2 = o.get("over", Vector2.ZERO)
		k.block(Vector3(x0 - over.x, top + 6.0, z - deep - 8.0), Vector3(x1 + over.y, foot - SOLE, z - deep - 6.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.034, 0.032) * dim, "takes": false})
		k.zone = keep
	var skip: Array = o.get("skip", [])
	var wide: float = float(o.get("wide", 0.0))
	k.card(z - deep)      # 뒤쪽 기둥과 뒤쪽 빔
	for e in xs:
		k.block(Vector3(float(e) - 1.6, top, z - deep - 3.0), Vector3(float(e) + 1.6, foot - SOLE, z - deep), Kit.M.PAINT, {"tint": POST * 0.7 * dim, "wear": 0.4, "r": 0.3})
	for j in levels.size():
		var y: float = float(levels[j])
		if y >= foot - 6.0:
			continue
		var from: float = x0
		for i in xs.size() - 1:      # 빔을 뺀 칸에서 끊는다
			if skip.has(Vector2i(j, i)):
				if float(xs[i]) - from > 1.0:
					k.block(Vector3(from, y, z - deep - 2.0), Vector3(float(xs[i]), y + 4.4, z - deep), Kit.M.PAINT, {"tint": BEAM * 0.7 * dim, "wear": 0.4, "r": 0.3})
				from = float(xs[i + 1])
		if x1 - from > 1.0:
			k.block(Vector3(from, y, z - deep - 2.0), Vector3(x1, y + 4.4, z - deep), Kit.M.PAINT, {"tint": BEAM * 0.7 * dim, "wear": 0.4, "r": 0.3})
	k.uncard()
	k.card(z)
	for e in xs:
		k.block(Vector3(float(e) - 1.8, top, z - 3.4), Vector3(float(e) + 1.8, foot - SOLE, z), Kit.M.PAINT, steel_)
		k.block(Vector3(float(e) - 4.6, foot - 2.0, z - 6.0), Vector3(float(e) + 4.6, foot - SOLE, z + 2.0), Kit.M.PAINT, steel_)
		if bool(o.get("guard", true)):
			p.plate(Vector3(float(e) - 4.0, foot - 13.0, z), Vector3(float(e) + 4.0, foot - SOLE, z + 3.0), MACHINE * 1.1 * dim, 0.7, 1.0)
	for j in levels.size():
		var y: float = float(levels[j])
		if y < foot - 6.0:
			for i in xs.size() - 1:
				if skip.has(Vector2i(j, i)):
					continue
				k.block(Vector3(float(xs[i]) + 1.8, float(y), z - 2.6), Vector3(float(xs[i + 1]) - 1.8, float(y) + 4.6, z + 0.4), Kit.M.PAINT, red)
				for q in [float(xs[i]) + 1.8, float(xs[i + 1]) - 4.4]:      # 빔을 기둥에 거는 쇠
					k.block(Vector3(float(q), float(y) - 1.4, z - 2.0), Vector3(float(q) + 2.6, float(y) + 7.4, z + 0.7), Kit.M.PAINT, {"tint": BEAM * 0.8 * dim, "wear": 0.5, "r": 0.2})
	k.uncard()
	var boxy: bool = bool(o.get("boxy", false))
	k.card(z - 5.0)
	for j in levels.size():
		var y: float = float(levels[j])
		var room: float = y - (float(levels[j + 1]) if j + 1 < levels.size() else top - 30.0) - 12.0
		for i in xs.size() - 1:
			var a: float = float(xs[i]) + 4.0
			var b: float = float(xs[i + 1]) - 4.0
			var many: int = maxi(1, int(roundf((b - a) / 41.0)))
			if skip.has(Vector2i(j, i)):
				continue
			if wide > 0.0:
				var tall_: bool = skip.has(Vector2i(j + 1, i))      # 위의 빔을 뺀 칸에는 키 큰 짐이 선다
				if tall_ or d.randf() < wide:
					if d.randf() < float(full.call(j, i)) + (0.5 if tall_ else 0.0):
						var room_: float = room + (float(levels[j + 1]) - float(levels[j + 2]) if tall_ and j + 2 < levels.size() else 0.0)
						var h_: float = minf(room_ - 6.0, d.randf_range(78.0, 112.0) if tall_ else d.randf_range(30.0, 46.0))
						if boxy:
							_boxed(0, a + 14.0, b - 14.0, y - 0.2, z - deep + 2.0, z - 5.0, h_, d, dim)
						else:
							load_(7 if tall_ or d.randf() < 0.4 else 6, a + 3.0, b - 3.0, y - 0.2, z - deep + 2.0, z - 5.0, h_, d, dim)
					continue
			for q in many:
				if d.randf() < float(full.call(j, i)):
					var g: float = a + (b - a) * float(q) / float(many)
					var kind_: int = int(kinds[d.randi() % kinds.size()])
					var g0: float = g + 1.2 + d.randf_range(0.0, 1.6)
					var h: float = minf(room - 6.0, d.randf_range(tall.x, tall.y))
					if boxy:
						_boxed(kind_, g0, g + (b - a) / float(many) - 1.2, y - 0.2, z - deep + 2.0, z - 5.0, h, d, dim)
					else:
						load_(kind_, g0, g + (b - a) / float(many) - 1.2, y - 0.2, z - deep + 2.0, z - 5.0, h, d, dim)
	k.uncard()
	k._own = -1

# 랙에서 떼어 낸 빔을 바닥에 뉘어 쌓은 것. 굄목 위에 여러 단으로 놓이고 끝이 조금씩 어긋난다. z 는 앞면이다.
func beams_down(x0: float, x1: float, foot: float, z: float, rows: int, o: Dictionary = {}) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x0, foot, z))
	var dim: float = float(o.get("dim", 1.0))
	k.mass(Vector3(x0 - 6.0, foot - 5.0 - 5.4 * float(rows), z - 42.0), Vector3(x1 + 6.0, foot - SOLE, z), {"sides": "lrt", "tol": 8.0, "hollow": true})
	for q in [0.14, 0.52, 0.88]:
		k.block(Vector3(lerpf(x0, x1, float(q)) - 3.0, foot - 5.0, z - 41.0), Vector3(lerpf(x0, x1, float(q)) + 3.0, foot - SOLE, z - 1.0), Kit.M.WOOD, {"tint": PLANK * 0.6 * dim, "r": 0.3})
	for j in rows:
		var y: float = foot - 5.0 - 5.4 * float(j)
		for i in 4:
			var at: float = z - 1.6 - 10.4 * float(i) - d.randf_range(0.0, 1.4)
			var s: float = d.randf_range(-5.0, 5.0)
			k.block(Vector3(x0 + s, y - 5.0, at - 7.0), Vector3(x1 + s, y - 0.4, at), Kit.M.PAINT, {"tint": BEAM * d.randf_range(0.8, 1.15) * dim, "wear": 0.6, "r": 0.3, "b": Vector4(0.7, 0.0, 0.0, 0.0)})
	k.close()

# 스태커 크레인. 천장까지 닿는 두 기둥이 바닥의 레일 한 줄 위를 달리고, 기둥 사이의 승강대가 오르내리며 랙에 깔판을 넣고 뺀다. 옆모습이 앞을 본다.
# masts 는 두 기둥의 x, z 는 크레인의 앞면, foot 은 바닥, top 은 위보의 높이, lift 는 승강대가 깔판을 얹는 높이, rail 은 레일의 두 끝 x 다. 승강대의 앞면은 z - 4 다.
# o: group, power(승강대에 달린 등 26), load(깔판을 들고 있는가. true), tint
func crane(masts: Vector2, z: float, foot: float, top: float, lift: float, rail: Vector2, o: Dictionary = {}) -> void:
	const DEEP_Z: float = 34.0
	var tint: Color = o.get("tint", Color(0.142, 0.166, 0.152))
	var zc: float = z - DEEP_Z * 0.5
	var a: float = masts.x
	var b: float = masts.y
	var skin_: Dictionary = {"tint": tint, "wear": 0.36, "r": 1.0, "b": Vector4(0.75, 0.0, 0.0, 0.0)}
	var dim: Dictionary = {"tint": tint * 0.55, "wear": 0.4, "r": 0.5, "b": Vector4(0.6, 0.0, 0.0, 0.0)}
	# 바닥의 레일과 두 끝의 멈춤쇠. 레일은 바닥에 박은 받침판 위에 놓인다
	k.card(zc)
	k.block(Vector3(rail.x, foot - 1.6, zc - 8.0), Vector3(rail.y, foot - SOLE, zc + 8.0), Kit.M.STEEL, {"tint": tint * 0.35, "takes": false})
	k.block(Vector3(rail.x, foot - 6.4, zc - 2.0), Vector3(rail.y, foot - 1.4, zc + 2.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.42, "r": 0.5})
	for e in [rail.x, rail.y]:
		p.chunk(Vector3(float(e) - 6.0, foot - 24.0, zc - 7.0), Vector3(float(e) + 6.0, foot - SOLE, zc + 7.0), tint * 0.8, 0.6, 1.0)
	k.uncard()
	# 밑보. 두 끝에 바퀴가 물려 있다
	k.mass(Vector3(a - 44.0, foot - 32.0, z - DEEP_Z), Vector3(b + 62.0, foot - 12.0, z), {"sides": "lrt", "tol": 6.0})
	k.block(Vector3(a - 44.0, foot - 32.0, z - DEEP_Z), Vector3(b + 62.0, foot - 12.0, z), Kit.M.PAINT, skin_)
	k.close()
	k.card(z - 4.0)
	for x in [a - 28.0, b + 44.0]:
		disc(Vector3(float(x), foot - 6.4 - 9.0, z - 6.0), 9.0, 3.0, Kit.M.STEEL, {"tint": Parts.BARE * 0.30})
		disc(Vector3(float(x), foot - 6.4 - 9.0, z - 3.4), 3.4, 1.4, Kit.M.PAINT, dim)
		p.plate(Vector3(float(x) - 13.0, foot - 34.0, z - 1.0), Vector3(float(x) + 13.0, foot - 21.0, z + 1.4), tint * 0.8, 0.6)
	k.uncard()
	# 두 기둥과, 이은 자리의 테두리판
	for x in [a, b]:
		k.solid(Vector3(float(x) - 9.0, top, zc - 11.0), Vector3(float(x) + 9.0, foot - 32.0, zc + 11.0), Kit.M.PAINT, skin_, {"sides": "lr"})
		k.card(zc + 12.0)
		for y in [foot - 36.0, lerpf(foot, top, 0.31), lerpf(foot, top, 0.72)]:
			p.plate(Vector3(float(x) - 13.0, float(y) - 2.4, zc - 13.0), Vector3(float(x) + 13.0, float(y) + 2.4, zc + 13.0), tint * 0.8, 0.5)
		k.uncard()
	# 위보와 천장의 레일
	k.solid(Vector3(a - 20.0, top - 22.0, z - DEEP_Z + 4.0), Vector3(b + 20.0, top, z - 4.0), Kit.M.PAINT, skin_, {"sides": "lrb"})
	k.card(zc)
	k.block(Vector3(rail.x - 30.0, top - 42.0, zc - 6.0), Vector3(rail.y + 30.0, top - 30.0, zc + 6.0), Kit.M.PAINT, dim)
	for x in [a, b]:
		p.chunk(Vector3(float(x) - 11.0, top - 33.0, zc - 9.0), Vector3(float(x) + 11.0, top - 20.0, zc + 9.0), tint * 0.7, 0.5, 1.0)
	k.uncard()
	# 왼쪽 기둥을 오르는 사다리
	k.card(zc)
	p.ladder(a - 19.0, top + 20.0, foot - 33.0, zc, 11.0, tint * 0.9)
	k.uncard()
	# 승강대. 기둥 안쪽을 타는 두 옆틀과, 깔판을 얹는 갈래, 그 밑의 보
	k.card(z - 4.0)
	for e in [[a + 9.6, a + 16.0], [b - 16.0, b - 9.6]]:
		p.plate(Vector3(float(e[0]), lift - 54.0, z - DEEP_Z + 6.0), Vector3(float(e[1]), lift + 58.0, z - 4.0), tint * 0.72, 0.5)
	for y in [lift - 46.0, lift + 50.0]:      # 기둥을 무는 굴림쇠
		for s in [[a + 12.0, -1.0], [b - 12.0, 1.0]]:
			disc(Vector3(float(s[0]), float(y), z - 2.4), 4.4, 1.6, Kit.M.STEEL, {"tint": Parts.BARE * 0.34})
	k.block(Vector3(a + 16.0, lift + 8.0, z - DEEP_Z + 8.0), Vector3(b - 16.0, lift + 24.0, z - 4.0), Kit.M.PAINT, skin_)
	k.block(Vector3(a + 16.0, lift + 50.0, z - DEEP_Z + 8.0), Vector3(b - 16.0, lift + 58.0, z - 4.0), Kit.M.PAINT, dim)
	var n: int = 3
	for i in n:      # 두 보를 잇는 살
		var x: float = lerpf(a + 26.0, b - 26.0, float(i) / float(n - 1))
		k.block(Vector3(x - 2.4, lift + 24.0, z - 12.0), Vector3(x + 2.4, lift + 50.0, z - 5.0), Kit.M.PAINT, dim)
	for x in [a + 34.0, b - 34.0]:
		k.block(Vector3(float(x) - 7.0, lift + 0.4, z - DEEP_Z - 4.0), Vector3(float(x) + 7.0, lift + 8.0, z - 6.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.20})
	k.uncard()
	if bool(o.get("load", true)):
		k.mass(Vector3(a + 24.0, lift - 52.0, z - DEEP_Z + 2.0), Vector3(b - 24.0, lift, z - 8.0), {"sides": "lrt", "tol": 6.0})
		load_(0, a + 24.0, b - 24.0, lift, z - DEEP_Z + 2.0, z - 8.0, 46.0, dice(Vector3(a, lift, z)))
		k.close()
	# 승강대를 끌어올리는 줄 넷과, 밑보 위의 감개
	k.card(z - 8.0)
	for x in [a + 13.0, b - 13.0]:
		dull(Vector3(float(x) - 1.4, top, z - 9.0), Vector3(float(x) - 1.4, lift - 54.0, z - 9.0), 0.8)
		dull(Vector3(float(x) + 1.8, top, z - 9.0), Vector3(float(x) + 1.8, lift - 54.0, z - 9.0), 0.8)
	k.uncard()
	k.card(z - 6.0)
	k.put(Kit.S.CYL, Vector3(a + 34.0, foot - 47.0, zc), Vector3(12.0, 13.0, 12.0), Kit.M.STEEL, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.BARE * 0.20})
	for x in [a + 20.0, a + 48.0]:
		k.put(Kit.S.CYL, Vector3(float(x), foot - 47.0, zc), Vector3(15.0, 1.6, 15.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": tint * 0.8, "wear": 0.4})
	p.chunk(Vector3(a + 54.0, foot - 56.0, zc - 10.0), Vector3(a + 82.0, foot - 32.0, zc + 9.0), Color(0.060, 0.074, 0.080), 0.5, 2.0)
	k.uncard()
	# 제어함. 켜진 표시등 둘이 붙어 있다
	p.cabinet(Vector3(b + 16.0, foot - 112.0, z - DEEP_Z + 5.0), Vector3(b + 56.0, foot - 32.0, z - 5.0), PANEL * 0.95)
	k.card(z - 4.0)
	for i in 3:
		pilot(Vector3(b + 25.0 + 9.0 * float(i), foot - 102.0, z - 4.4), i != 1)
	k.uncard()
	# 승강대의 위에서 깔판을 비추는 등
	var power: float = float(o.get("power", 26.0))
	k.card(z - 6.0)
	p.plate(Vector3(b - 40.0, lift - 60.0, z - 14.0), Vector3(b - 9.6, lift - 56.0, z - 8.0), tint * 0.7, 0.5)
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.block(Vector3(b - 38.0, lift - 56.0, z - 13.0), Vector3(b - 18.0, lift - 53.6, z - 8.6), Kit.M.LAMP, {"tint": TUBE, "b": Vector4(5.0 if power > 0.0 else 0.0, 0.0, 0.0, 0.0), "r": 0.4})
	k.kind = keep
	k.uncard()
	if power > 0.0:
		k.rect_light(Vector3(b - 28.0, lift - 52.0, z - 11.0), Vector3(9.0, 0.0, 0.0), Vector3(0.0, 0.0, 2.0), Vector3(-0.30, 0.90, 0.10), WHITE, power, 60.0, 84.0, int(o.get("group", 1)))

# 통로 저편에 선 스태커 크레인. 통로를 따라 달리므로 앞에서는 기둥 하나와 밑의 차대, 승강대의 앞면만 보인다. 뒤의 등을 가려 윤곽으로 읽힌다.
func crane_end(x: float, z: float, foot: float, top: float, lift: float) -> void:
	var dark: Dictionary = {"tint": Color(0.034, 0.040, 0.037), "takes": false, "b": Vector4(0.4, 0.0, 0.0, 0.0)}
	k.card(z)
	k.block(Vector3(x - 10.0, top, z - 20.0), Vector3(x + 10.0, foot - 30.0, z), Kit.M.PLAIN, dark)
	k.block(Vector3(x - 25.0, foot - 36.0, z - 200.0), Vector3(x + 25.0, foot - 9.0, z), Kit.M.PLAIN, dark)
	for s in [-1.0, 1.0]:
		k.block(Vector3(x + 15.0 * float(s) - 4.0, foot - 10.0, z - 30.0), Vector3(x + 15.0 * float(s) + 4.0, foot - 5.0, z - 2.0), Kit.M.PLAIN, dark)
		k.block(Vector3(x + 26.0 * float(s) - 2.4, lift - 50.0, z - 110.0), Vector3(x + 26.0 * float(s) + 2.4, lift + 12.0, z - 6.0), Kit.M.PLAIN, dark)
	k.block(Vector3(x - 28.0, lift, z - 110.0), Vector3(x + 28.0, lift + 12.0, z - 6.0), Kit.M.PLAIN, dark)
	k.block(Vector3(x - 22.0, lift - 38.0, z - 100.0), Vector3(x + 22.0, lift, z - 12.0), Kit.M.PLAIN, {"tint": Color(0.060, 0.066, 0.062), "takes": false, "r": 1.4})
	k.block(Vector3(x - 30.0, lift - 54.0, z - 110.0), Vector3(x + 30.0, lift - 50.0, z - 4.0), Kit.M.PLAIN, dark)
	k.uncard()

# 통로의 이름을 적은 매단 판. word 는 글자표의 이름, x 와 y 는 판의 가운데, z 는 앞면, up 은 봉이 박힌 천장이다.
# o: half(판의 반 크기), board(판의 색), ink(글자의 색). 뒤로 멀리 물러난 판은 배경을 가라앉힐 때 글자가 묻히므로 board 를 어둡게, ink 를 밝게 준다.
func hang_sign(word: String, x: float, y: float, z: float, up: float, o: Dictionary = {}) -> void:
	var half: Vector2 = o.get("half", Vector2(34.0, 27.0))
	k.card(z)
	k.block(Vector3(x - half.x, y - half.y, z - 3.0), Vector3(x + half.x, y + half.y, z), Kit.M.PLAIN, {"tint": o.get("board", Color(0.060, 0.074, 0.067)), "r": 1.0, "b": Vector4(0.3, 0.0, 0.0, 0.0), "takes": true})
	for e in [[x - half.x, x + half.x, y - half.y - 1.0, y - half.y + 1.6], [x - half.x, x + half.x, y + half.y - 1.6, y + half.y + 1.0], [x - half.x - 1.0, x - half.x + 1.6, y - half.y, y + half.y], [x + half.x - 1.6, x + half.x + 1.0, y - half.y, y + half.y]]:
		k.block(Vector3(float(e[0]), float(e[2]), z - 3.6), Vector3(float(e[1]), float(e[3]), z + 0.8), Kit.M.PLAIN, {"tint": MACHINE * 1.2, "takes": false})
	for s in [-0.72, 0.72]:
		dull(Vector3(x + half.x * float(s), up, z - 1.6), Vector3(x + half.x * float(s), y - half.y, z - 1.6), 1.0)
	k.uncard()
	k.letters(word, Vector3(x, y, z), half.y * 1.36, Kit.F.WALL, o.get("ink", Color(0.330, 0.360, 0.340)), 0.88)

# 매단 발판의 봉에 씌우는 아연 도금 관. 뒤가 어두운 자리에서는 hung 의 검은 봉이 묻혀 발판이 허공에 뜬 것으로 보이므로, hung 바로 뒤에 같은 y, top, at 으로 부른다.
func sleeves(y: float, top: float, at: Array, z0: float = -66.0, z1: float = 6.4, tint: Color = SHEET * 0.55) -> void:
	var was: int = k._p.size()
	for e in at:
		for z in [z0 - 1.0, z1 - 6.0]:
			post(float(e), top, y - 0.6, float(z), 1.9, tint, Kit.M.PLAIN, {"r": 0.6})
	settle(was)

# 바퀴 달린 작업대. 랙에서 짐을 손으로 꺼낼 때 밀고 다니는 발판이다. 네 다리와 바퀴, 뒤로 오르는 계단이 있다.
func rolling(x0: float, x1: float, y: float, foot: float, z0: float = -84.0, z1: float = 6.4, stair: float = 1.0) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, z0, z1, {})
	var a: float = x0 + 14.0
	var b: float = x1 - 14.0
	var steel_: Color = DEEP * 1.7
	for z in [z0 + 8.0, z1 - 14.0]:
		k.bar(Kit.S.CHANNEL, Vector3(x0 + 8.0, y + 7.0, float(z)), Vector3(x1 - 8.0, y + 7.0, float(z)), 3.4, 1.8, Kit.M.PAINT, {"tint": steel_, "wear": 0.5, "a": Vector4(0.9, 0.0, 0.0, 0.0)})
		for x in [a, b]:
			rod(Vector3(float(x), y + 8.0, float(z)), Vector3(float(x), foot - 15.0, float(z)), 2.4, steel_, Kit.M.PAINT)
			p.plate(Vector3(float(x) - 5.0, foot - 17.0, float(z) - 4.0), Vector3(float(x) + 5.0, foot - 12.0, float(z) + 4.0), steel_, 0.6)
			disc(Vector3(float(x), foot - 6.4, float(z)), 6.4, 2.6, Kit.M.RUBBER, {"tint": Parts.BLACK})
		rod(Vector3(a, foot - 24.0, float(z)), Vector3(b, foot - 24.0, float(z)), 1.8, steel_, Kit.M.PAINT)
	var z_: float = z0 + 8.0
	rod(Vector3(a, foot - 26.0, z_), Vector3(b, y + 14.0, z_), 1.4, steel_, Kit.M.PAINT)
	rod(Vector3(b, foot - 26.0, z_ + 3.0), Vector3(a, y + 14.0, z_ + 3.0), 1.4, steel_, Kit.M.PAINT)
	for x in [a, b]:
		rod(Vector3(float(x), foot - 24.0, z0 + 8.0), Vector3(float(x), foot - 24.0, z1 - 14.0), 1.6, steel_, Kit.M.PAINT)
	# 옆으로 오르는 계단
	var sx: float = b + 4.0 if stair > 0.0 else a - 4.0
	var out_: float = sx + stair * (foot - y) * 0.62
	var n: int = int((foot - y) / 15.0)
	for z in [z0 + 14.0, z0 + 46.0]:
		bar(Vector3(sx, y + 4.0, float(z)), Vector3(out_, foot - 3.0, float(z)), 3.0, 1.2, steel_)
		bar(Vector3(sx, y - 30.0, float(z)), Vector3(out_, foot - 40.0, float(z)), 1.2, 1.2, steel_)
		bar(Vector3(out_, foot - 40.0, float(z)), Vector3(out_, foot - 4.0, float(z)), 1.2, 1.2, steel_)
	for i in n:
		var t: float = (float(i) + 0.8) / float(n)
		k.block(Vector3(lerpf(sx, out_, t) - 6.0, lerpf(y, foot, t) - 1.2, z0 + 15.0), Vector3(lerpf(sx, out_, t) + 6.0, lerpf(y, foot, t) + 0.6, z0 + 45.0), Kit.M.PAINT, {"tint": steel_ * 1.2, "wear": 0.5, "r": 0.2})
	p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 3.0, 33.0, 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	settle(was)

# ── 분류 ──────────────────────────────────────────────────

# 창 너머의 작은 사무실. 벽에 붙인 책상과 화면, 서류장, 의자가 보인다. win 은 벽에 난 창(z 는 벽의 앞면), foot 은 방의 바닥이다.
# 눈이 창보다 높아서 창으로는 뒷벽의 아래쪽과 바닥만 보인다. 벽에 거는 것은 보이지 않으므로 짓지 않는다.
# o: deep(벽에서 뒷벽까지 118), power(천장등의 세기 90), group, col, flip(왼쪽과 오른쪽을 바꾼다), left 와 right(창의 두 옆으로 방이 더 뻗은 길이 90. 따로 선 작은 집이면 집보다 넓지 않게 줄인다)
func desk_room(win: Rect2, z: float, foot: float, o: Dictionary = {}) -> void:
	var deep: float = float(o.get("deep", 118.0))
	var back: float = z - deep
	var cx: float = win.get_center().x
	var s: float = -1.0 if bool(o.get("flip", false)) else 1.0
	var wall: Color = Color(0.300, 0.335, 0.312)
	var x0: float = win.position.x - float(o.get("left", 90.0))
	var x1: float = win.end.x + float(o.get("right", 90.0))
	k.solid(Vector3(x0, foot - 130.0, back - 4.0), Vector3(x1, foot, back), Kit.M.PLAIN, {"tint": wall, "takes": false})
	k.solid(Vector3(x0, foot - 8.0, back), Vector3(x1, foot, z - 12.0), Kit.M.PLAIN, {"tint": Color(0.085, 0.092, 0.088), "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": false}, {"sides": "t"})
	k.card(back + 14.0)
	# 책상과 화면 둘. 하나만 켜져 있다
	k.block(Vector3(cx - 34.0, foot - 32.0, back + 2.0), Vector3(cx + 34.0, foot - 30.0, back + 27.0), Kit.M.PLAIN, {"tint": Color(0.135, 0.118, 0.092), "takes": false})
	for e in [-32.0, 14.0]:
		k.block(Vector3(cx + float(e), foot - 30.0, back + 4.0), Vector3(cx + float(e) + 18.0, foot - 8.0, back + 25.0), Kit.M.PLAIN, {"tint": MACHINE * 1.4, "takes": false})
	for e in [[-13.0, 0.0], [12.0, 0.9]]:
		k.block(Vector3(cx + float(e[0]) * s - 9.5, foot - 47.0, back + 10.0), Vector3(cx + float(e[0]) * s + 9.5, foot - 35.0, back + 13.0), Kit.M.PLAIN, {"tint": Color(0.020, 0.022, 0.022), "takes": false})
		k.block(Vector3(cx + float(e[0]) * s - 2.0, foot - 36.0, back + 8.0), Vector3(cx + float(e[0]) * s + 2.0, foot - 32.0, back + 12.0), Kit.M.PLAIN, {"tint": Color(0.020, 0.022, 0.022), "takes": false})
		if float(e[1]) > 0.0:
			var keep: int = k.kind
			k.kind = Kit.LENS
			k.block(Vector3(cx + float(e[0]) * s - 8.4, foot - 46.0, back + 13.0), Vector3(cx + float(e[0]) * s + 8.4, foot - 36.0, back + 13.4), Kit.M.GLOW, {"tint": Color(0.52, 0.78, 0.66), "b": Vector4(float(e[1]), 0.0, 0.0, 0.0), "r": 0.1})
			k.kind = keep
	# 서류장. 바인더가 꽂혀 있다
	var lx: float = cx + 62.0 * s
	k.block(Vector3(lx - 17.0, foot - 58.0, back + 2.0), Vector3(lx + 17.0, foot - 8.0, back + 16.0), Kit.M.PLAIN, {"tint": MACHINE * 1.7, "takes": false})
	var d: RandomNumberGenerator = dice(Vector3(cx, foot, z))
	for j in 2:
		k.block(Vector3(lx - 15.0, foot - 55.0 + 23.0 * float(j), back + 15.0), Vector3(lx + 15.0, foot - 36.0 + 23.0 * float(j), back + 16.4), Kit.M.PLAIN, DULL)
		var x: float = lx - 14.0
		while x < lx + 11.0:
			var w: float = d.randf_range(2.4, 4.2)
			if d.randf() < 0.84:
				var g: float = d.randf_range(0.07, 0.24)
				k.block(Vector3(x, foot - 51.0 + 23.0 * float(j), back + 15.0), Vector3(x + w - 0.5, foot - 36.5 + 23.0 * float(j), back + 18.0), Kit.M.PLAIN, {"tint": Color(g * 0.86, g, g * 0.92), "takes": false})
			x += w
	k.uncard()
	# 의자의 등받이. 책상 앞에 비스듬히 밀려나 있다
	k.card(back + 48.0)
	var hx: float = cx + 24.0 * s
	k.block(Vector3(hx - 8.0, foot - 46.0, back + 46.0), Vector3(hx + 8.0, foot - 28.0, back + 49.0), Kit.M.PLAIN, {"tint": Color(0.022, 0.025, 0.024), "r": 1.6, "takes": false})
	k.block(Vector3(hx - 9.0, foot - 24.0, back + 32.0), Vector3(hx + 9.0, foot - 21.0, back + 49.0), Kit.M.PLAIN, {"tint": Color(0.022, 0.025, 0.024), "r": 1.0, "takes": false})
	k.block(Vector3(hx - 1.2, foot - 28.0, back + 48.0), Vector3(hx + 1.2, foot - 9.0, back + 50.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.033, 0.032), "takes": false})
	k.block(Vector3(hx - 8.0, foot - 10.6, back + 40.0), Vector3(hx + 8.0, foot - 8.4, back + 43.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.033, 0.032), "takes": false})
	k.uncard()
	k.rect_light(Vector3(cx, foot - 106.0, back + deep * 0.52), Vector3(24.0, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 1.0, -0.10), o.get("col", WHITE), float(o.get("power", 90.0)), 66.0, 88.0, int(o.get("group", 1)))

# 나선 컨베이어. 바닥의 짐을 돌려 가며 위의 분류선까지 올린다. 굵은 속기둥을 감아 오르는 판의 바깥에 난간이 돌고, 층과 층 사이가 60 cm 쯤이라 띠를 촘촘히 쌓은 통으로 보인다.
# x 와 z 는 기둥의 자리, r 은 판의 바깥 반지름, y0 은 위 끝, y1 은 아래 끝이다. 위 끝과 아래 끝은 모두 뒤쪽에서 옆으로(+x) 이어진다. turns 는 바퀴 수(정수)다.
# 난간이 층 사이를 거의 메우므로 앞 반 바퀴의 면(k.ring) 하나에 다 담는다. 층 사이를 넓게 벌리면 뒤 반 바퀴가 그 틈으로 보여, 꺾은 면의 이음매가 톱니처럼 드러난다.
func spiral(x: float, z: float, r: float, y0: float, y1: float, foot: float, turns: int, o: Dictionary = {}) -> void:
	const SEG: int = 28
	var wide: float = float(o.get("wide", 23.0))
	var tint: Color = o.get("tint", MACHINE)
	var core: float = r - wide - 1.0
	var rm: float = r - wide * 0.5
	var high: float = (y1 - y0) / float(turns) * 0.30      # 난간의 반 높이
	var tilt: float = atan2((y1 - y0) / float(turns), TAU * rm)
	k.card(z)
	post(x, y1, foot - SOLE, z, 11.0, tint * 1.1)
	base(Vector3(x, foot - SOLE, z), 22.0, tint)
	k.uncard()
	k.ring(x, z, r, y0 - 16.0, y1 + 12.0, true)
	k.put(Kit.S.CYL, Vector3(x, (y0 + y1) * 0.5 - 2.0, z), Vector3(core, (y1 - y0) * 0.5 + 10.0, core), Kit.M.PLAIN, {"tint": tint * 0.75, "b": Vector4(0.45, 0.0, 0.0, 0.0), "takes": false})
	for i in turns * SEG:
		var a: float = -PI * 0.5 + TAU * (float(i) + 0.5) / float(SEG)
		var y: float = lerpf(y1, y0, (float(i) + 0.5) / float(turns * SEG))
		var way := Vector3(cos(a), 0.0, sin(a))
		var q := Quaternion(Vector3.UP, -a) * Quaternion(Vector3.RIGHT, tilt)
		k.put(Kit.S.BOX, Vector3(x, y, z) + way * rm, Vector3(wide * 0.5, 1.0, PI * rm / float(SEG) * 1.10), Kit.M.PLAIN, {"quat": q, "tint": Parts.BARE * 0.16, "b": Vector4(0.45, 0.0, 0.0, 0.0), "takes": false, "r": 0.2})
		k.put(Kit.S.BOX, Vector3(x, y - high + 2.0, z) + way * r, Vector3(0.8, high, PI * r / float(SEG) * 1.06), Kit.M.PLAIN, {"quat": q, "tint": tint * 1.5, "b": Vector4(0.4, 0.0, 0.0, 0.0), "takes": false, "r": 0.2})
	k.unfold()

# 높이 지나는 분류선. 옆으로 뻗은 굴림대 바닥에 옆판을 세웠고, 두 줄로 선 다리가 받친다. y 는 굴림대의 윗면이다.
# o: legs(다리의 x 들), foot, tint, walk(뒤에 붙은 점검 통로. true)
func sorter(x0: float, x1: float, y: float, z0: float, z1: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", MACHINE * 1.1)
	var foot: float = float(o["foot"])
	k.mass(Vector3(x0, y - 9.0, z0), Vector3(x1, y + 11.0, z1), {"sides": "lr", "tol": 6.0})
	p.plate(Vector3(x0, y - 9.0, z1 - 2.0), Vector3(x1, y - 1.0, z1), tint * 1.15, 0.4)
	p.plate(Vector3(x0, y + 0.6, z1 - 3.0), Vector3(x1, y + 11.0, z1 - 0.6), tint * 0.8, 0.5)
	k.block(Vector3(x0, y + 1.0, z0), Vector3(x1, y + 9.0, z1 - 4.0), Kit.M.PLAIN, DULL)
	var x: float = x0 + 5.0
	while x < x1 - 3.0:
		k.put(Kit.S.CYL, Vector3(x, y + 5.6, z1 - 0.8), Vector3(1.7, 1.0, 1.7), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.34, "takes": false})
		x += 11.0
	k.close()
	var was: int = k._p.size()
	for e in o.get("legs", []):
		var lx: float = float(e)
		for z in [z0 + 3.0, z1 - 4.0]:
			bar(Vector3(lx - 13.0, y + 11.0, float(z)), Vector3(lx - 13.0, foot - SOLE, float(z)), 2.4, 2.4, tint * 0.8)
			bar(Vector3(lx + 13.0, y + 11.0, float(z)), Vector3(lx + 13.0, foot - SOLE, float(z)), 2.4, 2.4, tint * 0.8)
		var yy: float = y + 24.0
		var i: int = 0
		while yy < foot - 40.0:
			var to: float = minf(yy + 62.0, foot - 10.0)
			bar(Vector3(lx - 13.0, yy if i % 2 == 0 else to, z1 - 4.0), Vector3(lx + 13.0, to if i % 2 == 0 else yy, z1 - 4.0), 1.3, 1.2, tint * 0.7)
			bar(Vector3(lx - 13.0, to, z1 - 4.0), Vector3(lx + 13.0, to, z1 - 4.0), 1.3, 1.2, tint * 0.7)
			yy = to
			i += 1
		for s in [-1.0, 1.0]:
			p.plate(Vector3(lx + 13.0 * float(s) - 5.0, foot - 2.0, z1 - 9.0), Vector3(lx + 13.0 * float(s) + 5.0, foot - SOLE, z1 + 1.0), tint * 0.8, 0.5)
	settle(was)

# 짐을 담아 미는 바퀴 달린 철망 수레. 비어 있거나 자루가 조금 담겨 있다.
func roll_cage(x: float, foot: float, z: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", Parts.ZINC * 0.22)
	const W: float = 13.0
	const H: float = 54.0
	var how: Dictionary = {"tint": tint, "wear": 0.3, "r": 0.2, "b": Vector4(0.2, 0.0, 0.0, 0.0)}
	for e in [[z - 11.0, 0.6], [z + 11.0, 1.0]]:
		var q: float = float(e[0])
		k.card(q)
		for s in [-1.0, 1.0]:
			k.put(Kit.S.CYL, Vector3(x + W * float(s), foot - 6.0 - H * 0.5, q), Vector3(0.9, H * 0.5, 0.9), Kit.M.GALV, how.merged({"tint": tint * float(e[1])}, true))
			disc(Vector3(x + (W - 2.0) * float(s), foot - 2.9 - SOLE, q), 2.9, 1.2, Kit.M.RUBBER, {"tint": Parts.BLACK})
		for t in [0.0, 0.17, 0.34, 0.51, 0.68, 0.85, 1.0]:
			k.block(Vector3(x - W, foot - 7.0 - H * float(t) - 0.5, q - 0.5), Vector3(x + W, foot - 7.0 - H * float(t) + 0.5, q + 0.5), Kit.M.GALV, how.merged({"tint": tint * float(e[1])}, true))
		for t in [-0.6, -0.2, 0.2, 0.6]:
			k.block(Vector3(x + W * float(t) - 0.4, foot - 6.0 - H, q - 0.4), Vector3(x + W * float(t) + 0.4, foot - 7.0, q + 0.4), Kit.M.GALV, how.merged({"tint": tint * float(e[1])}, true))
		k.uncard()
	k.card(z + 6.0)
	p.plate(Vector3(x - W, foot - 8.0, z - 11.0), Vector3(x + W, foot - 6.0, z + 10.0), tint * 0.7, 0.5)
	if bool(o.get("full", false)):
		var d: RandomNumberGenerator = dice(Vector3(x, foot, z))
		for i in 3:
			k.block(Vector3(x - W + 2.0 + d.randf_range(0.0, 3.0), foot - 17.0 - 9.0 * float(i), z - 9.0), Vector3(x + W - 2.0 - d.randf_range(0.0, 4.0), foot - 8.0 - 9.0 * float(i), z + 8.0), Kit.M.PLAIN, {"tint": Color(0.150, 0.146, 0.126) * d.randf_range(0.7, 1.0), "r": 3.4, "takes": false})
	k.uncard()

# ── 발판 ──────────────────────────────────────────────────

# 컨베이어를 건너다니며 손보는 발판. 구덩이 뒤에 선 두 기둥이 앞으로 팔을 뻗어 판을 든다. 뒤쪽에 바닥으로 내려가는 사다리가 있다.
# x0~x1 은 판의 양 끝, y 는 밟는 윗면, foot 은 기둥이 선 바닥, at 은 기둥의 x 들, from 은 기둥의 앞면(z)이다. ladder 는 사다리의 x 다.
func gantry(x0: float, x1: float, y: float, foot: float, at: Array, from: float, ladder: float) -> void:
	for e in at:
		steel(Vector3(float(e), y + 4.0, from - 13.0), Vector3(float(e), foot - SOLE, from - 13.0), 11.0, 13.0, MACHINE * 1.1)
		# 받침판은 기둥의 앞면을 경계로 둘로 나눈다. 한 장으로 담으면 기둥이 선 자리가 도려내진 판이 기둥의 발등에 겹쳐 그려진다
		k.card(from - 0.6)
		p.plate(Vector3(float(e) - 17.0, foot - 3.0, from - 30.0), Vector3(float(e) + 17.0, foot - SOLE, from - 0.5), MACHINE, 0.5)
		k.uncard()
		k.card(from + 4.0)
		p.plate(Vector3(float(e) - 17.0, foot - 3.0, from + 0.2), Vector3(float(e) + 17.0, foot - SOLE, from + 4.0), MACHINE, 0.5)
		k.uncard()
		p.plate(Vector3(float(e) - 13.0, y + 2.0, from - 28.0), Vector3(float(e) + 13.0, y + 4.4, from + 2.0), MACHINE * 0.8, 0.5)
	arm_deck(x0, x1, y, at, from, from + 6.0, 84.0)
	k.card(from - 4.0)
	p.ladder(ladder, y - 34.0, foot - SOLE, from - 4.0, 9.0, MACHINE * 1.4)
	k.uncard()

# ── 출하 ──────────────────────────────────────────────────

# 옆으로 비스듬히 내려오는 활송대. 위 끝 a 에서 아래 끝 b 로 (x, y)를 잇는다. z0 과 z1 은 뒤와 앞의 옆벽이다. 짐이 강판을 타고 미끄러지므로 굴림대도 벨트도 없다.
# 두 옆벽과 그 사이의 미끄럼판을 저마다 제 깊이에 담아, 카메라가 지나갈 때 두 옆벽이 벌어지고 좁아진다.
# o: legs(다리의 x 들), foot, high(옆벽의 높이 17), tint
func slide(a: Vector2, b: Vector2, z0: float, z1: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", MACHINE * 1.3)
	var high: float = float(o.get("high", 17.0))
	var dir: Vector2 = (b - a).normalized()
	var under := Vector2(-dir.y, dir.x)      # 판의 아래쪽
	var mid: float = (z0 + z1) * 0.5
	var put_: Callable = func(from: float, to: float, z: float, half: float, tone: Color) -> void:      # 비탈과 나란한 판. from 과 to 는 미끄럼판에서 잰 높이다
		var c0: Vector2 = a + under * (from + to) * 0.5
		var c1: Vector2 = b + under * (from + to) * 0.5
		bar(Vector3(c0.x, c0.y, z), Vector3(c1.x, c1.y, z), absf(to - from) * 0.5, half, tone)
	k.card(z0 + 2.4)
	put_.call(-high + 5.0, 5.0, z0 + 1.2, 1.2, tint * 0.55)
	k.uncard()
	k.card(mid)
	k.bar(Kit.S.BOX, Vector3(a.x + under.x * 2.0, a.y + under.y * 2.0, mid), Vector3(b.x + under.x * 2.0, b.y + under.y * 2.0, mid), 1.4, (z1 - z0) * 0.5 - 3.0, Kit.M.PLAIN, Parts.DULL)
	k.uncard()
	k.card(z1)
	put_.call(-high + 5.0, 5.0, z1 - 1.2, 1.2, tint)
	put_.call(-high + 3.6, -high + 6.0, z1 - 0.2, 1.6, tint * 1.2)      # 위의 접힌 날개
	put_.call(4.0, 6.4, z1 - 0.2, 1.6, tint * 0.8)
	var n: int = maxi(2, int(roundf(a.distance_to(b) / 74.0)))
	for i in n + 1:      # 옆벽을 세운 갈비. 이어 붙인 자리마다 하나씩이다
		var q: Vector2 = a.lerp(b, clampf(float(i) / float(n), 0.008, 0.992))
		bar(Vector3(q.x - under.x * (high - 6.0), q.y - under.y * (high - 6.0), z1 + 0.6), Vector3(q.x + under.x * 5.0, q.y + under.y * 5.0, z1 + 0.6), 1.5, 1.2, tint * 0.86)
	k.uncard()
	for e in o.get("legs", []):
		var x: float = float(e)
		var y: float = lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)) + 8.0
		var foot: float = float(o["foot"])
		for z in [z0 + 1.4, z1 - 1.4]:
			var back: bool = float(z) < mid
			k.card(float(z) + 1.4)
			bar(Vector3(x, y, float(z)), Vector3(x, foot - SOLE, float(z)), 2.6, 1.6, tint * (0.6 if back else 0.9))
			p.plate(Vector3(x - 7.0, foot - 2.2, float(z) - 5.0), Vector3(x + 7.0, foot - SOLE, float(z) + 3.0), tint * 0.7, 0.6)
			if not back:      # 비탈을 받치는 가새
				var up: float = x - minf(46.0, (foot - y) * 0.36)
				bar(Vector3(x, y + (x - up) * 1.05, float(z)), Vector3(up, lerpf(a.y, b.y, (up - a.x) / (b.x - a.x)) + 6.0, float(z)), 1.5, 1.2, tint * 0.8)
			k.uncard()
		k.card(mid)      # 앞뒤 다리를 묶는 가로대
		for t in [0.34, 0.78]:
			k.block(Vector3(x - 1.4, lerpf(y, foot, float(t)) - 1.6, z0 + 2.0), Vector3(x + 1.4, lerpf(y, foot, float(t)) + 1.6, z1 - 2.0), Kit.M.PLAIN, Parts.DULL)
		k.uncard()

# 평평한 판 위에서 비스듬히 합쳐지는 굴림대. a 와 b 는 가운데 줄의 두 끝 (x, z)이고 half 는 폭의 절반이다. m 은 윗면을 굽는 덩어리의 번호이며,
# 여러 줄이 모이는 자리를 한 덩어리로 열어 두고 줄마다 부른다. 앞을 보는 틀은 접힌 면으로 담는다.
func spur(m: int, a: Vector2, b: Vector2, y: float, half: float, tint: Color = MACHINE * 1.3) -> void:
	var dir: Vector2 = (b - a).normalized()
	var side := Vector2(-dir.y, dir.x)
	if side.y < 0.0:
		side = -side      # 눈 쪽
	var mid: Vector2 = (a + b) * 0.5
	k.reopen(m)
	k.put(Kit.S.BOX, Vector3(mid.x, y + 2.6, mid.y), Vector3(a.distance_to(b) * 0.5, 0.8, half - 1.0), Kit.M.PLAIN, {"rot": Vector3(0.0, rad_to_deg(atan2(-dir.y, dir.x)), 0.0), "tint": Color(0.020, 0.022, 0.021), "takes": false})
	var n: int = int(a.distance_to(b) / 9.6)
	for i in n:
		var q: Vector2 = a.lerp(b, (float(i) + 0.5) / float(n))
		rod(Vector3(q.x - side.x * (half - 2.0), y + 1.9, q.y - side.y * (half - 2.0)), Vector3(q.x + side.x * (half - 2.0), y + 1.9, q.y + side.y * (half - 2.0)), 1.9, Parts.BARE * 0.20, Kit.M.GALV)
	for s in [-1.0, 1.0]:
		var e: Vector2 = side * half * float(s)
		bar(Vector3(a.x + e.x, y + 0.6, a.y + e.y), Vector3(b.x + e.x, y + 0.6, b.y + e.y), 1.2, 1.2, tint)
	k.close()
	var f: Vector2 = side * (half + 1.0)
	k.fold(a + f, b + f, y - 1.0, y + 10.0)
	bar(Vector3(a.x + f.x, y + 4.6, a.y + f.y), Vector3(b.x + f.x, y + 4.6, b.y + f.y), 0.8, 5.0, tint * 0.9)
	k.unfold()

# 큰 롤업 문. 골이 진 띠철로 된 막이 위의 통에 감기고, 두 옆의 홈틀을 타고 내려온다. 구멍은 x0~x1, y0~foot 이고 low 는 막의 아래 끝이다. z 는 벽의 앞면이다.
# o: tint, bars(바람에 버티는 가로대의 y 들), box(통을 싼 함의 키 52), motor(전동기가 달린 쪽. 1)
# slat(띠철 한 장의 키 9.4), round(띠철 모서리의 둥근 정도 0.9), groove(골의 밝기 0.26). 화면을 크게 차지하는 문은 띠를 넓히고 골을 밝혀 잔줄을 줄인다
func roll_gate(x0: float, x1: float, y0: float, foot: float, z: float, low: float, o: Dictionary = {}) -> void:
	var tint: Color = o.get("tint", DOCK * 0.62)
	var iron: Color = MACHINE * 1.4
	var box: float = float(o.get("box", 52.0))
	k.block(Vector3(x0 - 2.0, y0 - 4.0, z - 12.0), Vector3(x1 + 2.0, low - 4.0, z - 9.0), Kit.M.PLAIN, {"tint": tint * float(o.get("groove", 0.26)), "takes": false})
	k.put(Kit.S.PLATES, Vector3((x0 + x1) * 0.5, (y0 + low) * 0.5 - 2.0, z - 6.0), Vector3((x1 - x0) * 0.5 + 1.0, (low - y0) * 0.5 - 2.0, 2.4), Kit.M.PAINT,
		{"tint": tint, "wear": 0.42, "r": float(o.get("round", 0.9)), "a": Vector4(float(o.get("slat", 9.4)), 0.7, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.3), "takes": true, "seed": 57})
	k.card(z - 3.0)
	for y in o.get("bars", []):
		p.plate(Vector3(x0 + 1.0, float(y) - 2.6, z - 4.0), Vector3(x1 - 1.0, float(y) + 2.6, z - 1.6), tint * 0.86, 0.5)
	p.plate(Vector3(x0 + 1.0, low - 13.0, z - 8.6), Vector3(x1 - 1.0, low - 3.0, z - 1.0), iron, 0.6, 1.0)
	k.block(Vector3(x0 + 1.0, low - 3.6, z - 7.6), Vector3(x1 - 1.0, low, z - 2.0), Kit.M.RUBBER, {"tint": Parts.BLACK})
	k.uncard()
	for e in [[x0 - 15.0, x0 + 3.0], [x1 - 3.0, x1 + 15.0]]:
		k.solid(Vector3(float(e[0]), y0 - 6.0, z), Vector3(float(e[1]), foot - SOLE, z + 15.0), Kit.M.PAINT, {"tint": iron, "wear": 0.45, "r": 1.2, "b": Vector4(0.7, 0.0, 0.0, 0.0)}, {"sides": "lr"})
		k.card(z + 16.0)
		var y: float = foot - 34.0
		while y > y0 + 20.0:
			p.plate(Vector3(float(e[0]) + 2.0, y - 2.4, z + 14.0), Vector3(float(e[1]) - 2.0, y + 2.4, z + 16.0), iron * 0.8, 0.5)
			y -= 71.0
		k.uncard()
	# 막이 감긴 통을 싼 함. 이어 붙인 자리마다 띠가 둘린다
	k.solid(Vector3(x0 - 20.0, y0 - box, z), Vector3(x1 + 20.0, y0 + 3.0, z + 44.0), Kit.M.PAINT, {"tint": iron * 0.9, "wear": 0.36, "r": 2.0, "b": Vector4(0.6, 0.0, 0.0, 0.3), "takes": true}, {"sides": "lrb"})
	k.card(z + 45.0)
	for t in [0.0, 0.31, 0.66, 1.0]:
		var x: float = lerpf(x0 - 17.0, x1 + 17.0, float(t))
		p.plate(Vector3(x - 3.4, y0 - box - 1.0, z + 42.0), Vector3(x + 3.4, y0 + 4.0, z + 45.6), iron * 0.75, 0.5)
	k.uncard()
	# 전동기와, 전기가 나갔을 때 손으로 당기는 사슬
	var s: float = float(o.get("motor", 1.0))
	var mx: float = x1 + 34.0 if s > 0.0 else x0 - 34.0
	p.chunk(Vector3(mx - 12.0, y0 - box * 0.8, z + 6.0), Vector3(mx + 12.0, y0 - box * 0.8 + 24.0, z + 34.0), iron * 0.8, 0.5, 2.0)
	k.card(z + 28.0)
	k.put(Kit.S.CYL, Vector3(mx, y0 - box * 0.8 + 32.0, z + 22.0), Vector3(8.0, 9.0, 8.0), Kit.M.PAINT, {"tint": iron * 0.6, "wear": 0.4, "r": 1.4})
	for q in [-3.2, 3.2]:
		p.rope(Vector3(mx + float(q), y0 - box * 0.8 + 34.0, z + 22.0), Vector3(mx + float(q), foot - 118.0, z + 22.0), 0.8)
	k.uncard()

# 일곱 획으로 된 숫자판. at 은 첫 숫자의 왼쪽 위, h 는 숫자의 키다. 켜진 획만 빛난다.
func seven(text: String, at: Vector3, h: float, col: Color, power: float) -> void:
	const ON: Array = ["1110111", "0010010", "1011101", "1011011", "0111010", "1101011", "1101111", "1010010", "1111111", "1111011"]
	var w: float = h * 0.52
	var t: float = h * 0.085
	k.card(at.z + 0.6)
	for i in text.length():
		var x: float = at.x + float(i) * h * 0.80
		var lit: String = ON[int(text[i])] if text[i] != " " else "0000000"
		var bars: Array = [[x + t, x + w - t, at.y - t * 0.5, at.y + t * 0.5], [x - t * 0.5, x + t * 0.5, at.y + t, at.y + h * 0.5 - t * 0.6], [x + w - t * 0.5, x + w + t * 0.5, at.y + t, at.y + h * 0.5 - t * 0.6],
			[x + t, x + w - t, at.y + h * 0.5 - t * 0.5, at.y + h * 0.5 + t * 0.5], [x - t * 0.5, x + t * 0.5, at.y + h * 0.5 + t * 0.6, at.y + h - t], [x + w - t * 0.5, x + w + t * 0.5, at.y + h * 0.5 + t * 0.6, at.y + h - t],
			[x + t, x + w - t, at.y + h - t * 0.5, at.y + h + t * 0.5]]
		for j in 7:
			var b: Array = bars[j]
			var on: bool = lit[j] == "1"
			var keep: int = k.kind
			if on:
				k.kind = Kit.LENS
			k.block(Vector3(float(b[0]), float(b[2]), at.z), Vector3(float(b[1]), float(b[3]), at.z + 0.6), Kit.M.GLOW if on else Kit.M.PLAIN, {"tint": col if on else col * 0.05, "b": Vector4(power if on else 0.0, 0.0, 0.0, 0.0), "r": 0.1, "takes": false})
			k.kind = keep
	k.uncard()

# 깔판을 비닐로 감는 기계. 바닥의 둥근 판이 깔판을 돌리고, 기둥을 타는 비닐 두루마리가 오르내린다. x 는 둥근 판의 가운데다.
func wrapper(x: float, foot: float, z: float, dir: float = 1.0) -> void:
	var tint: Color = Color(0.110, 0.132, 0.124)
	k.card(z + 30.0)
	k.put(Kit.S.CYL, Vector3(x, foot - 2.6, z), Vector3(31.0, 1.8, 31.0), Kit.M.PLAIN, {"tint": Color(0.080, 0.092, 0.087), "r": 0.5, "b": Vector4(0.0, 0.0, 0.0, 1.0)})
	k.uncard()
	k.mass(Vector3(x - 21.0, foot - 62.0, z - 20.0), Vector3(x + 21.0, foot - 4.4, z + 20.0), {"sides": "lrt", "tol": 6.0})
	load_(0, x - 21.0, x + 21.0, foot - 4.4, z - 20.0, z + 20.0, 53.0, dice(Vector3(x, foot, z)))
	k.close()
	k.card(z + 21.0)      # 감다 만 비닐
	for i in 5:
		k.block(Vector3(x - 20.6, foot - 16.0 - 6.6 * float(i), z + 19.0), Vector3(x + 20.6, foot - 11.4 - 6.6 * float(i), z + 20.6), Kit.M.PLAIN, {"tint": Color(0.215, 0.235, 0.225) * (1.0 - 0.05 * float(i)), "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": false})
	k.uncard()
	var mx: float = x + 52.0 * dir
	k.solid(Vector3(minf(x + 30.0 * dir, mx + 12.0 * dir), foot - 5.0, z - 15.0), Vector3(maxf(x + 30.0 * dir, mx + 12.0 * dir), foot - SOLE, z + 15.0), Kit.M.PLAIN, {"tint": Color(0.080, 0.092, 0.087), "r": 0.8, "b": Vector4(0.0, 0.0, 0.0, 1.0)}, {"sides": "lrt"})
	k.solid(Vector3(mx - 6.0, foot - 92.0, z - 9.0), Vector3(mx + 6.0, foot - 5.0, z + 9.0), Kit.M.PAINT, {"tint": tint, "wear": 0.36, "r": 1.0, "b": Vector4(0.7, 0.0, 0.0, 0.0)}, {"sides": "lrt"})
	k.card(z + 11.0)
	p.plate(Vector3(mx - 13.0, foot - 54.0, z + 8.0), Vector3(mx + 9.0, foot - 30.0, z + 12.0), tint * 0.7, 0.5)
	k.put(Kit.S.CYL, Vector3(mx - 14.0 * dir, foot - 42.0, z + 8.0), Vector3(5.6, 13.0, 5.6), Kit.M.PLAIN, {"tint": Color(0.235, 0.255, 0.245), "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": false, "r": 0.6})
	p.cabinet(Vector3(mx - 5.0, foot - 84.0, z + 9.0), Vector3(mx + 9.0, foot - 62.0, z + 15.0), PANEL * 0.9)
	pilot(Vector3(mx + 2.0, foot - 77.0, z + 15.6), true)
	k.uncard()

# 컨베이어 구덩이의 끝을 덮는 얇은 무광 판. 구덩이 끝의 옆면 그림은 먼 자리에서 비스듬히 본 것이라 그 앞의 철판과 빗살판의 윗면이 한두 줄 딸려 담기는데,
# 그 자리에 높은 등이 거울처럼 되비치면 흰 실금으로 보인다. 윗면만 따로 굽는 판을 덮으면 그 자리가 옆면 그림에서 빠진다. 구덩이 쪽으로 6px 넘게 걸쳐야 한다.
# x 는 구덩이의 끝, way 는 바닥이 오른쪽으로 이어지면 1, 왼쪽으로 이어지면 -1 이다. edge 는 바닥의 앞 끝(z)
func pit_lip(x: float, gy: float, way: float, edge: float) -> void:
	var a: float = x - 7.0 if way > 0.0 else x - 5.2
	k.solid(Vector3(a, gy - 1.0, Parts.WELL.z - 4.4), Vector3(a + 12.2, gy - 0.5, edge - 1.0), Kit.M.PLAIN, {"tint": Color(0.128, 0.138, 0.132), "b": Vector4(0.0, 0.0, 0.0, 1.0), "takes": false}, {"sides": "t", "look": "floor"})

# ── 바닥 아래 ─────────────────────────────────────────────

# 바닥 아래의 전선 통로. 사다리꼴 받침(케이블 트레이) 두 단에 전선 묶음이 누워 방의 끝에서 끝까지 가고, 컨베이어의 전동기마다 한 가닥이 올라간다.
# lamp 는 등의 빛 묶음, fill 은 고인 빛의 묶음이다. fill 은 setting() 의 fog_lights 에 넣지 않는다.
# o: piers(바닥판을 받치는 기둥의 x 들), lamps([x, 세기]들), thick(66)
func gallery(map: Dictionary, lamp: int, fill: int, o: Dictionary = {}) -> void:
	const WALL: float = -58.0
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = MapData.ground_y(map) + float(o.get("thick", 66.0))
	var deep: float = foot + 420.0
	var was: String = k.zone
	k.zone = "low"
	k.block(Vector3(-400.0, foot - 6.0, WALL - 40.0), Vector3(wide + 200.0, deep, WALL), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.50, "b": Vector4(214.0, 96.0, 1.0, 1.0), "wear": 0.5, "seed": 131})
	for e in o.get("piers", []):
		var x: float = float(e)
		k.solid(Vector3(x - 20.0, foot, WALL), Vector3(x + 20.0, deep, -5.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.80, "b": Vector4(1000.0, 400.0, 0.5, 0.7), "wear": 0.9, "r": 1.6, "seed": 132}, {"sides": "lr"})
	var d := RandomNumberGenerator.new()
	d.seed = 137
	for row in [[foot + 25.0, 9], [foot + 47.0, 6]]:
		var y: float = float(row[0])
		k.card(-22.0)
		p.plate(Vector3(-400.0, y - 1.0, -24.0), Vector3(wide + 200.0, y + 6.0, -22.0), SHEET * 0.55, 0.4)
		for i in int(row[1]):
			var r: float = d.randf_range(1.5, 3.4)
			rod(Vector3(-400.0, y + 1.0 - r - 3.2 * float(i % 3), -26.0 - 4.4 * float(i / 3) - float(i % 3)), Vector3(wide + 200.0, y + 1.0 - r - 3.2 * float(i % 3), -26.0 - 4.4 * float(i / 3) - float(i % 3)), r,
				[Color(0.026, 0.027, 0.028), Color(0.050, 0.053, 0.050), Color(0.036, 0.046, 0.052), Color(0.066, 0.050, 0.040)][i % 4], Kit.M.PLAIN, {"takes": false, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
		var hx: float = -372.0
		while hx < wide + 200.0:      # 바닥판에서 내려온 봉이 받침을 매단다
			dull(Vector3(hx, foot, -21.4), Vector3(hx, y + 8.0, -21.4), 1.0)
			p.plate(Vector3(hx - 3.0, y + 5.0, WALL), Vector3(hx + 3.0, y + 8.6, -20.6), DEEP * 1.6, 0.5)
			hx += d.randf_range(118.0, 190.0)
		k.uncard()
	k.card(-19.0)
	for e in map.get("conveyors", []):      # 전동기로 올라가는 전선관
		var c: Dictionary = e
		var at: float = (float(c["x2"]) - 84.0) if float(c.get("dir", 1)) > 0.0 else (float(c["x1"]) + 84.0)
		post(at, foot - 2.0, foot + 26.0, -19.0, 2.6, SHEET * 0.6, Kit.M.GALV)
		p.cabinet(Vector3(at - 11.0, foot + 5.0, -21.0), Vector3(at + 11.0, foot + 21.0, -14.0), MACHINE * 1.7)
	k.uncard()
	for e in o.get("lamps", []):
		p.tube(Vector3(float(e[0]), foot + 4.6, -8.0), 18.0, float(e[1]), lamp, WHITE)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:      # 고인 빛. 등과 등 사이에서도 전선이 이어져 보인다
		k.rect_light(Vector3(-460.0 + 293.4 * float(i), foot + 18.0, 64.0), Vector3(146.7, 0.0, 0.0), Vector3(0.0, 9.4, 3.5), Vector3(0.0, 0.35, -0.94), WHITE, 0.34, 46.0, 64.0, fill)
	k.zone = was
