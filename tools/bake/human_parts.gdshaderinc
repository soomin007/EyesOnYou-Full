// 사람형 인물이 함께 쓰는 재질과 부품. 손과 장화는 인물마다 색과 크기만 다르다.
// 좌표는 그 부품이 붙는 뼈가 원점이고 단위는 게임 픽셀이다.
// 두 마디짜리 부품(다리, 장화, 소매, 장갑)은 관절이 원점이고 bend 가 굽힌 각도다. 위 마디가 -bend/2, 아래 마디가 +bend/2 만큼 돌아 있다.
// 여러 부품을 이어 붙여 굽는 파일(agent_back_parts)은 이것을 여러 번 불러온다. 그래도 한 번만 정의한다.
#ifndef HUMAN_PARTS
#define HUMAN_PARTS

uniform float bend = 0.0;
uniform vec4 opt = vec4(0.0);

const vec3 DUST = vec3(0.40, 0.385, 0.36);
const vec3 BARE = vec3(0.56, 0.53, 0.52);           // 칠이 벗겨져 드러난 쇠

// 광택: 0~0.55 천에서 매끈한 칠, 0.6~0.82 금속, 0.9~1 유리와 옻칠
void cloth(vec3 p, vec3 base, float worn, float pit, inout vec3 col, inout float shine) {
	float mott = cloudy(p * 0.55 + 5.0);
	col = base * (0.93 + 0.14 * mott);
	col = mix(col, col * vec3(0.72, 0.76, 0.86), pit * 0.35);
	col = mix(col, min(col * 1.10, vec3(1.0)), smoothstep(0.15, 0.6, worn) * 0.5);
	shine = 0.10;
}

void hard(vec3 p, vec3 base, float gloss, float worn, float pit, inout vec3 col, inout float shine) {
	float mott = cloudy(p * 0.8 + 31.0);
	col = base * (0.95 + 0.10 * mott);
	col = mix(col, col * 0.62, pit * 0.45);
	shine = gloss;
	// 모서리는 칠이 닳아 밝다
	float chip = smoothstep(0.22, 0.50, worn + (cloudy(p * 1.9 + 3.0) - 0.5) * 0.35);
	col = mix(col, min(col * 1.35 + 0.05, vec3(1.0)), chip * 0.55);
	shine = mix(shine, shine + 0.08, chip);
}

void metal(vec3 p, vec3 base, float worn, float pit, inout vec3 col, inout float shine) {
	col = base * (0.92 + 0.16 * cloudy(p * 1.1 + 17.0));
	col = mix(col, col * 0.5, pit * 0.5);
	float bare = smoothstep(0.20, 0.45, worn + (cloudy(p * 2.3) - 0.5) * 0.3);
	col = mix(col, vec3(0.66, 0.68, 0.71), bare * 0.6);
	shine = mix(0.66, 0.76, bare);
}

// 칠한 쇠. 새 장난감처럼 번들거리지 않도록 무광에 가깝게 두고, 까닭이 있는 자국만 남긴다.
// 넓게 바랜 자리, 위에서 아래로 흘러내린 때, 부딪히는 모서리에서 벗겨진 칠. rough 가 크면 더 많이 벗겨지고(음수면 덜) grime 이 크면 때가 짙다.
void painted(vec3 p, vec3 base, float rough, float grime, float worn, float pit, inout vec3 col, inout float shine) {
	hard(p, base, 0.31, worn * 0.4, pit, col, shine);
	float faded = smoothstep(0.46, 0.72, cloudy(p * 0.38 + 70.0));
	col = mix(col, col * vec3(0.94, 1.02, 1.04) + 0.018, faded * 0.8);
	shine -= 0.07 * faded;
	float run = smoothstep(0.44, 0.70, cloudy(p * vec3(1.5, 0.34, 1.5) + 40.0));
	col *= 1.0 - grime * run;
	col = mix(col, col * vec3(0.52, 0.46, 0.50), pit * 0.55);
	float edge_ = worn * (0.92 + 0.34 * rough) + (cloudy(p * 1.6 + 9.0) - 0.5) * 0.55;
	col = mix(col, base * vec3(0.42, 0.34, 0.38), smoothstep(0.40, 0.50, edge_) * 0.55);       // 칠이 들뜬 어두운 테
	float chip = smoothstep(0.52, 0.62, edge_);
	col = mix(col, BARE, chip * 0.9);
	shine = mix(shine, 0.66, chip);
}

