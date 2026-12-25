class_name CutGloom
extends Node2D

# 하역장의 어둠. 방의 그림 위와 사람의 뒤에 덮여, 사람과 표시는 그대로 두고 방만 가라앉힌다.
# 가로로 나눈 칸마다 밝기가 따로여서, VEIL 의 빛이 지나간 자리부터 불이 들어온다.

const CELL: float = 60.0
const DIM: float = 0.44                  # 아직 아무도 켜지 않은 밝기
const OFF: float = 0.24                  # 회선이 끊긴 밝기
const FULL: float = 1.0

var from: float = 0.0
var _now: PackedFloat32Array = PackedFloat32Array()      # 칸마다 지금의 밝기
var _to: PackedFloat32Array = PackedFloat32Array()
var _rate: float = 1.4

static func of(host: Node2D, a: float, b: float) -> CutGloom:
	var g := CutGloom.new()
	g.from = a
	g.z_index = -5
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	g.material = m
	for i in int(ceilf((b - a) / CELL)) + 1:
		g._now.append(DIM)
		g._to.append(DIM)
	host.add_child(g)
	return g

func _cell(x: float) -> int:
	return clampi(int((x - from) / CELL), 0, _to.size() - 1)

# x 까지의 칸을 켠다.
func light_to(x: float) -> void:
	_rate = 3.2
	for i in _cell(x) + 1:
		_to[i] = FULL

func all(k: float, rate: float) -> void:
	_rate = rate
	for i in _to.size():
		_to[i] = k

func _process(delta: float) -> void:
	var moved: bool = false
	for i in _now.size():
		if _now[i] != _to[i]:
			_now[i] = move_toward(_now[i], _to[i], delta * _rate)
			moved = true
	if moved:
		queue_redraw()

func _draw() -> void:
	for i in _now.size() - 1:
		var a: float = _now[i]
		var b: float = _now[i + 1]
		if a >= 0.999 and b >= 0.999:
			continue
		var x: float = from + CELL * float(i)
		# 왼쪽 끝의 한 칸은 방의 밝기에서 이어져 들어온다. 어둠이 칼로 자른 듯이 시작하지 않는다.
		var ca: float = lerpf(1.0, a, clampf(float(i) / 5.0, 0.0, 1.0))
		var cb: float = lerpf(1.0, b, clampf(float(i + 1) / 5.0, 0.0, 1.0))
		draw_polygon(PackedVector2Array([Vector2(x, -700.0), Vector2(x + CELL, -700.0), Vector2(x + CELL, 1100.0), Vector2(x, 1100.0)]),
			PackedColorArray([_shade(ca), _shade(cb), _shade(cb), _shade(ca)]))

func _shade(k: float) -> Color:
	return Color(k, lerpf(k, 1.0, 0.03), lerpf(k, 1.0, 0.07))
