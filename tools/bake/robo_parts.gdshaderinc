// 경비 로봇과 대형 로봇의 부품. 옛 VEIL 이 움직이는 시설의 설비라서 사람이 입는 것이 하나도 없다.
// 뼈대와 치수는 정찰병(GuardRig)과 같다. 투구와 얼굴 대신 납작한 감지기 머리에 둥근 렌즈 하나를 달았고, 허리는 축과 실린더가 드러나며,
// 관절마다 둥근 통이 물려 있다. 대형 로봇은 같은 몸을 키우고 앞가슴, 어깨, 정강이, 머리에 판을 덧댄다(이름 끝이 PLATE 인 것과 머리와 어깨의 opt).
// 총은 조준병의 것을 그대로 쓴다.

#ifdef GUARD_GUN
#define ACE
#include "res://tools/bake/guard_parts.gdshaderinc"
#endif

#ifdef ROBO_HAND
#include "res://tools/bake/human_parts.gdshaderinc"

// ── 손. 손가락의 모양은 사람과 같고 겉이 쇠다 ─────────────
vec2 shape(vec3 p) {
	vec2 r = hand_form(p / 1.10, freed(opt.x));
	return vec2(r.x * 1.10, r.y);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, vec3(0.235, 0.238, 0.262), 0.48, worn, pit, col, shine);
	else hard(p, vec3(0.430, 0.440, 0.470), 0.42, worn, pit, col, shine);
}
#endif

#ifndef GUARD_GUN
#ifndef ROBO_HAND
#include "res://tools/bake/machine_parts.gdshaderinc"

const vec3 HULL = vec3(0.415, 0.425, 0.455);
const vec3 HULL_DARK = vec3(0.245, 0.250, 0.280);
const vec3 FRAME = vec3(0.135, 0.136, 0.150);          // 칠 밑의 뼈대와 관절
const vec3 ROD = vec3(0.600, 0.610, 0.640);            // 실린더의 축
const vec3 HAZARD = vec3(0.860, 0.640, 0.150);
const vec3 EYE = vec3(0.700, 0.330, 1.000);
const vec3 CORE = vec3(0.940, 0.800, 1.000);

// 점 a 를 지나는 빗면으로 깎는다
float bevel(float d, vec2 q, vec2 a, vec2 dir, float k) {
	return smax(d, dot(q - a, normalize(dir)), k);
}

// 경고 줄무늬. e 는 띠 가운데에서 떨어진 정도, w 는 반너비, s 는 띠를 따라간 거리
vec3 hazard(vec3 base, float e, float w, float s) {
	float on = smoothstep(w + 0.08, w - 0.08, abs(e));
	float bar = smoothstep(-0.12, 0.12, abs(fract(s / 2.7) - 0.5) - 0.25);
	return mix(base, mix(vec3(0.060, 0.058, 0.062), HAZARD, bar), on);
}

// 관절의 둥근 통. 축이 보는 쪽이고 가운데에 볼트가 박혔다. 재질 3 통, 4 볼트
vec2 joint(vec3 p, vec3 c, float r, float h) {
	float d = drum(p, c - vec3(0.0, 0.0, h), c + vec3(0.0, 0.0, h), r, 0.35);
	d = groove(d, length(p.xy - c.xy) - r * 0.70, 0.24, 0.30 * step(c.z, p.z));
	vec2 o = vec2(d, 3.0);
	return both(o, vec2(bolt(p, c + vec3(0.0, 0.0, h), r * 0.34), 4.0));
}

void coat(vec3 p, float id, float worn, float pit, inout vec3 col, inout float shine) {
	if (id < 1.5) painted(p, HULL, 0.40, 0.42, worn * 0.95, pit, col, shine);
	else if (id < 2.5) painted(p + 11.0, HULL_DARK, 0.38, 0.42, worn * 0.95, pit, col, shine);
	else if (id < 3.5) { cast_iron(p, FRAME * 1.15, worn, pit, col, shine); shine = min(shine, 0.46); }
	else steel(p, ROD * 0.80, worn, pit, col, shine);
}

// ── 머리. 납작한 상자 앞에 둥근 렌즈 하나, 뒤에 안테나. opt.x 가 1 이면 판을 덮은 대형 로봇의 것이다 ─────
#ifdef ROBO_HEAD
const float TURN = 0.42;
const float GAZE = 1.02;                                // 렌즈는 머리보다 보는 쪽으로 더 돌아 있다. 옆에서도 둥글게 보여야 한다

