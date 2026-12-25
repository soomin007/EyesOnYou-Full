// 요원의 부품. 흰 전투복에 두건 달린 헬멧, 시안 바이저, 가슴의 시안 등.
// 치수는 scripts/gfx/actors/AgentRig.gd 와 같다. 재질과 손과 장화는 human_parts.gdshaderinc 에 있다.
// 뒤에서 본 부품(agent_back_parts)이 이 파일을 부품마다 한 번씩 불러온다. 색은 한 번만 정의한다.

#ifndef AGENT_PARTS
#define AGENT_PARTS

#include "res://tools/bake/human_parts.gdshaderinc"

const vec3 SUIT = vec3(0.84, 0.855, 0.875);
const vec3 SLACKS = vec3(0.725, 0.755, 0.81);
const vec3 HOOD = vec3(0.775, 0.80, 0.835);
const vec3 SHELL = vec3(0.86, 0.88, 0.905);
const vec3 VEST = vec3(0.275, 0.305, 0.375);
const vec3 DARK = vec3(0.140, 0.152, 0.19);
const vec3 BOOT = vec3(0.250, 0.272, 0.33);
const vec3 GEAR = vec3(0.48, 0.52, 0.59);
const vec3 STEEL = vec3(0.60, 0.63, 0.68);
const vec3 GUN = vec3(0.195, 0.215, 0.262);
const vec3 CORE = vec3(0.42, 0.82, 1.0);
const vec3 VISOR = vec3(0.45, 0.95, 1.0);
const vec3 HOT = vec3(1.0, 0.50, 0.12);
const vec3 REVIVE = vec3(0.30, 0.95, 0.55);

#endif

// ── 머리 ──────────────────────────────────────────────────
#ifdef AGENT_HEAD
const float TURN = 0.50;
float hood_form(vec3 q) {
	float d = egg(q, vec3(-0.45, -6.2, 0.0), vec3(4.55, 5.05, 4.35));
	d = smin(d, egg(q, vec3(-3.1, -7.3, 0.0), vec3(2.5, 2.9, 2.6)), 2.0);        // 뒤로 살짝 처진 끝
	d = smin(d, limb(q, vec3(0.2, -8.9, 0.0), vec3(2.9, -8.7, 0.0), 2.35, 1.95), 1.6);  // 이마 위로 나온 챙
	d = smin(d, limb(q, vec3(-1.0, -3.4, 0.0), vec3(-1.3, 0.6, 0.0), 3.35, 3.0), 1.8);
	return d;
}

float mask_form(vec3 q) {
	float d = egg(q, vec3(0.55, -5.5, 0.0), vec3(4.3, 4.35, 3.75));
	d = smin(d, egg(q, vec3(2.3, -2.7, 0.0), vec3(2.5, 1.9, 2.2)), 1.0);
	return d;
}

float opening(vec3 q) {
	vec3 o = tilt(q, vec3(5.6, -5.0, 0.0), 0.20);
	return egg(o, vec3(6.1, -5.1, 0.0), vec3(6.0, 4.35, 5.6));
}

