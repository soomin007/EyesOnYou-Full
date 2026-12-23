// 무인 화물 열차. 낮은 짐차 둘에 화물 상자를 하나씩 얹고 앞머리가 끈다. 치수는 scripts/TrainHazard.gd 의 판정(520 x 130)에 맞춘다.
//
// 앞머리는 열차의 좌표(바닥 한가운데가 원점, 오른쪽이 앞)를 그대로 쓰고, 짐차와 대차와 연결기는 제 한가운데의 바닥이 원점이다.
// 옆판의 깊이가 FACE 이고 폭이 그 두 배다. 위에서 조금 내려다보므로 지붕이 9.5px 만큼 보인다. 그래서 옆판의 윗변은 예전 그림보다
// 그만큼 낮고, 지붕 끝이 예전 그림의 꼭대기와 같다.

const float UNIT = 2.0;

#include "res://tools/bake/machine_parts.gdshaderinc"

const float FACE = 28.0;

const vec3 NAVY = vec3(0.285, 0.365, 0.435);        // 푸른 화물 상자
const vec3 BRICK = vec3(0.470, 0.285, 0.215);       // 붉은 화물 상자
const vec3 SLATE = vec3(0.375, 0.415, 0.475);       // 앞머리 옆판
const vec3 MASK = vec3(0.590, 0.620, 0.655);        // 앞머리 이마
const vec3 FRAME = vec3(0.215, 0.230, 0.260);       // 짐차 틀
const vec3 IRON = vec3(0.260, 0.262, 0.285);
const vec3 STEEL = vec3(0.560, 0.570, 0.600);
const vec3 AMBER = vec3(0.920, 0.600, 0.130);
const vec3 LAMP = vec3(1.000, 0.900, 0.680);
const vec3 MARKER = vec3(1.000, 0.560, 0.180);

// 골판의 단면. 0 이 골이고 1 이 마루다.
float corrugate(float x, float gap) {
	float u = abs(fract(x / gap) - 0.5) * 2.0;
	float k = clamp((u - 0.27) / 0.46, 0.0, 1.0);
	return mix(k, k * k * (3.0 - 2.0 * k), 0.5);
}

// 가운데가 at, 반너비 h 인 표시등. 쇠 틀에 주황 유리를 끼웠다. id 는 틀 frame_id, 유리 6
vec2 marker_lamp(vec3 q, vec3 at, float frame_id) {
	vec3 c = q - at;
	float d = slab(c, vec3(0.0), vec3(11.2, 4.3, 2.6), 1.2);
	d = max(d, -slab(c, vec3(0.0, 0.0, 3.4), vec3(9.4, 2.7, 2.4), 0.8));
	vec2 r = vec2(d, frame_id);
	return both(r, vec2(slab(c, vec3(0.0, 0.0, 0.6), vec3(9.6, 2.8, 1.4), 0.9), 6.0));
}

// 열차가 함께 쓰는 재질. 아래로 갈수록 바퀴에서 튄 쇳가루와 기름때가 앉는다.
void grimy(vec3 q, float from, inout vec3 col, inout float shine) {
	float low = smoothstep(from, from + 26.0, q.y + 9.0 * (cloudy(q * vec3(0.07, 0.05, 0.07) + 3.0) - 0.5));
	col = mix(col, col * vec3(0.52, 0.44, 0.38) + vec3(0.012, 0.007, 0.003), low * 0.72);
	shine = mix(shine, min(shine, 0.30), low * 0.8);
}

// 칠한 강판. 열차는 몸집이 커서 얼룩의 크기를 두 배로 벌린다.
void livery(vec3 q, vec3 base, float gloss, float old, float worn, float pit, inout vec3 col, inout float shine) {
	painted(q * 0.5, base, gloss, old, worn, pit, col, shine);
	// 이음매와 볼트에서 흘러내린 녹물
	float run = smoothstep(0.60, 0.80, cloudy(vec3(q.x * 0.42, q.y * 0.035, 3.0))) * smoothstep(0.30, 0.62, cloudy(vec3(q.x * 0.1, q.y * 0.06, 17.0)));
	col = mix(col, col * 0.55 + RUST * 0.42, run * old * 0.72);
}

// ── 짐차. 낮은 틀 위에 화물 상자가 네 귀의 잠금쇠로 물려 있다. opt.x 1 은 옆문이 달린 붉은 상자 ──
#ifdef TRAIN_WAGON
const float TOP = -114.5;
const float FLOOR = -41.0;

