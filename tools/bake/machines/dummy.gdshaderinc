// 훈련용 더미. 주물 받침에 굵은 용수철을 세우고 그 위에 모래를 채운 삼베 자루를 묶었다. 팔은 빗자루 자루만 한 각목이다.
// 치수는 scripts/gfx/actors/DummyRig.gd 와 같다. 하도 맞아서 자루에 구멍이 나고 짚이 삐져나왔다.

#include "res://tools/bake/machine_parts.gdshaderinc"

const vec3 SACK = vec3(0.880, 0.745, 0.510);
const vec3 SACK_DEEP = vec3(0.690, 0.545, 0.345);
const vec3 WOOD = vec3(0.520, 0.360, 0.225);
const vec3 IRON = vec3(0.245, 0.250, 0.275);
const vec3 STEEL = vec3(0.640, 0.655, 0.690);
const vec3 RED = vec3(0.860, 0.170, 0.135);
const vec3 PAPER = vec3(0.970, 0.935, 0.860);
const vec3 STRAW = vec3(0.900, 0.720, 0.330);
const vec3 ROPE = vec3(0.560, 0.420, 0.250);
const vec3 LAMP = vec3(1.000, 0.470, 0.130);

// 삐져나온 짚 한 줌. a 에서 dir 쪽으로 다섯 가닥이 벌어진다.
float tuft(vec3 p, vec3 a, vec3 dir, float len, float wide) {
	float d = 100.0;
	vec3 s = normalize(cross(dir, vec3(0.31, 0.17, 0.94)));
	vec3 t = cross(dir, s);
	for (int i = 0; i < 5; i++) {
		float u = float(i) / 2.0 - 1.0;
		vec3 e = a + normalize(dir + s * u * wide + t * wide * 0.6 * sin(float(i) * 2.4)) * len * (0.72 + 0.28 * abs(sin(float(i) * 1.7 + a.y)));
		d = min(d, limb(p, a - dir * 0.5 + s * u * 0.35, e, 0.24, 0.15));
	}
	return d;
}

// ── 받침. 바닥에 놓인 주물 원판이고 가운데 턱에 용수철이 물린다 ──
#ifdef DUMMY_STAND
vec2 shape(vec3 p) {
	vec3 q = above(p, 0.0) + vec3(0.0, 1.1, 0.0);
	float t = atan(q.z, q.x);
	float rim = length(q.xz);
	float d = drum(q, vec3(0.0, 0.1, 0.0), vec3(0.0, -1.7, 0.0), 10.6, 0.55);
	d = smin(d, drum(q, vec3(0.0, -1.0, 0.0), vec3(0.0, -3.5, 0.0), 4.4, 0.6), 1.7);
	// 턱을 받치는 살 여섯
	float rib = abs(sin(t * 3.0)) * rim / 3.0;
	d = smin(d, max(max(rib - 0.55, q.y + 1.0), max(max(-3.0 + (rim - 4.0) * 0.36, -3.1) - q.y, rim - 9.4)), 0.6);
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(drum(q, vec3(0.0, 0.7, 0.0), vec3(0.0, -0.35, 0.0), 10.9, 0.35), 2.0));
	for (int i = 0; i < 6; i++) {
		float g = PI2 * (float(i) + 0.5) / 6.0;
		r = both(r, vec2(bolt_up(q, vec3(cos(g) * 7.9, -1.72, sin(g) * 7.9), 0.95), 3.0));
	}
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) cast_iron(p, IRON * 1.25, worn, pit, col, shine);
	else if (id < 2.5) rubber(p, vec3(0.105, 0.10, 0.105), worn, pit, col, shine);
	else steel(p, STEEL * 0.8, worn, pit, col, shine);
}
#endif

