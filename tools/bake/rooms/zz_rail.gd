extends "res://tools/bake/rooms/zz_show.gd"

# 진열용 방. 폐역과 터널과 환승홀의 부품

const Rail: GDScript = preload("res://tools/bake/parts/Rail.gd")

func outdoor() -> bool:
	return false

func wide() -> float:
	return 3400.0

func show() -> void:
	var rl: RefCounted = Rail.new(k)
	var top: float = 150.0
	# 천장과 바닥
	k.solid(Vector3(-60.0, top - 80.0, BACK - 260.0), Vector3(3460.0, top, 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "b": Vector4(150.0, 100.0, 0.9, 0.8)}, {"sides": "b"})
	# 폐역: 타일 벽과 모자이크, 승강장
	wall(-60.0, 700.0, Kit.M.TILE, {"tint": Color(0.46, 0.45, 0.40), "b": Vector4(0.0, 0.0, 0.9, 0.35)}, top)
	rl.roundel(250.0, 350.0, BACK, 52.0, {"band": 190.0})
	rl.platform(-60.0, 700.0, 520.0, 600.0, BACK, 6.4, {"holes": [180.0, 520.0], "tile": 1})
	rl.column(470.0, top, 520.0, -150.0)
	rl.bench(330.0, 520.0, -190.0)
	rl.dead_tube(160.0, 196.0, -150.0, top)
	rl.dead_tube(330.0, 200.0, -150.0, top, 42.0, true)
	rl.work_lights([Vector3(-40.0, 180.0, -90.0), Vector3(90.0, 186.0, -90.0), Vector3(300.0, 182.0, -90.0), Vector3(560.0, 188.0, -90.0)], [1, 3], {"power": 260.0})
	ground(-60.0, 3460.0, Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "b": Vector4(150.0, 0.0, 1.0, 0.8)}, 604.0)
	# 터널: 선로, 뼈대, 광고판, 신호등, 통로
	wall(700.0, 1040.0, Kit.M.CONCRETE, {"tint": Parts.CONC, "b": Vector4(140.0, 100.0, 0.9, 0.8)}, top)
	k.block(Vector3(1040.0, top, BACK - 40.0), Vector3(1168.0, 490.0, BACK), Kit.M.CONCRETE, {"tint": Parts.CONC, "b": Vector4(140.0, 100.0, 0.9, 0.8)})
	rl.portal(1104.0, 600.0, BACK, 40.0, 46.0, 90.0, {"tint": Parts.CONC})
	wall(1168.0, 1240.0, Kit.M.CONCRETE, {"tint": Parts.CONC, "b": Vector4(140.0, 100.0, 0.9, 0.8)}, top)
	k.block(Vector3(980.0, 420.0, BACK - 300.0), Vector3(1240.0, 620.0, BACK - 260.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK})
	rl.bulb(Vector3(1090.0, 500.0, BACK - 200.0), 4.0, 90.0, {"shine": 7.0})
	rl.haunch(700.0, 1240.0, top, BACK, 80.0, {"tint": Parts.CONC})
	rl.rib(716.0, top, 600.0, BACK, {"r": 80.0})
	rl.rib(1010.0, top, 600.0, BACK, {"r": 80.0})
	rl.rib(1200.0, top, 600.0, BACK, {"r": 80.0, "steel": true})
	rl.ad_frame(866.0, 330.0, BACK, 96.0, 48.0)
	rl.cables(730.0, 1240.0, 440.0, BACK)
	rl.semaphore(960.0, 600.0, -190.0, 120.0)
	rl.track(600.0, 2660.0, 600.0, 6.4 - rl.CAR_Z, {"third": true})
	rl.fragment(740.0, 900.0, 505.0, 600.0, -80.0)
	rl.bulkhead(Vector3(790.0, 240.0, BACK), 9.0, 160.0, 50.0)
	# 환승홀: 객차와 갱구
	wall(1240.0, 2652.0, Kit.M.TILE, {"tint": Color(0.40, 0.40, 0.36), "b": Vector4(0.0, 0.0, 1.0, 0.45)}, top)
	rl.carriage(1580.0, 594.4, 6.4, {"foggy": [3], "open": [1]})
	rl.gangway(1892.0, 1910.0, 594.4, 6.4, true)
	rl.carriage(1910.0 + 312.0, 594.4, 6.4, {"power": 0.0})
	rl.adit(2790.0, 604.0, BACK, 92.0)
	rl.bored(3150.0, 604.0, BACK, 116.0)
	k.block(Vector3(2928.0, top, BACK - 40.0), Vector3(3460.0, 352.0, BACK), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "b": Vector4(130.0, 90.0, 0.9, 0.8)})
	wall(2928.0, 2992.0, Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "b": Vector4(130.0, 90.0, 0.9, 0.8)}, 350.0, 604.0)
	wall(3308.0, 3460.0, Kit.M.TILE, {"tint": Color(0.40, 0.40, 0.36), "b": Vector4(0.0, 0.0, 1.0, 0.60)}, top, 604.0)
	k.block(Vector3(2640.0, top, BACK - 40.0), Vector3(2930.0, 412.0, BACK), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "b": Vector4(140.0, 100.0, 0.9, 0.8)})
	rl.stairs(1300.0, 600.0, BACK, BACK + 110.0, 40, 1.0, {"blocked": true})
	lamp(Vector3(330.0, 420.0, -150.0), 0.7)
	lamp(Vector3(960.0, 440.0, -150.0), 0.9)
	lamp(Vector3(1600.0, 520.0, -20.0), 0.8)
	lamp(Vector3(2200.0, 520.0, -20.0), 0.9)
	lamp(Vector3(2800.0, 520.0, -200.0), 0.9)
	lamp(Vector3(3150.0, 480.0, -220.0), 1.2, Vector3(150.0, -170.0, 420.0))
