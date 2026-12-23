// 격납고의 파수 기계 SENTINEL. 치수와 뼈의 자리는 scripts/gfx/actors/SentinelRig.gd 와 같다(맞는 몸 95 x 68).
//
// 네모난 장갑 두 장이 위아래에서 눈을 물고 있고, 그 사이의 틈으로 속의 열교환기가 보인다. 열이 차면 껍질이 벌어지며 속이 달아오른다.
// 달아오르는 자리(HOT)와 눈과 표시등은 glow 로 적고, 게임에서 빛 채널을 따라 밝아진다(MachinePainter.chan).
// 깨진 정도는 opt.x 가 정한다. 0 멀쩡함, 1 금이 감, 2 오른쪽 볼판이 떨어짐.

const float UNIT = 2.0;

#include "res://tools/bake/machine_parts.gdshaderinc"

const vec3 HULL = vec3(0.262, 0.302, 0.452);
const vec3 HULL_DEEP = vec3(0.176, 0.202, 0.318);
const vec3 BROW = vec3(0.590, 0.630, 0.745);
const vec3 CHEEK = vec3(0.335, 0.382, 0.545);
const vec3 GUARD = vec3(0.350, 0.388, 0.505);       // 고리의 장갑. 맞는 몸보다 어두워야 눈이 몸으로 간다
const vec3 FRAME = vec3(0.205, 0.224, 0.296);
const vec3 STEEL = vec3(0.560, 0.580, 0.640);
const vec3 DARK = vec3(0.070, 0.076, 0.104);
const vec3 CAUTION = vec3(0.640, 0.430, 0.115);
const vec3 HOT = vec3(1.000, 0.235, 0.030);

const float FACE = 26.0;           // 앞판의 깊이

// 큰 기계의 칠. 얼룩과 벗겨진 자리의 크기를 두 배로 벌린다.
void livery(vec3 q, vec3 base, float gloss, float old, float worn, float pit, inout vec3 col, inout float shine) {
	painted(q * 0.5, base, gloss, old, worn, pit, col, shine);
}

// 꺾은선에서 떨어진 정도
float jag(vec2 p, vec2 a, vec2 b, vec2 c, vec2 e) {
	return min(line2(p, a, b), min(line2(p, b, c), line2(p, c, e)));
}

// 달아오른 자리의 색. k 는 1 이 한가운데
vec3 ember(float k) {
	return mix(vec3(0.62, 0.090, 0.012), mix(HOT, vec3(1.0, 0.44, 0.085), smoothstep(0.75, 1.0, k)), smoothstep(0.0, 0.7, k));
}

// ── 위아래 껍질이 함께 쓰는 모양 ──────────────────────────

// 앞에서 본 윤곽. side -1 위, 1 아래
float outline(vec2 a, float side) {
	a.x = abs(a.x);
	if (side < 0.0) {
		float d = side_of(a, vec2(46.4, -5.0), vec2(0.975, -0.220));
		d = smax(d, side_of(a, vec2(39.0, -16.6), vec2(0.720, -0.694)), 0.9);
		d = smax(d, side_of(a, vec2(25.0, -26.8), vec2(0.360, -0.933)), 0.9);
		return smax(d, -29.6 - a.y, 0.9);
	}
	float d = side_of(a, vec2(45.6, 7.0), vec2(0.958, 0.286));
	d = smax(d, side_of(a, vec2(37.4, 21.0), vec2(0.722, 0.692)), 0.9);
	d = smax(d, side_of(a, vec2(22.6, 31.6), vec2(0.360, 0.933)), 0.9);
	return smax(d, a.y - 35.0, 0.9);
}

// 윤곽에서 앞판까지 두 번 꺾여 올라오는 각진 장갑
float slab_hull(vec3 q, float side) {
	float o = outline(q.xy, side);
	float d = smax(o, (o * 1.30 + q.z - 7.0) * 0.610, 0.9);
	d = smax(d, (o * 0.55 + q.z - 17.4) * 0.876, 0.9);
	d = smax(d, q.z - FACE, 0.9);
	return max(d, -17.0 - q.z);
}

// 볼에 덧댄 판. 왼쪽과 오른쪽이 같다.
float cheek(vec2 p) {
	vec2 a = vec2(abs(p.x), p.y);
	float d = side_of(a, vec2(43.0, -5.0), vec2(0.975, -0.220));
	d = smax(d, side_of(a, vec2(36.6, -16.4), vec2(0.720, -0.694)), 1.2);
	d = smax(d, side_of(a, vec2(28.0, -23.4), vec2(0.360, -0.933)), 1.2);
	d = smax(d, side_of(a, vec2(28.6, -16.0), vec2(-0.900, 0.436)), 1.2);
	return smax(d, a.y + 4.4, 1.2);
}

// 눈썹처럼 튀어나온 테
float brow(vec2 p) {
	vec2 a = vec2(abs(p.x), p.y);
	float d = side_of(a, vec2(27.4, -8.0), vec2(0.978, -0.208));
	d = smax(d, side_of(a, vec2(21.4, -17.0), vec2(0.740, -0.673)), 1.0);
	return smax(d, max(-22.6 - a.y, a.y + 2.6), 1.0);
}

