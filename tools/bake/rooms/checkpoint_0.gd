extends RefCounted

# 보안 검문소(2막). 한쪽으로만 가는 긴 통로를 두꺼운 벽 다섯이 여섯 구역으로 나눈다. 요원은 앞의 통로를 지나고, 구역마다의 방은 그 뒤로 트여 있다.
# 앞으로 갈수록 조여든다. 뒷벽은 다가오고, 천장은 내려오고, 구역을 나누는 벽은 두꺼워지고, 유리는 줄고 콘크리트는 는다. 1구역은 층고가 17 m 인 접수 홀이고 6구역은 벽 속의 통로다.
# 사람을 거르는 방식도 구역마다 다르다. 마주 앉던 접수대, 유리 너머의 부스, 가방을 들여다보는 기계, 얼굴을 찍는 자리, 벽에 낸 틈의 차례다. 뒤로 갈수록 보는 쪽의 얼굴이 사라진다.
#
# 게임과 맞물리는 자리는 배치 자료(MapsGarage)에서 읽는다. 바닥은 y = 600 이고, 발판의 윗면은 자료의 y 에서 12 위다. 레이저와 포탑과 철문의 문짝은 게임이 그린다.
# 주된 빛도 구역마다 줄어든다. 천장 가득한 판, 불 켜진 유리 상자, 벽 위의 가는 줄, 사진 등 둘, 칼날 같은 틈, 나가는 문의 차례다.

const Kit: GDScript = preload("res://tools/bake/Kit.gd")
const Parts: GDScript = preload("res://tools/bake/Parts.gd")
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const Cool: GDScript = preload("res://tools/bake/parts/Cool.gd")
const Seal: GDScript = preload("res://tools/bake/parts/Seal.gd")

const NAME: String = "checkpoint_0"
const EDGE: float = 9.0             # 바닥 끝이 게임 면보다 나온 길이
const BACK: float = -526.0          # 바닥의 뒤 끝. 1구역의 뒷벽보다 조금 뒤다
const UP: float = -300.0            # 짓는 가장 높은 곳
const ROOF: float = -96.0           # 통로 천장의 아랫면. 요원이 뛰고 드론이 나는 높이라 끝까지 낮아지지 않는다
const LANE: float = -60.0           # 통로의 뒤 끝. 구역을 나누는 벽의 끝과 내려온 처마의 앞면이 여기 선다
const LEFT: float = 20.0            # 들어온 문이 난 벽의 오른쪽 면
const SIDE: float = 6192.0          # 나가는 문이 난 벽의 왼쪽 면

# 구역마다 [왼쪽, 오른쪽, 뒷벽의 앞면, 천장의 아랫면]. 구역과 구역 사이에 남은 폭이 나누는 벽의 두께다
const ZONES: Array = [[20.0, 1230.0, -520.0, 60.0], [1274.0, 2480.0, -430.0, 100.0], [2550.0, 3400.0, -350.0, 140.0], [3500.0, 4560.0, -280.0, 180.0], [4690.0, 5640.0, -215.0, 230.0], [5820.0, 6192.0, -160.0, 280.0]]
const DESK: float = -190.0          # 2구역에 선 유리 부스의 앞면
const SLIT: Rect2 = Rect2(5076.0, 500.0, 262.0, 74.0)       # 5구역의 감시 틈
const PAINT_W: Color = Color(0.500, 0.540, 0.510)           # 벽에 적은 글씨

# 빛 묶음(비트)
enum G { PANEL = 1, BOOTH = 2, SLOT = 4, PHOTO = 8, SLIT = 16, DOOR = 64, LOW = 128, FILL = 256, SCAN = 512, GUARD = 1024 }

var k: RefCounted = null
var p: RefCounted = null
var c: RefCounted = null
var map: Dictionary = MapData.room("route_checkpoint", 0)
var gy: float = MapData.ground_y(map)
var placed: Array = []
var ground: int = -1

func setting() -> Dictionary:
	return {
		"view": Kit.view_of(map), "fog_lights": G.LOW,
		"fog": 0.00040, "fog_g": 0.42, "amb": Vector4(0.0030, 0.0034, 0.0032, 0.024),
		"fog_tint": Vector4(0.90, 1.0, 0.95, 0.0), "fog_room": Vector4(240.0, 900.0, 0.22, 0.7),
	}

