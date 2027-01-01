// 유탄병의 부품. 솜을 두껍게 넣은 청록 방폭복, 배를 덮은 바랜 판, 턱까지 오는 깃, 둥근 통 투구와 가죽 가방.
// 몸 전체가 둥글게 읽혀야 하므로 모양은 크게 부풀리고, 솜을 누빈 이음선과 판의 겹침으로만 나눈다. 주황 빛은 눈과 유탄에만 쓴다.
// 치수는 scripts/gfx/actors/GrenadierRig.gd 와 같다. 재질과 손과 장화는 human_parts.gdshaderinc 에 있다.

#include "res://tools/bake/human_parts.gdshaderinc"

const vec3 SUIT = vec3(0.255, 0.405, 0.362);
const vec3 SUIT_DEEP = vec3(0.148, 0.242, 0.220);
const vec3 PLATE = vec3(0.640, 0.620, 0.525);
const vec3 BLACK = vec3(0.160, 0.172, 0.176);
const vec3 LEATHER = vec3(0.345, 0.252, 0.182);
const vec3 BRASS = vec3(0.620, 0.515, 0.330);
const vec3 STEEL = vec3(0.560, 0.590, 0.650);
const vec3 AMBER = vec3(1.0, 0.600, 0.220);

// 솜을 넣고 누빈 자리. u 가 정수일 때 이음선이고 그 사이가 부푼다.
float padded(float u) {
	return pow(abs(sin(u * 3.14159)), 0.42);
}

// 두꺼운 방폭 천. 이음선에 때가 앉고 배와 무릎처럼 쓸리는 곳은 희끗하다.
void baize(vec3 p, vec3 base, float low, float worn, float pit, inout vec3 col, inout float shine) {
	cloth(p, base, worn, pit, col, shine);
	float rub = smoothstep(0.50, 0.74, cloudy(p * vec3(0.55, 0.42, 0.55) + 24.0));
	col = mix(col, col * 1.08 + vec3(0.040, 0.038, 0.030), rub * 0.6);
	float grease = smoothstep(0.56, 0.74, cloudy(p * vec3(0.45, 0.22, 0.45) + 61.0));
	col *= 1.0 - 0.24 * grease;
	col = mix(col, DUST * vec3(1.05, 1.02, 0.88), 0.42 * smoothstep(0.35, 1.0, low + 0.5 * (cloudy(p * 0.6) - 0.5)));
}

void leather(vec3 p, vec3 base, float worn, float pit, inout vec3 col, inout float shine) {
	hard(p, base, 0.30, worn, pit, col, shine);
	float crack = smoothstep(0.52, 0.72, cloudy(p * vec3(1.3, 0.7, 1.3) + 8.0));
	col = mix(col, col * vec3(1.28, 1.20, 1.10) + 0.02, crack * 0.45);
}

// ── 통 투구와 두꺼운 앞창 ─────────────────────────────────
#ifdef GRENADIER_HELMET
const float TURN = 0.45;
float dome(vec3 q) {
	float d = egg(q, vec3(0.0, -6.3, 0.0), vec3(7.5, 6.9, 6.9));
	return smin(d, limb(q, vec3(-0.4, -3.6, 0.0), vec3(-0.2, -0.6, 0.0), 6.5, 6.7), 2.0);
}

float pane(vec3 q) {
	return egg(q, vec3(1.0, -5.6, 0.0), vec3(7.15, 6.1, 6.6));
}

// 앞창의 윤곽. 음수면 유리 자리다.
float window(vec3 q) {
	vec2 k = vec2(abs(q.z) - 5.6, abs(q.y + 5.5) - 3.55 + 0.035 * q.z * q.z);
	return smax(smax(k.x, k.y, 2.2), 0.6 - q.x, 0.4);
}