vec2 shape(vec3 p) {
	vec3 q = toward(p, TURN);
	float raw = hood_form(q);
	float h = raw;
	// 천이 턱에서 뒤통수로 당겨지며 생기는 큰 주름 서너 개
	float pull = (q.y * 0.86 + q.x * 0.50 + 1.5 * (cloudy(q * 0.26 + 4.0) - 0.5)) / 2.35;
	h -= 0.42 * fold(pull) * smoothstep(-6.2, -2.2, q.y) * smoothstep(3.2, -0.5, q.x);
	h -= 0.16 * drape(q, normalize(vec3(0.75, 0.55, 0.30)), 3.4, 1.8, 2.0) * smoothstep(-4.0, -7.0, q.y);
	// 앞뒤로 가르는 봉제선과 귀 위를 지나는 봉제선
	h = groove(h, q.z, 0.22, 0.20);
	h = groove(h, q.x + 0.9 + 0.12 * q.y, 0.20, 0.16 * smoothstep(-3.5, -5.0, q.y));
	float hole = opening(q);
	float shell = max(max(h, -(raw + 0.9)), -hole);
	shell = smin(shell, hem(raw + 0.05, hole, 0.55), 0.30);
	vec2 r = vec2(shell, 1.0);

	float f = mask_form(q);
	float line = q.y + 6.05 - 0.10 * abs(q.z) - 0.05 * (q.x - 4.0);
	float slit = max(abs(line) - 0.88, 0.2 - q.x);
	float carved = max(f, -max(slit, -(f + 0.42)));
	float vent = max(max(abs(fract((q.y + 3.1) / 0.78) - 0.5) * 0.78 - 0.15, abs(q.y + 2.5) - 1.1), max(abs(q.z) - 1.15, 3.2 - q.x));
	carved = max(carved, -max(vent, -(f + 0.3)));
	r = both(r, vec2(carved, 2.0));
	r = both(r, vec2(max(f + 0.24, slit - 0.1), 3.0));
	// 볼에 달린 정화통
	float can = drum(q, vec3(2.75, -2.6, 1.6), vec3(3.2, -2.35, 3.1), 1.15, 0.24);
	can = groove(can, length(q - vec3(3.2, -2.35, 3.1)) - 0.62, 0.18, 0.18);
	r = both(r, vec2(can, 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) {
		float raw = hood_form(q);
		cloth(q, HOOD, worn, pit, col, shine);
		// 안감은 어둡고, 구멍 둘레는 바이어스 천으로 감쌌다
		float hole = opening(q);
		col = mix(col, vec3(0.13, 0.14, 0.175), smoothstep(-0.30, -0.55, raw));
		col = mix(col, vec3(0.30, 0.33, 0.39), smoothstep(0.75, 0.45, hole) * smoothstep(-0.6, -0.3, raw));
	} else if (id < 2.5) {
		// 위는 검은 유리, 턱은 무광 고무
		float jaw = smoothstep(-4.8, -4.2, q.y);
		col = mix(vec3(0.045, 0.052, 0.075), vec3(0.105, 0.112, 0.14), jaw);
		col = mix(col, col * 1.9 + 0.03, smoothstep(0.2, 0.6, worn) * jaw);
		shine = mix(0.96, 0.42, jaw);
	} else if (id < 3.5) {
		float line = q.y + 6.05 - 0.10 * abs(q.z) - 0.05 * (q.x - 4.0);
		col = mix(VISOR * vec3(0.55, 0.92, 1.0), vec3(0.62, 1.0, 1.0), smoothstep(0.75, 0.1, abs(line)));
		shine = 0.95;
		glow = 1.0;
	} else {
		metal(q, GEAR * 0.72, worn, pit, col, shine);
	}
}
#endif

// ── 몸통 ──────────────────────────────────────────────────
#ifdef AGENT_TORSO
#define TURN (0.55 - bend)          // 굽힘 자리에 가슴이 돈 각도가 온다. 장마다 다르게 돈 몸통이다

float rib_form(vec3 q) {
	float d = egg(q, vec3(-0.35, -11.2, 0.0), vec3(4.45, 6.2, 5.0));
	d = smin(d, limb(q, vec3(-0.35, -8.0, 0.0), vec3(-0.25, -2.0, 0.0), 3.75, 3.6), 1.6);
	return d;
}

vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	vec3 b = toward(p, 0.55);         // 골반은 따로 돈다
	float body = rib_form(a);
	float hips = egg(b, vec3(-0.35, 0.3, 0.0), vec3(3.85, 3.0, 4.2));
	// 조끼 밑으로 나온 윗옷. 허리에서 두어 번 접힌다.
	float shirt = body - 0.36 * fold((a.y + 0.30 * a.x + 1.0 * cloudy(a * 0.4)) / 2.0) * smoothstep(-6.4, -4.6, a.y);
	vec2 r = vec2(smin(shirt, hips, 1.3), 1.0);

	// 조끼가 갈비뼈를 다 감싼다. 흰 소매가 이 어두운 바탕에서 떨어져 보인다.
	float vest = smax(body - 0.55, a.y + 5.6 + 0.10 * a.x, 0.5);
	vest = smax(vest, -(length(a.xy - vec2(-0.2, -14.4)) - 0.4), 0.3);
	float plate_ = slab(tilt(a, vec3(3.4, -11.0, 0.0), -0.10), vec3(3.55, -11.0, 0.0), vec3(1.15, 3.9, 3.2), 0.9);
	plate_ = groove(plate_, abs(a.y + 8.6) - 0.02, 0.20, 0.22);
	vest = smin(vest, plate_, 0.35);
	vest = smin(vest, slab(a, vec3(-3.9, -11.0, 0.0), vec3(1.1, 4.0, 3.3), 0.9), 0.5);
	// 옆구리를 조이는 넓은 띠 둘
	vest = min(vest, smax(body - 0.95, abs(abs(a.y + 8.7) - 1.35) - 0.62, 0.25));
	r = both(r, vec2(vest, 2.0));
	// 앞판 아래 탄창 주머니 셋. 덮개가 위에 얹힌다.
	for (int i = 0; i < 3; i++) {
		vec3 c = vec3(4.35 - abs(float(i) - 1.0) * 0.35, -6.6, (float(i) - 1.0) * 2.25);
		float box = slab(a, c, vec3(0.95, 1.65, 0.98), 0.35);
		box = min(box, slab(a, c + vec3(0.12, -1.05, 0.0), vec3(1.05, 0.75, 1.06), 0.3));
		r = both(r, vec2(box, 3.0));
	}
	// 두건 속 목
	r = both(r, vec2(limb(a, vec3(0.0, -15.5, 0.0), vec3(0.2, -18.4, 0.0), 2.6, 2.3), 7.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) {
		cloth(a, SUIT, worn, pit, col, shine);
	} else if (id < 2.5) {
		hard(a, VEST, 0.24, worn, pit, col, shine);
	} else if (id < 3.5) {
		cloth(a, VEST * 1.25, worn, pit, col, shine);
		shine = 0.24;
	} else if (id < 4.5) {
		metal(a, GEAR * 1.1, worn, pit, col, shine);
	} else {
		cloth(a, DARK, worn, pit, col, shine);
	}
}
#endif

// ── 가슴의 푸른 장치. 보는 쪽으로 조금 돌아앉은 둥근 유리 ──
#ifdef AGENT_CORE
vec2 shape(vec3 p) {
	vec3 g = toward(p - vec3(4.2, -11.6, 0.0), 0.98 - bend);
	float ringd = max(drum(g, vec3(-1.6, 0.0, 0.0), vec3(0.55, 0.0, 0.0), 2.45, 0.40), -drum(g, vec3(0.1, 0.0, 0.0), vec3(1.5, 0.0, 0.0), 1.75, 0.1));
	vec2 r = vec2(ringd, 1.0);
	return both(r, vec2(egg(g, vec3(-0.1, 0.0, 0.0), vec3(1.30, 1.74, 1.74)), 2.0));
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 g = toward(p - vec3(4.2, -11.6, 0.0), 0.98 - bend);
	glow = 0.0;
	if (id < 1.5) metal(p, GEAR * 0.9, worn, pit, col, shine);
	else {
		col = mix(vec3(0.80, 1.0, 1.0), CORE * vec3(0.62, 0.92, 1.0), smoothstep(0.4, 1.6, length(g.yz)));
		shine = 0.95;
		glow = 1.0;
	}
}
#endif

// ── 목을 두르는 두꺼운 깃. 두건이 이 속에서 솟는다 ──
#ifdef AGENT_COWL
const float TURN = 0.55;
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	vec3 q = tilt(a, vec3(0.0, -15.8, 0.0), 0.16);
	float ringd = length(vec2(length(q.xz / vec2(3.35, 3.65)) * 3.5 - 3.5, (q.y + 15.9) * 0.82)) - 1.75;
	// 어깨 위로 흘러내린 자락
	float cape = egg(a, vec3(-0.4, -13.9, 0.0), vec3(4.6, 2.7, 5.3));
	cape = smax(cape, a.y + 13.9 + 0.03 * a.x * a.x, 0.5);
	float d = smin(ringd, cape, 1.5);
	float turn = atan(q.z, q.x);
	d -= 0.42 * fold((q.y * 0.95 + 0.9 * sin(turn * 1.0 + 0.6) + 1.3 * (cloudy(a * 0.33 + 8.0) - 0.5)) / 1.9);
	return vec2(d * 0.85, 1.0);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	cloth(p, HOOD * 0.90, worn, pit, col, shine);
}
#endif

