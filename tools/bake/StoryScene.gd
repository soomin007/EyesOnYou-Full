extends "res://tools/bake/ActsScene.gd"

# 이야기 화면의 3D 장면. tools/bake/story.py 가 TitleBake.gd 로 굽는다. 무엇이 어디에 있는지는 예전 그림(DisposalArt.gd, EndingArt.gd)을 따른다.
#
#   0        브리핑의 목표 카드에 놓인 드라이브
#   1 ~ 4    드라이브를 처리하는 화면(extract, destroy, conceal, leave)
#   10 ~ 18  결말(extract, destroy, conceal, leave 의 hi 와 lo 를 차례로, 끝이 truth)
#   19       옛 VEIL(최종 보스)
#   20       SENTINEL(막 3의 보스)의 새 모습
#   21       마지막 복도의 끝. 드라이브만 남은 보관실
#
# 드라이브는 어느 화면에서나 _drive 하나로 짓는다. 앞판(z 0)이 화면과 나란하면 눈이 어디에 있어도 같은 자리에 같은 크기로 보이므로,
# 처리 화면은 장마다 눈을 달리 두어도 드라이브의 앞판이 어긋나지 않는다.

const SEEN: Array[Vector2] = [Vector2(464.0, 264.0), Vector2(640.0, 330.0), Vector2(640.0, 130.0), Vector2(640.0, 250.0), Vector2(560.0, 262.0)]
const LAST_SEEN: Array[Vector2] = [Vector2(700.0, 424.0), Vector2(700.0, 424.0), Vector2(700.0, 420.0), Vector2(700.0, 420.0), Vector2(850.0, 398.0), Vector2(780.0, 404.0),
	Vector2(700.0, 360.0), Vector2(700.0, 360.0), Vector2(720.0, 432.0), Vector2(720.0, 432.0), Vector2(640.0, 400.0), Vector2(640.0, 24.0)]      # 결말의 눈
const CYAN := Color(0.13, 0.76, 1.0)
const AMBER := Color(1.0, 0.50, 0.12)

var page: int = 0

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	eye = SEEN[page] if page < 10 else LAST_SEEN[page - 10]
	s = Night.new(kit, 600.0 + eye.y - Kit.REST.y)
	match page:
		0: _card()
		1: _case()
		2: _furnace()
		3: _pocket()
		4: _pedestal()
		10, 11: _road(page == 10)
		12, 13: _ashes(page == 12)
		14: _way_out()
		15: _bus_stop()
		16, 17: _last_hall(page == 16)
		18: _the_veil()
		19: _the_old()
		20: _hulk_page()
		21: _store_room()
	if body.is_empty():            # 격자에는 몸이 하나 있어야 한다. 아무도 없는 화면에서는 담기만 하고 세우지 않는다
		who = 0
		_person(Vector3(0.0, 2000.0, 0.0), 200.0, 0.0, 0.0)

# to 를 비추는 네모난 등. from 에서 이만한 세기(e)가 닿는다. wide 는 등의 반 크기다
func _soft(from: Vector3, to: Vector3, wide: float, e: float, col: Color, group: int) -> void:
	var d: Vector3 = (to - from).normalized()
	var u: Vector3 = Vector3.UP.cross(d).normalized()
	k.rect_light(from, u * wide, d.cross(u).normalized() * wide, d, col, e * from.distance_squared_to(to) / (4.0 * wide * wide), 50.0, 84.0, group)

# ── 드라이브 ──────────────────────────────────────────────
# 서버에서 뽑아 손에 쥐고 나올 수 있는 납작한 쇠 카트리지다. 단위는 처리 화면의 1px 이고 너비 192, 높이 116, 두께 24 다. 원점은 앞판의 가운데다.
# 모양과 겉은 gl/shape_drive.comp 와 gl/matter_drive.comp 에 있다. 얼굴도 손잡이도 없다. 가운데의 좁은 틈 속에 VEIL 의 천과 같은 올이 촘촘히 늘어져 있다.
# 꺼진 올은 _drive 가 걸고 빛나는 올은 _lit 이 건다. 빛나는 올만 다른 층에 담아야 게임에서 숨 쉬게 할 수 있다.

var org := Vector3.ZERO
var turn := Basis.IDENTITY
var big: float = 1.0

const SHELL := Color(0.088, 0.098, 0.114)
const SLIT_Y: float = -3.0       # 틈의 가운데
const GOLD := Color(0.80, 0.55, 0.23)

func _to(v: Vector3) -> Vector3:
	return org + turn * (v * big)

# 드라이브의 좌표로 적는 상자. round 를 적으면 모서리가 진짜로 둥글다
func _db(lo: Vector3, hi: Vector3, mat: int, o: Dictionary = {}) -> void:
	var e: Dictionary = o.duplicate()
	var half: Vector3 = (hi - lo) * 0.5 * big
	e["quat"] = turn.get_rotation_quaternion()
	e["r"] = float(o.get("round", o.get("r", 0.6))) * big
	if o.has("round"):
		e["a"] = Vector4(half.y * 2.002, 0.0, 0.0, 0.0)
	k.put(Kit.S.PLATES if o.has("round") else Kit.S.BOX, _to((lo + hi) * 0.5), half, mat, e)

func _dr(a: Vector3, b: Vector3, r: float, mat: int, o: Dictionary = {}) -> void:
	k.bar(Kit.S.CYL, _to(a), _to(b), r * big, r * big, mat, o)

# 스스로 빛나는 유리. 빛은 부르는 쪽이 따로 단다
func _dglow(at_: Vector3, half: Vector3, col: Color, power: float) -> void:
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BALL, _to(at_), half * big, Kit.M.LAMP, {"quat": turn.get_rotation_quaternion(), "tint": col, "b": Vector4(power, 0.0, 0.0, 0.0)})
	k.kind = keep

# seen 은 틈에서 새어 나와 둘레에 닿는 빛의 밝기(0 이면 꺼져 있다), led 는 상태등의 밝기, hot 은 달아오른 정도, soot 는 그을음의 몫이다
func _drive(seen: float, led: float, hot: float = 0.0, soot: float = 0.0) -> void:
	var gold: Color = GOLD.lerp(Color(0.030, 0.026, 0.022), 0.9 * clampf(soot - 0.4, 0.0, 1.0))      # 불에 그을리면 단자도 검어진다
	k.put(Tracer.DRIVE, _to(Vector3(0.0, 0.0, -12.0)), Vector3(96.0, 58.0, 12.0) * big, Tracer.DRIVE_SKIN,
		{"quat": turn.get_rotation_quaternion(), "a": Vector4(big, 0.0, 0.0, 0.0), "tint": Color(0.385, 0.392, 0.405), "wear": 0.62, "seed": 11, "b": Vector4(hot, soot, 0.0, 0.0)})
	if big < 0.3:      # 결말에서는 손톱만 하게 보인다. 올을 낱낱이 걸지 않고 빛나는 줄 하나로 둔다
		if seen > 0.0:
			var keep: int = k.kind
			k.kind = Kit.LENS
			_db(Vector3(-57.0, SLIT_Y - 6.0, -4.0), Vector3(57.0, SLIT_Y + 6.0, 1.0), Kit.M.LAMP, {"tint": Color(0.30, 0.86, 1.0), "b": Vector4(1.9 * seen, 0.0, 0.0, 0.0), "r": 0.0})
			k.kind = keep
	else:
		var d: RandomNumberGenerator = st.dice(Vector3(5.0, 8.0, 1.0))
		var x: float = -61.0
		while x < 61.0:      # 꺼진 올. 두 겹으로 촘촘하다
			for z in [-15.5, -11.0]:
				var r: float = d.randf_range(0.42, 0.74)
				var lean: float = d.randf_range(-1.1, 1.1)
				k.bar(Kit.S.CYL, _to(Vector3(x - lean, SLIT_Y - 5.0, float(z) + d.randf_range(-1.6, 1.6))), _to(Vector3(x + lean, SLIT_Y + 5.0, float(z) + d.randf_range(-1.6, 1.6))), r * big, r * big, Kit.M.PLAIN, {"tint": Color(0.045, 0.118, 0.138) * d.randf_range(0.6, 1.4), "b": Vector4(0.0, 0.8, 0.0, 0.0)})
			x += d.randf_range(1.05, 1.75)
	if seen > 0.0:      # 틈의 아가리에서 새는 빛. 올이 몰린 데가 밝다
		for e in [[-48.0, 0.6], [-24.0, 1.3], [0.0, 0.8], [24.0, 1.1], [48.0, 0.7]]:
			k.rect_light(_to(Vector3(float(e[0]), SLIT_Y, -7.0)), turn.x * 12.0 * big, turn.y * 3.2 * big, turn.z, CYAN, 2.2 * seen * float(e[1]), 70.0, 89.0, G.EYE)
	# 서버에 꽂히던 금빛 단자. 전원이 지나는 것은 길고 넓다
	var fx: float = -56.0
	for i in 12:
		var wide: float = 7.0 if i < 2 or i == 11 else 4.4
		_db(Vector3(fx, 47.2 if i < 2 or i == 11 else 48.8 + 0.8 * float(i % 2), -5.2), Vector3(fx + wide, 57.0, -3.5), Kit.M.STEEL, {"tint": gold, "r": 0.4, "wear": 0.0, "b": Vector4(-0.8, 0.0, 0.0, 0.0), "seed": 60 + i})
		fx += wide + 2.2
	# 작은 상태등. 멀리서도 켜진 것이 보여야 하므로 결말에서는 크게 둔다
	if led > 0.0:
		var dot: float = 3.2 if big < 0.3 else 1.0
		_dglow(Vector3(56.0, 50.0, -2.6 + 1.6 * (dot - 1.0)), Vector3(2.3, 2.3, 1.6) * dot, AMBER, 5.0 * led)
		k.ball_light(_to(Vector3(56.0, 50.0, 3.0)), 2.2 * big, AMBER, 26.0 * led, G.EYE2)
	else:
		k.put(Kit.S.BALL, _to(Vector3(56.0, 50.0, -2.8)), Vector3(2.3, 2.3, 1.6) * big, Kit.M.PLAIN, {"tint": Color(0.10, 0.052, 0.018)})

# 빛나는 올. 가는 올이 촘촘히 깔리고, 굵고 밝은 올 몇 가닥이 고르지 않게 섞여 그 앞을 지난다. 천의 주름처럼 몰린 데는 더 밝다
func _lit(seen: float) -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(7.0, 3.0, 12.0))
	var keep: int = k.kind
	k.kind = Kit.LENS
	var x: float = -60.6
	while x < 60.6:
		var fold: float = _fold(x)
		_ray(d, x, -9.6 + 2.0 * fold, d.randf_range(0.26, 0.40), (0.05 + 0.42 * fold) * d.randf_range(0.3, 1.4) * seen, 0.7)
		x += d.randf_range(1.2, 2.1)
	x = -58.0
	while x < 59.0:
		var fold: float = _fold(x)
		_ray(d, x, -6.6, d.randf_range(0.46, 0.80), (0.16 + 1.15 * fold) * d.randf_range(0.5, 1.35) * seen, 0.5)
		x += d.randf_range(2.6, 7.6) * lerpf(1.35, 0.7, fold)
	k.kind = keep

func _fold(x: float) -> float:
	return pow(0.5 + 0.5 * sin(x * 0.131 + 1.7 * sin(x * 0.041 + 2.0) + 0.9), 1.6)

func _ray(d: RandomNumberGenerator, x: float, z: float, r: float, power: float, stray: float) -> void:
	var lean: float = 0.9 * sin(x * 0.09 + 1.0) + d.randf_range(-stray, stray)
	k.bar(Kit.S.CYL, _to(Vector3(x - lean, SLIT_Y - 5.0, z)), _to(Vector3(x + lean, SLIT_Y + 5.0, z + d.randf_range(-0.8, 0.8))), r * big, r * big, Kit.M.LAMP,
		{"tint": CYAN.lerp(Color(0.72, 0.96, 1.0), clampf(power * 0.45, 0.0, 0.8)), "b": Vector4(power, 0.0, 0.0, 0.0)})

# ── 0. 목표 카드 ──────────────────────────────────────────
# 어두운 작업대에 눕혀 둔 드라이브를 비스듬히 위에서 본다. 틈은 꺼져 있고 상태등만 켜져 있다. 카드(232x132)의 네 배로 짓는다.

func _card() -> void:
	var tip := Basis(Vector3.RIGHT, deg_to_rad(-50.0))
	org = Vector3(462.0, 250.0, 0.0)
	big = 2.72
	turn = tip
	_as("table", func() -> void:
		_db(Vector3(-900.0, 24.4, -900.0), Vector3(900.0, 44.0, 500.0), Kit.M.PLAIN, {"tint": Color(0.018, 0.021, 0.026), "seed": 4, "b": Vector4(0.0, 1.0, 0.0, 0.5)}))
	turn = tip * Basis(Vector3.UP, deg_to_rad(-24.0)) * Basis(Vector3.RIGHT, deg_to_rad(90.0))
	_as("drive", _drive.bind(0.0, 1.0))
	_soft(Vector3(-420.0, -760.0, 640.0), Vector3(464.0, 264.0, 0.0), 240.0, 2.1, Color(0.86, 0.93, 1.0), G.LAMP)
	_soft(Vector3(1300.0, -700.0, -260.0), Vector3(464.0, 264.0, 0.0), 150.0, 1.4, Color(0.70, 0.83, 1.0), G.LAMP)

# ── 1. 반출 ───────────────────────────────────────────────
# 작업대를 바로 위에서 내려다본다. 드라이브 모양으로 파낸 완충재에 드라이브가 누워 있고, 운반함의 뚜껑은 위쪽 경첩에 걸려 열려 있다.
# 새벽 해가 오른쪽의 낮은 창으로 들어와 운반함을 스치고 창살의 그림자가 작업대에 눕는다. 의뢰인에게 갈 꼬리표는 손잡이에 묶여 있다.
# phase 는 뚜껑이 닫힌 정도다. 0 이면 열려 있고 SHUT 이면 다 닫혀 걸쇠까지 채운 것이며 -2 이면 뚜껑이 없다. story.py 가 한 장씩 구워 누르는 동안 넘긴다.

const SUN := Color(1.0, 0.72, 0.42)
const DAWN := Color(1.0, 0.60, 0.30)
const DAY := Vector3(0.815, 0.300, 0.495)      # 해가 있는 쪽
const NEST := Vector3(640.0, 304.0, 0.0)       # 운반함의 가운데. 아가리가 z 0 이다
const DESK_Z: float = -46.0
const SHUT: int = 23
const LATCH: int = 4                           # 마지막 몇 장에서는 뚜껑이 멎고 걸쇠가 눕는다
const WIDE: float = 118.0                      # 다 열렸을 때의 각도
const ALLOY := Color(0.215, 0.226, 0.244)

func _case() -> void:
	org = NEST
	var step_: int = clampi(phase, 0, SHUT)
	var lid: float = WIDE * (1.0 - clampf(float(step_) / float(SHUT - LATCH), 0.0, 1.0))
	var hook: float = 90.0 * clampf(float(step_ - (SHUT - LATCH)) / float(LATCH), 0.0, 1.0)
	_as("bench", _desk)
	_as("bench", _tag)
	_as("case", _tray.bind(hook))
	if phase != -2:      # 뚜껑이 없는 그림. 뚜껑이 작업대에 드리운 그늘을 따로 재는 데 쓴다
		_as("lid", _lid.bind(lid))
	else:
		_as("lid", func() -> void: pass)
	_as("drive", _drive.bind(1.0, 0.0))
	_as("thread", _lit.bind(1.0))
	_as("sash", _sash)
	var aim := Vector3(800.0, 330.0, DESK_Z)
	_spotlight(aim + DAY.normalized() * 2600.0, aim, 24.0, 6.4, DAWN, Vector2(13.0, 17.0))
	_soft(Vector3(1500.0, 760.0, 1000.0), NEST, 260.0, 0.50, Color(1.0, 0.76, 0.55), G.SKY)      # 해가 닿은 벽에서 되돌아오는 빛
	_soft(Vector3(-160.0, -620.0, 1500.0), NEST, 420.0, 0.54, Color(0.55, 0.72, 1.0), G.SKY)     # 아직 밤인 쪽의 하늘빛
	_soft(Vector3(120.0, 420.0, 1280.0), NEST, 150.0, 0.16, Color(0.62, 0.78, 1.0), G.SKY)

# 해와 작업대 사이의 창틀. 그림에는 들지 않고 빛만 자른다
func _sash() -> void:
	var w: Vector3 = DAY.normalized()
	var u: Vector3 = Vector3(0.0, 0.0, 1.0).cross(w).normalized()      # 바닥과 나란한 쪽
	var v: Vector3 = w.cross(u)
	var at_: Vector3 = Vector3(800.0, 330.0, DESK_Z) + w * 760.0
	var face := Basis(u, v, w).get_rotation_quaternion()
	for e in [[-600.0, 0.0, 408.0, 700.0], [560.0, 0.0, 408.0, 700.0], [0.0, -412.0, 200.0, 300.0], [0.0, 466.0, 200.0, 300.0], [-46.0, 0.0, 7.0, 170.0], [0.0, 34.0, 196.0, 6.0]]:
		k.put(Kit.S.BOX, at_ + u * float(e[0]) + v * float(e[1]), Vector3(float(e[2]), float(e[3]), 6.0), Kit.M.PLAIN, {"quat": face, "tint": Color(0.02, 0.02, 0.022), "r": 0.0})

func _desk() -> void:
	var steel: Dictionary = {"tint": Color(0.050, 0.056, 0.066), "wear": -0.4, "r": 1.6, "takes": true}
	# 가로로 난 이음매는 두지 않는다. 어느 높이에 두어도 그 위에 앉는 글을 가로지른다
	for e in [[-700.0, -500.0, 262.0, 1300.0, 5], [266.0, -500.0, 1330.0, 1300.0, 9], [1334.0, -500.0, 2100.0, 1300.0, 3]]:
		k.block(Vector3(float(e[0]), float(e[1]), DESK_Z - 14.0), Vector3(float(e[2]), float(e[3]), DESK_Z), Kit.M.PAINT, steel.merged({"seed": int(e[4])}, true))
	for x in [244.0, 284.0, 1312.0]:
		for y in [22.0, 200.0, 378.0, 540.0]:
			k.put(Kit.S.BALL, Vector3(float(x), float(y), DESK_Z), Vector3(4.2, 4.2, 1.6), Kit.M.STEEL, {"tint": Color(0.13, 0.135, 0.145), "b": Vector4(-0.8, 0.0, 0.0, 0.0)})

func _alloy(what: int, at_: Vector3, half: Vector3, q: Quaternion, seed_: int) -> void:
	k.put(Tracer.DRIVE, at_, half, Tracer.DRIVE_SKIN, {"quat": q, "a": Vector4(1.0, float(what), 0.0, 0.0), "tint": ALLOY, "wear": 0.5, "seed": seed_})

