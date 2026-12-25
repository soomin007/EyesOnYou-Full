extends "res://tools/bake/StoryScene.gd"

# 최종 보스의 새 몸(가면을 쓴 인형사)을 짓는 장면. tools/bake/puppet.py 가 PuppetBake.gd 로 굽는다.
# 가면과 손의 세라믹은 puppet_form.py 가 빚은 거푸집이고, 두건과 천과 고리와 케이블은 여기서 짓는다.
# 자리는 게임의 px 로 적고 U 를 곱해 장면의 단위로 옮긴다. 머리의 한가운데가 원점이다.

const PuppetTracer: GDScript = preload("res://tools/bake/PuppetTracer.gd")
const U: float = 10.0 / 3.0

var what: int = 0                # 0 머리, 1 손
var form_: int = 0               # 거친 판에서 견주는 생김새의 번호
var cell: int = 0                # 손의 거푸집 번호

const INK := Color(0.060, 0.054, 0.074)          # 어두운 천
const HEM := Color(0.105, 0.096, 0.125)         # 말린 단
const IRON := Color(0.150, 0.150, 0.165)
const BRASS := Color(0.42, 0.33, 0.20)
const VIOLET := Color(0.40, 0.12, 1.0)

var molds: Dictionary = {}

# 두건의 줄. [몫, 높이, 반너비, 앞뒤 반지름, 앞뒤 자리, 앞이 열린 각의 반]
const COWLS: Array[Array] = [
	[   # 성상: 뾰족한 베일이 얼굴을 지나 자락까지 한 장으로 갈라져 내린다
		[0.00, -132.0, 5.0, 5.0, -16.0, 0.0], [0.07, -122.0, 28.0, 30.0, -16.0, 0.0], [0.16, -102.0, 57.0, 58.0, -14.0, 0.0], [0.25, -78.0, 78.0, 73.0, -12.0, 0.0],
		[0.33, -52.0, 90.0, 80.0, -10.0, 0.58], [0.44, -12.0, 98.0, 82.0, -10.0, 0.80], [0.55, 32.0, 99.0, 80.0, -10.0, 0.83], [0.65, 76.0, 99.0, 76.0, -8.0, 0.70],
		[0.76, 124.0, 109.0, 78.0, -8.0, 0.46], [0.88, 186.0, 126.0, 82.0, -10.0, 0.32], [1.00, 262.0, 142.0, 88.0, -12.0, 0.27]],
	[   # 인형 머리: 두건은 벗겨져 목을 두르고, 그 밑으로 천이 종처럼 퍼진다
		[0.00, 74.0, 52.0, 46.0, -34.0, 0.0], [0.10, 62.0, 82.0, 66.0, -34.0, 0.0], [0.22, 78.0, 112.0, 84.0, -34.0, 0.0], [0.34, 104.0, 118.0, 88.0, -32.0, 0.0],
		[0.48, 134.0, 112.0, 80.0, -30.0, 0.0], [0.66, 178.0, 128.0, 82.0, -30.0, 0.0], [1.00, 264.0, 158.0, 92.0, -30.0, 0.0]],
	[   # 능면: 둥근 두건의 깊은 어둠에 작은 가면이 떠 있다
		[0.00, -112.0, 8.0, 8.0, -14.0, 0.0], [0.08, -108.0, 42.0, 42.0, -14.0, 0.0], [0.18, -92.0, 76.0, 74.0, -12.0, 0.0], [0.26, -70.0, 96.0, 90.0, -10.0, 0.0],
		[0.34, -44.0, 106.0, 97.0, -10.0, 0.62], [0.45, -4.0, 110.0, 99.0, -10.0, 0.86], [0.56, 38.0, 106.0, 94.0, -10.0, 0.74], [0.64, 70.0, 96.0, 86.0, -10.0, 0.0],
		[0.74, 108.0, 98.0, 78.0, -10.0, 0.0], [0.86, 168.0, 116.0, 80.0, -12.0, 0.0], [1.00, 246.0, 136.0, 88.0, -14.0, 0.0]],
]

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	eye = Vector2(0.0, 45.0 * U) if what == 0 else Vector2.ZERO
	s = Night.new(kit, 600.0 + eye.y - Kit.REST.y)
	land = 900.0
	who = 0
	body = [[0]]                 # 격자는 거푸집이 채운다(PuppetTracer.fill). 비어 있지 않다는 표시다
	molds = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("BAKE_JOB").get_base_dir() + "/molds.json"))["cells"]
	if what == 1:
		_as("hand", _mold.bind("hand%d" % cell, Vector3.ZERO))
		_lamps(Vector3(0.0, 0.0, 0.0), 200.0)
		return
	match form_:
		0:
			_as("back", _halo.bind(Vector3(0.0, -14.0, -74.0), 152.0, 0.0))
			_as("cloth", _cowl.bind(0, 210))
			_as("face", _mold.bind("mask", Vector3(0.0, 4.0, -2.0)))
			_as("back", _crown.bind(-118.0))
			_as("dark", _void.bind(Vector3(0.0, 0.0, -16.0), Vector3(84.0, 92.0, 48.0)))
		1:
			_as("back", _halo.bind(Vector3(0.0, 100.0, -30.0), 132.0, 78.0))
			_as("cloth", _cowl.bind(1, 230))
			_as("face", _mold.bind("mask", Vector3(0.0, 4.0, 0.0)))
			_as("face", _skull)
			_as("back", _crown.bind(-88.0))
		2:
			_as("back", _halo.bind(Vector3(0.0, -6.0, -84.0), 164.0, 0.0))
			_as("cloth", _cowl.bind(2, 220))
			_as("face", _mold.bind("small", Vector3(-2.0, 2.0, 18.0), Quaternion(Vector3.BACK, deg_to_rad(-7.0))))
			_as("back", _crown.bind(-104.0))
			_as("dark", _void.bind(Vector3(0.0, 0.0, -28.0), Vector3(96.0, 100.0, 46.0)))
		3:
			_as("back", _halo.bind(Vector3(0.0, -112.0, -20.0), 150.0, 74.0))
			_as("cloth", _curtain)
			_as("face", _mold.bind("mask", Vector3(0.0, 0.0, 4.0)))
			_as("face", _skull)
			_as("back", _crown.bind(-112.0))
		4:
			_as("back", _halo.bind(Vector3(0.0, -6.0, -84.0), 158.0, 0.0))
			_as("cloth", _cowl.bind(2, 220))
			_as("face", _mold.bind("half", Vector3(0.0, 2.0, 6.0)))
			_as("back", _crown.bind(-104.0))
			_as("dark", _void.bind(Vector3(0.0, 0.0, -28.0), Vector3(96.0, 100.0, 46.0)))
	_lamps(Vector3.ZERO, 360.0)

