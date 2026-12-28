class_name MapRooms
extends RefCounted

# 경로 지도에 들어가는 작은 방 그림. 방마다 실제 맵에서 가장 먼저 눈에 드는 물건 한두 가지만 그린다.
# 원점은 방의 왼쪽 위, 바닥은 h. 색은 막마다 두 가지(공기와 등)만 쓴다(art_direction.md 1.4절).
#
#   var r := MapRooms.new(painter, rng)
#   r.draw("route_subway", 300.0, 100.0)
#
# 불이 꺼진 방(맵 자료에 "night" 가 있는 방)은 등을 켜지 않고, 들어가서 보는 것과 같이 VEIL 이 그어 준 선만 밝게 남긴다. 바닥의 선은 저절로 그어지고,
# 물건의 윤곽은 그 방을 그리는 함수가 _edge 로 적는다.

# 고르는 곳이 아니라 막과 막을 잇는 자리들. 타고 온 열차는 RouteMapArt 가 따로 그려서 움직인다.
const YARD: String = "yard"              # 막 1의 지하철역에서 온 열차가 서는 하역장. 막 2가 시작되는 자리이다
const DOCK: String = "platform"          # 막 2의 끝에 있는 지하 승강장(route_dock). 화물 승강기가 여기까지 내려온다
const HALT: String = "halt"              # 그 승강장에서 온 열차가 서는 곳. 막 3이 시작되는 자리이다
const SIDING: String = "siding"          # 저장고 밑의 굴을 지나온 열차가 서는 갱도의 끝. 막 4가 시작되는 자리이다
const BETWEEN: Array = [YARD, DOCK, HALT, SIDING]

# 방의 자리. [구역, x, y, 폭, 높이]. 구역은 0 외곽, 1 시설 안, 2 저장고, 3 지하 깊은 곳이다.
const PLACES: Dictionary = {
	"route_rooftops": [0, 30.0, 4.0, 236.0, 100.0],
	"route_demolition_zone": [0, 300.0, 4.0, 236.0, 100.0],
	"route_watchtower": [0, 576.0, 4.0, 172.0, 234.0],
	"route_back_alley": [0, 30.0, 138.0, 236.0, 100.0],
	"route_perimeter": [0, 300.0, 138.0, 244.0, 100.0],
	"route_parking_lot": [0, 30.0, 276.0, 246.0, 100.0],
	"route_pump_station": [0, 318.0, 276.0, 226.0, 100.0],
	"route_sewers": [0, 30.0, 412.0, 330.0, 100.0],
	"route_subway": [0, 400.0, 412.0, 330.0, 100.0],
	"route_cooling": [1, 30.0, 4.0, 270.0, 100.0],
	"route_ward": [1, 330.0, 4.0, 230.0, 100.0],
	"route_testing_grounds": [1, 590.0, 4.0, 244.0, 100.0],
	"route_checkpoint": [1, 30.0, 138.0, 226.0, 100.0],
	"route_warehouse": [1, 286.0, 138.0, 310.0, 100.0],
	"route_condenser": [1, 626.0, 138.0, 208.0, 100.0],
	"route_gauntlet": [1, 30.0, 276.0, 380.0, 100.0],
	"route_substation": [1, 440.0, 276.0, 250.0, 100.0],
	"route_blackout": [1, 200.0, 412.0, 430.0, 100.0],
	YARD: [1, 30.0, 412.0, 140.0, 100.0],
	DOCK: [1, 704.0, 412.0, 130.0, 100.0],
	HALT: [2, 30.0, 412.0, 140.0, 100.0],
	"route_datacenter": [2, 60.0, 30.0, 300.0, 108.0],
	"route_server_hall": [2, 60.0, 196.0, 300.0, 108.0],
	"route_control_corridor": [2, 500.0, 30.0, 300.0, 108.0],
	"route_hidden": [2, 500.0, 196.0, 300.0, 108.0],
	"route_lab": [2, 210.0, 366.0, 440.0, 140.0],
	SIDING: [3, 30.0, 412.0, 100.0, 100.0],
	"route_freight_lift": [3, 30.0, 4.0, 150.0, 372.0],
	"route_scanner_sweep": [3, 216.0, 4.0, 300.0, 100.0],
	"route_relay_station": [3, 550.0, 4.0, 284.0, 100.0],
	"route_car_cover": [3, 216.0, 138.0, 320.0, 100.0],
	"route_collapse": [3, 570.0, 138.0, 264.0, 100.0],
	"route_holdout": [3, 216.0, 276.0, 270.0, 100.0],
	"route_core_defense": [3, 520.0, 276.0, 314.0, 100.0],
	"route_core_recovery": [3, 150.0, 412.0, 300.0, 100.0],
	"route_escape": [3, 500.0, 412.0, 334.0, 100.0],
	"route_escape_extract": [3, 500.0, 412.0, 334.0, 100.0],
	"route_escape_destroy": [3, 500.0, 412.0, 334.0, 100.0],
	"route_escape_conceal": [3, 500.0, 412.0, 334.0, 100.0],
	"route_escape_leave": [3, 500.0, 412.0, 334.0, 100.0],
}

# 스토리 모드는 한 단계에 두 구역의 방을 함께 내놓는다. 다른 구역에서 온 방은 여기 적힌 방의 자리를 빌린다.
const GUEST_SEAT: Dictionary = {0: "route_subway", 1: "route_blackout", 2: "route_hidden", 3: "route_holdout"}

const OPEN_AIR: Array = ["route_rooftops", "route_demolition_zone", "route_watchtower", "route_back_alley", "route_perimeter"]
# 구역마다 [벽 위, 벽 아래, 쇠, 빛]
const TONES: Array = [
	[Color(0.080, 0.108, 0.138), Color(0.050, 0.068, 0.090), Color(0.140, 0.180, 0.225), Color(1.0, 0.72, 0.40)],
	[Color(0.092, 0.120, 0.108), Color(0.056, 0.076, 0.068), Color(0.170, 0.205, 0.192), Color(0.86, 0.94, 0.87)],
	[Color(0.080, 0.102, 0.158), Color(0.044, 0.058, 0.096), Color(0.155, 0.185, 0.255), Color(0.81, 0.85, 0.96)],
	[Color(0.106, 0.110, 0.118), Color(0.060, 0.062, 0.068), Color(0.180, 0.186, 0.196), Color(0.95, 0.94, 0.90)],
]
const FLOOR: float = 7.0
const UNLIT: Color = Color(0.008, 0.013, 0.020, 0.66)
const VEIL_LINE: Color = Color(0.42, 0.86, 1.0, 0.62)

var p: MeshPainter
var rng: RandomNumberGenerator
var w: float = 0.0
var h: float = 0.0
var f: float = 0.0                      # 바닥 윗선
var hi: Color
var lo: Color
var met: Color
var lamp: Color
var dark: bool = false                  # 불이 꺼진 방인가
var falls: Array = []                   # 불이 꺼진 방에 바깥에서 떨어지는 빛 [천장에서의 x, 바닥에서의 x, 폭]
var edges: Array[PackedVector2Array] = []   # 불이 꺼진 방에서 VEIL 이 따라 그을 윤곽
var alight: Array[Callable] = []        # 불이 꺼진 방에서도 켜져 있는 것. 어둠을 덮은 다음에 그린다

func _init(painter: MeshPainter, r: RandomNumberGenerator) -> void:
	p = painter
	rng = r

static func rect_of(id: String) -> Rect2:
	var e: Array = PLACES.get(id, [])
	return Rect2(float(e[1]), float(e[2]), float(e[3]), float(e[4])) if e.size() == 5 else Rect2()

static func zone_of(id: String) -> int:
	var e: Array = PLACES.get(id, [])
	return int(e[0]) if e.size() == 5 else 0

# look 은 벽과 등의 색을 빌릴 구역. 다른 구역에 끼어든 방은 그 구역의 색을 따른다.
func draw(id: String, at: Vector2, ww: float, hh: float, look: int = -1) -> void:
	tone(look if look >= 0 else zone_of(id))
	w = ww
	h = hh
	f = h - FLOOR
	dark = not id in BETWEEN and MapData.is_dark(id)
	p.push(at)
	if not id in OPEN_AIR:
		_shell()
	var fn: String = "_" + id.trim_prefix("route_")
	if fn.begins_with("_escape"):
		_escape_way(id)
	elif has_method(fn):
		call(fn)
	if not id in OPEN_AIR:
		_slab()
	if dark:
		_veil_lines()
	p.pop()

# 벽과 쇠와 빛의 색을 구역에 맞춘다. 방이 아니라 열차만 그릴 때에도 먼저 부른다.
func tone(zone: int) -> void:
	var t: Array = TONES[zone]
	hi = t[0]
	lo = t[1]
	met = t[2]
	lamp = t[3]
	h = 100.0
	f = h - FLOOR

# ── 공통 ──────────────────────────────────────────────────

func _shell() -> void:
	var c: Color = met.darkened(0.30)
	p.rect(-5.0, -5.0, w + 10.0, 5.0, c.lightened(0.06))
	p.rect(-5.0, 0.0, 5.0, h + 5.0, c.darkened(0.12))
	p.rect(w, 0.0, 5.0, h + 5.0, c.darkened(0.12))
	p.rect_v(0.0, 0.0, w, h, hi, lo)
	p.rect_v(0.0, 0.0, w, 14.0, Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.0))

