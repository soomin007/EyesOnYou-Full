extends "res://tools/bake/StreetTracer.gd"

# 타이틀을 굽는 추적기. 야외의 추적기에 요원의 몸을 도형 하나로 더 끼운다. 그래서 요원이 벽과 옥상과 같은 빛을 받고 젖은 바닥에 비친다.
# 모양은 게임 속 요원과 같은 파일(agent_parts.gdshaderinc)에서 온다. 그 파일은 부품마다 shape 와 paint 라는 같은 이름을 쓰므로,
# 부품을 하나씩 떼어 이름에 꼬리를 달고 한 셰이더에 모은다. 옆에서 보이게 돌려 앉힌 각도(toward)는 지운다. 어느 쪽을 볼지는 장면이 정한다.
#
# 거리 함수를 추적기에 바로 넣으면 광선을 쏘는 곳마다 부품 열둘이 통째로 펼쳐져 셰이더를 만드는 데 몇 분이 걸리고 메모리도 3GB 넘게 쓴다.
# 그래서 작은 셰이더로 한 번만 재어 3차원 격자 둘(거리, 색과 광택)에 담아 두고, 추적기는 그 격자를 읽는다.

const PARTS: Array[String] = ["HEAD", "TORSO", "COWL", "BELT", "LEG", "BOOT", "SLEEVE", "PAULDRON", "HAND", "GUN", "PACK", "TAIL"]
const BODY: int = 64           # 도형 번호. 상자 하나가 격자 전체다
const SKIN: int = 60           # 재질 번호
const DRIVE: int = 65          # 드라이브의 모양(gl/shape_drive.comp)과 재질(gl/matter_drive.comp)의 번호
const DRIVE_SKIN: int = 61
const VOXEL: float = 0.34      # 격자 한 칸의 크기(px). 그림의 화소 하나가 0.53px 이다. 작게 세운 몸은 칸도 그만큼 작게 한다(fine)
const CELLS: float = 90.0e6     # 격자의 칸이 이보다 많아지면 칸을 키운다. 한 칸이 6바이트다
const SLAB: int = 6            # 한 번에 재는 켜의 수

var _near: RID                 # 거리(px)
var _look: RID                 # 색과 광택
var _ready_: bool = false

func _compile(parts: Array) -> RID:
	if not parts.has("shape"):
		return super(parts)
	var code: String = ""
	for p in parts:
		code += _read(str(p))
		if MORE.has(p):
			code += _read(str(MORE[p]))
	return _made(code, "trace")

func _made(code: String, what: String) -> RID:
	var src := RDShaderSource.new()
	src.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	src.source_compute = code
	var spv: RDShaderSPIRV = rd.shader_compile_spirv_from_source(src)
	if spv.compile_error_compute != "":
		print("[BAKE] SHADER ", what, "\n", spv.compile_error_compute.left(1600))
		var out: FileAccess = FileAccess.open(OS.get_environment("BAKE_JOB").get_base_dir() + "/shader_%s.txt" % what, FileAccess.WRITE)
		out.store_string(code)
		out.close()
		return RID()
	return rd.shader_create_from_spirv(spv)

func _read(piece: String) -> String:
	var text: String = FileAccess.get_file_as_string("res://tools/bake/gl/%s.comp" % piece) + "\n"
	match piece:
		"shape_street":
			text = _into(text, "float street_shape(int ty, vec3 p, vec3 h, float r, vec4 a, float seed) {", "	if (ty == %d) return texture(agent_near, p / (2.0 * h) + 0.5).r * 0.92;" % BODY,
				"layout(set = 0, binding = 15) uniform sampler3D agent_near;\nlayout(set = 0, binding = 16) uniform sampler3D agent_look;")
			text = _into(text, "float street_shape(int ty, vec3 p, vec3 h, float r, vec4 a, float seed) {", "	if (ty == %d) return (a.y > 6.5 && a.y < 7.5 ? pocket(p / a.x, a.z) : (a.y > 9.5 ? grip(p / a.x, a.z) : drive_any(p / a.x, int(a.y + 0.5)))) * a.x * 0.94;" % DRIVE, _read("shape_drive"))
		"matter_street":
			text = _into(text, "void street(uint mt, uint i, vec3 lp, vec3 wp, vec3 wn, float edge, float seed, vec4 b, float wear, inout Skin s) {",
				"	if (mt == %du) { agent_skin(i, lp, b, s); return; }" % SKIN, SKIN_CODE)
			text = _into(text, "vec3 street_plain(uint mt, vec3 c, vec4 b) {", "	if (mt == %du) return vec3(0.16, 0.17, 0.19);\n	if (mt == %du) return c * 0.45;" % [SKIN, DRIVE_SKIN], "")
			text = _into(text, "void street(uint mt, uint i, vec3 lp, vec3 wp, vec3 wn, float edge, float seed, vec4 b, float wear, inout Skin s) {",
				"	if (mt == %du) { drive_skin(i, lp, wp, wn, edge, seed, b, wear, s); return; }" % DRIVE_SKIN, _read("matter_drive"))
	return text