vec3 lens(vec3 p) {
	return toward(p - vec3(3.55, -5.0, 3.3), GAZE);
}

vec2 shape(vec3 p) {
	vec3 q = toward(p, TURN);
	float box = slab(q, vec3(0.0, -5.15, 0.0), vec3(5.9, 2.95, 4.5), 0.8);
	box = bevel(box, q.xy, vec2(-4.6, -7.4), vec2(-0.62, -0.78), 0.4);
	box = bevel(box, q.xy, vec2(-5.0, -3.4), vec2(-0.58, 0.81), 0.4);
	box = bevel(box, q.xy, vec2(4.9, -3.0), vec2(0.60, 0.80), 0.4);
	box = groove(box, q.x + 0.6 - 0.10 * q.y, 0.24, 0.34);                            // 앞판과 뒤판의 이음매
	for (int i = 0; i < 3; i++) box = groove(box, max(abs(q.y + 4.1 + 1.15 * float(i)) - 0.02, q.x + 4.0), 0.26, 0.40);      // 뒤쪽 환기 틈
	vec2 r = vec2(box, 1.0);
	if (opt.x > 0.5) {
		// 대형 로봇. 정수리와 뒤통수에 판을 한 겹 더 덮는다
		float top = slab(tilt(q, vec3(0.0, -9.0, 0.0), 0.06), vec3(0.4, -9.4, 0.0), vec3(6.6, 1.25, 5.2), 0.6);
		top = bevel(top, q.xy, vec2(4.8, -10.2), vec2(0.62, -0.78), 0.4);
		top = bevel(top, q.xy, vec2(-4.6, -10.2), vec2(-0.62, -0.78), 0.4);
		r = both(r, vec2(top, 1.0));
		r = both(r, vec2(slab(tilt(q, vec3(-5.6, -6.0, 0.0), -0.12), vec3(-6.0, -5.2, 0.0), vec3(1.05, 3.6, 5.0), 0.5), 2.0));
		r = both(r, vec2(bolt(q, vec3(-2.6, -9.2, 5.3), 0.56), 4.0));
	}
	// 앞으로 내민 뚜껑
	float lid = slab(tilt(q, vec3(0.0, -8.3, 0.0), 0.05), vec3(0.6, -8.35, 0.0), vec3(5.7, 0.62, 4.3), 0.35);
	r = both(r, vec2(lid, 2.0));
	// 렌즈의 통과 유리
	vec3 e = lens(p);
	float rim = length(e.yz);
	float tube = drum(e, vec3(-1.5, 0.0, 0.0), vec3(2.5, 0.0, 0.0), 3.25, 0.45);
	tube = max(tube, -max(rim - 2.45, 1.3 - e.x));
	tube = groove(tube, e.x - 0.7, 0.24, 0.26);
	r = both(r, vec2(tube, 5.0));
	r = both(r, vec2(egg(e, vec3(1.15, 0.0, 0.0), vec3(1.05, 2.5, 2.5)), 6.0));
	// 돌진할 때 켜지는 등의 테와 유리. 자리는 정찰병의 투구와 같다. 켜지는 빛은 게임이 얹는다(빛 채널 1)
	vec3 c = vec3(-1.35, -5.3, 4.35);
	r = both(r, vec2(max(drum(q, c, c + vec3(0.0, 0.0, 0.85), 1.75, 0.3), -drum(q, c + vec3(0.0, 0.0, 0.5), c + vec3(0.0, 0.0, 2.0), 1.15, 0.1)), 5.0));
	r = both(r, vec2(egg(q, c + vec3(0.0, 0.0, 0.40), vec3(1.20, 1.20, 0.50)), 7.0));
	// 안테나
	r = both(r, vec2(drum(q, vec3(-3.7, -8.1, 2.2), vec3(-3.9, -9.6, 2.2), 0.85, 0.2), 3.0));
	r = both(r, vec2(limb(q, vec3(-3.9, -9.4, 2.2), vec3(-4.9, -13.8, 2.2), 0.42, 0.34), 3.0));
	r = both(r, vec2(ball(q, vec3(-4.95, -14.0, 2.2), 0.62), 5.0));
	// 목의 축과 고리, 고개를 드는 작은 실린더
	r = both(r, vec2(drum(q, vec3(-0.2, -2.8, 0.0), vec3(-0.2, 2.2, 0.0), 1.45, 0.2), 4.0));
	r = both(r, vec2(drum(q, vec3(-0.2, 0.2, 0.0), vec3(-0.2, 2.2, 0.0), 2.55, 0.5), 3.0));
	r = both(r, vec2(limb(q, vec3(-3.1, 1.4, 1.4), vec3(-3.4, -2.6, 1.4), 0.62, 0.62), 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = toward(p, TURN);
	glow = 0.0;
	if (id < 4.5) coat(q, id, worn, pit, col, shine);
	else if (id < 5.5) { rubber(q, FRAME * 0.75, worn, pit, col, shine); shine = 0.44; }
	else if (id < 6.5) {
		// 유리 속의 조리개. 가운데가 밝고 둘레에 가는 고리가 하나 있다
		float r = length(lens(p).yz);
		float iris = smoothstep(1.75, 1.45, r) + 0.75 * smoothstep(0.22, 0.10, abs(r - 2.08));
		col = mix(vec3(0.075, 0.030, 0.120), mix(EYE, CORE, smoothstep(1.15, 0.35, r)), clamp(iris, 0.0, 1.0));
		shine = 0.97;
		glow = clamp(iris, 0.0, 1.0);
	} else glass(vec3(0.24, 0.045, 0.04), col, shine);
}
#endif

// ── 몸통. 위는 상자 같은 가슴, 가운데는 축과 실린더, 아래는 골반 ──
#ifdef ROBO_TORSO
#define TURN (0.50 - bend)          // 굽힘 자리에 가슴이 돈 각도가 온다
float chest(vec3 a) {
	float s = abs(a.z);
	float d = slab(a, vec3(0.0, -12.0, 0.0), vec3(5.7, 4.7, 5.9), 0.9);
	d = bevel(d, a.xy, vec2(5.7, -11.2), vec2(0.86, 0.51), 0.5);
	d = bevel(d, a.xy, vec2(-5.7, -10.6), vec2(-0.90, 0.44), 0.5);
	d = bevel(d, vec2(s, a.y), vec2(5.9, -10.8), vec2(0.86, 0.51), 0.5);
	d = bevel(d, a.xy, vec2(4.0, -16.2), vec2(0.62, -0.78), 0.4);
	return bevel(d, a.xy, vec2(-4.2, -16.2), vec2(-0.62, -0.78), 0.4);
}

vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	vec3 b = toward(p, 0.50);
	float body = chest(a);
	vec2 r = vec2(groove(body, a.x - 0.9, 0.26, 0.38 * step(0.0, a.z)), 2.0);
	// 앞가슴에 덧댄 판. 아래쪽에 가로 틈이 셋 있다
	float plate = smax(max(body - 0.62, 1.6 - a.x), max(a.y + 8.9 + 0.12 * a.x, -15.6 - a.y), 0.35);
	for (int i = 0; i < 3; i++) plate = groove(plate, max(abs(a.y + 9.9 + 0.95 * float(i)) - 0.02, abs(a.z) - 2.6), 0.24, 0.42);
	r = both(r, vec2(plate, 1.0));
	// 어깨를 물고 있는 통
	r = both(r, joint(a, vec3(-0.2, -13.4, 0.0), 2.7, 7.0));
	// 목이 앉는 고리
	r = both(r, vec2(drum(a, vec3(0.4, -17.6, 0.0), vec3(0.4, -16.0, 0.0), 3.1, 0.4), 3.0));
	// 허리. 굵은 축 하나와 앞뒤의 실린더 둘. 사이로 뒤가 비친다
	float shaft = drum(a, vec3(0.0, -8.6, 0.0), vec3(0.0, 0.6, 0.0), 1.55, 0.2);
	shaft = groove(shaft, abs(fract(a.y / 1.7) - 0.5) - 0.04, 0.16, 0.30);
	r = both(r, vec2(shaft, 3.0));
	vec3 u0 = vec3(-2.7, -8.2, 2.4);
	vec3 u1 = vec3(-2.5, -0.6, 2.4);
	vec3 w0 = vec3(2.6, -8.2, -2.5);
	vec3 w1 = vec3(2.4, -0.6, -2.5);
	r = both(r, vec2(min(limb(a, u0, u1, 0.52, 0.52), limb(a, w0, w1, 0.52, 0.52)), 4.0));
	r = both(r, vec2(min(drum(a, mix(u0, u1, 0.52), u1, 0.92, 0.2), drum(a, mix(w0, w1, 0.52), w1, 0.92, 0.2)), 3.0));
	// 골반
	float hips = slab(b, vec3(0.0, 0.7, 0.0), vec3(4.5, 1.9, 4.5), 0.7);
	hips = bevel(hips, b.xy, vec2(4.4, 1.3), vec2(0.72, 0.70), 0.4);
	hips = bevel(hips, b.xy, vec2(-4.4, 1.3), vec2(-0.72, 0.70), 0.4);
	r = both(r, vec2(hips, 2.0));
	float apron = slab(tilt(b, vec3(4.3, 0.0, 0.0), -0.16), vec3(4.55, 1.0, 0.0), vec3(0.55, 2.3, 2.5), 0.3);
	return both(r, vec2(apron, 1.0));
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	coat(toward(p, TURN), id, worn, pit, col, shine);
}
#endif

// ── 등에 진 전지. 식히는 날이 가로로 나 있다 ──────────────
#ifdef ROBO_PACK
const float TURN = 0.50;
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	vec3 c = vec3(-7.3, -11.9, 0.2);
	float box = slab(a, c, vec3(1.9, 3.7, 3.9), 0.6);
	box = bevel(box, a.xy, vec2(-8.2, -14.9), vec2(-0.7, -0.7), 0.4);
	vec2 r = vec2(box, 2.0);
	for (int i = 0; i < 4; i++) r = both(r, vec2(slab(a, c + vec3(-1.2, -2.0 + 1.45 * float(i), 0.0), vec3(1.7, 0.30, 4.2), 0.12), 4.0));
	// 목 뒤로 넘어가는 굵은 전선
	return both(r, vec2(bent_tube(a, vec3(-7.0, -15.2, 2.0), vec3(-6.0, -19.4, 2.0), vec3(-1.4, -17.0, 1.6), 0.62), 5.0));
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 4.5) coat(p, id, worn, pit, col, shine);
	else { rubber(p, FRAME * 0.8, worn, pit, col, shine); shine = 0.4; }
}
#endif

