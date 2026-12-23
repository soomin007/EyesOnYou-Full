// 호출병의 부품. 올리브색 면 군복, 테가 벌어진 철모와 드러난 턱, 제 등보다 큰 무전기, 전화 수화기와 꼬인 선.
// 싸우는 사람이 아니므로 갑옷이 없고 얼굴이 보인다. 호박색 빛은 눈 앞의 창과 무전기의 창과 안테나 끝에만 쓴다.
// 치수는 scripts/gfx/actors/CallerRig.gd 와 같다. 재질과 손과 장화는 human_parts.gdshaderinc 에 있다.

#include "res://tools/bake/human_parts.gdshaderinc"

const vec3 OLIVE = vec3(0.445, 0.490, 0.245);
const vec3 OLIVE_DEEP = vec3(0.382, 0.418, 0.212);
const vec3 BLACK = vec3(0.205, 0.212, 0.180);
const vec3 RADIO = vec3(0.575, 0.610, 0.455);
const vec3 RADIO_DARK = vec3(0.180, 0.192, 0.155);
const vec3 SKIN = vec3(0.920, 0.700, 0.560);
const vec3 AMBER = vec3(1.0, 0.640, 0.220);
const vec3 ZINC = vec3(0.640, 0.650, 0.600);

// 당겨져 선 좁은 마루와 그 사이의 넓은 골. u 가 1 늘 때마다 마루가 하나다.
float crease(float u) {
	return pow(1.0 - abs(sin(u * 3.14159)), 1.6);
}

// 한쪽으로 길게 뻗다가 끊기는 구김. dir 로 가로지르고 gap 이 간격이다.
float crumple(vec3 p, vec3 dir, float gap, float bent, float seed) {
	float w = (cloudy(p * 0.20 + seed) - 0.5) * bent;
	float on = smoothstep(0.32, 0.58, cloudy(p * 0.21 + seed * 1.7 + 11.0));
	return crease(dot(p, dir) / gap + w) * on;
}

// 오래 입은 면 군복. 볕에 바랜 자리와 땀이 밴 자리가 있고, low 가 1(아래)로 갈수록 흙이 묻는다.
void drill(vec3 p, vec3 base, float low, float worn, float pit, inout vec3 col, inout float shine) {
	cloth(p, base, worn, pit, col, shine);
	float bleached = smoothstep(0.50, 0.74, cloudy(p * vec3(0.42, 0.34, 0.42) + 12.0));
	col = mix(col, col * vec3(1.10, 1.08, 1.12) + 0.022, bleached * 0.7);
	float damp = smoothstep(0.58, 0.74, cloudy(p * vec3(0.40, 0.26, 0.40) + 77.0));
	col *= 1.0 - 0.20 * damp;
	col = mix(col, DUST * vec3(1.06, 1.00, 0.84), 0.42 * smoothstep(0.35, 1.0, low + 0.5 * (cloudy(p * 0.65) - 0.5)));
}

// ── 머리. 테가 벌어진 철모, 귀를 덮은 수신기, 한쪽 눈 앞의 창, 드러난 턱 ─
#ifdef CALLER_HEAD
const float TURN = 0.55;
float skull(vec3 q) {
	float f = egg(q, vec3(0.2, -5.4, 0.0), vec3(4.5, 5.0, 4.1));
	f = smin(f, egg(q, vec3(1.9, -2.2, 0.0), vec3(2.95, 2.75, 2.8)), 1.2);
	return smin(f, limb(q, vec3(-0.9, -1.8, 0.0), vec3(-1.0, 2.0, 0.0), 2.6, 2.9), 1.0);
}

float lip_of(vec3 q) {
	return q.y + 5.10 + 0.13 * q.x;         // 철모의 아래 둘레. 앞이 조금 들려 얼굴이 보인다
}

float shell_of(vec3 q) {
	return egg(q, vec3(0.0, -5.2, 0.0), vec3(6.15, 6.5, 5.75)) - 0.42 * smoothstep(1.5, 0.0, -lip_of(q));
}

