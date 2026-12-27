extends "res://tools/bake/Carve.gd"

# 내려앉은 갱도의 천장. 한 칸이 통째로 떨어져 쌓인 더미 셋과, 그 천장을 받치던 통나무 동발을 찍는다. Devices.gd 의 slump 가 부른다.
# 게임에서는 scripts/cut/CaveIn.gd 와 CutProp.gd 가 쓴다.
#
# 더미의 원점은 바닥에서 그 칸의 오른쪽 끝이다. 왼쪽으로 330 까지 꽉 차 있고 오른쪽 면은 발치로 갈수록 앞으로 나온다. 다음 칸이 떨어지면
# 새 더미가 이 더미의 앞을 덮는다. 천장(TALL) 위로는 함께 뜯겨 내려온 돌이 올라와 있어서, 다 떨어진 뒤에 천장의 끊긴 자리를 가린다.

const CHUNK: int = 51                               # device_shape.comp
const TALL: float = 472.0                           # 바닥에서 천장까지(CutMine.ROOF 가 128 일 때)
const TOP: float = 548.0                            # 그림에 담는 높이
const TOE: float = 62.0                             # 발치가 원점보다 앞으로 나온 만큼
const BACK: float = 46.0                            # 천장 쪽이 물러난 만큼
const RAW := Color(0.330, 0.312, 0.286)             # 막 깨진 콘크리트
const SOIL := Color(0.150, 0.122, 0.096)            # 위에서 함께 쏟아진 흙
const LOG := Color(0.330, 0.232, 0.142)
const YELLOW := Color(0.720, 0.500, 0.050)

# 더미의 오른쪽 면. y 는 바닥에서 잰 높이다
static func face_x(up: float) -> float:
	var t: float = clampf(up / TALL, 0.0, 1.0)
	return lerpf(TOE, -BACK, pow(t, 0.62))