vec2 shape(vec3 p) {
	vec3 q = toward(p, TURN);
	float raw = dome(q);
	float s = smax(raw, q.y - 0.3, 0.5);
	s = groove(s, q.y + 1.6 + 0.05 * q.x, 0.30, 0.26);
	vec2 r = vec2(s, 1.0);
	// 이마에서 뒤통수로 나란히 넘어가는 보강대 두 줄. 가까운 줄이 윤곽 안쪽에 들어와 멀리서도 보인다.
	float ridge = smax(raw - 0.70 * smoothstep(4.4, 1.6, q.x), abs(abs(q.z - 0.4) - 3.1) - 1.30, 0.40);
	ridge = smax(ridge, smax(q.x - 4.4, q.y + 3.4 - 0.25 * q.x, 0.8), 0.5);
	r = both(r, vec2(ridge, 2.0));
	// 앞창의 두꺼운 고무 테, 유리, 안에서 새는 빛
	float g = pane(q);
	float w = window(q);
	r = both(r, vec2(smax(g - 0.55, abs(w - 0.62) - 0.52, 0.40), 3.0));
	r = both(r, vec2(max(g - 0.25, abs(w + 0.10) - 0.42), 8.0));
	r = both(r, vec2(max(g, w), 5.0));
	float slit = smax(abs(q.y + 5.45) - 0.98, abs(q.z - 0.5) - 3.4, 0.5);
	r = both(r, vec2(max(max(g - 0.06, w), slit), 6.0));
	// 옆의 숨구멍 뚜껑
	vec3 c = vec3(-2.0, -5.0, 6.35);
	float cap_ = drum(q, c, c + vec3(-0.10, 0.0, 1.25), 1.75, 0.4);
	cap_ = groove(cap_, abs(length(q.xy - c.xy) - 0.95), 0.20, 0.22);
	r = both(r, vec2(cap_, 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) painted(q, SUIT * 1.05, 0.0, 0.20, worn, pit, col, shine);
	else if (id < 2.5) painted(q, PLATE, 0.2, 0.18, worn, pit, col, shine);
	else if (id < 3.5) hard(q, vec3(0.285, 0.345, 0.320), 0.34, worn, pit, col, shine);
	else if (id < 4.5) metal(q, STEEL * 0.8, worn, pit, col, shine);
	else if (id > 7.5) hard(q, SUIT_DEEP * 0.40, 0.30, worn, pit, col, shine);
	else if (id < 5.5) {
		col = mix(vec3(0.035, 0.048, 0.052), vec3(0.075, 0.100, 0.105), smoothstep(-5.5, -3.0, q.y));
		shine = 0.95;
	} else {
		col = mix(vec3(1.0, 0.76, 0.46), AMBER * vec3(1.0, 0.90, 0.80), smoothstep(0.1, 0.9, abs(q.y + 5.45)));
		shine = 0.95;
		glow = 1.0;
	}
}
#endif

// ── 몸통. 솜옷과 배를 덮은 방폭판, 가방 멜빵 ──────────────
#ifdef GRENADIER_TORSO
#define TURN (0.42 - bend)          // 굽힘 자리에 가슴이 돈 각도가 온다
float barrel(vec3 a) {
	float d = egg(a, vec3(0.2, -8.0, 0.0), vec3(8.3, 7.9, 7.7));
	return smin(d, limb(a, vec3(0.1, -5.6, 0.0), vec3(0.0, -1.4, 0.0), 7.1, 6.2), 2.2);
}

vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	vec3 b = toward(p, 0.42);
	float body = barrel(a);
	// 등에서 옆구리로 내려오는 이음선 셋. 그 사이가 두툼하게 부푼다.
	float rows = (a.y + 0.22 * a.x + 0.8 * (cloudy(a * 0.18 + 3.0) - 0.5) + 0.6) / 4.3;
	float coat = body + 0.55 - 0.85 * padded(rows) * smoothstep(-17.0, -14.0, a.y);
	coat -= 0.30 * drape(a, normalize(vec3(-0.45, 0.85, 0.2)), 3.0, 2.0, 5.0);
	float hips = egg(b, vec3(-0.1, 0.5, 0.0), vec3(6.6, 4.2, 6.8));
	vec2 r = vec2(smin(coat, hips, 1.4), 1.0);
	// 위에서 아래로 겹쳐 내려오는 방폭판 석 장
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		float top = -13.6 + 4.0 * f;
		float bow = 0.045 * a.z * a.z;
		float lame = max(body - 2.05 + 0.28 * f, -(body - 0.35));
		float side = smax(0.2 + 0.35 * f - a.x + 0.02 * a.z * a.z, abs(a.z) - 6.8, 0.6);
		lame = smax(lame, smax(top - a.y - bow, a.y - top - 4.7 - bow, 0.3), 0.55);
		lame = smax(lame, side, 0.7);
		r = both(r, vec2(lame, 2.0));
	}
	r = both(r, vec2(slab(toward(a, -0.55), vec3(8.75, -8.2, 0.0), vec3(0.45, 0.55, 0.55), 0.2), 4.0));
	// 앞어깨에서 등 뒤 가방으로 내려가는 가죽 멜빵
	float sling = smax(body - 1.02, abs(a.y + 8.3 + 1.0 * (a.x + 1.9)) - 1.45, 0.25);
	r = both(r, vec2(smax(sling, a.x - 4.2, 0.5), 3.0));
	r = both(r, vec2(slab(tilt(a, vec3(-1.6, -8.6, 7.7), 0.79), vec3(-1.6, -8.6, 7.75), vec3(1.25, 1.55, 0.55), 0.3), 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) baize(a, SUIT, 0.0, worn, pit, col, shine);
	else if (id < 2.5) painted(a, PLATE * 1.14, 0.10, 0.26, worn, pit, col, shine);
	else if (id < 3.5) leather(a, LEATHER, worn, pit, col, shine);
	else metal(a, BRASS, worn, pit, col, shine);
}
#endif