vec2 crate(vec3 q) {
	vec3 mid = vec3(0.0, (TOP + FLOOR) * 0.5, 0.0);
	float tall = (FLOOR - TOP) * 0.5;
	float body = slab(q, mid, vec3(77.0, tall, FACE), 0.8);
	if (body > 7.0) return vec2(body - 3.0, 1.0);
	float s = abs(q.x);
	vec2 at = q.xy;
	// 틀 안쪽은 골판이다. 짐에 부딪혀 안에서 밀려 나온 자리와 밖에서 찍힌 자리가 있다.
	float wave = corrugate(q.x + 5.5, 11.0);
	float sink = mix(5.0, 1.8, wave);
	vec2 hit = (at - vec2(-33.0, -63.0)) / vec2(13.0, 9.0);
	vec2 swell = (at - vec2(44.0, -84.0)) / vec2(15.0, 13.0);
	sink += (1.0 - opt.x) * (2.4 * exp(-dot(hit, hit)) - 1.2 * exp(-dot(swell, swell)));
	float open = box2(at, vec2(0.0, mid.y), vec2(71.0, tall - 5.4), 0.5);
	float d = max(body, -max(open, FACE - sink - q.z));
	// 지붕도 골판이다
	float roof = mix(2.2, 0.6, corrugate(q.x, 11.0));
	d = max(d, -max(box2(q.xz, vec2(0.0), vec2(72.0, FACE - 3.0), 0.5), q.y - TOP - roof));
	// 지게차가 발을 끼우는 구멍
	d = max(d, -max(box2(vec2(s, q.y), vec2(20.0, FLOOR + -2.6), vec2(6.6, 1.5), 0.4), FACE - 7.0 - q.z));
	vec2 r = vec2(d, 1.0);
	// 네 귀의 쇳덩이. 크레인과 잠금쇠가 물리는 구멍이 있다.
	vec3 c = vec3(s - 73.2, abs(q.y - mid.y) - tall + 4.0, q.z);
	float block = slab(c, vec3(0.0, 0.0, FACE - 3.0), vec3(4.6, 4.3, 4.2), 0.7);
	block = max(block, -max(box2(c.xy, vec2(0.0), vec2(1.5, 2.5), 1.4), FACE - 3.0 - c.z));
	r = both(r, vec2(block, 2.0));
	if (opt.x > 0.5) {
		// 두 짝 옆문. 짝마다 잠금대가 둘이고 바깥쪽에 경첩이 넷이다.
		float leaf = slab(q, vec3(0.0, mid.y, FACE - 6.0), vec3(36.5, tall - 5.6, 4.4), 0.5);
		leaf = groove(leaf, q.x, 0.9, 2.2);
		float press = box2(vec2(abs(s - 18.2), q.y), vec2(0.0, mid.y), vec2(14.6, tall - 10.0), 2.0);
		leaf += 0.9 * smoothstep(0.8, -0.8, press) * (0.55 + 0.45 * corrugate(q.y + 3.0, 14.0));
		r = both(r, vec2(leaf, 3.0));
		vec2 b = vec2(abs(s - 18.2) - 8.6, q.y);
		float z = q.z - (FACE + 0.3);
		float rod = max(length(vec2(b.x, z)) - 1.15, abs(q.y - mid.y) - tall + 3.4);
		for (int i = 0; i < 4; i++) {
			float y = mid.y + (float(i) - 1.5) * 18.0;
			rod = min(rod, slab(vec3(b.x, q.y - y, z), vec3(0.0, 0.0, -0.6), vec3(2.2, 1.4, 1.4), 0.4));       // 잠금대를 잡아 주는 고리
		}
		rod = min(rod, slab(vec3(b.x, abs(q.y - mid.y) - tall + 4.6, z), vec3(0.0, 0.0, -0.2), vec3(1.9, 2.4, 1.9), 0.5));          // 위아래 턱에 걸리는 갈고리
		// 손잡이는 옆으로 뉘어 잠근다
		rod = min(rod, limb(vec3(abs(s - 18.2), q.y, z), vec3(8.6, -66.0, 0.9), vec3(1.2, -65.0, 1.4), 0.95, 0.80));
		r = both(r, vec2(rod, 4.0));
		for (int i = 0; i < 4; i++) {
			float y = mid.y + (float(i) - 1.5) * 16.5;
			r = both(r, vec2(slab(vec3(s, q.y, q.z), vec3(37.2, y, FACE - 0.8), vec3(2.6, 1.5, 1.5), 0.5), 2.0));
		}
	} else {
		// 찢어진 자리에 덧대어 용접한 판
		vec2 k = r2(0.03) * (at - vec2(28.0, -61.0));
		float edge_ = box2(k, vec2(0.0), vec2(12.0, 9.0), 0.8);
		float plate = raise(edge_, q.z - (FACE - 1.4), 0.7, 0.3);
		r = both(r, vec2(plate, 5.0));
		r = both(r, vec2(length(vec2(edge_, q.z - (FACE - 1.7))) - 0.85, 2.0));
	}
	// 화물표를 꽂는 판. 글자는 적지 않는다.
	vec2 card = at - vec2(opt.x > 0.5 ? 55.0 : -56.0, -97.0);
	r = both(r, vec2(raise(box2(card, vec2(0.0), vec2(7.6, 5.4), 0.6), q.z - (FACE - 0.8), 0.6, 0.25), 7.0));
	return r;
}