func zones() -> Dictionary:
	return {
		"mid": {"scale": 1.20, "spp": 96, "far": 4000.0},
		"near": {"scale": 1.40, "spp": 72},
		"skin": {"scale": 1.10, "spp": 72},      # 구역을 나누는 벽의 앞면과 처마. 넓고 밋밋하다
		"cheek": {"scale": 1.40, "spp": 72},      # 그 벽의 옆면과 구역의 천장
		"low": {"scale": 0.90, "spp": 64},
		"roof": {"scale": 0.45, "spp": 64},
	}

# 등이 모두 벽과 천장에 붙어 있고 공기는 맑다. 부스의 유리에 비친 등을 빛줄기로 그려 보았으나 유리가 아니라 창에 낀 초록 얼룩으로 읽혀 뺐다
func beams() -> Array:
	return []

func rig() -> Dictionary:
	return {"devices": placed, "hosts": [], "ground": gy, "slab": [gy, gy + 66.0, EDGE], "moves": []}

func spots() -> Dictionary:
	return {}

func build(kit: RefCounted) -> void:
	k = kit
	p = Parts.new(kit)
	c = Seal.new(kit)
	_in("near")
	ground = p.ground(map, BACK, EDGE, {"drain": false, "top": {"b": Vector4(214.0, 0.20, 0.0, 0.0)}})
	_shell()
	_walls()
	_hall()
	_booth()
	_scan()
	_photo()
	_slit()
	_decks()
	_exit()
	_bands()
	_lights()
	c.footing(map, G.LOW, G.FILL, [[420.0, 16.0], [1252.0, 22.0], [1960.0, 27.0], [2515.0, 33.0], [3010.0, 38.0], [3450.0, 46.0], [3850.0, 52.0], [4230.0, 58.0], [4625.0, 66.0], [4965.0, 73.0], [5290.0, 80.0], [5730.0, 176.0], [6240.0, 190.0]],
		{"stop": 11, "lamps": [[770.0, 46.0], [1630.0, 40.0], [2760.0, 54.0], [3640.0, 40.0], [4430.0, 52.0], [5120.0, 38.0]]})

func _in(zone: String, sprite: String = "", kind: int = Kit.SOLID) -> void:
	k.zone = zone
	k.sprite = sprite
	k.kind = kind

func _conc(tint: float = 0.95, side: float = 124.0, seed_: int = 37) -> Dictionary:
	return {"tint": Parts.CONC * tint, "b": Vector4(side, 124.0, 0.9, 0.6), "wear": 0.6, "r": 1.2, "seed": seed_}

# 구역의 처마와 나누는 벽의 재질과 재질값. 칠한 판에서 강판으로, 강판에서 거푸집 자국이 남은 콘크리트로 바뀐다
func _stuff(i: int) -> Array:
	match i:
		0:
			return [Kit.M.PLAIN, {"tint": Cool.PANEL * 1.30, "b": Vector4(0.25, 0.0, 0.0, 0.0), "r": 1.0, "takes": true, "seed": 21}]
		1:
			return [Kit.M.PLAIN, {"tint": Cool.PANEL * 1.06, "b": Vector4(0.25, 0.0, 0.0, 0.0), "r": 1.0, "takes": true, "seed": 22}]
		2:
			return [Kit.M.PAINT, {"tint": Cool.MACHINE * 1.45, "wear": 0.30, "b": Vector4(0.5, 0.0, 0.0, 1.0), "r": 1.4, "takes": true, "seed": 23}]
	return [Kit.M.CONCRETE, _conc([0.70, 0.73, 0.77][i - 3], [232.0, 176.0, 138.0][i - 3], 24 + i)]

# ── 껍데기 ────────────────────────────────────────────────

