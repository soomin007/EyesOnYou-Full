extends "res://tools/bake/rooms/zz_show.gd"

# 진열용 방. 폐쇄 지하철 세 방의 실제 발판 높이에 부품을 세워 본다.
# 왼쪽은 선로에서 162px 위에 남은 승강장 조각(subway_1), 가운데는 92px 높이의 승강장(subway_0), 오른쪽은 지붕이 212px 위에 있는 객차(subway_2)다.

const Rail: GDScript = preload("res://tools/bake/parts/Rail.gd")

func outdoor() -> bool:
	return false

func wide() -> float:
	return 2640.0

func show() -> void:
	var rl: RefCounted = Rail.new(k)
	var top: float = 150.0
	k.solid(Vector3(-60.0, top - 80.0, BACK - 260.0), Vector3(LONG + 60.0, top, 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "b": Vector4(150.0, 100.0, 0.9, 0.8)}, {"sides": "b"})
	ground(-60.0, LONG + 60.0, Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.6, "b": Vector4(150.0, 0.0, 1.0, 0.8)}, 604.0)
	# subway_1: 끊어진 승강장 조각과 선로
	wall(-60.0, 700.0, Kit.M.CONCRETE, {"tint": Parts.CONC, "b": Vector4(140.0, 100.0, 0.9, 0.8)}, top)
	rl.track(-60.0, 700.0, 600.0, -150.0, {"third": true})
	rl.fragment(40.0, 600.0, 438.0, 600.0, -84.0)
	rl.bulkhead(Vector3(330.0, 300.0, BACK), 9.0, 160.0, 90.0)
	# subway_0: 승강장
	wall(700.0, LONG + 60.0, Kit.M.TILE, {"tint": Color(0.46, 0.45, 0.40), "b": Vector4(0.0, 0.0, 0.9, 0.35)}, top)
	rl.platform(760.0, 1020.0, 508.0, 600.0, BACK, 6.4, {"tile": 1})
	rl.column(890.0, top, 508.0, -150.0)
	# subway_2: 높은 선로 위의 객차
	rl.viaduct(1240.0, LONG + 60.0, 510.0, 600.0)
	rl.carriage(1700.0, 510.0, 6.4, {"long": 700.0, "foggy": [3], "open": [1]})
	rl.stand(1630.0, 1690.0, 488.0, 600.0, -34.0, 6.4)
	rl.stand(2080.0, 2180.0, 540.0, 600.0, -30.0, 6.4)
	rl.work_lights([Vector3(740.0, 180.0, -90.0), Vector3(960.0, 186.0, -90.0), Vector3(1180.0, 182.0, -90.0), Vector3(2240.0, 188.0, -90.0), Vector3(2560.0, 182.0, -90.0)], [1, 3], {"power": 260.0})
	lamp(Vector3(1180.0, 440.0, -60.0), 0.6, Vector3(120.0, -170.0, 420.0))
	lamp(Vector3(2260.0, 470.0, -60.0), 0.7, Vector3(120.0, -170.0, 420.0))
