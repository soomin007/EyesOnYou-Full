extends RefCounted

# 타이틀 화면의 3D 장면. tools/bake/title.py 가 TitleBake.gd 로 굽는다. 예전 그림(scripts/ui/TitleArt.gd)과 같은 구도다.
#
# 콘크리트 벽 하나(z 0)를 카메라가 세 자리에서 본다. 자리마다 눈이 하나씩 있어 그 자리에서 보면 진짜 원근이다.
#   HOME   제목과 메뉴. 벽의 오른쪽 끝 너머로 저장고 단지가 내려다보이고, 옥상 끝에 요원이 서 있다
#   MENU   메뉴를 적는 조용한 벽. 문 바로 위이고, 위 가운데에 VEIL 의 눈이, 오른쪽에 요원의 그림자가 있다
#   DOORS  모드를 고르는 두 문. 벽의 아래쪽이고 땅이 보인다
# 좌표는 방과 같다. x 는 오른쪽, y 는 아래, z 는 보는 쪽이 + 이고 눈은 벽에서 1300 떨어져 있다.
# 벽과 옥상과 요원은 1m 가 116 이고(문이 2.1m), 저장고 단지는 방처럼 1m 가 32 다. 단지는 90m 앞에 있는 셈이다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Tracer: GDScript = preload("res://tools/bake/TitleTracer.gd")

# 빛 묶음
enum G { LAMP = 1, SKY = 2, MOON = 4, YARD = 8, GLOW = 16, SWEEP = 32, EYE = 64, EYE2 = 128, DOOR0 = 256, DOOR1 = 512, IN0 = 1024, IN1 = 2048, MENU = 4096, RIM = 8192, TREE = 16384, TORCH = 32768, BEAM = 65536, LEVEL = 131072 }

const HOME := Vector2(640.0, 430.0)          # 자리마다 눈의 자리. HOME 의 눈높이는 요원의 어깨쯤이라 지평선이 그 뒤로 지나간다
const DOORS := Vector2(-780.0, 706.0)        # 길에 선 사람의 눈높이
const DOOR_X: Array[float] = [-1010.0, -550.0]
const DOOR_TOP: float = 652.0
const STREET: float = 896.0
const EDGE: float = 480.0                     # 벽의 오른쪽 끝
const DEEP: float = 351.0                     # 벽의 두께
const EYES: Array[Vector3] = [Vector3(99.0, 220.4, 0.0), Vector3(321.4, 220.4, 0.0), Vector3(-780.0, 668.0, 26.0), Vector3(-780.0, -238.0, 9.0)]      # 제목의 두 O, 문 사이, 메뉴 위의 눈
const EYE_R: float = 21.4

const SODIUM := Color(1.0, 0.46, 0.13)
const WARM := Color(1.0, 0.66, 0.36)
const COOL := Color(0.62, 0.80, 1.0)
const MOON := Color(0.52, 0.76, 1.0)
const VEIL := Color(0.14, 0.72, 1.0)
const RIVAL := Color(0.52, 0.18, 1.0)

const DARK := Color(0.052, 0.058, 0.062)
const CONC := Color(0.215, 0.212, 0.202)

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var s: RefCounted = null
var layers: Dictionary = {}                  # 이름 → 도형 번호들. 그림마다 첫 광선이 볼 것을 고른다
var eye: Vector2 = HOME                      # at 이 재는 눈
var open: int = -1                           # 열어 둘 문. TitleBake 가 짓기 전에 정한다
var shade: int = 0                           # 난이도를 고르는 벽에 그림자로 설 요원의 자세. 1 총 없이 편하게, 2 총구를 내리고, 3 겨누고 선다. 윤곽만 쓴다
var turned: int = 0                          # 그때 몸이 오른쪽으로 돌아선 각도
var menu: int = 0                            # 1 이면 요원이 메뉴 벽 앞, 우리 눈길에서 벗어난 데에 선다. 벽에 지는 그림자만 쓴다

func build(kit: RefCounted) -> void:
	k = kit
	if menu == 1:
		feet = Vector3(-392.0, 262.0, 1000.0)
		body_mid = feet + Vector3(0.0, -100.0, 0.0)
		look = 34.0
		head_turn = 20.0
	if shade > 0:
		look = -float(turned)
		head_turn = [0.0, 8.0, -6.0, 0.0][shade]
		body_half = Vector3(92.0, 112.0, 92.0)
		body_mid = feet + Vector3(0.0, -104.0, 0.0)
	p = Parts.new(kit)
	st = Street.new(kit)
	s = Night.new(kit, 600.0 + HOME.y - Kit.REST.y)      # 먼 풍경의 자리를 HOME 의 눈높이에 맞춘다
	_as("sky", _sky)
	_as("yard", _yard)
	_as("tank", _tank)
	_as("wall", _wall)
	_as("wall", _pipes)
	_as("lamp", _lamp)
	_as("eyes", _eyes)
	_as("doors", _doors)
	_as("street", _street)
	_as("menu", _menu_wall)
	_as("roof", _roof)
	_as("agent", _agent)
	_lights()

func _as(name_: String, what: Callable) -> void:
	var from: int = k._p.size()
	what.call()
	var ids: PackedInt32Array = layers.get(name_, PackedInt32Array())
	for i in range(from, k._p.size()):
		ids.append(i)
	layers[name_] = ids

# HOME 에서 화면의 (x, y) 에 보이는, 깊이 z 의 점
func at(x: float, y: float, z: float) -> Vector3:
	var f: float = (Kit.EYE_D - z) / Kit.EYE_D
	return Vector3(eye.x + (x - eye.x) * f, eye.y + (y - eye.y) * f, z)

# ── 벽 ────────────────────────────────────────────────────

func _wall() -> void:
	var gaps: Array = []
	for x in DOOR_X:
		gaps.append(Rect2(x - 66.0, DOOR_TOP - 4.0, 132.0, STREET - DOOR_TOP + 4.0))
	st.wall_with(-2300.0, EDGE, -1000.0, STREET + 30.0, 0.0, Kit.M.CONCRETE, {"tint": CONC, "b": Vector4(232.0, 116.0, 0.62, 0.42), "wear": 0.7, "r": 1.6, "seed": 41, "takes": true}, gaps, DEEP)
	# 세월의 자국. 이음매에서 흘러내린 물때와 실금이다. 메뉴가 놓이는 데(y 300~600)에는 두지 않는다
	for e in [[30.0, 40.0, 26.0, 60.0], [400.0, 20.0, 18.0, 90.0], [-300.0, 380.0, 40.0, 120.0], [-900.0, 420.0, 30.0, 90.0], [-1300.0, 460.0, 44.0, 110.0], [-120.0, -520.0, 40.0, 130.0], [-700.0, -760.0, 34.0, 100.0]]:
		k.mark(Kit.K.RUN, Vector3(e[0], e[1], 0.0), Vector2(e[2], e[3]), Kit.F.WALL, Color(0.055, 0.052, 0.046), 0.55, Vector4(9.0, 0.0, 0.0, 0.0))
	for e in [[388.0, 150.0, 70.0, 60.0, 0.4], [-420.0, 620.0, 90.0, 70.0, 0.2], [-1180.0, 560.0, 70.0, 50.0, 0.7]]:
		k.mark(Kit.K.CRACK, Vector3(e[0], e[1], 0.0), Vector2(e[2], e[3]), Kit.F.WALL, Color(0.04, 0.04, 0.04), 0.8, Vector4(float(e[4]), 0.0, 0.0, 0.0))

# 벽 끝을 타고 내려가는 관 둘. 녹슨 물관과 가는 전선관이고, 띠쇠가 벽에 붙들고 있다.
func _pipes() -> void:
	var rust: Dictionary = {"tint": Color(0.150, 0.062, 0.036), "wear": 0.7}
	k.bar(Kit.S.CYL, Vector3(457.0, -1000.0, 11.0), Vector3(457.0, STREET, 11.0), 6.6, 6.6, Kit.M.RUST, rust)
	for y in [-640.0, -388.0, -136.0, 118.0, 372.0, 606.0, 800.0]:
		for d in [-3.2, 3.2]:
			k.put(Kit.S.CYL, Vector3(457.0, y + d, 11.0), Vector3(10.6, 2.4, 10.6), Kit.M.RUST, {"tint": Color(0.120, 0.052, 0.032), "wear": 0.8})
		for i in 6:
			var a: float = TAU * (float(i) + 0.25) / 6.0
			k.put(Kit.S.BOX, Vector3(457.0 + cos(a) * 8.6, y, 11.0 + sin(a) * 8.6), Vector3(1.3, 7.2, 1.3), Kit.M.RUST, {"tint": Color(0.105, 0.050, 0.034)})
	k.bar(Kit.S.CYL, Vector3(438.0, -1000.0, 6.0), Vector3(438.0, STREET, 6.0), 3.7, 3.7, Kit.M.GALV, {"tint": Color(0.170, 0.178, 0.186), "wear": 0.5})
	for y in [-520.0, -210.0, 60.0, 252.0, 522.0, 720.0]:
		k.block(Vector3(425.0, y - 3.4, 0.0), Vector3(472.0, y + 3.4, 2.4), Kit.M.PAINT, {"tint": DARK, "wear": 0.6})
		k.block(Vector3(449.0, y - 3.4, 0.0), Vector3(465.0, y + 3.4, 18.8), Kit.M.PAINT, {"tint": DARK, "wear": 0.6, "r": 2.0})
		k.block(Vector3(433.4, y - 3.4, 0.0), Vector3(442.6, y + 3.4, 10.8), Kit.M.PAINT, {"tint": DARK, "wear": 0.6, "r": 1.4})
		for x in [428.5, 469.0]:
			k.put(Kit.S.CYL, Vector3(x, y, 2.8), Vector3(1.8, 1.0, 1.8), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.2, 0.2, 0.2)})