# 통로의 천장과, 그 뒤에 선 앞벽. 앞벽은 구역마다 다른 높이로 트여 있고 사이에 남은 것이 구역을 나누는 벽의 끝이다
func _shell() -> void:
	_in("roof")
	k.solid(Vector3(-400.0, UP, LANE - 6.0), Vector3(6700.0, ROOF, EDGE), Kit.M.PLAIN, {"tint": Cool.PANEL * 0.42, "b": Vector4(0.2, 0.0, 0.0, 0.0), "takes": false}, {"sides": "b"})      # 화면의 위 끝에서만 보이는 어두운 판이라 성기게 굽는다
	_in("skin")
	# 옆면과 천장은 뒷벽의 앞면에서 끝나야 한다. 묶을 때 먼 끝을 1.5px 늘려 그리므로, 벽 너머까지 이어 지으면 그만큼이 어두운 줄로 뒷벽 위에 넘어온다.
	# 그래서 나누는 벽은 앞판 하나를 두 토막이 받치게 짓고, 두 토막은 저마다 제 구역의 뒷벽에서 끝낸다
	var m: int = k.mass(Vector3(-400.0, ROOF - 6.0, BACK - 40.0), Vector3(SIDE, gy, LANE), {"sides": "", "hollow": true})
	k.block(Vector3(-400.0, ROOF - 6.0, float(ZONES[0][2])), Vector3(LEFT, gy, LANE), _stuff(0)[0], _stuff(0)[1])
	for i in ZONES.size():
		var e: Array = ZONES[i]
		var s: Array = _stuff(i)
		k.block(Vector3(float(e[0]), ROOF - 6.0, float(e[2])), Vector3(float(e[1]), float(e[3]), LANE), s[0], s[1])      # 처마이자 구역의 천장
		if i + 1 < ZONES.size():
			var n: Array = _stuff(i + 1)
			var x0: float = float(e[1])
			var x1: float = float(ZONES[i + 1][0])
			var mid: float = (x0 + x1) * 0.5
			k.block(Vector3(x0, ROOF - 6.0, LANE - 9.0), Vector3(x1, gy, LANE), n[0], n[1])
			k.block(Vector3(x0, ROOF - 6.0, float(e[2])), Vector3(mid, gy, LANE - 3.0), n[0], n[1])
			k.block(Vector3(mid - 1.0, ROOF - 6.0, float(ZONES[i + 1][2])), Vector3(x1, gy, LANE - 3.0), n[0], n[1])
	k.close()
	_in("cheek")
	k.face(m, "r", Vector3(LEFT - 30.0, float(ZONES[0][3]), float(ZONES[0][2])), Vector3(LEFT, gy, LANE))
	for i in ZONES.size():
		var e: Array = ZONES[i]
		k.face(m, "b", Vector3(float(e[0]), float(e[3]) - 30.0, float(e[2])), Vector3(float(e[1]), float(e[3]), LANE))
		if i + 1 < ZONES.size():
			var n: Array = ZONES[i + 1]
			k.face(m, "l", Vector3(float(e[1]), float(e[3]), float(e[2])), Vector3(float(e[1]) + 30.0, gy, LANE))
			k.face(m, "r", Vector3(float(n[0]) - 30.0, float(n[3]), float(n[2])), Vector3(float(n[0]), gy, LANE))

func _walls() -> void:
	_in("near")
	for i in ZONES.size():
		var e: Array = ZONES[i]
		var a: float = float(e[0]) - 8.0
		var b: float = float(e[1]) + 8.0
		var y: float = float(e[3]) - 8.0
		var z: float = float(e[2])
		match i:
			0:
				c.panels([a, 214.0, 508.0, 676.0, 966.0, 1096.0, b], y, gy, z, [], {"tint": Cool.PANEL * 1.42, "foot": 34.0, "thick": 14.0})
			1:
				c.panels([a, 1508.0, 1690.0, 1988.0, 2138.0, 2366.0, b], y, gy, z, [], {"tint": Cool.PANEL * 1.22, "foot": 40.0, "thick": 24.0})
			2:
				c.panels([a, 2690.0, 2940.0, 3090.0, 3262.0, b], y, gy, z, [], {"tint": Cool.MACHINE * 1.75, "foot": 52.0, "thick": 36.0})
			4:
				var s: Array = _stuff(i)
				var m: int = c.wall_with(a, b, y, gy, z, s[0], s[1], [SLIT], 22.0)
				k.face(m, "t", Vector3(SLIT.position.x, SLIT.end.y, z - 22.0), Vector3(SLIT.end.x, SLIT.end.y + 5.0, z))      # 틈의 첫 단
				k.face(m, "r", Vector3(SLIT.position.x - 5.0, SLIT.position.y, z - 22.0), Vector3(SLIT.position.x, SLIT.end.y, z))
				k.face(m, "l", Vector3(SLIT.end.x, SLIT.position.y, z - 22.0), Vector3(SLIT.end.x + 5.0, SLIT.end.y, z))
			_:
				var s: Array = _stuff(i)
				c.wall_with(a, b, y, gy, z, s[0], s[1], [], 40.0)

