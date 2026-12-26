shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// VEIL 의 두건. 3차원 점을 그 자리에서 돌려 그린다(scripts/ui/VeilFace.gd 가 메시를 만든다).
//   VERTEX  = 머리의 반지름을 1 로 잰 x, y
//   CUSTOM0 = x 앞뒤 자리, y 실이 붙은 각(0~1 이 한 바퀴), z 정수리에서 끝단까지(0~1), w 얼굴 가장자리에서 떨어진 각
//   CUSTOM1 = xyz 바깥을 보는 방향, w 늘어져 흔들리는 몫
// 같은 메시를 두 번 그린다. side 가 -1 이면 두건의 속, 1 이면 겉이다. 두 눈은 그 사이에 그린다.

uniform vec3 turn = vec3(0.0);            // 고개를 옆으로, 위로 돌린 각과 갸웃한 각
uniform float unit = 20.0;                // 머리의 반지름(px)
uniform float side = 1.0;
uniform float threads = 34.0;             // 정수리에서 내려오는 실의 수. 이음매 때문에 정수로 적는다
uniform float thin = 0.60;                // 실과 실 사이가 비어 보이는 정도
uniform vec3 tone : source_color = vec3(0.46, 0.86, 1.0);
uniform float weak = 0.0;                 // 시야가 무너졌다. 실이 군데군데 꺼진다
uniform float lost = 0.0;                 // 전파 방해. 가로줄이 어긋난다

varying vec3 v_n;
varying vec4 v_k;

vec3 spin(vec3 p) {
	float c = cos(turn.x), s = sin(turn.x);
	p = vec3(c * p.x + s * p.z, p.y, c * p.z - s * p.x);
	c = cos(turn.y); s = sin(turn.y);
	p = vec3(p.x, c * p.y - s * p.z, s * p.y + c * p.z);
	c = cos(turn.z); s = sin(turn.z);
	return vec3(c * p.x - s * p.y, s * p.x + c * p.y, p.z);
}

float hash(float n) { return fract(sin(n * 12.9898 + 4.1) * 43758.5453); }

void vertex() {
	vec3 p = vec3(VERTEX, CUSTOM0.x);
	float w = CUSTOM1.w;
	p.x += w * 0.040 * sin(TIME * 0.9 + CUSTOM0.y * 25.1);
	p.z += w * 0.040 * sin(TIME * 0.7 + CUSTOM0.y * 18.8 + 1.3);
	p.x += lost * 0.07 * (hash(floor(CUSTOM0.z * 26.0) + floor(TIME * 5.0) * 31.0) - 0.5);
	p = spin(p);
	v_n = spin(CUSTOM1.xyz);
	v_k = vec4(CUSTOM0.y, CUSTOM0.z, CUSTOM0.w, VERTEX.y);
	VERTEX = p.xy * unit / (1.0 - p.z / 9.0);
}

void fragment() {
	vec3 n = normalize(v_n);
	float face = n.z * side;
	float a = smoothstep(0.0, max(fwidth(face) * 1.5, 0.02), face);
	float e = max(v_k.z, 0.0), t = v_k.y;
	a *= smoothstep(0.0, fwidth(v_k.z) * 1.5 + 1e-4, v_k.z);
	float f = v_k.x * threads, id = mod(floor(f), threads), fw = fwidth(f);
	float band = pow(0.5 - 0.5 * cos(6.2831853 * fract(f)), 1.5);
	band = mix(band, 0.42, smoothstep(0.22, 0.60, fw)) * mix(0.80, 1.20, hash(id));
	float rim = exp(-pow(e / 0.085, 2.0));
	vec3 m = n * side;
	const vec3 L = vec3(-0.52, -0.62, 0.59);
	float dl = dot(m, L), diff = max(dl, 0.0), wrap = clamp(dl * 0.5 + 0.5, 0.0, 1.0);
	float fr = pow(1.0 - min(abs(n.z), 1.0), 2.0);
	vec3 c;
	if (side > 0.0) {
		float body = 0.030 + 0.12 * wrap + 0.66 * pow(diff, 2.1) + 0.70 * fr * wrap + 0.20 * fr + 0.40 * rim;
		float lum = body * ((1.0 - thin) + thin * 1.75 * band);
		// 끝단에서 실이 하나씩 풀리고, 끝마다 빛이 맺힌다
		float cut = mix(0.845, 0.990, hash(id + 57.0));
		a *= clamp((cut - t) / (fwidth(t) * 1.5 + 0.002), 0.0, 1.0);
		a *= 1.0 - clamp((t - 0.80) / 0.12, 0.0, 1.0) * (1.0 - clamp(band * 1.5, 0.0, 1.0)) * 0.92;
		lum += 0.75 * exp(-pow((cut - 0.014 - t) / 0.007, 2.0)) * clamp(band * 1.3, 0.0, 1.0);
		float off = step(hash(id + 13.0), 0.42 * weak);
		lum *= 1.0 - 0.80 * off;
		c = tone * lum + max(lum - 0.66, 0.0) * vec3(0.62, 0.24, 0.05) + vec3(0.012, 0.026, 0.040);
		c *= 1.0 - 0.60 * lost;
	} else {
		float around = abs(0.5 - v_k.x) * 6.2831853;
		float lum = 0.030 + 0.13 * exp(-pow((v_k.w - 0.05) / 0.60, 2.0)) * exp(-pow(around / 1.4, 2.0)) + 0.10 * rim;
		c = tone * lum * vec3(0.40, 0.68, 1.0);
		a *= 1.0 - smoothstep(0.70, 0.76, t);      // 어깨 밑의 속은 앞에서 보이지 않는다
	}
	a *= COLOR.a;
	COLOR = vec4(c * COLOR.rgb * a, a);
}
