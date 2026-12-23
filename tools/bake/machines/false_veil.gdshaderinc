// 거짓 VEIL 의 눈. 치수와 뼈의 자리는 scripts/gfx/actors/FalseVeilRig.gd 와 같다.
//
// 부풀어 오른 쇠 껍질 두 장이 눈초리에서 만나고, 그 사이에서 눈꺼풀 셋이 껍질 밑으로 드나든다. 흰자위 자리에는 조리개 날이 겹겹이
// 돌아 있고 가운데의 홍채가 스스로 빛난다. 둘레의 고리는 등 뒤의 축에서 뻗은 살 끝에 달려 있다.
// 정면에서만 보는 얼굴이라 윗면을 따로 보이게 하지 않는다.

const float UNIT = 2.0;

#include "res://tools/bake/machine_parts.gdshaderinc"

const vec3 SHELL = vec3(0.300, 0.282, 0.390);
const vec3 SHELL_DEEP = vec3(0.178, 0.165, 0.248);
const vec3 PLATE = vec3(0.420, 0.396, 0.530);
const vec3 DARK = vec3(0.046, 0.038, 0.074);
const vec3 STEEL = vec3(0.540, 0.515, 0.625);
// 켜진 등의 바탕색. 게임 셰이더가 3.4 배로 밝힌 뒤 누르므로, 예전 그림과 같은 보라가 나오도록 거꾸로 구한 값이다.
const vec3 IRIS_DEEP = vec3(0.191, 0.100, 0.349);
const vec3 IRIS_COL = vec3(0.424, 0.223, 0.960);
const vec3 IRIS_HOT = vec3(0.812, 0.498, 0.960);

// 눈초리가 뾰족하게 빠지는 타원까지의 거리(어림). k 가 2 보다 작을수록 뾰족하다.
float almond(vec2 p, vec2 r, float k) {
	vec2 a = abs(p) / r + 0.0001;
	float f = a.x * a.x + pow(a.y, k) - 1.0;
	return f / max(length(vec2(2.0 * a.x / r.x, k * pow(a.y, k - 1.0) / r.y)), 0.014);
}

// 그 타원을 앞으로 부풀린 겉면
float dome(vec3 p, vec3 r, float k) {
	vec3 a = abs(p) / r + 0.0001;
	float f = a.x * a.x + pow(a.y, k) + a.z * a.z - 1.0;
	return f / max(length(vec3(2.0 * a.x / r.x, k * pow(a.y, k - 1.0) / r.y, 2.0 * a.z / r.z)), 0.014);
}

// 겉면 위의 점. 볼트를 박을 깊이를 잰다.
float rise(vec2 p, vec3 r, float k) {
	vec2 a = abs(p) / r.xy;
	return r.z * sqrt(max(0.0, 1.0 - a.x * a.x - pow(a.y, k)));
}

void livery(vec3 q, vec3 base, float gloss, float old, float worn, float pit, inout vec3 col, inout float shine) {
	painted(q * 0.5, base, gloss, old, worn, pit, col, shine);
}

// ── 바깥 껍질. 두 겹이고, 눈을 두른 안쪽 띠가 한 겹 올라와 있다 ──
#if defined(VEIL_TOP) || defined(VEIL_LOW)
#ifdef VEIL_TOP
const float SIDE = -1.0;
const vec3 SIZE = vec3(50.0, 40.5, 23.0);
const vec2 MOUTH = vec2(37.0, 20.4);
const vec2 BAND = vec2(44.4, 29.6);
#else
const float SIDE = 1.0;
const vec3 SIZE = vec3(48.6, 37.2, 22.0);
const vec2 MOUTH = vec2(37.0, 16.6);
const vec2 BAND = vec2(42.6, 25.6);
#endif

float skin(vec3 q) {
	float d = dome(q, SIZE, 1.786) * 0.86;
	return d - 2.0 * smoothstep(0.7, -0.5, almond(q.xy, BAND, 1.70)) * step(0.0, q.z);
}

// 이마의 쐐기판과 턱판
float wedge(vec2 a) {
	if (SIDE < 0.0) {
		float d = side_of(a, vec2(12.4, -40.0), vec2(0.941, 0.339));
		d = smax(d, side_of(a, vec2(0.0, -24.8), vec2(0.388, 0.922)), 0.8);
		return smax(d, -42.4 - a.y, 1.2);
	}
	float d = side_of(a, vec2(8.6, 27.0), vec2(0.941, 0.339));
	return smax(d, max(26.4 - a.y, a.y - 38.6), 0.8);
}

