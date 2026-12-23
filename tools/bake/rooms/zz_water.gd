extends "res://tools/bake/rooms/zz_show.gd"

# 진열용 방. 하수도와 펌프장의 부품

const Water: GDScript = preload("res://tools/bake/parts/Water.gd")

func outdoor() -> bool:
	return false

func wide() -> float:
	return 3000.0

func show() -> void:
	var wt: RefCounted = Water.new(k)
	var top: float = 130.0
	var brick: Dictionary = {"tint": Water.BRICK, "b": Vector4(0.0, 0.0, 0.9, 0.7), "seed": 37}
	var conc: Dictionary = {"tint": Parts.CONC_DARK, "b": Vector4(130.0, 90.0, 0.9, 0.9)}
	# 하수도: 천장(빗물받이와 맨홀을 비워 둔다), 벽, 물
	for e in [[-60.0, 230.0], [350.0, 1640.0]]:
		k.block(Vector3(float(e[0]), top - 60.0, BACK - 60.0), Vector3(float(e[1]), top, 9.0), Kit.M.CONCRETE, conc)
	k.block(Vector3(230.0, top - 60.0, BACK - 60.0), Vector3(350.0, top, -170.0), Kit.M.CONCRETE, conc)
	k.block(Vector3(230.0, top - 60.0, -90.0), Vector3(350.0, top, 9.0), Kit.M.CONCRETE, conc)
	wt.drain_grate(236.0, 344.0, top, -164.0, -96.0, {"up": 60.0, "power": 5200.0})
	wall(-60.0, 402.0, Kit.M.CONCRETE, conc, top)
	wall(598.0, 746.0, Kit.M.BRICK, brick, top)
	k.block(Vector3(402.0, top, BACK - 40.0), Vector3(598.0, 484.0, BACK), Kit.M.BRICK, brick)
	wt.brick_arch(500.0, 600.0, BACK, 64.0, 18.0, 170.0)
	wt.pipe_mouth(130.0, 440.0, BACK, 30.0, {"drip": 590.0})
	wt.pipe_mouth(330.0, 500.0, BACK, 17.0, {"mat": Kit.M.IRON, "flap": 24.0, "out": 10.0})
	wt.ledge(600.0, 760.0, 470.0, BACK, 6.4, {"broken": true})
	wt.water(-60.0, 1640.0, 592.0, BACK, 8.0, {"wall": BACK, "flow": 0.5, "foam": 0.25})
	wt.rungs(660.0, 200.0, 460.0, BACK)
	# 합류정
	var cx: float = 930.0
	k.block(Vector3(746.0, top, BACK - 40.0), Vector3(1114.0, 176.0, BACK), Kit.M.BRICK, brick)
	k.block(Vector3(746.0, 524.0, BACK - 40.0), Vector3(1114.0, GROUND, BACK), Kit.M.BRICK, brick)
	wt.confluence(cx, 350.0, BACK, 150.0, {"fall": 590.0})
	k.block(Vector3(746.0, 176.0, BACK - 40.0), Vector3(756.0, 524.0, BACK), Kit.M.BRICK, brick)
	k.block(Vector3(1104.0, 176.0, BACK - 40.0), Vector3(1114.0, 524.0, BACK), Kit.M.BRICK, brick)
	wall(1114.0, 1200.0, Kit.M.BRICK, brick, top)
	k.block(Vector3(1200.0, top, BACK - 40.0), Vector3(1320.0, 380.0, BACK), Kit.M.CONCRETE, conc)
	k.block(Vector3(1200.0, 500.0, BACK - 40.0), Vector3(1320.0, GROUND, BACK), Kit.M.CONCRETE, conc)
	wt.bore(1260.0, 440.0, BACK, 40.0)
	wall(1320.0, 1660.0, Kit.M.CONCRETE, conc, top)
	wt.ledge(1200.0, 1330.0, 486.0, BACK, -120.0, {"lip": false})
	# 펌프장
	ground(1640.0, 3060.0, Kit.M.FLOOR, {"tint": Color(0.17, 0.168, 0.162), "b": Vector4(120.0, 0.35, 0.0, 0.0), "r": 2.0})
	wall(1660.0, 3060.0, Kit.M.CONCRETE, {"tint": Parts.CONC, "b": Vector4(130.0, 90.0, 0.8, 0.6)}, top)
	wt.trash_rack(1400.0, 1560.0, 420.0, 640.0, -120.0, {"junk": 588.0})
	var out: Vector3 = wt.pump(1850.0, 584.0, -150.0, {"up": 330.0})
	wt.main_pipe([out, Vector3(out.x, 280.0, out.z), Vector3(2480.0, 280.0, out.z)], 21.0, 600.0, {"saddle": false})
	wt.gauge_board(2130.0, 600.0, BACK)
	wt.main_pipe([Vector3(2240.0, 520.0, -60.0), Vector3(2560.0, 520.0, -60.0)], 24.0, 600.0, {"joint": 130.0})
	wt.gate_valve(Vector3(2300.0, 520.0, -60.0), 24.0)
	wt.pipe_walk(2360.0, 2560.0, 470.0, 520.0, -60.0, 24.0)
	wt.sluice(2700.0, 600.0, -150.0, 84.0, 84.0, {"water": 594.0})
	wt.headwall(2850.0, 3000.0, 500.0, 600.0, BACK, 6.4)
	lamp(Vector3(170.0, 480.0, -200.0), 0.7)
	lamp(Vector3(930.0, 420.0, -200.0), 1.3)
	lamp(Vector3(1480.0, 480.0, -160.0), 0.9)
	lamp(Vector3(1850.0, 520.0, -120.0), 1.0)
	lamp(Vector3(2620.0, 480.0, -120.0), 1.0)
