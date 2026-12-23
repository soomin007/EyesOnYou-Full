// 라이벌의 안테나 탑. 치수와 뼈의 자리는 scripts/gfx/actors/RivalAntennaRig.gd 와 같다.
//
// 강관 다리 넷이 앞뒤로 긴 받침 둘을 딛고 서서 머리판을 이고, 그 위로 철탑 두 마디가 올라간다. 머리판 밑의 나팔은 다리 사이에 놓인
// 교란 장치에서 나오는 기운을 받는 아가리다. 받은 것은 철탑 속의 굵은 관을 타고 꼭대기의 접시로 간다.

const float UNIT = 2.0;

#include "res://tools/bake/machine_parts.gdshaderinc"

const vec3 PAINT_C = vec3(0.352, 0.332, 0.430);
const vec3 PAINT_DEEP = vec3(0.214, 0.198, 0.280);
const vec3 DISH = vec3(0.420, 0.398, 0.515);
const vec3 IRON = vec3(0.520, 0.500, 0.590);
const vec3 DARK = vec3(0.060, 0.050, 0.092);
// 켜진 등의 바탕색. 화면에 예전 그림과 같은 보라가 나오도록 거꾸로 구했다.
const vec3 LAMP = vec3(0.471, 0.233, 0.960);
const vec3 LAMP_HOT = vec3(0.850, 0.558, 0.960);

const float FRONT = 12.0;
const float APEX = 74.0;            // 다리가 모이는 높이
const float JOINT = 124.0;          // 꺾이는 마디의 높이

void livery(vec3 q, vec3 base, float old, float worn, float pit, inout vec3 col, inout float shine) {
	painted(q * 0.5, base, 0.55, old, worn, pit, col, shine);
}

// 철탑 한 구간. 네 모서리의 기둥을 엇갈린 살이 잇는다. y0 에서 y1 까지 올라가며 반너비가 w0 에서 w1 로 줄고, 살은 n 칸이다.
// 재질은 1 기둥, 2 살, 3 살이 물리는 자리의 덧판
vec2 lattice(vec3 q, float y0, float y1, float w0, float w1, float n) {
	float k = clamp((q.y - y0) / (y1 - y0), 0.0, 1.0);
	float w = mix(w0, w1, k);
	vec3 a = vec3(abs(q.x), q.y, abs(q.z));
	vec2 r = vec2(limb(a, vec3(w0, y0, w0 * 0.8), vec3(w1, y1, w1 * 0.8), 1.55, 1.35), 1.0);
	float cut = max(y1 - q.y, q.y - y0);
	float tall = abs(y1 - y0) / n;
	float u = min(k * n, n - 0.001);
	float way = (mod(floor(u), 2.0) < 0.5 ? -1.0 : 1.0) * (q.z > 0.0 ? 1.0 : -1.0);           // 뒷면의 살은 반대로 기운다
	float slope = 2.0 * w / tall;
	float e = abs(q.x - way * w * (1.0 - 2.0 * fract(u))) / sqrt(1.0 + slope * slope);
	float bar = max(max(e - 0.80, abs(a.z - w * 0.8) - 0.55), max(cut, a.x - w)) * 0.8;
	r = both(r, vec2(bar, 2.0));
	// 살 끝을 무는 덧판. 칸이 바뀌는 자리의 기둥에 붙는다.
	float near = (floor(k * n + 0.5) / n) * (y1 - y0) + y0;
	float gus = slab(vec3(a.x, q.y - near, a.z), vec3(w - 0.4, 0.0, w * 0.8 + 0.2), vec3(1.9, 2.3, 0.6), 0.3);
	return both(r, vec2(max(gus, cut), 3.0));
}

