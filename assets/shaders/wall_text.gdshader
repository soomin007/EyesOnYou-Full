shader_type canvas_item;
render_mode blend_premul_alpha;

// 배경 글자 전용(scripts/gfx/TextPlate.gd). 배경 메시(backdrop.gdshader)와 같은 시차와 질감을 글자에 입힌다.
// unshaded 로 두지 않는다. 라이벌 구간의 CanvasModulate 색조가 글자에도 실려야 한다.

uniform sampler2D grain_tex : repeat_enable, filter_linear;
uniform vec2 anchor = vec2(640.0, 360.0);
uniform float depth = 0.0;     // 시차. 0 은 월드 고정, 1 은 화면 고정
uniform float grain = 0.0;     // 질감 종류와 세기. 배경 메시의 UV.y 와 같은 뜻
uniform float worn = 0.0;      // 칠이 벗겨진 정도. 0 이면 새 글씨
uniform float glow = 0.0;      // 1 이면 스스로 빛나는 글씨(더하기)

varying vec2 lp;

void vertex() {
	lp = VERTEX;
	vec2 cam = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	VERTEX += (inverse(MODEL_MATRIX) * vec4((cam - anchor) * depth, 0.0, 0.0)).xy;
}

void fragment() {
	vec4 c = COLOR;
	vec3 g = texture(grain_tex, lp * 0.00390625).rgb;
	if (grain > 0.0) {
		float n = grain < 1.0 ? g.r : (grain < 2.0 ? g.g : g.b);
		c.rgb *= 1.0 + (n - 0.5) * 2.0 * fract(grain);
	}
	if (worn > 0.0) {
		float chip = texture(grain_tex, lp * 0.0137 + vec2(0.37, 0.11)).r * 0.55 + g.r * 0.45;
		c.a *= 1.0 - worn * smoothstep(0.50, 0.66, chip);
	}
	COLOR = vec4(c.rgb * c.a, c.a * (1.0 - glow));
}
