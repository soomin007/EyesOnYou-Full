// 기계가 함께 쓰는 재질과 자잘한 쇠붙이. 도형의 기본은 sdf.gdshaderinc 에 있다.
// 좌표는 그 부품이 붙는 뼈가 원점이고 단위는 게임 픽셀이다. x 오른쪽, y 아래, z 보는 쪽.
//
// 큰 기계(열차, 보스)는 반으로 줄여 굽는다. 줄이지 않으면 굽는 깊이(앞뒤 22px)를 벗어나고, 구석 그늘과 닳은 모서리가 몸집에 비해
// 너무 가늘어진다. 그 파일 맨 위에 const float UNIT = 2.0; 을 적고, shape 와 paint 대신 form 과 coat 를 게임 픽셀로 쓴 다음
// 맨 끝에 machine_half.gdshaderinc 를 끼운다.

uniform float bend = 0.0;
uniform vec4 opt = vec4(0.0);

// ── 보는 각도 ─────────────────────────────────────────────

// 조금 위에서 본다. 앞면은 제 모양 그대로이고 윗면만 깊이의 ABOVE 배만큼 보인다. 좌우로는 돌리지 않는다.
// 옆면이 보이게 돌려 두면 화면이 옆으로 흐를 때 어긋나 보인다. front 는 치수를 잴 깊이다. 그 깊이의 면은 적은 자리 그대로 찍힌다.
const float ABOVE = 0.17;

vec3 above(vec3 p, float front) {
	return vec3(p.x, p.y - ABOVE * (p.z - front), p.z);
}

// ── 도형 ──────────────────────────────────────────────────

// 평면 도형 d2 를 앞뒤로 h 만큼 세운다. r 은 모서리를 굴리는 정도
float raise(float d2, float z, float h, float r) {
	vec2 w = vec2(d2, abs(z) - h) + r;
	return min(max(w.x, w.y), 0.0) + length(max(w, vec2(0.0))) - r;
}

float box2(vec2 p, vec2 c, vec2 h, float r) {
	vec2 q = abs(p - c) - h + r;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

// 점 a 를 지나고 바깥이 dir 쪽인 반평면. 여러 개를 smax 로 겹쳐 각진 판을 만든다.
float side_of(vec2 p, vec2 a, vec2 dir) {
	return dot(p - a, normalize(dir));
}

// 두 점을 잇는 선에서 떨어진 정도
float line2(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / max(dot(d, d), 0.0001), 0.0, 1.0));
}

// 세 점으로 휘는 관이나 전선
float bent_tube(vec3 p, vec3 a, vec3 b, vec3 c, float r) {
	float best = 1e6;
	float at = 0.0;
	for (int i = 0; i <= 8; i++) {
		float t = float(i) / 8.0;
		vec3 q = mix(mix(a, b, t), mix(b, c, t), t);
		float d = dot(p - q, p - q);
		if (d < best) { best = d; at = t; }
	}
	float span = 0.0625;
	for (int i = 0; i < 4; i++) {
		for (int k = -1; k <= 1; k += 2) {
			float t = clamp(at + span * float(k), 0.0, 1.0);
			vec3 q = mix(mix(a, b, t), mix(b, c, t), t);
			float d = dot(p - q, p - q);
			if (d < best) { best = d; at = t; }
		}
		span *= 0.5;
	}
	return sqrt(best) - r;
}

// 보는 쪽(z)으로 박힌 육각 볼트와 받침쇠
float bolt(vec3 p, vec3 c, float r) {
	vec3 q = p - c;
	vec2 a = abs(q.xy);
	float hex = max(a.x * 0.866 + a.y * 0.5, a.y) - r * 0.88;
	float head = smax(max(hex, abs(q.z - r * 0.35) - r * 0.45), length(q.xy) + q.z * 0.8 - r * 1.55, 0.08);
	float wash = max(length(q.xy) - r * 1.28, abs(q.z) - r * 0.16);
	return min(head, wash);
}

