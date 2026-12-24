extends RefCounted

# 갤러리의 끝(5막, 파기 탈출의 마지막 방). 산허리를 깎아 낸 대피 갤러리이고, 골짜기 쪽 벽에 난 창 셋이 오른쪽으로 갈수록 넓어지다가 지붕이 끝나며 밤 도시가 통째로 열린다.
# 갤러리에 켜진 등은 들어온 문 위의 비상등 하나다. 창으로 든 달빛이 바닥에 놓이고, 벽과 기둥은 도시를 등진 어두운 윤곽이 된다. 지붕이 끝난 데부터 1막의 남청과 호박이 돌아온다.
# 오른쪽 끝은 위쪽 찻길을 받치는 옹벽이다. 출구의 계단은 그 길로 올라간다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsEscape 의 route_escape_destroy)에서 읽는다. 바닥은 y = 600 이고 갤러리는 x 1600 에서 끝난다.
#     python tools/bake/bake.py shoot escape_destroy_2 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view escape_destroy_2 <그림.jpg> --cam "640,440;1500,440;1900,440;2600,440"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Fall: GDScript = preload("res://tools/bake/parts/Fall.gd")
const Seal: GDScript = preload("res://tools/bake/parts/Seal.gd")

const NAME: String = "escape_destroy_2"
const WIDE: float = 3240.0
const GROUND: float = 600.0
const EDGE: float = 9.0
const X0: float = -260.0
const X1: float = 3640.0
const CEIL: float = 134.0                    # 갤러리 천장의 아랫면
const BACK: float = -300.0                   # 창이 난 벽의 앞면
const OUTER: float = -346.0                  # 그 벽의 바깥면이고 바닥판의 뒤 끝
const COVE: Vector2 = Vector2(226.0, -208.0) # 천장과 벽 사이의 비스듬한 면. 벽에 닿는 높이와 천장에 닿는 깊이
const LEFT: float = 18.0                     # 왼쪽 끝 벽의 안쪽 면
const MOUTH: float = 1600.0                  # 갤러리의 끝
const FRAME: float = 1512.0                  # 끝을 두른 두꺼운 틀의 왼쪽 면
const HEAD: float = 2990.0                   # 출구가 난 옹벽의 왼쪽 면
const DECK: float = 330.0                    # 위쪽 찻길을 받치는 옹벽의 윗면
# 골짜기 쪽으로 난 창. 뒤로 갈수록 넓다
const BAYS: Array[Rect2] = [Rect2(268.0, 246.0, 236.0, 312.0), Rect2(612.0, 246.0, 356.0, 312.0), Rect2(1050.0, 246.0, 462.0, 312.0)]

enum G { MOON = 1, SKY = 2, FILL = 4, LAMP = 8, DOOR = 16, NIGHT = 32 }

const GRASS: Color = Color(0.052, 0.056, 0.030)
const RAIL: Color = Color(0.070, 0.076, 0.082)

var k: RefCounted = null
var p: RefCounted = null
var f: RefCounted = null
var st: RefCounted = null
var s: RefCounted = null
var map: Dictionary = MapData.room("route_escape_destroy", 2)
var placed: Array[String] = []
var floor_: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.LAMP,
		"fog": 0.00048, "fog_g": 0.42, "amb": Vector4(0.0044, 0.0058, 0.0084, 0.030),
		"fog_tint": Vector4(0.95, 0.98, 1.0, 0.0), "fog_room": Vector4(-400.0, 700.0, 0.0, 0.6),
	}

func zones() -> Dictionary:
	return {
		"wall": {"scale": 1.3, "spp": 80},
		"near": {"scale": 1.6, "spp": 80},
		"slope": {"scale": 1.3, "spp": 64, "far": 5000.0},
	}.merged(Night.zones())

func beams() -> Array:
	return [{"name": "lamp", "from": Vector3(2467.0, 338.0, -318.0), "to": Vector3(2467.0, 640.0, -318.0), "wide": 44.0, "fog_lights": G.LAMP, "fog": 0.00026, "behind": -200.0, "floor": 596.0, "soft": [24.0, 40.0, 60.0], "order": [[-200.0, 1.0]]}]

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 13.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func dice(n: int) -> RandomNumberGenerator:
	var d := RandomNumberGenerator.new()
	d.seed = n * 7919 + 53
	return d

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	f = Fall.new(kit)
	st = Street.new(kit)
	s = Night.new(kit, GROUND)
	_view()
	var from: int = k._p.size()
	_ground()
	_gallery()
	_over()
	f.chill(from)
	_verge()
	_road_above()
	_lights()
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.base = floor_
	dev.group = G.DOOR
	placed = dev.place(map, NAME)