# 운반함의 몸. 앞쪽(아래)에 걸쇠 둘과 손잡이가 있다. hook 은 걸쇠가 일어선 각도다
func _tray(hook: float) -> void:
	_alloy(1, NEST, Vector3(153.0, 111.0, 47.0), Quaternion.IDENTITY, 21)
	var dark: Dictionary = {"tint": Color(0.040, 0.043, 0.050), "wear": 0.0, "r": 1.4, "b": Vector4(-0.8, 0.0, 0.0, 0.0)}
	var bright: Dictionary = {"tint": Color(0.30, 0.31, 0.33), "wear": 0.0, "r": 1.2, "b": Vector4(-0.8, 0.0, 0.0, 0.0)}
	var front: float = NEST.y + 110.0
	for sx in [-1.0, 1.0]:
		var x: float = NEST.x + 92.0 * float(sx)
		k.block(Vector3(x - 17.0, front - 1.0, -30.0), Vector3(x + 17.0, front + 4.0, -5.0), Kit.M.STEEL, dark)
		k.bar(Kit.S.CYL, Vector3(x - 15.0, front + 6.0, -9.0), Vector3(x + 15.0, front + 6.0, -9.0), 2.6, 2.6, Kit.M.STEEL, bright)
		var up := Basis(Vector3.RIGHT, deg_to_rad(hook))
		k.put(Kit.S.PLATES, Vector3(x, front + 6.0, -9.0) + up * Vector3(0.0, 15.0, 0.0), Vector3(13.0, 14.0, 1.7), Kit.M.STEEL, bright.merged({"quat": up.get_rotation_quaternion(), "a": Vector4(28.05, 0.0, 0.0, 0.0), "r": 1.5}, true))
		k.put(Kit.S.BOX, Vector3(x, front + 6.0, -9.0) + up * Vector3(0.0, 25.0, 1.4), Vector3(9.0, 1.0, 0.8), Kit.M.STEEL, dark.merged({"quat": up.get_rotation_quaternion()}, true))
		k.block(Vector3(NEST.x + 40.0 * float(sx) - 7.0, front - 1.0, -32.0), Vector3(NEST.x + 40.0 * float(sx) + 7.0, front + 8.0, -16.0), Kit.M.STEEL, dark)
		k.bar(Kit.S.CYL, Vector3(NEST.x + 92.0 * float(sx) - 22.0, NEST.y - 113.0, -1.0), Vector3(NEST.x + 92.0 * float(sx) + 22.0, NEST.y - 113.0, -1.0), 4.4, 4.4, Kit.M.STEEL, bright)
	st.run([Vector3(NEST.x - 40.0, front + 4.0, -24.0), Vector3(NEST.x - 40.0, front + 27.0, -25.0), Vector3(NEST.x + 40.0, front + 27.0, -25.0), Vector3(NEST.x + 40.0, front + 4.0, -24.0)], 3.4, {"bend": 9.0, "mat": Kit.M.STEEL, "tint": Color(0.085, 0.090, 0.10), "b": Vector4(-0.8, 0.0, 0.0, 0.0)})

# 뚜껑. open_ 은 열린 각도다. 경첩은 위쪽 모서리에 있다
func _lid(open_: float) -> void:
	var hinge := Vector3(NEST.x, NEST.y - 113.0, 0.4)
	var way := Basis(Vector3.RIGHT, deg_to_rad(open_))
	_alloy(2, hinge + way * (Vector3(NEST.x, NEST.y, 0.4) - hinge), Vector3(153.0, 111.0, 22.0), (way * Basis(Vector3.RIGHT, PI)).get_rotation_quaternion(), 27)

# 의뢰인에게 갈 짐에 묶는 꼬리표
func _tag() -> void:
	var way := Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(17.0))
	var at_ := Vector3(872.0, 470.0, DESK_Z + 1.6)
	k.put(Tracer.DRIVE, at_, Vector3(57.0, 28.0, 14.0), Tracer.DRIVE_SKIN, {"quat": way.get_rotation_quaternion(), "a": Vector4(1.0, 3.0, 0.0, 0.0), "tint": Color(0.50, 0.415, 0.285), "seed": 5})
	var hole: Vector3 = at_ + way * Vector3(-45.0, 0.0, 1.0)
	_curve([Vector3(680.0, 437.0, -24.0), Vector3(700.0, 492.0, -44.0), Vector3(770.0, 420.0, -44.0), hole], 1.0, Color(0.34, 0.29, 0.21))
	_curve([Vector3(676.0, 443.0, -28.0), Vector3(716.0, 474.0, -44.0), Vector3(764.0, 484.0, -44.0), hole + Vector3(0.0, 1.0, 0.0)], 1.0, Color(0.34, 0.29, 0.21))

# ── 2. 파기 ───────────────────────────────────────────────
# 소각로의 아가리를 바로 앞에서 본다. 쇠벽(앞면이 z 150)에 뚫린 네모난 아가리 속은 내화 벽돌을 두른 굴이고, 드라이브는 쇠살 위에 서 있다.
# 불꽃은 그림에 없다. 달아오른 벽돌과 숯이 빛을 내고, 불길은 게임이 드라이브의 앞과 뒤에 따로 얹는다(burn.py, flame_film.gdshader).
# phase 0 은 숯만 붉은 낮은 불이고, 1 은 다 타오른 불, 2 는 그 사이의 드라이브다. 드라이브는 달아오르지 않고 검게 그을린다. 불길을 등지고 검은 모습으로 끝까지 보여야 한다.

const EMBER := Color(1.0, 0.20, 0.035)
const FIRE := Color(1.0, 0.29, 0.055)
const MOUTH_Z: float = 150.0
const MOUTH := Vector2(640.0, 294.5)      # 아가리의 가운데
const RAKE: float = 362.0                 # 쇠살의 윗면. 드라이브의 아래 끝이 여기에 닿는다
const PIT: float = -430.0

func _heat(low: float, high: float) -> float:
	return high if phase == 1 else (lerpf(low, high, 0.55) if phase == 2 else low)

func _forged(shape: int, at_: Vector3, half: Vector3, what: int, hot: float, o: Dictionary = {}) -> void:
	k.put(shape, at_, half, Tracer.DRIVE_SKIN, {"b": Vector4(hot, 0.0, 0.0, float(what)), "tint": Color(0.058, 0.056, 0.058), "wear": 0.5, "r": 2.0}.merged(o, true))

func _mass(lo: Vector3, hi: Vector3, what: int, hot: float, o: Dictionary = {}) -> void:
	_forged(Kit.S.BOX, (lo + hi) * 0.5, (hi - lo) * 0.5, what, hot, o)

