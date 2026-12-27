class_name CutShaft
extends CutRoom

# 파기한 판의 승강로(MapsEscape._escape_destroy_shaft). 아래에서 불이 층층이 올라온다. 한결같은 빠르기로 차오르지 않는다.
# 층의 문틈이 먼저 달아오르고, 그 층이 터지면서 양쪽 문에서 불길이 뿜어 나오고, 불은 단숨에 그 문턱까지 오른다.
# 데면 한 칸을 잃고 불길에 밀려 솟는다. 깊이 잠기면 끝이다. 쓰러지면 이 방의 처음부터 다시 한다(GameState.register_death).

const SPEED: float = 90.0            # 한 층을 버티다 터지는 것까지 친 평균 빠르기
const CATCH: float = 220.0           # 요원이 멀리 달아났을 때
const GAP: float = 430.0             # 이보다 멀어지지 않는다. 불이 화면의 아래쪽에 늘 보이는 거리다
const WAIT: float = 0.35             # 층 사이의 길에서 이만큼은 천천히 오르고 나머지를 단숨에 오른다
const GLOW_T: float = 1.3            # 문틈이 달아오르는 시간
const DEEP: float = 190.0            # 이보다 깊이 잠기면 끝이다
const FLOORS: Array[float] = [2170.0, 1850.0, 1530.0, 1210.0, 890.0, 560.0]      # 구운 그림의 문턱(tools/bake/rooms/escape_destroy_0.gd 의 SILL)
const DOORS: Array[float] = [246.0, 956.0]

var fire: CutFire = null
var _pace: float = 2260.0            # 평균 빠르기로 오르는 자리. 불의 윗변은 이것을 층에 맞춰 당기고 늦춘 것이다
var _floor: int = 0                  # 다음에 터질 층
var _glow: Node2D = null
var _burnt: float = 0.0
var _roar: float = 0.0

func furnish() -> void:
	super()
	fire = CutFire.of(host, 4)
	fire.add_to_group("chase_hazard")
	fire.span = Vector2(0.0, 1280.0)
	_glow = Fx.canvas(host, _paint, 1)

# 이 자리까지 불이 찼다.
func front() -> float:
	return fire.rise

func run(delta: float) -> void:
	super(delta)
	var p: Player = agent()
	var y: float = p.global_position.y
	_pace -= SPEED * delta
	if _pace - y > GAP:
		_pace = maxf(_pace - (CATCH - SPEED) * delta, y + GAP)
	fire.rise = _edge(_pace)
	while _floor < FLOORS.size() and _pace <= FLOORS[_floor] + _reach(_floor) * (1.0 - WAIT):
		_blow(_floor)
		_floor += 1
	_glow.queue_redraw()
	_roar -= delta
	if _roar <= 0.0:
		_roar = 1.4
		SfxPlayer.play_at("thread_burn", Vector2(640.0, minf(fire.rise, y + 420.0)), -4.0, 0.62)
		quake(2.0, 0.5)
	_burnt = maxf(0.0, _burnt - delta)
	if y > fire.rise + 10.0 and _burnt <= 0.0 and not quiet() and not p.clear_protect:
		_burnt = 0.8
		p.velocity.y = -760.0
		p.take_hit(20 if y > fire.rise + DEEP else 1, false, "차오르는 불")
		SfxPlayer.play_at("spike_hit", p.global_position, -4.0)

# 이 층의 문턱에서 바로 아래층의 문턱까지.
func _reach(i: int) -> float:
	return (FLOORS[i - 1] if i > 0 else FLOORS[0] + 200.0) - FLOORS[i]

# 평균 자리 at 에서 불의 윗변이 있는 높이. 층마다 앞의 (1 - WAIT) 동안은 35%만 오르고, 터진 다음 나머지를 오른다.
func _edge(at: float) -> float:
	for i in FLOORS.size():
		if at > FLOORS[i]:
			var from: float = FLOORS[i] + _reach(i)
			var k: float = clampf((from - at) / _reach(i), 0.0, 1.0)
			var held: float = 1.0 - WAIT
			return from - _reach(i) * (k / held * 0.35 if k < held else 0.35 + 0.65 * smoothstep(0.0, 1.0, (k - held) / WAIT))
	return at

func _blow(i: int) -> void:
	for n in DOORS.size():
		var at := Vector2(DOORS[n], FLOORS[i] - 70.0)
		Fx.explosion(host, at, [190.0, 160.0][(n + i) % 2], Color.WHITE, 0.10 * float(n))
		FxLight.flash(at, Color(1.0, 0.62, 0.28), 2.4, 900.0, 0.5)
	Fx.shards(host, Vector2(DOORS[i % 2], FLOORS[i] - 60.0), Color(0.46, 0.44, 0.42), 2.2)
	SfxPlayer.play_at("bomb_explode", Vector2(DOORS[i % 2], FLOORS[i]), 1.0)
	quake(12.0, 0.6)

# 곧 터질 층의 문틈에서 새어 나오는 빛
func _paint(ci: Node2D) -> void:
	if _floor >= FLOORS.size():
		return
	var line: float = FLOORS[_floor] + _reach(_floor) * (1.0 - WAIT)
	var k: float = clampf(1.0 - (_pace - line) / (SPEED * GLOW_T), 0.0, 1.0)
	if k <= 0.0:
		return
	var beat: float = 0.8 + 0.2 * sin(clock() * 14.0)
	for x in DOORS:
		var at := Vector2(x, FLOORS[_floor] - 78.0)
		Fx.shape(ci, FxRecipes.K_GLOW, at, Vector2(190.0, 170.0), Color(1.0, 0.36, 0.10, 0.55 * k * beat))
		Fx.shape(ci, FxRecipes.K_GLOW, at, Vector2(74.0, 90.0), Color(1.0, 0.62, 0.26, 0.75 * k * beat))
