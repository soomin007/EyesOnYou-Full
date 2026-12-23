extends "res://tools/bake/rooms/zz_show.gd"

# 진열용 방. 감시탑의 실제 발판 자리에 철탑과 정비 참과 둥지와 관제실을 세워 본다. 방의 y 에서 1780 을 뺀 자리다(땅 2380 이 600 이 된다).
# 굽는 도구의 눈높이는 하나뿐이라, 보고 싶은 눈높이를 환경 변수로 골라 그 토막만 굽는다(Night.look_from).
#     TALL_EYE=-1300 python tools/bake/bake.py shoot zz_tall --res 0.5 --spp 0.3
#     python tools/bake/bake.py view zz_tall 그림.jpg --cam "640,440"

const Street: GDScript = preload("res://tools/bake/parts/Street.gd")

func wide() -> float:
	return 1280.0

func _eye() -> float:
	var e: String = OS.get_environment("TALL_EYE")
	return float(e) if e != "" else -1300.0

func setting() -> Dictionary:
	var o: Dictionary = super.setting()
	o["view"] = [640.0, 640.0, 440.0, 440.0]
	return o

func build(kit: RefCounted) -> void:
	super.build(kit)
	Night.look_from(kit, _eye())

# 하늘빛과 달빛을 보고 있는 높이에 맞춘다. 바탕의 하늘빛은 땅에 맞춘 것이라 탑의 허리에 걸린다
func glow() -> void:
	var at: float = _eye() + 190.0
	Street.new(k).skylight(0.0, 1280.0, at, 0.20)
	Night.new(k, GROUND).moonlight(Vector3(640.0, at, -100.0), Vector3(0.5, -0.8, 0.62), 0.22, 9)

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
