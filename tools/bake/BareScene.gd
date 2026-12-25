extends "res://tools/bake/ShroudScene.gd"

# 최종 보스의 맨몸. 큰 두건(ShroudScene)이 흘러내린 뒤에 남는 작은 두건이다. tools/bake/shroud.py 가 큰 두건과 같은 길로 굽는다(--suit bare).
#
# 모양은 지금의 VEIL 의 두건 그대로다. 화면 귀퉁이의 얼굴(ui/VeilFace.gd)이 쓰는 겉면 함수를 여기서도 부르고, 빛의 실 대신 바랜 천의 올로 짠다.
# 같은 회사가 같은 설계로 만든 앞의 것이라는 이야기가 한눈에 보여야 하므로 모양을 따로 짓지 않는다.
# 얼굴 옆으로 나란히 내려오는 골도 화면 귀퉁이의 얼굴과 같은 수다(RIBS).
# 다른 점은 셋이다. 어깨의 자락이 찢겨 나가 짧고, 정수리에 케이블이 꽂히는 쇠 소켓이 있고, 옆머리를 다른 천으로 기웠다.
#
# 자리는 게임의 px 로 적는다(머리의 한가운데가 원점). 폭은 하나다. 가로 자리 u 는 얼굴의 한가운데에서 오른쪽으로 머리를 한 바퀴 도는 몫이고(0~1),
# 세로 자리는 정수리에서 천을 따라 내려온 거리(px)다. 올은 VeilFace 와 같이 똑바로 내려오다가 얼굴이 열린 자리에서 끊긴다.

const Face: GDScript = preload("res://scripts/ui/VeilFace.gd")
const HEAD_R: float = 50.0                # 머리의 반지름(px). VeilFace 의 1 이다
const MANY_U: int = 320
const OVER_U: float = 0.06                # 표에 더 담아 두는 만큼. 얼굴의 끝을 넘어선 자리를 물어도 이어진 면이 나온다
const SOCK_AT := Vector3(0.0, -73.0, -19.0)      # 소켓이 박힌 자리와
const SOCK_UP := Vector3(0.0, -0.988, -0.154)    # 그 소켓이 향한 쪽
const RIBS: float = 34.0                  # 화면 귀퉁이의 얼굴(VeilFace.threads)과 같은 수의 골
const LIGHT_L := Vector3(-16.8, 3.0, 24.0)       # 두 눈의 자리. VeilFace 와 같다(z 는 천에 빛이 고르게 닿도록 조금 물렸다)
const LIGHT_R := Vector3(16.8, 3.0, 24.0)

const BARE: Dictionary = {"a": Vector2(0.0, 1.0), "y": Vector2(0.0, 190.0), "up": 0.0, "tone": 1.0, "torn": 0.0}
# 기운 조각. [가로 자리, 세로 자리(px), 너비, 높이, 기운 각(도), 겹의 높이, 밝기]
const MEND: Array[Array] = [[0.795, 84.0, 25.0, 33.0, 8.0, 8.6, 0.84]]
# 꿰맨 자리. 이마의 오른쪽에서 정수리 쪽으로 난 찢긴 금이다. [가로 자리, 세로 자리]의 처음과 끝
const SCAR: Array[Vector2] = [Vector2(0.075, 38.0), Vector2(0.135, 12.0)]

