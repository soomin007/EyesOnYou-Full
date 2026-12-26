extends RefCounted

# 중앙 배선실. 최종 보스전 시험판의 무대이고 막 5 다(docs/design/final_boss.md).
# 시설의 모든 케이블이 이 갱으로 내려온다. 버려진 옛 모델은 지금도 그 케이블에 매달려 있다.
#
# 구도는 이렇다. 날실처럼 내려온 케이블이 정수리에서 모였다가 두건처럼 갈라져 양옆에서 묶이고, 가운데가 비어 있다.
# 소실점(640, 170)이 보스의 얼굴 자리(640, 188)와 거의 겹치므로, 앞뒤로 뻗은 것(점검교, 케이블 선반, 갱을 두른 통로)은 모두 그 빈자리를 가리킨다.
#
# 카메라가 움직이지 않는 방이라 한 장에 진짜 원근으로 담는다. 움직이는 것은 rig() 의 loose 에 적은 이름으로 따로 굽고 싸움의 코드가 놓는다.
# 앞뒤의 차례는 z 로 이렇다. 방 그림 -30, 보스의 고리와 천과 머리 -24 부터 -20, 물러난 손 -18, 기둥과 가새 POSTS(-15), 열차 -12, 추와 쇠줄 -10,
# 요원이 딛는 발판 OVER(-6), 가운데 발판 -4, 요원의 줄에 나온 손과 머리 1, 요원 2, 실과 매듭 4.
# 보스는 깊이 150 부터 170 에 떠 있으므로 그보다 앞에 있는 발판과 기둥을 뒷벽과 한 장에 그리면 앞뒤가 뒤집힌다. 그래서 셋으로 나눈다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Loom: GDScript = preload("res://tools/bake/parts/Loom.gd")

const GROUND: float = 596.0
const EDGE: float = 60.0            # 자갈의 앞 끝. 여기서 잘려 바닥 밑의 단면이 보인다
const RIM: float = -60.0            # 바닥이 끝나고 갱이 열리는 자리
const CUT: float = 22.0             # 끝 벽이 잘린 자리
const LEFT: float = 40.0            # 끝 벽의 안쪽 면
const RIGHT: float = 1240.0
const DOOR: float = 500.0           # 터널의 위 끝. 열차의 지붕(512)보다 12 높다
const HUB := Vector2(640.0, -690.0) # 갱의 가운데(x, z)
const SHAFT: float = 600.0
const LEVEL: float = 404.0          # 갱을 두른 통로와 점검교와 가운데 발판의 높이
const POSTS: int = -15              # 기둥과 가새를 그리는 z. 보스의 물러난 손보다 앞이고 열차보다 뒤다
const OVER: int = -6                # 요원이 딛는 발판과 난간을 그리는 z. 열차가 그 밑으로 지나간다

# 장치의 자리. 화면에서 (28, 565) 와 (62, 469) 와 (58, 373) 과 (60, 277) 에 보인다. 오른쪽은 640 을 축으로 뒤집은 자리다.
const VALVE := Vector3(13.8, 574.1, -30.0)
const SIGNAL := Vector3(62.0, 469.0, 0.0)
const BANK := Vector3(58.0, 373.0, -3.0)
const GUN := Vector3(60.0, 277.0, 0.0)
const WEIGHTS: Array = [440.0, 840.0]
const WHEEL := Vector2(418.0, 24.0) # 권양기 도르래의 가운데. 쇠줄은 여기서 22 오른쪽에서 내려온다
const VENTS: Array = [200.0, 440.0, 640.0, 840.0, 1080.0]
const TRAIN: Array = ["loco", "car_reel", "car_box", "car_tarp", "car_scrap"]
const YARD: float = 1500.0          # 열차를 떼어 놓고 짓는 거리. 저마다 420 씩 더 떨어진다

enum G { SKY = 1, FILL = 2, WORK = 4, DOOR = 8, LOW = 16, YARD = 32 }