# ── 1구역. 줄을 세우던 홀 ───────────────────────────────────

func _hall() -> void:
	var z: float = float(ZONES[0][2])
	c.queue_rail([382.0, 516.0, 642.0, 786.0, 912.0], gy, -404.0)
	c.queue_rail([426.0, 548.0, 700.0, 826.0, 958.0], gy, -316.0)
	c.counter(1006.0, 1142.0, gy, -372.0, -322.0, 60.0, G.GUARD)
	c.hang_sign("check", 826.0, 172.0, -330.0, float(ZONES[0][3]), {"half": Vector2(96.0, 25.0), "board": Color(0.016, 0.020, 0.018), "ink": Color(0.780, 0.840, 0.800)})
	c.steel_door(116.0, gy, z, 27.0, 90.0, Cool.PANEL * 1.0)
	# 들어온 문. 왼쪽 벽에 난 두 짝짜리 문이다
	k.solid(Vector3(LEFT, gy - 104.0, -262.0), Vector3(LEFT + 4.0, gy, -138.0), Kit.M.PAINT, {"tint": Cool.MACHINE * 1.4, "wear": 0.3, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.6}, {"sides": "r"})
	for q in [[-257.0, -201.0], [-199.0, -143.0]]:
		k.solid(Vector3(LEFT + 4.0, gy - 98.0, float(q[0])), Vector3(LEFT + 6.0, gy - 2.0, float(q[1])), Kit.M.PAINT, {"tint": Cool.PANEL * 1.1, "wear": 0.3, "b": Vector4(0.6, 0.0, 0.0, 0.0), "r": 0.4}, {"sides": "r"})
	c.cctv(Vector3(1196.0, float(ZONES[0][3]), -210.0), -1.0)
	c.bench(182.0, 9, gy, z + 16.0, Color(0.052, 0.062, 0.058), [6])      # 문 옆의 기다리는 의자. 한 자리가 떨어져 나갔다

# ── 2구역. 유리 부스 ───────────────────────────────────────

func _booth() -> void:
	c.glass_booth(1752.0, 2056.0, DESK, 164.0, gy, float(ZONES[1][3]), Vector2(8.5, 46.0), G.BOOTH)

# ── 3구역. 가방을 들여다보는 기계 ──────────────────────────────

func _scan() -> void:
	c.scanner(2790.0, 3030.0, gy, -236.0, -150.0, G.SCAN)

# ── 4구역. 얼굴을 찍는 자리 ────────────────────────────────

func _photo() -> void:
	c.photo_spot(4165.0, gy, float(ZONES[3][2]), 34.0, G.PHOTO, ground)
	_in("skin")
	k.letters("who", Vector3(4165.0, 128.0, LANE), 46.0, Kit.F.WALL, PAINT_W, 0.86)
	_in("near")
	c.steel_door(3650.0, gy, float(ZONES[3][2]), 30.0, 96.0, Cool.MACHINE * 1.2)

# ── 5구역. 벽에 낸 틈 ─────────────────────────────────────

func _slit() -> void:
	var z: float = float(ZONES[4][2])
	var in_: Rect2 = c.embrasure(SLIT, z, _stuff(4)[1], 22.0, 95.0, G.SLIT)
	var x: float = in_.get_center().x
	p.chunk(Vector3(x + 152.0, 546.0, z), Vector3(x + 196.0, 559.0, z + 14.0), Cool.SHEET * 0.55, 0.45, 1.2, "lrt")      # 서류를 밀어 넣는 서랍
	k.card(z + 2.0)
	p.plate(Vector3(x - 176.0, 536.0, z), Vector3(x - 152.0, 552.0, z + 1.8), Cool.SHEET * 0.45, 0.45)
	for i in 3:
		k.block(Vector3(x - 172.0, 539.6 + 3.8 * float(i), z + 1.6), Vector3(x - 156.0, 541.2 + 3.8 * float(i), z + 2.2), Kit.M.PLAIN, Cool.DULL)
	k.uncard()
	c.steel_door(4766.0, gy, z, 31.0, 98.0, Cool.MACHINE * 1.05)

