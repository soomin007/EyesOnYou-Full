// 라이벌의 제어 코어가 앉은 낮은 받침. 치수와 뼈의 자리는 scripts/gfx/actors/RivalSocketRig.gd 와 같다.
//
// 바닥에 넓게 깔린 쇠 받침 위에 경첩 넷이 박혀 있고, 눈꺼풀처럼 휜 껍질이 거기서 솟아 가운데의 코어를 감싼다.
// 무너지면 껍질이 경첩에서 양옆으로 넘어가 눕는다.

const float UNIT = 2.0;

#include "res://tools/bake/machine_parts.gdshaderinc"

const vec3 SHELL = vec3(0.300, 0.284, 0.378);
const vec3 SHELL_DEEP = vec3(0.200, 0.184, 0.275);
const vec3 PLATE = vec3(0.390, 0.370, 0.485);
const vec3 IRON = vec3(0.560, 0.535, 0.640);
const vec3 DARK = vec3(0.060, 0.050, 0.092);
const vec3 LAMP = vec3(0.471, 0.233, 0.960);
const vec3 LAMP_DEEP = vec3(0.215, 0.127, 0.306);
const vec3 LAMP_HOT = vec3(0.850, 0.558, 0.960);

const float FRONT = 15.0;

void livery(vec3 q, vec3 base, float old, float worn, float pit, inout vec3 col, inout float shine) {
	painted(q * 0.5, base, 0.55, old, worn, pit, col, shine);
}

// ── 바닥 받침. 옆으로 길게 뻗은 두 단이고 양 끝에 버팀 발이 있다 ──
#ifdef SOCKET_BASE
vec2 form(vec3 p) {
	vec3 q = above(p, FRONT);
	vec3 a = vec3(abs(q.x), q.yz);
	vec3 b = vec3(a.xy, abs(q.z));
	float low = smax(side_of(a.xy, vec2(45.0, -8.0), vec2(8.0, -5.0)), max(-8.0 - a.y, a.y), 1.0);
	low = smax(low, b.z - 15.0, 1.4);
	low = groove(low, a.x - 36.6, 0.6, 1.0 * step(a.y, -0.5));
	low = max(low, -max(box2(a.xy, vec2(41.4, -4.2), vec2(3.0, 0.9), 0.7), 12.0 - q.z));                 // 앞면의 바람구멍
	vec2 r = vec2(low, 1.0);
	float up = smax(side_of(a.xy, vec2(35.0, -11.0), vec2(6.0, -5.0)), max(-11.0 - a.y, a.y + 5.0), 1.0);
	r = both(r, vec2(smax(up, b.z - 12.0, 1.2), 2.0));
	// 버팀 발
	float leg = smax(side_of(a.xy, vec2(58.0, -4.6), vec2(3.6, -12.0)), max(47.0 - a.x, a.x - 70.0), 0.8);
	leg = smax(leg, max(-4.8 - a.y, a.y), 0.8);
	r = both(r, vec2(smax(leg, b.z - 7.0, 1.0), 2.0));
	r = both(r, vec2(bolt_up(b, vec3(64.0, -4.0, 3.4), 1.7), 4.0));
	// 앞면의 켜진 줄. 얕게 판 자리에 앉았다.
	low = box2(a.xy, vec2(24.5, -7.6), vec2(8.2, 1.7), 1.2);
	r.x = max(r.x, -max(low, 12.6 - q.z));
	r = both(r, vec2(drum(a, vec3(17.8, -7.6, 13.2), vec3(31.2, -7.6, 13.2), 0.95, 0.3), 5.0));
	// 앞면의 볼트와 가운데의 잠금판
	r = both(r, vec2(bolt(a, vec3(46.6, -2.4, 15.0), 1.1), 4.0));
	r = both(r, vec2(bolt(a, vec3(12.4, -2.8, 15.0), 1.1), 4.0));
	r = both(r, vec2(slab(q, vec3(0.0, -5.6, 14.4), vec3(8.6, 4.4, 1.6), 0.8), 3.0));
	// 껍질이 물린 경첩. 받침 위에 앉은 쇠 덩어리 넷
	for (int i = 0; i < 2; i++) {
		float x = i == 0 ? 27.0 : 36.0;
		r = both(r, vec2(slab(b, vec3(x, -9.6, 11.6), vec3(3.6, 2.6, 1.7), 0.8), 3.0));
	}
	return r;
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, FRONT);
	glow = 0.0;
	if (id < 1.5) {
		livery(q, SHELL_DEEP * 1.30, 0.45, worn, pit, col, shine);
		col *= mix(1.0, 0.74, smoothstep(-5.0, 0.0, q.y));
	}
	else if (id < 2.5) livery(q + 30.0, SHELL, 0.40, worn, pit, col, shine);
	else if (id < 3.5) steel(q * 0.6, IRON * 0.62, worn, pit, col, shine);
	else if (id < 4.5) steel(q * 0.6, IRON * 0.90, worn, pit, col, shine);
	else { col = LAMP; shine = 0.95; glow = 1.0; }
}
#endif

