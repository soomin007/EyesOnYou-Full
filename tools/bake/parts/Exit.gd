extends "res://tools/bake/parts/Rail.gd"

# 막 5 의 탈출 네 방(비상 갱도, 봉쇄 게이트, 정비 갱도, 무인 회랑)의 부품.
#     var e: RefCounted = Exit.new(kit)
#     e.uplight(606.0, 600.0, -126.0, 346.0, -150.0, 900.0, G.ONE)
#     e.chill()                      # 방을 다 지은 뒤, 게임의 장치를 놓기 전에 한 번
#
# 막 5 는 검정에 가까운 남회색이고 빛은 코어 백 하나다. 앞 막에서 빌려 온 부품은 녹색이나 갈색이 돌므로 chill() 이 물기를 뺀다.

const CORE: Color = Color(0.815, 0.838, 1.0)          # 비추는 빛(#e9ecff)
const STONE: Color = Color(0.170, 0.172, 0.182)       # 콘크리트
const COAT: Color = Color(0.074, 0.076, 0.084)        # 벽 아래쪽에 두른 짙은 칠
const IRON: Color = Color(0.056, 0.057, 0.062)        # 칠한 철물
const PALE: Color = Color(0.62, 0.63, 0.66)           # 어두운 데에 칠한 글자
const INK: Color = Color(0.012, 0.012, 0.015)         # 밝은 데에 칠한 글자
const OUTSIDE: Color = Color(0.36, 0.56, 1.0)         # 바깥 공기의 푸른빛

# ── 빛깔 ──────────────────────────────────────────────────

# 지금까지 지은 것의 물기를 뺀다. 발판의 바랜 흰 칠과 푸른 바깥빛은 그대로 둔다.
func chill(from: int = 0, marks: int = 0) -> void:
	for i in range(from, k._p.size()):
		var e: Dictionary = k._p[i]
		if int(e["mat"]) != Kit.M.GLOW and int(e["mat"]) != Kit.M.LAMP:
			e["tint"] = cold(e["tint"])
	for i in range(marks, k._k.size()):
		var q: Dictionary = k._k[i]
		q["col"] = cold(q["col"])

static func cold(t: Color) -> Color:
	var v: float = t.r * 0.30 + t.g * 0.59 + t.b * 0.11
	return Color(v * 0.985, v * 0.995, v * 1.055, t.a)

func stone(tone: float = 1.0, seed_: int = 51, joint: Vector2 = Vector2.ZERO) -> Dictionary:
	return skin(STONE * tone, Vector4(joint.x, joint.y, 0.8, 0.55), seed_)

func iron(tone: float = 1.0, o: Dictionary = {}) -> Dictionary:
	return {"tint": IRON * tone, "wear": 0.42, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true}.merged(o, true)

# ── 갱도 ──────────────────────────────────────────────────

# 바닥에 묻은 긴 유도등. 강철 테를 두른 유리가 바닥과 나란하고, 빛은 벽을 아래에서 위로 훑는다.
# x 와 z 는 등의 자리, y 는 바닥, long 은 등의 반 길이다. aim 은 [빛의 가운데가 벽 쪽으로 기운 각도, 고르게 밝은 각도의 반], outer 는 빛이 사라지는 각도의 반(도)이다.
# 벽에서 d 만큼 떨어진 등은 aim.x + outer 보다 가파른 데까지만 비춘다. 그 아래의 벽, 곧 달리는 자리의 뒤는 어둡게 남는다. of 는 등을 박을 바닥의 덩어리 번호다.
func uplight(x: float, y: float, z: float, long: float, aim: Vector2, outer: float, power: float, group: int, of: int) -> void:
	k.reopen(of)
	k.block(Vector3(x - long - 5.0, y - 1.0, z - 9.0), Vector3(x + long + 5.0, y + 0.5, z + 9.0), Kit.M.STEEL, {"tint": IRON * 2.0, "r": 0.4, "b": Vector4(0.7, 0.0, 0.0, 0.0)})
	k.block(Vector3(x - long, y - 1.6, z - 5.0), Vector3(x + long, y - 0.6, z + 5.0), Kit.M.GLOW, {"tint": CORE, "b": Vector4(1.1, 0.0, 0.0, 0.0)})
	k.close()
	for i in 3:      # 세 토막이 부챗살처럼 벌어져, 등보다 넓은 숫자를 고르게 덮는다
		var side: float = float(i) - 1.0
		k.rect_light(Vector3(x + side * long * 0.66, y - 3.0, z), Vector3(long * 0.31, 0.0, 0.0), Vector3(0.0, 0.0, 3.0), Vector3(side * 0.24, -cos(deg_to_rad(aim.x)), -sin(deg_to_rad(aim.x))).normalized(), CORE, power * (0.36 if i != 1 else 0.28), aim.y, outer, group)

