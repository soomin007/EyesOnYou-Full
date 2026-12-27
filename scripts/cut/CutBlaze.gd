class_name CutBlaze
extends CutRoom

# 드라이브를 태운 판의 첫 방(MapsEscape._destroy_first). 올 때 지나온 방을 되짚는데, 장치를 붙들던 제어가 없어져 하나씩 터진다.
# 요원이 다가가면 앞의 장치가 합선을 일으키다 터지고, 지나온 뒤는 폭발이 따라오며 불바다가 되고, 거기서 튕겨 나온 불붙은 조각이 앞에 떨어진다.
# 경비는 싸우지 않고 출구로 달아난다(Enemy.flees). 멈추지 않고 뛰면 맞지 않는다. 머뭇거리면 조각이 머리 위로 떨어진다.
# 터질 장치의 자리는 방 자료의 "blown" 에 있다. 그 방에서 요원이 빼앗았던 것들이다(MapsHome.turn).

const NEAR: float = 440.0            # 장치가 합선을 일으키기 시작하는 거리
const FUSE: float = 0.85
const REACH: float = 92.0
const SHED: float = 430.0            # 이만큼 갈 때마다 앞에 조각이 하나 떨어진다
const AHEAD: float = 350.0
const LINGER: float = 2.6            # 이만큼 머뭇거리면 머리 위로 떨어진다
const RUN_AT: float = 620.0          # 경비가 달아나기 시작하는 거리
const WARN: Color = Color(1.0, 0.60, 0.25)

var fire: CutFire = null
var _doomed: Array = []              # [장치, 터질 자리, 합선이 시작된 뒤로 흐른 시간. 아직이면 -1]
var _shed_x: float = INF
var _blast_t: float = 0.7
var _still_t: float = 0.0
var _best: float = INF               # 요원이 가장 멀리 나아간 자리
var _n: int = 0
var _last: Vector2 = Vector2.INF     # 방금 터진 자리. 조각은 거기에서 날아온다

func furnish() -> void:
	super()
	for one: Dictionary in host._map_data.get("blown", []):
		var kind: String = str(one["what"])
		var at: Vector2 = one["at"] if one.has("at") else Vector2(float(one["x"]), host.GROUND_Y)
		var d: Node2D = _maker(kind).callv("asleep", [self, at, one] if kind in ["gun", "weight"] else [self, at])
		_doomed.append([d, at, -1.0])
	fire = CutFire.of(host, 1)
	Fx.canvas(host, _paint, 1)
	_shed_x = agent().global_position.x - 240.0

func run(delta: float) -> void:
	super(delta)
	var p: Player = agent()
	var x: float = p.global_position.x
	for d: Array in _doomed:
		if float(d[2]) < 0.0 and x - (d[1] as Vector2).x < NEAR:
			d[2] = 0.0
			SfxPlayer.play_at("thread_burn", d[1])
		elif float(d[2]) >= 0.0 and float(d[2]) < FUSE:
			d[2] = float(d[2]) + delta
			if randf() < delta * 14.0:
				Fx.electric_arc(host, (d[1] as Vector2) + Vector2(randf_range(-26.0, 26.0), -8.0), (d[1] as Vector2) + Vector2(randf_range(-60.0, 60.0), randf_range(-70.0, 30.0)), WARN)
			if float(d[2]) >= FUSE:
				_burst(d, p)
	_blast_t -= delta
	if _blast_t <= 0.0:                          # 지나온 쪽에서 따라오는 폭발. 요원에게는 닿지 않는다
		_blast_t = [0.9, 0.55, 1.15][_n % 3]
		_n += 1
		var at := Vector2(x + [330.0, 500.0, 410.0, 560.0][_n % 4], host.GROUND_Y - [40.0, 190.0, 90.0][_n % 3])
		_go_off(at, [150.0, 110.0, 170.0][_n % 3], -5.0)
		fire.add(Vector2(at.x, host.GROUND_Y), [84.0, 60.0, 104.0][_n % 3], [118.0, 82.0, 150.0][_n % 3], 7.0)
	if x < _shed_x and x > host._goal_pos.x + 380.0:
		_shed_x = x - SHED
		_fling(x - AHEAD)
	_still_t = 0.0 if x < _best - 40.0 else _still_t + delta
	_best = x if x < _best - 40.0 else _best
	if _still_t > LINGER:
		_still_t = LINGER - 1.5
		_fling(x)
	for e in foes():
		if not e.flees and e.global_position.x > x - RUN_AT:
			e.flees = true
			e.dir = -1
		elif e.flees and e.global_position.x < host._goal_pos.x + 14.0:
			e.queue_free()                       # 먼저 빠져나갔다

