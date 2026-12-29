class_name FallArt
extends RefCounted

# 3D 로 구운 떨어지는 것들. 천장에서 떨어지는 콘크리트 덩이와 그 조각(FallingDebris), SENTINEL 의 폭탄과 미사일(Bomb, BossMissile)이 쓴다. 찍는 쪽은 tools/bake/Fall.gd 다.
# 판을 받지 못한 곳(on 이 거짓)에서는 부르는 쪽이 예전 그림을 그린다.

const PAGE: String = "fall"
const KINDS: int = 3
const STEPS: int = 8                     # 앞으로 구르는 반 바퀴를 찍은 장수. 나머지 반 바퀴는 위아래로 뒤집어 쓴다(Fall.gd 의 머리말)
# 조각의 반 크기. 바닥에 닿는 높이를 여기서 셈한다. 앞의 여섯은 bit0~5, 뒤의 둘은 덩이를 줄여 쓴 큰 토막이다
const BITS: Array[Vector2] = [Vector2(7.6, 5.6), Vector2(6.2, 4.4), Vector2(4.8, 4.2), Vector2(6.6, 4.0), Vector2(3.8, 2.8), Vector2(2.9, 2.4)]
const HUNK: float = 0.46                 # 큰 토막은 덩이를 이만큼 줄여 쓴다
const CROWD: int = 7                     # 바닥에 흩어진 무더기가 이보다 많아지면 오래된 것부터 치운다
const NOWHERE: float = -100000.0

static var _mesh: Dictionary = {}

static func on() -> bool:
	return BakedDevice.here(PAGE)

# 조각 하나의 메시. grow 는 배율이고, roof 를 적으면 그 높이(월드 y) 위는 그리지 않는다.
static func mesh(id: String, grow: float = 1.0, roof: float = NOWHERE, light: bool = false) -> ArrayMesh:
	var key: String = "%s:%.2f:%.0f:%d" % [id, grow, roof, int(light)]
	if not _mesh.has(key):
		var o: Dictionary = {"grow": Vector2(grow, grow), "own": Color.WHITE if light else Color.BLACK}
		if light:
			o["kind"] = BakedDevice.Kind.LIGHT
		elif roof > NOWHERE:
			o["roof"] = roof
		_mesh[key] = BakedDevice.new().part(id, Vector2.ZERO, o).mesh()
	return _mesh[key]

static func put(host: Node, id: String, grow: float = 1.0, light: bool = false) -> MeshInstance2D:
	var n: MeshInstance2D = BakedDevice.show(mesh(id, grow, NOWHERE, light), PAGE)
	host.add_child(n)
	return n

# 덩이를 turns 바퀴만큼 앞으로 굴린 모습으로 바꾸고, 화면 안에서는 angle 만큼 돌린다.
static func tumble(n: MeshInstance2D, kind: int, turns: float, angle: float, grow: float = 1.0, roof: float = NOWHERE) -> void:
	var step: int = int(fposmod(turns, 1.0) * float(STEPS * 2)) % (STEPS * 2)
	n.mesh = mesh("chunk%d_%d" % [kind, step % STEPS], grow, roof)
	n.scale = Vector2(1.0, 1.0 if step < STEPS else -1.0)
	n.rotation = angle

const DECK: float = 12.0          # 발판 두께의 절반. FallingDebris.DECK_HALF 와 같다

# 돌조각이 얹힐 수 있는 면. 발판의 목록(StageGimmicks._debris_mark_platforms 의 꼴)과 지면의 높이를 받아 (왼쪽 끝, 오른쪽 끝, 윗면의 y)로 바꾼다.
static func floors(plats: Array, ground: float) -> PackedVector3Array:
	var out := PackedVector3Array([Vector3(-INF, INF, ground)])
	for pe in plats:
		var pd: Dictionary = pe
		out.append(Vector3(float(pd.get("x_min", 0.0)), float(pd.get("x_max", 0.0)), float(pd.get("y", ground)) - DECK))
	return out

