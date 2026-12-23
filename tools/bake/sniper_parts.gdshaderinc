// 저격수의 부품. 겨자색 판초와 깊은 두건, 외눈 조준경, 몸보다 긴 총.
// 오래 엎드려 기다린 사람의 물건이라 천은 해에 바래고 끝이 해졌으며, 총열에는 번쩍임을 막는 천을 감았다.
// 치수는 scripts/gfx/actors/SniperRig.gd 와 같다. 재질과 손과 장화는 human_parts.gdshaderinc 에 있다.

#include "res://tools/bake/human_parts.gdshaderinc"

const vec3 CLOAK = vec3(0.775, 0.552, 0.150);
const vec3 CLOAK_DEEP = vec3(0.545, 0.378, 0.110);
const vec3 PANTS = vec3(0.735, 0.582, 0.325);
const vec3 BLACK = vec3(0.225, 0.205, 0.200);
const vec3 STEEL = vec3(0.490, 0.490, 0.520);
const vec3 GRAPHITE = vec3(0.315, 0.315, 0.340);
const vec3 WRAP = vec3(0.780, 0.715, 0.545);
const vec3 EYE = vec3(1.0, 0.440, 0.260);

// 해진 끝단. 뾰족한 자락마다 길이가 다르다. 결과는 0(파인 곳)에서 1(가장 긴 자락).
float torn(float u, float seed) {
	float f = abs(fract(u) - 0.5) * 2.0;
	return (0.30 + 0.70 * hash31(vec3(floor(u), seed, 5.0))) * (1.0 - f);
}

// 왁스를 먹인 두꺼운 천. 볕을 받는 위쪽은 바래고, 땅에 끌리는 아래쪽은 젖고 흙이 묻는다. low 는 0(위)에서 1(아래).
void canvas(vec3 p, vec3 base, float low, float worn, float pit, inout vec3 col, inout float shine) {
	cloth(p, base, worn, pit, col, shine);
	float bleach = smoothstep(0.36, 0.66, cloudy(p * 0.30 + 21.0)) * (1.0 - low);
	col = mix(col, col * vec3(0.96, 1.02, 1.10) + vec3(0.075, 0.075, 0.070), bleach * 0.75);
	float damp = smoothstep(0.44, 0.70, cloudy(p * vec3(0.60, 0.20, 0.60) + 33.0));
	col *= 1.0 - (0.12 + 0.26 * low) * damp;
	col = mix(col, DUST * vec3(0.80, 0.70, 0.52), 0.52 * smoothstep(0.40, 1.05, low + 0.55 * (cloudy(p * 0.55) - 0.5)));
	// 올이 풀린 가장자리는 색이 옅다
	col = mix(col, min(col * 1.22 + 0.03, vec3(1.0)), smoothstep(0.30, 0.60, worn) * 0.6);
}

// ── 앞으로 깊게 드리운 두건과 외눈 조준경 ─────────────────
#ifdef SNIPER_HOOD
const float TURN = 0.50;
float hood_(vec3 q) {
	float d = egg(q, vec3(-0.9, -4.8, 0.0), vec3(5.0, 5.5, 4.75));
	d = smin(d, limb(q, vec3(0.2, -8.0, 0.0), vec3(5.3, -7.0, 0.0), 2.7, 1.25), 2.6);      // 이마 위로 처진 두건 앞
	d = smin(d, limb(q, vec3(-3.0, -7.0, 0.0), vec3(-6.7, -3.4, 0.0), 2.6, 1.15), 2.2);    // 뒤로 처진 두건 끝
	d = smin(d, limb(q, vec3(-0.9, -1.6, 0.0), vec3(-0.4, 1.3, 0.0), 4.0, 4.7), 1.6);
	return d;
}

// 옆에서도 두건 속이 보이도록 앞을 깊게 도려낸다. 가까운 쪽 테는 이마에서 턱까지 둥글게 돌아 내려온다.
float mouth(vec3 q) {
	return egg(q, vec3(6.3, -3.0, 0.0), vec3(5.0, 4.75, 5.3));
}