// ── 허리띠와 윗옷 밑단. 앞쪽 다리 위에 얹혀 엉덩이 관절을 덮는다 ──
#ifdef AGENT_BELT
const float TURN = 0.50;
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	float waist = limb(a, vec3(-0.35, -4.0, 0.0), vec3(-0.35, 0.0, 0.0), 3.8, 4.15);
	// 밑단. 큰 주름 몇 개만 지고 뒤가 조금 길다.
	float turn = atan(a.z, a.x + 0.35);
	float flare = length((a.xz - vec2(-0.35, 0.0)) / vec2(4.05 + 0.12 * (a.y + 2.0), 4.65 + 0.10 * (a.y + 2.0)));
	float skirt = (flare - 1.0) * 4.2 - 0.34 * fold(turn * 1.35 + 0.35 + 0.5 * cloudy(a * 0.3)) * smoothstep(-1.6, 1.4, a.y);
	float edge = a.y - 1.35 + 0.16 * a.x;
	float cloth_d = smax(max(skirt, -(skirt + 0.8)), max(edge, -1.9 - a.y), 0.3);
	cloth_d = smin(cloth_d, hem(skirt + 0.3, edge, 0.36), 0.25);
	vec2 r = vec2(cloth_d, 1.0);
	float belt = smax(waist - 0.35, abs(a.y + 2.4) - 1.0, 0.25);
	r = both(r, vec2(belt, 2.0));
	// 버클과 주머니. 옆의 것이 가장 크다.
	r = both(r, vec2(slab(a, vec3(3.95, -2.4, 0.0), vec3(0.5, 0.95, 1.15), 0.25), 4.0));
	vec3 side = vec3(0.3, -1.1, 4.3);
	float box = slab(a, side, vec3(1.75, 1.95, 0.95), 0.45);
	box = min(box, slab(a, side + vec3(0.0, -1.05, 0.14), vec3(1.9, 0.9, 1.02), 0.36));
	r = both(r, vec2(box, 3.0));
	vec3 rear = vec3(-3.5, -1.6, 2.5);
	vec3 rq = toward(a - rear, 0.8);
	float bag = slab(rq, vec3(0.0), vec3(1.0, 1.55, 1.2), 0.45);
	bag = min(bag, slab(rq, vec3(0.0, -0.9, 0.0), vec3(1.12, 0.7, 1.3), 0.3));
	r = both(r, vec2(bag, 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 a = toward(p, TURN);
	glow = 0.0;
	if (id < 1.5) {
		cloth(a, SUIT, worn, pit, col, shine);
		// 밑단 아래로 보이는 반대쪽 자락의 안쪽은 어둡다
		vec3 way = toward(n, TURN);
		col *= mix(1.0, 0.30, step(way.x * (a.x + 0.35) + way.z * a.z, 0.0) * step(0.0, a.y));
	} else if (id < 2.5) hard(a, DARK, 0.34, worn, pit, col, shine);
	else if (id < 3.5) {
		cloth(a, VEST * 1.20, worn, pit, col, shine);
		shine = 0.26;
	} else metal(a, STEEL, worn, pit, col, shine);
}
#endif

// ── 다리(허벅지와 정강이). opt.x 가 1 이면 먼 쪽 다리 ──
#ifdef AGENT_LEG
const float TURN = 0.38;
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(bend / 2.5, 0.0, 1.0);
	float thigh = limb(a, vec3(0.05, -12.2, 0.0), vec3(0.0, -0.6, 0.0), 3.55, 2.40);
	thigh = smin(thigh, limb(a, vec3(-0.55, -10.6, 0.0), vec3(-0.35, -6.0, 0.0), 3.35, 2.80), 1.6);
	float shin = limb(b, vec3(0.0, 0.6, 0.0), vec3(-0.35, 9.6, 0.0), 2.35, 1.75);
	shin = smin(shin, limb(b, vec3(-0.75, 2.6, 0.0), vec3(-0.75, 5.0, 0.0), 2.05, 1.85), 1.4);
	shin = smin(shin, limb(b, vec3(-0.30, 5.2, 0.0), vec3(-0.30, 6.0, 0.0), 2.35, 2.20), 1.0);   // 바지가 장화 위에서 뭉친다
	shin = smax(shin, b.y - 8.2, 0.3);      // 그 아래는 장화 속이라 필요 없다
	float inner = smoothstep(0.9, -1.8, p.x);
	float d = smin(thigh, shin, mix(1.7, 0.35, inner));
	// 무릎 뒤에서 퍼지는 주름. 굽힐수록 깊다.
	float near = exp(-dot(p.xy, p.xy) / 17.0);
	float fan = fold(atan(p.y, -p.x) * 1.45 + 0.8 * cloudy(p * 0.4));
	d -= (0.16 + 0.42 * k) * fan * inner * near;
	// 허벅지를 비스듬히 감는 당김 두세 개, 장화 위에 쌓인 주름 두 개
	d -= 0.36 * drape(a, normalize(vec3(0.55, 0.80, 0.30)), 3.7, 2.0, 1.0) * smoothstep(-1.5, -4.5, a.y);
	d -= 0.46 * fold((b.y - 0.35 * b.x + 0.9 * cloudy(b * 0.4 + 2.0)) / 1.95) * smoothstep(2.6, 5.0, b.y);
	vec2 r = vec2(d, 1.0);

	// 무릎 보호대. 굽히면 늘 바깥쪽에 있다.
	vec3 q = toward(p, TURN);
	float cup = egg(q, vec3(0.35, 0.20, 0.0), vec3(2.95, 3.3, 2.75));
	cup = smax(cup, 1.35 - q.x + 0.03 * q.y * q.y, 0.45);
	cup = groove(cup, abs(q.y - 0.2) - 1.55, 0.22, 0.20);
	r = both(r, vec2(cup, 2.0));
	if (opt.x < 0.5) {
		// 허벅지에 찬 주머니와 그 띠
		r = both(r, vec2(band(thigh, a.y + 7.8 - 0.10 * a.x, 0.72, 0.42), 3.0));
		vec3 c = vec3(-0.35, -7.0, 3.10);
		float box = slab(a, c, vec3(1.85, 2.3, 0.85), 0.45);
		box = min(box, slab(a, c + vec3(0.0, -1.35, 0.14), vec3(2.0, 1.05, 0.92), 0.36));
		r = both(r, vec2(box, 4.0));
	}
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) {
		cloth(p, SLACKS, worn, pit, col, shine);
		// 정강이 아래로 갈수록 먼지가 앉는다
		col = mix(col, DUST, 0.40 * smoothstep(2.0, 8.0, b.y + 2.0 * (cloudy(p * 0.7) - 0.5)));
	} else if (id < 2.5) hard(p, GEAR * 0.92, 0.44, worn, pit, col, shine);
	else if (id < 3.5) hard(p, DARK * 1.6, 0.26, worn, pit, col, shine);
	else { cloth(p, VEST * 1.15, worn, pit, col, shine); shine = 0.25; }
}
#endif