# 간판을 비추는 갓등. 벽에서 1m 남짓 팔을 내밀어 벽 쪽으로 기울인다. at 은 갓의 아래 테 가운데다. 빛은 유리에서 나가고 갓이 위를 막는다.
func sign_lamp(at_: Vector3, r: float, power: float, group: int, col: Color = WARM, shine: float = 9.0) -> void:
	var tilt: float = deg_to_rad(-22.0)
	var q := Quaternion(Vector3.RIGHT, tilt)
	var up: Vector3 = q * Vector3(0.0, -1.0, 0.0)
	var h: float = r * 0.56
	var enamel := Color(0.062, 0.078, 0.076)
	k.put(Kit.S.CONE, at_ + up * h * 0.5, Vector3(r, h * 0.5, r), Kit.M.PAINT, {"quat": q, "tint": enamel, "wear": 0.6, "a": Vector4(r * 0.27, r, 0.8, 0.0), "b": Vector4(0.6, 0.0, 0.0, 1.0)})
	k.put(Kit.S.TUBE, at_ + up * 0.6, Vector3(r + 0.8, 1.0, r + 0.8), Kit.M.PAINT, {"quat": q, "tint": enamel * 0.8, "wear": 0.7, "a": Vector4(1.4, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, at_ + up * (h + 4.0), Vector3(r * 0.27, 6.0, r * 0.27), Kit.M.PAINT, {"quat": q, "tint": enamel * 0.8, "wear": 0.5})
	var neck: Vector3 = at_ + up * (h + 8.0)
	st.run([Vector3(at_.x, at_.y - 128.0, 0.0), Vector3(at_.x, at_.y - 128.0, at_.z * 0.46), Vector3(at_.x, at_.y - 104.0, neck.z), neck + Vector3(0.0, 4.0, 0.0)], 2.7, {"bend": 26.0, "tint": enamel * 0.8})
	p.bolted(Vector3(at_.x, at_.y - 128.0, 2.0), Vector2(12.0, 12.0), 2.0, DARK, Vector2(16.0, 16.0))
	p.conduit(Vector3(at_.x + 5.0, at_.y - 260.0, 3.0), Vector3(at_.x + 5.0, at_.y - 140.0, 3.0), 2.2)
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.BALL, at_ + up * r * 0.06, Vector3(r * 0.36, r * 0.34, r * 0.36), Kit.M.LAMP, {"tint": col.lerp(Color.WHITE, 0.45), "b": Vector4(shine, 0.0, 0.0, 0.0)})
	k.kind = keep
	k.rect_light(at_ - up * 1.0, Vector3(r * 0.34, 0.0, 0.0), q * Vector3(0.0, 0.0, r * 0.34), -up, col, power, 44.0, 87.0, group)

func _lamp() -> void:
	sign_lamp(Vector3(288.4, 80.0, 140.0), 34.0, 350.0, G.LAMP)

# VEIL 의 눈이 앉는 자리. 벽을 파고 두꺼운 쇠테를 두른 렌즈다. 눈동자는 게임이 그린다.
func _socket(c: Vector3, r: float) -> void:
	k.put(Kit.S.TUBE, c + Vector3(0.0, 0.0, 1.0), Vector3(r, 2.0, r), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.052, 0.057, 0.062), "wear": 0.55, "a": Vector4(r * 0.17, 0.0, 0.0, 0.0), "r": 1.2, "b": Vector4(0.3, 0.0, 0.0, 1.0)})
	k.put(Kit.S.TUBE, c + Vector3(0.0, 0.0, 0.8), Vector3(r * 0.86, 2.2, r * 0.86), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.10, 0.105, 0.11), "a": Vector4(r * 0.10, 0.0, 0.0, 0.0), "r": 0.6})
	k.put(Kit.S.CYL, c + Vector3(0.0, 0.0, 0.3), Vector3(r * 0.84, 0.4, r * 0.84), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.010, 0.012, 0.014), "b": Vector4(0.25, 0.0, 0.0, 0.0), "takes": false})
	for i in 6:
		var a: float = TAU * (float(i) + 0.5) / 6.0
		k.put(Kit.S.CYL, c + Vector3(cos(a) * r * 0.915, sin(a) * r * 0.915, 3.1), Vector3(0.9, 0.6, 0.9), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.16, 0.16, 0.16)})

func _eyes() -> void:
	# 글자 O 의 가운데 구멍에 꼭 맞는다. 획의 두께는 O 의 0.176 배다
	_socket(EYES[0], 21.0)
	_socket(EYES[1], 21.0)

# ── 문 두 개 ──────────────────────────────────────────────

func _doors() -> void:
	for i in 2:
		_door(i)
	_hanging_eye()
	# 벽 위를 지나는 관 둘. 굵은 것은 물관, 가는 것은 오른쪽에서만 지나는 전선관이다
	k.bar(Kit.S.CYL, Vector3(-2300.0, 514.0, 22.0), Vector3(-86.0, 514.0, 22.0), 9.0, 9.0, Kit.M.GALV, {"tint": Color(0.125, 0.130, 0.136), "wear": 0.6})
	_into_wall(Vector3(-86.0, 514.0, 22.0), 9.0, Kit.M.GALV, Color(0.125, 0.130, 0.136))
	k.bar(Kit.S.CYL, Vector3(-860.0, 533.0, 16.0), Vector3(-100.0, 533.0, 16.0), 4.5, 4.5, Kit.M.RUST, {"tint": Color(0.150, 0.066, 0.040), "wear": 0.7})
	_into_wall(Vector3(-100.0, 533.0, 16.0), 4.5, Kit.M.RUST, Color(0.150, 0.066, 0.040))
	st.collar(Vector3(-860.0, 533.0, 16.0), 4.5, Vector3.RIGHT, DARK)
	k.block(Vector3(-874.0, 525.0, 0.0), Vector3(-858.0, 541.0, 24.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.6})
	for x in [-1390.0, -1130.0, -890.0, -640.0, -400.0, -180.0]:
		k.block(Vector3(x - 4.0, 503.0, 0.0), Vector3(x + 4.0, 539.0 if x > -860.0 else 526.0, 3.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.6})
		k.put(Kit.S.TUBE, Vector3(x, 514.0, 22.0), Vector3(11.0, 3.6, 11.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": DARK, "a": Vector4(2.0, 0.0, 0.0, 0.0)})
		k.block(Vector3(x - 3.0, 511.0, 0.0), Vector3(x + 3.0, 517.0, 13.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.6})
	for x in [-1262.0, -1004.0, -520.0]:
		st.collar(Vector3(x, 514.0, 22.0), 9.0, Vector3.RIGHT, Color(0.10, 0.105, 0.11), 6)
	# 문 곁의 살림. 드럼통과 나무 상자가 벽에 붙어 있다
	for e in [[-1324.0, 34.0, 17.0, 45.0, 0], [-1287.0, 30.0, 17.0, 45.0, 1], [-236.0, 36.0, 17.0, 45.0, 1]]:
		_drum(float(e[0]), float(e[1]), float(e[2]), float(e[3]), int(e[4]))
	_crate(-1229.0, 40.0, 27.0, 46.0)
	_crate(-300.0, 42.0, 35.0, 60.0)
	_crate(-296.0, 40.0, 23.0, 38.0, 60.0)

# 벽을 따라온 관이 꺾여 벽 속으로 들어가는 자리
func _into_wall(at_: Vector3, r: float, mat: int, tint: Color) -> void:
	k.put(Kit.S.BALL, at_, Vector3(r, r, r) * 1.06, mat, {"tint": tint, "wear": 0.6})
	k.bar(Kit.S.CYL, at_, Vector3(at_.x, at_.y, 0.0), r, r, mat, {"tint": tint, "wear": 0.6})
	st.disc(Vector3(at_.x, at_.y, 1.4), r * 1.7, 1.4, Kit.M.PAINT, {"tint": DARK, "wear": 0.6})

func _drum(x: float, z: float, r: float, h: float, hue: int) -> void:
	var tint: Color = [Color(0.060, 0.086, 0.100), Color(0.115, 0.060, 0.038)][hue]
	k.put(Kit.S.CYL, Vector3(x, STREET - h * 0.5, z), Vector3(r, h * 0.5, r), Kit.M.PAINT, {"tint": tint, "wear": 0.7, "b": Vector4(0.8, 0.0, 0.0, 0.6)})
	for t in [0.02, 0.35, 0.67, 0.98]:
		k.put(Kit.S.TUBE, Vector3(x, STREET - h * float(t) - (1.0 if t < 0.5 else 0.0), z), Vector3(r + 1.3, 1.5, r + 1.3), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.9, "a": Vector4(2.0, 0.0, 0.0, 0.0), "r": 0.8})

func _crate(x: float, z: float, half: float, h: float, up: float = 0.0) -> void:
	var y: float = STREET - up
	var wood: Dictionary = {"tint": Color(0.165, 0.120, 0.078), "b": Vector4(half * 0.5, 0.6, 0.1, 0.5), "wear": 0.6}
	k.block(Vector3(x - half + 2.0, y - h + 2.0, z - half + 4.0), Vector3(x + half - 2.0, y - 1.0, z + half - 6.0), Kit.M.BOARD, wood)
	var rail: Dictionary = {"tint": Color(0.135, 0.098, 0.064), "b": Vector4(0.0, 0.6, 0.1, 0.5), "wear": 0.7}
	for dy in [0.0, h - 6.0]:
		k.block(Vector3(x - half, y - h + dy, z + half - 8.0), Vector3(x + half, y - h + dy + 6.0, z + half - 4.0), Kit.M.BOARD, rail)
	for dx in [0.0, half * 2.0 - 6.0]:
		k.block(Vector3(x - half + dx, y - h + 6.0, z + half - 8.0), Vector3(x - half + dx + 6.0, y - 6.0, z + half - 4.2), Kit.M.BOARD, rail)
	k.bar(Kit.S.BOX, Vector3(x - half + 6.0, y - 7.0, z + half - 6.0), Vector3(x + half - 6.0, y - h + 7.0, z + half - 6.0), 2.6, 1.2, Kit.M.BOARD, rail)

func _door(i: int) -> void:
	var x: float = DOOR_X[i]
	var frame: Dictionary = {"tint": Color(0.150, 0.156, 0.160), "wear": 0.7, "r": 1.4, "b": Vector4(0.7, 0.0, 0.0, 1.0)}
	# 문틀. 벽에 덧댄 두꺼운 강판이고 안쪽으로 꺾여 들어간다
	for sx in [-1.0, 1.0]:
		var a: float = x + 62.0 * float(sx)
		var b: float = x + 86.0 * float(sx)
		k.block(Vector3(minf(a, b), DOOR_TOP - 24.0, 0.0), Vector3(maxf(a, b), STREET, 7.0), Kit.M.PAINT, frame)
		k.block(Vector3(minf(a, a + 4.0 * float(sx)), DOOR_TOP, -60.0), Vector3(maxf(a, a + 4.0 * float(sx)), STREET, 5.0), Kit.M.PAINT, frame)
		for y in [DOOR_TOP - 8.0, DOOR_TOP + 70.0, DOOR_TOP + 150.0, DOOR_TOP + 226.0]:
			k.put(Kit.S.CYL, Vector3(x + 77.0 * float(sx), y, 7.4), Vector3(2.4, 1.0, 2.4), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.2, 0.2, 0.2)})
	k.block(Vector3(x - 62.0, DOOR_TOP - 24.0, 0.0), Vector3(x + 62.0, DOOR_TOP, 7.0), Kit.M.PAINT, frame)
	k.block(Vector3(x - 62.0, DOOR_TOP - 4.0, -60.0), Vector3(x + 62.0, DOOR_TOP, 5.0), Kit.M.PAINT, frame)
	k.block(Vector3(x - 66.0, STREET - 3.0, -DEEP), Vector3(x + 66.0, STREET + 2.0, 16.0), Kit.M.CONCRETE, {"tint": CONC * 0.8, "b": Vector4(0.0, 0.0, 0.4, 0.5)})
	_awning(x, i)
	if i == open:
		_inside(x, i)
	else:
		k.block(Vector3(x - 66.0, DOOR_TOP - 4.0, -80.0), Vector3(x + 66.0, STREET, -40.0), Kit.M.PLAIN, {"tint": Color(0.01, 0.01, 0.01)})
	if i == 0:
		_twin(x, i == open)
	else:
		_single(x, i == open)

