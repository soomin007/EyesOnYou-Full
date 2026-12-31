// 떼로 몰려오는 경비의 부품. 투구도 갑옷도 없이 검은 복면과 붉은 천옷 차림이다. 한 발이면 쓰러진다는 것이 멀리서도 보여야 한다.
// 처음에는 정찰병의 그림에서 어깨판과 무전기만 뺐는데, 게임 크기에서는 둘이 거의 같아 보였다(2026-12-31 사용자 "지금보니 조금 다르게 생기긴 했네").
// 손과 장화와 허리띠와 총은 정찰병의 것을 그대로 쓴다.
#include "res://tools/bake/guard_parts.gdshaderinc"

const vec3 COAT = vec3(0.590, 0.190, 0.155);
const vec3 KNIT = vec3(0.205, 0.198, 0.225);
const vec3 RIG = vec3(0.165, 0.160, 0.178);
const vec3 POUCH = vec3(0.300, 0.290, 0.315);
const vec3 SKIN = vec3(0.900, 0.680, 0.545);

// ── 복면과 털모자. 눈가만 드러난다 ────────────────────────
#ifdef SWARM_HEAD
const float TURN = 0.48;
float skull(vec3 q) {
	float f = egg(q, vec3(0.0, -5.5, 0.0), vec3(4.70, 5.05, 4.35));
	f = smin(f, egg(q, vec3(1.8, -2.3, 0.0), vec3(3.05, 2.75, 2.90)), 1.2);
	f = smin(f, egg(q, vec3(4.55, -3.5, 0.0), vec3(0.95, 1.25, 0.95)), 0.8);          // 코
	return smin(f, limb(q, vec3(-0.9, -1.8, 0.0), vec3(-1.0, 2.0, 0.0), 2.8, 3.1), 1.0);
}

// 눈가의 구멍. 음수면 드러난 자리다
float hole(vec3 q) {
	return smax(abs(q.y + 5.0 - 0.05 * q.x) - 1.20, 0.7 - q.x, 0.8);
}

float brim(vec3 q) {
	return q.y + 6.85 + 0.10 * q.x;
}

