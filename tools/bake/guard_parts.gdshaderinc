// 정찰병의 부품. 칠한 붉은 장갑판, 각진 투구와 챙 아래 붉은 눈 한 줄, 들이받는 큰 어깨판.
// 치수는 scripts/gfx/actors/GuardRig.gd 와 같다. 재질과 손과 장화는 human_parts.gdshaderinc 에 있다.
// 장갑은 두껍고 모서리가 둥글며, 손이 닿고 부딪히는 자리만 칠이 벗겨져 쇠가 보인다.

#include "res://tools/bake/human_parts.gdshaderinc"

#ifdef ACE
const vec3 RED = vec3(0.335, 0.320, 0.420);         // 이름은 정찰병의 것이고, 조준병는 보랏빛이 도는 잿빛이다
const vec3 RED_DEEP = vec3(0.215, 0.205, 0.290);
const vec3 CLOTH = vec3(0.165, 0.160, 0.190);
const vec3 BAND = vec3(0.640, 0.360, 0.960);
const vec3 BONE = vec3(0.520, 0.500, 0.600);
const vec3 EYE = vec3(0.760, 0.400, 1.0);
const vec3 CORE = vec3(0.93, 0.78, 1.0);
const vec3 GLASS = vec3(0.14, 0.05, 0.20);
#else
const vec3 RED = vec3(0.640, 0.200, 0.160);
const vec3 RED_DEEP = vec3(0.420, 0.150, 0.140);
const vec3 CLOTH = vec3(0.268, 0.258, 0.285);
const vec3 BAND = vec3(0.900, 0.700, 0.220);
const vec3 BONE = vec3(0.600, 0.580, 0.560);
const vec3 EYE = vec3(1.0, 0.300, 0.200);
const vec3 CORE = vec3(1.0, 0.56, 0.44);
const vec3 GLASS = vec3(0.26, 0.045, 0.04);
#endif
const vec3 BLACK = vec3(0.150, 0.146, 0.162);
const vec3 STEEL = vec3(0.56, 0.555, 0.58);

// ── 투구와 얼굴 가리개 ────────────────────────────────────
#ifdef GUARD_HELMET
const float TURN = 0.40;
float dome(vec3 q) {
	float d = egg(q, vec3(-0.55, -5.7, 0.0), vec3(6.1, 5.75, 5.3));
	d = smax(d, abs(q.z) - 4.55, 1.1);
	d = smax(d, dot(q.xy - vec2(3.4, -9.3), normalize(vec2(0.64, -0.77))), 0.5);          // 이마
	d = smax(d, dot(q.xy - vec2(-4.1, -9.0), normalize(vec2(-0.72, -0.69))), 0.7);        // 뒤통수
	d = smax(d, dot(q.yz - vec2(-9.3, 3.0), normalize(vec2(-0.70, 0.72))), 0.6);          // 옆머리
	d = smax(d, -10.9 - q.y, 0.5);
	return smax(d, abs(q.x + 0.55) - 5.35, 0.9);
}

// 얼굴 구멍. 음수면 도려낸 자리다.
float window(vec3 q) {
	return smax(smax(0.9 - q.x + 0.18 * (q.y + 4.0), -6.7 - q.y, 0.9), -9.0, 0.1);
}

float goggle(vec3 q) {
	return egg(q, vec3(1.35, -4.6, 0.0), vec3(4.15, 3.2, 4.0));
}

