shader_type canvas_item;
render_mode blend_premul_alpha;

// 배경 메시 전용(scripts/gfx/MeshPainter.gd). 정점 자료의 UV 를 그림 좌표가 아니라 재질 정보로 쓴다.
//   UV.x = 시차. 0 은 월드에 고정, 0.5 는 카메라를 절반만 따라가 멀어 보임, 1 은 화면에 고정, 음수는 앞쪽(더 빨리 지나감)
//   UV.y = 질감. 0 = 없음, 0.x = 콘크리트, 1.x = 솔질한 금속, 2.x = 흘러내린 때(소수부가 세기).
//          음수 = 빛(더하기). -1.x 늘 켜짐, -2.x 느린 맥동, -3.x 장비 표시등, -4.x 낡은 형광등(소수부가 위상)
// 시차를 여기서 계산하므로 스크립트가 매 프레임 할 일이 없고, 카메라와 한 프레임도 어긋나지 않는다.
// unshaded 로 두지 않는다. 라이벌 구간의 CanvasModulate 색조가 배경에도 실려야 한다.

uniform sampler2D grain_tex : repeat_enable, filter_linear;
uniform vec2 anchor = vec2(640.0, 360.0);

varying flat float fx;
varying flat float lit;
varying vec2 lp;

float hash1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// 빛의 세기. 깜빡임은 광과민 기준(초당 3회 미만, 완전히 꺼지지 않음)을 지킨다. 표시등만 꺼졌다 켜진다(몇 픽셀 크기).
float light_level(float code) {
	float kind = floor(code);
	float ph = fract(code);
	if (kind < 1.5) return 1.0;
	if (kind < 2.5) return 0.62 + 0.38 * sin(TIME * 2.1 + ph * 6.2832);
	if (kind < 3.5) return hash1(floor(TIME * (0.6 + ph * 1.1) + ph * 31.0) + ph * 97.0) < 0.32 ? 0.12 : 1.0;
	float t = TIME * 0.8 + ph * 23.0;
	float dip = hash1(floor(t) + ph * 61.0) < 0.30 ? smoothstep(0.0, 0.03, fract(t)) * (1.0 - smoothstep(0.10, 0.20, fract(t))) : 0.0;
	return 1.0 - 0.5 * dip;
}

void vertex() {
	fx = UV.y;
	lit = fx < 0.0 ? light_level(-fx) : 1.0;
	lp = VERTEX;
	vec2 cam = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	VERTEX += (inverse(MODEL_MATRIX) * vec4((cam - anchor) * UV.x, 0.0, 0.0)).xy;
}

void fragment() {
	vec4 c = COLOR;
	if (fx > 0.0) {
		vec3 g = texture(grain_tex, lp * 0.00390625).rgb;
		float n = fx < 1.0 ? g.r : (fx < 2.0 ? g.g : g.b);
		c.rgb *= 1.0 + (n - 0.5) * 2.0 * fract(fx);
	}
	// 어두운 그라디언트가 층층이 끊겨 보이지 않게 반 단계짜리 잡음을 섞는다(색 깊이 8비트).
	float d = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	COLOR = vec4(c.rgb * c.a * lit + d / 255.0, fx < 0.0 ? 0.0 : c.a);
}
