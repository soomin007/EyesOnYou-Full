shader_type canvas_item;
render_mode blend_premul_alpha;

// 보스를 꾀는 시험판에서 VEIL 이 그려 두는 요원의 실루엣(scripts/decoy/DecoyHusk.gd).
// 몸이 있을 자리에 뒤의 방을 되돌려 칠하고, 그 위에 요원의 그림을 하늘색 하나로 옅게 물들여 얹는다. 윤곽만 있으면 두건과 팔이 한 덩이로 붙어 보인다.
//   fill   물들이는 정도. 0 이면 속이 빈다
//   dash   1 이면 윤곽이 점선이 된다. 보스가 버릇으로 짚은 자리의 실루엣이다
// 뼈와 부품을 놓는 식은 night_hollow.gdshader, actor_baked.gdshader 와 같다. 그쪽을 고치면 여기도 고친다.

uniform sampler2D behind : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D tex_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_b : filter_linear_mipmap, repeat_disable;
uniform float fill = 0.0;
uniform float dash = 0.0;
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
varying vec4 v_turn;                               // 그림의 x 축과 y 축이 화면에서 향하는 쪽

float hash1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

vec2 spin(vec2 r, vec2 v) {
	return vec2(r.x * v.x - r.y * v.y, r.y * v.x + r.x * v.y);
}

void vertex() {
	vec2 p = vec2(0.0);
	vec2 face = vec2(1.0, 0.0);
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
		face = q;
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
	v_turn = vec4(normalize((MODEL_MATRIX * vec4(face, 0.0, 0.0)).xy), normalize((MODEL_MATRIX * vec4(-face.y, face.x, 0.0, 0.0)).xy));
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
		// 몸 가운데에서 본 각도로 끊는다. 그래야 토막이 윤곽을 따라 고르게 놓인다
		float gap = smoothstep(0.30, 0.44, abs(fract(atan(v_p.y + tall * 0.5, v_p.x * 1.5) * 2.8648) - 0.5) * 2.0);
		float ea = veil.a * v_a * ring * sweep * keep * mix(1.0, gap, dash);
		COLOR = vec4(mix(veil.rgb, vec3(1.0), 0.55 * tip) * ea, ea * 0.86);
	} else {
		float a = clamp(d / unit + 0.5, 0.0, 1.0);
		vec3 c = texture(behind, SCREEN_UV).rgb;
		if (fill > 0.0) {
			// 부품의 가장자리를 눌러 팔과 총과 몸통을 가른다
			vec2 nt = texture(tex_b, v_uv, -0.6).rg * 2.0 - 1.0;
			vec2 n = v_turn.xy * nt.x + v_turn.zw * nt.y;
			float tone = dot(texture(tex_a, v_uv, -0.6).rgb, vec3(0.30, 0.55, 0.15));
			float shape = 1.10 + 0.70 * dot(n, vec2(-0.50, -0.80)) + 0.80 * tone;
			float down = (1.12 - veil_how.x * 1.24) * tall;
			float k = fill * veil.a * v_a * smoothstep(-2.5, 2.5, -v_p.y - down) * (1.0 - veil_how.y);
			c = mix(c * (1.0 - 1.2 * k), veil.rgb * shape * smoothstep(-0.5, 1.5, d), k);
		}
		COLOR = vec4(c * a, a);
	}
}