vec2 shape(vec3 p) {
	vec3 q = toward(p, TURN);
	float raw = dome(q);
	float hole = window(q);
	float under = q.y + 1.2 + 0.20 * q.x;
	float shell = max(max(raw, -(raw + 0.95)), max(-hole, under));
	shell = smin(shell, hem(raw + 0.12, max(-hole, under), 0.50), 0.35);
	shell = groove(shell, q.x + 0.12 * q.y + 2.2, 0.22, 0.24 * smoothstep(-6.0, -7.4, q.y));   // 앞판과 뒤판의 이음매
	// 눈 위의 두꺼운 챙. 옆으로 갈수록 처져 관자놀이를 덮는다.
	vec3 w = q;
	w.y -= 0.055 * q.z * q.z;
	float brim = slab(tilt(w, vec3(3.0, -7.2, 0.0), 0.16), vec3(2.3, -7.25, 0.0), vec3(4.1, 0.95, 4.9), 0.45);
	brim = smax(smax(brim, length(vec2(q.x + 0.4, q.z * 1.10)) - 6.7, 0.5), -0.2 - q.x, 0.4);
	vec2 r = vec2(smin(shell, brim, 0.4), 1.0);
	r.x = min(r.x, smin(r.x, slab(tilt(q, vec3(-4.6, -1.9, 0.0), -0.45), vec3(-5.2, -1.9, 0.0), vec3(1.5, 0.55, 4.0), 0.4), 0.7));   // 목 뒤로 벌어진 자락
	// 앞에서 뒤로 넘어가는 볏. 도드라져서 옆에서도 보인다.
#ifdef ACE
	float crest = smax(raw - 2.8, abs(q.z) - 1.05, 0.5);          // 높은 볏
#else
	float crest = smax(raw - 0.95, abs(q.z) - 1.55, 0.6);
#endif
	crest = smax(crest, smax(q.y + 7.7 + 0.10 * q.x, max(q.x - 4.0, -5.6 - q.x), 0.4), 0.3);
	crest = groove(crest, fract((q.x + 0.4) / 2.6) - 0.5, 0.09, 0.18);
	r = both(r, vec2(crest, 2.0));
	// 투구 옆 등의 테와 유리. 켜지는 빛은 게임이 얹는다(빛 채널 1).
	vec3 c = vec3(-1.35, -5.3, 4.35);
	float ringd = max(drum(q, c, c + vec3(0.0, 0.0, 1.05), 1.95, 0.35), -drum(q, c + vec3(0.0, 0.0, 0.75), c + vec3(0.0, 0.0, 2.0), 1.25, 0.1));
	r = both(r, vec2(ringd, 3.0));
	r = both(r, vec2(egg(q, c + vec3(0.0, 0.0, 0.55), vec3(1.30, 1.30, 0.55)), 4.0));
	// 얼굴 가리개. 눈에는 붉은 띠, 입에는 정화통.
	float g = goggle(q);
	float line = q.y + 5.15 - 0.06 * abs(q.z);
	float slit = max(abs(line) - 0.92, 0.6 - q.x);
	float carved = max(g, -max(slit, -(g + 0.35)));
	r = both(r, vec2(carved, 5.0));
	r = both(r, vec2(max(g + 0.20, slit - 0.1), 6.0));
	float jaw = egg(q, vec3(1.9, -2.2, 0.0), vec3(3.3, 2.6, 3.2));
	jaw = groove(jaw, q.y + 1.55, 0.22, 0.2);
	r = both(r, vec2(jaw, 5.0));
	float can = drum(q, vec3(4.0, -1.9, 0.8), vec3(5.0, -1.45, 1.9), 1.45, 0.35);
	can = groove(can, length(q - vec3(5.0, -1.45, 1.9)) - 0.85, 0.2, 0.2);
	r = both(r, vec2(can, 7.0));
#ifdef ACE
	// 한쪽 눈에 덧댄 조준경. 앞으로 길게 나와서 옆에서도 보인다
	vec3 e0 = vec3(3.0, -5.0, 1.7);
	float tube = drum(q, e0, e0 + vec3(5.2, 0.0, 0.9), 2.25, 0.45);
	tube = groove(tube, abs(q.x - 5.6) - 0.35, 0.2, 0.25);
	r = both(r, vec2(tube, 3.0));
	r = both(r, vec2(egg(q, e0 + vec3(5.35, 0.0, 0.92), vec3(0.80, 1.80, 1.80)), 9.0));
#endif
	// 목
	r = both(r, vec2(limb(q, vec3(-0.3, -2.0, 0.0), vec3(-0.2, 0.9, 0.0), 3.2, 3.5), 8.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) {
		armor(q, RED, 0.5, worn, pit, col, shine);
		col = mix(col, vec3(0.10, 0.075, 0.085), smoothstep(-0.45, -0.75, dome(q)));     // 안쪽은 어둡다
	} else if (id < 2.5) hard(q, BONE, 0.44, worn, pit, col, shine);
	else if (id < 3.5) metal(q, BLACK * 1.8, worn, pit, col, shine);
	else if (id < 4.5) { col = GLASS; shine = 0.96; }
	else if (id < 5.5) {
		col = mix(vec3(0.070, 0.055, 0.070), vec3(0.125, 0.105, 0.12), smoothstep(-3.6, -2.8, q.y));
		shine = mix(0.94, 0.40, smoothstep(-3.6, -2.8, q.y));
	} else if (id < 6.5) {
		float line = q.y + 5.15 - 0.06 * abs(q.z);
		col = mix(EYE * vec3(1.0, 0.72, 0.66), CORE, smoothstep(0.8, 0.1, abs(line)));
		shine = 0.95;
		glow = 1.0;
	} else if (id < 7.5) metal(q, STEEL * 0.72, worn, pit, col, shine);
	else if (id < 8.5) cloth(q, BLACK * 0.9, worn, pit, col, shine);
	else { col = mix(EYE, vec3(0.95, 0.86, 1.0), 0.45); shine = 0.96; glow = 1.0; }
}
#endif

// ── 몸통. 위는 가슴, 아래는 골반 ──────────────────────────
#ifdef GUARD_TORSO
#define TURN (0.50 - bend)          // 굽힘 자리에 가슴이 돈 각도가 온다
float rib(vec3 q) {
	float d = egg(q, vec3(-0.1, -10.2, 0.0), vec3(6.2, 6.8, 6.1));
	return smin(d, limb(q, vec3(-0.1, -6.6, 0.0), vec3(-0.1, -1.4, 0.0), 5.1, 4.75), 1.8);
}

vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	vec3 b = toward(p, 0.50);
	float body = rib(a);
	float hips = egg(b, vec3(-0.1, 0.5, 0.0), vec3(5.0, 3.5, 5.2));
	float shirt = body - 0.40 * fold((a.y + 0.28 * a.x + 1.1 * cloudy(a * 0.35)) / 2.2) * smoothstep(-6.2, -4.6, a.y);
	vec2 r = vec2(smin(shirt, hips, 1.4), 1.0);
	// 가슴판. 두껍고 앞으로 나왔으며 아래쪽이 조금 들린다.
	float plate = max(body - 0.95, -(body - 0.15));
	plate = smax(plate, a.y + 5.9 - 0.10 * a.x, 0.45);
	plate = smax(plate, -15.6 - a.y, 0.6);
	plate = smax(plate, length(vec2(a.x * 0.9 + 3.6, a.y + 13.2)) * -1.0 + 3.4, 0.5);          // 팔이 드나드는 자리
	float front = slab(tilt(a, vec3(5.0, -11.0, 0.0), -0.14), vec3(5.7, -11.0, 0.0), vec3(2.7, 4.5, 4.5), 1.7);
	plate = smin(plate, front, 1.0);
	plate = groove(plate, a.z, 0.26, 0.34 * smoothstep(3.0, 5.0, a.x));
	r = both(r, vec2(plate, 2.0));
	// 배를 덮는 마디판 둘. 가슴판 밑에서 겹쳐 나온다.
	for (int i = 0; i < 2; i++) {
		float y = -5.3 + 1.75 * float(i);
		float lame = max(body - 0.72 + 0.14 * float(i), -(body - 0.05));
		lame = smax(lame, abs(a.y - y - 0.10 * a.x) - 1.15, 0.35);
		lame = smax(lame, 0.6 - a.x, 0.5);
		r = both(r, vec2(lame, 3.0));
	}
	// 등판과 옆구리를 조이는 끈
	float back_ = max(body - 0.80, -(body - 0.1));
	back_ = smax(smax(back_, a.x + 2.6, 0.5), max(a.y + 5.4, -15.2 - a.y), 0.5);
	r = both(r, vec2(back_, 3.0));
	r = both(r, vec2(smax(body - 0.62, abs(abs(a.y + 8.4) - 1.6) - 0.55, 0.25), 4.0));
	// 두꺼운 목깃
	vec3 c = tilt(a, vec3(0.0, -16.0, 0.0), 0.14);
	float collar = length(vec2(length(c.xz / vec2(4.1, 4.5)) * 4.3 - 4.3, (c.y + 15.9) * 0.70)) - 1.35;
	r = both(r, vec2(collar, 4.0));
	// 가슴판 앞섶의 주머니
	vec3 k = vec3(8.35, -8.7, 1.9);
	float box = slab(a, k, vec3(0.95, 1.55, 1.5), 0.4);
	box = min(box, slab(a, k + vec3(0.12, -0.95, 0.0), vec3(1.05, 0.72, 1.6), 0.32));
	r = both(r, vec2(box, 5.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) cloth(a, CLOTH, worn, pit, col, shine);
	else if (id < 2.5) armor(a, RED, 0.35, worn, pit, col, shine);
	else if (id < 3.5) armor(a, RED_DEEP, 0.3, worn, pit, col, shine);
	else if (id < 4.5) hard(a, BLACK, 0.28, worn, pit, col, shine);
	else { cloth(a, RED_DEEP * 0.72, worn, pit, col, shine); shine = 0.26; }
}
#endif

// ── 허리띠와 탄주머니와 짧은 옷단. 앞다리 위에 얹혀 엉덩이 관절을 덮는다 ──
#ifdef GUARD_BELT
const float TURN = 0.46;
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	float waist = limb(a, vec3(-0.1, -4.0, 0.0), vec3(-0.1, 0.0, 0.0), 4.95, 5.25);
	float turn = atan(a.z, a.x);
	float flare = length(a.xz / vec2(5.15 + 0.10 * (a.y + 2.0), 5.55 + 0.10 * (a.y + 2.0)));
	float skirt = (flare - 1.0) * 5.2 - 0.36 * fold(turn * 1.2 + 0.2 + 0.5 * cloudy(a * 0.3)) * smoothstep(-1.4, 1.6, a.y);
	float edge = a.y - 1.9 + 0.12 * a.x;
	float hemmed = smax(max(skirt, -(skirt + 0.9)), max(edge, -1.9 - a.y), 0.3);
	hemmed = smin(hemmed, hem(skirt + 0.3, edge, 0.40), 0.25);
	vec2 r = vec2(hemmed, 1.0);
	r = both(r, vec2(smax(waist - 0.45, abs(a.y + 2.3) - 1.15, 0.3), 2.0));
	r = both(r, vec2(slab(a, vec3(5.4, -2.3, 0.0), vec3(0.55, 1.05, 1.35), 0.3), 4.0));
	// 옆구리의 탄주머니 둘. 덮개를 누르는 끈이 있다.
	for (int i = 0; i < 2; i++) {
		vec3 q = toward(a, 0.42 * float(i) - 0.10);
		vec3 c = vec3(0.1, -1.2, 5.85);
		float box = slab(q, c, vec3(1.62, 2.35, 1.05), 0.45);
		box = min(box, slab(q, c + vec3(0.0, -1.35, 0.16), vec3(1.76, 1.00, 1.12), 0.36));
		r = both(r, vec2(box, 3.0));
		r = both(r, vec2(slab(q, c + vec3(0.0, -0.45, 1.12), vec3(0.34, 0.85, 0.20), 0.12), 4.0));
	}
	vec3 rear = toward(a - vec3(-4.3, -1.5, 3.2), 0.85);
	float bag = slab(rear, vec3(0.0), vec3(1.2, 1.9, 1.5), 0.6);
	bag = min(bag, slab(rear, vec3(0.0, -1.0, 0.0), vec3(1.32, 0.85, 1.62), 0.36));
	r = both(r, vec2(bag, 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) {
		cloth(a, CLOTH, worn, pit, col, shine);
		vec3 way = toward(n, TURN);
		col *= mix(1.0, 0.35, step(way.x * a.x + way.z * a.z, 0.0) * step(0.0, a.y));      // 반대쪽 자락의 안쪽은 어둡다
	} else if (id < 2.5) hard(a, BLACK, 0.32, worn, pit, col, shine);
	else if (id < 3.5) { cloth(a, STEEL * 0.74, worn, pit, col, shine); shine = 0.26; }
	else metal(a, STEEL * 1.1, worn, pit, col, shine);
}
#endif

// ── 등에 멘 무전기와 안테나 ───────────────────────────────
#ifdef GUARD_RADIO
const float TURN = 0.50;
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	vec3 c = vec3(-7.4, -9.4, 0.4);
	float box = slab(a, c, vec3(1.85, 4.5, 3.9), 0.75);
	box = groove(box, a.y + 11.6, 0.22, 0.24);
	box = groove(box, abs(a.y + 7.6) - 1.9, 0.18, 0.18 * smoothstep(3.0, 3.6, a.z));
	vec2 r = vec2(box, 1.0);
	r = both(r, vec2(slab(a, c + vec3(-0.2, -4.6, 0.0), vec3(1.3, 0.45, 2.4), 0.3), 2.0));
	r = both(r, vec2(smax(box - 0.24, abs(a.z - 0.4) - 0.6, 0.15), 2.0));
	// 다이얼 둘과 안테나 뿌리
	r = both(r, vec2(drum(a, vec3(-7.6, -12.9, 4.0), vec3(-7.6, -12.9, 4.85), 0.75, 0.2), 3.0));
	r = both(r, vec2(drum(a, vec3(-7.6, -10.6, 4.0), vec3(-7.6, -10.6, 4.7), 0.55, 0.2), 3.0));
	r = both(r, vec2(drum(a, vec3(-8.0, -13.4, 2.2), vec3(-8.15, -15.4, 2.2), 0.78, 0.25), 2.0));
	r = both(r, vec2(limb(a, vec3(-8.15, -15.2, 2.2), vec3(-9.1, -23.0, 2.2), 0.40, 0.27), 2.0));
	r = both(r, vec2(ball(a, vec3(-9.12, -23.2, 2.2), 0.55), 2.0));
	return r;
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, STEEL * 0.88, 0.44, worn, pit, col, shine);
	else if (id < 2.5) hard(p, BLACK, 0.30, worn, pit, col, shine);
	else metal(p, STEEL * 1.15, worn, pit, col, shine);
}
#endif

