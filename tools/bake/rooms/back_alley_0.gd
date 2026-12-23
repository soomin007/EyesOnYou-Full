extends RefCounted

# 외곽 진입로. SILO-7 의 외벽과 그 앞까지 들어찬 동네 사이에 난 좁은 뒷골목이다. 벽은 보는 쪽에 있어 화면에 나오지 않고, 보이는 것은 집들의 등이다.
# 도시는 이쪽으로 등을 돌리고 있다. 큰길을 보고 선 간판은 뼈대와 새는 빛만 보이고, 골목의 빛은 모두 사람이 사는 데서 새어 나온 것이다.
# 왼쪽은 밥 짓는 뒷문과 빨래가 있는 살림집이고, 오른쪽으로 갈수록 불이 꺼지다가 창을 막은 빈집을 지나 시설의 벽이 길을 막는다.
#     python tools/bake/bake.py shoot back_alley_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view back_alley_0 <그림.jpg> --cam "640,440;1147,440;1653,440;2160,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")

const ROOM: String = "back_alley_0"
const LEFT: float = -700.0                # 골목을 이어 놓는 양 끝. 카메라에는 보이지 않는다
const RIGHT: float = 3400.0
const GROUND: float = 600.0
const EDGE: float = 9.0
const TOP: float = -320.0                 # 위로 이어지는 벽이 끝나는 높이. 카메라가 닿지 않는다
const BACK: float = -134.0                # 벽돌집과 낮은 집과 시설 벽의 겉
const TILED: float = -150.0               # 타일집의 겉
const REAR: float = -560.0                # 집들이 큰길에 닿는 면
const ACROSS: float = -900.0              # 큰길 건너편 집들의 겉
const KERB: float = -166.0                # 골목 바닥의 뒤 끝

# 집들의 양 끝
const A1: float = 604.0                   # 벽돌집의 오른쪽 끝
const B0: float = 636.0                   # 타일집
const B1: float = 1176.0
const C0: float = 1296.0                  # 낮은 집
const C1: float = 1800.0
const D1: float = 2040.0                  # 빈집의 오른쪽 끝. 여기서부터 시설의 벽이다
const E0: float = 2600.0                  # 벽이 길을 막고 나오는 자리
const ROOF: float = 336.0                 # 낮은 집의 옥상
const ROOF_D: float = 262.0               # 빈집의 지붕

# 빛 묶음(비트)
enum G { SHUTTER = 1, WINDOW = 2, KITCHEN = 4, SKY = 8, SIGN = 16, STREET = 32, DOOR = 64, GLASS = 128, ATTIC = 256, LOW = 512, PASS = 1024, HAZE = 2048 }

const BRICK: Color = Color(0.118, 0.076, 0.060)
const TILE: Color = Color(0.30, 0.31, 0.29)
const RENDER: Color = Color(0.170, 0.160, 0.142)
const LAMP: Color = Color(1.0, 0.58, 0.28)

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_back_alley", 0)
var D: Array[Vector3] = []       # 발판들(왼쪽 끝, 오른쪽 끝, 밟는 윗면)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "lights": 0xFFFF ^ (G.LOW | G.HAZE), "fog_lights": G.SIGN | G.STREET,
		"fog": 0.00050, "fog_g": 0.40, "amb": Vector4(0.0036, 0.0058, 0.0098, 0.070),
		"fog_tint": Vector4(0.96, 0.97, 1.0, 0.0), "fog_room": Vector4(-400.0, 700.0, 0.0, 0.6),
	}

func zones() -> Dictionary:
	var out: Dictionary = {
		"deep": {"scale": 2.0, "spp": 64, "far": 9000.0, "together": 0.006},
		"mid": {"scale": 1.9, "spp": 64},
		"near": {"scale": 1.9, "spp": 64},
		"low": {"scale": 1.3, "spp": 64, "lights": G.SKY | G.LOW, "fog_lights": 0},
	}.merged(Night.zones())
	return out

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	s = Night.new(kit, GROUND)
	D = st.decks(map)
	_sky()
	k.zone = "deep"
	_street()
	k.zone = "mid"
	_sign()
	_roof()
	k.zone = "near"
	_floor()
	_brick_house()
	_tiled_house()
	_low_house()
	_empty_house()
	_facility()
	_decks()
	_wires()
	_under()
	_marks()
	_lights()

func dice(n: int) -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	d.seed = n * 7919 + 31
	return d

# ── 하늘과 먼 풍경 ──────────────────────────────────────────

func _sky() -> void:
	s.sky({"horizon": 330.0, "clouds": 0.7, "seed": 23, "top": Color(0.0012, 0.0020, 0.0036), "low": Color(0.0120, 0.0170, 0.0250), "glow": Color(0.0160, 0.0100, 0.0050), "reach": 130.0})
	s.city(500.0, 1900.0, 392.0, 60.0, 190.0, 0.86, {"seed": 9})

# 큰길. 건너편 집들의 겉과, 골목에서 틈으로 들여다보이는 길바닥
func _street() -> void:
	k.mass(Vector3(240.0, GROUND + 3.0, ACROSS - 10.0), Vector3(1700.0, GROUND + 12.0, REAR), {"sides": "t"})
	k.block(Vector3(240.0, GROUND + 3.0, ACROSS - 10.0), Vector3(1700.0, GROUND + 12.0, REAR), Kit.M.ASPHALT, {"tint": Color(0.070, 0.070, 0.072), "b": Vector4(0.95, 0.5, 0.6, 0.5), "seed": 31, "takes": true})
	k.close()
	for e in [[A1 - 6.0, B0 + 6.0], [B1 - 6.0, C0 + 6.0]]:      # 두 틈의 바닥
		k.mass(Vector3(float(e[0]), GROUND + 0.5, REAR), Vector3(float(e[1]), GROUND + 9.0, KERB), {"sides": "t"})
		k.block(Vector3(float(e[0]), GROUND + 0.5, REAR), Vector3(float(e[1]), GROUND + 9.0, KERB), Kit.M.ASPHALT, {"tint": Color(0.066, 0.066, 0.068), "b": Vector4(0.95, 0.8, 0.7, 0.5), "seed": 33, "takes": true})
		k.close()
	# 건너편의 두 집. 간판의 빛을 정면으로 받는다
	var stone: Dictionary = {"tint": Color(0.150, 0.138, 0.120), "b": Vector4(0.0, 0.0, 0.9, 0.5), "seed": 41, "r": 0.4, "takes": true}
	k.card(ACROSS)
	k.block(Vector3(980.0, -190.0, ACROSS - 60.0), Vector3(1560.0, GROUND + 3.0, ACROSS), Kit.M.CONCRETE, stone)
	k.block(Vector3(1560.0, 96.0, ACROSS - 60.0), Vector3(1830.0, GROUND + 3.0, ACROSS), Kit.M.BRICK, {"tint": BRICK * 1.1, "b": Vector4(0.0, 0.0, 0.8, 0.6), "seed": 42, "takes": true})
	k.block(Vector3(330.0, -60.0, ACROSS - 60.0), Vector3(860.0, GROUND + 3.0, ACROSS), Kit.M.CONCRETE, stone)
	var d: RandomNumberGenerator = dice(5)
	for col in 9:      # 건너편의 창. 몇 군데만 켜져 있다
		for row in 7:
			var x: float = 1018.0 + 62.0 * float(col) + (4.0 if col % 3 == 0 else 0.0)
			var y: float = -140.0 + 92.0 * float(row)
			if x > 1540.0 or d.randf() < 0.10:
				continue
			k.block(Vector3(x - 15.0, y - 21.0, ACROSS), Vector3(x + 15.0, y + 21.0, ACROSS + 1.4), Kit.M.PANE, {"tint": LAMP, "r": 0.1, "b": Vector4(0.34 if d.randf() < 0.16 else 0.0, 0.0, 0.8, 1.0 + float(d.randi() % 4))})
			k.block(Vector3(x - 19.0, y + 21.0, ACROSS), Vector3(x + 19.0, y + 25.0, ACROSS + 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6)})
	k.uncard()