var _tab: Array[PackedVector3Array] = []          # 줄마다 한 바퀴의 점
var _drop := PackedFloat32Array()                 # 줄마다 정수리에서 잰 거리
var _gape := PackedFloat32Array()                 # 줄마다 얼굴이 열린 각의 반
var _girth: float = 0.0
var _plain: bool = false                          # 골을 뺀 겉면을 묻는다. 게임의 메시는 성기어서 골을 담으면 윤곽이 들쭉날쭉해진다

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	eye = Vector2.ZERO
	s = Night.new(kit, 600.0 + eye.y - Kit.REST.y)
	land = 900.0
	who = 0
	_table()
	for i in _count():
		if solo == 0 or solo == i + 1:
			_as("p%d" % i, _sew.bind(i))
	_as("stitch", _stitches)
	_as("sock", _collar)
	if solo == 0:
		_as("void", _gloom)
	_spotlight(_swung(Vector3(1250.0, -1050.0, -760.0)), _swung(Vector3(80.0, -60.0, 0.0)), 130.0, 3.8, Color(0.82, 0.86, 1.0), Vector2(16.0, 28.0))
	_spotlight(_swung(Vector3(-1150.0, -1250.0, -800.0)), _swung(Vector3(-80.0, -90.0, 0.0)), 130.0, 2.8, Color(0.82, 0.86, 1.0), Vector2(16.0, 28.0))
	_spotlight(_swung(Vector3(-1340.0, -1120.0, 760.0)), _swung(Vector3(0.0, 0.0, 50.0)), 150.0, 2.0, Color(0.92, 0.93, 1.0), Vector2(16.0, 28.0))
	_soft(_swung(Vector3(-200.0, -1300.0, 1100.0)), Vector3.ZERO, 560.0, 0.20, Color(0.66, 0.66, 0.86), G.SKY)
	_soft(_swung(Vector3(1200.0, 300.0, 1300.0)), Vector3(0.0, 40.0, 0.0), 620.0, 0.30, Color(0.66, 0.67, 0.86), G.SKY)
	k.ball_light(LIGHT_L * U, 16.0, PURPLE, 72.0, G.EYE)
	k.ball_light(LIGHT_R * U, 16.0, PURPLE, 72.0, G.EYE2)
	_pose(Vector3(0.0, 5000.0, -3000.0), 200.0, 0.0, STAND)

func _many() -> int:
	return 1

func _row(_i: int) -> Dictionary:
	return BARE

func _patches() -> Array:
	return MEND

# ── 겉면 ──────────────────────────────────────────────────

func _table() -> void:
	if not _tab.is_empty():
		return
	for j in floori(Face.ROWS.size() / float(Face.STEP)):
		_gape.append(Face.ROWS[j * Face.STEP + 5])
		var line := PackedVector3Array()
		for i in MANY_U + 1:
			line.append(Face._point(j, fposmod(TAU * lerpf(-OVER_U, 1.0 + OVER_U, float(i) / float(MANY_U)), TAU)) * HEAD_R)
		var far: float = 0.0
		if j > 0:
			for i: int in [40, 100, 160, 220, 280]:
				far += line[i].distance_to(_tab[j - 1][i]) / 5.0
		_drop.append((_drop[j - 1] if j > 0 else 0.0) + far)
		_tab.append(line)
	for i in MANY_U:
		_girth += _tab[17][i].distance_to(_tab[17][i + 1]) / (1.0 + 2.0 * OVER_U)

# 정수리에서 down 만큼 내려온 자리가 몇째 줄인가. 소수점 밑은 다음 줄까지의 몫이다
func _line_of(down: float) -> float:
	var j: int = 0
	while j < _drop.size() - 2 and _drop[j + 1] < down:
		j += 1
	return float(j) + clampf((down - _drop[j]) / maxf(_drop[j + 1] - _drop[j], 0.001), 0.0, 1.6)

# 그 자리에서 얼굴이 열린 각의 반을 u 로 잰 것
func _open_at(down: float) -> float:
	var at_: float = _line_of(down)
	var j: int = mini(int(at_), _gape.size() - 2)
	return lerpf(_gape[j], _gape[j + 1], clampf(at_ - float(j), 0.0, 1.0)) / TAU

