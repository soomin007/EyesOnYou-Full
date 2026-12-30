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
const Drill: GDScript = preload("res://tools/bake/parts/Drill.gd")
const Store: GDScript = preload("res://tools/bake/parts/Store.gd")

const ROOM: String = "back_alley_0"
const LEFT: float = -700.0                # 골목을 이어 놓는 양 끝. 카메라에는 보이지 않는다
const RIGHT: float = 5800.0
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
const E0: float = 5000.0                  # 벽이 길을 막고 나오는 자리
const LOW0: float = 2600.0                # 여기서부터 담이 낮아져 그 너머로 시설이 보인다
const LOW1: float = 4280.0                # 문이 있는 건물의 왼쪽 끝
const LOW_TOP: float = 262.0
const ROOF: float = 336.0                 # 낮은 집의 옥상
const ROOF_D: float = 262.0               # 빈집의 지붕

# 빛 묶음(비트)
enum G { SHUTTER = 1, WINDOW = 2, KITCHEN = 4, SKY = 8, SIGN = 16, STREET = 32, DOOR = 64, GLASS = 128, ATTIC = 256, LOW = 512, PASS = 1024, HAZE = 2048 }

const BRICK: Color = Color(0.166, 0.108, 0.086)
const TILE: Color = Color(0.30, 0.31, 0.29)
const RENDER: Color = Color(0.170, 0.160, 0.142)
const LAMP: Color = Color(1.0, 0.58, 0.28)

var k: RefCounted = null
var p: RefCounted = null
var st: RefCounted = null
var s: RefCounted = null
var dr: RefCounted = null
var sr: RefCounted = null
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
		"deep": {"scale": 1.85, "spp": 64, "far": 9000.0, "together": 0.006},
		"mid": {"scale": 1.8, "spp": 64},
		"near": {"scale": 1.82, "spp": 64},
		"low": {"scale": 1.3, "spp": 64, "lights": G.SKY | G.LOW, "fog_lights": 0},
	}.merged(Night.zones())
	return out

# 부엌문 틈으로 새어 나온 김. 안쪽 불빛을 받아 문 앞에 옅게 떠 있다
func beams() -> Array:
	return [
		{"name": "steam", "from": Vector3(896.0, 500.0, -112.0), "to": Vector3(888.0, 602.0, -112.0), "wide": 30.0, "fog_lights": G.KITCHEN, "behind": -60.0, "floor": GROUND, "soft": [40.0, 16.0, 30.0], "order": [[-112.0, 1.0]], "fog": 0.0040},
	]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	s = Night.new(kit, GROUND)
	dr = Drill.new(kit)
	sr = Store.new(kit)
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
	_homes()
	_works()
	_yard()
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
	# 낮은 담 너머로 처음 보이는 시설. x 는 카메라가 왼쪽 끝에 있을 때의 화면 자리이고 카메라가 1px 갈 때 0.38px 흐르므로, 담이 낮은 데(2600~4280)를 지날 때 보이는 것은 1200~2150 이다
	s.works(1230.0, 1450.0, 366.0, 190.0, 0.62, {"tanks": 2, "stacks": 1, "columns": 2, "sparks": 6, "seed": 711})
	s.silo(1706.0, 372.0, 300.0, 0.62, {"sparks": 7, "lit": 0.12})
	s.tank(1968.0, 366.0, 74.0, 132.0, 0.62)
	s.chimney(2076.0, 366.0, 10.0, 292.0, 0.62)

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
	k.block(Vector3(1560.0, 96.0, ACROSS - 60.0), Vector3(1830.0, GROUND + 3.0, ACROSS), Kit.M.BRICK, {"tint": BRICK * 0.42, "b": Vector4(0.0, 0.0, 0.8, 0.6), "seed": 42, "takes": true})
	k.block(Vector3(330.0, -60.0, ACROSS - 60.0), Vector3(860.0, GROUND + 3.0, ACROSS), Kit.M.CONCRETE, stone)
	for e in [[1604.0, 150.0], [1668.0, 150.0], [1732.0, 152.0], [1790.0, 150.0], [1604.0, 240.0], [1668.0, 240.0], [1732.0, 240.0], [1604.0, 330.0], [1668.0, 330.0]]:
		k.block(Vector3(float(e[0]) - 14.0, float(e[1]) - 20.0, ACROSS), Vector3(float(e[0]) + 14.0, float(e[1]) + 20.0, ACROSS + 1.4), Kit.M.PANE, {"tint": LAMP, "r": 0.1, "b": Vector4(0.30 if float(e[0]) == 1732.0 and float(e[1]) < 200.0 else 0.0, 0.0, 0.8, 2.0)})
		k.block(Vector3(float(e[0]) - 18.0, float(e[1]) + 20.0, ACROSS), Vector3(float(e[0]) + 18.0, float(e[1]) + 24.0, ACROSS + 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6)})
	k.block(Vector3(1552.0, 88.0, ACROSS - 60.0), Vector3(1838.0, 98.0, ACROSS + 6.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.7, "b": Vector4(0.0, 0.0, 0.8, 0.6)})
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
	var d: RandomNumberGenerator = dice(int(x0) + 7)
	# [줄에서의 자리, 무엇(0 홑이불, 1 윗옷, 2 바지, 3 수건), 색]
	for e in [[0.13, 0, Color(0.240, 0.230, 0.205)], [0.36, 1, Color(0.100, 0.130, 0.160)], [0.49, 2, Color(0.062, 0.066, 0.080)], [0.63, 1, Color(0.215, 0.118, 0.085)], [0.755, 3, Color(0.200, 0.198, 0.180)], [0.89, 3, Color(0.120, 0.140, 0.128)]]:
		var t: float = float(e[0])
		var at := Vector3(lerpf(x0, x1, t), y - 2.0 + 28.0 * t * (1.0 - t), z)
		var how: Dictionary = {"tint": e[2], "r": 0.9, "takes": false, "wear": 0.0}
		var lean: float = d.randf_range(-3.0, 3.0)
		match int(e[1]):
			0:
				k.put(Kit.S.WAVE, at + Vector3(0.0, 21.0, 0.0), Vector3((x1 - x0) * 0.105, 22.0, 2.0), Kit.M.TARP, how.merged({"rot": Vector3(0.0, 0.0, lean * 0.4), "a": Vector4(14.6, 1.5, 0.0, 0.0)}, true))
			1:
				k.put(Kit.S.BOX, at + Vector3(0.0, 13.0, 0.0), Vector3(7.4, 11.6, 1.3), Kit.M.TARP, how.merged({"rot": Vector3(0.0, 0.0, lean)}, true))
				for q in [-1.0, 1.0]:
					k.put(Kit.S.BOX, at + Vector3(9.0 * float(q), 8.6, 0.0), Vector3(3.1, 6.6, 1.2), Kit.M.TARP, how.merged({"rot": Vector3(0.0, 0.0, lean - 30.0 * float(q))}, true))
			2:
				k.put(Kit.S.BOX, at + Vector3(0.0, 4.0, 0.0), Vector3(6.8, 4.4, 1.3), Kit.M.TARP, how)
				for q in [-1.0, 1.0]:
					k.put(Kit.S.BOX, at + Vector3(3.8 * float(q), 20.0, 0.0), Vector3(2.9, 14.6, 1.2), Kit.M.TARP, how.merged({"rot": Vector3(0.0, 0.0, lean * 0.5 - 1.6 * float(q))}, true))
			3:
				k.put(Kit.S.BOX, at + Vector3(0.0, 11.0, 0.0), Vector3(6.6, 11.5, 1.0), Kit.M.TARP, how.merged({"rot": Vector3(0.0, 0.0, lean * 0.6)}, true))
	st.settle(was)

# ── 바닥 ────────────────────────────────────────────────────