// ── 다리. 엉덩이와 무릎에 통이 물려 있고 정강이 뒤로 실린더가 지난다 ──
#ifdef ROBO_LEG
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	// 허벅지
	float up = slab(a, vec3(0.35, -6.6, 0.0), vec3(2.75, 3.7, 2.7), 0.7);
	up = bevel(up, a.xy, vec2(3.0, -5.6), vec2(0.96, 0.28), 0.4);
	up = bevel(up, a.xy, vec2(-2.3, -6.4), vec2(-0.96, 0.28), 0.4);
	up = groove(up, a.y + 4.6, 0.24, 0.32);
	vec2 r = vec2(up, 1.0);
	r = both(r, vec2(limb(a, vec3(0.0, -10.4, 0.0), vec3(0.0, -0.4, 0.0), 1.45, 1.45), 3.0));
	r = both(r, joint(a, vec3(0.0, -11.4, 0.0), 3.0, 2.9));
	// 정강이. 앞판과 가는 뼈대, 뒤의 실린더 사이가 떠 있다
	r = both(r, vec2(limb(b, vec3(0.0, 0.6, 0.0), vec3(0.0, 9.8, 0.0), 1.35, 1.20), 3.0));
	float fore_ = slab(b, vec3(1.15, 5.5, 0.0), vec3(1.55, 3.2, 2.3), 0.55);
	fore_ = bevel(fore_, b.xy, vec2(2.7, 5.2), vec2(0.97, 0.24), 0.4);
	r = both(r, vec2(groove(fore_, b.y - 4.2, 0.24, 0.30), 1.0));
	r = both(r, vec2(limb(b, vec3(-2.5, 1.2, 0.0), vec3(-1.5, 8.9, 0.0), 0.50, 0.50), 4.0));
	r = both(r, vec2(drum(b, vec3(-2.5, 1.2, 0.0), vec3(-2.05, 4.8, 0.0), 0.95, 0.2), 3.0));
	return both(r, joint(p, vec3(0.0), 2.55, 2.9));
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	coat(p, id, worn, pit, col, shine);
	if (id < 1.5) col = mix(col, vec3(0.30, 0.285, 0.265), 0.30 * smoothstep(3.0, 8.0, b.y + 2.0 * (cloudy(p * 0.7) - 0.5)));      // 발치의 먼지
}
#endif