vec2 chassis(vec3 q) {
	float hull = slab(q, vec3(0.0, -24.0, 0.0), vec3(80.5, 16.0, FACE + 4.0), 0.0);
	if (hull > 6.0) return vec2(hull - 2.0, 8.0);
	float s = abs(q.x);
	// 가운데가 깊은 옆보. 위아래 턱과 그 사이의 판, 판을 버티는 살로 되어 있다.
	float low = -27.0 + 7.0 * smoothstep(58.0, 36.0, s);
	float d = slab(q, vec3(0.0, -37.2, 0.0), vec3(79.0, 1.5, FACE + 0.8), 0.5);
	d = min(d, max(max(abs(q.z - (FACE - 3.4)) - 1.0, s - 78.6), max(q.y - low, -37.0 - q.y)));
	d = min(d, max(max(abs(q.y - low + 1.2) - 1.3, abs(q.z - (FACE - 1.6)) - 2.4), s - 78.6));
	float rib = abs(fract(q.x / 15.7) - 0.5) * 15.7;
	d = min(d, max(max(max(7.85 - rib - 0.8, abs(q.z - (FACE - 1.8)) - 2.0), s - 78.6), max(q.y - low, -37.0 - q.y)));
	d = min(d, slab(vec3(s, q.y, q.z), vec3(78.4, -32.0, 0.0), vec3(1.7, 6.2, FACE - 3.0), 0.5));          // 끝보
	vec2 r = vec2(d * 0.9, 8.0);
	// 상자를 물고 있는 잠금쇠
	r = both(r, vec2(drum(vec3(s, q.y, q.z), vec3(73.2, -41.6, FACE - 4.0), vec3(73.2, -38.0, FACE - 4.0), 2.6, 0.5), 2.0));
	// 되비침 띠
	float tape = abs(fract(q.x / 15.7 + 0.5) - 0.5) * 15.7;
	r = both(r, vec2(max(raise(max(tape - 5.2, abs(q.y + 31.6) - 1.7), q.z - (FACE - 2.2), 0.45, 0.2), max(15.0 - s, s - 72.0)), 9.0));
	r = both(r, marker_lamp(q, vec3(0.0, -31.0, FACE - 0.4), 2.0));
	// 주차 제동 손바퀴
	vec3 w = q - vec3(24.5, -30.0, FACE + 1.6);
	float turn = abs(fract(atan(w.y, w.x) / PI2 * 5.0 + 0.2) - 0.5) / 5.0 * PI2 * length(w.xy);
	float wheel = length(vec2(length(w.xy) - 5.2, w.z)) - 0.85;
	wheel = min(wheel, max(max(turn - 0.55, abs(w.z) - 0.5), length(w.xy) - 5.2));
	wheel = min(wheel, drum(w, vec3(0.0, 0.0, -4.0), vec3(0.0, 0.0, 1.1), 1.5, 0.4));
	r = both(r, vec2(wheel, 10.0));
	// 틀 밑에 띠쇠로 매단 공기통과 제동통. 막대가 대차로 이어진다.
	r = both(r, vec2(drum(q, vec3(-25.0, -14.0, 14.0), vec3(6.0, -14.0, 14.0), 5.4, 2.2), 11.0));
	for (int i = 0; i < 2; i++) {
		float x = i == 0 ? -18.0 : -1.0;
		float strap = max(abs(length(q.yz - vec2(-14.0, 14.0)) - 5.7) - 0.4, abs(q.x - x) - 1.3);
		strap = min(strap, slab(q, vec3(x, -20.0, 18.0), vec3(1.3, 4.0, 0.7), 0.2));
		r = both(r, vec2(strap, 2.0));
	}
	r = both(r, vec2(min(drum(q, vec3(13.0, -14.5, 16.0), vec3(23.0, -14.5, 16.0), 4.1, 0.8), slab(q, vec3(18.0, -19.0, 14.0), vec3(3.6, 3.0, 3.0), 0.4)), 11.0));
	r = both(r, vec2(min(limb(q, vec3(23.0, -14.5, 16.0), vec3(40.0, -12.5, 16.0), 1.0, 1.0), limb(q, vec3(-25.0, -16.5, 14.0), vec3(-40.0, -19.0, 14.0), 0.9, 0.9)), 4.0));
	return r;
}

