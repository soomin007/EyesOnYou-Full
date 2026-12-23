// 방해 장치. 바닥에 볼트로 박은 보라색 함이다. 가운데 분홍 고리가 이 기계의 눈이고, 위의 애자 기둥에서 갈고리 둘이 전기 공을 감싼다.
// 치수와 뼈의 자리는 scripts/gfx/actors/JammerRig.gd 와 같다. 원점은 바닥 가운데다.

#include "res://tools/bake/machine_parts.gdshaderinc"

const vec3 PURPLE = vec3(0.385, 0.185, 0.620);
const vec3 PURPLE_DEEP = vec3(0.285, 0.155, 0.430);
const vec3 DARK = vec3(0.150, 0.110, 0.195);
const vec3 STEEL = vec3(0.610, 0.580, 0.670);
const vec3 CERAMIC = vec3(0.720, 0.690, 0.740);
const vec3 COPPER = vec3(0.720, 0.400, 0.250);
const vec3 RING = vec3(0.960, 0.200, 0.800);
const vec3 BALL = vec3(0.900, 0.330, 0.960);

const float FRONT = 9.0;
const vec2 EYE_AT = vec2(0.0, -14.4);

// 함의 윤곽. 아래가 넓고 어깨를 깎았다.
float cabinet(vec2 p) {
	vec2 a = vec2(abs(p.x), p.y);
	float d = side_of(a, vec2(15.4, -1.0), vec2(20.0, -2.4));
	d = smax(d, side_of(a, vec2(13.0, -21.0), vec2(5.6, -4.0)), 1.6);
	d = smax(d, -26.6 - a.y, 1.4);
	return max(d, a.y + 1.0);
}