# ── 하늘과 도시 ───────────────────────────────────────────────

# 자리는 카메라가 왼쪽 끝(640)에 있을 때의 화면 좌표다. 도시의 밑동은 갤러리의 창턱과 길의 뒤 끝에 가려진다.
func _view() -> void:
	s.sky({"horizon": 424.0, "clouds": 0.62, "seed": 29, "top": Color(0.0022, 0.0044, 0.0086), "low": Color(0.0088, 0.0168, 0.0288), "glow": Color(0.0168, 0.0094, 0.0036), "reach": 84.0})
	s.city(-60.0, 1560.0, 500.0, 74.0, 226.0, 0.93, {"seed": 61, "lit": 0.17, "power": 0.24, "haze": 0.60})
	s.city(-60.0, 1920.0, 548.0, 66.0, 138.0, 0.85, {"seed": 23, "lit": 0.13, "power": 0.30, "big": 1.4, "gap": 0.30, "haze": 0.32})
	_streets()
	s.trees(-60.0, 2140.0, 572.0, 84.0, 0.62, {"seed": 41, "pines": 0.45, "haze": 0.10, "mist": 12.0})
	s.trees(-60.0, 2620.0, 650.0, 146.0, 0.44, {"seed": 73, "pines": 0.30, "haze": 0.02, "mist": 4.0})      # 길 아래 비탈의 숲. 뛰어오르면 길 너머로 내려다보인다

# 도시의 찻길을 따라 켜진 등. 멀어질수록 촘촘하고 작다
func _streets() -> void:
	var d: RandomNumberGenerator = dice(9)
	for e in [[-40.0, 512.0, 760.0, 470.0, 26, 0.86], [700.0, 506.0, 1840.0, 478.0, 30, 0.86], [180.0, 520.0, 1500.0, 508.0, 24, 0.80]]:
		var par: float = float(e[5])
		s._far(par)
		var n: int = int(e[4])
		for i in n:
			var t: float = float(i) / float(n)
			t = t * (1.6 - 0.6 * t)      # 먼 쪽이 촘촘하다
			var x: float = lerpf(float(e[0]), float(e[2]), t)
			var y: float = lerpf(float(e[1]), float(e[3]), t) + sin(t * 5.0 + float(n)) * 5.0
			if d.randf() < 0.9:
				s.spark(x + d.randf_range(-3.0, 3.0), y, s.z_of(par) + 900.0, lerpf(1.7, 1.0, t), lerpf(0.62, 0.36, t))
		s._done()

# ── 바닥 ────────────────────────────────────────────────────

func _ground() -> void:
	k.zone = "near"
	var from: int = k._p.size()
	floor_ = f.road(X0, X1, GROUND, OUTER, EDGE, {"mat": Kit.M.FLOOR, "tint": Color(0.108, 0.109, 0.114), "b": Vector4(170.0, 0.35, 0.0, 0.0), "thick": 20.0, "base": 15.0, "curb": false, "deep": 64.0, "seed": 67})
	for i in range(from, k._p.size()):      # 자갈이 밟는 선 바로 밑에서 눈에 걸리지 않게 어둡게 누른다
		var e: Dictionary = k._p[i]
		if int(e["m"]) == Kit.M.GRAVEL:
			e["tint"] = (e["tint"] as Color) * 0.55
	f.rockface(X0, X1, GROUND + 36.0, 870.0, EDGE - 1.0, {"tone": 0.62, "light": 0.0, "lean": 5.0})      # 길이 얹힌 산의 바위

# ── 갤러리 ──────────────────────────────────────────────────