func _floor() -> void:
	floor_ = k.mass(Vector3(LEFT, GROUND, KERB), Vector3(RIGHT, GROUND + 13.0, EDGE), {"sides": "t", "look": "floor"})
	k.block(Vector3(LEFT, GROUND, -116.0), Vector3(RIGHT, GROUND + 9.0, EDGE - 7.0), Kit.M.ASPHALT, {"tint": Color(0.072, 0.072, 0.074), "b": Vector4(0.94, 0.75, 0.62, 0.55), "seed": 21, "r": 0.6, "takes": true})
	k.block(Vector3(LEFT, GROUND + 0.5, KERB), Vector3(RIGHT, GROUND + 9.0, -116.0), Kit.M.ASPHALT, {"tint": Color(0.088, 0.088, 0.086), "b": Vector4(0.96, 0.35, 0.55, 0.55), "r": 0.4, "seed": 23, "takes": true})      # 집 앞에 덧바른 시멘트. 처마에서 떨어진 물에 젖어 있다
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
	k.face(m, "r", Vector3(SHUT.position.x - 10.0, SHUT.position.y, -290.0), Vector3(SHUT.position.x, GROUND, BACK), {"tol": 4.0})
	k.zone = "deep"
	k.mass(Vector3(0.0, GROUND + 0.5, REAR - 200.0), Vector3(126.0, GROUND + 9.0, KERB), {"sides": "t"})
	k.block(Vector3(0.0, GROUND + 0.5, REAR - 200.0), Vector3(126.0, GROUND + 9.0, KERB), Kit.M.ASPHALT, {"tint": Color(0.066, 0.066, 0.068), "b": Vector4(0.95, 0.8, 0.7, 0.5), "seed": 34, "takes": true})
	k.close()
	k.zone = "near"
	_half_shut(SHUT, LIFT)
	for e in [[330.0, 350.0, 40.0, 40.0, {}], [418.0, 350.0, 50.0, 42.0, {"bars": true, "style": 3.0}], [212.0, 340.0, 40.0, 38.0, {}],
			[212.0, 246.0, 44.0, 42.0, {}], [306.0, 250.0, 22.0, 18.0, {}], [412.0, 248.0, 50.0, 42.0, {}],
			[60.0, 350.0, 46.0, 42.0, {}], [66.0, 250.0, 44.0, 42.0, {}], [390.0, 456.0, 22.0, 18.0, {}],
			[214.0, 46.0, 44.0, 42.0, {}], [412.0, 46.0, 50.0, 42.0, {}], [62.0, 48.0, 44.0, 42.0, {}], [214.0, 146.0, 44.0, 42.0, {}], [306.0, 148.0, 22.0, 18.0, {}], [412.0, 146.0, 50.0, 42.0, {}], [62.0, 148.0, 44.0, 42.0, {}],
			[538.0, 404.0, 24.0, 56.0, {"lit": 0.16, "style": 1.0, "dust": 1.0, "light": Color(1.0, 0.64, 0.34)}], [538.0, 304.0, 24.0, 56.0, {"lit": 0.08, "style": 1.0, "dust": 1.0, "light": Color(1.0, 0.64, 0.34)}], [538.0, 204.0, 24.0, 56.0, {}], [538.0, 104.0, 24.0, 56.0, {}]]:      # 오른쪽 끝의 좁은 창 넷은 층 사이에 난 계단실의 창이다
		_pane(float(e[0]), float(e[1]), BACK, float(e[2]), float(e[3]), e[4])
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
	st.window((x0 + x1) * 0.5 - 7.0, y0 + 43.0, z1 - 0.6, x1 - x0 - 78.0, 42.0, {"lit": 0.42, "light": Color(1.0, 0.50, 0.18), "style": 2.0, "spill": 8.0, "group": G.WINDOW, "panes": 3, "sill": false, "tint": Color(0.078, 0.064, 0.050)})
	var was: int = k._p.size()
	k.put(Kit.S.BOX, Vector3((x0 + x1) * 0.5, y0 + 2.4, (BACK + z1) * 0.5 + 4.0), Vector3((x1 - x0) * 0.5 + 7.0, 1.0, (z1 - BACK) * 0.5 + 6.0), Kit.M.PAINT, {"rot": Vector3(7.0, 0.0, 0.0), "tint": Color(0.040, 0.044, 0.044), "wear": 0.6, "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	for e in [[x0 + 18.0, 11.0], [x1 - 30.0, 14.0], [x0 + 74.0, 9.0]]:      # 바람에 날리지 않게 지붕에 얹은 돌과 헌 타이어 대신 놓은 벽돌
		k.put(Kit.S.BOX, Vector3(float(e[0]), y0 - 1.6, z1 - 18.0), Vector3(float(e[1]) * 0.5, 2.2, 4.0), Kit.M.CONCRETE, {"rot": Vector3(7.0, 0.0, 0.0), "tint": Color(0.090, 0.068, 0.056), "b": Vector4(0.0, 0.0, 0.7, 0.7), "r": 0.6})
	for x in [x0 + 12.0, x1 - 14.0]:
		st.bar(Vector3(float(x), y1 + 2.4, BACK), Vector3(float(x), y1 + 2.4, z1 - 1.0), 2.4, 2.4, st.DEEP * 1.2)
		st.bar(Vector3(float(x), y1 + 46.0, BACK + 1.0), Vector3(float(x), y1 + 4.0, z1 - 8.0), 2.0, 2.0, st.DEEP * 1.2)
	p.plate(Vector3(x0 - 1.0, y1, z1 - 5.0), Vector3(x1 + 1.0, y1 + 4.8, z1 + 0.8), st.DEEP * 1.3, 0.6)
	st.settle(was)

# 창 하나. 꺼진 창은 닦은 유리라 바깥이 어렴풋이 비치고, 몇 장만 더럽거나 깨졌다
func _pane(x: float, y: float, z: float, w: float, h: float, o: Dictionary) -> void:
	if float(o.get("lit", 0.0)) <= 0.0 and not o.has("dust"):
		var d: RandomNumberGenerator = dice(int(x) * 3 + int(y))
		o["dust"] = d.randf_range(0.05, 0.22)
		if d.randf() < 0.12:
			o["broken"] = 0.35
	st.window(x, y, z, w, h, o)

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
	for row in 2:      # 안이 비치게 뚫은 구멍 두 줄
		for i in 9:
			var hx: float = x0 + 10.0 + 9.0 * float(i)
			k.block(Vector3(hx - 2.7, y0 + 19.0 + 8.0 * float(row), BACK - 7.4), Vector3(hx + 2.7, y0 + 21.2 + 8.0 * float(row), BACK - 6.2), Kit.M.GLOW, {"tint": LAMP, "b": Vector4(0.62 - 0.05 * absf(float(i) - 5.0) - 0.10 * float(row), 0.0, 0.0, 0.0)})
	p.plate(Vector3(x0 + 3.0, y0 - 44.0, BACK), Vector3(x1 - 5.0, y0 - 20.0, BACK + 9.0), st.DARK, 0.6)      # 꺼진 가게 간판. 속이 빈 틀에 깨진 판이 반쯤 남았다
	k.block(Vector3(x0 + 6.0, y0 - 41.0, BACK + 8.6), Vector3(x0 + 52.0, y0 - 23.0, BACK + 9.8), Kit.M.PLAIN, {"tint": Color(0.150, 0.146, 0.130), "b": Vector4(0.3, 0.0, 0.5, 0.3), "takes": true})
	k.block(Vector3(x0 + 52.0, y0 - 41.0, BACK + 8.6), Vector3(x1 - 8.0, y0 - 23.0, BACK + 9.2), Kit.M.PLAIN, st.HOLE)
	for q in [-37.0, -28.0]:
		st.rod(Vector3(x0 + 54.0, y0 + float(q), BACK + 9.4), Vector3(x1 - 10.0, y0 + float(q), BACK + 9.4), 1.1, Color(0.090, 0.090, 0.084))
	st.settle(was)
	k.rect_light(Vector3((x0 + x1) * 0.5, y0 + 1.5, -214.0), Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, 24.0), Vector3(0.0, 1.0, 0.0), LAMP, 4.0, 60.0, 86.0, G.SHUTTER)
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
	var m: int = st.wall_with(B0, B1, TOP, GROUND, TILED, Kit.M.TILE, skin, [COOK], TILED - REAR)
	k.face(m, "r", Vector3(COOK.position.x - 10.0, COOK.position.y, -254.0), Vector3(COOK.position.x, GROUND, TILED), {"tol": 4.0})
	_kitchen()
	for e in [[694.0, 296.0, 50.0, 42.0, {}], [792.0, 298.0, 22.0, 18.0, {}], [788.0, 398.0, 22.0, 18.0, {}],
			[694.0, 194.0, 50.0, 42.0, {"lit": 0.20, "light": Color(1.0, 0.54, 0.22), "style": 2.0}], [792.0, 198.0, 22.0, 18.0, {}], [962.0, 292.0, 42.0, 42.0, {}],
			[694.0, -8.0, 50.0, 42.0, {}], [968.0, -8.0, 44.0, 42.0, {}], [1084.0, -8.0, 50.0, 42.0, {}], [694.0, 94.0, 50.0, 42.0, {}], [968.0, 92.0, 44.0, 42.0, {}], [1084.0, 92.0, 50.0, 42.0, {}]]:
		_pane(float(e[0]), float(e[1]), TILED, float(e[2]), float(e[3]), e[4])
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
	for e in [[0.17, 0.33, {"style": 4.0}], [0.50, 0.32, {"lit": 0.30, "light": Color(1.0, 0.66, 0.36), "style": 2.0, "spill": 5.0, "group": G.WINDOW}], [0.83, 0.33, {"style": 1.0}]]:
		var o: Dictionary = e[2]
		o.merge({"sill": false, "panes": 2, "tint": Color(0.120, 0.122, 0.118)})
		_pane(lerpf(x0, x1, float(e[0])), y, z1 - 3.0, (x1 - x0) * float(e[1]) - 6.0, h - 4.0, o)

# 난간만 있는 베란다. 이불이 난간에 걸려 있다
func _ledge(x0: float, x1: float, y: float, z1: float) -> void:
	k.solid(Vector3(x0, y, TILED), Vector3(x1, y + 7.0, z1), Kit.M.CONCRETE, st.SOOTY, {"sides": "b"})
	var was: int = k._p.size()
	p.railing(x0 + 1.0, x1 - 1.0, y, z1 - 3.0, 32.0, 21.0, st.DARK, 1.0)
	k.put(Kit.S.WAVE, Vector3(x0 + 46.0, y - 15.0, z1 + 0.6), Vector3(27.0, 19.0, 1.6), Kit.M.TARP, {"tint": Color(0.190, 0.180, 0.160), "a": Vector4(13.0, 1.0, 0.0, 0.0), "takes": false})
	k.put(Kit.S.WAVE, Vector3(x0 + 98.0, y - 19.0, z1 + 0.6), Vector3(14.0, 14.0, 1.4), Kit.M.TARP, {"tint": Color(0.130, 0.075, 0.056), "a": Vector4(10.0, 0.9, 0.0, 0.0), "takes": false})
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
	k.rect_light(Vector3(r.end.x - 20.0, r.position.y + 1.5, -200.0), Vector3(18.0, 0.0, 0.0), Vector3(0.0, 0.0, 26.0), Vector3(0.0, 1.0, -0.15), LAMP, 6.0, 60.0, 86.0, G.KITCHEN)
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

const SHOP := Rect2(1612.0, 506.0, 160.0, 94.0)      # 가게 뒤칸의 문 자리
const SHOP_IN: float = -240.0                         # 뒤칸의 안벽

func _low_house() -> void:
	var skin: Dictionary = {"tint": RENDER, "b": Vector4(0.0, 0.0, 0.9, 0.8), "seed": 71, "wear": 0.0, "r": 0.0, "takes": true}
	var m: int = st.wall_with(C0, C1, ROOF, GROUND, BACK, Kit.M.CONCRETE, skin, [SHOP], BACK - REAR)
	k.face(m, "t", Vector3(C0, ROOF, REAR), Vector3(C1, ROOF + 4.0, BACK))
	k.reopen(m)
	k.block(Vector3(C0 + 2.0, ROOF - 0.6, REAR + 4.0), Vector3(C1, ROOF + 2.0, BACK - 12.0), Kit.M.PLAIN, {"tint": Color(0.030, 0.044, 0.038), "b": Vector4(0.7, 0.0, 0.0, 0.0), "takes": true})      # 초록 방수칠을 한 옥상
	k.block(Vector3(C0 - 0.8, ROOF + 2.0, REAR), Vector3(C0 + 3.0, GROUND, BACK - 22.0), Kit.M.BRICK, {"tint": BRICK * 0.9, "b": Vector4(0.0, 0.0, 1.0, 0.9), "seed": 72, "takes": true})      # 틈 쪽의 옆벽은 미장을 하지 않은 벽돌이다
	k.close()
	k.card(BACK)
	for e in [[1352.0, 482.0, 27.0, 21.0, 5.0], [1590.0, 366.0, 34.0, 15.0, -4.0], [1764.0, 472.0, 19.0, 13.0, 8.0]]:
		k.put(Kit.S.RAGGED, Vector3(float(e[0]), float(e[1]), BACK), Vector3(float(e[2]), float(e[3]), 0.7), Kit.M.BRICK, {"rot": Vector3(0.0, 0.0, float(e[4])), "tint": BRICK * 0.95, "b": Vector4(0.0, 0.0, 0.9, 0.9), "a": Vector4(15.0, 9.0, 1.0, 1.0), "seed": 73, "takes": true})
	k.uncard()
	var was2: int = k._p.size()
	st.run([Vector3(1640.0, ROOF + 26.0, BACK + 3.4), Vector3(1640.0, 440.0, BACK + 3.4), Vector3(1600.0, 440.0, BACK + 3.4), Vector3(1600.0, 540.0, BACK + 3.4)], 1.5, {"tint": Color(0.110, 0.108, 0.098), "bend": 4.0})
	k.block(Vector3(1593.0, 540.0, BACK), Vector3(1607.0, 562.0, BACK + 9.0), Kit.M.PAINT, {"tint": Color(0.140, 0.140, 0.132), "wear": 0.5, "r": 1.6})
	p.plate(Vector3(1426.0, 486.0, BACK), Vector3(1454.0, 510.0, BACK + 5.0), Color(0.080, 0.084, 0.080), 0.6)      # 환풍구
	k.put(Kit.S.FAN, Vector3(1440.0, 498.0, BACK + 5.4), Vector3(9.4, 9.4, 1.2), Kit.M.PAINT, {"tint": Color(0.040, 0.042, 0.042), "a": Vector4(4.0, 4.2, 2.2, 0.5)})
	st.settle(was2)
	_shop(m)
	_pane(1368.0, 398.0, BACK, 40.0, 40.0, {"bars": true})
	_pane(1544.0, 398.0, BACK, 36.0, 38.0, {})
	_pane(1700.0, 398.0, BACK, 62.0, 42.0, {"style": 2.0})
	st.door(1458.0, 448.0, BACK, {"power": 0.0, "w": 32.0, "h": 72.0, "step": 0.6})
	_pane(1392.0, 520.0, BACK, 22.0, 18.0, {})
	var was: int = k._p.size()      # 유리문 위의 짧은 차양
	k.put(Kit.S.BOX, Vector3(1692.0, 494.0, BACK + 14.0), Vector3(92.0, 1.0, 14.6), Kit.M.PAINT, {"rot": Vector3(15.0, 0.0, 0.0), "tint": Color(0.048, 0.056, 0.054), "wear": 0.6, "b": Vector4(0.9, 0.0, 0.0, 1.0)})
	p.plate(Vector3(1600.0, 497.0, BACK + 26.0), Vector3(1784.0, 501.0, BACK + 28.0), Color(0.060, 0.070, 0.068), 0.6)
	for x in [1606.0, 1692.0, 1778.0]:
		st.bar(Vector3(float(x), 484.0, BACK + 1.0), Vector3(float(x), 497.0, BACK + 25.0), 1.0, 1.0, st.DEEP)
	st.settle(was)

# ── 빈집. 창을 모두 벽돌로 막았다 ────────────────────────────

# 가게의 뒤칸. 물건을 들이는 미닫이문 네 짝이 달렸고, 위쪽은 맑은 유리라 선반과 짐이 들여다보이고 아래쪽은 젖빛 유리다.
# 한 짝을 덜 닫아 두었다. m 은 집의 덩어리 번호다.
func _shop(m: int) -> void:
	var x0: float = SHOP.position.x
	var x1: float = SHOP.end.x
	var y0: float = SHOP.position.y
	k.face(m, "r", Vector3(x0 - 10.0, y0, SHOP_IN), Vector3(x0, GROUND, BACK), {"tol": 4.0})
	k.face(m, "l", Vector3(x1, y0, SHOP_IN), Vector3(x1 + 10.0, GROUND, BACK), {"tol": 4.0})
	k.mass(Vector3(x0 - 4.0, GROUND, SHOP_IN), Vector3(x1 + 4.0, GROUND + 7.0, BACK), {"sides": "t"})
	k.block(Vector3(x0 - 4.0, GROUND, SHOP_IN), Vector3(x1 + 4.0, GROUND + 7.0, BACK), Kit.M.TILE, {"tint": Color(0.30, 0.25, 0.19), "b": Vector4(20.0, 20.0, 0.8, 0.2), "takes": true})
	k.close()
	k.block(Vector3(x0 - 10.0, y0 - 20.0, SHOP_IN - 8.0), Vector3(x1 + 10.0, GROUND, SHOP_IN), Kit.M.CONCRETE, {"tint": Color(0.330, 0.285, 0.215), "b": Vector4(0.0, 0.0, 0.7, 0.3), "takes": true})
	k.mark(Kit.K.DAMP, Vector3(x1 - 40.0, y0 + 8.0, SHOP_IN), Vector2(34.0, 22.0), Kit.F.WALL, Color(0.120, 0.095, 0.060), 0.6)
	k.mark(Kit.K.POSTER, Vector3(x0 + 118.0, 540.0, SHOP_IN), Vector2(8.0, 11.0), Kit.F.WALL, Color(0.30, 0.27, 0.22), 0.9, Vector4(2.0, 0.1, 0.0, 5.0))      # 달력
	# 선반과 물건
	k.card(SHOP_IN + 26.0)
	var wood := Color(0.120, 0.088, 0.058)
	for x in [x0 + 8.0, x0 + 52.0, x0 + 96.0]:
		for z in [SHOP_IN + 4.0, SHOP_IN + 24.0]:
			k.block(Vector3(float(x) - 1.3, y0 + 8.0, float(z) - 1.3), Vector3(float(x) + 1.3, GROUND, float(z) + 1.3), Kit.M.PAINT, {"tint": st.DARK, "wear": 0.5})
	var d: RandomNumberGenerator = dice(77)
	for row in 3:
		var y: float = 532.0 + 23.0 * float(row)
		k.block(Vector3(x0 + 6.0, y, SHOP_IN + 2.0), Vector3(x0 + 98.0, y + 1.8, SHOP_IN + 26.0), Kit.M.BOARD, {"tint": wood, "b": Vector4(0.0, 0.6, 0.0, 0.0)})
		var x: float = x0 + 11.0
		while x < x0 + 90.0:
			var w: float = d.randf_range(6.0, 13.0)
			var h: float = d.randf_range(7.0, 16.0)
			var kind: float = d.randf()
			if kind < 0.20:
				x += w
				continue
			if kind < 0.56:
				k.block(Vector3(x, y - h, SHOP_IN + 8.0), Vector3(x + w, y, SHOP_IN + 22.0), Kit.M.BOARD, {"tint": Color(0.165, 0.120, 0.076) * d.randf_range(0.7, 1.2), "b": Vector4(0.0, 0.2, 0.0, 0.0), "r": 0.5})
			else:
				var r: float = minf(w * 0.30, 3.4)
				for i in 2:
					k.put(Kit.S.CYL, Vector3(x + r + (r * 2.0 + 0.7) * float(i), y - h * 0.42, SHOP_IN + 17.0), Vector3(r, h * 0.42, r), Kit.M.PAINT, {"tint": [Color(0.130, 0.055, 0.040), Color(0.060, 0.085, 0.080), Color(0.200, 0.185, 0.150)][d.randi_range(0, 2)], "wear": 0.3, "r": 0.8})
			x += w + d.randf_range(1.4, 5.0)
	k.uncard()
	_crates(x0 + 128.0, GROUND, SHOP_IN + 34.0, [2])
	var was: int = k._p.size()
	p.chunk(Vector3(x0 + 32.0, GROUND - 17.0, SHOP_IN + 44.0), Vector3(x0 + 62.0, GROUND, SHOP_IN + 66.0), Color(0.155, 0.115, 0.072), 0.2, 0.6)      # 아직 풀지 않은 짐
	p.chunk(Vector3(x0 + 38.0, GROUND - 28.0, SHOP_IN + 46.0), Vector3(x0 + 58.0, GROUND - 17.0, SHOP_IN + 63.0), Color(0.140, 0.100, 0.064), 0.2, 0.6)
	st.settle(was)
	p.tube(Vector3(x0 + 84.0, y0 + 11.0, -186.0), 24.0, 34.0, G.GLASS, Color(1.0, 0.66, 0.36))
	for x in [x0 + 66.0, x0 + 102.0]:
		st.rod(Vector3(float(x), y0 - 12.0, -186.0), Vector3(float(x), y0 + 7.0, -186.0), 0.5, st.DARK)
	k.rect_light(Vector3(x0 + 80.0, y0 + 1.5, -192.0), Vector3(72.0, 0.0, 0.0), Vector3(0.0, 0.0, 34.0), Vector3(0.0, 1.0, 0.0), Color(1.0, 0.62, 0.32), 1.8, 66.0, 88.0, G.GLASS)
	# 문짝 넷
	was = k._p.size()
	var frame := Color(0.074, 0.064, 0.052)
	for i in 4:
		var a: float = x0 + 40.0 * float(i) - (13.0 if i == 2 else 0.0)
		var z: float = BACK - (4.0 if i % 2 == 0 else 9.0)
		for e in [[a, a + 2.6, y0, GROUND], [a + 37.4, a + 40.0, y0, GROUND], [a, a + 40.0, y0, y0 + 2.6], [a, a + 40.0, 561.0, 564.0], [a, a + 40.0, GROUND - 5.0, GROUND - 0.6]]:
			k.block(Vector3(float(e[0]), float(e[2]), z - 1.4), Vector3(float(e[1]), float(e[3]), z + 1.4), Kit.M.PAINT, {"tint": frame, "wear": 0.55, "r": 0.3})
	for e in [[x0, x0 + 67.0, 83], [x0 + 67.0, x0 + 106.0, 91], [x0 + 120.0, x1, 87]]:      # 아래쪽의 젖빛 유리
		k.block(Vector3(float(e[0]), 563.0, BACK - 11.6), Vector3(float(e[1]), GROUND - 4.0, BACK - 10.6), Kit.M.PANE, {"tint": Color(1.0, 0.58, 0.26), "r": 0.1, "b": Vector4(0.17, 0.0, 1.0, 1.0), "seed": int(e[2])})
	p.plate(Vector3(x0 - 4.0, y0 - 5.0, BACK - 12.0), Vector3(x1 + 4.0, y0, BACK + 2.4), frame, 0.6, 0.6)
	for x in [x0, x1]:
		p.plate(Vector3(float(x) - 3.0, y0 - 4.0, BACK - 12.0), Vector3(float(x) + 3.0, GROUND, BACK + 2.0), frame, 0.6)
	k.block(Vector3(x0 - 6.0, GROUND - 1.6, BACK - 13.0), Vector3(x1 + 6.0, GROUND + 3.0, BACK + 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "r": 0.8})
	st.settle(was)
	k.rect_light(Vector3(x0 + 80.0, 556.0, BACK + 3.0), Vector3(72.0, 0.0, 0.0), Vector3(0.0, 40.0, 0.0), Vector3(0.0, 0.22, 1.0), LAMP, 6.5, 60.0, 88.0, G.GLASS)

func _empty_house() -> void:
	var skin: Dictionary = {"tint": BRICK * 0.66, "b": Vector4(0.0, 0.0, 1.0, 0.95), "seed": 81, "wear": 0.0, "r": 0.0, "takes": true}
	var m: int = st.wall_with(C1, D1, ROOF_D, GROUND, BACK - 6.0, Kit.M.BRICK, skin, [], BACK - 6.0 - REAR)
	k.face(m, "t", Vector3(C1, ROOF_D, REAR), Vector3(D1, ROOF_D + 4.0, BACK - 6.0))
	for e in [[1856.0, 334.0, 44.0, 42.0], [1966.0, 336.0, 46.0, 42.0], [1858.0, 440.0, 44.0, 42.0], [1968.0, 440.0, 46.0, 42.0], [1962.0, 560.0, 42.0, 80.0]]:
		_blocked(float(e[0]), float(e[1]), BACK - 6.0, float(e[2]), float(e[3]))
	k.mark(Kit.K.SPRAY, Vector3(1912.0, 386.0, BACK - 6.0), Vector2(48.0, 20.0), Kit.F.WALL, Color(0.180, 0.190, 0.186), 0.62, Vector4(0.0, 1.9, 0.0, 3.0))      # 빈집의 벽에 남은 낙서
	st.parapet(C1, D1, ROOF_D, BACK - 18.0, BACK - 6.0, {"h": 16.0, "mat": Kit.M.BRICK, "tint": BRICK * 0.7})

# 시멘트 벽돌로 막은 창
func _blocked(x: float, y: float, z: float, w: float, h: float) -> void:
	k.block(Vector3(x - w * 0.5, y - h * 0.5, z - 3.0), Vector3(x + w * 0.5, y + h * 0.5, z + 0.7), Kit.M.CONCRETE, {"tint": Color(0.110, 0.108, 0.102), "b": Vector4(19.0, 10.0, 0.7, 0.7), "seed": int(x), "takes": true})
	k.block(Vector3(x - w * 0.5 - 4.0, y - h * 0.5 - 6.0, z - 3.0), Vector3(x + w * 0.5 + 4.0, y - h * 0.5, z + 1.6), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.7, "b": Vector4(0.0, 0.0, 0.8, 0.8), "r": 0.6})