func _go_off(at: Vector2, size: float, db: float = 0.0) -> void:
	_last = at
	Fx.explosion(host, at, size)
	FxLight.flash(at, Color(1.0, 0.64, 0.32), 2.0, 780.0, 0.4)
	SfxPlayer.play_at("bomb_explode", at, db)
	quake(4.0 + size * 0.03, 0.36)

func _burst(d: Array, p: Player) -> void:
	var at: Vector2 = d[1]
	var low := Vector2(at.x, minf(at.y, host.GROUND_Y - 40.0))
	(d[0] as Node2D).visible = false
	_go_off(low, 150.0)
	Fx.shards(host, low, Color(0.46, 0.48, 0.54), 1.8)
	fire.add(Vector2(at.x, host.GROUND_Y), 70.0, 120.0, 9.0)
	if absf(p.global_position.x - at.x) < REACH and absf(p.global_position.y - 26.0 - low.y) < REACH and not p.clear_protect:
		p.apply_knockback(Vector2(-300.0, -240.0), 0.2)
		p.take_hit(1, false, "폭발")

func _fling(x: float) -> void:
	var s := Scrap.new()
	s.stage = self
	s.from = _last if _last.is_finite() else Vector2(x + 700.0, host.GROUND_Y - 160.0)
	s.to = Vector2(x, _top_at(x))
	host.add_child(s)

# 그 자리에서 맨 위에 있는 바닥
func _top_at(x: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, host.GROUND_Y - 330.0), Vector2(x, host.GROUND_Y + 6.0), 1)
	var hit: Dictionary = host.get_world_2d().direct_space_state.intersect_ray(q)
	return host.GROUND_Y if hit.is_empty() else (hit["position"] as Vector2).y

# 곧 터질 장치 밑의 고리
func _paint(ci: Node2D) -> void:
	for d: Array in _doomed:
		if float(d[2]) >= 0.0 and float(d[2]) < FUSE:
			FallingDebris.ring(ci, Vector2((d[1] as Vector2).x, host.GROUND_Y), float(d[2]) / FUSE, REACH * 0.6)

# 폭발에 튕겨 날아온 불붙은 조각. 떨어질 자리에 고리가 먼저 서고, 조각은 둥글게 날아와 그 자리에 떨어져 잠깐 탄다.
class Scrap extends Node2D:
	const FLY: float = 1.15
	const HALF: float = 40.0

	var stage: CutBlaze = null
	var from: Vector2 = Vector2.ZERO
	var to: Vector2 = Vector2.ZERO
	var _t: float = 0.0
	var _kind: int = randi() % 60

	func _ready() -> void:
		material = Fx.material()
		z_index = 4

	func _at(k: float) -> Vector2:
		return from.lerp(to, k) + Vector2(0.0, -4.0 * 330.0 * k * (1.0 - k))

	func _physics_process(delta: float) -> void:
		_t += delta
		Peril.mark(self, to.x - HALF, to.x + HALF, to.y)
		queue_redraw()
		if _t < FLY:
			return
		var p: Player = stage.agent()
		Fx.rubble(stage.host, to, 1.0)
		Fx.spark_shower(stage.host, to + Vector2(0.0, -12.0), 1.2)
		stage.fire.add(to, 34.0, 46.0, 3.2)
		SfxPlayer.play_at("debris_near", to, 0.0, 1.2)
		if not stage.quiet() and absf(p.global_position.x - to.x) < HALF and absf(p.global_position.y - to.y) < 58.0:
			p.take_hit(1, false, "불붙은 파편")
		queue_free()

	func _draw() -> void:
		var k: float = clampf(_t / FLY, 0.0, 1.0)
		FallingDebris.ring(self, to, k, 24.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var at: Vector2 = _at(k)
		for i in 5:                                       # 꼬리를 끄는 불
			var b: float = maxf(0.0, k - 0.022 * float(i))
			Fx.shape(self, FxRecipes.K_GLOW, _at(b), Vector2.ONE * (30.0 - 4.0 * float(i)), Color(1.0, 0.46, 0.14, 0.55 - 0.09 * float(i)))
		Fx.shape(self, FxRecipes.K_ROCK, at, Vector2.ONE * 19.0, Color(0.42, 0.34, 0.30), fposmod(_t * 1.7, 1.0), _kind)
		Fx.shape(self, FxRecipes.K_CORE, at, Vector2.ONE * 7.0, Color(1.0, 0.72, 0.34, 0.8))