// 격납고 번호. 글씨는 형판을 대고 뿌렸다.
float seven(vec2 p) {
	return min(line2(p, vec2(-40.0, -13.0), vec2(-34.6, -13.0)), line2(p, vec2(-34.6, -13.0), vec2(-37.8, -6.6)));
}

float crack_top(vec2 p) {
	float d = jag(p, vec2(18.4, -36.0), vec2(15.2, -26.8), vec2(19.6, -23.4), vec2(16.2, -17.6)) - 0.72;
	if (opt.x > 1.5) d = min(d, jag(p, vec2(-13.0, -36.0), vec2(-16.0, -27.6), vec2(-12.4, -24.0), vec2(-14.6, -20.6)) - 0.62);
	return d;
}

float crack_low(vec2 p) {
	float d = jag(p, vec2(-39.0, 24.0), vec2(-29.0, 15.4), vec2(-25.4, 17.4), vec2(-20.8, 9.6)) - 0.66;
	if (opt.x > 1.5) d = min(d, jag(p, vec2(16.0, 36.0), vec2(20.0, 27.4), vec2(16.6, 24.6), vec2(19.4, 18.0)) - 0.62);
	return d;
}

// 맞아서 팬 자리들. 깊이를 돌려준다.
float dents(vec2 p) {
	if (opt.x < 0.5) return 0.0;
	vec2 a = (p - vec2(8.0, -26.0)) / 5.0;
	vec2 b = (p - vec2(-30.0, -17.0)) / 4.0;
	vec2 c = (p - vec2(33.0, 14.0)) / 5.0;
	float d = 1.5 * exp(-dot(a, a)) + 1.2 * exp(-dot(b, b)) + 1.6 * exp(-dot(c, c));
	if (opt.x > 1.5) {
		vec2 e = (p - vec2(-8.0, 28.0)) / 5.0;
		vec2 f = (p - vec2(-40.0, 8.0)) / 4.0;
		d += 1.6 * exp(-dot(e, e)) + 1.3 * exp(-dot(f, f));
	}
	return d;
}

// 그을음. 터진 자리에서 번져 나간다.
void sooty(vec2 p, inout vec3 col, inout float shine) {
	if (opt.x < 0.5) return;
	float n = 0.62 + 0.76 * cloudy(vec3(p * 0.16, 4.0));
	float k = exp(-pow(length(p - vec2(16.0, -24.0)) / 13.0 / n, 2.0)) + 0.9 * exp(-pow(length(p - vec2(-28.0, 17.0)) / 11.0 / n, 2.0));
	if (opt.x > 1.5) k += 1.2 * exp(-pow(length(p - vec2(35.0, -13.0)) / 17.0 / n, 2.0)) + exp(-pow(length(p - vec2(18.0, 26.0)) / 12.0 / n, 2.0));
	k = clamp(k, 0.0, 1.0);
	col = mix(col, col * vec3(0.42, 0.38, 0.38) + vec3(0.016, 0.012, 0.010), k * 0.62);
	shine = mix(shine, 0.26, k * 0.6);
}

// ── 위 껍질 ──
#ifdef SENTINEL_TOP
float bare_top(vec3 q) {
	float d = slab_hull(q, -1.0) + dents(q.xy);
	d = smax(d, q.y + 1.4, 1.0);
	return max(d, 19.8 - length(q.xy));                         // 눈구멍
}

