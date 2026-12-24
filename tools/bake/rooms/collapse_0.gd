extends RefCounted

# 붕괴 갱도(4막). 강재 버팀틀로 받친 긴 갱도이고, 왼쪽에서 무너지며 쫓아온다. 화면이 멈추지 않는 방이라 걷는 띠의 뒤에는 콘크리트 밑단만 둔다.
# 들어선 자리의 천장이 뚫려 위층 바닥이 설비를 실은 채 앞으로 기울어 내려왔고, 서둘러 세운 받침틀이 그 앞 끝을 떠받치고 있다. 그 틈으로 떨어지는 빛이 가장 밝다.
# 왼쪽은 버팀틀이 휘고 널이 빠지고 작업등이 깨져 있다. 오른쪽으로 갈수록 성하다가, 끝에서 다시 천장이 내려앉기 시작한다. 가운데에서 가로 갱도 하나가 깊이 들어간다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsHazard 의 route_collapse)에서 읽는다. 바닥은 y = 600 이다. 무너져 오는 흙벽은 게임이 그린다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Fall: GDScript = preload("res://tools/bake/parts/Fall.gd")

const NAME: String = "collapse_0"
const WIDE: float = 4200.0
const GROUND: float = 600.0
const EDGE: float = 9.0
const X0: float = -300.0
const X1: float = 4500.0
const OPEN: Array = [[352.0, 742.0], [3664.0, 3972.0]]      # 천장이 뚫린 두 자리
const CROSS: Vector2 = Vector2(2130.0, 2370.0)              # 가로 갱도의 어귀
const DEEP: float = -1900.0
const HEAD: float = 3992.0          # 출구가 난 격벽의 왼쪽 면
const SETS: Array = [84.0, 306.0, 790.0, 1052.0, 1352.0, 1668.0, 1904.0, 2114.0, 2386.0, 2652.0, 2934.0, 3226.0, 3476.0, 3630.0]      # 버팀틀의 자리
const LAMPS: Array = [[172.0, 262.0, 0.0], [930.0, 250.0, 0.0], [1212.0, 254.0, 700.0], [1520.0, 250.0, 1000.0], [1790.0, 256.0, 1250.0], [2040.0, 250.0, 0.0], [2520.0, 252.0, 1500.0], [2800.0, 250.0, 1500.0], [3084.0, 254.0, 1500.0], [3352.0, 250.0, 1300.0], [3560.0, 260.0, 0.0]]

# 16~128 은 작업등이 저마다 하나씩 쓴다(Common._own)
enum G { FILL = 1, FALL = 2, CROSS = 4, DOOR = 8, EARTH = 256, LATE = 512, LOW = 1024 }

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var f: RefCounted = null
var map: Dictionary = MapData.room("route_collapse", 0)
var placed: Array[String] = []
var floor_: int = -1
var glow: Array = []

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.CROSS | G.LOW,
		"fog": 0.00046, "fog_g": 0.42, "amb": Vector4(0.0070, 0.0072, 0.0075, 0.026),
		"fog_tint": Vector4(0.985, 0.99, 1.0, 0.0), "fog_room": Vector4(240.0, 1200.0, 0.32, 0.6),
	}

func zones() -> Dictionary:
	var on: int = 0xFFFF ^ G.EARTH
	return {
		"far": {"scale": 1.3, "spp": 96, "lights": on},
		"wall": {"scale": 1.3, "spp": 80, "lights": on},
		"near": {"scale": 1.5, "spp": 72, "lights": on},
		"earth": {"scale": 0.8, "spp": 64, "lights": G.EARTH},
	}

func beams() -> Array:
	return [
		{"name": "fall", "from": Vector3(600.0, -150.0, -64.0), "to": Vector3(706.0, GROUND, -64.0), "wide": 15.0, "fog_lights": G.FALL, "behind": -64.0, "eye": 640.0, "floor": 580.0, "soft": [0.0, 70.0, 30.0], "order": [[-64.0, 1.0]]},
		{"name": "late", "from": Vector3(3800.0, -150.0, -80.0), "to": Vector3(3760.0, GROUND, -80.0), "wide": 13.0, "fog_lights": G.LATE, "behind": -80.0, "eye": 3560.0, "floor": 576.0, "soft": [0.0, 70.0, 30.0], "order": [[-80.0, 1.0]]},
	] + glow

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