func _slab(col: Color = Color(0, 0, 0, 0)) -> void:
	var c: Color = met if col.a == 0.0 else col
	p.rect_v(0.0, f, w, FLOOR, c.lightened(0.06), c.darkened(0.40))
	p.rect(0.0, f, w, 1.4, c.lightened(0.30))

# 갓등 하나와 그 아래 빛 웅덩이
func _bulb(x: float, y: float, power: float = 1.0, spread: float = 130.0) -> void:
	p.rect(x - 0.6, 0.0, 1.2, y, met.darkened(0.5))
	p.poly(PackedVector2Array([Vector2(x - 3.0, y - 3.0), Vector2(x + 3.0, y - 3.0), Vector2(x + 9.0, y + 3.0), Vector2(x - 9.0, y + 3.0)]), met.lightened(0.10), 0.8)
	if dark:
		return
	p.begin_light()
	p.glow(Vector2(x, y + 3.5), 8.0, 3.0, _a(lamp.lerp(Color.WHITE, 0.6), 0.95), 1.2)
	p.glow(Vector2(x, y + 5.0), 40.0, 26.0, _a(lamp, 0.42 * power))
	p.shaft(Vector2(x, y + 3.0), PI * 0.5, f - y - 2.0, 16.0, spread, _a(lamp, 0.32 * power), 1.5, 0.9)
	p.glow(Vector2(x, f + 1.0), spread * 0.60, 9.0, _a(lamp, 0.42 * power))
	p.end_light()

# 길쭉한 등
func _tube(x: float, y: float, n: float, power: float = 1.0) -> void:
	p.rect(x - 2.0, y - 2.5, n + 4.0, 3.0, met.darkened(0.2))
	if dark:
		return
	p.begin_light()
	p.rect(x, y + 0.5, n, 2.0, _a(lamp.lerp(Color.WHITE, 0.4), 0.9 * minf(1.0, power + 0.2)))
	p.glow(Vector2(x + n * 0.5, y + 4.0), n * 0.9, 26.0, _a(lamp, 0.34 * power))
	p.shaft(Vector2(x + n * 0.5, y + 2.0), PI * 0.5, f - y - 2.0, n, n * 2.4, _a(lamp, 0.20 * power), 1.4, 0.8)
	p.end_light()

# 불이 꺼진 방에서 VEIL 이 따라 그을 윤곽. 물건을 그린 자리(at)와 크기(s)를 그대로 준다. wide 를 주면 그 폭으로 좌우를 뒤집는다.
func _edge(at: Vector2, s: float, pts: PackedVector2Array, wide: float = 0.0) -> void:
	var way := Vector2(s, s) if wide == 0.0 else Vector2(-s, s)
	edges.append(Transform2D(0.0, way, 0.0, at + Vector2(wide * s, 0.0)) * pts)

func _veil_lines() -> void:
	p.rect(0.0, 0.0, w, h, UNLIT)
	for g in alight:
		g.call()
	p.begin_light()
	p.rect(0.0, f - 0.4, w, 1.6, VEIL_LINE)
	for e in edges:
		p.path(e, 1.3, VEIL_LINE)
	for e in falls:
		var top := Vector2(float(e[0]), -2.0)
		var low := Vector2(float(e[1]), f)
		p.shaft(top, (low - top).angle(), top.distance_to(low) + 3.0, float(e[2]), float(e[2]) * 1.25, _a(lamp, 0.58), 0.8, 0.30)
		p.glow(low, float(e[2]) * 0.95, 4.5, _a(lamp, 0.85), 1.4)
	p.end_light()