var k: RefCounted = null
var c: RefCounted = null
var p: RefCounted = null
var map: Dictionary = MapData.room("route_core_recovery", 0)

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ (G.LOW | G.YARD), "fog_lights": G.SKY | G.DOOR,
		"fog": 0.00034, "fog_g": 0.35, "amb": Vector4(0.0035, 0.0037, 0.0040, 0.026),
		"fog_tint": Vector4(0.96, 0.985, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	var out: Dictionary = {
		"mid": {"scale": 2.0, "spp": 96, "far": 9000.0, "together": 0.02},
		"near": {"scale": 2.0, "spp": 80, "far": 9000.0},
		"over": {"scale": 2.0, "spp": 80, "far": 9000.0},
		"posts": {"scale": 2.0, "spp": 72, "far": 9000.0},
		"low": {"scale": 1.4, "spp": 64, "lights": G.LOW, "fog_lights": 0},
	}
	for i in 3:
		out["deck_%d" % i] = {"cast": Kit.MOVER << (i + 1)}
	for i in 9:
		out["chip_%d" % i] = {"cast": Kit.MOVER << 4}
	for i in 4:
		out["weight_chip_%d" % i] = {"cast": Kit.MOVER << 5}
	for who in TRAIN:
		out[who] = {"lights": G.YARD, "fog_lights": 0}
	return out

func beams() -> Array:
	return [{"name": "sky", "from": Vector3(640.0, -330.0, -420.0), "to": Vector3(640.0, 560.0, -420.0), "wide": 13.0, "fog": 0.0045, "fog_lights": G.SKY, "behind": -300.0, "near": -300.0, "stop": -640.0,
		"soft": [30.0, 180.0, 90.0], "order": [[-299.0, 1.0]]}]

func rig() -> Dictionary:
	var names: Array = ["weight_l", "weight_r", "rope", "rope_end", "sheave_l", "sheave_r", "gun_body_l", "gun_body_r", "gun_barrel_l", "gun_barrel_r", "wheel_l", "wheel_r"]
	for i in 3:
		names.append("deck_%d" % i)
	for i in 9:
		names.append("chip_%d" % i)
	for i in 4:
		names.append("weight_chip_%d" % i)
	return {"devices": [], "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 14.0, EDGE], "moves": [], "loose": names + TRAIN, "floors": {"over": OVER, "posts": POSTS}, "track": _track()}

# 게임의 열차 코드(scripts/gfx/TrainArt.gd)가 읽는 선로의 값. 두 레일의 가운데가 요원의 줄이다. 전조등은 [바닥에서의 높이, 깊이]로 적는다.
func _track() -> Dictionary:
	var long: Dictionary = {}
	for i in TRAIN.size():
		long[TRAIN[i]] = 176.0 if i == 0 else 160.0
	return {"z": 0.0, "half": Loom.WIDE, "roof": Loom.TALL, "link": 16.0, "long": long, "lamps": [[39.0, -21.0], [39.0, 21.0]]}

# 조각마다 기준점(노드를 놓는 자리)과, 게임에서 다니는 끝. 열차는 떼어 놓고 지었으므로 제자리로 돌아오는 거리를 적는다.
func spots() -> Dictionary:
	var out: Dictionary = {
		"weight_l": {"at": [WEIGHTS[0], 452.0], "moves": [[0.0, -202.0], [0.0, 0.0], [0.0, 92.0]]},
		"weight_r": {"at": [WEIGHTS[1], 452.0], "moves": [[0.0, -202.0], [0.0, 0.0], [0.0, 92.0]]},
		"rope": {"at": [WEIGHTS[0], WHEEL.y], "moves": [[0.0, 0.0], [400.0, 0.0]]},
		"rope_end": {"at": [WEIGHTS[0], 120.0], "moves": [[0.0, -60.0], [0.0, 200.0], [400.0, -60.0], [400.0, 200.0]]},
		"sheave_l": {"at": [WHEEL.x, WHEEL.y]}, "sheave_r": {"at": [1280.0 - WHEEL.x, WHEEL.y]},
	}
	for s in ["l", "r"]:
		var left: bool = s == "l"
		out["gun_body_%s" % s] = {"at": [GUN.x if left else 1280.0 - GUN.x, GUN.y]}
		out["gun_barrel_%s" % s] = {"at": [GUN.x if left else 1280.0 - GUN.x, GUN.y]}
		out["wheel_%s" % s] = {"at": [VALVE.x if left else 1280.0 - VALVE.x, VALVE.y]}
	for i in 3:
		out["deck_%d" % i] = {"at": [640.0, LEVEL]}
	for i in 9:
		var at: Vector2 = _chip_at(i)
		out["chip_%d" % i] = {"at": [at.x, at.y], "moves": [[0.0, 0.0], [0.0, 120.0], [0.0, 260.0]]}
	for i in 4:
		var on: Vector2 = _scrap_at(i)
		out["weight_chip_%d" % i] = {"at": [on.x, on.y], "moves": [[0.0, 0.0], [0.0, 110.0], [400.0, 0.0], [400.0, 110.0]]}
	for i in TRAIN.size():
		var dx: float = _yard(i)
		out[TRAIN[i]] = {"at": [640.0 + dx, GROUND], "moves": [[-dx - 760.0, 0.0], [-dx - 330.0, 0.0], [-dx, 0.0], [-dx + 330.0, 0.0], [-dx + 760.0, 0.0]]}
	return out

func _yard(i: int) -> float:
	return YARD + 420.0 * float(i)

# 조각의 기준점. 돌 때의 축이 된다
func _chip_at(i: int) -> Vector2:
	if i < 6:
		var e: Array = Loom.CHIPS[i]
		return Vector2((float(e[0]) + float(e[1])) * 0.5, LEVEL + 13.0)
	return [Vector2(626.0, 412.0), Vector2(646.0, 424.0), Vector2(612.0, 434.0)][i - 6]

func _scrap_at(i: int) -> Vector2:
	return Vector2(float(WEIGHTS[0]), 452.0) + ([Vector2(-25.0, 26.0), Vector2(24.0, 26.0), Vector2(-1.0, 13.0), Vector2(-2.0, 39.0)][i] as Vector2)

func build(kit: RefCounted) -> void:
	k = kit
	c = Loom.new(kit)
	c.hue = Color(0.955, 0.985, 1.02)
	p = c.p
	_floor()
	_ends()
	_decks()
	_devices()
	_section()
	k.zone = "mid"
	k.card(-300.0)
	_shaft()
	_warp()
	k.uncard()
	_lights()
	_moving()

# ── 바닥과 단면 ────────────────────────────────────────────

func _floor() -> void:
	k.zone = "near"
	k.mass(Vector3(-160.0, GROUND, RIM), Vector3(1440.0, GROUND + 14.0, EDGE), {"sides": "t", "look": "floor", "tol": 7.0})
	k.block(Vector3(-160.0, GROUND + 2.0, RIM), Vector3(1440.0, GROUND + 14.0, EDGE), Kit.M.GRAVEL, {"tint": Color(0.130, 0.130, 0.130), "b": Vector4(0.8, 5.0, 0.0, 1.0), "seed": 11})
	var d: RandomNumberGenerator = c.dice(Vector3(1.0, GROUND, 2.0))
	var x: float = -150.0
	while x < 1430.0:
		k.block(Vector3(x - 4.5, GROUND + 0.6, -43.0), Vector3(x + 4.5, GROUND + 6.0, 43.0), Kit.M.CONCRETE, {"tint": c._dye(Loom.STONE * 0.42), "r": 0.6, "takes": true})
		x += 19.2
	# 두 레일 사이에 깐 디딤판. 요원이 걷는 줄이라 둘레의 자갈보다 밝다
	x = -152.0
	while x < 1430.0:
		var to: float = x + d.randf_range(62.0, 104.0)
		k.block(Vector3(x, GROUND - 0.6 + d.randf_range(-0.3, 0.5), -19.0), Vector3(to - 1.4, GROUND + 5.0, 19.0), Kit.M.CONCRETE, {"tint": c._dye(Loom.STONE * d.randf_range(0.72, 0.94)), "b": Vector4(0.0, 0.0, 0.7, 0.75), "r": 0.8, "takes": true, "seed": int(x) & 255})
		x = to
	for z in [-24.0, 24.0]:
		k.block(Vector3(-160.0, GROUND - 1.4, float(z) - 3.0), Vector3(1440.0, GROUND, float(z) + 3.0), Kit.M.RUST, {"tint": Loom.RUSTY})
		k.block(Vector3(-160.0, GROUND - 5.6, float(z) - 1.4), Vector3(1440.0, GROUND - 1.0, float(z) + 1.4), Kit.M.STEEL, {"tint": Color(0.42, 0.42, 0.43), "r": 0.4, "b": Vector4(0.35, 0.0, 0.0, 0.0)})
	for e in VENTS:
		var heavy: bool = float(e) in WEIGHTS
		c.vent(float(e), GROUND, heavy)
		if heavy:
			for q in [[-52.0, 6.0, 15.0], [50.0, -8.0, 17.0], [-46.0, -12.0, 12.0]]:
				k.mark(Kit.K.CRACK, Vector3(float(e) + float(q[0]), GROUND - 0.6, float(q[1])), Vector2(float(q[2]), 9.0), Kit.F.TOP, Color(0.01, 0.01, 0.01), 1.0, Vector4(float(q[0]), 0.0, 0.0, 0.0))
	k.close()
	# 전기를 나르는 셋째 레일. 자기 애자 위에 얹혀 요원의 줄 앞을 달린다
	k.card(47.0)
	k.block(Vector3(44.0, GROUND - 7.0, 44.0), Vector3(1236.0, GROUND - 4.0, 50.0), Kit.M.STEEL, {"tint": Loom.COPPER * 0.9, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	k.block(Vector3(44.0, GROUND - 4.4, 45.8), Vector3(1236.0, GROUND - 1.6, 48.2), Kit.M.PAINT, c.iron(0.9))
	x = 62.0
	while x < 1230.0:
		k.put(Kit.S.CYL, Vector3(x, GROUND + 0.6, 47.0), Vector3(3.6, 2.6, 3.6), Kit.M.PAINT, {"tint": Color(0.210, 0.185, 0.160), "wear": 0.0, "r": 1.0, "b": Vector4(0.1, 0.0, 0.25, 0.0)})
		k.put(Kit.S.CYL, Vector3(x, GROUND - 0.2, 47.0), Vector3(4.8, 0.8, 4.8), Kit.M.PAINT, {"tint": Color(0.170, 0.150, 0.130), "wear": 0.0, "r": 0.6, "b": Vector4(0.1, 0.0, 0.25, 0.0)})
		x += d.randf_range(74.0, 118.0)
	k.uncard()

# 바닥 밑의 단면. 양쪽 밸브에서 온 증기 본관이 분출구마다 가지를 올린다. 아래로 갈수록 어두워져 화면 끝에서 검게 사라진다.
func _section() -> void:
	k.zone = "low"
	k.card(EDGE - 8.0)
	var stone: Dictionary = c.skin(c._dye(Loom.STONE * 0.62), Vector4(0.0, 0.0, 0.8, 0.8), 45)
	k.block(Vector3(-160.0, GROUND + 3.0, EDGE - 30.0), Vector3(1440.0, GROUND + 15.0, EDGE - 0.6), Kit.M.GRAVEL, {"tint": Color(0.130, 0.130, 0.130), "b": Vector4(0.8, 5.0, 0.0, 1.0), "seed": 12})
	k.block(Vector3(-160.0, GROUND + 14.0, EDGE - 40.0), Vector3(1440.0, GROUND + 29.0, EDGE - 2.0), Kit.M.CONCRETE, stone)
	k.block(Vector3(-160.0, GROUND + 29.0, 4.0), Vector3(1440.0, GROUND + 160.0, 10.0), Kit.M.CONCRETE, c.skin(c._dye(Loom.STONE * 0.20), Vector4(0.0, 0.0, 0.9, 0.8), 46))
	k.block(Vector3(-160.0, GROUND + 74.0, 8.0), Vector3(1440.0, GROUND + 160.0, EDGE - 4.0), Kit.M.CONCRETE, c.skin(c._dye(Loom.STONE * 0.12), Vector4(0.0, 0.0, 0.9, 0.9), 47))
	var d: RandomNumberGenerator = c.dice(Vector3(3.0, GROUND, 5.0))
	var x: float = -30.0
	while x < 1320.0:
		c.disc(Vector3(x, GROUND + 24.0, EDGE - 1.6), 1.3, 0.8, Kit.M.RUST, {"tint": Loom.RUSTY * 1.3})
		x += d.randf_range(15.0, 34.0)
	var main: float = GROUND + 50.0
	var pipe: Dictionary = {"tint": c._dye(Color(0.200, 0.198, 0.190)), "wear": 0.5, "bend": 14.0}
	c.run([Vector3(VALVE.x, GROUND + 20.0, 34.0), Vector3(VALVE.x, main, 34.0), Vector3(1280.0 - VALVE.x, main, 34.0), Vector3(1280.0 - VALVE.x, GROUND + 20.0, 34.0)], 8.0, pipe)
	for e in VENTS:
		c.run([Vector3(float(e), main - 6.0, 34.0), Vector3(float(e), GROUND + 27.0, 34.0)], 5.4, pipe)
		c.collar(Vector3(float(e), GROUND + 31.0, 34.0), 5.8, Vector3.UP, c._dye(Loom.IRON * 2.0), 5)
		c.collar(Vector3(float(e) - 14.0, main, 34.0), 8.4, Vector3.RIGHT, c._dye(Loom.IRON * 2.0), 6)
		c.collar(Vector3(float(e) + 14.0, main, 34.0), 8.4, Vector3.RIGHT, c._dye(Loom.IRON * 2.0), 6)
	for e in [112.0, 318.0, 536.0, 748.0, 968.0, 1172.0]:
		k.block(Vector3(float(e) - 3.0, main - 9.0, 20.0), Vector3(float(e) + 3.0, GROUND + 75.0, 44.0), Kit.M.PAINT, c.iron(1.2))
	for e in [[62.0, 9.0, 5, 24.0], [67.0, 6.0, 3, 41.0], [68.0, 5.0, 3, 16.0]]:
		var y: float = GROUND + float(e[0])
		c.sheaf([Vector3(-150.0, y, float(e[3])), Vector3(260.0, y + 3.0, float(e[3]) + 3.0), Vector3(610.0, y - 1.0, float(e[3]) - 3.0), Vector3(980.0, y + 3.0, float(e[3])), Vector3(1430.0, y, float(e[3]))], float(e[1]), int(e[2]), {"fine": 6, "twist": 0.6})
	k.uncard()

# ── 양 끝의 벽과 터널 ──────────────────────────────────────

func _ends() -> void:
	k.zone = "near"
	k.card(-19.0)
	var stone: Dictionary = c.skin(c._dye(Loom.STONE * 0.46), Vector4(262.0, 148.0, 0.7, 0.45), 61)
	for s in [-1.0, 1.0]:
		var w: float = float(s)
		var x: float = LEFT if w < 0.0 else RIGHT
		var out: float = x + 400.0 * w
		k.block(Vector3(minf(x, out), -500.0, RIM - 4.0), Vector3(maxf(x, out), DOOR, CUT), Kit.M.CONCRETE, stone)
		k.block(Vector3(minf(x, out), DOOR - 1.0, RIM - 4.0), Vector3(maxf(x, out), GROUND + 4.0, -42.0), Kit.M.CONCRETE, c.skin(c._dye(Loom.STONE * 0.30), Vector4(0.0, 0.0, 0.9, 0.7), 62))
		k.block(Vector3(minf(x + 0.5 * w, out), -500.0, CUT), Vector3(maxf(x + 0.5 * w, out), DOOR, CUT + 0.6), Kit.M.CONCRETE, {"tint": c._dye(Loom.STONE * 0.10), "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})
		# 벽의 잘린 모서리에 댄 쇠와, 터널의 위 끝에 두른 노란 빗금. 열차가 드나드는 자리다
		k.block(Vector3(minf(x + 3.0 * w, x - 1.2 * w), -500.0, CUT - 7.0), Vector3(maxf(x + 3.0 * w, x - 1.2 * w), DOOR, CUT + 1.0), Kit.M.PAINT, c.iron(1.5))
		k.block(Vector3(minf(x + 30.0 * w, x - 3.0 * w), DOOR - 15.0, -58.0), Vector3(maxf(x + 30.0 * w, x - 3.0 * w), DOOR, CUT + 1.6), Kit.M.PAINT, {"tint": Loom.SAFETY * 0.72, "wear": 0.72, "r": 0.8, "takes": true, "b": Vector4(0.9, 0.0, 0.03, 0.1)})
		k.mark(Kit.K.HAZARD, Vector3(x - 3.0 * w, DOOR - 7.5, -18.0), Vector2(41.0, 7.5), Kit.F.SIDE, Loom.INK, 1.0, Vector4(15.0, 1.0, 0.0, 0.0))
		k.mark(Kit.K.HAZARD, Vector3(x + 13.0 * w, DOOR - 7.5, CUT + 1.6), Vector2(17.0, 7.5), Kit.F.WALL, Loom.INK, 1.0, Vector4(15.0, w, 0.0, 0.0))
		# 갱의 옆벽과 만나는 모서리에 세운 기둥
		k.bar(Kit.S.HBEAM, Vector3(x - 7.0 * w, -500.0, RIM - 4.0), Vector3(x - 7.0 * w, GROUND, RIM - 4.0), 7.0, 7.0, Kit.M.PAINT, c.iron(1.3, {"a": Vector4(1.6, 1.8, 0.0, 0.0)}))
	k.uncard()

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	k.zone = "posts"
	k.card(-46.0)
	for s in [-1.0, 1.0]:
		var w: float = float(s)
		# 기둥은 열차가 지나는 자리(z -34 부터 34 까지)보다 뒤에만 선다. 맨 위 발판의 밑에서 끝나므로 화면의 위쪽에는 세로줄이 없다
		c.column(640.0 + 404.0 * w, 322.0, GROUND, -53.0)
		c.column(640.0 + 268.0 * w, 322.0, GROUND, -53.0)
		c.column(640.0 + 530.0 * w, 508.0, GROUND, -53.0, 0.9)
		k.bar(Kit.S.BOX, Vector3(640.0 + 404.0 * w, 344.0, -55.0), Vector3(640.0 + 268.0 * w, 494.0, -55.0), 2.2, 1.6, Kit.M.PAINT, c.iron(0.9))
		k.bar(Kit.S.BOX, Vector3(640.0 + 268.0 * w, 344.0, -57.0), Vector3(640.0 + 404.0 * w, 494.0, -57.0), 2.2, 1.6, Kit.M.PAINT, c.iron(0.9))
	k.uncard()
	k.zone = "over"
	k.card(-46.0)
	p.railing(98.0, 318.0, 500.0, -48.0, 35.0, 55.0, c._dye(Loom.IRON * 0.8), 1.4)
	p.railing(962.0, 1182.0, 500.0, -48.0, 35.0, 44.0, c._dye(Loom.IRON * 0.8), 1.4)
	p.railing(232.0, 378.0, 308.0, -48.0, 35.0, 48.0, c._dye(Loom.IRON * 0.8), 1.4)
	p.railing(902.0, 1048.0, 308.0, -48.0, 35.0, 48.0, c._dye(Loom.IRON * 0.8), 1.4)
	k.put(Kit.S.LADDER, Vector3(296.0, 406.0, -46.0), Vector3(8.0, 97.0, 1.4), Kit.M.PAINT, c.iron(1.6, {"a": Vector4(10.0, 1.4, 0.9, 0.0)}))
	k.uncard()
	k.card(-1.0)
	c.ledge(230.0, 380.0, 308.0, [[236.0, 372.0], [372.0, 372.0]])
	c.ledge(900.0, 1050.0, 308.0, [[908.0, 372.0], [1044.0, 372.0]])
	c.ledge(40.0, 170.0, LEVEL, [])
	c.ledge(1110.0, 1240.0, LEVEL, [])
	# 위 발코니는 벽에 박힌 뿌리와, 끝을 벽 위로 당기는 쇠막대가 붙든다. 밑에 까치발을 두면 신호함을 가린다
	for s in [-1.0, 1.0]:
		k.bar(Kit.S.CYL, Vector3(640.0 + 596.0 * float(s), 316.0, -46.0), Vector3(640.0 + 476.0 * float(s), LEVEL + 2.0, -46.0), 1.8, 1.8, Kit.M.PAINT, c.iron(1.6))
	k.uncard()
	k.card(0.0)
	c.balcony(96.0, 320.0, 500.0, GROUND, [110.0, 236.0])
	c.balcony(960.0, 1184.0, 500.0, GROUND, [1044.0, 1170.0])
	k.uncard()

# ── 장치의 붙박이 ──────────────────────────────────────────

# 밸브와 신호함과 포탑과 변압기. 게임이 쏘아 맞히고 불을 켜는 자리와 맞아야 하므로 Sill 이 물리지 않게 적어 둔다(Devices.place 와 같은 표시다).
func _devices() -> void:
	var from: Array[int] = [k._p.size(), k.masses.size(), k._k.size(), k._l.size()]
	k.zone = "near"
	k.card(-17.0)
	for s in [-1.0, 1.0]:
		var w: float = float(s)
		c.valve_body(_side(VALVE, w), -42.0, GROUND, -w)
		c.signal_box(_side(SIGNAL, w), GROUND, -44.0)
		c.gun_mount(_side(GUN, w), LEFT if w < 0.0 else RIGHT, -w)
		# 변압기에서 내려온 굵은 전선이 벽의 잘린 면을 타고 셋째 레일로 간다
		c.run([_side(Vector3(41.0, 392.0, -24.0), w), _side(Vector3(7.0, 392.0, 26.0), w), _side(Vector3(7.0, GROUND + 6.0, 26.0), w)], 2.6, {"tint": c._dye(Loom.CORD * 1.7), "mat": Kit.M.RUBBER})
		for y in [430.0, 471.0]:
			k.block(_side(Vector3(3.0, float(y), 24.0), w) - Vector3(1.0, 2.0, 2.0), _side(Vector3(11.0, float(y), 24.0), w) + Vector3(1.0, 2.0, 5.0), Kit.M.PAINT, c.iron(1.6)) if w < 0.0 else k.block(_side(Vector3(11.0, float(y), 24.0), w) - Vector3(1.0, 2.0, 2.0), _side(Vector3(3.0, float(y), 24.0), w) + Vector3(1.0, 2.0, 5.0), Kit.M.PAINT, c.iron(1.6))
	k.uncard()
	# 변압기는 위 발코니를 딛고 서 있으므로 발판과 같은 층에 그린다
	k.zone = "over"
	k.card(-17.0)
	for s in [-1.0, 1.0]:
		c.bank(_side(BANK, float(s)), LEVEL, 17.0)
	k.uncard()
	k.zone = "near"
	# 추의 권양기. 도르래는 돌아가므로 따로 굽고, 여기에는 그것을 문 뺨과 천장의 보만 둔다
	k.card(-8.0)
	for s in [-1.0, 1.0]:
		var at: Vector3 = _side(Vector3(WHEEL.x, WHEEL.y, 0.0), float(s))
		k.block(at + Vector3(-70.0, -46.0, -16.0), at + Vector3(70.0, -30.0, 16.0), Kit.M.PAINT, c.iron(1.3))
		k.block(at + Vector3(-9.0, -40.0, -9.0), at + Vector3(9.0, 9.0, -6.0), Kit.M.PAINT, c.iron(1.7, {"r": 3.0}))
		k.block(at + Vector3(-31.0, -26.0, -20.0), at + Vector3(31.0, 2.0, -10.0), Kit.M.PAINT, c.iron(1.1, {"r": 2.0}))
	k.uncard()
	k.set_meta("placed", [from, [k._p.size(), k.masses.size(), k._k.size(), k._l.size()]])

# 왼쪽의 자리를 오른쪽으로 뒤집는다. w 가 -1 이면 그대로다
func _side(at: Vector3, w: float) -> Vector3:
	return at if w < 0.0 else Vector3(1280.0 - at.x, at.y, at.z)

# ── 갱과 케이블 ────────────────────────────────────────────

func _shaft() -> void:
	c.well(HUB, SHAFT, RIM - 2.0, -900.0, 1900.0, [[-262.0, 44.0, 24.0], [-22.0, 26.0, 30.0], [LEVEL, 34.0, 46.0], [760.0, 44.0, 30.0], [1130.0, 44.0, 30.0], [1500.0, 50.0, 30.0]], 0.25)
	c.gallery(HUB, SHAFT, LEVEL, 42.0, RIM - 14.0)
	c.bridge(640.0, 46.0, LEVEL, HUB.y - SHAFT + 40.0, RIM + 3.0)
	c.far_gate(640.0, LEVEL, HUB.y - SHAFT + 6.0, G.DOOR)
	c.swags(LEFT, 1.0, 62.0, -650.0, RIM - 10.0, [[7.0, 0.0, 4.4, 0.9, 13.0], [16.0, 1.0, 3.0, 1.5, 24.0], [11.0, 0.0, 2.2, 0.7, 34.0]])
	c.swags(LEFT, 1.0, 212.0, -650.0, RIM - 10.0, [[6.0, 0.0, 3.4, 1.2, 9.0], [13.0, 1.0, 2.4, 0.8, 22.0]])
	c.swags(RIGHT, -1.0, 100.0, -650.0, RIM - 10.0, [[7.0, 0.0, 5.0, 0.8, 16.0], [16.0, 1.0, 3.2, 1.3, 30.0]])
	c.swags(RIGHT, -1.0, 262.0, -650.0, RIM - 10.0, [[6.0, 0.0, 3.0, 1.0, 12.0], [12.0, 1.0, 2.0, 1.6, 20.0], [9.0, 0.0, 2.4, 0.7, 29.0]])

func _warp() -> void:
	c.hood(640.0, -1.0, [[21.0, 10, 0.0], [7.0, 3, 6.0], [12.0, 6, -5.0], [4.5, 1, 9.0], [18.0, 8, 0.0], [9.0, 5, -8.0], [4.0, 1, 5.0], [15.0, 4, 8.0], [6.0, 3, -6.0], [11.0, 7, 4.0], [20.0, 11, -4.0], [5.0, 2, 14.0], [10.0, 5, 22.0]])
	c.hood(640.0, 1.0, [[18.0, 5, 4.0], [11.0, 6, -5.0], [5.0, 2, 8.0], [15.0, 8, 0.0], [4.0, 1, -7.0], [12.0, 6, 6.0], [21.0, 11, -3.0], [6.0, 3, 9.0], [9.0, 3, -4.0], [16.0, 8, 3.0], [4.5, 1, -8.0], [13.0, 7, 10.0], [7.0, 4, 26.0]])
	# 장막에 들지 않은 가는 줄들. 늘어진 정도가 저마다 다르다
	for e in [
		[Vector3(400.0, -60.0, -520.0), Vector3(250.0, 40.0, -430.0), Vector3(66.0, 58.0, -330.0), 2.0], [Vector3(330.0, -80.0, -600.0), Vector3(214.0, 150.0, -520.0), Vector3(62.0, 224.0, -420.0), 1.6],
		[Vector3(900.0, -60.0, -540.0), Vector3(1060.0, 90.0, -450.0), Vector3(1216.0, 100.0, -300.0), 2.4], [Vector3(960.0, -80.0, -620.0), Vector3(1090.0, 236.0, -560.0), Vector3(1220.0, 292.0, -460.0), 1.5],
		[Vector3(210.0, -120.0, -700.0), Vector3(196.0, 260.0, -690.0), Vector3(230.0, 1200.0, -700.0), 3.0], [Vector3(1120.0, -120.0, -760.0), Vector3(1098.0, 300.0, -750.0), Vector3(1070.0, 1200.0, -740.0), 2.2],
	]:
		c.sheaf([e[0], e[1], e[2]], float(e[3]), 1, {"fine": 12, "tone": 1.1})

# ── 빛 ────────────────────────────────────────────────────

func _lights() -> void:
	k.zone = "near"
	k.rect_light(Vector3(640.0, -820.0, -660.0), Vector3(280.0, 0.0, 0.0), Vector3(0.0, 0.0, 280.0), Vector3(0.0, 1.0, 0.10), Color(0.95, 0.985, 1.0), 9.0, 30.0, 64.0, G.SKY)
	c.fill(-100.0, 1380.0, -60.0, 0.22, {"group": G.FILL, "col": Color(0.95, 0.985, 1.0)})
	k.zone = "over"
	for e in [[305.0, 331.0, 44.0], [975.0, 331.0, 44.0], [131.0, 425.0, 25.0], [1149.0, 425.0, 25.0]]:
		p.tube(Vector3(float(e[0]), float(e[1]), 2.0), float(e[2]), 5.0, G.WORK, Loom.GLARE)
	k.zone = "near"
	for s in [-1.0, 1.0]:
		k.rect_light(_side(Vector3(14.0, DOOR + 3.0, -14.0), float(s)), Vector3(12.0, 0.0, 0.0), Vector3(0.0, 0.0, 5.0), Vector3(0.0, 1.0, -0.3), Loom.GLARE, 9.0, 46.0, 80.0, G.WORK)
	# 바닥 밑의 단면은 요원의 줄보다 어두워야 하고, 폰에서 보이는 아래 끝(y 740)에서는 그 밑의 검은 바탕에 이어져야 한다. 그래서 빛을 위쪽에 바짝 대어 밑으로 갈수록 약해지게 한다
	k.rect_light(Vector3(640.0, GROUND - 6.0, 126.0), Vector3(760.0, 0.0, 0.0), Vector3(0.0, 10.0, 6.0), Vector3(0.0, 0.50, -0.86), Color(0.90, 0.96, 1.0), 0.42, 60.0, 88.0, G.LOW)
	c.fill(YARD + 380.0, _yard(TRAIN.size()) + 640.0, -60.0, 0.38, {"group": G.YARD, "col": Color(0.95, 0.985, 1.0)})
	k.rect_light(Vector3(YARD + 1480.0, 120.0, 10.0), Vector3(1300.0, 0.0, 0.0), Vector3(0.0, 0.0, 60.0), Vector3(0.0, 1.0, -0.05), Loom.GLARE, 1.5, 50.0, 84.0, G.YARD)

# ── 움직이는 조각 ──────────────────────────────────────────

func _piece(who: String, bit: int = Kit.MOVER) -> void:
	k.zone = "near"
	k.sprite = who
	k.kind = bit

func _moving() -> void:
	for i in 2:
		_piece("weight_%s" % ["l", "r"][i])
		c.weight(Vector3(float(WEIGHTS[i]), 452.0, 0.0), 38.0, 52.0, 20.0)
	_piece("rope")
	p.rope(Vector3(float(WEIGHTS[0]), WHEEL.y, 0.0), Vector3(float(WEIGHTS[0]), WHEEL.y + 300.0, 0.0), 2.2, Color(0.17, 0.17, 0.17))
	for s in [-1.0, 1.0]:
		var w: float = float(s)
		var end: String = "l" if w < 0.0 else "r"
		_piece("sheave_%s" % end)
		k.put(Kit.S.SHEAVE, _side(Vector3(WHEEL.x, WHEEL.y, 0.0), w), Vector3(22.0, 22.0, 3.4), Kit.M.PAINT, c.iron(2.2, {"a": Vector4(4.0, 1.4, 4.6, 5.0), "wear": 0.6}))
		_piece("gun_body_%s" % end)
		k.card(0.0)
		c.gun_body(_side(GUN, w), -w)
		k.uncard()
		_piece("gun_barrel_%s" % end)
		k.card(0.0)
		c.gun_barrel(_side(GUN, w), -w)
		k.uncard()
		_piece("wheel_%s" % end)
		k.card(VALVE.z)
		c.handwheel(_side(VALVE, w), 19.0)
		k.uncard()
	for i in 3:
		_piece("deck_%d" % i, Kit.MOVER << (i + 1))
		k.card(0.0)
		c.mid_deck(500.0, 780.0, LEVEL, i)
		k.uncard()
	for i in 9:
		_piece("chip_%d" % i, Kit.MOVER << 4)
		k.card(0.0)
		if i < 6:
			c.deck_chip(i, LEVEL)
		else:
			c.deck_bit(i - 6, _chip_at(i))
		k.uncard()
	_piece("rope_end")
	k.card(0.0)
	c.rope_end(Vector3(float(WEIGHTS[0]), 120.0, 0.0))
	k.uncard()
	for i in 4:
		_piece("weight_chip_%d" % i, Kit.MOVER << 5)
		k.card(0.0)
		c.weight_chip(i, Vector3(float(WEIGHTS[0]), 452.0, 0.0), 38.0, 52.0, 20.0)
		k.uncard()
	for i in TRAIN.size():
		k.away[TRAIN[i]] = Vector2(_yard(i), 0.0)
		_piece(str(TRAIN[i]))
		if i == 0:
			c.loco(640.0 + _yard(i), GROUND)
		else:
			c.wagon(i - 1, 640.0 + _yard(i), GROUND)
	k.sprite = ""
	k.kind = Kit.SOLID
