// 주워 쓰는 총(scripts/arms). 경비 로봇의 기관총과 유탄병의 발사기다. 들고 있는 적과 바닥에 떨어진 것과 요원의 손에 같은 모양을 쓴다.
// 저격총은 저격수의 것(sniper_parts.gdshaderinc 의 SNIPER_GUN)을 그대로 쓴다. 재질은 human_parts.gdshaderinc 에 있다.
// 작게 보아도 셋이 구별되게 윤곽을 다르게 잡았다. 기관총은 밑에 달린 탄약 상자, 저격총은 긴 총열과 조준경, 발사기는 둥근 탄창과 굵은 총열이다.

#include "res://tools/bake/human_parts.gdshaderinc"

const vec3 STEEL = vec3(0.535, 0.535, 0.560);
const vec3 BLACK = vec3(0.158, 0.157, 0.172);
const vec3 BRASS = vec3(0.800, 0.580, 0.240);
const vec3 BOX = vec3(0.330, 0.350, 0.270);           // 탄약 상자의 칠
const vec3 SHELL = vec3(0.900, 0.420, 0.120);         // 유탄의 주황. 떨어지는 자리의 표시와 같은 색이다

// ── 기관총. 손잡이가 원점이고 총구가 (24, -1.9)다 ─────────
#ifdef MACHINE_GUN
vec2 shape(vec3 p) {
	// 몸체와 뚜껑의 이음매
	float body = slab(p, vec3(3.4, -2.0, 0.0), vec3(6.7, 1.90, 1.50), 0.42);
	body = smax(body, dot(p - vec3(-2.7, -0.2, 0.0), normalize(vec3(-0.50, 0.86, 0.0))), 0.3);
	body = groove(body, p.y + 2.75, 0.15, 0.22);
	body = groove(body, p.x - 7.6, 0.17, 0.20);
	body = max(body, -slab(p, vec3(1.0, -1.7, 1.60), vec3(1.6, 0.42, 0.35), 0.1));
	vec2 r = vec2(body, 1.0);
	// 옮길 때 쥐는 손잡이
	r = both(r, vec2(limb(p, vec3(4.6, -3.6, 0.0), vec3(5.4, -6.0, 0.0), 0.46, 0.46), 2.0));
	r = both(r, vec2(limb(p, vec3(5.4, -6.1, 0.0), vec3(9.4, -6.1, 0.0), 0.72, 0.72), 2.0));
	r = both(r, vec2(limb(p, vec3(9.4, -6.0, 0.0), vec3(10.1, -3.0, 0.0), 0.46, 0.46), 2.0));
	// 짧고 굵은 개머리와 손잡이
	float stock = slab(p, vec3(-5.9, -1.1, 0.0), vec3(3.2, 2.05, 1.05), 0.45);
	stock = smax(stock, dot(p - vec3(-3.2, -0.5, 0.0), normalize(vec3(0.34, 0.94, 0.0))), 0.35);
	r = both(r, vec2(stock, 2.0));
	r = both(r, vec2(slab(p, vec3(-9.0, -0.9, 0.0), vec3(0.50, 2.55, 1.20), 0.36), 3.0));
	r = both(r, vec2(slab(tilt(p, vec3(-0.5, 1.4, 0.0), 0.26), vec3(-0.5, 1.6, 0.0), vec3(1.0, 2.3, 0.85), 0.45), 2.0));
	float ring_ = abs(slab(p, vec3(1.4, 0.45, 0.0), vec3(1.25, 0.90, 0.3), 0.5)) - 0.18;
	r = both(r, vec2(max(ring_, abs(p.z) - 0.36), 2.0));
	// 몸체 밑의 탄약 상자. 누른 자국 두 줄과 걸쇠
	float crate = slab(p, vec3(6.0, 3.15, 0.25), vec3(2.95, 2.75, 1.85), 0.34);
	crate = groove(crate, abs(p.x - 6.0) - 1.45, 0.20, 0.20);
	crate = groove(crate, p.y - 1.45, 0.16, 0.18);
	r = both(r, vec2(crate, 5.0));
	r = both(r, vec2(slab(p, vec3(8.9, 1.5, 0.4), vec3(0.30, 0.75, 0.6), 0.12), 4.0));
	// 상자에서 몸체로 올라가는 탄띠
	for (int i = 0; i < 5; i++) {
		float u = float(i);
		vec3 c = vec3(4.1 + 0.20 * u, 0.75 - 0.72 * u, 1.75 + 0.16 * sin(u * 0.8));
		r = both(r, vec2(limb(p, c + vec3(-0.9, 0.0, 0.0), c + vec3(1.1, 0.0, 0.0), 0.34, 0.20), 6.0));
	}
	// 구멍 뚫린 굵은 총열 덮개와 그 끝으로 나온 총열, 벌어진 총구
	float jacket = drum(p, vec3(9.6, -1.9, 0.0), vec3(19.2, -1.9, 0.0), 1.62, 0.30);
	for (int i = 0; i < 5; i++) {
		jacket = max(jacket, -limb(p, vec3(10.9 + 1.75 * float(i), -1.9, 1.6), vec3(11.5 + 1.75 * float(i), -1.9, 1.6), 0.50, 0.50));
	}
	r = both(r, vec2(jacket, 3.0));
	r = both(r, vec2(drum(p, vec3(19.0, -1.9, 0.0), vec3(22.4, -1.9, 0.0), 0.86, 0.12), 3.0));
	r = both(r, vec2(drum(p, vec3(21.6, -1.9, 0.0), vec3(23.9, -1.9, 0.0), 1.42, 0.25), 2.0));
	r = both(r, vec2(drum(p, vec3(23.6, -1.9, 0.0), vec3(24.05, -1.9, 0.0), 0.70, 0.05), 4.0));
	r = both(r, vec2(slab(p, vec3(18.5, -4.0, 0.0), vec3(0.28, 0.85, 0.32), 0.12), 2.0));
	// 접어 붙인 받침다리
	r = both(r, vec2(limb(p, vec3(18.2, -0.2, 1.0), vec3(11.4, 0.35, 1.3), 0.40, 0.36), 3.0));
	r = both(r, vec2(slab(p, vec3(11.1, 0.45, 1.3), vec3(0.75, 0.42, 0.45), 0.2), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, STEEL * 0.62, 0.48, worn, pit, col, shine);
	else if (id < 2.5) hard(p, BLACK, 0.32, worn, pit, col, shine);
	else if (id < 3.5) { metal(p, STEEL * 0.66, worn * 0.8, pit, col, shine); shine = 0.62; }
	else if (id < 4.5) { col = vec3(0.012); shine = 0.1; }
	else if (id < 5.5) hard(p, BOX, 0.26, worn, pit, col, shine);
	else { metal(p, BRASS, worn * 0.4, pit, col, shine); shine = 0.70; }
}
#endif

// ── 유탄 발사기. 손잡이가 원점이고 총구가 (17.6, -3.0)이다 ─
#ifdef LAUNCHER
vec2 shape(vec3 p) {
	// 유탄 여섯이 들어가는 둥근 탄창. 칸마다 홈이 파였다
	float cell = drum(p, vec3(2.6, -1.5, 0.0), vec3(8.4, -1.5, 0.0), 4.05, 0.55);
	float around = atan(p.z, p.y + 1.5) / 6.2831853 * 6.0;
	cell += 0.42 * smoothstep(0.16, 0.0, abs(fract(around + 0.5) - 0.5)) * smoothstep(3.4, 2.4, abs(p.x - 5.5));
	vec2 r = vec2(cell * 0.85, 1.0);
	r = both(r, vec2(drum(p, vec3(2.0, -1.5, 0.0), vec3(2.9, -1.5, 0.0), 3.45, 0.2), 3.0));
	// 앞뒤를 잡아 주는 틀과 위의 가로대
	r = both(r, vec2(slab(p, vec3(0.9, -2.2, 0.0), vec3(1.0, 2.9, 1.7), 0.45), 2.0));
	r = both(r, vec2(slab(p, vec3(9.2, -2.6, 0.0), vec3(0.95, 3.2, 1.9), 0.45), 2.0));
	r = both(r, vec2(slab(p, vec3(5.0, -6.05, 0.0), vec3(4.9, 0.55, 0.90), 0.25), 2.0));
	r = both(r, vec2(slab(p, vec3(4.0, -7.3, 0.0), vec3(1.5, 0.85, 0.75), 0.3), 3.0));
	r = both(r, vec2(ball(p, vec3(5.6, -7.3, 0.0), 0.50), 7.0));
	// 굵고 짧은 총열과 총구의 테. 유탄과 같은 주황 띠를 둘렀다
	r = both(r, vec2(drum(p, vec3(9.6, -3.0, 0.0), vec3(16.8, -3.0, 0.0), 2.05, 0.25), 3.0));
	r = both(r, vec2(drum(p, vec3(11.0, -3.0, 0.0), vec3(12.3, -3.0, 0.0), 2.28, 0.15), 5.0));
	r = both(r, vec2(drum(p, vec3(15.9, -3.0, 0.0), vec3(17.6, -3.0, 0.0), 2.50, 0.30), 2.0));
	r = both(r, vec2(drum(p, vec3(17.2, -3.0, 0.0), vec3(17.75, -3.0, 0.0), 1.60, 0.05), 4.0));
	// 방아쇠 손잡이와 받치는 손이 쥐는 앞 손잡이
	r = both(r, vec2(slab(tilt(p, vec3(-0.5, 1.4, 0.0), 0.26), vec3(-0.5, 1.6, 0.0), vec3(1.0, 2.3, 0.85), 0.45), 2.0));
	float ring_ = abs(slab(p, vec3(1.3, 1.05, 0.0), vec3(1.15, 0.85, 0.3), 0.5)) - 0.18;
	r = both(r, vec2(max(ring_, abs(p.z) - 0.36), 2.0));
	r = both(r, vec2(slab(tilt(p, vec3(11.6, 0.9, 0.0), -0.10), vec3(11.6, 1.2, 0.0), vec3(0.95, 2.1, 0.85), 0.45), 2.0));
	// 관 하나로 이은 개머리
	r = both(r, vec2(limb(p, vec3(0.2, -2.9, 0.0), vec3(-7.6, -1.9, 0.0), 0.78, 0.70), 3.0));
	r = both(r, vec2(limb(p, vec3(-3.0, -1.2, 0.0), vec3(-7.9, 0.9, 0.0), 0.50, 0.46), 3.0));
	r = both(r, vec2(slab(p, vec3(-8.4, -0.7, 0.0), vec3(0.65, 2.7, 1.15), 0.40), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) hard(p, BOX * 1.05, 0.34, worn, pit, col, shine);
	else if (id < 2.5) hard(p, BLACK, 0.32, worn, pit, col, shine);
	else if (id < 3.5) { metal(p, STEEL * 0.64, worn * 0.8, pit, col, shine); shine = 0.60; }
	else if (id < 4.5) { col = vec3(0.012); shine = 0.1; }
	else if (id < 5.5) hard(p, SHELL * 0.92, 0.36, worn, pit, col, shine);
	else { col = SHELL; shine = 0.95; glow = 0.8; }
}
#endif
