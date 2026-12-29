shader_type canvas_item;
render_mode unshaded;

// 불 꺼진 방의 그림에 등이 왼쪽부터 하나씩 켜진다(scripts/ui/WaitCover.gd). k 가 1 이면 다섯이 모두 켜져 그림이 그대로 보인다.

uniform float k = 0.0;
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);      // 큰 그림에서 이 창이 쓰는 데(왼쪽, 위, 너비, 높이)

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = (UV - part.xy) / part.zw;
	float lit = 0.0, cone = 0.0;
	for (int i = 0; i < 5; i++) {
		float on = smoothstep(0.0, 1.0, clamp(k * 5.0 - float(i), 0.0, 1.0));
		float d = (p.x - (0.08 + 0.21 * float(i))) / (0.085 + 0.055 * p.y);      // 등에서 멀어질수록 넓게 퍼진다
		lit += on * exp(-0.5 * d * d);
		// 등에서 내려오는 빛줄기. 다 켜질수록 옅어져 마지막에는 그림만 남는다
		float w = (p.x - (0.08 + 0.21 * float(i))) / (0.012 + 0.110 * p.y);
		cone += on * exp(-0.5 * w * w) * exp(-2.6 * p.y);
	}
	lit = min(lit, 1.0);
	vec3 rgb = c.rgb * mix(vec3(0.13, 0.16, 0.21), vec3(1.12), lit) + vec3(1.0, 0.84, 0.62) * cone * mix(0.42, 0.12, k);
	COLOR = vec4(rgb, c.a) * COLOR;
}