# 문 위의 등. 긴 형광등을 갓이 덮고 있다.
func _awning(x: float, i: int) -> void:
	var y: float = DOOR_TOP - 54.0
	var tint := Color(0.060, 0.066, 0.070)
	k.block(Vector3(x - 42.0, y - 14.0, 0.0), Vector3(x + 42.0, y - 2.0, 5.0), Kit.M.PAINT, {"tint": tint, "wear": 0.6})
	k.put(Kit.S.BOX, Vector3(x, y - 6.0, 18.0), Vector3(42.0, 1.2, 17.0), Kit.M.PAINT, {"rot": Vector3(14.0, 0.0, 0.0), "tint": tint, "wear": 0.6})
	for sx in [-1.0, 1.0]:
		k.block(Vector3(x + 41.0 * float(sx) - 1.0, y - 8.0, 2.0), Vector3(x + 41.0 * float(sx) + 1.0, y + 3.0, 32.0), Kit.M.PAINT, {"tint": tint, "wear": 0.6})
	p.conduit(Vector3(x, 523.0, 4.0), Vector3(x, y - 14.0, 4.0), 2.2)
	var group: int = [G.DOOR0, G.DOOR1][i]
	var col: Color = [WARM, COOL][i]
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.CYL, Vector3(x, y + 1.0, 19.0), Vector3(3.6, 35.0, 3.6), Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.42, 0.42, 0.40), "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": false})
	k.kind = keep
	k.rect_light(Vector3(x, y + 5.0, 19.0), Vector3(34.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.0), Vector3(0.0, 1.0, 0.0), col, 430.0, 40.0, 88.0, group)

# 왼쪽 문. 두 짝의 철문이고 밑에 빗금을 칠한 발막이판이 있다.
func _twin(x: float, wide: bool) -> void:
	var tint := Color(0.170, 0.165, 0.152)
	for sx in [-1.0, 1.0]:
		var from: int = k._p.size()
		var a: float = minf(0.8 * float(sx), 60.8 * float(sx))
		var lo := Vector3(x + a, DOOR_TOP + 1.0, -26.0)
		var hi := Vector3(x + a + 60.0, STREET - 5.0, -18.0)
		k.block(lo, hi, Kit.M.PAINT, {"tint": tint, "wear": 0.55, "r": 1.0, "b": Vector4(0.8, 0.0, 0.0, 1.0), "takes": true})
		# 두 단으로 눌러 만든 판
		for e in [[18.0, 118.0], [134.0, 196.0]]:
			k.block(Vector3(lo.x + 9.0, lo.y + float(e[0]), -18.0), Vector3(hi.x - 9.0, lo.y + float(e[1]), -16.2), Kit.M.PAINT, {"tint": tint * 0.92, "wear": 0.5, "r": 1.6})
			for n in 5:
				var y: float = lerpf(lo.y + float(e[0]) + 7.0, lo.y + float(e[1]) - 7.0, float(n) / 4.0)
				k.block(Vector3(lo.x + 13.0, y - 1.4, -16.2), Vector3(hi.x - 13.0, y + 1.4, -14.6), Kit.M.PAINT, {"tint": tint * 0.85, "wear": 0.5, "r": 1.0})
		var hx: float = x + 11.0 * float(sx)
		for y in [DOOR_TOP + 106.0, DOOR_TOP + 144.0]:
			k.put(Kit.S.CYL, Vector3(hx, y, -11.0), Vector3(2.0, 6.0, 2.0), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.32, 0.31, 0.30)})
		k.put(Kit.S.CYL, Vector3(hx, DOOR_TOP + 125.0, -5.0), Vector3(2.4, 24.0, 2.4), Kit.M.STEEL, {"tint": Color(0.36, 0.35, 0.33)})
		k.block(Vector3(lo.x + 2.0, STREET - 30.0, -18.0), Vector3(hi.x - 2.0, STREET - 8.0, -15.4), Kit.M.PLAIN, {"tint": Color(0.30, 0.21, 0.06), "takes": true, "b": Vector4(0.2, 0.0, 0.0, 0.0)})
		if wide:
			_swing(from, Vector3(x + 61.0 * float(sx), 0.0, -22.0), deg_to_rad(104.0 * float(sx)))
	if not wide:
		k.mark(Kit.K.HAZARD, Vector3(x, STREET - 19.0, -15.4), Vector2(58.0, 11.0), Kit.F.WALL, Color(0.36, 0.25, 0.06), 0.95, Vector4(11.0, 0.35, 0.0, 0.0))

# 오른쪽 문. 창이 난 한 짝짜리 문이다.
func _single(x: float, wide: bool) -> void:
	var from: int = k._p.size()
	var tint := Color(0.128, 0.150, 0.164)
	var o: Dictionary = {"tint": tint, "wear": 0.5, "r": 1.0, "b": Vector4(0.8, 0.0, 0.0, 1.0), "takes": true}
	var y0: float = DOOR_TOP + 1.0
	var y1: float = STREET - 5.0
	var w0: float = y0 + 40.0
	var w1: float = y0 + 134.0
	k.block(Vector3(x - 60.0, y0, -26.0), Vector3(x + 60.0, w0, -18.0), Kit.M.PAINT, o)
	k.block(Vector3(x - 60.0, w1, -26.0), Vector3(x + 60.0, y1, -18.0), Kit.M.PAINT, o)
	for sx in [-1.0, 1.0]:
		k.block(Vector3(x + (43.0 if sx > 0.0 else -60.0), w0, -26.0), Vector3(x + (60.0 if sx > 0.0 else -43.0), w1, -18.0), Kit.M.PAINT, o)
	k.block(Vector3(x - 43.0, w0, -24.0), Vector3(x + 43.0, w1, -22.0), Kit.M.PANE, {"tint": Color(0.05, 0.07, 0.09), "b": Vector4(0.0, 0.0, 0.5, 1.0), "r": 0.1})
	for e in [[x - 45.0, w0 - 2.0, x + 45.0, w0 + 2.0], [x - 45.0, w1 - 2.0, x + 45.0, w1 + 2.0], [x - 45.0, w0, x - 41.0, w1], [x + 41.0, w0, x + 45.0, w1]]:
		k.block(Vector3(e[0], e[1], -19.0), Vector3(e[2], e[3], -15.4), Kit.M.PAINT, {"tint": tint * 0.7, "wear": 0.7, "r": 1.2})
	k.block(Vector3(x - 60.0, y1 - 42.0, -18.0), Vector3(x + 60.0, y1 - 1.0, -16.4), Kit.M.STEEL, {"tint": Color(0.150, 0.155, 0.160)})
	# 미는 막대
	for dx in [-46.0, 46.0]:
		k.block(Vector3(x + dx - 4.0, y0 + 152.0, -18.0), Vector3(x + dx + 4.0, y0 + 168.0, -7.0), Kit.M.PAINT, {"tint": DARK, "wear": 0.7, "r": 1.6})
	k.put(Kit.S.CYL, Vector3(x, y0 + 160.0, -7.0), Vector3(3.0, 46.0, 3.0), Kit.M.STEEL, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.36, 0.37, 0.38)})
	if wide:
		_swing(from, Vector3(x + 61.0, 0.0, -22.0), deg_to_rad(104.0))

# from 뒤에 지은 것을 세로축 c 둘레로 돌린다. 문이 안쪽으로 열린다.
func _swing(from: int, c: Vector3, a: float) -> void:
	var q := Quaternion(Vector3(0.0, 1.0, 0.0), a)
	for i in range(from, k._p.size()):
		var e: Dictionary = k._p[i]
		var v: Vector3 = (e["at"] as Vector3) - Vector3(c.x, 0.0, c.z)
		e["at"] = q * v + Vector3(c.x, 0.0, c.z)
		e["q"] = q * (e["q"] as Quaternion)