func _furnace() -> void:
	org = Vector3(640.0, 304.0, 0.0)
	_as("inside", _kiln)
	_as("rack", _rack)
	_as("drive", _drive.bind(0.62, 0.0, 0.0, 1.55 if phase == 1 else (0.92 if phase == 2 else 0.25)))
	_as("thread", _lit.bind(1.0))
	_as("front", _mouth)
	# 숯이 밑에서 비추는 빛. 살대 사이로 올라와 드라이브의 아래 모서리와 단자에 걸린다
	k.rect_light(Vector3(640.0, 440.0, -170.0), Vector3(225.0, 0.0, 0.0), Vector3(0.0, 0.0, 210.0), Vector3(0.0, -1.0, 0.0), EMBER, 2.1, 70.0, 89.0, G.LAMP)
	k.rect_light(Vector3(640.0, 432.0, 62.0), Vector3(130.0, 0.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(0.0, -1.0, -0.25).normalized(), Color(1.0, 0.27, 0.06), 9.0, 70.0, 89.0, G.LAMP)
	k.rect_light(Vector3(640.0, 398.0, -120.0), Vector3(240.0, 0.0, 0.0), Vector3(0.0, 0.0, 240.0), Vector3(0.0, 1.0, 0.0), Color(1.0, 0.27, 0.07), 0.62, 70.0, 89.0, G.LAMP)      # 숯의 겉에 도는 빛
	# 불이 오른 뒤의 빛
	k.rect_light(Vector3(640.0, 440.0, -140.0), Vector3(225.0, 0.0, 0.0), Vector3(0.0, 0.0, 230.0), Vector3(0.0, -1.0, 0.0), FIRE, 3.4, 70.0, 89.0, G.GLOW)
	k.rect_light(Vector3(640.0, 340.0, PIT + 6.0), Vector3(220.0, 0.0, 0.0), Vector3(0.0, 80.0, 0.0), Vector3(0.0, 0.10, 1.0).normalized(), FIRE, 1.2, 70.0, 89.0, G.GLOW)
	k.rect_light(Vector3(640.0, 392.0, 74.0), Vector3(235.0, 0.0, 0.0), Vector3(0.0, 26.0, 0.0), Vector3(0.0, 0.30, 1.0).normalized(), FIRE, 3.4, 70.0, 89.0, G.GLOW)      # 앞에서 핥는 불길. 아가리의 턱과 문을 비춘다
	# 드라이브의 양옆과 위를 지나는 불길. 검은 앞면은 어둡게 두고 모서리만 긋는다
	k.rect_light(Vector3(492.0, 316.0, -34.0), Vector3(0.0, 74.0, 0.0), Vector3(0.0, 0.0, 34.0), Vector3(1.0, 0.0, 0.0), Color(1.0, 0.36, 0.08), 5.2, 70.0, 89.0, G.GLOW)
	k.rect_light(Vector3(788.0, 316.0, -34.0), Vector3(0.0, 74.0, 0.0), Vector3(0.0, 0.0, 34.0), Vector3(-1.0, 0.0, 0.0), Color(1.0, 0.36, 0.08), 5.2, 70.0, 89.0, G.GLOW)
	k.rect_light(Vector3(640.0, 206.0, -60.0), Vector3(110.0, 0.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(0.0, 1.0, 0.15).normalized(), Color(1.0, 0.36, 0.08), 3.0, 70.0, 89.0, G.GLOW)
	# 틈의 빛이 앞에 놓인 살대에 어린다. 아가리로 든 방의 빛은 드라이브의 모서리만 긋는다
	k.rect_light(Vector3(640.0, 332.0, 46.0), Vector3(62.0, 0.0, 0.0), Vector3(0.0, 0.0, 16.0), Vector3(0.0, 1.0, 0.12).normalized(), CYAN, 1.6, 22.0, 58.0, G.EYE)
	_soft(Vector3(60.0, 20.0, 1300.0), Vector3(640.0, 296.0, 0.0), 150.0, 0.21, Color(0.60, 0.74, 1.0), G.RIM)
	# 방의 찬 빛. 앞벽의 테만 겨우 드러낸다
	_soft(Vector3(-300.0, -900.0, 1200.0), Vector3(640.0, 300.0, 150.0), 260.0, 0.62, Color(0.52, 0.68, 1.0), G.SKY)
	_soft(Vector3(1900.0, -500.0, 900.0), Vector3(760.0, 300.0, 150.0), 200.0, 0.30, Color(0.52, 0.68, 1.0), G.SKY)

func _kiln() -> void:
	var hot: float = _heat(0.56, 0.86)
	var w: float = 274.0
	_mass(Vector3(640.0 - w - 30.0, 120.0, PIT), Vector3(640.0 - w, 560.0, MOUTH_Z - 20.0), 4, hot, {"seed": 9})
	_mass(Vector3(640.0 + w, 120.0, PIT), Vector3(640.0 + w + 30.0, 560.0, MOUTH_Z - 20.0), 4, hot, {"seed": 12})
	_mass(Vector3(300.0, 124.0, PIT), Vector3(980.0, 156.0, MOUTH_Z - 20.0), 4, hot, {"seed": 15})
	_mass(Vector3(300.0, 100.0, PIT - 40.0), Vector3(980.0, 560.0, PIT), 4, hot, {"seed": 21})
	_mass(Vector3(300.0, 492.0, PIT), Vector3(980.0, 560.0, MOUTH_Z), 4, hot, {"seed": 23})
	# 숯 더미. 가운데가 높다
	k.put(Tracer.DRIVE, Vector3(640.0, 456.0, -156.0), Vector3(274.0, 44.0, 272.0), Tracer.DRIVE_SKIN, {"a": Vector4(1.0, 5.0, 0.0, 0.0), "b": Vector4(_heat(0.80, 1.04), 0.0, 0.0, 5.0), "seed": 5})

# 쇠살. 앞뒤로 놓인 살을 가로보 셋이 받친다. 드라이브 앞쪽의 것은 불길 앞에 한 번 더 얹으므로 층이 따로다
func _rack() -> void:
	var bar_: float = _heat(0.52, 0.80)
	for i in 15:
		var x: float = 640.0 + (float(i) - 7.0) * 35.0
		_mass(Vector3(x - 5.0, RAKE, PIT + 6.0), Vector3(x + 5.0, RAKE + 15.0, 126.0), 6, bar_, {"seed": i, "r": 1.6})
	for z in [104.0, -150.0, -380.0]:
		_mass(Vector3(366.0, RAKE + 15.0, float(z) - 9.0), Vector3(914.0, RAKE + 31.0, float(z) + 9.0), 6, bar_, {"seed": 31, "r": 1.6})

func _mouth() -> void:
	var hot: float = _heat(0.0, 0.8)
	k.put(Tracer.DRIVE, Vector3(MOUTH.x, MOUTH.y, MOUTH_Z), Vector3(1300.0, 700.0, 40.0), Tracer.DRIVE_SKIN, {"a": Vector4(1.0, 4.0, 0.0, 0.0), "b": Vector4(hot, 0.0, 0.0, 7.0), "tint": Color(0.052, 0.052, 0.056), "wear": 0.5, "seed": 31})
	# 아가리 밑의 받침턱. 드라이브를 밀어 넣을 때 얹는 자리다
	_mass(Vector3(336.0, 484.0, MOUTH_Z), Vector3(944.0, 502.0, MOUTH_Z + 96.0), 7, 0.0, {"seed": 14, "r": 3.0})
	for x in [398.0, 882.0]:
		_mass(Vector3(float(x) - 9.0, 502.0, MOUTH_Z), Vector3(float(x) + 9.0, 610.0, MOUTH_Z + 60.0), 7, 0.0, {"seed": 15, "r": 2.0})
	# 왼쪽으로 열어 둔 두꺼운 문. 안쪽에 내화재를 대었고 경첩 둘이 벽에 물려 있다
	var way := Basis(Vector3.UP, deg_to_rad(-104.0))
	var pin := Vector3(322.0, MOUTH.y, MOUTH_Z + 44.0)
	var leaf := func(lo: Vector3, hi: Vector3, what: int, glow: float, o: Dictionary) -> void:
		_forged(Kit.S.BOX, pin + way * ((lo + hi) * 0.5), (hi - lo) * 0.5, what, glow, o.merged({"quat": way.get_rotation_quaternion()}))
	leaf.call(Vector3(14.0, -178.0, -4.0), Vector3(618.0, 178.0, 22.0), 7, 0.0, {"seed": 17, "r": 4.0})
	leaf.call(Vector3(78.0, -124.0, -30.0), Vector3(554.0, 124.0, -4.0), 7, 0.0, {"seed": 18, "r": 9.0, "tint": Color(0.150, 0.128, 0.108), "wear": 0.0})
	for y in [-112.0, 112.0]:
		k.bar(Kit.S.CYL, pin + Vector3(0.0, float(y) - 26.0, 0.0), pin + Vector3(0.0, float(y) + 26.0, 0.0), 11.0, 11.0, Tracer.DRIVE_SKIN, {"tint": Color(0.058, 0.056, 0.058), "wear": 0.5, "b": Vector4(0.0, 0.0, 0.0, 7.0)})
		_mass(Vector3(322.0, MOUTH.y + float(y) - 12.0, MOUTH_Z + 26.0), Vector3(372.0, MOUTH.y + float(y) + 12.0, MOUTH_Z + 42.0), 7, 0.0, {"seed": 19})
		leaf.call(Vector3(0.0, float(y) - 12.0, 0.0), Vector3(150.0, float(y) + 12.0, 34.0), 7, 0.0, {"seed": 20, "r": 3.0})
	# 오른쪽 벽의 가스관과 잠금 밸브
	for e in [[1046.0, 15.0], [1092.0, 9.0]]:
		k.bar(Kit.S.CYL, Vector3(float(e[0]), -300.0, MOUTH_Z + 30.0), Vector3(float(e[0]), 700.0, MOUTH_Z + 30.0), float(e[1]), float(e[1]), Tracer.DRIVE_SKIN, {"tint": Color(0.070, 0.070, 0.075), "wear": 0.4, "b": Vector4(0.0, 0.0, 0.0, 7.0)})
		for y in [150.0, 470.0]:
			_mass(Vector3(float(e[0]) - float(e[1]) - 8.0, float(y) - 5.0, MOUTH_Z), Vector3(float(e[0]) + float(e[1]) + 8.0, float(y) + 5.0, MOUTH_Z + 30.0 + float(e[1]) + 3.0), 7, 0.0, {"seed": 40})
	st.collar(Vector3(1046.0, 300.0, MOUTH_Z + 30.0), 15.0, Vector3.UP, Color(0.075, 0.075, 0.080), 6)

# ── 3. 은닉 ───────────────────────────────────────────────
# 요원의 왼쪽 가슴을 바로 앞에서 본다. 겉옷의 주머니에 드라이브가 반쯤 들어가 있고, 장갑 낀 오른손이 다가와 그것을 덮고 밀어 넣는다.
# 옷감과 손의 모양은 gl/shape_drive.comp 에 있다. phase 0 은 반쯤 들어간 드라이브, 1 은 다 들어가 입구가 닫힌 주머니, 2 는 그 위를 덮은 손이다.

const WEAVE := Color(0.060, 0.070, 0.088)      # 요원의 옷감
const TUCK: float = 84.0      # 드라이브가 주머니 속으로 내려가는 길이. story.py 와 같아야 한다

func _pocket() -> void:
	var down: float = TUCK if phase >= 1 else 0.0
	org = Vector3(640.0, 304.0 + down, 0.0)
	_as("chest", _garment.bind(6, 0.0, 0.0))
	_as("drive", _drive.bind(0.9, 0.0))
	_as("thread", _lit.bind(1.0))
	_as("pouch", _garment.bind(7, down, 1.0 if phase == 2 else 0.0))
	if phase == 2:
		_as("hand", _reach)
	# 왼쪽 위에서 비스듬히 든 찬 빛이 주름을 긋고, 오른쪽 뒤에서 든 빛이 어깨의 선을 세운다
	var from := Vector3(-430.0, -620.0, 640.0)
	var way: Vector3 = (Vector3(640.0, 330.0, 0.0) - from).normalized()
	var side: Vector3 = way.cross(Vector3.UP).normalized()
	k.rect_light(from, side * 120.0, way.cross(side).normalized() * 120.0, way, Color(0.76, 0.86, 1.0), 60.0, 4.0, 20.0, G.LAMP)
	_soft(Vector3(1900.0, -420.0, -260.0), Vector3(1000.0, 200.0, -120.0), 160.0, 0.55, Color(0.56, 0.74, 1.0), G.LAMP)
	_soft(Vector3(500.0, 100.0, 1700.0), Vector3(640.0, 340.0, 0.0), 420.0, 0.05, Color(0.80, 0.88, 1.0), G.SKY)
	# 손과 옷 사이로 새는 빛
	k.rect_light(Vector3(640.0, 301.0 + TUCK, 13.0), Vector3(58.0, 0.0, 0.0), Vector3(0.0, 7.0, 0.0), Vector3(0.0, 0.0, 1.0), CYAN, 6.5, 70.0, 89.0, G.EYE2)
	_soft(Vector3(280.0, -120.0, 1250.0), Vector3(640.0, 296.0, 0.0), 140.0, 0.20, Color(0.76, 0.86, 1.0), G.RIM)      # 드라이브의 앞판에만 어리는 빛

func _garment(what: int, down: float, thru: float) -> void:
	k.put(Tracer.DRIVE, Vector3(640.0, 304.0, 0.0), Vector3(760.0, 470.0, 420.0) if what == 6 else Vector3(134.0, 326.0, 60.0), Tracer.DRIVE_SKIN,
		{"a": Vector4(1.0, float(what), down, 0.0), "b": Vector4(thru, 0.0, 0.0, 8.0), "tint": WEAVE * (1.0 if what == 6 else 1.08), "wear": 0.0, "seed": 3 if what == 6 else 8})

# 장갑 낀 오른손과 소매. 손끝은 오른쪽 위를 가리킨다. 몸과 손의 크기는 앞섶에서 겨드랑이까지(23cm 쯤)를 자로 맞춘다
const HAND: float = 1.2

func _reach() -> void:
	var lay := Basis(Vector3.BACK, deg_to_rad(-24.0)) * Basis(Vector3.UP, deg_to_rad(3.0))
	var wrist := Vector3(414.0, 470.0, 54.0)
	k.put(Tracer.DRIVE, wrist + lay * Vector3(158.0, -20.0, 0.0) * HAND, Vector3(232.0, 156.0, 70.0) * HAND, Tracer.DRIVE_SKIN,
		{"quat": lay.get_rotation_quaternion(), "a": Vector4(HAND, 8.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.0, 9.0), "tint": Color(0.040, 0.042, 0.047), "wear": 0.0, "seed": 6})
	var arm := Basis(Vector3.BACK, deg_to_rad(-37.0)) * Basis(Vector3.UP, deg_to_rad(4.0)) * Basis(Vector3.BACK, deg_to_rad(180.0))
	k.put(Tracer.DRIVE, wrist + lay * Vector3(-26.0, 1.0, 0.0) * HAND + arm * Vector3(400.0, 0.0, 0.0) * HAND, Vector3(404.0, 168.0, 158.0) * HAND, Tracer.DRIVE_SKIN,
		{"quat": arm.get_rotation_quaternion(), "a": Vector4(HAND, 9.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.0, 8.0), "tint": WEAVE * 0.94, "wear": 0.0, "seed": 14})

# ── 4. 잔류 ───────────────────────────────────────────────
# 있던 받침에 그대로 꽂힌 드라이브. 요원은 저 멀리 왼쪽의 문으로 등을 보이며 나간다. 위에서 드는 빛이 꺼지고 문이 닫히면 드라이브의 빛만 남는다.
# phase 0 이 처음 모습이고 1 ~ GONE 은 요원이 걸어 나가고 문이 닫히는 동안이다. 그동안의 그림은 문의 구멍만 굽는다.

const LAST := Color(0.90, 0.94, 1.0)
const HALL_Z: float = -8400.0    # 문이 난 벽
const HALL: float = 1292.0       # 바닥
const GONE: int = 15             # story.py 와 같아야 한다

func _pedestal() -> void:
	var gone: float = float(maxi(phase, 0)) / float(GONE)
	org = Vector3(640.0, 304.0, 0.0)
	_as("hall", _long_hall)
	_as("stand", _stand)
	_as("drive", _drive.bind(0.95, 0.0))
	_as("thread", _lit.bind(1.0))
	var door: Rect2 = _exit_hole()
	var shut: float = smoothstep(0.36, 0.98, gone)
	if shut > 0.0:
		_as("hall", func() -> void:
			k.block(Vector3(door.position.x - 120.0, door.position.y - 60.0, HALL_Z - 56.0), Vector3(door.position.x + door.size.x * shut * 1.01, HALL, HALL_Z - 20.0), Kit.M.PAINT, {"tint": COLD * 0.5, "wear": 0.2, "r": 4.0}))
	_pose(Vector3(_x(263.0, HALL_Z), HALL, HALL_Z - 20.0 - 700.0 * gone), 830.0, 4.0, _stride(1.2 * gone))
	# 위에서 드는 빛. 등은 화면 밖에 있다
	k.rect_light(Vector3(640.0, -190.0, -30.0), Vector3(70.0, 0.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(0.0, 1.0, 0.0), LAST, 104.0, 9.0, 27.0, G.LAMP)
	var from := Vector3(470.0, -330.0, 640.0)
	var way: Vector3 = (Vector3(640.0, 336.0, 0.0) - from).normalized()
	k.rect_light(from, way.cross(Vector3.RIGHT).normalized() * 60.0, way.cross(way.cross(Vector3.RIGHT)).normalized() * 60.0, way, LAST, 36.0, 3.0, 15.0, G.LAMP)
	# 틈의 빛이 받침의 턱에 어린다
	k.rect_light(Vector3(640.0, 326.0, 50.0), Vector3(62.0, 0.0, 0.0), Vector3(0.0, 0.0, 16.0), Vector3(0.0, 1.0, 0.05).normalized(), CYAN, 1.5, 22.0, 60.0, G.EYE)
	k.rect_light(Vector3(door.get_center().x, door.get_center().y - 60.0, HALL_Z - 1100.0), Vector3(door.size.x * 0.62, 0.0, 0.0), Vector3(0.0, door.size.y * 0.52, 0.0), Vector3(0.0, 0.10, 1.0).normalized(), Color(0.80, 0.89, 1.0), 6.5, 60.0, 86.0, G.MOON)
	_soft(Vector3(1700.0, -900.0, 700.0), Vector3(640.0, 320.0, 0.0), 300.0, 0.05, Color(0.62, 0.76, 1.0), G.SKY)
	_soft(Vector3(600.0, -2400.0, -3800.0), Vector3(-300.0, 300.0, HALL_Z), 900.0, 0.055, Color(0.66, 0.79, 1.0), G.SKY)

# 걸음의 한 토막. u 가 0 이면 오른발이 뒤에서 떨어지는 때(WALK)이고 1 이면 한 바퀴다
func _stride(u: float) -> Dictionary:
	var keys: Array = [[0.0, 25.0, 0.44, 38.0], [0.15, 12.0, 0.95, 45.0], [0.30, -8.0, 0.85, 15.0], [0.42, -20.0, 0.35, -5.0], [0.50, -15.0, 0.16, -7.0], [0.62, -9.0, 0.22, 0.0], [0.78, 3.0, 0.10, 0.0], [0.90, 15.0, 0.12, 10.0], [1.0, 25.0, 0.44, 38.0]]
	var legs: Array = []
	for side in 2:
		var w: float = fposmod(u + 0.5 * float(side), 1.0)
		var e: Array = keys[0]
		for next in keys:
			if float(next[0]) >= w:
				var f: float = 0.0 if float(next[0]) <= float(e[0]) else (w - float(e[0])) / (float(next[0]) - float(e[0]))
				legs.append([lerpf(float(e[1]), float(next[1]), f), lerpf(float(e[2]), float(next[2]), f), lerpf(float(e[3]), float(next[3]), f)])
				break
			e = next
	var arms: Array = []
	for side in 2:
		arms.append([2.0 + 15.0 * -cos(TAU * (u + 0.5 * float(side)) - 0.2), 0.30, 9.0])
	return {"legs": legs, "trunk": 4.0, "nod": 4.0, "arms": arms}

func _exit_hole() -> Rect2:
	var a := Vector2(_x(212.0, HALL_Z), _y(206.0, HALL_Z))
	return Rect2(a, Vector2(_x(318.0, HALL_Z) - a.x, HALL - a.y))

func _long_hall() -> void:
	var door: Rect2 = _exit_hole()
	var steel: Dictionary = {"tint": COLD * 0.86, "wear": 0.34, "r": 7.0, "b": Vector4(0.55, 0.0, 0.0, 0.0), "takes": true}
	st.wall_with(-9000.0, 9000.0, -2600.0, HALL + 40.0, HALL_Z, Kit.M.PLAIN, {"tint": COLD * 0.22, "r": 0.0}, [door], 420.0)
	var d: RandomNumberGenerator = st.dice(Vector3(2.0, 5.0, 11.0))
	for row in [[-1500.0, -420.0], [-410.0, 340.0], [350.0, 860.0], [870.0, HALL]]:
		var x: float = -8600.0 + d.randf_range(0.0, 900.0)
		while x < 8800.0:
			var w: float = d.randf_range(1000.0, 2000.0)
			if x + w < door.position.x - 90.0 or x > door.end.x + 90.0:
				k.block(Vector3(x, float(row[0]), HALL_Z), Vector3(x + w - 36.0, float(row[1]) - 20.0, HALL_Z + 40.0), Kit.M.PAINT, steel.merged({"tint": COLD * d.randf_range(0.7, 1.0), "seed": d.randi() % 90}, true))
			x += w
	for x in [door.position.x - 80.0, door.end.x]:
		k.block(Vector3(float(x), door.position.y - 90.0, HALL_Z - 60.0), Vector3(float(x) + 80.0, HALL, HALL_Z + 100.0), Kit.M.PAINT, steel.merged({"tint": COLD * 1.1}, true))
	k.block(Vector3(door.position.x - 80.0, door.position.y - 90.0, HALL_Z - 60.0), Vector3(door.end.x + 80.0, door.position.y, HALL_Z + 100.0), Kit.M.PAINT, steel.merged({"tint": COLD * 1.1}, true))
	k.block(Vector3(-9000.0, HALL, HALL_Z - 420.0), Vector3(9000.0, HALL + 40.0, 1000.0), Kit.M.TILE, {"tint": Color(0.150, 0.156, 0.178), "b": Vector4(800.0, 800.0, 0.42, -0.5), "r": 0.0, "takes": true, "seed": 17})
	# 방의 두 옆에 줄지어 선 기둥
	for e in [[-2900.0, -6000.0], [2300.0, -7000.0], [2300.0, -4700.0]]:
		for q in [[-150.0, 150.0, 0.0, 40.0], [-26.0, 26.0, 40.0, 260.0], [-150.0, 150.0, 260.0, 300.0]]:
			k.block(Vector3(float(e[0]) + float(q[0]), -2600.0, float(e[1]) + float(q[2])), Vector3(float(e[0]) + float(q[1]), HALL, float(e[1]) + float(q[3])), Kit.M.PAINT, steel.merged({"tint": COLD * 0.34}, true))
		k.block(Vector3(float(e[0]) - 200.0, HALL - 40.0, float(e[1]) - 40.0), Vector3(float(e[0]) + 200.0, HALL, float(e[1]) + 340.0), Kit.M.PAINT, steel.merged({"tint": COLD * 0.6}, true))

# 드라이브를 꽂아 두던 받침. 단자가 있는 아래쪽이 홈에 물려 있다
func _stand() -> void:
	_stand_body()
	_stand_lip()

const STAND_TOP: float = 366.0
const CLAMP := Color(0.074, 0.080, 0.092)

# 드라이브의 아래를 앞에서 무는 턱. 마지막 복도의 끝에서는 드라이브가 이 뒤로 빠져나오므로 따로 담는다
func _stand_lip() -> void:
	_mass(Vector3(526.0, 349.0, 1.6), Vector3(754.0, STAND_TOP, 22.0), 7, 0.0, {"tint": CLAMP, "wear": 0.35, "seed": 8})

func _stand_body() -> void:
	var y: float = STAND_TOP
	var low := {"tint": CLAMP, "wear": 0.35}
	_mass(Vector3(492.0, y, -168.0), Vector3(788.0, y + 24.0, 78.0), 7, 0.0, {"tint": Color(0.128, 0.136, 0.152), "wear": 0.35, "seed": 5, "r": 3.0, "takes": true})
	k.block(Vector3(500.0, y + 24.0, -160.0), Vector3(780.0, y + 27.0, 70.0), Kit.M.PLAIN, {"tint": Color(0.012, 0.013, 0.015)})
	_mass(Vector3(496.0, y + 27.0, -164.0), Vector3(784.0, 1300.0, 74.0), 7, 0.0, {"tint": Color(0.092, 0.099, 0.112), "wear": 0.3, "seed": 6, "r": 3.0, "takes": true})
	_mass(Vector3(526.0, 349.0, -46.0), Vector3(754.0, y, -25.6), 7, 0.0, low.merged({"seed": 7}))      # 드라이브의 뒤를 받치는 턱
	for sx in [-1.0, 1.0]:
		var x: float = 640.0 + 105.5 * float(sx)
		_mass(Vector3(x - 8.5, 349.0, -46.0), Vector3(x + 8.5, y, 22.0), 7, 0.0, low.merged({"seed": 9}))
		# 빼낼 때 누르는 쇠. 눌리지 않은 채로 있다
		_mass(Vector3(x - 4.5, 340.0, -21.0), Vector3(x + 4.5, 352.0, -3.0), 7, 0.0, {"tint": Color(0.20, 0.205, 0.215), "wear": 0.4, "r": 1.6, "seed": 10})
	# 앞면의 이름판과 바람 구멍
	_mass(Vector3(604.0, y + 40.0, 73.0), Vector3(676.0, y + 58.0, 75.4), 7, 0.0, {"tint": Color(0.17, 0.175, 0.185), "wear": 0.3, "r": 1.0, "seed": 12})
	for sx in [-1.0, 1.0]:
		for i in 5:
			k.block(Vector3(640.0 + 92.0 * float(sx) - 30.0, y + 40.0 + 8.0 * float(i), 73.6), Vector3(640.0 + 92.0 * float(sx) + 30.0, y + 43.0 + 8.0 * float(i), 74.6), Kit.M.PLAIN, {"tint": Color(0.008, 0.009, 0.010)})

# ── 마지막 복도의 끝 ──────────────────────────────────────
# 다 비워 간 보관실이다. 벽을 채운 칸마다 드라이브가 꽂혀 있었고 지금은 하나만 받침에 남아 있다.
# 눈은 받침 앞에 멈춰 선 요원의 눈이다(scripts/gfx/CoreEnd.gd). 복도의 1 이 여기의 6.857 이라 드라이브의 너비 28 이 192 가 된다.

const STORE_Z: float = -2977.0
const STORE_TOP: float = -2445.0
const STORE_X := Vector2(-2583.0, 3863.0)
const CELL := Vector2(236.0, 158.0)      # 드라이브 하나가 들어가는 칸
const GRAB: int = 5                      # 손이 오므리는 장수. 1 은 벌린 손, GRAB 은 다 집은 손이다(story.py 와 같아야 한다). 0 이면 손이 없고 그보다 크면 드라이브도 없다

# 드라이브를 집은 오른손. 엄지는 앞판에, 집게와 가운데 손가락은 뒤판에 닿는다. 자리와 기운 각도는 gl/shape_drive.comp 의 마디와 함께 푼 값이다
func _grasp(open: float) -> void:
	var lay := Basis(Vector3(-0.42130, -0.53087, -0.73531), Vector3(0.31218, 0.67635, -0.66716), Vector3(0.85150, -0.51062, -0.11922)).orthonormalized()
	var wrist: Vector3 = org + Vector3(313.6, 103.7, 121.8)
	k.put(Tracer.DRIVE, wrist + lay * Vector3(120.8, -5.6, -44.8) * HAND, Vector3(208.8, 105.7, 130.8) * HAND, Tracer.DRIVE_SKIN,
		{"quat": lay.get_rotation_quaternion(), "a": Vector4(HAND, 10.0, open, 0.0), "b": Vector4(0.0, 0.16, 0.0, 9.0), "tint": Color(0.026, 0.028, 0.033), "wear": 0.0, "seed": 6})
	var way: Vector3 = Vector3(0.50, 0.58, 0.64).normalized()
	var side: Vector3 = (lay.z - way * lay.z.dot(way)).normalized()
	var arm := Basis(way, side.cross(way), side)
	k.put(Tracer.DRIVE, wrist + lay * Vector3(-26.0, 1.0, 0.0) * HAND + arm * Vector3(400.0, 0.0, 0.0) * HAND, Vector3(404.0, 168.0, 158.0) * HAND, Tracer.DRIVE_SKIN,
		{"quat": arm.get_rotation_quaternion(), "a": Vector4(HAND, 9.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.0, 8.0), "tint": WEAVE * 0.94, "wear": 0.0, "seed": 14})

func _store_room() -> void:
	org = Vector3(640.0, 304.0, 0.0)
	_as("hall", _store)
	if who == 0:      # 1 이면 받침이 없다. 뽑아 든 드라이브를 찍는다
		_as("stand", _stand_body)
		_as("lip", _stand_lip)
	if phase <= GRAB:
		_as("drive", _drive.bind(0.95, 0.0))
		_as("thread", _lit.bind(1.0))
	if phase > 0 and phase <= GRAB:
		_as("hand", _grasp.bind(1.0 - float(phase - 1) / float(GRAB - 1)))
	# 손의 바깥선을 세우는 빛. 오른쪽 위의 뒤에서 들고 손에만 닿는다
	_soft(Vector3(1560.0, -640.0, -900.0), Vector3(900.0, 380.0, 60.0), 200.0, 0.40, LAST, G.RIM)
	# 받침 위의 등. 등은 언제나 화면 위쪽 밖에 있다
	k.rect_light(Vector3(640.0, -1500.0, -60.0), Vector3(130.0, 0.0, 0.0), Vector3(0.0, 0.0, 90.0), Vector3(0.0, 1.0, 0.0), LAST, 190.0, 5.0, 12.5, G.LAMP)
	k.rect_light(Vector3(640.0, -1500.0, -60.0), Vector3(130.0, 0.0, 0.0), Vector3(0.0, 0.0, 90.0), Vector3(0.0, 1.0, 0.0), LAST, 120.0, 12.0, 24.0, G.LAMP)
	# 앞면을 밝히는 빛. 드라이브에만 닿고 받침의 아래쪽은 어둠에 잠긴다
	var from := Vector3(250.0, -60.0, 800.0)
	var way: Vector3 = (Vector3(640.0, 300.0, 0.0) - from).normalized()
	k.rect_light(from, way.cross(Vector3.RIGHT).normalized() * 60.0, way.cross(way.cross(Vector3.RIGHT)).normalized() * 60.0, way, LAST, 96.0, 3.0, 11.0, G.LAMP)
	# 요원의 등 뒤, 복도의 마지막 등에서 문으로 넘어 들어온 빛
	_soft(Vector3(640.0, -1107.0, 3607.0), Vector3(640.0, 300.0, 0.0), 120.0, 0.34, LAST, G.SKY)
	k.rect_light(Vector3(640.0, 326.0, 50.0), Vector3(62.0, 0.0, 0.0), Vector3(0.0, 0.0, 16.0), Vector3(0.0, 1.0, 0.05).normalized(), CYAN, 1.5, 22.0, 60.0, G.EYE)
	# 바닥에서 되비친 빛이 벽의 칸을 겨우 드러낸다
	_soft(Vector3(640.0, -1900.0, -500.0), Vector3(640.0, 260.0, STORE_Z + 400.0), 420.0, 0.10, Color(0.78, 0.87, 1.0), G.SKY)
	_soft(Vector3(-900.0, -2200.0, 200.0), Vector3(900.0, 300.0, STORE_Z), 500.0, 0.035, Color(0.66, 0.79, 1.0), G.SKY)

func _store() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(3.0, 11.0, 7.0))
	var skin := {"tint": COLD * 0.5, "wear": 0.3, "r": 5.0, "takes": true}
	k.block(Vector3(STORE_X.x - 200.0, STORE_TOP - 200.0, STORE_Z - 60.0), Vector3(STORE_X.y + 200.0, HALL + 40.0, STORE_Z), Kit.M.PLAIN, {"tint": COLD * 0.20, "r": 0.0})
	k.block(Vector3(STORE_X.x - 60.0, STORE_TOP, STORE_Z), Vector3(STORE_X.x, HALL, 863.0), Kit.M.PAINT, skin.merged({"tint": COLD * 0.3}, true))
	k.block(Vector3(STORE_X.y, STORE_TOP, STORE_Z), Vector3(STORE_X.y + 60.0, HALL, 863.0), Kit.M.PAINT, skin.merged({"tint": COLD * 0.3}, true))
	k.block(Vector3(STORE_X.x - 200.0, HALL, STORE_Z - 60.0), Vector3(STORE_X.y + 200.0, HALL + 40.0, 900.0), Kit.M.TILE, {"tint": Color(0.150, 0.156, 0.178), "b": Vector4(800.0, 800.0, 0.42, -0.5), "r": 0.0, "takes": true, "seed": 23})
	# 벽에 붙은 보관함. [왼쪽, 가로 칸 수, 위 끝, 앞으로 나온 만큼, 덮개가 닫힌 칸의 비율]
	for e: Array in [[-2540.0, 4, -1560.0, 360.0, 0.10], [-1470.0, 3, -2070.0, 430.0, 0.05], [-520.0, 6, -2230.0, 400.0, 0.08], [1030.0, 2, -1180.0, 520.0, 0.18], [1830.0, 5, -1880.0, 380.0, 0.06], [3120.0, 3, -1400.0, 440.0, 0.14]]:
		_cabinet(float(e[0]), int(e[1]), float(e[2]), STORE_Z + float(e[3]), float(e[4]), d)

# 드라이브를 꽂아 두던 보관함 하나. 칸은 모두 비어 있고 몇 칸만 덮개가 닫혀 있다.
func _cabinet(x: float, cols: int, top: float, front: float, shut: float, d: RandomNumberGenerator) -> void:
	var skin := {"tint": COLD * d.randf_range(0.46, 0.62), "wear": 0.32, "r": 4.0, "takes": true, "seed": d.randi() % 90}
	var wide: float = CELL.x * float(cols) + 60.0
	var low: float = HALL - 130.0
	k.block(Vector3(x, top, STORE_Z), Vector3(x + wide, HALL, STORE_Z + 50.0), Kit.M.PLAIN, {"tint": COLD * 0.16, "r": 0.0})
	k.block(Vector3(x, low, STORE_Z), Vector3(x + wide, HALL, front + 20.0), Kit.M.PAINT, skin.merged({"tint": COLD * 0.36}, true))
	k.block(Vector3(x - 12.0, top - 60.0, STORE_Z), Vector3(x + wide + 12.0, top, front + 24.0), Kit.M.PAINT, skin)
	for c in range(cols + 1):
		var at_: float = x + 30.0 + CELL.x * float(c)
		var half: float = 30.0 if c == 0 or c == cols else 11.0
		k.block(Vector3(at_ - half, top, STORE_Z), Vector3(at_ + half, low, front + (8.0 if half > 20.0 else 0.0)), Kit.M.PAINT, skin)
	var y: float = low
	while y > top + CELL.y * 0.6:
		k.block(Vector3(x + 30.0, y - 16.0, STORE_Z), Vector3(x + wide - 30.0, y, front - 3.0), Kit.M.PAINT, skin)
		for c in cols:
			if d.randf() < shut:
				var left: float = x + 30.0 + CELL.x * float(c)
				k.block(Vector3(left + 15.0, maxf(y - CELL.y + 4.0, top + 4.0), front - 26.0), Vector3(left + CELL.x - 15.0, y - 20.0, front - 10.0), Kit.M.PAINT, skin.merged({"tint": COLD * 0.5, "seed": d.randi() % 90}, true))
		y -= CELL.y

# 네 점을 지나 부드럽게 휘는 줄
func _curve(pts: Array, r: float, tint: Color) -> void:
	var was: Vector3 = pts[0]
	for i in range(1, 19):
		var t: float = float(i) / 18.0
		var u: float = 1.0 - t
		var now: Vector3 = (pts[0] as Vector3) * u * u * u + (pts[1] as Vector3) * 3.0 * u * u * t + (pts[2] as Vector3) * 3.0 * u * t * t + (pts[3] as Vector3) * t * t * t
		k.bar(Kit.S.CYL, was, now, r, r, Kit.M.PLAIN, {"tint": tint, "b": Vector4(0.0, 1.0, 0.0, 0.0)})
		k.put(Kit.S.BALL, now, Vector3(r, r, r), Kit.M.PLAIN, {"tint": tint, "b": Vector4(0.0, 1.0, 0.0, 0.0)})
		was = now

# ── 요원의 자세 ───────────────────────────────────────────
# 다리와 팔은 [기운 각도, 굽힘(라디안), 발바닥의 각도 또는 벌어진 각도]로 적고 오른쪽을 먼저 적는다. 기운 각도는 양수가 뒤쪽이다.

const WALK: Dictionary = {"legs": [[25.0, 0.44, 38.0], [-15.0, 0.16, -7.0]], "trunk": 4.0, "nod": 4.0, "arms": [[-13.0, 0.30, 9.0], [17.0, 0.30, 9.0]]}
const CARRY: Dictionary = {"legs": [[25.0, 0.44, 38.0], [-15.0, 0.16, -7.0]], "trunk": 4.0, "nod": 4.0, "arms": [[3.0, 0.06, 12.0], [17.0, 0.30, 9.0]], "fist": true}
const OFFER: Dictionary = {"legs": [[22.0, 0.40, 34.0], [-15.0, 0.16, -7.0]], "trunk": 3.0, "nod": 1.0, "arms": [[-40.0, 0.40, 3.0], [16.0, 0.30, 9.0]], "fist": true}
const STAND: Dictionary = {"legs": [[3.0, 0.10, 0.0], [-4.0, 0.18, 0.0]], "trunk": 1.0, "nod": 3.0, "arms": [[3.0, 0.20, 8.0], [6.0, 0.26, 8.0]]}
const SIT: Dictionary = {"legs": [[-45.0, 1.50, 0.0], [-41.0, 1.42, 0.0]], "trunk": 13.0, "nod": 20.0, "arms": [[-17.0, 1.05, 7.0], [-14.0, 1.15, 7.0]], "bench": true}

# 오른손의 자리. 드라이브를 든 자세에서 손잡이를 여기에 맞춘다
var hand := Vector3.ZERO

# at_ 은 두 발 사이의 땅, tall 은 선 키, turn_ 은 왼쪽으로 돌아선 각도, head 는 고개가 거기서 더 돌아간 각도다.
func _pose(at_: Vector3, tall: float, turn_: float, how: Dictionary, head: float = 0.0) -> void:
	var q: float = tall / TALL
	feet = at_
	size_ = 3.62 * q
	look = turn_
	head_turn = head
	body_mid = at_ + Vector3(0.0, -100.0, 0.0) * q
	body_half = Vector3(66.0, 108.0, 66.0) * q
	_as("who", _figure.bind(how))

func _tread(at_: Vector3, tall: float, turn_: float, _shift: float = 0.0) -> void:
	_pose(at_, tall, turn_, WALK)

func _figure(how: Dictionary) -> void:
	_body(0.0)
	var low: float = 0.0
	var legs: Array = []
	for i in 2:
		var side: float = 1.0 if i == 0 else -1.0
		var e: Array = how["legs"][i]
		var b: float = float(e[1])
		var t: Basis = _lean(float(e[0]), 2.0 * side, 4.0 * side)
		var thigh := Vector3(0.0, 0.2, 2.35 * side)
		var knee: Vector3 = thigh + t * Vector3(12.4 * sin(b * 0.5), 12.4 * LEG_TALL * cos(b * 0.5), 0.0)
		var ankle: Vector3 = knee + t * Vector3(-11.4 * sin(b * 0.5), 11.4 * LEG_TALL * cos(b * 0.5), 0.0)
		var foot: Basis = _lean(float(e[2]), 0.0, 6.0 * side)
		legs.append([knee, t, b, ankle, foot, side < 0.0])
		low = maxf(low, maxf((ankle + foot * Vector3(6.0, 2.45, 0.0)).y, (ankle + foot * Vector3(-3.6, 2.45, 0.0)).y))
	var hip := Vector3(0.0, -low, 0.0)
	for e in legs:
		_part("LEG", hip + (e[0] as Vector3), e[1], Vector3(-6.4, -16.6, -4.4), Vector3(6.4, 11.0, 5.0), float(e[2]), bool(e[5]))
		_part("BOOT", hip + (e[3] as Vector3), e[4], Vector3(-4.2, -7.0, -3.4), Vector3(6.4, 2.6, 3.4), 0.0, bool(e[5]))
	var lean: float = float(how["trunk"])
	var trunk: Basis = _lean(lean, 0.0, 3.0)
	_part("TORSO", hip, trunk, Vector3(-6.4, -19.6, -6.2), Vector3(6.2, 4.4, 6.2))
	_part("BELT", hip, _lean(lean * 0.5, 0.0, -2.0), Vector3(-6.2, -6.6, -6.4), Vector3(6.2, 3.8, 6.6))
	_part("PACK", hip + trunk * Vector3(-0.35, 0.0, 0.0), trunk, Vector3(-8.0, -15.6, -5.4), Vector3(-1.6, -4.4, 5.8))
	_part("COWL", hip, trunk, Vector3(-7.4, -19.4, -7.6), Vector3(7.4, -9.4, 7.6))
	if not bool(how.get("bench", false)):
		_part("TAIL", hip + Vector3(-4.7, 6.0, -0.4), _lean(6.0) * Basis(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0)), Vector3(-4.4, -8.0, -2.4), Vector3(4.4, 10.2, 2.4))
	_part("HEAD", hip + trunk * Vector3(0.45, -17.0, 0.0), _lean(float(how["nod"]), 0.0, -head_turn), Vector3(-7.0, -13.0, -5.6), Vector3(6.6, 3.8, 5.6))
	for i in 2:
		var left: bool = i == 1
		var side: float = -1.0 if left else 1.0
		var e: Array = how["arms"][i]
		var swing: float = float(e[0])
		var b: float = float(e[1])
		var fist: bool = bool(how.get("fist", false)) and not left
		var arm: Basis = _lean(swing, float(e[2]) * side, -10.0 * side)
		var shoulder: Vector3 = hip + trunk * Vector3(-0.2, -14.2, 5.9 * side)
		var elbow: Vector3 = shoulder + arm * Vector3(-7.8 * sin(b * 0.5), 7.8 * cos(b * 0.5), 0.0)
		var wrist: Vector3 = elbow + arm * Vector3(7.4 * sin(b * 0.5), 7.4 * cos(b * 0.5), 0.0)
		_part("PAULDRON", shoulder, _lean(swing * 0.5, 11.0 * side, -12.0 * side), Vector3(-4.0, -4.2, -4.0), Vector3(4.0, 5.2, 4.4), 0.0, left)
		_part("SLEEVE", elbow, arm, Vector3(-6.0, -11.0, -3.6), Vector3(6.6, 9.4, 3.6), -b, left)
		_part("HAND", wrist, _lean(swing - rad_to_deg(b * 0.5) - 3.5, 0.0, -8.0 * side), Vector3(-3.6, -4.4, -3.2), Vector3(4.6, 5.4, 3.4), 0.5 if fist else 0.3, left)
		if not left:
			hand = feet + _yaw(-look) * (wrist + Vector3(0.6, 2.6, 0.0)) * size_

# ── 결말 ──────────────────────────────────────────────────
# 1m 가 32 이고 요원의 키는 56 이다(방과 같다. 차와 전봇대와 등을 방의 부품에서 그대로 가져온다). 요원은 눈 앞 11m 쯤에 세운다.
# 자리는 _spot(화면의 x, 눈에서의 거리)로 적는다. 땅은 눈보다 land - eye.y 만큼 아래에 있고, 지평선은 언제나 화면의 eye.y 다.

const TALL_M: float = 56.0
const HEAD: int = 256            # 전조등(G.DOOR0). 빛줄기를 따로 굽는다
const TAIL: int = 512            # 후미등(G.DOOR1)

var land: float = 0.0

func _spot(x: float, d: float, up: float = 0.0) -> Vector3:
	var z: float = Kit.EYE_D - d
	return Vector3(_x(x, z), land - up, z)

# 하늘이나 천장이 고르게 비추는 옅은 빛. 카메라 뒤 위쪽의 넓은 등이라 이쪽을 보는 면에 닿는다
func _fill(e: float, col: Color, from: Vector3 = Vector3(-0.30, -0.80, 0.90)) -> void:
	var aim := Vector3(eye.x, land - 20.0, 860.0)
	_soft(aim + from.normalized() * 1500.0, aim, 520.0, e, col, G.SKY)

# 몸에 붙은 자리. v 는 부품의 좌표(앞이 +x, 위가 -y)이고 원점은 두 발 사이의 땅이다
func _on_body(v: Vector3) -> Vector3:
	return feet + _yaw(-look) * v * size_

# 손에 든 드라이브. 손끝으로 윗모서리를 쥐었다. yaw 는 앞판이 보는 쪽(0 이면 보는 사람 쪽)이다. 멀리서도 보이도록 실제보다 조금 크다
func _carried(yaw: float, seen: float) -> void:
	big = 6.4 / 192.0
	turn = Basis(Vector3.UP, deg_to_rad(yaw))
	org = hand + turn * Vector3(0.0, 46.0 * big, 12.0 * big)
	_as("near", _drive.bind(seen, 0.0))

# ── 반출. 새벽 도로의 인계 ────────────────────────────────

func _road(warm: bool) -> void:
	land = eye.y + 20.0
	_as("far", _road_sky.bind(warm))
	_as("near", _roadside)
	var dawn := Color(1.0, 0.60, 0.34) if warm else Color(0.60, 0.76, 1.0)
	s.moonlight(Vector3(700.0, land - 30.0, 900.0), Vector3(0.62, -0.13, -0.77), 1.5 if warm else 0.55, G.MOON, dawn)
	st.skylight(-2300.0, 3200.0, land, 0.13 if warm else 0.10, {"group": G.SKY, "col": Color(0.60, 0.75, 1.0)})
	if warm:
		_as("near", _van.bind(_x(856.0, 860.0) + 82.4, 860.0, -1.0, true))
		_as("near", _client.bind(_spot(800.0, 412.0), 58.0, 48.0))
		_pose(_spot(552.0, 362.0), TALL_M, -84.0, OFFER)
		_carried(14.0, 1.0)
		_fill(0.27, Color(0.58, 0.72, 1.0))
	else:
		_as("near", _van.bind(_x(968.0, 640.0) + 82.4, 640.0, 1.0, false))
		for z in [662.0, 618.0]:      # 바퀴 자국
			k.mark(Kit.K.TYRE, Vector3(700.0, land, float(z)), Vector2(300.0, 4.4), Kit.F.TOP, Color(0.010, 0.010, 0.011), 0.85, Vector4(8.0, 0.0, 0.0, 0.0))
		_pose(_spot(552.0, 356.0), TALL_M, -76.0, STAND, -4.0)
		_fill(0.24, Color(0.58, 0.72, 1.0))

# 하늘과 먼 도시(Night)는 화면 가운데의 눈을 기준으로 자리를 잡는다. 우리 눈이 비켜선 만큼 빼고 적어야 화면의 그 자리에 온다
func _n(x: float) -> float:
	return x - (eye.x - Kit.REST.x) * 0.955

func _road_sky(warm: bool) -> void:
	s.sky({"horizon": eye.y, "clouds": 0.70, "reach": 74.0 if warm else 96.0, "x0": -500.0, "x1": 1800.0, "y0": -120.0, "y1": 560.0,
		"top": Color(0.0040, 0.0072, 0.0140), "low": Color(0.0250, 0.0310, 0.0420) if warm else Color(0.0270, 0.0350, 0.0470),
		"glow": Color(0.1050, 0.0480, 0.0190) if warm else Color(0.0150, 0.0165, 0.0190)})
	s.city(_n(520.0), _n(1340.0), eye.y + 12.0, 16.0, 92.0, 0.955, {"seed": 47, "lit": 0.12, "power": 0.22, "haze": 0.50})
	s.works(_n(150.0), _n(520.0), eye.y + 12.0, 46.0, 0.95, {"seed": 703, "haze": 0.48})
	s.silo(_n(326.0), eye.y + 10.0, 92.0, 0.93, {"haze": 0.34, "lit": 0.10, "sparks": 6})

func _roadside() -> void:
	k.block(Vector3(-9000.0, land + 1.0, -16000.0), Vector3(12000.0, land + 20.0, 525.0), Kit.M.GRAVEL, {"tint": Color(0.070, 0.074, 0.066), "seed": 4, "takes": true})
	k.block(Vector3(-5000.0, land, 516.0), Vector3(7000.0, land + 20.0, 1298.0), Kit.M.ASPHALT, {"tint": Color(0.074, 0.075, 0.078), "b": Vector4(0.9, 0.5, 0.5, 0.45), "seed": 12, "takes": true})
	k.block(Vector3(-5000.0, land - 0.12, 560.0), Vector3(7000.0, land + 1.0, 563.6), Kit.M.PAINT, {"tint": Color(0.30, 0.30, 0.29), "wear": 0.9, "r": 0.0})
	var d: RandomNumberGenerator = st.dice(Vector3(4.0, 9.0, 2.0))
	# 가드레일. 도로를 따라 끊긴 자리가 있고, 받은 자리의 끝은 휘어 있다. [화면에서 시작하는 x, 끝나는 x]
	var zinc: Dictionary = {"tint": Color(0.200, 0.210, 0.220), "wear": 0.5, "r": 0.5, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	for e in [[-60.0, 352.0], [470.0, 742.0], [1012.0, 1400.0]]:
		var a: Vector3 = _spot(float(e[0]), 800.0, 20.0)
		var b: Vector3 = _spot(float(e[1]), 800.0, 20.0)
		k.block(a + Vector3(0.0, -5.0, -0.7), b + Vector3(0.0, 5.0, 0.2), Kit.M.PAINT, zinc)
		for dy in [-3.1, 3.1]:
			k.bar(Kit.S.CYL, a + Vector3(0.0, float(dy), 0.6), b + Vector3(0.0, float(dy), 0.6), 1.9, 1.5, Kit.M.PAINT, zinc, 90.0)
		var x: float = a.x + 10.0
		while x < b.x - 4.0:
			k.block(Vector3(x - 1.8, land - 24.0, a.z - 6.0), Vector3(x + 1.8, land + 2.0, a.z - 1.0), Kit.M.PAINT, zinc)
			x += d.randf_range(98.0, 142.0)
	var bent: Vector3 = _spot(352.0, 800.0, 20.0)
	k.bar(Kit.S.BOX, bent, bent + Vector3(23.0, 9.0, 13.0), 0.5, 5.0, Kit.M.PAINT, zinc)
	_grass(-40.0, 1320.0, 790.0, 830.0, 150, 10.0, 3)
	_grass(-40.0, 1320.0, 830.0, 1000.0, 130, 16.0, 7)

# 승합차. dir 은 앞이 향하는 쪽. on 이면 전조등을, 아니면 후미등을 키운다
func _van(x: float, z: float, dir: float, on: bool) -> void:
	st.car(x, land, z, dir, 1, {"on": not on, "tint": Color(0.120, 0.132, 0.146), "dust": 0.25, "rust": 0.06})
	for sz in [-23.0, 23.0]:
		var nose := Vector3(x + 83.4 * dir, land - 25.0, z + float(sz))
		k.rect_light(nose + Vector3(1.5 * dir, 0.0, 0.0), Vector3(0.0, 0.0, 3.4), Vector3(0.0, 2.6, 0.0), Vector3(dir, 0.050, 0.10 if on else 0.0), Color(1.0, 0.90, 0.74), 3000.0 if on else 1500.0, 7.0, 34.0, HEAD)
		var back := Vector3(x - 83.0 * dir, land - 30.0, z + float(sz) * 1.08)
		k.ball_light(back - Vector3(2.5 * dir, 0.0, 0.0), 2.2, Color(1.0, 0.055, 0.030), 26.0 if on else 60.0, TAIL)
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.block(nose - Vector3(0.6, 2.8, 3.6), nose + Vector3(0.6, 2.8, 3.6), Kit.M.LAMP, {"tint": Color(1.0, 0.92, 0.78), "b": Vector4(9.0, 0.0, 0.0, 0.0)})
		k.block(back - Vector3(0.9, 5.0, 1.9), back + Vector3(0.9, 5.0, 1.9), Kit.M.LAMP, {"tint": Color(1.0, 0.060, 0.030), "b": Vector4(4.0, 0.0, 0.0, 0.0)})
		k.kind = keep

# 의뢰인. 긴 외투를 입고 차 앞에서 기다린다. 전조등을 등져 얼굴은 보이지 않는다. at_ 은 발밑, tall 은 키, yaw 는 왼쪽에서 보는 사람 쪽으로 돌아선 각도다
func _client(at_: Vector3, tall: float, yaw: float) -> void:
	var q: float = tall / 58.0
	var way := Basis(Vector3.UP, deg_to_rad(yaw))
	var coat: Dictionary = {"tint": Color(0.040, 0.042, 0.050), "seed": 15}
	var v := func(x: float, y: float, z: float) -> Vector3: return at_ + way * (Vector3(-x, -y, z) * q)
	var ball := func(c: Vector3, half: Vector3, mat: int, o: Dictionary) -> void: k.put(Kit.S.BALL, c, half * q, mat, o.merged({"quat": way.get_rotation_quaternion()}))
	for sz in [-1.0, 1.0]:
		k.bar(Kit.S.CONE, v.call(0.2, 26.0, 2.8 * float(sz)), v.call(0.9 * float(sz), 2.4, 3.3 * float(sz)), 2.6 * q, 2.6 * q, Kit.M.TARP, coat.merged({"a": Vector4(2.6, 2.0, 0.0, 0.0) * q}))
		ball.call(v.call(1.4 + 0.9 * float(sz), 1.5, 3.4 * float(sz)), Vector3(4.2, 1.6, 1.8), Kit.M.RUBBER, {"tint": Color(0.020, 0.020, 0.022)})
		# 팔. 두 손을 외투 주머니에 넣었다
		ball.call(v.call(0.0, 46.4, 6.8 * float(sz)), Vector3(3.3, 3.3, 3.2), Kit.M.TARP, coat)
		k.bar(Kit.S.CONE, v.call(0.0, 46.4, 7.2 * float(sz)), v.call(-1.6, 35.4, 9.8 * float(sz)), 2.7 * q, 2.7 * q, Kit.M.TARP, coat.merged({"a": Vector4(2.7, 2.3, 0.0, 0.0) * q}))
		k.bar(Kit.S.CONE, v.call(-1.6, 35.4, 9.8 * float(sz)), v.call(2.2, 27.4, 7.2 * float(sz)), 2.3 * q, 2.3 * q, Kit.M.TARP, coat.merged({"a": Vector4(2.3, 1.9, 0.0, 0.0) * q}))
		ball.call(v.call(-1.6, 35.4, 9.8 * float(sz)), Vector3(2.4, 2.4, 2.4), Kit.M.TARP, coat)
		k.bar(Kit.S.BOX, v.call(1.2, 48.6, 3.4 * float(sz)), v.call(-0.8, 53.4, 3.0 * float(sz)), 2.6 * q, 0.6 * q, Kit.M.TARP, coat.merged({"r": 0.4 * q}), yaw)      # 세운 깃
	ball.call(v.call(0.0, 41.6, 0.0), Vector3(5.0, 9.4, 7.6), Kit.M.TARP, coat)
	ball.call(v.call(-0.2, 47.0, 0.0), Vector3(4.0, 3.6, 8.2), Kit.M.TARP, coat)
	# 외투 자락. 허리에서 무릎 아래까지 벌어지고 앞이 조금 열려 있다
	for e in [[0.0, 0.0, 5.4, 6.6], [-0.4, 3.0, 5.0, 6.4], [-0.4, -3.0, 5.0, 6.4], [-1.6, 0.6, 5.0, 7.0]]:
		k.bar(Kit.S.CONE, v.call(float(e[0]), 40.0, float(e[1]) * 0.8), v.call(float(e[0]) * 1.4, 11.0, float(e[1]) * 1.5), 5.0 * q, 5.0 * q, Kit.M.TARP, coat.merged({"a": Vector4(float(e[2]), float(e[3]), 0.0, 0.0) * q}))
	k.bar(Kit.S.CYL, v.call(0.0, 49.0, 0.0), v.call(0.3, 53.0, 0.0), 2.0 * q, 2.0 * q, Kit.M.PLAIN, {"tint": Color(0.16, 0.11, 0.085)})
	ball.call(v.call(0.6, 55.0, 0.0), Vector3(3.3, 4.0, 2.8), Kit.M.PLAIN, {"tint": Color(0.17, 0.12, 0.090), "b": Vector4(0.0, 0.6, 0.0, 0.0)})
	ball.call(v.call(-0.4, 56.3, 0.0), Vector3(3.4, 3.2, 3.1), Kit.M.TARP, {"tint": Color(0.022, 0.020, 0.020)})      # 짧은 머리

# 키 작은 풀. [화면의 왼쪽, 오른쪽, 가까운 거리, 먼 거리]에 n 포기를 흩는다
func _grass(x0: float, x1: float, d0: float, d1: float, n: int, high: float, seed_: int) -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(float(seed_), 3.0, 8.0))
	for i in n:
		var foot: Vector3 = _spot(d.randf_range(x0, x1), d.randf_range(d0, d1))
		for j in 5:
			var tip := Vector3(d.randf_range(-0.55, 0.55), -1.0, d.randf_range(-0.5, 0.5)) * high * d.randf_range(0.4, 1.1)
			k.bar(Kit.S.CONE, foot + tip + Vector3(d.randf_range(-3.0, 3.0), 0.0, 0.0), foot, 0.42, 0.42, Kit.M.PLAIN, {"tint": Color(0.066, 0.068, 0.046) * d.randf_range(0.6, 1.3), "a": Vector4(0.10, 0.42, 0.0, 0.0), "b": Vector4(0.0, 1.0, 0.0, 0.0)})

# ── 파기. 담장 뒤의 불 ────────────────────────────────────
# 단지의 담 밖 구석이다. 담 너머로 저장고가 보인다. 불은 게임이 그리고(fire.gdshader) 여기에는 불이 비춘 빛만 담는다.

const YARD_WALL: float = 780.0

func _ashes(warm: bool) -> void:
	land = eye.y + 22.0
	yard = land
	tank = Vector3(_x(1092.0, -4200.0), 0.0, -4200.0)
	tank_top = yard - 1406.0
	beacon_up = 352.0
	decks = [tank_top, yard - 985.0, yard - 594.0, yard - 202.0]
	_as("far", _ashes_sky.bind(warm))
	_as("far", _tank)
	_as("near", _back_wall.bind(warm))
	var at_: Vector3 = _spot(760.0, 400.0)
	_as("drum", _firebin.bind(at_, warm))
	for e in [[-368.0, 850.0, -330.0, 760.0, 9000.0], [-61.0, 940.0, 20.0, 560.0, 11000.0], [247.0, 850.0, 330.0, 760.0, 9000.0]]:
		p.flood(Vector3(tank.x + float(e[0]), yard - 20.0, tank.z + float(e[1])), Vector3(tank.x + float(e[2]), tank_top + float(e[3]), tank.z + 300.0), Vector2(26.0, 18.0), float(e[4]), 22.0, 62.0, G.YARD, SODIUM)
	s.moonlight(Vector3(tank.x, 0.0, tank.z), Vector3(-0.86, -0.46, 0.24), 0.30 if warm else 0.9, G.SWEEP, Color(0.62, 0.78, 1.0))
	_fill(0.05 if warm else 0.46, Color(0.66, 0.80, 1.0))
	if warm:
		k.ball_light(at_ + Vector3(0.0, -41.0, 3.0), 7.0, FIRE.lerp(Color(1.0, 0.56, 0.20), 0.35), 52.0, G.LAMP)
		k.ball_light(at_ + Vector3(2.0, -62.0, 0.0), 6.0, FIRE, 26.0, G.LAMP)
		big = 6.8 / 192.0
		turn = Basis(Vector3.BACK, deg_to_rad(-14.0)) * Basis(Vector3.UP, deg_to_rad(9.0)) * Basis(Vector3.RIGHT, deg_to_rad(-12.0))
		org = at_ + Vector3(0.6, -30.2, 1.6)
		_as("drive", _drive.bind(0.95, 0.0))
		_pose(_spot(604.0, 392.0), TALL_M, -80.0, STAND.merged({"nod": 11.0}, true), 0.0)
	else:
		k.ball_light(at_ + Vector3(0.0, -26.0, 0.0), 5.0, Color(1.0, 0.16, 0.040), 1.6, G.LAMP)
		_pose(_spot(1072.0, 462.0), TALL_M, -3.0, WALK)
		var door: Rect2 = _gap()
		k.rect_light(Vector3(door.get_center().x, door.get_center().y, YARD_WALL - 60.0), Vector3(door.size.x * 0.5, 0.0, 0.0), Vector3(0.0, door.size.y * 0.5, 0.0), Vector3(0.0, 0.10, 1.0), Color(0.72, 0.85, 1.0), 6.0, 50.0, 86.0, G.MOON)
		var mist: int = k.kind      # 셔터 밖은 안개 낀 새벽이라 아무것도 보이지 않는다
		k.kind = Kit.LENS
		_as("near", func() -> void: k.block(Vector3(door.position.x - 300.0, door.position.y - 34.0, 560.0), Vector3(door.end.x + 300.0, land + 1.0, 562.0), Kit.M.LAMP, {"tint": Color(0.66, 0.78, 0.94), "b": Vector4(0.24, 0.0, 0.0, 0.0)}))
		k.kind = mist

func _ashes_sky(warm: bool) -> void:
	s.sky({"horizon": 300.0, "clouds": 0.66, "reach": 150.0, "x0": -500.0, "x1": 1800.0, "y0": -120.0, "y1": 560.0,
		"top": Color(0.0022, 0.0042, 0.0080) if warm else Color(0.0150, 0.0200, 0.0280), "low": Color(0.0080, 0.0140, 0.0220) if warm else Color(0.0620, 0.0740, 0.0900),
		"glow": Color(0.0130, 0.0070, 0.0030) if warm else Color(0.0220, 0.0200, 0.0180)})
	s.works(_n(700.0), _n(1010.0), 330.0, 120.0, 0.93, {"seed": 703, "haze": 0.40 if warm else 0.62})

# 셔터가 달린 자리
func _gap() -> Rect2:
	var a: float = _x(1000.0, YARD_WALL)
	return Rect2(a, land - 68.0, _x(1172.0, YARD_WALL) - a, 68.0)

func _back_wall(warm: bool) -> void:
	var door: Rect2 = _gap()
	var top: float = land - 90.0
	var conc: Dictionary = {"tint": CONC * 0.86, "b": Vector4(150.0, 45.0, 0.6, 0.6), "wear": 0.7, "seed": 14, "takes": true}
	k.block(Vector3(-5000.0, land, YARD_WALL - 60.0), Vector3(7000.0, land + 20.0, 1298.0), Kit.M.ASPHALT, {"tint": Color(0.080, 0.080, 0.082), "b": Vector4(0.6, 0.5, 0.6, 0.5), "seed": 22, "takes": true})
	st.wall_with(-1500.0, 2900.0, top, land + 4.0, YARD_WALL, Kit.M.CONCRETE, conc, [door], 12.0)
	k.block(Vector3(-1500.0, top - 4.0, YARD_WALL - 15.0), Vector3(2900.0, top + 1.0, YARD_WALL + 3.0), Kit.M.CONCRETE, conc.merged({"tint": CONC, "r": 0.8}, true))
	k.block(Vector3(-1500.0, land - 4.0, YARD_WALL), Vector3(door.position.x - 4.0, land + 2.0, YARD_WALL + 3.0), Kit.M.CONCRETE, conc.merged({"tint": CONC * 0.7, "r": 0.8}, true))
	for x in [150.0, 338.0, 505.0, 700.0, 985.0, 1180.0]:      # 담을 받치는 기둥
		var wx: float = _x(float(x), YARD_WALL) if float(x) != 985.0 else door.position.x - 16.0
		if wx > door.position.x - 20.0 and wx < door.end.x + 6.0 and float(x) != 985.0:
			continue
		k.block(Vector3(wx, top - 1.0, YARD_WALL), Vector3(wx + 9.0, land, YARD_WALL + 3.4), Kit.M.CONCRETE, conc.merged({"tint": CONC * 0.78, "r": 0.8, "seed": int(x) & 63}, true))
	# 셔터. 위의 통에 감긴다. 떠난 사람이 있을 때는 걷혀 있고 새벽빛이 든다
	var zinc: Dictionary = {"tint": Color(0.150, 0.156, 0.162), "wear": 0.6, "r": 0.4, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	for x in [door.position.x - 3.0, door.end.x]:
		k.block(Vector3(float(x), door.position.y, YARD_WALL - 4.0), Vector3(float(x) + 3.0, land, YARD_WALL + 3.0), Kit.M.PAINT, zinc)
	k.block(Vector3(door.position.x - 5.0, door.position.y - 9.0, YARD_WALL - 2.0), Vector3(door.end.x + 5.0, door.position.y + 1.0, YARD_WALL + 9.0), Kit.M.PAINT, zinc)
	var y: float = door.position.y + 1.0
	while y < (land - 1.0 if warm else door.position.y + 9.0):
		k.bar(Kit.S.CYL, Vector3(door.position.x, y, YARD_WALL - 3.0), Vector3(door.end.x, y, YARD_WALL - 3.0), 1.5, 0.9, Kit.M.PAINT, zinc, 90.0)
		y += 2.8
	# 물받이 관, 상자 둘, 벽을 타고 내린 물자국
	st.downpipe(_x(906.0, YARD_WALL), top + 2.0, land, YARD_WALL, 2.6)
	for e in [[424.0, 500.0, 0.0, 23.0, 5.0], [450.0, 498.0, 23.0, 16.0, -9.0]]:
		var a: Vector3 = _spot(float(e[0]), 496.0)
		var b: Vector3 = _spot(float(e[1]), 496.0)
		k.put(Kit.S.BOX, Vector3((a.x + b.x) * 0.5, land - float(e[2]) - float(e[3]) * 0.5, a.z), Vector3((b.x - a.x) * 0.5, float(e[3]) * 0.5, 9.0), Kit.M.WOOD, {"rot": Vector3(0.0, float(e[4]), 0.0), "tint": Color(0.130, 0.104, 0.074), "wear": 0.8, "r": 0.6, "seed": int(e[0])})
	for e in [[230.0, 40.0], [590.0, 62.0], [812.0, 34.0], [1230.0, 52.0]]:
		k.mark(Kit.K.RUN, Vector3(_x(float(e[0]), YARD_WALL), top + 34.0, YARD_WALL), Vector2(float(e[1]) * 0.4, 34.0), Kit.F.WALL, Color(0.020, 0.022, 0.022), 0.6)
	_grass(-30.0, 420.0, 505.0, 519.0, 60, 7.0, 5)
	_grass(520.0, 900.0, 508.0, 519.0, 34, 5.0, 6)

# 구멍을 뚫은 드럼통. at_ 은 바닥의 가운데
func _firebin(at_: Vector3, warm: bool) -> void:
	var skin: Dictionary = {"tint": Color(0.150, 0.092, 0.062), "wear": 0.9, "r": 0.2, "b": Vector4(1.0, 0.0, 0.0, 1.0), "seed": 9}
	k.put(Kit.S.TUBE, at_ + Vector3(0.0, -14.0, 0.0), Vector3(9.3, 14.0, 9.3), Kit.M.RUST, skin.merged({"a": Vector4(0.6, 0.0, 0.0, 0.0)}))
	k.put(Kit.S.CYL, at_ + Vector3(0.0, -8.0, 0.0), Vector3(9.0, 7.6, 9.0), Kit.M.PLAIN, {"tint": Color(0.010, 0.009, 0.009)})
	for y in [0.7, 9.6, 18.8, 27.4]:
		k.put(Kit.S.TUBE, at_ + Vector3(0.0, -float(y), 0.0), Vector3(9.9, 0.7, 9.9), Kit.M.RUST, skin.merged({"a": Vector4(1.1, 0.0, 0.0, 0.0), "tint": Color(0.120, 0.076, 0.054)}, true))
	var keep: int = k.kind
	k.kind = Kit.LENS
	for e in [[-34.0, 14.4], [-9.0, 15.4], [19.0, 14.2], [-21.0, 5.4], [8.0, 5.0], [41.0, 5.8]]:      # 옆구리의 바람구멍
		var a: float = deg_to_rad(float(e[0]))
		k.put(Kit.S.BALL, at_ + Vector3(sin(a) * 9.2, -float(e[1]), cos(a) * 9.2), Vector3(1.25, 1.5, 0.5), Kit.M.LAMP if warm else Kit.M.PLAIN, {"rot": Vector3(0.0, float(e[0]), 0.0), "tint": Color(1.0, 0.44, 0.10) if warm else Color(0.006, 0.006, 0.006), "b": Vector4(2.6, 0.0, 0.0, 0.0) if warm else Vector4.ZERO})
	k.kind = keep
	if not warm:      # 꺼져 가는 재. 통 위로 조금 솟아 있다
		var d: RandomNumberGenerator = st.dice(at_)
		for i in 26:
			var a: float = d.randf_range(0.0, TAU)
			var r: float = sqrt(d.randf()) * 7.6
			var hot: bool = i % 4 == 0
			k.put(Kit.S.ROCK, at_ + Vector3(cos(a) * r, -27.6 - (7.6 - r) * 0.34, sin(a) * r), Vector3(d.randf_range(1.2, 2.4), d.randf_range(0.8, 1.6), d.randf_range(1.2, 2.2)), Kit.M.LAMP if hot else Kit.M.GRAVEL,
				{"tint": Color(1.0, 0.13, 0.030) if hot else Color(0.045, 0.043, 0.042), "b": Vector4(0.8, 0.0, 0.0, 0.0) if hot else Vector4.ZERO, "seed": i})

# ── 은닉. 새벽으로 난 길 ──────────────────────────────────
# 곧은 길의 한가운데에서 소실점을 본다. 산 너머로 해가 막 올라오려 한다. 요원의 그림자가 이쪽으로 길게 늘어진다.

func _way_out() -> void:
	land = eye.y + 27.5
	_as("far", _morning_hills)
	_as("near", _long_road)
	_as("near", _wire_line)
	# 해. s.moonlight 의 등은 3400 밖에 있어 그 너머의 들이 검게 남는다. 훨씬 먼 데 둔다
	var sun: Vector3 = Vector3(0.13, -0.115, -1.0).normalized()
	var su: Vector3 = Vector3.UP.cross(sun).normalized()
	k.rect_light(Vector3(eye.x - 20.0, land - 20.0, 930.0) + sun * 21000.0, su * 370.0, sun.cross(su).normalized() * 370.0, -sun, Color(1.0, 0.62, 0.36), 3.4 * 21000.0 * 21000.0 / (4.0 * 370.0 * 370.0), 40.0, 54.0, G.MOON)
	_fill(0.11, Color(0.56, 0.72, 1.0))
	_pose(_spot(772.0, 366.0), TALL_M, -4.0, CARRY)
	_carried(20.0, 1.0)

func _morning_hills() -> void:
	s.sky({"horizon": eye.y, "clouds": 0.74, "reach": 50.0, "x0": -700.0, "x1": 1900.0, "y0": -120.0, "y1": 560.0,
		"top": Color(0.0040, 0.0078, 0.0165), "low": Color(0.0300, 0.0340, 0.0440), "glow": Color(0.2100, 0.0920, 0.0340)})
	s.ridge(_n(-80.0), _n(1360.0), eye.y + 10.0, 84.0, 0.970, {"seed": 300, "haze": 0.44})
	s.ridge(_n(-80.0), _n(1360.0), eye.y + 12.0, 46.0, 0.950, {"seed": 317, "haze": 0.22})

func _long_road() -> void:
	var a: float = eye.x - 124.0
	var b: float = eye.x + 100.0
	k.block(Vector3(-16000.0, land + 1.4, -24000.0), Vector3(18000.0, land + 20.0, 1298.0), Kit.M.GRAVEL, {"tint": Color(0.080, 0.078, 0.060), "seed": 4, "takes": true})
	k.block(Vector3(a, land, -24000.0), Vector3(b, land + 20.0, 1298.0), Kit.M.ASPHALT, {"tint": Color(0.080, 0.080, 0.082), "b": Vector4(0.55, 0.5, 0.6, 0.5), "seed": 31, "takes": true})
	var paint: Dictionary = {"tint": Color(0.36, 0.35, 0.32), "wear": 0.85, "r": 0.0}
	for x in [a + 6.0, b - 6.0]:
		k.block(Vector3(float(x) - 1.8, land - 0.12, -24000.0), Vector3(float(x) + 1.8, land + 1.0, 1290.0), Kit.M.PAINT, paint)
	var z: float = 1282.0
	while z > -9000.0:
		k.block(Vector3(eye.x - 13.8, land - 0.12, z - 96.0), Vector3(eye.x - 10.2, land + 1.0, z), Kit.M.PAINT, paint)
		z -= 256.0
	# 길섶의 풀. 가까울수록 촘촘하다
	var d: RandomNumberGenerator = st.dice(Vector3(5.0, 1.0, 4.0))
	for i in 900:
		var far_: float = 150.0 + 1500.0 * pow(d.randf(), 1.7)
		var side: bool = d.randf() < 0.55
		var x: float = a - 4.0 - 760.0 * pow(d.randf(), 2.0) * (0.3 + far_ / 1200.0) if side else b + 4.0 + 640.0 * pow(d.randf(), 2.0) * (0.3 + far_ / 1200.0)
		var foot := Vector3(x, land + 2.0, Kit.EYE_D - far_)
		var high: float = d.randf_range(5.0, 15.0)
		for j in 3:
			k.bar(Kit.S.CONE, foot + Vector3(d.randf_range(-0.5, 0.5), -1.0, d.randf_range(-0.5, 0.5)) * high + Vector3(d.randf_range(-3.0, 3.0), 0.0, 0.0), foot, 0.4, 0.4, Kit.M.PLAIN, {"tint": Color(0.080, 0.074, 0.044) * d.randf_range(0.6, 1.3), "a": Vector4(0.10, 0.4, 0.0, 0.0), "b": Vector4(0.0, 1.0, 0.0, 0.0)})

# 길을 따라 멀어지는 전봇대. 사이가 조금씩 다르다
func _wire_line() -> void:
	var was: Array = []
	for far_ in [150.0, 660.0, 1120.0, 1650.0, 2240.0, 3000.0, 3950.0, 5300.0, 7300.0]:
		var now: Array = st.pole(eye.x + 206.0, land + 2.0, Kit.EYE_D - float(far_), {"h": 288.0, "can": float(far_) == 1120.0, "lean": 2.0 if int(far_) % 20 == 0 else -3.0})
		if not was.is_empty():
			st.wires(was, now, 20.0)
		was = now

# 불 하나 켜진 정류장. 요원은 빈 의자에 혼자 앉아 있고 가슴 주머니에서 드라이브의 빛이 샌다.
func _bus_stop() -> void:
	land = eye.y + 28.0
	_as("far", _stop_sky)
	_as("near", _shelter)
	var x: float = _x(752.0, 846.0)
	_pose(Vector3(x, land, 843.0), TALL_M, -142.0, SIT, 0.0)
	# 가슴 주머니와 그 속의 드라이브
	var way: Vector3 = _yaw(-look) * Vector3(1.0, 0.0, 0.0)
	turn = Basis(Vector3.UP.cross(way), Vector3.UP, way) * Basis(Vector3.RIGHT, deg_to_rad(10.0))
	big = 6.4 / 192.0
	org = _on_body(Vector3(9.3, -28.9, 0.0))
	_as("near", _drive.bind(0.9, 0.0))
	k.ball_light(org + turn * Vector3(0.0, -1.0, 7.0), 1.4, CYAN, 80.0, G.EYE)
	_as("near", func() -> void: k.put(Kit.S.PLATES, org + turn * Vector3(0.0, 2.9, -0.6), Vector3(4.0, 2.4, 1.3), Kit.M.TARP, {"quat": turn.get_rotation_quaternion(), "tint": WEAVE * 0.42, "r": 1.0, "a": Vector4(4.805, 0.0, 0.0, 0.0)}))
	k.rect_light(Vector3(794.0, land - 79.6, 852.0), Vector3(40.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.6), Vector3(0.0, 1.0, 0.12), Color(0.84, 0.94, 1.0), 26.0, 62.0, 88.0, G.LAMP)
	_fill(0.045, Color(0.58, 0.74, 1.0))

func _stop_sky() -> void:
	s.sky({"horizon": eye.y, "clouds": 0.60, "reach": 120.0, "x0": -600.0, "x1": 1900.0, "y0": -120.0, "y1": 560.0,
		"top": Color(0.0022, 0.0042, 0.0080), "low": Color(0.0090, 0.0145, 0.0225), "glow": Color(0.0150, 0.0080, 0.0034)})
	s.city(_n(-60.0), _n(1340.0), eye.y + 12.0, 60.0, 190.0, 0.950, {"seed": 61, "lit": 0.13, "power": 0.20, "haze": 0.46})

func _shelter() -> void:
	k.block(Vector3(-9000.0, land + 5.0, -9000.0), Vector3(11000.0, land + 20.0, 700.0), Kit.M.ASPHALT, {"tint": Color(0.060, 0.060, 0.063), "b": Vector4(0.8, 0.5, 0.6, 0.5), "seed": 8, "takes": true})
	k.block(Vector3(-3000.0, land, 760.0), Vector3(5000.0, land + 20.0, 905.0), Kit.M.TILE, {"tint": Color(0.150, 0.152, 0.158), "b": Vector4(16.0, 16.0, 0.5, 0.3), "r": 0.0, "seed": 5, "takes": true})
	k.block(Vector3(-3000.0, land - 0.2, 903.0), Vector3(5000.0, land + 20.0, 909.0), Kit.M.CONCRETE, {"tint": CONC * 0.9, "r": 0.8, "seed": 6, "takes": true})
	k.block(Vector3(-3000.0, land + 4.6, 700.0), Vector3(5000.0, land + 20.0, 1298.0), Kit.M.ASPHALT, {"tint": Color(0.070, 0.070, 0.073), "b": Vector4(1.0, 0.5, 0.5, 0.45), "seed": 19, "takes": true})
	# 길 건너의 낮은 담
	k.block(Vector3(-3000.0, land - 26.0, 440.0), Vector3(5000.0, land + 6.0, 446.0), Kit.M.CONCRETE, {"tint": CONC * 0.5, "b": Vector4(190.0, 60.0, 0.6, 0.6), "wear": 0.7, "seed": 44, "takes": true})
	var steel: Dictionary = {"tint": Color(0.120, 0.128, 0.138), "wear": 0.10, "r": 0.6, "b": Vector4(0.7, 0.0, 0.0, 0.0)}
	for x in [722.0, 860.0]:
		for z in [830.0, 888.0]:
			k.block(Vector3(float(x) - 1.5, land - 84.0, float(z) - 1.5), Vector3(float(x) + 1.5, land, float(z) + 1.5), Kit.M.PAINT, steel)
			k.block(Vector3(float(x) - 3.2, land - 1.0, float(z) - 3.2), Vector3(float(x) + 3.2, land, float(z) + 3.2), Kit.M.PAINT, steel)
	# 지붕. 앞쪽으로 조금 더 나왔고 가장자리에 물막이가 있다
	k.block(Vector3(710.0, land - 89.0, 820.0), Vector3(872.0, land - 84.0, 902.0), Kit.M.PAINT, steel.merged({"tint": Color(0.105, 0.112, 0.122), "seed": 7, "takes": true}, true))
	k.block(Vector3(709.0, land - 91.0, 901.0), Vector3(873.0, land - 83.4, 904.0), Kit.M.PAINT, steel.merged({"tint": Color(0.150, 0.158, 0.170)}, true))
	k.block(Vector3(750.0, land - 84.0, 845.0), Vector3(838.0, land - 81.0, 859.0), Kit.M.PAINT, steel.merged({"tint": Color(0.30, 0.31, 0.32)}, true))
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.block(Vector3(753.0, land - 81.0, 847.0), Vector3(835.0, land - 80.2, 857.0), Kit.M.LAMP, {"tint": Color(0.88, 0.96, 1.0), "b": Vector4(5.0, 0.0, 0.0, 0.0)})
	k.kind = keep
	# 뒷면의 유리틀. 유리는 story.py 가 옅은 빛으로 얹는다
	for y in [land - 80.0, land - 8.0]:
		k.block(Vector3(722.0, float(y) - 1.0, 829.0), Vector3(860.0, float(y) + 1.0, 831.0), Kit.M.PAINT, steel)
	for x in [768.0, 814.0]:
		k.block(Vector3(float(x) - 1.0, land - 80.0, 829.0), Vector3(float(x) + 1.0, land - 8.0, 831.0), Kit.M.PAINT, steel)
	# 의자
	for i in 3:
		k.block(Vector3(734.0, land - 11.8, 834.0 + 4.6 * float(i)), Vector3(846.0, land - 10.2, 838.0 + 4.6 * float(i)), Kit.M.BOARD, {"tint": Color(0.150, 0.110, 0.074), "b": Vector4(1.0, 0.0, 0.0, 0.3), "wear": 0.5, "r": 0.4, "seed": 50 + i})
	for x in [742.0, 792.0, 838.0]:
		k.block(Vector3(float(x) - 1.0, land - 10.2, 834.0), Vector3(float(x) + 1.0, land - 8.6, 848.0), Kit.M.PAINT, steel)
		for z in [836.0, 846.0]:
			k.block(Vector3(float(x) - 0.9, land - 9.0, float(z) - 0.9), Vector3(float(x) + 0.9, land, float(z) + 0.9), Kit.M.PAINT, steel)
	# 노선 기둥과 쓰레기통. 글은 적혀 있지 않다
	var post_: float = _x(1062.0, 893.0)
	k.bar(Kit.S.CYL, Vector3(post_, land - 92.0, 893.0), Vector3(post_, land, 893.0), 1.2, 1.2, Kit.M.PAINT, steel)
	st.disc(Vector3(post_, land - 86.0, 895.0), 9.0, 0.7, Kit.M.PAINT, {"tint": Color(0.090, 0.120, 0.150), "wear": 0.4, "r": 0.4})
	k.put(Kit.S.TUBE, Vector3(post_, land - 86.0, 895.8), Vector3(9.4, 0.7, 9.4), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.40, 0.42, 0.44), "a": Vector4(1.2, 0.0, 0.0, 0.0), "wear": 0.4})
	k.block(Vector3(post_ - 6.0, land - 60.0, 893.6), Vector3(post_ + 6.0, land - 42.0, 895.2), Kit.M.PAINT, {"tint": Color(0.240, 0.250, 0.260), "wear": 0.6, "r": 0.4})
	var bin := Vector3(_x(556.0, 872.0), land, 872.0)
	k.put(Kit.S.CYL, bin - Vector3(0.0, 11.0, 0.0), Vector3(5.4, 11.0, 5.4), Kit.M.PAINT, steel.merged({"tint": Color(0.070, 0.086, 0.080)}, true))
	k.put(Kit.S.TUBE, bin - Vector3(0.0, 21.6, 0.0), Vector3(6.0, 1.0, 6.0), Kit.M.PAINT, steel.merged({"a": Vector4(1.4, 0.0, 0.0, 0.0)}))

