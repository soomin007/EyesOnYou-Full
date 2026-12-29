shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// 승강로를 채우며 올라오는 불과, 폭발한 자리의 바닥에 남아 타는 불(CutFire).
// 결과 색은 폭발의 불꽃(fx_shapes.gdshaderinc 의 K_FIRE, fire_ramp)과 같다. 큰 덩어리가 휘면서 솟고, 위에는 불빛을 받은 연기가 얹힌다.
// 전에는 바닥의 작은 불(K_FLAME, 높이 60~100px)을 300px 넘게 늘여 썼다. 결이 세로로 열 배 넘게 늘어나 바늘을 꽂아 놓은 것처럼 보였다.
// 그래서 여기서는 불의 크기가 달라도 결의 크기(grain)를 화소로 정한다.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 size = vec2(1280.0, 1300.0);     // 그림의 크기(px)
uniform float front = 420.0;                  // 그림의 윗변에서 불의 윗변까지(px). 바닥의 불에서는 바닥까지다
uniform vec2 tongue = vec2(50.0, 190.0);      // 가장 낮은 혀와 가장 높은 혀(px)
uniform float grain = 520.0;                  // 결의 크기(px). 무늬 한 장이 이만큼을 덮는다
uniform float patch = 0.0;                    // 1 이면 바닥에 남은 불. 양옆이 잦아들고 밑이 바닥에서 끝난다
uniform float t = 0.0;
uniform float key = 0.0;
uniform float lit = 1.0;

vec3 fire_ramp(float h) {
	vec3 c = vec3(0.050, 0.034, 0.034);
	c = mix(c, vec3(0.23, 0.062, 0.040), smoothstep(0.05, 0.28, h));
	c = mix(c, vec3(0.80, 0.19, 0.055), smoothstep(0.24, 0.48, h));
	c = mix(c, vec3(1.00, 0.47, 0.10), smoothstep(0.44, 0.68, h));
	c = mix(c, vec3(1.00, 0.80, 0.34), smoothstep(0.66, 0.92, h));
	return mix(c, vec3(1.00, 0.97, 0.86), smoothstep(0.95, 1.25, h));
}

void fragment() {
	vec2 p = UV * size;
	float h = front - p.y;                                                     // 불의 윗변에서 위로 잰 높이. 속은 음수다
	float side = abs(UV.x * 2.0 - 1.0);
	vec2 q = vec2(p.x, h) / grain + key;
	vec2 w = texture(noise_tex, q * vec2(0.62, 0.44) + vec2(0.13, -t * 0.12)).rg - 0.5;      // 큰 소용돌이가 결을 휘게 한다
	vec2 b = q + w * vec2(0.13, 0.07);
	float big = texture(noise_tex, b * vec2(1.05, 0.66) - vec2(0.0, t * 0.40)).r;
	float mid = texture(noise_tex, b * vec2(2.5, 1.55) + vec2(0.37, -t * 0.86)).g;
	float fine = texture(noise_tex, b * vec2(5.6, 3.7) + vec2(0.71, -t * 1.55)).r;
	float reach = mix(tongue.x, tongue.y, smoothstep(0.30, 0.72, texture(noise_tex, vec2(p.x / grain * 0.8 + key, t * 0.055)).g));
	reach *= mix(1.0, 1.0 - 0.75 * side * side, patch);
	float y = max(h, 0.0) / reach;
	float f = 0.62 - 1.10 * y + (big - 0.45) * 1.10 + (mid - 0.5) * 0.80 + (fine - 0.5) * 0.46;
	f -= patch * smoothstep(0.50, 1.0, side) * 1.5;
	float a = smoothstep(0.0, 0.17, f);
	float deep = max(-h, 0.0);
	float heat = min(0.13 + f * 0.72 - y * 0.14 - smoothstep(10.0, 260.0, deep) * 0.50, 0.94);     // 하얗게 타는 데는 두지 않는다. 화면의 절반을 채우는 불이라 눈이 부시다
	float solid = mix(0.70, 0.96, smoothstep(0.2, 0.7, heat));
	solid = mix(solid, 1.0, smoothstep(20.0, 160.0, deep));                   // 깊은 속은 검은 연기로 찬다. 그 틈으로 불이 비친다
	vec4 o = vec4(fire_ramp(heat), 1.0) * (max(a, smoothstep(40.0, 170.0, deep)) * solid);
	// 불 위로 말려 오르는 연기. 밑은 불빛을 받아 붉다
	float s = texture(noise_tex, q * vec2(0.95, 0.80) + w * 0.34 + vec2(0.5, -t * 0.26)).r * 0.74 + mid * 0.26;
	float high = h / (reach + 160.0);
	float sm = smoothstep(0.46, 0.72, s) * smoothstep(0.05, 0.42, high) * smoothstep(1.35, 0.55, high) * 0.62 * (1.0 - patch * 0.6);
	vec3 soot = mix(vec3(0.052, 0.046, 0.050), vec3(0.34, 0.115, 0.045), smoothstep(0.85, 0.15, high));
	o += vec4(soot, 1.0) * sm * (1.0 - o.a);
	o *= mix(1.0, smoothstep(1.0, 0.80, side) * smoothstep(0.0, 0.05, max(h, 0.0) / tongue.y + 0.02), patch);
	COLOR = o * lit;
}