# 열린 문 안쪽. 환한 복도이고, 등은 천장에 붙어 있어 문턱 밖까지 빛이 쏟아진다.
func _inside(x: float, i: int) -> void:
	var pale: Dictionary = {"tint": Color(0.36, 0.34, 0.30), "b": Vector4(140.0, 116.0, 0.4, 0.3)}
	k.block(Vector3(x - 90.0, DOOR_TOP - 40.0, -DEEP - 260.0), Vector3(x + 90.0, STREET + 4.0, -DEEP - 240.0), Kit.M.CONCRETE, pale)
	k.block(Vector3(x - 100.0, DOOR_TOP - 40.0, -DEEP - 260.0), Vector3(x - 66.0, STREET + 4.0, -DEEP), Kit.M.CONCRETE, pale)
	k.block(Vector3(x + 66.0, DOOR_TOP - 40.0, -DEEP - 260.0), Vector3(x + 100.0, STREET + 4.0, -DEEP), Kit.M.CONCRETE, pale)
	k.block(Vector3(x - 100.0, DOOR_TOP - 60.0, -DEEP - 260.0), Vector3(x + 100.0, DOOR_TOP - 4.0, -DEEP), Kit.M.CONCRETE, pale)
	k.block(Vector3(x - 100.0, STREET - 2.0, -DEEP - 260.0), Vector3(x + 100.0, STREET + 6.0, -DEEP), Kit.M.FLOOR, {"tint": Color(0.20, 0.19, 0.18)})
	var group: int = [G.IN0, G.IN1][i]
	var col: Color = [WARM, COOL][i]
	for z in [-130.0, -330.0, -520.0]:
		var keep: int = k.kind
		k.kind = Kit.LENS
		k.put(Kit.S.BOX, Vector3(x, DOOR_TOP + 1.0, z), Vector3(30.0, 1.0, 8.0), Kit.M.LAMP, {"tint": col.lerp(Color.WHITE, 0.4), "b": Vector4(9.0, 0.0, 0.0, 0.0)})
		k.kind = keep
		k.rect_light(Vector3(x, DOOR_TOP + 3.0, z), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 8.0), Vector3(0.0, 1.0, 0.0), col, 15.0, 60.0, 89.0, group)
	# 복도 끝에서 길 쪽으로 쏟아지는 빛
	k.rect_light(Vector3(x, (DOOR_TOP + STREET) * 0.5 - 20.0, -300.0), Vector3(50.0, 0.0, 0.0), Vector3(0.0, 90.0, 0.0), Vector3(0.0, 0.16, 1.0), col, 24.0, 24.0, 52.0, group)

# 문 사이에 매달린 VEIL 의 눈. 물관에서 봉으로 내려온 감시 카메라다.
func _hanging_eye() -> void:
	var c: Vector3 = EYES[2]
	var shell: Dictionary = {"tint": Color(0.105, 0.112, 0.118), "wear": 0.5, "b": Vector4(0.4, 0.0, 0.0, 1.0)}
	k.put(Kit.S.TUBE, Vector3(c.x, 514.0, 22.0), Vector3(12.0, 7.0, 12.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": DARK, "a": Vector4(3.0, 0.0, 0.0, 0.0)})
	k.bar(Kit.S.CYL, Vector3(c.x, 524.0, 22.0), Vector3(c.x, c.y - 26.0, 22.0), 3.0, 3.0, Kit.M.PAINT, shell)
	k.put(Kit.S.CYL, Vector3(c.x, c.y - 32.0, 22.0), Vector3(8.0, 5.0, 8.0), Kit.M.PAINT, shell)
	k.put(Kit.S.BALL, c + Vector3(0.0, 0.0, -10.0), Vector3(30.0, 30.0, 16.0), Kit.M.PAINT, shell)
	k.put(Kit.S.CYL, c + Vector3(0.0, 0.0, -4.0), Vector3(29.0, 5.0, 29.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.115, 0.122, 0.128), "wear": 0.5, "r": 2.0})
	_socket(c, 22.6)

func _street() -> void:
	# 벽 밑은 낡은 보도이고, 두 걸음 앞에서 젖은 찻길로 한 단 내려간다
	k.block(Vector3(-2300.0, STREET, 0.0), Vector3(EDGE + 200.0, STREET + 30.0, 124.0), Kit.M.CONCRETE, {"tint": CONC * 0.92, "b": Vector4(174.0, 116.0, 0.5, 0.75), "wear": 0.8, "r": 2.4, "seed": 9, "takes": true})
	k.block(Vector3(-2300.0, STREET + 15.0, 124.0), Vector3(EDGE + 200.0, STREET + 40.0, 1290.0), Kit.M.ASPHALT, {"tint": Color(0.060, 0.061, 0.064), "b": Vector4(0.85, 0.4, 0.40, 0.45), "seed": 23, "takes": true})

# ── 메뉴를 적는 벽 ────────────────────────────────────────

# 글이 얹힐 가운데에는 아무것도 두지 않는다. 눈은 볼트로 박은 쇠판에 앉고 전선관이 위에서 내려온다.
func _menu_wall() -> void:
	var c: Vector3 = EYES[3]
	k.block(Vector3(c.x - 47.0, c.y - 47.0, 0.0), Vector3(c.x + 47.0, c.y + 47.0, 5.0), Kit.M.PAINT, {"tint": Color(0.080, 0.088, 0.094), "wear": 0.7, "r": 5.0})
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			k.put(Kit.S.CYL, Vector3(c.x + 39.0 * float(sx), c.y + 39.0 * float(sy), 5.6), Vector3(3.6, 1.2, 3.6), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.18, 0.18, 0.18)})
	k.put(Kit.S.CYL, Vector3(c.x, c.y, 6.5), Vector3(39.0, 3.0, 39.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.100, 0.108, 0.114), "wear": 0.5, "r": 1.6})
	_socket(c, 35.0)
	k.bar(Kit.S.CYL, Vector3(c.x, -1000.0, 7.0), Vector3(c.x, c.y - 44.0, 7.0), 5.2, 5.2, Kit.M.GALV, {"tint": Color(0.150, 0.158, 0.166), "wear": 0.5})
	st.collar(Vector3(c.x, c.y - 52.0, 7.0), 5.2, Vector3.UP, DARK)
	for y in [-560.0, -420.0]:
		k.block(Vector3(c.x - 16.0, y - 3.0, 0.0), Vector3(c.x + 16.0, y + 3.0, 2.6), Kit.M.PAINT, {"tint": DARK, "wear": 0.6})
	# 왼쪽 끝을 타고 내려가는 관. 화면의 가장자리를 붙들어 준다
	k.bar(Kit.S.CYL, Vector3(-1374.0, -1000.0, 14.0), Vector3(-1374.0, 440.0, 14.0), 9.0, 9.0, Kit.M.RUST, {"tint": Color(0.150, 0.062, 0.036), "wear": 0.7})
	_into_wall(Vector3(-1374.0, 440.0, 14.0), 9.0, Kit.M.RUST, Color(0.150, 0.062, 0.036))
	k.bar(Kit.S.CYL, Vector3(-1350.0, -1000.0, 7.0), Vector3(-1350.0, 452.0, 7.0), 4.4, 4.4, Kit.M.GALV, {"tint": Color(0.170, 0.178, 0.186), "wear": 0.5})
	_into_wall(Vector3(-1350.0, 452.0, 7.0), 4.4, Kit.M.GALV, Color(0.170, 0.178, 0.186))
	for y in [-250.0, 20.0, 290.0]:
		k.block(Vector3(-1392.0, y - 3.6, 0.0), Vector3(-1340.0, y + 3.6, 2.6), Kit.M.PAINT, {"tint": DARK, "wear": 0.6})
		k.block(Vector3(-1384.6, y - 3.6, 0.0), Vector3(-1363.4, y + 3.6, 24.6), Kit.M.PAINT, {"tint": DARK, "wear": 0.6, "r": 2.0})
	for y in [-130.0, 160.0]:
		for d in [-3.6, 3.6]:
			k.put(Kit.S.CYL, Vector3(-1374.0, y + d, 14.0), Vector3(14.0, 2.6, 14.0), Kit.M.RUST, {"tint": Color(0.120, 0.052, 0.032), "wear": 0.8})

# ── 옥상 ──────────────────────────────────────────────────
# 옥상은 우리 눈과 10도쯤 틀어져 앉아 있다. 왼쪽 앞 귀퉁이 C 에서 옆으로 u, 우리 쪽으로 w 를 잰다.

const TOP: float = 565.0
const C := Vector3(824.0, TOP, 225.0)
const EX := Vector3(0.9845, 0.0, 0.1754)
const EZ := Vector3(-0.1754, 0.0, 0.9845)

func on(u: float, y: float, w: float) -> Vector3:
	return C + EX * u + EZ * w + Vector3(0.0, y, 0.0)

func _box(u0: float, u1: float, y0: float, y1: float, w0: float, w1: float, mat: int, o: Dictionary) -> void:
	var e: Dictionary = o.duplicate()
	e["quat"] = Basis(EX, Vector3(0.0, 1.0, 0.0), EZ).get_rotation_quaternion()
	k.put(int(o.get("shape", Kit.S.BOX)), on((u0 + u1) * 0.5, (y0 + y1) * 0.5, (w0 + w1) * 0.5), Vector3(u1 - u0, y1 - y0, w1 - w0) * 0.5, mat, e)

func _roof() -> void:
	var stone: Dictionary = {"tint": CONC * 0.95, "b": Vector4(232.0, 116.0, 0.7, 0.6), "wear": 0.8, "r": 2.0, "seed": 77}
	_box(0.0, 1400.0, 3.0, 900.0, 0.0, 1100.0, Kit.M.CONCRETE, stone)
	_box(14.0, 1400.0, 0.0, 4.0, 14.0, 1100.0, Kit.M.ASPHALT, {"tint": Color(0.058, 0.060, 0.064), "b": Vector4(0.95, 0.35, 0.72, 0.50), "seed": 52, "takes": true})
	# 난간벽. 낮은 콘크리트 턱에 아연 두겁을 씌웠다. 두겁은 석 자마다 이어 붙였다
	_box(0.0, 1400.0, -15.0, 4.0, 0.0, 15.0, Kit.M.CONCRETE, stone)
	_box(0.0, 15.0, -15.0, 4.0, 15.0, 1100.0, Kit.M.CONCRETE, stone)
	var cap: Dictionary = {"tint": Color(0.150, 0.158, 0.166), "wear": 0.7, "r": 0.8, "b": Vector4(0.0, 0.6, 0.0, 0.0)}
	var u: float = -2.5
	for n in 12:
		_box(u + 0.5, u + 104.0, -18.0, -15.0, -2.5, 17.5, Kit.M.GALV, cap)
		_box(u + 99.0, u + 109.0, -18.8, -15.6, -3.0, 18.0, Kit.M.GALV, cap)
		u += 104.5
	var w: float = 17.6
	for n in 10:
		_box(-2.5, 17.5, -18.0, -15.0, w + 0.5, w + 104.0, Kit.M.GALV, cap)
		_box(-3.0, 18.0, -18.8, -15.6, w + 99.0, w + 109.0, Kit.M.GALV, cap)
		w += 104.5
	# 방수지를 턱 밑에서 말아 올린 자리
	k.bar(Kit.S.CYL, on(15.0, -1.0, 16.0), on(1400.0, -1.0, 16.0), 3.0, 3.0, Kit.M.TARP, {"tint": Color(0.05, 0.052, 0.055)})
	_vent()
	_mast()