# 함수 head 의 앞에 before 를, 그 첫 줄에 line 을 끼운다.
func _into(text: String, head: String, line: String, before: String) -> String:
	if text.count(head) != 1:
		print("[BAKE] FAIL 셰이더에서 끼워 넣을 자리를 찾지 못했다: ", head)
		return text
	return text.replace(head, before + "\n" + head + "\n" + line)

# 추적기의 자료에 격자 둘을 더한다. 다듬는 셰이더는 이 둘을 모른다.
func _uniforms(shader: RID, bind: Array) -> RID:
	if shader != _trace:
		return super(shader, bind)
	var list: Array[RDUniform] = []
	for e in bind:
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.binding = int(e[0])
		u.add_id(e[1])
		list.append(u)
	for e in [[10, _tex], [15, _near], [16, _look]]:
		var t := RDUniform.new()
		t.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		t.binding = int(e[0])
		t.add_id(_smp)
		t.add_id(e[1])
		list.append(t)
	return rd.uniform_set_create(list, shader, 0)

# ── 요원의 몸을 격자에 담기 ───────────────────────────────

# 부품들을 [half](px) 크기의 격자에 잰다. rows 는 부품마다 [번호, 왼쪽인가, 굽힘, 배율, 원점(격자의 가운데 기준), 방향(Basis), 상자의 lo, hi]다.
func fill(half: Vector3, rows: Array, fine: float = 1.0) -> bool:
	var size := Vector3i((half * 2.0 / maxf(VOXEL * fine, pow(half.x * half.y * half.z * 8.0 / CELLS, 1.0 / 3.0))).ceil())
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
		f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
		var t: RID = rd.texture_create(f, RDTextureView.new())
		if i == 0:
			_near = t
		else:
			_look = t
	var shader: RID = _made(_agent(), "agent")
	if not shader.is_valid():
		return false
	var pipe: RID = rd.compute_pipeline_create(shader)
	var data: PackedFloat32Array = PackedFloat32Array()
	for e in rows:
		var q: Basis = e[5]
		var at: Vector3 = e[4]
		var lo: Vector3 = e[6]
		var hi: Vector3 = e[7]
		data.append_array([float(e[0]), 1.0 if bool(e[1]) else 0.0, float(e[2]), float(e[3]), at.x, at.y, at.z, 0.0,
			q.x.x, q.x.y, q.x.z, 0.0, q.y.x, q.y.y, q.y.z, 0.0, q.z.x, q.z.y, q.z.z, 0.0, lo.x, lo.y, lo.z, 0.0, hi.x, hi.y, hi.z, 0.0])
	var bytes: PackedByteArray = data.to_byte_array()
	var buf: RID = rd.storage_buffer_create(bytes.size(), bytes)
	var list: Array[RDUniform] = []
	for e in [[0, RenderingDevice.UNIFORM_TYPE_IMAGE, _near], [1, RenderingDevice.UNIFORM_TYPE_IMAGE, _look], [2, RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, buf]]:
		var u := RDUniform.new()
		u.binding = int(e[0])
		u.uniform_type = int(e[1])
		u.add_id(e[2])
		list.append(u)
	var set_: RID = rd.uniform_set_create(list, shader, 0)
	var z: int = 0
	while z < size.z:
		var push := PackedInt32Array([size.x, size.y, size.z, z]).to_byte_array()
		push.append_array(PackedFloat32Array([half.x, half.y, half.z, float(rows.size())]).to_byte_array())
		var cl: int = rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(cl, pipe)
		rd.compute_list_bind_uniform_set(cl, set_, 0)
		rd.compute_list_set_push_constant(cl, push, push.size())
		rd.compute_list_dispatch(cl, (size.x + 7) / 8, (size.y + 7) / 8, SLAB)
		rd.compute_list_end()
		rd.submit()
		rd.sync()
		OS.delay_usec(1500)
		z += SLAB
	for r in [buf, pipe, shader]:
		rd.free_rid(r)
	return true