// 위(-y)로 박힌 볼트
float bolt_up(vec3 p, vec3 c, float r) {
	vec3 q = p - c;
	return bolt(vec3(q.x, q.z, -q.y), vec3(0.0), r);
}

// 용접 자국. 두 면이 만나는 선(e 가 0)을 따라 비늘처럼 겹친 쇳물. s 는 선을 따라간 거리
float weld(float d, float e, float s, float w) {
	return length(vec2(d + w * 0.35, e)) - w * (0.86 + 0.16 * abs(sin(s / w * 1.25)));
}

// ── 재질 ──────────────────────────────────────────────────
// 광택: 0~0.55 천에서 매끈한 칠, 0.6~0.82 금속, 0.9~1 유리와 옻칠. 0.9 를 넘기면 눈으로도 유리로 읽힌다.

const vec3 BARE = vec3(0.55, 0.545, 0.54);          // 칠이 벗겨져 드러난 쇠
const vec3 RUST = vec3(0.36, 0.185, 0.10);
const vec3 SOOT = vec3(0.050, 0.047, 0.050);

// 칠한 강판. old 는 묵은 정도(0 새것, 1 밖에서 여러 해). 까닭이 있는 자국만 남긴다.
// 넓게 바랜 자리, 위에서 아래로 흘러내린 때, 부딪히는 모서리에서 벗겨진 칠과 그 둘레의 녹.
void painted(vec3 p, vec3 base, float gloss, float old, float worn, float pit, inout vec3 col, inout float shine) {
	col = base * (0.95 + 0.10 * cloudy(p * 0.70 + 31.0));
	shine = gloss;
	float faded = smoothstep(0.46, 0.72, cloudy(p * 0.33 + 70.0));
	col = mix(col, col * vec3(0.98, 1.01, 1.02) + 0.020, faded * (0.35 + 0.65 * old));
	shine -= 0.07 * faded;
	float run = smoothstep(0.46, 0.72, cloudy(p * vec3(1.35, 0.30, 1.35) + 40.0));
	col *= 1.0 - (0.10 + 0.20 * old) * run;
	col = mix(col, col * vec3(0.48, 0.44, 0.45), pit * 0.58);
	float e = worn * (0.86 + 0.44 * old) + (cloudy(p * 1.45 + 9.0) - 0.5) * 0.55;
	col = mix(col, mix(base * 0.42, RUST, 0.35 * old), smoothstep(0.40, 0.50, e) * 0.60);
	float chip = smoothstep(0.52, 0.62, e);
	col = mix(col, BARE, chip * 0.90);
	shine = mix(shine, 0.66, chip);
}

// 칠하지 않은 쇠. 구석은 기름때로 검고 모서리는 닳아 밝다.
void steel(vec3 p, vec3 base, float worn, float pit, inout vec3 col, inout float shine) {
	col = base * (0.90 + 0.20 * cloudy(p * 1.0 + 17.0));
	col = mix(col, col * vec3(0.44, 0.42, 0.42), pit * 0.62);
	float bright = smoothstep(0.20, 0.46, worn + (cloudy(p * 2.1) - 0.5) * 0.30);
	col = mix(col, vec3(0.70, 0.71, 0.73), bright * 0.62);
	shine = mix(0.65, 0.76, bright);
}

// 주물. 거칠고 검으며 볼록한 데만 문질러져 번들거린다.
void cast_iron(vec3 p, vec3 base, float worn, float pit, inout vec3 col, inout float shine) {
	col = base * (0.86 + 0.28 * cloudy(p * 1.7 + 3.0));
	col = mix(col, RUST * 0.8, smoothstep(0.55, 0.78, cloudy(p * 0.62 + 21.0)) * 0.38);
	col = mix(col, col * 0.5, pit * 0.6);
	float rub = smoothstep(0.24, 0.52, worn + (cloudy(p * 1.9) - 0.5) * 0.3);
	col = mix(col, vec3(0.42, 0.42, 0.44), rub * 0.62);
	shine = mix(0.30, 0.64, rub);
}