vec2 shape(vec3 p) {
	vec3 q = toward(p, TURN);
	float face = skull(q);
	vec2 r = vec2(face, 1.0);
	// 복면. 살갗보다 한 겹 두껍고 구멍 둘레는 말려 있다. 입가에 가로 주름이 진다
	float h = hole(q);
	float wrap = face - 0.42 - 0.10 * fold((q.y + 0.25 * q.x) / 1.5) * smoothstep(-3.6, -2.4, q.y);
	wrap = smin(smax(wrap, -h, 0.25), hem(face - 0.25, h, 0.34), 0.2);
	r = both(r, vec2(wrap, 2.0));
	// 털모자. 골이 세로로 지고 아랫단을 두껍게 접었다
	float cap = egg(q, vec3(-0.25, -5.9, 0.0), vec3(5.55, 5.75, 5.20));
	float turnd = atan(q.z, q.x);
	cap -= 0.13 * fold(turnd * 5.0) * smoothstep(-11.0, -9.0, q.y);
	float line = brim(q);
	r = both(r, vec2(smax(cap, line, 0.3), 3.0));
	r = both(r, vec2(smax(cap - 0.50, abs(line + 0.55) - 1.05, 0.45), 4.0));
	// 눈. 가까운 쪽만 보인다
	r = both(r, vec2(egg(q, vec3(4.05, -5.0, 1.75), vec3(0.75, 0.62, 0.95)), 5.0));
	// 귀에 낀 수신기. 켜지는 빛은 게임이 얹는다(빛 채널 1)
	vec3 c = vec3(-0.35, -4.2, 4.15);
	r = both(r, vec2(drum(q, c, c + vec3(0.0, 0.0, 1.25), 1.55, 0.4), 6.0));
	r = both(r, vec2(limb(q, c + vec3(0.3, 0.9, 0.6), vec3(3.4, -1.5, 3.0), 0.34, 0.30), 6.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) {
		col = SKIN * (0.95 + 0.10 * cloudy(q * 0.9 + 3.0));
		col = mix(col, col * vec3(0.55, 0.42, 0.38), pit * 0.6);
		col = mix(col, KNIT * 0.7, 0.75 * smoothstep(-5.55, -6.05, q.y));          // 눈썹 그늘
		shine = 0.22;
	} else if (id < 2.5) cloth(q, KNIT * 0.86, worn, pit, col, shine);
	else if (id < 3.5) cloth(q, KNIT * 1.12, worn, pit, col, shine);
	else if (id < 4.5) cloth(q, KNIT * 1.42, worn, pit, col, shine);
	else if (id < 5.5) { col = vec3(0.05, 0.04, 0.05); shine = 0.8; }
	else hard(q, BLACK * 0.85, 0.36, worn, pit, col, shine);
}
#endif

// ── 몸통. 붉은 점퍼 위에 탄창 주머니 셋을 단 멜빵을 멨다 ──
#ifdef SWARM_TORSO
#define TURN (0.50 - bend)          // 굽힘 자리에 가슴이 돈 각도가 온다
float rib(vec3 q) {
	float d = egg(q, vec3(-0.1, -10.2, 0.0), vec3(5.9, 6.7, 5.8));
	return smin(d, limb(q, vec3(-0.1, -6.6, 0.0), vec3(-0.1, -1.4, 0.0), 4.9, 4.65), 1.8);
}

vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	vec3 b = toward(p, 0.50);
	float body = rib(a);
	float hips = egg(b, vec3(-0.1, 0.5, 0.0), vec3(4.95, 3.45, 5.1));
	float coat = body - 0.46 * fold((a.y + 0.34 * a.x + 1.2 * cloudy(a * 0.35)) / 2.3) * smoothstep(-13.0, -6.0, a.y);
	coat -= 0.30 * drape(a, normalize(vec3(0.7, 0.6, 0.2)), 3.4, 2.0, 9.0) * smoothstep(-9.0, -12.0, a.y);
	coat = groove(coat, a.z - 0.2, 0.22, 0.30 * smoothstep(3.0, 4.6, a.x));                 // 앞섶
	vec2 r = vec2(smin(coat, hips, 1.4), 1.0);
	// 목에 두른 복면 자락
	vec3 c = tilt(a, vec3(0.0, -16.0, 0.0), 0.14);
	float scarf = length(vec2(length(c.xz / vec2(3.8, 4.1)) * 4.0 - 4.0, (c.y + 15.7) * 0.62)) - 1.45;
	scarf -= 0.22 * fold((c.y + 0.35 * c.x) / 1.4);
	r = both(r, vec2(scarf, 2.0));
	// 가슴에 두른 띠와 어깨끈
	r = both(r, vec2(smax(body - 0.62, abs(a.y + 7.6) - 1.45, 0.3), 3.0));
	r = both(r, vec2(smax(smax(body - 0.52, abs(abs(a.z) - 2.9) - 0.75, 0.2), a.y + 8.0, 0.3), 3.0));
	// 앞의 탄창 주머니 셋
	for (int i = 0; i < 3; i++) {
		vec3 q = toward(a, 0.56 * float(i) - 0.40);
		vec3 k = vec3(5.75, -7.3, 0.0);
		float box = slab(q, k, vec3(1.05, 2.25, 1.35), 0.42);
		box = min(box, slab(q, k + vec3(0.14, -1.35, 0.0), vec3(1.12, 0.85, 1.45), 0.34));
		r = both(r, vec2(box, 4.0));
	}
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) {
		cloth(a, COAT, worn, pit, col, shine);
		col = mix(col, CLOTH, smoothstep(-1.4, -0.9, a.y));          // 바지 허리
	} else if (id < 2.5) cloth(a, KNIT * 0.86, worn, pit, col, shine);
	else if (id < 3.5) hard(a, RIG, 0.22, worn, pit, col, shine);
	else { cloth(a, POUCH, worn, pit, col, shine); shine = 0.22; }
}
#endif