func _agent() -> String:
	var lib: String = _plain("sdf") + _plain("human_parts")
	var whole: String = _plain("agent_parts")
	lib += whole.substr(0, whole.find("#ifdef AGENT_"))
	var body: String = ""
	var pick: String = ""
	var dress: String = ""
	for i in PARTS.size():
		var part: String = _block(whole, "AGENT_" + PARTS[i])
		for n in _names(part):
			part = _word(part, n, n + "_" + PARTS[i])
		body += part + "\n"
		pick += "	case %d: return shape_%s(p);\n" % [i, PARTS[i]]
		dress += "	case %d: paint_%s(p, n, id, worn, pit, col, shine, glow); break;\n" % [i, PARTS[i]]
	return FILL_HEAD + lib + body + FILL.replace("//PICK", pick).replace("//DRESS", dress)

func _plain(name_: String) -> String:
	var out: String = ""
	for row in FileAccess.get_file_as_string("res://tools/bake/%s.gdshaderinc" % name_).replace("\r", "").split("\n"):
		if not row.begins_with("#include") and not row.begins_with("uniform"):
			out += row + "\n"
	return out

# 부품 하나의 글. 돌려 앉힌 각도는 0 으로 친다.
func _block(text: String, name_: String) -> String:
	var out: String = ""
	var deep: int = 0
	for row in text.split("\n"):
		if deep == 0:
			if row.strip_edges() == "#ifdef " + name_:
				deep = 1
			continue
		if row.begins_with("#if"):
			deep += 1
		elif row.begins_with("#endif"):
			deep -= 1
			if deep == 0:
				break
		if row.begins_with("#define TURN") or row.begins_with("const float TURN"):
			continue
		out += row + "\n"
	out = RegEx.create_from_string("toward\\((p|n), -?[0-9.]+\\)").sub(out, "$1", true)
	return _word(out, "TURN", "0.0")

