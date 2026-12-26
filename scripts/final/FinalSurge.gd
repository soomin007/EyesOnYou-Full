class_name FinalSurge
extends Node2D

# 요원이 막 1의 끝에서 끊은 장치(GameState.held)의 케이블을 전기가 거슬러 오르는 모습. VEIL 은 그 장치에 손대지 않겠다고 약속했으므로
# 하늘빛은 어디에도 나오지 않는다. 플러그가 있던 소켓에서 하얀 불꽃이 튀고, 그 불꽃이 보랏빛을 끌며 케이블을 타고 올라가 케이블을 쥔 집게에 닿는다.
# 언제 시작해서 얼마 만에 닿는지는 장치가 정한다(FinalWork.short_out). 닿은 다음의 일은 VEIL 이 이어받은 장치가 쳤을 때와 같다.

const HOT: Color = Color(0.96, 0.92, 1.0)        # 불꽃의 머리
const AFTER: float = 0.55                # 닿은 다음 소켓의 불꽃이 잦아드는 시간
const EVERY: float = 0.07                # 불똥이 떨어지는 사이
const GAP: float = 150.0                 # 뽑힌 플러그가 소켓에서 이만큼 멀어질 때까지는 둘 사이로 전기가 건너뛴다

var work: FinalWork = null
var wire: FinalWire = null
var secs: float = 1.0                    # 집게에 닿기까지
var t: float = 0.0
var _spit: float = 0.0
var _at: Vector2 = Vector2.ZERO          # 불꽃의 머리가 있는 자리
var _seat: Vector2 = Vector2.ZERO
var _light: Node2D = null

static func of(w: FinalWork, long: float) -> FinalSurge:
	var s := FinalSurge.new()
	s.work = w
	s.wire = w.wire
	s.secs = long
	s._seat = w.ring_of(w.side)
	s._at = s._seat
	return s

func _ready() -> void:
	z_index = 4
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_light = Fx.canvas(self, _paint)
	wire.surge = 0.0

# 불꽃이 케이블을 거슬러 오른 정도(0~1). 갈수록 빨라진다.
func climbed() -> float:
	return pow(clampf(t / secs, 0.0, 1.0), 1.35)

func _physics_process(delta: float) -> void:
	if work.stage.falling:
		return
	t += delta
	if t >= secs + AFTER or (t < secs and not work.taken()):      # 장이 끝나 싸움이 멎었으면 불꽃도 그친다
		queue_free()
		return
	if t >= secs:
		return
	wire.surge = climbed()
	_at = wire.surge_at(wire.surge)
	FxLight.hold(_at, FinalWork.VIOLET.lerp(HOT, 0.45), 2.2, 260.0, 46.0)
	_spit -= delta
	if _spit <= 0.0:
		_spit = EVERY
		Fx.hit_sparks(work.stage.host, _at, 0, HOT)

func _process(_delta: float) -> void:
	_light.queue_redraw()

func _paint(ci: Node2D) -> void:
	var form: int = int(t * 12.0)             # 꺾인 모양만 바뀌고 밝기는 그대로다
	var v: Color = FinalWork.VIOLET
	var seat: float = 1.0 if t < secs else 1.0 - (t - secs) / AFTER
	Fx.shape(ci, FxRecipes.K_GLOW, _seat, Vector2(44.0, 44.0), Color(v.r, v.g, v.b, 0.75 * seat))
	Fx.shape(ci, FxRecipes.K_CORE, _seat, Vector2(9.0, 9.0), Color(HOT.r, HOT.g, HOT.b, seat))
	for i in 2:
		var to: Vector2 = _seat + Vector2.from_angle(1.9 * float(form) + PI * float(i)) * 26.0
		Fx.bolt(ci, _seat, to, 7.0, Color(HOT.r, HOT.g, HOT.b, 0.85 * seat), form + i * 5)
	if t >= secs:
		return
	var plug: Vector2 = wire.surge_at(0.0)
	var gap: float = _seat.distance_to(plug)
	if gap > 30.0 and gap < GAP:
		Fx.bolt(ci, _seat, plug, 13.0, Color(HOT.r, HOT.g, HOT.b, 0.95), form)
		Fx.bolt(ci, _seat, plug, 20.0, Color(v.r, v.g, v.b, 0.8), form + 9)
	var k: float = wire.surge
	for i in 3:                               # 머리의 바로 뒤에서 케이블을 휘감는 불꽃
		var a: Vector2 = wire.surge_at(maxf(k - 0.055 * float(i), 0.0))
		var b: Vector2 = wire.surge_at(maxf(k - 0.055 * float(i + 1), 0.0))
		if a.distance_squared_to(b) > 16.0:
			Fx.bolt(ci, a, b, 11.0, Color(HOT.r, HOT.g, HOT.b, 0.9 - 0.25 * float(i)), form + i * 3)
	Fx.shape(ci, FxRecipes.K_GLOW, _at, Vector2(54.0, 54.0), Color(v.r, v.g, v.b, 0.95))
	Fx.shape(ci, FxRecipes.K_GLOW, _at, Vector2(24.0, 24.0), Color(HOT.r, HOT.g, HOT.b, 1.0))
	Fx.shape(ci, FxRecipes.K_CORE, _at, Vector2(9.0, 9.0), Color(1.0, 1.0, 1.0, 1.0))
