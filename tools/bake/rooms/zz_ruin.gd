extends "res://tools/bake/rooms/zz_show.gd"

# 진열용 방. 철거 현장의 부품

const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")
const Street: GDScript = preload("res://tools/bake/parts/Street.gd")

func wide() -> float:
	return 3060.0

func beyond(s: RefCounted) -> void:
	s.crane(560.0, 640.0, 470.0, 330.0, 0.62, -1.0)
	s.works(1500.0, 1960.0, 640.0, 190.0, 0.62, {"seed": 4})

func show() -> void:
	var rn: RefCounted = Ruin.new(k)
	var st: RefCounted = Street.new(k)
	st.road(-60.0, 3120.0, 600.0, -420.0, 9.0, {"mat": Kit.M.GRAVEL, "tint": Color(0.092, 0.080, 0.066), "b": Vector4(0.24, 5.4, 0.20, 0.0)})
	# 구멍 난 벽과 층의 단면
	rn.torn_wall(-60.0, 230.0, 60.0, 602.0, -230.0, 96.0, 360.0, 92.0)
	rn.cutaway(250.0, 730.0, 602.0, -240.0, -108.0)
	rn.rubble(560.0, 602.0, -66.0, 128.0, 44.0)
	rn.stump(812.0, 330.0, 602.0, -170.0, 14.0)
	rn.stump(930.0, 430.0, 602.0, -170.0, 14.0, {"tint": Parts.CONC_DARK * 0.7})
	rn.remnant(770.0, 900.0, 470.0, 602.0, -70.0)
	rn.chunk(Vector3(1000.0, 602.0, -40.0), Vector3(26.0, 14.0, 20.0), {"bars": 3})
	rn.chunk(Vector3(1046.0, 602.0, -84.0), Vector3(17.0, 11.0, 14.0))
	st.tripod_lamp(690.0, 600.0, -34.0, Vector3(420.0, 400.0, -220.0), {"power": 2600.0})
	# 캐노피와 파쇄기
	var low: float = rn.canopy(1180.0, 1760.0, 236.0, 600.0, -210.0, -14.0)
	rn.crusher(1450.0, 600.0, -120.0)
	st.shade_lamp(Vector3(1420.0, 316.0, -70.0), 17.0, 2600.0, 316.0 - low - 10.0, {"rope": true})
	rn.truss_walk(1220.0, 1340.0, 360.0, -52.0, 6.4, {"hang": low})
	rn.rubble(1090.0, 602.0, -90.0, 92.0, 58.0, {"seed": 8})
	rn.plate_bridge(1900.0, 2050.0, 530.0, 600.0, -56.0)
	rn.rubble(1980.0, 602.0, -110.0, 120.0, 52.0, {"seed": 2, "brick": 1.0})
	# 가림막과 뜯긴 벽돌 벽
	rn.hoarding(2110.0, 2500.0, 600.0, -150.0, {"gone": [3], "bent": [7]})
	rn.torn_wall(2520.0, 2860.0, 120.0, 602.0, -200.0, 2690.0, 380.0, 96.0, {"brick": true})
	rn.stub_wall(2872.0, 3060.0, 200.0, 602.0, -210.0, 1)
	rn.rubble(2700.0, 602.0, -150.0, 88.0, 30.0, {"seed": 12, "brick": 1.6, "bars": 2})
	lamp(Vector3(80.0, 420.0, -220.0), 1.0)
	lamp(Vector3(470.0, 420.0, -230.0), 0.45, Vector3(-60.0, 60.0, 460.0))
	lamp(Vector3(960.0, 500.0, -80.0), 0.9)
	lamp(Vector3(1980.0, 520.0, -80.0), 1.1)
	lamp(Vector3(2420.0, 500.0, -150.0), 1.0)
	lamp(Vector3(2800.0, 440.0, -190.0), 1.0)