# 무너진 정도. 왼쪽 끝이 1 이고 가운데가 0 이며 오른쪽 끝에서 다시 오른다
static func hurt(x: float) -> float:
	return clampf(maxf(1.0 - x / 1900.0, (x - 3380.0) / 760.0), 0.0, 1.0)

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	f = Fall.new(kit)
	_shell()
	_cross()
	_holes()
	_sets()
	_right()
	_debris()
	_lights()
	f.ashen()
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, NAME)
	dev.stains(map, -240.0)

# ── 갱도의 몸 ────────────────────────────────────────────────

func _shell() -> void:
	k.zone = "wall"
	f.lagging([X0] + SETS.slice(0, 2) + [float(OPEN[0][0])], hurt)
	f.lagging([float(OPEN[0][1])] + SETS.slice(2) + [float(OPEN[1][0])], hurt, {"skip": [[CROSS.x - 16.0, CROSS.y + 16.0]]})
	f.lagging([float(OPEN[1][1]), HEAD + 40.0], hurt)
	f.footing(X0, CROSS.x)
	f.footing(CROSS.y, HEAD + 40.0)
	k.zone = "near"
	f.roof(X0, float(OPEN[0][0]))
	f.roof(float(OPEN[0][1]), float(OPEN[1][0]))
	f.roof(float(OPEN[1][1]), X1)
	k.zone = "earth"
	f.rockface(X0, float(OPEN[0][0]) - 4.0, -520.0, f.crown.x - 13.0, EDGE - 1.0, {"group": G.EARTH, "way": 1.0})
	f.rockface(float(OPEN[0][1]) + 4.0, float(OPEN[1][0]) - 4.0, -520.0, f.crown.x - 13.0, EDGE - 1.0, {"group": G.EARTH, "way": 1.0})
	f.rockface(float(OPEN[1][1]) + 4.0, X1, -520.0, f.crown.x - 13.0, EDGE - 1.0, {"group": G.EARTH, "way": 1.0})
	f.rockface(X0, X1, GROUND + 12.0, 880.0, EDGE - 1.0, {"group": G.EARTH, "tone": 0.9})
	k.zone = "near"
	floor_ = k.mass(Vector3(X0, GROUND, f.wall.y - 30.0), Vector3(X1, GROUND + 14.0, EDGE), {"sides": "t", "look": "floor", "hollow": true})
	k.block(Vector3(X0, GROUND, f.wall.y - 30.0), Vector3(X1, GROUND + 14.0, EDGE), Kit.M.FLOOR, {"tint": Color(0.150, 0.150, 0.149), "b": Vector4(150.0, 0.35, 0.0, 0.0), "takes": true, "seed": 67})
	f._lips(X0, X1, [], GROUND, 3.6, EDGE + 0.3, 0.14)
	k.close()

# ── 가로 갱도 ────────────────────────────────────────────────