# ── 시설의 벽과 나가는 문 ─────────────────────────────────────

func _facility() -> void:
	var face: Dictionary = {"tint": Parts.CONC * 0.72, "b": Vector4(180.0, 140.0, 0.9, 0.6), "seed": 91, "wear": 0.0, "r": 0.0, "takes": true}
	for e in [[D1, LOW0], [LOW1, E0 + 20.0]]:
		k.mass(Vector3(float(e[0]), TOP, ACROSS), Vector3(float(e[1]), GROUND, BACK), {"sides": "lr", "hollow": true})
		k.block(Vector3(float(e[0]), TOP, ACROSS), Vector3(float(e[1]), GROUND, BACK), Kit.M.CONCRETE, face)
		k.close()
	k.mass(Vector3(LOW0 - 4.0, LOW_TOP, BACK - 30.0), Vector3(LOW1 + 4.0, GROUND, BACK), {"sides": "t", "hollow": true})
	k.block(Vector3(LOW0 - 4.0, LOW_TOP, BACK - 30.0), Vector3(LOW1 + 4.0, GROUND, BACK), Kit.M.CONCRETE, face)
	k.close()
	k.block(Vector3(LOW0, LOW_TOP - 7.0, BACK - 35.0), Vector3(LOW1, LOW_TOP, BACK + 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.72, "b": Vector4(120.0, 40.0, 0.9, 0.6), "r": 1.4, "seed": 95, "takes": true})
	st.fence(LOW0 + 8.0, LOW1 - 8.0, LOW_TOP - 7.0, BACK - 16.0, {"h": 44.0})
	k.mass(Vector3(E0, TOP, BACK), Vector3(RIGHT, GROUND, -16.0), {"sides": "l", "hollow": true})
	for e in [[E0, TOP, 5046.0, GROUND], [5114.0, TOP, RIGHT, GROUND], [5046.0, TOP, 5114.0, 438.0]]:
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
	st.shelf(D[6].x, D[6].y, D[6].z, BACK, 6.4, {"solid": true, "feet": []})      # 초소의 지붕. 앞으로 나온 처마를 두 막대가 받친다
	for x in [D[6].x + 14.0, D[6].y - 14.0]:
		st.bar(Vector3(float(x), D[6].z + 40.0, -60.0), Vector3(float(x), D[6].z + 8.0, -6.0), 1.6, 1.6, st.DEEP)
	st.shelf(D[7].x, D[7].y, D[7].z, BACK, 6.4, {"feet": [3310.0, 3412.0]})
	st.shelf(D[8].x, D[8].y, D[8].z, BACK, 6.4, {"feet": [3506.0, 3622.0, 3736.0]})
	st.scaffold(D[9].x, D[9].y, GROUND, [D[9].z], BACK - 6.0)
	st._deck(D[10].x, D[10].y, D[10].z, -128.0, 6.4, {"solid": true})      # 화물차의 지붕. 옆으로 편 차양처럼 차체보다 앞으로 나와 있다
	var was: int = k._p.size()
	for q in [0.06, 0.5, 0.94]:
		for z in [-120.0, -62.0]:
			st.post(lerpf(D[10].x, D[10].y, float(q)), D[10].z + 1.0, D[10].z + 5.0, float(z), 1.4, st.DARK)
	for q in [0.04, 0.96]:
		st.bar(Vector3(lerpf(D[10].x, D[10].y, float(q)), D[10].z + 4.0, 1.0), Vector3(lerpf(D[10].x, D[10].y, float(q)), D[10].z + 30.0, -55.0), 1.7, 1.5, st.DARK)
	st.settle(was)
	st.shelf(D[11].x, D[11].y, D[11].z, BACK, 6.4, {"feet": [4572.0, 4704.0]})
	p.ladder(4726.0, D[11].z - 2.0, GROUND, BACK + 10.0, 7.0, st.DARK)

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