func _a(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

# 실제 크기로 만든 소품을 줄여 놓는다. (x, 바닥에서의 높이)에 원점을 둔다.
func _put(x: float, y: float, s: float, body: Callable) -> void:
	p.push(Vector2(x, y), Vector2(s, s))
	body.call()
	p.pop()

func _box(x: float, bw: float, bh: float, c: Color, base: float = -1.0) -> void:
	var b: float = f if base < 0.0 else base
	p.rect_v(x, b - bh, bw, bh, c.lightened(0.05), c.darkened(0.25))
	p.rect(x, b - bh, bw, 1.2, c.lightened(0.18))

# ── 외곽 ──────────────────────────────────────────────────

func _back_alley() -> void:
	p.rect_v(0.0, 0.0, w, f, hi, lo)
	BackdropProps.brick_patch(p, 8.0, 10.0, 5, 5, hi.lightened(0.05), rng)
	BackdropProps.brick_patch(p, 176.0, 34.0, 4, 6, hi.lightened(0.05), rng)
	_put(92.0, f, 0.42, func() -> void: BackdropProps.door_steel(p, 0.0, 0.0, 76.0, 132.0, met))
	p.rect_v(150.0, 14.0, 2.5, f - 14.0, met, met.darkened(0.4))
	p.rect_v(196.0, 26.0, 26.0, 20.0, lo.darkened(0.45), lo.darkened(0.25))
	_put(18.0, f, 0.42, func() -> void: BackdropProps.container(p, 0.0, 0.0, 112.0, 62.0, met.darkened(0.12)))
	_put(140.0, f, 0.42, func() -> void: BackdropProps.street_lamp(p, 0.0, 0.0, 204.0, -1.0, lamp, met, 1.0))
	_slab()
	BackdropProps.wet_glint(p, 122.0, f + 1.0, 80.0, lamp, 0.7)

func _rooftops() -> void:
	_box(16.0, 46.0, 30.0, met)
	p.rect(20.0, f - 22.0, 38.0, 1.2, met.darkened(0.5))
	p.rect(20.0, f - 16.0, 38.0, 1.2, met.darkened(0.5))
	_box(92.0, 46.0, 50.0, hi.lightened(0.04))
	_put(102.0, f, 0.40, func() -> void: BackdropProps.door_steel(p, 0.0, 0.0, 62.0, 100.0, met))
	for x in [168.0, 206.0]:
		p.rect(float(x), f - 32.0, 2.5, 32.0, met.darkened(0.1))
	BackdropProps.tube_v(p, 188.5, f - 68.0, 38.0, 24.0, met)
	p.poly_v(PackedVector2Array([Vector2(162.0, f - 68.0), Vector2(215.0, f - 68.0), Vector2(188.5, f - 82.0)]), f - 82.0, met.lightened(0.16), f - 68.0, met, 0.8)
	p.rect(76.0, 14.0, 1.6, f - 14.0, met.darkened(0.1))
	p.rect(68.0, 26.0, 18.0, 1.4, met.darkened(0.1))
	p.begin_light()
	p.glow(Vector2(115.0, f - 44.0), 6.0, 3.0, _a(lamp.lerp(Color.WHITE, 0.5), 0.95), 1.2)
	p.glow(Vector2(115.0, f - 38.0), 44.0, 30.0, _a(lamp, 0.55))
	p.glow(Vector2(115.0, f), 64.0, 8.0, _a(lamp, 0.42))
	p.end_light()
	_slab()

func _demolition_zone() -> void:
	p.poly_v(PackedVector2Array([Vector2(0, f), Vector2(0, 16), Vector2(22, 22), Vector2(30, 40), Vector2(58, 36), Vector2(66, 58), Vector2(88, 60), Vector2(94, f)]), 10.0, hi.lightened(0.04), f, lo, 0.8)
	p.poly_v(PackedVector2Array([Vector2(156, f), Vector2(162, 40), Vector2(184, 44), Vector2(192, 14), Vector2(w, 8), Vector2(w, f)]), 8.0, hi.lightened(0.04), f, lo, 0.8)
	for e in [[22.0, 22.0, 10.0, -9.0], [58.0, 36.0, 9.0, -11.0], [88.0, 60.0, 12.0, -5.0], [184.0, 44.0, -10.0, -10.0], [192.0, 14.0, -11.0, -4.0]]:
		p.line(Vector2(float(e[0]), float(e[1])), Vector2(float(e[0]) + float(e[2]), float(e[1]) + float(e[3])), 1.1, met.lightened(0.08))
	p.rect_v(202.0, 28.0, 20.0, 22.0, lo.darkened(0.5), lo.darkened(0.3))
	p.rect_v(12.0, 50.0, 18.0, 24.0, lo.darkened(0.5), lo.darkened(0.3))
	_put(96.0, f, 0.40, func() -> void: BackdropProps.rubble(p, 0.0, 0.0, 156.0, 52.0, met, rng))
	p.line(Vector2(118.0, 0.0), Vector2(118.0, 34.0), 1.0, met.darkened(0.2))
	p.poly(PackedVector2Array([Vector2(112, 34), Vector2(124, 34), Vector2(121, 46), Vector2(115, 46)]), met, 0.7)
	p.begin_light()
	p.glow(Vector2(142.0, f - 30.0), 7.0, 5.0, _a(lamp.lerp(Color.WHITE, 0.5), 0.95), 1.2)
	p.shaft(Vector2(142.0, f - 30.0), PI * 1.04, 130.0, 6.0, 80.0, _a(lamp, 0.42), 1.5, 1.2)
	p.glow(Vector2(142.0, f - 28.0), 46.0, 34.0, _a(lamp, 0.34))
	p.end_light()
	p.line(Vector2(142.0, f - 28.0), Vector2(142.0, f), 1.6, met)
	_slab()

func _watchtower() -> void:
	var c: float = w * 0.5
	MachineProps.lattice_tower(p, c, f, 78.0, 46.0, f - 74.0, met, 3.4)
	p.rect_v(c - 34.0, 68.0, 68.0, 6.0, met.lightened(0.14), met.darkened(0.2))
	p.rect_v(c - 27.0, 34.0, 54.0, 34.0, hi.lightened(0.05), lo)
	p.poly_v(PackedVector2Array([Vector2(c - 36.0, 34.0), Vector2(c + 36.0, 34.0), Vector2(c + 20.0, 20.0), Vector2(c - 20.0, 20.0)]), 20.0, met.lightened(0.14), 34.0, met.darkened(0.2), 0.8)
	BackdropProps.ladder(p, c - 5.0, 74.0, f - 74.0, 10.0, met.darkened(0.1))
	p.begin_light()
	p.rect(c - 22.0, 42.0, 44.0, 12.0, _a(lamp, 0.72))
	p.glow(Vector2(c, 48.0), 60.0, 32.0, _a(lamp, 0.42))
	p.shaft(Vector2(c - 30.0, 58.0), PI * 0.80, 190.0, 8.0, 74.0, _a(lamp.lerp(Color.WHITE, 0.4), 0.40), 1.5, 1.1)
	p.glow(Vector2(c - 31.0, 58.0), 9.0, 7.0, _a(lamp.lerp(Color.WHITE, 0.6), 0.95), 1.2)
	p.end_light()
	p.rect(c - 0.8, 42.0, 1.6, 12.0, met.darkened(0.3))
	p.rect(c + 14.0, 42.0, 1.6, 12.0, met.darkened(0.3))
	_slab()

func _perimeter() -> void:
	p.rect_v(0.0, 34.0, 150.0, f - 34.0, hi.lightened(0.02), lo)
	p.rect_v(0.0, 31.0, 154.0, 5.0, met.lightened(0.06), met.darkened(0.2))
	_put(150.0, f, 0.42, func() -> void: BackdropProps.fence(p, 0.0, 0.0, 222.0, 122.0, met.lightened(0.06), 118.0))
	_box(20.0, 38.0, 44.0, met)
	p.rect(16.0, f - 48.0, 46.0, 4.0, met.lightened(0.12))
	p.begin_light()
	p.rect(26.0, f - 36.0, 26.0, 13.0, _a(lamp, 0.70))
	p.glow(Vector2(39.0, f - 30.0), 38.0, 24.0, _a(lamp, 0.36))
	p.end_light()
	_put(114.0, f, 0.42, func() -> void: BackdropProps.street_lamp(p, 0.0, 0.0, 206.0, 1.0, lamp, met, 0.9))
	_slab()
	BackdropProps.wet_glint(p, 128.0, f + 1.0, 70.0, lamp, 0.6)

func _parking_lot() -> void:
	p.rect_v(0.0, 58.0, w, f - 58.0, _a(met, 0.10), _a(met, 0.34))
	for e in [[70.0, 12.0], [182.0, 14.0]]:
		p.rect_h(float(e[0]), 0.0, float(e[1]), f, met.lightened(0.04), met.darkened(0.35))
		BackdropProps.hazard_band(p, float(e[0]), f - 26.0, float(e[1]), 9.0, Color(0.42, 0.33, 0.14), Color(0.06, 0.06, 0.06), 5.0)
	_put(44.0, f, 0.40, func() -> void: MachineProps.vehicle(p, 0.0, 0.0, 0, Color(0.150, 0.175, 0.205), 1.0))
	_put(136.0, f, 0.40, func() -> void: MachineProps.vehicle(p, 0.0, 0.0, 1, Color(0.175, 0.190, 0.205), -1.0))
	_edge(Vector2(44.0, f), 0.40, PackedVector2Array([Vector2(4, 0), Vector2(4, -38), Vector2(14, -45), Vector2(44, -47), Vector2(66, -66), Vector2(122, -67), Vector2(148, -47), Vector2(184, -42), Vector2(193, -32), Vector2(193, 0)]))
	_edge(Vector2(136.0, f), 0.40, PackedVector2Array([Vector2(3, 0), Vector2(3, -94), Vector2(10, -100), Vector2(168, -100), Vector2(204, -56), Vector2(222, -48), Vector2(224, 0)]), 226.0)
	BackdropProps.tube_h(p, 0.0, 12.0, w, 3.2, met.darkened(0.12))
	_bulb(112.0, 24.0, 1.0, 120.0)

func _pump_station() -> void:
	BackdropProps.tube_h(p, 0.0, 18.0, w, 7.0, Color(0.250, 0.155, 0.110))
	BackdropProps.tube_v(p, 176.0, 18.0, f - 18.0, 9.0, met)
	BackdropProps.flange_v(p, 176.0, 44.0, 9.0, met)
	_put(56.0, f, 0.44, func() -> void: MachineProps.pump_motor(p, 0.0, 0.0, 1.0, met.lightened(0.04), Color(0.30, 0.20, 0.12)))
	_put(130.0, f, 0.40, func() -> void: MachineProps.pump_motor(p, 0.0, 0.0, 0.9, met, Color(0.30, 0.20, 0.12)))
	BackdropProps.valve(p, 206.0, 40.0, 9.0, Color(0.34, 0.20, 0.12))
	_bulb(92.0, 32.0, 1.0, 130.0)
	p.rect_v(0.0, f - 5.0, w, 6.0, Color(0.10, 0.15, 0.19, 0.0), Color(0.16, 0.22, 0.27, 0.8))

func _subway() -> void:
	p.poly_v(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, 26), Vector2(w * 0.7, 10), Vector2(w * 0.35, 9), Vector2(0, 28)]), 0.0, lo.darkened(0.5), 28.0, hi.darkened(0.3), 0.8)
	mouth(w, 5.0)
	_rail(92.0, w + 5.0)
	carriage(100.0, w - 18.0)
	p.begin_light()
	p.rect(w - 126.0, 35.0, 30.0, 18.0, _a(lamp, 0.46))
	p.glow(Vector2(w - 111.0, 46.0), 62.0, 34.0, _a(lamp, 0.36))
	p.end_light()
	p.rect_v(0.0, f - 20.0, 92.0, 20.0, met.lightened(0.02), met.darkened(0.35))
	p.rect(0.0, f - 20.0, 92.0, 1.4, met.lightened(0.30))
	_bulb(46.0, 22.0, 0.9, 96.0)

# 열차 한 줄. 앞머리는 오른쪽이다. x0 은 꼬리, x1 은 코끝이고 높이는 방의 바닥에 맞춘다. 창의 자리는 코끝에서 센다(WINDOWS).
const WINDOWS: Array = [[46.0, 24.0], [70.0, 16.0], [108.0, 30.0], [150.0, 30.0], [176.0, 16.0], [214.0, 30.0], [256.0, 30.0], [282.0, 16.0]]

func carriage(x0: float, x1: float) -> void:
	var x: float = x1 - 14.0
	p.rect_v(x0, 26.0, x - x0, 50.0, met.lightened(0.08), met.darkened(0.30))
	p.poly_v(PackedVector2Array([Vector2(x, 26), Vector2(x, 76), Vector2(x + 12, 76), Vector2(x + 14, 46), Vector2(x + 6, 28)]), 26.0, met.lightened(0.10), 76.0, met.darkened(0.28), 0.8)
	p.rect(x0, 60.0, x1 - 4.0 - x0, 3.0, Color(0.42, 0.30, 0.17))
	for e in WINDOWS:
		if x1 - float(e[0]) >= x0 + 4.0:
			p.rect_v(x1 - float(e[0]), 35.0, float(e[1]), 18.0, Color(0.030, 0.042, 0.056), Color(0.060, 0.080, 0.100))
	var k: int = 0
	while x1 - 28.0 - k * 30.0 > x0 + 8.0:
		p.oval(Vector2(x1 - 28.0 - k * 30.0 + (5.0 if k % 2 == 0 else -6.0), 80.0), 6.0, 6.0, met.darkened(0.45))
		k += 1

# 요원이 지붕에 타고 온 화물 열차(CutTrain). 기관차가 앞머리이고 뒤로 컨테이너가 이어진다. 역에 서 있는 객차와는 다른 열차이다.
const LOCO: float = 62.0
const BOX: float = 52.0

