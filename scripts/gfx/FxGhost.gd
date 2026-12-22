class_name FxGhost
extends Node2D

# 몸 그림을 한 빛깔 그림자로 떠 둔 잔상. 다각형 수십 개를 삼각형 한 묶음으로 합쳐 그리기 호출이 한 번이다.
# 노드를 통째로 복제하면 잔상 하나가 다각형 수만큼 호출을 쓴다.

var _pts := PackedVector2Array()
var _idx := PackedInt32Array()
var _cols := PackedColorArray()
var _life: float = 0.16
var _t: float = 0.0
static var _mesh_tris: Dictionary = {}   # 메시로 그린 몸: 메시마다 (점, 순서)를 한 번만 읽어 둔다

func capture(body: Node2D, col: Color, life: float) -> bool:
	_life = maxf(0.02, life)
	_collect(body, col)
	return _idx.size() >= 3

func _ready() -> void:
	material = Fx.material()
	z_index = FxLayer.Z_BACK
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var p := get_parent() as Node2D
	if p != null:
		position = -p.global_position

func _collect(n: Node, col: Color) -> void:
	var ci := n as CanvasItem
	if ci == null or not ci.visible:
		return
	if n is Polygon2D and (n as Polygon2D).color.a > 0.3:
		var pg := n as Polygon2D
		_add(pg.polygon, pg.get_global_transform().translated_local(pg.offset), col)
	elif n is ColorRect and (n as ColorRect).color.a > 0.3:
		var r := n as ColorRect
		_add(PackedVector2Array([Vector2.ZERO, Vector2(r.size.x, 0.0), r.size, Vector2(0.0, r.size.y)]), r.get_global_transform(), col)
	elif n is MeshInstance2D and (n as MeshInstance2D).mesh != null:
		_add_mesh((n as MeshInstance2D).mesh, (n as MeshInstance2D).get_global_transform(), col)
	for c in n.get_children():
		_collect(c, col)

func _add_mesh(m: Mesh, xf: Transform2D, col: Color) -> void:
	var key: int = m.get_instance_id()
	if not _mesh_tris.has(key):
		var pts := PackedVector2Array()
		var idx := PackedInt32Array()
		if m.get_surface_count() > 0:
			var arr: Array = m.surface_get_arrays(0)
			for v in arr[Mesh.ARRAY_VERTEX]:
				pts.append(Vector2(v.x, v.y))
			if arr[Mesh.ARRAY_INDEX] != null:
				idx = arr[Mesh.ARRAY_INDEX]
			else:
				for i in pts.size():
					idx.append(i)
		_mesh_tris[key] = [pts, idx]
	var tris: Array = _mesh_tris[key]
	var base: int = _pts.size()
	_pts.append_array(xf * (tris[0] as PackedVector2Array))
	for i in (tris[0] as PackedVector2Array).size():
		_cols.append(col)
	for t in (tris[1] as PackedInt32Array):
		_idx.append(base + t)

func _add(poly: PackedVector2Array, xf: Transform2D, col: Color) -> void:
	if poly.size() < 3:
		return
	var tri: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	if tri.is_empty():
		return
	var base: int = _pts.size()
	_pts.append_array(xf * poly)
	for i in poly.size():
		_cols.append(col)
	for t in tri:
		_idx.append(base + t)

func _process(delta: float) -> void:
	_t += delta
	if _t >= _life:
		queue_free()
		return
	modulate.a = 1.0 - _t / _life

func _draw() -> void:
	# UV를 주지 않으면 셰이더가 "고르게 더하는 빛"으로 칠한다(종류 0의 한가운데).
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols)