# ── 살림 ────────────────────────────────────────────────────

# 집 앞에 내놓은 것들. 문마다 그 집에서 쓰는 물건이 붙어 있다
func _homes() -> void:
	# 벽돌집: 살림집의 뒷문, 계량기, 화분
	st.door(236.0, GROUND, BACK, {"power": 0.0, "w": 34.0, "h": 76.0, "step": 0.6, "tint": Color(0.070, 0.062, 0.050)})
	_meters(282.0, 548.0, BACK)
	_pots(176.0, GROUND, BACK + 12.0, 2)
	for e in [[358.0, 0.0], [412.0, 5.0]]:      # 밟는 판 밑의 큰 실외기 둘
		st.aircon(float(e[0]), GROUND, BACK + float(e[1]), {"w": 40.0, "h": 34.0, "d": 15.0, "dir": 1.0 if float(e[1]) > 0.0 else -1.0})
	st.bags(616.0, GROUND, -128.0, 3)
	_mop(603.0, GROUND, BACK + 7.0)
	k.block(Vector3(A1, 492.0, TILED - 8.0), Vector3(B0, GROUND, TILED - 5.0), Kit.M.TIN, {"shape": Kit.S.WAVE, "tint": Color(0.070, 0.078, 0.076), "a": Vector4(7.4, 1.5, 0.0, 0.0), "b": Vector4(60.0, 120.0, 0.7, 1.0), "takes": true})      # 틈을 막은 함석판
	for e in [[156.0, -300.0], [330.0, -270.0], [344.0, -270.0]]:      # 두 집 사이의 틈을 건너는 관
		st.rod(Vector3(A1 - 2.0, float(e[0]), float(e[1])), Vector3(B0 + 2.0, float(e[0]) + 3.0, float(e[1])), 2.0, st.DEEP)
	# 타일집: 밥집의 뒷문
	_crates(664.0, GROUND, TILED + 6.0, [3, 2])
	_cans(748.0, GROUND, TILED + 8.0)
	_tub(868.0, GROUND, TILED + 24.0)
	for x in [956.0, 971.0]:
		_gas(float(x), GROUND, TILED + 10.0)
	st.run([Vector3(956.0, 553.0, TILED + 10.0), Vector3(956.0, 545.0, TILED + 6.0), Vector3(964.0, 540.0, TILED + 3.0), Vector3(944.0, 534.0, TILED + 3.0)], 0.9, {"mat": Kit.M.RUBBER, "tint": Color(0.050, 0.048, 0.044), "bend": 4.0})
	_crates(996.0, GROUND, TILED + 6.0, [1])
	# 틈: 큰길 쪽의 쪽문과 빨랫줄
	k.zone = "mid"
	k.card(REAR + 14.0)
	for e in [[1180.0, 1233.0], [1240.0, 1292.0]]:
		p.plate(Vector3(float(e[0]), 552.0, REAR + 13.0), Vector3(float(e[1]), 596.0, REAR + 14.6), st.DEEP, 0.7)
		for y in [506.0, 551.0]:
			st.rod(Vector3(float(e[0]), float(y), REAR + 14.0), Vector3(float(e[1]), float(y), REAR + 14.0), 1.6, st.DEEP)
		for i in 7:
			st.post(lerpf(float(e[0]) + 1.0, float(e[1]) - 1.0, float(i) / 6.0), 502.0, 552.0, REAR + 14.0, 1.1, st.DEEP)
	k.uncard()
	_laundry(1180.0, 1294.0, 430.0, -330.0, 430.0)
	k.zone = "near"
	# 낮은 집: 자전거, 유리문 옆의 화분과 걸상
	_bike(1352.0, GROUND, BACK + 10.0)
	_pots(1590.0, GROUND, BACK + 10.0, 1)
	_stool(1786.0, GROUND, BACK + 20.0)
	st.downpipe(1306.0, ROOF - 4.0, GROUND, BACK, 2.8)
	st.downpipe(1802.0, ROOF_D + 6.0, GROUND, BACK - 6.0, 2.6)