// ── 허리띠와 앞으로 늘어진 가랑이 덮개 ────────────────────
#ifdef GRENADIER_BELT
const float TURN = 0.42;
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	float round_ = length(a.xz / vec2(1.0, 1.02)) - 6.95 - 0.06 * a.y;
	vec2 r = vec2(smax(max(round_, -(round_ + 1.0)), abs(a.y + 1.0 + 0.04 * a.x) - 1.25, 0.3), 1.0);
	r = both(r, vec2(slab(toward(a, -0.50), vec3(7.35, -1.2, 0.0), vec3(0.65, 1.55, 1.75), 0.4), 2.0));
	r = both(r, vec2(slab(toward(a, -0.50), vec3(7.75, -1.2, 0.0), vec3(0.45, 0.75, 0.95), 0.25), 1.0));
	// 허벅지 위로 늘어진 솜 덮개
	float turn = atan(a.z, a.x);
	float flare = length(a.xz) - 6.75 - 0.16 * (a.y + 1.0);
	vec2 w = vec2((turn - 1.35) * 6.9, a.y - 1.9);
	vec2 k = abs(w) - vec2(3.9, 3.1) + 1.5;
	float side = length(max(k, vec2(0.0))) + min(max(k.x, k.y), 0.0) - 1.5;
	float flap = smax(max(flare, -(flare + 1.3)), side, 0.9) - 0.30 * padded((a.y - 0.1) / 3.2) * smoothstep(-0.3, -1.0, side);
	flap = smin(flap, hem(flare + 0.35, side + 0.15, 0.52), 0.3);
	r = both(r, vec2(flap * 0.9, 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) hard(a, BLACK * 0.92, 0.28, worn, pit, col, shine);
	else if (id < 2.5) metal(a, BRASS, worn, pit, col, shine);
	else baize(a, SUIT * 1.02, 0.3 * smoothstep(0.0, 5.0, a.y), worn, pit, col, shine);
}
#endif

