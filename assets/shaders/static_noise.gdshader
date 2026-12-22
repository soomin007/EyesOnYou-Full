shader_type canvas_item;

// 진실 결말의 잡음. 점마다 다른 값이라 평균 밝기는 그대로이고 화면이 번쩍이지 않는다.
// 느리게 흘러내리는 옅은 띠 하나만 결이 조금 더 짙다.
uniform float amount : hint_range(0.0, 0.3) = 0.07;
uniform float cell : hint_range(1.0, 6.0) = 2.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 g = floor(FRAGCOORD.xy / cell);
	float n = hash(g + mod(floor(TIME * 9.0), 97.0) * vec2(17.0, 43.0));
	float band = smoothstep(0.965, 1.0, sin((UV.y - TIME * 0.045) * 6.2832));
	COLOR = vec4(vec3(n), amount * (0.62 + 0.38 * band));
}