# 플라스틱 짐 상자를 쌓은 것. cols 는 줄마다 쌓은 수
func _crates(x: float, y: float, z: float, cols: Array) -> void:
	var d: RandomNumberGenerator = dice(int(x))
	var tones: Array = [Color(0.040, 0.062, 0.052), Color(0.090, 0.038, 0.028), Color(0.036, 0.050, 0.070)]
	for c in cols.size():
		for r in int(cols[c]):
			var was: int = k._p.size()
			var cx: float = x + 25.0 * float(c) + d.randf_range(-1.2, 1.2)
			var top: float = y - 17.0 * float(r + 1)
			var tint: Color = (tones[(c + r * 2) % 3] as Color) * d.randf_range(0.8, 1.1)
			k.block(Vector3(cx - 11.5, top + 0.8, z), Vector3(cx + 11.5, top + 17.0, z + 24.0), Kit.M.PAINT, {"tint": tint, "wear": 0.25, "r": 1.0, "b": Vector4(0.7, 0.0, 0.0, 0.6), "takes": true})
			for i in 3:
				k.block(Vector3(cx - 9.6 + 6.6 * float(i), top + 5.4, z + 23.4), Vector3(cx - 4.0 + 6.6 * float(i), top + 13.0, z + 24.3), Kit.M.PLAIN, st.HOLE)
			p.plate(Vector3(cx - 12.0, top + 0.4, z - 0.4), Vector3(cx + 12.0, top + 2.6, z + 24.6), tint * 0.9, 0.3)
			st.settle(was)

# 식당에서 쓰고 내놓은 네모난 기름통
func _cans(x: float, y: float, z: float) -> void:
	var was: int = k._p.size()
	for e in [[0.0, 0.0, 0.0, 0.0], [9.0, 0.0, 2.0, 7.0], [18.2, 0.0, -1.0, -4.0], [4.0, 1.0, 0.5, 12.0], [13.4, 1.0, 0.0, -6.0]]:
		var c := Vector3(x + float(e[0]), y - 5.8 - 11.4 * float(e[1]), z + 5.0 + float(e[2]))
		k.put(Kit.S.BOX, c, Vector3(4.0, 5.6, 4.0), Kit.M.GALV, {"rot": Vector3(0.0, float(e[3]), 0.0), "tint": Parts.ZINC * 0.55, "wear": 0.7, "r": 0.7, "seed": int(c.x)})
		k.put(Kit.S.TUBE, c + Vector3(0.0, -5.9, 0.0), Vector3(1.6, 0.7, 1.6), Kit.M.GALV, {"tint": Parts.ZINC * 0.4, "a": Vector4(0.6, 0.0, 0.0, 0.0)})
	st.settle(was)

# 부엌에 대는 가스통. 사슬로 벽에 묶여 있다
func _gas(x: float, y: float, z: float) -> void:
	k.card(z)
	var tint := Color(0.170, 0.172, 0.166)
	k.put(Kit.S.CYL, Vector3(x, y - 19.0, z), Vector3(6.2, 17.0, 6.2), Kit.M.PAINT, {"tint": tint, "wear": 0.6, "r": 3.0, "b": Vector4(0.8, 0.0, 0.0, 0.0), "takes": true})
	k.put(Kit.S.TUBE, Vector3(x, y - 1.6, z), Vector3(6.0, 1.6, 6.0), Kit.M.PAINT, {"tint": tint * 0.6, "wear": 0.7, "a": Vector4(1.0, 0.0, 0.0, 0.0)})
	k.put(Kit.S.TUBE, Vector3(x, y - 41.0, z), Vector3(4.6, 3.4, 4.6), Kit.M.PAINT, {"tint": tint * 0.7, "wear": 0.6, "a": Vector4(0.8, 0.0, 0.0, 0.0)})
	st.post(x, y - 43.0, y - 36.0, z, 1.4, Parts.BARE * 0.6, Kit.M.STEEL)
	k.bar(Kit.S.CHAIN, Vector3(x - 9.0, y - 27.0, z + 4.0), Vector3(x + 9.0, y - 27.0, z + 4.0), 1.1, 1.1, Kit.M.STEEL, {"tint": Parts.BARE * 0.5, "a": Vector4(3.0, 0.5, 0.0, 0.0)})
	k.uncard()

# 함지. 물이 담겨 있다
func _tub(x: float, y: float, z: float) -> void:
	var was: int = k._p.size()
	k.put(Kit.S.CONE, Vector3(x, y - 6.5, z), Vector3(13.0, 6.5, 13.0), Kit.M.RUBBER, {"tint": Color(0.105, 0.036, 0.026), "a": Vector4(13.0, 10.0, 0.0, 0.0)})
	k.put(Kit.S.TUBE, Vector3(x, y - 13.0, z), Vector3(13.8, 1.0, 13.8), Kit.M.RUBBER, {"tint": Color(0.120, 0.042, 0.030), "a": Vector4(1.4, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, Vector3(x, y - 12.6, z), Vector3(12.0, 0.5, 12.0), Kit.M.WATER, {"tint": Color(0.020, 0.026, 0.028), "b": Vector4(0.2, 0.0, 0.0, 0.5)})
	st.settle(was)

# 벽에 기대 놓은 대걸레와 들통
func _mop(x: float, y: float, z: float) -> void:
	k.card(z)
	st.rod(Vector3(x - 8.0, y - 50.0, z), Vector3(x + 1.0, y - 8.0, z), 0.9, Color(0.130, 0.104, 0.074), Kit.M.WOOD)
	k.put(Kit.S.BUSH, Vector3(x + 2.0, y - 5.0, z), Vector3(6.0, 5.0, 3.0), Kit.M.ROPE, {"tint": Color(0.150, 0.145, 0.130), "a": Vector4(2.6, 1.0, 0.0, 0.0), "takes": false})
	k.uncard()

# 전기와 가스의 계량기. 관이 위에서 내려와 저마다 하나씩 거쳐 간다
func _meters(x: float, y: float, z: float) -> void:
	var was: int = k._p.size()
	p.plate(Vector3(x - 19.0, y - 26.0, z), Vector3(x + 19.0, y + 4.0, z + 2.0), Color(0.080, 0.070, 0.056), 0.6)
	for i in 3:
		var cx: float = x - 12.4 + 12.4 * float(i)
		k.block(Vector3(cx - 5.0, y - 22.0, z + 2.0), Vector3(cx + 5.0, y - 6.0, z + 8.6), Kit.M.PAINT, {"tint": Color(0.150, 0.150, 0.142), "wear": 0.4, "r": 1.4})
		k.put(Kit.S.CYL, Vector3(cx, y - 16.0, z + 9.0), Vector3(3.7, 1.0, 3.7), Kit.M.PANE, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.05, 0.05, 0.05), "b": Vector4(0.0, 0.0, 0.8, 1.0)})
		st.post(cx, y - 6.0, y + 10.0, z + 4.0, 0.9, st.DARK)
	st.post(x + 12.4, 501.0, y - 26.0, z + 4.0, 1.2, st.DARK)
	st.run([Vector3(x - 12.4, y + 10.0, z + 4.0), Vector3(x + 12.4, y + 10.0, z + 4.0), Vector3(x + 12.4, GROUND, z + 4.0)], 1.2, {"tint": st.DARK, "bend": 2.4})
	st.settle(was)