func _names(text: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for m in RegEx.create_from_string("(?m)^(?:float|vec2|vec3|vec4|mat2|void)\\s+(\\w+)\\s*\\(").search_all(text):
		if not out.has(m.get_string(1)):
			out.append(m.get_string(1))
	return out

func _word(text: String, a: String, b: String) -> String:
	return RegEx.create_from_string("\\b%s\\b" % a).sub(text, b, true)

const FILL_HEAD: String = """#version 460
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0, r16f) uniform writeonly image3D near_;
layout(set = 0, binding = 1, rgba8) uniform writeonly image3D look_;
struct Row { vec4 what; vec4 at; vec4 x; vec4 y; vec4 z; vec4 lo; vec4 hi; };
layout(set = 0, binding = 2, std430) readonly buffer Rows { Row row[]; };
layout(push_constant) uniform Push { ivec4 size; vec4 half_; };
float bend = 0.0;
vec4 opt = vec4(0.0);
"""

const FILL: String = """
vec2 agent_part(int k, vec3 p) {
	switch (k) {
//PICK
	}
	return vec2(1e6, 0.0);
}

void agent_paint(int k, vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	col = vec3(0.5); shine = 0.2; glow = 0.0;
	switch (k) {
//DRESS
	}
}

// 격자의 자리를 부품의 좌표로 옮기고 굽힘과 갈래를 정한다. 왼쪽 팔다리는 오른쪽 것을 뒤집어 쓴다.
vec3 into(int i, vec3 v) {
	vec3 d = v - row[i].at.xyz;
	vec3 q = vec3(dot(d, row[i].x.xyz), dot(d, row[i].y.xyz), dot(d, row[i].z.xyz)) / row[i].what.w;
	int k = int(row[i].what.x);
	bool left = row[i].what.y > 0.5;
	bend = row[i].what.z;
	opt = vec4(k == 8 ? (left ? 3.0 : 0.0) : (k == 4 && left ? 1.0 : 0.0), 0.0, 0.0, 0.0);
	return q;
}

// 부품 i 까지의 거리(부품의 단위)와 재질. 상자에서 먼 자리는 상자까지의 거리로 어림한다.
vec2 far_or(int i, vec3 q) {
	vec3 c = (row[i].lo.xyz + row[i].hi.xyz) * 0.5, h = (row[i].hi.xyz - row[i].lo.xyz) * 0.5;
	vec3 e = max(abs(q - c) - h, 0.0);
	float away = length(e);
	if (away > 1.2) return vec2(away + 0.3, 0.0);
	if (row[i].what.y > 0.5) q.z = -q.z;
	return agent_part(int(row[i].what.x), q);
}

void main() {
	ivec3 c = ivec3(gl_GlobalInvocationID.xyz) + ivec3(0, 0, size.w);
	if (any(greaterThanEqual(c, size.xyz))) return;
	vec3 v = ((vec3(c) + 0.5) / vec3(size.xyz) * 2.0 - 1.0) * half_.xyz;
	int n = int(half_.w), best = 0;
	float d = 1e6, id = 0.0;
	for (int i = 0; i < n; i++) {
		vec3 q = into(i, v);
		vec2 g = far_or(i, q);
		float w = g.x * row[i].what.w;
		if (w < d) { d = w; best = i; id = g.y; }
	}
	imageStore(near_, c, vec4(d));
	vec4 out_ = vec4(0.0);
	if (abs(d) < 3.0) {
		vec3 q = into(best, v);
		vec3 g[4];
		float m[4];
		for (int j = 0; j < 4; j++) {
			vec3 o = j == 0 ? vec3(1.0, -1.0, -1.0) : (j == 1 ? vec3(-1.0, -1.0, 1.0) : (j == 2 ? vec3(-1.0, 1.0, -1.0) : vec3(1.0)));
			g[j] = o;
			m[j] = far_or(best, q + o * 0.05).x;
		}
		vec3 nn = normalize(g[0] * m[0] + g[1] * m[1] + g[2] * m[2] + g[3] * m[3] + vec3(1e-9));
		q -= nn * d / row[best].what.w;                    // 겉에서 잰다. 격자의 칸은 겉에서 조금 떨어져 있다
		vec3 t = normalize(cross(nn, abs(nn.z) < 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
		vec3 b = cross(nn, t);
		float off = 0.0, pit = 0.0;
		for (int j = 0; j < 6; j++) {
			vec2 w = far_or(best, q + (j == 0 ? vec3(0.0) : (j == 1 ? t * 0.5 : (j == 2 ? t * -0.5 : (j == 3 ? b * 0.5 : (j == 4 ? b * -0.5 : nn * 0.6))))));
			if (j == 0) id = w.y;
			else if (j < 5) off += w.x;
			else pit = clamp((0.6 - w.x) / 0.6, 0.0, 1.0);
		}
		bool left = row[best].what.y > 0.5;
		vec3 qq = left ? q * vec3(1.0, 1.0, -1.0) : q, n2 = left ? nn * vec3(1.0, 1.0, -1.0) : nn;
		vec3 col;
		float shine, glow;
		agent_paint(int(row[best].what.x), qq, n2, id, clamp(off * 1.35 - 0.08, 0.0, 1.0), pit, col, shine, glow);
		if (shine < 0.16) {                       // 천은 군데군데 보풀이 일고 올이 비스듬히 엮인다
			float weave = sin((qq.y * 1.7 + qq.x + qq.z) * 9.0) * sin((qq.y * 1.7 - qq.x - qq.z) * 9.0);
			col *= 0.96 + 0.05 * weave + 0.16 * (cloudy(qq * 2.3 + 9.0) - 0.5);
		}
		out_ = vec4(clamp(col, 0.0, 1.0), glow > 0.0 ? 0.5 + 0.5 * glow : shine * 0.5);
	}
	imageStore(look_, c, out_);
}
"""

# 요원의 겉. 색과 광택은 게임 속 요원과 같다. b.x 는 빛나는 데의 세기다.
const SKIN_CODE: String = """
void agent_skin(uint i, vec3 lp, vec4 b, inout Skin s) {
	vec4 v = texture(agent_look, lp / (2.0 * prim[i].box.xyz) + 0.5);
	float glow = v.a > 0.52 ? v.a * 2.0 - 1.0 : 0.0, shine = v.a > 0.52 ? 0.95 : v.a * 2.0;
	vec3 lin = pow(v.rgb, vec3(2.2));
	s.alb = lin * 0.86;
	s.metal = 0.0;
	if (shine < 0.58) {
		s.rough = 0.92 - 0.95 * shine;
	} else if (shine < 0.86) {
		s.rough = 0.44;
		s.metal = 0.75;
	} else {
		s.rough = 0.12;
	}
	// 천은 넓게 접히고 겉은 매끈하다. 촘촘한 요철을 세게 주면 비스듬한 빛에서 스티로폼 알갱이로 보인다
	s.hgt = 0.0;
	if (shine < 0.16) {
		float slack = noise(lp * 0.085 + 7.0);
		vec3 q = vec3(lp.x * 0.11 + lp.y * 0.07, lp.y * 0.24 - lp.x * 0.10, lp.z * 0.11) + slack * 2.2;
		float pleat = 1.0 - abs(2.0 * noise(q) - 1.0);
		s.hgt = 1.15 * pleat * pleat * smoothstep(0.25, 0.75, slack) + 0.05 * (noise(lp * 0.9) - 0.5);
	}
	s.emit = lin * glow * b.x;
}
"""