func _cross() -> void:
	const TOP: float = 344.0
	k.zone = "far"
	k.solid(Vector3(CROSS.x - 90.0, GROUND + 0.2, DEEP), Vector3(CROSS.y + 90.0, GROUND + 14.0, f.wall.y - 29.0), Kit.M.CONCRETE, f.stone(0.36, {"wear": 0.9, "seed": 68}), {"sides": "t"})
	var cut: Array = [f.wall.y - 20.0, -560.0, -920.0, -1360.0, DEEP]
	for i in cut.size() - 1:
		for s in [-1.0, 1.0]:
			var x: float = CROSS.x if float(s) < 0.0 else CROSS.y
			var lo := Vector3(x - (70.0 if float(s) < 0.0 else 0.0), TOP, float(cut[i + 1]))
			var hi := Vector3(x + (0.0 if float(s) < 0.0 else 70.0), GROUND, float(cut[i]))
			k.mass(lo, hi, {"sides": "r" if float(s) < 0.0 else "l", "tol": 12.0})
			k.block(lo + Vector3(0.0 if float(s) < 0.0 else 5.4, 0.0, 0.0), hi - Vector3(5.4 if float(s) < 0.0 else 0.0, 0.0, 0.0), Kit.M.CONCRETE, {"tint": f.rock * 0.8, "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8)})
			var y: float = TOP + 6.0
			var j: int = 0
			while y < GROUND - 8.0:
				k.block(Vector3(x - (6.0 if float(s) < 0.0 else 0.0), y, lo.z + 3.0), Vector3(x + (0.0 if float(s) < 0.0 else 6.0), y + 26.0, hi.z - 3.0), Kit.M.BOARD, {"tint": f.boards * (0.72 + 0.10 * float((i * 5 + j * 3) % 4)), "wear": 0.6, "r": 0.8, "b": Vector4(0.0, 1.0, 0.5, 0.3), "seed": i * 40 + j})
				y += 29.0
				j += 1
			k.close()
	for z in [f.wall.y - 14.0, -560.0, -920.0, -1360.0]:      # 틀
		k.card(float(z) + 8.0)
		p.beam(Vector3(CROSS.x - 24.0, TOP + 6.0, float(z)), Vector3(CROSS.y + 24.0, TOP + 6.0, float(z)), 8.0, 8.0, f.steel, 0.78, 90.0, 1.5, 2.0)
		for x in [CROSS.x + 12.0, CROSS.y - 12.0]:
			p.beam(Vector3(float(x), GROUND, float(z)), Vector3(float(x), TOP + 14.0, float(z)), 8.0, 8.0, f.steel, 0.78, 0.0, 1.5, 2.0)
		k.uncard()
	k.solid(Vector3(CROSS.x - 60.0, TOP - 40.0, DEEP - 20.0), Vector3(CROSS.y + 60.0, GROUND + 10.0, DEEP), Kit.M.CONCRETE, f.stone(0.5, {"seed": 69}), {"sides": ""})
	# 레일과 세워 둔 광차
	k.solid(Vector3(CROSS.x + 30.0, GROUND - 1.0, DEEP), Vector3(CROSS.y - 30.0, GROUND + 1.0, -250.0), Kit.M.CONCRETE, f.stone(0.24, {"wear": 0.9, "seed": 70}), {"sides": "t"})
	for x in [2250.0 - 21.0, 2250.0 + 21.0]:
		k.solid(Vector3(float(x) - 2.4, GROUND - 5.0, DEEP), Vector3(float(x) + 2.4, GROUND, -252.0), Kit.M.STEEL, {"tint": Parts.BARE * 0.62, "r": 0.5}, {"sides": "tlr"})
	f.tub(2250.0, GROUND - 5.0, -700.0, f.ASH * 1.7)
	k.zone = "wall"      # 어귀 위의 벽
	k.solid(Vector3(CROSS.x - 20.0, f.wall.x - 6.0, f.wall.y - 30.0), Vector3(CROSS.y + 20.0, TOP + 2.0, f.wall.y - 2.0), Kit.M.CONCRETE, f.stone(0.5), {"sides": "b"})

# ── 뚫린 천장과 내려앉은 위층 ─────────────────────────────────

func _holes() -> void:
	const FLOOR_: float = 62.0      # 위층 바닥
	for e in OPEN:
		var a: float = float(e[0])
		var b: float = float(e[1])
		k.zone = "far"
		k.solid(Vector3(a - 60.0, FLOOR_, -760.0), Vector3(b + 60.0, FLOOR_ + 24.0, -324.0), Kit.M.CONCRETE, f.stone(0.55, {"seed": 74}), {"sides": "t"})
		k.solid(Vector3(a - 200.0, -560.0, -790.0), Vector3(b + 200.0, FLOOR_ + 4.0, -760.0), Kit.M.CONCRETE, f.stone(0.72, {"seed": 75, "b": Vector4(170.0, 120.0, 0.9, 0.6)}), {"sides": ""})
		k.zone = "wall"      # 무너져 드러난 암벽
		k.card(f.wall.y - 14.0)
		k.block(Vector3(a - 20.0, FLOOR_ + 20.0, f.wall.y - 60.0), Vector3(b + 20.0, f.kerb.x + 8.0, f.wall.y - 22.0), Kit.M.CONCRETE, {"tint": f.rock * 0.8, "wear": 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.8), "takes": true})
		var d: RandomNumberGenerator = f.dice(Vector3(a, b, 8.0))
		var y: float = FLOOR_ + 44.0
		while y < f.kerb.x - 10.0:
			var x: float = a - 10.0
			while x < b + 10.0:
				var w: float = d.randf_range(54.0, 130.0)
				var h: float = d.randf_range(24.0, 44.0)
				k.put(Kit.S.ROCK, Vector3(x + w * 0.5, y, f.wall.y - 20.0 + d.randf_range(-3.0, 3.0)), Vector3(w * 0.56, h, 11.0), Kit.M.CONCRETE, {"rot": Vector3(d.randf_range(-6.0, 6.0), 0.0, -9.0 + d.randf_range(-5.0, 5.0)), "tint": f.rock * d.randf_range(0.8, 1.5), "a": Vector4(7.0, 15.0, 0.0, 0.0), "r": 1.0, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.5), "takes": true})
				x += w
			y += 46.0
		k.uncard()
	k.zone = "near"
	# 왼쪽. 전동기와 배전함을 실은 채 내려온 바닥과 그것을 떠받친 받침틀
	var a: Dictionary = f.tray(378.0, 714.0, Vector2(66.0, -318.0), Vector2(296.0, -112.0))
	f.motor(a, 500.0, 176.0, 78.0, 38.0, f.ASH * 1.5)
	f.ride(a, 612.0, 690.0, 150.0, 196.0, 74.0, f.ASH * 1.8, 2)
	f.shore(392.0, 708.0, 312.0, -118.0, [436.0, 664.0], [0.0, 9.0])
	# 오른쪽. 막 내려앉기 시작한 바닥
	var b: Dictionary = f.tray(3694.0, 3946.0, Vector2(66.0, -318.0), Vector2(266.0, -168.0))
	f.ride(b, 3726.0, 3906.0, 120.0, 166.0, 66.0, f.ASH * 1.6, 4)
	k.card(-160.0)      # 위층에 걸린 쇠줄 둘이 앞 끝을 붙들고 있다
	for e in [[3716.0, 3708.0], [3926.0, 3938.0]]:
		k.bar(Kit.S.CYL, Vector3(float(e[0]), 262.0, -162.0), Vector3(float(e[1]), -540.0, -162.0), 1.5, 1.5, Kit.M.ROPE, {"tint": Parts.BARE * 0.5})
		k.put(Kit.S.BOX, Vector3(float(e[0]), 266.0, -162.0), Vector3(7.0, 6.0, 4.0), Kit.M.PAINT, f.iron(1.0))
	k.uncard()
	# 끊어져 늘어진 전선들
	for e in [[360.0, 40.0, 372.0, 214.0, -96.0], [728.0, 20.0, 722.0, 262.0, -100.0], [738.0, 30.0, 744.0, 176.0, -70.0], [3676.0, 30.0, 3684.0, 220.0, -90.0], [3962.0, 20.0, 3956.0, 246.0, -120.0]]:
		k.card(float(e[4]))
		p.rope(Vector3(float(e[0]), -540.0, float(e[4])), Vector3(float(e[0]), float(e[1]), float(e[4])), 1.3, f.SOOT)
		p.rope(Vector3(float(e[0]), float(e[1]), float(e[4])), Vector3((float(e[0]) + float(e[2])) * 0.5 + 3.0, (float(e[1]) + float(e[3])) * 0.5, float(e[4])), 1.3, f.SOOT)
		p.rope(Vector3((float(e[0]) + float(e[2])) * 0.5 + 3.0, (float(e[1]) + float(e[3])) * 0.5, float(e[4])), Vector3(float(e[2]), float(e[3]), float(e[4])), 1.3, f.SOOT)
		k.uncard()