func freight(x0: float, x1: float) -> void:
	var nose: float = x1 - LOCO
	p.rect_v(nose, 36.0, LOCO, 40.0, met.lightened(0.20), met.darkened(0.16))
	p.rect_v(nose + 14.0, 30.0, 30.0, 6.0, met.lightened(0.06), met.darkened(0.12))
	for k in 5:
		p.rect(nose + 10.0, 45.0 + k * 4.0, 18.0, 1.8, met.darkened(0.48))
	p.rect_v(x1 - 17.0, 42.0, 11.0, 13.0, Color(0.030, 0.042, 0.056), Color(0.060, 0.080, 0.100))
	p.rect(nose, 73.0, LOCO, 3.4, Color(0.44, 0.34, 0.15))
	var paint: Array = [Color(0.150, 0.215, 0.290), Color(0.150, 0.215, 0.290), Color(0.300, 0.165, 0.125)]
	var x: float = nose - 5.0 - BOX
	var i: int = 0
	while x > x0 - BOX:
		var c: Color = paint[i % paint.size()]
		p.rect_v(x, 36.0, BOX, 38.0, c.lightened(0.10), c.darkened(0.34))
		for k in 9:
			p.rect(x + 4.0 + k * 5.4, 39.0, 1.4, 32.0, c.darkened(0.26))
		x -= BOX + 5.0
		i += 1
	p.rect_v(x0, 76.0, x1 - x0 - 2.0, 5.0, met.darkened(0.30), met.darkened(0.58))
	var w0: float = x1 - 12.0
	while w0 > x0 + 6.0:
		p.oval(Vector2(w0, 82.0), 5.4, 5.4, met.darkened(0.45))
		w0 -= 14.0 if int(x1 - w0) % 3 != 0 else 22.0

# 그 열차의 앞등, 그리고 차대를 따라 이어지는 빛의 줄. 하얗게 그려 두고 부르는 쪽에서 물들인다.
func freight_light(x0: float, x1: float, line: bool) -> void:
	p.begin_light()
	if line:
		p.rect(x0, 77.0, x1 - x0 - 4.0, 2.2, Color(1.0, 1.0, 1.0, 0.95))
		p.rect_v(x0, 70.0, x1 - x0 - 4.0, 7.0, Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.16))
		p.rect_v(x0, 79.2, x1 - x0 - 4.0, 7.0, Color(1.0, 1.0, 1.0, 0.16), Color(1.0, 1.0, 1.0, 0.0))
	else:
		p.glow(Vector2(x1 - 1.0, 62.0), 40.0, 22.0, Color(1.0, 1.0, 1.0, 0.62))
		p.glow(Vector2(x1 - 3.0, 62.0), 9.0, 8.0, Color(1.0, 1.0, 1.0, 0.95))
	p.end_light()

# 벽에 뚫린 굴의 입구. 벽 두께만큼 어둡게 파낸다.
func mouth(x: float, wide: float) -> void:
	p.rect_v(x, 22.0, wide, f - 22.0, Color(0.010, 0.013, 0.018), Color(0.022, 0.027, 0.033))

func _rail(x0: float, x1: float) -> void:
	p.rect_v(x0, 87.0, x1 - x0, f - 87.0, met.darkened(0.62), met.darkened(0.74))
	p.rect(x0, 86.0, x1 - x0, 1.6, met.lightened(0.34))

# 하역장. 왼쪽 벽은 열차가 뚫고 들어온 셔터이고, 오른쪽의 승강장에 배전함이 있다. 맡겼으면 하늘빛이고 끊었으면 꺼져 있다.
func _yard() -> void:
	mouth(-5.0, 5.0)
	p.rect_v(-7.0, 12.0, 16.0, 12.0, met.lightened(0.05), met.darkened(0.30))
	for e in [[0.0, 24.0, 5.0, 34.0], [2.0, 24.0, 9.0, 30.0]]:      # 찢겨서 안으로 휜 셔터의 자락
		p.line(Vector2(float(e[0]), float(e[1])), Vector2(float(e[2]), float(e[3])), 1.6, met.lightened(0.12))
	_rail(-5.0, 82.0)
	p.rect_v(82.0, f - 20.0, w - 82.0, 20.0, met.lightened(0.02), met.darkened(0.35))
	p.rect(82.0, f - 20.0, w - 82.0, 1.4, met.lightened(0.30))
	var how: int = int(GameState.held.get("train", 0))
	var post: float = w - 18.0
	p.rect(post - 1.0, 14.0, 2.0, 24.0, met.darkened(0.10))
	p.rect_v(post - 6.0, 38.0, 12.0, 14.0, met.lightened(0.16), met.darkened(0.10))
	if how == 1:
		p.begin_light()
		p.rect(post - 3.0, 42.0, 6.0, 5.0, Color(0.42, 0.86, 1.0, 0.95))
		p.glow(Vector2(post, 45.0), 26.0, 24.0, Color(0.42, 0.86, 1.0, 0.42))
		p.end_light()
	else:
		p.rect(post - 3.0, 42.0, 6.0, 5.0, Color(0.030, 0.040, 0.050))

# 막 2의 승강장에서 온 열차가 서는 곳. 저장고의 두꺼운 벽을 지나온 굴의 끝이고, 오른쪽 문이 서버실 쪽으로 난다
func _halt() -> void:
	mouth(-5.0, 5.0)
	p.rect_v(-7.0, 10.0, 16.0, 13.0, met.lightened(0.10), met.darkened(0.25))
	p.rect(-7.0, 21.0, 16.0, 2.6, Color(0.44, 0.34, 0.15))      # 올라간 문짝의 끝
	_rail(-5.0, 82.0)
	p.rect_v(82.0, f - 20.0, w - 82.0, 20.0, met.lightened(0.02), met.darkened(0.35))
	p.rect(82.0, f - 20.0, w - 82.0, 1.4, met.lightened(0.30))
	p.rect(w - 31.0, 28.0, 24.0, f - 48.0, met.lightened(0.10))
	p.rect_v(w - 29.0, 30.0, 20.0, f - 50.0, lo.darkened(0.40), lo.darkened(0.15))
	_tube(84.0, 12.0, 24.0, 0.8)

# 암반 속 굴의 끝. 선로가 받침목에 막혀 끝나고, 사다리가 위의 갱도로 올라간다. 저장고를 지나온 열차가 여기에서 멎는다.
func _siding() -> void:
	mouth(-5.0, 5.0)
	p.rect_v(-7.0, 11.0, 14.0, 12.0, met.lightened(0.04), met.darkened(0.32))
	_rail(-5.0, 80.0)
	p.rect_v(76.0, f - 30.0, 5.0, 30.0, met.lightened(0.14), met.darkened(0.30))
	p.rect_v(72.0, f - 27.0, 12.0, 8.0, Color(0.44, 0.34, 0.15), Color(0.26, 0.20, 0.10))      # 선로 끝의 받침목
	for x in [88.0, 95.0]:
		p.rect(float(x), 0.0, 1.6, f, met.lightened(0.08))
	for k in 9:
		p.rect(88.0, 8.0 + k * 10.0, 8.6, 1.4, met.lightened(0.02))
	_tube(30.0, 12.0, 24.0, 0.8)

# 지하 승강장. 왼쪽은 화물 승강기가 내려오는 칸이고, 오른쪽 선로에 다음 막으로 가는 열차가 서 있다. 지나온 다음에는 지도의 구역이 바뀌므로 언제나 꺼져 있다
func _platform() -> void:
	p.rect_v(12.0, 0.0, 44.0, f - 20.0, Color(0.020, 0.026, 0.025), Color(0.034, 0.042, 0.039))
	for x in [10.0, 56.0]:
		p.rect(float(x), 0.0, 2.0, f - 20.0, met)
	for x in [26.0, 41.0]:
		p.rect(float(x), 0.0, 1.4, f - 20.0, met.lightened(0.06))
	mouth(w, 5.0)
	_rail(64.0, w + 5.0)
	p.rect_v(0.0, f - 20.0, 64.0, 20.0, met.lightened(0.02), met.darkened(0.35))
	p.rect(0.0, f - 20.0, 64.0, 1.4, met.lightened(0.30))
	freight(LOCO + 5.0, LOCO * 2.0 + 3.0)

func _sewers() -> void:
	for e in [[64.0, 42.0], [196.0, 50.0], [298.0, 28.0]]:
		var c: Vector2 = Vector2(float(e[0]), f)
		var r: float = float(e[1])
		var arch: PackedVector2Array = PackedVector2Array([c + Vector2(-r, 0.0)])
		var rim: PackedVector2Array = PackedVector2Array([c + Vector2(-r - 5.0, 0.0)])
		for k in 15:
			var a: float = PI + PI * float(k) / 14.0
			arch.append(c + Vector2(cos(a) * r, -18.0 + sin(a) * (r + 6.0)))
			rim.append(c + Vector2(cos(a) * (r + 5.0), -18.0 + sin(a) * (r + 11.0)))
		arch.append(c + Vector2(r, 0.0))
		rim.append(c + Vector2(r + 5.0, 0.0))
		p.poly_v(rim, 0.0, met.lightened(0.05), f, met.darkened(0.3), 0.8)
		p.poly_v(arch, 0.0, lo.darkened(0.62), f, lo.darkened(0.20), 0.8)
	if dark:                 # 창살로 드는 빛은 바깥에서 온다. 방의 불이 꺼져도 그대로 떨어진다
		falls = [[118.0, 150.0, 17.0], [234.0, 264.0, 14.0]]
		for e in [[62.0, 90.0], [140.0, 172.0], [216.0, 244.0], [284.0, 302.0]]:
			_edge(Vector2(float(e[0]), f - 26.0), 1.0, PackedVector2Array([Vector2(0.0, 5.0), Vector2.ZERO, Vector2(float(e[1]) - float(e[0]), 0.0), Vector2(float(e[1]) - float(e[0]), 5.0)]))
	else:
		p.begin_light()
		p.shaft(Vector2(132.0, -2.0), PI * 0.5 + 0.08, f + 4.0, 16.0, 62.0, _a(lamp, 0.48), 1.4, 0.5)
		p.glow(Vector2(128.0, f - 6.0), 78.0, 10.0, _a(lamp, 0.55))
		p.end_light()
	for x in ([112.0, 118.0, 124.0, 228.0, 234.0, 240.0] if dark else [125.0, 131.0, 137.0]):
		p.rect(float(x), -3.0, 2.0, 5.0, met.darkened(0.5))
	p.rect_v(0.0, f - 9.0, w, 10.0, Color(0.10, 0.15, 0.17, 0.92), Color(0.05, 0.08, 0.10, 0.96))
	for k in 6:
		p.rect(rng.randf_range(8.0, w - 60.0), f - 8.0 + k * 1.2, rng.randf_range(18.0, 52.0), 1.0, Color(0.42, 0.40, 0.34, 0.32))