vec2 shape(vec3 p) {
	vec3 q = toward(p, TURN);
	float raw = hood_(q);
	float hole = mouth(q);
	// 챙에서 뒤통수로 당겨진 주름과 목에서 눌린 주름
	float pull = atan(q.y + 9.5, q.x - 7.5);
	float s = raw - 0.62 * fold(pull * 3.1 + 1.1 * cloudy(q * 0.28 + 2.0)) * smoothstep(3.5, -2.0, q.x) * smoothstep(0.8, 3.4, hole);
	s -= 0.46 * fold((q.y + 0.42 * q.x + 1.1 * cloudy(q * 0.45)) / 2.2) * smoothstep(-3.0, -0.6, q.y);
	float under = q.y - 1.7 + 0.10 * q.x;
	float shell = max(max(s, -(raw + 0.8)), max(-hole, under));
	shell = smin(shell, hem(raw + 0.05, max(-hole, under), 0.60), 0.35);
	vec2 r = vec2(shell * 0.82, 1.0);
	// 두건 속의 검은 복면과 코까지 감은 천
	r = both(r, vec2(egg(q, vec3(0.9, -4.3, 0.0), vec3(4.1, 4.4, 3.7)), 2.0));
	float scarf = egg(q, vec3(1.1, -1.5, 0.0), vec3(4.35, 2.9, 3.9)) - 0.26 * fold((q.y - 0.34 * q.x) / 1.25);
	r = both(r, vec2(smax(scarf, -2.3 - q.y + 0.12 * q.x, 0.4), 3.0));
	// 외눈 조준경. 얼굴보다 더 보는 쪽으로 돌려 세워 알이 둥글게 보인다.
	vec3 m = toward(p - vec3(3.05, -4.2, 2.6), 0.95);
	r = both(r, vec2(groove(drum(m, vec3(-1.8, 0.0, 0.0), vec3(1.0, 0.0, 0.0), 1.66, 0.4), m.x - 0.25, 0.20, 0.25), 4.0));
	r = both(r, vec2(drum(m, vec3(0.7, 0.0, 0.0), vec3(1.2, 0.0, 0.0), 1.18, 0.3), 5.0));
	r = both(r, vec2(band(egg(q, vec3(0.9, -4.3, 0.0), vec3(4.1, 4.4, 3.7)), q.y + 5.0, 0.50, 0.30), 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) {
		canvas(q, CLOAK, 0.0, worn, pit, col, shine);
		// 두건 속은 빛이 들지 않는다
		col *= mix(1.0, 0.12, smoothstep(-0.35, -0.75, hood_(q)));
	} else if (id < 2.5) { cloth(q, vec3(0.062, 0.054, 0.056), worn, pit, col, shine); }
	else if (id < 3.5) cloth(q, vec3(0.165, 0.128, 0.098), worn, pit, col, shine);
	else if (id < 4.5) hard(p, BLACK * 0.72, 0.42, worn * 0.7, pit, col, shine);
	else {
		vec3 m = toward(p - vec3(3.05, -4.2, 2.6), 0.95);
		float t = length(m.yz);
		col = mix(vec3(1.0, 0.70, 0.52), EYE * vec3(1.0, 0.74, 0.70), smoothstep(0.20, 1.0, t));
		shine = 0.95;
		glow = 1.0;
	}
}
#endif

// ── 몸통. 판초 밑의 겉옷과 가죽 띠 ────────────────────────
#ifdef SNIPER_TORSO
#define TURN (0.45 - bend)          // 굽힘 자리에 가슴이 돈 각도가 온다
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	vec3 b = toward(p, 0.45);
	float body = egg(a, vec3(-0.1, -8.6, 0.0), vec3(4.9, 6.0, 4.7));
	body = smin(body, limb(a, vec3(-0.1, -5.4, 0.0), vec3(-0.1, -1.2, 0.0), 4.35, 4.3), 1.6);
	float hips = egg(b, vec3(-0.1, 0.0, 0.0), vec3(4.6, 3.3, 4.6));
	float d = body - 0.42 * drape(a, normalize(vec3(0.42, 0.88, 0.2)), 2.8, 2.0, 5.0);
	d -= 0.36 * fold((a.y + 0.3 * a.x + 0.9 * cloudy(a * 0.4)) / 1.8) * smoothstep(-5.2, -3.6, a.y);
	vec2 r = vec2(smin(d, hips, 1.2), 1.0);
	if (hips < d) r.y = 2.0;
	r = both(r, vec2(smax(body - 0.55, abs(a.y + 2.5) - 1.05, 0.3), 3.0));
	r = both(r, vec2(slab(a, vec3(4.9, -2.5, 0.0), vec3(0.6, 0.95, 1.2), 0.3), 4.0));
	// 탄을 꽂은 주머니
	vec3 q = toward(a, -1.05);
	r = both(r, vec2(slab(q, vec3(5.0, -1.9, 0.0), vec3(0.95, 1.65, 1.5), 0.4), 3.0));
	r = both(r, vec2(slab(toward(a, -0.40), vec3(5.0, -1.9, 0.0), vec3(0.9, 1.6, 1.35), 0.4), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) canvas(a, CLOAK_DEEP, 0.3, worn, pit, col, shine);
	else if (id < 2.5) cloth(a, PANTS, worn, pit, col, shine);
	else if (id < 3.5) hard(a, BLACK * vec3(1.35, 1.20, 1.05), 0.30, worn, pit, col, shine);
	else metal(a, STEEL, worn, pit, col, shine);
}
#endif

// ── 등 뒤로 늘어져 땅에 닿는 판초 자락 ────────────────────
#ifdef SNIPER_CAPE
vec2 shape(vec3 p) {
	vec3 a = toward(p, 0.32);
	a.x += 0.3 + 0.18 * a.y;                                  // 아래로 갈수록 뒤로 처진다
	float turn = atan(a.z, a.x);
	float girth = 3.1 + 0.25 * clamp(a.y, -2.0, 9.0) + 0.07 * max(a.y - 9.0, 0.0);
	float d = length(a.xz / vec2(1.0, 0.86)) * 0.93 - girth;
	float down = smoothstep(-2.0, 13.0, a.y);
	d -= (0.10 + 1.25 * down) * fold(turn * 1.30 + 0.5 * cloudy(vec3(a.x, a.y * 0.4, a.z) * 0.30) + 0.02 * a.y);
	float edge = a.y - 13.2 - 4.4 * torn(turn * 1.55 + 0.35, 2.0);
	float shell = max(d, -(d + 0.75));
	shell = smax(shell, max(edge * 0.62, -2.7 - a.y), 0.35);
	return vec2(shell * 0.72, 1.0);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, 0.32);
	glow = 0.0;
	canvas(a, CLOAK * 0.98, 0.85 * smoothstep(5.0, 18.0, a.y), worn, pit, col, shine);
	vec3 q = a;
	q.x += 0.3 + 0.18 * a.y;
	vec3 way = toward(n, 0.32);
	col *= mix(1.0, 0.42, step(way.x * q.x + way.z * q.z, 0.0));      // 안감은 어둡다
}
#endif