func _gallery() -> void:
	var c: Dictionary = f.slag(1.0, {"b": Vector4(232.0, 118.0, 0.9, 0.6), "wear": 0.8, "seed": 64})
	k.zone = "wall"
	var m: int = f.wall_with(X0, FRAME + 6.0, COVE.x - 6.0, GROUND, BACK, Kit.M.CONCRETE, c, BAYS, BACK - OUTER)
	for e in BAYS:      # 창의 옆벽과 윗벽, 창턱의 갓돌과 난간 하나
		var r: Rect2 = e
		k.face(m, "r", Vector3(r.position.x - 12.0, r.position.y, OUTER), Vector3(r.position.x, r.end.y, BACK))
		k.face(m, "l", Vector3(r.end.x, r.position.y, OUTER), Vector3(r.end.x + 12.0, r.end.y, BACK))
		k.face(m, "b", Vector3(r.position.x, r.position.y - 12.0, OUTER), Vector3(r.end.x, r.position.y, BACK))
		k.solid(Vector3(r.position.x + 0.5, r.end.y - 9.0, OUTER - 5.0), Vector3(r.end.x - 0.5, r.end.y + 1.0, BACK + 3.0), Kit.M.CONCRETE, f.slag(1.35, {"wear": 0.8, "seed": 82}), {"sides": "t"})
		k.card(BACK - 14.0)
		k.bar(Kit.S.CYL, Vector3(r.position.x - 1.0, r.end.y - 34.0, BACK - 18.0), Vector3(r.end.x + 1.0, r.end.y - 34.0, BACK - 18.0), 2.0, 2.0, Kit.M.PAINT, f.hull(1.6))
		k.uncard()
	# 천장과 벽 사이의 비스듬한 면
	var turn := Vector3(rad_to_deg(atan2(COVE.x - CEIL, BACK - COVE.y)), 0.0, 0.0)
	var n := Vector3(0.0, COVE.y - BACK, COVE.x - CEIL).normalized()
	var long_: float = Vector2(COVE.x - CEIL, BACK - COVE.y).length()
	k.slope(X0, FRAME + 6.0, [[CEIL, COVE.y], [COVE.x, BACK]])
	k.put(Kit.S.BOX, Vector3((X0 + FRAME + 6.0) * 0.5, (CEIL + COVE.x) * 0.5, (COVE.y + BACK) * 0.5) - n * 9.0, Vector3((FRAME + 6.0 - X0) * 0.5, long_ * 0.5 + 10.0, 9.0), Kit.M.CONCRETE, f.slag(0.92, {"rot": turn, "b": Vector4(232.0, 0.0, 0.8, 0.5), "wear": 0.8, "seed": 65, "r": 0.4}))
	k.unfold()
	k.zone = "near"
	# 지붕과 그 위의 산. 갤러리의 끝에서 곧게 잘린 면이 바깥에서 보인다
	k.mass(Vector3(X0, -520.0, OUTER), Vector3(MOUTH, CEIL, EDGE - 3.0), {"sides": "br", "hollow": true})
	k.block(Vector3(X0, 60.0, OUTER), Vector3(MOUTH, CEIL, EDGE - 4.0), Kit.M.CONCRETE, f.slag(0.52, {"b": Vector4(0.0, 0.0, 1.0, 0.8), "wear": 0.9, "seed": 62}))
	k.block(Vector3(X0, -520.0, OUTER), Vector3(MOUTH, 60.0, EDGE - 6.0), Kit.M.CONCRETE, f.slag(0.30, {"b": Vector4(0.0, 0.0, 1.0, 0.9), "wear": 0.9, "seed": 63}))
	k.close()
	k.card(EDGE - 1.0)
	p.beam(Vector3(X0, CEIL - 9.0, EDGE - 5.0), Vector3(MOUTH - 1.0, CEIL - 9.0, EDGE - 5.0), 9.0, 5.0, f.HULL * 1.5, 0.6, 90.0, 1.4, 1.8)
	k.uncard()
	# 끝을 두른 틀
	var t: Dictionary = f.slag(1.25, {"b": Vector4(0.0, 150.0, 0.9, 0.6), "wear": 0.8, "seed": 68})
	k.solid(Vector3(FRAME, CEIL - 2.0, OUTER - 14.0), Vector3(MOUTH, CEIL + 44.0, EDGE - 2.0), Kit.M.CONCRETE, t, {"sides": "blr"})
	k.solid(Vector3(FRAME, CEIL + 44.0, OUTER - 14.0), Vector3(MOUTH, GROUND, BACK + 36.0), Kit.M.CONCRETE, t, {"sides": "lr"})
	# 왼쪽 끝. 산 속으로 난 계단에서 올라온 문이다
	k.solid(Vector3(X0, CEIL - 2.0, OUTER), Vector3(LEFT, GROUND, EDGE - 1.0), Kit.M.CONCRETE, f.slag(0.8, {"b": Vector4(150.0, 118.0, 0.9, 0.6), "wear": 0.8, "seed": 63}), {"sides": "r"})
	Seal.new(k).steel_door(112.0, GROUND, BACK, 32.0, 126.0, f.HULL * 1.0)
	# 문 위의 갓등. 벽에서 짧게 나온 대에 매달았다. 갤러리에 켜진 등은 이것 하나다. 팔을 길게 내밀면 비켜섰을 때 갓이 벽에서 떨어져 보인다
	k.card(BACK + 15.0)
	k.block(Vector3(105.0, GROUND - 166.0, BACK), Vector3(119.0, GROUND - 153.0, BACK + 2.4), Kit.M.PAINT, f.hull(1.5, {"r": 1.6}))
	k.bar(Kit.S.CYL, Vector3(112.0, GROUND - 160.0, BACK), Vector3(112.0, GROUND - 160.0, BACK + 15.0), 1.7, 1.7, Kit.M.PAINT, f.hull(1.5))
	st.shade_lamp(Vector3(112.0, GROUND - 140.0, BACK + 15.0), 13.0, 520.0, 13.0, {"group": G.NIGHT, "col": f.CORE, "glass": Color(0.93, 0.95, 1.0), "shine": 9.0, "tint": f.HULL * 1.5})
	k.uncard()