vec2 form(vec3 p) {
	vec3 q = above(p, FACE);
	float s = abs(q.x);
	float d = bare_top(q);
	if (d > 9.0) return vec2(d - 6.0, 1.0);
	float ck = cheek(q.xy);
	bool torn = opt.x > 1.5 && q.x > 0.0;
	float front = step(-4.0, q.z);
	float id = 1.0;
	if (torn) {
		// 볼판이 뜯겨 나간 자리. 끝이 들쭉날쭉하고 속의 배선이 드러난다.
		float rip = ck + 1.6 * (cloudy(vec3(q.xy * 0.42, 9.0)) - 0.5) * 2.0;
		float hollow = max(rip, -d - 7.0);
		if (hollow < 0.6) id = 3.0;
		d = max(d, -hollow * front - (1.0 - front) * 100.0);
	} else if (ck < 0.8) {
		d -= 1.5 * smoothstep(0.7, -0.3, ck) * front;
		if (ck < 0.25) id = 5.0;
	}
	// 윗면의 정비 덮개와 이마를 가로지르는 이음매
	float lidline = box2(vec2(s, q.y), vec2(0.0, -28.0), vec2(12.6, 3.4), 1.0);
	d = groove(d, lidline, 0.55, 0.9 * front);
	d = groove(d, line2(vec2(s, q.y), vec2(28.6, -23.6), vec2(24.6, -13.0)), 0.55, 0.8 * front * step(0.6, ck));
	// 금
	if (opt.x > 0.5) d = max(d, -max(crack_top(q.xy), -d - 3.6));
	vec2 r = vec2(d, id);
	// 눈썹 테. 두꺼운 판을 볼트로 조였다.
	float bw = max(brow(q.xy), 19.8 - length(q.xy));
	float plate_ = smax(raise(bw, q.z - 14.0, 16.4, 1.5), (brow(q.xy) + (q.z - 28.4)) * 0.707, 0.8);
	plate_ = groove(plate_, brow(q.xy) + 4.6, 0.45, 0.7);
	if (opt.x > 0.5) plate_ = max(plate_, -max(crack_top(q.xy), -plate_ - 3.0));
	r = both(r, vec2(plate_, 2.0));
	r = both(r, vec2(bolt(vec3(s, q.y, q.z), vec3(24.2, -5.6, 29.6), 1.35), 4.0));
	r = both(r, vec2(bolt(vec3(s, q.y, q.z), vec3(15.0, -19.0, 29.2), 1.25), 4.0));
	// 볼판의 볼트
	if (!torn) {
		r = both(r, vec2(bolt(vec3(s, q.y, q.z), vec3(40.4, -7.2, 11.4), 1.15), 4.0));
		r = both(r, vec2(bolt(vec3(s, q.y, q.z), vec3(32.2, -7.2, 20.4), 1.15), 4.0));
		r = both(r, vec2(bolt(vec3(s, q.y, q.z), vec3(31.4, -19.6, 14.0), 1.15), 4.0));
	} else {
		// 드러난 배선과 끊어진 구리선
		r = both(r, vec2(bent_tube(q, vec3(29.0, -7.0, 12.0), vec3(34.0, -19.0, 9.0), vec3(42.0, -9.0, 4.0), 1.15), 7.0));
		r = both(r, vec2(bent_tube(q, vec3(30.0, -15.0, 11.0), vec3(37.0, -6.0, 12.0), vec3(38.0, -17.0, 5.0), 0.9), 7.0));
		r = both(r, vec2(bent_tube(q, vec3(33.0, -5.0, 11.0), vec3(35.0, -13.0, 13.0), vec3(31.4, -18.4, 11.0), 0.85), 6.0));
		r = both(r, vec2(bent_tube(q, vec3(35.2, -11.4, 11.4), vec3(39.0, -11.0, 11.0), vec3(40.6, -7.0, 8.0), 0.7), 6.0));
	}
	// 천장 크레인이 거는 고리
	vec3 k = vec3(s - 20.0, q.y + 30.6, q.z - 2.0);
	r = both(r, vec2(max(length(vec2(length(k.xy) - 2.6, k.z)) - 0.85, k.y - 1.0), 4.0));
	return r;
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, FACE);
	glow = 0.0;
	if (id < 1.5 || (id > 4.5 && id < 5.5)) {
		livery(q, id < 1.5 ? HULL : CHEEK, 0.50, 0.40, worn, pit, col, shine);
		if (id > 4.5) {
			float ink = smoothstep(1.35, 0.95, seven(q.xy)) * smoothstep(0.30, 0.55, cloudy(q * 0.45 + 60.0) + 0.16);
			col = mix(col, vec3(0.055, 0.062, 0.100), ink * 0.92);
		}
		col = mix(col, vec3(0.42, 0.43, 0.46), smoothstep(0.70, 0.98, -n.y) * 0.22);                   // 윗면에 앉은 먼지
		sooty(q.xy, col, shine);
	}
	else if (id < 2.5) { livery(q + 20.0, BROW, 0.52, 0.45, worn, pit, col, shine); sooty(q.xy, col, shine); }
	else if (id < 3.5) { col = DARK * (0.7 + 0.6 * cloudy(q * 0.4)); shine = 0.25; }
	else if (id < 4.5) steel(q * 0.6, STEEL * 0.92, worn, pit, col, shine);
	else if (id < 6.5) { col = ember(smoothstep(0.2, 0.9, n.z)); shine = 0.95; glow = 1.0; }
	else rubber(q * 0.6, vec3(0.085, 0.088, 0.105), worn, pit, col, shine);
	// 금 속에서 새어 나오는 열
	if (opt.x > 0.5 && id < 2.5 && crack_top(q.xy) < 0.1) {
		float deep = -(id < 1.5 ? bare_top(q) : raise(max(brow(q.xy), 19.8 - length(q.xy)), q.z - 14.0, 16.4, 1.5));
		if (deep > 1.0) { col = ember(smoothstep(0.9, 3.0, deep)); shine = 0.95; glow = 1.0; }
	}
}
#endif

// ── 아래 껍질 ──
#ifdef SENTINEL_LOW
// 벽의 두께를 재는 겉면
float skin_low(vec3 q) {
	return slab_hull(q, 1.0) + dents(q.xy);
}

// 속이 빈 그릇이다. 통으로 채우면 위에서 본 윗면이 껍질 사이의 틈을 가려 열이 찬 것이 보이지 않는다.
float bare_low(vec3 q) {
	float d = skin_low(q);
	d = max(max(d, -6.4 - d), 2.0 - q.z);
	d = smax(d, 1.4 - q.y, 0.7);
	return max(d, 19.8 - length(q.xy));
}

