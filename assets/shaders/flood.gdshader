shader_type canvas_item;

// 차오른 물의 윗면. 앞의 수면 선은 WaterLevel 이 그리고, 이 판은 그 선에서 뒷벽까지 물러난다. 구운 방에서만 BakedRoom 이 단다.
//   UV      = 물 위의 자리(x, z)
//   CUSTOM0 = 벽에 난 통로의 왼쪽과 오른쪽, 들머리의 z. 통로 속의 물은 들머리 너머로 보이는 만큼만 남긴다. z 가 0 이면 막힘 없는 물이다

const float EYE_D = 1300.0;               // baked.gdshader 와 같은 눈
const float EYE_UP = 190.0;

uniform sampler2D cloud_tex : repeat_enable, filter_linear;
uniform float level = 0.0;                // 수면의 높이
uniform float beat = 0.0;                 // WaterLevel 의 물결이 흐른 시간. 앞 끝이 그 선과 함께 오르내린다

varying vec2 at;

void vertex() {
	vec2 eye = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy - vec2(0.0, EYE_UP);
	at = UV;
	float swell = 2.8 * sin(UV.x * 0.017 + beat * 1.5) + 1.6 * sin(UV.x * 0.043 - beat * 2.1);
	vec2 p = vec2(UV.x, level + swell * smoothstep(-130.0, 0.0, UV.y));
	p = eye + (p - eye) * EYE_D / (EYE_D - UV.y);
	if (CUSTOM0.z < -1.0) {
		float s = EYE_D / (EYE_D - CUSTOM0.z);
		p.x = clamp(p.x, eye.x + (CUSTOM0.x - eye.x) * s, eye.x + (CUSTOM0.y - eye.x) * s);
	}
	VERTEX = level > eye.y ? p : vec2(0.0);      // 눈이 물보다 낮으면 윗면은 보이지 않는다
}

void fragment() {
	vec2 g = vec2(at.x * 0.0060, at.y * 0.0052);
	float a = textureLod(cloud_tex, g + vec2(TIME * 0.052, TIME * 0.024), 0.0).r;
	float b = textureLod(cloud_tex, g * vec2(2.1, 1.7) + vec2(TIME * 0.075, TIME * -0.046), 0.0).r;
	float crest = max(1.0 - abs(a - b) * 9.0, 0.0);
	crest *= crest * smoothstep(0.34, 0.62, a);
	COLOR = vec4(COLOR.rgb * (0.88 + 1.5 * crest), min(COLOR.a * (1.0 + 0.5 * crest), 1.0));
}