# ── 간판의 뒷면 ─────────────────────────────────────────────

const SIGN := Rect2(1212.0, 52.0, 424.0, 204.0)      # 간판의 네모(게임 좌표)
const SIGN_Z: float = -470.0

# 낮은 집의 옥상에서 큰길을 보고 선 광고탑이다. 이쪽에서는 함석판의 등과 뼈대만 보인다. 앞으로 뻗은 팔 끝의 등이 앞면을 비추고, 그 빛이 위아래와 뜯긴 판으로 샌다.
func _sign() -> void:
	var r: Rect2 = SIGN
	var z: float = SIGN_Z
	var tint := Color(0.050, 0.053, 0.053)
	var d: RandomNumberGenerator = dice(77)
	k.card(z)
	var x: float = r.position.x
	var i: int = 0
	while x < r.end.x - 4.0:      # 판은 폭이 제각각이고, 두 장은 이음매가 벌어졌고 한 장은 떨어져 나갔다
		var to: float = minf(x + d.randf_range(44.0, 70.0), r.end.x)
		if r.end.x - to < 30.0:
			to = r.end.x
		var y: float = r.position.y
		var rows: Array = [0.36, 0.64] if i % 3 == 0 else ([0.58, 0.42] if i % 3 == 1 else [1.0])
		for n in rows.size():
			var h: float = r.size.y * float(rows[n])
			if not (i == 4 and n == 1):
				p.plate(Vector3(x + (1.5 if i == 2 else -0.4), y - 0.3, z - 10.0), Vector3(to + 0.4, y + h + 0.3 - (1.2 if i == 5 and n == 0 else 0.0), z - 8.4 + 0.5 * float(i % 2)), tint * d.randf_range(0.70, 1.20), 0.70)
			y += h
		x = to
		i += 1
	p.plate(Vector3(r.position.x - 2.0, r.position.y - 3.0, z - 11.0), Vector3(r.end.x + 2.0, r.position.y + 1.6, z - 5.0), tint * 0.8, 0.6, 1.0)      # 판을 두른 테
	p.plate(Vector3(r.position.x - 2.0, r.end.y - 1.6, z - 11.0), Vector3(r.end.x + 2.0, r.end.y + 3.0, z - 5.0), tint * 0.8, 0.6)
	var ribs: Array = [0.02, 0.19, 0.40, 0.60, 0.83, 0.98]
	for t in ribs:      # 뒤에서 판을 붙든 사다리꼴 틀. 아래로 이어져 옥상에 선다
		var rx: float = r.position.x + r.size.x * float(t)
		var foot: float = ROOF if rx > C0 + 4.0 else r.end.y + 16.0
		k.bar(Kit.S.HBEAM, Vector3(rx, r.position.y - 1.0, z), Vector3(rx, foot, z), 3.4, 3.4, Kit.M.PAINT, {"tint": tint * 0.62, "wear": 0.6, "a": Vector4(1.0, 0.9, 0.0, 0.0)})
	for t in [0.10, 0.50, 0.90]:
		var ry: float = r.position.y + r.size.y * float(t)
		k.bar(Kit.S.ANGLE, Vector3(r.position.x + 2.0, ry, z + 1.0), Vector3(r.end.x - 2.0, ry, z + 1.0), 2.8, 2.8, Kit.M.PAINT, {"tint": tint * 0.62, "wear": 0.6, "a": Vector4(0.9, 0.0, 0.0, 0.0)})
	for e in [[0.02, 0.19], [0.40, 0.19], [0.40, 0.60], [0.83, 0.60], [0.83, 0.98]]:      # 엇갈린 가새
		for q in [[0.10, 0.50], [0.50, 0.90]]:
			st.rod(Vector3(r.position.x + r.size.x * float(e[0]), r.position.y + r.size.y * float(q[1]), z + 3.0), Vector3(r.position.x + r.size.x * float(e[1]), r.position.y + r.size.y * float(q[0]), z + 3.0), 1.2, tint * 0.72)
	for e in [[0.275, 0.72, 17.0, 12.0], [0.70, 0.74, 13.0, 17.0], [0.755, 0.79, 8.0, 9.0]]:      # 등에 전기를 대는 상자
		var bx: float = r.position.x + r.size.x * float(e[0])
		var by: float = r.position.y + r.size.y * float(e[1])
		p.plate(Vector3(bx - float(e[2]), by - float(e[3]), z - 4.0), Vector3(bx + float(e[2]), by + float(e[3]), z + 7.0), tint * 1.7, 0.55)
	for e in [[0.275, 0.80, 0.40, 1.02, 10.0], [0.70, 0.84, 0.60, 1.04, 8.0], [0.275, 0.66, 0.70, 0.67, 18.0]]:
		p.sag(Vector3(r.position.x + r.size.x * float(e[0]), r.position.y + r.size.y * float(e[1]), z + 6.0), Vector3(r.position.x + r.size.x * float(e[2]), r.position.y + r.size.y * float(e[3]), z + 6.0), float(e[4]), 0.9)
	# 위로 뻗은 팔과 그 끝의 등. 하나는 꺼졌다
	for e in [[0.085, 1.0], [0.285, 0.8], [0.52, 1.0], [0.70, 0.0], [0.915, 0.9]]:
		var lx: float = r.position.x + r.size.x * float(e[0])
		var ly: float = r.position.y - 25.0
		st.rod(Vector3(lx, r.position.y + 4.0, z + 2.0), Vector3(lx, ly + 5.0, z + 2.0), 1.3, tint * 0.7)
		st.rod(Vector3(lx, ly + 6.0, z + 2.0), Vector3(lx - 7.0, ly, z - 12.0), 1.2, tint * 0.7)
		k.put(Kit.S.BOX, Vector3(lx - 7.0, ly, z - 14.0), Vector3(12.0, 4.4, 5.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, -4.0), "tint": tint * 0.8, "wear": 0.5, "r": 1.6})
		if float(e[1]) > 0.0:      # 갓 밑으로 보이는 유리
			k.put(Kit.S.BOX, Vector3(lx - 7.0, ly + 5.0, z - 14.0), Vector3(10.0, 1.0, 4.0), Kit.M.GLOW, {"rot": Vector3(0.0, 0.0, -4.0), "tint": LAMP, "b": Vector4(6.0 * float(e[1]), 0.0, 0.0, 0.0)})
	st.grating(C0 + 8.0, r.end.x + 10.0, r.end.y + 16.0, z - 2.0, z + 20.0, 2.6, tint * 0.6)      # 등을 갈러 다니는 좁은 길
	p.railing(C0 + 8.0, r.end.x + 10.0, r.end.y + 16.0, z + 18.0, 31.0, 47.0, tint * 0.8, 1.0, true)
	for e in [[0.40, 0.60], [0.98, 0.83]]:
		st.rod(Vector3(r.position.x + r.size.x * float(e[0]), ROOF - 3.0, z), Vector3(r.position.x + r.size.x * float(e[1]), r.end.y + 18.0, z), 1.3, tint * 0.7)
	k.uncard()

