class_name LandingMark
extends Node2D

# 유탄이 떨어질 자리. 유탄(EnemyGrenade)의 자식이라 유탄과 함께 생기고 함께 사라진다.
# 반원은 다치는 범위 그대로다. 반원 밖으로 나가거나 그 위로 뛰어오르면 맞지 않는다.
# 바닥의 띠는 가운데에서 양 끝으로 차오르고 다 찬 순간 터진다. 깜빡이지 않으므로 남은 시간을 띠의 길이로 읽는다.

const POP_TIME: float = 0.09       # 표시가 펴지는 시간
const RED := Color(1.0, 0.27, 0.11)
const HOT := Color(1.0, 0.62, 0.26)
const FLOOR_STEP: float = 8.0      # 바닥이 어디까지 이어지는지 이 간격으로 짚어 본다
const FLOOR_DY: float = 6.0

var path_from: Vector2 = Vector2.ZERO
var path_to: Vector2 = Vector2.ZERO
var u: float = 0.0                 # 던진 순간 0, 터지는 순간 1
var _left: float = -EnemyGrenade.RADIUS
var _right: float = EnemyGrenade.RADIUS
var _t: float = 0.0

func _ready() -> void:
	top_level = true
	z_index = 1
	material = Fx.material()
	global_position = path_to + Vector2(0.0, EnemyGrenade.BODY)
	reset_physics_interpolation()
	_left = -_floor_run(-1.0)
	_right = _floor_run(1.0)

# 바닥이 한쪽으로 얼마나 이어지는가. 좁은 발판이면 띠가 허공에 뜨지 않게 거기서 끊는다.
func _floor_run(way: float) -> float:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var run: float = 0.0
	while run < EnemyGrenade.RADIUS:
		var at: Vector2 = global_position + Vector2(way * (run + FLOOR_STEP), 0.0)
		var q := PhysicsRayQueryParameters2D.create(at + Vector2(0.0, -FLOOR_DY), at + Vector2(0.0, FLOOR_DY), 1)
		if space.intersect_ray(q).is_empty():
			break
		run += FLOOR_STEP
	return minf(run, EnemyGrenade.RADIUS)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var r: float = EnemyGrenade.RADIUS * lerpf(0.55, 1.0, ease(minf(_t / POP_TIME, 1.0), 0.4))
	var core := Vector2(0.0, -EnemyGrenade.BODY)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -6.0), Vector2(r * 1.2, 30.0), Color(RED.r, RED.g, RED.b, 0.30 + 0.40 * u))
	_dome(core, r, Color(RED.r, RED.g, RED.b, 0.20 + 0.16 * u))
	draw_arc(core, r, PI, TAU, 40, Color(HOT.r, HOT.g, HOT.b, 0.50 + 0.35 * u), 2.85, true)
	var a: float = maxf(_left, -r)
	var b: float = minf(_right, r)
	draw_line(Vector2(a, -1.5), Vector2(b, -1.5), Color(HOT.r, HOT.g, HOT.b, 0.40), 3.25, true)
	draw_line(Vector2(maxf(a, -r * u), -2.0), Vector2(minf(b, r * u), -2.0), Color(1.0, 0.80, 0.48, 1.0), 5.25, true)
	for x in [a, b]:
		draw_line(Vector2(float(x), -11.0), Vector2(float(x), 0.0), Color(HOT.r, HOT.g, HOT.b, 0.85), 3.25, true)
	_path()

# 가장자리가 밝고 안쪽으로 스러지는 반원.
func _dome(at: Vector2, r: float, col: Color) -> void:
	const SEG: int = 28
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var gone := Color(col.r, col.g, col.b, 0.0)
	for i in SEG + 1:
		var v := Vector2.from_angle(PI + PI * float(i) / float(SEG))
		pts.append(at + v * r)
		pts.append(at + v * r * 0.52)
		cols.append(col)
		cols.append(gone)
		if i < SEG:
			var k: int = i * 2
			idx.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)

# 유탄이 앞으로 지나갈 길. 이미 지나온 쪽은 그리지 않는다.
func _path() -> void:
	const DOTS: int = 32
	var dash := PackedVector2Array()
	for i in range(0, DOTS, 2):
		var s0: float = float(i) / float(DOTS)
		if s0 < u + 0.03:
			continue
		dash.append(to_local(EnemyGrenade.point(path_from, path_to, s0)))
		dash.append(to_local(EnemyGrenade.point(path_from, path_to, s0 + 1.0 / float(DOTS))))
	if dash.size() >= 2:
		draw_multiline(dash, Color(HOT.r, HOT.g, HOT.b, 0.42), 1.5)