vec2 form(vec3 p) {
	vec3 q = above(p, FACE);
	return both(crate(q), chassis(q));
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, FACE);
	glow = 0.0;
	vec3 base = opt.x > 0.5 ? BRICK : NAVY;
	if (id < 1.5 || (id > 2.5 && id < 3.5)) {
		livery(q, base, 0.40, 0.35, worn, pit, col, shine);
		// 골에는 때가 끼고 마루는 쓸려서 밝다. 실제 크기에서 골판으로 읽히게 하는 것이 이 차이다.
		float in_panel = smoothstep(0.5, -0.5, box2(q.xy, vec2(0.0, (TOP + FLOOR) * 0.5), vec2(71.0, (FLOOR - TOP) * 0.5 - 5.4), 0.5));
		if (id < 1.5) col *= mix(1.0, mix(0.62, 1.10, corrugate(q.x + 5.5, 11.0)), in_panel);
		// 지붕은 먼지가 앉아 허옇다
		col = mix(col, vec3(0.40, 0.39, 0.38), smoothstep(0.6, 0.95, -n.y) * 0.30);
		grimy(q, -74.0, col, shine);
	}
	else if (id < 2.5) { livery(q + 9.0, base * 0.80, 0.42, 0.9, worn, pit, col, shine); grimy(q, -60.0, col, shine); }
	else if (id < 4.5) steel(q * 0.6, STEEL * 1.05, worn, pit, col, shine);
	else if (id < 5.5) livery(q + 30.0, vec3(0.44, 0.44, 0.42), 0.36, 1.0, worn, pit, col, shine);
	else if (id < 6.5) { col = mix(MARKER, vec3(1.0, 0.78, 0.46), smoothstep(2.4, 0.3, abs(q.y + 31.0))); shine = 0.95; glow = 1.0; }
	else if (id < 7.5) {
		vec2 k = q.xy - vec2(opt.x > 0.5 ? 55.0 : -56.0, -97.0);
		col = vec3(0.80, 0.79, 0.74) * (0.90 + 0.14 * cloudy(q * 0.6));
		float row = step(abs(fract(k.y / 2.6) - 0.5), 0.20) * step(abs(k.x + 1.0), 4.6) * step(abs(k.y), 3.9);
		col = mix(col, vec3(0.30, 0.30, 0.32), row * 0.75);
		col = mix(col, RUST, smoothstep(0.55, 0.8, worn) * 0.6);
		shine = 0.35;
	}
	else if (id < 8.5) { livery(q + 50.0, FRAME * 1.25, 0.36, 0.8, worn, pit, col, shine); grimy(q, -44.0, col, shine); }
	else if (id < 9.5) { col = AMBER * (0.84 + 0.22 * cloudy(q * 0.5)); shine = 0.55; grimy(q, -26.0, col, shine); }
	else if (id < 10.5) livery(q, vec3(0.72, 0.17, 0.11), 0.40, 0.7, worn, pit, col, shine);
	else { livery(q + 70.0, FRAME * 1.5, 0.45, 0.6, worn, pit, col, shine); grimy(q, -30.0, col, shine); }
}
#endif

// ── 앞머리. 사람이 타지 않으므로 창 대신 검은 감지 창이 있다 ──
#ifdef TRAIN_LOCO
const float TOP = -118.5;

float profile(vec2 p) {
	float d = smax(TOP - p.y, 83.0 - p.x, 4.0);
	d = smax(d, side_of(p, vec2(195.0, TOP), vec2(0.361, -0.932)), 7.0);
	d = smax(d, side_of(p, vec2(235.5, -103.0), vec2(0.891, -0.454)), 9.0);
	d = smax(d, p.x - 259.5, 7.0);
	return max(d, p.y + 26.0);
}

float hull(vec3 q) {
	float d = profile(q.xy);
	d = smax(d, box2(q.xz, vec2(100.0, 0.0), vec2(159.5, FACE), 17.0), 2.0);
	return smax(d, side_of(vec2(q.y, abs(q.z)), vec2(-108.5, FACE), vec2(-0.66, 0.75)), 2.5);       // 지붕 모서리를 비스듬히 깎았다
}

// 이마의 기울기를 따라 잰 x. 앞 모서리와 나란한 선이 세로줄이 된다.
float rake(vec2 p) {
	return p.x - 0.51 * (p.y + 80.0);
}

float eye_window(vec2 p) {
	return box2(vec2(rake(p), p.y), vec2(233.4, -80.0), vec2(8.2, 18.5), 3.6);
}