# ── 버팀틀 ──────────────────────────────────────────────────

func _sets() -> void:
	k.zone = "near"
	var ok: Array = f.set_line()
	for i in SETS.size():
		var x: float = float(SETS[i])
		var r: float = hurt(x)
		if r < 0.12:
			f.steel_set(x)
			continue
		var s: float = 1.0 if i % 2 == 0 else -1.0
		var line: Array = []      # 휜 틀. 기둥은 가운데가 밀려 나오고 위는 옆으로 쏠렸다
		var foot_: Vector3 = ok[0]
		var knee: Vector3 = ok[1]
		var top: Vector3 = ok[2]
		var end: Vector3 = ok[3]
		line.append(foot_)
		line.append(foot_.lerp(knee, 0.55) + Vector3(13.0 * r * s, 0.0, 15.0 * r))
		line.append(knee + Vector3(-9.0 * r * s, 7.0 * r, 5.0 * r))
		line.append(knee.lerp(top, 0.55) + Vector3(-17.0 * r * s, 13.0 * r, 11.0 * r))
		line.append(top + Vector3(-20.0 * r * s, 11.0 * r, 5.0 * r))
		line.append(end + Vector3(-20.0 * r * s, 0.0, 0.0))
		f.steel_set(x, line, {"apart": x > 700.0 and x < 900.0})