// ── 발. 두 갈래로 갈라진 쇠발에 고무창을 댔다 ─────────────
#ifdef ROBO_FOOT
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	vec2 r = vec2(limb(a, vec3(0.0, -5.0, 0.0), vec3(0.0, 0.0, 0.0), 1.25, 1.35), 3.0);
	float cuff = slab(a, vec3(0.0, -3.1, 0.0), vec3(1.95, 0.75, 1.95), 0.4);
	r = both(r, vec2(cuff, 2.0));
	// 발등. 발끝으로 갈수록 낮고 넓다
	float top = slab(b, vec3(1.0, 0.55, 0.0), vec3(4.7, 1.55, 2.6), 0.5);
	top = bevel(top, b.xy, vec2(2.2, -0.7), vec2(0.40, -0.92), 0.5);
	top = bevel(top, b.xy, vec2(-1.6, -0.8), vec2(-0.55, -0.83), 0.5);
	top = max(top, -slab(b, vec3(5.0, 0.6, 0.0), vec3(3.2, 3.0, 0.42), 0.1));
	top = groove(top, b.x - 2.6, 0.24, 0.32);
	r = both(r, vec2(top, 1.0));
	float sole = slab(b, vec3(1.0, 1.95, 0.0), vec3(4.9, 0.50, 2.75), 0.25);
	sole = groove(sole, abs(fract(b.x / 1.3) - 0.5) - 0.03, 0.22, 0.26 * smoothstep(1.9, 2.3, b.y));
	r = both(r, vec2(sole, 5.0));
	return both(r, joint(p, vec3(0.0), 1.85, 2.4));
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 4.5) {
		coat(p, id, worn, pit, col, shine);
		col = mix(col, vec3(0.30, 0.285, 0.265), 0.26 * smoothstep(-1.0, 2.0, p.y));
	} else rubber(p, FRAME * 0.8, worn, pit, col, shine);
}
#endif

