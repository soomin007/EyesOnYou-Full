extends RefCounted

# 철거하다 만 아파트. 오른쪽 끝의 계단실에서 왼쪽으로 헐어 오는 중이다.
#   왼쪽      앞벽만 뜯긴 집. 층마다 방의 속이 드러나 있고, 위층일수록 많이 헐렸다. 한 방에는 아직 전구가 켜져 있다
#   그 옆     방이 모두 사라진 자리. 맞벽에 벽지와 타일과 계단의 자국만 남았고, 뚫린 구멍으로 밤하늘과 타워 크레인이 보인다
#   가운데    치워 낸 빈터. 굴착기가 서 있고, 투광등이 맞벽을 밑에서 비춘다
#   오른쪽    벽이 다 떨어진 골조. 맨 위 바닥판의 끝 칸이 오른쪽으로 꺾여 내려앉았다
#   끝        계단실만 서 있다. 층마다 떨어져 나간 바닥판의 그루터기가 붙어 있고, 1층의 문이 출구다

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")

const NAME: String = "demolition_zone_0"
const WIDE: float = 3200.0
const GROUND: float = 600.0      # 바닥의 윗면
const EDGE: float = 9.0          # 바닥 앞 끝이 게임 면보다 나온 길이
const FRONT: float = -240.0      # 헐린 집의 앞면. 골조의 앞줄 기둥도 이 줄에 선다
const PARTY: float = -452.0      # 이웃 건물과 맞댄 벽의 앞면
const YARD: float = -520.0       # 굴착기가 선 줄
const FENCE: float = -700.0      # 공사장을 두른 가림막
const STAND: float = -70.0
const RISE: float = 96.0         # 한 층의 높이(3 m)
const HOLE := Vector3(1084.0, 296.0, 128.0)      # 맞벽에 뚫린 구멍의 가운데와 반지름
const CORE: float = 3000.0       # 계단실의 왼쪽 면
const LAMP := Vector3(1606.0, 496.0, -122.0)      # 투광등의 머리
const LAMP_TO := Vector3(1080.0, 330.0, PARTY)
const HIGH := Vector3(2432.0, 166.0, -176.0)     # 골조에 매단 투광등
const HIGH_TO := Vector3(2668.0, 560.0, -190.0)

enum G { WORK = 1, ROOM = 2, HIGH = 4, SKY = 8, DOOR = 16, STREET = 32, FILL = 64, EARTH = 128 }

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var ru: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_demolition_zone", 0)
var decks: Array[Vector3] = []
var placed: Array[String] = []
var floor_: int = -1             # 바닥의 덩어리 번호

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.STREET,
		"fog": 0.00036, "fog_g": 0.42, "amb": Vector4(0.0040, 0.0070, 0.0125, 0.020),
		"fog_tint": Vector4(0.86, 0.93, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.4, 0.6),
	}

func zones() -> Dictionary:
	return {
		"back": {"scale": 1.4, "spp": 96, "far": 26000.0, "lights": 0x7F},      # 맞벽과 굴착기와 가림막
		"near": {"scale": 1.5, "spp": 64, "lights": 0x7F},
		"earth": {"scale": 0.8, "spp": 64, "lights": G.EARTH},      # 땅의 잘린 앞면
		"low": {"scale": 0.8, "spp": 64, "lights": 0x7F},      # 포장 밑의 흙. 땅의 잘린 앞면이 거의 다 가린다
	}.merged(Night.zones())