// ── 다리. opt.x 가 1 이면 먼 쪽 다리(정강이판이 어두운 붉은색이고 주머니가 없다) ──
#ifdef GUARD_LEG
const float TURN = 0.40;
float guard_plate(vec3 b) {
	// 무릎에서 정강이까지 한 장으로 덮는 판. 정강이를 따라 움직인다.
	vec3 q = toward(b, TURN);
	float d = limb(q, vec3(0.35, -0.8, 0.0), vec3(-0.05, 6.4, 0.0), 3.75, 2.75);
	d = max(d, -(d + 0.8));
	d = smax(d, 1.15 - q.x - 0.10 * q.y, 0.5);
	d = smax(d, max(-3.0 - q.y + 0.10 * q.z * q.z, q.y - 6.9 + 0.12 * q.z * q.z), 0.5);
	return groove(d, q.y - 1.5 - 0.06 * q.z * q.z, 0.24, 0.26);
}

vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(bend / 2.4, 0.0, 1.0);
	float thigh_ = limb(a, vec3(0.05, -11.2, 0.0), vec3(0.0, -0.6, 0.0), 4.10, 2.75);
	thigh_ = smin(thigh_, limb(a, vec3(-0.7, -9.6, 0.0), vec3(-0.4, -5.6, 0.0), 3.95, 3.25), 1.6);
	float shin_ = limb(b, vec3(0.0, 0.6, 0.0), vec3(-0.35, 9.2, 0.0), 2.75, 2.05);
	shin_ = smin(shin_, limb(b, vec3(-0.85, 2.4, 0.0), vec3(-0.85, 4.4, 0.0), 2.45, 2.25), 1.4);
	shin_ = smax(shin_, b.y - 7.4, 0.3);
	float inner = smoothstep(0.9, -1.8, p.x);
	float d = smin(thigh_, shin_, mix(1.8, 0.35, inner));
	float near = exp(-dot(p.xy, p.xy) / 19.0);
	d -= (0.18 + 0.44 * k) * fold(atan(p.y, -p.x) * 1.4 + 0.8 * cloudy(p * 0.4)) * inner * near;
	d -= 0.42 * drape(a, normalize(vec3(0.50, 0.82, 0.30)), 3.9, 2.0, 5.0) * smoothstep(-1.5, -4.5, a.y);
	d -= 0.46 * fold((b.y - 0.3 * b.x + 0.9 * cloudy(b * 0.4 + 2.0)) / 2.0) * smoothstep(2.4, 4.6, b.y);
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(guard_plate(b), 2.0));
	if (opt.x < 0.5) {
		// 허벅지에 두른 띠와 납작한 주머니
		r = both(r, vec2(band(thigh_, a.y + 7.2 - 0.10 * a.x, 0.75, 0.42), 3.0));
		float box = slab(a, vec3(-0.5, -6.0, 3.65), vec3(1.95, 2.2, 0.85), 0.5);
		box = min(box, slab(a, vec3(-0.5, -7.3, 3.80), vec3(2.1, 1.0, 0.92), 0.36));
		r = both(r, vec2(box, 4.0));
	}
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) {
		cloth(p, CLOTH, worn, pit, col, shine);
		col = mix(col, DUST * vec3(0.95, 0.72, 0.66), 0.34 * smoothstep(1.6, 7.4, b.y + 2.0 * (cloudy(p * 0.7) - 0.5)));
	} else if (id < 2.5) {
		// 무릎을 꿇고 쏘느라 가운데가 긁혔다
		if (opt.x < 0.5) hard(p, BONE, 0.46, worn, pit, col, shine);
		else armor(p, RED_DEEP, 0.4, worn, pit, col, shine);
		float rub = smoothstep(0.62, 0.80, cloudy(b * vec3(1.1, 3.2, 1.1) + 4.0)) * smoothstep(3.4, 0.4, abs(b.y + 0.2));
		col = mix(col, col * 0.62, rub * 0.7);
	} else if (id < 3.5) hard(p, BLACK * 1.2, 0.28, worn, pit, col, shine);
	else { cloth(p, CLOTH * 0.82, worn, pit, col, shine); shine = 0.2; }
}
#endif

