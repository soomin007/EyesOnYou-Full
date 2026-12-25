// 드론. 남보라로 칠한 여섯모 기체의 앞뒤로 팔을 뻗어 회전날개를 달고, 배 밑 집게로 폭탄을 문다. 앞쪽의 큰 외눈은 짐벌에 든 카메라다.
// 치수와 뼈의 자리는 scripts/gfx/actors/DroneRig.gd 와 같다. 원점은 몸 가운데이고 오른쪽이 앞이다.

#include "res://tools/bake/machine_parts.gdshaderinc"

const vec3 INDIGO = vec3(0.262, 0.288, 0.425);
const vec3 INDIGO_DEEP = vec3(0.175, 0.192, 0.288);
const vec3 MARK = vec3(0.930, 0.780, 0.180);          // 경비의 어깨에 있는 두 줄과 같은 표시
const vec3 STEEL = vec3(0.600, 0.620, 0.690);
const vec3 DARK = vec3(0.145, 0.150, 0.215);
const vec3 IRIS = vec3(0.880, 0.930, 1.000);
const vec3 BOMB = vec3(1.000, 0.430, 0.110);
const vec3 SPARK = vec3(1.000, 0.800, 0.360);

const vec2 EYE_AT = vec2(3.4, -0.4);

// 여섯모 몸. 앞에서 본 윤곽을 따라 여섯 면이 비스듬히 깎여 가운데 판으로 모인다.
float hexa(vec3 q, float grow) {
	vec2 at[6] = {vec2(-10.6, 0.2), vec2(-6.0, -8.0), vec2(6.4, -8.0), vec2(11.0, -0.4), vec2(6.4, 7.0), vec2(-5.6, 7.0)};
	float d = abs(q.z) - 7.6 - grow;
	float slope = 0.0;
	for (int i = 0; i < 6; i++) {
		vec2 a = at[i];
		vec2 b = at[(i + 1) % 6];
		vec2 n = normalize(vec2(b.y - a.y, a.x - b.x));
		float e = dot(q.xy - a, n) - grow;
		float k = i == 0 || i == 1 ? 0.62 : 0.74;               // 위쪽 면은 더 눕혀 빛을 넓게 받는다
		slope = e * k + abs(q.z) * sqrt(1.0 - k * k) - 3.6;
		d = smax(d, smax(slope, e, 0.45), 0.40);
	}
	return d;
}