func beams() -> Array:
	return [
		{"name": "work", "from": LAMP, "to": LAMP_TO, "wide": 38.0, "fog_lights": G.WORK, "order": [[-230.0, 1.0]]},
		{"name": "high", "from": HIGH, "to": HIGH_TO, "wide": 30.0, "fog_lights": G.HIGH, "order": [[-150.0, 1.0]]},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	ru = Ruin.new(kit)
	s = Night.new(kit, GROUND)
	decks = st.decks(map)
	_sky()
	k.zone = "back"
	_party()
	_yard()
	k.zone = "near"
	_ground()
	_house()
	_shelf()
	_frame()
	_core()
	_walks()
	_marks()
	_lights()
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	dev.torn_slab(700.0, 1500.0, Devices.LEDGE_Y, FRONT)      # 돌이 떨어지는 구간의 깨진 바닥판. 오른쪽 구간은 꺾인 바닥판이 잇는다
	dev.torn_slab(1800.0, BREAK, Devices.LEDGE_Y, FRONT)
	placed = dev.place(map, NAME)
	dev.stains(map, FRONT)

# 콘크리트의 재질값. w 와 h 는 거푸집 자국의 간격이다
func _conc(gain: float, w: float, h: float, wear: float, seed_: int) -> Dictionary:
	return {"tint": Parts.CONC * gain, "b": Vector4(w, h, 0.9, 0.7), "wear": wear, "r": 1.4, "takes": true, "seed": seed_}

# ── 하늘과 먼 풍경 ───────────────────────────────────────────

func _sky() -> void:
	s.sky({"clouds": 0.7})
	s.city(-40.0, 1500.0, 500.0, 60.0, 190.0, 0.93, {"seed": 11, "lit": 0.09})
	s.city(-40.0, 1700.0, 560.0, 70.0, 150.0, 0.84, {"seed": 23, "lit": 0.07, "big": 1.5, "gap": 0.35})
	s.crane(1180.0, 640.0, 430.0, 250.0, 0.62, -1.0)      # 빈터 너머의 타워 크레인

# ── 맞벽 ─────────────────────────────────────────────────────

const TONES: Array = [Color(0.172, 0.216, 0.176), Color(0.244, 0.192, 0.170), Color(0.146, 0.180, 0.216), Color(0.244, 0.228, 0.172), Color(0.190, 0.166, 0.152)]
const TOP: float = -58.0         # 맞벽의 위 끝

# 헐린 집이 기대고 있던 벽돌벽. 방은 사라졌지만 벽지와 타일과 계단의 자국이 층마다 남아, 몇 층의 어느 방이 있었는지 읽힌다.
func _party() -> void:
	var c: Dictionary = ru.skin(Color(0.150, 0.106, 0.090), Vector4(0.0, 0.0, 0.9, 0.8), 61)
	ru.wall_with(-210.0, 1290.0, TOP, GROUND, PARTY, Kit.M.BRICK, c, [ru.torn_wall(870.0, 1290.0, 62.0, 536.0, PARTY, HOLE.x, HOLE.y, HOLE.z, {"brick": true, "skin": c})], 24.0)
	ru.stub_wall(1290.0, 1500.0, TOP + 0.1, GROUND, PARTY, 1, {"mat": Kit.M.BRICK, "thick": 24.0, "tint": c["tint"], "b": c["b"], "bars": 0, "bite": 40.0, "top": 0.5, "seed": 61})
	k.card(PARTY)
	# 방마다 남은 벽지. [왼쪽, 오른쪽, 위, 아래, 색의 차례(-1 은 타일), 오른쪽 끝이 뜯긴 깊이]
	for e in [[676.0, 852.0, 516.0, 600.0, 1, 0.0], [862.0, 1034.0, 518.0, 600.0, 4, 0.0], [1046.0, 1290.0, 516.0, 600.0, 3, 0.0],
			[676.0, 900.0, 419.0, 504.0, -1, 34.0], [676.0, 872.0, 323.0, 408.0, 0, 26.0], [676.0, 860.0, 227.0, 312.0, 2, 24.0], [676.0, 884.0, 131.0, 216.0, 3, 30.0],
			[676.0, 902.0, 35.0, 120.0, 1, 0.0], [912.0, 1110.0, 35.0, 108.0, 4, 0.0], [1120.0, 1290.0, 35.0, 104.0, 0, 0.0]]:
		_ghost(e)
	# 계단실의 자국. 층마다 두 번 꺾어 오르던 계단이 벽에 톱니로 남았다
	const A: float = 1304.0
	const B: float = 1456.0
	k.put(Kit.S.RAGGED, Vector3((A + B) * 0.5, 318.0, PARTY + 0.5), Vector3((B - A) * 0.5 + 6.0, 282.0, 0.8), Kit.M.PLAIN, {"tint": Color(0.236, 0.226, 0.196), "a": Vector4(9.0, 13.0, 0.0, 0.3), "b": Vector4(0.8, 0.0, 0.0, 0.0), "takes": true, "seed": 71})
	for i in 6:
		var y: float = GROUND - RISE * float(i)
		for j in 2:
			var from := Vector3(A if j == 0 else B, y - RISE * 0.5 * float(j), PARTY + 1.0)
			var to := Vector3(B if j == 0 else A, y - RISE * 0.5 * float(j + 1), PARTY + 1.0)
			if to.y < 40.0:
				continue
			k.put(Kit.S.STAIR, (from + to) * 0.5 + Vector3(0.0, 0.0, 0.6), Vector3((B - A) * 0.5, RISE * 0.25, 1.4), Kit.M.PLAIN, {"rot": Vector3(0.0, 180.0 if j == 1 else 0.0, 0.0), "tint": Color(0.092, 0.060, 0.050), "a": Vector4((B - A) / 8.0, RISE / 16.0, 0.0, 0.0), "b": Vector4(0.8, 0.0, 0.0, 0.0), "takes": true})
	k.uncard()
	# 떨어져 나가고 남은 바닥판과 계단참의 그루터기
	k.card(PARTY + 16.0)
	for e in [[676.0, 850.0, 504.0], [1130.0, 1296.0, 504.0], [676.0, 812.0, 408.0], [676.0, 852.0, 312.0], [676.0, 790.0, 216.0], [676.0, 880.0, 120.0], [1060.0, 1270.0, 116.0], [1428.0, 1484.0, 360.0], [1428.0, 1470.0, 168.0], [1300.0, 1338.0, 312.0]]:
		var x: Vector2 = Vector2(float(e[0]), float(e[1]))
		k.put(Kit.S.RAGGED, Vector3((x.x + x.y) * 0.5, float(e[2]) + 5.5, PARTY + 8.0), Vector3((x.y - x.x) * 0.5, 5.5, 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.9, "a": Vector4(18.0, 9.0, 0.0, 0.0), "r": 0.5, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6)})
		ru.rebars(Vector3(x.y - 14.0, float(e[2]) + 5.0, PARTY + 8.0), Vector3(x.x + 40.0, float(e[2]) + 5.0, PARTY + 12.0), Vector3(0.4, 0.6, 0.6), 22.0, 3)
	# 타일 방에 남은 배관
	p.pipe(Vector3(826.0, 60.0, PARTY + 7.0), Vector3(826.0, 520.0, PARTY + 7.0), 3.4, Color(0.115, 0.112, 0.104), 48.0, 0.6)
	k.uncard()
	k.mark(Kit.K.SOOT, Vector3(1196.0, 70.0, PARTY), Vector2(20.0, 60.0), Kit.F.WALL, Color(0.030, 0.028, 0.026), 0.8)
	k.mark(Kit.K.RUN, Vector3(1010.0, 420.0, PARTY), Vector2(60.0, 130.0), Kit.F.WALL, Color(0.050, 0.044, 0.038), 0.6, Vector4(5.0, 0.0, 0.0, 0.0))
	# 넘어지지 않게 벽을 받쳐 놓은 버팀대 둘
	k.card(PARTY + 18.0)
	for e in [[1452.0, 206.0, 1596.0], [1452.0, 392.0, 1548.0]]:
		p.beam(Vector3(float(e[0]), float(e[1]), PARTY + 12.0), Vector3(float(e[2]), GROUND + 2.0, PARTY + 12.0), 6.0, 6.0, Color(0.170, 0.118, 0.052) * 0.75, 0.6)
		p.plate(Vector3(float(e[0]) - 8.0, float(e[1]) - 18.0, PARTY + 4.0), Vector3(float(e[0]) + 3.0, float(e[1]) + 18.0, PARTY + 18.0), Parts.STEEL * 0.7, 0.6)
	k.block(Vector3(1530.0, GROUND - 16.0, PARTY - 6.0), Vector3(1618.0, GROUND, PARTY + 26.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "r": 2.0, "wear": 0.8})
	k.uncard()