// ── 팔. 팔꿈치에 통이 물려 있고 아래팔이 위팔보다 굵다 ─────
#ifdef ROBO_ARM
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	vec2 r = vec2(limb(a, vec3(0.0, -7.4, 0.0), vec3(0.0, 0.0, 0.0), 1.45, 1.35), 3.0);
	r = both(r, vec2(slab(a, vec3(0.0, -4.9, 0.0), vec3(1.95, 1.85, 2.0), 0.5), 2.0));
	r = both(r, vec2(limb(b, vec3(0.0, 0.0, 0.0), vec3(0.0, 7.4, 0.0), 1.30, 1.15), 4.0));
	float fore_ = slab(b, vec3(-0.1, 3.9, 0.0), vec3(2.25, 2.35, 2.2), 0.6);
	fore_ = bevel(fore_, b.xy, vec2(2.0, 4.4), vec2(0.95, 0.31), 0.4);
	fore_ = bevel(fore_, b.xy, vec2(-2.2, 4.4), vec2(-0.95, 0.31), 0.4);
	r = both(r, vec2(groove(fore_, b.y - 3.0, 0.24, 0.30), 1.0));
	return both(r, joint(p, vec3(0.0), 2.15, 2.4));
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	coat(p, id, worn, pit, col, shine);
}
#endif

