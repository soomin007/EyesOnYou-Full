shader_type canvas_item;
render_mode unshaded;

// 타이틀의 눈. 구운 쇠테 안쪽의 유리와 그 속의 눈을 그린다. 왼쪽은 VEIL 의 눈이고, 오른쪽은 한 번 끝까지 간 뒤에 뜨는 라이벌의 눈동자다. 유리에 비친 등은 제자리에 있고 눈동자만 유리 속에서 움직인다.

uniform vec2 look = vec2(0.0);                // 눈동자의 자리(-1~1)
uniform vec3 tint : source_color = vec3(0.42, 0.90, 1.0);
uniform float on = 1.0;
uniform int who = 0;                          // 0 라이벌의 눈동자, 1 VEIL 의 한쪽 눈, 2 VEIL 의 두 눈
uniform float open = 1.0;                     // VEIL 이 눈을 뜬 정도
uniform vec3 shine : source_color = vec3(1.0, 0.80, 0.55);      // 유리에 비친 등의 색
uniform vec2 lamp = vec2(0.5, -0.8);          // 등이 있는 쪽

float hash(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float aa = fwidth(r) + 1e-4;
	// 유리 밑의 통. 안쪽으로 갈수록 어둡고 턱이 둘 있다
	vec3 c = mix(vec3(0.006, 0.009, 0.012), vec3(0.030, 0.038, 0.046), smoothstep(0.55, 1.0, r));
	for (int i = 0; i < 2; i++) {
		float rim = i == 0 ? 0.86 : 0.70;
		c += vec3(0.050, 0.060, 0.070) * (1.0 - smoothstep(0.0, 0.035 + aa, abs(r - rim))) * (0.35 + 0.65 * smoothstep(-0.4, 0.9, dot(p / max(r, 1e-3), -normalize(lamp))));
	}
	if (who > 0) {
		// VEIL 의 눈. 동공도 홍채도 없는 둥근 빛이다(scripts/ui/VeilFace.gd 의 눈과 같은 모양). 통 하나에 한쪽만, 문 사이의 통에는 둘이 함께 있다
		vec2 q = p - look * 0.20;
		vec2 R = who == 2 ? vec2(0.175, 0.275) : vec2(0.330, 0.500);
		if (who == 2) { q.x = abs(q.x) - 0.36; }
		R *= vec2(mix(1.18, 1.0, open), max(open, 0.07));
		vec2 u = pow(abs(q) / R, vec2(2.35));
		float d = (pow(u.x + u.y, 1.0 / 2.35) - 1.0) * min(R.x, R.y);
		float body = 1.0 - smoothstep(-aa, aa, d);
		float glow = 0.40 * exp(-max(d, 0.0) / 0.10) + 0.30 * exp(-max(d, 0.0) / 0.42);
		c = mix(c, tint * vec3(0.95, 1.02, 1.0), body * on);
		c += on * (tint * glow * mix(0.35, 1.0, open) * (1.0 - body) + vec3(0.46, 0.16, 0.03) * body * smoothstep(0.0, -0.55 * min(R.x, R.y), d));
	} else if (on < 0.5) {
		// 아직 뜨지 않은 눈. 감은 눈꺼풀이 가는 줄로만 보인다. 왼쪽 눈과 나란히 있으면 한쪽 눈을 찡긋한 얼굴이 된다
		float line = abs(length(p - vec2(0.0, -0.62)) - 0.80);
		float ends = 1.0 - smoothstep(0.36, 0.50, abs(p.x));
		c += vec3(0.46, 0.86, 1.0) * ends * step(-0.62, p.y) * (0.42 * (1.0 - smoothstep(0.030, 0.030 + aa * 1.6, line)) + 0.10 * exp(-line / 0.09));
	} else {
		// 눈동자. 결이 가운데에서 바깥으로 뻗고 가장자리는 어둡다
		vec2 q = p - look * 0.40;
		float d = length(q), a = atan(q.y, q.x);
		float cell = a * 7.0, f = fract(cell);
		float fibre = mix(hash(floor(cell)), hash(floor(cell) + 1.0), f * f * (3.0 - 2.0 * f));
		float iris = 1.0 - smoothstep(0.50 - aa, 0.50 + aa, d);
		vec3 live = tint * mix(0.62, 1.05, fibre * smoothstep(0.16, 0.44, d)) * mix(1.0, 0.45, smoothstep(0.38, 0.50, d));
		live = mix(live, vec3(1.0), 0.26 * (1.0 - smoothstep(0.18, 0.40, d)));
		vec3 dull = vec3(0.034, 0.042, 0.050) * mix(0.7, 1.2, fibre);
		c = mix(c, mix(dull, live, on), iris);
		c = mix(c, vec3(0.004, 0.010, 0.016), 1.0 - smoothstep(0.20 - aa, 0.20 + aa, d));
		c += on * tint * 0.42 * exp(-max(d - 0.46, 0.0) * 4.2) * (1.0 - iris);
	}
	// 유리에 비친 것. 등이 있는 쪽 가장자리에 초승달, 그 안쪽에 작은 점
	vec2 n = normalize(lamp);
	float arc = smoothstep(0.66, 0.90, r) * (1.0 - smoothstep(0.90, 0.99, r)) * smoothstep(0.55, 1.0, dot(p / max(r, 1e-3), n));
	c += shine * arc * 0.34;
	c += float(who == 0 && on > 0.5) * mix(vec3(1.0), shine, 0.4) * 0.85 * (1.0 - smoothstep(0.045, 0.045 + aa * 1.5, length((p - n * 0.46) * vec2(1.0, 1.15))));
	COLOR = vec4(c, 1.0 - smoothstep(1.0 - aa * 1.5, 1.0, r));
}