# 방 하나의 자국. 벽지와 허리 아래의 짙은 칠, 문과 액자가 있던 자리
func _ghost(e: Array) -> void:
	var a: float = float(e[0])
	var b: float = float(e[1])
	var y0: float = float(e[2])
	var y1: float = float(e[3])
	var tile: bool = int(e[4]) < 0
	var tone: Color = Color(0.30, 0.30, 0.275) if tile else TONES[int(e[4])]
	var bite: float = float(e[5])
	var at := Vector3((a + b) * 0.5, (y0 + y1) * 0.5, PARTY + 0.4)
	var half := Vector3((b - a) * 0.5, (y1 - y0) * 0.5, 0.7)
	k.put(Kit.S.RAGGED, at, half, Kit.M.TILE if tile else Kit.M.PLAIN, {"tint": tone, "a": Vector4(maxf(bite, 3.0), 15.0, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.8, 0.6) if tile else Vector4(0.9, 0.0, 0.0, 0.0), "takes": true, "seed": int(a + y0)})
	if not tile:
		k.block(Vector3(a, y1 - 29.0, PARTY + 0.6), Vector3(b - bite, y1, PARTY + 1.5), Kit.M.PLAIN, {"tint": tone * 0.5, "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true, "seed": int(b)})
	ru._leftover(a, b - bite, y1, y0, PARTY + 1.5, ru.dice(at), bite > 0.0)
	k.mark(Kit.K.CRACK, Vector3(at.x, at.y, PARTY + 1.0), Vector2(half.x * 0.5, 26.0), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, fposmod(a * 0.7, 3.0))
	k.mark(Kit.K.RUN, Vector3(lerpf(a, b, 0.7), y0, PARTY + 1.0), Vector2(half.x * 0.24, 60.0), Kit.F.WALL, Color(0.060, 0.050, 0.040), 0.7, Vector4(4.0, 0.0, 0.0, 0.0))

# ── 빈터와 굴착기 ────────────────────────────────────────────

func _yard() -> void:
	k.card(FENCE)
	ru.hoarding(1380.0, 3700.0, GROUND, FENCE, {"gone": [9, 31], "bent": [17], "h": 92.0})
	st.lamp_post(2868.0, GROUND, FENCE + 26.0, -1.0, {"h": 236.0, "arm": 54.0, "power": 2300.0, "group": G.STREET, "shine": 6.0})
	st.lamp_post(2010.0, GROUND, FENCE + 26.0, 1.0, {"h": 214.0, "arm": 50.0, "power": 1500.0, "group": G.STREET, "shine": 6.0})
	k.uncard()
	k.card(YARD)
	_digger(1742.0, YARD)
	k.uncard()

# 팔이 긴 철거용 굴착기. 왼쪽 위로 뻗은 팔 끝의 집게가 맞벽의 귀퉁이를 물고 있다. x 는 몸의 가운데, z 는 가운데 줄이다
func _digger(x: float, z: float) -> void:
	const BODY: Color = Color(0.215, 0.160, 0.075)
	const TRACK: Color = Color(0.044, 0.044, 0.046)
	for dz in [-34.0, 34.0]:      # 무한궤도
		k.put(Kit.S.BOX, Vector3(x, GROUND - 15.0, z + float(dz)), Vector3(62.0, 13.0, 11.0), Kit.M.RUBBER, {"tint": TRACK, "r": 12.0})
		for i in 5:
			k.put(Kit.S.CYL, Vector3(x - 48.0 + 24.0 * float(i), GROUND - 10.0, z + float(dz) + 9.0), Vector3(7.0, 3.0, 7.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": TRACK * 1.8, "wear": 0.6})
	k.put(Kit.S.CYL, Vector3(x, GROUND - 32.0, z), Vector3(30.0, 4.0, 30.0), Kit.M.PAINT, {"tint": TRACK * 1.4, "wear": 0.4})
	k.block(Vector3(x - 30.0, GROUND - 78.0, z - 40.0), Vector3(x + 78.0, GROUND - 36.0, z + 40.0), Kit.M.PAINT, {"tint": BODY, "wear": 0.7, "r": 4.0, "b": Vector4(0.8, 0.0, 0.0, 0.3)})      # 기관실
	k.block(Vector3(x + 66.0, GROUND - 74.0, z - 42.0), Vector3(x + 92.0, GROUND - 34.0, z + 42.0), Kit.M.PAINT, {"tint": BODY * 0.5, "wear": 0.6, "r": 7.0})      # 무게추
	k.block(Vector3(x - 58.0, GROUND - 112.0, z + 8.0), Vector3(x - 14.0, GROUND - 38.0, z + 40.0), Kit.M.PAINT, {"tint": BODY, "wear": 0.6, "r": 4.0})      # 운전석
	k.block(Vector3(x - 59.0, GROUND - 106.0, z + 12.0), Vector3(x - 20.0, GROUND - 66.0, z + 40.8), Kit.M.PANE, {"tint": Color(0.05, 0.07, 0.10), "b": Vector4(0.0, 0.3, 0.6, 1.0)})
	for i in 5:      # 앞유리를 가린 보호 철망
		p.plate(Vector3(x - 58.0 + 9.0 * float(i), GROUND - 107.0, z + 41.0), Vector3(x - 56.4 + 9.0 * float(i), GROUND - 65.0, z + 42.4), BODY * 0.4, 0.6)
	k.block(Vector3(x + 40.0, GROUND - 104.0, z - 20.0), Vector3(x + 46.0, GROUND - 76.0, z - 14.0), Kit.M.PAINT, {"tint": TRACK * 1.4, "r": 2.0})      # 배기관
	# 세 마디 팔과 유압 실린더
	var foot := Vector3(x - 8.0, GROUND - 66.0, z - 14.0)
	var a := Vector3(x - 40.0, 306.0, z - 14.0)
	var b := Vector3(x - 158.0, 112.0, z - 14.0)
	var c := Vector3(1494.0, 84.0, z - 6.0)
	for e in [[foot, a, 14.0], [a, b, 11.0], [b, c, 8.0]]:
		k.bar(Kit.S.BOX, e[0], e[1], float(e[2]), 8.0, Kit.M.PAINT, {"tint": BODY, "wear": 0.6, "r": 2.0, "b": Vector4(0.8, 0.0, 0.0, 0.3)})
	for e in [foot, a, b, c]:
		k.put(Kit.S.CYL, e, Vector3(11.0, 9.0, 11.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": BODY * 0.6, "wear": 0.7})
	for e in [[foot + Vector3(-34.0, -8.0, 0.0), foot.lerp(a, 0.62) + Vector3(-13.0, 0.0, 0.0)], [foot.lerp(a, 0.70) + Vector3(16.0, 0.0, 0.0), a.lerp(b, 0.34) + Vector3(13.0, -4.0, 0.0)], [a.lerp(b, 0.72) + Vector3(-15.0, 6.0, 0.0), b.lerp(c, 0.46) + Vector3(4.0, 14.0, 0.0)]]:
		var m: Vector3 = (e[0] as Vector3).lerp(e[1], 0.56)
		st.rod(e[0], m, 4.6, BODY * 0.55)
		st.rod(m, e[1], 2.4, Parts.BARE * 0.7, Kit.M.STEEL)
	# 콘크리트를 부수는 집게
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		k.put(Kit.S.TAPER, c + Vector3(-17.0, 15.0 * side + 3.0, 0.0), Vector3(20.0, 9.0, 8.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 17.0 * side), "tint": Parts.STEEL * 0.6, "wear": 0.9, "a": Vector4(0.45, 0.0, 0.0, 0.0)})
	k.put(Kit.S.BOX, c + Vector3(4.0, 3.0, 0.0), Vector3(12.0, 13.0, 9.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.6, "wear": 0.9, "r": 3.0})

# ── 땅 ───────────────────────────────────────────────────────

func _ground() -> void:
	floor_ = st.road(-210.0, WIDE + 500.0, GROUND, FENCE - 60.0, EDGE, {"mat": Kit.M.GRAVEL, "tint": Color(0.124, 0.108, 0.088), "b": Vector4(0.6, 4.2, 0.2, 0.0), "curb": false, "deep": 40.0})
	_earth()
	k.zone = "near"

# 땅의 잘린 앞면. 위쪽은 건물을 헐고 되메운 흙이고 아래쪽은 본래의 찰흙이다. 헐린 집들의 기초와 하수도가 그대로 묻혀 있다
func _earth() -> void:
	const FRONT_Z: float = EDGE - 3.4
	k.zone = "earth"
	k.card(EDGE - 1.0)
	k.block(Vector3(-210.0, GROUND + 31.0, EDGE - 30.0), Vector3(WIDE + 500.0, 870.0, FRONT_Z), Kit.M.GRAVEL, {"tint": Color(0.112, 0.090, 0.070), "b": Vector4(0.20, 6.2, 0.15, 0.0), "seed": 23})
	var x: float = -210.0
	var d: RandomNumberGenerator = st.dice(Vector3(1.0, 2.0, 3.0))
	while x < WIDE + 500.0:      # 본래의 땅. 켜의 경계가 자리마다 높고 낮다
		var w: float = d.randf_range(320.0, 620.0)
		var top: float = d.randf_range(682.0, 724.0)
		k.put(Kit.S.RAGGED, Vector3(x + w * 0.5, (top + 880.0) * 0.5, EDGE - 9.0), Vector3(w * 0.5 + 40.0, (880.0 - top) * 0.5, 6.4), Kit.M.GRAVEL, {"rot": Vector3(0.0, 0.0, d.randf_range(-1.6, 1.6)), "tint": Color(0.074, 0.072, 0.070) * d.randf_range(0.86, 1.1), "a": Vector4(0.6, 31.0, 0.0, 22.0), "b": Vector4(0.10, 9.0, 0.2, 0.0), "seed": int(x) + 700})
		x += w
	# 옛 기초. 깨진 옆면에서 철근이 나온다
	for e in [[356.0, 646.0, 62.0, 26.0], [1424.0, 658.0, 78.0, 36.0], [2140.0, 644.0, 54.0, 22.0], [2664.0, 662.0, 70.0, 40.0]]:
		k.put(Kit.S.ROCK, Vector3(float(e[0]), float(e[1]), EDGE - 6.0), Vector3(float(e[2]), float(e[3]), 5.8), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.56, "a": Vector4(10.0, 21.0, 0.0, 0.0), "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 1.0, 0.6)})
		ru.rebars(Vector3(float(e[0]) + float(e[2]) - 8.0, float(e[1]) - 12.0, EDGE - 2.0), Vector3(float(e[0]) + float(e[2]) - 8.0, float(e[1]) + 14.0, EDGE - 2.0), Vector3(1.0, 0.2, 0.1), 24.0, 4)
	# 잘린 하수도. 벽돌로 쌓은 것이 둘, 토관이 하나
	for e in [[906.0, 712.0, 38.0, Kit.M.BRICK], [1786.0, 698.0, 24.0, Kit.M.CONCRETE], [2952.0, 704.0, 33.0, Kit.M.BRICK]]:
		var c := Vector3(float(e[0]), float(e[1]), EDGE - 5.0)
		var q: float = float(e[2])
		var brick: bool = int(e[3]) == Kit.M.BRICK
		k.put(Kit.S.TUBE, c, Vector3(q, 5.0, q), int(e[3]), {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.215, 0.128, 0.098) if brick else Parts.CONC * 1.0, "a": Vector4(8.0 if brick else 4.0, 0.0, 0.0, 0.0), "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6)})
		k.put(Kit.S.CYL, c - Vector3(0.0, 0.0, 2.6), Vector3(q - 4.0, 1.0, q - 4.0), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.004, 0.004, 0.005), "takes": false})
		k.put(Kit.S.BOX, c + Vector3(0.0, q * 0.58, -1.0), Vector3(q * 0.62, q * 0.12, 1.0), Kit.M.PLAIN, {"tint": Color(0.050, 0.052, 0.050), "r": 1.0, "takes": false})      # 고인 흙탕물
	k.uncard()
	for i in 3:      # 땅의 단면만 앞에서 비춘다
		k.rect_light(Vector3(300.0 + 1300.0 * float(i), 560.0, 520.0), Vector3(700.0, 0.0, 0.0), Vector3(0.0, 60.0, 30.0), Vector3(0.0, 0.40, -0.92), Color(0.94, 0.97, 1.0), 0.74, 70.0, 89.0, G.EARTH)

# ── 왼쪽. 앞벽만 뜯긴 집 ─────────────────────────────────────

func _house() -> void:
	ru.cutaway(-210.0, 660.0, GROUND, PARTY + 12.0, FRONT, {"floors": 5, "rooms": 4, "step": 50.0})
	# 아직 남아 있는 앞벽. 창이 층마다 하나씩 있고 오른쪽 끝이 뜯겨 있다
	ru.stub_wall(-210.0, 74.0, 126.0, GROUND, FRONT + 18.0, 1, {"thick": 14.0, "bite": 40.0, "top": 0.2, "tint": Parts.CONC * 0.62, "b": Vector4(0.0, 96.0, 0.9, 0.8)})
	k.card(FRONT + 20.0)
	for i in 4:
		var y: float = GROUND - RISE * float(i) - 34.0
		k.block(Vector3(-62.0, y - 40.0, FRONT + 16.0), Vector3(-4.0, y, FRONT + 18.6), Kit.M.PANE, {"tint": Color(0.05, 0.07, 0.10), "b": Vector4(0.0, 0.4, 0.6, 1.0)})
		for e in [[-66.0, -62.0, y - 44.0, y + 3.0], [-4.0, 0.0, y - 44.0, y + 3.0], [-66.0, 0.0, y - 44.0, y - 40.0], [-70.0, 4.0, y, y + 4.0], [-34.0, -32.0, y - 40.0, y]]:
			k.block(Vector3(float(e[0]), float(e[2]), FRONT + 16.0), Vector3(float(e[1]), float(e[3]), FRONT + 21.0), Kit.M.PAINT, {"tint": Color(0.20, 0.196, 0.18), "wear": 0.6})
	k.uncard()
	# 불이 켜진 방 하나. 3층의 맨 구석에 전구가 매달려 있다
	var at := Vector3(330.0, 340.0, -336.0)
	k.card(at.z)
	p.rope(Vector3(at.x, 312.0 + 11.0, at.z), at - Vector3(0.0, 5.0, 0.0), 0.8, Parts.BLACK)
	ru.bulb(at, 4.6, 300.0, {"group": G.ROOM, "shine": 9.0})
	k.uncard()
	ru.heaped(floor_, 690.0, GROUND, -140.0, 62.0, 34.0, {"brick": 0.5})
	ru.heaped(floor_, 1096.0, GROUND, -330.0, 150.0, 58.0, {"brick": 1.0, "bars": 1, "planks": 1})      # 구멍에서 떨어진 벽돌

# 헐린 집의 맨 위 바닥판이 아직 매달려 있는 자리. 앞줄의 기둥 둘과 그 사이의 보가 이고 있다. 가운데 기둥은 헐려 나갔다.
func _shelf() -> void:
	for x in [716.0, 1262.0]:
		p.pillar(Vector3(float(x) - 15.0, ROOF, FRONT - 6.0), Vector3(float(x) + 15.0, GROUND, FRONT + 24.0), 3.0, Parts.CONC_DARK * 0.8, {"b": Vector4(0.0, 96.0, 0.9, 0.7), "takes": true})
	k.solid(Vector3(690.0, ROOF, FRONT - 2.0), Vector3(1500.0, ROOF + 25.0, FRONT + 20.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "r": 1.4, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true}, {"sides": "lrb"})
	_lid(700.0, 1500.0)

# 깨진 바닥판(Devices.torn_slab)은 밑면만 구워지므로 윗면과 양 끝을 덧댄다. 카메라가 높이 올라가거나 끝의 옆에 서면 보인다
func _lid(x0: float, x1: float) -> void:
	k.solid(Vector3(x0 - 0.5, ROOF - 30.5, FRONT), Vector3(x1 + 0.5, ROOF - 12.5, -112.5), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.36, "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6), "takes": true}, {"sides": "tlr"})

# ── 오른쪽. 골조 ─────────────────────────────────────────────

const POSTS: Array = [1862.0, 2124.0, 2392.0]
const BREAK: float = 2440.0      # 맨 위 바닥판이 꺾인 자리
const ROOF: float = 112.0        # 맨 위 바닥판의 밑면. 장치(Devices.LEDGE_Y)와 같은 높이다

func _frame() -> void:
	var c: Dictionary = {"tint": Parts.CONC_DARK * 0.8, "r": 1.4, "wear": 0.8, "b": Vector4(0.0, 96.0, 0.9, 0.7), "takes": true}
	# 뒷줄의 기둥과 보. 기둥은 옆면까지 구워야 얇은 판으로 보이지 않는다
	for x in [1862.0, 2124.0, 2392.0, 2650.0, 2818.0]:
		k.solid(Vector3(float(x) - 13.0, 110.0, PARTY - 24.0), Vector3(float(x) + 13.0, GROUND, PARTY), Kit.M.CONCRETE, c, {"sides": "lr"})
	k.card(PARTY)
	k.block(Vector3(1800.0, 330.0, PARTY - 20.0), Vector3(2150.0, 352.0, PARTY - 4.0), Kit.M.CONCRETE, c)
	k.block(Vector3(1800.0, ROOF, PARTY - 20.0), Vector3(2836.0, ROOF + 24.0, PARTY - 4.0), Kit.M.CONCRETE, c)
	k.uncard()
	# 앞줄. 기둥이 맨 위 바닥판을 이고 있다
	for x in POSTS:
		p.pillar(Vector3(float(x) - 15.0, ROOF, FRONT - 6.0), Vector3(float(x) + 15.0, GROUND, FRONT + 24.0), 3.0, Parts.CONC_DARK * 0.8, {"b": c["b"], "takes": true})
	k.card(HIGH.z)
	p.rope(Vector3(2408.0, 150.0, HIGH.z - 34.0), Vector3(2408.0, GROUND, HIGH.z - 34.0), 1.0, Parts.BLACK)      # 투광등의 전선은 기둥을 타고 내려간다
	k.uncard()
	# 가운데 층. 첫 칸은 남았고 둘째 칸은 중간에서 끊겼다
	var mid: int = k.masses.size()
	ru.slab(1800.0, 2262.0, 330.0, PARTY + 4.0, FRONT + 24.0, 1, {"lip": false, "thick": 17.0, "bite": 44.0, "bars": 8})
	k.face(mid, "l", Vector3(1800.0, 330.0, PARTY + 4.0), Vector3(1816.0, 347.0, FRONT + 24.0))      # 잘린 왼쪽 끝
	k.face(mid, "r", Vector3(2210.0, 330.0, PARTY + 4.0), Vector3(2240.0, 347.0, FRONT + 24.0), {"tol": 12.0})      # 뜯긴 오른쪽 끝의 단면
	_lid(1800.0, BREAK)
	ru.slab(BREAK + 24.0, 2852.0, ROOF - 18.0, PARTY + 4.0, PARTY + 96.0, 1, {"lip": false, "thick": 18.0, "bite": 40.0, "bars": 6})      # 맨 위층의 뒤쪽 반은 아직 붙어 있다
	# 마지막 기둥은 허리에서 부러졌고, 꺾여 내려온 바닥판이 그 위에 걸려 있다
	ru.stump(2650.0, 246.0, GROUND, FRONT + 9.0, 15.0, {"bar": 26.0})
	k.card(-46.0)
	var tilt: float = deg_to_rad(17.0)
	var from := Vector3(BREAK, ROOF - 14.0, -92.0)
	var dir := Vector3(cos(tilt), sin(tilt), 0.0)
	k.put(Kit.S.RAGGED, from + dir * 196.0, Vector3(196.0, 15.0, 44.0), Kit.M.CONCRETE, {"rot": Vector3(0.0, 0.0, 17.0), "tint": Parts.CONC * 0.44, "a": Vector4(40.0, 17.0, 1.0, 0.0), "r": 0.8, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.5), "takes": true})
	k.bar(Kit.S.BOX, from + dir * 24.0 + Vector3(-5.0, 20.0, 14.0), from + dir * 318.0 + Vector3(-5.0, 20.0, 14.0), 10.0, 9.0, Kit.M.CONCRETE, {"tint": Parts.CONC * 0.36, "r": 1.5, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6)})      # 밑의 보
	ru.rebars(from + dir * 384.0 + Vector3(0.0, -4.0, 30.0), from + dir * 384.0 + Vector3(0.0, 6.0, -30.0), dir, 46.0, 9, 1.1, 0.9)
	ru.rebars(from + Vector3(-6.0, -6.0, 30.0), from + Vector3(-6.0, 6.0, -20.0), Vector3(-0.8, 0.5, 0.1), 26.0, 6, 1.1, 0.7)
	k.uncard()
	# 위층에서 떨어져 비스듬히 박힌 바닥판들과 잔해
	k.card(-112.0)
	for e in [[2700.0, 548.0, 74.0, 8.0, -27.0, 0.72], [2604.0, 562.0, 58.0, 7.0, 21.0, 0.6], [2776.0, 574.0, 46.0, 6.0, -12.0, 0.66]]:
		k.put(Kit.S.RAGGED, Vector3(float(e[0]), float(e[1]), -170.0), Vector3(float(e[2]), float(e[3]), 34.0), Kit.M.CONCRETE, {"rot": Vector3(6.0, 0.0, float(e[4])), "tint": Parts.CONC_DARK * float(e[5]), "a": Vector4(16.0, 11.0, 1.0, 0.0), "r": 0.6, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.7, 0.5)})
	k.uncard()
	ru.heaped(floor_, 2690.0, GROUND, -150.0, 150.0, 62.0, {"brick": 0.2, "bars": 9})
	ru.heaped(floor_, 1990.0, GROUND, -330.0, 120.0, 40.0, {"brick": 0.3})

# ── 끝. 계단실 ───────────────────────────────────────────────

const UPPER: Array = [360.0, 264.0, 168.0]      # 허공으로 열린 문의 바닥 높이

func _core() -> void:
	const Z: float = -16.0
	const FAR_X: float = WIDE + 420.0
	const HEAD: float = -120.0
	var x: float = 3080.0
	const SKIN: float = Z - 14.0      # 앞벽의 뒷면
	const DEEP: float = -112.0       # 계단실의 뒷벽
	var c: Dictionary = _conc(0.80, 122.0, 96.0, 0.8, 71)
	var hall := Vector3(x - 30.0, x + 86.0, 78.0)      # 앞벽 뒤에 비어 있는 계단실. 왼쪽 끝과 오른쪽 끝과 천장이다
	var body: int = k.mass(Vector3(CORE, HEAD, FRONT), Vector3(FAR_X, GROUND, Z), {"sides": "l", "hollow": true})
	k.block(Vector3(CORE, HEAD, FRONT), Vector3(hall.x, GROUND, SKIN), Kit.M.CONCRETE, c)
	k.block(Vector3(hall.y, HEAD, FRONT), Vector3(FAR_X, GROUND, SKIN), Kit.M.CONCRETE, c)
	k.block(Vector3(hall.x, HEAD, FRONT), Vector3(hall.y, hall.z, SKIN), Kit.M.CONCRETE, c)
	k.block(Vector3(CORE, HEAD, SKIN), Vector3(x - 34.0, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(x + 34.0, HEAD, SKIN), Vector3(FAR_X, GROUND, Z), Kit.M.CONCRETE, c)
	var top: float = GROUND - 162.0      # 출구의 위. 그 위로는 층마다 복도로 나가던 문이 허공으로 열려 있다
	for y in UPPER:
		k.block(Vector3(x - 34.0, float(y), SKIN), Vector3(x + 34.0, top, Z), Kit.M.CONCRETE, c)
		k.block(Vector3(x - 34.0, float(y) - 66.0, SKIN), Vector3(x - 17.0, float(y), Z), Kit.M.CONCRETE, c)
		k.block(Vector3(x + 17.0, float(y) - 66.0, SKIN), Vector3(x + 34.0, float(y), Z), Kit.M.CONCRETE, c)
		top = float(y) - 66.0
	k.block(Vector3(x - 34.0, HEAD, SKIN), Vector3(x + 34.0, top, Z), Kit.M.CONCRETE, c)
	k.close()
	for y in UPPER:      # 문구멍의 두께. 왼쪽 아래에서 올려다보므로 오른쪽 옆과 위가 보이고, 카메라가 높으면 문턱이 보인다
		k.face(body, "l", Vector3(x + 17.0, float(y) - 66.0, SKIN), Vector3(x + 34.0, float(y), Z))
		k.face(body, "b", Vector3(x - 17.0, float(y) - 78.0, SKIN), Vector3(x + 17.0, float(y) - 66.0, Z))
		k.face(body, "t", Vector3(x - 17.0, float(y), SKIN), Vector3(x + 17.0, float(y) + 12.0, Z))
	# 계단실의 뒷벽과, 층과 층을 잇는 계단의 옆모습
	k.mass(Vector3(hall.x, hall.z, DEEP - 6.0), Vector3(hall.y, 424.0, DEEP), {"sides": ""})
	k.block(Vector3(hall.x, hall.z, DEEP - 6.0), Vector3(hall.y, 424.0, DEEP), Kit.M.CONCRETE, {"tint": Color(0.300, 0.276, 0.222), "b": Vector4(0.0, 0.0, 0.7, 0.6), "wear": 0.6, "takes": true})
	for y in UPPER:      # 벽 아래쪽에 두른 칠
		k.block(Vector3(hall.x, float(y) - 34.0, DEEP - 1.0), Vector3(hall.y, float(y), DEEP + 0.4), Kit.M.PLAIN, {"tint": Color(0.092, 0.122, 0.104), "b": Vector4(0.2, 0.0, 0.0, 0.3)})
	k.close()
	k.card(DEEP + 12.0)
	for y in UPPER:
		k.block(Vector3(hall.x, float(y), DEEP + 1.0), Vector3(hall.y, float(y) + 9.0, DEEP + 12.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "wear": 0.6})      # 층의 바닥판
		k.bar(Kit.S.BOX, Vector3(x + 12.0, float(y) + 3.0, DEEP + 7.0), Vector3(x + 84.0, float(y) - 63.0, DEEP + 7.0), 5.0, 5.0, Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.9, "wear": 0.6})
		k.bar(Kit.S.CYL, Vector3(x + 12.0, float(y) - 26.0, DEEP + 10.0), Vector3(x + 84.0, float(y) - 92.0, DEEP + 10.0), 1.3, 1.3, Kit.M.PAINT, {"tint": Parts.STEEL * 0.8, "wear": 0.6})
	k.uncard()
	k.card(-90.0)      # 옥상의 물탱크. 카메라가 높이 올라가면 보인다
	k.put(Kit.S.CYL, Vector3(3150.0, HEAD - 30.0, -110.0), Vector3(36.0, 26.0, 36.0), Kit.M.PLAIN, {"tint": Color(0.046, 0.082, 0.128), "r": 6.0, "b": Vector4(0.5, 0.0, 0.0, 0.0), "wear": 0.4})
	for i in 4:
		k.put(Kit.S.CYL, Vector3(3150.0, HEAD - 47.0 + 11.0 * float(i), -110.0), Vector3(37.4, 1.8, 37.4), Kit.M.PLAIN, {"tint": Color(0.040, 0.072, 0.114), "r": 1.4})
	k.put(Kit.S.CYL, Vector3(3150.0, HEAD - 58.0, -110.0), Vector3(12.0, 3.0, 12.0), Kit.M.PLAIN, {"tint": Color(0.040, 0.072, 0.114), "r": 1.4})
	k.block(Vector3(3108.0, HEAD - 4.0, -150.0), Vector3(3192.0, HEAD, -70.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "wear": 0.8})
	st.rod(Vector3(3042.0, HEAD, -100.0), Vector3(3042.0, HEAD - 74.0, -100.0), 1.0, Parts.STEEL)
	for i in 4:
		st.rod(Vector3(3042.0 - 17.0 + 2.6 * float(i), HEAD - 70.0 + 8.0 * float(i), -100.0), Vector3(3042.0 + 17.0 - 2.6 * float(i), HEAD - 70.0 + 8.0 * float(i), -100.0), 0.6, Parts.STEEL)
	k.uncard()
	k.card(Z + 22.0)
	for i in UPPER.size():      # 문 앞에 남은 복도 바닥의 그루터기
		var y: float = float(UPPER[i])
		var w: float = [46.0, 62.0, 38.0][i]
		var off: float = [6.0, -14.0, 8.0][i]
		k.put(Kit.S.RAGGED, Vector3(x + off, y + 6.0, Z + 10.0), Vector3(w, 6.0, 13.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "a": Vector4(16.0, 10.0, 1.0, 0.0), "r": 0.6, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6)})
		ru.rebars(Vector3(x + off - w + 14.0, y + 6.0, Z + 20.0), Vector3(x + off + w - 14.0, y + 6.0, Z + 20.0), Vector3(0.1, 0.8, 0.5), 20.0, 5, 0.9, 0.7)
	k.uncard()
	k.card(-60.0)      # 맨 아래 층의 계단참에 켜 둔 전구
	p.rope(Vector3(x + 22.0, float(UPPER[0]) - 78.0, -60.0), Vector3(x + 22.0, float(UPPER[0]) - 52.0, -60.0), 0.8, Parts.BLACK)
	ru.bulb(Vector3(x + 22.0, float(UPPER[0]) - 46.0, -60.0), 3.4, 90.0, {"group": G.ROOM, "shine": 6.0})
	k.uncard()
	for i in [1, 2, 3, 4]:      # 떨어져 나간 바닥판의 그루터기
		var y: float = GROUND - RISE * float(i) - 24.0
		var long_: float = [0.0, 46.0, 22.0, 64.0, 30.0][i]
		k.card(-60.0)
		k.put(Kit.S.RAGGED, Vector3(CORE - long_ * 0.5 + 2.0, y, -90.0), Vector3(long_ * 0.5 + 2.0, 7.0, 34.0), Kit.M.CONCRETE, {"rot": Vector3(0.0, 180.0, 0.0), "tint": Parts.CONC_DARK * 0.85, "a": Vector4(20.0, 10.0, 0.0, 0.0), "r": 0.6, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6)})
		ru.rebars(Vector3(CORE - long_ + 12.0, y, -64.0), Vector3(CORE - long_ + 12.0, y, -116.0), Vector3(-1.0, 0.3, 0.1), 34.0, 5, 1.0, 0.9)
		k.uncard()

# ── 땅의 자국 ────────────────────────────────────────────────

func _marks() -> void:
	const MUD: Color = Color(0.034, 0.028, 0.022)
	for e in [[1660.0, -470.0, 84.0], [1700.0, -560.0, 86.0], [2060.0, -520.0, 95.0], [1500.0, -400.0, 60.0]]:      # 굴착기가 지나간 자국
		k.mark(Kit.K.TYRE, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(14.0, 330.0), Kit.F.TOP, MUD, 0.8, Vector4.ZERO, float(e[2]))
	for e in [[1470.0, -86.0, 74.0, 15.0], [1712.0, -236.0, 96.0, 26.0], [760.0, -196.0, 60.0, 18.0], [2236.0, -120.0, 66.0, 14.0], [2930.0, -74.0, 58.0, 13.0], [150.0, -120.0, 70.0, 16.0]]:      # 패인 데 고인 빗물
		k.mark(Kit.K.POOL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.020, 0.022, 0.024), 0.95)
	for e in [[2560.0, -120.0, 120.0, 60.0], [1100.0, -260.0, 190.0, 60.0], [1960.0, -300.0, 150.0, 60.0]]:      # 하얗게 내려앉은 콘크리트 가루
		k.mark(Kit.K.BLEACH, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.170, 0.160, 0.146), 0.55)