# ── 발판 ──────────────────────────────────────────────────

func _decks() -> void:
	var at: Array[Vector3] = c.decks(map)
	for i in [0, 1]:
		c.hung(at[i].x, at[i].y, at[i].z, ROOF, [at[i].x + 22.0, at[i].y - 22.0], -56.0)
	for i in [2, 3]:
		c.stand(at[i].x, at[i].y, at[i].z, gy, -56.0, 6.4, {"rail": 33.0})
	c.pylon(at[4].x, at[4].y, at[4].z, gy, 6.0, true)
	c.pylon(at[5].x, at[5].y, at[5].z, gy, 6.0, false)
	for i in [6, 7]:
		c.pylon(at[i].x, at[i].y, at[i].z, gy, 11.0, false)
	for i in [8, 9]:
		c.ledge(at[i].x, at[i].y, at[i].z, float(ZONES[4][2]), [[at[i].x + 36.0, 13.0], [at[i].y - 36.0, 13.0]])
	c.ledge(at[10].x, at[10].y, at[10].z, float(ZONES[5][2]), [[at[10].x + 40.0, 19.0], [at[10].y - 40.0, 19.0]], {"foot": gy})

func _exit() -> void:
	k.solid(Vector3(SIDE, UP, float(ZONES[5][2])), Vector3(SIDE + 6.0, gy, -16.0), Kit.M.CONCRETE, _conc(0.92, 150.0), {"sides": "l", "hollow": true})
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR
	dev.base = ground
	dev.mount(map, NAME, -150.0, Kit.M.CONCRETE, _conc(0.92, 150.0))
	placed = dev.place(map, NAME)

# ── 구역을 나누는 띠와 번호 ───────────────────────────────────

# 벽이 두꺼워질 때마다 바닥의 띠가 한 줄씩 는다
func _bands() -> void:
	for i in ZONES.size() - 1:
		var x: float = (float(ZONES[i][1]) + float(ZONES[i + 1][0])) * 0.5
		_in("skin")
		k.letters(str(i + 1), Vector3(x, 336.0, LANE), [31.0, 44.0, 60.0, 76.0, 90.0][i], Kit.F.WALL, PAINT_W, 0.86)
		_in("near")
		for j in i + 1:
			k.mark(Kit.K.STRIPE, Vector3(x + 20.0 * (float(j) - float(i) * 0.5), gy, -27.0), Vector2(6.0, 33.0), Kit.F.TOP, Color(0.420, 0.450, 0.425), 0.74)

# ── 빛 ─────────────────────────────────────────────────────

func _lights() -> void:
	_in("near")
	c.fill(-200.0, 6600.0, 40.0, 0.24, {"group": G.FILL, "col": Color(0.90, 1.0, 0.95)})
	# 1구역의 천장에 박은 넓은 판. 넷 가운데 표지판 위의 것과 문가의 것만 살아 있다
	for e in [[206.0, -270.0, 6.0], [520.0, -210.0, 0.0], [838.0, -280.0, 12.4], [1108.0, -230.0, 0.0]]:
		c.troffer(float(e[0]), float(ZONES[0][3]), float(e[1]), Vector2(62.0, 28.0), float(e[2]), G.PANEL)
	# 2구역의 천장에는 하나만 남아 있다. 나머지는 부스의 빛이다
	c.troffer(1412.0, float(ZONES[1][3]), -260.0, Vector2(50.0, 24.0), 14.0, G.PANEL)
	c.troffer(2306.0, float(ZONES[1][3]), -250.0, Vector2(50.0, 24.0), 0.0, G.PANEL)
	# 3구역. 뒷벽과 천장이 만나는 홈에서 나오는 빛이 벽을 훑고 내려온다
	c.cove(2584.0, 3010.0, float(ZONES[2][3]), float(ZONES[2][2]), 78.0, G.SLOT)
	c.cove(3066.0, 3372.0, float(ZONES[2][3]), float(ZONES[2][2]), 0.0, G.SLOT)
	# 5구역의 문 위에 하나
	c.bulkhead(Vector3(4766.0, 476.0, float(ZONES[4][2])), 6.0, 70.0, 0.0, {"group": G.GUARD, "col": Cool.WHITE, "glass": Cool.TUBE})
