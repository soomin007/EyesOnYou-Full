extends "res://tools/bake/parts/Common.gd"

# 하수도와 배수 펌프장의 부품. 정문 외벽의 배수 구조물에도 쓴다.
#     var wt: RefCounted = Water.new(kit)
#     wt.brick_arch(640.0, 560.0, -240.0, 70.0, 20.0, 160.0)
#
# 물은 거울처럼 뒤의 벽과 등을 비춘다. 바닥 높이의 물이 비추는 것은 수면에서 약 70px 위까지의 벽과 낮은 등이다. 물 바로 위에 등이나 밝은 벽을 두어야 반짝인다.
# 치수의 근거: 볼류트 케이싱은 혀에서 목으로 갈수록 굵어지고 위아래로 갈라진다(KSB). 벽돌 하수도는 두세 겹의 고리로 쌓는다.

const BRICK: Color = Color(0.118, 0.095, 0.083)
const MOSSY: Color = Color(0.050, 0.066, 0.030)
const WHITE: Color = Color(0.235, 0.245, 0.232)      # 부서진 물의 흰빛

# ── 물 ────────────────────────────────────────────────────

# 고인 물이나 천천히 흐르는 물. y 는 수면이다. 앞면에는 물의 단면이 보인다.
# 그림은 잔잔하게 굽는다. 움직임은 게임 쪽 셰이더가 얹는다.
# o: flow(물결 0.5), foam(거품 0), along(흐르는 쪽이 앞뒤인가. false), deep(깊이 60), tint(물의 빛깔), wall(뒷벽의 z. 적으면 물이 차 있던 자국을 남긴다), gloss(되비추는 세기 0.26)
func water(x0: float, x1: float, y: float, z0: float, z1: float = 8.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.010, 0.014, 0.013))
	var deep: float = float(o.get("deep", 60.0))
	k.block(Vector3(x0, y, z0), Vector3(x1, y + 3.0, z1), Kit.M.WATER, {"tint": tint, "takes": true, "b": Vector4(float(o.get("flow", 0.5)), float(o.get("foam", 0.0)), 1.0 if bool(o.get("along", false)) else 0.0, float(o.get("gloss", 0.26)))})
	k.block(Vector3(x0, y + 2.0, z0), Vector3(x1, y + deep, z1 - 0.4), Kit.M.PLAIN, {"tint": tint * 0.8, "takes": false, "b": Vector4(0.0, 0.0, 0.0, 0.0)})
	if o.has("wall"):
		var c: float = (x0 + x1) * 0.5
		var h: float = (x1 - x0) * 0.5
		k.mark(Kit.K.TIDE, Vector3(c, y - 12.0, float(o["wall"])), Vector2(h, 16.0), Kit.F.WALL, Color(0.20, 0.185, 0.145), 0.7)
		k.mark(Kit.K.MOSS, Vector3(c, y - 9.0, float(o["wall"])), Vector2(h, 13.0), Kit.F.WALL, MOSSY, 0.9, Vector4(1.0, 0.7, 0.0, 0.0))
	settle(was)

# 관이나 턱에서 떨어지는 물줄기와, 떨어진 자리의 거품. (x, y0, z) 는 물이 턱을 넘는 자리, y1 은 수면이다. 여러 올이 앞으로 조금 뛰어나왔다가 모이며 떨어진다.
# half 는 물줄기의 반 너비다. 거품은 수면이 되는 물(takes 가 켜진 것)에 얼룩으로 남는다.
func fall(x: float, y0: float, y1: float, z: float, half: float = 5.0) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x, y0, z))
	var n: int = maxi(3, int(half * 0.9))
	var look: Dictionary = {"tint": Color(0.10, 0.10, 0.10), "takes": false, "b": Vector4(0.75, 1.0, 1.0, 0.0)}
	for i in n:
		var t: float = 2.0 * (float(i) + 0.5) / float(n) - 1.0
		var r: float = half / float(n) * d.randf_range(1.0, 1.7)
		var jump: float = d.randf_range(5.0, 8.5)
		var a := Vector3(x + t * half, y0 - 0.6, z - 6.0)
		var b := Vector3(x + t * half * 0.94, y0 + 1.6, z + jump * 0.42)
		var c := Vector3(x + t * half * 0.82, y0 + 15.0, z + jump * 0.80)
		var e := Vector3(x + t * half * 0.62 + d.randf_range(-0.8, 0.8), y1 + 1.0, z + jump)
		k.bar(Kit.S.CYL, a, b, r, 1.2, Kit.M.WATER, look)
		k.bar(Kit.S.CYL, b, c, r, 1.2, Kit.M.WATER, look)
		if e.y > c.y + 2.0:
			k.bar(Kit.S.CYL, c, e, r, 1.2, Kit.M.WATER, look)
	k.mark(Kit.K.FOAM, Vector3(x, y1, z + 7.0), Vector2(half * 2.4 + 12.0, half * 1.8 + 12.0), Kit.F.TOP, WHITE, 1.0, Vector4(8.0, 0.0, 0.0, 0.0))
	settle(was)

# 벽을 타고 흐르는 물의 얇은 막. 벽에 얼룩으로 입히므로 벽이 얼룩을 받는 것이어야 한다. z 는 벽면, much 는 물의 양(0~1)이다.
func sheet(x: float, y0: float, y1: float, z: float, half: float, much: float = 0.7) -> void:
	var was: int = k._p.size()
	k.mark(Kit.K.STREAM, Vector3(x, (y0 + y1) * 0.5, z), Vector2(half, (y1 - y0) * 0.5), Kit.F.WALL, WHITE, 1.0, Vector4(much, 0.0, 0.0, 0.0))
	settle(was)

# ── 관과 굴의 입구 ────────────────────────────────────────

# 벽에서 튀어나온 둥근 관의 끝. 속은 검고, 아래로 물때가 흘러 있다. x, y 는 관의 가운데, z 는 벽면이다.
# o: out(벽에서 나온 길이 16), mat(Kit.M.CONCRETE 또는 IRON), tint, grille(쇠창살. false), flap(덮개. -1 이면 없음, 0~70 은 들린 각도), drip(물줄기가 떨어질 수면의 y), stain(true)
func pipe_mouth(x: float, y: float, z: float, r: float = 26.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var out: float = float(o.get("out", 16.0))
	var mat: int = int(o.get("mat", Kit.M.CONCRETE))
	var tint: Color = o.get("tint", Parts.CONC_DARK if mat == Kit.M.CONCRETE else Color(0.080, 0.092, 0.090))
	var lie := Vector3(90.0, 0.0, 0.0)
	var wall: float = clampf(r * 0.14, 3.0, 6.0)
	k.put(Kit.S.TUBE, Vector3(x, y, z + out * 0.5 - 2.0), Vector3(r + wall, out * 0.5 + 2.0, r + wall), mat, {"rot": lie, "tint": tint, "r": 1.0, "wear": 0.8, "a": Vector4(wall, 0.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.8, 0.7)})
	k.put(Kit.S.TUBE, Vector3(x, y, z + 1.6), Vector3(r + wall + 6.0, 2.0, r + wall + 6.0), mat, {"rot": lie, "tint": tint * 0.8, "r": 0.8, "wear": 0.8, "a": Vector4(7.0, 0.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.8, 0.7)})
	disc(Vector3(x, y, z + 0.3), r + 0.6, 0.5, Kit.M.PLAIN, HOLE)
	if bool(o.get("grille", false)):
		var n: int = maxi(3, int(r / 5.0))
		for i in n:
			var gx: float = r * (2.0 * (float(i) + 0.5) / float(n) - 1.0)
			var gh: float = sqrt(maxf(r * r - gx * gx, 1.0))
			rod(Vector3(x + gx, y - gh, z + out - 4.0), Vector3(x + gx, y + gh, z + out - 4.0), 1.1, RUSTY * 0.8, Kit.M.RUST)
		rod(Vector3(x - r, y - r * 0.1, z + out - 5.6), Vector3(x + r, y - r * 0.1, z + out - 5.6), 1.2, RUSTY * 0.8, Kit.M.RUST)
	var flap: float = float(o.get("flap", -1.0))
	if flap >= 0.0:      # 되밀리는 물을 막는 덮개. 위의 경첩에 매달려 제 무게로 닫힌다
		var q := Quaternion(Vector3.RIGHT, deg_to_rad(-flap))
		var pin := Vector3(x, y - r - wall - 1.0, z + out + 2.0)
		k.put(Kit.S.CYL, pin + q * Vector3(0.0, r + wall, 0.6), Vector3(r + wall, 1.6, r + wall), Kit.M.IRON, {"quat": q * Quaternion(Vector3.RIGHT, PI * 0.5), "tint": Color(0.062, 0.062, 0.058), "b": Vector4(0.0, 0.0, 0.0, 0.7), "wear": 0.6})
		for s in [-0.42, 0.42]:
			k.put(Kit.S.BOX, pin + q * Vector3(r * float(s), r * 0.42, 2.8), Vector3(1.8, r * 0.52, 1.0), Kit.M.IRON, {"quat": q, "tint": Color(0.055, 0.055, 0.052), "b": Vector4(0.0, 0.0, 0.0, 0.7)})
			rod(pin + Vector3(r * float(s) - 3.0, 0.0, 0.0), pin + Vector3(r * float(s) + 3.0, 0.0, 0.0), 2.4, DARK)
	if o.has("drip"):
		fall(x, y + r * 0.96, float(o["drip"]), z + out + 0.6, maxf(r * 0.20, 2.8))
	if bool(o.get("stain", true)):
		k.mark(Kit.K.WET, Vector3(x, y + r + 34.0, z), Vector2(r * 0.8, 40.0), Kit.F.WALL, Color(0.050, 0.050, 0.044), 0.8, Vector4(9.0, 20.0, 0.0, 0.0))
		k.mark(Kit.K.MOSS, Vector3(x, y + r + 20.0, z), Vector2(r * 1.1, 26.0), Kit.F.WALL, MOSSY, 0.9, Vector4(-1.0, 0.8, 0.0, 0.0))
	settle(was)

# 벽을 뚫고 들어간 진짜 구멍. 속이 깊이 deep 까지 이어지고 바닥에 물이 고여 있다. 가운데에서 r + 20 까지의 벽을 이 조각이 대신한다. 대신한 네모를 돌려주므로 wall_with 의 gaps 에 넘긴다.
# o: deep(130), mat, tint, b, skin(벽의 재질값), wet(고인 물의 깊이 비율 0.3. 0 이면 마른 관), ring(테를 두르는가. true), open(끝이 트여 먼 풍경이 보이는가. false)
func bore(x: float, y: float, z: float, r: float = 38.0, o: Dictionary = {}) -> Rect2:
	var was: int = k._p.size()
	var deep: float = float(o.get("deep", 130.0))
	var mat: int = int(o.get("mat", Kit.M.CONCRETE))
	var w: float = r + 20.0
	var face: Dictionary = {"tint": o.get("tint", Parts.CONC_DARK), "a": Vector4(0.0, 0.0, r, 0.0), "b": o.get("b", Vector4(0.0, 0.0, 1.0, 0.8)), "takes": true}.merged(o.get("skin", {}), true)
	if bool(o.get("sliced", false)):
		return _sliced(x, y, z, r, deep, mat, face, o)
	k.put(Kit.S.HOLED, Vector3(x, y, z - 13.0), Vector3(w, w, 13.0), mat, face)      # 벽의 앞면이 되는 테와 그 뒤로 이어지는 속. 속은 원근 그림 한 장에 담는다
	k.put(Kit.S.HOLED, Vector3(x, y, z - 0.5 - deep * 0.5), Vector3(w, w, deep * 0.5 - 0.5), mat, face)
	if not bool(o.get("open", false)):
		k.block(Vector3(x - w, y - w, z - deep - 6.0), Vector3(x + w, y + w, z - deep), Kit.M.PLAIN, HOLE)
	if bool(o.get("ring", true)):
		k.put(Kit.S.ARCH, Vector3(x, y, z + 0.6), Vector3(r + 8.0, r + 8.0, 3.0), mat, {"tint": Parts.CONC_DARK * 0.8, "a": Vector4(8.0, 0.0, 0.0, 0.0), "r": 0.8, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.8)})
	var wet: float = float(o.get("wet", 0.3))
	if wet > 0.0:
		var wy: float = y + r * (1.0 - wet)
		var half: float = sqrt(maxf(r * r - (wy - y) * (wy - y), 1.0))
		k.block(Vector3(x - half, wy, z - deep), Vector3(x + half, wy + 2.0, z + 1.0), Kit.M.WATER, {"tint": Color(0.010, 0.014, 0.013), "takes": false, "b": Vector4(0.4, 0.0, 1.0, 0.0)})
		k.mark(Kit.K.MOSS, Vector3(x, y + r + 8.0, z), Vector2(r * 0.9, 16.0), Kit.F.WALL, MOSSY, 0.9, Vector4(-1.0, 0.8, 0.0, 0.0))
	settle(was, Rect2(x - r, y - r, r * 2.0, r * 2.0), z, deep)
	return Rect2(x - w, y - w, w * 2.0, w * 2.0)