// ── 장화. 위는 정강이, 아래는 발. 원점은 발목 ──
#ifdef AGENT_BOOT
vec2 shape(vec3 p) {
	return boot_form(p);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	glow = 0.0;
	if (id < 1.5) {
		hard(p, BOOT, 0.38, worn, pit, col, shine);
		col = mix(col, DUST * 0.92, 0.42 * smoothstep(-0.8, 1.7, b.y + 1.6 * (cloudy(p * 0.8) - 0.5)));
		shine = mix(shine, 0.16, 0.5 * smoothstep(-0.8, 1.7, b.y));
	} else if (id < 2.5) {
		col = mix(vec3(0.085, 0.09, 0.11), DUST * 0.7, 0.35 * cloudy(p * 1.3));
		shine = 0.12;
	} else if (id < 3.5) hard(p, DARK * 1.15, 0.38, worn, pit, col, shine);
	else hard(p, GEAR, 0.5, worn, pit, col, shine);
}
#endif

// ── 소매(위팔과 아래팔). 원점은 팔꿈치 ──
#ifdef AGENT_SLEEVE
vec2 shape(vec3 p) {
	vec3 a = vec3(r2(bend * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bend * 0.5) * p.xy, p.z);
	float k = clamp(-bend / 2.5, 0.0, 1.0);
	float up = limb(a, vec3(0.0, -7.8, 0.0), vec3(0.0, -0.4, 0.0), 2.35, 1.95);
	float fore = limb(b, vec3(0.0, 0.3, 0.0), vec3(0.0, 6.6, 0.0), 2.05, 1.62);
	fore = smin(fore, limb(b, vec3(-0.15, 1.6, 0.0), vec3(-0.1, 3.0, 0.0), 2.08, 1.95), 0.8);
	float inner = smoothstep(-0.7, 1.4, p.x);
	float d = smin(up, fore, mix(1.3, 0.30, inner));
	float near = exp(-dot(p.xy, p.xy) / 10.0);
	d -= (0.14 + 0.36 * k) * fold(atan(p.y, p.x) * 1.5 + 0.7 * cloudy(p * 0.5)) * inner * near;
	d -= 0.30 * drape(a, normalize(vec3(-0.45, 0.85, 0.25)), 2.9, 2.0, 3.0) * smoothstep(-0.8, -2.6, a.y);
	d -= 0.34 * fold((b.y + 0.45 * b.x + 0.8 * cloudy(b * 0.5 + 6.0)) / 2.1) * smoothstep(1.0, 3.0, b.y);
	vec2 r = vec2(d, 1.0);
	// 팔꿈치 덧댐
	vec3 q = toward(p, -0.42);
	float pad = egg(q, vec3(-0.35, 0.0, 0.0), vec3(2.25, 2.1, 1.85));
	pad = smax(pad, q.x + 0.95, 0.35);
	r = both(r, vec2(pad, 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) cloth(p, SUIT, worn, pit, col, shine);
	else hard(p, VEST * 1.15, 0.30, worn, pit, col, shine);
}
#endif

// ── 어깨판. opt.x 가 체력 강화를 고른 정도(0, 1) ──
#ifdef AGENT_PAULDRON
vec2 shape(vec3 p) {
	vec3 q = toward(p, 0.45);
	float big = opt.x;
	vec3 rr = mix(vec3(2.75, 3.15, 2.9), vec3(3.55, 3.75, 3.3), big);
	vec3 c = mix(vec3(-0.05, 0.25, 0.1), vec3(-0.05, 0.05, 0.1), big);
	float top = egg(q, c, rr);
	top = max(top, -(egg(q, c, rr - 0.75)));
	float cutd = q.y - mix(1.05, 1.15, big) - 0.12 * q.x * q.x * 0.35;
	top = smax(top, cutd, 0.25);
	top = smin(top, hem(egg(q, c, rr) + 0.10, cutd + 0.15, 0.34), 0.25);
	top = groove(top, abs(q.x + 0.1) - mix(1.35, 1.75, big), 0.16, 0.18);
	vec2 r = vec2(top, 1.0);
	// 아랫단. 윗판 밑에서 한 겹 더 나온다.
	vec3 c2 = c + vec3(0.0, 0.75, 0.0);
	float low = egg(q, c2, rr * vec3(0.93, 1.02, 0.93));
	low = max(low, -(egg(q, c2, rr * vec3(0.93, 1.02, 0.93) - 0.6)));
	low = smax(smax(low, q.y - mix(3.15, 4.0, big) + 0.10 * q.x * q.x * 0.5, 0.25), -q.y + 0.4, 0.2);
	r = both(r, vec2(low, 2.0));
	if (big > 0.5) {
		float third = egg(q, c + vec3(0.0, 1.9, 0.0), rr * vec3(0.86, 1.0, 0.86));
		third = smax(smax(max(third, -(third + 0.6)), q.y - 5.5 + 0.06 * q.x * q.x, 0.25), 2.2 - q.y, 0.2);
		r = both(r, vec2(third, 3.0));
	}
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, SHELL, 0.50, worn, pit, col, shine);
	else if (id < 2.5) hard(p, GEAR * 1.05, 0.46, worn, pit, col, shine);
	else if (id < 3.5) hard(p, GEAR * 0.80, 0.44, worn, pit, col, shine);
	else metal(p, STEEL, worn, pit, col, shine);
}
#endif

