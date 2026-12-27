class_name NightBeam
extends RefCounted

# 등과 손전등의 빛줄기 그림. 밝은 데는 빛이 새어 나오는 자리이고, 멀어질수록 옅어지며 먼지가 떠다닌다.
# 여기서 그리는 것은 공기 속의 빛뿐이다. 벽과 바닥이 밝아지는 것은 방의 셰이더(baked.gdshader)가 맡는다.

const LOOK: Shader = preload("res://assets/shaders/night_beam.gdshader")
const CLOUD: String = "res://assets/fx/cloud.png"

static func _mat(half: float, far: float, back: float, col: Color, gain: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LOOK
	m.set_shader_parameter("cloud_tex", load(CLOUD))
	m.set_shader_parameter("half_angle", half)
	m.set_shader_parameter("reach", far)
	m.set_shader_parameter("back", back)
	m.set_shader_parameter("tone", Vector3(col.r, col.g, col.b))
	m.set_shader_parameter("gain", gain)
	return m

# 등 밑으로 벌어지는 빛. 갓의 너비가 있으므로 빛이 한 점에서 나오지 않는다. 꼭짓점은 갓보다 위에 있는 셈 친다.
static func pool(l: NightLamp) -> MeshInstance2D:
	var tall: float = l.foot - l.position.y
	var slope: float = (l.reach - NightLamp.TOP_HALF) / tall
	var back: float = NightLamp.TOP_HALF / slope
	var out := MeshInstance2D.new()
	out.name = "Shaft"
	var top: float = 4.0
	var w0: float = NightLamp.TOP_HALF + slope * top + 16.0
	var w1: float = l.reach + 16.0
	out.mesh = _sheet(PackedVector2Array([Vector2(-w0, top), Vector2(w0, top), Vector2(w1, tall), Vector2(-w1, tall)]), PackedInt32Array([0, 1, 2, 0, 2, 3]))
	var m: ShaderMaterial = _mat(atan(slope), tall, back, Color(1.0, 0.88, 0.66), 0.20)
	m.set_shader_parameter("axis", Vector2(0.0, 1.0))
	out.material = m
	return out

static func fan(t: NightTorch) -> MeshInstance2D:
	var out := MeshInstance2D.new()
	out.name = "Fan"
	out.visible = false
	out.mesh = ArrayMesh.new()
	out.material = _mat(NightRules.BEAM_HALF, NightRules.BEAM, 10.0, Color(0.86, 0.94, 1.0) if t.mine else Color(1.0, 0.93, 0.74), 0.34)
	return out

# 손전등의 빛줄기를 지금의 거리대로 편다.
static func spread(t: NightTorch) -> void:
	var fan_node: MeshInstance2D = t._fan
	var pts := PackedVector2Array([Vector2.ZERO])
	var idx := PackedInt32Array()
	for i in NightTorch.RAYS:
		var a: float = t.tilt + lerpf(-NightRules.BEAM_HALF, NightRules.BEAM_HALF, float(i) / float(NightTorch.RAYS - 1))
		pts.append(Vector2(cos(a) * float(t.way), sin(a)) * t.ends[i])
		if i > 0:
			idx.append_array([0, i, i + 1])
	var mesh: ArrayMesh = fan_node.mesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(pts, idx))
	var m: ShaderMaterial = fan_node.material
	m.set_shader_parameter("axis", Vector2(cos(t.tilt) * float(t.way), sin(t.tilt)))
	m.set_shader_parameter("reach", t.far)
	fan_node.modulate.a = t.glow

static func _sheet(pts: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(pts, idx))
	return mesh

static func _arrays(pts: PackedVector2Array, idx: PackedInt32Array) -> Array:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_INDEX] = idx
	return arr
