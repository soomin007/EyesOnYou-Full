extends "res://tools/bake/rooms/zz_show.gd"

# 진열용 방. 훈련장(튜토리얼)의 부품

const Drill: GDScript = preload("res://tools/bake/parts/Drill.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")

func outdoor() -> bool:
	return false

func wide() -> float:
	return 1920.0

func show() -> void:
	var dr: RefCounted = Drill.new(k)
	var st: RefCounted = Street.new(k)
	var conc: Dictionary = dr.skin(Parts.CONC_DARK, Vector4(140.0, 100.0, 0.7, 0.6))
	dr.wall_with(-60.0, 1980.0, 20.0, GROUND, BACK, Kit.M.CONCRETE, conc, [dr.observation(560.0, 1010.0, 98.0, 222.0, BACK, {"power": 150.0})])
	ground(-60.0, 1980.0, Kit.M.FLOOR, {"tint": Color(0.17, 0.168, 0.162), "b": Vector4(130.0, 0.15, 0.0, 0.0), "r": 2.0})
	st.lip(-60.0, 1980.0, GROUND, 3.0, 9.0, 0.14)
	p.pipe(Vector3(-60.0, 250.0, BACK + 14.0), Vector3(1980.0, 250.0, BACK + 14.0), 7.0, Parts.STEEL, 120.0, 0.5)
	dr.lockers(20.0, GROUND, BACK, 4, {"ajar": 2})
	dr.ply_wall(160.0, GROUND, -170.0, 8, 2, [[2, "door"], [5, "window"]])
	k.letters("1", Vector3(186.0, 476.0, -169.0), 46.0, Kit.F.WALL, Color(0.42, 0.40, 0.35), 0.55)
	st.scaffold(560.0, 740.0, GROUND, [498.0], BACK, 6.4)
	dr.target_rail(800.0, 1090.0, 300.0, -150.0, 40.0)
	dr.paper_target(838.0, 300.0, -150.0, 0.86)
	dr.paper_target(930.0, 300.0, -150.0, 1.0, {"shots": 9})
	dr.paper_target(1036.0, 300.0, -150.0, 0.78)
	dr.sandbags(900.0, GROUND, -110.0, 5, 3)
	dr.blast_bay(1180.0, 1520.0, GROUND, -170.0)
	dr.ply_wall(1600.0, GROUND, -170.0, 7, 3, [[1, "window"], [4, "door"]])
	for e in [[330.0, 900.0], [930.0, 900.0], [1350.0, 1100.0], [1740.0, 900.0]]:
		dr.shade_lamp(Vector3(float(e[0]), 268.0, -70.0), 22.0, float(e[1]), 230.0, {"outer": 78.0})
