class_name GroundShadow
extends Node2D

# 접지 그림자 · 대상 발밑에서 지면(레이어 1)으로 투영되는 부드러운 타원(2026-08-17 폴리시).
# 점프·낙하 중에도 그림자가 바닥에 남아 착지 지점과 높이감이 읽힌다. 대상이 사라지면 함께
# 정리. 광원 연출이 아니라 접지 표시라 알파는 얕게, 거리에 따라 감쇠.

const MAX_DIST: float = 420.0

var target: Node2D = null
var base_width: float = 30.0

var _dist: float = -1.0
var _seen: float = 1.0        # 벽 뒤로 넘어가며 가려지는 만큼 옅어진다
static var _disc: ArrayMesh = null

func _ready() -> void:
	z_index = -1   # 배경 위 · 엔티티 아래

func _physics_process(_delta: float) -> void:
	if target == null or not is_instance_valid(target):
		queue_free()
		return
	var world := get_world_2d()
	if world == null:
		return
	var from: Vector2 = target.global_position + Vector2(0.0, -4.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, MAX_DIST), 1)
	query.exclude = [target]
	var hit: Dictionary = world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		_dist = -1.0
	else:
		var p: Vector2 = hit.get("position", from)
		global_position = Vector2(target.global_position.x, p.y)
		_dist = p.y - target.global_position.y
	_seen = 1.0
	if target is Player and (target as Player).inward > 0.0:
		_go_in(target as Player)
	queue_redraw()

# 문 안이나 대피 칸으로 들어간 요원의 그림자는 발을 따라 뒤로 물러난다.
func _go_in(p: Player) -> void:
	global_position = p.to_global(p.visual.position)
	_dist = 0.0
	_seen = clampf(minf(global_position.x - p.slot.x, p.slot.y - global_position.x) / 18.0, 0.0, 1.0)
	if p.leaving != null:
		_seen *= clampf(1.0 - p.leaving.risen / 12.0, 0.0, 1.0)        # 층계에는 넓은 그림자가 깔릴 바닥이 없다

func _draw() -> void:
	if _dist < 0.0:
		return
	var k: float = clampf(1.0 - _dist / MAX_DIST, 0.0, 1.0)
	var wgt: float = base_width * (0.45 + 0.55 * k)
	draw_mesh(_soft_disc(), null, Transform2D(0.0, Vector2(wgt * 0.70, wgt * 0.18), 0.0, Vector2.ZERO), Color(0.0, 0.0, 0.0, (0.20 + 0.32 * k) * _seen))

# 가운데가 짙고 가장자리가 투명하게 풀리는 반지름 1짜리 원. 모든 그림자가 하나를 돌려쓴다.
static func _soft_disc() -> ArrayMesh:
	if _disc != null:
		return _disc
	const SEG: int = 24
	var pts := PackedVector2Array([Vector2.ZERO])
	var cols := PackedColorArray([Color(1.0, 1.0, 1.0, 1.0)])
	var idx := PackedInt32Array()
	for ring in [[0.45, 0.72], [0.75, 0.26], [1.0, 0.0]]:
		var one: Array = ring
		for i in SEG:
			var a: float = TAU * float(i) / float(SEG)
			pts.append(Vector2(cos(a), sin(a)) * float(one[0]))
			cols.append(Color(1.0, 1.0, 1.0, float(one[1])))
	for i in SEG:
		var n: int = (i + 1) % SEG
		idx.append_array([0, 1 + i, 1 + n])
		for r in 2:
			var p0: int = 1 + r * SEG
			var p1: int = p0 + SEG
			idx.append_array([p0 + i, p1 + i, p1 + n, p0 + i, p1 + n, p0 + n])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	_disc = ArrayMesh.new()
	_disc.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _disc
