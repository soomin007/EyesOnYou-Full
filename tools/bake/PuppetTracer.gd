extends "res://tools/bake/SkinTracer.gd"

# 최종 보스의 새 몸을 굽는 추적기. 가면과 손의 모양은 tools/bake/puppet.py 가 numpy 로 빚어 거리 격자(거푸집)로 적어 두고, 여기서는 그 격자를 도형 하나로 쓴다.
# 격자는 BAKE_JOB 옆의 molds.json, molds_near.bin(거리, 칸의 수로 잰다), molds_look.bin(색과 거친 정도)이다. 거푸집 여럿이 한 격자에 나란히 들어 있다.

const MOLD: int = 66           # 도형 번호. a.xyz 는 격자에서의 가운데(칸), a.w 는 한 칸의 크기(장면의 단위)다
const CLAY: int = 62           # 재질 번호. b.x 는 색에 곱하는 값, b.y 는 거친 정도에 더하는 값이다

func fill(_half: Vector3, _rows: Array, _fine: float = 1.0) -> bool:
	var dir: String = OS.get_environment("BAKE_JOB").get_base_dir()
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/molds.json"))
	var size := Vector3i(int(m["size"][0]), int(m["size"][1]), int(m["size"][2]))
	for t in [_near, _look]:
		if (t as RID).is_valid():
			rd.free_rid(t)
	for i in 2:
		var f := RDTextureFormat.new()
		f.texture_type = RenderingDevice.TEXTURE_TYPE_3D
		f.width = size.x
		f.height = size.y
		f.depth = size.z
		f.format = RenderingDevice.DATA_FORMAT_R16_SFLOAT if i == 0 else RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
		f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
		var raw: PackedByteArray = FileAccess.get_file_as_bytes(dir + ("/molds_near.bin" if i == 0 else "/molds_look.bin"))
		if raw.size() != size.x * size.y * size.z * (2 if i == 0 else 4):
			print("[BAKE] FAIL 거푸집의 크기가 맞지 않는다: ", raw.size())
			return false
		var t: RID = rd.texture_create(f, RDTextureView.new(), [raw])
		if i == 0:
			_near = t
		else:
			_look = t
	return true

func _read(piece: String) -> String:
	var text: String = super(piece)
	match piece:
		"shape_street":
			text = _into(text, "float street_shape(int ty, vec3 p, vec3 h, float r, vec4 a, float seed) {",
				"	if (ty == %d) return texture(agent_near, (a.xyz + p / a.w) / vec3(textureSize(agent_near, 0))).r * a.w * 0.90;" % MOLD, "")
		"matter_street":
			text = _into(text, "void street(uint mt, uint i, vec3 lp, vec3 wp, vec3 wn, float edge, float seed, vec4 b, float wear, inout Skin s) {",
				"	if (mt == %du) { clay(i, lp, b, s); return; }" % CLAY, CLAY_CODE)
			text = _into(text, "vec3 street_plain(uint mt, vec3 c, vec4 b) {", "	if (mt == %du) return vec3(0.50) * b.x;" % CLAY, "")
	return text

const CLAY_CODE: String = """
void clay(uint i, vec3 lp, vec4 b, inout Skin s) {
	vec4 a = prim[i].a, v = texture(agent_look, (a.xyz + lp / a.w) / vec3(textureSize(agent_look, 0)));
	s.alb = pow(v.rgb, vec3(2.2)) * b.x;
	s.rough = clamp(v.a + b.y, 0.04, 1.0);
	s.metal = b.z;
	s.hgt = 0.0;
}
"""