func _over() -> void:
	k.zone = "near"
	f.hung_tray(Vector2(LEFT + 6.0, 184.0), Vector2(FRAME - 2.0, 184.0), -196.0, [[150.0, CEIL], [430.0, CEIL], [770.0, CEIL], [1010.0, CEIL], [1360.0, CEIL]], 0.0)
	for x in [214.0, 560.0, 1180.0]:      # 꺼진 등
		f.tube_lamp(float(x), CEIL, -110.0, 52.0, 0.0, G.LAMP)

# ── 바깥 ────────────────────────────────────────────────────

func _verge() -> void:
	k.zone = "near"
	# 길 뒤의 난간. 기둥 사이가 고르지 않다
	var d: RandomNumberGenerator = dice(3)
	k.card(-286.0)
	for y in [GROUND - 35.0, GROUND - 18.0]:
		p.pipe(Vector3(MOUTH - 4.0, float(y), -288.0), Vector3(HEAD + 4.0, float(y), -288.0), 1.9, RAIL)
	var x: float = MOUTH + 26.0
	while x < HEAD:
		k.block(Vector3(x - 2.2, GROUND - 36.0, -291.0), Vector3(x + 2.2, GROUND, -286.6), Kit.M.PAINT, {"tint": RAIL * 0.9, "wear": 0.5, "r": 0.5, "b": Vector4(0.7, 0.0, 0.0, 0.3)})
		x += d.randf_range(104.0, 188.0)
	k.uncard()
	_grass(MOUTH + 6.0, HEAD + 40.0, GROUND + 0.6, -304.0, 17.0, 2.4, 21)
	_grass(MOUTH + 6.0, HEAD + 40.0, GROUND + 0.6, -326.0, 24.0, 1.2, 22)
	# 비탈에서 길 높이까지 자란 덤불
	k.zone = "slope"
	for e in [[1700.0, -520.0, 86.0, 612.0], [1806.0, -560.0, 64.0, 640.0], [2196.0, -540.0, 74.0, 634.0], [2700.0, -520.0, 92.0, 618.0], [2816.0, -590.0, 70.0, 632.0], [2900.0, -540.0, 60.0, 640.0]]:
		k.card(float(e[1]) + 40.0)
		for i in 5:
			var a: float = d.randf() * TAU
			var r: float = float(e[2]) * d.randf_range(0.42, 0.66)
			k.put(Kit.S.BUSH, Vector3(float(e[0]) + cos(a) * float(e[2]) * 0.62, float(e[3]) + sin(a) * float(e[2]) * 0.24, float(e[1]) + d.randf_range(-20.0, 20.0)), Vector3(r * 1.2, r, r), Kit.M.LEAF, {"tint": Color(0.030, 0.038, 0.024) * d.randf_range(0.8, 1.3), "a": Vector4(r * 0.30, r * 0.22, 0.2, 0.0)})
		k.uncard()

