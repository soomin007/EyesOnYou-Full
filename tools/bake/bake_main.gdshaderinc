// 부품 하나를 앞에서 보고 찍는다. 부품 파일이 shape(거리와 재질)와 paint(색과 광택)를 먼저 정의한다.
// 한 점마다 잘게 나눠 여러 번 쏘고 평균을 낸다. 빛은 굽지 않는다. 게임 셰이더가 방마다 다르게 비춘다.

uniform int pass_id = 0;             // 0 색과 덮은 정도, 1 법선과 구석 그늘, 2 광택과 빛과 깊이, 3 윤곽
uniform vec4 frame_rect;             // 왼쪽 위 자리와 크기(게임 픽셀)
uniform vec2 dots;                   // 그림의 점 수
uniform int fine = 4;                // 한 점의 한 변을 몇으로 나누는가
uniform int rays = 28;               // 구석 그늘을 재는 광선 수

const float NEAR_Z = 22.0;
const float SHADE_FAR = 7.5;         // 이보다 먼 것은 그늘을 드리우지 않는다

float cast(vec2 xy) {
	float z = NEAR_Z;
	for (int i = 0; i < 170; i++) {
		float d = shape(vec3(xy, z)).x;
		if (d < 0.004) return z;
		z -= min(d * 0.72, 1.6);         // 휘어진 경계는 멀리서 거리를 크게 부풀린다. 한 번에 너무 멀리 가지 않는다
		if (z < -NEAR_Z) return -1000.0;
	}
	return shape(vec3(xy, z)).x < 0.05 ? z : -1000.0;
}

vec3 slope(vec3 p, float e) {
	vec2 k = vec2(1.0, -1.0);
	return normalize(k.xyy * shape(p + k.xyy * e).x + k.yyx * shape(p + k.yyx * e).x + k.yxy * shape(p + k.yxy * e).x + k.xxx * shape(p + k.xxx * e).x);
}

float open_sky(vec3 p, vec3 n, float seed) {
	vec3 t = normalize(cross(n, abs(n.z) < 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = cross(n, t);
	float sum = 0.0;
	for (int i = 0; i < rays; i++) {
		float u = fract((float(i) + 0.5) / float(rays) + seed);
		float a = PI2 * fract(float(i) * 0.61803399 + seed * 7.31);
		vec3 dir = (t * cos(a) + b * sin(a)) * sqrt(u) + n * sqrt(1.0 - u);
		float s = 0.10;
		float o = 1.0;
		for (int k = 0; k < 14; k++) {
			float h = shape(p + n * 0.05 + dir * s).x;
			if (h < 0.015) {
				o = smoothstep(0.0, SHADE_FAR, s);
				break;
			}
			s += max(h * 0.85, 0.09);
			if (s > SHADE_FAR) break;
		}
		sum += o;
	}
	return sum / float(rays);
}

void fragment() {
	vec2 at = frame_rect.xy + UV * frame_rect.zw;
	vec2 dot_size = frame_rect.zw / dots;
	vec4 sum = vec4(0.0);
	float hit = 0.0;
	for (int j = 0; j < fine; j++) {
		for (int i = 0; i < fine; i++) {
			vec2 xy = at + ((vec2(float(i), float(j)) + 0.5) / float(fine) - 0.5) * dot_size;
			float z = cast(xy);
			if (z < -100.0 || shape(vec3(xy, z)).y > 98.5) continue;        // 재질 99 는 가림막이다. 뒤를 가리기만 하고 그려지지 않는다
			hit += 1.0;
			if (pass_id == 3) continue;
			vec3 p = vec3(xy, z);
			vec3 n = slope(p, 0.045);
			if (pass_id == 0 || pass_id == 2) {
				// 볼록한 모서리(닳는 자리)와 오목한 구석(때가 끼는 자리). 모서리는 면을 따라 옆으로 조금 옮겨 보고 면에서 뜨는 만큼으로 잰다.
				// 안쪽으로 찔러 재면 얇은 판이 통째로 모서리로 잡혀 편평한 면까지 칠이 벗겨진다.
				vec3 t = normalize(cross(n, abs(n.z) < 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
				vec3 b = cross(n, t);
				float off = shape(p + t * 0.5).x + shape(p - t * 0.5).x + shape(p + b * 0.5).x + shape(p - b * 0.5).x;
				float worn = clamp(off * 1.35 - 0.08, 0.0, 1.0);
				float pit = clamp((0.6 - shape(p + n * 0.6).x) / 0.6, 0.0, 1.0);
				vec3 col = vec3(0.5);
				float shine = 0.2;
				float glow = 0.0;
				paint(p, n, shape(p).y, worn, pit, col, shine, glow);
				sum += pass_id == 0 ? vec4(col, 1.0) : vec4(shine, glow, z / (2.0 * NEAR_Z) + 0.5, 1.0);
			} else {
				float seed = hash31(vec3(xy * 13.7, 3.1));
				sum += vec4(n.xy * 0.5 + 0.5, open_sky(p, n, seed), 1.0);
			}
		}
	}
	float all = float(fine * fine);
	vec3 mean = sum.rgb / max(sum.a, 1.0);
	COLOR = pass_id == 3 ? vec4(vec3(hit / all), 1.0) : vec4(mean, pass_id == 0 ? hit / all : 1.0);
}
