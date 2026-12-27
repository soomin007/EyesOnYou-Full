class_name CaveIn
extends Node2D

# 뒤에서 무너져 오는 갱도. 벽이 밀려오는 것이 아니라 천장이 버팀틀 한 칸씩 차례로 내려앉는다. 곧은 벽이 한 줄로 몰려오는 것은 무너지는 모습이 아니라는
# 지적을 받았다(2026-12-28).
#
# 칸 하나는 이렇게 무너진다. 천장이 삐걱거리며 처지고 먼지와 자갈이 흘러내린다(CREAK). 이미 무너진 쪽부터 들쭉날쭉하게 떨어진다(DROP). 바닥에 쌓여 길을 막는다(DOWN).
# 떨어지는 덩어리에 맞은 사람만 깔린다. 쌓인 더미는 닿아도 다치지 않는 벽이다.
# 무너짐이 어디까지 왔는지는 edge 하나로 센다. edge 가 칸의 가운데에 닿는 순간 그 칸이 바닥을 때리도록, 처지고 떨어지는 때를 거꾸로 셈해 미리 시작한다.
# edge 의 빠르기는 방의 대본(CutMine)이 매 틱 정한다. 멎으면 떨어지려던 칸은 삐걱거리며 버틴다.

enum { CREAK, DROP, DOWN }

const PAGE: String = "slump"             # 구운 그림이 든 판
const TALL: float = 472.0                # 그림의 더미가 바닥에서 천장까지 닿는 높이(tools/bake/Slump.gd)
const LONG: float = 270.0                # 이보다 긴 칸은 둘로 나눈다
const SOIL: Color = Color(0.50, 0.44, 0.39)
const CREAK_T: float = 0.75              # 처지는 시간과 떨어지는 시간. 둘을 더한 만큼 먼저 알린다
const DROP_T: float = 0.50
const FOOT: float = 50.0                 # 쌓인 돌의 비탈이 칸의 끝에서 앞으로 나온 만큼
const FAST: Vector2 = Vector2(0.26, 0.36)      # 열차로 달리는 동안의 두 시간
const KEEP: int = 7                      # 남겨 두는 더미. 화면 왼쪽을 다 채우고도 남는다
const CRUSH: int = 20                    # 깔리면 사실상 끝이다
const GRAZE: int = 2                     # 달리는 열차에서 떨어진 사람은 앞으로 튕겨 나온다

var stage: CutStage = null
var speed: float = 0.0
var max_gap: float = INF                 # 앞서 달아나도 이보다 멀어지지 않는다
var catchup: float = 340.0               # 그만큼 멀어졌을 때 따라붙는 빠르기
var quick: bool = false                  # 요원이 열차로 달리고 있다. 칸이 빨리 떨어지고 소리와 먼지는 줄인다
var roof: float = 128.0
var crushed: int = 0                     # 사람이 깔린 횟수. 규칙 검사가 읽는다

var _edge: float = 0.0
var _line: float = -INF                  # 마지막으로 내려앉은 칸의 끝
var _bays: PackedVector2Array = []       # 칸마다 처음과 끝
var _next: int = 0                       # 아직 건드리지 않은 첫 칸
var _live: Array[Bay] = []               # 처지거나 떨어지는 칸
var _heaps: Array[Bay] = []              # 쌓인 더미
var _loud: float = 0.0                   # 다음 소리를 낼 때까지
var _haze: Node2D = null
var _clock: float = 0.0
var _fresh: float = 9.0                  # 마지막 칸이 떨어진 뒤 흐른 시간

# cuts 는 버팀틀이 서 있는 자리들이다. start 는 무너짐이 시작되는 자리다.
static func of(s: CutStage, cuts: Array, start: float, ceiling: float) -> CaveIn:
	var c := CaveIn.new()
	c.stage = s
	c.roof = ceiling
	c.z_index = 4                        # 요원보다 앞에 쌓인다
	c.add_to_group("chase_hazard")
	for i in cuts.size() - 1:
		var a: float = float(cuts[i])
		var b: float = float(cuts[i + 1])
		var n: int = int(ceilf((b - a) / LONG))
		for k in n:
			c._bays.append(Vector2(lerpf(a, b, float(k) / float(n)), lerpf(a, b, float(k + 1) / float(n))))
	c._line = float(cuts[0])
	c._edge = start
	s.host.add_child(c)
	c._haze = Fx.canvas(c, c._draw_haze, 2)
	return c