vec2 form(vec3 q) {
	vec2 a = vec2(abs(q.x), q.y);
	float raw = dome(q, SIZE, 1.786) * 0.86;
	float d = skin(q);
	float hole = almond(q.xy, MOUTH, 1.6);
	float band = almond(q.xy, BAND, 1.70);
	float half_ = max(0.55 - SIDE * q.y, -5.0 - q.z);                    // 위아래 껍질이 갈라지는 자리와 뒤쪽
	// 이음매 넷. 판이 바깥으로 벌어져 나간다.
	float seam = SIDE < 0.0 ? min(line2(a, vec2(16.6, -26.2), vec2(23.4, -38.0)), line2(a, vec2(32.0, -17.6), vec2(41.5, -27.0)))
			: min(line2(a, vec2(14.6, 22.6), vec2(19.8, 35.6)), line2(a, vec2(30.0, 15.6), vec2(38.5, 24.4)));
	d = groove(d, seam, 0.8, 1.5 * step(0.5, band));
	vec2 r = vec2(smax(max(d, half_), 0.6 - hole, 1.0), band < 0.2 ? 2.0 : 1.0);
	// 입구를 두른 밝은 테
	float bead = length(vec2(hole - 1.2, d + 0.2)) - 1.35;
	r = both(r, vec2(max(bead, half_), 3.0));
	// 쐐기판. 겉면을 따라 휘며 한 겹 더 올라온다.
	float w = wedge(a);
	float plate_ = smax(smax(w, raw - 4.4, 1.0), max(-raw - 1.0, half_), 0.5);
	plate_ = groove(plate_, line2(a, vec2(0.0, SIDE * (SIDE < 0.0 ? 33.4 : 31.4)), vec2(SIDE < 0.0 ? 5.8 : 3.6, SIDE * (SIDE < 0.0 ? 33.4 : 31.4))) - 0.3, 0.5, 1.6);
	r = both(r, vec2(plate_, 4.0));
	// 볼트
	for (int i = 0; i < 3; i++) {
		vec2 c = SIDE < 0.0 ? (i == 0 ? vec2(28.4, -27.6) : (i == 1 ? vec2(41.4, -15.6) : vec2(17.2, -33.6)))
				: (i == 0 ? vec2(25.6, 25.6) : (i == 1 ? vec2(39.6, 13.8) : vec2(14.6, 30.6)));
		r = both(r, vec2(bolt(vec3(a, q.z), vec3(c, rise(c, SIZE, 1.786) - 0.1), 1.45), 3.0));
	}
	return r;
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	float up = SIDE < 0.0 ? 1.0 : 1.06;
	if (id < 1.5) livery(q + 12.0, SHELL * up, 0.54, 0.35, worn, pit, col, shine);
	else if (id < 2.5) livery(q + 40.0, mix(SHELL, PLATE, 0.62) * up, 0.56, 0.30, worn, pit, col, shine);
	else if (id < 3.5) steel(q * 0.6, STEEL * 0.86 * up, worn, pit, col, shine);
	else livery(q + 70.0, PLATE * 1.10 * up, 0.56, 0.35, worn, pit, col, shine);
}
#endif

// ── 눈초리에서 새는 빛. 두 껍질 사이의 틈으로 보인다 ──
#ifdef VEIL_SLIT
vec2 form(vec3 q) {
	vec3 a = vec3(abs(q.x), q.yz);
	vec2 r = vec2(drum(a, vec3(34.0, 0.1, 1.0), vec3(48.0, 0.1, 1.0), 0.85, 0.4), 1.0);
	return both(r, vec2(slab(a, vec3(41.0, 0.1, -2.0), vec3(6.6, 4.0, 1.2), 0.8), 2.0));             // 껍질이 벌어져도 뒤가 비치지 않게 막는 판
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id > 1.5) { steel(q * 0.6, DARK * 1.3, worn * 0.3, pit, col, shine); return; }
	col = IRIS_COL; shine = 0.95; glow = 1.0;
}
#endif

// ── 눈알이 앉은 속 ──
#ifdef VEIL_SOCKET
vec2 form(vec3 q) {
	float e = length(q.xy / vec2(42.0, 31.0));
	float bowl = q.z + 14.0 - 12.0 * e * e;
	bowl += 0.7 * smoothstep(0.25, 0.10, abs(fract(e * 9.0) - 0.5));
	return vec2(max(max(bowl * 0.7, (e - 1.0) * 30.0), -17.0 - q.z), 1.0);
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	steel(q * 0.6, DARK * 1.4, worn * 0.3, pit, col, shine);
	glow = 0.0;
}
#endif

// ── 조리개 날 열여섯 장. 앞 장이 뒷장을 조금씩 덮으며 돌아간다 ──
#ifdef VEIL_BLADES
float turn(vec2 p) {
	float g = length(p);
	return atan(p.x, -p.y) / PI2 * 16.0 - g * 0.050;
}

