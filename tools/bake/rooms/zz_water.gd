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
	# 하수도의 천장. 빗물받이와 맨홀의 자리를 비워 둔다
	for e in [[-60.0, 96.0, -300.0, 9.0], [96.0, 204.0, -300.0, -222.0], [96.0, 204.0, -150.0, 9.0], [204.0, 687.0, -300.0, 9.0], [687.0, 713.0, -300.0, -153.0], [687.0, 713.0, -127.0, 9.0], [713.0, 1640.0, -300.0, 9.0]]:
		k.solid(Vector3(float(e[0]), top - 60.0, float(e[2])), Vector3(float(e[1]), top, float(e[3])), Kit.M.CONCRETE, conc, {"sides": "b"})
	wt.drain_grate(102.0, 198.0, top, -216.0, -156.0, {"up": 60.0, "power": 6000.0})
	wt.light_well(700.0, top, -140.0, 13.0, {"power": 9000.0, "group": 2})
	wall(-60.0, 402.0, Kit.M.CONCRETE, conc, top)
	wall(598.0, 746.0, Kit.M.BRICK, brick, top)
	k.block(Vector3(402.0, top, BACK - 40.0), Vector3(598.0, 484.0, BACK), Kit.M.BRICK, brick)
	# 물길 옆의 마른 턱과 물
	k.solid(Vector3(-60.0, 562.0, BACK), Vector3(262.0, 700.0, -104.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.9, "r": 2.4, "wear": 0.8, "b": Vector4(150.0, 0.0, 0.9, 0.9), "takes": true})
	k.mark(Kit.K.MOSS, Vector3(100.0, 578.0, -104.0), Vector2(162.0, 17.0), Kit.F.WALL, Water.MOSSY, 0.9, Vector4(1.0, 0.8, 0.0, 0.0))
	wt.water(-60.0, 1640.0, 592.0, BACK, 8.0, {"wall": BACK, "flow": 0.5, "foam": 0.25})
	wt.pipe_mouth(40.0, 440.0, BACK, 17.0, {"mat": Kit.M.IRON, "flap": 24.0, "out": 10.0})
	wt.pipe_mouth(326.0, 440.0, BACK, 30.0, {"drip": 592.0})
	wt.brick_arch(500.0, 600.0, BACK, 64.0, 18.0, 170.0)
	wt.ledge(606.0, 772.0, 470.0, BACK, 6.4, {"broken": true})
	wt.rungs(640.0, 200.0, 460.0, BACK)
	# 합류정
	var cx: float = 946.0
	for e in [[762.0, 1130.0, top, 176.0], [762.0, 1130.0, 524.0, GROUND], [746.0, 772.0, top, GROUND], [1120.0, 1210.0, top, GROUND]]:
		k.block(Vector3(float(e[0]), float(e[2]), BACK - 40.0), Vector3(float(e[1]), float(e[3]), BACK), Kit.M.BRICK, brick)
	wt.confluence(cx, 350.0, BACK, 150.0, {"fall": 592.0})
	k.block(Vector3(1210.0, top, BACK - 40.0), Vector3(1330.0, 380.0, BACK), Kit.M.CONCRETE, conc)
	k.block(Vector3(1210.0, 500.0, BACK - 40.0), Vector3(1330.0, GROUND, BACK), Kit.M.CONCRETE, conc)
	wt.bore(1270.0, 440.0, BACK, 40.0)
	wall(1330.0, 1660.0, Kit.M.CONCRETE, conc, top)
	wt.ledge(1206.0, 1336.0, 486.0, BACK, -120.0, {"lip": false})
	wt.trash_rack(1400.0, 1560.0, 420.0, 640.0, -120.0, {"junk": 588.0})
	# 펌프장
	ground(1640.0, 3060.0, Kit.M.FLOOR, {"tint": Color(0.17, 0.168, 0.162), "b": Vector4(120.0, 0.35, 0.0, 0.0), "r": 2.0})
	wall(1660.0, 3060.0, Kit.M.CONCRETE, {"tint": Parts.CONC, "b": Vector4(130.0, 90.0, 0.8, 0.6)}, top)
	var out: Vector3 = wt.pump(1850.0, 584.0, -150.0, {"up": 330.0})
	wt.main_pipe([out, Vector3(out.x, 280.0, out.z), Vector3(2500.0, 280.0, out.z), Vector3(2500.0, top, out.z)], 21.0, 600.0, {"wall": BACK})
	wt.gauge_board(2110.0, 600.0, BACK)
	wt.main_pipe([Vector3(2262.0, 600.0, -60.0), Vector3(2262.0, 520.0, -60.0), Vector3(2580.0, 520.0, -60.0), Vector3(2580.0, 600.0, -60.0)], 24.0, 600.0, {"joint": 130.0})
	wt.gate_valve(Vector3(2350.0, 520.0, -60.0), 24.0)
	wt.pipe_walk(2392.0, 2556.0, 470.0, 520.0, -60.0, 24.0)
	wt.sluice(2700.0, 600.0, -150.0, 84.0, 84.0, {"water": 594.0})
	wt.headwall(2850.0, 3000.0, 500.0, 600.0, BACK, 6.4)
	var low := Vector3(120.0, -170.0, 420.0)
	lamp(Vector3(330.0, 470.0, -200.0), 0.6, low)
	lamp(Vector3(946.0, 380.0, -200.0), 1.3, low)
	lamp(Vector3(1480.0, 480.0, -160.0), 0.9, low)
	lamp(Vector3(1850.0, 520.0, -120.0), 1.0)
	lamp(Vector3(2620.0, 480.0, -120.0), 1.0)
	wt.bulkhead(Vector3(566.0, 446.0, BACK), 8.0, 130.0, 60.0, {"group": 2})