void armor(vec3 p, vec3 base, float rough, float worn, float pit, inout vec3 col, inout float shine) {
	painted(p, base, rough, 0.26, worn, pit, col, shine);
}

// ── 손. 위는 아래팔(장갑 목), 아래는 총을 기준으로 놓인 손. 원점은 손목. 재질 1 장갑, 2 덧댄 판과 끈 ──

float finger(vec3 p, vec3 a, vec3 b, vec3 c, float r) {
	return smin(limb(p, a, b, r, r * 0.95), limb(p, b, c, r * 0.95, r * 0.82), 0.18);
}

// 총을 받치는 손바닥은 45도부터 굽는다. 그보다 펴진 첫 장(30도)에는 총을 놓고 가볍게 쥔 손을 둔다.
// 뛰면서 휘두르는 빈손이 이 장을 쓴다(HumanRig 의 limp).
float freed(float way) {
	return way > 0.5 && way < 1.5 && bend < 0.6 ? 3.0 : way;
}

// way: 0 손잡이를 쥔 앞쪽 손, 1 총 밑을 받친 뒤쪽 손(손바닥), 2 받친 손의 손가락 끝만, 3 아무것도 쥐지 않은 손. bent 는 손목을 굽힌 각도다
vec2 hand_bent(vec3 p, float way, float bent) {
	vec3 a = vec3(r2(bent * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bent * 0.5) * p.xy, p.z);
	float cuff = limb(a, vec3(0.0, -3.0, 0.0), vec3(0.0, -0.2, 0.0), 1.95, 1.55);
	cuff = smax(cuff, -2.7 - a.y, 0.25);
	cuff = smin(cuff, hem(limb(a, vec3(0.0, -3.0, 0.0), vec3(0.0, -0.2, 0.0), 1.95, 1.55), a.y + 2.5, 0.36), 0.25);
	float grip = 100.0;
	vec2 r = vec2(100.0, 1.0);
	if (way < 0.5) {
		// 손등이 보는 쪽을 향한다. 엄지는 총 너머로 넘어가고 집게손가락은 방아쇠를 따라 뻗는다.
		float palm = slab(tilt(b, vec3(0.1, 1.0, 0.0), 0.25), vec3(0.05, 1.15, 0.75), vec3(1.35, 1.65, 0.75), 0.65);
		palm = smin(palm, ball(b, vec3(-0.3, -0.1, 0.4), 1.35), 0.8);
		grip = palm;
		for (int i = 0; i < 3; i++) {
			float y = 0.75 + 0.92 * float(i);
			grip = smin(grip, finger(b, vec3(0.75 - 0.12 * float(i), y, 1.35), vec3(1.95 - 0.16 * float(i), y + 0.12, 0.85), vec3(1.75 - 0.16 * float(i), y + 0.22, -0.55), 0.52), 0.16);
		}
		grip = smin(grip, finger(b, vec3(0.75, -0.15, 1.25), vec3(2.1, -0.35, 1.05), vec3(3.2, -0.25, 0.9), 0.48), 0.2);
		r = vec2(smin(cuff, grip, 0.7), 1.0);
		r = both(r, vec2(slab(tilt(b, vec3(0.1, 1.0, 0.0), 0.25), vec3(-0.1, 0.75, 1.55), vec3(0.85, 0.95, 0.22), 0.18), 2.0));
	} else if (way < 1.5) {
		float palm = slab(b, vec3(0.6, 0.85, -0.2), vec3(1.95, 0.75, 1.5), 0.6);
		palm = smin(palm, ball(b, vec3(-0.6, 0.55, -0.5), 1.35), 0.8);
		r = vec2(smin(cuff, palm, 0.8), 1.0);
	} else if (way < 2.5) {
		for (int i = 0; i < 4; i++) {
			float x = -0.75 + 0.86 * float(i);
			grip = smin(grip, finger(b, vec3(x, 1.15, 0.6), vec3(x + 0.05, 0.75, 1.75), vec3(x + 0.12, -0.35, 1.95), 0.46), 0.10);
		}
		r = vec2(grip, 1.0);
	} else {
		float palm = slab(b, vec3(0.35, 1.0, 0.2), vec3(1.35, 1.25, 0.8), 0.6);
		grip = palm;
		for (int i = 0; i < 4; i++) {
			float y = 0.25 + 0.62 * float(i);
			grip = smin(grip, finger(b, vec3(1.2, y, 0.6), vec3(2.35, y + 0.15, 0.75), vec3(2.65, y + 0.35, -0.1), 0.46), 0.14);
		}
		r = vec2(smin(cuff, grip, 0.7), 1.0);
	}
	if (way < 1.5 || way > 2.5) {
		r = both(r, vec2(band(limb(a, vec3(0.0, -3.0, 0.0), vec3(0.0, -0.2, 0.0), 1.95, 1.55), a.y + 1.35, 0.36, 0.26), 2.0));
	}
	return r;
}