# 덩이가 바닥에 부딪혀 깨졌다. 조각이 튀어 한두 번 튕기고 굴러 멎었다가 사라진다. on_what 은 조각이 얹힐 면이고(floors), 발판 밖으로 굴러간 조각은 그 아래의 면까지 떨어진다.
static func scatter(parent: Node, at: Vector2, on_what: PackedVector3Array = PackedVector3Array(), scl: float = 1.0) -> Node2D:
	if parent == null or not parent.is_inside_tree() or not on():
		return null
	var old: Array[Node] = parent.get_tree().get_nodes_in_group("fallen_bits")
	if old.size() >= CROWD:
		old[0].queue_free()
	var n := Bits.new()
	for f in on_what:
		n.rests.append(Vector3(f.x - at.x, f.y - at.x, f.z - at.y))
	if on_what.is_empty():
		n.rests.append(Vector3(-INF, INF, 0.0))
	n.scl = scl
	n.key = int(absf(at.x) * 3.0 + absf(at.y))
	parent.add_child(n)
	n.global_position = at
	return n

# 틈에서 떨어지는 부스러기 몇 개. 떨어지기 전에 천장이 헐거워진 것을 보여 준다. 부르는 쪽이 이 노드를 틈의 자리에 두고 deep 에 바닥까지의 거리를 적는다.
class Crumbs:
	extends Node2D

	const COUNT: int = 6

	var t: float = 0.0
	var deep: float = 400.0
	var wide: float = 17.0
	var _all: Array[MeshInstance2D] = []

	static func on_top(host: Node, w: float) -> Crumbs:
		if not FallArt.on():
			return null
		var c := Crumbs.new()
		c.wide = w
		for i in COUNT:
			c._all.append(FallArt.put(c, "bit%d" % (i % 3 + 3), 0.55 + 0.12 * float(i % 4)))
			c._all[i].visible = false
		host.add_child(c)
		return c

	func _process(delta: float) -> void:
		t += delta
		for i in _all.size():
			var s: float = t - 0.05 - 0.11 * float(i)
			var y: float = 60.0 * s + 700.0 * s * s
			_all[i].visible = s > 0.0 and y < deep - 3.0
			_all[i].position = Vector2(sin(float(i) * 2.4) * wide, y)
			_all[i].rotation = s * (5.0 + float(i)) * (1.0 if i % 2 == 0 else -1.0)