// ── 턱까지 올라온 깃. 투구 아래쪽을 감싼다 ────────────────
#ifdef GRENADIER_COLLAR
const float TURN = 0.42;
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	float k = length(a.xz / vec2(7.9, 7.3)) * 7.6;
	float turn = atan(a.z, a.x);
	// 가까운 옆은 낮고 앞과 뒤는 높다
	float top = -17.2 + 1.5 * a.z / 7.3 * a.z / 7.3 - 0.4 * cos(turn);
	float wall = k - 7.35 + 0.12 * (a.y + 14.0);
	vec2 w = vec2(wall, max(top + 1.3 - a.y, a.y + 12.6));
	float d = length(vec2(w.x, max(w.y, 0.0))) - 1.45;
	d = groove(d, a.y - top - 2.9, 0.30, 0.40);
	d -= 0.22 * drape(a, normalize(vec3(0.3, 0.9, 0.3)), 2.6, 2.0, 4.0);
	vec2 r = vec2(d * 0.92, 1.0);
	// 깃을 여미는 끈
	r = both(r, vec2(smax(d - 0.30, abs((turn - 0.95) * 7.6) - 0.85, 0.2), 2.0));
	r = both(r, vec2(slab(toward(a, -0.95), vec3(9.0, -14.0, 0.0), vec3(0.40, 0.70, 1.15), 0.2), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) {
		baize(a, SUIT * 1.08, 0.0, worn, pit, col, shine);
		vec3 way = toward(n, TURN);
		col *= mix(1.0, 0.45, smoothstep(0.1, -0.3, (way.x * a.x + way.z * a.z) / max(length(a.xz), 0.1)));
	} else if (id < 2.5) leather(a, LEATHER, worn, pit, col, shine);
	else metal(a, BRASS, worn, pit, col, shine);
}
#endif

// ── 유탄. 쇠구슬에 홈을 한 줄 둘렀다. 홈의 불빛은 손에 든 것만 게임에서 얹는다 ─
#if defined(GRENADIER_SHELL) || defined(GRENADIER_BAG)
float seam(vec3 q, float r) {
	return q.y - r * (0.31 - 0.112 * q.x / r - 0.37 * q.x * q.x / (r * r));
}

vec2 round_shell(vec3 q, float r) {
	float d = length(q) - r;
	d = groove(d, seam(q, r), r * 0.26, r * 0.07);
	vec2 o = vec2(d, 7.0);
	if (abs(seam(q, r)) < r * 0.215) o.y = 8.0;
	// 꼭대기의 뇌관 뚜껑
	vec3 up = normalize(vec3(0.42, -0.86, 0.30));
	return both(o, vec2(drum(q, up * r * 0.9, up * r * 1.14, r * 0.30, r * 0.07), 9.0));
}

void shell_paint(vec3 p, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 7.5) {
		hard(p, STEEL * 0.92, 0.52, worn, pit, col, shine);
		float soot = smoothstep(0.52, 0.72, cloudy(p * 0.6 + 3.0));
		col *= 1.0 - 0.28 * soot;
	} else if (id < 8.5) { col = vec3(0.115, 0.075, 0.045); shine = 0.25; }
	else metal(p, STEEL * 0.62, worn, pit, col, shine);
}
#endif

#ifdef GRENADIER_SHELL
vec2 shape(vec3 p) {
	return round_shell(p, 4.85);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	shell_paint(p, id, worn, pit, col, shine, glow);
}
#endif