# 속을 앞뒤로 썰어 저마다의 깊이에 둔 관. 원근 그림 한 장에 담은 속은 카메라가 300px 넘게 비켜서면 안쪽 벽이 드러나야 할 때 도리어 사라진다. 속이 밝은 관은 이쪽을 쓴다.
# 물은 wave 자리에 따로 놓이므로 게임에서 앞으로 흐른다.
func _sliced(x: float, y: float, z: float, r: float, deep: float, mat: int, face: Dictionary, o: Dictionary) -> Rect2:
	const RIM: float = 4.0
	var was: int = k._p.size()
	var w: float = r + 20.0
	k.put(Kit.S.HOLED, Vector3(x, y, z - 1.5), Vector3(w, w, 1.5), mat, face)
	k.block(Vector3(x - w, y - w, z - deep - 6.0), Vector3(x + w, y + w, z - deep), Kit.M.PLAIN, HOLE)
	settle(was)
	var cuts: Array[float] = [z - 3.0]
	while cuts[-1] > z - deep + 1.0:
		cuts.append(maxf(cuts[-1] - 12.0 * (1.0 + (z - cuts[-1]) / 260.0), z - deep))
	for s in [-1.0, 1.0]:
		var side: float = float(s)
		var edge: float = x + r * side
		var out: float = x + (r + RIM) * side
		var eye: float = clampf(edge - 780.0 * side, float(k.view[0]) - 50.0, float(k.view[1]) + 50.0)
		if (edge - eye) * side < 70.0:      # 카메라가 다니는 어디에서도 보이지 않는 쪽
			continue
		for i in cuts.size() - 1:
			var mid: float = (cuts[i] + cuts[i + 1]) * 0.5
			k.fold(Vector2(minf(x, out), mid), Vector2(maxf(x, out), mid), y - r - RIM, y + r + RIM, eye)
			k.put(Kit.S.TUBE, Vector3(x, y, mid), Vector3(r + RIM, (cuts[i] - cuts[i + 1]) * 0.5, r + RIM), mat, face.merged({"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(RIM, 0.0, 0.0, 0.0)}, true))
			k.unfold()
	k.unseen()
	k.put(Kit.S.HOLED, Vector3(x, y, z - 3.0 - deep * 0.5), Vector3(w, w, deep * 0.5), mat, face.merged({"a": Vector4(0.0, 0.0, r + 2.0, 0.0)}, true))
	k.unfold()
	var wet: float = float(o.get("wet", 0.3))
	if wet > 0.0:
		var wy: float = y + r * (1.0 - wet)
		var half: float = sqrt(maxf(r * r - (wy - y) * (wy - y), 1.0))
		k.card(z - 3.2)
		k.block(Vector3(x - half, wy + 1.0, z - 5.0), Vector3(x + half, y + r + 3.0, z - 3.2), Kit.M.PLAIN, HOLE)      # 물의 속. 관의 턱에서 물을 앞에서 자른 면이다
		k.uncard()
		var at: String = k.zone
		k.zone = "wave"
		k.solid(Vector3(x - half, wy, z - deep), Vector3(x + half, wy + 2.0, z + 1.0), Kit.M.WATER, {"tint": Color(0.010, 0.014, 0.013), "takes": true, "b": Vector4(0.7, 0.3, 1.0, 0.40)}, {"sides": "t"})
		k.zone = at
	return Rect2(x - w, y - w, w * 2.0, w * 2.0)

# 벽돌 반원 아치. 겹겹이 세운 벽돌 고리와 이맛돌이 있고, 속은 벽돌로 쌓은 굴이다.
# x 는 가운데, y 는 바닥, z 는 벽면, r 은 안쪽 반지름, leg 는 곧은 기둥의 높이, deep 은 굴의 깊이다.
# 양옆으로 r + 34, 바닥에서 leg + r + 34 까지의 벽을 이 조각이 대신한다. 대신한 네모를 돌려주므로 wall_with 의 gaps 에 넘긴다.
# o: rings(고리의 수 2), tint, skin(벽의 재질값), wet(굴 바닥의 물. 바닥에서 잰 높이 7. 0 이면 마름), spill(물이 앞으로 흘러나온 거리 0), old(이맛돌이 빠진 정도. 0~1), end(굴 끝을 막는가. true)
func brick_arch(x: float, y: float, z: float, r: float = 64.0, leg: float = 18.0, deep: float = 170.0, o: Dictionary = {}) -> Rect2:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", (o.get("skin", {}) as Dictionary).get("tint", BRICK))
	var w: float = r + 34.0
	var h: float = (leg + r + 34.0) * 0.5
	var face: Dictionary = {"tint": tint, "seed": 37, "a": Vector4(0.0, h - leg, r, leg + 4.0), "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true}.merged(o.get("skin", {}), true)
	k.put(Kit.S.HOLED, Vector3(x, y - h, z - 13.0), Vector3(w, h, 13.0), Kit.M.BRICK, face)      # 벽의 앞면이 되는 테와 그 뒤로 이어지는 속
	k.put(Kit.S.HOLED, Vector3(x, y - h, z - 0.5 - deep * 0.5), Vector3(w, h, deep * 0.5 - 0.5), Kit.M.BRICK, face)
	var n: int = int(o.get("rings", 2))
	for i in n:
		var a: float = r + 9.0 * float(i)
		k.put(Kit.S.ARCH, Vector3(x, y - leg - (a + 9.0) * 0.5, z + 1.2 + 1.6 * float(i)), Vector3(a + 9.0, (a + 9.0) * 0.5, 2.6), Kit.M.BRICK, {"tint": tint * (1.12 - 0.10 * float(i)), "a": Vector4(8.7, a + 9.0, 0.0, 0.0), "r": 0.4, "b": Vector4(9.0, 5.6, 0.8, 0.6), "seed": 41 + i})
	var top: float = r + 9.0 * float(n)
	for s in [-1.0, 1.0]:      # 아치를 받는 돌과 그 밑의 기둥
		k.block(Vector3(x + (r + (top - r) * 0.5) * float(s) - (top - r) * 0.5 - 2.0, y - leg - 1.0, z - 4.0), Vector3(x + (r + (top - r) * 0.5) * float(s) + (top - r) * 0.5 + 2.0, y - leg + 6.0, z + 6.6), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.72, "r": 1.2, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.7)})
	if float(o.get("old", 0.0)) < 0.5:      # 이맛돌
		k.put(Kit.S.TAPER, Vector3(x, y - leg - r - (top - r) * 0.5 - 1.0, z + 3.0), Vector3(7.6, (top - r) * 0.5 + 4.0, 5.4), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "a": Vector4(1.0, 0.72, 0.0, 1.0), "r": 0.8, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6)})
	if bool(o.get("end", true)):
		k.block(Vector3(x - w, y - h * 2.0, z - deep - 6.0), Vector3(x + w, y + 4.0, z - deep), Kit.M.PLAIN, HOLE)
	var wet: float = float(o.get("wet", 7.0))
	k.block(Vector3(x - r - 2.0, y - 0.5, z - deep), Vector3(x + r + 2.0, y + 6.0, z + 4.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.5, "b": Vector4(0.0, 0.0, 1.0, 1.0)})
	if wet > 0.0:
		k.block(Vector3(x - r + 0.5, y - wet, z - deep), Vector3(x + r - 0.5, y, z + 3.0 + float(o.get("spill", 0.0))), Kit.M.WATER, {"tint": Color(0.010, 0.014, 0.013), "takes": false, "b": Vector4(0.8, 0.35, 1.0, 0.0)})
	k.mark(Kit.K.SALT, Vector3(x + r * 0.5, y - leg - r * 0.9, z), Vector2(r * 0.9, r * 0.6), Kit.F.WALL, Color(0.40, 0.39, 0.37), 0.6)
	k.mark(Kit.K.MOSS, Vector3(x, y - 13.0, z), Vector2(w, 18.0), Kit.F.WALL, MOSSY, 0.9, Vector4(1.0, 0.8, 0.0, 0.0))
	settle(was, Rect2(x - r, y - leg - r, r * 2.0, leg + r), z, deep)
	return Rect2(x - w, y - h * 2.0, w * 2.0, h * 2.0)