# ── 잔류. 있던 자리 ───────────────────────────────────────
# 받침대에 놓인 드라이브와 바깥으로 난 문. 신뢰가 남았으면 문이 열려 있고 벽의 카메라가 떠나는 요원을 배웅한다. 아니면 문이 닫혀 있다.

const DOOR_Z: float = 840.0

func _way() -> Rect2:
	var a: float = _x(880.0, DOOR_Z)
	var top: float = _y(168.0, DOOR_Z)
	return Rect2(a, top, _x(1056.0, DOOR_Z) - a, land - top)

func _last_hall(open: bool) -> void:
	land = eye.y + 37.0
	var door: Rect2 = _way()
	_as("near", _hall_wall.bind(open))
	_as("near", _hall_things.bind(open))
	var foot: Vector3 = _spot(486.0, 330.0)
	big = 7.6 / 192.0
	turn = Basis(Vector3.UP, deg_to_rad(12.0))
	org = foot + Vector3(0.0, -33.4 - 63.0 * big, 1.6)
	_as("near", _drive.bind(1.0 if open else 0.75, 1.0 if phase == 1 else 0.0))      # phase 가 1이면 상태등이 켜진 순간이다. 깜박이는 몫만 따로 굽는다
	# 틈의 빛이 받침과 앞의 바닥에 닿는다. 앞판보다 낮은 데서 아래로만 비추어야 쇠판이 화면처럼 통째로 빛나지 않는다
	k.rect_light(org + turn * Vector3(0.0, 2.9, 7.0), turn.x * 2.6, turn.z * 1.6, turn * Vector3(0.0, 0.92, -0.38), CYAN, 2.6, 40.0, 86.0, G.EYE)
	_as("near", func() -> void: k.block(Vector3(-1000.0, land - 214.0, DOOR_Z - 30.0), Vector3(2400.0, land - 190.0, 3200.0), Kit.M.PLAIN, {"tint": COLD * 0.3, "r": 0.0}))      # 천장. 화면에는 들지 않지만 지붕 위로 넘어오는 빛을 막는다
	_fill(0.30 if open else 0.78, Color(0.62, 0.76, 1.0), Vector3(-0.30, -0.12 if open else -0.22, 1.0))
	if open:
		_as("near", _passage)
		k.rect_light(Vector3(door.get_center().x, door.get_center().y, DOOR_Z + 1.0), Vector3(door.size.x * 0.5, 0.0, 0.0), Vector3(0.0, door.size.y * 0.5, 0.0), Vector3(-0.10, 0.22, 1.0).normalized(), LIT, 5.2, 70.0, 89.0, G.LAMP)
	else:
		k.rect_light(Vector3(door.get_center().x, land - 0.8, DOOR_Z + 1.0), Vector3(door.size.x * 0.46, 0.0, 0.0), Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.16, 1.0), Color(0.80, 0.89, 1.0), 26.0, 78.0, 89.0, G.LAMP)