# ── 오른쪽 끝. 출구가 난 격벽 ─────────────────────────────────

func _right() -> void:
	const Z: float = -16.0
	var door: float = (map["goal_pos"] as Vector2).x
	var c: Dictionary = f.stone(0.72, {"seed": 143, "b": Vector4(196.0, 112.0, 0.9, 0.7), "wear": 0.8})
	k.zone = "near"
	k.mass(Vector3(HEAD, f.crown.x - 2.0, f.wall.y - 20.0), Vector3(X1, GROUND, Z), {"sides": "l", "hollow": true})
	k.block(Vector3(HEAD, f.crown.x - 2.0, f.wall.y - 20.0), Vector3(door - 34.0, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door + 34.0, f.crown.x - 2.0, f.wall.y - 20.0), Vector3(X1, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door - 34.0, f.crown.x - 2.0, f.wall.y - 20.0), Vector3(door + 34.0, GROUND - 162.0, Z), Kit.M.CONCRETE, c)
	k.close()

# ── 잔해와 발판 ──────────────────────────────────────────────

func _debris() -> void:
	k.zone = "near"
	# 왼쪽 끝. 무너져 막힌 갱도
	f.spill(-150.0, -228.0, 250.0, 430.0, {"deep": 60.0, "bars": 5})
	f.spill(-170.0, -128.0, 220.0, 380.0, {"deep": 60.0, "bars": 5, "tone": 1.1})
	f.spill(-180.0, -62.0, 196.0, 320.0, {"deep": 44.0, "bars": 4, "tone": 0.9})
	f.spill(548.0, -226.0, 150.0, 84.0)
	f.spill(1204.0, -236.0, 116.0, 62.0, {"tone": 0.9})
	f.spill(3826.0, -232.0, 110.0, 58.0)
	for e in f.decks(map):
		var q: Vector3 = e
		f.slab(q.x, q.y, q.z, -44.0, 6.4, 0, {"thick": 13.0, "tint": f.STONE * 0.70, "bars": 3, "bite": 9.0})
		k.card(-22.0)
		p.beam(Vector3(q.x + 16.0, GROUND, -26.0), Vector3(q.x + 34.0, q.z + 13.0, -26.0), 6.0, 6.0, f.steel * 0.7, 0.4, 0.0, 1.3, 1.6)
		p.beam(Vector3(q.y - 13.0, GROUND, -26.0), Vector3(q.y - 36.0, q.z + 13.0, -26.0), 6.0, 6.0, f.steel * 0.7, 0.4, 0.0, 1.3, 1.6)
		k.uncard()
	# 금. 양 끝의 밑단과 격벽에 났다
	for e in [[250.0, 540.0, 62.0, 34.0, 74.0], [842.0, 534.0, 58.0, 30.0, -66.0], [1120.0, 530.0, 50.0, 26.0, 62.0], [3520.0, 536.0, 54.0, 28.0, 70.0], [3700.0, 540.0, 60.0, 32.0, -72.0], [3900.0, 532.0, 62.0, 30.0, 66.0]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), float(e[1]), f.kerb.y), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, float(e[4]))
	for e in [[4030.0, 210.0, 96.0, 40.0, 58.0], [4150.0, 330.0, 110.0, 44.0, -64.0], [4010.0, 470.0, 70.0, 30.0, 80.0]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), float(e[1]), -16.0), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, float(e[4]))
	# 경고판. 등 밑이라 글자를 검게 적었다
	k.zone = "wall"
	k.block(Vector3(2434.0, 364.0, f.wall.y - 2.0), Vector3(2606.0, 446.0, f.wall.y + 3.0), Kit.M.PLAIN, {"tint": Color(0.27, 0.27, 0.265), "r": 1.0, "wear": 0.6, "takes": true})
	k.letters("going", Vector3(2521.0, 392.0, f.wall.y + 3.0), 30.0, Kit.F.WALL, Color(0.006, 0.006, 0.006), 1.0)
	k.letters("leave", Vector3(2521.0, 426.0, f.wall.y + 3.0), 21.0, Kit.F.WALL, Color(0.006, 0.006, 0.006), 1.0)