// ── 다리와 받침과 머리판 ──
#ifdef ANTENNA_LEGS
vec2 form(vec3 p) {
	vec3 q = above(p, FRONT);
	vec3 a = vec3(abs(q.x), q.yz);
	// 앞뒤 다리가 함께 딛는 받침. 바닥에 굵은 볼트로 박혔다.
	float skid = smax(side_of(a.xy, vec2(47.0, -5.0), vec2(5.0, -3.0)), side_of(a.xy, vec2(27.0, -5.0), vec2(-5.0, -3.0)), 0.6);
	skid = smax(skid, max(-5.0 - a.y, a.y), 0.8);
	vec2 r = vec2(smax(skid, abs(a.z) - 12.0, 0.8), 2.0);
	r = both(r, vec2(bolt_up(vec3(a.x, a.y, abs(a.z)), vec3(43.4, -5.0, 8.4), 1.7), 4.0));
	r = both(r, vec2(bolt_up(vec3(a.x, a.y, abs(a.z)), vec3(30.0, -5.0, 8.4), 1.7), 4.0));
	// 다리. 아래위 끝에 두꺼운 이음매를 물렸다.
	vec3 b = vec3(a.x, a.y, abs(a.z));
	vec3 foot = vec3(37.0, -5.0, 8.6);
	vec3 top = vec3(9.6, -APEX + 1.0, 5.4);
	r = both(r, vec2(limb(b, foot, top, 3.1, 2.4), 1.0));
	vec3 way = normalize(top - foot);
	r = both(r, vec2(drum(b, foot - way * 0.4, foot + way * 5.0, 4.4, 0.7), 3.0));
	r = both(r, vec2(drum(b, top - way * 6.0, top, 3.6, 0.6), 3.0));
	// 가로대. 그 위는 나팔이 내려오는 자리라 비워 둔다.
	r = both(r, vec2(drum(b, vec3(0.0, -46.0, 7.0), vec3(20.8, -46.0, 7.0), 1.7, 0.2), 1.0));
	r = both(r, vec2(drum(b, vec3(20.8, -48.4, 7.0), vec3(20.8, -43.6, 7.0), 3.3, 0.6), 3.0));
	// 머리판
	float head = smax(side_of(a.xy, vec2(14.0, -79.0), vec2(10.0, 2.0)), max(-79.4 - a.y, a.y + 68.6), 1.6);
	head = smax(head, abs(a.z) - 9.0, 1.2);
	head = groove(head, a.y + 71.6, 0.6, 0.9);
	r = both(r, vec2(head, 1.0));
	r = both(r, vec2(bolt(a, vec3(10.4, -75.6, 9.0), 1.35), 4.0));
	r = both(r, vec2(bolt(a, vec3(4.0, -75.6, 9.0), 1.35), 4.0));
	return r;
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, FRONT);
	glow = 0.0;
	if (id < 1.5) livery(q, PAINT_C, 0.35, worn, pit, col, shine);
	else if (id < 2.5) livery(q + 30.0, PAINT_DEEP * 1.15, 0.45, worn, pit, col, shine);
	else if (id < 3.5) steel(q * 0.6, IRON * 0.66, worn, pit, col, shine);
	else steel(q * 0.6, IRON * 0.90, worn, pit, col, shine);
	if (q.z < -2.0) col *= 0.62;                                                     // 뒤쪽 다리는 어둡게 물러난다
	col *= mix(1.0, 0.72, smoothstep(-16.0, -2.0, q.y));                             // 바닥에서 튄 때
}
#endif

// ── 기운을 받는 나팔. 머리판 밑에 매달려 아래를 본다. 원점은 바닥 가운데 ──
#ifdef ANTENNA_HORN
vec2 form(vec3 p) {
	vec3 q = above(p, FRONT);
	float g = length(q.xz);
	float k = clamp((q.y + 69.0) / 8.0, 0.0, 1.0);
	float w = 3.4 + 4.6 * k * k;
	vec2 r = vec2(max((g - w) * 0.8, max(-69.4 - q.y, q.y + 61.6)), 1.0);
	r = both(r, vec2(length(vec2(g - 8.0, q.y + 61.6)) - 1.05, 1.0));
	return both(r, vec2(length(vec2(g - 4.6, q.y + 66.2)) - 1.15, 2.0));               // 목을 두른 켜진 고리
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, FRONT);
	glow = 0.0;
	if (id < 1.5) { steel(q * 0.6, IRON * 0.60, worn, pit, col, shine); return; }
	col = LAMP_HOT; shine = 0.95; glow = 1.0;
}
#endif

// ── 철탑의 아래 마디. 원점은 바닥 가운데 ──
#ifdef ANTENNA_MAST_L
vec2 form(vec3 p) {
	vec3 q = above(p, FRONT);
	vec2 r = lattice(q, -APEX - 4.0, -JOINT, 9.0, 7.0, 4.0);
	r = both(r, vec2(drum(q, vec3(0.0, -APEX - 4.0, 0.0), vec3(0.0, -JOINT, 0.0), 1.9, 0.1), 4.0));            // 속을 올라가는 굵은 관
	// 두 마디를 잇는 경첩판
	float plate_ = slab(q, vec3(0.0, -JOINT, 0.0), vec3(9.8, 3.1, 7.4), 0.8);
	r = both(r, vec2(plate_, 5.0));
	for (int i = 0; i < 2; i++)
		r = both(r, vec2(bolt(vec3(abs(q.x), q.yz), vec3(i == 0 ? 2.6 : 7.2, -JOINT, 7.4), 1.2), 6.0));
	return r;
}
#endif

