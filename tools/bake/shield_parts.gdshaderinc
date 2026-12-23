// 방패병의 부품. 제 키만 한 휜 강철 방패와 두툼한 푸른 진압복.
// 앞에는 판을 대고 등은 누빈 천뿐이다. 앞은 막히고 뒤는 뚫린다는 규칙이 재질로 보인다.
// 치수는 scripts/gfx/actors/ShieldRig.gd 와 같다. 재질과 손과 장화는 human_parts.gdshaderinc 에 있다.

#include "res://tools/bake/human_parts.gdshaderinc"

const vec3 SUIT = vec3(0.222, 0.298, 0.418);
const vec3 SUIT_DEEP = vec3(0.158, 0.212, 0.300);
const vec3 ARMOR = vec3(0.270, 0.405, 0.600);
const vec3 BLACK = vec3(0.170, 0.183, 0.215);
const vec3 STEEL = vec3(0.905, 0.925, 0.955);
const vec3 STEEL_DEEP = vec3(0.455, 0.495, 0.560);
const vec3 EYE = vec3(1.0, 0.300, 0.200);

// 짙게 칠한 판. 새로 지급받은 물건이 아니지만 붉은 정찰병의 갑옷보다는 덜 벗겨졌다.
void panel(vec3 p, vec3 base, float rough, float worn, float pit, inout vec3 col, inout float shine) {
	painted(p, base, rough - 0.9, 0.13, worn, pit, col, shine);
}

// 두꺼운 솜을 가로로 누빈 천의 골. u 가 누빈 줄을 가로지르는 자리다.
float quilt(float u) {
	return pow(abs(sin(u * 3.14159)), 0.55);
}

// ── 목까지 덮는 둥근 투구와 어두운 앞가리개 ───────────────
#ifdef SHIELD_HELMET
const float TURN = 0.42;
float dome(vec3 q) {
	float d = egg(q, vec3(-0.35, -5.75, 0.0), vec3(6.05, 5.75, 5.45));
	return smin(d, egg(q, vec3(-1.7, -3.2, 0.0), vec3(4.7, 4.3, 5.1)), 1.8);
}

// 앞이 트인 자리. 음수면 도려낸 자리다.
float window(vec3 q) {
	return smax(smax(1.0 - q.x + 0.14 * (q.y + 5.0), -9.0 - q.y + 0.05 * q.z * q.z, 1.6), -9.0, 0.1);
}

float pane(vec3 q) {
	return egg(q, vec3(0.75, -4.7, 0.0), vec3(5.95, 4.75, 5.15));
}