// 옆구리 방열 틈 셋. 아래로 갈수록 가운데로 기운다.
float vents(vec2 p) {
	float s = abs(p.x);
	float d = 1e3;
	for (int i = 0; i < 3; i++) {
		float x = 27.6 + 5.2 * float(i);
		d = min(d, line2(vec2(s, p.y), vec2(x, 9.4), vec2(x - 3.0, 19.4 - 2.4 * float(i))) - 1.55);
	}
	return d;
}

vec2 form(vec3 p) {
	vec3 q = above(p, FACE);
	float s = abs(q.x);
	float d = bare_low(q);
	// 떠 있게 하는 분사구 둘. 껍질 밑에 거꾸로 달린 나팔이다.
	vec3 c = vec3(s - 25.0, q.y, q.z - 3.0);
	float rim = length(c.xz);
	float bell = max(rim - mix(4.6, 6.6, smoothstep(26.0, 36.5, c.y)), max(24.0 - c.y, c.y - 36.5));
	bell = max(bell, -max(rim - 5.0, 30.0 - c.y));
	vec2 r = vec2(bell * 0.92, 3.0);
	r = both(r, vec2(length(vec2(rim - 6.4, c.y - 36.0)) - 0.75, 4.0));
	if (d > 9.0) return both(r, vec2(d - 6.0, 1.0));
	float v = vents(q.xy);
	float skin = skin_low(q);
	d = max(d, -max(v, -skin - 4.4));
	d -= 0.7 * smoothstep(1.4, 0.7, v) * smoothstep(0.0, 0.5, v);                          // 틈 둘레의 턱
	// 폭탄이 나오는 문. 두 짝이 아래로 열린다.
	float door = box2(vec2(s, q.y), vec2(0.0, 30.0), vec2(10.6, 5.6), 1.0);
	d = groove(d, door, 0.6, 1.0);
	d = groove(d, q.x + (door > 0.0 ? 99.0 : 0.0), 0.5, 1.0);
	d = groove(d, line2(vec2(s, q.y), vec2(20.0, 24.0), vec2(24.4, 33.0)), 0.55, 0.8);
	if (opt.x > 0.5) d = max(d, -max(crack_low(q.xy), -skin - 3.4));
	r = both(r, vec2(d, 1.0));
	// 눈 둘레의 아래 테
	float g = length(q.xy);
	float ring = max(raise(max(g - 24.6, 19.8 - g), q.z - 14.0, 15.0, 1.4), 1.4 - q.y);
	ring = groove(ring, abs(atan(q.x, q.y)) - 0.62, 0.030, 0.8);
	r = both(r, vec2(ring, 2.0));
	r = both(r, vec2(bolt(vec3(s, q.y, q.z), vec3(18.6, 12.2, 28.4), 1.2), 4.0));
	r = both(r, vec2(bolt(vec3(s, q.y, q.z), vec3(5.0, 21.7, 28.4), 1.2), 4.0));
	r = both(r, vec2(bolt(vec3(s, q.y, q.z), vec3(41.0, 6.0, 9.6), 1.15), 4.0));
	return r;
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, FACE);
	glow = 0.0;
	if (id < 1.5) {
		livery(q + 40.0, HULL_DEEP, 0.48, 0.45, worn, pit, col, shine);
		// 폭탄 문의 주의 줄
		float door = box2(vec2(abs(q.x), q.y), vec2(0.0, 30.0), vec2(9.4, 1.5), 0.3);
		if (door + 0.0 < 0.0 && abs(q.x) > 1.2) {
			float bar = smoothstep(-0.12, 0.12, abs(fract((q.x + q.y) / 4.4) - 0.5) - 0.25);
			vec3 tape = mix(vec3(0.050, 0.048, 0.056), CAUTION * 0.80, bar);
			col = mix(tape, col, smoothstep(0.55, 0.85, worn + 0.6 * cloudy(q * 0.5)));
		}
		sooty(q.xy, col, shine);
		float raw = -skin_low(q);
		if (vents(q.xy) < 0.2 && raw > 2.6) { col = ember(0.95 * smoothstep(2.4, 4.6, raw) * smoothstep(0.2, -1.4, vents(q.xy))); shine = 0.95; glow = 1.0; }
		if (opt.x > 0.5 && crack_low(q.xy) < 0.1 && raw > 1.0) { col = ember(smoothstep(0.9, 3.0, raw)); shine = 0.95; glow = 1.0; }
	}
	else if (id < 2.5) { livery(q + 20.0, FRAME * 1.25, 0.50, 0.4, worn, pit, col, shine); sooty(q.xy, col, shine); }
	else if (id < 3.5) {
		steel(q * 0.5, FRAME * 1.1, worn, pit, col, shine);
		col = mix(col, vec3(0.20, 0.17, 0.20), smoothstep(30.0, 36.0, q.y) * 0.5);                    // 열에 그을린 끝
	}
	else steel(q * 0.6, STEEL * 0.80, worn, pit, col, shine);
}
#endif

