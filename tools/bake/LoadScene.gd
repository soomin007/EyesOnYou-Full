extends "res://tools/bake/TitleScene.gd"

# 게임을 받는 동안 요원이 달리는 복도. tools/bake/load.py 가 TitleBake.gd 로 굽고, 웹의 첫 화면(assets/web/load.js)이 옆으로 이어 붙여 흘려보낸다.
# 자는 방과 같다(1m 가 32). 요원의 발은 y 600, z 0 이다. 같은 복도가 LONG 마다 되풀이되므로 앞뒤로 하나씩 더 지어, 이어 붙인 자리의 빛과 그늘까지 맞춘다.
# 결과 얼룩의 무늬는 자리마다 달라서 되풀이되지 않는다. 그 이음매는 load.py 가 겹쳐 지운다.

const LONG: float = 640.0
const BAY: float = 160.0                      # 등과 등 사이
const FLOOR_Y: float = 600.0
const CEIL_Y: float = 500.0
const WALL_Z: float = -116.0
const EDGE_Z: float = 32.0

const TUBE_COL := Color(1.0, 0.80, 0.54)
const GRAY := Color(0.235, 0.232, 0.222)

var dim: int = 0                              # 1 이면 등이 모두 꺼져 있고, 앞에서 드는 옅고 찬 빛에 모양만 드러난다

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	st = Street.new(kit)
	eye = Vector2(320.0, 400.0)
	body_half = Vector3(4.0, 4.0, 4.0)
	_as("hall", _shell)
	for i in [-1, 0, 1]:
		_as("hall", _bays.bind(LONG * float(i)))
	k.rect_light(Vector3(320.0, 120.0, 700.0), Vector3(1100.0, 0.0, 0.0), Vector3(0.0, 90.0, 60.0), Vector3(0.0, 0.50, -0.86), Color(0.46, 0.66, 1.0), 2.6, 60.0, 88.0, G.SKY)