void rubber(vec3 p, vec3 base, float worn, float pit, inout vec3 col, inout float shine) {
	col = base * (0.90 + 0.20 * cloudy(p * 1.4 + 11.0));
	col = mix(col, vec3(0.30, 0.285, 0.265), 0.26 * smoothstep(0.45, 0.75, cloudy(p * 0.8 + 5.0)));      // 먼지
	col = mix(col, col * 0.6, pit * 0.5);
	col = mix(col, col * 1.5 + 0.02, smoothstep(0.2, 0.6, worn) * 0.5);
	shine = 0.24;
}

// 유리 알. 색은 안쪽에 고인 색이고 겉은 방을 비춘다.
void glass(vec3 base, inout vec3 col, inout float shine) {
	col = base;
	shine = 0.97;
}

// 삼베의 올. 가로실과 세로실이 번갈아 위로 올라온다. 결과는 -1(골)에서 1(마루)
float weave(vec3 p) {
	vec2 g = p.xy * 1.05;
	float over = sign(sin(g.x * 3.14159) * sin(g.y * 3.14159));
	float warp = abs(sin(g.x * 3.14159));
	float weft = abs(sin(g.y * 3.14159));
	return (over > 0.0 ? warp : weft) * 2.0 - 1.0;
}

// 삼베. 굵은 실로 성기게 짰다. 올의 굴곡은 부품이 모양에 직접 더한다(weave).
void burlap(vec3 p, vec3 base, float worn, float pit, inout vec3 col, inout float shine) {
	float slub = grit(vec3(p.x * 0.40, p.y * 2.3, p.z)) + grit(vec3(p.x * 2.3, p.y * 0.40, p.z + 9.0)) - 1.0;       // 굵기가 고르지 않은 실
	col = base * (0.96 + 0.055 * weave(p) + 0.13 * slub);
	col = mix(col, col * vec3(0.70, 0.62, 0.54), smoothstep(0.50, 0.76, cloudy(p * 0.34 + 13.0)) * 0.55);          // 땀과 비에 젖었던 얼룩
	col = mix(col, col * vec3(0.55, 0.47, 0.42), pit * 0.62);
	col = mix(col, min(col * 1.14 + 0.02, vec3(1.0)), smoothstep(0.12, 0.5, worn) * 0.5);
	shine = 0.05;
}

// 나무. along 은 결이 흐르는 쪽의 자리, 나머지 둘이 단면이다.
void timber(float along, vec2 across, vec3 base, float worn, float pit, inout vec3 col, inout float shine) {
	vec3 g = vec3(along * 0.16, across * 1.5);
	float ring = fract(length(across * vec2(1.0, 1.35) + 0.6 * (cloudy(g * 0.7) - 0.5)) * 1.9 + 0.5 * cloudy(g));
	col = base * (0.82 + 0.26 * smoothstep(0.0, 0.8, ring) - 0.14 * smoothstep(0.86, 1.0, ring));
	col *= 0.93 + 0.14 * cloudy(vec3(along * 0.5, across * 4.0));
	col = mix(col, col * 0.5, pit * 0.55);
	col = mix(col, min(col * 1.45 + 0.04, vec3(1.0)), smoothstep(0.2, 0.55, worn) * 0.55);
	shine = 0.16;
}

// 삼끈. 두 가닥이 꼬였다. turn 은 감긴 각도 또는 끈을 따라간 거리
void rope(vec3 p, float turn, vec3 base, float pit, inout vec3 col, inout float shine) {
	col = base * (0.72 + 0.42 * abs(sin(turn)));
	col = mix(col, col * 0.5, pit * 0.55);
	shine = 0.06;
}