# 스티로폼 상자에 심은 푸성귀
func _pots(x: float, y: float, z: float, n: int) -> void:
	var d: RandomNumberGenerator = dice(int(x) + 3)
	for i in n:
		var was: int = k._p.size()
		var cx: float = x + 21.0 * float(i)
		k.block(Vector3(cx - 9.0, y - 9.5, z), Vector3(cx + 9.0, y, z + 13.0), Kit.M.PLAIN, {"tint": Color(0.170, 0.168, 0.158), "b": Vector4(0.2, 0.0, 0.8, 0.6), "r": 0.8, "takes": true})
		for q in 3:
			var h: float = d.randf_range(6.0, 11.0)
			k.put(Kit.S.BUSH, Vector3(cx - 5.0 + 5.0 * float(q), y - 9.0 - h * 0.7, z + 6.0), Vector3(5.4, h, 5.0), Kit.M.LEAF, {"tint": Color(0.034, 0.050, 0.022), "a": Vector4(4.4, 1.6, 0.3, 3.0), "takes": false})
		st.settle(was)

# 등받이 없는 플라스틱 걸상
func _stool(x: float, y: float, z: float) -> void:
	k.card(z)
	var tint := Color(0.110, 0.044, 0.034)
	k.block(Vector3(x - 6.4, y - 15.0, z - 6.0), Vector3(x + 6.4, y - 13.0, z + 6.0), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.2, "r": 0.9, "b": Vector4(0.5, 0.0, 0.0, 0.8)})
	for q in [-1.0, 1.0]:
		st.bar(Vector3(x + 5.2 * float(q), y - 13.0, z + 3.0), Vector3(x + 7.4 * float(q), y, z + 5.0), 1.3, 1.3, tint)
	st.bar(Vector3(x - 6.4, y - 6.0, z + 3.6), Vector3(x + 6.4, y - 6.0, z + 3.6), 0.9, 0.9, tint * 0.9)
	k.uncard()

# 벽에 기대 세운 자전거. 앞이 오른쪽을 본다
func _bike(x: float, y: float, z: float) -> void:
	k.card(z)
	var tint := Color(0.052, 0.060, 0.062)
	var a := Vector3(x - 17.0, y - 10.6, z)
	var b := Vector3(x + 17.0, y - 10.6, z)
	for c in [a, b]:
		k.put(Kit.S.SHEAVE, c, Vector3(10.6, 10.6, 0.9), Kit.M.RUBBER, {"tint": Color(0.030, 0.030, 0.031), "a": Vector4(1.5, 0.34, 1.3, 11.0)})
	var seat := Vector3(x - 7.0, y - 27.0, z)
	var crank := Vector3(x - 3.0, y - 9.6, z)
	var head := Vector3(x + 11.0, y - 26.0, z)
	for e in [[a, crank], [a, seat], [crank, seat + Vector3(0.0, 1.0, 0.0)], [crank, head], [seat + Vector3(1.0, 5.0, 0.0), head], [b, head + Vector3(-1.0, -6.0, 0.0)]]:
		st.rod(e[0], e[1], 1.0, tint)
	k.block(Vector3(seat.x - 5.0, seat.y - 3.0, z - 2.0), Vector3(seat.x + 4.0, seat.y - 0.6, z + 2.0), Kit.M.RUBBER, {"tint": Color(0.030, 0.028, 0.027), "r": 1.0})
	st.rod(head + Vector3(-1.4, -6.0, 0.0), head + Vector3(-5.0, -8.4, 0.0), 0.9, Parts.BARE * 0.5, Kit.M.STEEL)
	k.block(Vector3(b.x - 5.0, y - 34.0, z - 6.0), Vector3(b.x + 8.0, y - 24.0, z + 6.0), Kit.M.PAINT, {"shape": Kit.S.PERF, "tint": tint * 0.8, "a": Vector4(3.2, 0.9, 0.0, 0.0), "wear": 0.5})
	k.block(Vector3(a.x - 9.0, y - 23.0, z - 3.0), Vector3(a.x + 8.0, y - 21.6, z + 3.0), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.6})
	k.put(Kit.S.SHEAVE, crank, Vector3(3.4, 3.4, 0.8), Kit.M.STEEL, {"tint": Parts.BARE * 0.4, "a": Vector4(0.8, 0.5, 0.8, 5.0)})
	k.uncard()

# ── 시설 쪽의 물건 ──────────────────────────────────────────

func _works() -> void:
	# 레버에서 감개와 숨은 칸으로 올라가는 전선관. 레버가 무엇을 여는지 벽이 알려 준다
	st.run([Vector3(2092.0, GROUND, BACK + 3.0), Vector3(2092.0, 330.0, BACK + 3.0), Vector3(2256.0, 330.0, BACK + 3.0)], 1.7, {"tint": Parts.ZINC * 0.34, "mat": Kit.M.GALV, "bend": 7.0})
	st.run([Vector3(2084.0, GROUND, BACK + 3.0), Vector3(2084.0, 170.0, BACK + 3.0), Vector3(2098.0, 170.0, BACK + 3.0)], 1.7, {"tint": Parts.ZINC * 0.34, "mat": Kit.M.GALV, "bend": 7.0})
	var was: int = k._p.size()
	for y in [560.0, 470.0, 384.0, 262.0]:
		p.plate(Vector3(2079.0, float(y) - 1.4, BACK), Vector3(2097.0, float(y) + 1.4, BACK + 5.4), st.DARK, 0.6)
	st.settle(was)
	# 높은 데에 난 가는 감시창. 안쪽 불이 조금 샌다
	k.card(BACK)
	p.plate(Vector3(2420.0, 138.0, BACK), Vector3(2560.0, 143.0, BACK + 9.0), st.DARK, 0.6)
	k.block(Vector3(2424.0, 143.0, BACK), Vector3(2556.0, 156.0, BACK + 0.8), Kit.M.PLAIN, st.HOLE)
	k.block(Vector3(2426.0, 145.0, BACK + 0.4), Vector3(2512.0, 153.0, BACK + 1.2), Kit.M.PANE, {"tint": LAMP, "b": Vector4(0.30, 0.0, 0.9, 1.0), "r": 0.1})
	k.uncard()
	# 고장 난 감시 카메라. 까치발에서 떨어져 전선에 매달려 있다. 이 골목이 경비의 눈에 들지 않는 까닭이다
	was = k._p.size()
	p.plate(Vector3(2514.0, 366.0, BACK), Vector3(2526.0, 382.0, BACK + 2.4), st.DARK, 0.6)
	st.rod(Vector3(2520.0, 374.0, BACK + 2.0), Vector3(2520.0, 374.0, BACK + 24.0), 1.5, st.DARK)
	p.sag(Vector3(2520.0, 375.0, BACK + 22.0), Vector3(2512.0, 402.0, BACK + 24.0), 5.0, 0.8)
	k.put(Kit.S.BOX, Vector3(2509.0, 413.0, BACK + 24.0), Vector3(5.0, 11.0, 5.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 17.0), "tint": Color(0.150, 0.150, 0.142), "wear": 0.5, "r": 1.0})
	k.put(Kit.S.CYL, Vector3(2505.6, 424.4, BACK + 24.0), Vector3(3.6, 1.6, 3.6), Kit.M.PANE, {"rot": Vector3(0.0, 0.0, 17.0), "tint": Color(0.05, 0.05, 0.05), "b": Vector4(0.0, 0.5, 0.6, 1.0)})
	st.settle(was)
	# 벽 밑의 두꺼운 굽
	k.mass(Vector3(D1 - 2.0, 566.0, BACK), Vector3(E0 + 2.0, GROUND, BACK + 12.0), {"sides": "tl"})
	k.block(Vector3(D1 - 2.0, 566.0, BACK), Vector3(E0 + 2.0, GROUND, BACK + 12.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.60, "b": Vector4(0.0, 0.0, 1.0, 0.9), "r": 1.4, "seed": 93, "takes": true})
	k.close()
	st.downpipe(2584.0, TOP, GROUND, BACK, 4.2, {"head": false})
	k.letters("way", Vector3(2468.0, 246.0, BACK), 26.0, Kit.F.WALL, Color(0.40, 0.395, 0.37), 0.72)
	dr.sandbags(2016.0, GROUND, BACK + 8.0, 2, 2)      # 빈집에서 헐어 낸 것을 담은 자루

# ── 담장을 따라 난 길. 초소, 하역장, 문 앞 ─────────────────────