# 겉면의 한 점(px). u 는 가로 자리, down 은 정수리에서 내려온 거리, rise 는 겉으로 띄우는 만큼이다
func _at(u: float, down: float, rise: float = 0.0) -> Vector3:
	if u < -OVER_U:
		u += 1.0
	var row_: float = _line_of(down)
	var j: int = mini(int(row_), _drop.size() - 2)
	var f: float = row_ - float(j)
	var x: float = clampf((u + OVER_U) / (1.0 + 2.0 * OVER_U), 0.0, 1.0) * float(MANY_U)
	var i: int = mini(int(x), MANY_U - 1)
	var q: Vector3 = _tab[j][i].lerp(_tab[j][i + 1], x - float(i)).lerp(_tab[j + 1][i].lerp(_tab[j + 1][i + 1], x - float(i)), f)
	# 낡은 천이라 지금의 것보다 조금 우글쭈글하다. 윤곽은 그대로다
	rise += 0.9 * sin(u * 37.0 + down * 0.055 + 1.3 * sin(down * 0.041)) * smoothstep(18.0, 44.0, down)
	var rib: float = 0.5 + 0.5 * cos((u * RIBS + 0.10 * sin(down * 0.06 + u * 11.0)) * TAU)
	var low: float = smoothstep(33.0, 42.0, q.y)
	if not _plain:
		rise += (2.5 * pow(rib, 1.5) - 1.0) * smoothstep(6.0, 40.0, down) * (1.0 - 0.62 * low)
	# 목에 두른 천의 주름. 비스듬히 감겨 있다
	var wrap: float = (q.y - 41.0 - 5.0 * sin(u * TAU + 0.9)) / 14.5
	rise += low * 3.2 * (pow(0.5 + 0.5 * cos(wrap * TAU), 1.4) - 0.45) * (1.0 - 0.6 * smoothstep(64.0, 84.0, q.y))
	var mid := Vector3(0.0, clampf(q.y, -34.0, 200.0), -4.0)
	return q + (q - mid).normalized() * rise

func _where(_i: int, u: float, v: float) -> Vector2:
	return Vector2(u, lerpf(0.0, (BARE["y"] as Vector2).y, v))

func _on(i: int, u: float, v: float, rise: float = 0.0) -> Vector3:
	if i > 0:
		var e: Array = MEND[i - 1]
		var q := Vector2((u - 0.5) * float(e[2]), (v - 0.5) * float(e[3])).rotated(deg_to_rad(float(e[4])))
		return _at(float(e[0]) + q.x / _girth, float(e[1]) + q.y, float(e[5]) - 6.0 + 1.0 * sin(u * 5.0 + v * 7.0) + rise)
	return _at(u, lerpf(0.0, (BARE["y"] as Vector2).y, v), rise)

# 찢긴 끝의 높이(px). 어깨의 자락이 뜯겨 나가 목을 두른 데서 조금 내려온 데까지만 남아 있다. 군데군데 긴 가닥이 처져 있다
func _cut(u: float) -> float:
	var x: float = u * _girth / 19.0 + 0.8 * sin(u * 21.0) + 30.0
	var cell: float = floorf(x)
	var f: float = 2.0 * (x - cell) - 1.0
	var tip: float = 1.3 * (_chance(cell * 2.3 + 4.0) - 0.5)
	var long: float = 76.0 + 4.0 * sin(u * 9.0 + 1.0) + 24.0 * (0.9 * (_chance(cell * 1.7 + 9.3) - 0.5) - 0.42 * absf(f - tip) - 0.55 * pow(absf(f), 5.0))
	for e: Vector3 in [Vector3(0.21, 20.0, 5.0), Vector3(0.345, 15.0, 7.0), Vector3(0.66, 18.0, 6.0), Vector3(0.80, 24.0, 5.0)]:
		var w: float = absf(u - e.x) * _girth / e.z
		if w < 1.0:
			long = maxf(long, 68.0 + e.y * (1.0 - 0.5 * w * w))
	return long

func _there(i: int, u: float, down: float, rough: float) -> bool:
	if i > 0:
		return true
	for e: Vector4 in [Vector4(0.17, 128.0, 5.0, 7.0), Vector4(0.735, 118.0, 6.0, 5.0)]:
		if Vector2((u - e.x) * _girth / e.z, (down - e.y) / e.w).length() < rough:
			return false
	return down > 4.0 and absf(wrapf(u, -0.5, 0.5)) > _open_at(down) and _at(u, down).y < _cut(u)

