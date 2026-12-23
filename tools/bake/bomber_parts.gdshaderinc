// 자폭병의 부품. 고무를 입힌 회보라 방진복, 외눈 방독면, 등에 진 붉은 폭약 통 둘.
// 붉은 통이 이 사람의 정체이므로 옷은 무광으로 가라앉히고 통에만 색을 쓴다. 틈마다 검은 테이프를 감아 막았다.
// 치수는 scripts/gfx/actors/BomberRig.gd 와 같다. 재질과 손과 장화는 human_parts.gdshaderinc 에 있다.

#include "res://tools/bake/human_parts.gdshaderinc"

const vec3 SUIT = vec3(0.502, 0.450, 0.560);
const vec3 SUIT_DEEP = vec3(0.325, 0.288, 0.372);
const vec3 BLACK = vec3(0.190, 0.175, 0.215);
const vec3 STEEL = vec3(0.560, 0.550, 0.600);
const vec3 CHARGE = vec3(0.900, 0.195, 0.140);
const vec3 HAZARD = vec3(0.930, 0.700, 0.170);
const vec3 EYE = vec3(1.0, 0.360, 0.260);

// 빳빳한 방진복의 구김. 천이 당겨져 선 마루는 좁고 그 사이는 넓게 꺼진다. u 가 1 늘 때마다 마루가 하나다.
float crease(float u) {
	return pow(1.0 - abs(sin(u * 3.14159)), 1.7);
}

// 한쪽으로 길게 뻗다가 끊기는 구김. dir 로 가로지르고 gap 이 간격이다.
float crumple(vec3 p, vec3 dir, float gap, float bent, float seed) {
	float w = (cloudy(p * 0.20 + seed) - 0.5) * bent;
	float on = smoothstep(0.34, 0.60, cloudy(p * 0.21 + seed * 1.7 + 11.0));
	return crease(dot(p, dir) / gap + w) * on;
}

// 고무를 입힌 천. 접힌 자리는 어둡고, 닿아서 쓸린 마루는 희끗하다. low 는 0(위)에서 1(아래)로 갈수록 흙먼지가 낀다.
void rubber(vec3 p, vec3 base, float low, float worn, float pit, inout vec3 col, inout float shine) {
	cloth(p, base, worn, pit, col, shine);
	float scuff = smoothstep(0.52, 0.74, cloudy(p * vec3(0.9, 0.5, 0.9) + 14.0));
	col = mix(col, col * 1.12 + 0.045, scuff * 0.55);
	float spill = smoothstep(0.56, 0.72, cloudy(p * vec3(0.62, 0.24, 0.62) + 51.0));
	col *= 1.0 - 0.22 * spill;
	col = mix(col, DUST * vec3(1.12, 1.05, 0.98), 0.42 * smoothstep(0.35, 1.0, low + 0.5 * (cloudy(p * 0.7) - 0.5)));
	shine = 0.22 - 0.10 * scuff;
}

void tape(vec3 p, float along, float worn, float pit, inout vec3 col, inout float shine) {
	hard(p, BLACK * 1.45, 0.36, worn * 0.6, pit, col, shine);
	col *= mix(0.72, 1.0, smoothstep(0.0, 0.18, fract(along / 1.1)));
}

