extends RefCounted

# 진열용 방. 밤하늘, 먼 도시, 먼 공장을 시차가 다른 층으로 나눠 굽고 옥상 하나를 앞에 세워 견준다. 게임에는 나오지 않는다.
#     python tools/bake/bake.py view zz_sky 그림.jpg --cam "640,440;1300,300;1960,440" --zoom 1.5

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")

const GROUND: float = 600.0
enum L { SKY = 1, FAR = 2, MID = 4, NEAR = 8, FIX = 16 }

var k: RefCounted = null
var s: RefCounted = null

func setting() -> Dictionary:
	return {
		"eye_y": 250.0, "eye_d": 1300.0, "home_x": 1300.0, "sway": 420.0, "anchor_x": 640.0, "anchor_y": 440.0,
		"view": [640.0, 1960.0, 160.0, 440.0], "lights": 0xFFFF, "fog_lights": 1,
		"fog": 0.00016, "fog_g": 0.42, "amb": Vector4(0.0130, 0.0215, 0.0350, 0.020),
		"fog_tint": Vector4(0.80, 0.92, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.5, 0.6),
	}

func layers() -> Array:
	var y: RefCounted = Night.new(null, setting())
	return [
		y.layer("sky", L.SKY, 0.98, _span(0.98, 700.0), {"scale": 1.0}),
		y.layer("far", L.FAR, 0.90, _span(0.90, 700.0)),
		y.layer("mid", L.MID, 0.78, _span(0.78, 760.0)),
		y.layer("near", L.NEAR, 0.62, _span(0.62, 800.0)),
		{"name": "wall", "see": L.FIX, "par": 0.0, "box": Rect2(-24.0, 300.0, 2648.0, 524.0), "scale": 2.0, "spp": 48},
	]

func _span(par: float, bottom: float) -> Rect2:
	var y: float = -224.0 + 280.0 * par
	return Rect2(-24.0, y, 2648.0 - 1320.0 * par, bottom - y)

func rig() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	s = Night.new(kit, setting())
	k.layer = L.SKY
	s.sky({"clouds": 0.6, "moon": Vector4(930.0, 150.0, 21.0, 0.19)})
	k.layer = L.FAR
	s.ridge(-60.0, 1500.0, 480.0, 70.0, 0.90)
	s.city(-40.0, 1500.0, 490.0, 40.0, 190.0, 0.90, {"seed": 3, "big": 0.72})
	k.layer = L.MID
	s.works(820.0, 1560.0, 560.0, 250.0, 0.78, {"seed": 2})
	s.city(-40.0, 800.0, 560.0, 70.0, 230.0, 0.78, {"seed": 11, "lit": 0.09})
	s.crane(700.0, 560.0, 330.0, 170.0, 0.78, -1.0)
	k.layer = L.NEAR
	s.city(-40.0, 560.0, 700.0, 130.0, 250.0, 0.62, {"seed": 23, "big": 1.6, "kinds": [2, 2, 0, 3], "lit": 0.07, "power": 0.22, "gap": 0.3})
	s.trees(760.0, 1900.0, 700.0, 130.0, 0.62, {"seed": 4})
	k.layer = L.FIX
	k.kind = Kit.SOLID
	k.block(Vector3(-60.0, 600.0, -260.0), Vector3(2700.0, 900.0, 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "b": Vector4(130.0, 90.0, 0.7, 0.5), "r": 2.0})
	s.moonlight(Vector3(1300.0, 560.0, -100.0), Vector3(0.45, -0.75, -0.55), 0.20, 2)
