// 인물 부품을 만드는 도구함. 모든 모양은 거리 함수(SDF)이고 단위는 게임 픽셀이다.
// x 오른쪽(인물의 앞), y 아래, z 보는 사람 쪽. 부품 함수는 (거리, 재질 번호)를 돌려준다.

const float PI2 = 6.2831853;

// ── 잡음 ──────────────────────────────────────────────────

float hash31(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float grit(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash31(i), hash31(i + vec3(1.0, 0.0, 0.0)), f.x), mix(hash31(i + vec3(0.0, 1.0, 0.0)), hash31(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(hash31(i + vec3(0.0, 0.0, 1.0)), hash31(i + vec3(1.0, 0.0, 1.0)), f.x), mix(hash31(i + vec3(0.0, 1.0, 1.0)), hash31(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}

float cloudy(vec3 p) {
	return 0.55 * grit(p) + 0.28 * grit(p * 2.1 + 7.0) + 0.17 * grit(p * 4.3 + 3.0);
}

// ── 돌리기 ────────────────────────────────────────────────

mat2 r2(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c));
}

// 모양을 보는 사람 쪽으로 a 만큼 돌려 세운다. 앞(+x)이 보는 쪽을 조금 향한다.
vec3 toward(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c);
}

vec3 tilt(vec3 p, vec3 c, float a) {
	p -= c;
	p.xy = r2(-a) * p.xy;
	return p + c;
}

// ── 붙이기와 깎기 ─────────────────────────────────────────

float smin(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

float smax(float a, float b, float k) {
	return -smin(-a, -b, k);
}

vec2 both(vec2 a, vec2 b) {
	return a.x < b.x ? a : b;
}

vec2 melt(vec2 a, vec2 b, float k) {
	return vec2(smin(a.x, b.x, k), a.x < b.x ? a.y : b.y);
}

// ── 모양 ──────────────────────────────────────────────────

float ball(vec3 p, vec3 c, float r) {
	return length(p - c) - r;
}

float egg(vec3 p, vec3 c, vec3 r) {
	p -= c;
	float k0 = length(p / r);
	float k1 = length(p / (r * r));
	return k0 * (k0 - 1.0) / max(k1, 0.0001);
}

// 양 끝 굵기가 다른 둥근 막대
float limb(vec3 p, vec3 a, vec3 b, float r1, float r2_) {
	vec3 ba = b - a;
	float l2 = dot(ba, ba);
	float rr = r1 - r2_;
	float a2 = l2 - rr * rr;
	float il2 = 1.0 / l2;
	vec3 pa = p - a;
	float y = dot(pa, ba);
	float z = y - l2;
	vec3 q = pa * l2 - ba * y;
	float x2 = dot(q, q);
	float y2 = y * y * l2;
	float z2 = z * z * l2;
	float k = sign(rr) * rr * rr * x2;
	if (sign(z) * a2 * z2 > k) return sqrt(x2 + z2) * il2 - r2_;
	if (sign(y) * a2 * y2 < k) return sqrt(x2 + y2) * il2 - r1;
	return (sqrt(x2 * a2 * il2) + y * rr) * il2 - r1;
}

float slab(vec3 p, vec3 c, vec3 h, float r) {
	vec3 q = abs(p - c) - h + r;
	return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

// 끝이 평평한 원기둥. round_ 만큼 모서리를 굴린다.
float drum(vec3 p, vec3 a, vec3 b, float r, float round_) {
	vec3 ba = b - a;
	float l = length(ba);
	ba /= l;
	float t = dot(p - a, ba);
	float d = length(p - a - ba * t);
	vec2 q = vec2(d - r, abs(t - l * 0.5) - l * 0.5) + round_;
	return min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - round_;
}

// 가로로 누운 고리(축이 y)
float hoop(vec3 p, vec3 c, vec2 r, float w) {
	p -= c;
	float k = length(p.xz / r);
	float d = (k - 1.0) * min(r.x, r.y);
	return length(vec2(d, p.y)) - w;
}

// 표면 d 와 경계 e 가 만나는 선을 따라 도는 둥근 테. 두건 끝단, 장갑 끝처럼 말린 가장자리다.
float hem(float d, float e, float w) {
	return length(vec2(d, e)) - w;
}

// 표면 d 위에 얹은 띠. e 는 띠 가운데에서 떨어진 정도, w 는 반너비, h 는 두께
float band(float d, float e, float w, float h) {
	return smax(d - h, abs(e) - w, 0.18);
}

// 표면에 판 홈. e 가 0 인 자리를 따라 깊이 h, 반너비 w 로 판다.
float groove(float d, float e, float w, float h) {
	return d + h * (1.0 - smoothstep(0.0, w, abs(e)));
}

// ── 옷 주름 ───────────────────────────────────────────────

// 마루는 둥글고 골은 좁은 주름. u 가 1 늘 때마다 하나씩이다. 결과는 0(골)에서 1(마루).
float fold(float u) {
	return pow(abs(sin(u * 3.14159)), 0.75);
}

// 이리저리 휘고 끊기는 주름. dir 로 가로지르고 gap 이 간격이다.
float drape(vec3 p, vec3 dir, float gap, float bent, float seed) {
	float w = (cloudy(p * 0.22 + seed) - 0.5) * bent;
	float on = smoothstep(0.30, 0.68, cloudy(p * 0.17 + seed * 1.7 + 11.0));
	return fold(dot(p, dir) / gap + w) * on;
}