vec2 hand_form(vec3 p, float way) {
	return hand_bent(p, way, bend);
}

// ── 장화. 위는 정강이, 아래는 발. 원점은 발목. 재질 1 가죽, 2 밑창, 3 덧댐과 끈, 4 버클 ──

vec2 boot_bent(vec3 p, float bent) {
	vec3 a = vec3(r2(bent * 0.5) * p.xy, p.z);
	vec3 b = vec3(r2(-bent * 0.5) * p.xy, p.z);
	float leg = limb(a, vec3(0.05, -5.6, 0.0), vec3(-0.1, -0.2, 0.0), 2.35, 2.05);
	leg = smax(leg, -5.55 - a.y, 0.25);
	leg = smin(leg, hem(limb(a, vec3(0.05, -5.6, 0.0), vec3(-0.1, -0.2, 0.0), 2.35, 2.05) - 0.05, a.y + 5.35, 0.42), 0.3);
	float foot = limb(b, vec3(-0.75, 0.35, 0.0), vec3(3.7, 1.05, 0.0), 1.95, 1.42);
	foot = smin(foot, ball(b, vec3(-0.9, 0.5, 0.0), 1.95), 0.8);
	foot = smin(foot, limb(b, vec3(0.5, -0.9, 0.0), vec3(2.7, 0.45, 0.0), 1.55, 1.30), 1.0);
	float d = smin(leg, foot, 1.5);
	d -= 0.20 * fold(atan(p.y, p.x + 2.6) * 2.4) * exp(-dot(p.xy - vec2(1.2, -0.2), p.xy - vec2(1.2, -0.2)) / 4.0);
	d = smax(d, b.y - 1.75, 0.2);
	vec2 r = vec2(d, 1.0);
	// 밑창. 뒤꿈치가 두껍고 발가락 쪽이 살짝 들린다.
	float up = 0.10 * smoothstep(2.5, 5.5, b.x);
	float sole = slab(b, vec3(1.35, 1.88 - up, 0.0), vec3(4.35, 0.55, 2.05), 0.5);
	sole = smax(sole, length((b.xz - vec2(1.35, 0.0)) / vec2(4.35, 2.15)) * 2.15 - 2.2, 0.4);
	sole = max(sole, -slab(b, vec3(1.05, 2.42, 0.0), vec3(0.75, 0.42, 3.0), 0.1));
	sole = groove(sole, abs(fract(b.x / 1.05) - 0.5) - 0.02, 0.20, 0.24 * smoothstep(1.9, 2.3, b.y));
	r = both(r, vec2(sole, 2.0));
	// 발끝 덧댐, 발목 끈과 버클, 신발끈
	float cap_ = smax(foot - 0.16, 3.4 - b.x + 0.25 * b.z * b.z * 0.3, 0.25);
	r = both(r, vec2(max(cap_, b.y - 1.55), 3.0));
	r = both(r, vec2(band(leg, a.y + 2.2 + 0.18 * a.x, 0.42, 0.34), 3.0));
	r = both(r, vec2(slab(a, vec3(0.5, -2.35, 2.35), vec3(0.62, 0.55, 0.35), 0.15), 4.0));
	return r;
}

vec2 boot_form(vec3 p) {
	return boot_bent(p, bend);
}

#endif