// ── 어깨를 덮고 팔 위로 늘어진 판초 앞자락과 목에 감은 두꺼운 천 ─
#ifdef SNIPER_HEM
#define TURN (0.42 - bend)          // 굽힘 자리에 가슴이 돈 각도가 온다
float drop_(vec3 a) {
	vec3 k = vec3(a.x + 0.1, min(a.y + 9.6, 0.0), a.z);
	return egg(k, vec3(0.0), vec3(6.05, 6.3, 5.7)) - 0.105 * max(a.y + 9.6, 0.0);
}

// 뒤쪽은 엉덩이까지 내려오고, 총을 받친 팔에 들린 앞쪽은 짧다
float low_(vec3 a) {
	return mix(-2.6, -6.4, smoothstep(-5.0, 4.0, a.x));
}

vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	float turn = atan(a.z, a.x + 0.1);
	float raw = drop_(a);
	float low = smoothstep(-13.5, -2.0, a.y);
	// 어깨에서 갈라져 내려오는 굵은 주름. 폭이 제각각이고 아래로 갈수록 벌어진다.
	float wander = cloudy(a * vec3(0.22, 0.10, 0.22) + 4.0);
	float d = raw - (0.10 + 1.05 * low) * fold(turn * 1.18 + 1.5 * wander);
	d -= 0.16 * low * fold(turn * 2.7 + 2.0 * wander + 0.4);
	d -= 0.30 * drape(a, normalize(vec3(0.30, 0.92, 0.2)), 3.8, 2.6, 9.0) * (1.0 - low);
	float edge = a.y - low_(a) - 3.6 * torn(turn * 1.40 + 0.15, 7.0);
	float shell = max(d, -(d + 0.65));
	shell = smax(shell, edge * 0.60, 0.30);
	vec2 r = vec2(shell * 0.74, 1.0);
	// 덧댄 천 조각
	vec2 w = vec2((turn - 1.75) * 6.3, a.y + 8.6) * r2(0.16);
	float patch_ = max(abs(w.x) - 1.75, abs(w.y) - 1.45);
	r = both(r, vec2(smax(max(d - 0.16, -(d + 0.1)), patch_, 0.12) * 0.74, 2.0));
	// 목에 두 번 감은 천
	float way = atan(a.z, a.x);
	float roll = hoop(a, vec3(0.1, -14.2 + 0.35 * sin(way + 0.6), 0.0), vec2(3.95, 3.65), 1.30);
	roll = smin(roll, hoop(a, vec3(0.3, -15.6 - 0.30 * sin(way), 0.0), vec2(3.55, 3.35), 0.95), 0.35);
	roll -= 0.26 * fold(way * 2.1 + a.y * 0.55 + 1.4 * cloudy(a * 0.35));
	r = both(r, vec2(roll * 0.80, 3.0));
	r = both(r, vec2(limb(a, vec3(3.5, -14.0, 2.6), vec3(3.9, -9.6, 3.9), 0.95, 0.62) - 0.16 * fold(a.x * 0.9), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	float turn = atan(a.z, a.x + 0.1);
	glow = 0.0;
	float low = smoothstep(-12.0, 0.5, a.y);
	vec2 w = vec2((turn - 1.75) * 6.3, a.y + 8.6) * r2(0.16);
	float side = max(abs(w.x) - 1.75, abs(w.y) - 1.45);
	if (id < 2.5) {
		canvas(a, id < 1.5 ? CLOAK : CLOAK_DEEP * 1.12, low * 0.75, worn, pit, col, shine);
		// 조각을 꿰맨 굵은 실
		float sew = smoothstep(0.30, 0.12, abs(side + 0.05)) * step(0.5, fract((w.x + w.y) * 1.05));
		col = mix(col, WRAP * 0.95, sew * 0.85);
	} else canvas(a, vec3(0.470, 0.345, 0.185), 0.15, worn, pit, col, shine);
}
#endif

// ── 다리. 헐렁한 바지, 가죽 무릎받이, 정강이에 감은 각반 ───
#ifdef SNIPER_LEG
const float TURN = 0.40;
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(bend / 2.4, 0.0, 1.0);
	float thigh_ = limb(a, vec3(0.25, -11.2, 0.0), vec3(0.0, -0.6, 0.0), 3.15, 2.75);
	thigh_ = smin(thigh_, limb(a, vec3(-0.5, -8.4, 0.0), vec3(-0.35, -4.4, 0.0), 3.55, 3.2), 1.6);
	float shin_ = limb(b, vec3(0.0, 0.5, 0.0), vec3(-0.3, 9.2, 0.0), 2.75, 2.05);
	shin_ = smin(shin_, limb(b, vec3(-0.75, 2.0, 0.0), vec3(-0.75, 4.2, 0.0), 2.5, 2.3), 1.2);
	shin_ = smax(shin_, b.y - 7.8, 0.3);
	float inner = smoothstep(0.8, -1.6, p.x);
	float near = exp(-dot(p.xy, p.xy) / 18.0);
	float puff = 0.45 * smoothstep(3.6, 2.4, b.y) * smoothstep(-1.0, 1.8, b.y);      // 각반 위로 부푼 바지
	float d = smin(thigh_, shin_ - puff, mix(1.6, 0.30, inner));
	d -= (0.20 + 0.42 * k) * fold(atan(p.y, -p.x) * 1.3 + 0.8 * cloudy(p * 0.45)) * inner * near;
	// 무릎에서 엉덩이로 당겨지는 비스듬한 주름
	float haul = a.y * 0.62 + a.x * 0.85 + 0.35 * a.z + 2.2 * cloudy(a * 0.30 + 6.0);
	d -= 0.36 * fold(haul / 3.4) * smoothstep(-0.8, -3.2, a.y) * smoothstep(0.30, 0.62, cloudy(a * 0.24 + 17.0));
	vec2 r = vec2(smax(d, b.y - 3.9, 0.3), 1.0);
	// 비스듬히 감아올린 각반
	float wind = b.y + 0.42 * b.x + 0.10 * sin(b.z * 1.7);
	float lap = fract(wind / 1.65);
	float puttee = smax(shin_ - 0.10 - 0.34 * smoothstep(0.0, 0.14, lap) * (1.0 - 0.75 * lap), 2.9 - b.y, 0.3);
	r = both(r, vec2(puttee, 2.0));
	// 허벅지 옆 주머니
	vec3 t = toward(a, 0.30);
	float bag = slab(t, vec3(-0.2, -5.4, 3.3), vec3(1.95, 2.15, 0.75), 0.5);
	bag = min(bag, slab(t, vec3(-0.2, -7.0, 3.55), vec3(2.05, 0.75, 0.75), 0.3));
	r = both(r, vec2(bag, 1.0));
	// 가죽 무릎받이와 끈
	vec3 q = toward(p, TURN);
	float cup = egg(q, vec3(0.55, 0.1, 0.0), vec3(3.15, 3.35, 3.05));
	cup = smax(max(cup, -(cup + 0.75)), 1.15 - q.x, 0.45);
	cup = smin(cup, hem(egg(q, vec3(0.55, 0.1, 0.0), vec3(3.15, 3.35, 3.05)) + 0.2, 1.15 - q.x, 0.34), 0.25);
	r = both(r, vec2(cup, 3.0));
	r = both(r, vec2(band(limb(b, vec3(0.0, 0.5, 0.0), vec3(-0.3, 9.2, 0.0), 3.0, 2.3), b.y - 1.9 + 0.12 * b.x, 0.42, 0.30), 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) {
		cloth(p, PANTS, worn, pit * 0.6, col, shine);
		col = mix(col, DUST * vec3(1.30, 1.18, 0.95), 0.30 * smoothstep(-2.0, 3.0, b.y + 2.0 * (cloudy(p * 0.7) - 0.5)));
	} else if (id < 2.5) {
		cloth(p, vec3(0.690, 0.520, 0.260), worn, pit, col, shine);
		col = mix(col, DUST * vec3(1.15, 1.04, 0.84), 0.36 * smoothstep(3.0, 8.0, b.y + 2.0 * (cloudy(p * 0.8) - 0.5)));
	} else if (id < 3.5) {
		// 무릎 쏴를 하느라 땅에 쓸린 가죽
		hard(p, vec3(0.620, 0.425, 0.175), 0.30, worn, pit, col, shine);
		float rub = smoothstep(0.50, 0.68, cloudy(p * vec3(1.1, 2.4, 1.2) + 4.0));
		col = mix(col, DUST * vec3(1.25, 1.12, 0.90), rub * 0.5);
	} else hard(p, BLACK * 1.2, 0.28, worn, pit, col, shine);
}
#endif

// ── 장화 ──────────────────────────────────────────────────
#ifdef SNIPER_BOOT
vec2 shape(vec3 p) {
	vec2 r = boot_form(p / 1.06);
	return vec2(r.x * 1.06, r.y);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) {
		hard(p, vec3(0.500, 0.420, 0.358), 0.34, worn, pit, col, shine);
		col = mix(col, DUST * vec3(0.98, 0.90, 0.74), 0.42 * smoothstep(-0.8, 1.9, b.y + 1.6 * (cloudy(p * 0.8) - 0.5)));
	} else if (id < 2.5) {
		col = mix(vec3(0.085, 0.080, 0.080), DUST * 0.7, 0.35 * cloudy(p * 1.3));
		shine = 0.12;
	} else if (id < 3.5) hard(p, vec3(0.375, 0.312, 0.270), 0.38, worn, pit, col, shine);
	else hard(p, STEEL * 0.9, 0.5, worn, pit, col, shine);
}
#endif