// ── 껍질 속. 양옆 틈으로 열교환기의 날개와 달아오르는 관이 보인다. 가운데는 눈이 들어앉는 우물이다 ──
#ifdef SENTINEL_CORE
vec2 form(vec3 q) {
	float s = abs(q.x);
	float d = slab(q, vec3(0.0, 0.0, -9.0), vec3(43.0, 21.0, 6.0), 2.0);
	vec2 r = vec2(max(d, -max(length(q.xy) - 20.6, -9.0 - q.z)), 1.0);
	float in_ = max(max(21.4 - s, s - 43.6), abs(q.y) - 9.6);
	// 얇은 날개들
	float u = (fract(q.x / 3.1) - 0.5) * 3.1;
	r = both(r, vec2(max(max(abs(u) - 0.55, in_), abs(q.z + 1.0) - 6.2), 2.0));
	// 관 셋
	float row = clamp(floor(q.y / 4.8 + 0.5), -1.0, 1.0) * 4.8;
	r = both(r, vec2(max(length(vec2(q.y - row, q.z - 4.6)) - 2.05, max(20.6 - s, s - 44.4)), 3.0));
	// 우물 벽의 턱
	float g = length(q.xy);
	r = both(r, vec2(length(vec2(g - 19.6, q.z + 1.0)) - 1.6, 4.0));
	r = both(r, vec2(length(vec2(g - 17.2, q.z + 6.0)) - 1.4, 1.0));
	// 껍질을 여닫는 유압대
	r = both(r, vec2(drum(vec3(s, q.yz), vec3(31.0, -20.0, -1.0), vec3(31.0, 20.0, -1.0), 2.2, 0.4), 4.0));
	return r;
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) { col = DARK * (0.8 + 0.5 * cloudy(q * 0.4)); shine = 0.30; }
	else if (id < 2.5) {
		steel(q * 0.6, vec3(0.260, 0.205, 0.180), worn * 0.6, pit, col, shine);
		float near = exp(-pow(abs(fract(q.y / 4.8 + 0.5) - 0.5) * 4.8 / 1.9, 2.0));
		col = mix(col, vec3(0.55, 0.14, 0.03), near * 0.6);
	}
	else if (id < 3.5) { col = ember(smoothstep(0.1, 0.95, n.z)); shine = 0.95; glow = 1.0; }
	else steel(q * 0.6, STEEL * 0.55, worn, pit, col, shine);
}
#endif

// ── 눈을 조이는 테. 천천히 돈다 ──
#ifdef SENTINEL_IRIS
vec2 form(vec3 q) {
	float g = length(q.xy);
	float a = atan(q.y, q.x) / PI2 * 8.0;
	float u = (fract(a) - 0.5) / 8.0 * PI2 * g;
	float d = smax(max(g - 14.8, 11.2 - g), abs(q.z) - 2.6, 0.8);
	d = max(d, -max(max(abs(u) - 0.9, 12.8 - g), 0.4 - q.z));                       // 물림 홈 여덟
	vec2 r = vec2(d, 1.0);
	// 눈동자를 조이는 얇은 날들
	float swirl = fract(a * 1.0 + (g - 9.0) * 0.10);
	r = both(r, vec2(max(max(g - 12.0, 8.6 - g), abs(q.z + 1.4 - 1.5 * swirl) - 0.35) * 0.8, 2.0));
	float v = (fract(a + 0.5) - 0.5) / 8.0 * PI2 * g;
	r = both(r, vec2(length(vec3(v, g - 13.0, q.z - 2.4)) - 0.75, 3.0));
	return r;
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) steel(q * 0.6, FRAME * 1.15, worn, pit, col, shine);
	else if (id < 2.5) steel(q * 0.6, FRAME * 0.80, worn, pit, col, shine);
	else steel(q * 0.6, STEEL * 0.70, worn, pit, col, shine);
}
#endif

// ── 눈알. opt.x 0 흰 눈, 1 호박색 눈, 2 붉은 눈 ──
#ifdef SENTINEL_EYE
vec2 form(vec3 q) {
	float g = length(q.xy);
	float d = max(length(q - vec3(0.0, 0.0, -14.0)) - 19.0, max(g - 9.8, -2.0 - q.z));
	vec2 r = vec2(d, 1.0);
	return both(r, vec2(length(vec2(g - 9.8, q.z - 2.0)) - 0.9, 2.0));
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id > 1.5) { steel(q, FRAME * 1.1, worn * 0.5, pit, col, shine); return; }
	float g = length(q.xy);
	vec3 tint = opt.x < 0.5 ? vec3(0.660, 0.800, 1.000) : (opt.x < 1.5 ? vec3(1.000, 0.560, 0.110) : vec3(1.000, 0.150, 0.090));
	vec3 heart = opt.x < 0.5 ? vec3(0.960, 0.985, 1.000) : (opt.x < 1.5 ? vec3(1.000, 0.840, 0.450) : vec3(1.000, 0.520, 0.400));
	shine = 0.97;
	// 가운데가 어둡고 그 둘레가 가장 밝은 고리 눈. 바깥으로 갈수록 제 색이 짙어진다.
	float ring = smoothstep(3.3, 4.2, g) * smoothstep(9.4, 8.6, g);
	float streak = 0.90 + 0.10 * sin(atan(q.y, q.x) * 24.0);
	col = mix(tint, heart, smoothstep(8.4, 4.4, g) * 0.85) * mix(1.0, streak, smoothstep(5.0, 8.0, g));
	float spark = smoothstep(1.8, 1.2, length(q.xy - vec2(-2.9, -3.3)));
	col = mix(mix(vec3(0.030, 0.034, 0.055), col, ring), vec3(1.0), spark);
	glow = max(ring, spark);
}
#endif