# 얼굴의 둘레에 말아 기운 단. 가늘고 천보다 어둡다. 굵고 밝으면 잠수모의 둥근 창으로 보인다
func _finish(i: int) -> void:
	if i > 0:
		return
	for roll in 3:
		var rise: float = 0.9 - 0.6 * absf(float(roll) - 1.0)
		var pts := PackedVector3Array()
		var wides := PackedFloat32Array()
		var from: float = _drop[9]
		var to: float = _drop[26]
		var mid: float = (from + to) * 0.5
		for q in 97:                                        # 얼굴의 위에서 오른쪽으로 돌아 한 바퀴
			var a: float = TAU * float(q) / 96.0
			var down: float = mid - (to - from) * 0.5 * cos(a)
			var u: float = _open_at(down) * signf(sin(a) + 0.0001)
			var out_ := Vector2(sin(a), -cos(a)) * (-0.6 + 1.7 * float(roll))      # 올마다 바깥으로 조금씩 비켜난다
			pts.append(_at(u + out_.x / _girth, down + out_.y, rise) * U)
		for q in pts.size():
			wides.append(1.15 * U)
		_thread(pts, wides, 0.70, 0.3 + 0.1 * float(roll), 0)

# 찢긴 금을 꿰맨 검은 실
func _stitches() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(13.0, 5.0, 8.0))
	for q in 6:
		var at_: Vector2 = SCAR[0].lerp(SCAR[1], (float(q) + 0.5) / 6.0)
		var way: float = d.randf_range(-1.6, 1.6)
		var pts := PackedVector3Array()
		for w in 7:
			var f: float = lerpf(-1.0, 1.0, float(w) / 6.0)
			pts.append(_at(at_.x + f * 5.0 / _girth, at_.y + way * f, 1.9 * (1.0 - f * f) - (2.6 if absf(f) > 0.99 else 0.0)) * U)
		_black_line(pts, 0.85)

# ── 정수리의 소켓 ─────────────────────────────────────────

# 소켓의 옆모습. [가운데 줄에서 떨어진 거리, 천에서 솟은 높이](px). 밑이 넓은 테, 목, 위의 테, 속으로 파인 자리의 차례다
const RIM: Array[Vector2] = [Vector2(9.0, -6.0), Vector2(9.0, 1.0), Vector2(6.8, 2.4), Vector2(6.8, 6.2), Vector2(7.8, 7.0), Vector2(7.8, 9.6), Vector2(6.0, 10.2), Vector2(4.6, 9.0), Vector2(0.01, 9.0)]

func _sock_at(turn: float, r: float, h: float) -> Vector3:
	var side_ := Vector3(1.0, 0.0, 0.0)
	var fore: Vector3 = side_.cross(SOCK_UP).normalized()
	return SOCK_AT + SOCK_UP * h + (side_ * sin(turn) + fore * cos(turn)) * r

func _collar() -> void:
	var iron := {"tint": Color(0.115, 0.118, 0.128), "b": Vector4(0.9, 0.40, 0.0, 0.0)}
	var dark := {"tint": Color(0.010, 0.010, 0.013), "b": Vector4(0.0, 0.7, 0.0, 0.0)}
	var ring: Callable = func(r: float, low: float, high: float, o: Dictionary) -> void:
		k.bar(Kit.S.CYL, _sock_at(0.0, 0.0, low) * U, _sock_at(0.0, 0.0, high) * U, r * U, r * U, Kit.M.PLAIN, o)
	ring.call(9.0, -7.0, 1.0, iron)
	ring.call(6.6, 0.5, 6.6, dark)
	ring.call(7.8, 6.8, 9.8, iron)
	ring.call(4.8, 9.0, 10.1, dark)
	for i in 8:                                             # 목에 두른 이와, 아래 테의 나사
		var a: float = TAU * (float(i) + 0.5) / 8.0
		k.bar(Kit.S.CYL, _sock_at(a, 6.8, 1.6) * U, _sock_at(a, 6.8, 6.6) * U, 1.05 * U, 1.05 * U, Kit.M.PLAIN, iron)
		k.put(Kit.S.BALL, _sock_at(a + 0.39, 8.9, -1.4) * U, Vector3.ONE * 1.1 * U, Kit.M.PLAIN, {"tint": Color(0.17, 0.172, 0.18), "b": Vector4(0.9, 0.34, 0.0, 0.0)})