# 환기 상자. 루버가 난 옆면이 우리를 본다
func _vent() -> void:
	st.roof_unit(1078.0, TOP, 292.0, {"w": 74.0, "h": 34.0, "d": 42.0, "legs": 6.0, "fans": 1, "tint": Color(0.120, 0.126, 0.128)})

# 안테나. 바닥판에 볼트로 박히고 버팀대 둘이 받친다. 가로대에서 전선 한 가닥이 환기 상자로 내려온다
func _mast() -> void:
	var foot := Vector3(1112.0, TOP, 262.0)
	var tint := Color(0.085, 0.090, 0.095)
	p.bolted(foot + Vector3(0.0, -1.2, 0.0), Vector2(9.0, 9.0), 1.0, tint)
	k.block(foot + Vector3(-10.0, -2.4, -10.0), foot + Vector3(10.0, 0.0, 10.0), Kit.M.PAINT, {"tint": tint, "wear": 0.7})
	k.bar(Kit.S.CYL, foot, foot + Vector3(0.0, -182.0, 0.0), 2.3, 2.3, Kit.M.GALV, {"tint": Color(0.150, 0.156, 0.162)})
	for d in [Vector3(-26.0, 0.0, 14.0), Vector3(24.0, 0.0, 16.0)]:
		st.rod(foot + Vector3(0.0, -52.0, 0.0), foot + d, 1.1, tint)
		k.block(foot + d + Vector3(-4.0, -1.4, -4.0), foot + d + Vector3(4.0, 0.0, 4.0), Kit.M.PAINT, {"tint": tint})
	for e in [[-168.0, 30.0, 1.2], [-146.0, 22.0, 1.1], [-124.0, 26.0, 1.1]]:
		st.rod(foot + Vector3(-float(e[1]), float(e[0]), 0.0), foot + Vector3(float(e[1]), float(e[0]), 0.0), float(e[2]), tint)
		for sx in [-1.0, -0.5, 0.5, 1.0]:
			st.rod(foot + Vector3(float(e[1]) * float(sx), float(e[0]) - 4.0, 0.0), foot + Vector3(float(e[1]) * float(sx), float(e[0]) + 4.0, 0.0), 0.8, tint)
	p.sag(foot + Vector3(-2.0, -120.0, 2.0), Vector3(1096.0, TOP - 42.0, 306.0), 16.0, 0.8)
	p.sag(foot + Vector3(30.0, -168.0, 0.0), Vector3(1560.0, TOP - 300.0, -200.0), 60.0, 0.8)

# ── 요원 ──────────────────────────────────────────────────
# 게임 속 요원과 같은 부품(TitleTracer 의 PARTS)을 뼈대에 맞춰 세운다. 부품의 단위는 게임의 1px 이고 키가 56 이다.
# 등을 보이고 서서 왼쪽 앞의 저장고를 본다. 오른손의 소총은 총구를 내려 들었다.

var feet := Vector3(962.3, TOP - 1.0, 262.0)
var size_: float = 3.62
var look: float = 6.0            # 몸이 왼쪽으로 돌아선 각도. 0 이면 곧바로 저 너머를 본다
var head_turn: float = 47.0      # 고개는 몸보다 더 돌아가 바이저의 빛이 옆으로 샌다
var body_mid := Vector3(962.3, TOP - 101.0, 252.0)        # 격자의 가운데와 반 크기(px)
var body_half := Vector3(58.0, 108.0, 56.0)

# 격자에 담은 몸을 놓는 상자
func _body(glow: float = 3.4) -> void:
	k.put(Tracer.BODY, body_mid, body_half, Tracer.SKIN, {"b": Vector4(glow, 0.0, 0.0, 0.0), "takes": false, "seed": 7})

# 부품 하나. at_ 은 부품의 원점(발밑 기준, 게임 단위. x 앞, y 아래, z 오른쪽), lo 와 hi 는 부품이 들어가는 상자, turn 은 부품의 방향이다.
# 부품은 도형으로 놓지 않고 body 에 모았다가 TitleTracer.fill 이 격자 하나에 담는다.
var body: Array = []

func _part(name_: String, at_: Vector3, turn: Basis, lo: Vector3, hi: Vector3, bend: float = 0.0, left: bool = false) -> void:
	var whole: Basis = _yaw(-look)
	# 게임 속 요원은 키가 56px 이라 머리가 커야 읽힌다. 크게 그린 그림에서는 그 비율이 인형으로 보이므로 머리를 줄이고 다리를 늘인다.
	# 늘인 몫은 방향의 아래 축을 나누어 적는다. 거리가 실제보다 짧게 재어지므로 광선이 겉을 지나치지 않는다.
	var of: Basis = whole * turn
	if name_ == "LEG":
		of.y /= LEG_TALL
	body.append([Tracer.PARTS.find(name_), left, bend, size_ * (HEAD_SMALL if name_ == "HEAD" else 1.0), feet + whole * at_ * size_ - body_mid, of, lo, hi])

const HEAD_SMALL: float = 0.82   # 큰 그림에서 머리의 크기
const LEG_TALL: float = 1.13     # 큰 그림에서 다리의 길이

# 부품의 x(앞)가 저 너머(-z)를 보게 세운 뒤 세로축으로 a 도 돌린다. 양수가 오른쪽이다
func _yaw(a: float) -> Basis:
	var r: float = deg_to_rad(a)
	var front := Vector3(sin(r), 0.0, -cos(r))
	return Basis(front, Vector3(0.0, 1.0, 0.0), front.cross(Vector3(0.0, 1.0, 0.0)))

# 앞뒤로 숙이는 각도(양수가 앞으로 넘어감), 옆으로 벌리는 각도(양수가 아래 끝이 오른쪽으로 감), 비트는 각도(양수가 오른쪽을 봄)를 도로 적는다
func _lean(pitch: float, splay: float = 0.0, twist: float = 0.0) -> Basis:
	return Basis(Vector3(0.0, 1.0, 0.0), deg_to_rad(-twist)) * Basis(Vector3(1.0, 0.0, 0.0), deg_to_rad(splay)) * Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(pitch))

# 어깨에서 손목까지 팔을 뻗는다. 팔꿈치는 out 쪽으로 나간다. 돌려주는 것은 [팔의 방향, 굽힌 각도]이다
func _stretch(from: Vector3, to: Vector3, out: Vector3) -> Array:
	var d: Vector3 = to - from
	var down: Vector3 = d.normalized()
	var front: Vector3 = -(out - down * out.dot(down)).normalized()
	return [Basis(front, down, front.cross(down)), -2.0 * acos(clampf(d.length() / 15.2, 0.1, 0.999))]

# 그림자로 설 요원의 두 팔과 총. 몸통이 twist 만큼 돌아 있으면 두 어깨도 함께 돈다
func _shade_arms(hip: Vector3, twist: float) -> void:
	var t: Basis = _lean(0.0, 0.0, twist)
	var gun := Vector3(6.2, -8.6, 3.4) if shade == 2 else Vector3(7.6, -14.0, 3.6)
	var gun_turn: Basis = _lean(34.0, 0.0, -14.0) if shade == 2 else _lean(0.0, 0.0, -5.0)
	for left in [false, true]:
		var side: float = -1.0 if left else 1.0
		var shoulder: Vector3 = hip + t * Vector3(-0.2, -14.2, 5.9 * side)
		var hand: Vector3 = hip + gun + (gun_turn * Vector3(6.8, 0.4, 0.0) if left else Vector3.ZERO)
		var out := Vector3(-0.5, 0.9, 0.7 * side)
		if shade == 1:
			hand = shoulder + (Vector3(1.8, 14.6, -1.2) if left else Vector3(-0.6, 14.7, 1.6))
			out = Vector3(-1.0, 0.0, 0.5 * side)
		var got: Array = _stretch(shoulder, hand, out)
		var arm: Basis = got[0]
		var bend: float = got[1]
		var elbow: Vector3 = shoulder + arm * Vector3(7.8 * sin(bend * 0.5), 7.8 * cos(bend * 0.5), 0.0)
		_part("PAULDRON", shoulder, arm, Vector3(-4.0, -4.2, -4.0), Vector3(4.0, 5.2, 4.4), 0.0, left)
		_part("SLEEVE", elbow, arm, Vector3(-6.0, -11.0, -3.6), Vector3(6.6, 9.4, 3.6), bend, left)
		_part("HAND", hand, arm * _lean(-12.0) if shade == 1 else gun_turn, Vector3(-3.6, -4.4, -3.4), Vector3(4.6, 5.4, 3.4), 0.3 if left or shade == 1 else 0.0, left)
	if shade > 1:
		_part("GUN", hip + gun, gun_turn, Vector3(-9.4, -5.8, -2.0), Vector3(16.6, 6.0, 2.0))