# 문 너머의 복도. 시설의 불이 그대로 켜져 있고 아무도 없다. 눈이 문의 왼쪽에 있어서 오른쪽 벽이 길게 보인다.
const LIT := Color(0.84, 0.92, 1.0)
const PASS_LONG: float = 620.0

func _passage() -> void:
	var door: Rect2 = _way()
	var mid: float = door.get_center().x
	var x0: float = mid - 52.0
	var x1: float = mid + 96.0
	var z0: float = DOOR_Z - PASS_LONG
	var top: float = land - 124.0
	var steel: Dictionary = {"tint": COLD * 1.5, "wear": 0.25, "r": 0.6, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true}
	k.block(Vector3(x0 - 6.0, land, z0 - 6.0), Vector3(x1 + 6.0, land + 8.0, DOOR_Z - 22.0), Kit.M.TILE, {"tint": Color(0.20, 0.21, 0.23), "b": Vector4(40.0, 40.0, 0.35, -1.0), "r": 0.0, "takes": true, "seed": 21})
	k.block(Vector3(x0 - 6.0, top - 8.0, z0 - 6.0), Vector3(x1 + 6.0, top, DOOR_Z - 22.0), Kit.M.PLAIN, {"tint": COLD * 0.9, "r": 0.0})
	k.block(Vector3(x0 - 8.0, top, z0), Vector3(x0, land, DOOR_Z - 22.0), Kit.M.PAINT, steel)
	k.block(Vector3(x0, top, z0 - 8.0), Vector3(x1, land, z0), Kit.M.PAINT, steel.merged({"tint": COLD * 1.2}, true))
	var d: RandomNumberGenerator = st.dice(Vector3(4.0, 9.0, 3.0))
	var z: float = DOOR_Z - 22.0
	while z > z0:
		var w: float = d.randf_range(64.0, 96.0)
		var far: float = maxf(z - w, z0)
		k.block(Vector3(x1, top, far + 1.6), Vector3(x1 + 8.0, land - 34.0, z), Kit.M.PAINT, steel.merged({"tint": COLD * d.randf_range(1.35, 1.6), "seed": d.randi() % 90}, true))
		k.block(Vector3(x1 - 1.6, land - 33.0, far + 1.6), Vector3(x1 + 8.0, land, z), Kit.M.PAINT, steel.merged({"tint": COLD * d.randf_range(0.8, 1.0), "seed": d.randi() % 90}, true))
		z -= w
	# 오른쪽 벽을 따라가는 난간과 배관
	k.bar(Kit.S.CYL, Vector3(x1 - 5.0, land - 31.0, z0), Vector3(x1 - 5.0, land - 31.0, DOOR_Z - 24.0), 0.9, 0.9, Kit.M.STEEL, {"tint": Color(0.34, 0.35, 0.37)})
	k.bar(Kit.S.CYL, Vector3(x1 - 4.0, top + 9.0, z0), Vector3(x1 - 4.0, top + 9.0, DOOR_Z - 24.0), 2.6, 2.6, Kit.M.PAINT, steel.merged({"tint": COLD * 1.1}, true))
	# 천장의 등. 하나도 꺼지지 않았다
	var keep: int = k.kind
	for i in 6:
		var at_ := Vector3(mid + 20.0, top + 1.2, DOOR_Z - 66.0 - 98.0 * float(i))
		k.kind = Kit.LENS
		k.block(at_ - Vector3(16.0, 1.0, 3.2), at_ + Vector3(16.0, 0.6, 3.2), Kit.M.LAMP, {"tint": LIT, "b": Vector4(6.5, 0.0, 0.0, 0.0)})
		k.kind = keep
		k.rect_light(at_ + Vector3(0.0, 1.2, 0.0), Vector3(16.0, 0.0, 0.0), Vector3(0.0, 0.0, 3.2), Vector3(0.0, 1.0, 0.0), LIT, 30.0, 60.0, 88.0, G.LAMP)

