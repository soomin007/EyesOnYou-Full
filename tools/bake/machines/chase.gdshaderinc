// 뒤쫓아 무너지는 잔해 더미. scripts/ChaseHazard.gd 가 쓴다.
//
// 더미의 겉이 위(-y)를 보게 적는다. 옆에서 밀려오는 더미는 게임이 오른쪽으로 눕혀 놓는다. y 가 0 인 줄이 선두이고 아래로 갈수록 더미 속이다.
// 깨진 콘크리트 덩이가 흙과 자갈에 박혀 쌓였고, 부러진 형강과 철근이 나온 판이 그 사이로 삐져나온다.

const float UNIT = 2.0;

#include "res://tools/bake/machine_parts.gdshaderinc"

const vec3 STONE = vec3(0.376, 0.358, 0.306);
const vec3 SOIL = vec3(0.235, 0.205, 0.180);
const vec3 IRON = vec3(0.300, 0.280, 0.270);
const vec3 EMBER = vec3(0.960, 0.225, 0.045);

float h1(float n) {
	return fract(sin(n * 12.9898 + 4.137) * 43758.5453);
}

// 반지름이 1 쯤인 깨진 덩이. 구면을 고르게 나눈 열두 방향을 조금씩 흩어, 그 평면으로 공을 깎는다. 둥근 데가 남으면 냇돌로 읽힌다.
float chunk(vec3 p, float seed) {
	float d = length(p) - 1.0;
	for (int i = 0; i < 12; i++) {
		float k = seed + float(i) * 5.31;
		float y = 1.0 - (float(i) + 0.5) / 6.0;
		float a = float(i) * 2.39996 + seed;
		vec3 n = vec3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)) + (vec3(h1(k), h1(k + 1.7), h1(k + 3.1)) - 0.5) * 0.9;
		d = smax(d, dot(p, normalize(n)) - mix(0.56, 0.80, h1(k + 4.3)), 0.03);
	}
	return d;
}

// 깨진 콘크리트. 자갈이 박힌 회갈색이고 깨진 면이 닳아 밝다. old 는 흙이 묻은 정도
void rubble(vec3 q, vec3 base, float dirt, float worn, float pit, inout vec3 col, inout float shine) {
	col = base * (0.84 + 0.32 * cloudy(q * 0.21 + 9.0));
	float gravel = smoothstep(0.62, 0.74, grit(q * 0.55 + 20.0));
	col = mix(col, base * mix(0.62, 1.35, hash31(floor(q * 0.55 + 20.5))), gravel * 0.55);
	col = mix(col, SOIL * 0.9, dirt * smoothstep(0.42, 0.66, cloudy(q * 0.10 + 3.0)));
	col = mix(col, col * vec3(0.42, 0.40, 0.40), pit * 0.60);
	col = mix(col, base * 1.42, smoothstep(0.24, 0.60, worn + (cloudy(q * 0.9) - 0.5) * 0.4) * 0.50);
	shine = 0.10;
}

void old_iron(vec3 q, float worn, float pit, inout vec3 col, inout float shine) {
	steel(q * 0.6, IRON, worn * 0.8, pit, col, shine);
	float rusty = smoothstep(0.36, 0.72, cloudy(q * vec3(0.10, 0.22, 0.2) + 31.0));
	col = mix(col, vec3(0.190, 0.128, 0.096), rusty * 0.62);
	shine = mix(shine, 0.25, rusty);
}

// 흙에 박힌 자갈. 칸마다 알 하나를 흩어 놓는다. 잡음으로 흙을 울퉁불퉁하게 하면 지렁이 무늬가 된다.
float gravel(vec3 q, float seed) {
	const float STEP = 9.0;
	float d = 1e5;
	vec2 cell = floor(q.xy / STEP);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = cell + vec2(float(x), float(y));
		float h = h1(dot(g, vec2(17.31, 5.73)) + seed);
		float r = mix(2.0, 5.2, h1(h * 37.0));
		vec2 at = (g + 0.5 + 0.8 * (vec2(h, h1(h * 91.0)) - 0.5)) * STEP;
		vec3 u = (q - vec3(at, -0.35 * r)) * vec3(1.0, mix(0.9, 1.3, h1(h * 53.0)), 1.0);
		d = min(d, max(length(u) - r, 0.62 * (abs(u.x + u.y) - 1.55 * r)));
	}
	return d;
}