# ── 시설 안 ───────────────────────────────────────────────

func _cooling() -> void:
	_put(74.0, 44.0, 0.42, func() -> void: MachineProps.big_fan(p, Vector2.ZERO, 82.0, met, 0.5))
	_put(168.0, 40.0, 0.42, func() -> void: MachineProps.big_fan(p, Vector2.ZERO, 58.0, met, -0.7))
	BackdropProps.duct_h(p, 200.0, 14.0, w - 200.0, 22.0, met, 42.0)
	BackdropProps.tube_v(p, 226.0, 36.0, f - 36.0, 6.0, met.darkened(0.1))
	_box(196.0, 58.0, 26.0, met.darkened(0.08))
	_tube(104.0, 8.0, 46.0, 0.9)
	p.begin_light()
	p.wisp(Vector2(80.0, f - 6.0), 80.0, 14.0, _a(lamp, 0.26), 0.1)
	p.wisp(Vector2(190.0, f - 4.0), 74.0, 12.0, _a(lamp, 0.20), 0.6)
	p.end_light()

func _ward() -> void:
	BackdropProps.tile_wall(p, 0.0, 30.0, w, f - 30.0, 13.0, 10.0, hi.lightened(0.02), rng, 0.04)
	p.rect_v(148.0, 16.0, 62.0, 32.0, lamp.darkened(0.62), lamp.darkened(0.72))
	p.rect(146.0, 14.0, 66.0, 2.0, met.lightened(0.1))
	p.rect(146.0, 48.0, 66.0, 2.0, met)
	for x in [22.0, 92.0, 166.0]:
		var bx: float = x
		p.rect_v(bx, f - 18.0, 46.0, 7.0, Color(0.50, 0.55, 0.52), Color(0.30, 0.34, 0.32))
		p.rect(bx, f - 24.0, 11.0, 7.0, Color(0.56, 0.60, 0.57))
		p.rect(bx - 2.0, f - 28.0, 2.0, 28.0, met.lightened(0.05))
		p.rect(bx + 46.0, f - 20.0, 2.0, 20.0, met.lightened(0.05))
		_edge(Vector2(bx, f), 1.0, PackedVector2Array([Vector2(-2, 0), Vector2(-2, -28), Vector2(0, -28), Vector2(0, -24), Vector2(11, -24), Vector2(11, -18), Vector2(46, -18), Vector2(46, -20), Vector2(48, -20), Vector2(48, 0)]))
	p.poly_v(PackedVector2Array([Vector2(72, 14), Vector2(88, 14), Vector2(86, f - 4), Vector2(80, f - 7), Vector2(73, f - 4)]), 14.0, Color(0.27, 0.32, 0.30), f, Color(0.17, 0.21, 0.19), 0.8)
	p.rect(20.0, 13.0, 130.0, 1.6, met.lightened(0.05))
	_tube(28.0, 8.0, 40.0, 0.9)

func _testing_grounds() -> void:
	p.rect_v(24.0, 14.0, 74.0, f - 14.0, Color(0.13, 0.17, 0.155), Color(0.09, 0.12, 0.11))
	p.begin_light()
	p.glow(Vector2(61.0, 22.0), 46.0, 22.0, _a(lamp, 0.44))
	p.shaft(Vector2(61.0, 16.0), PI * 0.5, f - 16.0, 26.0, 66.0, _a(lamp, 0.34), 1.3, 0.7)
	p.end_light()
	for e in [[24.0, 2.0], [96.0, 2.5]]:
		p.rect(float(e[0]), 12.0, float(e[1]), f - 12.0, met.lightened(0.16))
	p.rect(24.0, 12.0, 74.0, 2.5, met.lightened(0.16))
	p.oval(Vector2(61.0, f - 24.0), 8.0, 8.0, met.darkened(0.35))
	p.poly(PackedVector2Array([Vector2(50, f), Vector2(52, f - 14), Vector2(70, f - 14), Vector2(72, f)]), met.darkened(0.35), 0.8)
	_put(172.0, 12.0, 0.42, func() -> void: MachineProps.gantry(p, -110.0, 0.0, 230.0, met, 0.62, 70.0))
	BackdropProps.hazard_band(p, 112.0, f - 5.0, 116.0, 5.0, Color(0.42, 0.36, 0.16), Color(0.06, 0.07, 0.06), 6.0)
	p.rect_v(176.0, 48.0, 50.0, 24.0, lo.darkened(0.5), lo.darkened(0.3))
	_box(126.0, 26.0, 20.0, met.darkened(0.1))

func _checkpoint() -> void:
	p.rect_v(82.0, 18.0, 58.0, f - 18.0, lo.darkened(0.55), lo.darkened(0.25))
	for x in [76.0, 138.0]:
		p.rect_h(float(x), 12.0, 9.0, f - 12.0, met.lightened(0.12), met.darkened(0.2))
	p.rect_v(74.0, 8.0, 75.0, 10.0, met.lightened(0.14), met.darkened(0.15))
	p.begin_light()
	p.rect(86.0, 18.0, 50.0, 1.8, _a(lamp, 0.95))
	p.shaft(Vector2(111.0, 18.0), PI * 0.5, f - 18.0, 50.0, 78.0, _a(lamp, 0.36), 1.2, 0.8)
	p.glow(Vector2(111.0, f), 66.0, 8.0, _a(lamp, 0.40))
	p.end_light()
	_box(14.0, 46.0, 52.0, met.darkened(0.06))
	p.rect_v(18.0, f - 46.0, 38.0, 22.0, Color(0.20, 0.25, 0.23), Color(0.12, 0.155, 0.142))
	_box(162.0, 8.0, 26.0, met)
	p.push(Vector2(166.0, f - 24.0), Vector2.ONE, -0.16)
	BackdropProps.hazard_band(p, 0.0, -2.0, 54.0, 4.5, Color(0.50, 0.48, 0.42), Color(0.12, 0.13, 0.12), 8.0)
	p.pop()
	MachineProps.cctv(p, 194.0, 22.0, -1.0, met, false)

func _warehouse() -> void:
	var goods: Array = [Color(0.24, 0.21, 0.16), Color(0.18, 0.22, 0.20), Color(0.21, 0.19, 0.16)]
	_put(16.0, f, 0.40, func() -> void: BackdropProps.shelf_rack(p, 0.0, 0.0, 200.0, 196.0, 3, met, goods, rng))
	_put(206.0, f, 0.40, func() -> void: BackdropProps.shelf_rack(p, 0.0, 0.0, 226.0, 196.0, 3, met, goods, rng))
	_put(110.0, 14.0, 0.40, func() -> void: MachineProps.gantry(p, 0.0, 0.0, 230.0, met.lightened(0.05), 0.5, 84.0))
	_put(142.0, f, 0.40, func() -> void: MachineProps.pallet_load(p, 0.0, 0.0, 70.0, 54.0, Color(0.23, 0.20, 0.15), rng))
	_bulb(152.0, 12.0, 0.9, 130.0)

func _condenser() -> void:
	for e in [[42.0, 34.0, 66.0], [92.0, 44.0, 74.0], [150.0, 30.0, 58.0]]:
		_put(float(e[0]), f, 1.0, func() -> void: BackdropProps.tank(p, 0.0, 0.0, float(e[1]), float(e[2]), met.lightened(0.02)))
	BackdropProps.tube_h(p, 0.0, 12.0, w, 4.0, met.darkened(0.05))
	BackdropProps.tube_v(p, 186.0, 12.0, f - 12.0, 5.0, met)
	_tube(98.0, 20.0, 34.0, 0.9)
	p.begin_light()
	MachineProps.steam(p, 176.0, f, 46.0, 62.0, _a(lamp, 0.28), 0.3)
	p.end_light()