func _hall_wall(open: bool) -> void:
	var door: Rect2 = _way()
	var steel: Dictionary = {"tint": COLD * 0.9, "wear": 0.34, "r": 0.8, "b": Vector4(0.55, 0.0, 0.0, 0.0), "takes": true}
	st.wall_with(-900.0, 2300.0, land - 190.0, land + 4.0, DOOR_Z, Kit.M.PLAIN, {"tint": COLD * 0.2, "r": 0.0}, [door], 22.0)
	var d: RandomNumberGenerator = st.dice(Vector3(6.0, 5.0, 2.0))
	for row in [[-190.0, -116.0], [-115.0, -52.0], [-51.0, -5.0]]:
		var x: float = -880.0 + d.randf_range(0.0, 60.0)
		while x < 2280.0:
			var w: float = d.randf_range(62.0, 118.0)
			var over: bool = land + float(row[1]) < door.position.y - 5.0      # 문보다 위에 있는 줄은 문을 비켜 가지 않는다
			for part in ([[x, x + w]] if over else [[x, minf(x + w, door.position.x - 5.0)], [maxf(x, door.end.x + 5.0), x + w]]):
				var a: float = float(part[0])
				var b: float = float(part[1]) - 1.8
				if b - a > 6.0 and (over or b < door.position.x or a > door.end.x):
					k.block(Vector3(a, land + float(row[0]), DOOR_Z), Vector3(b, land + float(row[1]), DOOR_Z + 2.2), Kit.M.PAINT, steel.merged({"tint": COLD * d.randf_range(0.76, 1.02), "seed": d.randi() % 90}, true))
			x += w
	k.block(Vector3(-900.0, land - 5.0, DOOR_Z), Vector3(door.position.x - 5.0, land, DOOR_Z + 3.4), Kit.M.PAINT, steel.merged({"tint": COLD * 0.5}, true))
	k.block(Vector3(door.end.x + 5.0, land - 5.0, DOOR_Z), Vector3(2300.0, land, DOOR_Z + 3.4), Kit.M.PAINT, steel.merged({"tint": COLD * 0.5}, true))
	for x in [door.position.x - 5.0, door.end.x]:
		k.block(Vector3(float(x), door.position.y - 6.0, DOOR_Z - 10.0), Vector3(float(x) + 5.0, land, DOOR_Z + 6.0), Kit.M.PAINT, steel.merged({"tint": COLD * 1.25}, true))
	k.block(Vector3(door.position.x - 5.0, door.position.y - 6.0, DOOR_Z - 10.0), Vector3(door.end.x + 5.0, door.position.y, DOOR_Z + 6.0), Kit.M.PAINT, steel.merged({"tint": COLD * 1.25}, true))
	k.block(Vector3(-900.0, land, DOOR_Z - 24.0), Vector3(2300.0, land + 20.0, 1298.0), Kit.M.TILE, {"tint": Color(0.130, 0.136, 0.156), "b": Vector4(40.0, 40.0, 0.0, -1.0), "r": 0.0, "takes": true, "seed": 17})      # 낮은 데서 보는 바닥이라 결이 조금만 있어도 문의 빛이 모래처럼 부서진다
	if not open:
		for i in 2:
			var a: float = door.position.x + door.size.x * 0.5 * float(i)
			k.block(Vector3(a + 0.35, door.position.y, DOOR_Z - 7.0), Vector3(a + door.size.x * 0.5 - 0.35, land - 1.1, DOOR_Z - 3.0), Kit.M.PAINT, steel.merged({"tint": COLD * 0.72, "seed": 60 + i}, true))
			for y in [18.0, 58.0]:
				k.block(Vector3(a + 4.0, land - float(y) - 24.0, DOOR_Z - 3.0), Vector3(a + door.size.x * 0.5 - 4.0, land - float(y), DOOR_Z - 2.2), Kit.M.PAINT, steel.merged({"tint": COLD * 0.60, "seed": 64 + i}, true))
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.block(Vector3(door.position.x + 0.5, land - 1.1, DOOR_Z - 6.0), Vector3(door.end.x - 0.5, land, DOOR_Z - 5.0), Kit.M.LAMP, {"tint": Color(0.84, 0.92, 1.0), "b": Vector4(1.8, 0.0, 0.0, 0.0)})
		k.kind = keep