// ── 몸통. 팔, 눈구멍, 눈꺼풀 덮개, 옆 틈, 안테나까지 한 덩어리 ──
#ifdef DRONE_HULL
vec2 shape(vec3 p) {
	vec3 q = above(p, 6.0);
	float d = hexa(q, 0.0);
	// 판을 이어 붙인 자리
	float front = step(0.0, q.z);
	d = groove(d, max(abs(q.x + 4.3 - 0.28 * q.y), -1.2 - q.y), 0.34, 0.45 * front);
	d = groove(d, max(abs(q.y - 3.4 - 0.06 * q.x) - 0.02, q.x + 3.4), 0.30, 0.34 * front);
	// 뒤쪽 환기 틈 셋
	for (int i = 0; i < 3; i++) {
		vec2 c = vec2(-8.0 + 1.75 * float(i), 1.3);
		vec2 k = r2(-0.42) * (q.xy - c);
		d = max(d, -max(box2(k, vec2(0.0), vec2(0.46, 1.75), 0.4), 1.5 - q.z));
	}
	vec2 r = vec2(d, 1.0);
	// 팔. 위에 전선 하나가 따라간다.
	float arm = smin(limb(q, vec3(-5.0, -4.3, 0.0), vec3(-14.6, -6.6, 0.0), 2.35, 1.55), limb(q, vec3(5.4, -4.3, 0.0), vec3(14.6, -6.6, 0.0), 2.35, 1.55), 0.2);
	r = both(r, vec2(arm, 5.0));
	r = both(r, vec2(bent_tube(q, vec3(-4.6, -7.0, 2.4), vec3(-9.5, -8.8, 2.4), vec3(-14.4, -7.4, 1.4), 0.55), 4.0));
	for (int i = 0; i < 2; i++) {
		float x = i == 0 ? -9.4 : 9.6;
		r = both(r, vec2(drum(q, vec3(x - 0.6, -5.45, 0.0), vec3(x + 0.6, -5.6, 0.0), 2.55, 0.3), 3.0));      // 팔을 죄는 고리
	}
	// 눈구멍. 쇠 테 안에 검은 유리가 들어앉았다.
	vec3 e = q - vec3(EYE_AT, 0.0);
	float rim = length(e.xy);
	float ring = max(max(rim - 6.2, 4.7 - rim), max(e.z - 10.4, 3.0 - e.z));
	ring = smax(ring, rim + e.z * 0.8 - 14.0, 0.3);
	r = both(r, vec2(ring, 3.0));
	float well = max(rim - 4.8, max(e.z - 7.8 + 0.045 * rim * rim, 3.0 - e.z));
	r.x = max(r.x, -max(rim - 4.75, 4.0 - e.z));
	r = both(r, vec2(well, 2.0));
	for (int i = 0; i < 3; i++) {
		float g = 0.55 + 1.05 * float(i);
		r = both(r, vec2(bolt(e, vec3(cos(g) * 5.45, sin(g) * 5.45, 10.3), 0.52), 4.0));
	}
	// 눈 위로 내려온 덮개. 눈두덩처럼 앞으로 나와 그늘을 드리운다. 몸과 사이가 떠 있고 양 끝을 볼트로 잡았다.
	vec2 h = e.xy - vec2(0.2, 0.4);
	float lid = max(abs(length(h) - 7.15) - 1.05, side_of(e.xy, vec2(0.0, -2.7), vec2(-0.20, 0.98)));
	r.x = max(r.x, -max(lid - 0.70, 2.0 - e.z));
	float hood = max(lid, max(e.z - 13.2 + 0.05 * dot(h, h) * 0.5, 2.0 - e.z));
	r = both(r, vec2(hood * 0.92, 6.0));
	r = both(r, vec2(bolt(e, vec3(6.7, -3.0, 11.6), 0.70), 3.0));
	// 뒤로 처진 안테나
	r = both(r, vec2(limb(q, vec3(-7.0, 1.6, -1.0), vec3(-13.0, 4.0, -1.0), 0.62, 0.42), 4.0));
	r = both(r, vec2(ball(q, vec3(-13.2, 4.1, -1.0), 1.15), 3.0));
	// 배 밑의 집게 받침
	r = both(r, vec2(slab(q, vec3(0.4, 7.0, 1.0), vec3(5.2, 1.0, 3.6), 0.4), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 6.0);
	glow = 0.0;
	if (id < 1.5) {
		vec3 paint_ = mix(INDIGO, INDIGO_DEEP, smoothstep(3.1, 3.5, q.y - 0.06 * q.x) * 0.8);                  // 배 쪽은 짙은 색
		vec2 m = r2(-0.42) * (q.xy - vec2(-6.0, -3.9));
		float bars_ = max(abs(abs(m.x) - 0.95) - 0.52, abs(m.y) - 1.75);
		paint_ = mix(paint_, MARK, smoothstep(0.12, -0.12, bars_) * step(0.0, q.z));
		painted(q, paint_, 0.50, 0.15, worn * 1.15, pit, col, shine);
	}
	else if (id < 2.5) glass(vec3(0.020, 0.024, 0.045), col, shine);
	else if (id < 3.5) steel(q, STEEL * 0.74, worn, pit, col, shine);
	else if (id < 4.5) { rubber(q, DARK * 0.9, worn, pit, col, shine); shine = 0.4; }
	else if (id < 5.5) painted(q + 9.0, INDIGO_DEEP * 1.12, 0.48, 0.2, worn, pit, col, shine);
	else painted(q + 20.0, vec3(0.350, 0.370, 0.950), 0.54, 0.0, worn * 0.8, pit, col, shine);
}
#endif

// ── 모터. 팔 끝에서 회전날개를 돌린다. 원점은 팔 끝 ──
#ifdef DRONE_MOTOR
vec2 shape(vec3 p) {
	vec3 q = above(p, 2.0);
	float can = drum(q, vec3(0.0, -2.4, 0.0), vec3(0.0, 4.2, 0.0), 2.75, 0.7);
	can = groove(can, abs(fract(q.y / 1.5 + 0.2) - 0.5) * 1.5 - 0.02, 0.34, 0.42 * step(-1.2, q.y) * step(q.y, 2.9));
	vec2 r = vec2(can, 1.0);
	r = both(r, vec2(drum(q, vec3(0.0, 3.4, 0.0), vec3(0.0, 5.0, 0.0), 2.05, 0.6), 2.0));
	r = both(r, vec2(drum(q, vec3(0.0, -5.6, 0.0), vec3(0.0, -2.0, 0.0), 0.85, 0.2), 2.0));
	r = both(r, vec2(egg(q, vec3(0.0, -5.2, 0.0), vec3(1.75, 1.05, 1.75)), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 2.0);
	glow = 0.0;
	if (id < 1.5) painted(q + 4.0, INDIGO_DEEP * 1.18, 0.52, 0.0, worn * 0.30, pit, col, shine);
	else steel(q, STEEL * 0.8, worn, pit, col, shine);
}
#endif

// ── 멎은 날개. 도는 동안에는 번진 원판만 보이고 떨어질 때 드러난다 ──
#ifdef DRONE_BLADE
vec2 shape(vec3 p) {
	vec3 q = above(p, 0.0);
	float s = abs(q.x);
	float twist = q.z * 0.16 * sign(q.x);
	float d = max(max(abs(q.y + twist) - 0.32, abs(q.z) - 1.5 + 0.05 * s), s - 8.8);
	return vec2(d * 0.9, 1.0);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	rubber(p, vec3(0.235, 0.240, 0.275), worn, pit, col, shine);
	col = mix(col, vec3(0.88, 0.82, 0.34), smoothstep(7.0, 7.3, abs(p.x)));          // 끝에 칠한 노란 띠
	shine = 0.42;
}
#endif

// ── 눈. 조리개 둘레가 희게 빛난다. 원점은 눈동자 가운데 ──
#ifdef DRONE_IRIS
vec2 shape(vec3 p) {
	float rim = length(p.xy);
	float d = max(rim - 3.15, abs(p.z) - 1.2 + 0.07 * rim * rim);
	d += 0.7 * smoothstep(1.45, 1.10, rim) * step(0.0, p.z);
	return vec2(d, 1.0);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	float rim = length(p.xy);
	float leaf = abs(fract(atan(p.y, p.x) / PI2 * 9.0 + rim * 0.10) - 0.5) * 2.0;           // 조리개 날
	float spot = smoothstep(0.80, 0.50, length(p.xy - vec2(-0.85, -0.95)));
	float hole = smoothstep(1.35, 1.15, rim) * (1.0 - spot);
	col = IRIS * mix(0.52, 0.92, smoothstep(3.1, 1.7, rim)) * mix(0.72, 1.0, smoothstep(0.04, 0.26, leaf));
	col = mix(col, vec3(0.020, 0.024, 0.050), hole);
	col = mix(col, vec3(1.0), spot);
	shine = 0.95;
	glow = 1.0 - hole;
}
#endif

// ── 폭탄. 두 쪽을 맞물린 주황 껍데기. 앞의 신관이 노랗게 켜져 있다 ──
// 떨어뜨리려고 매단 것인지를 이 주황색으로 알아보므로 껍데기를 띠나 때로 가리지 않는다.
#ifdef DRONE_BOMB
vec2 shape(vec3 p) {
	vec3 q = above(p, 3.8);
	float d = ball(q, vec3(0.0), 4.05);
	d = groove(d, abs(q.y - 0.25 + 0.04 * q.x), 0.24, 0.22 * step(0.0, q.z));
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(drum(q, vec3(0.0, -5.0, 0.0), vec3(0.0, -3.6, 0.0), 1.5, 0.3), 3.0));
	r = both(r, vec2(drum(q, vec3(1.2, 0.55, 3.2), vec3(1.25, 0.6, 4.3), 1.35, 0.2), 2.0));
	r = both(r, vec2(ball(q, vec3(1.25, 0.6, 4.2), 0.95), 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 3.8);
	glow = 0.0;
	if (id < 1.5) painted(q, BOMB, 0.52, 0.0, worn * 0.4, pit * 0.7, col, shine);
	else if (id < 2.5) steel(q, vec3(0.34, 0.32, 0.32), worn, pit, col, shine);
	else if (id < 3.5) steel(q, STEEL * 0.6, worn, pit, col, shine);
	else { col = SPARK; shine = 0.95; glow = 1.0; }
}
#endif

// ── 집게 한 짝. opt.x 가 1 이면 오른쪽, -1 이면 왼쪽. 원점은 돌아가는 축 ──
#ifdef DRONE_CLAW
vec2 shape(vec3 p) {
	vec3 q = above(p, 1.6);
	q.x *= opt.x;
	float d = limb(q, vec3(0.2, 0.0, 0.0), vec3(2.9, 3.3, 0.0), 1.15, 0.95);
	d = smin(d, limb(q, vec3(2.9, 3.3, 0.0), vec3(0.9, 7.0, 0.0), 0.95, 0.70), 0.35);
	d = max(d, abs(q.z) - 1.35);
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(drum(q, vec3(0.0, 0.0, -1.7), vec3(0.0, 0.0, 1.8), 1.25, 0.25), 2.0));
	r = both(r, vec2(drum(q, vec3(2.9, 3.3, -1.5), vec3(2.9, 3.3, 1.7), 0.72, 0.2), 2.0));
	r = both(r, vec2(slab(q, vec3(0.75, 6.5, 0.0), vec3(0.55, 1.0, 1.5), 0.3), 3.0));          // 끝에 댄 고무
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 1.6);
	glow = 0.0;
	if (id < 1.5) steel(q, STEEL * 0.92, worn, pit, col, shine);
	else if (id < 2.5) steel(q, STEEL * 0.55, worn, pit, col, shine);
	else rubber(q, vec3(0.10, 0.10, 0.11), worn, pit, col, shine);
}
#endif
