extends RefCounted

# 하수도의 둘째 방(1막). 위의 하수관에서 맨 밑의 배수로까지 떨어지듯 내려가는 수직 갱이다.
# 지금은 뼈대다. 회색 덩어리만 세워 세로 방의 원근과 이음매를 재는 데 썼다. 방을 맡은 사람은 여기서부터 짓는다. 규칙은 docs/design/baked_rooms.md 의 3장에 있다.
#     python tools/bake/bake.py shoot sewers_1 --res 0.5 --spp 0.2
#     python tools/bake/bake.py view sewers_1 <그림.jpg> --cam "640,160;640,1100;640,2040"

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")

const BACK: float = -260.0      # 뒷벽의 앞면
const EDGE: float = 9.0         # 바닥 앞 끝이 게임 면보다 나온 길이
const TOP: float = -420.0       # 짓는 가장 높은 곳. 카메라가 가장 높이 올라가도 화면에 끝이 들지 않는다

# 빛 묶음(비트). 빛줄기를 따로 구울 등은 저마다 한 자리를 쓴다
enum G { KEY = 1, SECOND = 2, THIRD = 4, FOURTH = 8, LOW = 16, FILL = 32 }

var k: RefCounted = null
var p: RefCounted = null
var map: Dictionary = MapData.room("route_sewers", 1)
var gy: float = MapData.ground_y(map)      # 바닥의 높이

func setting() -> Dictionary:
	return {"view": Kit.view_of(map), "fog_lights": G.LOW}

func zones() -> Dictionary:
	return {"near": {"scale": 1.9, "spp": 64}, "low": {"scale": 1.5, "spp": 64}}

# 층마다의 투광등: [자리, 겨눈 자리, 빛 묶음]
const FLOODS: Array = [
	[Vector3(930.0, 60.0, -150.0), Vector3(560.0, 640.0, -170.0), G.KEY],
	[Vector3(420.0, 660.0, -150.0), Vector3(820.0, 1240.0, -170.0), G.SECOND],
	[Vector3(900.0, 1240.0, -150.0), Vector3(520.0, 1800.0, -170.0), G.THIRD],
	[Vector3(900.0, 1760.0, -150.0), Vector3(700.0, 2280.0, -130.0), G.FOURTH],
]

# 등마다의 빛줄기. order 는 [놓는 깊이, 얹는 몫]의 목록이다. 빛이 닿는 벽보다 뒤의 깊이를 적는다
func beams() -> Array:
	var out: Array = []
	for i in FLOODS.size():
		var e: Array = FLOODS[i]
		out.append({"name": "f%d" % i, "from": e[0], "to": e[1], "wide": 26.0, "fog_lights": e[2], "order": [[-150.0, 1.0]]})
	return out