// ── 눈꺼풀. opt.x -1 위, 1 아래. 맞물리는 선이 가운데가 처진 V 자라 반쯤 감기면 노려보는 눈이 된다 ──
#ifdef SENTINEL_LID
float edge_line(vec2 p) {
	return (p.y - 3.4 + 0.47 * abs(p.x)) * 0.905;           // 음수면 위 꺼풀의 자리
}

vec2 form(vec3 q) {
	float g = length(q.xy);
	float e = edge_line(q.xy) * -opt.x;
	float far = length(q - vec3(0.0, 0.0, -14.0));
	float d = smax(max(far - 30.0, 26.6 - far), max(g - 20.4, e + 0.25), 0.7);
	d = groove(d, e + 6.6, 0.5, 0.7);
	vec2 r = vec2(d, 1.0);
	// 맞물리는 끝을 두른 두꺼운 턱
	r = both(r, vec2(smax(max(far - 31.6, 27.0 - far), max(g - 20.0, max(e + 0.20, -3.0 - e)), 0.8), 2.0));
	r = both(r, vec2(length(vec3(abs(q.x) - 9.6, q.y + (opt.x < 0.0 ? 8.6 : -6.2), far - 30.0)) - 1.0, 3.0));
	return r;
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) livery(q + 11.0, FRAME * (opt.x < 0.0 ? 1.30 : 1.12), 0.48, 0.4, worn, pit, col, shine);
	else if (id < 2.5) steel(q * 0.6, opt.x < 0.0 ? STEEL * 0.95 : STEEL * 0.62, worn, pit, col, shine);
	else steel(q * 0.6, STEEL * 0.70, worn, pit, col, shine);
}
#endif

// ── 옆구리의 발사관 묶음. opt.x -1 왼쪽, 1 오른쪽. 원점은 껍질의 옆 끝 ──
#ifdef SENTINEL_POD
vec2 form(vec3 p) {
	vec3 q = above(p, 9.0);
	q.x *= opt.x;
	float d = slab(q, vec3(-1.0, 0.0, 0.0), vec3(9.4, 10.0, 9.0), 1.0);
	d = smax(d, side_of(vec2(q.x, abs(q.y)), vec2(7.0, 8.6), vec2(0.70, 0.71)), 0.8);
	d = smax(d, side_of(vec2(q.x, q.z), vec2(6.0, 8.6), vec2(0.62, 0.78)), 0.8);
	d = groove(d, q.x + 3.4, 0.5, 0.7);
	vec2 r = vec2(d, 1.0);
	for (int i = 0; i < 3; i++) {
		vec3 c = q - vec3(3.6, -5.6 + 5.6 * float(i), 0.0);
		float g = length(c.xy);
		r.x = max(r.x, -max(g - 1.95, 2.0 - c.z));
		r = both(r, vec2(max(max(g - 2.6, 1.95 - g), abs(c.z - 8.4) - 1.6), 2.0));
		r = both(r, vec2(egg(c, vec3(0.0, 0.0, 2.4), vec3(1.6, 1.6, 3.2)), 3.0));                    // 속에 든 미사일의 코
	}
	r = both(r, vec2(bolt(vec3(q.x, abs(q.y), q.z), vec3(-6.4, 6.4, 9.0), 1.1), 4.0));
	r = both(r, vec2(drum(q, vec3(-14.0, 0.0, -2.0), vec3(-9.0, 0.0, -2.0), 4.0, 0.6), 2.0));
	return r;
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 9.0);
	glow = 0.0;
	if (id < 1.5) livery(q + 33.0, FRAME * 1.35, 0.48, 0.5, worn, pit, col, shine);
	else if (id < 2.5) steel(q * 0.6, STEEL * 0.62, worn, pit, col, shine);
	else if (id < 3.5) { col = vec3(0.420, 0.170, 0.110); shine = 0.45; }
	else steel(q * 0.6, STEEL * 0.80, worn, pit, col, shine);
}
#endif