# 동심원 벽돌로 쌓은 합류정. 고리가 안쪽으로 갈수록 뒤로 물러나 깔때기처럼 보이고, 가운데의 관에서 물이 들어온다.
# x, y 는 가운데, z 는 벽면, r 은 바깥 반지름이다. 가운데에서 r + 24 까지의 벽을 대신하고, 그 네모를 돌려주므로 wall_with 의 gaps 에 넘긴다.
# o: collar(적으면 네모난 벽을 짓지 않고, 바깥 고리를 이만큼 뒤로 늘여 굽은 벽에 박힌 테로 만든다), rings(고리의 수 5), step(한 고리가 물러나는 깊이 15), thick(한 고리의 폭 15), tint, skin(벽의 재질값), core(가운데 관의 재질. Kit.M.CONCRETE), fall(물이 떨어질 수면의 y), flow(true 면 물이 게임에서 흘러내린다. 적지 않으면 벽에 묻은 물로 그린다)
func confluence(x: float, y: float, z: float, r: float = 150.0, o: Dictionary = {}) -> Rect2:
	var was: int = k._p.size()
	var n: int = int(o.get("rings", 5))
	var step: float = float(o.get("step", 15.0))
	var t: float = float(o.get("thick", 15.0))
	var tint: Color = o.get("tint", (o.get("skin", {}) as Dictionary).get("tint", BRICK))
	var w: float = r + 24.0
	var collar: float = float(o.get("collar", 0.0))
	if collar <= 0.0:
		k.put(Kit.S.HOLED, Vector3(x, y, z - 13.0), Vector3(w, w, 13.0), Kit.M.BRICK, {"tint": tint, "seed": 37, "a": Vector4(0.0, 0.0, r - 1.0, 0.0), "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true}.merged(o.get("skin", {}), true))
	for i in n:
		var a: float = r - t * float(i)
		var at: float = z + 2.0 - step * float(i)
		var tuck: float = 9.0 if i > 0 else 0.0      # 앞 고리의 뒤로 밀어 넣은 만큼. 카메라가 비켜서도 고리 사이가 벌어지지 않는다
		var deep: float = maxf(step + 16.0, collar if i == 0 else 0.0) * 0.5
		k.put(Kit.S.ARCH, Vector3(x, y, at - deep), Vector3(a + tuck, a + tuck, deep), Kit.M.BRICK, {"tint": tint * (1.20 - 0.09 * float(i)), "a": Vector4(t + 0.4 + tuck, 0.0, 0.0, 0.0), "r": 0.6, "seed": 51 + i, "b": Vector4(9.0, 7.4, 0.8 + 0.05 * float(i), 0.6), "takes": true})
	var c: float = r - t * float(n)
	var cz: float = z + 2.0 - step * float(n)
	k.put(Kit.S.TUBE, Vector3(x, y, cz - 30.0), Vector3(c + 0.6, 40.0, c + 0.6), int(o.get("core", Kit.M.CONCRETE)), {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.CONC_DARK * 0.7, "a": Vector4(5.0, 0.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 1.0, 0.9)})
	k.block(Vector3(x - r, y - r, cz - 78.0), Vector3(x + r, y + r, cz - 70.0), Kit.M.PLAIN, HOLE)
	var film: float = 2.6      # 고리의 가장 낮은 데에 고여 흐르는 물의 깊이
	k.block(Vector3(x - sqrt(2.0 * c * film * 2.0), y + c - film * 2.0, cz - 70.0), Vector3(x + sqrt(2.0 * c * film * 2.0), y + c, cz + 10.4), Kit.M.WATER, {"tint": Color(0.012, 0.016, 0.015), "takes": false, "b": Vector4(0.8, 0.5, 1.0, 0.20)})
	var flow: bool = bool(o.get("flow", false))
	if o.has("fall"):      # 관에서 나온 물이 고리의 턱마다 한 번씩 떨어지며 내려온다
		for i in n:
			var a: float = c + t * float(i)                 # 이 턱의 바닥(안쪽 고리의 안지름)
			var at: float = cz + step * float(i + 1)        # 이 고리의 앞면
			var half: float = sqrt(2.0 * a * film)
			if i > 0:
				k.block(Vector3(x - half * 0.94, y + a - film, at - step), Vector3(x + half * 0.94, y + a, at - 0.1), Kit.M.WATER, {"tint": Color(0.012, 0.016, 0.015), "takes": false, "b": Vector4(1.0, 0.8, 1.0, 0.0)})
			if flow:
				var keep: String = k.zone
				k.zone = "fall"
				fall(x + 2.0 * float(i % 2), y + a - film, y + a + t, at + 1.0, half * 1.1)
				k.zone = keep
			else:
				sheet(x + 2.0 * float(i % 2), y + a - film, y + a + t, at, half * 1.25, 0.72 + 0.05 * float(i))
		if flow:
			gush(x, y + r - 11.0, float(o["fall"]), z + 3.0, sqrt(2.0 * r * film) * 1.05)
		else:
			sheet(x, y + r - 1.0, float(o["fall"]) + 1.0, z, sqrt(2.0 * r * film) * 1.15, 0.95)
			k.mark(Kit.K.FOAM, Vector3(x, float(o["fall"]), z + 8.0), Vector2(62.0, 40.0), Kit.F.TOP, WHITE, 1.0, Vector4(9.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.MOSS, Vector3(x, y + r * 0.72, z + 2.0), Vector2(r * 0.8, r * 0.36), Kit.F.WALL, MOSSY, 0.9, Vector4(1.0, 0.8, 0.0, 0.0))
	k.mark(Kit.K.SALT, Vector3(x - r * 0.4, y - r * 0.5, z), Vector2(r * 0.9, r * 0.7), Kit.F.WALL, Color(0.40, 0.39, 0.37), 0.5)
	settle(was, Rect2(x - c, y - c, c * 2.0, c * 2.0), cz, 70.0)
	return Rect2(x - w, y - w, w * 2.0, w * 2.0)

# ── 둥근 벽돌 굴 ──────────────────────────────────────────

# 원통의 속을 길게 보는 면을 연다. (y, z) 는 원통의 축, r 은 반지름이고, 꼭대기(0도)에서 뒷벽(90도)으로 가며 일곱 면으로 나누어 저마다의 깊이로 움직이게 한다.
# 앞면 한 장으로 구우면 굽은 천장이 카메라를 따라 판자처럼 미끄러진다. k.unfold 로 닫는다.
func _arc(x0: float, x1: float, y: float, z: float, r: float, a0: float = 0.0, a1: float = 90.0) -> void:
	var knots: Array = []
	var sees: Array = []
	for i in 8:
		var a: float = deg_to_rad(lerpf(a0, a1, float(i) / 7.0))
		knots.append([y - r * cos(a), z - r * sin(a)])
		if i > 0:
			var m: float = deg_to_rad(lerpf(a0, a1, (float(i) - 0.5) / 7.0))
			var at := Vector2(y - r * cos(m), z - r * sin(m))
			sees.append([0.0, cos(m), sin(m) * (Kit.EYE_D - at.y) - cos(m) * at.x])      # 면이 눈 쪽을 보고 있을 때만 그린다
	k.folds.append({"a": Vector2.ZERO, "b": Vector2.ZERO, "y0": x0, "y1": x1, "eye": NAN, "knots": knots, "sees": sees, "zone": k.zone, "sprite": k.sprite})
	k._fold = k.folds.size() - 1

# 원통을 파낸 토막 하나. x0~x1, z0~z1, 위 끝 top 에서 아래 끝 low 까지의 상자에서 축이 (y, z) 이고 반지름이 r 인 원통을 뺀 것이다.
func _hollowed(x0: float, x1: float, z0: float, z1: float, top: float, low: float, axis: Vector2, r: float, mat: int, look: Dictionary) -> void:
	var at := Vector3((x0 + x1) * 0.5, (top + low) * 0.5, (z0 + z1) * 0.5)
	k.put(Kit.S.HOLED, at, Vector3((z1 - z0) * 0.5, (low - top) * 0.5, (x1 - x0) * 0.5), mat, look.merged({"rot": Vector3(0.0, 90.0, 0.0), "a": Vector4(at.z - axis.y, axis.x - at.y, r, 0.0)}, true))

# 둥글게 굽은 벽돌 천장. 뒷벽에서 꼭대기까지 원의 4분의 1이고 x 방향으로 길게 이어진다. (y, z) 는 원의 가운데, r 은 반지름이다. y 아래의 곧은 벽은 부르는 쪽이 z - r 에 세운다.
# o: thick(두께 40), mat(Kit.M.BRICK), skin(벽의 재질값), gaps(뚫을 네모의 배열. Rect2(x, z, 너비, 깊이)이고 throat 를 놓을 자리다)
func vault(x0: float, x1: float, y: float, z: float, r: float, o: Dictionary = {}) -> void:
	var look: Dictionary = skin(BRICK, Vector4(0.0, 0.0, 0.9, 0.7)).merged(o.get("skin", {}), true)
	var thick: float = float(o.get("thick", 40.0))
	var mat: int = int(o.get("mat", Kit.M.BRICK))
	var gaps: Array = o.get("gaps", [])
	var xs: Array[float] = [x0, x1]
	for e in gaps:
		var g: Rect2 = e
		xs.append(g.position.x)
		xs.append(g.end.x)
	xs.sort()
	_arc(x0, x1, y, z, r)
	for i in xs.size() - 1:
		if xs[i + 1] - xs[i] < 0.5:
			continue
		var from: float = z - r - thick
		for e in gaps:
			var g: Rect2 = e
			if g.position.x < (xs[i] + xs[i + 1]) * 0.5 and g.end.x > (xs[i] + xs[i + 1]) * 0.5:
				_hollowed(xs[i], xs[i + 1], from, g.position.y, y - r - thick, y, Vector2(y, z), r, mat, look)
				from = g.end.y
		_hollowed(xs[i], xs[i + 1], from, z, y - r - thick, y, Vector2(y, z), r, mat, look)
	k.unfold()

# 굽은 천장을 두른 벽돌 갈비 하나와 그것을 받는 벽기둥. x 는 가운데, foot 은 벽기둥이 닿는 y 다. 세로줄로 읽히므로 같은 간격으로 늘어놓지 않는다.
# o: half(반 폭 12), thick(천장에서 나온 두께 14), skin
func ringed(x: float, y: float, z: float, r: float, foot: float, o: Dictionary = {}) -> void:
	var look: Dictionary = skin(BRICK, Vector4(0.0, 0.0, 0.9, 0.7), 61).merged(o.get("skin", {}), true)
	var w: float = float(o.get("half", 12.0))
	var t: float = float(o.get("thick", 14.0))
	_arc(x - w, x + w, y, z, r - t)
	_hollowed(x - w, x + w, z - r - 4.0, z, y - r - 4.0, y, Vector2(y, z), r - t, Kit.M.BRICK, look)
	k.unfold()
	var was: int = k._p.size()
	k.block(Vector3(x - w, y - 0.5, z - r - 4.0), Vector3(x + w, foot, z - r + t), Kit.M.BRICK, look)
	settle(was)
	for s in [-1.0, 1.0]:
		crescent(x + w * float(s), float(s), y, z, r, t, Kit.M.BRICK, look)
	if o.has("front"):
		var end: float = o["front"]
		k.mass(Vector3(x - w, y - r - 2.0, z - 2.0), Vector3(x + w, y - r + t, end), {"sides": "blr"})
		k.block(Vector3(x - w, y - r - 2.0, z - 2.0), Vector3(x + w, y - r + t, end - 1.6), Kit.M.BRICK, look)
		k.block(Vector3(x - w, y - r - 2.0, end - 1.6), Vector3(x + w, y - r + t, end), Kit.M.PLAIN, {"tint": Color(0.020, 0.019, 0.018), "takes": false})
		k.close()

# 굽은 천장에서 t 만큼 나온 것의 옆면. 초승달처럼 휜 띠가 보여야 천장이 굽은 줄 안다. x 는 그 면이 있는 자리, side 는 면이 보는 쪽(1 이 오른쪽)이다. r 은 바깥 반지름이다.
func crescent(x: float, side: float, y: float, z: float, r: float, t: float, mat: int, look: Dictionary) -> void:
	var eye: float = clampf(x + 700.0 * side, float(k.view[0]) - 50.0, float(k.view[1]) + 50.0)
	if (eye - x) * side < 70.0:      # 카메라가 다니는 어디에서도 보이지 않는 쪽
		return
	k.fold(Vector2(x, z - r), Vector2(x, z), y - r, y + 1.0, eye)
	k.put(Kit.S.ARCH, Vector3(x - side, y - r * 0.5, z), Vector3(r, r * 0.5, 1.0), mat, look.merged({"rot": Vector3(0.0, 90.0, 0.0), "a": Vector4(t, r, -1.0, 0.0)}, true))      # 앞쪽 반은 없는 것이다. 남겨 두면 고리가 카메라 앞을 가로지른다
	k.unfold()

# 벽을 뚫고 깊이 들어간 벽돌 굴. brick_arch 와 달리 속이 깊어, 굽은 면을 앞뒤로 썰어 저마다의 깊이에 둔다. 굴의 끝은 트여 있으므로 그 너머는 부르는 쪽이 세운다.
# x 는 가운데, y 는 굴의 바닥, z0 은 벽면, z1 은 굴의 끝, r 은 안쪽 반지름, leg 는 곧은 벽의 높이다.
# 양옆으로 r + 44, 바닥에서 leg + r + 44 까지의 벽을 이 조각이 대신한다. 대신한 네모를 돌려주므로 wall_with 의 gaps 에 넘긴다.
# o: rings(앞면에 두른 벽돌 고리의 수 3), stone(색을 적으면 벽돌 고리 대신 다듬은 돌로 테를 두른다. 너비는 rings x 9), skin(벽의 재질값), tint(고리의 색), step(앞쪽 토막의 길이 12. 깊을수록 저절로 길어진다), foot(굴 벽의 아래 끝. 물이 고인 굴이면 수면을 적는다. 적지 않으면 y)
func tunnel(x: float, y: float, z0: float, z1: float, r: float, leg: float, o: Dictionary = {}) -> Rect2:
	const RIM: float = 4.0
	var was: int = k._p.size()
	var foot: float = float(o.get("foot", y))
	var look: Dictionary = skin(BRICK, Vector4(0.0, 0.0, 0.9, 0.7)).merged(o.get("skin", {}), true)
	var tint: Color = o.get("tint", look["tint"])
	var w: float = r + 44.0
	var h: float = (leg + r + 44.0) * 0.5
	var cy: float = y - leg
	k.put(Kit.S.HOLED, Vector3(x, y - h, z0 - 1.5), Vector3(w, h, 1.5), Kit.M.BRICK, look.merged({"a": Vector4(0.0, h - leg, r, leg + 4.0)}, true))
	var n: int = int(o.get("rings", 3))
	if o.has("stone"):      # 벽돌 고리 대신 다듬은 돌을 부채꼴로 세운 테 하나
		var thick: float = 9.0 * float(n)
		k.put(Kit.S.ARCH, Vector3(x, cy - (r + thick) * 0.5, z0 + 2.0), Vector3(r + thick, (r + thick) * 0.5, 4.6), Kit.M.BRICK, {"tint": o["stone"], "a": Vector4(thick - 0.3, r + thick, 0.0, 0.0), "r": 1.0, "b": Vector4(thick * 1.6, 23.0, 0.5, 0.25), "wear": 0.34, "seed": 77, "takes": true})
	for i in (0 if o.has("stone") else n):
		var a: float = r + 9.0 * float(i)
		k.put(Kit.S.ARCH, Vector3(x, cy - (a + 9.0) * 0.5, z0 + 1.4 + 1.8 * float(i)), Vector3(a + 9.0, (a + 9.0) * 0.5, 3.0), Kit.M.BRICK, {"tint": tint * (1.20 - 0.10 * float(i)), "a": Vector4(8.7, a + 9.0, 0.0, 0.0), "r": 0.4, "b": Vector4(9.0, 5.6, 0.6, 0.6), "wear": 0.5, "seed": 71 + i, "takes": true})
	var top: float = r + 9.0 * float(n)
	for s in [-1.0, 1.0]:      # 아치를 받는 돌
		var c: float = x + (r + top) * 0.5 * float(s)
		k.block(Vector3(c - (top - r) * 0.5 - 2.0, cy - 1.0, z0 - 4.0), Vector3(c + (top - r) * 0.5 + 2.0, cy + 9.0, z0 + 7.4), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.74, "r": 1.2, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true})
	k.put(Kit.S.TAPER, Vector3(x, cy - (r + top) * 0.5 - 1.0, z0 + 4.0), Vector3(9.0, (top - r) * 0.5 + 5.0, 6.4), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.82, "a": Vector4(1.0, 0.74, 0.0, 1.0), "r": 0.8, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6)})      # 이맛돌
	settle(was)
	var cuts: Array[float] = [z0 - 3.0]
	while cuts[-1] > z1 + 1.0:
		cuts.append(maxf(cuts[-1] - float(o.get("step", 12.0)) * (1.0 + (z0 - cuts[-1]) / 260.0), z1))
	for s in [-1.0, 1.0]:
		var side: float = float(s)
		var edge: float = x + r * side
		var out: float = x + (r + RIM) * side
		var eye: float = clampf(edge - 780.0 * side, float(k.view[0]) - 50.0, float(k.view[1]) + 50.0)
		if (edge - eye) * side < 70.0:      # 카메라가 다니는 어디에서도 보이지 않는 쪽
			continue
		for i in cuts.size() - 1:
			var mid: float = (cuts[i] + cuts[i + 1]) * 0.5
			k.fold(Vector2(minf(x, out), mid), Vector2(maxf(x, out), mid), cy - r - RIM, foot, eye)
			k.put(Kit.S.ARCH, Vector3(x, cy - (r + RIM) * 0.5, mid), Vector3(r + RIM, (r + RIM) * 0.5, (cuts[i] - cuts[i + 1]) * 0.5), Kit.M.BRICK, look.merged({"a": Vector4(RIM, r + RIM, 0.0, 0.0)}, true))
			if leg > 0.5:
				k.block(Vector3(minf(edge, out), cy, cuts[i + 1]), Vector3(maxf(edge, out), foot, cuts[i]), Kit.M.BRICK, look)
			k.unfold()
	k.unseen()      # 빛을 막는 벽의 속. 구멍을 조금 크게 뚫어 토막의 안쪽 면이 드러나게 한다
	k.put(Kit.S.HOLED, Vector3(x, y - h, (z0 - 3.0 + z1) * 0.5), Vector3(w, h, (z0 - 3.0 - z1) * 0.5), Kit.M.BRICK, look.merged({"a": Vector4(0.0, h - leg, r + 2.0, leg + 4.0)}, true))
	k.unfold()
	return Rect2(x - w, y - h * 2.0, w * 2.0, h * 2.0)