// ── 어깨 덮개. opt.x 가 1 이면 두 겹으로 덮은 대형 로봇의 것이다 ──
#ifdef ROBO_SHOULDER
const float TURN = 0.34;
vec2 shape(vec3 p) {
	vec3 q = toward(p, TURN);
	if (opt.x < 0.5) {
		float cap_ = slab(q, vec3(0.1, -0.7, 0.2), vec3(4.0, 3.2, 3.6), 0.7);
		cap_ = bevel(cap_, q.xy, vec2(3.0, -3.2), vec2(0.70, -0.71), 0.5);
		cap_ = bevel(cap_, q.xy, vec2(-3.0, -3.2), vec2(-0.70, -0.71), 0.5);
		cap_ = bevel(cap_, q.zy, vec2(3.2, -3.0), vec2(0.70, -0.71), 0.5);
		vec2 r = vec2(cap_, 1.0);
		return both(r, vec2(bolt(q, vec3(0.1, -1.5, 3.8), 0.72), 4.0));
	}
	float top = slab(q, vec3(-0.5, -0.9, 0.2), vec3(5.7, 3.9, 4.8), 0.8);
	top = bevel(top, q.xy, vec2(3.4, -4.2), vec2(0.70, -0.71), 0.5);
	top = bevel(top, q.xy, vec2(-4.6, -4.0), vec2(-0.72, -0.69), 0.5);
	top = bevel(top, q.zy, vec2(4.0, -3.8), vec2(0.72, -0.69), 0.5);
	vec2 r = vec2(groove(top, abs(q.x + 0.5) - 3.5, 0.24, 0.32), 1.0);
	float low = slab(q, vec3(-0.3, 3.7, -0.2), vec3(4.5, 2.5, 4.1), 0.6);
	low = bevel(low, q.xy, vec2(3.6, 4.6), vec2(0.80, 0.60), 0.4);
	low = bevel(low, q.xy, vec2(-4.2, 4.6), vec2(-0.80, 0.60), 0.4);
	r = both(r, vec2(low, 2.0));
	r = both(r, vec2(bolt(q, vec3(-4.9, -0.6, 5.0), 0.62), 4.0));
	return both(r, vec2(bolt(q, vec3(3.9, -0.6, 5.0), 0.62), 4.0));
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = toward(p, TURN);
	glow = 0.0;
	coat(q, id, worn, pit, col, shine);
	if (id > 1.5) return;
	// 아랫단에 칠한 경고 줄무늬. 긁힌 자리에서 끊긴다
	float at = opt.x < 0.5 ? q.y - 1.35 : q.y - 1.75;
	vec3 lined = hazard(col, at, opt.x < 0.5 ? 0.80 : 0.95, q.x + q.y);
	col = mix(col, lined, 1.0 - 0.75 * smoothstep(0.64, 0.72, cloudy(q * 1.7 + 21.0)));
}
#endif

// ── 대형 로봇이 덧대는 판 ─────────────────────────────────
// 앞가슴. 목 앞을 가리고 배까지 내려온다. 등 쪽은 비어 있어 허리의 축이 그대로 보인다
#ifdef ROBO_CHEST_PLATE
#define TURN (0.50 - bend)
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	float d = slab(a, vec3(3.6, -12.0, 0.0), vec3(4.6, 5.0, 6.8), 0.9);
	d = bevel(d, a.xy, vec2(8.0, -11.6), vec2(0.86, 0.51), 0.5);
	d = bevel(d, a.xy, vec2(7.4, -14.4), vec2(0.72, -0.69), 0.5);
	d = bevel(d, vec2(abs(a.z), a.y), vec2(6.6, -10.6), vec2(0.86, 0.51), 0.5);
	d = max(d, 0.8 - a.x - 0.10 * (a.y + 12.0));
	d = groove(d, a.y + 11.9 - 0.10 * a.x, 0.26, 0.36);
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(slab(tilt(a, vec3(4.6, -16.6, 0.0), 0.20), vec3(4.9, -17.6, 0.0), vec3(0.8, 2.1, 5.0), 0.4), 2.0));       // 목 앞의 깃
	float belly = slab(tilt(a, vec3(4.4, -5.4, 0.0), 0.16), vec3(4.6, -5.0, 0.0), vec3(1.0, 2.6, 3.9), 0.4);
	r = both(r, vec2(belly, 2.0));
	r = both(r, vec2(bolt(a, vec3(3.0, -14.6, 6.9), 0.66), 4.0));
	return both(r, vec2(bolt(a, vec3(6.4, -14.0, 6.9), 0.66), 4.0));
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	coat(toward(p, TURN) + 5.0, id, worn, pit, col, shine);
}
#endif

// 정강이. 무릎 앞까지 올라온다. 원점은 무릎
#ifdef ROBO_SHIN_PLATE
const float TURN = 0.30;
vec2 shape(vec3 p) {
	vec3 q = toward(p, TURN);
	float d = slab(q, vec3(0.9, 5.6, 0.0), vec3(3.0, 3.9, 3.4), 0.7);
	d = bevel(d, q.xy, vec2(3.8, 4.6), vec2(0.95, 0.32), 0.5);
	d = bevel(d, q.xy, vec2(-1.9, 4.6), vec2(-0.93, 0.36), 0.5);
	d = groove(d, q.y - 6.9, 0.24, 0.32);
	vec2 r = vec2(d, 1.0);
	float cap_ = slab(tilt(q, vec3(1.8, 0.2, 0.0), -0.12), vec3(2.3, 0.0, 0.0), vec3(1.5, 2.5, 3.1), 0.7);
	r = both(r, vec2(cap_, 2.0));
	return both(r, vec2(bolt(q, vec3(0.6, 3.6, 3.5), 0.60), 4.0));
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	coat(p + 3.0, id, worn, pit, col, shine);
}
#endif

#endif
#endif