func _agent() -> void:
	_body()
	var hip := Vector3(0.0, -25.8 * LEG_TALL, 0.0)
	# 다리. 어깨너비보다 조금 넓게 서고, 왼쪽 무릎을 조금 풀었다
	for left in [false, true]:
		var side: float = -1.0 if left else 1.0
		var bend: float = 0.26 if left else 0.10
		var splay: float = 6.4 * side
		var thigh: Vector3 = hip + Vector3(-0.2, 0.2, 2.35 * side)
		var leg: Basis = _lean(0.0, splay, 9.0 * side)
		# 엉덩이 관절에서 무릎까지는 부품 좌표로 (-12.4 sin(b/2), -12.4 cos(b/2)) 의 반대다
		var knee: Vector3 = thigh + leg * Vector3(12.4 * sin(bend * 0.5), 12.4 * LEG_TALL * cos(bend * 0.5), 0.0)
		var ankle: Vector3 = knee + leg * Vector3(-11.4 * sin(bend * 0.5), 11.4 * LEG_TALL * cos(bend * 0.5), 0.0)
		_part("LEG", knee, leg, Vector3(-5.0, -16.6, -4.2), Vector3(5.0, 10.5, 4.8), bend, left)
		_part("BOOT", ankle + Vector3(0.0, -2.45 - ankle.y, 0.0), _lean(0.0, 0.0, 17.0 * side), Vector3(-4.2, -7.0, -3.4), Vector3(6.4, 2.6, 3.4), 0.0, left)
	_part("TORSO", hip, _lean(1.0), Vector3(-6.4, -19.6, -6.2), Vector3(6.2, 4.4, 6.2))
	_part("BELT", hip, _lean(0.0), Vector3(-6.2, -6.6, -6.4), Vector3(6.2, 3.8, 6.6))
	_part("PACK", hip + Vector3(-0.35, 0.0, 0.0), _lean(1.0), Vector3(-8.0, -15.6, -5.4), Vector3(-1.6, -4.4, 5.8))
	_part("COWL", hip, _lean(1.0), Vector3(-7.4, -19.4, -7.6), Vector3(7.4, -9.4, 7.6))
	_part("TAIL", hip + Vector3(-4.7, 6.0, -0.4), _lean(-3.0) * Basis(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0)), Vector3(-4.4, -8.0, -2.4), Vector3(4.4, 10.2, 2.4))
	_part("HEAD", hip + Vector3(0.45, -17.0, 0.0), _lean(3.0, 0.0, -head_turn), Vector3(-7.0, -13.0, -5.6), Vector3(6.6, 3.8, 5.6))
	if shade > 0:
		_shade_arms(hip, 22.0 if shade > 1 else 0.0)
		return
	for left in [false, true]:
		var side: float = -1.0 if left else 1.0
		var bend: float = -0.34 if left else -0.52
		var shoulder: Vector3 = hip + Vector3(-0.2, -14.2, 5.9 * side)
		var arm: Basis = _lean(9.0 if left else 13.0, 11.0 * side, -12.0 * side)
		var elbow: Vector3 = shoulder + arm * Vector3(7.8 * sin(bend * 0.5), 7.8 * cos(bend * 0.5), 0.0)      # 부호가 뒤집히면 소매가 어깨 덮개 앞에 따로 붙는다
		_part("PAULDRON", shoulder, arm, Vector3(-4.0, -4.2, -4.0), Vector3(4.0, 5.2, 4.4), 0.0, left)
		_part("SLEEVE", elbow, arm, Vector3(-6.0, -11.0, -3.6), Vector3(6.6, 9.4, 3.6), bend, left)
		var wrist: Vector3 = elbow + arm * Vector3(7.4 * sin(-bend * 0.5), 7.4 * cos(bend * 0.5), 0.0)
		if left:
			_part("HAND", wrist, arm * _lean(-12.0), Vector3(-3.6, -4.4, -3.2), Vector3(4.6, 5.4, 3.2), 0.3, true)
		else:
			# 총구가 앞과 아래를 향한다. 손잡이를 쥔 손목이 총의 원점이다
			_part("HAND", wrist, arm * _lean(grip.x), Vector3(-3.6, -4.4, -3.2), Vector3(4.6, 5.4, 3.4), 0.0)
			_part("GUN", wrist + Vector3(0.6, 0.3, 0.2), _lean(grip.y, 3.0, 9.0), Vector3(-9.4, -5.8, -2.0), Vector3(16.6, 6.0, 2.0))      # 개머리판이 팔 안쪽에 들어가게 총구를 조금 바깥으로 튼다

# ── 저장고 단지 ───────────────────────────────────────────

var yard: float = 1125.0         # 단지의 땅. 우리 눈보다 21m 아래다
var tank := Vector3(918.0, 0.0, -3000.0)      # 저장고의 가운데
const R: float = 529.0
var tank_top: float = -281.0     # 저장고 몸통의 윗선
var decks: Array[float] = [-281.0, 140.0, 531.0, 923.0]
var grip := Vector2(-30.0, -58.0)      # 총을 쥔 손과 총이 선 각도. 둘째 값이 양수면 총구가 아래로 내려간다
var beacon_up: float = 256.0     # 지붕의 등이 몸통의 윗선에서 솟은 높이

func _around(a: float, r: float, y: float) -> Vector3:
	return Vector3(tank.x + r * sin(a), y, tank.z + r * cos(a))

func _tank() -> void:
	# 몸통. 강판을 일곱 단으로 돌려 쌓았고 단마다 조금씩 굵기와 바랜 정도가 다르다
	var h: float = (yard - tank_top) / 7.0
	var fade: Array[float] = [1.0, 0.86, 1.10, 0.94, 1.06, 0.88, 0.98]
	for i in 7:
		var y0: float = tank_top + h * float(i)
		var r: float = R + (1.6 if i % 2 == 1 else 0.0)
		k.put(Kit.S.CYL, Vector3(tank.x, y0 + h * 0.5, tank.z), Vector3(r, h * 0.5, r), Kit.M.IRON, {"tint": Color(0.150, 0.160, 0.162) * fade[i], "wear": 0.4, "r": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.86), "seed": 60 + i, "takes": true})
		k.put(Kit.S.TUBE, Vector3(tank.x, y0 + h, tank.z), Vector3(R + 3.4, 2.0, R + 3.4), Kit.M.PAINT, {"tint": Color(0.10, 0.105, 0.106), "wear": 0.6, "a": Vector4(3.6, 0.0, 0.0, 0.0)})
		# 세로 이음매는 단마다 어긋난다
		for n in 9:
			var a: float = -1.5 + 0.36 * float(n) + (0.18 if i % 2 == 1 else 0.0)
			var c: Vector3 = _around(a, r + 0.6, y0 + h * 0.5)
			k.put(Kit.S.BOX, c, Vector3(2.6, h * 0.5, 1.4), Kit.M.PAINT, {"rot": Vector3(0.0, rad_to_deg(a), 0.0), "tint": Color(0.095, 0.10, 0.102), "wear": 0.5})
	# 지붕. 살이 가운데로 모이고 꼭대기에 숨구멍과 등이 있다
	k.put(Kit.S.BALL, Vector3(tank.x, tank_top, tank.z), Vector3(R - 6.0, 232.0, R - 6.0), Kit.M.PAINT, {"tint": Color(0.135, 0.146, 0.150), "wear": 0.4, "b": Vector4(1.4, 0.0, 0.0, 1.0)})
	for n in 11:
		var a: float = -1.5 + 0.3 * float(n)
		var was: Vector3 = _around(a, R - 4.0, tank_top)
		for q in 7:
			var t: float = deg_to_rad(12.5 * float(q + 1))
			var v: Vector3 = _around(a, (R - 4.0) * cos(t), tank_top - 234.0 * sin(t))
			k.bar(Kit.S.BOX, was, v, 3.0, 2.4, Kit.M.PAINT, {"tint": Color(0.105, 0.112, 0.116), "wear": 0.4})
			was = v
	k.put(Kit.S.CYL, Vector3(tank.x, tank_top - 236.0, tank.z), Vector3(34.0, 14.0, 34.0), Kit.M.PAINT, {"tint": Color(0.09, 0.095, 0.10)})
	if beacon_up > 256.0:      # 밑에서 올려다보면 지붕의 앞쪽에 가리므로 대를 세워 올린다
		k.bar(Kit.S.CYL, Vector3(tank.x, tank_top - 246.0, tank.z), Vector3(tank.x, tank_top - beacon_up + 8.0, tank.z), 7.0, 7.0, Kit.M.PAINT, {"tint": DARK})
	_beacon(Vector3(tank.x, tank_top - beacon_up, tank.z), 13.0)
	for i in decks.size():
		_gallery(decks[i], i)
	_stairs(decks[1], decks[2], -0.92, -0.34)
	_stairs(decks[2], decks[3], 0.20, 0.80)
	_stairs(decks[0], decks[1], 0.42, 1.00)
	_stairs(decks[3], yard, -0.30, 0.10)
	_pipes_on_tank()

# 난간을 두른 점검대 한 층
func _gallery(y: float, i: int) -> void:
	var r: float = R + 40.0
	k.put(Kit.S.CYL, Vector3(tank.x, y + 3.0, tank.z), Vector3(r, 3.0, r), Kit.M.GALV, {"tint": Color(0.125, 0.130, 0.134), "wear": 0.6, "b": Vector4(0.0, 0.8, 0.0, 0.0)})
	k.put(Kit.S.TUBE, Vector3(tank.x, y + 5.0, tank.z), Vector3(r + 2.0, 7.0, r + 2.0), Kit.M.PAINT, {"tint": Color(0.075, 0.080, 0.082), "wear": 0.6, "a": Vector4(4.0, 0.0, 0.0, 0.0)})
	var tint := Color(0.105, 0.110, 0.112)
	var n: int = 34
	for j in n:
		var a: float = -1.75 + 3.5 * float(j) / float(n)
		var b: float = -1.75 + 3.5 * float(j + 1) / float(n)
		for up in [36.0, 19.0]:
			k.bar(Kit.S.CYL, _around(a, r, y - float(up)), _around(b, r, y - float(up)), 1.9, 1.9, Kit.M.PAINT, {"tint": tint, "wear": 0.4})
		k.bar(Kit.S.CYL, _around(a, r, y), _around(a, r, y - 37.0), 1.9, 1.9, Kit.M.PAINT, {"tint": tint, "wear": 0.4})
		if j % 2 == i % 2:      # 점검대를 받치는 까치발
			k.bar(Kit.S.BOX, _around(a, R, y + 34.0), _around(a, r - 4.0, y + 8.0), 2.6, 2.6, Kit.M.PAINT, {"tint": tint * 0.8})