vec2 form(vec3 p) {
	vec3 q = above(p, FACE);
	float side = step(8.0, q.z);
	float d = hull(q);
	vec2 r = vec2(100.0, 1.0);
	if (d < 8.0) {
		// 점검문 둘. 왼쪽 문에는 송풍기와 환기창이 있고 오른쪽 문은 통짜다.
		float fan_door = box2(q.xy, vec2(126.0, -74.5), vec2(25.0, 32.0), 2.0);
		float big_door = box2(q.xy, vec2(178.5, -74.5), vec2(23.0, 32.0), 2.0);
		d = groove(d, min(abs(fan_door), abs(big_door)), 1.0, 1.5 * side);
		// 환기창. 비스듬한 날이 위에서 아래로 겹친다.
		float vent = box2(q.xy, vec2(126.0, -56.5), vec2(20.0, 10.6), 0.8);
		float slat = fract((q.y + 67.1) / 4.24);
		d = max(d, -max(vent, FACE - 0.3 - 3.6 * (1.0 - slat) - q.z));
		// 송풍기 구멍
		float fan = length(q.xy - vec2(126.0, -89.5));
		d = max(d, -max(fan - 12.4, FACE - 6.0 - q.z));
		float mouth = eye_window(q.xy);
		d += 1.5 * smoothstep(0.7, -0.7, mouth) * side;
		d = groove(d, rake(q.xy) - 218.5, 0.9, 1.1 * side * step(q.y, -41.0));         // 이마 판의 이음매
		r = vec2(d, mouth < -0.4 && q.z > 8.0 ? 2.0 : 1.0);
		// 감지 창의 고무 테
		r = both(r, vec2(max(length(vec2(hull(q), mouth)) - 1.15, 8.0 - q.z), 3.0));
		// 송풍기 날개와 앞을 막은 철망
		vec3 f = q - vec3(126.0, -89.5, FACE);
		float ang = atan(f.y, f.x);
		float blade = max(abs(f.z + 4.2 - 1.6 * (fract(ang / PI2 * 7.0 + fan * 0.03) - 0.5)) - 0.6, fan - 11.4);
		r = both(r, vec2(blade * 0.7, 4.0));
		float guard = min(abs(fan - 4.2), abs(fan - 8.2));
		guard = min(guard, abs(fan - 12.4) - 0.5);
		float spoke = abs(fract(ang / PI2 * 3.0 + 0.25) - 0.5) / 3.0 * PI2 * fan;
		guard = min(guard, spoke);
		r = both(r, vec2(max(length(vec2(max(guard, 0.0), f.z - 0.4)) - 0.62, fan - 13.6), 5.0));
		r = both(r, vec2(drum(f, vec3(0.0, 0.0, -4.0), vec3(0.0, 0.0, 1.2), 2.3, 0.6), 5.0));
		// 문 손잡이와 경첩
		vec2 k = vec2(abs(q.x - 178.5) - 17.0, q.y + 74.0);
		r = both(r, vec2(slab(vec3(k, q.z), vec3(0.0, 0.0, FACE + 0.5), vec3(1.5, 4.0, 1.1), 0.5), 5.0));
		for (int i = 0; i < 3; i++) {
			float y = -98.0 + 23.5 * float(i);
			r = both(r, vec2(drum(q, vec3(152.8, y - 3.2, FACE + 0.3), vec3(152.8, y + 3.2, FACE + 0.3), 1.35, 0.4), 5.0));
			r = both(r, vec2(drum(q, vec3(99.8, y - 3.2, FACE + 0.3), vec3(99.8, y + 3.2, FACE + 0.3), 1.35, 0.4), 5.0));
		}
		// 고압 표지
		vec2 g = q.xy - vec2(178.5, -92.0);
		float tri = max(abs(g.x) * 0.866 + g.y * 0.5, -g.y) - 3.6;
		r = both(r, vec2(raise(tri, q.z - FACE, 0.5, 0.3), 9.0));
		// 지붕 물받이
		r = both(r, vec2(limb(q, vec3(86.0, -108.0, FACE + 0.2), vec3(212.0, -108.0, FACE + 0.2), 1.1, 1.1), 1.0));
		// 아래 띠. 주의 줄무늬를 칠한 두꺼운 판을 볼트로 조였다.
		float belt = max(hull(q) - 0.9, max(abs(q.y + 33.6) - 6.4, 84.0 - q.x));
		r = both(r, vec2(belt, 7.0));
		float gap = (fract((q.x - 84.0) / 24.0) - 0.5) * 24.0;
		r = both(r, vec2(max(bolt(vec3(gap, abs(q.y + 33.6), q.z), vec3(0.0, 4.4, FACE + 0.9), 1.0), q.x - 238.0), 5.0));
	} else {
		r = vec2(d - 4.0, 1.0);
	}
	r = both(r, marker_lamp(q, vec3(180.0, -52.0, FACE + 0.6), 5.0));
	// 정비할 때 오르는 사다리
	float lad = max(max(abs(q.x - 91.4) - 6.0, abs(q.y + 72.0) - 36.0), abs(q.z - FACE - 2.0) - 3.0);
	if (lad < 4.0) {
		float rail = max(length(vec2(abs(q.x - 91.4) - 4.6, q.z - FACE - 2.6)) - 0.95, abs(q.y + 72.0) - 36.0);
		float step_ = (fract(q.y / 9.0) - 0.5) * 9.0;
		rail = min(rail, max(length(vec2(step_, q.z - FACE - 2.6)) - 0.85, max(abs(q.x - 91.4) - 4.6, abs(q.y + 72.0) - 35.0)));
		rail = min(rail, max(length(vec2(abs(q.y + 72.0) - 27.0, abs(q.x - 91.4) - 4.6)) - 0.9, abs(q.z - FACE) - 2.6));       // 벽에 붙인 다리
		r = both(r, vec2(rail, 5.0));
	} else r = both(r, vec2(lad - 1.0, 5.0));
	// 앞 등. 하나는 감지 창 안에, 하나는 이마 끝에 있다.
	vec3 a = q - vec3(232.0, -88.0, FACE - 1.6);
	r = both(r, vec2(length(vec2(length(a.xy) - 5.6, a.z)) - 0.9, 5.0));
	r = both(r, vec2(egg(a, vec3(0.0), vec3(5.0, 5.0, 1.8)), 6.0));
	vec3 way = normalize(vec3(0.62, 0.0, 0.78));
	vec3 b = q - vec3(253.6, -47.0, 22.0);
	r = both(r, vec2(drum(b, -way * 4.0, way * 1.6, 6.6, 0.8), 5.0));
	r = both(r, vec2(length(vec3(b - way * 0.4)) < 0.01 ? 0.0 : max(length(b - way * dot(b, way)) - 5.3, abs(dot(b, way)) - 2.8), 6.0));
	// 지붕: 냉각 상자, 둘레를 재는 감지기, 무전 안테나, 경적
	float box_ = slab(q, vec3(130.0, TOP - 1.6, -2.0), vec3(24.0, 2.8, 13.0), 0.8);
	box_ = groove(box_, (fract(q.x / 8.0) - 0.5) * 8.0, 0.8, 0.8);
	r = both(r, vec2(box_, 10.0));
	r = both(r, vec2(drum(q, vec3(182.0, TOP + 1.0, 6.0), vec3(182.0, TOP - 7.0, 6.0), 4.8, 0.8), abs(q.y - TOP + 3.6) < 1.7 ? 2.0 : 5.0));
	r = both(r, vec2(max(raise(max(abs(q.x - 104.0 - (q.y - TOP) * 0.5) - 2.6, 0.0), q.z, 0.7, 0.2), max(TOP - 7.5 - q.y, q.y - TOP)), 5.0));
	for (int i = 0; i < 2; i++) {
		float z = 13.0 - 6.0 * float(i);
		float len = 9.0 - 2.5 * float(i);
		r = both(r, vec2(limb(q, vec3(196.0, TOP - 1.4, z), vec3(196.0 + len, TOP - 1.4, z), 0.7, 1.9), 5.0));
	}
	// 바닥 밑의 전지함과 배장기
	float cell = slab(q, vec3(160.0, -15.5, 4.0), vec3(13.6, 9.4, 21.0), 1.2);
	cell = groove(cell, (fract((q.x - 160.0) / 9.0) - 0.5) * 9.0, 0.8, 1.0);
	r = both(r, vec2(cell, 10.0));
	r = both(r, vec2(slab(vec3(abs(q.x - 160.0), q.y, q.z), vec3(9.0, -15.0, 25.4), vec3(1.6, 2.6, 0.9), 0.4), 5.0));
	vec2 v = vec2(q.x - 0.24 * (q.y + 26.0), q.z);
	float plow = dot(v - vec2(236.0, 27.0), normalize(vec2(0.62, 0.78)));
	plow = max(max(plow, -plow - 2.6), max(max(q.y + 2.6, -27.5 - q.y), max(232.0 - q.x, q.x - 262.5)));
	r = both(r, vec2(plow, 11.0));
	float web = (fract(v.x / 6.4) - 0.5) * 6.4;
	r = both(r, vec2(max(max(abs(web) - 0.7, abs(dot(v - vec2(236.0, 27.0), normalize(vec2(0.62, 0.78))) - 0.6) - 0.9), max(max(q.y + 3.6, -26.0 - q.y), max(234.0 - q.x, q.x - 260.0))), 11.0));
	r = both(r, vec2(slab(q, vec3(236.0, -24.5, FACE - 3.0), vec3(5.0, 3.6, 3.4), 0.6), 5.0));
	return r;
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, FACE);
	glow = 0.0;
	if (id < 1.5) {
		float brow = smoothstep(218.3, 218.7, rake(q.xy));
		livery(q, mix(SLATE, MASK, brow), 0.50, 0.55, worn, pit, col, shine);
		// 환기창 위로 뿜어낸 그을음
		float sooty = smoothstep(26.0, 4.0, length((q.xy - vec2(126.0, -70.0)) / vec2(1.0, 1.5))) * smoothstep(0.30, 0.70, cloudy(q * vec3(0.12, 0.05, 0.1) + 9.0));
		col = mix(col, col * 0.45, sooty * 0.55);
		col = mix(col, vec3(0.42, 0.42, 0.43), smoothstep(0.6, 0.95, -n.y) * 0.35 * (1.0 - brow));
		grimy(q, -64.0, col, shine);
	}
	else if (id < 2.5) { glass(vec3(0.030, 0.038, 0.052), col, shine); }
	else if (id < 3.5) rubber(q, vec3(0.085, 0.083, 0.088), worn, pit, col, shine);
	else if (id < 4.5) { col = vec3(0.115, 0.118, 0.130); shine = 0.40; }
	else if (id < 5.5) { steel(q * 0.6, STEEL * 0.86, worn, pit, col, shine); }
	else if (id < 6.5) { col = q.x < 200.0 ? mix(MARKER, vec3(1.0, 0.78, 0.46), smoothstep(2.4, 0.3, abs(q.y + 52.0))) : LAMP; shine = 0.95; glow = 1.0; }
	else if (id < 7.5) {
		// 주의 줄무늬. 부딪히는 자리라 칠이 벗겨졌다.
		float k = (q.x + 0.85 * q.y) / 17.0;
		float on = smoothstep(0.47, 0.53, abs(fract(k) - 0.5) * 2.0);
		livery(q, mix(vec3(0.105, 0.105, 0.115), AMBER, on), 0.42, 0.7, worn, pit, col, shine);
		grimy(q, -44.0, col, shine);
	}
	else if (id < 9.5) {
		vec2 g = q.xy - vec2(178.5, -92.0);
		float in_ = max(abs(g.x) * 0.866 + g.y * 0.5, -g.y) - 2.7;
		float bolt_ = min(line2(g, vec2(0.7, -2.8), vec2(-0.6, 0.0)), min(line2(g, vec2(-0.6, 0.0), vec2(0.7, 0.0)), line2(g, vec2(0.7, 0.0), vec2(-0.4, 2.0))));
		col = mix(vec3(0.10), vec3(0.95, 0.72, 0.14), smoothstep(0.25, -0.25, in_));
		col = mix(col, vec3(0.08), smoothstep(0.55, 0.25, bolt_));
		shine = 0.45;
	}
	else if (id < 10.5) { livery(q + 40.0, q.y < -100.0 ? SLATE * 0.80 : FRAME * 1.35, 0.36, 0.7, worn, pit, col, shine); if (q.y > -100.0) grimy(q, -34.0, col, shine); }
	else { painted(q * 0.35, vec3(0.360, 0.375, 0.405), 0.46, 0.15, worn, pit, col, shine); grimy(q, -20.0, col, shine); }          // 배장기
}
#endif

