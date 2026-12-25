class_name FinalStrand
extends Node2D

# 팽팽히 당긴 케이블 한 줄. 흐리게 달아오르다가 탄다. 타는 동안에만 맞는다.
# 첫째 장과 둘째 장에서는 두 집게가 맞당기고, 셋째 장에서는 보스가 두 층에 한 줄씩 건다. 같은 일이므로 같은 그림으로 알린다.
# 색은 달군 쇠의 주황이다. 보랏빛은 쏘아 뽑을 케이블의 색이라, 닿으면 다치는 줄까지 같은 색이면 다가갈지 달아날지를 정할 수 없다.

const SLACK: float = 26.0                # 처음에 늘어진 깊이. 순식간에 팽팽해진다
const HOT: Color = Color(1.0, 0.50, 0.16)
const WHITE: Color = Color(1.0, 0.86, 0.62)      # 타는 동안의 속

var clock: float = 0.0                   # 싸움의 시계. 멈추면 그림도 멈춘다
var _a: Vector2 = Vector2.ZERO
var _b: Vector2 = Vector2.ZERO
var _k: Vector2 = Vector2.ZERO           # x 는 달아오른 정도, y 는 타는 정도
var _sag: float = SLACK
var _body: MeshInstance2D = null
var _light: Node2D = null

static func hang(host: Node2D, body_z: int, light_z: int) -> FinalStrand:
	var s := FinalStrand.new()
	host.add_child(s)
	if BakedDevice.here(FinalWire.PAGE):
		s._body = BakedDevice.blank(s, body_z, "Strand")
	s._light = Fx.canvas(s, s._paint, light_z)
	return s

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false

# 화면을 그릴 때마다 부른다. k 가 0 이면 사라진다.
func lay(a: Vector2, b: Vector2, k: Vector2) -> void:
	visible = k.x > 0.0
	if not visible:
		_sag = SLACK
		return
	_a = a
	_b = b
	_k = k
	_sag = lerpf(_sag, 0.0, 0.22)
	if _body != null:
		BakedDevice.new().ribbon("cable", _bow(), 0.0, FinalWire.CORE).into(_body)
	_light.queue_redraw()

func _bow() -> PackedVector2Array:
	return FinalWire._bow(_a, _b, _sag, 24)

func _paint(ci: Node2D) -> void:
	var v: Color = HOT
	var far: float = _a.distance_to(_b)
	if _k.y <= 0.0:
		var pts: PackedVector2Array = _bow()
		if _body == null:
			ci.draw_polyline(pts, Color(v.r, v.g, v.b, 0.5 * _k.x), 1.6)
		for i in range(1, pts.size()):
			Fx.thread(ci, pts[i - 1], pts[i], 6.0, Color(v.r, v.g, v.b, 0.40 * _k.x), 0.6)
		for i in int(far / 120.0) + 1:         # 양 끝에서 가운데로 빛알이 모인다
			var u: float = fposmod(clock * 1.5 + float(i) * 0.31, 1.0) * 0.5
			for s: float in [0.0, 1.0]:
				Fx.shape(ci, FxRecipes.K_GLOW, _a.lerp(_b, absf(s - u)), Vector2(16.0, 11.0), Color(v.r, v.g, v.b, 0.75 * _k.x))
		return
	Fx.shape(ci, FxRecipes.K_GLOW, (_a + _b) * 0.5, Vector2(far * 0.54, 34.0), Color(v.r, v.g, v.b, 0.95))
	Fx.thread(ci, _a, _b, 16.0, WHITE, 3.4)
	var n: int = maxi(2, int(round(far / 130.0)))
	for i in n:
		Fx.bolt(ci, _a.lerp(_b, float(i) / float(n)), _a.lerp(_b, float(i + 1) / float(n)), 17.0, Color(1.0, 0.78, 0.46, 0.95), int(clock * 14.0) + i * 7)