// ── 허리 뒤의 가죽 가방. 유탄 둘이 고개를 내민다 ──────────
#ifdef GRENADIER_BAG
const float TURN = 0.30;
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	float sag = 0.5 * cos(a.x * 0.35);
	float d = slab(a, vec3(-0.2, 1.4 + sag, 0.0), vec3(6.7 - 0.10 * a.y, 4.9, 3.7), 1.7);
	d -= 0.25 * drape(a, normalize(vec3(0.6, 0.7, 0.2)), 3.0, 2.2, 7.0);
	d = max(d, -slab(a, vec3(-0.2, -4.0, 0.0), vec3(5.7, 2.6, 2.8), 1.2));
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(hem(slab(vec3(a.x, 0.0, a.z), vec3(-0.2, 0.0, 0.0), vec3(6.6, 9.0, 3.55), 1.9), a.y + 2.9 - 0.10 * a.x, 0.62), 2.0));
	// 앞을 덮은 덮개와 놋쇠 고리
	float cover = slab(a, vec3(-0.2, -0.6, 3.75), vec3(5.5, 2.5, 0.55), 0.5);
	cover = smax(cover, length((a.xy - vec2(-0.2, -3.6)) / vec2(5.9, 5.4)) * 5.4 - 5.4, 0.4);
	r = both(r, vec2(cover, 2.0));
	r = both(r, vec2(slab(a, vec3(-0.5, 1.6, 4.35), vec3(0.95, 1.5, 0.45), 0.3), 3.0));
	r = both(r, vec2(smax(d - 0.32, abs(abs(a.x + 0.3) - 4.3) - 0.62, 0.15), 2.0));
	r = both(r, round_shell(vec3(r2(-0.75) * (a.xy - vec2(-3.2, -5.2)), a.z - 0.3), 3.65));
	r = both(r, round_shell(vec3(r2(0.70) * (a.xy - vec2(3.0, -5.6)), a.z + 0.5), 3.65));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) leather(a, LEATHER, worn, pit, col, shine);
	else if (id < 2.5) leather(a, LEATHER * 0.74, worn, pit, col, shine);
	else if (id < 3.5) metal(a, BRASS, worn, pit, col, shine);
	else {
		shell_paint(a, id, worn, pit, col, shine, glow);
		if (id > 7.5 && id < 8.5) { col = AMBER * vec3(1.0, 0.86, 0.75); shine = 0.9; glow = 1.0; }
	}
}
#endif

// ── 다리. 솜바지와 정강이 판. 바짓단이 장화를 덮는다 ──────
#ifdef GRENADIER_LEG
const float TURN = 0.42;
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(bend / 2.4, 0.0, 1.0);
	float thigh_ = limb(a, vec3(0.1, -9.8, 0.0), vec3(0.0, -0.5, 0.0), 4.45, 3.65);
	float shin_ = limb(b, vec3(-0.1, 0.5, 0.0), vec3(-0.25, 5.6, 0.0), 3.55, 3.55);
	shin_ = smax(shin_, b.y - 6.5, 0.7);
	thigh_ += 0.26 - 0.36 * padded((a.y + 0.30 * a.x + 0.9 * cloudy(a * 0.2) + 0.6) / 5.4);
	float inner = smoothstep(0.8, -1.8, p.x);
	float near = exp(-dot(p.xy, p.xy) / 22.0);
	float d = smin(thigh_, shin_, mix(1.8, 0.35, inner));
	d -= (0.24 + 0.46 * k) * fold(atan(p.y, -p.x) * 1.1 + 0.8 * cloudy(p * 0.4)) * inner * near;
	d -= 0.26 * drape(a, normalize(vec3(0.62, 0.72, 0.3)), 3.2, 2.0, 3.0) * smoothstep(-0.6, -2.4, a.y);
	d = max(d, -(limb(b, vec3(-0.2, 4.0, 0.0), vec3(-0.2, 9.0, 0.0), 2.5, 2.7)));
	vec2 r = vec2(d, 1.0);
	// 무릎에서 정강이까지 덮은 둥근 판. 바깥을 도려내 솜옷 위에 얹었다.
	vec3 q = toward(b, 0.78);
	float hull = limb(q, vec3(0.25, -0.9, 0.0), vec3(0.05, 4.6, 0.0), 4.35, 4.05);
	vec2 w = vec2(q.z * 0.92, q.y - 1.5) / vec2(3.5, 4.5);
	float side = (length(w) - 1.0) * 3.3;
	float guard_ = smax(max(hull, -(hull + 0.9)), max(side, 0.4 - q.x), 0.7);
	guard_ = groove(guard_, q.y + 0.4 - 0.05 * q.z * q.z, 0.30, 0.30);
	r = both(r, vec2(guard_, 2.0));
	r = both(r, vec2(smax(limb(b, vec3(-0.1, 0.5, 0.0), vec3(-0.25, 5.6, 0.0), 3.75, 3.75), abs(b.y - 2.7) - 0.58, 0.2), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) baize(p, SUIT * 1.02, 0.55 * smoothstep(0.0, 7.0, b.y), worn, pit * 0.7, col, shine);
	else if (id < 2.5) painted(b, PLATE, 0.5, 0.26, worn, pit, col, shine);
	else leather(b, LEATHER * 0.9, worn, pit, col, shine);
}
#endif