// ── 장화 ──────────────────────────────────────────────────
#ifdef GUARD_BOOT
vec2 shape(vec3 p) {
	vec2 r = boot_form(p / 1.13);
	return vec2(r.x * 1.13, r.y);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) {
		hard(p, BLACK * 1.55, 0.36, worn, pit, col, shine);
		col = mix(col, DUST * 0.85, 0.40 * smoothstep(-0.8, 1.9, b.y + 1.6 * (cloudy(p * 0.8) - 0.5)));
	} else if (id < 2.5) {
		col = mix(vec3(0.085, 0.080, 0.090), DUST * 0.7, 0.35 * cloudy(p * 1.3));
		shine = 0.12;
	} else if (id < 3.5) hard(p, BLACK * 1.05, 0.40, worn, pit, col, shine);
	else hard(p, STEEL * 0.8, 0.5, worn, pit, col, shine);
}
#endif

// ── 소매 ──────────────────────────────────────────────────
#ifdef GUARD_SLEEVE
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(-bend / 2.5, 0.0, 1.0);
	float up = limb(a, vec3(0.0, -7.4, 0.0), vec3(0.0, -0.4, 0.0), 2.75, 2.30);
	float fore = limb(b, vec3(0.0, 0.3, 0.0), vec3(0.0, 6.2, 0.0), 2.45, 1.95);
	fore = smin(fore, limb(b, vec3(-0.15, 1.5, 0.0), vec3(-0.1, 2.9, 0.0), 2.50, 2.35), 0.8);
	float inner = smoothstep(-0.7, 1.4, p.x);
	float d = smin(up, fore, mix(1.4, 0.30, inner));
	d -= (0.12 + 0.26 * k) * fold(atan(p.y, p.x) * 1.15 + 0.6 * cloudy(p * 0.4)) * inner * exp(-dot(p.xy, p.xy) / 14.0);
	d -= 0.32 * drape(a, normalize(vec3(-0.45, 0.85, 0.25)), 3.0, 2.0, 6.0) * smoothstep(-0.8, -2.6, a.y);
	d -= 0.38 * fold((b.y + 0.4 * b.x + 0.8 * cloudy(b * 0.5 + 6.0)) / 2.2) * smoothstep(1.0, 3.0, b.y);
	vec2 r = vec2(d, 1.0);
	// 아래팔을 덮는 판과 팔꿈치 덧댐
	vec3 q = toward(b, -0.30);
	float vamb = limb(q, vec3(0.0, 0.8, 0.0), vec3(0.0, 5.6, 0.0), 2.95, 2.45);
	vamb = smax(smax(max(vamb, -(vamb + 0.65)), q.x + 0.25, 0.35), max(0.9 - q.y, q.y - 5.4), 0.35);
	r = both(r, vec2(groove(vamb, q.y - 3.0, 0.22, 0.22), 2.0));
	vec3 e = toward(p, -0.42);
	r = both(r, vec2(smax(egg(e, vec3(-0.4, 0.0, 0.0), vec3(2.65, 2.4, 2.2)), e.x + 1.05, 0.4), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) cloth(p, CLOTH * 1.08, worn, pit, col, shine);
	else if (id < 2.5) armor(p, RED, 0.45, worn, pit, col, shine);
	else hard(p, BLACK * 1.1, 0.32, worn, pit, col, shine);
}
#endif

