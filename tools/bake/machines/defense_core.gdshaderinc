// 지켜야 할 코어. 치수는 scripts/DefenseCore.gd 의 옛 그림과 같다. 원점은 바닥 가운데다.
//
// 바닥판에 박은 받침에서 두꺼운 팔 둘이 솟아 가운데의 고리를 물고, 위에서 덮개가 두 팔을 묶는다. 뒤의 기둥은 식히는 날이 촘촘한
// 방열기이고, 받침 옆에서 나온 냉각관이 팔 속으로 들어간다. 고리 속의 빛은 게임이 그 위에 그린다.

const float UNIT = 2.0;

#include "res://tools/bake/machine_parts.gdshaderinc"

const vec3 PAINT_C = vec3(0.252, 0.278, 0.330);
const vec3 PAINT_DEEP = vec3(0.172, 0.190, 0.228);
const vec3 IRON = vec3(0.500, 0.530, 0.575);
const vec3 COPPER = vec3(0.430, 0.300, 0.230);
const vec3 DARK = vec3(0.040, 0.045, 0.055);

const float FRONT = 26.0;
const vec2 EYE_AT = vec2(0.0, -88.0);

void livery(vec3 q, vec3 base, float old, float worn, float pit, inout vec3 col, inout float shine) {
	painted(q * 0.5, base, 0.54, old, worn, pit, col, shine);
}

#ifdef CORE_BODY
// 팔 한쪽의 윤곽. 가운데가 바깥으로 휘어 고리를 감싼다.
float arm(vec2 a) {
	float outer = smax(side_of(a, vec2(40.0, -34.0), vec2(54.0, 4.0)), side_of(a, vec2(44.0, -88.0), vec2(36.0, -10.0)), 4.0);
	float inner = smax(side_of(a, vec2(18.0, -34.0), vec2(54.0, 13.0)), side_of(a, vec2(31.0, -88.0), vec2(36.0, -9.0)), 3.0);
	return smax(outer, -inner, 0.6);
}