func _hall_things(open: bool) -> void:
	var steel: Dictionary = {"tint": COLD * 0.8, "wear": 0.4, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0)}
	# 벽 위를 지나는 덕트. 이음 고리마다 벽에 건 받침이 있다
	k.block(Vector3(-900.0, land - 122.0, DOOR_Z + 6.0), Vector3(2300.0, land - 107.0, DOOR_Z + 26.0), Kit.M.PAINT, steel.merged({"tint": COLD * 0.95, "seed": 23, "takes": true}, true))
	for x in [402.0, 505.0, 636.0, 733.0, 846.0, 968.0]:
		k.block(Vector3(float(x) - 1.4, land - 123.2, DOOR_Z + 5.0), Vector3(float(x) + 1.4, land - 105.8, DOOR_Z + 27.2), Kit.M.PAINT, steel.merged({"tint": COLD * 0.7}, true))
		k.block(Vector3(float(x) - 1.0, land - 105.8, DOOR_Z), Vector3(float(x) + 1.0, land - 104.4, DOOR_Z + 24.0), Kit.M.PAINT, steel.merged({"tint": COLD * 0.6}, true))
	# 왼쪽 벽 밑을 달리다 벽으로 들어가는 관 셋
	for e in [[4.0, 3.0, 628.0, 0.030], [10.8, 2.6, 611.0, 0.036], [17.0, 2.2, 596.0, 0.026]]:
		var y: float = land - float(e[0]) - 1.0
		var c: float = DOOR_Z + 7.0
		st.run([Vector3(-900.0, y, c), Vector3(float(e[2]), y, c), Vector3(float(e[2]), y, DOOR_Z - 4.0)], float(e[1]), {"bend": 7.0, "tint": Color(float(e[3]), float(e[3]) * 1.05, float(e[3]) * 1.2) * 2.4, "wear": 0.4})
		for x in [430.0, 560.0]:
			k.block(Vector3(float(x) - 1.0, y - float(e[1]) - 0.8, DOOR_Z), Vector3(float(x) + 1.0, y + float(e[1]) + 0.8, c + float(e[1]) + 0.8), Kit.M.PAINT, steel.merged({"tint": COLD * 0.55}, true))
	# 받침. 처리 화면(_stand)의 것과 같은 물건이다. 드라이브의 아래가 턱에 물려 있다. 멀리서도 상태등이 보이도록 턱을 조금 낮추었다
	var foot: Vector3 = _spot(486.0, 330.0)
	var way := Basis(Vector3.UP, deg_to_rad(12.0))
	var on := func(lo: Vector3, hi: Vector3, o: Dictionary) -> void:
		_forged(Kit.S.BOX, foot + way * ((lo + hi) * 0.5), (hi - lo) * 0.5, 7, 0.0, {"quat": way.get_rotation_quaternion(), "wear": 0.35, "r": 0.15, "takes": true}.merged(o, true))
	on.call(Vector3(-5.7, -32.3, -6.4), Vector3(5.7, 0.0, 3.0), {"tint": Color(0.092, 0.099, 0.112), "seed": 6})
	on.call(Vector3(-5.9, -33.4, -6.6), Vector3(5.9, -32.4, 3.2), {"tint": Color(0.150, 0.159, 0.178), "seed": 5})
	for z in [0.05, 1.75]:
		on.call(Vector3(-4.5, -33.72, float(z)), Vector3(4.5, -33.4, float(z) + 0.75), {"tint": Color(0.074, 0.080, 0.092), "r": 0.06, "seed": 7})
	for e in [[-3.6, -1.2], [1.2, 3.6]]:
		for i in 4:
			on.call(Vector3(float(e[0]), -30.4 + 0.42 * float(i), 2.9), Vector3(float(e[1]), -30.2 + 0.42 * float(i), 3.05), {"tint": Color(0.008, 0.009, 0.010), "r": 0.0, "seed": 8})
	# 벽의 감시 카메라. 열려 있으면 문을, 닫혀 있으면 받침대를 본다. 열린 방에서는 VEIL 이 깨어날 때 하늘빛 등이 켜진다(EYE2)
	var at_ := Vector3(_x(704.0, DOOR_Z + 12.0), _y(180.0, DOOR_Z + 12.0), DOOR_Z + 12.0)
	var aim: Vector3 = (Vector3(_way().get_center().x, land - 40.0, DOOR_Z + 40.0) if open else foot + Vector3(0.0, -30.0, 0.0)) - at_
	var f: Vector3 = aim.normalized()
	var q := Basis(Vector3.UP.cross(f).normalized(), f.cross(Vector3.UP.cross(f).normalized()), f)
	k.bar(Kit.S.CYL, Vector3(at_.x - 1.0, at_.y - 3.0, DOOR_Z), Vector3(at_.x - 1.0, at_.y - 3.0, at_.z), 0.9, 0.9, Kit.M.PAINT, steel)
	k.put(Kit.S.CYL, Vector3(at_.x - 1.0, at_.y - 3.0, DOOR_Z + 2.6), Vector3(3.0, 0.8, 3.0), Kit.M.PAINT, steel.merged({"rot": Vector3(90.0, 0.0, 0.0)}))
	k.put(Kit.S.BALL, Vector3(at_.x - 1.0, at_.y - 2.6, at_.z), Vector3(1.6, 1.6, 1.6), Kit.M.PAINT, steel)
	k.put(Kit.S.BOX, at_, Vector3(2.3, 2.1, 5.2), Kit.M.PAINT, {"quat": q.get_rotation_quaternion(), "tint": Color(0.30, 0.315, 0.34), "wear": 0.3, "r": 0.5})
	k.put(Kit.S.BOX, at_ + q * Vector3(0.0, -2.4, 0.9), Vector3(2.7, 0.35, 5.6), Kit.M.PAINT, {"quat": q.get_rotation_quaternion(), "tint": Color(0.22, 0.235, 0.255), "wear": 0.3, "r": 0.2})
	k.put(Kit.S.CYL, at_ + q * Vector3(0.0, 0.0, 5.4), Vector3(1.6, 0.4, 1.6), Kit.M.PANE, {"quat": (q * Basis(Vector3.RIGHT, PI * 0.5)).get_rotation_quaternion(), "tint": Color(0.02, 0.02, 0.02), "b": Vector4(0.0, 0.0, 0.1, 1.0), "r": 0.1})
	if open:
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.put(Kit.S.BALL, at_ + q * Vector3(1.7, 1.2, 5.3), Vector3(0.62, 0.62, 0.5), Kit.M.LAMP, {"tint": CYAN, "b": Vector4(7.0, 0.0, 0.0, 0.0)})
		k.kind = keep
		k.ball_light(at_ + q * Vector3(1.7, 1.2, 7.2), 0.6, CYAN, 30.0, G.EYE2)

# ── 진실. 장막 ────────────────────────────────────────────
# 천장에서 내려온 수백 가닥의 광섬유가 가운데로 모여 두건의 꼴이 되고, 그 속의 어둠에서 세로로 긴 두 눈이 내려다본다.
# 가닥의 끝에서 빛이 새고, 바깥의 가닥은 끊어져 늘어져 있다. 요원은 그 앞에 작게 서서 올려다본다.

const AXIS: float = 720.0
const FACE_Y: float = 288.0      # 얼굴이 열린 자리의 가운데
const FACE := Vector2(104.0, 124.0)

# 두건의 굵기. [높이, 반지름]
const HOOD: Array[Vector2] = [Vector2(40.0, 66.0), Vector2(66.0, 92.0), Vector2(100.0, 128.0), Vector2(146.0, 160.0), Vector2(204.0, 180.0), Vector2(270.0, 186.0), Vector2(334.0, 178.0), Vector2(386.0, 164.0),
	Vector2(420.0, 170.0), Vector2(446.0, 194.0), Vector2(464.0, 226.0)]
const CROWN: float = 48.0      # 천장에서 온 가닥이 두건에 닿는 높이

func _hood_r(y: float) -> float:
	for i in HOOD.size() - 1:
		if y <= HOOD[i + 1].x:
			var u: float = clampf(inverse_lerp(HOOD[i].x, HOOD[i + 1].x, y), 0.0, 1.0)
			var a: float = HOOD[maxi(i - 1, 0)].y
			var d: float = HOOD[mini(i + 2, HOOD.size() - 1)].y
			return cubic_interpolate(HOOD[i].y, HOOD[i + 1].y, a, d, u)
	return HOOD[-1].y

# 가닥이 얼굴이 열린 자리를 비켜 흐른다. 물이 둥근 돌을 돌아 흐르는 길과 같은 식이라 어디에서도 꺾이지 않는다.
# u 는 두건의 한가운데(0)에서 옆끝(1)까지의 몫, r 은 그 높이의 굵기, h 는 얼굴의 가운데에서 잰 높이(열린 자리의 반높이가 1)다. 얼굴의 반너비가 1 인 자리를 돌려준다
func _veer(u: float, r: float, h: float) -> float:
	var side: float = r / FACE.x
	var goal: float = u * side * (1.0 - 1.0 / (side * side + h * h))
	var a: float = sqrt(maxf(1.0 - h * h, 0.0))
	var b: float = side
	for i in 22:
		var m: float = (a + b) * 0.5
		if m * (1.0 - 1.0 / maxf(m * m + h * h, 0.0001)) < goal:
			a = m
		else:
			b = m
	return (a + b) * 0.5

# 두건의 겉면. a 는 앞에서 잰 각도이고 way 는 그 가닥이 흐르는 쪽(-1 이나 1)이다. 열린 자리의 테두리는 조금 도톰하다
func _hood(a: float, y: float, off: float, way: float) -> Vector3:
	var r: float = _hood_r(y) + off
	var x: float = r * absf(sin(a))
	var front: bool = cos(a) > 0.0
	var h: float = (y - FACE_Y) / FACE.y
	var rim: float = 0.0
	if front:
		x = _veer(absf(sin(a)), r, h) * FACE.x
		var w: float = FACE.x * sqrt(maxf(1.0 - h * h, 0.0))
		rim = 15.0 * exp(-pow((x - w) / 17.0, 2.0)) * smoothstep(1.30, 0.92, absf(h))
	return Vector3(AXIS + x * way, y, 0.80 * sqrt(maxf(r * r - x * x, 0.0)) * (1.0 if front else -1.0) + rim)

func _the_veil() -> void:
	land = eye.y + 36.0
	_as("near", _dark_hall)
	_as("near", _strands)
	_as("near", _torn)
	_as("eyes", _two_eyes)
	# 두 옆 뒤의 높은 데서 오는 좁은 빛과 앞 위의 옅은 빛이 올의 결을 드러낸다. 넓게 비추면 벽과 바닥까지 파랗게 떠서 장막이 묻힌다
	_spotlight(Vector3(1600.0, -1300.0, -700.0), Vector3(AXIS + 120.0, 230.0, 0.0), 170.0, 5.0, Color(0.26, 0.72, 1.0), Vector2(8.0, 15.0))
	_spotlight(Vector3(-160.0, -1300.0, -700.0), Vector3(AXIS - 120.0, 230.0, 0.0), 170.0, 3.6, Color(0.26, 0.72, 1.0), Vector2(8.0, 15.0))
	_spotlight(Vector3(400.0, -900.0, 1100.0), Vector3(AXIS, 210.0, 90.0), 150.0, 1.1, Color(0.42, 0.80, 0.96), Vector2(7.0, 16.0))
	_soft(Vector3(330.0, -1100.0, 900.0), Vector3(AXIS, 230.0, -600.0), 170.0, 0.30, Color(0.42, 0.72, 0.96), G.LAMP)
	_fill(0.13, Color(0.50, 0.76, 1.0))
	for sx in [-1.0, 1.0]:
		k.ball_light(Vector3(AXIS + EYES_X * float(sx), EYES_Y, 76.0), 13.0, CYAN.lerp(Color(0.7, 0.95, 1.0), 0.2), 34.0, G.EYE)
	_pose(_spot(AXIS + 1.0, 706.0), TALL_M, 0.0, STAND.merged({"nod": -15.0}, true))

# 한 곳만 비추는 등. cone 은 고르게 밝은 안쪽 각과 빛이 끝나는 바깥 각이다
func _spotlight(from: Vector3, to: Vector3, wide: float, e: float, col: Color, cone: Vector2) -> void:
	var d: Vector3 = (to - from).normalized()
	var u: Vector3 = Vector3.UP.cross(d).normalized()
	k.rect_light(from, u * wide, d.cross(u).normalized() * wide, d, col, e * from.distance_squared_to(to) / (4.0 * wide * wide), cone.x, cone.y, G.LAMP)

const EYES_X: float = 43.0
const EYES_Y: float = 294.0

func _dark_hall() -> void:
	k.block(Vector3(-5000.0, land, -2600.0), Vector3(6500.0, land + 20.0, 1298.0), Kit.M.TILE, {"tint": Color(0.034, 0.039, 0.048), "b": Vector4(72.0, 72.0, 0.0, -0.62), "r": 0.0, "takes": true, "seed": 17})
	k.block(Vector3(-5000.0, -1600.0, -1300.0), Vector3(6500.0, land + 2.0, -1280.0), Kit.M.PLAIN, {"tint": COLD * 0.20, "r": 0.0})
	var d: RandomNumberGenerator = st.dice(Vector3(7.0, 5.0, 2.0))
	for row in [[-900.0, -300.0], [-294.0, 170.0], [176.0, land]]:
		var x: float = -4200.0 + d.randf_range(0.0, 200.0)
		while x < 5600.0:
			var w: float = d.randf_range(260.0, 480.0)
			k.block(Vector3(x, float(row[0]), -1280.0), Vector3(x + w - 7.0, float(row[1]) - 6.0, -1270.0), Kit.M.PAINT, {"tint": COLD * d.randf_range(0.26, 0.38), "wear": 0.3, "r": 1.6, "seed": d.randi() % 90, "takes": true})
			x += w