// ── 장화 ──────────────────────────────────────────────────
#ifdef GRENADIER_BOOT
vec2 shape(vec3 p) {
	vec2 r = boot_form(p / 1.20);
	return vec2(r.x * 1.20, r.y);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) {
		hard(p, vec3(0.350, 0.362, 0.352), 0.34, worn, pit, col, shine);
		col = mix(col, DUST * vec3(1.04, 1.02, 0.92), 0.44 * smoothstep(-0.9, 2.2, b.y + 1.6 * (cloudy(p * 0.7) - 0.5)));
	} else if (id < 2.5) {
		col = mix(vec3(0.085, 0.085, 0.082), DUST * 0.7, 0.35 * cloudy(p * 1.1));
		shine = 0.12;
	} else if (id < 3.5) hard(p, vec3(0.245, 0.255, 0.250), 0.38, worn, pit, col, shine);
	else metal(p, BRASS * 0.85, worn, pit, col, shine);
}
#endif

// ── 두꺼운 소매. 손목을 가죽끈으로 조였다 ─────────────────
#ifdef GRENADIER_SLEEVE
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(-bend / 2.5, 0.0, 1.0);
	float up = limb(a, vec3(0.0, -7.2, 0.0), vec3(0.0, -0.4, 0.0), 3.35, 3.00);
	float fore = limb(b, vec3(0.0, 0.3, 0.0), vec3(0.0, 5.4, 0.0), 3.05, 2.70);
	up += 0.30 - 0.52 * padded((a.y - 0.2 * a.x) / 3.9);
	float inner = smoothstep(-0.8, 1.6, p.x);
	float d = smin(up, fore, mix(1.6, 0.32, inner));
	d -= (0.20 + 0.36 * k) * fold(atan(p.y, p.x) * 1.0 + 0.6 * cloudy(p * 0.45)) * inner * exp(-dot(p.xy, p.xy) / 17.0);
	d -= 0.24 * drape(a, normalize(vec3(-0.55, 0.78, 0.25)), 2.8, 2.0, 2.0) * smoothstep(-0.4, -1.6, a.y);
	d = smax(d, b.y - 5.9, 0.6);
	d += 0.42 * exp(-(b.y - 3.6) * (b.y - 3.6) / 0.9);                     // 끈이 조인 자리
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(smax(fore + 0.02, abs(b.y - 3.6) - 0.78, 0.25), 2.0));
	r = both(r, vec2(slab(toward(b, 0.5), vec3(0.0, 3.6, 2.95), vec3(0.85, 1.05, 0.40), 0.25), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) baize(p, SUIT * 1.05, 0.0, worn, pit, col, shine);
	else if (id < 2.5) leather(p, LEATHER, worn, pit, col, shine);
	else metal(p, BRASS, worn, pit, col, shine);
}
#endif

