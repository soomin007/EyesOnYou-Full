// 방에 놓여 움직이거나 쏘는 작은 기계들. 포탑, 탐조등, 천장 레일의 스캐너, 감지선의 발신기를 그림 한 벌에 모았다.
// 치수는 scripts/BulletTrap.gd, Searchlight.gd, SweepBeam.gd, LaserTripwire.gd 와 같다.
//
// 돌아가거나 여러 방향으로 놓는 부품(총열, 등, 팔, 발신기)은 위에서 본 기울기를 넣지 않는다. 그래야 어느 쪽으로 돌려도 모양이 맞고
// 빛만 달라진다. 몸통처럼 돌지 않는 것은 방향마다 따로 굽는다.

#include "res://tools/bake/machine_parts.gdshaderinc"

const vec3 AMBER = vec3(0.400, 0.258, 0.175);       // 포탑의 칠. 위험의 주황을 눌러 썼다
const vec3 GUN = vec3(0.250, 0.250, 0.272);
const vec3 STEEL = vec3(0.560, 0.570, 0.600);
const vec3 GREY = vec3(0.330, 0.355, 0.405);        // 등과 레일의 칠
const vec3 DARK = vec3(0.165, 0.172, 0.196);
const vec3 ORANGE = vec3(0.860, 0.420, 0.120);

// ── 포탑의 몸통. opt.x 0 아래, 1 위, 2 오른쪽, 3 왼쪽을 쏜다. 원점은 옛 그림과 같다(붙은 면에서 16px) ──
// 예전에는 위로 갈수록 좁아지는 주황 상자였다. 총열이 없으니 경광등이나 공사장 고깔로 보였다. 그래서 총의 얼개를 그대로 드러낸다:
// 면에 박은 판, 그 위의 회전대, 총을 무는 볼판과 축, 검은 총몸, 옆에 단 탄약통. 총열(GEAR_BARREL)은 몸보다 길고 가늘다.
#ifdef GEAR_GUN
const float FRONT = 8.0;

// (쏘는 쪽으로 나아간 거리, 옆, 깊이)
vec3 seat(vec3 q) {
	if (opt.x < 0.5) return vec3(q.y, q.x, q.z);
	if (opt.x < 1.5) return vec3(-q.y, q.x, q.z);
	return vec3(opt.x < 2.5 ? q.x : -q.x, q.y, q.z);
}

// 총을 무는 볼판. 밑이 넓고 축으로 갈수록 좁아진다.
float cheek(vec2 a) {
	float d = side_of(vec2(a.x, abs(a.y)), vec2(-10.8, 11.4), vec2(5.0, 12.4));
	d = smax(d, a.x - 7.4, 4.4);
	return max(d, -11.0 - a.x);
}

// 볼판에 붙인 세모 표지. 어느 쪽을 쏘는 포탑이든 화면에서 바로 선다. 결과는 (세모의 테까지, 느낌표까지)
vec2 sign_(vec3 q) {
	vec2 t = (q.xy - (opt.x < 0.5 ? vec2(0.0, -5.0) : (opt.x < 1.5 ? vec2(0.0, 6.6) : vec2(opt.x < 2.5 ? -5.4 : 5.4, 0.4)))) * 1.08;
	vec2 k = vec2(abs(t.x), t.y);
	float d = smax(side_of(k, vec2(0.0, -5.7), vec2(8.8, -5.1)), k.y - 3.5, 0.9);
	float bang = min(box2(t, vec2(0.0, -0.9), vec2(0.72, 1.75), 0.3), length(t - vec2(0.0, 2.0)) - 0.78);
	return vec2(d, bang);
}