func _gauntlet() -> void:
	for e in [[72.0, 40.0], [190.0, 52.0], [286.0, 30.0]]:
		var x: float = e[0]
		var d: float = e[1]
		p.rect_v(x + 9.0, 0.0, 8.0, d - 12.0, met.darkened(0.1), met.darkened(0.3))
		p.rect_v(x, d - 14.0, 26.0, 14.0, met.lightened(0.14), met.darkened(0.15))
		BackdropProps.hazard_band(p, x, d - 4.0, 26.0, 4.0, Color(0.46, 0.38, 0.16), Color(0.06, 0.07, 0.06), 5.0)
		p.rect_v(x - 3.0, f - 3.0, 32.0, 3.0, met.lightened(0.1), met.darkened(0.2))
	for x in [22.0, 140.0, 344.0]:
		p.rect_v(float(x), 16.0, 20.0, f - 16.0, lo.darkened(0.42), lo.darkened(0.12))
	p.begin_light()
	p.rect(236.0, 38.0, 44.0, 1.4, _a(lamp, 0.8))
	p.rect(236.0, 56.0, 44.0, 1.4, _a(lamp, 0.8))
	p.glow(Vector2(258.0, 47.0), 40.0, 20.0, _a(lamp, 0.34))
	p.end_light()
	for y in [38.0, 56.0]:
		p.rect(232.0, float(y) - 2.5, 5.0, 6.0, met.lightened(0.16))
		p.rect(279.0, float(y) - 2.5, 5.0, 6.0, met.lightened(0.16))
	_tube(112.0, 9.0, 40.0, 0.9)
	_tube(318.0, 9.0, 24.0, 0.45)

func _substation() -> void:
	_put(56.0, f, 0.42, func() -> void: MachineProps.transformer(p, 0.0, 0.0, 150.0, 122.0, met, Color(0.46, 0.44, 0.38)))
	_put(150.0, f, 0.36, func() -> void: MachineProps.transformer(p, 0.0, 0.0, 130.0, 110.0, met.darkened(0.06), Color(0.46, 0.44, 0.38)))
	_put(196.0, f, 0.40, func() -> void: MachineProps.switchgear(p, 0.0, 0.0, 3, 42.0, 150.0, met, [lamp], rng, 0.7))
	p.cable(Vector2(40.0, 18.0), Vector2(142.0, 14.0), 10.0, 1.2, met.darkened(0.5))
	p.cable(Vector2(72.0, 20.0), Vector2(170.0, 12.0), 14.0, 1.2, met.darkened(0.5))
	_tube(98.0, 8.0, 34.0, 0.9)
	p.begin_light(MeshPainter.SPARK, 0.3)
	p.glint(Vector2(118.0, 40.0), 12.0, Color(0.90, 0.95, 1.0, 0.9))
	p.end_light()

func _blackout() -> void:
	p.rect(0.0, 0.0, w, f, Color(0, 0, 0, 0.46))
	for x in [46.0, 168.0, 330.0]:
		p.rect_v(float(x), 26.0, 34.0, f - 26.0, lo.darkened(0.55), lo.darkened(0.3))
		p.rect(float(x) - 2.0, 24.0, 38.0, 2.0, met.darkened(0.15))
	for x in [104.0, 260.0]:
		p.rect(float(x), 9.0, 44.0, 3.0, met.darkened(0.25))
	p.begin_light()
	p.shaft(Vector2(232.0, f - 26.0), 0.05, 170.0, 5.0, 84.0, _a(lamp, 0.55), 1.4, 1.1)
	p.glow(Vector2(232.0, f - 26.0), 9.0, 7.0, _a(lamp.lerp(Color.WHITE, 0.5), 0.9), 1.3)
	p.end_light()
	p.rect(226.0, f - 28.0, 6.0, 4.0, met)
	p.poly(PackedVector2Array([Vector2(214, f), Vector2(216, f - 24), Vector2(226, f - 30), Vector2(230, f - 22), Vector2(228, f)]), Color(0.03, 0.036, 0.034), 0.8)
	p.disc(Vector2(221.0, f - 35.0), 5.0, Color(0.03, 0.036, 0.034))

# ── 저장고 ────────────────────────────────────────────────

func _datacenter() -> void:
	for e in [[14.0, 5], [122.0, 4], [212.0, 4]]:
		for k in int(e[1]):
			var x: float = float(e[0]) + k * 20.0
			_put(x, f, 0.40, func() -> void: BackdropProps.server_rack(p, 0.0, 0.0, 48.0, 178.0, met.darkened(0.06), [lamp, lamp.darkened(0.3)], rng, 0.8))
	BackdropProps.cable_tray(p, 0.0, 12.0, w, met, rng, 4)
	_tube(118.0, 20.0, 74.0, 1.0)

func _server_hall() -> void:
	p.rect_v(118.0, 8.0, 66.0, f - 8.0, Color(0.17, 0.20, 0.28), Color(0.10, 0.12, 0.18))
	p.begin_light()
	p.glow(Vector2(151.0, 40.0), 76.0, 48.0, _a(lamp, 0.48))
	p.shaft(Vector2(151.0, 4.0), PI * 0.5, f - 4.0, 40.0, 96.0, _a(lamp, 0.34), 1.3, 0.7)
	p.end_light()
	for k in 5:
		var x: float = 8.0 + k * 22.0
		_put(x, f, 0.44, func() -> void: BackdropProps.server_rack(p, 0.0, 0.0, 48.0, 196.0, met.darkened(0.10), [lamp], rng, 0.6))
	for k in 5:
		var x: float = 186.0 + k * 22.0
		_put(x, f, 0.44, func() -> void: BackdropProps.server_rack(p, 0.0, 0.0, 48.0, 196.0, met.darkened(0.10), [lamp], rng, 0.6))
	_put(0.0, 44.0, 0.40, func() -> void: MachineProps.catwalk(p, 0.0, 0.0, w / 0.40, met.lightened(0.05), 0.0, true))

# 불이 꺼진 첫 칸에서는 감시 화면만 켜져 있고, 속이 빈 윤곽 둘이 서 있다.
func _control_corridor() -> void:
	var screens := func() -> void: _put(24.0, 14.0, 0.44, func() -> void: MachineProps.monitor_wall(p, 0.0, 0.0, 280.0, 108.0, lamp, met, rng, 0.9))
	if dark:
		alight.append(screens)
	else:
		screens.call()
	_put(48.0, f, 0.42, func() -> void: MachineProps.console(p, 0.0, 0.0, 180.0, met, lamp, rng, 0.8))
	_edge(Vector2(48.0, f), 0.42, PackedVector2Array([Vector2(4, 0), Vector2(4, -42), Vector2(0, -42), Vector2(12, -66), Vector2(168, -66), Vector2(180, -42), Vector2(176, -42), Vector2(176, 0)]))
	for x in [188.0, 232.0]:
		_edge(Vector2(float(x), f), 0.58, PackedVector2Array([Vector2(-10, 0), Vector2(-6, -16), Vector2(-7, -24), Vector2(-11, -28), Vector2(-9, -39), Vector2(-4, -42), Vector2(-6, -47), Vector2(-3, -53), Vector2(4, -53),
			Vector2(7, -48), Vector2(5, -42), Vector2(9, -38), Vector2(10, -30), Vector2(22, -30), Vector2(22, -26), Vector2(8, -22), Vector2(7, -16), Vector2(11, 0), Vector2(5, 0), Vector2(1, -13), Vector2(-4, 0), Vector2(-10, 0)]))
	p.rect_v(178.0, 18.0, 104.0, 44.0, lo.darkened(0.45), lo.darkened(0.20))
	p.rect(176.0, 16.0, 108.0, 2.4, met.lightened(0.12))
	p.rect(176.0, 62.0, 108.0, 2.4, met.lightened(0.02))
	p.rect(238.0, 18.0, 2.0, 44.0, met)
	_tube(196.0, 8.0, 50.0, 0.8)

func _hidden() -> void:
	p.rect(0.0, 0.0, w, f, Color(0, 0, 0, 0.58))
	for k in 5:
		var y: float = 12.0 + k * 17.0 + rng.randf_range(-4.0, 4.0)
		var x: float = rng.randf_range(0.0, 160.0)
		p.rect(x, y, rng.randf_range(60.0, 140.0), rng.randf_range(2.0, 6.0), Color(met.r, met.g, met.b, 0.30))

func _lab() -> void:
	var c: Vector2 = Vector2(w * 0.5, 58.0)
	for e in [[-1.0, 20.0, 46.0], [1.0, 24.0, 40.0], [-1.0, 74.0, 66.0], [1.0, 82.0, 72.0]]:
		p.cable(c + Vector2(float(e[0]) * 30.0, -20.0), Vector2(c.x + float(e[0]) * (120.0 + float(e[1])), 0.0), 26.0, 2.2, met.darkened(0.45))
	p.poly_v(PackedVector2Array([Vector2(c.x - 74, f), Vector2(c.x - 44, f - 26), Vector2(c.x + 44, f - 26), Vector2(c.x + 74, f)]), f - 26.0, met.lightened(0.10), f, met.darkened(0.3), 0.8)
	p.ring(c, 44.0, 51.0, met.lightened(0.14), 40, 1.0)
	p.disc(c, 40.0, Color(0.03, 0.04, 0.07))
	p.begin_light()
	p.glow(c, 150.0, 96.0, _a(lamp, 0.52), 1.9)
	p.glow(c, 30.0, 30.0, _a(lamp.lerp(Color.WHITE, 0.5), 0.95), 1.1)
	p.shaft(Vector2(c.x, -2.0), PI * 0.5, 40.0, 26.0, 30.0, _a(lamp, 0.5), 1.2, 0.2)
	p.glow(Vector2(c.x, f), 170.0, 12.0, _a(lamp, 0.42))
	p.end_light()
	for e in [[24.0, 60.0], [348.0, 70.0]]:
		_put(float(e[0]), f, 0.44, func() -> void: MachineProps.console(p, 0.0, 0.0, float(e[1]) * 2.2, met, lamp, rng, 0.6))