# 한 가닥. 점들을 잇는다
func _strand(pts: PackedVector3Array, r: float, tint: Color, lit: float) -> void:
	var mat: int = Kit.M.LAMP if lit > 0.0 else Kit.M.PLAIN
	var o: Dictionary = {"tint": tint, "b": Vector4(lit, 0.0, 0.0, 0.0) if lit > 0.0 else Vector4(0.0, 0.8, 0.0, 0.0)}
	for i in pts.size() - 1:
		k.bar(Kit.S.CYL, pts[i], pts[i + 1], r, r, mat, o)

func _strands() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(9.0, 2.0, 6.0))
	var n: int = 380
	var keep: int = k.kind
	for i in n:
		var a: float = lerpf(-1.86, 1.86, (float(i) + d.randf_range(0.0, 1.0)) / float(n))
		var way: float = -1.0 if a < 0.0 else 1.0
		var off: float = d.randf_range(-5.0, 3.5)
		var pts := PackedVector3Array()
		# 천장에서 정수리로. 멀리서 온 가닥일수록 완만하게 휘어 들고, 두건에 닿을 때는 겉면의 기울기를 따른다
		var far_: float = 190.0 + 980.0 * pow(d.randf(), 1.4)
		var from := Vector3(AXIS + sin(a) * far_ * d.randf_range(0.8, 1.2), -210.0, cos(a) * far_ * 0.55 - 120.0)
		var crown: Vector3 = _hood(a, CROWN, off, way)
		var lead: Vector3 = crown - (_hood(a, CROWN + 9.0, off, way) - crown).normalized() * lerpf(70.0, 210.0, clampf((far_ - 190.0) / 700.0, 0.0, 1.0))
		var high: Vector3 = from.lerp(Vector3(from.x, crown.y, from.z), 0.42)
		for j in 11:
			var u: float = float(j) / 11.0
			pts.append(from.bezier_interpolate(high, lead, crown, u))
		var y: float = CROWN
		while y < 464.0:
			pts.append(_hood(a + 0.010 * sin(y * 0.021 + float(i)) * minf(absf(a) * 6.0, 1.0), y, off, way))
			y += 13.0 if y > 130.0 and y < 400.0 else 8.0
		# 바닥에 끌린 끝. 저마다 다른 데까지 흘러간다
		var foot: Vector3 = _hood(a, 464.0, off, way)
		var out := Vector3(foot.x - AXIS, 0.0, foot.z * 1.25).normalized()
		var long_: float = d.randf_range(18.0, 190.0)
		pts.append(foot + out * 7.0 + Vector3(0.0, land - 464.0 - 2.4, 0.0))
		pts.append(foot + out * (7.0 + long_ * 0.5) + Vector3(d.randf_range(-9.0, 9.0), land - 464.0 - 1.6, 0.0))
		pts.append(foot + out * (7.0 + long_) + Vector3(d.randf_range(-24.0, 24.0), land - 464.0 - 1.6, 0.0))
		var bright: bool = i % 9 == 4
		if bright:
			k.kind = Kit.LENS
		_strand(pts, d.randf_range(1.15, 1.95) if not bright else 0.9, Color(0.030, 0.100, 0.120) * d.randf_range(0.7, 1.35) if not bright else CYAN, 0.30 if bright else 0.0)
		k.kind = Kit.LENS
		k.put(Kit.S.BALL, pts[pts.size() - 1], Vector3(2.1, 2.1, 2.1), Kit.M.LAMP, {"tint": Color(0.22, 0.82, 1.0), "b": Vector4(d.randf_range(0.45, 1.5), 0.0, 0.0, 0.0)})
		k.kind = keep
		if i % 11 == 5:
			k.ball_light(pts[pts.size() - 1] - Vector3(0.0, 3.0, 0.0), 3.0, CYAN, 34.0, G.LAMP)
	# 두건 속의 어둠
	k.put(Kit.S.BALL, Vector3(AXIS, 282.0, -14.0), Vector3(158.0, 190.0, 92.0), Kit.M.PLAIN, {"tint": Color(0.006, 0.009, 0.012), "b": Vector4(0.0, 1.0, 0.0, 0.6)})

# 끊어진 가닥. 바깥으로 갈수록 짧고 성기다. 끝에서 빛이 샌다
func _torn() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(1.0, 8.0, 3.0))
	var keep: int = k.kind
	for i in 190:
		var side: float = -1.0 if d.randf() < 0.5 else 1.0
		var away: float = 220.0 + 900.0 * pow(d.randf(), 0.8)
		var top := Vector3(AXIS + side * away, -200.0, d.randf_range(-620.0, 260.0))
		var end_: float = lerpf(330.0, 20.0, clampf((away - 220.0) / 760.0, 0.0, 1.0)) * d.randf_range(0.45, 1.12)
		var lean: float = -side * d.randf_range(0.0, 46.0)
		var pts := PackedVector3Array()
		for j in 9:
			var u: float = float(j) / 8.0
			pts.append(top + Vector3(lean * u * u + 5.0 * sin(u * 5.0 + float(i)), (end_ + 200.0) * u, 0.0))
		var bright: bool = i % 8 == 3
		if bright:
			k.kind = Kit.LENS
		_strand(pts, d.randf_range(0.9, 1.7) if not bright else 0.8, Color(0.026, 0.086, 0.104) * d.randf_range(0.6, 1.2) if not bright else CYAN, 0.16 if bright else 0.0)
		k.kind = Kit.LENS
		if d.randf() < 0.7:
			k.put(Kit.S.BALL, pts[8], Vector3(1.9, 1.9, 1.9), Kit.M.LAMP, {"tint": Color(0.22, 0.82, 1.0), "b": Vector4(d.randf_range(0.35, 1.3), 0.0, 0.0, 0.0)})
		k.kind = keep

func _two_eyes() -> void:
	var keep: int = k.kind
	k.kind = Kit.LENS
	for sx in [-1.0, 1.0]:      # 세로로 길고 모서리가 둥글다. 가운데로 갈수록 밝다
		var at_ := Vector3(AXIS + EYES_X * float(sx), EYES_Y, 78.0)
		for e in [[1.0, 0.0, 0.95, 0.0], [0.80, 1.6, 0.85, 0.30], [0.56, 3.0, 1.0, 0.62]]:
			k.put(Kit.S.BALL, at_ + Vector3(0.0, 0.0, float(e[1])), Vector3(15.6, 28.0, 4.0) * float(e[0]), Kit.M.LAMP, {"tint": Color(0.20, 0.76, 1.0).lerp(Color(0.86, 0.98, 1.0), float(e[3])), "b": Vector4(float(e[2]), 0.0, 0.0, 0.0)})
	k.kind = keep

# ── 옛 VEIL. 최종 보스 ────────────────────────────────────
# 결말의 장막과 같은 식으로 지었지만 버려진 지 오래다. 올은 바래고 성기며, 머리가 커서 정수리가 화면 위로 나간다.
# 고개를 기울여 요원을 내려다보고, 한쪽 눈은 꺼져 가고 다른 눈만 보라로 탄다. 빛깔은 눈과 몇 가닥의 끝에만 있다.

const OLD_BIG: float = 1.34
const OLD_ROLL: float = 0.13
const PURPLE := Color(0.55, 0.20, 1.0)
const BONE := Color(0.40, 0.365, 0.33)

func _old_to(v: Vector3) -> Vector3:
	var big_ := Vector3(AXIS + (v.x - AXIS) * OLD_BIG, 464.0 + (v.y - 464.0) * OLD_BIG, v.z * OLD_BIG)
	var hinge := Vector3(AXIS, -92.0, 0.0)
	return hinge + Basis(Vector3(0.0, 0.0, 1.0), OLD_ROLL) * (big_ - hinge)

func _the_old() -> void:
	land = eye.y + 36.0
	_as("near", _dark_hall)
	_as("near", _old_strands)
	_as("near", _old_rags)
	_as("eyes", _old_eyes)
	# 뒤 위에서 오는 흰 빛이 바랜 올의 결을 세우고, 보라는 눈에서만 나온다
	_spotlight(Vector3(1700.0, -1300.0, -800.0), Vector3(AXIS + 140.0, 150.0, 0.0), 170.0, 7.0, Color(0.86, 0.90, 1.0), Vector2(9.0, 18.0))
	_spotlight(Vector3(-260.0, -1300.0, -800.0), Vector3(AXIS - 160.0, 150.0, 0.0), 170.0, 4.6, Color(0.80, 0.84, 1.0), Vector2(9.0, 18.0))
	_spotlight(Vector3(300.0, -900.0, 1200.0), Vector3(AXIS, 160.0, 90.0), 150.0, 1.5, Color(0.90, 0.90, 0.96), Vector2(8.0, 18.0))
	_fill(0.10, Color(0.66, 0.66, 0.86))
	for sx in [-1.0, 1.0]:
		k.ball_light(_old_to(Vector3(AXIS + EYES_X * float(sx), EYES_Y, 92.0)), 15.0, PURPLE, 44.0 if sx < 0.0 else 3.0, G.EYE)
	_pose(_spot(AXIS - 150.0, 706.0), TALL_M, 0.25, STAND.merged({"nod": -20.0}, true))

func _old_strands() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(4.0, 7.0, 1.0))
	var n: int = 1150
	var keep: int = k.kind
	for i in n:
		var a: float = lerpf(-1.9, 1.9, (float(i) + d.randf_range(0.0, 1.0)) / float(n))
		# 올이 뭉텅이로 빠진 자리. 그 틈으로 속의 어둠이 보인다
		if sin(a * 13.0 + 1.3) * sin(a * 5.3 + 0.4) > 0.62:
			continue
		var way: float = -1.0 if a < 0.0 else 1.0
		var off: float = d.randf_range(-9.0, 6.0)
		var pts := PackedVector3Array()
		var top: Vector3 = _old_to(_hood(a, CROWN, off, way))
		var from := Vector3(AXIS + sin(a) * d.randf_range(60.0, 420.0), -620.0, cos(a) * 120.0 - 100.0)
		for j in 5:
			pts.append(from.lerp(top, float(j) / 5.0))
		var y: float = CROWN
		# 가닥마다 다른 데서 끊긴다. 절반은 두건의 끝단까지도 못 간다
		var stop: float = 470.0 if d.randf() < 0.52 else d.randf_range(300.0, 460.0)
		while y < minf(stop, 464.0):
			pts.append(_old_to(_hood(a + 0.022 * sin(y * 0.024 + float(i) * 1.7) * minf(absf(a) * 6.0, 1.0), y, off + 3.0 * sin(y * 0.05 + float(i)), way)))
			y += 13.0 if y > 130.0 and y < 400.0 else 8.0
		var tail: Vector3 = pts[pts.size() - 1]
		if stop >= 470.0:
			var out := Vector3(tail.x - AXIS, 0.0, tail.z * 1.3).normalized()
			var far_: float = 24.0 + 430.0 * pow(d.randf(), 2.6)
			var low: float = land - 1.2
			var way_: float = atan2(out.z, out.x)
			var at_ := Vector3(tail.x, minf(tail.y + 8.0, low), tail.z) + out * 5.0
			var bend: float = d.randf_range(-0.16, 0.16)
			for j in 9:
				pts.append(at_)
				way_ += bend + d.randf_range(-0.16, 0.16)
				at_ = Vector3(at_.x, lerpf(at_.y, low, 0.7), at_.z) + Vector3(cos(way_), 0.0, sin(way_)) * far_ / 9.0
		else:
			var sway: float = d.randf_range(-9.0, 9.0)
			var more: float = d.randf_range(14.0, 80.0)
			for j in range(1, 5):
				var u: float = float(j) / 4.0
				pts.append(tail + Vector3(sway * u * u, more * u, 6.0 * u))
		_strand(pts, d.randf_range(0.65, 1.45), BONE * d.randf_range(0.22, 1.05), 0.0)
		if i % 29 == 6:
			k.kind = Kit.LENS
			k.put(Kit.S.BALL, pts[pts.size() - 1], Vector3(2.4, 2.4, 2.4), Kit.M.LAMP, {"tint": PURPLE, "b": Vector4(d.randf_range(0.5, 1.6), 0.0, 0.0, 0.0)})
			k.kind = keep
	k.put(Kit.S.BALL, _old_to(Vector3(AXIS, 282.0, -20.0)), Vector3(158.0, 190.0, 92.0) * OLD_BIG, Kit.M.PLAIN, {"tint": Color(0.005, 0.004, 0.007), "b": Vector4(0.0, 1.0, 0.0, 0.6)})
	# 얼굴 앞으로 흘러내린 몇 가닥
	for i in 46:
		var u: float = d.randf_range(-0.96, 0.96)
		if absf(u + 0.40) < 0.20 and d.randf() < 0.8:      # 타고 있는 눈은 가리지 않는다
			continue
		var hang := PackedVector3Array()
		var y0: float = FACE_Y - FACE.y * sqrt(1.0 - u * u) - 4.0
		var y1: float = y0 + 34.0 + 190.0 * pow(d.randf(), 1.8)
		for j in 7:
			var t: float = float(j) / 6.0
			hang.append(_old_to(Vector3(AXIS + (u * FACE.x) + 6.0 * sin(t * 4.0 + float(i)), lerpf(y0, y1, t), 116.0 + 16.0 * sin(t * PI))))
		_strand(hang, d.randf_range(0.6, 1.2), BONE * d.randf_range(0.3, 0.9), 0.0)

# 천장에 늘어진 해진 다발. 가운데로 갈수록 길어서 온 방이 이 몸의 일부로 보인다
func _old_rags() -> void:
	var d: RandomNumberGenerator = st.dice(Vector3(6.0, 1.0, 8.0))
	var keep: int = k.kind
	for i in 620:
		var side: float = -1.0 if d.randf() < 0.5 else 1.0
		var away: float = 300.0 + 900.0 * pow(d.randf(), 0.8)
		var knot: float = floorf(away / 74.0) * 74.0 + 30.0
		away = lerpf(away, knot, 0.62)
		var top := Vector3(AXIS + side * away, -240.0, d.randf_range(-560.0, 180.0))
		var end_: float = lerpf(360.0, 40.0, clampf((away - 300.0) / 800.0, 0.0, 1.0)) * d.randf_range(0.35, 1.1)
		var pts := PackedVector3Array()
		for j in 9:
			var u: float = float(j) / 8.0
			pts.append(top + Vector3(-side * 40.0 * u * u + 7.0 * sin(u * 5.0 + float(i)), (end_ + 240.0) * u, 0.0))
		_strand(pts, d.randf_range(0.6, 1.4), BONE * d.randf_range(0.18, 0.70), 0.0)
		if i % 41 == 3:
			k.kind = Kit.LENS
			k.put(Kit.S.BALL, pts[8], Vector3(2.0, 2.0, 2.0), Kit.M.LAMP, {"tint": PURPLE, "b": Vector4(d.randf_range(0.4, 1.2), 0.0, 0.0, 0.0)})
			k.kind = keep

func _old_eyes() -> void:
	var keep: int = k.kind
	for sx in [-1.0, 1.0]:
		var live: float = 1.0 if sx < 0.0 else 0.20
		k.kind = Kit.LENS
		var at_ := Vector3(AXIS + EYES_X * float(sx), EYES_Y, 84.0)
		# 꺼져 가는 눈은 아래쪽만 가늘게 남는다
		var tall: float = 27.0 if sx < 0.0 else 11.0
		at_.y += 27.0 - tall
		for e in [[1.0, 0.0, 0.70, 0.0], [0.90, 0.7, 0.75, 0.10], [0.79, 1.3, 0.80, 0.22], [0.67, 1.9, 0.86, 0.36], [0.54, 2.5, 0.92, 0.50], [0.40, 3.0, 1.0, 0.62]]:
			k.put(Kit.S.BALL, _old_to(at_ + Vector3(0.0, 0.0, float(e[1]))), Vector3(13.6, tall, 4.0) * float(e[0]) * OLD_BIG, Kit.M.LAMP,
				{"tint": PURPLE.lerp(Color(0.94, 0.84, 1.0), float(e[3])), "b": Vector4(float(e[2]) * live, 0.0, 0.0, 0.0), "quat": Quaternion(Vector3(0.0, 0.0, 1.0), OLD_ROLL)})
		k.kind = keep
	k.kind = keep

# ── SENTINEL. 막 3의 보스 ─────────────────────────────────
# 몸은 Hulk.gd 가 짓는다. 게임에서 움직이는 조각(Devices.gd)과 같은 몸이다.

const Hulk: GDScript = preload("res://tools/bake/Hulk.gd")

func _hulk_page() -> void:
	land = eye.y + 60.0
	_as("near", _dark_hall)
	var h: RefCounted = Hulk.new(k)
	h.org = Vector3(760.0, land, 0.0)
	h.turn = Basis(Vector3.UP, deg_to_rad(17.0))
	h.big = 1.60
	_as("near", func() -> void:
		h.body()
		h.skirt()
		h.head()
		h.shoulder(1.0)
		h.shoulder(-1.0)
		h.arm(Vector3(-8.0, -160.0, 70.0), Vector3(-56.0, -112.0, 90.0), Vector3(-98.0, -32.0, 88.0))
		h.arm(Vector3(-8.0, -168.0, -70.0), Vector3(-52.0, -222.0, -90.0), Vector3(-136.0, -248.0, -86.0)))
	# 뒤 위에서 오는 두 빛이 어깨와 망치의 가장자리를 세운다. 앞은 일부러 어둡게 두어 덩어리로 보이게 한다
	_spotlight(Vector3(1900.0, -1200.0, -900.0), Vector3(800.0, 200.0, 0.0), 200.0, 15.0, Color(0.66, 0.80, 1.0), Vector2(10.0, 20.0))
	_spotlight(Vector3(-500.0, -1200.0, -800.0), Vector3(680.0, 200.0, 0.0), 200.0, 11.0, Color(0.62, 0.78, 1.0), Vector2(10.0, 20.0))
	_spotlight(Vector3(260.0, -1000.0, 1200.0), Vector3(720.0, 180.0, 60.0), 200.0, 2.6, Color(0.90, 0.94, 1.0), Vector2(9.0, 20.0))
	_fill(0.13, Color(0.62, 0.72, 0.95))
	k.ball_light(h._to(Vector3(8.0, -30.0, 0.0)), 14.0, Hulk.HOT, 70.0, G.EYE)
	k.ball_light(h._to(Vector3(8.0, -100.0, 48.0)), 6.0, Hulk.HOT, 14.0, G.EYE)
	k.ball_light(h._to(Vector3(-98.0, -126.0, 14.0)), 4.0, Hulk.RED, 26.0, G.EYE)
	_pose(_spot(292.0, 706.0), TALL_M, 1.15, STAND.merged({"nod": -14.0}, true))