vec2 form(vec3 p) {
	vec3 q = above(p, FRONT);
	vec3 a = vec3(abs(q.x), q.yz);
	vec3 b = vec3(a.xy, abs(q.z));
	// 바닥판
	float base = smax(box2(a.xy, vec2(0.0, -4.0), vec2(62.0, 4.0), 1.0), b.z - 26.0, 1.4);
	vec2 r = vec2(base, 1.0);
	r = both(r, vec2(bolt_up(b, vec3(56.0, -8.0, 19.0), 2.1), 4.0));
	// 받침
	float ped = smax(side_of(a.xy, vec2(44.0, -34.0), vec2(26.0, -8.0)), max(-34.0 - a.y, a.y + 7.6), 1.6);
	ped = smax(ped, b.z - 20.0, 1.6);
	float front_ = step(12.0, q.z);
	ped = groove(ped, a.x - 26.0, 0.7, 1.2 * front_);
	ped = groove(ped, a.y + 12.4, 0.7, 1.2 * front_);
	r = both(r, vec2(ped, 2.0));
	for (int i = 0; i < 3; i++) {
		float slit = box2(a.xy, vec2(0.0, -28.4 + 5.0 * float(i)), vec2(19.0, 1.35), 1.2);
		r.x = max(r.x, -max(slit, 15.0 - q.z));
	}
	r = both(r, vec2(bolt(a, vec3(36.6, -23.0, 20.0), 2.1), 4.0));
	r = both(r, vec2(bolt(a, vec3(45.0, -10.2, 20.0), 1.5), 4.0));
	r = both(r, vec2(bolt(a, vec3(12.0, -10.0, 20.0), 1.5), 4.0));
	// 뒤의 방열기
	float fin = slab(q, vec3(0.0, -81.0, -14.0), vec3(15.0, 47.0, 6.0), 0.6);
	fin += 1.5 * smoothstep(0.22, 0.38, abs(fract(q.y / 6.0) - 0.5));
	r = both(r, vec2(fin * 0.8, 6.0));
	// 팔과 겉에 덧댄 판
	float c = arm(a.xy);
	float up = max(a.y + 33.0, -125.0 - a.y);
	r = both(r, vec2(smax(smax(c, up, 1.0), b.z - 9.0, 1.6), 3.0));
	float skin = smax(c + 2.6, max(a.y + 44.0, -116.0 - a.y), 1.2);
	skin = groove(skin, a.y + 73.0, 0.6, 1.0);
	r = both(r, vec2(smax(skin, abs(q.z - 9.6) - 1.6, 0.8), 2.0));
	r = both(r, vec2(bolt(a, vec3(33.4, -52.0, 11.2), 1.3), 4.0));
	r = both(r, vec2(bolt(a, vec3(35.4, -110.0, 11.2), 1.3), 4.0));
	// 냉각관. 받침 옆에서 나와 팔의 허리로 들어간다.
	vec2 t = along(a, vec3(47.6, -20.0, 4.0), vec3(54.0, -62.0, 4.0), vec3(41.0, -80.0, 2.0));
	r = both(r, vec2(t.x - 2.7 + 0.16 * (0.5 + 0.5 * sin(t.y * 120.0)), 10.0));
	r = both(r, vec2(drum(a, vec3(46.4, -15.0, 4.0), vec3(48.2, -23.0, 4.0), 3.7, 0.7), 4.0));
	r = both(r, vec2(drum(a, vec3(45.8, -75.0, 2.8), vec3(40.0, -80.6, 2.0), 3.7, 0.7), 4.0));
	// 덮개
	float lid = smax(side_of(a.xy, vec2(30.0, -136.0), vec2(14.0, -8.0)), max(-136.0 - a.y, a.y + 121.6), 1.6);
	lid = smax(lid, b.z - 15.0, 1.8);
	lid = groove(lid, a.y + 126.0, 0.7, 1.0);
	r = both(r, vec2(lid, 2.0));
	r = both(r, vec2(bolt(a, vec3(26.0, -130.6, 15.0), 1.5), 4.0));
	r = both(r, vec2(slab(q, vec3(0.0, -130.6, 15.0), vec3(10.0, 2.6, 1.0), 0.6), 4.0));
	// 핵을 무는 고리
	vec3 e = q - vec3(EYE_AT, 0.0);
	float g = length(e.xy);
	float az = atan(e.x, -e.y);
	float ring = smax(max(g - 30.0, 23.6 - g), max(e.z - 14.0, -8.0 - e.z), 1.6);
	ring = groove(ring, g - 26.4, 0.6, 0.8);
	r = both(r, vec2(ring, 5.0));
	float s = (fract(az / PI2 * 12.0) - 0.5) / 12.0 * PI2 * g;
	r = both(r, vec2(bolt(vec3(s, g - 28.2, e.z), vec3(0.0, 0.0, 13.9), 0.95), 4.0));
	// 고리 속. 구리 코일이 겹겹이 감긴 검은 바닥
	float floor_ = max(g - 24.4, abs(e.z + 3.0) - 1.4);
	r = both(r, vec2(floor_, 8.0));
	r = both(r, vec2(length(vec2(g - 21.6, e.z + 0.4)) - 1.7 + 0.26 * abs(sin(az * 46.0)), 7.0));
	r = both(r, vec2(length(vec2(g - 17.0, e.z + 1.2)) - 1.3 + 0.22 * abs(sin(az * 38.0)), 7.0));
	// 고리와 팔을 잇는 물림쇠
	r = both(r, vec2(slab(a, vec3(35.0, -88.0, 8.6), vec3(8.4, 5.6, 5.0), 1.2), 4.0));
	r = both(r, vec2(bolt(a, vec3(36.6, -88.0, 13.6), 1.7), 9.0));
	// 받침 위의 표시 줄. 게임이 이 홈에 빛을 그린다.
	float bar = slab(q, vec3(0.0, -38.0, 14.0), vec3(34.0, 4.0, 5.0), 1.2);
	bar = max(bar, -max(box2(q.xy, vec2(0.0, -38.0), vec2(30.6, 1.5), 1.2), 17.4 - q.z));
	return both(r, vec2(bar, 3.0));
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, FRONT);
	glow = 0.0;
	if (id < 1.5) {
		livery(q, PAINT_DEEP * 1.15, 0.45, worn, pit, col, shine);
		col *= mix(1.0, 0.74, smoothstep(-5.0, 0.0, q.y));
	}
	else if (id < 2.5) livery(q + 30.0, PAINT_C, 0.40, worn, pit, col, shine);
	else if (id < 3.5) livery(q + 60.0, PAINT_DEEP * 1.25, 0.35, worn, pit, col, shine);
	else if (id < 4.5) steel(q * 0.6, IRON * 0.62, worn, pit, col, shine);
	else if (id < 5.5) steel(q * 0.6, IRON * 0.80, worn, pit, col, shine);
	else if (id < 6.5) steel(q * 0.6, IRON * 0.30, worn * 0.5, pit, col, shine);
	else if (id < 7.5) steel(q * 0.6, COPPER * 0.80, worn, pit, col, shine);
	else if (id < 8.5) { col = DARK; shine = 0.5; }
	else if (id < 9.5) steel(q * 0.6, IRON * 0.95, worn, pit, col, shine);
	else rubber(q * 0.6, vec3(0.120, 0.130, 0.155), worn * 0.4, pit, col, shine);
	if (q.z > 15.2 && q.z < 18.2 && abs(q.y + 38.0) < 1.6 && abs(q.x) < 31.0) { col = DARK * 0.8; shine = 0.92; }      // 표시 줄의 홈
	if (q.z > 14.0 && q.z < 15.6 && q.y > -31.0 && q.y < -16.0 && abs(q.x) < 20.0) col = DARK;                    // 바람구멍 속
}
#endif

#include "res://tools/bake/machine_half.gdshaderinc"
