extends "res://tools/bake/rooms/zz_show.gd"

# 진열용 방. 골목과 거리의 부품

const Street: GDScript = preload("res://tools/bake/parts/Street.gd")

func show() -> void:
	var st: RefCounted = Street.new(k)
	var brick: Dictionary = {"tint": Color(0.140, 0.093, 0.076), "b": Vector4(0.0, 0.0, 0.7, 0.7), "seed": 37}
	st.road(-60.0, LONG + 60.0, GROUND, BACK - 60.0)
	# 골목의 벽
	wall(-60.0, 830.0, Kit.M.BRICK, brick, -20.0)
	st.downpipe(60.0, 0.0, GROUND, BACK)
	st.window(170.0, 150.0, BACK, 46.0, 70.0, {"lit": 0.45, "style": 2.0, "bars": true})
	st.window(300.0, 150.0, BACK, 46.0, 70.0, {"broken": 0.4})
	st.aircon(300.0, 260.0, BACK, {"hang": true})
	st.aircon(430.0, 180.0, BACK, {"hang": true, "dir": -1.0, "pipe": 60.0})
	st.wall_lamp(Vector3(560.0, 210.0, BACK), 46.0, {"power": 1300.0})
	st.shelf(90.0, 330.0, 420.0, BACK, 6.4)
	st.scaffold(480.0, 800.0, GROUND, [300.0, 430.0], BACK, 6.4)
	st.door(400.0, GROUND, BACK, {"power": 150.0})
	st.dumpster(190.0, GROUND, BACK + 12.0)
	st.bags(262.0, GROUND, BACK + 60.0, 3)
	st.manhole(330.0, GROUND, -90.0)
	st.manhole(430.0, GROUND, -90.0, 12.0, true)
	# 거리
	var a: Array = st.pole(900.0, GROUND, -200.0, {"h": 330.0})
	var b: Array = st.pole(1560.0, GROUND, -215.0, {"h": 325.0, "can": false, "lean": -4.0})
	st.wires(a, b, 34.0)
	st.lamp_post(960.0, GROUND, -120.0, 1.0, {})
	st.fence(850.0, 1570.0, GROUND, -230.0, {"holes": [[1130.0, 34.0]], "lean": 3})
	st.car(1050.0, GROUND, -70.0, 1.0, 0)
	st.car(1290.0, GROUND, -80.0, -1.0, 1)
	st.truck(1500.0, GROUND, -90.0, 1.0)
	# 정문
	st.lamp_post(1700.0, GROUND, -190.0, 1.0, {"power": 900.0, "arm": 50.0})
	st.booth(1830.0, GROUND, -190.0)
	st.boom_gate(1920.0, GROUND, -60.0, 1.0, 190.0)
	st.gate(1960.0, 2300.0, GROUND, -200.0, {"gap": 90.0, "lamp": 30.0})
	st.jersey(2180.0, GROUND, -70.0, 46.0, 8.0)
	st.jersey(2290.0, GROUND, -60.0, 46.0, -4.0)
	st.tripod_lamp(2420.0, GROUND, -90.0, Vector3(2580.0, 560.0, -230.0), {"plug": st.generator(2350.0, GROUND, -110.0)})
	st.fence(2325.0, 2660.0, GROUND, -230.0, {"coil": false})
	# 진열대의 등
	lamp(Vector3(230.0, 500.0, -120.0), 1.3)
	lamp(Vector3(1180.0, 540.0, -100.0), 1.5)
	lamp(Vector3(1960.0, 540.0, -120.0), 1.3)
	lamp(Vector3(2380.0, 540.0, -120.0), 1.1, Vector3(-160.0, -430.0, 420.0))