# 왼쪽 위에서 비껴 오는 빛이 가면을 빚고, 두 옆 뒤의 빛이 어두운 천의 윤곽을 딴다. 가면 뒤에서는 보라가 샌다
func _lamps(mid: Vector3, wide: float) -> void:
	var f: float = wide / 200.0
	_spotlight(Vector3(1250.0, -1050.0, -760.0) * f + mid, mid + Vector3(90.0, -60.0, 0.0), 130.0 * f, 11.0, Color(0.80, 0.86, 1.0), Vector2(18.0, 34.0))
	_spotlight(Vector3(-1150.0, -1250.0, -800.0) * f + mid, mid + Vector3(-90.0, -90.0, 0.0), 130.0 * f, 9.0, Color(0.80, 0.86, 1.0), Vector2(18.0, 34.0))
	_spotlight(Vector3(-900.0, -1500.0, 1000.0) * f + mid, mid + Vector3(0.0, 0.0, 60.0), 190.0 * f, 1.35, Color(1.0, 0.97, 0.93), Vector2(20.0, 36.0))
	_soft(Vector3(-200.0, -1200.0, 1500.0) * f + mid, mid, 700.0 * f, 0.09, Color(0.70, 0.74, 0.92), G.SKY)
	_soft(Vector3(1500.0, 300.0, 1100.0) * f + mid, mid + Vector3(0.0, 40.0, 0.0), 640.0 * f, 0.12, Color(0.60, 0.62, 0.90), G.SKY)
	if what == 0:
		for v in [Vector3(-46.0, 10.0, -22.0), Vector3(46.0, 10.0, -22.0), Vector3(0.0, 66.0, -20.0)]:
			k.ball_light(v * U, 14.0, VIOLET, 26.0, G.EYE)