# 점검대 사이를 감아 오르는 계단. a0 은 위 끝, a1 은 아래 끝의 각도다
func _stairs(y0: float, y1: float, a0: float, a1: float) -> void:
	var n: int = int((y1 - y0) / 11.0)
	var tint := Color(0.100, 0.105, 0.108)
	for j in n:
		var t: float = (float(j) + 0.5) / float(n)
		var a: float = lerpf(a0, a1, t)
		k.put(Kit.S.BOX, _around(a, R + 17.0, lerpf(y0, y1, t)), Vector3(8.5, 1.3, 15.0), Kit.M.GALV, {"rot": Vector3(0.0, rad_to_deg(a), 0.0), "tint": Color(0.14, 0.146, 0.15)})
	for j in 12:
		var t0: float = float(j) / 12.0
		var t1: float = float(j + 1) / 12.0
		for e in [[0.0, 3.6], [-34.0, 1.8]]:
			k.bar(Kit.S.BOX, _around(lerpf(a0, a1, t0), R + 33.0, lerpf(y0, y1, t0) + float(e[0])), _around(lerpf(a0, a1, t1), R + 33.0, lerpf(y0, y1, t1) + float(e[0])), float(e[1]), 1.6, Kit.M.PAINT, {"tint": tint, "wear": 0.5})
		k.bar(Kit.S.CYL, _around(lerpf(a0, a1, t0), R + 33.0, lerpf(y0, y1, t0)), _around(lerpf(a0, a1, t0), R + 33.0, lerpf(y0, y1, t0) - 34.0), 1.6, 1.6, Kit.M.PAINT, {"tint": tint})

# 저장고를 타고 오르는 굵은 관 둘. 받침이 벽에 붙들고, 아래에서 꺾여 관다리로 나간다
func _pipes_on_tank() -> void:
	for e in [[0.62, 13.0, tank_top + 60.0], [0.70, 9.0, 220.0], [-0.72, 11.0, 300.0]]:
		var a: float = float(e[0])
		var r: float = float(e[1])
		k.bar(Kit.S.CYL, _around(a, R + 60.0, float(e[2])), _around(a, R + 60.0, yard - 90.0), r, r, Kit.M.PAINT, {"tint": Color(0.130, 0.128, 0.120), "wear": 0.6, "b": Vector4(1.0, 0.0, 0.0, 1.0)})
		k.bar(Kit.S.CYL, _around(a, R + 60.0, float(e[2])), _around(a, R - 4.0, float(e[2])), r, r, Kit.M.PAINT, {"tint": Color(0.130, 0.128, 0.120), "wear": 0.6})
		k.put(Kit.S.BALL, _around(a, R + 60.0, float(e[2])), Vector3(r, r, r) * 1.08, Kit.M.PAINT, {"tint": Color(0.130, 0.128, 0.120)})

# 항공 장애등. 쇠 받침 위의 유리통이다
func _beacon(v: Vector3, r: float) -> void:
	k.put(Kit.S.CYL, v + Vector3(0.0, r * 0.9, 0.0), Vector3(r * 1.1, r * 0.4, r * 1.1), Kit.M.PAINT, {"tint": DARK})
	var keep: int = k.kind
	k.kind = Kit.LENS
	k.put(Kit.S.CYL, v, Vector3(r * 0.8, r * 0.75, r * 0.8), Kit.M.LAMP, {"tint": Color(1.0, 0.70, 0.34), "b": Vector4(5.0, 0.0, 0.0, 0.0)})
	k.kind = keep
	k.ball_light(v, r, SODIUM, 900.0, G.YARD)

func _yard() -> void:
	k.block(Vector3(-9000.0, yard, -9000.0), Vector3(12000.0, yard + 20.0, -500.0), Kit.M.ASPHALT, {"tint": Color(0.080, 0.080, 0.082), "b": Vector4(0.9, 0.5, 0.6, 0.5), "seed": 12, "takes": true})
	# 저장고를 두른 방유벽
	k.put(Kit.S.TUBE, Vector3(tank.x, yard - 22.0, tank.z), Vector3(R + 210.0, 24.0, R + 210.0), Kit.M.CONCRETE, {"tint": CONC, "a": Vector4(10.0, 0.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.7, 0.5)})
	_chimney(at(522.0, 0.0, -3400.0).x, at(0.0, 252.0, -3400.0).y, -3400.0, 46.0)
	_chimney(at(951.0, 0.0, -3700.0).x, at(0.0, 240.0, -3700.0).y, -3700.0, 50.0)
	_sheds()
	_rack()
	for e in SPOTS:
		_spot_tower(e)
	# 땅에 선 등. 젖은 땅에 웅덩이처럼 빛이 고인다
	for e in [[560.0, -2140.0, 1.0], [806.0, -1960.0, -1.0], [1010.0, -2520.0, 1.0], [1130.0, -3300.0, -1.0], [1236.0, -2700.0, 1.0]]:
		var z: float = float(e[1])
		st.lamp_post(at(float(e[0]), 0.0, z).x, yard, z, float(e[2]), {"power": 5200.0, "group": G.YARD, "col": SODIUM, "h": 230.0})
	# 저장고를 올려 비추는 투광등
	for e in FLOODS:
		var v: Vector3 = at(float(e[0]), 0.0, float(e[1]))
		v.y = yard - 20.0
		p.flood(v, Vector3(tank.x + float(e[2]), float(e[3]), tank.z + 300.0), Vector2(26.0, 18.0), float(e[4]), 22.0, 62.0, G.YARD, SODIUM)
		k.block(v + Vector3(-12.0, 9.0, -12.0), Vector3(v.x + 12.0, yard, v.z + 8.0), Kit.M.CONCRETE, {"tint": CONC * 0.8, "b": Vector4(0.0, 0.0, 0.6, 0.6)})

# [화면의 x, 깊이, 겨눈 x, 겨눈 y, 세기]
const FLOODS: Array = [[606.0, -2150.0, -330.0, 420.0, 26000.0], [724.0, -2060.0, 20.0, 60.0, 40000.0], [838.0, -2150.0, 330.0, 420.0, 24000.0]]

func _chimney(x: float, top: float, z: float, r: float) -> void:
	k.put(Kit.S.CONE, Vector3(x, (top + yard) * 0.5, z), Vector3(r * 1.35, (yard - top) * 0.5, r * 1.35), Kit.M.CONCRETE, {"tint": CONC * 0.9, "a": Vector4(r, r * 1.35, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.8, 0.5)})
	for e in [[0.0, 9.0], [70.0, 5.0], [380.0, 5.0]]:
		k.put(Kit.S.CYL, Vector3(x, top + float(e[0]), z), Vector3(r + 14.0, float(e[1]), r + 14.0), Kit.M.PAINT, {"tint": Color(0.07, 0.074, 0.078)})
	k.put(Kit.S.CYL, Vector3(x, top - 16.0, z), Vector3(r * 0.86, 20.0, r * 0.86), Kit.M.PAINT, {"tint": Color(0.05, 0.052, 0.055)})
	p.ladder(x + r * 0.2, top, yard, z + r * 1.35, 12.0, Color(0.09, 0.095, 0.10))
	_beacon(Vector3(x, top - 48.0, z), 13.0)

# 저장고 앞에 엎드린 낮은 건물들. 지붕마다 살림이 있고 창 몇 개에만 불이 있다
func _sheds() -> void:
	for e in [[520.0, 604.0, 58.0, -2060.0, 0], [636.0, 706.0, 34.0, -1960.0, 1], [716.0, 806.0, 66.0, -1990.0, 0], [820.0, 850.0, 74.0, -2010.0, 1], [858.0, 930.0, 60.0, -1930.0, 0], [980.0, 1120.0, 96.0, -3000.0, 1], [1150.0, 1330.0, 130.0, -3500.0, 0], [560.0, 600.0, 120.0, -3900.0, 1]]:
		var z: float = float(e[3])
		var f: float = (Kit.EYE_D - z) / Kit.EYE_D
		var x0: float = at(float(e[0]), 0.0, z).x
		var x1: float = at(float(e[1]), 0.0, z).x
		var top: float = yard - float(e[2]) * f * 0.72
		var deep: float = 190.0
		k.block(Vector3(x0, top, z - deep), Vector3(x1, yard, z), Kit.M.CONCRETE if int(e[4]) == 0 else Kit.M.TIN, {"tint": CONC * 0.62 if int(e[4]) == 0 else Color(0.075, 0.084, 0.086), "b": Vector4(0.0, 0.0, 0.8, 0.6) if int(e[4]) == 0 else Vector4(60.0, 90.0, 0.6, 0.8), "wear": 0.6})
		k.block(Vector3(x0 - 4.0, top - 5.0, z - deep - 4.0), Vector3(x1 + 4.0, top, z + 5.0), Kit.M.PAINT, {"tint": Color(0.06, 0.064, 0.068)})
		var d: RandomNumberGenerator = st.dice(Vector3(x0, top, z))
		if x1 - x0 > 120.0:
			st.roof_unit(lerpf(x0, x1, d.randf_range(0.25, 0.75)), top - 5.0, z - deep * 0.6, {"w": 60.0, "h": 34.0, "fans": 1})
		var x: float = x0 + 18.0
		while x < x1 - 30.0:
			var on_: bool = d.randf() < 0.34
			if d.randf() < 0.72:
				k.block(Vector3(x, top + 22.0, z - 2.0), Vector3(x + 20.0, top + 46.0, z + 1.0), Kit.M.GLOW if on_ else Kit.M.PANE, {"tint": Color(1.0, 0.56, 0.22), "b": Vector4(0.34, 0.0, 0.0, 0.0)} if on_ else {"tint": Color(0.03, 0.035, 0.04), "b": Vector4(0.0, 0.0, 0.6, 1.0)})
			x += d.randf_range(30.0, 58.0)

