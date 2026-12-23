extends RefCounted

# 진열용 방. 야외와 지하의 재질을 칸마다 하나씩 늘어놓고 막 1 의 빛(나트륨 등과 남청의 하늘빛) 아래에서 본다. 게임에는 나오지 않는다.
#     python tools/bake/bake.py shoot zz_board --res 0.5 --spp 0.35
#     python tools/bake/bake.py view zz_board 그림.jpg --cam "640,440;1920,440" --zoom 1.5

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")

const GROUND: float = 600.0
const BACK: float = -260.0
const BAY: float = 330.0
const MANY: int = 8
const SODIUM: Color = Color(1.0, 0.60, 0.33)      # 나트륨 등이 비추는 빛. 유리의 색(#ffb866)보다 물을 뺐다
const NIGHT: Color = Color(0.342, 0.638, 1.0)       # 달과 하늘. #9ed1ff

var k: RefCounted = null
var p: RefCounted = null

func setting() -> Dictionary:
	return {
		"view": [640.0, 2000.0, 300.0, 440.0], "lights": 0xFFFF, "fog_lights": 1,
		"fog": 0.00016, "fog_g": 0.42, "amb": Vector4(0.0028, 0.0050, 0.0092, 0.020),
		"fog_tint": Vector4(0.80, 0.92, 1.0, 0.0), "fog_room": Vector4(240.0, 900.0, 0.5, 0.6),
	}

func zones() -> Dictionary:
	return {"near": {"scale": 1.9, "spp": 64}}

func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": [], "hosts": [], "ground": GROUND, "slab": [GROUND, GROUND + 66.0, 9.0], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	var x: float = 0.0
	for i in MANY:
		_bay(i, x)
		# 칸막이. 같은 재질끼리 나란해도 경계가 보인다.
		k.block(Vector3(x - 5.0, 60.0, BACK - 10.0), Vector3(x + 5.0, GROUND, BACK + 26.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK, "r": 1.0, "b": Vector4(0.0, 0.0, 0.6, 0.4)})
		_lamp(x + BAY * 0.5)
		x += BAY
	# 하늘빛. 위와 앞에서 고루 든다.
	k.rect_light(Vector3(1320.0, -500.0, 260.0), Vector3(1700.0, 0.0, 0.0), Vector3(0.0, 200.0, 420.0), Vector3(0.0, 1.0, -0.45), NIGHT, 0.75, 70.0, 89.0, 2)
	# 벽 위의 어둠
	k.solid(Vector3(-200.0, 20.0, BACK - 60.0), Vector3(2860.0, 60.0, BACK + 60.0), Kit.M.PLAIN, {"tint": Color(0.03, 0.03, 0.03), "takes": false, "b": Vector4(0.0, 0.0, 0.0, 1.0)})

func _lamp(x: float) -> void:
	var at := Vector3(x, 96.0, BACK + 92.0)
	k.rect_light(at, Vector3(11.0, 0.0, 0.0), Vector3(0.0, 0.0, 6.0), Vector3(0.0, 1.0, -0.22), SODIUM, 900.0, 34.0, 86.0, 1)

func _wall(x: float, mat: int, o: Dictionary) -> void:
	k.block(Vector3(x, 60.0, BACK - 40.0), Vector3(x + BAY, GROUND, BACK), mat, o)

func _ground(x: float, mat: int, o: Dictionary) -> void:
	k.solid(Vector3(x, GROUND, BACK - 40.0), Vector3(x + BAY, GROUND + 260.0, 9.0), mat, o, {"sides": "t", "look": "floor"})