vec2 shape(vec3 p) {
	vec3 q = toward(p, TURN);
	float f = skull(q);
	f = smin(f, egg(tilt(q, vec3(4.7, -3.6, 0.0), 0.30), vec3(4.75, -3.4, 0.0), vec3(0.90, 1.45, 0.75)), 0.55);
	f = smin(f, egg(q, vec3(4.20, -1.55, 0.0), vec3(0.75, 0.42, 1.10)), 0.35);
	f = smin(f, egg(q, vec3(4.10, -0.75, 0.0), vec3(0.72, 0.42, 0.95)), 0.35);
	f = groove(f, q.y + 1.15, 0.16, 0.20 * smoothstep(3.2, 3.8, q.x));
	vec2 r = vec2(f, 1.0);
	// 철모와 말아 접은 테, 둘레에 끼운 고무띠
	float dome = shell_of(q);
	float lip = lip_of(q);
	float hat = smax(max(dome, -(dome + 0.9)), lip, 0.25);
	hat = smin(hat, hem(dome + 0.25, lip - 0.05, 0.42), 0.25);
	r = both(r, vec2(hat, 2.0));
	r = both(r, vec2(band(dome, lip + 1.95, 0.55, 0.20), 3.0));
	// 턱끈
	float strap = smax(f - 0.24, abs(dot(q - vec3(0.2, -3.6, 0.0), vec3(0.78, -0.62, 0.0))) - 0.40, 0.12);
	r = both(r, vec2(smax(strap, -3.2 - q.y, 0.2), 3.0));
	// 귀를 덮은 수신기
	vec3 c = vec3(0.1, -3.7, 3.5);
	r = both(r, vec2(drum(q, c, c + vec3(-0.1, 0.0, 2.1), 2.35, 0.65), 4.0));
	r = both(r, vec2(drum(q, c + vec3(-0.1, 0.0, 1.9), c + vec3(-0.1, 0.0, 2.45), 1.30, 0.25), 5.0));
	// 눈 앞의 창. 테는 두 눈을 모두 가리고 빛은 가까운 쪽에만 있다.
	float g = egg(q, vec3(0.4, -4.9, 0.0), vec3(4.75, 4.4, 4.35));
	float frame = smax(abs(q.y + 4.50) - 1.45, 0.9 - q.x, 0.3);
	r = both(r, vec2(smax(g - 0.60, frame, 0.40), 6.0));
	float pane = smax(abs(q.y + 4.50) - 0.86, abs(q.z - 1.0) - 2.7, 0.35);
	r = both(r, vec2(max(max(g - 0.75, pane), 0.9 - q.x), 7.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) {
		col = SKIN * (0.95 + 0.10 * cloudy(q * 0.9 + 3.0));
		// 볕에 그을린 콧등과 볼, 깎은 수염 자국, 목의 그늘
		col = mix(col, col * vec3(1.04, 0.84, 0.76), 0.55 * smoothstep(2.4, 0.8, length(q - vec3(4.2, -3.1, 1.0))));
		float beard = smoothstep(-2.6, -0.9, q.y) * smoothstep(-0.6, 1.6, q.x) * smoothstep(1.4, 0.4, q.y);
		col = mix(col, col * vec3(0.74, 0.76, 0.80), 0.50 * beard);
		col = mix(col, col * vec3(0.55, 0.40, 0.36), pit * 0.6);
		shine = 0.24;
	} else if (id < 2.5) painted(q, OLIVE * 0.96, 0.25, 0.22, worn, pit, col, shine);
	else if (id < 3.5) hard(q, BLACK * vec3(1.15, 1.05, 0.95), 0.22, worn, pit, col, shine);
	else if (id < 4.5) hard(q, BLACK * 0.80, 0.34, worn, pit, col, shine);
	else if (id < 5.5) painted(q, RADIO, 0.2, 0.2, worn, pit, col, shine);
	else if (id < 6.5) hard(q, BLACK * 0.62, 0.38, worn, pit, col, shine);
	else {
		col = mix(vec3(1.0, 0.80, 0.50), AMBER * vec3(1.0, 0.92, 0.82), smoothstep(0.1, 0.85, abs(q.y + 4.50)));
		shine = 0.95;
		glow = 1.0;
	}
}
#endif

// ── 몸통. 면 저고리와 무전기를 멘 띠, 가슴 주머니 ─────────
#ifdef CALLER_TORSO
const float TURN = 0.42;
vec2 shape(vec3 p) {
	vec3 a = toward(vec3(r2(bend * 0.5) * p.xy, p.z), TURN);
	vec3 b = toward(vec3(r2(-bend * 0.5) * p.xy, p.z), TURN);
	float body = egg(a, vec3(0.2, -8.7, 0.0), vec3(5.0, 5.6, 4.9));
	body = smin(body, limb(a, vec3(0.0, -5.2, 0.0), vec3(-0.1, -1.2, 0.0), 4.45, 4.15), 1.8);
	body = smin(body, limb(a, vec3(-0.2, -11.8, -3.2), vec3(-0.2, -11.8, 3.2), 2.35, 2.35), 1.6);
	float hips = egg(b, vec3(0.0, 0.2, 0.0), vec3(4.5, 3.3, 4.5));
	float d = body - 0.50 * crumple(a, normalize(vec3(-0.66, 0.70, 0.25)), 3.0, 2.0, 5.0);
	d -= 0.42 * crease((a.y - 0.30 * a.x + 1.3 * cloudy(a * 0.4)) / 2.3) * smoothstep(-6.4, -4.4, a.y);
	hips -= 0.36 * crumple(b, normalize(vec3(0.75, 0.55, 0.3)), 2.7, 1.8, 8.0);
	vec2 r = vec2(smin(d, hips, 1.0), 1.0);
	// 세운 깃. 앞이 벌어져 있다.
	float ring = length((a.xz - vec2(0.1, 0.0)) / vec2(3.7, 3.4)) * 3.55 - 3.35 - 0.16 * (a.y + 14.0);
	float collar = smax(max(ring, -(ring + 0.8)), abs(a.y + 14.2 - 0.22 * a.x) - 1.35, 0.4);
	r = both(r, vec2(smax(collar, 0.8 - abs(a.z) - 0.4 * (2.4 - a.x), 0.2), 1.0));
	// 앞여밈과 단추, 가슴 주머니
	d = body;
	r = both(r, vec2(smax(band(d - 0.10, a.z + 0.1, 0.70, 0.30), max(1.0 - a.x, a.y + 1.8), 0.2), 1.0));
	vec3 k = toward(a, -0.72);
	r = both(r, vec2(slab(k, vec3(4.75, -7.4, 0.0), vec3(0.75, 1.75, 1.55), 0.4), 4.0));
	r = both(r, vec2(slab(k, vec3(4.95, -8.9, 0.0), vec3(0.80, 0.62, 1.75), 0.3), 4.0));
	// 무전기를 멘 띠. 어깨를 넘어와 겨드랑이 밑으로 돌아간다.
	float down = smax(band(body - 0.35, abs(a.z) - 2.75 - 0.05 * (a.y + 11.0), 0.80, 0.42), a.y + 6.2, 0.3);
	r = both(r, vec2(smax(down, -2.2 - a.x, 0.3), 2.0));
	float under = band(body - 0.30, dot(a - vec3(2.4, -6.0, 0.0), normalize(vec3(-0.42, 0.90, 0.0))), 0.72, 0.42);
	r = both(r, vec2(smax(under, a.x - 2.9, 0.3), 2.0));
	r = both(r, vec2(slab(toward(a, -0.86), vec3(5.3, -6.3, 0.0), vec3(0.40, 0.85, 1.05), 0.2), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) drill(a, OLIVE, 0.0, worn, pit, col, shine);
	else if (id < 2.5) hard(a, BLACK * 0.95, 0.18, worn, pit, col, shine);
	else if (id < 3.5) metal(a, ZINC, worn, pit, col, shine);
	else drill(a, OLIVE * 0.92, 0.0, worn, pit, col, shine);
}
#endif

// ── 허리띠와 저고리 자락. 자락이 허벅지 위를 덮는다 ───────
#ifdef CALLER_BELT
const float TURN = 0.42;
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	float turn = atan(a.z, a.x);
	float round_ = length(a.xz / vec2(1.0, 1.02)) - 4.85;
	float flare = round_ - 0.05 - 0.17 * (a.y + 0.4);
	flare -= 0.42 * crease(turn * 1.7 + 0.9 * cloudy(a * 0.3)) * smoothstep(-0.4, 2.4, a.y);
	float edge = a.y - 2.7 - 0.30 * sin(turn * 2.3 + 0.8);
	float skirt = smax(max(flare, -(flare + 0.8)), max(edge, -1.4 - a.y), 0.2);
	skirt = smin(skirt, hem(flare + 0.25, edge, 0.34), 0.25);
	vec2 r = vec2(skirt * 0.85, 1.0);
	r = both(r, vec2(smax(max(round_ - 0.25, -(round_ + 0.9)), abs(a.y + 1.3 + 0.05 * a.x) - 1.0, 0.25), 2.0));
	r = both(r, vec2(slab(a, vec3(5.20, -1.5, 0.0), vec3(0.5, 0.95, 1.15), 0.25), 3.0));
	// 연장 주머니
	vec3 q = toward(a, -1.72);
	r = both(r, vec2(slab(q, vec3(5.7, 0.7, 0.0), vec3(1.10, 1.95, 1.60), 0.5), 4.0));
	r = both(r, vec2(slab(q, vec3(6.0, -0.6, 0.0), vec3(1.05, 0.80, 1.72), 0.35), 4.0));
	r = both(r, vec2(slab(q, vec3(6.98, 0.2, 0.0), vec3(0.22, 0.32, 0.36), 0.1), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) drill(a, OLIVE * 1.02, 0.35 * smoothstep(0.0, 3.0, a.y), worn, pit, col, shine);
	else if (id < 2.5) hard(a, BLACK * 0.95, 0.20, worn, pit, col, shine);
	else if (id < 3.5) metal(a, ZINC, worn, pit, col, shine);
	else drill(a, OLIVE_DEEP * 0.92, 0.2, worn, pit, col, shine);
}
#endif

// ── 등에 진 무전기. 위는 조작판, 아래는 전지함이다 ────────
// 창의 불빛은 부를 때마다 밝아지므로 게임에서 얹는다.
#ifdef CALLER_RADIO
const vec3 C = vec3(-9.3, -8.0, 4.2);
vec2 shape(vec3 p) {
	vec3 q = toward(p - C, 0.20) + C;
	float d = slab(q, vec3(-9.3, -8.0, 0.0), vec3(5.60, 9.55, 4.2), 0.85);
	d = max(d, -slab(q, vec3(-9.5, -12.6, 4.7), vec3(4.25, 3.35, 1.45), 0.6));
	d = groove(d, q.y + 7.9, 0.30, 0.40);
	// 전지함의 숨구멍 넷
	for (int i = 0; i < 4; i++) {
		float y = -5.5 + 1.75 * float(i);
		d = max(d, -slab(q, vec3(-10.4, y, 4.3), vec3(3.0, 0.42, 0.75), 0.3));
	}
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(slab(q, vec3(-9.5, -12.6, 3.0), vec3(4.1, 3.2, 0.30), 0.2), 2.0));
	// 창의 테, 큰 손잡이 둘, 눌러 켜는 단추
	float bezel = slab(q, vec3(-11.1, -13.5, 3.5), vec3(2.15, 1.55, 0.45), 0.3);
	bezel = max(bezel, -slab(q, vec3(-11.1, -13.5, 4.1), vec3(1.70, 1.10, 0.45), 0.15));
	r = both(r, vec2(bezel, 1.0));
	r = both(r, vec2(slab(q, vec3(-11.1, -13.5, 3.45), vec3(1.70, 1.10, 0.25), 0.1), 5.0));
	vec3 k = q - vec3(-7.25, -13.7, 3.3);
	float knob = drum(k, vec3(0.0), vec3(0.0, 0.0, 1.8), 1.25, 0.35);
	r = both(r, vec2(groove(knob, max(abs(k.x + 0.35 * k.y) - 0.05, k.y), 0.20, 0.30), 6.0));
	r = both(r, vec2(drum(q, vec3(-7.25, -10.9, 3.3), vec3(-7.25, -10.9, 4.8), 0.92, 0.3), 6.0));
	r = both(r, vec2(drum(q, vec3(-10.0, -10.7, 3.3), vec3(-10.0, -10.7, 4.2), 0.55, 0.15), 4.0));
	r = both(r, vec2(drum(q, vec3(-12.0, -10.7, 3.3), vec3(-12.0, -10.7, 4.2), 0.55, 0.15), 6.0));
	// 위아래를 잠근 걸쇠
	r = both(r, vec2(slab(q, vec3(-13.2, -7.9, 4.3), vec3(0.70, 1.30, 0.40), 0.2), 3.0));
	r = both(r, vec2(slab(q, vec3(-6.4, -7.9, 4.3), vec3(0.70, 1.30, 0.40), 0.2), 3.0));
	// 꼭대기의 안테나 받침과 들고 다니는 손잡이
	r = both(r, vec2(slab(q, vec3(-10.0, -18.0, 0.0), vec3(1.9, 1.15, 2.2), 0.4), 2.0));
	r = both(r, vec2(drum(q, vec3(-10.0, -20.0, 0.0), vec3(-10.0, -18.6, 0.0), 1.05, 0.3), 2.0));
	float bar = min(limb(q, vec3(-7.4, -17.4, 0.6), vec3(-7.1, -18.9, 0.6), 0.50, 0.50), limb(q, vec3(-7.1, -18.9, 0.6), vec3(-4.6, -18.9, 0.6), 0.62, 0.62));
	r = both(r, vec2(bar, 2.0));
	// 상자를 지게에 묶은 띠
	r = both(r, vec2(smax(slab(q, vec3(-9.3, -8.0, 0.0), vec3(5.60, 9.55, 4.2), 0.85) - 0.34, abs(q.y - 0.05) - 0.62, 0.15), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = toward(p - C, 0.20) + C;
	glow = 0.0;
	if (id < 1.5) {
		painted(q, q.y > -7.9 ? RADIO * 0.88 : RADIO, 0.45, 0.24, worn, pit, col, shine);
		col *= 1.0 - 0.26 * smoothstep(-3.0, 1.4, q.y + 2.0 * (cloudy(q * 0.7) - 0.5));
		// 전지함의 바랜 명판
		float plate = max(abs(q.x + 5.75) - 0.75, abs(q.y + 3.3) - 1.5);
		if (q.z > 3.9 && plate < 0.0) col = vec3(0.68, 0.67, 0.55) * (0.88 + 0.2 * cloudy(q * 2.0));
	} else if (id < 2.5) hard(q, RADIO_DARK, 0.30, worn, pit, col, shine);
	else if (id < 3.5) hard(q, ZINC * 0.92, 0.48, worn, pit, col, shine);
	else if (id < 4.5) hard(q, vec3(0.72, 0.70, 0.58), 0.34, worn, pit, col, shine);
	else if (id < 5.5) { col = vec3(0.115, 0.080, 0.040); shine = 0.92; }
	else hard(q, ZINC * 0.78, 0.36, worn, pit, col, shine);
}
#endif

// ── 안테나. 원점이 끝이고 아래로 내려가 무전기에 꽂힌다 ───
#ifdef CALLER_WHIP
vec2 shape(vec3 p) {
	vec2 r = vec2(limb(p, vec3(0.0, 0.6, 0.0), vec3(0.0, 13.0, 0.0), 0.40, 0.46), 1.0);
	r = both(r, vec2(limb(p, vec3(0.0, 12.6, 0.0), vec3(0.0, 27.0, 0.0), 0.62, 0.72), 2.0));
	r = both(r, vec2(drum(p, vec3(0.0, 12.0, 0.0), vec3(0.0, 13.6, 0.0), 0.88, 0.2), 1.0));
	r = both(r, vec2(drum(p, vec3(0.0, -0.4, 0.0), vec3(0.0, 1.6, 0.0), 0.85, 0.3), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) metal(p, ZINC * 1.15, worn, pit, col, shine);
	else hard(p, vec3(0.420, 0.440, 0.350), 0.32, worn, pit, col, shine);
}
#endif

// ── 다리. 주머니 달린 바지, 무릎에 덧댄 천. 바짓단은 장화 위로 부푼다 ─
#ifdef CALLER_LEG
const float TURN = 0.40;
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(bend / 2.4, 0.0, 1.0);
	float thigh_ = limb(a, vec3(0.1, -10.0, 0.0), vec3(0.0, -0.4, 0.0), 3.05, 2.45);
	float shin_ = limb(b, vec3(0.0, 0.4, 0.0), vec3(-0.25, 6.4, 0.0), 2.45, 2.15);
	shin_ = smin(shin_, limb(b, vec3(-0.6, 1.6, 0.0), vec3(-0.5, 3.2, 0.0), 2.45, 2.30), 1.0);
	shin_ = smin(shin_, egg(b, vec3(-0.25, 5.5, 0.0), vec3(2.75, 1.7, 2.7)), 0.8);
	shin_ = smax(shin_, b.y - 6.9, 0.5);
	float inner = smoothstep(0.8, -1.6, p.x);
	float near = exp(-dot(p.xy, p.xy) / 15.0);
	float d = smin(thigh_, shin_, mix(1.5, 0.30, inner));
	d -= (0.22 + 0.44 * k) * crease(atan(p.y, -p.x) * 1.2 + 0.9 * cloudy(p * 0.45)) * inner * near;
	d -= 0.46 * crumple(a, normalize(vec3(0.72, 0.62, 0.30)), 2.9, 2.0, 3.0) * smoothstep(-0.6, -2.4, a.y);
	d -= 0.34 * crease((b.y + 0.35 * b.x + 0.8 * cloudy(b * 0.5)) / 1.7) * smoothstep(1.6, 2.8, b.y);
	d = max(d, -limb(b, vec3(-0.2, 5.4, 0.0), vec3(-0.2, 9.0, 0.0), 1.5, 1.7));
	vec2 r = vec2(d, 1.0);
	// 허벅지 옆의 큰 주머니
	vec3 q = toward(a, 0.35);
	r = both(r, vec2(slab(q, vec3(-0.3, -5.6, 2.55), vec3(1.85, 1.95, 0.75), 0.5), 2.0));
	r = both(r, vec2(slab(q, vec3(-0.3, -7.2, 2.70), vec3(2.00, 0.72, 0.80), 0.35), 2.0));
	// 무릎에 덧댄 천. 바지 겉을 따라 붙고 가장자리만 도드라진다.
	vec3 m = toward(p, TURN);
	vec2 w = abs(vec2(m.y - 0.4, m.z)) - vec2(3.0, 2.3) + 1.2;
	float side = max(length(max(w, vec2(0.0))) + min(max(w.x, w.y), 0.0) - 1.2, 0.5 - m.x);
	r = both(r, vec2(smax(smin(thigh_, shin_, 1.5) - 0.42, side, 0.35), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) drill(p, OLIVE_DEEP * 1.12, 0.50 * smoothstep(-1.0, 6.5, b.y), worn, pit * 0.7, col, shine);
	else if (id < 2.5) drill(p, OLIVE_DEEP * 1.06, 0.0, worn, pit, col, shine);
	else drill(p, OLIVE * 1.14, 0.35, worn, pit, col, shine);
}
#endif

// ── 장화 ──────────────────────────────────────────────────
#ifdef CALLER_BOOT
vec2 shape(vec3 p) {
	vec2 r = boot_form(p / 1.02);
	return vec2(r.x * 1.02, r.y);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) {
		hard(p, vec3(0.335, 0.325, 0.275), 0.34, worn, pit, col, shine);
		col = mix(col, DUST * vec3(1.05, 1.00, 0.86), 0.44 * smoothstep(-0.8, 1.9, b.y + 1.6 * (cloudy(p * 0.8) - 0.5)));
	} else if (id < 2.5) {
		col = mix(vec3(0.085, 0.082, 0.075), DUST * 0.7, 0.35 * cloudy(p * 1.3));
		shine = 0.12;
	} else if (id < 3.5) hard(p, vec3(0.250, 0.242, 0.205), 0.38, worn, pit, col, shine);
	else hard(p, ZINC * 0.8, 0.44, worn, pit, col, shine);
}
#endif

// ── 소매. 단추로 여민 소매 끝이 장갑을 덮는다 ─────────────
#ifdef CALLER_SLEEVE
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(-bend / 2.5, 0.0, 1.0);
	float up = limb(a, vec3(0.0, -6.4, 0.0), vec3(0.0, -0.4, 0.0), 2.65, 2.10);
	float fore = limb(b, vec3(0.0, 0.3, 0.0), vec3(0.0, 5.0, 0.0), 2.15, 1.85);
	float inner = smoothstep(-0.7, 1.3, p.x);
	float d = smin(up, fore, mix(1.3, 0.28, inner));
	d -= (0.20 + 0.38 * k) * crease(atan(p.y, p.x) * 1.1 + 0.7 * cloudy(p * 0.5)) * inner * exp(-dot(p.xy, p.xy) / 12.0);
	d -= 0.44 * crumple(a, normalize(vec3(-0.70, 0.64, 0.25)), 2.7, 1.8, 2.0) * smoothstep(-0.4, -1.6, a.y);
	d -= 0.26 * crease((b.y - 0.45 * b.x + 0.7 * cloudy(b * 0.6)) / 1.7) * smoothstep(0.6, 1.6, b.y) * smoothstep(4.2, 3.4, b.y);
	d = smax(d, b.y - 4.0, 0.3);
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(smax(max(fore - 0.22, -(fore + 0.8)), abs(b.y - 4.55) - 0.95, 0.30), 2.0));
	r = both(r, vec2(ball(b, vec3(0.5, 4.6, 2.05), 0.38), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) drill(p, OLIVE * 1.08, 0.0, worn, pit, col, shine);
	else if (id < 2.5) drill(p, OLIVE * 0.98, 0.1, worn, pit, col, shine);
	else metal(p, ZINC, worn, pit, col, shine);
}
#endif

// ── 장갑. opt.x 0 은 수화기를 쥔 주먹, 3 은 빈손 ───────────
#ifdef CALLER_HAND
vec2 shape(vec3 p) {
	if (opt.x > 2.5) return hand_form(p, 3.0);
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float tube = limb(a, vec3(0.0, -3.0, 0.0), vec3(0.0, -0.2, 0.0), 1.95, 1.60);
	float cuff = smin(smax(tube, -2.7 - a.y, 0.25), hem(tube, a.y + 2.5, 0.38), 0.25);
	// 수화기 손잡이를 세로로 쥔 주먹
	float palm = slab(b, vec3(0.05, 0.15, 0.55), vec3(1.35, 1.90, 0.95), 0.65);
	palm = smin(palm, ball(b, vec3(-0.3, -0.1, 0.4), 1.40), 0.8);
	for (int i = 0; i < 4; i++) {
		float y = -1.25 + 0.90 * float(i);
		palm = smin(palm, finger(b, vec3(0.75, y, 1.45), vec3(2.15 - 0.10 * float(i), y + 0.05, 1.10), vec3(2.20 - 0.10 * float(i), y + 0.10, -0.4), 0.55), 0.14);
	}
	palm = smin(palm, finger(b, vec3(-0.3, -1.1, 1.2), vec3(0.6, -2.1, 1.45), vec3(1.7, -2.25, 1.0), 0.55), 0.2);
	return vec2(smin(cuff, palm, 0.7), 1.0);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, BLACK * 1.10, 0.30, worn, pit, col, shine);
	else hard(p, BLACK * 0.9, 0.30, worn, pit, col, shine);
}
#endif

// ── 수화기. 듣는 쪽과 말하는 쪽이 얼굴(-x)을 본다 ─────────
#ifdef CALLER_HANDSET
vec2 shape(vec3 p) {
	float grip = limb(p, vec3(0.35, -3.6, 0.0), vec3(0.35, 3.6, 0.0), 1.05, 1.05);
	grip = smin(grip, limb(p, vec3(0.2, -4.1, 0.0), vec3(-0.6, -4.4, 0.0), 1.12, 1.18), 0.6);
	grip = smin(grip, limb(p, vec3(0.2, 4.1, 0.0), vec3(-0.6, 4.4, 0.0), 1.12, 1.18), 0.6);
	vec2 r = vec2(grip, 1.0);
	float ear = drum(p, vec3(-2.7, -4.4, 0.0), vec3(-0.5, -4.4, 0.0), 2.30, 0.50);
	float mouth = drum(p, vec3(-3.0, 4.4, 0.0), vec3(-0.5, 4.4, 0.0), 2.40, 0.50);
	r = both(r, vec2(groove(ear, p.x + 1.85, 0.18, 0.20), 1.0));
	r = both(r, vec2(groove(mouth, p.x + 2.05, 0.18, 0.20), 1.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	hard(p, BLACK * vec3(2.05, 1.98, 1.90), 0.42, worn, pit, col, shine);
}
#endif

// ── 수화기에서 허리로 돌아가는 꼬인 선 ────────────────────
#ifdef CALLER_CORD
vec2 shape(vec3 p) {
	// 아래로 늘어졌다가 몸 쪽으로 되돌아가는 활 모양
	vec2 c = vec2(-4.6, 5.6);
	vec2 o = (p.xy - c) / vec2(5.0, 4.4);
	float around = atan(o.y, o.x);
	float d = length(vec2((length(o) - 1.0) * 4.4, p.z)) - 0.52;
	d = groove(d, abs(fract(around * 3.4) - 0.5) * 1.6 - 0.10, 0.26, 0.13);
	return vec2(smax(d, 5.4 - p.y, 0.2) * 0.8, 1.0);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	hard(p, BLACK * 1.35, 0.30, worn, pit, col, shine);
}
#endif