// ── 철탑의 위 마디. 원점은 경첩 ──
#ifdef ANTENNA_MAST_U
const float TOP = 69.0;

vec2 form(vec3 p) {
	vec3 q = above(p, FRONT);
	vec2 r = lattice(q, 0.0, -TOP, 7.0, 4.6, 5.0);
	r = both(r, vec2(drum(q, vec3(0.0, 0.0, 0.0), vec3(0.0, -TOP, 0.0), 1.8, 0.1), 4.0));
	r = both(r, vec2(drum(q, vec3(0.0, -TOP + 1.0, 0.0), vec3(0.0, -TOP - 4.0, 0.0), 5.4, 0.6), 5.0));
	// 등. 앞면의 살에 물린 작은 함
	r = both(r, vec2(slab(q, vec3(0.0, -34.0, 5.4), vec3(6.6, 1.0, 0.8), 0.3), 5.0));
	r = both(r, vec2(drum(q, vec3(0.0, -34.0, 4.8), vec3(0.0, -34.0, 7.4), 3.0, 0.5), 5.0));
	return both(r, vec2(egg(q, vec3(0.0, -34.0, 7.4), vec3(2.1, 2.1, 1.5)), 7.0));
}
#endif

#if defined(ANTENNA_MAST_L) || defined(ANTENNA_MAST_U)
void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, FRONT);
	glow = 0.0;
	if (id < 1.5) livery(q, PAINT_C, 0.35, worn, pit, col, shine);
	else if (id < 2.5) livery(q + 20.0, PAINT_DEEP * 1.45, 0.30, worn, pit, col, shine);
	else if (id < 3.5) livery(q + 40.0, PAINT_C * 0.86, 0.35, worn, pit, col, shine);
	else if (id < 4.5) {
		rubber(q * 0.6, vec3(0.085, 0.070, 0.125), worn, pit, col, shine);
		col *= 0.75 + 0.35 * step(0.5, fract(q.y * 0.22));                           // 마디마디 감은 조임띠
	}
	else if (id < 5.5) steel(q * 0.6, IRON * 0.72, worn, pit, col, shine);
	else if (id < 6.5) steel(q * 0.6, IRON * 0.92, worn, pit, col, shine);
	else { col = LAMP_HOT; shine = 0.95; glow = 1.0; return; }
	if (q.z < -1.0) col *= 0.60;
}
#endif

// ── 접시. 원점은 접시를 받치는 축이고, 아가리는 그 위 13 에 있다 ──
#if defined(ANTENNA_DISH) || defined(ANTENNA_FEED)
const float R = 31.0;
const float DEEP = 14.6;
const float LEAN = 0.2278;          // 보는 쪽으로 숙인 정도. 가장자리의 타원이 31 x 7 이 된다

// 접시의 좌표. x 가로, y 아가리 밖으로 나온 정도, z 먼 쪽
vec3 into(vec3 q, float at) {
	vec3 u = q - vec3(0.0, at, 0.0);
	float c = cos(LEAN);
	float s = sin(LEAN);
	return vec3(u.x, -u.y * c + u.z * s, -u.y * s - u.z * c);
}

float bowl(vec3 u) {
	float k = length(u.xz) / R;
	return (u.y + DEEP * (1.0 - k * k)) / sqrt(1.0 + 4.0 * DEEP * DEEP * k * k / (R * R));
}
#endif