// ── 손. 위는 아래팔(장갑 목), 아래는 총을 기준으로 놓인 손. 원점은 손목 ──
// opt.x: 0 손잡이를 쥔 앞쪽 손, 1 총 밑을 받친 뒤쪽 손(손바닥), 2 받친 손의 손가락 끝만, 3 총을 놓은 손
#ifdef AGENT_HAND
vec2 shape(vec3 p) {
	return hand_form(p, freed(opt.x));
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, DARK * 1.25, 0.30, worn, pit, col, shine);
	else hard(p, GEAR * 0.75, 0.44, worn, pit, col, shine);
}
#endif

// ── 총. opt.x 화력 강화 0~3, opt.y 다중 사격 0~3 ──
// 개머리판이 있는 짧은 소총. 원점은 손잡이를 쥔 손목, 총열은 y -1.8, 개머리 끝은 x -8.8 이다(AgentRig 의 BUTT 와 _tip_x).
// 화력이 오르면 총열이 굵고 길어지고 총구에 빛나는 고리가 생기며, 둥근 탄창과 총열 덮개가 차례로 붙는다.
#ifdef AGENT_GUN
vec2 shape(vec3 p) {
	float fb = opt.x;
	float ms = opt.y;
	float tip = 15.8 + (fb >= 1.0 ? 1.0 : 0.0) + (fb >= 3.0 ? 1.0 : 0.0);
	// 몸체. 위는 곧고, 아래는 탄창 꽂는 자리에서 한 단 내려온다.
	float body = slab(p, vec3(1.7, -2.15, 0.0), vec3(4.2, 0.95, 1.08), 0.32);
	body = min(body, slab(p, vec3(1.2, -0.95, 0.0), vec3(3.5, 0.85, 0.95), 0.30));
	body = min(body, slab(tilt(p, vec3(4.1, -0.4, 0.0), -0.12), vec3(4.1, -0.45, 0.0), vec3(1.25, 0.95, 1.0), 0.25));
	body = groove(body, abs(p.y + 1.36) - 0.02, 0.14, 0.16);
	body = max(body, -slab(p, vec3(1.5, -2.2, 1.2), vec3(1.25, 0.40, 0.35), 0.1));   // 탄피 나오는 창
	vec2 r = vec2(body, 1.0);
	// 개머리판. 위는 곧고 아래는 뒤로 갈수록 내려온다. 뒤끝의 검은 받침이 어깨에 닿는다.
	float tube = drum(p, vec3(-2.0, -2.0, 0.0), vec3(-7.6, -2.0, 0.0), 0.62, 0.15);
	float stock = slab(p, vec3(-6.15, -0.85, 0.0), vec3(2.3, 2.2, 0.82), 0.35);
	stock = smax(stock, dot(p - vec3(-4.4, -1.0, 0.0), normalize(vec3(0.50, 0.87, 0.0))), 0.35);
	stock = groove(stock, abs(p.y + 1.25) - 0.02, 0.15, 0.16);
	r = both(r, vec2(min(tube, stock), 2.0));
	r = both(r, vec2(slab(p, vec3(-8.35, -0.80, 0.0), vec3(0.45, 2.3, 0.92), 0.32), 6.0));
	// 손잡이와 방아쇠울, 탄창
	r = both(r, vec2(slab(tilt(p, vec3(-0.4, 1.4, 0.0), 0.28), vec3(-0.4, 1.5, 0.0), vec3(0.85, 2.05, 0.72), 0.4), 2.0));
	float guard_ = abs(slab(p, vec3(1.6, 0.35, 0.0), vec3(1.25, 0.85, 0.3), 0.5)) - 0.18;
	r = both(r, vec2(max(guard_, abs(p.z) - 0.34), 2.0));
	if (fb < 2.0) {
		// 앞으로 휜 탄창
		vec3 q = p;
		q.x -= 0.055 * (p.y - 0.4) * (p.y - 0.4) * step(0.4, p.y);
		float mag = slab(tilt(q, vec3(4.1, 0.4, 0.0), -0.10), vec3(4.15, 2.3, 0.0), vec3(1.0, 2.75, 0.70), 0.28);
		mag = groove(mag, abs(fract(p.y / 1.15) - 0.5) - 0.04, 0.14, 0.12);
		r = both(r, vec2(mag, 2.0));
	} else {
		float pan = drum(p, vec3(4.3, 2.3, -1.05), vec3(4.3, 2.3, 1.05), 2.6, 0.35);
		pan = groove(pan, length(p.xy - vec2(4.3, 2.3)) - 1.5, 0.16, 0.18);
		r = both(r, vec2(pan, 2.0));
		r = both(r, vec2(drum(p, vec3(4.3, 2.3, 0.9), vec3(4.3, 2.3, 1.32), 0.62, 0.15), 3.0));
	}
	// 총열 덮개. 받치는 손이 쥐는 자리다.
	float fore_ = slab(p, vec3(8.6, -1.85, 0.0), vec3(2.95, fb >= 3.0 ? 1.45 : 1.18, 1.15), 0.34);
	for (int i = 0; i < 4; i++) {
		fore_ = max(fore_, -slab(p, vec3(6.7 + 1.28 * float(i), -2.15, 1.25), vec3(0.42, 0.34, 0.42), 0.18));
	}
	r = both(r, vec2(fore_, 1.0));
	r = both(r, vec2(slab(p, vec3(5.1, -3.2, 0.0), vec3(6.3, 0.24, 0.48), 0.1), 2.0));       // 위쪽 홈대
	r = both(r, vec2(slab(p, vec3(10.7, -3.75, 0.0), vec3(0.26, 0.55, 0.28), 0.12), 2.0));    // 가늠쇠
	// 총열과 총구
	float thick = fb >= 1.0 ? 0.82 : 0.66;
	r = both(r, vec2(drum(p, vec3(10.5, -1.8, 0.0), vec3(tip, -1.8, 0.0), thick, 0.16), 3.0));
	float brake = drum(p, vec3(tip - 2.1, -1.8, 0.0), vec3(tip, -1.8, 0.0), fb >= 1.0 ? 1.18 : 0.98, 0.22);
	brake = max(brake, -slab(p, vec3(tip - 0.7, -1.8, 0.8), vec3(0.24, 0.62, 0.6), 0.1));
	r = both(r, vec2(brake, 3.0));
	r = both(r, vec2(drum(p, vec3(tip - 0.2, -1.8, 0.0), vec3(tip + 0.05, -1.8, 0.0), 0.55, 0.05), 7.0));
	if (fb >= 3.0) {
		// 총구 가까이까지 감싸는 굵은 덮개
		float shroud = slab(p, vec3(12.9, -1.85, 0.0), vec3(2.0, 1.32, 1.18), 0.42);
		for (int i = 0; i < 2; i++) {
			shroud = max(shroud, -slab(p, vec3(12.1 + 1.6 * float(i), -1.85, 1.3), vec3(0.48, 0.48, 0.5), 0.2));
		}
		r = both(r, vec2(shroud, 1.0));
	}
	if (ms >= 1.0) {
		// 다중 사격. 위아래로 벌어진 보조 총열이 부채꼴을 미리 보여 준다.
		float spread = ms < 1.5 ? 1.75 : 2.55;
		float aux = drum(p, vec3(8.2, -2.7, 0.0), vec3(tip - 0.5, -1.8 - spread, 0.0), 0.62, 0.15);
		aux = min(aux, drum(p, vec3(8.2, -0.9, 0.0), vec3(tip - 0.5, -1.8 + spread, 0.0), 0.62, 0.15));
		if (ms >= 3.0) {
			aux = min(aux, drum(p, vec3(8.6, -2.3, 0.7), vec3(tip - 0.3, -1.8 - spread * 0.5, 0.7), 0.56, 0.15));
			aux = min(aux, drum(p, vec3(8.6, -1.3, 0.7), vec3(tip - 0.3, -1.8 + spread * 0.5, 0.7), 0.56, 0.15));
		}
		r = both(r, vec2(aux, 3.0));
		r = both(r, vec2(slab(p, vec3(12.0, -1.8, 0.0), vec3(0.55, spread * 0.55 + 1.05, 1.40), 0.3), 1.0));
	}
	// 조준경. 뺨을 개머리에 대면 눈이 이 높이에 온다.
	r = both(r, vec2(slab(p, vec3(1.7, -3.65, 0.0), vec3(0.95, 0.45, 0.5), 0.12), 3.0));
	r = both(r, vec2(slab(p, vec3(1.7, -4.45, 0.0), vec3(1.65, 0.72, 0.72), 0.30), 2.0));
	r = both(r, vec2(drum(p, vec3(3.2, -4.45, 0.0), vec3(3.5, -4.45, 0.0), 0.48, 0.05), 4.0));
	// 빛나는 표시. 몸체 옆의 시안 띠, 총구의 주황 띠.
	r = both(r, vec2(slab(p, vec3(-1.05, -2.25, 1.05), vec3(1.05, 0.32, 0.16), 0.12), 4.0));
	if (fb >= 1.0) r = both(r, vec2(drum(p, vec3(tip - 2.05, -1.8, 0.0), vec3(tip - 1.15, -1.8, 0.0), 1.30, 0.1), fb >= 3.0 ? 4.0 : 5.0));
	if (fb >= 2.0) r = both(r, vec2(slab(p, vec3(4.1, -2.15, 1.08), vec3(1.35, 0.32, 0.16), 0.12), fb >= 3.0 ? 4.0 : 5.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, GUN * 1.25, 0.46, worn, pit, col, shine);
	else if (id < 2.5) hard(p, GUN * 0.70, 0.30, worn, pit, col, shine);
	else if (id < 3.5) { metal(p, GUN * 1.5, worn * 0.6, pit, col, shine); shine = 0.62; }
	else if (id < 4.5) { col = mix(CORE, vec3(0.85, 1.0, 1.0), 0.25); shine = 0.95; glow = 1.0; }
	else if (id < 5.5) { col = HOT; shine = 0.95; glow = 1.0; }
	else if (id < 6.5) { col = vec3(0.022, 0.024, 0.030); shine = 0.12; }
	else { col = vec3(0.01); shine = 0.1; }
}
#endif

// ── 배낭 ──────────────────────────────────────────────────
#ifdef AGENT_PACK
#define TURN (0.55 - bend)
vec2 shape(vec3 p) {
	// 앞뒤로 밀리는 것은 뼈가 한다. 여기서는 제자리에서 돌기만 한다.
	vec3 a = toward(p + vec3(-5.3 * (cos(TURN) - cos(0.55)), 0.0, 0.0), TURN);
	float box = slab(a, vec3(-5.3, -9.9, 0.0), vec3(1.75, 4.5, 3.55), 1.0);
	box = min(box, slab(a, vec3(-5.9, -12.9, 0.0), vec3(1.6, 1.35, 3.1), 0.8));
	box = groove(box, a.y + 8.3, 0.22, 0.24);
	box = groove(box, abs(a.z) - 2.35, 0.16, 0.14);
	vec2 r = vec2(box, 1.0);
	// 옆에 매단 통과 그것을 감은 띠
	float can = drum(a, vec3(-5.4, -7.6, 3.9), vec3(-5.4, -12.2, 3.9), 1.12, 0.35);
	r = both(r, vec2(can, 2.0));
	r = both(r, vec2(drum(a, vec3(-5.4, -8.9, 3.9), vec3(-5.4, -9.7, 3.9), 1.26, 0.1), 3.0));
	r = both(r, vec2(slab(a, vec3(-6.95, -10.0, 1.9), vec3(0.35, 1.9, 0.42), 0.2), 4.0));
	return r;
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, GEAR * 0.80, 0.40, worn, pit, col, shine);
	else if (id < 2.5) metal(p, STEEL * 0.9, worn, pit, col, shine);
	else if (id < 3.5) hard(p, DARK, 0.3, worn, pit, col, shine);
	else { col = CORE; shine = 0.95; glow = 1.0; }
}
#endif