# 무너짐이 와 있는 자리.
func front() -> float:
	return _edge

# 쌓인 더미의 끝. 여기까지는 길이 막혔다.
func line() -> float:
	return _line

# 도중에서 다시 시작할 때 거기까지는 벌써 무너져 있다.
func start_at(at: float) -> void:
	_edge = at
	while _next < _bays.size() and (_bays[_next].x + _bays[_next].y) * 0.5 <= at:
		if _bays[_next].y > at - 1500.0:
			var one: Bay = Bay.of(self, _bays[_next], _next)
			one.lay()
			_settle(one)
		_line = _bays[_next].y
		_next += 1

# 대본이 매 틱 부른다.
func press(p: Player, delta: float) -> void:
	_edge += speed * delta
	var px: float = p.global_position.x
	if px - _edge > max_gap:
		_edge = minf(_edge + maxf(catchup - speed, 0.0) * delta, px - max_gap)
	if px < _line - 40.0 and not GameState.is_dead():        # 어떻게든 더미 속에 들어가 있으면 앞으로 튕겨 나온다
		crushed += 1
		p.take_hit(GRAZE, false, "붕괴에 휩쓸림")
		if not GameState.is_dead():
			throw(p, _line)
	var t: Vector2 = _times()
	while _next < _bays.size():
		var bay: Vector2 = _bays[_next]
		if _left(bay) > t.x + t.y:
			break
		if bay.y < stage.view_x().x - 500.0:             # 화면 뒤에서 무너진 것은 자리만 옮긴다
			_line = bay.y
			for e in stage.foes():
				if e.global_position.x < _line:
					CutStage.strike(e, 99, 0, false)
		else:
			var one: Bay = Bay.of(self, bay, _next)
			one.creak()
			_live.append(one)
		_next += 1

# 더미의 끝 b 의 앞으로 튕겨 낸다.
func throw(p: Player, b: float) -> void:
	p.global_position.x = b + 74.0
	p.reset_physics_interpolation()
	p.invuln = maxf(p.invuln, 0.9)
	p.apply_knockback(Vector2(260.0, -220.0), 0.22)

func _times() -> Vector2:
	return FAST if quick else Vector2(CREAK_T, DROP_T)

# 이 칸이 바닥을 때려야 할 때까지 남은 시간.
func _left(bay: Vector2) -> float:
	var way: float = (bay.x + bay.y) * 0.5 - _edge
	return way / speed if speed > 1.0 else (0.0 if way <= 0.0 else INF)

func _physics_process(delta: float) -> void:
	_clock += delta
	_fresh += delta
	_loud = maxf(0.0, _loud - delta)
	for one: Bay in _live.duplicate():
		one.step(delta, _left(Vector2(one.a, one.b)))
		if one.st == DOWN:
			_live.erase(one)
			_settle(one)
			_line = maxf(_line, one.b)
			_fresh = 0.0

func _process(_delta: float) -> void:
	_haze.queue_redraw()

func _settle(one: Bay) -> void:
	_heaps.append(one)
	if _heaps.size() > KEEP:
		(_heaps.pop_front() as Bay).queue_free()

# 소리를 겹쳐 내지 않는다. 열차로 달리는 동안에는 한 초에 셋씩 떨어진다.
func loud(gap: float) -> bool:
	if _loud > 0.0:
		return false
	_loud = gap
	return true

# 더미 앞에 떠 있는 흙먼지. 막 떨어졌을 때 짙고 조금씩 가라앉는다. 곧은 끝을 가린다.
func _draw_haze(ci: Node2D) -> void:
	if is_inf(_line) or _line < stage.view_x().x - 200.0:
		return
	var thick: float = 0.20 + 0.50 * exp(-_fresh * 1.1)
	for i in 9:
		var f: float = fposmod(_clock * (0.16 + 0.05 * float(i % 3)) + float(i) * 0.137, 1.0)
		var up: float = 26.0 + (TALL - 20.0) * float(i) / 8.0
		var r: float = 50.0 + 46.0 * f
		Fx.shape(ci, FxRecipes.K_STEAM, Vector2(_line + 40.0 - 0.17 * up + 78.0 * f, stage.host.GROUND_Y - up), Vector2(r, r * 0.86), Color(SOIL.r, SOIL.g, SOIL.b, thick), 0.10 + 0.78 * f, (i * 11) % 64)