# ── 옥상 ────────────────────────────────────────────────────

func _roof() -> void:
	st.parapet(C0, C1 - 2.0, ROOF, BACK - 12.0, BACK, {"h": 20.0, "tint": RENDER * 0.72})
	# 옥탑방. 이 골목에서 가장 높은 데에 켜진 창이다
	st.machine_room(1668.0, 1790.0, ROOF, -430.0, -300.0, {"h": 88.0, "mat": Kit.M.BRICK, "tint": BRICK * 0.9, "mast": false})
	st.window(1712.0, ROOF - 46.0, -300.0, 34.0, 28.0, {"lit": 0.46, "style": 2.0, "spill": 5.0, "group": G.ATTIC, "panes": 2})
	st.door(1762.0, ROOF, -300.0, {"w": 26.0, "h": 62.0, "power": 0.0, "step": 2.0})
	# 물통
	var was: int = k._p.size()
	for e in [-15.0, 15.0]:
		k.bar(Kit.S.HBEAM, Vector3(1586.0 - 24.0, ROOF - 9.0, -330.0 + float(e)), Vector3(1586.0 + 24.0, ROOF - 9.0, -330.0 + float(e)), 3.0, 3.0, Kit.M.PAINT, {"tint": st.DEEP, "a": Vector4(0.8, 0.8, 0.0, 0.0)})
		for q in [-20.0, 20.0]:
			st.post(1586.0 + float(q), ROOF - 7.0, ROOF, -330.0 + float(e), 1.8, st.DEEP)
	k.put(Kit.S.CYL, Vector3(1586.0, ROOF - 38.0, -330.0), Vector3(23.0, 26.0, 23.0), Kit.M.PAINT, {"tint": Color(0.050, 0.068, 0.080), "wear": 0.25, "r": 5.0, "b": Vector4(0.5, 0.0, 0.0, 0.8)})
	for y in [-56.0, -46.0, -30.0, -20.0]:
		k.put(Kit.S.TUBE, Vector3(1586.0, ROOF + float(y), -330.0), Vector3(23.8, 1.1, 23.8), Kit.M.PAINT, {"tint": Color(0.044, 0.060, 0.070), "wear": 0.3, "a": Vector4(2.0, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, Vector3(1586.0, ROOF - 65.0, -330.0), Vector3(9.0, 2.4, 9.0), Kit.M.PAINT, {"tint": Color(0.040, 0.054, 0.064), "r": 1.0})
	st.settle(was)
	_laundry(1356.0, 1540.0, ROOF - 70.0, -226.0, ROOF)

# 두 기둥 사이의 빨랫줄. 마르지 않은 홑이불과 수건이 걸려 있다
func _laundry(x0: float, x1: float, y: float, z: float, foot: float) -> void:
	var was: int = k._p.size()
	for x in [x0, x1]:
		st.post(float(x), y - 6.0, foot, z, 1.5, st.DEEP * 1.2)
		st.rod(Vector3(float(x) - 9.0, y - 2.0, z), Vector3(float(x) + 9.0, y - 2.0, z), 1.0, st.DEEP * 1.2)
	p.sag(Vector3(x0, y - 2.0, z), Vector3(x1, y - 2.0, z), 7.0, 0.5)
	for e in [[0.09, 25.0, 46.0, Color(0.240, 0.230, 0.205)], [0.375, 11.0, 27.0, Color(0.100, 0.125, 0.150)], [0.51, 8.0, 33.0, Color(0.200, 0.110, 0.080)], [0.75, 28.0, 42.0, Color(0.215, 0.212, 0.200)]]:
		var c: float = lerpf(x0, x1, float(e[0]) + 0.05)
		var t: float = (c - x0) / (x1 - x0)
		var hang: float = y - 2.0 + 28.0 * t * (1.0 - t)
		k.put(Kit.S.CLOTH, Vector3(c, hang + float(e[2]) * 0.5, z), Vector3(float(e[1]), float(e[2]) * 0.5, 1.8), Kit.M.TARP, {"tint": e[3], "a": Vector4(8.0, 1.3, 0.0, 0.0), "r": 0.6})
	st.settle(was)

# ── 바닥 ────────────────────────────────────────────────────

func _floor() -> void:
	floor_ = k.mass(Vector3(LEFT, GROUND, KERB), Vector3(RIGHT, GROUND + 13.0, EDGE), {"sides": "t", "look": "floor"})
	k.block(Vector3(LEFT, GROUND, -116.0), Vector3(RIGHT, GROUND + 9.0, EDGE - 7.0), Kit.M.ASPHALT, {"tint": Color(0.072, 0.072, 0.074), "b": Vector4(0.94, 0.75, 0.62, 0.55), "seed": 21, "r": 0.6, "takes": true})
	k.block(Vector3(LEFT, GROUND + 0.5, KERB), Vector3(RIGHT, GROUND + 9.0, -116.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(0.0, 0.0, 1.0, 0.9), "wear": 0.6, "r": 0.4, "seed": 23, "takes": true})      # 집 앞에 덧바른 시멘트
	var d: RandomNumberGenerator = dice(3)
	var x: float = LEFT
	while x < RIGHT - 1.0:      # 경계석
		var to: float = minf(x + d.randf_range(30.0, 37.0), RIGHT)
		k.block(Vector3(x + 0.35, GROUND + d.randf_range(0.0, 0.5), EDGE - 7.0), Vector3(to - 0.35, GROUND + 13.0, EDGE), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * d.randf_range(0.66, 0.90), "r": 1.2, "wear": 0.8, "b": Vector4(0.0, 0.0, 0.7, 0.8)})
		x = to
	st.lip(LEFT, RIGHT, GROUND - 0.15, 3.0, EDGE + 0.25, 0.20)
	k.close()

# ── 벽돌집. 아래층은 셔터를 덜 내린 가게의 뒷문이다 ──────────

const SHUT := Rect2(500.0, 520.0, 92.0, 80.0)      # 셔터가 달린 구멍
const LIFT: float = 17.0                           # 셔터를 덜 내린 높이

func _brick_house() -> void:
	var skin: Dictionary = {"tint": BRICK, "b": Vector4(0.0, 0.0, 0.9, 0.7), "seed": 51, "wear": 0.0, "r": 0.0, "takes": true}
	var gate := Rect2(14.0, 486.0, 98.0, 114.0)
	var m: int = st.wall_with(LEFT, A1, TOP, GROUND, BACK, Kit.M.BRICK, skin, [gate, SHUT], BACK - REAR)
	k.face(m, "r", Vector3(-10.0, gate.position.y, REAR), Vector3(gate.position.x, GROUND, BACK), {"tol": 4.0})
	k.zone = "deep"
	k.mass(Vector3(0.0, GROUND + 0.5, REAR - 200.0), Vector3(126.0, GROUND + 9.0, KERB), {"sides": "t"})
	k.block(Vector3(0.0, GROUND + 0.5, REAR - 200.0), Vector3(126.0, GROUND + 9.0, KERB), Kit.M.ASPHALT, {"tint": Color(0.066, 0.066, 0.068), "b": Vector4(0.95, 0.8, 0.7, 0.5), "seed": 34, "takes": true})
	k.close()
	k.zone = "near"
	_half_shut(SHUT, LIFT)
	for e in [[330.0, 350.0, 40.0, 40.0, {}], [418.0, 350.0, 50.0, 42.0, {"bars": true, "style": 3.0}], [212.0, 340.0, 40.0, 38.0, {}],
			[212.0, 246.0, 44.0, 42.0, {"lit": 0.20, "style": 2.0}], [306.0, 250.0, 22.0, 18.0, {}], [412.0, 248.0, 50.0, 42.0, {}],
			[60.0, 350.0, 46.0, 42.0, {}], [66.0, 250.0, 44.0, 42.0, {}], [390.0, 456.0, 22.0, 18.0, {}],
			[214.0, 146.0, 44.0, 42.0, {}], [306.0, 148.0, 22.0, 18.0, {}], [412.0, 146.0, 50.0, 42.0, {}], [62.0, 148.0, 44.0, 42.0, {}],
			[538.0, 404.0, 24.0, 56.0, {"lit": 0.17, "style": 1.0, "dust": 1.0}], [538.0, 304.0, 24.0, 56.0, {"lit": 0.13, "style": 1.0, "dust": 1.0}], [538.0, 204.0, 24.0, 56.0, {}], [538.0, 104.0, 24.0, 56.0, {}]]:      # 오른쪽 끝의 좁은 창 넷은 층 사이에 난 계단실의 창이다
		st.window(float(e[0]), float(e[1]), BACK, float(e[2]), float(e[3]), e[4])
	st.aircon(336.0, 400.0, BACK, {"hang": true, "dir": 1.0, "pipe": 14.0})
	st.aircon(412.0, 302.0, BACK, {"hang": true, "dir": -1.0, "pipe": 12.0})
	st.aircon(222.0, 300.0, BACK, {"hang": true, "dir": 1.0, "pipe": 14.0})
	_stack(472.0, TOP + 20.0, GROUND, BACK, 3.8, [[386.0, 1.0], [288.0, -1.0], [186.0, -1.0]])
	st.downpipe(130.0, TOP + 40.0, GROUND, BACK, 2.8)
	_annex(150.0, 300.0, 384.0, 496.0, -62.0)

# 벽에 까치발을 박고 골목 쪽으로 늘려 지은 방. 함석과 널을 되는대로 이어 붙였고, 이 골목에서 손에 닿을 듯 가까운 창이다
func _annex(x0: float, x1: float, y0: float, y1: float, z1: float) -> void:
	k.mass(Vector3(x0, y0 + 6.0, BACK), Vector3(x1, y1, z1), {"sides": "lr", "tol": 8.0, "hollow": true})
	var tin: Dictionary = {"shape": Kit.S.WAVE, "tint": Color(0.092, 0.110, 0.104), "a": Vector4(7.4, 1.5, 0.0, 0.0), "b": Vector4(74.0, 120.0, 0.55, 1.0), "takes": true, "seed": 55}
	k.block(Vector3(x0, y0 + 6.0, z1 - 4.0), Vector3(x0 + 30.0, y1, z1), Kit.M.TIN, tin)
	k.block(Vector3(x1 - 44.0, y0 + 6.0, z1 - 4.0), Vector3(x1, y1, z1), Kit.M.TIN, tin)
	k.block(Vector3(x0 + 30.0, y0 + 66.0, z1 - 4.0), Vector3(x1 - 44.0, y1, z1 - 0.6), Kit.M.BOARD, {"tint": Color(0.090, 0.074, 0.056), "b": Vector4(12.0, 1.0, 0.0, 0.3), "takes": true, "seed": 56})
	k.block(Vector3(x0 + 30.0, y0 + 6.0, z1 - 4.0), Vector3(x1 - 44.0, y0 + 20.0, z1 - 0.6), Kit.M.BOARD, {"tint": Color(0.084, 0.068, 0.052), "b": Vector4(14.0, 1.0, 0.0, 0.3), "takes": true, "seed": 57})
	k.block(Vector3(x1 - 3.0, y0 + 6.0, BACK), Vector3(x1, y1, z1 - 4.0), Kit.M.BOARD, {"tint": Color(0.080, 0.066, 0.052), "b": Vector4(14.0, 1.0, 0.0, 0.3), "takes": true, "seed": 58})
	k.block(Vector3(x0, y0 + 6.0, BACK), Vector3(x0 + 3.0, y1, z1 - 4.0), Kit.M.PLAIN, st.DULL)
	k.close()
	st.window((x0 + x1) * 0.5 - 7.0, y0 + 43.0, z1 - 0.6, x1 - x0 - 78.0, 42.0, {"lit": 0.44, "style": 2.0, "spill": 7.0, "group": G.WINDOW, "panes": 3, "sill": false, "tint": Color(0.078, 0.064, 0.050)})
	var was: int = k._p.size()
	k.put(Kit.S.BOX, Vector3((x0 + x1) * 0.5, y0 + 2.4, (BACK + z1) * 0.5 + 4.0), Vector3((x1 - x0) * 0.5 + 7.0, 1.0, (z1 - BACK) * 0.5 + 6.0), Kit.M.PAINT, {"rot": Vector3(7.0, 0.0, 0.0), "tint": Color(0.040, 0.044, 0.044), "wear": 0.6, "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	for e in [[x0 + 18.0, 11.0], [x1 - 30.0, 14.0], [x0 + 74.0, 9.0]]:      # 바람에 날리지 않게 지붕에 얹은 돌과 헌 타이어 대신 놓은 벽돌
		k.put(Kit.S.BOX, Vector3(float(e[0]), y0 - 1.6, z1 - 18.0), Vector3(float(e[1]) * 0.5, 2.2, 4.0), Kit.M.CONCRETE, {"rot": Vector3(7.0, 0.0, 0.0), "tint": Color(0.090, 0.068, 0.056), "b": Vector4(0.0, 0.0, 0.7, 0.7), "r": 0.6})
	for x in [x0 + 12.0, x1 - 14.0]:
		st.bar(Vector3(float(x), y1 + 2.4, BACK), Vector3(float(x), y1 + 2.4, z1 - 1.0), 2.4, 2.4, st.DEEP * 1.2)
		st.bar(Vector3(float(x), y1 + 46.0, BACK + 1.0), Vector3(float(x), y1 + 4.0, z1 - 8.0), 2.0, 2.0, st.DEEP * 1.2)
	p.plate(Vector3(x0 - 1.0, y1, z1 - 5.0), Vector3(x1 + 1.0, y1 + 4.8, z1 + 0.8), st.DEEP * 1.3, 0.6)
	st.settle(was)

# 덜 내린 셔터. r 은 벽의 구멍이고, lift 만큼 아래가 열려 불 켜진 안이 들여다보인다
func _half_shut(r: Rect2, lift: float) -> void:
	var x0: float = r.position.x
	var x1: float = r.end.x
	var y0: float = r.position.y
	var tint := Color(0.105, 0.112, 0.108)
	k.mass(Vector3(x0 - 6.0, GROUND, -290.0), Vector3(x1 + 6.0, GROUND + 7.0, BACK), {"sides": "t"})
	k.block(Vector3(x0 - 6.0, GROUND, -290.0), Vector3(x1 + 6.0, GROUND + 7.0, BACK), Kit.M.TILE, {"tint": Color(0.36, 0.34, 0.29), "b": Vector4(16.0, 16.0, 0.8, 0.2), "takes": true})
	k.close()
	k.block(Vector3(x0 - 6.0, y0 - 30.0, -300.0), Vector3(x1 + 6.0, GROUND, -290.0), Kit.M.CONCRETE, {"tint": Color(0.30, 0.28, 0.23), "b": Vector4(0.0, 0.0, 0.5, 0.3)})
	k.block(Vector3(x0 + 14.0, GROUND - 26.0, -196.0), Vector3(x0 + 37.0, GROUND, -172.0), Kit.M.BOARD, {"tint": Color(0.130, 0.100, 0.070), "b": Vector4(0.0, 1.0, 0.0, 0.0)})
	st.post(x1 - 22.0, GROUND - 30.0, GROUND, -178.0, 1.4, st.DARK)
	st.post(x1 - 38.0, GROUND - 30.0, GROUND, -186.0, 1.4, st.DARK)
	var was: int = k._p.size()
	k.put(Kit.S.PLATES, Vector3((x0 + x1) * 0.5, (y0 + GROUND - lift) * 0.5, BACK - 9.0), Vector3((x1 - x0) * 0.5, (GROUND - lift - y0) * 0.5, 2.2), Kit.M.PAINT, {"tint": tint, "wear": 0.66, "r": 1.3, "a": Vector4(6.2, 0.25, 0.0, 0.0), "b": Vector4(0.9, 0.0, 0.0, 0.0), "takes": true})
	p.plate(Vector3(x0 + 1.0, GROUND - lift - 3.6, BACK - 11.0), Vector3(x1 - 1.0, GROUND - lift, BACK - 5.0), st.DARK, 0.7)
	for x in [x0, x1]:
		p.plate(Vector3(float(x) - 3.4, y0 - 2.0, BACK - 12.0), Vector3(float(x) + 3.4, GROUND, BACK + 1.6), st.DARK, 0.62)
	p.chunk(Vector3(x0 - 7.0, y0 - 17.0, BACK - 2.0), Vector3(x1 + 7.0, y0 + 1.0, BACK + 15.0), tint * 0.72, 0.55, 1.0)      # 셔터가 말려 들어간 상자
	st.settle(was)
	k.rect_light(Vector3((x0 + x1) * 0.5, y0 - 8.0, -214.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 24.0), Vector3(0.0, 1.0, 0.0), LAMP, 9.0, 60.0, 86.0, G.SHUTTER)
	k.rect_light(Vector3((x0 + x1) * 0.5, GROUND - lift * 0.5, BACK - 13.0), Vector3((x1 - x0) * 0.46, 0.0, 0.0), Vector3(0.0, lift * 0.40, 0.0), Vector3(0.0, 0.02, 1.0), LAMP, 15.0, 60.0, 88.0, G.SHUTTER)

# 층마다 가지가 붙는 굵은 배수관. 가지는 [높이, 뻗는 쪽] 이고 벽 속으로 들어간다
func _stack(x: float, y0: float, y1: float, z: float, r: float, arms: Array) -> void:
	var was: int = k._p.size()
	var tint := Color(0.088, 0.088, 0.082)
	var c: float = z + r + 3.0
	st.post(x, y0, y1, c, r, tint, Kit.M.PAINT, {"wear": 0.5})
	st.collar(Vector3(x, y1 - 1.0, c), r, Vector3.UP, tint * 0.8)
	var y: float = y0 + 30.0
	while y < y1 - 20.0:
		st.post(x, y - 3.4, y + 3.4, c, r + 1.0, tint * 0.9, Kit.M.PAINT, {"wear": 0.6})
		k.block(Vector3(x - r - 3.6, y + 8.0, z), Vector3(x + r + 3.6, y + 10.0, c), Kit.M.PAINT, {"tint": st.DARK, "wear": 0.6})
		y += 98.0
	for e in arms:
		var ay: float = e[0]
		var way: float = e[1]
		st.run([Vector3(x + 34.0 * way, ay - 26.0, z - 2.0), Vector3(x + 34.0 * way, ay - 26.0, c), Vector3(x + 30.0 * way, ay - 20.0, c), Vector3(x + 1.0 * way, ay + 4.0, c)], r * 0.72, {"tint": tint, "wear": 0.5, "bend": 5.0})
		st.post(x, ay - 1.0, ay + 9.0, c, r + 1.3, tint * 0.85, Kit.M.PAINT, {"wear": 0.6})
	st.settle(was)

# ── 타일집. 밥집의 부엌이 골목 쪽으로 나 있다 ────────────────

const COOK := Rect2(884.0, 520.0, 44.0, 80.0)      # 부엌 뒷문의 구멍

func _tiled_house() -> void:
	var skin: Dictionary = {"tint": TILE, "b": Vector4(12.4, 6.2, 0.95, 0.35), "seed": 61, "wear": 0.0, "r": 0.0, "takes": true}
	st.wall_with(B0, B1, TOP, GROUND, TILED, Kit.M.TILE, skin, [COOK], TILED - REAR)
	_kitchen()
	for e in [[694.0, 296.0, 50.0, 42.0, {}], [792.0, 298.0, 22.0, 18.0, {}], [788.0, 398.0, 22.0, 18.0, {}],
			[694.0, 194.0, 50.0, 42.0, {"lit": 0.24, "style": 2.0}], [792.0, 198.0, 22.0, 18.0, {}], [962.0, 292.0, 42.0, 42.0, {}],
			[694.0, 94.0, 50.0, 42.0, {}], [968.0, 92.0, 44.0, 42.0, {}], [1084.0, 92.0, 50.0, 42.0, {}]]:
		st.window(float(e[0]), float(e[1]), TILED, float(e[2]), float(e[3]), e[4])
	st.door(718.0, 448.0, TILED, {"power": 0.0, "w": 34.0, "h": 74.0, "step": 0.6})
	st.aircon(700.0, 250.0, TILED, {"hang": true, "dir": -1.0, "pipe": 12.0})
	st.aircon(1080.0, 312.0, TILED, {"hang": true, "dir": 1.0, "pipe": 14.0})
	_stack(1148.0, TOP + 20.0, GROUND, TILED, 3.8, [[368.0, -1.0], [268.0, -1.0], [168.0, -1.0]])
	_veranda(930.0, 1118.0, 332.0, 440.0, -92.0)
	_ledge(938.0, 1108.0, 236.0, -104.0)

# 유리를 두른 베란다. 벽보다 앞으로 나와 있어 골목이 그만큼 좁아진다
func _veranda(x0: float, x1: float, y0: float, y1: float, z1: float) -> void:
	k.mass(Vector3(x0, y0, TILED), Vector3(x1, y1, z1), {"sides": "lrt", "tol": 5.0, "hollow": true})
	k.block(Vector3(x0, y1 - 7.0, TILED), Vector3(x1, y1, z1), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "b": Vector4(0.0, 0.0, 0.9, 0.8), "r": 0.8, "takes": true})
	k.block(Vector3(x0, y0, TILED), Vector3(x1, y0 + 6.0, z1), Kit.M.CONCRETE, st.SOOTY)
	k.block(Vector3(x0 + 2.0, y1 - 46.0, z1 - 6.0), Vector3(x1 - 2.0, y1 - 7.0, z1 - 1.0), Kit.M.CONCRETE, {"tint": RENDER * 0.80, "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true, "seed": 65})
	for x in [x0 + 2.0, x1 - 6.0]:
		k.block(Vector3(float(x), y1 - 46.0, TILED), Vector3(float(x) + 4.0, y1 - 7.0, z1 - 6.0), Kit.M.CONCRETE, {"tint": RENDER * 0.70, "b": Vector4(0.0, 0.0, 0.9, 0.7), "takes": true, "seed": 66})
		k.block(Vector3(float(x) + 0.6, y0 + 6.0, TILED), Vector3(float(x) + 3.4, y1 - 46.0, z1 - 6.0), Kit.M.PLAIN, {"tint": Color(0.016, 0.018, 0.020), "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": false})
	k.close()
	var h: float = y1 - 46.0 - (y0 + 6.0)
	var y: float = y0 + 6.0 + h * 0.5
	for e in [[0.17, 0.33, {"style": 4.0}], [0.50, 0.32, {"lit": 0.38, "style": 2.0, "spill": 5.0, "group": G.WINDOW}], [0.83, 0.33, {"style": 1.0}]]:
		var o: Dictionary = e[2]
		o.merge({"sill": false, "panes": 2, "tint": Color(0.120, 0.122, 0.118)})
		st.window(lerpf(x0, x1, float(e[0])), y, z1 - 3.0, (x1 - x0) * float(e[1]) - 6.0, h - 4.0, o)

# 난간만 있는 베란다. 이불이 난간에 걸려 있다
func _ledge(x0: float, x1: float, y: float, z1: float) -> void:
	k.solid(Vector3(x0, y, TILED), Vector3(x1, y + 7.0, z1), Kit.M.CONCRETE, st.SOOTY, {"sides": "b"})
	var was: int = k._p.size()
	p.railing(x0 + 1.0, x1 - 1.0, y, z1 - 3.0, 32.0, 21.0, st.DARK, 1.0)
	k.put(Kit.S.CLOTH, Vector3(x0 + 46.0, y - 14.0, z1 + 0.6), Vector3(27.0, 19.0, 1.6), Kit.M.TARP, {"tint": Color(0.190, 0.180, 0.160), "a": Vector4(9.0, 1.2, 0.0, 0.0), "r": 0.6})
	k.put(Kit.S.CLOTH, Vector3(x0 + 96.0, y - 18.0, z1 + 0.6), Vector3(14.0, 14.0, 1.4), Kit.M.TARP, {"tint": Color(0.130, 0.075, 0.056), "a": Vector4(7.0, 1.0, 0.0, 0.0), "r": 0.6})
	st.settle(was)

func _kitchen() -> void:
	var r: Rect2 = COOK
	# 안쪽의 타일 벽과 바닥
	k.block(Vector3(r.position.x - 50.0, r.position.y - 40.0, -262.0), Vector3(r.end.x + 60.0, GROUND, -254.0), Kit.M.TILE, {"tint": Color(0.40, 0.38, 0.32), "b": Vector4(14.0, 14.0, 0.7, 0.1)})
	k.mass(Vector3(r.position.x - 4.0, GROUND, -254.0), Vector3(r.end.x + 4.0, GROUND + 7.0, TILED), {"sides": "t"})
	k.block(Vector3(r.position.x - 4.0, GROUND, -254.0), Vector3(r.end.x + 4.0, GROUND + 7.0, TILED), Kit.M.TILE, {"tint": Color(0.20, 0.18, 0.15), "b": Vector4(14.0, 14.0, 0.9, 0.2), "takes": true})
	k.close()
	# 옆으로 밀어 덜 닫은 철문
	var was: int = k._p.size()
	p.plate(Vector3(r.position.x + 13.0, r.position.y - 3.0, TILED + 1.0), Vector3(r.end.x + 5.0, GROUND - 1.6, TILED + 4.0), Color(0.082, 0.096, 0.094), 0.6)
	for e in [0.32, 0.64]:
		p.plate(Vector3(r.position.x + 13.0, r.position.y + r.size.y * float(e), TILED + 3.6), Vector3(r.end.x + 5.0, r.position.y + r.size.y * float(e) + 2.4, TILED + 5.4), Color(0.070, 0.082, 0.080), 0.6)
	p.plate(Vector3(r.position.x - 4.0, r.position.y - 8.0, TILED), Vector3(r.end.x + 52.0, r.position.y - 3.4, TILED + 6.0), st.DARK, 0.6, 1.0)
	p.plate(Vector3(r.position.x - 4.0, r.position.y - 4.0, TILED - 5.0), Vector3(r.position.x, GROUND, TILED + 2.4), st.DARK, 0.6)
	p.plate(Vector3(r.position.x + 17.0, r.position.y + 34.0, TILED + 4.0), Vector3(r.position.x + 19.4, r.position.y + 50.0, TILED + 7.0), Parts.STEEL_L * 0.6, 0.6)
	st.settle(was)
	k.rect_light(Vector3(r.position.x + 10.0, r.position.y - 20.0, -214.0), Vector3(26.0, 0.0, 0.0), Vector3(0.0, 0.0, 16.0), Vector3(0.0, 1.0, -0.15), LAMP, 9.0, 60.0, 86.0, G.KITCHEN)
	k.rect_light(Vector3(r.position.x + 6.4, r.position.y + 40.0, TILED - 8.0), Vector3(5.0, 0.0, 0.0), Vector3(0.0, 37.0, 0.0), Vector3(-0.10, 0.10, 1.0), LAMP, 13.0, 50.0, 84.0, G.KITCHEN)
	# 부엌의 배기관. 후드에서 나와 벽을 타고 지붕까지 올라간다
	_flue([Vector2(846.0, 480.0), Vector2(846.0, 330.0), Vector2(872.0, 292.0), Vector2(872.0, TOP)], TILED + 4.0, 19.0, 36.0)

# 네모난 함석 배기관. 벽에서 나온 자리에 송풍기 상자가 있고, 창을 비켜 한 번 꺾여 지붕까지 올라간다. pts 는 아래에서 위로 적은 가운데의 자리다
func _flue(pts: Array, z: float, half: float, deep: float) -> void:
	var was: int = k._p.size()
	var tint: Color = Parts.ZINC * 0.52
	var z1: float = z + deep
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		if absf(a.x - b.x) < 1.0:
			k.block(Vector3(a.x - half, b.y, z), Vector3(a.x + half, a.y, z1), Kit.M.GALV, {"tint": tint, "wear": 0.6, "r": 0.8, "takes": true, "seed": 300 + i})
			var ty: float = a.y - 40.0
			while ty > b.y + 12.0:      # 이음테와 벽에 붙든 띠쇠
				p.plate(Vector3(a.x - half - 2.6, ty - 1.5, z - 1.0), Vector3(a.x + half + 2.6, ty + 1.5, z1 + 2.4), tint * 0.70, 0.6)
				p.plate(Vector3(a.x - half - 6.4, ty + 15.0, z1 - 1.0), Vector3(a.x + half + 6.4, ty + 18.4, z1 + 1.4), st.DEEP, 0.6)
				for q in [-1.0, 1.0]:
					k.block(Vector3(a.x + (half + 5.0) * float(q) - 1.4, ty + 15.0, TILED), Vector3(a.x + (half + 5.0) * float(q) + 1.4, ty + 18.4, z1 - 1.0), Kit.M.PAINT, {"tint": st.DEEP, "wear": 0.6})
				ty -= 92.0
		else:
			var mid: Vector2 = (a + b) * 0.5
			var way: Vector2 = b - a
			k.put(Kit.S.BOX, Vector3(mid.x, mid.y, (z + z1) * 0.5), Vector3(half * 0.92, way.length() * 0.5 + 4.0, deep * 0.5 - 0.6), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, rad_to_deg(atan2(way.x, -way.y))), "tint": tint * 0.95, "wear": 0.6, "r": 0.8, "takes": true, "seed": 311})
			for q in [a, b]:
				p.plate(Vector3((q as Vector2).x - half - 2.6, (q as Vector2).y - 1.5, z - 1.0), Vector3((q as Vector2).x + half + 2.6, (q as Vector2).y + 1.5, z1 + 2.4), tint * 0.70, 0.6)
	var f: Vector2 = pts[0]      # 송풍기 상자와 전동기
	k.block(Vector3(f.x - half - 8.0, f.y - 4.0, TILED), Vector3(f.x + half + 8.0, f.y + 40.0, z1 + 8.0), Kit.M.PAINT, {"tint": Color(0.110, 0.112, 0.104), "wear": 0.66, "r": 1.2, "b": Vector4(0.9, 0.0, 0.0, 1.0), "takes": true})
	k.block(Vector3(f.x - half - 2.0, f.y + 6.0, z1 + 7.6), Vector3(f.x + 6.0, f.y + 34.0, z1 + 10.0), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": st.DARK, "a": Vector4(4.2, 0.7, 0.8, 0.0), "wear": 0.6})
	k.put(Kit.S.CYL, Vector3(f.x + half - 1.0, f.y + 20.0, z1 + 13.0), Vector3(7.0, 9.0, 7.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Color(0.060, 0.076, 0.078), "wear": 0.6, "r": 1.0})
	for q in [-1.0, 1.0]:
		st.bar(Vector3(f.x + (half + 2.0) * float(q), f.y + 72.0, TILED + 1.0), Vector3(f.x + (half + 2.0) * float(q), f.y + 41.0, z1 + 2.0), 1.8, 1.8, st.DEEP)
	st.settle(was)

# ── 낮은 집. 젖빛 유리문 안에 불이 켜져 있다 ─────────────────

func _low_house() -> void:
	var skin: Dictionary = {"tint": RENDER, "b": Vector4(0.0, 0.0, 0.9, 0.8), "seed": 71, "wear": 0.0, "r": 0.0, "takes": true}
	var m: int = st.wall_with(C0, C1, ROOF, GROUND, BACK, Kit.M.CONCRETE, skin, [], BACK - REAR)
	k.face(m, "t", Vector3(C0, ROOF, REAR), Vector3(C1, ROOF + 4.0, BACK))
	k.reopen(m)
	k.block(Vector3(C0 + 2.0, ROOF - 0.6, REAR + 4.0), Vector3(C1, ROOF + 2.0, BACK - 12.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.044, 0.038), "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true})      # 초록 방수칠을 한 옥상
	k.close()
	st.window(1692.0, 550.0, BACK, 164.0, 96.0, {"lit": 0.44, "style": 4.0, "panes": 4, "sill": false, "spill": 9.0, "dust": 0.9, "group": G.GLASS, "tint": Color(0.074, 0.062, 0.050)})
	st.window(1368.0, 398.0, BACK, 40.0, 40.0, {"bars": true})
	st.window(1544.0, 398.0, BACK, 36.0, 38.0, {})
	st.window(1700.0, 398.0, BACK, 62.0, 42.0, {"style": 2.0})
	st.door(1458.0, 448.0, BACK, {"power": 0.0, "w": 32.0, "h": 72.0, "step": 0.6})
	st.window(1392.0, 520.0, BACK, 22.0, 18.0, {})

# ── 빈집. 창을 모두 벽돌로 막았다 ────────────────────────────

func _empty_house() -> void:
	var skin: Dictionary = {"tint": BRICK * 0.80, "b": Vector4(0.0, 0.0, 1.0, 0.95), "seed": 81, "wear": 0.0, "r": 0.0, "takes": true}
	var m: int = st.wall_with(C1, D1, ROOF_D, GROUND, BACK - 6.0, Kit.M.BRICK, skin, [], BACK - 6.0 - REAR)
	k.face(m, "t", Vector3(C1, ROOF_D, REAR), Vector3(D1, ROOF_D + 4.0, BACK - 6.0))
	for e in [[1856.0, 334.0, 44.0, 42.0], [1966.0, 336.0, 46.0, 42.0], [1858.0, 440.0, 44.0, 42.0], [1968.0, 440.0, 46.0, 42.0], [1962.0, 560.0, 42.0, 80.0]]:
		_blocked(float(e[0]), float(e[1]), BACK - 6.0, float(e[2]), float(e[3]))
	st.parapet(C1, D1, ROOF_D, BACK - 18.0, BACK - 6.0, {"h": 16.0, "mat": Kit.M.BRICK, "tint": BRICK * 0.7})

# 시멘트 벽돌로 막은 창
func _blocked(x: float, y: float, z: float, w: float, h: float) -> void:
	k.block(Vector3(x - w * 0.5, y - h * 0.5, z - 3.0), Vector3(x + w * 0.5, y + h * 0.5, z + 0.7), Kit.M.CONCRETE, {"tint": Color(0.110, 0.108, 0.102), "b": Vector4(19.0, 10.0, 0.7, 0.7), "seed": int(x), "takes": true})
	k.block(Vector3(x - w * 0.5 - 4.0, y - h * 0.5 - 6.0, z - 3.0), Vector3(x + w * 0.5 + 4.0, y - h * 0.5, z + 1.6), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.7, "b": Vector4(0.0, 0.0, 0.8, 0.8), "r": 0.6})

# ── 시설의 벽과 나가는 문 ─────────────────────────────────────

func _facility() -> void:
	var face: Dictionary = {"tint": Parts.CONC * 0.72, "b": Vector4(180.0, 140.0, 0.9, 0.6), "seed": 91, "wear": 0.0, "r": 0.0, "takes": true}
	k.mass(Vector3(D1, TOP, ACROSS), Vector3(E0 + 20.0, GROUND, BACK), {"sides": "l", "hollow": true})
	k.block(Vector3(D1, TOP, ACROSS), Vector3(E0 + 20.0, GROUND, BACK), Kit.M.CONCRETE, face)
	k.close()
	k.mass(Vector3(E0, TOP, BACK), Vector3(RIGHT, GROUND, -16.0), {"sides": "l", "hollow": true})
	for e in [[E0, TOP, 2646.0, GROUND], [2714.0, TOP, RIGHT, GROUND], [2646.0, TOP, 2714.0, 438.0]]:
		k.block(Vector3(float(e[0]), float(e[1]), BACK if float(e[0]) == E0 else -40.0), Vector3(float(e[2]), float(e[3]), -16.0), Kit.M.CONCRETE, face)
	k.close()
	# 숨은 칸이 달린 환기 덕트. 벽 위에서 내려와 함에서 끝난다
	var was: int = k._p.size()
	k.block(Vector3(2264.0, TOP, BACK + 8.0), Vector3(2336.0, 266.0, -30.0), Kit.M.GALV, {"tint": Parts.ZINC * 0.40, "wear": 0.5, "r": 1.0, "takes": true})
	for y in [210.0, 92.0, -26.0]:
		p.plate(Vector3(2259.0, float(y) - 2.0, BACK + 4.0), Vector3(2341.0, float(y) + 2.0, -26.0), Parts.ZINC * 0.28, 0.6)
	st.settle(was)
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	dev.mount(map, ROOM, BACK, Kit.M.CONCRETE, face, ["exit"])
	placed = dev.place(map, ROOM)

# ── 발판 ────────────────────────────────────────────────────

func _decks() -> void:
	st.shelf(D[0].x, D[0].y, D[0].z, BACK, 6.4, {"feet": [344.0, 456.0]})
	st.shelf(D[1].x, D[1].y, D[1].z, TILED, 6.4, {"feet": [652.0, 764.0]})
	p.ladder(766.0, TOP, D[1].z - 2.0, TILED + 10.0, 7.0, st.DARK)
	_shed(D[2])
	st.shelf(D[3].x, D[3].y, D[3].z, BACK, 6.4, {"feet": [1436.0, 1564.0]})
	st.scaffold(D[4].x, D[4].y, GROUND, [D[4].z], BACK - 6.0)
	st.shelf(D[5].x, D[5].y, D[5].z, BACK, 6.4, {"feet": [2240.0, 2362.0]})

# 함석으로 지은 헛간. 지붕을 밟는다
func _shed(d: Vector3) -> void:
	var x0: float = d.x + 10.0
	var x1: float = d.y - 12.0
	var front: float = -44.0
	st.shelf(d.x, d.y, d.z, TILED, 6.4, {"solid": true, "feet": []})
	k.mass(Vector3(x0, d.z + 8.0, TILED), Vector3(x1, GROUND, front), {"sides": "lr", "tol": 8.0, "hollow": true})
	k.block(Vector3(x0, d.z + 8.0, front - 6.0), Vector3(x1, GROUND, front), Kit.M.TIN, {"shape": Kit.S.WAVE, "tint": Color(0.066, 0.082, 0.082), "a": Vector4(7.4, 1.5, 0.0, 0.0), "b": Vector4(60.0, 90.0, 0.5, 1.0), "takes": true})
	k.block(Vector3(x0, d.z + 8.0, TILED), Vector3(x0 + 3.0, GROUND, front - 3.0), Kit.M.PAINT, {"tint": Color(0.050, 0.060, 0.060), "wear": 0.7})
	k.block(Vector3(x1 - 3.0, d.z + 8.0, TILED), Vector3(x1, GROUND, front - 3.0), Kit.M.PAINT, {"tint": Color(0.050, 0.060, 0.060), "wear": 0.7})
	k.close()
	for x in [x0 + 8.0, x1 - 8.0]:
		st.bar(Vector3(float(x), d.z + 42.0, front), Vector3(float(x), d.z + 8.0, -6.0), 1.6, 1.6, st.DEEP)

# ── 전선 ────────────────────────────────────────────────────

func _wires() -> void:
	var at: Array = st.pole(1794.0, GROUND, -118.0, {"h": 452.0, "lean": 4.0, "arm": 84.0})
	for e in [[Vector3(566.0, 178.0, BACK + 4.0), Vector3(664.0, 200.0, TILED + 5.0), 14.0], [Vector3(566.0, 190.0, BACK + 4.0), Vector3(664.0, 212.0, TILED + 5.0), 26.0],
			[Vector3(1168.0, 176.0, TILED + 5.0), at[0], 46.0], [Vector3(1168.0, 190.0, TILED + 5.0), at[1], 70.0], [Vector3(1168.0, 204.0, TILED + 5.0), at[4], 58.0], [at[3], Vector3(2046.0, 214.0, BACK + 3.0), 16.0], [at[5], Vector3(2046.0, 226.0, BACK + 3.0), 26.0]]:
		p.sag(e[0], e[1], float(e[2]), 0.9)
	st.settle(k._p.size())

# ── 바닥 아래 ────────────────────────────────────────────────

func _under() -> void:
	k.zone = "low"
	k.block(Vector3(LEFT, GROUND + 9.0, -40.0), Vector3(RIGHT, GROUND + 260.0, EDGE - 4.0), Kit.M.GRAVEL, {"tint": Color(0.070, 0.058, 0.047), "b": Vector4(0.2, 6.2, 0.5, 0.0), "seed": 25})
	k.zone = "near"

func _marks() -> void:
	pass

# ── 빛 ──────────────────────────────────────────────────────

func _lights() -> void:
	st.skylight(-200.0, 3000.0, 400.0, 0.25, {"group": G.SKY})
	st.fill(-200.0, 3000.0, 420.0, 0.15, {"group": G.SKY, "z": 640.0, "col": Color(0.62, 0.78, 1.0)})
	st.fill(-200.0, 3000.0, 640.0, 0.08, {"group": G.LOW, "z": 420.0, "col": Color(0.66, 0.80, 1.0)})
	# 간판이 큰길을 비추는 빛
	k.rect_light(Vector3(SIGN.get_center().x, SIGN.get_center().y, SIGN_Z - 20.0), Vector3(SIGN.size.x * 0.46, 0.0, 0.0), Vector3(0.0, SIGN.size.y * 0.44, 0.0), Vector3(0.0, 0.12, -1.0), LAMP, 5.0, 60.0, 88.0, G.SIGN)
	# 큰길의 가게들이 낸 빛. 두 틈과 왼쪽의 통로로 든다
	k.rect_light(Vector3(1236.0, 540.0, ACROSS + 8.0), Vector3(90.0, 0.0, 0.0), Vector3(0.0, 40.0, 0.0), Vector3(0.0, 0.0, 1.0), LAMP, 9.0, 60.0, 88.0, G.STREET)
	k.rect_light(Vector3(620.0, 480.0, ACROSS + 8.0), Vector3(90.0, 0.0, 0.0), Vector3(0.0, 40.0, 0.0), Vector3(0.0, 0.0, 1.0), LAMP, 8.0, 60.0, 88.0, G.STREET)
	k.rect_light(Vector3(110.0, 530.0, REAR - 160.0), Vector3(60.0, 0.0, 0.0), Vector3(0.0, 40.0, 0.0), Vector3(-0.3, 0.0, 1.0), LAMP, 14.0, 60.0, 88.0, G.PASS)