# ── 깊은 곳 ───────────────────────────────────────────────

func _freight_lift() -> void:
	p.rect_h(8.0, 0.0, 8.0, f, met.lightened(0.05), met.darkened(0.3))
	p.rect_h(w - 16.0, 0.0, 8.0, f, met.darkened(0.3), met.lightened(0.05))
	for y in [44.0, 118.0, 236.0, 300.0]:
		p.rect_v(16.0, float(y), w - 32.0, 5.0, met.darkened(0.2), met.darkened(0.5))
	for x in [52.0, 70.0, 98.0]:
		p.rect(float(x), 0.0, 1.4, 176.0, met.darkened(0.45))
	p.rect_v(18.0, 176.0, w - 36.0, 9.0, met.lightened(0.18), met.darkened(0.2))
	_box(34.0, 30.0, 24.0, met.darkened(0.05), 176.0)
	_box(70.0, 44.0, 34.0, met, 176.0)
	p.begin_light()
	p.glow(Vector2(w * 0.5, 82.0), 60.0, 22.0, _a(lamp, 0.42))
	p.rect(w * 0.5 - 20.0, 78.0, 40.0, 2.4, _a(lamp, 0.95))
	p.shaft(Vector2(w * 0.5, 80.0), PI * 0.5, 96.0, 40.0, 110.0, _a(lamp, 0.40), 1.3, 0.6)
	p.glow(Vector2(w * 0.5, 176.0), 66.0, 9.0, _a(lamp, 0.42))
	p.end_light()
	p.rect_v(16.0, 210.0, w - 32.0, f - 210.0, Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.62))

func _scanner_sweep() -> void:
	MachineProps.cctv(p, 72.0, 12.0, 1.0, met.lightened(0.08), false)
	MachineProps.cctv(p, 236.0, 12.0, -1.0, met.lightened(0.08), false)
	p.begin_light()
	p.shaft(Vector2(88.0, 22.0), 1.05, 96.0, 4.0, 84.0, _a(lamp, 0.44), 1.3, 0.7)
	p.shaft(Vector2(222.0, 22.0), PI - 1.20, 90.0, 4.0, 66.0, _a(lamp, 0.26), 1.3, 0.7)
	p.glow(Vector2(134.0, f), 62.0, 8.0, _a(lamp, 0.40))
	p.end_light()
	for x in [18.0, 158.0, 268.0]:
		p.rect_v(float(x), 20.0, 16.0, f - 20.0, lo.darkened(0.45), lo.darkened(0.15))
	p.rect_v(0.0, 58.0, w, 3.0, _a(met, 0.5), _a(met, 0.2))
	_box(188.0, 24.0, 16.0, met.darkened(0.1))

func _relay_station() -> void:
	_put(64.0, 46.0, 0.44, func() -> void: MachineProps.dish(p, Vector2.ZERO, 82.0, -0.5, met.lightened(0.12)))
	p.rect_v(60.0, 50.0, 7.0, f - 50.0, met, met.darkened(0.3))
	_put(138.0, 42.0, 0.36, func() -> void: MachineProps.dish(p, Vector2.ZERO, 62.0, -0.9, met.lightened(0.06)))
	p.rect_v(136.0, 46.0, 5.0, f - 46.0, met, met.darkened(0.3))
	_put(178.0, f, 0.40, func() -> void: MachineProps.switchgear(p, 0.0, 0.0, 4, 44.0, 160.0, met, [lamp], rng, 0.8))
	p.cable(Vector2(66.0, 60.0), Vector2(182.0, 34.0), 20.0, 1.3, met.darkened(0.45))
	_tube(196.0, 9.0, 40.0, 0.9)
	for e in [[64.0, 46.0, 36.0, -0.5], [138.0, 42.0, 22.3, -0.9]]:
		_dish_edge(Vector2(float(e[0]), float(e[1])), float(e[2]), float(e[3]))
	for e in [[60.0, 67.0, 70.0], [136.0, 141.0, 60.0]]:
		for x in e.slice(0, 2):
			_edge(Vector2(float(x), f), 1.0, PackedVector2Array([Vector2.ZERO, Vector2(0.0, float(e[2]) - f)]))
	_edge(Vector2(178.0, f), 0.40, PackedVector2Array([Vector2(-3, 0), Vector2(-3, -166), Vector2(179, -166), Vector2(179, 0)]))
	for k in 3:
		_edge(Vector2(178.0 + 17.6 * (k + 1), f), 0.40, PackedVector2Array([Vector2(0, 0), Vector2(0, -166)]))

# 접시 하나의 윤곽: 뒤로 볼록한 등, 앞의 테, 가운데로 모이는 두 다리(MachineProps.dish 와 같은 비율이다)
func _dish_edge(at: Vector2, r: float, rot: float) -> void:
	var turn := Transform2D(rot, Vector2.ZERO)
	var back := PackedVector2Array()
	var rim := PackedVector2Array()
	for k in 13:
		var a: float = PI * 0.5 + PI * float(k) / 12.0
		back.append(Vector2(cos(a) * r * 0.34, sin(a) * r))
	for k in 25:
		var a: float = PI * 0.5 + TAU * float(k) / 24.0
		rim.append(Vector2(cos(a) * r * 0.13, sin(a) * r))
	for pts: PackedVector2Array in [back, rim, PackedVector2Array([Vector2(0.0, -r * 0.8), Vector2(r * 0.62, 0.0), Vector2(0.0, r * 0.8)])]:
		_edge(at, 1.0, turn * pts)

func _car_cover() -> void:
	p.rect_v(0.0, 40.0, w, 4.0, met.darkened(0.05), met.darkened(0.4))
	_put(66.0, f, 0.42, func() -> void: MachineProps.vehicle(p, 0.0, 0.0, 2, met.lightened(0.03), 1.0))
	_put(182.0, f, 0.42, func() -> void: MachineProps.vehicle(p, 0.0, 0.0, 0, met.darkened(0.05), 1.0))
	_put(268.0, f, 0.42, func() -> void: MachineProps.vehicle(p, 0.0, 0.0, 1, met.lightened(0.02), -1.0))
	_tube(128.0, 8.0, 52.0, 1.0)

func _collapse() -> void:
	p.poly_v(PackedVector2Array([Vector2(60, 0), Vector2(168, 0), Vector2(150, 30), Vector2(128, 22), Vector2(112, 42), Vector2(84, 26)]), 0.0, Color(0.012, 0.012, 0.014), 42.0, lo.darkened(0.4), 0.8)
	p.poly_v(PackedVector2Array([Vector2(74, f), Vector2(92, 40), Vector2(108, 34), Vector2(150, f)]), 34.0, met.lightened(0.10), f, met.darkened(0.3), 0.8)
	p.poly_v(PackedVector2Array([Vector2(134, f), Vector2(176, 46), Vector2(190, 52), Vector2(178, f)]), 46.0, met.lightened(0.04), f, met.darkened(0.35), 0.8)
	_put(48.0, f, 0.44, func() -> void: BackdropProps.rubble(p, 0.0, 0.0, 330.0, 66.0, met, rng))
	for e in [[92.0, 40.0, -7.0, -12.0], [176.0, 46.0, 8.0, -11.0], [108.0, 34.0, 5.0, -10.0]]:
		p.line(Vector2(float(e[0]), float(e[1])), Vector2(float(e[0]) + float(e[2]), float(e[1]) + float(e[3])), 1.2, met.lightened(0.05))
	p.begin_light()
	p.shaft(Vector2(236.0, f - 34.0), PI + 0.10, 190.0, 6.0, 96.0, _a(lamp, 0.46), 1.4, 1.1)
	p.glow(Vector2(236.0, f - 34.0), 10.0, 8.0, _a(lamp.lerp(Color.WHITE, 0.5), 0.95), 1.2)
	p.wisp(Vector2(120.0, 60.0), 90.0, 34.0, _a(lamp, 0.16), 0.4)
	p.end_light()
	p.line(Vector2(238.0, f - 32.0), Vector2(238.0, f), 2.0, met)

func _holdout() -> void:
	_put(206.0, f, 0.42, func() -> void: BackdropProps.shutter(p, 0.0, 0.0, 122.0, 168.0, met))
	for e in [[62.0, 0.0, 34.0, 18.0], [98.0, 0.0, 30.0, 18.0], [74.0, 18.0, 34.0, 15.0], [130.0, 0.0, 26.0, 16.0], [84.0, 33.0, 22.0, 12.0]]:
		_box(float(e[0]), float(e[2]), float(e[3]), met.lightened(0.02), f - float(e[1]))
	p.poly(PackedVector2Array([Vector2(46, f), Vector2(58, f - 30), Vector2(62, f - 29), Vector2(52, f)]), met.lightened(0.08), 0.8)
	p.begin_light()
	p.shaft(Vector2(26.0, f - 46.0), 0.16, 190.0, 6.0, 104.0, _a(lamp, 0.46), 1.4, 1.1)
	p.glow(Vector2(26.0, f - 46.0), 11.0, 9.0, _a(lamp.lerp(Color.WHITE, 0.5), 0.95), 1.2)
	p.end_light()
	p.line(Vector2(24.0, f - 44.0), Vector2(16.0, f), 1.8, met)
	p.line(Vector2(24.0, f - 44.0), Vector2(33.0, f), 1.8, met)