# 위아래 판과 뒷벽. 위아래 판의 앞면은 잘린 단면이라 어둡다.
func _shell() -> void:
	var a: float = -LONG - 80.0
	var b: float = LONG * 2.0 + 80.0
	k.block(Vector3(a, CEIL_Y - 8.0, WALL_Z - 20.0), Vector3(b, FLOOR_Y + 6.0, WALL_Z), Kit.M.CONCRETE, {"tint": GRAY, "b": Vector4(BAY * 0.5, 54.0, 0.8, 0.5), "wear": 0.7, "r": 1.2, "seed": 23, "takes": true})
	k.block(Vector3(a, FLOOR_Y, WALL_Z - 10.0), Vector3(b, FLOOR_Y + 17.0, EDGE_Z), Kit.M.FLOOR, {"tint": GRAY * 0.86, "b": Vector4(BAY * 0.5, 0.45, 0.0, 0.0), "wear": 0.6, "takes": true, "seed": 31})
	k.block(Vector3(a, CEIL_Y - 15.0, WALL_Z - 10.0), Vector3(b, CEIL_Y, EDGE_Z), Kit.M.CONCRETE, {"tint": GRAY * 0.34, "b": Vector4(BAY, 60.0, 0.8, 0.7), "wear": 0.7, "seed": 9})
	k.block(Vector3(a, FLOOR_Y - 0.1, EDGE_Z - 5.0), Vector3(b, FLOOR_Y + 5.0, EDGE_Z + 1.4), Kit.M.PAINT, {"tint": Parts.STEEL_L * 0.8, "wear": 0.6, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	# 벽 밑의 턱과 배수로
	k.block(Vector3(a, FLOOR_Y - 7.0, WALL_Z), Vector3(b, FLOOR_Y, WALL_Z + 6.0), Kit.M.CONCRETE, {"tint": GRAY * 0.66, "wear": 0.8, "takes": true})
	# 벽을 타고 가는 관 셋
	p.pipe(Vector3(a, CEIL_Y + 17.0, WALL_Z + 12.0), Vector3(b, CEIL_Y + 17.0, WALL_Z + 12.0), 5.2, Color(0.150, 0.166, 0.160), 80.0, 0.55)
	p.pipe(Vector3(a, CEIL_Y + 29.0, WALL_Z + 9.0), Vector3(b, CEIL_Y + 29.0, WALL_Z + 9.0), 2.8, Color(0.180, 0.070, 0.040), 160.0, 0.65)
	p.conduit(Vector3(a, CEIL_Y + 36.0, WALL_Z + 2.4), Vector3(b, CEIL_Y + 36.0, WALL_Z + 2.4), 1.3)
	p.conduit(Vector3(a, CEIL_Y + 40.0, WALL_Z + 2.4), Vector3(b, CEIL_Y + 40.0, WALL_Z + 2.4), 1.0)

func _bays(x: float) -> void:
	for i in 4:
		var q: float = x + BAY * float(i)
		# 칸을 나누는 벽기둥과 천장의 보. 요원 앞을 지나가지 않게 모두 뒤에 둔다
		k.block(Vector3(q - 7.0, CEIL_Y, WALL_Z), Vector3(q + 7.0, FLOOR_Y, WALL_Z + 20.0), Kit.M.CONCRETE, {"tint": GRAY * 0.80, "b": Vector4(0.0, 0.0, 0.9, 0.7), "wear": 0.75, "r": 1.4, "seed": 40 + i, "takes": true})
		k.block(Vector3(q - 9.0, FLOOR_Y - 12.0, WALL_Z), Vector3(q + 9.0, FLOOR_Y, WALL_Z + 23.0), Kit.M.CONCRETE, {"tint": GRAY * 0.60, "wear": 0.8, "r": 1.2, "seed": 50 + i, "takes": true})
		p.beam(Vector3(q, CEIL_Y + 4.0, WALL_Z + 14.0), Vector3(q, CEIL_Y + 4.0, EDGE_Z - 6.0), 5.0, 4.0, Parts.STEEL * 0.8)
		p.tube(Vector3(q + BAY * 0.5, CEIL_Y + 15.0, -46.0), 21.0, 0.0 if dim == 1 else 130.0, G.LAMP, TUBE_COL)
		for d in [-15.0, 15.0]:
			k.bar(Kit.S.CYL, Vector3(q + BAY * 0.5 + float(d), CEIL_Y - 2.0, -46.0), Vector3(q + BAY * 0.5 + float(d), CEIL_Y + 11.0, -46.0), 0.7, 0.7, Kit.M.STEEL, {"tint": Parts.STEEL})
		p.conduit(Vector3(q + 3.0, CEIL_Y + 2.0, WALL_Z + 21.6), Vector3(q + 3.0, CEIL_Y + 36.0, WALL_Z + 21.6), 1.1)
	_steel_door(x + 80.0)
	_switchboard(x + 240.0)
	_fire_hose(x + 400.0)
	_grille(x + 560.0)
	for e in [[52.0, 540.0, 16.0, 30.0], [214.0, 538.0, 12.0, 40.0], [452.0, 540.0, 22.0, 34.0], [600.0, 540.0, 14.0, 44.0]]:
		k.mark(Kit.K.RUN, Vector3(x + float(e[0]), float(e[1]), WALL_Z), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, Color(0.050, 0.046, 0.040), 0.7, Vector4(9.0, 0.0, 0.0, 0.0))
	k.mark(Kit.K.CRACK, Vector3(x + 330.0, 572.0, WALL_Z), Vector2(30.0, 26.0), Kit.F.WALL, Color(0.03, 0.03, 0.03), 0.8, Vector4(0.4, 0.0, 0.0, 0.0))
	k.mark(Kit.K.SCUFF, Vector3(x + 320.0, FLOOR_Y, -20.0), Vector2(300.0, 26.0), Kit.F.TOP, Color(0.060, 0.056, 0.050), 0.6)

func _steel_door(x: float) -> void:
	st.door(x, FLOOR_Y, WALL_Z + 1.0, {"power": 0.0, "h": 66.0, "w": 36.0, "tint": Color(0.110, 0.150, 0.150)})

func _switchboard(x: float) -> void:
	p.cabinet(Vector3(x - 26.0, FLOOR_Y - 60.0, WALL_Z), Vector3(x + 10.0, FLOOR_Y - 10.0, WALL_Z + 14.0), Color(0.120, 0.136, 0.130))
	p.cabinet(Vector3(x + 15.0, FLOOR_Y - 52.0, WALL_Z), Vector3(x + 38.0, FLOOR_Y - 18.0, WALL_Z + 11.0), Color(0.150, 0.140, 0.116))
	for d in [-18.0, -6.0, 24.0, 30.0]:
		p.conduit(Vector3(x + float(d), CEIL_Y + 36.0, WALL_Z + 3.0), Vector3(x + float(d), FLOOR_Y - 54.0, WALL_Z + 3.0), 1.1)
	k.mark(Kit.K.HAZARD, Vector3(x - 8.0, FLOOR_Y - 5.0, WALL_Z + 6.0), Vector2(22.0, 2.6), Kit.F.WALL, Color(0.50, 0.26, 0.02), 0.8, Vector4(7.0, 1.0, 0.0, 0.0))

# 벽에 건 소방 호스와 소화기
func _fire_hose(x: float) -> void:
	var red := Color(0.330, 0.040, 0.028)
	k.put(Kit.S.CYL, Vector3(x - 8.0, FLOOR_Y - 40.0, WALL_Z + 7.0), Vector3(15.0, 4.0, 15.0), Kit.M.PAINT, {"rot": Vector3(90.0, 0.0, 0.0), "tint": red, "wear": 0.5, "r": 1.0, "b": Vector4(0.8, 0.0, 0.0, 0.0)})
	for r in [13.0, 10.4, 7.8]:
		k.put(Kit.S.TUBE, Vector3(x - 8.0, FLOOR_Y - 40.0, WALL_Z + 12.0), Vector3(float(r), 1.3, float(r)), Kit.M.RUBBER, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Color(0.055, 0.052, 0.046), "a": Vector4(2.6, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, Vector3(x - 8.0, FLOOR_Y - 40.0, WALL_Z + 14.0), Vector3(3.0, 1.6, 3.0), Kit.M.STEEL, {"rot": Vector3(90.0, 0.0, 0.0), "tint": Parts.BARE * 0.7})
	k.put(Kit.S.CYL, Vector3(x + 22.0, FLOOR_Y - 26.0, WALL_Z + 7.0), Vector3(4.6, 11.0, 4.6), Kit.M.PAINT, {"tint": red, "wear": 0.4, "r": 3.0, "b": Vector4(0.9, 0.0, 0.0, 0.0)})
	k.put(Kit.S.CYL, Vector3(x + 22.0, FLOOR_Y - 39.0, WALL_Z + 7.0), Vector3(1.5, 2.6, 1.5), Kit.M.STEEL, {"tint": Parts.BARE * 0.6})
	k.block(Vector3(x + 17.0, FLOOR_Y - 43.4, WALL_Z + 5.6), Vector3(x + 27.0, FLOOR_Y - 41.6, WALL_Z + 8.4), Kit.M.PAINT, {"tint": Color(0.03, 0.03, 0.03)})
	k.block(Vector3(x + 16.0, FLOOR_Y - 58.0, WALL_Z), Vector3(x + 28.0, FLOOR_Y - 47.0, WALL_Z + 1.0), Kit.M.PAINT, {"tint": red * 1.4, "wear": 0.4, "r": 0.3})

# 벽 아래의 환기창과 궤짝 둘
func _grille(x: float) -> void:
	k.block(Vector3(x - 40.0, FLOOR_Y - 52.0, WALL_Z - 6.0), Vector3(x + 4.0, FLOOR_Y - 20.0, WALL_Z + 0.6), Kit.M.PLAIN, {"tint": Color(0.012, 0.012, 0.013)})
	k.block(Vector3(x - 38.0, FLOOR_Y - 50.0, WALL_Z - 1.0), Vector3(x + 2.0, FLOOR_Y - 22.0, WALL_Z + 2.4), Kit.M.PAINT, {"shape": Kit.S.SLATS, "tint": Parts.STEEL * 0.9, "a": Vector4(4.6, 0.7, 0.9, 0.0), "wear": 0.6})
	for e in [[x - 42.0, x + 6.0, FLOOR_Y - 54.0, FLOOR_Y - 50.0], [x - 42.0, x + 6.0, FLOOR_Y - 22.0, FLOOR_Y - 18.0], [x - 42.0, x - 38.0, FLOOR_Y - 54.0, FLOOR_Y - 18.0], [x + 2.0, x + 6.0, FLOOR_Y - 54.0, FLOOR_Y - 18.0]]:
		p.plate(Vector3(float(e[0]), float(e[2]), WALL_Z), Vector3(float(e[1]), float(e[3]), WALL_Z + 3.0), Parts.STEEL, 0.6)
	var wood := Color(0.190, 0.142, 0.092)
	for e in [[20.0, 0.0, 30.0, 26.0], [24.0, 26.0, 22.0, 18.0]]:
		var x0: float = x + float(e[0])
		var y1: float = FLOOR_Y - float(e[1])
		k.block(Vector3(x0, y1 - float(e[3]), WALL_Z + 8.0), Vector3(x0 + float(e[2]), y1, WALL_Z + 32.0), Kit.M.BOARD, {"tint": wood, "wear": 0.6, "r": 0.8, "b": Vector4(6.0, 0.0, 0.0, 0.0)})
		for d in [0.0, float(e[2]) - 3.0]:
			k.block(Vector3(x0 + float(d), y1 - float(e[3]) - 0.4, WALL_Z + 31.0), Vector3(x0 + float(d) + 3.0, y1 + 0.0, WALL_Z + 33.4), Kit.M.WOOD, {"tint": wood * 0.8, "wear": 0.6, "r": 0.4})