// ── 함과 바닥에 박은 받침 ──
#ifdef JAMMER_BASE
vec2 shape(vec3 p) {
	vec3 q = above(p, FRONT);
	float s = abs(q.x);
	float lean = FRONT + 0.045 * (q.y + 1.0);                                      // 앞판은 위로 갈수록 뒤로 눕는다
	float d = smax(cabinet(q.xy), abs(q.z) - lean, 2.0);
	// 앞판 가장자리의 이음매와 옆 환기 틈
	float inset = smoothstep(0.25, -0.25, max(cabinet(q.xy) + 2.4, max(q.y + 6.6, -24.2 - q.y))) * step(4.0, q.z);
	d += 0.75 * inset;                                                              // 앞판은 테두리보다 한 겹 들어가 있다
	for (int i = 0; i < 3; i++) {
		vec2 c = vec2(10.75 - 0.35 * float(i), -9.2 - 2.9 * float(i));
		float slit = box2(vec2(s, q.y), c, vec2(1.35, 0.72), 0.6);
		d = max(d, -max(slit, 4.4 - q.z));
	}
	vec2 r = vec2(d, 1.0);
	// 아래를 두른 두꺼운 테와 볼트
	float belt = smax(cabinet(q.xy) - 0.55, abs(q.z) - lean - 0.9, 0.8);
	r = both(r, vec2(max(belt, max(-5.6 - q.y, q.y + 0.4)), 3.0));
	for (int i = 0; i < 2; i++)
		r = both(r, vec2(bolt(vec3(s, q.y, q.z), vec3(i == 0 ? 4.2 : 11.4, -3.2, FRONT + 0.7), 0.98), 4.0));
	// 눈 자리. 두꺼운 테를 볼트 여섯으로 조이고 속은 검게 파였다.
	vec3 e = q - vec3(EYE_AT, FRONT - 0.5);
	float rim = length(e.xy);
	r.x = max(r.x, -max(rim - 7.2, -4.0 - e.z));
	float ring = smax(max(rim - 8.9, 7.0 - rim), max(e.z - 1.9, -4.0 - e.z), 0.5);
	r = both(r, vec2(ring, 4.0));
	for (int i = 0; i < 6; i++) {
		float g = PI2 * (float(i) + 0.5) / 6.0;
		r = both(r, vec2(bolt(e, vec3(cos(g) * 7.95, sin(g) * 7.95, 1.8), 0.60), 5.0));
	}
	// 꺼진 등. 켜진 고리가 이 위에 얹힌다.
	r = both(r, vec2(length(vec2(rim - 5.25, e.z + 1.0)) - 1.10, 6.0));
	r = both(r, vec2(max(rim - 7.1, abs(e.z + 3.4) - 0.8), 7.0));
	r = both(r, vec2(egg(e, vec3(0.0, 0.0, -1.0), vec3(1.7, 1.7, 1.4)), 6.0));
	// 윗판과 기둥이 꽂히는 자리, 양옆 전선이 물리는 구멍
	r = both(r, vec2(slab(q, vec3(0.0, -26.4, 0.0), vec3(8.2, 0.9, 6.6), 0.5), 3.0));
	r = both(r, vec2(drum(q, vec3(0.0, -28.0, 0.0), vec3(0.0, -26.0, 0.0), 4.4, 0.5), 4.0));
	r = both(r, vec2(drum(vec3(s, q.y, q.z), vec3(13.6, -8.4, 1.0), vec3(17.0, -8.0, 1.0), 1.75, 0.4), 4.0));
	// 바닥에 박은 받침. 함에서 비스듬히 내려온 다리 끝을 판으로 받치고 굵은 볼트로 조였다.
	vec3 f = vec3(s, q.y, q.z);
	float foot = slab(f, vec3(17.2, -0.9, 0.5), vec3(4.4, 1.0, 6.0), 0.5);
	foot = min(foot, max(max(side_of(f.xy, vec2(14.4, -8.6), vec2(0.72, -0.70)), 12.0 - f.x), max(abs(f.z - 0.5) - 1.8, max(f.x - 20.4, f.y + 0.4))));
	r = both(r, vec2(foot, 2.0));
	r = both(r, vec2(bolt_up(f, vec3(18.6, -1.9, 4.2), 1.15), 5.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, FRONT);
	glow = 0.0;
	if (id < 1.5) {
		painted(q, PURPLE, 0.48, 0.35, worn * 1.05, pit, col, shine);
		col *= mix(1.0, 0.72, smoothstep(-13.0, -5.0, q.y) * (0.55 + 0.45 * cloudy(q * vec3(0.8, 0.3, 0.8))));          // 바닥에서 튄 때
	}
	else if (id < 2.5) painted(q + 9.0, PURPLE_DEEP * 1.25, 0.42, 0.3, worn, pit, col, shine);
	else if (id < 3.5) painted(q + 5.0, DARK * 1.25, 0.44, 0.2, worn * 0.8, pit, col, shine);
	else if (id < 4.5) { steel(q, STEEL * 0.66, worn, pit, col, shine); }
	else if (id < 5.5) steel(q, STEEL * 0.50, worn, pit, col, shine);
	else if (id < 6.5) glass(vec3(0.200, 0.060, 0.180), col, shine);
	else { col = vec3(0.045, 0.025, 0.060); shine = 0.30; }                       // 고리 뒤의 검은 바닥
}
#endif

// ── 켜진 눈. 분홍으로 달아오른 유리관 고리와 가운데 점. 원점은 눈 가운데 ──
#ifdef JAMMER_CORE
vec2 shape(vec3 p) {
	float rim = length(p.xy);
	float d = length(vec2(rim - 5.25, p.z)) - 1.30;
	return both(vec2(d, 1.0), vec2(egg(p, vec3(0.0), vec3(1.95, 1.95, 1.6)), 2.0));
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	shine = 0.95;
	glow = 1.0;
	// 네온관처럼 가운데 줄만 밝고 가장자리는 짙은 분홍이다. 넓게 희면 분홍 눈으로 읽히지 않는다.
	float core = smoothstep(0.80, 1.0, n.z);
	if (id < 1.5) col = mix(RING * vec3(0.74, 0.45, 0.80), mix(RING, vec3(1.0, 0.70, 1.0), core * 0.22), smoothstep(0.15, 0.80, n.z));
	else col = mix(RING, vec3(1.0, 0.86, 1.0), smoothstep(0.55, 0.95, n.z));
}
#endif

// ── 애자 기둥. 사기 접시를 겹쳐 전기를 막는다. 원점은 함의 윗면 ──
#ifdef JAMMER_MAST
vec2 shape(vec3 p) {
	vec3 q = above(p, 0.0);
	float rim = length(q.xz);
	float u = fract((q.y + 0.4) / 2.7);
	float plate_ = 3.9 + 0.10 * q.y - 1.15 * smoothstep(0.15, 0.85, abs(u - 0.5) * 2.0);
	float d = max(rim - plate_, max(-10.6 - q.y, q.y + 0.2)) * 0.8;
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(drum(q, vec3(0.0, -13.4, 0.0), vec3(0.0, -10.2, 0.0), 2.3, 0.5), 2.0));
	r = both(r, vec2(drum(q, vec3(0.0, -0.8, 0.0), vec3(0.0, 1.6, 0.0), 4.0, 0.4), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 0.0);
	glow = 0.0;
	if (id < 1.5) {
		col = CERAMIC * (0.94 + 0.12 * cloudy(q * 0.8));
		col = mix(col, col * vec3(0.46, 0.38, 0.48), pit * 0.7);
		shine = 0.56;
	}
	else steel(q, STEEL * 0.72, worn, pit, col, shine);
}
#endif

// ── 갈고리. 공을 감싸는 뿔 한 짝. opt.x 가 1 이면 오른쪽. 밑동에 구리선을 감았다. 원점은 기둥 아래 ──
#ifdef JAMMER_PRONG
vec2 shape(vec3 p) {
	vec3 q = above(p, 1.5);
	q.x *= opt.x;
	vec2 c = along(q, vec3(1.0, 0.4, 0.0), vec3(11.6, 0.2, 0.0), vec3(8.2, -18.6, 0.0));
	float best = c.x;
	float at = c.y;
	float thick = mix(2.05, 0.42, smoothstep(0.30, 1.0, at)) * mix(0.75, 1.0, smoothstep(0.0, 0.2, at));
	vec2 r = vec2(best - thick, 1.0);
	float coil = best - thick - 0.42 + 0.30 * (1.0 - abs(sin(at * 78.0)));
	r = both(r, vec2(max(coil, max(0.24 - at, at - 0.46) * 24.0), 2.0));
	r = both(r, vec2(max(best - thick - 0.5, max(0.485 - at, at - 0.515) * 24.0), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 1.5);
	glow = 0.0;
	if (id < 1.5) painted(q + 3.0, PURPLE * 1.08, 0.52, 0.1, worn * 0.6, pit, col, shine);
	else if (id < 2.5) { col = COPPER * (0.86 + 0.22 * cloudy(q * 1.2)); col = mix(col, col * 0.4, pit * 0.7); shine = 0.72; }
	else steel(q, STEEL * 0.7, worn, pit, col, shine);
}
#endif

// ── 꼭대기의 전기 공. opt.x 가 1 이면 꺼진 유리알 ──
#ifdef JAMMER_BALL
vec2 shape(vec3 p) {
	return vec2(ball(p, vec3(0.0), 3.9), 1.0);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	shine = 0.95;
	glow = 1.0 - opt.x;
	float core = smoothstep(0.20, 0.95, n.z);
	float vein = smoothstep(0.55, 0.78, cloudy(p * vec3(1.1, 0.7, 1.0) + 5.0));
	col = mix(BALL * vec3(0.70, 0.42, 0.84), BALL * vec3(1.05, 1.15, 1.04), core);
	col = mix(col, vec3(1.0, 0.86, 1.0), max(vein * 0.38 * core, smoothstep(1.9, 0.8, length(p.xy - vec2(-1.2, -1.3)))));
	if (opt.x > 0.5) glass(vec3(0.215, 0.110, 0.240), col, shine);
}
#endif

// ── 바닥보다 높은 자리에 놓였을 때 드러나는 받침대. 원점은 바닥 ──
#ifdef JAMMER_STAND
vec2 shape(vec3 p) {
	vec3 q = above(p, 4.0);
	vec3 f = vec3(abs(q.x), q.y, abs(q.z));
	float leg = limb(f, vec3(8.0, -34.0, 2.6), vec3(8.0, -21.0, 2.6), 1.7, 1.7);
	leg = min(leg, limb(f, vec3(8.0, -21.0, 2.6), vec3(14.6, -2.0, 4.0), 1.7, 1.5));
	vec2 r = vec2(leg, 1.0);
	r = both(r, vec2(slab(q, vec3(0.0, -11.0, 0.0), vec3(12.2, 1.0, 1.0), 0.3), 1.0));
	r = both(r, vec2(min(limb(q, vec3(-9.6, -18.0, 2.0), vec3(12.0, -11.0, 2.0), 0.6, 0.6), limb(q, vec3(9.6, -18.0, 1.0), vec3(-12.0, -11.0, 1.0), 0.6, 0.6)), 3.0));
	r = both(r, vec2(slab(q, vec3(0.0, -1.2, 0.0), vec3(20.6, 1.2, 6.0), 0.6), 2.0));
	r = both(r, vec2(bolt_up(vec3(abs(q.x), q.y, q.z), vec3(18.4, -2.4, 3.6), 1.1), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 4.0);
	glow = 0.0;
	if (id < 1.5) painted(q, DARK * 1.55, 0.42, 0.6, worn, pit, col, shine);
	else if (id < 2.5) painted(q + 9.0, PURPLE_DEEP * 1.2, 0.42, 0.6, worn, pit, col, shine);
	else steel(q, STEEL * 0.55, worn, pit, col, shine);
}
#endif

// ── 바닥에 늘어진 전선. 함의 양옆 구멍에서 나와 바닥을 기어 나간다. 원점은 바닥 ──
#ifdef JAMMER_CABLE
vec2 shape(vec3 p) {
	vec3 q = above(p, 1.0);
	float d = bent_tube(q, vec3(-16.4, -8.0, 1.0), vec3(-21.6, -8.6, 1.4), vec3(-22.6, -4.6, 2.0), 1.05);
	d = min(d, bent_tube(q, vec3(-22.6, -4.6, 2.0), vec3(-23.5, -1.1, 2.6), vec3(-29.0, -1.05, 4.0), 1.05));
	d = min(d, bent_tube(q, vec3(16.4, -8.0, 1.0), vec3(21.0, -8.4, 1.4), vec3(22.0, -4.4, 2.0), 0.85));
	d = min(d, bent_tube(q, vec3(22.0, -4.4, 2.0), vec3(22.8, -0.9, 2.6), vec3(27.0, -0.85, 1.0), 0.85));
	return vec2(d, 1.0);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	rubber(above(p, 1.0), DARK * 0.95, worn, pit, col, shine);
	shine = 0.36;
}
#endif