func _core_defense() -> void:
	var c: float = 170.0
	p.begin_light()
	p.glow(Vector2(c, 48.0), 110.0, 62.0, _a(lamp, 0.42))
	p.end_light()
	BackdropProps.tube_v(p, c, 8.0, f - 8.0, 30.0, met)
	p.begin_light()
	p.rect_v(c - 17.0, 20.0, 34.0, 50.0, _a(lamp, 0.50), _a(lamp, 0.86))
	p.glow(Vector2(c, 46.0), 30.0, 36.0, _a(lamp.lerp(Color.WHITE, 0.4), 0.55), 1.3)
	p.end_light()
	for y in [18.0, 42.0, 70.0]:
		p.rect_v(c - 34.0, float(y), 68.0, 4.0, met.lightened(0.16), met.darkened(0.2))
	BackdropProps.tube_h(p, 0.0, 14.0, c - 30.0, 4.0, met.darkened(0.1))
	BackdropProps.tube_h(p, c + 30.0, 24.0, w - c - 30.0, 5.0, met.darkened(0.1))
	_put(24.0, f, 0.44, func() -> void: MachineProps.console(p, 0.0, 0.0, 170.0, met, lamp, rng, 0.7))
	_put(236.0, f, 0.42, func() -> void: MachineProps.switchgear(p, 0.0, 0.0, 3, 46.0, 140.0, met, [lamp], rng, 0.6))

# 중앙 배선실. 케이블이 정수리에서 모였다가 두건처럼 양옆으로 갈라지고, 가운데에 배선 고리가 걸려 있다. 발판의 자리는 방과 같다(MapsHazard._core_recovery).
func _core_recovery() -> void:
	var c: float = w * 0.5
	var sx: float = w / 1280.0
	var sy: float = f / 596.0
	p.rect_v(c - 62.0, 0.0, 124.0, f, lo.darkened(0.30), lo.darkened(0.55))
	p.begin_light()
	p.shaft(Vector2(c, -2.0), PI * 0.5, f, 30.0, 96.0, _a(lamp, 0.36), 1.3, 0.4)
	p.glow(Vector2(c, f), 96.0, 9.0, _a(lamp, 0.42))
	p.end_light()
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var from := Vector2(c + s * (2.0 + float(i) * 2.2), 0.0)
			var out := Vector2(c + s * (26.0 + float(i) * 9.0), 20.0 + float(i) * 1.5)
			var tie := Vector2(c + s * (36.0 + float(i) * 2.4), 56.0)
			var pts := PackedVector2Array()
			for j in 13:
				pts.append(from.bezier_interpolate(Vector2(from.x, 14.0), out, tie, float(j) / 12.0))
			pts.append(Vector2(c + s * (38.0 + float(i) * 4.2), f))
			p.path(pts, 2.0 if i % 2 == 0 else 1.4, met.darkened(0.10 + 0.09 * float((i * 5) % 6)))
		p.rect(c + s * 42.0 - 9.0, 54.0, 18.0, 3.0, met.lightened(0.10))
		for y: float in [565.0, 469.0, 373.0, 277.0]:      # 고리에서 양쪽 벽의 장치로
			p.cable(Vector2(c + s * 13.0, 30.0), Vector2(c + s * (c - 14.0), y * sy), 9.0, 0.9, met.darkened(0.45))
		for d: Array in [[208.0, 224.0, 500.0], [105.0, 130.0, 404.0], [305.0, 150.0, 308.0]]:      # 가운데 x, 너비, 윗면
			var x: float = 640.0 + s * (640.0 - float(d[0]))
			p.box((x - float(d[1]) * 0.5) * sx, float(d[2]) * sy, float(d[1]) * sx, 3.0, met.lightened(0.10), 2.0)
		p.box((640.0 + s * 200.0 - 38.0) * sx, 452.0 * sy, 76.0 * sx, 6.0, met.lightened(0.02), 2.0)      # 매단 추
		p.rect((640.0 + s * 200.0) * sx - 0.5, 0.0, 1.0, 452.0 * sy, met.darkened(0.30))
	p.box(500.0 * sx, 424.0 * sy, 280.0 * sx, 3.6, met.lightened(0.14), 2.0)
	p.ring(Vector2(c, 30.0), 10.5, 14.0, met.lightened(0.20), 32, 1.0)
	for i in 10:
		p.disc(Vector2(c, 30.0) + Vector2.from_angle(TAU * float(i) / 10.0) * 12.2, 1.3, met.darkened(0.45))

# 굴 천장의 레일에 매달린 탐조등과 바닥까지 내려온 빛
func _rail_light(x: float, y: float) -> void:
	p.rect(126.0, y + 2.0, w - 126.0, 1.2, met.lightened(0.10))
	p.rect(x - 5.0, y + 2.0, 10.0, 5.0, met.lightened(0.20))
	p.begin_light()
	p.shaft(Vector2(x, y + 7.0), PI * 0.5, f - y - 6.0, 9.0, 30.0, _a(lamp, 0.66), 1.0, 0.35)
	p.glow(Vector2(x, f), 26.0, 5.0, _a(lamp, 0.85), 1.4)
	p.glow(Vector2(x, y + 7.0), 7.0, 4.0, _a(lamp.lerp(Color.WHITE, 0.6), 0.95), 1.2)
	p.end_light()

# 나가는 길. 오른쪽 끝이 바깥으로 열려 있다. 처분에 따라 길의 모양만 다르다.
func _escape_way(id: String) -> void:
	var x: float = w - 62.0
	p.begin_light()
	p.rect_v(x, 16.0, 50.0, f - 16.0, _a(lamp, 0.60), _a(lamp, 0.92))
	p.glow(Vector2(x + 24.0, 52.0), 150.0, 60.0, _a(lamp, 0.40))
	p.shaft(Vector2(x + 6.0, 54.0), PI, 230.0, 60.0, 90.0, _a(lamp, 0.30), 1.3, 1.0)
	p.glow(Vector2(x - 20.0, f), 130.0, 10.0, _a(lamp, 0.46))
	p.end_light()
	p.rect_h(x - 8.0, 10.0, 8.0, f - 10.0, met.lightened(0.12), met.darkened(0.2))
	p.rect_v(x - 8.0, 8.0, 66.0, 8.0, met.lightened(0.12), met.darkened(0.2))
	match id:
		"route_escape_extract":
			# 밀고 올라가는 단. 단마다 셔터가 내려오고, 갈수록 틈이 좁다.
			for e in [[66.0, 10.0, 34.0], [138.0, 20.0, 40.0], [206.0, 30.0, 42.0]]:
				_box(float(e[0]), w - float(e[0]), float(e[1]), met)
				p.rect_v(float(e[0]) + 6.0, 0.0, 18.0, float(e[2]), met.lightened(0.08), met.darkened(0.2))
				BackdropProps.hazard_band(p, float(e[0]) + 6.0, float(e[2]) - 5.0, 18.0, 5.0, Color(0.46, 0.44, 0.38), Color(0.08, 0.08, 0.09), 5.0)
		"route_escape_destroy":
			p.poly_v(PackedVector2Array([Vector2(60, 0), Vector2(82, 0), Vector2(150, f), Vector2(126, f)]), 0.0, met.lightened(0.08), f, met.darkened(0.3), 0.8)
			_put(110.0, f, 0.40, func() -> void: BackdropProps.rubble(p, 0.0, 0.0, 240.0, 60.0, met, rng))
		"route_escape_conceal":
			# 뛰어내린 뒤 바위 밑의 낮은 굴을 지난다. 배관이 수직굴을 따라 내려와 굴로 꺾인다.
			BackdropProps.tube_v(p, 112.0, 0.0, f - 14.0, 5.0, met)
			BackdropProps.tube_h(p, 108.0, f - 14.0, x - 116.0, 5.0, met)
			BackdropProps.valve(p, 112.0, 30.0, 8.0, met.lightened(0.1))
			p.rect_v(126.0, 0.0, w - 126.0, 44.0, lo.darkened(0.55), lo.darkened(0.30))
			p.rect(126.0, 43.0, w - 126.0, 1.4, met.darkened(0.10))
			_box(0.0, 44.0, 52.0, met)
			_box(44.0, 32.0, 26.0, met)
			if dark:             # VEIL 은 눈을 잃어 윤곽을 긋지 못한다. 굴 천장의 탐조등만 켜져 있다
				alight.append(_rail_light.bind(196.0, 44.0))
		"route_escape_leave":
			# 조금씩 낮아지는 바닥과 열린 문
			for e in [[0.0, 98.0, 15.0], [98.0, 86.0, 10.0], [184.0, 80.0, 5.0]]:
				p.rect_v(float(e[0]) + 40.0, 26.0 - float(e[2]), 30.0, f - 26.0, lo.darkened(0.42), lo.darkened(0.12))
				_box(float(e[0]), float(e[1]), float(e[2]), met)
		_:
			for q in [40.0, 142.0]:
				p.rect_v(float(q), 24.0, 30.0, f - 24.0, lo.darkened(0.42), lo.darkened(0.12))