// ── 허리 뒤로 늘어진 옷자락. 원점은 둘째 마디가 접히는 자리 ──
#ifdef AGENT_TAIL
float fall(vec3 q) {
	return smoothstep(-6.0, 8.0, q.y);
}
vec2 shape(vec3 p) {
	// 뒤에서 비스듬히 본 천 한 폭. 허리에서 넓게 시작해 끝으로 갈수록 좁아지며 비스듬히 잘린다.
	vec3 q = toward(p, -0.70);
	float t = fall(q);
	q.x -= 0.5 * t;
	float wide = mix(2.9, 1.0, t * t);
	float wave = 0.80 * cos(q.x * 2.05 + 0.4 + 0.5 * t) * mix(0.40, 1.0, t);
	float side = abs(q.x) - wide;
	float hem_y = q.y - 7.4 - 0.55 * q.x;
	float d = smax(abs(q.z - wave) - 0.42, max(side, max(-6.6 - q.y, hem_y)), 0.7);
	return vec2(d * 0.62, 1.0);
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	cloth(p, HOOD * mix(0.98, 0.76, fall(p)), 0.0, pit, col, shine);
}
#endif

// ── 활강 날개. opt.x 단계. 뿌리가 원점이고 왼쪽(뒤)으로 뻗는다 ──
#ifdef AGENT_WING
vec2 shape(vec3 p) {
	float g = opt.x;
	float l = g < 1.5 ? 18.0 : 25.0;
	float w = g < 1.5 ? 4.6 : 6.0;
	vec3 q = p;
	q.z += 0.10 * q.x - 0.62 * q.y;      // 윗면이 하늘을 보게 눕힌다
	// 앞전은 곧고 뒷전은 비스듬하다. 가운데가 두꺼운 날개 단면
	float k = clamp(-q.x / l, 0.0, 1.0);
	float top = -w * (0.26 + 0.86 * k);
	float low = mix(w * 0.34, -w * 0.62, smoothstep(0.10, 1.0, k));
	float mid = (top + low) * 0.5;
	float half_ = max((low - top) * 0.5, 0.05);
	float v = (q.y - mid) / half_;
	float thick = 0.95 * (1.0 - 0.6 * k) * sqrt(max(0.0, 1.0 - v * v * 0.85));
	float d = max(max(abs(q.y - mid) - half_, abs(q.z) - thick), max(q.x - 1.0, -l - q.x));
	d = max(d, dot(q.xy - vec2(-l, -w * 1.02), normalize(vec2(-0.86, 0.51)))) * 0.62;   // 끝은 칼끝처럼 비스듬하다
	d = groove(d, abs(q.x + l * 0.48 + 0.35 * q.y) - 0.02, 0.24, 0.26);
	vec2 r = vec2(d, q.x < -l * 0.48 - 0.35 * q.y ? 2.0 : 1.0);
	r = both(r, vec2(limb(q, vec3(0.6, -w * 0.22, 0.35), vec3(-l * 0.97, -w * 1.05, 0.15), 0.72, 0.42), 3.0));
	r = both(r, vec2(drum(q, vec3(0.1, 0.1, -1.0), vec3(0.1, 0.1, 1.55), 1.55, 0.35), 4.0));
	if (g >= 2.0) {
		float e = abs(q.y - low + 0.42) - 0.40;
		r = both(r, vec2(max(max(e, abs(q.z) - 0.72), max(q.x + l * 0.54, -l * 0.86 - q.x)) * 0.62, 5.0));
	}
	return r;
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, GEAR, 0.46, worn, pit, col, shine);
	else if (id < 2.5) hard(p, SHELL, 0.50, worn, pit, col, shine);
	else if (id < 3.5) metal(p, STEEL, worn, pit, col, shine);
	else if (id < 4.5) metal(p, GEAR * 0.55, worn, pit, col, shine);
	else { col = CORE; shine = 0.95; glow = 1.0; }
}
#endif