func _mold(name_: String, at_: Vector3, turn_: Quaternion = Quaternion.IDENTITY) -> void:
	var m: Dictionary = molds[name_]
	var vox: float = float(m["vox"]) * U
	var c := Vector3(m["at"][0], m["at"][1], m["at"][2])
	var h := Vector3(m["half"][0], m["half"][1], m["half"][2])
	var mid := Vector3(m["mid"][0], m["mid"][1], m["mid"][2])
	k.put(PuppetTracer.MOLD, (at_ + turn_ * mid) * U, (h - Vector3.ONE) * vox, PuppetTracer.CLAY, {"a": Vector4(c.x, c.y, c.z, vox), "b": Vector4(1.0, 0.0, 0.0, 0.0), "quat": turn_, "r": 0.0})

func _void(at_: Vector3, half: Vector3) -> void:
	k.put(Kit.S.BALL, at_ * U, half * U, Kit.M.PLAIN, {"tint": Color(0.006, 0.005, 0.009), "b": Vector4(0.0, 1.0, 0.0, 0.8)})

# 정수리와 뒤통수까지 이어진 세라믹. 거친 판에서만 쓴다
func _skull() -> void:
	k.put(Kit.S.BALL, Vector3(0.0, -10.0, -40.0) * U, Vector3(57.0, 74.0, 62.0) * U, Kit.M.PAINT, {"tint": Color(0.52, 0.50, 0.485), "wear": 0.0, "b": Vector4(0.0, 0.0, 0.0, 0.0)})
	k.bar(Kit.S.CYL, Vector3(0.0, 40.0, -44.0) * U, Vector3(0.0, 118.0, -40.0) * U, 21.0 * U, 21.0 * U, Kit.M.STEEL, {"tint": IRON, "wear": 0.2})

# ── 천 ────────────────────────────────────────────────────

static func _on_row(rows: Array, t: float) -> PackedFloat32Array:
	var i: int = 0
	while i < rows.size() - 2 and float(rows[i + 1][0]) < t:
		i += 1
	var a: Array = rows[maxi(i - 1, 0)]
	var b: Array = rows[i]
	var c: Array = rows[i + 1]
	var d: Array = rows[mini(i + 2, rows.size() - 1)]
	var u: float = clampf((t - float(b[0])) / (float(c[0]) - float(b[0])), 0.0, 1.0)
	var out := PackedFloat32Array()
	for q in range(1, 6):
		out.append(cubic_interpolate(float(b[q]), float(c[q]), float(a[q]), float(d[q]), u))
	return out

static func _soft_noise(x: float) -> float:
	return sin(x * 1.7 + 0.4) * 0.5 + sin(x * 3.1 + 2.0) * 0.3 + sin(x * 5.3 + 1.0) * 0.2