func _yard() -> void:
	# 초소와 들린 차단봉, 길을 좁히는 방호벽
	st.booth(2860.0, GROUND, -130.0, {"w": 132.0, "h": 91.0, "d": 68.0, "power": 120.0, "group": G.DOOR})
	st.boom_gate(2716.0, GROUND, -98.0, 1.0, 150.0, 70.0)
	st.jersey(3078.0, GROUND, -112.0, 46.0, -4.0)
	dr.sandbags(2952.0, GROUND, BACK + 6.0, 2, 3)
	st.lamp_post(3236.0, GROUND, -108.0, -1.0, {"h": 262.0, "power": 1500.0, "group": G.DOOR})
	st.dumpster(3258.0, GROUND, -128.0)
	k.letters("silo", Vector3(2962.0, 396.0, BACK), 92.0, Kit.F.WALL, Color(0.42, 0.415, 0.39), 0.74)
	# 하역장. 닫힌 문 둘과 그 앞의 짐. 등은 문 위의 글자와 처마를 함께 비춘다
	_bay(3552.0, 112.0, 120.0)
	_bay(3694.0, 112.0, 120.0)
	_crates(3300.0, GROUND, BACK + 8.0, [2, 3, 2, 1])
	_crates(3790.0, GROUND, BACK + 8.0, [1, 3])
	st.wall_lamp(Vector3(3622.0, 330.0, BACK), 46.0, {"power": 1300.0, "group": G.DOOR})
	k.letters("supply", Vector3(3622.0, 390.0, BACK), 27.0, Kit.F.WALL, Color(0.46, 0.45, 0.41), 0.80)
	sr.forklift(4076.0, GROUND, -104.0, -1.0, {"lift": 10.0})
	st.bags(3858.0, GROUND, -122.0, 3)
	st.wheel_stop(3552.0, GROUND, -84.0)
	st.wheel_stop(3694.0, GROUND, -84.0)
	for x in [3478.0, 3496.0, 3750.0, 3768.0]:      # 차를 세우는 자리의 금
		k.mark(Kit.K.STRIPE, Vector3(float(x), GROUND, -76.0), Vector2(3.0, 34.0), Kit.F.TOP, Color(0.30, 0.25, 0.10), 0.6)
	# 문 앞. 짐을 싣고 온 차와 불 켜진 건물
	st.truck(4320.0, GROUND, -92.0, -1.0, {"long": 214.0})
	st.tripod_lamp(4470.0, GROUND, -96.0, Vector3(4620.0, 560.0, -60.0), {"power": 1300.0, "group": G.DOOR})
	st.wall_lamp(Vector3(4880.0, 330.0, BACK), 46.0, {"power": 1300.0, "group": G.DOOR})
	k.card(BACK)
	for e in [[4400.0, 176.0, 74.0, 30.0, 0.42], [4498.0, 176.0, 74.0, 30.0, 0.0], [4690.0, 176.0, 74.0, 30.0, 0.30]]:      # 건물의 가로로 긴 창
		var a := Vector3(float(e[0]), float(e[1]), BACK)
		var b := Vector3(float(e[0]) + float(e[2]), float(e[1]) + float(e[3]), BACK)
		p.plate(a + Vector3(-5.0, -5.0, 0.0), b + Vector3(5.0, 5.0, 4.0), st.DARK, 0.5)
		k.block(a + Vector3(0.0, 0.0, 3.4), b + Vector3(0.0, 0.0, 4.6), Kit.M.PLAIN, st.HOLE)
		if float(e[4]) > 0.0:
			k.block(a + Vector3(2.0, 2.0, 4.4), b + Vector3(-2.0, -2.0, 5.2), Kit.M.PANE, {"tint": LAMP, "b": Vector4(float(e[4]), 0.0, 0.9, 1.0), "r": 0.1})
	k.uncard()
	# 하역장에서 건물로 들어가는 굵은 관 두 줄과 그 밑의 배전 상자
	for e in [[306.0, 9.0, 3806.0], [330.0, 6.0, 3872.0]]:
		var y: float = float(e[0])
		var r: float = float(e[1])
		st.run([Vector3(float(e[2]), GROUND, BACK + r + 7.0), Vector3(float(e[2]), y, BACK + r + 7.0), Vector3(LOW1 + 34.0, y, BACK + r + 7.0), Vector3(LOW1 + 34.0, y, BACK - 6.0)], r, {"tint": Parts.ZINC * 0.36, "mat": Kit.M.GALV, "bend": 20.0, "ring": 132.0})
	for x in [3950.0, 4108.0, 4222.0]:
		p.plate(Vector3(float(x) - 3.0, 292.0, BACK), Vector3(float(x) + 3.0, 342.0, BACK + 5.0), st.DARK, 0.6)
	k.mass(Vector3(4180.0, 440.0, BACK), Vector3(4236.0, 520.0, BACK + 14.0), {"sides": "tlr"})
	k.block(Vector3(4180.0, 440.0, BACK), Vector3(4236.0, 520.0, BACK + 14.0), Kit.M.PAINT, {"tint": Color(0.092, 0.104, 0.100), "wear": 0.5, "r": 1.4, "takes": true})
	k.close()
	st.run([Vector3(4208.0, 440.0, BACK + 6.0), Vector3(4208.0, 352.0, BACK + 6.0)], 1.7, {"tint": Parts.ZINC * 0.34, "mat": Kit.M.GALV})
	# 전선관. 등으로 올라간다
	st.run([Vector3(3170.0, 540.0, BACK + 3.0), Vector3(3440.0, 540.0, BACK + 3.0), Vector3(3440.0, 312.0, BACK + 3.0), Vector3(3622.0, 312.0, BACK + 3.0)], 1.7, {"tint": Parts.ZINC * 0.34, "mat": Kit.M.GALV, "bend": 7.0})
	st.downpipe(2604.0, LOW_TOP, GROUND, BACK, 3.0)
	st.downpipe(4274.0, LOW_TOP, GROUND, BACK, 3.4)
	k.mass(Vector3(4416.0, 330.0, BACK), Vector3(4488.0, 398.0, BACK + 16.0), {"sides": "tl"})      # 벽에 달린 환기 상자
	k.block(Vector3(4416.0, 330.0, BACK), Vector3(4488.0, 398.0, BACK + 16.0), Kit.M.GALV, {"shape": Kit.S.SLATS, "tint": Parts.ZINC * 0.42, "a": Vector4(7.0, 1.0, 0.8, 0.0), "wear": 0.5, "r": 1.4, "takes": true})
	k.close()
	# 물 자국과 금과 기름
	var d: RandomNumberGenerator = dice(97)
	for x in [2690.0, 3180.0, 3420.0, 3800.0, 4060.0, 4210.0, 4430.0, 4600.0, 4840.0]:
		k.mark(Kit.K.RUN, Vector3(float(x) + d.randf_range(-24.0, 24.0), 320.0 + d.randf_range(0.0, 60.0), BACK), Vector2(d.randf_range(16.0, 40.0), d.randf_range(70.0, 130.0)), Kit.F.WALL, Color(0.050, 0.049, 0.046), 0.6, Vector4(6.0, 0.4, 0.0, 0.0))
	for x in [2740.0, 3120.0, 3470.0, 3900.0, 4180.0, 4560.0, 4790.0]:
		k.mark(Kit.K.MOSS, Vector3(float(x), 586.0, BACK), Vector2(d.randf_range(50.0, 110.0), 18.0), Kit.F.WALL, Color(0.046, 0.060, 0.028), 0.8, Vector4(1.0, 0.0, 0.0, 0.0))
	for x in [2820.0, 3340.0, 3760.0, 4100.0, 4700.0]:
		k.mark(Kit.K.CRACK, Vector3(float(x), GROUND, d.randf_range(-90.0, -50.0)), Vector2(60.0, 22.0), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, 3.0)
	for x in [3560.0, 3700.0, 4290.0, 4390.0]:
		k.mark(Kit.K.OIL, Vector3(float(x), GROUND, d.randf_range(-80.0, -40.0)), Vector2(38.0, 13.0), Kit.F.TOP, Color(0.018, 0.018, 0.019), 0.7)
	# 기초 속을 지나는 배수관과 전선 묶음. 이음매의 간격이 고르지 않다
	k.zone = "low"
	k.card(EDGE)
	var pipe: Dictionary = {"tint": Color(0.084, 0.088, 0.086), "wear": 0.7, "b": Vector4(0.5, 0.0, 0.0, 0.6)}
	k.bar(Kit.S.CYL, Vector3(2470.0, 650.0, EDGE - 6.0), Vector3(4996.0, 650.0, EDGE - 6.0), 8.0, 8.0, Kit.M.RUST, pipe)
	for x in [2480.0, 2668.0, 2932.0, 3104.0, 3390.0, 3566.0, 3842.0, 4006.0, 4288.0, 4470.0, 4742.0, 4964.0]:
		k.bar(Kit.S.CYL, Vector3(float(x) - 7.0, 650.0, EDGE - 6.0), Vector3(float(x) + 7.0, 650.0, EDGE - 6.0), 10.6, 10.6, Kit.M.RUST, pipe)
	for e in [[2752.0, 690.0], [3660.0, 684.0], [4540.0, 692.0]]:      # 자른 면에 드러난 전선관 묶음
		for i in 6:
			var at := Vector3(float(e[0]) + 19.0 * float(i % 3), float(e[1]) + 18.0 * float(i / 3), EDGE - 3.0)
			k.put(Kit.S.CYL, at, Vector3(7.4, 1.4, 7.4), Kit.M.PLAIN, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.012, 0.013, 0.014)})
			k.put(Kit.S.TUBE, at, Vector3(8.6, 1.8, 8.6), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.CONC_DARK * 0.9, "a": Vector4(1.3, 0.0, 0.0, 0.0)})
	k.uncard()
	k.zone = "near"

# 벽에 달린 하역 문. 닫힌 철판과 그 위의 통, 양옆의 레일, 짐칸이 부딪히는 고무 받침
func _bay(x: float, w: float, h: float) -> void:
	var was: int = k._p.size()
	var l: float = x - w * 0.5
	var r: float = x + w * 0.5
	k.block(Vector3(l, GROUND - h, BACK), Vector3(r, GROUND - 3.0, BACK + 4.0), Kit.M.PAINT, {"shape": Kit.S.PLATES, "tint": Color(0.098, 0.112, 0.110), "a": Vector4(8.0, 0.9, 0.0, 0.0), "wear": 0.55, "seed": int(x), "takes": true})
	k.block(Vector3(l - 10.0, GROUND - h - 24.0, BACK), Vector3(r + 10.0, GROUND - h + 2.0, BACK + 26.0), Kit.M.PAINT, {"tint": Color(0.070, 0.080, 0.080), "wear": 0.5, "r": 3.0, "takes": true})
	for e in [l, r]:
		p.plate(Vector3(float(e) - 5.0, GROUND - h, BACK), Vector3(float(e) + 5.0, GROUND - 1.0, BACK + 8.0), st.DARK, 0.6)
		k.block(Vector3(float(e) - 9.0, GROUND - 44.0, BACK + 8.0), Vector3(float(e) + 9.0, GROUND - 20.0, BACK + 20.0), Kit.M.RUBBER, {"tint": Parts.BLACK, "r": 1.6})
	st.settle(was)

# ── 전선 ────────────────────────────────────────────────────

func _wires() -> void:
	var at: Array = st.pole(1794.0, GROUND, -118.0, {"h": 452.0, "lean": 4.0, "arm": 84.0})
	for e in [[Vector3(566.0, 178.0, BACK + 4.0), Vector3(664.0, 200.0, TILED + 5.0), 14.0], [Vector3(566.0, 190.0, BACK + 4.0), Vector3(664.0, 212.0, TILED + 5.0), 26.0],
			[Vector3(1168.0, 176.0, TILED + 5.0), at[0], 46.0], [Vector3(1168.0, 190.0, TILED + 5.0), at[1], 70.0], [Vector3(1168.0, 204.0, TILED + 5.0), at[4], 58.0], [at[3], Vector3(2046.0, 214.0, BACK + 3.0), 16.0], [at[5], Vector3(2046.0, 226.0, BACK + 3.0), 26.0]]:
		p.sag(e[0], e[1], float(e[2]), 0.9)
	st.settle(k._p.size())