// ── 껍질. 경첩에서 솟아 안쪽으로 휘는 뿔 모양의 판이다. opt.x 가 1 이면 오른쪽, -1 이면 왼쪽. 원점은 경첩 ──
#if defined(SOCKET_OUT) || defined(SOCKET_IN)
#ifdef SOCKET_OUT
const float H = 43.0;
const float W = 17.0;
const float FAT = 6.7;
const float DEEP = 10.0;
#else
const float H = 28.0;
const float W = 11.0;
const float FAT = 4.7;
const float DEEP = 7.0;
#endif

// (가운데 줄에서 떨어진 정도, 가운데 줄을 따라간 정도, 줄의 바깥쪽이면 1)
vec3 horn(vec2 p) {
	vec2 a = vec2(-1.0, 1.0);
	vec2 b = vec2(W * 0.42, -H * 0.72);
	vec2 c = vec2(-W, -H);
	vec2 g = along(vec3(p, 0.0), vec3(a, 0.0), vec3(b, 0.0), vec3(c, 0.0));
	vec2 m = mix(mix(a, b, g.y), mix(b, c, g.y), g.y);
	vec2 t = mix(b - a, c - b, g.y);
	return vec3(g.x, g.y, step(0.0, dot(p - m, vec2(-t.y, t.x))));
}

// 위로 갈수록 넓어지다가 끝에서 칼끝처럼 모인다
float fat(float t) {
	return max(0.0, smin(FAT * (0.66 + 0.62 * t), (1.0 - t) * H * 0.60, 2.6));
}