// ── 대차. 바퀴 두 쌍을 주물 틀이 물고, 가운데 용수철 셋이 차체를 받친다 ──
#ifdef TRAIN_BOGIE
float wheel_(vec3 q, vec3 c, float back) {
	vec3 w = q - c;
	float rim = length(w.xy);
	float d = max(rim - 10.6, abs(w.z) - 2.8) ;
	// 테두리와 바퀴통 사이가 오목하다
	float dish = 1.9 * smoothstep(2.6, 4.6, rim) * smoothstep(9.2, 7.6, rim);
	return max(d, back * w.z - 2.8 + dish);
}

vec2 form(vec3 p) {
	vec3 q = above(p, FACE - 2.0);
	float s = abs(q.x);
	vec2 r = vec2(wheel_(vec3(s, q.y, q.z), vec3(14.0, -10.6, 16.0), 1.0), 1.0);
	r = both(r, vec2(wheel_(vec3(s, q.y, q.z), vec3(14.0, -10.6, -18.0), 1.0), 1.0));
	r = both(r, vec2(drum(vec3(s, q.y, q.z), vec3(14.0, -10.6, -18.0), vec3(14.0, -10.6, 16.0), 2.0, 0.2), 2.0));
	// 옆 틀. 활처럼 휜 윗대와 처진 아랫대 사이에 창이 뚫려 있다.
	vec2 a = vec2(s, q.y);
	float bow = max(side_of(a, vec2(8.5, -19.6), vec2(0.44, -0.90)), -19.6 - a.y);
	bow = max(bow, max(a.x - 19.6, side_of(a, vec2(8.5, -4.6), vec2(0.42, 0.91))));
	bow = max(bow, a.y + 4.6);
	float win = box2(a, vec2(0.0, -11.6), vec2(6.2, 4.6), 0.8);
	float hole = box2(a, vec2(10.4, -11.4), vec2(1.5, 2.6), 1.2);
	float side = raise(max(bow, -min(win, hole)), q.z - 22.6, 1.9, 0.7);
	r = both(r, vec2(side, 3.0));
	r = both(r, vec2(max(raise(abs(bow + 1.0) - 0.7, q.z - 24.4, 0.7, 0.3), -min(win, hole)), 3.0));          // 가장자리의 두꺼운 턱
	// 용수철과 그 위에 얹힌 가로보
	for (int i = 0; i < 3; i++) {
		vec3 c = q - vec3(-4.0 + 4.0 * float(i), 0.0, 21.0);
		float u = q.y / 1.9 - atan(c.z, c.x) / PI2;
		float coil = max(length(vec2(length(c.xz) - 1.45, (fract(u) - 0.5) * 1.9)) - 0.55, max(q.y + 6.8, -13.4 - q.y));
		r = both(r, vec2(coil * 0.8, 4.0));
	}
	r = both(r, vec2(slab(q, vec3(0.0, -15.4, 10.0), vec3(5.6, 2.2, 14.8), 0.7), 3.0));
	r = both(r, vec2(slab(q, vec3(0.0, -23.0, 6.0), vec3(8.0, 6.0, 14.0), 1.0), 3.0));
	// 굴대 끝 뚜껑과 볼트 셋
	vec3 c = vec3(s - 14.0, q.y + 10.6, q.z);
	r = both(r, vec2(slab(c, vec3(0.0, 0.0, 22.0), vec3(4.6, 4.4, 3.2), 1.4), 3.0));
	r = both(r, vec2(drum(c, vec3(0.0, 0.0, 20.0), vec3(0.0, 0.0, 26.8), 3.3, 0.7), 4.0));
	for (int i = 0; i < 3; i++) {
		float g = PI2 * float(i) / 3.0 + 0.5;
		r = both(r, vec2(bolt(c, vec3(cos(g) * 1.9, sin(g) * 1.9, 26.8), 0.75), 2.0));
	}
	// 바퀴 바깥에서 무는 제동자와 매단 쇠
	vec2 k = vec2(length(vec2(s - 14.0, q.y + 10.6)), q.z - 16.0);
	float shoe = max(max(abs(k.x - 12.3) - 1.5, abs(k.y) - 2.6), max(abs(q.y + 11.0) - 4.4, 20.0 - s));
	r = both(r, vec2(shoe, 3.0));
	r = both(r, vec2(limb(vec3(s, q.y, q.z), vec3(27.0, -11.0, 17.0), vec3(23.0, -23.0, 17.0), 0.9, 0.9), 2.0));
	return r;
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, FACE - 2.0);
	glow = 0.0;
	float far = smoothstep(4.0, -12.0, q.z);
	if (id < 1.5) {
		cast_iron(q * 0.6, vec3(0.325, 0.275, 0.245), worn * 0.4, pit, col, shine);
		// 레일에 닿는 둘레만 갈려서 번쩍인다
		float rim = length(vec2(abs(q.x) - 14.0, q.y + 10.6));
		float tread = smoothstep(9.0, 9.6, rim);
		col = mix(col, vec3(0.62, 0.63, 0.65), tread * 0.85);
		shine = mix(shine, 0.70, tread);
	}
	else if (id < 2.5) steel(q * 0.6, STEEL * 0.72, worn, pit, col, shine);
	else if (id < 3.5) { cast_iron(q * 0.6, IRON * 1.45, worn, pit, col, shine); col = mix(col, vec3(0.30, 0.21, 0.15), 0.30 * smoothstep(0.35, 0.7, cloudy(q * 0.16 + 8.0))); }
	else steel(q * 0.6, STEEL * 0.95, worn, pit, col, shine);
	col = mix(col, col * 0.30, far);
	shine = mix(shine, 0.2, far);
}
#endif