// ── 소매. 아래팔에는 천을 감았다 ──────────────────────────
#ifdef SNIPER_SLEEVE
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(-bend / 2.5, 0.0, 1.0);
	float up = limb(a, vec3(0.0, -7.2, 0.0), vec3(0.0, -0.4, 0.0), 2.70, 2.30);
	float fore = limb(b, vec3(0.0, 0.3, 0.0), vec3(0.0, 6.2, 0.0), 2.35, 1.80);
	float inner = smoothstep(-0.7, 1.3, p.x);
	float puff = 0.35 * smoothstep(2.6, 1.6, b.y) * smoothstep(-0.8, 1.2, b.y);
	float d = smin(up, fore - puff, mix(1.3, 0.28, inner));
	d -= (0.16 + 0.28 * k) * fold(atan(p.y, p.x) * 1.1 + 0.6 * cloudy(p * 0.5)) * inner * exp(-dot(p.xy, p.xy) / 13.0);
	d -= 0.38 * drape(a, normalize(vec3(-0.45, 0.85, 0.25)), 2.6, 2.0, 2.0) * smoothstep(-0.6, -2.4, a.y);
	vec2 r = vec2(smax(d, b.y - 2.7, 0.25), 1.0);
	float wind = b.y - 0.40 * b.x + 0.12 * sin(b.z * 1.9);
	float lap = fract(wind / 1.35);
	r = both(r, vec2(smax(fore - 0.05 - 0.30 * smoothstep(0.0, 0.14, lap) * (1.0 - 0.75 * lap), 1.9 - b.y, 0.25), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) canvas(p, CLOAK_DEEP * 1.10, 0.1, worn, pit, col, shine);
	else {
		cloth(p, WRAP * 0.82, worn, pit, col, shine);
		col = mix(col, col * vec3(0.66, 0.58, 0.48), 0.55 * smoothstep(0.45, 0.70, cloudy(p * 0.7 + 8.0)));
	}
}
#endif