// ── 더미의 겉 한 토막. opt.x 는 모양의 씨앗, opt.y 가 1 이면 틈에 잔불이 남아 있다 ──
#ifdef CHASE_BANK
vec2 form(vec3 q) {
	// 덩이 사이를 메운 흙과 자갈
	float crest = 16.0 * cloudy(vec3(q.x * 0.075, opt.x * 9.0, 1.0)) - 5.0;
	float lie = 7.0 - 7.0 * cloudy(vec3(q.xy * 0.10, opt.x * 13.0));                                  // 흙이 놓인 깊이
	float soil = smax((q.z + lie) * 0.72, crest - q.y, 4.0);
	soil = smin(soil, max(gravel(q + vec3(0.0, 0.0, lie), opt.x * 7.0) * 0.72, crest - 2.0 - q.y), 0.8);
	// 토막의 양 끝은 덩이가 가린다. 흙을 끝까지 채우면 이어 붙인 자리에 곧은 금이 선다.
	soil = max(soil, max(abs(q.x) - 67.0 - 8.0 * cloudy(vec3(q.y * 0.09, sign(q.x) * 4.0, opt.x)), -26.0 - q.z));
	vec2 r = vec2(soil, 1.0);
	for (int j = 0; j < 5; j++) {
		float row = float(j);
		for (int i = 0; i < 6; i++) {
			float s = opt.x * 37.0 + float(i) * 3.17 + row * 11.9;
			float size = mix(17.0, 24.0, min(1.0, row / 3.0)) * mix(0.62, 1.70, pow(h1(s), 2.2));     // 크기를 크게 흩는다. 고르면 쌓은 돌담으로 읽힌다
			vec3 c = vec3((float(i) - 2.5) * 25.0 + 12.0 * (mod(row, 2.0) - 0.5) + 16.0 * (h1(s + 1.0) - 0.5),
					9.0 + row * 23.0 + 22.0 * (h1(s + 2.0) - 0.5), -4.0 + 9.0 * h1(s + 3.0) - 0.28 * size);
			c.x = clamp(c.x, -91.0 + size * 0.84, 91.0 - size * 0.84);                       // 칸 밖으로 나가면 잘린 자리에 곧은 금이 선다
			vec3 u = q - c;
			float far = length(u) - size;
			if (far > r.x) continue;
			u.xy = r2(h1(s + 5.0) * PI2) * u.xy;
			u.y /= mix(0.55, 1.0, h1(s + 6.0));                                            // 납작한 판 조각도 섞인다
			float d = chunk(u / size, s) * size * 0.54;
			d += 0.45 * (cloudy(q * 0.5 + s) - 0.5);
			r = both(r, vec2(d, 2.0 + h1(s + 7.0) * 0.9));
		}
	}
	return r;
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	float smoulder = opt.y * cloudy(q * 0.14 + 77.0) * smoothstep(6.0, 12.0, q.y) * smoothstep(52.0, 36.0, q.y);
	if (id < 1.5) {
		rubble(q, SOIL, 0.0, worn * 0.4, pit, col, shine);
		// 틈 깊은 곳의 잔불. 넓게 번지지 않고 갈라진 금처럼 남는다.
		float hot = smoothstep(0.58, 0.72, smoulder) * mix(0.25, 1.0, smoothstep(0.42, 0.62, grit(q * 0.62 + 5.0)));
		if (hot > 0.15) { col = mix(vec3(0.150, 0.010, 0.004), EMBER, smoothstep(0.15, 0.95, hot)); shine = 0.95; glow = 1.0; return; }
	}
	else rubble(q, STONE * mix(0.70, 1.12, fract(id) / 0.9), 0.55, worn, pit, col, shine);
	col *= mix(1.0, 0.07, smoothstep(12.0, 92.0, q.y + 10.0 * (cloudy(q * 0.08) - 0.5)));        // 속으로 갈수록 빛이 닿지 않는다
	col += vec3(0.085, 0.016, 0.004) * smoothstep(0.44, 0.62, smoulder);                         // 잔불이 곁의 돌을 물들인 빛
}
#endif

// ── 구르는 덩이. 반지름 32. opt.x 는 모양의 씨앗 ──
#ifdef CHASE_ROCK
vec2 form(vec3 q) {
	vec3 u = q / 40.0;
	u.y /= mix(0.80, 1.0, h1(opt.x));
	float d = chunk(u, opt.x * 3.7) * 40.0 * 0.78;
	d += 1.1 * (cloudy(q * 0.24 + opt.x) - 0.5);
	return vec2(d, 1.0);
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	rubble(q + opt.x * 50.0, STONE * mix(0.86, 1.06, h1(opt.x + 3.0)), 0.45, worn, pit, col, shine);
}
#endif