# ── 발판 ─────────────────────────────────────────────────────

func _walks() -> void:
	for i in [0, 2, 4, 6, 7]:
		ru.remnant(decks[i].x, decks[i].y, decks[i].z, GROUND, STAND)
	for i in [1, 3, 5]:
		_staging(decks[i])

# 비계 하나. 널은 한 장의 폭이 8px 라 저마다 윗면을 갖지 못하므로 한 덩어리에 깔고, 널 밑에 숨는 가로대는 그림자만 남긴다.
# 뒷기둥의 위쪽과 난간은 널보다 뒤에 서므로 따로 접은 면에 담는다
func _staging(d: Vector3) -> void:
	const HIND: float = -37.6      # 뒷기둥의 깊이
	const TINT: Color = Color(0.150, 0.158, 0.164)
	var posts: Array = [d.x + 16.0, d.y - 16.0]
	var was: int = k._p.size()
	st.scaffold(d.x, d.y, GROUND, [d.z], STAND, 6.4, {"posts": posts, "boards": false, "top": -13.5, "tint": TINT})
	for i in range(was, k._p.size()):
		var b: AABB = k._bounds(k._p[i])
		if b.end.z < HIND + 8.0 and b.position.y > d.z and b.end.y < d.z + 8.0:
			k._p[i]["fold"] = Kit.UNSEEN
	k.mass(Vector3(d.x, d.z, HIND - 3.0), Vector3(d.y, d.z + 2.4, 6.0), {"sides": "tl"})
	st._boards(d.x, d.y, d.z, HIND - 3.0, 6.0, st.dice(Vector3(d.x, GROUND, 6.4)))
	st.lip(d.x, d.y, d.z, 3.2, 6.4)
	k.close()
	k.fold(Vector2(d.x + 8.0, HIND), Vector2(d.y - 8.0, HIND), d.z - 40.0, d.z, 1320.0)
	for x in posts:
		st.post(float(x), d.z - 36.0, d.z, HIND, 1.3, TINT)
	for up in [33.0, 17.2]:
		st.dull(Vector3(d.x + 11.0, d.z - float(up), HIND), Vector3(d.y - 11.0, d.z - float(up), HIND), 1.15)
	k.unfold()