#ifdef ANTENNA_DISH
vec2 form(vec3 q) {
	vec3 u = into(q, -13.0);
	float g = length(u.xz);
	float b = bowl(u);
	float az = atan(u.x, u.z);
	float s = (fract(az / PI2 * 14.0) - 0.5) / 14.0 * PI2 * g;                       // 살 사이의 한가운데에서 잰 자리
	float gap = PI2 * g / 28.0 - abs(s);                                             // 판과 판이 만나는 금까지
	float skin = abs(b) - 0.85;
	skin = groove(skin, gap, 0.5, 0.45);
	skin = groove(skin, g - 19.0, 0.5, 0.45);
	vec2 r = vec2(max(skin * 0.85, g - R), 1.0);
	// 바깥을 받치는 살과 두 줄 테
	r = both(r, vec2(max(max(gap - 0.75, abs(b + 1.6) - 1.6), max(g - R + 0.6, 7.0 - g)) * 0.85, 2.0));
	r = both(r, vec2(max(length(vec2(g - 20.0, b + 2.4)) - 1.15, b), 2.0));
	// 가장자리를 두른 테. 등이 달리는 홈이 안쪽에 나 있다.
	float rim = length(vec2(g - R - 0.2, u.y - 0.1)) - 2.0;
	rim = max(rim, -(length(vec2(g - 29.6, u.y - 1.7)) - 1.1));
	r = both(r, vec2(rim, 3.0));
	// 안쪽 벽의 켜진 고리
	r = both(r, vec2(length(vec2(g - 21.4, b - 0.9)) - 0.95, 4.0));
	// 접시를 문 허브와 그 밑의 구동부
	r = both(r, vec2(drum(q, vec3(0.0, -2.6, 0.0), vec3(0.0, 3.2, 0.0), 6.6, 0.8), 5.0));
	float box_ = smax(side_of(vec2(abs(q.x), q.y), vec2(6.6, 10.0), vec2(12.0, 1.4)), max(1.0 - q.y, q.y - 11.0), 1.6);
	r = both(r, vec2(smax(box_, abs(q.z) - 6.0, 1.4), 6.0));
	r = both(r, vec2(bolt(vec3(abs(q.x), q.yz), vec3(3.8, 7.6, 6.0), 1.05), 5.0));
	return both(r, vec2(slab(q, vec3(0.0, 4.6, 6.0), vec3(3.4, 0.7, 0.6), 0.3), 7.0));
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	vec3 u = into(q, -13.0);
	if (id < 1.5) {
		// 안쪽은 검은 도료를 입혀 켜진 고리만 빛난다
		float in_ = smoothstep(-0.2, 0.3, bowl(u));
		livery(q + 11.0, mix(DISH, vec3(0.140, 0.108, 0.225), in_), 0.35, worn * (1.0 - in_), pit, col, shine);
	}
	else if (id < 2.5) livery(q + 50.0, PAINT_C * 0.80, 0.35, worn, pit, col, shine);
	else if (id < 3.5) {
		livery(q + 80.0, DISH * 1.22, 0.25, worn, pit, col, shine);
		if (length(u.xz) < 30.4 && u.y > 0.4) { col = DARK; shine = 0.4; }
	}
	else if (id < 4.5) { col = LAMP; shine = 0.95; glow = 1.0; }
	else if (id < 5.5) steel(q * 0.6, IRON * 0.75, worn, pit, col, shine);
	else if (id < 6.5) livery(q + 90.0, PAINT_DEEP * 1.3, 0.35, worn, pit, col, shine);
	else { col = DARK; shine = 0.4; }
}
#endif

// ── 접시 위의 방출구. 가장자리에서 모인 다리 넷이 켜진 공을 문다. 원점은 접시의 축에서 12 위 ──
#ifdef ANTENNA_FEED
vec2 form(vec3 q) {
	vec3 u = into(q, -1.0);
	vec3 a = vec3(abs(u.x), u.y, abs(u.z));
	vec2 r = vec2(limb(a, vec3(21.6, 0.8, 21.6), vec3(2.8, 12.4, 2.8), 0.95, 0.85), 1.0);
	r = both(r, vec2(slab(a, vec3(21.4, 0.8, 21.4), vec3(1.7, 1.2, 1.7), 0.5), 2.0));
	r = both(r, vec2(limb(u, vec3(0.0, 8.6, 0.0), vec3(0.0, 12.2, 0.0), 3.3, 2.0), 2.0));
	r = both(r, vec2(hoop(u, vec3(0.0, 13.0, 0.0), vec2(4.0), 1.05), 2.0));
	return both(r, vec2(ball(u, vec3(0.0, 14.8, 0.0), 3.3), 3.0));
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) livery(q + 60.0, PAINT_C * 1.05, 0.25, worn, pit, col, shine);
	else if (id < 2.5) steel(q * 0.6, IRON * 0.62, worn, pit, col, shine);
	else { col = mix(LAMP * 1.15, vec3(0.93, 0.76, 0.96), smoothstep(0.35, 0.95, n.z)); shine = 0.95; glow = 1.0; }
}
#endif

#include "res://tools/bake/machine_half.gdshaderinc"
