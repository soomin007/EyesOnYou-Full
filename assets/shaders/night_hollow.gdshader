shader_type canvas_item;
render_mode blend_premul_alpha;

// 몸이 없는 윤곽. 어두운 방 시험판에서 남이 VEIL 의 눈에 그려 넣은 거짓 경비를 그린다(scripts/night/NightForged.gd).
// 윤곽은 부품마다 하나씩 두르므로, 몸을 그냥 빼면 겹친 선이 속을 가득 채운다. 그래서 몸이 있을 자리에 뒤의 방을 되돌려 칠해 속을 비운다.
// 뼈와 부품을 놓는 식과 윤곽을 긋는 식은 actor_baked.gdshader 와 같다. 그쪽을 고치면 여기도 고친다.

uniform sampler2D behind : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D tex_a : filter_linear_mipmap, repeat_disable;
uniform vec4 bones[28];
uniform vec2 sheet = vec2(1024.0);
uniform vec4 root = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 veil = vec4(0.0);
uniform vec4 veil_how = vec4(1.0, 0.0, 1.5, 0.0);
uniform float fade = 1.0;
uniform float tall = 56.0;
uniform float turn = 0.0;
global uniform float lights_out;

const float REACH = 4.0;

varying vec3 v_p;                                  // xy 인물 기준 자리, z 종류
varying float v_y;
varying vec2 v_uv;
varying float v_a;

float hash1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

vec2 spin(vec2 r, vec2 v) {
	return vec2(r.x * v.x - r.y * v.y, r.y * v.x + r.x * v.y);
}

void vertex() {
	vec2 p = vec2(0.0);
	float kind = CUSTOM1.w;
	v_uv = UV;
	if (kind > 129.5 || (kind > 99.5 && kind < 109.5)) {
		int code = int(CUSTOM0.x + 0.5);
		vec4 a = bones[code & 31];
		vec4 b = bones[(code >> 5) & 31];
		int count = (code >> 10) & 31;
		int cols = code >> 15;
		float s = length(a.xy);
		float t = length(b.xy);
		vec2 ra = a.xy / max(s, 0.0001);
		vec2 rb = b.xy / max(t, 0.0001);
		float spun = step(50.0, CUSTOM1.y);
		float each = CUSTOM1.y - 100.0 * spun;
		float bent = mix(atan(ra.x * rb.y - ra.y * rb.x, dot(ra, rb)), turn, spun);
		float k = count > 1 ? clamp(floor((bent - CUSTOM1.x) / each + 0.5), 0.0, float(count - 1)) : 0.0;
		float at = (CUSTOM1.x + each * k) * 0.5 * (1.0 - spun);
		vec2 h = vec2(cos(at), sin(at));
		vec2 q = mix(spin(ra, h), spin(rb, vec2(h.x, -h.y)), CUSTOM0.y);
		q /= max(length(q), 0.0001);
		p = a.zw + spin(a.xy, vec2(0.0, CUSTOM0.z)) + spin(q, VERTEX) * s * step(0.001, t);
		float ch = floor(CUSTOM1.z / 4096.0);
		float cw = CUSTOM1.z - ch * 4096.0;
		int ik = int(k + 0.5);
		v_uv += vec2(float(ik % cols) * cw, float(ik / cols) * ch) / sheet;
		p.x += (hash1(floor(TIME * 9.0)) - 0.5) * 15.0 * veil_how.y;      // 무너질 때 옆으로 밀린다. 속도 함께 밀려야 비어 보인다
		p *= step(0.002, veil.a);
	}
	v_p = vec3(p, kind);
	VERTEX = p * root.xy + root.zw;
	v_y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
	v_a = COLOR.a * fade;
}

void fragment() {
	float d = (texture(tex_a, v_uv, -0.6).a - 0.5) * 2.0 * REACH;
	float unit = max(length(vec2(dFdx(v_p.x), dFdx(v_p.y))), 0.02);
	if (v_p.z > 129.5) {
		float w = max(veil_how.z, 1.35 * unit) * (1.0 + 0.30 * lights_out);
		float line = smoothstep(-w - unit * 0.7, -w + unit * 0.3, d);
		float ring = max(line, (0.34 + 0.22 * lights_out) * pow(clamp(1.0 + d / 3.3, 0.0, 1.0), 1.6));
		float down = (1.12 - veil_how.x * 1.24) * tall;
		float sweep = smoothstep(-2.5, 2.5, -v_p.y - down);
		float tip = (1.0 - step(0.999, veil_how.x)) * smoothstep(9.0, 0.0, abs(-v_p.y - down));
		float keep = step(veil_how.y * 0.72, hash1(floor(v_y / 3.0) * 1.7 + floor(TIME * 11.0) * 5.3));
		float ea = veil.a * v_a * ring * sweep * keep;
		COLOR = vec4(mix(veil.rgb, vec3(1.0), 0.55 * tip) * ea, ea * 0.86);
	} else {
		float a = clamp(d / unit + 0.5, 0.0, 1.0);
		COLOR = vec4(texture(behind, SCREEN_UV).rgb * a, a);
	}
}