// ── 바지. 무릎에 덧댄 천만 있고 정강이판이 없다. 두 다리가 같은 그림을 쓴다 ──
#ifdef SWARM_LEG
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(bend / 2.4, 0.0, 1.0);
	float thigh_ = limb(a, vec3(0.05, -11.2, 0.0), vec3(0.0, -0.6, 0.0), 4.00, 2.80);
	thigh_ = smin(thigh_, limb(a, vec3(-0.7, -9.6, 0.0), vec3(-0.4, -5.6, 0.0), 3.85, 3.20), 1.6);
	float shin_ = limb(b, vec3(0.0, 0.6, 0.0), vec3(-0.35, 9.2, 0.0), 2.80, 2.20);
	shin_ = smin(shin_, limb(b, vec3(-0.85, 2.4, 0.0), vec3(-0.85, 4.4, 0.0), 2.50, 2.35), 1.4);
	shin_ = smax(shin_, b.y - 7.4, 0.3);
	float inner = smoothstep(0.9, -1.8, p.x);
	float d = smin(thigh_, shin_, mix(1.8, 0.35, inner));
	float near = exp(-dot(p.xy, p.xy) / 19.0);
	d -= (0.18 + 0.44 * k) * fold(atan(p.y, -p.x) * 1.4 + 0.8 * cloudy(p * 0.4)) * inner * near;
	d -= 0.46 * drape(a, normalize(vec3(0.50, 0.82, 0.30)), 3.9, 2.0, 5.0) * smoothstep(-1.5, -4.5, a.y);
	d -= 0.50 * fold((b.y - 0.3 * b.x + 0.9 * cloudy(b * 0.4 + 2.0)) / 2.0) * smoothstep(1.6, 3.6, b.y);
	vec2 r = vec2(d, 1.0);
	// 무릎 덧댐
	vec3 q = toward(p, 0.30);
	r = both(r, vec2(smax(egg(q, vec3(0.75, 0.0, 0.0), vec3(2.75, 2.6, 2.55)), 0.9 - q.x, 0.4), 2.0));
	// 허벅지 주머니
	float box = slab(a, vec3(-0.5, -5.8, 3.50), vec3(2.0, 2.3, 0.80), 0.5);
	box = min(box, slab(a, vec3(-0.5, -7.2, 3.66), vec3(2.15, 0.95, 0.86), 0.36));
	r = both(r, vec2(box, 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) {
		cloth(p, CLOTH, worn, pit, col, shine);
		col = mix(col, DUST * vec3(0.95, 0.82, 0.78), 0.34 * smoothstep(1.6, 7.4, b.y + 2.0 * (cloudy(p * 0.7) - 0.5)));
	} else if (id < 2.5) hard(p, BLACK * 1.1, 0.24, worn, pit, col, shine);
	else { cloth(p, CLOTH * 0.84, worn, pit, col, shine); shine = 0.2; }
}
#endif

// ── 소매. 손목에서 걷어 올린 천소매다 ─────────────────────
#ifdef SWARM_SLEEVE
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(-bend / 2.5, 0.0, 1.0);
	float up = limb(a, vec3(0.0, -7.4, 0.0), vec3(0.0, -0.4, 0.0), 3.15, 2.50);
	float fore = limb(b, vec3(0.0, 0.3, 0.0), vec3(0.0, 6.2, 0.0), 2.55, 2.10);
	fore = smin(fore, limb(b, vec3(-0.15, 1.5, 0.0), vec3(-0.1, 2.9, 0.0), 2.60, 2.45), 0.8);
	float inner = smoothstep(-0.7, 1.4, p.x);
	float d = smin(up, fore, mix(1.4, 0.30, inner));
	d -= (0.14 + 0.30 * k) * fold(atan(p.y, p.x) * 1.15 + 0.6 * cloudy(p * 0.4)) * inner * exp(-dot(p.xy, p.xy) / 14.0);
	d -= 0.38 * drape(a, normalize(vec3(-0.45, 0.85, 0.25)), 3.0, 2.0, 6.0) * smoothstep(-0.8, -2.6, a.y);
	d -= 0.42 * fold((b.y + 0.4 * b.x + 0.8 * cloudy(b * 0.5 + 6.0)) / 2.2) * smoothstep(1.0, 3.0, b.y);
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(band(fore, b.y - 5.4, 0.85, 0.55), 2.0));          // 걷어 올린 단
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) cloth(p, COAT * 1.04, worn, pit, col, shine);
	else cloth(p, COAT * 0.74, worn, pit, col, shine);
}
#endif
