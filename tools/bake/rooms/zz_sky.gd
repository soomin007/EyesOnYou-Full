extends RefCounted

# 진열용 방. 밤하늘, 먼 도시, 먼 공장을 시차가 다른 층으로 나눠 굽고 옥상 하나를 앞에 세워 견준다. 게임에는 나오지 않는다.
#     python tools/bake/bake.py view zz_sky 그림.jpg --cam "640,440;1300,300;1960,440" --zoom 1.5

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Night: GDScript = preload("res://tools/bake/parts/Night.gd")

const GROUND: float = 600.0

var k: RefCounted = null
var s: RefCounted = null

func setting() -> Dictionary:
	return {
		"view": [640.0, 1960.0, 160.0, 440.0], "lights": 0xFFFF, "fog_lights": 1,
		"fog": 0.00016, "fog_g": 0.42, "amb": Vector4(0.0130, 0.0215, 0.0350, 0.020),
		"fog_tint": Vector4(0.80, 0.92, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.5, 0.6),
	}

func zones() -> Dictionary:
	return {"near": {"scale": 1.9, "spp": 48}}.merged(Night.zones())

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": [], "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 66.0, 9.0], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	s = Night.new(kit, GROUND)
	s.sky({"clouds": 0.6, "moon": Vector4(930.0, 150.0, 21.0, 0.19)})
	s.ridge(-60.0, 1500.0, 480.0, 70.0, 0.90)
	s.city(-40.0, 1500.0, 490.0, 40.0, 190.0, 0.90, {"seed": 3, "big": 0.72})
	s.works(820.0, 1560.0, 560.0, 250.0, 0.78, {"seed": 2})
	s.city(-40.0, 800.0, 560.0, 70.0, 230.0, 0.78, {"seed": 11, "lit": 0.09})
	s.crane(700.0, 560.0, 330.0, 170.0, 0.78, -1.0)
	s.city(-40.0, 560.0, 700.0, 130.0, 250.0, 0.62, {"seed": 23, "big": 1.6, "kinds": [2, 2, 0, 3], "lit": 0.07, "power": 0.22, "gap": 0.3})
	s.trees(760.0, 1900.0, 700.0, 130.0, 0.62, {"seed": 4})
	k.solid(Vector3(-60.0, 600.0, -260.0), Vector3(2700.0, 900.0, 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "b": Vector4(130.0, 90.0, 0.7, 0.5), "r": 2.0})
	s.moonlight(Vector3(1300.0, 560.0, -100.0), Vector3(0.45, -0.75, -0.55), 0.20, 2)