# 두건 겉면의 한 점(px). a 는 앞에서 잰 각, t 는 정수리에서 자락까지의 몫
func _on_cowl(n: int, a: float, t: float) -> Vector3:
	var r: PackedFloat32Array = _on_row(COWLS[n], t)
	var hang: float = smoothstep(0.50, 0.95, t)
	var fold: float = cos(a * 7.0 + 0.9 * sin(a * 2.0 + 0.6)) + 0.35 * cos(a * 13.0 + 1.3)
	var up: float = smoothstep(0.02, 0.10, t) * (1.0 - smoothstep(0.24, 0.50, t))
	var out: float = 1.0 + hang * 0.085 * fold + up * 0.055 * cos(a * 5.0 + 0.5) + 0.020 * _soft_noise(a * 2.0 + t * 3.0)
	return Vector3(r[1] * sin(a) * out, r[0], r[3] + r[2] * cos(a) * out)

func _open_at(n: int, t: float) -> float:
	return maxf(_on_row(COWLS[n], t)[4], 0.0)

func _yarn(pts: PackedVector3Array, wide: PackedFloat32Array, tint: Color) -> void:
	var o: Dictionary = {"tint": tint, "b": Vector4(0.0, 0.85, 0.0, 0.0)}
	for i in range(1, pts.size()):
		var w: float = maxf(wide[i - 1], wide[i])
		k.bar(Kit.S.CONE, pts[i - 1] * U, pts[i] * U, w * U, w * U, Kit.M.PLAIN, o.merged({"a": Vector4(wide[i - 1] * U, wide[i] * U, 0.0, 0.0)}))
		k.put(Kit.S.BALL, pts[i] * U, Vector3.ONE * wide[i] * U, Kit.M.PLAIN, o)

func _cowl(n: int, ribs_: int) -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(4.0, 7.0, float(n)))
	for i in ribs_:
		var a: float = TAU * (float(i) + 0.5) / float(ribs_) - PI
		if absf(a) > 2.2:
			continue
		var pts := PackedVector3Array()
		var wide := PackedFloat32Array()
		var pale: float = d.randf_range(0.92, 1.08)
		var end_: float = 1.0 - 0.05 * d.randf()
		var t: float = 0.004
		while t <= end_:
			var open_: float = _open_at(n, t)
			if open_ > 0.03 and absf(a) < open_:
				if pts.size() > 1:
					_yarn(pts, wide, INK * pale)
				pts = PackedVector3Array()
				wide = PackedFloat32Array()
			else:
				var q: Vector3 = _on_cowl(n, a, t)
				var gap: float = maxf(1.2, Vector2(q.x, q.z - (-12.0)).length() * TAU / float(ribs_))
				var fat: float = gap * 1.12
				pts.append(q - Vector3(q.x, 0.0, q.z + 12.0).normalized() * fat * 0.8)
				wide.append(fat)
			t += 0.011
		if pts.size() > 1:
			_yarn(pts, wide, INK * pale)
	# 앞이 열린 자리를 두르는 말린 단
	for side in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var wide := PackedFloat32Array()
		var t: float = 0.0
		while t <= 0.97:
			var open_: float = _open_at(n, t)
			if open_ > 0.03:
				pts.append(_on_cowl(n, float(side) * open_, t) + Vector3(0.0, 0.0, 1.0))
				wide.append(3.6 + 0.4 * sin(t * 40.0))
			t += 0.010
		if pts.size() > 1:
			_yarn(pts, wide, HEM)

# 고리에서 앞이 갈라진 채 내려오는 천
func _curtain() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(2.0, 9.0, 5.0))
	var n: int = 250
	for i in n:
		var a: float = TAU * (float(i) + 0.5) / float(n) - PI
		var open_: float = 0.62
		if absf(a) < open_:
			continue
		var tuft: float = floorf(a * 5.2)
		var long: float = 300.0 + 60.0 * sin(tuft * 2.3) + d.randf_range(-6.0, 6.0)
		var pts := PackedVector3Array()
		var wide := PackedFloat32Array()
		for j in 40:
			var t: float = float(j) / 39.0
			var r: float = 1.0 - 0.20 * sin(PI * minf(t * 1.25, 1.0)) + 0.06 * cos(a * 26.0) * t
			pts.append(Vector3(148.0 * sin(a) * r, -108.0 + long * t + 14.0 * cos(a), -20.0 + 96.0 * cos(a) * r))
			wide.append(2.6)
		_yarn(pts, wide, INK * d.randf_range(0.9, 1.1))