// ── 차와 차 사이. 맞물린 연결기, 제동 공기 호스, 전선 ──
#ifdef TRAIN_JOINT
vec2 form(vec3 p) {
	vec3 q = above(p, 12.0);
	float s = abs(q.x);
	// 맞물린 두 갈고리. 왼쪽 것이 앞에 온다.
	float d = slab(q, vec3(-11.0, -30.0, 4.0), vec3(8.0, 2.8, 3.6), 0.8);
	d = min(d, slab(q, vec3(11.0, -30.0, 4.0), vec3(8.0, 2.8, 3.6), 0.8));
	d = smin(d, slab(q, vec3(-4.4, -30.0, 6.4), vec3(4.6, 5.4, 4.2), 1.4), 1.0);
	d = min(d, slab(q, vec3(4.6, -30.0, 3.0), vec3(4.4, 4.6, 5.4), 1.4));
	d = max(d, -(max(abs(q.x - 0.4 - 0.10 * (q.y + 30.0)) - 0.35, 5.0 - q.z)));
	vec2 r = vec2(d, 1.0);
	r = both(r, vec2(drum(q, vec3(-2.6, -37.4, 8.4), vec3(-2.6, -23.4, 8.4), 1.35, 0.4), 2.0));
	r = both(r, vec2(slab(q, vec3(-2.6, -37.6, 8.4), vec3(2.2, 1.0, 1.6), 0.5), 2.0));
	// 제동 호스 두 가닥이 가운데에서 물린다
	r = both(r, vec2(bent_tube(vec3(s, q.y, q.z), vec3(16.0, -25.0, 11.0), vec3(8.0, -7.5, 13.5), vec3(1.5, -10.5, 13.5), 1.35), 3.0));
	r = both(r, vec2(slab(q, vec3(0.0, -10.8, 13.5), vec3(3.4, 1.9, 1.9), 0.8), 2.0));
	r = both(r, vec2(drum(vec3(s, q.y, q.z), vec3(15.0, -26.4, 11.0), vec3(13.0, -21.6, 11.6), 1.9, 0.4), 2.0));
	// 앞머리에서 뒤차로 이어지는 전선 둘
	r = both(r, vec2(bent_tube(vec3(s, q.y, q.z), vec3(16.0, -52.0, 8.0), vec3(7.0, -39.0, 9.0), vec3(0.0, -39.5, 9.0), 1.0), 3.0));
	r = both(r, vec2(bent_tube(vec3(s, q.y, q.z), vec3(16.0, -58.0, 5.0), vec3(8.0, -43.0, 6.0), vec3(0.0, -43.5, 6.0), 0.9), 3.0));
	return r;
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 12.0);
	glow = 0.0;
	if (id < 1.5) cast_iron(q * 0.6, IRON * 1.5, worn, pit, col, shine);
	else if (id < 2.5) steel(q * 0.6, STEEL, worn, pit, col, shine);
	else rubber(q, vec3(0.120, 0.118, 0.125), worn, pit, col, shine);
}
#endif

#include "res://tools/bake/machine_half.gdshaderinc"