# ── 빛 ───────────────────────────────────────────────────────

func _lights() -> void:
	st.tripod_lamp(LAMP.x, GROUND, LAMP.z, LAMP_TO, {"power": 8600.0, "group": G.WORK, "inner": 14.0, "outer": 36.0, "plug": st.generator(1722.0, GROUND, -150.0)})
	p.flood(HIGH, HIGH_TO, Vector2(30.0, 22.0), 1700.0, 20.0, 44.0, G.HIGH, st.AMBER, Parts.STEEL, Vector3(HIGH.x, ROOF - 8.0, HIGH.z))
	s.moonlight(Vector3(1600.0, 400.0, 0.0), Vector3(0.4, -0.9, 1.4), 0.28, G.SKY)
	st.skylight(0.0, WIDE, 400.0, 0.24, {"group": G.SKY})
	st.fill(-160.0, WIDE + 160.0, 60.0, 0.34, {"group": G.FILL})
	k.rect_light(Vector3(330.0, 380.0, 190.0), Vector3(300.0, 0.0, 0.0), Vector3(0.0, 190.0, 0.0), Vector3(0.0, 0.0, -1.0), Color(0.80, 0.88, 1.0), 0.42, 40.0, 80.0, G.FILL)      # 헐린 집의 방마다 드는 희미한 빛