vec2 form(vec3 q) {
	float g = length(q.xy);
	float e = length(q.xy / vec2(38.0, 28.4));
	float u = fract(turn(q.xy));
	float top = 5.0 - 6.5 * e * e + 2.6 * u;
	float d = max((q.z - top) * 0.62, top - 5.0 - q.z);
	d = max(max(d, (e - 1.0) * 27.0), 17.0 - g);
	vec2 r = vec2(d, 1.0);
	return both(r, vec2(length(vec2(g - 18.4, q.z - 6.4)) - 1.5, 2.0));             // 날들을 무는 안쪽 고리
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id > 1.5) { steel(q * 0.6, STEEL * 0.60, worn, pit, col, shine); return; }
	float k = floor(turn(q.xy));
	float odd = mod(k, 2.0);
	// 쇠 그대로 두면 빛을 튕겨 내기만 해서 시커멓다. 흰자위 노릇을 하는 자리라 옅게 산화한 막을 입혀 제 색이 보이게 한다.
	steel(q * 0.6 + k * 3.7, mix(vec3(0.250, 0.205, 0.375), vec3(0.310, 0.225, 0.495), odd), worn, pit, col, shine);
	col *= 0.86 + 0.20 * fract(sin(k * 7.3) * 43.7);
	shine = min(shine, 0.56);
}
#endif

// ── 홍채. 빛나는 원판에 살 스물넷이 서 있다. 둘레는 톱니가 난 조임 고리 ──
#ifdef VEIL_IRIS
vec2 form(vec3 q) {
	float g = length(q.xy);
	float a = atan(q.x, -q.y);
	float u = (fract(a / PI2 * 12.0) - 0.5) / 12.0 * PI2 * g;
	float ring = smax(max(g - 20.2, 16.6 - g), abs(q.z) - 3.0, 0.9);
	ring = max(ring, -max(max(abs(u) - 1.0, 18.8 - g), 0.6 - q.z));
	vec2 r = vec2(ring, 1.0);
	r = both(r, vec2(max(length(q - vec3(0.0, 0.0, -30.0)) - 31.6, max(g - 17.4, -2.0 - q.z)), 2.0));
	// 빛을 가르는 얇은 살
	float v = (fract(a / PI2 * 24.0 + 0.5) - 0.5) / 24.0 * PI2 * g;
	float odd = mod(floor(a / PI2 * 24.0 + 0.5), 2.0);
	r = both(r, vec2(max(max(abs(v) - 0.30, abs(q.z - 1.2) - 1.0), max((odd > 0.5 ? 12.0 : 9.6) - g, g - 16.8)), 3.0));
	return both(r, vec2(length(vec2(g - 14.4, q.z - 1.5)) - 0.55, 3.0));
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) { steel(q * 0.6, SHELL_DEEP * 1.5, worn, pit, col, shine); return; }
	if (id > 2.5) { col = vec3(0.075, 0.032, 0.150); shine = 0.45; return; }
	float g = length(q.xy);
	float a = atan(q.x, -q.y);
	col = mix(IRIS_HOT, IRIS_COL, smoothstep(8.0, 10.2, g));
	col = mix(col, IRIS_DEEP, smoothstep(11.4, 16.6, g));
	col *= 0.90 + 0.16 * sin(a * 48.0) * smoothstep(9.0, 12.0, g);
	shine = 0.95;
	glow = 1.0;
}
#endif

// ── 동공. 검은 유리알 ──
#ifdef VEIL_PUPIL
vec2 form(vec3 q) {
	return vec2(max(length(q - vec3(0.0, 0.0, -7.0)) - 10.4, max(length(q.xy) - 7.2, -1.0 - q.z)), 1.0);
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	col = vec3(0.020, 0.010, 0.040);
	shine = 0.90;
	glow = 0.0;
}
#endif

// ── 눈꺼풀. 껍질보다 조금 작은 같은 곡면이라 껍질 밑으로 미끄러져 들어간다 ──
#if defined(VEIL_LID_T) || defined(VEIL_LID_B) || defined(VEIL_LID_M)
#ifdef VEIL_LID_B
const float SIDE = 1.0;
#else
const float SIDE = -1.0;
#endif

// 꺼풀의 가장자리에서 바깥(껍질 쪽)으로 잰 거리
float rim(vec2 p) {
#ifdef VEIL_LID_T
	return almond(p, vec2(37.2, 19.5), 1.6);
#endif
#ifdef VEIL_LID_B
	return almond(p, vec2(37.2, 15.5), 1.6);
#endif
#ifdef VEIL_LID_M
	return -24.0 + 4.0 * (1.0 - p.x * p.x / 1089.0) - p.y;
#endif
	return 0.0;
}