func rig() -> Dictionary:
	return {"devices": [], "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	k.zone = "near"
	_shell()
	_decks()
	p.ground(map, BACK, EDGE)
	p.under(map, G.LOW, G.FILL)
	_lights()

# 뒷벽과 양옆 벽과 벽기둥. 카메라가 옆으로 다니지 않으므로 양옆 벽은 늘 화면의 양 끝에 비스듬히 보인다
func _shell() -> void:
	var c: Dictionary = {"tint": Parts.CONC, "b": Vector4(232.0, 124.0, 1.0, 1.0)}
	# 벽감이 하나 뚫린 뒷벽. 안쪽 뒷벽은 덩어리를 닫은 뒤에 짓는다
	var hole := Rect2(790.0, 1500.0, 170.0, 210.0)
	var wall: int = k.mass(Vector3(-400.0, TOP, BACK - 150.0), Vector3(1680.0, gy, BACK), {"sides": "", "hollow": true})
	k.block(Vector3(-400.0, TOP, BACK - 150.0), Vector3(hole.position.x, gy, BACK), Kit.M.CONCRETE, c)
	k.block(Vector3(hole.end.x, TOP, BACK - 150.0), Vector3(1680.0, gy, BACK), Kit.M.CONCRETE, c)
	k.block(Vector3(hole.position.x, TOP, BACK - 150.0), Vector3(hole.end.x, hole.position.y, BACK), Kit.M.CONCRETE, c)
	k.block(Vector3(hole.position.x, hole.end.y, BACK - 150.0), Vector3(hole.end.x, gy, BACK), Kit.M.CONCRETE, c)
	k.close()
	# 구멍의 네 옆면. 왼쪽 벽의 오른쪽 면, 오른쪽 벽의 왼쪽 면, 위 벽의 아랫면, 아래 벽의 윗면이다
	k.face(wall, "r", Vector3(hole.position.x - 40.0, hole.position.y, BACK - 150.0), Vector3(hole.position.x, hole.end.y, BACK))
	k.face(wall, "l", Vector3(hole.end.x, hole.position.y, BACK - 150.0), Vector3(hole.end.x + 40.0, hole.end.y, BACK))
	k.face(wall, "b", Vector3(hole.position.x, hole.position.y - 40.0, BACK - 150.0), Vector3(hole.end.x, hole.position.y, BACK))
	k.face(wall, "t", Vector3(hole.position.x, hole.end.y, BACK - 150.0), Vector3(hole.end.x, hole.end.y + 40.0, BACK))
	k.block(Vector3(hole.position.x - 60.0, hole.position.y - 60.0, BACK - 190.0), Vector3(hole.end.x + 60.0, hole.end.y + 60.0, BACK - 150.0), Kit.M.CONCRETE, c)
	k.solid(Vector3(-400.0, TOP, BACK - 150.0), Vector3(0.0, gy, 6.0), Kit.M.CONCRETE, c, {"sides": "r"})
	k.solid(Vector3(1280.0, TOP, BACK - 150.0), Vector3(1680.0, gy, 6.0), Kit.M.CONCRETE, c, {"sides": "l"})
	for x in [330.0, 1070.0]:
		p.pillar(Vector3(float(x) - 40.0, TOP, BACK - 60.0), Vector3(float(x) + 40.0, gy, -216.0), 12.0, Parts.CONC)

# 고정 발판. 윗면은 자료의 y 에서 12 위다. 발판마다 받침을 붙이는 일은 아직 하지 않았다
func _decks() -> void:
	for e in map["platforms"]:
		var c: Vector2 = e["pos"]
		var h: float = float(e.get("w", 220.0)) * 0.5
		if c.y - 12.0 > gy - 20.0:      # 바닥에 묻힌 것은 바닥이 대신한다
			continue
		k.mass(Vector3(c.x - h, c.y - 12.0, -130.0), Vector3(c.x + h, c.y + 12.0, 6.0))
		k.block(Vector3(c.x - h, c.y - 12.0, -130.0), Vector3(c.x + h, c.y + 12.0, 6.0), Kit.M.CONCRETE, {"tint": Parts.CONC})
		p.lip(c.x - h, c.x + h, c.y - 12.0, 3.0, 6.6, 0.14)
		k.close()

func _lights() -> void:
	for e in FLOODS:
		p.flood(e[0], e[1], Vector2(34.0, 24.0), 1500.0, 14.0, 26.0, e[2])
	# 보는 쪽에서 오는 약한 빛. 등이 닿지 않는 데가 까맣게 막히지 않을 만큼만 둔다. 방이 높으므로 층마다 하나씩 나눈다
	for i in int(ceilf((gy - TOP) / 900.0)):
		k.rect_light(Vector3(640.0, TOP + 900.0 * float(i) - 240.0, 640.0), Vector3(620.0, 0.0, 0.0), Vector3(0.0, 90.0, 90.0), Vector3(0.0, 0.72, -0.69), Color(0.90, 0.95, 1.0), 0.30, 62.0, 84.0, G.FILL)