// ── 등 위의 방열판. 열이 차면 솟아오른다. opt.x 2 는 휘고 부러진 것 ──
#ifdef SENTINEL_CREST
vec2 form(vec3 p) {
	vec3 q = above(p, 6.0);
	vec2 r = vec2(slab(q, vec3(0.0, -28.6, 0.0), vec3(15.6, 4.0, 7.0), 0.8), 2.0);
	for (int i = 0; i < 5; i++) {
		float k = float(i) - 2.0;
		float h = 44.0 - abs(k) * 1.7;
		vec3 c = q;
		if (opt.x > 1.5 && i == 3) h = 38.4;
		if (opt.x > 1.5 && i == 4) c.x -= 0.22 * max(-33.0 - q.y, 0.0);
		float fin = slab(c, vec3(6.4 * k, -(h + 24.0) * 0.5, 0.0), vec3(1.7, (h - 24.0) * 0.5, 6.0), 0.6);
		r = both(r, vec2(fin, 1.0));
	}
	r = both(r, vec2(max(length(q.yz - vec2(-34.6, 0.0)) - 1.7, abs(q.x) - 14.6), 3.0));
	r = both(r, vec2(max(length(q.yz - vec2(-38.6, 0.0)) - 1.7, abs(q.x) - 14.6), 3.0));
	return r;
}

void coat(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = above(p, 6.0);
	glow = 0.0;
	if (id < 1.5) {
		livery(q + 3.0, FRAME * 1.45, 0.46, 0.4, worn, pit, col, shine);
		col = mix(col, vec3(0.30, 0.20, 0.22), smoothstep(-39.0, -34.0, q.y) * 0.5);              // 뿌리는 열에 변색됐다
	}
	else if (id < 2.5) livery(q + 3.0, FRAME, 0.46, 0.4, worn, pit, col, shine);
	else { col = ember(smoothstep(0.1, 0.9, n.z)); shine = 0.95; glow = 1.0; }
}
#endif

// ── 고리를 미는 유압 통. 위(-y)로 뻗는다 ──
#ifdef SENTINEL_SLEEVE
vec2 form(vec3 q) {
	vec2 r = vec2(drum(q, vec3(0.0, -22.0, 0.0), vec3(0.0, -45.0, 0.0), 3.7, 0.5), 1.0);
	r.x = groove(r.x, (fract((q.y + 30.0) / 5.0) - 0.5) * 5.0, 0.5, 0.5 * step(-38.0, q.y));
	r = both(r, vec2(drum(q, vec3(0.0, -43.2, 0.0), vec3(0.0, -46.8, 0.0), 4.6, 0.6), 2.0));
	r = both(r, vec2(bent_tube(q, vec3(3.6, -42.0, 1.4), vec3(7.4, -34.0, 2.0), vec3(3.4, -24.0, 1.4), 0.8), 3.0));
	return r;
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	glow = 0.0;
	if (id < 1.5) livery(q, FRAME * 1.05, 0.48, 0.5, worn, pit, col, shine);
	else if (id < 2.5) steel(q * 0.6, STEEL * 0.62, worn, pit, col, shine);
	else rubber(q * 0.6, vec3(0.080, 0.082, 0.095), worn, pit, col, shine);
}
#endif

// ── 고리 한 조각. 격납 요람의 테에서 떼어 온 형강에 장갑판 두 장을 둘렀고, 안쪽 이로 물려 돈다. 가운데가 위(-y)를 본다.
//    opt.x 0 멀쩡함, 1 금이 감, 2 오른쪽 반이 부서짐 ──
#ifdef SENTINEL_SEG
float scar(vec2 a) {              // (각도, 반지름)
	vec2 k = vec2(a.x * 58.0, a.y);
	return jag(k, vec2(-23.0, 67.0), vec2(-19.8, 61.4), vec2(-22.2, 58.6), vec2(-18.0, 54.0)) - 0.62;
}