func pile(kind: int) -> void:
	org = HERE
	var d := RandomNumberGenerator.new()
	d.seed = 4000 + kind * 37
	# 속을 메우는 흙과 큰 덩어리
	_put(Kit.S.BOX, Vector3(-210.0, -TOP * 0.5 + 34.0, -58.0), Vector3(150.0, TOP * 0.5 - 30.0, 14.0), Kit.M.CONCRETE, {"tint": SOIL * 0.5, "takes": false, "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8)})
	var up: float = 26.0
	var row: int = 0
	while up < TOP - 18.0:
		var x: float = face_x(up) - 44.0 - d.randf_range(0.0, 14.0)
		while x > -350.0:
			var half := Vector3(d.randf_range(40.0, 62.0), d.randf_range(30.0, 44.0), 34.0)
			var soil: bool = d.randf() < 0.42
			_put(Kit.S.ROCK, Vector3(x, -up + d.randf_range(-10.0, 10.0), -30.0 + d.randf_range(-8.0, 6.0)), half, Kit.M.CONCRETE,
				{"tint": (SOIL if soil else RAW) * d.randf_range(0.62, 0.92), "a": Vector4(9.0, 16.0, 0.0, 0.0), "wear": 0.9, "r": 1.0, "b": Vector4(0.0, 0.0, 0.8, 0.6), "seed": d.randi() % 250, "takes": false},
				Vector3(d.randf_range(-14.0, 14.0), d.randf_range(-30.0, 30.0), d.randf_range(-26.0, 26.0)))
			x -= half.x * 1.45
		up += 58.0
		row += 1
	# 사이사이의 덩이. 오른쪽 면에 가까울수록 많고 밝다
	for i in 74:
		var at: float = pow(d.randf(), 1.5)
		var h: float = d.randf_range(10.0, TOP - 26.0)
		var big: float = lerpf(30.0, 13.0, d.randf()) * lerpf(1.0, 0.8, h / TOP)
		var x: float = face_x(h) - big * 0.8 - at * 300.0
		var broken: bool = d.randf() < 0.55
		_put(CHUNK if broken else Kit.S.ROCK, Vector3(x, -h, -4.0 + d.randf_range(-6.0, 12.0)), Vector3(big * d.randf_range(0.9, 1.3), big * d.randf_range(0.55, 0.85), big * 0.9), Kit.M.CONCRETE,
			{"tint": (RAW if broken or d.randf() < 0.5 else SOIL * 1.4) * d.randf_range(0.80, 1.14), "a": Vector4(big * 0.09 if broken else big * 0.3, big * 0.16 + 1.0 if broken else big * 0.5, 0.0, 0.0), "r": 0.7, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.5, 0.3), "seed": d.randi() % 250, "takes": broken},
			Vector3(d.randf_range(-26.0, 26.0), d.randf_range(-50.0, 50.0), d.randf_range(-40.0, 40.0)))
	# 앞면을 타고 흘러내린 잔돌
	for i in 58:
		var h: float = pow(d.randf(), 1.7) * (TALL - 30.0)
		var big: float = d.randf_range(3.5, 10.0)
		_put(Kit.S.ROCK, Vector3(face_x(h) + d.randf_range(-20.0, 10.0), -h - big * 0.4, d.randf_range(2.0, 24.0)), Vector3(big * 1.25, big * 0.8, big), Kit.M.CONCRETE,
			{"tint": RAW * d.randf_range(0.7, 1.25), "a": Vector4(big * 0.4, big * 0.8, 0.0, 0.0), "r": 0.4, "wear": 0.7, "b": Vector4(0.0, 0.0, 0.4, 0.3), "seed": d.randi() % 250, "takes": false},
			Vector3(d.randf_range(-40.0, 40.0), d.randf_range(-60.0, 60.0), d.randf_range(-60.0, 60.0)))
	# 넓적한 천장판. 부러져 비스듬히 꽂혔다
	var plates: Array = [
		[[-6.0, 118.0, -34.0, 78.0], [-74.0, 300.0, 24.0, 86.0], [-180.0, 196.0, -12.0, 92.0], [-96.0, 446.0, 38.0, 70.0]],
		[[-30.0, 208.0, 41.0, 84.0], [2.0, 58.0, -16.0, 66.0], [-150.0, 372.0, -29.0, 90.0], [-230.0, 150.0, 18.0, 80.0]],
		[[-52.0, 262.0, -47.0, 82.0], [-8.0, 92.0, 21.0, 70.0], [-190.0, 420.0, 14.0, 88.0], [-132.0, 60.0, -9.0, 86.0]]][kind]
	for e in plates:
		_put(CHUNK, Vector3(float(e[0]) - 24.0, -float(e[1]), 12.0), Vector3(float(e[3]), 10.5, 30.0), Kit.M.CONCRETE, {"tint": RAW * d.randf_range(1.0, 1.16), "wear": 0.8, "b": Vector4(0.0, 0.0, 0.3, 0.2), "r": 0.6, "a": Vector4(3.4, 3.2, 0.0, 0.0), "seed": 11 + kind * 9 + int(float(e[1])) % 40, "takes": true}, Vector3(d.randf_range(-12.0, 12.0), 0.0, float(e[2])))
		var way := Vector2.RIGHT.rotated(deg_to_rad(float(e[2])))
		for j in 3:      # 판의 끝에서 나온 철근
			var from := Vector3(float(e[0]) - 24.0 + way.x * float(e[3]) * 0.86, -float(e[1]) + way.y * float(e[3]) * 0.86, 4.0 + 11.0 * float(j))
			var mid := from + Vector3(way.x, way.y, 0.0) * d.randf_range(14.0, 20.0)
			_rod(from, mid, 1.3, Color(0.250, 0.150, 0.090), Kit.M.RUST)
			_rod(mid, mid + Vector3(way.x * 9.0, way.y * 9.0 + d.randf_range(4.0, 12.0), 2.0), 1.3, Color(0.290, 0.170, 0.100), Kit.M.RUST)
	# 휘어 부러진 강재 버팀틀과 통나무
	var sets: Array = [
		[[-128.0, 470.0, -46.0, 262.0], [-46.0, 262.0, 34.0, 150.0]],
		[[-190.0, 330.0, -74.0, 452.0], [-34.0, 128.0, 62.0, 30.0]],
		[[-110.0, 180.0, -20.0, 330.0], [-210.0, 90.0, -110.0, 180.0]]][kind]
	for e in sets:
		_girder(Vector2(float(e[0]), -float(e[1])), Vector2(float(e[2]), -float(e[3])), 30.0)
	var logs: Array = [
		[[-60.0, 26.0, 74.0, 84.0], [-210.0, 380.0, -96.0, 344.0]],
		[[-96.0, 300.0, 6.0, 250.0], [-150.0, 80.0, -40.0, 26.0]],
		[[-40.0, 150.0, 58.0, 112.0], [-160.0, 280.0, -70.0, 236.0]]][kind]
	for e in logs:
		_log(Vector3(float(e[0]), -float(e[1]), 34.0), Vector3(float(e[2]), -float(e[3]), 40.0), 8.0, d.randi() % 90)
	for i in 6:      # 흙막이 널
		var h: float = d.randf_range(30.0, TALL - 40.0)
		_put(Kit.S.BOX, Vector3(face_x(h) - d.randf_range(10.0, 150.0), -h, 36.0), Vector3(d.randf_range(24.0, 40.0), 5.0, 1.8), Kit.M.WOOD, {"tint": LOG * d.randf_range(0.55, 0.85), "wear": 0.6, "r": 0.6, "seed": i * 13}, Vector3(0.0, d.randf_range(-16.0, 16.0), d.randf_range(-62.0, 62.0)))

# 두 점을 잇는 H형강. 앞에서는 복판과 두 플랜지가 보인다
func _girder(a: Vector2, b: Vector2, z: float) -> void:
	var mid: Vector2 = (a + b) * 0.5
	var turned := Vector3(0.0, 0.0, rad_to_deg((b - a).angle()))
	var half: float = a.distance_to(b) * 0.5
	var up: Vector2 = Vector2.UP.rotated((b - a).angle())
	var paint: Dictionary = {"tint": Color(0.150, 0.118, 0.092), "wear": 0.34, "r": 0.5, "b": Vector4(0.8, 0.3, 0.0, 0.2), "seed": int(absf(a.x))}
	_put(Kit.S.BOX, Vector3(mid.x, mid.y, z - 3.0), Vector3(half, 8.0, 1.6), Kit.M.RUST, paint, turned)
	for s in [-1.0, 1.0]:
		var off: Vector2 = up * 8.6 * float(s)
		_put(Kit.S.BOX, Vector3(mid.x + off.x, mid.y + off.y, z - 3.0), Vector3(half, 1.7, 8.0), Kit.M.RUST, paint, turned)

func _log(a: Vector3, b: Vector3, r: float, key: int, tone: float = 1.0) -> void:
	_rod(a, b, r, LOG * tone, Kit.M.WOOD, {"wear": 0.5, "r": 1.0, "seed": key, "takes": true})
	for e in [a, b]:
		var way: Vector3 = ((b - a).normalized()) * (1.0 if e == b else -1.0)
		_rod(e, (e as Vector3) + way * 1.2, r * 0.94, Color(0.560, 0.430, 0.270) * tone, Kit.M.WOOD, {"wear": 0.3, "seed": key + 1})

# 천장을 받치던 통나무 동발. 가운데가 터져 휘었고, 위험하다는 표시로 노란 띠를 둘렀다. what 은 0 성한 것, 1 아래 토막, 2 위 토막이다.
# 원점은 바닥이다. 부러진 자리의 높이는 SNAP 이다
const SNAP: float = 214.0

func prop(what: int) -> void:
	org = HERE
	var foot := Vector3(0.0, 0.0, 0.0)
	var knee := Vector3(7.0, -SNAP, 3.0)
	var head := Vector3(1.0, -TALL + 9.0, 0.0)
	if what != 2:
		_rod(foot, knee, 9.5, LOG, Kit.M.WOOD, {"wear": 0.5, "r": 1.2, "seed": 31, "takes": true})
		_put(Kit.S.BOX, Vector3(11.0, -3.0, 3.0), Vector3(12.0, 2.8, 9.0), Kit.M.WOOD, {"tint": LOG * 0.7, "wear": 0.5, "seed": 33}, Vector3(0.0, 0.0, -13.0))
		for y in [92.0, 110.0]:
			_rod(foot.lerp(knee, float(y) / SNAP) - Vector3(0.0, 4.6, 0.0), foot.lerp(knee, float(y) / SNAP) + Vector3(0.0, 4.6, 0.0), 10.0, YELLOW, Kit.M.PAINT, {"wear": 0.3, "seed": 35})
	if what != 1:
		_rod(knee, head, 9.0, LOG * 0.94, Kit.M.WOOD, {"wear": 0.5, "r": 1.2, "seed": 41, "takes": true})
		_put(Kit.S.BOX, head + Vector3(0.0, -4.6, 0.0), Vector3(25.0, 4.6, 12.0), Kit.M.WOOD, {"tint": LOG * 0.78, "wear": 0.5, "r": 0.8, "seed": 43})
	# 터진 자리의 가시. 속살이라 밝다
	for i in 13:
		var a: float = TAU * float(i) / 13.0
		var from := knee + Vector3(cos(a) * 6.6, 0.0, sin(a) * 6.6)
		var long: float = 13.0 + 17.0 * fposmod(sin(float(i) * 7.3 + 1.0) * 43.7, 1.0)
		var thin: float = 1.0 + 1.1 * fposmod(sin(float(i) * 3.9) * 91.3, 1.0)
		var lean := Vector3(cos(a) * 4.0, 0.0, sin(a) * 3.0)
		if what != 2:
			_rod(from + Vector3(0.0, 8.0, 0.0), from + lean + Vector3(0.0, -long * (1.0 if what == 1 else 0.7), 0.0), thin, Color(0.640, 0.490, 0.300), Kit.M.WOOD, {"wear": 0.2, "seed": 50 + i})
		if what != 1:
			_rod(from + Vector3(0.0, -8.0, 0.0), from + lean + Vector3(0.0, long * (1.0 if what == 2 else 0.7), 0.0), thin, Color(0.600, 0.450, 0.270), Kit.M.WOOD, {"wear": 0.2, "seed": 70 + i})

static func rows() -> Array:
	var out: Array = []
	out.append(part("slump", "prop_whole", "prop", [0], Rect2(-32.0, -TALL - 2.0, 64.0, TALL + 6.0), {"dots": 2.0, "eye": HERE.y - 150.0}))
	out.append(part("slump", "prop_low", "prop", [1], Rect2(-30.0, -SNAP - 34.0, 62.0, SNAP + 38.0), {"dots": 2.0, "eye": HERE.y - 150.0}))
	out.append(part("slump", "prop_top", "prop", [2], Rect2(-32.0, -TALL - 2.0, 64.0, TALL - SNAP + 36.0), {"dots": 2.0, "eye": HERE.y - 150.0}))
	for i in 3:
		out.append(part("slump", "slump_%s" % "abc"[i], "pile", [i], Rect2(-336.0, -TOP, 336.0 + 92.0, TOP + 6.0), {"dots": 1.5, "eye": HERE.y - 150.0}))
	return out