vec2 shape(vec3 p) {
	vec3 q = seat(above(p, FRONT));
	float s = abs(q.y);
	vec3 k = vec3(s, q.z, q.x);
	float side = opt.x > 1.5 ? -q.y : q.y;                                                     // 탄약통이 달린 쪽. 옆을 쏘는 포탑은 위에 단다
	// 면에 볼트로 박은 판
	vec2 r = vec2(slab(q, vec3(-14.6, 0.0, 0.0), vec3(1.5, 16.0, 8.2), 0.5), 2.0);
	r = both(r, vec2(bolt(k, vec3(13.4, 4.8, -13.2), 1.35), 4.0));
	r = both(r, vec2(bolt(k, vec3(13.4, -4.4, -13.2), 1.35), 4.0));
	if (opt.x < 0.5) {                                                                         // 천장에 매다는 것은 판 위로 걸개가 올라가 발판의 밑면에 물린다
		r = both(r, vec2(slab(q, vec3(-18.0, 0.0, -2.0), vec3(3.0, 6.4, 4.6), 0.4), 2.0));
		r = both(r, vec2(drum(vec3(q.x, s, q.z), vec3(-20.8, 11.0, 0.0), vec3(-15.0, 11.0, 0.0), 1.5, 0.3), 4.0));
	}
	// 도는 자리. 이가 난 테
	float ring = drum(q, vec3(-13.4, 0.0, 0.0), vec3(-10.4, 0.0, 0.0), 10.6, 0.5);
	r = both(r, vec2(ring + 0.5 * smoothstep(-0.2, 0.5, sin(atan(q.z, q.y) * 30.0)), 3.0));
	// 볼판 둘과 그 사이의 총몸
	float plate = raise(cheek(q.xy), abs(q.z) - 6.6, 1.35, 0.45);
	r = both(r, vec2(plate, 1.0));
	float gun = slab(q, vec3(1.2, 0.0, 0.0), vec3(8.6, 6.8, 5.0), 0.9);
	gun = smax(gun, side_of(vec2(q.x, s), vec2(5.4, 6.8), vec2(4.0, 3.2)), 0.8);
	gun = groove(gun, q.x - 4.6, 0.4, 0.5);
	r = both(r, vec2(gun, 5.0));
	r = both(r, vec2(drum(q, vec3(8.6, 0.0, 0.0), vec3(11.6, 0.0, 0.0), 5.3, 0.6), 3.0));             // 총열을 무는 목
	// 총이 기우는 축
	r = both(r, vec2(drum(q, vec3(2.9, 0.0, 6.0), vec3(2.9, 0.0, 9.0), 3.1, 0.5), 3.0));
	r = both(r, vec2(bolt(q, vec3(2.9, 0.0, 9.0), 1.6), 4.0));
	// 탄약통과 총몸으로 넘어가는 탄띠
	vec3 m = vec3(q.x, side, q.z);
	float box = slab(m, vec3(-3.6, 12.2, 0.4), vec3(5.6, 3.9, 5.6), 0.7);
	box = groove(box, q.x - 0.4, 0.35, 0.5);
	r = both(r, vec2(box, 6.0));
	r = both(r, vec2(slab(m, vec3(-3.6, 12.2, 6.2), vec3(1.7, 1.5, 0.5), 0.2), 4.0));
	vec2 belt = along(m, vec3(1.6, 12.4, 1.0), vec3(6.8, 12.6, 1.6), vec3(5.2, 6.0, 1.6));
	r = both(r, vec2(belt.x - 1.55 - 0.42 * sin(belt.y * 40.0), 7.0));
	// 반대쪽 옆구리로 들어오는 전선
	vec2 hose = along(m, vec3(-13.0, -10.4, 4.6), vec3(-8.0, -14.6, 6.0), vec3(-2.0, -6.2, 3.4));
	r = both(r, vec2(hose.x - 1.15 - 0.20 * sin(hose.y * 46.0), 8.0));
	// 옆을 쏘는 포탑은 다리나 까치발에 얹힌다. 총몸 밑의 받침
	if (opt.x > 1.5) r = both(r, vec2(drum(vec3(q.x, q.y, q.z), vec3(-3.0, 5.0, 0.0), vec3(-3.0, 13.6, 0.0), 5.0, 0.5), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 o = above(p, FRONT);
	vec3 q = seat(o);
	glow = 0.0;
	if (id < 1.5) {
		painted(q, GREY * 0.74, 0.44, 0.75, worn, pit, col, shine);
		if (q.z > 7.2) {
			vec2 t = sign_(o);
			vec3 mark = mix(vec3(0.96, 0.66, 0.07), vec3(0.035, 0.032, 0.030), max(smoothstep(-1.15, -0.85, t.x), smoothstep(0.15, -0.15, t.y)));
			float on = smoothstep(0.15, -0.15, t.x);
			col = mix(col, mark * (0.92 + 0.14 * cloudy(q * 1.3)), on);
			shine = mix(shine, 0.40, on);
			glow = 0.34 * on * smoothstep(0.30, 0.60, mark.r);                                     // 되비추는 표지라 어두운 방에서도 읽힌다
		}
	}
	else if (id < 2.5) painted(q + 9.0, DARK * 1.45, 0.42, 0.5, worn, pit, col, shine);
	else if (id < 3.5) steel(q, GUN * 1.30, worn, pit, col, shine);
	else if (id < 4.5) steel(q, STEEL * 0.72, worn, pit, col, shine);
	else if (id < 5.5) steel(q, GUN * 0.86, worn, pit, col, shine);
	else if (id < 6.5) painted(q + 23.0, vec3(0.400, 0.190, 0.062), 0.42, 0.8, worn, pit, col, shine);
	else if (id < 7.5) steel(q, vec3(0.52, 0.37, 0.16), worn, pit, col, shine);
	else rubber(q, vec3(0.085, 0.082, 0.088), worn, pit, col, shine);
}
#endif

// ── 총열. 쏘면 뒤로 물러났다 나온다. +x 가 총구 쪽이고 끝은 34. 구멍 난 덮개, 가는 총열, 불꽃을 옆으로 흘리는 총구 ──
//    끝의 빛나는 자리는 게임이 채널 1 로 켜고 lamp_tint 로 물들인다(BulletTrap). 꺼져 있으면 그을린 쇠이고, 쏘기 전에 달아오른다.
#ifdef GEAR_BARREL

float vents(vec3 p) {              // 덮개의 구멍까지의 거리
	float d = 1e3;
	for (int k = -1; k <= 1; k++) {
		float x = p.x - 11.2 - (k == 0 ? 0.0 : 1.9);
		x -= 3.8 * clamp(round(x / 3.8), 0.0, k == 0 ? 2.0 : 1.0);
		d = min(d, length(vec2(x, p.y - 2.5 * float(k))) - 1.05);
	}
	return p.z > 0.0 ? d : 1e3;
}

vec2 shape(vec3 p) {
	float rim = length(p.yz);
	float d = drum(p, vec3(5.0, 0.0, 0.0), vec3(21.6, 0.0, 0.0), 4.3, 0.6);
	d = max(d, -max(vents(p), 2.2 - rim));
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(drum(p, vec3(4.0, 0.0, 0.0), vec3(31.0, 0.0, 0.0), 2.35, 0.2), 3.0));
	// 총구. 옆으로 난 틈 둘
	float brake = drum(p, vec3(26.8, 0.0, 0.0), vec3(34.0, 0.0, 0.0), 4.7, 0.7);
	brake = smax(brake, side_of(vec2(p.x, rim), vec2(26.8, 3.0), vec2(-6.0, 4.0)), 0.4);
	for (int i = 0; i < 2; i++) brake = max(brake, -max(abs(p.x - 29.7 - 2.3 * float(i)) - 0.55, 2.5 - rim));
	brake = max(brake, -max(rim - 2.5, 31.5 - p.x));
	r = both(r, vec2(brake, 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	float rim = length(p.yz);
	steel(p, id < 1.5 ? GUN * 1.25 : (id < 2.5 ? STEEL * 0.78 : GUN * 0.95), worn, pit, col, shine);
	if (id < 1.5 && rim < 3.9 && p.x < 21.0) { col = vec3(0.030, 0.028, 0.030); shine = 0.25; }                        // 구멍 속
	// 겉은 조금만 빛나게 두어야 식었을 때도 쇠로 보인다. 틈 속만 온전히 빛나는 자리라, 식으면 검은 틈이고 달면 가장 밝다.
	float hot = smoothstep(22.0, 26.4, p.x + 1.6 * (cloudy(p * 0.9) - 0.5));
	bool gap = id > 1.5 && id < 2.5 && rim < 3.9;
	glow = hot * (gap ? 1.0 : 0.56);
	col = mix(col, gap ? vec3(0.50) : clamp(col, vec3(0.24), vec3(0.40)), hot);
}
#endif

// ── 바닥에 세운 다리. 옆을 쏘는 포탑을 받친다. 원점은 바닥, 높이 32 ──
#ifdef GEAR_STAND
vec2 shape(vec3 p) {
	vec3 q = above(p, 6.0);
	vec3 f = vec3(abs(q.x), q.y, q.z);
	vec2 r = vec2(slab(q, vec3(0.0, -1.1, 0.0), vec3(11.0, 1.2, 6.0), 0.4), 2.0);
	r = both(r, vec2(bolt_up(f, vec3(8.6, -2.3, 3.2), 1.25), 4.0));
	r = both(r, vec2(slab(q, vec3(0.0, -16.0, 0.0), vec3(3.5, 15.5, 3.5), 0.8), 1.0));
	float web = max(max(side_of(f.xy, vec2(9.4, -2.0), vec2(0.80, -0.60)), max(-10.6 - q.y, q.y + 1.0)), max(abs(q.z) - 0.8, 3.0 - f.x));
	r = both(r, vec2(web, 1.0));
	r = both(r, vec2(drum(q, vec3(0.0, -32.0, 0.0), vec3(0.0, -27.6, 0.0), 6.0, 0.6), 3.0));
	r = both(r, vec2(bent_tube(q, vec3(4.9, -26.0, 1.6), vec3(5.0, -9.0, 1.8), vec3(4.6, -3.0, 2.0), 0.85), 5.0));
	r = both(r, vec2(slab(q, vec3(2.6, -16.0, 1.6), vec3(4.0, 0.8, 2.6), 0.3), 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 6.0);
	glow = 0.0;
	if (id < 1.5) painted(q, GREY * 0.86, 0.42, 0.7, worn, pit, col, shine);
	else if (id < 2.5) painted(q + 7.0, DARK * 1.5, 0.40, 0.7, worn, pit, col, shine);
	else if (id < 3.5) steel(q, GUN * 1.2, worn, pit, col, shine);
	else if (id < 4.5) steel(q, STEEL * 0.70, worn, pit, col, shine);
	else rubber(q, vec3(0.080, 0.078, 0.085), worn, pit, col, shine);
	col *= mix(1.0, 0.74, smoothstep(-9.0, -1.0, q.y) * (0.5 + 0.5 * cloudy(q * vec3(0.8, 0.3, 0.8))));
}
#endif

// ── 벽에서 뻗은 까치발. +x 쪽이 벽이다. 길이 42. 위아래 관을 비스듬한 관이 버틴다 ──
#ifdef GEAR_ARM
vec2 shape(vec3 p) {
	float s = abs(p.y);
	float d = drum(vec3(p.x, s, p.z), vec3(0.0, 7.8, 0.0), vec3(44.0, 9.6, 0.0), 1.75, 0.3);
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(drum(p, vec3(2.5, 7.0, 0.0), vec3(19.5, -7.6, 0.0), 1.15, 0.2), 1.0));
	r = both(r, vec2(drum(p, vec3(21.0, -7.6, 0.0), vec3(40.0, 8.6, 0.0), 1.15, 0.2), 1.0));
	r = both(r, vec2(slab(p, vec3(1.0, 0.0, 0.0), vec3(1.7, 10.4, 5.0), 0.5), 2.0));                         // 기계가 붙는 판
	r = both(r, vec2(raise(length(vec2(p.x - 20.2, p.y + 7.6)) - 3.1, p.z, 2.5, 0.4), 2.0));                   // 세 관이 모이는 이음쇠
	r = both(r, vec2(bolt(p, vec3(20.2, -7.6, 2.6), 1.2), 4.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) painted(p, GREY * 0.58, 0.44, 0.8, worn, pit, col, shine);
	else if (id < 2.5) painted(p + 7.0, DARK * 1.3, 0.42, 0.6, worn, pit, col, shine);
	else steel(p, STEEL * 0.70, worn, pit, col, shine);
}
#endif

// ── 탐조등. 빛이 +x 로 나간다. 원점은 고개를 돌리는 축 ──
#ifdef GEAR_LAMP
vec2 shape(vec3 p) {
	float rim = length(p.yz);
	// 뒤가 둥근 통. 앞으로 갈수록 벌어진다.
	float r0 = mix(10.4, 13.0, smoothstep(-15.0, 6.0, p.x));
	float d = smax(rim - r0, max(-17.0 - p.x, p.x - 9.0), 5.0);
	vec2 r = vec2(d * 0.94, 1.0);
	// 식힘살
	for (int i = 0; i < 4; i++) {
		float x = -13.6 + 2.7 * float(i);
		float fin = max(rim - 13.7 + 0.35 * float(3 - i), abs(p.x - x) - 0.55);
		r = both(r, vec2(fin, 3.0));
	}
	// 앞테. 네 군데를 걸쇠로 조인다.
	float bezel = smax(max(rim - 15.2, 12.4 - rim), abs(p.x - 11.0) - 3.1, 0.9);
	r = both(r, vec2(groove(bezel, p.x - 9.6, 0.5, 0.6), 2.0));
	float g = atan(p.z, p.y);
	float near = abs(fract(g / PI2 * 6.0 + 0.5) - 0.5) / 6.0 * PI2 * 15.0;
	r = both(r, vec2(max(max(near - 1.5, abs(rim - 15.4) - 0.9), abs(p.x - 8.8) - 2.8), 4.0));
	// 유리. 앞으로 조금 불룩하다.
	r = both(r, vec2(max(length(p - vec3(-15.5, 0.0, 0.0)) - 30.4, max(rim - 12.6, 10.0 - p.x)), 5.0));
	// 축과 뒤꽁무니의 전선 구멍
	r = both(r, vec2(drum(p, vec3(0.0, 0.0, 9.0), vec3(0.0, 0.0, 14.0), 5.2, 0.7), 3.0));
	r = both(r, vec2(bolt(p, vec3(0.0, 0.0, 14.0), 2.1), 4.0));
	r = both(r, vec2(drum(p, vec3(-20.0, 0.0, 0.0), vec3(-16.0, 0.0, 0.0), 3.0, 0.7), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) painted(p, GREY * 0.76, 0.50, 0.45, worn * 0.8, pit, col, shine);
	else if (id < 2.5) painted(p + 5.0, GREY * 1.05, 0.54, 0.4, worn, pit, col, shine);
	else if (id < 3.5) painted(p + 9.0, DARK * 1.5, 0.46, 0.3, worn, pit, col, shine);
	else if (id < 4.5) steel(p, STEEL * 0.85, worn, pit, col, shine);
	else glass(vec3(0.62, 0.60, 0.50), col, shine);
}
#endif

// ── 등의 축을 무는 함. 등 뒤에 있고 지주나 까치발의 끝에 물린다. 속에 고개를 돌리는 모터가 있다. 원점은 축 ──
#ifdef GEAR_HUB
vec2 shape(vec3 p) {
	vec2 r = vec2(slab(p, vec3(0.0), vec3(8.6, 9.4, 6.0), 2.2), 1.0);
	r.x = groove(r.x, abs(p.y) - 6.0, 0.4, 0.5);
	r = both(r, vec2(bolt(vec3(abs(p.x), abs(p.y), p.z), vec3(6.2, 7.6, 5.9), 0.95), 3.0));
	r = both(r, vec2(drum(p, vec3(0.0, 0.0, 4.0), vec3(0.0, 0.0, 9.0), 6.4, 0.6), 2.0));
	r = both(r, vec2(drum(p, vec3(0.0, 8.0, 0.0), vec3(0.0, 12.6, 0.0), 6.4, 0.5), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) painted(p, GREY * 0.62, 0.46, 0.6, worn, pit, col, shine);
	else if (id < 2.5) painted(p + 5.0, DARK * 1.2, 0.44, 0.4, worn, pit, col, shine);
	else steel(p, STEEL * 0.75, worn, pit, col, shine);
}
#endif

// ── 지주 한 도막. 위아래 끝의 테를 맞대어 볼트로 조인다. 원점은 위 끝, 길이 92 ──
#ifdef GEAR_POLE
vec2 shape(vec3 p) {
	float d = max(length(p.xz) - 4.7, max(-p.y, p.y - 92.0));
	vec2 r = vec2(d, 1.0);
	float e = min(p.y, 92.0 - p.y);
	r = both(r, vec2(smax(length(p.xz) - 7.0, max(-e, e - 1.7), 0.4), 2.0));
	vec3 k = vec3(abs(p.x), p.y < 46.0 ? p.y : 92.0 - p.y, p.z);
	r = both(r, vec2(bolt_up(vec3(k.x, -k.y, k.z), vec3(5.6, -1.7, 2.6), 0.95), 3.0));
	r = both(r, vec2(max(length(p.xz - vec2(2.5, 4.9)) - 1.05, max(-p.y, p.y - 92.0)), 4.0));                      // 지주를 타고 오르는 전선
	float clip = abs(abs(p.y - 46.0) - 23.0) - 1.0;
	r = both(r, vec2(max(max(length(p.xz) - 5.3, clip), -0.2 - p.z), 2.0));
	r = both(r, vec2(max(length(p.xz - vec2(2.5, 4.9)) - 1.7, clip), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) painted(p, GREY * 0.56, 0.44, 0.8, worn * 0.7, pit, col, shine);
	else if (id < 2.5) painted(p + 5.0, GREY * 0.50, 0.42, 0.8, worn * 0.8, pit, col, shine);
	else if (id < 3.5) steel(p, STEEL * 0.75, worn, pit, col, shine);
	else rubber(p, vec3(0.075, 0.075, 0.082), worn, pit, col, shine);
}
#endif

// ── 지주의 발. 원점은 바닥 ──
#ifdef GEAR_FOOT
vec2 shape(vec3 p) {
	vec3 q = above(p, 9.0);
	vec3 f = vec3(abs(q.x), q.y, q.z);
	vec2 r = vec2(slab(q, vec3(0.0, -1.4, 0.0), vec3(14.0, 1.5, 9.0), 0.4), 1.0);
	r = both(r, vec2(bolt_up(f, vec3(11.2, -2.9, 5.4), 1.5), 3.0));
	r = both(r, vec2(drum(q, vec3(0.0, -13.0, 0.0), vec3(0.0, -2.0, 0.0), 5.6, 0.4), 2.0));
	float web = max(max(side_of(f.xy, vec2(12.4, -2.6), vec2(0.74, -0.67)), max(-11.6 - q.y, q.y + 1.0)), max(abs(q.z) - 0.9, 4.0 - f.x));
	r = both(r, vec2(web, 2.0));
	float rib = max(max(side_of(vec2(q.z, q.y), vec2(8.2, -2.6), vec2(0.86, -0.51)), max(-11.6 - q.y, q.y + 1.0)), max(f.x - 0.9, 3.0 - q.z));
	r = both(r, vec2(rib, 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 9.0);
	glow = 0.0;
	if (id < 1.5) painted(q, DARK * 1.2, 0.40, 0.8, worn, pit, col, shine);
	else if (id < 2.5) painted(q + 5.0, GREY * 0.56, 0.42, 0.9, worn, pit, col, shine);
	else steel(q, STEEL * 0.70, worn, pit, col, shine);
	col *= mix(1.0, 0.72, smoothstep(-10.0, -1.0, q.y) * (0.5 + 0.5 * cloudy(q * vec3(0.7, 0.3, 0.7))));
}
#endif

// ── 천장 레일 한 도막. 옆으로 누인 형강이고 가운데에 전기를 나르는 구리 줄이 지나간다. 원점은 가운데의 아랫날개, 길이 140 ──
#ifdef GEAR_RAIL
vec2 shape(vec3 p) {
	vec3 q = above(p, 5.0);
	float s = abs(q.x);
	float d = min(slab(q, vec3(0.0, -7.1, 0.0), vec3(70.6, 0.9, 5.0), 0.3), slab(q, vec3(0.0, 0.5, 0.0), vec3(70.6, 1.0, 5.0), 0.3));
	d = min(d, slab(q, vec3(0.0, -3.2, 0.0), vec3(70.6, 4.2, 0.9), 0.0));
	d = smin(d, max(max(s - 70.6, abs(q.z) - 2.2), min(abs(q.y + 5.9), abs(q.y + 0.9)) - 0.6), 0.8);
	vec2 r = vec2(d, 1.0);
	float bar = max(length(vec2(q.y + 3.4, q.z - 2.4)) - 0.62, s - 70.6);
	r = both(r, vec2(bar, 2.0));
	float u = abs(fract(q.x / 23.4 + 0.5) - 0.5) * 23.4;
	r = both(r, vec2(slab(vec3(u, q.y, q.z), vec3(0.0, -3.4, 1.8), vec3(1.0, 1.3, 1.5), 0.3), 3.0));               // 줄을 잡는 사기
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 5.0);
	glow = 0.0;
	if (id < 1.5) painted(q * vec3(0.5, 1.0, 1.0), GREY * 0.62, 0.42, 0.7, worn * 0.7, pit, col, shine);
	else if (id < 2.5) { col = vec3(0.420, 0.245, 0.150); shine = 0.66; }
	else { col = vec3(0.300, 0.290, 0.280); shine = 0.5; }
}
#endif

// ── 레일을 잇는 덧판. 도막이 만나는 자리를 덮는다 ──
#ifdef GEAR_SPLICE
vec2 shape(vec3 p) {
	vec3 q = above(p, 5.0);
	vec2 r = vec2(slab(q, vec3(0.0, -3.2, 2.6), vec3(8.0, 2.7, 1.3), 0.4), 1.0);
	r = both(r, vec2(bolt(vec3(abs(abs(q.x) - 4.4), q.y, q.z), vec3(1.9, -3.2, 3.9), 1.05), 2.0));
	r = both(r, vec2(slab(q, vec3(0.0, 0.7, 0.0), vec3(8.0, 1.5, 5.6), 0.4), 1.0));
	r = both(r, vec2(slab(q, vec3(0.0, -7.3, 0.0), vec3(8.0, 1.4, 5.6), 0.4), 1.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 5.0);
	glow = 0.0;
	if (id < 1.5) painted(q, GREY * 0.62, 0.42, 0.7, worn * 0.8, pit, col, shine);
	else steel(q, STEEL * 0.46, worn, pit, col, shine);
}
#endif

// ── 레일을 천장에 거는 봉과 물림쇠 ──
#ifdef GEAR_HANGER
vec2 shape(vec3 p) {
	vec3 q = above(p, 5.0);
	vec2 r = vec2(max(length(q.xz) - 1.45, max(-30.0 - q.y, q.y + 8.0)), 1.0);
	r = both(r, vec2(drum(q, vec3(0.0, -13.0, 0.0), vec3(0.0, -10.4, 0.0), 2.7, 0.3), 1.0));
	r = both(r, vec2(slab(q, vec3(0.0, -9.2, 0.0), vec3(8.2, 1.3, 6.2), 0.5), 2.0));
	vec3 f = vec3(abs(q.x), q.y, q.z);
	r = both(r, vec2(slab(f, vec3(5.8, -7.0, 5.4), vec3(2.0, 2.7, 1.1), 0.4), 2.0));                            // 윗날개를 무는 턱
	r = both(r, vec2(bolt(f, vec3(5.8, -7.4, 6.4), 1.05), 1.0));
	// 레일이 만나는 자리의 덧판
	r = both(r, vec2(slab(q, vec3(0.0, -3.2, 2.6), vec3(8.0, 2.7, 1.3), 0.4), 2.0));
	r = both(r, vec2(bolt(f, vec3(5.0, -3.2, 3.9), 1.05), 1.0));
	r = both(r, vec2(slab(q, vec3(0.0, 0.7, 0.0), vec3(8.0, 1.5, 5.6), 0.4), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 5.0);
	glow = 0.0;
	if (id < 1.5) steel(q, STEEL * 0.48, worn, pit, col, shine);
	else painted(q, GREY * 0.64, 0.42, 0.7, worn * 0.8, pit, col, shine);
}
#endif

// ── 레일 끝의 멈춤쇠. 주황 고무가 스캐너를 받는다 ──
#ifdef GEAR_STOP
vec2 shape(vec3 p) {
	vec3 q = above(p, 7.0);
	vec2 r = vec2(slab(q, vec3(0.0, -2.0, 0.0), vec3(5.0, 8.4, 7.0), 0.8), 1.0);
	r.x = groove(r.x, q.y + 6.2, 0.4, 0.5);
	r = both(r, vec2(bolt(vec3(abs(q.x), q.y, q.z), vec3(2.5, -8.0, 7.0), 1.05), 3.0));
	r = both(r, vec2(bolt(vec3(abs(q.x), q.y, q.z), vec3(2.5, -3.4, 7.0), 1.05), 3.0));
	r = both(r, vec2(slab(q, vec3(0.0, 8.8, 0.0), vec3(5.6, 2.7, 6.6), 1.1), 2.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 7.0);
	glow = 0.0;
	if (id < 1.5) painted(q, GREY * 0.72, 0.44, 0.6, worn, pit, col, shine);
	else if (id < 2.5) painted(q, ORANGE, 0.34, 0.5, worn * 0.7, pit, col, shine);
	else steel(q, STEEL * 0.75, worn, pit, col, shine);
}
#endif

// ── 레일을 타고 다니는 스캐너. 바퀴 둘이 아랫날개에 걸리고 몸통이 그 밑에 매달린다. 원점은 레일의 아랫날개 ──
#ifdef GEAR_TROLLEY
vec2 shape(vec3 p) {
	vec3 q = above(p, 9.0);
	vec3 f = vec3(abs(q.x), q.y, q.z);
	// 레일을 감싸 바퀴를 잡는 옆판
	vec2 r = vec2(raise(smax(box2(q.xy, vec2(0.0, -0.8), vec2(12.6, 5.4), 1.4), side_of(f.xy, vec2(9.6, -6.0), vec2(0.72, -0.70)), 0.8), q.z - 7.4, 0.9, 0.3), 2.0);
	r = both(r, vec2(drum(f, vec3(7.0, -2.0, 7.4), vec3(7.0, -2.0, 9.6), 3.3, 0.5), 3.0));
	r = both(r, vec2(bolt(f, vec3(7.0, -2.0, 9.4), 1.25), 4.0));
	// 옆판을 잇는 물림쇠
	r = both(r, vec2(slab(q, vec3(0.0, -4.0, 8.0), vec3(2.6, 1.5, 1.0), 0.4), 5.0));
	// 몸통. 아래로 갈수록 좁아진다.
	float body = max(side_of(f.xy, vec2(17.0, 2.4), vec2(13.0, 4.2)), max(2.2 - q.y, q.y - 14.6));
	body = smax(body, abs(q.z) - 8.6 + 0.10 * (q.y - 2.0), 1.6);
	body = groove(body, q.y - 5.2, 0.4, 0.55);
	for (int i = 0; i < 3; i++) body = max(body, -max(box2(f.xy, vec2(9.4 - 0.25 * float(i), 7.6 + 1.9 * float(i)), vec2(2.6, 0.45), 0.4), 5.6 - q.z));
	r = both(r, vec2(body, 1.0));
	// 상태등 자리와 렌즈 통
	r = both(r, vec2(drum(q, vec3(0.0, 9.4, 6.8), vec3(0.0, 9.4, 8.6), 2.5, 0.4), 3.0));
	r = both(r, vec2(drum(q, vec3(0.0, 13.4, 0.0), vec3(0.0, 17.6, 0.0), 7.6, 0.7), 3.0));
	r = both(r, vec2(ball(q, vec3(0.0, 17.0, 0.0), 5.6), 6.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 9.0);
	glow = 0.0;
	if (id < 1.5) {
		painted(q, GREY * 1.12, 0.48, 0.4, worn, pit, col, shine);
		if (q.z < 6.6 && q.y > 6.6 && q.y < 12.4 && abs(q.x) > 6.0 && abs(q.x) < 12.6) { col = vec3(0.026, 0.026, 0.032); shine = 0.2; }
	}
	else if (id < 2.5) painted(q + 5.0, GREY * 0.86, 0.44, 0.5, worn, pit, col, shine);
	else if (id < 3.5) steel(q, GUN * 1.1, worn, pit, col, shine);
	else if (id < 4.5) steel(q, STEEL * 0.85, worn, pit, col, shine);
	else if (id < 5.5) steel(q, STEEL * 0.55, worn, pit, col, shine);
	else glass(vec3(0.210, 0.050, 0.045), col, shine);
}
#endif

// ── 감지선의 발신기. 면에 붙어 +x 로 빛을 쏜다. 원점은 붙은 면 ──
#ifdef GEAR_EYE
vec2 shape(vec3 p) {
	float s = abs(p.y);
	vec2 r = vec2(slab(p, vec3(0.8, 0.0, 0.0), vec3(1.1, 9.0, 5.6), 0.4), 2.0);
	float body = side_of(vec2(p.x, s), vec2(1.0, 7.0), vec2(1.6, 9.0));
	body = smax(body, max(p.x - 9.0, abs(p.z) - 4.9), 1.4);
	body = groove(body, p.x - 3.6, 0.35, 0.45);
	r = both(r, vec2(max(body, 0.6 - p.x), 1.0));
	r = both(r, vec2(drum(p, vec3(8.0, 0.0, 0.0), vec3(10.8, 0.0, 0.0), 3.9, 0.5), 3.0));
	r = both(r, vec2(egg(p, vec3(10.6, 0.0, 0.0), vec3(2.0, 2.9, 2.9)), 4.0));
	r = both(r, vec2(bolt(vec3(p.x, s, p.z), vec3(6.0, 4.0, 4.9), 0.75), 3.0));
	r = both(r, vec2(drum(p, vec3(0.6, 7.2, 0.0), vec3(5.0, 7.2, 0.0), 2.3, 0.4), 3.0));                       // 받는 쪽을 세우는 대를 꽂는 자리
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) painted(p, vec3(0.430, 0.165, 0.140), 0.46, 0.4, worn, pit, col, shine);
	else if (id < 2.5) painted(p + 5.0, DARK * 1.5, 0.42, 0.5, worn, pit, col, shine);
	else if (id < 3.5) steel(p, STEEL * 0.66, worn, pit, col, shine);
	else glass(vec3(0.340, 0.050, 0.045), col, shine);
}
#endif

// ── 받는 쪽을 세우는 가는 대 한 도막. +x 로 20 ──
#ifdef GEAR_ROD
vec2 shape(vec3 p) {
	return vec2(drum(p, vec3(-0.5, 0.0, 0.0), vec3(20.5, 0.0, 0.0), 1.15, 0.2), 1.0);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	painted(vec3(p.x * 0.4, p.yz), GREY * 0.66, 0.46, 0.4, worn * 0.4, pit, col, shine);
}
#endif

// ── 감지선의 받는 쪽. 대 끝에서 옆으로 뻗어 빛을 마주 본다. 원점은 빛이 끝나는 자리, 대는 y 7.2 에 있다 ──
#ifdef GEAR_CATCH
vec2 shape(vec3 p) {
	vec2 r = vec2(drum(p, vec3(-8.0, 7.2, 0.0), vec3(3.6, 7.2, 0.0), 1.15, 0.2), 2.0);
	r = both(r, vec2(slab(p, vec3(2.6, 3.4, 0.0), vec3(1.4, 5.6, 2.0), 0.6), 2.0));
	float body = slab(p, vec3(2.2, 0.0, 0.0), vec3(3.2, 4.6, 4.4), 1.2);
	r = both(r, vec2(groove(body, p.x - 3.2, 0.35, 0.4), 1.0));
	r = both(r, vec2(drum(p, vec3(-2.4, 0.0, 0.0), vec3(0.0, 0.0, 0.0), 3.4, 0.4), 3.0));
	r = both(r, vec2(egg(p, vec3(-2.2, 0.0, 0.0), vec3(1.5, 2.4, 2.4)), 4.0));
	r = both(r, vec2(bolt(p, vec3(3.6, 7.2, 1.0), 1.2), 3.0));
	return r;
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) painted(p, vec3(0.430, 0.165, 0.140), 0.46, 0.4, worn, pit, col, shine);
	else if (id < 2.5) painted(p + 5.0, DARK * 1.6, 0.42, 0.5, worn, pit, col, shine);
	else if (id < 3.5) steel(p, STEEL * 0.66, worn, pit, col, shine);
	else glass(vec3(0.340, 0.050, 0.045), col, shine);
}
#endif