class Bits:
	extends Node2D

	const STAY: float = 0.9
	const GONE: float = 0.45
	const PULL: float = 1700.0
	const COUNT: int = 9

	var rests: PackedVector3Array = []       # 얹힐 면. 이 노드의 자리에서 잰 (왼쪽 끝, 오른쪽 끝, 높이)
	var scl: float = 1.0
	var key: int = 0
	var sink: float = INF                     # 이 아래로 내려간 조각은 감춘다(ride)
	var _t: float = 0.0
	var _all: Array[Bit] = []

	class Bit:
		var node: MeshInstance2D = null
		var at := Vector2.ZERO
		var v := Vector2.ZERO
		var half := Vector2.ONE
		var spin: float = 0.0
		var turn: float = 0.0
		var laid: bool = false
		var free: bool = false               # 딛고 있던 것이 꺼졌다(spill)

		# 돌아간 조각의 가운데에서 바닥까지
		func low() -> float:
			return sqrt(pow(half.x * sin(turn), 2.0) + pow(half.y * cos(turn), 2.0))

	func _ready() -> void:
		add_to_group("fallen_bits")
		z_index = 1
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		# 제 난수를 쓴다. 게임의 난수를 건드리면 그림을 켜고 끌 때 싸움이 달라진다
		var rng := RandomNumberGenerator.new()
		rng.seed = 7717 + key
		for i in COUNT:
			var b := Bit.new()
			var big: bool = i < 2
			var side: float = 1.0 if (i + key) % 2 == 0 else -1.0
			if big:
				var grow: float = HUNK * scl * rng.randf_range(0.85, 1.1)
				b.node = FallArt.put(self, "chunk%d_%d" % [(key + i) % KINDS, rng.randi_range(0, STEPS - 1)], grow)
				b.half = Vector2(19.0, 13.5) * grow
			else:
				var grow: float = scl * rng.randf_range(0.85, 1.25)
				var id: int = (i - 2) % BITS.size()
				b.node = FallArt.put(self, "bit%d" % id, grow)
				b.half = BITS[id] * grow
			b.at = Vector2(side * rng.randf_range(2.0, 14.0), -rng.randf_range(8.0, 20.0))
			b.v = Vector2(side * rng.randf_range(50.0, 150.0 if big else 290.0), -rng.randf_range(110.0, 220.0 if big else 430.0))
			b.turn = rng.randf_range(-PI, PI)
			b.spin = side * rng.randf_range(4.0, 13.0)
			_all.append(b)
		_lay()

	func _process(delta: float) -> void:
		_t += delta
		if _t > STAY + GONE:
			queue_free()
			return
		var dt: float = minf(delta, 1.0 / 30.0)
		for b in _all:
			if not b.laid:
				_roll(b, dt)
		_lay()
		if _t > STAY:
			modulate = DeviceArt.fade(1.0 - (_t - STAY) / GONE)

	# foot 보다 아래에 있는 면 가운데 가장 가까운 것의 높이
	func _rest(x: float, foot: float) -> float:
		var y: float = INF
		for f in rests:
			if x >= f.x and x <= f.y and f.z >= foot - 9.0:
				y = minf(y, f.z)
		return y

	# 달리는 것에 얹혔다. 굴러떨어진 조각은 땅에 닿는 데서 감춘다. 이 노드가 열차를 따라가므로, 땅에 남기면 열차와 같은 빠르기로 바닥을 미끄러진다.
	func ride() -> void:
		for i in range(rests.size() - 1, -1, -1):
			if is_inf(rests[i].x):
				sink = rests[i].z
				rests.remove_at(i)

	# 월드의 x 가 from~to 인 데서 딛고 있던 것이 꺼졌다. 그 위의 조각이 떨어진다.
	func spill(from: float, to: float) -> void:
		for b in _all:
			var x: float = global_position.x + b.at.x
			if not b.free and x >= from and x <= to:
				b.free = true
				b.laid = false
				b.v = Vector2(0.0, 30.0)
				b.spin = 3.0 if b.at.x > 0.0 else -3.0

	func _roll(b: Bit, dt: float) -> void:
		var y: float = INF if b.free else _rest(b.at.x, b.at.y + b.low())
		b.v.y += PULL * dt
		b.at += b.v * dt
		b.turn += b.spin * dt
		var low: float = b.low()
		if b.at.y < y - low or b.v.y <= 0.0:
			b.laid = b.at.y > 3000.0
			return
		var r: float = (b.half.x + b.half.y) * 0.5
		b.at.y = y - low
		if b.v.y > 130.0:                                    # 튕긴다
			b.v = Vector2(b.v.x * 0.66, -b.v.y * 0.30)
			b.spin = b.v.x / r
			return
		b.v.y = 0.0                                          # 구르다가 넓은 쪽으로 눕는다
		b.v.x = move_toward(b.v.x, 0.0, 420.0 * dt)
		b.spin = b.v.x / r
		if absf(b.v.x) < 26.0:
			var flat: float = roundf(b.turn / PI) * PI
			b.v.x = 0.0
			b.spin = 0.0
			b.turn = move_toward(b.turn, flat, 7.0 * dt)
			b.at.y = y - b.low()
			b.laid = is_equal_approx(b.turn, flat)

	func _lay() -> void:
		for b in _all:
			b.node.position = b.at
			b.node.rotation = b.turn
			b.node.visible = b.free or b.at.y < sink