# 곧게 선 둥근 우물의 뒤쪽 반. (x, z) 는 우물의 가운데, r 은 안쪽 반지름, face 는 우물이 뚫린 벽의 앞면이다. 벽에 난 왼쪽 끝부터 오른쪽 끝까지를
# 세로로 n 조각 내어 저마다의 깊이로 움직이게 한다. 카메라가 오르내릴 때 벽돌의 줄이 둥글게 휘어 우물로 읽힌다.
# rows 는 위에서부터 쌓은 층이다. 하나가 [윗면 y, 재질, 재질값]이고, 다음 층의 윗면까지(마지막은 y1 까지) 그 재질이다.
# hole 은 앞뒤로 뚫린 둥근 구멍 Vector3(x, y, 반지름)이다. 관이 들어오는 자리에 뚫고, 그 테두리는 confluence 의 collar 가 가린다.
# 조각들의 앞면 z 를 겹치지 않게 모아 돌려준다. 굽은 벽 전체에 이어지는 얼룩은 이 z 마다 같은 자리에 하나씩 적으면 된다.
func well(x: float, z: float, r: float, y1: float, face: float, rows: Array, n: int = 12, thick: float = 30.0, hole: Vector3 = Vector3.ZERO) -> Array[float]:
	var fronts: Array[float] = []
	var a0: float = asin(clampf((z - face) / r, 0.0, 1.0))
	for i in n:
		var u: float = lerpf(a0, PI - a0, float(i) / float(n))
		var v: float = lerpf(a0, PI - a0, float(i + 1) / float(n))
		var from := Vector2(x - r * cos(u), z - r * sin(u))
		var to := Vector2(x - r * cos(v), z - r * sin(v))
		var over: Vector2 = (to - from).normalized() * 3.0      # 이웃한 면과 조금씩 겹쳐야 사이로 뒤가 비치지 않는다
		var lo := Vector2(minf(from.x, to.x), minf(from.y, to.y)) - Vector2(thick if from.x < x else 14.0, thick)      # 안쪽 끝도 넉넉히 넘긴다. 딱 맞추면 비켜선 눈에 토막의 잘린 면이 검은 세로줄로 보인다
		var hi := Vector2(maxf(from.x, to.x), maxf(from.y, to.y)) + Vector2(thick if to.x > x else 14.0, 4.0)
		if fronts.all(func(v_: float) -> bool: return absf(v_ - hi.y) > 8.0):
			fronts.append(hi.y)
		var cut := Vector2(hole.y - hole.z - 6.0, hole.y + hole.z + 6.0) if hole.z > 0.0 and hi.x > hole.x - hole.z and lo.x < hole.x + hole.z else Vector2(INF, INF)
		k.fold(from - over, to + over, float(rows[0][0]), y1)
		for j in rows.size():
			var e: Array = rows[j]
			var below: float = float(rows[j + 1][0]) if j + 1 < rows.size() else y1
			for part in [Vector2(float(e[0]), minf(below, cut.x)), Vector2(maxf(float(e[0]), cut.y), below)]:
				var span: Vector2 = part
				if span.y - span.x < 1.0:
					continue
				var at := Vector3((lo.x + hi.x) * 0.5, (span.x + span.y) * 0.5, (lo.y + hi.y) * 0.5)
				k.put(Kit.S.HOLED, at, Vector3((hi.x - lo.x) * 0.5, (hi.y - lo.y) * 0.5, (span.y - span.x) * 0.5), int(e[1]), (e[2] as Dictionary).merged({"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(x - at.x, z - at.z, r, 0.0)}, true))
			if cut.x < INF and hole.y >= float(e[0]) and hole.y < below:      # 구멍이 지나는 높이는 곧은 판으로 막고 그 판에 구멍을 낸다. 굽은 벽과는 2px 안에서 만난다
				var way: Vector2 = (to - from).normalized()
				var out := Vector2(-way.y, way.x)
				var mid: Vector2 = (from + to) * 0.5 - out * (thick * 0.5 + 1.7)
				k.put(Kit.S.HOLED, Vector3(mid.x, hole.y, mid.y), Vector3((to - from).length() * 0.5 + 14.0, hole.z + 6.5, thick * 0.5), int(e[1]), (e[2] as Dictionary).merged({"rot": Vector3(0.0, rad_to_deg(atan2(-way.y, way.x)), 0.0), "a": Vector4((hole.x - mid.x) / way.x, 0.0, hole.z / way.x, 0.0)}, true))
		k.unfold()
	return fronts

# 가시가 난 철판 발판. 가시 자리에는 철판을 접어 만든 통을 판에 끼우고 그 속에 가시를 세운다. 받침은 부르는 쪽이 놓는다. spikes 는 배치 자료의 가시들이다.
func spiked(x0: float, x1: float, y: float, z0: float, z1: float, spikes: Array) -> void:
	const TRAY: float = 17.0
	var was: int = k._p.size()
	var grooves: Array = []
	var x: float = x0
	for e in teeth_on(spikes, x0, x1, y):
		var h: Rect2 = _groove(e, x0, x1, z0, z1)
		grooves.append(h)
		var a: float = h.position.x - 6.0 if h.position.x - 22.0 > x else x
		var b: float = h.end.x + 6.0
		if a > x + 1.0:
			_deck(x, a, y, z0, z1, {"lip": false, "solid": true})
		var cast: Dictionary = {"tint": DARK, "wear": 0.7, "r": 0.4, "b": Vector4(0.8, 0.0, 0.0, 0.5)}
		var m: int = _open(Vector3(a, y, z0), Vector3(b, y + TRAY, z1), {"sides": "blrt", "hollow": true})
		var whole: Array[Vector4] = [Vector4(a, b, z0, z1)]
		for c in _notched(whole, [h]):
			k.block(Vector3(c.x, y, c.z), Vector3(c.y, y + TRAY, c.w), Kit.M.PAINT, cast)
		k.block(Vector3(h.position.x, y + GROOVE + 3.2, h.position.y), Vector3(h.end.x, y + TRAY, z1), Kit.M.PAINT, cast)
		_shut()
		_teeth(e, h, y, m)
		x = b
	if x1 > x + 1.0:
		_deck(x, x1, y, z0, z1, {"lip": false, "solid": true})
	_lips(x0, x1, grooves, y, 3.6, z1, 0.18)
	settle(was)

# 턱을 넘어 쏟아지는 물. fall 과 같은 물줄기를 zone 이 fall 인 자리에 지어 게임이 아래로 흘려 보내게 하고, 거품은 pool 자리의 수면에 남긴다.
func gush(x: float, y0: float, y1: float, z: float, half: float, pool: String = "wave") -> void:
	var keep: String = k.zone
	k.zone = "fall"
	fall(x, y0, y1, z, half)
	k.zone = pool
	k.mark(Kit.K.FOAM, Vector3(x, y1, z + 7.0), Vector2(half * 1.9 + 12.0, half * 1.1 + 12.0), Kit.F.TOP, WHITE * 2.6, 1.0, Vector4(8.0, 0.0, 0.0, 0.0))
	k.zone = keep

# ── 천장의 구멍 ───────────────────────────────────────────

# 길가의 빗물받이 격자. 천장에 박힌 쇠격자이고, 위의 가로등빛이 비스듬히 들어 살의 그림자가 바닥까지 떨어진다.
# y 는 천장의 아랫면이다. 부르는 쪽은 x0~x1, z0~z1 의 천장을 비워 둔다. 비워 둔 곳 위로 두께 up 의 목이 생긴다.
# o: up(천장의 두께 26), power(위의 등 2600), lean(빛이 옆으로 기운 정도. 양수면 오른쪽 아래로 0.2), back(뒤로 기운 정도 0.16. 뒷벽을 훑어 살의 그림자가 벽에도 진다), group(1), leaf(걸린 낙엽. true)
func drain_grate(x0: float, x1: float, y: float, z0: float, z1: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var up: float = float(o.get("up", 26.0))
	var c := Vector3((x0 + x1) * 0.5, y - up, (z0 + z1) * 0.5)
	k.put(Kit.S.GRATE, c + Vector3(0.0, 2.4, 0.0), Vector3((x1 - x0) * 0.5 + 3.0, 2.4, (z1 - z0) * 0.5 + 3.0), Kit.M.IRON, {"tint": Color(0.060, 0.062, 0.060), "wear": 0.6, "a": Vector4(7.2, 1.5, 24.0, 1.6), "b": Vector4(0.0, 0.0, 0.0, 0.7)})
	for e in [Vector4(x0 - 6.0, z0 - 6.0, x0, z1 + 6.0), Vector4(x1, z0 - 6.0, x1 + 6.0, z1 + 6.0), Vector4(x0, z0 - 6.0, x1, z0), Vector4(x0, z1, x1, z1 + 6.0)]:      # 목의 네 벽
		var v: Vector4 = e
		k.block(Vector3(v.x, y - up, v.y), Vector3(v.z, y + 0.6, v.w), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.7, "r": 0.6, "b": Vector4(0.0, 0.0, 1.0, 1.0)})
	if bool(o.get("leaf", true)):
		var d: RandomNumberGenerator = dice(c)
		for i in 4:
			k.put(Kit.S.BUSH, Vector3(d.randf_range(x0, x1), y - up + 5.0, d.randf_range(z0, z1)), Vector3(d.randf_range(5.0, 11.0), 2.6, 5.0), Kit.M.LEAF, {"tint": Color(0.040, 0.034, 0.022), "a": Vector4(5.0, 1.0, 0.2, 2.6), "takes": false})
	var power: float = float(o.get("power", 2600.0))
	if power > 0.0:
		var dir := Vector3(float(o.get("lean", 0.2)), 1.0, -float(o.get("back", 0.16))).normalized()
		k.rect_light(c - dir * 210.0, Vector3(7.0, 0.0, 0.0), Vector3(0.0, 0.0, 7.0), dir, AMBER, power, 9.0 + rad_to_deg(atan((x1 - x0) * 0.5 / 210.0)), 18.0 + rad_to_deg(atan((x1 - x0) * 0.5 / 210.0)), int(o.get("group", 1)))
	settle(was)

# 열린 맨홀에서 곧게 떨어지는 빛 한 줄기. y 는 천장의 아랫면이고, 위로 up 만큼 벽돌 목이 있다. 부르는 쪽은 반지름 r 만큼 천장을 비워 둔다.
# 곧게 떨어지면 바닥에만 둥근 자국이 생기고 줄기는 거의 보이지 않는다. 벽 쪽으로 조금 기울이면(back 0.12) 빛이 벽을 길게 훑어 줄기로 읽힌다. 세로 방에서는 이쪽을 쓴다.
# 기울인 빛은 벽에 비스듬히 닿아 약하므로 power 를 크게 준다(깊이 900px 의 벽이 밝게 읽히는 값이 180000 이다).
# o: up(60), power(3200), spread(빛줄기의 벌어진 각 5), lean 과 back(1px 내려갈 때 옆과 벽 쪽으로 가는 양. 0), group(1), rungs(목의 디딤쇠. true)
func light_well(x: float, y: float, z: float, r: float = 13.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var up: float = float(o.get("up", 60.0))
	k.put(Kit.S.TUBE, Vector3(x, y - up * 0.5, z), Vector3(r + 7.0, up * 0.5 + 1.0, r + 7.0), Kit.M.BRICK, {"tint": BRICK, "a": Vector4(7.0, 0.0, 0.0, 0.0), "b": Vector4(9.0, 5.6, 1.0, 0.7)})
	k.put(Kit.S.TUBE, Vector3(x, y - up - 1.0, z), Vector3(r + 5.0, 2.0, r + 5.0), Kit.M.IRON, {"tint": Color(0.060, 0.060, 0.058), "a": Vector4(5.0, 0.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.0, 0.8)})
	if bool(o.get("rungs", true)):
		var ry: float = y - 4.0
		while ry > y - up + 6.0:
			rung(x, ry, z - r + 0.6, 6.0)
			ry -= 10.0
	var spread: float = float(o.get("spread", 5.0))
	var dir := Vector3(float(o.get("lean", 0.0)), 1.0, -float(o.get("back", 0.0))).normalized()
	k.rect_light(Vector3(x, y - up * 0.5, z) - dir * (up * 0.5 + 160.0), Vector3(4.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.0), dir, AMBER, float(o.get("power", 3200.0)), spread, spread + 3.0, int(o.get("group", 1)))
	settle(was)

# 벽에 박은 디딤쇠 하나
func rung(x: float, y: float, z: float, half: float = 7.0, tint: Color = RUSTY) -> void:
	var was: int = k._p.size()
	rod(Vector3(x - half, y, z + 5.0), Vector3(x + half, y, z + 5.0), 1.0, tint * 0.9, Kit.M.RUST)
	for s in [-1.0, 1.0]:
		rod(Vector3(x + half * float(s), y, z), Vector3(x + half * float(s), y, z + 5.4), 1.0, tint * 0.9, Kit.M.RUST)
	settle(was)

# 벽에 줄지어 박은 디딤쇠. 몇 개는 빠지거나 삭아 자국만 남았다.
func rungs(x: float, y0: float, y1: float, z: float, half: float = 7.0) -> void:
	var was: int = k._p.size()
	var d: RandomNumberGenerator = dice(Vector3(x, y0, z))
	var y: float = y0
	while y < y1:
		if d.randf() > 0.08:
			rung(x, y, z, half)
		k.mark(Kit.K.RUN, Vector3(x + (half if d.randf() > 0.5 else -half), y + 10.0, z), Vector2(3.0, 11.0), Kit.F.WALL, Color(0.085, 0.052, 0.032), 0.6, Vector4(3.0, 0.3, 0.0, 0.0))
		y += 10.0
	settle(was)

# ── 턱과 구조물 ───────────────────────────────────────────

# 벽에서 내민 돌 턱. 넓적한 돌을 이어 놓고 아래에서 돌 까치발이 받친다. y 는 밟는 윗면, z0 은 벽면이다.
# o: thick(11, 가시가 있으면 24), tint, moss(true), broken(오른쪽 끝이 깨져 나갔는가. false), lip(true),
#    spikes(배치 자료의 가시들. 이 턱의 높이와 너비에 드는 것만 골라, 콘크리트 틀을 끼우고 도랑을 낸다)
func ledge(x0: float, x1: float, y: float, z0: float, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var teeth: Array = teeth_on(o.get("spikes", []), x0, x1, y)
	var grooves: Array = teeth.map(func(e: Dictionary) -> Rect2: return _groove(e, x0, x1, z0, z1))
	var t: float = float(o.get("thick", 24.0 if not teeth.is_empty() else 11.0))
	var tint: Color = o.get("tint", Parts.CONC_DARK * 0.82)
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z0))
	var frames: Array = []      # 가시의 도랑을 품은 콘크리트 틀의 양 끝. 턱의 끝에 바짝 붙으면 끝까지 틀로 채운다
	for g in grooves:
		var h: Rect2 = g
		var a: float = h.position.x - 10.0 if h.position.x - 34.0 > x0 else x0
		var b: float = h.end.x + 10.0 if h.end.x + 34.0 < x1 else x1
		frames.append(Vector2(a, b))
		var cast: Dictionary = {"tint": tint * 1.08, "r": 1.2, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.8), "takes": true}
		var m: int = _open(Vector3(a, y, z0), Vector3(b, y + t, z1), {"sides": "blrt", "hollow": true})
		var whole: Array[Vector4] = [Vector4(a, b, z0, z1)]
		for one in _notched(whole, [h]):
			k.block(Vector3(one.x, y, one.z), Vector3(one.y, y + t, one.w), Kit.M.CONCRETE, cast)
		k.block(Vector3(h.position.x, y + GROOVE + 3.2, h.position.y), Vector3(h.end.x, y + t, z1), Kit.M.CONCRETE, cast)
		_shut()
		_teeth(teeth[frames.size() - 1], h, y, m)
	var x: float = x0
	var laid: bool = false      # 이어진 돌들을 한 덩어리로 열어 윗면과 아랫면을 따로 굽는다. 앞면 한 장에 담으면 오르내리는 방에서 윗면이 비어 뒤의 벽이 비친다
	while x < x1 - 1.0:
		var stop: float = x1
		var skip: float = -1.0
		for f in frames:
			if x > f.x - 1.0 and x < f.y - 1.0:
				skip = f.y
			elif f.x > x:
				stop = minf(stop, f.x)
		if skip > 0.0:
			if laid:
				_shut()
			laid = false
			x = skip
			continue
		if not laid:
			_open(Vector3(x, y, z0), Vector3(stop, y + t, z1), {"sides": "tb" + ("l" if x < x0 + 1.0 else "") + ("r" if stop > x1 - 1.0 else ""), "tol": 4.0})
			laid = true
		var to: float = minf(x + d.randf_range(42.0, 78.0), stop)
		if stop - to < 24.0:
			to = stop
		var last: bool = to >= x1 - 0.5 and bool(o.get("broken", false))
		k.put(Kit.S.RAGGED if last else Kit.S.ROCK, Vector3((x + to) * 0.5, y + t * 0.5 + d.randf_range(0.0, 0.5), (z0 + z1) * 0.5), Vector3((to - x) * 0.5 - 0.4, t * 0.5, (z1 - z0) * 0.5), Kit.M.CONCRETE,
			{"tint": tint * d.randf_range(0.82, 1.10), "r": 1.2, "wear": 0.8, "a": Vector4(14.0, 9.0, 0.0, 0.0) if last else Vector4(2.2, 15.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.8, 0.8)})
		x = to
	if laid:
		_shut()
	if bool(o.get("lip", true)):
		_lips(x0 + 1.0, x1 - (16.0 if bool(o.get("broken", false)) else 1.0), grooves, y, 3.4, z1 + 0.2, 0.15)
	var deep: float = minf((z1 - z0) * 0.46, 64.0)
	var n: int = maxi(2, int((x1 - x0) / 74.0))
	for i in n:      # 돌 까치발
		var c: float = lerpf(x0 + 20.0, x1 - 20.0, float(i) / float(n - 1)) + (d.randf_range(-8.0, 8.0) if i > 0 and i < n - 1 else 0.0)
		for j in 3:
			var far: float = (z1 - z0 - 14.0) * (1.0 - 0.32 * float(j))
			k.block(Vector3(c - 7.0, y + t + deep * 0.333 * float(j) - 0.4, z0), Vector3(c + 7.0, y + t + deep * 0.333 * float(j + 1), z0 + far), Kit.M.CONCRETE, {"tint": tint * 0.62, "r": 2.2, "wear": 0.8, "b": Vector4(0.0, 0.0, 1.0, 0.9)})
	if bool(o.get("moss", true)):
		k.mark(Kit.K.MOSS, Vector3((x0 + x1) * 0.5, y + t - 1.0, z1 - 0.4), Vector2((x1 - x0) * 0.5, 7.0), Kit.F.WALL, MOSSY, 0.9, Vector4(1.0, 0.8, 0.0, 0.0))
		k.mark(Kit.K.WET, Vector3((x0 + x1) * 0.5, y + t + 26.0, z0), Vector2((x1 - x0) * 0.5, 32.0), Kit.F.WALL, Color(0.045, 0.045, 0.040), 0.7, Vector4(10.0, 24.0, 0.0, 0.0))
	settle(was)

# 외벽에 붙은 콘크리트 배수 구조물. 윗면을 밟을 수 있고, 앞면의 관에서 물이 나와 앞의 도랑으로 떨어진다.
# x0~x1 은 폭, y 는 윗면, foot 은 땅, z0 은 외벽의 면이다. o: r(관의 반지름 20), at(관의 x), tint, grille(true), drip(물이 닿는 y)
func headwall(x0: float, x1: float, y: float, foot: float, z0: float, z1: float = 6.4, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Parts.CONC_DARK * 0.85)
	var r: float = float(o.get("r", 20.0))
	var f: float = z1 - 9.0
	k.block(Vector3(x0 + 7.0, y + 7.0, z0), Vector3(x1 - 7.0, foot + 6.0, f), Kit.M.CONCRETE, {"tint": tint, "r": 1.6, "wear": 0.8, "b": Vector4(88.0, 60.0, 0.9, 0.8), "takes": true})
	k.block(Vector3(x0, y, z0), Vector3(x1, y + 9.0, z1), Kit.M.CONCRETE, {"tint": tint * 0.92, "r": 1.4, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.8), "takes": true})
	lip(x0 + 0.6, x1 - 0.6, y, 3.6, z1 + 0.25, 0.15)
	var c: float = float(o.get("at", (x0 + x1) * 0.5))
	var opt: Dictionary = {"out": 7.0, "grille": bool(o.get("grille", true))}
	if o.has("drip"):
		opt["drip"] = o["drip"]
	pipe_mouth(c, minf(foot - r - 9.0, y + 14.0 + r), f, r, opt)
	k.mark(Kit.K.MOSS, Vector3((x0 + x1) * 0.5, foot - 14.0, f), Vector2((x1 - x0) * 0.5, 20.0), Kit.F.WALL, MOSSY, 0.9, Vector4(1.0, 0.7, 0.0, 0.0))
	settle(was)

# 취수구의 걸름망. 비스듬히 세운 쇠살이 떠내려온 것을 거른다. y0 은 위, y1 은 아래(물속), z 는 살의 아래 끝이 놓이는 자리다.
# o: tilt(기운 각도 8. 살을 한 깊이에 담으므로 더 눕히면 카메라를 따라 살이 밀린다), gap(살 간격 7.4), junk(걸린 쓰레기의 y. 수면 높이를 적는다)
func trash_rack(x0: float, x1: float, y0: float, y1: float, z: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tilt: float = float(o.get("tilt", 8.0))
	var h: float = (y1 - y0) * 0.5
	var a: float = deg_to_rad(tilt)
	var c := Vector3((x0 + x1) * 0.5, y0 + h, z - tan(a) * h)
	var d: RandomNumberGenerator = dice(c)
	var gap: float = float(o.get("gap", 7.4))
	var n: int = maxi(2, int((x1 - x0) / gap))
	var hi := Vector3(0.0, y0, z - tan(a) * h * 2.0)
	var lo := Vector3(0.0, y1, z)
	k.card(z - tan(a) * (y1 - float(o.get("junk", y1 - h * 0.4))))      # 살이 서른 개라 하나하나 나누지 않는다. 물에 닿은 자리의 깊이로 한 장에 담는다
	for i in n:      # 쇠살. 몇은 빠졌고 몇은 떠내려온 것에 부딪혀 휘었다
		var bx: float = x0 + (float(i) + 0.5) * (x1 - x0) / float(n) + d.randf_range(-0.7, 0.7)
		var luck: float = d.randf()
		var up := Vector3(bx, 0.0, 0.0)
		if luck < 0.05:
			continue
		if luck < 0.17:
			var at: Vector3 = hi.lerp(lo, d.randf_range(0.35, 0.72)) + Vector3(bx + d.randf_range(-3.4, 3.4), 0.0, -d.randf_range(1.0, 6.0))
			bar(hi + up, at, 1.05, 2.6, Color(0.070, 0.058, 0.048), Kit.M.RUST)
			bar(at, lo + up, 1.05, 2.6, Color(0.070, 0.058, 0.048), Kit.M.RUST)
		else:
			bar(hi + up, lo + up, 1.05, 2.6, Color(0.070, 0.058, 0.048) * d.randf_range(0.8, 1.2), Kit.M.RUST)
	for t in [0.04, 0.34, 0.63, 0.94]:
		var at: Vector3 = hi.lerp(lo, float(t)) + Vector3(0.0, 0.0, 2.6)
		bar(at + Vector3(x0, 0.0, 0.0), at + Vector3(x1, 0.0, 0.0), 1.5, 1.5, Color(0.078, 0.062, 0.050), Kit.M.RUST)
	for x in [x0 - 3.0, x1 + 3.0]:
		p.beam(Vector3(float(x), y0 - 10.0, z - tan(a) * (h * 2.0 + 10.0) - 2.0), Vector3(float(x), y1, z - 2.0), 4.0, 4.4, RUSTY * 0.7, 0.8, 90.0, 1.1, 1.2)
	p.beam(Vector3(x0 - 6.0, y0 - 5.0, z - tan(a) * (h * 2.0 + 4.0) - 1.0), Vector3(x1 + 6.0, y0 - 5.0, z - tan(a) * (h * 2.0 + 4.0) - 1.0), 4.0, 4.4, RUSTY * 0.7, 0.8, 0.0, 1.1, 1.2)
	if o.has("junk"):
		var jy: float = float(o["junk"])
		var jz: float = z - tan(a) * (y1 - jy) + 3.0
		for i in int((x1 - x0) / 26.0):
			k.put(Kit.S.BUSH, Vector3(d.randf_range(x0 + 6.0, x1 - 6.0), jy - d.randf_range(-1.0, 5.0), jz), Vector3(d.randf_range(12.0, 24.0), d.randf_range(4.0, 9.0), 5.4), Kit.M.LEAF, {"tint": Color(0.074, 0.062, 0.042), "a": Vector4(6.0, 1.4, 0.15, 3.4), "takes": false})
		for i in 4:
			var bx: float = d.randf_range(x0 + 10.0, x1 - 30.0)
			rod(Vector3(bx, jy - d.randf_range(0.0, 9.0), jz + 3.0), Vector3(bx + d.randf_range(18.0, 40.0), jy - d.randf_range(-3.0, 14.0), jz + 5.0), d.randf_range(1.0, 2.2), WOOD * 0.7, Kit.M.BOARD)
	k.uncard()
	settle(was)

# 수문. 콘크리트 기둥의 홈에 낀 쇠문짝을 나사대가 들어 올린다. x 는 가운데, y 는 문틀의 바닥, w 와 h 는 구멍의 폭과 높이다.
# o: open(들린 정도 0~1. 0.25), leaf(문짝의 색), power_box(전동기를 다는가. true), water(문 밑으로 흐르는 물의 수면 y)
func sluice(x: float, y: float, z: float, w: float = 84.0, h: float = 84.0, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var open_: float = float(o.get("open", 0.25))
	var tint: Color = o.get("leaf", Color(0.062, 0.078, 0.080))
	var a: float = w * 0.5
	var top: float = y - h * 2.0 - 16.0
	for s in [-1.0, 1.0]:      # 문틀 기둥과 문짝이 오르내리는 홈
		p.pillar(Vector3(x + (a + 13.0) * float(s) - 12.0, top, z - 26.0), Vector3(x + (a + 13.0) * float(s) + 12.0, y + 10.0, z + 14.0), 2.4, Parts.CONC_DARK * 0.9)
		k.bar(Kit.S.CHANNEL, Vector3(x + (a - 0.6) * float(s), top + 10.0, z), Vector3(x + (a - 0.6) * float(s), y, z), 5.0, 3.2, Kit.M.RUST, {"tint": RUSTY * 0.8, "a": Vector4(1.2, 0.0, 0.0, 0.0)}, 90.0 if float(s) > 0.0 else -90.0)
	k.block(Vector3(x - a - 28.0, top - 12.0, z - 30.0), Vector3(x + a + 28.0, top, z + 18.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "r": 1.4, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.7)})
	k.block(Vector3(x - a - 27.0, top - 12.6, z - 29.0), Vector3(x + a + 27.0, top - 11.4, z + 15.0), Kit.M.CONCRETE, SOOTY)
	k.block(Vector3(x - a - 2.0, y, z - 26.0), Vector3(x + a + 2.0, y + 8.0, z + 10.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "r": 1.0, "b": Vector4(0.0, 0.0, 1.0, 1.0)})
	# 문짝: 판과 가로보와 양 끝의 세운 보
	var lo: float = y - h * open_
	var hi: float = lo - h
	k.block(Vector3(x - a + 2.0, hi, z - 1.6), Vector3(x + a - 2.0, lo, z), Kit.M.IRON, {"tint": tint, "b": Vector4(w * 0.5, 0.0, 0.5, 0.6), "wear": 0.6})
	for i in 4:
		var by: float = lerpf(hi + 5.0, lo - 6.0, pow(float(i) / 3.0, 0.8))      # 물이 세게 미는 아래쪽이 촘촘하다
		p.beam(Vector3(x - a + 3.0, by, z + 5.0), Vector3(x + a - 3.0, by, z + 5.0), 4.6, 5.0, tint, 0.65, 90.0, 0.9, 1.0, 22.0, 1.0)
	for s in [-1.0, 1.0]:
		p.plate(Vector3(x + (a - 5.0) * float(s) - 2.4, hi, z), Vector3(x + (a - 5.0) * float(s) + 2.4, lo, z + 10.4), tint * 0.9, 0.65)
	k.block(Vector3(x - a + 1.0, lo - 1.0, z - 2.4), Vector3(x + a - 1.0, lo + 2.0, z + 2.4), Kit.M.RUBBER, {"tint": Parts.BLACK})
	# 문짝을 드는 귀와 나사대, 위의 감속기와 손잡이
	p.plate(Vector3(x - 7.0, hi - 9.0, z + 1.0), Vector3(x + 7.0, hi + 7.0, z + 7.0), tint * 0.9, 0.65)
	post(x, top - 34.0, hi - 5.0, z + 4.0, 2.2, Parts.BARE * 0.5, Kit.M.STEEL, {"b": Vector4(0.4, 0.0, 0.0, 0.0)})
	post(x, top - 24.0, top - 12.0, z + 4.0, 8.0, DARK)
	k.put(Kit.S.CYL, Vector3(x, top - 27.0, z + 4.0), Vector3(11.0, 5.0, 11.0), Kit.M.PAINT, {"tint": Color(0.110, 0.118, 0.115), "wear": 0.6, "r": 1.6, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
	if bool(o.get("power_box", true)):
		k.put(Kit.S.CYL, Vector3(x - 21.0, top - 26.0, z + 4.0), Vector3(6.0, 11.0, 6.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.110, 0.118, 0.115), "wear": 0.6, "r": 1.4, "b": Vector4(0.8, 0.0, 0.0, 1.0)})
		p.conduit(Vector3(x - 30.0, top - 26.0, z - 4.0), Vector3(x - 30.0, y - 20.0, z - 4.0 + 19.6), 1.4)
	k.put(Kit.S.SHEAVE, Vector3(x + 11.0, top - 27.0, z + 14.0), Vector3(13.0, 13.0, 1.3), Kit.M.PAINT, {"rot": Vector3(0.0, 24.0, 0.0), "tint": Color(0.120, 0.050, 0.036), "wear": 0.6, "a": Vector4(2.0, 0.8, 2.6, 4.0)})
	rod(Vector3(x + 7.0, top - 27.0, z + 6.0), Vector3(x + 11.6, top - 27.0, z + 15.0), 1.6, Parts.BARE * 0.5, Kit.M.STEEL)
	if o.has("water"):
		var wy: float = float(o["water"])
		k.block(Vector3(x - a + 1.0, wy, z - 26.0), Vector3(x + a - 1.0, wy + 2.0, z + 14.0), Kit.M.WATER, {"tint": Color(0.012, 0.016, 0.015), "takes": false, "b": Vector4(1.0, 0.7, 1.0, 0.0)})
	settle(was)

# ── 펌프와 관 ─────────────────────────────────────────────

# 큰 원심 펌프. 달팽이 모양의 케이싱이 앞을 보고, 뒤에 전동기가 붙어 있다. 오른쪽의 목이 위로 올라가 토출관이 된다.
# x 는 케이싱의 가운데, y 는 기초의 윗면(바닥에서 pad 만큼 위), z 는 케이싱의 가운데다. 토출관의 위 끝 자리를 돌려준다.
# o: size(1.0), pad(기초의 높이 16), up(토출관이 올라가는 y), tint(칠), motor(true), suction(흡입관이 바닥으로 들어가는가. true)
func pump(x: float, y: float, z: float, o: Dictionary = {}) -> Vector3:
	var was: int = k._p.size()
	var s: float = float(o.get("size", 1.0))
	var pad: float = float(o.get("pad", 16.0))
	var tint: Color = o.get("tint", Color(0.074, 0.096, 0.100))
	var paint: Dictionary = {"tint": tint, "wear": 0.6, "r": 1.0, "b": Vector4(0.9, 0.0, 0.0, 0.7)}
	var core: float = 44.0 * s
	var a0: float = 12.0 * s
	var a1: float = 22.0 * s
	var c := Vector3(x, y - core - 2.0 * a0 - 13.0 * s, z)
	# 기초와 케이싱의 발
	k.block(Vector3(x - core - 34.0 * s, y, z - 78.0 * s), Vector3(x + core + 52.0 * s, y + pad, z + 32.0 * s), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "r": 2.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.6), "takes": true})
	k.block(Vector3(x - core - 33.0 * s, y - 0.6, z - 77.0 * s), Vector3(x + core + 51.0 * s, y + 0.6, z + 27.0 * s), Kit.M.CONCRETE, SOOTY)
	# 케이싱과 관과 플랜지는 한 장에 담는다. 따로 담으면 빛이 들지 않는 이음매 속이 관 앞에 검게 그려져 관이 끊긴 것처럼 보인다
	k.card(z + a1 * 0.6)
	for t in [-0.72, 0.78]:
		k.put(Kit.S.TAPER, Vector3(x + core * float(t), y - 14.0 * s, z), Vector3(12.0 * s, 14.0 * s, 15.0 * s), Kit.M.PAINT, paint.merged({"a": Vector4(0.62, 1.0, 0.0, 0.5)}))
		for e in [-9.0, 9.0]:
			post(x + core * float(t) + float(e) * s, y - 4.6, y + 1.0, z + 12.0 * s, 1.7, RUSTY, Kit.M.RUST)
	var h := Vector3(core + 2.0 * a1 + 2.0, core + 2.0 * a1 + 2.0, a1 + 1.0)
	k.put(Kit.S.VOLUTE, c, h, Kit.M.PAINT, paint.merged({"a": Vector4(core, a0, a1, 0.0), "wear": 0.55}))
	# 위아래로 갈라지는 케이싱의 이음 플랜지
	for t in [-1.0, 1.0]:
		var fx: float = x + (core + a0 * (1.1 if float(t) < 0.0 else 1.6)) * float(t)
		p.plate(Vector3(fx - 17.0 * s, c.y - 3.0 * s, z - 12.0 * s), Vector3(fx + 17.0 * s, c.y + 3.0 * s, z + a0 + 7.0 * s), tint * 0.86, 0.65)
		for e in [-11.0, 0.0, 11.0]:
			post(fx + float(e) * s, c.y - 5.6 * s, c.y + 5.6 * s, z + a0 + 3.0 * s, 1.5 * s, RUSTY, Kit.M.RUST)
	# 앞덮개와 볼트의 고리, 축받이
	disc(Vector3(c.x, c.y, z + a0 + 1.0 * s), 33.0 * s, 2.6 * s, Kit.M.PAINT, paint)
	for i in 10:
		var an: float = TAU * (float(i) + 0.3) / 10.0
		disc(Vector3(c.x + cos(an) * 28.0 * s, c.y + sin(an) * 28.0 * s, z + a0 + 4.6 * s), 2.0 * s, 1.4 * s, Kit.M.RUST, {"tint": RUSTY})
	k.put(Kit.S.CONE, Vector3(c.x, c.y, z + a0 + 9.0 * s), Vector3(20.0 * s, 6.0 * s, 20.0 * s), Kit.M.PAINT, paint.merged({"rot": Vector3(90.0, 0.0, 0.0), "a": Vector4(20.0 * s, 13.0 * s, 0.0, 0.0)}))
	disc(Vector3(c.x, c.y, z + a0 + 18.0 * s), 11.0 * s, 5.0 * s, Kit.M.PAINT, paint)
	disc(Vector3(c.x, c.y, z + a0 + 23.6 * s), 7.0 * s, 1.0 * s, Kit.M.STEEL, {"tint": Parts.BARE * 0.5, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
	post(c.x, c.y - 17.0 * s, c.y - 10.0 * s, z + a0 + 18.0 * s, 1.8 * s, Parts.BARE * 0.5, Kit.M.STEEL)      # 기름 넣는 꼭지
	p.plate(Vector3(c.x - 27.0 * s, c.y - 20.0 * s, z + a0 + 3.4 * s), Vector3(c.x - 13.0 * s, c.y - 13.0 * s, z + a0 + 4.6 * s), Parts.BARE * 0.35, 0.4)      # 명판
	# 토출관
	var neck := Vector3(c.x + core + a1, c.y - h.y, z)
	var up: float = float(o.get("up", neck.y - 90.0))
	collar(Vector3(neck.x, neck.y + 3.0, z), a1, Vector3.UP, tint * 0.9, 10)
	collar(Vector3(neck.x, neck.y - 1.0, z), a1, Vector3.UP, tint * 0.9)
	k.put(Kit.S.CYL, Vector3(neck.x, (neck.y + up) * 0.5, z), Vector3(a1 * 0.96, (neck.y - up) * 0.5, a1 * 0.96), Kit.M.PAINT, paint)
	# 압력계
	run([Vector3(neck.x, neck.y - 26.0 * s, z + a1 - 2.0), Vector3(neck.x, neck.y - 26.0 * s, z + a1 + 8.0), Vector3(neck.x, neck.y - 36.0 * s, z + a1 + 8.0)], 1.0, {"bend": 3.0, "mat": Kit.M.STEEL, "tint": Parts.BARE * 0.5})
	dial(Vector3(neck.x, neck.y - 43.0 * s, z + a1 + 8.0), 7.0 * s, -0.7)
	k.uncard()
	if bool(o.get("motor", true)):      # 케이싱 뒤의 전동기. 축은 앞뒤로 놓여 있다
		var m := Vector3(c.x, c.y, z - 52.0 * s)
		k.put(Kit.S.CYL, m, Vector3(31.0 * s, 25.0 * s, 31.0 * s), Kit.M.PAINT, paint.merged({"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.090, 0.094, 0.092), "r": 3.0}))
		for i in 6:
			k.put(Kit.S.TUBE, m + Vector3(0.0, 0.0, (float(i) - 2.5) * 7.6 * s), Vector3(34.0 * s, 1.0, 34.0 * s), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.080, 0.084, 0.082), "wear": 0.6, "a": Vector4(4.0, 0.0, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 1.0)})
		k.block(Vector3(m.x - 24.0 * s, m.y + 22.0 * s, m.z - 20.0 * s), Vector3(m.x + 24.0 * s, y, m.z + 20.0 * s), Kit.M.PAINT, {"tint": DEEP, "wear": 0.6})
		p.plate(Vector3(m.x - 12.0 * s, m.y - 45.0 * s, m.z - 12.0 * s), Vector3(m.x + 12.0 * s, m.y - 30.0 * s, m.z + 10.0 * s), Color(0.090, 0.094, 0.092), 0.5, 1.0)
	if bool(o.get("suction", true)):      # 흡입관은 왼쪽 앞에서 바닥으로 들어간다
		k.card(z + a1 * 0.6)
		run([Vector3(c.x - core * 0.4, c.y + 4.0 * s, z - 20.0 * s), Vector3(c.x - core - 50.0 * s, c.y + 4.0 * s, z - 20.0 * s), Vector3(c.x - core - 50.0 * s, y + pad, z - 20.0 * s)], 17.0 * s, {"bend": 30.0 * s, "tint": tint * 0.9, "wear": 0.6})
		collar(Vector3(c.x - core - 50.0 * s, y + pad - 2.0, z - 20.0 * s), 17.0 * s, Vector3.UP, tint * 0.8, 8)
		collar(Vector3(c.x - core - 14.0 * s, c.y + 4.0 * s, z - 20.0 * s), 17.0 * s, Vector3.RIGHT, tint * 0.8, 8)
		k.uncard()
	k.mark(Kit.K.OIL, Vector3(x + 8.0 * s, y, z + 24.0 * s), Vector2(34.0 * s, 12.0 * s), Kit.F.TOP, Color(0.012, 0.011, 0.010), 0.8)
	settle(was)
	return Vector3(neck.x, up, z)

# 둥근 계기. 바늘의 각도는 needle(라디안, 0 이 위)이다. 유리는 뿌옇고 불은 들어오지 않는다.
func dial(at: Vector3, r: float = 7.0, needle: float = 0.6) -> void:
	var was: int = k._p.size()
	disc(at, r, 1.6, Kit.M.PAINT, {"tint": DARK * 0.8, "wear": 0.5, "r": 0.5})
	disc(at + Vector3(0.0, 0.0, 1.4), r * 0.84, 0.5, Kit.M.PLAIN, {"tint": Color(0.27, 0.262, 0.225), "takes": false})
	k.put(Kit.S.TUBE, at + Vector3(0.0, 0.0, 1.6), Vector3(r * 1.02, 1.0, r * 1.02), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.55, "a": Vector4(1.2, 0.0, 0.0, 0.0), "b": Vector4(0.3, 0.0, 0.0, 0.0)})
	var v := Vector3(sin(needle), -cos(needle), 0.0)
	bar(at + v * -r * 0.24 + Vector3(0.0, 0.0, 2.1), at + v * r * 0.66 + Vector3(0.0, 0.0, 2.1), 0.7, 0.25, Color(0.020, 0.020, 0.020), Kit.M.PLAIN, {"takes": false})
	settle(was)

# 게이트 밸브. 가로로 가는 관에 끼운다. at 은 관의 가운데, r 은 관의 반지름이다. 위의 손잡이까지 높이는 약 r * 2 + 58 이다.
# o: tint, wheel(손잡이의 색), along(관이 앞뒤로 가는가. false)
func gate_valve(at: Vector3, r: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.074, 0.096, 0.100))
	var q := Quaternion(Vector3.UP, PI * 0.5) if bool(o.get("along", false)) else Quaternion.IDENTITY
	var paint: Dictionary = {"tint": tint, "wear": 0.62, "r": 1.6, "b": Vector4(0.9, 0.0, 0.0, 0.8)}
	var w: float = r * 0.62 + 6.0
	for s in [-1.0, 1.0]:
		collar(at + q * Vector3((w + 2.0) * float(s), 0.0, 0.0), r, q * Vector3.RIGHT, tint * 0.86, 10)
	k.put(Kit.S.CYL, at, Vector3(r * 1.10, w, r * 1.10), Kit.M.PAINT, paint.merged({"quat": q * Quaternion(Vector3.FORWARD, PI * 0.5)}))
	k.put(Kit.S.TAPER, at - Vector3(0.0, r * 0.92 + 8.0, 0.0), Vector3(r * 0.92, r * 0.5 + 8.0, w * 0.76), Kit.M.PAINT, paint.merged({"quat": q, "a": Vector4(0.70, 1.0, 0.0, 0.7)}))
	var y: float = at.y - r * 1.42 - 16.0
	k.put(Kit.S.BOX, Vector3(at.x, y, at.z), Vector3(r * 0.86, 2.2, w * 0.80), Kit.M.PAINT, paint.merged({"quat": q}))
	for s in [-1.0, 1.0]:      # 나사대를 잡는 두 기둥
		var c: Vector3 = Vector3(at.x, y, at.z) + q * Vector3(r * 0.50 * float(s), 0.0, 0.0)
		rod(c, Vector3(at.x, y - 30.0, at.z) + q * Vector3(6.0 * float(s), 0.0, 0.0), 2.0, tint)
	post(at.x, y - 34.0, y - 27.0, at.z, 6.4, tint)
	post(at.x, y - 52.0, y, at.z, 1.8, Parts.BARE * 0.55, Kit.M.STEEL, {"b": Vector4(0.3, 0.0, 0.0, 0.0)})
	k.put(Kit.S.SHEAVE, Vector3(at.x, y - 38.0, at.z), Vector3(r * 0.55 + 10.0, r * 0.55 + 10.0, 1.5), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": o.get("wheel", Color(0.120, 0.050, 0.036)), "wear": 0.6, "a": Vector4(2.6, 1.0, 3.6, 5.0), "b": Vector4(0.8, 0.0, 0.0, 0.8)})
	settle(was)

# 굵은 관. 토막마다 플랜지를 맞대어 볼트로 죄고, 받침마다 바닥에 선다. pts 는 run() 과 같고 foot 은 바닥의 y 다.
# o: tint, joint(토막의 길이 150), saddle(바닥에 선 받침. true), wall(벽면의 z. 적으면 벽에서 나온 받침팔이 관을 진다), hang(천장의 y. 적으면 쇠막대로 매단다), wear
func main_pipe(pts: Array, r: float, foot: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var tint: Color = o.get("tint", Color(0.074, 0.096, 0.100))
	# 화면과 나란한 관은 테와 띠까지 똑같은 깊이를 적어 한 장에 담는다. 깊이가 반 px 만 달라도 다른 장으로 갈려서, 관이 가려야 할 테의 뒤쪽이 관 앞에 그려진다
	var z: float = (pts[0] as Vector3).z
	var flat: bool = pts.all(func(q: Vector3) -> bool: return absf(q.z - z) < 0.5)
	if flat:
		k.card(z + r * 0.6)
	run(pts, r, {"bend": float(o.get("bend", r * 1.7)), "tint": tint, "wear": float(o.get("wear", 0.6)), "b": Vector4(0.9, 0.0, 0.0, 0.8)})
	if flat:
		k.uncard()
	var d: RandomNumberGenerator = dice(pts[0])
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var dir: Vector3 = (b - a).normalized()
		var l: float = (b - a).length()
		if absf(dir.z) > 0.7 and l > r * 5.0:
			print("[BAKE] 관이 앞뒤로 %d px 뻗어 있다(x %d, y %d). 옆에서 보면 몸통이 사라지고 이음 테만 뜬다. 땅이나 천장으로 보내거나 화면과 나란히 놓는다" % [int(l), int(a.x), int(a.y)])
		var t: float = r * 1.9 if i > 0 else 4.0
		while t < l - (r * 1.6 if i < pts.size() - 2 else 2.0):
			if flat:
				k.card(z + r * 0.6)
			for e in [-1.7, 1.7]:
				collar(a + dir * (t + float(e)), r, dir, tint * 0.86, 10 if float(e) > 0.0 else 0)
			if flat and (o.has("wall") or o.has("hang")) and absf(dir.x) > 0.7 and t + 40.0 < l:      # 까치발이나 매단 봉을 거는 띠
				rod(a + dir * (t + 37.8), a + dir * (t + 42.2), r + 0.9, DEEP)
			if flat:
				k.uncard()
			if absf(dir.x) > 0.7 and t + 40.0 < l:
				var at: Vector3 = a + dir * (t + 40.0)
				if o.has("wall"):
					var back: float = float(o["wall"])
					if not flat:
						rod(at - dir * 2.2, at + dir * 2.2, r + 0.9, DEEP)
					p.beam(Vector3(at.x, at.y + r + 3.6, back), Vector3(at.x, at.y + r + 3.6, at.z + r * 0.8), 3.0, 3.0, DEEP, 0.6, 90.0, 0.9, 1.0)
					bar(Vector3(at.x, at.y + r + 6.0 + (at.z - back) * 0.62, back), Vector3(at.x, at.y + r + 6.0, at.z), 1.3, 2.2, DEEP)
					p.bolted(Vector3(at.x, at.y + r + 4.0 + (at.z - back) * 0.32, back + 0.8), Vector2(5.0, 9.0 + (at.z - back) * 0.34), 1.6, DEEP, Vector2(6.0, 14.0))
				elif o.has("hang"):
					if not flat:
						rod(at - dir * 2.2, at + dir * 2.2, r + 0.9, DEEP)
					for e in [-1.0, 1.0]:
						rod(Vector3(at.x, float(o["hang"]), at.z + (r + 2.4) * float(e)), Vector3(at.x, at.y, at.z + (r + 2.4) * float(e)), 1.0, DEEP * 1.2)
				elif bool(o.get("saddle", true)):
					saddle(at, r, foot, dir)
			t += float(o.get("joint", 150.0)) * d.randf_range(0.86, 1.14)
		if i == pts.size() - 2:
			if flat:
				k.card(z + r * 0.6)
			collar(b - dir * 2.0, r, dir, tint * 0.86, 10)
			if flat:
				k.uncard()
	settle(was)

# 굵은 관을 받치는 콘크리트 안장과 띠쇠
func saddle(at: Vector3, r: float, foot: float, dir: Vector3 = Vector3.RIGHT) -> void:
	var was: int = k._p.size()
	var flat: bool = absf(dir.x) > 0.7
	var half: Vector3 = Vector3(6.0, 0.0, r * 0.84) if flat else Vector3(r * 0.84, 0.0, 6.0)
	if foot > at.y + r * 0.4:
		k.block(Vector3(at.x - half.x, at.y + r * 0.46, at.z - half.z), Vector3(at.x + half.x, foot, at.z + half.z), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.56, "r": 1.2, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.6)})
	rod(at - dir * 2.2, at + dir * 2.2, r + 0.9, DEEP)
	settle(was)

# 굵은 관 위에 얹은 점검 보도. y 는 밟는 윗면이고, 관을 두른 띠쇠에 다리가 붙어 있다. at_y 와 z 는 관의 가운데, r 은 반지름이다.
# o: rail(뒤쪽 난간 33), z0(보도의 뒤 끝), z1(6.4), feet
func pipe_walk(x0: float, x1: float, y: float, at_y: float, z: float, r: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var z1: float = float(o.get("z1", 6.4))
	var z0: float = float(o.get("z0", minf(z - r - 6.0, z1 - 44.0)))
	var top: Dictionary = {"solid": true}      # 관 바로 위에 얹혀 밑이 어둡다. 격자로 하면 묶는 도구가 다리와의 앞뒤를 가리지 못해 다리가 발판 위로 그려진다
	top.merge(o, true)
	_deck(x0, x1, y, z0, z1, top)
	for e in _feet(x0, x1, y, 92.0, o):
		var x: float = float(e)
		k.bar(Kit.S.CHANNEL, Vector3(x, y + 6.4, z0 + 2.0), Vector3(x, y + 6.4, z1 - 5.0), 2.8, 1.8, Kit.M.PAINT, {"tint": DEEP, "a": Vector4(0.8, 0.0, 0.0, 0.0), "wear": 0.6})
		k.card(z + r * 0.6)      # 관과 똑같은 깊이(main_pipe)
		for s in [-1.0, 1.0]:      # 관을 두른 띠쇠에서 올라온 다리
			var foot := Vector3(x, at_y - r * 0.64, z + r * 0.80 * float(s))
			rod(foot, Vector3(x, y + 7.0, clampf(foot.z + 5.0 * float(s), z0 + 4.0, z1 - 8.0)), 1.6, DEEP * 1.15)
		rod(Vector3(x - 2.2, at_y, z), Vector3(x + 2.2, at_y, z), r + 1.4, DEEP * 1.1)
		for s in [-1.0, 1.0]:
			k.block(Vector3(x - 2.2, at_y - 3.0, z + (r + 3.4) * float(s) - 3.0), Vector3(x + 2.2, at_y + 3.0, z + (r + 3.4) * float(s) + 3.0), Kit.M.PAINT, {"tint": DEEP * 1.1, "wear": 0.7})
		k.uncard()
	if float(o.get("rail", 33.0)) > 0.0:
		p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 3.0, float(o.get("rail", 33.0)), 52.0, Color(0.028, 0.028, 0.029), 1.2, true)
	settle(was)

# 관 위의 점검 보도 하나를 통째로 놓는다. 굵은 관이 바닥에서 올라와 보도 밑을 지나 다시 바닥으로 들어가므로 끊긴 끝이 없다. y 는 밟는 윗면, foot 은 바닥, back 은 벽면이다.
# o: r(관의 반지름 17), z(관의 가운데 -70), drop(관의 가운데가 윗면에서 내려온 거리 r + 15), out(관이 보도보다 양쪽으로 더 나간 길이 40), left 와 right(양 끝이 들어가는 곳 "floor"),
#    "ceil" 이면 o 의 ceil 에 적은 높이의 천장으로 올라가고, "on" 이면 이웃한 관과 이어진다(같은 높이의 다음 보도와 맞닿게 out 을 준다). tint, rail, joint 는 main_pipe 와 pipe_walk 의 것
#    "wall" 이면 벽으로 들어간다. 굵은 관이 앞뒤로 뻗으면 카메라가 옆에 섰을 때 굽은 데가 벌어져 속의 검은 단면이 보이므로 쓰지 않는 편이 낫다
func pipe_bridge(x0: float, x1: float, y: float, foot: float, back: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var r: float = float(o.get("r", 17.0))
	var z: float = float(o.get("z", -70.0))
	var at: float = y + float(o.get("drop", r + 15.0))
	var out: float = float(o.get("out", 40.0))
	var pts: Array = [Vector3(x0 - out, at, z), Vector3(x1 + out, at, z)]
	var kinds: Array = [str(o.get("left", "floor")), str(o.get("right", "floor"))]
	for i in 2:
		var e: Vector3 = pts[0] if i == 0 else pts[pts.size() - 1]
		var to := Vector3(e.x, foot, e.z)
		if str(kinds[i]) == "wall":
			to = Vector3(e.x, e.y, back)
		elif str(kinds[i]) == "ceil":
			to = Vector3(e.x, float(o.get("ceil", at - 240.0)), e.z)
		if str(kinds[i]) == "on":
			continue
		var n: Vector3 = (e - to).normalized()
		k.card(back + 1.6 if str(kinds[i]) == "wall" else z + r * 0.6)      # 곧게 선 관과 같은 깊이다. 한 장에 담겨야 관이 테의 뒤쪽을 가린다
		collar(to + n * 1.6, r, n, DARK, 10)
		if str(kinds[i]) == "floor":      # 바닥에서 올라온 콘크리트 테
			k.put(Kit.S.CYL, to - n * -2.0, Vector3(r * 1.7, 2.4, r * 1.7), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.5, "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.9)})
		k.uncard()
		if i == 0:
			pts.push_front(to)
		else:
			pts.append(to)
	main_pipe(pts, r, foot, o)
	pipe_walk(x0, x1, y, at, z, r, o)
	settle(was)

# ── 계기반 ────────────────────────────────────────────────

# 벽에 선 계기반과 그 위의 갓등. 펌프장의 주광원이다. x 는 가운데, y 는 바닥, z 는 벽면이다. 등의 자리를 돌려준다.
# o: w(74), h(82), power(갓등의 세기 300), drop(계기반 위로 갓등까지의 높이 56), reach(계기반 앞으로 내민 거리 40. 가까우면 계기반만 하얗게 탄다), group, tint, dials(6)
func gauge_board(x: float, y: float, z: float, o: Dictionary = {}) -> Vector3:
	var was: int = k._p.size()
	var w: float = float(o.get("w", 74.0)) * 0.5
	var h: float = float(o.get("h", 82.0))
	var tint: Color = o.get("tint", Color(0.105, 0.120, 0.118))
	var f: float = z + 21.0
	k.block(Vector3(x - w - 3.0, y - 6.0, z), Vector3(x + w + 3.0, y, f + 3.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "r": 1.0})
	p.plate(Vector3(x - w, y - h, z), Vector3(x + w, y - 6.0, f), tint, 0.55, 1.0)
	p.plate(Vector3(x - w + 3.0, y - 40.0, f), Vector3(x - 1.0, y - 9.0, f + 1.4), tint * 1.06, 0.55)
	p.plate(Vector3(x + 1.0, y - 40.0, f), Vector3(x + w - 3.0, y - 9.0, f + 1.4), tint * 1.06, 0.55)
	for s in [-5.0, 5.0]:
		post(x + float(s), y - 28.0, y - 22.0, f + 2.4, 0.9, Parts.BARE * 0.6, Kit.M.STEEL)
	k.block(Vector3(x - w + 6.0, y - 16.0, f + 1.0), Vector3(x - 5.0, y - 11.0, f + 2.6), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": DARK, "a": Vector4(2.6, 0.5, 0.8, 0.0)})
	var d: RandomNumberGenerator = dice(Vector3(x, y, z))
	var n: int = int(o.get("dials", 6))
	var cols: int = maxi(1, int(ceil(float(n) * 0.5)))
	for i in n:
		var big: float = 8.4 if i < cols else 6.0
		dial(Vector3(x - w + (w * 2.0) * (float(i % cols) + 0.5) / float(cols), y - h + (14.0 if i < cols else 30.0), f + 0.8), big, d.randf_range(-1.9, 1.9))
	for i in 5:      # 꺼진 표시등과 스위치
		var sx: float = x - w + 10.0 + (w * 2.0 - 20.0) * float(i) / 4.0
		disc(Vector3(sx, y - 44.6, f + 0.8), 1.8, 1.0, Kit.M.PLAIN, {"tint": [Color(0.060, 0.020, 0.014), Color(0.050, 0.044, 0.020), Color(0.020, 0.040, 0.030)][i % 3], "takes": false, "b": Vector4(0.0, 0.0, 0.0, 0.0)})
	for s in [-0.6, -0.1, 0.5]:      # 위로 올라가는 전선관
		p.conduit(Vector3(x + w * float(s), y - h - 90.0, z + 3.0), Vector3(x + w * float(s), y - h, z + 3.0), 1.7)
	# 벽에서 굽어 나온 갓등
	var drop: float = float(o.get("drop", 56.0))
	var lamp_ := Vector3(x + 3.0, y - h - drop, f + float(o.get("reach", 40.0)))
	p.bolted(Vector3(lamp_.x, lamp_.y - 9.0, z + 1.6), Vector2(4.6, 7.0), 1.6, DARK, Vector2(5.0, 9.0))
	run([Vector3(lamp_.x, lamp_.y - 8.0, z + 2.0), Vector3(lamp_.x, lamp_.y - 26.0, z + 14.0), Vector3(lamp_.x, lamp_.y - 26.0, lamp_.z - 6.0), Vector3(lamp_.x, lamp_.y - 14.0, lamp_.z)], 1.6, {"tint": DARK})
	shade_lamp(lamp_, 17.0, float(o.get("power", 300.0)), 14.0, {"group": int(o.get("group", 1)), "shine": 7.0})
	settle(was)
	return lamp_