// ── 용수철. 굵은 쇠줄이 네 바퀴 반 감기고 속에 고무 심이 있다. 원점은 받침 턱 위 ──
#ifdef DUMMY_SPRING
vec2 shape(vec3 p) {
	vec3 q = above(p, 0.0);
	float t = atan(q.z, q.x) / PI2;
	float gap = 1.78;
	float rim = length(q.xz);
	float u = q.y / gap - t;
	float coil = length(vec2(rim - 2.75, (fract(u) - 0.5) * gap)) - 0.72;
	coil = max(coil * 0.86, max(q.y - 0.2, -8.0 - q.y));
	vec2 r = vec2(coil, 1.0);
	r = both(r, vec2(limb(q, vec3(0.0, 0.5, 0.0), vec3(0.0, -9.0, 0.0), 1.25, 1.25), 2.0));
	r = both(r, vec2(drum(q, vec3(0.0, 0.9, 0.0), vec3(0.0, -0.35, 0.0), 3.75, 0.35), 3.0));
	r = both(r, vec2(drum(q, vec3(0.0, -7.6, 0.0), vec3(0.0, -8.9, 0.0), 3.70, 0.35), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) steel(p, STEEL * 0.86, worn, pit * 0.6, col, shine);
	else if (id < 2.5) rubber(p, vec3(0.085, 0.08, 0.085), worn, pit, col, shine);
	else cast_iron(p, IRON * 1.35, worn, pit, col, shine);
}
#endif

// ── 자루 몸통. 모래가 차 불룩하고 목과 밑동은 끈에 조여 주름이 모인다 ──
float sand_bag(vec3 q) {
	// 어깨가 떡 벌어진 네모난 자루. 모래가 가라앉아 아래가 조금 더 넓다.
	float low = smoothstep(-16.0, -4.0, q.y);
	float d = slab(q, vec3(0.0, -9.7, 0.0), vec3(7.7 + 0.5 * low, 10.3, 6.2 + 0.5 * low), 5.6);
	d = smin(d, egg(q, vec3(0.3, -8.2, 1.0), vec3(8.3, 7.6, 6.6)), 1.6);
	d -= 0.85 * (cloudy(q * 0.21 + 4.0) - 0.5);                                   // 속이 뭉쳐 울퉁불퉁하다
	float turn = atan(q.z, q.x);
	float rough = 0.8 * cloudy(q * 0.33);
	d += 1.5 * smoothstep(-16.6, -20.4, q.y);                                     // 목 쪽으로 오므라든다
	d -= 0.66 * fold(turn * 2.1 + rough) * smoothstep(-15.0, -18.6, q.y);
	d -= 0.50 * fold(turn * 2.4 + 0.4 + rough) * smoothstep(-4.4, -0.8, q.y);     // 밑동에도 주름이 모인다
	d -= 0.34 * drape(q, normalize(vec3(0.34, 0.90, 0.20)), 4.8, 2.6, 3.0) * smoothstep(-18.0, -14.0, q.y) * smoothstep(0.0, -4.0, q.y);
	return smax(d, q.y - 0.9, 0.5);
}

const vec2 MARK_AT = vec2(1.0, -10.4);

// 탄이 지나간 구멍들. 음수면 구멍 속이다. 과녁의 흰 테에는 뚫지 않는다. 실제 크기에서 과녁이 얼룩으로 뭉개진다.
float shot_holes(vec2 p) {
	float d = length(p - vec2(1.5, -10.9)) - 0.52;
	d = min(d, length(p - vec2(5.9, -7.6)) - 0.58);
	return min(d, length(p - vec2(-5.4, -8.0)) - 0.55);
}

#ifdef DUMMY_SACK
// 옆을 꿰맨 솔기에서 떨어진 정도
float side_seam(vec3 q) {
	return q.x + 5.9 + 0.35 * sin(q.y * 0.35) - 0.012 * (q.y + 9.0) * (q.y + 9.0);
}

vec2 shape(vec3 p) {
	vec3 q = above(p, 7.0);
	float bag = sand_bag(q);
	float d = bag - 0.028 * weave(q);
	float front = step(0.0, q.z);
	float e = side_seam(q);
	d = groove(d, e, 0.42, 0.34 * front);
	d += 0.75 * smoothstep(0.35, -0.35, shot_holes(q.xy)) * front;               // 구멍
	vec2 r = vec2(d, 1.0);
	// 솔기를 건너지르는 땀
	float run = q.y + 0.4 * e;
	float stitch = max(length(vec2(bag - 0.06, (fract(run / 1.7) - 0.5) * 1.7)) - 0.26, abs(e) - 0.95);
	r = both(r, vec2(max(max(stitch, -q.z), max(-15.6 - q.y, q.y + 2.6)), 2.0));
	// 덧대어 기운 헝겊
	vec2 k = (r2(-0.16) * (q.xy - vec2(4.2, -3.6)));
	float quilt = smax(bag - 0.34, box2(k, vec2(0.0), vec2(2.1, 1.7), 0.3), 0.2);
	r = both(r, vec2(max(quilt, -q.z), 3.0));
	float at_edge = abs(box2(k, vec2(0.0), vec2(1.65, 1.25), 0.2)) - 0.10;
	float dash = abs(fract(atan(k.y, k.x) * 2.2) - 0.5) - 0.26;
	r = both(r, vec2(max(max(length(vec2(bag - 0.40, max(at_edge, 0.0))) - 0.16, dash), -q.z), 2.0));
	// 삐져나온 짚
	r = both(r, vec2(tuft(q, vec3(-5.5, -8.2, 5.0), normalize(vec3(-0.55, 0.45, 0.7)), 2.6, 0.55), 4.0));
	r = both(r, vec2(tuft(q, vec3(5.9, -7.6, 5.4), normalize(vec3(0.55, 0.50, 0.65)), 1.8, 0.5), 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 7.0);
	glow = 0.0;
	if (id < 1.5) {
		burlap(q, SACK, worn, pit, col, shine);
		// 흰 칠과 붉은 칠로 그린 과녁. 올이 성긴 데와 닳은 데는 칠이 빠졌다.
		float rim = length(q.xy - MARK_AT) + 0.22 * (cloudy(q * 1.3) - 0.5);
		float thin = smoothstep(0.80, 0.56, cloudy(q * 1.05 + 50.0) - 0.04 * weave(q));
		vec3 ink = mix(RED, PAPER, smoothstep(2.05, 2.2, rim) * smoothstep(4.2, 4.05, rim));
		ink *= 0.90 + 0.16 * cloudy(q * 0.9 + 4.0);
		col = mix(col, ink * mix(1.0, 0.72, pit * 0.7), smoothstep(6.15, 6.0, rim) * thin * step(0.0, q.z) * 0.95);
		float hole = shot_holes(q.xy);
		col = mix(col, col * vec3(0.42, 0.34, 0.28), smoothstep(0.75, 0.0, hole) * 0.8);          // 그을린 둘레
		col = mix(col, vec3(0.055, 0.040, 0.030), smoothstep(0.16, -0.10, hole));
		col = mix(col, col * vec3(0.66, 0.60, 0.56), smoothstep(-4.0, 1.0, q.y) * 0.40);          // 아래쪽에 앉은 때
	} else if (id < 2.5) { col = vec3(0.235, 0.150, 0.095); shine = 0.10; }
	else if (id < 3.5) burlap(q + 7.0, SACK_DEEP * vec3(0.86, 0.92, 1.06), worn, pit, col, shine);
	else { col = STRAW * (0.8 + 0.3 * grit(q * 2.0)); shine = 0.14; }
}
#endif

// ── 팔. 각목 하나를 가로질러 묶고 끝을 자루천으로 감쌌다 ──
#ifdef DUMMY_ARMS
vec2 shape(vec3 p) {
	vec3 q = above(p, -1.0);
	vec3 a = q - vec3(0.0, -0.1, -2.0);
	a.y += 0.018 * a.x;
	float bar = slab(a, vec3(0.0), vec3(12.4, 1.25, 1.35), 0.42);
	bar = groove(bar, abs(a.y + 0.2 + 0.10 * sin(a.x * 0.7)) - 0.02, 0.16, 0.14);
	vec2 r = vec2(bar, 1.0);
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? -1.0 : 1.0;
		vec3 c = vec3(a.x * s, a.y, a.z);
		float ball_ = slab(c, vec3(11.9, 0.0, 0.0), vec3(2.1, 2.75, 2.6), 1.7);
		float turn = atan(c.z, c.y);
		ball_ -= 0.30 * fold(turn * 1.7 + 0.8 * cloudy(q * 0.5)) * smoothstep(0.8, 2.2, abs(c.x - 11.9));
		r = both(r, vec2(ball_ - 0.028 * weave(q), 2.0));
		// 손목을 조인 끈과 그 뒤로 벌어진 자락
		float cuff = drum(c, vec3(8.4, 0.0, 0.0), vec3(9.7, 0.0, 0.0), 2.05 + 0.30 * fold(turn * 2.2) * 1.0, 0.4);
		r = both(r, vec2(cuff, 2.0));
		float twist = min(length(vec2(length(c.yz) - 1.95, c.x - 9.75)), length(vec2(length(c.yz) - 1.95, c.x - 10.35))) - 0.42;
		r = both(r, vec2(twist, 3.0));
		r = both(r, vec2(tuft(c, vec3(13.5, 0.9, 0.6), vec3(0.72, 0.66, 0.20), 1.5, 0.5), 4.0));
	}
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, -1.0);
	glow = 0.0;
	if (id < 1.5) timber(q.x, q.yz, WOOD, worn, pit, col, shine);
	else if (id < 2.5) burlap(q, SACK_DEEP * 1.12, worn, pit, col, shine);
	else if (id < 3.5) rope(q, atan(q.z + 2.0, q.y) * 3.0 + q.x * 5.0, ROPE, pit, col, shine);
	else { col = STRAW * (0.8 + 0.3 * grit(q * 2.0)); shine = 0.14; }
}
#endif