# 단지를 가로지르는 관다리. 격자 기둥이 관 넷을 받쳐 저장고에서 오른쪽 건물로 나간다
func _rack() -> void:
	var z: float = -2700.0
	var y: float = 720.0
	var x0: float = _around(0.66, R + 60.0, 0.0).x
	for e in [[0.0, 12.0], [26.0, 8.0], [46.0, 8.0], [-24.0, 6.0]]:
		k.bar(Kit.S.CYL, Vector3(x0, y - float(e[1]), z + float(e[0])), Vector3(3400.0, y - float(e[1]), z + float(e[0])), float(e[1]), float(e[1]), Kit.M.PAINT, {"tint": Color(0.120, 0.118, 0.110), "wear": 0.6, "b": Vector4(1.0, 0.0, 0.0, 1.0)})
	for y1 in [y + 4.0, y + 64.0]:
		for dz in [-34.0, 58.0]:
			p.beam(Vector3(x0 + 40.0, y1, z + dz), Vector3(3400.0, y1, z + dz), 5.0, 6.0, Color(0.075, 0.080, 0.084))
	var x: float = x0 + 40.0
	var n: int = 0
	while x < 3300.0:
		k.bar(Kit.S.BOX, Vector3(x, y + 6.0, z + 58.0), Vector3(x + 62.0, y + 62.0, z + 58.0), 3.0, 2.0, Kit.M.PAINT, {"tint": Color(0.075, 0.080, 0.084)})
		k.bar(Kit.S.BOX, Vector3(x + 62.0, y + 62.0, z + 58.0), Vector3(x + 124.0, y + 6.0, z + 58.0), 3.0, 2.0, Kit.M.PAINT, {"tint": Color(0.075, 0.080, 0.084)})
		if n % 3 == 1:
			for dz in [-34.0, 58.0]:
				p.beam(Vector3(x, y + 64.0, z + dz), Vector3(x, yard, z + dz), 9.0, 9.0, Color(0.075, 0.080, 0.084))
		x += 124.0
		n += 1

# 탐조등을 단 탑. 줄기는 게임이 그린다. [화면의 x, 등의 화면 y, 깊이]
const SPOTS: Array[Vector3] = [Vector3(566.0, 520.0, -1500.0), Vector3(912.0, 556.0, -1700.0)]

func _spot_tower(e: Vector3) -> void:
	var v: Vector3 = at(e.x, e.y, e.z)
	var tint := Color(0.070, 0.075, 0.080)
	p.lattice(v.x, v.y + 34.0, yard, v.z - 26.0, v.z + 26.0, 26.0, 52.0, tint)
	k.block(Vector3(v.x - 46.0, v.y + 26.0, v.z - 44.0), Vector3(v.x + 46.0, v.y + 33.0, v.z + 44.0), Kit.M.PAINT, {"tint": tint * 1.2, "wear": 0.6})
	for y in [v.y + 2.0, v.y + 14.0]:
		for q in [[-44.0, 42.0, 44.0, 42.0], [-44.0, -42.0, -44.0, 42.0], [44.0, -42.0, 44.0, 42.0]]:
			k.bar(Kit.S.CYL, v + Vector3(q[0], y - v.y, q[1]), v + Vector3(q[2], y - v.y, q[3]), 1.7, 1.7, Kit.M.PAINT, {"tint": tint})
	for q in [[-44.0, 42.0], [0.0, 42.0], [44.0, 42.0], [-44.0, -42.0], [44.0, -42.0]]:
		k.bar(Kit.S.CYL, v + Vector3(q[0], 1.0, q[1]), v + Vector3(q[0], 26.0, q[1]), 1.8, 1.8, Kit.M.PAINT, {"tint": tint})
	# 등의 몸통은 공처럼 둥글어 어느 쪽을 보아도 같다
	k.put(Kit.S.BALL, v + Vector3(0.0, 4.0, 0.0), Vector3(17.0, 17.0, 17.0), Kit.M.PAINT, {"tint": tint * 1.4, "wear": 0.6})
	for sx in [-1.0, 1.0]:
		k.block(v + Vector3(20.0 * float(sx) - 2.0, 0.0, -4.0), v + Vector3(20.0 * float(sx) + 2.0, 26.0, 4.0), Kit.M.PAINT, {"tint": tint})
	k.ball_light(v + Vector3(0.0, -22.0, 20.0), 10.0, Color(0.80, 0.90, 1.0), 260.0, G.YARD)

# ── 하늘과 먼 도시 ────────────────────────────────────────

func _sky() -> void:
	s.sky({"moon": Vector4(1132.0, 118.0, 33.0, 0.10), "horizon": 500.0, "clouds": 0.62, "reach": 120.0, "x0": 380.0, "x1": 1420.0, "y0": -260.0, "y1": 900.0,
		"top": Color(0.0030, 0.0056, 0.0100), "low": Color(0.0110, 0.0160, 0.0230), "glow": Color(0.0260, 0.0130, 0.0046)})
	s.city(430.0, 1340.0, 566.0, 34.0, 150.0, 0.955, {"seed": 31, "lit": 0.10, "power": 0.12, "haze": 0.78})
	s.city(430.0, 1340.0, 590.0, 26.0, 104.0, 0.90, {"seed": 47, "lit": 0.13, "power": 0.16, "haze": 0.56})
	s.works(1080.0, 1340.0, 600.0, 150.0, 0.86, {"seed": 703, "haze": 0.46})

# ── 빛 ────────────────────────────────────────────────────

func _lights() -> void:
	# 트인 하늘의 고른 빛. 벽과 옥상과 요원의 등을 푸르게 채운다
	st.skylight(-2300.0, 1600.0, 300.0, 0.11, {"group": G.SKY})
	# 단지에 깔린 하늘빛은 따로 준다. 옥상의 몫은 거기까지 내려가면 사라진다
	k.rect_light(Vector3(918.0, -4200.0, -900.0), Vector3(2600.0, 0.0, 0.0), Vector3(0.0, 500.0, 1200.0), Vector3(0.0, 0.92, -0.39), Color(0.52, 0.70, 1.0), 1.5, 70.0, 89.0, G.YARD)
	# 달. 그림 속의 달보다 높은 데서 와서 어깨와 저장고의 오른쪽을 깎는다
	s.moonlight(Vector3(962.0, 400.0, 262.0), Vector3(0.85, -0.42, -0.50), 2.1, G.MOON)
	s.moonlight(Vector3(918.0, 300.0, -2600.0), Vector3(0.80, -0.62, 0.30), 0.16, G.YARD)
	# 단지에서 올라오는 나트륨 등의 빛. 하나는 벽의 끝과 옥상의 턱을, 하나는 요원의 왼쪽을 붉게 두른다.
	# 벽 건물에 가리지 않는 각도라야 요원에게 닿는다
	k.rect_light(Vector3(1000.0, 980.0, -1500.0), Vector3(420.0, 0.0, 0.0), Vector3(0.0, 90.0, 60.0), Vector3(-0.20, -0.26, 0.94), SODIUM, 5.0, 50.0, 84.0, G.GLOW)
	s.moonlight(Vector3(962.0, 420.0, 262.0), Vector3(-0.46, 0.10, -0.88), 7.0, G.RIM, SODIUM)
	# 스킬 트리 앞에 선 요원. 나무 뒤의 벽에서 오는 푸른 빛이 양쪽 가장자리에 걸린다
	s.moonlight(Vector3(962.0, 420.0, 262.0), Vector3(-0.46, 0.06, -0.88), 15.0, G.TREE)
	s.moonlight(Vector3(962.0, 420.0, 262.0), Vector3(0.52, 0.06, -0.85), 15.0, G.TREE)
	# 메뉴에서 고른 글을 비추는 빛. 제목의 O 자리에 박힌 VEIL 의 눈이 벽을 타고 내려다보는 빛이라, 바로 위에서 벽을 스치게 비춰 굽는다.
	# 그래야 콘크리트의 결과 이음매가 드러난다. 벽 전체를 고르게 구워 두고, 눈에서 고른 글까지만 남기는 일은 게임이 한다(title_light.gdshader).
	s.moonlight(Vector3(210.0, 500.0, 0.0), Vector3(-0.07, -0.91, 0.41), 4.2, G.TORCH, Color(0.90, 0.96, 1.0))
	s.moonlight(Vector3(-780.0, 60.0, 0.0), Vector3(-0.04, -0.91, 0.41), 4.2, G.BEAM, Color(0.90, 0.96, 1.0))
	# 메뉴 벽을 비추는 불빛 하나. 우리 등 뒤에서 와서 요원의 그림자를 크게 드리운다
	k.rect_light(Vector3(-380.0, 100.0, 1667.0), Vector3(6.0, 0.0, 0.0), Vector3(0.0, 6.0, 0.0), Vector3(-0.035, -0.02, -1.0), WARM, 9000.0, 3.0, 19.0, G.MENU)
	# 난이도를 고를 때 같은 벽의 오른쪽을 비추는 불빛. 몸 없이 흰빛으로 구워 두고, 그림자를 오리고 색을 입히는 일은 게임이 한다(title_level.gdshader).
	# 글이 놓이는 왼쪽과 가운데에는 닿지 않게 좁게 모은다
	k.rect_light(Vector3(-290.0, 34.0, 1667.0), Vector3(6.0, 0.0, 0.0), Vector3(0.0, 6.0, 0.0), Vector3(0.0, -0.004, -1.0), Color(1.0, 0.97, 0.93), 15000.0, 7.0, 16.5, G.LEVEL)
	# VEIL 의 눈에서 새는 빛
	for i in 4:
		var c: Vector3 = EYES[i]
		k.ball_light(c + Vector3(0.0, 0.0, 9.0), 6.0, [VEIL, RIVAL, VEIL, VEIL][i], 30.0, [G.EYE, G.EYE2, G.EYE, G.EYE][i])
	# 탐조등이 저장고의 어깨에 닿은 자리. 게임이 이 장을 줄기의 기울기에 맞춰 가려서 얹는다
	for e in [[SPOTS[0], Vector3(tank.x - 380.0, -150.0, tank.z + 330.0)], [SPOTS[1], Vector3(tank.x + 400.0, -120.0, tank.z + 330.0)]]:
		var from: Vector3 = at((e[0] as Vector3).x, (e[0] as Vector3).y - 14.0, (e[0] as Vector3).z)
		k.rect_light(from, Vector3(14.0, 0.0, 0.0), Vector3(0.0, 0.0, 14.0), ((e[1] as Vector3) - from).normalized(), Color(0.80, 0.90, 1.0), 60000.0, 22.0, 40.0, G.SWEEP)