// ── 발목 분사구. opt.x 단계. 정강이 뼈 기준 ──
#ifdef AGENT_JET
vec2 shape(vec3 p) {
	float s = opt.x;
	float r1 = 1.05 + 0.22 * s;
	vec3 a = vec3(-2.75 - 0.2 * s, 5.6, 0.7);
	vec3 b = vec3(-3.35 - 0.3 * s, 10.4, 0.7);
	float body = drum(p, a, b, r1, 0.4);
	body = groove(body, abs(dot(p - a, normalize(b - a)) - 1.6) - 0.02, 0.18, 0.2);
	vec2 r = vec2(body, 1.0);
	float bell = max(limb(p, b, b + normalize(b - a) * 1.5, r1 * 0.75, r1 * 1.12), -limb(p, b + normalize(b - a) * 0.6, b + normalize(b - a) * 2.6, r1 * 0.55, r1 * 1.05));
	r = both(r, vec2(bell, 2.0));
	r = both(r, vec2(limb(p, vec3(-1.2, 6.4, 0.4), a + vec3(0.0, 0.9, 0.0), 0.62, 0.62), 2.0));
	r = both(r, vec2(ball(p, b + normalize(b - a) * 0.25, r1 * 0.62), 3.0));
	return r;
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, GEAR * 1.05, 0.46, worn, pit, col, shine);
	else if (id < 2.5) metal(p, GEAR * 0.55, worn, pit, col, shine);
	else { col = CORE * 0.8; shine = 0.95; glow = 0.75; }
}
#endif

// ── 수류탄. 원점은 몸통 가운데 ──
#ifdef AGENT_FRAG
vec2 shape(vec3 p) {
	vec3 q = toward(p, 0.4);
	float body = egg(q, vec3(0.0), vec3(1.85, 2.1, 1.85));
	body = groove(body, abs(q.y - 0.55) - 0.02, 0.2, 0.22);
	vec2 r = vec2(body, 1.0);
	r = both(r, vec2(drum(q, vec3(0.0, -1.6, 0.0), vec3(0.0, -2.75, 0.0), 0.85, 0.2), 2.0));
	r = both(r, vec2(limb(q, vec3(0.6, -2.55, 0.0), vec3(1.55, -0.6, 0.0), 0.32, 0.28), 2.0));
	r = both(r, vec2(smax(body - 0.1, abs(q.y + 0.35) - 0.42, 0.15), 3.0));
	return r;
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, vec3(0.80, 0.36, 0.10), 0.46, worn, pit, col, shine);
	else if (id < 2.5) metal(p, STEEL, worn, pit, col, shine);
	else { col = HOT; shine = 0.95; glow = 0.9; }
}
#endif