// ── 머리. 자루 귀퉁이를 모아 목을 끈으로 묶었다. 원점은 목 ──
#ifdef DUMMY_SKULL
float skull_bag(vec3 q) {
	float d = egg(q, vec3(0.15, -5.5, 0.0), vec3(5.25, 5.35, 4.9));
	d = smin(d, egg(q, vec3(0.3, -3.6, 0.2), vec3(4.7, 3.6, 4.6)), 1.4);
	d -= 0.80 * (cloudy(q * 0.24 + 8.0) - 0.5);
	float turn = atan(q.z, q.x);
	d -= 0.52 * fold(turn * 1.9 + 0.7 * cloudy(q * 0.4)) * smoothstep(-3.4, -0.6, q.y);
	d -= 0.30 * drape(q, normalize(vec3(0.75, 0.55, 0.2)), 3.8, 2.0, 8.0) * smoothstep(-2.0, -5.0, q.y);
	return d;
}

vec2 shape(vec3 p) {
	vec3 q = above(p, 4.6);
	float bag = skull_bag(q);
	float d = bag - 0.028 * weave(q);
	float front = step(0.0, q.z);
	// 정수리를 넘어가는 솔기
	float e = q.x + 2.5 + 0.03 * (q.y + 5.0) * (q.y + 5.0);
	d = groove(d, e, 0.40, 0.30 * front * smoothstep(-2.0, -3.5, q.y));
	vec2 r = vec2(d, 1.0);
	// 굵은 실로 꿰맨 눈 두 개와 입
	float eye = 100.0;
	eye = min(eye, line2(q.xy, vec2(-0.45, -7.0), vec2(1.95, -4.5)));
	eye = min(eye, line2(q.xy, vec2(1.95, -7.0), vec2(-0.45, -4.5)));
	eye = min(eye, line2(q.xy, vec2(3.05, -6.9), vec2(4.75, -4.7)));
	eye = min(eye, line2(q.xy, vec2(4.70, -6.9), vec2(3.10, -4.7)));
	r = both(r, vec2(max(length(vec2(bag - 0.05, eye)) - 0.40, -q.z), 2.0));
	// 목을 두 번 돌려 묶은 끈과 매듭, 그 밑으로 벌어진 자락
	float neck = min(hoop(q, vec3(0.1, -0.35, 0.0), vec2(2.95, 2.75), 0.55), hoop(q, vec3(0.1, 0.60, 0.0), vec2(2.95, 2.75), 0.55));
	r = both(r, vec2(neck, 3.0));
	r = both(r, vec2(min(ball(q, vec3(1.5, 0.15, 2.9), 0.85), limb(q, vec3(1.6, 0.3, 3.2), vec3(2.4, 2.9, 3.4), 0.36, 0.30)), 3.0));
	float turn = atan(q.z, q.x);
	float wide = 2.7 + 0.72 * (q.y - 0.8) + 0.45 * fold(turn * 2.0 + 0.3);
	float ruff = max(abs(length(q.xz / vec2(1.05, 0.95)) - wide) - 0.36, max(0.7 - q.y, q.y - 2.7 - 0.30 * sin(turn * 4.0)));
	r = both(r, vec2(ruff * 0.7, 1.0));
	r = both(r, vec2(tuft(q, vec3(-2.3, -10.0, 0.6), normalize(vec3(-0.55, -0.80, 0.25)), 2.0, 0.5), 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 4.6);
	glow = 0.0;
	if (id < 1.5) burlap(q + 3.0, SACK * 1.05, worn, pit, col, shine);
	else if (id < 2.5) { col = vec3(0.110, 0.070, 0.055); shine = 0.12; }
	else if (id < 3.5) rope(q, atan(q.z, q.x) * 9.0 + q.y * 5.0, ROPE, pit, col, shine);
	else { col = STRAW * (0.8 + 0.3 * grit(q * 2.0)); shine = 0.14; }
}
#endif

// ── 탄을 튕겨 내는 강철판. 가슴에 가죽 띠로 매고 네 귀를 볼트로 조였다 ──
#ifdef DUMMY_PLATE
float curve_of(float x) {
	return 9.2 - 0.030 * (x - 1.0) * (x - 1.0);
}

float outline_(vec2 p) {
	p -= vec2(1.0, -10.0);
	vec2 a = abs(p);
	float d = max(a.x - 8.0, a.y - 7.4);
	return smax(d, dot(a - vec2(8.0, 0.0), normalize(vec2(0.97, 0.24))), 0.4);
}

vec2 shape(vec3 p) {
	vec3 q = above(p, 9.4);
	vec2 r = vec2(100.0, 1.0);
	// 자루를 두른 가죽 띠 둘
	float bag = sand_bag(q);
	float strap = max(bag - 0.55, -(bag + 0.3));
	strap = max(smax(strap, abs(abs(q.y + 9.9) - 4.6) - 0.95, 0.2), 0.6 - q.z);      // 등 쪽은 자루에 가려 보이지 않는다
	r = both(r, vec2(strap, 4.0));
	float z = q.z - curve_of(q.x);
	float d = raise(outline_(q.xy) + 0.1, z, 0.62, 0.42);
	// 탄에 맞아 팬 자리
	d += 0.55 * exp(-dot(q.xy - vec2(-2.9, -13.9), q.xy - vec2(-2.9, -13.9)) * 1.5);
	d += 0.50 * exp(-dot(q.xy - vec2(4.9, -6.3), q.xy - vec2(4.9, -6.3)) * 1.7);
	d += 0.42 * exp(-dot(q.xy - vec2(0.4, -5.4), q.xy - vec2(0.4, -5.4)) * 1.9);
	// 등이 들어앉은 홈과 테
	float slot = box2(q.xy, vec2(1.1, -10.3), vec2(4.9, 1.55), 0.5);
	d = min(d, raise(slot - 0.55, z - 0.62, 0.42, 0.3));
	d = max(d, -max(slot, 0.35 - z));
	r = both(r, vec2(d * 0.92, 1.0));
	r = both(r, vec2(limb(vec3(q.xy, z), vec3(-2.7, -10.3, 0.62), vec3(4.9, -10.3, 0.62), 0.95, 0.95), 2.0));
	for (int i = 0; i < 4; i++) {
		vec2 c = vec2(i % 2 == 0 ? -4.9 : 6.9, i < 2 ? -15.3 : -4.7);
		r = both(r, vec2(bolt(vec3(q.xy, z), vec3(c, 0.62), 1.15), 3.0));
	}
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 9.4);
	glow = 0.0;
	if (id < 1.5) {
		// 넓은 판은 쇠의 광택을 다 주지 않는다. 편평한 거울은 방의 한 가지 색만 비춰 오히려 칙칙하다.
		steel(q, STEEL * 1.12, worn, pit, col, shine);
		shine = min(shine, 0.57);
		float hit = max(exp(-dot(q.xy - vec2(-2.9, -13.9), q.xy - vec2(-2.9, -13.9)) * 1.1), max(exp(-dot(q.xy - vec2(4.9, -6.3), q.xy - vec2(4.9, -6.3)) * 1.2), exp(-dot(q.xy - vec2(0.4, -5.4), q.xy - vec2(0.4, -5.4)) * 1.4)));
		col = mix(col, vec3(0.20, 0.185, 0.18), smoothstep(0.10, 0.45, hit) * 0.6);
		col = mix(col, vec3(0.86, 0.86, 0.86), smoothstep(0.55, 0.85, hit));
		col = mix(col, RUST * 1.2, smoothstep(0.60, 0.80, cloudy(q * vec3(0.9, 0.30, 0.9) + 60.0)) * 0.35);
	} else if (id < 2.5) {
		col = mix(LAMP, vec3(1.0, 0.74, 0.40), smoothstep(0.75, 0.1, abs(q.y + 10.3)));
		shine = 0.95;
		glow = 1.0;
	} else if (id < 3.5) cast_iron(q, IRON * 1.5, worn, pit, col, shine);
	else { rubber(q, vec3(0.235, 0.145, 0.095), worn, pit, col, shine); shine = 0.30; }
}
#endif
