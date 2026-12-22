shader_type canvas_item;

// 블랙아웃 런의 어둠. 요원 둘레만 어렴풋이 보이고 멀어질수록 깊어진다.
// 네모난 띠 네 장을 겹치던 것을 바꾼 것이다(경계가 화면에 사각형으로 보였다).

uniform vec2 eye = vec2(0.5, 0.6);   // 요원의 화면 자리(0~1)
uniform float aspect = 1.7778;
uniform float near = 0.60;           // 요원 곁의 어둡기
uniform float far = 0.945;           // 화면 끝의 어둡기

void fragment() {
	vec2 d = (UV - eye) * vec2(aspect * 0.80, 1.0);
	float a = mix(near, far, smoothstep(0.12, 0.80, length(d)));
	// 어두운 화면의 띠 무늬를 흩뜨린다
	a += (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
	COLOR = vec4(0.004, 0.006, 0.010, clamp(a, 0.0, 1.0));
}