// ── 어깨에서 허리로 두른 띠 ──
#ifdef AGENT_SASH
#define TURN (0.55 - bend)
vec2 shape(vec3 p) {
	vec3 a = toward(p, TURN);
	float d = egg(a, vec3(-0.35, -11.4, 0.0), vec3(5.35, 6.6, 5.3));
	d = smin(d, limb(a, vec3(-0.35, -8.0, 0.0), vec3(-0.25, -2.0, 0.0), 4.55, 4.35), 1.6);
	float e = dot(a - vec3(0.0, -9.4, 0.0), normalize(vec3(0.10, -0.62, 0.78)));
	vec2 r = vec2(smax(max(d - 0.42, -(d + 0.5)), abs(e) - 0.95, 0.2), 1.0);
	float along = dot(a, normalize(vec3(0.55, 0.65, 0.52)));
	float cell = (fract(along / 3.1) - 0.5) * 3.1;
	r = both(r, vec2(smax(max(abs(cell) - 1.05, abs(e) - 1.15), d - 0.95, 0.35), 2.0));
	return r;
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, DARK * 1.1, 0.28, worn, pit, col, shine);
	else { cloth(p, VEST * 1.15, worn, pit, col, shine); shine = 0.26; }
}
#endif

// ── 비상 부활 상자. opt.x 단계. 등 위쪽 ──
#ifdef AGENT_REVIVE
vec2 shape(vec3 p) {
	float s = opt.x;
	float k = 0.86 + 0.14 * s;
	vec3 a = toward(p, 0.55);
	vec3 c = vec3(-5.4 * k, -15.4 * k, 1.3);
	float box = slab(a, c, vec3(1.9, 2.3 * k, 2.6), 0.7);
	box = groove(box, abs(a.y - c.y) - 1.45, 0.16, 0.18);
	vec2 r = vec2(box, 1.0);
	r = both(r, vec2(drum(a, c + vec3(-0.2, 0.0, 2.3), c + vec3(-0.2, 0.0, 2.95), 1.35 + 0.1 * s, 0.22), 2.0));
	r = both(r, vec2(egg(a, c + vec3(-0.2, 0.0, 2.8), vec3(0.95 + 0.1 * s, 0.95 + 0.1 * s, 0.5)), 3.0));
	if (s >= 3.0) {
		vec3 h = a - c - vec3(-0.6, 0.0, 0.0);
		float ringd = length(vec2(length(h.xy) - 3.9, h.z)) - 0.42;
		r = both(r, vec2(max(ringd, h.x - 0.8), 3.0));
	}
	return r;
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, GEAR * 0.72, 0.42, worn, pit, col, shine);
	else if (id < 2.5) metal(p, STEEL, worn, pit, col, shine);
	else { col = REVIVE; shine = 0.95; glow = 1.0; }
}
#endif

// ── 체력 강화의 덧댄 판. opt.x: 0 팔뚝, 1 허벅지, 2 가슴, 3 투구 ──
#ifdef AGENT_PLATE
vec2 shape(vec3 p) {
	vec2 r = vec2(100.0, 1.0);
	if (opt.x < 0.5) {
		vec3 q = toward(p, -0.35);
		float d = limb(q, vec3(0.0, 0.6, 0.0), vec3(0.0, 6.0, 0.0), 2.65, 2.1);
		d = smax(smax(max(d, -(d + 0.6)), q.x + 0.3, 0.3), max(0.3 - q.y, q.y - 5.0), 0.3);
		d = groove(d, abs(q.y - 2.6) - 0.02, 0.18, 0.2);
		r = vec2(d, 1.0);
	} else if (opt.x < 1.5) {
		vec3 q = toward(p, 0.42);
		float d = limb(q, vec3(0.05, 0.2, 0.0), vec3(0.0, 11.0, 0.0), 4.0, 3.1);
		d = smax(smax(max(d, -(d + 0.7)), 0.8 - q.x, 0.4), max(1.0 - q.y - 0.2 * q.z * q.z * 0.3, q.y - 8.8 + 0.12 * q.z * q.z), 0.4);
		d = groove(d, abs(q.y - 3.4) - 0.02, 0.18, 0.2);
		r = vec2(d, 1.0);
	} else if (opt.x < 2.5) {
		vec3 q = toward(p + vec3(4.55 * (cos(0.55 - bend) - cos(0.55)), 0.0, 0.0), 0.55 - bend);
		float d = slab(tilt(q, vec3(4.6, -11.0, 0.0), -0.12), vec3(4.55, -11.2, 0.0), vec3(1.15, 4.0, 3.75), 0.95);
		d = max(d, -drum(q, vec3(2.0, -11.7, 0.0), vec3(8.0, -11.95, 0.0), 2.3, 0.2));
		d = groove(d, abs(abs(q.z) - 2.9) - 0.02, 0.18, 0.2);
		r = vec2(d, 1.0);
	} else {
		vec3 q = toward(p, 0.52);
		float h = egg(q, vec3(-0.4, -5.7, 0.0), vec3(5.2, 5.75, 4.95));
		float d = max(h, -(h + 0.75));
		float brow = smax(smax(d, q.y + 7.9 - 0.035 * q.z * q.z, 0.3), -4.4 - q.x, 0.3);
		float ear = smax(smax(d, abs(q.x + 2.75) - 1.75, 0.3), abs(q.y + 5.2) - 3.1, 0.3);
		r = vec2(min(brow, ear), 1.0);
		r = both(r, vec2(slab(tilt(q, vec3(4.4, -8.3, 0.0), 0.22), vec3(4.3, -8.35, 0.0), vec3(1.75, 0.42, 3.1), 0.3), 1.0));
		r = both(r, vec2(drum(q, vec3(-2.6, -5.4, 4.2), vec3(-2.6, -5.4, 5.0), 1.15, 0.2), 2.0));
		r = both(r, vec2(egg(q, vec3(-2.6, -5.4, 4.95), vec3(0.78, 0.78, 0.35)), 3.0));
	}
	return r;
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, SHELL, 0.52, worn, pit, col, shine);
	else if (id < 2.5) metal(p, STEEL, worn, pit, col, shine);
	else { col = CORE; shine = 0.95; glow = 1.0; }
}
#endif