# ─── 칸 하나 ───

class Bay extends Node2D:
	const N: int = 9                     # 그림을 이만큼 세로로 나누고, 나눈 금마다 때를 달리해 떨어뜨린다. 토막은 금 사이에서 기울어 이어진다
	const LAG: Array[float] = [0.0, 0.004, 0.018, 0.010, 0.032, 0.026, 0.052, 0.044, 0.074, 0.086]
	const LUMPS: Array = [[0.10, 0, 1.5], [0.24, 1, 1.1], [0.37, 2, 1.8], [0.50, 0, 1.2], [0.61, 1, 1.7], [0.73, 2, 1.2], [0.84, 0, 1.6]]      # 밑면에 매달려 함께 떨어지는 덩이 [자리의 비율, 모양, 크기]. 밑면이 반듯해 보이지 않게 한다
	const TONE: float = 0.80             # 방의 어둠에 맞춘 밝기
	const SAG: float = 14.0              # 떨어지기 전에 천장이 처지는 만큼
	const LEFT: float = -336.0           # 그림의 왼쪽 끝과 폭
	const WIDE: float = 428.0
	const HIDE: float = 70.0             # 아직 천장 속에 있는 만큼

	static var _cache: Dictionary = {}

	var cave: CaveIn = null
	var a: float = 0.0
	var b: float = 0.0
	var st: int = CREAK
	var t: float = 0.0
	var fast: bool = false
	var _y: PackedFloat32Array = []      # 금마다 바닥에서 떠 있는 만큼(음수)
	var _from: PackedFloat32Array = []   # 떨어지기 시작한 높이
	var _art: Array[MeshInstance2D] = []
	var _lumps: Array[MeshInstance2D] = []
	var _plain: Node2D = null            # 구운 그림이 없을 때
	var _crumbs: Array[FallArt.Crumbs] = []
	var _dust: Node2D = null
	var _key: int = 0
	var _hit: bool = false

	static func of(c: CaveIn, bay: Vector2, key: int) -> Bay:
		var one := Bay.new()
		one.cave = c
		one.a = bay.x
		one.b = bay.y
		one.fast = c.quick
		one._key = key
		one.position = Vector2(bay.y, c.stage.host.GROUND_Y)
		for j in N + 1:
			one._y.append(-TALL - HIDE)
			one._from.append(-TALL)
		if BakedDevice.here(PAGE):
			for j in N:
				var m: MeshInstance2D = BakedDevice.show(_slice("slump_%s" % "abc"[key % 3], j), PAGE)
				m.modulate = Color(TONE, TONE, TONE)
				one.add_child(m)
				one._art.append(m)
		else:
			one._plain = Fx.canvas(one, one._draw_plain)
		c.add_child(one)
		c.move_child(one, 0)             # 먼저 쌓인 더미의 비탈이 새로 떨어지는 덩어리의 왼쪽 끝을 가린다
		one._pose()
		return one

	static func _slice(id: String, j: int) -> ArrayMesh:
		var key: String = "%s:%d" % [id, j]
		if not _cache.has(key):
			_cache[key] = BakedDevice.new().slice(id, float(j) / float(N), float(j + 1) / float(N)).mesh()
		return _cache[key]

	func creak() -> void:
		var wide: float = b - a
		for i in 1 if fast else 3:
			var c: FallArt.Crumbs = FallArt.Crumbs.on_top(self, wide * 0.15)
			if c != null:
				c.position = Vector2(-wide * (0.5 if fast else 0.22 + 0.28 * float(i)), -TALL)
				c.deep = TALL
				_crumbs.append(c)
		if BakedDevice.here(FallArt.PAGE):
			for e: Array in LUMPS:
				if LEFT + WIDE * float(e[0]) > -wide - 30.0:
					var m: MeshInstance2D = FallArt.put(self, "chunk%d_%d" % [int(e[1]), (_key * 3 + int(float(e[0]) * 50.0)) % 8], float(e[2]))
					m.rotation = float(e[0]) * 9.0 + float(_key)
					m.modulate = Color(TONE, TONE, TONE)
					_lumps.append(m)
		_dust = Fx.canvas(self, _draw_dust, 1)
		# 이 소리를 듣고 뛴다. 열차로 달리는 동안에는 한 초에 셋씩 떨어지므로 울리지 않는다. 그때는 이어지는 울림(CutMineSound)이 알린다
		if not fast and cave.loud(0.5):
			SfxPlayer.play_at("cave_creak", Vector2((a + b) * 0.5, cave.roof + 60.0), 0.0, 1.0, "debris_near")

	# 벌써 무너져 있는 더미.
	func lay() -> void:
		st = DOWN
		_y.fill(0.0)
		_pose()
		_wall()

	func step(delta: float, left: float) -> void:
		t += delta
		var times: Vector2 = cave._times()
		match st:
			CREAK:
				var out: float = smoothstep(0.0, times.x, t)
				for j in N + 1:
					_y[j] = -TALL - HIDE + (HIDE + SAG * (0.5 + 0.5 * sin(float(j * 5 + _key)))) * out + sin(t * 47.0 + float(j) * 2.0) * 1.1 * out
				if left <= times.y and t >= times.x * 0.6:
					st = DROP
					t = 0.0
					fast = cave.quick
					_from = _y.duplicate()
			DROP:
				var done: bool = true
				var g: float = 2.0 * TALL / (times.y * times.y)
				for j in N + 1:
					var s: float = maxf(0.0, t - LAG[j] * (0.5 if fast else 1.0))
					_y[j] = minf(_from[j] + 0.5 * g * s * s, 0.0)
					done = done and _y[j] >= 0.0
				_catch()
				if done:
					_land()
		_pose()
		if _dust != null:
			_dust.queue_redraw()

	func _pose() -> void:
		var w: float = WIDE / float(N)
		for j in _art.size():
			var lean: float = (_y[j + 1] - _y[j]) / w
			_art[j].transform = Transform2D(Vector2(1.0, lean), Vector2(0.0, 1.0), Vector2(0.0, _y[j] - lean * (LEFT + w * float(j))))
		for i in _lumps.size():
			var x: float = LEFT + WIDE * float(LUMPS[LUMPS.size() - _lumps.size() + i][0])
			_lumps[i].position = Vector2(x, minf(_low(x) - 6.0, -10.0))
		if _plain != null:
			_plain.position.y = _y[2]

	# 그 자리에서 덩어리의 밑면이 떠 있는 만큼.
	func _low(x: float) -> float:
		var f: float = clampf((x - LEFT) / WIDE, 0.0, 0.999) * float(N)
		return lerpf(_y[int(f)], _y[int(f) + 1], fposmod(f, 1.0))

	# 떨어지는 토막의 밑면이 머리에 닿은 사람은 깔린다. 칸의 끝에 걸친 사람은 앞으로 밀려 나온다.
	func _catch() -> void:
		var p: Player = cave.stage.agent()
		var x: float = p.global_position.x - b
		if _hit or x > -14.0 or x < a - b - 30.0:
			return
		if position.y + _low(x) < p.global_position.y - 58.0:
			return
		_hit = true
		cave.crushed += 1
		p.take_hit(GRAZE if fast else CRUSH, false, "붕괴에 휩쓸림")
		if not GameState.is_dead():
			cave.throw(p, b)

	func _land() -> void:
		st = DOWN
		_wall()
		for c in _crumbs:
			if is_instance_valid(c):
				c.queue_free()
		_crumbs.clear()
		for m in _lumps:
			m.queue_free()
		_lumps.clear()
		if _dust != null:
			_dust.queue_free()
			_dust = null
		var host: Stage = cave.stage.host
		var p: Player = cave.stage.agent()
		if p.global_position.x > b - 30.0 and p.global_position.x < b + 60.0 and p.global_position.y > position.y - TALL:
			p.global_position.x = b + 74.0
			p.reset_physics_interpolation()
		for e in cave.stage.foes():
			if e.global_position.x < b + 6.0:
				CutStage.strike(e, 99, 0, false)
		for g: String in ["exp_orb", "heal_shard"]:      # 묻힌 구슬이 돌 위로 비쳐 보이지 않게 한다
			for n in get_tree().get_nodes_in_group(g):
				if (n as Node2D).global_position.x < b + 10.0:
					n.queue_free()
		var dust := Color(0.42, 0.38, 0.35)
		var near: float = clampf(1.0 - (p.global_position.x - b - 160.0) / 900.0, 0.3, 1.0)
		if fast:
			Fx.smoke_pop(host, Vector2(b + 10.0, position.y - 150.0), 2.0, dust)
			Fx.rubble(host, Vector2(b + 26.0, position.y - 120.0), 1.4)
			if cave.loud(0.34):
				SfxPlayer.play_at("cave_fall", Vector2(b, position.y - 100.0), -4.0, 1.12, "collapse")
				cave.stage.quake(3.5, 0.16)
			return
		SfxPlayer.play_at("cave_fall", Vector2(b, position.y - 100.0), -5.0 * (1.0 - near), 1.0, "collapse")
		cave.stage.quake(8.0 * near, 0.34)
		for e: Array in [[52.0, 22.0, 2.4], [16.0, 150.0, 2.0], [-22.0, 330.0, 1.8]]:
			Fx.smoke_pop(host, Vector2(b + float(e[0]), position.y - float(e[1])), float(e[2]), dust)
		Fx.rubble(host, Vector2(b + 60.0, position.y - 14.0), 1.8)
		FallArt.scatter(host, Vector2(b + 66.0, position.y - 26.0), PackedVector3Array(), 1.5)

	# 쌓인 더미는 오를 수 없는 비탈이다. 그림의 오른쪽 면을 따라간다(tools/bake/Slump.gd 의 face_x).
	func _wall() -> void:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var col := CollisionPolygon2D.new()
		col.polygon = PackedVector2Array([Vector2(-420.0, -TALL - 400.0), Vector2(-46.0, -TALL - 400.0), Vector2(-46.0, -TALL), Vector2(-8.0, -TALL * 0.42), Vector2(34.0, -40.0), Vector2(FOOT, 0.0), Vector2(-420.0, 0.0)])
		body.add_child(col)
		add_child(body)

	# 처진 천장의 틈에서 흘러내리는 먼지와, 떨어지는 덩어리 앞을 먼저 가는 먼지.
	func _draw_dust(ci: Node2D) -> void:
		var wide: float = b - a
		if st == CREAK:
			var k: float = clampf(t / maxf(cave._times().x, 0.01), 0.0, 1.0)
			for i in 2 if fast else 4:
				FallingDebris.dust(ci, Vector2(-wide * (0.14 + 0.25 * float(i)), -TALL + 4.0), t + float(i) * 0.3, k, 16.0)
			ci.draw_set_transform(Vector2(-wide * 0.5, -1.0), 0.0, Vector2(1.0, FallingDebris.FLAT))      # 바닥에 짙어지는 그늘
			Fx.band(ci, Vector2.ZERO, 0.0, wide * 0.62, Color(0.0, 0.0, 0.01, 0.62 * k), 28)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		for j in 7:
			var x: float = LEFT + WIDE * (float(j) + 0.5) / 7.0
			var at := Vector2(x, _low(x))
			if at.x < -wide - 40.0:
				continue
			for i in 2:
				Fx.shape(ci, FxRecipes.K_STEAM, at + Vector2(-16.0 + 30.0 * float(i), 6.0 - 20.0 * float(i)), Vector2(58.0, 46.0), Color(SOIL.r, SOIL.g, SOIL.b, 0.66), 0.28 + 0.2 * float(i), (j * 7 + i * 13) % 64)

	# 구운 그림이 없을 때의 더미.
	func _draw_plain(ci: Node2D) -> void:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(LEFT, -TALL - 60.0), Vector2(-46.0, -TALL - 60.0), Vector2(-10.0, -TALL * 0.42), Vector2(50.0, 0.0), Vector2(LEFT, 0.0)]), Color(0.06, 0.054, 0.052))
		for i in 26:
			var up: float = TALL * float(i % 9) / 8.0
			var r: float = 34.0 + 10.0 * float((i * 7) % 4)
			var tone: float = 0.20 + 0.04 * float((i * 5) % 5)
			Fx.shape(ci, FxRecipes.K_ROCK, Vector2(46.0 - 0.2 * up - r - 104.0 * float(i / 9), -up - 14.0), Vector2.ONE * r, Color(tone, tone * 0.95, tone * 0.9), float(i % 7) * 0.14, (i * 17) % 61)
