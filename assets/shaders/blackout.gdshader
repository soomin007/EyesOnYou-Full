shader_type canvas_item;

// 통신 두절 구역의 어둠(scripts/stage/StageOutage.gd). 요원 주변만 어렴풋이 보이고 멀어질수록 깊어진다. 등이 켜진 구역에서는 걷힌다.
// 어둠은 빛을 받아 보이는 것만 가린다. 배전함의 보랏빛과 총구의 불빛처럼 스스로 빛나는 것은 멀리서도 보인다.

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 eye = vec2(0.5, 0.6);       // 요원의 화면 자리(0~1)
uniform float aspect = 1.7778;
uniform float near = 0.16;               // 요원 곁의 어둡기
uniform float far = 0.955;               // 화면 끝의 어둡기
uniform float k = 1.0;                   // 어둠이 덮인 정도
uniform float edge[5];                   // 구역의 경계(화면의 0~1). 이웃한 두 등의 가운데다
uniform float lit[6];                    // 구역마다 등의 밝기
uniform vec3 box[3];                     // 배전함의 화면 자리와, 아직 옛 VEIL 의 것인가. 그 보랏빛이 주변의 벽에 번진다
const float SOFT = 0.07;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float day = 0.0;
	float from = 1.0;
	for (int i = 0; i < 6; i++) {
		float to = i < 5 ? smoothstep(edge[i] - SOFT, edge[i] + SOFT, UV.x) : 0.0;
		day += lit[i] * (from - to);
		from = to;
	}
	vec2 d = (UV - eye) * vec2(aspect, 1.0);
	float dark = k * (1.0 - clamp(day, 0.0, 1.0));
	float halo = 0.0;
	for (int i = 0; i < 3; i++) {
		vec2 q = (UV - box[i].xy) * vec2(aspect, 1.0);
		halo += box[i].z * exp(-dot(q, q) * 70.0);
	}
	halo = min(halo, 1.0) * dark;
	c = mix(c, c * vec3(1.35, 0.72, 1.75), halo);
	float a = mix(near, far, smoothstep(0.10, 0.52, length(d))) * dark * (1.0 - halo * 0.62);
	float own = smoothstep(0.50, 0.92, max(c.r, max(c.g, c.b))) * 0.82;
	own = max(own, smoothstep(0.06, 0.22, min(c.r, c.b) - c.g) * 0.92);      // 옛 VEIL 의 보랏빛은 약해도 끝까지 보인다. 이 방의 길잡이다
	a *= 1.0 - own;
	// 어두운 화면의 띠 무늬를 흩뜨린다
	float grain = (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
	COLOR = vec4(c * (1.0 - a) + grain * a, 1.0);
}