vec2 form(vec3 q) {
	q.x *= opt.x;
	vec3 h = horn(q.xy);
	float w = fat(h.y);
	float edge = h.x - w;
	// 가운데가 서고 양옆으로 비스듬히 깎인 판. 빛이 두 면으로 갈려 휜 날개로 읽힌다.
	float deep = DEEP * mix(1.0, 0.46, h.y) - 2.6 * clamp(h.x / max(w, 0.6), 0.0, 1.0);
	float d = raise(edge, q.z, deep, 0.9) * 0.75;
	d = groove(d, (h.y - 0.30) * H, 0.6, 1.0);                                      // 껍질과 경첩 팔이 만나는 금
	d = groove(d, max(abs(h.x - w * 0.56), max(0.5 - h.z, 0.34 - h.y) * 40.0), 0.5, 0.8);
	vec2 r = vec2(d, h.y < 0.30 ? 5.0 : 1.0);
	// 안쪽 날. 겉보다 얇은 쇠를 물렸다.
	float blade = raise(abs(h.x - fat(h.y) - 0.1) - 0.9, q.z, deep * 0.55, 0.5);
	r = both(r, vec2(max(blade, max((h.z - 0.5) * 40.0, max(h.y - 0.96, 0.10 - h.y) * H)), 2.0));
	// 경첩의 축과 볼트
	r = both(r, vec2(drum(q, vec3(0.0, 0.0, -DEEP - 1.0), vec3(0.0, 0.0, DEEP + 1.0), FAT * 0.78, 0.7), 2.0));
	r = both(r, vec2(bolt(q, vec3(0.0, 0.0, DEEP + 1.0), FAT * 0.36), 3.0));
#ifdef SOCKET_IN
	// 앞면의 켜진 줄
	vec2 g = along(vec3(q.xy, 0.0), vec3(1.0, -6.5, 0.0), vec3(3.4, -14.0, 0.0), vec3(-0.6, -21.0, 0.0));
	r.x = max(r.x, -max(g.x - 1.5, 3.4 - q.z));
	r = both(r, vec2(length(vec2(g.x, q.z - 4.4)) - 1.05, 4.0));
#else
	r = both(r, vec2(bolt(q, vec3(1.0, -8.6, DEEP * 0.88), 1.2), 3.0));
#endif
	return r;
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
#ifdef SOCKET_IN
	if (id < 1.5) livery(q + 14.0, PLATE, 0.30, worn, pit, col, shine);
#else
	if (id < 1.5) livery(q + 33.0, SHELL, 0.35, worn, pit, col, shine);
#endif
	else if (id < 2.5) steel(q * 0.6, IRON * 0.74, worn, pit, col, shine);
	else if (id < 3.5) steel(q * 0.6, IRON * 0.92, worn, pit, col, shine);
	else if (id < 4.5) { col = LAMP; shine = 0.95; glow = 1.0; }
	else livery(q + 33.0, SHELL_DEEP * 1.25, 0.40, worn, pit, col, shine);
}
#endif

// ── 코어의 심지. 두꺼운 테 속에 코일이 감기고 가운데에 켜진 유리 덩이가 있다. 원점은 바닥 가운데 ──
#ifdef SOCKET_CORE
vec2 form(vec3 p) {
	vec3 q = p - vec3(0.0, -20.0, 0.0);
	float g = length(q.xy);
	float az = atan(q.x, -q.y);
	vec2 r = vec2(smax(max(g - 14.4, 10.6 - g), abs(q.z) - 5.0, 1.6), 1.0);
	float s = (fract(az / PI2 * 8.0) - 0.5) / 8.0 * PI2 * g;
	r = both(r, vec2(bolt(vec3(s, g - 12.6, q.z), vec3(0.0, 0.0, 4.9), 1.05), 3.0));
	r = both(r, vec2(length(vec2(g - 8.8, q.z - 0.6)) - 1.55 + 0.22 * abs(sin(az * 22.0)), 4.0));                 // 켜진 코일
	r = both(r, vec2(max(g - 11.0, abs(q.z + 3.4) - 0.8), 5.0));
	float bar = (fract(az / PI2 * 4.0) - 0.5) / 4.0 * PI2 * g;
	r = both(r, vec2(max(max(abs(bar) - 1.0, abs(q.z - 2.4) - 0.9), max(5.4 - g, g - 11.4)), 2.0));                // 유리를 붙든 살 넷
	r = both(r, vec2(egg(q, vec3(0.0, 0.0, 0.6), vec3(6.2, 6.2, 4.2)), 6.0));
	// 받침에 물린 목
	return both(r, vec2(slab(q, vec3(0.0, 14.6, 0.0), vec3(6.4, 3.4, 4.0), 1.0), 2.0));
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) livery(p, SHELL_DEEP * 1.35, 0.35, worn, pit, col, shine);
	else if (id < 2.5) steel(p * 0.6, IRON * 0.46, worn, pit, col, shine);
	else if (id < 3.5) steel(p * 0.6, IRON * 0.85, worn, pit, col, shine);
	else if (id < 4.5) { col = mix(LAMP_DEEP, LAMP, smoothstep(0.35, 0.95, n.z)); shine = 0.95; glow = 1.0; }
	else if (id < 5.5) { col = DARK; shine = 0.35; }
	else { col = mix(LAMP * 1.1, LAMP_HOT, smoothstep(0.45, 0.98, n.z)); shine = 0.95; glow = 1.0; }
}
#endif

#include "res://tools/bake/machine_half.gdshaderinc"