vec2 shape(vec3 p) {
	vec3 q = toward(p, TURN);
	float raw = dome(q);
	float hole = window(q);
	float under = q.y - 0.55 + 0.16 * q.x;
	float shell = max(max(raw, -(raw + 1.0)), max(-hole, under));
	shell = smin(shell, hem(raw + 0.10, max(-hole, under), 0.55), 0.35);
	// 정수리를 앞뒤로 지나는 낮은 능선
	shell = smin(shell, smax(raw - 0.42, abs(q.z) - 0.75, 0.5) + step(-7.0, q.y) * 3.0, 0.7);
	vec2 r = vec2(shell, 1.0);
	// 앞가리개. 이마에서 턱까지 한 장으로 휘었고 위쪽 테가 관자놀이의 축에 물려 있다.
	float g = smax(pane(q), smax(1.3 - q.x + 0.10 * (q.y + 5.0), smax(-8.6 - q.y, q.y - 0.35, 0.3), 0.3), 0.3);
	float line = q.y + 5.15 - 0.05 * abs(q.z);
	float slit = smax(abs(line) - 0.86, max(2.3 - q.x, abs(q.z) - 3.9), 0.2);
	r = both(r, vec2(g, 5.0));
	r = both(r, vec2(max(pane(q) - 0.05, slit), 6.0));
	float brow = smax(smax(pane(q) - 0.62, abs(q.y + 8.15 - 0.045 * q.z * q.z) - 0.62, 0.35), 0.3 - q.x, 0.4);
	r = both(r, vec2(brow, 3.0));
	vec3 c = vec3(-0.55, -6.3, 4.6);
	r = both(r, vec2(groove(drum(q, c, c + vec3(0.0, 0.0, 1.15), 1.35, 0.35), length(q.xy - c.xy) - 0.62, 0.16, 0.2), 4.0));
	// 턱 밑을 받치는 테
	r = both(r, vec2(smax(smax(pane(q) - 0.42, abs(q.y - 0.05) - 0.55, 0.3), 0.2 - q.x, 0.4), 3.0));
	// 목 뒤로 드리운 누빈 자락
	float neck = limb(q, vec3(-0.7, -2.0, 0.0), vec3(-0.9, 1.5, 0.0), 4.6, 4.9);
	neck = smax(smax(neck, q.y - 1.9, 0.4), q.x - 2.2, 0.6) - 0.22 * quilt((q.y + 0.2) / 1.35);
	r = both(r, vec2(neck, 7.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) {
		panel(q, ARMOR, 0.4, worn, pit, col, shine);
		col = mix(col, vec3(0.07, 0.08, 0.10), smoothstep(-0.5, -0.8, dome(q)));
	} else if (id < 3.5) hard(q, BLACK * 0.95, 0.36, worn, pit, col, shine);
	else if (id < 4.5) metal(q, STEEL * 0.72, worn, pit, col, shine);
	else if (id < 5.5) {
		// 짙게 물들인 투명판. 턱 쪽은 안의 어두운 얼굴이 비쳐 조금 푸르다.
		col = mix(vec3(0.050, 0.060, 0.085), vec3(0.085, 0.105, 0.145), smoothstep(-4.0, -0.5, q.y));
		shine = 0.95;
	} else if (id < 6.5) {
		float line = q.y + 5.15 - 0.05 * abs(q.z);
		col = mix(EYE * vec3(1.0, 0.72, 0.66), vec3(1.0, 0.56, 0.44), smoothstep(0.8, 0.1, abs(line)));
		shine = 0.95;
		glow = 1.0;
	} else {
		cloth(q, SUIT_DEEP, worn, pit, col, shine);
	}
}
#endif

// ── 몸통. 앞에만 판이 있고 등은 누빈 천이다 ───────────────
#ifdef SHIELD_TORSO
const float TURN = 0.50;
float rib(vec3 q) {
	float d = egg(q, vec3(-0.35, -10.3, 0.0), vec3(7.5, 7.3, 6.7));
	return smin(d, limb(q, vec3(-0.2, -6.4, 0.0), vec3(-0.1, -1.4, 0.0), 5.75, 5.35), 2.0);
}

vec2 shape(vec3 p) {
	vec3 a = toward(vec3(r2(bend * 0.5) * p.xy, p.z), TURN);
	vec3 b = toward(vec3(r2(-bend * 0.5) * p.xy, p.z), TURN);
	float body = rib(a);
	float hips = egg(b, vec3(-0.1, 0.5, 0.0), vec3(5.5, 3.8, 5.7));
	// 누빈 솜옷. 줄이 등에서 옆구리로 조금 처지고, 허리로 갈수록 눌려 주름이 잡힌다.
	float rows = (a.y + 0.20 * a.x + 0.9 * (cloudy(a * 0.22 + 3.0) - 0.5)) / 2.75;
	float coat = body - 0.44 * quilt(rows) * smoothstep(3.4, 1.2, a.x) * smoothstep(-17.0, -14.5, a.y);
	coat -= 0.34 * fold((a.y + 0.25 * a.x + 1.1 * cloudy(a * 0.35)) / 1.9) * smoothstep(-4.6, -3.0, a.y);
	vec2 r = vec2(smin(coat, hips, 1.4), 1.0);
	// 가슴판. 앞에만 있다.
	float plate = max(body - 1.0, -(body - 0.15));
	plate = smax(plate, 0.9 - a.x + 0.05 * (a.y + 10.0), 0.5);
	plate = smax(plate, smax(a.y + 5.6 - 0.14 * a.x, -15.9 - a.y, 0.4), 0.5);
	float front = slab(tilt(a, vec3(5.0, -11.0, 0.0), -0.12), vec3(5.9, -10.9, 0.0), vec3(2.6, 4.5, 4.8), 1.8);
	plate = smin(plate, front, 1.0);
	plate = groove(plate, a.y + 8.6 + 0.05 * a.z * a.z, 0.28, 0.32);
	r = both(r, vec2(plate, 2.0));
	// 판을 잡아 주는 옆구리 끈 둘과 등을 가로지르는 멜빵
	r = both(r, vec2(smax(smax(body - 0.92, abs(abs(a.y + 8.8) - 1.9) - 0.66, 0.25), -2.4 - a.x, 0.5), 4.0));
	float sling = smax(body - 0.98, abs(a.y + 9.2 + 1.05 * (a.x + 3.2)) - 1.25, 0.25);
	r = both(r, vec2(smax(sling, a.x + 1.2, 0.6), 4.0));
	r = both(r, vec2(slab(a, vec3(-1.6, -8.8, 6.7), vec3(1.05, 0.95, 0.55), 0.25), 5.0));
	// 두꺼운 목깃
	vec3 c = tilt(a, vec3(0.0, -16.0, 0.0), 0.12);
	float collar = length(vec2(length(c.xz / vec2(4.5, 5.0)) * 4.7 - 4.7, (c.y + 16.0) * 0.66)) - 1.45;
	r = both(r, vec2(collar, 6.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(vec3(r2(bend * 0.5) * p.xy, p.z), TURN);
	glow = 0.0;
	if (id < 1.5) {
		cloth(a, SUIT, worn, pit, col, shine);
		// 누빈 골에 앉은 때와 등에 밴 땀 자국
		col *= 1.0 - 0.22 * smoothstep(0.55, 0.75, cloudy(a * vec3(0.30, 0.20, 0.30) + 12.0));
	} else if (id < 2.5) panel(a, ARMOR, 0.35, worn, pit, col, shine);
	else if (id < 4.5) hard(a, BLACK, 0.26, worn, pit, col, shine);
	else if (id < 5.5) metal(a, STEEL * 0.8, worn, pit, col, shine);
	else cloth(a, SUIT_DEEP * 1.1, worn, pit, col, shine);
}
#endif

// ── 허리띠와 옆구리를 덮는 판. 앞다리 위에 얹혀 엉덩이 관절을 덮는다 ──
#ifdef SHIELD_BELT
const float TURN = 0.46;
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	float waist = limb(a, vec3(-0.1, -4.2, 0.0), vec3(-0.1, 0.0, 0.0), 5.5, 5.8);
	float turn = atan(a.z, a.x);
	float flare = length(a.xz / vec2(5.65 + 0.12 * (a.y + 2.0), 6.05 + 0.12 * (a.y + 2.0)));
	float skirt = (flare - 1.0) * 5.7 - 0.36 * fold(turn * 1.2 + 0.4 + 0.5 * cloudy(a * 0.3)) * smoothstep(-1.4, 1.6, a.y);
	float edge = a.y - 1.7 + 0.14 * a.x;
	float hemmed = smax(max(skirt, -(skirt + 0.9)), max(edge, -1.9 - a.y), 0.3);
	hemmed = smin(hemmed, hem(skirt + 0.3, edge, 0.42), 0.25);
	vec2 r = vec2(hemmed, 1.0);
	r = both(r, vec2(smax(waist - 0.62, abs(a.y + 2.9) - 1.0, 0.3), 2.0));
	r = both(r, vec2(slab(a, vec3(6.2, -2.9, 0.0), vec3(0.6, 0.95, 1.3), 0.3), 4.0));
	// 엉덩이를 감싼 판 두 장. 치마와 같은 뿔통에서 도려낸 모양이라 몸을 따라 휜다. 앞판이 옆판 위에 겹친다.
	for (int i = 0; i < 2; i++) {
		float f = float(i);
		float girth = 6.35 + 0.35 * f + 0.17 * (a.y + 2.0);
		float shell = length(a.xz / vec2(0.96, 1.03)) - girth;
		vec2 w = vec2((turn - (i == 0 ? 1.78 : 0.62)) * girth, a.y - (i == 0 ? 0.75 : 0.35));
		vec2 half_ = i == 0 ? vec2(3.7, 2.95) : vec2(2.9, 2.35);
		half_.x += 0.10 * w.y;                                   // 아래로 갈수록 넓다
		vec2 k = abs(w) - half_ + 1.3;
		float side = length(max(k, vec2(0.0))) + min(max(k.x, k.y), 0.0) - 1.3;
		float d = smax(max(shell, -(shell + 0.75)), side, 0.4);
		d = smin(d, hem(shell + 0.12, side + 0.1, 0.42), 0.3);
		d += 0.20 * smoothstep(-1.15, -1.45, side) * (i == 0 ? 1.0 : 0.0);
		r = both(r, vec2(d * 0.9, 3.0));
	}
	// 등 쪽의 네모난 주머니와 수갑
	vec3 rear = toward(a - vec3(-4.9, -1.6, 3.4), 0.85);
	float bag = slab(rear, vec3(0.0), vec3(1.3, 2.0, 1.7), 0.6);
	bag = min(bag, slab(rear, vec3(0.0, -1.05, 0.0), vec3(1.42, 0.9, 1.82), 0.36));
	r = both(r, vec2(bag, 5.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) {
		cloth(a, SUIT, worn, pit, col, shine);
		vec3 way = toward(n, TURN);
		col *= mix(1.0, 0.35, step(way.x * a.x + way.z * a.z, 0.0) * step(0.0, a.y));
	} else if (id < 2.5) hard(a, BLACK, 0.30, worn, pit, col, shine);
	else if (id < 3.5) panel(a, ARMOR * 0.94, 0.5, worn, pit, col, shine);
	else if (id < 4.5) metal(a, STEEL * 0.72, worn, pit, col, shine);
	else { cloth(a, BLACK * 1.5, worn, pit, col, shine); shine = 0.22; }
}
#endif

// ── 다리. 솜을 넣은 바지에 무릎과 정강이의 푸른 판 ─────────
#ifdef SHIELD_LEG
const float TURN = 0.40;
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(bend / 2.4, 0.0, 1.0);
	float thigh_ = limb(a, vec3(0.05, -11.6, 0.0), vec3(0.0, -0.6, 0.0), 4.75, 3.15);
	thigh_ = smin(thigh_, limb(a, vec3(-0.8, -10.0, 0.0), vec3(-0.4, -5.8, 0.0), 4.5, 3.75), 1.6);
	float shin_ = limb(b, vec3(0.0, 0.6, 0.0), vec3(-0.35, 9.4, 0.0), 3.15, 2.45);
	shin_ = smin(shin_, limb(b, vec3(-0.95, 2.4, 0.0), vec3(-0.95, 4.6, 0.0), 2.85, 2.6), 1.4);
	shin_ = smax(shin_, b.y - 7.6, 0.3);
	float inner = smoothstep(0.9, -1.8, p.x);
	float d = smin(thigh_, shin_, mix(1.8, 0.35, inner));
	float near = exp(-dot(p.xy, p.xy) / 22.0);
	d -= (0.20 + 0.46 * k) * fold(atan(p.y, -p.x) * 1.3 + 0.8 * cloudy(p * 0.4)) * inner * near;
	d -= 0.44 * drape(a, normalize(vec3(0.50, 0.82, 0.30)), 4.2, 2.0, 7.0) * smoothstep(-1.5, -4.5, a.y);
	d -= 0.50 * fold((b.y - 0.3 * b.x + 0.9 * cloudy(b * 0.4 + 2.0)) / 2.2) * smoothstep(2.6, 4.8, b.y);
	vec2 r = vec2(d, 1.0);
	// 허벅지 앞을 덮은 판과 그것을 묶은 끈
	vec3 t = toward(a, TURN);
	float cuisse = max(thigh_ - 0.85, -(thigh_ - 0.1));
	cuisse = smax(cuisse, 1.0 - t.x + 0.10 * (a.y + 6.0), 0.5);
	cuisse = smax(cuisse, max(-9.2 - a.y, a.y + 3.2) + 0.07 * t.z * t.z, 0.5);
	r = both(r, vec2(cuisse, 2.0));
	r = both(r, vec2(band(thigh_, a.y + 5.1 - 0.10 * a.x, 0.62, 0.45), 3.0));
	// 둥근 무릎 덮개와 세로 골이 난 정강이판
	vec3 q = toward(p, TURN);
	float cup = egg(q, vec3(0.75, 0.0, 0.0), vec3(3.55, 3.3, 3.4));
	cup = smax(max(cup, -(cup + 0.8)), 1.45 - q.x, 0.5);
	vec3 s = toward(b, TURN);
	float greave = limb(s, vec3(0.45, 1.6, 0.0), vec3(0.05, 7.2, 0.0), 3.75, 3.15);
	greave = smax(max(greave, -(greave + 0.8)), smax(1.0 - s.x - 0.05 * s.y, max(2.1 - s.y, s.y - 7.6 + 0.10 * s.z * s.z), 0.4), 0.5);
	greave -= 0.20 * smoothstep(0.55, 0.15, abs(abs(s.z) - 1.15));
	r = both(r, vec2(greave, 2.0));
	r = both(r, vec2(cup, 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) {
		cloth(p, SUIT, worn, pit, col, shine);
		col = mix(col, DUST * vec3(0.88, 0.94, 1.02), 0.32 * smoothstep(1.6, 7.4, b.y + 2.0 * (cloudy(p * 0.7) - 0.5)));
	} else if (id < 2.5) {
		panel(p, ARMOR, 0.45, worn, pit, col, shine);
		col = mix(col, DUST * 0.8, 0.30 * smoothstep(5.0, 7.6, b.y + 1.4 * (cloudy(p * 0.9) - 0.5)));
	} else if (id < 3.5) hard(p, BLACK * 1.1, 0.28, worn, pit, col, shine);
	else {
		// 버티느라 땅에 닿는 무릎. 가운데가 넓게 긁혔다.
		panel(p, ARMOR * 1.10, 0.9, worn, pit, col, shine);
		float rub = smoothstep(0.52, 0.70, cloudy(p * vec3(1.0, 2.6, 1.2) + 4.0));
		col = mix(col, BARE * 0.9, rub * 0.55);
	}
}
#endif

// ── 장화 ──────────────────────────────────────────────────
#ifdef SHIELD_BOOT
vec2 shape(vec3 p) {
	vec2 r = boot_form(p / 1.24);
	return vec2(r.x * 1.24, r.y);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) {
		hard(p, BLACK * 1.55, 0.36, worn, pit, col, shine);
		col = mix(col, DUST * 0.85, 0.40 * smoothstep(-0.8, 2.1, b.y + 1.6 * (cloudy(p * 0.8) - 0.5)));
	} else if (id < 2.5) {
		col = mix(vec3(0.080, 0.083, 0.092), DUST * 0.7, 0.35 * cloudy(p * 1.3));
		shine = 0.12;
	} else if (id < 3.5) hard(p, BLACK * 1.15, 0.40, worn, pit, col, shine);
	else hard(p, STEEL * 0.55, 0.5, worn, pit, col, shine);
}
#endif

// ── 소매 ──────────────────────────────────────────────────
#ifdef SHIELD_SLEEVE
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(-bend / 2.5, 0.0, 1.0);
	float up = limb(a, vec3(0.0, -7.4, 0.0), vec3(0.0, -0.4, 0.0), 3.15, 2.70);
	float fore = limb(b, vec3(0.0, 0.3, 0.0), vec3(0.0, 6.4, 0.0), 2.80, 2.20);
	fore = smin(fore, limb(b, vec3(-0.15, 1.5, 0.0), vec3(-0.1, 2.9, 0.0), 2.85, 2.7), 0.8);
	float inner = smoothstep(-0.7, 1.4, p.x);
	float d = smin(up, fore, mix(1.4, 0.30, inner));
	d -= (0.14 + 0.28 * k) * fold(atan(p.y, p.x) * 1.1 + 0.6 * cloudy(p * 0.4)) * inner * exp(-dot(p.xy, p.xy) / 16.0);
	d -= 0.34 * drape(a, normalize(vec3(-0.45, 0.85, 0.25)), 3.2, 2.0, 6.0) * smoothstep(-0.8, -2.6, a.y);
	d -= 0.36 * fold((b.y + 0.4 * b.x + 0.8 * cloudy(b * 0.5 + 6.0)) / 2.3) * smoothstep(1.0, 3.0, b.y);
	vec2 r = vec2(d, 1.0);
	// 아래팔을 덮는 판과 팔꿈치 덮개
	vec3 q = toward(b, -0.30);
	float vamb = limb(q, vec3(0.0, 0.8, 0.0), vec3(0.0, 5.8, 0.0), 3.35, 2.80);
	vamb = smax(smax(max(vamb, -(vamb + 0.7)), q.x + 0.15, 0.35), max(1.0 - q.y, q.y - 5.6), 0.35);
	vamb -= 0.18 * smoothstep(0.50, 0.15, abs(abs(q.z - 0.8) - 1.0));
	r = both(r, vec2(vamb, 2.0));
	vec3 e = toward(p, -0.42);
	r = both(r, vec2(smax(egg(e, vec3(-0.4, 0.0, 0.0), vec3(3.05, 2.75, 2.55)), e.x + 1.15, 0.4), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) cloth(p, SUIT * 1.05, worn, pit, col, shine);
	else if (id < 2.5) panel(p, ARMOR, 0.5, worn, pit, col, shine);
	else hard(p, BLACK * 1.1, 0.32, worn, pit, col, shine);
}
#endif

// ── 둥근 어깨 덮개. 큰 판 하나 밑으로 마디판 둘이 겹쳐 나온다 ──
#ifdef SHIELD_PAULDRON
const float TURN = 0.30;
// 위는 둥글고 아래로는 조금 벌어지며 곧게 내려오는 종 모양이다.
float bell(vec3 q, float y0) {
	vec3 k = vec3(q.x, min(q.y, y0), q.z);
	return egg(k, vec3(0.05, y0, -0.3), vec3(4.75, 4.5 + y0, 4.75)) - 0.13 * max(q.y - y0, 0.0);
}

vec2 shape(vec3 p) {
	vec3 q = toward(p, TURN);
	float big = bell(q, -0.6);
	float under = q.y - 3.1 + 0.055 * q.x * q.x + 0.02 * q.z * q.z;
	float top = smax(max(big, -(big + 0.95)), under, 0.35);
	top = smin(top, hem(big + 0.05, under, 0.50), 0.28);
	top = groove(top, q.y - 0.9 + 0.055 * q.x * q.x, 0.20, 0.24);
	vec2 r = vec2(top * 0.92, 1.0);
	// 덮개 밑에서 겹쳐 나온 마디판
	float in_ = bell(q, -0.4) + 0.55;
	float lame = smax(max(in_, -(in_ + 0.75)), max(1.4 - q.y, q.y - 4.7 + 0.05 * q.x * q.x), 0.3);
	r = both(r, vec2(lame, 2.0));
	r = both(r, vec2(drum(q, vec3(0.0, 1.9, 4.0), vec3(0.0, 1.9, 4.85), 0.62, 0.25), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) panel(q, ARMOR * 1.05, 0.7, worn, pit, col, shine);
	else if (id < 2.5) panel(q, SUIT_DEEP * 1.35, 0.5, worn, pit, col, shine);
	else metal(q, STEEL * 0.75, worn, pit, col, shine);
}
#endif

// ── 장갑 낀 손. 두 손 다 막대를 쥔다 ──────────────────────
#ifdef SHIELD_HAND
vec2 shape(vec3 p) {
	vec2 r = hand_form(p / 1.16, opt.x);
	return vec2(r.x * 1.16, r.y);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, BLACK * 1.2, 0.30, worn, pit, col, shine);
	else panel(p, SUIT_DEEP * 1.2, 0.6, worn, pit, col, shine);
}
#endif

// ── 뒤쪽 손의 진압봉. 옆으로 손잡이가 난 검은 고무봉이다 ───
#ifdef SHIELD_BATON
vec2 shape(vec3 p) {
	float d = drum(p, vec3(0.0, -4.2, 0.0), vec3(0.0, 14.0, 0.0), 1.02, 0.55);
	d = groove(d, fract(p.y / 0.95) - 0.5, 0.22, 0.20 * smoothstep(3.2, 2.6, abs(p.y)));
	d = smin(d, drum(p, vec3(0.0, -4.4, 0.0), vec3(0.0, -3.4, 0.0), 1.30, 0.4), 0.3);
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(drum(p, vec3(0.0, 4.3, 0.0), vec3(0.0, 5.6, 0.0), 1.42, 0.35), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) {
		hard(p, BLACK * 1.45, 0.42, worn, pit, col, shine);
		float rub = smoothstep(0.55, 0.75, cloudy(p * vec3(2.0, 0.7, 2.0) + 6.0)) * smoothstep(6.0, 12.0, p.y);
		col = mix(col, vec3(0.42, 0.43, 0.45), rub * 0.6);
	} else metal(p, STEEL * 0.85, worn, pit, col, shine);
}
#endif

// ── 방패. 세로로 선 둥근 통의 한 조각처럼 휜 강철판 ────────
#ifdef SHIELD_PLATE
// 보는 쪽으로 많이 돌려 세운다. 둥근 면의 가까운 쪽이 정면을 보므로 빛이 어느 쪽에서 와도 한쪽은 밝다.
const float TURN = 0.86;
const float ROUND = 7.5;
const int HITS = 4;
const vec3 HIT[4] = {vec3(0.9, -8.2, 1.45), vec3(-3.3, 3.0, 0.95), vec3(3.2, 6.4, 1.25), vec3(-2.2, -21.2, 0.90)};

// x 둥근 면을 편 가로 자리(0 이 앞 한가운데, 양수가 보는 쪽), y 높이, z 바깥 면에서 떨어진 거리
vec3 unroll(vec3 p) {
	vec3 q = toward(p, TURN);
	float bow = (q.y + 2.5) / 25.0;
	q.x += 0.15 + 3.6 * bow * bow;
	return vec3(atan(q.z, q.x) * ROUND, q.y, length(q.xz) - ROUND);
}

float outline_(vec2 w) {
	float r = w.y < -2.5 ? 5.0 : 3.4;
	float dome_ = 0.070 * w.x * w.x;                 // 위아래 가장자리는 가운데가 부른 활 모양이다
	vec2 k = abs(w - vec2(0.0, -2.5)) - vec2(7.2, 25.2 - dome_) + r;
	return length(max(k, vec2(0.0))) + min(max(k.x, k.y), 0.0) - r;
}

// 내다보는 틈. 음수면 뚫린 자리다.
float slot_(vec2 w) {
	vec2 k = abs(w - vec2(-0.7, -14.8)) - vec2(4.9, 2.0) + 0.7;
	return length(max(k, vec2(0.0))) + min(max(k.x, k.y), 0.0) - 0.7;
}

vec2 shape(vec3 p) {
	vec3 w = unroll(p);
	float side = outline_(w.xy);
	float hole = slot_(w.xy);
	float skin = w.z;
	for (int i = 0; i < HITS; i++) {
		// 탄이 맞아 우묵하게 들어간 자리. 둘레가 살짝 솟는다.
		float t = length(w.xy - HIT[i].xy) / HIT[i].z;
		skin += HIT[i].z * (0.30 * exp(-t * t * 1.3) - 0.05 * exp(-(t - 1.35) * (t - 1.35) * 7.0));
	}
	float d = smax(max(skin, -(w.z + 0.95)), side, 0.3);
	d = max(d, -hole);
	vec2 r = vec2(d, 1.0);
	// 가장자리를 감싼 고무 테
	r = both(r, vec2(length(vec2(w.z + 0.35, side + 0.10)) - 0.66, 2.0));
	// 가로 보강대 둘과 리벳
	for (int i = 0; i < 2; i++) {
		float y = i == 0 ? -3.1 : 13.6;
		float rib = smax(smax(abs(w.z) - 0.52, abs(w.y - y) - 1.45, 0.35), side + 1.1, 0.3);
		r = both(r, vec2(rib, 3.0));
		for (int k = 0; k < 4; k++) {
			float u = -4.7 + 3.3 * float(k);
			r = both(r, vec2(length(vec3(w.x - u, w.y - y, (w.z - 0.45) * 1.5)) - 0.62, 4.0));
		}
	}
	// 틈을 두른 테와 두꺼운 유리, 안에서 새는 붉은 빛
	r = both(r, vec2(length(vec2(w.z - 0.05, hole - 0.15)) - 0.62, 3.0));
	float glass = smax(abs(w.z + 0.75) - 0.30, hole - 0.2, 0.2);
	float line = max(abs(w.y + 14.55) - 0.62, abs(w.x + 0.7) - 3.7);
	r = both(r, vec2(glass, line < 0.0 ? 6.0 : 5.0));
	return vec2(r.x * 0.85, r.y);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 w = unroll(p);
	glow = 0.0;
	if (id < 1.5) {
		col = STEEL * (0.93 + 0.12 * cloudy(p * vec3(0.5, 0.22, 0.5) + 17.0));
		shine = 0.56;
		// 위아래로 닦은 결
		col *= 0.965 + 0.07 * grit(vec3(w.x * 3.4, w.y * 0.22, 2.0));
		// 보강대와 리벳 밑으로 흘러내린 녹물, 바닥에 끌린 아랫단
		float under_ = w.y > 15.0 ? w.y - 15.0 : (w.y > -1.6 ? w.y + 1.6 : (w.y > -12.6 ? w.y + 12.6 : 40.0));
		float run = smoothstep(0.52, 0.74, cloudy(vec3(w.x * 1.25, w.y * 0.13, 5.0))) * exp(-under_ * 0.24);
		col = mix(col, col * vec3(0.66, 0.60, 0.56), run * 0.62);
		float mud = smoothstep(14.5, 21.5, w.y + 3.0 * (cloudy(p * 0.7 + 8.0) - 0.5));
		col = mix(col, DUST * 1.05, mud * 0.55);
		shine = mix(shine, 0.30, max(mud * 0.8, run * 0.5));
		for (int i = 0; i < HITS; i++) {
			float t = length(w.xy - HIT[i].xy) / HIT[i].z;
			// 가운데는 납이 묻어 어둡고 둘레는 쇠가 벗겨져 반짝인다. 부챗살처럼 튄 자국이 남는다.
			float ray = atan(w.y - HIT[i].y, w.x - HIT[i].x);
			col = mix(col, vec3(0.40, 0.41, 0.44), smoothstep(0.85, 0.25, t) * 0.62);
			float splash = smoothstep(2.6, 1.1, t + 0.9 * grit(vec3(ray * 2.4, float(i) * 3.0, 1.0))) * smoothstep(0.75, 1.05, t);
			col = mix(col, vec3(0.62, 0.64, 0.68), splash * 0.40);
		}
		// 밀치며 긁힌 비스듬한 자국
		float rub = smoothstep(0.60, 0.72, cloudy(vec3((w.x + w.y * 0.35) * 2.1, (w.y - w.x * 0.35) * 0.30, 9.0))) * smoothstep(-12.0, -4.0, w.y);
		float hair = smoothstep(0.72, 0.90, grit(vec3((w.x + w.y * 0.35) * 5.5, (w.y - w.x * 0.35) * 0.16, 4.0)));
		col = mix(col, col * 0.86, rub * 0.7);
		col = mix(col, col * 0.62, hair * rub * 0.8);
		col = mix(col, vec3(0.95, 0.96, 0.98), smoothstep(0.25, 0.55, worn) * 0.5);
		col = mix(col, col * 0.55, pit * 0.5);
	} else if (id < 2.5) {
		hard(p, BLACK * 1.55, 0.24, worn, pit, col, shine);
		col = mix(col, DUST * 0.75, 0.55 * smoothstep(12.0, 20.0, w.y + 3.0 * (cloudy(p * 0.9) - 0.5)));
	} else if (id < 3.5) {
		hard(p, STEEL_DEEP, 0.46, worn, pit, col, shine);
	} else if (id < 4.5) metal(p, STEEL, worn * 0.6, pit, col, shine);
	else if (id < 5.5) { col = vec3(0.045, 0.055, 0.080); shine = 0.95; }
	else { col = EYE * vec3(0.86, 0.62, 0.60); shine = 0.95; glow = 0.75; }
}
#endif
