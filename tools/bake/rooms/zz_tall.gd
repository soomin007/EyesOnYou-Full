extends "res://tools/bake/rooms/zz_show.gd"

# 진열용 방. 감시탑의 실제 발판 자리에 철탑과 정비 참과 둥지와 관제실을 세워 본다. 방의 y 에서 1780 을 뺀 자리다(땅 2380 이 600 이 된다).
# 세로로 긴 방은 눈이 카메라를 따라 오르내려야 하는데 지금 굽는 도구의 눈높이는 방에 하나뿐이다. 그래서 여기서는 눈높이를 환경 변수로 바꿔 가며 토막을 따로 굽는다.
#     TALL_EYE=-1300 python tools/bake/bake.py shoot zz_tall --res 0.5 --spp 0.5

const Street: GDScript = preload("res://tools/bake/parts/Street.gd")

func wide() -> float:
	return 1280.0

func _eye() -> float:
	var e: String = OS.get_environment("TALL_EYE")
	return float(e) if e != "" else -1300.0

func setting() -> Dictionary:
	var o: Dictionary = super.setting()
	o["eye_y"] = _eye()
	return o

func layers() -> Array:
	return [{"name": "wall", "see": L.WALL, "par": 0.0, "box": Rect2(-24.0, _eye() - 400.0, 1328.0, 800.0), "scale": 2.0, "spp": 48}]

func show() -> void:
	var st: RefCounted = Street.new(k)
	st.road(-60.0, 1340.0, GROUND, BACK - 60.0)
	# 탑과 그 속의 계단, 꼭대기의 관제실
	var t: Dictionary = st.tower(620.0, -1440.0, GROUND, -150.0, {"low": 250.0, "high": 172.0, "depth": 0.34, "leg": 7.0, "panels": 9})
	st.switchback(620.0, -1440.0, GROUND, -150.0)
	st.control_room(620.0, -1467.0, -150.0, {"r": 140.0, "walk": 28.0, "head": 112.0})
	# 발판. [가운데 x, 방의 y, 너비]
	for e in [[560, 2255, 280], [640, 2125, 360], [540, 1995, 240], [660, 1905, 240], [540, 1775, 240], [640, 1685, 280], [560, 1555, 320], [720, 1425, 240], [640, 1335, 400], [540, 1205, 240], [680, 1115, 240],
			[560, 985, 240], [640, 895, 400], [540, 765, 240], [640, 675, 360], [560, 545, 240], [620, 415, 240], [620, 325, 320]]:
		var c: float = float(e[0])
		var h: float = float(e[2]) * 0.5
		st.landing(c - h, c + h, float(e[1]) - 12.0 - 1780.0, t, 6.4, {"rail": 33.0} if h > 150.0 else {})
	# 탑 바깥으로 나간 발판. 왼쪽 넷은 비계가 받치고, 오른쪽 하나는 다리에서 올라온 빗재가 받친다(방에는 없는 자리다)
	st.scaffold(84.0, 416.0, GROUND, [[203.0, 190.0, 410.0], [113.0, 100.0, 300.0], [-17.0, 190.0, 410.0], [-107.0, 90.0, 310.0]], -60.0, 6.4, {"tie": 400.0})
	st.landing(800.0, 960.0, -170.0, t)
	# 둥지
	st.nest(1150.0, 700.0 - 12.0 - 1780.0, GROUND, -44.0, 6.4, {"dir": -1.0})
	st.nest(1150.0, 1900.0 - 12.0 - 1780.0, GROUND, -44.0, 6.4, {"mast": false, "dir": -1.0})
	st.nest(120.0, 1000.0 - 12.0 - 1780.0, GROUND, -44.0)
	st.nest(120.0, 1470.0 - 12.0 - 1780.0, GROUND, -44.0, 6.4, {"mast": false})