func _bay(i: int, x: float) -> void:
	var c: float = x + BAY * 0.5
	match i:
		0:      # 벽돌과 젖은 아스팔트
			_wall(x, Kit.M.BRICK, {"tint": Color(0.150, 0.096, 0.077), "b": Vector4(0.0, 0.0, 0.5, 0.45), "seed": 11})
			_ground(x, Kit.M.ASPHALT, {"tint": Color(0.074, 0.074, 0.076), "b": Vector4(1.0, 0.6, 0.55, 0.0), "seed": 21, "r": 2.0})
		1:      # 낡은 벽돌에 앉은 것들과 마른 아스팔트
			_wall(x, Kit.M.BRICK, {"tint": Color(0.140, 0.093, 0.076), "b": Vector4(0.0, 0.0, 0.8, 1.0), "seed": 37})
			_ground(x, Kit.M.ASPHALT, {"tint": Color(0.082, 0.081, 0.080), "b": Vector4(0.0, 1.0, 0.0, 0.0), "seed": 23, "r": 2.0})
			k.mark(Kit.K.SALT, Vector3(c, 470.0, BACK), Vector2(150.0, 70.0), Kit.F.WALL, Color(0.42, 0.41, 0.39), 0.9)
			k.mark(Kit.K.MOSS, Vector3(c, 560.0, BACK), Vector2(160.0, 60.0), Kit.F.WALL, Color(0.050, 0.066, 0.030), 1.0, Vector4(1.0, 0.0, 0.0, 0.0))
			k.mark(Kit.K.POSTER, Vector3(c - 80.0, 250.0, BACK), Vector2(25.0, 36.0), Kit.F.WALL, Color(0.36, 0.33, 0.27), 0.8, Vector4(0.0, 0.35, 0.8, 3.0))
			k.mark(Kit.K.POSTER, Vector3(c - 24.0, 246.0, BACK), Vector2(25.0, 36.0), Kit.F.WALL, Color(0.34, 0.33, 0.30), 0.7, Vector4(1.0, 0.75, 1.0, 5.0), 1.5)
			k.mark(Kit.K.POSTER, Vector3(c + 32.0, 252.0, BACK), Vector2(25.0, 36.0), Kit.F.WALL, Color(0.30, 0.31, 0.31), 0.8, Vector4(2.0, 0.2, 0.9, 7.0), -1.0)
			k.mark(Kit.K.SPRAY, Vector3(c + 60.0, 370.0, BACK), Vector2(70.0, 34.0), Kit.F.WALL, Color(0.30, 0.34, 0.36), 0.75, Vector4(0.0, 2.0, 0.0, 1.0))
			k.mark(Kit.K.SPRAY, Vector3(c - 96.0, 380.0, BACK), Vector2(34.0, 22.0), Kit.F.WALL, Color(0.050, 0.050, 0.055), 0.8, Vector4(3.0, 1.6, 0.0, 2.0))
		2:      # 역의 타일
			_wall(x, Kit.M.TILE, {"tint": Color(0.46, 0.45, 0.40), "b": Vector4(0.0, 0.0, 0.9, 0.55), "seed": 5})
			_ground(x, Kit.M.FLOOR, {"tint": Color(0.20, 0.198, 0.190), "b": Vector4(48.0, 0.42, 0.0, 0.0), "seed": 8, "r": 2.0})
			k.mark(Kit.K.MOSAIC, Vector3(c + 40.0, 280.0, BACK), Vector2(44.0, 44.0), Kit.F.WALL, Color(0.060, 0.110, 0.150), 1.0, Vector4(0.0, 0.35, 0.55, 0.0))
			k.mark(Kit.K.POSTER, Vector3(c - 90.0, 320.0, BACK), Vector2(30.0, 44.0), Kit.F.WALL, Color(0.34, 0.32, 0.27), 0.8, Vector4(3.0, 0.55, 0.9, 12.0))
		3:      # 골함석과 자갈
			k.block(Vector3(x, 60.0, BACK - 4.0), Vector3(x + BAY * 0.56, GROUND, BACK), Kit.M.TIN, {"shape": Kit.S.WAVE, "tint": Color(0.42, 0.43, 0.44), "a": Vector4(7.0, 1.4, 0.0, 0.0), "b": Vector4(0.0, 0.0, 0.45, 0.0), "seed": 14, "r": 0.2})
			k.block(Vector3(x + BAY * 0.56, 60.0, BACK - 4.0), Vector3(x + BAY, GROUND, BACK), Kit.M.TIN, {"shape": Kit.S.WAVE, "tint": Color(0.085, 0.125, 0.130), "a": Vector4(8.0, 1.6, 0.0, 0.0), "b": Vector4(40.0, 96.0, 0.6, 1.0), "seed": 19, "r": 0.2})
			k.block(Vector3(x, 60.0, BACK - 40.0), Vector3(x + BAY, GROUND, BACK - 6.0), Kit.M.PLAIN, {"tint": Color(0.02, 0.02, 0.02)})
			_ground(x, Kit.M.GRAVEL, {"tint": Color(0.105, 0.089, 0.071), "b": Vector4(0.72, 0.0, 0.0, 0.0), "seed": 4, "r": 2.0})
		4:      # 리벳을 박은 쇠와 물
			_wall(x, Kit.M.IRON, {"tint": Color(0.080, 0.092, 0.090), "b": Vector4(110.0, 132.0, 0.8, 0.45), "seed": 9, "wear": 0.6})
			k.solid(Vector3(x, GROUND + 30.0, BACK - 40.0), Vector3(x + BAY, GROUND + 260.0, 9.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK})
			k.solid(Vector3(x, GROUND, BACK - 40.0), Vector3(x + BAY * 0.5, GROUND + 260.0, 9.0), Kit.M.WATER, {"tint": Color(0.010, 0.014, 0.013), "seed": 3, "r": 0.5})
			k.solid(Vector3(x + BAY * 0.5, GROUND, BACK - 40.0), Vector3(x + BAY, GROUND + 260.0, 9.0), Kit.M.WATER, {"tint": Color(0.010, 0.014, 0.013), "b": Vector4(0.7, 0.8, 0.0, 0.0), "seed": 6, "r": 0.5})
			k.mark(Kit.K.TIDE, Vector3(c, 520.0, BACK), Vector2(164.0, 46.0), Kit.F.WALL, Color(0.24, 0.22, 0.17), 0.9)
			p.caged(Vector3(x + 70.0, 548.0, BACK + 9.0), 7.0, 5.0, 1, SODIUM)      # 물에 비칠 낮은 등
			p.caged(Vector3(x + 262.0, 556.0, BACK + 9.0), 6.0, 3.0, 1, SODIUM)
		5:      # 낡은 널과 흙
			_wall(x, Kit.M.PLAIN, {"tint": Color(0.02, 0.02, 0.02)})
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			var bx: float = x + 6.0
			while bx < x + BAY - 14.0:
				var w: float = 11.0 + rng.randf() * 7.0
				var up: float = rng.randf() * 26.0
				if rng.randf() > 0.08:
					k.block(Vector3(bx, 150.0 + up, BACK), Vector3(bx + w, GROUND - rng.randf() * 6.0, BACK + 3.0), Kit.M.BOARD, {"tint": Color(0.175, 0.142, 0.106), "wear": 0.5, "r": 0.4, "b": Vector4(0.0, 1.0, 0.25 if rng.randf() > 0.7 else 0.0, 0.0), "rot": Vector3(0.0, 0.0, rng.randf_range(-0.7, 0.7))})
				bx += w + 0.6 + rng.randf() * 1.4
			_ground(x, Kit.M.GRAVEL, {"tint": Color(0.092, 0.078, 0.062), "b": Vector4(0.16, 0.0, 0.6, 0.0), "seed": 7, "r": 2.0})
			k.put(Kit.S.BUSH, Vector3(x + 90.0, GROUND - 34.0, BACK + 60.0), Vector3(74.0, 48.0, 36.0), Kit.M.LEAF, {"tint": Color(0.030, 0.042, 0.022), "a": Vector4(15.0, 9.0, 0.15, 6.5)})
			k.put(Kit.S.BLADES, Vector3(x + 226.0, GROUND - 13.0, BACK + 70.0), Vector3(86.0, 14.0, 7.0), Kit.M.LEAF, {"tint": Color(0.040, 0.050, 0.024), "a": Vector4(3.4, 0.7, 5.0, 0.6)})
		6:      # 창이 난 벽돌 벽
			_wall(x, Kit.M.BRICK, {"tint": Color(0.118, 0.095, 0.083), "b": Vector4(0.0, 0.0, 0.7, 0.6), "seed": 52})
			_ground(x, Kit.M.ASPHALT, {"tint": Color(0.074, 0.074, 0.076), "b": Vector4(0.6, 0.8, 0.25, 0.0), "seed": 31, "r": 2.0})
			for e in [[0, 0, 0.0, 1.0], [1, 0, 1.6, 2.0], [2, 0, 0.0, 0.0], [0, 1, 1.4, 3.0], [1, 1, 0.0, 0.0], [2, 1, 1.5, 4.0], [0, 2, 0.0, 0.0], [1, 2, 0.0, 0.0], [2, 2, 1.3, 1.0]]:
				var wx: float = x + 62.0 + float(e[0]) * 104.0
				var wy: float = 175.0 + float(e[1]) * 130.0
				k.block(Vector3(wx - 24.0, wy - 38.0, BACK - 2.0), Vector3(wx + 24.0, wy + 38.0, BACK + 1.6), Kit.M.PAINT, {"tint": Color(0.10, 0.10, 0.095), "wear": 0.6})
				k.block(Vector3(wx - 21.0, wy - 35.0, BACK), Vector3(wx + 21.0, wy + 35.0, BACK + 1.9), Kit.M.PANE, {"tint": Color(1.0, 0.60, 0.26), "b": Vector4(float(e[2]), 0.42 if int(e[0]) == 1 and int(e[1]) == 2 else 0.0, 0.7, float(e[3])), "r": 0.1})
				k.block(Vector3(wx - 0.9, wy - 35.0, BACK), Vector3(wx + 0.9, wy + 35.0, BACK + 3.0), Kit.M.PAINT, {"tint": Color(0.10, 0.10, 0.095), "wear": 0.6})
				k.block(Vector3(wx - 28.0, wy + 38.0, BACK - 2.0), Vector3(wx + 28.0, wy + 43.0, BACK + 7.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "b": Vector4(0.0, 0.0, 0.8, 0.6), "r": 0.8})
		7:      # 비에 젖은 콘크리트와 흐르는 도랑
			_wall(x, Kit.M.CONCRETE, {"tint": Parts.CONC, "b": Vector4(120.0, 90.0, 0.8, 0.7), "seed": 71})
			_ground(x, Kit.M.ASPHALT, {"tint": Color(0.074, 0.074, 0.076), "b": Vector4(0.9, 0.3, 0.9, 0.0), "seed": 33, "r": 2.0})
			p.caged(Vector3(x + 90.0, 552.0, BACK + 9.0), 7.0, 5.0, 1, SODIUM)
			k.mark(Kit.K.WET, Vector3(c, 330.0, BACK), Vector2(130.0, 210.0), Kit.F.WALL, Color(0.0, 0.0, 0.0), 0.95, Vector4(20.0, 70.0, 0.0, 0.0))
			k.mark(Kit.K.MOSS, Vector3(c, 540.0, BACK), Vector2(160.0, 70.0), Kit.F.WALL, Color(0.050, 0.066, 0.030), 1.0, Vector4(1.0, 0.0, 0.0, 0.0))