# 벽에서 내민 까치발. 천장의 테가 여기에 얹힌다. y 는 윗면이고 아래는 비스듬히 벽으로 물러난다.
func corbel(x: float, y: float, z: float, half: float, out: float, high: float, tint: Color) -> void:
	k.card(z + out)
	k.block(Vector3(x - half, y, z - 1.0), Vector3(x + half, y + high * 0.45, z + out), Kit.M.CONCRETE, {"tint": tint, "r": 0.8, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true})
	k.put(Kit.S.TAPER, Vector3(x, y + high * 0.72, z + out * 0.5 - 0.5), Vector3(half - 1.0, high * 0.28, out * 0.5), Kit.M.CONCRETE, {"tint": tint * 0.9, "a": Vector4(1.0, 0.55, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true})
	k.uncard()

# 허공을 건너는 점검 통로. 창 너머의 밝은 벽 앞에 검게 떠서 크기를 알려 준다. y 는 밟는 면, at 은 난간 기둥의 x 들이다.
func catwalk(x0: float, x1: float, y: float, z: float, at: Array) -> void:
	k.card(z)
	var o: Dictionary = {"tint": Color(0.012, 0.012, 0.015), "takes": false}
	k.block(Vector3(x0, y, z - 40.0), Vector3(x1, y + 5.0, z), Kit.M.PLAIN, o)
	for h in [18.0, 34.0]:
		k.block(Vector3(x0, y - float(h) - 1.1, z - 2.2), Vector3(x1, y - float(h) + 1.1, z), Kit.M.PLAIN, o)
	for x in at:
		k.block(Vector3(float(x) - 1.2, y - 34.0, z - 2.4), Vector3(float(x) + 1.2, y, z), Kit.M.PLAIN, o)
	k.uncard()

# 출구까지 남은 거리. 밝은 자리에 흰 칠로 적으면 게임에서 벽에 묻히므로 검은 칠로 적는다. 벽에 칠한 큰 숫자이고 오른쪽을 가리키는 꺾쇠 둘이 뒤따른다. at 은 전체의 가운데, high 는 숫자의 높이다.
func distance(word: String, at: Vector3, high: float, tint: Color = INK, power: float = 0.92) -> void:
	var g: Rect2 = k._glyph_at.get(word, Rect2(0.0, 0.0, 2.0, 1.0))
	var wide: float = high * g.size.x / g.size.y
	var arrow: float = high * 0.40
	var gap: float = high * 0.20
	var from: float = at.x - (wide + gap + arrow * 1.55) * 0.5
	k.letters(word, Vector3(from + wide * 0.5, at.y, at.z), high, Kit.F.WALL, tint, power)
	for i in 2:
		chevron(Vector3(from + wide + gap + arrow * (0.5 + 0.72 * float(i)), at.y, at.z), arrow, high * 0.095, tint, power)

# 오른쪽을 가리키는 꺾쇠 하나. size 는 높이의 반쯤이다
func chevron(at: Vector3, size: float, thick: float, tint: Color, power: float) -> void:
	for s in [-1.0, 1.0]:
		k.mark(Kit.K.STRIPE, at + Vector3(0.0, size * 0.34 * float(s), 0.0), Vector2(size * 0.52, thick), Kit.F.WALL, tint, power, Vector4.ZERO, -45.0 * float(s))

# 천장에 매단 송풍기. 굴의 공기를 한쪽으로 밀어내는 짧은 원통이고, 양 끝은 소리를 줄이는 통이라 조금 굵다. y 는 가운데, top 은 매단 천장의 높이다.
func jet_fan(x: float, half: float, y: float, z: float, r: float, top: float) -> void:
	for s in [-1.0, 1.0]:
		var hx: float = x + half * 0.52 * float(s)
		k.card(z)
		bar(Vector3(hx, top - 4.0, z), Vector3(hx, y - r + 3.0, z), 4.0, 3.0, IRON * 0.8)
		k.uncard()
	k.barrel(x - half, x + half, y, z, r + 3.0)
	var lie := Vector3(0.0, 0.0, 90.0)
	k.put(Kit.S.CYL, Vector3(x, y, z), Vector3(r, half, r), Kit.M.PAINT, iron(1.5, {"rot": lie, "wear": 0.5}))
	for e in [[-0.80, 0.20, 3.0], [0.80, 0.20, 3.0], [0.0, 0.05, 3.0], [-0.30, 0.015, 2.2], [0.30, 0.015, 2.2]]:
		k.put(Kit.S.CYL, Vector3(x + half * float(e[0]), y, z), Vector3(r + float(e[2]), half * float(e[1]), r + float(e[2])), Kit.M.PAINT, iron(1.3, {"rot": lie, "wear": 0.5}))
	k.unfold()

# 휘어 물러나는 강판 외벽. 위에서 내려다본 큰 원의 앞쪽 일부다. x 와 z 는 가장 앞으로 나온 자리, r 은 원의 반지름, a0 과 a1 은 그 자리에서 잰 각도(도)이고 n 조각으로 나눈다.
# rows 는 [위, 아래, 두께, 밝기] 다. 두께가 큰 줄은 외벽을 두른 띠로 보인다.
func hull(x: float, z: float, r: float, a0: float, a1: float, n: int, rows: Array, eye: float, tint: Color = IRON * 2.2) -> void:
	for i in n:
		var p0: Vector2 = _rim(x, z, r, lerpf(a0, a1, float(i) / float(n)))
		var p1: Vector2 = _rim(x, z, r, lerpf(a0, a1, float(i + 1) / float(n)))
		var way := Vector3(p1.x - p0.x, 0.0, p1.y - p0.y).normalized()
		var out := way.cross(Vector3(0.0, 1.0, 0.0))
		var q := Basis(way, Vector3(0.0, 1.0, 0.0), out).get_rotation_quaternion()
		var half: float = p0.distance_to(p1) * 0.5
		k.fold(p0, p1, float(rows[0][0]), float(rows[-1][1]), eye)
		for e in rows:
			var t: float = float(e[2])
			var at := Vector3((p0.x + p1.x) * 0.5, (float(e[0]) + float(e[1])) * 0.5, (p0.y + p1.y) * 0.5) + out * (t * 0.5 - 4.0)
			k.put(Kit.S.BOX, at, Vector3(half + (1.0 if t > 8.0 else -1.6), (float(e[1]) - float(e[0])) * 0.5 - 1.4, t * 0.5), Kit.M.PAINT, {"quat": q, "tint": tint * float(e[3]), "wear": 0.34, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 71 + i})
		k.put(Kit.S.BOX, Vector3((p0.x + p1.x) * 0.5, (float(rows[0][0]) + float(rows[-1][1])) * 0.5, (p0.y + p1.y) * 0.5) - out * 6.0, Vector3(half + 2.0, (float(rows[-1][1]) - float(rows[0][0])) * 0.5, 3.0), Kit.M.PLAIN, {"quat": q, "tint": Color(0.010, 0.010, 0.012), "takes": false})
		k.unfold()

static func _rim(x: float, z: float, r: float, deg: float) -> Vector2:
	return Vector2(x + r * sin(deg_to_rad(deg)), z - r + r * cos(deg_to_rad(deg)))

# ── 바깥 ──────────────────────────────────────────────────

# 멀어질수록 밝은 바깥의 공기. x 는 덮는 범위, y0 과 y1 은 위와 아래, hi 와 lo 는 위아래의 밝기다. 등으로 세지 않으므로 비추는 빛은 따로 놓는다.
func mist(x: Vector2, y0: float, y1: float, z: float, col: Color, hi: float, lo: float, n: int = 18) -> void:
	k.card(z)
	for i in n:
		var t: float = (float(i) + 0.5) / float(n)
		k.block(Vector3(x.x, lerpf(y0, y1, float(i) / float(n)), z - 20.0), Vector3(x.y, lerpf(y0, y1, float(i + 1) / float(n)) + 0.5, z), Kit.M.GLOW, {"tint": col, "b": Vector4(lerpf(hi, lo, sqrt(t)), 0.0, 0.0, 0.0), "takes": false})
	k.uncard()

# 바늘잎나무의 윤곽 하나. foot 은 밑동, h 는 키다. 밝은 공기 앞에 어둡게 서는 자리에만 쓴다.
func fir(x: float, foot: float, h: float, z: float, tint: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(x * 13.0 + z * 7.0)) + 5
	k.card(z)
	var n: int = 9
	for i in n:
		var u: float = float(i) / float(n)
		var w: float = maxf(h * 0.20 * pow(1.02 - u, 0.9) * rng.randf_range(0.8, 1.2), 6.0)
		k.put(Kit.S.BUSH, Vector3(x + rng.randf_range(-0.08, 0.08) * w, foot - h * (0.14 + 0.80 * u), z), Vector3(w, h * 0.075, w * 0.4), Kit.M.PLAIN, {"tint": tint, "a": Vector4(maxf(6.0, w * 0.34), maxf(3.6, w * 0.26), 0.25, 0.0), "takes": false, "seed": rng.randi() & 1023})
	k.put(Kit.S.CONE, Vector3(x, foot - h * 0.98, z), Vector3(h * 0.022, h * 0.06, h * 0.022), Kit.M.PLAIN, {"tint": tint, "a": Vector4(0.6, h * 0.022, 0.0, 0.0), "takes": false})
	k.block(Vector3(x - h * 0.014, foot - h * 0.5, z - 3.0), Vector3(x + h * 0.014, foot, z), Kit.M.PLAIN, {"tint": tint, "takes": false})
	k.uncard()

# ── 끝 벽 ─────────────────────────────────────────────────

# 나가는 문이 달린 끝 벽과 게임의 장치들. dev.mount 의 벽은 하늘까지 올라가 천장과 그리는 차례가 어긋나므로, 천장(top)에서 멈추는 벽을 세운다. 놓은 장치의 이름들을 돌려준다.
func way_out(dev: RefCounted, map: Dictionary, room: String, top: float, back: float, look: Dictionary, skip: Dictionary = {}) -> Array[String]:
	for m in dev.mounts(map, room):
		if str(m["what"]) != "exit":
			continue
		var h: Rect2 = m["hole"]
		var a: Rect2 = m["area"]
		var z: float = m["z"]
		k.mass(Vector3(a.position.x, top, back), Vector3(a.end.x + 340.0, a.end.y, z), {"sides": "l", "hollow": true})
		for c in [[a.position.x, top, h.position.x, a.end.y], [h.end.x, top, a.end.x + 340.0, a.end.y], [h.position.x, top, h.end.x, h.position.y]]:
			k.block(Vector3(float(c[0]), float(c[1]), back), Vector3(float(c[2]), float(c[3]), z), Kit.M.CONCRETE, look)
		k.close()
	var rest: Dictionary = map.duplicate()
	for key in skip:
		rest[key] = skip[key]
	return dev.place(rest, room)