vec2 form(vec3 q) {
	float g = length(q.xy);
	float a = atan(q.x, -q.y);
	if (abs(g - 58.0) > 18.0 && abs(q.x) > 6.0) return vec2(min(abs(g - 58.0) - 12.0, abs(q.x) - 3.0), 1.0);
	float s = abs(a);
	bool gone = opt.x > 1.5;
	// 물려 도는 이가 난 형강
	float tooth = abs(fract(a * 58.0 / 5.4) - 0.5) * 5.4;
	float inner = 51.4 + 1.5 * smoothstep(1.0, 1.8, tooth);
	float end = (s - 0.715) * 56.0;
	if (gone) end = max(end, (a - 0.10) * 56.0 + 2.6 * (cloudy(vec3(g * 0.5, 2.0, q.z * 0.3)) - 0.5) * 2.0);
	float beam = smax(max(inner - g, g - 61.0), max(abs(q.z) - 4.6, end), 0.7);
	beam = max(beam, -max(max(abs(g - 56.4) - 1.0, abs(s - 0.36) * 56.0 - 12.0), 2.6 - abs(q.z)));
	vec2 r = vec2(beam, 1.0);
	// 바깥을 두른 장갑판 두 장
	float cap = max((0.068 - s) * 60.0, (s - 0.652) * 60.0);
	if (gone) cap = max(cap, a * 60.0);
	float guard = smax(max(55.6 - g, g - 65.4), max(cap, abs(q.z) - 7.8), 0.8);
	guard = smax(guard, (g - 65.4 + abs(q.z) - 5.2) * 0.707, 0.8);
	guard = smax(guard, (55.6 - g + abs(q.z) - 6.4) * 0.707, 0.8);
	guard = groove(guard, (s - 0.365) * 60.0, 0.5, 0.8);
	if (opt.x > 0.5) {
		guard = max(guard, -max(scar(vec2(a, g)), -guard - 2.6));
		vec2 h = vec2((a - (gone ? -0.20 : 0.46)) * 60.0, g - 62.0) / 4.0;
		guard += 1.5 * exp(-dot(h, h));
	}
	r = both(r, vec2(guard, 2.0));
	for (int i = 0; i < 2; i++) {
		float at = i == 0 ? 0.165 : 0.565;
		vec2 c = vec2(sin(at), -cos(at)) * 60.6;
		if (!gone || a < 0.0) r = both(r, vec2(bolt(vec3(abs(q.x), q.y, q.z), vec3(c, 7.7), 1.15), 3.0));
	}
	// 가운데를 조이는 노란 물림쇠
	float clamp_ = smax(max(55.2 - g, g - 65.8), max((s - 0.046) * 60.0, abs(q.z) - 8.8), 0.7);
	r = both(r, vec2(clamp_, 4.0));
	r = both(r, vec2(bolt(q, vec3(0.0, -60.4, 8.7), 1.25), 3.0));
	// 유압 통에서 나온 봉
	r = both(r, vec2(drum(q, vec3(0.0, -28.0, 0.0), vec3(0.0, -53.0, 0.0), 1.85, 0.2), 3.0));
	r = both(r, vec2(slab(q, vec3(0.0, -52.0, 0.0), vec3(3.4, 2.6, 3.4), 0.6), 3.0));
	// 양 끝 표시등의 받침
	vec2 l = vec2(sin(0.690), -cos(0.690)) * 56.2;
	if (!gone || a < 0.0) r = both(r, vec2(raise(length(vec2(abs(q.x), q.y) - l) - 2.7, q.z - 2.6, 3.0, 0.5), 3.0));
	if (gone) {
		// 찢긴 끝에서 삐져나온 철근
		r = both(r, vec2(limb(q, vec3(4.0, -57.6, 1.5), vec3(11.0, -58.6, 2.6), 0.95, 0.75), 3.0));
		r = both(r, vec2(limb(q, vec3(4.0, -54.4, -1.5), vec3(9.0, -52.2, 1.0), 0.95, 0.75), 3.0));
	}
	return r;
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	float g = length(q.xy);
	float a = atan(q.x, -q.y);
	glow = 0.0;
	if (id < 1.5) livery(q, FRAME * 0.84, 0.40, 0.12, worn * 0.4, pit, col, shine);
	else if (id < 2.5) livery(q + 14.0, GUARD, 0.46, 0.40, worn, pit, col, shine);
	else if (id < 3.5) steel(q * 0.6, STEEL * 0.56, worn, pit, col, shine);
	else {
		livery(q, CAUTION, 0.40, 0.9, worn, pit, col, shine);
		float bar = abs(a * 60.0 - (g - 60.4) * 0.42) - 0.95;
		col = mix(col, vec3(0.045, 0.045, 0.055), smoothstep(0.25, -0.25, bar) * 0.92);
	}
	if (opt.x > 0.5) {
		vec2 c = opt.x > 1.5 ? vec2(0.10, 58.0) : vec2(-0.36, 60.0);
		float k = exp(-pow(length(vec2((a - c.x) * 58.0, g - c.y)) / (11.0 * (0.7 + 0.6 * cloudy(q * 0.16))), 2.0));
		col = mix(col, col * vec3(0.30, 0.26, 0.26), k * 0.85);
		shine = mix(shine, 0.25, k * 0.6);
	}
}
#endif

// ── 고리 끝의 표시등. opt.x 0 흰빛, 1 호박색, 2 붉은빛, 3 부서진 끝의 불씨 ──
#ifdef SENTINEL_LAMP
vec2 form(vec3 q) {
	if (opt.x > 2.5) return vec2(egg(q, vec3(0.0), vec3(1.5, 3.6, 1.6)) + 0.7 * (cloudy(q * 0.7) - 0.5), 1.0);
	return vec2(egg(q, vec3(0.0, 0.0, 0.0), vec3(1.9, 1.9, 1.5)), 1.0);
}

void coat(vec3 q, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	shine = 0.97;
	glow = 1.0;
	vec3 tint = opt.x < 0.5 ? vec3(0.660, 0.800, 1.000) : (opt.x < 1.5 ? vec3(1.000, 0.560, 0.110) : (opt.x < 2.5 ? vec3(1.000, 0.150, 0.090) : HOT));
	col = mix(tint, vec3(1.0), smoothstep(0.75, 1.0, n.z) * 0.45);
}
#endif

#include "res://tools/bake/machine_half.gdshaderinc"