# 속의 어둠
func _gloom() -> void:
	k.put(Kit.S.BALL, Vector3(0.0, -4.0, -12.0) * U, Vector3(42.0, 46.0, 24.0) * U, Kit.M.PLAIN, {"tint": Color(0.005, 0.004, 0.007), "b": Vector4(0.0, 1.0, 0.0, 0.6)})

# ── 펼쳐 굽는 겉면 ────────────────────────────────────────

# 가로로는 두 끝이 얼굴 앞에서 맞닿으므로, 단이 담길 만큼만 넘긴다. 세로로는 넘기지 않는다
func _past(i: int) -> Rect2:
	if i > 0:
		return super(i)
	return Rect2(-2.2 / _girth, 0.0, 1.0 + 4.4 / _girth, 1.0)

func _spread(what: String, nu: int, nv: int) -> Dictionary:
	if what != "sock":
		return super(what, nu, nv)
	var pts := PackedVector3Array()
	var out := PackedVector3Array()
	for j in nv:
		var at_: float = float(j) / float(nv - 1) * float(RIM.size() - 1)
		var n: int = mini(int(at_), RIM.size() - 2)
		var e: Vector2 = RIM[RIM.size() - 1 - n].lerp(RIM[RIM.size() - 2 - n], at_ - float(n))      # 위에서 아래로
		var along: Vector2 = (RIM[RIM.size() - 2 - n] - RIM[RIM.size() - 1 - n]).normalized()
		for i in nu:
			var a: float = TAU * float(i) / float(nu - 1) - PI
			pts.append(_sock_at(a, e.x, e.y) * U)
			var flat: Vector3 = _sock_at(a, 1.0, 0.0) - _sock_at(a, 0.0, 0.0)
			out.append((flat * -along.y + SOCK_UP * along.x).normalized())
	return {"p": pts, "out": out}

func _net(what: String) -> Array:
	if what == "sock":
		return [65, 33, 3.0, 4.0, ["sock"]]
	return [161, 129, 7.0, 7.0, [what, "stitch"] if what == "p0" else [what]]

func form() -> Dictionary:
	var all: Dictionary = {}
	_plain = true
	for e: Array in [["p0", 65, 34, _girth, (BARE["y"] as Vector2).y], ["p1", 7, 8, _across(1) * _past(1).size.x, _tall(1) * _past(1).size.y], ["sock", 17, 17, 62.0, 40.0]]:
		var g: Dictionary = _spread(str(e[0]), int(e[1]), int(e[2]))
		all[e[0]] = {"nu": e[1], "nv": e[2], "p": _flat(g["p"]), "px": [snappedf(e[3], 0.1), snappedf(e[4], 0.1)]}
	# 얼굴이 열린 자리를 메우는 어둠의 둘레. 단의 바로 뒤에 놓여 틈이 보이지 않는다
	var hollow := PackedVector3Array()
	for q in 48:
		var a: float = TAU * float(q) / 48.0
		var down: float = (_drop[9] + _drop[26]) * 0.5 - (_drop[26] - _drop[9]) * 0.5 * cos(a)
		hollow.append(_at(_open_at(down) * signf(sin(a) + 0.0001) + 2.4 * sin(a) / _girth, down - 2.4 * cos(a), -1.2) * U)
	all["rim"] = _flat(hollow)
	all["fall"] = []
	all["shape"] = []
	all["plug"] = []
	_plain = false
	var top: Vector3 = _sock_at(0.0, 0.0, 9.0)
	all["crown"] = [top.x, top.y, top.z]
	return all