// ── 장갑 낀 손 ────────────────────────────────────────────
#ifdef SNIPER_HAND
vec2 shape(vec3 p) {
	return hand_form(p, opt.x);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, BLACK * vec3(1.45, 1.36, 1.28), 0.28, worn, pit, col, shine);
	else hard(p, CLOAK_DEEP * 0.85, 0.30, worn, pit, col, shine);
}
#endif

// ── 총. 손잡이가 원점이고 총구가 (30.5, -2)다 ─────────────
#ifdef SNIPER_GUN
vec2 shape(vec3 p) {
	// 몸체와 노리쇠
	float body = slab(p, vec3(2.8, -2.05, 0.0), vec3(4.9, 1.70, 1.25), 0.45);
	body = smax(body, dot(p - vec3(-1.6, -0.6, 0.0), normalize(vec3(-0.55, 0.84, 0.0))), 0.3);
	body = max(body, -slab(p, vec3(3.0, -2.6, 1.35), vec3(1.7, 0.50, 0.35), 0.12));
	body = groove(body, p.x - 5.7, 0.18, 0.22);
	vec2 r = vec2(body, 1.0);
	r = both(r, vec2(limb(p, vec3(0.6, -2.3, 1.0), vec3(-0.5, -0.7, 2.3), 0.34, 0.30), 4.0));
	r = both(r, vec2(ball(p, vec3(-0.55, -0.6, 2.4), 0.62), 4.0));
	// 속이 빈 개머리와 볼을 대는 덧판
	float butt = slab(p, vec3(-6.0, -2.35, 0.0), vec3(4.2, 0.72, 0.95), 0.4);
	butt = smin(butt, limb(p, vec3(-1.6, -0.6, 0.0), vec3(-9.2, 1.7, 0.0), 0.72, 0.68), 0.5);
	butt = smin(butt, slab(tilt(p, vec3(-9.8, -0.4, 0.0), 0.06), vec3(-9.7, -0.35, 0.0), vec3(0.75, 2.75, 1.05), 0.45), 0.5);
	r = both(r, vec2(butt, 2.0));
	r = both(r, vec2(slab(p, vec3(-6.2, -3.35, 0.0), vec3(2.5, 0.55, 1.05), 0.4), 3.0));
	r = both(r, vec2(slab(p, vec3(-10.6, -0.35, 0.0), vec3(0.45, 2.9, 1.15), 0.3), 2.0));
	r = both(r, vec2(limb(p, vec3(-0.6, -0.3, 0.0), vec3(-1.5, 3.0, 0.0), 1.05, 0.92), 2.0));
	float ring_ = abs(slab(p, vec3(1.3, 0.35, 0.0), vec3(1.25, 0.85, 0.3), 0.5)) - 0.18;
	r = both(r, vec2(max(ring_, abs(p.z) - 0.36), 2.0));
	r = both(r, vec2(slab(tilt(p, vec3(4.0, 1.2, 0.0), -0.08), vec3(4.1, 1.2, 0.0), vec3(1.25, 2.2, 0.85), 0.35), 2.0));
	// 총열과 총열을 감은 천. 천은 비스듬히 겹쳐 감고 끝을 묶어 늘어뜨렸다.
	r = both(r, vec2(drum(p, vec3(7.0, -2.05, 0.0), vec3(27.2, -2.05, 0.0), 0.86, 0.2), 4.0));
	float round_ = length(p.yz + vec2(2.05, 0.0));
	float wind = p.x + 0.42 * (p.y + 2.05) + 0.20 * p.z;
	float lap = round_ - 1.42 - 0.36 * fract(wind / 1.85) - 0.12 * cloudy(p * 0.9);
	lap = smax(lap, abs(p.x - 11.7) - 4.75, 0.35);
	r = both(r, vec2(lap * 0.85, 5.0));
	r = both(r, vec2(limb(p, vec3(15.6, -0.9, 1.0), vec3(14.6, 1.7, 1.4), 0.48, 0.26), 5.0));
	r = both(r, vec2(limb(p, vec3(15.9, -0.9, 0.7), vec3(16.5, 1.2, 1.1), 0.42, 0.22), 5.0));
	// 옆으로 가스를 뿜는 총구 막이
	float brake = drum(p, vec3(26.4, -2.05, 0.0), vec3(30.5, -2.05, 0.0), 1.50, 0.35);
	for (int i = 0; i < 2; i++) {
		brake = max(brake, -slab(p, vec3(27.75 + 1.45 * float(i), -2.05, 1.0), vec3(0.42, 0.95, 1.2), 0.15));
	}
	r = both(r, vec2(brake, 4.0));
	// 조준경과 받침 고리
	float tube = drum(p, vec3(-0.6, -5.7, 0.0), vec3(8.4, -5.7, 0.0), 1.02, 0.2);
	tube = smin(tube, drum(p, vec3(-1.3, -5.7, 0.0), vec3(0.5, -5.7, 0.0), 1.42, 0.3), 0.5);
	tube = smin(tube, drum(p, vec3(7.6, -5.7, 0.0), vec3(10.7, -5.7, 0.0), 1.95, 0.35), 0.9);
	tube = groove(tube, p.x - 9.6, 0.16, 0.18);
	r = both(r, vec2(tube, 6.0));
	r = both(r, vec2(drum(p, vec3(3.6, -6.4, 0.0), vec3(3.6, -7.7, 0.0), 0.78, 0.2), 4.0));
	r = both(r, vec2(drum(p, vec3(3.6, -5.7, 0.8), vec3(3.6, -5.7, 1.75), 0.72, 0.2), 4.0));
	for (int i = 0; i < 2; i++) {
		float x = 1.7 + 4.1 * float(i);
		r = both(r, vec2(drum(p, vec3(x - 0.5, -5.7, 0.0), vec3(x + 0.5, -5.7, 0.0), 1.32, 0.15), 2.0));
		r = both(r, vec2(slab(p, vec3(x, -4.2, 0.0), vec3(0.5, 0.75, 0.7), 0.12), 2.0));
	}
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, STEEL * 0.98, 0.46, worn, pit, col, shine);
	else if (id < 2.5) hard(p, GRAPHITE * 0.92, 0.32, worn, pit, col, shine);
	else if (id < 3.5) hard(p, vec3(0.40, 0.29, 0.185), 0.34, worn, pit, col, shine);
	else if (id < 4.5) { metal(p, STEEL * 1.05, worn * 0.8, pit, col, shine); shine = 0.63; }
	else if (id < 5.5) {
		cloth(p, WRAP, worn, pit, col, shine);
		float wind = p.x + 0.42 * (p.y + 2.05) + 0.20 * p.z;
		col *= mix(0.62, 1.0, smoothstep(0.0, 0.22, fract(wind / 1.85)));
		col = mix(col, col * vec3(0.66, 0.60, 0.50), 0.5 * smoothstep(0.48, 0.72, cloudy(p * 0.6 + 13.0)));
	} else hard(p, GRAPHITE, 0.42, worn, pit, col, shine);
}
#endif