// ── 부러진 형강. 뿌리가 원점이고 오른쪽으로 뻗는다. 끝은 찢겼다. opt.x 길이, opt.y 휜 정도 ──
#ifdef CHASE_GIRDER
vec2 form(vec3 q) {
	q.y -= opt.y * q.x * q.x / opt.x;
	float tear = q.x - opt.x + 9.0 * grit(vec3(q.y * 0.35, q.z * 0.5, 3.0 + opt.x)) + 5.0 * grit(vec3(q.y * 1.1, 9.0, opt.x));
	float d = 1e5;
	d = min(d, slab(q, vec3(opt.x * 0.5, -8.0, 0.0), vec3(opt.x * 0.5, 1.5, 8.0), 0.5));
	d = min(d, slab(q, vec3(opt.x * 0.5, 8.0, 0.0), vec3(opt.x * 0.5, 1.5, 8.0), 0.5));
	d = min(d, slab(q, vec3(opt.x * 0.5, 0.0, 0.0), vec3(opt.x * 0.5, 8.0, 1.2), 0.2));
	vec2 r = vec2(smax(d, tear, 0.4) * 0.85, 1.0);
	// 배에 댄 버팀판과 이음 볼트
	for (int i = 0; i < 2; i++) {
		float at = opt.x * (0.34 + 0.34 * float(i));
		r = both(r, vec2(slab(q, vec3(at, 0.0, 3.6), vec3(1.0, 7.2, 3.6), 0.2), 1.0));
	}
	r = both(r, vec2(slab(q, vec3(opt.x * 0.51, 0.0, 1.8), vec3(8.0, 5.4, 0.9), 0.3), 2.0));
	for (int i = 0; i < 4; i++)
		r = both(r, vec2(bolt(q, vec3(opt.x * 0.51 + (mod(float(i), 2.0) - 0.5) * 9.6, (floor(float(i) * 0.5) - 0.5) * 6.2, 2.7), 1.2), 2.0));
	return r;
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	old_iron(q + opt.x, worn, pit, col, shine);
	if (id > 1.5) col *= 0.82;
	col *= mix(0.14, 1.0, smoothstep(6.0, 58.0, q.x));                                             // 뿌리는 더미 속에 묻혀 어둡다
}
#endif

// ── 철근이 삐져나온 콘크리트 판. 뿌리가 원점이고 오른쪽으로 뻗는다 ──
#ifdef CHASE_SLAB
vec2 form(vec3 q) {
	float tear = q.x - 66.0 + 16.0 * cloudy(vec3(q.y * 0.16, q.z * 0.14, 5.0)) + 5.0 * grit(vec3(q.y * 0.5, q.z * 0.5, 8.0));
	float d = slab(q, vec3(40.0, 0.0, 0.0), vec3(42.0, 11.0, 12.0), 0.8);
	d = smax(d * 0.9, tear * 0.75, 1.0);
	d += 0.7 * (cloudy(q * 0.32 + 4.0) - 0.5);
	vec2 r = vec2(d, 1.0);
	// 철근. 저마다 다르게 휘었다.
	for (int i = 0; i < 5; i++) {
		float k = float(i);
		vec3 a = vec3(44.0, -8.0 + 4.0 * k, 2.0 + 6.0 * h1(k + 2.0));
		vec3 c = vec3(76.0 + 20.0 * h1(k + 5.0), a.y + 22.0 * (h1(k + 7.0) - 0.42), a.z);
		vec2 t = along(q, a, vec3(70.0, a.y, a.z), c);
		r = both(r, vec2(t.x - 1.25 + 0.16 * abs(sin(t.y * 90.0)), 2.0));
	}
	return r;
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) rubble(q + 90.0, STONE * 0.95, 0.40, worn, pit, col, shine);
	else { old_iron(q, worn * 0.5, pit, col, shine); col = mix(col, vec3(0.215, 0.128, 0.086), 0.55); }
	col *= mix(0.14, 1.0, smoothstep(4.0, 44.0, q.x));
}
#endif

#include "res://tools/bake/machine_half.gdshaderinc"