// ── 솜을 넣은 어깨 덮개 ───────────────────────────────────
#ifdef GRENADIER_PAULDRON
const float TURN = 0.30;
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	float bell = egg(a, vec3(0.0, 0.9, 0.0), vec3(5.0, 5.7, 5.0));
	bell = smin(bell, limb(a, vec3(0.1, 0.8, 0.0), vec3(0.2, 3.2, 0.0), 4.5, 4.7), 1.4);
	float d = bell + 0.10 - 0.34 * padded((a.y - 0.18 * a.x + 5.3) / 4.4);
	d -= 0.22 * drape(a, normalize(vec3(0.35, 0.9, 0.2)), 3.2, 2.2, 9.0);
	float edge = a.y - 3.7 - 0.18 * a.x;
	d = smax(max(d, -(d + 1.4)), edge, 0.6);
	d = smin(d, hem(bell + 0.30, edge + 0.1, 0.72), 0.35);
	vec2 r = vec2(d, 1.0);
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	baize(a, SUIT * 1.16, 0.0, worn, pit, col, shine);
}
#endif

// ── 두꺼운 장갑 ───────────────────────────────────────────
// opt.x 0 은 유탄 뒤로 감아 받친 손가락, 1 은 유탄 앞을 누르는 손등과 엄지, 3 은 빈손이다. 10 은 총의 손잡이를 쥔 손, 11 은 총을 받친 손이다.
// 유탄을 두 부품 사이에 끼워 그려서 쥔 손이 띠의 불빛을 가리지 않는다. 유탄의 가운데는 손에서 (2.0, 2.8) 에 놓인다.
#ifdef GRENADIER_HAND
vec2 shape(vec3 p) {
	if (opt.x > 2.5) {
		vec2 h = hand_form(p / 1.28, opt.x > 9.5 ? opt.x - 10.0 : 3.0);
		return vec2(h.x * 1.28 - 0.22, h.y);
	}
	if (opt.x < 0.5) {
		// 유탄을 밑에서 감아 받친 굵은 손가락 셋. 유탄 둘레를 따라 휜다.
		vec2 o = p.xy - vec2(2.0, 2.8);
		float turn = atan(o.y, -o.x);
		float ring = length(o) - 5.25;
		float f = 99.0;
		for (int i = 0; i < 3; i++) {
			float z = (float(i) - 1.0) * 2.15;
			float far_ = max(turn - 0.80 + 0.10 * abs(float(i) - 1.0), -0.55 - turn) * 5.0;
			f = smin(f, length(vec3(ring, p.z - z, max(far_, 0.0))) - mix(2.05, 1.30, smoothstep(-0.4, 0.8, turn)) + 0.14 * smoothstep(0.22, 0.0, abs(turn - 0.30)), 0.25);
		}
		return vec2(smin(f, slab(p, vec3(-1.6, 0.7, 0.0), vec3(1.4, 1.9, 2.8), 1.1), 0.9), 1.0);
	}
	float tube = limb(p, vec3(0.0, -3.4, 0.0), vec3(0.0, -0.2, 0.0), 2.75, 2.35);
	float cuff = smin(smax(tube, -3.0 - p.y, 0.25), hem(tube, p.y + 2.7, 0.55), 0.3);
	float heel = smin(ball(p, vec3(-0.4, 0.2, 1.6), 2.25), ball(p, vec3(-1.6, 1.3, 1.6), 1.9), 1.2);
	heel = smin(heel, finger(p, vec3(-0.2, 0.6, 3.2), vec3(0.9, 1.7, 4.6), vec3(2.5, 2.5, 5.0), 1.22), 0.45);
	vec2 r = vec2(smin(cuff, heel, 0.8), 1.0);
	// 손목을 조인 가죽끈
	r = both(r, vec2(smax(tube - 0.35, abs(p.y + 1.35) - 0.62, 0.2), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, BLACK * vec3(0.98, 1.02, 1.04), 0.30, worn, pit, col, shine);
	else leather(p, LEATHER * 0.95, worn, pit, col, shine);
}
#endif
