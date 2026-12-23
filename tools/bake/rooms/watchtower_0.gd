extends RefCounted

# 감시탑(1막). 밤의 철책선 안쪽에 선 탑을 밑에서 꼭대기까지 올라간다. 하늘이 트인 방이다.
# 지금은 뼈대다. 회색 덩어리만 세워 하늘이 있는 세로 방의 원근과 이음매를 재는 데 썼다. 방을 맡은 사람은 여기서부터 짓는다. 규칙은 docs/design/baked_rooms.md 의 3장에 있다.
#     python tools/bake/bake.py shoot watchtower_0 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view watchtower_0 <그림.jpg> --cam "640,160;640,1150;640,2140"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")

const BACK: float = -260.0      # 뒷벽의 앞면
const EDGE: float = 9.0         # 바닥 앞 끝이 게임 면보다 나온 길이
const TOP: float = -600.0       # 짓는 가장 높은 곳. 카메라가 가장 높이 올라가도 화면에 끝이 들지 않는다

# 빛 묶음(비트). 빛줄기를 따로 구울 등은 저마다 한 자리를 쓴다
enum G { KEY = 1, LOW = 2, FILL = 4, MOON = 8 }

var k: RefCounted = null
var p: RefCounted = null
var map: Dictionary = MapData.room("route_watchtower", 0)
var gy: float = MapData.ground_y(map)      # 바닥의 높이

func setting() -> Dictionary:
	return {"view": Kit.view_of(map), "fog_lights": G.KEY | G.LOW, "fog": 0.0004}

func zones() -> Dictionary:
	return {
		"sky": {"scale": 1.0, "spp": 32, "far": 90000.0, "fog": 0.0, "together": 1.0},
		"far": {"scale": 2.6, "spp": 48, "far": 60000.0, "fog": 0.00004},      # 멀수록 해상도가 저절로 주므로, 집의 윤곽이 또렷하게 크게 적는다
		"near": {"scale": 1.9, "spp": 64}, "low": {"scale": 1.5, "spp": 64},
	}

# 등마다의 빛줄기
func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": [], "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	k.zone = "near"
	_outside()
	_tower()
	_decks()
	p.ground(map, BACK - 200.0, EDGE, {"drain": false})
	p.under(map, G.LOW, G.FILL, {"pipes": false})
	_lights()

# 하늘과 먼 도시와 땅. 지평선은 늘 눈높이에 있다. 밑에서는 건물이 하늘을 가리지만 높이 올라가면 도시가 눈 아래로 내려가고 지평선까지의 땅이 다 드러난다.
# 그래서 땅을 멀리까지 깔고, 하늘의 맨 아래 띠를 지평선 밑으로도 길게 내려 먼 땅과 하늘 사이에 까만 틈이 서지 않게 한다
func _outside() -> void:
	k.zone = "sky"
	for i in 8:
		var t: float = float(i) / 7.0
		var low: float = -38000.0 + 5000.0 * float(i) if i < 7 else 40000.0
		k.block(Vector3(-60000.0, -43000.0 + 5000.0 * float(i), -61000.0), Vector3(60000.0, low, -60000.0), Kit.M.GLOW, {"tint": Color(0.012 + 0.020 * t, 0.017 + 0.014 * t, 0.026), "b": Vector4(1.0, 0.0, 0.0, 0.0)})
	k.zone = "far"
	for i in 30:
		var x: float = -5200.0 + 400.0 * float(i)
		var h: float = 900.0 + 700.0 * absf(sin(float(i) * 2.13))
		# 위에서 내려다보면 지붕이 보이므로 먼 건물도 덩어리로 감싼다
		k.solid(Vector3(x, gy - h, -5200.0), Vector3(x + 290.0, gy, -4700.0 - 80.0 * float(i % 3)), Kit.M.CONCRETE, {"tint": Color(0.10, 0.11, 0.13)}, {"sides": "lrt"})
	k.solid(Vector3(-20000.0, gy, -30000.0), Vector3(21000.0, gy + 60.0, BACK - 204.0), Kit.M.CONCRETE, {"tint": Color(0.10, 0.10, 0.10)}, {"sides": "t"})
	k.zone = "near"

# 탑의 네 다리와 층마다의 가로대
func _tower() -> void:
	var paint: Dictionary = {"tint": Parts.STEEL, "wear": 0.5, "r": 0.4, "b": Vector4(0.9, 0.0, 0.0, 0.0)}
	for x in [470.0, 790.0]:
		for z in [-200.0, -70.0]:
			k.solid(Vector3(float(x) - 11.0, 300.0, float(z) - 11.0), Vector3(float(x) + 11.0, gy, float(z) + 11.0), Kit.M.PAINT, paint)
	var y: float = 330.0
	while y < gy - 100.0:
		for z in [-200.0, -70.0]:
			k.block(Vector3(481.0, y, float(z) - 3.0), Vector3(779.0, y + 9.0, float(z) + 3.0), Kit.M.PAINT, paint)
		y += 205.0

# 고정 발판. 윗면은 자료의 y 에서 12 위다. 발판마다 받침을 붙이는 일은 아직 하지 않았다
func _decks() -> void:
	for e in map["platforms"]:
		var c: Vector2 = e["pos"]
		var h: float = float(e.get("w", 220.0)) * 0.5
		if c.y - 12.0 > gy - 20.0:      # 바닥에 묻힌 것은 바닥이 대신한다
			continue
		k.mass(Vector3(c.x - h, c.y - 12.0, -120.0), Vector3(c.x + h, c.y + 12.0, 6.0))
		k.block(Vector3(c.x - h, c.y - 12.0, -120.0), Vector3(c.x + h, c.y + 12.0, 6.0), Kit.M.CONCRETE, {"tint": Parts.CONC})
		p.lip(c.x - h, c.x + h, c.y - 12.0, 3.0, 6.6, 0.14)
		k.close()

func _lights() -> void:
	for y in [560.0, 1160.0, 1760.0]:
		p.flood(Vector3(1010.0, float(y) - 260.0, -150.0), Vector3(640.0, float(y) + 300.0, -110.0), Vector2(34.0, 24.0), 1700.0, 16.0, 40.0, G.KEY)
	# 달빛. 온 방에 같은 쪽에서 온다
	k.rect_light(Vector3(-1500.0, -3200.0, 1800.0), Vector3(900.0, 0.0, 0.0), Vector3(0.0, 0.0, 900.0), Vector3(0.36, 0.80, -0.48), Color(0.70, 0.82, 1.0), 6.0, 70.0, 88.0, G.MOON)