// ── 들이받는 어깨판. 두 겹이고 노란 계급 줄 둘을 칠했다 ──
#ifdef GUARD_PAULDRON
const float TURN = 0.34;
#ifdef ACE
const float WIDE = 1.2;
#else
const float WIDE = 1.0;
#endif
vec2 shape(vec3 p) {
	vec3 q = tilt(toward(p / WIDE, TURN), vec3(0.0), -0.05);
	// 윗판. 위가 넓고 아래로 좁아지는 방패꼴이며 가운데에 세로로 꺾인 능선이 있다.
	float side = abs(q.x - 0.15) + 0.16 * (q.y + 0.4);
	float form = smax(egg(q, vec3(0.15, -0.6, -0.4), vec3(5.9, 5.9, 5.1)), side - 4.45, 0.9);
	form = smax(form, -4.45 - q.y + 0.045 * q.x * q.x, 0.9);
	form = smax(form, dot(q.yz - vec2(-3.2, 3.6), normalize(vec2(-0.62, 0.78))), 0.35);
	float cutd = q.y - 2.35;
	float top = smax(max(form, -(form + 1.0)), cutd, 0.35);
	top = smin(top, smax(form - 0.32, abs(cutd + 0.55) - 0.55, 0.3), 0.15);          // 아랫단을 두른 턱
	vec2 r = vec2(top, 1.0);
	// 아랫단. 밝은 판이 안쪽에서 한 겹 더 나온다. 윗판보다 좁고 밑이 곧다.
	float low = smax(egg(q, vec3(0.0, 0.4, -0.5), vec3(5.0, 6.4, 4.7)), abs(q.x) + 0.10 * (q.y - 2.0) - 3.35, 0.6);
	low = max(low, -(low + 0.8));
	low = smax(smax(low, q.y - 5.0 + 0.03 * q.x * q.x, 0.4), 1.2 - q.y, 0.3);
	low = groove(low, abs(q.x) - 1.55, 0.22, 0.22);
	r = both(r, vec2(low, 2.0));
#ifdef ACE
	// 뒤로 누우며 솟은 날. 어깨선이 뾰족해진다
	vec3 h = tilt(q, vec3(-1.0, -3.0, 0.6), 0.42);
	float fin = slab(h, vec3(-1.0, -6.0, 0.6), vec3(2.2, 3.6, 0.8), 0.35);
	fin = smax(fin, dot(h.xy - vec2(1.2, -6.2), normalize(vec2(0.82, -0.57))), 0.35);
	r = both(r, vec2(fin, 1.0));
#endif
	return vec2(r.x * WIDE, r.y);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = tilt(toward(p / WIDE, TURN), vec3(0.0), -0.05);
	glow = 0.0;
	if (id < 1.5) {
		armor(q, RED, 1.0, worn, pit, col, shine);
		// 노란 줄 둘. 스텐실로 뿌려 가장자리가 조금 흐리고 긁힌 자리에서 끊긴다.
		float slant = q.x + 0.20 * q.y;
		float bars_ = smoothstep(0.62, 0.50, abs(abs(slant - 0.25) - 1.10)) * smoothstep(1.85, 1.70, abs(q.y + 0.75)) * step(0.0, q.z);
		float scuffed = smoothstep(0.66, 0.72, cloudy(q * 1.9 + 21.0));
		col = mix(col, BAND, bars_ * (1.0 - 0.75 * scuffed));
		// 들이받을 때 앞이 긁힌다. 앞뒤로 길게 난 자국이다.
		float rub = smoothstep(0.60, 0.74, cloudy(q * vec3(0.8, 3.6, 1.6) + 14.0)) * smoothstep(0.6, 3.6, q.x);
		col = mix(col, BARE, rub * 0.65);
		shine = mix(shine, 0.66, rub * 0.6);
	} else hard(q, BONE, 0.46, worn, pit, col, shine);
}
#endif