vec2 form(vec3 q) {
	float skin = dome(q, vec3(41.0, 38.0, 19.0), 1.80) * 0.86;
	float shell_ = max(skin, -skin - 2.6);
	float e = rim(q.xy);
	float edge = max(max(skin, -e), max(0.4 - SIDE * q.y, -4.0 - q.z));
#ifdef VEIL_LID_M
	edge = max(max(edge, abs(q.x) - 33.5), -36.0 - q.y);
#endif
	float d = max(edge, shell_);
	d = groove(d, e - 4.6, 0.6, 0.8);
	d = groove(d, e - 9.8, 0.6, 0.8);
	vec2 r = vec2(d, 1.0);
	float bead = length(vec2(e - 0.9, skin + 0.3)) - 1.25;
	return both(r, vec2(max(bead, max(0.4 - SIDE * q.y, abs(q.x) - 37.0)), 2.0));
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
#ifdef VEIL_LID_T
	const float K = 1.0;
#endif
#ifdef VEIL_LID_M
	const float K = 0.84;
#endif
#ifdef VEIL_LID_B
	const float K = 0.95;
#endif
	if (id < 1.5) livery(q + 25.0, PLATE * 0.92 * K, 0.57, 0.25, worn, pit, col, shine);
	else steel(q * 0.6, STEEL * K, worn, pit, col, shine);
}
#endif

// ── 고리 네 조각 가운데 하나. 가운데가 위(-y)를 본다. 홈을 판 테 속에 빛나는 관이 있고, 살이 등 뒤의 축으로 이어진다 ──
#ifdef VEIL_ARC
const float RING = 55.0;

vec2 form(vec3 q) {
	float g = length(q.xy);
	float a = atan(q.x, -q.y);
	float end = (abs(a) - 0.735) * RING;
	float cross_ = max(abs(g - RING) - 2.7, abs(q.z) - 2.4);
	cross_ = max(cross_, -max(abs(g - RING) - 1.25, 0.2 - q.z));
	vec2 r = vec2(smax(cross_, end, 0.4), 1.0);
	r = both(r, vec2(max(length(vec2(g - RING, q.z - 0.9)) - 1.05, end + 1.4), 3.0));
	// 눈금 셋. 가운데 것이 길다(십자의 끝).
	for (int i = 0; i < 3; i++) {
		float at = (float(i) - 1.0) * 0.5236;
		float len = i == 1 ? 5.6 : 3.4;
		vec2 u = vec2(sin(at), -cos(at));
		float cut = line2(q.xy, u * (RING - len), u * (RING + len * 0.7)) - (i == 1 ? 0.95 : 0.75);
		r = both(r, vec2(raise(cut, q.z - 2.6, 0.9, 0.3), 4.0));
	}
	// 양 끝마개
	vec2 k = vec2(sin(0.735), -cos(0.735)) * RING;
	r = both(r, vec2(slab(vec3(r2(-0.735) * (vec2(abs(q.x), q.y) - k), q.z), vec3(0.0), vec3(1.5, 3.3, 3.0), 0.5), 2.0));
	// 축에서 뻗은 살
	r = both(r, vec2(drum(q, vec3(0.0, -30.0, -1.6), vec3(0.0, -RING + 5.0, -1.0), 1.15, 0.3), 2.0));
	return both(r, vec2(slab(q, vec3(0.0, -RING + 4.2, -0.6), vec3(3.0, 1.9, 2.0), 0.5), 2.0));
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) livery(q + 5.0, SHELL_DEEP * 1.25, 0.50, 0.25, worn, pit, col, shine);
	else if (id < 2.5) steel(q * 0.6, STEEL * 0.52, worn, pit, col, shine);
	else { col = id < 3.5 ? IRIS_COL : IRIS_HOT; shine = 0.95; glow = 1.0; }
}
#endif

// ── VEIL 표식의 바늘. 여기서는 거꾸로 돈다 ──
#ifdef VEIL_HAND
vec2 form(vec3 q) {
	vec2 r = vec2(limb(q, vec3(0.0, -28.0, -1.0), vec3(0.0, -42.0, 0.0), 1.5, 1.1), 1.0);
	r = both(r, vec2(limb(q, vec3(0.0, -41.0, 0.6), vec3(0.0, -48.0, 0.6), 1.15, 1.15), 2.0));
	return both(r, vec2(ball(q, vec3(0.0, -49.0, 0.6), 2.5), 2.0));
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) steel(q * 0.6, STEEL * 0.55, worn, pit, col, shine);
	else { col = IRIS_HOT; shine = 0.95; glow = 1.0; }
}
#endif

#include "res://tools/bake/machine_half.gdshaderinc"