func _grass(x0: float, x1: float, y: float, z: float, high: float, thin: float, n: int) -> void:
	var d: RandomNumberGenerator = dice(400 + n)
	var x: float = x0
	k.card(z)
	while x < x1:
		var w: float = d.randf_range(18.0, 74.0)
		var h: float = high * d.randf_range(0.45, 1.15)
		k.put(Kit.S.BLADES, Vector3(x + w * 0.5, y - h * 0.5, z), Vector3(w * 0.5, h * 0.5, 4.0), Kit.M.LEAF, {"tint": GRASS * d.randf_range(0.7, 1.2), "a": Vector4(d.randf_range(3.2, 5.4), 0.8 - z * 0.0004, d.randf_range(2.0, 8.0), 0.65)})
		x += w * d.randf_range(0.75, 1.0) + d.randf_range(0.0, 30.0) * thin
	k.uncard()

# 오른쪽 끝의 옹벽과 그 위를 지나는 찻길. 출구의 계단은 이 옹벽 안을 돌아 길로 올라간다
func _road_above() -> void:
	const Z: float = -16.0
	var door: float = (map["goal_pos"] as Vector2).x
	var c: Dictionary = f.slag(1.2, {"b": Vector4(190.0, 92.0, 0.9, 0.6), "wear": 0.8, "seed": 84})
	k.zone = "near"
	k.mass(Vector3(HEAD, DECK, OUTER), Vector3(X1, GROUND, Z), {"sides": "l", "hollow": true})
	k.block(Vector3(HEAD, DECK, OUTER), Vector3(door - 34.0, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door + 34.0, DECK, OUTER), Vector3(X1, GROUND, Z), Kit.M.CONCRETE, c)
	k.block(Vector3(door - 34.0, DECK, OUTER), Vector3(door + 34.0, GROUND - 162.0, Z), Kit.M.CONCRETE, c)
	k.close()
	k.solid(Vector3(HEAD - 20.0, DECK - 26.0, OUTER - 20.0), Vector3(X1, DECK + 2.0, Z + 11.0), Kit.M.CONCRETE, f.slag(1.05, {"b": Vector4(0.0, 0.0, 0.8, 0.6), "wear": 0.8, "seed": 85}), {"sides": "tbl"})
	k.card(Z + 6.0)
	for y in [DECK - 60.0, DECK - 44.0]:
		p.pipe(Vector3(HEAD - 12.0, float(y), Z + 2.0), Vector3(X1, float(y), Z + 2.0), 1.9, RAIL)
	for x in [HEAD - 10.0, HEAD + 118.0, HEAD + 214.0, HEAD + 372.0, HEAD + 500.0]:
		k.block(Vector3(float(x) - 2.2, DECK - 61.0, Z - 0.6), Vector3(float(x) + 2.2, DECK - 25.0, Z + 3.8), Kit.M.PAINT, {"tint": RAIL * 0.9, "wear": 0.5, "r": 0.5, "b": Vector4(0.7, 0.0, 0.0, 0.3)})
	k.uncard()
	k.put(Kit.S.RAILING, Vector3(HEAD - 12.0, DECK - 44.0, (OUTER + Z) * 0.5 + 1.0), Vector3((Z - OUTER) * 0.5, 18.0, 1.6), Kit.M.PLAIN, {"rot": Vector3(0.0, 90.0, 0.0), "tint": RAIL, "takes": false, "a": Vector4(82.0, 1.7, 1.0, 0.0)})
	st.lamp_post(3236.0, DECK - 26.0, -300.0, -1.0, {"h": 196.0, "arm": 56.0, "power": 7000.0, "group": G.LAMP})
	st.lamp_post(2392.0, GROUND, -318.0, 1.0, {"h": 262.0, "arm": 66.0, "power": 7400.0, "group": G.LAMP})

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	k.zone = "near"
	s.moonlight(Vector3(1700.0, 600.0, -140.0), Vector3(0.44, -0.95, -0.85), 4.4, G.MOON)
	f.skylight(1720.0, 3560.0, 240.0, 0.16, {"group": G.SKY})
	f.fill(-160.0, X1 - 100.0, 60.0, 0.44, {"group": G.FILL})
