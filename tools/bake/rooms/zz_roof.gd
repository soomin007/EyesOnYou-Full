extends "res://tools/bake/rooms/zz_show.gd"

# 진열용 방. 옥상, 감시탑, 주차장의 부품

const Street: GDScript = preload("res://tools/bake/parts/Street.gd")

func beyond(s: RefCounted) -> void:
	s.trees(-40.0, 420.0, 610.0, 80.0, 0.62, {"seed": 7})
	s.silo(720.0, 650.0, 330.0, 0.62)

func show() -> void:
	var st: RefCounted = Street.new(k)
	var ng: RefCounted = Night.new(k, GROUND)
	# 옥상
	ground(-60.0, 1200.0, Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "b": Vector4(140.0, 90.0, 0.6, 0.9), "r": 2.0})
	st.parapet(-60.0, 1200.0, GROUND, BACK - 16.0, BACK, {"spout": [330.0]})
	st.machine_room(60.0, 260.0, GROUND, BACK + 10.0, BACK + 120.0, {"door": 110.0, "power": 240.0, "vent": 205.0, "lit": 0.5, "ladder": 238.0})
	st.water_tank(420.0, GROUND, -150.0)
	st.roof_unit(600.0, GROUND, -190.0)
	st.aircon(720.0, GROUND, -200.0)
	st.aircon(760.0, GROUND, -198.0, {"dir": -1.0, "pipe": 0.0})
	# 감시탑의 꼭대기
	st.control_room(960.0, 330.0, -120.0)
	st.tower(960.0, 350.0, GROUND, -120.0, {"low": 88.0, "high": 74.0})
	# 지하 주차장
	k.solid(Vector3(1240.0, -40.0, BACK - 60.0), Vector3(2700.0, 40.0, 40.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "b": Vector4(130.0, 90.0, 0.7, 0.8)}, {"sides": "b"})
	wall(1240.0, 2700.0, Kit.M.CONCRETE, {"tint": Parts.CONC, "b": Vector4(120.0, 90.0, 0.8, 0.6)}, 40.0)
	ground(1200.0, 2700.0, Kit.M.FLOOR, {"tint": Color(0.17, 0.168, 0.162), "b": Vector4(130.0, 0.45, 0.0, 0.0), "r": 2.0})
	st.duct(1260.0, 2100.0, 150.0, -190.0, -120.0, 46.0, 40.0)
	st.hung_deck(1420.0, 1700.0, 330.0, 40.0)
	st.bays(1290.0, 4, 104.0, GROUND, BACK + 6.0, -36.0, ["12", "13", "14", "15"])
	for i in 4:
		st.wheel_stop(1342.0 + 104.0 * float(i), GROUND, BACK + 34.0)
	st.car(1550.0, GROUND, -110.0, 1.0, 0, {"tint": Color(0.115, 0.108, 0.100), "blocks": true, "rust": 0.6})
	st.bulkhead(Vector3(1330.0, 250.0, BACK), 8.0, 90.0, 60.0)
	st.bulkhead(Vector3(1790.0, 250.0, BACK), 8.0, 90.0, 60.0)
	st.ramp(2330.0, 40.0, GROUND, -20.0 - 190.0 + 40.0)
	st.bulkhead(Vector3(2580.0, 260.0, BACK), 8.0, 90.0, 60.0)
	ng.moonlight(Vector3(600.0, 560.0, -120.0), Vector3(0.45, -0.75, 0.55), 0.10, 2)
	lamp(Vector3(230.0, 520.0, -120.0), 1.2)
	lamp(Vector3(640.0, 520.0, -140.0), 1.2)
	lamp(Vector3(1560.0, 520.0, -120.0), 1.1)
	lamp(Vector3(2330.0, 420.0, -120.0), 1.4)