# ── 빛 ───────────────────────────────────────────────────────

func _lights() -> void:
	k.zone = "near"
	f.festoon(LAMPS, 226.0, -168.0, glow, [[380.0, 700.0]])
	for e in [[172.0, 262.0, 0.0], [930.0, 740.0, 1.0]]:      # 천장이 무너질 때 끊긴 줄의 두 끝
		k.card(-168.0)
		var from := Vector3(float(e[0]), 226.0, -168.0)
		var hung := Vector3(float(e[1]), 250.0, -168.0)
		p.sag(from, hung, 12.0, 1.2, f.SOOT * 0.7)
		if float(e[2]) > 0.0:
			p.rope(hung, hung + Vector3(-7.0, 96.0, 0.0), 1.2, f.SOOT * 0.7)
		else:
			p.rope(hung, Vector3(150.0, 470.0, -168.0), 1.2, f.SOOT * 0.7)
			p.rope(Vector3(150.0, 470.0, -168.0), Vector3(112.0, 584.0, -168.0), 1.2, f.SOOT * 0.7)
		k.uncard()
	# 위층에서 떨어지는 빛
	k.rect_light(Vector3(600.0, -210.0, -120.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 22.0), Vector3(0.12, 1.0, 0.04), f.WHITE, 1400.0, 20.0, 38.0, G.FALL)
	k.rect_light(Vector3(3806.0, -210.0, -130.0), Vector3(26.0, 0.0, 0.0), Vector3(0.0, 0.0, 20.0), Vector3(-0.06, 1.0, 0.04), f.WHITE, 760.0, 18.0, 34.0, G.LATE)
	# 풍관. 오른쪽에서 와서 무너진 데서 뜯겨 있다
	f.duct(1716.0, 3650.0, Vector2(190.0, -124.0), 27.0, [1800.0, 2010.0, 2266.0, 2510.0, 2790.0, 3080.0, 3350.0, 3560.0])
	# 가로 갱도의 등 둘
	k.zone = "far"
	for z in [-470.0, -1080.0]:
		f.shade_lamp(Vector3(2250.0, 372.0, float(z)), 12.0, 900.0, 18.0, {"group": G.CROSS, "col": f.WHITE, "glass": Color(1.0, 0.975, 0.93), "shine": 9.0, "tint": f.ASH * 0.8, "rope": true, "inner": 54.0, "outer": 80.0})
	k.zone = "near"
	# 줄에서 떨어져 바닥에 구르는 작업등 하나. 아직 켜져 있어 들어선 자리의 밑단을 비춘다
	k.card(-236.0)
	k.put(Kit.S.CONE, Vector3(118.0, 588.0, -240.0), Vector3(12.0, 5.0, 12.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, -104.0), "tint": f.ASH * 0.9, "wear": 0.6, "a": Vector4(3.0, 12.0, 0.7, 0.0)})
	f.globe(Vector3(126.0, 589.0, -238.0), 5.0, true, {"glass": Color(1.0, 0.975, 0.93), "shine": 9.0})
	k.uncard()
	k.rect_light(Vector3(134.0, 584.0, -232.0), Vector3(0.0, 8.0, 0.0), Vector3(0.0, 0.0, 8.0), Vector3(1.0, -0.16, 0.10), f.WHITE, 260.0, 58.0, 86.0, G.LOW)
	st.fill(-160.0, WIDE + 160.0, 60.0, 0.60, {"group": G.FILL})
