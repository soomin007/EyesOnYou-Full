extends RefCounted

# 부품을 늘어놓는 진열용 방들의 바탕. 게임에는 나오지 않는다. zz_street, zz_roof, zz_rail, zz_water, zz_ruin 이 물려받는다.
#     python tools/bake/bake.py shoot zz_street --res 0.5 --spp 0.35
#     python tools/bake/bake.py view zz_street 그림.jpg --cam "640,300;1920,300" --zoom 1.5
# 빛은 막 1 의 것이다. 남청의 하늘빛을 옅게 깔고, 물건에 달린 나트륨등 말고도 lamp() 로 호박색 등을 하나씩 비춘다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")

const GROUND: float = 600.0
const BACK: float = -240.0
const LONG: float = 2640.0
const AMBER: Color = Color(1.0, 0.60, 0.33)
enum L { WALL = 1, SKY = 2, FAR = 4, NEAR = 8 }

var k: RefCounted = null
var p: RefCounted = null

# 진열대의 길이
func wide() -> float:
	return LONG

# 하늘을 까는 방인가. 지하의 방은 false 를 돌려준다.
func outdoor() -> bool:
	return true

func setting() -> Dictionary:
	return {
		"eye_y": 250.0, "eye_d": 1300.0, "home_x": wide() * 0.5, "sway": 420.0, "anchor_x": 640.0, "anchor_y": 440.0,
		"view": [640.0, wide() - 640.0, 300.0, 440.0], "lights": 0xFFFF, "fog_lights": 1,
		"fog": 0.00016, "fog_g": 0.42, "amb": Vector4(0.0040, 0.0070, 0.0125, 0.020),
		"fog_tint": Vector4(0.80, 0.92, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.5, 0.6),
	}

func layers() -> Array:
	var out: Array = []
	if outdoor():
		var y: RefCounted = Night.new(null, setting())
		out.append(y.layer("sky", L.SKY, 0.98, _span(0.98, 700.0), {"scale": 1.0}))
		out.append(y.layer("far", L.FAR, 0.90, _span(0.90, 700.0)))
		out.append(y.layer("near", L.NEAR, 0.62, _span(0.62, 800.0)))
	out.append({"name": "wall", "see": L.WALL, "par": 0.0, "box": Rect2(-24.0, -120.0, wide() + 48.0, 844.0), "scale": 2.0, "spp": 48})
	return out

func _span(par: float, bottom: float) -> Rect2:
	var y: float = -120.0 + 170.0 * par
	return Rect2(-24.0, y, wide() + 48.0 - (wide() - 1280.0) * par, bottom - y)

func rig() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	if outdoor():
		var s: RefCounted = Night.new(kit, setting())
		k.layer = L.SKY
		s.sky({"clouds": 0.6, "moon": Vector4(1010.0, 190.0, 19.0, 0.19)})
		k.layer = L.FAR
		s.city(-40.0, 1500.0, 500.0, 40.0, 170.0, 0.90, {"seed": 5, "big": 0.72})
		k.layer = L.NEAR
		beyond(s)
	k.layer = L.WALL
	k.kind = Kit.SOLID
	# 하늘빛. 위와 앞에서 고루 든다
	k.rect_light(Vector3(wide() * 0.5, -700.0, 300.0), Vector3(wide() * 0.65, 0.0, 0.0), Vector3(0.0, 200.0, 420.0), Vector3(0.0, 1.0, -0.45), Color(0.342, 0.638, 1.0), 0.95, 70.0, 89.0, 2)
	show()

func show() -> void:
	pass

# 가까운 풍경의 층(par 0.62)에 세울 것
func beyond(s: RefCounted) -> void:
	s.trees(-40.0, 520.0, 610.0, 96.0, 0.62, {"seed": 7})
	s.trees(760.0, 1400.0, 616.0, 70.0, 0.62, {"seed": 12})
	s.works(1420.0, 1960.0, 640.0, 210.0, 0.62, {"seed": 4})

# 진열대의 등. 앞쪽 위에서 at 을 비춘다. e 는 at 에서 받는 세기다.
func lamp(at: Vector3, e: float = 1.4, from: Vector3 = Vector3(130.0, -430.0, 420.0)) -> void:
	var d: Vector3 = -from.normalized()
	var u: Vector3 = d.cross(Vector3.UP).normalized()
	var v: Vector3 = d.cross(u).normalized()
	k.rect_light(at + from, u * 34.0, v * 22.0, d, AMBER, e * from.length_squared() / (4.0 * 34.0 * 22.0), 13.0, 34.0, 4)

func ground(x0: float, x1: float, mat: int, o: Dictionary, y: float = GROUND) -> void:
	k.block(Vector3(x0, y, BACK - 60.0), Vector3(x1, y + 260.0, 9.0), mat, o)

func wall(x0: float, x1: float, mat: int, o: Dictionary, y0: float = 40.0, y1: float = GROUND) -> void:
	k.block(Vector3(x0, y0, BACK - 40.0), Vector3(x1, y1, BACK), mat, o)
