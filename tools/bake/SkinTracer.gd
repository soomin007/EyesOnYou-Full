extends "res://tools/bake/TitleTracer.gd"

# 겉면을 펼쳐서 굽는 추적기. 화소마다 한 눈에서 광선을 쏘지 않고, 겉면의 그 자리 바로 바깥에서 겉면 쪽으로 쏜다.
# 그래서 그림 한 장에 물건을 빙 두른 겉이 담긴다. 게임은 같은 겉면을 삼각형으로 갖고 있다가 어느 쪽으로든 돌리므로, 형태와 그늘이 한 물건으로 함께 돈다.
# 광선의 시작과 방향은 성긴 격자(cage)로 받고 화소마다 사이를 잇는다. 격자를 쓰는 그림에서만 옵션 18, 19 번 줄을 채운다.

const CAGE: int = 17           # 자료 자리

var _cage: RID

func open() -> bool:
	if not super():
		return false
	_hold(PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0]))
	return true

func _hold(data: PackedFloat32Array) -> void:
	if _cage.is_valid():
		rd.free_rid(_cage)
	var bytes: PackedByteArray = data.to_byte_array()
	_cage = rd.storage_buffer_create(bytes.size(), bytes)

# 격자의 점마다 광선의 시작과 방향. nu 는 가로 점의 수이고 size 는 그림의 화소 수(배율이 1일 때)다
func cage(nu: int, from: PackedVector3Array, way: PackedVector3Array, size: Vector2) -> void:
	var data := PackedFloat32Array()
	data.resize(from.size() * 8)
	for i in from.size():
		var a: Vector3 = from[i]
		var b: Vector3 = way[i]
		data[i * 8] = a.x
		data[i * 8 + 1] = a.y
		data[i * 8 + 2] = a.z
		data[i * 8 + 4] = b.x
		data[i * 8 + 5] = b.y
		data[i * 8 + 6] = b.z
	_hold(data)
	option(18, Vector4(1.0, float(nu), float(from.size() / nu), 0.0))
	option(19, Vector4(size.x, size.y, 0.0, 0.0))

func no_cage() -> void:
	option(18, Vector4.ZERO)

func _read(piece: String) -> String:
	var text: String = super(piece)
	if piece != "trace":
		return text
	var call_: String = "eye_ray(org.xy + (vec2(px) + 0.5 + j) / org.z, lens, ro, rd, t0);"
	if text.count(call_) != 1:
		print("[BAKE] FAIL 첫 광선을 쏘는 자리를 찾지 못했다")
		return text
	text = text.replace(call_, "if (opt[18].x > 0.5) skin_ray(org.xy + (vec2(px) + 0.5 + j) / org.z, ro, rd, t0);\n\t\telse " + call_)
	return _into(text, "void main() {", "", SKIN_RAY)

func _uniforms(shader: RID, bind: Array) -> RID:
	if shader != _trace:
		return super(shader, bind)
	return super(shader, bind + [[CAGE, _cage]])

const SKIN_RAY: String = """
layout(set = 0, binding = 17, std430) readonly buffer CageBuf { vec4 cage[]; };      // 점마다 둘: 시작, 방향

void skin_ray(vec2 at, out vec3 ro, out vec3 rd, out float t0) {
	ivec2 n = ivec2(opt[18].yz);
	vec2 g = clamp(at / opt[19].xy, 0.0, 1.0) * vec2(n - 1);
	ivec2 i = min(ivec2(g), n - 2);
	vec2 f = g - vec2(i);
	int k = (i.y * n.x + i.x) * 2, d = n.x * 2;
	ro = mix(mix(cage[k].xyz, cage[k + 2].xyz, f.x), mix(cage[k + d].xyz, cage[k + d + 2].xyz, f.x), f.y);
	rd = normalize(mix(mix(cage[k + 1].xyz, cage[k + 3].xyz, f.x), mix(cage[k + d + 1].xyz, cage[k + d + 3].xyz, f.x), f.y));
	t0 = 0.0;
}
"""
