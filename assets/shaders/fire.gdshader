shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// 구운 그림 위에서 타는 불(BakedSheet 의 fire). 둘레에 닿은 불빛은 그림에 구워져 있으므로 여기서는 불꽃과 불티만 그린다.
// 밝기는 고르게 두고 모양만 움직인다. 시간은 스크립트가 주므로 같은 시간이면 언제나 같은 그림이다.

uniform float t = 0.0;
uniform vec2 size = vec2(480.0, 240.0);
uniform float seed = 0.0;
uniform float wide = 0.86;                    // 밑에서 불이 차지하는 폭(0 ~ 1)
uniform float fine = 1.0;                     // 혀의 굵기. 클수록 가늘다
uniform float tall = 1.0;
uniform float lit = 1.0;
uniform float ember = 1.0;                    // 불티의 밝기
uniform float smoke = 0.0;                    // 0 보다 크면 불 대신 꺼진 재에서 오르는 연기를 그린다. 그 짙기다

varying vec4 tone;

void vertex() { tone = COLOR; }

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 칸마다 하나씩 떠오르는 불티
float spark(vec2 p, float cell, float up) {
	vec2 g = vec2(p.x, size.y - p.y) / cell;
	g.y -= t * up;
	vec2 i = floor(g);
	float h = hash(i + seed);
	vec2 o = vec2(0.5 + 0.30 * sin(t * 1.7 + h * 40.0), 0.2 + 0.6 * hash(i + seed + 7.7));
	return step(0.62, h) * smoothstep(0.7 + 1.5 * hash(i + 3.1), 0.3, length(fract(g) - o) * cell);
}

// 재에서 오르는 연기. 오를수록 넓어지고 옅어지며 천천히 휜다
vec4 plume(vec2 p, float ratio) {
	float drift = (noise(vec2(p.y * 1.9 - t * 0.21 + seed, t * 0.07)) - 0.5) * 1.05 * p.y + p.y * p.y * 0.30;
	float x = p.x - drift;
	float curl = (noise(vec2(x * ratio * 5.0 + seed, p.y * 4.6 - t * 0.40)) - 0.5) * 0.34 * p.y;
	float body = noise(vec2((x + curl) * ratio * 7.0 + seed, p.y * 3.1 - t * 0.30)) * 0.62 + noise(vec2((x - curl) * ratio * 15.0, p.y * 6.7 - t * 0.47)) * 0.38;
	float a = smoothstep(1.0, 0.0, abs(x + curl) / mix(0.09, 0.62, p.y)) * smoothstep(0.16, 0.80, body);
	a *= smoothstep(0.0, 0.07, p.y) * smoothstep(1.0, 0.25, p.y) * smoke;
	return vec4(vec3(0.44, 0.47, 0.52) * a, a * 0.8);
}

void fragment() {
	if (smoke > 0.0) {
		COLOR = plume(vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y), size.x / size.y) * tone.a;
	} else {
		vec2 px = UV * size;
		vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);                         // x 는 -1 ~ 1, y 는 밑이 0
		vec2 q = vec2(p.x * size.x / size.y, p.y) * fine;
		// 큰 물결이 혀를 휘게 하고 작은 물결이 끝을 찢는다. 위로 갈수록 크게 흔들린다
		float slow = noise(vec2(q.x * 1.6 + seed, q.y * 1.5 - t * 1.05)) - 0.5;
		float fast = noise(vec2(q.x * 4.3 + seed + 11.0, q.y * 3.4 - t * 2.1)) - 0.5;
		float bend = (slow * 0.52 + fast * 0.30) * smoothstep(0.0, 0.7, p.y);
		float x = q.x + bend;
		float tongue = noise(vec2(x * 4.0 + seed, t * 0.50)) * 0.60 + noise(vec2(x * 9.7 + 5.0, t * 0.90)) * 0.40;
		float side = 1.0 - smoothstep(wide * 0.45, wide, abs(p.x + bend * size.y / size.x * 0.6));
		float high = (0.12 + 1.70 * tongue * tongue * tongue + 0.42 * tongue) * side * tall;
		float heat = clamp((high - p.y) / max(high, 0.06), 0.0, 1.0);
		heat *= 0.50 + 0.86 * noise(vec2(x * 11.0, q.y * 3.6 - t * 2.9));     // 세로로 흐르는 결
		heat *= smoothstep(0.0, 0.05, p.y);
		vec3 c = mix(vec3(0.34, 0.035, 0.006), vec3(0.96, 0.27, 0.035), smoothstep(0.04, 0.36, heat));
		c = mix(c, vec3(1.0, 0.62, 0.17), smoothstep(0.34, 0.70, heat));
		c = mix(c, vec3(1.0, 0.88, 0.56), smoothstep(0.70, 1.0, heat));
		float al = smoothstep(0.02, 0.26, heat) * lit;
		// 불티. 위로 갈수록 식는다
		float s = max(spark(px, 58.0, 1.15), spark(px + 23.0, 83.0, 0.72)) * smoothstep(0.10, 0.30, p.y) * smoothstep(1.0, 0.55, p.y);
		s *= (1.0 - smoothstep(wide * 0.7, wide, abs(p.x))) * ember;
		vec3 hot = mix(vec3(1.0, 0.70, 0.34), vec3(0.86, 0.26, 0.05), p.y);
		COLOR = vec4(c * al + hot * s, clamp(al * 0.90 + s, 0.0, 1.0)) * tone.a;
		COLOR.rgb *= tone.rgb;
	}
}
