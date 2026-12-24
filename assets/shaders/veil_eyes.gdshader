shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// VEIL 의 두 눈. 동공도 홍채도 없는 둥근 빛 둘이고, 위아래 눈꺼풀과 크기만으로 표정을 짓는다.
// 네모 하나에 두 눈을 함께 그린다. 좌표는 네모의 가운데를 0 으로 잰 px 다.

uniform vec4 at0 = vec4(-10.0, 0.0, 4.0, 6.0);      // 가운데 x, y, 반너비, 반높이
uniform vec4 at1 = vec4(10.0, 0.0, 4.0, 6.0);
uniform vec4 lid0 = vec4(0.06, 0.0, 0.0, 1.0);      // 위 눈꺼풀, 아래 눈꺼풀(0~1), 위 눈꺼풀의 기울기, 밝기
uniform vec4 lid1 = vec4(0.06, 0.0, 0.0, 1.0);
uniform vec3 tone : source_color = vec3(0.46, 0.86, 1.0);
uniform float unit = 20.0;                          // 머리의 반지름(px). 번지는 폭이 여기에 따른다

varying vec2 v_p;

void vertex() { v_p = VERTEX; }

float lump(vec2 q, vec2 r) {
	vec2 u = pow(abs(q) / r, vec2(2.35));
	return (pow(u.x + u.y, 1.0 / 2.35) - 1.0) * min(r.x, r.y);
}

vec4 eye(vec2 p, vec4 e, vec4 l) {
	vec2 q = p - e.xy;
	vec2 r = max(e.zw, vec2(0.3));
	float d = lump(q, r);
	float R = r.x * 3.2;
	d = max(d, length(vec2(q.x, q.y - l.z * q.x + r.y * (1.0 - 2.0 * l.x) - R)) - R);
	// 아래 눈꺼풀이 올라오면 위로 휜 활 모양이 된다(웃는 눈)
	if (l.y > 0.0) {
		vec2 g = vec2(abs(q.x), r.y * 0.42 - q.y);
		const vec2 SPAN = vec2(0.90, 0.436);
		float ra = r.x * 1.12, bow = (SPAN.y * g.x > SPAN.x * g.y ? length(g - SPAN * ra) : abs(length(g) - ra)) - r.x * 0.36;
		d = mix(d, bow, smoothstep(0.08, 0.40, l.y));
	}
	float body = smoothstep(0.6, -0.6, d) * l.w;
	float core = body * smoothstep(0.0, -0.55 * min(r.x, r.y), mix(lump(q, r * 0.86), d, smoothstep(0.0, 0.3, l.y)));
	float out_d = max(d, 0.0) / unit;
	float glow = (0.30 * exp(-out_d / 0.055) + 0.26 * exp(-out_d / 0.20)) * l.w * clamp(r.y / (r.x * 1.2), 0.25, 1.0);
	return vec4(body, core, glow, 0.0);
}

void fragment() {
	vec4 a = eye(v_p, at0, lid0), b = eye(v_p, at1, lid1);
	float body = max(a.x, b.x), core = max(a.y, b.y), glow = a.z + b.z;
	vec3 c = tone * (body * vec3(0.95, 1.02, 1.0) + glow * (1.0 - body)) + core * vec3(0.46, 0.16, 0.03);
	COLOR = vec4(c, body) * COLOR.a;
}