# ── 바닥 아래 ────────────────────────────────────────────────

# 길을 자른 앞면. 살림집 쪽은 흙에 헌 관이 묻혀 있고, 시설 쪽은 두꺼운 콘크리트 기초다
func _under() -> void:
	k.zone = "low"
	k.block(Vector3(LEFT, GROUND + 9.0, -40.0), Vector3(2030.0, GROUND + 260.0, EDGE - 5.0), Kit.M.GRAVEL, {"tint": Color(0.066, 0.055, 0.045), "b": Vector4(0.10, 7.4, 0.6, 0.0), "seed": 25, "takes": true})
	k.block(Vector3(2030.0, GROUND + 9.0, -40.0), Vector3(RIGHT, GROUND + 260.0, EDGE - 3.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(180.0, 96.0, 0.9, 0.7), "seed": 26, "r": 1.0, "takes": true})
	var d: RandomNumberGenerator = dice(61)
	var was: int = k._p.size()
	k.card(EDGE)
	for i in 34:      # 흙에 박힌 돌과 벽돌 조각
		var x: float = -120.0 + 62.0 * float(i) + d.randf_range(-24.0, 24.0)
		if x > 1990.0:
			break
		var y: float = GROUND + d.randf_range(24.0, 180.0)
		var r: float = d.randf_range(3.0, 8.5)
		k.put(Kit.S.ROCK if i % 4 > 0 else Kit.S.BOX, Vector3(x, y, EDGE - 6.0), Vector3(r * 1.3, r * 0.8, 4.0), Kit.M.CONCRETE if i % 4 > 0 else Kit.M.PLAIN, {"rot": Vector3(0.0, 0.0, d.randf_range(-24.0, 24.0)), "tint": Color(0.060, 0.056, 0.050) if i % 4 > 0 else Color(0.070, 0.040, 0.030), "b": Vector4(0.0, 0.0, 0.8, 0.8), "r": 0.8})
	# 골목을 따라 묻힌 수도관. 이음쇠의 간격이 고르지 않고, 한 군데는 물이 새서 흙이 젖었다
	var iron: Dictionary = {"tint": Color(0.080, 0.064, 0.052), "wear": 0.75, "b": Vector4(0.6, 0.0, 0.0, 0.6)}
	k.bar(Kit.S.CYL, Vector3(LEFT, 672.0, EDGE - 8.0), Vector3(1744.0, 672.0, EDGE - 8.0), 10.0, 10.0, Kit.M.RUST, iron)
	k.put(Kit.S.BALL, Vector3(1744.0, 672.0, EDGE - 8.0), Vector3(12.0, 12.0, 12.0), Kit.M.RUST, iron)
	k.bar(Kit.S.CYL, Vector3(1744.0, 672.0, EDGE - 8.0), Vector3(1744.0, 900.0, EDGE - 8.0), 10.0, 10.0, Kit.M.RUST, iron)
	for x in [-60.0, 148.0, 330.0, 566.0, 742.0, 988.0, 1190.0, 1372.0, 1610.0]:
		k.bar(Kit.S.CYL, Vector3(float(x) - 9.0, 672.0, EDGE - 8.0), Vector3(float(x) + 9.0, 672.0, EDGE - 8.0), 13.0, 13.0, Kit.M.RUST, iron)
	k.bar(Kit.S.CYL, Vector3(LEFT, 634.0, EDGE - 7.0), Vector3(2034.0, 634.0, EDGE - 7.0), 3.2, 3.2, Kit.M.PAINT, {"tint": Color(0.050, 0.052, 0.050), "wear": 0.7})
	for x in [96.0, 520.0, 1080.0, 1466.0, 1900.0]:
		k.bar(Kit.S.CYL, Vector3(float(x) - 4.0, 634.0, EDGE - 7.0), Vector3(float(x) + 4.0, 634.0, EDGE - 7.0), 4.4, 4.4, Kit.M.PAINT, {"tint": Color(0.044, 0.046, 0.044), "wear": 0.7})
	k.mark(Kit.K.DAMP, Vector3(994.0, 730.0, EDGE - 5.0), Vector2(46.0, 70.0), Kit.F.WALL, Color.BLACK, 0.9)
	k.uncard()
	k.zone = "near"
	st.settle(was)

func _marks() -> void:
	# 물이 흐른 자리와 이끼
	for e in [[472.0, 540.0, 14.0, 58.0], [130.0, 556.0, 12.0, 42.0], [336.0, 452.0, 10.0, 40.0], [412.0, 342.0, 10.0, 32.0]]:
		k.mark(Kit.K.WET, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 0.8, Vector4(5.0, 0.6, 0.0, 0.0))
	for e in [[846.0, 560.0, 26.0, 40.0], [1148.0, 540.0, 14.0, 58.0], [700.0, 292.0, 10.0, 36.0], [1080.0, 360.0, 10.0, 26.0]]:
		k.mark(Kit.K.WET, Vector3(float(e[0]), float(e[1]), TILED), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 0.8, Vector4(5.0, 0.6, 0.0, 0.0))
	k.mark(Kit.K.SOOT, Vector3(846.0, 538.0, TILED), Vector2(38.0, 60.0), Kit.F.WALL, Color(0.030, 0.026, 0.020), 0.8)      # 배기관 밑의 기름때
	for e in [[60.0, 590.0, 90.0, 12.0, BACK], [410.0, 588.0, 74.0, 16.0, BACK], [780.0, 588.0, 100.0, 16.0, TILED], [1010.0, 590.0, 60.0, 14.0, TILED], [1420.0, 588.0, 110.0, 18.0, BACK], [1900.0, 584.0, 100.0, 22.0, BACK - 6.0], [2300.0, 562.0, 220.0, 12.0, BACK]]:
		k.mark(Kit.K.MOSS, Vector3(float(e[0]), float(e[1]), float(e[4])), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.046, 0.060, 0.028), 0.8, Vector4(1.0, 0.0, 0.0, 0.0))
	for e in [[2140.0, 60.0, 30.0, 190.0], [2410.0, 330.0, 40.0, 180.0], [2540.0, 240.0, 26.0, 150.0], [2064.0, 300.0, 18.0, 160.0], [2300.0, 372.0, 34.0, 60.0]]:
		k.mark(Kit.K.RUN, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.050, 0.049, 0.046), 0.6, Vector4(6.0, 0.4, 0.0, 0.0))
	for e in [[1520.0, 420.0, 60.0, 40.0], [1350.0, 470.0, 40.0, 60.0], [1740.0, 450.0, 50.0, 30.0]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), float(e[1]), BACK), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color.BLACK, 1.0, Vector4.ZERO, 14.0)
	for e in [[906.0, -122.0, 40.0, 12.0], [856.0, -110.0, 30.0, 14.0], [1500.0, -60.0, 34.0, 12.0]]:
		k.mark(Kit.K.OIL, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.018, 0.018, 0.019), 0.7)
	for e in [[330.0, -70.0, 60.0, 22.0], [1100.0, -64.0, 50.0, 20.0], [1980.0, -80.0, 70.0, 24.0], [2440.0, -84.0, 66.0, 22.0]]:
		k.mark(Kit.K.CRACK, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color.BLACK, 1.0, Vector4.ZERO, 3.0)
	for e in [[760.0, -58.0, 50.0, 20.0], [1620.0, -44.0, 40.0, 16.0], [2230.0, -66.0, 56.0, 22.0]]:
		k.mark(Kit.K.PATCH, Vector3(float(e[0]), GROUND, float(e[1])), Vector2(float(e[2]), float(e[3])), Kit.F.TOP, Color(0.048, 0.048, 0.050), 0.8)

# ── 빛 ──────────────────────────────────────────────────────

func _lights() -> void:
	st.skylight(-200.0, 5400.0, 400.0, 0.31, {"group": G.SKY})
	st.fill(-200.0, 5400.0, 420.0, 0.22, {"group": G.SKY, "z": 640.0, "col": Color(0.62, 0.78, 1.0)})
	st.fill(-200.0, 5400.0, 640.0, 0.08, {"group": G.LOW, "z": 420.0, "col": Color(0.66, 0.80, 1.0)})
	# 간판이 큰길을 비추는 빛
	k.rect_light(Vector3(SIGN.get_center().x, SIGN.get_center().y, SIGN_Z - 20.0), Vector3(SIGN.size.x * 0.46, 0.0, 0.0), Vector3(0.0, SIGN.size.y * 0.44, 0.0), Vector3(0.0, 0.12, -1.0), LAMP, 5.0, 60.0, 88.0, G.SIGN)
	# 큰길의 가게들이 낸 빛. 두 틈과 왼쪽의 통로로 든다
	k.rect_light(Vector3(1236.0, 452.0, ACROSS + 8.0), Vector3(90.0, 0.0, 0.0), Vector3(0.0, 56.0, 0.0), Vector3(0.0, 0.06, 1.0), LAMP, 9.0, 60.0, 88.0, G.STREET)
	k.rect_light(Vector3(620.0, 480.0, ACROSS + 8.0), Vector3(90.0, 0.0, 0.0), Vector3(0.0, 40.0, 0.0), Vector3(0.0, 0.0, 1.0), LAMP, 8.0, 60.0, 88.0, G.STREET)
	k.rect_light(Vector3(110.0, 530.0, REAR - 160.0), Vector3(60.0, 0.0, 0.0), Vector3(0.0, 40.0, 0.0), Vector3(-0.3, 0.0, 1.0), LAMP, 14.0, 60.0, 88.0, G.PASS)
