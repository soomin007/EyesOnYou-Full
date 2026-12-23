extends "res://tools/bake/rooms/zz_show.gd"

# 진열용 방. 네 부품 파일의 큰 물건(철망, 벽돌 아치, 펌프, 전동차)을 한 방에 세워 크기와 밝기와 굽는 시간이 서로 맞는지 본다.

const Street: GDScript = preload("res://tools/bake/parts/Street.gd")
const Rail: GDScript = preload("res://tools/bake/parts/Rail.gd")
const Water: GDScript = preload("res://tools/bake/parts/Water.gd")
const Ruin: GDScript = preload("res://tools/bake/parts/Ruin.gd")

func beyond(s: RefCounted) -> void:
	s.silo(300.0, 650.0, 300.0, 0.62)
	s.trees(480.0, 900.0, 616.0, 70.0, 0.62, {"seed": 12})

func show() -> void:
	var st: RefCounted = Street.new(k)
	var rl: RefCounted = Rail.new(k)
	var wt: RefCounted = Water.new(k)
	var ru: RefCounted = Ruin.new(k)
	# 길과 철망
	st.road(-60.0, 700.0, GROUND, BACK - 60.0)
	st.fence(-60.0, 640.0, GROUND, -200.0, {"holes": [[330.0, 34.0]]})
	st.lamp_post(130.0, GROUND, -120.0, 1.0, {})
	st.car(520.0, GROUND, -80.0, -1.0, 0)
	# 벽돌 건물의 모서리와 물길의 아치
	ground(700.0, LONG + 60.0, Kit.M.FLOOR, {"tint": Color(0.17, 0.168, 0.162), "b": Vector4(120.0, 0.40, 0.0, 0.0), "r": 2.0})
	var brick: Dictionary = wt.skin(Color(0.140, 0.093, 0.076), Vector4(0.0, 0.0, 0.9, 0.7))
	wt.wall_with(660.0, 1040.0, 40.0, GROUND, BACK, Kit.M.BRICK, brick, [wt.brick_arch(850.0, GROUND, BACK, 64.0, 18.0, 170.0, {"skin": brick})])
	st.downpipe(990.0, 60.0, GROUND, BACK)
	ru.rubble(720.0, GROUND, -120.0, 46.0, 26.0, {"brick": 1.0})
	# 펌프와 큰 관
	k.solid(Vector3(1000.0, 40.0, BACK - 60.0), Vector3(LONG + 60.0, 150.0, 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "b": Vector4(150.0, 100.0, 0.9, 0.8)}, {"sides": "b"})
	var conc: Dictionary = wt.skin(Parts.CONC, Vector4(130.0, 90.0, 0.8, 0.6))
	wt.wall_with(1040.0, 1600.0, 150.0, GROUND, BACK, Kit.M.CONCRETE, conc, [wt.bore(1546.0, 340.0, BACK, 24.0, {"skin": conc}), wt.bore(1420.0, 520.0, BACK, 34.0, {"skin": conc})])
	var out: Vector3 = wt.pump(1190.0, 584.0, -150.0, {"up": 330.0})
	wt.main_pipe([out, Vector3(out.x, 270.0, out.z), Vector3(1500.0, 270.0, out.z), Vector3(1500.0, 150.0, out.z)], 21.0, GROUND, {"wall": BACK})
	st.shelf(1330.0, 1500.0, 430.0, BACK, 6.4)
	wt.bulkhead(Vector3(1330.0, 350.0, BACK), 8.0, 130.0, 60.0, {"group": 2})
	# 역의 벽과 전동차
	wall(1600.0, LONG + 60.0, Kit.M.TILE, {"tint": Color(0.46, 0.45, 0.40), "b": Vector4(0.0, 0.0, 0.9, 0.40)}, 150.0)
	rl.track(1560.0, LONG + 60.0, GROUND, 6.4 - rl.CAR_Z, {"third": true})
	rl.carriage(2140.0, 594.4, 6.4, {"foggy": [3], "open": [1]})
	rl.roundel(1720.0, 350.0, BACK, 46.0, {"band": 150.0})
	rl.work_lights([Vector3(1640.0, 176.0, -90.0), Vector3(1860.0, 184.0, -90.0), Vector3(2110.0, 180.0, -90.0), Vector3(2420.0, 186.0, -90.0)], [1, 3], {"power": 260.0})
	lamp(Vector3(860.0, 500.0, -160.0), 1.0)
	lamp(Vector3(1190.0, 520.0, -120.0), 1.0, Vector3(120.0, -170.0, 420.0))
	lamp(Vector3(1960.0, 470.0, -120.0), 0.7, Vector3(120.0, -170.0, 420.0))