# ── 쇠 ────────────────────────────────────────────────────

# 둥근 정비 레일. 등 다섯이 붙어 있다. lay 는 눕힌 각도(도)다. 0 이면 서 있다
func _halo(at_: Vector3, r: float, lay: float) -> void:
	var q := Quaternion(Vector3.RIGHT, deg_to_rad(lay))
	var o: Dictionary = {"tint": IRON, "wear": 0.35, "quat": q}
	for e in [[r, 3.0, 9.0], [r - 16.0, 3.0, 9.0], [r - 2.0, 14.0, 2.2]]:
		k.put(Kit.S.ARCH, at_ * U, Vector3(float(e[0]), float(e[0]), float(e[2])) * U, Kit.M.STEEL, o.merged({"a": Vector4(float(e[1]) * U, 0.0, 0.0, 0.0)}))
	for i in 40:
		var a: float = TAU * float(i) / 40.0
		k.put(Kit.S.BALL, (at_ + q * Vector3(sin(a) * (r - 8.0), -cos(a) * (r - 8.0), 2.6)) * U, Vector3(1.5, 1.5, 1.2) * U, Kit.M.STEEL, {"tint": IRON * 1.2, "wear": 0.3})
	for i in 5:
		var a: float = deg_to_rad(-72.0 + 36.0 * float(i))
		var c: Vector3 = at_ + q * Vector3(sin(a) * (r + 3.0), -cos(a) * (r + 3.0), 4.0)
		var face_: Vector3 = q * Vector3(0.0, 0.0, 1.0)
		k.bar(Kit.S.CYL, (c - face_ * 8.0) * U, (c + face_ * 6.0) * U, 11.0 * U, 11.0 * U, Kit.M.PAINT, {"tint": Color(0.10, 0.10, 0.115), "wear": 0.4})
		k.bar(Kit.S.TUBE, (c + face_ * 4.0) * U, (c + face_ * 9.0) * U, 12.0 * U, 12.0 * U, Kit.M.STEEL, {"tint": BRASS, "wear": 0.3, "a": Vector4(3.0 * U, 0.0, 0.0, 0.0)})
		k.put(Kit.S.BALL, (c + face_ * 5.5) * U, Vector3(8.0, 8.0, 3.5) * U, Kit.M.LAMP, {"tint": VIOLET.lerp(Color(0.8, 0.7, 1.0), 0.35), "b": Vector4(1.5 if i == 1 else 0.12, 0.0, 0.0, 0.0)})

# 정수리에서 천장으로 오르는 케이블 다발
func _crown(from: float) -> void:
	for i in 7:
		var u: float = (float(i) - 3.0) / 3.0
		var pts := PackedVector3Array()
		var wide := PackedFloat32Array()
		for j in 16:
			var t: float = float(j) / 15.0
			pts.append(Vector3(u * lerpf(16.0, 54.0 + 10.0 * sin(float(i) * 2.0), t * t), from + 16.0 - 190.0 * t, -16.0 + 10.0 * sin(float(i) * 1.7) - 10.0 * t))
			wide.append([4.6, 3.4, 5.6, 6.4, 5.0, 3.6, 4.8][i])
		_yarn(pts, wide, Color(0.050, 0.050, 0.060))
	k.put(Kit.S.ARCH, Vector3(0.0, from - 2.0, -16.0) * U, Vector3(24.0, 24.0, 5.0) * U, Kit.M.STEEL, {"tint": BRASS, "wear": 0.3, "quat": Quaternion(Vector3.RIGHT, PI * 0.5), "a": Vector4(5.0 * U, 0.0, 0.0, 0.0)})
