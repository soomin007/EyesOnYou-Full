shader_type canvas_item;
render_mode unshaded, blend_add;

// 공기 속에 보이는 빛줄기(scripts/night/NightBeam.gd). 등 밑으로 벌어지는 빛과 손전등이 함께 쓴다.
// 가운데가 밝고 가장자리에서 부드럽게 끊기며, 멀어질수록 옅다. 먼지가 천천히 흐른다.

uniform vec2 axis = vec2(1.0, 0.0);        // 빛이 가는 쪽
uniform float half_angle = 0.27;
uniform float reach = 350.0;
uniform float back = 10.0;                 // 빛이 시작되는 점이 이 노드보다 이만큼 뒤에 있다. 갓이나 거울의 너비 때문이다
uniform vec3 tone = vec3(1.0);
uniform float gain = 0.3;
uniform sampler2D cloud_tex : repeat_enable, filter_linear;

varying vec2 v_p;
varying vec2 v_w;

void vertex() {
	v_p = VERTEX;
	v_w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 q = v_p + axis * back;
	float along = dot(q, axis);
	float side = abs(q.x * axis.y - q.y * axis.x);
	float off = side / max(along * tan(half_angle), 0.001);         // 1 이 빛줄기의 가장자리다
	float far = clamp((along - back) / reach, 0.0, 1.0);
	float body = smoothstep(1.03, 0.80, off) * (0.55 + 0.45 * (1.0 - off * off));
	float fall = mix(1.0, 0.16, sqrt(far)) * smoothstep(1.0, 0.86, far);
	float n = textureLod(cloud_tex, v_w * vec2(0.0019, 0.0026) + vec2(TIME * 0.011, TIME * -0.007), 0.0).r * 0.6
		+ textureLod(cloud_tex, v_w * vec2(0.0052, 0.0061) - vec2(TIME * 0.015, TIME * 0.006), 0.0).r * 0.4;
	COLOR = vec4(tone * (body * fall * (0.60 + 0.80 * n) * gain * COLOR.a), 1.0);
}
