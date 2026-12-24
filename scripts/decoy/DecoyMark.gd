class_name DecoyMark
extends Node2D

# 본편의 붉은 고리로 그리지 못하는 두 표시. 보스가 할 일이라 같은 붉은색을 쓴다.
#   다음 자리   버릇으로 짚은 자리의 점선 고리와, 먼저 칠 자리에서 거기까지 건너뛸 길. 곧 치지는 않으므로 옅다
#   끝(big)     끌어안고 터질 때의 큰 고리. 바깥의 고리가 다 좁혀지는 순간에 터진다

const RED: Color = Color(1.0, 0.30, 0.24)
const FLAT: float = 0.32             # 바닥에 누운 고리의 납작한 정도. 본편의 고리와 같다

var big: bool = false
var r: float = 130.0
var from: Vector2 = Vector2.INF      # 건너뛰기 시작할 자리
var lift: float = 0.0                # 건너뛰는 높이
var k: float = 0.0                   # 큰 고리가 좁혀진 정도(0~1)
var _t: float = 0.0
var _show: float = 0.0

func _init() -> void:
	material = Fx.material()
	z_index = 4
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _process(delta: float) -> void:
	_t += delta
	_show = minf(1.0, _show + delta / 0.16)
	queue_redraw()

func _draw() -> void:
	if big:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, FLAT))
		Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2.ONE * r * 1.10, Color(1.0, 0.16, 0.12, (0.22 + 0.40 * k) * _show))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, Color(RED, (0.60 + 0.40 * k) * _show), 6.0, true)
		draw_arc(Vector2.ZERO, r * lerpf(1.55, 1.0, k), 0.0, TAU, 80, Color(RED, (0.16 + 0.50 * k) * _show), 4.0, true)
		draw_arc(Vector2.ZERO, r * 0.42, 0.0, TAU, 48, Color(RED, (0.30 + 0.40 * k) * _show), 4.0, true)
		draw_set_transform(Vector2.ZERO)
		return
	var ring := PackedVector2Array()
	for i in 22:
		for j in 2:
			var a: float = TAU * (float(i) + 0.5 * float(j)) / 22.0 + _t * 0.5
			ring.append(Vector2(cos(a), sin(a) * FLAT) * r)
	draw_multiline(ring, Color(RED, 0.62 * _show), 2.4, true)
	if from == Vector2.INF:
		return
	var way: Vector2 = from - position
	var path := PackedVector2Array()
	var n: int = maxi(4, int(way.length() / 24.0))
	for i in n:
		for j in 2:
			var u: float = minf((float(i) + 0.55 * float(j)) / float(n) * _show, 1.0)
			path.append(way * (1.0 - u) + Vector2(0.0, -4.0 * u * (1.0 - u) * lift - 6.0))
	draw_multiline(path, Color(RED, 0.50 * _show), 2.2, true)