// ── 장갑 낀 손 ────────────────────────────────────────────
#ifdef GUARD_HAND
vec2 shape(vec3 p) {
	vec2 r = hand_form(p / 1.08, freed(opt.x));
	return vec2(r.x * 1.08, r.y);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, BLACK * 1.15, 0.30, worn, pit, col, shine);
	else armor(p, RED_DEEP, 0.6, worn, pit, col, shine);
}
#endif

// ── 총. 짧고 두꺼운 기관단총. 총구가 (11, -1.9) 이다 ──
// 개머리판이 있는 묵직한 소총. 원점은 손잡이, 총열은 y -1.9, 총구는 x 14.5, 개머리 끝은 x -8.5 다(GuardRig 의 TIP 과 butt).
#ifdef GUARD_GUN
vec2 shape(vec3 p) {
	float body = slab(p, vec3(2.0, -1.95, 0.0), vec3(5.0, 1.45, 1.35), 0.4);
	body = smax(body, dot(p - vec3(-2.4, -0.3, 0.0), normalize(vec3(-0.50, 0.86, 0.0))), 0.3);
	body = groove(body, p.x - 1.9, 0.18, 0.2);
	body = max(body, -slab(p, vec3(4.6, -2.2, 1.45), vec3(1.5, 0.45, 0.35), 0.1));
	vec2 r = vec2(body, 1.0);
	// 위쪽 손잡이 겸 조준틀
	r = both(r, vec2(slab(p, vec3(1.2, -4.05, 0.0), vec3(2.9, 0.42, 0.55), 0.25), 2.0));
	r = both(r, vec2(slab(p, vec3(-1.3, -3.6, 0.0), vec3(0.42, 0.65, 0.5), 0.15), 2.0));
	r = both(r, vec2(slab(p, vec3(3.6, -3.6, 0.0), vec3(0.42, 0.65, 0.5), 0.15), 2.0));
	// 개머리와 손잡이
	float stock = slab(p, vec3(-5.3, -0.85, 0.0), vec3(3.0, 2.05, 0.95), 0.4);
	stock = smax(stock, dot(p - vec3(-3.2, -0.6, 0.0), normalize(vec3(0.42, 0.91, 0.0))), 0.35);
	stock = groove(stock, abs(p.x + 7.35) - 0.02, 0.15, 0.18);
	r = both(r, vec2(stock, 2.0));
	r = both(r, vec2(slab(p, vec3(-8.1, -0.75, 0.0), vec3(0.42, 2.2, 1.05), 0.34), 3.0));
	r = both(r, vec2(slab(tilt(p, vec3(-0.4, 1.4, 0.0), 0.28), vec3(-0.4, 1.5, 0.0), vec3(0.95, 2.1, 0.8), 0.45), 2.0));
	float ring_ = abs(slab(p, vec3(1.5, 0.35, 0.0), vec3(1.25, 0.85, 0.3), 0.5)) - 0.18;
	r = both(r, vec2(max(ring_, abs(p.z) - 0.36), 2.0));
	// 길고 굽은 탄창
	float mag = slab(tilt(p, vec3(4.0, 1.6, 0.0), -0.14 - 0.03 * p.y), vec3(4.05, 2.2, 0.0), vec3(1.15, 3.35, 0.82), 0.35);
	mag = groove(mag, abs(fract(p.y / 1.3) - 0.5) - 0.04, 0.16, 0.14);
	r = both(r, vec2(mag, 3.0));
	// 받치는 손이 쥐는 덮개, 구멍 뚫린 총열 덮개, 가늠쇠, 총구
	float fore_ = slab(p, vec3(8.7, -1.75, 0.0), vec3(2.1, 1.25, 1.2), 0.42);
	fore_ = groove(fore_, abs(fract(p.x / 1.05) - 0.5) - 0.05, 0.17, 0.17);
	r = both(r, vec2(fore_, 2.0));
	float jacket = drum(p, vec3(10.5, -1.9, 0.0), vec3(13.4, -1.9, 0.0), 0.98, 0.25);
	for (int i = 0; i < 3; i++) {
		jacket = max(jacket, -drum(p, vec3(11.15 + 0.85 * float(i), -1.9, 0.6), vec3(11.15 + 0.85 * float(i), -1.9, 1.6), 0.31, 0.08));
	}
	r = both(r, vec2(jacket, 3.0));
	r = both(r, vec2(slab(p, vec3(12.9, -3.3, 0.0), vec3(0.26, 0.85, 0.3), 0.12), 2.0));
	r = both(r, vec2(drum(p, vec3(13.1, -1.9, 0.0), vec3(14.5, -1.9, 0.0), 0.74, 0.15), 3.0));
	r = both(r, vec2(drum(p, vec3(14.3, -1.9, 0.0), vec3(14.55, -1.9, 0.0), 0.42, 0.05), 4.0));
#ifdef ACE
	// 길게 뺀 총열과 소염기, 위에 얹은 조준경, 총열 밑의 조준 장치
	r = both(r, vec2(drum(p, vec3(13.0, -1.9, 0.0), vec3(20.6, -1.9, 0.0), 0.66, 0.12), 3.0));
	r = both(r, vec2(drum(p, vec3(20.0, -1.9, 0.0), vec3(22.4, -1.9, 0.0), 1.10, 0.2), 2.0));
	r = both(r, vec2(drum(p, vec3(-1.8, -5.8, 0.0), vec3(5.6, -5.8, 0.0), 1.30, 0.3), 2.0));
	r = both(r, vec2(drum(p, vec3(4.4, -5.8, 0.0), vec3(6.6, -5.8, 0.0), 1.75, 0.25), 3.0));
	r = both(r, vec2(egg(p, vec3(6.7, -5.8, 0.0), vec3(0.45, 1.35, 1.35)), 5.0));
	r = both(r, vec2(slab(p, vec3(15.4, -0.45, 0.0), vec3(1.8, 0.72, 0.6), 0.2), 2.0));
	r = both(r, vec2(ball(p, vec3(17.3, -0.45, 0.0), 0.50), 5.0));
#endif
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, STEEL * 0.66, 0.48, worn, pit, col, shine);
	else if (id < 2.5) hard(p, BLACK * 0.95, 0.32, worn, pit, col, shine);
	else if (id < 3.5) { metal(p, STEEL * 0.62, worn * 0.7, pit, col, shine); shine = 0.63; }
	else if (id < 4.5) { col = vec3(0.01); shine = 0.1; }
	else { col = mix(EYE, vec3(0.95, 0.86, 1.0), 0.35); shine = 0.95; glow = 1.0; }
}
#endif