// ── 두건과 한 몸인 방독면 ─────────────────────────────────
#ifdef BOMBER_HEAD
const float TURN = 0.48;
const vec3 LENS = vec3(3.55, -4.55, 3.1);
vec2 shape(vec3 p) {
	vec3 q = toward(p, TURN);
	float raw = egg(q, vec3(-0.35, -4.3, 0.0), vec3(5.05, 5.2, 4.85));
	raw = smin(raw, limb(q, vec3(-0.6, -1.4, 0.0), vec3(-0.5, 1.4, 0.0), 4.0, 4.5), 1.8);
	// 정수리를 지나는 이음선과 목덜미의 눌린 주름
	float s = raw - 0.40 * crease((q.y + 0.30 * q.x + 1.2 * cloudy(q * 0.45)) / 1.9) * smoothstep(-2.6, -0.4, q.y);
	s -= 0.42 * crumple(q, normalize(vec3(0.75, 0.62, 0.2)), 3.4, 2.4, 6.0) * smoothstep(1.5, -1.5, q.x);
	s = groove(s, abs(q.z) - 0.75, 0.20, 0.20 * step(q.y, -4.0));
	s = smax(s, q.y - 1.5 + 0.10 * q.x, 0.3);
	vec2 r = vec2(s * 0.85, 1.0);
	// 얼굴을 덮은 검은 고무와 둘레의 테
	float face = egg(q, vec3(2.5, -3.5, 0.0), vec3(3.65, 4.35, 3.95));
	face = smax(face, 1.7 - q.x - 0.10 * abs(q.z), 0.5);
	r = both(r, vec2(face, 2.0));
	r = both(r, vec2(smax(hem(raw - 0.15, q.x - 1.75 + 0.03 * q.z * q.z, 0.52), q.y - 0.7, 0.3) * 0.85, 2.0));
	// 뒤통수로 넘어간 끈
	r = both(r, vec2(band(s, q.y + 5.0 - 0.22 * q.x, 0.42, 0.24), 3.0));
	r = both(r, vec2(band(s, q.y + 1.9 + 0.30 * q.x, 0.38, 0.24), 3.0));
	// 커다란 외눈
	vec3 m = toward(p - LENS, 0.80);
	r = both(r, vec2(groove(drum(m, vec3(-1.6, 0.0, 0.0), vec3(0.95, 0.0, 0.0), 2.35, 0.40), m.x - 0.15, 0.22, 0.24), 4.0));
	r = both(r, vec2(max(egg(m, vec3(0.70, 0.0, 0.0), vec3(0.85, 1.62, 1.62)), 0.4 - m.x), 5.0));
	// 앞으로 비스듬히 튀어나온 정화통
	vec3 f = tilt(toward(p, 0.34), vec3(4.2, -0.9, 0.6), 0.16);
	float can = drum(f, vec3(4.0, -0.9, 0.6), vec3(8.5, -0.9, 0.6), 1.95, 0.35);
	can = groove(can, abs(fract((f.x - 4.6) / 0.95) - 0.5) - 0.06, 0.22, 0.22 * smoothstep(5.0, 5.3, f.x) * smoothstep(8.1, 7.8, f.x));
	r = both(r, vec2(can, 4.0));
	r = both(r, vec2(drum(f, vec3(3.0, -0.9, 0.6), vec3(4.4, -0.9, 0.6), 1.55, 0.3), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) rubber(q, SUIT * 1.14, 0.0, worn, pit, col, shine);
	else if (id < 2.5) hard(q, BLACK * 0.80, 0.34, worn, pit, col, shine);
	else if (id < 3.5) hard(q, BLACK * 1.15, 0.28, worn, pit, col, shine);
	else if (id < 4.5) painted(p, vec3(0.400, 0.385, 0.435), 0.0, 0.18, worn, pit, col, shine);
	else {
		vec3 m = toward(p - LENS, 0.80);
		float t = length(m.yz);
		col = mix(vec3(1.0, 0.70, 0.54), EYE * vec3(1.0, 0.70, 0.70), smoothstep(0.25, 1.35, t));
		shine = 0.95;
		glow = 1.0;
	}
}
#endif

// ── 몸통. 헐렁한 방진복과 등짐을 멘 띠 ────────────────────
#ifdef BOMBER_TORSO
const float TURN = 0.42;
vec2 shape(vec3 p) {
	vec3 a = toward(vec3(r2(bend * 0.5) * p.xy, p.z), TURN);
	vec3 b = toward(vec3(r2(-bend * 0.5) * p.xy, p.z), TURN);
	float body = egg(a, vec3(0.1, -7.0, 0.0), vec3(4.9, 5.1, 4.8));
	body = smin(body, limb(a, vec3(0.0, -4.6, 0.0), vec3(-0.1, -1.0, 0.0), 4.35, 4.1), 1.8);
	float hips = egg(b, vec3(-0.1, 0.0, 0.0), vec3(4.4, 3.3, 4.5));
	float d = body - 0.55 * crumple(a, normalize(vec3(-0.62, 0.74, 0.25)), 3.3, 2.0, 5.0);
	d -= 0.42 * crease((a.y - 0.35 * a.x + 1.3 * cloudy(a * 0.4)) / 2.2) * smoothstep(-5.8, -4.2, a.y);
	hips -= 0.36 * crumple(b, normalize(vec3(0.75, 0.55, 0.3)), 2.7, 1.8, 8.0);
	vec2 r = vec2(smin(d, hips, 1.0), 1.0);
	// 등짐 끈. 어깨를 넘어 가슴에서 비스듬히 모인다.
	float way = dot(a - vec3(2.0, -7.0, 2.0), normalize(vec3(0.62, 0.52, -0.58)));
	r = both(r, vec2(smax(band(body - 0.25, way, 0.95, 0.50), a.y + 2.2, 0.2), 2.0));
	r = both(r, vec2(slab(toward(a, -0.62), vec3(4.95, -6.1, 0.2), vec3(0.45, 0.80, 1.25), 0.2), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) rubber(a, SUIT, 0.0, worn, pit, col, shine);
	else if (id < 2.5) hard(a, BLACK * 0.90, 0.26, worn, pit, col, shine);
	else metal(a, STEEL, worn, pit, col, shine);
}
#endif

// ── 허리띠와 연장 주머니. 허벅지 위에 얹힌다 ──────────────
#ifdef BOMBER_BELT
const float TURN = 0.42;
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	float round_ = length(a.xz / vec2(1.0, 1.02)) - 4.95;
	vec2 r = vec2(smax(max(round_, -(round_ + 0.9)), abs(a.y + 1.2 + 0.05 * a.x) - 1.05, 0.25), 1.0);
	r = both(r, vec2(slab(a, vec3(5.2, -1.4, 0.0), vec3(0.55, 1.05, 1.25), 0.3), 2.0));
	// 뒤쪽의 큰 주머니와 앞쪽의 펜치 집
	vec3 q = toward(a, -1.62);
	r = both(r, vec2(slab(q, vec3(5.7, 0.6, 0.0), vec3(1.15, 2.05, 1.95), 0.5), 3.0));
	r = both(r, vec2(slab(q, vec3(5.9, -0.7, 0.0), vec3(1.2, 0.85, 2.05), 0.35), 3.0));
	r = both(r, vec2(slab(q, vec3(7.0, 0.1, 0.0), vec3(0.25, 0.38, 0.45), 0.12), 2.0));
	vec3 t = toward(a, -0.72);
	r = both(r, vec2(slab(tilt(t, vec3(5.4, 0.0, 0.0), 0.0), vec3(5.45, 0.4, 0.0), vec3(0.8, 1.6, 1.0), 0.4), 1.0));
	r = both(r, vec2(limb(t, vec3(5.7, -1.0, -0.45), vec3(5.8, -2.9, -0.75), 0.34, 0.30), 4.0));
	r = both(r, vec2(limb(t, vec3(5.7, -1.0, 0.45), vec3(5.8, -2.9, 0.75), 0.34, 0.30), 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) hard(a, BLACK * 0.95, 0.28, worn, pit, col, shine);
	else if (id < 2.5) metal(a, STEEL, worn, pit, col, shine);
	else if (id < 3.5) cloth(a, SUIT_DEEP * 1.05, worn, pit, col, shine);
	else hard(a, CHARGE * 0.9, 0.34, worn, pit, col, shine);
}
#endif

// ── 등에 진 폭약 통 둘. 뒤엣것이 머리보다 높다 ────────────
#ifdef BOMBER_PACK
const vec3 A = vec3(-8.8, -20.4, 1.6);           // 가까운 통의 위쪽 가운데
const vec3 B = vec3(-4.1, -17.8, -2.4);          // 먼 통

float tank(vec3 p, vec3 top) {
	float d = drum(p, vec3(top.x, top.y, top.z), vec3(top.x, 1.6, top.z), 3.72, 1.5);
	// 눌린 용접선과 들고 다니다 찌그러진 자리
	d = groove(d, p.y - top.y - 2.6, 0.30, 0.22);
	d = groove(d, p.y + 1.2, 0.30, 0.22);
	d += 0.55 * smoothstep(2.4, 0.0, length((p - vec3(top.x - 2.2, top.y + 7.4, top.z + 3.0)) * vec3(1.0, 0.7, 1.0)));
	return d;
}

vec2 shape(vec3 p) {
	vec2 r = vec2(tank(p, A), 1.0);
	r = both(r, vec2(tank(p, B), 1.0));
	// 검은 뚜껑과 심지 받침
	r = both(r, vec2(groove(drum(p, A + vec3(0.0, -2.5, 0.0), A + vec3(0.0, 0.5, 0.0), 2.75, 0.5), p.y - A.y + 1.0, 0.20, 0.20), 2.0));
	r = both(r, vec2(groove(drum(p, B + vec3(0.0, -2.4, 0.0), B + vec3(0.0, 0.5, 0.0), 2.65, 0.5), p.y - B.y + 1.0, 0.20, 0.20), 2.0));
	r = both(r, vec2(drum(p, A + vec3(-0.4, -3.6, 0.0), A + vec3(-0.4, -2.2, 0.0), 1.45, 0.25), 3.0));
	// 두 통을 묶은 쇠띠와 조임쇠
	float both_ = min(drum(p, A, vec3(A.x, 1.6, A.z), 3.72, 1.5), drum(p, B, vec3(B.x, 1.6, B.z), 3.72, 1.5));
	r = both(r, vec2(smax(both_ - 0.42, abs(p.y + 13.4) - 0.80, 0.15), 3.0));
	r = both(r, vec2(slab(p, vec3(-7.6, -13.4, 5.55), vec3(1.0, 1.15, 0.45), 0.2), 3.0));
	r = both(r, vec2(smax(both_ - 0.42, abs(p.y + 2.6) - 0.70, 0.15), 3.0));
	// 등판과 이어진 관
	r = both(r, vec2(limb(p, vec3(-1.4, -15.0, 1.0), vec3(-1.4, 0.0, 1.0), 0.8, 0.8), 3.0));
	// 뚜껑 사이를 잇는 도화선 두 가닥. 느슨하게 솟았다가 먼 통의 뚜껑으로 들어간다.
	vec3 c = vec3(-4.7, -21.2, 1.2);
	vec3 w = p - c;
	float loop_ = length(vec2(length(w.xy * vec2(1.0, 0.92)) - 2.35, w.z + 0.35 * w.x)) - 0.40;
	r = both(r, vec2(smax(loop_, w.y - 0.7 - 0.55 * w.x, 0.2) * 0.85, 4.0));
	w.x += 0.5;
	loop_ = length(vec2(length(w.xy * vec2(0.86, 1.18)) - 2.20, w.z + 0.35 * w.x - 0.9)) - 0.34;
	r = both(r, vec2(smax(loop_, w.y - 0.7 - 0.55 * w.x, 0.2) * 0.80, 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) {
		vec3 base = CHARGE;
		// 가까운 통인지 먼 통인지에 따라 둘레를 잰다
		vec3 at = length((p - A).xz) < length((p - B).xz) ? A : B;
		float turn = atan(p.z - at.z, p.x - at.x) * 3.72;
		// 위험을 알리는 노랑과 검정 빗금 띠
		float in_ = smoothstep(0.14, -0.14, abs(p.y + 7.0) - 2.25);
		float stripe = smoothstep(-0.10, 0.10, abs(fract((turn + p.y * 0.95) / 3.5) - 0.5) - 0.25);
		base = mix(base, mix(HAZARD, vec3(0.105, 0.095, 0.110), stripe), in_);
		painted(p, base, -0.15, 0.24, worn, pit, col, shine);
		// 바닥에 끌린 아랫부분은 때가 짙다
		col *= 1.0 - 0.34 * smoothstep(-3.5, 1.6, p.y + 2.0 * (cloudy(p * 0.7) - 0.5));
	} else if (id < 2.5) hard(p, BLACK * 1.10, 0.34, worn, pit, col, shine);
	else if (id < 3.5) painted(p, vec3(0.340, 0.325, 0.370), 0.3, 0.22, worn, pit, col, shine);
	else hard(p, HAZARD * vec3(1.0, 0.92, 0.80), 0.34, worn * 0.5, pit, col, shine);
}
#endif

// ── 다리. 헐렁한 방진복 바지, 검은 무릎받이, 발목에 감은 테이프 ─
#ifdef BOMBER_LEG
const float TURN = 0.40;
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(bend / 2.4, 0.0, 1.0);
	float thigh_ = limb(a, vec3(0.1, -9.2, 0.0), vec3(0.0, -0.4, 0.0), 3.15, 2.60);
	thigh_ = smin(thigh_, limb(a, vec3(-0.35, -7.0, 0.0), vec3(-0.3, -3.4, 0.0), 3.25, 2.95), 1.4);
	float shin_ = limb(b, vec3(0.0, 0.4, 0.0), vec3(-0.25, 7.0, 0.0), 2.60, 2.05);
	shin_ = smin(shin_, limb(b, vec3(-0.6, 1.4, 0.0), vec3(-0.5, 3.0, 0.0), 2.55, 2.40), 1.0);
	shin_ = smax(shin_, b.y - 6.2, 0.3);
	float inner = smoothstep(0.8, -1.6, p.x);
	float near = exp(-dot(p.xy, p.xy) / 16.0);
	float d = smin(thigh_, shin_, mix(1.6, 0.30, inner));
	d -= (0.24 + 0.46 * k) * crease(atan(p.y, -p.x) * 1.2 + 0.9 * cloudy(p * 0.45)) * inner * near;
	// 무릎과 샅에서 당겨진 긴 구김
	d -= 0.50 * crumple(a, normalize(vec3(0.72, 0.62, 0.30)), 3.0, 2.2, 3.0) * smoothstep(-0.6, -2.4, a.y);
	// 테이프 위로 처진 바짓단
	d -= 0.38 * crease((b.y + 0.35 * b.x + 0.8 * cloudy(b * 0.5)) / 1.7) * smoothstep(0.8, 1.8, b.y);
	vec2 r = vec2(smax(d, b.y - 4.0, 0.3), 1.0);
	r = both(r, vec2(smax(shin_ + 0.10, 3.5 - b.y, 0.25), 2.0));
	vec3 q = toward(p, TURN);
	float cup = egg(q, vec3(0.45, 0.1, 0.0), vec3(3.05, 3.0, 3.05));
	cup = smax(max(cup, -(cup + 0.7)), 1.20 - q.x, 0.40);
	cup = groove(cup, abs(q.y) - 1.25, 0.24, 0.26);
	r = both(r, vec2(cup, 3.0));
	r = both(r, vec2(band(limb(b, vec3(0.0, 0.4, 0.0), vec3(-0.25, 7.0, 0.0), 2.80, 2.25), b.y - 0.7, 0.40, 0.26), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) rubber(p, SUIT * 1.18, 0.45 * smoothstep(-3.0, 4.5, b.y), worn, pit * 0.6, col, shine);
	else if (id < 2.5) tape(p, b.y + 0.2 * b.x, worn, pit, col, shine);
	else {
		hard(p, BLACK * 1.70, 0.28, worn, pit, col, shine);
		float rub = smoothstep(0.50, 0.68, cloudy(p * vec3(1.1, 2.2, 1.2) + 4.0));
		col = mix(col, DUST * vec3(1.05, 1.00, 0.98), rub * 0.45);
	}
}
#endif

// ── 고무장화 ──────────────────────────────────────────────
#ifdef BOMBER_BOOT
vec2 shape(vec3 p) {
	vec2 r = boot_form(p / 0.98);
	return vec2(r.x * 0.98, r.y);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) {
		hard(p, vec3(0.355, 0.322, 0.402), 0.34, worn, pit, col, shine);
		col = mix(col, DUST * vec3(1.10, 1.02, 0.96), 0.44 * smoothstep(-0.8, 1.9, b.y + 1.6 * (cloudy(p * 0.8) - 0.5)));
	} else if (id < 2.5) {
		col = mix(vec3(0.085, 0.080, 0.090), DUST * 0.7, 0.35 * cloudy(p * 1.3));
		shine = 0.12;
	} else if (id < 3.5) hard(p, vec3(0.262, 0.238, 0.300), 0.38, worn, pit, col, shine);
	else hard(p, STEEL * 0.9, 0.5, worn, pit, col, shine);
}
#endif

// ── 소매 ──────────────────────────────────────────────────
#ifdef BOMBER_SLEEVE
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(-bend / 2.5, 0.0, 1.0);
	float up = limb(a, vec3(0.0, -6.0, 0.0), vec3(0.0, -0.4, 0.0), 2.60, 2.20);
	float fore = limb(b, vec3(0.0, 0.3, 0.0), vec3(0.0, 5.0, 0.0), 2.20, 1.80);
	float inner = smoothstep(-0.7, 1.3, p.x);
	float d = smin(up, fore, mix(1.3, 0.28, inner));
	d -= (0.20 + 0.38 * k) * crease(atan(p.y, p.x) * 1.1 + 0.7 * cloudy(p * 0.5)) * inner * exp(-dot(p.xy, p.xy) / 12.0);
	d -= 0.46 * crumple(a, normalize(vec3(-0.70, 0.64, 0.25)), 2.7, 1.8, 2.0) * smoothstep(-0.4, -1.6, a.y);
	d -= 0.30 * crease((b.y - 0.45 * b.x + 0.7 * cloudy(b * 0.6)) / 1.6) * smoothstep(0.6, 1.6, b.y);
	vec2 r = vec2(smax(d, b.y - 3.4, 0.25), 1.0);
	r = both(r, vec2(smax(fore + 0.06, 3.0 - b.y, 0.2), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) rubber(p, SUIT * 1.10, 0.0, worn, pit, col, shine);
	else tape(p, b.y + 0.2 * b.x, worn, pit, col, shine);
}
#endif

// ── 고무장갑. opt.x 0 은 기폭기를 쥔 손, 3 은 빈손 ────────
#ifdef BOMBER_HAND
vec2 shape(vec3 p) {
	if (opt.x > 2.5) return hand_form(p, 3.0);
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float tube = limb(a, vec3(0.0, -3.0, 0.0), vec3(0.0, -0.2, 0.0), 2.05, 1.60);
	float cuff = smin(smax(tube, -2.7 - a.y, 0.25), hem(tube, a.y + 2.5, 0.40), 0.25);
	// 세로로 쥔 주먹. 엄지는 위로 넘어가 단추에 얹혀 있다.
	float palm = slab(b, vec3(-0.35, 0.9, 0.55), vec3(1.30, 1.85, 0.95), 0.65);
	palm = smin(palm, ball(b, vec3(-0.3, -0.1, 0.4), 1.40), 0.8);
	for (int i = 0; i < 4; i++) {
		float y = -0.45 + 0.88 * float(i);
		palm = smin(palm, finger(b, vec3(0.45, y, 1.45), vec3(1.75 - 0.10 * float(i), y + 0.05, 1.05), vec3(1.70 - 0.10 * float(i), y + 0.10, -0.4), 0.54), 0.14);
	}
	palm = smin(palm, finger(b, vec3(-0.4, -0.6, 1.3), vec3(-0.1, -2.0, 1.15), vec3(0.45, -2.75, 0.55), 0.55), 0.2);
	return vec2(smin(cuff, palm, 0.7), 1.0);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, BLACK * 1.50, 0.32, worn, pit, col, shine);
	else hard(p, BLACK, 0.32, worn, pit, col, shine);
}
#endif

// ── 손에 쥔 기폭기. 꼭대기의 단추 빛은 게임에서 얹는다 ─────
#ifdef BOMBER_SWITCH
vec2 shape(vec3 p) {
	float d = slab(p, vec3(0.1, -0.4, 0.0), vec3(1.05, 3.1, 0.95), 0.45);
	d = groove(d, abs(fract(p.y / 0.95) - 0.5) - 0.06, 0.18, 0.16 * smoothstep(-1.4, -0.8, p.y));
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(slab(p, vec3(0.1, -2.9, 0.0), vec3(1.35, 0.55, 1.20), 0.25), 2.0));
	r = both(r, vec2(drum(p, vec3(0.0, -3.9, 0.0), vec3(0.0, -3.0, 0.0), 0.95, 0.2), 2.0));
	// 위로 솟은 짧은 안테나
	r = both(r, vec2(limb(p, vec3(-0.85, -3.0, -0.4), vec3(-1.5, -6.2, -0.4), 0.26, 0.20), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, BLACK * 1.05, 0.34, worn, pit, col, shine);
	else metal(p, STEEL * 0.8, worn, pit, col, shine);
}
#endif
